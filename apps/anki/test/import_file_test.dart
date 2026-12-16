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

  test('TSV files use the CSV import pipeline', () {
    final file = ImportFile.fromBytes(name: 'notes.tsv', bytes: [1]);
    expect(file.kind, ImportFileKind.csv);
  });

  test('large CSV streams remain available to the native importer', () async {
    const bytesOverLocalCsvLimit = 64 * 1024 * 1024 + 1;
    final chunk = Uint8List(1024 * 1024);
    final file = ImportFile.fromByteStream(
      name: 'large.csv',
      size: bytesOverLocalCsvLimit,
      byteStream: Stream<Uint8List>.multi((controller) {
        for (var index = 0; index < 64; index++) {
          controller.add(chunk);
        }
        controller.add(Uint8List.fromList([1]));
        controller.close();
      }),
    );

    var streamedBytes = 0;
    await for (final bytes in file.openRead()) {
      streamedBytes += bytes.length;
    }
    expect(file.size, bytesOverLocalCsvLimit);
    expect(streamedBytes, bytesOverLocalCsvLimit);
  });

  test(
    'large package stream sizes remain available to the native importer',
    () {
      const bytesOverLocalCsvLimit = 64 * 1024 * 1024 + 1;
      final file = ImportFile.fromByteStream(
        name: 'large.apkg',
        size: bytesOverLocalCsvLimit,
        byteStream: const Stream.empty(),
      );
      expect(file.size, bytesOverLocalCsvLimit);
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

  test('picker stream size mismatch is rejected before staged import', () async {
    final file = ImportFile.fromByteStream(
      name: 'notes.csv',
      size: 3,
      byteStream: Stream.value(Uint8List.fromList([1, 2])),
    );

    await expectLater(file.openRead().drain<void>(), throwsArgumentError);
  });

  test('picker stream cannot exceed its declared size', () async {
    final file = ImportFile.fromByteStream(
      name: 'notes.csv',
      size: 2,
      byteStream: Stream.value(Uint8List.fromList([1, 2, 3])),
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
