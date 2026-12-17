/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';

import 'package:anki_app/deck_picker_screen.dart'
    show DeckPickerImportProvider, DeckPickerPackageImportProvider;
import 'package:anki_app/import_file.dart';
import 'package:anki_app/shared_decks.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show ApkgImportCancelled;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cancel and wrong file types never call the importer', () async {
    final importer = _FakeImportProvider();
    expect(
      await importHandedOffSharedDeck(
        filePicker: const _FakeImportFilePicker(null),
        importer: importer,
      ),
      isNull,
    );
    for (final name in ['wrong.colpkg', 'wrong.csv']) {
      await expectLater(
        importHandedOffSharedDeck(
          filePicker: _FakeImportFilePicker(
            ImportFile.fromBytes(name: name, bytes: [1]),
          ),
          importer: importer,
        ),
        throwsUnsupportedError,
      );
    }
    expect(importer.importCalls, 0);
  });

  testWidgets(
    'busy picker ignores repeated taps and allows retry after cancellation',
    (tester) async {
      final picker = _PendingPicker();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          home: SharedDecksScreen(
            importer: _FakeImportProvider(),
            importFilePicker: picker,
            onImported: () => fail('cancelled'),
          ),
        ),
      );
      final button = find.byIcon(Icons.file_open);
      await tester.tap(button);
      await tester.tap(button);
      expect(picker.calls, 1);
      picker.selection.complete(null);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(picker.calls, 2);
    },
  );

  test('unknown stream sizes work and invalid declared sizes fail', () async {
    Future<String?> read(int? size) => importHandedOffSharedDeck(
      filePicker: _FakeImportFilePicker(
        ImportFile.fromByteStream(
          name: 'deck.apkg',
          size: size,
          byteStream: Stream.value(Uint8List(2)),
        ),
      ),
      importer: _FakeImportProvider(),
      confirmScheduling: (_, _, _) async => true,
    );
    expect(await read(null), 'imported APKG');
    await expectLater(read(1), throwsArgumentError);
  });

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
      var schedulingPrompted = false;
      final result = await importHandedOffSharedDeck(
        filePicker: _FakeImportFilePicker(
          ImportFile.fromBytes(name: 'shared.apkg', bytes: [1, 2, 3]),
        ),
        importer: importer,
        confirmScheduling: (cards, reviews, duplicates) async {
          schedulingPrompted = true;
          expect((cards, reviews, duplicates), (2, 3, 1));
          return true;
        },
      );
      expect(result, 'imported APKG');
      expect(importer.importCalls, 1);
      expect(importer.bytes, [1, 2, 3]);
      expect(importer.confirmSchedulingAttached, isTrue);
      expect(schedulingPrompted, isTrue);
    },
  );

  test(
    'cancelling scheduling confirmation returns no import summary',
    () async {
      final importer = _FakeImportProvider();
      final result = await importHandedOffSharedDeck(
        filePicker: _FakeImportFilePicker(
          ImportFile.fromBytes(name: 'shared.apkg', bytes: [1]),
        ),
        importer: importer,
        confirmScheduling: (_, _, _) async => false,
      );
      expect(result, isNull);
      expect(importer.importCalls, 1);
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
  bool confirmSchedulingAttached = false;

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
    confirmSchedulingAttached = file.confirmScheduling != null;
    if (file.confirmScheduling != null &&
        !await file.confirmScheduling!(2, 3, 1)) {
      throw const ApkgImportCancelled();
    }
    await for (final Uint8List chunk in file.openRead()) {
      bytes.addAll(chunk);
    }
    return 'imported APKG';
  }
}

final class _PendingPicker implements ImportFilePicker {
  final selection = Completer<ImportFile?>();
  int calls = 0;
  @override
  Future<ImportFile?> pickImportFile() {
    calls++;
    return selection.future;
  }
}
