/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/note_editor_screen.dart' show NoteEditorContent;
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/import_file.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/deck_options_editor.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetype_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config_proto;
import 'package:anki_backend_protocol/anki/import_export.pb.dart'
    as import_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart' show DirectoryCollectionMediaStorage;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart' show Locale;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';

void main() {
  test('legacy deck mid parses exact numeric Int64 JSON tokens', () {
    expect(
      legacyDeckNotetypeIdFromJsonBytes(
        utf8.encode('{"nested":{"mid":7},"mid":9007199254740993}'),
      ),
      Int64.parseInt('9007199254740993'),
    );
    expect(
      legacyDeckNotetypeIdFromJsonBytes(
        utf8.encode('{"mid":"9007199254740993"}'),
      ),
      Int64.parseInt('9007199254740993'),
    );
    expect(
      legacyDeckNotetypeIdFromJsonBytes(utf8.encode('{"nested":{"mid":7}}')),
      isNull,
    );
    expect(
      legacyDeckNotetypeIdFromJsonBytes(utf8.encode('{"mid"::7}')),
      isNull,
    );
  });

  late io.Directory directory;
  late CollectionRuntime runtime;
  late sqlite.Database liveDb;
  late SharedPreferencesAsync preferences;
  var flushFails = false;
  var flushCalls = 0;

  setUp(() async {
    flushFails = false;
    flushCalls = 0;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = SharedPreferencesAsync();
    directory = await io.Directory.systemTemp.createTemp('anki-note-editor-');
    runtime = CollectionRuntime(
      locationForProfile: (_) async => '${directory.path}/collection.anki2',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (filename) {
          liveDb = sqlite.sqlite3.open(filename);
          return liveDb;
        },
        mediaStorage: DirectoryCollectionMediaStorage(
          io.Directory("${directory.path}/media")..createSync(),
        ),
        flush: () {
          flushCalls++;
          if (flushFails) throw StateError('test flush failed');
        },
      ),
    );
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
  });

  tearDown(() async {
    await runtime.close();
    SharedPreferencesAsyncPlatform.instance = null;
    await directory.delete(recursive: true);
  });

  Map<String, Object> physical(sqlite.Database db) => {
    for (final (table, order) in [
      ('notes', 'id'),
      ('cards', 'id'),
      ('revlog', 'id'),
      ('graves', 'oid,type'),
      ('fields', 'ntid,ord'),
      ('templates', 'ntid,ord'),
      ('notetypes', 'id'),
    ])
      table: [
        for (final row in db.select('SELECT * FROM $table ORDER BY $order'))
          row.values.toList(),
      ],
  };

  Map<String, Object> coldPhysical(String path) {
    expect(runtime.storage, isNull);
    final db = sqlite.sqlite3.open(path, mode: sqlite.OpenMode.readOnly);
    try {
      registerUnicaseCollation(db);
      return physical(db);
    } finally {
      db.close();
    }
  }

  test('synthetic legacy field locale metadata is projected without rewriting bytes', () async {
    final storage = runtime.storage!;
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final basic = types.firstWhere((type) => type.name == 'Basic');
    final cloze = types.firstWhere((type) => type.name == 'Cloze');
    final id = basic.id.value;
    final path = '${directory.path}/collection.anki2';
    final first = basic.fields[0].config.deepCopy()
      ..other = utf8.encode(
        '{"ad-hint-locale":"en-US","unrelated":9007199254740995}',
      );
    final second = basic.fields[1].config.deepCopy()
      ..other = utf8.encode('{"ad-hint-locale":"zh-Hant-TW"}');
    // Use a fresh field identity rather than cloning another field's ID.
    final existingIds = {first.id, second.id};
    expect(existingIds, hasLength(2));
    var thirdId = Int64.ONE;
    while (existingIds.contains(thirdId)) {
      thirdId += Int64.ONE;
    }
    final third = NoteField.newField(
      'Extra',
      randomU64: () => BigInt.from(thirdId.toInt()),
    ).config;
    expect({first.id, second.id, third.id}, hasLength(3));
    final invalid = cloze.fields.first.config.deepCopy()
      ..other = utf8.encode('{"ad-hint-locale":"en-US-u-ca-gregory"}');
    await runtime.close();
    final seed = sqlite.sqlite3.open(path);
    try {
      registerUnicaseCollation(seed);
      for (final (ord, config) in [(0, first), (1, second)]) {
        seed.execute('UPDATE fields SET config=? WHERE ntid=? AND ord=?', [
          Uint8List.fromList(config.writeToBuffer()),
          id.toInt(),
          ord,
        ]);
      }
      seed.execute(
        'INSERT INTO fields (ntid,ord,name,config) VALUES (?,?,?,?)',
        [id.toInt(), 2, 'Extra', Uint8List.fromList(third.writeToBuffer())],
      );
      seed.execute('UPDATE fields SET config=? WHERE ntid=? AND ord=0', [
        Uint8List.fromList(invalid.writeToBuffer()),
        cloze.id.value.toInt(),
      ]);
    } finally {
      seed.close();
    }
    Future<void> reopen() async {
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
    }

    await reopen();
    final live = runtime.storage!;
    final note = Note(notetypeId: id, fields: ['Front', '背面', 'Extra']);
    // A fresh real deck has no remembered note type overriding curModel.
    final deck = live.decks.addDeck(
      Deck(
        name: 'Locale fixture',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
      ),
    );
    await live.selectDeck(deck.id);
    await live.addNoteToDeck(note, deck.id);
    final control = Note(
      notetypeId: cloze.id.value,
      fields: [
        for (var i = 0; i < cloze.fields.length; i++)
          if (i == 0) '{{c1::Control}}' else 'Keep',
      ],
    );
    await live.addNoteToDeck(control, deck.id);
    await live.writeCollectionConfigInt64('curModel', id);
    expect(live.readCollectionConfigInt64('curModel'), id);
    await runtime.flushPendingWrites();
    final controlCardIds = await live.allCardIdsOfNoteInTemplateOrder(
      control.id,
    );
    expect(controlCardIds, isNotEmpty);
    Future<void> verifyFieldConfigs() async {
      final types = await runtime.storage!.getNotetypesByIds([
        basic.id,
        cloze.id,
      ]);
      final basicFields = types
          .singleWhere((type) => type.id.value == id)
          .fields;
      expect(basicFields.map((field) => field.name), [
        'Front',
        'Back',
        'Extra',
      ]);
      expect(basicFields.map((field) => field.config.id), [
        first.id,
        second.id,
        third.id,
      ]);
      expect(basicFields.map((field) => field.config.writeToBuffer()), [
        first.writeToBuffer(),
        second.writeToBuffer(),
        third.writeToBuffer(),
      ]);
      final clozeFields = types
          .singleWhere((type) => type.id.value == cloze.id.value)
          .fields;
      expect(clozeFields.first.config.writeToBuffer(), invalid.writeToBuffer());
    }

    Map<String, Object> controlRows() => {
      'note': liveDb
          .select('SELECT * FROM notes WHERE id=?', [control.id.toInt()])
          .map((row) => row.values.toList())
          .toList(),
      'cards': liveDb
          .select('SELECT * FROM cards WHERE nid=? ORDER BY id', [
            control.id.toInt(),
          ])
          .map((row) => row.values.toList())
          .toList(),
    };

    await verifyFieldConfigs();
    final unchangedControl = controlRows();
    expect(unchangedControl['note'], hasLength(1));
    expect(unchangedControl['cards'], hasLength(controlCardIds.length));
    final before = physical(liveDb);
    final controller = CollectionCardBrowserController(runtime);
    const expected = [
      Locale('en', 'US'),
      Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'TW',
      ),
      null,
    ];
    final content = await controller.loadNote(note.id);
    expect(content.fieldInputLocales, expected);
    expect(content.values, ['Front', '背面', 'Extra']);
    final draft = await controller.loadNewNote();
    expect(draft.notetypeId, id);
    expect(draft.content.fieldInputLocales, expected);
    expect(draft.content.fieldInputIds, [first.id, second.id, third.id]);
    expect(await controller.refreshDraftFieldInputLocales(draft), expected);
    final swappedIds = draft.copyWith(
      deckId: draft.deckId,
      deckName: draft.deckName,
      refreshedContent: NoteEditorContent(
        labels: draft.content.labels,
        values: draft.content.values,
        fieldInputIds: [second.id, first.id, third.id],
        fieldInputLifecycle: draft.content.fieldInputLifecycle,
        fieldInputLocales: expected,
      ),
    );
    expect(await controller.refreshDraftFieldInputLocales(swappedIds), isNull);
    final changed = await controller.changeNewNoteType(
      draft: draft,
      notetypeId: cloze.id.value,
      fields: ['draft', '', ''],
      tags: const [],
    );
    expect(changed.content.fieldInputLocales, [
      for (final _ in changed.content.labels) null,
    ]);
    final restored = await controller.changeNewNoteType(
      draft: changed,
      notetypeId: id,
      fields: changed.content.values,
      tags: const [],
    );
    expect(restored.content.fieldInputLocales, expected);
    expect(physical(liveDb), before);
    await controller.saveNote(note.id, ['Edited', '漢字', 'Extra'], const []);
    await runtime.flushPendingWrites();
    final saved = physical(liveDb);
    for (final table in [
      'fields',
      'templates',
      'notetypes',
      'revlog',
      'graves',
    ]) {
      expect(saved[table], before[table], reason: table);
    }
    expect(controlRows(), unchangedControl);
    await verifyFieldConfigs();
    await runtime.close();
    expect(coldPhysical(path), saved);
    await reopen();
    final reopened = CollectionCardBrowserController(runtime);
    expect(await reopened.refreshDraftFieldInputLocales(draft), isNull);
    final readback = await reopened.loadNote(note.id);
    expect(readback.values, ['Edited', '漢字', 'Extra']);
    expect(readback.fieldInputLocales, expected);
    final reopenedControl = await reopened.loadNote(control.id);
    expect(reopenedControl.values, control.fields);
    expect(reopenedControl.fieldInputLocales, [
      for (final _ in cloze.fields) null,
    ]);
    await verifyFieldConfigs();
    expect(controlRows(), unchangedControl);
    expect(physical(liveDb), saved);
  });

  test(
    'SQLite stock template restore preserves actual field locale metadata',
    () async {
      final storage = runtime.storage!;
      final basic = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).singleWhere((type) => type.name == 'Basic');
      final id = basic.id.value;
      final path = '${directory.path}/collection.anki2';
      final config = basic.fields.first.config.deepCopy()
        ..other = utf8.encode('{"ad-hint-locale":"fr-FR"}');
      await runtime.close();
      final seed = sqlite.sqlite3.open(path);
      try {
        registerUnicaseCollation(seed);
        seed.execute('UPDATE fields SET config=? WHERE ntid=? AND ord=0', [
          Uint8List.fromList(config.writeToBuffer()),
          id.toInt(),
        ]);
      } finally {
        seed.close();
      }
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      final controller = CollectionCardBrowserController(runtime);
      final draft = await controller.duplicateDraft(id);
      const expected = [Locale('fr', 'FR'), null];
      expect(draft.content.fieldInputLocales, expected);
      final actualTemplates = await controller.loadNotetypeTemplates(id);
      expect(actualTemplates.canRestoreStock, isTrue);
      await controller.restoreNotetypeToStock(id);
      expect(await controller.refreshDraftFieldInputLocales(draft), expected);

      // A same-profile reselection rotates the common lifecycle even when
      // the exact storage, note type, field identities and profile survive.
      final sameStorage = runtime.storage;
      final originalLifecycle = runtime.pendingCollectionLifecycle;
      expect(draft.content.fieldInputLifecycle, same(originalLifecycle));
      final entered = Completer<void>();
      final release = Completer<void>();
      // The admitted read yields at SQLite metadata lookup. Invalidate its
      // token synchronously before the continuation can return old metadata.
      final inFlight = controller.refreshDraftFieldInputLocales(draft);
      final switching = runtime.switchProfile(ProfileId.defaultId, () async {
        entered.complete();
        await release.future;
      });
      try {
        await entered.future.timeout(const Duration(seconds: 10));
        expect(await inFlight, isNull);
        expect(runtime.storage, same(sameStorage));
        expect(runtime.openProfileId, ProfileId.defaultId);
        expect(runtime.sqliteViewTransitionPending, isTrue);
        expect(
          runtime.pendingCollectionLifecycle,
          isNot(same(originalLifecycle)),
        );
        expect(await controller.refreshDraftFieldInputLocales(draft), isNull);
      } finally {
        release.complete();
        await switching.timeout(const Duration(seconds: 10));
      }
      expect(runtime.storage, same(sameStorage));
      expect(runtime.openProfileId, ProfileId.defaultId);
      expect(runtime.sqliteViewReady, isTrue);
      expect(runtime.sqliteViewTransitionPending, isFalse);
      expect(await controller.refreshDraftFieldInputLocales(draft), isNull);
      final fresh = await controller.duplicateDraft(id);
      expect(fresh.content.fieldInputIds, draft.content.fieldInputIds);
      expect(
        fresh.content.fieldInputLifecycle,
        same(runtime.pendingCollectionLifecycle),
      );
      expect(await controller.refreshDraftFieldInputLocales(fresh), expected);
      await runtime.flushPendingWrites();
      final after = (await runtime.storage!.getNotetypesByIds([basic.id]))
          .single;
      expect(after.fields.first.config.writeToBuffer(), config.writeToBuffer());
      expect(
        after.fields[1].config.writeToBuffer(),
        basic.fields[1].config.writeToBuffer(),
      );
      expect(liveDb.select('SELECT id FROM notes'), isEmpty);
      expect(liveDb.select('SELECT id FROM cards'), isEmpty);
      expect(liveDb.select('SELECT * FROM revlog'), isEmpty);
      expect(liveDb.select('SELECT * FROM graves'), isEmpty);
      final saved = physical(liveDb);
      final fieldBytes = liveDb
          .select('SELECT config FROM fields WHERE ntid=? ORDER BY ord', [
            id.toInt(),
          ])
          .map((row) => row['config'])
          .toList();
      expect(fieldBytes, [
        config.writeToBuffer(),
        basic.fields[1].config.writeToBuffer(),
      ]);
      await runtime.close();
      expect(coldPhysical(path), saved);
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      final reopened = CollectionCardBrowserController(runtime);
      expect(await reopened.refreshDraftFieldInputLocales(fresh), isNull);
      final reopenedDraft = await reopened.duplicateDraft(id);
      expect(reopenedDraft.content.fieldInputIds, fresh.content.fieldInputIds);
      expect(reopenedDraft.content.fieldInputLocales, expected);
      expect(
        await reopened.refreshDraftFieldInputLocales(reopenedDraft),
        expected,
      );
      expect(physical(liveDb), saved);
    },
  );

  test(
    'SQLite report reads both template sides and CSS from storage',
    () async {
      final storage = runtime.storage!;
      final type = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).first;
      final updated = Notetype.fromProto(type.toProto().deepCopy())
        ..config.css += ' .x{background:url(bg.png)}';
      updated.templates.first.config
        ..qFormat += '<img src="q.png">'
        ..aFormat += '[sound:a.mp3]';
      await storage.updateNotetypeTemplateFormats(
        expected: type,
        edited: updated,
      );
      final report = await CollectionStatisticsMediaProvider(runtime)
          .checkMedia();
      expect(report.missing, containsAll(['bg.png', 'q.png', 'a.mp3']));
    },
  );

  test(
    'Deck Picker Add Card carries the exact selected 64-bit deck ID',
    () async {
      final storage = runtime.storage!;
      final wideDeckId = Int64(9007199254740995);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'Deck Picker wide ID',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      final port = await repository.selectDeckAndCreateNewNotePort(
        DeckPickerDeck(
          id: 42,
          exactId: wideDeckId,
          name: 'Deck Picker wide ID',
        ),
      );

      expect(storage.currentDeckId, wideDeckId);
      expect((await port.loadNewNote()).deckId, wideDeckId);
    },
  );

  test('CSV preview falls back when curModel is unset', () async {
    final storage = runtime.storage!;
    await storage.writeCollectionConfig('curModel', '');
    expect(storage.readCollectionConfigInt64('curModel'), isNull);
    final availableTypes = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    expect(availableTypes, isNotEmpty);

    import_proto.CsvMetadata? preview;
    final result = await CollectionDeckPickerRepository(runtime).importCsv(
      ImportFile.fromBytes(
        name: 'notes.csv',
        bytes: utf8.encode('Front,Back\nfront,back'),
      ),
      configure: (metadata, {required refreshPreview}) async {
        preview = metadata;
        return null;
      },
    );

    expect(result, isNull);
    expect(preview, isNotNull);
    expect(
      availableTypes.map((type) => type.id.value),
      contains(preview!.globalNotetype.id),
    );
  });

  test(
    'FSRS health preference follows Core default and is collection-wide',
    () async {
      final storage = runtime.storage!;
      final firstDeckId = Int64(420);
      final secondDeckId = Int64(421);
      final secondConfigId = Int64(423);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: secondConfigId,
          name: 'Health second preset',
          inner: DeckConfig.defaults().inner,
        ),
      );
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: firstDeckId,
          name: 'Health first',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: secondDeckId,
          name: 'Health second',
          kind: NormalDeckKind(
            deck_proto.Deck_Normal(configId: secondConfigId),
          ),
        ),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      final first = DeckPickerDeck(
        id: 420,
        exactId: firstDeckId,
        name: 'Health first',
      );
      final second = DeckPickerDeck(
        id: 421,
        exactId: secondDeckId,
        name: 'Health second',
      );
      final firstConfigBefore = storage.deckConfigs
          .getDeckConfig(Int64.ONE)!
          .toProto()
          .writeToBuffer();
      final secondConfigBefore = storage.deckConfigs
          .getDeckConfig(secondConfigId)!
          .toProto()
          .writeToBuffer();

      expect(repository.currentPresetFsrsHealthCheckEnabled, isTrue);
      await repository.saveFsrsHealthCheckEnabled(false);
      expect(storage.readCollectionConfig('fsrsHealthCheck'), isFalse);
      expect(repository.currentPresetFsrsHealthCheckEnabled, isFalse);
      await storage.selectDeck(secondDeckId);
      expect(repository.currentPresetFsrsHealthCheckEnabled, isFalse);
      await repository.saveFsrsHealthCheckEnabled(true);
      expect(repository.currentPresetFsrsHealthCheckEnabled, isTrue);
      expect(
        storage.deckConfigs.getDeckConfig(Int64.ONE)!.toProto().writeToBuffer(),
        firstConfigBefore,
      );
      expect(
        storage.deckConfigs
            .getDeckConfig(secondConfigId)!
            .toProto()
            .writeToBuffer(),
        secondConfigBefore,
      );
      expect(first.exactId, firstDeckId);
      expect(second.exactId, secondDeckId);
    },
  );

  test('current-preset compute uses health preference; all-preset optimize does not', () async {
    final storage = runtime.storage!;
    final deckId = Int64(422);
    storage.decks.addOrUpdateDeckWithExistingId(
      Deck(
        id: deckId,
        name: 'Health operations',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
      ),
    );
    await storage.writeCollectionConfig('fsrs', true);
    final deck = DeckPickerDeck(
      id: 422,
      exactId: deckId,
      name: 'Health operations',
    );
    final now = DateTime.utc(2023, 11, 16);
    final timing = storage.timingTodayForNow(now: now);
    for (var cardId = 1; cardId <= 152; cardId++) {
      await storage.addOrUpdateCard(
        Card(
          id: Int64(cardId),
          noteId: Int64(cardId + 1000),
          deckId: deckId,
          ctype: CardType.review,
          queue: CardQueue.review,
          interval: 2,
          reps: 2,
        ),
      );
      storage.revlog.addRevlogEntry(
        RevlogEntry(
          id: RevlogId(Int64((timing.nextDayAt - 3 * 86400) * 1000 + cardId)),
          cardId: Int64(cardId),
          buttonChosen: 3,
          interval: 1,
          reviewKind: RevlogReviewKind.learning,
        ),
      );
      storage.revlog.addRevlogEntry(
        RevlogEntry(
          id: RevlogId(Int64((timing.nextDayAt - 2 * 86400) * 1000 + cardId)),
          cardId: Int64(cardId),
          buttonChosen: cardId.isEven ? 1 : 3,
          interval: 1,
          reviewKind: RevlogReviewKind.review,
        ),
      );
      storage.revlog.addRevlogEntry(
        RevlogEntry(
          id: RevlogId(Int64((timing.nextDayAt - 86400) * 1000 + cardId)),
          cardId: Int64(cardId),
          buttonChosen: cardId.isEven ? 3 : 1,
          interval: 1,
          reviewKind: RevlogReviewKind.review,
        ),
      );
    }
    final repository = CollectionDeckPickerRepository(runtime);

    await repository.saveFsrsHealthCheckEnabled(false);
    final unchecked = await repository
        .computeCurrentPresetFsrsParametersForDeck(
          deck,
          onProgress: (_) {},
          shouldAbort: () => false,
        );
    expect(unchecked.fsrsItems, greaterThan(300));
    expect(unchecked.healthCheckPassed, isNull);

    await repository.saveFsrsHealthCheckEnabled(true);
    final checked = await repository.computeCurrentPresetFsrsParametersForDeck(
      deck,
      onProgress: (_) {},
      shouldAbort: () => false,
    );
    expect(checked.fsrsItems, greaterThan(300));
    expect(checked.healthCheckPassed, isFalse);

    await repository.saveFsrsHealthCheckEnabled(false);
    await repository.optimizeFsrsParametersForDeck(
      deck,
      onProgress: (_) {},
      shouldAbort: () => false,
    );
    expect(storage.readCollectionConfig('fsrsHealthCheck'), isFalse);
  });

  test(
    'Deck Options gates all-preset optimization and preserves exact deck ID',
    () async {
      final storage = runtime.storage!;
      final wideDeckId = Int64.parseInt('9007199254740995');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'FSRS wide deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      await storage.writeCollectionConfig('fsrs', true);
      final repository = CollectionDeckPickerRepository(runtime);
      final deck = DeckPickerDeck(
        id: 42,
        exactId: wideDeckId,
        name: 'FSRS wide deck',
      );

      expect(repository.canOptimizeFsrsParameters(deck), isTrue);
      var abortChecks = 0;
      var progressUpdates = 0;
      await repository.optimizeFsrsParametersForDeck(
        deck,
        onProgress: (_) => progressUpdates++,
        shouldAbort: () {
          abortChecks++;
          return false;
        },
      );
      expect(storage.readCollectionConfig('lastFsrsOptimize'), isNotNull);
      expect(storage.canUndoCollectionOperation, isTrue);
      expect(progressUpdates, 0);
      expect(abortChecks, greaterThan(0));

      final filtered = DeckPickerDeck(
        id: 43,
        exactId: Int64(43),
        name: 'Filtered',
        filtered: true,
      );
      expect(repository.canOptimizeFsrsParameters(filtered), isFalse);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: Int64(44),
          name: 'Deck without config',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64(44))),
        ),
      );
      expect(
        repository.canOptimizeFsrsParameters(
          DeckPickerDeck(
            id: 44,
            exactId: Int64(44),
            name: 'Deck without config',
          ),
        ),
        isFalse,
      );

      await storage.writeCollectionConfig('fsrs', false);
      expect(repository.canOptimizeFsrsParameters(deck), isTrue);
    },
  );

  test(
    'Deck Options current-preset compute gates and keeps exact identity',
    () async {
      final storage = runtime.storage!;
      final wideDeckId = Int64.parseInt('9007199254740995');
      final alternateConfigId = Int64.parseInt('9007199254740998');
      const currentPresetName = 'Default "preset" \\slash';
      final currentPreset = storage.deckConfigs.getDeckConfig(Int64.ONE)!;
      final currentPresetConfig = DeckConfig.defaults().inner
        ..desiredRetention = 0.88
        ..paramSearch = 'tag:current-preset'
        ..fsrsParams6.addAll(List<double>.filled(21, 1))
        ..clearNewCardInsertOrder()
        ..mergeFromBuffer(const [0xa0, 0x01, 0x63]);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: currentPreset.id,
          name: currentPresetName,
          inner: currentPresetConfig,
        ),
      );
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: alternateConfigId,
          name: 'Other preset',
          inner: DeckConfig.defaults().inner,
        ),
      );
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'Current FSRS deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: Int64(46),
          name: 'Other preset deck',
          kind: NormalDeckKind(
            deck_proto.Deck_Normal(configId: alternateConfigId),
          ),
        ),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      expect(repository.currentPresetFsrsHealthCheckEnabled, isTrue);
      await storage.writeCollectionConfig('fsrsHealthCheck', false);
      expect(repository.currentPresetFsrsHealthCheckEnabled, isFalse);
      await storage.writeCollectionConfig('fsrsHealthCheck', true);
      expect(repository.currentPresetFsrsHealthCheckEnabled, isTrue);
      final deck = DeckPickerDeck(
        id: 42,
        exactId: wideDeckId,
        name: 'Current FSRS deck',
      );
      final retentionData = ByteData(4)..setFloat32(0, 0.88);
      expect(
        (await repository.loadDeckOptions(deck)).desiredRetention,
        retentionData.getFloat32(0),
      );
      expect((await repository.loadDeckOptions(deck)).newCardInsertOrder, 99);
      expect(
        (await repository.loadDeckOptions(deck)).fsrsParamSearch,
        'tag:current-preset',
      );
      expect(
        (await repository.loadDeckOptions(deck)).fsrsParamSearchPlaceholder,
        'preset:"Default \\"preset\\" \\\\slash" -is:suspended',
      );
      final initialEasyDays = (await repository.loadDeckOptions(deck))
          .easyDaysPercentages;
      expect(initialEasyDays, List<double>.filled(7, 1));
      final malformedConfig = storage.deckConfigs.getDeckConfig(Int64.ONE)!;
      malformedConfig.inner.easyDaysPercentages
        ..clear()
        ..add(0.5);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(malformedConfig);
      expect(
        (await repository.loadDeckOptions(deck)).easyDaysPercentages,
        List<double>.filled(7, 1),
      );
      for (final invalidPercentage in [
        double.nan,
        double.infinity,
        -0.1,
        1.1,
      ]) {
        malformedConfig.inner.easyDaysPercentages
          ..clear()
          ..addAll([1, 1, 1, invalidPercentage, 1, 1, 1]);
        storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
          malformedConfig,
        );
        expect(
          (await repository.loadDeckOptions(deck)).easyDaysPercentages,
          List<double>.filled(7, 1),
          reason: 'Invalid Easy Days value $invalidPercentage should fall back',
        );
      }
      expect(repository.canComputeCurrentPresetFsrsParameters(deck), isTrue);
      await storage.writeCollectionConfig('fsrs', true);
      expect(repository.canComputeCurrentPresetFsrsParameters(deck), isTrue);
      expect(
        repository.canComputeCurrentPresetFsrsParameters(
          DeckPickerDeck(
            id: 43,
            exactId: wideDeckId,
            name: 'Filtered',
            filtered: true,
          ),
        ),
        isFalse,
      );
      expect(
        repository.canComputeCurrentPresetFsrsParameters(
          DeckPickerDeck(id: 44, name: 'Missing exact id'),
        ),
        isFalse,
      );
      final undoGeneration = storage.collectionUndoGeneration;
      final result = await repository.computeCurrentPresetFsrsParametersForDeck(
        deck,
        onProgress: (_) {},
        shouldAbort: () => false,
      );
      expect(result.fsrsItems, 0);
      expect(
        result.parameters,
        storage.deckConfigs.getDeckConfig(Int64.ONE)!.fsrsParams,
      );
      expect(storage.collectionUndoGeneration, undoGeneration);

      final beforeOther = storage.deckConfigs.getDeckConfig(alternateConfigId)!;
      final changed = result.parameters.toList()..[0] += 0.5;
      final retention = 0.97;
      await repository.saveDeckOptions(
        deck,
        newPerDay: 20,
        reviewsPerDay: 200,
        autoAdvance: const DeckAutoAdvanceOptions(
          questionAction: QuestionAction.showAnswer,
          answerAction: AnswerAction.buryCard,
          secondsToShowQuestion: 0,
          secondsToShowAnswer: 0,
          waitForAudio: true,
        ),
        fsrsParameters: changed,
        fsrsParamSearch: 'tag:language -is:suspended',
        desiredRetention: retention,
        learnSteps: const [0.5, 2, 180],
        newCardInsertOrder: 1,
      );
      expect(storage.deckConfigs.getDeckConfig(Int64.ONE)!.fsrsParams, changed);
      final loaded = await repository.loadDeckOptions(deck);
      expect(loaded.fsrsParameters, changed);
      expect(loaded.learnSteps, const [0.5, 2, 180]);
      expect(loaded.newCardInsertOrder, 1);
      expect(loaded.fsrsParamSearch, 'tag:language -is:suspended');
      final savedRetentionData = ByteData(4)..setFloat32(0, retention);
      expect(loaded.desiredRetention, savedRetentionData.getFloat32(0));
      expect(
        storage.deckConfigs
            .getDeckConfig(alternateConfigId)!
            .inner
            .writeToBuffer(),
        beforeOther.inner.writeToBuffer(),
      );
      await storage.writeCollectionConfig('fsrs', false);
      expect(repository.canComputeCurrentPresetFsrsParameters(deck), isTrue);
    },
  );

  test(
    'Deck Options saves global daily-limit settings with undo history',
    () async {
      final storage = runtime.storage!;
      final repository = CollectionDeckPickerRepository(runtime);
      final deck = DeckPickerDeck(id: 1, exactId: Int64.ONE, name: 'Default');
      expect(
        (await repository.loadDeckOptions(deck)).newCardsIgnoreReviewLimit,
        isFalse,
      );
      expect(
        (await repository.loadDeckOptions(deck)).applyAllParentLimits,
        isFalse,
      );

      await repository.saveDeckOptions(
        deck,
        newPerDay: 20,
        reviewsPerDay: 200,
        autoAdvance: const DeckAutoAdvanceOptions(
          questionAction: QuestionAction.showAnswer,
          answerAction: AnswerAction.buryCard,
          secondsToShowQuestion: 0,
          secondsToShowAnswer: 0,
          waitForAudio: true,
        ),
        newCardsIgnoreReviewLimit: true,
        applyAllParentLimits: true,
      );

      var loaded = await repository.loadDeckOptions(deck);
      expect(loaded.newCardsIgnoreReviewLimit, isTrue);
      expect(loaded.applyAllParentLimits, isTrue);
      await storage.undoLastCollectionOperation();
      loaded = await repository.loadDeckOptions(deck);
      expect(loaded.newCardsIgnoreReviewLimit, isFalse);
      expect(loaded.applyAllParentLimits, isFalse);
      await storage.redoLastCollectionOperation();
      loaded = await repository.loadDeckOptions(deck);
      expect(loaded.newCardsIgnoreReviewLimit, isTrue);
      expect(loaded.applyAllParentLimits, isTrue);
    },
  );

  test('Deck Options saves global FSRS setting with undo history', () async {
    final storage = runtime.storage!;
    final repository = CollectionDeckPickerRepository(runtime);
    final deck = DeckPickerDeck(id: 1, exactId: Int64.ONE, name: 'Default');
    final initial = await repository.loadDeckOptions(deck);
    expect(initial.fsrsEnabled, isFalse);
    expect(initial.fsrsSimulatorRequest, isNotNull);

    await repository.saveDeckOptions(
      deck,
      newPerDay: 20,
      reviewsPerDay: 200,
      autoAdvance: const DeckAutoAdvanceOptions(
        questionAction: QuestionAction.showAnswer,
        answerAction: AnswerAction.buryCard,
        secondsToShowQuestion: 0,
        secondsToShowAnswer: 0,
        waitForAudio: true,
      ),
      fsrsEnabled: true,
    );

    expect((await repository.loadDeckOptions(deck)).fsrsEnabled, isTrue);
    await storage.undoLastCollectionOperation();
    expect((await repository.loadDeckOptions(deck)).fsrsEnabled, isFalse);
    await storage.redoLastCollectionOperation();
    expect((await repository.loadDeckOptions(deck)).fsrsEnabled, isTrue);
    await storage.undoLastCollectionOperation();
    expect((await repository.loadDeckOptions(deck)).fsrsEnabled, isFalse);

    await repository.saveDeckOptionsAndOptimizeFsrsParametersForDeck(
      deck,
      newPerDay: 20,
      reviewsPerDay: 200,
      autoAdvance: const DeckAutoAdvanceOptions(
        questionAction: QuestionAction.showAnswer,
        answerAction: AnswerAction.buryCard,
        secondsToShowQuestion: 0,
        secondsToShowAnswer: 0,
        waitForAudio: true,
      ),
      fsrsEnabled: true,
      onProgress: (_) {},
      shouldAbort: () => false,
    );
    expect((await repository.loadDeckOptions(deck)).fsrsEnabled, isTrue);
    await storage.undoLastCollectionOperation();
    expect((await repository.loadDeckOptions(deck)).fsrsEnabled, isFalse);
    await storage.redoLastCollectionOperation();
    expect((await repository.loadDeckOptions(deck)).fsrsEnabled, isTrue);
  });

  test(
    'Deck Picker subdeck creation selects the child of the exact parent',
    () async {
      final storage = runtime.storage!;
      final wideDeckId = Int64.parseInt('9007199254740995');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'Wide parent',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      final parent = DeckPickerDeck(
        id: 12,
        exactId: wideDeckId,
        name: 'Wide parent',
      );

      expect(repository.isSubdeckNameAvailable(parent, 'Child'), isTrue);
      await repository.createSubdeck(parent, 'Child');

      final child = storage.decks.getDeckByName('Wide parent\x1fChild')!;
      expect(storage.currentDeckId, child.id);
      expect(child.kind, isA<NormalDeckKind>());
      expect(repository.isSubdeckNameAvailable(parent, 'Child'), isFalse);
      expect(repository.isSubdeckNameAvailable(parent, ''), isFalse);
    },
  );

  test(
    'Deck Picker shortcut keeps the collection current deck ID exact',
    () async {
      final storage = runtime.storage!;
      final wideDeckId = Int64(9007199254740995);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'Shortcut current deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      await storage.selectDeck(wideDeckId);

      final repository = CollectionDeckPickerRepository(runtime);
      final port = await repository.createNewNotePortForCurrentDeck();

      expect(storage.currentDeckId, wideDeckId);
      expect((await port.loadNewNote()).deckId, wideDeckId);
    },
  );

  test(
    'Deck Picker Browse Cards selects and preserves the exact deck ID',
    () async {
      final storage = runtime.storage!;
      final wideDeckId = Int64(9007199254740995);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'Browser wide ID',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );

      final repository = CollectionDeckPickerRepository(runtime);
      await repository.selectDeckForBrowse(
        DeckPickerDeck(id: 8, exactId: wideDeckId, name: 'Browser wide ID'),
      );

      expect(storage.currentDeckId, wideDeckId);
    },
  );

  test('Deck Picker empty filtered action preserves exact deck ID', () async {
    final storage = runtime.storage!;
    final filteredId = Int64.parseInt('9007199254740995');
    storage.decks.addOrUpdateDeckWithExistingId(
      Deck(
        id: filteredId,
        name: 'Filtered wide ID',
        kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
      ),
    );
    await storage.addOrUpdateCard(
      Card(
        id: Int64(777),
        deckId: filteredId,
        ctype: CardType.review,
        queue: CardQueue.review,
        due: -10,
        originalDeckId: Int64.ONE,
        originalDue: 25,
      ),
    );

    final repository = CollectionDeckPickerRepository(runtime);
    await repository.emptyFilteredDeck(
      DeckPickerDeck(id: 42, exactId: filteredId, name: 'Filtered wide ID'),
    );

    final restored = (await storage.getCard(Int64(777)))!;
    expect(restored.deckId, Int64.ONE);
    expect(restored.due, 25);
    expect(restored.originalDeckId, Int64.ZERO);
  });

  test('Deck Picker custom study keeps wide deck IDs and creates a scoped filtered deck', () async {
    final storage = runtime.storage!;
    final deckId = Int64.parseInt('9007199254740995');
    final noteId = Int64.parseInt('9007199254740997');
    final cardId = Int64.parseInt('9007199254740999');
    storage.decks.addOrUpdateDeckWithExistingId(
      Deck(
        id: deckId,
        name: 'Custom Study Home',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
      ),
    );
    final notetype = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((type) => type.name == 'Basic');
    final note =
        Note(
            id: noteId,
            guid: 'custom-study-note',
            notetypeId: notetype.id.value,
            fields: ['tagged', 'back'],
          )
          ..prepareForUpdate(notetype, normalizeText: false)
          ..tags.addAll(['zeta', 'exam', 'alpha', 'topic::child']);
    await storage.addOrUpdateNote(note);
    for (final tag in ['zeta', 'exam', 'alpha', 'topic::child', 'elsewhere']) {
      storage.tags.registerTag(Tag(name: tag));
    }
    await storage.addCardIfUnique(
      Card(id: cardId, noteId: noteId, deckId: deckId),
    );
    final repo = CollectionDeckPickerRepository(runtime);
    final projected = DeckPickerDeck(
      id: deckId.toInt(),
      exactId: deckId,
      name: 'Custom Study Home',
    );
    expect(await repo.customStudyTags(projected), [
      'alpha',
      'exam',
      'topic',
      'topic::child',
      'zeta',
    ]);
    await expectLater(
      repo.customStudyTags(
        DeckPickerDeck(id: deckId.toInt(), name: 'Custom Study Home'),
      ),
      throwsStateError,
    );
    await repo.createCustomStudy(
      projected,
      const CustomStudyTagsRequest(
        state: CustomStudyCardState.NewCardsOnly,
        cardLimit: 12,
        includedTags: ['exam'],
      ),
    );
    // Resolve by current selection: filtered deck creation selects its exact ID.
    final selected = storage.decks.getDeck(storage.currentDeckId)!;
    expect(selected.kind, isA<FilteredDeckKind>());
    expect((await storage.getCard(cardId))!.deckId, selected.id);
    expect(
      (selected.kind as FilteredDeckKind).value.searchTerms.single.search,
      '"deck:Custom Study Home" is:new (tag:exam)',
    );
    final config = (selected.kind as FilteredDeckKind).value;
    expect(config.reschedule, isFalse);
    expect(config.searchTerms.single.limit, 12);
    expect(
      config.searchTerms.single.order,
      deck_proto.Deck_Filtered_SearchTerm_Order.RANDOM,
    );
    final deckCount = storage.decks.getAllDecks().length;
    await expectLater(
      repo.createCustomStudy(
        projected,
        const CustomStudyTagsRequest(
          state: CustomStudyCardState.AllCardsRandom,
          cardLimit: 12,
          excludedTags: ['exam'],
        ),
      ),
      throwsStateError,
    );
    expect(storage.decks.getAllDecks(), hasLength(deckCount));
    expect(storage.currentDeckId, selected.id);
  });

  test(
    'Deck Picker preview creates an undoable non-rescheduling session',
    () async {
      final storage = runtime.storage!;
      final deckId = Int64.parseInt('9007199254740995');
      final noteId = Int64.parseInt('9007199254740997');
      final cardId = Int64.parseInt('9007199254740999');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: deckId,
          name: 'Preview Home',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final notetype = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((type) => type.name == 'Basic');
      final note = Note(
        id: noteId,
        guid: 'preview-new-card',
        notetypeId: notetype.id.value,
        fields: ['front', 'back'],
      )..prepareForUpdate(notetype, normalizeText: false);
      await storage.addOrUpdateNote(note);
      await storage.addCardIfUnique(
        Card(id: cardId, noteId: noteId, deckId: deckId),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      final selected = DeckPickerDeck(
        id: deckId.toInt(),
        exactId: deckId,
        name: 'Preview Home',
      );

      await repository.createPreviewNewCards(selected, 7);

      final session = storage.decks.getDeck(storage.currentDeckId)!;
      expect(session.kind, isA<FilteredDeckKind>());
      expect((await storage.getCard(cardId))!.deckId, session.id);
      final config = (session.kind as FilteredDeckKind).value;
      expect(config.reschedule, isFalse);
      expect(
        config.searchTerms.single.search,
        'is:new added:7 "deck:Preview Home"',
      );
      expect(
        config.searchTerms.single.order,
        deck_proto.Deck_Filtered_SearchTerm_Order.ADDED,
      );

      await storage.undoLastCollectionOperation();
      expect(storage.decks.getDeck(session.id), isNull);
      expect((await storage.getCard(cardId))!.deckId, deckId);

      final emptyDeckId = Int64.parseInt('9007199254741005');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: emptyDeckId,
          name: 'Empty Preview Home',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      await expectLater(
        repository.createPreviewNewCards(
          DeckPickerDeck(
            id: emptyDeckId.toInt(),
            exactId: emptyDeckId,
            name: 'Empty Preview Home',
          ),
          7,
        ),
        throwsStateError,
      );
      expect(storage.decks.getDeckByName('Custom Study Session'), isNull);
    },
  );

  test(
    'Deck Picker build maps options and rebuilds the exact filtered deck',
    () async {
      final storage = runtime.storage!;
      final homeId = Int64.parseInt('9007199254740995');
      final cardId = Int64.parseInt('9007199254740997');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: homeId,
          name: 'Filtered search home',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      await storage.addOrUpdateCard(
        Card(
          id: cardId,
          deckId: homeId,
          ctype: CardType.review,
          queue: CardQueue.review,
          due: 12,
        ),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      expect(repository.filteredDeckOrderOptions, hasLength(11));
      final initialOptions = repository.newFilteredDeckOptions;
      expect(initialOptions.filter1State.search, 'deck:Default is:due');
      expect(initialOptions.filter1State.index, 1);
      expect(initialOptions.filter2State?.limit, '20');
      expect(initialOptions.filter2State?.index, 6);
      await repository.buildFilteredDeck(
        FilteredDeckRequest(
          name: 'Built filtered deck',
          search1: '(deck:Default is:due) OR cid:$cardId',
          limit1: '20',
          order1: 6,
          search2: '',
          limit2: '20',
          order2: 0,
          secondFilterEnabled: false,
          shouldReschedule: false,
          delayAgain: '60',
          delayHard: '600',
          delayGood: '0',
          allowEmpty: false,
        ),
      );
      final filtered = storage.decks.getDeckByName('Built filtered deck')!;
      expect(filtered.kind, isA<FilteredDeckKind>());
      final filteredConfig = (filtered.kind as FilteredDeckKind).value;
      expect(filteredConfig.reschedule, isFalse);
      expect(filteredConfig.searchTerms.single.limit, 20);
      expect(filteredConfig.searchTerms.single.order.value, 6);
      expect(filteredConfig.previewAgainSecs, 60);
      expect((await storage.getCard(cardId))!.deckId, filtered.id);

      await storage.undoLastCollectionOperation();
      expect(storage.decks.getDeck(filtered.id), isNull);
      expect((await storage.getCard(cardId))!.deckId, homeId);
      await storage.redoLastCollectionOperation();
      expect((await storage.getCard(cardId))!.deckId, filtered.id);

      await repository.rebuildFilteredDeck(
        DeckPickerDeck(
          id: 8,
          exactId: filtered.id,
          name: filtered.name,
          filtered: true,
        ),
      );
      expect(storage.currentDeckId, filtered.id);
      expect((await storage.getCard(cardId))!.deckId, filtered.id);
      await expectLater(
        repository.buildFilteredDeck(
          const FilteredDeckRequest(
            name: 'Invalid limit',
            search1: 'cid:1',
            limit1: '-1',
            order1: 6,
            search2: '',
            limit2: '20',
            order2: 0,
            secondFilterEnabled: false,
            shouldReschedule: false,
            delayAgain: '60',
            delayHard: '600',
            delayGood: '0',
            allowEmpty: true,
          ),
        ),
        throwsArgumentError,
      );
    },
  );

  test(
    'deck rename moves descendants and preserves selection and IDs',
    () async {
      final storage = runtime.storage!;
      final parentId = Int64(9007199254740995);
      final childId = Int64(61);
      final grandchildId = Int64(62);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: parentId,
          name: 'Old root',
          common: deck_proto.Deck_Common(studyCollapsed: false),
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: childId,
          name: 'Old root::Child',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: grandchildId,
          name: 'Old root::Child::Leaf',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      await storage.selectDeck(childId);

      final repository = CollectionDeckPickerRepository(runtime);
      await repository.renameDeck(
        DeckPickerDeck(id: 60, exactId: parentId, name: 'Old root'),
        'New parent::New root',
      );

      expect(storage.decks.getDeck(parentId)!.name, 'New parent::New root');
      expect(
        storage.decks.getDeck(childId)!.name,
        'New parent::New root::Child',
      );
      expect(
        storage.decks.getDeck(grandchildId)!.name,
        'New parent::New root::Child::Leaf',
      );
      expect(storage.decks.getDeck(parentId)!.common.studyCollapsed, isFalse);
      expect(storage.decks.getDeckId('Old root'), isNull);
      expect(storage.decks.getDeckId('New parent'), isNotNull);
      expect(storage.currentDeckId, childId);

      await repository.loadDecks();
      expect(
        storage.decks.getDeck(childId)!.name,
        'New parent::New root::Child',
      );
    },
  );

  test(
    'deck rename normalizes names and rejects duplicates and filtered paths',
    () async {
      final storage = runtime.storage!;
      final sourceId = Int64(70);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: sourceId,
          name: 'Source',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final targetId = Int64(71);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: targetId,
          name: 'Target',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final filteredId = Int64(72);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: filteredId,
          name: 'Filtered parent',
          kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
        ),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      final pickerDeck = DeckPickerDeck(
        id: sourceId.toInt(),
        exactId: sourceId,
        name: 'Source',
      );

      expect(repository.isDeckNameAvailable(pickerDeck, ' target '), isFalse);
      await expectLater(
        storage.renameDeck(sourceId, ' target '),
        throwsStateError,
      );
      expect(await storage.renameDeck(sourceId, ' Source '), isFalse);
      await expectLater(
        storage.renameDeck(sourceId, 'Filtered parent::Moved'),
        throwsStateError,
      );
      await expectLater(
        storage.renameDeck(sourceId, 'source::Moved'),
        throwsStateError,
      );
      expect(storage.decks.getDeck(sourceId)!.name, 'Source');
      expect(storage.decks.getDeck(targetId)!.name, 'Target');
    },
  );

  test(
    'deck rename handles missing IDs and retries after flush failure',
    () async {
      final storage = runtime.storage!;
      await expectLater(
        storage.renameDeck(Int64(9999), 'Missing'),
        throwsStateError,
      );
      await expectLater(
        storage.renameDeck(Int64.ONE, '  '),
        throwsArgumentError,
      );

      final sourceId = Int64(80);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: sourceId,
          name: 'Retry source',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      flushFails = true;
      await expectLater(
        storage.renameDeck(sourceId, 'Retry target'),
        throwsStateError,
      );
      expect(storage.decks.getDeck(sourceId)!.name, 'Retry target');

      flushFails = false;
      expect(await storage.renameDeck(sourceId, 'Retry target'), isFalse);
      expect(flushCalls, greaterThanOrEqualTo(2));
      expect(storage.decks.getDeck(sourceId)!.name, 'Retry target');
    },
  );

  test(
    'resolves a wide card ID and saves normalized fields to its note',
    () async {
      final storage = runtime.storage!;
      final notetype = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((type) => type.name == 'Basic');
      final noteId = Int64.parseInt('9007199254740995');
      final cardId = Int64.parseInt('9007199254740997');
      final note = Note(
        id: noteId,
        guid: 'editor-wide-id',
        notetypeId: notetype.id.value,
        fields: ['original', 'back'],
      )..prepareForUpdate(notetype, normalizeText: false);
      note.tags.add('kept');
      await storage.addOrUpdateNote(note);
      expect(
        await storage.addCardIfUnique(
          Card(id: cardId, noteId: noteId, deckId: Int64.ONE),
        ),
        isTrue,
      );

      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      await controller.edit(BrowserRowId.bigInt(BigInt.parse('$cardId')));
      expect(
        await controller.resolveNoteIdForRow(
          BrowserRowId.bigInt(BigInt.parse('$cardId')),
        ),
        noteId,
      );
      await controller.saveFields(noteId, ['e\u0301dit', 'updated back']);

      final saved = await storage.getNote(noteId);
      expect(saved!.fields, ['édit', 'updated back']);
      expect(saved.tags, ['kept']);
      expect(saved.checksum, isNotNull);
      await expectLater(
        controller.saveFields(noteId, ['wrong field count']),
        throwsStateError,
      );

      await controller.updateMode(BrowserColumnMode.notes);
      expect(
        await controller.resolveNoteIdForRow(
          BrowserRowId.bigInt(BigInt.parse('$noteId')),
        ),
        noteId,
      );
    },
  );

  test('does not substitute a missing notetype when saving', () async {
    final storage = runtime.storage!;
    final note =
        Note(
          id: Int64.parseInt('9007199254741001'),
          guid: 'missing-notetype',
          notetypeId: Int64(987654321),
          fields: ['field'],
        )..prepareForUpdate(
          Notetype(
            id: NotetypeId(Int64(987654321)),
            config: Notetype.defaultConfig(),
          ),
          normalizeText: false,
        );
    await storage.addOrUpdateNote(note);

    await expectLater(
      CollectionCardBrowserController(runtime).saveFields(note.id, ['edited']),
      throwsStateError,
    );
  });

  test('loads collection tags and saves tag-only edits with undo', () async {
    final storage = runtime.storage!;
    final notetype = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((type) => type.name == 'Basic');
    final note = Note(
      id: Int64(52),
      guid: 'tag-only-editor-update',
      notetypeId: notetype.id.value,
      fields: ['front', 'back'],
    )..prepareForUpdate(notetype, normalizeText: false);
    note.tags.addAll(['Existing']);
    await storage.addOrUpdateNote(note);
    storage.tags.registerTag(Tag(name: 'Known', usn: -1, expanded: true));
    final controller = CollectionCardBrowserController(runtime);

    final content = await controller.loadNote(note.id);
    expect(content.tags, ['Existing']);
    expect(content.availableTags, contains('Known'));
    await controller.saveNote(note.id, note.fields, [
      'Existing',
      'New::Child',
      'new::child',
    ]);

    final editedTags = (await storage.getNote(note.id))!.tags;
    expect(editedTags, contains('Existing'));
    expect(
      editedTags.where((tag) => tag.toLowerCase() == 'new::child'),
      hasLength(1),
    );
    expect(controller.canUndoNoteUpdate, isTrue);
    await controller.undoLastNoteUpdate();
    expect((await storage.getNote(note.id))!.tags, ['Existing']);
  });

  test('unchanged tags do not write and failed saves can be retried', () async {
    final storage = runtime.storage!;
    final notetype = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((type) => type.name == 'Basic');
    final note = Note(
      id: Int64(53),
      guid: 'unchanged-editor-tags',
      notetypeId: notetype.id.value,
      fields: ['front', 'back'],
    )..prepareForUpdate(notetype, normalizeText: false);
    note.tags.addAll(['a::z', 'a-b']);
    await storage.addOrUpdateNote(note);
    final controller = CollectionCardBrowserController(runtime);

    await controller.saveNote(note.id, note.fields, ['a::z', 'a-b']);
    expect(controller.canUndoNoteUpdate, isFalse);
    await controller.saveFields(note.id, ['edited', 'back']);
    expect(
      (await storage.getNote(note.id))!.tags,
      unorderedEquals(['a::z', 'a-b']),
    );
  });

  test('repeated editor saves coalesce to one note-update undo', () async {
    final storage = runtime.storage!;
    final notetype = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((type) => type.name == 'Basic');
    final note = Note(
      id: Int64(42),
      guid: 'coalesced-editor-edits',
      notetypeId: notetype.id.value,
      fields: ['original', 'back'],
    )..prepareForUpdate(notetype, normalizeText: false);
    await storage.addOrUpdateNote(note);
    await storage.addCardIfUnique(
      Card(id: Int64(142), noteId: note.id, deckId: Int64.ONE),
    );
    final controller = CollectionCardBrowserController(runtime);

    await controller.saveFields(note.id, ['first edit', 'back']);
    await controller.saveFields(note.id, ['second edit', 'back']);
    expect(controller.canUndoNoteUpdate, isTrue);

    await controller.undoLastNoteUpdate();

    expect((await storage.getNote(note.id))!.fields, ['original', 'back']);
    expect(controller.canUndoNoteUpdate, isFalse);
  });

  test(
    'new-note defaults use current deck mid and safe deck fallbacks',
    () async {
      final storage = runtime.storage!;
      final allTypes = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final basic = allTypes.singleWhere((type) => type.name == 'Basic');
      final cloze = allTypes.singleWhere((type) => type.name == 'Cloze');
      await storage.writeCollectionConfig('curModel', basic.id.value.toInt());

      final currentDeck = storage.decks.addDeck(
        Deck(
          name: 'Current',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
          common: deck_proto.Deck_Common(
            other: utf8.encode(jsonEncode({'mid': cloze.id.value.toInt()})),
          ),
        ),
      );
      final rememberedDeck = storage.decks.addDeck(
        Deck(
          name: 'Remembered',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final filteredDeck = storage.decks.addDeck(
        Deck(
          name: 'Filtered',
          kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
        ),
      );
      await storage.selectDeck(currentDeck.id);

      final currentDeckController = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
        selectedNewNoteDeckId: () => filteredDeck.id,
      );
      final sourceDefaults = await currentDeckController.loadNewNote();
      expect(sourceDefaults.notetypeId, cloze.id.value);
      expect(sourceDefaults.deckId, currentDeck.id);
      expect(sourceDefaults.content.labels, ['Text', 'Back Extra']);
      expect(sourceDefaults.content.values, ['', '']);

      await storage.writeCollectionConfig('addToCur', false);
      await storage.writeCollectionConfig(
        '_nt_${cloze.id.value}_lastDeck',
        rememberedDeck.id.toInt(),
      );
      final rememberedDefaults = await CollectionCardBrowserController(
        runtime,
        preferences: preferences,
        selectedNewNoteDeckId: () => Int64(987654321),
      ).loadNewNote();
      expect(rememberedDefaults.notetypeId, cloze.id.value);
      expect(rememberedDefaults.deckId, rememberedDeck.id);
      final noBrowserOverride = await CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      ).loadNewNote();
      expect(noBrowserOverride.deckId, rememberedDeck.id);

      final wideDeckId = Int64(9007199254740995);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'Wide remembered deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      await storage.selectDeck(wideDeckId);
      expect(storage.currentDeckId, wideDeckId);
      await storage.writeCollectionConfig('addToCur', true);
      final wideCurrentDefault = await CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      ).loadNewNote();
      expect(wideCurrentDefault.deckId, wideDeckId);

      await storage.addNoteToDeck(
        Note(notetypeId: cloze.id.value, fields: ['{{c1::wide}}', 'back']),
        wideDeckId,
      );
      await storage.selectDeck(currentDeck.id);
      await storage.writeCollectionConfig('addToCur', false);
      final wideRememberedDefault = await CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      ).loadNewNote();
      expect(wideRememberedDefault.notetypeId, cloze.id.value);
      expect(wideRememberedDefault.deckId, wideDeckId);

      await storage.writeCollectionConfig('curModel', cloze.id.value.toInt());
      final staleMidDeck = storage.decks.addDeck(
        Deck(
          name: 'Stale note type',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
          common: deck_proto.Deck_Common(
            other: utf8.encode(jsonEncode({'mid': 987654321})),
          ),
        ),
      );
      await storage.selectDeck(staleMidDeck.id);
      final staleMidDefaults = await CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      ).loadNewNote();
      expect(staleMidDefaults.notetypeId, cloze.id.value);
    },
  );

  test(
    'Card Browser Add Note uses its remembered deck without selecting it',
    () async {
      final storage = runtime.storage!;
      final currentDeckId = storage.currentDeckId;
      final rememberedDeckId = Int64.parseInt('9007199254740995');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: rememberedDeckId,
          name: 'Remembered browser deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final browser = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await browser.load();
      await browser.selectBrowserDeck(rememberedDeckId);

      final draft = await browser.loadNewNote();

      expect(draft.deckId, rememberedDeckId);
      expect(storage.currentDeckId, currentDeckId);
      expect(
        await preferences.getString('anki.browser.lastDeckId'),
        '9007199254740995',
      );
    },
  );

  test('Card Browser Add Note falls back for All Decks and unusable remembered IDs', () async {
    final storage = runtime.storage!;
    final currentDeckId = storage.currentDeckId;
    final filteredDeck = storage.decks.addDeck(
      Deck(
        name: 'Filtered browser deck',
        kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
      ),
    );
    final missingDeckId = Int64(987654321);
    final browser = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await browser.load();
    final cases = <String>[
      '-1',
      'not-an-int64',
      missingDeckId.toString(),
      filteredDeck.id.toString(),
    ];

    for (final rememberedId in cases) {
      await preferences.setString('anki.browser.lastDeckId', rememberedId);
      final draft = await browser.loadNewNote();
      expect(draft.deckId, currentDeckId, reason: 'rememberedId=$rememberedId');
    }

    storage.decks.removeDeck(filteredDeck.id);
    await preferences.setString(
      'anki.browser.lastDeckId',
      filteredDeck.id.toString(),
    );
    final deletedDeckDraft = await browser.loadNewNote();
    expect(deletedDeckDraft.deckId, currentDeckId);
    expect(storage.currentDeckId, currentDeckId);
  });

  test(
    'explicit Deck Picker deck takes precedence over remembered browser deck',
    () async {
      final storage = runtime.storage!;
      final currentDeckId = storage.currentDeckId;
      final browserDeckId = storage.decks
          .addDeck(
            Deck(
              name: 'Browser remembered deck',
              kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
            ),
          )
          .id;
      final explicitDeckId = storage.decks
          .addDeck(
            Deck(
              name: 'Explicit Deck Picker deck',
              kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
            ),
          )
          .id;
      await preferences.setString(
        'anki.browser.lastDeckId',
        browserDeckId.toString(),
      );
      final currentDeckPort = await CollectionDeckPickerRepository(runtime)
          .createNewNotePortForCurrentDeck();
      expect((await currentDeckPort.loadNewNote()).deckId, currentDeckId);

      final draft = await CollectionCardBrowserController(
        runtime,
        preferences: preferences,
        selectedNewNoteDeckId: () => explicitDeckId,
      ).loadNewNote();

      expect(draft.deckId, explicitDeckId);
      expect(storage.currentDeckId, currentDeckId);
    },
  );

  test(
    'new-note retry flushes committed writes without adding a duplicate',
    () async {
      final storage = runtime.storage!;
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final selectedDeckId = Int64(9007199254740997);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: selectedDeckId,
          name: 'Flush retry destination',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final draft = (await controller.loadNewNote()).copyWith(
        deckId: selectedDeckId,
        deckName: 'Flush retry destination',
      );
      const initialFields = ['flush retry unique front', 'back'];
      const editedFields = ['edited after flush failure', 'back'];
      const initialTags = ['FlushRetry'];
      const editedTags = ['FlushRetryEdited'];
      flushFails = true;
      final initialFlushCalls = flushCalls;

      await expectLater(
        controller.saveNewNote(
          draft: draft,
          fields: initialFields,
          tags: initialTags,
        ),
        throwsStateError,
      );

      final committedId = draft.note!.id;
      expect(committedId, isNot(Int64.ZERO));
      final cardsBeforeRetry = await storage.allCardIdsOfNoteInTemplateOrder(
        committedId,
      );
      expect(cardsBeforeRetry, isNotEmpty);
      final noteCountBeforeRetry = await storage.queryInt(
        'SELECT count(*) FROM notes',
      );
      expect(noteCountBeforeRetry, 1);

      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: selectedDeckId,
          name: 'Flush retry destination',
          kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
        ),
      );
      flushFails = false;
      final retryFlushCalls = flushCalls;
      final count = await controller.saveNewNote(
        draft: draft,
        fields: editedFields,
        tags: editedTags,
      );

      expect(count, cardsBeforeRetry.length);
      expect(flushCalls, greaterThan(retryFlushCalls));
      expect(flushCalls, greaterThan(initialFlushCalls));
      expect(await storage.queryInt('SELECT count(*) FROM notes'), 1);
      expect(
        await storage.allCardIdsOfNoteInTemplateOrder(committedId),
        cardsBeforeRetry,
      );
      final saved = await storage.getNote(committedId);
      expect(saved!.fields, editedFields);
      expect(saved.tags, editedTags);
    },
  );

  test(
    'new-note controller validates and adds atomically through Unit38',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final draft = await controller.loadNewNote();
      final empty = await controller.validateNewNote(
        draft.notetypeId,
        draft.content.values,
      );
      expect(empty, isA<NoteFieldsCheckFailure>());
      expect(
        (empty as NoteFieldsCheckFailure).localizedMessage,
        'The first field is empty.',
      );

      final storage = runtime.storage!;
      final notetypes = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final imageOcclusion = notetypes.singleWhere(
        (type) =>
            type.config.originalStockKind ==
            notetype_proto
                .StockNotetype_OriginalStockKind
                .ORIGINAL_STOCK_KIND_IMAGE_OCCLUSION,
      );
      await storage.executeBatch(
        "UPDATE notetypes SET name = 'Translated label' "
        'WHERE id = ${imageOcclusion.id.value}',
      );
      final emptyImageOcclusion = await controller.validateNewNote(
        imageOcclusion.id.value,
        ['', '', '', '', ''],
      );
      expect(
        (emptyImageOcclusion as NoteFieldsCheckFailure).localizedMessage,
        'Unable to add. Either you have not added any occlusions, or the first field is empty.',
      );

      final fields = ['new unique front', 'back'];
      expect(
        await controller.validateNewNote(draft.notetypeId, fields),
        isA<NoteFieldsCheckSuccess>(),
      );
      final count = await controller.saveNewNote(
        draft: draft,
        fields: fields,
        tags: ['Unit39'],
      );
      expect(count, greaterThan(0));
      expect(draft.note!.id, isNot(Int64.ZERO));
      final saved = await runtime.storage!.getNote(draft.note!.id);
      expect(saved!.fields, fields);
      expect(saved.tags, ['Unit39']);
      expect(
        await controller.validateNewNote(draft.notetypeId, fields),
        isA<NoteFieldsCheckSuccess>(),
        reason:
            'duplicate field input remains nonfatal at save validation time',
      );
    },
  );

  test(
    'new-note deck catalog excludes filtered decks and saves exact choice',
    () async {
      final storage = runtime.storage!;
      final originalCurrentDeck = storage.currentDeckId;
      final wideDeckId = Int64(9007199254740995);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'Course::Wide deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final filteredDeck = storage.decks.addDeck(
        Deck(
          name: 'Filtered destination',
          kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
        ),
      );
      final controller = CollectionCardBrowserController(runtime);

      final choices = await controller.loadSelectableDecks();
      expect(choices.map((deck) => deck.id), contains(wideDeckId));
      expect(choices.map((deck) => deck.name), contains('Course::Wide deck'));
      expect(choices.map((deck) => deck.id), isNot(contains(filteredDeck.id)));

      final initial = await controller.loadNewNote();
      final selected = initial.copyWith(
        deckId: wideDeckId,
        deckName: 'Course::Wide deck',
      );
      expect(storage.currentDeckId, originalCurrentDeck);
      await controller.saveNewNote(
        draft: selected,
        fields: ['deck choice regression test', 'back'],
        tags: ['DeckChoice'],
      );
      final cards = await storage.allCardIdsOfNoteInTemplateOrder(
        selected.note!.id,
      );
      expect(cards, isNotEmpty);
      expect((await storage.getCard(cards.first))!.deckId, wideDeckId);
      expect(storage.currentDeckId, originalCurrentDeck);
    },
  );

  test('new-note type switching sorts names, refreshes fields, preserves tags and applies deck defaults', () async {
    final storage = runtime.storage!;
    var types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final originalClozeId = types
        .singleWhere((type) => type.name == 'Cloze')
        .id
        .value;
    final wideClozeId = Int64.parseInt('9007199254740993');
    await storage.executeBatch('''
UPDATE notetypes SET id = $wideClozeId WHERE id = $originalClozeId;
UPDATE fields SET ntid = $wideClozeId WHERE ntid = $originalClozeId;
UPDATE templates SET ntid = $wideClozeId WHERE ntid = $originalClozeId;
''');
    types = await storage.getNotetypesByIds(await storage.getAllNotetypeIds());
    final basic = types.singleWhere((type) => type.name == 'Basic');
    final cloze = types.singleWhere((type) => type.name == 'Cloze');
    expect(cloze.id.value, wideClozeId);
    await storage.executeBatch('''
DELETE FROM fields WHERE ntid = ${cloze.id.value} AND ord = 1;
UPDATE fields SET name = 'Text' WHERE ntid = ${cloze.id.value} AND ord = 0;
''');

    final rememberedDeck = storage.decks.addDeck(
      Deck(
        name: 'Remembered cloze deck',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
      ),
    );
    final selectedDeck = storage.decks.addDeck(
      Deck(
        name: 'Explicit editor deck',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
      ),
    );
    await storage.writeCollectionConfig('addToCur', false);
    await storage.writeCollectionConfigInt64(
      '_nt_${cloze.id.value}_lastDeck',
      rememberedDeck.id,
    );
    await storage.writeCollectionConfigInt64('curModel', basic.id.value);
    final originalCurrentDeck = storage.currentDeckId;
    final currentDeckBefore = storage.decks.getDeck(originalCurrentDeck)!;
    final currentDeckCommon =
        deck_proto.Deck_Common.fromBuffer(
            currentDeckBefore.common.writeToBuffer(),
          )
          ..other = utf8.encode(
            '{"large":9007199254740995,"nested":{"large":9007199254740997}}',
          );
    storage.decks.updateDeck(
      Deck(
        id: currentDeckBefore.id,
        name: currentDeckBefore.name,
        mtimeSecs: currentDeckBefore.mtimeSecs,
        usn: currentDeckBefore.usn,
        common: currentDeckCommon,
        kind: currentDeckBefore.kind,
      ),
    );
    final controller = CollectionCardBrowserController(
      runtime,
      selectedNewNoteDeckId: () => selectedDeck.id,
    );
    final initial = await controller.loadNewNote();

    final expectedNames = types.map((type) => type.name).toList()
      ..sort(
        (left, right) => left.toLowerCase().compareTo(right.toLowerCase()),
      );
    expect(initial.noteTypes.map((type) => type.name), expectedNames);
    expect(initial.notetypeId, basic.id.value);
    expect(initial.deckId, selectedDeck.id);

    final switched = await controller.changeNewNoteType(
      draft: initial,
      notetypeId: cloze.id.value,
      fields: ['{{c1::front}}', 'back'],
      tags: ['Study::Tagged'],
    );
    expect(switched.notetypeId, cloze.id.value);
    expect(switched.content.labels, ['Text']);
    expect(switched.content.values, ['{{c1::front}}; back']);
    expect(switched.content.tags, ['Study::Tagged']);
    expect(switched.deckId, rememberedDeck.id);
    expect(storage.currentDeckId, originalCurrentDeck);
    expect(storage.readCollectionConfigInt64('curModel'), cloze.id.value);
    final currentDeck = storage.decks.getDeck(originalCurrentDeck)!;
    final currentDeckOther = utf8.decode(currentDeck.common.other);
    expect(currentDeckOther, contains('"mid":${cloze.id.value}'));
    expect(currentDeckOther, contains('"large":9007199254740995'));
    expect(currentDeckOther, contains('"large":9007199254740997'));
    expect(jsonDecode(currentDeckOther)['mid'], cloze.id.value.toInt());
    expect((await controller.loadNewNote()).notetypeId, wideClozeId);
    expect(
      await controller.validateNewNote(
        switched.notetypeId,
        switched.content.values,
      ),
      isA<NoteFieldsCheckSuccess>(),
    );
    expect(
      await controller.validateNewNote(switched.notetypeId, ['']),
      isA<NoteFieldsCheckFailure>(),
    );
    await storage.addNoteToDeck(
      Note(notetypeId: switched.notetypeId, fields: switched.content.values),
      rememberedDeck.id,
    );
    expect(
      await controller.validateNewNote(
        switched.notetypeId,
        switched.content.values,
      ),
      isA<NoteFieldsCheckSuccess>(),
      reason: 'duplicates remain nonfatal after changing note type',
    );
    final cardsCreated = await controller.saveNewNote(
      draft: switched,
      fields: switched.content.values,
      tags: switched.content.tags,
    );
    expect(cardsCreated, greaterThan(0));
    final saved = await storage.getNote(switched.note!.id);
    expect(saved!.notetypeId, cloze.id.value);
    expect(saved.fields, ['{{c1::front}}; back']);
    expect(saved.tags, ['Study::Tagged']);

    await storage.writeCollectionConfigInt64(
      '_nt_${cloze.id.value}_lastDeck',
      Int64(987654321),
    );
    final fallback = await controller.changeNewNoteType(
      draft: initial.copyWith(
        deckId: selectedDeck.id,
        deckName: selectedDeck.name,
      ),
      notetypeId: cloze.id.value,
      fields: ['kept field', 'kept extra'],
      tags: const [],
    );
    expect(fallback.deckId, selectedDeck.id);

    final filteredDeck = storage.decks.addDeck(
      Deck(
        name: 'Filtered remembered destination',
        kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
      ),
    );
    await storage.writeCollectionConfigInt64(
      '_nt_${cloze.id.value}_lastDeck',
      filteredDeck.id,
    );
    final filteredFallback = await controller.changeNewNoteType(
      draft: initial.copyWith(
        deckId: selectedDeck.id,
        deckName: selectedDeck.name,
      ),
      notetypeId: cloze.id.value,
      fields: ['kept field', 'kept extra'],
      tags: const [],
    );
    expect(filteredFallback.deckId, selectedDeck.id);
  });

  test(
    'new-note save rejects a destination deck that became filtered',
    () async {
      final storage = runtime.storage!;
      final selectedId = Int64(9007199254740997);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: selectedId,
          name: 'Deck that changes kind',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final controller = CollectionCardBrowserController(runtime);
      final loaded = await controller.loadNewNote();
      final selected = loaded.copyWith(
        deckId: selectedId,
        deckName: 'Deck that changes kind',
      );
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: selectedId,
          name: 'Deck that changes kind',
          kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
        ),
      );

      await expectLater(
        controller.saveNewNote(
          draft: selected,
          fields: ['stale deck test', 'back'],
          tags: const [],
        ),
        throwsStateError,
      );
      expect(await storage.queryInt('SELECT count(*) FROM notes'), 0);
    },
  );

  test(
    'external collection mutation invalidates browser undo status',
    () async {
      final storage = runtime.storage!;
      final notetype = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((type) => type.name == 'Basic');
      final note = Note(
        id: Int64(43),
        guid: 'invalidated-editor-edit',
        notetypeId: notetype.id.value,
        fields: ['original', 'back'],
      )..prepareForUpdate(notetype, normalizeText: false);
      await storage.addOrUpdateNote(note);
      await storage.addCardIfUnique(
        Card(id: Int64(143), noteId: note.id, deckId: Int64.ONE),
      );
      final controller = CollectionCardBrowserController(runtime);
      await controller.saveFields(note.id, ['edited', 'back']);
      expect(controller.canUndoNoteUpdate, isTrue);

      await storage.executeBatch(
        "UPDATE notes SET sfld = 'external edit' WHERE id = 43",
      );

      expect(controller.canUndoNoteUpdate, isFalse);
    },
  );

  test(
    'new-note controller maps Cloze validation states in source order',
    () async {
      final storage = runtime.storage!;
      final types = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final basic = types.singleWhere((type) => type.name == 'Basic');
      final cloze = types.singleWhere((type) => type.name == 'Cloze');
      final controller = CollectionCardBrowserController(runtime);

      final outsideCloze = await controller.validateNewNote(basic.id.value, [
        '{{c1::text}}',
        '',
      ]);
      expect(
        (outsideCloze as NoteFieldsCheckFailure).localizedMessage,
        'Cloze deletions will only work on a Cloze note type',
      );
      final missingCloze = await controller.validateNewNote(cloze.id.value, [
        'text',
        '',
      ]);
      expect(
        (missingCloze as NoteFieldsCheckFailure).localizedMessage,
        'You have a cloze note type but have not made any cloze deletions.',
      );
      final wrongClozeField = await controller.validateNewNote(cloze.id.value, [
        '',
        '{{c1::text}}',
      ]);
      expect(
        (wrongClozeField as NoteFieldsCheckFailure).localizedMessage,
        "Cloze deletion can only be used in fields which use the 'cloze:' filter. This is typically the first field.",
      );
    },
  );

  test(
    'selected preset uses Core minimum lapse interval default when unset',
    () async {
      final storage = runtime.storage!;
      final configId = Int64.parseInt('9007199254740998');
      final deckId = Int64.parseInt('9007199254740999');
      final config = DeckConfig.defaults()..inner.clearMinimumLapseInterval();
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(id: configId, name: 'Unset minimum', inner: config.inner),
      );
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: deckId,
          name: 'Unset minimum deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: configId)),
        ),
      );

      final loaded = await CollectionDeckPickerRepository(runtime)
          .loadDeckOptions(
            DeckPickerDeck(id: 7, exactId: deckId, name: 'Unset minimum deck'),
          );

      expect(loaded.minimumLapseInterval, 1);
      expect(loaded.defaultMinimumLapseInterval, 1);
    },
  );

  test(
    'selected preset sibling bury save preserves identity and supports undo',
    () async {
      final storage = runtime.storage!;
      final deckId = Int64.parseInt('9007199254740995');
      final configId = Int64.parseInt('9007199254740997');
      final config = DeckConfig.defaults()
        ..inner.buryNew = true
        ..inner.relearnSteps.clear()
        ..inner.relearnSteps.addAll([12])
        ..inner.minimumLapseInterval = 17
        ..inner.leechThreshold = 4
        ..inner.leechAction =
            config_proto.DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY
        ..inner.paramSearch = 'tag:preserve'
        ..inner.clearGraduatingIntervalGood()
        ..inner.clearGraduatingIntervalEasy();
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: configId,
          name: 'Wide preset',
          inner: config.inner
            ..newPerDay = 37
            ..reviewsPerDay = 241,
        ),
      );
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: deckId,
          name: 'Wide deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: configId)),
        ),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      final target = DeckPickerDeck(id: 5, exactId: deckId, name: 'Wide deck');

      final loaded = await repository.loadDeckOptions(target);
      expect(loaded.newPerDay, 37);
      expect(loaded.reviewsPerDay, 241);
      expect(loaded.autoAdvance.questionAction, QuestionAction.showAnswer);
      expect(loaded.autoAdvance.answerAction, AnswerAction.buryCard);
      expect(loaded.autoAdvance.waitForAudio, isTrue);
      expect(loaded.graduatingIntervalGood, 1);
      expect(loaded.graduatingIntervalEasy, 4);
      expect(loaded.buryNew, isTrue);
      expect(loaded.buryReviews, isFalse);
      expect(loaded.buryInterdayLearning, isFalse);
      expect(loaded.relearnSteps, [12]);
      expect(loaded.defaultRelearnSteps, [10]);
      expect(loaded.minimumLapseInterval, 17);
      expect(loaded.defaultMinimumLapseInterval, 1);
      expect(loaded.leechThreshold, 4);
      expect(loaded.defaultLeechThreshold, 8);
      expect(
        loaded.leechAction,
        config_proto.DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY,
      );
      expect(
        loaded.defaultLeechAction,
        config_proto.DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY,
      );
      final selectedPresetBefore = storage.deckConfigs
          .getDeckConfig(configId)!
          .inner
          .writeToBuffer();
      await repository.saveDeckOptions(
        target,
        newPerDay: 0,
        reviewsPerDay: 9999,
        autoAdvance: const DeckAutoAdvanceOptions(
          questionAction: QuestionAction.showReminder,
          answerAction: AnswerAction.answerHard,
          secondsToShowQuestion: 1.5,
          secondsToShowAnswer: 3.25,
          waitForAudio: false,
        ),
        graduatingIntervalGood: 0,
        graduatingIntervalEasy: 9999,
        buryNew: false,
        buryReviews: true,
        buryInterdayLearning: true,
        relearnSteps: const [5, 30],
        minimumLapseInterval: 20,
        leechThreshold: 9,
        leechAction:
            config_proto.DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
      );
      final saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.id, configId);
      expect(storage.decks.getDeck(deckId)!.configId, configId);
      expect(saved.inner.newPerDay, 0);
      expect(saved.inner.reviewsPerDay, 9999);
      expect(saved.inner.questionAction.value, 1);
      expect(saved.inner.answerAction.value, 3);
      expect(saved.inner.secondsToShowQuestion, 1.5);
      expect(saved.inner.secondsToShowAnswer, 3.25);
      expect(saved.inner.waitForAudio, isFalse);
      expect(saved.inner.graduatingIntervalGood, 0);
      expect(saved.inner.graduatingIntervalEasy, 9999);
      expect(saved.inner.buryNew, isFalse);
      expect(saved.inner.buryReviews, isTrue);
      expect(saved.inner.buryInterdayLearning, isTrue);
      expect(saved.inner.relearnSteps, [5, 30]);
      expect(saved.inner.minimumLapseInterval, 20);
      expect(saved.inner.leechThreshold, 9);
      expect(
        saved.inner.leechAction,
        config_proto.DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
      );
      expect(saved.inner.paramSearch, 'tag:preserve');
      await storage.undoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.writeToBuffer(),
        selectedPresetBefore,
      );
      await storage.redoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.buryNew,
        isFalse,
      );
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.buryReviews,
        isTrue,
      );
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.buryInterdayLearning,
        isTrue,
      );
    },
  );

  test('Deck Options loads and saves current-deck daily overrides', () async {
    final storage = runtime.storage!;
    final deckId = Int64(8302);
    final today = storage.timingTodayForNow().daysElapsed.toInt();
    final beforeNormal = deck_proto.Deck_Normal(
      configId: Int64.ONE,
      newLimit: 7,
      reviewLimitToday: deck_proto.Deck_Normal_DayLimit(
        limit: 20,
        today: today,
      ),
      newLimitToday: deck_proto.Deck_Normal_DayLimit(
        limit: 4,
        today: today + 1,
      ),
    );
    storage.decks.addOrUpdateDeckWithExistingId(
      Deck(
        id: deckId,
        name: 'Override deck',
        kind: NormalDeckKind(beforeNormal),
      ),
    );
    final repository = CollectionDeckPickerRepository(runtime);
    final target = DeckPickerDeck(
      id: deckId.toInt(),
      exactId: deckId,
      name: 'Override deck',
    );

    final loaded = await repository.loadDeckOptions(target);
    expect(
      loaded.deckDailyLimitOverrides,
      DeckDailyLimitOverrides(
        newLimit: 7,
        reviewLimitToday: 20,
        collectionDay: today,
      ),
    );
    await repository.saveDeckOptions(
      target,
      newPerDay: loaded.newPerDay,
      reviewsPerDay: loaded.reviewsPerDay,
      autoAdvance: DeckAutoAdvanceOptions(
        questionAction: loaded.autoAdvance.questionAction,
        answerAction: loaded.autoAdvance.answerAction,
        secondsToShowQuestion: loaded.autoAdvance.secondsToShowQuestion,
        secondsToShowAnswer: loaded.autoAdvance.secondsToShowAnswer,
        waitForAudio: loaded.autoAdvance.waitForAudio,
        deckDailyLimitOverrides: const DeckDailyLimitOverrides(
          newLimit: 9,
          newLimitToday: 6,
          reviewLimitToday: 18,
        ),
      ),
    );

    var savedNormal =
        (storage.decks.getDeck(deckId)!.kind as NormalDeckKind).value;
    expect(savedNormal.newLimit, 9);
    expect(savedNormal.hasReviewLimit(), isFalse);
    expect(savedNormal.newLimitToday.limit, 6);
    expect(savedNormal.newLimitToday.today, today);
    expect(savedNormal.reviewLimitToday.limit, 18);
    expect(savedNormal.reviewLimitToday.today, today);
    await storage.undoLastCollectionOperation();
    savedNormal = (storage.decks.getDeck(deckId)!.kind as NormalDeckKind).value;
    expect(savedNormal.writeToBuffer(), beforeNormal.writeToBuffer());
  });

  test('Deck Options projects legacy evaluation setting and evaluation is read only', () async {
    final storage = runtime.storage!;
    final configId = Int64(8101);
    final deckId = Int64(8102);
    storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
      DeckConfig(
        id: configId,
        name: 'Legacy evaluation preset',
        inner: DeckConfig.defaults().inner,
      ),
    );
    storage.decks.addOrUpdateDeckWithExistingId(
      Deck(
        id: deckId,
        name: 'Legacy evaluation deck',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: configId)),
      ),
    );
    final repository = CollectionDeckPickerRepository(runtime);
    final deck = DeckPickerDeck(
      id: deckId.toInt(),
      exactId: deckId,
      name: 'Legacy evaluation deck',
    );

    expect(
      (await repository.loadDeckOptions(deck)).fsrsLegacyEvaluateEnabled,
      isFalse,
    );
    await storage.writeCollectionConfig('fsrsLegacyEvaluate', false);
    expect(
      (await repository.loadDeckOptions(deck)).fsrsLegacyEvaluateEnabled,
      isFalse,
    );
    await storage.writeCollectionConfig('fsrsLegacyEvaluate', true);
    expect(
      (await repository.loadDeckOptions(deck)).fsrsLegacyEvaluateEnabled,
      isTrue,
    );

    final undoGeneration = storage.collectionUndoGeneration;
    final configBeforeEvaluation = storage.deckConfigs
        .getDeckConfig(configId)!
        .inner
        .writeToBuffer();
    final converted17 = checkAndFillFsrsSimulationParameters(
      List<double>.filled(17, 0.5),
    );
    expect(converted17.length, 21);
    expect(converted17[4], closeTo(1.5, 1e-6));
    expect(converted17[5], closeTo(math.log(2.5) / 3, 1e-6));
    expect(converted17[6], 1.0);
    expect(converted17.sublist(17), [0, 0, 0, 0.5]);
    expect(
      checkAndFillFsrsSimulationParameters(List<double>.filled(19, 0.5))
          .sublist(19),
      [0, 0.5],
    );
    expect(
      checkAndFillFsrsSimulationParameters(List<double>.filled(21, 0.5)),
      List<double>.filled(21, 0.5),
    );
    final defaultParameters = checkAndFillFsrsSimulationParameters(const []);
    expect(defaultParameters.length, 21);
    expect(defaultParameters[20], closeTo(0.1542, 1e-6));

    for (final parameters in [
      const <double>[],
      List<double>.filled(17, 0.5),
      List<double>.filled(19, 0.5),
      List<double>.filled(21, 0.5),
    ]) {
      await expectLater(
        repository.evaluateFsrsParametersLegacyForDeck(
          deck,
          search: '',
          parameters: parameters,
          onProgress: (_) {},
          shouldAbort: () => false,
        ),
        throwsA(isA<FsrsEvaluationNotEnoughData>()),
      );
    }
    expect(storage.collectionUndoGeneration, undoGeneration);
    expect(storage.canUndoCollectionOperation, isFalse);
    expect(
      storage.deckConfigs.getDeckConfig(configId)!.inner.writeToBuffer(),
      configBeforeEvaluation,
    );
  });
}
