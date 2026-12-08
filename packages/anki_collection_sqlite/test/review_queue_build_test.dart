// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late CollectionSqliteStorage storage;
  final now = DateTime.fromMillisecondsSinceEpoch(1700100000000, isUtc: true);

  setUp(() async {
    storage = await CollectionSqliteStorage.open(
      driver: CollectionSqliteDriver(
        openDatabase: (_) => sqlite3.openInMemory(),
      ),
      location: ':memory:',
    );
    await storage.executeBatch('''
      CREATE TABLE col (crt INTEGER NOT NULL, conf TEXT NOT NULL);
      CREATE TABLE config (key TEXT PRIMARY KEY, usn INTEGER, mtime_secs INTEGER, val BLOB);
      CREATE TABLE cards (
        id INTEGER PRIMARY KEY, nid INTEGER, did INTEGER, ord INTEGER,
        mod INTEGER, usn INTEGER, type INTEGER, queue INTEGER, due INTEGER,
        ivl INTEGER, factor INTEGER, reps INTEGER, lapses INTEGER, left INTEGER,
        odue INTEGER, odid INTEGER, flags INTEGER, data TEXT
      );
      CREATE TABLE deck_config (
        id INTEGER PRIMARY KEY NOT NULL, name TEXT NOT NULL COLLATE NOCASE,
        mtime_secs INTEGER NOT NULL, usn INTEGER NOT NULL, config BLOB NOT NULL
      );
      CREATE TABLE decks (
        id INTEGER PRIMARY KEY NOT NULL, name TEXT NOT NULL COLLATE NOCASE,
        mtime_secs INTEGER NOT NULL, usn INTEGER NOT NULL, common BLOB NOT NULL,
        kind BLOB NOT NULL
      );
      INSERT INTO col VALUES (1700000000, '{}');
    ''');
  });

  tearDown(() async => storage.close());

  test(
    'assembles intraday and main queues with counts and sibling burial',
    () async {
      final timing = storage.timingTodayForNow(now: now);
      final root = await _deck(storage, 'Study');
      final child = await _deck(storage, 'Study::Child', buryReviews: true);
      await storage.addOrUpdateCard(
        _card(
          id: 1,
          noteId: 10,
          deckId: child.id,
          queue: CardQueue.learn,
          due: timing.now + 300,
          reps: 1,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 2,
          noteId: 10,
          deckId: child.id,
          queue: CardQueue.review,
          due: timing.daysElapsed,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 5,
          noteId: 13,
          deckId: child.id,
          queue: CardQueue.dayLearn,
          due: timing.daysElapsed,
          reps: 1,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 3,
          noteId: 11,
          deckId: root.id,
          queue: CardQueue.review,
          due: timing.daysElapsed,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 4,
          noteId: 12,
          deckId: root.id,
          queue: CardQueue.newCard,
          due: 1,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 6,
          noteId: 14,
          deckId: child.id,
          queue: CardQueue.newCard,
          due: 0,
        ),
      );

      final queue = await storage.buildReviewQueue(deckId: root.id, now: now);

      expect(queue.learning.entries.map((entry) => entry.id), [Int64(1)]);
      expect(queue.counts.learning, 2);
      expect(queue.counts.review, 1);
      expect(queue.counts.newCards, 2);
      expect(queue.main.map((entry) => entry.id), [
        Int64(3),
        Int64(4),
        Int64(5),
        Int64(6),
      ]);
    },
  );

  test('applies root daily limits before queue composition', () async {
    final timing = storage.timingTodayForNow(now: now);
    final config = storage.deckConfigs.addDeckConfig(
      DeckConfig(
        inner: config_proto.DeckConfig_Config(
          newPerDay: 1,
          reviewsPerDay: 1,
          newCardSortOrder: config_proto
              .DeckConfig_Config_NewCardSortOrder
              .NEW_CARD_SORT_ORDER_NO_SORT,
        ),
      ),
    );
    final root = storage.decks.addDeck(
      Deck(
        name: 'Limited',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: config.id)),
      ),
    );
    for (var i = 0; i < 2; i++) {
      await storage.addOrUpdateCard(
        _card(
          id: 10 + i,
          noteId: 20 + i,
          deckId: root.id,
          queue: CardQueue.review,
          due: timing.daysElapsed,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 30 + i,
          noteId: 40 + i,
          deckId: root.id,
          queue: CardQueue.newCard,
          due: i,
        ),
      );
    }

    final queue = await storage.buildReviewQueue(deckId: root.id, now: now);

    expect(queue.counts.review, 1);
    expect(queue.counts.newCards, 0);
    expect(queue.main.map((entry) => entry.id), [Int64(10)]);

    final parentConfig = storage.deckConfigs.addDeckConfig(
      DeckConfig(
        inner: config_proto.DeckConfig_Config(newPerDay: 0, reviewsPerDay: 0),
      ),
    );
    storage.decks.addDeck(
      Deck(
        name: 'Parent',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: parentConfig.id)),
      ),
    );
    final childConfig = storage.deckConfigs.addDeckConfig(
      DeckConfig(
        inner: config_proto.DeckConfig_Config(
          newPerDay: 10,
          reviewsPerDay: 10,
          newCardSortOrder: config_proto
              .DeckConfig_Config_NewCardSortOrder
              .NEW_CARD_SORT_ORDER_NO_SORT,
        ),
      ),
    );
    final child = storage.decks.addDeck(
      Deck(
        name: 'Parent::Child',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: childConfig.id)),
      ),
    );
    await storage.addOrUpdateCard(
      _card(
        id: 50,
        noteId: 60,
        deckId: child.id,
        queue: CardQueue.review,
        due: timing.daysElapsed,
      ),
    );
    await storage.writeCollectionConfig('applyAllParentLimits', true);

    final inherited = await storage.buildReviewQueue(
      deckId: child.id,
      now: now,
    );

    expect(inherited.counts.review, 0);
  });

  test(
    'new cards may ignore the review limit when the collection option is on',
    () async {
      final config = storage.deckConfigs.addDeckConfig(
        DeckConfig(
          inner: config_proto.DeckConfig_Config(
            newPerDay: 10,
            reviewsPerDay: 0,
          ),
        ),
      );
      final deck = storage.decks.addDeck(
        Deck(
          name: 'New cards past review limit',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: config.id)),
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 70,
          noteId: 80,
          deckId: deck.id,
          queue: CardQueue.newCard,
          due: 0,
        ),
      );

      expect(
        (await storage.buildReviewQueue(
          deckId: deck.id,
          now: now,
        )).counts.newCards,
        0,
      );
      await storage.writeCollectionConfig('newCardsIgnoreReviewLimit', true);
      expect(
        (await storage.buildReviewQueue(
          deckId: deck.id,
          now: now,
        )).counts.newCards,
        1,
      );
    },
  );

  test('returns an empty queue for an existing empty filtered deck', () async {
    final filtered = _filteredDeck(storage, 'Filtered', reschedule: true);

    final queue = await storage.buildReviewQueue(deckId: filtered.id, now: now);

    expect(queue.main, isEmpty);
    expect(queue.learning.entries, isEmpty);
    expect(queue.counts.newCards, 0);
    expect(queue.counts.review, 0);
    expect(queue.counts.learning, 0);
  });

  test(
    'gathers rescheduling filtered cards by stored queue and due position',
    () async {
      final timing = storage.timingTodayForNow(now: now);
      final filtered = _filteredDeck(storage, 'Filtered', reschedule: true);
      final home = await _deck(storage, 'Home');
      await storage.addOrUpdateCard(
        _card(
          id: 1,
          noteId: 11,
          deckId: filtered.id,
          queue: CardQueue.newCard,
          due: -100000,
          originalDeckId: home.id,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 2,
          noteId: 12,
          deckId: filtered.id,
          queue: CardQueue.learn,
          due: -99999,
          reps: 1,
          originalDeckId: home.id,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 3,
          noteId: 13,
          deckId: filtered.id,
          queue: CardQueue.dayLearn,
          due: -99998,
          originalDeckId: home.id,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 4,
          noteId: 14,
          deckId: filtered.id,
          queue: CardQueue.review,
          due: -99997,
          originalDeckId: home.id,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 5,
          noteId: 15,
          deckId: filtered.id,
          queue: CardQueue.review,
          due: timing.daysElapsed + 1,
          originalDeckId: home.id,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          id: 6,
          noteId: 16,
          deckId: home.id,
          queue: CardQueue.review,
          due: timing.daysElapsed,
        ),
      );

      final queue = await storage.buildReviewQueue(
        deckId: filtered.id,
        now: now,
      );

      expect(queue.learning.entries.map((entry) => entry.id), [Int64(2)]);
      expect(queue.main.map((entry) => entry.id), [
        Int64(4),
        Int64(1),
        Int64(3),
      ]);
      expect(queue.main.map((entry) => entry.id), isNot(contains(Int64(5))));
      expect(queue.main.map((entry) => entry.id), isNot(contains(Int64(6))));
      expect(queue.counts.newCards, 1);
      expect(queue.counts.review, 1);
      expect(queue.counts.learning, 2);
    },
  );

  test('counts non-rescheduling filtered cards as reviews', () async {
    final timing = storage.timingTodayForNow(now: now);
    final filtered = _filteredDeck(storage, 'Preview', reschedule: false);
    final home = await _deck(storage, 'Home');
    for (var i = 0; i < 3; i++) {
      await storage.addOrUpdateCard(
        _card(
          id: 20 + i,
          noteId: 30 + i,
          deckId: filtered.id,
          queue: CardQueue.review,
          due: -100000 + i,
          originalDeckId: home.id,
          cardType: i == 0 ? CardType.newCard : null,
        ),
      );
    }
    await storage.addOrUpdateCard(
      _card(
        id: 24,
        noteId: 34,
        deckId: filtered.id,
        queue: CardQueue.schedBuried,
        due: timing.daysElapsed,
        originalDeckId: home.id,
      ),
    );

    final queue = await storage.buildReviewQueue(deckId: filtered.id, now: now);

    expect(queue.main.map((entry) => entry.id), [
      Int64(20),
      Int64(21),
      Int64(22),
    ]);
    expect(queue.main.map((entry) => entry.kind), [
      MainQueueEntryKind.review,
      MainQueueEntryKind.review,
      MainQueueEntryKind.review,
    ]);
    expect(queue.counts.newCards, 0);
    expect(queue.counts.review, 3);
    expect(queue.counts.learning, 0);
    expect(queue.learning.entries, isEmpty);
  });

  test(
    'applies the original deck sibling-bury rules in filtered queues',
    () async {
      final filtered = _filteredDeck(storage, 'Filtered', reschedule: true);
      final home = await _deck(storage, 'Home', buryReviews: true);
      for (var i = 0; i < 2; i++) {
        await storage.addOrUpdateCard(
          _card(
            id: 40 + i,
            noteId: 50,
            deckId: filtered.id,
            queue: CardQueue.review,
            due: -100000 + i,
            originalDeckId: home.id,
          ),
        );
      }

      final queue = await storage.buildReviewQueue(
        deckId: filtered.id,
        now: now,
      );

      expect(queue.main.map((entry) => entry.id), [Int64(40)]);
      expect(queue.counts.review, 1);
    },
  );

  test(
    'applies normal parent limits to nested filtered decks when enabled',
    () async {
      final parentConfig = storage.deckConfigs.addDeckConfig(
        DeckConfig(
          inner: config_proto.DeckConfig_Config(newPerDay: 0, reviewsPerDay: 0),
        ),
      );
      storage.decks.addDeck(
        Deck(
          name: 'Parent',
          kind: NormalDeckKind(
            deck_proto.Deck_Normal(configId: parentConfig.id),
          ),
        ),
      );
      final filtered = _filteredDeck(
        storage,
        'Parent::Filtered',
        reschedule: true,
      );
      await storage.addOrUpdateCard(
        _card(
          id: 60,
          noteId: 70,
          deckId: filtered.id,
          queue: CardQueue.review,
          due: -100000,
        ),
      );
      await storage.writeCollectionConfig('applyAllParentLimits', true);

      final queue = await storage.buildReviewQueue(
        deckId: filtered.id,
        now: now,
      );

      expect(queue.main, isEmpty);
      expect(queue.counts.review, 0);
    },
  );

  test('reports a missing selected deck', () async {
    await expectLater(
      storage.buildReviewQueue(deckId: Int64(999), now: now),
      throwsA(isA<StateError>()),
    );
  });
}

