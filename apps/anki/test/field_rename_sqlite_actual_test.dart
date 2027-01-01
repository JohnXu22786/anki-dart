/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */
import 'dart:async';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_app/card_browser_screen.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:anki_app/reviewer_session_controller.dart';
import 'package:anki_app/note_editor_media.dart' show PickedNoteImage;
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:anki_dart/anki_dart.dart'
    show BrowserRowId, BrowserColumnMode, ViewerCommand;
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

const _tables = [
  ('notes', 'id'),
  ('cards', 'id'),
  ('revlog', 'id'),
  ('graves', 'oid,type'),
  ('decks', 'id'),
  ('deck_config', 'id'),
  ('notetypes', 'id'),
  ('fields', 'ntid,ord'),
  ('templates', 'ntid,ord'),
  ('config', 'key'),
  ('tags', 'tag'),
  ('col', 'id'),
];
const _media = [0, 12, 255, 42, 90];

typedef _Row = List<(String, String)>;
typedef _Physical = Map<String, ({List<String> columns, List<_Row> rows})>;

String _hex(List<int> bytes) =>
    bytes.map((x) => x.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
_Physical _raw(Database db) {
  final all = <String, ({List<String> columns, List<_Row> rows})>{};
  for (final (table, order) in _tables) {
    final columns = db
        .select('PRAGMA main.table_info($table)')
        .map((r) => r['name'] as String)
        .toList();
    expect(columns, isNotEmpty);
    final projection = columns
        .expand(
          (column) => [
            'typeof("$column")',
            "CASE WHEN typeof(\"$column\")='real' THEN \"$column\" ELSE hex(CAST(\"$column\" AS BLOB)) END",
          ],
        )
        .join(',');
    final raw = db.select(
      'SELECT $projection FROM main.$table ORDER BY $order',
    );
    final rows = <_Row>[];
    for (final row in raw) {
      rows.add([
        for (var i = 0; i < columns.length; i++)
          (() {
            final type = row.columnAt(i * 2) as String;
            final value = row.columnAt(i * 2 + 1);
            if (type == 'real') {
              final bytes = ByteData(8)
                ..setFloat64(0, value as double, Endian.big);
              return (type, _hex(bytes.buffer.asUint8List()));
            }
            expect(type, isIn(['integer', 'text', 'blob', 'null']));
            return (type, value as String);
          })(),
      ]);
    }
    expect(
      rows.length,
      db.select('SELECT count(*) FROM main.$table').single.columnAt(0),
    );
    all[table] = (columns: columns, rows: rows);
  }
  return all;
}

_Physical _cold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    expect(db.select('PRAGMA quick_check').single.columnAt(0), 'ok');
    return _raw(db);
  } finally {
    db.close();
  }
}

/// Isolated real-files test driver for SQL/media composition only. This is
/// not Native production media support: the production directory adapter
/// below remains read-only. All tokens refer to files this fixture created.
final class _FixtureFilePublisher
    implements
        CollectionMediaStorage,
        CollectionEditorMediaPublishStorage,
        CollectionMediaImportStorage {
  _FixtureFilePublisher(this.directory)
    : _reader = DirectoryCollectionMediaStorage(directory);
  final io.Directory directory;
  final DirectoryCollectionMediaStorage _reader;
  final Map<String, Map<String, List<int>>> _owned = {};
  int _sequence = 0, _version = 0;
  void Function()? afterActualCommit;
  String get version => 'fixture-version-$_version';

  io.File _file(String name) =>
      io.File('${directory.path}/${validateAnkiMediaFilename(name)}');
  bool _matches(io.File file, List<int> bytes) =>
      file.existsSync() && _hex(file.readAsBytesSync()) == _hex(bytes);

  @override
  Future<Stream<List<int>>?> read(String filename) => _reader.read(filename);
  @override
  Future<Iterable<String>> list() => _reader.list();
  @override
  Future<void> close() async {}

  @override
  Future<String?> addFilesIfAbsent(Map<String, List<int>> files) async {
    if (files.keys.any((name) => _file(name).existsSync())) return null;
    final token = 'fixture-token-${++_sequence}';
    final staged = <String, List<int>>{};
    _owned[token] = staged;
    try {
      for (final entry in files.entries) {
        final file = _file(entry.key);
        file.createSync(exclusive: true);
        // This disposable fixture has a single writer. Keep ownership
        // only of the exact bytes it actually created.
        file.writeAsBytesSync(entry.value, flush: true);
        staged[entry.key] = List.unmodifiable(entry.value);
      }
      return token;
    } catch (_) {
      await removeFilesIfOwned(staged.keys.toList(), token);
      rethrow;
    }
  }

  @override
  Future<void> commitFilesIfOwned(Iterable<String> names, String token) async {
    final staged = _owned[token];
    final keys = names.toSet();
    if (staged == null ||
        keys.length != staged.length ||
        !staged.keys.every(keys.contains) ||
        staged.entries.any(
          (entry) => !_matches(_file(entry.key), entry.value),
        )) {
      throw StateError('Actual disposable file ownership changed.');
    }
    _owned.remove(token);
    if (keys.isNotEmpty) _version++;
    afterActualCommit?.call();
  }

  @override
  Future<void> removeFilesIfOwned(Iterable<String> names, String token) async {
    final staged = _owned[token];
    if (staged == null) return;
    for (final name in names) {
      final bytes = staged[name];
      final file = _file(name);
      if (bytes != null && _matches(file, bytes)) {
        file.deleteSync();
        staged.remove(name);
      }
    }
    if (staged.isEmpty) _owned.remove(token);
  }

  @override
  Future<CollectionEditorMediaPublicationResult> publishEditorMediaIfAbsent(
    Map<String, List<int>> files, {
    String? expectedVersion,
  }) async {
    if (expectedVersion != null && expectedVersion != version) {
      return (outcome: CollectionEditorMediaPublication.changed, version: null);
    }
    if (files.isEmpty) {
      return (
        outcome: CollectionEditorMediaPublication.published,
        version: expectedVersion,
      );
    }
    final token = await addFilesIfAbsent(files);
    if (token == null) {
      return (
        outcome: CollectionEditorMediaPublication.nameTaken,
        version: null,
      );
    }
    await commitFilesIfOwned(files.keys, token);
    return (
      outcome: CollectionEditorMediaPublication.published,
      version: version,
    );
  }
}

class _Fixture {
  _Fixture({
    this.normalWal = false,
    this.injectFlush = false,
    this.testFileMedia = false,
    this.profile = ProfileId.defaultId,
  }) : directory = io.Directory.systemTemp.createTempSync(
         'anki-real-field-rename-',
       ) {
    runtime = CollectionRuntime(
      locationForProfile: (_) async => path,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (filename) => db = sqlite3.open(filename),
        mediaStorage: testFileMedia
            ? (filePublisher = _FixtureFilePublisher(media.parent))
            : DirectoryCollectionMediaStorage(media.parent),
        flush: injectFlush
            ? () {
                flushHook?.call();
              }
            : null,
      ),
      optionsForProfile: normalWal
          ? (_) => CollectionSqliteOptions(
              configureConnection: (db) {
                if (!db.autocommit ||
                    db
                            .select('PRAGMA main.journal_mode=DELETE')
                            .single
                            .columnAt(0) !=
                        'delete' ||
                    db
                            .select('PRAGMA main.locking_mode=NORMAL')
                            .single
                            .columnAt(0) !=
                        'normal') {
                  throw StateError('Real dual-handle mode transition failed.');
                }
                db.select('SELECT name FROM main.sqlite_schema');
                if (db
                            .select('PRAGMA main.journal_mode=WAL')
                            .single
                            .columnAt(0) !=
                        'wal' ||
                    db.select('PRAGMA main.locking_mode').single.columnAt(0) !=
                        'normal' ||
                    !db.autocommit) {
                  throw StateError('Real dual-handle WAL mode not confirmed.');
                }
              },
            )
          : null,
    );
  }

  final io.Directory directory;
  final bool normalWal, injectFlush, testFileMedia;
  final ProfileId profile;
  _FixtureFilePublisher? filePublisher;
  late final CollectionRuntime runtime;
  late Database db;
  late Int64 target, other, cloze, targetNote, otherNote;
  late DateTime mediaModified;
  bool closed = false;
  void Function()? flushHook;
  String get path => '${directory.path}/collection.anki2';
  io.File get media =>
      io.File('${directory.path}/collection.media/fixture.png');
  CollectionSqliteStorage get storage => runtime.storage!;
  Future<void> open() async {
    await runtime.openOrCreate(
      profile,
      callbacks: (owner) =>
          appCollectionOpenCallbacks(owner, AppLocalizationsEn()),
    );
    closed = false;
  }

  Future<void> seed({bool large = false}) async {
    media.parent.createSync(recursive: true);
    await open();
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final reversed = types.singleWhere(
      (t) => t.name == 'Basic (and reversed card)',
    );
    final basic = types.singleWhere((t) => t.name == 'Basic');
    final clozeType = types.singleWhere((t) => t.name == 'Cloze');
    target = reversed.id.value;
    other = basic.id.value;
    cloze = clozeType.id.value;
    // Real stock type plus actual custom format preimage on the disposable
    // target. This fixture SQL is not the rename operation under test.
    final first = reversed.templates.first.config;
    first.qFormat = '{{#Front}}{{text:Front}}{{^Back}}empty{{/Back}}{{/Front}}';
    first.aFormat = '{{FrontSide}}<hr>{{Back}}';
    first.qFormatBrowser = '{{Back}} {{Front}}';
    first.aFormatBrowser = '{{=<% %>=}}<%Front%>';
    db.execute('UPDATE main.templates SET config=? WHERE ntid=? AND ord=0', [
      first.writeToBuffer(),
      target.toInt(),
    ]);
    final otherConfig = reversed.templates[1].config;
    otherConfig.qFormatBrowser = '{{Front}}';
    otherConfig.aFormatBrowser = '<!-- {{Front}} -->{{Back}}';
    db.execute('UPDATE main.templates SET config=? WHERE ntid=? AND ord=1', [
      otherConfig.writeToBuffer(),
      target.toInt(),
    ]);
    Future<Int64> add(
      models.Notetype type,
      List<String> fields,
      int seed,
    ) async {
      final note = models.Note.newNote(
        type,
        randomU64: () => BigInt.from(seed),
      );
      note.fieldsMut().setAll(0, fields);
      final result = await storage.addNoteToDeck(note, Int64.ONE);
      expect(result.generatedCardCount, greaterThan(0));
      final cardIds = await storage.allCardIdsOfNoteInTemplateOrder(note.id);
      for (final cardId in cardIds) {
        db.execute(
          'UPDATE main.cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
          [cardId.toInt()],
        );
        db.execute('INSERT INTO main.revlog VALUES (?,?,-1,3,9,4,2500,100,1)', [
          cardId.toInt(),
          cardId.toInt(),
        ]);
      }
      return note.id;
    }

    targetNote = await add(reversed, [
      '<b>First</b><img src="fixture.png">',
      'Back',
    ], 100);
    otherNote = await add(basic, ['1.0000000000000002', 'Unrelated'], 101);
    await add(clozeType, ['{{c1::first}} {{c2::second}}', 'Extra'], 102);
    // Explicit actual binary64 retains full bits; never compare CAST text.
    db.execute('UPDATE main.notes SET sfld=? WHERE id=?', [
      1.0000000000000002,
      otherNote.toInt(),
    ]);
    expect(
      db
          .select('SELECT typeof(sfld) FROM main.notes WHERE id=?', [
            otherNote.toInt(),
          ])
          .single
          .columnAt(0),
      'real',
    );

    if (large) {
      final otherCard = (await storage.allCardIdsOfNoteInTemplateOrder(
        otherNote,
      )).single;
      // Add actual valid independent physical rows of a real selected type,
      // cloning every original schedule/field value and using unique keys.
      db.execute('BEGIN IMMEDIATE');
      try {
        for (var i = 0; i < 4096; i++) {
          final nid = 100000 + i, cid = 200000 + i;
          db.execute(
            'INSERT INTO main.notes '
            'SELECT ?,?,mid,mod,usn,tags,flds,sfld,csum,flags,data FROM main.notes WHERE id=?',
            [nid, 'large-real-$i', otherNote.toInt()],
          );
          db.execute(
            'INSERT INTO main.cards '
            'SELECT ?,?,did,ord,mod,usn,type,queue,due,ivl,factor,reps,lapses,left,odue,odid,flags,data '
            'FROM main.cards WHERE id=?',
            [cid, nid, otherCard.toInt()],
          );
          db.execute(
            'INSERT INTO main.revlog '
            'SELECT ?,?,usn,ease,ivl,lastIvl,factor,time,type FROM main.revlog WHERE id=?',
            [300000 + i, cid, otherCard.toInt()],
          );
        }
        db.execute('COMMIT');
      } catch (_) {
        if (!db.autocommit) db.execute('ROLLBACK');
        rethrow;
      }
      expect(
        db
            .select('SELECT count(*) FROM main.notes WHERE mid=?', [
              other.toInt(),
            ])
            .single
            .columnAt(0),
        4097,
      );
    }
    media.writeAsBytesSync(_media);
    mediaModified = media.lastModifiedSync();
    await runtime.flushPendingWrites();
  }

  Future<SqliteTemplateEditorSource> capture(Int64 id) =>
      storage.captureTemplateEditorSource(id, verifyOwner: () {});
  models.FieldRenameProposal plan(
    SqliteTemplateEditorSource source,
    String name,
  ) => models.planFieldRename(
    notetype: source.notetype,
    fieldOrdinal: 0,
    fieldId: source.notetype.fields.first.config.id,
    newName: name,
  );
  Future<SqliteTemplateEditorSource> rename(
    SqliteTemplateEditorSource source,
    String name, {
    void Function()? verifyOwner,
    void Function()? onMutationAttempted,
  }) => storage.renameEditorField(
    source: source,
    confirmed: plan(source, name),
    verifyOwner: verifyOwner ?? () {},
    onMutationAttempted: onMutationAttempted ?? () {},
  );
  (int, int, bool) history() => (
    storage.collectionUndoLastStep,
    storage.collectionUndoGeneration,
    storage.canRedoCollectionOperation,
  );

  Future<void> checkMedia() async {
    expect((await storage.listMedia()).toList(), ['fixture.png']);
    final stream = await storage.readMedia('fixture.png');
    expect(stream, isNotNull);
    final bytes = await stream!.expand((chunk) => chunk).toList();
    expect(bytes, _media);
    expect(sha256.convert(bytes), sha256.convert(_media));
    checkPhysicalMedia();
  }

  void checkPhysicalMedia() {
    expect(media.readAsBytesSync(), _media);
    expect(media.lastModifiedSync(), mediaModified);
  }

  Future<void> close() async {
    if (closed) return;
    await runtime.close().timeout(const Duration(seconds: 15));
    if (runtime.storage != null || runtime.openProfileId != null) {
      throw StateError('Real field rename collection did not close.');
    }
    closed = true;
  }

  Future<void> dispose() async {
    await close();
    await directory.delete(recursive: true);
  }
}

