# Cross-platform scheduler gap ledger

## Unit 25 — Core review-card transitions

`packages/anki_backend_models` now exposes a pure Dart review-card transition
calculation for Again, Hard, Good, and Easy. It follows Anki Core's early and
non-early review interval rules, ease/lapse/leech updates, interval bounds,
source fuzzing, and review-to-relearning choice. Core-provided FSRS next
intervals and memory states are explicit inputs. The calculation preserves
Float32 state and interval behavior and uses explicit 32-bit scheduling values.
Fixtures are in `packages/anki_backend_models/test/review_state_test.dart`.
Pinned source and license details are in `packages/anki_backend_models/NOTICE.md`
and `SOURCE.sha256`.

The root `ReviewScheduler` contract continues to forward the queue's opaque
scheduling snapshot and rating to its selected adapter. It does not persist the
transition or add collection access; an adapter can supply transition inputs
from Core and use the shared calculation while retaining its backend answer
operation.

## Remaining scheduler work

### Unit 74 — queue candidate admission

`anki_backend_models.admitQueueCandidates()` admits caller-supplied day-learning
(interday learning), review, and new-card sequences in Core gather order. It
accepts Unit73's already gathered intraday candidates as bury-state seeds while
leaving those cards in Unit73's existing queue output. It applies separate
root and non-root current/parent deck limits, accumulates each note's bury modes
as siblings are encountered, and preserves the distinct sorted and by-deck new
gather stop behavior. It also models Core's configurable review-to-new limit
coupling for root and each deck/ancestor. Scheduler timestamps, candidate order,
deck ancestry and limits, limit-coupling policy, and per-candidate bury modes
are explicit inputs. Collection candidate
queries and sorting, intraday learning selection, due counts, load balancing,
and scheduler execution remain outside this slice. Pinned source hashes and
AGPL attribution are recorded in `packages/anki_backend_models/NOTICE.md` and
`SOURCE.sha256`.

### Unit 75 — new-card sorting and main-queue composition

`anki_backend_models.sortNewQueueCandidates()` implements Core's five
new-card sort orders over already gathered candidates, including salted FNV
ordering from exact signed 64-bit card/note IDs. `composeMainQueue()` maps
reviews and interday learning to their distinct main-queue entry kinds, then
applies Core's interday-learning/review mix and new-card/main-queue mix as
separate stages. Candidate gather order and both mix policies are explicit
inputs; sorting ties preserve input order. Intraday learning, SQL gathering and
sorting, queue counts, scheduler configuration lookup, load balancing, and
scheduler execution remain outside this pure slice. Pinned source hashes and
AGPL attribution are recorded in the package notice and `SOURCE.sha256`.

### Unit 76 — collection-backed intraday learning candidates

`CollectionSqliteStorage.intradayLearningCandidates()` reads candidate rows
from the collection for caller-supplied active deck IDs and `learnCutoff`
seconds. It selects only cards in those decks with queue code 1 (Learning) or
4 (PreviewRepeat) and `due <= learnCutoff`, projecting card ID, note ID, due
seconds, integer-cast modification seconds, current deck ID, original deck ID,
and reps. IDs and modification seconds retain signed 64-bit precision; due is
an i32 with Core's default-zero handling when its row conversion fails, and
reps is checked as u32. Each matching database row is returned once in
SQLite's natural query order; empty deck input returns an empty list.
Intraday sort and learn-ahead filtering, Unit74 bury-state resolution, review
and interday/new queries, counts, active deck construction, scheduler runtime,
persistence, and UI remain outside this boundary. Core source hashes and AGPL
provenance are recorded in `packages/anki_collection_sqlite/NOTICE.md` and
`SOURCE.sha256`.

### Unit 77 — per-deck new-card candidates

`CollectionSqliteStorage.newCardCandidates()` reads queue-zero cards from one
explicit deck and returns Core's six new-card candidate fields. Caller-supplied
sorting supports lowest due position (`due ASC, ord ASC`), highest due position
(`due DESC, ord ASC`), random notes (`fnvhash(nid, salt), ord ASC`), and random
cards (`fnvhash(id, salt)`). Random modes require a u32 salt; IDs and mtime stay
signed 64-bit, ordinal is validated as u32, and SQLite row order is preserved.
This per-deck entry point does not choose active decks, prioritize gathering
across decks, admit daily limits, sort the post-gather queue, compose queues, or
execute the scheduler. Those remain separate scheduler work. Pinned source
hashes and AGPL attribution are recorded in
`packages/anki_collection_sqlite/NOTICE.md` and `SOURCE.sha256`.

### Unit 78 — active-deck new-card candidates

`CollectionSqliteStorage.activeNewCardCandidates()` reads queue-zero cards
from exactly the caller-supplied active deck IDs and returns the same six Core
new-card fields in the selected gather order. It supports lowest and highest
due position, random-note order with ordinal tie-breaking, and random-card
order using the caller's u32 salt. Empty input returns no rows; duplicate deck
IDs do not duplicate cards, and large active-deck sets avoid SQLite's
bind-variable limit while preserving SQL order. The method does not derive
active decks, prioritize gathering across decks, apply admission or daily
limits, sort the gathered queue, compose queues, or run the scheduler. Pinned
source hashes and AGPL attribution are recorded in
`packages/anki_collection_sqlite/NOTICE.md` and
`packages/anki_collection_sqlite/SOURCE.sha256`.

### Unit 79 — active-deck due review and interday-learning candidates

`CollectionSqliteStorage.dueCardCandidates()` reads review or interday-learning
cards from exactly the supplied active-deck IDs and applies Core's queue and
inclusive due-day cutoff. It returns Core's eight candidate fields, preserving
signed 64-bit IDs and mtime, applying i32/default-zero due conversion, and
validating reps as u32. The caller supplies deck order, queue kind, review
order, FSRS state, and scheduler timing. All Core review orders are represented,
including Deck/Day composites ranked by caller deck order, FSRS-specific ease
ordering, retrievability, relative overdueness, and the `fnvhash(id, mod)`
tie-breaker. Empty and duplicate deck inputs are handled without duplicate
candidates, and large sets use exact typed decimal literals instead of SQLite
bind variables. Active-deck derivation, configuration lookup, review/new
admission limits, gather stopping, queue mixing/sorting, counts, load balancing,
scheduler runtime, persistence, and UI remain outside this unit. Pinned source
hashes and AGPL provenance are recorded in the package notice and
`packages/anki_collection_sqlite/SOURCE.sha256`.

### Units 80–82 — load-balancer helpers

`anki_backend_models` now exposes Core's typed `EasyDay` classification,
seven-day percentage parsing, and pure reduced-day load normalization. The
helper takes explicit weekday indices and review counts and preserves Core's
Float32 and zip behavior. `CollectionSqliteStorage.deckTree()` already
implements the documented queue-count aggregation. Unit 81 adds
`IntervalLoadCandidate` and `calculateIntervalLoadWeight()`, which compute
Core's per-interval weight from explicit target interval, review count, sibling
modifier, and easy-day modifier using float32 arithmetic. Random weighted
selection was outside Unit 81's scope and is now provided by Unit 87.
Card-history reads, easy-day configuration lookup, weekday/timezone derivation,
and scheduler integration remain outside the shared model unit. Pinned source
hashes and AGPL provenance are recorded in the package notice and
`packages/anki_backend_models/SOURCE.sha256`.

Unit 82 adds `calculateSiblingDayModifiers()`, a pure helper that applies the
Core five-day sibling neighborhood to explicit sibling day indices over an
inclusive window in Core's 99-day cache, preserving float32 factors and
multiplication rounding. It deduplicates indices and processes them in
ascending order for deterministic output. Unit 82 did not include weighted
selection, which Unit 87 now provides. Sibling discovery, card-history reads,
day/date derivation, and scheduler integration remain outside; units 80–82 do
not implement full load balancing.

### Unit 83 — collection-backed load-balancer due-card history

`CollectionSqliteStorage.getAllCardsDueInRange()` ports Core's card-history
input query for caller-supplied `[minDay, maxDay)` bounds. It returns one bucket
per day, includes cards from every queue and deck, preserves SQLite row order
within each bucket, and retains signed 64-bit card, note, and deck IDs. The
query enforces Core's u32 bounds and caps its span at the 99-day
`LOAD_BALANCE_DAYS` window; it does not derive the day range or combine history
with interval weights.
Parsed easy-day values from the stored config map are available in Unit 84;
weighted selection is now available in Unit 87. Deck-to-config resolution and
weekday derivation, sibling discovery and modifier inputs, load-balancer
orchestration, and scheduler execution remain incomplete.

### Unit 84 — load-balancer preset config projection

`anki_backend_models.buildEasyDaysPercentages()` maps each stored deck-config
ID to its parsed seven-day `EasyDay` values, using the existing Core-compatible
empty-list default and invalid-length error behavior. It is a pure projection
over the stored config map: deck-to-config resolution, weekday/date derivation,
sibling search and modifier derivation, and scheduler orchestration remain
incomplete. Unit 87 now supplies weighted selection separately. This helper
does not integrate the load balancer into the scheduler.

### Unit 85 — load-balancer day sibling state

`LoadBalancerDay` tracks caller-supplied card/note pairs and the set of notes
present on one day, porting Core's in-memory add, remove, and sibling-membership
operations. Removing a card clears its note membership only after the last card
for that note is removed. Cross-day sibling search, day/time derivation, and
scheduler integration remain incomplete; weighted selection is now available
in Unit 87.

### Unit 86 — cross-preset sibling-day search

`calculateSiblingModifiers()` searches the 99 day buckets supplied for every
deck-config preset and finds all days containing the nullable selected note.
It deduplicates day indices across presets, sorts them deterministically, and
delegates the five-day factors to Unit 82's `calculateSiblingDayModifiers()`.
Each preset bucket is validated to contain exactly Core's 99 cached days.
Sibling search across presets is now available as a pure model helper. Unit 87
also supplies weighted random selection; date and weekday derivation and
scheduler orchestration remain incomplete. This does not implement full load
balancing.

### Unit 87 — seeded weighted interval selection

`anki_backend_models.selectWeightedInterval()` now selects from ordered
`IntervalLoadCandidate` values using Core's Float32 weights and the pinned
rand 0.9.4 `WeightedIndex<f32>` behavior. Its seed expansion and ChaCha12
stream match rand_core 0.9.3 and rand_chacha 0.9.0 for nullable unsigned
64-bit seeds on VM and Web. This is a pure shared helper; load-balancer
orchestration, preset storage/configuration integration, date and weekday
derivation, and scheduler wiring remain incomplete.

### Unit 88 — load-balancer weekday projection

`anki_backend_models.intervalToWeekday()` ports Core's interval-to-weekday
projection from the pinned load-balancer source. It applies the interval's
whole-second offset to the absolute `nextDayAt` timestamp and then projects the
target timestamp into the machine's local timezone to return a Monday-based
weekday index. It validates the nonzero u32 interval domain and rejects
unrepresentable target timestamps. Full timezone/date scheduling context,
preset storage/configuration integration, load-balancer orchestration, and
scheduler wiring remain open; this helper does not implement full load
balancing.

### Unit 89 — pure load-balancer interval decision

`anki_backend_models.findLoadBalancedInterval()` composes Core's pinned
`LoadBalancer::find_interval()` path with the existing constrained fuzz-bound,
easy-day, weekday, sibling, load-weight, and seeded-selection helpers. It
accepts caller-preloaded 99-day caches and seven-day easy-day values keyed by
preset, plus the absolute `nextDayAt` timestamp, selected preset, nullable
note, interval bounds, and optional seed. Its decision is pure and does not
read or mutate collection state. Card-history reads/input assembly,
preset/deck resolution, timezone/date input construction, cache mutation,
collection storage, scheduler wiring, answer/reviewer UI, and full
cross-platform review integration remain incomplete.

### Unit 90 — initial load-balancer cache construction

`anki_backend_models.LoadBalancerCache.fromHistory()` ports the pure grouping
portion of Core `LoadBalancer::new()`. Given 99 ordered card-history buckets,
a caller-provided deck-to-config map, and the stored config map, it groups
card/note pairs into 99-day preset caches and projects easy-day settings for
all configs. Cards without a deck mapping are skipped as in Core; presets with
no mapped cards have no day-cache entry. Deriving the day window and
deck-to-config mapping, persisted scheduling changes, scheduler call-site
integration, answer persistence, Reviewer UI, and full cross-platform review
integration remain incomplete.

### Unit 91 — load-balancer cache mutation

`LoadBalancerCache.addCard()` updates one existing preset/day bucket when its
indices are in range. `removeCard()` searches all preset buckets and days by
card ID; a day retains note membership while another card for that note remains.
These are in-memory cache updates only. Persisted scheduling changes, storage
queries, scheduler call-site wiring, answer/reviewer UI, and full cross-platform
review integration remain incomplete.

### Unit 92 — collection-backed load-balancer cache

`CollectionSqliteStorage.buildLoadBalancerCache()` reads the existing 99-day
due-card history range, loads all stored deck configs, and combines them with
the caller-supplied collection day and deck-to-config map through
`LoadBalancerCache.fromHistory()`. It preserves the source query's all-queue
history and groups each day by preset. Unit 93 adds
`buildLoadBalancerCacheFromCollection()`, which derives the mapping from all
stored normal decks using Core's `Deck::config_id()` behavior; filtered decks
are omitted, while normal-deck config IDs with no matching stored config are
preserved. Missing deck mappings are skipped by the history grouping. Unit 94
adds `loadBalancerContextForNow()`, which calls the existing
`timingTodayForNow()` path once and returns `daysElapsed`, its absolute
`nextDayAt` timestamp, and a cache built for that same day in one immutable
collection result. The caller-mapping API remains available. Actual review
answer call-site wiring, cache mutation after an answer, transaction
persistence/undo, Reviewer UI, and full cross-platform review integration
remain incomplete.

### Unit 95 — collection-backed load-balanced interval decision

`CollectionSqliteStorage.findLoadBalancedIntervalForNow()` resolves one
`CollectionLoadBalancerContext` for the optional injected `now` and forwards
its cache and `nextDayAt`, together with the caller-selected deck-config ID,
nullable note ID, current interval, bounds, and nullable fuzz seed, to the
existing pure `anki_backend_models.findLoadBalancedInterval()` helper. The
collection method returns the helper's nullable decision unchanged and does
not apply it or mutate card, cache, or database state. This closes composition
of the collection timing/cache context with the pure interval decision. The
caller still selects the relevant card and preset context and applies the
answer; scheduler answer-state transitions, cache mutation during answer,
transaction persistence/undo, scheduler execution, and Reviewer UI remain
open.

### Unit 96 — ReviewState load-balancer interval hook

`ReviewSchedulingContext` now accepts an optional resolver for the fixed
preset/note/seed load-balancer context. Passing ReviewState intervals call it
after interval multipliers and final minimum/maximum handling; a nullable
result falls back to the existing deterministic fuzz path. Early reviews skip
the resolver and retain their rounded/clamped calculation. The hook is carried
through FSRS next-state derivation and preserves the sequential Hard/Good/Easy
minimums. Collection construction of a reusable resolver, answer-time cache
mutation, card/revlog persistence, transactions/undo, application call-site
wiring, and Reviewer UI remain open.

### Unit 97 — reusable review interval resolver from collection context

`CollectionLoadBalancerContext.reviewIntervalResolver()` captures the
context's existing cache and `nextDayAt` and fixes the selected deck-config ID,
nullable note ID, and nullable fuzz seed. Each callback call forwards only its
interval and minimum/maximum bounds to the existing pure
`anki_backend_models.findLoadBalancedInterval()` helper and returns its
nullable decision unchanged. Creating or reusing the callback performs no
collection reads, timing calculation, cache copy, or mutation. This closes
reusable resolver construction from a collection snapshot. Host
answer/scheduler call-site wiring, answer-time cache mutation, persistence/undo,
and Reviewer UI remain open.

### Unit 98 — collection-backed review scheduling context assembly

`ReviewSchedulingContext.withLoadBalancedIntervalResolver()` copies every
existing scheduler input unchanged and attaches the collection resolver.
`CollectionSqliteStorage.reviewSchedulingContextWithLoadBalancerForNow()`
accepts the host-composed scheduling context and Core-resolved preset, nullable
note, nullable fuzz seed, and optional `now`; it resolves one collection timing
and load-balancer cache snapshot, then fixes those values in the resolver.
That callback reuses its snapshot for all answer intervals. Collection-backed
`ReviewSchedulingContext` assembly is closed. Card/preset/note/bury resolution,
the application `get_scheduling_states` call site, answer persistence,
answer-time cache updates, transactions/undo, and Reviewer UI remain open.

### Unit 99 — collection card and home-deck review context selection

`CollectionSqliteStorage.reviewSchedulingContextWithCardLoadBalancerForNow()`
accepts a card ID, base `ReviewSchedulingContext`, load-balancer enablement,
nullable answer fuzz seed, and optional clock. Disabled load balancing returns
the base context before any card, deck, config, timing, or cache lookup. When
enabled, it reads the card, selects `originalDeckId` when nonzero or `deckId`
otherwise, and uses that home deck's config ID. A filtered home deck has no
config ID and leaves the base context unchanged. For a normal deck, the note ID
is supplied only when the stored config has `buryReviews` enabled; a missing
config row retains its config ID and behaves as bury disabled. The method then
attaches Unit 98's resolver from one timing/cache snapshot with the caller's
fuzz seed and preserves all base scheduling inputs. Missing cards fail as a
not-found state error. This closes storage-backed card/home-deck/config/bury
selection only. The app `get_scheduling_states`/answer call site, per-answer
interval application, answer-time cache mutation, card/revlog persistence,
transactions/undo, and Reviewer UI remain open.

### Unit 100 — post-answer load-balancer cache addition

