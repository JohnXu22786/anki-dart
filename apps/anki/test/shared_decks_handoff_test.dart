/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_app/deck_picker_screen.dart'
    show DeckPickerImportProvider, DeckPickerPackageImportProvider;
import 'package:anki_app/import_file.dart';
import 'package:anki_app/shared_decks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'browser handoff lets the file picker feed the existing APKG importer',
    () async {
      final download = Uri.parse('https://ankiweb.net/shared/download/42');
      Uri? opened;
      expect(
        await handOffSharedDeckDownload(
          download,
          openExternalBrowser: (uri) async {
            opened = uri;
            return true;
          },
        ),
        isTrue,
      );
      expect(opened, download);
      expect(
        await handOffSharedDeckDownload(
          download.replace(query: 'private=1'),
          openExternalBrowser: (_) async =>
              fail('Private URLs must not escape.'),
        ),
        isFalse,
      );

      final importer = _FakeImportProvider();
      final result = await importHandedOffSharedDeck(
        filePicker: _FakeImportFilePicker(
          ImportFile.fromBytes(name: 'shared.apkg', bytes: [1, 2, 3]),
        ),
        importer: importer,
      );
      expect(result, 'imported APKG');
      expect(importer.importCalls, 1);
      expect(importer.bytes, [1, 2, 3]);
    },
  );
}

final class _FakeImportFilePicker implements ImportFilePicker {
  const _FakeImportFilePicker(this.file);

  final ImportFile? file;

  @override
  Future<ImportFile?> pickImportFile() async => file;
}

final class _FakeImportProvider
    implements DeckPickerImportProvider, DeckPickerPackageImportProvider {
  int importCalls = 0;
  List<int> bytes = [];

  @override
  bool get canImportFiles => true;

  @override
  bool get canImportPackages => true;

  @override
  Future<String> importFile(
    ImportFile file, {
    void Function(ImportProgress progress)? onProgress,
  }) async {
    importCalls++;
    await for (final Uint8List chunk in file.openRead()) {
      bytes.addAll(chunk);
    }
    return 'imported APKG';
  }
}
