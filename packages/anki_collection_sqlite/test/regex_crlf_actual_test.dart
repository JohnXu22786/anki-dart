// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
import 'package:anki_collection_sqlite/src/regex_functions.dart';
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_search_parser/anki_search_parser.dart';
import 'package:anki_search_sql/anki_search_sql.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

// Rust regex 1.11.2 CRLF mode: either CR or LF delimits a line, but
// neither anchor matches between the CR and LF of one CRLF pair.
const _cases = <(String, String, bool)>[
  (r'(?mR)^$', 'a\r\nb', false),
  (r'(?mR:^x$)', 'x\n', true),
  (r'(?mR:^x$)', 'x\r', true),
  (r'(?mR:^x$)', 'a\rx\rb', true),
  (r'(?mR:^x$)', 'a\nx\nb', true),
  (r'(?mR:^x$)', 'a\r\nx\r\nb', true),
  (r'(?mR:^x$)', 'a\rx\nb', true),
  (r'(?mR)^$', 'a\rb', false),
  (r'(?mR)^$', 'a\nb', false),
  (r'(?mR)^$', 'a\r\rb', true),
  (r'(?mR)^$', 'a\n\nb', true),
  (r'(?mR)^$', 'a\r\n\r\nb', true),
  (r'(?mR)^$', '', true),
  (r'(?mR)^$', '😀', false),
  (r'(?mR)^$', 'x😀y', false),
  (r'(?mR)^$', '😀\r\n😀', false),
  (r'(?mR:^😀$)', 'x\r😀\ny', true),
  (r'(?mR)^\n', '\r\n', false),
  (r'(?mR)\r$', '\r\n', false),
  (r'(?mR)^\r', '\r\n', true),
  (r'(?mR)\n$', '\r\n', true),
  (r'(?mR)^$', '\r\n', true),
  (r'(?m:^x$)', 'x\n', true),
  (r'(?m:^x$)', 'x\r\n', false),
  (r'(?m:^x$)', 'x\r', false),
  (r'(?R:^x$)', 'x\n', false),
  (r'(?mR)(?-m:^x$)', 'x\r', false),
  (r'(?mR)(?-R:^x$)', 'x\r', false),
  (r'(?m)(?R:^x$)', 'x\r', true),
  (r'(?mR)(?i:^X$)', 'x\r', true),
  (r'(?imR)(?-i:^X$)', 'x\r', false),
  (r'(?mR:\A\z)', '', true),
  (r'(?mR:\A\z)', '\r\n', false),
  (r'(?mR:\A\z)', '😀', false),
  (r'(?mR:\A😀\z)', '😀', true),
  (r'(?mR:\A😀\z)', '😀\n', false),
  (r'(?mR:\^\$)', r'^$', true),
  (r'(?mR:^[\^$]{2}$)', r'^$', true),
];

const _fronts = <String, String>{
  'pair': 'a\r\nb',
  'lf': 'x\ny',
  'cr': 'x\ry',
  'crlf': 'x\r\nb',
  'tailcr': 'x\r',
  'emptyPair': 'a\r\n\r\nb',
  'emptyLf': 'a\n\nb',
  'emptyCr': 'a\r\rb',
  'emoji': '😀',
  'embedded': 'x😀y',
};

const _searches = <String, Set<String>>{
  r'"Front:re:(?mR)^$"': {'tailcr', 'emptyPair', 'emptyLf', 'emptyCr'},
  r'"*:re:(?mR)^$"': {'tailcr', 'emptyPair', 'emptyLf', 'emptyCr'},
  r'"Front:re:(?mR)^x$"': {'lf', 'cr', 'crlf', 'tailcr'},
  r'"Front:re:(?m)^x$"': {'lf'},
  r'"Front:re:(?mR)\A😀\z"': {'emoji'},
  r'"Front:re:(?mR)^😀$"': {'emoji'},
};

