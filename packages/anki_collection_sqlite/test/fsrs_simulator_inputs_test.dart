// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    as scheduler_proto;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config_proto;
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
    'searches only matching cards and orders matching revlogs by card and ID',
    () async {
      final config = _addConfig(storage);
      final deck = _addDeck(storage, 'Target', config.id);
      final other = _addDeck(storage, 'Other', config.id);
      await storage.addOrUpdateCard(_card(20, deck.id, CardQueue.review));
      await storage.addOrUpdateCard(_card(10, deck.id, CardQueue.review));
      await storage.addOrUpdateCard(_card(30, other.id, CardQueue.review));
      for (final (id, secs) in [(20, 20), (10, 30), (10, 10), (30, 5)]) {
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

      final noLoadBalance = await storage.fsrsSimulatorInputsForRequest(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      await storage.writeCollectionConfig('loadBalancerEnabled', true);
      final loadBalanced = await storage.fsrsSimulatorInputsForRequest(
        request,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );

      expect(noLoadBalance.config.learnSpan, request.daysToSimulate);
      expect(noLoadBalance.config.params, _params);
      expect(
        noLoadBalance.config.desiredRetention,
        closeTo(request.desiredRetention, 1e-6),
      );
      expect(noLoadBalance.config.reviewLimit, request.reviewLimit);
      expect(noLoadBalance.config.maxInterval, request.maxInterval.toDouble());
      expect(
        noLoadBalance.config.suspendAfterLapses,
        request.suspendAfterLapseCount,
      );
      final withoutLapseLimit = _request(search: 'deck:Target')
        ..clearSuspendAfterLapseCount();
      final defaultLapseLimit = await storage.fsrsSimulatorInputsForRequest(
        withoutLapseLimit,
        now: DateTime.fromMillisecondsSinceEpoch(_nowMillis),
      );
      expect(defaultLapseLimit.config.suspendAfterLapses, isNull);
      expect(noLoadBalance.config.newCardsIgnoreReviewLimit, isTrue);
      expect(
        noLoadBalance.config.reviewPriority,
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
      expect(noLoadBalance.config.reviewPriorityFor(precisionCard), -115);
      expect(noLoadBalance.config.postScheduling, isNull);
      expect(loadBalanced.config.postScheduling, isNotNull);
      final balancedInterval = loadBalanced.config.postScheduling!.apply(
        interval: 10,
        maxInterval: 30,
        today: 1,
        dueCountPerDay: List<int>.filled(100, 2),
        fuzzSeed: BigInt.zero,
      );
      expect(balancedInterval, inInclusiveRange(1, 30));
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
    },
  );
}

Future<CollectionSqliteStorage> _open() async {
  final result = await CollectionSqliteStorage.open(
    driver: CollectionSqliteDriver(openDatabase: (_) => sqlite3.openInMemory()),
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
    INSERT OR IGNORE INTO col VALUES (1700000000, '{}');
  ''');
  return result;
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
}) => Card(
  id: Int64(id),
  noteId: Int64(id),
  deckId: deckId,
  ctype: ctype,
  queue: queue,
  due: 1,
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
