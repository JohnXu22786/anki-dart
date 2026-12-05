# Source and license notice

The shared review-queue primitives adapt `QueueEntry`, intraday learning
ordering, cutoff selection and learning-card requeue behavior from
`rslib/src/scheduler/queue/{entry.rs,learning.rs}`, and the two-list selection
ratio from `rslib/src/scheduler/queue/builder/intersperser.rs`, at the pinned
Anki Core commit below. Source digests are recorded in `SOURCE.sha256`. This
package slice is limited to deterministic entry mapping, sorting, cutoff
selection, requeue mechanics and queue interspersing with caller-supplied time
values. Collection-backed due selection, scheduler execution and counts,
full load-balancer context assembly, answer persistence and undo, and Reviewer
UI remain outside this boundary for later units.

`admitQueueCandidates()` also adapts Core's queue-builder gathering and limit
behavior from `rslib/src/scheduler/queue/builder/{gathering.rs,burying.rs,mod.rs}`,
`rslib/src/scheduler/queue/mod.rs`, and `rslib/src/decks/limits.rs`. It accepts
ordered, already gathered candidates, explicit scheduler timestamps, current
and parent deck capacities, and per-note bury modes. Previously gathered
intraday cards seed bury state without being added to this result. It admits
interday learning before reviews and new cards, shares review limits between
interday learning and reviews, accumulates sibling bury modes in source
encounter order, and preserves the sorted and by-deck new-card traversal stop
behavior. It also applies Core's configurable review-to-new limit coupling at
the root and each deck/parent when review cards are admitted. SQL
candidate queries and sorting, daily due-count calculation, load balancing,
collection-backed limit construction, and scheduler execution remain outside
this pure slice. It copies no upstream implementation.

`sortNewQueueCandidates()` and `composeMainQueue()` adapt new-card sorting,
main-queue entry conversion, and the two-stage review/interday-learning/new
composition from `rslib/src/scheduler/queue/builder/sorting.rs`,
`rslib/src/scheduler/queue/builder/mod.rs`, and
`rslib/src/scheduler/queue/entry.rs`. The sort uses Core's signed 64-bit
little-endian FNV hashing with elapsed days as salt, and stable input-order tie
handling. Gathered review and day-learning order, sort policy, and both mix
policies are caller supplied. Queue gathering, intraday learning, SQL access,
counts, scheduling configuration reads, and scheduler execution remain outside
this pure slice. It copies no upstream implementation.

This package ports Anki Core Card and Note domain values, protobuf conversions,
field checksum, field normalization, Note::fix_field_count, note preparation,
and HTML/media-aware field text behavior from `rslib/src/card/mod.rs`,
`rslib/src/card/service.rs`, `rslib/src/notes/mod.rs`, `rslib/src/storage/note/mod.rs`, and `rslib/src/text.rs`; duplicate Note first-field checks use the checksum-filtered storage query contract; note field validation and cloze parsing use `rslib/src/notes/mod.rs`, `rslib/src/cloze.rs`, `rslib/src/notetype/mod.rs`, `rslib/src/template.rs`, `rslib/src/text.rs`, and `proto/anki/notes.proto`.
field emptiness and Note field-presence behavior from `rslib/src/template.rs` and
`rslib/src/notes/mod.rs`; Notetype, NoteField
and CardTemplate values, conversions, and default configuration assets from
`rslib/src/notetype/mod.rs`, `rslib/src/notetype/service.rs`,
`rslib/src/notetype/fields.rs`, `rslib/src/notetype/templates.rs`,
`rslib/src/notetype/styling.css`, `rslib/src/notetype/cloze_styling.css`,
`rslib/src/notetype/header.tex`, `rslib/src/notetype/stock.rs`,
`rslib/src/image_occlusion/notetype.rs`, and
`rslib/src/image_occlusion/notetype.css`; Deck and DeckConfig values and
conversions from `rslib/src/decks/mod.rs`, `rslib/src/decks/name.rs`,
`rslib/src/decks/service.rs`, `rslib/src/deckconfig/mod.rs`, and
`rslib/src/deckconfig/service.rs`; RevlogId, RevlogEntry, review kind values,
protobuf conversions, and scheduling/statistics helpers from
`rslib/src/revlog/mod.rs`, `rslib/src/stats/service.rs`, and
`proto/anki/stats.proto`; media metadata values from `rslib/src/media/mod.rs`
and `rslib/src/sync/media/database/client/mod.rs`; and collection config entry
and scheduler version values from `rslib/src/config/mod.rs` at commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985` of
[ankitects/anki](https://github.com/ankitects/anki). The upstream source is
copyright Ankitects Pty Ltd and contributors and licensed under the GNU Affero
General Public License, version 3 or later. `SOURCE.sha256` records digests of
the exact upstream source files.

The package's Dart implementation is distributed under the same AGPL-3.0-or-
later license. Random-value constructors use an injected unsigned 64-bit
source so results remain deterministic and platform neutral:
`Note.newNote()` encodes a base91 GUID, while `NoteField.newField()` and
`CardTemplate.newTemplate()` assign the upstream random config IDs.
`Notetype.ankiDefault()`, `Notetype.defaultConfig()`, and
`Notetype.clozeConfig()` include the pinned default CSS and LaTeX header/footer
assets recorded in `SOURCE.sha256`. `StockNotetypeFactory` implements Anki
Core's Basic, Basic (type answer), Basic (and reversed), Basic (optional
reversed), Cloze, and Image Occlusion note types, while accepting translated
names from its caller. Image Occlusion collection operations and bundled
stock-name translation catalogs remain outside this slice. Field and template
name cleanup, NFC normalization, and duplicate-name suffixing follow the
pinned notetype sources. Name uniqueness uses full Unicode 12.1.0 case folding,
matching the generated table embedded by pinned `unicase 2.6.0`, from
`Unicode 12.1.0 CaseFolding.txt`; its digest is recorded in
`UNICODE_CASEFOLD.sha256` and the data is covered by the repository's Unicode
License V3 text at `LICENSES/Unicode-License-V3.txt`. Deck and DeckConfig models
include stored values, conversions, and pinned defaults. Media metadata and
collection configuration values are also included. `Note.prepareForUpdate()`
ports Anki Core's preparation sequence for field-count validation, field cleanup,
first-field checksum, and configured sort-field derivation. HTML field text
stripping preserves media filenames and follows Core's entity behavior. The
HTML named-entity table in `lib/src/html_entities.dart` is adapted from
`htmlescape` 0.3.1 by Viktor Dahl, licensed under Apache-2.0, MIT, or MPL-2.0;
the package includes the Apache-2.0 license text. Its source digest is recorded
in `THIRD_PARTY_SOURCE.sha256`. This package does not change the root `COPYING`
file. The field-empty predicate matches Anki Core's ASCII whitespace and empty
`br`/`div` tag syntax; `Note.nonEmptyFields()` pairs values to Notetype fields in
source order and returns a set of names, omitting values with no matching field.

The `Tag` value model follows `rslib/src/tags/mod.rs` at the pinned Anki Core commit; its SHA-256 is recorded in `SOURCE.sha256`.

`ReviewCardState.nextStates()` ports the review-state transition and interval
calculation from `rslib/src/scheduler/states/review.rs`, including the review
fuzz rules from `states/fuzz.rs` and the `LearningSteps` failure-delay inputs
from `states/steps.rs`. It accepts scheduler configuration and deterministic
fuzz. Passing review intervals may also use an optional load-balancer interval
resolver after multipliers and bounds; a null result uses ordinary fuzz, and
early reviews bypass the resolver. Hosts may supply FSRS next intervals/memory
directly, or provide the current memory state, elapsed days, desired retention,
and exact parameters for the pure FSRS 5.2.0 per-rating calculation. Queue construction, persistence,
parameter training, and answer execution remain host-owned. The per-card
memory-state calculation is described below.
The adaptation follows Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`; exact source hashes are recorded in
`SOURCE.sha256`. Core is Copyright Ankitects Pty Ltd and contributors and is
licensed under AGPL-3.0-or-later. This package and the adaptation retain the
same license; root `COPYING` is unchanged.

