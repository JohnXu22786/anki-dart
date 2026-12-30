/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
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
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

typedef _Rows = Map<String, List<List<Object?>>>;

_Rows _rows(Database db) => {
  for (final table in ['cards', 'decks', 'notes', 'revlog', 'graves'])
    table: [
      for (final row in db.select(
        'SELECT * FROM $table ORDER BY '
        '${table == 'graves' ? 'oid, type, usn' : 'id'}',
      ))
        row.values.toList(growable: false),
    ],
};

_Rows _physicalRows(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    return _rows(db);
  } finally {
    db.close();
  }
}

Future<T> _io<T extends Object>(
  WidgetTester tester,
  String stage,
  Future<T> Function() action,
) async {
  final result = await tester.runAsync(
    () => Future<T>.sync(action).timeout(
      const Duration(seconds: 12),
      onTimeout: () => throw TimeoutException('Undo-history fixture: $stage'),
    ),
  );
  if (result == null) {
    throw tester.takeException() ?? StateError('Incomplete stage: $stage');
  }
  return result;
}

Future<void> _until(
  WidgetTester tester,
  String stage,
  bool Function() ready,
) async {
  for (var frame = 0; frame < 120 && !ready(); frame++) {
    await _io(tester, '$stage frame', () async {
      await Future<void>.delayed(const Duration(milliseconds: 25));
      return true;
    });
    await tester.pump(const Duration(milliseconds: 25));
  }
  expect(ready(), isTrue, reason: stage);
}

