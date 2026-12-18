// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late Directory directory;
  late String path;
  late CollectionSqliteStorage storage;
  late Database database;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('anki-deck-undo-');
    path = '${directory.path}/collection.anki2';
    storage = await _open(path, (opened) => database = opened);
    await storage.executeBatch('''
      CREATE TABLE col (mod INTEGER NOT NULL);
      CREATE TABLE config (
        KEY TEXT NOT NULL PRIMARY KEY,
        usn INTEGER NOT NULL,
        mtime_secs INTEGER NOT NULL,
        val BLOB NOT NULL
      ) WITHOUT ROWID;
      CREATE TABLE decks (id INTEGER PRIMARY KEY, name TEXT, mtime_secs INTEGER, usn INTEGER, common BLOB, kind BLOB);
      CREATE TABLE deck_config (id INTEGER PRIMARY KEY, name TEXT, mtime_secs INTEGER, usn INTEGER, config BLOB);
      CREATE TABLE cards (id INTEGER PRIMARY KEY, nid INTEGER, did INTEGER, ord INTEGER, mod INTEGER, usn INTEGER, type INTEGER, queue INTEGER, due INTEGER, ivl REAL, factor INTEGER, reps INTEGER, lapses INTEGER, left INTEGER, odue INTEGER, odid INTEGER, flags INTEGER, data TEXT);
      CREATE TABLE notes (id INTEGER PRIMARY KEY, guid TEXT, mid INTEGER, mod INTEGER, usn INTEGER, tags TEXT, flds TEXT, sfld TEXT, csum INTEGER, flags INTEGER DEFAULT 0, data TEXT DEFAULT '');
      CREATE TABLE revlog (id INTEGER PRIMARY KEY, cid INTEGER, usn INTEGER, ease INTEGER, ivl INTEGER, lastIvl INTEGER, factor INTEGER, time INTEGER, type INTEGER);
      CREATE TABLE graves (usn INTEGER, oid INTEGER, type INTEGER, UNIQUE(oid, type));
    ''');
    database.execute('INSERT INTO col VALUES (123)');
    database.execute(
      'INSERT INTO config (KEY, usn, mtime_secs, val) VALUES (?, ?, ?, ?)',
      ['curDeck', 17, 23, Uint8List.fromList(utf8.encode('1'))],
    );

    database.execute(
      '''
      INSERT INTO decks (id, name, mtime_secs, usn, common, kind)
      VALUES (1, 'Default', 0, 0, ?, ?)
      ''',
      [
        Deck.newNormal().common.writeToBuffer(),
        deck_proto.Deck_KindContainer(
          normal: deck_proto.Deck_Normal(configId: Int64.ONE),
        ).writeToBuffer(),
      ],
    );
  });

  tearDown(() async {
    await storage.close();
    await directory.delete(recursive: true);
  });

  test(
    'parent deletion inverse restores rated subtree exactly and survives redo reopen',
    () async {
      final parent = await _addDeck(storage, 'Project');
      final child = await _addDeck(storage, 'Project::Child');
      final sibling = await _addDeck(storage, 'Keep');
      database.execute(
        'UPDATE config SET usn = ?, mtime_secs = ?, val = ? WHERE KEY = ?',
        [
          19,
          25,
          Uint8List.fromList(utf8.encode(parent.id.toString())),
          'curDeck',
        ],
      );
      for (final (deckId, label) in [
        (parent.id, 'parent'),
        (child.id, 'child'),
        (sibling.id, 'sibling'),
      ]) {
        database.execute(
          'INSERT INTO config (KEY, usn, mtime_secs, val) VALUES (?, ?, ?, ?)',
          [
            '_deck_${deckId}_test',
            20 + deckId.toInt(),
            30 + deckId.toInt(),
            Uint8List.fromList(utf8.encode(label)),
          ],
        );
      }
      _addNote(database, 10);
      _addNote(database, 11);
      _addNote(database, 12);
      await _addRatedCard(storage, id: 100, noteId: 10, deckId: parent.id);
      await _addRatedCard(storage, id: 101, noteId: 11, deckId: child.id);
      await _addRatedCard(storage, id: 102, noteId: 12, deckId: sibling.id);
      database.execute(
        'INSERT INTO revlog VALUES (900, 100, 0, 3, 20, 10, 2500, 850, 1)',
      );
      database.execute(
        'INSERT INTO revlog VALUES (901, 101, 0, 4, 25, 15, 2500, 900, 1)',
      );
      database.execute(
        'INSERT INTO revlog VALUES (902, 102, 0, 3, 18, 9, 2500, 700, 1)',
      );
      expect(storage.currentDeckId, parent.id);
      final before = await _snapshot(database);

      await storage.removeDeckAndChildren(parent.id);
      final afterDelete = await _snapshot(database);
      expect(afterDelete, isNot(before));
      expect(storage.currentDeckId, Int64.ONE);
      for (final deckId in [parent.id, child.id]) {
        expect(
          database.select('SELECT KEY FROM config WHERE KEY = ?', [
            '_deck_${deckId}_test',
          ]),
          isEmpty,
        );
      }
      expect(
        database.select('SELECT KEY FROM config WHERE KEY = ?', [
          '_deck_${sibling.id}_test',
        ]),
        hasLength(1),
      );
      expect(storage.hasDeckDeletionGrave(parent.id), isTrue);
      expect(storage.hasDeckDeletionGrave(child.id), isTrue);

      await storage.undoLastCollectionOperation();
      expect(
        await _snapshot(database),
        before,
        reason:
            'undo must restore every deck, rated card, note, revlog, and grave row',
      );

      await storage.redoLastCollectionOperation();
      final afterRedo = await _snapshot(database);
      final deletedCurDeck = _configRow(afterDelete, 'curDeck');
      final redoneCurDeck = _configRow(afterRedo, 'curDeck');
      final deletedMtime = deletedCurDeck[2] as int;
      final redoneMtime = redoneCurDeck[2] as int;
      expect(redoneMtime, greaterThanOrEqualTo(deletedMtime));
      expect(
        _withoutCurDeckMtime(afterRedo),
        _withoutCurDeckMtime(afterDelete),
      );

      await storage.close();
      storage = await _open(path, (opened) => database = opened);
      expect(
        await _snapshot(database),
        afterRedo,
        reason:
            'the redone deletion must remain committed after closing and reopening SQLite',
      );
    },
  );
}

