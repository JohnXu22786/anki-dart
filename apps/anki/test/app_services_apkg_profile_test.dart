/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/app_services.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_screen.dart' show DeckPickerImportProvider;
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('an unscheduled SQLite APKG cannot cross a profile switch mid-stream', () async {
    final directory = await Directory.systemTemp.createTemp('anki-apkg-profile-');
    String collectionPath(ProfileId id) =>
        path.join(directory.path, '${id.value}.anki2');

    final runtime = CollectionRuntime(
      locationForProfile: (id) async => collectionPath(id),
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (location) => sqlite3.open(location),
        readOnlySnapshot: <T>(bytes, read) async {
          final staging = await directory.createTemp('read-only-');
          try {
            final file = File(path.join(staging.path, 'import.anki2'));
            await file.writeAsBytes(bytes, flush: true);
            final db = sqlite3.open(file.path, mode: OpenMode.readOnly);
            try {
              return await read(db);
            } finally {
              db.close();
            }
          } finally {
            await staging.delete(recursive: true);
          }
        },
      ),
    );
    addTearDown(() async {
      await runtime.close();
      await directory.delete(recursive: true);
    });

    Future<void> open(ProfileId id) async {
      await runtime.switchProfile(id, () async {});
      await runtime.openOrCreate(
        id,
        callbacks: (storage) => appCollectionOpenCallbacks(
          storage,
          AppLocalizationsEn(),
        ),
      );
    }

    List<Object?> snapshot(ProfileId id) {
      final db = sqlite3.open(collectionPath(id), mode: OpenMode.readOnly);
      try {
        return [
          for (final table in ['notes', 'cards', 'revlog', 'decks'])
            [for (final row in db.select('SELECT * FROM $table ORDER BY id'))
              row.values.toList()],
        ];
      } finally {
        db.close();
      }
    }

    const source = ProfileId('source');
    const old = ProfileId('initial');
    const next = ProfileId('replacement');
    await open(source);
    final sourceStorage = runtime.storage!;
    final basic = (await sourceStorage.getNotetypesByIds(
      await sourceStorage.getAllNotetypeIds(),
    )).firstWhere((type) => type.name == 'Basic');
    final note = models.Note.newNote(basic, randomU64: () => BigInt.from(11));
    note.setField(0, 'Unscheduled import test');
    note.setField(1, 'No review history');
    note.prepareForUpdate(basic, normalizeText: false);
    await sourceStorage.addNote(note);
    await sourceStorage.addCard(models.Card.newCard(
      noteId: note.id,
      templateIdx: 0,
      deckId: Int64.ONE,
      due: 1,
    ));
    await runtime.close();
    final bytes = ApkgPackageBuilder.build(
      collectionDatabase: await File(collectionPath(source)).readAsBytes(),
      compatibilityDatabase: await File(collectionPath(source)).readAsBytes(),
      legacy: true,
    );

    await open(next);
    await runtime.close();
    final nextBefore = snapshot(next);
    await open(old);
    await runtime.close();
    final oldBefore = snapshot(old);
    await open(old);
    final app = AppServices(
      startup: _UnusedStartup(),
      profiles: _UnusedProfiles(),
      collections: runtime,
    );
    final repo = app.deckPicker as DeckPickerImportProvider;
    final streamStarted = Completer<void>();
    final finishStream = Completer<void>();
    final pending = repo.importFile(ImportFile.fromByteStream(
      name: 'unscheduled.apkg',
      size: bytes.length,
      byteStream: (() async* {
        yield bytes.sublist(0, 1);
        streamStarted.complete();
        await finishStream.future;
        yield bytes.sublist(1);
      })(),
    ));
    final rejected = expectLater(
      pending,
      throwsA(isA<StateError>().having(
        (error) => error.message, 'reason', contains('active collection changed'),
      )),
    );
    await streamStarted.future;
    try {
      await open(next);
      expect(runtime.openProfileId, next);
      expect(identical(app.deckPicker, repo), isTrue);
    } finally {
      finishStream.complete();
    }
    await rejected;
    await runtime.close();
    expect(snapshot(old), oldBefore);
    expect(snapshot(next), nextBefore);

    // The identical package really is importable, and requires no scheduling
    // callback. An invalid fixture could otherwise hide a wrong-profile write.
    await open(next);
    expect(await repo.importFile(ImportFile.fromBytes(
      name: 'unscheduled.apkg',
      bytes: bytes,
    )), contains('Imported 1 new notes'));
    await runtime.close();
    final afterControl = snapshot(next);
    expect(afterControl[0], hasLength(1));
    expect(afterControl[1], hasLength(1));
    expect(afterControl[2], isEmpty);
    expect(snapshot(old), oldBefore);
  });
}

final class _UnusedStartup implements StartupService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _UnusedProfiles implements ProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
