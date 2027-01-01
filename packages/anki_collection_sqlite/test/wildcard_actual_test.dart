// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_search_parser/anki_search_parser.dart';
import 'package:anki_search_sql/anki_search_sql.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  final classes = <String, Map<String, Set<String>>>{
    'ordinary LIKE': {
      'te*st': {'A', 'B', 'C', 'D', 'E', 'I'},
      'te**st': {'A', 'B', 'C', 'D', 'E', 'I'},
      'te_st': {'B', 'C', 'D'},
      r'te\*st': {'B'},
      r'te\_st': {'C'},
      r'te\\*st': {'D', 'I'},
      r'te\\\*st': {'I'},
      '100%': {'A'},
      '"a.b"': {'F'},
      '"te*st"': {'A', 'B', 'C', 'D', 'E', 'I'},
      '😀': {'B', 'J'},
      'CAFÉ': {},
      'café': {'F'},
    },
    'named field value and ordinal': {
      'Straße:te*': {'A', 'B', 'C', 'D', 'I'},
      'Straße:*st': {'A', 'B', 'C', 'D', 'I'},
      'Straße:te**st': {'A', 'B', 'C', 'D', 'I'},
      'Straße:te_st': {'B', 'C', 'D'},
      r'Straße:te\*st': {'B'},
      r'Straße:te\_st': {'C'},
      r'Straße:te\\*st': {'D', 'I'},
      r'Straße:te\\\*st': {'I'},
      r'F\_ield:100%': {'A'},
      'F*:"hidden text"': {'E'},
      'F_:100%': {},
      r'F*:re:^100%$': {'A'},
      'Straße:_*': {'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'},
      r'F*:re:^$': {'G'},
      r'*:re:^😀$': {'B'},
      '*:😀': {'B'},
      '*:_': {'B', 'G'},
      '*:x_y': {'J'},
      '*:x__y': {},
      '*:q_': {'H', 'J'},
      '*:q__': {},
      '*:a%b': {'H'},
    },
    'exact field Unicode full folding': {
      'STRASSE:te*': {'A', 'B', 'C', 'D', 'I'},
      'STRASS*:te*': {},
    },
    'notetype and template exact vs glob': {
      'note:STRASSE': {'A', 'B', 'C', 'D', 'E', 'G', 'H', 'I', 'J'},
      r'note:Café\*Type': {'F'},
      'note:"Cafe\u0301*Type"': {'F'},
      'note:STRASS*': {},
      'card:STRASSE': {'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'},
      r'card:F\*Card': {'F'},
      'card:F*': {'F'},
      'card:STRASS*': {},
    },
    'deck hierarchy and original filtered deck': {
      'deck:Parent': {'A', 'B', 'C'},
      'deck:Parent::Child': {'B', 'C'},
      'deck:Par*::Ch_ld': {'B', 'C'},
      'deck:Parent*': {'A', 'B', 'C', 'D'},
      'deck:filtered': {'C'},
      r'deck:Literal\*': {'E'},
      'deck:Literal_': {'E', 'H'},
      r'deck:Literal\_': {'H'},
      r'deck:Literal\\*': {'I'},
      'deck:Deck.%': {'J'},
      'deck:*': {'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'},
      'deck:Straße': {'F'},
      'deck:STRASSE': {},
    },
    'tag hierarchy and literal wildcard': {
      'tag:alpha': {'A', 'B'},
      'tag:alpha*': {'A', 'B', 'C'},
      'tag:a*b': {'A', 'D', 'E', 'I'},
      'tag:a_b': {'A', 'D', 'E', 'I'},
      r'tag:a\\b': {'I'},
      r'tag:a\*b': {'D'},
      r'tag:a\_b': {'E'},
      'tag:"alpha beta"': {},
      'tag:none': {'F', 'G', 'J'},
      'tag:*': {'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'},
      'tag:CAFÉ': {'C'},
      'tag:"Cafe\u0301"': {'C'},
      'tag:a.b': {'A'},
    },
  };
  for (final entry in classes.entries) {
    test('A10-10 actual SQLite ${entry.key} and cold IDs', () async {
      final f = await _Fixture.create();
      try {
        final before = await f.closeAndRead();
        await f.open();
        final firstErrors = await f.check(entry.value);
        expect(await f.closeAndRead(), before);
        await f.open();
        final coldErrors = await f.check(entry.value);
        expect(await f.closeAndRead(), before);
        expect([...firstErrors, ...coldErrors], isEmpty);
      } catch (error, stack) {
        await f.closeAfterFailure();
        Error.throwWithStackTrace(error, stack);
      }
      await f.dispose();
    });
  }

  test(
    'A10-10 actual template ordinal and notes dedup, configured NFC',
    () async {
      final f = await _Fixture.create();
      try {
        final before = await f.closeAndRead();
        await f.open();
        expect(await f.search('card:F*', SearchResultType.cards), [
          f.cards['F']![1],
        ]);
        expect(
          await f.search('card:*', SearchResultType.notes),
          unorderedEquals(f.notes.values),
        );
        expect(
          await f.search('card:*', SearchResultType.cards),
          unorderedEquals(f.cards.values.expand((ids) => ids)),
        );
        // Browser compile defaults are not full statistics context.
        const query = 'cafe\u0301';
        expect(await f.search(query, SearchResultType.notes), isEmpty);
        final configured = await f.storage.statisticsCards(query);
        expect(
          configured.keys.map((id) => BigInt.parse(id.toString())),
          unorderedEquals(f.cards['F']!),
        );
        expect(await f.search('"hidden text"', SearchResultType.notes), [
          f.notes['E']!,
        ]);
        expect(await f.storage.statisticsCards('"hidden text"'), isEmpty);
        expect(
          (await f.storage.statisticsCards(
            r'F\_ield:"hidden text"',
          )).keys.map((id) => BigInt.parse(id.toString())),
          unorderedEquals(f.cards['E']!),
        );
        expect(await f.closeAndRead(), before);
      } catch (error, stack) {
        await f.closeAfterFailure();
        Error.throwWithStackTrace(error, stack);
      }
      await f.dispose();
    },
  );
}

