// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as proto;
import 'package:anki_backend_protocol/anki/import_export.pbenum.dart'
    as import_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late CollectionSqliteStorage storage;
  late Database database;
  var flushFails = false;
  var nowMillis = 9007199254740993;

  setUp(() async {
    flushFails = false;
    nowMillis = 9007199254740993;
    storage = await CollectionSqliteStorage.open(
      driver: CollectionSqliteDriver(
        openDatabase: (_) => database = sqlite3.openInMemory(),
        flush: () {
          if (flushFails) throw StateError('driver flush failed');
        },
      ),
      location: ':memory:',
      nowMillis: () => nowMillis,
    );
    database.execute('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY, guid TEXT, mid INTEGER, mod INTEGER,
        usn INTEGER, tags TEXT, flds TEXT, sfld TEXT, csum INTEGER,
        flags INTEGER DEFAULT 0, data TEXT DEFAULT ''
      );
      CREATE TABLE col (mod INTEGER NOT NULL);
      CREATE TABLE cards (
        id INTEGER PRIMARY KEY, nid INTEGER, did INTEGER, ord INTEGER,
        mod INTEGER, usn INTEGER, type INTEGER, queue INTEGER, due INTEGER,
        ivl REAL, factor INTEGER, reps INTEGER, lapses INTEGER, left INTEGER,
        odue INTEGER, odid INTEGER, flags INTEGER, data TEXT
      );
      CREATE TABLE notetypes (
        id INTEGER PRIMARY KEY, name TEXT, mtime_secs INTEGER, usn INTEGER,
        config BLOB
      );
      CREATE TABLE fields (
        ntid INTEGER, ord INTEGER, name TEXT, config BLOB,
        PRIMARY KEY (ntid, ord)
      );
      CREATE TABLE templates (
        ntid INTEGER, ord INTEGER, name TEXT, mtime_secs INTEGER, usn INTEGER,
        config BLOB, PRIMARY KEY (ntid, ord)
      );
      CREATE TABLE config (
        key TEXT PRIMARY KEY, usn INTEGER, mtime_secs INTEGER, val BLOB
      );
      CREATE TABLE tags (
        tag TEXT PRIMARY KEY COLLATE unicase, usn INTEGER, collapsed INTEGER
      );
      CREATE TABLE decks (
        id INTEGER PRIMARY KEY, name TEXT, mtime_secs INTEGER, usn INTEGER,
        common BLOB, kind BLOB
      );
      CREATE TABLE deck_config (
        id INTEGER PRIMARY KEY, name TEXT, mtime_secs INTEGER, usn INTEGER,
        config BLOB
      );
    ''');
    database.execute('INSERT INTO col VALUES (500)');
    await _saveNotetype(database, _normalNotetype());
    await _saveNotetype(database, _normalNotetype(id: Int64(10), cloze: true));
    database.execute('INSERT INTO config VALUES (?, 0, 1, ?)', [
      'normalize_note_text',
      utf8.encode('true'),
    ]);
    database.execute('INSERT INTO config VALUES (?, 0, 1, ?)', [
      'nextPos',
      utf8.encode('1'),
    ]);
    _saveDeck(database, id: Int64.ONE, name: 'Default');
    _saveDeck(database, id: Int64(9007199254740995), name: 'Custom');
  });

  tearDown(() async => storage.close());

  test(
    'fixed-clock replacement does not acquire orphan review history',
    () async {
      database.execute('CREATE TABLE revlog(cid INTEGER)');
      database.execute('INSERT INTO revlog VALUES(?)', [nowMillis]);
      final id = await storage.addCard(
        Card.newCard(
          noteId: Int64.ONE,
          templateIdx: 0,
          deckId: Int64.ONE,
          due: 1,
        ),
      );
      expect(id, Int64(nowMillis + 1));
      expect(
        database.select(
          'SELECT * FROM cards JOIN revlog ON revlog.cid=cards.id',
        ),
        isEmpty,
      );
    },
  );

  test(
    'checksum query returns only the matching type and first field',
    () async {
      final added = await storage.addNoteToDeck(
        _newNote(fields: ['checksum match', 'back']),
        Int64.ONE,
      );
      final checksum = added.note.checksum!;

      final matches = storage.getNoteFieldsByChecksum(
        added.note.notetypeId,
        checksum,
      );
      expect(matches, hasLength(1));
      expect(matches.single.noteId, added.note.id);
      expect(matches.single.firstField, 'checksum match');
      expect(storage.getNoteFieldsByChecksum(Int64(10), checksum), isEmpty);
      expect(
        storage.getNoteFieldsByChecksum(added.note.notetypeId, checksum ^ 1),
        isEmpty,
      );
    },
  );

  test(
    'CSV import applies duplicate policy inside one collection transaction',
    () async {
      final result = await storage.importNotesAtomically(
        [
          _newNote(
            guid: 'without-guid-1',
            fields: ['same front', 'first answer'],
          ),
          _newNote(
            guid: 'without-guid-2',
            fields: ['same front', 'later answer'],
          ),
        ],
        deckId: Int64.ONE,
        dupeResolution: import_proto.CsvMetadata_DupeResolution.PRESERVE,
        guidValuesToMatch: const {},
      );

      expect(result.added, 1);
      expect(result.updated, 0);
      expect(result.preserved, 1);
      expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 1);
      expect(await storage.queryInt('SELECT COUNT(*) FROM cards'), 2);
      final noteId = (await storage.getAllNoteIds()).single;
      expect((await storage.getNote(noteId))!.fields, [
        'same front',
        'first answer',
      ]);
    },
  );

  test('concurrent CSV imports cannot restore a committed note ID', () async {
    final note = _newNote(fields: ['one front', 'one back']);
    final firstImport = storage.importNotesAtomically([
      note,
    ], deckId: Int64.ONE);
    final secondImport = storage.importNotesAtomically([
      note,
    ], deckId: Int64.ONE);

    final result = await firstImport;
    final committedId = note.id;
    expect(result.added, 1);
    expect(committedId, isNot(Int64.ZERO));
    await expectLater(secondImport, throwsStateError);

    expect(note.id, committedId);
    expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 1);
    expect(await storage.queryInt('SELECT COUNT(*) FROM cards'), 2);
  });

  test(
    'CSV import resolves repeated GUIDs within a preserving batch',
    () async {
      final result = await storage.importNotesAtomically(
        [
          _newNote(
            guid: 'repeated-guid',
            fields: ['first front', 'first back'],
          ),
          _newNote(
            guid: 'repeated-guid',
            fields: ['second front', 'second back'],
          ),
        ],
        deckId: Int64.ONE,
        dupeResolution: import_proto.CsvMetadata_DupeResolution.PRESERVE,
      );

      expect(result.added, 1);
      expect(result.preserved, 1);
      expect(result.updated, 0);
      expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 1);
      expect(
        (await storage.getNote((await storage.getAllNoteIds()).single))!.fields,
        ['first front', 'first back'],
      );
    },
  );

  test('CSV import updates repeated GUIDs within one batch', () async {
    final result = await storage.importNotesAtomically(
      [
        _newNote(guid: 'repeated-guid', fields: ['first front', 'first back']),
        _newNote(
          guid: 'repeated-guid',
          fields: ['second front', 'second back'],
        ),
      ],
      deckId: Int64.ONE,
      dupeResolution: import_proto.CsvMetadata_DupeResolution.UPDATE,
    );

    expect(result.added, 1);
    expect(result.updated, 1);
    expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 1);
    expect(await storage.queryInt('SELECT COUNT(*) FROM cards'), 2);
    expect(
      (await storage.getNote((await storage.getAllNoteIds()).single))!.fields,
      ['second front', 'second back'],
    );
  });

  test('CSV import treats supplied GUIDs as authoritative', () async {
    final result = await storage.importNotesAtomically(
      [
        _newNote(guid: 'guid-one', fields: ['same front', 'first answer']),
        _newNote(guid: 'guid-two', fields: ['same front', 'second answer']),
      ],
      deckId: Int64.ONE,
      dupeResolution: import_proto.CsvMetadata_DupeResolution.UPDATE,
      guidValuesToMatch: const {'guid-one', 'guid-two'},
    );

    expect(result.added, 2);
    expect(result.updated, 0);
    expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 2);
    expect(await storage.queryInt('SELECT COUNT(*) FROM cards'), 4);
  });

  test(
    'CSV copies have independent identities and ambiguous updates fail',
    () async {
      Note row() => _newNote(guid: 'source', fields: ['a', 'b']);
      final source = row();
      final secondSource = row();
      final copied = await storage.importNotesAtomically(
        [source, secondSource],
        deckId: Int64.ONE,
        dupeResolution: import_proto.CsvMetadata_DupeResolution.DUPLICATE,
        guidValuesToMatch: const {},
      );
      expect((copied.added, copied.updated, copied.preserved), (2, 0, 0));
      expect(
        await storage.queryInt('SELECT COUNT(DISTINCT guid) FROM notes'),
        2,
      );
      final copies = await storage.getAllNoteIds();
      expect(copies, hasLength(2));
      expect(source.id, Int64.ZERO);
      expect(secondSource.id, Int64.ZERO);
      for (final id in copies) {
        final note = (await storage.getNote(id))!;
        expect(note.guid, isNot('source'));
        expect(note.fields, ['a', 'b']);
      }
      await storage.addNoteToDeck(row(), Int64.ONE);
      await storage.addNoteToDeck(row(), Int64.ONE);
      final before = database
          .select('SELECT * FROM notes ORDER BY id')
          .map((r) => r.values.toList())
          .toList();
      final beforeCards = database
          .select('SELECT * FROM cards ORDER BY id')
          .map((r) => r.values.toList())
          .toList();
      await expectLater(
        storage.importNotesAtomically(
          [row()],
          deckId: Int64.ONE,
          guidValuesToMatch: const {},
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'reason',
            'More than one note matches the imported first field.',
          ),
        ),
      );
      expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 4);
      expect(
        database
            .select('SELECT * FROM notes ORDER BY id')
            .map((r) => r.values.toList())
            .toList(),
        before,
      );
      expect(
        database
            .select('SELECT * FROM cards ORDER BY id')
            .map((r) => r.values.toList())
            .toList(),
        beforeCards,
      );
    },
  );

  test('ambiguous first fields cannot overwrite a random answer', () async {
    Note row(String back) => _newNote(guid: back, fields: ['front', back]);
    await storage.importNotesAtomically(
      [row('a'), row('b')],
      deckId: Int64.ONE,
      dupeResolution: import_proto.CsvMetadata_DupeResolution.DUPLICATE,
    );
    await expectLater(
      storage.importNotesAtomically(
        [row('new')],
        deckId: Int64.ONE,
        guidValuesToMatch: const {},
      ),
      throwsStateError,
    );
    final answers = [
      for (final id in await storage.getAllNoteIds())
        (await storage.getNote(id))!.fields.last,
    ];
    expect(answers, unorderedEquals(['a', 'b']));
  });

  test(
    'CSV import rejects a globally ambiguous GUID even in the selected deck',
    () async {
      final first = await storage.addNoteToDeck(
        _newNote(guid: 'multi-deck-guid', fields: ['default original', '']),
        Int64.ONE,
      );
      final second = await storage.addNoteToDeck(
        _newNote(guid: 'multi-deck-guid', fields: ['other original', '']),
        Int64(9007199254740995),
      );
      await storage.updateExistingNote(
        Note(
          id: first.note.id,
          guid: first.note.guid,
          notetypeId: first.note.notetypeId,
          fields: ['default edited', ''],
        ),
      );
      await storage.updateExistingNote(
        Note(
          id: second.note.id,
          guid: second.note.guid,
          notetypeId: second.note.notetypeId,
          fields: ['other edited', ''],
        ),
      );
      await storage.undoLastCollectionOperation();
      expect(storage.canUndoCollectionOperation, isTrue);
      expect(storage.canRedoCollectionOperation, isTrue);
      Object history() => (
        storage.canUndoCollectionOperation,
        storage.canRedoCollectionOperation,
        storage.collectionUndoLabel,
        storage.collectionRedoLabel,
        storage.collectionUndoLastStep,
        storage.collectionUndoGeneration,
      );
      Object raw() => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('col', 'mod'),
          ('config', 'key'),
          ('tags', 'tag'),
        ])
          table: database
              .select('SELECT * FROM $table ORDER BY $order')
              .map((r) => r.values.toList())
              .toList(),
      };
      final before = raw();
      final beforeHistory = history();
      final incoming = _newNote(
        guid: 'multi-deck-guid',
        fields: ['changed front', ''],
      );
      await expectLater(
        storage.importNotesAtomically(
          [incoming],
          deckId: Int64.ONE,
          guidValuesToMatch: const {'multi-deck-guid'},
          dupeResolution: import_proto.CsvMetadata_DupeResolution.PRESERVE,
          matchScope: import_proto.CsvMetadata_MatchScope.NOTETYPE_AND_DECK,
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'reason',
            'More than one note matches the imported GUID.',
          ),
        ),
      );
      expect(database.autocommit, isTrue);
      expect(incoming.id, Int64.ZERO);
      expect(incoming.fields, ['changed front', '']);
      expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 2);
      expect((await storage.getNote(first.note.id))!.fields, [
        'default edited',
        '',
      ]);
      expect((await storage.getNote(second.note.id))!.fields, [
        'other original',
        '',
      ]);
      expect(raw(), before);
      expect(history(), beforeHistory);
      await storage.redoLastCollectionOperation();
      expect((await storage.getNote(second.note.id))!.fields, [
        'other edited',
        '',
      ]);
      await storage.undoLastCollectionOperation();
      expect(raw(), before);
    },
  );

  test(
    'CSV import updates duplicate notes without replacing their cards',
    () async {
      final original = await storage.addNoteToDeck(
        _newNote(
          guid: 'existing-no-guid',
          fields: ['same front', 'old answer'],
        ),
        Int64.ONE,
      );

      final result = await storage.importNotesAtomically(
        [
          _newNote(
            guid: 'incoming-no-guid',
            fields: ['same front', 'new answer'],
          ),
        ],
        deckId: Int64.ONE,
        dupeResolution: import_proto.CsvMetadata_DupeResolution.UPDATE,
        guidValuesToMatch: const {},
      );

      expect(result.added, 0);
      expect(result.updated, 1);
      expect(result.preserved, 0);
      expect((await storage.getNote(original.note.id))!.fields, [
        'same front',
        'new answer',
      ]);
      expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 1);
      expect(await storage.queryInt('SELECT COUNT(*) FROM cards'), 2);
    },
  );

  test(
    'CSV import uses a supplied GUID when the first field has changed',
    () async {
      final original = await storage.addNoteToDeck(
        _newNote(guid: 'import-guid', fields: ['old front', 'old back']),
        Int64.ONE,
      );

      final result = await storage.importNotesAtomically(
        [
          _newNote(
            guid: 'import-guid',
            fields: ['changed front', 'changed back'],
          ),
        ],
        deckId: Int64.ONE,
        dupeResolution: import_proto.CsvMetadata_DupeResolution.UPDATE,
      );

      expect(result.updated, 1);
      expect(result.preserved, 0);
      expect(result.added, 0);
      expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 1);
      expect(await storage.queryInt('SELECT COUNT(*) FROM cards'), 2);
      expect((await storage.getNote(original.note.id))!.fields, [
        'changed front',
        'changed back',
      ]);
    },
  );

  test(
    'CSV import preserves unmapped fields and tags on duplicate updates',
    () async {
      final original = await storage.addNoteToDeck(
        _newNote(
          guid: 'existing-unmapped-no-guid',
          fields: ['same front', 'keep this back'],
          tags: ['keep-tag'],
        ),
        Int64.ONE,
      );

      final result = await storage.importNotesAtomically(
        [
          _newNote(
            guid: 'incoming-unmapped-no-guid',
            fields: ['same front', ''],
          ),
        ],
        deckId: Int64.ONE,
        dupeResolution: import_proto.CsvMetadata_DupeResolution.UPDATE,
        guidValuesToMatch: const {},
        mappedFieldIndexes: const {0},
        updateTags: false,
      );

      expect(result.updated, 0);
      expect(result.preserved, 1);
      final updated = (await storage.getNote(original.note.id))!;
      expect(updated.fields, ['same front', 'keep this back']);
      expect(updated.tags, ['keep-tag']);
    },
  );

  test(
    'CSV import rejects a missing destination deck before writing',
    () async {
      await expectLater(
        storage.importNotesAtomically([
          _newNote(fields: ['new front', 'answer']),
        ], deckId: Int64(123456)),
        throwsArgumentError,
      );
      expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 0);
      expect(await storage.queryInt('SELECT COUNT(*) FROM cards'), 0);
      expect(_readRawConfigValue(database, '_nt_9_lastDeck'), isNull);
    },
  );

  test(
    'CSV import rolls back earlier rows when a later row is invalid',
    () async {
      await expectLater(
        storage.importNotesAtomically([
          _newNote(fields: ['valid front', 'answer']),
          Note(notetypeId: Int64(999), fields: ['invalid', 'answer']),
        ], deckId: Int64.ONE),
        throwsStateError,
      );

      expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 0);
      expect(await storage.queryInt('SELECT COUNT(*) FROM cards'), 0);
      expect(storage.readCollectionConfigInt64('nextPos'), Int64.ONE);
    },
  );

  test('CSV rollback restores note checksum and sort field', () async {
    final notetype = (await storage.getNotetypesByIds([
      NotetypeId(Int64(9)),
    ])).single;
    final prepared = _newNote(
      fields: ['prepared front', 'prepared back'],
      tags: ['prepared-tag'],
    )..prepareForUpdate(notetype, normalizeText: false);
    final originalSortField = prepared.sortField;
    final originalChecksum = prepared.checksum;
    expect(originalSortField, isNotNull);
    expect(originalChecksum, isNotNull);

    await expectLater(
      storage.importNotesAtomically([
        prepared,
        Note(notetypeId: Int64(999), fields: ['invalid', 'answer']),
      ], deckId: Int64.ONE),
      throwsStateError,
    );

    expect(prepared.id, Int64.ZERO);
    expect(prepared.fields, ['prepared front', 'prepared back']);
    expect(prepared.tags, ['prepared-tag']);
    expect(prepared.sortField, originalSortField);
    expect(prepared.checksum, originalChecksum);
  });

  test(
    'failed CSV import preserves existing note update undo history',
    () async {
      final original = await storage.addNoteToDeck(
        _newNote(
          guid: 'undo-before-import',
          fields: ['original front', 'back'],
        ),
        Int64.ONE,
      );
      await storage.updateExistingNote(
        Note(
          id: original.note.id,
          guid: original.note.guid,
          notetypeId: original.note.notetypeId,
          fields: ['edited front', 'back'],
        ),
      );

      await expectLater(
        storage.importNotesAtomically([
          _newNote(guid: 'valid-import-row', fields: ['valid', 'answer']),
          Note(notetypeId: Int64(999), fields: ['invalid', 'answer']),
        ], deckId: Int64.ONE),
        throwsStateError,
      );

      await storage.undoLastExistingNoteUpdate();
      expect((await storage.getNote(original.note.id))!.fields, [
        'original front',
        'back',
      ]);
      expect(await storage.queryInt('SELECT COUNT(*) FROM notes'), 1);
    },
  );

  test(
    'post-commit flush failure does not preserve stale update history',
    () async {
      final original = await storage.addNoteToDeck(
        _newNote(
          guid: 'flush-failure-import',
          fields: ['original front', 'back'],
        ),
        Int64.ONE,
      );
      await storage.updateExistingNote(
        Note(
          id: original.note.id,
          guid: original.note.guid,
          notetypeId: original.note.notetypeId,
          fields: ['pre-import edit', 'back'],
        ),
      );

      flushFails = true;
      await expectLater(
        storage.importNotesAtomically([
          _newNote(
            guid: original.note.guid,
            fields: ['committed import update', 'back'],
          ),
        ], deckId: Int64.ONE),
        throwsA(isA<CollectionCsvImportCommittedFlushException>()),
      );
      flushFails = false;

      expect((await storage.getNote(original.note.id))!.fields, [
        'committed import update',
        'back',
      ]);
      await expectLater(storage.undoLastExistingNoteUpdate(), throwsStateError);
    },
  );

  test('rollback flush failure restores input note IDs for retry', () async {
    final firstNote = _newNote(
      guid: 'retry-after-rollback-flush-failure',
      fields: ['valid front', 'answer'],
    );
    flushFails = true;

    await expectLater(
      storage.importNotesAtomically([
        firstNote,
        Note(notetypeId: Int64(999), fields: ['invalid', 'answer']),
      ], deckId: Int64.ONE),
      throwsStateError,
    );
    flushFails = false;

    expect(firstNote.id, Int64.ZERO);
    final retry = await storage.importNotesAtomically([
      firstNote,
    ], deckId: Int64.ONE);
    expect(retry.added, 1);
    expect(firstNote.id, isNot(Int64.ZERO));
  });

  test('automatic rollback restores input note IDs for retry', () async {
    database.execute('''
      CREATE TRIGGER rollback_import_on_second_note
      BEFORE INSERT ON notes WHEN NEW.guid = 'rollback-trigger-row'
      BEGIN SELECT RAISE(ROLLBACK, 'rollback triggered by fixture'); END
    ''');
    final firstNote = _newNote(
      guid: 'retry-after-automatic-rollback',
      fields: ['valid front', 'answer'],
    );

    await expectLater(
      storage.importNotesAtomically([
        firstNote,
        _newNote(
          guid: 'rollback-trigger-row',
          fields: ['trigger rollback', 'answer'],
        ),
      ], deckId: Int64.ONE),
      throwsA(isA<SqliteException>()),
    );

    expect(firstNote.id, Int64.ZERO);
    database.execute('DROP TRIGGER rollback_import_on_second_note');
    final retry = await storage.importNotesAtomically([
      firstNote,
    ], deckId: Int64.ONE);
    expect(retry.added, 1);
    expect(firstNote.id, isNot(Int64.ZERO));
  });

  test(
    'adds a prepared note, tags, normal cards, and config atomically',
    () async {
      const decomposed = 'e\u0301';
      final note = _newNote(
        fields: [decomposed, 'back'],
        tags: [' Topic ', 'topic'],
      );
      final result = await storage.addNoteToDeck(note, Int64(9007199254740995));

      expect(result.generatedCardCount, 2);
      expect(result.changes.note, isTrue);
      expect(result.changes.card, isTrue);
      expect(result.changes.tag, isTrue);
      expect(result.changes.config, isTrue);
      expect(result.changes.mtime, isTrue);
      expect(note.id, Int64(9007199254740993));
      expect(note.fields, ['é', 'back']);
      expect(note.tags, ['Topic']);
      expect(note.usn, -1);
      expect(note.mtimeSecs, Int64(9007199254740));
      expect(await storage.queryInt('SELECT COUNT(*) FROM cards'), 2);
      expect(await storage.allCardsOfNote(note.id), hasLength(2));
      expect(
        (await storage.allCardsOfNote(note.id)).map((card) => card.deckId),
        everyElement(Int64(9007199254740995)),
      );
      expect(
        (await storage.allCardsOfNote(
          note.id,
        )).map((card) => card.id.toString()).toSet(),
        {'9007199254740993', '9007199254740994'},
      );
      expect(
        (await storage.allCardsOfNote(note.id)).map((card) => card.templateIdx),
        [0, 1],
      );
      expect(storage.tags.getTag('topic')!.name, 'Topic');
      expect(_readConfig(database, '_nt_9_lastDeck'), 9007199254740995);
      expect(
        _readRawConfigValue(database, '_nt_9_lastDeck'),
        '9007199254740995',
      );
      expect(_readConfig(database, '_deck_9007199254740995_lastNotetype'), 9);
      expect(_readConfig(database, 'curModel'), 9);
      expect(_readConfig(database, 'nextPos'), 2);
      expect(await storage.queryInt('SELECT mod FROM col'), 9007199254740993);
    },
  );

  test(
    'uses the host-selected default deck for normal card generation',
    () async {
      final result = await storage.addNoteToDeck(_newNote(), Int64.ONE);
      final cards = await storage.allCardsOfNote(result.note.id);

      expect(result.generatedCardCount, 2);
      expect(cards.map((card) => card.deckId), everyElement(Int64.ONE));
      expect(cards.map((card) => card.due), [1, 1]);
      expect(_readConfig(database, 'nextPos'), 2);
    },
  );

  test(
    'generates cloze ordinals from the shared template and keeps count',
    () async {
      final note = _newNote(
        notetypeId: Int64(10),
        fields: ['{{c2::two}} {{c1::one}} {{c2::again}}', 'back'],
      );
      final result = await storage.addNoteToDeck(note, Int64.ONE);
      final cards = await storage.allCardsOfNote(note.id);

      expect(result.generatedCardCount, 2);
      expect(cards.map((card) => card.templateIdx), [0, 1]);
    },
  );

  test(
    'last-deck config preserves an ID above JavaScript safe integer',
    () async {
      final added = await storage.addNoteToDeck(
        _newNote(),
        Int64(9007199254740995),
      );
      database.execute('DELETE FROM cards WHERE nid = ?', [
        BigInt.parse(added.note.id.toString()),
      ]);
      final edited = Note(
        id: added.note.id,
        guid: added.note.guid,
        notetypeId: added.note.notetypeId,
        tags: added.note.tags,
        fields: ['changed front', 'back'],
      );

      await storage.updateExistingNote(edited);

      expect(
        (await storage.allCardsOfNote(
          added.note.id,
        )).map((card) => card.deckId),
        everyElement(Int64(9007199254740995)),
      );
    },
  );

  test('ensures a new note has one card when no template renders', () async {
    final result = await storage.addNoteToDeck(
      _newNote(fields: ['', '']),
      Int64.ONE,
    );

    expect(result.generatedCardCount, 1);
    expect(
      (await storage.allCardsOfNote(result.note.id)).single.templateIdx,
      0,
    );
  });

  test(
    'fallback card uses selected deck instead of template target deck',
    () async {
      database.execute(
        'UPDATE templates SET config = ? WHERE ntid = 9 AND ord = 0',
        [
          proto.Notetype_Template_Config(
            qFormat: '{{Front}}',
            aFormat: '{{Back}}',
            targetDeckId: Int64(9007199254740995),
          ).writeToBuffer(),
        ],
      );

      final result = await storage.addNoteToDeck(
        _newNote(fields: ['', '']),
        Int64.ONE,
      );

      expect(result.generatedCardCount, 1);
      expect(
        (await storage.allCardsOfNote(result.note.id)).single.deckId,
        Int64.ONE,
      );
    },
  );

  test(
    'honors disabled normalization and ignores a missing selected deck',
    () async {
      await storage.writeCollectionConfig('normalize_note_text', false);
      final note = _newNote(fields: ['e\u0301', 'back']);
      final result = await storage.addNoteToDeck(note, Int64(123456));

      expect(note.fields.first, 'e\u0301');
      expect(result.generatedCardCount, 2);
      expect(
        (await storage.allCardsOfNote(note.id)).map((card) => card.deckId),
        everyElement(Int64.ONE),
      );
    },
  );

  test('rolls back note and tags when card insertion fails', () async {
    database.execute('''
      CREATE TRIGGER fail_add_card BEFORE INSERT ON cards
      BEGIN SELECT RAISE(ABORT, 'card insert failed'); END
    ''');
    final note = _newNote(tags: ['new-tag']);

    await expectLater(
      storage.addNoteToDeck(note, Int64.ONE),
      throwsA(isA<SqliteException>()),
    );
    expect(await storage.queryInt('SELECT count(*) FROM notes'), 0);
    expect(await storage.queryInt('SELECT count(*) FROM tags'), 0);
    expect(await storage.queryInt('SELECT count(*) FROM cards'), 0);
    expect(await storage.queryInt('SELECT mod FROM col'), 500);
    expect(note.id, Int64.ZERO);
  });

  test('rolls back inserted note and cards when config write fails', () async {
    database.execute('''
      CREATE TRIGGER fail_last_deck BEFORE INSERT ON config
      WHEN NEW.key = '_nt_9_lastDeck'
      BEGIN SELECT RAISE(ABORT, 'config write failed'); END
    ''');

    await expectLater(
      storage.addNoteToDeck(_newNote(), Int64.ONE),
      throwsA(isA<SqliteException>()),
    );
    expect(await storage.queryInt('SELECT count(*) FROM notes'), 0);
    expect(await storage.queryInt('SELECT count(*) FROM cards'), 0);
    expect(_readConfig(database, 'nextPos'), 1);
    expect(_readConfig(database, '_nt_9_lastDeck'), isNull);
    expect(await storage.queryInt('SELECT mod FROM col'), 500);
  });

  test('rolls back registered tags when note insertion fails', () async {
    database.execute('''
      CREATE TRIGGER fail_add_note BEFORE INSERT ON notes
      BEGIN SELECT RAISE(ABORT, 'note insert failed'); END
    ''');
    final note = _newNote(tags: ['new-tag']);

    await expectLater(
      storage.addNoteToDeck(note, Int64.ONE),
      throwsA(isA<SqliteException>()),
    );
    expect(await storage.queryInt('SELECT count(*) FROM notes'), 0);
    expect(await storage.queryInt('SELECT count(*) FROM tags'), 0);
    expect(await storage.queryInt('SELECT count(*) FROM cards'), 0);
    expect(note.id, Int64.ZERO);
  });

  test('fails and rolls back if the default deck is unavailable', () async {
    database.execute('DELETE FROM decks WHERE id = 1');
    final note = _newNote();

    await expectLater(
      storage.addNoteToDeck(note, Int64(123456)),
      throwsStateError,
    );
    expect(await storage.queryInt('SELECT count(*) FROM notes'), 0);
    expect(await storage.queryInt('SELECT count(*) FROM cards'), 0);
    expect(_readConfig(database, 'nextPos'), 1);
    expect(note.id, Int64.ZERO);
  });

  test('missing notetype fails without writing collection state', () async {
    final note = _newNote(notetypeId: Int64(987654321));

    await expectLater(storage.addNoteToDeck(note, Int64.ONE), throwsStateError);
    expect(await storage.queryInt('SELECT count(*) FROM notes'), 0);
    expect(await storage.queryInt('SELECT count(*) FROM tags'), 0);
    expect(await storage.queryInt('SELECT count(*) FROM cards'), 0);
    expect(await storage.queryInt('SELECT mod FROM col'), 500);
  });

  test(
    'driver flush failure is reported after the complete operation commits',
    () async {
      flushFails = true;
      final note = _newNote(tags: ['committed']);

      await expectLater(
        storage.addNoteToDeck(note, Int64.ONE),
        throwsStateError,
      );
      flushFails = false;

      expect(note.id, isNot(Int64.ZERO));
      expect(await storage.queryInt('SELECT count(*) FROM notes'), 1);
      expect(await storage.queryInt('SELECT count(*) FROM cards'), 2);
      expect(await storage.queryInt('SELECT count(*) FROM tags'), 1);
      expect(await storage.queryInt('SELECT mod FROM col'), 9007199254740993);

      await expectLater(storage.flushPendingWrites(), completes);
    },
  );
}

Future<void> _saveNotetype(Database database, Notetype notetype) async {
  database.execute('INSERT OR REPLACE INTO notetypes VALUES (?, ?, 0, 0, ?)', [
    notetype.id.value.toInt(),
    notetype.name,
    notetype.config.writeToBuffer(),
  ]);
  for (var index = 0; index < notetype.fields.length; index++) {
    database.execute('INSERT INTO fields VALUES (?, ?, ?, ?)', [
      notetype.id.value.toInt(),
      index,
      notetype.fields[index].name,
      notetype.fields[index].config.writeToBuffer(),
    ]);
  }
  for (var index = 0; index < notetype.templates.length; index++) {
    database.execute('INSERT INTO templates VALUES (?, ?, ?, 0, 0, ?)', [
      notetype.id.value.toInt(),
      index,
      notetype.templates[index].name,
      notetype.templates[index].config.writeToBuffer(),
    ]);
  }
}

void _saveDeck(Database database, {required Int64 id, required String name}) {
  database.execute('INSERT INTO decks VALUES (?, ?, 0, 0, ?, ?)', [
    BigInt.parse(id.toString()),
    name,
    deck_proto.Deck_Common().writeToBuffer(),
    deck_proto.Deck_KindContainer(
      normal: deck_proto.Deck_Normal(configId: Int64.ONE),
    ).writeToBuffer(),
  ]);
  if (database.select('SELECT 1 FROM deck_config WHERE id = 1').isEmpty) {
    database.execute('INSERT INTO deck_config VALUES (1, ?, 0, 0, ?)', [
      'Default',
      DeckConfig.defaults().toProto().config.writeToBuffer(),
    ]);
  }
}

Object? _readConfig(Database database, String key) {
  final rows = database.select('SELECT val FROM config WHERE key = ?', [key]);
  return rows.isEmpty
      ? null
      : jsonDecode(utf8.decode(rows.single['val'] as List<int>));
}

String? _readRawConfigValue(Database database, String key) {
  final rows = database.select('SELECT val FROM config WHERE key = ?', [key]);
  return rows.isEmpty ? null : utf8.decode(rows.single['val'] as List<int>);
}

Note _newNote({
  Int64? notetypeId,
  String guid = 'new-note',
  List<String> fields = const ['front', 'back'],
  List<String> tags = const [],
}) => Note(
  guid: guid,
  notetypeId: notetypeId ?? Int64(9),
  fields: fields,
  tags: tags,
);

Notetype _normalNotetype({Int64? id, bool cloze = false, int templates = 2}) =>
    Notetype(
      id: NotetypeId(id ?? Int64(9)),
      name: cloze ? 'Cloze' : 'Basic',
      fields: [
        NoteField(ord: 0, name: 'Front', config: proto.Notetype_Field_Config()),
        NoteField(ord: 1, name: 'Back', config: proto.Notetype_Field_Config()),
      ],
      templates: [
        for (var index = 0; index < templates; index++)
          CardTemplate(
            ord: index,
            name: 'Card ${index + 1}',
            config: proto.Notetype_Template_Config(
              qFormat: index == 0 ? '{{Front}}' : '{{Back}}',
              aFormat: '{{Back}}',
            ),
          ),
      ],
      config: proto.Notetype_Config(
        kind: cloze
            ? proto.Notetype_Config_Kind.KIND_CLOZE
            : proto.Notetype_Config_Kind.KIND_NORMAL,
      ),
    );
