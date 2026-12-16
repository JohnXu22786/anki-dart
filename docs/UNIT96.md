# Unit 96: upstream test intent export and six host baseline

`python3 tool/unit96.py --upstream /path/to/Anki-Android --check` validates the
pinned source hashes and reports extracted evidence rows/source files. Without
`--check`, it writes a TSV containing each Kotlin test's source key and hash,
method name, provisional V10 owner (97–118, with 116 for unclassified host triage), lexical setup/action/assertion
leads with source line references, and an explicit limitation. Test methods
are extracted after masking comments and Kotlin strings, so decoy annotations
and assertions in those regions are ignored. Files with unsupported or helper-
only structures remain represented by a file-level `UNPARSED` row.

This is a reproducible triage export, not evidence of Dart/upstream parity.
Lexical matches can miss inherited setup, dynamic dispatch, custom assertion
wrappers, and behavior hidden in helpers. `UNPARSED` markers and all rows marked
“lexical leads only” require source review before parity is claimed. Owners are
routing suggestions and should be corrected using actual behavior ownership.

## Baseline at 8229c9b6

The execution base 12fddbb2 differs from 8229c9b6 only in docs/UNIT95.md,
tool/unit95.py and tool/test_unit95.py. The complete application, bridge,
packages, test fixtures and CI configuration are unchanged. Reuse the runs
below for those identical inputs. No device result is inferred.

The baseline recorded Flutter shared-backend tests passing: 91 tests across
`core_backend_integration_test.dart`, `collection_card_browser_preview_test.dart`,
`profile_manager_test.dart`, and `shared_profile_runtime_test.dart` (`corebase`).
The web release build and lifecycle/persistence journeys passed in Chromium,
Firefox, and WebKit (`play-chromium`, `play-firefox`, `play-webkit`). These
results are inherited baseline evidence, not runs performed by Unit 96.

Android lacked the Android SDK. Linux CMake failed to resolve
gstreamer-1.0 in audioplayers_linux. The Linux host cannot build Windows
and exposes no iOS or macOS Flutter build subcommands. Native journeys
remain untested. [Run 49784773876](https://github.com/JohnXu22786/anki-dart/actions/runs/49784773876)
was queued at observation. No inference about subsequent CI results.

The runs above include the Unit 73 paired fixture and Unit 94 journey.
Unsupported host behavior must stay marked open with the precise blocker; web
sync remains dependent on server protocol/service support. No AnkiWeb or third
party sync authorization was exercised.

The check separates method leads, methods with unresolved roles, unparsed
annotations and file-only rows. For incomplete methods, review_context
retains numbered body statements for the assigned unit. Check setup in base
classes, the exact call and expected outcome before using a lead as a
regression case. Multiple statements on a line can share a reference.

Use --check for inventory integrity and --require-reviewed for the stricter
review gate. The latter intentionally fails while any unreviewed row remains.
REVIEWED keys include source path, annotation line and method name. Unit 95
validates source digests before applying overrides. Three scheduling cases
have reviewed upstream intent. This does not attest to application behavior.
