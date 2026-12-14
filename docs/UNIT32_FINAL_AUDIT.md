# AnkiDroid migration audit through Unit 32

The audited application revision is `552bdef`, after PRs #433–#443. The
[parity ledger](ANKIDROID_PARITY_MATRIX.md) identifies the pinned AnkiDroid
2.25.3 and Anki Core sources. [Unit 25](UNIT25_FINAL_AUDIT.md) records the
earlier baseline.

## What works

A user can create and study cards in the shared Flutter app on all six
targets. The five native targets use one Dart interface to the packaged Core
bridge. Web stores data locally in SQLite/WASM and IndexedDB. V3 added no
per-platform copies of the screens and no new server. A single parity
percentage would conflate UI tests, service tests, and unsupported operations.

## Platform evidence

The jobs in [native CI](https://github.com/JohnXu22786/anki-dart/actions/runs/49221882609)
run the same [acceptance test](../apps/anki/integration_test/platform_acceptance_journey_test.dart).
It creates a temporary collection and deck, adds and edits a Basic note,
and searches via shared services. It opens the card from Deck Picker, reveals
the edited answer and presses Good in Reviewer. After reopening it checks one
repetition, exports APKG, removes the temporary note, imports the package and
compares both fields. Only the study portion drives the native Flutter UI.
The other operations bypass OS pickers.

| Target | Runtime exercised | What remains unverified |
| --- | --- | --- |
| Android | Emulator, packaged bridge instrumentation and shared journey | Physical notification timing, battery restrictions and OEM behavior |
| iOS | Simulator, bridge smoke and shared journey | Signed device install, file provider and background behavior |
| Windows | Desktop runner, Core integration tests and shared journey | Installer and OS dialogs |
| macOS | Desktop runner, Core integration tests and shared journey | Distribution signing, sandbox permissions and OS dialogs |
| Linux | Desktop runner under Xvfb, Core integration tests and shared journey | Other window managers and distribution packaging |
| Web | Chromium, release Flutter UI and separate SQLite/WASM browser tests | Safari, Firefox, eviction, private browsing and crash durability |

The [Web CI run](https://github.com/JohnXu22786/anki-dart/actions/runs/49222566972)
executes the [Flutter journey](../apps/anki/tool/web_lifecycle_smoke.cjs).
It creates a deck and note, searches, edits the answer, flips and grades,
checks the downloaded text file and verifies exactly one Good rating in
Card info after reload. It imports a CSV via the file chooser, reloads again,
and filters the two cards. It also exercises profile isolation, concurrent
tabs and snapshot recovery. The [storage journey](../packages/anki_collection_sqlite/tool/web_persistence_smoke.dart)
independently checks APKG media bytes, rollback, conflicts and reopen.
These tests use disposable data. They do not send an account or a collection
to AnkiWeb.

## Changes and boundaries

| Unit and merged PRs | Evidence and scope | Remaining boundary |
| --- | --- | --- |
| 26 · #433 | [Capability matrix](../apps/anki/docs/feature-capabilities.md) and localized unavailable states distinguish Core, server and host dependencies. | Shared deck discovery and Web account, sync and media sync require additional services. |
| 27 · #435, #437 | Local CSV/TSV preview, mapping, duplicate handling and transaction tests. Legacy APKG imports stage media and reject incompatible input before applying it. | One deck and note type per text batch. Only bounded legacy layout, schema 18 and compatible Basic notes for Web APKG. See the matrix for exact limits. No Web COLPKG restore. |
| 28 · #434 | Profile backup history, selection and confirmation. Native restore verifies the selected entry and streams it to staging. Web switches to a validated local generation and attempts rollback on failure. | Web snapshots exclude media and stay in the same browser origin. They cannot protect against clearing site data. Full-disk and power-loss behavior needs device tests. |
| 29 · #436 | Core saved-filter configuration, existing-note conversion using Core mapping, image insertion, template and Image Occlusion editor work. Tests cover lost creation responses and invalid models. | No claim of a complete custom mapping UI, identical mask tooling or all template variants. SQLite structural template edits and existing-note conversion remain gated. |
| 30 · #438–#440 | Profile-aware restoration, exact-card safety, SQLite commit tracking and real Core Preview response-loss tests. Reminder retries preserve live alarms. Local review totals and media reports are read-only. Simulated sync failures cover cancellation, delayed saves and media-only retries. | Settings are shared, but scheduled notification delivery currently uses the Android adapter. Local media analysis omits CSS and templates. No live sync, credential, destructive conflict or server outage test. |
| 31 · #441–#443 | Native and browser journeys above, plus [adaptive tests](https://github.com/JohnXu22786/anki-dart/actions/runs/49221969475) for Arabic focus traversal, touch reveal, mouse grading, rotation, dark theme and 200% text. Fixed a JavaScript random-bound overflow that prevented Reviewer startup. | Widget semantics do not certify physical keyboards, screen readers or every device geometry. |
| 32 | Reconciled the capability matrix, app guide and historical audit pointers against code and run evidence. | The limitations above remain explicit when interpreting the results. |

## Quality checks

The V3 diff from `75a7e15` through `552bdef` passes `git diff --check`.
Inspection of the changed Dart code found no new unimplemented stubs or
per-platform screen forks. The unavailable Deck Picker repository explicitly
reports a disconnected runtime. Host-specific file, storage and notification
adapters remain necessary. Shared preference consumers include the app router
(theme and locale), Browser (font size and media names) and Reviewer (buttons
and gestures). Delivery and process interruption still require physical-device
testing. A green build alone cannot establish full AnkiDroid parity.

### Local regression at `552bdef`

- The root Dart suite passed 2,861 tests. The eight packages under
  `packages/` passed 1,301 tests in total. Each ran `dart analyze lib test`
  and `dart test`.
- In `apps/anki`, Flutter analysis was clean. With
  `ANKI_CORE_BRIDGE_LIBRARY` pointing to the compiled native bridge,
  `flutter test` passed 997 tests and skipped one browser-only case.
  Running `flutter test --platform chrome test/text_export_web_adapter_test.dart`
  passed that case in Chromium.
- The platform CI runs linked above tested the individual changes. The
  [combined application workflow](https://github.com/JohnXu22786/anki-dart/actions/runs/49236242384)
  passed 14 jobs and failed the Chromium search check. The imported row
  remained visible after keyboard submission. The revised smoke test selects
  the focused field, verifies the input and clicks Search. It passed six
  consecutive local runs. See [PR #444](https://github.com/JohnXu22786/anki-dart/pull/444)
  for separate CI results on the revised test.
