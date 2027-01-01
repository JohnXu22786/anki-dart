/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/card_browser_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart' show BrowserColumnMode, ProfileId;
import 'package:anki_search_parser/anki_search_parser.dart' as parser;
import 'package:anki_search_sql/anki_search_sql.dart';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

const _tables = [
  ('notes', 'id'),
  ('cards', 'id'),
  ('revlog', 'id'),
  ('graves', 'oid,type,usn'),
  ('fields', 'ntid,ord'),
  ('templates', 'ntid,ord'),
  ('notetypes', 'id'),
  ('decks', 'id'),
  ('deck_config', 'id'),
  ('config', 'key'),
  ('tags', 'tag'),
  ('col', 'id'),
];

String _projection(Iterable<String> names) => names
    .map((name) {
      final column = '"${name.replaceAll('"', '""')}"';
      return "typeof($column)||':'||hex($column)";
    })
    .join(',');

Map<String, Object> _physical(Database db) => {
  for (final (table, order) in _tables)
    table: [
      for (final row in db.select(
        'SELECT ${_projection(db.select('PRAGMA table_info($table)').map((r) => r['name'] as String))} FROM $table ORDER BY $order',
      ))
        row.values.toList(),
    ],
};

// Typed physical comparison for the new context tests. The original exact-ID
// fixture's historical HEX projection remains untouched, but these new tests
// must not conflate distinct REAL values.
Map<String, Object> _contextPhysical(Database db) {
  final result = <String, Object>{};
  for (final (table, order) in _tables) {
    final names = db
        .select('PRAGMA table_info($table)')
        .map((row) => row['name'] as String)
        .toList();
    final columns = <String>[];
    for (final name in names) {
      final column = '"${name.replaceAll('"', '""')}"';
      columns.add('typeof($column)');
      columns.add(
        "CASE WHEN typeof($column) IN ('text','blob') "
        'THEN hex($column) ELSE $column END',
      );
    }
    final rows = <Map<String, String>>[];
    for (final row in db.select(
      'SELECT ${columns.join(',')} FROM $table ORDER BY $order',
    )) {
      final cells = <String, String>{};
      for (var i = 0; i < names.length; i++) {
        final type = row.columnAt(i * 2);
        final value = row.columnAt(i * 2 + 1);
        final encoded = switch (type) {
          'null' when value == null => '',
          'integer' when value is int || value is BigInt => value.toString(),
          'real' when value is double => base64Encode(
            (ByteData(8)..setFloat64(0, value)).buffer.asUint8List(),
          ),
          'text' || 'blob' when value is String => value,
          _ => throw StateError('Unexpected raw SQLite type $type in $table'),
        };
        cells[names[i]] = '$type:$encoded';
      }
      rows.add(cells);
    }
    result[table] = {'columns': names, 'rows': rows};
  }
  return result;
}

Map<String, Object> _contextCold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    expect(db.select('PRAGMA quick_check').single.columnAt(0), 'ok');
    return _contextPhysical(db);
  } finally {
    db.close();
  }
}

void _expectOnlyBrowserModeConfigChange(
  Map<String, Object> before,
  Map<String, Object> after,
) {
  for (final table in before.keys.where((name) => name != 'config')) {
    // The actual writeCollectionConfig implementation writes only config.
    expect(after[table], before[table], reason: table);
  }
  final oldConfig = before['config']! as Map<String, Object>;
  final newConfig = after['config']! as Map<String, Object>;
  expect(newConfig['columns'], oldConfig['columns']);
  final keyHex = utf8
      .encode('browserTableShowNotesMode')
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join()
      .toUpperCase();
  bool modeRow(Map<String, String> row) => row['KEY'] == 'text:$keyHex';
  final prior = oldConfig['rows']! as List<Map<String, String>>;
  final current = newConfig['rows']! as List<Map<String, String>>;
  expect(
    current.where((row) => !modeRow(row)).toList(),
    prior.where((row) => !modeRow(row)).toList(),
  );
  final changed = current.singleWhere(modeRow);
  expect(changed['val'], 'blob:74727565');
  expect(changed['usn'], 'integer:-1');
  expect(changed['mtime_secs'], matches(RegExp(r'^integer:[1-9][0-9]*$')));
  final old = prior.where(modeRow).toList();
  if (old.isNotEmpty) expect(old.single['val'], isNot(changed['val']));
}

Map<String, Object> _cold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    expect(db.select('PRAGMA quick_check').single.values.single, 'ok');
    return _physical(db);
  } finally {
    db.close();
  }
}

Map<String, Object> _media(Directory directory) => {
  for (final file in directory.listSync(followLinks: false).whereType<File>())
    file.uri.pathSegments.last: (
      hash: sha256.convert(file.readAsBytesSync()).toString(),
      mtime: file.lastModifiedSync(),
    ),
};

String _cd(String value) => jsonEncode({'cd': value});

final _data = [
  _cd('{"key":""}'),
  _cd('{"other":1}'),
  _cd('{"key":null}'),
  _cd('{"key":true}'),
  _cd('{"key":9007199254740993}'),
  _cd('{"key":{"z":1}}'),
  jsonEncode([null, null, null, null, null, null, '{"key":[1]}']),
  _cd('{"Key":1}'),
  _cd('{"key":'),
  '{"cd":${jsonEncode('{"key":1}')}, "cd":${jsonEncode('{"key":2}')}}',
  '{"cd":1}',
  '{}',
  _cd(r'{"k\u0065y":1,"quoted key":null,"a\"b":true}'),
  '{bad json',
];

