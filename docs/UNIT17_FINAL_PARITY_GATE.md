# Unit 17 cross-platform parity gate

> **Historical gate; superseded plan conclusion (2026-12-13).** This report
> preserves the original Unit 17 evidence that pinned Anki Core does not build
> as a browser runtime. That remains a real technical limitation, but it is no
> longer a blocker to the approved V2 plan: Web intentionally retains
> SQLite/WASM and IndexedDB. Native Core and Web SQLite feature support is
> separately assessed in [`UNIT25_FINAL_AUDIT.md`](UNIT25_FINAL_AUDIT.md).
> Unit 17's old status and “Web Core unresolved” completion gate are not
> current.

Status: **in progress**. Native Core routing merged as PR #420 at
`8f7e428726d35226d4122ccfcaefce3184657e59`; the real-history FSRS and
preference-readback continuation merged as PR #421 at
`4d70ecffef99b83691e05c1aaf519f66f853e1d2` on 2026-12-09. The history and
readback acceptance is verified. Unit 17 and PLAN2AUTO remain incomplete while
the Web Core architecture decision is unresolved. PR #202 is excluded.

## Platform ownership

| Target | Collection owner | Verified boundary |
| --- | --- | --- |
| Android, iOS, macOS, Windows, Linux | Pinned Anki Core native bridge | Core is the sole collection owner. Main push and PR workflows build the native targets; Android API 35 emulator instrumentation loads the packaged Core bridge. |
| Web | `anki_collection_sqlite` with `sqlite3.wasm` and IndexedDB | Release build and browser profile lifecycle pass, but Web still uses SQLite. Pinned Core has no current browser host; its build/runtime blockers and needed architecture split are recorded below. |

