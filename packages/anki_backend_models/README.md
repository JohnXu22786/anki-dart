# anki_backend_models

Shared Dart models and pure calculations adapted from Anki Core. The package
does not access the collection database or run the scheduler.

`EasyDay` and `calculateEasyDaysModifiers()` port Core's easy-day load
normalization. `buildEasyDaysPercentages()` projects stored deck-config IDs to
parsed seven-day values without resolving decks to configurations.
`IntervalLoadCandidate` and `calculateIntervalLoadWeight()` port
the per-interval weight formula, including its float32 arithmetic and explicit
sibling and easy-day modifier inputs. `calculateSiblingDayModifiers()` applies
Core's five-day neighborhood factors to explicit sibling day indices in an
inclusive interval window within Core's 99-day load-balancer cache.
`calculateSiblingModifiers()` searches all caller-supplied preset buckets for
the selected note, deduplicates sibling days, and applies those factors.
`LoadBalancerDay` tracks caller-supplied card/note pairs and note membership
for one day. `fuzzLearningIntervalSecs()` matches Core's seeded intraday
Learning and Relearning interval fuzz. `selectWeightedInterval()` provides
Core's seeded weighted
selection over caller-ordered candidates, matching the pinned rand 0.9.4,
rand_chacha 0.9.0, and rand_core 0.9.3 behavior. `intervalToWeekday()` applies
Core's interval offset to an absolute Unix timestamp, then projects the result
to the machine's local Monday-based weekday. `findLoadBalancedInterval()`
composes those pure helpers over caller-supplied 99-day preset caches,
seven-day easy-day settings, timestamp, selected preset, and optional note and
seed. `LoadBalancerCache.fromHistory()` groups the already-read, ordered
99-day card history by a caller-supplied deck-to-config map and projects
easy-day settings for all stored configs, matching Core's constructor cache
assembly. `CollectionSqliteStorage.buildLoadBalancerCache()` reads the
caller-selected 99-day history range and stored configs, then delegates to this
pure model. The collection day and deck-to-config map remain caller inputs;
weekday/timezone derivation, persisted scheduling changes, scheduler wiring,
answer/reviewer UI, and full cross-platform review integration remain outside
this model package. `LoadBalancerCache.addCard()` and `removeCard()` update
only the in-memory day buckets, matching Core's cache bookkeeping.

`FsrsRescheduler` accepts caller-supplied timing, per-config daily due counts,
today backlog/review counts, and parsed easy-day settings. It incrementally
updates moved-card due counts and selects deterministic FSRS reschedule
intervals through the shared constrained-fuzz, weekday, easy-day, weight, and
seeded-selection helpers. It does not read storage, update FSRS memory state,
or persist rescheduled cards.

Pinned Anki Core source digests and license attribution are recorded in
`SOURCE.sha256` and `NOTICE.md`.

`weightFsrsTrainingItemsByRecency()` pairs already timestamp-ordered FSRS
training items with the optimizer's FSRS 5.2.0 recency weights, preserving
their order and Core's Float32 rounding.

`filterFsrsTrainingItemsByMaxSequenceLength()` keeps weighted training items
whose review histories fit the training model's maximum sequence length
(default 64), preserving their order, identity, and weights.

`sortFsrsTrainingItemsByReviewLength()` returns weighted items ordered by
ascending history length, preserving the original item instances and input
order among equal-length histories.

`sortAndChunkFsrsTrainingItemsByReviewLength()` composes that stable ordering
with immutable consecutive batches of at most the requested size.

`packFsrsTrainingBatch()` packs caller-ordered weighted training items into
immutable, sequence-major padded histories, current deltas, binary labels, and
weights. It provides tensor-compatible values without batch iteration or model
fitting.

`orderFsrsTrainingBatchesByIndices()` returns immutable existing batches in a
validated permutation-index order, preserving batch identity.

`FsrsTrainingBatchIterator` traverses that caller-supplied permutation with
immutable cursor progress snapshots. Optimizer/autodiff/model fitting,
evaluation orchestration, collection integration, and UI remain outside this
helper.

`FsrsTrainingBatchShuffle` returns immutable seeded batch-index permutations
while preserving the rand 0.9.4 `StdRng` stream across calls. Its
`IncreasingUniform` chunking and `u32` range sampler are version-pinned to rand
0.9.4, rand_chacha 0.9.0, and rand_core 0.9.3.

