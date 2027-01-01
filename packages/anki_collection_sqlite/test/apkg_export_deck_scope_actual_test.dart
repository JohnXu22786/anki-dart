// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as dp;
import 'package:anki_backend_protocol/anki/import_export.pb.dart' as ip;
import 'package:anki_backend_protocol/anki/import_export.pbenum.dart' as ie;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:pure_zstd/pure_zstd.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

const _scheduled = ApkgExportOptions(
  withScheduling: true,
  withDeckConfigs: true,
  withMedia: true,
);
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
  // Only progress logging: no extra product calls, waits or assertions.
  void progress(Stopwatch watch, String stage) {
    stderr.writeln('A17-12 stage ${watch.elapsedMilliseconds}ms: $stage');
  }

  test(
    'A17-12 parent grandchild actual APKG scope and source history replay',
    () async {
      final watch = Stopwatch()..start();
      progress(watch, 'seed parent start');
      await _fixture((f) async {
        progress(watch, 'seed parent complete');
        progress(watch, 'export parent start');
        await f.export(
          'parent',
          f.limit('P'),
          {'P', 'C', 'G', 'S', 'U', 'R'},
          {'P', 'C', 'G', 'S', 'U', 'O'},
        );
        progress(watch, 'export parent complete');
        progress(watch, 'export grandchild start');
        await f.export('grandchild', f.limit('G'), {'G'}, {'P', 'C', 'G'});
        progress(watch, 'export grandchild complete');
        progress(watch, 'history replay start');
        await f.assertHistoryReplay();
        progress(watch, 'history replay complete');
        progress(watch, 'cold parent 1 start');
        await f.cold();
        progress(watch, 'cold parent 1 complete');
      });
      progress(watch, 'fixture parent complete');
    },
  );

  test('A17-12 child actual APKG scope and fresh cold owner export', () async {
    final watch = Stopwatch()..start();
    progress(watch, 'seed child start');
    await _fixture((f) async {
      progress(watch, 'seed child complete');
      progress(watch, 'export child start');
      await f.export(
        'child',
        f.limit('C'),
        {'C', 'G', 'R'},
        {'P', 'C', 'G', 'O'},
      );
      progress(watch, 'export child complete');
      progress(watch, 'cold child 1 start');
      await f.cold();
      progress(watch, 'cold child 1 complete');
      // A fresh actual export after closing/reopening, not reuse of bytes.
      progress(watch, 'export child-reopened start');
      await f.export(
        'child-reopened',
        f.limit('C'),
        {'C', 'G', 'R'},
        {'P', 'C', 'G', 'O'},
      );
      progress(watch, 'export child-reopened complete');
      progress(watch, 'cold child 2 start');
      await f.cold();
      progress(watch, 'cold child 2 complete');
    });
    progress(watch, 'fixture child complete');
  });

  test('A17-12 Unicode actual APKG boundary', () async {
    final watch = Stopwatch()..start();
    progress(watch, 'seed unicode start');
    await _fixture((f) async {
      progress(watch, 'seed unicode complete');
      progress(watch, 'export unicode start');
      await f.export('unicode', f.limit('U'), {'U'}, {'P', 'U'});
      progress(watch, 'export unicode complete');
      progress(watch, 'cold unicode 1 start');
      await f.cold();
      progress(watch, 'cold unicode 1 complete');
    });
    progress(watch, 'fixture unicode complete');
  });

  test('A17-12 whole collection actual APKG boundary', () async {
    final watch = Stopwatch()..start();
    progress(watch, 'seed all start');
    await _fixture((f) async {
      progress(watch, 'seed all complete');
      progress(watch, 'export all start');
      await f.export(
        'all',
        null,
        {'P', 'C', 'G', 'S', 'U', 'X', 'O', 'D', 'F', 'R'},
        {'D', 'P', 'C', 'G', 'S', 'U', 'X', 'O', 'F'},
      );
      progress(watch, 'export all complete');
      progress(watch, 'cold all 1 start');
      await f.cold();
      progress(watch, 'cold all 1 complete');
    });
    progress(watch, 'fixture all complete');
  });

  test('A17-12 disjoint Parentish prefix actual APKG boundary', () async {
    final watch = Stopwatch()..start();
    progress(watch, 'seed prefix-trap start');
    await _fixture((f) async {
      progress(watch, 'seed prefix-trap complete');
      progress(watch, 'export prefix-trap start');
      await f.export('prefix-trap', f.limit('X'), {'X'}, {'X'});
      progress(watch, 'export prefix-trap complete');
      progress(watch, 'cold prefix-trap 1 start');
      await f.cold();
      progress(watch, 'cold prefix-trap 1 complete');
    });
    progress(watch, 'fixture prefix-trap complete');
  });

  test(
    'A17-12 explicit deck list actual APKG boundary without descendant expansion',
    () async {
      final watch = Stopwatch()..start();
      progress(watch, 'seed explicit-parent-only start');
      await _fixture((f) async {
        progress(watch, 'seed explicit-parent-only complete');
        // Explicit deckIds is a Dart internal list, not Core ExportLimit.DeckId.
        progress(watch, 'export explicit-parent-only start');
        await f.export(
          'explicit-parent-only',
          ApkgExportLimit(deckIds: [f.decks['P']!]),
          {'P'},
          {'P'},
        );
        progress(watch, 'export explicit-parent-only complete');
        progress(watch, 'export explicit-child-sibling start');
        await f.export(
          'explicit-child-sibling',
          ApkgExportLimit(deckIds: [f.decks['C']!, f.decks['S']!]),
          {'C', 'S', 'R'},
          {'P', 'C', 'S', 'O'},
        );
        progress(watch, 'export explicit-child-sibling complete');
        progress(watch, 'cold explicit-parent-only 1 start');
        await f.cold();
        progress(watch, 'cold explicit-parent-only 1 complete');
      });
      progress(watch, 'fixture explicit-parent-only complete');
    },
  );

  test(
    'A17-12 other and filtered current membership actual APKG boundary',
    () async {
      final watch = Stopwatch()..start();
      progress(watch, 'seed other start');
      await _fixture((f) async {
        progress(watch, 'seed other complete');
        progress(watch, 'export other start');
        await f.export('other', f.limit('O'), {'O', 'R'}, {'O', 'P', 'C'});
        progress(watch, 'export other complete');
        // Pinned DeckIdWithChildren selects current did only. F was moved
        // from C; selection of F retains the actual odid home and ancestors.
        progress(watch, 'export filtered-current start');
        await f.export(
          'filtered-current',
          f.limit('F'),
          {'F'},
          {'F', 'C', 'P'},
        );
        progress(watch, 'export filtered-current complete');
        progress(watch, 'cold other 1 start');
        await f.cold();
        progress(watch, 'cold other 1 complete');
      });
      progress(watch, 'fixture other complete');
    },
  );

  test(
    'A17-12 valid empty invalid/ambiguous limits and recovery no source changes',
    () async {
      await _fixture((f) async {
        // Core gather skips a selected empty deck and its descendants with no
        // card; Core's minimal collection keeps an independent Default shell.
        // Existing Dart prune omits unused Default. This oracle checks the
        // gathered payload and exact existing Dart shell, not byte parity.
        await f.export('empty', f.limit('E'), {}, {});
        await f.export('explicit-empty', ApkgExportLimit(deckIds: []), {}, {});
        final absent = Int64(987654321);
        expect(f.storage.decks.getDeck(absent), isNull);
        await f.reject(ApkgExportLimit(deckId: absent), 'deckId');
        await f.reject(
          ApkgExportLimit(deckIds: [f.decks['P']!, absent]),
          'deckIds',
        );
        expect(
          () => ApkgExportLimit(deckId: f.decks['P'], deckIds: [f.decks['C']!]),
          throwsA(isA<ArgumentError>()),
        );
        await f.assertSource();
        await f.export(
          'after-invalid',
          f.limit('C'),
          {'C', 'G', 'R'},
          {'P', 'C', 'G', 'O'},
        );
        await f.cold();
      });
    },
  );

  test('A17-12 legacy layout scheduling-off filtered scope control', () async {
    await _fixture((f) async {
      // One layout/option control, not exhaustive A17-11 validation.
      await f.export(
        'filtered-legacy-reset',
        f.limit('F'),
        {'F'},
        {'F'},
        options: const ApkgExportOptions(
          withScheduling: false,
          withDeckConfigs: true,
          withMedia: true,
          legacy: true,
        ),
      );
      await f.cold();
    });
  });
}

