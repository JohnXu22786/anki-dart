/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';
import 'dart:typed_data' as apkg_data show Uint8List;

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/app_services.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_screen.dart'
    show ApkgScheduleDialog, DeckPickerImportProvider, DeckPickerScreen;
import 'package:anki_app/import_file.dart' show ImportFilePicker;
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('an unscheduled SQLite APKG cannot cross a profile switch mid-stream', () async {
    final directory = await Directory.systemTemp.createTemp('anki-apkg-profile-');
    String collectionPath(ProfileId id) =>
        path.join(directory.path, '${id.value}.anki2');

    final runtime = _sqliteApkgRuntime(directory, collectionPath);
    addTearDown(() async {
      await runtime.close();
      await directory.delete(recursive: true);
    });

    Future<void> open(ProfileId id) async {
      await runtime.switchProfile(id, () async {});
      await runtime.openOrCreate(
        id,
        callbacks: (storage) => appCollectionOpenCallbacks(
          storage,
          AppLocalizationsEn(),
        ),
      );
    }

    List<Object?> snapshot(ProfileId id) {
      final db = sqlite3.open(collectionPath(id), mode: OpenMode.readOnly);
      try {
        return [
          for (final table in ['notes', 'cards', 'revlog', 'decks'])
            [for (final row in db.select('SELECT * FROM $table ORDER BY id'))
              row.values.toList()],
        ];
      } finally {
        db.close();
      }
    }

    const source = ProfileId('source');
    const old = ProfileId('initial');
    const next = ProfileId('replacement');
    await open(source);
    final sourceStorage = runtime.storage!;
    final basic = (await sourceStorage.getNotetypesByIds(
      await sourceStorage.getAllNotetypeIds(),
    )).firstWhere((type) => type.name == 'Basic');
    final note = models.Note.newNote(basic, randomU64: () => BigInt.from(11));
    note.setField(0, 'Unscheduled import test');
    note.setField(1, 'No review history');
    note.prepareForUpdate(basic, normalizeText: false);
    await sourceStorage.addNote(note);
    await sourceStorage.addCard(models.Card.newCard(
      noteId: note.id,
      templateIdx: 0,
      deckId: Int64.ONE,
      due: 1,
    ));
    await runtime.close();
    final bytes = ApkgPackageBuilder.build(
      collectionDatabase: await File(collectionPath(source)).readAsBytes(),
      compatibilityDatabase: await File(collectionPath(source)).readAsBytes(),
      legacy: true,
    );

    await open(next);
    await runtime.close();
    final nextBefore = snapshot(next);
    await open(old);
    await runtime.close();
    final oldBefore = snapshot(old);
    await open(old);
    final app = AppServices(
      startup: _UnusedStartup(),
      profiles: _UnusedProfiles(),
      collections: runtime,
    );
    final repo = app.deckPicker as DeckPickerImportProvider;
    final streamStarted = Completer<void>();
    final finishStream = Completer<void>();
    final pending = repo.importFile(ImportFile.fromByteStream(
      name: 'unscheduled.apkg',
      size: bytes.length,
      byteStream: (() async* {
        yield bytes.sublist(0, 1);
        streamStarted.complete();
        await finishStream.future;
        yield bytes.sublist(1);
      })(),
    ));
    final rejected = expectLater(
      pending,
      throwsA(isA<StateError>().having(
        (error) => error.message, 'reason', contains('active collection changed'),
      )),
    );
    await streamStarted.future;
    try {
      await open(next);
      expect(runtime.openProfileId, next);
      expect(identical(app.deckPicker, repo), isTrue);
    } finally {
      finishStream.complete();
    }
    await rejected;
    await runtime.close();
    expect(snapshot(old), oldBefore);
    expect(snapshot(next), nextBefore);

    // The identical package really is importable, and requires no scheduling
    // callback. An invalid fixture could otherwise hide a wrong-profile write.
    await open(next);
    expect(await repo.importFile(ImportFile.fromBytes(
      name: 'unscheduled.apkg',
      bytes: bytes,
    )), contains('Imported 1 new notes'));
    await runtime.close();
    final afterControl = snapshot(next);
    expect(afterControl[0], hasLength(1));
    expect(afterControl[1], hasLength(1));
    expect(afterControl[2], isEmpty);
    expect(snapshot(old), oldBefore);
  });

  testWidgets('local SQLite APKG preserves approved scheduling and history', (
    tester,
  ) async {
    const source = ProfileId('reviewed-source');
    const target = ProfileId('reviewed-target');
    final strings = AppLocalizationsEn();
    Directory? root;
    CollectionRuntime? collections;
    try {
      final directory = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('anki-reviewed-apkg-'),
      ))!;
      root = directory;
      String collectionPath(ProfileId id) =>
          path.join(directory.path, '${id.value}.anki2');
      final runtime = _sqliteApkgRuntime(directory, collectionPath);
      collections = runtime;

      Future<void> open(ProfileId id) async {
        await runtime.switchProfile(id, () async {});
        await runtime.openOrCreate(
          id,
          callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
        );
      }

      final bytes = (await tester.runAsync(() async {
        await open(source);
        final storage = runtime.storage!;
        final basic = (await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        )).firstWhere((type) => type.name == 'Basic');
        final note = models.Note.newNote(
          basic,
          randomU64: () => BigInt.from(13),
        );
        note.setField(0, 'Local reviewed APKG question');
        note.setField(1, 'Local reviewed APKG answer');
        note.prepareForUpdate(basic, normalizeText: false);
        await storage.addNote(note);
        await storage.addCard(
          models.Card.newCard(
            noteId: note.id,
            templateIdx: 0,
            deckId: Int64.ONE,
            due: 1,
          ),
        );
        await runtime.close();
        final reviewed = sqlite3.open(collectionPath(source));
        try {
          final id = reviewed.select('SELECT id FROM cards').single['id'];
          reviewed.execute(
            'UPDATE cards SET type=2,queue=2,due=7,ivl=7,factor=2500,reps=1 '
            'WHERE id=?',
            [id],
          );
          reviewed.execute(
            'INSERT INTO revlog(id,cid,usn,ease,ivl,lastIvl,factor,time,type) '
            'VALUES(1700000000000,?,-1,3,7,3,2500,1000,1)',
            [id],
          );
        } finally {
          reviewed.close();
        }
        final database = await File(collectionPath(source)).readAsBytes();
        final package = ApkgPackageBuilder.build(
          collectionDatabase: database,
          compatibilityDatabase: database,
          legacy: true,
        );
        await open(target);
        return package;
      }))!;

      final app = AppServices(
        startup: _UnusedStartup(),
        profiles: _UnusedProfiles(),
        collections: runtime,
      );
      final picker = _ReviewedApkgPicker(bytes);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DeckPickerScreen(
            repository: app.deckPicker,
            profileId: target.value,
            importFilePicker: picker,
          ),
        ),
      );
      final add = find.byKey(const ValueKey('deck-picker-add')).hitTestable();
      await _pumpApkgUntil(tester, () => add.evaluate().isNotEmpty);
      await tester.tap(add);
      final importAction = find.text(strings.importDeck).hitTestable();
      await _pumpApkgUntil(tester, () => importAction.evaluate().isNotEmpty);
      await tester.tap(importAction);

      final prompt = find.byType(ApkgScheduleDialog);
      await _pumpApkgUntil(tester, () => prompt.evaluate().isNotEmpty);
      expect(
        find.text(strings.importInProgress, skipOffstage: false),
        findsOneWidget,
      );
      final presented = tester.widget<ApkgScheduleDialog>(prompt);
      expect(
        [presented.cards, presented.reviews, presented.duplicates],
        [1, 1, 0],
      );
      final check = find.descendant(
        of: prompt,
        matching: find.byType(CheckboxListTile),
      );
      final approve = find.descendant(
        of: prompt,
        matching: find.widgetWithText(FilledButton, strings.importDeck),
      );
      expect(tester.widget<CheckboxListTile>(check).value, isFalse);
      expect(tester.widget<FilledButton>(approve).onPressed, isNull);
      await tester.tap(check);
      await tester.pump();
      expect(tester.widget<CheckboxListTile>(check).value, isTrue);
      await tester.tap(approve);
      final complete = find.textContaining('Imported 1 new notes');
      await _pumpApkgUntil(tester, () => complete.evaluate().isNotEmpty);
      expect(find.text(strings.importFailed), findsNothing);
      expect(find.text(strings.importInProgress), findsNothing);
      expect(prompt, findsNothing);
      expect([picker.picks, picker.reads], [1, 1]);

      await tester.pumpWidget(const SizedBox.shrink());
      final evidence = await tester.runAsync(() async {
        await runtime.close();
        final db = sqlite3.open(collectionPath(target), mode: OpenMode.readOnly);
        try {
          return (
            db.select('SELECT flds FROM notes').single['flds'],
            db
                .select('SELECT type,queue,ivl,reps FROM cards')
                .single
                .values
                .toList(),
            db.select(
              'SELECT r.ease,r.ivl,r.lastIvl,r.factor,r.time,r.type '
              'FROM revlog r JOIN cards c ON c.id=r.cid',
            ).single.values.toList(),
          );
        } finally {
          db.close();
        }
      });
      expect(
        evidence?.$1,
        'Local reviewed APKG question\u001fLocal reviewed APKG answer',
      );
      expect(evidence?.$2, [2, 2, 7, 1]);
      expect(evidence?.$3, [3, 7, 3, 2500, 1000, 1]);
      expect(tester.takeException(), isNull);
      debugPrint('acceptance: local SQLite APKG scheduling consent persisted');
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await collections?.close();
        await root?.delete(recursive: true);
      });
    }
  });
}

