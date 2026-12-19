// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:anki_app/profile_write_native.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

Future<String?> _append(String path, String item) => nativeProfileRecord(
  () async => 'legacy',
  (value) => '$value$item',
  databasePath: path,
);

const _schema = 'CREATE TABLE profiles (id INTEGER PRIMARY KEY, data TEXT)';
const _timeout = Duration(seconds: 10);
typedef _Outcome = ({
  String? value,
  int elapsedMicros,
  int legacyCalls,
  int changeCalls,
  int? primary,
  int? extended,
  String? statement,
  String? failure,
});

Future<void> _profileWorker(
  ({String path, String? edit, SendPort ready, SendPort result}) request,
) async {
  final start = ReceivePort();
  request.ready.send(start.sendPort);
  await start.first;
  final clock = Stopwatch()..start();
  var legacyCalls = 0;
  var changeCalls = 0;
  final edit = request.edit;
  String? value;
  int? primary;
  int? extended;
  String? statement;
  String? failure;
  try {
    value = await nativeProfileRecord(
      () async {
        legacyCalls++;
        return 'seed';
      },
      edit == null ? null : (current) {
        changeCalls++;
        return '${current!}|$edit';
      },
      databasePath: request.path,
    );
  } on SqliteException catch (error) {
    primary = error.resultCode;
    extended = error.extendedResultCode;
    statement = error.causingStatement;
    failure = error.operation;
  } catch (error) {
    failure = error.runtimeType.toString();
  }
  request.result.send((
    value: value,
    elapsedMicros: clock.elapsedMicroseconds,
    legacyCalls: legacyCalls,
    changeCalls: changeCalls,
    primary: primary,
    extended: extended,
    statement: statement,
    failure: failure,
  ));
}

Future<({SendPort start, Future<_Outcome> outcome})> _worker(
  String path,
  String? edit,
) async {
  final ready = ReceivePort();
  final result = ReceivePort();
  addTearDown(ready.close);
  addTearDown(result.close);
  final isolate = await Isolate.spawn(
    _profileWorker,
    (path: path, edit: edit, ready: ready.sendPort, result: result.sendPort),
  );
  addTearDown(() => isolate.kill(priority: Isolate.immediate));
  return (
    start: await ready.first.timeout(_timeout) as SendPort,
    outcome: result.first.then((event) => event as _Outcome),
  );
}

void _record(String label, _Outcome result) {
  // All paths and profile data are synthetic, but log only the lock metadata.
  debugPrint('$label: elapsed_us=${result.elapsedMicros}, '
      'primary=${result.primary}, extended=${result.extended}, '
      'statement=${result.statement}, operation=${result.failure}, '
      'legacy_calls=${result.legacyCalls}, change_calls=${result.changeCalls}');
}

Future<String> _freshPath() async {
  final dir = await Directory.systemTemp.createTemp();
  addTearDown(() => dir.delete(recursive: true));
  return '${dir.path}/profile.sqlite';
}

void _expectRows(String path, String expected) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    final row = db.select('SELECT id, data FROM profiles ORDER BY id').single;
    expect(row['id'], 1);
    expect(row['data'], expected);
  } finally {
    db.close();
  }
}

void _createSchema(Database db, {required bool seed}) {
  db.execute(_schema);
  if (seed) {
    db.execute("INSERT INTO profiles(id, data) VALUES (1, 'seed')");
  }
}

