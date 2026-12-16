# Unit 63 parity and regression evidence

This report supplements [Unit 56's frozen gap inventory](UNIT56_PARITY.md) and
`UNIT56_GAPS.tsv`; it does not rewrite the historical inventory. The overlay
below is limited to selected command declarations in
`AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerCommand.kt`. Matching
actions in another enum (for example `PreviewerAction.kt`) do not inherit a
reviewer-command result.

## Cross-platform evidence

The repository supports Android, iOS, macOS, Windows, Linux, and Web. Local
collection changes and remote sync are different paths: local persistence is
shared/native where supported, while synchronization requires a configured
server and account. Web uses SQLite/WASM with IndexedDB; native targets use the
pinned Core bridge. The table records update ownership and evidence separately
so the shared implementation is not mistaken for six device runs.

| Target | Update and persistence path | Evidence and limit |
| --- | --- | --- |
| Android | Collection edits and flags use native Core collection services. Voice uses recorder/playback handlers; whiteboard uses reviewer board state. | Emulator journey exercises a native Core collection path only; no physical device run or voice/board integration run is claimed. |
| iOS | Shared Flutter collection edits and flags use the native Core bridge. Voice and whiteboard use their shared UI handlers. Server sync is separate from local writes. | No device-specific iOS integration run is claimed for this unit. |
| macOS | Shared Flutter collection edits and flags use native Core collection services. Voice and board remain reviewer UI/device handlers; sync requires a configured server. | No device-specific run is claimed. |
| Windows | Shared Flutter collection edits and flags use native Core collection services. Voice and board remain reviewer UI/device handlers; sync requires a configured server. | No device-specific run is claimed. |
| Linux | Shared Flutter collection edits and flags use native Core collection services. Voice and board remain reviewer UI/device handlers; sync requires a configured server. | No device-specific run is claimed. |
| Web | Shared routes use SQLite/WASM and IndexedDB for local collection changes. Sync requires the configured server/backend. | Chromium, Firefox, and WebKit browser checks are listed below. Native Core-specific operations remain unavailable on Web unless separately implemented. |

At implementation candidate `12fb470f5a8fbd25a783608655272274e25a5988`,
Chromium, Firefox, and WebKit each passed both `web_lifecycle_smoke.cjs` and
`web_persistence_browser_smoke.cjs`. Each lifecycle run showed one persisted
Good rating, export verification, and reload. Each persistence run reported
`reviewPersistence=true` and `pageErrors=[]`. The implementation candidate also had 282 focused
Flutter tests (including Linux-host native Core FFI), 16 Python tests, 5 renderer
tests, 50 SQLite scheduler tests, clean Flutter analysis, and a Web release build
passed at that implementation candidate. Those results predate
this Unit 63 patch, whose own checks are listed in the diagnostic section; the
reports do not claim six physical-device runs. Android emulator load failures
remain distinct from assertions after the acceptance marker. The older baseline
run at [workflow 49669413232](https://github.com/JohnXu22786/anki-dart/actions/runs/49669413232)
is historical evidence, not this unit's six-platform coverage.

## Command overlay

`UNIT63_COMMAND_OVERLAY.tsv` is a checkable snapshot of the selected ViewerCommand rows
for this unit. `kind + source + occurrence + identifier` is the stable source
locator. The frozen `UNIT56_GAPS.tsv` remains available for original evidence
and unrelated rows; repeated names in other source enums are outside this
overlay. Rows classified `wired` have a command label and a dispatch route in the shared
reviewer implementation. Availability is still guarded by session state and
route; a wired declaration does not claim that every target/device was exercised.
Run `python3 tool/unit63.py` to validate the overlay keys against the frozen
Unit 56 inventory. Duplicate source locators are rejected. The note on each row records relevant guard and implementation paths.

## Remaining parity limits

Native Core is required for local FSRS scheduling, filtered-deck behavior,
learning batch state, and auto-bury sibling behavior; the Web backend does not
establish those Core-only capabilities. Nested cloze behavior is unsupported in
local preview. Other
unverified Unit 56 inventory rows remain open; the 26-row overlay does not
promote them to verified. No physical Android/iOS device behavior is claimed.

## Android diagnostic behavior

The classifier in `apps/anki/tool/ci/classify_android_acceptance.py` reports
`emulator_load_failure` only for a nonzero run with a recognized VM/device
connection error before `acceptance: opening isolated Core collection`.
After that marker, a nonzero run is reported as
`acceptance_assertion_failure` when assertion signatures are present, or
`acceptance_runtime_failure` otherwise; unrecognized output remains
`unknown_failure`. The classifier receives Flutter's actual exit status. A failed `tee` is reported separately and makes the wrapper fail if Flutter otherwise succeeded; when both fail, Flutter's status remains the wrapper status. Fixtures live beside the classifier in
`apps/anki/tool/ci/test_classify_android_acceptance.py`.