The resolver integrates the pure `ReviewState` interval path with the existing
`LoadBalancer::find_interval()` port without constructing collection context
or applying the chosen interval to persisted card state. Collection/scheduler
context assembly, answer-time cache mutation, persistence, transactions/undo,
application call-site wiring, and Reviewer UI remain outside this unit.

`LearningCardState`, `NewCardState`, and `RelearningCardState` port Core's pure
Again/Hard/Good/Easy state calculations from
`rslib/src/scheduler/states/{learning.rs,relearning.rs,new.rs,normal.rs,steps.rs,mod.rs,fuzz.rs,review.rs}`
at the same pinned commit. Learning step arrays, review intervals, deterministic
fuzz, and FSRS next intervals/memory are explicit inputs. Queue construction,
answer persistence, FSRS calculation, and collection mutation remain outside
this package slice. `RelearningCardState.fromCard()` additionally projects the
stored Relearn card's paired current learning/review states from explicit
Core-resolved timing while preserving the interval, ease, lapses, and memory
fields. The source files' hashes are recorded in `SOURCE.sha256`.

`computeFsrsMemoryState()` ports Core's per-card review-log projection,
truncated-history SM-2 starting-state inference, and memory-state calculation
from `rslib/src/scheduler/fsrs/memory_state.rs` and
`rslib/src/scheduler/fsrs/params.rs` at the pinned Anki Core commit. It follows
the `fsrs` 5.2.0 dependency pinned by that commit's `Cargo.lock` (crate SHA-256
`cab5f80c16d1d07e492a6828478ecb9f379f142ba6f19fa3b7955edd180ddc2e`), including
parameter defaults and legacy lengths, decay selection, parameter clipping,
FSRS recurrence, and its Float32 behavior. The mapped FSRS source files and Core
files are listed in `SOURCE.sha256`; the crate archive is recorded in
`THIRD_PARTY_SOURCE.sha256`. Anki Core remains Copyright Ankitects Pty Ltd and
contributors, licensed under AGPL-3.0-or-later. The adapted FSRS algorithm
source is Copyright Open Spaced Repetition and licensed under BSD-3-Clause;
its license text is included at `LICENSES/BSD-3-Clause-FSRS.txt`. This is only
the deterministic per-card calculation: FSRS parameter training, bulk updates,
collection and revlog queries, transactions, bulk rescheduling, queue
construction, and review-session orchestration remain host-owned. The
`computeFsrsNextStates()` and `computeFsrsNextInterval()` APIs compute only the
deterministic memory state and raw interval; interval limits, fuzz, and
short-term queue decisions stay with `ReviewCardState.nextStates()` and its
caller-supplied context.

