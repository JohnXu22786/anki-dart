// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

const _now = 1700100000000;
final _params = <double>[
  0.212,
  1.2931,
  2.3065,
  8.2956,
  6.4133,
  0.8334,
  3.0194,
  0.001,
  1.8722,
  0.1666,
  0.796,
  1.4835,
  0.0614,
  0.2629,
  1.6483,
  0.6014,
  1.8729,
  0.5425,
  0.0912,
  0.0658,
  0.1542,
];

void main() {
  late CollectionSqliteStorage storage;

  setUp(() async => storage = await _open());
  tearDown(() async => storage.close());

  test(
    'recomputes selected decks from complete and truncated history',
    () async {
      final config = _addConfig(storage, 'Selected', _params);
      final otherConfig = _addConfig(storage, 'Other', _params);
      final deck = _addDeck(
        storage,
        'Selected deck',
        config.id,
        retention: 0.93,
      );
      final otherDeck = _addDeck(storage, 'Other deck', otherConfig.id);
      final filteredDeck = storage.decks.addDeck(
        Deck(
          name: 'Temporary filtered deck',
          kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
        ),
      );
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );

      final complete = _card(
        1,
        deck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 1, difficulty: 1),
        desiredRetention: 0.7,
        decay: 0.5,
      );
      final truncated = _card(
        2,
        deck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 3, difficulty: 4),
      );
      final itemless = _card(
        3,
        deck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 5, difficulty: 6),
      );
      final newCard = _card(
        4,
        deck.id,
        CardQueue.newCard,
        ctype: CardType.newCard,
        memoryState: FsrsMemoryState(stability: 7, difficulty: 8),
      );
      final unrelated = _card(
        5,
        otherDeck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 9, difficulty: 2),
      );
      final noHistory = _card(
        6,
        deck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 4, difficulty: 6),
      );
      final filtered = _card(
        7,
        filteredDeck.id,
        CardQueue.review,
        originalDeckId: deck.id,
        memoryState: FsrsMemoryState(stability: 6, difficulty: 7),
      );
      for (final card in [
        complete,
        truncated,
        itemless,
        newCard,
        unrelated,
        noHistory,
        filtered,
      ]) {
        await storage.addOrUpdateCard(card);
      }

      storage.revlog.addRevlogEntry(
        _revlog(1, timing.nextDayAt - 3 * 86400, RevlogReviewKind.learning),
      );
      storage.revlog.addRevlogEntry(
        _revlog(1, timing.nextDayAt - 2 * 86400, RevlogReviewKind.review),
      );
      storage.revlog.addRevlogEntry(
        _revlog(1, timing.nextDayAt - 86400, RevlogReviewKind.review),
      );
      // This history has no learning start, so Core infers its truncated
      // starting state from the first review's ease and interval.
      storage.revlog.addRevlogEntry(
        _revlog(2, timing.nextDayAt - 2 * 86400, RevlogReviewKind.review),
      );
      storage.revlog.addRevlogEntry(
        _revlog(2, timing.nextDayAt - 86400, RevlogReviewKind.review),
      );
      // All history is before the configured cutoff, leaving no usable item.
      storage.revlog.addRevlogEntry(
        _revlog(
          3,
          DateTime.utc(2023, 10, 30).millisecondsSinceEpoch ~/ 1000,
          RevlogReviewKind.learning,
        ),
      );
      storage.revlog.addRevlogEntry(
        _revlog(
          3,
          DateTime.utc(2023, 10, 31).millisecondsSinceEpoch ~/ 1000,
          RevlogReviewKind.review,
        ),
      );
      // New cards' revlogs are excluded from training input even if present.
      storage.revlog.addRevlogEntry(
        _revlog(4, timing.nextDayAt - 86400, RevlogReviewKind.learning),
      );
      storage.revlog.addRevlogEntry(
        _revlog(4, timing.nextDayAt - 43200, RevlogReviewKind.review),
      );

      await storage.updateFsrsMemoryStateForDecks({
        deck.id,
      }, now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true));

      for (final id in [1, 2]) {
        final actual = (await storage.getCard(Int64(id)))!;
        final expected = computeFsrsMemoryState(
          revlogs: storage.revlog.getRevlogEntriesForCard(Int64(id)),
          nextDayAt: Int64(timing.nextDayAt),
          params: config.fsrsParams,
          historicalRetention: config.inner.historicalRetention,
          ignoreRevlogsBefore: Int64(
            DateTime.utc(2023, 11).millisecondsSinceEpoch,
          ),
        );
        expect(
          actual.memoryState!.stability,
          closeTo(expected!.stability, 1e-3),
        );
        expect(
          actual.memoryState!.difficulty,
          closeTo(expected.difficulty, 1e-3),
        );
      }
      for (final id in [1, 2, 3, 4, 6, 7]) {
        final actual = (await storage.getCard(Int64(id)))!;
        expect(actual.desiredRetention, closeTo(0.93, 1e-6));
        expect(
          actual.decay,
          closeTo(fsrsDecayFromParams(config.fsrsParams), 1e-3),
        );
      }
      expect((await storage.getCard(Int64(3)))!.memoryState, isNull);
      expect((await storage.getCard(Int64(4)))!.memoryState, isNull);
      expect((await storage.getCard(Int64(6)))!.memoryState, isNull);
      final filteredAfter = (await storage.getCard(Int64(7)))!;
      expect(filteredAfter.memoryState, isNull);
      expect(filteredAfter.deckId, filtered.deckId);
      expect(filteredAfter.originalDeckId, deck.id);
      expect(filteredAfter.desiredRetention, closeTo(0.93, 1e-6));
      expect(
        (await storage.getCard(Int64(5)))!.toProto().writeToBuffer(),
        unrelated.toProto().writeToBuffer(),
      );
      final updated = (await storage.getCard(Int64(1)))!;
      expect(updated.id, complete.id);
      expect(updated.deckId, complete.deckId);
      expect(updated.originalDeckId, complete.originalDeckId);
      expect(updated.queue, complete.queue);
      expect(updated.due, complete.due);
      expect(updated.interval, complete.interval);
      expect(updated.reps, complete.reps);
      expect(updated.customData, complete.customData);
      expect(updated.mtimeSecs, Int64(_now ~/ 1000));
      expect(updated.usn, -1);
    },
  );

  test(
    'uses per-deck ignore-before cutoff and preserves missing-item metadata',
    () async {
      final config = _addConfig(storage, 'Cutoff', _params);
      final deck = _addDeck(storage, 'Cutoff deck', config.id);
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      final card = _card(
        10,
        deck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 12, difficulty: 6),
        desiredRetention: 0.77,
        decay: 0.5,
      );
      await storage.addOrUpdateCard(card);
      storage.revlog.addRevlogEntry(
        _revlog(10, timing.nextDayAt - 3 * 86400, RevlogReviewKind.learning),
      );
      storage.revlog.addRevlogEntry(
        _revlog(10, timing.nextDayAt - 2 * 86400, RevlogReviewKind.review),
      );
      final updatedConfig = DeckConfig(
        id: config.id,
        name: config.name,
        mtimeSecs: config.mtimeSecs,
        usn: config.usn,
        inner: config.inner.deepCopy()..ignoreRevlogsBeforeDate = '2023-11-16',
      );
      storage.deckConfigs.updateDeckConfig(updatedConfig);

      await storage.updateFsrsMemoryStateForDecks({
        deck.id,
      }, now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true));

      final updated = (await storage.getCard(Int64(10)))!;
      expect(updated.memoryState, isNull);
      expect(
        updated.desiredRetention,
        closeTo(config.inner.desiredRetention, 1e-6),
      );
      expect(
        updated.decay,
        closeTo(fsrsDecayFromParams(updatedConfig.fsrsParams), 1e-3),
      );
      expect(updated.queue, card.queue);
      expect(updated.due, card.due);
      expect(updated.interval, card.interval);
    },
  );

  test(
    'reschedules eligible review cards and logs the scheduling change',
    () async {
      final config = _addConfig(storage, 'Reschedule', _params);
      final deck = _addDeck(storage, 'Reschedule deck', config.id);
      final filteredDeck = storage.decks.addDeck(
        Deck(
          name: 'Reschedule filtered deck',
          kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
        ),
      );
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      final lastReview = timing.nextDayAt - 3 * 86400;
      final regular = _card(
        40,
        deck.id,
        CardQueue.review,
        interval: 10,
        due: timing.daysElapsed + 4,
        reps: 8,
        easeFactorRaw: 2500,
      );
      final filtered = _card(
        41,
        filteredDeck.id,
        CardQueue.review,
        originalDeckId: deck.id,
        originalDue: timing.daysElapsed + 5,
        due: 123,
        interval: 12,
        reps: 8,
        easeFactorRaw: 2500,
      );
      final suspended = _card(
        42,
        deck.id,
        CardQueue.suspended,
        interval: 10,
        reps: 8,
        easeFactorRaw: 2500,
      );
      final learning = _card(
        43,
        deck.id,
        CardQueue.dayLearn,
        ctype: CardType.learn,
        interval: 10,
        reps: 8,
        easeFactorRaw: 2500,
      );
      final reset = _card(
        44,
        deck.id,
        CardQueue.review,
        interval: 10,
        reps: 8,
        easeFactorRaw: 2500,
      );
      for (final card in [regular, filtered, suspended, learning, reset]) {
        await storage.addOrUpdateCard(card);
      }
      for (final id in [40, 41, 42, 43]) {
        storage.revlog.addRevlogEntry(
          _revlogWithScheduling(
            id,
            lastReview - 2 * 86400,
            RevlogReviewKind.learning,
            interval: 4,
            lastInterval: 2,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlogWithScheduling(
            id,
            lastReview,
            RevlogReviewKind.review,
            interval: 10,
            lastInterval: 6,
          ),
        );
      }
      storage.revlog.addRevlogEntry(
        _revlogWithScheduling(
          44,
          lastReview,
          RevlogReviewKind.manual,
          interval: 10,
          lastInterval: 6,
          buttonChosen: 0,
          easeFactor: 0,
        ),
      );

      await storage.updateFsrsMemoryStateForDecks(
        {deck.id},
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        reschedule: true,
      );

      final updated = (await storage.getCard(Int64(40)))!;
      final updatedFiltered = (await storage.getCard(Int64(41)))!;
      final targetInterval = computeFsrsNextInterval(
        stability: updated.memoryState!.stability,
        desiredRetention: updated.desiredRetention!,
        params: config.fsrsParams,
      );
      final fuzzBounds = constrainedFuzzBounds(targetInterval, 7, 36500);
      final fuzzSeed = answerFuzzSeedForCardIdAndReps(
        cardId: BigInt.from(40),
        reps: 7,
      );
      final expectedInterval =
          (fuzzBounds.$1 +
                  (seededStdRngFuzzFactor(fuzzSeed) *
                          (fuzzBounds.$2 - fuzzBounds.$1 + 1))
                      .floor())
              .clamp(7, 36500);
      expect(updated.interval, expectedInterval);
      expect(updated.due, timing.daysElapsed - 3 + updated.interval);
      expect(
        updatedFiltered.originalDue,
        timing.daysElapsed - 3 + updatedFiltered.interval,
      );
      expect(updatedFiltered.due, filtered.due);
      expect(updatedFiltered.deckId, filteredDeck.id);
      for (final id in [42, 43, 44]) {
        final original = [
          suspended,
          learning,
          reset,
        ].singleWhere((card) => card.id == Int64(id));
        final actual = (await storage.getCard(Int64(id)))!;
        expect(actual.due, original.due);
        expect(actual.interval, original.interval);
      }

      final rescheduled = storage.revlog
          .getAllRevlogEntriesInCardOrder()
          .where((entry) => entry.reviewKind == RevlogReviewKind.rescheduled)
          .toList();
      expect(rescheduled.map((entry) => entry.cardId), [Int64(40), Int64(41)]);
      for (final entry in rescheduled) {
        expect(entry.buttonChosen, 0);
        expect(entry.takenMillis, 0);
        expect(entry.lastInterval, entry.cardId == Int64(40) ? 10 : 12);
        expect(
          entry.interval,
          entry.cardId == Int64(40)
              ? updated.interval
              : updatedFiltered.interval,
        );
        expect(entry.easeFactor, inInclusiveRange(100, 1100));
      }
    },
  );

  test(
    'reschedule option defaults off and disabled FSRS writes no logs',
    () async {
      final config = _addConfig(storage, 'Opt out', _params);
      final deck = _addDeck(storage, 'Opt out deck', config.id);
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      final card = _card(
        50,
        deck.id,
        CardQueue.review,
        interval: 10,
        due: timing.daysElapsed + 3,
        reps: 5,
        easeFactorRaw: 2500,
      );
      await storage.addOrUpdateCard(card);
      storage.revlog.addRevlogEntry(
        _revlogWithScheduling(
          50,
          timing.nextDayAt - 86400,
          RevlogReviewKind.learning,
          interval: 10,
          lastInterval: 5,
        ),
      );
      await storage.updateFsrsMemoryStateForDecks({
        deck.id,
      }, now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true));
      expect((await storage.getCard(Int64(50)))!.due, card.due);
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().where(
          (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
        ),
        isEmpty,
      );

      await storage.writeCollectionConfig('fsrs', false);
      await storage.updateFsrsMemoryStateForDecks(
        {deck.id},
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        reschedule: true,
      );
      final disabled = (await storage.getCard(Int64(50)))!;
      expect(disabled.memoryState, isNull);
      expect(disabled.due, card.due);
      expect(disabled.interval, card.interval);
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().where(
          (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
        ),
        isEmpty,
      );
    },
  );

  test('uses collection due counts for load-balanced rescheduling', () async {
    final config = _addConfig(storage, 'Load balanced', _params);
    final deck = _addDeck(storage, 'Load balanced deck', config.id);
    await storage.writeCollectionConfig('fsrs', true);
    await storage.writeCollectionConfig('loadBalancerEnabled', true);
    final timing = storage.timingTodayForNow(
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
    );
    final lastReview = timing.nextDayAt - 86400;
    final targetCards = <Card>[];
    final targets = <double>[];
    for (final id in [60, 61]) {
      final card = _card(
        id,
        deck.id,
        CardQueue.review,
        interval: 10,
        due: timing.daysElapsed + 100,
        reps: 5,
        easeFactorRaw: 2500,
      );
      targetCards.add(card);
      await storage.addOrUpdateCard(card);
      storage.revlog.addRevlogEntry(
        _revlogWithScheduling(
          id,
          lastReview - 86400,
          RevlogReviewKind.learning,
          interval: 8,
          lastInterval: 4,
        ),
      );
      storage.revlog.addRevlogEntry(
        _revlogWithScheduling(
          id,
          lastReview,
          RevlogReviewKind.review,
          interval: 10,
          lastInterval: 6,
        ),
      );
      final memory = computeFsrsMemoryState(
        revlogs: storage.revlog.getRevlogEntriesForCard(Int64(id)),
        nextDayAt: Int64(timing.nextDayAt),
        params: config.fsrsParams,
        historicalRetention: config.inner.historicalRetention,
        ignoreRevlogsBefore: Int64(
          DateTime.utc(2023, 11).millisecondsSinceEpoch,
        ),
      )!;
      targets.add(
        computeFsrsNextInterval(
          stability: memory.stability,
          desiredRetention: config.inner.desiredRetention,
          params: config.fsrsParams,
        ),
      );
    }
    final candidates = <int>{};
    for (final interval in targets) {
      final bounds = constrainedFuzzBounds(interval, 7, 36500);
      for (var day = bounds.$1; day <= bounds.$2; day++) {
        candidates.add(day);
      }
    }
    final dueCounts = <int, int>{};
    var fillerId = 1000;
    for (final day in candidates) {
      final count = day % 3 + 1;
      final dueDate = timing.daysElapsed + day - 1;
      dueCounts[dueDate] = count;
      for (var index = 0; index < count; index++) {
        await storage.addOrUpdateCard(
          _card(
            fillerId++,
            deck.id,
            CardQueue.review,
            due: dueDate,
            interval: day,
            reps: 1,
          ),
        );
      }
    }
    final expected = FsrsRescheduler(
      today: timing.daysElapsed,
      nextDayAt: Int64(timing.nextDayAt),
      dueCountPerDayByPreset: {config.id: dueCounts},
      dueTodayByPreset: {config.id: 0},
      reviewedTodayByPreset: {config.id: 2},
      easyDaysPercentagesByPreset: {
        config.id: List<EasyDay>.filled(7, EasyDay.normal),
      },
    );
    final expectedIntervals = <int>[];
    for (var index = 0; index < targetCards.length; index++) {
      final card = targetCards[index];
      final seed = answerFuzzSeedForCardIdAndReps(
        cardId: BigInt.from(card.id.toInt()),
        reps: card.reps - 1,
      );
      final interval = expected.findInterval(
        interval: targets[index],
        minimumInterval: 7,
        maximumInterval: 36500,
        daysElapsed: 1,
        deckConfigId: config.id,
        fuzzSeed: seed,
      )!;
      expectedIntervals.add(interval);
      expected.updateDueCountPerDay(
        dueBefore: card.due,
        dueAfter: timing.daysElapsed - 1 + interval,
        deckConfigId: config.id,
      );
    }

    await storage.updateFsrsMemoryStateForDecks(
      {deck.id},
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      reschedule: true,
    );

    expect([
      (await storage.getCard(Int64(60)))!.interval,
      (await storage.getCard(Int64(61)))!.interval,
    ], expectedIntervals);
  });

  test('overdue load-balanced cards use seeded fuzz fallback', () async {
    final config = _addConfig(storage, 'Overdue fallback', _params);
    storage.deckConfigs.updateDeckConfig(
      DeckConfig(
        id: config.id,
        name: config.name,
        mtimeSecs: config.mtimeSecs,
        usn: config.usn,
        inner: config.inner.deepCopy()..ignoreRevlogsBeforeDate = '',
      ),
    );
    final deck = _addDeck(storage, 'Overdue fallback deck', config.id);
    await storage.writeCollectionConfig('fsrs', true);
    await storage.writeCollectionConfig('loadBalancerEnabled', true);
    final timing = storage.timingTodayForNow(
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
    );
    final lastReview = timing.nextDayAt - 1000 * 86400;
    final card = _card(
      70,
      deck.id,
      CardQueue.review,
      interval: 10,
      due: timing.daysElapsed - 1,
      reps: 5,
      easeFactorRaw: 2500,
    );
    await storage.addOrUpdateCard(card);
    storage.revlog.addRevlogEntry(
      _revlogWithScheduling(
        70,
        lastReview - 86400,
        RevlogReviewKind.learning,
        interval: 8,
        lastInterval: 4,
      ),
    );
    storage.revlog.addRevlogEntry(
      _revlogWithScheduling(
        70,
        lastReview,
        RevlogReviewKind.review,
        interval: 10,
        lastInterval: 6,
      ),
    );
    final memory = computeFsrsMemoryState(
      revlogs: storage.revlog.getRevlogEntriesForCard(Int64(70)),
      nextDayAt: Int64(timing.nextDayAt),
      params: config.fsrsParams,
      historicalRetention: config.inner.historicalRetention,
      ignoreRevlogsBefore: Int64.ZERO,
    )!;
    final target = computeFsrsNextInterval(
      stability: memory.stability,
      desiredRetention: config.inner.desiredRetention,
      params: config.fsrsParams,
    );
    final bounds = constrainedFuzzBounds(target, 7, 36500);
    const daysElapsed = 1000;
    expect(bounds.$2, lessThan(daysElapsed));
    final seed = answerFuzzSeedForCardIdAndReps(
      cardId: BigInt.from(70),
      reps: 4,
    );
    final expectedInterval =
        (bounds.$1 +
                (seededStdRngFuzzFactor(seed) * (bounds.$2 - bounds.$1 + 1))
                    .floor())
            .clamp(7, 36500);

    await storage.updateFsrsMemoryStateForDecks(
      {deck.id},
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      reschedule: true,
    );

    final updated = (await storage.getCard(Int64(70)))!;
    expect(updated.interval, expectedInterval);
    expect(updated.due, timing.daysElapsed - daysElapsed + expectedInterval);
  });

  test(
    'clears FSRS fields when disabled and scopes updates to selected decks',
    () async {
      final config = _addConfig(storage, 'Disabled', _params);
      final otherConfig = _addConfig(storage, 'Other', _params);
      final deck = _addDeck(storage, 'Disabled deck', config.id);
      final otherDeck = _addDeck(storage, 'Other deck', otherConfig.id);
      final selected = _card(
        20,
        deck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 2, difficulty: 5),
        desiredRetention: 0.82,
        decay: 0.1542,
      );
      final unrelated = _card(
        21,
        otherDeck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 3, difficulty: 4),
        desiredRetention: 0.79,
        decay: 0.5,
      );
      await storage.addOrUpdateCard(selected);
      await storage.addOrUpdateCard(unrelated);

      await storage.updateFsrsMemoryStateForDecks({
        deck.id,
      }, now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true));

      final updated = (await storage.getCard(Int64(20)))!;
      expect(updated.memoryState, isNull);
      expect(updated.desiredRetention, isNull);
      expect(updated.decay, isNull);
      expect(updated.queue, selected.queue);
      expect(updated.due, selected.due);
      expect(updated.interval, selected.interval);
      expect(
        (await storage.getCard(Int64(21)))!.toProto().writeToBuffer(),
        unrelated.toProto().writeToBuffer(),
      );
    },
  );

  test('is undoable and atomic when a card write fails', () async {
    final config = _addConfig(storage, 'Undo', _params);
    final deck = _addDeck(storage, 'Undo deck', config.id);
    await storage.writeCollectionConfig('fsrs', true);
    final timing = storage.timingTodayForNow(
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
    );
    for (final id in [30, 31]) {
      await storage.addOrUpdateCard(
        _card(
          id,
          deck.id,
          CardQueue.review,
          memoryState: FsrsMemoryState(stability: id.toDouble(), difficulty: 4),
          desiredRetention: 0.78,
          decay: 0.5,
        ),
      );
      storage.revlog.addRevlogEntry(
        _revlog(id, timing.nextDayAt - 86400, RevlogReviewKind.learning),
      );
    }
    final before = [
      (await storage.getCard(Int64(30)))!.toProto().writeToBuffer(),
      (await storage.getCard(Int64(31)))!.toProto().writeToBuffer(),
    ];
    final revlogsBefore = storage.revlog
        .getAllRevlogEntriesInCardOrder()
        .map((entry) => entry.toProto().writeToBuffer())
        .toList();

    await storage.updateFsrsMemoryStateForDecks(
      {deck.id},
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      reschedule: true,
    );
    final after = [
      (await storage.getCard(Int64(30)))!.toProto().writeToBuffer(),
      (await storage.getCard(Int64(31)))!.toProto().writeToBuffer(),
    ];
    expect(after, isNot(before));
    expect(
      storage.revlog.getAllRevlogEntriesInCardOrder().where(
        (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
      ),
      hasLength(2),
    );
    expect(storage.collectionUndoLabel, 'Update FSRS memory state');
    await storage.undoLastCollectionOperation();
    expect([
      (await storage.getCard(Int64(30)))!.toProto().writeToBuffer(),
      (await storage.getCard(Int64(31)))!.toProto().writeToBuffer(),
    ], before);
    expect(
      storage.revlog
          .getAllRevlogEntriesInCardOrder()
          .map((entry) => entry.toProto().writeToBuffer())
          .toList(),
      revlogsBefore,
    );
    await storage.redoLastCollectionOperation();
    expect([
      (await storage.getCard(Int64(30)))!.toProto().writeToBuffer(),
      (await storage.getCard(Int64(31)))!.toProto().writeToBuffer(),
    ], after);
    expect(
      storage.revlog.getAllRevlogEntriesInCardOrder().where(
        (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
      ),
      hasLength(2),
    );

    await storage.undoLastCollectionOperation();
    await storage.executeBatch('''
      CREATE TRIGGER fail_memory_state_update BEFORE UPDATE ON cards
      WHEN OLD.id = 31 BEGIN SELECT RAISE(ABORT, 'forced card write failure'); END;
    ''');
    await expectLater(
      storage.updateFsrsMemoryStateForDecks({
        deck.id,
      }, now: DateTime.fromMillisecondsSinceEpoch(_now + 1000, isUtc: true)),
      throwsA(isA<SqliteException>()),
    );
    expect([
      (await storage.getCard(Int64(30)))!.toProto().writeToBuffer(),
      (await storage.getCard(Int64(31)))!.toProto().writeToBuffer(),
    ], before);
    expect(
      storage.revlog
          .getAllRevlogEntriesInCardOrder()
          .map((entry) => entry.toProto().writeToBuffer())
          .toList(),
      revlogsBefore,
    );
  });
  test(
    'Deck Options recomputes a shared preset without rescheduling by default',
    () async {
      final config = _addConfig(storage, 'Deck Options shared', _params);
      final first = _addDeck(storage, 'Deck Options first', config.id);
      final second = _addDeck(storage, 'Deck Options second', config.id);
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow();
      for (final (id, deck) in [(101, first), (102, second)]) {
        await storage.addOrUpdateCard(
          _card(
            id,
            deck.id,
            CardQueue.review,
            memoryState: FsrsMemoryState(stability: 1, difficulty: 1),
            desiredRetention: 0.8,
            due: timing.daysElapsed + 8,
            interval: 8,
            reps: 5,
            easeFactorRaw: 2500,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlogWithScheduling(
            id,
            timing.nextDayAt - 86400,
            RevlogReviewKind.review,
            interval: 8,
            lastInterval: 7,
          ),
        );
      }
      final before = [
        (await storage.getCard(Int64(101)))!,
        (await storage.getCard(Int64(102)))!,
      ];
      final revlogs = storage.revlog.getAllRevlogEntriesInCardOrder();
      final parameters = [..._params]..[0] += 0.1;
      await storage.updateDeckOptions(
        first.id,
        newPerDay: config.inner.newPerDay,
        reviewsPerDay: config.inner.reviewsPerDay,
        questionActionCode: config.inner.questionAction.value,
        answerActionCode: config.inner.answerAction.value,
        secondsToShowQuestion: config.inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.secondsToShowAnswer,
        waitForAudio: config.inner.waitForAudio,
        fsrsParameters: parameters,
      );
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.fsrsParams,
        parameters.map((value) => (Float32List(1)..[0] = value)[0]),
      );
      for (var i = 0; i < before.length; i++) {
        final after = (await storage.getCard(before[i].id))!;
        expect(after.memoryState, isNot(before[i].memoryState));
        expect(after.due, before[i].due);
        expect(after.interval, before[i].interval);
      }
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().map(
          (entry) => entry.toProto().writeToBuffer(),
        ),
        revlogs.map((entry) => entry.toProto().writeToBuffer()),
      );
      await storage.undoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.fsrsParams,
        _params.map((value) => (Float32List(1)..[0] = value)[0]),
      );
      expect([
        (await storage.getCard(
          Int64(101),
        ))!.memoryState!.toProto().writeToBuffer(),
        (await storage.getCard(
          Int64(102),
        ))!.memoryState!.toProto().writeToBuffer(),
      ], before.map((card) => card.memoryState!.toProto().writeToBuffer()));
      await storage.redoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.fsrsParams,
        parameters.map((value) => (Float32List(1)..[0] = value)[0]),
      );
      final beforeReschedule = [
        (await storage.getCard(Int64(101)))!,
        (await storage.getCard(Int64(102)))!,
      ];
      final beforeRescheduleLogs = storage.revlog
          .getAllRevlogEntriesInCardOrder()
          .length;
      await storage.updateDeckOptions(
        first.id,
        newPerDay: config.inner.newPerDay,
        reviewsPerDay: config.inner.reviewsPerDay,
        questionActionCode: config.inner.questionAction.value,
        answerActionCode: config.inner.answerAction.value,
        secondsToShowQuestion: config.inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.secondsToShowAnswer,
        waitForAudio: config.inner.waitForAudio,
        desiredRetention: 0.93,
        fsrsReschedule: true,
      );
      for (var i = 0; i < beforeReschedule.length; i++) {
        final after = (await storage.getCard(beforeReschedule[i].id))!;
        expect(after.due, isNot(beforeReschedule[i].due));
      }
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().where(
          (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
        ),
        hasLength(2),
      );
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder(),
        hasLength(beforeRescheduleLogs + 2),
      );
    },
  );

  test(
    'Deck Options reschedule is atomic and applies deck retention only to selection',
    () async {
      final config = _addConfig(storage, 'Deck Options retention', _params);
      final selected = _addDeck(
        storage,
        'Deck Options selected',
        config.id,
        retention: 0.87,
      );
      final other = _addDeck(
        storage,
        'Deck Options other',
        config.id,
        retention: 0.87,
      );
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow();
      for (final (id, deck) in [(111, selected), (112, other)]) {
        await storage.addOrUpdateCard(
          _card(
            id,
            deck.id,
            CardQueue.review,
            memoryState: FsrsMemoryState(stability: 1, difficulty: 1),
            desiredRetention: 0.8,
            due: timing.daysElapsed + 8,
            interval: 8,
            reps: 5,
            easeFactorRaw: 2500,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlogWithScheduling(
            id,
            timing.nextDayAt - 86400,
            RevlogReviewKind.review,
            interval: 8,
            lastInterval: 7,
          ),
        );
      }
      final beforeSelected = (await storage.getCard(Int64(111)))!;
      final beforeOther = (await storage.getCard(Int64(112)))!;
      final beforeRevlogs = storage.revlog.getAllRevlogEntriesInCardOrder();
      await storage.updateDeckOptions(
        selected.id,
        newPerDay: config.inner.newPerDay,
        reviewsPerDay: config.inner.reviewsPerDay,
        questionActionCode: config.inner.questionAction.value,
        answerActionCode: config.inner.answerAction.value,
        secondsToShowQuestion: config.inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.secondsToShowAnswer,
        waitForAudio: config.inner.waitForAudio,
        updateDeckDesiredRetention: true,
        deckDesiredRetention: 0.95,
        fsrsReschedule: true,
      );
      final afterSelected = (await storage.getCard(Int64(111)))!;
      final afterOther = (await storage.getCard(Int64(112)))!;
      expect(afterSelected.desiredRetention, closeTo(0.95, 0.000001));
      expect(afterSelected.memoryState, isNot(beforeSelected.memoryState));
      expect(afterSelected.interval, isNot(beforeSelected.interval));
      expect(afterSelected.due, isNot(beforeSelected.due));
      expect(
        afterOther.toProto().writeToBuffer(),
        beforeOther.toProto().writeToBuffer(),
      );
      final afterRevlogs = storage.revlog.getAllRevlogEntriesInCardOrder();
      expect(afterRevlogs, hasLength(beforeRevlogs.length + 1));
      expect(
        afterRevlogs.where(
          (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
        ),
        hasLength(1),
      );
      await storage.undoLastCollectionOperation();
      expect(
        (await storage.getCard(Int64(111)))!.toProto().writeToBuffer(),
        beforeSelected.toProto().writeToBuffer(),
      );
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().map(
          (entry) => entry.toProto().writeToBuffer(),
        ),
        beforeRevlogs.map((entry) => entry.toProto().writeToBuffer()),
      );
      await storage.redoLastCollectionOperation();
      expect(
        (await storage.getCard(Int64(111)))!.interval,
        afterSelected.interval,
      );
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().map(
          (entry) => entry.toProto().writeToBuffer(),
        ),
        afterRevlogs.map((entry) => entry.toProto().writeToBuffer()),
      );
    },
  );

  test(
    'Deck Options reschedule write failure rolls back config, deck, cards and logs',
    () async {
      final config = _addConfig(storage, 'Deck Options rollback', _params);
      final deck = _addDeck(
        storage,
        'Deck Options rollback deck',
        config.id,
        retention: 0.87,
      );
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow();
      final card = _card(
        121,
        deck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 1, difficulty: 1),
        due: timing.daysElapsed + 8,
        interval: 8,
        reps: 5,
        easeFactorRaw: 2500,
      );
      await storage.addOrUpdateCard(card);
      storage.revlog.addRevlogEntry(
        _revlogWithScheduling(
          121,
          timing.nextDayAt - 86400,
          RevlogReviewKind.review,
          interval: 8,
          lastInterval: 7,
        ),
      );
      final beforeConfig = storage.deckConfigs.getDeckConfig(config.id)!;
      final beforeDeck = storage.decks.getDeck(deck.id)!;
      final beforeCard = (await storage.getCard(card.id))!;
      final beforeRevlogs = storage.revlog.getAllRevlogEntriesInCardOrder();
      await storage.executeBatch('''
      CREATE TRIGGER fail_deck_options_reschedule BEFORE UPDATE ON cards
      WHEN OLD.id = 121 BEGIN SELECT RAISE(ABORT, 'forced card write failure'); END;
    ''');
      await expectLater(
        storage.updateDeckOptions(
          deck.id,
          newPerDay: config.inner.newPerDay,
          reviewsPerDay: config.inner.reviewsPerDay,
          questionActionCode: config.inner.questionAction.value,
          answerActionCode: config.inner.answerAction.value,
          secondsToShowQuestion: config.inner.secondsToShowQuestion,
          secondsToShowAnswer: config.inner.secondsToShowAnswer,
          waitForAudio: config.inner.waitForAudio,
          desiredRetention: 0.92,
          updateDeckDesiredRetention: true,
          deckDesiredRetention: 0.94,
          easyDaysPercentages: const [0, 0, 0.5, 0.5, 0.5, 0.5, 1],
          learnSteps: const [2, 15],
          newCardInsertOrder: 1,
          fsrsReschedule: true,
        ),
        throwsA(isA<SqliteException>()),
      );
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.toProto().writeToBuffer(),
        beforeConfig.toProto().writeToBuffer(),
      );
      expect(
        storage.decks.getDeck(deck.id)!.toProto().writeToBuffer(),
        beforeDeck.toProto().writeToBuffer(),
      );
      expect(
        (await storage.getCard(card.id))!.toProto().writeToBuffer(),
        beforeCard.toProto().writeToBuffer(),
      );
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().map(
          (entry) => entry.toProto().writeToBuffer(),
        ),
        beforeRevlogs.map((entry) => entry.toProto().writeToBuffer()),
      );
    },
  );

  test(
    'Deck Options does not reschedule with FSRS disabled or on a no-op save',
    () async {
      final config = _addConfig(storage, 'Deck Options disabled', _params);
      final deck = _addDeck(storage, 'Deck Options disabled deck', config.id);
      await storage.addOrUpdateCard(
        _card(
          131,
          deck.id,
          CardQueue.review,
          memoryState: FsrsMemoryState(stability: 2, difficulty: 5),
          desiredRetention: 0.82,
          due: 77,
          interval: 9,
        ),
      );
      final originalRevlogs = storage.revlog.getAllRevlogEntriesInCardOrder();
      final parameters = [..._params]..[0] += 0.1;
      await storage.updateDeckOptions(
        deck.id,
        newPerDay: config.inner.newPerDay,
        reviewsPerDay: config.inner.reviewsPerDay,
        questionActionCode: config.inner.questionAction.value,
        answerActionCode: config.inner.answerAction.value,
        secondsToShowQuestion: config.inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.secondsToShowAnswer,
        waitForAudio: config.inner.waitForAudio,
        fsrsParameters: parameters,
        easyDaysPercentages: const [0, 0, 0.5, 0.5, 0.5, 0.5, 1],
        fsrsReschedule: true,
      );
      final updated = (await storage.getCard(Int64(131)))!;
      expect(updated.memoryState, isNull);
      expect(updated.due, 77);
      expect(updated.interval, 9);
      expect(storage.revlog.getAllRevlogEntriesInCardOrder(), originalRevlogs);
      final generation = storage.collectionUndoGeneration;
      await storage.updateDeckOptions(
        deck.id,
        newPerDay: config.inner.newPerDay,
        reviewsPerDay: config.inner.reviewsPerDay,
        questionActionCode: config.inner.questionAction.value,
        answerActionCode: config.inner.answerAction.value,
        secondsToShowQuestion: config.inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.secondsToShowAnswer,
        waitForAudio: config.inner.waitForAudio,
        fsrsParameters: parameters,
        fsrsReschedule: true,
      );
      expect(storage.collectionUndoGeneration, generation);
      expect(storage.revlog.getAllRevlogEntriesInCardOrder(), originalRevlogs);
    },
  );

  test(
    'Easy Days reschedule updates every normal deck on the preset atomically',
    () async {
      final config = _addConfig(storage, 'Easy Days shared', _params);
      final unrelatedConfig = _addConfig(
        storage,
        'Easy Days unrelated',
        _params,
      );
      final first = _addDeck(storage, 'Easy Days first', config.id);
      final second = _addDeck(storage, 'Easy Days second', config.id);
      final unrelated = _addDeck(
        storage,
        'Easy Days unrelated deck',
        unrelatedConfig.id,
      );
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (final (id, deck) in [
        (201, first),
        (202, second),
        (203, unrelated),
      ]) {
        await storage.addOrUpdateCard(
          _card(
            id,
            deck.id,
            CardQueue.review,
            memoryState: FsrsMemoryState(stability: 2, difficulty: 4),
            desiredRetention: 0.82,
            due: timing.daysElapsed + 8,
            interval: 8,
            reps: 5,
            easeFactorRaw: 2500,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlogWithScheduling(
            id,
            timing.nextDayAt - 86400,
            RevlogReviewKind.review,
            interval: 8,
            lastInterval: 7,
          ),
        );
      }
      final before = [
        (await storage.getCard(Int64(201)))!,
        (await storage.getCard(Int64(202)))!,
        (await storage.getCard(Int64(203)))!,
      ];
      final logsBefore = storage.revlog
          .getAllRevlogEntriesInCardOrder()
          .map((entry) => entry.toProto().writeToBuffer())
          .toList();
      final days = [0.0, 0.0, 0.5, 0.5, 0.5, 0.5, 1.0];
      await storage.updateDeckOptions(
        first.id,
        newPerDay: config.inner.newPerDay,
        reviewsPerDay: config.inner.reviewsPerDay,
        questionActionCode: config.inner.questionAction.value,
        answerActionCode: config.inner.answerAction.value,
        secondsToShowQuestion: config.inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.secondsToShowAnswer,
        waitForAudio: config.inner.waitForAudio,
        easyDaysPercentages: days,
        fsrsReschedule: true,
      );
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.inner.easyDaysPercentages,
        days,
      );
      expect(
        storage.deckConfigs
            .getDeckConfig(unrelatedConfig.id)!
            .inner
            .easyDaysPercentages,
        List<double>.filled(7, 1),
      );
      for (final id in [201, 202]) {
        expect(
          (await storage.getCard(Int64(id)))!.due,
          isNot(before[id - 201].due),
        );
      }
      expect(
        (await storage.getCard(Int64(203)))!.toProto().writeToBuffer(),
        before[2].toProto().writeToBuffer(),
      );
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().where(
          (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
        ),
        hasLength(2),
      );
      final after = [
        (await storage.getCard(Int64(201)))!.toProto().writeToBuffer(),
        (await storage.getCard(Int64(202)))!.toProto().writeToBuffer(),
      ];
      await storage.undoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.inner.easyDaysPercentages,
        List<double>.filled(7, 1),
      );
      expect(
        [
          (await storage.getCard(Int64(201)))!.toProto().writeToBuffer(),
          (await storage.getCard(Int64(202)))!.toProto().writeToBuffer(),
        ],
        [
          before[0].toProto().writeToBuffer(),
          before[1].toProto().writeToBuffer(),
        ],
      );
      expect(
        storage.revlog
            .getAllRevlogEntriesInCardOrder()
            .map((entry) => entry.toProto().writeToBuffer())
            .toList(),
        logsBefore,
      );
      await storage.redoLastCollectionOperation();
      expect([
        (await storage.getCard(Int64(201)))!.toProto().writeToBuffer(),
        (await storage.getCard(Int64(202)))!.toProto().writeToBuffer(),
      ], after);
    },
  );

  test(
    'Easy Days save without reschedule leaves schedules and logs unchanged',
    () async {
      final config = _addConfig(storage, 'Easy Days draft', _params);
      final deck = _addDeck(storage, 'Easy Days draft deck', config.id);
      await storage.writeCollectionConfig('fsrs', true);
      await storage.addOrUpdateCard(
        _card(
          204,
          deck.id,
          CardQueue.review,
          memoryState: FsrsMemoryState(stability: 2, difficulty: 4),
          due: 80,
          interval: 8,
        ),
      );
      final before = (await storage.getCard(
        Int64(204),
      ))!.toProto().writeToBuffer();
      final logsBefore = storage.revlog.getAllRevlogEntriesInCardOrder();
      await expectLater(
        storage.updateDeckOptions(
          deck.id,
          newPerDay: config.inner.newPerDay,
          reviewsPerDay: config.inner.reviewsPerDay,
          questionActionCode: config.inner.questionAction.value,
          answerActionCode: config.inner.answerAction.value,
          secondsToShowQuestion: config.inner.secondsToShowQuestion,
          secondsToShowAnswer: config.inner.secondsToShowAnswer,
          waitForAudio: config.inner.waitForAudio,
          easyDaysPercentages: const [0, 0, 0.5, 0.5, 0.5, 0.5, 1.1],
        ),
        throwsArgumentError,
      );
      await storage.updateDeckOptions(
        deck.id,
        newPerDay: config.inner.newPerDay,
        reviewsPerDay: config.inner.reviewsPerDay,
        questionActionCode: config.inner.questionAction.value,
        answerActionCode: config.inner.answerAction.value,
        secondsToShowQuestion: config.inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.secondsToShowAnswer,
        waitForAudio: config.inner.waitForAudio,
        easyDaysPercentages: const [0, 0, 0.5, 0.5, 0.5, 0.5, 1],
      );
      expect(
        (await storage.getCard(Int64(204)))!.toProto().writeToBuffer(),
        before,
      );
      expect(storage.revlog.getAllRevlogEntriesInCardOrder(), logsBefore);
    },
  );
}

