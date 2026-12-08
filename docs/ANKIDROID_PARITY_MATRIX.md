# AnkiDroid 2.25.3 parity ledger

## Baseline and how to read this ledger

This ledger compares the repository at `origin/main` commit
`4c527fcf9e47adf47681f173768a060f16d3d22a` with the pinned AnkiDroid 2.25.3
source commit `d9bf072f814a0c37d30a694192593b31ff2df875` and Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The app source hashes are recorded
in [`apps/anki/ANKIDROID_SOURCE.sha256`](../apps/anki/ANKIDROID_SOURCE.sha256);
the Core hashes are recorded in that manifest and the relevant package
`SOURCE.sha256` files. Detailed per-symbol mappings and provenance remain in
[`ANKIDROID_UPSTREAM.md`](../ANKIDROID_UPSTREAM.md), while feature-specific
gap reports are linked below.

The complete official AnkiDroid checkout at tag `v2.25.3` was inspected at the
pinned source commit above. The reproducible module, manifest component,
navigation, app package, resource-family, and Flutter route/localization
inventory is in [`UNIT1_FULL_SOURCE_INVENTORY.md`](UNIT1_FULL_SOURCE_INVENTORY.md).
That audit supplements (rather than replaces) the curated per-file hash
manifests: source paths are pinned to the commit, while only listed files have
individual SHA-256 entries. The inventory distinguishes Android host
mechanics, developer/test/infra surfaces, Core/backend protocol, third-party
content, and shared user-facing app flows.

**Statuses** describe the app/module flow as a whole, not whether some Dart
projection exists: **done** means the in-scope user flow is connected and
evidenced; **partial** means a Dart/Flutter slice exists but end-to-end app or
platform integration remains; **host-only** means the source behavior is
currently an Android/native responsibility without a shared Flutter flow;
**Core/backend** marks behavior owned by Anki Core or generated backend
contracts; **out of scope** marks Android-specific mechanics that are not part
of the shared product target. Mixed rows list each ownership boundary.

## Source-to-feature matrix

