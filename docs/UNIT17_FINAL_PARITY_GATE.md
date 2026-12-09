# Unit 17 cross-platform parity gate

Status: **in progress**. The implementation below is an unmerged candidate on
`feat/unit17-core-deckpicker-undo-20261209`, based on Unit 16 merge
`ac89a2259e83f1eeba89199f717c9900023a0187`. Do not mark PLAN2AUTO complete
until its review, exact-head CI, and merge readback are recorded.

## Platform ownership

| Target | Collection owner | Verified boundary |
| --- | --- | --- |
| Android, iOS, macOS, Windows, Linux | Pinned Anki Core native bridge | Core is the only collection owner; platform packages and bridges are built by the main workflow. |
| Web | `anki_collection_sqlite` with `sqlite3.wasm` and IndexedDB | Pinned Core cannot target Web in its current native filesystem, SQLite, Tokio, and network dependency graph. Core-only import/export/sync actions are unavailable. |

Pinned sources are AnkiDroid `d9bf072f814a0c37d30a694192593b31ff2df875` and
Anki Core `e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The source hash manifests
were checked against those full source checkouts during this gate. Locale
ownership passed at 1,001 keys / 85 locales / 0 unresolved. The release Web
build, profile lifecycle browser smoke, and Previewer JS/MathJax smoke passed
on current main.

## Unit 17 implementation

The final integration review found native Core collection paths that still
called SQLite from shared app repositories:

- Deck Picker collapse and undo/redo read or wrote SQLite even when Core owned
  the collection. These actions now use Core Decks and Collection services.
- Filtered-deck empty/rebuild UI callbacks bypassed the Core scheduler service.
  Both callbacks now route through the Core Scheduler RPCs.
- Native Deck Picker create, subdeck, rename, delete, description, filtered-deck
  build, unbury, collapse, and undo paths now dispatch through pinned Core Decks,
  Scheduler, and Collection services. Empty/rebuild and CRUD method indices
  are verified by a native Core integration test.
- Card Browser preview, preview mark/flag, and bulk mark/flag used SQLite. Core
  preview now calls `RenderExistingCard`; Core card/note reads and updates,
  Core bulk operations, and collection media reads stay within the active Core
  profile.
- A failed optional Core undo-status read no longer makes the Deck Picker
  unavailable. Successful mutations retain a generic undo entry until Core
  returns its status again.

These paths have focused Core fake-backend regression tests in
`test/deck_picker_core_repository_test.dart` and
`test/core_collection_note_editor_test.dart`; typed RPC dispatch is also
covered by `test/core_collection_services_test.dart`. The native Core bridge
integration test `native Core Deck Picker RPCs use pinned method indices`
creates, renames, reads, unburies, builds, empties, rebuilds, and removes decks.

## Required remaining work

- Verify FSRS parameter compute/optimization against a collection with review
  history, and exercise every changed collection preference through readback.
  Deck Options loading and saving now use DeckConfig and collection-config Core
  services; simulation, workload, optimal retention, legacy evaluation, and
  parameter compute call Core Scheduler services. The native integration test
  saves a limit and toggles the health check. Add exact results before claiming
  full parity.
- Exercise representative Android, iOS, macOS, Windows, Linux, and Web flows on
  the exact candidate commit, including install/upgrade persistence, profile
  switching, review-answer data, imports/exports/sync, media, database checks,
  notifications, and accessibility routes.
- Record exact-head PR and push workflow results, fresh review results,
  attribution, and merge SHA here and in the task ledger.

Collection reset remains unsupported because pinned Core exposes no safe
close/reset/reopen contract. Web remains on the SQLite runtime and does not
provide native Core sync/import/export. Card Preview JavaScript support remains
bounded to the documented bridge contract; Android-specific `AnkiDroidJS`
commands are not advertised as available on other hosts.

## Current main CI baseline

Before the Unit 17 candidate edits, main SHA
`ac89a2259e83f1eeba89199f717c9900023a0187` completed workflow run
`48227891702` with SUCCESS. This run covered package checks, the full app test
job, Web/iOS/Windows/macOS/Linux builds, Android build, and packaged Core bridge
emulator loading. It is baseline evidence, not candidate-head CI.