`CollectionLoadBalancerContext.addAnsweredReviewCard()` accepts the
successfully updated card and the already-resolved home deck config ID. It adds
the card's ID, note ID, and post-answer interval to the existing in-memory
`LoadBalancerCache` only when the resulting queue is Review and the config ID
is present. Unknown presets and intervals outside the cache retain Unit 91's
no-op behavior. This closes the post-success cache-add helper only; the app
answer call site, transaction ordering and persistence, error/rollback
coordination, removal semantics where separately needed, undo, and Reviewer UI
remain open.

### Unit 101 — collection composition of review answer states

`CollectionSqliteStorage.reviewCardSchedulingStatesWithCardLoadBalancerForNow()`
accepts a caller-resolved `ReviewCardState`, base `ReviewSchedulingContext`,
card ID, load-balancer enablement, nullable fuzz seed, and optional clock. The
review state and base scheduler settings must come from the same host snapshot.
When enabled, it composes Unit 99's card-specific context once; when disabled,
it calls `nextStates()` with the base context without collection reads. It
returns `ReviewCardState.nextStates()` unchanged and does not derive current
review state or FSRS inputs. `nextStates()` may calculate FSRS answer outcomes
from the supplied context. The method does not persist cards or revlogs or
mutate the cache. This closes read-only answer-state calculation composition
for a supplied review state only. Stored current-state retrieval, filtered-deck
preview/rescheduling, non-review card types, actual answer command application,
cache-update call-site wiring, persistence, transactions/undo, and Reviewer UI
remain open.

### Unit 103 — collection-backed current normal-deck review state

`CollectionSqliteStorage.currentReviewCardStateForNow()` reads the stored card
and its currently assigned deck, requires an ordinary Review card in a normal
deck, and resolves `timingTodayForNow()` once. It applies Core's normal-deck due
rule by clamping the stored due day to `min(card.due, daysElapsed)` and passes
that same `daysElapsed` into `ReviewCardState.fromCard()`. Missing cards,
missing decks, non-review cards, and filtered decks return clear state errors.
This provides current review-state retrieval for normal decks only. Filtered
preview/rescheduling state, new/learning/relearning states, FSRS memory-state
derivation, answer application, answer persistence and cache updates,
transaction/undo behavior, and Reviewer UI remain open.

### Unit 104 — stored normal-deck Review answer states

`CollectionSqliteStorage.reviewCardSchedulingStatesForCardForNow()` reads one
stored card, validates that it is an ordinary Review card in a normal deck,
and projects its current state using one collection timing snapshot. It then
calculates all four answer-button states from the caller's base
`ReviewSchedulingContext`. It resolves the assigned normal deck's config and
projects its scheduler fields while preserving caller-owned dynamic inputs. A
missing config row uses Core-compatible defaults; config ID zero is invalid.
When load balancing is enabled, the same resolved config supplies both the
preset and `buryReviews` behavior, and one timing snapshot feeds state and cache
resolution. When disabled, config is read but load-balancer cache/history is
not. The nullable fuzz seed and other dynamic inputs remain caller-owned, and
the method is read-only: it does not derive FSRS memory state or apply or
persist answers. This closes whole stored normal-deck Review answer-state
calculation with collection-backed resolved config selection. Filtered
preview/rescheduling, new/learning/relearning states, FSRS derivation, answer
application, cache updates, persistence, transactions/undo, and Reviewer UI
remain open.

### Unit 105 — resolved deck config projection into review context

`ReviewSchedulingContext.withDeckConfig()` projects the already Core-normalized
resolved config's review multipliers, interval bounds, leech/lapse settings,
learning/relearning step minutes, and graduation intervals. It derives the
empty-relearning-steps flag from the normalized config's relearning steps and
preserves caller-owned fuzz, load-balancer resolver, FSRS inputs/outcomes, and
other non-config context fields. It does not select or read a deck config,
normalize stored protobuf values, derive FSRS inputs, or assemble non-review
states.

Units 103–109 close stored ordinary Review card retrieval, all four read-only
answer-state calculations with collection-backed config selection, missing
FSRS memory-state derivation, and FSRS answer outcomes for stored normal-deck
Review cards. Unit 110 closes the two FSRS short-term settings for that same
path. Unit 111 closes stored normal-deck New answer-state calculation only.
Remaining scheduler gaps include Relearning state assembly,
filtered-deck preview/rescheduling, answer application, cache updates,
card/revlog persistence, transactions/undo, application call-site wiring, and
Reviewer UI.

### Unit 106 — collection config in stored Review answer states

`CollectionSqliteStorage.reviewCardSchedulingStatesForCardForNow()` resolves
the assigned normal deck's config before calculating answer-button states,
then applies `ReviewSchedulingContext.withDeckConfig()` while preserving
caller-owned fuzz, FSRS results and parameters, feature flags, and other
dynamic inputs. A missing config row follows Core-compatible default config
values; a normal deck with config ID zero returns an explicit invalid-config
error. Load balancing reuses the resolved config for preset and `buryReviews`
selection and shares one timing snapshot with current-state projection. The
disabled path reads scheduler config but does not load cache/history. Config
selection and projection are closed for this stored normal-deck Review answer
path; Unit 108 adds missing FSRS memory derivation, while FSRS answer outcomes
and non-review/filtered-deck state assembly remain open.

### Unit 108 — derive missing FSRS memory from review history

When collection FSRS is enabled and a stored normal-deck Review card has no
memory state, `reviewCardSchedulingStatesForCardForNow()` reads that card's
revlogs through `RevlogStorage`, orders them by revlog ID, and derives the
current memory state with `computeFsrsMemoryState()`. It uses the resolved deck
config's FSRS parameters, historical retention, and UTC-midnight ignore-before
cutoff, plus the existing timing snapshot's `nextDayAt`. Existing memory state
is reused, and a history with no qualifying reviews leaves the state null.
Disabled FSRS does not read revlog history. The caller's supplied FSRS
parameters and answer outputs remain unchanged; FSRS answer intervals and
complete answer-state parity are not part of this unit.

This closes collection-backed memory-state derivation for stored normal-deck
Review cards. FSRS answer outcomes derived from that state and
non-review/filtered state assembly remain open.

### Unit 109 — derive FSRS answer outcomes for stored Review cards

When collection FSRS is enabled, `reviewCardSchedulingStatesForCardForNow()`
uses the resolved deck config's FSRS parameters and the assigned deck's
effective desired retention to calculate all four Core-style FSRS outcomes.
It reuses the current or history-derived memory state and derives elapsed days
from the same timing snapshot's `nextDayAt` and the stored last-review time,
falling back to `RevlogStorage.timeOfLastReview()` and then zero when no time is
available. It attaches those values as precomputed outputs on a copied
`ReviewSchedulingContext`, preserving the caller's other scheduler inputs and
preventing due-based elapsed days from replacing the explicit FSRS interval.

This closes collection-backed FSRS answer interval and memory-state derivation
for stored normal-deck Review cards. FSRS feature-flag settings, short-term
option derivation, non-review/filtered-deck states, answer application and
persistence, cache mutation, transactions/undo, app call-site wiring, and
Reviewer UI remain open.

### Unit 110 — derive FSRS short-term settings for stored Review answers

The stored normal-deck Review answer-state path reads the global
`fsrs_short_term_with_steps_enabled` boolean and derives `fsrsAllowShortTerm`
from the global FSRS enablement and the already-resolved deck config: disabled
FSRS forces false, empty FSRS params use Core's default-params true fallback,
and parameter sets of at least 19 values enable the option only when entries 17
and 18 are both positive. It projects those two settings onto a copy of the
caller's `ReviewSchedulingContext`, preserving its FSRS outputs, parameters,
fuzz, and load-balancer resolver. Both values are read alongside the existing
FSRS setting and use the same resolved config as answer-state calculation.

This closes the two FSRS short-term settings for stored normal-deck Review
answer states. New/learning/relearning card state assembly,
filtered-deck preview/rescheduling, answer application and persistence, cache
mutation, transactions/undo, app call-site wiring, and Reviewer UI remain open.

### Unit 111 — stored normal-deck New answer states

`CollectionSqliteStorage.newCardSchedulingStatesForCard()` reads a stored New
card in its assigned normal deck, clamps its stored due position to zero, and
resolves the deck config with Core defaults when its row is missing. It
projects the normalized deck steps, graduation intervals, and multipliers onto
the caller's context, derives the two FSRS short-term flags from collection
config, and delegates all four buttons to `NewCardState.nextStates()`. Other
caller-owned dynamic context fields remain unchanged. This path does not read
revlogs, derive FSRS memory/outcomes, or load load-balancer history/cache. It is
read-only and reports missing card/deck, non-New card, filtered deck, and
missing config ID errors.

This closes stored normal-deck New answer-state calculation only. At this
point Learning and Relearning state retrieval/assembly, filtered-deck
preview/rescheduling, answer application and persistence, cache mutation,
transactions/undo, app call-site wiring, and Reviewer UI remain open.

### Unit 113 — stored normal-deck Learn answer states

`CollectionSqliteStorage.learningCardSchedulingStatesForCard()` requires the
caller to provide `scheduledSecs` and `elapsedSecs` resolved from one scheduler
snapshot. It does not derive them from the stored queue, due value, or
timestamps. `LearningCardState.fromCard()` projects the stored remaining steps
and memory state along with those exact timings. The method resolves the
assigned normal deck's learning/relearning config, applies Core defaults when
the config row is absent, and composes the two collection FSRS short-term flags
with the caller's existing `ReviewSchedulingContext`. It returns the four
answer-button states without reading revlogs or load-balancer cache/history or
persisting answers. Missing cards/decks/config IDs, non-Learn cards, and
filtered decks fail clearly.

This closes stored normal-deck Learn answer-state calculation only. Relearning
state assembly, filtered-deck preview/rescheduling, answer application and
persistence, cache mutation, transactions/undo, app call-site wiring, and
Reviewer UI remain open until Unit 114 below.

### Unit 114 — stored normal-deck Relearn answer states

`RelearningCardState.fromCard()` projects a stored Relearn card into Core's
paired current learning and review states. It uses caller-resolved
`scheduledSecs` and `elapsedSecs`, and preserves the stored remaining steps,
interval, ease, lapses, and FSRS memory. It rejects cards of other types.

`CollectionSqliteStorage.relearningCardSchedulingStatesForCard()` resolves the
stored card's normal deck config, uses Core defaults when the config row is
missing, and composes that config and the collection FSRS short-term flags with
the caller's scheduler context. It delegates Again/Hard/Good/Easy to the
existing pure Relearn transitions. It does not infer timing, read revlogs or
load-balancer history/cache, mutate stored state, or support filtered decks.
Missing cards/decks/config IDs, non-Relearn cards, and filtered decks fail
clearly. This closes stored normal-deck Relearn state assembly only; filtered
deck preview/rescheduling, answer application, cache mutation, transactions,
app call-site wiring, and Reviewer UI remain open.

### Unit 119 — current Learn state in rescheduling filtered decks

`CollectionSqliteStorage.currentReschedulingFilteredLearningCardState()` reads
a stored Learn card assigned to a filtered deck with rescheduling enabled. The
caller supplies `scheduledSecs` resolved from the current learning step and
`elapsedSecs` from the scheduler timing snapshot; this method does not infer
either value from queue, due, or timestamps. `LearningCardState.fromCard()`
preserves those timings, stored remaining steps, and memory state. The
read-only projection does not read deck config, revlogs, or load-balancer
cache/history. Missing cards/decks, non-Learn cards, normal decks, and
non-rescheduling filtered decks fail clearly. This closes only current
unwrapped Learn-state projection for rescheduling filtered cards;
step/timing resolution, answer-state composition, full filtered
`ReschedulingFilterState` wrapping, other card types, filtered rescheduling
execution, answer application/persistence, transactions/undo, app call-site
wiring, and Reviewer UI remain open.

### Unit 120 — current Relearn state in rescheduling filtered decks

`CollectionSqliteStorage.currentReschedulingFilteredRelearningCardState()`
reads a stored Relearn card assigned to a filtered deck with rescheduling
enabled. The caller supplies `scheduledSecs` resolved from the current
relearning step and `elapsedSecs` from the scheduler timing snapshot; the
method does not infer timing from queue, due, or timestamps.
`RelearningCardState.fromCard()` preserves the supplied timings, remaining
steps, and stored Review interval, ease, lapses, and memory in the paired
current Learning and Review states. This read-only projection does not read
deck config, revlogs, or load-balancer cache/history. It rejects missing
cards/decks, non-Relearn cards, normal decks, and non-rescheduling filtered
decks. This closes only current paired Relearn-state projection for
rescheduling filtered cards; step/timing resolution, answer-state composition,
full filtered `ReschedulingFilterState` wrapping, other card types, filtered
rescheduling execution, answer application/persistence, transactions/undo, app
call-site wiring, and Reviewer UI remain open.

### Unit 121 — current rescheduling-filter wrapper for all stored card types

`CollectionSqliteStorage.currentReschedulingFilteredCardSchedulingState()`
returns the generated `SchedulingState` filtered-rescheduling wrapper for
stored New, Learn, Review, and Relearn cards. It reuses the existing current
state projections, preserving New position resolution, Review effective-due
and timing behavior, and explicit caller-resolved Learn/Relearn timing. It
rejects missing cards/decks, unsupported card types, normal decks, and filtered
decks without rescheduling. The read-only API does not read answer
configuration, revlogs, FSRS history/cache, or mutate collection data. This
closes only current-state wrapper assembly for these four card types; answer
state composition, non-rescheduling Preview wrapping, filtered-card
query/gather, rescheduling execution, answer application/persistence,
transactions/undo, and app/UI integration remain open.

### Unit 118 — current New state in rescheduling filtered decks

`CollectionSqliteStorage.currentReschedulingFilteredNewCardState()` reads a
stored New card assigned to a filtered deck with rescheduling enabled. It
resolves position from nonzero `originalDue`, otherwise stored `due`, and
clamps negative positions to zero before creating `NewCardState`. This
read-only projection returns only the current New state and does not read deck
config, revlogs, or load-balancer cache/history, or calculate answer outcomes.
It rejects missing cards/decks, non-New cards, normal decks, and
non-rescheduling filtered decks. This closes only current unwrapped New-state
projection for rescheduling filtered cards; answer-state composition, full
filtered `ReschedulingFilterState` wrapping, other card types, filtered
rescheduling execution, answer application/persistence, transactions/undo,
app call-site wiring, and Reviewer UI remain open.

### Unit 125 — stored Review answer states in rescheduling filtered decks

`CollectionSqliteStorage.reschedulingFilteredReviewCardSchedulingStatesForCardForNow()`
returns current and Again/Hard/Good/Easy states for a stored Review card
assigned to a rescheduling filtered deck. It resolves current due from nonzero
`originalDue`, otherwise stored `due`, without normal-deck clamping. One
caller-selected timing snapshot drives current elapsed days, FSRS history and
next-state derivation, and optional load-balancer context. The original/home
normal deck supplies the normalized config, with Core defaults when its config
row is absent. Collection FSRS behavior derives missing memory state from
ordered revlogs and computes answer outcomes; the optional load-balancer
resolver uses the home config, bury setting and caller fuzz seed. Current and
answer outcomes use the filtered-rescheduling wrapper, and Again maps to
Relearn when the supplied context makes that transition reachable. Invalid or
missing cards/decks and invalid home deck/config identity fail clearly. This
read-only method does not apply or persist answers. This closes stored
Review-card answer-state composition for rescheduling filtered decks only;
filtered scheduling execution, answer application/persistence,
transactions/undo, app call-site wiring, Preview wrapping, and Reviewer UI
remain open.

### Unit 122 — stored New answer states in rescheduling filtered decks

`CollectionSqliteStorage.reschedulingFilteredNewCardSchedulingStatesForCard()`
returns current and Again/Hard/Good/Easy states for a stored New card assigned
to a filtered deck with rescheduling enabled. It resolves the current position
using nonzero `originalDue`, otherwise stored `due`, and clamps negative
positions to zero. The answer outcomes reuse `NewCardState.nextStates()` with
the original home deck's normalized config and collection FSRS short-term
flags, preserving caller-owned dynamic context and using Core defaults when
the home config row is absent. Every current/outcome Normal state is wrapped
in `SchedulingState.Filtered.ReschedulingFilter.original_state`. Missing or
invalid cards, missing filtered/home decks, normal or non-rescheduling
filtered decks, absent original deck IDs, and missing home config IDs fail
clearly. The read-only API does not read revlogs, FSRS memory history, or
load-balancer cache/history, and does not apply or persist answers.

This closes only stored New-card answer-state composition in rescheduling
filtered decks. Learn, Relearn, and Review outcomes, non-rescheduling Preview
wrapping, filtered-card query/gather, rescheduling execution, answer
application/persistence, transactions/undo, and app/UI integration remain
open.

### Unit 123 — stored Learn answer states in rescheduling filtered decks

`CollectionSqliteStorage.reschedulingFilteredLearningCardSchedulingStatesForCard()`
returns the current and Again/Hard/Good/Easy states for a stored Learn card
assigned to a filtered deck with rescheduling enabled. The caller supplies
`scheduledSecs` for the current learning step and `elapsedSecs` from the same
scheduler timing snapshot; neither is inferred from stored queue, due, or
timestamps. `LearningCardState.fromCard()` preserves the stored remaining
steps and FSRS memory. The answer transitions use the original home deck's
normalized config and collection FSRS short-term flags, preserve caller-owned
dynamic context, and use Core defaults when the config row is absent. Every
current/outcome Normal state is wrapped in
`SchedulingState.Filtered.ReschedulingFilter.original_state`. Missing or
invalid cards, missing assigned/home decks, normal or non-rescheduling
filtered decks, missing original deck IDs, non-normal home decks, and missing
home config IDs fail clearly. This read-only path does not read revlogs, FSRS
memory history, or load-balancer cache/history, and does not apply or persist
answers.

