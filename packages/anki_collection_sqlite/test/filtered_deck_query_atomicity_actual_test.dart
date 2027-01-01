// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show DirectoryCollectionMediaStorage, verifyNativeCustomStudyPhysicalFile;
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_search_parser/anki_search_parser.dart' as search;
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

const _tables = [
  'notes',
  'cards',
  'revlog',
  'graves',
  'notetypes',
  'fields',
  'templates',
  'decks',
  'deck_config',
  'tags',
  'config',
  'col',
];

void main() {
  test(
    'A03-16 preflight grammar and request bounds leave all original rows',
    () async {
      await _withFixture((f) async {
        for (final (query, code) in [
          ('()', search.SearchErrorCode.emptyGroup),
          ('(deck:Source', search.SearchErrorCode.unclosedGroup),
          ('"unfinished', search.SearchErrorCode.unclosedQuote),
        ]) {
          await f.reject(
            f.request(
              id: f.oldDeck,
              name: 'Renamed',
              terms: [f.term(f.query('A')), f.term(query)],
            ),
            isA<search.SearchParseException>().having(
              (e) => e.code,
              'code',
              code,
            ),
            entered: false,
          );
        }
        for (final request in [
          f.request(terms: []),
          f.request(terms: [f.term(''), f.term(''), f.term('')]),
          f.request(name: ' \t ', terms: [f.term('')]),
        ]) {
          await f.reject(request, isA<ArgumentError>(), entered: false);
        }
        await f.reject(
          f.request(terms: [f.term('', limit: 0x80000000)]),
          isA<RangeError>(),
          entered: false,
        );
        await f.reject(
          f.request(name: 'sOURCE', terms: [f.term('')]),
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('deck name already exists'),
          ),
          entered: false,
        );
        await f.reject(
          f.request(id: f.source, terms: [f.term('')]),
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('filtered deck required'),
          ),
          entered: false,
        );
        await f.assertColdUnchanged(await f.raw());
      });
    },
  );

  test(
    'A03-16 new zero-match refusal rolls back the real inserted deck',
    () async {
      await _withFixture((f) async {
        final before = await f.raw();
        await f.reject(
          f.request(terms: [f.term('nid:1')]),
          _noCards,
          entered: true,
          inspect: (updates) {
            final inserts = updates
                .where(
                  (e) =>
                      e.tableName == 'decks' &&
                      e.kind == SqliteUpdateKind.insert,
                )
                .toList();
            expect(inserts, hasLength(1));
            expect(
              f.db.select('SELECT id FROM decks WHERE id=?', [
                inserts.single.rowId,
              ]),
              isEmpty,
            );
          },
        );
        await f.assertColdUnchanged(before);
        // A fresh explicit corrected request, not an automatic retry.
        final result = await f.buildSuccess(
          f.request(terms: [f.term(f.query('A'))]),
        );
        expect(result.cardsMoved, 1);
        await f.assertSuccess(
          before,
          result.deckId,
          {'A'},
          created: true,
          targetName: 'New query',
        );
        f.assertConfig(result.deckId, f.query('A'), 10);
        await f.assertMoved('A', result.deckId, -100000);
        await f.assertColdUnchanged(await f.raw());
      });
    },
  );

  test(
    'A03-16 existing zero-match rebuild restores the original deck and redo',
    () async {
      await _withFixture((f) async {
        final before = await f.raw();
        await f.reject(
          f.request(
            id: f.oldDeck,
            name: 'Changed old name',
            terms: [f.term('nid:1')],
          ),
          _noCards,
          entered: true,
          inspect: (updates) {
            expect(f.cardUpdates(updates), [f.cards['O']!.id.toInt()]);
          },
        );
        // Independent real previously undone operation is still available.
        await f.assertPriorRedoUndo(before);
      });
    },
  );

  test(
    'A03-16 native second-term regex error rolls back actual first-term move',
    () async {
      await _withFixture((f) async {
        final before = await f.raw();
        expect(search.normalizeSearch('re:['), isNotEmpty);
        expect(
          () => f.db.select('SELECT regexp(?, ?)', ['(?i)[', 'candidate']),
          throwsA(isA<SqliteException>()),
        );
        expect(await f.raw(), before);
        // C is demonstrably still eligible when A is moved by the first term.
        final c = (await f.storage.getCard(f.cards['C']!.id))!;
        expect(c.deckId, f.other);
        expect(c.originalDeckId, Int64.ZERO);
        expect(c.queue, CardQueue.newCard);
        expect(f.cards['A']!.id, isNot(f.cards['O']!.id));
        await f.reject(
          f.request(
            id: f.oldDeck,
            name: 'Changed during rebuild',
            terms: [f.term(f.query('A')), f.term('re:[')],
          ),
          isA<SqliteException>(),
          entered: true,
          inspect: (updates) {
            // Native UPDATE hook reports actual calls in order, including writes
            // ultimately rolled back. It is not an inventory of WITHOUT ROWID writes.
            expect(f.cardUpdates(updates), [
              f.cards['O']!.id.toInt(),
              f.cards['A']!.id.toInt(),
            ]);
          },
        );
        await f.assertPriorRedoUndo(before);
      });
    },
  );

  test(
    'A03-16 blank and whitespace are legal with exact positive and maximum limit',
    () async {
      await _withFixture((f) async {
        final before = await f.raw();
        expect(
          f.cards['A']!.noteId.compareTo(f.cards['C']!.noteId),
          lessThan(0),
        );
        final first = await f.buildSuccess(
          f.request(terms: [f.term('', limit: 1)]),
        );
        expect(first.cardsMoved, 1);
        await f.assertSuccess(
          before,
          first.deckId,
          {'A'},
          created: true,
          targetName: 'New query',
        );
        f.assertConfig(first.deckId, 'deck:*', 1);
        await f.assertMoved('A', first.deckId, -100000);
        await f.assertColdUnchanged(await f.raw());
        final secondBefore = await f.raw();
        final second = await f.buildSuccess(
          f.request(
            id: first.deckId,
            terms: [f.term(' \t\n ', limit: 0x7fffffff)],
          ),
        );
        expect(second.deckId, first.deckId);
        expect(second.cardsMoved, 2);
        await f.assertSuccess(
          secondBefore,
          first.deckId,
          {'A', 'C'},
          created: false,
          targetName: 'New query',
        );
        f.assertConfig(first.deckId, 'deck:*', 0x7fffffff);
        await f.assertMoved('A', first.deckId, -100000);
        await f.assertMoved('C', first.deckId, -99999);
        await f.assertColdUnchanged(await f.raw());
      });
    },
  );

  test(
    'A03-16 zero limit, allowEmpty new/existing and explicit empty/rebuild',
    () async {
      await _withFixture((f) async {
        await f.reject(
          f.request(
            id: f.oldDeck,
            name: 'Old query',
            terms: [f.term('', limit: 0)],
          ),
          _noCards,
          entered: true,
          inspect: (updates) {
            expect(f.cardUpdates(updates), [f.cards['O']!.id.toInt()]);
          },
        );
        final before = await f.raw();
        final created = await f.buildSuccess(
          f.request(allowEmpty: true, terms: [f.term('nid:1')]),
        );
        expect(created.cardsMoved, 0);
        await f.assertSuccess(
          before,
          created.deckId,
          {},
          created: true,
          targetName: 'New query',
        );
        f.assertConfig(created.deckId, 'nid:1', 10);
        await f.assertColdUnchanged(await f.raw());
        final beforeExisting = await f.raw();
        final empty = await f.buildSuccess(
          f.request(
            id: f.oldDeck,
            name: 'Old query',
            allowEmpty: true,
            terms: [f.term('', limit: 0)],
          ),
        );
        expect(empty.deckId, f.oldDeck);
        expect(empty.cardsMoved, 0);
        await f.assertSuccess(
          beforeExisting,
          f.oldDeck,
          {'O'},
          created: false,
          targetName: 'Old query',
          expectedMembers: {},
        );
        f.assertConfig(f.oldDeck, 'deck:*', 0);
        await f.assertHome('O');
        final beforeBuild = await f.raw();
        final rebuilt = await f.buildSuccess(
          f.request(
            id: f.oldDeck,
            name: 'Old query',
            terms: [f.term(f.query('O'))],
          ),
        );
        expect(rebuilt.cardsMoved, 1);
        await f.assertSuccess(
          beforeBuild,
          f.oldDeck,
          {'O'},
          created: false,
          targetName: 'Old query',
        );
        f.assertConfig(f.oldDeck, f.query('O'), 10);
        await f.assertMoved('O', f.oldDeck, -100000);
        final beforeEmpty = await f.raw();
        final returned = await f.storage.emptyFilteredDeck(f.oldDeck);
        expect(returned.cardsReturned, 1);
        await f.assertSuccess(
          beforeEmpty,
          f.oldDeck,
          {'O'},
          created: false,
          targetName: 'Old query',
          deckUnchanged: true,
          expectedMembers: {},
        );
        await f.assertHome('O');
        await f.assertColdUnchanged(await f.raw());
      });
    },
  );
}

