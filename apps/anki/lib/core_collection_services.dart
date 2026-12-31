/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/tags.pb.dart' as tags;

import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_backend_protocol/anki/i18n.pb.dart' as i18n;
import 'package:anki_backend_protocol/anki/image_occlusion.pb.dart' as io;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    as card_rendering;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/config.pb.dart' as config;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as deck_config;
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
  static const backendNotesRemoveNotesMethodId = 7;
  static const backendNotetypesServiceId = 23;
  static const backendNotetypesGetMethodId = 6;
  static const backendNotetypesIdByNameMethodId = 10;
  static const backendImageOcclusionServiceId = 37;
  static const backendMediaServiceId = 41;
  static const backendMediaAddFileMethodId = 1;
  static const backendDecksServiceId = 7;
  static const backendDeckConfigServiceId = 11;
  static const backendDeckConfigGetMethodId = 1;
  static const backendDeckConfigGetForUpdateMethodId = 6;
  static const backendDeckConfigUpdateMethodId = 7;
  static const backendDeckConfigGetIgnoredBeforeCountMethodId = 8;
  static const backendDeckNewMethodId = 0;
  static const backendDeckAddMethodId = 1;
  static const backendDeckUpdateMethodId = 9;
  static const backendDeckTreeMethodId = 4;
  static const backendDeckGetMethodId = 8;
  static const backendDeckRemoveMethodId = 16;
  static const backendDeckRenameMethodId = 18;
  static const backendDeckAddOrUpdateFilteredMethodId = 20;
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
  static const backendCardsSetFlagMethodId = 4;
  static const backendCardsSetDeckMethodId = 3;
  static const backendConfigServiceId = 9;
  static const backendConfigGetAllConfigMethodId = 4;
  static const backendConfigSetConfigJsonNoUndoMethodId = 2;
  static const backendConfigGetPreferencesMethodId = 9;
  static const backendConfigSetPreferencesMethodId = 10;
  static const backendCardsUpdateMethodId = 1;
  static const backendSchedulerServiceId = 13;
  // BackendSchedulerService declares three methods before delegating the
  // SchedulerService RPCs. CustomStudy is SchedulerService method 24.
  static const backendSchedulerCustomStudyMethodId = 27;
  static const backendSchedulerCustomStudyDefaultsMethodId = 28;
  static const backendSchedulerEmptyFilteredDeckMethodId = 15;
  static const backendSchedulerRebuildFilteredDeckMethodId = 16;
  static const backendSchedulerUnburyDeckMethodId = 13;
  static const backendSchedulerBuryOrSuspendCardsMethodId = 14;
  static const backendSchedulerTimingTodayMethodId = 5;
  static const backendSchedulerOptimalRetentionParamsMethodId = 31;
  static const backendSchedulerComputeOptimalRetentionMethodId = 32;
  static const backendSchedulerSimulateFsrsReviewMethodId = 33;
  static const backendSchedulerSimulateFsrsWorkloadMethodId = 34;
  static const backendSchedulerEvaluateFsrsLegacyMethodId = 36;
  static const backendSchedulerComputeFsrsParamsMethodId = 30;
  static const backendSchedulerGetQueuedCardsMethodId = 3;
  static const backendSchedulerAnswerCardMethodId = 4;
  static const backendSearchServiceId = 29;
  static const backendCardRenderingServiceId = 27;
  static const backendCardRenderingGetEmptyCardsMethodId = 5;
  static const backendCardRenderingRenderExistingCardMethodId = 6;
  static const backendCardRenderingRenderUncommittedCardMethodId = 7;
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

  Future<collection.OpChanges> updateCard(cards.Card card) => _call(
    backendCardsServiceId,
    backendCardsUpdateMethodId,
    cards.UpdateCardsRequest(cards: [card]),
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChangesWithCount> setCardsDeck(
    cards.SetDeckRequest request,
  ) => _call(
    backendCardsServiceId,
    backendCardsSetDeckMethodId,
    request,
    collection.OpChangesWithCount.fromBuffer,
  );

  Future<collection.OpChangesWithCount> setCardFlag(
    cards.SetFlagRequest request,
  ) => _call(
    backendCardsServiceId,
    backendCardsSetFlagMethodId,
    request,
    collection.OpChangesWithCount.fromBuffer,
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
    backendSchedulerBuryOrSuspendCardsMethodId,
    request,
    collection.OpChangesWithCount.fromBuffer,
  );

  // BackendSchedulerService prepends three methods. Keep the method
  // numbers in sync with the pinned scheduler and search protobuf services.
  Future<collection.OpChangesWithCount> reorderCards(
    scheduler.SortCardsRequest request,
  ) => _call(
    backendSchedulerServiceId,
    21,
    request,
    collection.OpChangesWithCount.fromBuffer,
  );
  Future<collection.OpChangesWithCount> changeTags(
    Iterable<Int64> ids,
    String tag, {
    required bool remove,
  }) => _call(
    backendTagsServiceId,
    remove ? 8 : 7,
    tags.NoteIdsAndTagsRequest(noteIds: ids, tags: tag),
    collection.OpChangesWithCount.fromBuffer,
  );
  Future<collection.OpChanges> resetCards(
    scheduler.ScheduleCardsAsNewRequest request,
  ) => _call(
    backendSchedulerServiceId,
    17,
    request,
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChanges> setSelectedDueDate(
    scheduler.SetDueDateRequest request,
  ) => _call(
    backendSchedulerServiceId,
    19,
    request,
    collection.OpChanges.fromBuffer,
  );
  Future<collection.OpChanges> gradeSelectedNow(
    scheduler.GradeNowRequest request,
  ) => _call(
    backendSchedulerServiceId,
    20,
    request,
    collection.OpChanges.fromBuffer,
  );
  Future<collection.OpChangesWithCount> replaceSelectedText(
    search.FindAndReplaceRequest request,
  ) {
    if (request.nids.isEmpty || request.search.isEmpty) {
      throw ArgumentError('Selection and search required');
    }
    return _call(
      backendSearchServiceId,
      5,
      request,
      collection.OpChangesWithCount.fromBuffer,
    );
  }

  Future<collection.OpChanges> emptyFilteredDeck(Int64 deckId) => _call(
    backendSchedulerServiceId,
    backendSchedulerEmptyFilteredDeckMethodId,
    decks.DeckId(did: deckId),
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChangesWithCount> rebuildFilteredDeck(Int64 deckId) =>
      _call(
        backendSchedulerServiceId,
        backendSchedulerRebuildFilteredDeckMethodId,
        decks.DeckId(did: deckId),
        collection.OpChangesWithCount.fromBuffer,
      );

  Future<collection.OpChanges> unburyDeck(Int64 deckId) => _call(
    backendSchedulerServiceId,
    backendSchedulerUnburyDeckMethodId,
    scheduler.UnburyDeckRequest(
      deckId: deckId,
      mode: scheduler.UnburyDeckRequest_Mode.ALL,
    ),
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChanges> customStudy(
    scheduler.CustomStudyRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerCustomStudyMethodId,
    request,
    collection.OpChanges.fromBuffer,
  );

  Future<scheduler.QueuedCards> getQueuedCards(
    scheduler.GetQueuedCardsRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerGetQueuedCardsMethodId,
    request,
    scheduler.QueuedCards.fromBuffer,
  );

  Future<collection.OpChanges> answerCard(scheduler.CardAnswer request) =>
      _call(
        backendSchedulerServiceId,
        backendSchedulerAnswerCardMethodId,
        request,
        collection.OpChanges.fromBuffer,
      );

  Future<config.Preferences> getPreferences() => _call(
    backendConfigServiceId,
    backendConfigGetPreferencesMethodId,
    generic.Empty(),
    config.Preferences.fromBuffer,
  );

  Future<collection.OpChanges> setPreferences(config.Preferences request) =>
      _call(
        backendConfigServiceId,
        backendConfigSetPreferencesMethodId,
        request,
        collection.OpChanges.fromBuffer,
      );

  Future<generic.Json> getAllConfig() => _call(
    backendConfigServiceId,
    backendConfigGetAllConfigMethodId,
    generic.Empty(),
    generic.Json.fromBuffer,
  );

  Future<void> setConfigJsonNoUndo(String key, List<int> json) async {
    await _call(
      backendConfigServiceId,
      backendConfigSetConfigJsonNoUndoMethodId,
      config.SetConfigJsonRequest(key: key, valueJson: json),
      generic.Empty.fromBuffer,
    );
  }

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
    backendNotesRemoveNotesMethodId,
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

  Future<decks.DeckNames> getDeckNames({bool includeFiltered = false}) => _call(
    backendDecksServiceId,
    13,
    decks.GetDeckNamesRequest(
      skipEmptyDefault: false,
      includeFiltered: includeFiltered,
    ),
    decks.DeckNames.fromBuffer,
  );

  Future<decks.DeckId> getDeckIdByName(String name) => _call(
    backendDecksServiceId,
    7,
    generic.String(val: name),
    decks.DeckId.fromBuffer,
  );

  /// Verifies the *actual backend* is using only the pinned English template
  /// for this particular session name. A client locale is not evidence.
  /// Other resource layouts/locales deliberately return no verified name.
  Future<String?> verifiedCustomStudySessionName() async {
    const backendI18nService = 35; // pinned descriptor index
    const i18nResourcesMethod = 2;
    final response = await _call(
      backendI18nService,
      i18nResourcesMethod,
      i18n.I18nResourcesRequest(modules: ['custom_study']),
      generic.Json.fromBuffer,
    );
    final decoded = jsonDecode(utf8.decode(response.json));
    if (decoded is! Map<String, dynamic>) return null;
    final languages = decoded['langs'];
    final resources = decoded['resources'];
    if (languages is! List ||
        languages.length != 1 ||
        languages.single != 'en-US' ||
        resources is! List ||
        resources.length != 1 ||
        resources.single is! String) {
      return null;
    }
    final lines = (resources.single as String).split('\n');
    const key = 'custom-study-custom-study-session';
    const name = 'Custom Study Session';
    final matches = <int>[
      for (var index = 0; index < lines.length; index++)
        if (lines[index].startsWith('$key ')) index,
    ];
    if (matches.length != 1 || lines[matches.single] != '$key = $name') {
      return null;
    }
    final next = matches.single + 1;
    if (next < lines.length &&
        (lines[next].startsWith(' ') || lines[next].startsWith('\t'))) {
      return null;
    }
    return name;
  }

  /// Exact collection deck and descendant IDs, without scheduler due counts
  /// or deck-name wildcard conversion (pinned DecksService RPC 14).
  Future<decks.DeckNames> getDeckAndChildNames(Int64 deckId) => _call(
    backendDecksServiceId,
    14,
    decks.DeckId(did: deckId),
    decks.DeckNames.fromBuffer,
  );

  Future<decks.DeckTreeNode> deckTree(decks.DeckTreeRequest request) => _call(
    backendDecksServiceId,
    backendDeckTreeMethodId,
    request,
    decks.DeckTreeNode.fromBuffer,
  );

  Future<decks.Deck> newDeck() => _call(
    backendDecksServiceId,
    backendDeckNewMethodId,
    generic.Empty(),
    decks.Deck.fromBuffer,
  );

  Future<collection.OpChangesWithId> addDeck(decks.Deck deck) => _call(
    backendDecksServiceId,
    backendDeckAddMethodId,
    deck,
    collection.OpChangesWithId.fromBuffer,
  );

  Future<decks.Deck> getDeck(Int64 deckId) => _call(
    backendDecksServiceId,
    backendDeckGetMethodId,
    decks.DeckId(did: deckId),
    decks.Deck.fromBuffer,
  );

  Future<deck_config.DeckConfig> getDeckConfig(Int64 configId) => _call(
    backendDeckConfigServiceId,
    backendDeckConfigGetMethodId,
    deck_config.DeckConfigId(dcid: configId),
    deck_config.DeckConfig.fromBuffer,
  );

  Future<deck_config.DeckConfigsForUpdate> getDeckConfigsForUpdate(
    Int64 deckId,
  ) => _call(
    backendDeckConfigServiceId,
    backendDeckConfigGetForUpdateMethodId,
    decks.DeckId(did: deckId),
    deck_config.DeckConfigsForUpdate.fromBuffer,
  );

  Future<collection.OpChanges> updateDeckConfigs(
    deck_config.UpdateDeckConfigsRequest request,
  ) => _call(
    backendDeckConfigServiceId,
    backendDeckConfigUpdateMethodId,
    request,
    collection.OpChanges.fromBuffer,
  );

  Future<deck_config.GetIgnoredBeforeCountResponse> getIgnoredBeforeCount(
    deck_config.GetIgnoredBeforeCountRequest request,
  ) => _call(
    backendDeckConfigServiceId,
    backendDeckConfigGetIgnoredBeforeCountMethodId,
    request,
    deck_config.GetIgnoredBeforeCountResponse.fromBuffer,
  );

  Future<scheduler.SchedTimingTodayResponse> schedulerTimingToday() => _call(
    backendSchedulerServiceId,
    backendSchedulerTimingTodayMethodId,
    generic.Empty(),
    scheduler.SchedTimingTodayResponse.fromBuffer,
  );

  Future<scheduler.GetOptimalRetentionParametersResponse>
  getOptimalRetentionParameters(
    scheduler.GetOptimalRetentionParametersRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerOptimalRetentionParamsMethodId,
    request,
    scheduler.GetOptimalRetentionParametersResponse.fromBuffer,
  );

  Future<scheduler.ComputeOptimalRetentionResponse> computeOptimalRetention(
    scheduler.SimulateFsrsReviewRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerComputeOptimalRetentionMethodId,
    request,
    scheduler.ComputeOptimalRetentionResponse.fromBuffer,
  );

  Future<scheduler.SimulateFsrsReviewResponse> simulateFsrsReview(
    scheduler.SimulateFsrsReviewRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerSimulateFsrsReviewMethodId,
    request,
    scheduler.SimulateFsrsReviewResponse.fromBuffer,
  );

  Future<scheduler.SimulateFsrsWorkloadResponse> simulateFsrsWorkload(
    scheduler.SimulateFsrsReviewRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerSimulateFsrsWorkloadMethodId,
    request,
    scheduler.SimulateFsrsWorkloadResponse.fromBuffer,
  );

  Future<scheduler.EvaluateParamsResponse> evaluateFsrsParametersLegacy(
    scheduler.EvaluateParamsLegacyRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerEvaluateFsrsLegacyMethodId,
    request,
    scheduler.EvaluateParamsResponse.fromBuffer,
  );

  Future<scheduler.ComputeFsrsParamsResponse> computeFsrsParameters(
    scheduler.ComputeFsrsParamsRequest request,
  ) => _call(
    backendSchedulerServiceId,
    backendSchedulerComputeFsrsParamsMethodId,
    request,
    scheduler.ComputeFsrsParamsResponse.fromBuffer,
  );

  Future<collection.OpChangesWithCount> removeDecks(List<Int64> deckIds) =>
      _call(
        backendDecksServiceId,
        backendDeckRemoveMethodId,
        decks.DeckIds(dids: deckIds),
        collection.OpChangesWithCount.fromBuffer,
      );

  Future<collection.OpChanges> renameDeck(Int64 deckId, String name) => _call(
    backendDecksServiceId,
    backendDeckRenameMethodId,
    decks.RenameDeckRequest(deckId: deckId, newName: name),
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChanges> updateDeck(decks.Deck deck) => _call(
    backendDecksServiceId,
    backendDeckUpdateMethodId,
    deck,
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChangesWithId> addOrUpdateFilteredDeck(
    decks.FilteredDeckForUpdate request,
  ) => _call(
    backendDecksServiceId,
    backendDeckAddOrUpdateFilteredMethodId,
    request,
    collection.OpChangesWithId.fromBuffer,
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
    backendNotetypesGetMethodId,
    notetypes.NotetypeId(ntid: id),
    notetypes.Notetype.fromBuffer,
  );

  Future<notetypes.NotetypeId> getNotetypeIdByName(String name) => _call(
    backendNotetypesServiceId,
    backendNotetypesIdByNameMethodId,
    generic.String(val: name),
    notetypes.NotetypeId.fromBuffer,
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
    // Two backend-owned methods precede CardRenderingService's method 5.
    7,
    request,
    card_rendering.RenderCardResponse.fromBuffer,
  );

  Future<card_rendering.RenderCardResponse> renderExistingCard(
    card_rendering.RenderExistingCardRequest request,
  ) => _call(
    backendCardRenderingServiceId,
    // RenderExistingCard follows the two backend-owned methods and
    // GetEmptyCards in CardRenderingService's method order.
    6,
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

  Future<generic.String> addMediaFile(media.AddMediaFileRequest request) =>
      _call(
        backendMediaServiceId,
        backendMediaAddFileMethodId,
        request,
        generic.String.fromBuffer,
      );
}