This closes only stored Learn-card answer-state composition in rescheduling
filtered decks. Relearn and Review outcomes, non-rescheduling Preview wrapping,
filtered-card query/gather, rescheduling execution, answer application and
persistence, transactions/undo, and app/UI integration remain open.

### Unit 115 — pure filtered-preview current and answer states

`FilteredPreviewState` and `FilteredPreviewSchedulingStates` model Core's
current filtered-preview state and its Again/Hard/Good/Easy outcomes using
explicit caller-supplied unsigned 32-bit delay seconds. The current state is
unfinished even at a zero-second delay; for answer outcomes, zero seconds
finishes the preview, and Easy always finishes. This closes the pure Preview
transition calculation.

### Unit 116 — collection-backed filtered-preview states

`CollectionSqliteStorage.filteredPreviewSchedulingStatesForCard()` confirms
the stored card and its assigned deck, requires a non-rescheduling filtered
deck, and passes its stored Again/Hard/Good delays to Unit115's pure model.
Core's current state uses the Again delay while remaining unfinished even when
that delay is zero. The method returns all four answer outcomes without
resolving scheduler timing or mutating collection state. Missing cards/decks,
normal decks, and filtered decks configured to reschedule fail clearly. This
closes stored non-rescheduling filtered-preview delay assembly only; filtered
deck search/gathering, rescheduling, normal-state resolution, answer
application, cache updates, persistence, transactions/undo, application
call-site wiring, and Reviewer UI remain open.

### Unit 126 — collection-backed filtered Preview protocol states

`CollectionSqliteStorage.filteredPreviewSchedulingStatesProtoForCard()` reuses
the Unit116 collection validation and Unit115 Preview state calculation, then
wraps current and Again/Hard/Good/Easy in generated
`SchedulingState.filtered.preview` protocol states. It preserves each
`scheduledSecs` and `finished` value, including an unfinished zero-delay
current state and the finished Easy outcome. The read-only wrapper does not
resolve timing, apply answers, mutate caches, or persist scheduling.

This closes only collection-backed filtered Preview protocol-state assembly.
Filtered search/gather, execution, answer application and persistence,
transactions/undo, and Reviewer UI remain open.

### Unit 127 — normal-deck stored-card protocol state assembly

`CollectionSqliteStorage.normalCardSchedulingStatesProtoForCard()` dispatches
stored normal-deck New, Learn, Review, and Relearn cards to their existing
collection-backed answer-state projections, then wraps current and
Again/Hard/Good/Easy states in generated `SchedulingState.normal` values. It
preserves each transition's inner New/Learning/Review/Relearning oneof and
scheduling fields. Learn and Relearn require caller-supplied `scheduledSecs`
and `elapsedSecs`; Review receives the caller's `now`, load-balancer setting,
fuzz seed, and context. The API rejects missing or invalid cards, missing
assigned decks, filtered decks, and timing inputs that do not match the card
type. This closes only generated normal-deck scheduling-state assembly for
stored New/Learn/Review/Relearn cards. Answer application and persistence,
transactions/undo, app call-site wiring, and Reviewer UI remain open.

### Unit 128 — collection card scheduling-state dispatch

`CollectionSqliteStorage.schedulingStatesProtoForCard()` reads a stored card
and selects the existing generated state projection from its assigned deck
mode and card type. Normal decks reuse Unit127's New/Learn/Review/Relearn
assembly; rescheduling filtered decks reuse their matching filtered
New/Learn/Review/Relearn projections; non-rescheduling filtered decks reuse
Unit126's Preview assembly. Current and Again/Hard/Good/Easy remain generated
states in the selected mode's protocol oneofs. Review receives the caller's
timing snapshot, load-balancer setting, fuzz seed, and context, while Learn and
Relearn receive caller-resolved `scheduledSecs` and `elapsedSecs` unchanged.
The API preserves delegated card, deck, configuration, card-type, and required
timing errors. It is read-only and does not apply answers, persist card or
revlog state, or mutate caches. This closes only the unified collection
state-dispatch API; answer application and persistence, transactions/undo,
and application/UI call-site integration remain open.

### Unit 129 — CardAnswer request construction

`anki_backend_models.cardAnswerFromSchedulingStates()` builds the generated
`CardAnswer` request from a card ID, generated `SchedulingStates`, selected
rating, caller-supplied signed 64-bit answer timestamp, and elapsed-answer
milliseconds. It pairs the supplied current state with the outcome selected by
Again/Hard/Good/Easy, preserves normal, filtered Preview, and
filtered-rescheduling protocol wrappers, rejects missing required states and
elapsed values outside `uint32`, and copies the mutable current/outcome state
messages. It does not apply the answer, persist card or revlog changes, update
caches, or introduce answer-call-site wiring. This closes generated request
construction only; answer application, persistence, transactions/undo, and
application/UI call-site integration remain open.

### Unit 130 — collection stored-card CardAnswer request routing

`CollectionSqliteStorage.cardAnswerRequestForCard()` composes
`schedulingStatesProtoForCard()` with
`anki_backend_models.cardAnswerFromSchedulingStates()`. It routes the selected
rating to the corresponding outcome while preserving the generated state
wrapper selected for normal decks, rescheduling filtered decks, or filtered
Preview. The caller's card ID, signed answer timestamp, elapsed milliseconds,
review context and timing, load-balancer and fuzz inputs, and explicit
Learn/Relearn `scheduledSecs` and `elapsedSecs` remain the inputs to the
delegated builders; no timing is inferred from stored rows. Delegated stored
card, deck, card-type, timing, rating, and unsigned elapsed-time validation is
preserved. The API only constructs a request and remains read-only. This closes
only collection-level stored-card CardAnswer request routing/construction;
answer application and persistence, transactions/undo, and Reviewer UI remain
open.

### Unit 131 — persist a supplied post-answer card and revlog

`CollectionSqliteStorage.recordCardAnswerResult()` accepts the caller-computed
post-answer `Card` and `RevlogEntry`, requires them to identify the same
existing card, and updates the card while inserting the revlog in one SQLite
transaction. The operation uses the collection undo journal under the stable
`answerCard` identity, so undo restores the prior card and removes the new
revlog, and redo reapplies both. A revlog ID collision or card update failure
rolls back the whole write. This closes only persistence and undo/redo for
caller-supplied answer results. Scheduler calculation, CardAnswer request
routing, revlog field derivation, load-balancer cache mutation, and
Reviewer/app call-site orchestration remain caller-owned or open.

### Unit 132 — update the review cache after answer persistence

`CollectionSqliteStorage.recordCardAnswerResult()` optionally accepts a
caller-owned `CollectionLoadBalancerContext` and the already-resolved home
deck-config ID. After the atomic card/revlog operation commits, it delegates to
`CollectionLoadBalancerContext.addAnsweredReviewCard()` to add a resulting
Review-queue card to that in-memory cache. Non-review results and missing home
config IDs remain no-ops; failed writes and revlog collisions leave the cache
unchanged. This closes only persistence-to-load-balancer-cache mutation for
caller-supplied answer results. Scheduler answer derivation, home-config
resolution, app call-site orchestration, cache rebuild/undo invalidation, and
Reviewer UI remain open.

### Unit 133 — derive a RevlogEntry from CardAnswer

`anki_backend_models.revlogEntryFromCardAnswer()` converts a supplied
generated `CardAnswer` into the shared `RevlogEntry` model using caller-supplied
`usn` and seconds until day rollover. It derives current and next intervals,
ease factor, and review kind from normal New/Learning/Review/Relearning states,
filtered Preview states, and filtered rescheduling wrappers; maps ratings to
Core's one-based button values; and preserves the answer's exact 64-bit card ID
and timestamp plus elapsed milliseconds. Missing or unsupported state
wrappers and invalid numeric inputs are rejected. The helper does not read the
clock or collection, apply or persist the answer, mutate caches, or write undo
state. This closes only pure revlog derivation from a supplied CardAnswer;
answer application, call-site orchestration, and Reviewer UI remain open.

### Unit 134 — preserve Card custom data in CardAnswer requests

`cardAnswerFromSchedulingStates()` and
`CollectionSqliteStorage.cardAnswerRequestForCard()` accept the caller's
`Card.customData` snapshot and copy it into the selected generated
`CardAnswer.newState.customData`, including an empty string. The current state
remains the unchanged scheduling-state projection because `GetQueuedCards`
does not populate `SchedulingState.custom_data`; the request caller must provide
the Card value to prevent existing custom data from being cleared on answer.
Normal, rescheduling-filtered, and filtered-Preview request construction all
preserve this value without mutating the input states. This closes only Card
custom-data propagation into generated CardAnswer requests; applying the answer,
persisting Card or revlog rows, and Reviewer UI behavior remain separate work.

### Unit 135 — apply a Normal/New CardAnswer state to a Card snapshot

`anki_backend_models.applyNewCardAnswerState()` accepts a generated
`CardAnswer` only when its card ID matches and its `newState` wrapper is exactly
Normal/New. It returns a copied Card with New type/queue, the answer's due
position and custom data, one Core reps increment, and cleared original
position and FSRS memory state. Desired retention is an explicit nullable caller input and is applied
verbatim, including clearing an existing value when null. All other Card fields stay
unchanged, and neither input is mutated. This closes only pure application of a
Normal/New answer to a Card snapshot. Other scheduling states and wrappers,
collection/app wiring, revlog and persistence integration, transaction/undo, and
Reviewer UI remain open.

### Unit 136 — apply a Normal/Learning CardAnswer state to a Card snapshot

`anki_backend_models.applyLearningCardAnswerState()` accepts a generated
`CardAnswer` with a matching card ID, Normal/New or Normal/Learning current
state, and exactly Normal/Learning new state. It returns a copied Card with
Learn type, a caller-resolved intraday Learning or day-Learning queue and due
value, the new remaining-step count and optional memory state, copied custom
data, one reps increment, and Core's original-position behavior. Nullable
desired retention is caller supplied. This closes only pure Normal/Learning
Card snapshot application. Other answer states and wrappers, due calculation,
timing/rollover/fuzz and call-site resolution, revlog and persistence
integration, transactions/undo, app wiring, and Reviewer UI remain open.

### Unit 137 — apply a Normal/Review CardAnswer state to a Card snapshot

`anki_backend_models.applyReviewCardAnswerState()` accepts a generated
`CardAnswer` with a matching card ID, a supported Normal current state (New,
Learning, Review, or Relearning), and exactly Normal/Review new state with its
required scheduled-day, ease-factor, and lapse fields present. It returns a
copied Card with Review type/queue, caller-resolved due day, scheduled interval,
Core-rounded ease factor, answer lapses and optional memory state, zero
remaining steps, copied custom data, one reps increment, and Core's
original-position behavior. Custom data is replaced only when the protocol field
is present; an absent field preserves the Card's existing value. Nullable
desired retention is caller supplied.
This closes only pure Normal/Review Card snapshot application; Relearn and
filtered wrappers, due-day/timing resolution, revlog and persistence
integration, transactions/undo, app wiring, and Reviewer UI remain open.

### Unit 138 — apply a Normal/Relearning CardAnswer state to a Card snapshot

`anki_backend_models.applyRelearningCardAnswerState()` accepts a generated
`CardAnswer` with a matching card ID, a supported Normal current state (New,
Learning, Review, or Relearning), and exactly Normal/Relearning new state with
its paired Review and Learning values present. It maps interval, ease factor,
and lapses from the Review state, and remaining steps and optional FSRS memory
state from the Learning state. The copied Card uses Relearn type, a
caller-resolved Learning or day-Learning queue and due value, one reps
increment, and Core's original-position behavior. Custom data is replaced only
when its protocol field is present. Nullable desired retention remains a
caller-supplied input.
This closes only pure Normal/Relearning Card snapshot application; filtered
Relearning wrappers, due/timing resolution, revlog and persistence integration,
transactions/undo, app wiring, and Reviewer UI remain open.

### Unit 139 — apply and persist Normal CardAnswer results in the collection

`CollectionSqliteStorage.applyAndRecordCardAnswerResult()` accepts a
caller-held Card snapshot and generated CardAnswer, dispatches Normal/New,
Normal/Learning, Normal/Review, and Normal/Relearning to the corresponding
`anki_backend_models` snapshot helper, derives the matching RevlogEntry from
explicit caller-supplied USN and day-rollover seconds, and persists both values
through the existing atomic `recordCardAnswerResult()` operation. Learning and
Relearning due queue/value and Review due day remain explicit caller-resolved
inputs, as does nullable desired retention; no timing or collection state is
read to resolve them. The operation returns the applied Card after commit and
preserves the existing post-commit review-cache update and undo/redo behavior.
Missing, mismatched, malformed, or filtered answers and missing due resolution
are rejected before writes. This closes only collection orchestration for
caller-resolved Normal answers through existing apply/derive/persist/cache
helpers. Due resolution, filtered wrappers, app/Reviewer call-site integration,
additional transaction/undo work, and UI remain open.

### Unit 140 — apply filtered Preview CardAnswer states to a Card snapshot

`anki_backend_models.applyFilteredPreviewCardAnswerState()` accepts a generated
`CardAnswer` whose current and new states are exactly filtered Preview states,
with matching Card ID and required `scheduledSecs`/`finished` fields, and a Card
with a nonzero original deck ID. Unfinished previews require caller-resolved due
seconds and set PreviewRepeat queue. Finished previews restore the original deck
and nonzero original due, clear the restored metadata, and derive New/Review or
Learning/day-Learning queue from card type and restored due; negative queues are
preserved. Reps, ctype, desired retention and other unrelated Card values stay
unchanged. Custom data is copied only when present in the new state, including
an explicit empty value. The pure helper returns a new Card snapshot without
reading time or collection state, deriving a revlog, or persisting. Core
provenance for `rslib/src/scheduler/answering/learning.rs`,
`rslib/src/card/mod.rs`, and `proto/anki/scheduler.proto` is recorded in the
model package `NOTICE.md` and `SOURCE.sha256`. This closes only filtered Preview
Card snapshot application. Unit 141 adds the collection-level apply/record
orchestration described below; filtered rescheduling wrappers, normal-state
re-entry into rescheduling filtered decks, caller-side due calculation, and
app/UI integration remain open.

### Unit 141 — apply and persist filtered Preview CardAnswer results

`CollectionSqliteStorage.applyAndRecordFilteredPreviewCardAnswerResult()`
applies a generated filtered Preview `CardAnswer` to a caller-held Card
snapshot, derives its `RevlogEntry`, and atomically persists both through the
existing answer-result operation. The caller supplies the USN, day-rollover
seconds, and the due timestamp for unfinished Preview answers. The operation
returns the updated Card only after commit and preserves the existing undo,
redo, and post-commit review-cache behavior. It does not resolve timing, read a
stored Card, or access deck configuration or collection state to construct the
snapshot or due timestamp. This closes only collection-level filtered Preview
apply/record orchestration; caller-side timing resolution, collection-level
filtered rescheduling execution and persistence, app/Reviewer call-site
integration, remaining transaction/undo work, and UI integration remain open.

### Unit 142 — apply rescheduling-filtered CardAnswer states to a Card snapshot

`anki_backend_models.applyReschedulingFilteredCardAnswerState()` applies a
generated `CardAnswer` whose current state is a filtered/rescheduling wrapper
with a supported Normal original state. It accepts either a populated
top-level Normal new state, which restores the original deck and clears
filtered metadata before scheduling, or a filtered/rescheduling new state,
which keeps the card in the filtered deck and updates `originalDue` to the
resulting due. Existing Normal/New, Learning, Review, and Relearning snapshot
helpers apply the scheduling values, with due values/queues and nullable
desired retention supplied by the caller. Optional custom data is preserved
when absent and copied when present, including an explicit empty value. This
closes only pure Card snapshot application for generated rescheduling-filtered
answers; collection apply/record wiring, due/timing resolution, other filtered
execution, app/Reviewer integration, and UI remain open.

### Unit 143 — apply and persist rescheduling-filtered CardAnswer results

`CollectionSqliteStorage.applyAndRecordReschedulingFilteredCardAnswerResult()`
applies a generated rescheduling-filtered `CardAnswer` to a caller-held Card
snapshot with `applyReschedulingFilteredCardAnswerState()`, derives its
`RevlogEntry` from explicit caller-supplied USN and day-rollover seconds, and
persists both through the existing atomic `recordCardAnswerResult()` operation.
The caller supplies nullable desired retention and resolved Learning,
Relearning, or Review due inputs as required by the new Normal inner state. A
top-level Normal result leaves the filtered deck; a filtered/rescheduling
result remains filtered. The method returns the updated Card only after commit
and inherits the existing undo, redo, and post-commit cache behavior. It does
not query a stored Card or resolve timing, due, interval, fuzz, or deck
configuration. This closes only collection-level apply/record orchestration
for caller-resolved rescheduling-filtered answers; due/timing resolution,
additional rescheduling behavior, app/Reviewer wiring, additional
transaction/undo scope, and UI remain open.

### Unit 144 — orchestrate one stored-card answer through commit

`CollectionSqliteStorage.answerCard()` reads one stored Card snapshot, builds a
generated `CardAnswer` from the stored-card scheduling-state dispatch and the
requested rating, then routes strictly by the generated Normal, filtered
Preview, or filtered/rescheduling wrappers to the matching apply-and-record
operation. The stored Card's custom data is copied into the answer. The caller
supplies review context, scheduling timing and fuzz inputs, answer timestamp
and duration, USN, day-rollover seconds, desired retention, applicable
Learning/Relearning queue and due or Review due day, unfinished Preview due
timestamp, and optional load-balancer cache context/home config ID. The
operation reuses existing validation, Card/Revlog transaction, undo/redo, and
post-commit cache behavior, and returns only after commit. It does not resolve
due/timing inputs, add bulk answering, or wire application/UI call sites. This
closes only single-card request/apply/record orchestration; due/timing
resolution and app/Reviewer/UI integration remain open.

