// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as types;
import 'package:anki_collection_schema/anki_collection_schema.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:crypto/crypto.dart';
import 'package:protobuf/protobuf.dart' show InvalidProtocolBufferException;
import 'package:sqlite3/common.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

// Actual native SQLite files, not Core RPC or Flutter tests.
const _versions = [11, 14, 15, 16, 17, 18];
const _wide = 9007199254740993;
const _noteBase = _wide + 100;
const _cardBase = _wide + 200;
const _logBase = _wide + 300;
const _graveBase = _wide + 400;
final _clock = DateTime.utc(2026, 1, 2);
final _mediaBytes = Uint8List.fromList([0, 255, 1, 128, 42, 0, 13, 10]);

void main() {
  for (final server in [false, true]) {
    for (final version in _versions) {
      test(
        'physical schema $version opens to 18 ($server server mode)',
        () async {
          await _withFixture((fixture) async {
            final original = await _seed(fixture, version, server);
            final before = await fixture.cold();
            await fixture.withStorage((storage, db) async {
              expect(_snapshot(db), before);
              _assertVersion(db, version, server, original);
              final trace = <String>[];
              _trace(db, trace);
              final result = await openOrCreateCollection(
                storage,
                _callbacks(storage),
                serverMode: server,
                checkIntegrity: true,
              );
              db.trace = null;
              expect(result.created, isFalse);
              expect(result.upgraded, version != 18);
              expect(db.autocommit, isTrue);
              _expectOpenTrace(trace, upgrade: version != 18);
              _assertVersion(db, 18, server, original);
              await fixture.expectMedia(storage);
              fixture.expectedFinal = _snapshot(db);
              if (version == 18) expect(fixture.expectedFinal, before);
            });
            final cold = await fixture.cold();
            expect(cold, fixture.expectedFinal);
            await _reopen(fixture, server, original, cold);
            if (version != 11) {
              await _withFixture((reference) async {
                final source = await _seed(reference, 11, server);
                await reference.withStorage((storage, db) async {
                  expect(
                    await openOrCreateCollection(
                      storage,
                      _callbacks(storage),
                      serverMode: server,
                      checkIntegrity: true,
                    ),
                    const CollectionOpenResult(created: false, upgraded: true),
                  );
                  _assertVersion(db, 18, server, source);
                  // Supplementary cross-version agreement, not the data oracle.
                  expect(_snapshot(db), cold);
                  await reference.expectMedia(storage);
                });
                expect(await reference.cold(), cold);
              });
            }
          });
        },
      );
    }
  }

  for (final fault in _Fault.values) {
    test(
      'physical ${fault.name} fails atomically and repaired copy opens',
      () async {
        await _withFixture((fixture) async {
          final original = await _seed(fixture, fault.version, false);
          final pristine = await fixture.cold();
          late void Function(CommonDatabase) repair;
          await fixture.withStorage((storage, db) async {
            repair = _damage(db, fault);
            expect(db.autocommit, isTrue);
            await fixture.expectMedia(storage);
          });
          final broken = await fixture.cold();
          await fixture.withStorage((storage, db) async {
            expect(_snapshot(db), broken);
            final trace = <String>[];
            final observed = _ObserveMigration(_migrations(storage), db);
            _trace(db, trace);
            Object? error;
            StackTrace? stack;
            try {
              await openOrCreateCollection(
                storage,
                _callbacks(storage, migrations: observed),
                serverMode: false,
                checkIntegrity: true,
              );
            } catch (e, s) {
              error = e;
              stack = s;
            } finally {
              db.trace = null;
            }
            printOnFailure(
              'failure=${fault.name}; error=$error\n$stack\ntrace=$trace\ncompleted=${observed.completed.keys}\noriginal=$broken',
            );
            expect(error, isNotNull);
            fault.assertError(error!);
            expect(
              trace.any((sql) => sql.startsWith('begin exclusive')),
              isTrue,
            );
            expect(trace.any((sql) => sql.startsWith('rollback')), isTrue);
            expect(trace.any((sql) => sql.startsWith('commit')), isFalse);
            expect(db.autocommit, isTrue);
            _assertFailureEvidence(fault, observed, trace);
            expect(_snapshot(db), broken);
            await fixture.expectMedia(storage);
          });
          expect(await fixture.cold(), broken);
          // Repair solely the deliberate corruption after independent cold proof.
          await fixture.withStorage((storage, db) async {
            repair(db);
            _assertVersion(db, fault.version, false, original);
          });
          expect(await fixture.cold(), pristine);
          await fixture.withStorage((storage, db) async {
            expect(
              await openOrCreateCollection(
                storage,
                _callbacks(storage),
                serverMode: false,
                checkIntegrity: true,
              ),
              const CollectionOpenResult(created: false, upgraded: true),
            );
            _assertVersion(db, 18, false, original);
            fixture.expectedFinal = _snapshot(db);
            await fixture.expectMedia(storage);
          });
          final cold = await fixture.cold();
          expect(cold, fixture.expectedFinal);
          await _reopen(fixture, false, original, cold);
        });
      },
    );
  }

  for (final bad in <Object>[10, 12, 13, 19, -1, 256, 'bad', 11.5]) {
    test(
      'physical unsupported version $bad rejects before migration',
      () async {
        await _withFixture((fixture) async {
          final original = await _seed(fixture, 11, false);
          final pristine = await fixture.cold();
          await fixture.withStorage((storage, db) async {
            db.execute('UPDATE col SET ver = ?', [bad]);
            final row = db.select('SELECT typeof(ver), ver FROM col').single;
            expect(
              [row.columnAt(0), row.columnAt(1)],
              [
                bad is int
                    ? 'integer'
                    : bad is String
                    ? 'text'
                    : 'real',
                bad,
              ],
            );
          });
          final before = await fixture.cold();
          await fixture.withStorage((storage, db) async {
            final trace = <String>[];
            _trace(db, trace);
            try {
              await expectLater(
                openOrCreateCollection(
                  storage,
                  _callbacks(storage),
                  serverMode: false,
                  checkIntegrity: true,
                ),
                throwsA(
                  bad is int
                      ? isA<CollectionSchemaVersionException>()
                            .having((e) => e.version, 'version', bad)
                            .having((e) => e.status, 'status', switch (bad) {
                              10 => CollectionSchemaVersionStatus.fileTooOld,
                              -1 || 256 =>
                                CollectionSchemaVersionStatus
                                    .sourceConversionError,
                              _ => CollectionSchemaVersionStatus.fileTooNew,
                            })
                      : isA<TypeError>(),
                ),
              );
            } finally {
              db.trace = null;
            }
            _expectOpenTrace(trace, upgrade: false);
            expect(db.autocommit, isTrue);
            expect(_snapshot(db), before);
            await fixture.expectMedia(storage);
          });
          expect(await fixture.cold(), before);
          // Restore the one intentionally altered version cell in this known
          // schema-11 fixture, never an unknown real collection.
          await fixture.withStorage((storage, db) async {
            db.execute('UPDATE col SET ver = 11');
            _assertVersion(db, 11, false, original);
          });
          expect(await fixture.cold(), pristine);
          await fixture.withStorage((storage, db) async {
            expect(
              await openOrCreateCollection(
                storage,
                _callbacks(storage),
                serverMode: false,
                checkIntegrity: true,
              ),
              const CollectionOpenResult(created: false, upgraded: true),
            );
            _assertVersion(db, 18, false, original);
            fixture.expectedFinal = _snapshot(db);
          });
          final cold = await fixture.cold();
          expect(cold, fixture.expectedFinal);
          await _reopen(fixture, false, original, cold);
        });
      },
    );
  }
}