void main() {
  testWidgets(
    'Deck Picker maintenance shows only current SQLite Undo and Redo heads',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync('anki-undo-heads-');
      final previousPrefs = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final strings = AppLocalizationsEn();
      final a = ProfileId.defaultId;
      final b = ProfileId('undo-head-control');
      String path(ProfileId id) => '${directory.path}/$id.anki2';
      late Database writer;
      CollectionRuntime? created;
      var uncertain = false;
      Future<T> native<T extends Object>(
        String stage, Future<T> Function() work,
      ) async {
        try {
          return await _io(tester, stage, work);
        } on TimeoutException {
          // The deadline does not cancel still-running fixture operations.
          uncertain = true;
          rethrow;
        }
      }

      Future<void> scenario() async {
        final runtime = await native('construct closed runtime', () async {
          final result = CollectionRuntime(
            locationForProfile: (id) async => path(id),
            createDriver: () async => CollectionSqliteDriver(
              openDatabase: (location) => writer = sqlite3.open(location),
            ),
          );
          created = result;
          return result;
        });
        final repo = CollectionDeckPickerRepository(runtime);

        Future<void> open(ProfileId owner) async {
          await runtime.switchProfile(owner, () async {});
          await runtime.openOrCreate(
            owner,
            callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
          );
          expect(runtime.openProfileId, owner);
        }

        Future<_Rows> seed(ProfileId owner, String name, int marker) async {
          await open(owner);
          await repo.createDeck(name);
          final deck = (await repo.loadDecks()).singleWhere(
            (deck) => deck.name == name,
          );
          final storage = runtime.storage!;
          final types = await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          );
          final basic = types.firstWhere(
            (type) => type.name == strings.collectionBasic,
          );
          final note = models.Note.newNote(
            basic,
            randomU64: () => BigInt.from(marker),
          );
          note.setField(0, 'Question $marker');
          note.setField(1, 'Answer $marker');
          note.prepareForUpdate(basic, normalizeText: false);
          await storage.addNote(note);
          final card = await storage.addCard(
            models.Card.newCard(
              noteId: note.id,
              templateIdx: 0,
              deckId: deck.exactId ?? Int64(deck.id),
              due: 0,
            ),
          );
          writer.execute(
            'INSERT INTO revlog VALUES (?,?,-1,3,9,4,2500,100,1)',
            [1000 + marker, card.toInt()],
          );
          writer.execute('INSERT INTO graves (oid,type,usn) VALUES (?,?,?)', [
            7000 + marker,
            2,
            19,
          ]);
          await runtime.flushPendingWrites();
          final before = _rows(writer);
          await runtime.close();
          expect(_physicalRows(path(owner)), before);
          return before;
        }

        final originalB = await native('seed disposable control', () {
          return seed(b, 'Control deck', 2);
        });
        final originalA = await native('seed disposable owner', () {
          return seed(a, 'Original deck', 1);
        });
        await native('reopen owner with fresh history', () async {
          await open(a);
          final lease = repo.captureUndoHistoryStatus(a.toString());
          expect(lease?.call()?.canUndo, isFalse);
          expect(lease?.call()?.canRedo, isFalse);
          expect(_rows(writer), originalA);
          return true;
        });

        var deckDataChanges = 0;
        final messengerKey = GlobalKey<ScaffoldMessengerState>();
        Widget picker(ProfileId owner) => MaterialApp(
          scaffoldMessengerKey: messengerKey,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DeckPickerScreen(
            repository: repo,
            profileId: owner.toString(),
            onDeckDataChanged: () async {
              deckDataChanges++;
            },
          ),
        );
        await tester.pumpWidget(picker(a));
        final screen = find.byType(DeckPickerScreen, skipOffstage: false);
        final retained = tester.state(screen);
        final menu = find.byKey(
          const ValueKey('deck-picker-maintenance-menu'),
          skipOffstage: false,
        );
        final status = find.byKey(
          const ValueKey('deck-picker-undo-history-status'),
        );
        final statusState = find.byKey(
          const ValueKey('deck-picker-undo-history-state'),
        );
        void expectState(String label) {
          expect(statusState, findsOneWidget);
          final semantics = tester.widget<Semantics>(statusState).properties;
          expect(semantics.label, label);
          expect(semantics.button, isNot(true));
          expect(semantics.onTap, isNull);
        }
        final undoHead = find.byKey(const ValueKey('deck-picker-undo-history-head'));
        final redoHead = find.byKey(const ValueKey('deck-picker-redo-history-head'));
        final snackbarUndo = find.widgetWithText(
          SnackBarAction,
          strings.collectionOperationUndo(strings.collectionUndoLabelRenameDeck),
        );
        final snackbarRedo = find.widgetWithText(
          SnackBarAction,
          strings.collectionOperationRedo(strings.collectionUndoLabelRenameDeck),
        );
        Future<void> dismissTransientSnackBars() async {
          messengerKey.currentState!.clearSnackBars();
          await tester.pumpAndSettle();
        }

        Future<void> tapSnackBarAction(
          Finder action,
          String stage,
        ) async {
          final button = find.descendant(
            of: action,
            matching: find.byType(TextButton),
          ).hitTestable();
          await _until(tester, stage, () => button.evaluate().length == 1);
          await tester.tap(button);
        }

        Future<void> openMenu() async {
          await tester.tap(menu.hitTestable());
          await tester.pumpAndSettle();
        }

        Future<void> closeMenu() async {
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }

        void expectHead(Finder head, String label) {
          expect(head, findsOneWidget);
          final semantics = tester.widget<Semantics>(head).properties;
          expect(semantics.value, label);
          expect(semantics.button, isNot(true));
          expect(semantics.onTap, isNull);
          expect(find.descendant(
            of: head,
            matching: find.byType(InkWell),
          ), findsNothing);
        }

        Future<void> rename(String before, String after) async {
          final more = find.byTooltip(strings.deckActions(before));
          await _until(tester, 'deck menu for $before', () => more.evaluate().isNotEmpty);
          await tester.tap(more.hitTestable());
          await tester.pumpAndSettle();
          final item = find.widgetWithText(ListTile, strings.renameDeck);
          await tester.ensureVisible(item);
          await tester.tap(item.hitTestable());
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('rename-deck-name')),
            after,
          );
          await tester.tap(find.widgetWithText(FilledButton, strings.rename));
          await _until(tester, 'real rename Undo snackbar', () {
            return snackbarUndo.evaluate().isNotEmpty;
          });
          expect(find.text(after), findsOneWidget);
        }

        await _until(tester, 'initial deck', () {
          return find.text('Original deck').evaluate().isNotEmpty;
        });
        await openMenu();
        expect(status, findsNothing);
        expectState('No undo or redo history');
        await closeMenu();

        await rename('Original deck', 'First rename');
        await dismissTransientSnackBars();
        expect(snackbarUndo, findsNothing);
        final renamedA = _rows(writer);
        final generationA = repo.collectionUndoGeneration;
        await openMenu();
        expectHead(undoHead, strings.collectionUndoLabelRenameDeck);
        expect(redoHead, findsNothing);
        expect(_rows(writer), renamedA);
        expect(repo.collectionUndoGeneration, generationA);
        await closeMenu();

        // Use the real contextual Undo on the next rename. The first rename
        // already proved the menu is independent of its expired snackbar.
        await rename('First rename', 'Second rename');
        await tapSnackBarAction(snackbarUndo, 'actionable contextual Undo');
        await _until(tester, 'contextual undo restored the first name', () {
          return find.text('First rename').evaluate().isNotEmpty &&
              repo.canRedoCollectionOperation;
        });
        var undoRowsA = _rows(writer);
        var undoGenerationA = repo.collectionUndoGeneration;
        await openMenu();
        expectHead(undoHead, strings.collectionUndoLabelRenameDeck);
        expectHead(redoHead, strings.collectionUndoLabelRenameDeck);
        expect(_rows(writer), undoRowsA);
        expect(repo.collectionUndoGeneration, undoGenerationA);
        await closeMenu();

        // Exercise the real contextual Redo, then create a new paired Undo/Redo
        // head so the held profile transition starts with both positive heads.
        await tapSnackBarAction(snackbarRedo, 'actionable contextual Redo');
        await _until(tester, 'contextual redo restored the second name', () {
          return find.text('Second rename').evaluate().isNotEmpty &&
              repo.canUndoCollectionOperation &&
              !repo.canRedoCollectionOperation;
        });
        final redoneRowsA = _rows(writer);
        final redoneGenerationA = repo.collectionUndoGeneration;
        expect(redoneRowsA, isNot(undoRowsA));
        expect(redoneGenerationA, greaterThan(undoGenerationA));
        await openMenu();
        expectHead(undoHead, strings.collectionUndoLabelRenameDeck);
        expect(redoHead, findsNothing);
        expect(_rows(writer), redoneRowsA);
        expect(repo.collectionUndoGeneration, redoneGenerationA);
        await closeMenu();
        await dismissTransientSnackBars();

        await rename('Second rename', 'Third rename');
        await tapSnackBarAction(snackbarUndo, 'actionable contextual Undo');
        await _until(tester, 'third rename undo restores the second name', () {
          return find.text('Second rename').evaluate().isNotEmpty &&
              repo.canUndoCollectionOperation &&
              repo.canRedoCollectionOperation;
        });
        undoRowsA = _rows(writer);
        undoGenerationA = repo.collectionUndoGeneration;
        await openMenu();
        expectHead(undoHead, strings.collectionUndoLabelRenameDeck);
        expectHead(redoHead, strings.collectionUndoLabelRenameDeck);
        expect(_rows(writer), undoRowsA);
        expect(repo.collectionUndoGeneration, undoGenerationA);

        DeckPickerUndoHistorySnapshot? Function()? aLease;
        await native(
          'capture owner before held profile transition',
          () async {
            aLease = repo.captureUndoHistoryStatus(a.toString());
            return true;
          },
        );
        expect(aLease?.call()?.canRedo, isTrue);
        final queueEntered = Completer<void>.sync();
        final releaseQueue = Completer<void>.sync();
        final entered = Completer<void>.sync();
        final release = Completer<void>.sync();
        late Future<void> queueBlock;
        late Future<void> switching;
        late Future<DeckPickerUndoHistorySnapshot?> lateOwnerRead;
        try {
          await native('hold real SQLite queue before capturing owner', () async {
            queueBlock = runtime.withCapturedSqliteCollection(
              a,
              runtime.storage!,
              (_) async {
                queueEntered.complete();
                await releaseQueue.future;
              },
            );
            await queueEntered.future;
            // Capture A while it is genuinely ready. Exercise that same
            // capability later, after the switch request rotates its epoch.
            final owner = runtime.storage!;
            final oldRead = repo.captureUndoHistoryStatus(a.toString());
            expect(oldRead?.call()?.canRedo, isTrue);
            lateOwnerRead = runtime.withCapturedSqliteCollection(
              a,
              owner,
              (_) async => oldRead?.call(),
            );
            switching = runtime.switchProfile(b, () async {
              entered.complete();
              await release.future;
            });
            return true;
          });
          await native('wait for held profile persistence', () async {
            releaseQueue.complete();
            await entered.future;
            return true;
          });
          expect(
            await native('queued old read must reject', () async {
              await queueBlock;
              return await lateOwnerRead == null;
            }),
            isTrue,
          );
          await tester.pump();
          await tester.pump();
          expect(identical(tester.state(screen), retained), isTrue);
          expect(status, findsNothing);
          expectState('Undo history unavailable');
          expect(undoHead, findsNothing);
          expect(redoHead, findsNothing);
          expect(_physicalRows(path(a)), undoRowsA);
        } finally {
          await tester.runAsync(() async {
            if (!releaseQueue.isCompleted) releaseQueue.complete();
            release.complete();
          });
        }
        await native('finish held profile transition', () async {
          await switching;
          return true;
        });

        final rowsB = await native('open distinct control after transition', () async {
          expect(_physicalRows(path(a)), undoRowsA);
          await open(b);
          expect(_rows(writer), originalB);
          // Give B its own different history, so an A label is distinguishable.
          await repo.createDeck('Only B added this');
          await runtime.flushPendingWrites();
          return _rows(writer);
        });
        final generationB = repo.collectionUndoGeneration;
        final deckDataChangesBeforeOwnerEvents = deckDataChanges;
        await tester.pumpAndSettle();
        expect(identical(tester.state(screen), retained), isTrue);
        expect(status, findsNothing);
        expect(find.text('Second rename', skipOffstage: false), findsOneWidget);
        expect(find.text('Only B added this', skipOffstage: false), findsNothing);
        expect(find.text('Control deck', skipOffstage: false), findsNothing);
        expect(deckDataChanges, deckDataChangesBeforeOwnerEvents);
        await tester.pumpWidget(picker(b));
        await _until(tester, 'retained popup now reads only control profile', () {
          return undoHead.evaluate().isNotEmpty &&
              tester.widget<Semantics>(undoHead).properties.value ==
                  strings.collectionUndoLabelCreateDeck;
        });
        expect(identical(tester.state(screen), retained), isTrue);
        expectHead(undoHead, strings.collectionUndoLabelCreateDeck);
        expect(redoHead, findsNothing);
        expect(_rows(writer), rowsB);
        expect(repo.collectionUndoGeneration, generationB);
        expect(_physicalRows(path(a)), undoRowsA);

        await native('close control and physically reopen original owner', () async {
          await open(a);
          expect(_physicalRows(path(b)), rowsB);
          expect(_rows(writer), undoRowsA);
          final fresh = repo.captureUndoHistoryStatus(a.toString());
          expect(fresh?.call()?.canUndo, isFalse);
          expect(fresh?.call()?.canRedo, isFalse);
          return true;
        });
        await tester.pumpWidget(picker(a));
        await _until(tester, 'no old history after reopening original owner', () {
          return status.evaluate().isEmpty;
        });
        expect(identical(tester.state(screen), retained), isTrue);
        await closeMenu();
        expect(find.text('Second rename'), findsOneWidget);

        await dismissTransientSnackBars();
        await rename('Second rename', 'Replacement owner rename');
        final replacementRows = _rows(writer);
        await openMenu();
        expectHead(undoHead, strings.collectionUndoLabelRenameDeck);
        final sameProfileLease = repo.captureUndoHistoryStatus(a.toString());
        expect(sameProfileLease?.call()?.canUndo, isTrue);

        // Keep the existing maintenance popup mounted across close/reopen of
        // the same profile; the old lease must disappear before new data loads.
        await native('close same-profile SQLite owner', () async {
          await runtime.close();
          expect(sameProfileLease?.call(), isNull);
          expect(_physicalRows(path(a)), replacementRows);
          return true;
        });
        await tester.pump();
        await tester.pump();
        expect(status, findsNothing);
        expectState('Undo history unavailable');
        expect(undoHead, findsNothing);
        expect(redoHead, findsNothing);
        expect(identical(tester.state(screen), retained), isTrue);

        final deckDataChangesBeforeReopen = deckDataChanges;
        final freshRows = await native(
          'reopen and mutate fresh owner without any picker callback',
          () async {
            await open(a);
            expect(sameProfileLease?.call(), isNull);
            final fresh = repo.captureUndoHistoryStatus(a.toString());
            expect(fresh?.call()?.canUndo, isFalse);
            expect(fresh?.call()?.canRedo, isFalse);
            expect(_rows(writer), replacementRows);
            await repo.createDeck('Only fresh A added this');
            await runtime.flushPendingWrites();
            return _rows(writer);
          },
        );
        final freshGeneration = repo.collectionUndoGeneration;
        await _until(tester, 'ready event rebinds the still-open popup', () {
          return undoHead.evaluate().isNotEmpty &&
              tester.widget<Semantics>(undoHead).properties.value ==
                  strings.collectionUndoLabelCreateDeck;
        });
        expect(identical(tester.state(screen), retained), isTrue);
        expectHead(undoHead, strings.collectionUndoLabelCreateDeck);
        expect(redoHead, findsNothing);
        expect(_rows(writer), freshRows);
        expect(repo.collectionUndoGeneration, freshGeneration);
        expect(deckDataChanges, deckDataChangesBeforeReopen);

        // An already-rendered popup receives its usual frame notification
        // without reloading the picker. A direct legitimate mutation of the
        // same SQLite owner must be read live, not from a cached snapshot.
        final statusBuilder = find.ancestor(
          of: status,
          matching: find.byWidgetPredicate(
            (widget) => widget is ValueListenableBuilder<int>,
          ),
        );
        expect(statusBuilder, findsOneWidget);
        final frameSignal = tester
            .widget<ValueListenableBuilder<int>>(statusBuilder)
            .valueListenable as ValueNotifier<int>;
        final afterDirectRename = await native('same owner direct rename', () async {
          final id = writer.select(
            'SELECT id FROM decks WHERE name = ?',
            ['Only fresh A added this'],
          ).single.columnAt(0) as int;
          await repo.renameDeck(
            DeckPickerDeck(id: id, name: 'Only fresh A added this'),
            'Only fresh A renamed directly',
          );
          await runtime.flushPendingWrites();
          return _rows(writer);
        });
        frameSignal.value++;
        await tester.pump();
        expectHead(undoHead, strings.collectionUndoLabelRenameDeck);
        expect(redoHead, findsNothing);
        expect(_rows(writer), afterDirectRename);
        expect(deckDataChanges, deckDataChangesBeforeReopen);
        await closeMenu();

        expect(_physicalRows(path(b)), rowsB);
        expect(tester.takeException(), isNull);
      }

      final semantics = tester.ensureSemantics();
      var failed = false;
      try {
        await scenario();
      } on Object {
        failed = true;
        rethrow;
      } finally {
        semantics.dispose();
        SharedPreferencesAsyncPlatform.instance = previousPrefs;
        if (!uncertain) {
          try {
            // Unsubscribe the picker and drain its queued view work while
            // Flutter's widget-test clock is still available.
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpAndSettle();
            await native('close disposable collection', () async {
              final runtime = created;
              if (runtime != null) await runtime.close();
              return true;
            });
            directory.deleteSync(recursive: true);
          } on Object {
            // Never override the earlier assertion. A failed close retains
            // the disposable collection.
            if (!failed) rethrow;
          }
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
