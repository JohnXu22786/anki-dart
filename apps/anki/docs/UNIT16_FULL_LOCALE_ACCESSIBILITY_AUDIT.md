# Unit 16 locale and accessibility audit

Pinned Android source: AnkiDroid 2.25.3, commit
`d9bf072f814a0c37d30a694192593b31ff2df875`, with 83
`values*/02-strings.xml` catalogs. Core source is commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`, with the `ftl/core-repo`
translation submodule at `af7c60d7f1aa1b831eb3b893558e4c625309ac2b`; the
pinned Android dependency declares backend `0.1.68-anki26.05`. Flutter ships 85
app ARBs and 1001 user-facing English keys on the rebased `c5136d9` base.
The generated Core checkout contains 33 English FTL modules and 61
`deck-config.ftl` translation catalogs. The current inventory covers 167 Android
mappings, 435 Core Fluent message mappings, and 11 keys established by existing
feature manifests: 613 source-owned keys total. It documents 386 Flutter-owned
keys and separates 2 unused ARB entries from the user-facing inventory. All 1001
user-facing keys are accounted for across 85 locales; the completion gate passes
with 0 unresolved source-ownership questions on this base.
Android string-array labels use stable synthetic indexed IDs where the source
value is an array item instead of a standalone `<string>` resource.
Each locale records these counts plus source-localized, preserved existing, and
English-fallback values. Android qualifiers and Core locale aliases (including
`iw`/`he`, `tgl`/`tl`, Spanish region tags to `es`, bare `pt` to `pt-PT`, and
region-specific Chinese) are recorded per locale.

The inventory generator uses explicit existing resource mappings, documents
the default collection/model labels supplied through Flutter's
`CollectionInitialTextProvider` as app-owned because the pinned Android source
contains no corresponding translatable UI resources, and Flutter's Deck Picker
undo labels have no corresponding Android resources because AnkiDroid uses the
Core undo-label translation API. The inventory parses Core Fluent messages, records exact module/message IDs
and source hashes, resolves simple in-catalog message/term references, and
converts supported nested plural/select selectors into ICU patterns while retaining
source variants and variable names. It does not accept complex Fluent constructs
that cannot safely be represented as ARB values. Automatic Core mappings require a unique exact normalized
English pattern with identical variable identifiers; the separate explicit
mapping table includes a concrete route/source rationale for each reviewed
wording or ID difference. The inventory also includes one reviewed
source mapping to AnkiDroid's untranslated Browse navigation label, eleven
reviewed Card Browser mappings based on source resource comments and route use,
three Card Info mappings to `card-stats.ftl` fields used by the pinned Core
`card-info/<id>` route, and 21 Card Browser filter/state/column mappings to
Core FTL IDs called by `rslib/src/browser_table.rs` or AnkiDroid's `CardState.kt`,
two Android placeholder conversions (`%1$d`/`%2$d` to their corresponding
Flutter arguments), one reviewed Core placeholder conversion (`$num` to
`{retention}`), four source plural-form mappings with verified quantity
and argument conversions, and unique exact English value matches. It does not transfer a translation based
on similar wording. Matching normalizes Unicode compatibility forms and
whitespace only; it does not change wording or markup. When the pinned resource uses English fallback, existing
locale ARB values are retained and recorded instead of being deleted. Explicit
per-locale fallback evidence from existing feature manifests still overrides a
misleading source translation. Other interpolated strings, plurals and markup
stay under their existing feature-specific manifests until an exact
transformation can be checked. For Core values, the generator rejects source
patterns that omit required Flutter ICU arguments or contain a literal
translator `placeholder` sentinel; it keeps a valid prior app translation or
uses the English fallback and records the rejected source value per locale.

Rebuild the inventory from a checkout of the pinned source revision with:

```sh
python3 tool/build_full_locale_coverage.py \
  --source-checkout /path/to/anki-android-upstream \
  --core-checkout /path/to/anki-core-upstream
