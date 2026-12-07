# Unit 13 import, export, sync, and account audit

The shared Deck Picker now has a platform file-selection route for APKG,
COLPKG, CSV, and text files. `file_picker` supplies a selected file handle;
the app validates its extension/name, passes the plugin's cross-platform
single-use byte stream through `ImportFile` to the optional
`AppServices.importFile` callback, and does not retain the URI/path or buffer
the full file. The callback must consume the stream once.
Picker cancellation is a no-op. File-read/backend failures are visible and can be
retried; a successful callback reloads the active deck list and displays its
summary. This route does not implement an importer: default `AppServices`
leaves that callback unset and reports the existing unavailable state.

## Source and backend contract

- AnkiDroid 2.25.3 `ImportViewModel.kt::triggerImportAdd/Replace` is mapped to
  `lib/src/import_action_routing.dart`; those functions only forward an action
  and original path to a host subscriber. `Import.kt` owns the Android content
  URI/file adapter, and its import execution remains host-side.
- `packages/anki_backend_protocol/proto/anki/import_export.proto` defines
  Core `ImportExportService` and `BackendImportExportService` requests. Main
  now also includes a pinned Anki Core native host bridge
  (`apps/anki/rust/anki_core_bridge`) and Dart FFI transport
  (`apps/anki/lib/core_backend_transport.dart`) that can invoke descriptor
  indexed protobuf methods. This is a transport foundation, not an import
  integration: the default platform runtime does not create the transport,
  `CollectionRuntime` does not open Core on the active collection, and SQLite
  remains the collection writer. The bridge README documents Linux as the
  currently built and executed CI target; Android, iOS, macOS, and Windows
  packaging still need their native libraries, while Web explicitly has no
  Core transport.
- `packages/anki_collection_sqlite` implements detached APKG export and text
  export. It has no APKG/COLPKG/CSV importer, collection-package export, or
  reset API. `apps/anki/lib/app_services.dart` already connects APKG and
  note/card text export to those existing operations; collection-package
  export is still rejected as unsupported.
- `packages/anki_backend_protocol/proto/anki/sync.proto` defines login,
  status, sync, full upload/download, abort, and media RPC contracts. The
  native transport can call these services, and the bridge supports concurrent
  progress/abort calls, but the app has no sync host service, secure credential
  store, or typed progress/error/retry UI. `CollectionSqliteStorage` cannot
  execute these RPCs.
- Profile switching exists, but neither `ProfileRepository` nor
  `CollectionRuntime` offers collection reset/deletion semantics. Reusing
  profile deletion or file deletion would not be a safe substitute for Core's
  reset and migration contract.

## Required host integration to finish Unit 13

The host integration must connect a Core backend to the active collection
without allowing simultaneous SQLite and Core connections, and make the
transport available in the platform runtime. Import/export requests use file
paths, whereas the shared picker currently exposes a single-use byte stream;
the host must safely materialize that stream for the duration of Core's call
and remove the temporary file on success, failure, or cancellation. Export
requests likewise need host-owned output-file delivery. The host must then
implement the generated import/export and sync service contracts, bridge
progress and abort events, and store sync auth in a platform secure store. No
checked-in reset service contract or app reset operation exists; reset needs a
Core-owned close/reset/reopen lifecycle contract before a safe route can be
added. These gaps must be filled before enabling default import, sync, or reset
success paths; no operation should claim success before its Core call completes.
