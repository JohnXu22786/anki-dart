# Unit 92: diagnostics and exclusions

This audit covers the Unit 72 inventory's `excluded`, `platform-limited`,
`unreachable`, and diagnostic/developer-option records. Counts in Unit 72 are
source occurrences, not independently implemented features. An excluded row is
not counted as parity.

## Release and privacy policy

The application release surface has no developer menu, crash trigger, database
corruption/locking action, arbitrary JavaScript debugging switch, synthetic
collection generator, or analytics debug action. These can crash the app,
modify user data, expose content, or change execution privileges. They belong
only in isolated developer builds and test fixtures. Do not add remote crash
reporting or analytics uploads as a substitute: collection content, note text,
media paths, credentials, and sync data must not enter diagnostic output.

Check Database shows progress, repair counts, a corruption explanation or a
localized retry message. The failure dialog no longer prints raw exceptions.
See apps/anki/test/deck_picker_screen_test.dart. No support report is sent.
The local_report_test.dart suite covers local statistics and media, not crash
telemetry. Unit 117 also redacts backup history and automatic backup exceptions. Other dialogs require separate checks.
Do not share screenshots without checking them for private details.

## Reviewed source locators

| Source locator / capability | Decision and reason | Safe alternative / current status |
| --- | --- | --- |
| `AnkiDroid/src/main/res/xml/preferences_developer_options.xml`: developer enablement, HTML JavaScript debugging, crash trigger, analytics debug, DB lock/corrupt FSRS/path actions, synthetic collection fill, WIP toggles | Excluded from release: destructive, privilege-changing, test-only, or privacy-sensitive. | Keep absent from release UI. Use isolated fixtures and local developer logs. Generic user recovery/support path remains a follow-up. |
| `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt`, `.../preferences/reviewer/ViewerAction.kt`, `.../res/menu/reviewer.xml`, `.../res/xml/preferences_reviewer_controls.xml`: `USER_ACTION_1..9` | Excluded: arbitrary scripts are outside the safe command set and cannot be made portable by a shared UI. | Preserve explicit built-in reviewer commands only; arbitrary command execution is not implemented. |
| `AnkiDroid/src/main/res/menu/card_browser_multiselect.xml`: Grade now / Set due date | The old inventory marked both Core-only. The current controller supports both on SQLite as well. | Use gradeSelectedNow or setSelectedDueDays on supported local selections. Other bulk scheduling actions may still require Core. |
| `AnkiDroid/src/main/res/menu/media_check_menu.xml`: Empty trash | Platform-limited: source action dispatches Core service; availability depends on the provider. | media_check_screen.dart offers confirmed purge on supported providers. |
| `AnkiDroid/src/main/res/xml/preferences_backup_limits.xml`: backup retention intervals/counts | Platform-limited: Core preference semantics differ from browser snapshot hours/days policy. | Core retention is opt-in. Web snapshots have separate limits. |
| `AnkiDroid/src/main/res/xml/preferences_sync.xml`: AnkiWeb account / official service | Platform-limited: depends on official service access, credentials, and host permissions. | Do not collect credentials or emulate official sync. Use self-hosted sync or file exchange. AnkiWeb authorization is unverified. |

## Follow-up plan

1. Keep release diagnostics local, redacted, and opt-in; add no network sink.
2. Add a generic error/support surface only when it can ensure user review and
   explicit sharing, and test that collection/user data is excluded.
3. Revisit platform-limited rows when the shared Core APIs or official service
   contract become available. Until then they remain pending, not implemented.
4. Keep destructive test controls in non-release fixtures and verify release
   builds cannot expose them.

Unit 72's historical classifications are evidence locators only; this review
records current policy and does not convert excluded or unsupported rows into
implemented parity.


## Excluded locator accounting

The following 36 rows are the exact excluded records in `docs/UNIT64_GAPS.tsv`. Reproduce with `awk -F '\t' '$0 ~ /excluded/ {print}' docs/UNIT64_GAPS.tsv`; exclusions remain excluded parity and do not enter implementation totals. The row-level source location and reason are summarized here so each exclusion can be audited.