void main() {
  test('independent writers import once and preserve both edits', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/profile.sqlite';
    await Future.wait([
      Isolate.run(() => _append(path, 'a')),
      Isolate.run(() => _append(path, 'b')),
    ]);
    Future<String?> unexpected() async => fail('legacy value already migrated');
    final result = await nativeProfileRecord(
      unexpected,
      null,
      databasePath: path,
    );
    expect(result, anyOf('legacyab', 'legacyba'));
    await expectLater(
      nativeProfileRecord(
        unexpected,
        (_) => throw StateError('interrupted'),
        databasePath: path,
      ),
      throwsStateError,
    );
    expect(
      await nativeProfileRecord(unexpected, null, databasePath: path),
      result,
    );
  });
  test('independent writers without a start barrier report timings', () async {
    final path = await _freshPath();
    Future<String?> append(String item) async {
      final clock = Stopwatch()..start();
      var legacyCalls = 0;
      var changeCalls = 0;
      try {
        return await nativeProfileRecord(
          () async {
            legacyCalls++;
            return 'legacy';
          },
          (value) {
            changeCalls++;
            return '$value$item';
          },
          databasePath: path,
        );
      } on SqliteException catch (error) {
        _record('natural writer $item', (
          value: null,
          elapsedMicros: clock.elapsedMicroseconds,
          legacyCalls: legacyCalls,
          changeCalls: changeCalls,
          primary: error.resultCode,
          extended: error.extendedResultCode,
          statement: error.causingStatement,
          failure: error.operation,
        ));
        rethrow;
      }
    }

    await Future.wait([
      Isolate.run(() => append('a')),
      Isolate.run(() => append('b')),
    ]);
    final result = await nativeProfileRecord(
      () async => fail('legacy value already migrated'), null, databasePath: path,
    );
    expect(result, anyOf('legacyab', 'legacyba'));
    _expectRows(path, result!);
  });

  test('reports SQLite version and source in a separate database', () {
    final db = sqlite3.openInMemory();
    try {
      final version = db.select('SELECT sqlite_version(), sqlite_source_id()');
      debugPrint('SQLite runtime: ${version.single}');
      // Production configures PRAGMA busy_timeout=3000 on its own connection;
      // the in-memory fingerprint does not measure that connection's timeout.
    } finally {
      db.close();
    }
  });

  for (final seeded in [false, true]) {
    for (final releaseEarly in [false, true]) {
      test('held writer seeded=$seeded releaseEarly=$releaseEarly', () async {
        final path = await _freshPath();
        final holder = sqlite3.open(path);
        late final _Outcome outcome;
        try {
          if (seeded) _createSchema(holder, seed: true);
          holder.execute('BEGIN IMMEDIATE');

          final worker = await _worker(path, 'worker');
          worker.start.send(null);
          if (releaseEarly) {
            final early = await Future.any<_Outcome?>([
              worker.outcome,
              Future<_Outcome?>.delayed(const Duration(milliseconds: 300)),
            ]);
            expect(early, isNull, reason: 'worker returned while holder active');
            holder.execute('COMMIT');
            outcome = await worker.outcome.timeout(_timeout);
          } else {
            // Keep the transaction open until the real operation returns.
            // The timeout is a watchdog, not the release trigger.
            outcome = await worker.outcome.timeout(_timeout);
            holder.execute('COMMIT');
          }
        } finally {
          holder.close();
        }

        _record('held writer seeded=$seeded releaseEarly=$releaseEarly', outcome);
        if (releaseEarly) {
          expect(outcome.failure, isNull);
          expect(outcome.primary, isNull);
          expect(outcome.changeCalls, 1);
          expect(outcome.legacyCalls, seeded ? 0 : 1);
          _expectRows(path, 'seed|worker');
        } else {
          expect(outcome.primary, 5);
          expect(outcome.extended, isNotNull);
          expect(outcome.statement, isNotNull);
          expect(outcome.changeCalls, 0);
          expect(outcome.legacyCalls, 0);
          expect(outcome.elapsedMicros, lessThan(_timeout.inMicroseconds));
          if (seeded) {
            _expectRows(path, 'seed');
          } else {
            final db = sqlite3.open(path, mode: OpenMode.readOnly);
            try {
              expect(db.select("SELECT name FROM sqlite_master WHERE name='profiles'"),
                  isEmpty);
            } finally {
              db.close();
            }
          }
        }
      });
    }
  }

  for (final startingState in ['fresh', 'schema-only', 'seeded']) {
    for (final firstIsReader in [false, true]) {
      test('paired callers state=$startingState reader=$firstIsReader', () async {
        final path = await _freshPath();
        if (startingState != 'fresh') {
          final db = sqlite3.open(path);
          try {
            _createSchema(db, seed: startingState == 'seeded');
          } finally {
            db.close();
          }
        }
        final a = await _worker(path, firstIsReader ? null : 'a');
        final b = await _worker(path, 'b');
        a.start.send(null);
        b.start.send(null);
        final results = await Future.wait([a.outcome, b.outcome]).timeout(_timeout);
        for (final indexed in results.indexed) {
          _record('$startingState reader=$firstIsReader worker=${indexed.$1}',
              indexed.$2);
        }
        expect(results.map((r) => r.primary), everyElement(isNull));
        expect(results.map((r) => r.failure), everyElement(isNull));
        expect(results.first.changeCalls, firstIsReader ? 0 : 1);
        expect(results.last.changeCalls, 1);
        if (startingState == 'seeded') {
          expect(results.map((r) => r.legacyCalls), everyElement(0));
        }
        if (firstIsReader) {
          expect(results.first.value, anyOf('seed', 'seed|b'));
          _expectRows(path, 'seed|b');
        } else {
          final values = results.map((r) => r.value).toList();
          expect(values, anyOf(
            ['seed|a', 'seed|a|b'], ['seed|b|a', 'seed|b'],
          ));
          _expectRows(path, values.first!.length > values.last!.length
              ? values.first! : values.last!);
        }
      });
    }
  }

  test('legacy await holds no write lock and transaction re-reads the winner', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/profile.sqlite';
    final legacyGate = Completer<String?>();
    var legacyCalls = 0;
    var delayedChanges = 0;
    var concurrentChanges = 0;

    final delayed = nativeProfileRecord(
      () {
        legacyCalls++;
        return legacyGate.future;
      },
      (value) {
        delayedChanges++;
        return '${value!}|a';
      },
      databasePath: path,
    );
    // The first call has reached legacy() and is suspended before BEGIN.
    expect(legacyCalls, 1);

    final concurrent = await nativeProfileRecord(
      () async {
        legacyCalls++;
        return 'seed';
      },
      (value) {
        concurrentChanges++;
        return '${value!}|b';
      },
      databasePath: path,
    );
    expect(concurrent, 'seed|b');

    legacyGate.complete('seed');
    expect(await delayed, 'seed|b|a');
    expect(legacyCalls, 2); // Both may read no row before either commits.
    expect(delayedChanges, 1);
    expect(concurrentChanges, 1);

    _expectRows(path, 'seed|b|a');
  });

  test('failed legacy read commits nothing and a later call can initialize', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/profile.sqlite';
    await expectLater(
      nativeProfileRecord(
        () async => throw StateError('legacy unavailable'),
        (value) => '${value!}|change',
        databasePath: path,
      ),
      throwsStateError,
    );

    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      expect(db.select('SELECT COUNT(*) AS count FROM profiles').single['count'], 0);
    } finally {
      db.close();
    }
    expect(
      await nativeProfileRecord(
        () async => 'seed',
        (value) => '${value!}|retry',
        databasePath: path,
      ),
      'seed|retry',
    );
    _expectRows(path, 'seed|retry');
  });
}