class _Fixture {
  _Fixture(this.directory);
  final Directory directory;
  String get path => '${directory.path}/collection.anki2';
  Directory get media => Directory('${directory.path}/collection.media');
  File get image => File('${media.path}/fixture.png');
  late DateTime mediaStamp;
  late _Snapshot expectedFinal;

  Future<void> create() async {
    await media.create();
    await image.writeAsBytes(_mediaBytes, flush: true);
    await image.setLastModified(DateTime.utc(2025, 11, 20));
    mediaStamp = await image.lastModified();
  }

  Future<void> expectMedia([CollectionSqliteStorage? storage]) async {
    expect(await image.readAsBytes(), _mediaBytes);
    expect(
      sha256.convert(await image.readAsBytes()).toString(),
      sha256.convert(_mediaBytes).toString(),
    );
    expect(await image.lastModified(), mediaStamp);
    expect(await media.list(followLinks: false).map((e) => e.path).toList(), [
      image.path,
    ]);
    if (storage != null) {
      expect(await storage.listMedia(), ['fixture.png']);
      final stream = await storage.readMedia('fixture.png');
      expect(stream, isNotNull);
      expect(await stream!.expand((bytes) => bytes).toList(), _mediaBytes);
    }
  }

  Future<void> withStorage(
    Future<void> Function(CollectionSqliteStorage, CommonDatabase) action,
  ) async {
    late CommonDatabase db;
    final storage = await CollectionSqliteStorage.open(
      driver: nativeCollectionSqliteDriver(
        mediaStorage: DirectoryCollectionMediaStorage(media),
      ),
      location: path,
      options: CollectionSqliteOptions(
        configureConnection: (value) {
          db = value;
        },
      ),
    );
    try {
      expect(verifyNativeCustomStudyPhysicalFile(db, path), isTrue);
      expect(db.autocommit, isTrue);
      await action(storage, db);
    } catch (error, stack) {
      try {
        db.trace = null;
        if (!db.autocommit) await storage.rollback();
        await storage.close();
      } catch (closeError, closeStack) {
        printOnFailure('cleanup failure: $closeError\n$closeStack');
      }
      Error.throwWithStackTrace(error, stack);
    }
    await storage.close();
  }

  Future<_Snapshot> cold() async {
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      registerUnicaseCollation(db);
      db.execute('PRAGMA query_only = ON');
      expect(db.select('PRAGMA quick_check').map((row) => row.columnAt(0)), [
        'ok',
      ]);
      final result = _snapshot(db);
      await expectMedia();
      return result;
    } finally {
      db.close();
    }
  }
}

Future<void> _withFixture(Future<void> Function(_Fixture) body) async {
  final f = _Fixture(
    await Directory.systemTemp.createTemp('anki-schema-upgrade-'),
  );
  try {
    await f.create();
    await body(f);
  } catch (error, stack) {
    printOnFailure('Preserved disposable fixture: ${f.directory.path}');
    Error.throwWithStackTrace(error, stack);
  }
  await f.directory.delete(recursive: true);
}

// All migration callbacks are production callbacks; default initialization is
// forbidden for every existing fixture.
final class _ExistingOnlyText implements CollectionInitialTextProvider {
  @override
  String get defaultDeckName => throw StateError('unexpected default deck');
  @override
  StockNotetypeNames get stockNotetypeNames =>
      throw StateError('unexpected stock note types');
}

CollectionSqliteMigrationCallbacks _migrations(
  CollectionSqliteStorage storage,
) => CollectionSqliteMigrationCallbacks(
  storage: storage,
  randomU64: () => BigInt.from(123456),
  clock: () => _clock,
);

CollectionSqliteInitializationCallbacks _callbacks(
  CollectionSqliteStorage storage, {
  CollectionSchemaMigrationCallbacks? migrations,
}) => CollectionSqliteInitializationCallbacks(
  storage: storage,
  text: _ExistingOnlyText(),
  migrations: migrations ?? _migrations(storage),
  localMinutesWest: (_) => throw StateError('unexpected initial metadata'),
  randomU64: () => throw StateError('unexpected stock initialization'),
  clock: () => _clock,
);

void _trace(CommonDatabase db, List<String> statements) {
  db.trace = SqliteTraceCallback(
    (event) {
      if (event is SqliteTraceStatement) {
        final sql = event.sql;
        if (sql != null) statements.add(sql.trim().toLowerCase());
      }
      return 0;
    },
    row: false,
    profile: false,
  );
}

