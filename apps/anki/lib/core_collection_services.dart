/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_backend_protocol/anki/image_occlusion.pb.dart' as io;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    as card_rendering;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessage;

/// Typed access to the pinned Core backend service descriptors used by
/// collection-backed browser operations.
///
/// Service IDs are the `Backend*Service` descriptor IDs in
/// `anki_descriptors.bin`, not the paired collection-facing service IDs. The
/// pinned proto schemas declare these backend services empty and document that
/// they implicitly include RPCs not listed there, so method IDs retain the
/// corresponding service's RPC order. Messages are the generated versions of
/// the pinned Core protobufs.
final class CoreCollectionServices {
  CoreCollectionServices(this._run);

  final Future<Uint8List> Function(int serviceId, int methodId, Uint8List data)
  _run;

  static const backendNotesServiceId = 25;
  static const backendNotetypesServiceId = 23;
  static const backendImageOcclusionServiceId = 37;
  static const backendDecksServiceId = 7;
  static const backendDeckTreeMethodId = 4;
  static const backendDeckSetCollapsedMethodId = 11;
  static const backendDeckSetCurrentMethodId = 22;
  static const backendDeckGetCurrentMethodId = 23;
  static const backendCollectionServiceId = 3;
  // BackendCollectionService declares six methods before delegating the
  // remaining CollectionService methods: Open, Close, CreateBackup,
  // AwaitBackupCompletion, LatestProgress, and SetWantsAbort.
  static const backendCollectionLatestProgressMethodId = 4;
  static const backendCollectionCheckDatabaseMethodId = 6;
  static const backendCollectionGetUndoStatusMethodId = 7;
  static const backendCollectionUndoMethodId = 8;
  static const backendCollectionRedoMethodId = 9;
  static const backendTagsServiceId = 45;
  static const backendCardsServiceId = 5;
  static const backendSchedulerServiceId = 13;
  // BackendSchedulerService declares three methods before delegating the
  // SchedulerService RPCs. CustomStudy is SchedulerService method 24.
  static const backendSchedulerCustomStudyMethodId = 27;
  static const backendSchedulerCustomStudyDefaultsMethodId = 28;
  static const backendSearchServiceId = 29;
  static const backendCardRenderingServiceId = 27;
  static const backendCardRenderingGetEmptyCardsMethodId = 5;
  static const backendCardsRemoveCardsMethodId = 2;
  final Map<Int64, Uint8List> _pendingAfterUpdates = {};

  Future<TResponse> _call<TResponse>(
    int serviceId,
    int methodId,
    Object request,
    TResponse Function(List<int>) decode,
  ) async => decode(
    await _run(
      serviceId,
      methodId,
      Uint8List.fromList((request as GeneratedMessage).writeToBuffer()),
    ),
  );

  // BackendNotesService dispatches these NotesService RPCs in proto order.
  Future<notes.Note> getNote(Int64 noteId) => _call(
    backendNotesServiceId,
    6,
    notes.NoteId(nid: noteId),
    notes.Note.fromBuffer,
  );

  Future<cards.Card> getCard(Int64 cardId) => _call(
    backendCardsServiceId,
    0,
    cards.CardId(cid: cardId),
    cards.Card.fromBuffer,
  );

  Future<card_rendering.EmptyCardsReport> getEmptyCards() => _call(
    backendCardRenderingServiceId,
    backendCardRenderingGetEmptyCardsMethodId,
    generic.Empty(),
    card_rendering.EmptyCardsReport.fromBuffer,
  );

  Future<collection.OpChangesWithCount> removeCards(
    cards.RemoveCardsRequest request,
  ) => _call(
    backendCardsServiceId,
    backendCardsRemoveCardsMethodId,
    request,
    collection.OpChangesWithCount.fromBuffer,
  );

  Future<cards.CardIds> cardsOfNote(Int64 noteId) => _call(
    backendNotesServiceId,
    12,
    notes.NoteId(nid: noteId),
    cards.CardIds.fromBuffer,
  );

  Future<collection.OpChangesWithCount> buryOrSuspendCards(
    scheduler.BuryOrSuspendCardsRequest request,
  ) => _call(
    backendSchedulerServiceId,
    10,
    request,
    collection.OpChangesWithCount.fromBuffer,
  );

  Future<collection.OpChanges> customStudy(
    scheduler.CustomStudyRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerCustomStudyMethodId,
    request,
    collection.OpChanges.fromBuffer,
  );

  Future<scheduler.CustomStudyDefaultsResponse> customStudyDefaults(
    scheduler.CustomStudyDefaultsRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerCustomStudyDefaultsMethodId,
    request,
    scheduler.CustomStudyDefaultsResponse.fromBuffer,
  );

