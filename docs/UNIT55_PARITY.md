# AnkiDroid migration review at c9593944

The [Unit 48 inventory](UNIT48_AUDIT.md) records source occurrences for
AnkiDroid 2.25.3. Multiple entries can describe one action and many mappings
remain unverified. Counting entries cannot yield a completion percentage.

## What users can do

Paths below are relative to [the Flutter app](../apps/anki/). Each row
identifies an implementation and a regression test for the workflow.

| Unit and PR | Workflow and limits | Evidence |
| --- | --- | --- |
| 49 · #461 | Draw, erase, undo and export a PNG during study. Drawing survives answer reveal and resets on a new card presentation. File destinations depend on the host. | `lib/reviewer_whiteboard.dart` · `test/reviewer_screen_test.dart` |
| 50 · #462 | Assign keyboard shortcuts, gestures and quick actions for review and preview. Conflicts require confirmation. A hardware keyboard is optional. | `lib/reviewer_controls.dart` · `test/card_browser_preview_screen_test.dart` |
| 51 · #463 | Adjust text, image zoom and rating buttons. Keeping the screen awake depends on host support and the active review route. | `lib/reviewer_display_preferences.dart` · `test/shared_preferences_screen_test.dart` |
| 52 · #464 | Duplicate a note as a draft, change case and preview literal replacements on selected notes. Immediate grading and manual due dates require Core. | `lib/collection_card_browser_controller.dart` · `test/note_editor_screen_test.dart` · `test/core_backend_integration_test.dart` |
| 53 · #465 | Configure study timing and inspect backup retention. Native cleanup requires opt-in. Manual, legacy and protected copies stay outside Core’s pruning directory. Browser snapshots run on collection open when enabled. Removing eligible browser snapshots requires confirmation. | `lib/study_preferences.dart` · `test/backup_policy_test.dart` · `test/backup_history_native_test.dart` |
| 54 · #466 | Confirm a dropped file or paste a table before import. Repeated deck launches within a frame are coalesced. This release adds no operating-system share extension. | `lib/deck_picker_screen.dart` · `test/deck_picker_screen_test.dart` · `test/collection_lifecycle_test.dart` |

## Platform differences

All six targets share the Flutter screens, file picker and table paste flow.
The five installed apps use the pinned native Core. The Web app uses
SQLite/WASM and IndexedDB scoped to the browser origin and profile.
Browser data can be lost when site storage is cleared. Export a copy before
clearing it. No official AnkiWeb access or new sync service is included.

| Target | File input and remaining verification |
| --- | --- |
| Android | Use the picker because temporary content URI access can expire before a drop is read. Check widgets and reminder permissions on a device. |
| iOS | Use the picker because the drop plugin has no iOS receiver. Verify background delivery on a device. |
| macOS | Single-file drops use security-scoped access when provided. Verify sandbox permissions on a Mac. |
| Windows | Single-file drops are supported. Verify shell integration and keyboard focus on Windows. |
| Linux | A failed portal transfer is rejected. Verify file access under the target desktop portal. |
| Web | A single dropped file uses a temporary object URL. Use the picker if the browser cannot provide a file entry. |

## Validation record

At c9593944 the upstream inventory check, 13 Python audit tests, Flutter
analysis, 359 focused Flutter tests and a release Web build passed locally.
The Flutter run included real Core collection restore, reviewer interaction,
browser edits, deck selection and lifecycle tests. No physical device was tested.

PRs #460–#464 each reached 30 successful checks, including retries.
On #465 the browser journey timed out waiting for the Good button to disappear
after rating. On #466 the Android VM disconnected while loading the journey.
Apple jobs also encountered cancellations. Those runs did not establish a
clean result for the combined branch. Check the current
[main workflows](https://github.com/JohnXu22786/anki-dart/actions?query=branch%3Amain)
for later results.