Future<void> _fixture(Future<void> Function(_Fixture) body) async {
  final directory = await Directory.systemTemp.createTemp('anki-a1712-');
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
      stderr.writeln('A17-12 secondary close error: $secondary\n$secondStack');
    }
    stderr.writeln('A17-12 retained disposable fixture: ${directory.path}');
    Error.throwWithStackTrace(error, stack);
  }
}

final class _Fixture {
  _Fixture(this.directory);
  final Directory directory;
  Directory get media => Directory('${directory.path}/collection.media');
  String get path => '${directory.path}/collection.anki2';
  late CollectionSqliteStorage storage;
  late Database db;
  bool opened = false;
  final decks = <String, Int64>{};
  final deckNames = <String, String>{};
  final notes = <String, Int64>{};
  final cards = <String, List<Int64>>{};
  final types = <String, Int64>{};
  final mediaNames = <String, Set<String>>{};
  final mediaBytes = <String, List<int>>{};
  late Map<String, Object> baseline;
  late Map<String, Object> priorPositive;
  late Object ownerHistory;
  late int resetFilteredDue;
  static final nowMillis = DateTime.utc(2026, 5, 9, 13).millisecondsSinceEpoch;

  Future<void> open() async {
    // Keep the complete production native driver. The callback also runs
    // for detached export clones, so retain only the first connection per open.
    var captured = false;
    storage = await CollectionSqliteStorage.open(
      driver: nativeCollectionSqliteDriver(
        mediaStorage: DirectoryCollectionMediaStorage(media),
      ),
      options: CollectionSqliteOptions(
        configureConnection: (actual) {
          if (!captured) {
            db = actual as Database;
            captured = true;
          }
        },
      ),
      location: path,
      nowMillis: () => nowMillis,
    );
    expect(captured, isTrue);
    opened = true;
    expect(verifyNativeCustomStudyPhysicalFile(db, path), isTrue);
  }

