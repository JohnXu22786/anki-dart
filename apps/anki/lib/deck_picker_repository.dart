/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/decks.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    as card_rendering;
import 'package:anki_backend_protocol/anki/import_export.pb.dart'
    as import_proto;
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync_proto;
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show GraphPreferences, GraphsResponse;
import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    as collection_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart'
    show DeckConfig_Config_LeechAction;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    show
        SimulateFsrsReviewRequest,
        SimulateFsrsReviewResponse,
        SimulateFsrsWorkloadResponse;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_backend_models/anki_backend_models.dart'
    show
        DeckConfig,
        FilteredDeckKind,
        FsrsComputeRetentionProgress,
        FsrsTrainingProgress,
        NormalDeckKind,
        checkAndFillFsrsSimulationParameters,
        normalizeDeckName;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_search_parser/anki_search_parser.dart' show deckSearch;
import 'package:anki_dart/anki_dart.dart'
    show
        CustomStudyCramKind,
        FilteredDeckOptions,
        SearchTermState,
        buildCustomStudySearch,
        buildForgottenCardsAvailabilitySearch,
        buildReviewAheadAvailabilitySearch,
        projectTagsDialogInitialization,
        validateCustomStudyInput,
        validateForgottenCardsDays,
        validateReviewAheadDays,
        validatePreviewNewCardsDays;
import 'package:anki_dart/anki_dart.dart' show AnswerAction, QuestionAction;
import 'package:anki_dart/deck_picker.dart' show DeckPickerExportDeckRequest;
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';

import 'collection_runtime.dart';
import 'core_collection_flows.dart';
import 'core_collection_services.dart';
import 'collection_card_browser_controller.dart';
import 'deck_description_editor.dart';
import 'deck_options_editor.dart';
import 'custom_study_review_ahead_request.dart';
import 'custom_study_forgotten_cards_request.dart';
import 'custom_study_preview_new_cards_request.dart';
import 'deck_picker_screen.dart';
import 'reviewer_session_controller.dart';
import 'note_editor_screen.dart';
import 'text_export_delivery.dart';
import 'statistics_media_repository.dart';
import 'import_file.dart';
import 'empty_cards_screen.dart';
import 'sync_auth_store.dart';

Int64 _customStudyDeckId(DeckPickerDeck deck) =>
    deck.exactId ??
    (throw StateError('exact deck ID required for Custom Study'));

Int64 _fsrsIgnoreRevlogsBefore(String value) {
  if (value.isEmpty) return Int64.ZERO;
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) throw FormatException('Error parsing date: $value');
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final utcMidnight = DateTime.utc(year, month, day);
  if (utcMidnight.year != year ||
      utcMidnight.month != month ||
      utcMidnight.day != day) {
    throw FormatException('Error parsing date: $value');
  }
  return Int64(utcMidnight.millisecondsSinceEpoch);
}

