/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/database_check_capacity.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

typedef _CapacityMeasurement = ({
  BigInt? collectionBytes,
  BigInt? availableBytes,
  DatabaseCheckCapacitySource source,
});

void main() {
  testWidgets(
    'capacity consent checks only the selected SQLite file',
    (tester) async {
      final previousPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final directory = Directory.systemTemp.createTempSync('anki-db-check-');
      final strings = AppLocalizationsEn();
      final first = ProfileId.defaultId;
      final second = ProfileId('database-check-second');
      String location(ProfileId profile) =>
          '${directory.path}/${profile.value}.anki2';
      late Database database;
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async => location(profile),
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => database = sqlite3.open(path),
        ),
      );
      final collectionBytes = BigInt.from(1024);
      final _CapacityMeasurement enough = (
        collectionBytes: collectionBytes,
        availableBytes: collectionBytes * BigInt.two,
        source: DatabaseCheckCapacitySource.collectionVolume,
      );
      final short = (
        collectionBytes: collectionBytes,
        availableBytes: collectionBytes * BigInt.two - BigInt.one,
        source: DatabaseCheckCapacitySource.collectionVolume,
      );
      const _CapacityMeasurement unknown = (
        collectionBytes: null,
        availableBytes: null,
        source: DatabaseCheckCapacitySource.unknown,
      );
      var measurement = enough;
      var probeCalls = 0;
      Completer<_CapacityMeasurement>? pendingProbe;
      final repository = CollectionDeckPickerRepository(
        runtime,
        databaseCheckCapacityProbe: (capturedRuntime) async {
          expect(capturedRuntime, same(runtime));
          probeCalls++;
          final pending = pendingProbe;
          return pending == null ? measurement : await pending.future;
        },
      );
      addTearDown(() async {
        try {
          await runtime.close();
        } finally {
          SharedPreferencesAsyncPlatform.instance = previousPreferences;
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

      int nextPosition(Database db) {
        final encoded = db
            .select("SELECT val FROM config WHERE key = 'nextPos'")
            .single
            .columnAt(0) as Uint8List;
        return jsonDecode(utf8.decode(encoded)) as int;
      }

      Map<String, List<List<Object?>>> content(Database db) => {
        for (final table in ['notes', 'cards', 'revlog'])
          table: [
            for (final row in db.select('SELECT * FROM $table ORDER BY id'))
              row.values.toList(),
          ],
      };

      Future<void> seed(ProfileId profile, int tag, int wrongPosition) async {
        await open(profile);
        final storage = runtime.storage!;
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final basic = types.firstWhere((type) => type.name == 'Basic');
        final note = models.Note.newNote(
          basic,
          randomU64: () => BigInt.from(tag),
        );
        note.setField(0, 'Fixture question $tag');
        note.setField(1, 'Fixture answer $tag');
        note.prepareForUpdate(basic, normalizeText: false);
        await storage.addNote(note);
        final card = await storage.addCard(
          models.Card.newCard(
            noteId: note.id,
            templateIdx: 0,
            deckId: Int64(1),
            due: 0,
          ),
        );
        database.execute(
          'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
          [card.toInt()],
        );
        database.execute(
          'INSERT INTO revlog VALUES (?,?,-1,3,9,4,2500,100,1)',
          [10000 + tag, card.toInt()],
        );
        // Normalize the disposable fixture before installing the marker so
        // later checks need not repair unrelated card or revlog metadata.
        await storage.checkDatabase(onProgress: (_) {});
        expect(nextPosition(database), 0);
        expect(content(database).values, everyElement(hasLength(1)));
        await runtime.close();

        final db = sqlite3.open(location(profile));
        try {
          db.execute(
            "UPDATE config SET val = ? WHERE key = 'nextPos'",
            [Uint8List.fromList(utf8.encode(jsonEncode(wrongPosition)))],
          );
          expect(nextPosition(db), wrongPosition);
        } finally {
          db.close();
        }
      }

      late Map<String, List<List<Object?>>> firstBefore;
      late Map<String, List<List<Object?>>> secondBefore;
      void expectFile(
        ProfileId profile,
        int marker,
        Map<String, List<List<Object?>>> baseline,
      ) {
        final db = sqlite3.open(location(profile), mode: OpenMode.readOnly);
        try {
          expect(nextPosition(db), marker, reason: profile.value);
          expect(content(db), baseline, reason: profile.value);
        } finally {
          db.close();
        }
      }

      await tester.runAsync(() async {
        await seed(first, 1, 101);
        await seed(second, 2, 202);
        await open(second);
        expect(nextPosition(database), 202);
        secondBefore = content(database);
        await runtime.close();
        await open(first);
        expect(nextPosition(database), 101);
        firstBefore = content(database);
        expect(firstBefore['notes'], isNot(equals(secondBefore['notes'])));
      });

      var selected = first;
      late StateSetter setPickerState;
      Future<void> mountPicker() async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: StatefulBuilder(
              builder: (context, setState) {
                setPickerState = setState;
                return DeckPickerScreen(
                  repository: repository,
                  profileId: selected.value,
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await mountPicker();

      Future<void> openConfirmation() async {
        await tester.tap(find.byTooltip(strings.checkDatabase).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.checkDatabase).last);
        await tester.pumpAndSettle();
        expect(find.text(strings.databaseCheckConfirmation), findsOneWidget);
      }

      await openConfirmation();
      await tester.tap(find.widgetWithText(TextButton, strings.cancel));
      await tester.pumpAndSettle();
      expect(nextPosition(database), 101);
      expectFile(second, 202, secondBefore);

      await openConfirmation();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(strings.databaseCheckConfirmation), findsNothing);
      expect(nextPosition(database), 101);
      expectFile(second, 202, secondBefore);

      // Keep the real confirmation open while changing the runtime behind
      // the same repository and picker; do not route the old action to either
      // file, even when the user taps the stale dialog's positive button.
      await openConfirmation();
      final picker = tester.element(find.byType(DeckPickerScreen));
      await tester.runAsync(() async {
        await runtime.close();
        await open(second);
      });
      setPickerState(() => selected = second);
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(DeckPickerScreen)), same(picker));
      await tester.tap(find.widgetWithText(FilledButton, strings.ok));
      await tester.pumpAndSettle();
      expect(find.text(strings.databaseCheckConfirmation), findsNothing);
      expect(nextPosition(database), 202);
      expectFile(first, 101, firstBefore);

      await tester.runAsync(() async {
        await runtime.close();
        await open(first);
      });
      setPickerState(() => selected = first);
      await tester.pumpAndSettle();
      expect(nextPosition(database), 101);
      expect(probeCalls, 0, reason: 'Do not probe before a valid confirmation.');

      final proceed = find.text('Continue anyway');

      Future<void> confirmAndExpectCapacityWarning() async {
        await openConfirmation();
        await tester.tap(find.widgetWithText(FilledButton, strings.ok));
        await tester.pumpAndSettle();
        expect(proceed, findsOneWidget);
      }

      // One byte short: cancel before either real database is checked.
      measurement = short;
      await confirmAndExpectCapacityWarning();
      await tester.tap(find.widgetWithText(TextButton, strings.cancel));
      await tester.pumpAndSettle();
      expect(nextPosition(database), 101);
      expectFile(second, 202, secondBefore);

      // An unavailable measurement is not the same as enough space.
      measurement = unknown;
      await confirmAndExpectCapacityWarning();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(proceed, findsNothing);
      expect(nextPosition(database), 101);
      expectFile(second, 202, secondBefore);

      // Switch the actual runtime while the measurement is pending. Keep
      // the widget's selected ID unchanged until after the probe completes.
      pendingProbe = Completer<_CapacityMeasurement>();
      await openConfirmation();
      await tester.tap(find.widgetWithText(FilledButton, strings.ok));
      await tester.pumpAndSettle();
      expect(probeCalls, 3);
      await tester.runAsync(() => open(second));
      pendingProbe!.complete(short);
      pendingProbe = null;
      await tester.pumpAndSettle();
      expect(proceed, findsNothing);
      expect(nextPosition(database), 202);
      expectFile(first, 101, firstBefore);

      await tester.runAsync(() => open(first));
      expect(nextPosition(database), 101);

      // Switching while the warning is open invalidates its Continue action.
      measurement = short;
      await confirmAndExpectCapacityWarning();
      await tester.runAsync(() => open(second));
      setPickerState(() => selected = second);
      await tester.pumpAndSettle();
      expect(proceed, findsOneWidget);
      await tester.tap(proceed);
      await tester.pumpAndSettle();
      expect(proceed, findsNothing);
      expect(nextPosition(database), 202);
      expectFile(first, 101, firstBefore);

      // A second click must not start maintenance while the first probe is
      // pending. Leaving the route before it resolves must discard it.
      pendingProbe = Completer<_CapacityMeasurement>();
      await openConfirmation();
      await tester.tap(find.widgetWithText(FilledButton, strings.ok));
      await tester.pumpAndSettle();
      expect(probeCalls, 5);
      await tester.tap(find.byTooltip(strings.checkDatabase).first);
      await tester.pumpAndSettle();
      final retry = find.ancestor(
        of: find.text(strings.checkDatabase).last,
        matching: find.byType(PopupMenuItem<String>),
      );
      expect(retry, findsOneWidget);
      expect(tester.widget<PopupMenuItem<String>>(retry).enabled, isFalse);
      await tester.tap(find.text(strings.checkDatabase).last);
      await tester.pumpAndSettle();
      expect(probeCalls, 5);
      await tester.pumpWidget(const SizedBox.shrink());
      pendingProbe!.complete(short);
      pendingProbe = null;
      await tester.pumpAndSettle();
      expect(proceed, findsNothing);
      expect(nextPosition(database), 202);
      expectFile(first, 101, firstBefore);
      await mountPicker();

      // Exactly twice the file size runs directly, with no second dialog.
      await tester.runAsync(() => open(first));
      setPickerState(() => selected = first);
      await tester.pumpAndSettle();
      measurement = enough;
      await openConfirmation();
      await tester.tap(find.widgetWithText(FilledButton, strings.ok));
      final result = find.textContaining(strings.databaseCheckNextPositionFixed);
      for (var frame = 0; frame < 160 && result.evaluate().isEmpty; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      expect(result, findsOneWidget);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, strings.close));
      await tester.pumpAndSettle();
      expect(proceed, findsNothing);
      expect(nextPosition(database), 0);
      expectFile(second, 202, secondBefore);

      // Consent to an insufficient measurement on the second file. Its
      // distinct marker lets us observe that this path actually checked it.
      await tester.runAsync(() => open(second));
      setPickerState(() => selected = second);
      await tester.pumpAndSettle();
      measurement = short;
      await confirmAndExpectCapacityWarning();
      await tester.tap(proceed);
      for (var frame = 0; frame < 160 && result.evaluate().isEmpty; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      expect(result, findsOneWidget);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, strings.close));
      await tester.pumpAndSettle();
      expect(probeCalls, 7);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await runtime.close();
        expectFile(first, 0, firstBefore);
        expectFile(second, 0, secondBefore);
      });
    },
  );
}