  Future<void> close() async {
    if (opened) {
      await storage.close();
      opened = false;
    }
  }

  Future<void> seed() async {
    await media.create();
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
    for (final (key, name) in [
      ('D', 'Default'),
      ('P', 'Parent'),
      ('C', 'Parent::Child'),
      ('G', 'Parent::Child::Grand'),
      ('S', 'Parent::Sibling'),
      ('U', 'Parent::Café'),
      ('E', 'Parent::Empty'),
      ('X', 'Parentish'),
      ('O', 'Other'),
    ]) {
      final deck = await storage.getOrCreateNormalDeck(name);
      expect(deck.name, name);
      expect(deck.kind, isA<NormalDeckKind>());
      decks[key] = deck.id;
      deckNames[key] = name;
    }
    expect(decks.values.toSet(), hasLength(decks.length));
    expect(decks['D'], Int64.ONE);
    // Actual name normalization/UniCase lookup on native storage.
    expect(
      (await storage.getOrCreateNormalDeck('pArEnT::cHiLd')).id,
      decks['C'],
    );
    expect(
      (await storage.getOrCreateNormalDeck('Parent::CAFE\u0301')).id,
      decks['U'],
    );
    final stock = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final basic = stock.singleWhere((t) => t.name == 'Basic');
    final reversed = stock.singleWhere(
      (t) => t.name == 'Basic (and reversed card)',
    );
    expect(basic.templates, hasLength(1));
    expect(reversed.templates, hasLength(2));
    var position = 20;
    var sequence = 0;
    for (final (key, home, queue) in [
      ('P', 'P', CardQueue.review),
      ('C', 'C', CardQueue.review),
      ('G', 'G', CardQueue.userBuried),
      ('S', 'S', CardQueue.suspended),
      ('U', 'U', CardQueue.schedBuried),
      ('X', 'X', CardQueue.review),
      ('O', 'O', CardQueue.review),
      ('D', 'D', CardQueue.review),
      ('F', 'C', CardQueue.review),
      ('R', 'C', CardQueue.review),
    ]) {
      final type = key == 'R' ? reversed : basic;
      final file = 'a1712-${key.toLowerCase()}.png';
      final shared = {'P', 'C', 'O', 'R'}.contains(key);
      mediaNames[key] = {file, if (shared) 'a1712-shared.png'};
      mediaBytes[file] = [sequence++, 0, 255, key.codeUnitAt(0)];
      final note = Note(
        notetypeId: type.id.value,
        guid: 'a1712-$key',
        fields: [
          'A17-12 $key <img src="$file">${shared ? '<img src="a1712-shared.png">' : ''}',
          'A17-12 answer $key',
        ],
        tags: key == 'F' ? ['kept', 'marked', 'leech'] : ['scope$key'],
      );
      expect(
        (await storage.addNoteToDeck(note, decks[home]!)).generatedCardCount,
        key == 'R' ? 2 : 1,
      );
      notes[key] = note.id;
      types[key] = type.id.value;
      final generated = (await storage.cardsOfNotes([note.id]))[note.id]!;
      expect(generated.map((c) => c.templateIdx), key == 'R' ? [0, 1] : [0]);
      cards[key] = generated.map((c) => c.id).toList();
      for (final c in generated) {
        final destination = key == 'R' && c.templateIdx == 1
            ? decks['O']!
            : decks[home]!;
        // Move the real second template card by public typed storage API.
        await storage.updateCard(
          Card.fromProto(
            c.toProto()
              ..deckId = destination
              ..ctype = CardType.review.value
              ..queue = queue.value
              ..due = position++
              ..interval = 8
              ..easeFactor = 2500
              ..reps = 3
              ..flags = 2,
          ),
        );
        final persisted = (await storage.getCard(c.id))!;
        expect(persisted.noteId, note.id);
        expect(persisted.templateIdx, c.templateIdx);
        expect(persisted.deckId, destination);
        expect(persisted.queue, queue);
        expect(persisted.ctype, CardType.review);
        expect(persisted.originalDeckId, Int64.ZERO);
        storage.restoreRevlogEntry(
          RevlogEntry(
            id: RevlogId(Int64(nowMillis + 100000 + sequence++)),
            cardId: c.id,
            usn: -1,
            buttonChosen: 3,
            interval: 8,
            lastInterval: 4,
            easeFactor: 2500,
            takenMillis: 1200,
            reviewKind: RevlogReviewKind.review,
          ),
        );
      }
    }
    expect(notes.values.toSet(), hasLength(10));
    expect(cards.values.expand((x) => x).toSet(), hasLength(11));
    mediaBytes['a1712-shared.png'] = [88, 0, 7];
    mediaBytes['a1712-unreferenced.bin'] = [99, 255, 0];
    for (final e in mediaBytes.entries) {
      await File('${media.path}/${e.key}').writeAsBytes(e.value);
    }
    expect((await storage.listMedia()).toSet(), mediaBytes.keys.toSet());
    final home = (await storage.getCard(cards['F']!.single))!;
    final moved = await storage.buildFilteredDeck(
      dp.FilteredDeckForUpdate(
        id: Int64.ZERO,
        name: 'Filtered current',
        config: dp.Deck_Filtered(reschedule: true)
          ..searchTerms.add(
            dp.Deck_Filtered_SearchTerm(
              search: 'nid:${notes['F']}',
              limit: 1,
              order: dp.Deck_Filtered_SearchTerm_Order.ADDED,
            ),
          ),
        allowEmpty: false,
      ),
    );
    expect(moved.cardsMoved, 1);
    decks['F'] = moved.deckId;
    deckNames['F'] = 'Filtered current';
    final actual = (await storage.getCard(cards['F']!.single))!;
    expect(actual.deckId, decks['F']);
    expect(actual.originalDeckId, decks['C']);
    expect(actual.originalDue, home.due);
    expect(actual.due, -100000);
    expect(actual.queue, home.queue);
    expect(storage.decks.getDeck(decks['F']!)!.kind, isA<FilteredDeckKind>());
    expect(
      db
          .select('SELECT id FROM cards WHERE did=?', [decks['F']!.toInt()])
          .single
          .columnAt(0)
          .toString(),
      cards['F']!.single.toString(),
    );
    expect((await storage.getCard(cards['R']!.first))!.deckId, decks['C']);
    expect((await storage.getCard(cards['R']!.last))!.deckId, decks['O']);
    expect(db.select('SELECT count(*) FROM revlog').single.columnAt(0), 11);
    expect(
      db.select('SELECT id FROM cards WHERE did=?', [decks['E']!.toInt()]),
      isEmpty,
    );
    await storage.selectDeck(decks['P']!);
    await storage.extendCustomStudyLimits(decks['O']!, newDelta: 1);
    priorPositive = await _raw(db, media);
    await storage.undoLastCollectionOperation();
    expect(storage.canRedoCollectionOperation, isTrue);
    final pos =
        db
                .select(
                  'SELECT extract_original_position(data) FROM cards WHERE id=?',
                  [cards['F']!.single.toInt()],
                )
                .single
                .columnAt(0)
            as int?;
    resetFilteredDue =
        pos ?? (storage.readCollectionConfigInt64('nextPos')?.toInt() ?? 1);
    ownerHistory = history();
    baseline = await _raw(db, media);
  }

