## Deck Picker export options dialog

[`lib/src/deck_picker_export_deck_request.dart`](lib/src/deck_picker_export_deck_request.dart),
[`apps/anki/lib/deck_picker_export_dialog.dart`](apps/anki/lib/deck_picker_export_dialog.dart),
and their focused tests adapt the export options behavior from AnkiDroid 2.25.3
`ExportDialogFragment.kt`, `dialog_export_options.xml`,
`ExportDialogFragmentTest.kt`, `BackendExporting.kt`, and
`DeckPickerViewModel.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The dialog preserves the four
format choices, defaults, option visibility, selected deck and all-deck scope,
and the typed callback boundary with exact `Int64` IDs. It does not generate an
export file or handle media, destinations, progress, or delivery. Exact source
hashes are listed in `apps/anki/ANKIDROID_SOURCE.sha256`. The pinned sources
declare `GPL-3.0-or-later`; the adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains unchanged. See
[`ANKIDROID_UPSTREAM.md`](ANKIDROID_UPSTREAM.md) for the behavior boundary.

## LibAnki Collection raw backend forwarding

[`collection_remaining_raw.dart`](lib/src/collection_remaining_raw.dart) and its
focused tests adapt ten direct `ByteArray` pass-through methods from AnkiDroid
2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1494–1526`,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. Each wrapper passes
the original `Uint8List` once to its matching host callback and returns the
identical result; callback failures propagate unchanged. Serialization, generated
protos, collection access, and backend behavior remain host-owned. The source
marks these methods `@NotInPyLib` except `simulateFsrsWorkloadRaw`, which has no
such annotation; the Dart records preserve that source state. Scheduling-state
routing and `saveCustomColours` already have host routes and are not duplicated.
`Collection.kt` credits Norbert Nagold (2011), Kostas Spyropoulos (2012), and
Ankitects Pty Ltd (2022), declares `GPL-3.0-or-later`, and separately notes
incorporated `AGPL-3.0-or-later` `browser.py` code. This change copies no browser
implementation. The Dart adaptation and tests are Copyright © 2026 John Tsui
under `GPL-3.0-or-later`; root `COPYING` remains byte-identical. See
[ANKIDROID_UPSTREAM.md](ANKIDROID_UPSTREAM.md) and [NOTICE.md](NOTICE.md) for
source mapping and attribution.

## LibAnki Collection sync status and preferences

[`collection_sync_preferences.dart`](lib/src/collection_sync_preferences.dart) and
its focused tests adapt `Collection.syncStatus(auth)`,
`mediaSyncStatus(auth)`, `getPreferences()`, and `setPreferences(preferences)`
from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1349–1376`, pinned
to `d9bf072f814a0c37d30a694192593b31ff2df875`. The wrappers pass the exact
auth or Preferences object to the matching backend callback, return its exact
result, and propagate callback failures. The pinned media-status method accepts
auth but calls the backend without it; the adapter preserves that behavior.
SyncAuth, Preferences, response and OpChanges types, serialization, and backend
work remain host-owned. The source file credits Norbert Nagold (2011), Kostas
Spyropoulos (2012), and Ankitects Pty Ltd (2022) and declares
`GPL-3.0-or-later`; its separate AGPL browser.py notice is unrelated to these
wrappers, and no browser code is copied. No direct pinned tests for these
wrappers were found; the focused Dart cases are source-derived. The Dart
adaptation and tests are Copyright © 2026 John Tsui under
`GPL-3.0-or-later`. Root `COPYING` remains byte-identical. See
[ANKIDROID_UPSTREAM.md](ANKIDROID_UPSTREAM.md) and [NOTICE.md](NOTICE.md) for
source mapping and attribution.

## LibAnki Collection `cardStatsData(cardId)`

`lib/src/collection_card_stats_data.dart` and
`test/collection_card_stats_data_test.dart` adapt only the forwarding boundary
of `Collection.cardStatsData(cardId)` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1148`, pinned to
commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The exact card ID is passed
once to the host callback, whose generic response is returned unchanged;
callback failures propagate unchanged. The host retains the card-stats query,
backend, protobufs, and `CardStatsResponse`. No direct pinned test for this
wrapper was found; focused Dart cases are source-derived contract tests.
`Collection.kt` credits Norbert Nagold (2011), Kostas Spyropoulos (2012), and
Ankitects Pty Ltd (2022), and declares `GPL-3.0-or-later`. It separately notes
incorporated `AGPL-3.0-or-later` `browser.py` code; this adapter copies no
browser implementation. The Dart adaptation and tests are Copyright © 2026
John Tsui under `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

## LibAnki card note cache

`lib/src/card_note_cache.dart` and `test/card_note_cache_test.dart` adapt
`Card.note(col, reload)` and `Card.noteType(col)` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Card.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875` (lines 230–241). The host retains
the card, note, and collection implementations and supplies note lookup and
notetype access. The pinned `CardTest.kt` has no direct test for these methods;
focused Dart cases are source-derived. `Card.kt` credits Daniel Svärd © 2009,
Norbert Nagold © 2011, and Houssam Salem © 2014 and declares
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki backend card projection

The source-derived field mapping in `lib/src/backend_card_projection.dart` and
its focused tests adapt `Card.toBackendCard()` from
`libanki/src/main/java/com/ichi2/anki/libanki/Card.kt` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 173–195).
`Card.kt` credits Daniel Svärd (2009), Norbert Nagold (2011), and Houssam Salem
(2014), and is licensed under `GPL-3.0-or-later`. The Dart adaptation and tests
are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## Nonempty note fields helper

`lib/src/non_empty_fields.dart` and `test/non_empty_fields_test.dart` port the
pure `NotetypeJson.nonEmptyFields(sfld)` behavior from
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt` in AnkiDroid
2.25.3, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`.
`NotetypeJson`, `JSONObject`, and `Fields` remain host-owned. The pinned
`AnkiDroid/src/test/java/com/ichi2/anki/libanki/NoteTypeTest.kt`
`nonEmptyFieldTest` directly covers the upstream cases retained in Dart;
additional Dart cases are source-derived. The Kotlin source is Copyright © 2020
Arthur Milchior and declares `GPL-3.0-or-later`. The Dart adaptation and tests
are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## `NotetypeJson.did`

`lib/src/notetype_did.dart` and `test/notetype_did_test.dart` adapt the
`NotetypeJson.did` getter/setter from
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt` in AnkiDroid
2.25.3, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines
72–76). The host retains `JSONObject` and owns its `isNull`, `optLong`, and
`put` behavior. The getter checks `isNull("did")` once, returns 1 when null,
and otherwise calls `optLong("did", 1)` once and returns its result; the setter
calls `put("did", value)` once. The pinned
`AnkiDroid/src/test/java/com/ichi2/anki/libanki/NoteTypeTest.kt`
`getDid_test` directly covers setting/reading a non-null ID and the default for
explicit JSON null. Missing-key, invalid-value fallback, callback ordering and
failure propagation tests are source-derived. `NotetypeJson.kt` is Copyright
© 2020 Arthur Milchior and declares `GPL-3.0-or-later`. The Dart adaptation
and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/non_leading_zero_input_filter.dart` and
`test/non_leading_zero_input_filter_test.dart` adapt the replacement decision
from `AnkiDroid/src/main/java/com/ichi2/anki/ui/NonLeadingZeroInputFilter.kt`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## `NotetypeJson.update(updateFrom)`

`lib/src/notetype_json_update.dart` and
`test/notetype_json_update_test.dart` adapt only
`NotetypeJson.update(updateFrom: NotetypeJson)` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt`, pinned to
commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 128–131). The host
retains both `NotetypeJson`/`JSONObject` objects and owns key iteration, value
lookup, destination `put`, JSON storage, and failure behavior. The adapter
preserves host key order, one source read followed by one destination put per
key, original values by identity, and exact failure short-circuiting. No direct
pinned test for this method was found; focused Dart cases are source-derived.
The Kotlin source is Copyright © 2020 Arthur Milchior and declares
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## `NotetypeJson(json: String)`

`lib/src/notetype_json_string_constructor.dart` and
`test/notetype_json_string_constructor_test.dart` adapt the secondary JSON
string constructor from
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt` in AnkiDroid
2.25.3, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines
52–56). The host retains `JSONObject` and `NotetypeJson`; the Dart adapter
forwards the exact input to the host parser once, wraps its exact result once,
and returns the exact host wrapper. Parsing, JSON behavior, and failures remain
host-owned. No direct pinned test for this secondary constructor was found, so
focused Dart tests are source-derived. The Kotlin source is Copyright © 2020
Arthur Milchior and licensed under `GPL-3.0-or-later`. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## `NotetypeJson` scalar and raw-array properties

`lib/src/notetype_json_scalar_properties.dart` and
`test/notetype_json_scalar_properties_test.dart` adapt the remaining scalar and
raw-array properties from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt`, pinned to
commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The host retains the
`NotetypeJson`, `JSONObject`, and `JSONArray` objects and owns typed JSON reads,
mutation, coercion, storage, and failures. The adapter forwards the pinned
`getString`, `getLong`, `getInt`, `optInt`, `optBoolean`, `getJSONArray`, and
`put` operations with their exact keys and arguments. It forwards the host's
`ORIGINAL_STOCK_KIND_UNKNOWN_VALUE` fallback; maps one `type` read with
`LibAnkiNoteTypeKind.fromCode` and writes that kind's code; exposes `latexsvg`
only as `optBoolean("latexsvg", false)`; and retains the exact host `req`
array on reads and writes. `NoteTypeTest.test_modelCopy` and
`NoteTypeTest.test_updateNotetype_clears_cache` directly assert name and id
values; exact callback semantics and
the other properties are source-derived Dart coverage. The Kotlin source is
Copyright © 2020 Arthur Milchior and declares `GPL-3.0-or-later`. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

## LibAnki Collection.optimize SQL orchestration

`lib/src/collection_optimize.dart` and
`test/collection_optimize_test.dart` adapt only the SQL orchestration in
`Collection.optimize()` from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1260–1263`, pinned
to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
host callback receives `vacuum` and then `analyze`, once each; failures
propagate unchanged and a `vacuum` failure short-circuits the second call.
Database and SQLite behavior remain host-side. No direct pinned wrapper test
was found; focused tests are source-derived. `Collection.kt` credits Norbert
Nagold (2011), Kostas Spyropoulos (2012), and Ankitects Pty Ltd (2022), and
declares `GPL-3.0-or-later`. It separately notes incorporated
`AGPL-3.0-or-later` `browser.py` code; this adapter copies only the two SQL
orchestration calls and no browser implementation. The Dart adaptation and
tests are Copyright © 2026 John Tsui under `GPL-3.0-or-later`; root `COPYING`
remains unchanged. See [ANKIIDROID_UPSTREAM.md](ANKIIDROID_UPSTREAM.md) for the
pinned source mapping.

## `NotetypeJson.deepClone()` and `toString()`

`lib/src/notetype_json_object_operations.dart` and
`test/notetype_json_object_operations_test.dart` adapt the corresponding
methods from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt`, pinned to
`d9bf072f814a0c37d30a694192593b31ff2df875` (lines 59 and 257). The host owns
`NotetypeJson`, `JSONObject`, JSON cloning and string conversion; callbacks
preserve the source order, return values, and failures. The pinned test tree has
no direct tests for these methods, so focused Dart tests are source-derived.
The Kotlin source is Copyright © 2020 Arthur Milchior and licensed under
`GPL-3.0-or-later`; the Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## `NotetypeJson.fields` and `NotetypeJson.templates`

`lib/src/notetype_json_collection_properties.dart` and
`test/notetype_json_collection_properties_test.dart` adapt the `fields` and
`templates` properties from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt`, pinned to
commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 137–155). The host
retains `NotetypeJson`, `JSONObject`, and `JSONArray`, and owns JSON access,
collection construction, storage, and errors. The getters make one
`getJSONArray("flds"/"tmpls")` call and hand its exact array to the existing
collection model constructor; setters make one `put` call with the model's
exact backing array. Host callback failures pass through unchanged. Pinned
`NoteTypeTest.kt` covers field and template operations through integration
tests but has no direct test for these property wrappers, so the focused Dart
cases are source-derived. `NotetypeJson.kt` is Copyright © 2020 Arthur
Milchior and declares `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## Backend JSON and ByteString boundary

`lib/src/backend_utils.dart` and `test/backend_utils_test.dart` adapt the
JSON/ByteString conversion helpers from
`libanki/src/main/java/com/ichi2/anki/libanki/backend/BackendUtils.kt`, pinned
to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
source is Copyright © 2021 David Allison under `GPL-3.0-or-later`. The Dart
adapter and tests are Copyright © 2026 John Tsui under the same license. Host
JSON and ByteString implementations remain host-side. Root `COPYING` remains
byte-identical.

## libanki CardTemplate JSON model

`lib/src/libanki_card_template.dart` and
`test/libanki_card_template_test.dart` adapt the JSON-backed `CardTemplate`
from `libanki/src/main/java/com/ichi2/anki/libanki/CardTemplate.kt` in
AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The public Dart name
`LibAnkiCardTemplate` distinguishes the JSON model from the pre-existing
rendered-HTML `CardTemplate`; the renderer is unchanged. No direct pinned
model test was found: pinned
`AnkiDroid/src/test/java/com/ichi2/anki/cardviewer/CardTemplateTest.kt` covers
the separate renderer, and the focused Dart cases are source-derived. JSONObject
access, conversion, null representation, deep cloning, equality/hash, and string
conversion stay with host callbacks; renderer, templates UI, generated
JSON/protobuf, and Android host are outside this port. The Kotlin source is
Copyright © 2024 David Allison under `GPL-3.0-or-later`. The Dart adaptation
and tests are Copyright © 2026 John Tsui under the same license. Root
`COPYING` remains byte-identical.

## LibAnki Collection raw tag completion forwarding

`lib/src/collection_complete_tag_raw.dart` and
`test/collection_complete_tag_raw_test.dart` adapt
`Collection.completeTagRaw(input)` from `libanki/src/main/java/com/ichi2/anki/libanki/Tags.kt:177`
in AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter forwards the exact
`Uint8List` once, returns the callback's exact result, and propagates callback
failures unchanged. Serialization, tag completion, Collection, and backend
behavior remain host-side. The source caller is
`AnkiDroid/src/main/java/com/ichi2/anki/pages/PostRequestHandler.kt:95`. No
direct pinned test for the wrapper was found; focused Dart cases are
source-derived. `Tags.kt` credits Norbert Nagold (2011), Kostas Spyropoulos
(2012), and Houssam Salem (2014), and is licensed under
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki tag collapsed-state backend forwarding

`lib/src/tags_set_collapsed.dart` and `test/tags_set_collapsed_test.dart` adapt
`Tags.setCollapsed(tag, collapsed)` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Tags.kt:55–60`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter forwards `tag` as the
backend's named `name` argument and preserves `collapsed`, calling once and
returning the backend result unchanged. The host owns backend and browser/tree
state. `ManageTagsViewModelTest.kt:140–170` covers expand/collapse behavior but
not the wrapper argument mapping; focused Dart cases cover forwarding, call
count, result identity, and exception identity. `Tags.kt` is Copyright (c) 2011
Norbert Nagold, Copyright (c) 2012 Kostas Spyropoulos, and Copyright (c) 2014
Houssam Salem under `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## LibAnki Tags backend forwarding operations

`lib/src/tags_backend_operations.dart` and
`test/tags_backend_operations_test.dart` adapt `Tags.all()`, `tree()`,
`clearUnusedTags()`, `bulkAdd(noteIds, tags)`, `bulkRemove(noteIds, tags)`,
`rename(old, new)`, `remove(spaceSeparatedTags)`, and
`reparent(tags, newParent)` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Tags.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The host retains TagTree, search,
collection mutation, and backend behavior. The adapters preserve argument
values and applicable list/iterable references, map the exact backend named
arguments, invoke one callback, return its exact result, and propagate failures
unchanged. The pinned
`CollectionTest.kt:164–170`, `FinderTest.kt:149–153`, and
`ManageTagsViewModelTest.kt` cover related integration behavior but do not
assert wrapper-to-backend argument mapping; focused Dart cases are
source-derived. `Tags.kt` credits Norbert Nagold (2011), Kostas Spyropoulos
(2012), and Houssam Salem (2014), and declares `GPL-3.0-or-later`. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

## LibAnki tag find and replace backend forwarding

`lib/src/tags_find_and_replace.dart` and
`test/tags_find_and_replace_test.dart` adapt only
`Tags.findAndReplace(noteIds, search, replacement, regex, matchCase)` from
`libanki/src/main/java/com/ichi2/anki/libanki/Tags.kt` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter passes
the same note ID list and unchanged arguments once to the host backend callback,
returns its exact result, and propagates failures unchanged. Collection,
backend, generated request/result types, and mutation remain host-side. The
pinned `libanki/src/test/java/com/ichi2/anki/libanki/FinderTest.kt` covers
collection replacement counts and matching behavior, but not the adapter's
callback arguments or order; focused Dart tests are source-derived. `Tags.kt`
credits Norbert Nagold (2011), Kostas Spyropoulos (2012), and Houssam Salem
(2014) and is licensed under `GPL-3.0-or-later`. The Dart adaptation and tests
are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## libanki Deck JSON model

`lib/src/libanki_deck.dart` and `test/libanki_deck_test.dart` adapt the
portable JSON model and internal `confOrNull()` helper from
`libanki/src/main/java/com/ichi2/anki/libanki/Deck.kt` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The host retains
JSONObject parsing, cloning, representation, typed getters, and `put`
behavior. `lib/src/libanki_deck_order_display.dart` and
`test/libanki_deck_order_display_test.dart` port
`Order.toDisplayString(Translations)` from `Deck.kt:113–127` at AnkiDroid 2.25.3
commit `d9bf072f814a0c37d30a694192593b31ff2df875`, preserving each source mapping
and the unknown-value error. The Dart order enum is an adapter; the generated
protobuf enum and `Translations` implementation remain host-owned and no
protobuf numeric codes are duplicated. A bounded pinned-source test search
found no direct method test; the focused Dart cases are source-derived. The host
retains JSONObject parsing, cloning, representation, typed getters, `put`,
backend, deck-tree, and Android behavior. `Deck.kt` is Copyright © 2020 Arthur
Milchior and licensed under `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui, marked with SPDX `GPL-3.0-or-later`, and distributed
under the same license. Root `COPYING` remains byte-identical.

## libanki SortOrder model

`lib/src/libanki_sort_order.dart` and `test/libanki_sort_order_test.dart` port
the `SortOrder` union from
`libanki/src/main/java/com/ichi2/anki/libanki/SortOrder.kt` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Dart model
preserves the singleton data objects, `AfterSqlOrderBy` data-class behavior,
and identity behavior of the regular `BuiltinColumnSortKind` class. The opaque
column stays host-owned; only its `key` formatting read is supplied as a host
callback. `SortOrderTest.kt` directly checks each source `toString()` result;
`FinderTest.kt` is integration evidence only. `SortOrder.kt` declares
`GPL-3.0-or-later` with no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## libanki Field JSON model

`lib/src/libanki_field.dart` and `test/libanki_field_test.dart` adapt
`Field.kt` from AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. No direct pinned test for its
property wrapper was found; the Dart cases are source-derived. JSONObject
typed getters, puts, NULL sentinel, string conversion, equality, and hash
behavior remain supplied by the host callbacks. The Kotlin source is Copyright
© 2024 David Allison under `GPL-3.0-or-later`. The Dart adaptation and tests
are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## libanki Fields and CardTemplates collections

`lib/src/libanki_field_collections.dart` and
`test/libanki_field_collections_test.dart` adapt the `Fields` and
`CardTemplates` value classes from AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The collection adapters retain the
host array and delegate wrapping, iteration, indexed access, writes, and
available collection operations to the existing `JSONContainer` adapter. The
source `@NotInPyLib` annotation on `CardTemplates` is source-retained metadata
with no Dart runtime effect. No direct pinned collection tests were found; the
Dart tests are source-derived. `Fields.kt` is Copyright © 2024 David Allison
and declares `GPL-3.0-or-later`. `CardTemplates.kt` declares
`GPL-3.0-or-later` without a separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Collection equality and hashes use backing-array identity, matching the Kotlin inline value classes. Root `COPYING` remains byte-identical.

## Backend stats raw wrappers

`lib/src/backend_stats_raw.dart` and `test/backend_stats_raw_test.dart` adapt
four methods from
`libanki/src/main/java/com/ichi2/anki/libanki/stats/BackendStats.kt` in
AnkiDroid 2.25.3 at commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
Kotlin source is Copyright © 2022 Ankitects Pty Ltd and declares
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical. No direct
test for the pinned source was found; the Dart tests are source-derived.

## Add note-type UI model

`lib/src/add_notetype_ui_model.dart` and
`test/add_notetype_ui_model_test.dart` adapt
`AnkiDroid/src/main/java/com/ichi2/anki/notetype/NotetypeUiModel.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The model preserves the source
fields and Kotlin data-class equality/hash semantics. The conversion helper
accepts host-supplied `id` and `name` values, avoiding a dependency on generated
protobuf classes. No direct pinned test for this model was found; the focused
Dart tests are source-derived. The Kotlin source is Copyright © 2022 lukstbit
and declares `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright ©
2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## Database check progress and result projection

`lib/src/database_check_projection.dart` and
`test/database_check_projection_test.dart` adapt the progress-stage and
completion-message branches from
`AnkiDroid/src/main/java/com/ichi2/anki/DatabaseCheck.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. An absent progress
event produces no update; a present event preserves its stage and only emits
the raw current/total amount when total is positive. Nonempty problem messages
are joined in source order with one line feed; otherwise the localized rebuilt
message callback is called once and its result or failure passes through
unchanged. Shared storage behavior in
`packages/anki_collection_sqlite/lib/src/database_check.dart` is adapted from
Anki Core `rslib/src/dbcheck.rs` and its storage SQL at commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. It repairs card/deck/history rows,
notes, missing notetypes and cards, invalid UTF-8, tag state, positions, and
IDs in one rollback-capable operation. It reports a complete result only after
the transaction commits. Async task supervision and native lifecycle remain
host-side. The Flutter Deck Picker connects the shared operation with live
progress and localized result/error dialogs; its progress flow is
non-cancelable, and app localization currently supports English only. No
direct pinned `DatabaseCheck.kt` test was found; focused Dart cases are
source-derived. The Kotlin file identifies
Copyright (c) 2022 Ankitects Pty Ltd; the root project license is
GPL-3.0-or-later. The Dart adaptation and tests are Copyright © 2026 John Tsui
under the same license. Root `COPYING` remains unchanged.

## Deck-picker version preference orchestration

`lib/src/deck_picker_previous_version.dart` and
`test/deck_picker_previous_version_test.dart` adapt the remaining preference
orchestration from AnkiDroid 2.25.3 `DeckPicker.kt:1871–1880` and
`DeckPickerViewModel.kt:659–692`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter checks whether
`lastUpgradeVersion` exists once, composes the existing typed Long/Int/String
fallback only when present, then writes the current version once through the
Long callback and returns the selected previous version. Host callback failures
propagate and stop later callbacks. Android SharedPreferences IO and
ClassCastException translation remain host-side. The focused source-derived
cases cover present and missing keys, callback order, fallback composition,
and failure propagation. The Dart adaptation and tests are Copyright © 2026
John Tsui under GPL-3.0-or-later; root `COPYING` remains unchanged.

## Card Browser search history persistence

`lib/src/browser_search_history_persistence.dart` and
`test/browser_search_history_persistence_test.dart` adapt the `entries`
SharedPreferences property boundary in
`AnkiDroid/src/main/java/com/ichi2/anki/browser/SearchHistory.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The source
has an SPDX `GPL-3.0-or-later` declaration and no separate copyright line. The
host supplies the Android resource key and preference callbacks. The adapter
preserves the one `getString(key, "[]")` read, null fallback, whole-decode
failure fallback, encode-before-one-`putString` order, and unchanged propagation
of host callback failures. Existing `BrowserSearchHistoryJsonCodec` remains the
codec authority. The Dart adapter and focused tests are Copyright © 2026 John
Tsui under GPL-3.0-or-later; root `COPYING` remains byte-identical. The pinned
`SearchHistoryTest.kt` has no direct test for preference persistence; the
callback-specific test cases are source-derived.

## Card Browser search-history Loading conversion

`lib/src/browser_search_history_display.dart` and
`test/browser_search_history_loading_conversion_test.dart` adapt the pure
per-entry conversion from `CardBrowserSearchViewModel.kt:168–185`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter
reuses the existing Loading, Loaded, and entry types; it converts entries in
source order using one host callback call per entry and constructs one Loaded
value after success. Null, empty, and non-empty strings pass through unchanged;
callback failures propagate and stop later conversion. The host supplies
SearchString/backend conversion and owns flow publication, coroutine/lifecycle
behavior, and Android widgets. No direct pinned test for this mapping was found;
the focused cases are source-derived. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

# Notices

## LibAnki types and constants

`lib/src/libanki_consts.dart` and `test/libanki_consts_test.dart` port the
`CardType`, `QueueType`, `NoteTypeKind`, and `Consts` definitions from
`libanki/src/main/java/com/ichi2/anki/libanki/Consts.kt` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. Known variants
are canonical singletons; unknown classes preserve identity equality and
their exact integer codes. Queue burial classification follows the pinned
source. The Kotlin `@IntDef` and `@Retention(SOURCE)` annotation are
compile-time metadata with no Dart runtime behavior. No direct pinned tests
were found; the focused Dart tests are source-derived. `Consts.kt` is Copyright
© 2014 Houssam Salem and licensed under `GPL-3.0-or-later`. The Dart adaptation
and tests are Copyright © 2026 John Tsui, marked with SPDX
`GPL-3.0-or-later`, and distributed under the same license. Root `COPYING`
remains byte-identical.

## DeckConfig deep clone

`lib/src/deck_config_deep_clone.dart` and
`test/deck_config_deep_clone_test.dart` adapt the `DeckConfig.deepClone()`
extension at `libanki/src/main/java/com/ichi2/anki/libanki/utils/PythonExtensions.kt:138`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The callback adapter reads the
config's current JSON object once, deep-clones that exact object once, and
passes the clone to the host config-copy callback, returning its result
unchanged. Host config and JSON types remain host-owned. No direct pinned test
for this extension was found; the Dart cases are source-derived.
`PythonExtensions.kt` declares `GPL-3.0-or-later` and has no separate
copyright line. The Dart adaptation and tests are Copyright © 2026 John Tsui
under the same license. Root `COPYING` remains byte-identical.

## libanki DeckConfig JSON model

`lib/src/libanki_deck_config.dart` and
`test/libanki_deck_config_test.dart` adapt the DeckConfig JSON wrapper and
nested `New`, `Lapse`, and `Rev` types from
`libanki/src/main/java/com/ichi2/anki/libanki/DeckConfig.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Dart
model maps Kotlin's `new` property to `newConfig`, preserves JSON keys and
access behavior, and implements source data-class value hooks using only each
wrapper's `jsonObject`. Host JSON representation, parser and typed access,
array and object wrappers, equality/hash, and logging remain callback-owned.
The timer preserves integer-first access, boolean fallback after an `Exception`,
one warning per caught failure, and a true fallback after both reads fail. The
pinned `AnkiDroid/src/test/java/com/ichi2/anki/libanki/DeckConfigTest.kt`
covers core fields, timer values, and nested wrappers; the focused Dart cases
add callback and failure-boundary coverage. The Kotlin source credits David
Allison and Arthur Milchior (2020) under `GPL-3.0-or-later`; the Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

## PythonTypes aliases

`lib/src/python_types.dart` ports the seven aliases declared by
`libanki/src/main/java/com/ichi2/anki/libanki/PythonTypes.kt` in AnkiDroid
2.25.3, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`.
`Long` is represented by Dart `int`; `DeckId` aliases `EpochMilliseconds`.
These typedefs add no runtime behavior or range validation. The pinned
`PythonTypesTest.kt` exercises `DeckId` string formatting, not runtime behavior
of the aliases themselves. The focused Dart assignment case is source-derived
and checks compile-time compatibility only. The Kotlin source is Copyright © 2021 David Allison. The Dart adaptation and
test are Copyright © 2026 John Tsui; both are distributed under
`GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

## PythonExtensions collection and conversion helpers

`lib/src/python_extensions_collection_helpers.dart` and
`test/python_extensions_collection_helpers_test.dart` adapt the portable
collection and conversion helpers from
`libanki/src/main/java/com/ichi2/anki/libanki/utils/PythonExtensions.kt` in
AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. No direct pinned tests cover these
helpers; the focused Dart tests are source-derived. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.


## Key selection modifier filter

`lib/src/key_selection_dialog_utils.dart` and
`test/key_selection_dialog_utils_test.dart` adapt
`KeySelectionDialogUtils.disallowModifierKeyCodes()` from
`AnkiDroid/src/main/java/com/ichi2/anki/dialogs/KeySelectionDialogUtils.kt` in
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin
source declares `GPL-3.0-or-later` and has no separate copyright line. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

## `MapUtil.getKeyByValue`

`lib/src/map_util.dart` and `test/map_util_get_key_by_value_test.dart` adapt
`AnkiDroid/src/main/java/com/ichi2/utils/MapUtil.kt` from AnkiDroid 2.25.3
commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## OnlyOnce execution guards

`lib/src/only_once.dart` and `test/only_once_test.dart` adapt
`AnkiDroid/src/main/java/com/ichi2/anki/utils/OnlyOnce.kt` and
`AnkiDroid/src/test/java/com/ichi2/anki/utils/OnlyOnceTest.kt` from AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. Both upstream files
declare `GPL-3.0-or-later` and contain no separate copyright line. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
The host retains coroutine scheduling and Timber logging.

## ViewModel delayed initialization

`lib/src/view_model_delayed_initializer.dart` and
`test/view_model_delayed_initializer_test.dart` adapt
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ViewModelUtils.kt` from AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The contract is used
by `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/ChangeNoteTypeViewModel.kt`.
The Kotlin source declares `GPL-3.0-or-later` and has no separate copyright
line. The Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. The host retains coroutine scheduling, StateFlow, and Timber logging.

## View-model progress values

`lib/src/view_model_progress.dart` and `test/view_model_progress_test.dart`
adapt the portable state/value contracts from
`AnkiDroid/src/main/java/com/ichi2/anki/progress/ViewModelProgress.kt` and
`AnkiDroid/src/main/java/com/ichi2/anki/CoroutineHelpers.kt:570–630`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The first
source declares Copyright © 2026 Ashish Yadav; the second declares Copyright
© 2022 Ankitects Pty Ltd. Both are GPL-3.0-or-later. No direct pinned test for
`ViewModelProgress` was found. The Dart values and source-derived tests are
Copyright © 2026 John Tsui under GPL-3.0-or-later. The host retains
ProgressManager, StateFlow, ProgressContext updates and dispatch, Android
ProgressDialog, byte-size formatting, lifecycle, and UI. Root `COPYING` remains
unchanged.

## Reviewer mark-toggle callback operation

`lib/src/reviewer_mark_toggle_operation.dart` and
`test/reviewer_mark_toggle_operation_test.dart` port callback ordering from
`AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt:239–245`
in AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The operation awaits the current
card once, resolves its note once, calls `NoteService.toggleMark` once with that
note, reads `NoteService.isMarked` once with the same note after a successful
toggle, then publishes the exact Boolean after a successful read. Failures
propagate unchanged and stop later callbacks. Actual current-card and
collection access, NoteService mutation, coroutine scheduling, and Flow delivery
remain host-side. The source-derived tests cover callback order/count,
card/note identity, true/false publication, and failure short-circuits. The
Kotlin source declares `GPL-3.0-or-later` and has no separate copyright line.
The Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains unchanged.

## Reviewer answer-button next-time lookup

`lib/src/reviewer_answer_buttons_next_time_update.dart` and
`test/reviewer_answer_buttons_next_time_update_test.dart` port the sequential
lookup orchestration from `ReviewerViewModel.kt:651–658` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter awaits
the visibility callback, then the nullable queue-state callback only when
visible, then the next-time callback once only for a non-null state. It
preserves queue-state and computed-value identity; callback failures propagate
unchanged and stop later callbacks. The host retains preference and backend
access, `AnswerButtonsNextTime.from`/scheduler integration, nullable Flow
publication, coroutine scheduling, and answer-button presentation. The focused
cases are source-derived; no direct pinned `ReviewerViewModelTest` assertion
covers these gates, while `ReviewerTest.kt:383–390` checks an end-to-end button
update. The Kotlin source declares `GPL-3.0-or-later`; the Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains unchanged.

## Saved-search config orchestration

`lib/src/browser_saved_searches_config.dart` and
`test/browser_saved_searches_config_test.dart` adapt the source-level
`loadFromConfig`, `saveToConfig`, `byName`, `add`, `removeByName`, and `clear`
operations from
`AnkiDroid/src/main/java/com/ichi2/anki/browser/search/SavedSearches.kt`, pinned
to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
adapter reuses `BrowserSavedSearch` and delegates config access through host
callbacks. CollectionManager, Rust config serialization/storage, query
execution, Timber logging, and UI remain host-side. The focused tests pin
callback order/count, list identity and values, duplicate and missing-name
no-ops, query normalization, and unchanged callback error propagation. The
source declares `GPL-3.0-or-later` and has no separate copyright line; the Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains unchanged.

## AnimationPreferences interface

`lib/src/animation_preferences.dart` and
`test/animation_preferences_test.dart` adapt the `AnimationPreferences`
interface from
`common/src/main/java/com/ichi2/anki/common/preferences/AnimationPreferences.kt`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The host supplies the read-only
`removeAppAnimations` value; no preference storage or Android accessibility
implementation is included. The Kotlin source declares `GPL-3.0-or-later` and
has no separate copyright line. The Dart interface and contract test are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## JSONArray host adapters

`lib/src/json_array_adapters.dart` and `test/json_array_adapters_test.dart`
adapt `deepClone()`, `jsonObjectIterable()`, `jsonObjectIterator()`,
`stringIterable()`, `stringIterator()`, and `toStringList(key)` from
`common/src/main/java/com/ichi2/anki/common/utils/ext/JSONArray.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The source
file is Copyright © 2020 Arthur Milchior under GPL-3.0-or-later. It includes a
JSON.org permission notice for other code; no JSON.org implementation code is
copied into this adapter. The host retains JSONArray/JSONObject values, typed
reads, and JSONObject cloning. The Dart adapter preserves the source's repeated
scalar reads, typed reads, lazy iterator operations, successful-read index
advancement, and eager string-list materialization. The Dart implementation and
tests are Copyright © 2026 John Tsui under GPL-3.0-or-later. Root `COPYING`
remains byte-identical.

## JSONObject host adapters

`lib/src/json_object_adapters.dart` and
`test/json_object_adapters_test.dart` adapt `deepClone()`,
`deepClonedInto(clone)`, `fromMap(map)`, `getStringOrNull()`, and
`jsonObjectIterable()` from
`common/src/main/java/com/ichi2/anki/common/utils/ext/JSONObject.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The source
file is Copyright © 2020 Arthur Milchior and © 2024 Ashish Yadav under
GPL-3.0-or-later. The adapter preserves ordered key reads and writes, the
source's repeated scalar reads, typed reads for nested objects and arrays,
clone-target identity, and map iteration order. The host retains concrete JSON
representations, typed accessors, conversion behavior, and array cloning. The
source file includes a JSON.org permission notice for code in that file; no
JSON.org code is copied or attributed to the host or this adapter. The Dart
implementation and tests are Copyright © 2026 John Tsui under GPL-3.0-or-later.
Root `COPYING` remains byte-identical.

## JSONObject set overloads

`JsonObjectHostAdapter.setString`, `.setInt`, and `.setDouble` in
`lib/src/json_object_adapters.dart` and their focused cases in
`test/json_object_adapters_test.dart` adapt the matching `JSONObject.set`
overloads from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/utils/PythonExtensions.kt`,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin source
declares `GPL-3.0-or-later` and has no separate copyright line. No direct
pinned test for these overloads was found; the Dart cases are source-derived.
The host owns JSONObject storage, JSON representation and conversion, and
`put` behavior; the adapter forwards each original key and value once and
propagates callback failures unchanged. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## JSON property delegates

`lib/src/json_property_delegates.dart` and
`test/json_property_delegates_test.dart` adapt the six typed property delegates
and `JSONObjectHolder` factories from
`common/src/main/java/com/ichi2/anki/common/json/JSONContainer.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The source
declares `GPL-3.0-or-later` and has no separate copyright line. The Dart
adaptation and tests are Copyright © 2026 John Tsui under GPL-3.0-or-later.
Host callbacks preserve typed JSON access, optional-read behavior, `put` calls,
and host errors; no JSON.org implementation code is copied. Root `COPYING`
remains byte-identical.

## JSONContainer

`lib/src/json_container.dart` and `test/json_container_test.dart` adapt
`JSONObjectHolder` and `JSONContainer<T>` from
`common/src/main/java/com/ichi2/anki/common/json/JSONContainer.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The source
declares `GPL-3.0-or-later` and has no separate copyright line. The Dart
adaptation keeps host JSON objects, arrays, typed reads, and indexed writes on
the host side. It preserves lazy holder construction during iteration, exact
index forwarding, and eager construction for `indices`. Dart's
`Iterable.length` getter represents the Kotlin `length()` operation. No
JSON.org implementation code is copied. The Dart implementation and tests are
Copyright © 2026 John Tsui under GPL-3.0-or-later. Root `COPYING` remains
byte-identical.

## `JSONContainer<T>` array extension wrappers

`lib/src/json_container.dart` and `test/json_container_test.dart` adapt
`JSONContainer<T>.append`, `remove`, `index`, and `insert` from
`libanki/src/main/java/com/ichi2/anki/libanki/utils/PythonExtensions.kt`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. No direct pinned tests for these
extensions were found. The source declares `GPL-3.0-or-later` and has no
separate copyright line. Host callbacks own the array operations; Dart maps
Kotlin `Optional<Int>` to `int?` (`null` for absence and the same integer when
present). The Dart implementation and tests are Copyright © 2026 John Tsui
under the same license. The callbacks are optional to preserve existing
constructor calls; using a wrapper without its callback raises `StateError`.
Root `COPYING` remains byte-identical.

## Throwable root cause

`lib/src/root_cause.dart` and `test/root_cause_test.dart` adapt
`Throwable.getRootCause()` from
`common/src/main/java/com/ichi2/anki/common/utils/ext/Throwable.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin
source is Copyright © 2026 Ashish Yadav under GPL-3.0-or-later. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

## JSON content comparison

`lib/src/json_content_equals.dart` and `test/json_content_equals_test.dart`
adapt `JSONObject.contentEquals()` from
`common/src/main/java/com/ichi2/anki/common/utils/ext/JSONObject.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. This source
file identifies GPL-3.0-or-later and Copyright © 2020 Arthur Milchior and ©
2024 Ashish Yadav. The Dart behavior preserves recursive map/list comparison
and delegates number rendering to the host's exact JSON formatter. The source
file also carries a JSON.org permission notice for separate code; no JSON.org
code is copied into this adaptation. The Dart implementation and tests are
Copyright © 2026 John Tsui under GPL-3.0-or-later. Root `COPYING` remains
byte-identical.

## Numeric helpers

`lib/src/numeric_helpers.dart` and `test/numeric_helpers_test.dart` adapt
`Long.ifZero()` and `Float.clamp()` from the pinned AnkiDroid 2.25.3 common
sources `Long.kt` and `Float.kt` at commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. Both source files declare
GPL-3.0-or-later and no separate copyright line for these methods. `Float.kt`
contains a distinct Apache-2.0 Kotlin `_Ranges.kt` excerpt, which is not copied
into the Float clamp implementation here. The Dart implementation and tests are
Copyright © 2026 John Tsui under GPL-3.0-or-later. Root `COPYING` remains
byte-identical.

## String ellipsizing

`lib/src/string_ellipsize.dart` and `test/string_ellipsize_test.dart` adapt
`String.ellipsize()` from
`common/src/main/java/com/ichi2/anki/common/utils/StringUtils.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The host
provides the same `BreakIterator.getCharacterInstance(Locale.ROOT)` safe-boundary
calculation. The Kotlin source is GPL-3.0-or-later with no method-specific
copyright line; this adapter copies no AOSP Apache-licensed implementation. The
Dart implementation and tests are Copyright © 2026 John Tsui under
GPL-3.0-or-later. Root `COPYING` remains byte-identical.

## String index helpers

`lib/src/string_index_helpers.dart` and
`test/string_index_helpers_test.dart` adapt the three `indexOfOrNull` and
`lastIndexOfOrNull` overloads from
`common/src/main/java/com/ichi2/anki/common/utils/StringUtils.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. Results use
UTF-16 indexes and preserve first/last and start-bound behavior. The optional
case-insensitive comparison is supplied by the host using Kotlin/JVM Char
semantics. The source is GPL-3.0-or-later with no method-specific copyright
line; the separate AOSP Apache-2.0 excerpt in the same file is not copied here.
The Dart implementation and tests are Copyright © 2026 John Tsui under
GPL-3.0-or-later. Root `COPYING` remains byte-identical.

## String title casing

`lib/src/to_title_case.dart` and `test/to_title_case_test.dart` adapt
`StringUtils.toTitleCase()` from
`common/src/main/java/com/ichi2/anki/common/utils/StringUtils.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The host
supplies Kotlin/JVM-compatible blank detection and the current default-locale
case operations; Dart preserves the source's null/blank early returns, UTF-16
split, and callback order. The Kotlin source is GPL-3.0-or-later with no
method-specific copyright line. The Dart implementation and tests are Copyright
© 2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## HTML encoding

`lib/src/html_encode.dart` and `test/html_encode_test.dart` adapt
`String.htmlEncode()` from
`common/src/main/java/com/ichi2/anki/common/utils/StringUtils.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. That Kotlin
method identifies its implementation as copied from
`android.text.TextUtils.htmlEncode`. The adapted excerpt is Copyright © 2006
The Android Open Source Project and licensed under Apache-2.0; its license text
is included at `LICENSES/Apache-2.0.txt`. The containing AnkiDroid source file
is GPL-3.0-or-later. The Dart adaptation and tests are Copyright © 2026 John
Tsui and are distributed with this repository under GPL-3.0-or-later, which is
compatible with Apache-2.0. Root `COPYING` remains byte-identical.

## String collection factories

`lib/src/string_list_factories.dart` and
`test/string_list_factories_test.dart` adapt
`emptyStringMutableList(size)` and `emptyStringArray(size)` from
`common/src/main/java/com/ichi2/anki/common/utils/StringUtils.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The first
factory returns a growable list; the second returns a fixed-length collection
whose entries remain replaceable, matching the source's `MutableList<String>`
and `Array<String>` distinction. The Kotlin file is GPL-3.0-or-later and also
contains a separately identified Apache-2.0 AOSP `htmlEncode` excerpt; that
excerpt is not copied into this adaptation. The Dart implementation and tests
are Copyright © 2026 John Tsui under GPL-3.0-or-later. Root `COPYING` remains
byte-identical.

## Profile list item

`lib/src/profile_item.dart` and `test/profile_item_test.dart` adapt
`ProfileItem` from
`AnkiDroid/src/main/java/com/ichi2/anki/preferences/profiles/ProfileItem.kt`
and the behavior of `String.firstGraphemeOrNull()` from
`common/src/main/java/com/ichi2/anki/common/utils/StringUtils.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Dart
model preserves ProfileId/name value equality and uppercases the exact first
grapheme supplied by the host, returning `?` when absent. The host continues to
use the pinned BreakIterator behavior; the Apache-2.0 StringUtils implementation
is not copied into this repository. `ProfileItem.kt` is Copyright © 2026 Ashish
Yadav under GPL-3.0-or-later; this attributes the Kotlin source and does not
assign authorship of the Dart adaptation to Ashish Yadav. The Dart implementation
and tests are Copyright © 2026 John Tsui under GPL-3.0-or-later. Root `COPYING`
remains byte-identical.

This repository contains a partial, modified Dart port of code from
[AnkiDroid](https://github.com/ankidroid/Anki-Android), release 2.25.3, commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. It is an independent project and
does not imply endorsement by the AnkiDroid or Anki projects.

## CSV importer destination

`lib/src/csv_importer_destination.dart` and
`test/csv_importer_destination_test.dart` adapt
`CsvImporterDestination(filePath)` from
`anki-common/src/main/kotlin/com/ichi2/anki/common/destinations/CsvImporterDestination.kt:1–8`
and `toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/pages/CsvImporter.kt:105–110`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter retains the exact path
and delegates once to the host equivalent of `CsvImporter.getIntent(context,
filePath)`, returning its exact result. Android Context, Intent construction,
Bundle/key and activity behavior remain host-side; so do cached-file copying
and TaskStackBuilder navigation in `Import.kt:55–63`. Focused source-derived
tests cover empty and unusual paths, exact context/path forwarding, callback
count, Intent identity and exception propagation. No direct pinned test for
this `toIntent` extension was found. The Kotlin sources declare
`GPL-3.0-or-later` and have no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## Study options and statistics destination Intents

`lib/src/study_options_destination_to_intent.dart`,
`lib/src/statistics_destination_to_intent.dart`, and
`test/screen_destinations_test.dart` adapt the common `StudyOptionsDestination`
and `StatisticsDestination` singleton sources and their host `toIntent`
projections in AnkiDroid 2.25.3. The Kotlin sources declare
`GPL-3.0-or-later` and have no separate copyright line. This identifies the
upstream sources and does not attribute the Dart adaptations to upstream
authors. The Dart implementations and tests are Copyright © 2026 John Tsui
under the same license. Root `COPYING` remains byte-identical. See
`ANKIIDROID_UPSTREAM.md` for the pinned paths and behavior mapping.

## Note Editor caller codes

`lib/src/note_editor_caller.dart` and `test/note_editor_caller_test.dart`
adapt `NoteEditorFragment.Companion.NoteEditorCaller` from
`AnkiDroid/src/main/java/com/ichi2/anki/NoteEditorFragment.kt:2716–2735`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The enum names, values, declaration
order, exact lookup, and unknown-value failure are retained.
`lib/src/note_editor_add_note_args.dart` adapts
`NoteEditorFragment.Companion.addNoteArgs()` at `NoteEditorFragment.kt:2757` to
a fresh map containing only `CALLER` with the `DECKPICKER` caller code (`3`);
the Android host still constructs the `Bundle` and handles navigation. Focused
source-derived cases are in `test/note_editor_add_note_args_test.dart`; no
direct pinned test for this helper was found. The Kotlin source declares
`GPL-3.0-or-later` and carries file-level Copyright (c) 2012 Norbert Nagold and
(c) 2014 Timothy Rae; those names refer to the Kotlin source, not authorship of
the Dart adaptation. The Dart adaptation and tests are Copyright © 2026 John
Tsui under `GPL-3.0-or-later`. No direct pinned test for `fromValue()` was found.
Root `COPYING` remains byte-identical.

`lib/src/note_editor_add_note_to_intent.dart` and
`test/note_editor_add_note_to_intent_test.dart` adapt the `AddNote` branch of
`NoteEditorDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/NoteEditorDestination.kt:18–22`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent, writes `CALLER` with `DECKPICKER` (`3`), then writes a non-null deck ID
unchanged as the `DECK_ID` Long extra, and returns the same Intent. Context,
Android Intent/Activity construction and typed extra writes remain host-side;
callback failures propagate and stop later operations. The pinned
`AnkiDroid/src/test/java/com/ichi2/anki/NoteEditorTest.kt` covers AddNote with
a supplied deck ID and verifies selection. Focused Dart cases additionally
cover null, zero and negative IDs, call order, intent identity and callback
failure short circuits. The Kotlin source declares `GPL-3.0-or-later` and has
SPDX Copyright (c) 2024 Sanjay Sargam; this identifies the Kotlin source only
and does not attribute the Dart adaptation to him. The Dart implementation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## Note Editor instant-note Intent

`lib/src/note_editor_add_instant_note_to_intent.dart` and
`test/note_editor_add_instant_note_to_intent_test.dart` adapt the
`AddInstantNote` branch of `NoteEditorDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/NoteEditorDestination.kt:28–33`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent, writes `CALLER` with `INSTANT_NOTE_EDITOR` (`14`), then always writes
the exact shared text as a String extra under `Intent.EXTRA_TEXT`
(`android.intent.extra.TEXT`), including when it is empty, and returns the
same Intent. Context, Activity component, Android Intent, and typed extra
handling remain host-side; callback failures propagate and stop subsequent
operations. Focused tests cover exact values and order, empty and nonempty text,
Intent identity, and callback failure short circuits. The Kotlin source
declares `GPL-3.0-or-later` and has SPDX Copyright (c) 2024 Sanjay Sargam; this
identifies the Kotlin source only and does not attribute the Dart adaptation to
him. The Dart implementation and tests are Copyright © 2026 John Tsui under
the same license. Root `COPYING` remains byte-identical.

## Note Editor image-occlusion Intent

`lib/src/note_editor_image_occlusion_to_intent.dart` and
`test/note_editor_image_occlusion_to_intent_test.dart` adapt the
`ImageOcclusion` branch of `NoteEditorDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/NoteEditorDestination.kt:23–27`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent, writes `CALLER` with `IMG_OCCLUSION` (`12`), always forwards the
nullable URI unchanged as the `image_uri` Parcelable extra, and returns that
same Intent. Context, Activity component, Android Intent, and Uri/Parcelable
handling remain host-side; callback failures propagate and stop subsequent
operations. Focused source-derived tests cover call order, both nullable URI
cases, identity, and failure short circuits. No direct pinned test for this
branch was found. The Kotlin source declares `GPL-3.0-or-later` and has SPDX
Copyright (c) 2024 Sanjay Sargam; this identifies the source only and does not
attribute the Dart adaptation to him. The Dart implementation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## Note Editor edit-from-previewer Intent

`lib/src/note_editor_edit_from_previewer_to_intent.dart` and
`test/note_editor_edit_from_previewer_to_intent_test.dart` adapt the
`EditNoteFromPreviewer` branch of `NoteEditorDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/NoteEditorDestination.kt:33–38`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent, writes `CALLER` with `PREVIEWER_EDIT` (`9`), writes the exact card ID as
a Long under `editCid`, and returns that same Intent. Context, Activity
component, Android Intent, and typed extra behavior remain host-side; callback
failures propagate and stop subsequent operations. Focused source-derived tests
cover key/value mapping, call order, zero/negative/large IDs, identity, and
failure short circuits. No direct pinned test for this branch was found. The
Kotlin source declares `GPL-3.0-or-later` and has SPDX Copyright (c) 2024
Sanjay Sargam; this identifies the Kotlin source only and does not attribute
the Dart adaptation to him. The Dart implementation and tests are Copyright ©
2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## Note Editor fragment creation with arguments

`lib/src/note_editor_fragment_new_instance.dart` adapts
`NoteEditorFragment.Companion.newInstance(args: Bundle)` from
`AnkiDroid/src/main/java/com/ichi2/anki/NoteEditorFragment.kt:2748–2751`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. It creates one host fragment,
assigns the exact supplied opaque Bundle value to that fragment's arguments
once, and returns that same fragment. Construction and assignment failures
propagate unchanged and stop subsequent work; Android Fragment and Bundle
behavior remain host-side. Focused source-derived cases are in
`test/note_editor_fragment_new_instance_test.dart`. The Kotlin source declares
`GPL-3.0-or-later` and carries file-level Copyright (c) 2012 Norbert Nagold and
(c) 2014 Timothy Rae; these identify the Kotlin source and do not claim those
authors wrote the Dart adapter. The Dart implementation and tests are Copyright
© 2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## Note Editor fragment creation from a destination

`noteEditorFragmentNewInstanceFromDestination()` in
`lib/src/note_editor_fragment_new_instance.dart` adapts
`NoteEditorFragment.Companion.newInstance(destination: NoteEditorDestination)`
from `AnkiDroid/src/main/java/com/ichi2/anki/NoteEditorFragment.kt:2753–2754`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. It calls the host destination-to-
Bundle conversion first, then delegates the exact Bundle to the existing
fragment factory adapter. The host conversion callback, fragment construction,
and argument assignment remain outside the Dart port; failures propagate
unchanged. The Kotlin source declares `GPL-3.0-or-later` and carries file-level
Copyright (c) 2012 Norbert Nagold and (c) 2014 Timothy Rae. Those names record
the Kotlin source provenance only. The Dart adaptation and tests are Copyright
© 2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## Note Editor Reviewer add-note Intent

`lib/src/note_editor_add_note_from_reviewer_to_intent.dart` and
`test/note_editor_add_note_from_reviewer_to_intent_test.dart` adapt the
`AddNoteFromReviewer` branch of `NoteEditorDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/NoteEditorDestination.kt:38–43`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent, writes `CALLER` with `REVIEWER_ADD` (`11`), and writes the exact
non-null animation as the `finishAnimation` Parcelable extra; null omits the
animation extra. Context, Activity component, Android Intent, and Parcelable
behavior remain host-side; callback failures propagate and stop subsequent
operations. Focused source-derived tests cover caller key/value, null omission,
exact animation forwarding, source order, Intent identity, and failure short
circuits. No direct pinned test for this `toIntent` branch was found. The Kotlin
source declares `GPL-3.0-or-later` and has SPDX Copyright (c) 2024 Sanjay
Sargam; this identifies the Kotlin source only and does not attribute the Dart
adaptation to him. The Dart implementation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## Note Editor Card Browser add-note Intent

`lib/src/note_editor_add_note_from_card_browser_to_intent.dart` and
`test/note_editor_add_note_from_card_browser_to_intent_test.dart` adapt the
`AddNoteFromCardBrowser` branch of `NoteEditorDestination.toIntent(context)`
from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/NoteEditorDestination.kt:43–50`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent, writes `CALLER` with `CARDBROWSER_ADD` (`7`), then writes the exact
search terms under `SEARCH` and Boolean `false` under `inCardBrowserActivity`.
It writes `DECK_ID` as a Long only for a positive, non-null deck ID, and returns
the same Intent. Context, Activity component, Android Intent and typed extra
handling remain host-side; callback failures propagate and stop later
operations. Focused source-derived tests cover the exact key/type/value order,
empty search, null/zero/negative/positive deck IDs, identity, and callback
failure short circuits. The pinned `CardBrowserViewModelTest.kt:288` covers
creation of the typed destination fields, not this `toIntent` branch. The Kotlin
source declares `GPL-3.0-or-later` and has SPDX Copyright (c) 2024 Sanjay
Sargam; this identifies the Kotlin source only and does not attribute the Dart
adaptation to him. The Dart implementation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## Note Editor copy-note Intent

`lib/src/note_editor_copy_note_to_intent.dart` and
`test/note_editor_copy_note_to_intent_test.dart` adapt the `CopyNote` branch of
`NoteEditorDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/NoteEditorDestination.kt:60–65`,
with its variant fields declared at
`anki-common/src/main/kotlin/com/ichi2/anki/common/destinations/NoteEditorDestination.kt:87–94`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent and writes `CALLER: 8`, the exact `DECK_ID`, the exact `CONTENTS` string,
and a fresh ordered copy of the `TAGS` list, preserving empty strings, empty
lists, order, and duplicates. It returns the same Intent; callback failures
propagate unchanged and stop subsequent writes. Android Context, Activity,
Intent, typed extra behavior, and JVM array allocation remain host-side.
Focused source-derived tests cover exact extras and order, payload boundaries,
fresh list projection, identity, and failure short circuits. The pinned
`NoteEditorTest.kt:330–350,903–908` covers copy-note launch and selected deck
ID, not every raw extra. The Kotlin source declares `GPL-3.0-or-later` and has
SPDX Copyright (c) 2024 Sanjay Sargam; this identifies the Kotlin source only.
The Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

## `Time.utcOffset()`

`utcOffset()` in `lib/src/time_utils.dart` and source-derived cases in
`test/time_utc_offset_test.dart` adapt `Time.utcOffset()` from
`common/src/main/java/com/ichi2/anki/common/time/Time.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The host creates one
default Calendar and reads `ZONE_OFFSET` then `DST_OFFSET` from it once each.
The adapter preserves signed Int32 addition and subtraction wrapping, truncating
division toward zero, the exact Double result, and failure propagation in source
order. Default time-zone, DST, and Calendar behavior remain host-side. No direct
pinned test was found; the focused cases are source-derived. The Kotlin source
is GPL-3.0-or-later with no separate copyright line. The Dart implementation
and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## `Time.genToday(utcOffset)`

`genToday()` in `lib/src/time_utils.dart` and source-derived cases in
`test/gen_today_test.dart` adapt `Time.genToday(utcOffset: Double)` from
`common/src/main/java/com/ichi2/anki/common/time/Time.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter preserves
the formatter and GMT setup, one clock read, Kotlin/JVM `Double.toLong()`
truncation and saturation, wrapping signed 64-bit offset arithmetic, default-zone
Gregorian calendar assignment, formatting, and the unchanged string passed to
the host SQL-date parser. Formatter, time-zone, calendar, Date, and
`java.sql.Date.valueOf` semantics remain host-side. No direct pinned test for
`genToday` was found. The Kotlin source declares `GPL-3.0-or-later` and has no
separate copyright line. The Dart implementation and tests are Copyright ©
2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## `Time.gregorianCalendar(timeInMS)`

`gregorianCalendar()` in `lib/src/time_utils.dart` and focused source-derived
cases in `test/time_gregorian_calendar_test.dart` adapt `Time.gregorianCalendar(timeInMS)`
from `common/src/main/java/com/ichi2/anki/common/time/Time.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. It creates
one host default Gregorian calendar, assigns the exact supplied milliseconds
once to that same calendar, and returns it. Creation and assignment failures
propagate unchanged and stop later operations. Concrete JVM GregorianCalendar
and default time-zone behavior remain host-side; the adapter does not normalize
the timestamp. No direct pinned test was found. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart implementation
and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## `MockTime`

`MockTime` in `lib/src/time_utils.dart` and focused cases in
`test/time_mock_time_test.dart` adapt
`common/src/main/java/com/ichi2/anki/common/time/MockTime.kt` from AnkiDroid
2.25.3, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. It
returns the current milliseconds before advancing by the signed Int32 step,
and preserves the source's nested signed Int64 arithmetic in `addM()` and
`addD()`. Its component constructor uses the same timestamp path: resolve GMT,
construct a host Gregorian calendar with the exact date components, assign the
same time-zone object, set milliseconds, then read the calendar time. Callback
failures propagate unchanged and stop later calls. Host JVM TimeZone and
GregorianCalendar normalization, defaults, and failures remain host-side. The
pinned `MockTimeTest.dateTest` checks `2020-08-07 07:00 GMT` as
`1596783600000L`; source-derived cases also cover stepping, overflow, callback
order, and short-circuiting. `MockTime.kt` declares `GPL-3.0-or-later` without
a separate copyright line; the direct test credits Arthur Milchior (2021).
The Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

## `Time.currentDate` and `Time.calendar()`

`currentDate()` and `calendar()` in `lib/src/time_utils.dart`, with focused
source-derived cases in `test/time_current_date_calendar_test.dart`, adapt the
getter and method from
`common/src/main/java/com/ichi2/anki/common/time/Time.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. `currentDate()` reads
host milliseconds exactly once before constructing the host date. `calendar()`
creates one host calendar first, then reads and constructs the date, assigns
that identical date, and returns the identical calendar. Failures propagate
unchanged and stop later callbacks. Concrete JVM Date/Calendar, time-zone, DST,
and Gregorian behavior remain host-side. No direct pinned tests for these
members were found. The source declares `GPL-3.0-or-later` and has no separate
copyright line. The Dart implementation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## Note Editor pass-arguments Intent

`lib/src/note_editor_pass_arguments_to_intent.dart` and
`test/note_editor_pass_arguments_to_intent_test.dart` adapt the
`PassArguments` branch of `NoteEditorDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/NoteEditorDestination.kt:67–72`,
with its `arguments` and nullable `action` fields declared at
`anki-common/src/main/kotlin/com/ichi2/anki/common/destinations/NoteEditorDestination.kt:102–107`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent, forwards the exact Bundle once with `putExtras`, then assigns the exact
nullable action with `setAction` (including null), and returns the same Intent.
Callback failures propagate unchanged and stop subsequent operations. Android
Context, Activity component, Intent, Bundle, and API behavior remain host-side.
Focused source-derived tests cover operation order, Bundle and Intent identity,
null and non-null actions, and failure short circuits. No direct pinned test for
this Intent branch was found. The Kotlin source declares `GPL-3.0-or-later` and
has SPDX Copyright (c) 2024 Sanjay Sargam; this identifies the Kotlin source
only and does not attribute the Dart adaptation to him. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## Note Editor edit-selection Intent

`lib/src/note_editor_edit_selection_to_intent.dart` and
`test/note_editor_edit_selection_to_intent_test.dart` adapt the `EditSelection`
branch of `NoteEditorDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/NoteEditorDestination.kt:50–59`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent, writes `CALLER: 1`, then the first ID as Long extra `CARD_ID`, a fresh
ordered copy of all IDs (including duplicates) as `CARD_IDS`, the required
animation as `finishAnimation` Parcelable, and the exact Boolean under
`inCardBrowserActivity`. It reads the first ID after writing the caller, so an
empty list fails at that point without later extras. Context, Activity
component, Intent, Parcelable and LongArray handling remain host-side; callback
failures propagate and stop subsequent operations. Focused cases cover exact
values/order, first ID, copied array, empty-list behavior, Intent identity, and
failure short circuits. The pinned NoteEditor test uses `toBundle()` and does
not directly test this Intent branch. The Kotlin source declares
`GPL-3.0-or-later` and has SPDX Copyright (c) 2024 Sanjay Sargam; this is
attribution for the Kotlin source only. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical; see [ANKIDROID_UPSTREAM.md](ANKIDROID_UPSTREAM.md).

## Note Editor newline replacement preference

`lib/src/note_editor_should_replace_newlines.dart` and
`test/note_editor_should_replace_newlines_test.dart` adapt
`NoteEditorFragment.Companion.shouldReplaceNewlines()` from
`AnkiDroid/src/main/java/com/ichi2/anki/NoteEditorFragment.kt:2759–2762`, pinned
to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
adapter performs one host shared-preferences lookup followed by one Boolean
read for key `noteEditorNewlineReplace` with default `true`, returns the exact
stored value, and propagates callback failures unchanged. Android app context
and preference storage remain host-side. The Kotlin source declares
`GPL-3.0-or-later` and carries file-level Copyright (c) 2012 Norbert Nagold and
(c) 2014 Timothy Rae; those are source-file attributions and do not assign
those authorship claims to the Dart files. The Dart implementation and tests
are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## `NoteEditorFragment.Companion.shouldHideToolbar()`

`noteEditorShouldHideToolbar()` in
`lib/src/note_editor_should_hide_toolbar.dart` adapts
`NoteEditorFragment.Companion.shouldHideToolbar()` from
`AnkiDroid/src/main/java/com/ichi2/anki/NoteEditorFragment.kt:2772–2776`, pinned
to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. It
looks up host shared preferences once, reads Boolean key
`noteEditorShowToolbar` once with default `true`, then returns the logical
negation of that value. Both callback failures propagate unchanged and stop
later operations; app context, SharedPreferences, and preference storage remain
host-side. Focused source-derived tests in
`test/note_editor_should_hide_toolbar_test.dart` cover the exact key/default,
both stored values, operation order, negation, and failure propagation; no
direct pinned test for this helper was found. The Kotlin source declares
`GPL-3.0-or-later` and carries file-level Copyright (c) 2012 Norbert Nagold and
(c) 2014 Timothy Rae; these identify the source file and do not claim authorship
of the Dart adaptation. The Dart implementation and tests are Copyright © 2026
John Tsui under the same license. Root `COPYING` remains byte-identical.

## Generic out-of-memory guard

`lib/src/run_with_oom_check.dart` and `test/run_with_oom_check_test.dart`
adapt the generic `runWithOOMCheck(action, onError)` helper from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/Exceptions.kt:46–58`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. Dart cannot portably identify the
JVM `OutOfMemoryError`; the host supplies concrete platform type resolution
through the required classifier callback. A classified error is passed
unchanged to the nullable handler and returns null after success. The source
declares `GPL-3.0-or-later` and has no separate copyright line; the Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license. No
direct pinned test for this helper was found. Root `COPYING` remains
byte-identical.

## User-friendly exception text

`lib/src/context_get_user_friendly_error_text.dart` and
`test/context_get_user_friendly_error_text_test.dart` adapt
`Context.getUserFriendlyErrorText(e)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/Exceptions.kt:18–37`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The port preserves the direct
translatable-message return, including blank messages, followed by ordered
`localizedMessage`, `message`, simple-name, and host-localized unknown-error
fallbacks. Exception classification and JVM property access, Kotlin blank
semantics, and Android resource resolution remain host-side. The source declares
`GPL-3.0-or-later` and has no separate copyright line; the Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. No direct pinned
AnkiDroid test for this method was found. Root `COPYING` remains byte-identical.

## CoroutineWorker foreground handling

`lib/src/coroutine_worker_try_set_foreground.dart` and
`test/coroutine_worker_try_set_foreground_test.dart` adapt
`CoroutineWorker.trySetForeground(foregroundInfo)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/CoroutineWorker.kt:13–19`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. WorkManager foreground execution
and Timber logging remain host-side. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line; the Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. No direct pinned
test for this helper was found. Root `COPYING` remains byte-identical.

## Bitmap dimensions from collection media

`lib/src/context_bitmap_size.dart` and `test/context_bitmap_size_test.dart`
adapt `BitmapSize` and `Context.getSizeOfBitmapFromCollection(filename)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Context.kt:43–64`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. Android Context,
CollectionHelper, File, BitmapFactory, Options, and decoding remain host-side.
The source declares `GPL-3.0-or-later` and has no separate copyright line; the
Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. No direct pinned test for this helper or data class was found. Root
`COPYING` remains byte-identical.

## Adapted source

`lib/src/image_view_set_image_drawable_safe.dart` and
`test/image_view_set_image_drawable_safe_test.dart` adapt
`ImageView.setImageDrawableSafe(drawable, onError)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/ImageView.kt:14–25`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter runs the source-order
drawable assignment inside a host-supplied OOM guard and maps its null result
to false. Android ImageView and platform-specific OOM classification remain
host-side. The Kotlin file declares `GPL-3.0-or-later` and has no separate
copyright line; the Dart adaptation and tests are Copyright © 2026 John Tsui
under the same license. No direct pinned test for this extension was found.
Root `COPYING` remains byte-identical.

`lib/src/chip_checked_background.dart` and
`test/chip_checked_background_test.dart` adapt the `Chip.hasCheckedBackground`
property from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Chip.kt:16–24`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The port preserves the one checked
state read and the ordered `setCheckable(true)`, `setChecked(value)`,
`setCheckable(false)` writes; callback failures propagate and stop later calls.
Android Material Chip behavior and color resources remain host-side. The pinned
Kotlin source declares `GPL-3.0-or-later`; the Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
unchanged.

`lib/src/json_reader.dart` and `test/json_reader_test.dart` adapt
`JsonReader.readObject()` and the single-document check from
`File.readJson()` in
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/JsonReader.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The Dart projection preserves
recursive source order, the host-provided JSON-null sentinel, source integer
width, finite-double checking, exact malformed-input messages, and propagation
of parser/container failures. The host supplies Android `JsonReader`
tokenization and exception identity, `JSONObject`/`JSONArray` construction and
insertion, UTF-8 file reader creation, and reader ownership/closing.
`JsonReader.kt` and its direct test
`AnkiDroid/src/test/java/com/ichi2/anki/utils/ext/JsonReaderTest.kt` declare
`GPL-3.0-or-later` and have no separate copyright line. The Dart adaptation
and focused tests are Copyright © 2026 John Tsui under the same license. Root
`COPYING` remains byte-identical.

`lib/src/json_writer.dart` and `test/json_writer_test.dart` adapt
`JsonWriter.writeObject()` and its recursive value writer from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/JsonWriter.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The projection preserves streaming
operation order, recursive object/array traversal, host `JSONArray.opt(index)`
behavior, null-sentinel handling, Boolean/Number writer dispatch, fallback
`toString()` string conversion, and unchanged failure propagation. Android
`JsonWriter` escaping/encoding/chunking, org.json behavior, and `File.writeJson()`
UTF-8 buffered writer creation and close ownership remain host-side. The pinned
`AnkiDroid/src/test/java/com/ichi2/anki/utils/ext/JsonWriterTest.kt` covers
streaming serialization, bounded chunks, and write failures. The Kotlin source
and direct test declare `GPL-3.0-or-later` and have no separate copyright line.
The Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

`lib/src/bundle_utils.dart` and `test/bundle_utils_test.dart` adapt the five
scalar accessors `getLongOrNull`, `getIntOrNull`, `requireLong`, `requireString`,
and `requireBoolean` from `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/BundleUtils.kt`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The host supplies the narrow
`BundleUtilsAccess` interface; Android `Bundle` coercion and parcelable or
class-loader compatibility remain host-side. Nullable access checks presence
once and reads only when present. Required access preserves source order and
messages; Dart `StateError` corresponds to Kotlin `IllegalStateException`, and
Dart `ArgumentError` corresponds to the `IllegalArgumentException` from a null
`requireString` result. Host callback failures propagate unchanged. The pinned
`AnkiDroid/src/test/java/com/ichi2/utils/BundleUtilsTest.kt` directly covers
nullable Long and required Long/Boolean presence and read behavior. Additional
source-derived Dart cases cover nullable Int, exact messages and call order,
null required strings, and callback propagation. The Kotlin implementation
has `SPDX-License-Identifier: GPL-3.0-or-later` and Copyright © 2021 Tarek
Mohamed Abdalla <tarekkma@gmail.com>. The Dart adaptation and tests are
Copyright © 2026 John Tsui under `GPL-3.0-or-later`. Root `COPYING` remains
byte-identical.

`lib/src/card_stats_no_card_clean.dart` and
`test/card_stats_no_card_clean_test.dart` adapt
`Translations.cardStatsNoCardClean()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Translations.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The helper
calls the host callback for localized text once and globally removes only the
ASCII parentheses and period in the source character class `[().]`; all other
content, whitespace, and line breaks remain intact, and callback exceptions
propagate. Android translation-resource loading remains host-side. No direct
pinned test was found for this extension. The Kotlin file declares
`GPL-3.0-or-later` and Copyright © 2025 lukstbit
<52494258+lukstbit@users.noreply.github.com>. The Dart adaptation and focused
tests are Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`. Root
`COPYING` remains byte-identical.

`lib/src/dummy_scheduler.dart` and `test/dummy_scheduler_test.dart` adapt
`DummyScheduler` from
`libanki/src/main/java/com/ichi2/anki/libanki/sched/DummyScheduler.kt`, pinned
to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
adapter retains the exact opaque collection reference, always returns null for
`card`, and always throws generic `Exception("v1/v2 scheduler not supported")`.
The base `Scheduler`, generated card/rating/collection types, and backend remain
host-side. No direct pinned `DummyScheduler` test was found; the focused Dart
cases are source-derived. The source is Copyright (c) 2011 Norbert Nagold,
Copyright (c) 2012 Kostas Spyropoulos, and Copyright (c) 2013 Houssam Salem,
and is licensed under `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui, marked with SPDX `GPL-3.0-or-later`, and distributed
under the same license. Root `COPYING` remains byte-identical.

`lib/src/scheduler_answer_card.dart` and `test/scheduler_answer_card_test.dart`
adapt the `Scheduler.answerCard(card, states, rating)` extension from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Scheduler.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
projection invokes the host answer builder first, increments the recorded
answer count only after it succeeds, uses signed 32-bit Kotlin `Int` wrap
semantics, and returns the identical answer object. Scheduler, card/state/rating
types, answer construction, and backend behavior remain host-side.
`Scheduler.kt` declares `GPL-3.0-or-later` and has no separate copyright line.
The Dart adaptation and focused tests are Copyright © 2026 John Tsui under
`GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

`lib/src/recycler_view_run_when_not_computing_layout.dart` and
`test/recycler_view_run_when_not_computing_layout_test.dart` adapt
`RecyclerView.runWhenNotComputingLayout(action)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/RecyclerView.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter reads the host layout
state once, then either posts the same action token once or runs it once;
callback failures propagate unchanged. Android scheduling stays host-side. The
pinned Kotlin source declares `GPL-3.0-or-later` and has no separate copyright
line. The Dart adaptation and tests are Copyright © 2026 John Tsui under the
same license. Root `COPYING` remains byte-identical.

`lib/src/decks_update.dart` and `test/decks_update_test.dart` adapt
`Decks.update(did, block)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Deck.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The helper looks up
once, null-checks the deck, invokes the mutation block, then saves the same
object. Dart's null-check `TypeError` corresponds to Kotlin's `!!`; failures
propagate and stop later operations in source order. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
focused tests are Copyright © 2026 John Tsui under `GPL-3.0-or-later`. Root
`COPYING` remains byte-identical.

`lib/src/deck_default_config.dart` and
`test/deck_default_config_test.dart` adapt `Decks.defaultConfig` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Decks.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin getter calls
`getConfig(confId = 1)!!`; the Dart projection calls its host callback exactly
once with ID 1 and returns the same object. A null result throws Dart's
`TypeError` through the null-check operator, preserving Kotlin's `!!` failure.
`Decks.kt` declares `GPL-3.0-or-later` and has no separate copyright line. The
Dart adaptation and focused tests are Copyright © 2026 John Tsui under
`GPL-3.0-or-later`. Root `COPYING` remains unchanged.

`lib/src/input_stream_convert_to_string.dart` and
`test/input_stream_convert_to_string_test.dart` adapt the ordered line-reading
control flow of `InputStream.convertToString()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/InputStream.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin
file declares `SPDX-License-Identifier: GPL-3.0-or-later` and has no separate
copyright line; there is no direct pinned test for this method. The Dart
adaptation and source-derived tests are Copyright © 2026 John Tsui and marked
`GPL-3.0-or-later`. The Dart projection catches `Exception` to model Kotlin's
Java `Exception` catch, while `Error` and warning-callback failures propagate.
The host retains byte decoding, the default charset, Android
`InputStreamReader`/4096-character `BufferedReader`, stream closing, and Timber
logging. Root `COPYING` remains byte-identical.

`lib/src/state_flow_var_delegate.dart` and
`test/state_flow_var_delegate_test.dart` adapt `MutableStateFlow<T>.asVar()`
from `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/MutableStateFlow.kt`,
pinned to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`.
The Kotlin source declares `GPL-3.0-or-later` and has no separate copyright
line; the Dart adaptation and focused tests are Copyright © 2026 John Tsui and
marked `GPL-3.0-or-later`. The delegate retains a host mutable-value object and
forwards direct reads and writes, while the host retains flow emission,
conflation, dispatch, Android saved state, and lifecycle behavior. Root
`COPYING` remains byte-identical.

`lib/src/notetype_cloze_text_fields.dart` and
`test/notetype_cloze_text_fields_test.dart` adapt
`getAllClozeTextFields()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/NoteType.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin source declares
`SPDX-License-Identifier: GPL-3.0-or-later` and has no separate copyright line.
Its direct test,
`AnkiDroid/src/test/java/com/ichi2/utils/NoteTypeTest.kt:testGetAllClozeTexts`,
is Copyright © 2024 Ashish Yadav and marked `GPL-3.0-or-later`. The Dart
adaptation and focused tests are Copyright © 2026 John Tsui and marked
`GPL-3.0-or-later`. Rust `NotetypeJson`, JSON parsing, persistence, and backend
access remain host-side; the Dart API accepts only the host cloze flag and
template question formats. Its API documents that Dart maps both zero and
multiple `Iterable.single` values to `StateError`, while Kotlin uses
`NoSuchElementException` and `IllegalArgumentException`, respectively. Root
`COPYING` remains byte-identical.

`lib/src/int_clamp.dart` and `test/int_clamp_test.dart` adapt `Int.clamp()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Int.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The AnkiDroid file
contains the GNU GPL version 3-or-later notice and incorporates the
`_Ranges.kt` excerpt at line 1447 from Kotlin commit
`6ea9f879abd61ba9578b322eb07ff6a8450de11f`, Copyright 2010–2024 JetBrains
s.r.o. and Kotlin Programming Language contributors, under Apache-2.0. The
Dart adaptation retains both source/license notices and preserves the source's
ordered comparisons without validating reversed bounds. The focused tests
cover values within and at the bounds, equal bounds, and reversed bounds. The
Dart adaptation and tests are Copyright © 2026 John Tsui and marked
`GPL-3.0-or-later`; root `COPYING` remains byte-identical.

`lib/src/int_if_not_zero.dart` and `test/int_if_not_zero_test.dart` adapt
`Int.ifNotZero` from AnkiDroid 2.25.3
`common/src/main/java/com/ichi2/anki/common/utils/ext/Int.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The upstream method returns without
calling its block for zero and invokes it once with every nonzero receiver;
callback failures propagate unchanged. The source is marked
`GPL-3.0-or-later` and names no separate copyright holder. The Dart adaptation
and tests are Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`; root
`COPYING` remains byte-identical.

`lib/src/whole_and_fraction.dart` and `test/whole_and_fraction_test.dart` adapt
`Double.wholeAndFraction()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Double.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin source declares
`GPL-3.0-or-later` and Copyright © 2026 Shaan Narendran
<shaannaren06@gmail.com>. The Dart adaptation and focused tests are Copyright
© 2026 John Tsui and marked `GPL-3.0-or-later`. The method keeps Kotlin/JVM
`Double.toLong()` behavior (truncate, NaN to zero, and saturation at signed
64-bit bounds), followed by binary64 subtraction of the converted whole value.
Its public `whole` field is `BigInt` to retain Long values on JavaScript.
Root `COPYING` remains byte-identical.

`lib/src/card_type_name.dart` and `test/card_type_name_test.dart` adapt the
`CardTypeName` wrapper from
`AnkiDroid/src/main/java/com/ichi2/anki/notetype/CardTypeName.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under `GPL-3.0-or-later`. Kotlin trim,
case-insensitive equality, lowercase hashing, and preserved spelling are
documented with the source boundary in [ANKIIDROID_UPSTREAM.md](ANKIIDROID_UPSTREAM.md).
Template editing, duplicate-name handling, rename UI/localization, and backend
or persistence work remain host-side. Root `COPYING` remains byte-identical.

## Field filters and chain

`lib/src/field_filter.dart` adapts `FilterContext`, the `FieldFilter` default
contract, all built-ins including `TextToSpeechFilter`, `TextToSpeechOptions`,
`FieldFilters.ALL`, and `FieldFilterChain` from
`AnkiDroid/src/main/java/com/ichi2/anki/model/FieldFilters.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. It preserves context fields,
defaults, copy transitions, data-class value behavior, filter names,
applicability gates, context updates, chain validity and callback order,
duplicate-by-name rejection, and reverse filter rendering.
`NoSuggestFilter.apply()` implements the source's guarded replacement of all
eligible `[[type:` markers. The pinned
`AnkiDroid/src/test/java/com/ichi2/anki/model/FieldFilterChainTest.kt` covers
empty/single/multiple rendering, duplicate refusal, HTML/cloze/type/no-suggest/
pronunciation constraints, and invalid TTS gating; focused Dart coverage is in
`test/field_filter_test.dart`, `test/field_filter_chain_test.dart`, and
`test/field_filter_tts_test.dart`. The TTS tests cover source fixture rendering,
empty-present option values, source ordering and suffix behavior, validity,
terminal chain behavior, binary32 values, Kotlin Float formatting boundaries
and special values, structural nullable data-class equality/hash and mutable
voice lists, data-class string output, and `FieldFilters.ALL` order. The template parser/rendering
pipeline, `TemplateManager.fieldFilters` runtime registration, Android UI, and
Fragment lifecycle remain host-side.
The pinned Kotlin file and test declare `SPDX-License-Identifier: GPL-3.0-or-later` and contain no separate copyright line. The Dart adaptation
and tests are Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`. Root
`COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/notifications/NotificationId.kt` and
  `AnkiDroid/src/main/java/com/ichi2/anki/worker/UniqueWorkNames.kt` (pinned
  AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declare
  `SPDX-License-Identifier: GPL-3.0-or-later` and have no separate copyright
  line. Their ordered public constants are adapted as `NotificationId` in
  `lib/src/notification_id.dart` (`SYNC = 101`, `SYNC_MEDIA = 123`) and
  `UniqueWorkNames` in `lib/src/unique_work_names.dart` (`SYNC = "sync"`,
  `SYNC_MEDIA = "syncMedia"`). The pinned
  `AnkiDroid/src/test/java/com/ichi2/anki/ConstantUniquenessTest.kt` declares
  `GPL-3.0-or-later` and Copyright © 2024 WPum
  <27683756+WPum@users.noreply.github.com>; its reflection helper directly
  checks uniqueness for these two objects plus two other, unported objects.
  `test/sync_constants_test.dart` asserts exact values and order and uniqueness
  for each selected group. Android notification APIs, WorkManager, sync
  execution, and scheduling remain host-side. The Dart adaptation and focused
  test are Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`. Root
  `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/utils/MimeTypeUtils.kt` (pinned
  AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) supplies the five ordered
  `CSV_TSV_MIME_TYPES` values adapted as `MimeTypeUtils.csvTsvMimeTypes` in
  `lib/src/mime_type_utils.dart`. The Kotlin file includes the full GNU GPL
  version 3-or-later notice and Copyright © 2025 argon2r
  <vincentcs008@gmail.com>, but has no SPDX identifier marker. Its direct
  integration test,
  `AnkiDroid/src/test/java/com/ichi2/anki/dialogs/ImportFileSelectionFragmentTest.kt:43–50`,
  declares `GPL-3.0-or-later`, is Copyright © 2026 Ashish Yadav
  <mailtoashish693@gmail.com>, and checks that the picker Intent receives the
  same MIME values in order. Android Intent and import-picker construction and
  behavior remain host-side. The Dart static final property preserves the
  source array's stable shared mutable semantics; its focused test is in
  `test/mime_type_utils_test.dart`. The adaptation and Dart test are Copyright
  © 2026 John Tsui and marked `GPL-3.0-or-later`. Root `COPYING` remains
  byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/startup/StoragePolicy.kt`,
  `anki-common/src/main/kotlin/com/ichi2/anki/common/storage/AnkiDroidFolder.kt`,
  and direct tests in
  `AnkiDroid/src/test/java/com/ichi2/anki/startup/StoragePolicyTest.kt` (pinned
  AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declare
  `SPDX-License-Identifier: GPL-3.0-or-later` and have no separate copyright
  line; no method-specific authorship is asserted. The portable folder enum,
  `Fixed` and `UserChoosesOnPermissionScreen` policies, and
  `folderToPersist()` behavior are adapted in `lib/src/storage_policy.dart`.
  `test/storage_policy_test.dart` ports the first two direct upstream behaviors
  and checks equality/string projections. Android permission querying,
  `StoragePermissionSet.storagePolicy` mapping, startup/path persistence,
  collection opening, and filesystem behavior remain host-side; the KDoc link
  to `StorageDecision` is not a runtime dependency. The Dart adaptation and
  focused tests are Copyright © 2026 John Tsui and marked
  `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/AnkiDroidJsAPI.kt` (pinned AnkiDroid
  2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `GPL-3.0-or-later` and Copyright (c) 2020 Mani
  <infinyte01@gmail.com>. Its `ApiContract` field projection,
  `ApiResult` variants/envelope, and `requireApiVersion()` policy are adapted in
  `lib/src/ankidroid_js_api_contract.dart`, preserving identity equality,
  source field order, empty-string handling, version branch behavior, callback
  order, and the `Exception` warning boundary. `ApiResult` preserves its
  Boolean, Integer, Float, Long, and String variants, status/value fields, and
  ordered `success` then `value` host projection; the four source conversion
  overloads project Boolean, Int, Long, and String values to their matching
  variants. Android `JSONObject` encoding, Java number formatting and
  exceptions, UTF-8 conversion, JVM boxed numeric widths, bridge dispatch, Java
  semver parsing/comparison, JSON byte decoding, Android UI/thread scheduling,
  and logging remain host-side. `parseJsApiContract()` reads the host-parsed
  `JSONObject` fields using source `optString` calls in version/developer/data
  order before invoking the compatibility gate. The host retains byte decoding,
  JSON parsing, fallback/null/coercion semantics, JSON exception classification,
  Timber logging, localized UI, and UI-thread scheduling. The Dart adapter logs
  only host-classified `JSONException` values before invoking the localized
  invalid-JSON UI callback, then returns null; unrelated and catch-body callback
  failures propagate. The source companion values `VALUE_KEY = "value"` and
  `SUCCESS_KEY = "success"` are in `lib/src/ankidroid_js_api_constants.dart`.
  The pinned `AnkiDroidJsAPITest.kt` helper constructs a valid `0.0.3` contract;
  its Boolean, Int, Long, and String result helpers are integration-test
  expectations, with no direct test of the result variants or Float. Focused
  source-derived cases are in `test/ankidroid_js_api_contract_test.dart`. The
  Dart adaptation and tests are Copyright © 2026 John Tsui and marked
  `GPL-3.0-or-later`. Its `CardDataForJsApi` container at lines 605–613 is
  adapted as `CardDataForJsApi` in `lib/src/ankidroid_js_api_card_data.dart`,
  retaining all eight mutable fields, declaration order, source defaults, and
  identity equality. Focused source-derived cases in
  `test/ankidroid_js_api_card_data_test.dart` cover defaults, mutability, and
  identity semantics; the pinned API integration uses `nextTime1` but does not
  directly test the data-container defaults. Activity population,
  scheduling/time calculations, JSON response construction/encoding, and
  WebView/JavaScript dispatch remain host-side. The Dart adaptation and tests
  are Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`. Root `COPYING`
  remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/export/Filename.kt` and its direct
  test `AnkiDroid/src/test/java/com/ichi2/anki/export/FilenameTest.kt` (pinned
  AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) both declare
  `SPDX-License-Identifier: GPL-3.0-or-later` and contain no separate copyright
  line; no method-specific authorship is asserted. `Filename.sanitize()` in
  `lib/src/filename.dart` adapts the exact invalid-character replacement and the
  value equality/hash/string projection, with focused cases in
  `test/filename_test.dart`. That test ports the four pinned direct cases and
  separately checks value semantics. The host retains file creation, path and
  extension handling, and platform filesystem rules. The Dart adaptation and
  focused tests are Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`.
  Root `COPYING` remains byte-identical; redistribution of this adapted code is
  subject to the GPL-3.0-or-later terms in that file.

- `AnkiDroid/src/main/java/com/ichi2/anki/browser/search/SearchString.kt` and
  its direct test
  `AnkiDroid/src/test/java/com/ichi2/anki/browser/search/SearchStringTest.kt`
  (pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declare
  `SPDX-License-Identifier: GPL-3.0-or-later` and have no separate copyright
  line. The private-constructor inline value wrapper is adapted in
  `lib/src/search_string.dart`, preserving value equality, Kotlin/JVM string
  hashing, exact string projection, UTF-16 code-unit length, and `EMPTY`.
  `fromValidatedBackendSearchString()` only wraps a string already built and
  validated by the backend; query construction, parsing/validation, backend
  exception translation, generated search types, collection methods, and
  backend/Rust search behavior remain host-side. The pinned test exercises
  backend query-building paths without directly asserting wrapper semantics;
  focused source-derived cases are in `test/search_string_test.dart`. The Dart
  adaptation and focused test are Copyright © 2026 John Tsui and marked
  `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/model/CardStateFilter.kt` (pinned
  AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later` and has no separate copyright
  line; no method-specific authorship is asserted. The enum and exact `toSearch`
  fragments are adapted in `lib/src/card_state_filter.dart`, with focused
  source-derived cases in `test/card_state_filter_test.dart`. The pinned
  `CardBrowserViewModelTest.kt` passes `ALL_CARDS` through tag filtering but
  does not directly assert `toSearch`; no dedicated `CardStateFilter` test was
  found. The host retains UI selection, query composition, and search execution.
  The Dart adaptation and focused tests are Copyright © 2026 John Tsui and
  marked `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/jsaddons/NpmUtils.kt`
  (`NpmUtils.validateName`, pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `GPL-3.0-or-later` and Copyright © 2021 Mani
  <infinyte01@gmail.com>. The pinned
  `AnkiDroid/src/test/java/com/ichi2/anki/jsaddons/NpmUtilsTest.kt` carries the
  same GPL license text and copyright. Ordered validation, scoped-name
  recursion, and first-invalid Timber messages are adapted in
  `lib/src/npm_package_name.dart`; the direct cases from its single
  `validateNameTest` method and source-derived boundary/adapter cases are in
  `test/npm_package_name_test.dart`. The host supplies Java default-locale
  lowercase, Java UTF-8 URL encoding, and Timber logging callbacks. The Dart
  adaptation and tests are Copyright © 2026 John Tsui and marked
  `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/jsaddons/AddonData.kt`,
  `AddonModel.kt`, and `AddonsConst.kt` (pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declare
  `GPL-3.0-or-later` and Copyright © 2021 Mani
  <infinyte01@gmail.com>. `AnkiDroid/src/main/java/com/ichi2/anki/AnkiDroidJsAPIConstants.kt`
  carries the GPL license notice and Copyright © 2020 Mani
  <infinyte01@gmail.com>. The parsed `AddonData`/`DistInfo` values,
  `AddonModel`, the `AddonValidationResult` variants, the three add-on
  constants, and `getAddonModelFromAddonData()` are adapted in
  `lib/src/addon_model.dart`. The JS API error codes (including the source
  spelling `ANKI_JS_ERROR_CODE_BURT_NOTE`), current/minimum API versions, and
  ordered flag-name to `ViewerCommand` mapping are adapted in
  `lib/src/ankidroid_js_api_constants.dart`. Only the referenced enum values
  are used; Android bindings and default actions are not ported here. The Dart
  projection supplies
  `validateNpmPackageName()`'s locale-lowercase, URL-encoding, and logging
  callbacks; it preserves the early required-field guard, ordered accumulated
  errors, defaults, and nullable registry `dist`.

  The pinned
  `AnkiDroid/src/test/java/com/ichi2/anki/jsaddons/AddonModelTest.kt` is
  Copyright © 2021 Mani <infinyte01@gmail.com> and marked
  `GPL-3.0-or-later`; its `test-js-addon.json` list fixture supplies two valid
  entries. The Dart cases in `test/addon_model_test.dart` port the direct pure
  missing-name, missing-keywords, missing-version, invalid-type, missing-`dist`,
  and absent-optional-metadata checks and cover successful projection.
  `getAddonModelListFromAddonData()` in `lib/src/addon_model.dart` adapts the
  list method's iteration over constructed `AddonData`: it preserves valid
  model order, invokes one host callback with each invalid item's ordered error
  list, and aggregates those errors in source order. The list cases in
  `test/addon_model_list_test.dart` cover mixed fixture input, logging order,
  empty input, and callback failure. JSON-file mapping, unreadable-file
  handling, URL-list loading, JSON decoding/unknown-key behavior, directory
  listing, URL parsing/fetching, HTTP, Timber implementation, and filesystem
  handling remain host-side. The IO/serialization wrappers
  `getAddonModelFromJson()` and `getAddonModelListFromJson()` are not ported.
  The adaptation and focused tests are Copyright © 2026 John Tsui and marked
  `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/analytics/AnalyticsSamplePercentage.kt:1–38`
  (pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later` and Copyright © 2026 Ashish
  Yadav <mailtoashish693@gmail.com>; no method-level authorship is asserted.
  Its range/sentinel validation, initialization predicate, constants, and
  integer-value equality/hash and string behavior are adapted in
  `lib/src/analytics_sample_percentage.dart`, with focused source-derived cases
  in `test/analytics_sample_percentage_test.dart`. No direct focused test for
  this value was found in the pinned source. Analytics collection,
  resource/configuration lookup, Firebase, event-sampling effects, and transport
  remain host-side. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/backend/AnkiBackendLanguage.kt` and
  `AnkiDroid/src/test/java/com/ichi2/anki/backend/AnkiBackendLanguageTest.kt`
  (pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declare
  `SPDX-License-Identifier: GPL-3.0-or-later` and contain no separate copyright
  line; no method-specific authorship is asserted. The value and language-tag
  parser are adapted in `lib/src/anki_backend_language.dart`, with focused cases
  in `test/anki_backend_language_test.dart`. The host supplies Java
  `Locale.Builder` conversion and extension removal through a callback; it should
  return null for `IllformedLocaleException`, while unexpected failures
  propagate. Direct parsing preserves source-accepted spelling and applies the
  `heb`/`ind`/`tgl`/`hi` aliases. The pinned test loops over configured
  `LanguageUtil.APP_LANGUAGES` and `BACKEND_LANGS`; those lists are not copied or
  covered by this bounded unit. Root `COPYING` remains byte-identical.


- `AnkiDroid/src/main/java/com/ichi2/anki/deckpicker/DeckPickerViewModel.kt:374–387`
  (`loadDeckList`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later`; the file header contains no
  copyright text, and no method-specific authorship is asserted. Its ordered
  collection-open and fingerprint checks, fire-and-forget background-backup
  launch, log, and joined deck-count reload are adapted in
  `lib/src/deck_picker_load_deck_list.dart`, with focused cases in
  `test/deck_picker_load_deck_list_test.dart`. The pinned test search found no
  direct `loadDeckList` coverage; existing tests exercise related
  `reloadDeckCounts` and `updateDeckList` behavior only. Collection state,
  Android fingerprint, backup execution, Timber, reload Job semantics,
  `launchCatchingIO`, IO dispatch, and lifecycle remain host-side. Root
  `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/deckpicker/DeckPickerViewModel.kt:501–506`
  (`disableDeckAndChildrenShortcuts`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later`; its file header contains no
  copyright text, and no method-specific authorship is asserted. The
  host-callback subtree lookup, eager ordered ID stringification, and single
  emission are adapted in `lib/src/deck_picker_disable_deck_shortcuts.dart`,
  with focused cases in `test/deck_picker_disable_deck_shortcuts_test.dart`.
  The pinned `DeckPickerViewModelTest` directly checks emission of the selected
  deck and its descendants; nullable, ordering, and failure branches are
  source-derived. The host retains due-tree/backend access,
  `launchCatchingIO`, lifecycle, Flow delivery, and Android shortcut handling.
  Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/deckpicker/DeckPickerViewModel.kt:215–222,482–498`
  (`deleteSelectedDeck`, `createIcon`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later`; the file header contains no
  copyright text, and no method-specific authorship is asserted. The selected
  deck lookup followed by delete-job delegation/join, and the shortcut name
  lookup followed by basename and payload emission, are adapted in
  `lib/src/deck_picker_lookup_callbacks.dart`, with focused cases in
  `test/deck_picker_delete_selected_deck_callbacks_test.dart` and
  `test/deck_picker_create_icon_callbacks_test.dart`. The host retains actual
  collection access, coroutine/Job semantics, IO scheduling, Flow delivery,
  and Android shortcut handling. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/browser/CardBrowserViewModel.kt:908–927`
  (`onAppendSelectedRows` and `onRemoveSelectedRows`; pinned AnkiDroid 2.25.3
  commit `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later` and has no file-level copyright
  line; no method-specific authorship is asserted. The source-ordered post-mutation
  effects are adapted in `lib/src/browser_selected_row_refresh_effects.dart`,
  with focused source-derived cases in
  `test/browser_selected_row_refresh_effects_test.dart`. The host supplies
  post-mutation selected-row state and retains selection mutation, Android
  coroutine/flow delivery, and Timber. The pinned
  `CardBrowserViewModelTest.selected rows are refreshed` verifies resulting flow
  values but does not assert these mode-reason gates or effect order. Root
  `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:733–735`
  (`CardTemplateFragment.onViewCreated()` initial selected-item expression;
  pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked
  `GPL-3.0-or-later`. Its file-level SPDX credits Copyright © 2014 Timothy Rae
  and © 2018 Mike Hardy; no method-specific authorship is asserted. Its
  source-ordered lazy fallback and single host setter call are adapted in
  `lib/src/card_template_fragment_initial_selected_tab.dart`, with focused
  source-derived cases in
  `test/card_template_fragment_initial_selected_tab_test.dart`. Android Bundle,
  generated key, tab map, bottom navigation, listener behavior, and UI remain
  host-side. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:787–806`
  (`CardTemplateFragment.onViewCreated()` window-insets callback; pinned
  AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked
  `GPL-3.0-or-later`. Its file-level SPDX credits Copyright © 2014 Timothy Rae
  and © 2018 Mike Hardy; no method-specific authorship is asserted. The deferred
  callback orchestration is adapted in
  `lib/src/card_template_fragment_apply_window_insets.dart`, with focused
  source-derived cases in
  `test/card_template_fragment_apply_window_insets_test.dart`. Android inset
  masks/samples, binding and view access, padding and visibility mutations remain
  host-side. The pinned `CardTemplateEditorTest.kt` has inset-driven keyboard/back
  scenarios but no direct assertion for this callback. Root `COPYING` remains
  byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:803–804`
  (`CardTemplateFragment.onViewCreated()` attach callback; pinned AnkiDroid
  2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked
  `GPL-3.0-or-later`. Its file-level SPDX credits Copyright © 2014 Timothy Rae
  and © 2018 Mike Hardy; no method-specific authorship is asserted. Its root
  receiver evaluation and deferred attach callback forwarding are adapted in
  `lib/src/card_template_fragment_request_insets_on_attach.dart`, with focused
  source-derived cases in
  `test/card_template_fragment_request_insets_on_attach_test.dart`. Android
  views, attach registration, lifecycle, and `ViewCompat` remain host-side. The
  pinned `CardTemplateEditorTest.kt` exercises inset-driven keyboard/back
  behavior but has no direct assertion for this attach callback. Root
  `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:809–821`
  (`CardTemplateFragment.onViewCreated()` initial focus block; pinned AnkiDroid
  2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked
  `GPL-3.0-or-later`. Its file-level SPDX credits Copyright © 2014 Timothy Rae
  and © 2018 Mike Hardy; no method-specific authorship is asserted. The lazy
  current-page check and deferred edit-field lookup are adapted in
  `lib/src/card_template_fragment_initial_focus.dart`, with focused source-derived
  cases in `test/card_template_fragment_initial_focus_test.dart`. The host
  retains pager state, Android `EditText.post` and `requestFocus`, and keyboard
  behavior; the source explicitly avoids automatic keyboard display. The pinned
  `CardTemplateEditorTest.kt` has no direct assertion for this block. Root
  `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:708–732`
  (bottom-navigation `setOnItemSelectedListener`; pinned AnkiDroid 2.25.3
  commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked
  `GPL-3.0-or-later`. Its file-level SPDX credits Copyright © 2014 Timothy Rae
  and © 2018 Mike Hardy; no method-specific authorship is asserted. The
  source-ordered callback orchestration is in
  `lib/src/card_template_fragment_bottom_navigation_selection.dart`, with
  focused source-derived cases in
  `test/card_template_fragment_bottom_navigation_selection_test.dart`. Android
  MenuItem/title, resource IDs, tab map, fragment/model/template mutation, view
  state, and menu invalidation remain host-side. Root `COPYING` remains
  byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:747–764`
  (`CardTemplateFragment`'s `TextWatcher.afterTextChanged`; pinned AnkiDroid
  2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked
  `GPL-3.0-or-later`. Its file-level SPDX credits Copyright © 2014 Timothy Rae
  and © 2018 Mike Hardy; no method-specific authorship is asserted. The
  source-ordered portable orchestration is in
  `lib/src/card_template_fragment_after_text_changed.dart`, with focused
  source-derived cases in
  `test/card_template_fragment_after_text_changed_test.dart`. Android
  `Editable` and template/model mutation, Handler/Runnable scheduling, and pager
  state remain host-side. Styling writes to the fragment's stored `tempModel`,
  while the later template update resolves Activity `tempNoteType!!` separately.
  `CardTemplateEditorTest.kt`
  contains no direct test for this `TextWatcher` method. Root `COPYING` remains
  byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1008–1024`
  (`CardTemplateFragment.setupMenu`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a
  `GPL-3.0-or-later` source file with file-level SPDX copyright notices for
  Timothy Rae (2014) and Mike Hardy (2018); no method-specific authorship is
  asserted. Its Activity/MenuHost cast, deferred provider callbacks, menu
  inflation then common-menu setup, item-selection return, and RESUMED lifecycle
  registration are adapted in
  `lib/src/card_template_fragment_setup_menu.dart`, with focused source-derived
  cases in `test/card_template_fragment_setup_menu_test.dart`. Android Activity,
  MenuHost, MenuProvider, Menu, MenuInflater, MenuItem, lifecycle, and resource
  types remain host-side. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:261–263`
  (`CardTemplateEditor.onPageSelected`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a
  `GPL-3.0-or-later` source file with file-level SPDX copyright notices for
  Timothy Rae (2014) and Mike Hardy (2018); no method-specific authorship is
  asserted. Its selected-fragment focus callback is adapted in
  `lib/src/card_template_editor_page_selected_focus.dart`, with focused
  source-derived cases in
  `test/card_template_editor_page_selected_focus_test.dart`. Android ViewPager2,
  Fragment, view binding, EditText, and focus remain host-side. Root `COPYING`
  remains unchanged.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:544–548`
  (`CardTemplateEditor.templateFragment`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a
  `GPL-3.0-or-later` source file with file-level SPDX copyright notices for
  Timothy Rae (2014) and Mike Hardy (2018); no method-specific authorship is
  asserted. Its adapter ID and tagged fragment lookup are adapted in
  `lib/src/card_template_editor_template_fragment.dart`, with focused
  source-derived cases in
  `test/card_template_editor_template_fragment_test.dart`. Android pager,
  adapter, FragmentManager, and Fragment remain host-side. Root `COPYING`
  remains unchanged.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:566–569`
  (`TemplatePagerAdapter.createFragment`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a `GPL-3.0-or-later`
  source file with file-level SPDX copyright notices for Timothy Rae (2014) and
  Mike Hardy (2018); no method-specific authorship is asserted. Its one-lookup,
  null-fallback, host-factory projection is adapted in
  `lib/src/card_template_editor_create_fragment.dart`, with focused
  source-derived cases in
  `test/card_template_editor_create_fragment_test.dart`. Android map/view IDs,
  note ID, Fragment, and Bundle construction remain host-side. Root `COPYING`
  remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:361–404`
  (`CardTemplateEditor.onCollectionLoaded`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a
  `GPL-3.0-or-later` source file with file-level SPDX copyright notices for
  Timothy Rae (2014) and Mike Hardy (2018); no method-specific authorship is
  asserted. Its ordered host-callback projection is adapted in
  `lib/src/card_template_editor_on_collection_loaded.dart`, with focused
  source-derived cases in
  `test/card_template_editor_on_collection_loaded_test.dart`. The host retains
  Collection and note-type operations, Android pager/adapter and tab mediator,
  ActionBar/resources, logging, and Activity lifecycle. The pinned source marks
  this method `@NeedsTest`; no direct pinned test was found for this method, so
  the Dart cases are source-derived. Root `COPYING` remains unchanged.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:294–333`
  (`loadTemplatePreviewerFragmentIfFragmented`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) is from a source file marked
  `GPL-3.0-or-later` with file-level SPDX copyright notices for Timothy Rae
  (2014) and Mike Hardy (2018); no method-specific authorship is asserted. Its
  callback projection is adapted in
  `lib/src/card_template_fragment_load_previewer_if_fragmented.dart`, with
  focused source-derived cases in
  `test/card_template_fragment_load_previewer_if_fragmented_test.dart`. Android
  context, notetype/note/collection, fragment manager, resources, layout params,
  suspending collection/task scheduling and task/error handling remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:831–869`
  (`CardTemplateFragment.ActionModeCallback`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a source file marked
  `GPL-3.0-or-later` with file-level SPDX copyright notices for Timothy Rae
  (2014) and Mike Hardy (2018); no method-specific authorship is asserted. Its
  source-ordered action-mode callback projection is adapted in
  `lib/src/card_template_fragment_action_mode_callback.dart`, with focused
  source-derived cases in
  `test/card_template_fragment_action_mode_callback_test.dart`. Android action
  mode/menu objects, resources, and the dialog remain host-side. Pinned
  `CardTemplateEditorTest.kt` tests dialog integration but has no direct test
  for this callback.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:875–916`
  (`CardTemplateFragment.showInsertFieldDialog`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a source file marked
  `GPL-3.0-or-later` with SPDX copyright notices for Timothy Rae (2014) and
  Mike Hardy (2018); no method-specific authorship is asserted. Its source-order
  host callback projection is adapted in
  `lib/src/card_template_fragment_show_insert_field_dialog.dart`, with focused
  source-derived cases in
  `test/card_template_fragment_show_insert_field_dialog_test.dart`. The pinned
  `CardTemplateEditorTest.testInsertFieldInCorrectFragmentAfterNavigation`
  directly covers successful insertion into the intended fragment after pager
  navigation; it does not isolate these callback decisions, whose Dart cases
  are source-derived. Android Fragment/dialog/models, coroutine execution,
  metadata/backend query, and UI remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:922–953`
  (`CardTemplateFragment.showRenameDialog`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a source file marked
  `GPL-3.0-or-later` with SPDX copyright notices for Timothy Rae (2014) and
  Mike Hardy (2018); no method-specific authorship is asserted. Its
  source-ordered host callback projection is adapted in
  `lib/src/card_template_fragment_show_rename_dialog.dart`, with focused
  source-derived cases in
  `test/card_template_fragment_show_rename_dialog_test.dart`. The
  `CardTypeName` trim/equality/hash/`toString()` contract is adapted in
  `lib/src/card_type_name.dart`, while the CardTemplate editor still obtains
  names. Temporary model/template/JSON access, Android Context/dialog and UI,
  logs, adapter/pager/previewer, and Activity/lifecycle behavior remain
  host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:955–965`
  (`CardTemplateFragment.showRepositionDialog`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a source file marked
  `GPL-3.0-or-later` with SPDX copyright notices for Timothy Rae (2014) and
  Mike Hardy (2018); no method-specific authorship is asserted. Its ordered
  dialog setup and deferred warning/TODO callback are adapted in
  `lib/src/card_template_fragment_show_reposition_dialog.dart`, with focused
  source-derived cases in
  `test/card_template_fragment_show_reposition_dialog_test.dart`. Android
  Context, dialog, pager adapter, lifecycle, and Timber remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1057–1066`
  (`CardTemplateFragment.showOrphanNoteDialog`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a source file marked
  `GPL-3.0-or-later` with SPDX copyright notices for Timothy Rae (2014) and
  Mike Hardy (2018); no method-specific authorship is asserted. Its ordered
  context, builder, resource and show callbacks are adapted in
  `lib/src/card_template_fragment_show_orphan_note_dialog.dart`, with focused
  source-derived cases in
  `test/card_template_fragment_show_orphan_note_dialog_test.dart`. Android
  Context, AlertDialog.Builder, resource constants, lifecycle, and UI remain
  host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1550–1574` (`CardTemplateFragment.deleteTemplate`) is Copyright © 2014 Timothy Rae and © 2018 Mike Hardy and marked `GPL-3.0-or-later` upstream. Its source-ordered collection filtering, per-match log and temporary-note-type removal, assignment/update, and pager effects are adapted in `lib/src/card_template_fragment_delete_template.dart`; focused source-derived cases are in `test/card_template_fragment_delete_template_test.dart`. The host retains `NotetypeJson`, `CardTemplates`/JSONArray, the null assertion, Timber, ordinal updater, adapter, pager, animation, and UI. Pinned `CardTemplateEditorTest.testDeleteTemplate` and `testDeleteTemplateWithSelectivelyGeneratedCards` cover integration behavior.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:418–430`
  (`isKeyboardOpen`, `updateDiscardChangesCallback`; pinned AnkiDroid 2.25.3
  commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is from a source file
  marked `GPL-3.0-or-later` with SPDX copyright notices for Timothy Rae (2014)
  and Mike Hardy (2018). The narrow callback sequence is adapted in
  `lib/src/card_template_editor_keyboard_discard_gate.dart`, with focused
  source-derived cases in
  `test/card_template_editor_keyboard_discard_gate_test.dart`. No
  method-specific authorship is asserted. Android Fragment/View/binding/bottom
  navigation, lifecycle, and callback object remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt`
  (`CardTemplateFragment.saveNoteType`, lines 1091–1119) is marked
  `GPL-3.0-or-later` upstream. Its file SPDX header credits Timothy Rae
  (2014) and Mike Hardy (2018); no method-specific authorship is asserted. Its
  callback order and `Exception` boundary are adapted in
  `lib/src/card_template_fragment_save_note_type.dart`, with focused cases in
  `test/card_template_fragment_save_note_type_test.dart`. Android views,
  Activity/lifecycle, resources, task/progress UI, temporary-model `!!` read,
  model/database, logging, and success effects remain host-side. The pinned
  `CardTemplateEditorTest` covers successful confirm/save flows in context;
  the focused branch and error cases are source-derived.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:180–182`
  (anonymous `OnBackPressedCallback.handleOnBackPressed`; pinned AnkiDroid 2.25.3
  commit `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a
  `GPL-3.0-or-later` source file with file-level SPDX copyright notices for
  Timothy Rae (2014) and Mike Hardy (2018); no method-specific authorship is
  asserted. Its one-call discard-dialog callback projection is adapted in
  `lib/src/card_template_editor_back_dispatcher.dart`, with focused
  source-derived coverage in `test/card_template_editor_back_dispatcher_test.dart`.
  Android dispatcher, callback lifecycle, and dialog remain host-side. Root
  `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:433–441`
  (`showDiscardChangesDialog`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a source file marked
  `GPL-3.0-or-later` with SPDX copyright notices for Timothy Rae (2014) and
  Mike Hardy (2018); the method itself states no separate attribution. Its
  deferred confirmation callback and dialog-result forwarding are adapted in
  `lib/src/card_template_editor_discard_confirmation.dart`, with focused
  source-derived cases in
  `test/card_template_editor_discard_confirmation_test.dart`. Android dialog,
  Timber, temporary-model/cache access, and Activity lifecycle remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:347–359`
  (`CardTemplateEditor.onActionBarBackPressed`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a source file marked
  `GPL-3.0-or-later` with SPDX copyright notices for Timothy Rae (2014) and
  Mike Hardy (2018); no method-specific authorship is asserted. Its ordered
  note-type check and discard-or-finish callback are adapted in
  `lib/src/card_template_editor_action_bar_back.dart`, with focused
  source-derived cases in
  `test/card_template_editor_action_bar_back_test.dart`. Android Activity,
  dialog, lifecycle, and view remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1305–1314`
  (`CardTemplateFragment.onModelSaved`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) comes from a source file marked
  `GPL-3.0-or-later` with SPDX copyright notices for Timothy Rae (2014) and
  Mike Hardy (2018); the method itself states no separate attribution. Its
  source-ordered log, lazy confirm-button lookup/enable, temporary note type
  clear, and Activity finish are adapted in
  `lib/src/card_template_fragment_on_model_saved.dart`, with source-derived
  focused cases in `test/card_template_fragment_on_model_saved_test.dart`.
  Android view/resource lookup, Timber, temporary-model mutation, and Activity
  lifecycle remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1127–1160`
  (`CardTemplateFragment.setupCommonMenu`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) is adapted in
  `lib/src/card_template_fragment_common_menu.dart` as
  `CardTemplateCommonMenuSetupCallbacks` and
  `setupCardTemplateCommonMenu()`, with source-derived cases in
  `test/card_template_fragment_setup_common_menu_test.dart`. The ordered menu
  title and visibility projection preserves lazy dynamic-note, current-template,
  JSON `did`, count, and view reads. Android menu/resource/model access and
  mutations remain host-side. Pinned `CardTemplateEditorTest` exercises visible
  add/delete/preview actions but does not isolate these setup branches.

- `AnkiDroid/src/main/java/com/ichi2/anki/NoteFieldsCheckResult.kt` is Copyright (c) 2024 Ashish Yadav and declares `GPL-3.0-or-later`. Its status-to-success/failure decision is adapted in `lib/src/note_fields_check_result.dart`; host validation, generated response types, note/collection access, localization, and Android remain host-side. No generated protocol code is copied. The pinned source has no direct focused test; source-derived cases are in `test/note_fields_check_result_test.dart`.

- `AnkiDroid/src/main/java/com/ichi2/anki/reviewer/FullScreenMode.kt` declares `GPL-3.0-or-later` and does not name a separate copyright holder. Its exact mode strings, default/null/unknown decoding, fullscreen predicate, legacy boolean migration decision, and ordered string-write/key-removal plan are adapted in `lib/src/reviewer_full_screen_mode.dart`; source-derived cases are in `test/reviewer_full_screen_mode_test.dart`. The host reads SharedPreferences and applies the ordered actions inside its Android edit transaction. SharedPreferences, Android window/insets/UI effects, and unrelated Reviewer behavior remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt` is marked `GPL-3.0-or-later` upstream and names no separate copyright holder. Its `onPageFinished(isAfterRecreation)` branch and request order are adapted in `lib/src/reviewer_page_finished_effects.dart`; source-derived cases are in `test/reviewer_page_finished_effects_test.dart`. Its `typeAnsQuestionFilter` HTML transformation is adapted in `lib/src/type_answer_question.dart`, with focused source-derived cases in `test/type_answer_question_test.dart`. The host retains the lifecycle callback, IO coroutine scheduling, actual current-card refresh and rendering, mutation signal/JavaScript, coroutine cancellation/errors, Flow delivery, WebView, Android input lifecycle, Reviewer dispatch/state, and TypeAnswer lookup/comparison. The upstream TODO about "Don't keep activities" is not extended.

- The same `ReviewerViewModel.kt` `updateCurrentCard()` method is adapted as the ordered host callback executor `executeReviewerCurrentCardUpdate()` in `lib/src/reviewer_current_card_update_effects.dart`, with source-derived cases in `test/reviewer_current_card_update_effects_test.dart`. Scheduler/collection access, current-card deferred state, timer, Auto Advance, Flow publication, rendering, media/player work, availability/count calculation, coroutine/lifecycle behavior, and UI remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt` (`typeAnsFilter`, lines 612–625; pinned AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked `GPL-3.0-or-later` upstream and names no separate copyright holder. Its branch and host callback order are adapted in `lib/src/reviewer_type_answer_filter_effects.dart`, with focused cases in `test/reviewer_type_answer_filter_effects_test.dart`. The host retains card lookup/await, TypeAnswer construction and state, Flow emission, answer comparison, existing Reviewer filters and tag removal, rendering, and coroutine/Android lifecycle.

- `AnkiDroid/src/main/java/com/ichi2/anki/instantnoteeditor/InstantEditorViewModel.kt` is Copyright © 2024 Ashish Yadav <mailtoashish693@gmail.com> and marked `GPL-3.0-or-later` upstream. Its cloze field-text state, word extraction, ordinal extraction, mode and counter changes, cloze wrapping/removal text, and punctuation behavior are adapted in `lib/src/instant_editor_cloze_state.dart`. Note/collection mutation, undoable save, editor selection/fields, Android StateFlow/lifecycle, and UI remain host-side. The pinned `InstantEditorViewModelTest.kt` and `InstantEditorViewModelParameterizedTest.kt` provide source cases; focused Dart tests also cover JVM whitespace behavior, source-regex boundaries, integer bounds and unmatched input.

- `AnkiDroid/src/main/java/com/ichi2/anki/account/LoginViewModel.kt` is Copyright (c) 2025 Ashish Yadav <mailtoashish693@gmail.com> and marked `GPL-3.0-or-later` upstream. Its local input focus validation, button-enabled predicate, error values, and Idle/Success/Error state variants are adapted in `lib/src/login_input_state.dart`. The host retains authentication/network requests, preference persistence, PII-sensitive exception handling, Android string resources, StateFlow/coroutines, lifecycle, and UI. The pinned source has no direct tests for these input/state paths; focused Dart cases are source-derived.

- `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/EditDeckDescriptionDialogViewModel.kt` is marked `GPL-3.0-or-later` upstream. Its portable description/Markdown state, initialization and change comparison, back/close decisions, and save-before-dismissal actions are adapted in `lib/src/edit_deck_description_state.dart`. The host supplies persisted values and applies the returned actions; SavedStateHandle, collection access and updates, coroutine/Flow delivery, Android lifecycle, and dialog UI remain host-side. The pinned `EditDeckDescriptionDialogViewModelTest.kt` is also marked `GPL-3.0-or-later`. The upstream files state no separate copyright holder.

- `AnkiDroid/src/main/java/com/ichi2/anki/preferences/profiles/SwitchProfilesViewModel.kt` is Copyright © 2026 Ashish Yadav <mailtoashish693@gmail.com> and marked `GPL-3.0-or-later` upstream. Its empty profile-list state and add-dialog visibility transitions are adapted in `lib/src/switch_profiles_dialog_state.dart`; profile creation remains TODO, matching the pinned source. ProfileManager/profile IO, logging, StateFlow, lifecycle, and Android UI remain host-side; ProfileName validation is separately adapted below. The pinned `SwitchProfilesViewModelTest.kt` is also Copyright © 2026 Ashish Yadav and marked `GPL-3.0-or-later`.

- `AnkiDroid/src/main/java/com/ichi2/anki/multiprofile/ProfileName.kt` is Copyright © 2026 Ashish Yadav <mailtoashish693@gmail.com>, and `ProfileId.kt` is Copyright © 2025 Ashish Yadav; both are marked `GPL-3.0-or-later` upstream. Their portable value, validation, and generation behavior is adapted in `lib/src/profile_name.dart` and `lib/src/profile_id.dart`. The pinned `ProfileNameTest.kt` and `ProfileIdTest.kt` are Copyright © 2026 Ashish Yadav and marked `GPL-3.0-or-later`; focused Dart cases are in `test/profile_name_test.dart` and `test/profile_id_test.dart`. ProfileManager, persistence, uniqueness checks, profile switching, lifecycle, and UI remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/multiprofile/ProfileSwitchGuard.kt` and its pinned direct test `ProfileSwitchGuardTest.kt` are Copyright (c) 2026 Ashish Yadav and carry full GPLv3-or-later notices. The ordered safety-check behavior, skip-reason handling, unique active blockers, and awaited host switch boundary are adapted in `lib/src/profile_switch_guard.dart`; source-derived focused cases are in `test/profile_switch_guard_test.dart`. The pinned tests directly cover pass, block, skipping, one-of-many skipping, and aggregation; the Dart order, duplicate, empty-check, and exception cases are source-derived. `ProfileManager.ProfileSwitchContext`, persistence, lifecycle, and the actual switch remain host-side. The source header has no SPDX identifier or method-specific authorship claim.

- `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/viewmodel/ExportReadyViewModel.kt` is Copyright © 2026 lukstbit <52494258+lukstbit@users.noreply.github.com> and marked `GPL-3.0-or-later` upstream. Its immutable export-ready parameters and request register/clear state are adapted in `lib/src/export_ready_request_state.dart`. SavedStateHandle/StateFlow/Parcelable, Android lifecycle, Timber logging, dialog/navigation, filesystem, and export execution remain host-side. The pinned source has no tests for these methods; focused Dart cases are source-derived.

- `AnkiDroid/src/main/java/com/ichi2/anki/multimedia/MultimediaViewModel.kt` is Copyright © 2024 Ashish Yadav <mailtoashish693@gmail.com> and marked `GPL-3.0-or-later` upstream. Its nullable URI/path state, saved values for revert, selected media length, and direct updates are adapted in `lib/src/multimedia_view_model_state.dart` using opaque host value types. `MutableSharedFlow` action emission/coroutines, String-to-File conversion, Android media/file/URI operations, lifecycle, and UI remain host-side. The pinned source has no tests for these methods; focused Dart cases are source-derived.

- `AnkiDroid/src/main/java/com/ichi2/anki/pages/viewmodel/ImageOcclusionViewModel.kt` is Copyright © 2025 Ashish Yadav <mailtoashish693@gmail.com> and marked `GPL-3.0-or-later` upstream. Its Add/Edit arguments, Image Occlusion mode map, Add-mode selected deck, and conditional original-deck restore decision are adapted in `lib/src/image_occlusion_view_model_state.dart`. The host retains Parcelable/SavedStateHandle, deck-name lookup, collection current-deck writes, coroutine/StateFlow behavior, rendering/navigation, and UI.

- `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/ImportViewModel.kt` is Copyright © 2026 Georgios Michelakis <michelakisgio@gmail.com> and marked `GPL-3.0-or-later` upstream. Its add/replace action selection and unchanged path request are adapted in `lib/src/import_action_routing.dart`. SharedFlow delivery, coroutine/Job scheduling, importer/backend work, and Android UI remain host-side. The pinned source has no tests for these methods; focused Dart cases are source-derived.

- `AnkiDroid/src/main/java/com/ichi2/anki/shareddeck/SharedDecksDownloadViewModel.kt` is Copyright © 2026 Ashish Yadav <mailtoashish693@gmail.com> and marked `GPL-3.0-or-later` upstream. Its portable download state and progress transitions are adapted in `lib/src/shared_decks_download_state.dart`; process-default locale formatting is delegated to the host. DownloadManager/network/file work, Android lifecycle, StateFlow, localization, and UI remain host-side. The pinned `SharedDecksDownloadViewModelTest.kt` is also Copyright © 2026 Ashish Yadav and marked `GPL-3.0-or-later`; focused Dart cases are source-derived.

- `AnkiDroid/src/main/java/com/ichi2/anki/notetype/ManageNoteTypesState.kt`
  and `ManageNoteTypesViewModel.kt` are Copyright © 2025 lukstbit and marked
  `GPL-3.0-or-later` upstream. Their portable row/state values, filter and
  selection transitions, selected-row projection, and editor destination
  requests are adapted in `lib/src/manage_note_types_state.dart`. The host
  supplies note-type rows and retains collection loading/refresh, use-count
  queries, note-type mutations, exception classification/construction,
  StateFlow/coroutines, and Android UI/lifecycle. Selected deletion choreography
  is adapted in `lib/src/manage_note_types_delete_plan.dart`; the host retains
  `safeRemoveNoteType`, undoable database operations, `OpChanges`, Kotlin
  exception wrappers, mutable state/StateFlow, coroutine scheduling, Timber,
  and Android UI/lifecycle. Focused Dart cases are source-derived from
  `ManageNoteTypesViewModelTest.kt`, Copyright © 2025 lukstbit and marked
  `GPL-3.0-or-later`. The single-note-type delete decision and outcome are
  adapted in `lib/src/manage_note_type_delete_plan.dart`; the host retains the
  undoable operation, safe removal, generated result, reportable exception,
  coroutine/state-flow, logging, and Android/UI lifecycle. No direct pinned
  test covers this method; focused Dart cases are source-derived. Rename
  choreography is adapted in `lib/src/manage_note_type_rename_plan.dart`; the
  host retains `safeRenameNoteType`, undoable execution, generated changes,
  backend-exception classification, reportable-error construction, coroutine
  scheduling, logging, and Android/UI lifecycle. No direct pinned test covers
  rename; focused Dart cases are source-derived. Refresh result publication is
  adapted in `lib/src/manage_note_type_refresh_plan.dart`; the host retains the
  collection query/use-count lookup, safe-query `Exception` capture,
  `ReportableException`, `MutableStateFlow`, coroutine scheduling, Timber, and
  Android lifecycle/UI. Its state/error branch and callback-boundary cases are
  source-derived; no direct pinned refresh test was found. Independent
  transient message/error clearing is adapted in
  `ManageNoteTypesState.clearMessage()` and `clearError()`; the host retains
  MutableStateFlow publication, logging, and lifecycle. Focused cases are
  source-derived; the pinned ViewModel tests do not cover these clear methods.

- `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/InsertFieldDialogViewModel.kt`,
  `AnkiDroid/src/main/java/com/ichi2/anki/model/FieldName.kt`,
  `AnkiDroid/src/main/java/com/ichi2/anki/model/SpecialField.kt`, and
  `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/SingleCardSide.kt` are
  marked `GPL-3.0-or-later` upstream. Their portable field values, ordered
  side-specific availability, tab positions, and selection state are adapted in
  `lib/src/insert_field_dialog_selection.dart`. SavedStateHandle, StateFlow,
  metadata queries, database reads, descriptions/localization, and dialog UI
  remain host-side. The pinned ViewModel tests directly cover field selection
  and special-field ordering; invalid-selection retention and wrapper/selected
  value identity cases are source-derived.

- `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/tags/TagsList.kt`,
  `AnkiDroid/src/main/java/com/ichi2/utils/TagsUtil.kt`, and
  `UniqueArrayList.kt` are marked `GPL-3.0-or-later` upstream; `TagsList.kt`
  attributes copyright to Tarek Mohamed Abdalla. Their portable tag selection
  model and hierarchy comparison helpers are adapted in
  `lib/src/tags_list.dart`. Collection loading, dialog and adapter UI,
  localization, and saving remain host-side. The portable initialization
  projection from `TagsDialogViewModel.kt` is in
  `lib/src/tags_dialog_initialization.dart`; it consumes host-fetched note tags
  and returns the TagsList plus source-ordered progress values. Collection and
  note reads, coroutine/flow publication, lifecycle, dialog UI, and saving stay
  host-side. The pinned `TagsDialogViewModelTest.kt` is Copyright © 2025
  Divyansh Kushwaha and marked `GPL-3.0-or-later`.

- `AnkiDroid/src/main/java/com/ichi2/anki/tags/ManageTagsViewModel.kt` and
  `AnkiDroid/src/test/java/com/ichi2/anki/tags/ManageTagsViewModelTest.kt` are
  marked `GPL-3.0-or-later` upstream and state no separate copyright holder.
  The source-ordered remove, rename, and clear-unused operation orchestration,
  event values, query snapshot, and failure behavior are adapted in
  `lib/src/manage_tags_operation_plan.dart`. The host retains the collection
  mutations, undoable operation, tag-tree loading, coroutine/job scheduling,
  StateFlow, event channel, logging, lifecycle, and UI. The pinned tests cover
  operation effects and affected-note counts; Dart cases for orchestration and
  failure ordering are source-derived.

- `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/EmptyCardsViewModel.kt` is
  Copyright (c) 2025 lukstbit <52494258+lukstbit@users.noreply.github.com> and
  marked `GPL-3.0-or-later` upstream. The portable Empty Cards state and query
  publication behavior are adapted in `lib/src/empty_cards_search_state.dart`.
  The host retains collection access, the generated report type, query
  execution, coroutine/job, StateFlow, lifecycle, and UI.

- `AnkiDroid/src/main/java/com/ichi2/anki/filtered/FilteredDeckOptionsState.kt`
  and `FilteredDeckOptionsViewModel.kt` are marked `GPL-3.0-or-later` upstream;
  both headers attribute copyright to lukstbit (2025). Their portable
  option/filter values, name/limit validation, search/card-order/reschedule/
  allow-empty transitions, clear actions, dirty-state comparison, build
  eligibility, and second-filter toggle projections are adapted in
  `lib/src/filtered_deck_options.dart`; transition wrappers also expose the
  dirty updates for name, limit, and second-filter changes without changing the
  existing state-only projections. Focused cases in
  `test/filtered_deck_options_validation_test.dart` derive from
  `AnkiDroid/src/test/java/com/ichi2/anki/filtered/FilteredDeckOptionsViewModelTest.kt`,
  including changed input, unobserved properties, and restored state. The
  transition model reports whether each action recomputes dirty status while
  leaving StateFlow delivery and SavedStateHandle persistence to the host. The
  same ViewModel's `FilteredDeckForUpdate.asInitialState` and
  `FilteredDeckOptions.asBackendData` projections are adapted with portable
  input/update DTOs in `lib/src/filtered_deck_options.dart`; focused cases in
  `test/filtered_deck_backend_conversion_test.dart` cover zero/nonzero IDs,
  null versus empty default search overrides, term-count and second-filter
  rules, malformed missing-first-term failure, integer parsing/defaults, and
  host order-index inputs. The source files are marked `GPL-3.0-or-later` and
  attribute copyright to lukstbit (2025). The generated backend model, enum
  `forNumber` resolution and protobuf serialization, collection queries and
  mutations, lifecycle, asynchronous flows, query validation/execution, Android
  UI, and filtered-deck building remain host-side; Dart does not recreate the
  generated backend or collection behavior. The same ViewModel’s
  `onSearchInBrowser` request/result projection is adapted by
  `FilteredDeckBrowserSearchRequest`, `FilteredDeckInvalidSearchException`,
  and its success/failure functions in `lib/src/filtered_deck_options.dart`;
  `test/filtered_deck_browser_search_result_test.dart` covers exact request
  search strings, absent second filters, and result field preservation. The
  pinned method is tested by `FilteredDeckOptionsViewModelTest.kt` cases
  “filter search in browser produces expected state” and “invalid search in
  browser produces state with error”. The ViewModel and test headers mark
  `GPL-3.0-or-later` and attribute copyright to lukstbit (2025); the host
  supplies `safeBuildSearchString` outcomes and localized messages, while
  collection access, coroutine/StateFlow delivery, and Android UI remain
  host-side. The same `build()` outcome boundary is adapted by
  `FilteredDeckBuildStart`, `FilteredDeckBuildOutcome`, and singleton `DeckBuilt`
  in `lib/src/filtered_deck_options.dart`; focused cases in
  `test/filtered_deck_build_outcome_test.dart` cover the immediate build flag
  and request snapshot, success marker, and failure against current state. The
  host retains the undoable operation, scheduler call, generated request/result
  types, and state/effect publication. `AnkiDroid/src/main/java/com/ichi2/anki/exception/InvalidSearchException.kt` is Copyright (c) 2026 lukstbit and distributed under GPL-3.0-or-later; the Dart wrapper does not implement backend parsing or localization.
  `FilteredDeckOptionsViewModel.kt` also supplies `onShowExcludedCards()` and
  `filteredSearchNode()` (the latter is annotated `@NeedsTest("Ensure this
  method produces the expected filter")` and has no direct pinned unit test).
  Their portable plan is `FilteredDeckExcludedCardsSearchPlan` and its node
  DTOs in `lib/src/filtered_deck_options.dart`; source-derived cases in
  `test/filtered_deck_excluded_search_plan_test.dart` preserve exact manual
  searches, optional second-filter gating, OR grouping and singleton collapse,
  suspended/buried/deck implicit order, the new/edit filtered-deck node shape,
  and the final AND structure. Success stores the exact browser query while
  retaining the existing throwable; a caught `Exception` is assigned directly
  while retaining the browser query. Collection `groupSearches`, generated
  `SearchNode` construction, `buildSearchString` serialization/validation,
  asynchronous query execution, state delivery, and Android lifecycle remain
  host-side. The source path is
  `AnkiDroid/src/main/java/com/ichi2/anki/filtered/FilteredDeckOptionsViewModel.kt`,
  pinned at `d9bf072f814a0c37d30a694192593b31ff2df875`; the source header marks
  it `GPL-3.0-or-later` and attributes copyright to lukstbit (2025).

- `AnkiDroid/src/main/java/com/ichi2/anki/StudyOptionsViewModel.kt` is
  Copyright © 2026 Ashish Yadav <mailtoashish693@gmail.com> and marked
  `GPL-3.0-or-later` upstream. Its `DeckStudyData`, buried-count derivation,
  and Loading/Empty/Congrats/StudyOptions projections are adapted in
  `lib/src/study_options_view_model.dart`. The `rebuildCram()` and `emptyCram()`
  action order is adapted in `lib/src/study_options_filtered_deck_actions.dart`:
  each keeps its diagnostic, selected-deck scheduler call inside one undoable
  operation, and collection-state refresh afterward. Collection access, flow
  publication, scheduler execution, Android lifecycle, description rendering,
  media resolution, and UI remain host-side.
- `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/customstudy/CustomStudyViewModel.kt`
  is Copyright © 2025 lukstbit and marked `GPL-3.0-or-later` upstream;
  `CustomStudyDialog.kt`, which declares the card-state enum, is Copyright © 2015
  Timothy Rae and marked `GPL-3.0-or-later`. Their portable selected-index to
  scheduler-kind mapping is adapted in `lib/src/custom_study_card_state.dart`.
  SavedStateHandle persistence, Android spinner, labels/localization, and
  scheduler execution remain host-side.
- `AnkiDroid/src/main/java/com/ichi2/anki/scheduling/SetDueDateViewModel.kt`
  is marked `GPL-3.0-or-later` upstream. Its portable due-date validation,
  parameter formatting, scheduler-setting guard, interval-match behavior, card
  count, and review-only current-interval visibility are adapted in
  `lib/src/set_due_date_view_model.dart`. Collection access, scheduler mutation,
  undo handling, and Android UI remain host-side.
- `AnkiDroid/src/main/java/com/ichi2/anki/scheduling/Fsrs.kt` is marked
  `GPL-3.0-or-later` upstream and names no separate copyright holder. Its
  exact FSRS library-version label mapping is adapted in
  `lib/src/fsrs_version.dart`, with focused cases in
  `test/fsrs_version_test.dart`. Backend `BuildConfig`, scheduler calculations,
  and scheduler execution remain host-side.
- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditorState.kt` and
  `CardTemplateEditorViewModel.kt` are Copyright © 2025 Snowiee
  <xenonnn4w@gmail.com> and marked `GPL-3.0-or-later` upstream. Their portable
  Initializing / Loaded / Finished state variants, `FRONT` / `BACK` / `STYLING`
  view order, `CantDeleteLastTemplate` / `CantAddTemplateToDynamic` /
  `SaveSuccess` / `DeletionWouldOrphanNote` message order, Kotlin data-class
  value equality, the Finished singleton, and Loaded-only transitions are
  adapted in `lib/src/card_template_editor_state.dart`. Loaded defaults are
  ordinal 0 with FRONT and null message/error; initialization errors retain the
  exact supplied exception wrapper, whose opaque source and reportable flag are
  preserved. Host error conversion, StateFlow, logging, Android lifecycle,
  template loading/saving, rendering, and UI remain host-side.
  `AnkiDroid/src/main/java/com/ichi2/anki/exception/ReportableException.kt`
  is Copyright © 2025 lukstbit
  <52494258+lukstbit@users.noreply.github.com> and marked `GPL-3.0-or-later`;
  its opaque source value and `isReportable` flag are represented in the Dart
  data wrapper. The pinned source has no tests for these methods; Dart cases
  are source-derived.
- `AnkiDroid/src/main/java/com/ichi2/anki/mediacheck/MediaCheckViewModel.kt`
  is Copyright (c) 2025 Ashish Yadav <mailtoashish693@gmail.com> and marked
  `GPL-3.0-or-later` upstream. Its portable unused-file deletion and
  missing-media tagging plans are adapted in
  `lib/src/media_check_unused_deletion.dart` and
  `lib/src/media_check_missing_tagging.dart`; the check-result publication
  sequence is adapted in `lib/src/media_check_result_publication.dart`. Trash
  deletion/restoration operation selection and source order are adapted in
  `lib/src/media_check_trash_actions.dart`, with no progress message. These
  preserve opaque result publication only after the check succeeds, null-result
  fallbacks, exact host inputs, `CHECKING_MEDIA` / `DELETING_MEDIA` /
  `ADDING_TAGS` progress, and count publication only after successful host
  operations. The tagging plan uses the host bulk-add result count. Media
  scanning, backend operations, coroutine launch, progress execution,
  StateFlow/coroutines, lifecycle, and UI remain host-side. The pinned
  `MediaCheckViewModelTest.kt` is Copyright (c) 2026 Ashish Yadav <mailtoashish693@gmail.com> and marked
  `GPL-3.0-or-later`.
- `AnkiDroid/src/main/java/com/ichi2/anki/deckpicker/DeckFilters.kt` is
  Copyright © 2026 Arthur Milchior <arthur@milchior.fr>. Its Dart adaptation is
  `lib/src/deck_filters.dart`, with locale-sensitive case handling in
  `lib/src/locale_lowercase.dart`.
- `AnkiDroid/src/main/java/com/ichi2/anki/deckpicker/DisplayDeckNode.kt` is
  Copyright © 2025 Gautam Bhetanabhotla <gautamarcturus@gmail.com>. Its Dart
  adaptation is `lib/src/display_deck_node.dart`.
- `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/ChangeNoteTypeViewModel.kt`
  is marked `GPL-3.0-or-later` and attributes source copyright to Hari
  Srinivasan. Its pure regular/cloze conversion-direction mapping and default
  field-map and discarded-field projections are adapted in
  `lib/src/change_note_type_conversion.dart`,
  `lib/src/change_note_type_default_field_map.dart`, and
  `lib/src/change_note_type_discarded_fields.dart`; the template-mapping
  default template mapping is in `lib/src/change_note_type_default_template_map.dart`; user
  update projections are in `lib/src/change_note_type_template_mapping_update.dart`
  and `lib/src/change_note_type_field_mapping_update.dart`. The pure `hasChanges`
  decision is in `lib/src/change_note_type_has_changes.dart`; discarded-template
  projection, settled eligibility predicate, tab-position mapping, and the
  `SelectedIndex` model are in `lib/src/change_note_type_discarded_templates.dart`,
  `lib/src/change_note_type_template_change_eligibility.dart`,
  `lib/src/change_note_type_tab.dart`, and `lib/src/selected_index.dart`. Collection/type
  lookup, state flow, template UI, note conversion, and sync behavior are not
  included.
- `libanki/src/main/java/com/ichi2/anki/libanki/sched/DeckNode.kt` is Copyright
  © 2020 Arthur Milchior <arthur@milchior.fr>. Its Dart input projection and
  `totalCardsDue()` behavior are in `lib/src/deck_node.dart`; the total sums
  immediate child aggregates as used by `DeckPickerViewModel.kt`, preserving
  Kotlin signed 32-bit `Int` overflow behavior. When omitted, the synthetic
  flag is derived from projected depth (`depth < 0`), matching the source's
  `node.level <= 0`; explicit Dart overrides remain available.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt`
  is marked `GPL-3.0-or-later` in its upstream header. Its reviewer action and
  queue lifecycle, including the current-card mutation readiness barrier and
  retaining a non-null post-hook queue state before answer reveal, grading from
  the post-hook state, and the last-published StudyCounts snapshot across
  timebox/loading/completion, is adapted by `lib/src/review_session.dart`; the
  upstream file does not state an individual copyright holder.
- `libanki/src/main/java/com/ichi2/anki/libanki/sched/Scheduler.kt` is Copyright
  © 2022 Ankitects Pty Ltd. The Dart adapter contract in
  `lib/src/review_session.dart` reflects its queue and answer entry points, and
  `lib/src/review_presentation.dart` reflects its `describeNextStates()` entry
  point; the Rust scheduler implementation is not included.
- `libanki/src/main/java/com/ichi2/anki/libanki/sched/Counts.kt` is Copyright
  © 2020 Arthur Milchior <arthur@milchior.fr>. Its three scheduler counts and
  queue enum are projected into `ReviewQueueCounts` and `ReviewQueueKind` in
  `lib/src/review_session.dart`.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/StudyCounts.kt`,
  `StudyCountsView.kt`, and `AnswerButtonsNextTime.kt` are marked
  `GPL-3.0-or-later` in the upstream source. Their count strings, active-queue
  condition, and four backend label assignments are adapted by
  `lib/src/review_presentation.dart`. The source's default count/active-queue
  values and last-published snapshot behavior are modeled in
  `lib/src/review_session.dart`; the Android view widgets are not included.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt`
  is marked `GPL-3.0-or-later` upstream. Its answer-button next-time
  visibility/null-state publication decision is adapted by
  `lib/src/reviewer_answer_buttons_next_time_update.dart`; host settings and
  queue reads, scheduler calculation, coroutine and Flow delivery, call sites,
  and answer-button layout remain outside.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt`
  is marked `GPL-3.0-or-later` upstream. Its source-ordered operation-change
  callback requests are projected by `lib/src/reviewer_op_executed_effect_plan.dart`;
  the host retains `OpChanges` and handler reads, collection/card/media access,
  coroutine and Flow handling, labels, rendering, and lifecycle.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/AnswerTimer.kt`
  and `AnswerTimerState.kt` are marked `GPL-3.0-or-later` upstream. Their
  hidden/running/paused/stopped state machine is adapted in
  `lib/src/answer_timer.dart`; host lifecycle registration and timer rendering
  are not included.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt`
  and `autoadvance/AutoAdvance.kt`, `AutoAdvanceSettings.kt`,
  `AutoAdvanceAction.kt`, `QuestionAction.kt`, and
  `AnswerAction.kt` are marked `GPL-3.0-or-later` upstream. Their settings
  contract, action codes, delay dispatch, and cooperative in-flight cancellation
  signal are adapted
  in `lib/src/auto_advance.dart`; the Android collection settings lookup and
  `toggleAutoAdvance()` state/effect
  ordering is separately projected in
  `lib/src/reviewer_auto_advance_toggle.dart`; settings, localization, media
  state, timer operations, and StateFlow remain host-side. The
  `answerCardInternal()` operation order is projected in
  `lib/src/reviewer_answer_card_effect_plan.dart`; mutation/queue/card Flows,
  scheduler computation, collection access, undoable persistence, leech
  detection, card reload/queue lookup, localization, feedback delivery,
  logging and lifecycle remain host-side. The source's negative-queue-code
  suspension decision is projected in that helper. Leech feedback message
  composition is projected in `lib/src/reviewer_leech_feedback.dart`: the base
  localized text callback runs once, followed by the suspended text callback
  only when suspended, with the source's literal ASCII space. Localization,
  leech detection, StateFlow delivery, scheduling and card suspension remain
  host-side. Whiteboard toggle
  state/preference ordering is
  projected in `lib/src/reviewer_whiteboard_toggle.dart`; StateFlow mutation,
  repository access/write and execution of the selected operation/UI remain host-side.
  Record-voice toggle state/preference ordering is projected in
  `lib/src/reviewer_record_voice_toggle.dart`; StateFlow mutation, repository
  access/write and execution of the selected operation/recorder lifecycle remain host-side.
  `ReviewerViewAction` and `reviewerViewActionRoute()` in
  `lib/src/reviewer_view_action_routing.dart` cover the source-ordered
  `ViewerAction` dispatch projection, including its typed payloads and source
  aliases. The host retains execution, synchronization, Android/collection
  effects, Flows, JavaScript/UI effects, and lifecycle.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/whiteboard/WhiteboardViewModel.kt`
  declares `SPDX-License-Identifier: GPL-3.0-or-later`; its header contains no
  separate copyright line. Completed-add, clear, undo, redo and reset history
  transitions are adapted in `lib/src/whiteboard_drawing_history.dart`. The
  Dart model is Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`. Path
  values remain opaque; Android `Path` geometry, erase gestures, StateFlow,
  ViewModel lifecycle, repository behavior, rendering and UI stay host-side.
  Brush and eraser tool state decisions from that same source, including
  source-ordered persistence requests, are adapted in
  `lib/src/whiteboard_tool_state.dart`; `BrushInfo` and default width values
  are drawn from `WhiteboardRepository.kt`, which also declares
  `SPDX-License-Identifier: GPL-3.0-or-later` and no separate copyright line.
  The host supplies loaded preferences and the current eraser display width and
  performs repository IO; Android SharedPreferences, StateFlow, lifecycle,
  flows, gestures, rendering and UI remain host-side. The Dart tool-state model
  is Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/GestureParser.kt`
  and `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/Gesture.kt` declare
  `GPL-3.0-or-later`. Their gesture enums, decoded-input decisions, viewport
  mapping, tap timing, and cancellation of pending delayed taps are adapted in
  `lib/src/gesture_parser.dart`; Android Uri/WebView/preferences integration is
  not included.
- `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/GestureProcessor.kt`,
  `Gesture.kt`, and `ViewerCommand.kt`, together with
  `AnkiDroid/src/main/java/com/ichi2/anki/reviewer/ReviewerBinding.kt` and
  `Binding.kt`, declare `GPL-3.0-or-later`. Their gesture-to-command mapping,
  command identifiers/order, corner gating, and execution-result behavior are
  adapted in `lib/src/gesture_command_router.dart`; Android preference lookup,
  input events, and command handlers are not included.
  The `ViewerCommand.defaultValue` lists are adapted in
  `lib/src/reviewer_command_defaults.dart`, preserving symbolic key names,
  Unicode values, sides, modifiers, order, and empty entries. The host supplies
  numeric Android key-code mappings. `ReviewerBindingPreferenceResolver` in
  `lib/src/reviewer_binding_preference_resolver.dart` uses defaults only when
  the host supplies a null preference; every configured string replaces them
  through the codec, including empty and malformed values. Preference lookup
  remains with the host.
- `AnkiDroid/src/main/java/com/ichi2/anki/reviewer/AnswerButtons.kt` and
  `AutomaticAnswer.kt` declare `GPL-3.0-or-later`. Their answer-rating to
  `ViewerCommand` mapping, automatic-action config values, unknown-value
  fallback, and optional command result are adapted in
  `lib/src/reviewer_answer_action.dart`. The upstream REUSE annotation attributes
  Kotlin source copyright to Contributors to the AnkiDroid project. Deck-config
  access, command execution, logging, and localized reminder UI remain with the
  host.
- `AnkiDroid/src/main/java/com/ichi2/anki/reviewer/MappableBinding.kt`,
  `ReviewerBinding.kt`, `Binding.kt`, `Axis.kt`, and `CardSide.kt` declare
  `GPL-3.0-or-later`. Their serialized reviewer-binding codec and gesture
  preference adapter are adapted in `lib/src/reviewer_binding_codec.dart` and
  `lib/src/gesture_command_router.dart`. Serialized key-code and Unicode
  bindings, modifiers, validity, card-side behavior, and source equality/hash
  quirks are represented as typed values; axis IDs, Java float parsing, and
  source-style Float serialization are retained. Android preference lookup,
  `KeyEvent` extraction, platform `getUnicodeChar()` calculation,
  MotionEvent extraction and device handling, display strings, Android `BindingProcessor`
  wiring, and command execution are not included. The
  headless key/gesture registration and lookup behavior from
  `AnkiDroid/src/main/java/com/ichi2/anki/reviewer/BindingMap.kt` is adapted in
  `lib/src/reviewer_binding_map.dart`; axis registrations are retained there.
  Their threshold and debounce behavior over host-provided Float32 values is
  adapted in `lib/src/reviewer_axis_dispatch.dart`. Projected key candidate
  construction and sequential dispatch are adapted in
  `lib/src/reviewer_key_dispatch.dart`; the host must supply the Unicode result
  computed with the Shift/NumLock meta-state mask.
- `compat/src/main/java/com/ichi2/anki/compat/BaseCompat.kt` is Copyright
  © 2017 Profpatsch <mail@profpatsch.de>. Its fallback gesture-axis IDs are
  referenced by the codec's syntax check; the compatibility layer itself is
  not ported.
- `libanki/src/main/java/com/ichi2/anki/libanki/DeckConfig.kt` is Copyright
  © 2020 David Allison <davidallisongithub@gmail.com> and Arthur Milchior
  <Arthur@Milchior.fr>. Its Auto Advance fields and defaults remain behind the
  `AutoAdvanceSettingsAdapter`; the Dart port does not copy its storage access
  or property wrappers.
- `libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt` contains
  `Collection.TimeboxReached`, Copyright © 2026 Mike Hardy
  <github@mikehardy.net>. Its `secs` and `reps` payload is adapted by
  `ReviewTimeboxReached` in
  `lib/src/review_session.dart`. The source timebox counter and its automatic
  restart are adapted in `lib/src/review_timebox.dart`; clock, scheduler limit,
  and answer-count values remain adapter inputs.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerFragment.kt`
  declares `GPL-3.0-or-later`. Its `secs / 60f` rounded-minute projection is
  adapted in `lib/src/review_timebox.dart`; localized text and the Android
  dialog are not included.
- `AnkiDroid/src/main/java/com/ichi2/anki/previewer/PreviewerViewModel.kt` and
  `CardViewerViewModel.kt` declare `GPL-3.0-or-later`. The portable
  `CardViewerViewModel.setSoundPlayerEnabled()` and `playSoundFromUrl()` callback
  order is adapted in `lib/src/card_viewer_sound_actions.dart`, with
  source-derived cases in `test/card_viewer_sound_actions_test.dart`. The host
  retains task scheduling, AV URL parsing and collection callbacks, player
  implementation, and asynchronous error handling. `servicelayer/NoteService.kt`
  is Copyright © 2013 Bibek Shrestha, Zaur Molotnikov, Nicolas Raoul, and Flavio
  Lerda and declares `GPL-3.0-or-later`. Previewer navigation
  formulas and side/card transitions are adapted in
  `lib/src/previewer_navigation.dart`. `Card.flag` from
  `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Card.kt` is adapted as
  `previewerCardFlag()` in `lib/src/previewer_card_flag.dart`; it calls the host
  `userFlag` callback once and resolves the result through
  `PreviewerFlag.fromCode()`. Callback exceptions propagate unchanged, and
  unknown codes retain the lookup's `StateError`. `Card.kt` and `Flag.kt`
  declare `GPL-3.0-or-later` without separate copyright lines; the Dart adapter
  and tests are Copyright © 2026 John Tsui under that license. Root `COPYING`
  remains byte-identical. Its flag codes and set/toggle choice with ordered
  write-then-publish-on-success effects are adapted in
  `lib/src/previewer_flag_effects.dart`; `PreviewerFlag.fromCode(int)` follows
  `Flag.fromCode(code)` in AnkiDroid 2.25.3 `AnkiDroid/src/main/java/com/ichi2/anki/Flag.kt`,
  pinned to `d9bf072f814a0c37d30a694192593b31ff2df875`, returning the first match
  for source codes 0–7 and throwing Dart `StateError` for unknown codes to map
  Kotlin `first`/`NoSuchElementException`. The upstream source carries
  `GPL-3.0-or-later` with no separate copyright line; the Dart adaptation and
  focused test are Copyright © 2026 John Tsui under that license. Root
  `COPYING` remains byte-identical. Collection/undo execution, current-card
  lookup and StateFlow publication remain outside. `Collection.setUserFlagForCards(cids, flag)`
  from `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Collection.kt` is
  adapted as `collectionSetUserFlagForCards()` in
  `lib/src/collection_set_user_flag_for_cards.dart`: it forwards the same ID
  iterable and `PreviewerFlag.code` to the host overload once and returns its
  exact result, with callback failures unchanged. It does not traverse or copy
  IDs; collection mutation, undo and backend behavior remain host-side. No
  direct pinned test of this overload was found. `Collection.kt` declares
  `GPL-3.0-or-later` with no separate copyright line; the Dart adapter and
  focused tests are Copyright © 2026 John Tsui under that license. Root
  `COPYING` remains byte-identical.
  Reviewer `setFlag` / `toggleFlag` callback orchestration from
  `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt:247–263`
  is adapted in `lib/src/reviewer_flag_operation.dart`, composing the existing
  target/effect plans. Source-derived cases are in
  `test/reviewer_flag_operation_test.dart`. Toggle reads the current flag once;
  both operations resolve one card ID, perform one singleton update, and publish
  the exact effective flag only after update success. Callback failures
  propagate unchanged. Actual card lookup, undoable collection mutation,
  StateFlow delivery and execution of the selected flag operation stay with
  the host; action-to-operation selection is projected by
  `reviewerViewActionRoute()`. The pinned source
  and Dart adaptation/tests are GPL-3.0-or-later; the Dart files are Copyright
  © 2026 John Tsui. Root `COPYING` remains byte-identical.
  The `toggleMark()` operation order is adapted as host effects in
  `lib/src/previewer_mark_effects.dart`; current note resolution, tag mutation,
  undoable persistence, marked-state lookup, error handling, and StateFlow
  delivery remain outside. `CardViewerViewModel.showQuestion()` order is adapted
  in `lib/src/card_viewer_show_question_effects.dart`, with source-derived tests
  in `test/card_viewer_show_question_effects_test.dart`; collection/card access,
  media operations, type-answer filtering, JSON encoding, body-class lookup,
  eval delivery, coroutines, media/lifecycle, and UI remain with the host.
  `CardViewerViewModel.handlePostRequest()` routing is adapted in
  `lib/src/card_viewer_post_routing.dart`, with source-derived cases in
  `test/card_viewer_post_routing_test.dart`; the exact `i18nResources` response
  is returned unchanged. URI parsing/rendering, byte transport, resource lookup,
  Android/coroutine/API exceptions, and HTTP handling remain with the host.
  `AnkiDroid/src/main/java/com/ichi2/anki/servicelayer/NoteService.kt`
  is Copyright © 2013 Bibek Shrestha <bibekshrestha@gmail.com>, Zaur
  Molotnikov <qutorial@gmail.com>, Nicolas Raoul <nicolas.raoul@gmail.com>, and
  Flavio Lerda <flerda@gmail.com>. Its pure mark-tag action and
  tag-before-undoable-update plan is in
  `lib/src/note_mark_toggle.dart`; tag mutation, collection-aware lookup,
  `updateNote`, and `undoableOp` remain host-side.
- `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/CardAppearance.kt` and
  `AnkiDroid/src/main/java/com/ichi2/anki/reviewer/ReviewerCustomFonts.kt`
  are part of the GPL-3.0-or-later AnkiDroid source. Their CSS zoom appending,
  exact OpenSans CSS prefix composition, bold-weight string replacement, and
  class suffix/card-class projections are adapted in
  `lib/src/card_appearance_css.dart`, reusing the internal Java Float formatter
  in `lib/src/java_float_format.dart`. The host supplies font scale, zoom
  preferences, current-theme projection, and centering state. Font resource
  installation/selection, theme selection/preferences/CSS, vertical-centering
  styles, AndroidCardRenderContext audio and MathJax rendering, WebView
  textZoom, and full rendering remain outside. The pinned test tree has no direct
  assertions for `ReviewerCustomFonts.updateCssStyle()`,
  `CardAppearance.fixBoldStyle()`, `getCssClasses()`, or `getCardClass()`; those
  Dart cases are source-derived. The upstream `ReviewerCustomFonts.kt` header
  attributes Copyright © 2013 Flavio Lerda <flerda@gmail.com>.
- `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/CardTemplate.kt`
  declares `GPL-3.0-or-later`. Its first-marker section segmentation and ordered
  HTML-string composition, including the `RenderedCard` value, are adapted in
  `lib/src/card_template.dart`. A missing style marker retains the uncaught
  negative-`take` argument failure as Dart `ArgumentError`; invalid later
  boundaries map to `StateError` with the pinned source message. The pinned
  `CardTemplateTest.kt` directly covers canonical replacement and a 1,000-
  character insertion; malformed-marker cases are source-derived. The host
  supplies the template string; Android asset loading, full card rendering and
  media-reference expansion, and WebView integration remain outside this
  slice. Resolved sound markup is separately listed below.
- `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/AndroidCardRenderContext.kt`
  declares `GPL-3.0-or-later`. Its private `enrichWithQADiv()` string wrapper is
  adapted as `wrapCardContentInQaDiv()` in `lib/src/card_template.dart`; content
  is inserted verbatim between the exact source tags. The pinned tests do not
  directly cover this private helper, so Dart assertions are source-derived.
  Android-side filtering, full media-reference expansion, bold rewriting,
  rendering, and caller orchestration remain outside this slice. Resolved
  sound markup is separately listed below.
- `AnkiDroid/src/main/java/com/ichi2/anki/multimedia/SoundUtils.kt` is
  Copyright © 2009 Edu Zamora <edu.zasu@gmail.com> and © 2014 Timothy rae
  <perceptualchaos2@gmail.com>, and is marked GPL-3.0-or-later. Its source
  audio-button and video-element string projections for already-resolved media
  references are adapted in `lib/src/card_media_markup.dart`. The host supplies
  the play side/index, video URI, and HTML-escaped filename. Its extension-based
  audio/video classification is adapted in `lib/src/card_media_tag_type.dart`
  from host-supplied extension sets and lazy file/thumbnail callbacks. The host
  retains reference parsing/replacement, filesystem/codec lookup, path
  resolution, playback, and WebView integration. A positive video-thumbnail
  result selects video, a negative result for an existing mixed-format file
  selects audio, and a missing/unknown result selects video. `libanki/Sound.kt` contains
  separately AGPL-incorporated parser code and is not adapted by these modules.
- `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/TypeAnswerModifiers.kt`
  declares `GPL-3.0-or-later`. Its source-prefix parsing and four-field value
  semantics are adapted in `lib/src/type_answer_modifiers.dart`; field lookup,
  cloze-content invocation, answer comparison, template rendering, and Android
  input integration are not included.
- `AnkiDroid/src/main/java/com/ichi2/anki/previewer/TypeAnswer.kt` declares
  `GPL-3.0-or-later`. Its `removeTags` regex behavior is adapted as the pure
  question-side `removeTypeAnswerTags` function in `lib/src/type_answer_tags.dart`.
  Previewer integration, field lookup, answer comparison,
  rendering, and Android input remain outside this port.
- `AnkiDroid/src/main/java/com/ichi2/anki/previewer/TemplatePreviewerViewModel.kt`
  declares `GPL-3.0-or-later`. Its question-side `typeAnsFilter` marker
  replacement is adapted as `filterTemplatePreviewerTypeAnswerQuestion` in
  `lib/src/type_answer_question.dart`; Previewer state, warning localization,
  and rendering remain host-side.
- `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/TypeAnswer.kt` declares
  `GPL-3.0-or-later`. Its question-prompt transformation in `filterQuestion`
  is adapted as `filterTypeAnswerQuestion` in
  `lib/src/type_answer_question.dart`. The host supplies the extracted prompt
  state. Its `filterAnswer` placeholder replacement is adapted as
  `filterTypeAnswerAnswer` in `lib/src/type_answer_answer.dart`; the host
  supplies already-computed comparison HTML. Its pure `contentForCloze`
  extraction is adapted as `typeAnswerContentForCloze` in
  `lib/src/type_answer_cloze.dart`; its `updateInfo` marker-to-index projection
  is also adapted there as `typeAnswerDeclarationForQuestion` and
  `typeAnswerClozeIndexForQuestion`. The host supplies the rendered question,
  card ordinal, and field text. The Rust comparator,
  card/template and answer lookup, Android state delivery, cloze-content
  invocation, Android input lifecycle and JavaScript integration, and card
  rendering remain outside this port. The `updateInfo` field/result decision is
  adapted as `resolveTypeAnswerFieldResult` in
  `lib/src/type_answer_field_result.dart`; the host supplies ordered field
  metadata, note values, cloze index, and already-localized warnings. The
  projection preserves first exact-name match, copied font/size/language hint,
  no-match metadata retention, and the source's distinct warning behavior for
  null, empty, and nonempty results. Field lookup, warning localization, and
  state delivery remain host-side. The full pure `updateInfo` branch/effect
  order is projected as `planTypeAnswerInfoUpdate` in
  `lib/src/type_answer_info_update.dart`; the host applies the assignments in
  order and handles Android/collection/resource access and source-equivalent
  failure delivery. The pinned test tree has no direct `updateInfo` test.
  The pure `validForEditText` and `autoFocusEditText` checks are adapted as
  `typeAnswerValidForEditText` and `typeAnswerAutoFocusEditText` in
  `lib/src/type_answer_eligibility.dart`. They preserve the non-null check
  (including an empty string) and exact `useInputTag`/`autoFocus` gates; the
  host handles field visibility and Android focus/input lifecycle. No direct
  pinned tests cover these predicates.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/BrowserColumnCollection.kt`
  and `CardBrowserColumn.kt` declare `GPL-3.0-or-later`. Column-key parsing,
  load-time fallback/de-duplication, nullable updates and replacement are
  adapted in `lib/src/browser_column_collection.dart`; successful updates can
  retain duplicates until a later load removes them, as in the source. The host
  supplies the current Cards/Notes mode, and the same file maps all column types
  from `CardBrowserColumn.kt`, including `template` as TEXT for Cards and
  NUMERIC for Notes and `cardDue` as UNSPECIFIED. Mode/config lookup, mode-specific
  defaults from `BrowserConfig.kt` (whose constants incorporate upstream AGPL
  code and are not copied), SharedPreferences, labels/tooltips, backend column
  values and browser UI remain outside.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/BrowserColumnSelectionAdapter.kt`
  and `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/MutableList.kt` declare
  `GPL-3.0-or-later`; their row movement-capability and adjacent-swap plan are
  adapted in `lib/src/browser_column_selection_move.dart`. It preserves the
  literal target-position-zero guard and accepted same-position no-op; the host
  applies swaps and handles RecyclerView notifications, drag lifecycle and the
  column-selection UI.
- `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/MutableList.kt` also declares
  `GPL-3.0-or-later` with no separate copyright line. Its in-place
  `MutableList<T>.swapPositions(fromPosition, toPosition)` operation is adapted
  as the `List.swapPositions()` extension in `lib/src/mutable_list.dart`, which
  preserves the ordered adjacent swaps and natural index failures. The Dart
  adaptation and focused tests are Copyright © 2026 John Tsui under
  `GPL-3.0-or-later`; root `COPYING` remains byte-identical.
- The same pinned `MutableList.kt` source's `MutableList<T>.replaceWith(items)`
  operation is adapted as `List.replaceWith()` in `lib/src/mutable_list.dart`.
  It preserves clear-before-addition, including empty self-alias behavior and
  partial destination state when iteration throws. The Kotlin source declares
  `GPL-3.0-or-later` with no separate copyright line; the Dart adaptation and
  focused tests are Copyright © 2026 John Tsui under `GPL-3.0-or-later`. Root
  `COPYING` remains byte-identical.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/BrowserColumnSelectionAdapter.kt`
  and `BrowserColumnSelectionFragment.kt` declare `GPL-3.0-or-later`. The pure
  click-toggle target/side projection is adapted in
  `lib/src/browser_column_selection_toggle.dart`: it locates the first
  AVAILABLE heading in the host-projected row kinds, preserves the source's
  `< heading` side test, and applies the original-index remove-then-insert move
  without validation. If the heading is missing, insertion uses `-1` and can
  fail after removal, as in the source. Android click wiring, RecyclerView
  notifications, and dialog lifecycle remain host-side.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/BrowserColumnSelectionFragment.kt`
  and `CardBrowserViewModel.kt` declare `GPL-3.0-or-later`. Their pure save
  decision is adapted in `lib/src/browser_column_selection_save.dart`: it
  preserves the ordered-list comparison, the pre-update dismissal when there
  are no changes, the unconditional update call, and the later success-dismiss
  or failure-message result. Thus the source's no-change fall-through can
  produce an initial dismissal followed by the no-columns message. Preference
  and backend updates, Android dialog lifecycle, and localized snackbar
  delivery remain host-side. No direct pinned save-handler test was found;
  Dart coverage is source-derived.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/BrowserColumnSelectionFragment.kt`
  and `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/DiscardChangesDialog.kt`
  declare `GPL-3.0-or-later`. The pure Back/discard projection is adapted in
  `lib/src/browser_column_selection_discard.dart`: the host supplies the current
  discard-callback enabled state, and the plan distinguishes default Back
  handling from opening the discard dialog. A positive confirmation emits
  disable-guard then redispatch-back effects in source order; cancellation
  emits none. The Android dispatcher, dialog callback/lifecycle and delivery
  remain host-side. No direct pinned Back-flow test was found; Dart coverage is
  source-derived.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/BrowserColumnSelectionAdapter.kt`
  declares `GPL-3.0-or-later`. Its pure displayed/available/selected row
  projection is adapted in `lib/src/browser_column_selection_projection.dart`:
  the first Available heading determines the strict index split, heading rows
  are excluded, and a missing heading preserves the source `-1` behavior.
  Labels/samples, RecyclerView state and notifications, saving, and state
  restoration remain host-side. The pinned screenshot and touch-helper tests do
  not directly assert these getters; Dart coverage is source-derived.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/CardOrNoteId.kt`,
  `AnkiDroid/src/main/java/com/ichi2/anki/browser/BrowserRowCollection.kt`, and
  `AnkiDroid/src/main/java/com/ichi2/anki/model/CardsOrNotes.kt` declare
  `GPL-3.0-or-later`. Their Cards/Notes-associated row ID and collection
  projections are adapted in `lib/src/browser_row_collection.dart`. The host
  supplies collection callbacks for card-to-note and note-to-card lookups. The
  port preserves the source's note-ID snapshot before asynchronous note-to-card
  expansion even if the aliased row list changes while lookups are pending.
  Empty Notes-row queries return an empty list without invoking or requiring the
  lookup callback, as the pinned source's list transforms do not invoke their
  lambdas for an empty row list; nonempty row lookups remain host-side. Android
  collection access, backend row data, and sorting are not included.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/CardBrowserViewModel.kt` and
  `common/src/main/java/com/ichi2/anki/common/utils/ext/List.kt` declare
  `GPL-3.0-or-later`. `browserRowPositionOfId()` in
  `lib/src/browser_row_collection.dart` adapts the first-match index-or-null
  lookup; Android scrolling, notifications, and layout offsets remain host-side.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/CardBrowserFragment.kt`
  declares `GPL-3.0-or-later`. `browserPaneRowNotificationPositions()` in
  `lib/src/browser_row_collection.dart` adapts its ordered, distinct pane-row
  lookup to current adapter positions; pane-state mutation and Android adapter
  notifications remain host-side.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/CardBrowserFragmentViewModel.kt`
  declares `GPL-3.0-or-later` and has no separate copyright holder in its source
  header. Its `openDeckSelectionDialog()` request, annotated
  `@NeedsTest("default usage")`, is represented by the payload-free
  `BrowserOpenDeckSelectionDialogRequest` in
  `lib/src/browser_open_deck_selection_dialog_request.dart`. No direct unit test
  for this request was found upstream; the Dart declaration is source-derived.
  The host retains SharedFlow delivery, coroutine/Job scheduling, dialog
  construction, Fragment lifecycle, and UI; no Android flow runtime is ported.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/CardBrowserViewModel.kt`
  declares `GPL-3.0-or-later`; its pinned file header contains no file-level
  copyright text, so no method-specific authorship is asserted. Its
  `transformBrowserRow(id)` at lines 883–890 of AnkiDroid 2.25.3
  (`d9bf072f814a0c37d30a694192593b31ff2df875`) is adapted by
  `transformBrowserRow()` in `lib/src/browser_row_transform.dart`, preserving
  the row-lookup-before-selection order, exact opaque ID and host row object,
  Boolean result, and unchanged callback failures. The sound-tags regression
  test directly checks rendered row content but not selected state or callback
  order; the focused Dart cases are source-derived. Generated rows, backend
  access, selected-row membership, and Android rendering remain host-side.
  Its `RowSelection` value and selected-row toggle
  state projection are adapted in `lib/src/browser_row_selection.dart`, which
  retains source insertion order, mode-change causes, last-selected ID, and
  refresh behavior. Upstream `CardBrowserViewModelTest.kt` directly exercises
  multi-select tap outcomes; the pure value-projection cases are source-derived.
  Its `onTap` branch and `setNoteEditorRow` effect order are projected by
  `lib/src/browser_row_activation.dart`: normal taps route to a pane or
  activity, while only deselecting an already selected row in fragmented mode
  adds a pane reload after the selection toggle. Upstream
  `CardBrowserViewModelTest.kt:1395–1472` directly covers the major tap
  branches. The host applies Android flows, selection widgets, pane/mode state,
  collection-backed destination lookup, and note-editor commands.
  Its initial `getInitialDeck()` selection is projected in
  `lib/src/browser_initial_deck.dart`, preserving launch-intent consumption,
  intent/persisted/all-decks precedence, and host-selected fallback. Android
  source behavior is integrated by `CollectionCardBrowserController` and
  `StartupShell`: they pass the exact Deck Picker ID as a one-time intent,
  resolve it against the open collection, persist `lastDeckId` as decimal text
  separately from the collection current deck, and apply the selected-deck
  request update before searching. `CardBrowserScreen` exposes the localized
  deck/All Decks choice. The Browser controller does not mutate collection
  current-deck state. Pinned source commit is
  `d9bf072f814a0c37d30a694192593b31ff2df875`; source SHA-256 values are
  `CardBrowserViewModel.kt`
  `88c5d4506189866ff8d67b55b4693b50d7514e0cd54f11cac10b25985b74b6f4`,
  `LastDeckIdRepository.kt`
  `b7e1da4f87258bf789bf5003c377908ec9df46712f72c4a21379cf5b264897d3`, and
  `CardBrowserViewModelTest.kt`
  `0f8643b9e36868ab46316d77ad3e554d8b44211344f1b7526e2dbf7c25f6aa5c`. The
  direct ViewModel tests cover intent and remembered ID behavior and user-choice
  persistence; Dart tests cover the host integration, exact IDs above 2^53,
  invalid fallback, request preservation and unchanged collection current deck.
  Search-history restoration follows `CardBrowserSearchViewModel`'s separate
  path: it restores the full deck-filter list without invoking `setSelectedDeck`
  or changing remembered `lastDeckId`. The controller projects the first
  restored deck into the visible selection (All Decks for an empty list) and
  searches the full list without intersecting it with that first deck. It also
  synchronizes the active request when history is opened for editing without
  submission, matching `CardBrowserFragment.kt:240–252` and
  `CardBrowserSearchViewModel.kt:249–258,396–420`.
  Its `toggleMark()` all-or-none target decision is projected by
  `planBrowserBulkMarkToggle()` in `lib/src/browser_bulk_mark.dart`: no selected
  card IDs means no operation; otherwise any unmarked note selects adding the
  `marked` tag, while all marked notes select removal. The source's empty-note
  `all()` behavior is retained. `CardBrowserViewModelTest.kt:792–804` directly
  covers adding the mark to unmarked notes with selection retained; other
  branch/edge cases are source-derived. Note/tag lookup, undoable collection
  mutation, and post-success card-state flow publication remain host-side.
  Its `toggleBury()` decision and `BuryResult` values are projected by
  `planBrowserBulkBuryToggle()` and `BrowserBulkBuryPlan` in
  `lib/src/browser_bulk_bury.dart`. The source tests cover the main single/mixed
  branches, no-selection behavior, and manual-buried queue change; sibling
  burial, empty resolved IDs and projection-value checks are source-derived.
  The host checks selection before resolving card IDs, maps queue states,
  performs the undoable scheduler operation, and exposes the result only after
  success.
  Its `toggleSuspendCards()` all-or-none decision is projected by
  `planBrowserBulkSuspendToggle()` and `BrowserBulkSuspendOperation` in
  `lib/src/browser_bulk_suspend.dart`: all selected card queues must be
  `Suspended` to select unsuspending; a mixed or unsuspended set selects
  suspending. The source's empty `all()` behavior is retained. Direct
  `CardBrowserViewModelTest.kt:662–749` cases directly exercise no-selection,
  all-suspended, mixed, and none-suspended behavior in Cards mode and
  no-selection/all-suspended/mixed behavior in Notes mode; the later
  none-suspended Notes helper is not annotated as a test. Queue-projection
  order and empty resolved IDs are source-derived. The host
  checks row selection before resolving card IDs, performs queue lookup and the
  selected scheduler call inside its undoable operation, and owns execution.
  Its `prepareToRepositionCards()` partition and `canRepositionCard()` rule are
  represented by `planBrowserRepositionCards()` and `BrowserRepositionPlan` in
  `lib/src/browser_reposition_plan.dart`. Host-resolved type-New or queue-New
  cards remain eligible; both eligible and skipped IDs preserve selected-row
  order, and skipped count is exact after a full scan. The pinned tests directly
  cover mixed New/Review count, all-New, suspended-New eligibility, and the
  all-ineligible error (`CardBrowserViewModelTest.kt:1063–1147`); order and
  queue-only eligibility cases are source-derived. The host resolves selected
  card IDs and queue/type state, scans the collection, computes queue bounds,
  applies scheduler defaults, and performs or reports repositioning.
  `projectBrowserRepositionPresentation()` and its typed resource/directive
  values in `lib/src/browser_reposition_presentation.dart` map the fragment's
  error, missing-bound, and valid-bound result branches. The upstream ViewModel
  tests cover source request results and bounds, but no pinned test directly
  asserts the fragment's presentation branches; the Dart mapping tests are
  source-derived. Resource resolution, task launching, actual UI construction
  and delivery, and repositioning remain host-side.
  `RepositionData` min/max normalization is represented by
  `BrowserRepositionQueueBounds` and `projectBrowserRepositionQueueBounds()` in
  `lib/src/browser_reposition_queue_bounds.dart`: two present values are
  ordered into top/bottom, while either missing value clears both; equal and
  negative values are retained. ViewModel integration tests cover normal bounds
  for regular and suspended-new cards, but not the constructor directly;
  reversed/equal/negative/null cases are source-derived. SQL lookup and the
  source `max(0,minDue)` behavior remain host-side.
  The host-read due extrema mapping at `CardBrowserViewModel.kt:1125–1138` is
  projected by `projectBrowserRepositionDueExtrema()` in
  `lib/src/browser_reposition_due_extrema.dart`: only minDue is clamped to zero,
  maxDue is preserved, and the result reuses the queue-bounds projection. SQL
  and cursor work, scheduler defaults and execution remain host-side. The pinned
  ViewModel test covers ordinary positive values; negative min/max cases are
  source-derived.
  `requestChangeNoteType()` at `CardBrowserViewModel.kt:383–394` is represented
  by `planBrowserChangeNoteType()` and `BrowserChangeNoteTypePlan` in
  `lib/src/browser_change_note_type_plan.dart`. It checks host-supplied note IDs
  against the first selected note type's membership set, then deduplicates
  compatible IDs in selected order. Upstream tests directly cover no selection,
  mixed types, and same-type single/multiple notes; duplicate order and explicit
  membership cases are source-derived. Note-type resolution, collection queries,
  flow publication, snackbar/dialog delivery and the change itself remain
  host-side.
  `CardBrowserFragment.onChangeNoteType()` at `CardBrowserFragment.kt:1225–1230`
  is represented by `projectBrowserChangeNoteTypePresentation()` in
  `lib/src/browser_change_note_type_presentation.dart`: NoSelection has no
  user-visible action, MixedSelection carries the source snackbar resource, and
  ChangeNoteType carries the response IDs unchanged to a dialog directive. No
  pinned test directly invokes the Fragment presenter; the ViewModel tests cover
  response values, while these mappings are source-derived. Logging, flow
  collection, resource/UI work and subsequent note-type change remain host-side.
  `toHumanReadableContent()` at `CardBrowserViewModel.kt:1794–1798` is adapted
  by `projectBrowserRepositionSummary()` in
  `lib/src/browser_reposition_summary.dart`: host-supplied localized top and
  bottom lines are joined with one newline, or null is returned if either bound
  is missing. The pinned ViewModel test directly asserts normal summary text;
  missing-bound tests are source-derived. Resource resolution and localization
  remain host-side; this helper has no production caller in the pinned source.
  Its `updateSelectedCardsFlag()` write/event/return sequence is represented by
  `planBrowserSelectedCardsFlagUpdate()` and `BrowserSelectedCardsFlagPlan` in
  `lib/src/browser_selected_flag_plan.dart`. The host supplies selected card
  IDs and the source flag value; the plan preserves that list and flag, orders
  the write before card-state-changed publication, and retains the source's
  no-guard behavior for an empty list. No pinned test directly covers this
  method, so these Dart cases are source-derived. The host resolves IDs,
  performs the undoable write, delivers the event only after success, and
  returns the IDs after the sequence completes.
  `selectAll()`, `selectNone()` and `toggleSelectAllOrNone()` are projected by
  `BrowserBulkSelectionTransition` and the `planBrowserSelect*` functions in
  `lib/src/browser_row_selection.dart`. Select-all appends new distinct rows in
  linked-set order and emits the source multi-select `Other` cause before row
  refresh; select-none copies previous IDs, clears the rows, and refreshes while
  retaining multi-select mode. The toggle follows the current cached
  SELECT_ALL/SELECT_NONE state supplied by the host. The pure
  `projectBrowserSelectAllOrNoneState()` also applies the source visible-row
  rule, direct `>= rowCount` comparison, and initial SELECT_NONE value. The
  pinned `CardBrowserViewModelTest.kt:1316–1329,1361–1375` covers initial,
  partial, full and mode-integrated outcomes; hidden-selection, duplicate-ID,
  zero/negative-count projection cases and immutable projection/no-op/effect-
  order assertions are source-derived. The source mutates its synchronized set
  in place; the pure Dart results are ordered immutable snapshots. Row loading,
  StateFlow scheduling/coroutine delivery, and selection widgets remain
  host-side.
  `selectedNoteCount()` at `CardBrowserViewModel.kt:931` applies
  `distinct().size` to note IDs from `BrowserRowCollection.queryNoteIds()`,
  represented by `browserSelectedNoteCount()` in
  `lib/src/browser_row_selection.dart`. The host supplies IDs after the
  Cards/Notes collection lookup. No pinned test directly exercises the count;
  the Dart empty/duplicate/unique-ID cases are source-derived. The localized
  delete-menu plural and UI remain host-side.
  `hasSelectedAllDecks()` at `CardBrowserViewModel.kt:933–935` is represented by
  `browserHasSelectedAllDecks()` in `lib/src/browser_search_request.dart`; it
  returns true only when the deck-filter list is empty and ignores other filter
  fields and available rows. Direct ViewModel tests at
  `CardBrowserViewModelTest.kt:274–290,1531–1574` cover its selected-deck and
  search-result use; the Dart unrelated-filter case is source-derived. Current
  search-flow values, result-message delivery, localization, and UI stay
  host-side.
  `querySelectionExportData()` is projected by `planBrowserSelectionExport()`
  and `BrowserSelectionExportPlan` in `lib/src/browser_selection_export.dart`.
  It returns no plan for an empty selected set; otherwise it chooses Cards or
  Notes export type from the supplied mode and copies raw row IDs in linked-set
  iteration order. Direct `CardBrowserViewModelTest.kt:761–790` covers the
  empty, one-card, and one-note cases; ordering and list-copy checks are
  source-derived. The host handles the export dialog, cache/file preparation,
  and actual export; this port does not implement export formats or execution.
  `setFlagFilter()` at `CardBrowserViewModel.kt:1236–1245` builds a legacy
  `flag:<code>` query from the current search terms; the pure transformation is
  represented by `browserSearchTermsWithFlag()` in
  `lib/src/browser_flag_filter_query.dart`. `BrowserFlagFilterSearchPlan` in
  `lib/src/browser_flag_filter_search_plan.dart` adds the ordered query-emission,
  request-update, and default-refresh-search effects while preserving request
  filters. The transformation preserves the source's case-sensitive substring
  check, first unanchored `flag:.` replacement, one-character consumption,
  nonempty-query prepend, and unmatched incomplete-marker behavior. `Flag.kt`
  source values supply the integer code to the host. `CardBrowserViewModelTest.kt:293–307`
  tests RED filtering end-to-end but does not assert the constructed text or
  ordered effects, so these Dart cases are source-derived. The host owns flag
  resolution/UI, flow and request-state mutation, and backend search.
  `libanki/src/main/java/com/ichi2/anki/libanki/Consts.kt` is Copyright (c) 2014
  Houssam Salem and is licensed GPL-3.0-or-later; the host maps its
  `QueueType.Suspended` identity to the headless enum.
- `AnkiDroid/src/main/java/com/ichi2/anki/model/SortType.kt`,
  `libanki/src/main/java/com/ichi2/anki/libanki/SortOrder.kt`, and typed config
  decoding in `libanki/src/main/java/com/ichi2/anki/libanki/Config.kt` declare
  `GPL-3.0-or-later`. Sort-type resolution and ordered save plans are adapted in
  `lib/src/browser_sort_type.dart`; the model receives the active mode's config
  keys, values, and backend column keys from its host. It preserves the shared
  defaults missing or incorrectly typed config values to the source defaults
  and preserves the shared no-sorting flag behavior, including its effect
  across both modes. It does not
  access Android preferences, collection config, or perform backend sorting.
  `BrowserConfig.kt` constants and lookup code are not copied.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/CardBrowserLaunchOptions.kt`
  and the related extra names in `CardBrowserViewModel.kt` are declared
  `GPL-3.0-or-later`. Their ordered deep-link, JavaScript-search, card-ID, and
  process-text option projection is adapted in
  `lib/src/browser_launch_options.dart`. The host supplies already-decoded
  values; Android Intent/Uri access and navigation remain outside.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/SearchHistory.kt`,
  `AnkiDroid/src/main/java/com/ichi2/anki/Flag.kt`, and
  `AnkiDroid/src/main/java/com/ichi2/anki/browser/search/CardState.kt` declare
  `GPL-3.0-or-later`; `libanki/src/main/java/com/ichi2/anki/libanki/PythonTypes.kt`
  (Copyright © 2021 David Allison, GPL-3.0-or-later) defines the signed-long
  `DeckId` and `NoteTypeId`. Search-history equality,
  blank detection, recency/eviction, and compact JSON encoding/decoding are
  adapted in `lib/src/browser_search_history.dart` and
  `lib/src/browser_search_history_json.dart`. The codec preserves source field
  names/order and invalid-whole-list fallback; the host handles SharedPreferences
  and entries may contain user-provided search text and filters.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/search/CardBrowserSearchViewModel.kt`
  and `SearchString.kt` declare `GPL-3.0-or-later`. The view-model's
  Loading/Loaded recent-history display projection, collapsed five-entry limit,
  expansion state, and toggle threshold are adapted in
  `lib/src/browser_search_history_display.dart`; SavedStateHandle, StateFlow,
  search-string conversion, and Android widgets remain outside.
  The history and saved-search availability projections from
  `searchHistoryAvailableFlow` and `canManageSavedSearchesFlow` are adapted in
  `lib/src/browser_availability.dart`; the host supplies the current values and
  owns flow updates and widgets.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/search/CardBrowserSearchViewModel.kt`,
  `SearchFilters.kt`, and `SearchRequest.kt` declare `GPL-3.0-or-later`. Their
  structured history/request transformations are adapted in
  `lib/src/browser_search_request.dart`. The host supplies deck and note-type
  name/ID values; only those mapping fields are represented from `Decks.kt` and
  `Notetypes.kt`. `Decks.kt` is Copyright © 2025 David Allison; `Notetypes.kt`
  credits Daniel Svärd, Rick Gruber-Riemer, Norbert Nagold, Kostas Spyropoulos,
  and David Allison. Both files also identify separately incorporated AGPL
  material; none of that backend implementation is copied here. Collection
  access, backend query generation, and execution are not included. The Dart
  `BrowserNoteTypeNameId` constructor is intentionally non-const so equal-field
  instances retain identity semantics rather than Dart const canonicalization;
  callers should construct ordinary mapping instances. No pinned test directly
  checks this equality rule; the added assertion is source-derived. The view
  model's `FilterUpdate` origin and the pure decision from
  `CardBrowserSearchViewModel.kt:112–131` are adapted in
  `lib/src/browser_filter_update.dart`: open-screen and System snapshots emit
  no request, while a closed-screen User snapshot creates one request from the
  Kotlin-trimmed displayed text and the identical filter object. Blank input
  still creates a request, and interior query text is preserved. Focused
  source-derived cases are in `test/browser_filter_update_test.dart`; the
  pinned `CardBrowserSearchViewModelTest.kt` has no direct `updateSearchFlow`
  test. This projection consumes one supplied snapshot only. StateFlow/flow
  combination, cancellation, scheduling, `withCol`, Collection/backend query
  construction and execution, and request delivery remain host-side. The four
  Card Browser filter setter projections in that file preserve the source
  `SearchFilters.copy(field = incomingList)` behavior: each returns a User
  update without equality suppression, retains the incoming list reference,
  and reuses other field lists. `SearchFiltersTest.kt` does not directly test
  the ViewModel setters, so the new setter cases are source-derived. The
  Basic/Advanced text buffers and transition methods are adapted in
  `lib/src/browser_search_text_state.dart`; SavedStateHandle persistence,
  flow scheduling, and Android text widgets remain with the host.
  The four `getMutableStateFlow` initializer bindings from
  `CardBrowserSearchViewModel.kt:47–68` are adapted in
  `lib/src/browser_search_state_bindings.dart`. They call typed host factories
  for `advancedSearch=false`, `advancedSearchText=""`, `basicSearchText=""`,
  and `historyExpanded=false` in source order, retaining each exact returned
  token and stopping immediately on callback failure. The host still owns
  SavedStateHandle, MutableStateFlow, persistence, combined `searchTextFlow`,
  coroutine/lifecycle scheduling, and UI. No pinned test directly covers this
  initializer; source-derived callback-order, argument, identity, and failure
  cases are in `test/browser_search_state_bindings_test.dart`.
  The ordered `onSearchTextChanged` effects are projected in
  `lib/src/browser_search_state_effects.dart`: a shallow-copied User filter
  update precedes text replacement in the active buffer. LF is replaced while
  CR and other characters remain unchanged; no request or close event is
  emitted. The pinned text tests do not assert this combined effect order, so
  the corresponding Dart cases are source-derived.
  The ordered effects for `selectSearchHistoryEntry` and its LF-only text edit
  are projected in `lib/src/browser_search_state_effects.dart`, reusing the
  host-mapped history restoration; the host applies flows and performs search
  submission. The pinned test named “selecting search history entry” calls the
  `submitSearch` helper rather than this method, so the selection sequence is
  covered by source-derived Dart cases rather than a direct upstream test. No
  pinned test directly covers host-map restoration through `SearchFilters.from`.
  The source `syncState` and `resetSearchState` method call order is projected
  as typed effects in `lib/src/browser_search_state_effects.dart` and applied
  through host callbacks in `lib/src/browser_search_state_effect_application.dart`.
  Sync awaits the System filter callback before submitting the exact request;
  reset invokes its callbacks immediately in source order. Reset preserves the
  exact query and omits `historyExpanded` from the three ordered key removals.
  The host supplies the StateFlow and SavedStateHandle operations and owns
  coroutine scheduling. The source marks reset `@NeedsTest("reset")` and has
  no direct reset or sync test, so focused Dart application cases are
  source-derived. The `submitCurrentSearch(SearchRequest)` overload is also projected in
  `lib/src/browser_search_state_effects.dart`: it records the trimmed ID-based
  history entry using the existing recency rules, publishes the updated history
  as Loading, then emits the close-view event and exact submitted request. It
  does not set screen-open state or execute the search. The pinned view-model
  test helper calls the no-argument submit overload instead, so its ordered
  effects are covered by source-derived Dart tests, not a direct upstream test.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/search/SearchRequest.kt`,
  `AnkiDroid/src/main/java/com/ichi2/anki/browser/search/SearchFilters.kt`,
  `AnkiDroid/src/main/java/com/ichi2/anki/Flag.kt`, and
  `AnkiDroid/src/main/java/com/ichi2/anki/browser/search/CardState.kt` declare
  `GPL-3.0-or-later`. Their pre-backend
  query and filter-node construction behavior is represented in
  `lib/src/browser_search_node_plan.dart`; Kotlin-compatible whitespace
  trimming is shared through `lib/src/kotlin_whitespace.dart`. The plan keeps
  stored flag/card-state codes separate from semantic search values and models
  query inclusion and boolean grouping. `Collection.kt` is GPL-3.0-or-later,
  Copyright © 2011 Norbert Nagold, 2012 Kostas Spyropoulos, and 2022 Ankitects;
  only its `groupSearches()` singleton-collapse behavior is referenced. That
  file also incorporates separate AGPL-3.0-or-later code, which is not copied
  into this port. The backend protobuf SearchNode, parser/validation,
  SearchString serialization, and execution are not included.
- `AnkiDroid/src/main/java/com/ichi2/anki/browser/search/SavedSearches.kt`
  declares `GPL-3.0-or-later`. Its named saved-search value behavior,
  case-sensitive ordering and lookup, duplicate rejection, query normalization,
  and map/list conversion are adapted in `lib/src/browser_saved_searches.dart`.
  `SavedSearches.kt` defines the `Config.savedFilters` extension, while
  `Config.kt` supplies the generic typed get/set operations it uses. The shared
  Flutter route reads/writes `savedFilters` through the active collection JSON
  config and adapts the save-name prompt, list/manage/delete, submit, and
  apply-for-editing actions from `CardBrowserFragment.kt` and
  `CardBrowserSearchViewModel.kt`; query execution remains host-side. The outcome mapping from
  `CardBrowserSearchViewModel.kt`'s `addSavedSearch`/`deleteSavedSearch` methods
  and `UserMessage` enum is adapted in `lib/src/browser_saved_search_messages.dart`;
  only message identifiers are returned, while localization, UI and message-flow
  delivery remain with the host. `submitSavedSearch`'s direct filter/text/close
  effect sequence is adapted in `lib/src/browser_search_state_effects.dart`;
  the downstream closed-screen search flow, request generation, and history
  effects remain separate host-applied behavior.
- Behavioral cases in `test/deck_filters_test.dart` are adapted from
  `DeckFiltersTest.kt`, Copyright © 2026 Arthur Milchior.
- Behavioral cases in `test/deck_list_test.dart` are adapted from
  `DeckNodeTest.kt`, Copyright © 2025 Shridhar Goel.
- The same Dart tests include source-derived empty-child and signed
  overflow/underflow cases; the pinned `DeckNodeTest.kt` does not directly test
  those boundaries or directly assert `depth`/`isSyntheticDeck`. Synthetic
  constructor parity cases are source-derived from `DeckNode.kt`'s level
  projection.
- `test/review_session_test.dart` checks the reviewer flow recorded in
  `ReviewerViewModel.kt`, `Scheduler.kt`, and `Collection.kt`; it is not a port
  of the Android test harness. The post-hook queue-state-on-reveal and
  count-snapshot retention cases are source-derived because the pinned tests do
  not directly assert those behaviors.
- `test/review_timebox_test.dart` checks the strict threshold, zero disablement,
  result payload, answer delta, restart reads, negative-limit behavior, and
  rounded-minute conversion from `Collection.kt` and `ReviewerFragment.kt`;
  there is no direct upstream `timeboxReached()` unit test, and this is not a
  port of the Android test harness.
- `test/previewer_navigation_test.dart` adapts the navigation cases in
  `PreviewerViewModelTest.kt`; it does not port the Android test harness,
  collection, or card-rendering setup.
- `test/previewer_flag_effects_test.dart` adapts the Previewer flag toggle case
  and adds source-derived checks for all flag codes, toggle decisions, and
  write/publish ordering. The pinned test covers RED set/toggle only; no direct
  test covers every code or failed collection writes.
- `test/previewer_mark_effects_test.dart` covers the source-ordered mark toggle,
  post-toggle read, and publication plan. The pinned ViewModel test verifies the
  resulting mark state and tag but does not directly test effect ordering or
  failure short-circuiting; those cases are source-derived.
- `test/note_mark_toggle_test.dart` covers both host-resolved mark branches and
  tag-change-before-undoable-update order. The pinned Previewer and Card Browser
  integration tests verify successful outcomes, not the isolated NoteService
  effect order; these focused cases are source-derived.
- `test/type_answer_modifiers_test.dart` adapts all direct parser cases in
  `TypeAnswerModifiersTest.kt` and adds source-derived checks for unknown-prefix
  stopping, verbatim remainder handling, empty input, and structural equality.
  It does not port card/note lookup or rendered TypeAnswer behavior.
- `test/type_answer_tags_test.dart` contains source-derived checks for the
  `TypeAnswer.removeTags` regex. `TypeAnswerTest.kt` has related answer-side
  placeholder cases but no direct `removeTags` test; answer-side behavior is not
  claimed as ported here.
- `test/type_answer_question_test.dart` contains source-derived checks for
  `TypeAnswer.filterQuestion`, including prompt formatting and Java Matcher
  replacement strings. The pinned `TypeAnswerTest.kt` has no direct
  `filterQuestion` tests; its answer-filter cases are only adjacent evidence.
- The same file contains focused source-derived checks for the separate
  Reviewer `ReviewerViewModel.typeAnsQuestionFilter` HTML transformation,
  including exact prompt whitespace, multiple/nonmatching markers, and direct
  font interpolation with Kotlin replacement-string semantics. The pinned
  `ReviewerViewModelTest.kt` has no direct assertion for this private helper.
- The same file contains source-derived checks for the question branch of
  `TemplatePreviewerViewModel.typeAnsFilter`, which has no direct pinned test;
  it verifies first-input/later-warning order, replacement-string behavior,
  and unchanged malformed markers.
- `test/type_answer_answer_test.dart` contains source-derived checks for the
  placeholder-substitution stage of `TypeAnswer.filterAnswer`. The pinned
  `TypeAnswerTest.kt` directly tests full answer filtering with
  `CollectionManager.compareAnswer`; it does not isolate this substitution
  stage. Dart accepts the comparator's HTML as input and does not port the
  comparator or Android integration.
- `test/type_answer_cloze_test.dart` adapts the two direct assertions in
  `TypeAnswerTest.kt` for repeated and distinct cloze answers, and adds
  source-derived cases for hints, no matches, requested index, order,
  duplicates, malformed payloads, and line boundaries. The pinned suite has no
  direct `updateInfo` cloze-index test; source-derived cases cover modifier
  parsing, first-marker/absent-marker behavior, Java line terminators,
  signed-32-bit ordinal overflow, and the -1-to-zero edge. Card/template
  lookup, ordinal extraction, state updates and cloze-content invocation remain
  host-side.
- `test/type_answer_field_result_test.dart` contains source-derived checks for
  `TypeAnswer.updateInfo` field selection/result behavior; the pinned test tree
  has no direct test for this method. Host lookup, localization and state
  application remain excluded.
- `test/type_answer_info_update_test.dart` contains source-derived checks for
  the ordered `TypeAnswer.updateInfo` branch/effect plan, including early
  return, metadata and warning transitions, and the lookup-failure boundary.
  The pinned test tree has no direct `updateInfo` test; Android state delivery,
  resources, collection access and exception application remain host-side.
- `test/type_answer_eligibility_test.dart` contains source-derived checks for
  the exact `validForEditText`/`autoFocusEditText` boolean decisions, including
  the source's empty-but-non-null answer case. The pinned suite has no direct
  predicate tests; Android visibility and focus integration remain host-side.
- `test/browser_column_collection_test.dart` adapts the active-column collection
  cases in `BrowserColumnCollectionTest.kt`, including constructor aliasing
  and cached count, and adds a source-derived snapshot key-projection check; it
  does not port SharedPreferences, backend column setup, or the Android harness.
- `test/browser_column_selection_move_test.dart` contains source-derived
  movement eligibility, target-zero rejection, adjacent-swap order, same-position
  and index pass-through assertions based on `BrowserColumnSelectionAdapter.kt`
  and `MutableList.kt`. `BrowserColumnSelectionTouchHelperCallbackTest.kt` tests
  RecyclerView drop-refresh timing, not the move guard or swap order.
- `test/browser_column_selection_toggle_test.dart` contains source-derived tests
  for active/available side selection, first-heading target selection,
  remove-then-insert ordering, the missing-heading partial-mutation edge, and
  invalid source positions. No pinned test directly asserts click toggling;
  the upstream touch-helper test covers drag refresh and the screenshot tests
  cover layout only.
- `test/browser_column_selection_save_test.dart` contains source-derived tests
  for the staged save/dismiss decision, including the unchanged-selection
  fall-through and update-result mapping. The pinned fragment marks saving as
  needing a test; screenshot coverage is not a save-handler test.
- `test/browser_column_selection_discard_test.dart` contains source-derived
  checks for default Back when the discard guard is disabled, confirmation
  when enabled, ordered guard-disable/back-redispatch after confirmation, and
  no callback effects after cancellation. The pinned screenshot test covers
  layout only.
- `test/browser_column_selection_projection_test.dart` contains source-derived
  checks for strict displayed/available boundaries, first matching Available
  heading behavior, usage-row dropping, selected/displayed correspondence, and
  the missing-heading `-1` case. The pinned tests cover screenshots and drag
  callbacks but do not directly assert these adapter getters.
- `test/browser_row_collection_test.dart` contains source-derived checks for
  Cards/Notes row-ID conversion, aliased list replacement/reset, ordered host
  lookups, duplicate-preserving note expansion, and first-card/per-position
  projections. It also checks that empty Notes-row queries do not require a
  host lookup callback; the pinned tests do not directly cover this empty case.
  The upstream `CardBrowserViewModelTest.kt` directly verifies
  expansion of a Notes row to all its cards, and
  `BrowserMultiColumnAdapterRowsTest.kt` exercises reset/replacement through
  the UI adapter; there is no dedicated upstream `BrowserRowCollection` test.
- `test/browser_row_position_test.dart` contains source-derived checks for the
  first duplicate match, `BrowserRowId` value equality, missing IDs, and empty
  rows. The generic pinned `ListTest.kt:11–14` directly covers first-match and
  missing-ID helper behavior, but no upstream test invokes `getPositionOfId`.
- `test/browser_pane_row_notification_test.dart` contains source-derived checks
  for previous/new position order, null and duplicate ID handling, missing-row
  omission, and first matching positions for duplicate rows. Pane-state tests
  exist upstream, but no pinned test asserts the callback's notified positions.
- `test/browser_row_range_test.dart` contains source-derived checks for the
  inclusive row slice, first-match behavior with repeated endpoint IDs, reversed
  endpoints, equal endpoints, and missing-ID index failures. The pinned
  `CardBrowserViewModelTest.kt:489–518` directly
  tests range-selection effects and no repeated emission, but not the ID-based
  range projection.
- `test/browser_preview_starting_index_test.dart` covers no/multi/single
  selection, stale single IDs, and first-match behavior for duplicate browser
  rows. Pinned `CardBrowserViewModelTest.kt:990–1041` directly covers Notes
  preview at zero, Cards with no selection at zero, and single selected Cards at
  positions zero and one; the remaining projection cases are source-derived.
- The same row-collection tests include source-derived concurrent-mutation cases:
  note IDs captured for `queryCardIds` and `queryOneCardIdPerRow` remain fixed
  while the host lookup awaits, matching `BrowserRowCollection.kt` materializing
  `requireNoteIdList()` before expansion. Collection lookups remain host-side.
- `test/browser_row_selection_test.dart` contains source-derived checks for
  selection-toggle order, mode causes, final-row deselection, retained active
  mode after select-none, refresh/last-selected values, and `RowSelection`
  equality. Pinned ViewModel tests cover row selection through UI integration,
  not the pure Dart projection; Android flow delivery and editor/pane actions
  remain outside.
- `test/browser_row_to_edit_test.dart` contains source-derived checks for empty
  row precedence, first-selected-row choice without stale-ID validation,
  multi-select with no selection, and normal-mode first-row choice. Pinned
  `CardBrowserTest.kt:1548–1563,1576–1590` verifies successful editor entry and
  persisted edits, but not the helper's row-choice results.
- `test/browser_toggle_selection_state_test.dart` adapts the initial, partial,
  and fully-selected flow outcomes from `CardBrowserViewModelTest.kt`; its
  hidden-selection, duplicate-ID, and zero/negative-row-count cases are
  source-derived. StateFlow scheduling and UI remain host-side.
- `test/browser_selected_note_count_test.dart` uses source-derived cases for
  empty, repeated, and distinct host-resolved note IDs. No upstream test
  directly asserts `CardBrowserViewModel.selectedNoteCount()`; collection
  lookup and delete-menu plural rendering remain host-side.
- `test/browser_has_selected_all_decks_test.dart` adapts direct ViewModel cases
  for initial/specific-deck false and AllDecks true, plus the search-result
  action branch. The check that non-deck filter fields are ignored is
  source-derived; flow delivery, localization, and UI remain host-side.
- `test/browser_sort_type_test.dart` adapts the sort resolution and save cases in
  `SortTypeTest.kt`, plus typed config fallback behavior from `Config.kt`,
  including the source's global no-sorting behavior; it does not port
  preference/config storage or the Android test harness.
- `test/browser_sort_notification_test.dart` covers the no-ordering variant,
  resolved and fallback label/type values, and both reverse values. The pinned
  `CardBrowserViewModelTest.kt:1951–2003` tests sort query and reverse-direction
  behavior but does not assert notification values; the Dart projection cases
  are source-derived.
- `test/browser_search_history_test.dart` adapts recency, duplicate, truncation,
  removal, clear, canonical serialized JSON, and malformed/invalid-code fallback
  behavior in `SearchHistoryTest.kt`, `FlagSerializerTest.kt`, and
  `CardStateSerializerTest.kt`; it does not test Android preferences or
  collection-backed search query generation.
- `test/browser_search_history_display_test.dart` adapts collapsed/expanded
  recent-history presentation, five-entry truncation/toggle behavior, and
  Loading's construction-time entry/null-pair projection and Loaded shape from
  `CardBrowserSearchViewModelTest.kt`, with an added source-derived Loading
  snapshot check; it does not test Android flows, search-string conversion, or
  widgets.
- `test/browser_search_restore_test.dart` uses source-derived request/history
  conversion cases, with `SearchHistoryTest.kt` as the history-format reference
  and `CardBrowserSearchViewModel.kt` as the host-map restoration implementation.
  It covers first-match ID mapping, duplicate/order preservation, Kotlin query
  trimming, and missing-ID failure. The pinned history tests cover invalid IDs
  during search-string generation, not direct restoration through host maps.
  Collection lookup and backend query generation remain outside this model.
- `test/browser_search_text_state_test.dart` adapts Basic/Advanced mode and text
  transitions from `CardBrowserSearchViewModelTest.kt`, including append spacing,
  LF replacement, saved-query application, and independent buffers; it does not
  test SavedStateHandle, flow scheduling, or Android text widgets.
- `test/browser_search_text_effects_test.dart` adds source-derived cases for
  Basic/Advanced branch selection, LF-only replacement with CR preservation,
  shallow-copy filter/list identity, User-update-before-text order, and absence
  of request/close effects. Pinned tests cover text edits but do not assert this
  combined effect sequence; Android flow execution remains host-side.
- `test/browser_search_state_effects_test.dart` adds source-derived cases for
  `syncState`/`resetSearchState` effect order, verbatim request/filter values,
  and the exact three SavedState keys removed. The pinned source marks reset
  `@NeedsTest("reset")` but has no direct test for either method.
- `test/browser_search_state_effect_application_test.dart` adds source-derived
  callback tests for immediate reset order, sequential async sync order, exact
  request/filter identity, callback counts, and first-error short-circuiting.
  Android StateFlow/SavedStateHandle implementations and coroutine scheduling
  remain host-side.
- The same `test/browser_search_state_effects_test.dart` also checks the
  source-derived internal effect order for `submitSavedSearch`. Pinned
  `CardBrowserSearchViewModelTest.kt` directly covers the resulting query text,
  history entry, close event, and submitted search, but does not assert this
  internal order. StateFlow scheduling and downstream request/history effects
  remain host-side.
- `test/browser_search_submit_effects_test.dart` adds source-derived cases for
  the `SearchRequest` submit overload: trimmed ID-based history conversion,
  history Loading before close-view and request events, blank-query history
  suppression/inclusion, and exact submitted-request identity. The similarly
  named pinned view-model test helper exercises the no-argument overload, not
  this ordered event sequence. Persistence, event delivery, and search execution
  remain host responsibilities.
- `test/browser_search_history_selection_test.dart` adds source-derived cases
  for history-selection effect order, active Basic/Advanced text replacement,
  LF/CR behavior, restored filters, and empty-filter fallback on missing IDs.
  The similarly named pinned test calls `submitSearch`, not
  `selectSearchHistoryEntry`; this model does not execute Android flows or
  search submission.
- `test/browser_saved_searches_test.dart` adapts name ordering and lookup,
  duplicate handling, query normalization, remove/clear, and map conversion
  behavior from `SavedSearchesTest.kt`; it does not test collection config IO,
  query execution, or the Android test harness.
- `test/browser_saved_search_messages_test.dart` adapts the four direct
  `CardBrowserSearchViewModelTest.kt` cases for successful/duplicate add and
  successful/missing delete. It checks source message identifiers only; it does
  not test localization, Android message-flow delivery, or UI rendering.
- `test/browser_availability_test.dart` adapts the direct empty-history and
  saved-search false/true/false availability cases from
  `CardBrowserSearchViewModelTest.kt`, with added Loading/Loaded list-shape
  checks. Android flow scheduling and widgets remain outside.
- `test/review_presentation_test.dart` checks the count and answer-label
  projection recorded in `StudyCounts.kt`, `StudyCountsViewTest.kt`,
  `AnswerButtonsNextTime.kt`, and `Scheduler.kt`; it is not a port of the
  Android test harness.
- `test/reviewer_answer_buttons_next_time_update_test.dart` checks hidden,
  missing-value, and publication outcomes derived from
  `ReviewerViewModel.kt:651–658`; no direct pinned Reviewer ViewModel test
  covers this decision, and the existing Android reviewer test checks only an
  end-to-end button update.
- `test/answer_timer_test.dart` checks the timer behavior and boundary cases
  from `AnswerTimerTest.kt`; it is not a port of the Android test harness.
- `test/auto_advance_test.dart` checks the delay, cancellation, deck-setting,
  action-code, and same-side behavior recorded in `AutoAdvanceTest.kt`; it is
  not a port of the Android test harness.
- `test/reviewer_auto_advance_toggle_test.dart` adds source-derived toggle
  state/message/effect ordering, audio wait, and shown-side scheduling cases.
  No direct ReviewerViewModel toggle test was found; AutoAdvance's delegated
  scheduling remains covered separately by `AutoAdvanceTest.kt`.
- `test/reviewer_leech_feedback_test.dart` covers source-derived message
  composition, exact separator/whitespace, callback count and order, conditional
  localization requests, empty strings, and exception propagation. No direct
  pinned test for `onLeech()` or its message resources was found.
- `test/reviewer_answer_card_effect_plan_test.dart` adds source-derived cases
  for the null-queue early return and the answer persistence, feedback, saved
  card, conditional leech handling, negative queue-code suspension check and
  refresh order. The pinned
  `ReviewerViewModelTest.kt` directly covers scheduler mutation waiting and
  process-death restoration, not this complete effect sequence.
- `test/reviewer_whiteboard_toggle_test.dart` adds source-derived enabled and
  disabled state/preference effect-order cases. Pinned UI tests enable the
  whiteboard but do not directly assert ReviewerViewModel state/preference
  ordering.
- `test/whiteboard_drawing_history_test.dart` adds source-derived completed-add,
  empty-operation, identity, removal ordering/clamping, clear/redo equality, and
  Kotlin `Float` equality (Float32 rounding, NaN, and signed zero), and reset
  cases. No direct pinned `WhiteboardViewModel` history test was found; Android
  fragment/repository whiteboard tests provide context only.
- `test/whiteboard_tool_state_test.dart` adds source-derived brush and eraser
  selection, effect ordering, preference, invalid-index, Float32 width, and
  brush add/remove cases. No direct pinned `WhiteboardViewModel` tool-state
  test was found; Android fragment/repository whiteboard tests provide context
  only.
- `test/reviewer_record_voice_toggle_test.dart` adds source-derived enabled and
  disabled state/preference effect-order cases. No direct ReviewerViewModel
  record-voice toggle assertion was found; `AudioRecordViewTest.kt` checks only
  the record button content description.
- `test/reviewer_edit_note_destination_test.dart` adds source-derived current
  card ID pass-through cases for the Reviewer's EDIT destination; no direct
  pinned Reviewer EDIT destination assertion was found.
- `test/gesture_parser_test.dart` checks the input, target, swipe, scroll,
  malformed-data, and asynchronous timing behavior recorded in
  `GestureParserTest.kt`; it is not a port of the Android test harness.
- `test/gesture_command_router_test.dart` checks command ordering, the source
  center-tap dispatch, corner and multitap filtering, enabled-state behavior,
  and executor results recorded in `GestureProcessorTest.kt`; it is not a port
  of the Android test harness.
- `test/reviewer_command_defaults_test.dart` checks that every command has a
  table entry and the exact empty-default set, plus representative answer,
  Unicode and modifier bindings, key-name resolution, duplicate numeric
  values, and the aggregate membership cases from `MappableBindingTest.kt`; it
  is not a port of the Android test harness.
- `test/reviewer_binding_preference_resolver_test.dart` checks null-only
  default selection, source-order defaults, configured override behavior,
  empty/unsupported/malformed values, and the configured path's independence
  from host key-name resolution.
- `test/reviewer_binding_codec_test.dart` and
  `test/reviewer_binding_types_test.dart` check serialized binding framing,
  typed key/Unicode parsing, modifiers, UTF-16 behavior, source equality/hash,
  gesture names and sides, permissive prefix and fallback behavior, invalid
  omission, and router-adapter filtering recorded in `BindingTest.kt`,
  `MappableBindingTest.kt`, and applicable `BindingAndroidTest.kt` cases; they
  are not ports of the Android test harness.
- `test/reviewer_binding_map_test.dart` checks ordered duplicate registration,
  side-independent lookup with the original side retained, separate axis
  registrations, and skipping unknown bindings, based on `BindingMap.kt` and
  `BindingMapTest.kt`; Android event decoding and command execution are not
  included.
- `test/reviewer_key_dispatch_test.dart` checks projected key candidate order,
  modifier matching, repeat suppression, Unicode code-unit truncation and
  separator omission, and callback order/short-circuit behavior from
  `Binding.kt` and `BindingMap.kt`; it does not test Android `KeyEvent` access
  or keyboard-layout Unicode generation.
- `test/reviewer_axis_dispatch_test.dart` checks inclusive threshold comparisons,
  per-registration debounce/rearm, Float32 value handling, ordered multiple
  triggers, processor-result independence, and null-event/no-registration cases
  derived from `SingleAxisDetector.kt` and `BindingMap.kt`. AnkiDroid 2.25.3 has
  no direct `SingleAxisDetector` unit test; Android `MotionEvent` extraction is
  outside this model.
- Dart adaptations, including the Switch Profiles dialog state, the review-session
  controller, timer, Auto Advance, leech, whiteboard and record-voice toggle
  models, gesture models, and new test code are Copyright © 2026 John Tsui.

- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt`
  (`runStateMutationHook`, lines 481–495; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked `GPL-3.0-or-later`
  and states no separate copyright holder. Its empty-JavaScript signal decision
  and exact raw-interpolation script template are adapted in
  `lib/src/reviewer_state_mutation_hook.dart`; focused source-derived cases are
  in `test/reviewer_state_mutation_hook_test.dart`. The pinned
  `ReviewerViewModelTest.kt:81–112` covers restoring an answer while waiting
  for the custom scheduler and not rerunning it for a retained ViewModel, but
  does not directly test the empty branch or template formatting. The host
  retains awaiting, flow emission/delivery, deferred mutation-signal completion
  from the callback, scheduler execution, callback error propagation, logging,
  WebView, and lifecycle.

- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt`
  (`showQuestion`, lines 465–478; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked `GPL-3.0-or-later`
  and states no separate copyright holder. Its ordered show-question host
  requests are adapted in `lib/src/reviewer_show_question_effects.dart`, with
  focused cases in `test/reviewer_show_question_effects_test.dart`. The pinned
  `ReviewerViewModelTest.kt:45–112` covers restoration and custom-scheduler
  behavior, but not completed/pending mutation-signal selection, callback
  order, or the wait-for-audio gate. The host retains signal lifecycle,
  rendering, hook execution, mark/flag collection reads and Flow publication,
  Auto Advance, coroutine/error boundaries, media callbacks, and UI.

- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt`
  (`updateMarkIcon` and `updateFlagIcon`, lines 569–580; pinned AnkiDroid 2.25.3
  commit `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `GPL-3.0-or-later` with no separate copyright holder. Their callback order is
  modeled by `executeReviewerUpdateMarkIcon()` and
  `executeReviewerUpdateFlagIcon()` in
  `lib/src/reviewer_indicator_refresh.dart`, with source-derived cases in
  `test/reviewer_indicator_refresh_test.dart`. Mark refresh passes the exact
  current card once to a host collection callback that resolves its note and
  reads `MARKED_TAG` once, then publishes the exact Boolean once. Flag refresh
  reads the current card's flag once before publishing that exact value. The
  distinct `showQuestion`, note-text-change, and card-change call sites remain
  host-side. Card/note/Collection access, the tag constant and service behavior,
  Flow delivery, and coroutine scheduling also remain with the host. Root
  `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardUtils.kt` contains the pure
  `getDeckIdForCard()` rule adapted in `lib/src/card_utils.dart`, with focused
  cases in `test/card_utils_test.dart`. The Kotlin file has no copyright or
  SPDX header; its only header comment suppresses the missing-copyright-header
  inspection. The pinned `CardUtilsTest.kt` is Copyright (c) 2026 Ayush
  <ayushdevraj9@gmail.com> and marked `GPL-3.0-or-later`. AnkiDroid's root
  `COPYING` is GNU GPL version 3. The Dart adaptation and focused tests are
  Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`; card and collection
  access remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1320–1337` (`CardTemplateFragment.performPreview`; pinned AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is adapted as the ordered host callback boundary `CardTemplateFragmentPerformPreviewCallbacks` and `cardTemplateFragmentPerformPreview()` in `lib/src/card_template_fragment_perform_preview.dart`, with focused source-derived cases in `test/card_template_fragment_perform_preview_test.dart`. The host retains Android context, `NotetypeFile`, note type and note models, collection access, preview argument creation, Intent, Activity, and `launchCatchingTask` error handling. No Android Activity implementation or model copies are provided. Pinned integration tests at `CardTemplateEditorTest.kt:160–170, 251–289, 1118–1126` cover preview launch and current-tab ordinal selection.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1068–1072` (`CardTemplateFragment.openBrowserAppearance`) and `1363–1367` (`launchCardBrowserAppearance`; AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) are adapted as `openCardTemplateBrowserAppearance()` in `lib/src/card_template_fragment_open_browser_appearance.dart`, with focused source-derived cases in `test/card_template_fragment_open_browser_appearance_test.dart`. A null current template skips context, Intent construction, and result launch; otherwise the exact host context and template pass through in source order, and successful paths return true. Current-template backend access, its exception boundary, Android context/Intent construction, ActivityResult launch, and result parsing/application remain host-side. Pinned `CardTemplateEditorTest.kt:898–914` verifies the discard dialog after a successful browser-appearance result but does not directly test the opener's null-template path or every callback boundary.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1339–1353` (`CardTemplateFragment.displayDeckOverrideDialog`; AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is adapted as `CardTemplateFragmentDisplayDeckOverrideDialogCallbacks` and `cardTemplateFragmentDisplayDeckOverrideDialog()` in `lib/src/card_template_fragment_display_deck_override_dialog.dart`, with focused source-derived cases in `test/card_template_fragment_display_deck_override_dialog_test.dart`. The source order, cloze short-Snackbar return, reuse of the existing current-template-name helper, and false allow-all/filtered flags are preserved. Android Activity/model access, task handling, localization, Snackbar, and dialog UI remain host-side; this does not port Android UI. Pinned `CardTemplateEditorTest.testDeckOverride` covers subsequent valid/null deck override mutation, not this dialog method.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1026–1048` (`CardTemplateFragment.deleteCardTemplate`) is Copyright © 2014 Timothy Rae and © 2018 Mike Hardy and marked `GPL-3.0-or-later` upstream. Its ordered model/ordinal/template reads, single-template and orphan guards, pending-add zero confirmation, and ordinary template-use-count confirmation are adapted in `lib/src/card_template_fragment_delete_card_template.dart`; focused source-derived cases are in `test/card_template_fragment_delete_card_template_test.dart`. The host retains lifecycle, resources, model/notetype and collection access, logging, dialogs, and confirmation UI. Pinned `CardTemplateEditorTest` cases cover the single-template guard, orphan prevention, and deletion confirmation.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1453–1480` (`CardTemplateFragment.confirmDeleteCards`) is Copyright © 2014 Timothy Rae and © 2018 Mike Hardy and marked `GPL-3.0-or-later` upstream. Its ordered dialog argument projection and lazy sync-checked confirmation are adapted in `lib/src/card_template_fragment_confirm_delete_cards.dart`; focused source-derived cases are in `test/card_template_fragment_confirm_delete_cards_test.dart`. The host retains Android `ConfirmationDialog`, resources/localization, generated template JSON/name access, sync/schema behavior, actual deletion, lifecycle, and UI. Pinned `CardTemplateEditorTest.kt:213–220` checks the rendered message and continuation.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1485–1508` (`CardTemplateFragment.confirmAddCards`) is Copyright © 2014 Timothy Rae and © 2018 Mike Hardy and marked `GPL-3.0-or-later` upstream. Its ordered add-confirmation dialog and lazy sync-checked add callback are adapted in `lib/src/card_template_fragment_confirm_add_cards.dart`; focused source-derived cases are in `test/card_template_fragment_confirm_add_cards_test.dart`. The host retains Android dialog/resources/localization, quantity formatting, note-type/models, sync and actual add behavior, lifecycle, and UI. Pinned `CardTemplateEditorTest.testTemplateAdd` covers the integrated add flow.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1522–1543` (`CardTemplateFragment.executeWithSyncCheck`) is Copyright © 2014 Timothy Rae and © 2018 Mike Hardy and marked `GPL-3.0-or-later` upstream. Its checked schema/action sequence, narrowly classified full-sync confirmation, lazy confirm/cancel callbacks, and fragmented-only preview reload are adapted in `lib/src/card_template_fragment_execute_with_sync_check.dart`; focused source-derived cases are in `test/card_template_fragment_execute_with_sync_check_test.dart`. The Dart catch preserves the source Exception boundary and lets Error values propagate. The host retains collection/schema operations, `ConfirmModSchemaException` classification and logging, Android `ConfirmationDialog` and resources, lifecycle, previewer, and UI. Pinned `CardTemplateEditorTest.testDeleteTemplate` and `testTemplateAdd` cover the full-sync confirmation integration.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1580–1604` (`CardTemplateFragment.addNewTemplate`; AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is Copyright © 2014 Timothy Rae and © 2018 Mike Hardy and marked `GPL-3.0-or-later` upstream. Its ordered selected-template lookup, reuse of the new-name projection, format copy and conditional flip, wrapped ordinal assignment, same-collection and temporary-note-type append, and pager effects are adapted in `lib/src/card_template_fragment_add_new_template.dart`; focused source-derived cases are in `test/card_template_fragment_add_new_template_test.dart`. Android arguments, JSON/models, localization, template creation, temporary-note-type mutation, Timber, adapter, pager, and UI remain host-side. Pinned `CardTemplateEditorTest.testTemplateAdd` covers the integrated add flow. The upstream baseline and GPLv3 license evidence are recorded in [ANKIDROID_UPSTREAM.md](ANKIDROID_UPSTREAM.md); root `COPYING` is preserved.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt` (`CardTemplateFragment.addCardTemplate`, lines 1074–1089) is Copyright © 2014 Timothy Rae and © 2018 Mike Hardy and marked `GPL-3.0-or-later` upstream. Its cloze early return, pending-add zero count, ordered lazy model/ordinal reads, and template-use-count forwarding are adapted in `lib/src/card_template_fragment_add_card_template.dart`; focused source-derived cases are in `test/card_template_fragment_add_card_template_test.dart`. The pinned `CardTemplateEditorTest.testTemplateAdd` checks the resulting template count and preview, and its helper checks the confirmation quantity. Timber, Android models/assertions, collection access and query, and confirmation UI remain host-side.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:1162–1172` (`CardTemplateFragment.restoreNotetypeToStock`) is Copyright © 2014 Timothy Rae and © 2018 Mike Hardy and marked `GPL-3.0-or-later` upstream; no method-specific author is stated. Its ordered note-type ID construction, awaited undoable restore with unchanged nullable kind, `onModelSaved()`, context/localized text resolution, and themed long toast selection are adapted in `lib/src/card_template_fragment_restore_notetype_to_stock.dart`; focused cases are in `test/card_template_fragment_restore_notetype_to_stock_test.dart`. The host keeps models, generated IDs, collection/undoable operation, Android context/resources/toast. The pinned source marks the method `@NeedsTest("Notetype is restored to stock kind")`; `CardTemplateEditorTest.kt` was checked and has no direct test for it. Root `COPYING` remains unchanged.

## Unicode property data

The locale-casing property ranges and full lowercase mappings in
`lib/src/unicode_15_case_data.dart`, and simple BMP case mappings in
`lib/src/unicode_15_simple_case_mappings.dart`, are derived from Unicode 15.0.0
`UnicodeData.txt`, `PropList.txt`, `DerivedCoreProperties.txt`, and
`SpecialCasing.txt`; the BMP decimal-digit block starts in the same file are
derived from Unicode 15.0.0 `UnicodeData.txt`. Copyright © 2022 Unicode, Inc.
This data is distributed under Unicode License V3. Its local SPDX identifier is
`LicenseRef-Unicode-License-V3`; the license text is included at
`LICENSES/Unicode-License-V3.txt`.

The adapted AnkiDroid source is licensed under GNU GPL version 3 or any later
version (`GPL-3.0-or-later`). The pinned scheduler binary is an external
dependency and is not redistributed here. See the notices in each source file
and the full license text in `COPYING` and `LICENSES/GPL-3.0-or-later.txt`.

The Set Due Date tests were written against `SetDueDateViewModelTest.kt` and
exercise its scheduler-loading guard, day/range validation, parameter format,
FSRS setter semantics, and current-interval visibility. They are not a port of
the Android test harness.

The other tests were written against the behavior documented and exercised by
AnkiDroid's `DeckFiltersTest.kt`, `DeckNodeTest.kt`, reviewer flow,
`AnswerTimerTest.kt`, `GestureParserTest.kt`, `GestureProcessorTest.kt`,
`BindingTest.kt`, `MappableBindingTest.kt`, `BindingMap.kt`,
`BindingMapTest.kt`, and applicable `BindingAndroidTest.kt` cases, including
the projected key dispatch behavior in `Binding.kt` and `BindingMap.kt`.
They are not a port of the Android test harness.

The Study Options projection tests were written against
`StudyOptionsViewModelTest.kt` and cover buried-count arithmetic, state precedence,
and Loading accessors. The filtered-deck action tests are source-derived from
`StudyOptionsViewModel.kt` and cover diagnostic distinction, scheduler/refresh
ordering, and failure propagation. They are not a port of the Android test
harness.

The portable review-reminder form state in `lib/src/review_reminder_form_state.dart`
is derived from AnkiDroid's `AddEditReminderDialogViewModel.kt`, `ReviewReminder.kt`,
and `AddEditReminderDialog.kt`, Copyright © 2025 Eric Li
<ericli3690@gmail.com>, licensed `GPL-3.0-or-later` upstream. The host retains
runtime reminder creation and all Android, collection, persistence, scheduling,
and notification behavior.

The scheduled-delivery comparison in `lib/src/review_reminder_delivery.dart` is
derived from `ReviewReminder.kt` and `ReviewReminderTest.kt`, Copyright © 2025
Eric Li <ericli3690@gmail.com>, licensed `GPL-3.0-or-later` upstream. The host
supplies the local clock and timezone and retains reminder persistence,
TimeManager, and Android alarm/notification scheduling. The Dart tests are
source-derived behavior tests, not a port of the Android test harness.

The `ReviewReminderId`, `ReviewReminderIdAllocation`, and
`ReviewReminderCardTriggerThreshold` values in
`lib/src/review_reminder_id.dart` are derived from AnkiDroid's
`ReviewReminder.kt` and `ReviewReminderTest.kt`, Copyright © 2025 Eric Li
<ericli3690@gmail.com>, licensed `GPL-3.0-or-later` upstream. The host supplies
the current next-ID preference and applies the returned increment; preference
access, persistence, runtime reminder creation, and Android behavior remain
host-side. The focused Dart cases are source-derived behavior tests, not a port
of the Android test harness.

The current `ReviewReminder` model in `lib/src/review_reminder.dart` and its
source-compatible nested time/scope string forms are derived from AnkiDroid's
`ReviewReminder.kt` and `ReviewReminderTest.kt`, Copyright © 2025 Eric Li
<ericli3690@gmail.com>, licensed `GPL-3.0-or-later` upstream. The host supplies
the allocated reminder ID and epoch-millisecond timestamps and retains clock,
preference access, Parcelable, persistence, collection access,
and notification scheduling. The focused Dart cases are source-derived behavior
tests, not a port of the Android test harness.

`ReviewReminderGroup` and `List<ReviewReminderGroup>.mergeAll()` in
`lib/src/review_reminder_group.dart` are derived from AnkiDroid's
`ReviewReminderGroup.kt`, Copyright © 2026 Eric Li
<ericli3690@gmail.com>, licensed `GPL-3.0-or-later` upstream. The map wrapper
and merge operations are represented in memory. The current-schema JSON codec
is derived from `ReviewReminder.kt`, Copyright © 2025 Eric Li
<ericli3690@gmail.com>, and the golden fixture in
`ReviewRemindersDatabaseTest.kt`, Copyright © 2025 Eric Li
<ericli3690@gmail.com>; both are licensed `GPL-3.0-or-later` upstream. It
preserves the reminder-ID-keyed map, source field order and names, and the
polymorphic scope discriminator and payload. Deck IDs and timestamps use
`BigInt`; exact JSON number tokenization prevents JavaScript rounding during
decode and preserves decimal-number output during encode. SharedPreferences,
schema/database handling, mutexes/coroutines, scheduling, and Android UI remain
host-side. Value iteration order is not a contract. The focused Dart cases are
source-derived behavior tests, not a port of an Android group test harness.

The schema version values, V1/V2 reminder schemas, current-schema migration
projection, and in-memory step-by-step map migration in
`lib/src/review_reminder_schema_migration.dart` are derived from AnkiDroid's
`ReviewReminderSchema.kt`, `ReviewReminder.kt`, `ReviewRemindersDatabase.kt`,
and `ReviewRemindersDatabaseTest.kt`, Copyright © 2026 Eric Li
<ericli3690@gmail.com> (schema source) and Copyright © 2025 Eric Li
<ericli3690@gmail.com> (migration tests), licensed `GPL-3.0-or-later`
upstream. The Dart migration runner and focused tests are Copyright © 2026 John
Tsui <110079544+JohnXu22786@users.noreply.github.com>, licensed
`GPL-3.0-or-later`. The host supplies each allocated reminder ID and current
epoch-millisecond timestamp. `ReviewReminderSchemaV1MapCodec` and
`ReviewReminderSchemaV2MapCodec` in `lib/src/review_reminder_group.dart` encode
and decode the typed legacy maps with source-compatible decimal keys, value
IDs, scope JSON, strict fields/types, and V1's omitted false default. The Dart
codecs and focused cases in `test/review_reminder_schema_codec_test.dart` are
Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`. Schema
registry/database migration, preference access, persistence, clock access, and
other runtime integration remain host-side. The focused Dart cases are
source-derived behavior tests, not a port of the Android test harness.

- `AnkiDroid/src/main/java/com/ichi2/anki/reviewreminders/ReminderTroubleshootingViewModel.kt` (`refreshChecks()` / `refreshBatteryOptimization()`, pinned AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked `GPL-3.0-or-later` and has no separate copyright line or method-level authorship. Its portable result variants, check values/defaults, summary precedence, battery optimization mapping, and ordered six-read refresh projection are adapted in `lib/src/reminder_troubleshooting_state.dart`. The projection returns a complete value from the supplied current-state snapshot; the host supplies synchronous Android/repository reads and owns publication, ViewModel lifecycle/StateFlow/coroutines, localization, and UI. The pinned `ReminderTroubleshootingViewModelTest.kt` also declares `GPL-3.0-or-later`; it covers individual results and a notification-permission refresh update, but not the full callback order or all-or-nothing behavior when a non-Exception Error escapes. Focused Dart source-derived cases cover those gaps; they are not a port of the Android test harness.

- `AnkiDroid/src/main/java/com/ichi2/anki/dialogs/viewmodel/TtsVoicesViewModel.kt` declares `GPL-3.0-or-later`; its available-voice status precedence and pure filter projection are adapted in `lib/src/tts_voice_filter_projection.dart`, and `playVoice()` / `playTts()` ordered playback decisions and returned-error projection are adapted in `lib/src/tts_voice_playback_effects.dart`. `AnkiDroid/src/main/java/com/ichi2/anki/TtsVoices.kt` supplies the `AndroidTtsVoice.unavailable()` and network-required facts used by the projections; `libanki/src/main/java/com/ichi2/anki/libanki/Tts.kt` supplies the base `TtsVoice` availability contract. Voice enumeration, sorting, Android/platform classes, engine/player, player execution, and playback event delivery are not copied. `TtsVoices.kt` and `Tts.kt` also identify separately licensed Anki backend code, which this Dart slice does not include. The pinned source has no direct `TtsVoicesViewModel` tests; the focused Dart cases are source-derived. The new Dart projection and test are Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`.
- `AnkiDroid/src/main/java/com/ichi2/anki/TtsParser.kt` is pinned at `d9bf072f814a0c37d30a694192593b31ff2df875`; its source has a MissingCopyrightHeader suppression and names no separate copyright holder. Its portable ordered `<tts service="android">` text/voice selection, marker replacement, and body-text fallback are adapted in `lib/src/tts_text_selection.dart`, with focused cases in `test/tts_text_selection_test.dart`. The pinned `TtsParserTest.kt` directly covers fallback and marker replacement; remaining cases are source-derived. The host supplies parsed DOM facts and TTSTag construction; Jsoup parsing/text semantics, protobuf fields, and playback are not included. The root `COPYING` gives the AnkiDroid project license as GNU GPL version 3. The Dart adaptation and focused tests are Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`.
- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/audiorecord/CheckPronunciationViewModel.kt` and `AnkiDroid/src/test/java/com/ichi2/anki/ui/windows/reviewer/audiorecord/CheckPronunciationViewModelTest.kt` both declare `GPL-3.0-or-later` and name no separate copyright holder. The ordered `onPlayOrReplay()` branch/effect projection is adapted in `lib/src/check_pronunciation_playback_plan.dart`; the Dart tests are focused behavior cases, not a copy of the Android test harness. The host retains Flow delivery, coroutine scheduling and Job lifecycle, duration/prepared/completion callbacks, progress sampling, audio player/recorder behavior, file access, and UI.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateNotetype.kt` and its
  `CardTemplateNotetypeTest.kt` are marked `GPL-3.0-or-later` and identify
  Copyright (c) 2020 Mike Hardy <mike@mikehardy.net>. The deterministic pending
  template-change history and ordinal projections are adapted in
  `lib/src/card_template_change_tracking.dart`; focused source-derived cases are
  in `test/card_template_change_tracking_test.dart`. The Dart adaptation and new
  tests are Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`. Only the
  add/delete tracking algorithms are represented. Java `Serializable`, Android
  Bundle/Parcelable behavior, NotetypeJson mutation, temporary-file persistence,
  logging, CollectionManager/Rust backend operations, undoable database writes,
  and editor UI remain host-side and are not reimplemented here.

- `AnkiDroid/src/main/java/com/ichi2/anki/reviewreminders/ReminderLogTree.kt` and `common/src/main/java/com/ichi2/anki/common/utils/ext/ByteArray.kt` are Copyright © 2026 Eric Li <ericli3690@gmail.com> and marked `GPL-3.0-or-later` upstream. The exact reminder log prefix/header, level and line projection, newline search, and trim projection are adapted in `lib/src/reminder_log_projection.dart`; focused source-reference cases are in `test/reminder_log_projection_test.dart`. The implementation accepts a host-formatted timestamp and host grapheme ellipsizer. Timber routing, Android logging, coroutine scheduling, log-file IO/rotation, atomic rename, and error handling remain host-side. The supporting `StringUtils.kt` source is also GPL-3.0-or-later; its Unicode grapheme behavior is delegated to the host. The pinned direct tests are `ReminderLogTreeTest.kt` and `ByteArrayTest.kt`.

The scope-to-SharedPreferences-key projection in
`lib/src/review_reminder_scope_storage_key.dart` and focused cases in
`test/review_reminder_scope_storage_key_test.dart` are derived from AnkiDroid's
`ReviewRemindersDatabase.kt` and `ReviewRemindersDatabaseTest.kt`, Copyright © 2025 Eric Li
<ericli3690@gmail.com>, licensed `GPL-3.0-or-later`. The host retains
SharedPreferences access and reminder persistence. The focused Dart cases are
source-derived behavior tests, not a port of the Android test harness.

The notification refresh decision in `lib/src/review_reminder_refresh_decision.dart`
and its focused cases are derived from AnkiDroid's `ReviewRemindersDatabase.kt`,
`ReviewReminder.kt`, and `ReviewRemindersDatabaseTest.kt`, Copyright © 2025 Eric
Li <ericli3690@gmail.com>, licensed `GPL-3.0-or-later`. The host supplies local
check time and a separately sampled update timestamp and retains database
lookup, locking, serialization, editor/persistence execution, logging,
coroutines, scheduling, alarms, and UI behavior. The focused Dart cases are
source-derived behavior tests, not a port of the Android test harness.

`StoredReviewReminderGroup` in `lib/src/review_reminder_stored_group.dart` and
its focused cases in `test/stored_review_reminder_group_test.dart` are derived
from AnkiDroid's `ReviewRemindersDatabase.kt` and
`ReviewRemindersDatabaseTest.kt`, Copyright © 2025 Eric Li
<ericli3690@gmail.com>, licensed `GPL-3.0-or-later`. The host retains storage,
schema migration, and recovery behavior.
The Dart adaptation and focused tests are Copyright © 2026 John Tsui and marked
`GPL-3.0-or-later`.

- `AnkiDroid/src/main/java/com/ichi2/anki/ui/windows/reviewer/ReviewerViewModel.kt`
  (pinned at `d9bf072f814a0c37d30a694192593b31ff2df875`) is marked
  `GPL-3.0-or-later` and names no separate copyright holder. Its
  `showAnswerInternal()` effect order is adapted in
  `lib/src/reviewer_show_answer_effects.dart`, with source-derived cases in
  `test/reviewer_show_answer_effects_test.dart`. The host retains deferred and
  coroutine execution, scheduler/deck/config reads, media playback, timer
  operation, StateFlow/lifecycle, and UI.

- The same pinned `ReviewerViewModel.kt:665–679` source's `onEditedTags()`
  callback sequence is adapted in
  `lib/src/reviewer_edited_tags_operation.dart`, with source-derived cases in
  `test/reviewer_edited_tags_operation_test.dart`. The adapter preserves the
  equality early return, ordered card/note/tag reads, tag-string write, and
  subsequent undoable update request. The host retains Collection, Note,
  mutation, undo, logging, and coroutine behavior. The upstream file declares
  `GPL-3.0-or-later` and names no separate copyright holder; Dart changes are
  Copyright © 2026 John Tsui and carry the same license.

The host-callback projection in
`lib/src/card_template_fragment_get_current_card_template_index.dart` and its
focused cases in
`test/card_template_fragment_get_current_card_template_index_test.dart` are
derived from `CardTemplateFragment.getCurrentCardTemplateIndex()` in
AnkiDroid's `CardTemplateEditor.kt` at lines 1383–1386, pinned to
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source file is marked
`GPL-3.0-or-later` and its file-level SPDX header credits Timothy Rae (2014)
and Mike Hardy (2018); no method-specific authorship is asserted. Android
Fragment, Bundle, and the key constant remain host-side. The Dart adaptation
and focused tests are Copyright © 2026 John Tsui and marked
`GPL-3.0-or-later`. Root `COPYING` is unchanged.

- `AnkiDroid/src/main/java/com/ichi2/anki/CardTemplateEditor.kt:270–291`
  (`CardTemplateEditor.setupEdgeToEdge`) is marked `GPL-3.0-or-later` and its
  file-level SPDX header credits Copyright © 2014 Timothy Rae and © 2018 Mike
  Hardy; no method-specific authorship is asserted. Its ordered edge-to-edge
  enablement and lazy inset-listener orchestration are adapted in
  `lib/src/card_template_editor_edge_to_edge.dart`, with focused source-derived
  cases in `test/card_template_editor_edge_to_edge_test.dart`. The host retains
  Android windows, insets and masks, bindings, resource IDs, and view padding
  operations. No direct test for `setupEdgeToEdge()` was found in the pinned
  `CardTemplateEditorTest.kt`. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/ViewerRefresh.kt:1–27`
  (`ViewerRefresh` and `ViewerRefresh.updateState`, pinned AnkiDroid 2.25.3
  commit `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later` and no separate copyright line;
  no method-specific authorship is asserted. The value and accumulated refresh
  flag update are adapted in `lib/src/viewer_refresh.dart`, with focused
  source-derived cases in `test/viewer_refresh_test.dart`. The pinned
  `AbstractFlashcardViewerCommandTest.kt` constructs a full refresh value and
  checks lifecycle consumption but does not directly test `updateState`. The
  host retains generated `OpChanges` field extraction, Activity/View lifecycle,
  deferred refresh storage and consumption, and collection-backed rendering.
  The Dart adaptation and focused tests are Copyright © 2026 John Tsui and
  marked `GPL-3.0-or-later`. Root `COPYING` is unchanged.


- `AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/MathJaxFormat.kt`
  (`MathJaxFormat.BLOCK`, `CHEMISTRY`, and `toTextWrapper()`) and
  `AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/Toolbar.kt:418–462`
  (`Toolbar.TextWrapper.format()` / `Toolbar.StringFormat`), pinned to AnkiDroid
  2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`, declare
  `SPDX-License-Identifier: GPL-3.0-or-later` and have no separate copyright
  line; no method-specific authorship is asserted. The exact wrapper strings,
  empty/nonempty selection indices, mutable `result` field, and Kotlin
  data-class value behavior and string form are adapted in
  `lib/src/math_jax_format.dart`. The two direct pinned
  nonempty output-string cases from
  `AnkiDroid/src/test/java/com/ichi2/anki/noteeditor/MathJaxFormatTest.kt` are
  covered distinctly from source-derived empty-input, selection, UTF-16 length,
  and mutable-value cases in `test/math_jax_format_test.dart`. Android localized
  label lookup, toolbar/editor insertion, selection application, cursor, and
  Activity lifecycle remain host-side. The Dart adaptation and focused tests are
  Copyright © 2026 John Tsui and marked `GPL-3.0-or-later`. Root `COPYING`
  remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/model/WhiteboardPenColor.kt`
  (pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later` and has no separate copyright
  line. Its nullable light/dark color fields, theme-selected preference, and
  fresh null-valued default getter are adapted in
  `lib/src/whiteboard_pen_color.dart`; `test/whiteboard_pen_color_test.dart`
  covers the source-derived contract. The pinned
  `AnkiDroid/src/test/java/com/ichi2/anki/ReviewerNoParamTest.kt` exercises
  persisted light/dark pen-color behavior but has no dedicated test for this
  ordinary class. Android theme lookup, Reviewer integration, MetaDB persistence,
  drawing, and UI remain host-side. The Dart adaptation and test are Copyright
  © 2026 John Tsui and marked `GPL-3.0-or-later`. Root `COPYING` remains
  byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/model/ResultType.kt` (`ResultType`,
  pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later` and has no separate copyright
  line. Its String-backed equality, Kotlin/JVM UTF-16 String hash with signed
  32-bit overflow, and verbatim `toString()` are adapted in
  `lib/src/result_type.dart`, with shared hashing in
  `lib/src/kotlin_string_hash_code.dart`; cases are in
  `test/result_type_test.dart`. The pinned source has no dedicated direct test.
  `AdvancedSearchFieldsTab.kt` uses the values as option-map keys,
  `AdvancedSearchFragment.kt` routes the returned key, and
  `FieldSelectionDialog.kt` carries it with the result. Android Parcelable
  encoding, FragmentManager/Bundle transport, dialogs, UI, and lifecycle remain
  host-side. The Dart adaptation and tests are Copyright © 2026 John Tsui and
  marked `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/browser/search/AdvancedSearchFieldsTab.kt`
  (`options` and `FieldSearch.buildSearchString`, pinned AnkiDroid 2.25.3
  commit `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `GPL-3.0-or-later` and has no separate copyright line. The five ordered
  field-search options, exact titles/examples, field-text projections, and
  global `!!BEFORE!!`/`!!AFTER!!` replacement behavior are adapted in
  `lib/src/advanced_search_fields.dart`; source-derived cases are in
  `test/advanced_search_fields_test.dart`. The source carries `@NeedsTest` and
  no direct test for `AdvancedSearchFieldsTab` was found. Generated SearchNode
  and protobuf construction, `Collection.buildSearchString()` and Rust backend
  query behavior, field selection UI, localization, and Fragment lifecycle
  remain host-side. The Dart adaptation and tests are Copyright © 2026 John
  Tsui and marked `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/CharSequence.kt` (`<C :
  CharSequence> C?.ifNullOrEmpty(defaultValue: () -> C)`, pinned to AnkiDroid
  2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later` and has no separate copyright
  line. Its null/empty fallback, lazy callback behavior, and value identity are
  adapted for opaque generic host values in
  `lib/src/char_sequence_if_null_or_empty.dart`, with focused source-derived
  cases in `test/char_sequence_if_null_or_empty_test.dart`. The Dart adapter
  receives the host's emptiness callback and leaves Kotlin `CharSequence`
  subtypes host-side. The Dart adaptation and tests are Copyright © 2026 John
  Tsui and marked `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

## String search normalization

`normalizeForSearch()` in `lib/src/string_normalization.dart` adapts
`String.normalizeForSearch()` from AnkiDroid 2.25.3
(`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/String.kt`, commit
`d9bf072f814a0c37d30a694192593b31ff2df875`), Copyright © 2024 Ashish Yadav
and marked `GPL-3.0-or-later`. The direct upstream cases are in
`AnkiDroid/src/test/java/com/ichi2/anki/browser/StringNormalizationTest.kt`,
Copyright © 2025 Ashish Yadav. The Dart adaptation and its focused source-derived
tests are Copyright © 2026 John Tsui under `GPL-3.0-or-later`; the source and
test attributions remain recorded here and in the Dart source.

The pinned JVM code calls `java.text.Normalizer` and delegates NFD data to its
runtime. The Dart adaptation pins `unorm_dart` 0.3.3 (published 2026-10-04;
archive SHA-256 `b4f4d2aff27d65a5fc37f400d4c09e55d7535359315acbe3b895a9add4de3a23`),
which advertises Unicode 18.0.0 normalization data. It performs canonical NFD,
then removes one or more code points only from U+0300..U+036F. Other marks are
preserved. Results may differ from JVM runtimes using another Unicode version;
this port makes no claim to match their version-specific additions. The
dependency's MIT permission notice is retained verbatim in
`LICENSES/unorm_dart-MIT.txt`; its Unicode normalization data is covered by the
Unicode License V3 notice in `LICENSES/Unicode-License-V3.txt`.

`lib/src/libanki_utils_fields.dart` uses `crypto` 3.0.7 for SHA-1 in
`Utils.checksum`. The dependency is Copyright © 2015 the Dart project authors
and distributed under the BSD 3-Clause license; its license notice is retained
verbatim in `LICENSES/crypto-BSD-3-Clause.txt`.

- `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Config.kt`
  (`Config.ignoreAccentsInSearch`, pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) declares
  `SPDX-License-Identifier: GPL-3.0-or-later` and has no separate copyright
  line. The getter/setter forward the exact generated key
  `ConfigKey.Bool.IGNORE_ACCENTS_IN_SEARCH`; the Dart callback adapter is in
  `lib/src/ignore_accents_in_search_config.dart`, with focused cases in
  `test/config_ignore_accents_in_search_test.dart`. The pinned
  `AnkiDroid/src/test/java/com/ichi2/anki/utils/ext/ConfigTest.kt` tests
  accent-insensitive search integration, but does not isolate fixed-key
  forwarding. Generated keys, Config storage, and search execution remain
  host-side. The Dart adaptation and tests are Copyright © 2026 John Tsui and
  marked `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

`lib/src/collection_card_state_customizer.dart` and
`test/collection_card_state_customizer_test.dart` adapt
`Collection.cardStateCustomizer` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Collection.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter
forwards the host token for `ConfigKey.String.CARD_STATE_CUSTOMIZER` once to the
Config getter or setter, preserves the exact String, and propagates callback
exceptions unchanged. Generated Config keys, persistence, and JavaScript
execution remain host-side. The pinned `StudyScreenRepositoryCollectionTest.kt`
exercises setting reads and writes through the integration path; focused Dart
cases are source-derived adapter checks. `Collection.kt` declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/view_property_animator_duration.dart` and
`test/view_property_animator_duration_test.dart` adapt
`ViewPropertyAnimator.setDuration(duration)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/ViewPropertyAnimator.kt:9`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The host converts its opaque Kotlin
`Duration` token using the exact `toLong(DurationUnit.MILLISECONDS)` semantics
and provides the Android animator setter. The Dart adapter performs one
conversion before one setter call, forwards the exact milliseconds, returns
the identical animator token, and propagates either failure unchanged. Android
`ViewPropertyAnimator` and Kotlin duration representation remain host-side;
Dart `Duration` is not asserted to be equivalent. No direct pinned test was
found. The Kotlin source declares `SPDX-License-Identifier:
GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/fragment_window.dart` and `test/fragment_window_test.dart` adapt the
`Fragment.window` property from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Fragment.kt:29–31`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. They
preserve one `requireActivity()` call before one window read on that same
Activity and return the identical opaque Window token. Callback failures
propagate unchanged and stop subsequent reads. Android Fragment,
FragmentActivity, and Window remain host-side. No direct pinned test was found;
the focused Dart cases are source-derived. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/collection_get_card_or_null.dart` and
`test/collection_get_card_or_null_test.dart` adapt
`Collection.getCardOrNull(id)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Collection.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
projection invokes the host `getCard` callback exactly once with the supplied
ID, returns the identical card on success, and catches every thrown Dart
`Object` to return null, matching Kotlin `runCatching`. The Anki collection,
card, and ID types remain host-side. No direct pinned test was found for this
extension; focused cases are source-derived. `Collection.kt` declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/collection_build_search_string.dart` and
`test/collection_build_search_string_test.dart` adapt the wrapper orchestration
in `buildSearchString()` and `groupSearches()` from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:924–1008`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter
validates all mixed String/opaque SearchNode entries through the host predicate
before constructing nodes, converts String terms once in order, preserves node
identity, skips grouping and joiner conversion for a single node, and invokes
the supplied joiner converter/group builder once for multiple nodes. The exact
resulting node is passed once to the host backend string builder; results and
failures propagate unchanged. Generated SearchNode, joiner, backend string
builder, search grammar/parsing/validation, serialization, and execution remain
host-side; no Rust backend code is included. No direct pinned tests were found
for these Collection wrapper methods; focused Dart cases are source-derived.
`Collection.kt` declares `GPL-3.0-or-later` and has no separate copyright line;
the Dart adaptation and tests are Copyright © 2026 John Tsui under that license.
Root `COPYING` remains byte-identical.

`lib/src/collection_join_searches.dart` and
`test/collection_join_searches_test.dart` adapt
`Collection.joinSearches(existingNode, additionalNode, operator)` from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1024–1039`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The operator is converted before
the host callback receives the exact existing and additional SearchNode objects
in their named roles; the exact backend string and conversion/backend failures
propagate unchanged. Generated SearchNode/separator values and Rust/backend
query joining, parsing, validation, and execution remain host-side. No direct
pinned test was found, so the focused Dart cases are source-derived. The Kotlin
source declares `GPL-3.0-or-later` and has no separate copyright line; the Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

`lib/src/collection_set_wants_abort.dart` and
`test/collection_set_wants_abort_test.dart` adapt only the deprecated no-argument
`Collection.setWantsAbort()` forwarding wrapper and `set_wants_abort` alias from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1280–1284`, pinned
to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
adapter invokes the host abort callback once, returns void, and propagates
callback failures unchanged. Abort behavior remains host-side. No direct pinned
wrapper test was found; focused Dart cases cover callback count, its void
function signature, and exception identity. `Collection.kt` declares
`GPL-3.0-or-later` and carries source copyrights for Norbert Nagold (2011),
Kostas Spyropoulos (2012), and Ankitects Pty Ltd (2022). It separately notes
incorporated AGPL-licensed browser.py code; this adaptation contains only the
GPL wrapper and no browser implementation. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

`lib/src/collection_set_wants_abort_raw.dart` and
`test/collection_set_wants_abort_raw_test.dart` adapt only the raw-byte
forwarding wrapper `Collection.setWantsAbortRaw(input)` from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1287`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter forwards the exact
`Uint8List` once, returns the callback's exact result, and propagates callback
failures unchanged. Abort behavior, serialization, Collection, and the backend
protocol remain host-side. The source caller is
`AnkiDroid/src/main/java/com/ichi2/anki/pages/PostRequestHandler.kt:105`. No
direct pinned wrapper test was found, so the focused Dart tests are
source-derived. `Collection.kt` declares `GPL-3.0-or-later` and carries source
copyrights for Norbert Nagold (2011), Kostas Spyropoulos (2012), and Ankitects
Pty Ltd (2022). It separately notes incorporated AGPL-licensed browser.py
code; this port adapts only the GPL forwarding wrapper and includes no
browser.py implementation. The Dart adaptation and tests are Copyright © 2026
John Tsui under the same license. Root `COPYING` remains byte-identical.

`lib/src/collection_replace_search_node.dart` and
`test/collection_replace_search_node_test.dart` adapt only the forwarding
wrapper `Collection.replaceInSearchNode(existingNode, replacementNode)` from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1038–1047`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The host callback receives the exact
existing and replacement SearchNode objects once in their named roles; the
adapter returns its exact String and propagates failures unchanged. Generated
SearchNode behavior, replacement semantics, and the backend remain host-owned;
no AGPL search/query implementation or source text is included. No direct
pinned wrapper test was found, so the focused Dart tests are source-derived
adapter contract tests. `Collection.kt` declares `GPL-3.0-or-later` and carries
source copyrights for Norbert Nagold (2011), Kostas Spyropoulos (2012), and
Ankitects Pty Ltd (2022). The Dart adaptation and tests are Copyright © 2026
John Tsui under the same license. Root `COPYING` remains byte-identical.

`lib/src/saved_state_handle.dart` and `test/saved_state_handle_test.dart` adapt
`require(key)` and `getLongOrNull(key)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/SavedStateHandle.kt`, pinned
to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
host getter is called once for required values; null throws `StateError` with
the source message. Nullable Long lookup checks presence once and casts only a
present getter result to `int?`. Callback failures propagate unchanged, and
host generic type checks, Android SavedStateHandle, and lifecycle remain
host-side. The pinned Kotlin source declares `GPL-3.0-or-later` and has no
separate copyright line. No direct pinned tests were found; the Dart cases are
source-derived. The adaptation and tests are Copyright © 2026 John Tsui under
`GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

`lib/src/view_is_touch_within_bounds.dart` and
`test/view_is_touch_within_bounds_test.dart` adapt
`View.isTouchWithinBounds(event)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/View.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The projection
preserves Float32 translation, Kotlin `Float.toInt()` truncation and NaN/Int32
saturation, and the Android half-open `Rect.contains()` bounds check. Android
`View`, `MotionEvent`, `Rect`, and `getDrawingRect()` access remain host-side; no other
View extension is included. No direct pinned test for this extension was
found; the focused cases are source-derived. The upstream source header
credits Copyright (c) 2025 Danilo Mendes and has no file-level SPDX identifier;
the repository is distributed under `GPL-3.0-or-later`. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/bitmap_drawable_to_base64_png.dart` and
`test/bitmap_drawable_to_base64_png_test.dart` adapt
`BitmapDrawable.toBase64Png()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/BitmapDrawable.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The projection creates and closes
one host output stream, requests PNG compression at quality `100`, ignores the
Boolean compression result, snapshots bytes once, and forwards the identical
byte array and `Base64.DEFAULT` flag to the host encoder. Android bitmap and
drawable types, PNG implementation, byte stream implementation, Base64
behavior, and WebView use remain host-side. No direct pinned test for this
extension was found; the focused Dart tests are source-derived. The Kotlin file
has a full GPL version 3-or-later notice and Copyright © 2024 Ashish Yadav
<mailtoashish693@gmail.com>. The Dart adaptation and tests are Copyright © 2026
John Tsui under `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

`lib/src/context_using_styled_attributes.dart` and
`test/context_using_styled_attributes_test.dart` adapt
`Context.usingStyledAttributes()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Context.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The projection preserves one host
acquisition, one block call on the identical opaque `TypedArray` token, and one
recycle only after successful block return; acquisition, block, and recycle
failures stop subsequent work and propagate unchanged. Android context,
attribute, typed-array access, and acquisition remain host-side. No direct
pinned test for the helper was found; focused Dart tests are source-derived.
The Kotlin source declares `GPL-3.0-or-later` and contains no file-level
copyright line. The Dart adaptation and tests are Copyright © 2026 John Tsui
under `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

`lib/src/linear_layout_manager_visible_positions.dart` and
`test/linear_layout_manager_visible_positions_test.dart` adapt
`LinearLayoutManager.visibleItemPositions` and `positionIsVisible()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/LinearLayoutManager.kt`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter preserves first-then-last
query order, maps either `NO_POSITION` result to an empty range, and retains
inclusive and reversed-range membership behavior. Android layout-manager and
RecyclerView APIs remain host-side. No direct pinned test for the extension
was found; focused Dart tests are source-derived. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/menu_item_set_icon_res.dart` and
`test/menu_item_set_icon_res_test.dart` adapt
`MenuItem.setIconRes(context, resId)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/MenuItem.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
callback projection preserves one host drawable lookup, null short-circuit,
mutation followed by layout-direction lookup and application, and final icon
setting with the exact mutated drawable token. Android Context, menu item,
resource, and drawable APIs remain host-side; callback failures propagate
unchanged and stop subsequent calls. No direct pinned test for this extension
was found; focused Dart tests are source-derived. The Kotlin source declares
`GPL-3.0-or-later` and contains no separate copyright line. The Dart adaptation
and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/fragment_manager_remove_fragment.dart` and
`test/fragment_manager_remove_fragment_test.dart` adapt
`removeFragmentFromContainer()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/FragmentManager.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The Dart helper preserves the
source lookup, null failure message, transaction/remove/commit order, Unit
result, and callback failure propagation. Android FragmentManager, Fragment,
FragmentTransaction, lifecycle, and commit effects remain host-side. The pinned
Kotlin source declares `GPL-3.0-or-later` and contains no separate copyright
line. The Dart adaptation and focused source-derived tests are Copyright © 2026
John Tsui under the same license. Root `COPYING` remains byte-identical.

`lib/src/view_set_background_tint.dart` and
`test/view_set_background_tint_test.dart` adapt `View.setBackgroundTint(color,
alpha)` from `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/View.kt`, pinned
to AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
Dart projection preserves Float32 multiplication and Kotlin `Float.toInt()`
truncation, NaN, and Int32 saturation semantics, does not clamp alpha, and
preserves the source host call order and failure behavior. MaterialColors,
Android ColorStateList/View, and tint state remain host-side. No direct pinned
test for this extension was found; the Dart cases are source-derived. The
Kotlin source header attributes Copyright (c) 2025 Danilo Mendes and has no
file-level SPDX identifier; AnkiDroid is distributed under
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

`lib/src/view_on_global_layout.dart` and
`test/view_on_global_layout_test.dart` adapt `View.onGlobalLayout(lifecycleOwner,
action)` from `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/View.kt`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter preserves the destroyed
early return, one lifecycle-state read, listener-before-lifecycle registration,
and the deferred destroy callback's lookup of the current view-tree observer.
It checks observer liveness once and removes the identical listener only when
alive; callback failures propagate and stop later operations. Android View,
ViewTreeObserver, and lifecycle types remain host-side. The Kotlin source header
credits Copyright (c) 2025 Danilo Mendes and contains no file-level SPDX
identifier; AnkiDroid is distributed under `GPL-3.0-or-later`. No direct pinned
test for this extension was found; focused Dart cases are source-derived. The
Dart adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

`lib/src/tab_layout_do_on_tab_selected.dart` and
`test/tab_layout_do_on_tab_selected_test.dart` adapt
`TabLayout.doOnTabSelected(action)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/TabLayout.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter
registers and returns the same listener object, invokes the action only for
selection with the same opaque tab token, and leaves unselected and reselected
callbacks empty. Registration and selection failures propagate unchanged;
Android Material APIs remain host-side. No direct pinned test was found; the
focused Dart cases are source-derived. The Kotlin source header credits
Copyright (c) 2025 Rakshita Chauhan and declares `GPL-3.0-or-later`. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

`lib/src/fragment_activity_dismiss_all_dialog_fragments.dart` and
`test/fragment_activity_dismiss_all_dialog_fragments_test.dart` adapt
`FragmentActivity.dismissAllDialogFragments()` and `DIALOG_FRAGMENT_TAG` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/FragmentActivity.kt`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. They preserve the one-time saved
state check, saved-state no-op, exact `dialog` tag and inclusive flag `1`,
callback order, and failure propagation. Android FragmentActivity and
FragmentManager remain host-side. The pinned Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/fragment_activity_show_dialog_fragment.dart` and
`test/fragment_activity_show_dialog_fragment_test.dart` adapt
`FragmentActivity.showDialogFragment(newFragment)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/FragmentActivity.kt:28–32`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. They preserve one UI-thread
scheduler call, deferred current-manager lookup, exact manager/fragment token
forwarding, source order, and failure propagation. Android FragmentActivity,
FragmentManager, DialogFragment, and display implementation stay host-side. No
direct pinned test was found. The Kotlin source declares `GPL-3.0-or-later` and
has no separate copyright line. The Dart adaptation and tests are Copyright ©
2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

`lib/src/menu_host_add_prepare_menu_provider.dart` and
`test/menu_host_add_prepare_menu_provider_test.dart` adapt
`MenuHost.addPrepareMenuProvider(onPrepare)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/MenuHost.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. They preserve
single provider construction and registration, the no-op create callback,
prepare forwarding with the same menu token, false item selection, and callback
failure propagation. Android menu/provider APIs stay host-side. The pinned
Kotlin source declares `GPL-3.0-or-later` and has no separate copyright line.
The Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

`lib/src/fragment_activity_on_all_fragments_loaded.dart` and
`test/fragment_activity_on_all_fragments_loaded_test.dart` adapt
`FragmentActivity.onAllFragmentsLoaded(block)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/FragmentActivity.kt:48–73`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. They preserve the manager lookup
before callback creation, one recursive registration, super-before-predicate
ordering, current-manager view checks, false-check retention, block/finally
unregistration with identical callback identity, and repeated-event behavior.
Android fragment and lifecycle types remain host-side. No direct pinned test
was found. The Kotlin source declares `GPL-3.0-or-later` and has no separate
copyright line. The Dart adaptation and tests are Copyright © 2026 John Tsui
under the same license. Root `COPYING` remains byte-identical.

`lib/src/fragment_activity_set_fragment_result_listener.dart` and
`test/fragment_activity_set_fragment_result_listener_test.dart` adapt
`FragmentActivity.setFragmentResultListener(requestKey, listener)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/FragmentResult.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. They
preserve one support FragmentManager lookup and forward the exact request key,
activity lifecycle-owner token, and listener in source order. Host callback
failures propagate unchanged. Android fragment-result delivery and lifecycle
remain host-side. No direct pinned test was found; the focused Dart cases are
source-derived. The Kotlin source declares `GPL-3.0-or-later` and Copyright
© 2025 lukstbit <52494258+lukstbit@users.noreply.github.com>. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

`lib/src/fragment_on_window_focus_changed.dart` and
`test/fragment_on_window_focus_changed_test.dart` adapt
`Fragment.onWindowFocusChanged(action)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Fragment.kt:56–69`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. They preserve
listener creation and registration order, the exact action/listener tokens,
late lookup of the current view and nullable observer, null short-circuits,
one liveness read, and removal only for a live observer. Setup and callback
failures propagate and stop later operations; there is no rollback of an
already registered focus listener. Android view-tree and lifecycle APIs remain
host-side. No direct pinned test was found. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/fragment_is_compact_width.dart` and
`test/fragment_is_compact_width_test.dart` adapt `Fragment.isCompactWidth` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Fragment.kt:26–47`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
projection reads the host Fragment's `screenWidthDp` once and returns whether
it is strictly less than 600. The required callback represents
`requireContext().resources.configuration.screenWidthDp`; callback failures
propagate unchanged. Android Fragment, Context, Resources, Configuration, and
lifecycle remain host-side. No direct pinned test was found. The Kotlin source
declares `GPL-3.0-or-later` and has no separate copyright line. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

`lib/src/fragment_show_dialog_fragment.dart` and
`test/fragment_show_dialog_fragment_test.dart` adapt
`Fragment.showDialogFragment(newFragment)` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Fragment.kt:27`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. They
preserve one `requireActivity()` call before scheduling, capture that same
Activity for the scheduler and deferred manager lookup, and forward the
identical dialog token through the already-adapted Activity helper. Host
callbacks and failures remain host-controlled. Android fragment, activity,
manager, dialog, lifecycle, and display classes stay host-side. No direct pinned
test was found. The Kotlin source declares `GPL-3.0-or-later` and has no
separate copyright line. The Dart adaptation and tests are Copyright © 2026
John Tsui under the same license. Root `COPYING` remains byte-identical.

`lib/src/fragment_shared_prefs.dart` and
`test/fragment_shared_prefs_test.dart` adapt `Fragment.sharedPrefs()` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Fragment.kt:17`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. They
preserve one `requireContext()` call before one `Context.sharedPrefs()` call,
forward the exact Context token, return the exact SharedPreferences token, and
propagate either callback's failures unchanged. Android Fragment, Context,
SharedPreferences, and the shared preference implementation remain host-side.
No direct pinned test was found; the focused Dart cases are source-derived. The
Kotlin source declares `GPL-3.0-or-later` and has no separate copyright line.
The Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

`lib/src/fragment_package_manager.dart` and
`test/fragment_package_manager_test.dart` adapt the `Fragment.packageManager`
property from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/Fragment.kt:19–20`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. They
preserve one `requireContext()` call before one read of that Context's
`packageManager` property, return the identical opaque PackageManager token,
and propagate callback failures unchanged in source order. Android Fragment,
Context, PackageManager, and their concrete implementations remain host-side.
No direct pinned test was found; the focused Dart cases are source-derived. The
Kotlin source declares `GPL-3.0-or-later` and has no separate copyright line.
The Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

`lib/src/bottom_sheet_dialog_fragment_behavior.dart` and
`test/bottom_sheet_dialog_fragment_behavior_test.dart` adapt
`BottomSheetDialogFragment.behavior` from
`AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/BottomSheetDialogFragment.kt:8–13`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter forwards the host's
exact `com.google.android.material.R.id.design_bottom_sheet` resource ID,
preserves the ordered dialog lookup, Kotlin `!!` null failure, identical view
forwarding, and callback failure propagation. Android dialog, view, resource,
and Material behavior implementations remain host-side. No direct pinned test
was found. The Kotlin source declares `SPDX-License-Identifier:
GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

`lib/src/text_view_set_compound_drawables_relative_with_intrinsic_bounds.dart`
and `test/text_view_set_compound_drawables_relative_with_intrinsic_bounds_test.dart`
adapt
`TextView.setCompoundDrawablesRelativeWithIntrinsicBoundsKt(start, top, end, bottom)`
from `AnkiDroid/src/main/java/com/ichi2/anki/utils/ext/TextView.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter
forwards the four drawable resource IDs in start/top/end/bottom order, with
omitted IDs defaulting to zero, and propagates host callback failures. Android
TextView behavior and resource resolution remain host-side. No direct pinned
test for the extension was found; the focused Dart cases are source-derived.
The Kotlin source declares `GPL-3.0-or-later` and contains no separate
copyright line. The Dart adaptation and tests are Copyright © 2026 John Tsui
under the same license. Root `COPYING` remains byte-identical.

## Note Editor image-intent detection

`lib/src/note_editor_intent_launched_with_image.dart` and
`test/note_editor_intent_launched_with_image_test.dart` adapt
`NoteEditorFragment.Companion.intentLaunchedWithImage(intent)` from
`AnkiDroid/src/main/java/com/ichi2/anki/NoteEditorFragment.kt:2764–2770`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter preserves the exact
SEND/VIEW action check and conditional second action read, invalid-view gate,
nullable MIME lookup, and case-sensitive `image/` prefix test. Android Intent,
invalid-view policy, and MIME resolution remain host-side through callbacks;
callback failures propagate unchanged. No direct pinned test for this method
was found; focused Dart cases are source-derived. The Kotlin source declares
`GPL-3.0-or-later` and carries file-level Copyright (c) 2012 Norbert Nagold and
(c) 2014 Timothy Rae; those names refer to the Kotlin source, not authorship of
the Dart adaptation. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## Launcher destination Intent

`lib/src/launcher_destination_to_intent.dart` and
`test/launcher_destination_to_intent_test.dart` adapt
`LauncherDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/LauncherDestination.kt:9–14`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter creates one host
Intent with the exact context and target token, sets the host-supplied main
action, adds the host-supplied launcher category, and returns that same Intent.
Callback failures propagate unchanged and stop later operations. The adapter
does not add flags or resolve or change the component; Android IntentHandler,
action/category constants and semantics, and launcher handling remain
host-side. No direct pinned test for this method was found; focused source-derived cases cover callback order, exact token
forwarding, identity, single invocation, and callback failures. The Kotlin
source declares `GPL-3.0-or-later` and has no separate source copyright line.
The Dart adaptation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

## Review deck destination Intent

`lib/src/review_deck_destination.dart` and
`test/review_deck_destination_test.dart` adapt the `CurrentDeck` singleton and
`ExternalLaunch(deckId)` variant from
`anki-common/src/main/kotlin/com/ichi2/anki/common/destinations/ReviewDeckDestination.kt:10–26`,
and `toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/ReviewDeckDestination.kt:11–19`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The current-deck branch delegates
to the host `Reviewer.getIntent`; the external branch constructs its host Intent,
sets VIEW, writes the exact deck ID, and returns that Intent. Callback failures
propagate unchanged and stop later operations. Reviewer screen/preferences,
Activity selection, Context, and Android Intent behavior remain host-side. Both
Kotlin files declare `GPL-3.0-or-later` and have no separate copyright line;
that provenance identifies the Kotlin sources and not the Dart author. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

## Browser destination Intent

`lib/src/browser_destination.dart` and `test/browser_destination_test.dart`
adapt all four `BrowserDestination` variants from
`anki-common/src/main/kotlin/com/ichi2/anki/common/destinations/BrowserDestination.kt:8–35`
and `toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/browser/BrowserDestination.kt:10–27`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. Each projection creates one
host `CardBrowser` Intent and preserves exact source extra order: no extras for
`Open`, deck ID for `ToDeck`, deck then card IDs for `ScrollToCard`, and query
then all-decks Boolean for `Search`. Values, including empty queries and zero
or negative IDs, pass through unchanged; callback failures stop subsequent
writes. Android Context, Intent, Activity target, extra keys and semantics
remain host-side. Both Kotlin sources declare `GPL-3.0-or-later` and have no
separate copyright line. The Dart adaptation and tests are Copyright © 2026
John Tsui under the same license. Root `COPYING` remains byte-identical.


## Schedule Reminders destination

`lib/src/schedule_reminders_destination.dart` and
`test/schedule_reminders_destination_test.dart` adapt
`ScheduleRemindersDestination.toIntent(context)` from
`AnkiDroid/src/main/java/com/ichi2/anki/reviewreminders/ScheduleRemindersDestination.kt:19–25`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The destination retains the
supplied deck ID unchanged and creates a fresh existing
`DeckSpecificReminderScope` for each projection call, passing it with the exact
context to the host Intent builder and returning that exact callback result.
Host callback failures propagate unchanged. `ScheduleRemindersFragment.getIntent`,
Context, Android Intent/Parcelable extras, activity, fragment, and reminder
behavior remain host-side. The Kotlin source declares `GPL-3.0-or-later` and
Copyright (c) 2025 Eric Li; this identifies the Kotlin source and does not
attribute the Dart adaptation to him. The Dart implementation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical. No direct pinned test for this class was found; focused
source-derived cases cover unchanged deck IDs, fresh scope construction, exact
context and scope forwarding, single host invocation, result identity, and
callback failure propagation.

## `List<T>.indexOfOrNull(predicate)`

`lib/src/list_index_of_or_null.dart` and
`test/list_index_of_or_null_test.dart` adapt the predicate overload of
`List<T>.indexOfOrNull(block)` from
`common/src/main/java/com/ichi2/anki/common/utils/ext/List.kt:18–21`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
implementation visits values in order, stops after the first match, returns
null for a miss or empty list, and propagates predicate failures unchanged.
The pinned source declares `GPL-3.0-or-later` and has no distinct copyright
line. `ListTest.kt:17–23` directly tests a matching predicate and a miss. The
Dart implementation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

## Common time utilities

`lib/src/time_utils.dart` and `test/time_utils_test.dart` adapt the constants,
`getTimestamp()`, `Duration.formatAsString()`, and `getDayStart()` from
`common/src/main/java/com/ichi2/anki/common/time/TimeUtils.kt:10–46`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin
source declares `GPL-3.0-or-later` and has no separate copyright line. The
pinned direct test file is Copyright © 2026 Dhanush Sugganahalli under
GPL-3.0-or-later. The Dart implementation and tests are Copyright © 2026 John
Tsui under the same license. The adapters preserve the source's callback order,
signed duration truncation and remainder behavior, and greater-than-59-hour
wrap. Long-valued callbacks and results use BigInt to preserve the full JVM Long
range on JavaScript. The host supplies `SimpleDateFormat` with `Locale.US` and its default
zone, Kotlin `Duration.inWholeMilliseconds` / `String.format` behavior, and
`Calendar` including time zone, DST and Gregorian behavior. Root `COPYING`
remains byte-identical.

## `NamedJSONComparator.compare(lhs, rhs)`

`lib/src/named_json_comparator.dart` adapts `NamedJSONComparator.INSTANCE` and
`NamedObject` from AnkiDroid 2.25.3
`common/src/main/java/com/ichi2/anki/common/json/NamedJSONComparator.kt`, pinned
to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter reads `lhs.name`
once, then `rhs.name` once, and returns the host-supplied Kotlin/JVM
`String.compareTo(ignoreCase = true)` result unchanged. JVM comparison semantics
remain host-side; getter and callback failures propagate. Focused Dart cases are
in `test/named_json_comparator_test.dart`. The Kotlin source is
`GPL-3.0-or-later` and Copyright © 2020 Arthur Milchior; its pinned direct test,
`common/src/test/java/com/ichi2/anki/common/json/NamedJSONComparatorTest.kt`, is
Copyright © 2021 Shridhar Goel. The Dart adaptation and tests are Copyright ©
2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## Hash collection initial capacity

`lib/src/hash_util.dart` and `test/hash_util_test.dart` adapt
`HashUtil.hashSetInit(size)` and `hashMapInit(size)` from
`common/src/main/java/com/ichi2/anki/common/utils/HashUtil.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
adapter preserves the source's Float32 conversion/division, Float-to-Int
truncation and saturation, signed Int32 addition overflow, and minimum capacity
of 16. Host callbacks construct the Java set or map and retain their native
behavior; callback results and failures pass through unchanged. No direct
pinned test was found; the Dart tests are source-derived. The Kotlin source is
Copyright © 2021 Arthur Milchior under GPL-3.0-or-later. The Dart implementation
and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## TimeManager override state

`lib/src/time_manager.dart` and `test/time_manager_test.dart` adapt the
`TimeManager` override state from
`common/src/main/java/com/ichi2/anki/common/time/TimeManager.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The host
supplies the stable default time object. The adapter preserves selection of
the last override, default object identity, `reset()` clearing all overrides,
and `resetWith()` clearing before storing the exact supplied instance. Clock
construction and Android/JVM behavior remain host-side. No direct pinned test
was found; the Dart tests are source-derived. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## `Time.intTime()` seconds conversion

`lib/src/time_utils.dart` and `test/int_time_test.dart` adapt `intTime()` from
`common/src/main/java/com/ichi2/anki/common/time/Time.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter reads the
host millisecond clock exactly once and divides the signed result by 1000 with
truncation toward zero, including negative subsecond values and negative
non-multiples; host read failures propagate unchanged. No direct pinned
`intTime()` test was found, so the focused Dart cases are source-derived. The
Kotlin source declares `GPL-3.0-or-later` and has no separate copyright line.
The Dart implementation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

## `SystemTime.intTimeMS()` system clock

`lib/src/system_time.dart` and `test/system_time_int_time_ms_test.dart` adapt
`SystemTime.intTimeMS()` from
`common/src/main/java/com/ichi2/anki/common/time/SystemTime.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The host
supplies the system millisecond-clock callback; the adapter invokes it exactly
once, returns its exact `int` value, and propagates failures unchanged. No
direct pinned test was found, so focused Dart cases are source-derived. The
Kotlin source declares `GPL-3.0-or-later` and has no separate copyright line.
The Dart implementation and tests are Copyright © 2026 John Tsui under the same
license. Root `COPYING` remains byte-identical.

## Directory host-file adapter

`lib/src/directory.dart` and `test/directory_test.dart` adapt `Directory` from
`common/src/main/java/com/ichi2/anki/model/Directory.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The source declares
`GPL-3.0-or-later` and has no separate copyright line. The adapter preserves
source validation order and exact host-file identity, delegates listing and
canonical-path reads, returns a fresh empty list when host listing returns null,
and propagates callback failures. Host filesystem operations remain host-side.
The Dart adaptation and tests are Copyright © 2026 John Tsui under
`GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

## Common analytics events

Pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`:

- Source: `common/src/main/java/com/ichi2/anki/common/analytics/AnalyticsEvent.kt`
- Direct test: `common/src/test/java/com/ichi2/anki/common/analytics/AnalyticsEventTest.kt`
- Dart adaptation: `AnalyticsEvent`, its six event types, and `LinkAction` in `lib/src/analytics_event.dart`
- Focused Dart tests: `test/analytics_event_test.dart`

The port pins every source event projection and all 29 `LinkAction` values and
strings. It preserves nullable setting keys/values and Kotlin data-class value
equality. The constructor data remains in `label`/`value` and does not alter
the fixed category/action strings, except that `LinkClicked` uses the selected
link's pinned action as in the source. Analytics event dispatch and analytics
backends are not part of this unit. The source declares `GPL-3.0-or-later` and
credits Mike Hardy (2018) and Ashish Yadav (2026); the direct test credits
Mrudul Tora (2021) and Ashish Yadav (2026). These names identify the upstream
Kotlin files only. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## Common analytics routing

`lib/src/analytics_routing.dart` and `test/analytics_routing_test.dart` adapt
`Analytics.kt` and `AnalyticsTest.kt` from AnkiDroid 2.25.3, pinned to
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source declares
`GPL-3.0-or-later` and credits Ashish Yadav (2026); the direct test declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
tests are Copyright © 2026 John Tsui under `GPL-3.0-or-later`. Root `COPYING`
remains byte-identical.

## Manually reported exception

`lib/src/manually_reported_exception.dart` and
`test/manually_reported_exception_test.dart` adapt the nullable-message
`ManuallyReportedException` class from
`common/src/main/java/com/ichi2/anki/common/exception/ManuallyReportedException.kt`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The Dart value retains its nullable
message and implements `Exception`. The upstream source comment describes its
manual-reporting purpose; ACRA routing and Android call sites are not part of
this adaptation. No direct pinned test was found, so the focused Dart tests are
source-derived. The Kotlin source declares `GPL-3.0-or-later` and has no
separate copyright line. The Dart adaptation and tests are Copyright © 2026
John Tsui under the same license. Root `COPYING` remains byte-identical.

## Combined exception message projection

`lib/src/combined_exception_projection.dart` and
`test/combined_exception_projection_test.dart` adapt the message and ordered
exception-value projection from
`AnkiDroid/src/main/java/com/ichi2/anki/exception/CombinedException.kt`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart projection and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## Language locale parsing and RTL projection

`lib/src/language_utils.dart` and `test/language_utils_test.dart` adapt
`localeFromStringIgnoringScriptAndExtensions()` and `appLanguageIsRTL()` from
`AnkiDroid/src/main/java/com/ichi2/anki/LanguageUtils.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Dart adapter
preserves first-`#` truncation, underscore split field counts and text,
constructor callback shape, and the first UTF-16 code-unit directionality
lookup. The host retains `Locale.forLanguageTag`, default-locale display-name
resolution, and Java Character directionality. The pinned
`LanguageUtilsTest.kt` has no direct coverage for these methods; the focused
Dart cases are source-derived. The Kotlin source declares `GPL-3.0-or-later`
and carries Copyright (c) 2021 mikunimaru; this identifies the upstream source
and does not claim authorship of the Dart adaptation. The Dart implementation
and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## Multimedia field type

`lib/src/e_field_type.dart` and `test/e_field_type_test.dart` adapt the pure
`EFieldType` enum from
`AnkiDroid/src/main/java/com/ichi2/anki/multimediacard/fields/EFieldType.kt`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source declares
`GPL-3.0-or-later` and carries these 2013 notices: Copyright (c) 2013 Bibek
Shrestha <bibekshrestha@gmail.com>; Copyright (c) 2013 Zaur Molotnikov
<qutorial@gmail.com>; Copyright (c) 2013 Nicolas Raoul <nicolas.raoul@gmail.com>;
and Copyright (c) 2013 Flavio Lerda <flerda@gmail.com>. The Dart adaptation
and test are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical. The Dart enum preserves all source names and order; multimedia
field implementations, UI and storage remain host-side.


## Android shortcut projection

`lib/src/shortcut_projection.dart` and `test/shortcut_projection_test.dart`
adapt `Shortcut` and `toShortcutInfo()` from
`AnkiDroid/src/main/java/com/ichi2/anki/android/input/Shortcut.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
source declares `GPL-3.0-or-later` and Copyright (c) 2024 Sanjay Sargam
<sargamsanjaykumar@gmail.com>. It preserves structural equality/hash, modifier
addition, key parsing branches and the exact final key text passed to the host
resolver. Android constants, key-name resolution, localized labels, and
`KeyboardShortcutInfo` construction remain host-side. The focused Dart tests are
source-derived; no direct pinned test for `Shortcut` was found. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

## Android shortcut group projection

`lib/src/shortcut_group_projection.dart` and
`test/shortcut_group_projection_test.dart` adapt the pure `ShortcutGroup` value
and `toShortcutGroup()` ordering from
`AnkiDroid/src/main/java/com/ichi2/anki/android/input/ShortcutGroup.kt`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source declares
`GPL-3.0-or-later` and Copyright (c) 2024 Sanjay Sargam
<sargamsanjaykumar@gmail.com>. The Dart value preserves ordered structural
shortcut-list equality/hash and the group ID. Projection converts every
shortcut in order before resolving the exact resource ID through the host, then
returns the label with ordered `ShortcutInfoProjection` values; failures
propagate without running later work. Android resource lookup and
`KeyboardShortcutGroup` construction remain host-side. Focused Dart cases are
source-derived; no direct pinned `ShortcutGroup` test was found. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Root `COPYING` remains byte-identical.

## Note field decorator

`lib/src/note_field_decorator.dart` and
`test/note_field_decorator_test.dart` adapt the platform-independent
`NoteFieldDecorator.aplicaHuevo()` behavior from
`AnkiDroid/src/main/java/com/ichi2/utils/NoteFieldDecorator.kt`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The upstream
source is Copyright © 2020 Mike Hardy and declares `GPL-3.0-or-later`. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license.
Android randomness and Kotlin/JVM string comparison remain host-provided. Root
`COPYING` remains byte-identical.


## LogType logging mode selection

`lib/src/log_type.dart` and `test/log_type_test.dart` adapt
`AnkiDroid/src/main/java/com/ichi2/anki/logging/LogType.kt`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source declares
`GPL-3.0-or-later` and has no separate copyright line. The host supplies build
and Robolectric flags and installs Timber trees. The Dart adaptation and tests
are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
unchanged.

## Custom note-editor toolbar button values

`lib/src/custom_toolbar_button.dart`, the shared `TextWrapper` in
`lib/src/math_jax_format.dart`, and `test/custom_toolbar_button_test.dart`
adapt the portable button model from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/CustomToolbarButton.kt`,
the `FIELD_SEPARATOR` constant from
`libanki/src/main/java/com/ichi2/anki/libanki/Consts.kt`, and text wrapper and
string-format behavior from
`AnkiDroid/src/main/java/com/ichi2/anki/noteeditor/Toolbar.kt` in AnkiDroid
2.25.3, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`.
`CustomToolbarButton.kt` and `Toolbar.kt` declare `GPL-3.0-or-later` and have no
separate copyright line. `Consts.kt` is Copyright (c) 2014 Houssam Salem and
also declares `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright
© 2026 John Tsui under the same license. Android toolbar UI, preference storage,
and applying editor selections remain host-side. Root `COPYING` remains
byte-identical.

## AOSP JSON string conversion

`lib/src/json_to_string.dart` adapts `JSON.toString(value)` from
`AnkiDroid/src/main/java/com/ichi2/utils/JSON.kt` in AnkiDroid 2.25.3, pinned to
`d9bf072f814a0c37d30a694192593b31ff2df875`. The original helper is Copyright
(C) 2010 The Android Open Source Project and licensed under Apache-2.0; its
license text is included at `LICENSES/Apache-2.0.txt`. The adapted implementation
and tests are Copyright © 2026 John Tsui and distributed under this repository's
GPL-3.0-or-later policy, compatible with Apache-2.0. The host supplies the
Kotlin/JVM `Any.toString()` conversion for non-String values. Root `COPYING`
remains byte-identical.

## Deprecated Ease compatibility values

`lib/src/ease.dart` and `test/ease_test.dart` adapt
`libanki/src/main/java/com/ichi2/anki/libanki/sched/Ease.kt` and its direct test
`AnkiDroid/src/test/java/com/ichi2/anki/EaseTest.kt`, pinned to AnkiDroid 2.25.3
commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The source declares
`GPL-3.0-or-later` and has no separate copyright line. The direct upstream test
is Copyright (c) 2024 Ben Wicks and declares `GPL-3.0-or-later`. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license. Root
`COPYING` remains unchanged.

## Undo status projection

`lib/src/undo_status.dart` and `test/undo_status_test.dart` adapt the
`UndoStatus` value and field conversion from
`libanki/src/main/java/com/ichi2/anki/libanki/BackendUndo.kt`; the collection
boundary in `lib/src/collection_undo_status.dart` and
`test/collection_undo_status_test.dart` adapts
`Collection.undoStatus()` from `libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1168`.
Both sources are from AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The collection adapter calls the
host `getUndoStatus` once, reads `undo`, `redo`, and `lastStep` once each in
source order, and reuses `undoStatusFromFields()` to normalize only empty
strings. The host retains Collection, backend, protobuf types, and status object
ownership; callback/getter failures propagate unchanged. `BackendUndo.kt` is
Copyright (c) 2022 Ankitects Pty Ltd and declares `GPL-3.0-or-later`.
`Collection.kt` declares `GPL-3.0-or-later` and separately notes incorporated
AGPL-licensed `browser.py` code; the adapter bridges only the call and field
reads and copies no AGPL browser implementation. The Dart adaptation and tests
are Copyright © 2026 John Tsui under GPL-3.0-or-later. Root `COPYING` remains
byte-identical.

## HttpFetcher request configuration

lib/src/http_fetcher_request_policy.dart and
test/http_fetcher_request_policy_test.dart adapt the portable request-builder
policy from AnkiDroid/src/main/java/com/ichi2/anki/web/HttpFetcher.kt, pinned
to AnkiDroid 2.25.3 commit d9bf072f814a0c37d30a694192593b31ff2df875. The
Kotlin source declares GPL-3.0-or-later and contains these notices:

- Copyright (c) 2013 Bibek Shrestha <bibekshrestha@gmail.com>
- Copyright (c) 2013 Zaur Molotnikov <qutorial@gmail.com>
- Copyright (c) 2013 Nicolas Raoul <nicolas.raoul@gmail.com>
- Copyright (c) 2013 Flavio Lerda <flerda@gmail.com>
- Copyright (c) 2020 Mike Hardy <github@mikehardy.net>

These notices identify the upstream Kotlin source and do not attribute the Dart
adaptation. The Dart implementation and focused tests are Copyright © 2026 John
Tsui under GPL-3.0-or-later. Root COPYING remains byte-identical.

## Backend note field projection

The Dart files `lib/src/backend_note_projection.dart` and
`test/backend_note_projection_test.dart` derive from the portable mapping in
`libanki/src/main/java/com/ichi2/anki/libanki/backend/model/NoteUtil.kt`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source is Copyright (c) 2021
David Allison <davidallisongithub@gmail.com> and licensed under
`GPL-3.0-or-later`. The referenced `Note.kt` source fields are from the same
pinned tree; that file credits Copyright (c) 2011 Norbert Nagold
<norbert.nagold@gmail.com> and Copyright (c) 2014 Houssam Salem
<houssam.salem.au@gmail.com>, and is also licensed under
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under `GPL-3.0-or-later`. Root `COPYING` remains byte-identical. Backend
protobuf types, builder construction, collection access, and transport remain
host-side.


## JavaScript evaluator wrapper

`lib/src/javascript_evaluator.dart` and
`test/javascript_evaluator_test.dart` adapt
`AnkiDroid/src/main/java/com/ichi2/anki/cardviewer/JavascriptEvaluator.kt` in
AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
focused tests are Copyright © 2026 John Tsui under the same license. Root
`COPYING` remains byte-identical.

## Audio recording timer

`lib/src/audio_timer.dart` and `test/audio_timer_test.dart` adapt
`AnkiDroid/src/main/java/com/ichi2/anki/recorder/AudioTimer.kt` and
`AnkiDroid/src/test/java/com/ichi2/anki/recorder/AudioTimerTest.kt` from
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
Kotlin source is Copyright © 2023 Ashish Yadav and the test is Copyright © 2025
Ashish Yadav; both are licensed under GPL-3.0-or-later. The Dart adaptation and
focused tests are Copyright © 2026 John Tsui under the same license. The host
owns the actual lifecycle scope and audio, UI, waveform, and notification
consumers. Root `COPYING` remains unchanged.

## LaTeX extraction and rendering policy

`lib/src/latex.dart` and `test/latex_test.dart` adapt
`libanki/src/main/java/com/ichi2/anki/libanki/LaTeX.kt` from AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin source
is Copyright (c) 2009 Edu Zamora <edu.zasu@gmail.com>, Copyright (c) 2012
Kostas Spyropoulos <inigo.aldana@gmail.com>, and Copyright (c) 2015 Houssam
Salem <houssam.salem.au@gmail.com>. It declares `GPL-3.0-or-later`; no direct
pinned test for this source was found. The Dart adaptation and source-derived
tests are Copyright © 2026 John Tsui under `GPL-3.0-or-later`. Root `COPYING`
remains byte-identical. Generated protobufs, backend extraction, config/media
storage, localized text, and card render context remain host-side.

## Empty media exception

`lib/src/empty_media_exception.dart` and
`test/empty_media_exception_test.dart` adapt the no-argument
`EmptyMediaException` type from
`libanki/src/main/java/com/ichi2/anki/libanki/exception/EmptyMediaException.kt`
in AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The upstream source is Copyright
(c) 2020 David Allison <davidallisongithub@gmail.com> and carries a full
GPL-3.0-or-later license header without an SPDX identifier. The Dart adaptation
and focused test are Copyright © 2026 John Tsui, marked with SPDX
`GPL-3.0-or-later`, and distributed under the same license. The exception is a
distinct catchable type with no message and the exact source class name as its
string representation. Media/file I/O and `Media.addFile` behavior remain
host-side. Root `COPYING` remains unchanged.

## JSONArray insertion helper

The `JSONArray.insert` adaptation in
`lib/src/json_array_adapters.dart` is based on
`libanki/src/main/java/com/ichi2/anki/libanki/utils/PythonExtensions.kt` from
AnkiDroid 2.25.3, commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin file declares
`GPL-3.0-or-later` and has no separate copyright line. The Dart adaptation and
focused tests are Copyright © 2026 John Tsui and distributed under
`GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

## JSONArray append, index, and remove helpers

The `JSONArray.append`, `JSONArray.index`, and `JSONArray.remove` adaptations in
`lib/src/json_array_adapters.dart` derive from
`libanki/src/main/java/com/ichi2/anki/libanki/utils/PythonExtensions.kt` in
AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. `PythonExtensions.kt` declares
`GPL-3.0-or-later` and has no separate copyright line. No direct pinned test for
these extensions was found; the focused Dart tests are source-derived. Append
calls host `put` once; index returns the first lazy match or null; remove
removes that first match or throws with the source message when absent. Host
callbacks own JSONObject equality, array removal, and source-compatible
JSONObject string conversion, while preserving the host JSON representation
and callback exceptions. These new callbacks are optional constructor
arguments so existing constructor calls remain valid. Missing equality or
removal callbacks fail with `StateError` before array reads; a missing source
string callback fails with `StateError` on a missing-object path, without
formatting or mutation. The Dart adaptation and tests are Copyright © 2026
John Tsui under `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

## Confirm mod schema exception

`lib/src/confirm_mod_schema_exception.dart` and
`test/confirm_mod_schema_exception_test.dart` derive from
`libanki/src/main/java/com/ichi2/anki/libanki/exception/ConfirmModSchemaException.kt`
in AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source is Copyright (c) 2015
Timothy Rae <perceptualchaos2@gmail.com> and licensed under
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui and distributed under the same license with SPDX metadata. Root `COPYING`
remains byte-identical.

## Template filter cloze replacement constant

`lib/src/template_filters.dart` adapts
`libanki/src/main/java/com/ichi2/anki/libanki/template/TemplateFilters.kt` from
AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The Kotlin source is Copyright
(c) 2020 Arthur Milchior <arthur@milchior.fr> and licensed under
`GPL-3.0-or-later`. The Dart constant and focused test are Copyright © 2026
John Tsui, marked with SPDX `GPL-3.0-or-later`, and distributed under the same
license. Root `COPYING` remains byte-identical.

- `libanki/src/main/java/com/ichi2/anki/libanki/template/MathJax.kt`
  (`MathJax.textContainsMathjax`), pinned to AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`, is Copyright (c) 2020 Arthur
  Milchior <arthur@milchior.fr> and licensed under `GPL-3.0-or-later`. The
  pinned direct test is
  `libanki/src/test/java/com/ichi2/anki/libanki/MathJaxClozeTest.kt`. The Dart
  adaptation in `lib/src/mathjax.dart` and focused tests in
  `test/mathjax_text_detection_test.dart` are Copyright © 2026 John Tsui, marked
  with SPDX `GPL-3.0-or-later`, and distributed under the same license. The
  function only detects supported delimiters; rendering and WebView behavior
  remain host-side. Root `COPYING` remains byte-identical.

## LibAnki language string helpers

`lib/src/lang_string_helpers.dart` adapts the two string functions in
`libanki/src/main/java/com/ichi2/anki/libanki/Lang.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The upstream source
is Copyright (c) 2025 David Allison and licensed under `GPL-3.0-or-later`.
The `@LibAnkiAlias` annotations are source metadata. The Dart adaptation and
focused tests are Copyright © 2026 John Tsui under the same license. Root
`COPYING` remains byte-identical.

## LibAnki tag string and list helpers

`lib/src/tags.dart` and `test/tags_string_helpers_test.dart` adapt only the
portable `split`, `join`, `canonify`, and `inList` methods from
`libanki/src/main/java/com/ichi2/anki/libanki/Tags.kt` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The pinned direct
test is `libanki/src/test/java/com/ichi2/anki/libanki/TagsTest.kt`, which covers
split and membership. Collection/backend mutation methods and app `TagsList`
behavior remain host-side. `Tags.kt` is Copyright (c) 2011 Norbert Nagold
<norbert.nagold@gmail.com>, Copyright (c) 2012 Kostas Spyropoulos
<inigo.aldana@gmail.com>, and Copyright (c) 2014 Houssam Salem
<houssam.salem.au@gmail.com>; it is licensed under `GPL-3.0-or-later`. The Dart
adaptation and tests are Copyright © 2026 John Tsui, marked with SPDX
`GPL-3.0-or-later`, and distributed under the same license. Root `COPYING`
remains byte-identical.

## LibAnki media filename IRI helper

`lib/src/media.dart` adapts `Media.escapeMediaFilenames()` from
`libanki/src/main/java/com/ichi2/anki/libanki/Media.kt` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The method chooses
the host `encodeIriPaths` callback by default and `decodeIriPaths` when
`unescape` is true, forwarding the input, callback result, and callback failure
unchanged. Host IRI conversion and backend access remain host-side. There is no
direct pinned test for this method; focused source-derived tests cover callback
selection/count, input/result identity, and error identity. `Media.kt` is
Copyright (c) 2011 Kostas Spyropoulos <inigo.aldana@gmail.com> and Copyright
(c) 2014 Houssam Salem <houssam.salem.au@gmail.com>, and is licensed under
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## Raw deck-options and import/export backend calls

`BackendDeckOptions.kt` and `BackendImportExport.kt` in
`libanki/src/main/java/com/ichi2/anki/libanki/`, pinned to AnkiDroid 2.25.3
commit `d9bf072f814a0c37d30a694192593b31ff2df875`, are Copyright (c) 2022
Ankitects Pty Ltd and licensed under `GPL-3.0-or-later`. The Dart adapters in
`lib/src/backend_deck_options_raw.dart` and
`lib/src/backend_import_export_raw.dart` preserve the five source wrappers as
single-call raw-byte pass-throughs: each sends the identical input reference to
the matching host callback, returns its identical result, and propagates its
exception unchanged. Protobuf handling, parsing, validation, and backend
transport remain host-side. Focused tests are in
`test/backend_deck_options_raw_test.dart` and
`test/backend_import_export_raw_test.dart`; no direct pinned tests for these
thin Kotlin extensions were found. The Dart adaptations and tests are Copyright
© 2026 John Tsui, marked with SPDX `GPL-3.0-or-later`, and distributed under the
same license. Root `COPYING` remains byte-identical.

## LibAnki global state holder

`lib/src/libanki_state.dart` and `test/libanki_state_test.dart` adapt the two
mutable nullable properties in
`libanki/src/main/java/com/ichi2/anki/libanki/LibAnki.kt`, pinned to AnkiDroid
2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The source is
Copyright (c) 2025 David Allison and licensed under `GPL-3.0-or-later`. The Dart
adaptation and tests are Copyright © 2026 John Tsui, marked with SPDX
`GPL-3.0-or-later`, and distributed under the same license. Concrete backend
and collection implementations remain host-side. Root `COPYING` remains
byte-identical.

## libanki CollectionFiles sealed model

`lib/src/collection_files.dart` and `test/collection_files_test.dart` adapt
`CollectionFiles.kt` from AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter preserves the three
variants, singleton versus regular-class identity, source constructor order,
host callback parent/child references, names/default, accessor return identity,
and unsupported-operation message. Java File construction, path semantics,
filesystem behavior, and Collection integration remain host-owned. There are no
direct pinned tests for `CollectionFiles` or its accessors;
`CollectionOnDiskTest.kt` provides indirect integration coverage by verifying a
collection-created media folder exists. The Kotlin source credits Arthur
Milchior (2025) and David Allison (2025) and is licensed under
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui, marked with SPDX `GPL-3.0-or-later`, and distributed under the same
license. Root `COPYING` remains byte-identical.

## LibAnki formatting and field helpers

`lib/src/libanki_utils_fields.dart` adapts `ids2str`, `joinFields`,
`splitFields`, and `checksum` from
`libanki/src/main/java/com/ichi2/anki/libanki/Utils.kt` and
uses `FIELD_SEPARATOR` from `libanki/src/main/java/com/ichi2/anki/libanki/Consts.kt`,
pinned to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The direct pinned
`libanki/src/test/java/com/ichi2/anki/libanki/UtilsTest.kt:testSplit` covers
ordinary splitting plus leading, adjacent, and trailing empty fields; focused
Dart tests for `ids2str` and `joinFields` are source-derived because the pinned
test does not cover them. The adaptation preserves the source's parenthesized
comma-space ID formatting, null/empty behavior, Kotlin-style element
stringification, and U+001F field separation. `Utils.checksum` maps null to
empty and otherwise returns lowercase, zero-padded 40-character SHA-1 of UTF-8
bytes. No pinned direct unit test targets checksum; the ignored
`CollectionTest.test_fieldChecksum` assertions are indirect integration
coverage. The JVM's `MessageDigest` lookup can throw `NoSuchAlgorithmException`,
which the Kotlin method logs and wraps in `RuntimeException`; Dart's static
`crypto` SHA-1 has no provider lookup or equivalent exception path. UTF-8 is
constant-supported on the JVM. `ENGLISH_LOCALE` remains host-side. `Utils.kt`
credits Daniel Svärd (2009), Edu Zamora (2009), Norbert Nagold (2011), and
Kostas Spyropoulos (2012); `Consts.kt` credits Houssam Salem
(2014). Both source files are distributed under `GPL-3.0-or-later`. The Dart
adaptation and focused tests are Copyright © 2026 John Tsui, marked with SPDX
`GPL-3.0-or-later`, and distributed under the same license. Root `COPYING`
remains byte-identical.

## Note cloze index helper

`lib/src/note_cloze_utils.dart` and `test/note_cloze_utils_test.dart` adapt
`Note.ClozeUtils.getNextClozeIndex` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The pure helper preserves the
source regex, greatest-ID selection, Kotlin signed Int parsing and increment
overflow; Note storage, collection/backend calls, editor state, and Android UI
remain host-side. Direct pinned cases and regex/Int boundaries are identified
in `ANKIDROID_UPSTREAM.md`. `Note.kt` credits Norbert Nagold (2011) and Houssam
Salem (2014), under `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## libanki CardOrdinal alias

`lib/src/card_ordinal.dart` adapts the public alias from
`libanki/src/main/java/com/ichi2/anki/libanki/Card.kt` in AnkiDroid 2.25.3 at
commit `d9bf072f814a0c37d30a694192593b31ff2df875`. `Card.kt` credits Daniel
Svärd (2009), Norbert Nagold (2011), and Houssam Salem (2014), and is licensed
under `GPL-3.0-or-later`. The Dart adaptation is Copyright © 2026 John Tsui
under the same license. Root `COPYING` remains byte-identical.

`lib/src/storage_open_db_args.dart` adapts `Storage.OpenDbArgs` from AnkiDroid
2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Storage.kt`, pinned to
commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The upstream source is
Copyright © 2011 Norbert Nagold and is licensed under `GPL-3.0-or-later`. The
Dart adaptation and focused tests are Copyright © 2026 John Tsui and are
licensed under the same terms. Root `COPYING` remains byte-identical.

## libanki scheduler Counts model

`lib/src/libanki_counts.dart` adapts
`libanki/src/main/java/com/ichi2/anki/libanki/sched/Counts.kt` from AnkiDroid
2.25.3, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The
upstream source is Copyright © 2020 Arthur Milchior and is licensed under
`GPL-3.0-or-later`. The Dart adaptation and focused tests are Copyright © 2026
John Tsui under the same terms. Root `COPYING` remains byte-identical.

## libanki full upload or download wrapper

`lib/src/full_upload_or_download.dart` adapts the wrapper in AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Sync.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. `Sync.kt` is Copyright © 2022
Ankitects Pty Ltd and licensed under `GPL-3.0-or-later`. The Dart adaptation
and focused tests are Copyright © 2026 John Tsui under the same license. Root
`COPYING` remains byte-identical.

## `NotetypeJson.isStd` and `isCloze`

`lib/src/notetype_json_type_predicates.dart` and
`test/notetype_json_type_predicates_test.dart` adapt only the `isStd` and
`isCloze` properties from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt`, pinned to
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source is Copyright © 2020
Arthur Milchior and licensed under `GPL-3.0-or-later`; the Dart adaptation and
tests are Copyright © 2026 John Tsui under the same terms. The host retains
`NotetypeJson`, `JSONObject`, and JSON semantics. Root `COPYING` remains
byte-identical.

## `NotetypeJson` name getters

`lib/src/notetype_json_name_getters.dart` and
`test/notetype_json_name_getters_test.dart` adapt only the `fieldsNames` and
`templatesNames` getters from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt`, pinned to
`d9bf072f814a0c37d30a694192593b31ff2df875`. The source is Copyright © 2020
Arthur Milchior and is licensed under `GPL-3.0-or-later`; the Dart adaptation
and tests are Copyright © 2026 John Tsui under the same terms. The host retains
the `NotetypeJson`, `JSONObject`, `JSONArray`, and `Field` models and JSON
semantics. No JSON implementation code is copied. Root `COPYING` remains
byte-identical.

## `NotetypeJson.getField(pos)`

`lib/src/notetype_json_get_field.dart` and
`test/notetype_json_get_field_test.dart` adapt `NotetypeJson.getField(pos: Int)`
from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt`, pinned to
commit `d9bf072f814a0c37d30a694192593b31ff2df875` (line 67). The host retains
`NotetypeJson`, its fields collection, and backing JSON array; the existing
`LibAnkiFields` callback owns indexing and `LibAnkiField` construction. The
adapter preserves the source's one collection read followed by one index
operation and lets host failures propagate unchanged. A bounded search of the
pinned `AnkiDroid/src/test` tree found no direct getter test; focused Dart tests
are source-derived. The Kotlin source is Copyright © 2020 Arthur Milchior and
licensed under `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright
© 2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## `NotetypeJson.isImageOcclusion`

`lib/src/notetype_json_image_occlusion_predicate.dart` and
`test/notetype_json_image_occlusion_test.dart` adapt
`NotetypeJson.isImageOcclusion` from
`libanki/src/main/java/com/ichi2/anki/libanki/NotetypeJson.kt` in AnkiDroid
2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The host owns `JSONObject`,
`originalStockKind`, `ORIGINAL_STOCK_KIND_IMAGE_OCCLUSION_VALUE`, and the
source-equivalent `JSONException` class. A host callback identifies that class;
only its errors become false, while other failures propagate unchanged. No direct
pinned unit test was found. The Kotlin source is Copyright © 2020 Arthur
Milchior and licensed under `GPL-3.0-or-later`. The Dart adaptation and tests
are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## Media backend forwarding operations

`lib/src/media.dart` and `test/media_backend_operations_test.dart` adapt
`Media.writeData`, `check`, `emptyTrash`, `forceResync`, `trashFiles`, and
`restoreTrash` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Media.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter forwards opaque values
to host callbacks, retaining source order, list/result identity, and failures;
protobufs, paths, directories, logging, and file/backend behavior remain
host-owned. `Media.kt` is Copyright © 2011 Kostas Spyropoulos and © 2014
Houssam Salem under `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## `Media.addFile(file)`

`lib/src/media.dart` and `test/media_add_file_test.dart` adapt `Media.addFile`
from AnkiDroid 2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Media.kt`,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. File I/O,
ByteString conversion, and media backend operations remain host-owned. The
adapter preserves source order and failure identity. The Kotlin source credits
Kostas Spyropoulos © 2011 and Houssam Salem © 2014 and declares
`GPL-3.0-or-later`; the Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## `Media.findUnusedMediaFiles()` and `Media.have(fname)`

`lib/src/media.dart` and `test/media_file_path_operations_test.dart` adapt
`findUnusedMediaFiles()` and `have(fname)` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Media.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. `findUnusedMediaFiles()` checks
once, materializes host Files in source order, and resolves its lazy directory
only when needed; `have` constructs one host File and returns the result of its
single existence callback. Host file/path behavior and failures remain
host-owned. The pinned integration test covers the unused filename list from
`check()` but not these two methods directly; the focused Dart tests are
source-derived. `Media.kt` credits Kostas Spyropoulos © 2011 and Houssam Salem
© 2014 and declares `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## `Media.filesInStr(currentCard, includeRemote)`

`lib/src/media.dart` and `test/media_files_in_str_test.dart` adapt
`Media.filesInStr` and its four public media regexes from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Media.kt`, pinned to
`d9bf072f814a0c37d30a694192593b31ff2df875`. The host retains card, note,
model, template rendering, LaTeX, and AV tag objects and supplies callbacks to
identify sound/video tags and read filenames. No AV parser code is copied.
`MediaTest.kt` does not directly cover `filesInStr`; the focused Dart tests are
source-derived. `Media.kt` is Copyright © 2011 Kostas Spyropoulos and © 2014
Houssam Salem under `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## `Media` constructor initialization and `dir`

`lib/src/media.dart` and `test/media_initialization_test.dart` adapt the
constructor init block and lazy `dir` property from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Media.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875` (lines 45–58). The host keeps the
Collection and File objects and owns filesystem, collection, and logging
implementations. The adapter preserves the two `mediaFolder` reads, the exact
verbose/info messages and callback order, the null/existing/missing branches,
and ignored `mkdirs` result. Its returned directory getter is lazy, memoizes
only successful values, and retries errors on later access.
`AnkiDroid/src/androidTest/java/com/ichi2/anki/tests/libanki/MediaTest.kt`
`testDeckIntegration` reads `testCol.media.dir`, but does not directly cover
initialization ordering or lazy error retry; focused Dart tests are
source-derived. `Media.kt` is Copyright © 2011 Kostas Spyropoulos and © 2014
Houssam Salem under `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## Card user-flag methods

`lib/src/card_user_flag.dart` and `test/card_user_flag_test.dart` adapt
`Card.userFlag()`, `Card.setFlagInInt()`, and `Card.setUserFlag(flag)` from
AnkiDroid 2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Card.kt`, pinned
to `d9bf072f814a0c37d30a694192593b31ff2df875` (the setter is at lines 361–370).
The setter retains the source `@RustCleanup` marker and exact body semantics:
read host flags once, call `setFlagInInt` once, then write once on success.
Helper validation preserves higher bits and the original 0–7 error; host and
helper failures propagate unchanged. The pinned
`libanki/src/test/java/com/ichi2/anki/libanki/FlagTest.kt` (lines 63–69)
directly calls `setUserFlag(2)`, then `3` and `0`, and checks `userFlag()`; it
does not cover call order or failure cases, which are covered by the focused
Dart adapter tests. `Card.kt` credits Daniel Svärd © 2009, Norbert Nagold © 2011,
and Houssam Salem © 2014 and declares `GPL-3.0-or-later`. The Dart adaptation
and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## Card review timer methods

`lib/src/card_review_timer.dart` and `test/card_review_timer_test.dart` adapt
`Card.startTimer`, `timeTaken`, `stopTimer`, and `resumeTimer` from AnkiDroid
2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Card.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter leaves the clock,
time limit, Collection, deck configuration, and storage to the host. `Card.kt`
credits Daniel Svärd © 2009, Norbert Nagold © 2011, and Houssam Salem © 2014
and declares `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright
© 2026 John Tsui under the same license. `CardTest.kt` indirectly tests
`timeTaken` with the current deck's limit but has no direct timer-method tests;
the focused Dart cases are source-derived. Root `COPYING` remains byte-identical.

## LibAnki card template selection

`lib/src/card_template_selection.dart` and
`test/card_template_selection_test.dart` adapt `Card.template(col)` from
AnkiDroid 2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Card.kt`,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter
leaves note-type lookup, templates, the standard-type predicate, and collection
indexing to the host. It preserves callback order and count, standard ordinal
selection, cloze index-zero selection, and host object/error forwarding. The
pinned `CardTest.kt` indirectly exercises standard ordinal-zero selection but
has no direct test for cloze or callback order; focused Dart cases are
source-derived. `Card.kt` credits Daniel Svärd (2009), Norbert Nagold (2011),
and Houssam Salem (2014), and declares `GPL-3.0-or-later`. The Dart adaptation
and tests are Copyright © 2026 John Tsui under the same license. Root
`COPYING` remains byte-identical.

## Card deck config methods

`lib/src/card_deck_config_methods.dart` and
`test/card_deck_config_methods_test.dart` adapt `Card.timeLimit`,
`Card.shouldShowTimer`, `Card.replayQuestionAudioOnAnswerSide`, and
`Card.autoplay` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Card.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The host supplies card deck IDs
and Collection/deck-config lookup; the wrappers select the original deck for
filtered cards and preserve the existing config property behavior. Time-limit
multiplication retains Kotlin signed 32-bit overflow, and timer fallback and
logging remain in `LibAnkiDeckConfig.timer`. `Card.kt` credits Daniel Svärd
© 2009, Norbert Nagold © 2011, and Houssam Salem © 2014 and declares
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## Card render-output cache and accessors

`lib/src/libanki_card_render_output_cache.dart` and
`test/libanki_card_render_output_cache_test.dart` adapt the cache and wrapper
behavior of `Card.renderOutput`, `question`, `answer`, `questionAvTags`, and
`answerAvTags` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Card.kt`, pinned to
`d9bf072f814a0c37d30a694192593b31ff2df875`. Card state, Collection,
`TemplateRenderOutput`, template rendering, and backend behavior remain
host-owned. The Dart adapter and its source-derived focused tests preserve
cache and return identity, call order, flag forwarding/defaults, and failure
propagation. `Card.kt` credits Daniel Svärd © 2009, Norbert Nagold © 2011, and
Houssam Salem © 2014 and declares `GPL-3.0-or-later`. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## `Card.loadFromBackendCard(card)`

`lib/src/card_backend_load.dart` and its focused test adapt the ordered loading
assignments in AnkiDroid 2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Card.kt`
(lines 144–169), pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The backend card/protobuf, Card
model, constructors, Collection access, and storage remain host-owned. The
adapter and test are Copyright © 2026 John Tsui under `GPL-3.0-or-later`.
`Card.kt` credits Daniel Svärd © 2009, Norbert Nagold © 2011, and Houssam Salem
© 2014 and declares `GPL-3.0-or-later`. The pinned `CardTest.kt` uses loaded
cards through backend integration but has no direct test of ordered assignment,
optional presence, or partial failure; focused Dart cases are source-derived.
Root `COPYING` remains byte-identical.

## LibAnki Card description

`lib/src/card_description.dart` and `test/card_description_test.dart` adapt `Card.toString()` (LibAnki alias `description`) from AnkiDroid 2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Card.kt`, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 325–351). JVM Card reflection and field discovery remain host-owned; the adapter consumes host-provided field order, reads, and value stringification, preserves the complete source skip set and delimiter, emits `N/A` only for the two source-caught reflection exception categories, and propagates other errors. The pinned `CardTest.kt::test_toString` only asserts absence of `Companion`, `SKIP_PRINT`, `note`, `renderOutput`, `col`, and `timerStarted`; it does not assert `$assertionsDisabled`, order, exact formatting/delimiter, or reflection failures. The additional Dart tests cover those source-derived behaviors. `Card.kt` credits Daniel Svärd © 2009, Norbert Nagold © 2011, and Houssam Salem © 2014 and declares `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki Card equality and hash code

`lib/src/card_equality_hash_code.dart` and `test/card_equality_hash_code_test.dart` adapt `Card.equals(other)` and `Card.hashCode()` from `libanki/src/main/java/com/ichi2/anki/libanki/Card.kt` in AnkiDroid 2.25.3, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 345–354). The host retains Card and ID access; the adapter preserves Card ID equality, non-Card reference identity, and JVM signed 32-bit hash folding. The pinned `libanki/src/test/java/com/ichi2/anki/libanki/CardTest.kt` contains no direct equality/hashCode assertions, so the focused Dart tests are source-derived. `Card.kt` credits Daniel Svärd © 2009, Norbert Nagold © 2011, and Houssam Salem © 2014 and declares `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki Card shallow clone

`lib/src/card_clone.dart` and `test/card_clone_test.dart` adapt
`Card.clone()` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Card.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875` (lines 318–322). The host owns the
Card object, shallow-clone operation, Card cast, exception identification, and
construction of `RuntimeException(cause)`. The callback adapter invokes the
host clone once, returns the cast result, wraps only
`CloneNotSupportedException` with the exact caught object as cause, and
propagates other failures, including cast failures, unchanged. The pinned
`libanki/src/test/java/com/ichi2/anki/libanki/CardTest.kt` has no direct clone
test; the focused Dart tests are source-derived. `Card.kt` credits Daniel
Svärd © 2009, Norbert Nagold © 2011, and Houssam Salem © 2014 and declares
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## Field.setOrd JSON write

`lib/src/field_set_ord.dart` adapts only `Field.setOrd(value)` from
`libanki/src/main/java/com/ichi2/anki/libanki/Field.kt` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (line 99). It
forwards one `put("ord", value ?: JSONObject.NULL)` call: non-null integers
pass through unchanged, null uses the identical host-provided sentinel, and
put failures propagate unchanged. JSONObject and its null sentinel remain
host-owned; the rest of the Field model is outside this adaptation. Focused
tests are in `test/field_set_ord_test.dart`. The pinned test tree has no
Field/Fields test file or direct `setOrd` assertion;
`CardTest.kt::test_gen_or` invokes `setOrd(null)` indirectly but does not assert
the exact write. `Field.kt` is Copyright © 2024 David Allison and declares
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki `Note.removeTag(tag)`

`lib/src/note_remove_tag.dart` and `test/note_remove_tag_test.dart` adapt
`Note.removeTag(tag)` from `libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`
in AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875` (lines 238–252). The host retains
the Note model and mutable tag collection and supplies JVM-compatible
`String.equals(ignoreCase = true)`. The pinned `NoteTest.kt` and `TagsTest.kt`
have no direct assertion for this method, and
`CollectionTest.test_addDelTags` does not invoke it; the focused Dart cases are
source-derived. `Note.kt` credits Norbert Nagold (2011) and Houssam Salem (2014)
under `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026
John Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki Note clone, equality, and hash code

`lib/src/note_object_methods.dart` and `test/note_object_methods_test.dart` adapt `Note.clone()`, `Note.equals(other)`, and `Note.hashCode()` from AnkiDroid 2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 273–287). The host retains Note, runtime-class identity, ID access, shallow cloning, casting, and exception construction. The adapters preserve source short-circuits, ID comparison order, clone exception behavior, and signed JVM 32-bit Long hash folding. `NoteTest.kt` only directly tests `ClozeUtils.getNextClozeIndex`, with no direct clone, equals, or hashCode assertions; the focused Dart tests are source-derived. `Note.kt` credits Norbert Nagold (2011) and Houssam Salem (2014) and declares `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki Note tag wrappers

`lib/src/note_tag_wrappers.dart` and `test/note_tag_wrappers_test.dart` adapt
`Note.hasTag()`, `addTag()`, `stringTags()`, and `setTagsFromStr()` from
AnkiDroid 2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`, pinned
to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 224–263). The host
retains Note and Collection, and the callback wrappers preserve source call
order, result/list identity, and callback errors. The pinned `NoteTest.kt`,
`TagsTest.kt`, and `NoteWithColTest.kt` contain no direct assertions for these
four Note wrappers; `TagsTest.kt` separately covers helper-level `inList` and
`split`, not Note delegation or list replacement. The focused Dart cases are
source-derived. `Note.kt` credits Norbert Nagold (2011) and Houssam Salem (2014)
and declares `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright
© 2026 John Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki Note dictionary interface

`lib/src/note_dictionary_interface.dart` and
`test/note_dictionary_interface_test.dart` adapt `Note.keys()`, `values()`,
`items()`, `fieldIndex(key)`, `getItem(key)`, `setItem(key, value)`, and
`contains(key)` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875` (lines 163–209). The host retains
Note, Field, and backing collections; the Dart code consumes the host's ordered
name-to-ordinal map projection. It preserves map key iteration, values list
identity, ordinal row placement and the existing TODO about Anki ordering,
lookup-before-field-access, and direct map membership. The pinned
`NoteTest.kt` tests Cloze utilities only, while `NoteWithColTest.kt` constructs
a Note without dictionary assertions; the focused Dart tests are source-derived.
`Note.kt` credits Norbert Nagold (2011) and Houssam Salem (2014) and declares
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki `Note.fieldsCheck(col)`

`lib/src/note_fields_check_wrapper.dart` and
`test/note_fields_check_wrapper_test.dart` adapt
`Note.fieldsCheck(col)` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875` (line 271). The Note and
Collection/backend remain host-side. The adapter calls `toBackendNote()` once,
passes that exact result to the backend operation, then returns the state from
its exact response; callback failures propagate unchanged. The pinned
`CollectionTest.kt::test_note_fields_check` (lines 125–140) is integration
coverage for normal and non-normal results. `NoteTest.kt` contains no direct
`fieldsCheck` assertion, so the focused Dart tests are source-derived adapter
contract tests rather than backend integration parity. `Note.kt` credits Norbert
Nagold (2011) and Houssam Salem (2014) and declares `GPL-3.0-or-later`. The Dart
adaptation and tests are Copyright © 2026 John Tsui under the same license. Root
`COPYING` remains byte-identical.

## LibAnki Note card query wrappers

`lib/src/note_card_queries.dart` and `test/note_card_queries_test.dart` adapt
`Note.numberOfCards(col)`, `cardIds(col)`, `cards(col)`, and `firstCard(col)`
from AnkiDroid 2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 105–109 and
152). Note, Collection, DB, and Card remain host-side. The wrappers preserve
note-ID forwarding, the exact card-ID list, count delegation, eager ordered
lookups and short-circuiting, and the exact first-card SQL and scalar forwarding;
callback failures propagate unchanged. Upstream marks `numberOfCards` and
`firstCard` with `@NotInPyLib`; `cardIds` and `cards` are unmarked. `NoteTest.kt`
has no direct assertions for these methods. `CollectionTest.kt` exercises
count/card use in integration flows and `firstCard` in a lookup flow, but does
not assert the exact SQL or failure ordering; the focused Dart tests are
source-derived adapter contract tests. `Note.kt` credits Norbert Nagold (2011)
and Houssam Salem (2014) and declares `GPL-3.0-or-later`. The Dart adaptation
and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## LibAnki Note backend loading

`lib/src/note_backend_load.dart` and `test/note_backend_load_test.dart` adapt
`Note.load(col)` and `loadFromBackendNote(col, note)` from
`libanki/src/main/java/com/ichi2/anki/libanki/Note.kt` in AnkiDroid 2.25.3,
pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 82–102).
The host retains Note, Collection/backend, protobuf, Notetype, and Field. The
callbacks preserve one current-ID read and backend fetch, exact backend Note
forwarding, ordered projection writes, required notetype lookup/unwrap,
independent mutable copies of tags and fields, and field-map construction last;
failures stop subsequent operations and retain earlier mutations. The pinned
`NoteTest.kt` has no direct backend-load assertions. `CollectionTest.test_addDelTags`
loads notes and checks resulting tags, but does not assert callback order,
field projection, list-copy identity, or partial mutation on failure. Focused
Dart tests are source-derived adapter contract tests rather than backend
integration parity. `Note.kt` credits Norbert Nagold (2011) and Houssam Salem
(2014) and declares `GPL-3.0-or-later`. The Dart adaptation and tests are
Copyright © 2026 John Tsui under the same license. Root `COPYING` remains
byte-identical.

## LibAnki Note constructors and `fromNotetypeId`

`Note(col, id)`, `Note(col, backendNote)`, and `Note.fromNotetypeId(col, ntid)` in `lib/src/note_constructors.dart` and `test/note_constructors_test.dart` adapt AnkiDroid 2.25.3 `libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`, pinned to commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 63–80). The first constructor assigns the supplied ID before calling the existing load operation once; the backend-note constructor calls existing projection once with the identical supplied object. The factory calls backend `newNote(ntid)` once, passes that exact result to Note construction once, and returns the exact constructed Note. Callback errors stop subsequent operations and propagate unchanged. Note, Collection/backend, protobuf, and generated objects remain host-owned. The pinned `libanki/src/test/java/com/ichi2/anki/libanki/NoteTest.kt` tests Cloze utilities only and has no direct assertions for these constructors or factory. `CollectionTest.kt` creates notes through Collection helpers, but does not assert these exact callback sequences or object identities; the focused Dart tests are source-derived adapter contract tests, not backend integration parity. `Note.kt` credits Norbert Nagold (2011) and Houssam Salem (2014) and declares `GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John Tsui under the same license. Root `COPYING` remains byte-identical. See [ANKIIDROID_UPSTREAM.md](ANKIIDROID_UPSTREAM.md) and [NOTICE.md](NOTICE.md) for source mapping and attribution.

## LibAnki `Note.ephemeralCard(col)` orchestration

`lib/src/note_ephemeral_card.dart` and `test/note_ephemeral_card_test.dart`
adapt only the orchestration in `Note.ephemeralCard()` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875` (lines 111–147). Note, Collection,
Card, notetype, template cloning, render context, and rendering remain
host-side. The pinned `NoteTest.kt` has no direct `ephemeralCard` assertion;
focused Dart tests cover callback order, conditional lookup, template choice
and clone, identities, mutations, and failure short-circuiting, not host
rendering internals. `Note.kt` credits Norbert Nagold (2011) and Houssam Salem
(2014) and is licensed under `GPL-3.0-or-later`. The Dart adaptation and tests
are Copyright © 2026 John Tsui under the same license. TemplateManager
rendering remains host-side; no AGPL source was copied. Root `COPYING` remains
byte-identical.

## LibAnki `Note.setField(index, value)`

`lib/src/note_set_field.dart` and `test/note_set_field_test.dart` adapt only
`Note.setField(index, value)` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Note.kt`, pinned to the verified
`v2.25.3` commit `d9bf072f814a0c37d30a694192593b31ff2df875` (lines 211–217).
The source method carries `@NotInPyLib` and assigns `fields[index] = value`.
The adapter delegates exactly once to the host list setter and preserves host
mutation and exception behavior. The pinned `NoteTest.kt` tests Cloze utilities
only; it has no direct `setField` assertion. Focused Dart tests cover the
adapter call, backing-list mutation, and exact host exception propagation.
`Note.kt` credits Norbert Nagold (2011) and Houssam Salem (2014) and declares
`GPL-3.0-or-later`. The Dart adaptation and tests are Copyright © 2026 John
Tsui under the same license. Root `COPYING` remains byte-identical.

## LibAnki Collection review-log forwarding

`lib/src/collection_get_review_logs.dart` adapts only
`Collection.getReviewLogs(cardId)` from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1152`, pinned to
AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. It passes the same card ID once
to the host callback, returns its exact generic list result, and propagates
callback failures unchanged. `StatsRevlogEntry` and backend/log-query behavior
remain host-owned. `Collection.kt` is GPL-3.0-or-later and credits Norbert
Nagold (2011), Kostas Spyropoulos (2012), and Ankitects Pty Ltd (2022). It also
notes incorporated AGPL-3.0-or-later `browser.py` code; this adapter contains
only the GPL forwarding wrapper and no browser implementation. The Dart
adaptation and tests are Copyright © 2026 John Tsui under GPL-3.0-or-later.
Root `COPYING` remains byte-identical.


## LibAnki Collection studied-today forwarding

`lib/src/collection_studied_today.dart` adapts only the no-argument
`Collection.studiedToday()` forwarding wrapper from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1157`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The host
callback is invoked once; its exact String and any callback failure pass
through unchanged. The backend query and formatting remain host-side.
`Collection.kt` declares `GPL-3.0-or-later` and credits Norbert Nagold (2011),
Kostas Spyropoulos (2012), and Ankitects Pty Ltd (2022). It separately notes
incorporated `AGPL-3.0-or-later` `browser.py` code; this adapter contains only
the GPL forwarding wrapper and no browser implementation. The Dart adapter and
tests are Copyright © 2026 John Tsui under `GPL-3.0-or-later`; root `COPYING`
remains unchanged. See [ANKIIDROID_UPSTREAM.md](ANKIIDROID_UPSTREAM.md) for the
pinned source mapping.

## LibAnki Collection custom undo entry forwarding

`lib/src/collection_custom_undo_entry_operations.dart` and
`test/collection_custom_undo_entry_operations_test.dart` adapt only
`Collection.addCustomUndoEntry(name)` and `Collection.mergeUndoEntries(target)`
from `libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1181,1192` in
AnkiDroid 2.25.3, pinned to commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. The wrappers forward the exact
inputs once, return the host step counter or generic result unchanged, and
propagate callback failures unchanged. Operation and undo storage, merging,
and generated `OpChanges` remain host-owned. No direct pinned tests or Dart
callers for these wrappers were found; the focused tests are source-derived
adapter contract tests. `Collection.kt` credits Norbert Nagold (2011), Kostas
Spyropoulos (2012), and Ankitects Pty Ltd (2022), and declares
`GPL-3.0-or-later`. Although the file also notes incorporated
`AGPL-3.0-or-later` `browser.py` code, this adaptation includes only the GPL
forwarding wrappers and no browser implementation. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical. See [ANKIIDROID_UPSTREAM.md](ANKIIDROID_UPSTREAM.md)
for the pinned source mapping.

## LibAnki Collection integrity-check forwarding

`lib/src/collection_fix_integrity.dart` and
`test/collection_fix_integrity_test.dart` adapt only the no-argument
`Collection.fixIntegrity()` forwarding wrapper from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1257`, pinned to
AnkiDroid 2.25.3 commit `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter
invokes the host database-check callback once and returns its exact ordered
problem list; callback failures propagate unchanged. Database access and the
integrity check remain host-owned. No direct pinned wrapper test was found;
the focused Dart cases cover the callback contract. `Collection.kt` credits
Norbert Nagold (2011), Kostas Spyropoulos (2012), and Ankitects Pty Ltd (2022)
and declares `GPL-3.0-or-later`. The file separately notes incorporated
`AGPL-3.0-or-later` `browser.py` code; this adapter contains only the GPL
forwarding wrapper and no browser implementation. The Dart adaptation and
tests are Copyright © 2026 John Tsui under the same license. Root `COPYING`
remains byte-identical.

## LibAnki Collection image-occlusion raw forwarding

`lib/src/collection_image_occlusion_raw.dart` and
`test/collection_image_occlusion_raw_test.dart` adapt only the five raw
image-occlusion forwarding methods from
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:1479–1491`, pinned
to AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. Each adapter calls its matching
host callback once with the exact `Uint8List`, returns the exact result, and
propagates errors unchanged. The host retains `ByteArray`/`Uint8List` boundary
conversion, generated protobufs, serialization, and image-occlusion behavior.
The methods are `@NotInPyLib` and are routed for Anki Pages by
`AnkiDroid/src/main/java/com/ichi2/anki/pages/PostRequestHandler.kt`. No
backend implementation or generated protocol code is copied. No direct pinned
test for these forwarding wrappers was found; focused Dart tests cover the
adapter contract.

`Collection.kt` credits Norbert Nagold (2011), Kostas Spyropoulos (2012), and
Ankitects Pty Ltd (2022) and declares `GPL-3.0-or-later`. Its header also notes
incorporated `AGPL-3.0-or-later` `browser.py` code; this adaptation contains no
browser implementation. The Dart adapter and tests are Copyright © 2026 John
Tsui under `GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

- `AnkiDroid/src/main/java/com/ichi2/anki/browser/CardBrowserViewModel.kt`
  (`refreshBackendColumns` and `updateActiveColumns`; pinned AnkiDroid 2.25.3
  commit `d9bf072f814a0c37d30a694192593b31ff2df875`) is licensed
  `GPL-3.0-or-later` and has no separate copyright holder in its header. The
  portable keyed registry and active-column callback boundary are adapted in
  `lib/src/browser_column_registry.dart` and
  `lib/src/browser_active_column_update_plan.dart`, with source-derived tests
  in `test/browser_column_registry_test.dart` and
  `test/browser_active_column_update_callbacks_test.dart`. Preference read
  exceptions retain the source fallback boundary; Backend,
  SharedPreferences, coroutine, and StateFlow implementations remain
  host-owned. The Dart adaptation and tests are Copyright © 2026 John Tsui
  under `GPL-3.0-or-later`; root `COPYING` remains unchanged.
- `AnkiDroid/src/main/java/com/ichi2/anki/previewer/PreviewerViewModel.kt`
  (`selectedCardIds` and `currentCard`; pinned AnkiDroid 2.25.3 commit
  `d9bf072f814a0c37d30a694192593b31ff2df875`) is licensed `GPL-3.0-or-later`
  and has no separate copyright holder in its header. Its selected-ID index
  handoff is adapted in `lib/src/previewer_card_selection.dart`, with
  source-derived cases in `test/previewer_card_selection_test.dart`. Android
  SavedStateHandle/IdsFile and collection-backed card loading remain
  host-owned. The Dart adaptation and tests are Copyright © 2026 John Tsui
  under `GPL-3.0-or-later`; root `COPYING` remains unchanged.

## LibAnki Collection helper projections

`lib/src/collection_libanki_helpers.dart` and
`test/collection_libanki_helpers_test.dart` adapt `EmptyCardsReport.emptyCids()`,
the final sort in `Collection.clozeNumbersInNote()`, and the strict comparison in
`Collection.schemaChanged()` from AnkiDroid 2.25.3
`libanki/src/main/java/com/ichi2/anki/libanki/Collection.kt:388,1530,1545–1553`,
pinned to `d9bf072f814a0c37d30a694192593b31ff2df875`. The adapters preserve
source-order flattening, ascending cloze ordinals in a fresh list, and schema
modification-before-last-sync read order. The host supplies the underlying IDs,
backend cloze results, and DB reads. Generated
protocols, database access, cloze extraction, and Rust algorithms remain
host-owned. `Collection.kt` is GPL-3.0-or-later and separately identifies
incorporated AGPL browser.py code; this adaptation contains none of that code.
The Dart code and tests are Copyright © 2026 John Tsui under
`GPL-3.0-or-later`. Root `COPYING` remains byte-identical.

## Flutter profile onboarding and navigation

`apps/anki/lib/startup_shell.dart`, `apps/anki/lib/profile_manager.dart`,
`apps/anki/lib/shared_profile_runtime.dart`, `apps/anki/lib/main.dart`,
`apps/anki/lib/l10n/app_en.arb`, and the Flutter app tests adapt shared
profile onboarding and persistent profile-list
behavior from AnkiDroid 2.25.3 at
`d9bf072f814a0c37d30a694192593b31ff2df875`. Source references are
`ProfileManager.kt`, `ProfileName.kt`, `SwitchProfilesScreen.kt`,
`AddProfileDialog.kt`, `SetupStorage.kt`, `BackendSetup.kt`, `StoragePolicy.kt`,
and `StartupGuards.kt`; the referenced files declare `GPL-3.0-or-later`. No
upstream assets or translated resource strings are copied. The shared Dart
runtime persists onboarding completion and profile records through the
`shared_preferences` Flutter plugin; its source and platform implementation
packages are Copyright © 2013 The Flutter Authors and distributed under the
BSD 3-Clause License. Collection storage and backend startup remain separate
injected boundaries. The app code and tests are Copyright © 2026 John Tsui under
`GPL-3.0-or-later`; root `COPYING` remains unchanged. See
[`ANKIDROID_UPSTREAM.md`](ANKIDROID_UPSTREAM.md) for the behavior mapping.

## Flutter Deck Picker and filtered-deck options surface

`apps/anki/lib/deck_picker_screen.dart` adapts the portable Flutter presentation
surface from AnkiDroid 2.25.3, pinned to
`d9bf072f814a0c37d30a694192593b31ff2df875`. Behavioral sources are
`AnkiDroid/src/main/java/com/ichi2/anki/DeckPicker.kt`,
`DeckPickerFloatingActionMenu.kt`, `deckpicker/DeckPickerViewModel.kt`,
`deckpicker/DisplayDeckNode.kt`, `deckpicker/DeckFilters.kt`,
`dialogs/DeckPickerContextMenu.kt`, `contextmenu/DeckPickerMenuContentProvider.kt`,
and `filtered/FilteredDeckOptionsFragment.kt`, `FilteredDeckOptionsState.kt`,
and `FilteredDeckOptionsViewModel.kt`. The matching shared Dart tree, display,
filter, selection, and filtered-deck contracts remain the portable behavior
boundary; collection and scheduler operations remain injected host callbacks.
Upstream copyright notices are retained for the referenced AnkiDroid files:
Andrew Dubya, Nicolas Raoul, Edu Zamora, Daniel Svard, Norbert Nagold, and
Timothy Rae (`DeckPicker.kt`); Akshay Jadhav (`DeckPickerFloatingActionMenu.kt`);
Gautam Bhetanabhotla (`DisplayDeckNode.kt`); Arthur Milchior (`DeckFilters.kt`);
Timothy Rae (`DeckPickerContextMenu.kt`); Hari Srinivasan
(`DeckPickerMenuContentProvider.kt`); and lukstbit (filtered-deck fragment,
state, and view model). The referenced files declare `GPL-3.0-or-later`.
`apps/anki/lib/l10n/app_en.arb` adds new English UI strings; no upstream
translated strings or visual assets were copied. The screen and tests are
Copyright © 2026 John Tsui under `GPL-3.0-or-later`; root `COPYING` remains
unchanged. See [`docs/DECK_PICKER_UI_GAP_REPORT.md`](docs/DECK_PICKER_UI_GAP_REPORT.md)
for screen-by-screen mapping, accessibility notes, and remaining adapter gaps.

## Anki Core search SQL subset

`packages/anki_search_sql` adapts a limited SQL compilation slice from Anki
Core's `rslib/src/search/sqlwriter.rs` and `rslib/src/search/parser.rs`, pinned
to commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`. It emits boolean,
card/note/notetype ID, deck ID without children, card flag, custom-data
existence and string/number property, and whole-collection predicates with
source-compatible table selection and result SELECT shape. Custom-data keys
and string values are bound in source order; numeric values use float32 SQL
spelling.
Unsupported typed AST variants throw. Text/tag matching, regular expressions,
sorting, database execution, and UI are not included. The upstream files are
Copyright Ankitects Pty Ltd and contributors under GNU AGPL version 3 or later;
their SHA-256 hashes are recorded in `packages/anki_search_sql/SOURCE.sha256`.
The Dart package and tests are Copyright © 2026 John Tsui under
AGPL-3.0-or-later. Root `COPYING` remains byte-identical.

## Cross-platform Card Browser Flutter surface

`apps/anki/lib/card_browser_screen.dart` and its widget tests adapt the shared
Card Browser interaction surface from AnkiDroid 2.25.3 at pinned commit
`d9bf072f814a0c37d30a694192593b31ff2df875`: `CardBrowserFragment.kt`,
`CardBrowserViewModel.kt`, `BrowserMultiColumnAdapter.kt`,
`fragment_card_browser.xml`, and `item_card_browser.xml`. The source files declare
`GPL-3.0-or-later`. The Flutter implementation is Copyright © 2026 John Tsui
and licensed under `GPL-3.0-or-later`. This adaptation copies no Android
resources, assets, or strings; collection/search execution and navigation
remain in an injected host controller. Root `COPYING` is unchanged. See
[ANKIDROID_UPSTREAM.md](ANKIDROID_UPSTREAM.md) for behavior and source locations.

## Card Browser canonical search-string projection

`lib/src/browser_search_string.dart` adapts structured search-node conversion
from AnkiDroid 2.25.3 `SearchRequest.kt`, `SearchFilters.kt`, and
`libanki/Collection.kt` at `d9bf072f814a0c37d30a694192593b31ff2df875`. It uses
the existing Core-derived Dart search AST and canonical writer; no upstream
implementation code is copied. The referenced AnkiDroid files declare
`GPL-3.0-or-later`. The Dart projection and tests are Copyright © 2026 John
Tsui under `GPL-3.0-or-later`; root `COPYING` is unchanged. Source hashes and
behavior boundaries are recorded in `apps/anki/ANKIDROID_SOURCE.sha256` and
`ANKIDROID_UPSTREAM.md`.

## Cross-platform Card Browser preview

The Card Browser preview flow and tests adapt AnkiDroid 2.25.3 at
`d9bf072f814a0c37d30a694192593b31ff2df875`, specifically
`CardBrowserViewModel.kt`, `CardBrowserFragment.kt`, `PreviewerFragment.kt`,
and `PreviewerViewModel.kt`. These files declare `GPL-3.0-or-later`; no Android
implementation, resources, or strings are copied. The shared Flutter code and
tests are Copyright © 2026 John Tsui under `GPL-3.0-or-later`.

Static card HTML uses `flutter_html` 3.0.0, Copyright © 2019–2025 The
flutter_html developers, under MIT; its license is retained verbatim in
`LICENSES/flutter_html-MIT.txt`. Transitive packages added by this renderer are
`html` 0.15.5 and `csslib` 1.0.2, each under BSD 3-Clause, and `list_counter`
1.0.2 under MIT; their license notices are retained in
`LICENSES/html-BSD-3-Clause.txt`, `LICENSES/csslib-BSD-3-Clause.txt`, and
`LICENSES/list_counter-MIT.txt`. The app constrains `html` to 0.15.5 because
`flutter_html` 3.0.0 calls an internal selector API removed in 0.15.7. The
widget renderer is a pure Flutter surface across Android, iOS, Web, Windows,
macOS, and Linux; full JavaScript and media playback parity are not included.
Root `COPYING` remains unchanged. Source pins and SHA-256 values are recorded
in `apps/anki/ANKIDROID_SOURCE.sha256`.

- The shared Deck Picker Custom Study by card state or tag route is informed by
  AnkiDroid 2.25.3 `CustomStudyDialog.kt` (Copyright © 2015 Timothy Rae),
  `CustomStudyViewModel.kt` (Copyright © 2025 lukstbit), `TagLimitFragment.kt`
  (Copyright © 2025 lukstbit), and `TagsDialogViewModel.kt` (Copyright © 2025
  Divyansh Kushwaha), all marked `GPL-3.0-or-later`. The portable search
  projection and Flutter flow are new implementation; no source code is copied.
  See `ANKIDROID_UPSTREAM.md`, “Deck Picker Custom Study by card state or tag
  (Unit55)”, for pinned source hashes and behavioral scope. Root `COPYING` is
  unchanged.

## Collection Notes/Cards text export

`packages/anki_collection_sqlite` now generates collection-backed, in-memory
Notes and Cards tab-separated text using Core's export metadata and record
ordering. Its AGPL-3.0-or-later source mapping and pinned source hashes are
recorded in that package's `NOTICE.md` and `SOURCE.sha256`. Root `COPYING`
remains unchanged.

## Core Unicode 16.0.0 conservative NFC proof data

`apps/anki/lib/core_unicode16_quick_check_data.dart` contains only merged
NFC_QC non-Yes property ranges and nonzero canonical combining-class ranges
derived from Unicode 16.0.0 UCD. Copyright © 2024 Unicode, Inc. The data
is distributed under Unicode License V3, with the full copyright and
permission notice in `LICENSES/Unicode-License-V3.txt`. The original release
is at <https://www.unicode.org/Public/16.0.0/ucd/>. The source SHA-256 values
for DerivedNormalizationProps.txt, UnicodeData.txt and NormalizationTest.txt
are pinned in the offline generator
`apps/anki/tool/generate_core_unicode16_quick_check.py`. The proof uses the
same Unicode 16.0.0 version as the Core's locked unicode-normalization
0.1.24 crate. It rejects NFC Quick_Check Maybe rather than claiming the
input is definitely NFC, so it deliberately rejects some normalized strings.
This is not a normalizer; it is used only as a Core sort-field admission validator.
