/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_app/portable_backup.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final db = Uint8List.fromList([1, 2, 3]);
  final file = Uint8List.fromList([0, 255, 128]);
  final backup = PortableBackup(db, {'封面.png': file, 'empty': Uint8List(0)});
  test('portable backup preserves database and all binary media', () {
    final bytes = backup.encode();
    final copy = PortableBackup.decode(bytes);
    expect(copy.database, db);
    expect(copy.media, backup.media);
    expect(copy.encode(), bytes);
  });
  test('rejects corruption, unknown versions, truncation and unsafe names', () {
    final bytes = backup.encode();
    for (final index in [0, 7, 10, 14, 16, 48, bytes.length - 1]) {
      final bad = Uint8List.fromList(bytes);
      bad[index] ^= 1;
      expect(() => PortableBackup.decode(bad), throwsFormatException);
    }
    expect(
      () => PortableBackup.decode(bytes.sublist(0, bytes.length - 1)),
      throwsFormatException,
    );
    for (final path in ['../bad', 'a/b', 'a:b', '..', '']) {
      expect(
        () => PortableBackup(db, {path: file}).encode(),
        throwsFormatException,
      );
    }
  });
}
