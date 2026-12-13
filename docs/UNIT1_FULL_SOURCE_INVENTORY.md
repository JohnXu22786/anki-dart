# Unit 1: pinned AnkiDroid source and Flutter parity inventory

> **Historical source inventory.** This document records the pinned
> AnkiDroid 2.25.3 code and the Unit 1 comparison baseline. Any Unit 17 status,
> Web Core blocker, or “remaining acceptance” language below is archival, not
> the current plan gate. The approved V2 plan keeps Web on SQLite/WASM and
> IndexedDB; use [`UNIT25_FINAL_AUDIT.md`](UNIT25_FINAL_AUDIT.md) for current
> feature and platform acceptance.

## Scope and reproducibility

This is a source inventory for the official `ankidroid/Anki-Android` checkout
at tag `v2.25.3`, commit
[`d9bf072f814a0c37d30a694192593b31ff2df875`](https://github.com/ankidroid/Anki-Android/tree/d9bf072f814a0c37d30a694192593b31ff2df875).
It was read from `/workspace/anki-android-upstream`; no upstream files were
modified. The compared application baseline is `JohnXu22786/anki-dart` at
`4c527fcf9e47adf47681f173768a060f16d3d22a` (`origin/main`, the assigned Unit 1 base).
The curated file hashes remain in `apps/anki/ANKIDROID_SOURCE.sha256`; this
document provides release-wide counts and coverage beyond that subset.

Reproduce the inventory against that checkout with:

```sh
git -C /workspace/anki-android-upstream rev-parse HEAD
git -C /workspace/anki-android-upstream describe --tags --exact-match
sed -n '/^include(/,/^)/p' /workspace/anki-android-upstream/settings.gradle.kts
find /workspace/anki-android-upstream/AnkiDroid/src/main -type f | wc -l
find /workspace/anki-android-upstream/AnkiDroid/src/main/res -type f -name '*.xml' | wc -l
find /workspace/anki-android-upstream/AnkiDroid/src/main/res -maxdepth 1 -type d -name 'values-*' | sort
find /workspace/anki-android-upstream/AnkiDroid/src/main/java/com/ichi2/anki -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort
find /workspace/anki-android-upstream/anki-common/src/main/kotlin/com/ichi2/anki/common/destinations -maxdepth 1 -type f -name '*.kt' -printf '%f\n' | sort
python3 -c 'import xml.etree.ElementTree as E; r=E.parse("/workspace/anki-android-upstream/AnkiDroid/src/main/AndroidManifest.xml").getroot(); ns="{http://schemas.android.com/apk/res/android}"; print({t: len(r.findall(".//" + t)) for t in ("activity", "activity-alias", "service", "receiver", "provider")}); print({t: [x.get(ns + "name") for x in r.findall(".//" + t)] for t in ("activity", "activity-alias", "service", "receiver", "provider")})'
```

The counts below mean: 11 projects explicitly included by the root Gradle
settings (including the nested `common:android` project); 2,637 files under
`AnkiDroid/src/main`; 1,892 Android resource XML files under
`AnkiDroid/src/main/res`; 27 manifest activities, 3 activity aliases, 3
services, 11 receivers, and 2 providers. The locale scan counts 82 locale
value directories that hold the same 15 XML resource families, excluding
Android configuration qualifiers (`values`, `values-land`, `values-night`,
`values-sw360dp`, `values-sw600dp`, `values-v29`). These are directory/file
counts, not a claim that every string is present or fully translated.

## Complete Gradle project inventory

Root `settings.gradle.kts` includes every project below. `buildSrc` has its
own build, but is build logic and is not an included application project.
`AnkiDroid` is the only product application module; the other module rows are
classified so their existence is not mistaken for a user-visible app flow.

| Gradle path | Directory / primary evidence | Classification | Parity consequence |
| --- | --- | --- | --- |
| `:AnkiDroid` | `AnkiDroid/build.gradle`; `AnkiDroid/src/main` | Product app plus Android host | User-facing flows and adapters are audited in the component and flow tables below. |
| `:anki-common` | `anki-common/build.gradle.kts`; `src/main/kotlin/.../common/destinations` | App-support library | Shared destination contracts are product-flow evidence; Android `Intent` conversion remains host behavior. |
| `:api` | `api/build.gradle.kts` | Integration API | External app/API entry points are integration surfaces, not independent screens; retain only compatible cross-platform behavior. |
| `:baselineprofile` | `baselineprofile/build.gradle.kts` | Performance tooling | Macrobenchmark/profile generation is tooling, out of product-flow parity scope. |
| `:common` | `common/build.gradle.kts` | App-support library | Kotlin common utilities/contracts; only user-visible shared behavior maps to a feature. |
| `:common:android` | `common/android/build.gradle.kts` | Android host support | Android permissions, locale, preferences, context, threading and UI helpers belong to host adapters. |
| `:compat` | `compat/build.gradle.kts` | Compatibility support | Compatibility wrappers are implementation support; preserve required behavior through target platform APIs. |
| `:libanki` | `libanki/build.gradle.kts` | Core/backend bridge | JNI/native backend boundary; scheduling, collection algorithms and generated protocol behavior are Core-owned. |
| `:lint-rules` | `lint-rules/build.gradle.kts` | Developer tooling | Custom lint checks are not product flows. |
| `:vbpd` | `vbpd/build.gradle.kts` | UI support library | ViewBinding delegate plumbing; no distinct product behavior to port. |
| `:widgets` | `widgets/build.gradle.kts` | Product surface + Android host | Launcher widgets and configuration/action behavior are product features; widget provider and broadcast mechanics are Android adapters. |

## Android app entry points and host components

Primary declaration: `AnkiDroid/src/main/AndroidManifest.xml`. Android
components below expose either app-owned flows or system integration. Framework
entry mechanics (activity lifecycle, `Intent`, provider permissions, alarms,
foreground services and widgets) are host-owned; they do not imply a Flutter
flow exists.

| Declaration | Count and manifest names | Flow status in Flutter baseline | Concrete remaining work / boundary |
| --- | --- | --- | --- |
| Activities | 27: `ManageSpaceActivity`, `IntentHandler`, `DeckPicker`, `StudyOptionsActivity`, `CardBrowser`, `ManageNotetypes`, `AllPermissionsExplanationActivity`, `PermissionsActivity`, `NoteTypeFieldEditor`, `Reviewer`, `AccountActivity`, `MultimediaActivity`, `PreferencesActivity`, `Info`, `IntentHandler2`, `AnkiDroidCrashReportDialog`, `SingleFragmentActivity`, `ConfigAwareSingleFragmentActivity`, `NoteEditorActivity`, `CardViewerActivity`, `CardTemplateEditor`, `CardTemplateBrowserAppearanceEditor`, `SharedDecksActivity`, `IntroductionActivity`, `DeckPickerWidgetConfig`, `CardAnalysisWidgetConfig`, `InstantNoteEditorActivity` | **partial** for shared flows; **host-adapter** or **out of scope** for Android-only settings/system screens | Implement missing reachable product screens and workflows listed in the flow matrix. Storage permission explanations, crash dialog plumbing, framework configuration screens and widget configuration need native adapters or explicit target support; do not count an unconnected model projection as a route. |
| Activity aliases | 3: `CardBrowserContextMenuAction`, `CardBrowserDeepLink`, `AnkiCardContextMenuAction` | **partial / host-adapter** | Add platform route-request adapters and connect supported browser/card context actions; alias/exported-component declarations stay platform-specific. |
| Services | 3: AndroidX `SystemForegroundService`, AndroidX `AppLocalesMetadataHolderService`, `AnkiDroidWidgetSmall.UpdateService` | **host-adapter / out of scope** | Flutter reminder/notification and platform-localization integrations require per-target adapters. AndroidX services are infrastructure, not independent app flows. |
| Receivers | 11: `AnkiDroidWidgetSmall`, `CopyToClipboardReceiver`, `AddNoteWidget`, `DeckPickerWidget`, `CardAnalysisWidget`, `WidgetPermissionReceiver`, `DayRolloverAlarm`, `SdCardReceiver`, `NotificationService`, `SnoozeService`, `BootService` | **partial / host-adapter** | Complete reminder tap, permission, boot/reboot recovery, rollover, media-mount, clipboard and widget action adapters where supported. Broadcast delivery and alarm scheduling remain host mechanisms. |
| Providers | 2: `CardContentProvider`, AndroidX `FileProvider` | **host-adapter** | Implement scoped media/file URI delivery and grant semantics for app routes through each platform's file-sharing adapter; Android provider registration is out of scope elsewhere. |

### Declared intent and external action families

The complete manifest action set is `APPWIDGET_CONFIGURE`,
`APPWIDGET_UPDATE`, `BOOT_COMPLETED`, `MAIN`, `MEDIA_EJECT`, `MEDIA_MOUNTED`,
`PROCESS_TEXT`, `SEND`, `TIMEZONE_CHANGED`, `TIME_SET`, `TTS_SERVICE`, `VIEW`,
`VIEW_PERMISSION_USAGE`, `VIEW_PERMISSION_USAGE_FOR_PERIOD`,
`android.speech.RecognitionService`, `com.ichi2.anki.DO_SYNC`,
`com.ichi2.widget.ACTION_ROLLOVER`, `com.ichi2.widget.UPDATE_WIDGET`, and
`org.openintents.action.CREATE_FLASHCARD`. Declared categories are `BROWSABLE`,
`DEFAULT`, `LAUNCHER`, `MONKEY`, and `MULTIWINDOW_LAUNCHER`. Data filters cover
HTTP/HTTPS browsing; `.apkg`, `.colpkg`, `.tsv`, `.csv`, and `.txt` file patterns
across HTTP, HTTPS, `content`, and `file` schemes; the `anki://x-callback-url/browser`
deep link; archive MIME types `application/apkg`, `application/colpkg`,
`application/vnd.anki`, `application/x-apkg`, and `application/x-colpkg`;
`application/octet-stream`; tabular/text MIME types `text/tab-separated-values`,
`text/comma-separated-values`, `text/csv`, `text/tsv`, and `text/plain`; and
image MIME types `image/jpg`, `image/jpeg`, `image/png`, `image/ico`,
`image/webp`, `image/tiff`, `image/gif`, and `image/svg`. The `<queries>` section separately declares TTS, HTTP(S)
viewing, plain-text process-text, and speech-recognition visibility. See
`AnkiDroid/src/main/AndroidManifest.xml` for exact per-filter MIME, scheme, host,
path and export constraints. Implement cross-platform URI parsing, import/share
semantics and route dispatch behind adapters; Android export flags, categories,
task stacks and system permission protocol remain native mechanics. See
`api/src` for corresponding inter-app API contracts.

## Navigation declarations and app flow groups

AnkiDroid's destination model is in
`anki-common/src/main/kotlin/com/ichi2/anki/common/destinations/` and its
Android conversion is `AnkiDroid/src/main/java/com/ichi2/anki/navigation/AnkiDroidNavigator.kt`.
The shared declarations cover launcher, browser, card info, changelog, CSV
import, deck options, note editor, preferences, review deck, statistics and
study options; Android code additionally has scheduling-reminder navigation.
There is no single XML navigation graph; screen destinations are composed from
these Kotlin contracts, manifest filters, and feature-specific activity,
fragment and menu code. Concrete destination declarations are: `LauncherDestination`; `ChangelogDestination`; `BrowserDestination.Open`, `.ToDeck`, `.ScrollToCard`, and `.Search`; `CardInfoDestination`; `CsvImporterDestination`; `DeckOptionsDestination` (with `DeckOptionsEntry` as its entry payload); `NoteEditorDestination.AddNote`, `.ImageOcclusion`, `.AddInstantNote`, `.EditNoteFromPreviewer`, `.AddNoteFromReviewer`, `.AddNoteFromCardBrowser`, `.EditSelection`, `.CopyNote`, and `.PassArguments`; `PreferencesDestination.Root`, `.Advanced`, and `.Accessibility`; `ReviewDeckDestination.CurrentDeck` and `.ExternalLaunch`; `StatisticsDestination`; and `StudyOptionsDestination`. These 25 concrete destination variants (plus the deck-options entry payload) are app-flow or app-entry contracts; the intent conversion and activity/task-stack execution are Android host adapters. Their corresponding Flutter state is reachable only for the five shell routes and nested dialogs/screens listed below; there is no direct route yet for several source destination families, including changelog, CSV import, preferences, card info, and study options. The Flutter root at `apps/anki/lib/app_router.dart` supplies `StartupShell` as the single root,
while its restorable shell stack in `startup_shell.dart` allows `home`,
`profiles`, `decks`, `browser`, and `reminders`. Feature screens in
`apps/anki/lib/` include `DeckPickerScreen`, `CardBrowserScreen`,
`CardBrowserPreviewScreen`, `ReviewerScreen`, `NoteEditorScreen`,
`CardTemplateEditorScreen`, `DeckOptionsEditor`, `StatisticsScreen`, and
`ReviewRemindersScreen`; deck description, filtered-deck options, export, and
text-export dialogs are nested flows. App service boundaries are declared in
`app_services.dart` and `app_contracts.dart`: startup and profile persistence,
collection runtime, Deck Picker repository, Card Browser controller, text and
package export, file import, text-export delivery, external route requests,
reminder taps/scheduling/notifications, app lifecycle coordination, reviewer
audio/TTS/video/voice files, and browser preview JavaScript are represented by
interfaces or host/service modules. Several services have explicit unavailable
or no-op defaults, so their interface or a Dart projection alone does not prove
the product operation is connected. Any such projection without a reachable
screen and backend action remains partial.

| Flutter surface or service family | Current evidence | Classification and remaining gap |
| --- | --- | --- |
| Root startup and shell routes | `AppRouter` → `StartupShell`; current stack includes home, profiles, decks, browser, reminders, and global preferences | **partial**: the dated current reconciliation below records connected screens and the remaining source-flow gaps; changelog, study options, and other Android-only destinations are not inferred from baseline route evidence. |
| Screens and nested flows | Deck Picker, Browser/Previewer, Reviewer, note/template editors, Deck Options, Statistics, Card Info, database/media checks, Empty Cards, reminders, import/export and preferences | **partial**: screen presence is not end-to-end parity; see the current crosswalk and feature-specific audits below. |
| Startup/profile/collection services | `StartupService`, `ProfileRepository`, `CollectionRuntime`, `SharedProfileRuntime`, `ProfileManager` | **host-adapter / partial**: contracts exist; platform storage and backend configuration remain required for a working release. |
| Deck and browser operations | `DeckPickerRepository`, `CollectionDeckPickerRepository`, `CardBrowserController`, `CollectionCardBrowserController` | **partial**: connected operations are documented in feature rows; unsupported actions fail explicitly or remain unavailable. |
| File and export services | `ImportFile`, `import_file.dart`, `CollectionTextExport`, `TextExportDelivery`, package-export helpers | **partial / host-adapter**: local text and package slices exist; full package import/export, URI acquisition and cross-platform delivery remain in Unit 13. |
| Platform route and lifecycle | `AppRouteRequestSource`, `AppReminderTapSource`, `AppLifecycleCoordinator`; native, web and stub collection-runtime implementations | **host-adapter / partial**: browser launch and reminder tap contracts exist; host delivery and complete external action coverage remain. |
| Reminder and media | `ReviewReminderService`, notification adapters, reviewer audio/TTS/video/voice modules, previewer JavaScript | **host-adapter / partial**: service presence does not establish each target's permission, delivery, playback, recording or renderer parity. |
| Localization | 85 ARB catalogs and supported locale entries; generated Dart localizations; reminder-specific localization | **verified checkpoint**: the merged Unit 16 gate covers 1,001 keys / 85 locales with 0 unresolved keys; this is a key-coverage result, not a claim that every Android resource family is a Flutter product string. |

| AnkiDroid product flow and source families | Flutter evidence at baseline | Status | Exact remaining migration work |
| --- | --- | --- | --- |
| First run, collection/profile startup, main Deck Picker (`startup`, `multiprofile`, `deckpicker`; `DeckPicker`, `IntroductionActivity`) | `startup_shell.dart`, `profile_manager.dart`, `shared_profile_runtime.dart`, `deck_picker_screen.dart` | **partial** | Complete restore/recovery and route lifecycle coverage for all added screens; surface startup/import/account entry where supported and keep state safe through suspend/resume. |
| Deck browsing, create/rename/delete, deck description/options, filtered/custom study (`deckpicker`, `filtered`, `dialogs/customstudy`, `DeckOptions`) | `deck_picker_screen.dart`, `deck_picker_repository.dart`, `deck_options_editor.dart`, `deck_description_editor.dart`, `custom_study_*` | **partial** | Audit every picker menu action at call site and connect remaining operations to persisted collection APIs, including confirmation, error/result, counts and last-deck behavior; retain Core ownership of scheduling. |
| Review queue, answer, undo, timer, auto advance (`reviewer`, `scheduling`, `CardMediaPlayer`, `AutoAdvance`) | `reviewer_screen.dart`, `reviewer_session_controller.dart`, `reviewer_math.dart` | **partial** | Finish answer/control settings, session restore/suspend, undo/redo, lifecycle-safe navigation and full queue handoffs against Core. |
| Card display, media, typed answer and gestures (`cardviewer`, `multimedia`, `multimediacard`, `web`, `reviewer`) | `reviewer_screen.dart`, `reviewer_card_audio.dart`, `reviewer_video.dart` | **partial** | Complete connected text/cloze/HTML/image/audio/video/math rendering, answer input and behavior across platforms; native WebView/media/keyboard mechanics use host adapters. |
| Card Browser, query/search, sorting/columns, bulk actions and preview (`browser`, `browser/search`, `previewer`, `CardBrowser`, `CardViewerActivity`) | `card_browser_screen.dart`, `collection_card_browser_controller.dart`, `card_browser_preview_screen.dart`, `card_browser_preview.dart` | **partial** | Complete source-compatible launch arguments, saved browser settings/columns/fields, row refresh and sort; complete reviewer actions and JavaScript/media parity; local preview audio playback is already connected. |
| Note editing, tags, note types, instant-add (`noteeditor`, `notetype`, `tags`, `instantnoteeditor`) | `note_editor_screen.dart`; gap reports `NOTE_ADD_GAP_REPORT.md`, `NOTE_UPDATE_GAP_REPORT.md` | **partial** | Reach create/edit/convert/manage-notetype/instant-note flows from app navigation; finish fields/tags/media UI, duplicate handling, persisted operations and undo. |
| Card templates and appearance (`CardTemplateEditor`, browser appearance editor) | `card_template_editor_screen.dart`; `lib/src/card_template_*` projections | **partial** | Load/save real templates, preview rendered output, add/remove/reorder, restore stock templates, insert fields, handle failures, and make the editor reachable from note-type management. |
| Statistics, card info, database check and media check (`pages`, `mediacheck`, `DatabaseCheck`, `StatisticsDestination`) | `statistics_screen.dart`, database-check callback/result surface in Deck Picker; `docs/DATABASE_CHECK_PORTING_MAP.md` | **partial** | Add reachable statistics and card-info routes and connect report/data flows; finish collection-backed integrity/media checks with progress, results and error states. |
| Import, export, backup, sharing, sync, account and shared decks (`import`, `export`, `sync`, `account`, `shareddeck`, `IntentHandler`) | `import_file.dart`, `collection_text_export.dart`, `text_export_delivery.dart`, app collection services | **partial** | Complete URI/file picking and delivery, package import/export/backup, sync/login/conflict/retry and shared-deck routes, with platform file/share/credential adapters and Core calls. |
| Preferences, permissions, help/info, changelog (`preferences`, `settings`, `security`, `Info`, `PreferencesActivity`) | profile/settings configuration and app localization; no complete preferences route inventory | **partial / host-adapter** | Inventory and connect user settings that affect supported flows (reviewer, browser, accessibility, media, sync, notification); Android-specific permission pages and settings intents remain adapters. |
| Reminders, notification taps, background scheduling (`reviewreminders`, `notifications`, `worker`) | `review_reminder_service.dart`, `review_reminder_notifications.dart`, `review_reminders_screen.dart`, persisted tap routing in `startup_shell.dart` | **partial / host-adapter** | Flutter reminder content and tap routing exist; notification delivery, permissions, scheduling/recovery and action coverage remain target adapter work. |
| Widgets and add-note/share shortcuts (`widget`, `widgets`, `instantnoteeditor`) | Android host widget providers and configuration actions read/write through the active profile's Core-backed Deck Picker; see Unit 15 implementation and Android instrumentation evidence in the migration ledger | **Android host adapter delivered; cross-target parity not applicable** | Keep Android widget refresh, rollover and provider lifecycle on the host. These Android launcher widgets do not imply a homescreen widget feature on other supported targets. |
| Analytics, crash reporting, developer utilities and test-only pages (`analytics`, `logging`, `exception`, `AnkiDroid/src/test`, `baselineprofile`) | No equivalent product flows required | **out of scope / infrastructure** | Do not port internal diagnostics, crash SDK wiring, benchmarks or test fixtures as app features; provide comparable operational telemetry only where target policy calls for it. |

This coverage table is interpreted with the approved queue in
[`ANKIDROID_PARITY_MATRIX.md`](ANKIDROID_PARITY_MATRIX.md): code projections,
callbacks and models do not count as a done route unless a user can reach a
collection/backend action and observe the result.

## Current source-family reconciliation (2026-12-09)

The inventory and flow table above preserve the Unit 1 baseline snapshot. This
reconciliation checks the pinned AnkiDroid 2.25.3 source at
`d9bf072f814a0c37d30a694192593b31ff2df875` against current main after PR #421,
`4d70ecffef99b83691e05c1aaf519f66f853e1d2` (PR #420's Core routes merged at
`8f7e428726d35226d4122ccfcaefce3184657e59`). Rows below describe evidenced
connections and exact remaining boundaries; they do not promote a Dart model
or callback to an integrated flow.

| Pinned source family / flow | Current app evidence | Current classification and concrete remaining work |
| --- | --- | --- |
| Startup, profiles, Deck Picker (`DeckPicker`, `DeckPickerViewModel`, multiprofile) | `StartupShell`, profile/collection runtime, Deck Picker; PR #420 routes native Core collapse, undo/redo, CRUD, descriptions, filtered-deck operations and unbury through Core. Current-main CI and targeted Core repository/integration tests cover the merged paths. | **Connected slices; broader flow partial.** PR #421 now verifies Core review-history and changed-preference readbacks. Lifecycle/external-route coverage and Web's separate SQLite runtime remain target-specific. |
| Deck Options and scheduler (`DeckOptions`, `DeckConfig`, filtered options) | Native Core services handle DeckConfig/settings load/save, simulation, workload, optimal retention, legacy evaluation and FSRS parameter compute/optimization. PR #421's native integration creates review history through Core Scheduler and reads changed values back after reload. | **Unit 17 acceptance passed; broader parity partial.** CI passed on the PR and push heads. Web continues to use SQLite; remaining 2.25.3 controls are listed in the feature matrix. |
| Reviewer, card display and media (`Reviewer`, `CardViewer`, multimedia, scheduling) | Shared Reviewer session uses the active collection; review answers, rendered card content, local media, audio/video/voice and MathJax have app paths and focused tests. | **Partial.** Undo/session restore, remaining settings/effects and target lifecycle/media details remain in feature rows; scheduler algorithms remain Core-owned. |
| Browser, preview and JS (`CardBrowser`, search, `PreviewerFragment`, `AnkiDroidJsAPI`) | Native Core preview, mark/flag, bulk operations and media reads use Core. The Chromium smoke verifies script execution, DOM changes, MathJax and the documented show-answer bridge. | **Partial.** Browser launch/settings/columns remain in the gap report. `AbstractFlashcardViewer.handlePostRequest(returnDefaultValues=true)` makes Reviewer-only JS requests default/no-mutation in Previewer; separate `PreviewerFragment.processAction()` / `PreviewerViewModel` mark and flag actions remain available. |
| Import/export/account/sync (`Import`, `BackendExporting`, sync/account) | [`UNIT13_IMPORT_SYNC_AUDIT.md`](UNIT13_IMPORT_SYNC_AUDIT.md) records native APKG/COLPKG/CSV import, APKG/text export, login, sync/media sync, upload/download, progress and abort through Core. | **Native flows connected; Web gap.** Web remains SQLite/WASM and does not expose Core package/CSV import, Core export or sync. |
| Statistics and maintenance (`StatisticsDestination`, `DatabaseCheck`, `MediaCheck`, Empty Cards, Card Info) | Current app routes expose Statistics, database/media checks, Empty Cards and Card Info where their providers are available; native collection calls use Core services. | **Connected slices; feature parity partial.** Verify target availability, result/progress/error behavior and remaining reports against the linked port maps; Web does not gain native Core-only calls. |
| Preferences, reminders and Android widgets (`PreferencesActivity`, reminder workers, `:widgets`) | [`UNIT3_GLOBAL_PREFERENCES_MATRIX.md`](UNIT3_GLOBAL_PREFERENCES_MATRIX.md) maps the source preference controls and identifies live app consumers. Reminder routes/adapters and Android widget providers are present; widget counts refresh from the active Core profile. | **Mixed app/host boundary.** Remaining settings must have real consumers; notification delivery and widget lifecycle remain host-owned. Android preference values are not automatically imported from AnkiDroid's package-private store. |
| Whole-collection reset | Pinned 2.25.3 app source contains reset-card-progress actions in Card Browser/AnkiDroidJS but no user-facing whole-collection reset flow. Pinned Core has no safe close/reset/reopen API. | **No source product flow to port.** Do not report whole-collection reset as a parity defect. Keep reset-card-progress (a separate, user-visible action) classified with card operations. |
| Web collection/runtime | Current Web runtime remains SQLite/WASM with IndexedDB; release build and browser first-run/profile-switch/reopen smoke pass. | **Material architecture decision open.** Pinned Core WASM build is blocked by `getrandom`/`mio` plus native filesystem SQLite, multi-thread Tokio, networking and absent browser host APIs. Enabling Core requires a target-specific Core/runtime split and browser storage/network/async host; details are in the PLAN2AUTO ledger. |

PR #420 merged at `8f7e428726d35226d4122ccfcaefce3184657e59` after both exact-head
workflows passed (876 app tests passed, 1 skipped; Web and native platform
builds plus Android packaged Core bridge instrumentation passed). PR #421 then
merged the real-history and preference-readback integration at
`4d70ecffef99b83691e05c1aaf519f66f853e1d2`; its push and PR workflows
`48248810131` / `48248844609` both passed, with 877 app tests passed and 1
skipped. The merge-triggered main push run `48253713768` completed SUCCESS on
the merge SHA, with all jobs including Android API 35 emulator instrumentation
passing. Unit 17 history/readback acceptance is now verified, but the Web Core
architecture decision remains unresolved. See
[`UNIT17_FINAL_PARITY_GATE.md`](UNIT17_FINAL_PARITY_GATE.md).

## Major AnkiDroid source package groups

All direct package directories under
`AnkiDroid/src/main/java/com/ichi2/anki/` at this commit are represented below.
The direct package names are `account`, `analytics`, `android`, `backend`,
`browser`, `cardviewer`, `contextmenu`, `deckpicker`, `dialogs`, `exception`,
`export`, `filtered`, `i18n`, `instantnoteeditor`, `introduction`, `jsaddons`,
`logging`, `mediacheck`, `model`, `multimedia`, `multimediacard`,
`multiprofile`, `navigation`, `noteeditor`, `notetype`, `notifications`,
`pages`, `preferences`, `previewer`, `progress`, `provider`, `receiver`,
`recorder`, `reviewer`, `reviewreminders`, `scheduling`, `security`,
`servicelayer`, `services`, `settings`, `shareddeck`, `snackbar`, `startup`,
`sync`, `tags`, `ui`, `utils`, `web`, `widget`, `widgets`, `workarounds`, and
`worker`. This grouping is an audit index rather than a claim that each package
is a separate user feature.

| Package group | Primary concerns | Classification |
| --- | --- | --- |
| `account`, `shareddeck`, `sync`, `export` | account, shared-deck, synchronization and export flows | Product; backend and platform adapter boundaries apply |
| `deckpicker`, `filtered`, `scheduling`, `reviewer`, `previewer`, `browser` | deck management, study, preview, browser and scheduling UI | Product; Core owns scheduler/search algorithms |
| `noteeditor`, `notetype`, `instantnoteeditor`, `tags`, `multimediacard`, `multimedia`, `recorder`, `web`, `cardviewer` | note/card editing and content/media rendering | Product; media/file/system APIs are host adapters |
| `pages`, `dialogs`, `contextmenu`, `snackbar`, `progress`, `ui` | screens and shared presentation | Product UI; Android widget/lifecycle mechanics are host-owned |
| `preferences`, `settings`, `security`, `notifications`, `reviewreminders`, `services`, `worker`, `receiver`, `provider`, `widget`, `widgets` | settings, permissions, scheduled work, notifications, providers and widgets | Mixed product behavior and Android host services |
| `backend`, `model`, `servicelayer`, `exception` | backend bridge, data models, service layer and failures | Core/backend contracts plus app error presentation |
| `startup`, `multiprofile`, `navigation`, `introduction` | launch, profile setup and navigation | Product flow plus Android `Intent`/activity adapter |
| `analytics`, `logging`, `jsaddons`, `utils`, `android`, `workarounds`, `i18n` | telemetry, diagnostics, add-ons, helpers, platform workarounds and locale utilities | Mixed infrastructure/host support; audit user-observable behavior only |

## Android string-resource families and Flutter locale comparison

`AnkiDroid/src/main/res/values/` is the source baseline and includes 36 XML
files. Each of the 82 localized `values-*` directories contains the same 15
product string/resource files: `01-core.xml`, `02-strings.xml`, `03-dialogs.xml`,
`04-network.xml`, `05-feedback.xml`, `06-statistics.xml`, `07-cardbrowser.xml`,
`08-widget.xml`, `09-backup.xml`, `10-preferences.xml`, `11-arrays.xml`,
`16-multimedia-editor.xml`, `17-model-manager.xml`,
`18-standard-models.xml`, and `20-search-preference.xml`. Locale directories are:

`af`, `am`, `ar`, `az`, `be`, `bg`, `bn`, `ca`, `ckb`, `cs`, `da`, `de`, `el`,
`eo`, `es-rAR`, `es-rES`, `et`, `eu`, `fa`, `fi`, `fil`, `fr`, `fy`, `ga`,
`gl`, `got`, `gu`, `heb`, `hi`, `hr`, `hu`, `hy`, `ind`, `it`, `iw`, `ja`,
`ka`, `kk`, `km`, `kn`, `ko`, `ku`, `ky`, `lt`, `lv`, `mk`, `ml`, `mn`,
`mr`, `ms`, `my`, `nl`, `nn`, `no`, `or`, `pa`, `pl`, `pt-rBR`, `pt-rPT`,
`ro`, `ru`, `sat`, `sc`, `sk`, `sl`, `sq`, `sr`, `sv`, `ta`, `te`, `tgl`,
`th`, `ti`, `tr`, `tt`, `ug`, `uk`, `ur`, `uz`, `vi`, `zh-rCN`, `zh-rTW`.

The Flutter localization source `apps/anki/lib/l10n/` currently has 85
`app_*.arb` catalogs and 85 entries in `AppLocalizations.supportedLocales`,
covering the 82 Android locale directories plus generic `es`, `pt`, and `zh`
locale fallbacks. Generated localization Dart files and ARB catalogs are not a
string-by-string proof of parity: Unit 16 must compare each app-owned source
string, plural and parameter behavior, and coverage for every migrated feature.
`review_reminder_localizations.dart` is an additional app-specific localization
surface. Android-only theme/layout/configuration resources are outside this
shared localization inventory. Resource files for Android themes, layout
qualifiers, non-product tooling, and framework labels are not automatically
part of shared Flutter localization. Android source includes 36 default-value
XML files and 1,892 total resource XML files, so string totals must not be
inferred from the XML-file count.

## Inventory boundary and approved queue

Source ownership is separated as follows:

- **App-owned behavior:** user-facing screen flow, state changes, actions,
  confirmation/error/result UI, preferences and localization; this must have a
  reachable Flutter route and real collection/backend action to count as done.
- **Host adapter:** Android Activity/Fragment/Intent, content URI, provider,
  notification, permission, widget, media device, lifecycle and OS scheduling
  mechanics. Port the behavior needed by a supported target, not Android APIs.
- **Core/backend-owned:** scheduling algorithms, collection logic, protocol and
  generated backend behavior. Flutter calls the supported backend boundary.
- **Tooling/test/infra:** lint, benchmarks, test fixtures, build helpers and
  diagnostics do not become user-facing migration work.
- **Third-party content:** media/deck content and external service implementation
  are not AnkiDroid app code to reproduce; only app-owned integrations are in
  scope.

Unit 1 inventory and parity-ledger freeze is complete. Units 2–17 remain as
listed in the approved migration plan and parity matrix; this document does
not add, remove, or reprioritize feature work. This source inventory is pinned
to 2.25.3 and does not claim equivalence with later releases.
