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
boundaries. The shared Flutter UI includes Deck Picker, Reviewer, Card Browser,
note/template editors, statistics, and maintenance tools, with collection
operations wired through the active profile runtime where supported. Android,
iOS, macOS, Windows, and Linux use the pinned Anki Core native bridge as the
sole collection owner; Web uses the SQLite/WASM adapter with IndexedDB. Core
owns collection operations on native targets, while Flutter owns shared
presentation and navigation. Unsupported actions return explicit errors. The
[`AnkiDroid parity matrix`](../../docs/ANKIDROID_PARITY_MATRIX.md) records
verified migration areas and remaining platform or product gaps.
The Unit 39 [final migration audit](../../docs/UNIT39_FINAL_AUDIT.md) is the
current summary of feature support and the evidence level on each target.

Native Core targets connect APKG, COLPKG, and CSV imports and APKG/text exports
to Anki Core. Sync is offline by default. Never use AnkiWeb account
credentials here. The [service terms](https://ankiweb.net/account/terms) restrict third-party access. Open the shared deck catalog in an external browser and import your downloaded APKG. Web supports local CSV/TSV mapping,
bounded legacy APKG import with compatible Basic notes, text/APKG export,
review and profile-scoped snapshots. Snapshots exclude media. A separate
portable Web backup includes the database and media in one unencrypted
`.ankibackup` file (128 MiB total). Keep it private. Only this app reads it. See the
[capability matrix](docs/feature-capabilities.md) for format and size limits.
Web cannot open COLPKG backups or sync with AnkiWeb. See [self-hosted transfers](docs/self-hosted-sync.md). Native sync and the optional same-origin snapshot bridge
require separately configured servers. The pinned Core bridge cannot currently compile for
`wasm32-unknown-unknown`: `getrandom` lacks its JavaScript backend in the
locked dependency graph, and the bridge also depends on native filesystem,
path discovery, multithreaded Tokio, and networking APIs. The bridge README
records the exact target check and blocker. Web never reports these operations
as successful when they are unavailable. Pinned AnkiDroid 2.25.3 includes
reset-card-progress actions but no user-facing whole-collection reset flow; the
pinned Core API also has no safe whole-collection reset contract. See
[`UNIT13_IMPORT_SYNC_AUDIT.md`](../../docs/UNIT13_IMPORT_SYNC_AUDIT.md) for the
exact boundaries.
The shared Dart profile manager chooses the default profile, generates unique
IDs, and runs ordered profile-switch safety checks. The default app services
persist onboarding completion, ordered profile records, and active-profile
selection through `shared_preferences` on Android, iOS, macOS, Linux, Windows,
and Web. Corrupt state and storage failures are surfaced instead of being
treated as a fresh install. Startup opens the active profile's collection and
exposes a retry when opening fails. Web SQLite applies schema migrations and
first-create defaults; native targets let Core open and migrate the collection.
Profile switching flushes and closes the old collection before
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
Native targets package pinned Anki Core in the app support directory. Web uses
the `sqlite3.wasm` asset and an IndexedDB-backed virtual file system. The stable
location is derived from the profile ID, not its editable display name.
Closing or switching profiles preserves the database. On Web, the SQLite
runtime flushes committed writes when the app becomes inactive, hidden, paused,
or detached; the IndexedDB driver is experimental and does not guarantee crash
durability. The pinned Core host bridge is in `rust/anki_core_bridge`, with its
Dart transport in `lib/core_backend_transport.dart`. It forwards protobuf
service bytes and JSON DB-command bytes unchanged and owns backend and
collection lifetime through a panic-contained C ABI. Each native target opens
Core as the only collection owner and preserves a one-time copy of an existing
Dart-owned collection before Core can migrate it in place. Web remains on the
experimental SQLite path: the pinned Core build depends on native
SQLite/filesystem, multi-thread Tokio, and native networking, so Web needs a
separate browser host design. The bridge README records native build evidence
and the Web follow-up architecture.
The SQLite runtime's schema opening and first-create callbacks follow
Anki Core's pinned `rslib/src/storage/sqlite.rs`; it supplies localized default
names and timezone/ID callbacks to the schema and SQLite packages used by Web.
Native Deck Picker and Browser actions use Core services, including collection
undo/redo, filtered-deck actions, card preview and bulk changes. Remaining
unsupported items are listed in the parity matrix with their platform boundary.
Historical Unit 17 evidence: PR #420's native Core routing slice is merged on
main at
`8f7e428726d35226d4122ccfcaefce3184657e59`. Exact-head push and PR CI both
passed, including app tests (876 passed, 1 skipped), Web and native platform
builds, and Android packaged Core bridge instrumentation. PR #421 verified FSRS
computation/optimization against real Core review history and saved Deck
Options readback; its exact-head push and PR CI both passed at head
`2941cb312e24decbfefabebce7b6091d8d265ac2` (877 app tests passed, 1 skipped),
and it merged at `4d70ecffef99b83691e05c1aaf519f66f853e1d2`. The old Unit 17
gate's conclusion that Web Core was required is superseded by the approved V2
decision to keep Web on SQLite/WASM + IndexedDB. This is an intentional
platform backend boundary, not a pending migration gate. See the
[`Unit 39 final audit`](../../docs/UNIT39_FINAL_AUDIT.md) for current status and
[`UNIT17_FINAL_PARITY_GATE.md`](../../docs/UNIT17_FINAL_PARITY_GATE.md) for
archived technical evidence.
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
the isolated card document. The AnkiDroid `AnkiDroidJS` Reviewer API is not
installed in this Previewer. Pinned AnkiDroid's
`AbstractFlashcardViewer.handlePostRequest()` invokes Reviewer-only JS requests
in default-value/no-mutation mode when displaying a Previewer card. This
describes JavaScript requests only; separate Previewer UI actions such as
marking or flagging a card remain available through
`previewer/PreviewerFragment.kt::processAction()` and its view model. `pycmd`, reviewer answer ease,
type-answer focus/input, reload-card, and Android intent commands are not part
of the shared bridge and are not forwarded to the Reviewer. The renderer is pinned to
`webview_all` 1.5.5. Linux builds use WebKitGTK 4.1 and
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
collection), reopening the selected profile after reload, and a blocked
IndexedDB startup followed by a successful retry. CI also compiles
`packages/anki_collection_sqlite/tool/web_persistence_smoke.dart` and runs it in
Chromium through `tool/web_persistence_browser_smoke.cjs`; this checks note
editing, search, review logging, profile-isolated collection and media storage,
media export, APKG generation, snapshots, and persistence after reopen.

## Platform acceptance evidence

The five native jobs run the same [Core journey](integration_test/platform_acceptance_journey_test.dart).
The test creates a temporary collection and deck, adds and edits a note, and
searches through shared services. It then opens Reviewer from Deck Picker,
reveals the edited answer, grades once, reopens the collection, and checks the
saved repetition count. It exports APKG, removes the note from the disposable
collection, imports the package and checks both fields. OS file pickers and
real sync accounts are outside this test.

The [Chromium lifecycle test](tool/web_lifecycle_smoke.cjs) drives the release
Flutter UI, checks the downloaded text export and CSV chooser, and verifies a
single Good rating in Card info after reload. A separate SQLite browser test
covers legacy APKG round trips, media and rollback. See the
[acceptance report](../../docs/UNIT39_FINAL_AUDIT.md) for evidence and limits.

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