`computeFsrsTrainingItems()` ports Core's training-mode revlog filtering and
FSRS-item projection from `rslib/src/scheduler/fsrs/params.rs`. It accepts
already grouped per-card histories and explicit cutoff/day-boundary timestamps,
then returns ordered review prefixes and Core's filtered-review count. This is
data preparation only: FSRS parameter optimization, collection queries,
progress reporting, and collection/card updates remain outside the package.
Training-item projections use the same pinned Core source and FSRS 5.2.0
provenance recorded above; no upstream implementation is copied into product
files.

`weightFsrsTrainingItemsByRecency()` adapts the recency-weight assignment from
`fsrs-5.2.0/src/dataset.rs::recency_weighted_fsrs_items()`. It accepts items
already ordered by review timestamp, preserves their order and associations,
and matches Core's Float32 arithmetic. The source file hash and crate archive
hash are recorded in `SOURCE.sha256` and `THIRD_PARTY_SOURCE.sha256`.

`packFsrsTrainingBatch()` adapts `fsrs-5.2.0/src/dataset.rs::FSRSBatcher::batch()`
to immutable, caller-ordered values with Burn-compatible sequence-major
histories. Shuffle, data-loader iteration, and model training remain outside
this helper; the source file digest is recorded in `SOURCE.sha256`.

`orderFsrsTrainingBatchesByIndices()` adapts the shuffled-index lookup used by
`fsrs-5.2.0/src/dataset.rs::ShuffleDataLoader::iter()`, returning immutable
existing batch values in index order after validating a complete permutation.
The source file digest is recorded in `SOURCE.sha256`.

`FsrsTrainingBatchIterator` and its immutable progress snapshots adapt
`fsrs-5.2.0/src/batch_shuffle.rs::ShuffleDataLoaderIterator::next()` and
`progress()`. The iterator snapshots the validated order from
`orderFsrsTrainingBatchesByIndices()`, returns one existing batch per call, and
reports the current cursor and ordered batch count. The source file and crate
archive digests are recorded in `SOURCE.sha256` and
`THIRD_PARTY_SOURCE.sha256`. The upstream FSRS crate is Copyright Open Spaced
Repetition and licensed under BSD-3-Clause; see `LICENSES/BSD-3-Clause-FSRS.txt`.

`sortFsrsTrainingItemsByReviewLength()` adapts
`fsrs-5.2.0/src/dataset.rs::sort_items_by_review_length()` using cached review
counts and stable ascending order. The returned immutable list preserves each
weighted item instance; the source file digest is recorded in `SOURCE.sha256`.
`sortAndChunkFsrsTrainingItemsByReviewLength()` composes that ordering with
`fsrs-5.2.0/src/batch_shuffle.rs::BatchTensorDataset::new()` consecutive
`chunks(batch_size)` batching; the source file digest is recorded in
`SOURCE.sha256`.
The upstream FSRS crate is Copyright Open Spaced Repetition and licensed under
BSD-3-Clause; see `LICENSES/BSD-3-Clause-FSRS.txt`.

`EasyDay`, `parseEasyDaysPercentages()`, and
`calculateEasyDaysModifiers()` adapt Core's easy-day classification,
percentage parsing, and review-load normalization from
`rslib/src/scheduler/states/load_balancer.rs` at the pinned Anki Core commit.
The modifier calculation takes explicit weekdays and review counts and
preserves Core's Float32 arithmetic and zip behavior. `buildEasyDaysPercentages()`
projects the stored config map to parsed easy-day values while preserving each
config ID; it does not resolve decks to configs or access storage.

`IntervalLoadCandidate` and `calculateIntervalLoadWeight()` adapt Core's
per-interval formula from the same source. They take the target interval,
review count, sibling modifier, and easy-day modifier explicitly, and preserve
the formula's Float32 arithmetic. Sibling search, card-history reads,
configuration lookup, and scheduler integration remain outside this port. The
source file's hash is recorded in `SOURCE.sha256`; Anki Core is Copyright
Ankitects Pty Ltd and contributors and licensed under AGPL-3.0-or-later.

`calculateSiblingDayModifiers()` adapts Core's sibling-day neighborhood
factors from the same `load_balancer.rs` source. It accepts an inclusive
interval window and caller-supplied sibling day indices in the 99-day cache.
It deduplicates and processes indices in ascending order, and preserves Core's
Float32 factor and multiplication rounding. `calculateSiblingModifiers()`
searches the 99 day buckets from every supplied deck-config preset for a
nullable note ID, deduplicates matching day indices, then applies the
neighborhood factors through `calculateSiblingDayModifiers()`. Each preset
must contain exactly 99 buckets. These helpers do not derive calendar days,
read card history, or integrate the scheduler. Weighted selection is provided
separately by `selectWeightedInterval()` below. The helpers do not implement
full load balancing. The existing source hash in `SOURCE.sha256` also covers
these helpers, and root `COPYING` remains unchanged.

`LoadBalancerDay` ports Core's private per-day card/note collection and
membership lookup methods from the same source. It accepts explicit signed
64-bit card and note IDs, tracks note membership while cards are added and
removed, and keeps its collections private. Cross-day sibling search (added by
`calculateSiblingModifiers()` above), time and date derivation, and scheduler
integration remain outside this helper; it does not implement full load
balancing. The existing `load_balancer.rs` source hash in `SOURCE.sha256`
covers this helper as well.

