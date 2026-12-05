// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as configProto;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deckProto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

final _parameters = List<double>.filled(21, 0.5);

void main() {
  late CollectionSqliteStorage storage;

  setUp(() async {
    storage = await CollectionSqliteStorage.open(
      driver: CollectionSqliteDriver(
        openDatabase: (_) => sqlite3.openInMemory(),
      ),
      location: ':memory:',
    );
    await storage.executeBatch('''
CREATE TABLE cards (id INTEGER PRIMARY KEY, did INTEGER, odid INTEGER DEFAULT 0);
CREATE TABLE col (crt INTEGER NOT NULL, conf TEXT NOT NULL);
INSERT INTO col VALUES (0, '{}');
CREATE TABLE config (
  key TEXT PRIMARY KEY, usn INTEGER, mtime_secs INTEGER, val BLOB
);
CREATE TABLE deck_config (
  id INTEGER PRIMARY KEY, name TEXT NOT NULL, mtime_secs INTEGER NOT NULL,
  usn INTEGER NOT NULL, config BLOB NOT NULL
);
CREATE TABLE decks (
  id INTEGER PRIMARY KEY, name TEXT NOT NULL, mtime_secs INTEGER NOT NULL,
  usn INTEGER NOT NULL, common BLOB NOT NULL, kind BLOB NOT NULL
);
CREATE TABLE revlog (
  id INTEGER PRIMARY KEY, cid INTEGER, usn INTEGER, ease INTEGER, ivl INTEGER,
  lastIvl INTEGER, factor INTEGER, time INTEGER, type INTEGER
);
''');
  });

  tearDown(() async => storage.close());

  test(
    'keeps search scoped histories and whole-collection deleted histories',
    () async {
      await storage.executeBatch(
        'INSERT INTO cards (id, did) VALUES (1, 1), (2, 2)',
      );
      _addHistory(storage, 1, [86400, 172800, 259200]);
      _addHistory(storage, 2, [90000, 180000, 270000]);
      _addHistory(storage, 99, [95000, 190000, 285000]);
      List<Object?> revlogSnapshot() => storage.revlog
          .getAllRevlogEntriesInCardOrder()
          .map(
            (entry) => [
              entry.id.value,
              entry.cardId,
              entry.usn,
              entry.buttonChosen,
              entry.interval,
              entry.lastInterval,
              entry.easeFactor,
              entry.takenMillis,
              entry.reviewKind,
            ],
          )
          .toList();
      final before = revlogSnapshot();
      final now = DateTime.fromMillisecondsSinceEpoch(400000000, isUtc: true);
      final timing = storage.timingTodayForNow(now: now);
      final expectedItems = computeFsrsTrainingItems(
        revlogsByCard: [
          storage.revlog
              .getAllRevlogEntriesInCardOrder()
              .where((entry) => entry.cardId == Int64(1))
              .toList(),
        ],
        nextDayAt: TimestampSecs(timing.nextDayAt),
        ignoreRevlogsBefore: Int64.ZERO,
      );
      final expectedMetrics = evaluateFsrsParametersLegacy(
        expectedItems.items,
        _parameters,
      );

      final filtered = await storage.evaluateFsrsParametersLegacy(
        search: 'cid:1',
        ignoreRevlogsBefore: Int64.ZERO,
        parameters: _parameters,
        now: now,
      );
      final wholeCollection = await storage.evaluateFsrsParametersLegacy(
        search: '',
        ignoreRevlogsBefore: Int64.ZERO,
        parameters: _parameters,
        now: now,
      );

      expect(filtered.reviewCount, 3);
      expect(filtered.metrics.logLoss, expectedMetrics.logLoss);
      expect(filtered.metrics.rmseBins, expectedMetrics.rmseBins);
      expect(wholeCollection.reviewCount, 9);
      expect(revlogSnapshot(), before);
      expect(storage.canUndoCollectionOperation, isFalse);
    },
  );

  test(
    'resolves deck:current from the collection current deck context',
    () async {
      final config = storage.deckConfigs.addDeckConfig(
        DeckConfig(
          name: 'Current search',
          inner: configProto.DeckConfig_Config(fsrsParams6: _parameters),
        ),
      );
      final selectedDeck = storage.decks.addDeck(
        Deck(
          name: 'Selected deck',
          kind: NormalDeckKind(deckProto.Deck_Normal(configId: config.id)),
        ),
      );
      final otherDeck = storage.decks.addDeck(
        Deck(
          name: 'Other deck',
          kind: NormalDeckKind(deckProto.Deck_Normal(configId: config.id)),
        ),
      );
      await storage.writeCollectionConfig('curDeck', selectedDeck.id.toInt());
      await storage.executeBatch('''
INSERT INTO cards (id, did) VALUES (${selectedDeck.id.toInt()}, ${selectedDeck.id.toInt()});
INSERT INTO cards (id, did) VALUES (${otherDeck.id.toInt()}, ${otherDeck.id.toInt()});
''');
      _addHistory(storage, selectedDeck.id.toInt(), [86400, 172800, 259200]);
      _addHistory(storage, otherDeck.id.toInt(), [90000, 180000, 270000]);

      final result = await storage.evaluateFsrsParametersLegacy(
        search: 'deck:current',
        ignoreRevlogsBefore: Int64.ZERO,
        parameters: _parameters,
        now: DateTime.fromMillisecondsSinceEpoch(400000000, isUtc: true),
      );

      expect(result.reviewCount, 3);
    },
  );

  test(
    'forwards timing and cutoff and reports fixed review count by chunks',
    () async {
      const reviewTotal = 514;
      const nextDayAt = 4000000;
      for (var index = 0; index < reviewTotal; index++) {
        storage.revlog.addRevlogEntry(
          RevlogEntry(
            id: RevlogId(
              Int64((nextDayAt - (reviewTotal - index) * 86400) * 1000),
            ),
            cardId: Int64(1),
            usn: 0,
            buttonChosen: index % 4 + 1,
            interval: 1,
            lastInterval: 1,
            easeFactor: 2500,
            takenMillis: 0,
            reviewKind: index == 0
                ? RevlogReviewKind.learning
                : RevlogReviewKind.review,
          ),
        );
      }
      final progress = <FsrsTrainingProgress>[];
      final now = DateTime.fromMillisecondsSinceEpoch(
        (nextDayAt - 100) * 1000,
        isUtc: true,
      );
      final expectedTiming = storage.timingTodayForNow(now: now);
      final cutoff = Int64((nextDayAt - reviewTotal * 86400) * 1000);
      final expectedItems = computeFsrsTrainingItems(
        revlogsByCard: [storage.revlog.getAllRevlogEntriesInCardOrder()],
        nextDayAt: TimestampSecs(expectedTiming.nextDayAt),
        ignoreRevlogsBefore: cutoff,
      );
      final expectedMetrics = evaluateFsrsParametersLegacy(
        expectedItems.items,
        _parameters,
      );

      final result = await storage.evaluateFsrsParametersLegacy(
        search: null,
        ignoreRevlogsBefore: cutoff,
        parameters: _parameters,
        now: now,
        onProgress: (value) {
          progress.add(value);
          return true;
        },
      );

      expect(result.reviewCount, reviewTotal);
      expect(result.metrics.logLoss, expectedMetrics.logLoss);
      expect(result.metrics.rmseBins, expectedMetrics.rmseBins);
      expect(
        progress.map((value) => (value.current, value.total, value.reviews)),
        [(512, 513, reviewTotal), (513, 513, reviewTotal)],
      );
      expect(result.metrics.logLoss.isFinite, isTrue);
      expect(expectedTiming.nextDayAt, greaterThan(nextDayAt));
    },
  );

  test('cancels only after publishing the completed first chunk', () async {
    for (var index = 0; index < 514; index++) {
      final seconds = 1000000 + index * 86400;
      storage.revlog.addRevlogEntry(
        RevlogEntry(
          id: RevlogId(Int64(seconds * 1000)),
          cardId: Int64(1),
          usn: 0,
          buttonChosen: index % 4 + 1,
          interval: 1,
          lastInterval: 1,
          easeFactor: 2500,
          takenMillis: 0,
          reviewKind: index == 0
              ? RevlogReviewKind.learning
              : RevlogReviewKind.review,
        ),
      );
    }
    final progress = <FsrsTrainingProgress>[];

    await expectLater(
      storage.evaluateFsrsParametersLegacy(
        search: null,
        ignoreRevlogsBefore: Int64.ZERO,
        parameters: _parameters,
        now: DateTime.fromMillisecondsSinceEpoch(
          1000000000 * 1000,
          isUtc: true,
        ),
        onProgress: (value) {
          progress.add(value);
          return false;
        },
      ),
      throwsA(isA<FsrsTrainingInterrupted>()),
    );
    expect(progress, hasLength(1));
    expect(progress.single.current, 512);
    expect(progress.single.reviews, 514);
  });

  test(
    'rejects a cutoff that removes the learning anchor and empty history',
    () async {
      await expectLater(
        storage.evaluateFsrsParametersLegacy(
          search: null,
          ignoreRevlogsBefore: Int64.ZERO,
          parameters: _parameters,
          now: DateTime.fromMillisecondsSinceEpoch(1000000, isUtc: true),
        ),
        throwsA(isA<FsrsEvaluationNotEnoughData>()),
      );
      _addHistory(storage, 1, [86400, 172800, 259200]);

      await expectLater(
        storage.evaluateFsrsParametersLegacy(
          search: null,
          ignoreRevlogsBefore: Int64(86400001),
          parameters: _parameters,
          now: DateTime.fromMillisecondsSinceEpoch(400000000, isUtc: true),
        ),
        throwsA(isA<FsrsEvaluationNotEnoughData>()),
      );
    },
  );
}

void _addHistory(
  CollectionSqliteStorage storage,
  int cardId,
  List<int> timestamps,
) {
  for (var index = 0; index < timestamps.length; index++) {
    final seconds = timestamps[index];
    storage.revlog.addRevlogEntry(
      RevlogEntry(
        id: RevlogId(Int64(seconds * 1000)),
        cardId: Int64(cardId),
        usn: 0,
        buttonChosen: index + 1,
        interval: 1,
        lastInterval: 1,
        easeFactor: 2500,
        takenMillis: 0,
        reviewKind: index == 0
            ? RevlogReviewKind.learning
            : RevlogReviewKind.review,
      ),
    );
  }
}
