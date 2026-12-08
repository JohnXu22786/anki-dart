# Unit 16 locale and accessibility audit

Pinned Android source: AnkiDroid 2.25.3, commit
`d9bf072f814a0c37d30a694192593b31ff2df875`, with 83
`values*/02-strings.xml` catalogs. Core source is commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`, with the `ftl/core-repo`
translation submodule at `af7c60d7f1aa1b831eb3b893558e4c625309ac2b`; the
pinned Android dependency declares backend `0.1.68-anki26.05`. Flutter ships 85
app ARBs and 872 user-facing English keys in this candidate. The generated
Core checkout contains 33 English FTL modules and 61 `deck-config.ftl`
translation catalogs. The current inventory covers 163 Android mappings, 388 Core
Fluent message mappings, and 11 keys established by existing feature manifests:
562 source-owned keys total. It documents 308 Flutter-owned keys and separates
2 unused ARB entries from the user-facing inventory. All 872 user-facing keys
are accounted for across 85 locales; the completion gate passes with 0
unresolved source-ownership questions.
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
passes with 562 source-owned (163 Android, 388 Core, 11 existing-manifest),
308 app-owned, 2 unused, and 0 unresolved user-facing keys in each of the 85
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

This is an index of the migrated Flutter routes inspected for actionable
controls and the focused test coverage available in the repository. “Existing”
means the named test is present; it was not rerun in this assignment unless it
appears in the verification section below.

| Route / surface | Focused coverage in repository | Dimensions and input modalities represented |
| --- | --- | --- |
| Startup and profiles | `app_test.dart`, `profile_manager_test.dart`, `shared_profile_runtime_test.dart` | Route and state transitions; no dedicated large-text or keyboard semantics case identified. |
| Global Preferences | `shared_preferences_screen_test.dart` | Preference persistence and 320×640 / 1200×900 layouts; no dedicated large-text or keyboard traversal case identified. |
| Deck Picker, filtered decks, nested dialogs | `deck_picker_screen_test.dart`, `deck_picker_reviewer_route_test.dart` | Deck-row semantics and actions; narrow 320/360 dp and wide 1200 dp layouts; touch activation. |
| Card Browser | `card_browser_screen_test.dart` | Toolbar and row semantics; narrow 360/400 dp and wide table; touch activation and horizontal scrolling. |
| Browser Previewer | `card_browser_preview_screen_test.dart` | Icon control semantics, keyboard navigation, retry and navigation actions; no dedicated text-scale case identified. |
| Reviewer | `reviewer_screen_test.dart`, `reviewer_source_localization_test.dart`, `reviewer_study_controls_localization_test.dart` | Keyboard bindings and screen controls; a 320×780 dp case; no dedicated large-text scaling case identified. |
| Note Editor | `note_editor_screen_test.dart`, `note_editor_source_localization_test.dart` | Editor and dialog actions; 1200×1800 dp fixture; no dedicated keyboard traversal or large-text case identified. |
| Card Template Editor | `card_template_editor_screen_test.dart`, `template_editor_source_localization_test.dart` | Icon/tab semantics; 320×780 and 1280×780 dp at 2× text; Tab/Enter keyboard activation; narrow and wide widget fixtures. |
| Deck Options | `deck_options_editor_test.dart`, `deck_options_lapse_test.dart` | Revert, settings, progress and manual-edit semantics; 320×640 dp and 800 dp-wide fixtures. |
| Statistics | `statistics_screen_test.dart` | Refresh and loading semantics; no dedicated size or keyboard case identified. |
| Review Reminders | `review_reminder_service_test.dart` | Back, enable, edit and delete semantics; no dedicated size or keyboard case identified. |
| Card Info | `card_info_screen_test.dart` | Loading, error/retry and card detail state; no dedicated semantics/layout case identified. |

The static pass found previously hardcoded template action labels (“Move up”,
“Move down”, “Insert field”, stock-template restore copy) and the Deck Picker
“Sync account” tooltip. These now use generated localization getters. “Insert
field” maps to `card_template_editor_insert_field`, and “Sync account” maps to
`menu_my_account`. The move and stock-template restore labels remain
Flutter-owned because no exact source resources are established.

## Verification performed for this candidate

- `python3 tool/build_full_locale_coverage.py`
- `python3 tool/build_full_locale_coverage.py --require-complete` (passed; 0 unresolved)
- `flutter gen-l10n`
- `flutter test test/full_locale_coverage_test.dart` (passed; all 85 locale rows and the 872-key partition)
- `flutter test test/deck_picker_screen_test.dart --plain-name 'today limit extensions use signed int32 deltas for exact deck'` (passed; localized available-count interpolation and limit actions)
- `flutter test test/card_template_editor_screen_test.dart` (passed; 14 tests including semantics, narrow scaled layout and keyboard activation)
- `flutter test test/shared_preferences_screen_test.dart` (covers preference persistence and narrow/wide layout)
- `flutter test test/reviewer_study_controls_localization_test.dart`
- `flutter analyze lib/card_template_editor_screen.dart lib/deck_picker_screen.dart test/full_locale_coverage_test.dart test/card_template_editor_screen_test.dart test/note_editor_source_localization_test.dart test/reviewer_source_localization_test.dart test/deck_picker_shortcut_localization_test.dart test/template_editor_source_localization_test.dart test/reviewer_study_controls_localization_test.dart`
- `python3 ../../tool/check_licenses.py`
- `git diff --check`

The locale inventory now reports 0 unresolved keys and the required completion
gate passes. The route table continues to identify surfaces without dedicated
text-scale or keyboard coverage; those dimensions are not claimed as tested by
the locale inventory.
