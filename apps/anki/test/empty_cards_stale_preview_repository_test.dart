/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart' as rendering;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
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

Iterable<int> _reportedCards(rendering.EmptyCardsReport report) =>
    report.notes.expand((note) => note.cardIds.map((id) => id.toInt()));

void main() {
  for (final replaceIdentity in [false, true]) {
    final scenario = replaceIdentity
        ? 'same count, different cards'
        : 'count grows';
    test(
      'SQLite stale Empty Cards repository: $scenario',
      () async {
        final directory = Directory.systemTemp.createTempSync(
          'anki-stale-empty-repository-',
        );
        final strings = AppLocalizationsEn();
        final owner = ProfileId.defaultId;
        final control = ProfileId('stale-empty-control');
        String path(ProfileId profile) => '${directory.path}/$profile.anki2';
        late Database db;
        final runtime = CollectionRuntime(
          locationForProfile: (id) async => path(id),
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (location) => db = sqlite3.open(location),
          ),
        );
        var nativeCompletionUnconfirmed = false;
        Future<T> phase<T>(String name, Future<T> Function() work) async {
          const limit = Duration(seconds: 8);
          try {
            return await Future<T>.sync(work).timeout(limit);
          } on TimeoutException {
            // Timeout does not cancel the underlying storage work. Leave this
            // disposable directory to the runner if completion is unconfirmed.
            nativeCompletionUnconfirmed = true;
            throw TimeoutException('A20-15 $scenario: $name', limit);
          }
        }

        addTearDown(() async {
          if (nativeCompletionUnconfirmed) return;
          await phase('close fixture during cleanup', runtime.close);
          directory.deleteSync(recursive: true);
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
          final basic = catalog.firstWhere(
            (type) => type.name == strings.collectionBasic,
          );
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

        await phase('seed and physically close control', () async {
          await open(control);
          await seed('Nonempty control');
          db.execute('INSERT INTO graves (oid, type, usn) VALUES (?, ?, ?)', [
            7001,
            2,
            18,
          ]);
          await runtime.flushPendingWrites();
          await runtime.close();
        });
        final controlBefore = _readPhysical(path(control));
        await phase('open owner', () => open(owner));
        final fixtures = await phase(
          'seed owner A, B, and nonempty card',
          () async {
            final a = await seed('');
            final b = await seed('');
            final valid = await seed('Nonempty owner');
            db.execute('INSERT INTO graves (oid, type, usn) VALUES (?, ?, ?)', [
              7002,
              2,
              19,
            ]);
            return (a: a, b: b, valid: valid);
          },
        );
        final stale = await phase(
          'capture original preview',
          repository.loadEmptyCards,
        );
        expect(
          _reportedCards(stale),
          unorderedEquals([fixtures.a.card, fixtures.b.card]),
        );

        final c = await phase('apply lawful mutation after capture', () async {
          if (replaceIdentity) {
            final storage = runtime.storage!;
            final a = (await storage.getNote(Int64(fixtures.a.note)))!;
            final catalog = await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            );
            final basic = catalog.firstWhere(
              (type) => type.name == strings.collectionBasic,
            );
            a.setField(0, 'A is now renderable');
            a.prepareForUpdate(basic, normalizeText: false);
            await storage.updateNote(a);
            expect(await storage.getCard(Int64(fixtures.a.card)), isNotNull);
          }
          final added = await seed('');
          await runtime.flushPendingWrites();
          return added;
        });
        final expectedCards = [
          if (!replaceIdentity) fixtures.a.card,
          fixtures.b.card,
          c.card,
        ];
        final expectedNotes = [
          if (!replaceIdentity) fixtures.a.note,
          fixtures.b.note,
          c.note,
        ];
        final current = await phase(
          'capture lawful current report',
          repository.loadEmptyCards,
        );
        expect(_reportedCards(current), unorderedEquals(expectedCards));
        expect(_reportedCards(current), hasLength(replaceIdentity ? 2 : 3));
        final lawful = _snapshot(db);
        expect(lawful['cards'], hasLength(4));
        expect(lawful['notes'], hasLength(4));
        expect(lawful['revlog'], hasLength(4));
        expect(lawful['graves'], [
          [7002, 2, 19],
        ]);
        expect(_readPhysical(path(control)), controlBefore);
        final generationBefore = repository.collectionUndoGeneration;
        await phase('reject exact stale report', () async {
          await expectLater(
            repository.deleteEmptyCardsWithReceipt(stale, preserveNotes: false),
            throwsA(
              isA<StateError>().having(
                (error) => error.message,
                'message',
                'Empty-card report changed; reload before deleting.',
              ),
            ),
          );
        });
        expect(repository.collectionUndoGeneration, generationBefore);
        expect(_snapshot(db), lawful);
        expect(_readPhysical(path(control)), controlBefore);

        await phase('close after stale rejection', runtime.close);
        expect(_readPhysical(path(owner)), lawful);
        expect(_readPhysical(path(control)), controlBefore);

        await phase('reopen owner for fresh report', () => open(owner));
        expect(_snapshot(db), lawful);
        final fresh = await phase(
          'capture fresh preview',
          repository.loadEmptyCards,
        );
        expect(_reportedCards(fresh), unorderedEquals(expectedCards));
        final receipt = await phase(
          'confirm fresh report with real receipt',
          () => repository.deleteEmptyCardsWithReceipt(
            fresh,
            preserveNotes: false,
          ),
        );
        expect(receipt.count, expectedCards.length);
        expect(receipt.persistenceUnconfirmed, isFalse);
        expect(receipt.canUndo?.call(), isTrue);
        final after = _snapshot(db);
        expect(
          after['cards'],
          lawful['cards']!
              .where((row) => !expectedCards.contains(row.first))
              .toList(),
        );
        expect(
          after['notes'],
          lawful['notes']!
              .where((row) => !expectedNotes.contains(row.first))
              .toList(),
        );
        expect(after['cards']!.map((row) => row.first), unorderedEquals([
          if (replaceIdentity) fixtures.a.card,
          fixtures.valid.card,
        ]));
        expect(after['notes']!.map((row) => row.first), unorderedEquals([
          if (replaceIdentity) fixtures.a.note,
          fixtures.valid.note,
        ]));
        expect(after['revlog'], lawful['revlog']);
        expect(
          after['graves'],
          unorderedEquals(<List<Object?>>[
            ...lawful['graves']!,
            for (final id in expectedCards) [id, 0, -1],
            for (final id in expectedNotes) [id, 1, -1],
          ]),
        );
        expect(_readPhysical(path(control)), controlBefore);

        await phase('close after fresh deletion', runtime.close);
        expect(_readPhysical(path(owner)), after);
        expect(_readPhysical(path(control)), controlBefore);
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }
}