### Unit 145 — persist the answer timestamp on answered Cards

The composed `CollectionSqliteStorage.answerCard()` path now copies the
generated answer's `answeredAtMillis` to `Card.lastReviewTimeSecs` in whole
Unix seconds for Normal and filtered-rescheduling answers. Filtered Preview
answers retain the stored timestamp. The original stored Card snapshot remains
the transaction's expected-value guard, and the timestamp update is persisted
with the Card and Revlog in the existing undoable operation. This closes only
the composed answer timestamp mutation; answer-duration caps, other
post-answer behavior, due/timing resolution, and app/Reviewer/UI integration
remain open.

### Unit 146 — cap answer duration using caller-resolved deck config

The composed `CollectionSqliteStorage.answerCard()` operation accepts the
caller-resolved answer-duration cap in seconds from the card's home/original
deck config and caps its generated `CardAnswer` before deriving or persisting
the updated Card and Revlog. The capped milliseconds are recorded in the Revlog
for Normal, filtered Preview, and rescheduling answers. The operation validates
the cap's Core uint32 domain and does not read deck config. Correct config
resolution at Normal and filtered callers, other post-answer Core behavior,
due/timing resolution, and app/Reviewer/UI integration remain open.

### Unit 147 — apply caller-resolved leech suspension after a stored-card answer

The composed `CollectionSqliteStorage.answerCard()` operation accepts the
caller-resolved leech action for the card's home/original deck config. When the
generated Normal or filtered-rescheduling answer's resulting Review state is
leeched and the caller selects Suspend, the updated Card queue is set to
Suspended before its atomic Card and Revlog commit. A false flag preserves the
queue from state application, and filtered Preview answers are not treated as
leech transitions. The operation continues to use the generated state as its
leeched signal, validate and apply state before writing, and preserve existing
undo/redo and post-commit load-balancer behavior. This closes only
caller-resolved leech suspension in the composed single-card operation;
deck stats, sibling bury, queue updates, config resolution, due/timing
resolution, and app/Reviewer UI integration remain open.

### Unit 148 — add the Core leech tag during a stored-card answer

The composed `CollectionSqliteStorage.answerCard()` operation now adds Core's
`leech` tag to the answered Card's Note whenever the generated answer's new
state signals a leech, regardless of the caller-resolved suspension action.
Filtered Preview answers and non-leeched results do not add the tag. When a new
tag is needed, existing tags are deduplicated case-insensitively and sorted
case-insensitively, and the stored registry spelling is reused when present.
An already-present `leech` tag leaves the Note unchanged. A missing registry
row is registered with the answer USN, while an existing row is preserved. A
Note whose tags change receives Core's current modification time and the
answer USN. Note and tag-registry writes share the existing atomic undoable
Card+Revlog operation, so undo and redo include all affected rows. This closes
only answer-triggered leech-tag creation and its persistence/undo on the
composed single-card operation; deck stats, sibling bury, queue updates, config
resolution, due/timing resolution, and app/Reviewer UI integration remain
open.

### Unit 149 — update deck statistics during a stored-card answer

The composed `CollectionSqliteStorage.answerCard()` operation now updates
Core-compatible daily deck statistics in the same undoable transaction as the
Card, Revlog, and any leech Note/tag changes. It uses the stored Card's
assigned deck and pre-answer queue, the caller-resolved collection day, and the
generated answer's capped milliseconds. The assigned deck and each existing
parent deck receive the queue-specific studied count and wrapped int32
millisecond delta; a day change resets the stored daily counters first. Deck
modification time and USN follow the answer operation. A stale Card check
finishes before any deck statistic write, and undo/redo includes affected deck
rows. This closes only answer-triggered deck statistics on the composed
single-card operation; sibling bury, queue updates, config resolution,
due/timing resolution, and app/Reviewer UI integration remain open.

### Unit 150 — bury eligible siblings after a stored-card answer

The composed `CollectionSqliteStorage.answerCard()` operation accepts the
caller-resolved new-card, interday-learning, and review sibling-bury flags from
the answered card's home/original deck config. It uses the transaction's
expected pre-answer Card and Note ID, applies Core's gather-order exclusions
based on the original queue, and selects only same-note New, Review, and
DayLearn siblings other than the answered card. Eligible siblings that are
not suspended are stored as `SchedBuried` with the answer USN and Core-compatible
current modification seconds; all other Card fields are preserved. These
changes commit in the existing undoable answer operation with the answered
Card, Revlog, leech Note/tag, and deck statistics, so undo and redo cover all
affected rows. This closes only answer-triggered sibling bury on the composed
single-card operation; queue updates, caller-side config resolution,
due/timing/fuzz resolution, app/Reviewer call-site integration, and UI remain
open.

### Unit 151 — resolve home-deck answer settings from a stored Card

`CollectionSqliteStorage.answerDeckConfigForCard()` reads a stored Card,
validates its assigned deck, and resolves the home deck from nonzero
`Card.originalDeckId` or otherwise the assigned deck. It validates the home
deck's config ID and returns the config ID, answer-duration cap, leech
suspension action, and new/interday-learning/review sibling-bury flags from
that home DeckConfig. A missing config row uses `DeckConfig.defaults()` while
preserving the home config ID. The resolver is read-only and does not resolve
scheduling timing, due values, fuzz, or caller-owned answer inputs. This closes
only stored-card home-config resolution for Unit146/147/150 `answerCard()`
inputs; answer-state config, due/timing/fuzz resolution, scheduling-context
construction, app/Reviewer call-site integration, and UI remain open.

### Unit 117 — current Review state in rescheduling filtered decks

`CollectionSqliteStorage.currentReschedulingFilteredReviewCardStateForNow()`
reads a stored Review card and requires its assigned deck to be a filtered deck
with rescheduling enabled. It resolves effective due to nonzero
`originalDue`, otherwise stored `due`, without normal-deck clamping, and
projects the current state with `ReviewCardState.fromCard()` using one
caller-supplied `timingTodayForNow()` snapshot. This read-only path does not
read deck config, revlogs, FSRS history, or load-balancer cache/history. It
rejects missing cards/decks, non-Review cards, normal decks, and filtered decks
that do not reschedule. This closes only current unwrapped Review-state
projection for rescheduling filtered cards; answer-state composition, full
filtered `ReschedulingFilterState` wrapping, other card types, filtered
rescheduling execution, answer application/persistence, transactions/undo,
app call-site wiring, and Reviewer UI remain open.

- New-card, learning-card, and existing relearning-card pure Again/Hard/Good/Easy
  transitions are now exposed by `NewCardState`, `LearningCardState`, and
  `RelearningCardState` in `anki_backend_models`. Learning-step minutes,
  graduation intervals, deterministic fuzz, and FSRS next states are supplied
  explicitly. Source hashes and AGPL attribution are in the package notice and
  `SOURCE.sha256`.
- FSRS parameter training, including optimizer/autodiff orchestration. The
  post-processing of optimized initial stabilities is available through
  `postProcessOptimizedFsrsParameters()`.
- FSRS memory-state derivation has a pure per-card model in
  `anki_backend_models.computeFsrsMemoryState()`. It takes ordered revlogs,
  parameters, historical retention, cutoff, and the next-day timestamp as
  explicit inputs. Parameter training, collection queries, bulk writes,
  transactions, and rescheduling remain host-owned.
- Remaining scheduler work: caller-side due/timing/fuzz resolution,
  app/Reviewer call-site integration, additional transaction/undo work, and UI.
  Unit139 closes collection orchestration for caller-resolved Normal answers
  through existing apply, revlog derivation, persistence, and cache helpers.
  Unit144 closes one stored-card request/apply/record operation across Normal,
  filtered Preview, and filtered/rescheduling states using caller-resolved
  scheduling inputs. Stored non-rescheduling filtered
  Preview-delay assembly is closed by Unit116. Stored normal-deck Review state retrieval and
  collection-backed FSRS Review answer-state calculation are closed by Units
  103–110; stored normal-deck New answer-state calculation is closed by Unit
  111; Units 113–114 close stored normal-deck Learn and Relearn answer-state
  calculation. Unit117 closes current unwrapped Review-state projection for
  rescheduling filtered cards only. Unit118 closes only the current unwrapped
  New-state projection for rescheduling filtered cards. Unit122 closes only
  stored New answer-state composition for rescheduling filtered cards.
  Unit119 closes only the current unwrapped Learn-state projection for
  rescheduling filtered cards. Unit123 closes only stored Learn answer-state
  composition for rescheduling filtered cards.
  Unit124 closes only stored Relearn answer-state composition for rescheduling
  filtered cards. Unit125 closes only stored Review answer-state composition
  for rescheduling filtered cards; Preview wrapping remains open.
  Unit121 closes current-state `ReschedulingFilterState` wrapping for stored
  New, Learn, Review, and Relearn cards in rescheduling filtered decks. Unit127
  closes normal-deck generated protocol-state assembly for stored New, Learn,
  Review, and Relearn cards; Unit129 closes pure generated CardAnswer request
  construction, Unit130 closes its collection-level stored-card routing, Unit133
  closes pure revlog derivation, Unit134 closes Card custom-data propagation, and
  Unit135 closes pure Normal/New Card snapshot application, Unit136 closes
  pure Normal/Learning Card snapshot application, Unit137 closes pure
  Normal/Review Card snapshot application, and Unit138 closes pure
  Normal/Relearning Card snapshot application. Unit142 closes pure Card
  snapshot application for generated rescheduling-filtered answers. Unit139 closes collection
  orchestration for caller-resolved Normal answers through existing apply,
  revlog derivation, persistence, and cache helpers. Unit144 does not close due
  calculation or caller resolution, app/Reviewer call-site integration,
  additional transaction/undo work, or UI.
  Unit121 does
  not close answer-state composition, Preview wrapping, or rescheduling
  execution.
  Collection-backed due-card history and
  the Unit94 timing-plus-cache context are available; Unit90 groups
  caller-preloaded history, and `CollectionSqliteStorage.deckTree()` provides
  queue-count aggregation. Unit89 adds the pure preloaded-context interval
  decision, and Unit96 adds the pure ReviewState interval hook, but these
  helpers do not complete collection call-site or full cross-platform review
  integration.
- Bulk scheduler answering, caller-side due/timing/fuzz resolution, and
  app/Reviewer call-site integration.
- Other collection transaction and undo work beyond the atomic answer-result
  operation above.
- Reviewer UI, navigation, timing, and platform IO.

These remain in the Core/backend or host adapter until their own shared Dart
units are implemented. This ledger describes the pure transition slice; it does
not claim scheduler execution or full review-session migration.

### Unit 152 — answer timing snapshot

`CollectionSqliteStorage.answerTimingForNow()` resolves
`timingTodayForNow()` once and returns that snapshot's `daysElapsed`, `now`,
and `nextDayAt`, plus `secsUntilDayRollover` derived from the same timestamps.
It rejects a negative or non-uint32 duration instead of silently wrapping the
answer input. This closes only shared-snapshot resolution for the
`daysElapsed` and `secsUntilDayRollover` inputs to `answerCard()`. Answer
timestamp, Review due, Learning/Relearning due, scheduler elapsed/fuzz inputs,
scheduling context, caller integration, and UI remain open.

### Unit 153 — compose answer timing input

The composed `CollectionSqliteStorage.answerCard()` operation now requires one
`CollectionAnswerTiming` object for the collection day and rollover duration.
It uses both values from that same caller-resolved snapshot for deck statistics
and Revlog interval conversion. This closes only the required one-object
plumbing for the day/rollover pair on the composed operation. Answer timestamp,
Review due, Learning/Relearning due, scheduler elapsed/fuzz inputs, scheduling
context, caller/UI integration, and resolving the snapshot remain open.

### Unit 154 — resolve Review answer due day from generated state

The composed `CollectionSqliteStorage.answerCard()` operation now resolves a
Review answer's due day from the generated next Review state's `scheduledDays`
and the same `CollectionAnswerTiming.daysElapsed` snapshot used by the answer.
The public pure `resolveReviewAnswerDueDay()` helper performs Core's unsigned
day addition and signed i32 storage conversion without collection reads or
scheduling transitions. The composed answer API no longer accepts an
independent Review due day; lower-level apply/record APIs retain their explicit
due inputs. This closes only generated Review state plus single-snapshot
due-day resolution for composed answer storage. Learning and Relearning due
resolution, scheduler elapsed/fuzz inputs, scheduling context resolution,
caller/UI integration, and other due types remain open.

### Unit 155 — resolve interday Learning/Relearning due day in composed answers

The composed `CollectionSqliteStorage.answerCard()` operation now resolves
Learning and Relearning queue and due day from the generated next state, using
Core's inclusive `scheduledSecs >= secsUntilDayRollover` barrier, whole-day
offset calculation, captured `daysElapsed`, and signed i32 Card storage
conversion. A generated interday answer is stored in `CardQueue.dayLearn`
without a caller-supplied learning queue or due value; intraday answers use
`CardQueue.learn`. The same generated
state extraction covers ordinary and rescheduling-filtered answer paths. The
public pure `resolveLearningAnswerDueDay()` helper performs no collection reads
or scheduling transitions, and lower-level apply/record APIs keep their
explicit queue and due arguments. This closes only interday Learning/Relearning
queue and due-day resolution for the composed answer operation. Intraday due
timestamp composition, caller/UI integration, scheduler elapsed/fuzz inputs,
scheduling context resolution, and remaining scheduler gaps stay open.

### Unit 156 — compose intraday Learning/Relearning due timestamp

Unit156 introduced the pure `resolveLearningAnswerDueTimestamp()` helper,
which adds a fuzz-resolved intraday delay to `CollectionAnswerTiming.now` and
converts the result to Core's signed i32 Card due representation. It validates
the delay and timing snapshot values as uint32 inputs. At that stage, the
composed `CollectionSqliteStorage.answerCard()` API accepted the caller's
`fuzzedLearningSecs` for ordinary and rescheduling-filtered answers. Unit157
below supersedes that input with internally derived seeded interval fuzz.
Interday DayLearn continues to use Unit155's generated due-day resolver, and
lower-level apply/record APIs retain their explicit absolute due values.

### Unit 157 — derive Learning interval fuzz and intraday due

The public pure `resolveLearningAnswerDueTimestamp()` helper adds a
fuzz-resolved intraday delay to `CollectionAnswerTiming.now` and converts the
result to Core's signed i32 Card due representation. It validates the delay and
all timing snapshot values as uint32 inputs. `fuzzLearningIntervalSecs()`
reproduces Core's Float32 upper-bound calculation and seeded rand 0.9.4 `u32`
range sampling. The composed `CollectionSqliteStorage.answerCard()` path derives
this fuzz from generated Learning/Relearning scheduled seconds and its existing
`fuzzSeed`, then resolves due from that delay and the same captured timing
snapshot for ordinary and rescheduling-filtered answers. Interday DayLearn
continues to use Unit155's generated due-day resolver, and lower-level
apply/record APIs retain their explicit absolute due values. This closes only
deterministic Learning interval fuzz and its composed intraday due path. Answer
timestamp, elapsed/scheduling context, app/UI integration, and remaining
scheduler gaps stay open.

### Unit 158 — derive answer timestamp from the timing snapshot

`CollectionAnswerTiming` now preserves the captured instant in milliseconds as
well as the scheduler's whole-second value. `answerTimingForNow()` passes one
captured `DateTime` to collection timing resolution and derives both values
from it. The composed `CollectionSqliteStorage.answerCard()` no longer accepts
a separate `answeredAtMillis`; it builds the generated answer timestamp and
updates `Card.lastReviewTimeSecs` from the same timing snapshot. Normal and
rescheduling-filtered answers store the snapshot's Unix seconds, while
filtered Preview retains its existing Card timestamp, matching Core's
`answer_card_inner()` behavior. Lower-level request construction still accepts
an explicit timestamp. This closes only timestamp snapshot composition and
`lastReviewTimeSecs` parity in the composed operation; caller/UI integration
and remaining scheduler gaps stay open.

### Unit 159 — derive scheduler `now` from the answer timing snapshot

The composed `CollectionSqliteStorage.answerCard()` no longer accepts an
independent scheduler `now`. It converts `CollectionAnswerTiming.answeredAtMillis`
to a local `DateTime` and forwards that instant to card-answer request
construction, so scheduling state and the generated answer use the same
captured answer instant. Lower-level scheduling and request APIs retain their
explicit optional `now` inputs. This closes only the composed scheduler-time
composition gap; scheduler elapsed/context inputs, configuration resolution,
app/UI integration, and remaining scheduler gaps stay open.

### Unit 160 — derive filtered Preview due from generated state

The composed `CollectionSqliteStorage.answerCard()` no longer accepts a separate
`dueTimestampSecs`. For unfinished filtered Preview answers, it fuzzes the
generated Preview state's `scheduledSecs` with the existing Unit157 seeded
Learning interval helper and resolves the due timestamp from the same
`CollectionAnswerTiming.now` snapshot. Finished Preview answers continue to
restore the original due without deriving or requiring a timestamp. The lower
level apply/record APIs retain their explicit due argument. This closes only
composed filtered Preview due-time resolution; filtered deck gathering,
elapsed/context resolution, app/UI integration, and remaining scheduler gaps
stay open.

### Unit 161 — derive Learning/Relearning elapsed seconds from the stored Card