void main() {
  test('A10-09 CRLF anchors preserve Rust boundaries in helper and real SQL', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    registerRegexFunctions(db);
    final failures = <String>[];
    for (final (pattern, value, expected) in _cases) {
      final direct = coreRegexHasMatch(pattern, value);
      final row = db.select(
        'SELECT regexp(?, ?) AS direct, regexp_fields(?, ?, 1) AS field, '
        'regexp_tags(?, ?) AS tag',
        [pattern, value, pattern, 'control\x1f$value', pattern, value],
      ).single;
      final result = expected ? 1 : 0;
      for (final (name, actual) in [
        ('helper', direct ? 1 : 0),
        ('regexp', row['direct']),
        ('regexp_fields', row['field']),
        ('regexp_tags', row['tag']),
      ]) {
        if (actual != result) {
          failures.add(
            '$name $pattern on ${value.codeUnits}: expected $result actual $actual',
          );
        }
      }
    }
    expect(failures, isEmpty);
  });

  test(
    'A10-09 CRLF real named and all-field note/card IDs survive cold reopen',
    () async {
      final f = await _Fixture.create();
      try {
        final before = await f.closeAndRead();
        await f.open();
        final warm = await f.check();
        expect(await f.closeAndRead(), before);
        await f.open();
        final cold = await f.check();
        expect(await f.closeAndRead(), before);
        expect([...warm, ...cold], isEmpty);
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
    final f = _Fixture(
      await Directory.systemTemp.createTemp('anki-a10-09-crlf-'),
    );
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
      await f.storage.writeCollectionConfig('normalize_note_text', false);
      final types = await f.storage.getNotetypesByIds(
        await f.storage.getAllNotetypeIds(),
      );
      final basic = types.singleWhere((type) => type.name == 'Basic');
      expect(basic.fields.map((field) => field.name), ['Front', 'Back']);
      expect(basic.templates, hasLength(1));
      final deck = (await f.storage.getOrCreateNormalDeck('CRLF controls')).id;
      for (final entry in _fronts.entries) {
        final note = Note(
          notetypeId: basic.id.value,
          guid: 'crlf-${entry.key}',
          fields: [entry.value, 'nonempty back'],
          tags: const [],
        );
        final added = await f.storage.addNoteToDeck(note, deck);
        expect(added.generatedCardCount, 1);
        f.notes[entry.key] = BigInt.parse(note.id.toString());
        final actual = (await f.storage.cardsOfNotes([note.id]))[note.id]!;
        expect(actual, hasLength(1));
        expect(actual.single.templateIdx, 0);
        f.cards[entry.key] = [BigInt.parse(actual.single.id.toString())];
      }
      // Read the genuine stored bytes after closing before beginning searches.
      await f.storage.close();
      f.opened = false;
      // Normal note writes deliberately remove CR (normalizeNoteField).
      // This disposable preexisting-file fixture explicitly installs raw CR
      // bytes after genuine card/note creation, before all read-only baselines.
      // Only flds is changed; derived fields remain the genuine seeded
      // canonical state, and this named/all-field test never searches sfld.
      final setup = sqlite3.open(f.path)
        ..createCollation(name: 'unicase', function: compareUniCase);
      try {
        for (final entry in _fronts.entries) {
          final id = f.notes[entry.key]!;
          final original = setup
              .select('SELECT flds FROM notes WHERE id=?', [id])
              .single
              .columnAt(0);
          final canonical =
              '${entry.value.replaceAll('\r', '')}\x1fnonempty back';
          expect(original, canonical, reason: entry.key);
          if (!entry.value.contains('\r')) continue;
          setup.execute('UPDATE notes SET flds=? WHERE id=? AND flds=?', [
            '${entry.value}\x1fnonempty back',
            id,
            canonical,
          ]);
          expect(setup.updatedRows, 1);
        }
      } finally {
        setup.close();
      }
      final db = sqlite3.open(f.path, mode: OpenMode.readOnly);
      try {
        for (final entry in _fronts.entries) {
          final row = db.select(
            'SELECT typeof(flds), hex(flds) FROM notes WHERE id=?',
            [f.notes[entry.key]!],
          ).single;
          expect(row.columnAt(0), 'text');
          final expected = utf8
              .encode('${entry.value}\x1fnonempty back')
              .map((b) => b.toRadixString(16).padLeft(2, '0'))
              .join()
              .toUpperCase();
          expect(row.columnAt(1), expected, reason: entry.key);
        }
      } finally {
        db.close();
      }
      await f.open();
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

  Future<List<String>> check() async {
    final failures = <String>[];
    for (final entry in _searches.entries) {
      for (final mode in [SearchResultType.notes, SearchResultType.cards]) {
        final expected = mode == SearchResultType.notes
            ? entry.value.map((key) => notes[key]!).toSet()
            : entry.value.expand((key) => cards[key]!).toSet();
        final parsed = parse(entry.key);
        final plan = compileSearchSqlWithSort(
          parsed.length == 1 ? parsed.single : GroupNode(parsed),
          resultType: mode,
          fieldSearchContext: await storage.resolveFieldSearchContext(),
          sortOrder: SearchSqlSortOrder.custom(
            mode == SearchResultType.cards ? 'c.id' : 'n.id',
          ),
        );
        final actual = await storage.executeSearchPlan(plan);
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
      stderr.writeln('A10-09 secondary close failure: $error\n$stack');
    }
    stderr.writeln('A10-09 retained disposable fixture: ${directory.path}');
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