final _noCards = isA<StateError>().having(
  (e) => e.message,
  'message',
  'filtered deck search returned no cards',
);

Future<void> _withFixture(Future<void> Function(_Fixture) body) async {
  final directory = await Directory.systemTemp.createTemp('anki-a0316-');
  final f = _Fixture(directory);
  try {
    await f.seed();
    await body(f);
    await f.close();
    await directory.delete(recursive: true);
  } catch (error, stack) {
    try {
      await f.close();
    } catch (secondary, secondStack) {
      stderr.writeln('A03-16 secondary close error: $secondary\n$secondStack');
    }
    stderr.writeln('A03-16 retained disposable fixture: ${directory.path}');
    Error.throwWithStackTrace(error, stack);
  }
}

final class _Fixture {
  _Fixture(this.directory);
  final Directory directory;
  String get path => '${directory.path}/collection.anki2';
  Directory get media => Directory('${directory.path}/collection.media');
  late CollectionSqliteStorage storage;
  late Database db;
  bool opened = false;
  int flushes = 0;
  late Int64 source;
  late Int64 other;
  late Int64 oldDeck;
  late Int64 otherFiltered;
  final cards = <String, Card>{};
  late Map<String, Object> priorChanged;
  List<int>? lastBuildConfig;
  int? buildStartedSeconds;
  int? buildFinishedSeconds;
  static final nowMillis = DateTime.utc(2026, 5, 9, 13).millisecondsSinceEpoch;
  static int get nowSeconds => nowMillis ~/ 1000;

