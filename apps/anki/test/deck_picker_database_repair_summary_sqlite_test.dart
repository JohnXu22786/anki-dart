/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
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

void main() {
  testWidgets('Check Database reports and persists exact repair counts', (
    tester,
  ) async {
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final directory = Directory.systemTemp.createTempSync('anki-repair-count-');
    final profile = ProfileId.defaultId;
    final path = '${directory.path}/${profile.value}.anki2';
    final strings = AppLocalizationsEn();
    late Database database;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => path,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (databasePath) => database = sqlite3.open(databasePath),
      ),
    );
    final repository = CollectionDeckPickerRepository(
      runtime,
      databaseCheckCapacityProbe: (_) async => (
        collectionBytes: BigInt.from(1024),
        availableBytes: BigInt.from(4096),
        source: DatabaseCheckCapacitySource.collectionVolume,
      ),
    );
    addTearDown(() async {
      try {
        await runtime.close();
      } finally {
        SharedPreferencesAsyncPlatform.instance = previousPreferences;
        directory.deleteSync(recursive: true);
      }
    });

    Future<void> open() async {
      await runtime.switchProfile(profile, () async {});
      await runtime.openOrCreate(
        profile,
        callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
      );
      expect(runtime.openProfileId, profile);
    }

    Future<int> addCardFor(String front, int idSeed) async {
      final storage = runtime.storage!;
      final types = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final basic = types.firstWhere((type) => type.name == 'Basic');
      final note = models.Note.newNote(
        basic,
        randomU64: () => BigInt.from(idSeed),
      );
      note.setField(0, front);
      note.setField(1, 'Answer $front');
      note.prepareForUpdate(basic, normalizeText: false);
      await storage.addNote(note);
      final cardId = await storage.addCard(
        models.Card.newCard(
          noteId: note.id,
          templateIdx: 0,
          deckId: Int64(1),
          due: 0,
        ),
      );
      // addCard returns CardId (Int64), not a Card model.
      return cardId.toInt();
    }

    Map<String, Object?> cardRow(Database db, int id) =>
        Map<String, Object?>.from(
          db.select('SELECT * FROM cards WHERE id = ?', [id]).single,
        );

    int nextPosition(Database db) {
      final encoded = db
          .select("SELECT val FROM config WHERE key = 'nextPos'")
          .single
          .columnAt(0) as Uint8List;
      return jsonDecode(utf8.decode(encoded)) as int;
    }

    List<List<Object?>> rows(Database db, String table, String orderBy) => [
      for (final row in db.select('SELECT * FROM "$table" ORDER BY $orderBy'))
        row.values.toList(),
    ];

    Map<String, List<List<Object?>>> stableRows(Database db) => {
      'notes': rows(db, 'notes', 'id'),
      'revlog': rows(db, 'revlog', 'id'),
      'graves': rows(db, 'graves', 'oid, type'),
    };

    Map<String, Object?> without(Map<String, Object?> row, Set<String> keys) =>
        Map.fromEntries(row.entries.where((entry) => !keys.contains(entry.key)));

    late int newId;
    late int invalidIntervalId;
    late int controlId;
    late Map<String, Object?> newBefore;
    late Map<String, Object?> intervalBefore;
    late Map<String, Object?> controlBefore;
    late Map<String, List<List<Object?>>> unchangedBefore;
    late int nextPositionBefore;
    late Map<String, Object?> firstNewAfter;
    late Map<String, Object?> firstIntervalAfter;
    late Map<String, Object?> firstControlAfter;

    await tester.runAsync(() async {
      await open();
      newId = await addCardFor('New target', 101);
      invalidIntervalId = await addCardFor('Interval target', 102);
      controlId = await addCardFor('Untouched control', 103);

      for (final fixtureId in [invalidIntervalId, controlId]) {
        database.execute(
          'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
          [fixtureId],
        );
      }
      // Stable small IDs avoid coupling revlog validity to wall-clock time or
      // the timestamp-based card IDs allocated by Core.
      database.execute(
        'INSERT INTO revlog VALUES (20102,?,-1,3,9,4,2500,100,1)',
        [invalidIntervalId],
      );
      database.execute(
        'INSERT INTO revlog VALUES (20103,?,-1,3,9,4,2500,100,1)',
        [controlId],
      );
      expect(
        database.select('SELECT type, queue FROM cards WHERE id=?', [newId])
            .single.values.toList(),
        [0, 0],
      );

      await runtime.storage!.checkDatabase(onProgress: (_) {});
      expect(nextPosition(database), 1);
      await runtime.close();
      final seed = sqlite3.open(path);
      try {
        seed.execute('UPDATE cards SET due=? WHERE id=?', [2000007, newId]);
        seed.execute('UPDATE cards SET ivl=-1 WHERE id=?', [invalidIntervalId]);
        expect(
          seed.select('SELECT due FROM cards WHERE id=?', [newId])
              .single.columnAt(0),
          2000007,
        );
        expect(
          seed.select('SELECT ivl FROM cards WHERE id=?', [invalidIntervalId])
              .single.columnAt(0),
          -1,
        );
        newBefore = cardRow(seed, newId);
        intervalBefore = cardRow(seed, invalidIntervalId);
        controlBefore = cardRow(seed, controlId);
        unchangedBefore = stableRows(seed);
        nextPositionBefore = nextPosition(seed);
        expect(nextPositionBefore, 1);
      } finally {
        seed.close();
      }
      await open();
    });

    Future<void> mountPicker() async {
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: DeckPickerScreen(repository: repository, profileId: profile.value),
      ));
      await tester.pumpAndSettle();
    }

    Future<void> openAndConfirm() async {
      await tester.tap(find.byTooltip(strings.checkDatabase).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.checkDatabase).last);
      await tester.pumpAndSettle();
      expect(find.text(strings.databaseCheckConfirmation), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, strings.ok));
    }

    Future<List<String>> waitForResultLines(List<String> expected) async {
      List<String>? resultLines;
      for (var frame = 0; frame < 160; frame++) {
        for (final element in find.byType(AlertDialog).evaluate()) {
          final dialog = element.widget as AlertDialog;
          final title = dialog.title;
          final content = dialog.content;
          final hasEnabledClose = dialog.actions?.any(
                (action) =>
                    action is TextButton &&
                    action.onPressed != null &&
                    action.child is Text &&
                    (action.child as Text).data == strings.close,
              ) ??
              false;
          if (title is! Text ||
              title.data != strings.checkDatabase ||
              content is! SingleChildScrollView ||
              content.child is! Text ||
              !hasEnabledClose) {
            continue;
          }
          final lines = (content.child as Text).data?.split('\n');
          if (lines != null && expected.every(lines.contains)) {
            resultLines = lines;
            break;
          }
        }
        if (resultLines != null) break;
        await tester.pump(const Duration(milliseconds: 50));
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      expect(
        resultLines,
        isNotNull,
        reason: 'database result dialog did not show $expected',
      );
      return resultLines!;
    }

    Future<void> dismissResult() async {
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, strings.close));
      await tester.pumpAndSettle();
    }

    await mountPicker();
    await openAndConfirm();
    final firstExpectedLines = [
      strings.databaseCheckNewCardsFixed(1),
      strings.databaseCheckCardPropertiesFixed(1),
      strings.databaseCheckNextPositionFixed,
    ];
    final firstLines = await waitForResultLines(firstExpectedLines);
    expect(firstLines, firstExpectedLines, reason: 'each actual repair count must appear exactly once');
    await dismissResult();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await runtime.close();
      final reopened = sqlite3.open(path, mode: OpenMode.readOnly);
      try {
        final newAfter = cardRow(reopened, newId);
        final intervalAfter = cardRow(reopened, invalidIntervalId);
        expect(newAfter['type'], 0);
        expect(newAfter['queue'], 0);
        expect(newAfter['due'], 1000007);
        expect(intervalAfter['type'], 2);
        expect(intervalAfter['queue'], 2);
        expect(intervalAfter['ivl'], 0);
        expect(without(newAfter, {'due', 'mod', 'usn'}),
            without(newBefore, {'due', 'mod', 'usn'}));
        expect(without(intervalAfter, {'ivl', 'mod', 'usn'}),
            without(intervalBefore, {'ivl', 'mod', 'usn'}));
        firstNewAfter = cardRow(reopened, newId);
        firstIntervalAfter = cardRow(reopened, invalidIntervalId);
        firstControlAfter = cardRow(reopened, controlId);
        expect(firstNewAfter['type'], 0);
        expect(firstNewAfter['queue'], 0);
        expect(firstNewAfter['due'], 1000007);
        expect(firstIntervalAfter['ivl'], 0);
        expect(nextPosition(reopened), 1000008);
        expect(firstControlAfter, controlBefore);
        expect(stableRows(reopened), unchangedBefore);
        expect(
          reopened.select('SELECT id, cid FROM revlog ORDER BY id')
              .map((row) => row.values.toList())
              .toList(),
          [[20102, invalidIntervalId], [20103, controlId]],
        );
      } finally {
        reopened.close();
      }
      await open();
    });

    await mountPicker();
    await openAndConfirm();
    final repeatedLines = await waitForResultLines([
      strings.databaseCheckRebuilt,
    ]);
    expect(repeatedLines, [strings.databaseCheckRebuilt]);
    expect(
      repeatedLines.where((line) => line == strings.databaseCheckNewCardsFixed(1)),
      isEmpty,
    );
    expect(
      repeatedLines.where((line) => line == strings.databaseCheckCardPropertiesFixed(1)),
      isEmpty,
    );
    await dismissResult();
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await runtime.close();
      final reopened = sqlite3.open(path, mode: OpenMode.readOnly);
      try {
        final newAfter = cardRow(reopened, newId);
        final intervalAfter = cardRow(reopened, invalidIntervalId);
        expect(newAfter, firstNewAfter);
        expect(intervalAfter, firstIntervalAfter);
        expect(nextPosition(reopened), 1000008);
        expect(cardRow(reopened, controlId), firstControlAfter);
        expect(stableRows(reopened), unchangedBefore);
        expect(
          reopened.select('SELECT id, cid FROM revlog ORDER BY id')
              .map((row) => row.values.toList())
              .toList(),
          [[20102, invalidIntervalId], [20103, controlId]],
        );
      } finally {
        reopened.close();
      }
    });
  });
}