Future<CollectionSqliteStorage> _open(
  String path,
  void Function(Database database) onOpen,
) => CollectionSqliteStorage.open(
  driver: CollectionSqliteDriver(
    openDatabase: (location) {
      final database = sqlite3.open(location);
      onOpen(database);
      return database;
    },
  ),
  location: path,
);

Future<Deck> _addDeck(CollectionSqliteStorage storage, String name) async {
  final initial = Deck.newNormal();
  return storage.decks.addDeck(
    Deck(kind: initial.kind, common: initial.common, name: name),
  );
}

void _addNote(Database database, int id) {
  database.execute(
    '''
    INSERT INTO notes (id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data)
    VALUES (?, ?, 1, 1, 0, '', 'front', 'front', 1, ?, ?)
    ''',
    [id, 'note-$id', id + 1, 'opaque legacy note data $id'],
  );
}

Future<void> _addRatedCard(
  CollectionSqliteStorage storage, {
  required int id,
  required int noteId,
  required Int64 deckId,
}) async {
  await storage.addOrUpdateCard(
    Card(
      id: Int64(id),
      noteId: Int64(noteId),
      deckId: deckId,
      ctype: CardType.review,
      queue: CardQueue.review,
      due: 100 + id,
      interval: 20,
      easeFactorRaw: 2500,
      reps: 4,
      lapses: 1,
    ),
  );
}

Future<List<List<Object?>>> _snapshot(Database database) async {
  const queries = <String, String>{
    'decks': 'SELECT * FROM decks ORDER BY id',
    'cards': 'SELECT * FROM cards ORDER BY id',
    'notes': 'SELECT * FROM notes ORDER BY id',
    'revlog': 'SELECT * FROM revlog ORDER BY id',
    'graves': 'SELECT * FROM graves ORDER BY oid, type, usn',
    'config': 'SELECT KEY, usn, mtime_secs, val FROM config ORDER BY KEY',
    'col': 'SELECT mod FROM col',
  };
  final result = <List<Object?>>[];
  for (final entry in queries.entries) {
    result.add([entry.key]);
    for (final row in database.select(entry.value)) {
      result.add(row.values.map(_normalizeSqliteValue).toList());
    }
  }
  return result;
}

List<Object?> _configRow(List<List<Object?>> snapshot, String key) =>
    snapshot.singleWhere((row) => row.length == 4 && row.first == key);

List<List<Object?>> _withoutCurDeckMtime(List<List<Object?>> snapshot) =>
    snapshot
        .map(
          (row) => row.length == 4 && row.first == 'curDeck'
              ? [row[0], row[1], null, row[3]]
              : row,
        )
        .toList();

Object? _normalizeSqliteValue(Object? value) {
  if (value is Uint8List) return value.toList(growable: false);
  if (value is List<int>) return value.toList(growable: false);
  return value;
}
