/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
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
import 'package:flutter/gestures.dart' show kSecondaryMouseButton, PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory directory;
  CollectionRuntime? runtimeForCleanup;
  var retainUnsettledExpansionFixture = false;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('anki-deck-delete-');
    runtimeForCleanup = null;
    retainUnsettledExpansionFixture = false;
  });

  tearDown(() async {
    // Close SQLite before removing this test's isolated collection directory.
    // The first test can retain its fixture after a bounded failed close.
    if (retainUnsettledExpansionFixture) return;
    await runtimeForCleanup?.close();
    directory.deleteSync(recursive: true);
  });

  testWidgets('delete deck, undo and redo agree with a reopened SQLite file', (
    tester,
  ) async {
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previousPreferences);
    final strings = AppLocalizationsEn();

    late CollectionRuntime runtime;
    late CollectionDeckPickerRepository repository;
    late Database database;
    late File media;
    late int parentId, childId, unrelatedId, unrelatedCardId, unrelatedNoteId;
    final expectedNewGraves = <List<int>>[];
    final undoTrace = <String>[];
    final mediaBytes = [3, 8, 4, 12];

    Future<void> open() async {
      runtime = CollectionRuntime(
        locationForProfile: (_) async => '${directory.path}/collection.anki2',
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => database = sqlite3.open(path),
        ),
      );
      runtimeForCleanup = runtime;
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
      home: DeckPickerScreen(
        repository: repository,
        profileId: ProfileId.defaultId.toString(),
        debugOnDeckDeletionUndo: undoTrace.add,
      ),
    );

    List<List<Object?>> rows(String table) => [
      for (final row in database.select(
        "SELECT * FROM $table ORDER BY ${table == 'graves' ? 'oid, type, usn' : '1'}",
      ))
        row.values.toList(),
    ];
    Map<String, List<List<Object?>>> state() => {
      for (final table in ['decks', 'cards', 'notes', 'revlog', 'graves'])
        table: rows(table),
    };

    await tester.runAsync(() async {
      await open();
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
        final noteSqlId = BigInt.parse(note.id.toString());
        final legacyFlags = 11 + i;
        final legacyData = 'opaque legacy note data $i';
        database.execute(
          'UPDATE notes SET flags = ?, data = ? WHERE id = ?',
          [legacyFlags, legacyData, noteSqlId],
        );
        final storedMetadata = database.select(
          'SELECT flags, data FROM notes WHERE id = ?',
          [noteSqlId],
        ).single;
        expect(storedMetadata.values.toList(), [legacyFlags, legacyData]);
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
        } else {
          expectedNewGraves.addAll([
            [id.toInt(), 0],
            [note.id.toInt(), 1],
            [did, 2],
          ]);
        }
      }
    });

    // Remount to re-read scheduling counts after fixture creation.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(picker());
    await settle();

    Finder row(int id) => find.byKey(ValueKey('deck-row-$id'));
    // The persisted parent can be collapsed after creating a nested deck.
    // Expand it through the real picker before recording the deletion baseline.
    try {
      final storage = runtime.storage!;
      bool Function()? owner;
      for (var frame = 0; frame < 160 && owner == null; frame++) {
        owner = repository.captureCompactToolbarOwner(ProfileId.defaultId.value);
        if (owner == null) {
          await tester.pump(const Duration(milliseconds: 50));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        }
      }
      expect(owner, isNotNull, reason: 'actual default SQLite owner must be ready');
      bool currentOwner() =>
          identical(runtime.storage, storage) &&
          runtime.isOpenFor(ProfileId.defaultId) &&
          owner?.call() == true;
      bool storedCollapsed() {
        expect(currentOwner(), isTrue);
        final deck = storage.decks.getDeck(Int64(parentId));
        if (deck == null) throw StateError('Actual parent deck $parentId missing');
        expect(deck.id, Int64(parentId));
        return deck.common.studyCollapsed;
      }

      Finder collapseControl(bool collapsed) => find.byWidgetPredicate(
        (widget) => widget is IconButton &&
            widget.tooltip == (collapsed
                ? strings.expandDeck('Parent')
                : strings.collapseDeck('Parent')),
      );
      bool actualReady(bool collapsed) {
        final control = collapseControl(collapsed);
        return currentOwner() &&
            control.evaluate().length == 1 &&
            control.hitTestable().evaluate().length == 1 &&
            tester.widget<IconButton>(control).onPressed != null &&
            ModalRoute.of(tester.element(control))?.isCurrent == true &&
            collapseControl(!collapsed).evaluate().isEmpty &&
            find.byType(CircularProgressIndicator).evaluate().isEmpty;
      }

      final initiallyCollapsed = storedCollapsed();
      String expansionDiagnostic() =>
          'initial=$initiallyCollapsed currentOwner=${currentOwner()} '
          'stored=${currentOwner() ? storedCollapsed() : null} '
          'expand=${collapseControl(true).evaluate().length} '
          'collapse=${collapseControl(false).evaluate().length} '
          'child=${row(childId).evaluate().length} '
          'loader=${find.byType(CircularProgressIndicator).evaluate().length} '
          'error=${find.text(strings.deckActionFailed).evaluate().length}';
      Future<void> waitExpansion(bool Function() reached, String stage) async {
        for (var frame = 0; frame < 160 && !reached(); frame++) {
          await tester.pump(const Duration(milliseconds: 50));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        }
        expect(reached(), isTrue, reason: '$stage: ${expansionDiagnostic()}');
      }

      await waitExpansion(
        () => actualReady(initiallyCollapsed),
        'actual parent control before expansion',
      );
      if (initiallyCollapsed) {
        await tester.tap(collapseControl(true).hitTestable());
      }
      await waitExpansion(
        () => currentOwner() && !storedCollapsed() &&
            actualReady(false) && row(childId).evaluate().length == 1,
        'actual persisted expansion and child visible after refresh',
      );
    } catch (error, stack) {
      // The old failure left teardown waiting for ten minutes. Preserve this
      // actual assertion and retain the disposable directory unless its
      // original owner really closes within the existing frame bound.
      retainUnsettledExpansionFixture = true;
      try {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        var closed = false;
        Object? closeFailure;
        await tester.runAsync(() async {
          unawaited(runtime.close().then<void>(
            (_) { closed = true; },
            onError: (Object error, StackTrace _) { closeFailure = error; },
          ));
        });
        for (var frame = 0; frame < 160 && !closed && closeFailure == null; frame++) {
          await tester.pump(const Duration(milliseconds: 50));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        }
        if (closed && runtime.openProfileId == null) {
          runtimeForCleanup = null;
          retainUnsettledExpansionFixture = false;
        } else {
          debugPrint('Actual expansion cleanup unresolved: '
              'closed=$closed owner=${runtime.openProfileId} '
              'error=${closeFailure?.runtimeType}');
        }
      } catch (cleanup) {
        debugPrint('Secondary actual expansion cleanup: ${cleanup.runtimeType}');
      }
      Error.throwWithStackTrace(error, stack);
    }
    final before = state();
    final startUndoGeneration = repository.collectionUndoGeneration;

    Future<void> openDeletionConfirmation({bool secondary = false}) async {
      if (secondary) {
        await tester.tap(
          find.text('Parent'),
          buttons: kSecondaryMouseButton,
          kind: PointerDeviceKind.mouse,
        );
      } else {
        await tester.tap(find.byTooltip(strings.deckActions('Parent')));
      }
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
      expect(rows('notes'), [
        for (final note in before['notes']!)
          if (note.first == unrelatedNoteId) note,
      ]);
      expect(
        database.select('SELECT cid FROM revlog ORDER BY id').map((r) => r['cid']),
        [unrelatedCardId],
      );
      expect(
        database.select('SELECT oid, type FROM graves ORDER BY oid, type')
            .map((row) => row.values.toList()),
        unorderedEquals(expectedNewGraves),
      );
    }

    expect(row(parentId), findsOneWidget);
    expect(row(childId), findsOneWidget);
    expect(row(unrelatedId), findsOneWidget);
    final semantics = tester.ensureSemantics();
    try {

      void expectChildReviewCount() {
        final childRow = tester.widget<Semantics>(row(childId));
        expect(childRow.properties.label, 'Child, ${strings.deckCounts(0, 0, 1)}');
      }

      expectChildReviewCount();

      await openDeletionConfirmation(secondary: true);
      expect(state(), before);
      await tester.tap(find.text(strings.cancel));
      await settle();
      expect(state(), before);
      expect(repository.collectionUndoGeneration, startUndoGeneration);

      await openDeletionConfirmation();
      await tester.tap(find.byKey(const ValueKey('confirm-delete-deck')));
      final undoAction = find.widgetWithText(
        SnackBarAction,
        strings.collectionOperationUndo(strings.collectionUndoLabelDeleteDeck),
      );
      // The collection was opened in runAsync; the modal spinner keeps drawing
      // while deletion is pending. Advance widget frames AND real event turns
      // until the committed deletion's own Undo action becomes actionable.
      for (var frame = 0; frame < 160; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (undoAction.hitTestable().evaluate().isNotEmpty &&
            row(parentId).evaluate().isEmpty) {
          break;
        }
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      }
      expect(undoAction.hitTestable(), findsOneWidget,
          reason: 'Confirmed deletion did not expose Undo; '
              'progress=${find.text(strings.deletingDeck).evaluate().length}, '
              'remaining card rows=${rows("cards").length} '
              'undoTrace=${undoTrace.join(" | ")}');
      expectRemoved();

      await tester.tap(undoAction);
      final redoAction = find.widgetWithText(
        SnackBarAction,
        strings.collectionOperationRedo(strings.collectionUndoLabelDeleteDeck),
      );
      bool parentStored() => database.select(
        'SELECT id FROM decks WHERE id = ?',
        [parentId],
      ).isNotEmpty;

      Future<void> waitForReplay(Finder nextAction, {required bool restored}) async {
        bool reached() =>
            parentStored() == restored &&
            row(parentId).evaluate().isNotEmpty == restored &&
            nextAction.hitTestable().evaluate().isNotEmpty;
        for (var frame = 0; frame < 160 && !reached(); frame++) {
          await tester.pump(const Duration(milliseconds: 50));
          await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        }
        expect(reached(), isTrue,
            reason: 'restored=$restored stored=${parentStored()} '
                'visible=${row(parentId).evaluate().isNotEmpty} '
                'nextAction=${nextAction.hitTestable().evaluate().length} '
                'generation=${repository.collectionUndoGeneration} '
                'undo=${repository.canUndoCollectionOperation} '
                'redo=${repository.canRedoCollectionOperation} '
                'failed=${find.text(strings.deckActionFailed).evaluate().length} '
                'undoTrace=${undoTrace.join(" | ")}');
      }

      await waitForReplay(redoAction, restored: true);
      expect(row(parentId), findsOneWidget);
      expect(row(childId), findsOneWidget);
      expectChildReviewCount();
      expect(rows('cards'), before['cards']);
      expect(rows('notes'), before['notes']);
      expect(rows('revlog'), before['revlog']);
      expect(rows('graves'), before['graves']);

      await tester.tap(redoAction.hitTestable());
      await waitForReplay(undoAction, restored: false);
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
    } finally {
      semantics.dispose();
    }
  });

  testWidgets(
    'an open deck actions menu cannot delete from an identical switched profile',
    (tester) async {
      final previousPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(
        () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
      );

      final strings = AppLocalizationsEn();
      final source = ProfileId.defaultId;
      final clone = ProfileId('menu-clone');
      late Database database;
      late CollectionRuntime runtime;
      late CollectionDeckPickerRepository repository;
      String location(ProfileId id) => '${directory.path}/${id.value}.anki2';

      Future<void> open(ProfileId profile) async {
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
        );
      }

      Map<String, List<List<Object?>>> snapshot(Database db) => {
        for (final table in ['decks', 'cards', 'notes', 'revlog', 'graves'])
          table: [
            for (final row in db.select(
              "SELECT * FROM $table ORDER BY ${table == 'graves' ? 'oid, type, usn' : 'id'}",
            ))
              row.values.toList(),
          ],
      };

      Iterable<(Int64, String, bool)> subtree(DeckPickerDeck deck) sync* {
        yield (deck.exactId ?? Int64(deck.id), deck.name, deck.filtered);
        for (final child in deck.children) {
          yield* subtree(child);
        }
      }

      Future<DeckPickerDeck> parent() async => (await repository.loadDecks())
          .singleWhere((deck) => deck.name == 'Parent');

      late Map<String, List<List<Object?>>> sourceBefore;
      late Map<String, List<List<Object?>>> cloneBefore;
      late List<(Int64, String, bool)> expectedScope;
      await tester.runAsync(() async {
        runtime = CollectionRuntime(
          locationForProfile: (id) async => location(id),
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (path) => database = sqlite3.open(path),
          ),
        );
        runtimeForCleanup = runtime;
        repository = CollectionDeckPickerRepository(runtime);
        await open(source);
        await repository.createDeck('Parent::Child');
        await repository.createDeck('Unrelated');
        // Copy a closed collection so source and clone share the real deck
        // IDs as well as names, types and complete descendant scope.
        await runtime.close();
        await File(location(source)).copy(location(clone));
        await open(source);
        expectedScope = subtree(await parent()).toList();
        expect(expectedScope.map((deck) => deck.$2), ['Parent', 'Parent::Child']);
        sourceBefore = snapshot(database);
        expect(repository.captureDeckDeletionTarget(source.toString())(), isTrue);
      });

      Future<void> settle() async {
        await tester.pumpAndSettle(
          const Duration(milliseconds: 50),
          EnginePhase.sendSemanticsUpdate,
          const Duration(seconds: 8),
        );
      }

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: DeckPickerScreen(
            repository: repository,
            profileId: source.toString(),
          ),
        ),
      );
      await settle();
      final picker = find.byType(DeckPickerScreen);
      final originalElement = tester.element(picker);
      await tester.tap(find.byTooltip(strings.deckActions('Parent')));
      await settle();
      final delete = find.text(strings.deleteDeck);
      if (delete.hitTestable().evaluate().isEmpty) {
        await tester.drag(find.byType(ListView).last, const Offset(0, -500));
        await settle();
      }
      expect(delete.hitTestable(), findsOneWidget);

      await tester.runAsync(() async {
        await runtime.switchProfile(clone, () async {});
        await open(clone);
        expect(runtime.openProfileId, clone);
        expect(subtree(await parent()).toList(), expectedScope);
        cloneBefore = snapshot(database);
      });
      // The actual collection has changed under the same repository. Do not
      // pump a replacement picker or give it the new profile ID.
      expect(tester.element(picker), same(originalElement));
      expect(tester.widget<DeckPickerScreen>(picker).repository, same(repository));
      expect(tester.widget<DeckPickerScreen>(picker).profileId, source.toString());
      await tester.tap(delete);
      await settle();

      expect(find.byKey(const ValueKey('confirm-delete-deck')), findsNothing);
      expect(delete, findsNothing);
      expect(snapshot(database), cloneBefore);
      await tester.runAsync(() async {
        final original = sqlite3.open(
          location(source),
          mode: OpenMode.readOnly,
        );
        try {
          expect(snapshot(original), sourceBefore);
        } finally {
          original.close();
        }
      });
      expect(tester.takeException(), isNull);
    },
  );

  test('prepared SQLite deletion rejects a new child and an active profile change', () async {
    late Database database;
    final runtime = CollectionRuntime(
      locationForProfile: (profile) async => '${directory.path}/${profile.value}.anki2',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (path) => database = sqlite3.open(path),
      ),
    );
    runtimeForCleanup = runtime;
    final strings = AppLocalizationsEn();
    Future<void> open(ProfileId profile) async {
      await runtime.openOrCreate(
        profile,
        callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
      );
    }
    final repository = CollectionDeckPickerRepository(runtime);

    Future<ConfirmedDeckDeletion> prepare() async {
      final deck = (await repository.loadDecks())
          .singleWhere((deck) => deck.name == 'Parent');
      Iterable<Int64> ids(DeckPickerDeck node) sync* {
        yield node.exactId ?? Int64(node.id);
        for (final child in node.children) {
          yield* ids(child);
        }
      }
      return repository.prepareDeckDeletion(deck, ids(deck).toSet());
    }

    List<List<Object?>> snapshot() => [
      for (final table in ['decks', 'cards', 'notes', 'revlog', 'graves'])
        for (final row in database.select('SELECT * FROM $table ORDER BY 1'))
          row.values.toList(),
    ];

    String stateErrorMessage(StateError error) => error.message;
    await open(ProfileId.defaultId);
    await repository.createDeck('Parent::Child');
    final staleScope = await prepare();
    await repository.createDeck('Parent::Unseen');
    final generation = repository.collectionUndoGeneration;
    final firstState = snapshot();
    await expectLater(
      staleScope(strings.collectionDefaultDeck),
      throwsA(isA<StateError>().having(
        stateErrorMessage, 'message', 'The deck changed before deletion.',
      )),
    );
    expect(snapshot(), firstState);
    expect(repository.collectionUndoGeneration, generation);

    final staleOwner = await prepare();
    final next = ProfileId('other');
    await runtime.switchProfile(next, () async {});
    await open(next);
    await repository.createDeck('Parent::Child');
    final secondState = snapshot();
    await expectLater(
      staleOwner(strings.collectionDefaultDeck),
      throwsA(isA<StateError>().having(
        stateErrorMessage, 'message', 'The active collection changed.',
      )),
    );
    expect(snapshot(), secondState);
    await runtime.switchProfile(ProfileId.defaultId, () async {});
    await open(ProfileId.defaultId);
    expect(snapshot(), firstState);
  });

}
