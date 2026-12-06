/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_app/import_file.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('supported import file retains its selected name and byte content', () {
    final source = Uint8List.fromList([1, 2, 3]);
    final file = ImportFile.fromBytes(name: 'Deck.APkg', bytes: source);
    source[0] = 9;

    expect(file.name, 'Deck.APkg');
    expect(file.kind, ImportFileKind.ankiPackage);
    expect(file.bytes, [1, 2, 3]);
    expect(() => file.bytes[0] = 8, throwsUnsupportedError);
    expect(ImportProgress(completed: 1, total: 2).fraction, 0.5);
    expect(ImportProgress(completed: 0).fraction, isNull);
  });

  test('unknown and empty filenames are rejected before backend delivery', () {
    expect(
      () => ImportFile.fromBytes(name: 'collection.zip', bytes: [1]),
      throwsArgumentError,
    );
    expect(
      () => ImportFile.fromBytes(name: 'notes.csv', bytes: []),
      throwsArgumentError,
    );
    expect(
      () => ImportFile.fromBytes(name: '  ', bytes: [1]),
      throwsArgumentError,
    );
    expect(
      () => ImportFile.fromBytes(name: '../notes.csv', bytes: [1]),
      throwsArgumentError,
    );
    expect(
      () => ImportFile.fromBytes(name: r'folder\notes.csv', bytes: [1]),
      throwsArgumentError,
    );
  });
}