final class _Fixture {
  _Fixture(this.native, this.root);
  final bool native;
  final Directory root;
  final a = ProfileId('exact-a');
  final b = ProfileId('exact-b');
  late final preferences = SharedPreferencesAsync();
  Database? database;
  late final runtime = native
      ? CollectionRuntime(
          locationForProfile: (id) async => path(id),
          coreOwnsCollection: true,
          createCoreBackend: (_) => NativeCoreBackendTransport.open(
            initRequest: BackendInit().writeToBuffer(),
          ),
          openCoreCollectionForProfile: (id, backend, location) =>
              backend.openCollection(
                collectionPath: location,
                mediaFolderPath: media(id).path,
                mediaDbPath: '${directory(id).path}/media.db',
              ),
        )
      : CollectionRuntime(
          locationForProfile: (id) async => path(id),
          createDriverForProfile: (id) async => CollectionSqliteDriver(
            openDatabase: (location) => database = sqlite3.open(location),
            mediaStorage: DirectoryCollectionMediaStorage(media(id)),
          ),
        );
  Directory directory(ProfileId id) => Directory('${root.path}/${id.value}');
  Directory media(ProfileId id) => Directory('${directory(id).path}/media');
  String path(ProfileId id) => '${directory(id).path}/collection.anki2';
  CoreCollectionServices get services =>
      CoreCollectionServices(runtime.runCoreServiceMethod);

  Future<void> open(ProfileId id) async {
    await runtime.switchProfile(id, () async {});
    if (native) {
      await runtime.openCore(id);
    } else {
      await runtime.openOrCreate(
        id,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
    }
    expectSync(runtime.openProfileId, id);
  }

  Future<Map<String, Object>> contextLive() async {
    if (native) throw StateError('This fixture is SQLite only');
    return _contextPhysical(database!);
  }

  Future<Map<String, Object>> live() async {
    if (!native) return _physical(database!);
    return runtime.withCoreCollection((backend, _) async {
      Future<List<Object?>> query(String sql) async {
        final result = await backend.runDbCommand(
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                'kind': 'query',
                'sql': sql,
                'args': <Object>[],
                'first_row_only': false,
              }),
            ),
          ),
        );
        return (jsonDecode(utf8.decode(result)) as List).cast<Object?>();
      }

      return {
        for (final (table, order) in _tables)
          table: await query(
            'SELECT ${_projection((await query('PRAGMA table_info($table)')).map((row) => (row! as List)[1] as String))} FROM $table ORDER BY $order',
          ),
      };
    }, exclusive: true);
  }

  Future<({List<String> noteIds, List<String> cardIds, String basicType})> seed(
    ProfileId id,
  ) async {
    media(id).createSync(recursive: true);
    await open(id);
    final count = id == a ? _data.length - 1 : 1;
    final oldNotes = <Int64>[];
    final oldCards = <Int64>[];
    late final Int64 basicType;
    late final Int64 reversedType;
    late final Int64 outside;
    models.Notetype? basic;
    models.Notetype? reversed;
    if (native) {
      basicType = (await services.getNotetypeIdByName('Basic')).ntid;
      reversedType = (await services.getNotetypeIdByName(
        'Basic (and reversed card)',
      )).ntid;
      final deck = await services.newDeck()
        ..name = 'Exact outside';
      outside = (await services.addDeck(deck)).id;
    } else {
      final storage = runtime.storage!;
      final types = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      basic = types.firstWhere(
        (t) =>
            !t.isCloze &&
            !t.isImageOcclusion &&
            t.templates.length == 1 &&
            t.fields.length == 2,
      );
      reversed = types.firstWhere(
        (t) =>
            !t.isCloze &&
            !t.isImageOcclusion &&
            t.templates.length == 2 &&
            t.fields.length == 2,
      );
      basicType = basic.id.value;
      reversedType = reversed.id.value;
      outside = (await storage.getOrCreateNormalDeck('Exact outside')).id;
    }
    for (var i = 0; i < count; i++) {
      final sibling = id == a && i == 0;
      final front = switch (i) {
        0 => '<b>café</b>',
        1 => 'café',
        2 => 'cafe\u0301',
        3 => '<img src="exact.png">',
        _ => '${id.value} note $i',
      };
      final deck = i == 2 ? outside : Int64.ONE;
      if (native) {
        final note = await services.newNote(sibling ? reversedType : basicType);
        note.fields[0] = front;
        note.fields[1] = 'answer $i';
        final nid = (await services.addNote(
          notes.AddNoteRequest(note: note, deckId: deck),
        )).noteId;
        oldNotes.add(nid);
        final cardIds = (await services.cardsOfNote(nid)).cids;
        expect(cardIds.length, sibling ? 2 : 1);
        oldCards.addAll(cardIds);
      } else {
        final type = sibling ? reversed! : basic!;
        final note =
            models.Note.newNote(type, randomU64: () => BigInt.from(100 + i))
              ..setField(0, front)
              ..setField(1, 'answer $i')
              ..prepareForUpdate(type, normalizeText: true);
        await runtime.storage!.addNote(note);
        oldNotes.add(note.id);
        for (var ordinal = 0; ordinal < (sibling ? 2 : 1); ordinal++) {
          oldCards.add(
            await runtime.storage!.addCard(
              models.Card.newCard(
                noteId: note.id,
                templateIdx: ordinal,
                deckId: deck,
                due: i * 2 + ordinal + 1,
              ),
            ),
          );
        }
      }
    }
    await runtime.flushPendingWrites();
    await runtime.close();
    File('${media(id).path}/exact.png')
        .writeAsBytesSync([0, 1, id == a ? 2 : 3, 255]);
    // All genuine notes/cards have already been created. Only the closed,
    // disposable file is remapped; no ID generator is run after this point.
    final noteIds = [
      for (var i = 0; i < oldNotes.length; i++)
        (id == a && i == oldNotes.length - 1
                ? BigInt.parse('9223372036854775806')
                : BigInt.parse(
                        id == a ? '9007199254740992' : '9007199254742000',
                      ) +
                      BigInt.from(i))
            .toString(),
    ];
    final cardIds = [
      for (var i = 0; i < oldCards.length; i++)
        (id == a && i == oldCards.length - 1
                ? BigInt.parse('9223372036854775807')
                : BigInt.parse(
                        id == a ? '9007199254741092' : '9007199254742092',
                      ) +
                      BigInt.from(i))
            .toString(),
    ];
    final db = sqlite3.open(path(id));
    try {
      registerUnicaseCollation(db);
      expect(db.select('SELECT count(*) FROM revlog').single.values.single, 0);
      expect(db.select('SELECT count(*) FROM graves').single.values.single, 0);
      expect(
        db.select('SELECT count(*) FROM cards').single.values.single,
        oldCards.length,
      );
      db.execute('BEGIN');
      for (var i = 0; i < oldNotes.length; i++) {
        final old = int.parse(oldNotes[i].toString());
        final next = int.parse(noteIds[i]);
        db.execute('UPDATE notes SET id=? WHERE id=?', [next, old]);
        db.execute('UPDATE cards SET nid=? WHERE nid=?', [next, old]);
      }
      for (var i = 0; i < oldCards.length; i++) {
        db.execute('UPDATE cards SET id=?, data=? WHERE id=?', [
          int.parse(cardIds[i]),
          id == a ? _data[i] : _cd('{"key":"B"}'),
          int.parse(oldCards[i].toString()),
        ]);
      }
      db.execute('COMMIT');
      expect(db.select('PRAGMA quick_check').single.values.single, 'ok');
      expect(
        db
            .select(
              "SELECT CAST(id AS TEXT) AS id FROM notes WHERE typeof(id)='integer' ORDER BY notes.id",
            )
            .map((r) => r['id']),
        noteIds,
      );
      expect(
        db
            .select(
              "SELECT CAST(id AS TEXT) AS id FROM cards WHERE typeof(id)='integer' ORDER BY cards.id",
            )
            .map((r) => r['id']),
        cardIds,
      );
      expect(
        db
            .select('SELECT count(*) FROM cards c JOIN notes n ON n.id=c.nid')
            .single
            .values
            .single,
        oldCards.length,
      );
      expect(
        db
            .select('SELECT count(*) FROM cards WHERE nid=?', [
              int.parse(noteIds.first),
            ])
            .single
            .values
            .single,
        id == a ? 2 : 1,
      );
    } finally {
      db.close();
    }
    _cold(path(id));
    return (
      noteIds: noteIds,
      cardIds: cardIds,
      basicType: basicType.toString(),
    );
  }

  Future<List<String>> typed(String text, bool noteMode) async {
    if (native) {
      final result = noteMode
          ? await services.searchNotes(text)
          : await services.searchCards(text);
      return result.ids.map((id) => id.toString()).toList();
    }
    final plan = compileSearchSqlWithSort(
      parser.GroupNode(parser.parse(text)),
      resultType: noteMode ? SearchResultType.notes : SearchResultType.cards,
    );
    return (await runtime.storage!.executeSearchPlan(plan))
        .map((id) => id.toString())
        .toList();
  }
}