  Future<void> open() async {
    storage = await CollectionSqliteStorage.open(
      driver: CollectionSqliteDriver(
        openDatabase: (location) => db = sqlite3.open(location),
        mediaStorage: DirectoryCollectionMediaStorage(media),
        verifyCustomStudyPhysicalFile: verifyNativeCustomStudyPhysicalFile,
        // This counts storage flush callback calls; not native fsyncs.
        flush: () {
          flushes++;
        },
      ),
      location: path,
      nowMillis: () => DateTime.utc(2026, 5, 9, 13).millisecondsSinceEpoch,
    );
    opened = true;
  }

  Future<void> close() async {
    if (opened) {
      await storage.close();
      opened = false;
    }
  }

  Future<void> seed() async {
    await media.create();
    await File('${media.path}/control.bin').writeAsBytes([0, 1, 255, 7]);
    await open();
    var random = BigInt.one;
    BigInt nextRandom() => random += BigInt.one;
    await openOrCreateCollection(
      storage,
      CollectionSqliteInitializationCallbacks(
        storage: storage,
        text: _Text(),
        migrations: CollectionSqliteMigrationCallbacks(
          storage: storage,
          randomU64: nextRandom,
        ),
        localMinutesWest: (_) => 0,
        randomU64: nextRandom,
        clock: () => DateTime.utc(2026, 5, 9, 12),
      ),
      serverMode: false,
    );
    source = (await storage.getOrCreateNormalDeck('Source')).id;
    other = (await storage.getOrCreateNormalDeck('Other')).id;
    final basic = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((t) => t.name == 'Basic');
    var position = 10;
    for (final (key, home, queue, type) in [
      ('A', source, CardQueue.newCard, CardType.newCard),
      ('C', other, CardQueue.newCard, CardType.newCard),
      ('O', source, CardQueue.review, CardType.review),
      ('B', other, CardQueue.review, CardType.review),
      ('S', source, CardQueue.suspended, CardType.review),
      ('U', source, CardQueue.userBuried, CardType.newCard),
      ('H', other, CardQueue.schedBuried, CardType.review),
    ]) {
      final note = Note(
        notetypeId: basic.id.value,
        guid: 'a0316-$key',
        fields: ['A03-16 $key front', 'A03-16 $key back'],
      );
      expect((await storage.addNoteToDeck(note, home)).generatedCardCount, 1);
      final original = (await storage.cardsOfNotes([note.id]))[note.id]!.single;
      expect(original.templateIdx, 0);
      await storage.updateCard(
        Card.fromProto(
          original.toProto()
            ..ctype = type.value
            ..queue = queue.value
            ..due = position++
            ..interval = type == CardType.review ? 8 : 0
            ..easeFactor = type == CardType.review ? 2500 : 0
            ..reps = type == CardType.review ? 3 : 0,
        ),
      );
      final persisted = (await storage.getCard(original.id))!;
      expect(persisted.deckId, home);
      expect(persisted.queue, queue);
      expect(persisted.ctype, type);
      expect(persisted.originalDeckId, Int64.ZERO);
      cards[key] = persisted;
    }
    expect(db.select('SELECT id FROM notes WHERE id=1'), isEmpty);
    storage.restoreRevlogEntry(
      RevlogEntry(
        id: RevlogId(Int64(1770000000123)),
        cardId: cards['O']!.id,
        usn: -1,
        buttonChosen: 3,
        interval: 8,
        lastInterval: 4,
        easeFactor: 2500,
        takenMillis: 1200,
        reviewKind: RevlogReviewKind.review,
      ),
    );
    expect(
      db
          .select('SELECT cid FROM revlog WHERE id=?', [1770000000123])
          .single
          .columnAt(0)
          .toString(),
      cards['O']!.id.toString(),
    );
    final old = await storage.buildFilteredDeck(
      request(name: 'Old query', terms: [term(query('O'))]),
    );
    oldDeck = old.deckId;
    expect(old.cardsMoved, 1);
    await assertMoved('O', oldDeck, -100000);
    final another = await storage.buildFilteredDeck(
      request(name: 'Other filtered', terms: [term(query('B'))]),
    );
    otherFiltered = another.deckId;
    expect(another.cardsMoved, 1);
    await assertMoved('B', otherFiltered, -100000);
    await storage.selectDeck(source);
    // Genuine independent prior redo, never a synthetic counter or label.
    await storage.extendCustomStudyLimits(other, newDelta: 1);
    priorChanged = await raw();
    await storage.undoLastCollectionOperation();
    expect(storage.canRedoCollectionOperation, isTrue);
    expect(storage.collectionRedoChanges, isNotEmpty);
    expect(storage.currentDeckId, source);
    expect(
      db.select('PRAGMA database_list').map((r) => r['name']),
      everyElement(isIn(['main', 'temp'])),
    );
    expect(
      db.select(
        "SELECT name FROM temp.sqlite_master WHERE name IN ('cards','decks','config') OR type='trigger'",
      ),
      isEmpty,
    );
    expect(
      db.select("SELECT name FROM main.sqlite_master WHERE type='trigger'"),
      isEmpty,
    );
    expect(
      db
          .select('PRAGMA table_info(cards)')
          .where((r) => r['pk'] != 0)
          .map((r) => r['name']),
      ['id'],
    );
  }