void _unchangedExceptRename(_Physical before, _Physical after, Int64 id) {
  expect(after.keys, before.keys);
  for (final (table, _) in _tables) {
    expect(after[table]!.columns, before[table]!.columns);
    final old = before[table]!.rows, next = after[table]!.rows;
    expect(next.length, old.length, reason: table);
    if (!['fields', 'templates', 'notetypes', 'col'].contains(table)) {
      expect(next, old, reason: table);
    } else {
      for (var i = 0; i < old.length; i++) {
        if (table == 'col') {
          for (var j = 0; j < old[i].length; j++) {
            if (before[table]!.columns[j] != 'mod') {
              expect(
                next[i][j],
                old[i][j],
                reason: 'col.${before[table]!.columns[j]}',
              );
            }
          }
        } else {
          final idHex = _hex(id.toString().codeUnits);
          if (old[i].first != ('integer', idHex)) {
            expect(next[i], old[i], reason: '$table non-target');
          } else {
            for (var j = 0; j < old[i].length; j++) {
              final column = before[table]!.columns[j];
              final allowed = switch (table) {
                'fields' => column == 'name' && old[i][1] == ('integer', '30'),
                'templates' => ['config', 'mtime_secs', 'usn'].contains(column),
                'notetypes' => ['mtime_secs', 'usn'].contains(column),
                _ => false,
              };
              if (!allowed) {
                expect(next[i][j], old[i][j], reason: '$table.$column');
              }
            }
          }
        }
      }
    }
  }
}

