# Unit 71 parity and validation evidence

This report consolidates the Unit 64 inventory with the later verified
implementation and validation evidence supplied for Units 64–70 and the
integrated candidate `afff03fc`. It does not modify the frozen Unit 64 or Unit
56 reports. The incremental reviewer-command evidence is limited to the four
source declarations in
[UNIT71_REVIEWER_COMMAND_OVERLAY.tsv](UNIT71_REVIEWER_COMMAND_OVERLAY.tsv).

## Incremental command evidence

Current `reviewer_screen.dart` includes `DELETE` (ViewerCommand occurrence 29),
`EXIT` (occurrence 31), `ADD_NOTE` (occurrence 56), and `RESCHEDULE_NOTE`
(occurrence 57) in `_tools` and handles them through `_tool`. Keyboard shortcut
commands delegate through `handleToolCommand`. Touch menu actions invoke
`_tool` directly. DELETE confirms and removes the note and all its sibling
cards. RESCHEDULE_NOTE edits only the current card's due date. EXIT closes the
reviewer without writing collection state. ADD_NOTE opens the note editor and
preserves the active review card/session on return. The overlay links the
focused tests for these paths. A same-named `ViewerAction` or command in
another enum is not treated as evidence for these `ViewerCommand` rows.

The overlay supersedes the Unit 64 status only for these exact
`kind + source + occurrence + identifier` keys. It does not edit or regenerate
the historical inventory. Three reviewer.xml menu actions now have shared
counterparts. Other menu and preference records remain to be checked. The
remaining 219 Unit 64 entries (84 menu entries and 135 preferences) remain
unverified. The historical counts and locations are preserved in
[UNIT64_PARITY.md](UNIT64_PARITY.md) and [UNIT64_GAPS.tsv](UNIT64_GAPS.tsv).

## Cross-platform and browser evidence

| Target | Evidence | Result and limit |
| --- | --- | --- |
| Web, Chromium | `web_lifecycle_smoke.cjs`, `web_persistence_browser_smoke.cjs` | Both passed on candidate `afff03fc`. Lifecycle smoke verified one persisted Good rating through reload. |
| Web, Firefox | `web_lifecycle_smoke.cjs`, `web_persistence_browser_smoke.cjs` | Both passed on candidate `afff03fc`. Lifecycle smoke verified one persisted Good rating through reload. |
| Web, WebKit | `web_lifecycle_smoke.cjs`, `web_persistence_browser_smoke.cjs` | Both passed on candidate `afff03fc`. Lifecycle smoke verified one persisted Good rating through reload. |
| Linux host, native Core bridge | Flutter test suite and SQLite checks | Covered by 295 Flutter tests on `afff03fc`. This is a Linux-host Core bridge regression, not a physical device run. |
| Android, iOS, macOS, Windows, Linux, Web | CI | Six-target CI run `49741961864` was queued for `afff03fc`. No completed six-target result is claimed here. |

The [lifecycle smoke](../apps/anki/tool/web_lifecycle_smoke.cjs) and
[persistence smoke](../apps/anki/tool/web_persistence_browser_smoke.cjs)
scripts are under `apps/anki/tool/`. The browser validation record also
includes APKG import and text export as passed. Local browser runs do not
establish sync with a remote server. The
[self-hosted sync guide](../apps/anki/docs/self-hosted-sync.md) explains that
native sync depends on a configured private server and account. The optional
Web snapshot bridge is a separate full-snapshot transfer and is not Anki sync.
No server-backed sync validation is claimed in this report.

## Verification record

The integrated candidate `afff03fc` (#482) had 295 Flutter tests pass (including
the pinned native Core bridge on Linux and SQLite checks), clean `flutter
analyze`, and a successful Web release build. Unit 56 and Unit 64 checks and
five Python tests also passed. The three-browser smoke outcomes are listed
above. These are passed checks. Six-target CI was still queued at the time of
the supplied evidence and is therefore unverified, not failed. No six physical
platform runs are claimed.

Reviewer command behavior is covered by the focused
[reviewer screen tests](../apps/anki/test/reviewer_screen_test.dart).

Related unit PRs: [Unit 65 #476](https://github.com/JohnXu22786/anki-dart/pull/476),
[Unit 66 #477](https://github.com/JohnXu22786/anki-dart/pull/477),
[Unit 64 #478](https://github.com/JohnXu22786/anki-dart/pull/478),
[Unit 69 #479](https://github.com/JohnXu22786/anki-dart/pull/479),
[Unit 70 #480](https://github.com/JohnXu22786/anki-dart/pull/480),
[Unit 67 #481](https://github.com/JohnXu22786/anki-dart/pull/481), and
[Unit 68 #482](https://github.com/JohnXu22786/anki-dart/pull/482).
The implementation changes include nested cloze rendering (#476), browser
learning-card grading (#477), due edits without FSRS memory (#479), and
AnkiWeb authorization limits with private sync servers (#480). These links
describe the accumulated implementation context. The validation results above
are separately supplied checks for candidate `afff03fc`.

The four-row overlay is an evidence supplement, not a claim that all Unit 64
gaps or every command path have been closed. New findings outside these exact
rows remain candidates for the inventory and do not expand this unit.