`FsrsTrainingBatchLoader` snapshots a batch list and owns one seeded shuffle
stream. Each `iterator()` call returns an independent traversal over the same
batch values using the next permutation in that stream. Training epochs,
optimization, evaluation orchestration, collection integration, and UI remain
caller-owned.

`transitionFsrsTrainingProgressCollector()` replaces the selected split's
progress counts and returns the caller-supplied abort snapshot afterward,
matching FSRS 5.2.0 collector update-before-abort ordering. The value transition
is immutable; lock ownership, shared abort publication, interrupter control,
callback delivery, training lifecycle, collection integration, and UI remain
caller-owned.

`splitFsrsTrainingItemsByTimeSeries()` creates immutable expanding-window
training and validation folds from FSRS training items already ordered by
review timestamp, matching FSRS 5.2.0 segment boundaries. It preserves item
identity and order; sorting and optimizer fitting remain caller-owned.

`ReviewSchedulingContext.loadBalancedIntervalResolver` accepts a
`ReviewLoadBalancerIntervalResolver` for review intervals after Core's
multipliers and bounds are applied. A null decision falls back to ordinary
deterministic fuzz; early reviews bypass the resolver. The collection package
can construct this callback from an existing timing/cache snapshot, fixing the
preset, note, and answer seed while each interval supplies its own value and
bounds. `ReviewSchedulingContext.withLoadBalancedIntervalResolver()` returns a
copy that preserves all existing scheduling fields while attaching the
resolver. Collection-backed assembly is provided by
`CollectionSqliteStorage.reviewSchedulingContextWithLoadBalancerForNow()`;
scheduler call-site wiring, answer-time cache updates, persistence,
transactions, and Reviewer UI remain outside these shared packages.

`ReviewSchedulingContext.withDeckConfig()` projects review multipliers,
interval limits, leech/lapse settings, learning steps, and graduation intervals
from a caller-resolved `DeckConfig`. The config must already have Core-compatible
normalization/defaulting applied. Projection does not select or load a config,
derive fuzz or FSRS inputs, or replace caller-supplied dynamic scheduling
inputs. The source adaptation follows Core's `CardStateUpdater::state_context()`
and `learn_steps()` / `relearn_steps()`; collection-backed config selection,
FSRS derivation, non-review state assembly, answer application/persistence,
transactions/undo, and Reviewer UI remain outside this method.

`ReviewCardState.fromCard()` projects an already-loaded review card into its
current review state. The caller supplies Core's already-resolved effective due
value and collection `daysElapsed` from the same timing snapshot. The pure
projection preserves the stored interval, ease factor, lapses, and FSRS memory
state; it does not read collection data or resolve filtered-deck due values.

`cardAnswerFromSchedulingStates()` builds the generated `CardAnswer` protocol
request from an existing generated `SchedulingStates` snapshot and a selected
rating. The caller supplies the card's `customData` snapshot; the builder copies
it into the selected new state while leaving the current-state projection
unchanged. This is required because `GetQueuedCards` does not populate
`SchedulingState.custom_data`. It selects the matching outcome, preserves the
signed 64-bit answer timestamp and card ID, validates the unsigned 32-bit
elapsed time, and copies
the current and selected state messages so they do not alias the input. It
constructs a request only; applying the answer, updating revlogs or collection
state, and transaction/undo behavior remain caller-owned.

`applyFilteredPreviewCardAnswerState()` accepts a generated `CardAnswer` whose
current and new states are both filtered Preview states with their required
fields present, and whose Card carries an original deck ID. Unfinished answers
use a caller-resolved due timestamp and PreviewRepeat queue. Finished answers
restore the original deck and any nonzero original due value, then restore a
nonnegative queue from the Card type and restored due. It preserves existing
custom data when the protocol field is absent and copies it when present,
including an explicit empty value. The helper does not calculate due times,
read a clock or collection, derive a revlog, or persist changes.

`applyReschedulingFilteredCardAnswerState()` applies a generated
rescheduling-filtered `CardAnswer` to an immutable Card snapshot. It reuses the
Normal state helpers with the wrapper's embedded state and requires caller-
resolved Learning/Relearning queue and due values, Review due day, and nullable
desired retention where applicable. A top-level Normal result restores the
original deck and clears filtered metadata before applying scheduling; a
filtered/rescheduling result stays filtered and records the resulting due as
`originalDue`. Optional custom data is copied when present, including an empty
string, and preserved when absent. The helper does not resolve scheduling time,
derive revlogs, or persist collection state.