// Drive the actual keyboard focus traversal. No direct onPressed invocation.
Future<void> _activateConversionChoiceByKeyboard(
  WidgetTester tester,
  Finder target,
) async {
  bool targeted() {
    final matches = target.evaluate();
    if (matches.length != 1) return false;
    final element = matches.single;
    final focused = FocusManager.instance.primaryFocus?.context;
    if (identical(focused, element)) return true;
    var inside = false;
    focused?.visitAncestorElements((parent) {
      if (identical(parent, element)) {
        inside = true;
        return false;
      }
      return true;
    });
    return inside;
  }

  for (var i = 0; i < 24 && !targeted(); i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump(const Duration(milliseconds: 25));
  }
  expect(targeted(), isTrue, reason: 'actual keyboard focus on owned choice');
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
  });

  test('actual name/ref-only rename with independent Session, 4096 unrelated rows, exact UndoRedo and cold', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed(large: true);
    final source = await f.capture(f.target);
    final unrelated = await f.capture(f.other);
    final oldNoteSource = await f.storage.captureOrdinaryNoteSource(
      f.targetNote,
      verifyOwner: () {},
    );
    final plan = f.plan(source, 'Question');
    final oldRaw = _raw(f.db);
    final history = f.history();
    final session = Session(f.db);
    for (final (table, _) in _tables) {
      session.attach(table);
    }
    var attempts = 0;
    late SqliteTemplateEditorSource result;
    final traced = <String>[];
    f.db.trace = SqliteTraceCallback(
      (event) {
        if (event is SqliteTraceStatement && event.sql != null) {
          traced.add(event.sql!);
        }
        return 0;
      },
      row: false,
      profile: false,
    );
    try {
      result = await f.rename(
        source,
        'Question',
        onMutationAttempted: () => attempts++,
      );
      final actual = session.changeset();
      expect(actual.isNotEmpty, isTrue);
      final operations = actual
          .map(
            (change) => (
              change.table,
              change.operation,
              change.oldValues!.first,
              change.oldValues!.length,
            ),
          )
          .toList();
      final currentCol = f.db
          .select('SELECT mod FROM main.col')
          .single
          .columnAt(0);
      final oldColMod = oldRaw['col']!.rows.single[2];
      final colChanged =
          ('integer', _hex(currentCol.toString().codeUnits)) != oldColMod;
      expect(operations.map((op) => op.$1).toSet(), {
        'fields',
        'templates',
        'notetypes',
        if (colChanged) 'col',
      });
      expect(
        operations.every((op) => op.$2 == SqliteUpdateKind.update),
        isTrue,
      );
      expect(operations.where((op) => op.$1 == 'fields').length, 1);
      expect(operations.where((op) => op.$1 == 'templates').length, 2);
      final inverse = -actual;
      expect(inverse.isNotEmpty, isTrue);
      expect(
        inverse.map((c) => (c.table, c.operation, c.oldValues!.first)).toSet(),
        actual.map((c) => (c.table, c.operation, c.oldValues!.first)).toSet(),
      );
      final actualFields = actual.singleWhere((c) => c.table == 'fields');
      expect(actualFields.oldValues![2], 'Front');
      expect(actualFields.newValues![2], 'Question');
      final inverseFields = inverse.singleWhere((c) => c.table == 'fields');
      expect(inverseFields.oldValues![2], 'Question');
      expect(inverseFields.newValues![2], 'Front');
    } finally {
      f.db.trace = null;
      session.delete();
    }
    expect(
      traced.any((sql) => sql.contains('UPDATE main.fields SET name=')),
      isTrue,
    );
    // Pinned sqlite3 3.9.1 public statement trace; do not issue SQL from the
    // callback. Actual rename must not enumerate the 4096 irrelevant rows.
    final unbounded = traced
        .where(
          (sql) => RegExp(
            r'\b(?:FROM|JOIN)\s+(?:(?:main|"main")\.)?(?:notes|"notes"|cards|"cards"|revlog|"revlog")(?=\s|$|[),;])',
            caseSensitive: false,
          ).hasMatch(sql),
        )
        .toList();
    expect(unbounded, isEmpty);
    expect(attempts, 1);
    expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
    expect(source.fieldStructure.isCurrent, isFalse);
    expect(oldNoteSource.fieldStructure.isCurrent, isFalse);
    expect(result.fieldStructure.isCurrent, isTrue);
    expect(unrelated.fieldStructure.isCurrent, isTrue);
    expect(unrelated.sameSourceAs(await f.capture(f.other)), isTrue);
    expect(result.notetype.fields.map((field) => field.name), [
      'Question',
      'Back',
    ]);
    expect(
      result.notetype.fields.map((field) => field.config.id),
      source.notetype.fields.map((field) => field.config.id),
    );
    final templates = result.notetype.templates;
    for (final side in plan.sides) {
      final c = templates[side.templateOrdinal].config;
      final actual = switch (side.side) {
        models.FieldRenameTemplateSide.question => c.qFormat,
        models.FieldRenameTemplateSide.answer => c.aFormat,
        models.FieldRenameTemplateSide.browserQuestion => c.qFormatBrowser,
        models.FieldRenameTemplateSide.browserAnswer => c.aFormatBrowser,
      };
      expect(actual, side.after);
    }
    final after = _raw(f.db);
    _unchangedExceptRename(oldRaw, after, f.target);
    await f.checkMedia();
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), oldRaw);
    expect(result.fieldStructure.isCurrent, isFalse);
    expect(source.fieldStructure.isCurrent, isFalse);
    expect(oldNoteSource.fieldStructure.isCurrent, isFalse);
    final restored = await f.capture(f.target);
    expect(restored.fieldStructure.isCurrent, isTrue);
    expect(restored.notetype.fields.first.name, 'Front');
    final undoneHistory = f.history();
    final noop = await f.rename(
      restored,
      'Front',
      onMutationAttempted: () => attempts++,
    );
    expect(noop.fieldStructure.isCurrent, isTrue);
    expect(attempts, 1);
    expect(f.history(), undoneHistory);
    expect(_raw(f.db), oldRaw);
    // Actual #713 and #716 stale admission must remain rejected even when
    // Undo restored identical physical source bytes.
    final changedTemplate = source.notetype;
    changedTemplate.config.css += '\n/* old draft */';
    await expectLater(
      f.storage.updateNotetypeTemplateFormats(
        expected: source.notetype,
        edited: changedTemplate,
        admission: SqliteTemplateSaveAdmission(
          source: source,
          verifyOwner: () {},
          onMutationAttempted: () => attempts++,
        ),
      ),
      throwsStateError,
    );
    final staleNote = oldNoteSource.note;
    staleNote.setField(0, 'old draft');
    await expectLater(
      f.storage.updateExistingNote(
        staleNote,
        ordinaryAdmission: SqliteOrdinaryNoteSaveAdmission(
          source: oldNoteSource,
          verifyOwner: () {},
        ),
      ),
      throwsStateError,
    );
    expect(attempts, 1);
    expect(_raw(f.db), oldRaw);
    expect(f.history(), undoneHistory);
    await f.storage.redoLastCollectionOperation();
    expect(_raw(f.db), after);
    expect(restored.fieldStructure.isCurrent, isFalse);
    expect(unrelated.fieldStructure.isCurrent, isTrue);
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
    await f.open();
    expect((await f.capture(f.target)).notetype.fields.first.name, 'Question');
    await f.checkMedia();
  });

  test('actual Cloze rename keeps ordinal eligibility, note and scheduled cards exact', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.cloze);
    final before = _raw(f.db);
    final result = await f.rename(source, 'Cloze Text');
    expect(result.notetype.fields.first.name, 'Cloze Text');
    expect(result.notetype.clozeFields, source.notetype.clozeFields);
    final after = _raw(f.db);
    _unchangedExceptRename(before, after, f.cloze);
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    await f.storage.redoLastCollectionOperation();
    expect(_raw(f.db), after);
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('actual local Sort and Cloze format ports reject the pre-rename epoch even after Undo', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final old = await f.capture(f.target);
    final before = _raw(f.db);
    await f.rename(old, 'Question');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    final history = f.history();
    final ordinal = old.notetype.config.sortFieldIdx;
    final nextOrdinal = ordinal == 0 ? 1 : 0;
    for (final changedOrdinal in [ordinal, nextOrdinal]) {
      await expectLater(
        f.storage.updateNotetypeSortField(
          expected: old.notetype,
          newOrdinal: changedOrdinal,
          verifyOwner: () {},
          fieldStructure: old.fieldStructure,
        ),
        throwsStateError,
      );
      expect(_raw(f.db), before);
      expect(f.history(), history);
    }
    final fresh = await f.capture(f.target);
    final sorted = await f.storage.updateNotetypeSortField(
      expected: fresh.notetype,
      newOrdinal: nextOrdinal,
      verifyOwner: () {},
      fieldStructure: fresh.fieldStructure,
    );
    expect(sorted.config.sortFieldIdx, nextOrdinal);

    final cloze = await f.capture(f.cloze);
    final preCloze = _raw(f.db);
    await f.rename(cloze, 'Cloze Text');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), preCloze);
    final clozeHistory = f.history();
    models.Notetype altered(models.Notetype original) =>
        models.Notetype.fromProto(
          original.toProto()
            ..config.css = '${original.config.css}\n.card { color: blue; }',
        );
    await expectLater(
      f.storage.updateNotetypeTemplateFormats(
        expected: cloze.notetype,
        edited: altered(cloze.notetype),
        fieldStructure: cloze.fieldStructure,
        verifyFieldOwner: () {},
      ),
      throwsStateError,
    );
    expect(_raw(f.db), preCloze);
    expect(f.history(), clozeHistory);
    final freshCloze = await f.capture(f.cloze);
    final edited = altered(freshCloze.notetype);
    expect(
      await f.storage.updateNotetypeTemplateFormats(
        expected: freshCloze.notetype,
        edited: edited,
        fieldStructure: freshCloze.fieldStructure,
        verifyFieldOwner: () {},
      ),
      isTrue,
    );
    expect((await f.capture(f.cloze)).notetype.config.css, edited.config.css);
    await f.checkMedia();
    final finalRaw = _raw(f.db);
    await f.close();
    expect(_cold(f.path), finalRaw);
    f.checkPhysicalMedia();
  });

  test('real precommit rejection with actual changed row rolls back exact source and history', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.target);
    final before = _raw(f.db), history = f.history();
    final primary = StateError('actual route changed after SQL');
    var sawWrite = false;
    await expectLater(
      f.rename(
        source,
        'Question',
        verifyOwner: () {
          if (f.db
                  .select(
                    'SELECT name FROM main.fields WHERE ntid=? AND ord=0',
                    [f.target.toInt()],
                  )
                  .single
                  .columnAt(0) ==
              'Question') {
            expect(f.db.autocommit, isFalse);
            sawWrite = true;
            throw primary;
          }
        },
      ),
      throwsA(same(primary)),
    );
    expect(sawWrite, isTrue);
    expect(f.db.autocommit, isTrue);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    expect(source.fieldStructure.isCurrent, isFalse);
    final fresh = await f.capture(f.target);
    await f.rename(fresh, 'Question');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    await f.close();
    expect(_cold(f.path), before);
    f.checkPhysicalMedia();
  });

  test('final rename owner callback collateral row write is captured and rolled back', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.target);
    final before = _raw(f.db), history = f.history();
    var afterWriteChecks = 0, actualCollateral = 0;
    await expectLater(
      f.rename(
        source,
        'Question',
        verifyOwner: () {
          if (f.db
                  .select(
                    'SELECT name FROM main.fields WHERE ntid=? AND ord=0',
                    [f.target.toInt()],
                  )
                  .single
                  .columnAt(0) ==
              'Question') {
            expect(f.db.autocommit, isFalse);
            if (++afterWriteChecks == 2) {
              f.db.execute('UPDATE main.notes SET flags=flags+1 WHERE id=?', [
                f.otherNote.toInt(),
              ]);
              actualCollateral = f.db.updatedRows;
            }
          }
        },
      ),
      throwsStateError,
    );
    expect(afterWriteChecks, 2);
    expect(actualCollateral, 1);
    expect(f.db.autocommit, isTrue);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    expect(source.fieldStructure.isCurrent, isFalse);
    final fresh = await f.capture(f.target);
    await f.rename(fresh, 'Question');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    await f.close();
    expect(_cold(f.path), before);
    f.checkPhysicalMedia();
  });

  test('final owned replay callback collateral write rolls back the actual inverse and preserves history', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.target);
    final before = _raw(f.db);
    final renamed = await f.rename(source, 'Question');
    final after = _raw(f.db), history = f.history();
    final guard = f.storage.captureOwnedCollectionReplayGuard(history.$2)!;
    var calls = 0, actualCollateral = 0;
    await expectLater(
      f.storage.replayOwnedCollectionOperation(
        guard,
        ownerIsCurrent: () {
          expect(f.db.autocommit, isFalse);
          if (++calls == 2) {
            expect(
              f.db
                  .select(
                    'SELECT name FROM main.fields WHERE ntid=? AND ord=0',
                    [f.target.toInt()],
                  )
                  .single
                  .columnAt(0),
              'Front',
            );
            f.db.execute('UPDATE main.notes SET flags=flags+1 WHERE id=?', [
              f.otherNote.toInt(),
            ]);
            actualCollateral = f.db.updatedRows;
          }
          return true;
        },
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('owner guard changed a row'),
        ),
      ),
    );
    expect(calls, 2);
    expect(actualCollateral, 1);
    expect(f.db.autocommit, isTrue);
    expect(_raw(f.db), after);
    expect(f.history(), history);
    expect(renamed.fieldStructure.isCurrent, isFalse);
    final undone = await f.storage.replayOwnedCollectionOperation(
      guard,
      ownerIsCurrent: () => true,
    );
    expect(undone.persistenceConfirmed, isTrue);
    expect(_raw(f.db), before);
    final redo = await f.storage.replayOwnedCollectionOperation(
      undone.next!,
      ownerIsCurrent: () => true,
    );
    expect(redo.persistenceConfirmed, isTrue);
    expect(_raw(f.db), after);
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('two actual rename history actions merge and replay reverse and forward without reviving old receipts', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.target);
    final before = _raw(f.db);
    final first = await f.rename(source, 'Question');
    final firstCounter = f.history().$1;
    final second = await f.rename(first, 'Prompt');
    final after = _raw(f.db);
    f.storage.mergeUndoEntries(firstCounter);
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    expect(source.fieldStructure.isCurrent, isFalse);
    expect(first.fieldStructure.isCurrent, isFalse);
    expect(second.fieldStructure.isCurrent, isFalse);
    final restored = await f.capture(f.target);
    await f.storage.redoLastCollectionOperation();
    expect(_raw(f.db), after);
    expect(restored.fieldStructure.isCurrent, isFalse);
    expect((await f.capture(f.target)).notetype.fields.first.name, 'Prompt');
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('foreign transaction and actual trigger/DDL refuse without consuming caller transaction', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.target);
    final before = _raw(f.db), history = f.history();
    var attempts = 0;
    f.db.execute('BEGIN EXCLUSIVE');
    try {
      await expectLater(
        f.rename(source, 'Question', onMutationAttempted: () => attempts++),
        throwsStateError,
      );
      expect(f.db.autocommit, isFalse);
      expect(_raw(f.db), before);
    } finally {
      if (!f.db.autocommit) f.db.execute('ROLLBACK');
    }
    f.db.execute(
      'CREATE TEMP TRIGGER field_side AFTER UPDATE ON main.fields '
      'BEGIN UPDATE col SET scm=scm+100; END',
    );
    try {
      await expectLater(
        f.rename(source, 'Question', onMutationAttempted: () => attempts++),
        throwsStateError,
      );
      expect(_raw(f.db), before);
    } finally {
      f.db.execute('DROP TRIGGER temp.field_side');
    }
    f.db.execute('DROP INDEX main.idx_fields_name_ntid');
    try {
      await expectLater(
        f.rename(source, 'Question', onMutationAttempted: () => attempts++),
        throwsStateError,
      );
      expect(_raw(f.db), before);
    } finally {
      f.db.execute(
        'CREATE UNIQUE INDEX idx_fields_name_ntid ON fields (name, ntid)',
      );
    }
    expect(attempts, 0);
    expect(f.history(), history);
    final fresh = await f.capture(f.target);
    await f.rename(fresh, 'Question');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
  });

  test('actual changed preimage prevents replay and preserves original history for later retry', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.target);
    final before = _raw(f.db);
    await f.rename(source, 'Question');
    final after = _raw(f.db), history = f.history();
    f.db.execute('UPDATE main.fields SET name=? WHERE ntid=? AND ord=0', [
      'Conflicting label',
      f.target.toInt(),
    ]);
    final conflict = _raw(f.db);
    await expectLater(
      f.storage.undoLastCollectionOperation(),
      throwsStateError,
    );
    expect(_raw(f.db), conflict);
    expect(f.history(), history);
    f.db.execute('UPDATE main.fields SET name=? WHERE ntid=? AND ord=0', [
      'Question',
      f.target.toInt(),
    ]);
    expect(_raw(f.db), after);
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    await f.storage.redoLastCollectionOperation();
    expect(_raw(f.db), after);
  });

  test('actual query-only SQLite prevents inverse and leaves exact history available', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.target);
    final before = _raw(f.db);
    await f.rename(source, 'Question');
    final after = _raw(f.db), history = f.history();
    final traces = <String>[];
    final guard =
        f.storage.captureOwnedCollectionReplayGuard(history.$2) ??
        (throw StateError('Actual owned rename history guard was missing.'));
    var blocked = false;
    f.db.trace = SqliteTraceCallback(
      (event) {
        if (event is SqliteTraceStatement && event.sql != null) {
          traces.add(event.sql!);
        }
        return 0;
      },
      row: false,
      profile: false,
    );
    try {
      await expectLater(
        f.storage.replayOwnedCollectionOperation(
          guard,
          ownerIsCurrent: () {
            if (!blocked) {
              // The actual owned replay already acquired BEGIN EXCLUSIVE.
              // Change only this disposable connection's real query-only state
              // through the existing owner callback, not a production hook.
              expect(f.db.autocommit, isFalse);
              f.db.execute('PRAGMA query_only=ON');
              expect(f.db.select('PRAGMA query_only').single.columnAt(0), 1);
              blocked = true;
            }
            return true;
          },
        ),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('Field rename replay did not restore'),
          ),
        ),
      );
      // Actual inverse branch returned without restoring the required rows.
      // Internal SQLite statements can have no trace SQL; the real
      // postimage error proves the production applyTo was not trusted.
      expect(blocked, isTrue);
      expect(traces.any((sql) => sql.contains('query_only=ON')), isTrue);
      expect(_raw(f.db), after);
      expect(f.history(), history);
      expect(f.db.autocommit, isTrue);
    } finally {
      f.db.trace = null;
      f.db.execute('PRAGMA query_only=OFF');
    }
    final undone = await f.storage.replayOwnedCollectionOperation(
      guard,
      ownerIsCurrent: () => true,
    );
    expect(undone.persistenceConfirmed, isTrue);
    expect(undone.next, isNotNull);
    expect(_raw(f.db), before);
    final redone = await f.storage.replayOwnedCollectionOperation(
      undone.next!,
      ownerIsCurrent: () => true,
    );
    expect(redone.persistenceConfirmed, isTrue);
    expect(_raw(f.db), after);
  });

  test('actual other connection commits field ABA and held rename lock blocks competing writer', () async {
    final f = _Fixture(normalWal: true);
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.target);
    final before = _raw(f.db), history = f.history();
    final second = sqlite3.open(f.path, mode: OpenMode.readWrite);
    try {
      registerUnicaseCollation(second);
      second.execute('PRAGMA busy_timeout=0');
      expect(
        second.select('PRAGMA main.locking_mode').single.columnAt(0),
        'normal',
      );
      expect(
        second.select('PRAGMA main.journal_mode').single.columnAt(0),
        'wal',
      );
      final version = f.db
          .select('PRAGMA main.data_version')
          .single
          .columnAt(0);
      for (final name in ['External temporary', 'Front']) {
        second.execute('BEGIN IMMEDIATE');
        second.execute('UPDATE main.fields SET name=? WHERE ntid=? AND ord=0', [
          name,
          f.target.toInt(),
        ]);
        second.execute('COMMIT');
        expect(
          f.db
              .select('SELECT name FROM main.fields WHERE ntid=? AND ord=0', [
                f.target.toInt(),
              ])
              .single
              .columnAt(0),
          name,
        );
      }
      expect(
        f.db.select('PRAGMA main.data_version').single.columnAt(0),
        isNot(version),
      );
      expect(_raw(f.db), before);
      var attempts = 0;
      await expectLater(
        f.rename(source, 'Question', onMutationAttempted: () => attempts++),
        throwsStateError,
      );
      expect(attempts, 0);
      expect(_raw(f.db), before);
      expect(f.history(), history);
      final fresh = await f.capture(f.target);
      await f.rename(
        fresh,
        'Question',
        onMutationAttempted: () {
          expect(f.db.autocommit, isFalse);
          try {
            second.execute('BEGIN IMMEDIATE');
            fail(
              'Second actual SQLite handle acquired write lock during rename.',
            );
          } on SqliteException catch (e) {
            expect(e.resultCode & 0xff, isIn([5, 6]));
            attempts++;
          } finally {
            if (!second.autocommit) second.execute('ROLLBACK');
          }
        },
      );
      expect(attempts, 1);
      final after = _raw(f.db);
      second.execute('BEGIN IMMEDIATE');
      try {
        second.execute('UPDATE main.fields SET name=? WHERE ntid=? AND ord=0', [
          'actual rollback control',
          f.target.toInt(),
        ]);
        expect(
          second
              .select('SELECT name FROM main.fields WHERE ntid=? AND ord=0', [
                f.target.toInt(),
              ])
              .single
              .columnAt(0),
          'actual rollback control',
        );
      } finally {
        second.execute('ROLLBACK');
      }
      expect(_raw(f.db), after);
    } finally {
      second.close();
    }
    await f.close();
    f.checkPhysicalMedia();
  });

  test('actual committed flush loss poisons old field receipt without repeat, cold proves one rename', () async {
    final f = _Fixture(injectFlush: true);
    addTearDown(f.dispose);
    await f.seed();
    final source = await f.capture(f.target);
    final before = _raw(f.db), history = f.history();
    var lost = 0, attempts = 0;
    final failure = StateError('actual field rename flush response lost');
    f.flushHook = () {
      if (lost != 0) return;
      if (f.db.autocommit &&
          f.db
                  .select(
                    'SELECT name FROM main.fields WHERE ntid=? AND ord=0',
                    [f.target.toInt()],
                  )
                  .single
                  .columnAt(0) ==
              'Question') {
        lost++;
        throw failure;
      }
    };
    await expectLater(
      f.rename(source, 'Question', onMutationAttempted: () => attempts++),
      throwsA(
        isA<SqliteFieldRenameUnconfirmed>().having(
          (e) => e.cause,
          'cause',
          same(failure),
        ),
      ),
    );
    expect(lost, 1);
    expect(attempts, 1);
    expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
    final after = _raw(f.db);
    _unchangedExceptRename(before, after, f.target);
    await expectLater(
      f.rename(source, 'Question', onMutationAttempted: () => attempts++),
      throwsStateError,
    );
    expect(attempts, 1);
    expect(_raw(f.db), after);
    expect(f.storage.templateEditorSourceUsable, isFalse);
    await f.close();
    expect(_cold(f.path), after);
    await f.open();
    expect((await f.capture(f.target)).notetype.fields.first.name, 'Question');
    await f.checkMedia();
  });
  test('actual new editor draft and defaults reject same-byte rename ABA, fresh Add persists once', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final editor = CollectionCardBrowserController(f.runtime);
    final draft = await editor.duplicateDraft(f.target);
    expect(draft.content.fieldStructure?.isCurrent, isTrue);
    final before = _raw(f.db);
    await f.rename(await f.capture(f.target), 'Question');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    final history = f.history();
    expect(draft.content.fieldStructure?.isCurrent, isFalse);
    await expectLater(
      editor.saveNewNoteWithFieldReceipt(
        draft: draft,
        fields: ['Old draft', 'Back'],
        tags: [],
        verifyRoute: () {},
      ),
      throwsStateError,
    );
    await expectLater(
      editor.changeNewNoteTypeWithFieldReceipt(
        draft: draft,
        notetypeId: f.other,
        fields: ['Old draft', 'Back'],
        tags: [],
        verifyRoute: () {},
      ),
      throwsStateError,
    );
    expect(draft.note!.id, Int64.ZERO);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    final fresh = await editor.duplicateDraft(f.target);
    final next = await editor.changeNewNoteTypeWithFieldReceipt(
      draft: fresh,
      notetypeId: f.other,
      fields: ['Fresh draft', 'Back'],
      tags: [],
      verifyRoute: () {},
    );
    expect(next.content.fieldStructure?.isCurrent, isTrue);
    expect(next.note!.id, Int64.ZERO);
    final preAdd = _raw(f.db);
    expect(preAdd['notes'], before['notes']);
    expect(
      await editor.saveNewNoteWithFieldReceipt(
        draft: next,
        fields: ['Fresh draft', 'Actual value'],
        tags: ['fresh'],
        verifyRoute: () {},
      ),
      1,
    );
    final id = next.note!.id;
    expect(id, isNot(Int64.ZERO));
    expect((await f.storage.getNote(id))!.fields, [
      'Fresh draft',
      'Actual value',
    ]);
    expect((await f.storage.getNote(id))!.notetypeId, f.other);
    expect((await f.storage.allCardsOfNote(id)), hasLength(1));
    final after = _raw(f.db);
    expect(after['notes']!.rows.length, before['notes']!.rows.length + 1);
    await f.checkMedia();
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('real-file test driver: actual existing draft media stale field ABA publishes nothing; fresh exact REAL Save UndoRedo and cold', () async {
    final f = _Fixture(testFileMedia: true);
    addTearDown(f.dispose);
    await f.seed();
    final editor = CollectionCardBrowserController(f.runtime);
    final old = await editor.loadOrdinaryNote(f.otherNote);
    final media = NoteEditorDraftMedia(f.storage);
    final image = NoteEditorDraftImage([22, 33, 44, 55]);
    media.images['new.png'] = image;
    final before = _raw(f.db);
    await f.rename(await f.capture(f.other), 'Question');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    final history = f.history();
    final editedFields = ['-3.141592653589793', '<img src="new.png">'];
    await expectLater(
      editor.saveExistingNoteWithFieldMediaReceipt(
        content: old,
        noteId: f.otherNote,
        media: media,
        fields: editedFields,
        tags: ['new::tag'],
        verifyRoute: () {},
      ),
      throwsStateError,
    );
    expect(image.publication, NoteEditorDraftImagePublication.staged);
    expect(io.File('${f.media.parent.path}/new.png').existsSync(), isFalse);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    final fresh = await editor.loadOrdinaryNote(f.otherNote);
    await editor.saveExistingNoteWithFieldMediaReceipt(
      content: fresh,
      noteId: f.otherNote,
      media: media,
      fields: editedFields,
      tags: ['new::tag'],
      verifyRoute: () {},
    );
    expect(image.publication, NoteEditorDraftImagePublication.published);
    expect(image.publicationVersion, isNotNull);
    final published = io.File('${f.media.parent.path}/new.png');
    expect(published.readAsBytesSync(), image.bytes);
    final stamp = published.lastModifiedSync();
    expect((await f.storage.getNote(f.otherNote))!.fields, editedFields);
    final after = _raw(f.db);
    expect(
      f.db
          .select('SELECT typeof(sfld) FROM main.notes WHERE id=?', [
            f.otherNote.toInt(),
          ])
          .single
          .columnAt(0),
      'real',
    );
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    expect(published.readAsBytesSync(), image.bytes);
    await f.storage.redoLastCollectionOperation();
    expect(_raw(f.db), after);
    expect(published.lastModifiedSync(), stamp);
    await f.close();
    expect(_cold(f.path), after);
    expect(published.readAsBytesSync(), image.bytes);
    expect(published.lastModifiedSync(), stamp);
    f.checkPhysicalMedia();
  });

  test('real-file test driver: actual media publication with semantic no-op preserves database redo and exact physical rows', () async {
    final f = _Fixture(testFileMedia: true);
    addTearDown(f.dispose);
    await f.seed();
    final note = (await f.storage.getNote(f.otherNote))!;
    note.fieldsMut()[1] = '<img src="missing.png">';
    await f.storage.updateExistingNote(note);
    final prev = _raw(f.db);
    await f.rename(await f.capture(f.target), 'Question');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), prev);
    final history = f.history();
    expect(history.$3, isTrue);
    final editor = CollectionCardBrowserController(f.runtime);
    final current = await editor.loadOrdinaryNote(f.otherNote);
    final media = NoteEditorDraftMedia(f.storage);
    final image = NoteEditorDraftImage([17, 18, 19, 20]);
    media.images['missing.png'] = image;
    await editor.saveExistingNoteWithFieldMediaReceipt(
      content: current,
      noteId: f.otherNote,
      media: media,
      fields: current.values,
      tags: current.tags,
      verifyRoute: () {},
    );
    expect(_raw(f.db), prev);
    expect(f.history(), history);
    expect(image.publication, NoteEditorDraftImagePublication.published);
    expect(
      io.File('${f.media.parent.path}/missing.png').readAsBytesSync(),
      image.bytes,
    );
    await f.close();
    expect(_cold(f.path), prev);
    f.checkPhysicalMedia();
  });

  test('actual single conversion source and target rename ABA reject confirmed mapping, fresh custom conversion persists', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final editor = CollectionCardBrowserController(f.runtime);
    for (final type in [f.other, f.target]) {
      final old = await editor.loadOrdinaryNote(f.otherNote);
      final prepared = await editor.prepareFieldConversion(
        original: old,
        noteId: f.otherNote,
        target: f.target,
        verifyRoute: () {},
      );
      final before = _raw(f.db);
      await f.rename(await f.capture(type), 'Question');
      await f.storage.undoLastCollectionOperation();
      expect(_raw(f.db), before);
      final history = f.history();
      await expectLater(
        editor.convertNoteWithFieldReceipt(
          prepared: prepared,
          mapping: prepared.info.input,
          noteId: f.otherNote,
          target: f.target,
          fields: old.values,
          tags: old.tags,
          verifyRoute: () {},
        ),
        throwsStateError,
      );
      expect(_raw(f.db), before);
      expect(f.history(), history);
    }
    final old = await editor.loadOrdinaryNote(f.otherNote);
    final prepared = await editor.prepareFieldConversion(
      original: old,
      noteId: f.otherNote,
      target: f.target,
      verifyRoute: () {},
    );
    final mapping = prepared.info.input.deepCopy()..newFields.setAll(0, [1, 0]);
    final before = _raw(f.db);
    final actual = await editor.convertNoteWithFieldReceipt(
      prepared: prepared,
      mapping: mapping,
      noteId: f.otherNote,
      target: f.target,
      fields: old.values,
      tags: old.tags,
      verifyRoute: () {},
    );
    expect(actual.notetypeId, f.target);
    expect(actual.values, [old.values[1], old.values[0]]);
    expect(actual.fieldStructure?.isCurrent, isTrue);
    expect((await f.storage.getNote(f.otherNote))!.fields, actual.values);
    final after = _raw(f.db);
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    await f.storage.redoLastCollectionOperation();
    expect(_raw(f.db), after);
    await f.checkMedia();
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('actual target label changes default conversion mapping without rewriting notes', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final editor = CollectionCardBrowserController(f.runtime);
    final original = await editor.loadOrdinaryNote(f.otherNote);
    final before = _raw(f.db);
    final old = await editor.prepareFieldConversion(
      original: original,
      noteId: f.otherNote,
      target: f.cloze,
      verifyRoute: () {},
    );
    expect(old.info.input.newFields, [0, 1]);
    await f.rename(await f.capture(f.cloze), 'Back');
    final after = _raw(f.db);
    _unchangedExceptRename(before, after, f.cloze);
    final fresh = await editor.prepareFieldConversion(
      original: original,
      noteId: f.otherNote,
      target: f.cloze,
      verifyRoute: () {},
    );
    expect(fresh.info.input.newFields, [1, 0]);
    final history = f.history();
    await expectLater(
      editor.convertNoteWithFieldReceipt(
        prepared: old,
        mapping: old.info.input,
        noteId: f.otherNote,
        target: f.cloze,
        fields: original.values,
        tags: original.tags,
        verifyRoute: () {},
      ),
      throwsStateError,
    );
    expect(_raw(f.db), after);
    expect(f.history(), history);
    await f.checkMedia();
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('real-file test driver: actual existing media publication then stale route leaves file receipt and rolls back SQL', () async {
    final f = _Fixture(testFileMedia: true);
    addTearDown(f.dispose);
    await f.seed();
    final editor = CollectionCardBrowserController(f.runtime);
    final content = await editor.loadOrdinaryNote(f.otherNote);
    final media = NoteEditorDraftMedia(f.storage);
    final image = NoteEditorDraftImage([7, 8, 9, 10]);
    media.images['once.png'] = image;
    final file = io.File('${f.media.parent.path}/once.png');
    final before = _raw(f.db), history = f.history();
    var observed = false;
    final changed = ['First replacement', '<img src="once.png">'];
    final failure = StateError('actual route changed after file publication');
    await expectLater(
      editor.saveExistingNoteWithFieldMediaReceipt(
        content: content,
        noteId: f.otherNote,
        media: media,
        fields: changed,
        tags: [],
        verifyRoute: () {
          if (image.publication == NoteEditorDraftImagePublication.published) {
            expect(file.readAsBytesSync(), image.bytes);
            expect(f.db.autocommit, isFalse);
            observed = true;
            throw failure;
          }
        },
      ),
      throwsA(same(failure)),
    );
    expect(observed, isTrue);
    expect(image.publication, NoteEditorDraftImagePublication.published);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    final stamp = file.lastModifiedSync();
    final fresh = await editor.loadOrdinaryNote(f.otherNote);
    await editor.saveExistingNoteWithFieldMediaReceipt(
      content: fresh,
      noteId: f.otherNote,
      media: media,
      fields: changed,
      tags: [],
      verifyRoute: () {},
    );
    expect((await f.storage.getNote(f.otherNote))!.fields, changed);
    expect(file.readAsBytesSync(), image.bytes);
    expect(file.lastModifiedSync(), stamp);
    final after = _raw(f.db);
    await f.close();
    expect(_cold(f.path), after);
    expect(file.lastModifiedSync(), stamp);
    f.checkPhysicalMedia();
  });

  test('real-file test driver: actual existing media committed flush loss consumes old ordinary receipt; explicit current source reconciles', () async {
    final f = _Fixture(testFileMedia: true, injectFlush: true);
    addTearDown(f.dispose);
    await f.seed();
    final editor = CollectionCardBrowserController(f.runtime);
    final content = await editor.loadOrdinaryNote(f.otherNote);
    final media = NoteEditorDraftMedia(f.storage);
    final image = NoteEditorDraftImage([11, 12, 13, 14]);
    media.images['persisted.png'] = image;
    final changed = ['committed', '<img src="persisted.png">'];
    var lost = 0;
    f.flushHook = () {
      if (lost == 0 &&
          f.db.autocommit &&
          f.db
                  .select('SELECT flds FROM main.notes WHERE id=?', [
                    f.otherNote.toInt(),
                  ])
                  .single
                  .columnAt(0) ==
              changed.join('\x1f')) {
        lost++;
        throw StateError('actual note committed before flush failure');
      }
    };
    await expectLater(
      editor.saveExistingNoteWithFieldMediaReceipt(
        content: content,
        noteId: f.otherNote,
        media: media,
        fields: changed,
        tags: [],
        verifyRoute: () {},
      ),
      throwsA(isA<NoteEditorOrdinarySaveUnconfirmed>()),
    );
    expect(lost, 1);
    final committed = _raw(f.db), history = f.history();
    final file = io.File('${f.media.parent.path}/persisted.png');
    final stamp = file.lastModifiedSync();
    expect(file.readAsBytesSync(), image.bytes);
    expect(image.publication, NoteEditorDraftImagePublication.published);
    await expectLater(
      editor.saveExistingNoteWithFieldMediaReceipt(
        content: content,
        noteId: f.otherNote,
        media: media,
        fields: changed,
        tags: [],
        verifyRoute: () {},
      ),
      throwsStateError,
    );
    expect(_raw(f.db), committed);
    expect(f.history(), history);
    final fresh = await editor.loadOrdinaryNote(f.otherNote);
    expect(fresh.values, changed);
    await editor.saveExistingNoteWithFieldMediaReceipt(
      content: fresh,
      noteId: f.otherNote,
      media: media,
      fields: changed,
      tags: [],
      verifyRoute: () {},
    );
    expect(_raw(f.db), committed);
    expect(f.history(), history);
    expect(file.lastModifiedSync(), stamp);
    await f.close();
    expect(_cold(f.path), committed);
    f.checkPhysicalMedia();
  });

  test('actual bulk Browser conversion stale target epoch rejects full selected batch then fresh batch converts', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final type = (await f.capture(f.other)).notetype;
    final second = models.Note.newNote(type, randomU64: () => BigInt.from(991));
    second.fieldsMut().setAll(0, ['Second actual note', 'Back']);
    await f.storage.addNoteToDeck(second, Int64.ONE);
    final editor = CollectionCardBrowserController(f.runtime);
    await editor.updateMode(BrowserColumnMode.notes);
    final rows = [
      BrowserRowId.bigInt(BigInt.parse(f.otherNote.toString())),
      BrowserRowId.bigInt(BigInt.parse(second.id.toString())),
    ];
    final old = await editor.previewFieldConversion(
      rows,
      f.target.toString(),
      (info) async => info.input,
      () {},
    );
    expect(old.notes, 2);
    final before = _raw(f.db);
    await f.rename(await f.capture(f.target), 'Question');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    final history = f.history();
    await expectLater(old.apply(), throwsStateError);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    final fresh = await editor.previewFieldConversion(
      rows,
      f.target.toString(),
      (info) async => info.input,
      () {},
    );
    expect(fresh.notes, 2);
    await fresh.apply();
    for (final id in [f.otherNote, second.id]) {
      expect((await f.storage.getNote(id))!.notetypeId, f.target);
      expect((await f.storage.allCardsOfNote(id)), hasLength(2));
    }
    final after = _raw(f.db);
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    await f.storage.redoLastCollectionOperation();
    expect(_raw(f.db), after);
    await f.checkMedia();
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('real-file test driver: actual staged new media old source fails zero publication and fresh source adds one note', () async {
    final f = _Fixture(testFileMedia: true);
    addTearDown(f.dispose);
    await f.seed();
    final editor = CollectionCardBrowserController(f.runtime);
    final old = await editor.duplicateDraft(f.other);
    final media = NoteEditorDraftMedia(f.storage);
    final image = NoteEditorDraftImage([31, 32, 33, 34]);
    media.images['new-draft.png'] = image;
    final fields = ['Actual new draft', '<img src="new-draft.png">'];
    final before = _raw(f.db);
    await f.rename(await f.capture(f.other), 'Question');
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    final history = f.history();
    await expectLater(
      editor.saveNewNoteWithFieldReceipt(
        draft: old,
        fields: fields,
        tags: [],
        media: media,
        verifyRoute: () {},
      ),
      throwsStateError,
    );
    expect(old.note!.id, Int64.ZERO);
    expect(image.publication, NoteEditorDraftImagePublication.staged);
    expect(
      io.File('${f.media.parent.path}/new-draft.png').existsSync(),
      isFalse,
    );
    expect(_raw(f.db), before);
    expect(f.history(), history);
    final fresh = await editor.duplicateDraft(f.other);
    expect(
      await editor.saveNewNoteWithFieldReceipt(
        draft: fresh,
        fields: fields,
        tags: [],
        media: media,
        verifyRoute: () {},
      ),
      1,
    );
    final noteId = fresh.note!.id;
    expect(noteId, isNot(Int64.ZERO));
    expect((await f.storage.getNote(noteId))!.fields, fields);
    expect(image.publication, NoteEditorDraftImagePublication.published);
    expect(
      io.File('${f.media.parent.path}/new-draft.png').readAsBytesSync(),
      image.bytes,
    );
    final after = _raw(f.db);
    expect(after['notes']!.rows.length, before['notes']!.rows.length + 1);
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('actual guarded Add committed-response loss recovers read-only and refuses edits/reused authorization', () async {
    final f = _Fixture(injectFlush: true);
    addTearDown(f.dispose);
    await f.seed();
    final editor = CollectionCardBrowserController(f.runtime);
    final draft = await editor.duplicateDraft(f.other);
    final fields = ['actual lost Add', 'Original back'];
    final tags = ['original'];
    var lost = 0;
    f.flushHook = () {
      if (lost == 0 &&
          f.db.autocommit &&
          draft.note!.id != Int64.ZERO &&
          f.db
                  .select('SELECT flds FROM main.notes WHERE id=?', [
                    draft.note!.id.toInt(),
                  ])
                  .single
                  .columnAt(0) ==
              fields.join('\x1f')) {
        lost++;
        throw StateError('actual Add persisted before flush response');
      }
    };
    await expectLater(
      editor.saveNewNoteWithFieldReceipt(
        draft: draft,
        fields: fields,
        tags: tags,
        verifyRoute: () {},
      ),
      throwsA(
        isA<SqliteEditorFieldMutationUnconfirmed>().having(
          (e) => e.sqlCommitted,
          'actual SQL commit',
          isTrue,
        ),
      ),
    );
    expect(lost, 1);
    final id = draft.note!.id;
    expect(id, isNot(Int64.ZERO));
    final committed = _raw(f.db), history = f.history();
    await expectLater(
      editor.saveNewNoteWithFieldReceipt(
        draft: draft,
        fields: ['changed', 'Original back'],
        tags: tags,
        verifyRoute: () {},
      ),
      throwsA(isA<UnsupportedError>()),
    );
    expect(_raw(f.db), committed);
    expect(f.history(), history);
    final otherController = CollectionCardBrowserController(f.runtime);
    await expectLater(
      otherController.saveNewNoteWithFieldReceipt(
        draft: draft,
        fields: fields,
        tags: tags,
        verifyRoute: () {},
      ),
      throwsStateError,
    );
    expect(_raw(f.db), committed);
    expect(f.history(), history);
    expect(
      await editor.saveNewNoteWithFieldReceipt(
        draft: draft,
        fields: fields,
        tags: tags,
        verifyRoute: () {},
      ),
      1,
    );
    expect(_raw(f.db), committed);
    expect(f.history(), history);
    final actual = (await f.storage.getNote(id))!;
    actual.fieldsMut()[1] = 'real independent edit';
    await f.storage.updateExistingNote(actual);
    final changed = _raw(f.db), changedHistory = f.history();
    await expectLater(
      editor.saveNewNoteWithFieldReceipt(
        draft: draft,
        fields: fields,
        tags: tags,
        verifyRoute: () {},
      ),
      throwsStateError,
    );
    expect(_raw(f.db), changed);
    expect(f.history(), changedHistory);
    expect((await f.storage.getNote(id))!.fields, [
      'actual lost Add',
      'real independent edit',
    ]);
    await f.checkMedia();
    await f.close();
    expect(_cold(f.path), changed);
    f.checkPhysicalMedia();
  });

  test('actual independent cloned profile with reused IDs refuses original Add receipt and draft', () async {
    final a = _Fixture(injectFlush: true);
    final b = _Fixture(profile: const ProfileId('field-receipt-clone'));
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    await a.seed();
    final editor = CollectionCardBrowserController(a.runtime);
    final draft = await editor.duplicateDraft(a.other);
    const fields = ['confirmed original Add', 'Back'];
    const tags = <String>[];
    var lost = 0;
    a.flushHook = () {
      if (lost == 0 && a.db.autocommit && draft.note!.id != Int64.ZERO) {
        lost++;
        throw StateError('actual committed Add response lost before clone');
      }
    };
    await expectLater(
      editor.saveNewNoteWithFieldReceipt(
        draft: draft,
        fields: fields,
        tags: tags,
        verifyRoute: () {},
      ),
      throwsA(isA<SqliteEditorFieldMutationUnconfirmed>()),
    );
    expect(lost, 1);
    final id = draft.note!.id;
    final original = _raw(a.db);
    a.flushHook = null;
    await a.runtime.flushPendingWrites();
    await a.close();
    final checkpoint = sqlite3.open(a.path, mode: OpenMode.readWrite);
    try {
      registerUnicaseCollation(checkpoint);
      final row = checkpoint
          .select('PRAGMA main.wal_checkpoint(TRUNCATE)')
          .single;
      expect(row.columnAt(0), 0);
      expect(row.columnAt(1), row.columnAt(2));
      checkpoint.execute('BEGIN EXCLUSIVE');
      checkpoint.execute('ROLLBACK');
      expect(checkpoint.autocommit, isTrue);
    } finally {
      checkpoint.close();
    }
    expect(_cold(a.path), original);
    final wal = io.File('${a.path}-wal');
    expect(wal.existsSync() ? wal.lengthSync() : 0, 0);
    for (final suffix in ['', '-wal', '-shm', '-journal']) {
      expect(io.File(b.path + suffix).existsSync(), isFalse);
    }
    io.File(a.path).copySync(b.path);
    b.media.parent.createSync(recursive: true);
    a.media.copySync(b.media.path);
    b.media.setLastModifiedSync(a.mediaModified);
    b.mediaModified = b.media.lastModifiedSync();
    expect(_cold(b.path), original);
    await b.open();
    expect(b.runtime.openProfileId, b.profile);
    expect(b.profile, isNot(a.profile));
    expect((await b.storage.getNote(id))!.fields, fields);
    final before = _raw(b.db), history = b.history();
    final foreign = CollectionCardBrowserController(b.runtime);
    await expectLater(
      foreign.saveNewNoteWithFieldReceipt(
        draft: draft,
        fields: fields,
        tags: tags,
        verifyRoute: () {},
      ),
      throwsStateError,
    );
    expect(_raw(b.db), before);
    expect(b.history(), history);
    await b.checkMedia();
    await b.close();
    expect(_cold(b.path), before);
    expect(_cold(a.path), original);
    a.checkPhysicalMedia();
    b.checkPhysicalMedia();
  });

  test('actual final Add/default owner callbacks cannot write unrelated rows before true commit', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    // Create actual redo history to prove known rollback does not clear it.
    await f.rename(await f.capture(f.target), 'Question');
    await f.storage.undoLastCollectionOperation();
    final before = _raw(f.db), history = f.history();
    expect(history.$3, isTrue);
    final old = await f.capture(f.other), target = await f.capture(f.target);
    final note = models.Note.newNote(
      old.notetype,
      randomU64: () => BigInt.from(993),
    );
    note.fieldsMut().setAll(0, ['guarded actual Add', 'Back']);
    var collateral = 0;
    await expectLater(
      f.storage.addNoteToDeck(
        note,
        Int64.ONE,
        fieldAdmission: SqliteEditorFieldAdmission(
          sources: [old.fieldStructure],
          verifyOwner: () {
            if (!f.db.autocommit && note.id != Int64.ZERO && collateral == 0) {
              f.db.execute('UPDATE main.notes SET flags=flags+1 WHERE id=?', [
                f.targetNote.toInt(),
              ]);
              collateral = f.db.updatedRows;
            }
          },
        ),
      ),
      throwsStateError,
    );
    expect(collateral, 1);
    expect(note.id, Int64.ZERO);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    final initial = f.storage.readCollectionConfigInt64('curModel');
    final nextType = initial == f.target ? f.other : f.target;
    final originalType = nextType == f.target ? old : target;
    final destination = nextType == f.target ? target : old;
    collateral = 0;
    void checkDefault() {
      if (!f.db.autocommit &&
          f.storage.readCollectionConfigInt64('curModel') == nextType &&
          collateral == 0) {
        f.db.execute('UPDATE main.notes SET flags=flags+1 WHERE id=?', [
          f.targetNote.toInt(),
        ]);
        collateral = f.db.updatedRows;
      }
    }

    await expectLater(
      f.storage.writeDraftEditorTypeDefaults(
        nextType,
        originalTypeId: originalType.id,
        beforeEditorWrite: checkDefault,
        withNotetypeDefault: (deck) => deck,
        fieldAdmission: SqliteEditorFieldAdmission(
          sources: [originalType.fieldStructure, destination.fieldStructure],
          verifyOwner: checkDefault,
        ),
      ),
      throwsStateError,
    );
    expect(collateral, 1);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    expect(f.db.autocommit, isTrue);
    await f.checkMedia();
    await f.close();
    expect(_cold(f.path), before);
    f.checkPhysicalMedia();
  });

  test('scoped conversion capture and late write guards roll back real collateral row changes and preserve redo', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    await f.rename(await f.capture(f.target), 'Question');
    await f.storage.undoLastCollectionOperation();
    final before = _raw(f.db), history = f.history();
    expect(history.$3, isTrue);
    var actual = 0;
    void collateral() {
      f.db.execute('UPDATE main.notes SET flags=flags+1 WHERE id=?', [
        f.targetNote.toInt(),
      ]);
      actual = f.db.updatedRows;
    }

    Future<SqliteFieldConversionSource> capture(void Function() guard) =>
        f.storage.captureFieldConversionSource(
          noteIds: [f.otherNote],
          sourceTypeId: f.other,
          targetTypeId: f.target,
          verifyOwner: guard,
        );
    await expectLater(
      capture(() {
        if (!f.db.autocommit && actual == 0) collateral();
      }),
      throwsStateError,
    );
    expect(actual, 1);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    actual = 0;
    Future<void> apply(
      SqliteFieldConversionSource source,
      void Function() guard,
    ) {
      final original = source.notes.single;
      return f.storage.convertEditorNote(
        expected: original,
        schema: source.schema,
        targetId: f.target,
        fields: original.fields,
        tags: original.tags,
        fieldMap: [0, 1],
        templateMap: [0, -1],
        fieldSource: source,
        verifyFieldOwner: guard,
      );
    }

    await expectLater(
      apply(await capture(() {}), () {
        if (!f.db.autocommit &&
            actual == 0 &&
            f.db
                    .select('SELECT mid FROM main.notes WHERE id=?', [
                      f.otherNote.toInt(),
                    ])
                    .single
                    .columnAt(0) ==
                f.target.toInt()) {
          collateral();
        }
      }),
      throwsStateError,
    );
    expect(actual, 1);
    expect(f.db.autocommit, isTrue);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    await apply(await capture(() {}), () {});
    final after = _raw(f.db);
    expect((await f.storage.getNote(f.otherNote))!.notetypeId, f.target);
    await f.storage.undoLastCollectionOperation();
    expect(_raw(f.db), before);
    await f.storage.redoLastCollectionOperation();
    expect(_raw(f.db), after);
    await f.checkMedia();
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('scoped Sort and Cloze late owner callbacks cannot introduce collateral database writes', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    await f.rename(await f.capture(f.target), 'Question');
    await f.storage.undoLastCollectionOperation();
    final before = _raw(f.db), history = f.history();
    expect(history.$3, isTrue);
    String rawConfig(Int64 id) =>
        f.db
                .select('SELECT hex(config) FROM main.notetypes WHERE id=?', [
                  id.toInt(),
                ])
                .single
                .columnAt(0)
            as String;
    var actual = 0;
    void collateralAfterTypeWrite(Int64 id, String original) {
      if (!f.db.autocommit && actual == 0 && rawConfig(id) != original) {
        f.db.execute('UPDATE main.notes SET flags=flags+1 WHERE id=?', [
          f.otherNote.toInt(),
        ]);
        actual = f.db.updatedRows;
      }
    }

    final sort = await f.capture(f.target);
    final ordinal = sort.notetype.config.sortFieldIdx == 0 ? 1 : 0;
    final sortConfig = rawConfig(f.target);
    await expectLater(
      f.storage.updateNotetypeSortField(
        expected: sort.notetype,
        newOrdinal: ordinal,
        fieldStructure: sort.fieldStructure,
        verifyOwner: () => collateralAfterTypeWrite(f.target, sortConfig),
      ),
      throwsStateError,
    );
    expect(actual, 1);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    final cloze = await f.capture(f.cloze);
    final originalCloze = cloze.notetype;
    final editedCloze = models.Notetype.fromProto(
      originalCloze.toProto()
        ..config.css = '${originalCloze.config.css}\n.card { color: green; }',
    );
    final clozeConfig = rawConfig(f.cloze);
    actual = 0;
    await expectLater(
      f.storage.updateNotetypeTemplateFormats(
        expected: originalCloze,
        edited: editedCloze,
        fieldStructure: cloze.fieldStructure,
        verifyFieldOwner: () => collateralAfterTypeWrite(f.cloze, clozeConfig),
      ),
      throwsStateError,
    );
    expect(actual, 1);
    expect(f.db.autocommit, isTrue);
    expect(_raw(f.db), before);
    expect(f.history(), history);
    final fresh = await f.capture(f.target);
    expect(
      (await f.storage.updateNotetypeSortField(
        expected: fresh.notetype,
        newOrdinal: ordinal,
        fieldStructure: fresh.fieldStructure,
        verifyOwner: () {},
      )).config.sortFieldIdx,
      ordinal,
    );
    final freshCloze = await f.capture(f.cloze);
    expect(
      await f.storage.updateNotetypeTemplateFormats(
        expected: freshCloze.notetype,
        edited: editedCloze,
        fieldStructure: freshCloze.fieldStructure,
        verifyFieldOwner: () {},
      ),
      isTrue,
    );
    final after = _raw(f.db);
    await f.checkMedia();
    await f.close();
    expect(_cold(f.path), after);
    f.checkPhysicalMedia();
  });

  test('actual Native SQLite directory driver is read-only and field guard refuses image without data changes', () async {
    final f = _Fixture();
    addTearDown(f.dispose);
    await f.seed();
    final editor = CollectionCardBrowserController(f.runtime);
    expect(f.storage.canPublishEditorMedia, isFalse);
    expect(f.storage.canWriteMedia, isFalse);
    expect(editor.canInsertImages, isFalse);
    final content = await editor.loadOrdinaryNote(f.otherNote);
    final before = _raw(f.db), history = f.history();
    await expectLater(
      editor.addImageWithFieldReceipt(
        content: content,
        image: PickedNoteImage(name: 'no-native-write.png', bytes: [1, 2]),
        verifyRoute: () {},
      ),
      throwsA(isA<PortableIoUnsupported>()),
    );
    expect(
      io.File('${f.media.parent.path}/no-native-write.png').existsSync(),
      isFalse,
    );
    expect(_raw(f.db), before);
    expect(f.history(), history);
    await f.checkMedia();
    await f.close();
    expect(_cold(f.path), before);
    f.checkPhysicalMedia();
  });

  for (final loseCommit in [false, true]) {
    test(
      'real-file test driver immediate publication retains ${loseCommit ? 'unknown' : 'known'} file receipt and never resends',
      () async {
        final f = _Fixture(testFileMedia: true);
        addTearDown(f.dispose);
        await f.seed();
        final editor = CollectionCardBrowserController(f.runtime);
        final content = await editor.loadOrdinaryNote(f.otherNote);
        final before = _raw(f.db), history = f.history();
        final file = io.File('${f.media.parent.path}/immediate.png');
        final image = PickedNoteImage(
          name: 'immediate.png',
          bytes: [60, 61, 62],
        );
        var actualCommissions = 0;
        f.filePublisher!.afterActualCommit = () {
          actualCommissions++;
          expect(file.readAsBytesSync(), image.bytes);
          if (loseCommit) {
            throw StateError('actual file committed before response was lost');
          }
        };
        void verify() {
          if (!loseCommit && actualCommissions != 0) {
            throw StateError('actual route expired after file commit');
          }
        }

        await expectLater(
          editor.addImageWithFieldReceipt(
            content: content,
            image: image,
            verifyRoute: verify,
          ),
          throwsA(
            isA<NoteEditorImmediateMediaUnconfirmed>()
                .having((e) => e.filename, 'actual file', 'immediate.png')
                .having(
                  (e) => e.publishedKnown,
                  'actual confirmed return',
                  !loseCommit,
                ),
          ),
        );
        expect(actualCommissions, 1);
        final stamp = file.lastModifiedSync();
        expect(file.readAsBytesSync(), image.bytes);
        expect(_raw(f.db), before);
        expect(f.history(), history);
        await expectLater(
          editor.addImageWithFieldReceipt(
            content: content,
            image: image,
            verifyRoute: () {},
          ),
          throwsA(isA<NoteEditorImmediateMediaUnconfirmed>()),
        );
        expect(actualCommissions, 1);
        expect((await f.storage.listMedia()).toSet(), {
          'fixture.png',
          'immediate.png',
        });
        expect(file.lastModifiedSync(), stamp);
        expect(_raw(f.db), before);
        expect(f.history(), history);
        await f.close();
        expect(_cold(f.path), before);
        expect(file.lastModifiedSync(), stamp);
        f.checkPhysicalMedia();
      },
    );
  }

  testWidgets(
    'real existing conversion dropdown and own mapping popup reject covering route ABA; fresh confirmed mapping writes',
    (tester) async {
      final f = _Fixture();
      var cleanup = false;
      addTearDown(() async {
        if (!cleanup) {
          await f.dispose();
        } else if (f.closed) {
          await f.directory.delete(recursive: true);
        }
      });
      await tester.runAsync(f.seed);
      final editor = CollectionCardBrowserController(f.runtime);
      final navigator = GlobalKey<NavigatorState>();
      final before = _raw(f.db), history = f.history();
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(750, 950));
      Future<void> until(bool Function() ready, String stage) async {
        final elapsed = Stopwatch()..start();
        for (
          var i = 0;
          i < 320 && elapsed.elapsed < const Duration(seconds: 8);
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 25));
          if (ready()) return;
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
        }
        fail('Actual conversion UI did not reach $stage.');
      }

      final type = find.byType(DropdownButtonFormField<Int64>);
      final done = find.widgetWithText(FilledButton, 'Done');
      Future<void> choose() async {
        await until(
          () => type.hitTestable().evaluate().length == 1,
          'existing type selector',
        );
        await tester.tap(type.hitTestable());
        final target = find.text('Basic (and reversed card)').hitTestable();
        await until(() => target.evaluate().isNotEmpty, 'actual target popup');
        await tester.tap(target.last);
        await until(
          () => done.hitTestable().evaluate().length == 1,
          'actual mapping dialog after picker closes',
        );
      }

      final mappingKeys = [
        ValueKey('${AppLocalizationsEn().mappingFields}-0'),
        ValueKey('${AppLocalizationsEn().mappingFields}-1'),
      ];
      final mappingChoice = find.byKey(
        const Key('field-conversion-choice-dialog'),
      );
      Finder choiceOption(int index) => find.descendant(
        of: mappingChoice,
        matching: find.byKey(ValueKey('field-conversion-choice-option-$index')),
      );
      Future<void> openChoice(int index, {bool keyboard = false}) async {
        final button = find.byKey(mappingKeys[index]).hitTestable();
        await until(
          () => button.evaluate().length == 1,
          'actual mapping selector',
        );
        if (keyboard) {
          await _activateConversionChoiceByKeyboard(tester, button);
        } else {
          await tester.tap(button);
        }
        await until(
          () => mappingChoice.hitTestable().evaluate().length == 1,
          'actual explicitly owned mapping choice dialog',
        );
      }

      (Object, StackTrace)? primary;
      try {
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: NoteEditorScreen(port: editor, noteId: f.otherNote),
          ),
        );
        await choose();
        await openChoice(0);
        unawaited(
          navigator.currentState!.push<void>(
            MaterialPageRoute(
              builder: (_) =>
                  const Scaffold(body: Text('Unrelated conversion cover')),
            ),
          ),
        );
        await until(
          () =>
              find
                  .text('Unrelated conversion cover')
                  .hitTestable()
                  .evaluate()
                  .length ==
              1,
          'actual cover',
        );
        navigator.currentState!.pop();
        final cancelChoice = find
            .byKey(const Key('field-conversion-choice-cancel'))
            .hitTestable();
        await until(
          () => cancelChoice.evaluate().length == 1,
          'covered owned child returned',
        );
        await tester.tap(cancelChoice);
        await until(
          () =>
              done.hitTestable().evaluate().length == 1 &&
              mappingChoice.evaluate().isEmpty,
          'same mapping route returned',
        );
        await tester.tap(done.hitTestable());
        await until(
          () =>
              find
                  .text('The conversion changed. Cancel and reopen the editor.')
                  .evaluate()
                  .length ==
              1,
          'old modal confirmation rejected',
        );
        expect(_raw(f.db), before);
        expect(f.history(), history);
        await tester.tap(
          find.widgetWithText(TextButton, 'Cancel').hitTestable().last,
        );
        await until(
          () =>
              done.evaluate().isEmpty &&
              type.hitTestable().evaluate().length == 1,
          'old modal canceled',
        );
        await choose();
        // Actual own dropdowns within the mapping dialog. Swap the two field
        // assignments; this is the legitimate nested popup the guard admits.
        await openChoice(0);
        await until(
          () => choiceOption(2).hitTestable().evaluate().length == 1,
          'first exact mapping Back',
        );
        await tester.tap(choiceOption(2).hitTestable());
        await until(
          () => mappingChoice.evaluate().isEmpty,
          'first mapping returned',
        );
        expect(
          find.descendant(
            of: find.byKey(mappingKeys[0]),
            matching: find.text('Back'),
          ),
          findsOneWidget,
        );
        await openChoice(1, keyboard: true);
        await until(
          () => choiceOption(1).hitTestable().evaluate().length == 1,
          'second exact mapping Front',
        );
        await _activateConversionChoiceByKeyboard(
          tester,
          choiceOption(1).hitTestable(),
        );
        await until(
          () => mappingChoice.evaluate().isEmpty,
          'keyboard mapping returned',
        );
        expect(
          find.descendant(
            of: find.byKey(mappingKeys[1]),
            matching: find.text('Front'),
          ),
          findsOneWidget,
        );
        await until(
          () =>
              done.hitTestable().evaluate().length == 1 &&
              tester.widget<FilledButton>(done).onPressed != null,
          'fresh custom mapping ready',
        );
        await tester.tap(done.hitTestable());
        await until(
          () =>
              done.evaluate().isEmpty &&
              f.db
                      .select('SELECT mid FROM main.notes WHERE id=?', [
                        f.otherNote.toInt(),
                      ])
                      .single
                      .columnAt(0) ==
                  f.target.toInt() &&
              find.byKey(const Key('note-field-0')).evaluate().length == 1 &&
              tester
                      .widget<TextField>(find.byKey(const Key('note-field-0')))
                      .controller!
                      .text ==
                  'Unrelated',
          'actual converted editor and custom mapping',
        );
        final after = _raw(f.db);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await f.storage.undoLastCollectionOperation();
          expect(_raw(f.db), before);
          await f.storage.redoLastCollectionOperation();
          expect(_raw(f.db), after);
          await f.checkMedia();
          await f.close();
        });
        expect(_cold(f.path), after);
        f.checkPhysicalMedia();
      } on Object catch (error, stack) {
        primary = (error, stack);
        rethrow;
      } finally {
        cleanup = true;
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          if (!f.closed) await tester.runAsync(f.close);
        } on Object catch (error, stack) {
          if (primary == null) Error.throwWithStackTrace(error, stack);
        }
      }
    },
  );

  testWidgets(
    'actual Browser conversion target pointer and keyboard choice, covered child refusal and fresh persisted conversion',
    (tester) async {
      final f = _Fixture();
      var cleanup = false;
      addTearDown(() async {
        if (!cleanup) {
          await f.dispose();
        } else if (f.closed) {
          await f.directory.delete(recursive: true);
        }
      });
      final editor = CollectionCardBrowserController(f.runtime);
      await tester.runAsync(() async {
        await f.seed();
        await editor.updateMode(BrowserColumnMode.notes);
      });
      final navigator = GlobalKey<NavigatorState>();
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(900, 950));
      Future<void> until(bool Function() ready, String stage) async {
        final elapsed = Stopwatch()..start();
        for (
          var i = 0;
          i < 320 && elapsed.elapsed < const Duration(seconds: 8);
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 25));
          if (ready()) return;
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
        }
        fail('Actual Browser conversion did not reach $stage.');
      }

      final strings = AppLocalizationsEn();
      final row = find
          .byKey(ValueKey('browser-row-${f.otherNote}'))
          .hitTestable();
      final bulk = find.byTooltip(strings.browserBulkActions).hitTestable();
      final target = find
          .byKey(const Key('field-conversion-browser-target'))
          .hitTestable();
      final choice = find.byKey(const Key('field-conversion-choice-dialog'));
      final chosen = find
          .descendant(
            of: choice,
            matching: find.widgetWithText(
              TextButton,
              'Basic (and reversed card)',
            ),
          )
          .hitTestable();
      final review = find
          .widgetWithText(FilledButton, strings.batchReview)
          .hitTestable();
      final done = find.widgetWithText(FilledButton, 'Done').hitTestable();
      final commit = find
          .widgetWithText(FilledButton, strings.batchCommit)
          .hitTestable();
      Future<void> selectTarget({bool keyboard = false}) async {
        await until(
          () => target.evaluate().length == 1,
          'real Browser target control',
        );
        if (keyboard) {
          await _activateConversionChoiceByKeyboard(tester, target);
        } else {
          await tester.tap(target);
        }
        await until(
          () => chosen.evaluate().length == 1,
          'actual target child dialog',
        );
        if (keyboard) {
          await _activateConversionChoiceByKeyboard(tester, chosen);
        } else {
          await tester.tap(chosen);
        }
        await until(
          () =>
              choice.evaluate().isEmpty &&
              review.evaluate().length == 1 &&
              tester.widget<FilledButton>(review).onPressed != null,
          'actual target choice returned',
        );
      }

      Future<void> openConversion() async {
        await until(() => bulk.evaluate().length == 1, 'actual bulk menu');
        await tester.tap(bulk);
        final item = find.text(strings.noteEditorNoteType).hitTestable();
        await until(
          () => item.evaluate().length == 1,
          'actual conversion menu item',
        );
        await tester.tap(item);
        await until(() => target.evaluate().length == 1, 'target dialog');
      }

      (Object, StackTrace)? primary;
      try {
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: CardBrowserScreen(controller: editor),
          ),
        );
        await until(() => row.evaluate().length == 1, 'actual note row');
        await tester.longPress(row);
        await openConversion();
        final before = _raw(f.db), history = f.history();
        await selectTarget();
        await tester.tap(target);
        await until(
          () => choice.hitTestable().evaluate().length == 1,
          'target child reopened',
        );
        unawaited(
          navigator.currentState!.push<void>(
            MaterialPageRoute(
              builder: (_) => const Scaffold(
                body: Text('Unrelated Browser conversion cover'),
              ),
            ),
          ),
        );
        await until(
          () =>
              find
                  .text('Unrelated Browser conversion cover')
                  .hitTestable()
                  .evaluate()
                  .length ==
              1,
          'cover actual target child',
        );
        navigator.currentState!.pop();
        final cancelChild = find
            .byKey(const Key('field-conversion-choice-cancel'))
            .hitTestable();
        await until(
          () => cancelChild.evaluate().length == 1,
          'same child restored',
        );
        await tester.tap(cancelChild);
        await until(
          () => choice.evaluate().isEmpty && review.evaluate().length == 1,
          'covered child canceled',
        );
        await tester.tap(review);
        await tester.pump(const Duration(milliseconds: 350));
        expect(target.evaluate().length, 1);
        expect(done.evaluate(), isEmpty);
        expect(_raw(f.db), before);
        expect(f.history(), history);
        await tester.tap(
          find.widgetWithText(TextButton, strings.cancel).hitTestable().last,
        );
        await until(
          () => target.evaluate().isEmpty && bulk.evaluate().length == 1,
          'old target dialog canceled',
        );
        await openConversion();
        await selectTarget(keyboard: true);
        await tester.tap(review);
        await until(
          () => done.evaluate().length == 1,
          'actual mapping for fresh target',
        );
        // Default mapping is real source-name mapping; the separate note
        // editor journey exercises actual custom keyboard/pointer mapping.
        await tester.tap(done);
        await until(
          () =>
              commit.evaluate().length == 1 &&
              tester.widget<FilledButton>(commit).onPressed != null,
          'actual batch confirmation',
        );
        await tester.tap(commit);
        await until(
          () =>
              commit.evaluate().isEmpty &&
              f.db
                      .select('SELECT mid FROM main.notes WHERE id=?', [
                        f.otherNote.toInt(),
                      ])
                      .single
                      .columnAt(0) ==
                  f.target.toInt(),
          'actual committed Browser conversion',
        );
        final after = _raw(f.db);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await f.storage.undoLastCollectionOperation();
          expect(_raw(f.db), before);
          await f.storage.redoLastCollectionOperation();
          expect(_raw(f.db), after);
          await f.checkMedia();
          await f.close();
        });
        expect(_cold(f.path), after);
        f.checkPhysicalMedia();
      } on Object catch (error, stack) {
        primary = (error, stack);
        rethrow;
      } finally {
        cleanup = true;
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          if (!f.closed) await tester.runAsync(f.close);
        } on Object catch (error, stack) {
          if (primary == null) Error.throwWithStackTrace(error, stack);
        }
      }
    },
  );

  testWidgets(
    'actual Reviewer existing and new editor routes reject stale field ABA, fresh ordinary saves and selected type',
    (tester) async {
      final f = _Fixture();
      var cleanup = false;
      addTearDown(() async {
        if (!cleanup) {
          await f.dispose();
        } else if (f.closed) {
          await f.directory.delete(recursive: true);
        }
      });
      Int64? selectedCard;
      await tester.runAsync(() async {
        await f.seed();
        selectedCard = (await f.storage.allCardIdsOfNoteInTemplateOrder(
          f.otherNote,
        )).single;
        f.db.execute('UPDATE main.cards SET queue=-1');
        f.db.execute('UPDATE main.cards SET queue=0,type=0,due=1 WHERE id=?', [
          selectedCard!.toInt(),
        ]);
      });
      final reviewer = CollectionReviewerSessionController(
        f.runtime,
        Int64.ONE,
      );
      var reviewerDisposed = false;
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(750, 950));
      Future<void> until(bool Function() ready, String stage) async {
        final elapsed = Stopwatch()..start();
        for (
          var i = 0;
          i < 320 && elapsed.elapsed < const Duration(seconds: 8);
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 25));
          if (ready()) return;
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
        }
        fail('Actual Reviewer editor did not reach $stage.');
      }

      final tool = find.byKey(const Key('review-tools'));
      final save = find.byKey(const Key('note-editor-save'));
      final first = find.byKey(const Key('note-field-0'));
      final second = find.byKey(const Key('note-field-1'));
      bool editorReady() =>
          save.hitTestable().evaluate().length == 1 &&
          first.evaluate().length == 1 &&
          tester.widget<TextField>(first).enabled == true;
      Future<void> menu(ViewerCommand command) async {
        await until(
          () =>
              tool.hitTestable().evaluate().length == 1 &&
              tester.widget<PopupMenuButton<ViewerCommand>>(tool).enabled,
          'review tools',
        );
        await tester.tap(tool);
        final item = find.byWidgetPredicate(
          (widget) =>
              widget is PopupMenuItem<ViewerCommand> && widget.value == command,
        );
        await until(() => item.evaluate().length == 1, 'actual reviewer menu');
        await tester.ensureVisible(item);
        await tester.tap(item);
        await until(editorReady, 'actual reviewer editor route');
      }

      Future<void> discard() async {
        final cancel = find.widgetWithText(TextButton, 'Cancel').hitTestable();
        await tester.ensureVisible(cancel.last);
        await tester.tap(cancel.last);
        final discard = find
            .widgetWithText(FilledButton, 'Discard changes')
            .hitTestable();
        await until(
          () =>
              discard.evaluate().isNotEmpty ||
              tool.hitTestable().evaluate().length == 1,
          'actual editor exit',
        );
        if (discard.evaluate().isNotEmpty) await tester.tap(discard.last);
        await until(
          () =>
              tool.hitTestable().evaluate().length == 1 &&
              save.evaluate().isEmpty,
          'reviewer route restored',
        );
      }

      Future<void> renameUndo(Int64 type) async {
        await tester.runAsync(() async {
          await f.rename(await f.capture(type), 'Question');
          await f.storage.undoLastCollectionOperation();
        });
      }

      (Object, StackTrace)? primary;
      try {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: ReviewerScreen(controller: reviewer),
          ),
        );
        await until(
          () =>
              reviewer.current?.schedulingSnapshot == selectedCard &&
              tool.hitTestable().evaluate().length == 1,
          'real selected card',
        );
        await menu(ViewerCommand.EDIT);
        final original = _raw(f.db);
        await renameUndo(f.other);
        expect(_raw(f.db), original);
        final history = f.history();
        await tester.enterText(first, 'stale reviewer edit');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await until(
          () =>
              editorReady() &&
              find
                      .text('Changes could not be saved. Try again.')
                      .evaluate()
                      .length ==
                  1,
          'stale ordinary reviewer Save rejected',
        );
        expect(_raw(f.db), original);
        expect(f.history(), history);
        await discard();
        expect(reviewer.current?.schedulingSnapshot, selectedCard);
        await menu(ViewerCommand.EDIT);
        await tester.enterText(first, 'actual reviewer committed edit');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await until(
          () =>
              tool.hitTestable().evaluate().length == 1 &&
              save.evaluate().isEmpty &&
              reviewer.current?.card.questionHtml.contains(
                    'actual reviewer committed edit',
                  ) ==
                  true,
          'fresh reviewer Save and real review refresh',
        );
        expect(
          f.db
              .select('SELECT flds FROM main.notes WHERE id=?', [
                f.otherNote.toInt(),
              ])
              .single
              .columnAt(0),
          'actual reviewer committed edit\x1fUnrelated',
        );
        expect(reviewer.current?.schedulingSnapshot, selectedCard);

        await menu(ViewerCommand.ADD_NOTE);
        final selector = find.byType(DropdownButtonFormField<Int64>);
        await tester.ensureVisible(selector);
        await tester.tap(selector);
        final basic = find.text('Basic').hitTestable();
        await until(
          () => basic.evaluate().isNotEmpty,
          'real reviewer Add type popup',
        );
        await tester.tap(basic.last);
        await until(
          () =>
              editorReady() &&
              tester.widget<TextField>(first).decoration?.labelText == 'Front',
          'actual field-bound type change and fresh draft',
        );
        final beforeAdd = _raw(f.db);
        await renameUndo(f.other);
        expect(_raw(f.db), beforeAdd);
        final addHistory = f.history();
        await tester.enterText(first, 'stale reviewer new');
        await tester.enterText(second, 'Back');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await until(
          () =>
              editorReady() &&
              find
                      .text('Changes could not be saved. Try again.')
                      .evaluate()
                      .length ==
                  1,
          'stale reviewer Add rejected',
        );
        expect(_raw(f.db), beforeAdd);
        expect(f.history(), addHistory);
        await discard();
        await menu(ViewerCommand.ADD_NOTE);
        expect(tester.widget<TextField>(first).decoration?.labelText, 'Front');
        await tester.enterText(first, 'fresh actual reviewer Add');
        await tester.enterText(second, 'Back');
        await tester.ensureVisible(save);
        await tester.tap(save);
        await until(
          () =>
              editorReady() &&
              tester.widget<TextField>(first).controller!.text.isEmpty &&
              f.db
                      .select('SELECT count(*) FROM main.notes WHERE flds=?', [
                        'fresh actual reviewer Add\x1fBack',
                      ])
                      .single
                      .columnAt(0) ==
                  1,
          'actual Reviewer Add once and fresh blank draft',
        );
        await discard();
        expect(reviewer.current?.schedulingSnapshot, selectedCard);
        final after = _raw(f.db);
        await tester.pumpWidget(const SizedBox.shrink());
        reviewer.dispose();
        reviewerDisposed = true;
        await tester.runAsync(() async {
          await f.checkMedia();
          await f.close();
        });
        expect(_cold(f.path), after);
        f.checkPhysicalMedia();
      } on Object catch (error, stack) {
        primary = (error, stack);
        rethrow;
      } finally {
        cleanup = true;
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          if (!reviewerDisposed) {
            reviewer.dispose();
            reviewerDisposed = true;
          }
          if (!f.closed) await tester.runAsync(f.close);
        } on Object catch (error, stack) {
          if (primary == null) Error.throwWithStackTrace(error, stack);
        }
      }
    },
  );

  testWidgets(
    'actual user rename field dialog cancel/no-op then one confirmed rename returns fresh editor, UndoRedo and cold',
    (tester) async {
      final f = _Fixture();
      var cleanupAttempted = false;
      addTearDown(() async {
        if (!cleanupAttempted) {
          await f.dispose();
        } else if (f.closed) {
          await f.directory.delete(recursive: true);
        }
      });
      await tester.runAsync(() async {
        await f.seed();
      });
      final editor = CollectionCardBrowserController(f.runtime);
      final before = _raw(f.db), history = f.history();
      final navigator = GlobalKey<NavigatorState>();
      final entered = Completer<void>(), release = Completer<void>();
      Future<void>? blocker;
      Object? blockerError;
      StackTrace? blockerStack;
      var blockerDone = false;
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(700, 900));
      Future<void> until(bool Function() ready, String stage) async {
        final clock = Stopwatch()..start();
        for (
          var frame = 0;
          frame < 320 && clock.elapsed < const Duration(seconds: 8);
          frame++
        ) {
          await tester.pump(const Duration(milliseconds: 25));
          if (ready()) return;
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 25)),
          );
        }
        fail('Actual field rename widget did not reach $stage');
      }

      final open = find.byKey(const Key('card-template-rename-field'));
      final name = find.byKey(const Key('card-template-rename-field-name'));
      final apply = find.byKey(const Key('card-template-rename-field-apply'));
      bool openReady() =>
          open.hitTestable().evaluate().length == 1 &&
          tester.widget<TextButton>(open).onPressed != null;
      bool applyReady() =>
          apply.hitTestable().evaluate().length == 1 &&
          tester.widget<FilledButton>(apply).onPressed != null;
      (Object, StackTrace)? primary;
      try {
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: CardTemplateEditorScreen(port: editor, notetypeId: f.target),
          ),
        );
        await until(openReady, 'actual field action');
        final text = find.byKey(const Key('card-template-editor-text'));
        await tester.ensureVisible(text);
        final originalTemplate = tester
            .widget<TextField>(text)
            .controller!
            .text;
        await tester.enterText(text, '$originalTemplate dirty');
        await tester.pump();
        expect(tester.widget<TextButton>(open).onPressed, isNull);
        await tester.enterText(text, originalTemplate);
        await tester.pump();
        await tester.ensureVisible(open);
        await until(openReady, 'clean field action');
        await tester.tap(open.hitTestable());
        await until(
          () => name.hitTestable().evaluate().length == 1,
          'actual first dialog',
        );
        expect(tester.widget<TextField>(name).controller!.text, 'Front');
        final cancel = find.widgetWithText(TextButton, 'Cancel').hitTestable();
        expect(cancel, findsOneWidget);
        await tester.tap(cancel);
        await until(
          () => openReady() && apply.evaluate().isEmpty,
          'real Cancel',
        );
        expect(_raw(f.db), before);
        expect(f.history(), history);
        await tester.tap(open.hitTestable());
        await until(applyReady, 'actual no-op consent');
        expect(tester.widget<TextField>(name).controller!.text, 'Front');
        await tester.tap(apply.hitTestable());
        await until(
          () => openReady() && apply.evaluate().isEmpty,
          'real no-op completed',
        );
        expect(_raw(f.db), before);
        expect(f.history(), history);
        await tester.tap(open.hitTestable());
        await until(
          () => name.hitTestable().evaluate().length == 1,
          'held actual edit dialog',
        );
        await tester.enterText(name, 'Question');
        await until(applyReady, 'held exact confirmation');
        await tester.runAsync(() async {
          // Attach the genuine storage operation immediately, but do not
          // block the widget zone while the actual owner queue is held.
          blocker =
              Future<void>.sync(() async {
                await f.storage.runUndoableCollectionOperation(
                  label: 'actual fixture read-only held transaction',
                  captureSqlChanges: false,
                  advanceCounterOnCommitOnly: true,
                  apply: () async {
                    entered.complete();
                    await release.future;
                  },
                );
              }).then<void>(
                (_) {
                  blockerDone = true;
                },
                onError: (Object error, StackTrace stack) {
                  blockerError = error;
                  blockerStack = stack;
                  blockerDone = true;
                },
              );
        });
        await until(
          () => entered.isCompleted || blockerDone,
          'actual held SQLite transaction',
        );
        if (blockerError != null) {
          Error.throwWithStackTrace(blockerError!, blockerStack!);
        }
        expect(entered.isCompleted, isTrue);
        expect(blockerDone, isFalse);
        expect(f.db.autocommit, isFalse);
        await tester.tap(apply.hitTestable());
        await until(() {
          if (apply.evaluate().isNotEmpty || open.evaluate().length != 1) {
            return false;
          }
          final editorRoute = ModalRoute.of(tester.element(open));
          return editorRoute?.isCurrent == true &&
              (editorRoute?.secondaryAnimation == null ||
                  editorRoute!.secondaryAnimation!.status ==
                      AnimationStatus.dismissed) &&
              tester.widget<TextButton>(open).onPressed == null;
        }, 'actual confirmed dialog fully closed while storage is held');
        await tester.pump(const Duration(milliseconds: 25));
        expect(
          f.db
              .select('SELECT name FROM main.fields WHERE ntid=? AND ord=0', [
                f.target.toInt(),
              ])
              .single
              .columnAt(0),
          'Front',
        );
        unawaited(
          navigator.currentState!.push<void>(
            MaterialPageRoute(
              builder: (_) => const Scaffold(body: Text('Temporary cover')),
            ),
          ),
        );
        await until(
          () =>
              find.text('Temporary cover').hitTestable().evaluate().length == 1,
          'actual covering route',
        );
        navigator.currentState!.pop();
        await until(
          () => find.text('Temporary cover').evaluate().isEmpty,
          'actual original route returned',
        );
        release.complete();
        await until(
          () => blockerDone && openReady(),
          'old operation refused after actual route ABA',
        );
        if (blockerError != null) {
          Error.throwWithStackTrace(blockerError!, blockerStack!);
        }
        expect(f.db.autocommit, isTrue);
        expect(_raw(f.db), before);
        // The read-only fixture operation itself advances the legacy step
        // counter once. The refused rename must add no further step.
        final afterBlocker = f.history();
        expect(afterBlocker, (history.$1 + 1, history.$2, history.$3));
        await tester.tap(open.hitTestable());
        await until(
          () => name.hitTestable().evaluate().length == 1,
          'actual edit dialog',
        );
        await tester.enterText(name, 'Question');
        await until(
          () =>
              applyReady() &&
              find.text('Front → Question').evaluate().length == 1,
          'real confirmed plan',
        );
        await tester.tap(apply.hitTestable());
        await until(
          () =>
              openReady() &&
              apply.evaluate().isEmpty &&
              f.db
                      .select(
                        'SELECT name FROM main.fields WHERE ntid=? AND ord=0',
                        [f.target.toInt()],
                      )
                      .single
                      .columnAt(0) ==
                  'Question',
          'actual committed rename and fresh editor',
        );
        final after = _raw(f.db);
        _unchangedExceptRename(before, after, f.target);
        expect(f.history(), (afterBlocker.$1 + 1, afterBlocker.$2 + 1, false));
        await tester.tap(open.hitTestable());
        await until(
          () => name.hitTestable().evaluate().length == 1,
          'fresh renamed source dialog',
        );
        expect(tester.widget<TextField>(name).controller!.text, 'Question');
        await tester.tap(cancel);
        await until(
          () => openReady() && apply.evaluate().isEmpty,
          'fresh dialog cancelled',
        );
        expect(_raw(f.db), after);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: NoteEditorScreen(port: editor, noteId: f.targetNote),
          ),
        );
        final nativeMedia = find.byKey(const Key('note-editor-insert-image-0'));
        await until(
          () => nativeMedia.evaluate().length == 1,
          'real Native note media control',
        );
        expect(tester.widget<IconButton>(nativeMedia).onPressed, isNull);
        expect(f.storage.canPublishEditorMedia, isFalse);
        expect(_raw(f.db), after);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await f.storage.undoLastCollectionOperation();
          expect(_raw(f.db), before);
          await f.storage.redoLastCollectionOperation();
          expect(_raw(f.db), after);
          await f.checkMedia();
          await f.close();
        });
        expect(_cold(f.path), after);
        f.checkPhysicalMedia();
      } on Object catch (error, stack) {
        primary = (error, stack);
        rethrow;
      } finally {
        cleanupAttempted = true;
        try {
          if (!release.isCompleted) release.complete();
          final pending = blocker;
          if (pending != null) {
            await tester.runAsync(
              () => pending.timeout(const Duration(seconds: 8)),
            );
          }
          await tester.pumpWidget(const SizedBox.shrink());
          if (!f.closed) await tester.runAsync(f.close);
        } on Object catch (error, stack) {
          if (primary == null) Error.throwWithStackTrace(error, stack);
        }
      }
    },
  );
}
