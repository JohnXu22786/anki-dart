/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io' as io;

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  late io.Directory directory;
  late CollectionRuntime runtime;
  late CollectionSqliteStorage storage;
  late sqlite.Database database;
  late BigInt cardId;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    directory = await io.Directory.systemTemp.createTemp('anki-card-info-');
    runtime = CollectionRuntime(
      locationForProfile: (_) async => '${directory.path}/collection.anki2',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (location) => database = sqlite.sqlite3.open(location),
      ),
    );
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (value) =>
          appCollectionOpenCallbacks(value, AppLocalizationsEn()),
    );
    storage = runtime.storage!;
    final basic = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((value) => value.name == 'Basic');
    final note = models.Note.newNote(basic, randomU64: () => BigInt.one)
      ..setField(0, 'Front value');
    note.setField(1, 'Back value');
    note.prepareForUpdate(basic, normalizeText: false);
    await storage.addNote(note);
    cardId = BigInt.parse('1234567890123456789');
    await storage.addCardIfUnique(
      models.Card(
        id: Int64.parseInt(cardId.toString()),
        noteId: note.id,
        deckId: Int64.ONE,
        due: 11,
        interval: 4,
        reps: 3,
        lapses: 1,
      ),
    );
    storage.revlog.addRevlogEntry(
      models.RevlogEntry(
        id: models.RevlogId(Int64(24000)),
        cardId: Int64.parseInt(cardId.toString()),
        buttonChosen: 3,
        interval: 4,
      ),
    );
  });

  tearDown(() async {
    await runtime.close();
    SharedPreferencesAsyncPlatform.instance = null;
    await directory.delete(recursive: true);
  });

  test('reads exact active-collection card, note, deck, and history without writes', () async {
    final before = _rowCounts(database);
    final controller = CollectionCardBrowserController(runtime);

    final info = await controller.loadCardInfo(cardId);

    expect(info, isNotNull);
    expect(info!.card.id.toString(), cardId.toString());
    expect(info.note.fields, ['Front value', 'Back value']);
    expect(info.deckName, 'Default');
    expect(info.reviewLogs.map((entry) => entry.id.value.toInt()), [24000]);
    expect(_rowCounts(database), before);
  });

  test('returns null for an absent card', () async {
    final controller = CollectionCardBrowserController(runtime);
    expect(await controller.loadCardInfo(BigInt.from(77)), isNull);
  });
}

Map<String, int> _rowCounts(sqlite.Database database) => {
  for (final table in ['cards', 'notes', 'revlog'])
    table:
        database.select('SELECT count(*) FROM $table').single.columnAt(0)
            as int,
};
