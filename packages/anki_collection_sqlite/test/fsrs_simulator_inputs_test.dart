// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:async';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    as scheduler_proto;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config_proto;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as protoNotetype;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

const _nowMillis = 1700100000000;
const _params = <double>[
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
    'computes optimal retention with Core progress and cancellation',
    () async {
      final progress = <FsrsComputeRetentionProgress>[];
      final result = await storage.computeOptimalRetention(
        _request(search: 'deck:Missing', deckSize: 1, newLimit: 1)
          ..daysToSimulate = 2,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        onProgress: (value) {
          progress.add(value);
          return true;
        },
      );

      expect(result, inInclusiveRange(0.70, 0.95));
      expect(progress, isNotEmpty);
      expect(progress.every((value) => value.total == 0), isTrue);
      await expectLater(
        storage.computeOptimalRetention(
          _request(search: 'deck:Missing', deckSize: 1, newLimit: 1)
            ..daysToSimulate = 2
            ..reviewLimit = 0
            ..newCardsIgnoreReviewLimit = false,
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        ),
        throwsA(isA<FsrsOptimalRetentionNotFound>()),
      );
      await expectLater(
        storage.computeOptimalRetention(
          _request(search: 'deck:Missing', deckSize: 1, newLimit: 1)
            ..daysToSimulate = 2,
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
          onProgress: (_) => false,
        ),
        throwsA(isA<FsrsOptimalRetentionInterrupted>()),
      );
      await expectLater(
        storage.computeOptimalRetention(
          _request(search: 'deck:Missing', deckSize: 1, newLimit: 1)
            ..daysToSimulate = 2,
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
          shouldAbort: () => true,
        ),
        throwsA(isA<FsrsOptimalRetentionInterrupted>()),
      );
      await expectLater(
        storage.computeOptimalRetention(
          _request(search: 'deck:Missing')..daysToSimulate = 0,
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'cancelling during batched input loading yields between revlogs',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      for (var id = 1; id <= 600; id++) {
        await storage.addOrUpdateCard(_card(id, deck.id, CardQueue.review));
        storage.revlog.addRevlogEntry(
          _revlog(id, timing.nextDayAt - 86400 + id),
        );
      }

      var abortChecks = 0;
      var abortScheduled = false;
      var aborted = false;
      await expectLater(
        storage.computeOptimalRetention(
          _request(search: 'deck:Target', deckSize: 1, newLimit: 1)
            ..daysToSimulate = 2,
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
          shouldAbort: () {
            abortChecks++;
            if (abortChecks >= 2100 && !abortScheduled) {
              abortScheduled = true;
              Timer.run(() => aborted = true);
            }
            return aborted;
          },
        ),
        throwsA(isA<FsrsOptimalRetentionInterrupted>()),
      );

      expect(aborted, isTrue);
      expect(abortChecks, greaterThanOrEqualTo(2100));
      expect((await storage.getCard(Int64(1)))!.memoryState, isNull);
    },
  );

  test('close waits for cancellable simulator preparation to finish', () async {
    final config = _addConfig(storage);
    final deck = _addDeck(storage, 'Target', config.id);
    final timing = storage.timingTodayForNow(
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );
    for (var id = 1; id <= 600; id++) {
      await storage.addOrUpdateCard(_card(id, deck.id, CardQueue.review));
      storage.revlog.addRevlogEntry(_revlog(id, timing.nextDayAt - 86400 + id));
    }

    Future<void>? closeFuture;
    var abortChecks = 0;
    final inputsFuture = storage.fsrsSimulatorInputsForRequest(
      _request(search: 'deck:Target'),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      shouldAbort: () {
        abortChecks++;
        if (abortChecks >= 520 && closeFuture == null) {
          Timer.run(() => closeFuture ??= storage.close());
        }
        return false;
      },
    );

    final inputs = await inputsFuture;
    expect(inputs.cards, hasLength(600));
    final requestedClose = closeFuture;
    expect(requestedClose, isNotNull);
    await requestedClose;
    expect(abortChecks, greaterThanOrEqualTo(520));
  });

  test(
    'searches only matching cards and orders matching revlogs by card and ID',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      final other = _addDeck(storage, 'Other', config.id);
      final nested = _addDeck(storage, 'Parent::Nested', config.id);
      await storage.addOrUpdateCard(_card(20, deck.id, CardQueue.review));
      await storage.addOrUpdateCard(_card(10, deck.id, CardQueue.review));
      await storage.addOrUpdateCard(_card(30, other.id, CardQueue.review));
      await storage.addOrUpdateCard(_card(40, nested.id, CardQueue.review));
      for (final (id, secs) in [
        (20, 20),
        (10, 30),
        (10, 10),
        (30, 5),
        (40, 6),
      ]) {
        storage.revlog.addRevlogEntry(_revlog(id, secs));
      }

      final result = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'deck:Target'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(result.cards.map((card) => card.id.toInt()), [10, 20]);
      expect(
        result.revlogs.map((entry) => '${entry.cardId}:${entry.id.value}'),
        ['10:10000', '10:30000', '20:20000'],
      );

      final presetResult = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'preset:default'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(presetResult.cards.map((card) => card.id.toInt()), [
        10,
        20,
        30,
        40,
      ]);
      expect(presetResult.revlogs.map((entry) => entry.cardId.toInt()), [
        10,
        10,
        20,
        30,
        40,
      ]);

      await storage.selectDeck(nested.id);
      final currentDeckResult = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'deck:current'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(currentDeckResult.cards.map((card) => card.id.toInt()), [40]);
    },
  );

  test(
    'loads simulator revlogs in cancellable pages and preserves order',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      for (var id = 1; id <= 600; id++) {
        await storage.addOrUpdateCard(
          _card(
            id,
            deck.id,
            CardQueue.review,
            memoryState: FsrsMemoryState(stability: 5, difficulty: 4),
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(id, timing.nextDayAt - 86400 + id),
        );
      }

      final inputs = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'deck:Target', newLimit: 0),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        shouldAbort: () => false,
      );

      expect(inputs.cards, hasLength(600));
      expect(inputs.revlogs, hasLength(600));
      expect(
        inputs.revlogs.map((entry) => entry.cardId.toInt()),
        List<int>.generate(600, (index) => index + 1),
      );
    },
  );

  test(
    'revlog input IDs snapshot cooperatively and sort arbitrary IDs',
    () async {
      for (var id = 1; id <= 3; id++) {
        storage.revlog.addRevlogEntry(_revlog(id, _nowMillis - 86400 + id));
      }
      final sorted = await storage.revlog
          .getRevlogEntriesForCardsInCardOrderAsync([
            Int64(3),
            Int64(1),
            Int64(1),
            Int64(2),
          ]);
      expect(sorted.map((entry) => entry.cardId.toInt()), [1, 2, 3]);

      final cardIds = [for (var id = 1; id <= 4096; id++) Int64(id)];
      var aborted = false;
      var abortChecks = 0;
      await expectLater(
        storage.revlog.getRevlogEntriesForCardsInCardOrderAsync(
          cardIds,
          shouldAbort: () {
            abortChecks++;
            if (abortChecks == 1) Timer.run(() => aborted = true);
            return aborted;
          },
        ),
        throwsA(isA<FsrsSimulationInterrupted>()),
      );
      expect(abortChecks, greaterThanOrEqualTo(2));
    },
  );

  test(
    'simulates FSRS reviews and maps the seeded result to the response',
    () async {
      final deckConfig = _addConfig(storage);
      final deck = _addDeck(storage, 'Simulation', deckConfig.id);
      final memory = FsrsMemoryState(stability: 8, difficulty: 4);
      await storage.addOrUpdateCard(
        _card(17, deck.id, CardQueue.review, memoryState: memory, due: 0),
      );
      final request = _request(search: 'deck:Simulation', deckSize: 1)
        ..daysToSimulate = 3
        ..newLimit = 0xffffffff
        ..reviewLimit = 0xffffffff;
      final prepared = await storage.fsrsSimulatorInputsForRequest(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(prepared.config.params, hasLength(request.params.length));
      for (var index = 0; index < request.params.length; index++) {
        expect(
          prepared.config.params[index],
          closeTo(request.params[index], 1e-6),
        );
      }
      expect(prepared.config.deckSize, 2);
      expect(prepared.config.learnSpan, request.daysToSimulate);
      expect(prepared.config.maxInterval, request.maxInterval.toDouble());
      expect(
        prepared.config.desiredRetention,
        closeTo(request.desiredRetention, 1e-6),
      );
      expect(prepared.config.learnLimit, request.newLimit);
      expect(prepared.config.reviewLimit, 0xffffffff);
      expect(
        prepared.config.newCardsIgnoreReviewLimit,
        request.newCardsIgnoreReviewLimit,
      );
      expect(
        prepared.config.suspendAfterLapses,
        request.suspendAfterLapseCount,
      );
      final expected = simulateFsrsReview(
        config: prepared.config,
        parameters: request.params,
        existingCards: prepared.cards,
      );

      final actual = await storage.simulateFsrsReview(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(
        actual.accumulatedKnowledgeAcquisition,
        expected.memorizedCountPerDay,
      );
      expect(actual.dailyReviewCount, expected.reviewCountPerDay);
      expect(actual.dailyNewCount, expected.learnCountPerDay);
      expect(actual.dailyTimeCost, expected.costPerDay);
      expect(
        actual.dailyReviewCount,
        everyElement(inInclusiveRange(0, 0xffffffff)),
      );
      expect(
        actual.writeToBuffer(),
        scheduler_proto.SimulateFsrsReviewResponse(
          accumulatedKnowledgeAcquisition: expected.memorizedCountPerDay,
          dailyReviewCount: expected.reviewCountPerDay,
          dailyNewCount: expected.learnCountPerDay,
          dailyTimeCost: expected.costPerDay,
        ).writeToBuffer(),
      );
    },
  );

  test(
    'maps the FSRS workload sweep and preserves prepared input cards',
    () async {
      final deckConfig = _addConfig(storage);
      final deck = _addDeck(storage, 'Workload', deckConfig.id);
      await storage.addOrUpdateCard(
        _card(
          29,
          deck.id,
          CardQueue.review,
          memoryState: FsrsMemoryState(stability: 8, difficulty: 4),
          due: 0,
        ),
      );
      await storage.addOrUpdateCard(
        _card(30, deck.id, CardQueue.newCard, ctype: CardType.newCard),
      );
      final request = _request(search: 'deck:Workload', deckSize: 1)
        ..daysToSimulate = 3
        ..newLimit = 1
        ..reviewLimit = 0xffffffff;
      final now = DateTime.fromMillisecondsSinceEpoch(_nowMillis);
      final prepared = await storage.fsrsSimulatorInputsForRequest(
        request,
        now: now,
      );
      expect(
        prepared.cards.any((card) => card.lastDate == double.negativeInfinity),
        isTrue,
      );
      final before = prepared.cards
          .map(
            (card) => [
              card.id,
              card.difficulty,
              card.stability,
              card.lastDate,
              card.due,
              card.interval,
              card.lapses,
            ],
          )
          .toList();

      final expected = <int, FsrsSimulationResult>{};
      for (var percent = 70; percent <= 99; percent++) {
        expected[percent] = simulateFsrsReview(
          config: prepared.config,
          parameters: request.params,
          desiredRetention: percent / 100,
          existingCards: prepared.cards,
        );
      }
      final actual = await storage.simulateFsrsWorkload(request, now: now);

      expect(actual.memorized.keys.toSet(), Set<int>.from(expected.keys));
      expect(actual.cost.keys.toSet(), Set<int>.from(expected.keys));
      expect(actual.reviewCount.keys.toSet(), Set<int>.from(expected.keys));
      for (final entry in expected.entries) {
        final result = entry.value;
        expect(actual.memorized[entry.key], result.memorizedCountPerDay.last);
        expect(
          actual.cost[entry.key],
          closeTo(
            result.costPerDay.fold<double>(0, (sum, cost) => sum + cost),
            1e-5,
          ),
        );
        expect(
          actual.reviewCount[entry.key],
          result.reviewCountPerDay.fold<int>(0, (sum, count) => sum + count) +
              result.learnCountPerDay.fold<int>(0, (sum, count) => sum + count),
        );
      }
      expect(
        actual.reviewlessEndMemorized,
        closeTo(
          prepared.cards.fold<double>(
            0,
            (sum, card) =>
                sum +
                computeFsrsRetention(
                  parameters: request.params,
                  daysElapsed:
                      request.daysToSimulate.toDouble() - card.lastDate,
                  stability: card.stability,
                ),
          ),
          1e-5,
        ),
      );
      expect(
        prepared.cards.map(
          (card) => [
            card.id,
            card.difficulty,
            card.stability,
            card.lastDate,
            card.due,
            card.interval,
            card.lapses,
          ],
        ),
        before,
      );
    },
  );

  test(
    'single-retention simulation returns zero metrics for an empty card set',
    () async {
      final empty = await storage.simulateFsrsReview(
        _request(search: 'deck:Missing', deckSize: 0, newLimit: 0)
          ..daysToSimulate = 2,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(empty.accumulatedKnowledgeAcquisition, [0, 0]);
      expect(empty.dailyReviewCount, [0, 0]);
      expect(empty.dailyNewCount, [0, 0]);
      expect(empty.dailyTimeCost, [0, 0]);
    },
  );

  test(
    'workload returns zero metrics for an empty card set and propagates errors',
    () async {
      final empty = await storage.simulateFsrsWorkload(
        _request(search: 'deck:Missing', deckSize: 1, newLimit: 0)
          ..daysToSimulate = 2,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(
        empty.memorized.keys.toSet(),
        Set<int>.from(List.generate(30, (i) => i + 70)),
      );
      expect(empty.cost.values, everyElement(0));
      expect(empty.reviewCount.values, everyElement(0));
      expect(empty.memorized.values, everyElement(0));
      expect(empty.reviewlessEndMemorized, 0);

      await expectLater(
        storage.simulateFsrsWorkload(
          _request(search: 'deck:Missing', deckSize: 1, params: [1]),
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        ),
        throwsA(isA<InvalidModelValue>()),
      );
    },
  );

  test(
    'preserves collection memory-state preparation and propagates errors',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Simulation', config.id);
      await storage.addOrUpdateCard(
        _card(18, deck.id, CardQueue.review, memoryState: null, due: 0),
      );
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      storage.revlog.addRevlogEntry(_revlog(18, timing.nextDayAt - 86400));
      final request = _request(search: 'deck:Simulation', deckSize: 1)
        ..daysToSimulate = 2;

      final result = await storage.simulateFsrsReview(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(result.accumulatedKnowledgeAcquisition, hasLength(2));
      final updated = await storage.getCardsByIds([Int64(18)]);
      expect(updated.single.memoryState, isNotNull);
      await expectLater(
        storage.simulateFsrsReview(
          _request(search: 'deck:Simulation', deckSize: 1, params: [1]),
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        ),
        throwsA(isA<InvalidModelValue>()),
      );
    },
  );

  test('simulator preparation preserves collection undo history', () async {
    final config = _addConfig(storage);
    final deck = _addDeck(storage, 'Target', config.id);
    await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));
    var value = 0;
    await storage.runUndoableCollectionOperation(
      label: 'test operation',
      apply: () async => value = 1,
      undo: () async => value = 0,
      redo: () async => value = 1,
    );
    expect(storage.canUndoCollectionOperation, isTrue);

    await storage.fsrsSimulatorInputsForRequest(
      _request(search: 'deck:Target', newLimit: 0),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );

    expect(storage.canUndoCollectionOperation, isTrue);
    await storage.undoLastCollectionOperation();
    expect(value, 0);
    expect(storage.canUndoCollectionOperation, isFalse);
  });

  test('failed preparation leaves earlier cards unchanged', () async {
    final config = _addConfig(storage);
    final validDeck = _addDeck(storage, 'Valid', config.id);
    final invalidDeck = _addDeck(storage, 'Invalid', Int64(999));
    await storage.addOrUpdateCard(_card(1, validDeck.id, CardQueue.review));
    await storage.addOrUpdateCard(_card(2, invalidDeck.id, CardQueue.review));

    await expectLater(
      storage.fsrsSimulatorInputsForRequest(
        _request(search: 'cid:1,2', newLimit: 0),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      ),
      throwsStateError,
    );

    final unchanged = (await storage.getCard(Int64(1)))!;
    expect(unchanged.memoryState, isNull);
    expect(unchanged.desiredRetention, isNull);
    expect(unchanged.decay, isNull);
  });

  test('failed metadata batch writes no partial cards', () async {
    final config = _addConfig(storage);
    final deck = _addDeck(storage, 'Target', config.id);
    await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));
    await storage.addOrUpdateCard(_card(2, deck.id, CardQueue.review));
    await storage.executeBatch('''
      CREATE TRIGGER fail_second_fsrs_memory_write
      BEFORE UPDATE OF data ON cards WHEN OLD.id = 2
      BEGIN SELECT RAISE(ABORT, 'test failure'); END;
    ''');

    await expectLater(
      storage.fsrsSimulatorInputsForRequest(
        _request(search: 'deck:Target'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      ),
      throwsA(isA<SqliteException>()),
    );

    for (final cardId in [1, 2]) {
      final unchanged = (await storage.getCard(Int64(cardId)))!;
      expect(unchanged.memoryState, isNull);
      expect(unchanged.desiredRetention, isNull);
      expect(unchanged.decay, isNull);
    }
  });

  test('invalid optional search settings use Core defaults', () async {
    final config = _addConfig(storage);
    final deck = _addDeck(storage, 'Target', config.id);
    await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));
    await storage.executeBatch(
      "INSERT INTO config (key, val) VALUES ('loadBalancerEnabled', '{'); "
      "INSERT INTO config (key, val) VALUES ('normalize_note_text', '{'); "
      "INSERT INTO config (key, val) VALUES ('ignoreAccentsInSearch', '{'); "
      "INSERT INTO config (key, val) VALUES ('collapseTime', -1); "
      "INSERT INTO config (key, val) VALUES ('creationOffset', X'FF')",
    );

    final result = await storage.fsrsSimulatorInputsForRequest(
      _request(search: 'is:due'),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );

    expect(result.config.postScheduling, isNotNull);
  });

  test('malformed current deck IDs use the default deck', () async {
    final config = _addConfig(storage);
    final deck = _addDeck(storage, 'Default', config.id);
    await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));

    for (final invalidValue in ["X'FF'", "'not-an-id'", '7']) {
      await storage.executeBatch(
        "INSERT OR REPLACE INTO config (key, val) "
        "VALUES ('curDeck', $invalidValue)",
      );
      final result = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'deck:current'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(result.cards.map((card) => card.id.toInt()), [1]);
    }
  });

  test('non-JSON whitespace current deck IDs use the default deck', () async {
    final config = _addConfig(storage);
    final defaultDeck = _addDeck(storage, 'Default', config.id);
    final otherDeck = _addDeck(storage, 'Other', config.id);
    await storage.addOrUpdateCard(_card(1, defaultDeck.id, CardQueue.review));
    await storage.addOrUpdateCard(_card(2, otherDeck.id, CardQueue.review));
    await storage.executeBatch(
      "INSERT OR REPLACE INTO config (key, val) "
      "VALUES ('curDeck', CAST('\u00a0${otherDeck.id}' AS BLOB))",
    );

    final result = await storage.fsrsSimulatorInputsForRequest(
      _request(search: 'deck:current'),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );

    expect(result.cards.map((card) => card.id.toInt()), [1]);
  });

  test('BOM-prefixed current deck IDs use the default deck', () async {
    final config = _addConfig(storage);
    final defaultDeck = _addDeck(storage, 'Default', config.id);
    final otherDeck = _addDeck(storage, 'Other', config.id);
    await storage.addOrUpdateCard(_card(1, defaultDeck.id, CardQueue.review));
    await storage.addOrUpdateCard(_card(2, otherDeck.id, CardQueue.review));
    final cardIdHex = otherDeck.id
        .toInt()
        .toString()
        .codeUnits
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
    await storage.executeBatch(
      "INSERT OR REPLACE INTO config (key, val) "
      "VALUES ('curDeck', X'EFBBBF$cardIdHex')",
    );

    final result = await storage.fsrsSimulatorInputsForRequest(
      _request(search: 'deck:current'),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );

    expect(result.cards.map((card) => card.id.toInt()), [1]);
  });

  test(
    'decimal collapseTime uses Core default for learning due search',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      await storage.addOrUpdateCard(
        _card(1, deck.id, CardQueue.learn, due: _nowMillis ~/ 1000 + 300),
      );
      for (final jsonBlob in ["X'36302E30'", "X'2D30'"]) {
        await storage.executeBatch(
          "INSERT OR REPLACE INTO config (key, val) "
          "VALUES ('collapseTime', $jsonBlob)",
        );
        final result = await storage.fsrsSimulatorInputsForRequest(
          _request(search: 'is:due'),
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        );
        expect(result.cards.map((card) => card.id.toInt()), [1]);
      }
    },
  );

  test('text current deck IDs use the default deck', () async {
    final config = _addConfig(storage);
    final defaultDeck = _addDeck(storage, 'Default', config.id);
    final otherDeck = _addDeck(storage, 'Other', config.id);
    await storage.addOrUpdateCard(_card(1, defaultDeck.id, CardQueue.review));
    await storage.addOrUpdateCard(_card(2, otherDeck.id, CardQueue.review));
    await storage.executeBatch(
      "INSERT OR REPLACE INTO config (key, val) "
      "VALUES ('curDeck', '${otherDeck.id}')",
    );

    final result = await storage.fsrsSimulatorInputsForRequest(
      _request(search: 'deck:current'),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );

    expect(result.cards.map((card) => card.id.toInt()), [1]);
  });

  test(
    'BOM-prefixed load balancer setting uses default enabled value',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));
      for (final configValue in ["X'EFBBBF66616C7365'", "'false'"]) {
        await storage.executeBatch(
          "INSERT OR REPLACE INTO config (key, val) "
          "VALUES ('loadBalancerEnabled', $configValue)",
        );
        final result = await storage.fsrsSimulatorInputsForRequest(
          _request(search: 'deck:Target'),
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        );
        expect(result.config.postScheduling, isNotNull);
      }
    },
  );

  test('decimal rollover uses Core default for simulator timing', () async {
    await storage.executeBatch(
      "INSERT OR REPLACE INTO config (key, val) VALUES ('schedVer', X'32')",
    );
    final now = DateTime.utc(2023, 11, 16, 6);
    final defaultTiming = storage.timingTodayForNow(now: now);
    await storage.executeBatch(
      "INSERT OR REPLACE INTO config (key, val) "
      "VALUES ('rollover', X'31322E30')",
    );

    final timingWithDecimalRollover = storage.timingTodayForNow(now: now);

    expect(timingWithDecimalRollover.daysElapsed, defaultTiming.daysElapsed);
  });

  test('out-of-range current deck IDs use the default deck', () async {
    final config = _addConfig(storage);
    final defaultDeck = _addDeck(storage, 'Default', config.id);
    final otherDeck = _addDeck(storage, 'Other', config.id);
    final memoryState = FsrsMemoryState(stability: 5, difficulty: 4);
    await storage.addOrUpdateCard(
      _card(1, defaultDeck.id, CardQueue.review, memoryState: memoryState),
    );
    await storage.addOrUpdateCard(
      _card(2, otherDeck.id, CardQueue.review, memoryState: memoryState),
    );
    final wrappedDeckId =
        (BigInt.one << 64) + BigInt.from(otherDeck.id.toInt());
    await storage.executeBatch(
      "INSERT OR REPLACE INTO config (key, val) "
      "VALUES ('curDeck', CAST('$wrappedDeckId' AS BLOB))",
    );

    final result = await storage.fsrsSimulatorInputsForRequest(
      _request(search: 'deck:current'),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );

    expect(result.cards.map((card) => card.id.toInt()), [1]);
  });

  test(
    'retries a failed simulator metadata flush on the next request',
    () async {
      await storage.close();
      var failNextFlush = false;
      var flushFailures = 0;
      var flushCalls = 0;
      storage = await _open(
        flush: () {
          flushCalls++;
          if (!failNextFlush) return;
          failNextFlush = false;
          flushFailures++;
          throw StateError('injected flush failure');
        },
      );
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      storage.revlog.addRevlogEntry(_revlog(1, timing.nextDayAt - 86400));
      final flushesBeforeSimulator = flushCalls;
      failNextFlush = true;

      final request = _request(search: 'deck:Target');
      await expectLater(
        storage.fsrsSimulatorInputsForRequest(
          request,
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        ),
        throwsStateError,
      );
      expect((await storage.getCard(Int64(1)))!.memoryState, isNotNull);
      final retried = await storage.fsrsSimulatorInputsForRequest(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(retried.cards, hasLength(1));
      expect(flushFailures, 1);
      expect(flushCalls, flushesBeforeSimulator + 2);
    },
  );

  test('introduced offset observes newly persisted memory metadata', () async {
    final config = _addConfig(storage);
    final deck = _addDeck(storage, 'Target', config.id);
    final timing = storage.timingTodayForNow(
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );
    await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));
    storage.revlog.addRevlogEntry(_revlog(1, timing.nextDayAt - 86401));

    final result = await storage.fsrsSimulatorInputsForRequest(
      _request(search: 'prop:s>0 OR cid:1', newLimit: 1, deckSize: 1),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );

    expect(
      result.cards.where((card) => card.difficulty.isInfinite).single.due,
      1,
    );
  });

  test('snapshots mutable simulator requests before validation', () async {
    final config = _addConfig(storage);
    final deck = _addDeck(storage, 'Target', config.id);
    await storage.addOrUpdateCard(
      _card(
        1,
        deck.id,
        CardQueue.review,
        memoryState: FsrsMemoryState(stability: 5, difficulty: 4),
      ),
    );
    final request = _request(search: 'deck:Target');
    final wireParams = scheduler_proto.SimulateFsrsReviewRequest.fromBuffer(
      request.writeToBuffer(),
    ).params;
    final resultFuture = storage.fsrsSimulatorInputsForRequest(
      request,
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );
    request.params
      ..clear()
      ..add(1);

    final result = await resultFuture;

    expect(result.config.params, wireParams);
  });

  test('searches named note fields against matching note contents', () async {
    final config = _addConfig(storage);
    final deck = _addDeck(storage, 'Target', config.id);
    await _addSearchNotetype(storage, id: 50, name: 'Basic');
    await storage.executeBatch('''
      INSERT INTO notes VALUES (10, 'a', 50, 0, 0, '', 'apple', 'apple', 1);
      INSERT INTO notes VALUES (11, 'b', 50, 0, 0, '', 'orange', 'orange', 2);
    ''');
    await storage.addOrUpdateCard(_card(10, deck.id, CardQueue.review));
    await storage.addOrUpdateCard(_card(11, deck.id, CardQueue.review));

    final result = await storage.fsrsSimulatorInputsForRequest(
      _request(search: 'Front:apple'),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );

    expect(result.cards.map((card) => card.id.toInt()), [10]);
  });

  test(
    'respects disabled note-text normalization for field searches',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      await _addSearchNotetype(storage, id: 50, name: 'Basic');
      const decomposed = 'cafe\u0301';
      await storage.executeBatch('''
      INSERT INTO notes VALUES (10, 'a', 50, 0, 0, '', '$decomposed', '$decomposed', 1);
    ''');
      await storage.addOrUpdateCard(_card(10, deck.id, CardQueue.review));
      await storage.writeCollectionConfig('normalize_note_text', false);

      final result = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'Front:$decomposed'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(result.cards.map((card) => card.id.toInt()), [10]);
    },
  );

  test('simulator ignores the camel-case note normalization alias', () async {
    final config = _addConfig(storage);
    final deck = _addDeck(storage, 'Target', config.id);
    await _addSearchNotetype(storage, id: 50, name: 'Basic');
    const composed = 'café';
    const decomposed = 'cafe\u0301';
    await storage.executeBatch('''
      INSERT INTO notes VALUES (10, 'a', 50, 0, 0, '', '$composed', '$composed', 1);
    ''');
    await storage.addOrUpdateCard(_card(10, deck.id, CardQueue.review));
    await storage.writeCollectionConfig('normalizeNoteText', false);

    final result = await storage.fsrsSimulatorInputsForRequest(
      _request(search: 'Front:$decomposed'),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );

    expect(result.cards.map((card) => card.id.toInt()), [10]);
  });

  test(
    'duplicate and stripped-cloze searches use collection context',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      await _addSearchNotetype(storage, id: 50, name: 'Basic');
      await _addSearchNotetype(storage, id: 51, name: 'Cloze', cloze: true);
      final appleChecksum = fieldChecksum('apple');
      await storage.executeBatch('''
      INSERT INTO notes VALUES (10, 'a', 50, 0, 0, '', 'apple', 'apple', $appleChecksum);
      INSERT INTO notes VALUES (11, 'b', 50, 0, 0, '', 'apple', 'apple', $appleChecksum);
      INSERT INTO notes VALUES (12, 'c', 51, 0, 0, '', '{{c1::apple}}', '{{c1::apple}}', 1);
    ''');
      await storage.addOrUpdateCard(_card(10, deck.id, CardQueue.review));
      await storage.addOrUpdateCard(_card(11, deck.id, CardQueue.review));
      await storage.addOrUpdateCard(_card(12, deck.id, CardQueue.review));

      final duplicateResult = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'dupe:50,apple'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      final clozeResult = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'sc:apple'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(duplicateResult.cards.map((card) => card.id.toInt()), [10, 11]);
      expect(clozeResult.cards.map((card) => card.id.toInt()), [12]);
    },
  );

  test(
    'calculates and persists missing memory state and keeps SM-2 fallback',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id, retention: 0.91);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));
      await storage.addOrUpdateCard(_card(2, deck.id, CardQueue.review));
      storage.revlog.addRevlogEntry(_revlog(1, timing.nextDayAt - 86400));

      final result = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'deck:Target'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      final persisted = (await storage.getCard(Int64(1)))!;

      expect(persisted.memoryState, isNotNull);
      expect(persisted.desiredRetention, closeTo(0.91, 1e-6));
      expect(persisted.decay, closeTo(fsrsDecayFromParams(_params), 0.001));
      expect(result.cards, hasLength(2));
      expect(
        result.cards.firstWhere((card) => card.id == Int64(2)).difficulty,
        predicate<double>((value) => value.isFinite),
      );
    },
  );

  test(
    'validates request config before persisting missing card state',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));

      await expectLater(
        storage.fsrsSimulatorInputsForRequest(
          _request(search: 'deck:Target', params: [1, 2, 3]),
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        ),
        throwsA(isA<InvalidModelValue>()),
      );
      await expectLater(
        storage.fsrsSimulatorInputsForRequest(
          _request(search: 'deck:Target', easyDaysPercentages: [1]),
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        ),
        throwsFormatException,
      );
      final unchanged = (await storage.getCard(Int64(1)))!;
      expect(unchanged.memoryState, isNull);
      expect(unchanged.desiredRetention, isNull);
      expect(unchanged.decay, isNull);
    },
  );

  test(
    'skips cards when collection memory and SM-2 fallback are unusable',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));

      final result = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'deck:Target', newLimit: 0, historicalRetention: 1),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(result.cards, isEmpty);
      expect((await storage.getCard(Int64(1)))!.memoryState, isNull);
    },
  );

  test(
    'filters excluded cards and creates synthetic cards at introduced positions',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      await storage.addOrUpdateCard(
        _card(
          1,
          deck.id,
          CardQueue.review,
          memoryState: FsrsMemoryState(stability: 5, difficulty: 4),
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          2,
          deck.id,
          CardQueue.suspended,
          memoryState: FsrsMemoryState(stability: 5, difficulty: 4),
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          3,
          deck.id,
          CardQueue.previewRepeat,
          memoryState: FsrsMemoryState(stability: 5, difficulty: 4),
        ),
      );
      await storage.addOrUpdateCard(
        _card(4, deck.id, CardQueue.newCard, ctype: CardType.newCard),
      );
      await storage.addOrUpdateCard(
        _card(5, deck.id, CardQueue.suspended, ctype: CardType.newCard),
      );
      await storage.addOrUpdateCard(
        _card(6, deck.id, CardQueue.newCard, ctype: CardType.newCard),
      );
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      storage.revlog.addRevlogEntry(_revlog(4, timing.nextDayAt - 3600));
      storage.revlog.addRevlogEntry(_revlog(6, timing.nextDayAt - 1800));
      final request = _request(search: 'deck:Target', newLimit: 1, deckSize: 1);
      final result = await storage.fsrsSimulatorInputsForRequest(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(result.cards, hasLength(4));
      expect(
        result.cards
            .where((card) => card.difficulty.isInfinite)
            .map((card) => card.due),
        [1, 2, 3],
      );
      expect(result.config.learnLimit, 1);
      expect(result.config.deckSize, 4);
    },
  );

  test(
    'maps request profile and priority modes and conditionally adds callback',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      await storage.addOrUpdateCard(
        _card(
          1,
          deck.id,
          CardQueue.review,
          memoryState: FsrsMemoryState(stability: 5, difficulty: 4),
        ),
      );
      final request = _request(
        search: 'deck:Target',
        newLimit: 10,
        reviewOrder: config_proto
            .DeckConfig_Config_ReviewCardOrder
            .REVIEW_CARD_ORDER_EASE_ASCENDING,
      );

      final defaultLoadBalance = await storage.fsrsSimulatorInputsForRequest(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      final wireParams = scheduler_proto.SimulateFsrsReviewRequest.fromBuffer(
        request.writeToBuffer(),
      ).params;
      await storage.writeCollectionConfig('loadBalancerEnabled', false);
      final disabledLoadBalance = await storage.fsrsSimulatorInputsForRequest(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      await storage.writeCollectionConfig('loadBalancerEnabled', true);
      final loadBalanced = await storage.fsrsSimulatorInputsForRequest(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(defaultLoadBalance.config.learnSpan, request.daysToSimulate);
      expect(defaultLoadBalance.config.params, wireParams);
      expect(
        defaultLoadBalance.config.desiredRetention,
        closeTo(request.desiredRetention, 1e-6),
      );
      expect(defaultLoadBalance.config.reviewLimit, request.reviewLimit);
      expect(
        defaultLoadBalance.config.maxInterval,
        request.maxInterval.toDouble(),
      );
      expect(
        defaultLoadBalance.config.suspendAfterLapses,
        request.suspendAfterLapseCount,
      );
      final withoutLapseLimit = _request(search: 'deck:Target')
        ..clearSuspendAfterLapseCount();
      final defaultLapseLimit = await storage.fsrsSimulatorInputsForRequest(
        withoutLapseLimit,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(defaultLapseLimit.config.suspendAfterLapses, isNull);
      expect(defaultLoadBalance.config.newCardsIgnoreReviewLimit, isTrue);
      expect(
        defaultLoadBalance.config.reviewPriority,
        FsrsSimulatorReviewPriorityMode.easeAscending,
      );
      final precisionCard = FsrsSimulationCard(
        id: Int64(99),
        difficulty: 1.15,
        stability: 1,
        lastDate: 0,
        due: 0,
        interval: 1,
        lapses: 0,
      );
      expect(defaultLoadBalance.config.reviewPriorityFor(precisionCard), -115);
      final dayPriorityCard = FsrsSimulationCard(
        id: Int64(100),
        difficulty: 5,
        stability: 1,
        lastDate: 0,
        due: 0,
        interval: 5,
        lapses: 0,
      );
      final dayPriority = await storage.fsrsSimulatorInputsForRequest(
        _request(search: 'deck:Target'),
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(dayPriority.config.reviewPriorityFor(dayPriorityCard), 5);
      expect(defaultLoadBalance.config.postScheduling, isNotNull);
      expect(disabledLoadBalance.config.postScheduling, isNull);
      expect(loadBalanced.config.postScheduling, isNotNull);
      final balancedInterval = loadBalanced.config.postScheduling!.apply(
        interval: 10,
        maxInterval: 30,
        today: 1,
        dueCountPerDay: List<int>.filled(100, 2),
        fuzzSeed: BigInt.zero,
      );
      expect(balancedInterval, inInclusiveRange(1, 30));
      final f32BalancedInterval = loadBalanced.config.postScheduling!.apply(
        interval: 16777217,
        maxInterval: 20000000,
        today: 0,
        dueCountPerDay: const [],
        fuzzSeed: BigInt.zero,
      );
      expect(f32BalancedInterval, 17282980.0);
      final fractionalMaxInterval = loadBalanced.config.postScheduling!.apply(
        interval: 2,
        maxInterval: 1.99999999,
        today: 0,
        dueCountPerDay: const [0, 0, 0],
        fuzzSeed: BigInt.zero,
      );
      expect(fractionalMaxInterval, 2.0);
      expect(
        () => loadBalanced.config.postScheduling!.apply(
          interval: 5,
          maxInterval: 0,
          today: 0,
          dueCountPerDay: const [1],
          fuzzSeed: BigInt.zero,
        ),
        throwsArgumentError,
      );
      expect(
        () => storage.fsrsSimulatorInputsForRequest(
          _request(search: 'deck:Target', easyDaysPercentages: [1]),
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        ),
        throwsFormatException,
      );
      expect(() => parseEasyDaysPercentages([1, 1]), throwsFormatException);
      for (final (order, expected)
          in <
            (
              config_proto.DeckConfig_Config_ReviewCardOrder,
              FsrsSimulatorReviewPriorityMode?,
            )
          >[
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_DAY,
              FsrsSimulatorReviewPriorityMode.day,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_DAY_THEN_DECK,
              FsrsSimulatorReviewPriorityMode.dayThenDeck,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_DECK_THEN_DAY,
              FsrsSimulatorReviewPriorityMode.deckThenDay,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_INTERVALS_ASCENDING,
              FsrsSimulatorReviewPriorityMode.intervalsAscending,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_INTERVALS_DESCENDING,
              FsrsSimulatorReviewPriorityMode.intervalsDescending,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_EASE_ASCENDING,
              FsrsSimulatorReviewPriorityMode.easeAscending,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_EASE_DESCENDING,
              FsrsSimulatorReviewPriorityMode.easeDescending,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_RETRIEVABILITY_ASCENDING,
              FsrsSimulatorReviewPriorityMode.retrievabilityAscending,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_RETRIEVABILITY_DESCENDING,
              FsrsSimulatorReviewPriorityMode.retrievabilityDescending,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_RANDOM,
              FsrsSimulatorReviewPriorityMode.random,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_ADDED,
              null,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_REVERSE_ADDED,
              null,
            ),
            (
              config_proto
                  .DeckConfig_Config_ReviewCardOrder
                  .REVIEW_CARD_ORDER_RELATIVE_OVERDUENESS,
              null,
            ),
          ]) {
        final prioritized = await storage.fsrsSimulatorInputsForRequest(
          _request(search: 'deck:Target', reviewOrder: order),
          now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
        );
        expect(prioritized.config.reviewPriority, expected);
      }
      final unknownReviewOrder = _request(search: 'deck:Target')
        ..unknownFields.mergeVarintField(11, Int64(99));
      final unknownOrderResult = await storage.fsrsSimulatorInputsForRequest(
        unknownReviewOrder,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(unknownOrderResult.config.reviewPriority, isNull);
    },
  );

  test('ease ascending priority saturates after negation', () async {
    final config = _addConfig(storage);
    _addDeck(storage, 'Target', config.id);
    final result = await storage.fsrsSimulatorInputsForRequest(
      _request(
        search: 'deck:Target',
        reviewOrder: config_proto
            .DeckConfig_Config_ReviewCardOrder
            .REVIEW_CARD_ORDER_EASE_ASCENDING,
      ),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );
    final card = FsrsSimulationCard(
      id: Int64(1),
      difficulty: 30000000,
      stability: 1,
      lastDate: 0,
      due: 0,
      interval: 1,
      lapses: 0,
    );

    expect(result.config.reviewPriorityFor(card), -0x80000000);

    final retrievalCard = FsrsSimulationCard(
      id: Int64(2),
      difficulty: 1,
      stability: 1,
      lastDate: 0,
      due: 0,
      interval: 1,
      lapses: 0,
    );
    final ascendingResult = await storage.fsrsSimulatorInputsForRequest(
      _request(
        search: 'deck:Target',
        reviewOrder: config_proto
            .DeckConfig_Config_ReviewCardOrder
            .REVIEW_CARD_ORDER_RETRIEVABILITY_ASCENDING,
      ),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );
    final descendingResult = await storage.fsrsSimulatorInputsForRequest(
      _request(
        search: 'deck:Target',
        reviewOrder: config_proto
            .DeckConfig_Config_ReviewCardOrder
            .REVIEW_CARD_ORDER_RETRIEVABILITY_DESCENDING,
      ),
      now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
    );
    expect(
      ascendingResult.config.reviewPriorityFor(
        retrievalCard,
        retrievability: 0.9999999699,
      ),
      999,
    );
    expect(
      descendingResult.config.reviewPriorityFor(
        retrievalCard,
        retrievability: 0.9999999699,
      ),
      -999,
    );
  });
}

Future<CollectionSqliteStorage> _open({void Function()? flush}) async {
  final result = await CollectionSqliteStorage.open(
    driver: CollectionSqliteDriver(
      openDatabase: (_) => sqlite3.openInMemory(),
      flush: flush,
    ),
    location: ':memory:',
    nowMillis: () => _nowMillis,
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
    CREATE TABLE IF NOT EXISTS notetypes (
      id INTEGER PRIMARY KEY, name TEXT, mtime_secs INTEGER, usn INTEGER,
      config BLOB
    );
    CREATE TABLE IF NOT EXISTS fields (
      ntid INTEGER, ord INTEGER, name TEXT, config BLOB
    );
    CREATE TABLE IF NOT EXISTS templates (
      ntid INTEGER, ord INTEGER, name TEXT, mtime_secs INTEGER,
      usn INTEGER, config BLOB
    );
    CREATE TABLE IF NOT EXISTS notes (
      id INTEGER PRIMARY KEY, guid TEXT, mid INTEGER, mod INTEGER, usn INTEGER,
      tags TEXT, flds TEXT, sfld TEXT, csum INTEGER
    );
    INSERT OR IGNORE INTO col VALUES (1700000000, '{}');
  ''');
  return result;
}

Future<void> _addSearchNotetype(
  CollectionSqliteStorage storage, {
  required int id,
  required String name,
  bool cloze = false,
}) async {
  final notetypeConfig = protoNotetype.Notetype_Config(
    sortFieldIdx: 0,
    kind: cloze
        ? protoNotetype.Notetype_Config_Kind.KIND_CLOZE
        : protoNotetype.Notetype_Config_Kind.KIND_NORMAL,
  );
  final notetypeConfigHex = notetypeConfig
      .writeToBuffer()
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  final fieldConfigHex = protoNotetype.Notetype_Field_Config()
      .writeToBuffer()
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join();
  await storage.executeBatch('''
    INSERT INTO notetypes VALUES ($id, '$name', 0, 0, X'$notetypeConfigHex');
    INSERT INTO fields VALUES ($id, 0, 'Front', X'$fieldConfigHex');
  ''');
}

DeckConfig _addConfig(CollectionSqliteStorage storage) =>
    storage.deckConfigs.addDeckConfig(
      DeckConfig(
        name: 'Default',
        inner: config_proto.DeckConfig_Config(
          fsrsParams6: _params,
          desiredRetention: 0.91,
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
  FsrsMemoryState? memoryState,
  int due = 1,
}) => Card(
  id: Int64(id),
  noteId: Int64(id),
  deckId: deckId,
  ctype: ctype,
  queue: queue,
  due: due,
  interval: 5,
  easeFactorRaw: 2500,
  memoryState: memoryState,
);

RevlogEntry _revlog(int cardId, int secs) => RevlogEntry(
  id: RevlogId(Int64(secs * 1000)),
  cardId: Int64(cardId),
  buttonChosen: 3,
  interval: 5,
  lastInterval: 4,
  easeFactor: 2500,
  takenMillis: 1000,
  reviewKind: RevlogReviewKind.review,
);

scheduler_proto.SimulateFsrsReviewRequest _request({
  required String search,
  int newLimit = 5,
  int deckSize = 0,
  double historicalRetention = 0.82,
  List<double>? params,
  config_proto.DeckConfig_Config_ReviewCardOrder? reviewOrder,
  List<double>? easyDaysPercentages,
}) => scheduler_proto.SimulateFsrsReviewRequest(
  params: params ?? _params,
  deckSize: deckSize,
  daysToSimulate: 14,
  newLimit: newLimit,
  reviewLimit: 50,
  maxInterval: 500,
  search: search,
  newCardsIgnoreReviewLimit: true,
  easyDaysPercentages: easyDaysPercentages ?? List<double>.filled(7, 1),
  reviewOrder: reviewOrder,
  suspendAfterLapseCount: 8,
  historicalRetention: historicalRetention,
  desiredRetention: 0.88,
  learningStepCount: 2,
  relearningStepCount: 1,
);