| Kind | Source locator | Occurrence | Identifier | Reason | Safe status |
| --- | --- | ---: | --- | --- | --- |
| command | AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt:59 | 59 | USER_ACTION_1 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt:60 | 60 | USER_ACTION_2 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt:61 | 61 | USER_ACTION_3 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt:62 | 62 | USER_ACTION_4 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt:63 | 63 | USER_ACTION_5 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt:64 | 64 | USER_ACTION_6 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt:65 | 65 | USER_ACTION_7 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt:66 | 66 | USER_ACTION_8 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt:67 | 67 | USER_ACTION_9 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/preferences/reviewer/ViewerAction.kt:66 | 66 | USER_ACTION_1 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/preferences/reviewer/ViewerAction.kt:67 | 67 | USER_ACTION_2 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/preferences/reviewer/ViewerAction.kt:68 | 68 | USER_ACTION_3 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/preferences/reviewer/ViewerAction.kt:69 | 69 | USER_ACTION_4 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/preferences/reviewer/ViewerAction.kt:70 | 70 | USER_ACTION_5 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/preferences/reviewer/ViewerAction.kt:71 | 71 | USER_ACTION_6 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/preferences/reviewer/ViewerAction.kt:72 | 72 | USER_ACTION_7 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/preferences/reviewer/ViewerAction.kt:73 | 73 | USER_ACTION_8 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| command | AnkiDroid/src/main/java/com/ichi2/anki/preferences/reviewer/ViewerAction.kt:74 | 74 | USER_ACTION_9 | excluded | No arbitrary script execution; built-in safe commands remain available. |
| menu | AnkiDroid/src/main/res/menu/reviewer.xml:47 | 47 | @+id/user_action_1 | excluded | No arbitrary script binding; built-in safe commands remain available. |
| menu | AnkiDroid/src/main/res/menu/reviewer.xml:48 | 48 | @+id/user_action_2 | excluded | No arbitrary script binding; built-in safe commands remain available. |
| menu | AnkiDroid/src/main/res/menu/reviewer.xml:49 | 49 | @+id/user_action_3 | excluded | No arbitrary script binding; built-in safe commands remain available. |
| menu | AnkiDroid/src/main/res/menu/reviewer.xml:50 | 50 | @+id/user_action_4 | excluded | No arbitrary script binding; built-in safe commands remain available. |
| menu | AnkiDroid/src/main/res/menu/reviewer.xml:51 | 51 | @+id/user_action_5 | excluded | No arbitrary script binding; built-in safe commands remain available. |
| menu | AnkiDroid/src/main/res/menu/reviewer.xml:52 | 52 | @+id/user_action_6 | excluded | No arbitrary script binding; built-in safe commands remain available. |
| menu | AnkiDroid/src/main/res/menu/reviewer.xml:53 | 53 | @+id/user_action_7 | excluded | No arbitrary script binding; built-in safe commands remain available. |
| menu | AnkiDroid/src/main/res/menu/reviewer.xml:54 | 54 | @+id/user_action_8 | excluded | No arbitrary script binding; built-in safe commands remain available. |
| menu | AnkiDroid/src/main/res/menu/reviewer.xml:55 | 55 | @+id/user_action_9 | excluded | No arbitrary script binding; built-in safe commands remain available. |
| preference | AnkiDroid/src/main/res/xml/preferences_reviewer_controls.xml:58 | 58 | @string/user_action_1_key | excluded | No arbitrary script binding; built-in safe commands remain available. |
| preference | AnkiDroid/src/main/res/xml/preferences_reviewer_controls.xml:59 | 59 | @string/user_action_2_key | excluded | No arbitrary script binding; built-in safe commands remain available. |
| preference | AnkiDroid/src/main/res/xml/preferences_reviewer_controls.xml:60 | 60 | @string/user_action_3_key | excluded | No arbitrary script binding; built-in safe commands remain available. |
| preference | AnkiDroid/src/main/res/xml/preferences_reviewer_controls.xml:61 | 61 | @string/user_action_4_key | excluded | No arbitrary script binding; built-in safe commands remain available. |
| preference | AnkiDroid/src/main/res/xml/preferences_reviewer_controls.xml:62 | 62 | @string/user_action_5_key | excluded | No arbitrary script binding; built-in safe commands remain available. |
| preference | AnkiDroid/src/main/res/xml/preferences_reviewer_controls.xml:63 | 63 | @string/user_action_6_key | excluded | No arbitrary script binding; built-in safe commands remain available. |
| preference | AnkiDroid/src/main/res/xml/preferences_reviewer_controls.xml:64 | 64 | @string/user_action_7_key | excluded | No arbitrary script binding; built-in safe commands remain available. |
| preference | AnkiDroid/src/main/res/xml/preferences_reviewer_controls.xml:65 | 65 | @string/user_action_8_key | excluded | No arbitrary script binding; built-in safe commands remain available. |
| preference | AnkiDroid/src/main/res/xml/preferences_reviewer_controls.xml:66 | 66 | @string/user_action_9_key | excluded | No arbitrary script binding; built-in safe commands remain available. |

## Historical settings reachability

These 22 Unit 72 locators use the shared Flutter controls instead of the
upstream preference hierarchy. See apps/anki/lib/reviewer_controls.dart
(command labels), reviewer_screen.dart (dispatch), UNIT77.md and UNIT78.md.
These are manual bindings. Import of the old preference values is unverified.

| Upstream action occurrence | preferences_reviewer_controls.xml occurrence | Available alternative |
| --- | --- | --- |
| ViewerAction.kt 57, 58 | 21, 22 | Current and previous card info when the corresponding card is available |
| ViewerAction.kt 63 | 54 | Toggle auto advance in review |
| ViewerAction.kt 64, 105 | 39, 40, 41 | Record, replay and save via the voice controls, subject to microphone and host support |
| ViewerAction.kt 79 | 25 | Suspend note in review |
| ViewerAction.kt 81, 96–102 | — | Clear or toggle the seven flag colors in review |
| PreviewerAction.kt 18 | — | Assign back-only mode under preview shortcuts independently of review |

## Developer preference exceptions

In preferences_developer_options.xml, occurrences 1–8 and 11–17 cover the
developer gate, tests, containers and synthetic data. Use local test fixtures
for these. Occurrence 10 (dev_open_tts_voices) is useful outside development.
On Android, search system settings for Text-to-speech output and configure
the installed engine. Voice installation depends on the device engine. There
is no shared Flutter settings destination across browsers and native systems.
An in-app voice settings shortcut remains a gap. Recording is independent.
For occurrences 9 and 18–23 use the regular study completion, browser search,
reminder, profile and navigation surfaces where available. The experimental
layout switches and old toggle imports remain unverified.

## User consent

* preferences_general.xml 3, error_reporting_mode_key. No automatic crash
  submission or crash-report consent import. Read local failure guidance
  and run Check Database for integrity concerns. Report sharing is absent.
* preferences_general.xml 4, analytics_opt_in_key. No behavioral telemetry
  opt-in or event uploader. Existing local statistics stay available without
  enabling analytics. An old preference is never consent to a new recipient.

These decisions are independent of developer crash and debug controls.
They concern application reporting only, not operating system crash policies.