final class _Fixture {
  _Fixture(this.directory);
  final Directory directory;
  String get path => '${directory.path}/collection.anki2';
  Directory get mediaDirectory =>
      Directory('${directory.path}/collection.media');
  late CollectionSqliteStorage storage;
  bool opened = false;
  final notes = <String, BigInt>{};
  final cards = <String, List<BigInt>>{};

  static Future<_Fixture> create() async {
    final f = _Fixture(await Directory.systemTemp.createTemp('anki-a10-10-'));
    try {
      await f.mediaDirectory.create();
      await File(
        '${f.mediaDirectory.path}/control.bin',
      ).writeAsBytes([0, 255, 1]);
      await f.open();
      var random = BigInt.one;
      BigInt nextRandom() => random += BigInt.one;
      await openOrCreateCollection(
        f.storage,
        CollectionSqliteInitializationCallbacks(
          storage: f.storage,
          text: _Text(),
          migrations: CollectionSqliteMigrationCallbacks(
            storage: f.storage,
            randomU64: nextRandom,
          ),
          localMinutesWest: (_) => 0,
          randomU64: nextRandom,
          clock: () => DateTime.utc(2026, 5, 9, 12),
        ),
        serverMode: false,
      );
      await f.storage.writeCollectionConfig('normalize_note_text', true);
      final types = await f.storage.getNotetypesByIds(
        await f.storage.getAllNotetypeIds(),
      );
      final basic = types.singleWhere((type) => type.name == 'Straße');
      final reversed = types.singleWhere((type) => type.name == 'Café*Type');
      expect(basic.fields.map((field) => field.name), ['Straße', 'F_ield']);
      expect(basic.templates.map((template) => template.name), ['Straße']);
      expect(reversed.fields.map((field) => field.name), ['Straße', 'F_ield']);
      expect(reversed.templates.map((template) => template.name), [
        'Straße',
        'F*Card',
      ]);
      for (final (key, deck, front, back, tags) in const [
        ('A', 'Parent', 'test', '100%', ['alpha', 'a.b']),
        ('B', 'Parent::Child', 'te*st', '😀', ['alpha::child']),
        ('C', 'Parent::Child', 'te_st', 'control', ['alphabet', 'café']),
        ('D', 'ParentSibling', r'te\st', 'control', ['a*b']),
        ('E', 'Literal*', 'prefix test suffix', 'hidden text', ['a_b']),
        ('F', 'Straße', 'other', 'café a.b', <String>[]),
        ('G', 'Control', 'q', '', <String>[]),
        ('H', 'Literal_', 'q\u0301', 'a%b', ['a', 'b']),
        ('I', r'Literal\Path', r'te\*st', 'slash', [r'a\b']),
        ('J', 'Deck.%', 'x😀y', 'q\u0301', <String>[]),
      ]) {
        final did = (await f.storage.getOrCreateNormalDeck(deck)).id;
        final type = key == 'F' ? reversed : basic;
        final note = Note(
          notetypeId: type.id.value,
          guid: 'wildcard-$key',
          fields: [front, back],
          tags: tags,
        );
        final added = await f.storage.addNoteToDeck(note, did);
        expect(added.generatedCardCount, type.templates.length);
        f.notes[key] = BigInt.parse(note.id.toString());
        final actual = (await f.storage.cardsOfNotes([note.id]))[note.id]!;
        expect(
          actual.map((card) => card.templateIdx),
          orderedEquals(List<int>.generate(type.templates.length, (i) => i)),
        );
        f.cards[key] = actual
            .map((card) => BigInt.parse(card.id.toString()))
            .toList();
      }
      // Genuine filtered-deck movement, not editing odid or fabricating rows.
      final targetCard = Int64.parseInt(f.cards['C']!.single.toString());
      final beforeMove = (await f.storage.getCard(targetCard))!;
      expect(beforeMove.originalDeckId, Int64.ZERO);
      final moved = await f.storage.buildFilteredDeck(
        proto.FilteredDeckForUpdate(
          id: Int64.ZERO,
          name: 'Filtered control',
          config: proto.Deck_Filtered(reschedule: false)
            ..searchTerms.add(
              proto.Deck_Filtered_SearchTerm(
                search: 'nid:${f.notes['C']}',
                limit: 10,
                order: proto.Deck_Filtered_SearchTerm_Order.RANDOM,
              ),
            ),
          allowEmpty: false,
        ),
      );
      expect(moved.cardsMoved, 1);
      final afterMove = (await f.storage.getCard(targetCard))!;
      expect(afterMove.deckId, moved.deckId);
      expect(afterMove.originalDeckId, beforeMove.deckId);
      expect(afterMove.originalDue, beforeMove.due);
      expect(afterMove.noteId, beforeMove.noteId);
      expect(afterMove.templateIdx, beforeMove.templateIdx);
      expect(afterMove.reps, beforeMove.reps);
      expect(afterMove.lapses, beforeMove.lapses);
      // Fixture-only setup of a valid field visibility protobuf. There is no
      // ordinary protected editor API for changing this flag in this scope.
      // The real storage has been closed before editing this disposable file,
      // and all read-only comparisons begin AFTER this explicit setup.
      final hidden = basic.fields[1].config.deepCopy()
        ..excludeFromSearch = true;
      await f.storage.close();
      f.opened = false;
      final setup = sqlite3.open(f.path)
        ..createCollation(name: 'unicase', function: compareUniCase);
      try {
        final mid = basic.id.value.toInt();
        final oldRows = setup.select(
          'SELECT config FROM fields WHERE ntid=? AND ord=?',
          [mid, 1],
        );
        expect(oldRows, hasLength(1));
        expect(
          oldRows.single.columnAt(0),
          basic.fields[1].config.writeToBuffer(),
        );
        setup.execute('UPDATE fields SET config=? WHERE ntid=? AND ord=?', [
          hidden.writeToBuffer(),
          mid,
          1,
        ]);
        expect(setup.updatedRows, 1);
      } finally {
        setup.close();
      }
      await f.open();
      final reopened = (await f.storage.getNotetypesByIds([basic.id])).single;
      expect(reopened.fields[1].config.writeToBuffer(), hidden.writeToBuffer());
      return f;
    } catch (error, stack) {
      await f.closeAfterFailure();
      Error.throwWithStackTrace(error, stack);
    }
  }