```

The default source checkout is `/workspace/anki-android-upstream`; the command
verifies that the checkout is exactly commit
`d9bf072f814a0c37d30a694192593b31ff2df875` before reading its catalogs. Core
and its translation submodule are independently checked against the commits
above. Defaults are `/workspace/anki-android-upstream` and
`/workspace/anki-core-upstream`.
Pass `--require-complete` to turn the inventory build into a completion gate;
it exits unsuccessfully while any key remains unresolved. The current audit
passes with 613 source-owned (167 Android, 435 Core, 11 existing-manifest),
386 app-owned, 2 unused, and 0 unresolved user-facing keys in each of the 85
shipped locale files. Per-locale source-localized, preserved-existing, invalid
source fallback, and English-fallback values are recorded in the generated
manifest.

The preferences audit resolved 19 previously unreviewed keys against the
current base. Twelve map to pinned Android preference strings, including answer
button position values stored in the `answer_buttons_position_labels` array.
Loading and save/error feedback, the system theme choice, the audio replay
switch and summary, and Flutter's toolbar visibility switch have callsite-backed
Flutter-owned rationales.

The Custom Study window now maps its availability counters, child-deck count,
review-ahead, forgotten-card, and preview-added-card labels to exact pinned Core
`custom-study.ftl` IDs. `secondLimit` uses Core's shared `decks-limit-to` field
label under the localized Filter 2 section. The combined deck-count summary,
per-deck accessibility actions, Flutter service/query states, and selective
study validation remain app-owned with explicit callsite/source evidence.
Other reviewed app-owned groups include SQLite-only repair results, Note Editor
route states, Reminder flows, filtered-deck preview-second inputs, and
accessibility labels that include a deck or profile name. Source messages whose
content or semantics differ remain documented in the manifest rather than
being assigned by similar wording.

## Route and input audit index

This table records route coverage selected for Unit16. The dimensions listed
below are backed by named tests in the verification section. Statistics and PDF
export were audited after PR #418 merged into `c5136d9`.

| Route / surface | Focused coverage in repository | Dimensions and input modalities represented |
| --- | --- | --- |
| Startup and Profiles | `app_test.dart`: `startup and Profiles actions stay reachable at large text on a narrow screen`; `startup and profile controls have accessible names` | 320×640 dp at 2× text; profile creation by Tab/Enter; named profile actions. |
| Global Preferences | `shared_preferences_screen_test.dart`: `preferences layout fits narrow and wide viewports`; `defaults load and controls persist compatible gesture keys` | 320×640 and 1200×900 dp at 2× text; dropdowns, controls, scrolling and persistence. |
| Deck Picker and dialogs | `deck_picker_screen_test.dart`: `deck row actions and context menu remain usable at large text`; database result test | 360×780 and 1200×800 dp at 2× text; name-specific row actions, context sheet scrolling and localized result dialog. |
| Card Browser | `card_browser_screen_test.dart`: `Card Browser controls remain available at large text widths`; browser accessibility-name tests | 360×780 and 1200×800 dp at 2× text; search, selection, row actions and column controls. |
| Browser Previewer | `card_browser_preview_screen_test.dart`: `preview navigation stays reachable at large text on both widths`; keyboard navigation tests | 320×640 and 1200×900 dp at 2× text; wrapping footer, keyboard navigation and screen-reader labels. |
| Reviewer | `reviewer_screen_test.dart`: `Reviewer answer and rating controls remain reachable at large text`; reviewer keyboard and semantics tests | 320×780 and wide viewport at 2× text; keyboard shortcuts, answer/rating controls and semantics. |
| Note Editor | `note_editor_screen_test.dart`: `Note Editor fields and Save stay reachable at large text widths`; editor focus tests | 320×640 and 1200×900 dp at 2× text; scroll-to-Save and Tab focus between fields. |
| Card Template Editor | `card_template_editor_screen_test.dart`: `back control and icon tabs expose localized names`; `template editor remains laid out on a narrow scaled screen`; `keyboard traversal can activate the editor back control` | 320×780 and 1280×780 dp at 2× text; Tab/Enter activation and narrow/wide layouts. |
| Deck Options | `deck_options_editor_test.dart`: `edits every Auto Advance field and rejects invalid durations`; `shows limits, saves edits, and reports storage failures` | 320×640 and 1200×900 dp at 2× text; dialog content scrolls above fixed actions; settings and Save controls stay reachable. |
| Statistics and PDF | `statistics_screen_test.dart`: `Statistics PDF actions stay named at large text on narrow and wide screens`; `Statistics PDF export is reachable with keyboard traversal`; `Android print action uses the loaded Core report`; `exports the loaded Core report and keeps save retry available` | 320×780 and 1200×900 dp at 2× text; PDF action semantics labels, Tab/Enter activation, narrow/wide dropdowns, Android print and PDF save/share recovery. |
| Media Check | `media_check_screen_test.dart`: `uses the active locale Core missing-media tag`; `keeps localized Core missing-media tags whitespace-free` | Uses the localized action label and keeps translated Core tag words intact while replacing whitespace with hyphens for Farsi, Hebrew, Korean, Uyghur, and Ukrainian. |
| Review Reminders | `review_reminder_service_test.dart`: `Reminder actions remain named and reachable at large text widths` | 320×640 and 1200×900 dp at 2× text; reminder action names and navigation. |
| Card Info | `card_info_screen_test.dart`: `card facts remain readable at large text on narrow and wide screens` | 320×640 and 1200×900 dp at 2× text; scrollable card facts and accessible SelectableText fields. |

The static pass found previously hardcoded template action labels (“Move up”,
“Move down”, “Insert field”, stock-template restore copy) and the Deck Picker
“Sync account” tooltip. These now use generated localization getters. “Insert
field” maps to `card_template_editor_insert_field`, and “Sync account” maps to
`menu_my_account`. The move and stock-template restore labels remain
Flutter-owned because no exact source resources are established.

Media Check passes its translated missing-media label to Core as a tag. Core
requires tags to contain no whitespace, so the route replaces each run of
whitespace in the localized tag with a hyphen while retaining its translated
words. The locale tests cover the active French action label and tag values in
Farsi, Hebrew, Korean, Uyghur, and Ukrainian.

## Verification performed on the current base

- `python3 tool/build_full_locale_coverage.py --require-complete` passed on `c5136d9299956bce05c29e966318112677f34b21`: 1001 user-facing keys across 85 locales, 613 source-owned keys (167 Android, 435 Core, 11 existing-manifest), 386 explicitly Flutter-owned, 2 unused, 0 unresolved.
- `flutter gen-l10n` completed from the rebuilt ARBs.
- `flutter test test/full_locale_coverage_test.dart` passed all 12 tests, including mapping provenance checks and the updated 1001-key ownership partition.
- The final 13-file route suite passed 424 tests with 0 failures. The Statistics test scopes the Mature count to its own row; this corrects an assertion that failed identically against the exact `c5136d9` base because the chart axis also displayed `9`. The suite covered `app_test.dart`, `shared_preferences_screen_test.dart`, `deck_picker_screen_test.dart`, `card_browser_screen_test.dart`, `card_browser_preview_screen_test.dart`, `reviewer_screen_test.dart`, `note_editor_screen_test.dart`, `card_template_editor_screen_test.dart`, `deck_options_editor_test.dart`, `review_reminder_service_test.dart`, `card_info_screen_test.dart`, `statistics_screen_test.dart`, and `media_check_screen_test.dart`.
- `flutter analyze` on the 17 changed application and test files reported no issues.
- `dart format --set-exit-if-changed` on the formatted changed Dart files passed. The changed Deck Options hunk was verified by formatting temporary copies of exact-base and candidate files; their formatted diff contains only the dialog scrollability and stable content-scroll key lines.
- `python3 -m py_compile tool/build_full_locale_coverage.py`, `python3 tool/check_licenses.py`, and `git diff --check` passed.

The two PDF-only additions, `statisticsExportPdf` and `statisticsPdfExportFailed`, are documented as Flutter-owned because they drive the client-generated file export and its platform-delivery error path; pinned Android/Core Statistics has print-to-PDF but no separate Flutter file-export flow. The final inventory has zero unresolved keys on the post-#418 main base.