  ApkgExportLimit limit(String key) => ApkgExportLimit(deckId: decks[key]!);
  Object history() => [
    storage.canUndoCollectionOperation,
    storage.canRedoCollectionOperation,
    storage.collectionUndoLabel,
    storage.collectionRedoLabel,
    storage.collectionUndoGeneration,
    storage.collectionUndoLastStep,
    storage.collectionUndoHasEntryAtCurrentGeneration,
    storage.collectionUndoIsCustom,
    storage.collectionRedoIsCustom,
    for (final group in [
      storage.collectionUndoChanges,
      storage.collectionRedoChanges,
    ])
      List<Object?>.unmodifiable([
        for (final c in group)
          List<Object?>.unmodifiable([
            c.kind,
            c.variant,
            c.table,
            _freeze(c.columns),
            c.operation,
            _freeze(c.before),
            _freeze(c.after),
          ]),
      ]),
  ];

  Future<void> assertMediaApi() async {
    expect((await storage.listMedia()).toSet(), mediaBytes.keys.toSet());
    for (final e in mediaBytes.entries) {
      final stream = await storage.readMedia(e.key);
      expect(stream, isNotNull, reason: e.key);
      final actual = BytesBuilder(copy: true);
      await for (final chunk in stream!) {
        actual.add(chunk);
      }
      expect(actual.takeBytes(), e.value, reason: e.key);
    }
  }