bool _writes(String sql) => RegExp(
  r'^(begin|commit|rollback|insert|update|delete|create|drop|alter|analyze|replace)\b',
).hasMatch(sql);

void _expectOpenTrace(List<String> trace, {required bool upgrade}) {
  expect(trace.any((sql) => sql.contains('select ver from col')), isTrue);
  if (upgrade) {
    expect(trace.where((sql) => sql.startsWith('begin exclusive')).length, 1);
    expect(trace.where((sql) => sql.startsWith('commit')).length, 1);
    expect(trace.any((sql) => sql.startsWith('rollback')), isFalse);
    expect(trace.any((sql) => sql.startsWith('update col')), isTrue);
  } else {
    expect(trace.where(_writes), isEmpty, reason: '$trace');
  }
}

typedef _Snapshot = Map<String, Object?>;

String _cell(Object? value) {
  if (value == null) return 'null';
  if (value is int) return 'integer:$value';
  if (value is double) {
    final bytes = ByteData(8)..setFloat64(0, value, Endian.big);
    return 'real:${base64.encode(bytes.buffer.asUint8List())}';
  }
  if (value is String) return 'text:${base64.encode(utf8.encode(value))}';
  if (value is Uint8List) return 'blob:${base64.encode(value)}';
  throw StateError('Unexpected SQLite value: ${value.runtimeType}');
}

String _identifier(String name) => '"${name.replaceAll('"', '""')}"';

List<List<String>> _rows(CommonDatabase db, String sql) {
  final result = db.select(sql);
  final rows = [
    for (final row in result)
      [
        for (var i = 0; i < result.columnNames.length; i++)
          _cell(row.columnAt(i)),
      ],
  ];
  rows.sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));
  return rows;
}

List<List<String>> _physicalRows(CommonDatabase db, String table) {
  final columns = _columnNames(db, table);
  final projection = columns
      .expand((column) {
        final q = _identifier(column);
        return [
          q,
          'typeof($q)',
          "CASE WHEN typeof($q) IN ('text','blob') THEN hex(CAST($q AS BLOB)) END",
        ];
      })
      .join(', ');
  final rows = [
    for (final row in db.select(
      'SELECT $projection FROM ${_identifier(table)}',
    ))
      [
        for (var i = 0; i < columns.length; i++)
          _verifiedCell(
            row.columnAt(i * 3),
            row.columnAt(i * 3 + 1),
            row.columnAt(i * 3 + 2),
          ),
      ],
  ];
  rows.sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));
  return rows;
}

String _verifiedCell(Object? value, Object? storageClass, Object? hexBytes) {
  final encoded = _cell(value);
  expect(encoded.split(':').first, storageClass);
  if (storageClass == 'text' || storageClass == 'blob') {
    final octets = base64.decode(encoded.substring(encoded.indexOf(':') + 1));
    expect(
      octets
          .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
          .join()
          .toUpperCase(),
      hexBytes,
    );
  } else {
    expect(hexBytes, isNull);
  }
  return encoded;
}

_Snapshot _snapshot(CommonDatabase db) {
  final schema = db.select(
    'SELECT type, name, tbl_name, sql FROM sqlite_schema ORDER BY type, name',
  );
  final tables = schema
      .where((r) => r['type'] == 'table')
      .map((r) => r['name'] as String);
  return {
    'schema': _rows(db, 'SELECT type, name, tbl_name, sql FROM sqlite_schema'),
    'tables': {
      for (final table in tables)
        table: {
          'columns': _rows(db, 'PRAGMA table_info(${_identifier(table)})'),
          'rows': _physicalRows(db, table),
        },
    },
  };
}

Map<String, Object?> _object(Object? value) =>
    Map<String, Object?>.from(value as Map<String, dynamic>);
Map<String, Object?> _clone(Map<String, Object?> value) =>
    _object(jsonDecode(jsonEncode(value)));
Map<String, Object?> _other(List<int> bytes) => bytes.isEmpty
    ? <String, Object?>{}
    : _object(jsonDecode(utf8.decode(bytes)));
List<int> _blob(
  CommonDatabase db,
  String sql, [
  List<Object?> args = const [],
]) => db.select(sql, args).single.columnAt(0) as List<int>;

class _Original {
  _Original(this.legacy, this.notes, this.cards, this.revlog, this.graves);
  final Map<String, Object?> legacy;
  final List<List<String>> notes;
  final List<List<String>> cards;
  final List<List<String>> revlog;
  final List<List<String>> graves;
}

