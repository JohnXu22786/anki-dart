#include "my_application.h"

#include <flutter_linux/flutter_linux.h>
#include <fcntl.h>
#include <limits.h>
#include <linux/stat.h>
#include <stdint.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/statvfs.h>
#include <sys/syscall.h>
#include <unistd.h>
#ifdef GDK_WINDOWING_X11
#include <gdk/gdkx.h>
#endif

#include "flutter/generated_plugin_registrant.h"

static constexpr char kCollectionCapacityChannel[] =
    "net.anki/collection_capacity";
static constexpr char kCollectionCapacityMethod[] =
    "readActiveProfileCapacity";

static gchar* copy_utf8_bytes(FlValue* value, gsize maximum_length) {
  if (value == nullptr || fl_value_get_type(value) != FL_VALUE_TYPE_UINT8_LIST) {
    return nullptr;
  }
  const gsize length = fl_value_get_length(value);
  if (length == 0 || length > maximum_length) return nullptr;
  const uint8_t* bytes = fl_value_get_uint8_list(value);
  if (bytes == nullptr || memchr(bytes, '\0', length) != nullptr ||
      !g_utf8_validate(reinterpret_cast<const gchar*>(bytes), length, nullptr)) {
    return nullptr;
  }
  return g_strndup(reinterpret_cast<const gchar*>(bytes), length);
}

static gboolean is_profile_key(const gchar* key) {
  if (key == nullptr || key[0] == '\0') return FALSE;
  for (const gchar* cursor = key; *cursor != '\0'; cursor++) {
    if (!(g_ascii_isalnum(*cursor) || *cursor == '_' || *cursor == '-')) {
      return FALSE;
    }
  }
  return TRUE;
}

static gchar* current_support_root() {
  const gchar* data_home = g_get_user_data_dir();
  gchar* current = g_build_filename(data_home, APPLICATION_ID, nullptr);
  // Match path_provider_linux's compatibility rule: use the application-ID
  // directory when present; otherwise use its existing executable-name root.
  if (g_file_test(current, G_FILE_TEST_IS_DIR)) return current;
  g_free(current);

  gchar executable[PATH_MAX];
  const ssize_t count =
      readlink("/proc/self/exe", executable, sizeof(executable) - 1);
  if (count <= 0 ||
      static_cast<size_t>(count) >= sizeof(executable) - 1) {
    return nullptr;
  }
  executable[count] = '\0';
  gchar* name = g_path_get_basename(executable);
  gchar* extension = strrchr(name, '.');
  if (extension != nullptr) *extension = '\0';
  if (name[0] == '\0') {
    g_free(name);
    return nullptr;
  }
  current = g_build_filename(data_home, name, nullptr);
  g_free(name);
  if (!g_file_test(current, G_FILE_TEST_IS_DIR)) {
    g_free(current);
    return nullptr;
  }
  return current;
}