`applyLearningCardAnswerState()` accepts a generated `CardAnswer` whose card ID
matches the supplied Card, whose `currentState` is Normal/New or Normal/Learning,
and whose `newState` is Normal/Learning. It returns a copied Card with Learn
type, caller-resolved Learn or day-Learn queue and due value, the answer's step
count, optional FSRS memory state and custom data, one reps increment, and the
Core original-position behavior. Desired retention is caller supplied and
nullable. The helper does not resolve due classification, scheduler time,
rollover or fuzz, and does not derive revlogs, persist data, or update
collection state.

`applyReviewCardAnswerState()` accepts a generated `CardAnswer` with a matching
card ID, a supported Normal current state, and exactly Normal/Review new state.
It returns a copied Card using the caller-resolved due day and applies the
Review interval, rounded ease factor, lapses, optional memory state, custom
data when present (preserving existing custom data when the field is absent),
reps increment, and Core original-position behavior. Due-day resolution,
revlog derivation, collection writes, and transaction/undo behavior remain
caller-owned.

`revlogEntryFromCardAnswer()` derives the shared `RevlogEntry` model from a
supplied generated `CardAnswer`, caller-provided `usn`, and explicit seconds
until day rollover. It follows Core's interval-to-day rollover conversion,
uses the current state's review kind and the new state's ease factor, and
preserves the answer's 64-bit card ID and timestamp. It is pure and does not
read timing or collection data, apply the answer, persist a revlog, update
caches, or manage undo.

`LearningCardState.fromCard()` projects an already-loaded Learn card using the
current step delay and elapsed seconds supplied by the caller from the matching
Core scheduler snapshot. It preserves the card's remaining step count and FSRS
memory state. The pure projection does not calculate timing, fuzz, the current
delay, filtered-deck wrappers, or the current Review state.

`FilteredPreviewState` and `FilteredPreviewSchedulingStates` calculate the
current filtered-preview state and Again/Hard/Good/Easy outcomes from explicit
u32 second delays. Current state remains unfinished at zero seconds; zero-delay
answer outcomes and Easy are finished. Collection lookup, delay configuration,
filtered-deck search/limits, and rescheduling remain outside this pure model.

`initializeFsrsTrainingModelParameters()` projects optional four-value initial
stabilities into an immutable Float32 21-weight FSRS 5.2.0 training model
initialization vector, optionally freezing short-term stability weights 17–19.
It does not optimize weights or change scheduler inference defaults.

`initializeFsrsStabilityParameters()` derives the four initial FSRS 5.2.0
stabilities from caller-supplied training items and an average-recall prior. It
keeps examples with exactly one long-term review and returns immutable values
and retained counts; fitting optimizer model weights, time-series evaluation
orchestration, progress, collection integration, and UI remain outside this
pure initialization helper.

`postProcessOptimizedFsrsParameters()` projects the 21-value optimized vector
by smoothing and filling its four initial stabilities with the retained
initialization rating counts, treating absent and zero-count ratings as
unobserved, then preserves optimized weights 4–20. It shares the initialization
smoothing and Float32 operation order; optimizer training, collection
integration, and UI remain outside this helper.

`calculateFsrsBinaryCrossEntropy()` ports FSRS 5.2.0's weighted binary
cross-entropy reduction with Burn's Mean, Sum, and Auto modes and Float32
operation order. Empty and zero-total-weight reduction edge behavior follows
the source's NaN/zero results; retrievability endpoints are not clamped. This
helper provides loss reduction only, not model fitting or evaluation
orchestration.

`calculateFsrsTrainingBatchObjective()` composes the Sum-reduced weighted BCE
from already-computed retrievabilities with the batch-scaled L2 parameter
penalty, preserving the final Float32 addition from FSRS 5.2.0 training. It is
a scalar objective only; gradient calculation, optimizer updates, and training
loops are separate helpers.

`calculateFsrsTrainingBatchGradients()` differentiates the pinned FSRS 5.2.0
Sum weighted BCE and batch-scaled L2 objective through the sequence-major
training model, returning an immutable Float32 gradient vector. It preserves
the model's selection, padding, and clamp branches and does not apply gradient
masks, advance an optimizer or scheduler, or run a training loop.

`predictFsrsTrainingBatchRetrievability()` adapts `Model::{forward,step,
power_forgetting_curve}` from `fsrs-5.2.0/src/model.rs` as called by
`Model::forward_classification()` in `training.rs`. It processes immutable
sequence-major batch histories and returns current-review retrievabilities in
input order with Float32 operation order. Empty histories retain the source
model's zero initial state. Prediction remains separate from BCE reduction,
optimizer steps, and scheduler inference.

