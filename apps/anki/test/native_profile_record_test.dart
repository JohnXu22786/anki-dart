// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:anki_app/profile_write_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

Future<String?> _append(String path, String item) => nativeProfileRecord(
  () async => 'legacy',
  (value) => '$value$item',
  databasePath: path,
);


// This worker deliberately uses the real app entry point in a separate isolate.
// Only fixed test values and timings are sent back; no profile data is logged.
Future<void> _lockedWriterWorker(List<Object?> arguments) async {
  final path = arguments[0] as String;
  final sendPort = arguments[1] as SendPort;
  sendPort.send('ready');
  final stopwatch = Stopwatch()..start();
  var changeCalls = 0;
  try {
    final value = await nativeProfileRecord(
      () async => 'unused-seed',
      (current) {
        changeCalls++;
        return '${current!}|worker';
      },
      databasePath: path,
    );
    sendPort.send({
      'ok': true,
      'value': value,
      'elapsedMicros': stopwatch.elapsedMicroseconds,
      'changeCalls': changeCalls,
    });
  } catch (error) {
    sendPort.send({
      'ok': false,
      'error': error.toString(),
      'elapsedMicros': stopwatch.elapsedMicroseconds,
      'changeCalls': changeCalls,
    });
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
  test('write lock released before busy timeout allows the real writer to finish', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/profile.sqlite';
    final holder = sqlite3.open(path);
    addTearDown(holder.close);
    holder.execute('CREATE TABLE profiles (id INTEGER PRIMARY KEY, data TEXT)');
    holder.execute("INSERT INTO profiles(id, data) VALUES (1, 'seed')");
    holder.execute('BEGIN IMMEDIATE');

    final messages = ReceivePort();
    addTearDown(messages.close);
    final worker = await Isolate.spawn(_lockedWriterWorker, [path, messages.sendPort]);
    addTearDown(() => worker.kill(priority: Isolate.immediate));
    expect(await messages.first.timeout(const Duration(seconds: 2)), 'ready');

    // The worker is now calling nativeProfileRecord on another isolate while
    // this connection owns SQLite's write lock. Release well inside 3000 ms.
    await Future<void>.delayed(const Duration(milliseconds: 150));
    holder.execute('COMMIT');
    final outcome = await messages.first.timeout(const Duration(seconds: 5)) as Map;
    expect(outcome['ok'], isTrue, reason: outcome['error']?.toString());
    expect(outcome['changeCalls'], 1);
    expect(outcome['value'], 'seed|worker');
    expect(outcome['elapsedMicros'], greaterThanOrEqualTo(100000));
  });

  test('write lock beyond busy timeout fails boundedly without calling change', () async {
    final dir = await Directory.systemTemp.createTemp();
    addTearDown(() => dir.delete(recursive: true));
    final path = '${dir.path}/profile.sqlite';
    final holder = sqlite3.open(path);
    addTearDown(holder.dispose);
    holder.execute('CREATE TABLE profiles (id INTEGER PRIMARY KEY, data TEXT)');
    holder.execute("INSERT INTO profiles(id, data) VALUES (1, 'seed')");
    holder.execute('BEGIN IMMEDIATE');

    final messages = ReceivePort();
    addTearDown(messages.close);
    final worker = await Isolate.spawn(_lockedWriterWorker, [path, messages.sendPort]);
    addTearDown(() => worker.kill(priority: Isolate.immediate));
    expect(await messages.first.timeout(const Duration(seconds: 2)), 'ready');

    // nativeProfileRecord configures a 3000 ms busy_timeout. Keep the
    // independent writer locked beyond that budget, then release the holder.
    await Future<void>.delayed(const Duration(milliseconds: 3300));
    holder.execute('COMMIT');
    final outcome = await messages.first.timeout(const Duration(seconds: 5)) as Map;
    expect(outcome['ok'], isFalse);
    expect(outcome['changeCalls'], 0);
    expect(outcome['elapsedMicros'], greaterThanOrEqualTo(2700000));
    expect(outcome['elapsedMicros'], lessThan(5000000));
    expect(outcome['error'].toString().toLowerCase(), contains('locked'));

    final db = sqlite3.open(path);
    addTearDown(db.close);
    expect(db.select('SELECT data FROM profiles WHERE id=1').single['data'], 'seed');
  });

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

    final db = sqlite3.open(path);
    addTearDown(db.dispose);
    expect(db.select('SELECT data FROM profiles WHERE id=1').single['data'], 'seed|b|a');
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

    final db = sqlite3.open(path);
    addTearDown(db.dispose);
    expect(db.select('SELECT COUNT(*) AS count FROM profiles').single['count'], 0);
    expect(
      await nativeProfileRecord(
        () async => 'seed',
        (value) => '${value!}|retry',
        databasePath: path,
      ),
      'seed|retry',
    );
  });

}