static FlValue* read_active_profile_capacity(FlValue* arguments) {
  if (arguments == nullptr || fl_value_get_type(arguments) != FL_VALUE_TYPE_LIST ||
      fl_value_get_length(arguments) != 2) {
    return fl_value_new_null();
  }
  g_autofree gchar* key =
      copy_utf8_bytes(fl_value_get_list_value(arguments, 0), 256);
  g_autofree gchar* captured_path =
      copy_utf8_bytes(fl_value_get_list_value(arguments, 1), PATH_MAX - 1);
  if (!is_profile_key(key) || captured_path == nullptr) {
    return fl_value_new_null();
  }

  g_autofree gchar* support_root = current_support_root();
  if (support_root == nullptr) return fl_value_new_null();
  g_autofree gchar* expected_path =
      g_build_filename(support_root, "collections", key, "collection.anki2",
                       nullptr);
  if (!g_path_is_absolute(captured_path) ||
      g_strcmp0(expected_path, captured_path) != 0) {
    return fl_value_new_null();
  }

  // This is a read-only snapshot of the app's captured collection path; the
  // Core bridge does not expose its open database descriptor. External actors
  // replacing app data outside the runtime lease are not synchronized here.
  // Open the profile hierarchy from the app's support root, rejecting
  // redirected collections/profile directories and the database leaf.
  int root_fd =
      open(support_root, O_RDONLY | O_CLOEXEC | O_DIRECTORY | O_NOFOLLOW);
  if (root_fd < 0) return fl_value_new_null();
  int collections_fd =
      openat(root_fd, "collections",
             O_RDONLY | O_CLOEXEC | O_DIRECTORY | O_NOFOLLOW);
  close(root_fd);
  if (collections_fd < 0) return fl_value_new_null();
  int profile_fd =
      openat(collections_fd, key,
             O_RDONLY | O_CLOEXEC | O_DIRECTORY | O_NOFOLLOW);
  close(collections_fd);
  if (profile_fd < 0) return fl_value_new_null();

  // SQLite's POSIX advisory locks belong to the process: even closing a
  // separate read-only handle to the live DB inode can release Core's locks.
  // Do not open the collection file. Query its no-follow metadata relative
  // to the pinned profile directory, then sample the directory's filesystem
  // only with positive proof that the file is on the exact same mount.
  int64_t collection_bytes = 0;
  int64_t available_bytes = 0;
#if defined(SYS_statx) && defined(STATX_MNT_ID) && \
    defined(AT_EMPTY_PATH) && defined(AT_NO_AUTOMOUNT)
  constexpr unsigned kFileMask =
      STATX_TYPE | STATX_INO | STATX_SIZE | STATX_MNT_ID;
  struct statx before {};
  struct statx parent {};
  struct statx after {};
  struct statvfs volume {};
  const bool stable =
      syscall(SYS_statx, profile_fd, "collection.anki2",
              AT_SYMLINK_NOFOLLOW | AT_NO_AUTOMOUNT, kFileMask, &before) == 0 &&
      (before.stx_mask & kFileMask) == kFileMask &&
      S_ISREG(before.stx_mode) &&
      syscall(SYS_statx, profile_fd, "", AT_EMPTY_PATH | AT_NO_AUTOMOUNT,
              STATX_MNT_ID, &parent) == 0 &&
      (parent.stx_mask & STATX_MNT_ID) != 0 &&
      parent.stx_mnt_id == before.stx_mnt_id &&
      parent.stx_dev_major == before.stx_dev_major &&
      parent.stx_dev_minor == before.stx_dev_minor &&
      fstatvfs(profile_fd, &volume) == 0 &&
      syscall(SYS_statx, profile_fd, "collection.anki2",
              AT_SYMLINK_NOFOLLOW | AT_NO_AUTOMOUNT, kFileMask, &after) == 0 &&
      (after.stx_mask & kFileMask) == kFileMask &&
      S_ISREG(after.stx_mode) &&
      after.stx_mnt_id == before.stx_mnt_id &&
      after.stx_dev_major == before.stx_dev_major &&
      after.stx_dev_minor == before.stx_dev_minor &&
      after.stx_ino == before.stx_ino && after.stx_size == before.stx_size;
  close(profile_fd);
  const uintmax_t block_size = static_cast<uintmax_t>(volume.f_frsize);
  const uintmax_t available_blocks = static_cast<uintmax_t>(volume.f_bavail);
  if (!stable || block_size == 0 ||
      available_blocks > static_cast<uintmax_t>(G_MAXINT64) / block_size ||
      before.stx_size > static_cast<uintmax_t>(G_MAXINT64)) {
    return fl_value_new_null();
  }
  available_bytes = static_cast<int64_t>(available_blocks * block_size);
  collection_bytes = static_cast<int64_t>(before.stx_size);
#else
  close(profile_fd);
  return fl_value_new_null();
#endif

  FlValue* result = fl_value_new_map();
  fl_value_set_string_take(result, "collectionBytes",
                           fl_value_new_int(collection_bytes));
  fl_value_set_string_take(result, "availableBytes",
                           fl_value_new_int(available_bytes));
  return result;
}

static void collection_capacity_method_call_cb(FlMethodChannel*,
                                               FlMethodCall* method_call,
                                               gpointer) {
  if (g_strcmp0(fl_method_call_get_name(method_call),
                kCollectionCapacityMethod) != 0) {
    fl_method_call_respond_not_implemented(method_call, nullptr);
    return;
  }
  g_autoptr(FlValue) result =
      read_active_profile_capacity(fl_method_call_get_args(method_call));
  fl_method_call_respond_success(method_call, result, nullptr);
}

static void register_collection_capacity_channel(FlView* view) {
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  FlMethodChannel* channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)),
      kCollectionCapacityChannel, FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(
      channel, collection_capacity_method_call_cb, nullptr, nullptr);
  // The view is the messenger owner; keep the channel alive for its lifetime.
  g_object_set_data_full(G_OBJECT(view), "anki-collection-capacity-channel",
                         channel, g_object_unref);
}


struct _MyApplication {
  GtkApplication parent_instance;
  char** dart_entrypoint_arguments;
};

G_DEFINE_TYPE(MyApplication, my_application, GTK_TYPE_APPLICATION)

// Called when first Flutter frame received.
static void first_frame_cb(MyApplication* self, FlView* view) {
  gtk_widget_show(gtk_widget_get_toplevel(GTK_WIDGET(view)));
}