`selectWeightedInterval()` adapts Core's `select_weighted_interval()` from the
same `rslib/src/scheduler/states/load_balancer.rs` source. It reuses the
Float32 weight helper above and reproduces `WeightedIndex<f32>` selection with
rand 0.9.4, rand_chacha 0.9.0, and rand_core 0.9.3, including
`StdRng::seed_from_u64()`'s PCG32 seed expansion and ChaCha12 stream. StdRng is
version-sensitive; the Dart behavior is pinned to those versions. The crate
archives and SHA-256 values are listed in `THIRD_PARTY_SOURCE.sha256`. Rand is
licensed under MIT or Apache-2.0; applicable license texts are included in
`LICENSES/`. This helper selects among caller-supplied candidates only; load
balancer orchestration, preset storage/configuration, date and weekday
derivation, and scheduler wiring remain outside this package.

`intervalToWeekday()` adapts Core's `interval_to_weekday()` from the same
`rslib/src/scheduler/states/load_balancer.rs` source. It applies the
`(interval - 1) * 86,400` second offset to the absolute Unix timestamp before
projecting it to the machine's local timezone and returning a Monday-based
weekday index. It accepts the scheduler's absolute `nextDayAt` timestamp and
validates Core's nonzero u32 interval domain. Full timezone/date scheduling
context, preset storage/configuration, load-balancer orchestration, and
scheduler wiring remain outside this helper. The pinned source hash above also
covers this adaptation; root `COPYING` is unchanged.

`findLoadBalancedInterval()` composes Core's pure
`LoadBalancer::find_interval()` behavior from
`rslib/src/scheduler/states/load_balancer.rs` with
`constrained_fuzz_bounds()` from `rslib/src/scheduler/states/fuzz.rs`, at the
pinned Anki Core commit. It accepts preloaded 99-day caches and seven-day
easy-day values keyed by deck-config ID, an absolute `nextDayAt` timestamp,
the selected config and nullable note ID, interval bounds, and an optional
unsigned 64-bit fuzz seed. The selected preset supplies review counts and
easy-day weighting; sibling days are searched across all presets. The existing
source digests cover both upstream files; no source hash or root `COPYING`
entry changes. The collection adapter's `buildLoadBalancerCache()` now reads
and groups card history using caller-supplied day and deck mapping. Timezone
input construction, preset/deck mapping resolution, persisted scheduling,
scheduler wiring, answer/reviewer UI, and full cross-platform review
integration remain outside this helper.

`LoadBalancerCache.fromHistory()` adapts the cache-construction portion of
Core's `LoadBalancer::new()` from the same pinned `load_balancer.rs`. It groups
the caller's ordered 99 buckets of `(card ID, note ID, deck ID)` rows by the
provided deck-to-config map, skips rows without a mapping, creates preset
buckets only for presets with mapped cards, and projects easy-day settings for
every supplied config. It performs no database reads or date calculation; the
caller still supplies the history, day range, deck mapping, and stored config
map. Cache mutation, scheduler integration, and Reviewer behavior remain
outside this helper. The existing pinned source hash covers this adaptation;
root `COPYING` is unchanged.

`LoadBalancerCache.addCard()` and `removeCard()` adapt Core's in-memory cache
bookkeeping from the same `LoadBalancer` implementation. Addition updates a
known preset/day bucket only; removal searches every preset and cached day,
preserving note membership while other cards for that note remain. These
methods do not persist scheduling changes or connect the cache to a scheduler
or Reviewer. The existing pinned source hash covers this adaptation.

`ReviewCardState.fromCard()` adapts the Review arm of
`CardStateUpdater::normal_study_state()` from
`rslib/src/scheduler/answering/current.rs` at Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The caller supplies Core's already
resolved effective due value and collection day from the same timing snapshot;
filtered-deck due resolution remains caller-owned. The projection preserves the
stored review interval, ease factor, lapses, and memory state, and follows Core's
signed integer casts and nonnegative elapsed-day clamp. The source SHA-256 is
recorded in `SOURCE.sha256`. Core is Copyright Ankitects Pty Ltd and
contributors and licensed under AGPL-3.0-or-later. This adaptation retains the
same license; root `COPYING` is unchanged.

`LearningCardState.fromCard()` adapts the Learn arm of
`CardStateUpdater::normal_study_state()` from
`rslib/src/scheduler/answering/current.rs` at Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. It projects the stored remaining
step count and memory state while preserving the caller's Core-resolved current
step delay and elapsed seconds. Step timing, fuzz, filtered-deck resolution, and
current Review state remain outside this pure projection. The source SHA-256 is
recorded in `SOURCE.sha256`. Core is Copyright Ankitects Pty Ltd and
contributors and licensed under AGPL-3.0-or-later. This adaptation retains the
same license; root `COPYING` is unchanged.

`ReviewSchedulingContext.withDeckConfig()` adapts the scheduler-field
projection in `CardStateUpdater::state_context()` and its `learn_steps()` /
`relearn_steps()` helpers from `rslib/src/scheduler/answering/mod.rs`, using
Core-normalized `DeckConfig` values. The existing `rslib/src/deckconfig/mod.rs`
source digest records the Core defaulting/validation provenance. The adaptation
copies step values into the context and retains caller-owned runtime inputs; it
does not implement config normalization or collection selection. Source
digests are recorded in `SOURCE.sha256`. Core is Copyright Ankitects Pty Ltd
and contributors and licensed under AGPL-3.0-or-later; the adaptation retains
the same license.