The composed `CollectionSqliteStorage.answerCard()` no longer accepts caller
`elapsedSecs` for Learning or Relearning scheduling-state generation. It
derives elapsed seconds from the already-read Card snapshot, caller-resolved
`scheduledSecs`, and the same `CollectionAnswerTiming` used by the answer.
Learn queue cards use the prior step's fuzzed due origin with Core's
`card.id + card.reps.wrapping_sub(1)` seed; DayLearn cards use Core's
minimum-one-day elapsed calculation and i32/u32 conversions. The lower-level
scheduling and apply/record APIs retain their explicit elapsed inputs, and
`scheduledSecs` remains caller-resolved. This closes only elapsed-seconds
composition for stored Learn/Relearn cards; step resolution, scheduling
context, app/UI integration, and remaining scheduler gaps stay open.

### Unit 162 — derive Learning/Relearning current delay from the stored Card's home config

The composed `CollectionSqliteStorage.answerCard()` operation no longer accepts
caller-resolved `scheduledSecs` for Learning or Relearning answers. It reads the
stored Card, resolves its home DeckConfig using nonzero `originalDeckId` for
filtered cards and the assigned deck otherwise, and selects the current delay
from that config's Learning/Relearning steps and the Card's remaining steps.
Missing config rows use Core defaults. Lower-level scheduling and answer APIs
retain their explicit delay inputs. This closes only composed current-step-delay
resolution; elapsed/context resolution, app/UI integration, and remaining
scheduler gaps stay open.

### Unit 163 — resolve composed answer settings from the stored Card's home config

The composed `CollectionSqliteStorage.answerCard()` operation no longer accepts
caller-provided answer cap, leech suspension, sibling bury flags, or home config
ID. It resolves those values from the stored Card's home DeckConfig, using
nonzero `originalDeckId` for filtered cards and the assigned deck otherwise;
missing config rows use Core defaults. The resolved config ID also keys
post-answer load-balancer cache updates. The public
`answerDeckConfigForCard()` projection and lower-level apply/record APIs remain
available with their existing contracts. This closes only composed answer
configuration resolution; answer context, Review elapsed, UI/call-site wiring,
and remaining scheduler gaps stay open.

### Unit 164 — derive composed answer desired retention from the stored Card's home deck

The composed `CollectionSqliteStorage.answerCard()` operation no longer accepts
caller-provided desired retention. It uses the stored Card's home deck and
resolved DeckConfig, applying a normal deck's desired-retention override or
falling back to the config value; filtered cards use their original home deck.
Missing config rows use Core defaults, and the value is passed to answer
application only when collection FSRS is enabled. Lower-level APIs retain their
explicit nullable desired-retention inputs. This closes only composed desired
retention resolution; Review context, UI/call-site wiring, and remaining
scheduler gaps stay open.

### Unit 165 — derive the composed answer fuzz seed from the stored Card

The composed `CollectionSqliteStorage.answerCard()` operation no longer
accepts a caller-provided `fuzzSeed`. It derives one seed from the stored Card's
ID interpreted as u64 plus reps truncated to u32, with wrapping u64 addition,
matching pinned Anki Core's normal-answering `get_fuzz_seed()` behavior. That
seed is used for scheduler answer generation, Learning/Relearning interval
fuzz, filtered Preview due resolution, and load-balancer composition.
Lower-level request, state, and load-balancer APIs keep their explicit nullable
seed inputs and existing null-seed behavior. This closes only composed answer
fuzz-seed resolution; review fuzz-factor inputs, Review/context fields,
UI/call-site wiring, and remaining scheduler gaps stay open.

### Unit 166 — derive composed answer fuzz factor from the stored Card

The composed `CollectionSqliteStorage.answerCard()` operation now derives
`ReviewSchedulingContext.fuzzFactor` from Unit165's stored-Card answer fuzz
seed, matching `CardStateUpdater::state_context()` and `get_fuzz_factor()` in
pinned Anki Core. The seeded `rand 0.9.4` f32 range sample uses the existing
`StdRng` word stream, drops the low nine bits, constructs a `[1, 2)` Float32,
and subtracts one with Core-compatible rounding. Other caller-owned context
values remain unchanged. Lower-level state and request APIs retain explicit
fuzz factors, including null's no-fuzz behavior. This closes only the composed
answer fuzz-factor gap; UI/call-site wiring and remaining scheduler gaps stay
open.

### Unit 167 — derive composed answer USN from client collection mode

The composed `CollectionSqliteStorage.answerCard()` operation no longer
accepts a caller-provided USN. It uses Core's client-side collection USN
(`-1`) for the answered Card, Revlog, deck-stat, sibling-bury, and leech-tag
mutations, regardless of the collection's stored `col.usn`. Lower-level
explicit-USN apply/record APIs retain their existing contracts. This closes
only composed answer USN resolution; server-sync behavior and UI/call-site
wiring remain outside this unit.

### Unit 168 — derive composed answer scheduler settings from the stored Card's home config

The composed `CollectionSqliteStorage.answerCard()` path now projects the
resolved stored Card home `DeckConfig` into `ReviewSchedulingContext` before
applying the stored-card seeded fuzz factor. Hard/easy/interval multipliers,
maximum review interval, leech threshold, lapse settings, learning/relearning
steps, and graduation intervals therefore come from the same home config used
by Core's `CardStateUpdater::state_context()`. Caller-owned FSRS outputs and
parameters, load-balancer resolvers, and runtime relearning/FSRS flags remain
intact; lower-level explicit-context APIs are unchanged. This closes only
composed answer scheduler-setting selection; UI/call-site wiring and remaining
scheduler gaps stay open.

### Unit 169 — derive composed Learning/Relearning FSRS answer outcomes

The composed `CollectionSqliteStorage.answerCard()` path now replaces caller
FSRS next outcomes for stored Learning and Relearning cards with outcomes
computed from the stored Card memory state, or its Revlog history when memory
state is absent, the resolved home DeckConfig and desired retention, and the
existing collection answer timing snapshot. When collection FSRS is disabled,
stale caller outcomes are cleared for these card types. Other dynamic context
fields and the lower-level explicit-context APIs remain unchanged; normal
Review and filtered Review derivation paths are unaffected. This closes only
composed Learning/Relearning FSRS outcome derivation; UI/call-site wiring and
remaining scheduler gaps stay open.

### Unit 170 — clear caller FSRS context when collection FSRS is disabled

The composed `CollectionSqliteStorage.answerCard()` path now clears caller
FSRS next states, parameters, desired retention, and short-term flags whenever
collection FSRS is disabled, including normal and rescheduling-filtered Review
answers. Non-FSRS context fields remain intact, FSRS-enabled per-path behavior
is unchanged, and lower-level explicit-context APIs retain their contracts.
This closes only composed answer FSRS-context gating; UI/call-site wiring and
remaining scheduler gaps stay open.

### Unit 171 — derive Review Again Relearning inputs from the home config

The composed `CollectionSqliteStorage.answerCard()` path now derives a
Review card's Again-to-Relearning delay and remaining-step input from the
stored Card's resolved home DeckConfig. The first configured Relearning step
sets the delay in seconds using Core's Float32 conversion, empty steps clear a
conflicting caller delay, and the remaining-step input follows Core's
`remaining_for_failed()` count. Normal and rescheduling-filtered Review cards
use their resolved home config. Other context values, FSRS behavior, and
lower-level explicit-context APIs remain unchanged. This closes only composed
Review Again Relearning input derivation; UI/call-site wiring and remaining
scheduler gaps stay open.

### Unit 172 — derive initial ease from the home config

`ReviewSchedulingContext` now carries an initial ease factor with the existing
2.5 default, and New/Learning graduation uses that context value when creating
the resulting Review state. `withDeckConfig()` projects the resolved config's
normalized `initialEase`; composed stored-card answers already pass the home
config through this projection. Caller-created contexts and lower-level answer
APIs retain the 2.5 default unless a config is explicitly projected. This
closes only initial ease selection for New/Learning graduation; other scheduler
gaps and UI/call-site wiring remain open.

### Unit 173 — derive New-card FSRS answer outcomes

The composed `CollectionSqliteStorage.answerCard()` path now derives FSRS next
states for stored New cards from a null current memory state, Core's elapsed-day
source, the resolved home DeckConfig parameters and desired retention, and the
answer timing snapshot. This replaces conflicting caller outcomes for normal
and rescheduling-filtered New cards when collection FSRS is enabled. When FSRS
is disabled, existing clearing behavior remains; other card types and lower-
level explicit-context APIs retain their behavior. This closes only composed
stored New-card FSRS outcome derivation; UI/call-site wiring and remaining
scheduler gaps stay open.

### Unit 174 — assemble FSRS training items from collection revlogs

`CollectionSqliteStorage.fsrsTrainingItems()` now reads all revlog rows in
card/ID order, groups them by signed card ID, and delegates to the existing
deterministic FSRS training-item projection using explicit `nextDayAt` and
`ignoreRevlogsBefore` inputs. This closes collection-backed training-item
assembly only; FSRS parameter optimization, training UI/progress, and
persistence remain open.

### Unit 175 — prepare FSRS training and initialization datasets

`prepareFsrsTrainingData()` partitions FSRS items with exactly one long-term
review into the initialization dataset and applies the pinned FSRS 5.2.0
outlier selection when requested. It returns immutable, deterministic
initialization and optimizer-training lists; `filterOutliers: false` bypasses
filtering and returns the non-initialization partition as the optimizer set.
This closes dataset preparation only. Recency
weighting/time-series validation, optimizer model fitting, progress reporting,
and collection persistence/UI remain open.

### Unit 176 — weight FSRS training items by recency

`weightFsrsTrainingItemsByRecency()` now applies FSRS 5.2.0's recency weights
to caller-supplied training items already ordered by review timestamp. It keeps
item order and identity and matches Core's Float32 formula. Time-series
validation splits, optimizer model fitting, progress reporting, collection
orchestration, and UI remain open.

### Unit 177 — split FSRS training items by time series

`splitFsrsTrainingItemsByTimeSeries()` now creates immutable expanding-window
training and validation folds from FSRS items already ordered by review
timestamp, matching FSRS 5.2.0 segment boundaries and final-fold remainder
behavior. This closes time-series splitting only; optimizer model fitting,
progress reporting, collection orchestration, and UI remain open.

### Unit 178 — calculate FSRS average recall

`calculateAverageFsrsRecall()` now measures the mean recall across each FSRS
training item's current review, using the FSRS 5.2.0 `rating > 1` predicate and
Core Float32 ratio. Average recall is available while optimizer fitting,
time-series evaluation orchestration, progress reporting, collection
integration, and UI remain open.

### Unit 179 — initialize FSRS stability parameters

`initializeFsrsStabilityParameters()` now derives the four initial stability
values from FSRS 5.2.0 initialization examples and average recall, returning the
retained per-rating item counts. Initial-stability parameter derivation is
available; optimizer model fitting, time-series evaluation orchestration,
progress, collection integration, and UI remain open.

### Unit 208 — post-process optimized FSRS initial stabilities

`postProcessOptimizedFsrsParameters()` takes a 21-value optimized Float32
parameter vector and retained initialization rating counts, removes optimized
stabilities for ratings without positive counts, and reuses the FSRS 5.2.0
initialization smoothing, fill, and clamp logic. It returns four post-processed
stabilities followed by optimized weights 4–20 as an immutable snapshot.
Optimizer/autodiff training, collection integration, and UI remain open.

### Unit 180 — clip FSRS optimizer parameters

`clipFsrsParameters()` applies the pinned FSRS 5.2.0 per-parameter bounds,
including the relearning-step ceiling and short-term parameter floor, with
source-compatible Float32 operation order and slice behavior. Transcendental
result bits follow Dart's math runtime; Rust leaves `f32::powf` precision
platform-dependent. This makes FSRS parameter clipping available while
optimizer model fitting, time-series evaluation orchestration, progress,
collection integration, and UI remain open.

### Unit 181 — reduce FSRS weighted binary cross entropy

`calculateFsrsBinaryCrossEntropy()` now ports FSRS 5.2.0's weighted BCE loss
with Burn's Mean, Sum, and Auto reductions and source-compatible Float32
operation order. Weighted BCE reduction is available; full model fitting,
evaluation orchestration, progress reporting, collection integration, and UI
remain open. This helper does not implement FSRS model fitting or evaluation
orchestration.

### Unit 182 — calculate FSRS L2 regularization penalty

`calculateFsrsL2Regularization()` ports the pinned FSRS 5.2.0 training
regularization penalty with Float32 tensor arithmetic and a Float64 batch scale.
The L2 penalty is now available; optimizer fitting/autodiff/gradients,
evaluation orchestration, progress reporting, collection integration, and UI
remain open.

### Unit 183 — mask frozen FSRS parameter gradients

`maskFsrsParameterGradients()` applies the pinned FSRS 5.2.0 training gradient
freeze projections for initial stability (`[0, 4)`) and short-term stability
(`[17, 20)`) over an exact 21-value Float32 vector. The freeze projections are
available while optimizer/autodiff integration, full model fitting, evaluation
orchestration, progress reporting, collection integration, and UI remain open.

### Unit 184 — FSRS cosine annealing learning rate

`FsrsCosineAnnealingLr` ports the deterministic state and step behavior of
FSRS 5.2.0's cosine annealing scheduler, including its period boundary and
nonnegative integer record semantics. The cosine learning-rate schedule is
available while optimizer/autodiff integration, model fitting, evaluation
orchestration, progress, collection integration, and UI remain open.

### Unit 185 — FSRS training batch packing

`packFsrsTrainingBatch()` converts caller-ordered weighted FSRS training items
into immutable, tensor-compatible values: sequence-major padded time and rating
histories, current delta times, binary labels, and weights. It preserves item
order and Float32 rounding. Deterministic value packing is available while
shuffle/RNG, batch iteration, autodiff, optimizer integration/model fitting,
evaluation orchestration, progress, collection integration, and UI remain open.

### Unit 186 — stable FSRS training history-length ordering

`sortFsrsTrainingItemsByReviewLength()` returns weighted FSRS training items in
ascending review-history length, preserving item identity and input order among
ties. Stable length ordering is available while seeded shuffling/RNG, batch
iteration, autodiff, optimizer/model fitting, evaluation orchestration,
progress, collection integration, and UI remain open.

### Unit 187 — FSRS training batch chunking

`sortAndChunkFsrsTrainingItemsByReviewLength()` combines stable ascending
history-length ordering with immutable consecutive batches of at most the
requested size. Sorted fixed-size batching is available while seeded
shuffling/RNG, iteration/progress, autodiff, optimizer/model fitting,
evaluation orchestration, collection integration, and UI remain open.

### Unit 188 — seeded FSRS training batch shuffle

`FsrsTrainingBatchShuffle` returns seeded immutable permutations of batch
indices, matching FSRS 5.2.0 `ShuffleDataLoader::iter()` and the pinned rand
0.9.4 `SliceRandom::shuffle()` word stream across successive calls. Seeded
batch-index shuffling is available while full dataloader iteration/progress,
autodiff, optimizer/model fitting, evaluation orchestration, collection
integration, and UI remain open.

### Unit 189 — FSRS training progress projection

`FsrsTrainingSplitProgress` and `FsrsTrainingProgress` expose immutable
per-split and combined progress values using the FSRS 5.2.0 `ProgressState`
arithmetic over caller-supplied counts. Progress projection is available while
collector synchronization/abort handling, training orchestration, autodiff,
optimizer/model fitting, evaluation orchestration, collection integration,
and UI remain open.

### Unit 190 — immutable FSRS training progress updates

`updateFsrsTrainingProgressSplit()` returns a new immutable progress snapshot
with only the selected split's epoch and item counts replaced. Immutable split
progress updates are available while collector synchronization/abort handling,
training orchestration, autodiff, optimizer/model fitting, evaluation
orchestration, collection integration, and UI remain open.

### Unit 191 — immutable FSRS training progress completion

`finishFsrsTrainingProgress()` returns a new immutable progress snapshot with
the same split values in the same order and `finished` set to `true`, matching
Core's explicit completion-flag projection. This value update is available
while completion-path/error orchestration, locks, abort/interrupter behavior,
training loops, autodiff, optimizer/model fitting, evaluation orchestration,
collection integration, and UI remain open.

### Unit 192 — FSRS training iteration count projection

`calculateFsrsTrainingIterationCount()` ports FSRS 5.2.0's deterministic
training iteration-count expression, including the extra batch slot for empty
datasets and exact batch multiples. Training iteration-count calculation is
available while actual training/dataloader iteration and progress updates,
autodiff, optimizer/model fitting, evaluation orchestration, collection
integration, and UI remain open.

### Unit 193 — FSRS training batch permutation retrieval

`orderFsrsTrainingBatchesByIndices()` returns immutable existing batch values
in a validated complete permutation of their indexes, preserving batch
identity. Permutation-index retrieval is available; Unit 194 adds its cursor
iteration and progress. Tensor autodiff, optimizer/model fitting, evaluation
orchestration, collection integration, and UI remain open.

### Unit 194 — FSRS training batch iteration and cursor progress

`FsrsTrainingBatchIterator` traverses batches in a caller-supplied complete
permutation, preserving batch identity and returning `null` after exhaustion.
Its immutable progress snapshots report the cursor and ordered batch count;
empty traversal is complete at 0/0. Permuted batch traversal with cursor
progress is available while optimizer/autodiff/model fitting, evaluation
orchestration, collection integration, and UI remain open.

### Unit 197 — FSRS training batch retrievability predictions

`predictFsrsTrainingBatchRetrievability()` adapts the pinned FSRS 5.2.0
training model's forward, step, and power-forgetting-curve calculations over
immutable sequence-major batches. It returns current-review Float32 predictions
in item order and keeps prediction separate from the existing BCE reduction.
Training predictions are available; gradients/autodiff, optimizer updates,
model fitting, evaluation orchestration, collection integration, and UI remain
open.

### Unit 198 — compose the FSRS training batch objective

`calculateFsrsTrainingBatchObjective()` composes the pinned FSRS 5.2.0
training batch's Sum-reduced weighted BCE from supplied retrievabilities with
the batch-scaled L2 parameter penalty, preserving the final Float32 addition.
The scalar training objective is available; gradients/autodiff, optimizer
updates, model fitting, evaluation orchestration, collection integration, and UI
remain open.

