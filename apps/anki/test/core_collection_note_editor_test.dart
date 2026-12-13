/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/card_browser_screen.dart' show CardBrowserBulkAction;
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart' as rendering;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/image_occlusion.pb.dart' as image_io;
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
    expect(request.browser, isTrue);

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
    await controller.load();
    await controller.updateMode(BrowserColumnMode.notes);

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

      await expectLater(
        controller.saveNote(
          Int64(9),
          ['mask-data', 'changed.png', 'Header', 'Back extra'],
          ['biology'],
        ),
        throwsA(isA<UnsupportedError>()),
      );

      final draft = await controller.loadNewNote();
      await expectLater(
        controller.saveNewNote(
          draft: draft.copyWith(deckId: Int64(50), deckName: 'Other'),
          fields: ['mask-data', 'image.png', 'Header', 'Back extra'],
          tags: ['biology'],
        ),
        throwsA(isA<UnsupportedError>()),
      );
      final count = await controller.saveNewNote(
        draft: draft,
        fields: ['mask-data', 'image.png', 'Header', 'Back extra'],
        tags: ['biology'],
      );
      final add = image_io.AddImageOcclusionNoteRequest.fromBuffer(
        backend.calls.last.$3,
      );
      expect((backend.calls.last.$1, backend.calls.last.$2), (37, 4));
      expect(add.imagePath, 'image.png');
      expect(add.occlusions, 'mask-data');
      expect(add.header, 'Header');
      expect(add.backExtra, 'Back extra');
      expect(add.tags, ['biology']);
      expect(add.notetypeId, Int64(2));
      expect(count, 1);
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
  _NoteEditorCoreBackend({
    this.imageOcclusion = false,
    this.failBulkAction = false,
    this.bulkActionCount = 1,
  });

  final bool imageOcclusion;
  bool failBulkAction;
  bool failNextUndoStatusRead = false;
  final int bulkActionCount;
  final calls = <(int, int, Uint8List)>[];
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
      (29, 2) => search.SearchResponse(ids: [Int64(9)]).writeToBuffer(),
      (29, 7) => search.BrowserRow(
        cells: [search.BrowserRow_Cell(text: 'Front')],
      ).writeToBuffer(),
      (29, 8) => generic.Empty().writeToBuffer(),
      (5, 0) => cards.Card(
        id: Int64(42),
        noteId: Int64(9),
        queue: cardQueue,
      ).writeToBuffer(),
      (5, 1) => collection.OpChanges().writeToBuffer(),
      (25, 12) => cards.CardIds(
        cids: notes.NoteId.fromBuffer(protobufRequest).nid == Int64(91)
            ? const []
            : [Int64(42), Int64(43)],
      ).writeToBuffer(),
      (25, 6) => notes.Note(
        id: Int64(9),
        notetypeId: Int64(2),
        fields: imageOcclusion
            ? [
                'original masks',
                'image.png',
                'Original header',
                'Original back',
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
          header: 2,
          backExtra: 3,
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
                notetypes.Notetype_Field(name: 'Header'),
                notetypes.Notetype_Field(name: 'Back Extra'),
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
        fields: imageOcclusion ? ['', '', '', ''] : [''],
      ).writeToBuffer(),
      (27, 6) => rendering.RenderCardResponse(
        questionNodes: [rendering.RenderedTemplateNode(text: 'front')],
        answerNodes: [rendering.RenderedTemplateNode(text: 'back')],
      ).writeToBuffer(),
      (7, 13) => decks.DeckNames(
        entries: [decks.DeckNameId(id: Int64.ONE, name: 'Default')],
      ).writeToBuffer(),
      (23, 8) => notetypes.NotetypeNames(
        entries: [notetypes.NotetypeNameId(id: Int64(2), name: 'Basic')],
      ).writeToBuffer(),
      (45, 1) => generic.StringList().writeToBuffer(),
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
