# AnkiDroid migration through Unit 39

Revision `a0ab384` contains the six changes below. The [source ledger](ANKIDROID_PARITY_MATRIX.md)
pins AnkiDroid 2.25.3. The [previous audit](UNIT32_FINAL_AUDIT.md) describes
earlier features. The [capability matrix](../apps/anki/docs/feature-capabilities.md)
lists backend requirements. The app keeps one Flutter UI with Dart services,
native Core on five targets and SQLite/WASM with IndexedDB on Web.

## Changes and remaining limits

| Unit | Verified behavior | Scope |
| --- | --- | --- |
| [33](https://github.com/JohnXu22786/anki-dart/pull/445) | Browser search submits by button or Enter. Widget tests guard composing text. Chromium checks filtering after reload. | Physical IMEs and every keyboard layout remain unverified. |
| [34](https://github.com/JohnXu22786/anki-dart/pull/446) | Core suggests mappings for existing notes. Users can revise fields and card templates. Tests cover conflicts, cancellation, loss confirmation, retained card identity and review history. | SQLite explains why conversion is unavailable. |
| [35](https://github.com/JohnXu22786/anki-dart/pull/447) | SQLite Media Check includes static template and CSS references and flags uncertainty. | Read-only. Dynamic references can escape detection. Never use this report alone to delete files. |
| [36](https://github.com/JohnXu22786/anki-dart/pull/448) | A Web user can download a versioned database and media archive, then restore it into a fresh profile. Restore checks sizes and SHA-256 digests before switching stores. | The app-specific `.ankibackup` file is unencrypted and limited to 128 MiB total. Checksums detect corruption but cannot authenticate the sender. Local snapshots still exclude media. Web cannot restore COLPKG. |
| [37](https://github.com/JohnXu22786/anki-dart/pull/449) | Both backends preview draft front, back and CSS with a sample note when available. Tests cover c2-only samples, error selection, narrow screens and leaving with unsaved edits. | Diagnostics cover common template errors. SQLite rendering has a limited filter set. Structure changes require Core. |
| [38](https://github.com/JohnXu22786/anki-dart/pull/450) | Native users can select, move, resize, add and delete rectangular masks, then undo or redo before applying to the draft. Core tests reload geometry and check the retained card ID. | Standard rectangles only, through c500. Unknown shapes or parameters block visual editing. Removing a mask can leave an empty Core card. The editor avoids reusing its number. |

## Six-target evidence

The [push](https://github.com/JohnXu22786/anki-dart/actions/runs/49397634641)
and [pull request](https://github.com/JohnXu22786/anki-dart/actions/runs/49397674992)
workflows for #450 passed 15 checks each. They repeat the same suite.
The [native journey](../apps/anki/integration_test/platform_acceptance_journey_test.dart)
uses shared services to create a deck, add, edit and find a note, then drives
Deck Picker and Reviewer to reveal the edited answer and grade it Good.
It reopens the collection, checks the repetition count and exercises an APKG
export, deletion and reimport. The journey bypasses OS file pickers.

| Target | Environment | Evidence boundary |
| --- | --- | --- |
| Android | Emulator and packaged bridge | Physical battery and OEM restrictions untested |
| iOS | Simulator and packaged bridge | Signed installation and device file providers untested |
| Windows | Desktop runner | Installer and native dialogs untested |
| macOS | Desktop runner | Distribution signing and sandbox access untested |
| Linux | Desktop under Xvfb | Other window managers and packaging untested |
| Web | Release build in Chromium | Safari, Firefox, eviction and private mode untested |

The [browser journey](../apps/anki/tool/web_lifecycle_smoke.cjs) uses Flutter
semantics, keyboard input, a file chooser and downloads. It checks grading
after reload, injects a portable restore failure and verifies rollback, then
checks restored media bytes in a new download. The binary fixture is seeded
directly in IndexedDB. The [SQLite browser test](../apps/anki/tool/web_persistence_browser_smoke.cjs)
separately checks persistence and legacy APKG behavior.

Widget tests cover 320 and 1000 pixel conversion layouts, template tab
semantics and error focus, and 320 pixel touch, second-pointer and mouse
gestures for masks. These checks do not establish full screen reader access
or keyboard-only mask positioning. Server-backed Web sync, real accounts,
universal notifications and physical device certification remain outside V4.

## Local regression

- Static analysis passed in the app, Dart root and eight packages.
- The root suite passed 2,861 tests. Models, protocol, storage, schema,
  SQLite, timing, parser and search SQL passed 561, 7, 31, 16, 600, 10,
  17 and 59 respectively, for 4,162 Dart tests in total.
- With the native bridge loaded, 1,023 Flutter tests passed. The one
  Web-only export adapter test skipped on the VM passed separately in Chromium.
- The first release browser run opened Add note while leaving Browser.
  Unit 39 now waits for the expected deck row before using the Add menu.
  The corrected lifecycle journey and separate SQLite browser run passed.