void _ids(Iterable<String> actual, Iterable<String> expected, String stage) {
  expect(actual, unorderedEquals(expected), reason: stage);
  expect(actual.toSet().length, actual.length, reason: '$stage duplicate IDs');
}

List<String> _rows(CardBrowserSnapshot snapshot) {
  expect(snapshot.rows.every((row) => row.error == null), isTrue);
  return snapshot.rows.map((row) => row.id.bigValue.toString()).toList();
}

Future<void> _until(
  WidgetTester tester,
  String stage,
  bool Function() ready, {
  String Function()? diagnostics,
}) async {
  for (var frame = 0; frame < 480 && !ready(); frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 25));
    final error = tester.takeException();
    if (error != null) throw error;
  }
  final settled = ready();
  expect(
    settled,
    isTrue,
    reason: settled ? stage : '$stage: ${diagnostics?.call() ?? ""}',
  );
}

Future<T> _real<T>(
  WidgetTester tester,
  String stage,
  Future<T> Function() work,
) async {
  T? value;
  (Object, StackTrace)? failure;
  var done = false;
  final receipt = Future<T>.sync(work).then<void>(
    (result) {
      value = result;
      done = true;
    },
    onError: (Object error, StackTrace stack) {
      failure = (error, stack);
      done = true;
    },
  );
  await _until(tester, stage, () => done);
  await receipt;
  if (failure case final error?) Error.throwWithStackTrace(error.$1, error.$2);
  return value as T;
}

// Uses the existing actual native SQLite fixture, but creates identical
// physical row IDs in two independent profiles with different contents.
Future<void> _seedSameIdContextOwner(
  _Fixture f,
  ProfileId id,
  String marker,
) async {
  f.media(id).createSync(recursive: true);
  await f.open(id);
  final storage = f.runtime.storage!;
  final basic = (await storage.getNotetypesByIds(
    await storage.getAllNotetypeIds(),
  )).singleWhere((type) => type.name == 'Basic');
  final note = models.Note(
    notetypeId: basic.id.value,
    guid: marker,
    fields: [marker, 'owner answer'],
    tags: const [],
  );
  expect((await storage.addNoteToDeck(note, Int64.ONE)).generatedCardCount, 1);
  final card = (await storage.cardsOfNotes([note.id]))[note.id]!.single;
  await f.runtime.flushPendingWrites();
  await f.runtime.close();
  final db = sqlite3.open(f.path(id));
  try {
    registerUnicaseCollation(db);
    expect(db.select('SELECT count(*) FROM notes').single.columnAt(0), 1);
    expect(db.select('SELECT count(*) FROM cards').single.columnAt(0), 1);
    expect(db.select('SELECT count(*) FROM revlog').single.columnAt(0), 0);
    expect(db.select('SELECT count(*) FROM graves').single.columnAt(0), 0);
    // This is a fixture-only remap after the genuine owner closes. No
    // external writer or ID-generator claim is made by the test.
    db.execute('BEGIN');
    db.execute('UPDATE notes SET id=? WHERE id=?', [
      9007199254740992,
      int.parse(note.id.toString()),
    ]);
    expect(db.updatedRows, 1);
    db.execute('UPDATE cards SET nid=?,id=? WHERE id=? AND nid=?', [
      9007199254740992,
      9007199254741092,
      int.parse(card.id.toString()),
      int.parse(note.id.toString()),
    ]);
    expect(db.updatedRows, 1);
    db.execute('COMMIT');
    expect(db.select('PRAGMA quick_check').single.columnAt(0), 'ok');
    expect(
      db
          .select('SELECT n.id,c.id FROM notes n JOIN cards c ON c.nid=n.id')
          .single
          .values,
      [9007199254740992, 9007199254741092],
    );
  } finally {
    db.close();
  }
  File('${f.media(id).path}/owner.bin')
      .writeAsBytesSync([0, 255, id == f.a ? 1 : 2]);
}

final class _OwnerHistoryObservation {
  bool armed = false;
  int reads = 0;
  int writes = 0;
}

