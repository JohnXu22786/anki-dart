# AnkiDroid 2.25.3 parity ledger

> **Current-state note (2026-12-13):** The detailed table below is the source
> inventory frozen at the Unit 1 baseline commit. Its per-row implementation
> and “Remaining concrete work” cells are historical snapshots and must not be
> read as the current queue. Units 1–24 have been delivered; Unit 25's final
> quality gate is current. See [Current completion checkpoint](#current-completion-checkpoint)
> and [`UNIT25_FINAL_AUDIT.md`](UNIT25_FINAL_AUDIT.md) for current findings,
> evidence grades, platform boundaries and remaining product gaps. The old
> Unit 17 Web-Core architecture gate is superseded: the approved target keeps
> the SQLite/WASM Web backend as a supported fallback. See
> [`UNIT1_FULL_SOURCE_INVENTORY.md`](UNIT1_FULL_SOURCE_INVENTORY.md) only for
> pinned-source provenance; its Unit 17 status and remaining-acceptance text
> are historical. Unit 25 is the current acceptance and platform-boundary
> record. PR #202 is excluded from the active migration plan.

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
| Deck Picker and deck operations: `DeckPicker.kt`, `DeckPickerViewModel.kt`, custom-study, deck-option and export source families cited in the existing source map | `apps/anki/lib/deck_picker_screen.dart`, `deck_picker_repository.dart`, `deck_options_editor.dart`, `custom_study_*`; root map documents deck CRUD, tree/counts, custom study, filtered-deck build, description and export option slices | **partial** | Complete Deck Options and FSRS settings against the native Core collection path; verify last-deck persistence, import/export delivery, progress and error recovery | Flutter owns shared UI and orchestration; scheduling algorithms, generated requests and Rust operations remain backend-owned |
| Reviewer queue/session: `ReviewerViewModel.kt`, `ReviewerFragment.kt`, `AutoAdvance.kt`, `Scheduler.kt` | `apps/anki/lib/reviewer_screen.dart` and `reviewer_session_controller.dart` create a collection-backed session from Deck Picker, load the scheduler queue/cards, render the card and persist ratings through the collection answer transaction; see the detailed queue and answer mappings in the root [source map](../ANKIDROID_UPSTREAM.md) | **partial** | Complete undo/redo, session suspend/restore, lifecycle-safe navigation, and remaining reviewer settings/effects; the mapped queue-and-rating loop is already connected | Flutter owns session UI/state; Core scheduler and generated protocol behavior stay behind backend boundary |
| Reviewer rendering/media/input: Reviewer, `CardMediaPlayer.kt`, `CardSoundConfig.kt`, `VideoPlayer.kt`, `SoundUtils.kt`, binding/gesture sources in the hash manifest | `apps/anki/lib/reviewer_card_audio.dart`, `reviewer_video.dart`, `reviewer_screen.dart`; corresponding source mappings in `ANKIDROID_UPSTREAM.md` | **partial** | Finish collection-backed rendering and media paths, answer/type-answer bridge, button/input wiring, localization and native lifecycle/media adapters; projections alone do not complete these flows | Flutter-compatible rendering and narrow platform adapters; Android WebView/KeyEvent/MotionEvent are host-specific; scheduler answer algorithm is Core/backend-owned |
| Card Browser and Previewer: `CardBrowserFragment.kt`, `CardBrowserViewModel.kt`, search sources, `PreviewerFragment.kt`/`PreviewerViewModel.kt` | `apps/anki/lib/card_browser_screen.dart`, `collection_card_browser_controller.dart`, `card_browser_preview*.dart`; `docs/CARD_BROWSER_GAP_REPORT.md`; native Core preview, mark/flag, bulk operations, and media reads are connected; Web smoke covers card JS, DOM update, MathJax, and `show_answer` | **partial** | Remaining browser settings/columns and route/launch parity are listed in the feature report. Preview supports the documented typed bridge; AnkiDroid invokes Reviewer JS APIs in default-value/no-mutation mode from Previewer, so their lack of mutation is not a missing Previewer feature. | Flutter owns shared Browser UI; Android resource/Intent details use adapters; query parsing/execution and collection data operations remain backend-owned |
| Note Editor and note types: `NoteEditorFragment.kt`, `NoteEditorDestination.kt`, `NoteFieldsCheckResult.kt`; matching source hashes | `apps/anki/lib/note_editor_screen.dart`; `docs/NOTE_ADD_GAP_REPORT.md`, `docs/NOTE_UPDATE_GAP_REPORT.md`; root map covers note validation/add/update/tag slices | **partial** | Connect complete create/edit routes and note-type operations, field/tag/media UI, change-note-type, duplicate handling and collection undo/redo | Flutter owns editor flow; Core owns note normalization and backend models; collection operations remain storage/backend calls |
| Card Template Editor: `CardTemplateEditor.kt`, `CardTemplateNotetype.kt` and related tests cited in the existing source map at the pinned commit | `apps/anki/lib/card_template_editor_screen.dart` and `collection_card_browser_controller.dart`; Core-owned collections use the Core update/preview/restore services; SQLite/Web now persist existing Q/A formats and CSS through an undoable SQLite transaction and use the existing bounded Browser renderer | **partial** | SQLite/Web add/remove/reorder, field insertion and stock restore remain disabled pending Core's card reconciliation service; Core preview covers full Core semantics, while SQLite preview explicitly reports templates the bounded renderer cannot render | Flutter owns shared editor; Core owns structural template changes, generated card reconciliation and full preview semantics; SQLite owns format-only transactional persistence |
| Deck Options and scheduler configuration: `DeckOptions.kt`, `DeckOptionsDestination.kt`, `FilteredDeckOptions*`, `DeckConfig.kt` | `apps/anki/lib/deck_options_editor.dart`; native Core DeckConfig and collection settings load/save, simulation, workload, optimal retention, legacy evaluation, and FSRS compute/optimization dispatch use Core services | **partial; Unit 17 history/readback acceptance passed** | PR #421 integration verifies FSRS computation and optimization from real Core review history and reads back the changed daily limits, FSRS settings/health check, and preset values. Broader 2.25.3 controls and Web's SQLite runtime remain separate parity boundaries. | UI and orchestration in Flutter; scheduling algorithms/config protocol owned by Core/backend |
| Collection schema, notes/cards/decks, search and scheduling: pinned Core `rslib` sources and generated schema/protocol manifests | `packages/anki_collection_schema`, `anki_collection_sqlite`, `anki_backend_storage`, `anki_backend_models`, `anki_search_parser`, `anki_search_sql`, `anki_scheduler_timing`; package READMEs and `SOURCE.sha256` files enumerate implemented subsets | **partial / Core-backend** | Finish connecting Flutter features to existing storage and backend APIs; implement only host integration called for by approved units. Preserve gaps in Core algorithms and generated protocol as Core-owned, not Dart-port work | Anki Core Rust algorithms and generated protocol remain backend-owned; Dart packages may provide source-derived host contracts and independent helpers |
| Import, export, sync, account, and collection lifecycle: `Import.kt`, `BackendExporting.kt`, `Collection.kt` and sync source families cited in the existing source map | `docs/UNIT13_IMPORT_SYNC_AUDIT.md` documents native APKG/COLPKG/CSV import, APKG/text export, account login, sync/media sync, full upload/download, progress, and abort through Core; Web remains SQLite/WASM | **partial / target boundary** | Native Core flows are connected. Web package/CSV import, Core export, and sync remain unavailable on its SQLite runtime. Pinned AnkiDroid 2.25.3 has no user-facing whole-collection reset flow; distinguish that from its reset-card-progress actions. | Flutter owns user flow; file/credential/URI access via platform adapters; Core handles generated requests and backend behavior |
| Statistics, database integrity and ancillary tools: `DatabaseCheck.kt`, custom-study and related source paths cited in the existing source map at the pinned commit | `docs/DATABASE_CHECK_PORTING_MAP.md`; Deck Picker exposes database-check progress/result; custom-study projections and routes are documented in root map | **partial** | Connect remaining reports/tools to Flutter routes with collection loading, progress, results and error behavior; verify which tools are actual product scope from the complete source inventory | Flutter owns shared presentation; Core owns maintenance algorithms and backend work |
| Preferences, notifications, reminders and background work: preference, `NotificationId.kt`, `UniqueWorkNames.kt`, review-reminder and worker source paths cited in the existing source map at the pinned commit | Root map contains preference models/constants and reminder models/schema; `apps/anki/lib` has profile persistence and localized app surface | **partial / host-only** | Connect remaining settings and reminders to actual persistence, notifications, scheduled work, cancellation, permissions and recovery UX | Product settings/flows in Flutter; notification, secure storage, scheduling and OS permission mechanics in host adapters |
| Localization, accessibility and responsive presentation: pinned Android resources and UI source references | `apps/anki/lib/l10n`; `apps/anki/README.md` and existing port maps document responsive surfaces | **partial** | Add pinned source translations, complete screen-reader semantics, focus/keyboard behavior and large-text/layout review across migrated flows | Shared strings and UI in Flutter; Android resource resolution is not the cross-platform localization layer |
| Android-only lifecycle, framework widgets, Activity/Fragment, Bundle/Intent, RecyclerView, WebView, SharedPreferences and Android key/device APIs | Many pure projections model callback order and values; root map names these host responsibilities explicitly | **host-only / out of scope** | Implement only the narrow equivalent host adapter required by a scheduled Flutter feature; do not port Android framework code itself | Android APIs remain platform host details. Cross-platform product behavior is in scope; Android implementation mechanics are not |

## Current completion checkpoint

This ledger's original 17-unit plan is historical. The approved migration
continuation expanded it through Unit 25. PRs #425–#431 are merged. The Unit 18
Reviewer gap was resolved by PR #426, the Web SQLite persistence acceptance
was expanded in #427, Core exports and safe Core backups landed in #429/#430,
and #431 added shared Flutter Reviewer acceptance on the native Core targets.
The current final audit, including test results and an explicit platform / UI
acceptance matrix, is [`UNIT25_FINAL_AUDIT.md`](UNIT25_FINAL_AUDIT.md). This is
the authoritative completion assessment; lower sections from the original
Unit 17 gate preserve their historical evidence and must not be treated as the
current queue.

| Units | Current state | Evidence / boundary |
| --- | --- | --- |
| 1–24 | Delivered and merged | PRs #403, #408–#431 (including the V2 continuation); exact feature and platform claims are graded in the Unit 25 audit. |
| 25 | Final quality audit | Full Flutter analyze/app suite, actual-library Core tests, Chromium Web persistence and text export, docs reconciliation, independent review and exact-head CI are the completion gates. |

### Superseded Unit 17 note

The archived Unit 17 document correctly records that pinned Anki Core does not
currently run in the browser. That is not a blocker for the approved plan:
Web intentionally retains a shared Dart/Flutter UI over SQLite/WASM and
IndexedDB, with unsupported Core-only operations surfaced as unavailable.
Native targets share the pinned Core backend. Neither architecture implies
feature parity across all targets; see the Unit 25 feature/platform matrix.

<!-- Historical Unit 17 detail follows. -->

The approved PLAN2AUTO plan has 17 units. Units 1–16 have landed on `main` in
the migration PR series (#403, #408–#419); PR #202 remains excluded from this
work. Unit 17 is the final cross-platform parity gate and remains open until
its exact-head implementation is reviewed, merged, and verified.

| Unit | Current state | Evidence / remaining gate |
| --- | --- | --- |
| 1–16 | Delivered and merged to `main` | The task ledger records PR heads, reviews, author attribution, workflow runs, and merge SHAs. The final route/accessibility and locale gate is documented at 1,001 keys across 85 locales with 0 unresolved keys. |
| 17 | In progress; PRs #420 and #421 merged | Core routing and real-history FSRS/preference readback evidence are merged and verified; both exact-head workflow pairs passed. The pinned source-family reconciliation is updated in the linked inventory. The Web Core architecture decision remains open; target-specific UI evidence is recorded in the final gate. |

### Unit 17 verified platform and product boundaries

- Android, iOS, macOS, Windows, and Linux use the pinned native Core bridge as
  the sole collection owner. Web uses SQLite/WASM with IndexedDB because the
  pinned Core host requires native filesystem, SQLite, multithreaded Tokio, and
  native networking.
- Native Core APKG/COLPKG/CSV import, APKG/text export, sync, media sync, and
  account flows are connected as detailed in
  [`UNIT13_IMPORT_SYNC_AUDIT.md`](UNIT13_IMPORT_SYNC_AUDIT.md). Web does not
  have these Core-only services. Pinned AnkiDroid has reset-card-progress
  actions, but no user-facing whole-collection reset flow; pinned Core also has
  no safe whole-collection reset lifecycle.
- Card Browser's native Core preview and actions use Core render, note, card,
  and media services. Previewer JavaScript supports the documented typed
  bridge and has a passing Chromium smoke. AnkiDroid calls Reviewer-only JS
  APIs in default-value/no-mutation mode from Previewer, so absent JS-triggered
  Reviewer mutations are expected source behavior. This does not describe
  separate Previewer UI actions such as mark and flag.
- Unit 17 routes native Deck Picker collapse, undo/redo, CRUD, unbury,
  descriptions, filtered-deck operations, and Deck Options load/save through
  pinned Core services. FSRS simulation, workload, optimal retention, and
  legacy evaluation dispatch to Core. The Core Browser preview, media reader,
  mark/flag actions, and bulk operations have regression tests. FSRS
  optimization against non-empty review history and changed preference
  readbacks are covered by PR #421. PRs #420–#423 exact-head CI passed; the
  merge-triggered default-branch run for #423 is tracked separately below.

### Unit 17 evidence on current `main`

- PR #420 squash merge: `8f7e428726d35226d4122ccfcaefce3184657e59`.
  PR and push workflow runs `48240248519` and `48240198525` both passed on the
  exact candidate tree, identical to the merge tree. Each app suite reported
  876 passed / 1 skipped; Web, Android, iOS, macOS, Windows, Linux, package
  checks, and Android API 35 packaged Core bridge instrumentation passed. PR
  #420 is merged; these checks cover the merged integration slice.
- On this exact main SHA, `flutter build web --release` passed. Chromium
  `tool/web_lifecycle_smoke.cjs` passed first-run collection creation, profile
  switch, and reopen after reload with IndexedDB storage. Chromium
  `tool/previewer_js_smoke.cjs` passed card-script execution, DOM change,
  MathJax rendering, and `show_answer` signaling. The PLAN2AUTO task ledger
  contains the exact commands and results.
- PR #421 (`2941cb312e24decbfefabebce7b6091d8d265ac2`) merged at
  `4d70ecffef99b83691e05c1aaf519f66f853e1d2`; its candidate and merge tree
  hashes are identical (`de6d0083361f928e8bf6090129d18e901516d636`). Exact-head
  push run `48248810131` and PR run `48248844609` both passed. The PR app suite
  reported 877 passed / 1 skipped (job `148113938950`). The test creates real
  review history through Core Scheduler `AnswerCard`, checks empty and
  non-empty FSRS computation, simulation, workload, optimal retention, legacy
  evaluation and optimization, then reads saved daily limits, FSRS settings,
  health check and preset values back through Core.
- The merge-triggered default-branch push run `48253713768` completed SUCCESS
  on merge SHA `4d70ecffef99b83691e05c1aaf519f66f853e1d2`; every job passed,
  including Android API 35 packaged Core bridge instrumentation.
- PR #423 (`81f652ddcfb6b3035f71b28923a8a7a976fc993f`) merged at
  `55143ad3dcddfd13477d3c142467023d0794b56a`; candidate and merge trees are
  identical. Exact-head push run `48290722185` and PR run `48290735741` both
  passed. Their iOS jobs built and launched the app on an iPhone 17 / iOS 26.2
  simulator, verified Core symbols, built the `aarch64-apple-ios-sim` archive,
  and passed `iOS simulator opens and uses a Core-owned collection` (1 test
  passed). Android API 35 packaged-Core instrumentation also passed in both
  runs. This is focused Core-runtime evidence, not proof of all iOS UI or
  user-facing parity. Merge-triggered main run `48300624839` was still in
  progress when this was recorded; no terminal result is claimed. Unit 17 and
  the overall plan remain incomplete because Web still has no pinned-Core
  browser host. See the final gate for the exact CI job map and Web architecture
  boundary.

### Material Web architecture decision

The Web app remains on SQLite/WASM with IndexedDB; a successful Web build and
SQLite lifecycle smoke do not prove Core can run in a browser. The pinned Core
WASM attempt fails in `getrandom 0.3.3`; enabling its JavaScript backend alone
is blocked by the pinned feature graph and `mio`. Core also depends on native
filesystem-backed SQLite/path discovery, multi-thread Tokio, and networking,
and has no browser VFS, profile/media host, JS networking, or async service
bridge. A Web Core host therefore needs a target-specific Core dependency/runtime
split and browser storage/network/async integration. This architecture change
remains unresolved and outside the current host-only integration boundary; see
the detailed evidence in the PLAN2AUTO task ledger and
`unit3_web_core_runtime_recovery_1.md`.

The source inventory provides evidence for the final gate. Unsupported target
boundaries remain explicit in this matrix and the user-facing documentation.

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