The platform-neutral browser card-template renderer also follows Anki Core's
`rslib/src/template.rs`, `rslib/src/template_filters.rs`, `rslib/src/cloze.rs`,
`rslib/src/text.rs`, `rslib/src/browser_table.rs`,
`rslib/src/notetype/render.rs`, `rslib/src/notetype/templates.rs`,
`rslib/src/storage/card/mod.rs`, and
`rslib/src/card_rendering/{mod.rs,parser.rs,writer.rs}` at the same pinned
Anki Core commit. These files' SHA-256 digests are included in
`SOURCE.sha256`. Browser template failures and cases not represented by this
renderer return an explicit unavailable result; the app applies Core's
`html_to_text_line(..., true)` projection to successful rendered sides.
Missing selected cloze ordinals and Core-reported template errors are
represented as unavailable rows because this slice does not port Core's
localized template-rendering error catalogue. Incomplete handlebars that Core
tokenizes as literal text are preserved verbatim, matching Core's lexer.

`FilteredPreviewState` and `FilteredPreviewSchedulingStates` adapt Core's
filtered preview current state and answer delays from
`rslib/src/scheduler/states/preview_filter.rs`, with current-state construction
from `rslib/src/scheduler/answering/current.rs`, at the pinned Anki Core
commit. Caller-supplied u32 delays remain explicit; zero-delay answer outcomes
and Easy finish the preview, while the current preview state stays unfinished
even at zero seconds. Collection lookup, filtered-deck delay resolution,
search/limits, and rescheduling remain outside this pure transition. Source
hashes are recorded in `SOURCE.sha256`. Core is Copyright Ankitects Pty Ltd and
contributors and licensed under AGPL-3.0-or-later; this adaptation retains the
same license.

`revlogEntryFromCardAnswer()` adapts Core's `RevlogEntryPartial` construction
from `rslib/src/scheduler/answering/revlog.rs`, interval conversion from
`rslib/src/scheduler/states/interval_kind.rs`, and state interval/review-kind
semantics from the corresponding scheduler state sources at the pinned Anki
Core commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The protocol shape is
defined by `proto/anki/scheduler.proto`. All source digests are recorded in
`SOURCE.sha256`. Core is Copyright Ankitects Pty Ltd and contributors and
licensed under AGPL-3.0-or-later; this adaptation retains the same license,
and root `COPYING` is unchanged.

`clipFsrsParameters()` adapts the parameter bounds and relearning-step
constraint from `fsrs-5.2.0/src/parameter_clipper.rs`, with `S_MIN`, `D_MIN`,
and `D_MAX` from `simulation.rs` and `INIT_S_MAX` from
`parameter_initialization.rs`. The exact upstream source digests are recorded
in `SOURCE.sha256`; this independent Dart implementation does not copy
upstream source code. The clipping formula preserves Float32 operation order;
transcendental results can differ by a small amount from Rust because Rust's
`f32::powf` precision is unspecified and platform-dependent.

`seededStdRngFuzzFactor()` reproduces rand 0.9.4's
`UniformFloat<f32>::sample_single_inclusive()` sample used by Core's
`get_fuzz_factor()`. It reuses the pinned `rand_chacha` 0.9.0 and `rand_core`
0.9.3 `StdRng` stream recorded in `THIRD_PARTY_SOURCE.sha256`; only the
high-23-bit Float32 construction is implemented. Those crates are dual
licensed under Apache-2.0 or MIT.

`FsrsTrainingBatchShuffle` adapts FSRS 5.2.0 `ShuffleDataLoader::iter()` and
rand 0.9.4 `SliceRandom::shuffle()` with its `IncreasingUniform` chunking and
default biased Canon `u32 random_range` correction. It reuses the same pinned
`StdRng` implementation and third-party crate archives recorded in
`THIRD_PARTY_SOURCE.sha256`. The pinned rand source digests are
`rand-0.9.4/src/seq/slice.rs` (`8212a23bbc284b74b981ef8d5fc177c460926415f9d747a5a127453b7fa0f9e2`),
`rand-0.9.4/src/seq/increasing_uniform.rs`
(`73b1bf2b30c4e5972f2e902dbb30b90518006bae7eb2628d1ab2547eaeca8ea3`), and
`rand-0.9.4/src/distr/uniform_int.rs`
(`1fb3ade156995a45b33853c04eb28c4031d7b0f73e731145182adb69de0c5880`). Rand
is dual licensed under Apache-2.0 or MIT, with the applicable license texts
included in `LICENSES/`.

`applyNewCardAnswerState()` adapts the Normal/New Card state update from
`rslib/src/scheduler/answering/learning.rs::apply_new_state()` and the reps
increment from `apply_normal_study_state()` at Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The generated scheduling protocol
shape is defined by `proto/anki/scheduler.proto`; source digests are recorded in
`SOURCE.sha256`. The helper only applies a generated Normal/New answer to an
immutable Card snapshot and takes nullable desired retention as an explicit caller input.
Core is Copyright Ankitects Pty Ltd and contributors and licensed under
AGPL-3.0-or-later; this adaptation retains the same license, and root `COPYING`
is unchanged.