  String query(String key) => 'nid:${cards[key]!.noteId}';
  proto.Deck_Filtered_SearchTerm term(String query, {int limit = 10}) =>
      proto.Deck_Filtered_SearchTerm(
        search: query,
        limit: limit,
        order: proto.Deck_Filtered_SearchTerm_Order.ADDED,
      );
  proto.FilteredDeckForUpdate request({
    Int64? id,
    String name = 'New query',
    bool allowEmpty = false,
    required List<proto.Deck_Filtered_SearchTerm> terms,
  }) => proto.FilteredDeckForUpdate(
    id: id ?? Int64.ZERO,
    name: name,
    allowEmpty: allowEmpty,
    config: proto.Deck_Filtered(reschedule: true)..searchTerms.addAll(terms),
  );

  List<int> cardUpdates(List<SqliteUpdate> updates) {
    final cardEvents = updates.where((e) => e.tableName == 'cards').toList();
    expect(
      cardEvents.map((e) => e.kind),
      everyElement(SqliteUpdateKind.update),
    );
    return cardEvents.map((e) => e.rowId).toList();
  }

  Object history() => [
    storage.canUndoCollectionOperation,
    storage.canRedoCollectionOperation,
    storage.collectionUndoLabel,
    storage.collectionRedoLabel,
    storage.collectionUndoGeneration,
    storage.collectionUndoHasEntryAtCurrentGeneration,
    storage.collectionUndoIsCustom,
    storage.collectionRedoIsCustom,
    for (final changes in [
      storage.collectionUndoChanges,
      storage.collectionRedoChanges,
    ])
      [
        for (final c in changes)
          [
            c.kind,
            c.variant,
            c.table,
            c.columns,
            c.operation,
            c.before,
            c.after,
          ],
      ],
  ];

