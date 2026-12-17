/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';
import 'dart:convert';
import 'package:anki_backend_protocol/anki/config.pb.dart' as config_pb;
import 'dart:typed_data';

import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/card_browser_screen.dart' show CardBrowserBulkAction;
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport.dart';
import 'package:anki_app/note_editor_media.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart' as rendering;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/image_occlusion.pb.dart' as image_io;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_dart/anki_dart.dart'
    show
        BrowserColumnMode,
        BrowserRowId,
        BrowserNoteTypeNameId,
        BrowserSearchFilters,
        BrowserSearchRequest,
        BrowserSearchHistoryEntry,
        BrowserSortCollectionOrdering,
        PreviewerFlag;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('Core image upload rejects C1 controls before calling Core', () async {
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);
    final controller = CollectionCardBrowserController(runtime);

    await expectLater(
      controller.addImage(
        PickedNoteImage(name: 'bad\u0085name.png', bytes: [1]),
      ),
      throwsArgumentError,
    );
    expect(
      backend.calls.where((call) => call.$1 == 41 && call.$2 == 1),
      isEmpty,
    );
  });

  test('Image Occlusion filename is decoded from editor markup', () {
    expect(
      imageFilenameFromNoteEditorField('<img src="A&amp;B.png">'),
      'A&B.png',
    );
  });

  test('Core new-note selection falls back from an unavailable deck', () async {
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);

    final controller = CollectionCardBrowserController(
      runtime,
      selectedNewNoteDeckId: () => Int64(50),
    );
    final draft = await controller.loadNewNote();

    expect(draft.deckId, Int64.ONE);
    expect(draft.deckName, 'Default');
  });

  test('Core Card Browser search resolves a row for note editing', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);

    final controller = CollectionCardBrowserController(
      runtime,
      preferences: SharedPreferencesAsync(),
    );
    expect(controller.canPerformBulkActions, isTrue);
    expect(controller.canLoadCardInfo, isTrue);
    final snapshot = await controller.load();
    final noteId = await controller.resolveNoteIdForRow(
      snapshot.rows.single.id,
    );

    expect(snapshot.rows.single.cells['noteFld'], 'Front');
    expect(noteId, Int64(9));

    await controller.searchRequest(
      BrowserSearchRequest(
        query: 'front',
        filters: BrowserSearchFilters(
          flags: [1],
          tags: ['bio'],
          noteTypes: [BrowserNoteTypeNameId(name: 'Basic', id: BigInt.from(2))],
          cardStateCodes: [0, 3, 4],
        ),
      ),
    );
    await controller.selectBrowserDeck(Int64.ONE);
    final searchRequest = search.SearchRequest.fromBuffer(
      backend.calls.where((call) => call.$1 == 29 && call.$2 == 1).last.$3,
    );
    expect(searchRequest.search, contains('front'));
    expect(searchRequest.search, contains('deck:"Default"'));
    expect(searchRequest.search, contains('tag:"bio"'));
    expect(searchRequest.search, contains('note:"Basic"'));
    expect(searchRequest.search, contains('flag:1'));
    expect(searchRequest.search, contains('is:new'));
    expect(searchRequest.search, contains('is:buried'));
    expect(searchRequest.search, contains('is:suspended'));
  });

  test('failed note row restores the Core mode and browser preferences', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);
    final prefs = SharedPreferencesAsync();
    final controller = CollectionCardBrowserController(runtime, preferences: prefs);
    await controller.load();
    backend.failRow = true;
    await expectLater(controller.updateMode(BrowserColumnMode.notes),
        throwsA(isA<StateError>().having((e) => e.message, 'message', 'Injected row failure')));
    expect(backend.configValues['browserTableShowNotesMode'], isFalse);
    expect(await prefs.getBool('browserTableShowNotesMode'), isFalse);
    backend.failRow = false;
    expect((await controller.refresh()).mode, BrowserColumnMode.cards);
  });

  test('Core Card Browser preview and bulk edits use Core RPCs', () async {
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);
    final controller = CollectionCardBrowserController(runtime);
    final snapshot = await controller.load();
    expect(controller.canPreview, isTrue);

    final preview = await controller.loadPreview(selectedRows: const []);
    expect(preview.cards.single.questionHtml, contains('front'));
    final renderCall = backend.calls.singleWhere(
      (call) => call.$1 == 27 && call.$2 == 6,
    );
    final request = rendering.RenderExistingCardRequest.fromBuffer(
      renderCall.$3,
    );
    expect(request.cardId, Int64(42));
    // Full preview uses study templates. Browser-specific overrides belong
    // to the compact table cells only.
    expect(request.browser, isFalse);

    await controller.performBulkFlagAction([
      snapshot.rows.single.id,
    ], PreviewerFlag.red);
    final updateCardCall = backend.calls.singleWhere(
      (call) => call.$1 == 5 && call.$2 == 1,
    );
    expect(
      cards.UpdateCardsRequest.fromBuffer(updateCardCall.$3).cards.single.flags,
      PreviewerFlag.red.code,
    );

    await controller.performBulkMarkAction([snapshot.rows.single.id]);
    final updateNoteCall = backend.calls.lastWhere(
      (call) => call.$1 == 25 && call.$2 == 5,
    );
    expect(
      notes.UpdateNotesRequest.fromBuffer(updateNoteCall.$3).notes.single.tags,
      contains('marked'),
    );
    expect(backend.calls.any((call) => call.$1 == 0), isFalse);
  });

  test(
    'Core card-mode bulk suspend dispatches exact card IDs and toggles',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final backend = _NoteEditorCoreBackend();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      expect(runtime.storage, isNull);
      final controller = CollectionCardBrowserController(runtime);
      final snapshot = await controller.load();
      final selection = [snapshot.rows.single.id];
      await controller.updateSelection(selection);

      await controller.performBulkAction(
        CardBrowserBulkAction.suspend,
        selection,
      );
      final suspendCall = backend.calls.lastWhere((call) => call.$1 == 13);
      final suspend = scheduler.BuryOrSuspendCardsRequest.fromBuffer(
        suspendCall.$3,
      );
      expect((suspendCall.$1, suspendCall.$2), (13, 14));
      expect(suspend.cardIds, [Int64(42)]);
      expect(suspend.noteIds, isEmpty);
      expect(suspend.mode, scheduler.BuryOrSuspendCardsRequest_Mode.SUSPEND);
      expect(controller.collectionUndoGeneration, 1);
      expect(controller.canUndoCollectionOperation, isTrue);
      expect(backend.calls.any((call) => call.$1 == 0), isFalse);
      expect(controller.canPerformBulkActions, isTrue);

      await controller.performBulkAction(
        CardBrowserBulkAction.suspend,
        selection,
      );
      final restoreCall = backend.calls.lastWhere(
        (call) => call.$1 == 13 && call.$2 == 8,
      );
      final restore = cards.CardIds.fromBuffer(restoreCall.$3);
      expect(restore.cids, [Int64(42)]);
      expect(backend.calls.any((call) => call.$1 == 0), isFalse);

      await controller.performBulkAction(
        CardBrowserBulkAction.delete,
        selection,
      );
      final deleteCall = backend.calls.lastWhere(
        (call) => call.$1 == 25 && call.$2 == 7,
      );
      final remove = notes.RemoveNotesRequest.fromBuffer(deleteCall.$3);
      expect(remove.cardIds, [Int64(42)]);
      expect(remove.noteIds, isEmpty);

      await controller.undoLastCollectionOperation();
      expect((backend.calls.last.$1, backend.calls.last.$2), (3, 8));
      expect(controller.canUndoCollectionOperation, isFalse);
      expect(controller.canRedoCollectionOperation, isTrue);
      await controller.redoLastCollectionOperation();
      expect((backend.calls.last.$1, backend.calls.last.$2), (3, 9));
      expect(controller.canUndoCollectionOperation, isTrue);
      expect(controller.canRedoCollectionOperation, isFalse);
    },
  );

  test(
    'Core note-mode bury uses note IDs and delete expands to card IDs',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final backend = _NoteEditorCoreBackend();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      expect(runtime.storage, isNull);
      final controller = CollectionCardBrowserController(runtime);
      await controller.load();
      final snapshot = await controller.updateMode(BrowserColumnMode.notes);
      expect(backend.configValues['browserTableShowNotesMode'], isTrue);
      final selection = [snapshot.rows.single.id];
      await controller.updateSelection(selection);

      await controller.performBulkAction(CardBrowserBulkAction.bury, selection);
      final buryCall = backend.calls.lastWhere((call) => call.$1 == 13);
      final bury = scheduler.BuryOrSuspendCardsRequest.fromBuffer(buryCall.$3);
      expect((buryCall.$1, buryCall.$2), (13, 14));
      expect(bury.cardIds, isEmpty);
      expect(bury.noteIds, [Int64(9)]);
      expect(bury.mode, scheduler.BuryOrSuspendCardsRequest_Mode.BURY_USER);

      await controller.performBulkAction(
        CardBrowserBulkAction.delete,
        selection,
      );
      final deleteCall = backend.calls.lastWhere((call) => call.$1 == 25);
      final remove = notes.RemoveNotesRequest.fromBuffer(deleteCall.$3);
      expect((deleteCall.$1, deleteCall.$2), (25, 7));
      expect(remove.noteIds, isEmpty);
      expect(remove.cardIds, [Int64(42), Int64(43)]);
      expect(
        backend.calls.where((call) => call.$1 == 25 && call.$2 == 12),
        hasLength(2),
      );
      expect(
        backend.calls.any((call) => call.$1 == 25 && call.$2 == 13),
        isFalse,
      );
      expect(controller.collectionUndoGeneration, 2);
      expect(controller.canUndoCollectionOperation, isTrue);
      expect(backend.calls.any((call) => call.$1 == 0), isFalse);
    },
  );

  test(
    'Core bulk action errors preserve selection and skip undo state',
    () async {
      final backend = _NoteEditorCoreBackend(failBulkAction: true);
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      expect(runtime.storage, isNull);
      final controller = CollectionCardBrowserController(runtime);
      final snapshot = await controller.load();
      final selection = [snapshot.rows.single.id];
      await controller.updateSelection(selection);

      await expectLater(
        controller.performBulkAction(CardBrowserBulkAction.bury, selection),
        throwsA(isA<StateError>()),
      );
      expect(controller.collectionUndoGeneration, 0);
      expect(controller.canUndoCollectionOperation, isFalse);
      expect(controller.canPerformBulkActions, isTrue);

      backend.failBulkAction = false;
      await controller.performBulkAction(CardBrowserBulkAction.bury, selection);
      expect(controller.collectionUndoGeneration, 1);
      expect(controller.canUndoCollectionOperation, isTrue);
    },
  );

  test('Core note-mode delete leaves a cardless note untouched', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: SharedPreferencesAsync(),
    );
    await controller.load();
    await controller.updateMode(BrowserColumnMode.notes);
    backend.cardlessNotes.add(Int64(91));

    await controller.performBulkAction(CardBrowserBulkAction.delete, [
      BrowserRowId.bigInt(BigInt.from(91)),
    ]);

    expect(backend.calls.any((call) => call.$1 == 25 && call.$2 == 7), isFalse);
    expect(controller.collectionUndoGeneration, 0);
  });

  test('Core zero-count bury does not create a phantom undo entry', () async {
    final backend = _NoteEditorCoreBackend(bulkActionCount: 0);
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);
    final controller = CollectionCardBrowserController(runtime);
    final snapshot = await controller.load();

    await controller.performBulkAction(CardBrowserBulkAction.bury, [
      snapshot.rows.single.id,
    ]);

    expect(controller.collectionUndoGeneration, 0);
    expect(controller.canUndoCollectionOperation, isFalse);
    expect(controller.lastBulkActionChanged, isFalse);
    expect(backend.calls.any((call) => call.$1 == 3 && call.$2 == 0), isFalse);
  });

  test('Core action remains undoable if undo-status read fails', () async {
    final backend = _NoteEditorCoreBackend()..failNextUndoStatusRead = true;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);
    final controller = CollectionCardBrowserController(runtime);
    final snapshot = await controller.load();

    await controller.performBulkAction(CardBrowserBulkAction.suspend, [
      snapshot.rows.single.id,
    ]);

    expect(controller.lastBulkActionChanged, isTrue);
    expect(controller.canUndoCollectionOperation, isTrue);
    expect(controller.collectionUndoLabel, 'Collection operation');
    await controller.undoLastCollectionOperation();
    expect((backend.calls.last.$1, backend.calls.last.$2), (3, 8));
  });

  test('Core Card Browser restores its remembered deck on startup', () async {
    final platform = InMemorySharedPreferencesAsync.empty();
    SharedPreferencesAsyncPlatform.instance = platform;
    final preferences = SharedPreferencesAsync();
    await preferences.setString('anki.browser.lastDeckId', '1');
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);

    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );

    expect(await controller.loadSelectedBrowserDeck(), Int64.ONE);
    await controller.load();
    final request = search.SearchRequest.fromBuffer(
      backend.calls.where((call) => call.$1 == 29 && call.$2 == 1).last.$3,
    );
    expect(request.search, contains('deck:"Default"'));
  });

  test(
    'Core Card Browser launch deck overrides remembered All Decks',
    () async {
      final platform = InMemorySharedPreferencesAsync.empty();
      SharedPreferencesAsyncPlatform.instance = platform;
      final preferences = SharedPreferencesAsync();
      await preferences.setString('anki.browser.lastDeckId', '-1');
      final backend = _NoteEditorCoreBackend();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);

      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.initializeBrowser(launchDeckId: Int64.ONE);

      expect(await controller.loadSelectedBrowserDeck(), Int64.ONE);
      await controller.load();
      final request = search.SearchRequest.fromBuffer(
        backend.calls.where((call) => call.$1 == 29 && call.$2 == 1).last.$3,
      );
      expect(request.search, contains('deck:"Default"'));
    },
  );

  test('Core Card Browser restores structured search history', () async {
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);
    final controller = CollectionCardBrowserController(runtime);
    final history = BrowserSearchHistoryEntry(
      query: 'front',
      deckIds: [BigInt.one],
      noteTypeIds: [BigInt.from(2)],
      tags: ['bio'],
    );

    final display = await controller.loadSearchHistoryDisplayItems([history]);
    final restored = await controller.restoreSearchHistoryEntry(history);

    expect(display.single.includesStructuredFilters, isTrue);
    expect(display.single.searchString, contains('deck:Default'));
    expect(display.single.searchString, contains('note:Basic'));
    expect(restored.query, 'front');
    expect(restored.filters.decks.single.name, 'Default');
    expect(restored.filters.noteTypes.single.name, 'Basic');
    expect(restored.filters.tags, ['bio']);
  });

  test('note-type management adds the Core Image Occlusion type', () async {
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);

    await CollectionCardBrowserController(runtime).addImageOcclusionNoteType();

    expect((backend.calls.last.$1, backend.calls.last.$2), (37, 3));
  });

  test(
    'Core Card Browser applies sort order through the search service',
    () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final backend = _NoteEditorCoreBackend();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);

      final controller = CollectionCardBrowserController(
        runtime,
        preferences: SharedPreferencesAsync(),
      );
      await controller.load();
      await controller.updateSort(
        const BrowserSortCollectionOrdering(key: 'noteFld', reverse: true),
      );

      final request = search.SearchRequest.fromBuffer(
        backend.calls.where((call) => call.$1 == 29 && call.$2 == 1).last.$3,
      );
      expect(request.hasOrder(), isTrue);
      expect(request.order.hasBuiltin(), isTrue);
      expect(request.order.builtin.column, 'noteFld');
      expect(request.order.builtin.reverse, isTrue);
      expect(controller.canUndoNoteUpdate, isFalse);
    },
  );

  test(
    'Image Occlusion note creation and edits use Core IO services',
    () async {
      final backend = _NoteEditorCoreBackend(imageOcclusion: true);
      final mediaRoot = await Directory.systemTemp.createTemp(
        'anki-image-occlusion-media-',
      );
      final collectionPath = '${mediaRoot.path}/collection.anki2';
      await Directory('${mediaRoot.path}/media').create();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => collectionPath,
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      addTearDown(() => mediaRoot.delete(recursive: true));
      final controller = CollectionCardBrowserController(runtime);

      await controller.saveNote(
        Int64(9),
        ['mask-data', 'image.png', 'Header', 'Back extra'],
        ['biology'],
      );
      final update = image_io.UpdateImageOcclusionNoteRequest.fromBuffer(
        backend.calls.last.$3,
      );
      expect((backend.calls.last.$1, backend.calls.last.$2), (37, 5));
      expect(update.noteId, Int64(9));
      expect(update.occlusions, 'mask-data');
      expect(update.header, 'Header');
      expect(update.backExtra, 'Back extra');
      expect(update.tags, ['biology']);
      expect(controller.canUndoNoteUpdate, isTrue);
      await controller.undoLastNoteUpdate();
      expect(controller.canUndoNoteUpdate, isFalse);
      expect((backend.calls.last.$1, backend.calls.last.$2), (3, 8));

      await controller.saveNote(
        Int64(9),
        ['mask-data', 'changed.png', 'Header', 'Back extra'],
        ['biology'],
      );
      final imageReplacement = notes.UpdateNotesRequest.fromBuffer(
        backend.calls.where((call) => call.$1 == 25 && call.$2 == 5).last.$3,
      );
      expect(imageReplacement.notes.single.fields[1], 'changed.png');
      expect(imageReplacement.notes.single.fields[0], 'mask-data');

      final initialDraft = await controller.loadNewNote();
      final draft = await controller.changeNewNoteType(
        draft: initialDraft,
        notetypeId: Int64(2),
        fields: initialDraft.content.values,
        tags: const [],
      );
      final selectedDeckDraft = draft.copyWith(
        deckId: Int64(50),
        deckName: 'Other',
      );
      await controller.addImage(
        PickedNoteImage(name: 'image.png', bytes: [1, 2, 3]),
        retainForImageOcclusion: true,
      );
      await File('${mediaRoot.path}/media/image.png').writeAsBytes([1, 2, 3]);
      const fields = [
        'mask-data',
        '<img src="image.png">',
        'Header',
        'Back extra',
      ];
      backend.failNextInitialMarkerLookup = true;
      await expectLater(
        controller.saveNewNote(
          draft: selectedDeckDraft,
          fields: fields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(selectedDeckDraft.pendingImageOcclusionCreation, isNull);
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        isEmpty,
      );
      await expectLater(
        controller.saveNewNote(
          draft: selectedDeckDraft,
          fields: [
            'mask-data',
            '<img src="image.png">caption',
            'Header',
            'Back extra',
          ],
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        isEmpty,
      );
      backend.failNextImageOcclusionAdd = true;
      await expectLater(
        controller.saveNewNote(
          draft: selectedDeckDraft,
          fields: fields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(selectedDeckDraft.pendingImageOcclusionCreation, isNull);
      expect(backend.imageOcclusionCreated, isFalse);
      backend.failNextMarkerLookup = true;
      await expectLater(
        controller.saveNewNote(
          draft: selectedDeckDraft,
          fields: fields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(selectedDeckDraft.coreNote!.id, Int64.ZERO);
      await expectLater(
        controller.saveNewNote(
          draft: selectedDeckDraft,
          fields: [...fields.take(3), 'Changed after commit'],
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      backend.failNextDeckMove = true;
      await expectLater(
        controller.saveNewNote(
          draft: selectedDeckDraft,
          fields: fields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(selectedDeckDraft.coreNote!.id, Int64(91));
      final count = await controller.saveNewNote(
        draft: selectedDeckDraft,
        fields: fields,
        tags: ['biology'],
      );
      final addRequest = image_io.AddImageOcclusionNoteRequest.fromBuffer(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4).last.$3,
      );
      expect(addRequest.imagePath, contains('anki-image-occlusion-'));
      expect(
        addRequest.imagePath.split(Platform.pathSeparator).last,
        'image.png',
      );
      expect(await File(addRequest.imagePath).exists(), isFalse);
      expect(addRequest.occlusions, 'mask-data');
      expect(addRequest.tags, contains('biology'));
      final move = cards.SetDeckRequest.fromBuffer(
        backend.calls.where((call) => call.$1 == 5 && call.$2 == 3).last.$3,
      );
      expect(move.cardIds, [Int64(42), Int64(43)]);
      expect(move.deckId, Int64(50));
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        hasLength(2),
      );
      expect(count, 2);
    },
  );

  test(
    'Core Image Occlusion edits preserve comments through full-note updates',
    () async {
      final backend = _NoteEditorCoreBackend(
        imageOcclusion: true,
        imageOcclusionExtraField: true,
      );
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);

      final controller = CollectionCardBrowserController(runtime);
      await controller.saveNote(
        Int64(9),
        [
          'original masks',
          'image.png',
          'Original header',
          'Original back',
          'Updated comments',
        ],
        ['biology'],
      );

      final request = notes.UpdateNotesRequest.fromBuffer(
        backend.calls.where((call) => call.$1 == 25 && call.$2 == 5).single.$3,
      );
      expect(request.notes.single.fields[0], 'original masks');
      expect(request.notes.single.fields[4], 'Updated comments');
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 5),
        isEmpty,
      );
    },
  );

  test(
    'lost Image Occlusion add response clears stale note undo eligibility',
    () async {
      final backend = _NoteEditorCoreBackend(imageOcclusion: true);
      final mediaRoot = await Directory.systemTemp.createTemp(
        'anki-image-occlusion-undo-guard-',
      );
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => '${mediaRoot.path}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      addTearDown(() => mediaRoot.delete(recursive: true));

      final controller = CollectionCardBrowserController(runtime);
      await controller.saveNote(Int64(9), [
        'previous masks',
        '<img src="previous.png">',
        'Previous',
        'Back',
      ], []);
      expect(controller.canUndoNoteUpdate, isTrue);

      final initialDraft = await controller.loadNewNote();
      final draft = await controller.changeNewNoteType(
        draft: initialDraft,
        notetypeId: Int64(2),
        fields: initialDraft.content.values,
        tags: const [],
      );
      await controller.addImage(
        PickedNoteImage(name: 'undo-recovery.png', bytes: [1, 2, 3]),
        retainForImageOcclusion: true,
      );
      await Directory('${mediaRoot.path}/media').create(recursive: true);
      await File('${mediaRoot.path}/media/undo-recovery.png')
          .writeAsBytes([1, 2, 3]);

      const fields = [
        'mask data',
        '<img src="undo-recovery.png">',
        'Header',
        'Back extra',
      ];
      backend.failNextImageOcclusionAddAfterCommit = true;
      await expectLater(
        controller.saveNewNote(draft: draft, fields: fields, tags: ['biology']),
        throwsA(isA<StateError>()),
      );
      expect(draft.pendingImageOcclusionCreation?.addConfirmed, isTrue);
      expect(controller.canUndoNoteUpdate, isFalse);

      await controller.saveNewNote(
        draft: draft,
        fields: fields,
        tags: ['biology'],
      );

      expect(draft.pendingImageOcclusionCreation, isNull);
      expect(controller.canUndoNoteUpdate, isFalse);
      expect(backend.addedNote!.fields, fields);
      expect(backend.addedNote!.tags, ['biology']);
      expect(
        backend.calls.where((call) => call.$1 == 5 && call.$2 == 3),
        isEmpty,
      );
      expect(
        backend.calls.where((call) => call.$1 == 3 && call.$2 == 8),
        isEmpty,
      );
    },
  );

  test(
    'pending Image Occlusion creation retries comments after update failure',
    () async {
      final backend = _NoteEditorCoreBackend(
        imageOcclusion: true,
        imageOcclusionExtraField: true,
      );
      final mediaRoot = await Directory.systemTemp.createTemp(
        'anki-image-occlusion-retry-',
      );
      final collectionPath = '${mediaRoot.path}/collection.anki2';
      await Directory('${mediaRoot.path}/media').create();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => collectionPath,
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      addTearDown(() => mediaRoot.delete(recursive: true));
      final controller = CollectionCardBrowserController(runtime);
      final initialDraft = await controller.loadNewNote();
      final draft = await controller.changeNewNoteType(
        draft: initialDraft,
        notetypeId: Int64(2),
        fields: initialDraft.content.values,
        tags: const [],
      );
      await controller.addImage(
        PickedNoteImage(name: 'retry.png', bytes: [1, 2, 3]),
        retainForImageOcclusion: true,
      );
      await File('${mediaRoot.path}/media/retry.png').writeAsBytes([1, 2, 3]);
      const fields = [
        'mask-data',
        '<img src="retry.png">',
        'Header',
        'Back extra',
        'Comments survive the retry',
      ];
      backend.failNextImageOcclusionAdd = true;
      await expectLater(
        controller.saveNewNote(draft: draft, fields: fields, tags: ['biology']),
        throwsA(isA<StateError>()),
      );
      expect(draft.pendingImageOcclusionCreation, isNull);
      backend.failNextNoteUpdate = true;
      await expectLater(
        controller.saveNewNote(draft: draft, fields: fields, tags: ['biology']),
        throwsA(isA<StateError>()),
      );
      expect(draft.coreNote!.id, Int64(91));
      expect(draft.pendingImageOcclusionCreation, isNotNull);

      backend.addedNote!.fields[1] = '<img src="retry.png">caption';
      final updatesBeforeImageConflict = backend.calls
          .where((call) => call.$1 == 25 && call.$2 == 5)
          .length;
      await expectLater(
        controller.saveNewNote(draft: draft, fields: fields, tags: ['biology']),
        throwsA(isA<StateError>()),
      );
      expect(
        backend.calls.where((call) => call.$1 == 25 && call.$2 == 5),
        hasLength(updatesBeforeImageConflict),
      );
      backend.addedNote!.fields[1] = '<img src="retry.png">';
      backend.addedNote!.fields[4] = 'Changed while the save was pending';
      final updatesBeforeConflictRetry = backend.calls
          .where((call) => call.$1 == 25 && call.$2 == 5)
          .length;
      await expectLater(
        controller.saveNewNote(draft: draft, fields: fields, tags: ['biology']),
        throwsA(isA<StateError>()),
      );
      expect(
        backend.calls.where((call) => call.$1 == 25 && call.$2 == 5),
        hasLength(updatesBeforeConflictRetry),
      );
      backend.addedNote!.fields[4] = '';

      await controller.saveNewNote(
        draft: draft,
        fields: fields,
        tags: ['biology'],
      );
      final note = notes.UpdateNotesRequest.fromBuffer(
        backend.calls.where((call) => call.$1 == 25 && call.$2 == 5).last.$3,
      ).notes.single;
      expect(note.fields[4], 'Comments survive the retry');
      expect(note.tags, ['biology']);
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        hasLength(2),
      );
      expect(draft.pendingImageOcclusionCreation, isNull);

      backend
        ..imageOcclusionCreated = false
        ..addedNote = null;
      final markerDraftInitial = await controller.loadNewNote();
      final markerDraft = await controller.changeNewNoteType(
        draft: markerDraftInitial,
        notetypeId: Int64(2),
        fields: markerDraftInitial.content.values,
        tags: const [],
      );
      await controller.addImage(
        PickedNoteImage(name: 'marker-lost.png', bytes: [7, 8, 9]),
        retainForImageOcclusion: true,
      );
      await File('${mediaRoot.path}/media/marker-lost.png')
          .writeAsBytes([7, 8, 9]);
      const markerFields = [
        'marker masks',
        '<img src="marker-lost.png">',
        'Header',
        'Back extra',
        'Marker retry comments',
      ];
      backend.failNextMarkerLookupAfterAdd = true;
      await expectLater(
        controller.saveNewNote(
          draft: markerDraft,
          fields: markerFields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(markerDraft.pendingImageOcclusionCreation?.addConfirmed, isTrue);
      backend.addedNote!.tags.removeWhere(
        (tag) => tag.startsWith('anki_editor_'),
      );
      await expectLater(
        controller.saveNewNote(
          draft: markerDraft,
          fields: markerFields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        hasLength(3),
      );

      backend
        ..imageOcclusionCreated = false
        ..addedNote = null;
      final lostResponseInitial = await controller.loadNewNote();
      final lostResponseDraft = await controller.changeNewNoteType(
        draft: lostResponseInitial,
        notetypeId: Int64(2),
        fields: lostResponseInitial.content.values,
        tags: const [],
      );
      await controller.addImage(
        PickedNoteImage(name: 'lost-response.png', bytes: [10, 11]),
        retainForImageOcclusion: true,
      );
      await File('${mediaRoot.path}/media/lost-response.png')
          .writeAsBytes([10, 11]);
      const lostResponseFields = [
        'response masks',
        '<img src="lost-response.png">',
        'Header',
        'Back extra',
        'Lost response comments',
      ];
      backend.failNextImageOcclusionAddAfterCommit = true;
      await expectLater(
        controller.saveNewNote(
          draft: lostResponseDraft,
          fields: lostResponseFields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        lostResponseDraft.pendingImageOcclusionCreation?.addConfirmed,
        isTrue,
      );
      backend.addedNote!.tags.removeWhere(
        (tag) => tag.startsWith('anki_editor_'),
      );
      final addCountAfterLostResponse = backend.calls
          .where((call) => call.$1 == 37 && call.$2 == 4)
          .length;
      await expectLater(
        controller.saveNewNote(
          draft: lostResponseDraft,
          fields: lostResponseFields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        hasLength(addCountAfterLostResponse),
      );

      backend
        ..imageOcclusionCreated = false
        ..addedNote = null;
      final unknownCommitInitial = await controller.loadNewNote();
      final unknownCommitDraft = await controller.changeNewNoteType(
        draft: unknownCommitInitial,
        notetypeId: Int64(2),
        fields: unknownCommitInitial.content.values,
        tags: const [],
      );
      await controller.addImage(
        PickedNoteImage(name: 'unknown-commit.png', bytes: [12, 13]),
        retainForImageOcclusion: true,
      );
      await File('${mediaRoot.path}/media/unknown-commit.png')
          .writeAsBytes([12, 13]);
      const unknownCommitFields = [
        'unknown masks',
        '<img src="unknown-commit.png">',
        'Header',
        'Back extra',
        'Unknown commit comments',
      ];
      backend
        ..failNextImageOcclusionAddAfterCommit = true
        ..failNextMarkerLookup = true;
      await expectLater(
        controller.saveNewNote(
          draft: unknownCommitDraft,
          fields: unknownCommitFields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        unknownCommitDraft.pendingImageOcclusionCreation?.addAttempted,
        isTrue,
      );
      expect(
        unknownCommitDraft.pendingImageOcclusionCreation?.addConfirmed,
        isFalse,
      );
      backend.addedNote!.tags.removeWhere(
        (tag) => tag.startsWith('anki_editor_'),
      );
      final addCountAfterUnknownCommit = backend.calls
          .where((call) => call.$1 == 37 && call.$2 == 4)
          .length;
      await expectLater(
        controller.saveNewNote(
          draft: unknownCommitDraft,
          fields: unknownCommitFields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        hasLength(addCountAfterUnknownCommit),
      );

      backend
        ..imageOcclusionCreated = false
        ..addedNote = null;
      final deckRetryInitialDraft = await controller.loadNewNote();
      final deckRetryDraft = (await controller.changeNewNoteType(
        draft: deckRetryInitialDraft,
        notetypeId: Int64(2),
        fields: deckRetryInitialDraft.content.values,
        tags: const [],
      )).copyWith(deckId: Int64(50), deckName: 'Other');
      await controller.addImage(
        PickedNoteImage(name: 'deck-retry.png', bytes: [4, 5, 6]),
        retainForImageOcclusion: true,
      );
      await File('${mediaRoot.path}/media/deck-retry.png')
          .writeAsBytes([4, 5, 6]);
      const deckRetryFields = [
        'deck masks',
        '<img src="deck-retry.png">',
        'Header',
        'Back extra',
        'Comments before deck move',
      ];
      backend.failNextDeckMove = true;
      await expectLater(
        controller.saveNewNote(
          draft: deckRetryDraft,
          fields: deckRetryFields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      final updatesBeforeChangedRetry = backend.calls
          .where((call) => call.$1 == 25 && call.$2 == 5)
          .length;
      await expectLater(
        controller.saveNewNote(
          draft: deckRetryDraft,
          fields: [...deckRetryFields.take(4), 'Changed comments'],
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(backend.addedNote!.fields[4], 'Comments before deck move');
      expect(
        backend.calls.where((call) => call.$1 == 25 && call.$2 == 5),
        hasLength(updatesBeforeChangedRetry),
      );
    },
  );

  test(
    'new Image Occlusion drafts do not share a media recovery marker',
    () async {
      final backend = _NoteEditorCoreBackend(
        imageOcclusion: true,
        imageOcclusionExtraField: true,
      );
      final mediaRoot = await Directory.systemTemp.createTemp(
        'anki-image-occlusion-drafts-',
      );
      await Directory('${mediaRoot.path}/media').create();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => '${mediaRoot.path}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      addTearDown(() => mediaRoot.delete(recursive: true));

      final controller = CollectionCardBrowserController(runtime);
      final firstInitial = await controller.loadNewNote();
      final firstDraft = await controller.changeNewNoteType(
        draft: firstInitial,
        notetypeId: Int64(2),
        fields: firstInitial.content.values,
        tags: const [],
      );
      final secondInitial = await controller.loadNewNote();
      final secondDraft = (await controller.changeNewNoteType(
        draft: secondInitial,
        notetypeId: Int64(2),
        fields: secondInitial.content.values,
        tags: const [],
      )).copyWith(deckId: Int64(50), deckName: 'Other');
      await controller.addImage(
        PickedNoteImage(name: 'shared.png', bytes: [20, 21]),
        retainForImageOcclusion: true,
      );
      await File('${mediaRoot.path}/media/shared.png').writeAsBytes([20, 21]);
      const firstFields = [
        'shared masks',
        '<img src="shared.png">',
        'Header',
        'Back extra',
        'First draft comments',
      ];
      const secondFields = [
        'shared masks',
        '<img src="shared.png">',
        'Header',
        'Back extra',
        'Second draft comments',
      ];
      backend.failNextMarkerLookupAfterAdd = true;
      await expectLater(
        controller.saveNewNote(
          draft: firstDraft,
          fields: firstFields,
          tags: ['biology'],
        ),
        throwsA(isA<StateError>()),
      );
      expect(firstDraft.pendingImageOcclusionCreation, isNotNull);

      await controller.saveNewNote(
        draft: secondDraft,
        fields: secondFields,
        tags: ['biology'],
      );

      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        hasLength(2),
      );
      expect(secondDraft.coreNote!.id, Int64(91));
    },
  );

  test(
    'Core Image Occlusion rejects a reordered same-count note type',
    () async {
      final backend = _NoteEditorCoreBackend(imageOcclusion: true);
      final mediaRoot = await Directory.systemTemp.createTemp(
        'anki-image-occlusion-order-',
      );
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => '${mediaRoot.path}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      addTearDown(() => mediaRoot.delete(recursive: true));

      final controller = CollectionCardBrowserController(runtime);
      final initialDraft = await controller.loadNewNote();
      final draft = await controller.changeNewNoteType(
        draft: initialDraft,
        notetypeId: Int64(2),
        fields: initialDraft.content.values,
        tags: const [],
      );
      const fields = [
        'masks',
        '<img src="order.png">',
        'Header value',
        'Back Extra value',
      ];
      final originalDraftFields = List<String>.of(draft.coreNote!.fields);
      backend.reorderIoHeaderFields = true;

      await expectLater(
        controller.saveNewNote(draft: draft, fields: fields, tags: const []),
        throwsA(isA<StateError>()),
      );

      expect(draft.coreNote!.fields, originalDraftFields);
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        isEmpty,
      );
    },
  );

  test(
    'new Core note type fields are checked before saving a stale draft',
    () async {
      final backend = _NoteEditorCoreBackend(imageOcclusion: true);
      final mediaRoot = await Directory.systemTemp.createTemp(
        'anki-image-occlusion-fields-',
      );
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => '${mediaRoot.path}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      addTearDown(() => mediaRoot.delete(recursive: true));
      final controller = CollectionCardBrowserController(runtime);
      final initialDraft = await controller.loadNewNote();
      final draft = await controller.changeNewNoteType(
        draft: initialDraft,
        notetypeId: Int64(2),
        fields: initialDraft.content.values,
        tags: const [],
      );
      final originalFields = List<String>.of(draft.coreNote!.fields);
      backend.imageOcclusionExtraField = true;

      await expectLater(
        controller.saveNewNote(
          draft: draft,
          fields: [...originalFields],
          tags: const [],
        ),
        throwsA(isA<StateError>()),
      );

      expect(draft.coreNote!.fields, originalFields);
      expect(draft.pendingImageOcclusionCreation, isNull);
      expect(
        backend.calls.where((call) => call.$1 == 37 && call.$2 == 4),
        isEmpty,
      );
    },
  );

  test(
    'Core note editor undo uses Core after a successful note update',
    () async {
      final backend = _NoteEditorCoreBackend();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);

      final controller = CollectionCardBrowserController(runtime);
      expect(controller.canUndoNoteUpdate, isFalse);
      await controller.saveNote(Int64(9), ['edited'], []);
      expect(controller.canUndoNoteUpdate, isTrue);

      await controller.undoLastNoteUpdate();

      expect(controller.canUndoNoteUpdate, isFalse);
      expect(backend.calls.last.$1, 3);
      expect(backend.calls.last.$2, 8);
    },
  );

  test(
    'Core template changes clear stale note-update undo eligibility',
    () async {
      final backend = _NoteEditorCoreBackend();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);

      final controller = CollectionCardBrowserController(runtime);
      await controller.saveNote(Int64(9), ['edited'], []);
      expect(controller.canUndoNoteUpdate, isTrue);

      final templates = await controller.loadNotetypeTemplates(Int64(2));
      await controller.saveNotetypeTemplates(templates);
      expect(controller.canUndoNoteUpdate, isFalse);

      await controller.saveNote(Int64(9), ['edited again'], []);
      expect(controller.canUndoNoteUpdate, isTrue);
      await controller.restoreNotetypeToStock(Int64(2));
      expect(controller.canUndoNoteUpdate, isFalse);
    },
  );
}

final class _NoteEditorCoreBackend implements CoreBackendTransport {
  final configValues = <String, Object?>{};
  bool failRow = false;
  _NoteEditorCoreBackend({
    this.imageOcclusion = false,
    this.imageOcclusionExtraField = false,
    this.failBulkAction = false,
    this.bulkActionCount = 1,
  });

  final bool imageOcclusion;
  bool imageOcclusionExtraField;
  bool reorderIoHeaderFields = false;
  bool failBulkAction;
  bool failNextUndoStatusRead = false;
  bool failNextMarkerLookup = false;
  bool failNextMarkerLookupAfterAdd = false;
  bool failNextInitialMarkerLookup = false;
  bool failNextImageOcclusionAdd = false;
  bool failNextImageOcclusionAddAfterCommit = false;
  bool failNextNoteUpdate = false;
  final int bulkActionCount;
  final calls = <(int, int, Uint8List)>[];
  bool failNextDeckMove = false;
  notes.Note? addedNote;
  bool imageOcclusionCreated = false;
  final Set<Int64> cardlessNotes = {};
  final Map<Int64, Int64> cardDecks = {};
  int cardQueue = 0;
  String undoLabel = '';
  String redoLabel = '';

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    calls.add((serviceId, methodId, Uint8List.fromList(protobufRequest)));
    if (serviceId == 29 && methodId == 7 && failRow) {
      throw StateError('Injected row failure');
    }
    if (serviceId == 9 && methodId == 2) {
      final request = config_pb.SetConfigJsonRequest.fromBuffer(protobufRequest);
      expect(request.key, 'browserTableShowNotesMode');
      configValues[request.key] = jsonDecode(utf8.decode(request.valueJson));
      return generic.Empty().writeToBuffer();
    }
    if (serviceId == 29 && methodId == 2) {
      final query = search.SearchRequest.fromBuffer(protobufRequest).search;
      if (query.startsWith('tag:anki_editor_') &&
          imageOcclusionCreated &&
          failNextMarkerLookupAfterAdd) {
        failNextMarkerLookupAfterAdd = false;
        throw StateError('injected post-add marker lookup failure');
      }
      if (query.startsWith('tag:anki_editor_') &&
          !imageOcclusionCreated &&
          failNextInitialMarkerLookup) {
        failNextInitialMarkerLookup = false;
        throw StateError('injected initial Image Occlusion search failure');
      }
      if (query.startsWith('tag:anki_editor_') &&
          imageOcclusionCreated &&
          failNextMarkerLookup) {
        failNextMarkerLookup = false;
        throw StateError('injected Image Occlusion search failure');
      }
    }
    if (serviceId == 3 && methodId == 7 && failNextUndoStatusRead) {
      failNextUndoStatusRead = false;
      throw StateError('injected undo-status read failure');
    }
    if (failBulkAction && serviceId == 13) {
      throw StateError('injected Core bulk failure');
    }
    if (serviceId == 13 && methodId == 14) {
      final request = scheduler.BuryOrSuspendCardsRequest.fromBuffer(
        protobufRequest,
      );
      if (bulkActionCount > 0) {
        cardQueue = switch (request.mode) {
          scheduler.BuryOrSuspendCardsRequest_Mode.SUSPEND => -1,
          scheduler.BuryOrSuspendCardsRequest_Mode.BURY_USER => -3,
          _ => -2,
        };
        undoLabel =
            request.mode == scheduler.BuryOrSuspendCardsRequest_Mode.SUSPEND
            ? 'Suspend Cards'
            : 'Bury Cards';
      }
    }
    if (serviceId == 25 && methodId == 1) {
      final request = notes.AddNoteRequest.fromBuffer(protobufRequest);
      addedNote = notes.Note.fromBuffer(request.note.writeToBuffer())
        ..id = Int64(91);
      return notes.AddNoteResponse(
        noteId: Int64(91),
        changes: collection.OpChangesWithCount(count: 2),
      ).writeToBuffer();
    }
    if (serviceId == 37 && methodId == 4) {
      if (failNextImageOcclusionAdd) {
        failNextImageOcclusionAdd = false;
        throw StateError('injected Image Occlusion rejection');
      }
      final request = image_io.AddImageOcclusionNoteRequest.fromBuffer(
        protobufRequest,
      );
      final filename = request.imagePath.split(Platform.pathSeparator).last;
      imageOcclusionCreated = true;
      addedNote = notes.Note(
        id: Int64(91),
        notetypeId: request.notetypeId,
        fields: [
          request.occlusions,
          '<img src="$filename">',
          request.header,
          request.backExtra,
          if (imageOcclusionExtraField) '',
        ],
        tags: request.tags,
      );
      if (failNextImageOcclusionAddAfterCommit) {
        failNextImageOcclusionAddAfterCommit = false;
        throw StateError('injected post-commit Image Occlusion failure');
      }
      return collection.OpChanges().writeToBuffer();
    }
    if (serviceId == 41 && methodId == 1) {
      final request = media.AddMediaFileRequest.fromBuffer(protobufRequest);
      return generic.String(val: request.desiredName).writeToBuffer();
    }
    if (serviceId == 5 && methodId == 3) {
      if (failNextDeckMove) {
        failNextDeckMove = false;
        throw StateError('injected deck move failure');
      }
      final request = cards.SetDeckRequest.fromBuffer(protobufRequest);
      for (final cardId in request.cardIds) {
        cardDecks[cardId] = request.deckId;
      }
      return collection.OpChangesWithCount(count: request.cardIds.length)
          .writeToBuffer();
    }
    if (serviceId == 5 && methodId == 0) {
      final request = cards.CardId.fromBuffer(protobufRequest);
      return cards.Card(
        id: request.cid,
        noteId: addedNote != null ? Int64(91) : Int64(9),
        deckId: cardDecks[request.cid] ?? Int64.ONE,
        queue: cardQueue,
      ).writeToBuffer();
    }
    if (serviceId == 25 && methodId == 6) {
      final request = notes.NoteId.fromBuffer(protobufRequest);
      if (request.nid == Int64(91) && addedNote != null) {
        return addedNote!.writeToBuffer();
      }
    }
    if (serviceId == 25 && methodId == 12) {
      final request = notes.NoteId.fromBuffer(protobufRequest);
      if (cardlessNotes.contains(request.nid)) {
        return cards.CardIds().writeToBuffer();
      }
    }
    if (serviceId == 25 && methodId == 5 && addedNote != null) {
      if (failNextNoteUpdate) {
        failNextNoteUpdate = false;
        throw StateError('injected Core note update failure');
      }
      addedNote = notes.UpdateNotesRequest.fromBuffer(protobufRequest)
          .notes
          .single;
      return collection.OpChanges().writeToBuffer();
    }
    if (serviceId == 13 && methodId == 8) {
      cardQueue = 0;
      undoLabel = 'Restore Cards';
    }
    if (serviceId == 25 && methodId == 7) undoLabel = 'Delete Notes';
    if (serviceId == 3 && methodId == 8) {
      redoLabel = undoLabel;
      undoLabel = '';
    }
    if (serviceId == 3 && methodId == 9) {
      undoLabel = redoLabel;
      redoLabel = '';
    }
    return switch ((serviceId, methodId)) {
      (29, 1) => search.SearchResponse(ids: [Int64(42)]).writeToBuffer(),
      (29, 2) => () {
        final query = search.SearchRequest.fromBuffer(protobufRequest).search;
        if (query.startsWith('tag:anki_editor_')) {
          final marker = query.substring('tag:'.length);
          return search.SearchResponse(
            ids:
                imageOcclusionCreated &&
                    addedNote?.tags.contains(marker) == true
                ? [Int64(91)]
                : const [],
          ).writeToBuffer();
        }
        return search.SearchResponse(ids: [Int64(9)]).writeToBuffer();
      }(),
      (29, 7) => search.BrowserRow(
        cells: [search.BrowserRow_Cell(text: 'Front')],
      ).writeToBuffer(),
      (29, 8) => generic.Empty().writeToBuffer(),
      (5, 1) => collection.OpChanges().writeToBuffer(),
      (25, 12) => cards.CardIds(cids: [Int64(42), Int64(43)]).writeToBuffer(),
      (25, 6) => notes.Note(
        id: addedNote?.id ?? Int64(9),
        notetypeId: Int64(2),
        fields: imageOcclusion
            ? [
                'original masks',
                'image.png',
                'Original header',
                'Original back',
                if (imageOcclusionExtraField) 'Original comments',
              ]
            : ['original'],
      ).writeToBuffer(),
      (25, 5) => collection.OpChanges().writeToBuffer(),
      (25, 9) => collection.OpChangesWithCount().writeToBuffer(),
      (23, 1) => collection.OpChanges().writeToBuffer(),
      (23, 17) => collection.OpChanges().writeToBuffer(),
      (3, 8) => collection.OpChangesAfterUndo(
        newStatus: collection.UndoStatus(undo: undoLabel, redo: redoLabel),
      ).writeToBuffer(),
      (3, 7) => collection.UndoStatus(
        undo: undoLabel,
        redo: redoLabel,
      ).writeToBuffer(),
      (3, 9) => collection.OpChangesAfterUndo(
        newStatus: collection.UndoStatus(undo: undoLabel, redo: redoLabel),
      ).writeToBuffer(),
      (13, 8) => collection.OpChanges(card: true).writeToBuffer(),
      (13, 14) => collection.OpChangesWithCount(
        count: bulkActionCount,
      ).writeToBuffer(),
      (25, 7) => collection.OpChangesWithCount(
        count: bulkActionCount,
      ).writeToBuffer(),
      (37, 3) => collection.OpChanges().writeToBuffer(),
      (37, 2) => image_io.GetImageOcclusionFieldsResponse(
        fields: image_io.ImageOcclusionFieldIndexes(
          occlusions: 0,
          image: 1,
          header: reorderIoHeaderFields ? 3 : 2,
          backExtra: reorderIoHeaderFields ? 2 : 3,
        ),
      ).writeToBuffer(),
      (37, 4) => collection.OpChanges(card: true).writeToBuffer(),
      (37, 5) => collection.OpChanges().writeToBuffer(),
      (25, 3) => notes.DeckAndNotetype(
        deckId: Int64.ONE,
        notetypeId: Int64(2),
      ).writeToBuffer(),
      (23, 6) => notetypes.Notetype(
        id: Int64(2),
        name: imageOcclusion ? 'Image Occlusion' : 'Basic',
        fields: imageOcclusion
            ? [
                notetypes.Notetype_Field(name: 'Occlusions'),
                notetypes.Notetype_Field(name: 'Image'),
                notetypes.Notetype_Field(
                  name: reorderIoHeaderFields ? 'Back Extra' : 'Header',
                ),
                notetypes.Notetype_Field(
                  name: reorderIoHeaderFields ? 'Header' : 'Back Extra',
                ),
                if (imageOcclusionExtraField)
                  notetypes.Notetype_Field(name: 'Comments'),
              ]
            : [notetypes.Notetype_Field(name: 'Front')],
        config: imageOcclusion
            ? notetypes.Notetype_Config(
                originalStockKind: notetypes
                    .StockNotetype_OriginalStockKind
                    .ORIGINAL_STOCK_KIND_IMAGE_OCCLUSION,
              )
            : notetypes.Notetype_Config(
                originalStockKind: notetypes
                    .StockNotetype_OriginalStockKind
                    .ORIGINAL_STOCK_KIND_BASIC,
              ),
        templates: [
          notetypes.Notetype_Template(
            ord: generic.UInt32(val: 0),
            name: 'Card 1',
            config: notetypes.Notetype_Template_Config(
              id: Int64(1),
              qFormat: '{{Front}}',
              aFormat: '{{Back}}',
            ),
          ),
        ],
      ).writeToBuffer(),
      (25, 0) => notes.Note(
        notetypeId: Int64(2),
        fields: imageOcclusion
            ? ['', '', '', '', if (imageOcclusionExtraField) '']
            : [''],
      ).writeToBuffer(),
      (27, 6) => rendering.RenderCardResponse(
        questionNodes: [rendering.RenderedTemplateNode(text: 'front')],
        answerNodes: [rendering.RenderedTemplateNode(text: 'back')],
      ).writeToBuffer(),
      (7, 13) => decks.DeckNames(
        entries: [decks.DeckNameId(id: Int64.ONE, name: 'Default')],
      ).writeToBuffer(),
      (23, 8) => notetypes.NotetypeNames(
        entries: [
          notetypes.NotetypeNameId(
            id: Int64(2),
            name: imageOcclusion ? 'Image Occlusion' : 'Basic',
          ),
        ],
      ).writeToBuffer(),
      (45, 1) => generic.StringList().writeToBuffer(),
      (9, 4) => generic.Json(json: utf8.encode(jsonEncode(configValues))).writeToBuffer(),
      _ => throw StateError('Unexpected Core call $serviceId/$methodId'),
    };
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) async => Uint8List(0);

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {}

  @override
  Future<void> closeCollection() async {}

  @override
  Future<void> close() async {}
}