// Implements GApplication::activate.
static void my_application_activate(GApplication* application) {
  MyApplication* self = MY_APPLICATION(application);
  GtkWindow* window =
      GTK_WINDOW(gtk_application_window_new(GTK_APPLICATION(application)));

  // Use a header bar when running in GNOME as this is the common style used
  // by applications and is the setup most users will be using (e.g. Ubuntu
  // desktop).
  // If running on X and not using GNOME then just use a traditional title bar
  // in case the window manager does more exotic layout, e.g. tiling.
  // If running on Wayland assume the header bar will work (may need changing
  // if future cases occur).
  gboolean use_header_bar = TRUE;
#ifdef GDK_WINDOWING_X11
  GdkScreen* screen = gtk_window_get_screen(window);
  if (GDK_IS_X11_SCREEN(screen)) {
    const gchar* wm_name = gdk_x11_screen_get_window_manager_name(screen);
    if (g_strcmp0(wm_name, "GNOME Shell") != 0) {
      use_header_bar = FALSE;
    }
  }
#endif
  if (use_header_bar) {
    GtkHeaderBar* header_bar = GTK_HEADER_BAR(gtk_header_bar_new());
    gtk_widget_show(GTK_WIDGET(header_bar));
    gtk_header_bar_set_title(header_bar, "Anki");
    gtk_header_bar_set_show_close_button(header_bar, TRUE);
    gtk_window_set_titlebar(window, GTK_WIDGET(header_bar));
  } else {
    gtk_window_set_title(window, "Anki");
  }

  gtk_window_set_default_size(window, 1280, 720);

  g_autoptr(FlDartProject) project = fl_dart_project_new();
  fl_dart_project_set_dart_entrypoint_arguments(
      project, self->dart_entrypoint_arguments);

  FlView* view = fl_view_new(project);
  GdkRGBA background_color;
  // Background defaults to black, override it here if necessary, e.g. #00000000
  // for transparent.
  gdk_rgba_parse(&background_color, "#000000");
  fl_view_set_background_color(view, &background_color);
  gtk_widget_show(GTK_WIDGET(view));
  gtk_container_add(GTK_CONTAINER(window), GTK_WIDGET(view));

  // Show the window when Flutter renders.
  // Requires the view to be realized so we can start rendering.
  g_signal_connect_swapped(view, "first-frame", G_CALLBACK(first_frame_cb),
                           self);
  gtk_widget_realize(GTK_WIDGET(view));

  fl_register_plugins(FL_PLUGIN_REGISTRY(view));
  register_collection_capacity_channel(view);

  gtk_widget_grab_focus(GTK_WIDGET(view));
}

// Implements GApplication::local_command_line.
static gboolean my_application_local_command_line(GApplication* application,
                                                  gchar*** arguments,
                                                  int* exit_status) {
  MyApplication* self = MY_APPLICATION(application);
  // Strip out the first argument as it is the binary name.
  self->dart_entrypoint_arguments = g_strdupv(*arguments + 1);

  g_autoptr(GError) error = nullptr;
  if (!g_application_register(application, nullptr, &error)) {
    g_warning("Failed to register: %s", error->message);
    *exit_status = 1;
    return TRUE;
  }

  g_application_activate(application);
  *exit_status = 0;

  return TRUE;
}

// Implements GApplication::startup.
static void my_application_startup(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application startup.

  G_APPLICATION_CLASS(my_application_parent_class)->startup(application);
}

// Implements GApplication::shutdown.
static void my_application_shutdown(GApplication* application) {
  // MyApplication* self = MY_APPLICATION(object);

  // Perform any actions required at application shutdown.

  G_APPLICATION_CLASS(my_application_parent_class)->shutdown(application);
}

// Implements GObject::dispose.
static void my_application_dispose(GObject* object) {
  MyApplication* self = MY_APPLICATION(object);
  g_clear_pointer(&self->dart_entrypoint_arguments, g_strfreev);
  G_OBJECT_CLASS(my_application_parent_class)->dispose(object);
}

static void my_application_class_init(MyApplicationClass* klass) {
  G_APPLICATION_CLASS(klass)->activate = my_application_activate;
  G_APPLICATION_CLASS(klass)->local_command_line =
      my_application_local_command_line;
  G_APPLICATION_CLASS(klass)->startup = my_application_startup;
  G_APPLICATION_CLASS(klass)->shutdown = my_application_shutdown;
  G_OBJECT_CLASS(klass)->dispose = my_application_dispose;
}

static void my_application_init(MyApplication* self) {}

MyApplication* my_application_new() {
  // Set the program name to the application ID, which helps various systems
  // like GTK and desktop environments map this running application to its
  // corresponding .desktop file. This ensures better integration by allowing
  // the application to be recognized beyond its binary name.
  g_set_prgname(APPLICATION_ID);

  return MY_APPLICATION(g_object_new(my_application_get_type(),
                                     "application-id", APPLICATION_ID, "flags",
                                     G_APPLICATION_NON_UNIQUE, nullptr));
}