Future<_Original> _seed(_Fixture fixture, int version, bool server) async {
  late _Original original;
  await fixture.withStorage((storage, db) async {
    final legacy = _object(
      jsonDecode(
        await File(
          'test/fixtures/legacy/schema11_collection_values.json',
        ).readAsString(),
      ),
    );
    final deckConf = _object(legacy['dconf']);
    // Core repairs the key/inner id discrepancy.
    deckConf['1'] = {..._object(deckConf['1']), 'id': 99};
    legacy['dconf'] = deckConf;
    final deckMap = _object(legacy['decks']);
    deckMap['2'] = {..._object(deckMap['2']), 'conf': 2};
    deckMap['3'] = {
      ..._object(deckMap['1']),
      'id': 3,
      'name': 'Filtered',
      'dyn': 1,
      'resched': true,
      'terms': [
        ['tag:alpha', 25, 0],
      ],
      'delays': [1, 10],
      'previewDelay': 10,
    };
    legacy['decks'] = deckMap;
    final modelMap = _object(legacy['models']);
    final basic = _clone(_object(modelMap['100']));
    final fields = (basic['flds'] as List<Object?>).map(_object).toList();
    fields[1].addAll({
      'description': 'Detailed back field',
      'plainText': true,
      'collapsed': true,
      'excludeFromSearch': true,
      'tag': 7,
      'preventDeletion': true,
      'otherBackField': {
        'unicode': '保留',
        'numbers': [2, 3],
      },
    });
    basic['flds'] = fields;
    final templates = (basic['tmpls'] as List<Object?>).map(_object).toList();
    templates.add({
      ...templates.first,
      'name': 'Card 2',
      'ord': 1,
      'id': 9004,
      'qfmt': '{{Back}}',
      'afmt': '{{Front}}',
      'bqfmt': 'browser {{Back}}',
      'bafmt': 'browser {{Front}}',
    });
    basic['tmpls'] = templates;
    basic['req'] = [
      [
        0,
        'any',
        [0],
      ],
      [
        1,
        'all',
        [1],
      ],
    ];
    modelMap['100'] = basic;
    final cloze = _clone(basic);
    cloze['id'] = 101;
    cloze['name'] = 'Cloze';
    cloze['type'] = 1;
    cloze['flds'] = [
      {
        ..._object((basic['flds'] as List<Object?>)[0]),
        'name': 'Text',
        'id': 9101,
      },
      {
        ..._object((basic['flds'] as List<Object?>)[1]),
        'name': 'Back Extra',
        'id': 9102,
      },
    ];
    cloze['tmpls'] = [
      {
        ...templates.first,
        'id': 9103,
        'qfmt': '{{cloze:Text}}',
        'afmt': '{{cloze:Text}}<br>{{Back Extra}}',
        'bqfmt': '{{Text}}',
        'bafmt': '{{Back Extra}}',
      },
    ];
    cloze['req'] = [];
    modelMap['101'] = cloze;
    modelMap['0'] = {..._clone(basic), 'id': 0, 'name': 'Unused zero id'};
    legacy['models'] = modelMap;
    legacy['tags'] = {
      ..._object(legacy['tags']),
      'ALPHA': 5,
      '中文::标签': 17,
      'école': 19,
    };
    await storage.beginExclusive();
    await storage.executeBatch(collectionSchema11Sql);
    db.execute(
      '''
        UPDATE col SET crt=1234, mod=2345, scm=3456, dty=1, usn=42, ls=4567,
          conf=?, dconf=?, decks=?, models=?, tags=?, ver=11
      ''',
      [
        for (final key in ['conf', 'dconf', 'decks', 'models', 'tags'])
          jsonEncode(legacy[key]),
      ],
    );
    final frontValues = [
      '文字 <img src="fixture.png">',
      '9007199254740993',
      '{{c1::1.0000000000000002::hint}}',
      '1.0000000000000004',
      'other',
      'last',
    ];
    final sortValues = <Object>[
      '文字',
      _wide,
      1.0000000000000002,
      1.0000000000000004,
      'other',
      -9223372036854775807,
    ];
    for (var i = 0; i < frontValues.length; i++) {
      db.execute('INSERT INTO notes VALUES (?,?,?,?,?,?,?,?,?,?,?)', [
        _noteBase + i,
        'guid-$i',
        i == 2 ? 101 : 100,
        4800 + i,
        7,
        ' alpha 中文::标签 ',
        '${frontValues[i]}\u001fBack $i',
        sortValues[i],
        321 + i,
        i,
        '{"opaque":"保留-$i"}',
      ]);
    }
    // id, note index, ord, current deck, original deck, factor.
    const cardSpecs = [
      [0, 0, 0, 1, 0, 1800],
      [1, 0, 1, 1, 0, 2000],
      [2, 1, 0, 3, 1, 1800],
      [3, 2, 0, 1, 0, 0],
      [4, 3, 0, 1, 0, 2001],
      [5, 4, 0, 2, 0, 1400],
      [6, 5, 0, 3, 2, 1400],
    ];
    for (final spec in cardSpecs) {
      final i = spec[0];
      db.execute(
        'INSERT INTO cards VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?)',
        [
          _cardBase + i,
          _noteBase + spec[1],
          spec[3],
          spec[2],
          5000 + i,
          8,
          spec[5] == 0 ? 0 : 2,
          spec[5] == 0 ? 0 : 2,
          90 + i,
          20 + i,
          spec[5],
          3 + i,
          1,
          0,
          spec[4] == 0 ? 0 : 88,
          spec[4],
          i,
          '{"card":"opaque-$i"}',
        ],
      );
      if (spec[5] != 0) {
        db.execute('INSERT INTO revlog VALUES (?,?,?,?,?,?,?,?,?)', [
          _logBase + i,
          _cardBase + i,
          9,
          3,
          20 + i,
          10 + i,
          spec[5],
          12000 + i,
          1,
        ]);
      }
    }
    for (final row in [
      [8, _graveBase, 0],
      [8, _graveBase, 0],
      [9, _graveBase, 1],
      [11, _graveBase + 1, 2],
    ]) {
      db.execute('INSERT INTO graves VALUES (?,?,?)', row);
    }
    final physicalSortFields = db.select(
      'SELECT id, typeof(sfld), sfld FROM notes ORDER BY id',
    );
    expect(physicalSortFields.length, sortValues.length);
    expect(
      [for (final row in physicalSortFields) row.columnAt(1)],
      ['text', 'integer', 'real', 'real', 'text', 'integer'],
    );
    for (var i = 0; i < sortValues.length; i++) {
      expect(physicalSortFields[i].columnAt(0), _noteBase + i);
      expect(_cell(physicalSortFields[i].columnAt(2)), _cell(sortValues[i]));
    }
    original = _Original(
      legacy,
      _rows(db, 'SELECT * FROM notes'),
      _rows(db, 'SELECT * FROM cards'),
      _rows(db, 'SELECT * FROM revlog'),
      _rows(db, 'SELECT usn, oid, type FROM graves'),
    );
    _assertVersion(db, 11, server, original);
    await storage.commit();
    // Real prefix, not a relabelled 18 file. Each completed step is checked
    // before continuing; the prefix is a single owned physical transaction.
    if (version != 11) {
      final migrate = _migrations(storage);
      await storage.beginExclusive();
      for (final step in collectionSchemaUpgradeSteps) {
        if (step.toVersion > version) break;
        for (final operation in step.operations) {
          switch (operation) {
            case CollectionSchemaSqlOperation(:final sql):
              await storage.executeBatch(sql);
            case CollectionSchemaCallbackOperation(
              :final name,
              :final requiresServerMode,
            ):
              await migrate.run(
                name,
                serverMode: requiresServerMode ? server : null,
              );
          }
        }
        _assertVersion(db, step.toVersion, server, original);
      }
      await storage.commit();
    }
    await fixture.expectMedia(storage);
    expect(db.autocommit, isTrue);
  });
  await fixture.cold();
  return original;
}

