# Unit 25: final migration quality audit

> This is the pre-V3 assessment. See the [Unit 32 report](UNIT32_FINAL_AUDIT.md) for updated support and verification.

**Audited revision:** `7142249` (`origin/main`, 2026-12-13), including merged
PRs #425–#431. **Upstream:** AnkiDroid 2.25.3
`d9bf072f814a0c37d30a694192593b31ff2df875`; Anki Core
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`.

## Executive assessment

The migration is a substantial Dart/Flutter application with a shared UI and
shared feature orchestration. It is not one identical collection engine on
every target: Android, iOS, macOS, Windows, and Linux share the pinned Anki
Core native bridge; Web uses the Dart SQLite/WASM runtime and IndexedDB. This
matches the approved V2 choice to keep a portable Web fallback instead of
blocking delivery on a browser build of native Core. Most Flutter screen and
business-flow code is shared; platform code is concentrated in collection
transport, file delivery, storage, media, notifications, and OS lifecycle.

The core study path now reaches the UI on all five native targets: CI creates a
real Core collection and card, opens the shared Reviewer, reveals and grades
the card, then checks the saved scheduling state after reopening. Web's
Chromium SQLite acceptance separately exercises note edits, search, a review,
exports, and persistence. These are meaningful UI/service/runtime checks, but
not full manual parity on every device, viewport, input method, language, or
OS integration. Build success is reported separately from runtime checks in
the matrix below.

Overall quality is **good for the implemented/shared paths; incomplete against
full AnkiDroid 2.25.3 parity**. Useful strengths include reuse instead of
platform-specific duplicate screens, real backend integration paths, explicit
unsupported operations, targeted collection transactions, app and package
tests, localization coverage, and increasingly strong target acceptance. The
largest remaining gaps are Web's missing import/account/sync services, runtime
and lifecycle acceptance breadth, incomplete settings/reminder behavior, and
feature-level product gaps identified below. The migration should not be
described as feature parity or as a single backend across all six targets.

## V2 audit of PRs #425–#431

| PR | Delivered change | Quality / evidence and remaining caveat |
| --- | --- | --- |
| #425 | Reuse/source-history audit; corrected Windows CI setup | Useful historical map, not current status. The previous Unit 18 claim that native Flutter study was blocked and backup absent is now superseded by #426/#430/#431; see its conspicuous notice. |
| #426 | Restored the shared Reviewer on the native Core collection path | Reuses the common Reviewer surface and adds a Core-backed session controller rather than duplicating UI. Its tests and later #431 integration journey now prove UI reveal, grade, and persistence against Core. This resolves Unit 18 priority #1's central blocker. Full session restore/undo and broad on-device interaction remain. |
| #427 | Chromium SQLite persistence acceptance | Exercises Web-target Dart storage in Chromium, including edit/search/review/media/APKG/persistence behavior. This is actual browser runtime evidence for the SQLite package, not proof of all Web Flutter screens or Core-only operations. Unit 25 checks the tab-separated text row and confirms the graded review/revlog survive closing and reopening the reviewed collection. |
| #428 | Responsive Card Browser adjustments | Adds substantial widget coverage for resize and viewport layout. Widget layout evidence is not equivalent to touch/keyboard, orientation, accessibility, theme, or OS-window acceptance on every platform. |
| #429 | Core collection text and package exports | Adds Core export routing, native file delivery, and service/integration coverage. The actual destination/share chooser remains host behavior; the Web SQLite implementation has its own export path and does not imply Core export on Web. |
| #430 | Safe Core automatic backup | On native collection startup, asks Core to make its configured no-media backup inside the Core-managed directory; Core owns interval and retention. Service/integration coverage verifies creation and collection usability. The generic Deck Picker `.colpkg` import offers a user-selected replace/restore path, and the Core test restores a backup artifact; a dedicated backup-history picker and a file-picker-to-restore UI journey are not established. |
| #431 | Native Core Reviewer acceptance journey and target CI | Real Core card is created, presented through shared Flutter Reviewer, revealed, graded, and read back after reopen. Workflow checks passed on merged candidate `215f770d760d2852a1b7963ce507f3c85f207bf4`; merge commit is `714224912114e281d143fcadc8e1e1df83222662`. This is strong acceptance for one learning journey, not all feature parity. |

The #431 exact-head push and pull-request workflows (runs `49112562508` and
`49112566506`) both completed successfully across package checks, Flutter app
tests, native builds, and Web build. The target-specific acceptance assertions
and their limits are distinguished below. A subsequent default-branch workflow
for the merge commit was still running when this audit began; no terminal
result is inferred from the #431 pre-merge runs.

## Platform acceptance matrix

“Build” means the application target compiles/packages. “Service/runtime”
means a test invokes the collection runtime or host bridge. “UI journey” means
the assertion drives the shared Flutter surface. A check in one column does
not imply checks in another.

| Target | Build evidence | Collection/service evidence | User-facing UI/runtime acceptance | Important gaps |
| --- | --- | --- | --- | --- |
| Android | APK build and packaged bridge/ABI checks | API 35 emulator Core instrumentation | Emulator opens Core collection in shared Reviewer, reveals and grades a real card, then verifies persisted scheduling after reopen | Not a full touch/orientation/permission/file-picker/media/lifecycle matrix; no real account sync. |
| iOS | Unsigned iOS build and Core symbols; simulator Core bridge archive | iOS simulator Core open/add/read/remove smoke | iPhone simulator drives the same Reviewer real-card journey | No full device hardware, file sharing, background/lifecycle, accessibility, or all-flow parity. |
| macOS | macOS desktop build | Bundled Core integration suite | macOS runner drives shared Reviewer journey against packaged bridge | No broad keyboard/window-resize/accessibility/media/notification acceptance. |
| Windows | Windows desktop build | Packaged DLL Core integration suite | Windows runner drives shared Reviewer journey against packaged bridge | No broad keyboard/window-resize/accessibility/media/notification acceptance. |
| Linux | Linux desktop build | Bundled `.so` Core integration suite | Xvfb Linux runner drives shared Reviewer journey against packaged bridge | Xvfb does not prove all real display/input/audio/device integrations; Linux has runtime system dependency requirements. |
| Web | Flutter Web build | SQLite/WASM + IndexedDB Chromium lifecycle and persistence smoke | Browser acceptance exercises SQLite note edit, search, review, media, text/APKG export, and reopen of the reviewed collection; separate Previewer JS smoke | Not native Core. Import, account, collection sync, and media sync are unavailable. The package smoke is not a complete navigation-driven Web app journey. |

### Feature status by target

| Feature group | Android / iOS / Windows / macOS / Linux | Web | Evidence boundary |
| --- | --- | --- | --- |
| Startup, profiles, collection persistence | Connected; Core owns collection, shared Dart profile flow | Connected; SQLite/WASM + IndexedDB | Native open/reopen is directly exercised on selected journeys; Web lifecycle and persistence are browser-tested. Crash durability and broad lifecycle interruption are not proved. |
| Deck Picker and collection edits | Shared UI; native Core-backed deck operations and undo | Shared UI; SQLite operations where supported | Core integration and repository/widget suites; not every source operation has identical Web support. |
| Reviewer study | Core-backed shared Reviewer; queue/reveal/grade/persist | SQLite-backed shared Reviewer | Native UI journey on all five native target runners; Chromium Web package smoke verifies a saved review/revlog after closing and reopening the reviewed collection. Session suspend/restore and all input behaviors remain open. |
| Browser, preview, note editing | Shared Flutter screens; Core operations on native | Shared screens over SQLite subset | Responsive Browser widget tests; Core service tests; Web package smoke for edit/search; Previewer JS smoke. No full per-target interaction matrix. |
| Import / export | Core import APKG/COLPKG/CSV, including generic user-selected `.colpkg` replace/restore; Core APKG/text/COLPKG export; automatic no-media backup on startup | SQLite text/APKG export; package/CSV import and COLPKG export unavailable | Service and bridge tests, with a Core backup artifact restore test and Web Chromium text/APKG export assertions. Generic import UI asks before replacing the collection; backup-specific browsing and target UI restoration are not tested end to end. |
| Account / sync / media sync | Core-backed native flows; requires credentials/network and host secure storage | Unsupported on current SQLite runtime | Native service/Core tests; no real sync account in CI. Web does not expose these Core services. |
| Search, scheduler, FSRS, Deck Options | Shared UI; native scheduler/config flows use Core | SQLite scheduler/query subset | Core real-history FSRS and readback tests; Web uses its own Dart SQLite scheduling implementation. Do not equate algorithms/contracts without specific parity evidence. |
| Maintenance, statistics, preferences, reminders | Mixed shared UI/Core/host services | Mixed; Core-only statistics/media operations are unavailable | Unit and service tests vary. Device notification delivery, many settings consumers, statistics parity, and backup-history/file-picker restore UI acceptance still need target evidence. Core owns automatic backup interval/retention. |
| Localization, responsive layout, accessibility | Shared Flutter foundation | Shared Flutter foundation | 1,001 locale keys/85 locales and focused semantics/widget/resize tests; no complete locale/large-text/screen-reader/input matrix on six targets. |

## Concrete remaining findings

These are scoped gaps, not claims that every row is broken:

1. **Web functional subset (high product impact):** The app README documents
   that the SQLite Web runtime has no package/CSV import or account/sync/media
   sync. User-facing flows cannot achieve native feature parity on Web until
   portable package readers and supported browser sync/auth/network services
   exist. Keep explicit unsupported UX and do not claim full six-target parity.
2. **Backup management/recovery path (medium/high data-safety impact):** #430
   runs Core's automatic no-media backup on native collection startup, and
   Core controls interval/retention. Users can create/export a `.colpkg` and
   restore a selected `.colpkg` through the generic Deck Picker import route;
   the Core test verifies restoring a backup artifact. There is no dedicated
   backup-history browser, and the file-picker/replace-dialog/restore UI has
   not been accepted end to end on each target. Interrupted-backup recovery
   also remains unverified.
3. **Session/lifecycle and operation recovery (medium/high):** Reviewer
   suspend/resume, route recreation and process interruption need broader
   acceptance. Import/export/sync and mutations need explicit post-commit
   failure reconciliation before retry; source feature reports already call
   out examples. Do not infer from a successful operation mock or Core RPC
   test that the Flutter flow recovers safely.
4. **Host-input and accessibility matrix (medium):** #428 improves responsive
   Browser layout, but keyboard/touch, portrait/landscape, window resizing,
   screen-reader semantics, focus order, large text, theme, and media remain
   unevenly evidenced. The app is Flutter and can share these implementations;
   targeted host adapters are still needed for OS capabilities.
5. **Feature edges and placeholders (medium):** SQLite/Web collection-package
   export and package/CSV import are explicitly unsupported; only text/APKG
   exports were browser-tested. SQLite/Web template structural edits are
   disabled until Core reconciliation is available; native Core saved Browser
   searches do not have the SQLite persistence implementation; change-note-type
   and complete note-type/media editing remain incomplete; notification
   delivery and reminder reliability require device evidence. These are known
   gaps, not reasons to recreate platform-specific screens.

The implementation-placeholder search was `rg -n
"TODO|FIXME|placeholder|not implemented|currently unavailable|not supported|unsupported"
apps/anki/lib --glob '*.dart' --glob '!**/l10n/**'`. This scopes the check to
75 app implementation files and excludes generated localized strings. It
found explicit unsupported boundaries for Core-only actions, shared-deck
download, export-format fallbacks, platform stubs, and dependency-injection
fallbacks; these return errors/statuses rather than successful fake rows.
Other `placeholder` hits are local markup-preservation names/comments. The
production Dart duplicate scan was `npx --yes
jscpd@4.0.5 --min-lines 12 --min-tokens 80 --reporters console --format dart
--ignore '**/l10n/**,**/app_localizations*.dart' apps/anki/lib`: 75 Dart files,
17,408 lines, one 13-line/126-token same-file clone at
`apps/anki/lib/reviewer_card_audio.dart:162` and `:189` (text extraction and
fallback text extraction). The overlap is the shared DOM recursion; fallback
intentionally filters sound tags and media/script/style nodes, while normal
text extraction retains their ordinary text. The small overlap was left in
place because merging the functions would obscure distinct extraction rules.
These bounded scans do not prove that no duplication exists elsewhere in the
repository. Confirmed project findings above have specific service, package,
or acceptance evidence; this audit does not label unimplemented Android host
mechanics as Dart defects.

## Supersession of old reports

- [`UNIT18_REUSE_AUDIT.md`](UNIT18_REUSE_AUDIT.md) is useful for migration
  history but its native Reviewer blocker and “backup absent” statement are
  superseded by #426/#430/#431.
- [`UNIT17_FINAL_PARITY_GATE.md`](UNIT17_FINAL_PARITY_GATE.md) accurately
  records why pinned Core does not run as WebAssembly. Its conclusion that
  unresolved Web Core blocks the plan is superseded by V2's approved SQLite
  Web fallback. Keep the technical blocker, not its old gate.
- The source inventory's frozen per-row “remaining work” is not a current
  backlog. This document is the current cross-platform acceptance summary;
  feature reports remain the detailed source for each area.

## Verification record

On this Unit 25 candidate, `cd apps/anki && flutter analyze` completed with no
issues. `ANKI_CORE_BRIDGE_LIBRARY=/tmp/codex-build-cache/cargo-target/release/libanki_core_bridge.so
flutter test` completed with **910 passed, 1 skipped**; the Core integration
tests ran against the supplied real pinned shared library. `flutter build web`
completed successfully (Flutter emitted existing dependency WebAssembly-dry-run
and Cupertino font warnings). The SQLite persistence smoke compiled to JS and
passed in Chromium, including the new tab-separated Notes export assertions.
Its first run lacked the Web SQLite WASM asset in the manually assembled
server directory and correctly failed at startup; after building Web and
serving the asset, the same browser acceptance passed with no page errors.

The focused `flutter test test/core_backend_integration_test.dart` run also
passed all 12 tests with the real bridge. It includes Core backup/reopen,
Reviewer answer/undo and persisted review, APKG/media/CSV import, collection
export, deck operations, FSRS real-history updates, and Core service routing.

The local Linux desktop UI journey was attempted, but this execution host lacks
the `gstreamer-1.0` development pkg-config package needed to build the existing
`audioplayers_linux` plugin. The full test suite and Chromium smoke are
unblocked; Linux target UI journey evidence is from the passing #431 CI runs.
The Unit 25 PR's final-head checks must still be read separately from earlier
PR #431 runs before delivery.

## References

- [Current parity ledger](ANKIDROID_PARITY_MATRIX.md)
- [Unit 13 import/export/sync audit](UNIT13_IMPORT_SYNC_AUDIT.md)
- [Unit 17 historical Web/Core architecture evidence](UNIT17_FINAL_PARITY_GATE.md)
- [Unit 18 reuse audit (superseded status)](UNIT18_REUSE_AUDIT.md)
- [Pinned source inventory](UNIT1_FULL_SOURCE_INVENTORY.md)
- [CI target workflow](../.github/workflows/ci.yml)
- [App runtime/platform documentation](../apps/anki/README.md)