`evaluateFsrsParametersLegacy()` evaluates already-prepared, caller-ordered FSRS histories with the legacy FSRS 5.2.0 parameter vector, first applying the default model configuration's one-step, no-short-term parameter clipping. It composes recency weighting, the shared batch predictor, weighted BCE with `Reduction::Auto`, and Core's review-interval/history/lapse binned RMSE. Progress follows Core's 512-item chunks and cancellation throws `FsrsTrainingInterrupted`. The returned `rmseBins` remains a ratio; UI percentage conversion, collection gathering, and storage are caller responsibilities.

`evaluateFsrsParametersLegacyAsync()` uses the same predictions and metric
arithmetic while yielding to the event loop between the same progress chunks.
The synchronous entry point remains available for pure-model callers.

`calculateFsrsValidationLoss()` scores caller-ordered validation batches with each
batch's Sum BCE and training-size-scaled L2 penalty, accumulating Float32
batch objectives in Float64 and averaging by validation item count. It is
scoring only; shuffling, progress reporting, and parameter updates remain
outside this helper.

`FsrsBestModelSnapshot` captures immutable validation-loss and ordered
parameter values. `selectFsrsBestModel()` returns a new snapshot, replacing the
current best only when the candidate loss is strictly lower. Callers supply
already-computed parameters and validation losses; equal, worse, and NaN
candidate losses preserve the current best. `composeFsrsValidationModelSelection()`
scores candidate parameters across caller-ordered validation batches and
composes that loss with best-model selection in one immutable result. Training,
gradient calculation, progress, collection integration, and UI remain outside
this step.

`runFsrsValidationPass()` consumes one iterator from the validation loader's
seeded stream, accumulates each Float32 Sum BCE plus batch-scaled L2 objective
in Float64, checks interruption after each scored batch, and divides even a
partial pass by the full validation item count before strict best-model
selection. An interruption already requested after the training epoch skips
iterator creation and selection. Composition with the training epoch, the
outer multi-epoch lifecycle, collection integration, and UI remain separate.

`runFsrsTrainingValidationEpoch()` composes one training epoch followed by one
validation pass in FSRS 5.2.0 source order. It carries the training phase's
final parameters into validation and returns both immutable phase snapshots;
training interruption enters validation's skip path without consuming its
loader RNG, while validation interruption preserves partial loss and selection.
The outer multi-epoch loop, progress locks and async cancellation publication,
collection integration, and UI remain separate.

`runFsrsTrainingLoop()` runs the source-ordered outer epoch loop over initialized
parameters, caller-owned seeded loaders, and a caller-owned scheduler. It carries
training parameters, Adam state, progress, and best-model selection across
epochs, and returns an immutable final snapshot with attempted/completed epoch
counts and an explicit interrupted outcome corresponding to
`FSRSError::Interrupted`. Training interruption skips that epoch's validation;
validation interruption does not block the next epoch from starting, where its
first training batch is updated before the shared abort state is checked. Model
initialization and early returns, data preparation, optimizer/scheduler setup,
loader creation, progress locks and async cancellation publication, collection
integration, and UI remain separate.

`calculateFsrsTrainingIterationCount()` projects the FSRS 5.2.0 training
iteration count from item, batch, and epoch totals, preserving the source's
extra batch slot for empty datasets and exact batch multiples. It does not
perform dataloader iteration or training.

`selectFsrsTrainingParameters()` applies FSRS 5.2.0's result-selection
branches to already-prepared item counts and already-computed default and
initialized parameter vectors. It returns an immutable snapshot for the
default or initialized branch, or reports that optimizer training is required.
The helper does not prepare training data, compute initialization, or train a
model.

`stepFsrsAdam()` ports Burn 0.17.1's pure Adam vector update with FSRS 5.2.0's
beta values and epsilon. It accepts externally computed gradients and optional
immutable moment state, and returns Float32-rounded parameters and new state.
It does not calculate gradients, clip them, apply weight decay, or run training.
Burn's `burn-core` crate is dual licensed under Apache-2.0 and MIT; see
`LICENSES/Apache-2.0-Burn.txt` and `LICENSES/MIT-Burn.txt`.

