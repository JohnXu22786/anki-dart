// SPDX-License-Identifier: GPL-3.0-or-later
import 'dart:io';
import 'dart:isolate';

import 'package:anki_app/profile_write_native.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String?> _append(String path, String item) => nativeProfileRecord(
  () async => 'legacy',
  (value) => '$value$item',
  databasePath: path,
);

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
}
