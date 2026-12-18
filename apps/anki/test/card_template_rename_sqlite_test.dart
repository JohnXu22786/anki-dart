/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  testWidgets('rename through the editor survives reopening a real SQLite collection', (
    tester,
  ) async {
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previousPreferences);

    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    late Directory directory;
    late CollectionRuntime runtime;
    late Database database;
    late Int64 notetypeId;
    late List<String> originalTemplateNames;
    late List<Object?> originalCards;
    late List<Object?> originalHistory;
    final newName = 'Independent review template ${List.filled(6, 'long').join(' ')}';

    Future<void> open() async {
      runtime = CollectionRuntime(
        locationForProfile: (_) async => '${directory.path}/collection.anki2',
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => database = sqlite3.open(path),
        ),
      );
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
    }

    List<Object?> rows(String table) => [
      for (final row in database.select('SELECT * FROM $table ORDER BY id'))
        row.values.toList(),
    ];

    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('anki-template-rename-');
      addTearDown(() async {
        await runtime.close();
        await directory.delete(recursive: true);
      });
      await open();
      final storage = runtime.storage!;
      final types = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final type = types.firstWhere((t) => t.name == 'Basic (and reversed card)');
      notetypeId = type.id.value;
      originalTemplateNames = type.templates.map((t) => t.name).toList();
      expect(originalTemplateNames, hasLength(2));
      for (var i = 0; i < 2; i++) {
        final note = models.Note.newNote(type, randomU64: () => BigInt.from(i + 1));
        note.setField(0, 'Question $i');
        note.setField(1, 'Answer $i');
        note.prepareForUpdate(type, normalizeText: false);
        await storage.addNote(note);
        for (var ord = 0; ord < 2; ord++) {
          final cardId = await storage.addCard(models.Card.newCard(
            noteId: note.id, templateIdx: ord, deckId: Int64.ONE, due: 50 + ord,
          ));
          database.execute(
            'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
            [cardId.toInt()],
          );
          database.execute(
            'INSERT INTO revlog VALUES (?,?,-1,3,9,4,2500,100,1)',
            [1000 + i * 2 + ord, cardId.toInt()],
          );
        }
      }
      originalCards = rows('cards');
      originalHistory = rows('revlog');
      expect(originalCards, hasLength(4));
      expect(originalHistory, hasLength(4));
    });

    Widget editor() => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: CardTemplateEditorScreen(
        port: CollectionCardBrowserController(runtime),
        notetypeId: notetypeId,
      ),
    );

    Future<void> settle() => tester.pumpAndSettle(
      const Duration(milliseconds: 50),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 8),
    );

    await tester.pumpWidget(editor());
    await settle();
    final rename = find.byKey(const Key('card-template-rename'));
    await tester.ensureVisible(rename);
    await tester.tap(rename);
    await settle();
    final input = find.byKey(const Key('card-template-rename-name'));
    await tester.enterText(input, '  $newName  ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle();
    expect(input, findsNothing);
    expect(find.text(newName), findsWidgets);

    await tester.tap(find.byKey(const Key('card-template-save')));
    await settle();
    expect(find.byKey(const Key('card-template-save-error')), findsNothing);
    expect(find.byKey(const Key('card-template-saved-message')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await runtime.close();
      await open();
      final loaded = await CollectionCardBrowserController(runtime)
          .loadNotetypeTemplates(notetypeId);
      expect(loaded.templates.map((t) => t.name), [newName, originalTemplateNames[1]]);
      expect(loaded.templates.map((t) => t.sourceOrdinal), [0, 1]);
      expect(rows('cards'), originalCards);
      expect(rows('revlog'), originalHistory);
    });

    await tester.pumpWidget(editor());
    await settle();
    expect(find.text(newName), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
