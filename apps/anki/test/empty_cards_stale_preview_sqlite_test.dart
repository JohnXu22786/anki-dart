/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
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
  for (final replaceIdentity in [false, true]) {
    testWidgets(
      replaceIdentity
          ? 'Empty Cards rejects changed identities even when the count stays the same'
          : 'Stale Empty Cards confirmation leaves real SQLite rows intact',
      (tester) async {
        final previousPreferences = SharedPreferencesAsyncPlatform.instance;
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final directory = Directory.systemTemp.createTempSync(
          'anki-stale-empty-preview-',
        );
        final strings = AppLocalizationsEn();
        final owner = ProfileId.defaultId;
        final control = ProfileId('stale-empty-control');
        String path(ProfileId id) => '${directory.path}/$id.anki2';
        late Database db;
        final runtime = CollectionRuntime(
          locationForProfile: (id) async => path(id),
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (location) => db = sqlite3.open(location),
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
        final repository = CollectionDeckPickerRepository(runtime);

        Future<void> open(ProfileId profile) async {
          await runtime.switchProfile(profile, () async {});
          await runtime.openOrCreate(
            profile,
            callbacks: (storage) => appCollectionOpenCallbacks(storage, strings),
          );
          expect(runtime.openProfileId, profile);
        }

        var nonce = 0;
        Future<({int note, int card})> seed(String front) async {
          final storage = runtime.storage!;
          final catalog = await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          );
          final basic = catalog.firstWhere((type) => type.name == 'Basic');
          final marker = ++nonce;
          final note = models.Note.newNote(
            basic,
            randomU64: () => BigInt.from(marker),
          );
          note.setField(0, front);
          note.setField(1, 'Fixture answer $marker');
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
          db.execute('INSERT INTO revlog VALUES (?,?,-1,3,9,4,2500,100,1)', [
            1000 + marker,
            card.toInt(),
          ]);
          return (note: note.id.toInt(), card: card.toInt());
        }

        late _Snapshot controlBefore, staleBefore;
        late int firstEmpty, secondEmpty, valid, lateEmpty, firstNote, validNote;
        final newCount = replaceIdentity ? 2 : 3;
        await tester.runAsync(() async {
          await open(control);
          await seed('Nonempty control');
          db.execute('INSERT INTO graves (oid, type, usn) VALUES (?, ?, ?)', [
            7001, 2, 18,
          ]);
          await runtime.close();
          controlBefore = _readPhysical(path(control));
          await open(owner);
          final first = await seed('');
          firstNote = first.note;
          firstEmpty = first.card;
          secondEmpty = (await seed('')).card;
          final nonempty = await seed('Nonempty owner');
          validNote = nonempty.note;
          valid = nonempty.card;
          db.execute('INSERT INTO graves (oid, type, usn) VALUES (?, ?, ?)', [
            7002, 2, 19,
          ]);
          final report = await repository.loadEmptyCards();
          expect(
            report.notes.expand((note) => note.cardIds.map((id) => id.toInt())),
            unorderedEquals([firstEmpty, secondEmpty]),
          );
        });

        Widget picker() => MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: DeckPickerScreen(repository: repository, profileId: '$owner'),
        );
        Future<void> reach(Finder target, {bool hitTestable = true}) async {
          final match = hitTestable ? target.hitTestable() : target;
          for (
            var frame = 0;
            frame < 100 && match.evaluate().isEmpty;
            frame++
          ) {
            await tester.pump(const Duration(milliseconds: 25));
            await tester.runAsync(() => Future<void>.delayed(Duration.zero));
          }
          expect(match, findsOneWidget);
        }
        Future<void> tap(Finder target) async {
          await reach(target);
          await tester.tap(target.hitTestable());
          await tester.pump();
        }

        final entry = find.byKey(const ValueKey('deck-picker-empty-cards'));
        final confirm = find.widgetWithText(FilledButton, strings.emptyCardsDelete);
        Finder deleteCount(int count) => find.ancestor(
          of: find.text('${strings.emptyCardsDelete} ($count)'),
          matching: find.byWidgetPredicate((widget) => widget is FilledButton),
        );
        final staleFailure = find.descendant(
          of: find.byType(SnackBar),
          matching: find.text(strings.emptyCardsDeleteFailed),
        );
        Finder reportedCard(int id) =>
            find.text('${strings.emptyCardsDelete} (1): $id');

        await tester.pumpWidget(picker());
        await tap(entry);
        await reach(reportedCard(firstEmpty), hitTestable: false);
        expect(reportedCard(secondEmpty), findsOneWidget);
        await tap(deleteCount(2));
        await reach(confirm);
        await tester.runAsync(() async {
          if (replaceIdentity) {
            final storage = runtime.storage!;
            final original = (await storage.getNote(Int64(firstNote)))!;
            final catalog = await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            );
            final basic = catalog.firstWhere((type) => type.name == 'Basic');
            original.setField(0, 'A is now renderable');
            original.prepareForUpdate(basic, normalizeText: false);
            await storage.updateNote(original);
            expect(await storage.getCard(Int64(firstEmpty)), isNotNull);
          }
          lateEmpty = (await seed('')).card;
          final report = await repository.loadEmptyCards();
          final ids = report.notes
              .expand((note) => note.cardIds.map((id) => id.toInt()))
              .toList();
          expect(ids, hasLength(newCount));
          expect(
            ids,
            unorderedEquals([
              if (!replaceIdentity) firstEmpty,
              secondEmpty,
              lateEmpty,
            ]),
          );
          staleBefore = _snapshot(db);
          expect(staleBefore['cards'], hasLength(4));
          expect(staleBefore['revlog'], hasLength(4));
        });
        expect(confirm, findsOneWidget);
        await tap(confirm);
        await reach(staleFailure, hitTestable: false);
        await reach(reportedCard(lateEmpty), hitTestable: false);
        await reach(deleteCount(newCount));
        expect(reportedCard(secondEmpty), findsOneWidget);
        expect(
          reportedCard(firstEmpty),
          replaceIdentity ? findsNothing : findsOneWidget,
        );
        expect(_snapshot(db), staleBefore);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await runtime.close();
          expect(_readPhysical(path(owner)), staleBefore);
          expect(_readPhysical(path(control)), controlBefore);
          await open(owner);
        });

        await tester.pumpWidget(picker());
        await tap(entry);
        await tap(deleteCount(newCount));
        await tap(confirm);
        await reach(
          find.widgetWithText(
            SnackBarAction,
            strings.collectionOperationUndo(
              strings.collectionUndoLabelDeleteCards,
            ),
          ),
        );
        expect(find.text(strings.emptyCardsDeletedCount(newCount)), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          await runtime.close();
          final after = _readPhysical(path(owner));
          final keepCards = {if (replaceIdentity) firstEmpty, valid};
          final keepNotes = {if (replaceIdentity) firstNote, validNote};
          expect(
            after['cards'],
            staleBefore['cards']!.where((row) => keepCards.contains(row.first)).toList(),
          );
          expect(
            after['notes'],
            staleBefore['notes']!.where((row) => keepNotes.contains(row.first)).toList(),
          );
          // SQLite preserves review history and records one grave per
          // removed card and orphaned note. The control file never changes.
          expect(after['revlog'], staleBefore['revlog']);
          final removedCards = staleBefore['cards']!
              .map((row) => row.first)
              .where((id) => !keepCards.contains(id));
          final removedNotes = staleBefore['notes']!
              .map((row) => row.first)
              .where((id) => !keepNotes.contains(id));
          expect(
            after['graves'],
            unorderedEquals(<List<Object?>>[
              ...staleBefore['graves']!,
              for (final id in removedCards) [id, 0, -1],
              for (final id in removedNotes) [id, 1, -1],
            ]),
          );
          expect(_readPhysical(path(control)), controlBefore);
        });
      },
    );
  }
}
