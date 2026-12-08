<!--
Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
SPDX-License-Identifier: GPL-3.0-or-later
-->

# Anki Flutter app

The shared Flutter app provides first-run storage onboarding, an active-profile
home, profile selection, creation, and renaming, plus the responsive Deck
Picker, filtered-deck options UI, and Card Browser on Android, iOS, web,
Windows, macOS, and Linux. The root `anki_dart` package remains headless pure
Dart; `apps/anki` depends on it through a local path dependency.

`AppServices` injects storage/startup, profile, and deck picker repository
boundaries. The Deck Picker renders deck trees, counts, and filtered-deck
options; it delegates selection, study, deck operations, and filtered-deck
building to the injected `DeckPickerRepository`. On SQLite-backed targets,
default app services connect it to the active SQLite collection for deck
hierarchy, due-count projection, selection, collapse, normal-deck creation, and
several collection-backed actions. Linux uses Core for its collection; the
existing SQLite-backed app repositories report that they are unavailable there.
The shared Card Browser and Reviewer screens also exist, but the remaining work
is to connect and complete their full collection-backed flows and platform
integrations. Some unconfigured services and unsupported actions
still report explicit unavailable errors. See the
[`AnkiDroid parity matrix`](../../docs/ANKIDROID_PARITY_MATRIX.md) for the
current source-to-feature status and remaining feature queue.

The Deck Picker can select APKG, COLPKG, CSV, and text files through the
cross-platform file picker and forwards the selected file as a single-use byte
stream through the optional `AppServices.importFile` callback. The callback
must consume that stream once. A host connected to the active collection's
import backend must supply the callback; the default collection SQLite adapter
does not implement package/CSV import. Canceling the picker leaves the
collection unchanged; callback and file-read errors are shown with a retry
action. Sync/account/reset backend gaps are documented in
[`UNIT13_IMPORT_SYNC_AUDIT.md`](../../docs/UNIT13_IMPORT_SYNC_AUDIT.md).
The shared Dart profile manager chooses the default profile, generates unique
IDs, and runs ordered profile-switch safety checks. The default app services
persist onboarding completion, ordered profile records, and active-profile
selection through `shared_preferences` on Android, iOS, macOS, Linux, Windows,
and Web. Corrupt state and storage failures are surfaced instead of being
treated as a fresh install. Startup opens the active profile's collection and
exposes a retry when opening fails. SQLite-backed targets apply schema
migrations and first-create defaults; Linux lets Core open and migrate its
collection. Profile switching flushes and closes the old collection before
persisting the target, then opens the target collection.
Corrupt or incompatible collection files are surfaced without deleting them.
The repository reads each profile's open collection at the point of use, so
profile switching changes the collection seen by the Deck Picker without
rebuilding the application services.

The profile flow follows AnkiDroid 2.25.3 at pinned commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. See the root
[`ANKIDROID_UPSTREAM.md`](../../ANKIDROID_UPSTREAM.md) and
[`NOTICE.md`](../../NOTICE.md) for source and license provenance.

`AppServices.collections` owns one initialized, profile-scoped collection.
Linux uses pinned Anki Core in the app support directory. Android, iOS, macOS,
and Windows continue using the native SQLite adapter until the Core library is
packaged for each target. Web uses the `sqlite3.wasm` asset and an
IndexedDB-backed virtual file system. The stable location is derived from the
profile ID, not its editable display name.
Closing or switching profiles preserves the database. On Web, the SQLite
runtime flushes committed writes when the app becomes inactive, hidden, paused,
or detached; the IndexedDB driver is experimental and does not guarantee crash
durability. Linux Core commands are awaited through the backend transport.
The pinned Core host bridge is in `rust/anki_core_bridge`, with its Dart
transport in `lib/core_backend_transport.dart`. It forwards protobuf service
bytes and JSON DB-command bytes unchanged and owns backend and collection
lifetime through a panic-contained C ABI. On Linux, `CollectionRuntime` opens
Core as the only collection owner and preserves a one-time copy of an existing
Dart-owned collection before Core can migrate it in place. Core service and DB
command bytes are available through the runtime. Linux SQLite-backed app
repositories remain explicitly unavailable until their operations are
connected to Core; they never open a second writer against the Core-owned
collection. The pinned Backend API exposed by the bridge does not include the
CollectionService Undo operation, so app undo is unavailable on Linux for now.
The Linux Flutter bundle builds and includes the bridge library.
Android, iOS, macOS, and Windows remain on their SQLite runtime until target
libraries and packaging are implemented and verified. Web remains on the
experimental SQLite path and the Core transport returns an explicit unsupported
result. The pinned Core build depends on native SQLite/filesystem, multi-thread
Tokio, and native networking, so Web needs a separate browser host design. The
bridge README records build evidence and the Web follow-up architecture.
The SQLite runtime's schema opening and first-create callbacks follow
Anki Core's pinned `rslib/src/storage/sqlite.rs`; it supplies localized default
names and timezone/ID callbacks to the schema and SQLite packages. The current
deck-picker and Reviewer repositories use those SQLite APIs and remain
available on SQLite-backed platforms. On Linux, those repositories remain
unavailable until Core service operations replace their SQLite calls. Remaining
picker actions, Reviewer settings and session recovery still need their complete
app flows.
The source file hashes and exact AnkiDroid/Core references are in
[`ANKIDROID_SOURCE.sha256`](ANKIDROID_SOURCE.sha256) and the root
[`ANKIDROID_UPSTREAM.md`](../../ANKIDROID_UPSTREAM.md).

