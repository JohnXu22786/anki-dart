/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/empty_cards_screen.dart' show EmptyCardsUndoOutcome;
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

typedef _Snapshot = Map<String, List<List<Object?>>>;

_Snapshot _snapshot(Database database) => {
  for (final table in ['cards', 'notes', 'revlog', 'graves'])
    table: [
      for (final row in database.select(
        'SELECT * FROM $table ORDER BY '
        '${table == 'graves' ? 'oid, type, usn' : 'id'}',
      ))
        row.values.toList(growable: false),
    ],
};

_Snapshot _readPhysical(String path) {
  final database = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    return _snapshot(database);
  } finally {
    database.close();
  }
}

void main() {
  for (final competingDeletion in [false, true]) {
    testWidgets(
      competingDeletion
          ? 'Empty Cards snackbar cannot undo another Delete Cards entry'
          : 'Empty Cards deletion and Snackbar Undo persist exact SQLite data',
      (tester) async {
        final previousPreferences = SharedPreferencesAsyncPlatform.instance;
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        addTearDown(
          () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
        );
        final directory = Directory.systemTemp.createTempSync(
          'anki-empty-cards-',
        );
        final strings = AppLocalizationsEn();
        final owner = ProfileId.defaultId;
        final control = ProfileId('empty-cards-control');
        String path(ProfileId id) => '${directory.path}/$id.anki2';
        late Database db;
        final runtime = CollectionRuntime(
          locationForProfile: (id) async => path(id),
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (location) => db = sqlite3.open(location),
          ),
        );
        addTearDown(() async {
          await runtime.close();
          directory.deleteSync(recursive: true);
        });
        final repository = CollectionDeckPickerRepository(runtime);

        Future<void> open(ProfileId profile) async {
          await runtime.openOrCreate(
            profile,
            callbacks: (storage) =>
                appCollectionOpenCallbacks(storage, strings),
          );
        }

        var index = 0;
        Future<({int note, List<int> cards})> seed(
          models.Notetype type, {
          required String front,
          required String back,
          required List<int> ordinals,
        }) async {
          final storage = runtime.storage!;
          final fixtureIndex = ++index;
          final note = models.Note.newNote(
            type,
            randomU64: () => BigInt.from(fixtureIndex),
          );
          note.setField(0, front);
          note.setField(1, back);
          note.prepareForUpdate(type, normalizeText: false);
          await storage.addNote(note);
          db.execute('UPDATE notes SET flags=?, data=? WHERE id=?', [
            fixtureIndex,
            'note-$fixtureIndex',
            note.id.toInt(),
          ]);
          final cards = <int>[];
          for (final ordinal in ordinals) {
            final card = await storage.addCard(
              models.Card.newCard(
                noteId: note.id,
                templateIdx: ordinal,
                deckId: Int64.ONE,
                due: 0,
              ),
            );
            cards.add(card.toInt());
            db.execute(
              'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
              [card.toInt()],
            );
            db.execute('INSERT INTO revlog VALUES (?,?,-1,3,9,4,2500,100,1)', [
              1000 + 10 * fixtureIndex + ordinal,
              card.toInt(),
            ]);
          }
          return (note: note.id.toInt(), cards: cards);
        }

        Future<List<models.Notetype>> noteTypes() async {
          final storage = runtime.storage!;
          return storage.getNotetypesByIds(await storage.getAllNotetypeIds());
        }

        late _Snapshot before;
        late _Snapshot controlBefore;
        late int orphanNote, orphanCard, emptySibling, validSibling, validCard;
        expect(
          await tester.runAsync(() async {
            await open(control);
            final controlBasic = (await noteTypes()).firstWhere(
              (type) => type.name == 'Basic',
            );
            await seed(
              controlBasic,
              front: 'Control question',
              back: 'Control answer',
              ordinals: [0],
            );
            await seed(
              controlBasic,
              front: '',
              back: 'Only blank card',
              ordinals: [0],
            );
            final controlStorage = runtime.storage!;
            final originalControl = _snapshot(db);
            await controlStorage.runUndoableCollectionOperation(
              label: 'Delete Cards',
              operation: CollectionUndoOperation.deleteCards,
              apply: () async {
                controlStorage.addDeletionGrave(Int64(9182), note: false);
              },
            );
            await controlStorage.undoLastCollectionOperation();
            controlBefore = _snapshot(db);
            expect(controlBefore, originalControl);
            expect(repository.canRedoCollectionOperation, isTrue);
            final redoGeneration = repository.collectionUndoGeneration;
            final previousControlReport = await repository.loadEmptyCards();
            expect(previousControlReport.notes.single.cardIds, hasLength(1));
            final zero = await repository.deleteEmptyCardsWithReceipt(
              previousControlReport,
              preserveNotes: true,
            );
            expect(zero.count, 0);
            expect(zero.undo, isNull);
            expect(repository.canRedoCollectionOperation, isTrue);
            expect(repository.collectionUndoGeneration, redoGeneration);
            expect(_snapshot(db), controlBefore);

            await runtime.switchProfile(owner, () async {});
            await open(owner);
            final ownerBefore = _snapshot(db);
            await expectLater(
              repository.deleteEmptyCardsWithReceipt(
                previousControlReport,
                preserveNotes: false,
              ),
              throwsStateError,
            );
            expect(_snapshot(db), ownerBefore);
            await runtime.switchProfile(control, () async {});
            await open(control);
            await expectLater(
              repository.deleteEmptyCardsWithReceipt(
                previousControlReport,
                preserveNotes: false,
              ),
              throwsStateError,
            );
            expect(_snapshot(db), controlBefore);

            await runtime.switchProfile(owner, () async {});
            await open(owner);
            final types = await noteTypes();
            final basic = types.firstWhere((type) => type.name == 'Basic');
            final reversible = types.firstWhere(
              (type) => type.name == 'Basic (and reversed card)',
            );
            final orphan = await seed(
              basic,
              front: '',
              back: 'No valid cards',
              ordinals: [0],
            );
            final sibling = await seed(
              reversible,
              front: '',
              back: 'Valid reverse card',
              ordinals: [0, 1],
            );
            final valid = await seed(
              basic,
              front: 'Unaffected question',
              back: 'Unaffected answer',
              ordinals: [0],
            );
            orphanNote = orphan.note;
            orphanCard = orphan.cards.single;
            emptySibling = sibling.cards.first;
            validSibling = sibling.cards.last;
            validCard = valid.cards.single;
            expect(runtime.storage!.canCaptureEmptyCardDeletionGraves, isTrue);
            // One matching historical grave exercises INSERT OR IGNORE; a second
            // unrelated grave proves the inverse cannot clear other history.
            db.execute('INSERT INTO graves (oid,type,usn) VALUES (?,?,?)', [
              orphanCard,
              0,
              23,
            ]);
            db.execute('INSERT INTO graves (oid,type,usn) VALUES (?,?,?)', [
              765,
              2,
              51,
            ]);
            before = _snapshot(db);
            return true;
          }),
          isTrue,
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: DeckPickerScreen(repository: repository, profileId: '$owner'),
          ),
        );

        Future<void> reach(Finder target) async {
          for (
            var frame = 0;
            frame < 100 && target.hitTestable().evaluate().isEmpty;
            frame++
          ) {
            await tester.pump(const Duration(milliseconds: 25));
            await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          }
          expect(target.hitTestable(), findsOneWidget);
        }

        Future<void> tap(Finder target) async {
          await reach(target);
          await tester.tap(target.hitTestable());
          await tester.pump();
        }

        await tap(find.byKey(const ValueKey('deck-picker-empty-cards')));
        final delete = find.byIcon(Icons.delete_outline);
        final confirm = find.widgetWithText(
          FilledButton,
          strings.emptyCardsDelete,
        );
        await tap(delete);
        await tap(find.widgetWithText(TextButton, strings.cancel));
        await reach(delete);
        expect(_snapshot(db), before);
        await tap(delete);
        await tap(confirm);

        // First observe the deletion and exact row-level changes, not merely
        // the visible outcome text.
        final undo = find.widgetWithText(
          SnackBarAction,
          strings.collectionOperationUndo(
            strings.collectionUndoLabelDeleteCards,
          ),
        );
        await reach(undo);
        expect(find.text(strings.emptyCardsDeletedCount(2)), findsOneWidget);
        final removed = _snapshot(db);
        expect(
          removed['cards'],
          before['cards']!
              .where(
                (row) => row.first != orphanCard && row.first != emptySibling,
              )
              .toList(),
        );
        expect(
          removed['cards']!.any((row) => row.first == validSibling),
          isTrue,
        );
        expect(
          removed['notes'],
          before['notes']!.where((row) => row.first != orphanNote).toList(),
        );
        expect(removed['revlog'], before['revlog']);
        expect(
          removed['graves'],
          unorderedEquals(<List<Object?>>[
            ...before['graves']!,
            [emptySibling, 0, -1],
            [orphanNote, 1, -1],
          ]),
        );

        final _Snapshot expected;
        if (competingDeletion) {
          // Keep the original action on-screen while a second operation with
          // the exact same history label commits through real SQLite storage.
          final storage = runtime.storage!;
          expect(
            await tester.runAsync(() async {
              await storage.runUndoableCollectionOperation(
                label: 'Delete Cards',
                operation: CollectionUndoOperation.deleteCards,
                apply: () async {
                  await storage.removeCard(Int64(validCard));
                  storage.addDeletionGrave(Int64(validCard), note: false);
                },
              );
              return true;
            }),
            isTrue,
          );
          expected = _snapshot(db);
          expect(
            expected['cards']!.any((row) => row.first == validCard),
            isFalse,
          );
          await tap(undo);
          await reach(find.text(strings.emptyCardsUndoUnavailable));
        } else {
          await tap(undo);
          await reach(find.text(strings.emptyCardsUndoApplied));
          expected = before;
        }
        expect(_snapshot(db), expected);

        await tester.pumpWidget(const SizedBox.shrink());
        expect(
          await tester.runAsync(() async {
            await runtime.close();
            expect(_readPhysical(path(owner)), expected);
            expect(_readPhysical(path(control)), controlBefore);
            return true;
          }),
          isTrue,
          reason: 'both closed files were reopened read-only',
        );

        if (!competingDeletion) {
          expect(
            await tester.runAsync(() async {
              await open(owner);
              final current = await repository.loadEmptyCards();
              final receipt = await repository.deleteEmptyCardsWithReceipt(
                current,
                preserveNotes: false,
              );
              expect(receipt.count, 2);
              expect(receipt.canUndo?.call(), isTrue);
              expect(_snapshot(db), removed);
              await runtime.switchProfile(control, () async {});
              await open(control);
              expect(
                await receipt.undo!(() => true),
                EmptyCardsUndoOutcome.unavailable,
              );
              expect(_snapshot(db), controlBefore);
              await runtime.switchProfile(owner, () async {});
              await open(owner);
              expect(
                await receipt.undo!(() => true),
                EmptyCardsUndoOutcome.unavailable,
              );
              expect(_snapshot(db), removed);
              await runtime.close();
              expect(_readPhysical(path(owner)), removed);
              expect(_readPhysical(path(control)), controlBefore);
              return true;
            }),
            isTrue,
            reason: 'the exact original receipt was tried before and after ABA',
          );
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  test(
    'claimed schema 18 without a grave key refuses Empty Cards deletion',
    () async {
      final directory = Directory.systemTemp.createTempSync('anki-bad-graves-');
      final path = '${directory.path}/collection.anki2';
      final strings = AppLocalizationsEn();
      late Database writer;
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => path,
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (location) => writer = sqlite3.open(location),
        ),
      );
      addTearDown(() async {
        await runtime.close();
        directory.deleteSync(recursive: true);
      });
      Future<void> open() async {
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
        );
      }

      await open();
      final initial = runtime.storage!;
      final types = await initial.getNotetypesByIds(
        await initial.getAllNotetypeIds(),
      );
      final basic = types.firstWhere(
        (type) => type.name == strings.collectionBasic,
      );
      final note = models.Note.newNote(basic, randomU64: () => BigInt.one);
      note.setField(0, '');
      note.setField(1, 'Blank question, nonempty stored note');
      note.prepareForUpdate(basic, normalizeText: false);
      await initial.addNote(note);
      final card = await initial.addCard(
        models.Card.newCard(
          noteId: note.id,
          templateIdx: 0,
          deckId: Int64.ONE,
          due: 0,
        ),
      );
      writer.execute('INSERT INTO revlog VALUES (1000,?,-1,3,9,4,2500,100,1)', [
        card.toInt(),
      ]);
      initial.addDeletionGrave(Int64(99883), note: true);
      final before = _snapshot(writer);
      expect(before['graves'], [
        [99883, 1, -1],
      ]);

      // Corrupt only this disposable fixture. Use its existing app connection
      // so SQLite can reparse the schema with all Core functions/collations.
      writer.execute("""
      BEGIN IMMEDIATE;
      ALTER TABLE graves RENAME TO fixture_old_graves;
      CREATE TABLE graves (oid INTEGER NOT NULL, type INTEGER NOT NULL,
                           usn INTEGER NOT NULL);
      INSERT INTO graves (oid,type,usn)
        SELECT oid,type,usn FROM fixture_old_graves;
      DROP TABLE fixture_old_graves;
      CREATE INDEX idx_graves_pending ON graves (usn);
      COMMIT;
    """);
      await runtime.close();

      final physical = sqlite3.open(path, mode: OpenMode.readOnly);
      try {
        expect(physical.select('SELECT ver FROM col').single['ver'], 18);
        expect(
          physical
              .select('PRAGMA table_info(graves)')
              .where((column) => (column['pk'] as int) != 0),
          isEmpty,
        );
        expect(_snapshot(physical), before);
      } finally {
        physical.close();
      }
      await open();
      final repository = CollectionDeckPickerRepository(runtime);
      expect(runtime.storage!.canCaptureEmptyCardDeletionGraves, isFalse);
      final report = await repository.loadEmptyCards();
      expect(report.notes.single.cardIds, [card]);
      final generation = repository.collectionUndoGeneration;
      await expectLater(
        repository.deleteEmptyCardsWithReceipt(report, preserveNotes: false),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Collection schema cannot safely undo card deletion',
          ),
        ),
      );
      expect(repository.collectionUndoGeneration, generation);
      expect(_snapshot(writer), before);
      await runtime.close();
      expect(_readPhysical(path), before);
    },
  );
}
