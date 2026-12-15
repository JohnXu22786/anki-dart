# AnkiDroid 2.25.3 reverse inventory

This is the migration baseline at anki-dart `40f1a16`. The
[occurrence index](UNIT48_INVENTORY.tsv) covers eight runtime modules at
[the pinned commit](https://github.com/ankidroid/Anki-Android/tree/d9bf072f814a0c37d30a694192593b31ff2df875).
It is frozen so subsequent units can report changes against a stable denominator.

## Reproduction

Use an unmodified checkout or archive at the linked commit. From the Dart repository run

```sh
python3 tool/audit_ankidroid.py --upstream /path/to/Anki-Android --check
python3 -m unittest discover -s tool -p test_audit_ankidroid.py
```

Omit `--check` to regenerate from source. The offline test checks the committed
index and local evidence paths. Neither command runs a device test.

There are 189 menu occurrences across 30 default files and the extra-large
deck picker variant, 289 preference nodes across 18 files including manage_space.xml (250 keyed, 237
distinct references), 101 manifest nodes, 128 command declarations and 380
action references, 14 deck context options and eight menu builder sites. The index also records 833 Kotlin/Java production files,
562 test, fixture and benchmark files, 175 page candidates and 21 background
functions or class candidates and nine database recovery choices and three conditional import choices. These counts overlap. A menu entry may also be a command,
a toolbar binding and a test subject. Dividing these counts cannot measure
feature completion.

Paths include the module name. Production and test source labels contain the SHA-256 hash. The modules are AnkiDroid, anki-common, api, common, compat, libanki, vbpd and widgets. XML occurrences count elements in preorder,
including the root. Source occurrences are one-based lines, with columns for
references. Separate selectors cover manifest declarations in main, play and
amazon, menu variants, custom preference tags, headers and keyless containers.
The four action lists are ViewerCommand, ViewerAction, PreviewerAction and
WhiteboardAction. References include repeated mentions, including those in
comments. Manifest activity names, class suffixes and direct base names identify page and worker candidates. All Kotlin/Java
files remain indexed even when a dynamic route has no recognizable class name.
Generated, reflective and programmatic entries need manual inspection. The
source index covers files rather than individual test methods.
The 513 enum candidates and 17 dialog list builders are additional leads.
These include internal states and dynamically populated choices. Inspect the
source before treating any candidate as a separate feature.

## Evidence and limits

Join the area column to the table below. Names in the first two evidence
columns refer to apps/anki/lib/*.dart and the third to apps/anki/test/*_test.dart.
The paths locate related code and tests, without claiming each row is covered.
The platform columns give **triage** for that area. The matching rules in
the generator are ordered hints. No row earns a verified pass by name.

- index records a source file only. unverified means evidence is missing. unknown has no verified equivalent.
- model identifies reusable Dart logic with no confirmed app route. gap flags
  missing app behavior to check before implementation. partial identifies a
  related screen with incomplete or untested equivalence.
- host identifies Android-specific integration. scheduled requires notification
  permission. conditional uses foreground checks for conditional reminders.
  foreground requires an open or resumed app.
- private means native self-hosted sync only. snapshot means opt-in whole
  collection Web transfers only. Neither grants third-party AnkiWeb access.

| Area | Entry | Service or state | Related test | Baseline observation |
| --- | --- | --- | --- | --- |
| ink | reviewer_screen | reviewer_session_controller | reviewer_screen | No drawing surface. Reuse root lib/src/whiteboard_drawing_history.dart, whiteboard_tool_state.dart and whiteboard_pen_color.dart. |
| review | reviewer_screen | reviewer_session_controller | reviewer_screen | Check command dispatch and actual grading. Previous card info and auto advance already have routes. |
| bindings | reviewer_screen | reviewer_input_preferences | reviewer_input_preferences | Stored binding keys are read. Verify editing, conflicts and text input focus separately. |
| display | global_preferences_screen | shared_profile_runtime | shared_preferences_screen | Existing theme and language choices do not establish card, image or button scaling. |
| study | global_preferences_screen | collection_runtime | core_collection_saved_config | Confirm scheduler settings affect the active collection after reopening. |
| retention | backup_history_screen | core_collection_flows | backup_history_native | Existing manual backup does not establish automatic retention. Protect old backups. |
| backup | backup_history_screen | portable_backup | portable_backup | Ordinary local snapshots exclude media. Check replacement and rollback independently. |
| batch | card_browser_screen | collection_card_browser_controller | collection_card_browser_controller | Bulk menu exposes suspend, bury, delete, mark and flags. Root browser_find_replace_plan and browser_reposition_plan are models. |
| editor | note_editor_screen | collection_card_browser_controller | note_editor_screen | Verify copy, formatting and per-field behavior beyond basic editing. |
| preview | card_browser_preview_screen | card_browser_preview | card_browser_preview_screen | Verify selected-row order and key assignments. |
| browser | card_browser_screen | collection_card_browser_controller | card_browser_screen | Search, columns and selection have routes. |
| template | card_template_editor_screen | collection_card_browser_controller | card_template_editor_screen | Compare stock restoration and sample rendering on both backends. |
| masks | occlusion_editor | collection_card_browser_controller | occlusion_editor | Shape editing does not imply a full image cropper. |
| system | app_router | android_home_widgets | android_home_widgets | Android widgets and shortcuts need host launch checks. Incoming shares need validation. |
| reminders | review_reminders_screen | review_reminder_service | review_reminder_service | Delivery varies with permission, app lifecycle and platform. |
| official | - | - | - | AnkiWeb account access is excluded on all targets. No credentials are accepted for this service. |
| sync | deck_picker_screen | core_collection_flows | self_hosted_sync | Manual, private transfers. No implicit background AnkiWeb worker. |
| catalog | shared_decks | import_file | shared_decks_handoff | External browsing with manual import. |
| files | deck_picker_screen | import_file | import_file | Core and browser package limits differ. |
| stats | statistics_screen | statistics_media_repository | statistics_screen | SQLite reports omit Core PDF export. |
| media | media_check_screen | statistics_media_repository | media_check_screen | Local trash is reversible and cannot be purged. |
| empty | empty_cards_screen | deck_picker_repository | empty_cards_screen | Verify deletion confirmation against collection state. |
| options | deck_options_editor | deck_picker_repository | deck_options_editor | Preserve filtered deck settings. |
| decks | deck_picker_screen | deck_picker_repository | deck_picker_screen | Check navigation, deck actions and long IDs. |
| diagnostics | - | - | - | Developer and debugging actions require separate product decisions. |
| recovery | startup_shell | collection_runtime | collection_runtime | Check retry, repair and recovery individually. Do not expose automatic deletion. |
| unmapped | - | - | - | No reliable link. Inspect the source before classifying as missing or inapplicable. |

For native persistence follow collection_runtime_platform_native.dart into
Core. Web uses collection_runtime_platform_web.dart, SQLite/WASM and IndexedDB.
Device preferences and profile state follow shared_profile_runtime.dart.
Local behavior tests and host evidence are distinct. See the
[capability matrix](../apps/anki/docs/feature-capabilities.md) for current limits.

The persistence column records a state boundary to inspect.
The upstream-collection marker refers only to AnkiDroid collection config.
An unverified cell is an explicit evidence gap. The related_test column uses the same
test suffix convention, with root: for the root Dart test directory.
For example, the JVM DeckPickerTest covers empty deck deletion and has a
related Dart test for exact-ID deletion and undo. The Android instrumented
DeckPickerTest checks phone and tablet study options and remains unpaired.
Matching a test file does not verify its full set of assertions. The option
rows preserve conditional entries for filtered and buried decks. The builder
rows identify programmatic menu sites even when their contents are dynamic.
