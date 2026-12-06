/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_app/import_file.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'supported import file retains its selected name and byte content',
    () async {
      final source = Uint8List.fromList([1, 2, 3]);
      final file = ImportFile.fromBytes(name: 'Deck.APkg', bytes: source);
      source[0] = 9;

      expect(file.name, 'Deck.APkg');
      expect(file.kind, ImportFileKind.ankiPackage);
      expect(file.size, 3);
      final streamed = <int>[];
      await for (final chunk in file.openRead()) {
        streamed.addAll(chunk);
      }
      expect(streamed, [1, 2, 3]);
      expect(ImportProgress(completed: 1, total: 2).fraction, 0.5);
      expect(ImportProgress(completed: 0).fraction, isNull);
    },
  );

  test(
    'picker-backed import streams are consumed once without buffering',
    () async {
      final file = ImportFile.fromByteStream(
        name: 'Deck.apkg',
        size: 4,
        byteStream: Stream.fromIterable([
          Uint8List.fromList([1, 2]),
          Uint8List.fromList([3, 4]),
        ]),
      );

      expect(file.size, 4);
      final streamed = <int>[];
      await for (final chunk in file.openRead()) {
        streamed.addAll(chunk);
      }
      expect(streamed, [1, 2, 3, 4]);
      expect(() => file.openRead(), throwsStateError);
    },
  );

  test('empty picker stream is rejected when consumed', () async {
    final file = ImportFile.fromByteStream(
      name: 'notes.txt',
      size: null,
      byteStream: const Stream.empty(),
    );

    await expectLater(file.openRead().drain<void>(), throwsArgumentError);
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