  Future<void> reject(
    proto.FilteredDeckForUpdate request,
    Matcher matcher, {
    required bool entered,
    void Function(List<SqliteUpdate>)? inspect,
  }) async {
    final before = await raw();
    final beforeHistory = history();
    final step = storage.collectionUndoLastStep;
    final beforeFlushes = flushes;
    final updates = <SqliteUpdate>[];
    final subscription = db.updatesSync.listen(updates.add);
    try {
      await expectLater(storage.buildFilteredDeck(request), throwsA(matcher));
    } finally {
      await subscription.cancel();
    }
    expect(db.autocommit, isTrue);
    expect(flushes, beforeFlushes);
    expect(storage.collectionUndoLastStep, step + (entered ? 1 : 0));
    expect(history(), beforeHistory);
    expect(await raw(), before);
    if (!entered) {
      expect(updates, isEmpty);
    }
    inspect?.call(updates);
  }

  Future<void> assertPriorRedoUndo(Map<String, Object> before) async {
    expect(storage.canRedoCollectionOperation, isTrue);
    await storage.redoLastCollectionOperation();
    expect(await raw(), priorChanged);
    await storage.undoLastCollectionOperation();
    expect(await raw(), before);
    await assertColdUnchanged(before);
  }

  Future<FilteredDeckBuildResult> buildSuccess(
    proto.FilteredDeckForUpdate request,
  ) async {
    // Preserve the original wire request before the production call normalizes it.
    lastBuildConfig = request.config.writeToBuffer().toList(growable: false);
    buildStartedSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final result = await storage.buildFilteredDeck(request);
    buildFinishedSeconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return result;
  }

