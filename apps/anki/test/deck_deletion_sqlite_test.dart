/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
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
  testWidgets('delete deck, undo and redo agree with a reopened SQLite file', (
    tester,
  ) async {
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previousPreferences);
    final strings = AppLocalizationsEn();

    late Directory directory;
    late CollectionRuntime runtime;
    late CollectionDeckPickerRepository repository;
    late Database database;
    late File media;
    late int parentId, childId, unrelatedId, unrelatedCardId, unrelatedNoteId;
    final mediaBytes = [3, 8, 4, 12];

    Future<void> open() async {
      runtime = CollectionRuntime(
        locationForProfile: (_) async => '${directory.path}/collection.anki2',
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => database = sqlite3.open(path),
        ),
      );
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
      );
      repository = CollectionDeckPickerRepository(runtime);
    }

    Future<void> settle() async {
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 8),
      );
    }

    Widget picker() => MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: DeckPickerScreen(repository: repository, profileId: 'sqlite-v13'),
    );

    List<List<Object?>> rows(String table) => [
      for (final row in database.select('SELECT * FROM $table ORDER BY 1'))
        row.values.toList(),
    ];
    Map<String, List<List<Object?>>> state() => {
      for (final table in ['decks', 'cards', 'notes', 'revlog', 'graves'])
        table: rows(table),
    };

    await tester.runAsync(() async {
      directory = await Directory.systemTemp.createTemp('anki-deck-delete-');
      await open();
      addTearDown(() async {
        await runtime.close();
        await directory.delete(recursive: true);
      });
      media = File('${directory.path}/collection.media/fixture.png');
      await media.parent.create();
      await media.writeAsBytes(mediaBytes);
    });

    await tester.pumpWidget(picker());
    await settle();

    Future<void> createThroughPicker(String name) async {
      await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
      await settle();
      await tester.tap(find.text(strings.createDeck));
      await settle();
      await tester.enterText(find.byKey(const ValueKey('deck-name')), name);
      await tester.tap(find.widgetWithText(FilledButton, 'Create'));
      await settle();
    }

    await createThroughPicker('Parent');
    await createThroughPicker('Parent::Child');
    await createThroughPicker('Unrelated');

    late Map<String, List<List<Object?>>> before;
    late int startUndoGeneration;
    await tester.runAsync(() async {
      final all = await repository.loadDecks();
      parentId = all.singleWhere((deck) => deck.name == 'Parent').id;
      childId = all
          .singleWhere((deck) => deck.id == parentId)
          .children
          .singleWhere((deck) => deck.name == 'Parent::Child')
          .id;
      unrelatedId = all.singleWhere((deck) => deck.name == 'Unrelated').id;
      final storage = runtime.storage!;
      final types = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final type = types.firstWhere((t) => t.name == 'Basic');
      for (final (i, did) in [parentId, childId, unrelatedId].indexed) {
        final note = models.Note.newNote(type, randomU64: () => BigInt.from(i+1));
        note.setField(0, 'Question $i <img src="fixture.png">');
        note.setField(1, 'Answer $i');
        note.prepareForUpdate(type, normalizeText: false);
        await storage.addNote(note);
        final id = await storage.addCard(models.Card.newCard(
          noteId: note.id, templateIdx: 0, deckId: Int64(did), due: 0,
        ));
        database.execute(
          'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
          [id.toInt()],
        );
        database.execute(
          'INSERT INTO revlog VALUES (?,?,-1,3,9,4,2500,100,1)',
          [1000 + i, id.toInt()],
        );
        if (did == unrelatedId) {
          unrelatedCardId = id.toInt();
          unrelatedNoteId = note.id.toInt();
        }
      }
      before = state();
      startUndoGeneration = repository.collectionUndoGeneration;
    });

    // Remount to re-read scheduling counts after fixture creation.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(picker());
    await settle();

    Finder row(int id) => find.byKey(ValueKey('deck-row-$id'));
    Future<void> openDeletionConfirmation() async {
      await tester.tap(find.byTooltip(strings.deckActions('Parent')));
      await settle();
      final delete = find.text(strings.deleteDeck);
      if (delete.hitTestable().evaluate().isEmpty) {
        await tester.drag(find.byType(ListView).last, const Offset(0, -500));
        await settle();
      }
      await tester.tap(delete);
      await settle();
      expect(find.byKey(const ValueKey('confirm-delete-deck')), findsOneWidget);
      expect(find.text(strings.deckDeletionSubdeckCount(1)), findsOneWidget);
    }

    void expectRemoved() {
      expect(row(parentId), findsNothing);
      expect(row(childId), findsNothing);
      expect(row(unrelatedId), findsOneWidget);
      expect(
        database.select('SELECT id FROM cards ORDER BY id').map((r) => r['id']),
        [unrelatedCardId],
      );
      expect(
        database.select('SELECT id FROM notes ORDER BY id').map((r) => r['id']),
        [unrelatedNoteId],
      );
      expect(
        database.select('SELECT cid FROM revlog ORDER BY id').map((r) => r['cid']),
        [unrelatedCardId],
      );
    }

    expect(row(parentId), findsOneWidget);
    expect(row(childId), findsOneWidget);
    expect(row(unrelatedId), findsOneWidget);
    final currentReviewLabel = find.bySemanticsLabel('${strings.reviewCards}: 1');
    final semantics = tester.ensureSemantics();
    addTearDown(semantics.dispose);
    expect(
      find.descendant(of: row(childId), matching: currentReviewLabel),
      findsOneWidget,
    );

    await openDeletionConfirmation();
    expect(state(), before);
    await tester.tap(find.text(strings.cancel));
    await settle();
    expect(state(), before);
    expect(repository.collectionUndoGeneration, startUndoGeneration);

    await openDeletionConfirmation();
    await tester.tap(find.byKey(const ValueKey('confirm-delete-deck')));
    await settle();
    expectRemoved();

    await tester.tap(find.widgetWithText(
      SnackBarAction,
      strings.collectionOperationUndo(strings.collectionUndoLabelDeleteDeck),
    ));
    await settle();
    expect(row(parentId), findsOneWidget);
    expect(row(childId), findsOneWidget);
    expect(
      find.descendant(of: row(childId), matching: currentReviewLabel),
      findsOneWidget,
    );
    expect(rows('cards'), before['cards']);
    expect(rows('notes'), before['notes']);
    expect(rows('revlog'), before['revlog']);
    expect(rows('graves'), before['graves']);

    await tester.tap(find.widgetWithText(
      SnackBarAction,
      strings.collectionOperationRedo(strings.collectionUndoLabelDeleteDeck),
    ));
    await settle();
    expectRemoved();
    final redone = state();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.runAsync(() async {
      await runtime.close();
      await open();
      expect(state(), redone);
      expect(await media.readAsBytes(), mediaBytes);
    });
    await tester.pumpWidget(picker());
    await settle();
    expectRemoved();
    expect(tester.takeException(), isNull);
  });
}