  Future<collection.OpChanges> restoreBuriedAndSuspendedCards(
    cards.CardIds request,
  ) => _call(
    backendSchedulerServiceId,
    8,
    request,
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChangesWithCount> removeNotes(
    notes.RemoveNotesRequest request,
  ) => _call(
    backendNotesServiceId,
    7,
    request,
    collection.OpChangesWithCount.fromBuffer,
  );

  Future<collection.UndoStatus> getUndoStatus() => _call(
    backendCollectionServiceId,
    backendCollectionGetUndoStatusMethodId,
    generic.Empty(),
    collection.UndoStatus.fromBuffer,
  );

  Future<notes.Note> newNote(Int64 notetypeId) => _call(
    backendNotesServiceId,
    0,
    notetypes.NotetypeId(ntid: notetypeId),
    notes.Note.fromBuffer,
  );

  Future<notes.DeckAndNotetype> defaultsForAdding({
    Int64 homeDeckId = Int64.ZERO,
  }) => _call(
    backendNotesServiceId,
    3,
    notes.DefaultsForAddingRequest(homeDeckOfCurrentReviewCard: homeDeckId),
    notes.DeckAndNotetype.fromBuffer,
  );

  Future<notes.AddNoteResponse> addNote(notes.AddNoteRequest request) => _call(
    backendNotesServiceId,
    1,
    request,
    notes.AddNoteResponse.fromBuffer,
  );

  Future<notetypes.NotetypeNames> getNotetypeNames() => _call(
    backendNotetypesServiceId,
    8,
    generic.Empty(),
    notetypes.NotetypeNames.fromBuffer,
  );

  Future<decks.DeckNames> getDeckNames() => _call(
    backendDecksServiceId,
    13,
    decks.GetDeckNamesRequest(skipEmptyDefault: false, includeFiltered: false),
    decks.DeckNames.fromBuffer,
  );

  Future<decks.DeckTreeNode> deckTree(decks.DeckTreeRequest request) => _call(
    backendDecksServiceId,
    backendDeckTreeMethodId,
    request,
    decks.DeckTreeNode.fromBuffer,
  );

  Future<decks.Deck> getCurrentDeck() => _call(
    backendDecksServiceId,
    backendDeckGetCurrentMethodId,
    generic.Empty(),
    decks.Deck.fromBuffer,
  );

  Future<void> setCurrentDeck(decks.DeckId request) async {
    await _call(
      backendDecksServiceId,
      backendDeckSetCurrentMethodId,
      request,
      generic.Empty.fromBuffer,
    );
  }

  Future<void> setDeckCollapsed(decks.SetDeckCollapsedRequest request) async {
    await _call(
      backendDecksServiceId,
      backendDeckSetCollapsedMethodId,
      request,
      generic.Empty.fromBuffer,
    );
  }

  Future<search.SearchResponse> searchCards(
    String query, {
    search.SortOrder? order,
  }) => _call(
    backendSearchServiceId,
    1,
    search.SearchRequest(search: query, order: order),
    search.SearchResponse.fromBuffer,
  );

  Future<search.SearchResponse> searchNotes(
    String query, {
    search.SortOrder? order,
  }) => _call(
    backendSearchServiceId,
    2,
    search.SearchRequest(search: query, order: order),
    search.SearchResponse.fromBuffer,
  );

  Future<search.BrowserRow> browserRowForId(Int64 id) => _call(
    backendSearchServiceId,
    7,
    generic.Int64(val: id),
    search.BrowserRow.fromBuffer,
  );

  Future<void> setActiveBrowserColumns(List<String> columns) async {
    await _call(
      backendSearchServiceId,
      8,
      generic.StringList(vals: columns),
      generic.Empty.fromBuffer,
    );
  }

  Future<collection.OpChangesAfterUndo> undoCollection() => _call(
    backendCollectionServiceId,
    backendCollectionUndoMethodId,
    generic.Empty(),
    collection.OpChangesAfterUndo.fromBuffer,
  );

  Future<collection.OpChangesAfterUndo> redoCollection() => _call(
    backendCollectionServiceId,
    backendCollectionRedoMethodId,
    generic.Empty(),
    collection.OpChangesAfterUndo.fromBuffer,
  );

  Future<generic.StringList> getAllTags() => _call(
    backendTagsServiceId,
    1,
    generic.Empty(),
    generic.StringList.fromBuffer,
  );

  Future<void> updateNote(notes.Note note) async {
    final previous = _pendingAfterUpdates[note.id];
    if (previous != null) {
      await finishPendingNoteUpdate(note.id);
      if (_bytesEqual(previous, note.writeToBuffer())) return;
    }
    await _call(
      backendNotesServiceId,
      5,
      notes.UpdateNotesRequest(notes: [note]),
      collection.OpChanges.fromBuffer,
    );
    _pendingAfterUpdates[note.id] = Uint8List.fromList(note.writeToBuffer());
    await finishPendingNoteUpdate(note.id);
  }

  bool hasPendingNoteUpdate(Int64 noteId) =>
      _pendingAfterUpdates.containsKey(noteId);

  Future<void> finishPendingNoteUpdate(Int64 noteId) async {
    if (!_pendingAfterUpdates.containsKey(noteId)) return;
    await _call(
      backendNotesServiceId,
      9,
      notes.AfterNoteUpdatesRequest(
        nids: [noteId],
        markNotesModified: true,
        generateCards: true,
      ),
      collection.OpChangesWithCount.fromBuffer,
    );
    _pendingAfterUpdates.remove(noteId);
  }

  bool _bytesEqual(List<int> left, List<int> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  Future<notes.NoteFieldsCheckResponse> checkNoteFields(notes.Note note) =>
      _call(
        backendNotesServiceId,
        11,
        note,
        notes.NoteFieldsCheckResponse.fromBuffer,
      );

  // BackendNotetypesService dispatches NotetypesService RPCs in proto order.
  Future<notetypes.Notetype> getNotetype(Int64 id) => _call(
    backendNotetypesServiceId,
    6,
    notetypes.NotetypeId(ntid: id),
    notetypes.Notetype.fromBuffer,
  );

  Future<collection.OpChangesWithId> addNotetype(notetypes.Notetype type) =>
      _call(
        backendNotetypesServiceId,
        0,
        type,
        collection.OpChangesWithId.fromBuffer,
      );

  Future<collection.OpChangesWithId> addStockNotetype(
    notetypes.StockNotetype_Kind kind,
  ) async {
    final stock = await _call(
      backendNotetypesServiceId,
      5,
      notetypes.StockNotetype(kind: kind),
      generic.Json.fromBuffer,
    );
    return _call(
      backendNotetypesServiceId,
      2,
      generic.Json(json: stock.json),
      collection.OpChangesWithId.fromBuffer,
    );
  }

  Future<collection.OpChanges> updateNotetype(notetypes.Notetype type) => _call(
    backendNotetypesServiceId,
    1,
    type,
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChanges> removeNotetype(Int64 id) => _call(
    backendNotetypesServiceId,
    11,
    notetypes.NotetypeId(ntid: id),
    collection.OpChanges.fromBuffer,
  );

  Future<notetypes.ChangeNotetypeInfo> getChangeNotetypeInfo({
    required Int64 oldNotetypeId,
    required Int64 newNotetypeId,
  }) => _call(
    backendNotetypesServiceId,
    14,
    notetypes.GetChangeNotetypeInfoRequest(
      oldNotetypeId: oldNotetypeId,
      newNotetypeId: newNotetypeId,
    ),
    notetypes.ChangeNotetypeInfo.fromBuffer,
  );

  Future<collection.OpChanges> changeNotetype(
    notetypes.ChangeNotetypeRequest request,
  ) => _call(
    backendNotetypesServiceId,
    15,
    request,
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChanges> restoreNotetypeToStock(
    notetypes.RestoreNotetypeToStockRequest request,
  ) => _call(
    backendNotetypesServiceId,
    17,
    request,
    collection.OpChanges.fromBuffer,
  );

  Future<card_rendering.RenderCardResponse> renderUncommittedCard(
    card_rendering.RenderUncommittedCardRequest request,
  ) => _call(
    backendCardRenderingServiceId,
    // Three backend-owned methods precede CardRenderingService's method 4.
    7,
    request,
    card_rendering.RenderCardResponse.fromBuffer,
  );

  // BackendImageOcclusionService dispatches these RPCs in proto order.
  Future<collection.OpChanges> addImageOcclusionNotetype() => _call(
    backendImageOcclusionServiceId,
    3,
    generic.Empty(),
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChanges> addImageOcclusionNote(
    io.AddImageOcclusionNoteRequest request,
  ) => _call(
    backendImageOcclusionServiceId,
    4,
    request,
    collection.OpChanges.fromBuffer,
  );

  Future<io.GetImageOcclusionFieldsResponse> getImageOcclusionFields(
    Int64 notetypeId,
  ) => _call(
    backendImageOcclusionServiceId,
    2,
    io.GetImageOcclusionFieldsRequest(notetypeId: notetypeId),
    io.GetImageOcclusionFieldsResponse.fromBuffer,
  );

  Future<collection.OpChanges> updateImageOcclusionNote(
    io.UpdateImageOcclusionNoteRequest request,
  ) => _call(
    backendImageOcclusionServiceId,
    5,
    request,
    collection.OpChanges.fromBuffer,
  );
}