  Future<void> assertHistoryReplay() async {
    await assertSource();
    expect(priorPositive, isNot(equals(baseline)));
    expect(storage.canRedoCollectionOperation, isTrue);
    await storage.redoLastCollectionOperation();
    expect(await _raw(db, media), priorPositive);
    expect(storage.canUndoCollectionOperation, isTrue);
    await storage.undoLastCollectionOperation();
    expect(await _raw(db, media), baseline);
    expect(storage.canRedoCollectionOperation, isTrue);
    // Real replay advances history generation/counter. Retain new baseline.
    ownerHistory = history();
    await assertSource();
  }

  Future<void> assertSource() async {
    expect(db.autocommit, isTrue);
    expect(await _raw(db, media), baseline);
    expect(history(), ownerHistory);
    await assertMediaApi();
    expect(storage.currentDeckId, decks['P']);
  }

  Future<void> reject(ApkgExportLimit limit, String field) async {
    final before = await _raw(db, media);
    final beforeHistory = history();
    // Unknown deck IDs reject inside a real detached backup; not a claim
    // that no temporary snapshot was created.
    await expectLater(
      storage.exportApkg(limit: limit, options: _scheduled),
      throwsA(
        isA<ArgumentError>()
            .having((e) => e.name, 'name', field)
            .having((e) => e.message, 'message', contains('unknown deck ID')),
      ),
    );
    expect(await _raw(db, media), before);
    expect(history(), beforeHistory);
    await assertSource();
  }

