/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/image_occlusion.pb.dart' as image_io;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:anki_dart/anki_dart.dart'
    show
        BrowserNoteTypeNameId,
        BrowserSearchFilters,
        BrowserSearchRequest,
        BrowserSearchHistoryEntry,
        BrowserSortCollectionOrdering;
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
    expect(controller.canPerformBulkActions, isFalse);
    expect(controller.canLoadCardInfo, isFalse);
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
      expect((backend.calls.last.$1, backend.calls.last.$2), (3, 1));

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
      expect(backend.calls.last.$2, 1);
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
  _NoteEditorCoreBackend({this.imageOcclusion = false});

  final bool imageOcclusion;
  final calls = <(int, int, Uint8List)>[];

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    calls.add((serviceId, methodId, Uint8List.fromList(protobufRequest)));
    return switch ((serviceId, methodId)) {
      (29, 1) => search.SearchResponse(ids: [Int64(42)]).writeToBuffer(),
      (29, 7) => search.BrowserRow(
        cells: [search.BrowserRow_Cell(text: 'Front')],
      ).writeToBuffer(),
      (29, 8) => generic.Empty().writeToBuffer(),
      (5, 0) => cards.Card(id: Int64(42), noteId: Int64(9)).writeToBuffer(),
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
      (3, 1) => collection.OpChangesAfterUndo().writeToBuffer(),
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