  Future<void> open() async {
    storage = await CollectionSqliteStorage.open(
      driver: nativeCollectionSqliteDriver(
        mediaStorage: DirectoryCollectionMediaStorage(mediaDirectory),
      ),
      location: path,
      nowMillis: () => DateTime.utc(2026, 5, 9, 13).millisecondsSinceEpoch,
    );
    opened = true;
  }

  Future<List<BigInt>> search(String query, SearchResultType mode) async {
    final parsed = parse(query);
    final plan = compileSearchSqlWithSort(
      parsed.length == 1 ? parsed.single : GroupNode(parsed),
      resultType: mode,
      fieldSearchContext: await storage.resolveFieldSearchContext(),
      sortOrder: SearchSqlSortOrder.custom(
        mode == SearchResultType.cards ? 'c.id' : 'n.id',
      ),
    );
    return storage.executeSearchPlan(plan);
  }

  Future<List<String>> check(Map<String, Set<String>> cases) async {
    final failures = <String>[];
    for (final entry in cases.entries) {
      final expectedNotes = entry.value.map((key) => notes[key]!).toSet();
      // Template searches match individual ordinals, not all cards of a
      // matching note. These expected card IDs are captured at real creation.
      final expectedCards = switch (entry.key) {
        'card:STRASSE' => entry.value.map((key) => cards[key]!.first).toSet(),
        r'card:F\*Card' || 'card:F*' => {cards['F']![1]},
        _ => entry.value.expand((key) => cards[key]!).toSet(),
      };
      for (final (mode, expected) in [
        (SearchResultType.notes, expectedNotes),
        (SearchResultType.cards, expectedCards),
      ]) {
        final actual = await search(entry.key, mode);
        if (actual.length != expected.length ||
            actual.toSet().length != actual.length ||
            !actual.toSet().containsAll(expected)) {
          failures.add(
            '${mode.name} ${entry.key}: expected $expected actual $actual',
          );
        }
      }
    }
    return failures;
  }