`applyReviewCardAnswerState()` adapts the Normal/Review Card state update from
`rslib/src/scheduler/answering/learning.rs::apply_review_state()` and the reps
increment from `apply_normal_study_state()` at Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The generated scheduling protocol
shape is defined by `proto/anki/scheduler.proto`; source digests are recorded in
`SOURCE.sha256`. The helper applies only a generated Normal/Review answer to an
immutable Card snapshot and takes due day and nullable desired retention as
explicit caller inputs. Core is Copyright Ankitects Pty Ltd and contributors
and licensed under AGPL-3.0-or-later; this adaptation retains the same license,
and root `COPYING` is unchanged.

`applyRelearningCardAnswerState()` adapts the Normal/Relearning Card state
update from `rslib/src/scheduler/answering/learning.rs::apply_relearning_state()`
and the reps increment from `apply_normal_study_state()` at Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The generated scheduling protocol
shape is defined by `proto/anki/scheduler.proto`; source digests are recorded in
`SOURCE.sha256`. The helper applies only a generated Normal/Relearning answer
to an immutable Card snapshot and takes the resolved due queue/value and
nullable desired retention as explicit caller inputs. Core is Copyright
Ankitects Pty Ltd and contributors and licensed under AGPL-3.0-or-later; this
adaptation retains the same license, and root `COPYING` is unchanged.

`applyFilteredPreviewCardAnswerState()` adapts filtered Preview Card-answer
application and filtered-deck behavior from
`rslib/src/scheduler/answering/preview.rs`,
`rslib/src/scheduler/filtered/card.rs`, `rslib/src/scheduler/timing.rs`,
`rslib/src/card/mod.rs`, and the generated protocol shape in
`proto/anki/scheduler.proto` at Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Their pinned SHA-256 digests are
recorded in `SOURCE.sha256`. The helper applies only to an immutable Card
snapshot using caller-resolved due seconds for unfinished previews; it does not
calculate scheduling times, derive revlogs, or persist collection state. Core is
Copyright Ankitects Pty Ltd and contributors and licensed under AGPL-3.0-or-later;
this adaptation retains the same license, and root `COPYING` remains unchanged.

`applyReschedulingFilteredCardAnswerState()` adapts Core's state transition in
`rslib/src/scheduler/answering/mod.rs::apply_study_state()`, filtered-deck
restoration in
`rslib/src/scheduler/filtered/card.rs::remove_from_filtered_deck_before_reschedule()`,
and Normal state application in `rslib/src/scheduler/answering/learning.rs` at
Anki Core commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`. The generated state
shape is defined by `proto/anki/scheduler.proto`; pinned source digests are
recorded in `SOURCE.sha256`. This pure helper applies only an immutable Card
snapshot and requires caller-resolved due values and desired retention. Core is
Copyright Ankitects Pty Ltd and contributors and licensed under AGPL-3.0-or-later;
this adaptation retains the same license, and root `COPYING` remains unchanged.

`fuzzLearningIntervalSecs()` adapts `learning_ivl_with_fuzz()` from
`rslib/src/scheduler/answering/learning.rs` at Anki Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Its source digest is recorded in
`SOURCE.sha256`. It reproduces Float32 fuzz-bound calculation and rand 0.9.4's
default `u32` `random_range` sampling with `rand_chacha` 0.9.0 and
`rand_core` 0.9.3. Core is Copyright Ankitects Pty Ltd and contributors and
licensed under AGPL-3.0-or-later; this adaptation retains the same license,
and root `COPYING` is unchanged.

`calculateFsrsBinaryCrossEntropy()` adapts `BCELoss::forward()` from
`fsrs-5.2.0/src/training.rs` at the pinned Anki Core commit. Its source hash
and the crate archive hash are recorded in `SOURCE.sha256` and
`THIRD_PARTY_SOURCE.sha256`. It keeps Burn's Float32 weighted log-loss order
and Mean, Sum, and Auto reductions, including the source's NaN behavior for
empty Mean/Auto input and zero-total-weight Auto input. The
`calculateFsrsL2Regularization()` helper also adapts `Model::l2_regularization()`
from that file, preserving Float32 tensor arithmetic and the Float64 batch
scale. `calculateFsrsTrainingBatchObjective()` composes the source's Sum BCE
and L2 penalty with the final Float32 addition. These pure objective helpers do
not implement gradients, optimizer updates, model fitting, or evaluation
orchestration. The upstream FSRS crate is Copyright Open Spaced Repetition and
licensed under BSD-3-Clause; see `LICENSES/BSD-3-Clause-FSRS.txt`.

`predictFsrsTrainingBatchRetrievability()` adapts `Model::{forward,step,
power_forgetting_curve}` from `fsrs-5.2.0/src/model.rs`, as used by
`Model::forward_classification()` in `fsrs-5.2.0/src/training.rs`. The source
hashes and crate archive hash are recorded in `SOURCE.sha256` and
`THIRD_PARTY_SOURCE.sha256`. It preserves sequence-major history traversal,
padding-state behavior, and Float32 tensor operation order, returning current
review predictions only. It does not compute loss, reduce a batch, optimize
parameters, or alter scheduler inference. The upstream FSRS crate is Copyright
Open Spaced Repetition and licensed under BSD-3-Clause; see
`LICENSES/BSD-3-Clause-FSRS.txt`.

`FsrsRescheduler` adapts the pure due-count projection and interval selection
from Core's `rslib/src/scheduler/fsrs/rescheduler.rs`, pinned to commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`; its digest is recorded in
`SOURCE.sha256`. Inputs are supplied by the caller, and the Dart model composes
the existing constrained-fuzz, easy-day, weekday, weighted-load, and seeded
selection helpers. Collection queries, card/revlog writes, FSRS memory-state
updates, and scheduler/UI integration remain outside this unit. Anki Core is
Copyright Ankitects Pty Ltd and contributors and licensed under GNU Affero
General Public License, version 3 or later. This is an independent adaptation;
no upstream implementation code was copied.