Future<CollectionSqliteStorage> _open() async {
  final result = await CollectionSqliteStorage.open(
    driver: CollectionSqliteDriver(openDatabase: (_) => sqlite3.openInMemory()),
    location: ':memory:',
  );
  await result.executeBatch('''
    CREATE TABLE IF NOT EXISTS col (crt INTEGER NOT NULL, conf TEXT NOT NULL);
    CREATE TABLE IF NOT EXISTS config (key TEXT PRIMARY KEY, usn INTEGER, mtime_secs INTEGER, val BLOB);
    CREATE TABLE IF NOT EXISTS cards (
      id INTEGER PRIMARY KEY, nid INTEGER, did INTEGER, ord INTEGER,
      mod INTEGER, usn INTEGER, type INTEGER, queue INTEGER, due INTEGER,
      ivl INTEGER, factor INTEGER, reps INTEGER, lapses INTEGER, left INTEGER,
      odue INTEGER, odid INTEGER, flags INTEGER, data TEXT
    );
    CREATE TABLE IF NOT EXISTS revlog (
      id INTEGER PRIMARY KEY, cid INTEGER, usn INTEGER, ease INTEGER, ivl INTEGER,
      lastIvl INTEGER, factor INTEGER, time INTEGER, type INTEGER
    );
    CREATE TABLE IF NOT EXISTS deck_config (
      id INTEGER PRIMARY KEY NOT NULL, name TEXT NOT NULL COLLATE NOCASE,
      mtime_secs INTEGER NOT NULL, usn INTEGER NOT NULL, config BLOB NOT NULL
    );
    CREATE TABLE IF NOT EXISTS decks (
      id INTEGER PRIMARY KEY NOT NULL, name TEXT NOT NULL COLLATE NOCASE,
      mtime_secs INTEGER NOT NULL, usn INTEGER NOT NULL, common BLOB NOT NULL,
      kind BLOB NOT NULL
    );
    INSERT OR IGNORE INTO col VALUES (1700000000, '{}');
  ''');
  return result;
}