Reviewer cards render Core-produced question and answer HTML in Flutter,
including rendered fields, cloze markup, and authored HTML. The screen resolves
local bitmap `<img>` references, `[sound:]` tags, and `<audio>` references
through the active collection's media reader. Local audio becomes ordered
playback links, while `<video>` tags use the video playback registry. Inline
and block `<anki-mathjax>` fragments use the cross-platform TeX renderer.
Remote media stays remote; missing local image/audio data leaves its source
markup intact, and invalid TeX stays visible as its original expression.
Audio and video playback use the app's Flutter media plugins, with player
teardown owned by the Reviewer session. The pinned AnkiDroid audiovisual
behavior mapping is in the Reviewer media row of the root
`ANKIDROID_UPSTREAM.md`; the Reviewer renderer does not depend on Android
WebView. Unit 15 does not need a new media adapter for these paths.

Card Browser previews use the `webview_all` platform adapter for card sides
containing scripts. The Previewer bridge permits only `signal:show_answer`,
`ankidroid://show-answer`, and existing `playsound:q:<index>` /
`playsound:a:<index>` audio links. Hints and ordinary DOM changes run inside
the isolated card document. The AnkiDroid `AnkiDroidJS`
API is not installed in this Previewer: card/deck metadata queries, mark and
flag changes, TTS/STT, answer ratings, bury/suspend/reset/set-due, note tag
changes, and Reviewer UI actions are unavailable. `pycmd`, reviewer answer
ease, type-answer focus/input, reload-card, and Android intent commands are
also unavailable; none are forwarded to the Reviewer or simulated. The
renderer is pinned to `webview_all` 1.5.5. Linux builds use WebKitGTK 4.1 and
require `libwebkit2gtk-4.1-dev` to build; the matching WebKitGTK runtime library
is required to run. Windows script previews use the system Microsoft Edge
WebView2 runtime. Script cards containing
`<anki-mathjax>` use the bundled MathJax 3.2.2 TeX-to-SVG renderer so formulas
remain available offline.

Reviewer voice answers use the `record` plugin on Android, iOS, macOS, Linux,
Windows, and Web. Recordings stay in the platform temporary directory and are
deleted when the card changes, the app becomes inactive, or the Reviewer closes.
Web uses WAV output to cover the MediaRecorder formats available across Safari,
Chrome, and Firefox. Android and Apple builds declare microphone permission at
the point of use.
Linux builds require GStreamer development headers (`libgstreamer1.0-dev` and
`libgstreamer-plugins-base1.0-dev` on Debian/Ubuntu) for the existing Linux
audio player. Reviewer text-to-speech uses the system `espeak-ng` executable at
runtime; install it separately (for example, `sudo apt install espeak-ng` on
Debian/Ubuntu). The app remains installable without it, and Reviewer speech
reports an install hint when the executable is missing. Linux uses an exact
configured voice when espeak-ng lists it for the selected locale; otherwise it
uses the locale's first listed voice, matching AnkiDroid's locale fallback.
Recording also requires the PulseAudio utilities `parecord`, `pactl`, and
`ffmpeg` on `PATH` at runtime, with PulseAudio or PipeWire providing a
microphone source. Web requires browser microphone permission and a secure
context. Desktop systems must have a usable microphone input device.

The Web SQLite binary is the `sqlite3.wasm` release artifact matching the
locked `sqlite3` 3.9.1 package. Its SHA-256 and the bundled MIT license copy
are recorded in `SOURCE.sha256`; license text is in `LICENSES/sqlite3-MIT.txt`.

## Localization

Use the app's custom delegates when configuring a `MaterialApp`:

```dart
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';

MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
)
```

`AppLocalizations.localizationsDelegates` contains Flutter's standard
localization delegates. The app-specific `appLocalizationsDelegates` also
falls back to English framework strings for locales Flutter does not support.
The app router uses this custom list.

## Development

Use Flutter **3.47.9** with its bundled Dart **3.13.7**. From the repository
root:

```sh
cd apps/anki
flutter doctor -v
flutter pub get
flutter analyze
flutter test
```

To run the shell, use `flutter run -d <device>` with a device reported by
`flutter devices`. For example, `flutter run -d chrome` runs the Flutter shell
on web; it does not make the existing root Dart package's platform-dependent
helpers web-compatible.

To exercise the Web collection lifecycle in a real browser, build and serve the
Web app, then run `node tool/web_lifecycle_smoke.cjs` from `apps/anki`. The
script requires Node.js, Playwright, and Chromium; set
`CHROMIUM_EXECUTABLE_PATH` when Chromium is not installed at Playwright’s
default path, or `ANKI_WEB_BASE_URL` to use another local server URL. It covers
first-run creation, profile switch (which flushes and closes the previous
collection), and reopening the selected profile after reload.

Build commands are `flutter build apk --debug`, `flutter build web`,
`flutter build linux --debug`, `flutter build windows --debug`,
`flutter build macos --debug`, and `flutter build ios --no-codesign`.

Platform builds need the matching host tooling: Android SDK and JDK for
Android, Xcode on macOS for iOS and macOS, GTK 3 development libraries plus
Clang/CMake/Ninja, Rust/Cargo, and `protoc` for Linux, and Visual Studio with
the Desktop development with C++ workload for Windows. GitHub Actions uses
matching hosted runners; Linux installs its GTK, Rust and protobuf build
dependencies in the workflow.

To exercise the sandboxed Web card-script renderer in Chromium, start
`flutter run -d web-server --target tool/previewer_js_smoke.dart --web-port 8787`
and run `node tool/previewer_js_smoke.cjs` from another terminal. The smoke
checks that card JavaScript changes its DOM and that the isolated frame can
request the Previewer show-answer action. Set `CHROMIUM_EXECUTABLE_PATH` when
Chromium is not on Playwright's default path.