`calculateFsrsTrainingBatchGradients()` differentiates `Model::forward_classification()`
and `Model::l2_regularization()` from `fsrs-5.2.0/src/training.rs` through the
sequence-major model operations in `fsrs-5.2.0/src/model.rs`. Its reverse-mode
Float32 tape follows the source branch selections for initialization, padding,
clamping, and stability selection, including the strict comparison behavior
that keeps the original input gradient at equality for the source `clamp_min`
and failure masks. It returns the unmasked parameter gradient without advancing
Burn's optimizer. Source hashes are recorded in
`SOURCE.sha256` and `THIRD_PARTY_SOURCE.sha256`. The upstream FSRS crate is
Copyright Open Spaced Repetition and licensed under BSD-3-Clause; see
`LICENSES/BSD-3-Clause-FSRS.txt`.

`runFsrsTrainingValidationEpoch()` composes `trainFsrsTrainingEpoch()` and
`runFsrsValidationPass()` in the source order of pinned FSRS 5.2.0
`src/training.rs::train()`. It forwards final training parameters and carries
the scheduler/Adam/progress snapshot, then makes one validation call with the
current-best snapshot. Training interruption uses validation's existing
interrupted-entry behavior without advancing its loader RNG; validation
interruption retains the partial validation decision. The outer multi-epoch
loop, progress locks and asynchronous cancellation publication, collection
integration, and UI remain separate. The upstream FSRS crate is Copyright Open
Spaced Repetition and licensed under BSD-3-Clause; see
`LICENSES/BSD-3-Clause-FSRS.txt`.

`runFsrsValidationPass()` adapts the post-epoch validation batch traversal,
Float64 loss accumulation, interruption checkpoint, full validation-set
denominator, and strict best-model decision from the same pinned FSRS 5.2.0
`src/training.rs::train()` source. The pinned source and crate archive hashes
are recorded in `SOURCE.sha256` and `THIRD_PARTY_SOURCE.sha256`. The upstream
FSRS crate is Copyright Open Spaced Repetition and licensed under BSD-3-Clause;
see `LICENSES/BSD-3-Clause-FSRS.txt`.

`maskFsrsParameterGradients()` adapts the pure vector projections in
`Model::freeze_initial_stability()` and `Model::free_short_term_stability()`
from `fsrs-5.2.0/src/training.rs` at the pinned Anki Core commit. It zeroes
only the source-defined slices `[0, 4)` and `[17, 20)` when the matching freeze
flags are enabled, using Float32 vector conversion. This helper projects
gradients only; optimizer/autodiff integration and model fitting remain
outside this package helper. The upstream FSRS crate is Copyright Open Spaced
Repetition and licensed under BSD-3-Clause; see `LICENSES/BSD-3-Clause-FSRS.txt`.

`FsrsCosineAnnealingLr` adapts `CosineAnnealingLR` and its `step()`,
`to_record()`, and `load_record()` behavior from
`fsrs-5.2.0/src/cosine_annealing.rs` at the pinned Anki Core commit. It
preserves the Float64 step sequence and nonnegative integer record semantics.

Dart has no fused Float64 multiply-add API, so the non-restart formula uses
separate multiplication and addition. This helper provides deterministic
learning-rate scheduling only; optimizer/autodiff integration, model fitting,
evaluation orchestration, progress, collection integration, and UI remain
outside its scope. The upstream FSRS crate is Copyright Open Spaced Repetition
and licensed under BSD-3-Clause; see `LICENSES/BSD-3-Clause-FSRS.txt`.

`composeFsrsValidationModelSelection()` composes the `train()` validation
scoring and strict best-snapshot comparison from `fsrs-5.2.0/src/training.rs`.
It delegates scoring and comparison to the separately documented Unit 200 and
Unit 201 helpers, preserves caller batch order and empty-validation NaN
behavior, and does not perform training or gradient calculation. The upstream
FSRS crate is Copyright Open Spaced Repetition and licensed under BSD-3-Clause;
see `LICENSES/BSD-3-Clause-FSRS.txt`.

`calculateFsrsTrainingIterationCount()` adapts the iteration count expression
in `train()` from `fsrs-5.2.0/src/training.rs` at the pinned Anki Core commit.
It preserves the source operation order, including its extra batch slot.
Core's `usize` multiplication follows target-width overflow behavior outside
realistic training-count ranges; the Dart projection uses Dart integer
arithmetic. The upstream FSRS crate is Copyright Open Spaced Repetition and
licensed under BSD-3-Clause; see `LICENSES/BSD-3-Clause-FSRS.txt`.

`prepareFsrsOptimizerRunSetup()` composes optimizer input with the model,
batcher, seeded loaders, scheduler, and initial progress/best snapshot setup
from FSRS 5.2.0 `src/training.rs::compute_parameters()` and `train()`. The
source hashes are recorded in `SOURCE.sha256` and
`THIRD_PARTY_SOURCE.sha256`. The upstream FSRS crate is Copyright Open Spaced
Repetition and licensed under BSD-3-Clause; see
`LICENSES/BSD-3-Clause-FSRS.txt`.