| AnkiDroid source area / evidence | Current Dart/Flutter implementation and evidence | Status | Remaining concrete work | Ownership / boundary |
| --- | --- | --- | --- | --- |
| Startup, profiles, Deck Picker entry: `DeckPicker.kt` and `DeckPickerViewModel.kt` (individually hash-listed); profile/common source paths cited in the existing source map | `apps/anki/lib/startup_shell.dart`, `app_router.dart`, `profile_manager.dart`, `shared_profile_runtime.dart`, `deck_picker_screen.dart`; app README documents active profile collection open/switch | **partial** | Complete lifecycle restoration, deep-link/intent routing, recovery and remaining global preference parity; keep all feature routes reachable | Shared Flutter owns navigation and product state; OS lifecycle and native route handoffs use adapters |
| Deck Picker and deck operations: `DeckPicker.kt`, `DeckPickerViewModel.kt`, custom-study, deck-option and export source families cited in the existing source map | `apps/anki/lib/deck_picker_screen.dart`, `deck_picker_repository.dart`, `deck_options_editor.dart`, `custom_study_*`; root map documents deck CRUD, tree/counts, custom study, filtered-deck build, description and export option slices | **partial** | Retain the connected normal review and filtered-deck option/build flows; complete remaining picker actions, last-deck persistence, import/export delivery, progress and error recovery | Flutter owns shared UI and orchestration; scheduling algorithms, generated requests and Rust operations remain backend-owned |
| Reviewer queue/session: `ReviewerViewModel.kt`, `ReviewerFragment.kt`, `AutoAdvance.kt`, `Scheduler.kt` | `apps/anki/lib/reviewer_screen.dart` and `reviewer_session_controller.dart` create a collection-backed session from Deck Picker, load the scheduler queue/cards, render the card and persist ratings through the collection answer transaction; see the detailed queue and answer mappings in the root [source map](../ANKIDROID_UPSTREAM.md) | **partial** | Complete undo/redo, session suspend/restore, lifecycle-safe navigation, and remaining reviewer settings/effects; the mapped queue-and-rating loop is already connected | Flutter owns session UI/state; Core scheduler and generated protocol behavior stay behind backend boundary |
| Reviewer rendering/media/input: Reviewer, `CardMediaPlayer.kt`, `CardSoundConfig.kt`, `VideoPlayer.kt`, `SoundUtils.kt`, binding/gesture sources in the hash manifest | `apps/anki/lib/reviewer_card_audio.dart`, `reviewer_video.dart`, `reviewer_screen.dart`; corresponding source mappings in `ANKIDROID_UPSTREAM.md` | **partial** | Finish collection-backed rendering and media paths, answer/type-answer bridge, button/input wiring, localization and native lifecycle/media adapters; projections alone do not complete these flows | Flutter-compatible rendering and narrow platform adapters; Android WebView/KeyEvent/MotionEvent are host-specific; scheduler answer algorithm is Core/backend-owned |
| Card Browser and Previewer: `CardBrowserFragment.kt`, `CardBrowserViewModel.kt`, search sources, `PreviewerFragment.kt`/`PreviewerViewModel.kt` | `apps/anki/lib/card_browser_screen.dart`, `collection_card_browser_controller.dart`, `card_browser_preview*.dart`; `docs/CARD_BROWSER_GAP_REPORT.md`; mapped search, history, rows, operations and preferences in root map | **partial** | Complete launch arguments/navigation, persisted platform settings, advanced-field UI, column configuration and row refresh/sorting; complete reviewer actions and full JavaScript/media parity | Flutter owns shared Browser UI; Android resource/Intent details use adapters; query parsing/execution and collection data operations remain backend-owned |
| Note Editor and note types: `NoteEditorFragment.kt`, `NoteEditorDestination.kt`, `NoteFieldsCheckResult.kt`; matching source hashes | `apps/anki/lib/note_editor_screen.dart`; `docs/NOTE_ADD_GAP_REPORT.md`, `docs/NOTE_UPDATE_GAP_REPORT.md`; root map covers note validation/add/update/tag slices | **partial** | Connect complete create/edit routes and note-type operations, field/tag/media UI, change-note-type, duplicate handling and collection undo/redo | Flutter owns editor flow; Core owns note normalization and backend models; collection operations remain storage/backend calls |
| Card Template Editor: `CardTemplateEditor.kt`, `CardTemplateNotetype.kt` and related tests cited in the existing source map at the pinned commit | `apps/anki/lib/card_template_editor_screen.dart` and `collection_card_browser_controller.dart`; Core-owned collections use the Core update/preview/restore services; SQLite/Web now persist existing Q/A formats and CSS through an undoable SQLite transaction and use the existing bounded Browser renderer | **partial** | SQLite/Web add/remove/reorder, field insertion and stock restore remain disabled pending Core's card reconciliation service; Core preview covers full Core semantics, while SQLite preview explicitly reports templates the bounded renderer cannot render | Flutter owns shared editor; Core owns structural template changes, generated card reconciliation and full preview semantics; SQLite owns format-only transactional persistence |
| Deck Options and scheduler configuration: `DeckOptions.kt`, `DeckOptionsDestination.kt`, `FilteredDeckOptions*`, `DeckConfig.kt` | `apps/anki/lib/deck_options_editor.dart`; root map documents daily limits and filtered-deck option projections; scheduler work through Unit 269 is on the baseline | **partial** | Compare every 2.25.3 option and finish remaining settings UI, defaults, validation, persistence, advanced controls and rescheduling effects | UI and orchestration in Flutter; scheduling algorithms/config protocol owned by Core/backend |
| Collection schema, notes/cards/decks, search and scheduling: pinned Core `rslib` sources and generated schema/protocol manifests | `packages/anki_collection_schema`, `anki_collection_sqlite`, `anki_backend_storage`, `anki_backend_models`, `anki_search_parser`, `anki_search_sql`, `anki_scheduler_timing`; package READMEs and `SOURCE.sha256` files enumerate implemented subsets | **partial / Core-backend** | Finish connecting Flutter features to existing storage and backend APIs; implement only host integration called for by approved units. Preserve gaps in Core algorithms and generated protocol as Core-owned, not Dart-port work | Anki Core Rust algorithms and generated protocol remain backend-owned; Dart packages may provide source-derived host contracts and independent helpers |
| Import, export, sync, reset and account: `Import.kt`, `BackendExporting.kt`, `Collection.kt` and sync source families cited in the existing source map | Root map records raw callback contracts, export option model and sync/reset projections; app README describes remaining delivery/backend integration | **partial** | Connect file/URI import and export, progress/results, login/auth, conflict/retry/error flows, synchronization and reset to app routes on supported targets | Flutter owns user flow; file/credential/URI access via platform adapters; Core handles generated requests and backend behavior |
| Statistics, database integrity and ancillary tools: `DatabaseCheck.kt`, custom-study and related source paths cited in the existing source map at the pinned commit | `docs/DATABASE_CHECK_PORTING_MAP.md`; Deck Picker exposes database-check progress/result; custom-study projections and routes are documented in root map | **partial** | Connect remaining reports/tools to Flutter routes with collection loading, progress, results and error behavior; verify which tools are actual product scope from the complete source inventory | Flutter owns shared presentation; Core owns maintenance algorithms and backend work |
| Preferences, notifications, reminders and background work: preference, `NotificationId.kt`, `UniqueWorkNames.kt`, review-reminder and worker source paths cited in the existing source map at the pinned commit | Root map contains preference models/constants and reminder models/schema; `apps/anki/lib` has profile persistence and localized app surface | **partial / host-only** | Connect remaining settings and reminders to actual persistence, notifications, scheduled work, cancellation, permissions and recovery UX | Product settings/flows in Flutter; notification, secure storage, scheduling and OS permission mechanics in host adapters |
| Localization, accessibility and responsive presentation: pinned Android resources and UI source references | `apps/anki/lib/l10n`; `apps/anki/README.md` and existing port maps document responsive surfaces | **partial** | Add pinned source translations, complete screen-reader semantics, focus/keyboard behavior and large-text/layout review across migrated flows | Shared strings and UI in Flutter; Android resource resolution is not the cross-platform localization layer |
| Android-only lifecycle, framework widgets, Activity/Fragment, Bundle/Intent, RecyclerView, WebView, SharedPreferences and Android key/device APIs | Many pure projections model callback order and values; root map names these host responsibilities explicitly | **host-only / out of scope** | Implement only the narrow equivalent host adapter required by a scheduled Flutter feature; do not port Android framework code itself | Android APIs remain platform host details. Cross-platform product behavior is in scope; Android implementation mechanics are not |