Future<void> _reopen(
  _Fixture fixture,
  bool server,
  _Original original,
  _Snapshot cold,
) async {
  await fixture.withStorage((storage, db) async {
    expect(_snapshot(db), cold);
    final trace = <String>[];
    _trace(db, trace);
    expect(
      await openOrCreateCollection(
        storage,
        _callbacks(storage),
        serverMode: server,
        checkIntegrity: true,
      ),
      const CollectionOpenResult(created: false, upgraded: false),
    );
    db.trace = null;
    _expectOpenTrace(trace, upgrade: false);
    _assertVersion(db, 18, server, original);
    expect(_snapshot(db), cold);
    await fixture.expectMedia(storage);
  });
  expect(await fixture.cold(), cold);
}

List<String> _columnNames(CommonDatabase db, String table) => db
    .select('PRAGMA table_info(${_identifier(table)})')
    .map((row) => row['name'] as String)
    .toList();

void _assertVersion(
  CommonDatabase db,
  int version,
  bool server,
  _Original original,
) {
  expect(db.select('SELECT ver FROM col').single.columnAt(0), version);
  final tableNames = db
      .select("SELECT name FROM sqlite_schema WHERE type='table'")
      .map((row) => row.columnAt(0))
      .toSet();
  expect(tableNames, {
    'col',
    'notes',
    'cards',
    'revlog',
    'graves',
    if (version >= 14) ...['config', 'deck_config', 'tags'],
    if (version >= 15) ...[
      'fields',
      'templates',
      'notetypes',
      'decks',
      'sqlite_stat1',
    ],
  });
  final indexes = db
      .select(
        "SELECT name FROM sqlite_schema WHERE type='index' AND sql IS NOT NULL",
      )
      .map((row) => row.columnAt(0))
      .toSet();
  expect(indexes, {
    'ix_notes_usn',
    'ix_cards_usn',
    'ix_revlog_usn',
    'ix_cards_nid',
    'ix_cards_sched',
    'ix_revlog_cid',
    'ix_notes_csum',
    if (version >= 15) ...[
      'idx_fields_name_ntid',
      'idx_templates_name_ntid',
      'idx_templates_usn',
      'idx_notetypes_name',
      'idx_notetypes_usn',
      'idx_decks_name',
      'idx_notes_mid',
      'idx_cards_odid',
    ],
    if (version >= 18) 'idx_graves_pending',
  });
  expect(
    _columnNames(db, 'graves'),
    version < 18 ? ['usn', 'oid', 'type'] : ['oid', 'type', 'usn'],
  );
  final gravePk = db
      .select('PRAGMA table_info(graves)')
      .where((row) => (row['pk'] as int) != 0)
      .map((row) => [row['name'], row['pk']])
      .toList();
  expect(
    gravePk,
    version < 18
        ? isEmpty
        : equals([
            ['oid', 1],
            ['type', 2],
          ]),
  );
  if (version >= 14) {
    expect(
      _columnNames(db, 'tags'),
      version < 17 ? ['tag', 'usn'] : ['tag', 'usn', 'collapsed', 'config'],
    );
    expect(_columnNames(db, 'config'), ['KEY', 'usn', 'mtime_secs', 'val']);
    expect(_columnNames(db, 'deck_config'), [
      'id',
      'name',
      'mtime_secs',
      'usn',
      'config',
    ]);
  }
  if (version >= 15) {
    expect(_columnNames(db, 'fields'), ['ntid', 'ord', 'name', 'config']);
    expect(_columnNames(db, 'templates'), [
      'ntid',
      'ord',
      'name',
      'mtime_secs',
      'usn',
      'config',
    ]);
    expect(_columnNames(db, 'notetypes'), [
      'id',
      'name',
      'mtime_secs',
      'usn',
      'config',
    ]);
    expect(_columnNames(db, 'decks'), [
      'id',
      'name',
      'mtime_secs',
      'usn',
      'common',
      'kind',
    ]);
  }

  expect(_rows(db, 'SELECT * FROM notes'), original.notes);
  expect(_rows(db, 'SELECT * FROM revlog'), original.revlog);
  final expectedCards = [
    for (final row in original.cards)
      [
        for (var index = 0; index < row.length; index++)
          if (version >= 16 &&
              [0, 1, 2].any((i) => row[0] == 'integer:${_cardBase + i}') &&
              index == 5)
            'integer:${server ? 42 : -1}'
          else if (version >= 16 &&
              [0, 1, 2].any((i) => row[0] == 'integer:${_cardBase + i}') &&
              index == 10)
            'integer:2500'
          else
            row[index],
      ],
  ];
  expect(_rows(db, 'SELECT * FROM cards'), expectedCards);
  final expectedGraves = version < 18
      ? original.graves
      : original.graves
            .map(jsonEncode)
            .toSet()
            .map((row) => (jsonDecode(row) as List<Object?>).cast<String>())
            .toList();
  expect(_rows(db, 'SELECT usn, oid, type FROM graves'), expectedGraves);
  final col = db.select('SELECT * FROM col').single;
  expect(
    [
      for (final key in ['id', 'crt', 'mod', 'scm', 'dty', 'usn', 'ls'])
        col[key],
    ],
    [1, 1234, 2345, 3456, 1, 42, 4567],
  );
  for (final key in ['conf', 'dconf', 'tags', 'decks', 'models']) {
    final migrated = ['conf', 'dconf', 'tags'].contains(key)
        ? version >= 14
        : version >= 15;
    if (migrated) {
      expect(col[key], '');
    } else {
      expect(jsonDecode(col[key] as String), original.legacy[key]);
    }
  }
  if (version < 14) return;

  final cfgRows = db.select('SELECT key, usn, mtime_secs, val FROM config');
  final cfg = <String, Object?>{};
  for (final row in cfgRows) {
    expect([row['usn'], row['mtime_secs']], [0, 0]);
    cfg[row.columnAt(0) as String] = jsonDecode(
      utf8.decode(row['val'] as List<int>),
    );
  }
  expect(cfg, original.legacy['conf']);
  final tagRows = db.select('SELECT * FROM tags');
  expect(tagRows.length, 4);
  expect(
    tagRows.where((r) => (r['tag'] as String).toLowerCase() == 'alpha').length,
    1,
  );
  final alias = tagRows.singleWhere(
    (r) => (r['tag'] as String).toLowerCase() == 'alpha',
  );
  expect(alias['tag'], anyOf('alpha', 'ALPHA'));
  expect(alias['usn'], 5);
  expect(
    {
      for (final row in tagRows)
        if ((row['tag'] as String).toLowerCase() != 'alpha')
          row['tag'] as String: row['usn'],
    },
    {'beta': -1, '中文::标签': 17, 'école': 19},
  );
  if (version >= 17) {
    for (final row in tagRows) {
      expect([row['collapsed'], row['config']], [1, null]);
    }
  }

  final deckConfigs = db.select('SELECT * FROM deck_config ORDER BY id');
  expect(deckConfigs.length, 2);
  for (var i = 0; i < deckConfigs.length; i++) {
    final row = deckConfigs[i];
    final id = i + 1;
    expect([
      row['id'],
      row['name'],
      row['mtime_secs'],
      row['usn'],
    ], id == 1 ? [1, 'Default', 1234, 7] : [2, 'Higher ease', 1235, 9]);
    final bytes = row['config'] as List<int>;
    if (version == 14) {
      final data = _object(jsonDecode(utf8.decode(bytes)));
      final expected = {
        ..._object(_object(original.legacy['dconf'])['$id']),
        'id': id,
      };
      expect(data, expected);
      continue;
    }
    final c = config.DeckConfig_Config.fromBuffer(bytes);
    expect(
      c.initialEase,
      version == 15 ? (id == 1 ? 100 : 300) : (id == 1 ? 2.5 : 3),
    );
    expect(
      [
        c.newPerDay,
        c.reviewsPerDay,
        c.maximumReviewInterval,
        c.minimumLapseInterval,
        c.graduatingIntervalGood,
        c.graduatingIntervalEasy,
        c.leechThreshold,
        c.capAnswerTimeToSecs,
      ],
      [20, 200, 36500, 1, 1, 4, 8, 60],
    );
    expect(c.learnSteps, [1, 10]);
    expect(c.relearnSteps, [10]);
    expect(c.easyMultiplier, closeTo(1.3, 0.000001));
    expect(c.hardMultiplier, closeTo(1.2, 0.000001));
    expect([c.intervalMultiplier, c.lapseMultiplier], [1, 0]);
    expect(
      [
        c.buryNew,
        c.buryReviews,
        c.disableAutoplay,
        c.showTimer,
        c.skipQuestionWhenReplayingAnswer,
      ],
      [false, false, false, false, false],
    );
    // The current Dart source retains the original new/rev/lapse block
    // when it has no unreserved nested residue; this is its representation,
    // not an assertion that Core emits identical JSON bytes.
    expect(_other(c.other), {
      if (id == 1) 'customTop': {'keep': 42},
      'new': id == 1
          ? {'customNew': 'keep'}
          : {
              'bury': false,
              'delays': [1, 10],
              'initialFactor': 3000,
              'ints': [1, 4, 0],
              'order': 1,
              'perDay': 20,
            },
      'rev': {
        'bury': false,
        'ease4': 1.3,
        'ivlFct': 1,
        'maxIvl': 36500,
        'perDay': 200,
        'hardFactor': 1.2,
      },
      'lapse': {
        'delays': [10],
        'leechAction': 1,
        'leechFails': 8,
        'minInt': 1,
        'mult': 0,
      },
    });
  }
  if (version < 15) return;

  final migratedDecks = db.select('SELECT * FROM decks ORDER BY id');
  expect(migratedDecks.length, 3);
  expect([for (final row in migratedDecks) row['id']], [1, 2, 3]);
  final first = migratedDecks[0];
  final duplicate = migratedDecks[1];
  expect(
    [first['name'], first['mtime_secs'], first['usn']],
    ['Default', 1234, 7],
  );
  expect(
    [duplicate['name'], duplicate['mtime_secs'], duplicate['usn']],
    ['default_', _clock.millisecondsSinceEpoch ~/ 1000, server ? 42 : -1],
  );
  final common = decks.Deck_Common.fromBuffer(first['common'] as List<int>);
  expect(
    [
      common.lastDayStudied,
      common.learningStudied,
      common.reviewStudied,
      common.newStudied,
      common.millisecondsStudied,
    ],
    [4, 0, 5, 0, 9000],
  );
  expect([common.studyCollapsed, common.browserCollapsed], [false, true]);
  expect(_other(common.other), {'userDeckValue': 'keep'});
  expect(
    _other(
      decks.Deck_Common.fromBuffer(duplicate['common'] as List<int>).other,
    ),
    isEmpty,
  );
  expect(
    _other(
      decks.Deck_Common.fromBuffer(
        migratedDecks[2]['common'] as List<int>,
      ).other,
    ),
    {'userDeckValue': 'keep'},
  );
  final normal = decks.Deck_KindContainer.fromBuffer(
    first['kind'] as List<int>,
  );
  expect(normal.hasNormal(), isTrue);
  expect(normal.normal.configId.toInt(), 1);
  expect([normal.normal.reviewLimit, normal.normal.newLimit], [50, 10]);
  expect(normal.normal.desiredRetention, closeTo(.9, 0.000001));
  final valid = decks.Deck_KindContainer.fromBuffer(
    duplicate['kind'] as List<int>,
  );
  expect(valid.hasNormal(), isTrue);
  expect(valid.normal.configId.toInt(), 2);
  final filtered = decks.Deck_KindContainer.fromBuffer(
    migratedDecks[2]['kind'] as List<int>,
  );
  expect(filtered.hasFiltered(), isTrue);
  expect(filtered.filtered.reschedule, isTrue);
  expect(filtered.filtered.searchTerms.length, 1);
  final term = filtered.filtered.searchTerms.single;
  expect([term.search, term.limit, term.order.value], ['tag:alpha', 25, 0]);
  expect(filtered.filtered.delays, [1, 10]);
  expect(filtered.filtered.previewDelay, 10);

  final modelRows = db.select('SELECT * FROM notetypes ORDER BY id');
  expect([for (final row in modelRows) row['id']], [100, 101, 123456]);
  final sourceModels = _object(original.legacy['models']);
  for (final row in modelRows) {
    final id = row['id'] as int;
    final source = _object(sourceModels[id == 123456 ? '0' : '$id']);
    expect(
      [row['name'], row['mtime_secs'], row['usn']],
      [source['name'], source['mod'], source['usn']],
    );
    final nt = types.Notetype_Config.fromBuffer(row['config'] as List<int>);
    expect(
      [
        nt.kind.value,
        nt.sortFieldIdx,
        nt.css,
        nt.latexPre,
        nt.latexPost,
        nt.latexSvg,
      ],
      [
        source['type'],
        source['sortf'],
        source['css'],
        source['latexPre'],
        source['latexPost'],
        source['latexsvg'],
      ],
    );
    expect(nt.targetDeckIdUnused.toInt(), 0);
    expect(_other(nt.other), {'userNotetypeValue': 'keep'});
    expect([
      for (final req in nt.reqs)
        [
          req.cardOrd,
          switch (req.kind.name) {
            'KIND_ANY' => 'any',
            'KIND_ALL' => 'all',
            _ => 'none',
          },
          req.fieldOrds.toList(),
        ],
    ], source['req']);
    final fields = db.select('SELECT * FROM fields WHERE ntid=? ORDER BY ord', [
      id,
    ]);
    final fieldSource = source['flds'] as List<Object?>;
    expect(fields.length, fieldSource.length);
    for (var i = 0; i < fields.length; i++) {
      final f = fields[i];
      final expected = _object(fieldSource[i]);
      expect([f['ord'], f['name']], [i, expected['name']]);
      final p = types.Notetype_Field_Config.fromBuffer(
        f['config'] as List<int>,
      );
      expect(p.hasId(), isTrue);
      expect(
        [p.id.toInt(), p.sticky, p.rtl, p.fontName, p.fontSize],
        [
          expected['id'],
          expected['sticky'],
          expected['rtl'],
          expected['font'],
          expected['size'],
        ],
      );
      expect(
        [
          p.description,
          p.plainText,
          p.collapsed,
          p.excludeFromSearch,
          p.hasTag(),
          p.preventDeletion,
        ],
        i == 1
            ? ['Detailed back field', true, true, true, true, true]
            : ['', false, false, false, false, false],
      );
      if (i == 1) expect(p.tag, 7);
      expect(
        _other(p.other),
        i == 0
            ? {'userFieldValue': 'keep'}
            : {
                'otherBackField': {
                  'unicode': '保留',
                  'numbers': [2, 3],
                },
              },
      );
    }
    final templates = db.select(
      'SELECT * FROM templates WHERE ntid=? ORDER BY ord',
      [id],
    );
    final templateSource = source['tmpls'] as List<Object?>;
    expect(templates.length, templateSource.length);
    for (var i = 0; i < templates.length; i++) {
      final t = templates[i];
      final expected = _object(templateSource[i]);
      expect(
        [t['ord'], t['name'], t['mtime_secs'], t['usn']],
        [i, expected['name'], 0, 0],
      );
      final p = types.Notetype_Template_Config.fromBuffer(
        t['config'] as List<int>,
      );
      expect(p.hasId(), isTrue);
      expect(
        [
          p.id.toInt(),
          p.qFormat,
          p.aFormat,
          p.qFormatBrowser,
          p.aFormatBrowser,
          p.targetDeckId.toInt(),
          p.browserFontName,
          p.browserFontSize,
        ],
        [
          expected['id'],
          expected['qfmt'],
          expected['afmt'],
          expected['bqfmt'],
          expected['bafmt'],
          0,
          expected['bfont'],
          expected['bsize'],
        ],
      );
      expect(_other(p.other), {'userTemplateValue': 'keep'});
    }
  }
}