CollectionRuntime _sqliteApkgRuntime(
  Directory directory,
  String Function(ProfileId) collectionPath,
) => CollectionRuntime(
  locationForProfile: (id) async => collectionPath(id),
  createDriver: () async => CollectionSqliteDriver(
    openDatabase: (location) => sqlite3.open(location),
    readOnlySnapshot: <T>(bytes, read) async {
      final staging = await directory.createTemp('read-only-');
      try {
        final file = File(path.join(staging.path, 'import.anki2'));
        await file.writeAsBytes(bytes, flush: true);
        final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
        try {
          return await read(db);
        } finally {
          db.close();
        }
      } finally {
        await staging.delete(recursive: true);
      }
    },
  ),
);

final class _ReviewedApkgPicker implements ImportFilePicker {
  _ReviewedApkgPicker(this.bytes);

  final apkg_data.Uint8List bytes;
  int picks = 0;
  int reads = 0;

  @override
  Future<ImportFile?> pickImportFile() async {
    picks++;
    return ImportFile.fromByteStream(
      name: 'reviewed.apkg',
      size: bytes.length,
      byteStream: _read(),
    );
  }

  Stream<apkg_data.Uint8List> _read() async* {
    reads++;
    yield bytes;
  }
}

Future<void> _pumpApkgUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 120 && !done(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'Local APKG import UI did not settle.');
}

final class _UnusedStartup implements StartupService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _UnusedProfiles implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