  void assertConfig(Int64 id, String query, int limit) {
    final expected = proto.Deck_Filtered.fromBuffer(lastBuildConfig!);
    final term = expected.searchTerms.single;
    expect(term.limit, limit);
    expect(term.order, proto.Deck_Filtered_SearchTerm_Order.ADDED);
    expect(expected.reschedule, isTrue);
    // The expected normalized query is explicit at the call site, not
    // generated using the production parser under test.
    term.search = query;
    final config = (storage.decks.getDeck(id)!.kind as FilteredDeckKind).value;
    expect(config.writeToBuffer(), expected.writeToBuffer());
    final rawKind = db.select(
      'SELECT typeof(kind), hex(kind) FROM decks WHERE id=?',
      [id.toInt()],
    ).single;
    expect(rawKind.columnAt(0), 'blob');
    expect(
      rawKind.columnAt(1),
      _hex(proto.Deck_KindContainer(filtered: expected).writeToBuffer()),
    );
  }

  Future<void> assertMoved(String key, Int64 target, int due) async {
    final home = cards[key]!;
    final actual = (await storage.getCard(home.id))!;
    expect(actual.deckId, target);
    expect(actual.originalDeckId, home.deckId);
    expect(actual.originalDue, home.due);
    expect(actual.due, due);
    expect(actual.queue, home.queue);
    expect(actual.ctype, home.ctype);
    expect(actual.reps, home.reps);
    expect(actual.interval, home.interval);
  }

  Future<void> assertHome(String key) async {
    final home = cards[key]!;
    final actual = (await storage.getCard(home.id))!;
    expect(actual.deckId, home.deckId);
    expect(actual.originalDeckId, Int64.ZERO);
    expect(actual.originalDue, 0);
    expect(actual.due, home.due);
    expect(actual.queue, home.queue);
    expect(actual.ctype, home.ctype);
    expect(actual.reps, home.reps);
    expect(actual.interval, home.interval);
  }

  Future<void> assertSuccess(
    Map<String, Object> before,
    Int64 target,
    Set<String> changed, {
    required bool created,
    required String targetName,
    bool deckUnchanged = false,
    Set<String>? expectedMembers,
  }) async {
    final after = await raw();
    final targetId = target.toString();
    final targetDeck = storage.decks.getDeck(target)!;
    final targetRow = _rowByCell(after, 'decks', 'id', ['integer', targetId]);
    expect(targetDeck.id, target);
    expect(targetDeck.name, targetName);
    expect(targetDeck.kind, isA<FilteredDeckKind>());
    expect(targetRow['id'], ['integer', targetId]);
    expect(targetRow['name'], ['text', _hex(utf8.encode(targetName))]);
    if (!deckUnchanged) {
      expect(targetDeck.mtimeSecs, Int64(nowSeconds));
      expect(targetDeck.usn, -1);
      expect(targetRow['mtime_secs'], ['integer', nowSeconds.toString()]);
      expect(targetRow['usn'], ['integer', '-1']);
    }
    if (created) {
      final common = Deck.newNormal().common.writeToBuffer();
      expect(targetDeck.common.writeToBuffer(), common);
      expect(targetRow.keys.toSet(), {
        'id',
        'name',
        'mtime_secs',
        'usn',
        'common',
        'kind',
      });
      expect(targetRow['common'], ['blob', _hex(common)]);
      expect(
        _rows(before, 'decks').where(
          (row) => row['id'] is List && (row['id'] as List)[1] == targetId,
        ),
        isEmpty,
      );
    }
    final selectedKey = ['text', _hex(utf8.encode('curDeck'))];
    final selected = _rowByCell(after, 'config', 'key', selectedKey);
    if (deckUnchanged) {
      // Explicit empty does not call selectDeck. It must preserve the entire
      // previous selection row, including its original physical metadata.
      expect(selected, _rowByCell(before, 'config', 'key', selectedKey));
    } else {
      expect(storage.currentDeckId, target);
      expect(selected.keys.toSet(), {'key', 'usn', 'mtime_secs', 'val'});
      expect(selected['key'], selectedKey);
      expect(selected['usn'], ['integer', '-1']);
      expect(selected['val'], ['blob', _hex(utf8.encode(targetId))]);
      final timeCell = selected['mtime_secs'] as List;
      expect(timeCell[0], 'integer');
      final time = int.parse(timeCell[1] as String);
      expect(
        time,
        inInclusiveRange(buildStartedSeconds!, buildFinishedSeconds!),
      );
    }
    final col = _rowByCell(after, 'col', 'id', ['integer', '1']);
    expect(col['mod'], [
      'integer',
      (deckUnchanged ? nowMillis : nowSeconds).toString(),
    ]);
    final memberKeys = expectedMembers ?? changed;
    for (final key in changed) {
      final idCell = ['integer', cards[key]!.id.toString()];
      final old = _rowByCell(before, 'cards', 'id', idCell);
      final actual = _rowByCell(after, 'cards', 'id', idCell);
      // Restore during rebuild preserves mtime/usn of the actual affected
      // preimage. Move preserves that mtime but explicitly sets usn=-1.
      // Standalone empty differs: it supplies fixture nowSecs and usn=-1.
      expect(
        actual['mod'],
        deckUnchanged ? ['integer', nowSeconds.toString()] : old['mod'],
        reason: '$key mod',
      );
      expect(
        actual['usn'],
        deckUnchanged || memberKeys.contains(key)
            ? ['integer', '-1']
            : old['usn'],
        reason: '$key usn',
      );
    }
    // Every other row and every unlisted column remains byte exact.
    final allowedCards = changed
        .map((key) => cards[key]!.id.toString())
        .toSet();
    expect(
      _project(
        before,
        target.toString(),
        allowedCards,
        created: created,
        deckUnchanged: deckUnchanged,
      ),
      _project(
        after,
        target.toString(),
        allowedCards,
        created: created,
        deckUnchanged: deckUnchanged,
      ),
    );
    final members = db
        .select('SELECT id FROM cards WHERE did=? ORDER BY id', [
          target.toInt(),
        ])
        .map((r) => r['id'].toString())
        .toSet();
    expect(
      members,
      (expectedMembers ?? changed)
          .map((key) => cards[key]!.id.toString())
          .toSet(),
    );
  }