`updateFsrsTrainingParameters()` composes one FSRS 5.2.0 training update in
source order: apply initial-stability and short-term gradient freezes, perform
one Burn-compatible Adam step, then clip the updated parameters using the
short-term setting and relearning-step count. This handles already-computed
gradients only; gradient calculation, the training loop, validation, progress,
collection integration, and UI remain open.

`updateFsrsTrainingParametersForScheduledBatch()` advances a caller-owned
`FsrsCosineAnnealingLr` once and applies that scheduled rate to one already-
differentiated parameter update. A zero cosine-trough rate is valid: Adam
moments advance, parameters stay unchanged before clipping, and clipping still
runs. Scheduled single-batch updates are available; epoch orchestration,
validation, progress, collection integration, and UI remain open.

`optimizeFsrsTrainingBatch()` composes one packed batch's Sum weighted BCE and
batch-scaled L2 gradients with one source-ordered cosine scheduler advancement,
gradient freeze mask, Adam update, and parameter clipping. Its immutable result
contains the unmasked gradients, learning rate, clipped parameters, Adam state,
and scheduler step count for continuation. Batch iteration, epoch/validation
orchestration, progress, collection integration, and UI remain open.

`trainFsrsTrainingEpoch()` consumes one next seeded batch permutation and
optimizes its batches sequentially, carrying parameters and Adam state forward.
It publishes immutable batch-progress snapshots before checking the caller's
abort callback and returns the final parameters, optimizer state, scheduler
count, and interruption status. Epoch progress counts batches traversed.
Validation, best-model selection orchestration, outer epoch lifecycle,
collection integration, and UI remain separate.

`prepareFsrsTrainingInput()` composes FSRS 5.2.0 training-data preparation,
average recall, stability initialization, early-return parameter selection,
and optimizer-item recency weighting in source order. Its immutable result
distinguishes default parameters, initialized parameters, and optimizer-ready
weighted items. Loader and scheduler construction, invoking the Unit214
training loop, optimizer construction, progress completion,
optimized-parameter post-processing, collection integration, and UI remain
separate caller-owned steps.

`prepareFsrsOptimizerRunSetup()` composes optimizer-branch input preparation
with FSRS 5.2.0 model initialization, standard deviations, stable review-length
batch packing, separate seeded training and validation loaders, the cosine
scheduler, initial progress, and the initial best-model snapshot. It accepts
only `FsrsOptimizerTrainingInputPreparation`; the default and initialized
early-return branches remain separate. Invoking Unit214's training loop,
progress completion/errors, optimized-parameter post-processing, collection
integration, and UI remain subsequent work.

`computeFsrsParameters()` composes Unit215 preparation, Unit216 optimizer setup,
Unit214 training, and optimized-stability post-processing in FSRS 5.2.0 source
order. Its immutable default, initialized, and optimized results include final
progress; the optimized result also retains the training-loop snapshot.
Interruption throws the typed `FsrsTrainingInterrupted` error corresponding to
`FSRSError::Interrupted`. Per-batch progress callbacks preserve source order.
The optional completion callback receives one finished snapshot on source
completion paths, including initialization and optimizer errors and interruption;
malformed input rejected before progress completion propagates without invoking
it. Early-return branches finish the supplied initial progress snapshot while
preserving its splits. Collection IO, persistence and transaction integration,
cross-platform host APIs, and Reviewer UI remain separate migration areas.

`FsrsSimulationCard`, `isIncludedFsrsSimulatorCard()`,
`convertCardToFsrsSimulationCard()`, and `createFsrsSimulatorNewCards()` project
stored cards and caller-supplied timing/effective memory into FSRS 5.2.0
simulation inputs. The projection preserves signed 64-bit IDs and Core's
Float32 fields and synthetic-card integer division. Memory-state computation,
collection searches and updates, the simulator loop, workload and optimizer
orchestration, progress, and UI remain outside this pure boundary.

`FsrsSimulatorProfile` and `extractFsrsSimulatorProfile()` derive FSRS 5.2.0
first-rating and review probabilities, same-day learning/relearning transitions,
and per-state answer-time costs from caller-supplied revlogs. The rows must be
grouped by card ID and ordered by revlog ID within each card, matching Core's
storage query. Invalid ratings and answer durations are ignored before day
bucketing. Optional smoothing blends empirical values with the simulator's
defaults; returned vectors and matrices are immutable.

`computeFsrsOptimalRetention()` searches the FSRS 5.2.0 bounded desired-retention
range with deterministic seeded samples and Brent optimization. Its progress
callback preserves Core's monotonically increasing current count and zero
total; returning false cancels the search.