enum _Fault {
  badConf(11),
  badRequirement(11),
  badDeckJson(14),
  badDeckProtobuf(15),
  badTagUsn(16),
  conflictingGraveIndex(17);

  const _Fault(this.version);
  final int version;

  void assertError(Object error) {
    switch (this) {
      case badConf:
      case badRequirement:
      case badDeckJson:
        expect(error, isA<FormatException>());
      case badDeckProtobuf:
        expect(error, isA<InvalidProtocolBufferException>());
      case badTagUsn:
        expect(error, isA<TypeError>());
      case conflictingGraveIndex:
        expect(
          error,
          isA<SqliteException>().having(
            (e) => e.message,
            'message',
            contains('idx_graves_pending'),
          ),
        );
    }
  }
}

void Function(CommonDatabase) _damage(CommonDatabase db, _Fault fault) {
  switch (fault) {
    case _Fault.badConf:
      final original = db.select('SELECT conf FROM col').single.columnAt(0);
      db.execute("UPDATE col SET conf='['");
      return (db) => db.execute('UPDATE col SET conf=?', [original]);
    case _Fault.badRequirement:
      final original =
          db.select('SELECT models FROM col').single.columnAt(0) as String;
      final models = _object(jsonDecode(original));
      models['101'] = {
        ..._object(models['101']),
        'req': [
          [0, 'all'],
        ],
      };
      db.execute('UPDATE col SET models=?', [jsonEncode(models)]);
      return (db) => db.execute('UPDATE col SET models=?', [original]);
    case _Fault.badDeckJson:
    case _Fault.badDeckProtobuf:
      final original = Uint8List.fromList(
        _blob(db, 'SELECT config FROM deck_config WHERE id=2'),
      );
      db.execute('UPDATE deck_config SET config=? WHERE id=2', [
        Uint8List.fromList(
          fault == _Fault.badDeckJson ? utf8.encode('[') : [0x08, 0x80],
        ),
      ]);
      expect(
        db
            .select('SELECT typeof(config) FROM deck_config WHERE id=2')
            .single
            .columnAt(0),
        'blob',
      );
      return (db) =>
          db.execute('UPDATE deck_config SET config=? WHERE id=2', [original]);
    case _Fault.badTagUsn:
      final original = db
          .select("SELECT usn FROM tags WHERE tag='beta'")
          .single
          .columnAt(0);
      expect(original, -1);
      db.execute("UPDATE tags SET usn='not-integer' WHERE tag='beta'");
      expect(
        db
            .select("SELECT typeof(usn), usn FROM tags WHERE tag='beta'")
            .single
            .columnAt(0),
        'text',
      );
      return (db) =>
          db.execute("UPDATE tags SET usn=? WHERE tag='beta'", [original]);
    case _Fault.conflictingGraveIndex:
      // A name collision on another table survives DROP graves_old.
      db.execute('CREATE INDEX idx_graves_pending ON notes (flags)');
      return (db) => db.execute('DROP INDEX idx_graves_pending');
  }
}

