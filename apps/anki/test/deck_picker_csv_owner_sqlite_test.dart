/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/import_file.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
// The raw verification connection must use the same comparison as storage.
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

final class _DisposableCsvPicker implements ImportFilePicker {
  @override
  Future<ImportFile?> pickImportFile() async => ImportFile.fromBytes(
    name: 'old-owner.csv',
    bytes: utf8.encode(
      '#notetype column:2\n'
      'First old owner,Basic,MUST NOT MODIFY\n'
      'Must not exist,Basic,Different field\n',
    ),
  );
}

void main() {
  testWidgets(
    'approving a stale CSV modal cannot write either actual SQLite profile',
    (tester) async {
      final savedPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final directory = Directory.systemTemp.createTempSync('anki-csv-owner-');
      final strings = AppLocalizationsEn();
      final first = ProfileId.defaultId;
      final second = ProfileId('csv-control-profile');
      String path(ProfileId profile) =>
          '${directory.path}/${profile.value}.anki2';
      late Database active;
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async => path(profile),
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (filename) => active = sqlite3.open(filename),
        ),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      addTearDown(() async {
        try {
          await runtime.close();
        } finally {
          SharedPreferencesAsyncPlatform.instance = savedPreferences;
          directory.deleteSync(recursive: true);
        }
      });
      Future<void> open(ProfileId profile) async {
        await runtime.switchProfile(profile, () async {});
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
        );
        expect(runtime.openProfileId, profile);
      }

      Future<void> seed(ProfileId profile, String marker, int id) async {
        await open(profile);
        final storage = runtime.storage!;
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final basic = types.firstWhere((type) => type.name == 'Basic');
        final note = models.Note.newNote(
          basic,
          randomU64: () => BigInt.from(id),
        );
        note.setField(0, marker);
        note.setField(1, 'Original $marker');
        note.prepareForUpdate(basic, normalizeText: false);
        await storage.addNote(note);
        final card = await storage.addCard(
          models.Card.newCard(
            noteId: note.id,
            templateIdx: 0,
            deckId: Int64.ONE,
            due: 0,
          ),
        );
        // This native test seeds non-empty history; the Web test clicks Good.
        active.execute(
          'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
          [card.toInt()],
        );
        active.execute('INSERT INTO revlog VALUES (?,?,-1,3,9,4,2500,100,1)', [
          10000 + id,
          card.toInt(),
        ]);
        await runtime.close();
      }

      Map<String, List<List<Object?>>> snapshot(ProfileId profile) {
        final reopened = sqlite3.open(path(profile), mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(reopened);
          return {
            for (final clause in [
              'notes ORDER BY id',
              'cards ORDER BY id',
              'revlog ORDER BY id',
              'decks ORDER BY id',
              'graves ORDER BY oid, type',
              'notetypes ORDER BY id',
              'fields ORDER BY ntid, ord',
              'templates ORDER BY ntid, ord',
            ])
              clause: [
                for (final row in reopened.select('SELECT * FROM $clause'))
                  row.values.toList(),
              ],
          };
        } finally {
          reopened.close();
        }
      }

      late Map<String, List<List<Object?>>> beforeFirst;
      late Map<String, List<List<Object?>>> beforeSecond;
      await tester.runAsync(() async {
        await seed(first, 'First old owner', 1);
        await seed(second, 'Second control owner', 2);
        beforeFirst = snapshot(first);
        beforeSecond = snapshot(second);
        expect(beforeFirst['revlog ORDER BY id'], hasLength(1));
        expect(beforeSecond['revlog ORDER BY id'], hasLength(1));
        expect(beforeFirst['notes ORDER BY id'], isNot(beforeSecond['notes ORDER BY id']));
        await open(first);
      });

      var visibleProfile = first;
      late StateSetter updatePicker;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: StatefulBuilder(
            builder: (context, setState) {
              updatePicker = setState;
              return DeckPickerScreen(
                repository: repository,
                profileId: visibleProfile.value,
                importFilePicker: _DisposableCsvPicker(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Import CSV'), findsOneWidget);
      final submit = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Import'),
      );
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
      final deckPicker = tester.element(find.byType(DeckPickerScreen));

      // Preserve the same live modal across a real runtime owner replacement.
      await tester.runAsync(() => open(second));
      updatePicker(() => visibleProfile = second);
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.element(find.byType(DeckPickerScreen)), same(deckPicker));
      expect(find.text('Import CSV'), findsOneWidget);
      final previewRoute = ModalRoute.of(
        tester.element(find.text('Import CSV')),
      )!;
      final progressLabel = find.text(
        strings.importInProgress, skipOffstage: false,
      );
      final progressRoute = ModalRoute.of(tester.element(progressLabel))!;
      expect(progressRoute, isNot(same(previewRoute)));
      expect(progressRoute.isActive, isTrue);
      expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);

      var previewFinished = false;
      var progressFinished = false;
      await tester.runAsync(() async {
        final previewDone = previewRoute.completed.then((_) {
          previewFinished = true;
        });
        final progressDone = progressRoute.completed.then((_) {
          progressFinished = true;
        });
        await tester.tap(submit);
        final elapsed = Stopwatch()..start();
        while ((!previewFinished || !progressFinished) &&
            elapsed.elapsed < const Duration(seconds: 5)) {
          await tester.pump(const Duration(milliseconds: 16));
          await Future<void>.delayed(const Duration(milliseconds: 10));
        }
        expect(previewFinished, isTrue, reason: 'CSV preview did not finish');
        expect(progressFinished, isTrue, reason: 'CSV import did not finish');
        await previewDone;
        await progressDone;
      });
      expect(find.text('Import CSV'), findsNothing);
      expect(progressLabel, findsNothing);
      expect(find.byKey(const ValueKey('deck-picker-add')), findsOneWidget);
      expect(runtime.openProfileId, second);

      await tester.runAsync(() async {
        await runtime.close();
        expect(snapshot(first), beforeFirst, reason: 'stale source file mutated');
        expect(snapshot(second), beforeSecond, reason: 'new active file mutated');
      });
    },
  );
}