## Remaining approved feature queue

The queue below is the approved 17-unit plan, reconciled against this baseline.
Unit 1 freezes this ledger. Units 2–17 remain the only planned feature units;
no additional feature or plan delta is proposed here. Rows marked partial above
are intentionally not counted as complete because projection/model coverage
does not establish an end-to-end app flow.

| Unit | Feature work still required | Matrix areas | Dependency / observable completion |
| --- | --- | --- | --- |
| 1 | Freeze this full parity ledger | All rows | Complete with source-linked inventory of pinned Gradle modules, app components/routes, package groups and locale resource families |
| 2 | App shell, navigation, lifecycle | Startup; Android lifecycle | All migrated routes reachable and lifecycle-safe on supported targets |
| 3 | Profiles, collection runtime, global preferences | Startup; collection/Core | Existing profile/preferences/data survive restart, upgrade, reset and switch |
| 4 | Deck Picker completion | Deck Picker | The existing normal review route remains connected; every other in-scope picker action has a collection-backed Flutter flow |
| 5 | Reviewer session and navigation | Reviewer queue/session | Extend the connected queue-and-rating route with remaining session handoffs, restoration and lifecycle recovery |
| 6 | Reviewer rendering and media | Reviewer rendering/media | Representative text, cloze, HTML, image, audio, video and supported math work end-to-end |
| 7 | Reviewer answer and input flows | Reviewer session; rendering/input | Complete study-answer loop persists source-compatible card answer and scheduling data |
| 8 | Reviewer settings and session effects | Reviewer session; preferences | Timer, auto advance, audio/voice, flags, leeches, bury/suspend and counts act on session state |
| 9 | Card Browser completion | Card Browser | Finish launch/state/settings and advanced-field/column parity; complete reviewer actions and JavaScript/media parity, and retain the connected collection-backed question/answer preview with local audio playback |
| 10 | Note editing and note-type management | Note Editor | Add/edit/convert/manage notes and note types with compatible fields, tags and undo |
| 11 | Card Template Editor | Template Editor | Mapped template operations available from Flutter with compatible persisted notetype JSON |
| 12 | Deck Options and collection settings | Deck Options; Core/backend | No supported source option missing from shared editor; config saves and effects are correct |
| 13 | Import, export, sync and account | Import/export/sync | Import/export/sync/recovery flows work on supported platforms through adapters and Core |
| 14 | Statistics, reports, maintenance and tools | Ancillary tools | Every in-scope tool has a real app route, collection loading, progress and result |
| 15 | Notifications, background work, permissions and platform services | Preferences/host services | Consuming features work through narrow adapters with point-of-use permission handling |
| 16 | Localization, accessibility and interaction parity | Localization/accessibility | Pinned source copy and accessible interactions cover all migrated flows |
| 17 | Cross-platform integration and parity gate | All rows | Supported platform builds and end-to-end/data checks pass; final matrix verified |

Units 2–17 retain the approved plan's dependencies and architecture decisions
in the Batch requirements record. Any unsupported platform or new product
boundary discovered during execution requires a primary-reviewed plan delta;
the completed source inventory provides evidence for that gate, not permission
to silently narrow the target.

## Evidence and known unknowns

- Root [`ANKIDROID_UPSTREAM.md`](../ANKIDROID_UPSTREAM.md) contains the detailed
  source-to-symbol rows and the replaced gap summary. Feature-specific reports:
  [Card Browser](CARD_BROWSER_GAP_REPORT.md),
  [Deck Picker](DECK_PICKER_UI_GAP_REPORT.md),
  [note add](NOTE_ADD_GAP_REPORT.md), [note update](NOTE_UPDATE_GAP_REPORT.md),
  [scheduler](SCHEDULER_GAP_REPORT.md), and
  [database check](DATABASE_CHECK_PORTING_MAP.md).
- Exact pinned source hashes are auditable in `apps/anki/ANKIDROID_SOURCE.sha256`;
  app artifacts and bundled database files are separately listed in
  `apps/anki/SOURCE.sha256`. Neither list is a complete upstream checkout
  inventory.
- `apps/anki/README.md` documents the current shell, profile and collection
  flows, supported Flutter targets, and explicitly unconnected app behavior.
- The linked inventory records the full checkout’s observed surfaces, counts,
  module classifications, and concrete Flutter gaps. It audits this pinned
  release only; later upstream versions need a new source comparison.