// This wrapper observes only actual callback results while the transaction
// is still active. It never supplies a dummy result or injects an exception.
final class _ObserveMigration implements CollectionSchemaMigrationCallbacks {
  _ObserveMigration(this.delegate, this.db);
  final CollectionSqliteMigrationCallbacks delegate;
  final CommonDatabase db;
  final completed = <String, _Snapshot>{};
  String? failedName;
  _Snapshot? failedState;

  @override
  Future<void> run(String name, {bool? serverMode}) async {
    expect(db.autocommit, isFalse);
    try {
      await delegate.run(name, serverMode: serverMode);
    } catch (error, stack) {
      failedName = name;
      // Take evidence outside the trace hook. Preserve the original exception
      // even if observation itself fails; the missing state then fails the test.
      try {
        failedState = _snapshot(db);
      } catch (observationError, observationStack) {
        printOnFailure('observation: $observationError\n$observationStack');
      }
      Error.throwWithStackTrace(error, stack);
    }
    completed[name] = _snapshot(db);
  }
}

List<List<String>> _snapshotRows(_Snapshot s, String table) =>
    ((_object(_object(s['tables'])[table])['rows']) as List<List<String>>);

void _assertFailureEvidence(
  _Fault fault,
  _ObserveMigration observed,
  List<String> trace,
) {
  switch (fault) {
    case _Fault.badConf:
      expect(observed.failedName, 'upgradeConfigTo14');
      expect(observed.completed.keys, [
        'upgradeDeckConfTo14',
        'upgradeTagsTo14',
      ]);
      final beforeError = observed.failedState!;
      expect(_snapshotRows(beforeError, 'deck_config').length, 2);
      expect(_snapshotRows(beforeError, 'tags').length, 4);
      expect(_snapshotRows(beforeError, 'config'), isEmpty);
    case _Fault.badRequirement:
      expect(observed.failedName, 'upgradeNotetypesTo15');
      expect(observed.completed.keys, contains('upgradeConfigTo14'));
      final rows = _snapshotRows(observed.failedState!, 'notetypes');
      expect(rows.map((r) => r.first), ['integer:100']);
      expect(_snapshotRows(observed.failedState!, 'fields').length, 2);
      expect(_snapshotRows(observed.failedState!, 'templates').length, 2);
    case _Fault.badDeckJson:
      expect(observed.failedName, 'upgradeDeckConfTo15');
      expect(observed.completed.keys, [
        'upgradeNotetypesTo15',
        'upgradeDecksTo15',
      ]);
      final rows = _snapshotRows(observed.failedState!, 'deck_config');
      final first = rows.singleWhere((row) => row.first == 'integer:1');
      final proto1 = config.DeckConfig_Config.fromBuffer(
        base64.decode(first[4].substring(5)),
      );
      expect(proto1.initialEase, 100);
      expect(_snapshotRows(observed.failedState!, 'notetypes').length, 3);
      expect(_snapshotRows(observed.failedState!, 'decks').length, 3);
    case _Fault.badDeckProtobuf:
      expect(observed.failedName, 'upgradeDeckConfTo16');
      expect(observed.completed, isEmpty);
      final rows = _snapshotRows(observed.failedState!, 'deck_config');
      final first = rows.singleWhere((row) => row.first == 'integer:1');
      expect(
        config.DeckConfig_Config.fromBuffer(
          base64.decode(first[4].substring(5)),
        ).initialEase,
        2.5,
      );
    case _Fault.badTagUsn:
      expect(observed.failedName, 'upgradeTagsTo17');
      expect(observed.completed, isEmpty);
      // The callback fails while reading the complete source tag set, before
      // any schema-17 DROP or INSERT has occurred.
      expect(trace.any((sql) => sql.startsWith('drop table tags')), isFalse);
      expect(
        _snapshotRows(
          observed.failedState!,
          'tags',
        ).any((row) => row.contains(_cell('not-integer'))),
        isTrue,
      );
    case _Fault.conflictingGraveIndex:
      expect(observed.failedName, isNull);
      expect(observed.completed, isEmpty);
      expect(trace.any((sql) => sql.startsWith('alter table graves')), isTrue);
      expect(
        trace.any((sql) => sql.startsWith('drop table graves_old')),
        isTrue,
      );
    // SQLite may reject preparing CREATE INDEX before a statement trace.
    // The actual SQLite error identifies that exact conflicting index.
  }
}