### Unit 199 — deterministic FSRS Adam update

`stepFsrsAdam()` applies Burn 0.17.1's pure Float32 Adam vector update using
FSRS 5.2.0's beta values and epsilon, returning immutable parameter and moment
snapshots. The optimizer update is available for supplied gradients; automatic
gradient calculation, full model fitting, evaluation orchestration, collection
integration, and UI remain open.

### Unit 200 — FSRS validation loss over batches

`calculateFsrsValidationLoss()` predicts retrievabilities and composes the
Sum-reduced BCE plus L2 penalty for each caller-ordered validation batch, using
the batch's actual item count and the training-set total size. It accumulates
Float32 batch objectives in Float64 and divides by the total validation item
count. Validation-loss scoring is available while model selection, full
training orchestration, autodiff, collection integration, and UI remain open.


### Unit 201 — deterministic FSRS best-model selection

`FsrsBestModelSnapshot` holds immutable validation-loss and parameter values,
and `selectFsrsBestModel()` returns the candidate only when its already-computed
validation loss is strictly lower than the current best. Equal, greater, and NaN
candidate losses preserve the existing snapshot, matching Rust floating-point
comparison semantics. Best-model selection is available while training-loop
orchestration, autodiff, collection integration, and UI remain open.

### Unit 206 — compose validation scoring and best-model selection

`composeFsrsValidationModelSelection()` scores candidate parameters over
caller-ordered validation batches with the Unit 200 loss helper, then applies
Unit 201's strict best-model selection and returns the loss, selected immutable
snapshot, and candidate-selection status. Empty validation retains the current
best through the source-compatible NaN comparison. One validation-and-best-
selection step is available; training, gradient calculation, progress,
collection integration, and UI remain open.

### Unit 202 — FSRS training early-return parameter selection

`selectFsrsTrainingParameters()` applies the pinned FSRS 5.2.0 branch order to
already-prepared training and initialization counts: fewer than eight retained
items select default parameters; otherwise equal counts or fewer than 64
retained items select initialized parameters; remaining cases require
optimizer training. Selected values are immutable snapshots, and malformed or
nonfinite parameter vectors are rejected. Result selection is available while
data preparation, average-recall derivation, initialization, optimizer
training, progress/cancellation handling, model selection orchestration,
collection integration, and UI remain open.

### Unit 203 — filter overlong FSRS training sequences

`filterFsrsTrainingItemsByMaxSequenceLength()` filters weighted training items
to the training model's maximum history length (default 64), preserving input
order and weighted item identity. This filter is available as a pure model
helper; training orchestration, optimizer/autodiff, evaluation, collection
integration, and UI remain open.

### Unit 204 — compose one FSRS training parameter update

`updateFsrsTrainingParameters()` applies the pinned FSRS 5.2.0 update order to
an exact 21-value parameter and gradient vector: configured initial-stability
and short-term gradient freezes, one Burn-compatible Adam step, then parameter
clipping using the relearning-step count and short-term setting. One already-
differentiated update is available; gradient calculation, the training loop,
validation, progress reporting, collection integration, and UI remain open.

### Unit 205 — apply a scheduled rate to one FSRS training update

`updateFsrsTrainingParametersForScheduledBatch()` advances the caller-owned
cosine learning-rate scheduler once, then applies its rate through the Unit204
gradient-mask, Adam, and clip update. A zero cosine-trough rate is valid: Adam
moments advance, parameters stay unchanged before clipping, and clipping still
runs. Scheduled single-batch parameter updates are available; gradient
calculation, epoch orchestration, validation, progress, collection integration,
and UI remain open.

### Unit 207 — FSRS collector progress and abort projection

`transitionFsrsTrainingProgressCollector()` first replaces the selected split's
progress counts, then returns whether the supplied abort snapshot requests an
interruption, matching FSRS 5.2.0 `ProgressCollector::render_train()` ordering.
This immutable value transition leaves mutex/lock ownership, shared abort
publication, `TrainingInterrupter` control, callback delivery, training
lifecycle, collection integration, and UI with the caller.

### Unit 209 — FSRS training batch objective gradients

`calculateFsrsTrainingBatchGradients()` differentiates the pinned FSRS 5.2.0
Sum weighted BCE and batch-scaled L2 objective through the sequence-major
training model. It returns an immutable Float32 gradient vector and preserves
the source initialization, padding, clamp, and branch-selection behavior.
Gradient calculation for one batch is available; epoch orchestration,
validation/model selection, optimizer and scheduler advancement, progress,
collection integration, and UI remain separate.

### Unit 210 — one FSRS training-batch optimization step

`anki_backend_models.optimizeFsrsTrainingBatch()` advances the caller-owned
cosine scheduler before calculating one packed batch's Sum weighted BCE and
batch-scaled L2 gradients, then applies the configured freeze masks, one
Burn-compatible Adam update, and parameter clipping in FSRS 5.2.0 source order.
Its immutable result carries the objective gradient, scheduled rate, clipped
parameters, Adam state, and scheduler step count into the next batch. A zero
rate still advances Adam moments and runs clipping; gradient-validation
failures retain the source scheduler side effect. A single optimization step
is available; batch/epoch iteration, validation, progress, collection
integration, and UI remain open.

### Unit 211 — one source-ordered FSRS training epoch

`trainFsrsTrainingEpoch()` creates one iterator from the caller-owned seeded
batch loader and optimizes each returned batch once, carrying clipped
parameters and Adam moments forward while advancing the caller-owned cosine
scheduler. After each update it replaces the selected split's progress with
the iterator's batch counts, calls the optional progress callback, then checks
the optional abort callback. Interruption returns the just-updated state and
progress. An empty traversal performs no optimizer or callback calls. This
helper covers one epoch's training side only; validation, best-model selection
orchestration, outer epoch lifecycle, collection integration, and UI remain
separate.

### Unit 212 — one source-ordered FSRS validation pass

`runFsrsValidationPass()` adapts the validation portion immediately following
one epoch in FSRS 5.2.0 `src/training.rs::train()`. Unless the training epoch
already requested interruption, it consumes exactly one iterator from the
stateful validation loader and visits its seeded batch order. Each batch's
Float32 Sum BCE plus batch-scaled L2 objective is accumulated in Float64. The
optional abort callback is queried after each successfully scored batch; a
partial pass still divides by the full validation item count before strict
best-model selection. An empty pass yields NaN and preserves the current best.
Malformed batches retain iterator and loader RNG consumption. This unit does
not compose the validation pass with the training epoch or outer multi-epoch
lifecycle; collection integration and UI also remain separate.

### Unit 213 — one source-ordered FSRS training and validation epoch

`runFsrsTrainingValidationEpoch()` composes Unit 211's
`trainFsrsTrainingEpoch()` with Unit 212's `runFsrsValidationPass()` in the
pinned FSRS 5.2.0 `training.rs::train()` order. Training progress callbacks
and interruption checks finish first. The epoch then invokes the validation
helper once with the final training parameters and caller's current-best model.
When training was interrupted, that helper returns its existing interrupted-
entry result without consuming validation loader RNG or selecting a model;
otherwise one validation traversal runs and preserves strict lower-loss
selection and partial-pass interruption behavior. Errors propagate without
rolling back iterator, scheduler, or Adam side effects. This composes one pair
of phases only; the outer multi-epoch loop, progress locks and async
cancellation publication, collection integration, and UI remain separate.

### Unit 214 — source-ordered multi-epoch FSRS training loop

`runFsrsTrainingLoop()` ports the outer `for epoch in 1..=num_epochs` loop in
FSRS 5.2.0 `src/training.rs::train()`, invoking Unit 213 once per attempted
epoch and carrying parameters, Adam state, scheduler advancement, progress, and
best-model selection forward. It accepts initialized state, caller-owned
training and validation loaders, scheduler, split/progress snapshot, and
callbacks; it does not initialize a model, create loaders, seed RNG, or
configure the scheduler. Training interruption exits immediately and skips
validation. Validation interruption does not trigger an outer pre-epoch check:
the next epoch starts, and its first training batch is updated before the
shared, latched abort state is observed by the post-update callback. A final
validation interruption returns the explicit `FSRSError::Interrupted` outcome.
Zero epochs preserve supplied state and consume no loader permutations. The
result is immutable and reports best model, last training state, attempted and
completed epoch counts, scheduler steps, and outcome. Exceptions propagate
without rolling back loader, scheduler, or optimizer side effects. Model
initialization and early returns, data preparation, progress locks/async
cancellation publication, collection integration, and UI remain separate.

### Unit 215 — source-ordered FSRS training-input preparation

`prepareFsrsTrainingInput()` composes the FSRS 5.2.0 `compute_parameters()`
preparation stages through, but not including, `train()`. It prepares and
outlier-filters data, calculates average recall from the retained training
items, and returns default parameters below eight items without initializing
stabilities. Otherwise it derives initialization stabilities and rating
counts, builds the initialized 21-value vector, and applies the Unit 202 branch
selection. Only the optimizer branch assigns recency weights and filters
histories longer than 64, preserving input order and item identity. The result
is immutable and uses distinct default, initialized, and optimizer variants.
Loader, scheduler, and optimizer construction, invoking Unit214's training
loop, progress completion, optimized-parameter post-processing, collection
integration, and UI remain separate.

The source is FSRS 5.2.0 (`training.rs` SHA-256
`9d69b14b82145f1c562d355dcfdcda56ec9da7b6e9da69db1c5ab4c12645214f`; crate
SHA-256 `cab5f80c16d1d07e492a6828478ecb9f379f142ba6f19fa3b7955edd180ddc2e`).

### Unit 226 — collection-backed Reviewer Auto Advance

The Flutter Reviewer now creates the existing shared `AutoAdvance<Int64>` for
each session and resolves question/answer actions, durations, and wait-for-audio
from the displayed card's effective home-deck config, including Core defaults.
The accessible Auto Advance control starts disabled and follows the source
toggle effect order and localized feedback. Question and answer transitions
schedule their configured side; audio completion gates scheduling and
in-progress actions. Card/side changes, disabling, app lifecycle stop, session
end, timebox presentation, and route disposal cancel pending work. Supported
actions route through existing Reviewer operations for show-answer,
Again/Hard/Good, and collection-backed undoable card bury; reminder actions use
localized feedback. Settings and callback errors reach the existing retryable
Reviewer error surface. The collection adapter avoids a storage read for the
AutoAdvance constructor's placeholder ID and loads settings only for an actual
displayed card.

This closes the Reviewer Auto Advance integration gap; it does not add deck
option editing UI. The pinned AnkiDroid baseline is 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`. Exact hashes for `AutoAdvance.kt`,
`ReviewerViewModel.kt`, `ReviewerFragment.kt`, and `CardSoundConfig.kt` are
recorded in `apps/anki/ANKIDROID_SOURCE.sha256`; detailed behavior mapping is in
`ANKIDROID_UPSTREAM.md` and `apps/anki/ANKIDROID_UPSTREAM.md`. This is an
independent AGPL-3.0-or-later adaptation; no upstream implementation was copied.

### Unit 227 — Reviewer keyboard and gesture integration

The Flutter Reviewer route now resolves source `binding_<ViewerCommand>`
preferences and defaults, projects supported Flutter key events into the
existing ordered key dispatcher, and routes card-HTML pointer taps/swipes
through the existing gesture parser and `ReviewerBindingMap`. Bindings retain
source order, card-side guards, focused-input suppression for keys, duplicate
registration fallthrough, and first-success action execution. The existing
`ReviewerViewAction` route selects supported collection-backed actions for
show-answer, ratings, card bury, media replay, and Auto Advance.
`PLAY_MEDIA` replays the visible card media; `REPLAY_VOICE` stays unhandled
because this Reviewer host has no voice replay flow.

AnkiDroid's pinned `ReviewerFragment` uses the Reviewer `BindingMap` directly
for gesture registrations; key and gesture preference defaults are resolved
from the pinned `ViewerCommand` table. Flutter maps its logical key labels and
generated characters to the available key projection. Android
`KeyEvent.getUnicodeChar`, hardware key layout behavior, MotionEvent axes,
multi-finger events, and the WebView JavaScript bridge remain host-specific and
are not claimed as exact Flutter equivalents. Source and adjacent test hashes
and the platform boundary are recorded in `apps/anki/ANKIDROID_SOURCE.sha256`
and `apps/anki/ANKIDROID_UPSTREAM.md`.

### Unit 228 — learn-ahead due waiting

No implementation gap: this proposed delay would change the pinned Core and
AnkiDroid behavior. Core's `intraday_ahead_iter()` selects intraday-learning
entries that can be shown after the main queue empties; `CardQueues::iter()`
orders due-now learning, the main queue, then learn-ahead entries. AnkiDroid's
`Scheduler.currentQueueState()` returns the first queued card without waiting
for its due timestamp; `ReviewerViewModel.updateCurrentCard()` then presents
that card. The existing Flutter queue projection follows this ordering. A
due-time wait is therefore not part of this migration.

The audit used AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875` and Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Pinned source hashes are already
recorded in `apps/anki/ANKIDROID_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`; the inspected adjacent
`ReviewerViewModelTest.kt` contains no learn-ahead waiting case.

### Unit 229 — Reviewer video playback

Closed. The shared Reviewer now renders normal card `<video>` elements through
the registered `video_player_media_kit` adapter on Android, iOS, Web, Windows,
macOS, and Linux. Local collection media is resolved by the existing media
boundary; absolute remote sources retain their HTML URL. Root-relative and
protocol-relative sources resolve against the current HTTP(S) Web origin
(`Uri.base`); on native targets without such an origin they show the
nonblocking unavailable state. The renderer preserves supported video
attributes and CSS sizing/object-fit, including poster, controls, muted, loop,
and authored autoplay behavior; percentage dimensions resolve against bounded
layout constraints and use intrinsic sizing when the corresponding axis is
unbounded. The Flutter surface always renders inline on
all targets; the Web plugin sets `playsInline` unconditionally, and native
playback does not emulate iOS WebView fullscreen behavior. Linux builds need
`libmpv-dev` and `libepoxy-dev`; Linux runtime requires a compatible system
libmpv installation. AnkiDroid AV-group callbacks are adapted so an ended video
continues in source order and an early pause or
explicit audio-only Stop ends the group, keeping Auto Advance gated until
completion. Flutter also tracks raw
authored `<video>` elements in card order; AnkiDroid's pinned `AvTagList` only
tracks recognized sound references, and generated `[sound:video]` tags receive
the source completion hooks. Raw HTML videos autoplay only when their markup
requests it and the effective deck setting permits autoplay; explicit Replay
plays them regardless of that attribute. Ambiguous audio/video containers are
probed through MediaKit track metadata so audio-only MP4/WebM remain on the
audio path. `<source>` alternatives are attempted in order after initialization
failures; poster URLs share video origin resolution, and an unavailable poster
does not block playback. See `apps/anki/ANKIDROID_UPSTREAM.md` for the source
mapping, dependency and platform boundaries.

### Unit 231 — collection-backed FSRS parameter optimization

`CollectionSqliteStorage.optimizeFsrsParametersForDeck()` optimizes every
stored preset in Core's case-sensitive name order, with the preset assigned to
the selected normal deck last. Default preset history includes cards assigned
to the preset and excludes suspended cards; configured `param_search`
expressions use the existing Core-compatible search compiler. One exclusive
undoable transaction captures deck configs, card/revlog history, timing, and
cutoff before training. After the pass, changed parameters also refresh memory
state, decay, and desired retention for affected non-new cards, including
filtered cards through their original deck; unchanged parameters leave cards
untouched.
The operation preserves current parameters for empty training histories,
composes the existing FSRS 5.2.0 default/initialized/optimizer branches,
retains the current model when its recency-weighted loss is no worse and its
relearning stability guard permits it, and rolls back on interruption.