Pinned sources are AnkiDroid `d9bf072f814a0c37d30a694192593b31ff2df875` and
Anki Core `e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The source hash manifests
were checked against those full source checkouts. The merged Unit 16 locale gate
reported 1,001 keys / 85 locales / 0 unresolved; this is its string-ownership
gate, not proof that every Android resource family is a Flutter product string.

## Merged native Core integration slice

PR #420 (`fix(anki): route native Deck Picker flows through Core`) is merged.
The exact-head push and pull-request workflow runs `48240198525` and
`48240248519` both passed on the candidate tree, which is identical to the
squash-merge tree. Each app suite reported 876 passed and 1 skipped. Web,
Android, iOS, macOS, Windows, Linux, package/provenance checks, and the Android
API 35 packaged Core bridge instrumentation passed in both workflows.

The platform evidence differs by target:

- Linux, Windows, and macOS build the app, verify the packaged native bridge,
  and run `test/core_backend_integration_test.dart` against that bundled
  library.
- Android runs `:app:connectedDebugAndroidTest` on the API 35 emulator and
  exercises the packaged Core bridge.
- In this PR #420 workflow pair, iOS built unsigned and verified that Core
  bridge symbols were linked into the app binary. PR #423 later added a focused
  iOS simulator Core-runtime smoke; see its evidence below. Neither check
  establishes full iOS user-facing parity.
- Web's CI job builds the app. The browser lifecycle and Previewer behaviors
  listed below have separate local Playwright/Chromium smoke evidence.

These commands are defined in [`.github/workflows/ci.yml`](../.github/workflows/ci.yml).

## PR #421 real-history and preference-readback evidence

PR #421 head `2941cb312e24decbfefabebce7b6091d8d265ac2` merged at
`4d70ecffef99b83691e05c1aaf519f66f853e1d2`. The candidate tree and merge tree
are identical at `de6d0083361f928e8bf6090129d18e901516d636`. Exact-head push run
`48248810131` and PR run `48248844609` both succeeded; every job passed. The PR
app-test job `148113938950` reported 877 passed / 1 skipped.

The native Core integration creates review history through Core Scheduler
`AnswerCard`, verifies empty and non-empty FSRS parameter computation, and
exercises FSRS simulation, workload, optimal retention, legacy evaluation and
optimization. It also saves and reads back the changed daily limits, FSRS
settings, health-check setting and preset values through Core after reload.
This closes the assigned Unit 17 history-backed FSRS and preference-readback
acceptance; it does not imply full AnkiDroid parity on Web or every host UI.

The merge-triggered main push run `48253713768` completed SUCCESS on merge SHA
`4d70ecffef99b83691e05c1aaf519f66f853e1d2`; all jobs passed, including the
Android API 35 packaged Core bridge emulator test.

## PR #423 iOS simulator Core-runtime smoke

PR #423 (`81f652ddcfb6b3035f71b28923a8a7a976fc993f`) merged to `main` at
`55143ad3dcddfd13477d3c142467023d0794b56a`; the candidate and merge trees are
identical. Exact-head push run `48290722185` and PR run `48290735741` both
succeeded with all jobs passed. In each run, CI built and launched the app on an
iPhone 17 / iOS 26.2 simulator, verified Core symbols, built the
`aarch64-apple-ios-sim` archive, and passed `iOS simulator opens and uses a
Core-owned collection` (1 test passed). Android API 35 packaged-Core
instrumentation also passed in both runs.

This verifies a focused iOS Core-owned collection smoke. It does not establish
full iOS UI parity or verify every user-facing flow. The separate merge-triggered
main run `48300624839` on the merge SHA was still in progress at the time of this
documentation update; its terminal result is not asserted here.

The merged app routes native Deck Picker collapse, undo/redo, create/subdeck,
rename, delete, description, filtered-deck build/empty/rebuild, and unbury
through pinned Core Decks, Scheduler, and Collection services. Browser preview,
mark/flag, bulk operations, and media reads also use the active Core profile.
Deck Options load/save, simulation, workload, optimal retention, legacy
evaluation, and FSRS compute/optimization dispatch use Core services. These
routes and RPCs are now backed by PR #421's real-history and save/readback
integration evidence above.

## Verified Web behavior on merged main

On `8f7e428726d35226d4122ccfcaefce3184657e59`, `flutter build web --release`
passed. The Playwright/Chromium `tool/web_lifecycle_smoke.cjs` passed first-run
collection creation, profile switch, and reopening the selected profile after
reload using IndexedDB storage. `tool/previewer_js_smoke.cjs` passed card-script
execution, DOM change, MathJax rendering, and signaling `show_answer`. These
prove the existing SQLite Web runtime and Previewer bridge paths; they do not
prove browser Core execution.

## Remaining acceptance work

- Web still uses SQLite/WASM with IndexedDB; the pinned Core WASM dependency and
  browser-host blockers documented below leave its Core architecture decision
  unresolved. This is the reason Unit 17 and PLAN2AUTO are not marked complete.
- PR #423's exact-head workflows verify the focused iOS simulator Core-runtime
  smoke described above. Broader iOS user-facing parity and untested flows
  remain unverified.
- The pinned source-family/current-app reconciliation is recorded in
  [`UNIT1_FULL_SOURCE_INVENTORY.md`](UNIT1_FULL_SOURCE_INVENTORY.md). Core
  desktop bridge integration, Android API 35 bridge instrumentation, app test
  suites, and the local Web lifecycle/Previewer smokes are recorded above.

## Product and platform boundaries

- Native Core APKG/COLPKG/CSV import, APKG/text export, account login, sync,
  media sync, full upload/download, progress, and abort are documented in
  [`UNIT13_IMPORT_SYNC_AUDIT.md`](UNIT13_IMPORT_SYNC_AUDIT.md). Web does not
  provide these Core-only operations while it uses SQLite.
- Pinned AnkiDroid 2.25.3 contains reset-card-progress actions, but no
  user-facing whole-collection reset flow. The pinned Core API has no safe
  close/reset/reopen contract. Whole-collection reset is therefore not a
  missing source product feature; keep it distinct from reset-card-progress.
- Previewer JavaScript supports the documented typed bridge. The pinned
  AnkiDroid Previewer invokes Reviewer-only JavaScript requests in
  default-value/no-mutation mode, so absent JS-triggered Reviewer mutations are
  expected source behavior. Separate Previewer UI actions such as marking and
  flagging remain available. The Chromium smoke verifies supported card-script
  behavior.
- Web remains on SQLite/WASM and IndexedDB. A pinned Core wasm check fails in
  `getrandom 0.3.3`; selecting its JavaScript randomness backend alone is
  blocked by the pinned feature graph and `mio`. Core also depends on
  filesystem-backed SQLite/path discovery, multi-thread Tokio, and networking,
  and lacks a browser VFS, profile/media host, JS networking and async service
  bridge. Running Core on Web needs a target-specific Core dependency/runtime
  split plus browser storage/network/async integration. This is a material
  architecture decision outside the current host-only integration boundary;
  exact attempts and dependency evidence are in the PLAN2AUTO task ledger.

## Current-main evidence references

The Unit 17 CI test inventory includes collection lifecycle and Core backend
integration, import/export and sync, Reviewer, reminders/background work,
statistics/database/media/PDF, and Core repository/service tests. PR #421's
exact-head push and PR workflows succeeded (`48248810131`, `48248844609`), and
its app suite reported 877 passed / 1 skipped. The separate default-branch run
`48253713768` also completed SUCCESS on the merge SHA, including all platform
and Android emulator jobs. Exact commands, per-target steps and the earlier Web
smoke details are recorded in the PLAN2AUTO ledger.
The complete pinned source-family reconciliation is in
[`UNIT1_FULL_SOURCE_INVENTORY.md`](UNIT1_FULL_SOURCE_INVENTORY.md), with the
current high-level status in [`ANKIDROID_PARITY_MATRIX.md`](ANKIDROID_PARITY_MATRIX.md).