Future<Deck> _deck(
  CollectionSqliteStorage storage,
  String name, {
  bool buryReviews = false,
}) async {
  final config = storage.deckConfigs.addDeckConfig(
    DeckConfig(inner: DeckConfig.defaults().inner..buryReviews = buryReviews),
  );
  return storage.decks.addDeck(
    Deck(
      name: name,
      kind: NormalDeckKind(deck_proto.Deck_Normal(configId: config.id)),
    ),
  );
}

Deck _filteredDeck(
  CollectionSqliteStorage storage,
  String name, {
  required bool reschedule,
}) => storage.decks.addDeck(
  Deck(
    name: name,
    kind: FilteredDeckKind(deck_proto.Deck_Filtered(reschedule: reschedule)),
  ),
);

Card _card({
  required int id,
  required int noteId,
  required Int64 deckId,
  required CardQueue queue,
  required int due,
  int reps = 0,
  Int64 originalDeckId = Int64.ZERO,
  CardType? cardType,
}) => Card(
  id: Int64(id),
  noteId: Int64(noteId),
  deckId: deckId,
  ctype:
      cardType ??
      (queue == CardQueue.newCard
          ? CardType.newCard
          : queue == CardQueue.dayLearn
          ? CardType.learn
          : CardType.review),
  queue: queue,
  due: due,
  reps: reps,
  originalDeckId: originalDeckId,
);