The contracts were audited against Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985` and FSRS 5.2.0. Source hashes are
recorded in `packages/anki_collection_sqlite/SOURCE.sha256`; the package
`NOTICE.md` documents the FSRS source mapping and license.

### Unit 230 — Flutter Auto Advance deck-option editing — closed

Flutter Deck Options now edits the question and answer actions, seconds to show
each side, and wait-for-audio alongside the existing daily limits. Saves target
the selected normal deck's existing config, retain unrelated and absent
default fields, and support undo/redo and retry after a committed flush failure.
The editor is localized, validates finite non-negative seconds, and scrolls
within narrow layouts. Filtered-deck options remain separate.

AnkiDroid 2.25.3's Auto Advance model and DeckConfig defaults/actions were
audited at pinned commit `d9bf072f814a0c37d30a694192593b31ff2df875`; source
hashes and behavior details are in `apps/anki/ANKIDROID_SOURCE.sha256` and
`apps/anki/ANKIDROID_UPSTREAM.md`.

### Unit 223 — Reviewer answer timer display

The collection-backed Reviewer now reads each displayed card's effective
home-deck timer configuration, including cards currently in filtered decks.
When enabled, it shows an accessible, localized elapsed timer in `m:ss` form.
The shared `CardReviewTimer` state is stopped on answer, configured fresh for
the next card, and paused/resumed with Flutter app lifecycle changes. Answer
time passed to the collection remains the monotonic elapsed-milliseconds value;
collection answer handling still applies `capAnswerTimeToSecs`.

AnkiDroid behavior was audited at commit
`d9bf072f814a0c37d30a694192593b31ff2df875`: `AnswerTimer.kt:11–27,30–88`,
`AnswerTimerState.kt:5–21`, `ReviewerViewModel.kt:231–236,689–693`,
`ReviewerFragment.kt:526–530`, and `libanki/.../Card.kt:266–309`. Exact source
hashes are recorded in `apps/anki/ANKIDROID_SOURCE.sha256`. The implementation
is an independent adaptation; no upstream code was copied.

At the time this Unit223 entry was written, the study Timebox dialog and
expiry tracker, media/audio, and gestures and keyboard controls were listed as
Reviewer follow-up gaps. The subsequent Reviewer work through Units224–230 and
PR #299 has since closed those items: Auto Advance and its deck options,
keyboard and gesture bindings, media/audio, and video playback are implemented.
Learn-ahead delay scheduling remains intentionally excluded because it would
conflict with the pinned queue and Reviewer behavior. These items are no longer
open gaps in the current inventory.

### Unit 222 — collection-backed Reviewer screen

Deck Picker Study now opens a shared Flutter Reviewer session using the exact
selected `Int64` deck ID. The controller reads the existing normal or
already-built filtered queue, renders question and answer HTML with the shared
`BrowserCardTemplateRenderer`, and uses the collection's transactional
`answerCard()` operation for Again, Hard, Good, and Easy. It advances only
after persistence succeeds, then rebuilds from stored collection state so
remaining cards and any rescheduled card follow the current queue projection.
Queue consumption presents due-now learning before the ordered main queue and
learn-ahead entries after the main queue is empty, matching pinned Core and
AnkiDroid behavior. Empty and finished sessions
have a localized return action to Deck Picker.

This closes the first end-to-end study path across Flutter targets. At that
stage, reviewer answer-time display, timebox dialogs, media/audio, gestures and
keyboard controls remained separate. The controller recorded elapsed question
time for Core's `millisecondsTaken` answer field in milliseconds; the
collection applies the deck-configured `capAnswerTimeToSecs` cap before
recording stats. Learn-ahead cards are presented when the main queue is
exhausted, as specified by the pinned queue projection. Card-queue timing,
review-state display details and future Reviewer controls remain follow-up
gaps.

The Reviewer lifecycle source is AnkiDroid 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`; the queue model is Core commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact hashes for
`ReviewerViewModel.kt`, `ReviewerFragment.kt`, `Scheduler.kt`, Core's `queue/`
files, and scheduler answering service are recorded in
`apps/anki/ANKIDROID_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`. No upstream implementation
code is copied.

### Unit 218 — collection-backed active review queue assembly

`CollectionSqliteStorage.buildReviewQueue()` resolves a selected normal root
deck (defaulting to the stored current deck), its normal child decks, timing,
deck configs, and applicable daily limits. It gathers intraday learning,
interday learning, reviews, and new cards in Core order, carries sibling-bury
state through admission, sorts new cards, composes the configured interday and
new/review mixes, and returns the main and intraday queues with new, review,
and learn-ahead counts. When enabled, it also returns the collection load-
balancer context captured for the same timing day. This is a read-only queue
build; rollover unburying, answering/persistence, Reviewer UI, and remaining
scheduler integration gaps stay open. Filtered-deck gathering is closed by
Unit 221 below. Core source hashes and AGPL attribution are recorded in
`packages/anki_collection_sqlite/NOTICE.md` and `SOURCE.sha256`.

### Unit 221 — filtered-deck review queue assembly

`CollectionSqliteStorage.buildReviewQueue()` now accepts the selected existing
filtered deck and reads only cards already assigned to it. Rescheduling decks
retain their stored New, Learn, DayLearn, and Review queues; the due-position
values written when Core builds the deck control day-queue ordering, while
intraday learning remains in the learning queue. Non-rescheduling filtered
decks are read from their stored Review queue, matching Core's move operation
which changes every selected card to Review. Queue counts are computed from
those gathered candidates. Filtered decks have no normal deck config, so Core
uses its default queue sorting/mixing and permissive 9,999-card limits. Sibling
burial still uses the original/home deck's config; when
`applyAllParentLimits` is enabled, the filtered deck also inherits normal
ancestor limits. Candidate deck scope is the selected filtered deck only;
normal-deck assembly is unchanged.

This is a read-only projection over cards in an already built deck. Filtered
search/rebuild, card moves, rollover unburying, answers, persistence, and
Reviewer UI remain separate. The exact Core pin is
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`; the queue assembly test module has
no filtered-specific queue case, so focused Dart collection tests cover empty
and missing decks, position ordering/cutoffs, both reschedule modes, queue
counts, excluded cards, and home-deck sibling burial.

Relevant source paths and SHA-256 digests (also recorded in
`packages/anki_collection_sqlite/SOURCE.sha256`):

- `rslib/src/scheduler/filtered/card.rs` —
  `6aca7e9b55088f43d981eaafa8a02c5de538cf3c7e1c13640e3565de6ee4fd13`
- `rslib/src/scheduler/filtered/mod.rs` —
  `59345ef120b5ef81f96f82796e2814ca90e5609d340c42846ad0eda362a59f79`
- `rslib/src/scheduler/queue/builder/mod.rs` (including queue tests) —
  `c4421df5bd8065ea679b0de41fb400450821e9f8a98c7d8da40e0b95e5fb9103`
- `rslib/src/scheduler/queue/builder/gathering.rs` —
  `f98edfafb21148077cb7ec89ccb7e5060cce2d474b329ee54ba1c9fa7d8d102a`
- `rslib/src/storage/card/due_cards.sql` —
  `fa2ebd2b3a1290fd00b173e67bbb2ce1146c4a1ecc16e74c84d80dcba31dd6a3`
- `rslib/src/storage/card/intraday_due.sql` —
  `69d06e4cc1de7fc4618bf1d90948ef8812dbf851fc9cee2ef9e52272cbad8e4a`
- `rslib/src/storage/card/new_cards.sql` —
  `0f5ca4827be84cd68f986c1abb34a61040a43f83f81ecc8829e23b2ae8bab35d`
- `rslib/src/storage/card/mod.rs` —
  `423e00d89092a4f1ab8e03923bfa8db455748043276c7bd647e2704bfcf7da95`
- `rslib/src/decks/limits.rs` —
  `d8de3c382f4f4e130699dd18bbc46b6a93664fc97ef8d45448479b4fb165af27`

The AnkiDroid comparison baseline is 2.25.3 commit
`d9bf072f814a0c37d30a694192593b31ff2df875`; its `libanki/.../Collection.kt`
source hash is recorded in `apps/anki/ANKIDROID_SOURCE.sha256`. No upstream
implementation code is copied.

### Unit 216 — source-ordered FSRS optimizer-run setup

`prepareFsrsOptimizerRunSetup()` accepts only Unit215's optimizer preparation
result and prepares the FSRS 5.2.0 `train()` arguments: Float32 model
parameters and standard deviations, stable 512-item batches, independent
training and validation loader shuffle streams seeded with 2023, the cosine
scheduler from the exact iteration-count helper, initial progress, and the
initialized model as the initial infinite-loss best snapshot. Empty retained
optimizer input remains valid. Defaults and initialized early returns are not
conflated with optimizer setup. Invoking Unit214's loop, progress
completion/errors, optimized-parameter post-processing, collection
integration, and UI remain subsequent work.

The source is FSRS 5.2.0 (`training.rs` SHA-256
`9d69b14b82145f1c562d355dcfdcda56ec9da7b6e9da69db1c5ab4c12645214f`; crate
SHA-256 `cab5f80c16d1d07e492a6828478ecb9f379f142ba6f19fa3b7955edd180ddc2e`).

### Unit 217 — source-ordered FSRS parameter computation

`computeFsrsParameters()` composes Units 215, 216, and 214 with the existing
optimized-parameter post-processing helper to implement the public pure-Dart
FSRS 5.2.0 `compute_parameters()` flow. It preserves the default return below
eight prepared training items, the initialized return when counts match or
prepared training size is below 64, and constructs optimizer setup only for the
remaining branch. Optimization passes the setup values to Unit214 exactly
once and post-processes the best validation model using Unit215's initialization
rating counts. Immutable discriminated results expose the branch, final
parameters, and finished progress; the optimized result also exposes the loop
snapshot. Early returns finish the supplied initial progress and preserve its
splits. Completion callbacks receive one finished snapshot on source completion
paths, including initialization/optimizer errors and interruption; malformed
input errors raised before progress completion propagate without invoking the
callback. Interruption throws `FsrsTrainingInterrupted` for
`FSRSError::Interrupted`. NaN behavior is left to the existing post-processing
helper. Unit231 closed collection IO, persistence, undoable transaction
integration, and interruption rollback for all-preset optimization. Unit232
closes the shared Flutter Deck Options entry point, including cooperative
progress and cancellation on all Flutter targets. Single-preset
editing/optimization and any remaining parity with Core's optimizer progress
presentation remain separate migration areas.

The source is FSRS 5.2.0 (`training.rs` SHA-256
`9d69b14b82145f1c562d355dcfdcda56ec9da7b6e9da69db1c5ab4c12645214f`; crate
SHA-256 `cab5f80c16d1d07e492a6828478ecb9f379f142ba6f19fa3b7955edd180ddc2e`).

### Unit 232 — shared Deck Options entry point for all-preset FSRS optimization

The shared Deck Options route exposes the existing collection all-preset
operation only when FSRS is enabled and a normal deck configuration exists.
It preserves the exact 64-bit deck ID, rejects filtered decks, disables the
action while Deck Options has unsaved edits, and reports live progress,
cancellation, errors, completion, and collection undo. The collection
optimizer now uses a cooperative async form of the same source-ordered batch
computation so progress can render and Cancel can be processed on Flutter's
single-isolate platforms without moving collection state to a worker isolate.
When validation observes cancellation, the async runner stops before starting
another training epoch so progress does not advance after the user cancels.
Single-preset parameter computation is wired into the shared Deck-Options form
in Unit234 below; manual editing of a single preset's weights closes in Unit236
below.

Core audit at pinned commit `e64c6b1aee3e8d668fb8bbe084beada8e070d985`:
`ts/routes/deck-options/FsrsOptions.svelte` SHA-256
`44ee783dff0870f9e9c94c37c7797d75f0e2204cf46d20656e6a1f25f8f1df87`,
`rslib/src/deckconfig/update.rs` SHA-256
`47335026c471e4ebbb66cbde5f6eb86349d93e3565531b6acbc2a2695b35434c`, and
`ftl/core/deck-config.ftl` SHA-256
`bf8aa787bc5f7f74f4e54c6353be4c5e41a866e3c0ee33e3006d049bc6a195cb`.
Core's current-preset `computeParams()` calculates parameters into the unsaved
config form; its separate `computeAllParams()` commits editing and requests
`UpdateDeckConfigsMode::ComputeAllParams`. This UI keeps those flows distinct
and does not copy upstream implementation code.

### Unit 233 — read-only current-preset FSRS computation

`CollectionSqliteStorage.computeCurrentPresetFsrsParametersForDeck()` validates one exact
normal deck ID and calculates only the FSRS parameters for that deck's assigned
preset. It uses the configured `paramSearch`, or Core's default
`preset:"<preset name>" -is:suspended` search, applies the preset's
ignore-revlogs-before cutoff, and retains the current parameters when Core's
evaluation and relearning-step guard prefer them. The relearning-step count
includes steps accumulated before one day. The immutable result reports the
parameters, FSRS item count, optional health-check outcome, and finished
progress. The operation does not write deck configs, card memory state, or
collection undo history; the all-preset optimizer remains a separate
transactional operation.

Core behavior was audited at commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact source hashes for
`FsrsOptions.svelte`, `params.rs`, scheduler service, `scheduler.proto`, and
`deckconfig/update.rs` are recorded in `packages/anki_collection_sqlite/SOURCE.sha256`
and validated by the package provenance checker. Unit234 closes the
current-preset Deck-Options action and unsaved-form/save path: it calls the
read-only per-preset API, shows the returned vector in the draft only when
Core's four-decimal comparison detects a change, and persists it with the
selected preset through the ordinary Deck-Options Save operation. No-history
and already-optimal results retain the current vector; cancellation and
retryable failure remain distinct; cancellation requested during Core's
uncancellable health check discards its eventual result. The all-preset optimizer remains a separate
transactional action with collection undo. Unit235 closes the shared Flutter
UI gap for Core's global FSRS health-check setting. Deck Options reads and
writes `fsrsHealthCheck` through the collection-config boundary, displays the
same value across decks and presets, defaults an absent key to true, and gives
visible error and retry feedback when persistence fails. Current-preset
compute consumes the setting; Core's all-preset optimization explicitly keeps
health checking disabled. This follows `rslib/src/config/bool.rs` (the absent
value defaults true), `rslib/src/deckconfig/update.rs` (global read/write), and
the health-check tooltip in `ftl/core/deck-config.ftl`. Unit235 closes only
this setting gap. Unit236 closes manual editing of the selected preset's FSRS
weight vector. Current-preset computation, all-preset optimization and the
collection-wide health setting remain separate operations. FSRS simulator
support and exact Core progress-presentation parity remain open. This
implementation is an independent adaptation; no upstream implementation code
was copied.

### Unit 236 — manual FSRS weight editing in shared Deck Options

The shared Flutter Deck Options form now provides a deliberate manual editor
for the selected normal deck's assigned preset when FSRS current-preset
computation is available. Three quick keyboard or pointer activations unlock
the accessible multiline field and show a localized warning; the form exposes
a relock action and starts locked whenever it is opened. Valid edits remain
draft-only, mark the form dirty, block current-preset computation and the
separate all-preset optimizer, and persist only through Save. Discard drops
the draft. The collection-wide health-check preference remains independent.

The collection save boundary retains Float32 conversion and finite-value
validation while accepting Core's legacy parameter counts of 0, 17, 19, and
21. Save updates only the selected deck's assigned preset, including an empty
vector, and leaves unrelated presets untouched. Invalid lengths, NaN,
infinity, and values that overflow Float32 are rejected with localized form
validation.

Core source was audited at commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`; source hashes are:

- `ts/routes/deck-options/FsrsOptions.svelte` —
  `44ee783dff0870f9e9c94c37c7797d75f0e2204cf46d20656e6a1f25f8f1df87`
- `ts/routes/deck-options/ParamsInputRow.svelte` —
  `24e6b691d16ed16963fab51d428c51cec283ec692b5bfa37723f210f9a259617`
- `ts/routes/deck-options/ParamsInput.svelte` —
  `cdfdaee42d8f686b1016cc1ec908c24d594e474914bd329e07c46cfe0cab7a46`
- `rslib/src/deckconfig/update.rs` —
  `47335026c471e4ebbb66cbde5f6eb86349d93e3565531b6acbc2a2695b35434c`
- `proto/anki/deck_config.proto` —
  `ee07a4f2fd6f18e0924ea11c666e32b9427063d8313ac958ad920f9cb762e44e`

Core's manual editor accepts exactly 0, 17, 19, and 21 values. Flutter's
implementation is an independent adaptation and preserves AGPL attribution;
it does not copy upstream UI code.

### Unit 237 — shared-preset FSRS desired retention in Deck Options

Shared Flutter Deck Options now displays the selected normal deck preset's
desired retention as a percentage while collection FSRS is enabled. The field
accepts Core's 70% through 99% range, remains an unsaved form draft, and saves
through the ordinary Deck Options Save operation. Invalid or non-finite input
is rejected without a write. A dirty retention draft blocks current-preset
parameter computation and all-preset optimization, and participates in the
existing Save/Discard flow. Persistence updates only the selected deck's
assigned shared config and stores Core's Float32 value; collection-wide health
checking, manual FSRS parameters, and deck-only limits remain independent.

This closes only Core's shared-preset desired-retention field. The deck-only
desired-retention override, FSRS parameter search, rescheduling toggle,
simulator, and optimizer progress UI remain open gaps. The implementation is
an independent adaptation; no upstream implementation code was copied.

### Unit 238 — deck-only FSRS desired-retention override

Shared Flutter Deck Options now provides Core's separate preset and this-deck
desired-retention tabs. The deck tab edits the selected normal deck's optional
`desired_retention` limit; an empty value clears the override and makes the
effective value fall back to the shared preset. The ordinary Save/Discard flow
validates the same 70% through 99% range, stores Float32 values, and includes
the deck and any preset changes in one undoable operation. Updating the deck
does not mutate its shared preset or another deck using that preset. Existing
collection scheduling paths already resolve effective retention from the deck
override before the preset value.

This adapts `NormalDeck.desired_retention` in Core's `proto/anki/decks.proto`,
the deck limit conversion and update path in `rslib/src/decks/limits.rs` and
`rslib/src/deckconfig/update.rs`, and the two retention scopes in
`ts/routes/deck-options/FsrsOptions.svelte`, all pinned to
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Their SHA-256 digests are recorded
in the collection package source manifest and checked by its provenance tool.
This is an independent adaptation; no upstream UI or implementation code was
copied. FSRS parameter search, rescheduling toggle, simulator, and optimizer
progress UI remain open.

### Unit 239 — shared-preset FSRS parameter search

Shared Flutter Deck Options now exposes the selected preset's `paramSearch` as
an unsaved draft. An empty saved value remains empty, so current-preset
parameter computation continues to use Core's default
`preset:"<preset name>" -is:suspended` query. The field uses the assigned
preset name for its placeholder, participates in the existing Save/Discard
flow, and blocks current-preset compute and all-preset optimize while dirty.
Save updates only the selected deck's shared config in the normal undoable Deck
Options operation.

This behavior was audited against `FsrsOptions.svelte` and
`ParamsSearchRow.svelte` in Anki Core at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Both source hashes are recorded in
`packages/anki_collection_sqlite/SOURCE.sha256` and checked by its provenance
tool. The implementation is independent and copies no upstream UI or
implementation code. The rescheduling toggle, simulator, and optimizer
progress UI remain open gaps.

### Unit 240 — pure Core FSRS rescheduler