  Future<Map<String, Object>> closeAndRead() async {
    await storage.close();
    opened = false;
    final cold = sqlite3.open(path, mode: OpenMode.readOnly)
      ..createCollation(name: 'unicase', function: compareUniCase);
    try {
      expect(cold.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      return {
        for (final table in const [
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
        ])
          table: _physicalTable(cold, table),
        'media': await _mediaRaw(),
      };
    } finally {
      cold.close();
    }
  }

  static Object _physicalTable(Database db, String table) {
    final columns = db.select('PRAGMA table_info($table)');
    expect(columns, isNotEmpty);
    final names = columns.map((row) => row['name'] as String).toList();
    expect(names.toSet(), hasLength(names.length));
    final selected = <String>[];
    for (final name in names) {
      expect(name, matches(RegExp(r'^[a-zA-Z_][a-zA-Z_0-9]*$')));
      final quoted = '"$name"';
      selected.add('typeof($quoted)');
      // SQL HEX of actual TEXT bytes also preserves bytes that a Dart String
      // round-trip might normalize; REAL is never cast to text.
      selected.add(
        "CASE WHEN typeof($quoted) IN ('text','blob') "
        'THEN hex($quoted) ELSE $quoted END',
      );
    }
    final selectedList = selected.join(', ');
    final rows = db.select('SELECT $selectedList FROM $table NOT INDEXED');
    final encoded = <String>[];
    for (final row in rows) {
      final cells = <Object?>[];
      for (var index = 0; index < names.length; index++) {
        final type = row.columnAt(index * 2);
        final value = row.columnAt(index * 2 + 1);
        switch (type) {
          case 'null':
            expect(value, isNull);
            cells.add([type, null]);
          case 'integer':
            expect(value is int || value is BigInt, isTrue);
            cells.add([type, value.toString()]);
          case 'real':
            expect(value, isA<double>());
            final bits = ByteData(8)..setFloat64(0, value as double);
            cells.add([type, base64Encode(bits.buffer.asUint8List())]);
          case 'text':
          case 'blob':
            expect(value, isA<String>());
            expect(value as String, matches(RegExp(r'^(?:[0-9A-F]{2})*$')));
            cells.add([type, value]);
          default:
            fail('unknown SQLite storage class $type');
        }
      }
      encoded.add(jsonEncode(cells));
    }
    return {
      'schema': columns.map((row) => row.values.toList()).toList(),
      'count': db.select('SELECT count(*) FROM $table').single.columnAt(0),
      'rows': encoded..sort(),
    };
  }

  Future<Map<String, Object>> _mediaRaw() async {
    final result = <String, Object>{};
    await for (final entity in mediaDirectory.list(followLinks: false)) {
      expect(entity, isA<File>());
      final file = entity as File;
      final stat = await file.stat();
      result[file.uri.pathSegments.last] = [
        stat.size,
        stat.modified.microsecondsSinceEpoch,
        await file.readAsBytes(),
      ];
    }
    expect(result.keys, ['control.bin']);
    return result;
  }

  Future<void> closeAfterFailure() async {
    try {
      if (opened) {
        await storage.close();
        opened = false;
      }
    } catch (error, stack) {
      // Secondary cleanup failure must not obscure the real assertion.
      stderr.writeln('A10-10 secondary close failure: $error\n$stack');
    }
    stderr.writeln('A10-10 retained disposable fixture: ${directory.path}');
  }

  Future<void> dispose() async {
    if (opened) {
      await storage.close();
      opened = false;
    }
    await directory.delete(recursive: true);
  }
}

final class _Text implements CollectionInitialTextProvider {
  @override
  String get defaultDeckName => 'Default';
  @override
  StockNotetypeNames get stockNotetypeNames => const StockNotetypeNames(
    basic: 'Straße',
    basicTyping: 'Basic (type answer)',
    basicReversed: 'Café*Type',
    basicOptionalReversed: 'Basic (optional reversed card)',
    cloze: 'Cloze',
    frontField: 'Straße',
    backField: 'F_ield',
    addReverseField: 'Add Reverse',
    textField: 'Text',
    backExtraField: 'Back Extra',
    commentsField: 'Comments',
    cardOne: 'Straße',
    cardTwo: 'F*Card',
    imageOcclusion: 'Image Occlusion',
    occlusionsField: 'Occlusions',
    imageField: 'Image',
    headerField: 'Header',
    toggleMasks: 'Toggle Masks',
    errorLoadingImageOcclusion: 'Error loading Image Occlusion',
  );
}
