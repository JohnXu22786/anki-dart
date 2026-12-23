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
import 'package:anki_backend_protocol/anki/import_export.pbenum.dart' as csv;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
// Match the production collation on the independent read-only connections.
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

final class _CsvPicker implements ImportFilePicker {
  String rows = '';

  @override
  Future<ImportFile?> pickImportFile() async => ImportFile.fromBytes(
    name: 'row-decks.csv',
    bytes: utf8.encode('#deck column:2\n$rows'),
  );
}

void main() {
  testWidgets(
    'SQLite CSV preview checks row deck names, retains atomicity and rejects stale destinations',
    (tester) async {
      final originalPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final directory = Directory.systemTemp.createTempSync('anki-csv-decks-');
      final strings = AppLocalizationsEn();
      final target = ProfileId.defaultId;
      final control = ProfileId('csv-row-deck-control');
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
      final picker = _CsvPicker();
      var ioUnconfirmed = false;
      addTearDown(() {
        SharedPreferencesAsyncPlatform.instance = originalPreferences;
      });

      Future<void> real(String stage, Future<void> Function() action) async {
        final done = await tester.runAsync(() async {
          ioUnconfirmed = true;
          await Future<void>.sync(action)
              .whenComplete(() => ioUnconfirmed = false)
              .timeout(
                const Duration(seconds: 8),
                onTimeout: () =>
                    throw StateError('SQLite did not finish: $stage'),
              );
          return true;
        });
        expect(done, isTrue, reason: stage);
      }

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
        )
          ..setField(0, marker)
          ..setField(1, 'Original $marker')
          ..prepareForUpdate(basic, normalizeText: false);
        await storage.addNote(note);
        final card = await storage.addCard(
          models.Card.newCard(
            noteId: note.id,
            templateIdx: 0,
            deckId: Int64.ONE,
            due: 0,
          ),
        );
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

      Map<String, List<List<Object?>>> rows(Database db) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid, type'),
        ])
          table: [
            for (final row in db.select('SELECT * FROM $table ORDER BY $order'))
              row.values.toList(),
          ],
      };

      Map<String, List<List<Object?>>> onDisk(ProfileId profile) {
        final db = sqlite3.open(path(profile), mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(db);
          return rows(db);
        } finally {
          db.close();
        }
      }

      var testFailed = false;
      try {
        late Map<String, List<List<Object?>>> beforeTarget;
        late Map<String, List<List<Object?>>> beforeControl;
        late Int64 left;
        late Int64 right;
        await real('seed both actual SQLite collections and ordinary decks', () async {
          await seed(control, 'Control card', 2);
          await seed(target, 'Original target card', 1);
          await open(target);
          await repository.createDeck('Left::Child');
          await repository.createDeck('Right');
          await repository.buildFilteredDeck(
            const FilteredDeckRequest(
              name: 'Filtered',
              search1: 'deck:Right',
              limit1: '10',
              order1: 0,
              search2: '',
              limit2: '10',
              order2: 0,
              secondFilterEnabled: false,
              shouldReschedule: false,
              delayAgain: '60',
              delayHard: '600',
              delayGood: '0',
              allowEmpty: true,
            ),
          );
          final storage = runtime.storage!;
          left = storage.csvDecks['Left::Child']!;
          right = storage.csvDecks['Right']!;
          expect(
            storage.decks
                .getAllDecks()
                .singleWhere((deck) => deck.name == 'Filtered')
                .configId,
            isNull,
          );
          expect(storage.csvDecks.containsKey('Filtered'), isFalse);
          beforeTarget = rows(active);
          beforeControl = onDisk(control);
          expect(beforeControl['revlog'], hasLength(1));
          expect(beforeTarget['revlog'], hasLength(1));
        });

        final messengerKey = GlobalKey<ScaffoldMessengerState>();
        await tester.pumpWidget(
          MaterialApp(
            scaffoldMessengerKey: messengerKey,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: DeckPickerScreen(
              repository: repository,
              profileId: target.value,
              importFilePicker: picker,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final title = find.text(strings.csvPreviewTitle);
        final submit = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, strings.csvPreviewSubmit),
        );
        final cancel = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, strings.deckPickerCancel),
        );
        final progress = find.text(strings.importInProgress, skipOffstage: false);
        bool enabled() => tester.widget<FilledButton>(submit).onPressed != null;

        Future<void> pumpUntil(bool Function() predicate, String stage) async {
          final elapsed = Stopwatch()..start();
          while (!predicate() && elapsed.elapsed < const Duration(seconds: 5)) {
            await tester.pump(const Duration(milliseconds: 16));
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
          expect(predicate(), isTrue, reason: stage);
          await tester.pump(const Duration(milliseconds: 350));
        }

        Future<void> preview(String csvRows) async {
          picker.rows = csvRows;
          await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
          await tester.pumpAndSettle();
          await real('open actual Deck Picker CSV preview', () async {
            await tester.tap(find.text('Import'));
            await pumpUntil(() => title.evaluate().isNotEmpty, 'CSV preview');
          });
          expect(title, findsOneWidget);
        }

        Future<void> finish(Finder action) async {
          final route = ModalRoute.of(tester.element(progress))!;
          await real('finish actual CSV UI workflow', () async {
            var finished = false;
            final done = route.completed.then((_) => finished = true);
            await tester.tap(action);
            await pumpUntil(() => finished, 'CSV progress route did not complete');
            await done;
          });
          expect(title, findsNothing);
        }

        Future<void> clearObservedSnackBars() async {
          messengerKey.currentState!.clearSnackBars();
          await tester.pumpAndSettle();
        }

        Future<void> waitForRejection(String notice) async {
          final error = find.text(notice);
          await real('surface expected CSV rejection', () async {
            await pumpUntil(
              () => error.evaluate().length == 1,
              'No matching CSV rejection notice: $notice',
            );
          });
        }

        void checkError(int row) {
          expect(enabled(), isFalse);
          expect(
            find.text('${strings.csvDeckColumn}: ${strings.csvDestinationError(row)}'),
            findsOneWidget,
          );
        }

        // The fourth data row is not in the three-row preview excerpt.
        for (final (cell, row) in [('Unknown', 4), ('  ', 4), ('Filtered', 4)]) {
          await preview(
            'Test 1,Left::Child,back 1\n'
            'Test 2,Right,back 2\n'
            'Test 3,Right,back 3\n'
            'Test 4,$cell,back 4\n',
          );
          checkError(row);
          await finish(cancel);
          expect(rows(active), beforeTarget);
        }

        // A change of separator replaces the row issue from the prior parse.
        await preview(
          'Left front; Left::Child ;left back\n'
          'Right front;Right;right back\n',
        );
        checkError(1);
        final delimiter = find.byWidgetPredicate(
          (widget) => widget is DropdownButtonFormField<csv.CsvMetadata_Delimiter>,
        );
        await real('select semicolon and wait for a new valid preview', () async {
          await tester.ensureVisible(delimiter);
          await tester.tap(delimiter);
          final semicolon = find.text(strings.csvPreviewSemicolon).hitTestable();
          await pumpUntil(
            () => semicolon.evaluate().length == 1,
            'Hit-testable semicolon option',
          );
          await tester.tap(semicolon);
          await pumpUntil(
            () => submit.evaluate().length == 1 &&
                enabled() &&
                find.textContaining(strings.csvDestinationError(1))
                    .evaluate()
                    .isEmpty,
            'Semicolon preview replaced the old issue and reenabled Import',
          );
        });
        expect(enabled(), isTrue);
        expect(find.textContaining(strings.csvDestinationError(1)), findsNothing);
        await finish(submit);
        final success = find.text(strings.importComplete('2 new, 0 updated'));
        expect(success, findsOneWidget);
        // Clear only the already-verified success, otherwise ScaffoldMessenger
        // can queue a stale-destination error behind it.
        await clearObservedSnackBars();
        expect(success, findsNothing);

        late Map<String, List<List<Object?>>> afterImport;
        await real('close and independently reopen successfully imported target', () async {
          await runtime.close();
          afterImport = onDisk(target);
          expect(afterImport['notes'], hasLength(beforeTarget['notes']!.length + 2));
          expect(afterImport['cards'], hasLength(beforeTarget['cards']!.length + 2));
          for (final table in ['notes', 'cards']) {
            final original = beforeTarget[table]!;
            final ids = original.map((row) => row.first).toSet();
            expect(
              afterImport[table]!.where((row) => ids.contains(row.first)).toList(),
              original,
            );
          }
          expect(afterImport['revlog'], beforeTarget['revlog']);
          expect(afterImport['graves'], beforeTarget['graves']);
          expect(onDisk(control), beforeControl);
          final db = sqlite3.open(path(target), mode: OpenMode.readOnly);
          try {
            registerUnicaseCollation(db);
            final assigned = db.select(
              'SELECT notes.sfld, cards.did FROM notes '
              'JOIN cards ON cards.nid = notes.id '
              "WHERE notes.sfld IN ('Left front', 'Right front') ORDER BY notes.sfld",
            );
            expect([
              for (final row in assigned) (row['sfld'], row['did']),
            ], [('Left front', left.toInt()), ('Right front', right.toInt())]);
          } finally {
            db.close();
          }
          await open(target);
        });
        await tester.pumpAndSettle();

        for (final remove in [false, true]) {
          await preview('Must not write,Left::Child,back\nNor this,Right,back\n');
          expect(enabled(), isTrue);
          late Map<String, List<List<Object?>>> afterDeckEdit;
          await real('change the approved ordinary deck while confirmation is open', () async {
            final storage = runtime.storage!;
            final old = storage.csvDecks['Right']!;
            if (remove) {
              // Ensure deleting Right cannot reset the maximum allocated ID.
              await repository.createDeck('ID allocation fence');
              await storage.removeDeckAndChildren(old);
            } else {
              expect(await storage.renameDeck(old, 'Renamed Right'), isTrue);
            }
            await repository.createDeck('Right');
            expect(storage.csvDecks['Right'], isNot(old));
            afterDeckEdit = rows(active);
          });
          await finish(submit);
          expect(rows(active), afterDeckEdit, reason: 'stale target wrote rows');
          await waitForRejection(strings.csvDestinationError(2));
          expect(rows(active), afterDeckEdit);
          await real('reopen after rejected stale CSV and compare both owners', () async {
            await runtime.close();
            expect(onDisk(target), afterDeckEdit);
            expect(onDisk(control), beforeControl);
            await open(target);
          });
          await clearObservedSnackBars();
        }

        // Re-select the same profile through the real lifecycle. Storage and
        // visible profile stay identical, but the captured lifecycle expires.
        final sameStorage = runtime.storage!;
        final oldLifecycle = runtime.pendingCollectionLifecycle;
        final beforeSameOwnerAttempt = rows(active);
        await preview('Stale same owner,Left::Child,back\nNor this,Right,back\n');
        expect(enabled(), isTrue);
        await real('reselect the same owner while its old preview is open', () async {
          await runtime.switchProfile(target, () async {});
          expect(runtime.openProfileId, target);
          expect(runtime.storage, same(sameStorage));
          expect(runtime.pendingCollectionLifecycle, isNot(same(oldLifecycle)));
        });
        await finish(submit);
        expect(rows(active), beforeSameOwnerAttempt, reason: 'stale owner wrote rows');
        await waitForRejection(strings.importFailed);
        expect(rows(active), beforeSameOwnerAttempt);
        await real('reopen after rejecting stale same-owner approval', () async {
          await runtime.close();
          expect(onDisk(target), beforeSameOwnerAttempt);
          expect(onDisk(control), beforeControl);
        });
      } on Object {
        testFailed = true;
        rethrow;
      } finally {
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          for (var frame = 0;
              tester.binding.hasScheduledFrame && frame < 20;
              frame++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          expect(tester.binding.hasScheduledFrame, isFalse);
          if (!ioUnconfirmed) {
            await real('close unmounted CSV fixture', runtime.close);
            directory.deleteSync(recursive: true);
          }
        } on Object {
          if (!testFailed) rethrow;
          // Preserve the earlier assertion and retain unconfirmed SQLite files.
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