DeckConfig _addConfig(
  CollectionSqliteStorage storage,
  String name,
  List<double> params,
) => storage.deckConfigs.addDeckConfig(
  DeckConfig(
    name: name,
    inner: config_proto.DeckConfig_Config(
      fsrsParams6: params,
      desiredRetention: 0.87,
      historicalRetention: 0.82,
      ignoreRevlogsBeforeDate: '2023-11-01',
      maximumReviewInterval: 36500,
      easyDaysPercentages: List<double>.filled(7, 1),
    ),
  ),
);

Deck _addDeck(
  CollectionSqliteStorage storage,
  String name,
  Int64 configId, {
  double? retention,
}) => storage.decks.addDeck(
  Deck(
    name: name,
    kind: NormalDeckKind(
      deck_proto.Deck_Normal(configId: configId, desiredRetention: retention),
    ),
  ),
);

Card _card(
  int id,
  Int64 deckId,
  CardQueue queue, {
  CardType ctype = CardType.review,
  Int64 originalDeckId = Int64.ZERO,
  FsrsMemoryState? memoryState,
  double? desiredRetention,
  double? decay,
  int due = 42,
  int originalDue = 0,
  int interval = 2,
  int reps = 2,
  int easeFactorRaw = 0,
}) => Card(
  id: Int64(id),
  noteId: Int64(id + 100),
  deckId: deckId,
  originalDeckId: originalDeckId,
  ctype: ctype,
  queue: queue,
  due: due,
  originalDue: originalDue,
  interval: interval,
  reps: reps,
  easeFactorRaw: easeFactorRaw,
  customData: '{"kept":true}',
  memoryState: memoryState,
  desiredRetention: desiredRetention,
  decay: decay,
);

RevlogEntry _revlog(int cardId, int secs, RevlogReviewKind kind) => RevlogEntry(
  id: RevlogId(Int64(secs * 1000 + cardId)),
  cardId: Int64(cardId),
  buttonChosen: 3,
  interval: 1,
  reviewKind: kind,
);

RevlogEntry _revlogWithScheduling(
  int cardId,
  int secs,
  RevlogReviewKind kind, {
  required int interval,
  required int lastInterval,
  int buttonChosen = 3,
  int easeFactor = 2500,
}) => RevlogEntry(
  id: RevlogId(Int64(secs * 1000 + cardId)),
  cardId: Int64(cardId),
  buttonChosen: buttonChosen,
  interval: interval,
  lastInterval: lastInterval,
  easeFactor: easeFactor,
  reviewKind: kind,
);