  Future<Map<String, Object>> raw() async => _raw(db, media);

  Future<void> assertColdUnchanged(Map<String, Object> expected) async {
    expect(await raw(), expected);
    // Same-owner history/redo checks are completed before this boundary.
    // Native production locking_mode is exclusive: close the actual owner
    // before the independent read-only connection, never copy a live WAL.
    await close();
    final cold = sqlite3.open(path, mode: OpenMode.readOnly)
      ..createCollation(name: 'unicase', function: compareUniCase);
    try {
      expect(cold.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      expect(await _raw(cold, media), expected);
    } finally {
      cold.close();
    }
    await open();
    expect(await raw(), expected);
  }
}

// A raw cell retains SQLite storage class and physical value bytes. No
// conversion of REAL to decimal text or TEXT through a Dart normalization.
Future<Map<String, Object>> _raw(Database db, Directory media) async {
  final result = <String, Object>{};
  for (final table in _tables) {
    final schema = db.select('PRAGMA table_info($table)');
    final names = schema.map((r) => r['name'] as String).toList();
    expect(names, isNotEmpty);
    expect(names.toSet(), hasLength(names.length));
    final select = <String>[];
    for (final name in names) {
      expect(name, matches(RegExp(r'^[a-zA-Z_][a-zA-Z_0-9]*$')));
      final quoted = '"$name"';
      select.add('typeof($quoted)');
      select.add(
        "CASE WHEN typeof($quoted) IN ('text','blob') "
        'THEN hex($quoted) ELSE $quoted END',
      );
    }
    final rows = db.select(
      'SELECT ${select.join(', ')} FROM $table NOT INDEXED',
    );
    final encoded = <String>[];
    for (final row in rows) {
      final cells = <String, Object?>{};
      for (var i = 0; i < names.length; i++) {
        final type = row.columnAt(i * 2);
        final value = row.columnAt(i * 2 + 1);
        final object = switch (type) {
          'null' when value == null => null,
          'integer' when value is int || value is BigInt => value.toString(),
          'real' when value is double => base64Encode(
            (ByteData(8)..setFloat64(0, value)).buffer.asUint8List(),
          ),
          'text' || 'blob' when value is String => value,
          _ => fail('unexpected SQLite storage class $type'),
        };
        cells[names[i].toLowerCase()] = [type, object];
      }
      encoded.add(jsonEncode(cells));
    }
    expect(
      rows.length,
      db.select('SELECT count(*) FROM $table').single.columnAt(0),
    );
    result[table] = [
      schema.map((r) => r.values.toList()).toList(),
      encoded..sort(),
    ];
  }
  final files = <String, Object>{};
  await for (final entry in media.list(followLinks: false)) {
    expect(entry, isA<File>());
    final file = entry as File;
    final stat = await file.stat();
    files[file.uri.pathSegments.last] = [
      stat.size,
      stat.modified.microsecondsSinceEpoch,
      await file.readAsBytes(),
    ];
  }
  expect(files.keys, ['control.bin']);
  result['media'] = files;
  return result;
}

String _hex(List<int> bytes) =>
    bytes.map((v) => v.toRadixString(16).padLeft(2, '0')).join().toUpperCase();

Iterable<Map<String, dynamic>> _rows(Map<String, Object> raw, String table) =>
    ((raw[table]! as List)[1] as List<String>).map(
      (encoded) => jsonDecode(encoded) as Map<String, dynamic>,
    );

Map<String, dynamic> _rowByCell(
  Map<String, Object> raw,
  String table,
  String column,
  List<String> cell,
) => _rows(raw, table).singleWhere((row) {
  final actual = row[column] as List?;
  return actual != null &&
      actual.length == 2 &&
      actual[0] == cell[0] &&
      actual[1] == cell[1];
});

Map<String, Object> _project(
  Map<String, Object> raw,
  String target,
  Set<String> cards, {
  required bool created,
  required bool deckUnchanged,
}) {
  final result = <String, Object>{};
  for (final table in _tables) {
    final pair = raw[table]! as List;
    final rows = <String>[];
    for (final encoded in pair[1] as List<String>) {
      final row = (jsonDecode(encoded) as Map<String, dynamic>);
      final id = (row['id'] as List?)?[1];
      if (table == 'cards' && cards.contains(id)) {
        for (final column in [
          'did',
          'odid',
          'due',
          'odue',
          'queue',
          'mod',
          'usn',
        ]) {
          row.remove(column);
        }
      } else if (table == 'decks' && id == target && !deckUnchanged) {
        if (created) {
          continue;
        }
        for (final column in ['name', 'kind', 'mtime_secs', 'usn']) {
          row.remove(column);
        }
      } else if (table == 'config' &&
          !deckUnchanged &&
          (row['key'] as List?)?[1] == '6375724465636B'.toUpperCase()) {
        continue; // exact physical key curDeck only; typed target asserted above
      } else if (table == 'col') {
        row.remove('mod');
      }
      rows.add(jsonEncode(row));
    }
    result[table] = [pair[0], rows..sort()];
  }
  result['media'] = raw['media']!;
  return result;
}

final class _Text implements CollectionInitialTextProvider {
  @override
  String get defaultDeckName => 'Default';
  @override
  StockNotetypeNames get stockNotetypeNames => const StockNotetypeNames(
    basic: 'Basic',
    basicTyping: 'Basic (type answer)',
    basicReversed: 'Basic (and reversed card)',
    basicOptionalReversed: 'Basic (optional reversed card)',
    cloze: 'Cloze',
    frontField: 'Front',
    backField: 'Back',
    addReverseField: 'Add Reverse',
    textField: 'Text',
    backExtraField: 'Back Extra',
    commentsField: 'Comments',
    cardOne: 'Card 1',
    cardTwo: 'Card 2',
    imageOcclusion: 'Image Occlusion',
    occlusionsField: 'Occlusions',
    imageField: 'Image',
    headerField: 'Header',
    toggleMasks: 'Toggle Masks',
    errorLoadingImageOcclusion: 'Error loading Image Occlusion',
  );
}