final class _OwnerHistoryGate extends SharedPreferencesAsync {
  final entered = Completer<void>();
  final release = Completer<void>();
  final _observation = _OwnerHistoryObservation();
  bool get armed => _observation.armed;
  set armed(bool value) => _observation.armed = value;
  int get reads => _observation.reads;
  int get writes => _observation.writes;

  @override
  Future<String?> getString(String key) async {
    final value = await super.getString(key);
    if (armed && key == 'anki.browser.searchHistory') {
      _observation.reads++;
      if (!entered.isCompleted) {
        entered.complete();
        await release.future;
      }
    }
    return value;
  }

  @override
  Future<void> setString(String key, String value) async {
    if (armed && key == 'anki.browser.searchHistory') _observation.writes++;
    await super.setString(key, value);
  }
}

void main() {
  test('A10-09 queued history owner ABA before/after actual read never reaches new owner', () async {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final root = await Directory.systemTemp.createTemp('anki-context-owner-');
    final f = _Fixture(false, root);
    final gated = _OwnerHistoryGate();
    Object? primaryFailure;
    try {
      await _seedSameIdContextOwner(f, f.a, 'alphaneedle');
      await _seedSameIdContextOwner(f, f.b, 'betaneedle');
      final bBefore = _contextCold(f.path(f.b));
      final aMedia = _media(f.media(f.a));
      final bMedia = _media(f.media(f.b));
      await f.open(f.a);
      final controller = CollectionCardBrowserController(
        f.runtime,
        preferences: gated,
      );
      await controller.load();
      await controller.selectBrowserDeck(null);
      final aBefore = await f.contextLive();
      final beforeHistory = await f.preferences.getString(
        'anki.browser.searchHistory',
      );
      gated.armed = true;
      final first = controller
          .search('re:alphaneedle')
          .then<Object>(
            (snapshot) => snapshot,
            onError: (Object e, StackTrace s) => e,
          );
      try {
        await gated.entered.future.timeout(const Duration(seconds: 5));
        final second = controller
            .search('re:oldqueued')
            .then<Object>(
              (snapshot) => snapshot,
              onError: (Object e, StackTrace s) => e,
            );
        await f.open(f.b);
        expect(_contextCold(f.path(f.a)), aBefore);
        await f.open(f.a);
        expect(_contextCold(f.path(f.b)), bBefore);
        gated.release.complete();
        for (final receipt in [first, second]) {
          expect(
            await receipt.timeout(const Duration(seconds: 5)),
            isA<StateError>().having(
              (e) => e.message,
              'message',
              'Browser search was superseded',
            ),
          );
        }
        // First actual read was held; second old queue turn must stop before
        // reading. Neither history write was admitted on the replacement ABA.
        expect(gated.reads, 1);
        expect(gated.writes, 0);
        expect(
          await f.preferences.getString('anki.browser.searchHistory'),
          beforeHistory,
        );
      } finally {
        if (!gated.release.isCompleted) gated.release.complete();
        await first.timeout(const Duration(seconds: 5));
      }
      final freshA = await controller.search('re:alphaneedle');
      _ids(_rows(freshA), ['9007199254741092'], 'fresh exact A ID after ABA');
      expect(_rows(await controller.search('re:betaneedle')), isEmpty);
      expect(await f.contextLive(), aBefore);
      await f.open(f.b);
      expect(_contextCold(f.path(f.a)), aBefore);
      final freshB = CollectionCardBrowserController(
        f.runtime,
        preferences: gated,
      );
      await freshB.load();
      await freshB.selectBrowserDeck(null);
      _ids(_rows(await freshB.search('re:betaneedle')), [
        '9007199254741092',
      ], 'fresh exact B ID');
      expect(_rows(await freshB.search('re:alphaneedle')), isEmpty);
      expect(await f.contextLive(), bBefore);
      expect(_media(f.media(f.a)), aMedia);
      expect(_media(f.media(f.b)), bMedia);
    } catch (error) {
      primaryFailure = error;
      rethrow;
    } finally {
      if (!gated.release.isCompleted) gated.release.complete();
      try {
        await f.runtime.close().timeout(const Duration(seconds: 5));
        if (primaryFailure == null) {
          await root.delete(recursive: true);
        } else {
          debugPrint('Context owner failure fixture retained: ${root.path}');
        }
      } catch (cleanupError) {
        debugPrint(
          'Context owner fixture retained: ${root.path}: $cleanupError',
        );
        if (primaryFailure == null) rethrow;
      } finally {
        SharedPreferencesAsyncPlatform.instance = previous;
      }
    }
  });

  // The same genuine mounted CardBrowserScreen as the prior exact-ID
  // fixture. The direct controller/owner regressions above remain separate.
  for (final normalize in [false, true]) {
    testWidgets('A10-09 actual mounted SQLite context modes NFC=$normalize', (
      tester,
    ) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final root = Directory.systemTemp.createTempSync('anki-context-widget-');
      final f = _Fixture(false, root);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1100, 850);
      Object? primaryFailure;
      try {
        final seed = await tester.runAsync(() async {
          f.media(f.a).createSync(recursive: true);
          await f.open(f.a);
          final storage = f.runtime.storage!;
          await storage.writeCollectionConfig('normalize_note_text', normalize);
          await storage.writeCollectionConfig(
            'ignoreAccentsInSearch',
            !normalize,
          );
          final types = await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          );
          final basic = types.singleWhere((type) => type.name == 'Basic');
          final cloze = types.singleWhere((type) => type.name == 'Cloze');
          final ids = <String, String>{};
          final nids = <String, String>{};
          final cardCounts = <String, int>{};
          for (final (key, type, front, back) in [
            ('A', basic, 'Cafe\u0301', 'shadowonly'),
            ('B', basic, 'Café', 'other'),
            ('C', cloze, '{{c1::moon::secretHint}}', 'extra'),
            ('D', basic, '{{c1::moon::secretHint}}', 'other'),
          ]) {
            final note = models.Note(
              notetypeId: type.id.value,
              guid: 'context-$key',
              fields: [front, back],
              tags: const [],
            );
            final added = await storage.addNoteToDeck(note, Int64.ONE);
            cardCounts[key] = added.generatedCardCount;
            final card = (await storage.cardsOfNotes([
              note.id,
            ]))[note.id]!.single;
            ids[key] = card.id.toString();
            nids[key] = note.id.toString();
          }
          final hidden = basic.fields[1];
          final hiddenName = hidden.name;
          final initiallyHidden = hidden.config.excludeFromSearch;
          if (hiddenName != 'Back' || initiallyHidden) {
            throw StateError('Unexpected closed field fixture preimage');
          }
          await f.runtime.flushPendingWrites();
          await f.runtime.close();
          // This is a fixture-only change to the closed, disposable database.
          final db = sqlite3.open(f.path(f.a));
          late final List<int> actualPreimage;
          final expectedPreimage = hidden.config.writeToBuffer();
          late final int updatedRows;
          late final Object? quickCheck;
          try {
            registerUnicaseCollation(db);
            final config = hidden.config.deepCopy()..excludeFromSearch = true;
            final old = db
                .select('SELECT config FROM fields WHERE ntid=? AND ord=?', [
                  basic.id.value.toInt(),
                  1,
                ])
                .single
                .columnAt(0);
            actualPreimage = List<int>.of(old as List<int>);
            if (actualPreimage.length != expectedPreimage.length ||
                actualPreimage.indexed.any(
                  (entry) => entry.$2 != expectedPreimage[entry.$1],
                )) {
              throw StateError('Unexpected physical field config');
            }
            db.execute(
              'UPDATE fields SET config=? WHERE ntid=? AND ord=? AND config=?',
              [
                config.writeToBuffer(),
                basic.id.value.toInt(),
                1,
                hidden.config.writeToBuffer(),
              ],
            );
            updatedRows = db.updatedRows;
            quickCheck = db.select('PRAGMA quick_check').single.columnAt(0);
            if (updatedRows != 1 || quickCheck != 'ok') {
              throw StateError('Closed field fixture update not confirmed');
            }
          } finally {
            db.close();
          }
          File('${f.media(f.a).path}/control.bin')
              .writeAsBytesSync([0, 255, 7]);
          await f.open(f.a);
          final actual = (await f.runtime.storage!.getNotetypesByIds([
            basic.id,
          ])).single;
          return (
            ids: ids,
            nids: nids,
            cardCounts: cardCounts,
            hiddenName: hiddenName,
            initiallyHidden: initiallyHidden,
            actualPreimage: actualPreimage,
            expectedPreimage: expectedPreimage,
            updatedRows: updatedRows,
            quickCheck: quickCheck,
            nowHidden: actual.fields[1].config.excludeFromSearch,
          );
        });
        if (seed == null) {
          throw tester.takeException() ?? StateError('seed did not finish');
        }
        expect(seed.cardCounts, {'A': 1, 'B': 1, 'C': 1, 'D': 1});
        expect(seed.hiddenName, 'Back');
        expect(seed.initiallyHidden, isFalse);
        expect(seed.actualPreimage, seed.expectedPreimage);
        expect(seed.updatedRows, 1);
        expect(seed.quickCheck, 'ok');
        expect(seed.nowHidden, isTrue);
        final controller = CollectionCardBrowserController(
          f.runtime,
          preferences: f.preferences,
        );
        await _real(tester, 'initial Browser context load', () async {
          await controller.load();
          await controller.selectBrowserDeck(null);
          return true;
        });
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CardBrowserScreen(controller: controller),
          ),
        );
        final strings = AppLocalizationsEn();
        final field = find.byKey(const ValueKey('browser-search'));
        final progress = find.byKey(const ValueKey('browser-search-progress'));
        final retry = find.byKey(const ValueKey('browser-search-retry'));
        final arrow = find.descendant(
          of: field,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is IconButton &&
                widget.tooltip == strings.search &&
                widget.onPressed != null,
          ),
        );
        final rendered = find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('browser-row-'),
        );
        List<String> actualRows() => rendered
            .evaluate()
            .map(
              (e) => (e.widget.key! as ValueKey<String>).value.substring(
                'browser-row-'.length,
              ),
            )
            .toList();
        bool idle() => progress.evaluate().isEmpty;
        await _until(
          tester,
          'initial actual four cards',
          () =>
              idle() &&
              retry.evaluate().isEmpty &&
              rendered.evaluate().length == 4,
        );
        var before = await _real(
          tester,
          'physical raw12 before queries',
          f.contextLive,
        );
        final media = _media(f.media(f.a));
        Future<void> submit(String query) async {
          await _until(
            tester,
            'current idle search field',
            () => idle() && field.hitTestable().evaluate().length == 1,
          );
          await tester.tap(field.hitTestable());
          await _until(
            tester,
            'current text focus',
            () => tester.widget<TextField>(field).focusNode!.hasFocus,
          );
          await tester.enterText(field, query);
          expect(tester.widget<TextField>(field).controller!.text, query);
          await _until(
            tester,
            'actual enabled search arrow',
            () => arrow.hitTestable().evaluate().length == 1,
          );
          await tester.tap(arrow.hitTestable());
          await tester.pump();
        }

        for (final noteMode in [false, true]) {
          if (noteMode) {
            final mode = find.byTooltip(strings.browserMode);
            await _until(
              tester,
              'actual mode control',
              () => mode.hitTestable().evaluate().length == 1,
            );
            await tester.tap(mode.hitTestable());
            await tester.pump();
            final notesMode = find.text(strings.browserModeNotes).hitTestable();
            await _until(
              tester,
              'actual notes mode menu item',
              () => notesMode.evaluate().length == 1,
            );
            expect(notesMode, findsOneWidget);
            await tester.tap(notesMode);
            await tester.pump();
            await _until(
              tester,
              'notes mode settled',
              () => idle() && retry.evaluate().isEmpty,
            );
            final afterMode = await _real(
              tester,
              'exact mode config receipt',
              f.contextLive,
            );
            _expectOnlyBrowserModeConfigChange(before, afterMode);
            before = afterMode;
          }
          final byKey = noteMode ? seed.nids : seed.ids;
          for (final (query, keys) in <(String, List<String>)>[
            ('re:Cafe\u0301', normalize ? ['A', 'B'] : ['A']),
            ('re:shadowonly', []),
            ('Back:re:shadowonly', ['A']),
            ('sc:moon', ['C']),
            ('nc:cafe', ['A', 'B']),
            ('re:secretHint', ['C', 'D']),
            ('w:cafe', normalize ? [] : ['A', 'B']),
            ('sc:secretHint', []),
          ]) {
            await submit(query);
            final expected = keys.map((key) => byKey[key]!).toList();
            await _until(
              tester,
              'actual $noteMode $query result',
              () =>
                  idle() &&
                  retry.evaluate().isEmpty &&
                  actualRows().length == expected.length &&
                  actualRows().toSet().containsAll(expected),
            );
            _ids(actualRows(), expected, query);
          }
          await submit('re:[');
          await _until(
            tester,
            'actual invalid regex visible Retry',
            () => idle() && retry.hitTestable().evaluate().length == 1,
          );
          await submit('*:re:shadowonly');
          await _until(
            tester,
            'actual current legal query after invalid',
            () =>
                idle() &&
                retry.evaluate().isEmpty &&
                actualRows().length == 1 &&
                actualRows().single == byKey['A'],
          );
          _ids(actualRows(), [byKey['A']!], 'current legal query');
          final afterQueries = await _real(
            tester,
            'exact raw12 after search mode',
            f.contextLive,
          );
          expect(afterQueries, before);
          expect(_media(f.media(f.a)), media);
        }
        final after = await _real(
          tester,
          'physical raw12 after queries',
          f.contextLive,
        );
        expect(after, before);
        expect(_media(f.media(f.a)), media);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await _real(tester, 'actual close', f.runtime.close);
        expect(_contextCold(f.path(f.a)), after);
        expect(_media(f.media(f.a)), media);
      } catch (error) {
        primaryFailure = error;
        rethrow;
      } finally {
        try {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          await _real(tester, 'context fixture close', f.runtime.close);
          if (primaryFailure == null) {
            root.deleteSync(recursive: true);
          } else {
            debugPrint('Context failure fixture retained: ${root.path}');
          }
        } catch (cleanupError) {
          debugPrint('Context fixture retained: ${root.path}: $cleanupError');
          if (primaryFailure == null) {
            primaryFailure = cleanupError;
            rethrow;
          }
        } finally {
          Object? resetFailure;
          StackTrace? resetStack;
          void reset(void Function() action) {
            try {
              action();
            } catch (error, stack) {
              debugPrint('Context fixture secondary reset: $error');
              if (primaryFailure == null && resetFailure == null) {
                resetFailure = error;
                resetStack = stack;
              }
            }
          }

          reset(() => SharedPreferencesAsyncPlatform.instance = previous);
          reset(tester.view.resetPhysicalSize);
          reset(tester.view.resetDevicePixelRatio);
          if (resetFailure != null) {
            Error.throwWithStackTrace(resetFailure!, resetStack!);
          }
        }
      }
    });
  }

  for (final native in [false, true]) {
    testWidgets(
      'A10-15 actual ${native ? 'Native Core' : 'SQLite'} exact ID/custom-data and duplicate Browser selection',
      (tester) async {
        final previous = SharedPreferencesAsyncPlatform.instance;
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final root = Directory.systemTemp.createTempSync('anki-exact-search-');
        final f = _Fixture(native, root);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1100, 850);
        Object? primaryFailure;
        try {
          final a = await tester.runAsync(() => f.seed(f.a));
          if (a == null) {
            throw tester.takeException() ?? StateError('A seed did not finish');
          }
          final b = await tester.runAsync(() => f.seed(f.b));
          if (b == null) {
            throw tester.takeException() ?? StateError('B seed did not finish');
          }
          final source = a;
          final other = b;
          final cards = source.cardIds;
          final nids = source.noteIds;
          final bCold = _cold(f.path(f.b));
          final aMedia = _media(f.media(f.a));
          final bMedia = _media(f.media(f.b));
          final owner = await tester.runAsync(() async {
            await f.open(f.a);
            return true;
          });
          expect(owner, isTrue);
          await f.preferences.setBool('anki.browser.noSorting', true);
          final controller = CollectionCardBrowserController(
            f.runtime,
            preferences: f.preferences,
          );
          await _real(tester, 'warm Browser', () async {
            await controller.load();
            await controller.selectBrowserDeck(null);
            return true;
          });
          final dataMatches = [0, 2, 3, 4, 5, 6, 12];
          List<String> projection(List<int> cardIndexes, bool notes) => notes
              ? cardIndexes
                    .map((i) => nids[i == 0 ? 0 : i - 1])
                    .toSet()
                    .toList()
              : cardIndexes.map((i) => cards[i]).toList();
          for (final noteMode in [false, true]) {
            await _real(
              tester,
              'warm mode $noteMode',
              () => controller.updateMode(
                noteMode ? BrowserColumnMode.notes : BrowserColumnMode.cards,
              ),
            );
            final before = await _real(
              tester,
              'raw12 before $noteMode',
              f.live,
            );
            final cases = <(String, List<int>)>[
              ('cid:${cards[0]}', [0]),
              ('cid:0${cards[0]},${cards[0]},${cards[1]}', [0, 1]),
              ('cid:${cards.last}', [cards.length - 1]),
              ('cid:9223372036854775808', []),
              ('cid:99999999999999999999999999999999999999', []),
              ('cid:${cards[0]},9223372036854775808', [0]),
              ('cid:${other.cardIds.single}', []),
              ('nid:${nids[0]}', [0, 1]),
              ('nid:0${nids[0]},${nids[0]},${nids[1]}', [0, 1, 2]),
              ('nid:${nids.last}', [cards.length - 1]),
              ('nid:9223372036854775807', []),
              ('nid:9223372036854775808', []),
              ('nid:${other.noteIds.single}', []),
              (
                '(cid:${cards[0]},${cards[2]} OR cid:${cards[3]}) -cid:${cards[2]}',
                [0, 3],
              ),
              ('has-cd:key', dataMatches),
              (
                '-has-cd:key',
                [
                  for (var i = 0; i < cards.length; i++)
                    if (!dataMatches.contains(i)) i,
                ],
              ),
              ('has-cd:Key', [7]),
              ('has-cd:missing', []),
              ('has-cd:other', [1]),
              ('"has-cd:quoted key"', [12]),
              (r'"has-cd:a\"b"', [12]),
              ('(has-cd:key OR cid:${cards[1]}) -cid:${cards[1]}', dataMatches),
              ('has-cd:key deck:"Exact outside"', [3]),
            ];
            for (final (query, indexes) in cases) {
              final expected = projection(indexes, noteMode);
              _ids(
                await _real(
                  tester,
                  'typed $query',
                  () => f.typed(query, noteMode),
                ),
                expected,
                query,
              );
              _ids(
                _rows(
                  await _real(
                    tester,
                    'controller $query',
                    () => controller.search(query),
                  ),
                ),
                expected,
                query,
              );
            }
            // Unicode Decimal_Number passes the pinned parser, but SQLite does
            // not interpret it as a decimal SQL literal. Invalid syntax fails,
            // never returns a broad or cached set.
            for (final invalid in [
              'cid:',
              'nid:',
              'cid:1,',
              'nid:1,,2',
              'cid:-1',
              'nid:+1',
              'cid:١',
              'nid:１２',
            ]) {
              final unicode = invalid == 'cid:١' || invalid == 'nid:１２';
              if (unicode) {
                // The shared parser and compiler preserve the raw Unicode
                // token. It must fail at SQLite execution, not become an ID.
                final plan = compileSearchSqlWithSort(
                  parser.GroupNode(parser.parse(invalid)),
                );
                expect(plan.search.sql, contains(invalid.split(':').last));
              } else {
                expect(
                  () => parser.parse(invalid),
                  throwsA(isA<parser.SearchParseException>()),
                );
              }
              final error = native
                  ? isA<CoreBackendException>().having(
                      (e) => BackendError.fromBuffer(e.bytes).kind,
                      'actual Core error kind',
                      unicode
                          ? BackendError_Kind.DB_ERROR
                          : BackendError_Kind.SEARCH_ERROR,
                    )
                  : unicode
                  ? isA<SqliteException>()
                  : isA<parser.SearchParseException>();
              await _real(tester, 'invalid typed $invalid', () async {
                await expectLater(f.typed(invalid, noteMode), throwsA(error));
                return true;
              });
              await _real(tester, 'invalid controller $invalid', () async {
                await expectLater(controller.search(invalid), throwsA(error));
                return true;
              });
            }
            for (final (query, indexes) in <(String, List<int>)>[
              ('"dupe:${source.basicType},café"', [2, 3]),
              ('"dupe:${source.basicType},cafe\u0301"', [2, 3]),
              ('"dupe:${source.basicType},<img src=\\"exact.png\\">"', [4]),
            ]) {
              final expected = projection(indexes, noteMode);
              _ids(
                _rows(
                  await _real(
                    tester,
                    'dupe $query',
                    () => controller.search(query),
                  ),
                ),
                expected,
                query,
              );
              if (native) {
                _ids(
                  await _real(
                    tester,
                    'typed dupe $query',
                    () => f.typed(query, noteMode),
                  ),
                  expected,
                  query,
                );
              }
            }
            expect(await _real(tester, 'raw12 after mode', f.live), before);
            expect(_media(f.media(f.a)), aMedia);
            expect(_cold(f.path(f.b)), bCold);
            expect(_media(f.media(f.b)), bMedia);
          }
          await _real(
            tester,
            'restore cards mode',
            () => controller.updateMode(BrowserColumnMode.cards),
          );
          // Ordinary Core Browser mount resets the request to its empty
          // search. Warm the same real all-cards result in both backends.
          _ids(
            _rows(
              await _real(
                tester,
                'warm ordinary empty search',
                () => controller.search(''),
              ),
            ),
            cards,
            'initial all-cards exact IDs',
          );
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: CardBrowserScreen(controller: controller),
            ),
          );
          final strings = AppLocalizationsEn();
          final field = find.byKey(const ValueKey('browser-search'));
          final row = find.byKey(ValueKey('browser-row-${cards.first}'));
          final recovered = find.byKey(ValueKey('browser-row-${cards[1]}'));
          final retry = find.byKey(const ValueKey('browser-search-retry'));
          final progress = find.byKey(
            const ValueKey('browser-search-progress'),
          );
          final layout = find.byWidgetPredicate(
            (w) =>
                w.key == const ValueKey('browser-layout-wide') ||
                w.key == const ValueKey('browser-layout-narrow'),
          );
          final renderedRows = find.byWidgetPredicate(
            (w) =>
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('browser-row-'),
          );
          final searchArrow = find.descendant(
            of: field,
            matching: find.byTooltip(strings.search),
          );
          bool idle() => progress.evaluate().isEmpty;
          String diagnostics([Finder? target]) {
            final widgets = field.evaluate();
            final input = widgets.length == 1
                ? tester.widget<TextField>(field)
                : null;
            final rows = tester.allWidgets
                .where(
                  (w) =>
                      w.key is ValueKey<String> &&
                      (w.key! as ValueKey<String>).value.startsWith(
                        'browser-row-',
                      ),
                )
                .map((w) => (w.key! as ValueKey<String>).value)
                .toList();
            final rect = target != null && target.evaluate().length == 1
                ? tester.getRect(target)
                : null;
            return 'query=${input?.controller?.text} focus=${input?.focusNode?.hasFocus} '
                'selection=${input?.controller?.selection} progress=${progress.evaluate().length} '
                'retry=${retry.evaluate().length} layout=${layout.evaluate().length} '
                'emptyCards=${find.text(strings.browserNoCards).evaluate().length} '
                'emptyNotes=${find.text(strings.browserNoNotes).evaluate().length} '
                'rows=$rows targetRect=$rect targetHit=${target?.hitTestable().evaluate().length} '
                'view=${tester.view.physicalSize}/${tester.view.devicePixelRatio}';
          }

          Future<void> exactVisible(
            String stage,
            Finder target,
            Finder old,
          ) async {
            bool exact() =>
                idle() &&
                retry.evaluate().isEmpty &&
                layout.evaluate().length == 1 &&
                target.evaluate().length == 1 &&
                old.evaluate().isEmpty &&
                renderedRows.evaluate().length == 1;
            await _until(
              tester,
              stage,
              exact,
              diagnostics: () => diagnostics(target),
            );
            // Only scroll a uniquely rendered target if clipping actually
            // prevents the hit test. Do not find or manufacture missing rows.
            if (target.hitTestable().evaluate().isEmpty) {
              await tester.ensureVisible(target);
              await tester.pump();
            }
            expect(exact(), isTrue, reason: diagnostics(target));
            expect(
              target.hitTestable(),
              findsOneWidget,
              reason: diagnostics(target),
            );
          }

          Future<void> submit(String text) async {
            await _until(
              tester,
              'idle search input',
              () => idle() && field.hitTestable().evaluate().length == 1,
              diagnostics: diagnostics,
            );
            await tester.tap(field.hitTestable());
            await _until(
              tester,
              'actual search focus',
              () => tester.widget<TextField>(field).focusNode!.hasFocus,
              diagnostics: diagnostics,
            );
            await tester.enterText(field, text);
            expect(tester.widget<TextField>(field).controller!.text, text);
            await _until(
              tester,
              'visible search arrow',
              () => searchArrow.hitTestable().evaluate().length == 1,
              diagnostics: diagnostics,
            );
            await tester.tap(searchArrow.hitTestable());
            await tester.pump();
          }

          // Both the sought row and a distinct control exist in the initial
          // real all-cards view; that old broad result cannot pass the later
          // one-row predicate after submitting the exact ID.
          bool initialReady() =>
              idle() &&
              retry.evaluate().isEmpty &&
              layout.evaluate().length == 1 &&
              field.evaluate().length == 1 &&
              tester.widget<TextField>(field).controller!.text.isEmpty &&
              row.evaluate().length == 1 &&
              recovered.evaluate().length == 1;
          await _until(
            tester,
            'actual initial all-cards loaded view',
            initialReady,
            diagnostics: diagnostics,
          );
          for (final target in [row, recovered]) {
            if (target.hitTestable().evaluate().isEmpty) {
              await tester.ensureVisible(target);
              await tester.pump();
            }
            expect(
              target.hitTestable(),
              findsOneWidget,
              reason: diagnostics(target),
            );
          }
          expect(initialReady(), isTrue, reason: diagnostics());
          await submit('cid:${cards.first}');
          await exactVisible('exact first row', row, recovered);
          final uiBefore = await _real(tester, 'UI warm raw12', f.live);
          await tester.longPress(row.hitTestable());
          await tester.pump();
          expect(tester.widget<Semantics>(row).properties.selected, isTrue);
          final bulk = find.byTooltip(AppLocalizationsEn().browserBulkActions);
          final edit = find.byKey(const ValueKey('browser-edit'));
          expect(bulk.hitTestable(), findsOneWidget);
          expect(edit.hitTestable(), findsOneWidget);
          await submit('cid:1,,2');
          await _until(
            tester,
            'invalid real UI',
            () => idle() && retry.hitTestable().evaluate().length == 1,
            diagnostics: diagnostics,
          );
          expect(row, findsNothing);
          expect(
            find.byKey(const ValueKey('browser-bulk-delete')),
            findsNothing,
          );
          expect(bulk, findsNothing);
          expect(edit, findsNothing);
          await submit('cid:${cards[1]}');
          await exactVisible('valid retry real UI', recovered, row);
          expect(
            tester.widget<Semantics>(recovered).properties.selected,
            isFalse,
          );
          expect(row, findsNothing);
          expect(retry, findsNothing);
          expect(bulk, findsNothing);
          expect(edit, findsNothing);
          expect(await _real(tester, 'UI raw12', f.live), uiBefore);
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          final aBeforeClose = await _real(tester, 'final A live', f.live);
          await _real(tester, 'switch actual B', () => f.open(f.b));
          expect(_cold(f.path(f.a)), aBeforeClose);
          expect(_media(f.media(f.a)), aMedia);
          final bBrowser = CollectionCardBrowserController(
            f.runtime,
            preferences: f.preferences,
          );
          await _real(tester, 'B warm Browser', () async {
            await bBrowser.load();
            await bBrowser.selectBrowserDeck(null);
            return true;
          });
          final bBefore = await _real(tester, 'B warm raw12', f.live);
          _ids(
            _rows(
              await _real(
                tester,
                'B rejects A ID',
                () => bBrowser.search('cid:${cards.first}'),
              ),
            ),
            [],
            'B rejects A',
          );
          _ids(
            _rows(
              await _real(
                tester,
                'B exact key',
                () => bBrowser.search('has-cd:key'),
              ),
            ),
            other.cardIds,
            'B key',
          );
          expect(
            await _real(tester, 'B raw12 after searches', f.live),
            bBefore,
          );
          await _real(tester, 'B close', f.runtime.close);
          expect(_cold(f.path(f.b)), bBefore);
          expect(_media(f.media(f.b)), bMedia);
          await _real(tester, 'A actual cold reopen', () => f.open(f.a));
          _ids(
            await _real(
              tester,
              'A cold max',
              () => f.typed('cid:${cards.last}', false),
            ),
            [cards.last],
            'A cold max',
          );
          _ids(
            await _real(
              tester,
              'A cold custom',
              () => f.typed('has-cd:key', false),
            ),
            projection(dataMatches, false),
            'A cold custom',
          );
          expect(await _real(tester, 'A cold raw12', f.live), aBeforeClose);
          await _real(tester, 'A close', f.runtime.close);
          expect(_cold(f.path(f.a)), aBeforeClose);
          expect(_media(f.media(f.a)), aMedia);
        } catch (error) {
          primaryFailure = error;
          rethrow;
        } finally {
          try {
            await tester.pumpWidget(const SizedBox());
            await tester.pump();
            await _real(tester, 'fixture close', f.runtime.close);
            root.deleteSync(recursive: true);
          } catch (cleanupError) {
            // If the close receipt is uncertain, keep the disposable file;
            // a second cleanup error must not replace the first test failure.
            debugPrint(
              'Exact search fixture retained at ${root.path}: $cleanupError',
            );
            if (primaryFailure == null) rethrow;
          } finally {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            SharedPreferencesAsyncPlatform.instance = previous;
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }
}
