# Source and license notice

`web/sqlite3.wasm` is the `sqlite3.wasm` release asset from
[`sqlite3-3.9.1`](https://github.com/simolus3/sqlite3.dart/releases/tag/sqlite3-3.9.1),
matching the locked `sqlite3` Dart package version and SHA-256 digest reported
by that release. The asset URL is
<https://github.com/simolus3/sqlite3.dart/releases/download/sqlite3-3.9.1/sqlite3.wasm>.
It is distributed under MIT. The package is copyright © 2020 Simon Binder.
Its license is reproduced at
`LICENSES/sqlite3-MIT.txt`, and the asset and license checksums are in
`SOURCE.sha256`.

The application code and profile-scoped runtime are Copyright © 2026 John
Tsui and distributed under AGPL-3.0-or-later, matching the linked Anki
collection runtime. The complete license text is in `LICENSE`. This runtime
uses the existing `anki_collection_sqlite` package, whose Anki Core source mappings and notices
are documented in `../../packages/anki_collection_sqlite/NOTICE.md`.

The shared import file picker uses `file_picker` 13.5.0, distributed under
MIT (copyright © 2018 Miguel Ruivo). The resolved package includes its license.
The app uses the package's federated URI/file handle to stream selected bytes
once into the injected collection import callback without buffering the whole
file in app-owned memory.

The app collection lifecycle in `lib/startup_shell.dart` and
`lib/app_collection_callbacks.dart` follows AnkiDroid 2.25.3 startup and
collection-load behavior at
`AnkiDroid/src/main/java/com/ichi2/anki/deckpicker/DeckPickerViewModel.kt:537–566`
and `AnkiDroid/src/main/java/com/ichi2/anki/AnkiActivity.kt:394–430`, pinned
to `d9bf072f814a0c37d30a694192593b31ff2df875`. Collection open/create ordering,
schema checks, migration transaction, and first-create callbacks follow Anki
Core `rslib/src/storage/sqlite.rs:53–90,478–550` at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`, with the stock note-type sequence
from `rslib/src/notetype/stock.rs:21–49`. SHA-256 values are recorded in
`ANKIDROID_SOURCE.sha256`; the app supplies localized strings and invokes the
already-mapped schema/SQLite packages rather than copying upstream source.

The host transport in `rust/anki_core_bridge` links the official Anki Core
backend at `e64c6b1aee3e8d668fb8bbe084beada8e070d985`; the generated descriptor
set, lockfile, and bridge source hashes are recorded in
`rust/anki_core_bridge/SOURCE.sha256`. The bridge retains the upstream
AGPL-3.0-or-later license and copyright header. It does not copy Core algorithms
or modify protocol schemas. See its README for native packaging and Web support
boundaries.

The Card Browser note type, card template, and note sort-field projections in
`lib/collection_card_browser_controller.dart` follow Anki Core
`rslib/src/browser_table.rs`, `rslib/src/notetype/mod.rs`, and `rslib/src/text.rs` at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`, and AnkiDroid's column meanings in
`AnkiDroid/src/main/java/com/ichi2/anki/browser/CardBrowserColumn.kt` at
`d9bf072f814a0c37d30a694192593b31ff2df875`. These source-derived behaviors
and source SHA-256 values are recorded in `ANKIDROID_SOURCE.sha256`. The
shared Dart storage loader is part of the AGPL-3.0-or-later application; the
full license text remains in `LICENSE` and the repository root `COPYING`.

Sort-field text conversion reuses `anki_backend_models`' HTML field-text
helper, which includes the htmlescape 0.3.1 entity table. Its attribution,
license notice, and third-party source hashes are recorded in
`../../packages/anki_backend_models/NOTICE.md` and
`../../packages/anki_backend_models/THIRD_PARTY_SOURCE.sha256`.

Card Browser scheduling values and row metadata in
`lib/browser_row_values.dart` and `lib/collection_card_browser_controller.dart`
are independently implemented from Anki Core's `rslib/src/browser_table.rs`,
`rslib/src/scheduler/timespan.rs`, `rslib/src/scheduler/timing.rs`,
`rslib/src/card/mod.rs`, and `rslib/src/timestamp.rs` at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`, plus AnkiDroid's
`CardBrowserViewModel.kt`, `CardBrowserColumn.kt`, LibAnki `BrowserConfig.kt`,
and `BrowserMultiColumnAdapter.kt` at
`d9bf072f814a0c37d30a694192593b31ff2df875`. The adapter consumes row color but
ignores row font, per-cell RTL, and elision metadata. Core source is
AGPL-3.0-or-later; AnkiDroid source is GPL-3.0-or-later. No upstream code or
Android resource is copied. The app-level implementation and new English strings remain
AGPL-3.0-or-later; root `COPYING` is unchanged. Exact source hashes are in
`ANKIDROID_SOURCE.sha256`. App English timespan resources are sourced from Core's English semantics.
Deck Picker localization copies only the six matching AnkiDroid message resources
documented below; untranslated messages continue to use English.

The semantic Card Browser row color mapping in `lib/card_browser_row_colors.dart`
and its tests adapt AnkiDroid 2.25.3 `BrowserMultiColumnAdapter.kt`, `Flag.kt`,
and its theme/color resources, pinned to `d9bf072f814a0c37d30a694192593b31ff2df875`.
The resolver preserves source colors and precedence, with contrast-safe row text.
The focused Flutter app does not currently expose black/e-ink palettes or pane
focus state; the shared mapping accepts explicit palette and focused-row values.
Source hashes and the full source/license notice are recorded in
`ANKIDROID_SOURCE.sha256` and `../../ANKIIDROID_UPSTREAM.md`. The referenced
Kotlin source is `GPL-3.0-or-later`; the Flutter adaptation and tests are
Copyright © 2026 John Tsui under `GPL-3.0-or-later`. Root `COPYING` is unchanged.

The Deck Picker Create Subdeck action in `lib/deck_picker_screen.dart` and
`lib/deck_picker_repository.dart`, with focused widget/repository tests, follows
AnkiDroid 2.25.3 `DeckPicker.kt`, `CreateDeckDialog.kt`,
`deckpicker/DeckPickerViewModel.kt`, and `libanki/Decks.kt` at
`d9bf072f814a0c37d30a694192593b31ff2df875`. AnkiDroid source is
GPL-3.0-or-later. The Deck Picker screen and tests are Copyright © 2026 John
Tsui under `GPL-3.0-or-later`; the repository adapter keeps its declared
`AGPL-3.0-or-later` license. Exact source hashes and behavior mapping are
recorded in `ANKIDROID_SOURCE.sha256` and `../../ANKIDROID_UPSTREAM.md`. Root
`COPYING` remains unchanged.

The normal-deck daily limits editor in `lib/deck_options_editor.dart`,
`lib/deck_picker_screen.dart`, and `lib/deck_picker_repository.dart` follows
the AnkiDroid 2.25.3 Deck Picker and Deck Options route, plus Anki Core's
`ts/routes/deck-options/DailyLimits.svelte`, `SpinBoxRow.svelte`, route loader,
save button, and deck-options state. The route edits the selected deck's
existing shared preset and keeps other configuration values; filtered decks
continue through their separate filtered-options route. Source hashes,
behavior boundaries, and licenses are recorded in
`ANKIDROID_SOURCE.sha256`, `ANKI_CORE_SOURCE.sha256`, and
`../../ANKIDROID_UPSTREAM.md`.
The AnkiDroid source is GPL-3.0-or-later and the Anki Core source is
AGPL-3.0-or-later. No upstream implementation or localized strings were
copied; root `COPYING` is unchanged.

The shared Deck Options Easy Days controls and warning predicates independently
adapt Anki Core's `EasyDays.svelte`, `EasyDaysInput.svelte`, `DeckOptionsPage.svelte`,
and `lib.ts` at pinned commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`.
Exact Core hashes are recorded in `ANKI_CORE_SOURCE.sha256`. Weekday labels and
warnings are new English app strings. These Flutter files and strings are
Copyright © 2026 John Tsui under `AGPL-3.0-or-later`; no upstream UI or
translated resource strings were copied.

The shared Deck Options FSRS parameter-search editor in
`lib/deck_options_editor.dart`, `lib/deck_picker_screen.dart`, and
`lib/deck_picker_repository.dart` independently adapts Anki Core's
`FsrsOptions.svelte` and `ParamsSearchRow.svelte` behavior, pinned to
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The Core hashes and licensing
mapping are recorded in `../../packages/anki_collection_sqlite/SOURCE.sha256`
and `../../packages/anki_collection_sqlite/NOTICE.md`. No upstream UI code or
localized strings are copied; these Flutter files and strings remain
Copyright © 2026 John Tsui under `AGPL-3.0-or-later`.

`lib/collection_text_export.dart` adapts the text-export option mapping in
AnkiDroid 2.25.3 `BackendExporting.kt` and delegates record generation to
`anki_collection_sqlite.CollectionSqliteStorage.exportText()`. It returns only
in-memory text and a record count; platform file output remains outside this
unit. The pinned AnkiDroid hash is recorded in `ANKIDROID_SOURCE.sha256`, and
Anki Core source attribution and hashes are recorded in
`packages/anki_collection_sqlite/NOTICE.md` and `SOURCE.sha256`. The app
adapter is Copyright © 2026 John Tsui under `AGPL-3.0-or-later`; root
`COPYING` remains unchanged.

Reviewer video playback in `lib/reviewer_video.dart` uses `video_player`
2.14.1 (BSD-3-Clause), `video_player_media_kit` 2.0.0, `media_kit` 1.2.6,
`media_kit_video` 2.0.1, and `media_kit_libs_video` 1.0.7 with its Android
1.3.8, iOS 1.1.4, macOS 1.1.4, Linux 1.2.1, and Windows 1.0.11 platform
packages (MIT). Exact resolved versions and hosted archive SHA-256 values are
in `pubspec.lock`; package license texts are distributed in those archives.
The player uses native media-kit libraries on desktop/mobile and the browser's
HTML video implementation on Web, where codecs and autoplay remain browser
controlled. All targets render the video inline; the Web plugin forces
`playsInline`, while native texture/AVPlayerLayer playback does not emulate the
iOS WebView fullscreen mode. Linux desktop dynamically links system libmpv;
building requires `libmpv-dev` and `libepoxy-dev`, and runtime needs a compatible
libmpv installation. The Flutter adaptation is original AGPL-3.0-or-later code based on
the AnkiDroid mapping and hashes in `ANKIDROID_SOURCE.sha256`; no upstream
source was copied. Flutter additionally tracks raw authored `<video>` elements
in source order; the pinned AnkiDroid `AvTagList` only tracks recognized sound
references and its generated `[sound:video]` tags carry completion hooks. Raw
HTML autoplay requires both the authored attribute and the effective deck
setting; explicit Replay invokes those video items regardless of the markup
attribute. Absolute HTTP(S) sources remain supported; root-relative and
protocol-relative sources resolve against the current HTTP(S) Web origin
(`Uri.base`) and show a nonblocking unavailable state on native targets
without a card origin. `<source>` alternatives are tried in order after
initialization failure; poster URLs use the same origin resolution, and an
unavailable poster does not block playback. Root `COPYING` is unchanged.

The shared Deck Options learning-step input and new-card insertion-order selector in
`lib/deck_options_editor.dart`, `lib/learning_steps.dart`, and
`lib/deck_picker_repository.dart` follow the behavior of Anki Core's
`ts/routes/deck-options/NewOptions.svelte`, `StepsInputRow.svelte`,
`StepsInput.svelte`, `steps.ts`, `choices.ts`, and
`proto/anki/deck_config.proto`, pinned to
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact SHA-256 values are in
`ANKI_CORE_SOURCE.sha256`. Anki Core is AGPL-3.0-or-later. The Dart behavior
and English UI copy are independently authored; no upstream implementation or
localized strings were copied. The app remains AGPL-3.0-or-later and root
`COPYING` is unchanged.

The shared Deck Options editor also supports Anki Core's SM-2 Good and Easy
graduating intervals, preset defaults, and the learning-step warning boundary.
Its behavior follows the pinned `NewOptions.svelte`, `SpinBoxRow.svelte`, and
`deck_config.proto` files at `e64c6b1aee3e8d668fb8bbe084beada8e070d985`;
hashes are recorded in `ANKI_CORE_SOURCE.sha256`. Anki Core is
AGPL-3.0-or-later. The Dart behavior and English UI copy are independently
authored; no upstream implementation or localized strings were copied.

The shared Deck Options editor's sibling bury switches adapt the selected
preset fields from Anki Core's `BuryOptions.svelte`, `DeckOptionsPage.svelte`,
`proto/anki/deck_config.proto`, and `rslib/src/deckconfig/mod.rs` at pinned
commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Their SHA-256 hashes are
recorded in `ANKI_CORE_SOURCE.sha256`. Anki Core is AGPL-3.0-or-later. The Dart
behavior and English UI copy are independently authored; no upstream
implementation or localized strings were copied. The app remains
AGPL-3.0-or-later and root `COPYING` is unchanged.

The shared Deck Options lapse fields independently adapt Anki Core's
`LapseOptions.svelte`, `choices.ts`, `DeckOptionsPage.svelte`,
`proto/anki/deck_config.proto`, and `rslib/src/deckconfig/mod.rs` at pinned
commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Their SHA-256 hashes are
recorded in `ANKI_CORE_SOURCE.sha256`. The existing collection package provides
the selected-preset undoable storage transaction. Anki Core is
AGPL-3.0-or-later. Flutter behavior and English UI copy are independently
authored; no upstream implementation or localized strings were copied. Root
`COPYING` is unchanged.

The shared Deck Options display-order controls and selected-preset persistence
adapt the field definitions, choice mapping, defaults, and dynamic sort-order
behavior in Anki Core's `DisplayOrder.svelte`, `choices.ts`,
`DeckOptionsPage.svelte`, `proto/anki/deck_config.proto`, and
`rslib/src/deckconfig/mod.rs`, pinned at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact SHA-256 values are recorded
in `ANKI_CORE_SOURCE.sha256` and `packages/anki_collection_sqlite/SOURCE.sha256`.
Anki Core is AGPL-3.0-or-later. The Flutter implementation, English UI copy,
and storage adaptation are independently authored; root `COPYING` is
unchanged.

The shared Deck Options historical-retention control adapts Anki Core's
`AdvancedOptions.svelte`, `DeckOptionsPage.svelte`, and
`SpinBoxFloatRow.svelte`; its default, UI range, storage validation, config
field, label, and tooltip follow `rslib/src/deckconfig/mod.rs`,
`proto/anki/deck_config.proto`, and `ftl/core/deck-config.ftl`, pinned at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact SHA-256 hashes are recorded
in `ANKI_CORE_SOURCE.sha256` and `packages/anki_collection_sqlite/SOURCE.sha256`.
The English label “Historical retention” and its help text are copied from the
pinned Fluent resource. Anki Core is AGPL-3.0-or-later; the Flutter control and
storage adapter are independently authored. Root `COPYING` is unchanged.

The shared Deck Options audio switches adapt `AudioOptions.svelte`,
`DeckOptionsPage.svelte`, `proto/anki/deck_config.proto`, and
`rslib/src/deckconfig/mod.rs` from Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact source hashes are recorded
in `ANKI_CORE_SOURCE.sha256` and `packages/anki_collection_sqlite/SOURCE.sha256`.
Anki Core is AGPL-3.0-or-later. The Dart UI copy and storage adapter are
independently authored; root `COPYING` is unchanged.

The shared Deck Options timer controls follow Anki Core's `TimerOptions.svelte`
and its selected-preset defaults/save behavior in `DeckOptionsPage.svelte`,
`proto/anki/deck_config.proto`, and `rslib/src/deckconfig/mod.rs`, pinned at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. English labels and warnings follow
the pinned Core Fluent sources. Exact SHA-256 values are recorded in
`ANKI_CORE_SOURCE.sha256` and `packages/anki_collection_sqlite/SOURCE.sha256`.
Anki Core is AGPL-3.0-or-later. The Flutter implementation and English UI copy
are independently authored; root `COPYING` is unchanged.

The shared Deck Options advanced settings adapt Core's maximum review interval
and SM-2 interval modifiers (`initialEase`, `easyMultiplier`,
`intervalMultiplier`, `hardMultiplier`, and `lapseMultiplier`) from
`AdvancedOptions.svelte`, `DeckOptionsPage.svelte`, `SpinBoxRow.svelte`,
`proto/anki/deck_config.proto`, and `rslib/src/deckconfig/mod.rs` at pinned
commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Labels, help text, and the
maximum-interval warning follow Core's Fluent sources. Exact hashes are in
`ANKI_CORE_SOURCE.sha256` and `packages/anki_collection_sqlite/SOURCE.sha256`.
Anki Core is AGPL-3.0-or-later; this Flutter UI, English copy, and storage
adaptation are independently authored. Root `COPYING` is unchanged.

The shared Deck Options FSRS ignore-before date control and its English help and
count text follow Anki Core commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`,
including `AdvancedOptions.svelte`, `DateInput.svelte`, `DeckOptionsPage.svelte`,
and `ftl/core/deck-config.ftl`. The cutoff count behavior follows Core's
`DeckConfigService`, storage count query, and date conversion. SHA-256 source
records are in `ANKI_CORE_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`. Anki Core is licensed under
AGPL-3.0-or-later. The Flutter UI and collection adapter are independently
implemented.

The collection-wide Custom scheduling editor follows Anki Core's
`CardStateCustomizer.svelte`, `AdvancedOptions.svelte`, `DeckOptionsPage.svelte`,
`lib.ts`, and English Fluent resource at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact source hashes are recorded in
`ANKI_CORE_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`. Anki Core is licensed under
AGPL-3.0-or-later; the Flutter UI, English copy, and storage adaptation are
independently authored. Root `COPYING` is unchanged.


The Flutter Deck Picker exposes source translations for six exact string matches:
`search_decks`, `menu_add`, `new_dynamic_deck`, `create_subdeck`,
`dialog_cancel`, and `dialog_ok`. Values come from the locale-specific
`AnkiDroid/src/main/res/values*/01-core.xml`, `02-strings.xml`, and
`03-dialogs.xml` resources at commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. Locale-specific values not
present in the pinned source fall back to English; Flutter framework widgets also
use English framework labels when no matching framework locale exists. Resource hashes are listed in
`ANKIDROID_SOURCE.sha256`; AnkiDroid source translations are GPL-3.0-or-later,
and the Flutter adaptation remains under its declared license. Root `COPYING`
is unchanged.

### Note Editor source localization

The Note Editor's localized titles, tag controls, deck search, editor actions,
and save status use translated AnkiDroid 2.25.3 resource values from
`01-core.xml`, `02-strings.xml`, `03-dialogs.xml`, and `07-cardbrowser.xml`,
pinned to `d9bf072f814a0c37d30a694192593b31ff2df875`. The checked-in extraction
manifest at `test/data/note_editor_localization_manifest.json` records the
source paths and SHA-256 hashes for each locale's copied values, plus source
English fallbacks. Four validation messages also map to Anki Core's
`ftl/core/adding.ftl` and `ftl/core/notetypes.ftl`, pinned to
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`; that checkout provides only the
English FTL resources. AnkiDroid translations are GPL-3.0-or-later and Anki
Core source is AGPL-3.0-or-later. The app's ARB catalog retains its existing
license. No upstream implementation code was copied, and root `COPYING` is
unchanged.


### Reviewer voice localization

Voice control and permission-denied translations are taken from AnkiDroid
2.25.3 pinned at `d9bf072f814a0c37d30a694192593b31ff2df875`; exact locale
resource IDs and SHA-256 hashes are recorded in `ANKIDROID_SOURCE.sha256`, and
the mapping and fallback limits are documented in `../../ANKIDROID_UPSTREAM.md`.
AnkiDroid source translations are GPL-3.0-or-later. Apple microphone purpose strings are adapted for the 39 supported locales
with translated pinned `microphone_permission_explanation` resources; they
describe temporary review voice recording and omit the separate card-audio
feature. Other locales retain the English purpose fallback. The app's
localization resources retain their existing app license. No upstream code was
copied, and no recordings are stored in note fields.

### Reviewer study controls localization

Reviewer title, Show answer, Again/Hard/Good/Easy, and Timebox copy use the
matching AnkiDroid 2.25.3 `studyoptions_start`, `show_answer`, `ease_button_*`,
`timebox_reached_title`, `timebox_reached`, `in_minutes`, and
`dialog_continue` resources. The localized resources are read from the pinned
`values*` folders in `01-core.xml`, `02-strings.xml`, and `03-dialogs.xml`;
their exact SHA-256 values are in `ANKIDROID_SOURCE.sha256`. Timebox card and
minute counts use ICU plurals with the source locale's categories and preserve
the source placeholder roles. The pinned Santali `timebox_reached` text uses
`1$d` where its plural semantics identify the card-count placeholder; the ARB
restores `{reps}` so the count is rendered. Bengali, Turkish, and Uzbek source
messages redundantly repeat the minute unit when combined with `in_minutes`;
their ICU duration branches carry the correctly inflected unit once. The
Macedonian `other` source body repeats the same sentence, so its ARB keeps one
copy. Resource locale aliases are
retained only when they identify the same language (`iw`/Hebrew, `ind`/Indonesian,
`tgl`/Tagalog). Filipino (`fil`) uses its matching `values-fil` resources;
Tagalog (`tl`) uses the legacy `values-tgl` resources. Regional resources are
not substituted for generic Portuguese or Chinese ARBs.

No semantically exact source resource was found for the no-cards state, action
failure, auto-advance label or feedback, question/answer timer reminders or
timer description, or the Timebox Finish action. These values keep their
English fallback. The translated app ARBs retain their existing app license;
no upstream implementation code was copied.


The Media Check missing-media tag values in app ARBs are copied from the
pinned Anki Core localization catalog at commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Values containing whitespace in the Core translations for Farsi, Hebrew,
Korean, Uyghur and Ukrainian replace spaces with hyphens to meet Core's
explicit no-whitespace tag requirement. Exact SHA-256 values for the Core
English template and imported locale resources are listed in
`ANKI_CORE_SOURCE.sha256`. No Core implementation code was copied.