/// Collection-backed Deck Picker projection shared by all Flutter targets.
/// Unsupported feature routes fail visibly until their backend units are
/// implemented; successful-looking placeholder actions are not emitted.
final class CollectionDeckPickerRepository
    implements
        DeckPickerRepository,
        DeckPickerNewNotePortProvider,
        DeckPickerExactBrowseDeckProvider,
        DeckPickerExactStudyProvider,
        DeckPickerExportDeckProvider,
        DeckPickerImportProvider,
        DeckPickerCsvImportProvider,
        DeckPickerSyncAccountProvider,
        DeckPickerMediaSyncProvider,
        DeckPickerPersistedAuthProvider,
        DeckPickerRenameProvider,
        DeckPickerCreateSubdeckProvider,
        DeckPickerDeleteProvider,
        DeckPickerRebuildFilteredDeckProvider,
        DeckPickerUnburyProvider,
        DeckPickerEmptyFilteredDeckProvider,
        DeckPickerDescriptionProvider,
        DeckPickerCollectionDayProvider,
        DeckPickerCustomStudyProvider,
        DeckPickerCustomStudyTagDefaultsProvider,
        DeckPickerReviewAheadProvider,
        DeckPickerForgottenCardsProvider,
        DeckPickerPreviewNewCardsProvider,
        DeckPickerOptionsProvider,
        DeckPickerIgnoredBeforeCountProvider,
        DeckPickerFsrsSimulationProvider,
        DeckPickerFsrsOptimalRetentionProvider,
        DeckPickerCurrentPresetFsrsParametersProvider,
        DeckPickerFsrsLegacyEvaluationProvider,
        DeckPickerFsrsHealthCheckProvider,
        DeckPickerFsrsOptimizationProvider,
        DeckPickerExtendLimitsProvider,
        DeckPickerCollectionUndoProvider,
        DeckPickerDatabaseCheckProvider,
        StatisticsMediaProvider,
        EmptyCardsProvider {
  @override
  bool get isCoreStatisticsAvailable => collections.coreOwnsCollection;

  @override
  Future<GraphsResponse> loadStatisticsReport({
    String search = '',
    int days = 31,
  }) =>
      CollectionStatisticsMediaProvider(collections)
          .loadStatisticsReport(search: search, days: days);

  @override
  Future<GraphPreferences> loadGraphPreferences() =>
      CollectionStatisticsMediaProvider(collections).loadGraphPreferences();

  @override
  Future<void> saveGraphPreferences(GraphPreferences preferences) =>
      CollectionStatisticsMediaProvider(collections)
          .saveGraphPreferences(preferences);

  @override
  Future<MediaCheckResponse> checkMedia() =>
      CollectionStatisticsMediaProvider(collections).checkMedia();

  @override
  Future<void> trashUnusedMedia(List<String> filenames) =>
      CollectionStatisticsMediaProvider(collections)
          .trashUnusedMedia(filenames);

  @override
  Future<int> tagMissingMediaNotes(List<int> noteIds, {required String tag}) =>
      CollectionStatisticsMediaProvider(collections)
          .tagMissingMediaNotes(noteIds, tag: tag);

  @override
  Future<void> emptyMediaTrash() =>
      CollectionStatisticsMediaProvider(collections).emptyMediaTrash();

  @override
  Future<void> restoreMediaTrash() =>
      CollectionStatisticsMediaProvider(collections).restoreMediaTrash();

  @override
  bool get isEmptyCardsAvailable => collections.coreOwnsCollection;

  @override
  Future<card_rendering.EmptyCardsReport> loadEmptyCards() {
    if (!isEmptyCardsAvailable) {
      return Future.error(
        UnsupportedError('Empty-card reports require Anki Core.'),
      );
    }
    return collections.withCoreCollection((backend, _) {
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );
      return services.getEmptyCards();
    });
  }

  @override
  Future<int> deleteEmptyCards(
    card_rendering.EmptyCardsReport report, {
    required bool preserveNotes,
  }) async {
    if (!isEmptyCardsAvailable) {
      throw UnsupportedError('Empty-card deletion requires Anki Core.');
    }
    final cardIds = [
      for (final note in report.notes)
        ...((preserveNotes && note.willDeleteNote)
            ? note.cardIds.skip(1)
            : note.cardIds),
    ];
    if (cardIds.isEmpty) return 0;
    final changes = await collections.withCoreCollection((backend, _) {
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );
      return services.removeCards(cards.RemoveCardsRequest(cardIds: cardIds));
    });
    return changes.count;
  }

  CollectionDeckPickerRepository(
    this.collections, {
    this.exportDeckHandler,
    this.importFileHandler,
  });

  final CollectionRuntime collections;
  final Future<TextExportArtifact> Function(
    DeckPickerExportDeckRequest request,
  )?
  exportDeckHandler;
  final Future<String> Function(
    ImportFile file, {
    void Function(ImportProgress progress)? onProgress,
  })?
  importFileHandler;

  Int64? _coreCurrentStudyDeckId;

  @override
  bool get canImportFiles => importFileHandler != null;

  @override
  Future<String> importFile(
    ImportFile file, {
    void Function(ImportProgress progress)? onProgress,
  }) {
    final handler = importFileHandler;
    if (handler == null) {
      return Future.error(
        UnsupportedError('Collection import service is not configured.'),
      );
    }
    return handler(file, onProgress: onProgress);
  }

  @override
  Future<String?> importCsv(
    ImportFile file, {
    required Future<import_proto.CsvMetadata?> Function(
      import_proto.CsvMetadata metadata,
    )
    configure,
    void Function(ImportProgress progress)? onProgress,
  }) =>
      _coreFlows.importCsv(file, configure: configure, onProgress: onProgress);

  CoreCollectionFlows get _coreFlows => CoreCollectionFlows(collections);

  @override
  bool get canSync => _coreFlows.isAvailable;

  @override
  Future<sync_proto.SyncAuth> login({
    required String username,
    required String password,
  }) => _coreFlows.login(username: username, password: password);

  SyncAuthStore get _syncAuthStore => SyncAuthStore();

  @override
  Future<sync_proto.SyncAuth?> loadSavedAuth() => _syncAuthStore.read();

  @override
  Future<void> saveAuth(sync_proto.SyncAuth auth) => _syncAuthStore.write(auth);

  @override
  Future<void> clearSavedAuth() => _syncAuthStore.clear();

  @override
  Future<sync_proto.SyncStatusResponse> status(sync_proto.SyncAuth auth) =>
      _coreFlows.status(auth);

  @override
  Future<void> abortSync() => _coreFlows.abortSync();

  @override
  Future<void> abortMediaSync() => _coreFlows.abortMediaSync();

  @override
  Future<sync_proto.MediaSyncStatusResponse> mediaSyncStatus() =>
      _coreFlows.mediaSyncStatus();

  @override
  Future<sync_proto.SyncCollectionResponse> syncCollection(
    sync_proto.SyncAuth auth,
  ) => _coreFlows.syncCollection(auth);

  @override
  Future<void> fullUploadOrDownload(
    sync_proto.SyncAuth auth, {
    required bool upload,
    int? serverUsn,
  }) => _coreFlows.fullUploadOrDownload(
    auth,
    upload: upload,
    serverUsn: serverUsn,
  );

  @override
  int get currentCollectionDay =>
      _storage.timingTodayForNow().daysElapsed.toInt();

  @override
  Future<DatabaseCheckResult> checkDatabase({
    required void Function(DatabaseCheckProgress progress) onProgress,
  }) => collections.coreOwnsCollection
      ? _checkCoreDatabase(onProgress)
      : _storage.checkDatabase(onProgress: onProgress);

  Future<DatabaseCheckResult> _checkCoreDatabase(
    void Function(DatabaseCheckProgress progress) onProgress,
  ) => collections.withCoreCollection((backend, _) async {
    const serviceId = CoreCollectionServices.backendCollectionServiceId;
    var checkComplete = false;
    final check = backend
        .runServiceMethod(
          serviceId,
          CoreCollectionServices.backendCollectionCheckDatabaseMethodId,
          Empty().writeToBuffer(),
        )
        .whenComplete(() => checkComplete = true);
    while (!checkComplete) {
      try {
        final bytes = await backend.runServiceMethod(
          serviceId,
          CoreCollectionServices.backendCollectionLatestProgressMethodId,
          Empty().writeToBuffer(),
          allowConcurrent: true,
        );
        final progress = collection_proto.Progress.fromBuffer(bytes);
        if (progress.hasDatabaseCheck()) {
          final databaseCheck = progress.databaseCheck;
          onProgress(
            DatabaseCheckProgress(
              DatabaseCheckStage.integrity,
              current: databaseCheck.stageCurrent,
              total: databaseCheck.stageTotal,
              stageLabel: databaseCheck.stage,
            ),
          );
        }
      } catch (_) {
        // Progress polling is advisory; the check operation owns its result.
      }
      if (!checkComplete) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
    }
    return DatabaseCheckResult.fromCoreProblems(
      collection_proto.CheckDatabaseResponse.fromBuffer(await check).problems,
    );
  });

  @override
  Future<TextExportArtifact> exportDeck(DeckPickerExportDeckRequest request) {
    final handler = exportDeckHandler;
    if (handler == null) {
      return Future.error(
        UnsupportedError('Deck export service is not configured.'),
      );
    }
    return handler(request);
  }

  @override
  Future<NewNoteEditorPort> selectDeckAndCreateNewNotePort(
    DeckPickerDeck deck,
  ) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      final tree = await _coreFlows.deckTree();
      if (!_containsCoreDeck(tree, id)) {
        throw StateError('deck not found: $id');
      }
      await _setCoreCurrentDeck(id);
      return CollectionCardBrowserController(
        collections,
        selectedNewNoteDeckId: () => id,
      );
    }
    final storage = _storage;
    if (storage.decks.getDeck(id) == null) {
      throw StateError('deck not found: $id');
    }
    await storage.selectDeck(id);
    return CollectionCardBrowserController(
      collections,
      selectedNewNoteDeckId: () => id,
    );
  }

  bool _containsCoreDeck(DeckTreeNode root, Int64 id) =>
      root.deckId == id ||
      root.children.any((child) => _containsCoreDeck(child, id));

  @override
  Future<NewNoteEditorPort> createNewNotePortForCurrentDeck({
    Int64? selectedDeckId,
  }) => Future.value(
    CollectionCardBrowserController(
      collections,
      selectedNewNoteDeckId: () => selectedDeckId ?? Int64.ZERO,
    ),
  );

  @override
  Future<void> selectDeckForBrowse(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      final tree = await _coreFlows.deckTree();
      if (!_containsCoreDeck(tree, id)) {
        throw StateError('deck not found: $id');
      }
      await _setCoreCurrentDeck(id);
      return;
    }
    if (_storage.decks.getDeck(id) == null) {
      throw StateError('deck not found: $id');
    }
    await _storage.selectDeck(id);
  }

  CollectionSqliteStorage get _storage {
    final storage = collections.storage;
    if (storage == null || !collections.isInitialized) {
      throw StateError(collections.sqliteStorageUnavailableMessage);
    }
    return storage;
  }

  @override
  int? get currentDeckId {
    if (collections.coreOwnsCollection) return null;
    final storage = collections.storage;
    if (storage == null || !collections.isInitialized) return null;
    final id = storage.currentDeckId;
    return storage.decks.getDeck(id) == null ? 1 : id.toInt();
  }

  @override
  bool get scheduleRemindersEnabled => true;

  @override
  FilteredDeckOptions get newFilteredDeckOptions {
    final now = DateTime.now();
    final storage = collections.storage;
    final deck = collections.isInitialized && storage != null
        ? storage.decks.getDeck(storage.currentDeckId)
        : null;
    final defaultSearch = deck == null || deck.kind is FilteredDeckKind
        ? ''
        : deckSearch(deck.name);
    final defaultName =
        'Filtered Deck ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    return FilteredDeckOptions(
      name: defaultName,
      title: defaultName,
      filter1State: SearchTermState(
        search: defaultSearch.isEmpty ? '' : '$defaultSearch is:due',
        limit: '100',
        index: 1,
      ),
      filter2State: SearchTermState(
        search: defaultSearch.isEmpty ? '' : '$defaultSearch is:new',
        limit: '20',
        index: 6,
      ),
      delayAgain: '60',
      delayHard: '600',
    );
  }

  @override
  List<FilteredDeckOrderOption> get filteredDeckOrderOptions => const [
    FilteredDeckOrderOption(orderNumber: 0, label: 'Oldest reviewed first'),
    FilteredDeckOrderOption(orderNumber: 1, label: 'Random'),
    FilteredDeckOrderOption(orderNumber: 2, label: 'Intervals ascending'),
    FilteredDeckOrderOption(orderNumber: 3, label: 'Intervals descending'),
    FilteredDeckOrderOption(orderNumber: 4, label: 'Lapses'),
    FilteredDeckOrderOption(orderNumber: 5, label: 'Added'),
    FilteredDeckOrderOption(orderNumber: 6, label: 'Due'),
    FilteredDeckOrderOption(orderNumber: 7, label: 'Reverse added'),
    FilteredDeckOrderOption(orderNumber: 8, label: 'Retrievability ascending'),
    FilteredDeckOrderOption(orderNumber: 9, label: 'Retrievability descending'),
    FilteredDeckOrderOption(orderNumber: 10, label: 'Relative overdueness'),
  ];

  @override
  Future<List<DeckPickerDeck>> loadDecks() async {
    if (collections.coreOwnsCollection) {
      final tree = await _coreFlows.deckTree();
      final currentDeck = await collections.withCoreCollection((backend, _) {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        return services.getCurrentDeck();
      });
      _coreCurrentStudyDeckId = currentDeck.id;
      return tree.children.map((node) => _projectCore(node, '')).toList();
    }
    final tree = await _storage.deckTreeForNow();
    return tree.children.map((node) => _project(node, '')).toList();
  }

  DeckPickerDeck _projectCore(DeckTreeNode node, String parentName) {
    final name = parentName.isEmpty ? node.name : '$parentName::${node.name}';
    final id = node.deckId;
    return DeckPickerDeck(
      id: id.toInt(),
      exactId: id,
      name: name,
      newCount: node.newCount,
      learningCount: node.learnCount,
      reviewCount: node.reviewCount,
      collapsed: node.collapsed,
      filtered: node.filtered,
      children: node.children
          .map((child) => _projectCore(child, name))
          .toList(growable: false),
    );
  }

  DeckPickerDeck _project(DeckTreeNode node, String parentName) {
    final name = parentName.isEmpty ? node.name : '$parentName::${node.name}';
    final id = node.deckId;
    return DeckPickerDeck(
      id: id.toInt(),
      exactId: id,
      name: name,
      newCount: node.newCount,
      learningCount: node.learnCount,
      reviewCount: node.reviewCount,
      collapsed: node.collapsed,
      filtered: node.filtered,
      hasBuried: _storage.deckHasBuriedCards(id),
      children: node.children
          .map((child) => _project(child, name))
          .toList(growable: false),
    );
  }

  @override
  Future<void> selectDeck(int deckId) async {
    if (collections.coreOwnsCollection) {
      await _setCoreCurrentDeck(Int64(deckId));
      return;
    }
    final id = Int64(deckId);
    if (_storage.decks.getDeck(id) == null) {
      throw StateError('deck not found: $deckId');
    }
    await _storage.selectDeck(id);
  }

  @override
  Future<void> study(int deckId) async {
    throw UnsupportedError('Study requires the exact deck selection.');
  }

  @override
  Int64? get currentStudyDeckId {
    if (collections.coreOwnsCollection) return _coreCurrentStudyDeckId;
    final storage = collections.storage;
    if (storage == null || !collections.isInitialized) return null;
    final id = storage.currentDeckId;
    return storage.decks.getDeck(id) == null ? null : id;
  }

  @override
  Future<void> selectStudyDeck(DeckPickerDeck deck) {
    final id = deck.exactId ?? Int64(deck.id);
    return collections.coreOwnsCollection
        ? _setCoreCurrentDeck(id)
        : _storage.selectDeck(id);
  }

  Future<void> _setCoreCurrentDeck(Int64 id) async {
    await collections.withCoreCollection((backend, _) {
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );
      return services.setCurrentDeck(deck_proto.DeckId(did: id));
    });
    _coreCurrentStudyDeckId = id;
  }

  @override
  ReviewerSessionController createReviewSession(DeckPickerDeck deck) {
    final id = deck.exactId ?? Int64(deck.id);
    if (!collections.coreOwnsCollection && _storage.decks.getDeck(id) == null) {
      throw StateError('deck not found: $id');
    }
    return CollectionReviewerSessionController(collections, id);
  }

  @override
  Future<void> toggleDeckExpand(int deckId) async {
    final deck = _storage.decks.getDeck(Int64(deckId));
    if (deck == null) throw StateError('deck not found: $deckId');
    await _storage.setDeckCollapsed(
      deck.id,
      collapsed: !deck.common.studyCollapsed,
    );
  }

  @override
  Future<void> performAction(DeckPickerAction action, int deckId) async {
    if (action == DeckPickerAction.rebuildFilteredDeck) {
      final id = Int64(deckId);
      final deck = _storage.decks.getDeck(id);
      if (deck == null) throw StateError('deck not found: $deckId');
      if (deck.kind case FilteredDeckKind(:final value)) {
        await _storage.buildFilteredDeck(
          deck_proto.FilteredDeckForUpdate(
            id: id,
            name: deck.name,
            config: value.deepCopy(),
            allowEmpty: true,
          ),
        );
        return;
      }
      throw StateError('filtered deck required: $deckId');
    }
    if (action == DeckPickerAction.emptyFilteredDeck) {
      await _storage.emptyFilteredDeck(Int64(deckId));
      return;
    }
    throw UnsupportedError(
      'Deck action ${action.name} is not implemented yet.',
    );
  }

  @override
  Future<List<String>> customStudyTags(DeckPickerDeck deck) async =>
      (await customStudyTagOptions(deck)).tags;

  @override
  Future<CustomStudyTagOptions> customStudyTagOptions(
    DeckPickerDeck deck,
  ) async {
    final id = _customStudyDeckId(deck);
    if (collections.coreOwnsCollection) {
      if (deck.filtered) throw StateError('normal deck required: $id');
      final defaults = await collections.withCoreCollection((backend, _) {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        return services.customStudyDefaults(
          scheduler.CustomStudyDefaultsRequest(deckId: id),
        );
      });
      final tags = defaults.tags.toList()
        ..sort((left, right) => left.name.compareTo(right.name));
      return CustomStudyTagOptions(
        tags: List.unmodifiable(tags.map((tag) => tag.name)),
        includedTags: List.unmodifiable(
          tags.where((tag) => tag.include).map((tag) => tag.name),
        ),
        excludedTags: List.unmodifiable(
          tags.where((tag) => tag.exclude).map((tag) => tag.name),
        ),
      );
    }
    final stored = _storage.decks.getDeck(id);
    if (stored == null) {
      throw StateError('deck not found: $id');
    }
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final projection = projectTagsDialogInitialization(
      collectionTags: _storage.tags.allTags().map((tag) => tag.name),
      selectedNoteTags: [await _storage.tagsForDeck(id)],
      isCustomStudying: true,
    );
    projection.tags.sort();
    return CustomStudyTagOptions(tags: projection.tags.copyOfAllTagList());
  }

  @override
  Future<void> createCustomStudy(
    DeckPickerDeck deck,
    CustomStudyTagsRequest request,
  ) async {
    validateCustomStudyInput(
      cardLimit: request.cardLimit,
      includedTags: request.includedTags,
      excludedTags: request.excludedTags,
    );
    final id = _customStudyDeckId(deck);
    if (collections.coreOwnsCollection) {
      if (deck.filtered) throw StateError('normal deck required: $id');
      final cramKind = switch (request.state.kind) {
        CustomStudyCramKind.CRAM_KIND_NEW =>
          scheduler.CustomStudyRequest_Cram_CramKind.CRAM_KIND_NEW,
        CustomStudyCramKind.CRAM_KIND_DUE =>
          scheduler.CustomStudyRequest_Cram_CramKind.CRAM_KIND_DUE,
        CustomStudyCramKind.CRAM_KIND_REVIEW =>
          scheduler.CustomStudyRequest_Cram_CramKind.CRAM_KIND_REVIEW,
        CustomStudyCramKind.CRAM_KIND_ALL =>
          scheduler.CustomStudyRequest_Cram_CramKind.CRAM_KIND_ALL,
      };
      await collections.withCoreCollection((backend, _) {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        return services.customStudy(
          scheduler.CustomStudyRequest(
            deckId: id,
            cram: scheduler.CustomStudyRequest_Cram(
              kind: cramKind,
              cardLimit: request.cardLimit,
              tagsToInclude: request.includedTags,
              tagsToExclude: request.excludedTags,
            ),
          ),
        );
      });
      return;
    }
    final stored = _storage.decks.getDeck(id);
    if (stored == null) {
      throw StateError('deck not found: $id');
    }
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final search = buildCustomStudySearch(
      deckName: stored.name,
      state: request.state,
      includedTags: request.includedTags,
      excludedTags: request.excludedTags,
    );
    await _storage.buildFilteredDeck(
      deck_proto.FilteredDeckForUpdate(
        name: 'Custom Study Session ${DateTime.now().millisecondsSinceEpoch}',
        config: deck_proto.Deck_Filtered(reschedule: false)
          ..searchTerms.add(
            deck_proto.Deck_Filtered_SearchTerm(
              search: search,
              limit: request.cardLimit,
              order: deck_proto.Deck_Filtered_SearchTerm_Order.RANDOM,
            ),
          ),
        allowEmpty: false,
      ),
    );
  }

  @override
  Future<bool> hasReviewAheadCards(DeckPickerDeck deck, int days) async {
    if (collections.coreOwnsCollection) {
      if (deck.filtered) throw StateError('normal deck required: ${deck.id}');
      validateReviewAheadDays(days);
      return collections.withCoreCollection((backend, _) async {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        final result = await services.searchCards(
          buildReviewAheadAvailabilitySearch(deckName: deck.name, days: days),
        );
        return result.ids.isNotEmpty;
      });
    }
    final id = _customStudyDeckId(deck);
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    return _storage.hasCardsMatchingSearch(
      buildReviewAheadAvailabilitySearch(deckName: stored.name, days: days),
    );
  }

  @override
  Future<void> createReviewAhead(DeckPickerDeck deck, int days) async {
    validateReviewAheadDays(days);
    final id = _customStudyDeckId(deck);
    if (collections.coreOwnsCollection) {
      if (deck.filtered) throw StateError('normal deck required: $id');
      await collections.withCoreCollection((backend, _) {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        return services.customStudy(
          scheduler.CustomStudyRequest(deckId: id, reviewAheadDays: days),
        );
      });
      return;
    }
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final existingId =
        _storage.decks.getDeckId('Custom Study Session') ?? Int64.ZERO;
    final existing = existingId == Int64.ZERO
        ? null
        : _storage.decks.getDeck(existingId);
    if (existing != null && existing.kind is! FilteredDeckKind) {
      throw StateError('custom study deck already exists as a normal deck');
    }
    await _storage.buildFilteredDeck(
      reviewAheadFilteredDeckRequest(
        existingSessionId: existingId,
        deckName: stored.name,
        days: days,
      ),
    );
  }

  @override
  Future<bool> hasForgottenCards(DeckPickerDeck deck, int days) async {
    if (collections.coreOwnsCollection) {
      if (deck.filtered) throw StateError('normal deck required: ${deck.id}');
      validateForgottenCardsDays(days);
      return collections.withCoreCollection((backend, _) async {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        final result = await services.searchCards(
          buildForgottenCardsAvailabilitySearch(
            deckName: deck.name,
            days: days,
          ),
        );
        return result.ids.isNotEmpty;
      });
    }
    final id = _customStudyDeckId(deck);
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    return _storage.hasCardsMatchingSearch(
      buildForgottenCardsAvailabilitySearch(deckName: stored.name, days: days),
    );
  }

  @override
  Future<void> createForgottenCards(DeckPickerDeck deck, int days) async {
    validateForgottenCardsDays(days);
    if (collections.coreOwnsCollection) {
      if (deck.filtered) throw StateError('normal deck required: ${deck.id}');
      await collections.withCoreCollection((backend, _) {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        return services.customStudy(
          scheduler.CustomStudyRequest(
            deckId: _customStudyDeckId(deck),
            forgotDays: days,
          ),
        );
      });
      return;
    }
    final id = _customStudyDeckId(deck);
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final existingId =
        _storage.decks.getDeckId('Custom Study Session') ?? Int64.ZERO;
    final existing = existingId == Int64.ZERO
        ? null
        : _storage.decks.getDeck(existingId);
    if (existing != null && existing.kind is! FilteredDeckKind) {
      throw StateError('custom study deck already exists as a normal deck');
    }
    await _storage.buildFilteredDeck(
      forgottenCardsFilteredDeckRequest(
        existingSessionId: existingId,
        deckName: stored.name,
        days: days,
      ),
    );
  }

  @override
  Future<void> createPreviewNewCards(DeckPickerDeck deck, int days) async {
    validatePreviewNewCardsDays(days);
    final id = _customStudyDeckId(deck);
    if (collections.coreOwnsCollection) {
      if (deck.filtered) throw StateError('normal deck required: $id');
      await collections.withCoreCollection((backend, _) {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        return services.customStudy(
          scheduler.CustomStudyRequest(deckId: id, previewDays: days),
        );
      });
      return;
    }
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final existingId =
        _storage.decks.getDeckId('Custom Study Session') ?? Int64.ZERO;
    final existing = existingId == Int64.ZERO
        ? null
        : _storage.decks.getDeck(existingId);
    if (existing != null && existing.kind is! FilteredDeckKind) {
      throw StateError('custom study deck already exists as a normal deck');
    }
    await _storage.buildFilteredDeck(
      previewNewCardsFilteredDeckRequest(
        existingSessionId: existingId,
        deckName: stored.name,
        days: days,
      ),
    );
  }

  @override
  Future<DeckDescription> loadDescription(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $id');
    }
    final normal = (stored.kind as NormalDeckKind).value;
    return DeckDescription(
      description: normal.description,
      markdown: normal.markdownDescription,
    );
  }

  @override
  Future<void> saveDescription(
    DeckPickerDeck deck, {
    required String description,
    required bool markdownDescription,
  }) => _storage.updateDeckDescription(
    deck.exactId ?? Int64(deck.id),
    description: description,
    markdownDescription: markdownDescription,
  );

  @override
  Future<CustomStudyLimitDefaults> customStudyLimitDefaults(
    DeckPickerDeck deck,
  ) async {
    if (collections.coreOwnsCollection) {
      final defaults = await collections.withCoreCollection((backend, _) {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        return services.customStudyDefaults(
          scheduler.CustomStudyDefaultsRequest(
            deckId: _customStudyDeckId(deck),
          ),
        );
      });
      return CustomStudyLimitDefaults(
        extendNew: defaults.extendNew,
        extendReview: defaults.extendReview,
        availableNew: defaults.availableNew,
        availableReview: defaults.availableReview,
        availableNewInChildren: defaults.availableNewInChildren,
        availableReviewInChildren: defaults.availableReviewInChildren,
      );
    }
    final defaults = await _storage.customStudyLimitDefaults(
      _customStudyDeckId(deck),
    );
    return CustomStudyLimitDefaults(
      extendNew: defaults.extendNew,
      extendReview: defaults.extendReview,
      availableNew: defaults.availableNew,
      availableReview: defaults.availableReview,
      availableNewInChildren: defaults.availableNewInChildren,
      availableReviewInChildren: defaults.availableReviewInChildren,
    );
  }

  @override
  Future<void> extendTodayLimits(
    DeckPickerDeck deck,
    CustomStudyLimitRequest request,
  ) async {
    final id = _customStudyDeckId(deck);
    if (collections.coreOwnsCollection) {
      final customStudy = switch (request.kind) {
        CustomStudyLimitKind.newCards => scheduler.CustomStudyRequest(
          deckId: id,
          newLimitDelta: request.delta,
        ),
        CustomStudyLimitKind.reviewCards => scheduler.CustomStudyRequest(
          deckId: id,
          reviewLimitDelta: request.delta,
        ),
      };
      await collections.withCoreCollection((backend, _) {
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        return services.customStudy(customStudy);
      });
      return;
    }
    await _storage.extendCustomStudyLimits(
      id,
      newDelta: request.kind == CustomStudyLimitKind.newCards
          ? request.delta
          : 0,
      reviewDelta: request.kind == CustomStudyLimitKind.reviewCards
          ? request.delta
          : 0,
    );
  }

  @override
  Future<DeckOptionsValues> loadDeckOptions(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    final configId = stored.configId;
    if (configId == null) throw StateError('normal deck required: $id');
    final config = _storage.deckConfigs.getDeckConfig(configId);
    if (config == null) {
      throw StateError('missing deck configuration: $configId');
    }
    final normal = (stored.kind as NormalDeckKind).value;
    final today = currentCollectionDay;
    int? activeTodayLimit(
      bool present,
      deck_proto.Deck_Normal_DayLimit limit,
    ) => present && limit.hasLimit() && limit.hasToday() && limit.today == today
        ? limit.limit
        : null;
    final defaults = DeckConfig.defaults().inner;
    final storedEasyDaysPercentages = config.inner.easyDaysPercentages;
    final easyDaysPercentages =
        storedEasyDaysPercentages.length == 7 &&
            storedEasyDaysPercentages.every(
              (percentage) =>
                  percentage.isFinite && percentage >= 0 && percentage <= 1,
            )
        ? storedEasyDaysPercentages
        : defaults.easyDaysPercentages;
    final fsrsEnabled = _storage.readCollectionConfig('fsrs') == true;
    final insertionOrderUnknown = config.inner.unknownFields
        .getField(20)
        ?.varints;
    final newCardInsertOrder = config.inner.hasNewCardInsertOrder()
        ? config.inner.newCardInsertOrder.value
        : insertionOrderUnknown != null && insertionOrderUnknown.isNotEmpty
        ? insertionOrderUnknown.last.toInt()
        : defaults.newCardInsertOrder.value;
    int rawEnumValue(int tag, bool present, int value, int defaultValue) {
      if (present) return value;
      final unknown = config.inner.unknownFields.getField(tag)?.varints;
      return unknown != null && unknown.isNotEmpty
          ? unknown.last.toInt()
          : defaultValue;
    }

    final escapedPresetName = config.name
        .replaceAll(r'\', r'\\')
        .replaceAll('"', r'\"');
    return DeckOptionsValues(
      newPerDay: config.inner.newPerDay,
      reviewsPerDay: config.inner.reviewsPerDay,
      newCardsIgnoreReviewLimit:
          _storage.readCollectionConfig('newCardsIgnoreReviewLimit') == true,
      applyAllParentLimits:
          _storage.readCollectionConfig('applyAllParentLimits') == true,
      deckDailyLimitOverrides: DeckDailyLimitOverrides(
        newLimit: normal.hasNewLimit() ? normal.newLimit : null,
        reviewLimit: normal.hasReviewLimit() ? normal.reviewLimit : null,
        newLimitToday: activeTodayLimit(
          normal.hasNewLimitToday(),
          normal.newLimitToday,
        ),
        reviewLimitToday: activeTodayLimit(
          normal.hasReviewLimitToday(),
          normal.reviewLimitToday,
        ),
        collectionDay: today,
      ),
      fsrsParameters: config.fsrsParams,
      fsrsParamSearch: config.inner.paramSearch,
      ignoreRevlogsBeforeDate: config.inner.ignoreRevlogsBeforeDate,
      cardStateCustomizer: _storage.readCardStateCustomizer(),
      fsrsParamSearchPlaceholder: 'preset:"$escapedPresetName" -is:suspended',
      fsrsLegacyEvaluateEnabled:
          _storage.readCollectionConfig('fsrsLegacyEvaluate') == true,
      autoAdvance: DeckAutoAdvanceOptions(
        questionAction: QuestionAction.fromCode(
          config.inner.hasQuestionAction()
              ? config.inner.questionAction.value
              : DeckConfig.defaults().inner.questionAction.value,
        ),
        answerAction: AnswerAction.fromCode(
          config.inner.hasAnswerAction()
              ? config.inner.answerAction.value
              : DeckConfig.defaults().inner.answerAction.value,
        ),
        secondsToShowQuestion: config.inner.hasSecondsToShowQuestion()
            ? config.inner.secondsToShowQuestion
            : DeckConfig.defaults().inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.hasSecondsToShowAnswer()
            ? config.inner.secondsToShowAnswer
            : DeckConfig.defaults().inner.secondsToShowAnswer,
        waitForAudio: config.inner.hasWaitForAudio()
            ? config.inner.waitForAudio
            : DeckConfig.defaults().inner.waitForAudio,
      ),
      desiredRetention: config.inner.desiredRetention,
      historicalRetention: config.inner.historicalRetention,
      defaultHistoricalRetention: defaults.historicalRetention,
      easyDaysPercentages: List<double>.of(easyDaysPercentages),
      fsrsEnabled: fsrsEnabled,
      learnSteps: List<double>.of(config.inner.learnSteps),
      newCardInsertOrder: newCardInsertOrder,
      newCardGatherPriority: rawEnumValue(
        34,
        config.inner.hasNewCardGatherPriority(),
        config.inner.newCardGatherPriority.value,
        defaults.newCardGatherPriority.value,
      ),
      newCardSortOrder: rawEnumValue(
        32,
        config.inner.hasNewCardSortOrder(),
        config.inner.newCardSortOrder.value,
        defaults.newCardSortOrder.value,
      ),
      newMix: rawEnumValue(
        30,
        config.inner.hasNewMix(),
        config.inner.newMix.value,
        defaults.newMix.value,
      ),
      interdayLearningMix: rawEnumValue(
        31,
        config.inner.hasInterdayLearningMix(),
        config.inner.interdayLearningMix.value,
        defaults.interdayLearningMix.value,
      ),
      reviewOrder: rawEnumValue(
        33,
        config.inner.hasReviewOrder(),
        config.inner.reviewOrder.value,
        defaults.reviewOrder.value,
      ),
      defaultNewCardGatherPriority: defaults.newCardGatherPriority.value,
      defaultNewCardSortOrder: defaults.newCardSortOrder.value,
      defaultNewMix: defaults.newMix.value,
      defaultInterdayLearningMix: defaults.interdayLearningMix.value,
      defaultReviewOrder: defaults.reviewOrder.value,
      maximumReviewInterval: config.inner.hasMaximumReviewInterval()
          ? config.inner.maximumReviewInterval
          : defaults.maximumReviewInterval,
      defaultMaximumReviewInterval: defaults.maximumReviewInterval,
      initialEase: config.inner.hasInitialEase()
          ? config.inner.initialEase
          : defaults.initialEase,
      defaultInitialEase: defaults.initialEase,
      easyMultiplier: config.inner.hasEasyMultiplier()
          ? config.inner.easyMultiplier
          : defaults.easyMultiplier,
      defaultEasyMultiplier: defaults.easyMultiplier,
      intervalMultiplier: config.inner.hasIntervalMultiplier()
          ? config.inner.intervalMultiplier
          : defaults.intervalMultiplier,
      defaultIntervalMultiplier: defaults.intervalMultiplier,
      hardMultiplier: config.inner.hasHardMultiplier()
          ? config.inner.hardMultiplier
          : defaults.hardMultiplier,
      defaultHardMultiplier: defaults.hardMultiplier,
      lapseMultiplier: config.inner.hasLapseMultiplier()
          ? config.inner.lapseMultiplier
          : defaults.lapseMultiplier,
      defaultLapseMultiplier: defaults.lapseMultiplier,
      defaultLearnSteps: List<double>.of(defaults.learnSteps),
      graduatingIntervalGood: config.inner.hasGraduatingIntervalGood()
          ? config.inner.graduatingIntervalGood.toDouble()
          : defaults.graduatingIntervalGood.toDouble(),
      graduatingIntervalEasy: config.inner.hasGraduatingIntervalEasy()
          ? config.inner.graduatingIntervalEasy.toDouble()
          : defaults.graduatingIntervalEasy.toDouble(),
      defaultGraduatingIntervalGood: defaults.graduatingIntervalGood,
      defaultGraduatingIntervalEasy: defaults.graduatingIntervalEasy,
      buryNew: config.inner.hasBuryNew()
          ? config.inner.buryNew
          : defaults.buryNew,
      buryReviews: config.inner.hasBuryReviews()
          ? config.inner.buryReviews
          : defaults.buryReviews,
      buryInterdayLearning: config.inner.hasBuryInterdayLearning()
          ? config.inner.buryInterdayLearning
          : defaults.buryInterdayLearning,
      disableAutoplay: config.inner.hasDisableAutoplay()
          ? config.inner.disableAutoplay
          : defaults.disableAutoplay,
      skipQuestionWhenReplayingAnswer:
          config.inner.hasSkipQuestionWhenReplayingAnswer()
          ? config.inner.skipQuestionWhenReplayingAnswer
          : defaults.skipQuestionWhenReplayingAnswer,
      defaultDisableAutoplay: defaults.disableAutoplay,
      defaultSkipQuestionWhenReplayingAnswer:
          defaults.skipQuestionWhenReplayingAnswer,
      capAnswerTimeToSecs: config.inner.hasCapAnswerTimeToSecs()
          ? config.inner.capAnswerTimeToSecs
          : defaults.capAnswerTimeToSecs,
      showTimer: config.inner.showTimer,
      stopTimerOnAnswer: config.inner.stopTimerOnAnswer,
      defaultCapAnswerTimeToSecs: defaults.capAnswerTimeToSecs,
      defaultShowTimer: defaults.showTimer,
      defaultStopTimerOnAnswer: defaults.stopTimerOnAnswer,
      defaultBuryNew: defaults.buryNew,
      defaultBuryReviews: defaults.buryReviews,
      defaultBuryInterdayLearning: defaults.buryInterdayLearning,
      relearnSteps: List<double>.of(config.inner.relearnSteps),
      defaultRelearnSteps: List<double>.of(defaults.relearnSteps),
      minimumLapseInterval: config.inner.hasMinimumLapseInterval()
          ? config.inner.minimumLapseInterval
          : defaults.minimumLapseInterval,
      defaultMinimumLapseInterval: defaults.minimumLapseInterval,
      leechThreshold: config.inner.hasLeechThreshold()
          ? config.inner.leechThreshold
          : defaults.leechThreshold,
      defaultLeechThreshold: defaults.leechThreshold,
      leechAction: config.inner.hasLeechAction()
          ? config.inner.leechAction
          : defaults.leechAction,
      defaultLeechAction: defaults.leechAction,
      deckDesiredRetention: normal.hasDesiredRetention()
          ? normal.desiredRetention
          : null,
      fsrsSimulatorRequest: SimulateFsrsReviewRequest(
        params: config.fsrsParams,
        desiredRetention: normal.hasDesiredRetention()
            ? normal.desiredRetention
            : config.inner.desiredRetention,
        deckSize: 0,
        daysToSimulate: 365,
        newLimit: config.inner.newPerDay,
        reviewLimit: config.inner.reviewsPerDay,
        maxInterval: config.inner.maximumReviewInterval,
        search: 'preset:"$escapedPresetName" -is:suspended',
        newCardsIgnoreReviewLimit:
            _storage.readCollectionConfig('newCardsIgnoreReviewLimit') == true,
        easyDaysPercentages: easyDaysPercentages,
        reviewOrder: config.inner.reviewOrder,
        suspendAfterLapseCount: config.inner.leechAction.value == 0
            ? config.inner.leechThreshold
            : null,
        historicalRetention: config.inner.historicalRetention,
        learningStepCount: config.inner.learnSteps.length,
        relearningStepCount: config.inner.relearnSteps.length,
      ),
    );
  }

  @override
  Future<IgnoredBeforeCount> getIgnoredBeforeCount(
    DeckPickerDeck deck,
    String date,
    String search,
  ) async {
    final result = await _storage.ignoredBeforeCardCountForDeck(
      deck.exactId ?? Int64(deck.id),
      date,
      search: search,
    );
    return IgnoredBeforeCount(included: result.$1, total: result.$2);
  }

  @override
  Future<FsrsLegacyCollectionEvaluationResult>
  evaluateFsrsParametersLegacyForDeck(
    DeckPickerDeck deck, {
    required String search,
    required List<double> parameters,
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) async {
    final id = deck.exactId ?? Int64(deck.id);
    final stored = _storage.decks.getDeck(id);
    if (deck.filtered || stored == null || stored.kind is! NormalDeckKind) {
      throw StateError('legacy FSRS evaluation requires a normal deck');
    }
    final configId = stored.configId;
    if (configId == null) throw StateError('normal deck requires a preset');
    final config = _storage.deckConfigs.getDeckConfig(configId);
    if (config == null) {
      throw StateError('missing deck configuration: $configId');
    }
    final query = search.trim().isEmpty
        ? 'preset:"${config.name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}" -is:suspended'
        : search;
    final ignoreBefore = _fsrsIgnoreRevlogsBefore(
      config.inner.ignoreRevlogsBeforeDate,
    );
    return _storage.evaluateFsrsParametersLegacy(
      search: query,
      ignoreRevlogsBefore: ignoreBefore,
      parameters: checkAndFillFsrsSimulationParameters(parameters),
      onProgress: (progress) {
        if (shouldAbort()) return false;
        onProgress(progress);
        return !shouldAbort();
      },
    );
  }

  @override
  Future<SimulateFsrsReviewResponse> simulateFsrsReviewForDeck(
    DeckPickerDeck deck,
    SimulateFsrsReviewRequest request,
  ) {
    if (deck.filtered) {
      throw StateError('FSRS simulation requires a normal deck.');
    }
    return _storage.simulateFsrsReview(request);
  }

  @override
  Future<SimulateFsrsWorkloadResponse> simulateFsrsWorkloadForDeck(
    DeckPickerDeck deck,
    SimulateFsrsReviewRequest request,
  ) {
    if (deck.filtered) {
      throw StateError('FSRS simulation requires a normal deck.');
    }
    return _storage.simulateFsrsWorkload(request);
  }

  @override
  Future<double> computeOptimalRetentionForDeck(
    DeckPickerDeck deck,
    SimulateFsrsReviewRequest request, {
    required bool Function(FsrsComputeRetentionProgress progress) onProgress,
    bool Function()? shouldAbort,
  }) {
    if (deck.filtered) {
      throw StateError('FSRS retention computation requires a normal deck.');
    }
    return _storage.computeOptimalRetention(
      request,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );
  }

  @override
  bool canOptimizeFsrsParameters(DeckPickerDeck deck) {
    if (deck.filtered || deck.exactId == null) return false;
    final storage = _storage;
    final stored = storage.decks.getDeck(deck.exactId!);
    final configId = stored?.configId;
    return stored?.kind is NormalDeckKind &&
        configId != null &&
        storage.deckConfigs.getDeckConfig(configId) != null;
  }

  @override
  bool canComputeCurrentPresetFsrsParameters(DeckPickerDeck deck) {
    if (deck.filtered || deck.exactId == null) return false;
    final storage = _storage;
    final stored = storage.decks.getDeck(deck.exactId!);
    final configId = stored?.configId;
    return stored?.kind is NormalDeckKind &&
        configId != null &&
        storage.deckConfigs.getDeckConfig(configId) != null;
  }

  @override
  bool get currentPresetFsrsHealthCheckEnabled => fsrsHealthCheckEnabled;

  @override
  bool get fsrsHealthCheckEnabled =>
      _storage.readCollectionConfig('fsrsHealthCheck') != false;

  @override
  Future<void> saveFsrsHealthCheckEnabled(bool enabled) =>
      _storage.writeCollectionConfig('fsrsHealthCheck', enabled);

  @override
  Future<FsrsCurrentPresetParametersResult>
  computeCurrentPresetFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) {
    if (!canComputeCurrentPresetFsrsParameters(deck)) {
      throw StateError(
        'Current-preset FSRS computation is unavailable for this deck.',
      );
    }
    return _storage.computeCurrentPresetFsrsParametersForDeck(
      deck.exactId!,
      healthCheck: currentPresetFsrsHealthCheckEnabled,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );
  }

  @override
  Future<void> optimizeFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) async {
    if (!canOptimizeFsrsParameters(deck)) {
      throw StateError('FSRS optimization is unavailable for this deck.');
    }
    await _storage.optimizeFsrsParametersForDeck(
      deck.exactId!,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );
  }

  @override
  Future<void> saveDeckOptionsAndOptimizeFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required int newPerDay,
    required int reviewsPerDay,
    required DeckAutoAdvanceOptions autoAdvance,
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    String? cardStateCustomizer,
    double? desiredRetention,
    double? historicalRetention,
    bool updateDeckDesiredRetention = false,
    double? deckDesiredRetention,
    bool fsrsReschedule = false,
    bool? fsrsEnabled,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? newCardsIgnoreReviewLimit,
    bool? applyAllParentLimits,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    DeckConfig_Config_LeechAction? leechAction,
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) async {
    if (!canOptimizeFsrsParameters(deck)) {
      throw StateError('FSRS optimization is unavailable for this deck.');
    }
    await _storage.saveDeckOptionsAndOptimizeFsrsParametersForDeck(
      deck.exactId!,
      newPerDay: newPerDay,
      reviewsPerDay: reviewsPerDay,
      questionActionCode: autoAdvance.questionAction.code,
      answerActionCode: autoAdvance.answerAction.code,
      secondsToShowQuestion: autoAdvance.secondsToShowQuestion,
      secondsToShowAnswer: autoAdvance.secondsToShowAnswer,
      waitForAudio: autoAdvance.waitForAudio,
      capAnswerTimeToSecs: autoAdvance.timerOptions?.capAnswerTimeToSecs,
      showTimer: autoAdvance.timerOptions?.showTimer,
      stopTimerOnAnswer: autoAdvance.timerOptions?.stopTimerOnAnswer,
      updateDeckDailyLimitOverrides:
          autoAdvance.deckDailyLimitOverrides != null,
      deckDailyLimitOverridesDay:
          autoAdvance.deckDailyLimitOverrides?.collectionDay,
      deckNewLimit: autoAdvance.deckDailyLimitOverrides?.newLimit,
      deckReviewLimit: autoAdvance.deckDailyLimitOverrides?.reviewLimit,
      todayNewLimit: autoAdvance.deckDailyLimitOverrides?.newLimitToday,
      todayReviewLimit: autoAdvance.deckDailyLimitOverrides?.reviewLimitToday,
      fsrsParameters: fsrsParameters,
      fsrsParamSearch: fsrsParamSearch,
      ignoreRevlogsBeforeDate: ignoreRevlogsBeforeDate,
      cardStateCustomizer: cardStateCustomizer,
      desiredRetention: desiredRetention,
      historicalRetention: historicalRetention,
      updateDeckDesiredRetention: updateDeckDesiredRetention,
      deckDesiredRetention: deckDesiredRetention,
      fsrsReschedule: fsrsReschedule,
      fsrsEnabled: fsrsEnabled,
      easyDaysPercentages: easyDaysPercentages,
      learnSteps: learnSteps,
      newCardInsertOrder: newCardInsertOrder,
      newCardGatherPriority: newCardGatherPriority,
      newCardSortOrder: newCardSortOrder,
      newMix: newMix,
      interdayLearningMix: interdayLearningMix,
      reviewOrder: reviewOrder,
      graduatingIntervalGood: graduatingIntervalGood,
      graduatingIntervalEasy: graduatingIntervalEasy,
      maximumReviewInterval: maximumReviewInterval,
      initialEase: initialEase,
      easyMultiplier: easyMultiplier,
      intervalMultiplier: intervalMultiplier,
      hardMultiplier: hardMultiplier,
      lapseMultiplier: lapseMultiplier,
      buryNew: buryNew,
      buryReviews: buryReviews,
      buryInterdayLearning: buryInterdayLearning,
      newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
      applyAllParentLimits: applyAllParentLimits,
      disableAutoplay: disableAutoplay,
      skipQuestionWhenReplayingAnswer: skipQuestionWhenReplayingAnswer,
      relearnSteps: relearnSteps,
      minimumLapseInterval: minimumLapseInterval,
      leechThreshold: leechThreshold,
      leechAction: leechAction,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );
  }

  @override
  Future<void> saveDeckOptions(
    DeckPickerDeck deck, {
    required int newPerDay,
    required int reviewsPerDay,
    required DeckAutoAdvanceOptions autoAdvance,
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    String? cardStateCustomizer,
    double? desiredRetention,
    double? historicalRetention,
    bool updateDeckDesiredRetention = false,
    double? deckDesiredRetention,
    bool fsrsReschedule = false,
    bool? fsrsEnabled,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? newCardsIgnoreReviewLimit,
    bool? applyAllParentLimits,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    DeckConfig_Config_LeechAction? leechAction,
  }) {
    return _storage.updateDeckOptions(
      deck.exactId ?? Int64(deck.id),
      newPerDay: newPerDay,
      reviewsPerDay: reviewsPerDay,
      questionActionCode: autoAdvance.questionAction.code,
      answerActionCode: autoAdvance.answerAction.code,
      secondsToShowQuestion: autoAdvance.secondsToShowQuestion,
      secondsToShowAnswer: autoAdvance.secondsToShowAnswer,
      waitForAudio: autoAdvance.waitForAudio,
      capAnswerTimeToSecs: autoAdvance.timerOptions?.capAnswerTimeToSecs,
      showTimer: autoAdvance.timerOptions?.showTimer,
      stopTimerOnAnswer: autoAdvance.timerOptions?.stopTimerOnAnswer,
      updateDeckDailyLimitOverrides:
          autoAdvance.deckDailyLimitOverrides != null,
      deckDailyLimitOverridesDay:
          autoAdvance.deckDailyLimitOverrides?.collectionDay,
      deckNewLimit: autoAdvance.deckDailyLimitOverrides?.newLimit,
      deckReviewLimit: autoAdvance.deckDailyLimitOverrides?.reviewLimit,
      todayNewLimit: autoAdvance.deckDailyLimitOverrides?.newLimitToday,
      todayReviewLimit: autoAdvance.deckDailyLimitOverrides?.reviewLimitToday,
      fsrsParameters: fsrsParameters,
      fsrsParamSearch: fsrsParamSearch,
      ignoreRevlogsBeforeDate: ignoreRevlogsBeforeDate,
      cardStateCustomizer: cardStateCustomizer,
      desiredRetention: desiredRetention,
      historicalRetention: historicalRetention,
      updateDeckDesiredRetention: updateDeckDesiredRetention,
      deckDesiredRetention: deckDesiredRetention,
      fsrsReschedule: fsrsReschedule,
      fsrsEnabled: fsrsEnabled,
      easyDaysPercentages: easyDaysPercentages,
      learnSteps: learnSteps,
      newCardInsertOrder: newCardInsertOrder,
      newCardGatherPriority: newCardGatherPriority,
      newCardSortOrder: newCardSortOrder,
      newMix: newMix,
      interdayLearningMix: interdayLearningMix,
      reviewOrder: reviewOrder,
      graduatingIntervalGood: graduatingIntervalGood,
      graduatingIntervalEasy: graduatingIntervalEasy,
      buryNew: buryNew,
      buryReviews: buryReviews,
      buryInterdayLearning: buryInterdayLearning,
      newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
      applyAllParentLimits: applyAllParentLimits,
      disableAutoplay: disableAutoplay,
      skipQuestionWhenReplayingAnswer: skipQuestionWhenReplayingAnswer,
      relearnSteps: relearnSteps,
      minimumLapseInterval: minimumLapseInterval,
      leechThreshold: leechThreshold,
      leechAction: leechAction,
    );
  }

  @override
  bool get canUndoCollectionOperation => _storage.canUndoCollectionOperation;

  @override
  bool get canRedoCollectionOperation => _storage.canRedoCollectionOperation;

  @override
  String? get collectionUndoLabel => _storage.collectionUndoLabel;

  @override
  String? get collectionRedoLabel => _storage.collectionRedoLabel;

  @override
  bool get collectionUndoIsCustom => _storage.collectionUndoIsCustom;

  @override
  bool get collectionRedoIsCustom => _storage.collectionRedoIsCustom;

  @override
  int get collectionUndoGeneration => _storage.collectionUndoGeneration;

  @override
  bool get collectionUndoHasEntryAtCurrentGeneration =>
      _storage.collectionUndoHasEntryAtCurrentGeneration;

  @override
  Future<void> undoLastCollectionOperation() =>
      _storage.undoLastCollectionOperation();

  @override
  Future<void> redoLastCollectionOperation() =>
      _storage.redoLastCollectionOperation();

  @override
  Future<DeckPickerDeletionResult> deleteDeck(
    DeckPickerDeck deck, {
    required String defaultDeckName,
  }) async {
    final result = await _storage.removeDeckAndChildren(
      deck.exactId ?? Int64(deck.id),
      defaultDeckName: defaultDeckName,
    );
    return DeckPickerDeletionResult(
      deckName: result.deckName,
      cardsDeleted: result.cardsDeleted,
      collectionUndoGeneration: result.collectionUndoGeneration,
      persistenceWarning: result.persistenceWarning,
    );
  }

  @override
  Future<DeckPickerUnburyResult> unburyDeck(DeckPickerDeck deck) async {
    final result = await _storage.unburyDeck(deck.exactId ?? Int64(deck.id));
    return DeckPickerUnburyResult(
      deckName: result.deckName,
      cardsUnburied: result.cardsUnburied,
      collectionUndoGeneration: result.collectionUndoGeneration,
      persistenceWarning: result.persistenceWarning,
    );
  }

  @override
  Future<void> emptyFilteredDeck(DeckPickerDeck deck) async {
    await _storage.emptyFilteredDeck(deck.exactId ?? Int64(deck.id));
  }

  @override
  Future<void> rebuildFilteredDeck(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    final stored = _storage.decks.getDeck(id);
    if (stored == null) throw StateError('deck not found: $id');
    if (stored.kind case FilteredDeckKind(:final value)) {
      await _storage.buildFilteredDeck(
        deck_proto.FilteredDeckForUpdate(
          id: id,
          name: stored.name,
          config: value.deepCopy(),
          allowEmpty: true,
        ),
      );
      return;
    }
    throw StateError('filtered deck required: $id');
  }

  @override
  bool isDeckNameAvailable(DeckPickerDeck deck, String name) {
    if (name.trim().isEmpty) return false;
    final storage = _storage;
    final normalized = normalizeDeckName(name).replaceAll('::', '\x1f');
    final existingId = storage.decks.getDeckId(normalized);
    final deckId = deck.exactId ?? Int64(deck.id);
    return existingId == null || existingId == deckId;
  }

  @override
  Future<void> renameDeck(DeckPickerDeck deck, String name) async {
    final deckId = deck.exactId ?? Int64(deck.id);
    await _storage.renameDeck(deckId, name);
  }

  @override
  bool isSubdeckNameAvailable(DeckPickerDeck parent, String name) {
    if (name.isEmpty || name.replaceAll('"', '').isEmpty) return false;
    final storage = _storage;
    final parentDeck = storage.decks.getDeck(
      parent.exactId ?? Int64(parent.id),
    );
    if (parentDeck == null || parentDeck.kind is FilteredDeckKind) return true;
    final fullName = normalizeDeckName('${parentDeck.name}::$name');
    final nativeName = fullName.replaceAll('::', '\x1f');
    return storage.decks.getDeckId(nativeName) == null;
  }

  @override
  Future<void> createSubdeck(DeckPickerDeck parent, String name) async {
    await _storage.createSubdeck(parent.exactId ?? Int64(parent.id), name);
  }

  @override
  Future<void> createDeck(String name) async {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    await _storage.getOrCreateNormalDeckUndoable(name);
  }

  @override
  Future<void> createSharedDeck() => Future.error(
    UnsupportedError('Shared deck downloads are not implemented yet.'),
  );

  @override
  Future<void> buildFilteredDeck(FilteredDeckRequest request) async {
    int parsedLimit(String value) {
      final parsed = int.tryParse(value);
      if (parsed == null || parsed < 0 || parsed > 0x7fffffff) {
        throw ArgumentError.value(
          value,
          'limit',
          'expected a signed 32-bit integer',
        );
      }
      return parsed;
    }

    final term1 = deck_proto.Deck_Filtered_SearchTerm(
      search: request.search1,
      limit: parsedLimit(request.limit1),
      order:
          deck_proto.Deck_Filtered_SearchTerm_Order.valueOf(request.order1) ??
          deck_proto.Deck_Filtered_SearchTerm_Order.OLDEST_REVIEWED_FIRST,
    );
    final terms = <deck_proto.Deck_Filtered_SearchTerm>[term1];
    if (request.secondFilterEnabled) {
      terms.add(
        deck_proto.Deck_Filtered_SearchTerm(
          search: request.search2,
          limit: parsedLimit(request.limit2),
          order:
              deck_proto.Deck_Filtered_SearchTerm_Order.valueOf(
                request.order2,
              ) ??
              deck_proto.Deck_Filtered_SearchTerm_Order.OLDEST_REVIEWED_FIRST,
        ),
      );
    }
    await _storage.buildFilteredDeck(
      deck_proto.FilteredDeckForUpdate(
        id: Int64.ZERO,
        name: request.name,
        allowEmpty: request.allowEmpty,
        config: deck_proto.Deck_Filtered(
          reschedule: request.shouldReschedule,
          searchTerms: terms,
          previewAgainSecs: int.tryParse(request.delayAgain) ?? 60,
          previewHardSecs: int.tryParse(request.delayHard) ?? 600,
          previewGoodSecs: int.tryParse(request.delayGood) ?? 0,
        ),
      ),
    );
  }
}