`stepFsrsAdam()` adapts the pure vector update in `AdaptiveMomentum::transform()`
and `Adam::step()` from Burn 0.17.1 `burn-core/src/optim/adam.rs`, using the
beta values and epsilon configured by FSRS 5.2.0. The pinned Adam source and
crate archive hashes are recorded in `SOURCE.sha256` and
`THIRD_PARTY_SOURCE.sha256`. Burn is dual licensed under Apache-2.0 and MIT; see
`LICENSES/Apache-2.0-Burn.txt` and `LICENSES/MIT-Burn.txt`.

`trainFsrsTrainingEpoch()` adapts the one-epoch training batch loop in
`fsrs-5.2.0/src/training.rs::train()`: it consumes one seeded loader iterator,
applies one scheduled optimizer update per batch, carries parameters and Adam
state forward, and publishes iterator progress before querying interruption.
Validation, best-model selection orchestration, outer epoch lifecycle,
collection integration, and UI remain caller-owned. The upstream FSRS crate is
Copyright Open Spaced Repetition and licensed under BSD-3-Clause; see
`LICENSES/BSD-3-Clause-FSRS.txt`.

`runFsrsTrainingLoop()` adapts the source-ordered outer multi-epoch loop in
`fsrs-5.2.0/src/training.rs::train()`, composing the separately documented
training/validation epoch helper while preserving parameter, optimizer,
scheduler, progress, and best-model carry-forward. It also preserves the source
interruption check timing and `FSRSError::Interrupted` outcome. Model
initialization, data preparation, loader and scheduler creation, progress locks
and async cancellation publication, collection integration, and UI remain
outside this helper. The upstream FSRS crate is Copyright Open Spaced
Repetition and licensed under BSD-3-Clause; see
`LICENSES/BSD-3-Clause-FSRS.txt`.

`prepareFsrsTrainingInput()` adapts the data preparation and parameter branch
selection stages of `fsrs-5.2.0/src/training.rs::compute_parameters()` before
`train()`. It composes the separately documented training-data, average-recall,
stability-initialization, parameter-selection, recency-weight, and sequence-
filter helpers without copying their algorithms. The upstream FSRS crate is
Copyright Open Spaced Repetition and licensed under BSD-3-Clause; see
`LICENSES/BSD-3-Clause-FSRS.txt`.

`computeFsrsParameters()` composes the source-ordered `compute_parameters()`
flow from FSRS 5.2.0 `src/training.rs`, reusing the separately documented
preparation, optimizer setup, training loop, and post-processing ports. Source
hashes are recorded in `SOURCE.sha256` and `THIRD_PARTY_SOURCE.sha256`. The
upstream FSRS crate is Copyright Open Spaced Repetition and licensed under
BSD-3-Clause; see `LICENSES/BSD-3-Clause-FSRS.txt`.

The FSRS simulator card projection adapts `is_included_card()` and
`Card::convert()` from `rslib/src/scheduler/fsrs/simulator.rs`, together with
the `fsrs::Card` input shape from `fsrs-5.2.0/src/simulation.rs`, at Anki Core
commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Synthetic new-card inputs
preserve Core's negative IDs, sentinel values, and integer due calculation.
Collection lookup, missing-memory-state fallback, simulation execution,
progress, and UI remain outside this pure projection. The Core and FSRS source
hashes are recorded in `SOURCE.sha256`; Anki Core is Copyright Ankitects Pty
Ltd and contributors under AGPL-3.0-or-later, and FSRS is Copyright Open Spaced
Repetition under BSD-3-Clause. Root `COPYING` remains unchanged.

`extractFsrsSimulatorProfile()` adapts `extract_simulator_config()` and its
`calculate_transitions()` helper from FSRS 5.2.0 `src/simulation.rs`, using the
Core revlog field and day-cutoff conventions established by the pinned
`rslib/src/scheduler/fsrs/retention.rs`. It derives empirical rating
probabilities, same-day transition matrices, and answer-time costs, with the
upstream optional smoothing behavior. The source hashes are recorded in
`SOURCE.sha256`, including the FSRS simulation module and Core retention
module. FSRS is Copyright Open Spaced Repetition and licensed under
BSD-3-Clause; Anki Core is Copyright Ankitects Pty Ltd and contributors under
AGPL-3.0-or-later. Root `COPYING` remains unchanged.

`computeFsrsOptimalRetention()` adapts FSRS 5.2.0 `FSRS::optimal_retention()`
and its bounded Brent search from `src/simulation.rs`. It samples seeded
simulations at the source-selected per-span sample size, reports accumulated
Core-compatible progress, and preserves cancellation and optimal-not-found
errors. The source hashes are recorded in `SOURCE.sha256`. FSRS is Copyright
Open Spaced Repetition and licensed under BSD-3-Clause; see
`LICENSES/BSD-3-Clause-FSRS.txt`.

The FSRS simulator configuration model records the request-derived limits,
step counts, parameters, desired retention, rating profile, priority mode, and
collection post-scheduling callback inputs used by Core's `simulate_request_to_config()` in
`rslib/src/scheduler/fsrs/simulator.rs`. Its SM-2 fallback uses FSRS
5.2.0's `FSRS::memory_state_from_sm2()` in `src/inference.rs`. The source
hashes are recorded in `SOURCE.sha256`; no FSRS simulation loop is included.