  Future<void> export(
    String label,
    ApkgExportLimit? limit,
    Set<String> expectedNotes,
    Set<String> expectedDecks, {
    ApkgExportOptions options = _scheduled,
  }) async {
    await assertSource();
    final bytes = await storage.exportApkg(limit: limit, options: options);
    expect(bytes, isNotEmpty);
    await File('${directory.path}/$label.apkg').writeAsBytes(bytes);
    final zip = ZipDecoder().decodeBytes(bytes);
    final names = zip.files.map((f) => f.name).toList();
    expect(names.toSet(), hasLength(names.length));
    final expectedMedia = expectedNotes
        .expand((key) => mediaNames[key]!)
        .toSet();
    expect(names.toSet(), {
      'collection.anki2',
      'meta',
      'media',
      options.legacy ? 'collection.anki21' : 'collection.anki21b',
      for (var i = 0; i < expectedMedia.length; i++) '$i',
    });
    Uint8List content(String name) {
      final file = zip.findFile(name);
      expect(file, isNotNull, reason: '$label $name');
      return Uint8List.fromList(file!.content as List<int>);
    }

    final metadata = ip.PackageMetadata.fromBuffer(content('meta'));
    expect(
      metadata.version,
      options.legacy
          ? ie.PackageMetadata_Version.VERSION_LEGACY_2
          : ie.PackageMetadata_Version.VERSION_LATEST,
    );
    final observed = <String, List<int>>{};
    if (options.legacy) {
      final map =
          jsonDecode(utf8.decode(content('media'))) as Map<String, dynamic>;
      expect(map.keys.toSet(), {
        for (var i = 0; i < expectedMedia.length; i++) '$i',
      });
      for (final e in map.entries) {
        expect(e.value, isA<String>());
        final name = e.value as String;
        expect(observed.containsKey(name), isFalse);
        observed[name] = content(e.key);
      }
    } else {
      final manifest = ip.MediaEntries.fromBuffer(zstdDecode(content('media')));
      expect(manifest.entries, hasLength(expectedMedia.length));
      for (final (i, e) in manifest.entries.indexed) {
        expect(observed.containsKey(e.name), isFalse);
        final raw = zstdDecode(content('$i'));
        expect(e.size, raw.length);
        expect(e.sha1, sha1.convert(raw).bytes);
        observed[e.name] = raw;
      }
    }
    expect(
      observed.keys.toSet(),
      expectedMedia,
      reason: '$label media boundary',
    );
    expect(observed, {
      for (final name in expectedMedia) name: mediaBytes[name]!,
    });
    expect(observed.containsKey('a1712-unreferenced.bin'), isFalse);

    final nids = expectedNotes.map((key) => notes[key]!.toString()).toSet();
    final cids = expectedNotes
        .expand((key) => cards[key]!)
        .map((id) => id.toString())
        .toSet();
    final dids = expectedDecks.map((key) => decks[key]!.toString()).toSet();
    final mids = expectedNotes.map((key) => types[key]!.toString()).toSet();
    final primary = options.legacy
        ? content('collection.anki21')
        : zstdDecode(content('collection.anki21b'));
    final pp = '${directory.path}/$label-primary.db';
    await File(pp).writeAsBytes(primary);
    final p = sqlite3.open(pp, mode: OpenMode.readOnly)
      ..createCollation(name: 'unicase', function: compareUniCase);
    late List<String> primaryIdentities;
    late List<String> primaryNotes;
    late List<String> primaryRevlog;
    late Map<String, Object> primaryModels;
    try {
      expect(p.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      expect(p.select('SELECT ver FROM col').single.columnAt(0), 18);
      expect(_ids(p, 'notes'), nids, reason: '$label notes');
      expect(_ids(p, 'cards'), cids, reason: '$label cards');
      expect(_ids(p, 'decks'), dids, reason: '$label decks');
      expect(_ids(p, 'notetypes'), mids);
      expect(
        p
            .select('SELECT name FROM decks')
            .map((r) => (r['name'] as String).replaceAll('\x1f', '::'))
            .toSet(),
        expectedDecks.map((key) => deckNames[key]!).toSet(),
      );
      expect(
        p
            .select('SELECT id,did,odid FROM cards')
            .every(
              (r) =>
                  dids.contains(r['did'].toString()) &&
                  (r['odid'].toString() == '0' ||
                      dids.contains(r['odid'].toString())),
            ),
        isTrue,
      );
      for (final table in [
        'notes',
        'cards',
        'notetypes',
        'fields',
        'templates',
        'decks',
        'deck_config',
        'revlog',
      ]) {
        final original = baseline[table]! as List;
        final actual = _physicalTable(p, table);
        expect(actual[0], original[0], reason: '$label $table schema');
        final (column, ids) = switch (table) {
          'notes' => ('id', nids),
          'cards' => ('id', cids),
          'decks' => ('id', dids),
          'notetypes' => ('id', mids),
          'fields' || 'templates' => ('ntid', mids),
          'revlog' => ('cid', cids),
          'deck_config' => ('id', {'1'}),
          _ => throw StateError(table),
        };
        final wanted = _filterRows(original, column, ids);
        if (options.withScheduling ||
            [
              'notetypes',
              'fields',
              'templates',
              'deck_config',
            ].contains(table)) {
          expect(
            actual[1],
            wanted,
            reason: '$label $table exact physical rows',
          );
        } else if (table == 'revlog') {
          expect(actual[1], isEmpty);
        } else if (table == 'notes') {
          expect(
            actual[1],
            wanted
                .map(
                  (r) => jsonEncode(
                    _decodeRow(r)
                      ..['tags'] = ['text', _hex(utf8.encode('kept'))],
                  ),
                )
                .toList()
              ..sort(),
          );
        } else if (table == 'cards') {
          final a = (actual[1] as List<String>).map(_decodeRow).toList();
          final w = wanted.map(_decodeRow).toList();
          expect(a, hasLength(1));
          expect(w, hasLength(1));
          final reset = <String, Object?>{
            for (final name in [
              'type',
              'queue',
              'ivl',
              'factor',
              'reps',
              'lapses',
              'left',
              'odue',
              'odid',
              'flags',
            ])
              name: ['integer', '0'],
            'due': ['integer', resetFilteredDue.toString()],
          };
          for (final e in reset.entries) {
            expect(a.single[e.key], e.value, reason: '$label ${e.key}');
          }
          // Scheduling-off card-data transformation has separate old tests.
          // Preserve every unlisted physical column for this scope control.
          for (final n in [...reset.keys, 'data']) {
            a.single.remove(n);
            w.single.remove(n);
          }
          expect(a.single, w.single);
        } else if (table == 'decks') {
          final row = p.select('SELECT common,kind FROM decks').single;
          final kind = dp.Deck_KindContainer.fromBuffer(
            row['kind'] as List<int>,
          );
          expect(kind.hasNormal(), isTrue);
          expect(kind.normal.configId, Int64.ONE);
          expect(
            dp.Deck_Common.fromBuffer(
              row['common'] as List<int>,
            ).writeToBuffer(),
            isEmpty,
          );
          final a = (actual[1] as List<String>).map(_decodeRow).single;
          final w = wanted.map(_decodeRow).single;
          for (final n in ['common', 'kind']) {
            a.remove(n);
            w.remove(n);
          }
          expect(a, w);
        }
      }
      expect(p.select('SELECT count(*) FROM tags').single.columnAt(0), 0);
      expect(p.select('SELECT count(*) FROM config').single.columnAt(0), 0);
      expect(p.select('SELECT count(*) FROM graves').single.columnAt(0), 0);
      primaryIdentities = _cardIdentities(p);
      primaryNotes = _noteIdentities(p);
      primaryRevlog = _revlogIdentities(p);
      primaryModels = {
        for (final r in p.select('SELECT id,name FROM notetypes ORDER BY id'))
          r['id'].toString(): [
            r['name'],
            for (final table in ['fields', 'templates'])
              p
                  .select(
                    'SELECT ord,name FROM $table WHERE ntid=? ORDER BY ord',
                    [r['id']],
                  )
                  .map((row) => row.values.toList())
                  .toList(),
          ],
      };
      expect(primaryModels.keys.toSet(), mids);
      expect(_ids(p, 'deck_config'), {'1'});
    } finally {
      p.close();
    }
    // Independently inspect the compatibility database, never confuse it
    // with the primary current/legacy payload or allow hidden extra IDs.
    final cp = '${directory.path}/$label-compat.db';
    await File(cp).writeAsBytes(content('collection.anki2'));
    final c = sqlite3.open(cp, mode: OpenMode.readOnly)
      ..createCollation(name: 'unicase', function: compareUniCase);
    try {
      expect(c.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      expect(c.select('SELECT ver FROM col').single.columnAt(0), 11);
      expect(_ids(c, 'notes'), nids);
      expect(_ids(c, 'cards'), cids);
      expect(_cardIdentities(c), primaryIdentities);
      expect(_noteIdentities(c), primaryNotes);
      expect(_revlogIdentities(c), primaryRevlog);
      expect(
        c
            .select('SELECT cid FROM revlog')
            .every((r) => cids.contains(r['cid'].toString())),
        isTrue,
      );
      if (!options.withScheduling) expect(primaryRevlog, isEmpty);
      final models =
          jsonDecode(
                c.select('SELECT models FROM col').single.columnAt(0) as String,
              )
              as Map<String, dynamic>;
      expect(models.keys.toSet(), mids);
      final legacyModels = <String, Object>{};
      for (final e in models.entries) {
        final model = e.value as Map<String, dynamic>;
        expect(model['id'].toString(), e.key);
        legacyModels[e.key] = [
          model['name'],
          for (final key in ['flds', 'tmpls'])
            (model[key] as List).map((row) {
              final item = row as Map<String, dynamic>;
              return [item['ord'], item['name']];
            }).toList(),
        ];
      }
      expect(legacyModels, primaryModels);
      final configs =
          jsonDecode(
                c.select('SELECT dconf FROM col').single.columnAt(0) as String,
              )
              as Map<String, dynamic>;
      expect(configs.keys.toSet(), {'1'});
      final legacyDecks =
          jsonDecode(
                c.select('SELECT decks FROM col').single.columnAt(0) as String,
              )
              as Map<String, dynamic>;
      expect(legacyDecks.keys.toSet(), dids);
      expect(
        legacyDecks.values
            .map((d) => (d as Map<String, dynamic>)['name'])
            .toSet(),
        expectedDecks.map((key) => deckNames[key]!).toSet(),
      );
    } finally {
      c.close();
    }
    await assertSource();
  }

  Future<void> cold() async {
    await assertSource();
    // Native storage locks exclusively: close the actual owner, then
    // independent physical read-only quick_check/raw12/media and reopen.
    await close();
    final coldDb = sqlite3.open(path, mode: OpenMode.readOnly)
      ..createCollation(name: 'unicase', function: compareUniCase);
    try {
      expect(coldDb.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      expect(await _raw(coldDb, media), baseline);
    } finally {
      coldDb.close();
    }
    await open();
    expect(await _raw(db, media), baseline);
    // Process-local undo history belongs to the new owner after actual close.
    ownerHistory = history();
    await assertMediaApi();
    expect(storage.currentDeckId, decks['P']);
  }
}

Set<String> _ids(Database db, String table) =>
    db.select('SELECT id FROM $table').map((r) => r['id'].toString()).toSet();
List<String> _cardIdentities(Database db) => db
    .select('SELECT id,nid,did,ord,odid FROM cards ORDER BY id')
    .map((r) => jsonEncode(r.values.map((v) => v.toString()).toList()))
    .toList();
List<String> _noteIdentities(Database db) => db
    .select('SELECT id,guid,mid FROM notes ORDER BY id')
    .map((r) => jsonEncode(r.values.map((v) => v.toString()).toList()))
    .toList();
List<String> _revlogIdentities(Database db) => db
    .select('SELECT id,cid FROM revlog ORDER BY id')
    .map((r) => jsonEncode(r.values.map((v) => v.toString()).toList()))
    .toList();

// Independent immutable copies of history row/cell arrays, including bytes.
Object? _freeze(Object? value) {
  if (value is List) {
    return List<Object?>.unmodifiable(value.map(_freeze));
  }
  if (value is Map) {
    return Map<Object?, Object?>.unmodifiable({
      for (final e in value.entries) _freeze(e.key): _freeze(e.value),
    });
  }
  if (value == null ||
      value is num ||
      value is bool ||
      value is String ||
      value is Int64 ||
      value is BigInt ||
      value is Enum)
    return value;
  throw StateError('Unexpected history cell type ${value.runtimeType}');
}

String _hex(List<int> b) =>
    b.map((v) => v.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
Map<String, dynamic> _decodeRow(String r) =>
    jsonDecode(r) as Map<String, dynamic>;
List<String> _filterRows(List table, String col, Set<String> ids) =>
    (table[1] as List<String>).where((r) {
      final cell = _decodeRow(r)[col] as List;
      expect(cell.first, 'integer');
      return ids.contains(cell[1]);
    }).toList()..sort();

Future<Map<String, Object>> _raw(Database db, Directory media) async {
  expect(db.select('PRAGMA quick_check').single.columnAt(0), 'ok');
  final result = <String, Object>{
    for (final t in _tables) t: _physicalTable(db, t),
  };
  result['schema'] = db
      .select(
        'SELECT type,name,tbl_name,sql FROM sqlite_schema ORDER BY type,name,tbl_name',
      )
      .map((r) => r.values.toList())
      .toList();
  final files = <String, Object>{};
  await for (final entry in media.list(followLinks: false)) {
    expect(entry, isA<File>());
    final file = entry as File;
    final s = await file.stat();
    files[file.uri.pathSegments.last] = [
      s.size,
      s.modified.microsecondsSinceEpoch,
      await file.readAsBytes(),
    ];
  }
  result['media'] = files;
  return result;
}

// Exact source and primary payload storage classes; SQLite TEXT/BLOB bytes,
// exact integers and IEEE REAL bits. Independent table/schema inventories.
List<Object> _physicalTable(Database db, String table) {
  final schema = db.select('PRAGMA table_info($table)');
  final names = schema.map((r) => r['name'] as String).toList();
  expect(names, isNotEmpty);
  expect(names.toSet(), hasLength(names.length));
  final select = <String>[];
  for (final name in names) {
    expect(name, matches(RegExp(r'^[a-zA-Z_][a-zA-Z_0-9]*$')));
    final q = '"$name"';
    select.add('typeof($q)');
    select.add(
      "CASE WHEN typeof($q) IN ('text','blob') "
      'THEN hex($q) ELSE $q END',
    );
  }
  final rows = db.select('SELECT ${select.join(', ')} FROM $table NOT INDEXED');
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
  return [schema.map((r) => r.values.toList()).toList(), encoded..sort()];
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