`anki_backend_models.FsrsRescheduler` accepts explicit scheduler timing,
per-config due-day buckets, due-today backlog, reviewed-today counts, and
parsed seven-day easy-day settings. It mirrors Core's incremental count update
when a card moves between due days, then projects the constrained fuzz window
against elapsed days, computes source-compatible future/today review counts
and local weekdays, and composes the existing easy-day, interval-weight, and
seeded-selection helpers. Constructor inputs are copied and count snapshots are
immutable. Core source hashes and AGPL attribution are recorded in the model
package manifests.

This unit does not query collection storage, read cards or revlogs, recalculate
FSRS memory state, persist due changes or rescheduling logs, orchestrate
progress/cancellation/undo, or expose the Deck Options toggle. Those remain
separate integration work.

### Unit 253 — Core-shaped FSRS optimization progress

The shared FSRS progress snapshot now carries the eligible review-revlog count
separately from training items and optimizer iterations. The selected-preset
computation and transactional all-preset optimizer attach that count to
progress callbacks and completed results. All-preset progress also carries the
one-based current preset and preset total in Core's selected-last iteration
order. Deck Options presents localized progress percentage and review count,
the checking-for-improvement completion phase, and preset position for
all-preset optimization through an accessible live region.

The progress contract follows `ComputeParamsProgress` in Core's
`proto/anki/collection.proto`, while the wording follows
`ts/routes/deck-options/FsrsOptions.svelte`; their pinned source hashes are
recorded in `packages/anki_collection_sqlite/SOURCE.sha256`. Split/epoch
iteration counts, cancellation, selected-preset draft behavior, and
all-preset transaction semantics remain unchanged.

### Unit 244 — FSRS simulator card projection

The shared backend-model package now projects a stored Card and explicitly
supplied effective FSRS memory/timing into an immutable FSRS 5.2.0 simulator
card. It preserves Core's included-card predicate, queue conversion, signed
64-bit IDs, Float32 values, original/current due selection, and overdue last
date calculation. A separate pure helper creates Core-compatible synthetic
new-card inputs from caller-supplied cards, extra deck size, new limit, and
introduced-today count, including the negative IDs and integer due division.

This closes only the simulator input-card projection. Collection search and
updates, missing-memory-state calculation and SM-2 fallback, simulator
configuration and execution, review/workload simulation, progress, and UI
remain open. The implementation is independently adapted from the pinned Core
and FSRS sources; source hashes and license notices are recorded in
`packages/anki_backend_models/SOURCE.sha256` and `packages/anki_backend_models/NOTICE.md`.

### Unit 258 — shared Deck Options Easy Days

The shared Deck Options editor now projects the selected preset's seven Easy
Days percentages into an editable form draft and uses seven normal days when a
persisted vector is malformed. Monday through Sunday each have a localized,
accessible 0.0–1.0 slider with Core's 0.5 increments and Minimum, Reduced, and
Normal labels. The editor warns when no weekday is Normal and warns that a
changed draft may affect existing schedules unless collection FSRS and the
one-shot reschedule switch are both enabled.

Ordinary Save writes the draft into only the selected deck's shared preset
configuration. A change by itself does not recompute memory or change due
dates; with FSRS and rescheduling enabled, the existing single undoable Deck
Options operation applies the changed preset and recomputes/reschedules every
normal deck assigned to it. FSRS-disabled collections do not write reschedule
logs. Save-and-Optimize includes Easy Days in its existing optimizer
transaction. Config, memory state, due dates, revlogs, undo, redo, and rollback
remain part of the same collection operation. English labels and warnings are
new app copy; upstream resource strings and implementation code were not
copied.

Anki Core behavior was audited at `e64c6b1aee3e8d668fb8bbe084beada8e070d985`.
Exact source hashes for the Easy Days form, weekday controls, shared Deck
Options page, config projection, config field, and source meanings are recorded
in `apps/anki/ANKI_CORE_SOURCE.sha256`; the update and reschedule source hash is
recorded in `packages/anki_collection_sqlite/SOURCE.sha256`. AGPL attribution is
recorded in the respective source manifests.

### Unit 259 — learning steps and new-card insertion order

The shared Deck Options form now edits the selected preset's learning-step list
and new-card insertion order. Learning steps use Core-compatible text conversion
for seconds, minutes, hours, and days; invalid and zero tokens are discarded,
unknown suffixes are interpreted as minutes, and large values are capped at the
revlog seconds limit. A revert action uses the current Core defaults. The form
shows the Core graduation-interval warning boundary and FSRS one-day warning.
The insertion selector supports the Core due and random values and leaves
unmodified unknown stored enum values intact. Ordinary Save and Save-and-Optimize
pass changes through the selected preset's undoable config operation, preserving
other config fields; Discard and dirty navigation follow the existing form
behavior. Tests cover conversion edges, draft callbacks, selected-preset storage,
undo/redo, and rollback. Source hashes and AGPL attribution are in
`apps/anki/ANKI_CORE_SOURCE.sha256` and `apps/anki/NOTICE.md`.

### Unit 260 — SM-2 graduating intervals

The shared Deck Options form edits the selected preset's Good and Easy
graduating intervals when FSRS is disabled. Both values use Core defaults when
absent, expose default-revert actions, and enforce the inclusive 0–9999 range.
The draft Good value drives Core's strict learning-step warning boundary and
the Good-above-Easy warning updates with both drafts. Save and Save-and-Optimize
include changed intervals in their selected-preset undoable config operation;
FSRS mode retains stored intervals. Other Core New Cards settings and
follow-up panes remain open.

### Unit 261 — selected-preset sibling bury settings

The shared Deck Options form exposes the selected preset's `buryNew`,
`buryReviews`, and `buryInterdayLearning` switches with English labels and
accessible explanations. Each draft initializes from the selected preset and
uses Core's `false` default when absent; the shared revert action restores
those defaults. The controls remain available in FSRS mode. Ordinary Save and
Save-and-Optimize forward edited values into the existing selected-preset
undoable config transaction, which preserves unrelated preset fields and
identity. Tests cover FSRS visibility, save callbacks, revert, dirty discard,
selected-preset persistence, field preservation, and undo/redo. Scheduler
queue-admission behavior was already present and was not changed.

Core behavior was audited at pinned commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact hashes for
`BuryOptions.svelte`, `DeckOptionsPage.svelte`, `deck_config.proto`, and
`rslib/src/deckconfig/mod.rs` are recorded in `apps/anki/ANKI_CORE_SOURCE.sha256`
and `packages/anki_collection_sqlite/SOURCE.sha256`. Anki Core is
AGPL-3.0-or-later; attribution is recorded in `apps/anki/NOTICE.md` and
`packages/anki_collection_sqlite/NOTICE.md`. The Flutter UI copy and storage
adapter are independently authored.

### Unit 262 — shared-preset lapse settings

The shared Deck Options editor now edits relearning steps, the SM-2 minimum
lapse interval, leech threshold, and leech action on the selected preset.
Relearning steps use the existing Core-compatible step conversion and revert
behavior; their FSRS one-day warning uses the inclusive boundary. The minimum
interval is hidden under FSRS and remains untouched by unrelated saves. In
SM-2 mode it uses the Core minimum of one and warns when the final relearning
step exceeds it. Leech threshold uses the Core minimum of one and default of
eight; leech actions provide Tag Only and Suspend Card.

Changed lapse fields flow through ordinary Save and Save-and-Optimize into the
existing atomic undoable selected-preset operation. Unrelated config settings
and other presets are preserved. Dirty detection and discard guards include
these drafts. Focused tests cover defaults/revert, warnings, validation, hidden
FSRS preservation, selected-preset load/save, undo/redo, optimize, and rollback.

Core behavior was audited at pinned commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact hashes for
`LapseOptions.svelte`, `choices.ts`, `DeckOptionsPage.svelte`,
`proto/anki/deck_config.proto`, and `rslib/src/deckconfig/mod.rs` are recorded
in `apps/anki/ANKI_CORE_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`. Anki Core is
AGPL-3.0-or-later; attribution is in `apps/anki/NOTICE.md` and
`packages/anki_collection_sqlite/NOTICE.md`. Flutter UI copy and storage
adaptations are independently authored.

### Unit 263 — shared Deck Options display order

The shared Deck Options editor now exposes Core's new-card gather priority,
new-card sort order, new/review mix, interday learning mix, and review sort
order. New sort choices disable the equivalent or inapplicable combinations
for random gather modes; changing gather priority projects an invalid or newly
disabled sort draft to Core's template default. Review sort choices follow the
active FSRS setting, while a stored choice that is unavailable in the current
mode remains untouched until the user edits it.

Ordinary Save and Save-and-Optimize send only changed display-order values
through the existing selected-preset undoable transaction. The transaction
validates enum values, clears unknown enum bytes only for fields the user edits,
and preserves unrelated settings. Default reverts and dirty navigation use the
shared editor draft. Focused tests cover dynamic choices, unknown stored enum
preservation, selected-preset undo/redo, and Save-and-Optimize persistence.

Core behavior was audited at pinned commit
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`. Exact hashes for
`DisplayOrder.svelte`, `choices.ts`, `DeckOptionsPage.svelte`,
`proto/anki/deck_config.proto`, and `rslib/src/deckconfig/mod.rs` are recorded
in `apps/anki/ANKI_CORE_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`. Anki Core is
AGPL-3.0-or-later. Flutter UI copy and storage adaptations are independently
authored and attributed in `apps/anki/NOTICE.md` and
`packages/anki_collection_sqlite/NOTICE.md`.

### Unit 264 — shared Deck Options audio settings

The shared Deck Options editor now exposes `disableAutoplay` and
`skipQuestionWhenReplayingAnswer` with Core's labels, help text, and false
defaults. The switches restore their Core defaults and participate in dirty
state, discard, ordinary Save, and Save-and-Optimize. Changed values flow only
to the selected preset through the existing undoable transaction; unrelated
fields and unknown protobuf data remain intact. Reviewer playback routing and
audio behavior are unchanged.

Focused tests cover UI defaults/revert/changed-only save callbacks, selected
preset persistence with undo/redo, and Save-and-Optimize. The pinned Core
`AudioOptions.svelte`, `DeckOptionsPage.svelte`, `deck_config.proto`,
`rslib/src/deckconfig/mod.rs`, and English Fluent source hashes are recorded in
`apps/anki/ANKI_CORE_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`. Anki Core is
AGPL-3.0-or-later; attribution is in `apps/anki/NOTICE.md` and
`packages/anki_collection_sqlite/NOTICE.md`.

### Unit 265 — shared Deck Options timer settings

The shared Flutter Deck Options form exposes Core's maximum answer time,
visible on-screen timer, and stop-on-answer settings. It uses the Core default
of 60 seconds and false timer switches, enforces the 1–7200 second range, and
shows Core's recommendation when the cap exceeds 600 seconds. The settings
participate in dirty/discard and default-revert behavior and flow through both
ordinary Save and Save-and-Optimize into the selected preset's existing
undoable transaction. Auto Advance and Reviewer timer lifecycle behavior are
unchanged.

Focused tests cover timer UI bounds/warning/default revert/save, selected-preset
storage undo/redo, Save-and-Optimize, and optimizer rollback. The pinned Core
`TimerOptions.svelte`, `DeckOptionsPage.svelte`, `deck_config.proto`,
`rslib/src/deckconfig/mod.rs`, and timer Fluent strings are hash-recorded in
`apps/anki/ANKI_CORE_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`. Anki Core is
AGPL-3.0-or-later; attribution is in `apps/anki/NOTICE.md` and
`packages/anki_collection_sqlite/NOTICE.md`.

### Unit 266 — shared Deck Options maximum interval and SM-2 advanced options

The shared Deck Options editor now exposes `maximumReviewInterval` in both
scheduler modes, with Core's 36,500-day default, 1–36,500 range, and
short-interval warning below 180 days (danger styling below 50 days). With
FSRS disabled it also exposes Core's SM-2 starting ease, easy bonus, interval
modifier, hard interval, and new interval fields with their pinned defaults
and bounds. FSRS mode hides these five modifiers, and unrelated saves preserve
their stored values. All edits use the selected-preset draft, default reverts,
validation, dirty/discard state, ordinary Save, Save-and-Optimize, and the
existing undoable transaction; unrelated protobuf data and sibling presets are
preserved. Scheduler calculations, the separate date-based history-exclusion
control, and custom-scheduling controls remain unchanged.

Targeted regression tests cover visibility in both scheduler modes, FSRS-mode
ordinary-save and Save-and-Optimize preservation, and maximum interval updates.
Pinned Core source hashes and AGPL-3.0-or-later attribution are recorded in
`apps/anki/ANKI_CORE_SOURCE.sha256`, `packages/anki_collection_sqlite/SOURCE.sha256`,
`apps/anki/NOTICE.md`, and `packages/anki_collection_sqlite/NOTICE.md`. Core is
pinned at `e64c6b1aee3e8d668fb8bbe084beada8e070d985`; the Dart behavior and
English UI copy are independently authored.

### Unit 267 — FSRS historical retention

The shared Deck Options editor now exposes the `historicalRetention` preset
setting only when FSRS is enabled. It uses Core's “Historical retention” label,
help text, 50–100% UI range, percentage presentation, and default/revert value
of 90%. The value participates in the selected preset's draft, validation,
ordinary Save, Save-and-Optimize, dirty/discard behavior, undo/redo, and
optimizer rollback without changing scheduler calculations or other preset
fields. Core's persisted-config validation remains distinct: values outside
0.7–0.97, including NaN, are normalized to the 0.9 default when configs are
loaded.

The separate “ignore cards reviewed before” date control and warning/count
behavior, custom scheduling, and CardStateCustomizer remain later migration
gaps. Exact hashes for `AdvancedOptions.svelte`, `DeckOptionsPage.svelte`,
`SpinBoxFloatRow.svelte`, `proto/anki/deck_config.proto`,
`rslib/src/deckconfig/mod.rs`, and `ftl/core/deck-config.ftl` are recorded in
`apps/anki/ANKI_CORE_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`. The label and tooltip text are
copied from Anki Core's pinned AGPL-3.0-or-later Fluent resource; attribution
is in `apps/anki/NOTICE.md` and `packages/anki_collection_sqlite/NOTICE.md`.

### Unit 268 — FSRS ignore-revlogs-before date and count

The shared Deck Options editor exposes the stored `ignoreRevlogsBeforeDate` only
when FSRS is enabled. The date control defaults to Core's `1970-01-01` HTML
control value while preserving an empty stored date, and uses Core's label and
help text. After a changed cutoff it waits 1000 ms, avoids repeating a date
request, searches the selected preset (or its current custom parameter search)
without suspended cards, and counts only non-New cards. The warning reports
Core's included/total counts and uses danger, warning, and info colors at the
Core boundaries. The selected preset's ordinary Save, Save-and-Optimize,
discard, undo/redo, and optimization rollback paths preserve other config
fields and sibling presets.

The collection adapter computes the count from matching cards and learning
revlogs after the UTC midnight cutoff. Focused coverage includes FSRS-only
visibility, default date display and clear/save, and count/debounce behavior.
Core source hashes for `AdvancedOptions.svelte`, `DateInput.svelte`,
`DeckOptionsPage.svelte`, `deck_config.proto`, the deck-config service and
storage implementation, the count SQL, and the Fluent strings are recorded in
`apps/anki/ANKI_CORE_SOURCE.sha256` and
`packages/anki_collection_sqlite/SOURCE.sha256`. The label, tooltip, and count
sentence follow pinned Anki Core Fluent strings at
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`; AGPL-3.0-or-later attribution is in
`apps/anki/NOTICE.md` and `packages/anki_collection_sqlite/NOTICE.md`.

### Unit 269 — collection-wide Custom scheduling editor

The shared Deck Options editor now exposes Core's collapsed Custom scheduling
disclosure in every scheduler mode, with the exact Core label and collection
wide risk tooltip, a revert-to-empty action, and a multiline monospace editor.
The raw string lives only in collection config and participates in dirty and
discard handling, ordinary Save, Save-and-Optimize, undo/redo, and optimizer
rollback. Empty and multiline scripts persist unchanged; unchanged values avoid
writes, and preset configs and sibling presets remain separate. The app stores
and edits the script only; Dart scheduler execution remains out of scope.

Focused coverage includes exact raw-string storage with undo/redo, editor
editing and revert behavior, atomic Save-and-Optimize persistence, and
interrupted optimizer rollback. Core source hashes and AGPL-3.0-or-later
attribution are recorded in `apps/anki/ANKI_CORE_SOURCE.sha256`,
`packages/anki_collection_sqlite/SOURCE.sha256`, `apps/anki/NOTICE.md`, and
`packages/anki_collection_sqlite/NOTICE.md`. The Unit269 custom scheduling gap
is closed; remaining scheduler gaps are tracked by their individual entries
above and below.

### Unit 270 — global FSRS activation in shared Deck Options

The shared Deck Options editor now exposes Core's collection-wide FSRS switch
as a draft. Turning it on updates the visible scheduler-specific controls
without persisting until Save; Discard leaves the stored setting unchanged.
Save stores the compatible collection config key `fsrs` in the same undoable
operation as other Deck Options changes, and collection undo/redo restores the
switch. The switch is also included when Save-and-Optimize runs, so newly
enabled FSRS is active for the optimizer transaction. FSRS parameter
computation and optimizer capabilities remain available to a normal deck when
FSRS is currently disabled, allowing the user to enable the draft and use the
controls before committing it.

Core behavior is mapped to `FsrsOptionsOuter.svelte`, which binds the global
`state.fsrs` store and shows the FSRS controls when enabled, plus
`DeckOptionsState.dataForSaving()` in `lib.ts`, which submits the value with the
Deck Options save request. These sources are pinned to
`e64c6b1aee3e8d668fb8bbe084beada8e070d985`; hashes are recorded in
`apps/anki/ANKI_CORE_SOURCE.sha256`. Flutter does not implement Core's scheduler
algorithms or generated protocol.
