// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deckProto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as configProto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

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
      CREATE TABLE revlog (
        id INTEGER PRIMARY KEY, cid INTEGER NOT NULL, usn INTEGER NOT NULL,
        ease INTEGER NOT NULL, ivl INTEGER NOT NULL, lastIvl INTEGER NOT NULL,
        factor INTEGER NOT NULL, time INTEGER NOT NULL, type INTEGER NOT NULL
      );
      INSERT INTO col VALUES (1700000000, '{}');
    ''');
  });

  tearDown(() async => storage.close());

  test(
    'counts matching non-New cards with Core cutoff and review-kind rules',
    () async {
      final config = storage.deckConfigs.addDeckConfig(
        DeckConfig(name: 'Cutoff', inner: DeckConfig.defaults().inner),
      );
      final deck = storage.decks.addDeck(
        Deck(
          name: 'Study',
          kind: NormalDeckKind(deckProto.Deck_Normal(configId: config.id)),
        ),
      );
      for (final (id, queue) in [
        (1, CardQueue.review),
        (2, CardQueue.review),
        (3, CardQueue.review),
        (4, CardQueue.newCard),
        (5, CardQueue.suspended),
      ]) {
        await storage.addOrUpdateCard(
          Card(
            id: Int64(id),
            noteId: Int64(id + 10),
            deckId: deck.id,
            ctype: queue == CardQueue.newCard
                ? CardType.newCard
                : CardType.review,
            queue: queue,
            due: 1,
          ),
        );
      }
      for (final entry in [
        _revlog(1, 1577836800001, RevlogReviewKind.learning),
        _revlog(1, 1577836800005, RevlogReviewKind.learning),
        _revlog(2, 1577836799999, RevlogReviewKind.learning),
        _revlog(3, 1577836800002, RevlogReviewKind.review),
        _revlog(4, 1577836800003, RevlogReviewKind.learning),
        _revlog(5, 1577836800004, RevlogReviewKind.learning),
      ]) {
        storage.revlog.addRevlogEntry(entry);
      }

      final result = await storage.ignoredBeforeCardCountForDeck(
        deck.id,
        '2020-01-01',
      );
      expect(result, (BigInt.one, BigInt.from(3)));

      final customSearch = await storage.ignoredBeforeCardCountForDeck(
        deck.id,
        '2020-01-01',
        search: 'cid:2',
      );
      expect(customSearch, (BigInt.zero, BigInt.one));
    },
  );

  test('saves selected preset cutoff with undo and redo', () async {
    final selected = storage.deckConfigs.addDeckConfig(
      DeckConfig(name: 'Selected', inner: DeckConfig.defaults().inner),
    );
    final sibling = storage.deckConfigs.addDeckConfig(
      DeckConfig(name: 'Sibling', inner: DeckConfig.defaults().inner),
    );
    final deck = storage.decks.addDeck(
      Deck(
        name: 'Selected deck',
        kind: NormalDeckKind(deckProto.Deck_Normal(configId: selected.id)),
      ),
    );

    await storage.updateDeckOptions(
      deck.id,
      newPerDay: 20,
      reviewsPerDay: 200,
      questionActionCode: 0,
      answerActionCode: 0,
      secondsToShowQuestion: 0,
      secondsToShowAnswer: 0,
      waitForAudio: true,
      ignoreRevlogsBeforeDate: '2020-01-01',
    );
    expect(
      storage.deckConfigs
          .getDeckConfig(selected.id)!
          .inner
          .ignoreRevlogsBeforeDate,
      '2020-01-01',
    );
    expect(
      storage.deckConfigs
          .getDeckConfig(sibling.id)!
          .inner
          .ignoreRevlogsBeforeDate,
      '',
    );

    await storage.undoLastCollectionOperation();
    expect(
      storage.deckConfigs
          .getDeckConfig(selected.id)!
          .inner
          .ignoreRevlogsBeforeDate,
      '',
    );
    await storage.redoLastCollectionOperation();
    expect(
      storage.deckConfigs
          .getDeckConfig(selected.id)!
          .inner
          .ignoreRevlogsBeforeDate,
      '2020-01-01',
    );
  });
}

RevlogEntry _revlog(int cardId, int id, RevlogReviewKind kind) => RevlogEntry(
  id: RevlogId(Int64(id)),
  cardId: Int64(cardId),
  reviewKind: kind,
  buttonChosen: 3,
);
