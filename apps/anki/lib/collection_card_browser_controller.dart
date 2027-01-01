/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'statistics_media_repository.dart';

import 'dart:convert';
import 'dart:math';

import 'app_collection_callbacks.dart';
import 'text_export_delivery.dart';

import 'dart:typed_data';
import 'dart:ui' show Locale;

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/backend.pb.dart' as backend_proto;
import 'package:anki_backend_protocol/anki/notes.pbenum.dart' as note_proto;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes_proto;
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    as collection_proto;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards_proto;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart'
    as notetypes_proto;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    as rendering_proto;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/image_occlusion.pb.dart' as image_io;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media_proto;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search_proto;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    as scheduler_proto;
import 'package:anki_backend_protocol/anki/stats.pb.dart' as stats_proto;
import 'package:anki_dart/anki_dart.dart';
import 'package:anki_search_parser/anki_search_parser.dart';
import 'package:anki_search_sql/anki_search_sql.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';

import 'reviewer_card_audio.dart' show reviewerFrontSideContent;

import 'package:html/parser.dart' as html_parser;
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'browser_row_metadata.dart';
import 'card_browser_screen.dart';
import 'card_info_screen.dart';
import 'card_browser_preview.dart';
import 'card_template_editor_screen.dart';
import 'template_issue.dart';
import 'card_template_editor_core_mapping.dart';
import 'browser_row_values.dart';
import 'collection_runtime.dart';
import 'core_collection_services.dart';
import 'core_backend_transport.dart';
import 'core_sort_field_preflight.dart';
import 'l10n/app_localizations_en.dart';
import 'note_editor_screen.dart';
import 'note_editor_media.dart';

typedef _SavedSearchConfigState = ({
  Map<String, String> values,
  bool present,
  BrowserSavedSearchConfigSnapshot? local,
});

// Only an invalid savedFilters value is absent from the legacy read-only view.
// Transport, owner, and collection-wide decode errors must remain visible.
final class _MalformedSavedSearchConfig extends FormatException {
  const _MalformedSavedSearchConfig(super.message);
}

/// Collection-backed Card Browser for the active profile.
///
/// It implements source-compatible card/note search and SQL sorting for the
/// supported query subset. Existing-note field editing uses the same
/// collection adapter as browser reads; preview and bulk operations remain
/// separate ports.
final class CollectionCardBrowserController
    implements
        CardBrowserController,
        CardBrowserSavedSearchController,
        BrowserBatchController,
        BrowserConversionController,
        BrowserFieldConversionController,
        DuplicateDraftPort,
        CardBrowserCardInfoController,
        CardBrowserCapturedCardInfoController,
        CardBrowserCardInfoAvailability,
        CardBrowserNoteEditorController,
        NoteEditorOrdinarySavePort,
        NoteEditorFieldGuardedPort,
        NoteEditorFieldConversionPort,
        ExistingNoteTypeChangePort,
        NoteTypeManagementPort,
        CoreNoteTypeCopyPort,
        CoreNoteTypeRenamePort,
        NoteEditorMediaPort,
        LocalNoteEditorDraftMediaPort,
        LocalNoteEditorDraftConversionPort,
        MaskOwnerGuard,
        MaskPort,
        CardBrowserNewNoteEditorController,
        CardTemplateEditorPort,
        DraftFieldInputLocalePort,
        TemplateDeckPort,
        CardBrowserNoteUpdateUndoController,
        CardBrowserCollectionUndoController,
        CardBrowserModeController,
        CardBrowserSearchRequestController,
        CardBrowserSearchHistoryController,
        CardBrowserSearchHistoryDisplayController,
        CardBrowserSearchFilterOptionsController,
        CardBrowserDeckSelectionController,
        CardBrowserLaunchRequestController,
        CardBrowserPreviewController,
        CardBrowserPreviewAvailability,
        CardBrowserPreviewActions,
        CardBrowserAdvancedSearchController,
        CardBrowserBulkMarkController,
        CardBrowserBulkFlagController,
        CardBrowserBulkActionAvailability,
        CardBrowserBulkActionOutcomeController,
        CardBrowserDeletePreviewController {
  CollectionCardBrowserController(
    this.collections, {
    SharedPreferencesAsync? preferences,
    CardBrowserPreviewLoader? previewLoader,
    this.selectedNewNoteDeckId,
  }) : _preferencesOverride = preferences {
    _previewLoader =
        previewLoader ?? CollectionCardBrowserPreviewLoader(collections);
  }

  final CollectionRuntime collections;
  final AppLocalizationsEn _l10n = AppLocalizationsEn();
  final SharedPreferencesAsync? _preferencesOverride;
  final Int64? Function()? selectedNewNoteDeckId;
  late final CardBrowserPreviewLoader _previewLoader;
  late final CoreCollectionServices _core = CoreCollectionServices(
    (serviceId, methodId, request) =>
        collections.runCoreServiceMethod(serviceId, methodId, request),
  );
  final Map<Int64, notetypes_proto.Notetype> _templateNotetypeSnapshots = {};
  final _conversionSnapshots = <(Int64, Int64), models.Note>{};
  final Map<Int64, models.Notetype> _sqliteTemplateNotetypeSnapshots = {};
  SharedPreferencesAsync get _preferences =>
      _preferencesOverride ?? SharedPreferencesAsync();
  static const _cardsColumnsKey = 'activeCols';
  static const _notesColumnsKey = 'activeNoteCols';
  static const _modeConfigKey = 'browserTableShowNotesMode';
  static const _noSortingKey = 'anki.browser.noSorting';
  static const _coreSortColumnPrefix = 'anki.browser.coreSortColumn.';
  static const _coreSortReversePrefix = 'anki.browser.coreSortReverse.';
  static const _searchHistoryKey = 'anki.browser.searchHistory';
  static const _showMediaFilenamesKey = 'card_browser_show_media_filenames';
  static const _cardsDefaultColumns = [
    'noteFld',
    'template',
    'cardDue',
    'deck',
  ];
  static const _notesDefaultColumns = [
    'noteFld',
    'note',
    'template',
    'noteTags',
  ];
  static const _cardsSortKeys = BrowserSortConfigKeys(
    columnKey: 'sortType',
    reverseKey: 'sortBackwards',
  );
  static const _notesSortKeys = BrowserSortConfigKeys(
    columnKey: 'noteSortType',
    reverseKey: 'browserNoteSortBackwards',
  );
  BrowserSortType _sortType = const BrowserSortNoOrdering();
  BrowserColumnMode _mode = BrowserColumnMode.cards;
  bool _modeLoaded = false;
  bool _showMediaFilenames = false;
  // Failed refreshes leave the previous rows visible and previewable.
  // Only a successful current search may make them reusable as fresh results.
  CardBrowserSnapshot? _lastSnapshot;
  bool Function()? _lastSnapshotOwnerCurrent;
  bool Function()? _lastSavedSearchOwnerCurrent;
  BrowserSearchRequest? _cachedRequest;
  Int64? _cachedDeck;
  bool get _cacheValid =>
      _cachedRequest == _activeRequest && _cachedDeck == _selectedBrowserDeckId;
  int _searchGeneration = 0;
  List<BrowserRowId> _selectedRows = const [];
  int _deleteSelectionGeneration = 0;
  String _query = '';
  BrowserSearchRequest _activeRequest = const BrowserSearchRequest(query: '');
  Future<void> _browserWriteTail = Future<void>.value();
  bool _noteUpdateUndoPending = false;
  bool _coreCanUndoNoteUpdate = false;
  collection_proto.UndoStatus? _coreUndoStatus;
  int _coreUndoGeneration = 0;
  bool _lastBulkActionChanged = true;
  Int64 _selectedBrowserDeckId = Int64.ZERO;
  Int64? _launchDeckId;
  BrowserLaunchOption? _launchOption;
  int? _launchCardIdToBeScrolledTo;
  bool _launchIntentConsumed = true;
  bool _browserDeckInitialized = false;
  static final BigInt _allDecksLastId = BigInt.from(-1);
  static const _lastDeckIdKey = 'anki.browser.lastDeckId';

  CollectionSqliteStorage get _storage {
    final storage = collections.storage;
    if (storage == null || !collections.isInitialized) {
      throw StateError(collections.sqliteStorageUnavailableMessage);
    }
    return storage;
  }

  @override
  bool get canLoadCardInfo =>
      collections.coreOwnsCollection || collections.storage != null;

  @override
  CardInfoAdmission? captureCardInfo(
    CardBrowserSnapshot snapshot,
    BrowserRowId row,
  ) {
    // Resolve capability from this controller's actually published snapshot,
    // never from an unbound row or a newly current owner. An old SQLite row
    // must not fall through to a legacy reader on a replacement controller.
    if (!identical(_lastSnapshot, snapshot)) {
      throw StateError('Card info selection changed');
    }
    // This controller's runtime backend kind is immutable. A genuine
    // Core-published snapshot keeps the existing legacy route unchanged.
    if (collections.coreOwnsCollection) return null;
    if (snapshot.mode != BrowserColumnMode.cards ||
        !snapshot.rows.any((entry) => entry.id == row) ||
        _selectedRows.length != 1 ||
        !_selectedRows.contains(row)) {
      throw StateError('Card info selection changed');
    }
    final stamp = captureSnapshotOwner(snapshot);
    if (!stamp()) throw StateError('Card info collection changed');
    // Native GetCardStats can persist timing/last_review_time, so the
    // read-only enhancement below is SQLite-only.
    final profile = collections.openProfileId;
    final storage = collections.storage;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    bool current() =>
        stamp() &&
        profile != null &&
        collections.openProfileId == profile &&
        !collections.coreOwnsCollection &&
        identical(collections.storage, storage) &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.sqliteViewEpoch, epoch) &&
        collections.sqliteViewReady &&
        !collections.sqliteViewTransitionPending;
    void verify() {
      if (!current()) throw StateError('Card info collection changed');
    }

    verify();
    return CardInfoAdmission(
      isCurrent: current,
      ownerChanges: collections.sqliteViewChanges,
      loader: (id) async {
        verify();
        if (id != row.bigValue) throw StateError('Card info target changed');
        return collections.withCapturedSqliteCollection(profile!, storage!, (
          owner,
        ) async {
          verify();
          return _readCapturedLocalCardInfo(owner, id, verify);
        });
      },
    );
  }

  static int? _cardInfoPosition(models.Card card) {
    final original = card.originalPosition;
    if (original != null) return original <= 0x7fffffff ? original : null;
    return card.ctype == models.CardType.newCard ? card.due : null;
  }

  static double? _validInfoNumber(
    double? value,
    double minimum,
    double maximum,
  ) => value != null && value.isFinite && value >= minimum && value <= maximum
      ? value
      : null;

  Future<CardInfoData?> _readCapturedLocalCardInfo(
    CollectionSqliteStorage storage,
    BigInt cardId,
    VoidCallback verify,
  ) async {
    verify();
    final card = await storage.getCard(Int64.parseInt(cardId.toString()));
    verify();
    if (card == null) return null;
    if (card.id.toString() != cardId.toString()) {
      throw StateError('Card info identity changed');
    }
    final note = await storage.getNote(card.noteId);
    verify();
    if (note == null) return null;
    if (note.id != card.noteId) throw StateError('Card info note changed');
    final types = await storage.getNotetypesByIds([
      models.NotetypeId(note.notetypeId),
    ]);
    verify();
    final type = types.singleOrNull;
    if (type != null && type.id.value != note.notetypeId) {
      throw StateError('Card info note type changed');
    }
    final deck = storage.decks.getDeck(card.deckId);
    final original = card.originalDeckId == Int64.ZERO
        ? null
        : storage.decks.getDeck(card.originalDeckId);
    final presetId = card.originalDeckId == Int64.ZERO
        ? deck?.configId
        : original?.configId;
    final preset = presetId == null
        ? null
        : storage.deckConfigs.getDeckConfig(presetId);
    // Core reuses the first template for every Cloze card ordinal.
    // Only a valid single ordinal-zero template supplies this name.
    final template = type == null
        ? null
        : type.isCloze
        ? (type.templates.length == 1 && type.templates.single.ord == 0
              ? type.templates.single
              : null)
        : type.templates
              .where((item) => item.ord == card.templateIdx)
              .singleOrNull;
    final details = CardInfoSchedulingDetails(
      templateName: template?.name,
      notetypeName: type?.name,
      fieldNames:
          type != null &&
              type.fields.length == note.fields.length &&
              type.fields.indexed.every((entry) => entry.$1 == entry.$2.ord)
          ? type.fields.map((field) => field.name).toList()
          : null,
      originalDeck: original?.name.replaceAll('\x1f', '::'),
      preset: preset?.name,
      duePosition: _cardInfoPosition(card),
      stability: _validInfoNumber(
        card.memoryState?.stability,
        double.minPositive,
        double.infinity,
      ),
      difficulty: _validInfoNumber(card.memoryState?.difficulty, 1, 10),
      customData: card.customData.isEmpty ? null : card.customData,
    );
    final logs = storage.revlog.getRevlogEntriesForCard(card.id);
    verify();
    return CardInfoData(
      details: details,
      card: card,
      note: note,
      deckName: deck?.name,
      reviewLogs: logs,
    );
  }

  @override
  Future<CardInfoData?> loadCardInfo(BigInt cardId) async {
    if (collections.coreOwnsCollection) {
      final coreCardId = Int64.parseInt(cardId.toString());
      return collections.withCoreCollection((backend, _) async {
        final card = cards_proto.Card.fromBuffer(
          await backend.runServiceMethod(
            5,
            0,
            cards_proto.CardId(cid: coreCardId).writeToBuffer(),
          ),
        );
        final note = notes_proto.Note.fromBuffer(
          await backend.runServiceMethod(
            25,
            6,
            notes_proto.NoteId(nid: card.noteId).writeToBuffer(),
          ),
        );
        final cardStats = stats_proto.CardStatsResponse.fromBuffer(
          await backend.runServiceMethod(
            43,
            0,
            cards_proto.CardId(cid: coreCardId).writeToBuffer(),
          ),
        );
        final reviewLogs = stats_proto.ReviewLogs.fromBuffer(
          await backend.runServiceMethod(
            43,
            1,
            cards_proto.CardId(cid: coreCardId).writeToBuffer(),
          ),
        );
        return CardInfoData(
          card: models.Card.fromProto(card),
          note: models.Note.fromProto(note),
          deckName: cardStats.deck,
          reviewLogs: const [],
          coreStats: CardInfoStats(
            addedSeconds: cardStats.added.toInt(),
            firstReviewSeconds: cardStats.hasFirstReview()
                ? cardStats.firstReview.toInt()
                : null,
            latestReviewSeconds: cardStats.hasLatestReview()
                ? cardStats.latestReview.toInt()
                : null,
            dueDateSeconds: cardStats.hasDueDate()
                ? cardStats.dueDate.toInt()
                : null,
            intervalDays: cardStats.interval,
            easePermill: cardStats.ease,
            reviews: cardStats.reviews,
            lapses: cardStats.lapses,
            averageSecs: cardStats.averageSecs,
            totalSecs: cardStats.totalSecs,
            cardType: cardStats.cardType,
            noteType: cardStats.notetype,
          ),
          coreReviewLogs: [
            for (final entry in reviewLogs.entries)
              CardInfoReviewLog(
                timeSeconds: entry.time.toInt(),
                buttonChosen: entry.buttonChosen,
                intervalSeconds: entry.interval,
              ),
          ],
        );
      });
    }
    final storage = _storage;
    final card = await storage.getCard(Int64.parseInt(cardId.toString()));
    if (card == null) return null;
    final note = await storage.getNote(card.noteId);
    if (note == null) return null;
    return CardInfoData(
      card: card,
      note: note,
      deckName: storage.decks.getDeck(card.deckId)?.name,
      reviewLogs: storage.revlog.getRevlogEntriesForCard(card.id),
    );
  }

  @override
  Future<CardBrowserSnapshot> load() async {
    final generation = ++_searchGeneration;
    await _serializeBrowserChange(() async {
      _cachedRequest = null;
      _showMediaFilenames =
          await _preferences.getBool(_showMediaFilenamesKey) ??
          await _preferences.getBool('imported_$_showMediaFilenamesKey') ??
          false;
      await _initializeSelectedBrowserDeck();
      _mode = collections.coreOwnsCollection
          ? (await _preferences.getBool(_modeConfigKey) == true
                ? BrowserColumnMode.notes
                : BrowserColumnMode.cards)
          : _readMode();
      _modeLoaded = true;
      await _loadSortType();
    });
    return _searchRequest(_activeRequest, issued: generation);
  }

  @override
  Future<void> initializeBrowser({required Int64? launchDeckId}) async {
    await initializeBrowserLaunchRequest(
      launchDeckId: launchDeckId,
      launchOption: null,
    );
  }

  @override
  int? get launchCardIdToBeScrolledTo => _launchCardIdToBeScrolledTo;

  @override
  Future<void> initializeBrowserLaunchRequest({
    required Int64? launchDeckId,
    required BrowserLaunchOption? launchOption,
  }) async {
    _launchDeckId = launchDeckId;
    _launchOption = launchOption;
    _launchCardIdToBeScrolledTo = null;
    _launchIntentConsumed = false;
    _browserDeckInitialized = false;
  }

  @override
  Future<Int64?> loadSelectedBrowserDeck() async {
    if (!_browserDeckInitialized) await _initializeSelectedBrowserDeck();
    return _selectedBrowserDeckId == Int64.ZERO ? null : _selectedBrowserDeckId;
  }

  @override
  Future<String?> loadSelectedBrowserDeckName() async {
    final id = await loadSelectedBrowserDeck();
    if (id == null) return null;
    if (collections.coreOwnsCollection) {
      final decks = await _core.getDeckNames();
      return decks.entries.where((deck) => deck.id == id).firstOrNull?.name;
    }
    return _storage.decks.getDeck(id)?.name;
  }

  Future<void> _initializeSelectedBrowserDeck() async {
    if (_browserDeckInitialized) return;
    if (collections.coreOwnsCollection) {
      final launchIntentConsumed = _launchIntentConsumed;
      final requestedDeckId = launchIntentConsumed ? null : _launchDeckId;
      _launchIntentConsumed = true;
      _launchDeckId = null;
      final decks = await _core.getDeckNames();
      final rawLastDeckId = await _preferences.getString(_lastDeckIdKey);
      final lastDeckId = rawLastDeckId == null
          ? null
          : BigInt.tryParse(rawLastDeckId);
      final validLastDeckId =
          lastDeckId == null || lastDeckId == _allDecksLastId
          ? null
          : Int64.tryParseInt(lastDeckId.toString());
      final launchDeck = requestedDeckId == null
          ? null
          : decks.entries
                .where((deck) => deck.id == requestedDeckId)
                .firstOrNull;
      final lastDeck = validLastDeckId == null
          ? null
          : decks.entries
                .where((deck) => deck.id == validLastDeckId)
                .firstOrNull;
      final launchPatch = projectBrowserLaunchState(_launchOption);
      final allDecks = switch (launchPatch.allDecks) {
        BrowserLaunchAssigned(value: true) => true,
        BrowserLaunchAssigned(value: false) => false,
        BrowserLaunchUnchanged() =>
          launchDeck == null && lastDeckId == _allDecksLastId,
      };
      final defaultDeck =
          decks.entries.where((deck) => deck.id == Int64.ONE).firstOrNull ??
          decks.entries.firstOrNull;
      final selectedDeck = allDecks
          ? null
          : launchDeck ?? lastDeck ?? defaultDeck;
      _selectedBrowserDeckId = selectedDeck?.id ?? Int64.ZERO;
      _query = switch (launchPatch.searchTerms) {
        BrowserLaunchAssigned(:final value) => value,
        BrowserLaunchUnchanged() => '',
      };
      _launchCardIdToBeScrolledTo = switch (launchPatch.cardIdToBeScrolledTo) {
        BrowserLaunchAssigned(:final value) => value,
        BrowserLaunchUnchanged() => null,
      };
      _activeRequest = BrowserSearchRequest(
        query: _query,
        filters: BrowserSearchFilters(
          decks: selectedDeck == null || _selectedBrowserDeckId == Int64.ZERO
              ? const []
              : [
                  BrowserDeckNameId(
                    name: selectedDeck.name,
                    id: BigInt.parse(selectedDeck.id.toString()),
                  ),
                ],
          flags: _activeRequest.filters.flags,
          tags: _activeRequest.filters.tags,
          noteTypes: _activeRequest.filters.noteTypes,
          cardStateCodes: _activeRequest.filters.cardStateCodes,
        ),
      );
      await _preferences.setString(
        _lastDeckIdKey,
        _selectedBrowserDeckId == Int64.ZERO
            ? _allDecksLastId.toString()
            : _selectedBrowserDeckId.toString(),
      );
      _browserDeckInitialized = true;
      return;
    }
    final storage = _storage;
    final decks = storage.decks.getAllDecksInNameOrder();
    final launchIntentConsumed = _launchIntentConsumed;
    final requestedLaunchDeckId = launchIntentConsumed ? null : _launchDeckId;
    if (!launchIntentConsumed) {
      _launchIntentConsumed = true;
      _launchDeckId = null;
    }
    BrowserDeckSelection selectionFor(Int64 id) {
      final deck = storage.decks.getDeck(id);
      if (deck == null) throw StateError('Card Browser deck no longer exists.');
      return BrowserDeckSelection(BigInt.parse(id.toString()), deck.name);
    }

    final currentDeckId = storage.currentDeckId;
    final currentDeck = storage.decks.getDeck(currentDeckId) == null
        ? (storage.decks.getDeck(Int64.ONE) == null
              ? decks.first
              : storage.decks.getDeck(Int64.ONE)!)
        : storage.decks.getDeck(currentDeckId)!;
    final rawLastDeckId = await _preferences.getString(_lastDeckIdKey);
    final BigInt? lastDeckId = rawLastDeckId == null
        ? null
        : BigInt.tryParse(rawLastDeckId);
    Int64? validLastDeckId;
    if (lastDeckId != null && lastDeckId != _allDecksLastId) {
      try {
        final candidate = Int64.parseInt(lastDeckId.toString());
        if (storage.decks.getDeck(candidate) != null) {
          validLastDeckId = candidate;
        }
      } on Object {
        // Malformed or out-of-range stored values fall back to the collection.
      }
    }
    final validLastDeck = validLastDeckId == null
        ? null
        : selectionFor(validLastDeckId);
    final intentDeckId = requestedLaunchDeckId;
    final intentDeck =
        intentDeckId != null && storage.decks.getDeck(intentDeckId) != null
        ? selectionFor(intentDeckId)
        : null;
    final plan = planBrowserInitialDeck(
      launchIntentConsumed: launchIntentConsumed,
      intentDeck: intentDeck,
      lastDeckId: lastDeckId,
      allDecksId: _allDecksLastId,
      validLastDeck: validLastDeck,
      currentSelectedDeck: selectionFor(currentDeck.id),
    );
    _selectedBrowserDeckId = switch (plan.selectedDeck) {
      BrowserAllDecksSelection() => Int64.ZERO,
      BrowserDeckSelection(:final id) => Int64.parseInt(id.toString()),
    };
    final updatePlan = planBrowserSelectedDeckUpdate(
      selectedDeck: switch (plan.selectedDeck) {
        BrowserAllDecksSelection() => const BrowserSelectAllDecks(),
        BrowserDeckSelection(:final id, :final name) =>
          BrowserSelectSpecificDeck(
            id: id,
            deckNameId: BrowserDeckNameId(name: name, id: id),
          ),
      },
      allDecksId: _allDecksLastId,
      currentRequest: _activeRequest,
    );
    final launchPatch = projectBrowserLaunchState(_launchOption);
    _query = switch (launchPatch.searchTerms) {
      BrowserLaunchAssigned(:final value) => value,
      BrowserLaunchUnchanged() => updatePlan.updatedRequest.query,
    };
    _activeRequest = BrowserSearchRequest(
      query: _query,
      filters: updatePlan.updatedRequest.filters,
    );
    switch (launchPatch.allDecks) {
      case BrowserLaunchAssigned(value: true):
        _selectedBrowserDeckId = Int64.ZERO;
        _activeRequest = _withDeckFilters(_activeRequest, const []);
      case BrowserLaunchAssigned(value: false):
        if (plan.selectedDeck is BrowserAllDecksSelection) {
          final selectedDeck = selectionFor(currentDeck.id);
          _selectedBrowserDeckId = Int64.parseInt(selectedDeck.id.toString());
          _activeRequest = _withDeckFilters(_activeRequest, [
            BrowserDeckNameId(name: selectedDeck.name, id: selectedDeck.id),
          ]);
        }
      case BrowserLaunchUnchanged<bool>():
        break;
    }
    _launchCardIdToBeScrolledTo = switch (launchPatch.cardIdToBeScrolledTo) {
      BrowserLaunchAssigned(:final value) => value,
      BrowserLaunchUnchanged() => null,
    };
    await _preferences.setString(
      _lastDeckIdKey,
      _selectedBrowserDeckId == Int64.ZERO
          ? _allDecksLastId.toString()
          : _selectedBrowserDeckId.toString(),
    );
    _browserDeckInitialized = true;
  }

  @override
  Future<CardBrowserSnapshot> selectBrowserDeck(Int64? deckId) async {
    final generation = ++_searchGeneration;
    final unchanged = await _serializeBrowserChange(() async {
      if (collections.coreOwnsCollection) {
        final decks = await _core.getDeckNames();
        final selectedDeck = deckId == null
            ? null
            : decks.entries.where((deck) => deck.id == deckId).firstOrNull;
        if (deckId != null && selectedDeck == null) {
          throw StateError('Card Browser deck no longer exists.');
        }
        _selectedBrowserDeckId = deckId ?? Int64.ZERO;
        await _preferences.setString(
          _lastDeckIdKey,
          (deckId?.toString() ?? _allDecksLastId.toString()),
        );
        _activeRequest = BrowserSearchRequest(
          query: _query,
          filters: BrowserSearchFilters(
            decks: selectedDeck == null
                ? const []
                : [
                    BrowserDeckNameId(
                      name: selectedDeck.name,
                      id: BigInt.parse(selectedDeck.id.toString()),
                    ),
                  ],
            flags: _activeRequest.filters.flags,
            tags: _activeRequest.filters.tags,
            noteTypes: _activeRequest.filters.noteTypes,
            cardStateCodes: _activeRequest.filters.cardStateCodes,
          ),
        );
        _cachedRequest = null;
        return false;
      }
      final storage = _storage;
      final selectedDeck = deckId == null
          ? const BrowserSelectAllDecks()
          : () {
              final deck = storage.decks.getDeck(deckId);
              if (deck == null) {
                throw StateError('Card Browser deck no longer exists.');
              }
              return BrowserSelectSpecificDeck(
                id: BigInt.parse(deck.id.toString()),
                deckNameId: BrowserDeckNameId(
                  name: deck.name,
                  id: BigInt.parse(deck.id.toString()),
                ),
              );
            }();
      final plan = planBrowserSelectedDeckUpdate(
        selectedDeck: selectedDeck,
        allDecksId: _allDecksLastId,
        currentRequest: _activeRequest,
      );
      final unchangedSelection =
          _selectedBrowserDeckId == (deckId ?? Int64.ZERO) &&
          plan.updatedRequest == _activeRequest;
      await _preferences.setString(_lastDeckIdKey, plan.lastDeckId.toString());
      _selectedBrowserDeckId = deckId ?? Int64.ZERO;
      _query = plan.updatedRequest.query;
      _activeRequest = plan.updatedRequest;
      if (!unchangedSelection) _cachedRequest = null;
      return unchangedSelection;
    });
    if (unchanged &&
        _cacheValid &&
        (_lastSnapshotOwnerCurrent?.call() ?? false) &&
        generation == _searchGeneration &&
        _lastSnapshot != null) {
      return _lastSnapshot!;
    }
    return _searchRequest(_activeRequest, issued: generation);
  }

  BrowserColumnMode _readMode() =>
      _storage.readCollectionConfig(_modeConfigKey) == true
      ? BrowserColumnMode.notes
      : BrowserColumnMode.cards;

  Future<void> _loadSortType() async {
    final noSorting = await _preferences.getBool(_noSortingKey) ?? false;
    final sortKeys = _sortKeysFor(_mode);
    final config = collections.coreOwnsCollection
        ? <String, Object?>{
            sortKeys.columnKey: await _preferences.getString(
              '$_coreSortColumnPrefix${_mode.name}',
            ),
            sortKeys.reverseKey: await _preferences.getBool(
              '$_coreSortReversePrefix${_mode.name}',
            ),
          }
        : {
            sortKeys.columnKey: _storage.readCollectionConfig(
              sortKeys.columnKey,
            ),
            sortKeys.reverseKey: _storage.readCollectionConfig(
              sortKeys.reverseKey,
            ),
          };
    _sortType = resolveBrowserSortType(
      noSorting: noSorting,
      config: config,
      configKeys: sortKeys,
      availableColumnKeys: BrowserColumn.values
          .where((column) => column.canSort(_mode))
          .map((column) => column.key),
    );
  }

  BrowserSortConfigKeys _sortKeysFor(BrowserColumnMode mode) =>
      mode == BrowserColumnMode.cards ? _cardsSortKeys : _notesSortKeys;

  String _columnsKeyFor(BrowserColumnMode mode) =>
      mode == BrowserColumnMode.cards ? _cardsColumnsKey : _notesColumnsKey;

  List<String> _defaultColumnsFor(BrowserColumnMode mode) =>
      mode == BrowserColumnMode.cards
      ? _cardsDefaultColumns
      : _notesDefaultColumns;

  @override
  Future<void> saveColumns(List<BrowserColumn> columns) async {
    await _preferences.setString(
      _columnsKeyFor(_mode),
      columns.map((c) => c.key).join('|'),
    );
  }

  Future<void> _persistMode(BrowserColumnMode mode) async {
    if (!collections.coreOwnsCollection) {
      await _storage.writeCollectionConfig(
        _modeConfigKey,
        mode == BrowserColumnMode.notes,
      );
    } else {
      await _preferences.setBool(
        _modeConfigKey,
        mode == BrowserColumnMode.notes,
      );
    }
  }

  @override
  Future<CardBrowserSnapshot> updateMode(BrowserColumnMode mode) async {
    final generation = ++_searchGeneration;
    BrowserColumnMode? former;
    late BrowserSortType oldSort;
    try {
      final unchanged = await _serializeBrowserChange(() async {
        if (!_modeLoaded) {
          _mode = collections.coreOwnsCollection
              ? (await _preferences.getBool(_modeConfigKey) == true
                    ? BrowserColumnMode.notes
                    : BrowserColumnMode.cards)
              : _readMode();
          _modeLoaded = true;
        }
        if (_mode == mode) return true;
        await _persistMode(mode);
        oldSort = _sortType;
        former = _mode;
        _mode = mode;
        _cachedRequest = null;
        await _loadSortType();
        return false;
      });
      final cached = _lastSnapshot;
      if (unchanged &&
          _cacheValid &&
          (_lastSnapshotOwnerCurrent?.call() ?? false) &&
          generation == _searchGeneration &&
          cached != null &&
          cached.mode == mode &&
          cached.sortType == _sortType) {
        return cached;
      }
      return await _searchRequest(_activeRequest, issued: generation);
    } catch (_) {
      if (generation == _searchGeneration && former != null) {
        final previous = former!;
        _mode = previous;
        _sortType = oldSort;
        _cachedRequest = null;
        await _serializeBrowserChange(() async {
          if (generation != _searchGeneration) return;
          await _persistMode(previous);
          if (collections.coreOwnsCollection &&
              generation == _searchGeneration) {
            await _syncCoreBrowserMode(previous, generation);
          }
        });
      }
      rethrow;
    }
  }

  @override
  Future<CardBrowserSnapshot> search(String query) =>
      searchRequest(BrowserSearchRequest(query: query));

  @override
  Future<CardBrowserSnapshot> searchRequest(
    BrowserSearchRequest request,
  ) async {
    final generation = ++_searchGeneration;
    await _serializeBrowserChange(() async {
      _cachedRequest = null;
      _query = request.query;
      _activeRequest = request;
      final history = BrowserSearchHistoryModel(entries: await _readHistory());
      final effects = browserSubmitCurrentSearchEffects(
        request,
        history: history,
      );
      final historyEffect = effects.first as BrowserSearchHistoryLoadingEffect;
      await _preferences.setString(
        _searchHistoryKey,
        BrowserSearchHistoryJsonCodec.encode(historyEffect.history.input),
      );
    });
    return _searchRequest(request, issued: generation);
  }

  Future<T> _serializeBrowserChange<T>(Future<T> Function() change) {
    final result = _browserWriteTail.then((_) => change());
    _browserWriteTail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    return result;
  }

  @override
  Future<List<BrowserSearchHistoryEntry>> loadSearchHistory() => _readHistory();

  @override
  Future<List<CardBrowserSearchHistoryDisplayItem>>
  loadSearchHistoryDisplayItems(List<BrowserSearchHistoryEntry> entries) async {
    if (entries.isEmpty) return const [];

    try {
      final List<BrowserDeckNameId> deckNameMap;
      final List<BrowserNoteTypeNameId> noteTypeMap;
      if (collections.coreOwnsCollection) {
        final decks = await _core.getDeckNames();
        final noteTypes = await _core.getNotetypeNames();
        deckNameMap = [
          for (final deck in decks.entries)
            BrowserDeckNameId(
              name: deck.name,
              id: BigInt.parse(deck.id.toString()),
            ),
        ];
        noteTypeMap = [
          for (final notetype in noteTypes.entries)
            BrowserNoteTypeNameId(
              name: notetype.name,
              id: BigInt.parse(notetype.id.toString()),
            ),
        ];
      } else {
        final storage = _storage;
        final decks = storage.decks.getAllDecksInNameOrder();
        deckNameMap = [
          for (final deck in decks)
            BrowserDeckNameId(
              name: deck.name,
              id: BigInt.parse(deck.id.toString()),
            ),
        ];
        final noteTypeIds = {
          for (final entry in entries)
            for (final id in entry.noteTypeIds) _toInt64(id),
        };
        final noteTypes = await storage.getNotetypesByIds(
          noteTypeIds.map(models.NotetypeId.new),
        );
        noteTypeMap = [
          for (final notetype in noteTypes)
            BrowserNoteTypeNameId(
              name: notetype.name,
              id: BigInt.parse(notetype.id.toString()),
            ),
        ];
      }

      return [
        for (final entry in entries)
          _historyDisplayItem(
            entry,
            deckNameMap: deckNameMap,
            noteTypeMap: noteTypeMap,
          ),
      ];
    } catch (_) {
      return [for (final entry in entries) _historyDisplayFallback(entry)];
    }
  }

  CardBrowserSearchHistoryDisplayItem _historyDisplayItem(
    BrowserSearchHistoryEntry entry, {
    required List<BrowserDeckNameId> deckNameMap,
    required List<BrowserNoteTypeNameId> noteTypeMap,
  }) {
    final request = BrowserSearchRequest.fromHistoryEntry(
      entry,
      deckNameMap: deckNameMap,
      noteTypeMap: noteTypeMap,
    );
    if (request == null) return _historyDisplayFallback(entry);

    try {
      final searchString = browserSearchString(request);
      return (
        searchString: searchString.isEmpty ? null : searchString,
        includesStructuredFilters:
            request.filters != const BrowserSearchFilters(),
      );
    } catch (_) {
      return _historyDisplayFallback(entry);
    }
  }

  CardBrowserSearchHistoryDisplayItem _historyDisplayFallback(
    BrowserSearchHistoryEntry entry,
  ) => (
    searchString: entry.query.isEmpty ? null : entry.query,
    includesStructuredFilters: false,
  );

  Future<List<BrowserSearchHistoryEntry>> _readHistory() async {
    final stored = await _preferences.getString(_searchHistoryKey) ?? '[]';
    try {
      return BrowserSearchHistoryJsonCodec.decode(stored);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _writeHistory(List<BrowserSearchHistoryEntry> entries) async {
    await _preferences.setString(
      _searchHistoryKey,
      BrowserSearchHistoryJsonCodec.encode(entries),
    );
  }

  @override
  Future<void> removeSearchHistoryEntry(BrowserSearchHistoryEntry entry) =>
      _serializeBrowserChange(() async {
        final history = BrowserSearchHistoryModel(
          entries: await _readHistory(),
        );
        if (history.removeEntry(entry)) await _writeHistory(history.entries);
      });

  @override
  Future<void> clearSearchHistory() =>
      _serializeBrowserChange(() => _writeHistory(const []));

  @override
  Future<BrowserSearchRequest> restoreSearchHistoryEntry(
    BrowserSearchHistoryEntry entry,
  ) => _serializeBrowserChange(() async {
    final List<BrowserDeckNameId> deckNameMap;
    final List<BrowserNoteTypeNameId> noteTypeMap;
    if (collections.coreOwnsCollection) {
      final decks = await _core.getDeckNames();
      final noteTypes = await _core.getNotetypeNames();
      deckNameMap = [
        for (final deck in decks.entries)
          BrowserDeckNameId(
            name: deck.name,
            id: BigInt.parse(deck.id.toString()),
          ),
      ];
      noteTypeMap = [
        for (final notetype in noteTypes.entries)
          BrowserNoteTypeNameId(
            name: notetype.name,
            id: BigInt.parse(notetype.id.toString()),
          ),
      ];
    } else {
      final decks = _storage.decks.getAllDecksInNameOrder();
      deckNameMap = [
        for (final deck in decks)
          BrowserDeckNameId(
            name: deck.name,
            id: BigInt.parse(deck.id.toString()),
          ),
      ];
      final notetypeIds = entry.noteTypeIds.map(_toInt64).toSet();
      final notetypes = await _storage.getNotetypesByIds(
        notetypeIds.map(models.NotetypeId.new),
      );
      noteTypeMap = [
        for (final notetype in notetypes)
          BrowserNoteTypeNameId(
            name: notetype.name,
            id: BigInt.parse(notetype.id.toString()),
          ),
      ];
    }
    final request =
        BrowserSearchRequest.fromHistoryEntry(
          entry,
          deckNameMap: deckNameMap,
          noteTypeMap: noteTypeMap,
        ) ??
        BrowserSearchRequest(query: entry.query);
    final restoredDeck = request.filters.decks.firstOrNull;
    _cachedRequest = null;
    _selectedBrowserDeckId = restoredDeck == null
        ? Int64.ZERO
        : Int64.parseInt(restoredDeck.id.toString());
    _browserDeckInitialized = true;
    // History can also populate the search editor without submitting. Keep
    // the active request synchronized so a later deck choice preserves it.
    _query = request.query;
    _activeRequest = request;
    return request;
  });

  @override
  Future<CardBrowserSearchFilterOptions> loadSearchFilterOptions() async {
    if (collections.coreOwnsCollection) {
      final decks = await _core.getDeckNames();
      final noteTypes = await _core.getNotetypeNames();
      final tags = await _core.getAllTags();
      return CardBrowserSearchFilterOptions(
        decks: [
          for (final deck in decks.entries)
            BrowserDeckNameId(
              name: deck.name,
              id: BigInt.parse(deck.id.toString()),
            ),
        ],
        noteTypes: [
          for (final noteType in noteTypes.entries)
            BrowserNoteTypeNameId(
              name: noteType.name,
              id: BigInt.parse(noteType.id.toString()),
            ),
        ],
        tags: tags.vals,
      );
    }
    final storage = _storage;
    final decks = storage.decks.getAllDecksInNameOrder();
    final noteTypeIds = await storage.getAllNotetypeIds();
    final noteTypes = await storage.getNotetypesByIds(noteTypeIds);
    return CardBrowserSearchFilterOptions(
      decks: [
        for (final deck in decks)
          BrowserDeckNameId(
            name: deck.name,
            id: BigInt.parse(deck.id.toString()),
          ),
      ],
      noteTypes: [
        for (final noteType in noteTypes)
          BrowserNoteTypeNameId(
            name: noteType.name,
            id: BigInt.parse(noteType.id.toString()),
          ),
      ],
      tags: storage.tags.allTags().map((tag) => tag.name).toList(),
    );
  }

  @override
  Future<List<String>> loadSearchFieldNames() async {
    if (collections.coreOwnsCollection) {
      final noteTypes = await _core.getNotetypeNames();
      final fields = <String>{};
      for (final noteType in noteTypes.entries) {
        final type = await _core.getNotetype(noteType.id);
        fields.addAll(type.fields.map((field) => field.name));
      }
      return fields.toList(growable: false);
    }
    final storage = _storage;
    final notetypes = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final fields = <String>{};
    for (final notetype in notetypes) {
      fields.addAll(notetype.fields.map((field) => field.name));
    }
    return fields.toList(growable: false);
  }

  /// A dedicated saved-search view stamp includes Core's advisory replacement
  /// epoch. It does not change the ownership semantics of other Browser tools.
  bool Function() _captureSavedSearchOwner() {
    final profile = collections.openProfileId;
    final core = collections.coreOwnsCollection;
    final backend = collections.coreBackend;
    final storage = collections.storage;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = core
        ? collections.coreAdvisoryEpoch
        : collections.sqliteViewEpoch;
    bool current() =>
        profile != null &&
        collections.isInitialized &&
        collections.isOpenFor(profile) &&
        collections.openProfileId == profile &&
        collections.coreOwnsCollection == core &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        (core
            ? backend != null &&
                  identical(collections.coreBackend, backend) &&
                  collections.coreAdvisoryReady &&
                  identical(collections.coreAdvisoryEpoch, epoch)
            : storage != null &&
                  identical(collections.storage, storage) &&
                  collections.sqliteViewReady &&
                  !collections.sqliteViewTransitionPending &&
                  identical(collections.sqliteViewEpoch, epoch));
    return current() ? current : () => false;
  }

  @override
  BrowserSavedSearchAdmission? captureSavedSearches(
    CardBrowserSnapshot snapshot,
  ) {
    final stamp = identical(_lastSnapshot, snapshot)
        ? _lastSavedSearchOwnerCurrent
        : null;
    if (stamp == null || !stamp()) return null;
    return _savedSearchAdmission(
      presented: () =>
          identical(_lastSnapshot, snapshot) &&
          identical(_lastSavedSearchOwnerCurrent, stamp) &&
          stamp(),
    );
  }

  BrowserSavedSearchAdmission? _savedSearchAdmission({
    bool Function()? presented,
  }) {
    final profile = collections.openProfileId;
    final storage = collections.storage;
    final backend = collections.coreBackend;
    final core = collections.coreOwnsCollection;
    final owner = _captureSavedSearchOwner();
    bool ownerCurrent() => owner() && (presented?.call() ?? true);
    if (!ownerCurrent()) return null;

    Future<T> lease<T>(
      bool Function() routeCurrent,
      Future<T> Function(CoreCollectionServices?, CollectionSqliteStorage?)
      work,
    ) {
      void requireCurrent() {
        if (!ownerCurrent() || !routeCurrent()) {
          throw StateError('Saved search collection or route changed');
        }
      }

      requireCurrent();
      return core
          ? collections.withCoreCollection((actual, _) {
              requireCurrent();
              if (!identical(actual, backend)) {
                throw StateError('Saved search collection changed');
              }
              return work(_coreServicesFor(actual), null);
            }, exclusive: true)
          : collections.withCapturedSqliteCollection(profile!, storage!, (
              actual,
            ) {
              requireCurrent();
              return work(null, actual);
            });
    }

    Future<BrowserSavedSearchView> read(bool Function() routeCurrent) async {
      bool current() => ownerCurrent() && routeCurrent();
      void requireCurrent() {
        if (!current()) {
          throw StateError('Saved search collection or route changed');
        }
      }

      final expected = await lease(routeCurrent, (services, local) async {
        final value = await _readSavedSearchConfig(services, local);
        requireCurrent();
        return value;
      });
      requireCurrent();
      var consumed = false;

      Future<void> verify(bool Function() uiCurrent) =>
          lease(uiCurrent, (services, local) async {
            final actual = await _readSavedSearchConfig(services, local);
            if (!ownerCurrent() ||
                !uiCurrent() ||
                !_sameSavedSearchConfig(expected, actual)) {
              throw StateError('Saved searches changed; reopen the list');
            }
          });

      Future<(bool, List<BrowserSavedSearch>)> mutate(
        bool Function() uiCurrent,
        (bool, List<BrowserSavedSearch>) Function(BrowserSavedSearchesModel)
        change,
      ) async {
        if (consumed) throw StateError('Saved search receipt already used');
        consumed = true;
        bool stillCurrent() => ownerCurrent() && uiCurrent();
        return lease(uiCurrent, (services, local) async {
          final actual = await _readSavedSearchConfig(services, local);
          if (!stillCurrent() || !_sameSavedSearchConfig(expected, actual)) {
            throw StateError('Saved searches changed; reopen the list');
          }
          final model = BrowserSavedSearchesModel(configValues: actual.values);
          final (changed, values) = change(model);
          if (!changed) return (false, values);
          final intended = browserSavedSearchesToConfigMap(values);
          for (final entry in intended.entries) {
            if (utf8.decode(utf8.encode('x${entry.key}')).substring(1) !=
                    entry.key ||
                utf8.decode(utf8.encode('x${entry.value}')).substring(1) !=
                    entry.value) {
              throw const FormatException('Invalid Unicode in saved search');
            }
          }
          if (!stillCurrent()) throw StateError('Saved search route changed');

          if (local != null) {
            final outcome = await local.compareAndWriteBrowserSavedSearchConfig(
              actual.local!,
              intended,
              isCurrent: stillCurrent,
            );
            if (outcome == BrowserSavedSearchConfigWrite.stale) {
              throw StateError('Saved searches changed; reopen the list');
            }
            if (outcome == BrowserSavedSearchConfigWrite.unchanged) {
              if (!stillCurrent()) {
                throw StateError('Saved search route changed');
              }
              return (false, browserSavedSearchesFromConfigMap(actual.values));
            }
            if (outcome != BrowserSavedSearchConfigWrite.written ||
                !stillCurrent()) {
              throw const BrowserSavedSearchPersistenceUnconfirmed();
            }
          } else {
            // An RPC failure may mean the single write committed but its
            // response was lost. Never retry or repair a superseded receipt.
            try {
              await services!.setConfigJsonNoUndo(
                'savedFilters',
                utf8.encode(jsonEncode(intended)),
              );
              if (!stillCurrent()) {
                throw const BrowserSavedSearchPersistenceUnconfirmed();
              }
              final readback = await _readSavedSearchConfig(services, null);
              if (!stillCurrent() ||
                  !readback.present ||
                  !mapEquals(readback.values, intended)) {
                throw const BrowserSavedSearchPersistenceUnconfirmed();
              }
            } on Object {
              throw const BrowserSavedSearchPersistenceUnconfirmed();
            }
          }
          return (true, values);
        });
      }

      return BrowserSavedSearchView(
        entries: browserSavedSearchesFromConfigMap(expected.values),
        verify: verify,
        add: (search, uiCurrent) => mutate(
          uiCurrent,
          (model) =>
              search.name.isEmpty ? (false, model.searches) : model.add(search),
        ),
        remove: (name, uiCurrent) =>
            mutate(uiCurrent, (model) => model.removeByName(name)),
      );
    }

    return BrowserSavedSearchAdmission(
      isCurrent: ownerCurrent,
      collectionCurrent: owner,
      read: read,
    );
  }

  /// Explicit controller callers also use the same captured config receipt.
  BrowserSavedSearchAdmission _requireSavedSearchAdmission() =>
      _savedSearchAdmission() ??
      (throw StateError('Saved search collection unavailable'));

  Future<BrowserSavedSearchView?> _readLegacySavedSearches(
    BrowserSavedSearchAdmission admission,
  ) async {
    try {
      return await admission.read(admission.isCurrent);
    } on _MalformedSavedSearchConfig {
      if (!admission.isCurrent()) {
        throw StateError('Saved search collection changed');
      }
      return null;
    }
  }

  @override
  Future<List<BrowserSavedSearch>> loadSavedSearches() async {
    final admission = _requireSavedSearchAdmission();
    return (await _readLegacySavedSearches(admission))?.entries ?? const [];
  }

  @override
  Future<(bool, List<BrowserSavedSearch>)> addSavedSearch(
    BrowserSavedSearch savedSearch,
  ) async {
    final admission = _requireSavedSearchAdmission();
    final view = await admission.read(admission.isCurrent);
    return view.add(savedSearch, admission.isCurrent);
  }

  @override
  Future<(bool, List<BrowserSavedSearch>)> deleteSavedSearch(
    String name,
  ) async {
    final admission = _requireSavedSearchAdmission();
    final view = await _readLegacySavedSearches(admission);
    if (view == null) return (false, const <BrowserSavedSearch>[]);
    return view.remove(name, admission.isCurrent);
  }

  CoreCollectionServices _coreServicesFor(CoreBackendTransport backend) =>
      CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );

  Future<_SavedSearchConfigState> _readSavedSearchConfig(
    CoreCollectionServices? services,
    CollectionSqliteStorage? local,
  ) async {
    if (local != null) {
      final BrowserSavedSearchConfigSnapshot snapshot;
      try {
        snapshot = local.readBrowserSavedSearchConfig();
      } on FormatException catch (error) {
        throw _MalformedSavedSearchConfig(error.message);
      }
      return (
        values: snapshot.values,
        present: snapshot.present,
        local: snapshot,
      );
    }
    // Core's GetAllConfig is a parsed JSON Value projection. It can prove the
    // exact semantic savedFilters presence/map, not original BLOB spelling.
    final response = await services!.getAllConfig();
    final decoded = jsonDecode(utf8.decode(response.json));
    if (decoded is! Map) {
      throw const FormatException('Invalid collection config map');
    }
    if (!decoded.containsKey('savedFilters')) {
      return (values: const <String, String>{}, present: false, local: null);
    }
    final raw = decoded['savedFilters'];
    if (raw is! Map ||
        raw.entries.any(
          (entry) => entry.key is! String || entry.value is! String,
        )) {
      throw const _MalformedSavedSearchConfig(
        'Invalid saved search config map',
      );
    }
    return (
      values: Map<String, String>.unmodifiable(Map<String, String>.from(raw)),
      present: true,
      local: null,
    );
  }

  bool _sameSavedSearchConfig(
    _SavedSearchConfigState left,
    _SavedSearchConfigState right,
  ) =>
      left.present == right.present &&
      mapEquals(left.values, right.values) &&
      (left.local == null
          ? right.local == null
          : right.local != null && left.local!.sameAs(right.local!));

  @override
  Future<CardBrowserSnapshot> updateSort(BrowserSortType sortType) async {
    final generation = ++_searchGeneration;
    // Order sort writes with submitted searches before reading their rows.
    await _serializeBrowserChange(() async {
      final mode = _mode;
      if (sortType case BrowserSortCollectionOrdering(:final key)
          when !browserSortKeyAvailable(key, _mode)) {
        throw UnsupportedError(
          'Card Browser sorting by "$key" is unavailable.',
        );
      }
      final plan = buildBrowserSortSavePlan(
        sortType: sortType,
        configKeys: _sortKeysFor(mode),
      );
      if (collections.coreOwnsCollection) {
        final prefix = mode.name;
        for (final write in plan.collectionConfigWrites) {
          if (write.key == _sortKeysFor(mode).columnKey) {
            await _preferences.setString(
              '$_coreSortColumnPrefix$prefix',
              write.value as String,
            );
          } else if (write.key == _sortKeysFor(mode).reverseKey) {
            await _preferences.setBool(
              '$_coreSortReversePrefix$prefix',
              write.value as bool,
            );
          }
        }
      } else {
        for (final write in plan.collectionConfigWrites) {
          await _storage.writeCollectionConfig(write.key, write.value);
        }
      }
      await _preferences.setBool(_noSortingKey, plan.cardBrowserNoSorting);
      if (_mode == mode) {
        _sortType = sortType;
        _cachedRequest = null;
      }
    });
    return _searchRequest(_activeRequest, issued: generation);
  }

  bool Function() _captureBrowserOwner() {
    final profile = collections.openProfileId;
    final core = collections.coreOwnsCollection;
    final backend = collections.coreBackend;
    final storage = collections.storage;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    return () =>
        profile != null &&
        collections.isInitialized &&
        collections.isOpenFor(profile) &&
        collections.openProfileId == profile &&
        collections.coreOwnsCollection == core &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        (core
            ? backend != null && identical(collections.coreBackend, backend)
            : storage != null &&
                  identical(collections.storage, storage) &&
                  collections.sqliteViewReady &&
                  !collections.sqliteViewTransitionPending &&
                  identical(collections.sqliteViewEpoch, epoch));
  }

  Future<CardBrowserSnapshot> _searchRequest(
    BrowserSearchRequest request, {
    int? issued,
  }) async {
    final snapshotOwner = _captureBrowserOwner();
    final savedSearchOwner = _captureSavedSearchOwner();
    final generation = issued ?? ++_searchGeneration;
    final localStorage = collections.coreOwnsCollection
        ? null
        : collections.storage;
    final localProfile = collections.openProfileId;
    final localLifecycle = collections.pendingCollectionLifecycle;
    if (issued == null) _cachedRequest = null;
    // Direct refreshes must observe sort writes already in flight.
    await _browserWriteTail;
    if (generation != _searchGeneration || !snapshotOwner()) {
      throw StateError('Browser search was superseded');
    }
    if (issued == null) request = _activeRequest;
    if (collections.coreOwnsCollection) {
      return _searchCoreRequest(
        request,
        generation,
        snapshotOwner,
        savedSearchOwner,
      );
    }
    final selector = _selectedBrowserDeckId;
    final mode = _mode;
    final sortType = _sortType;
    final storage = _storage;
    final timing = storage.timingTodayForNow();
    final learnAheadSecs = storage.readCollectionConfig('collapseTime');
    // A restored structured search may carry several deck filters. The source
    // projects its first deck into the selector but searches the full filter
    // list; do not intersect that list with the selector's first deck.
    final selectedDeckId = request.filters.decks.isNotEmpty
        ? Int64.ZERO
        : _browserDeckInitialized
        ? _selectedBrowserDeckId
        : storage.currentDeckId;
    final decks = storage.decks.getAllDecksInNameOrder();
    final deckIdsWithChildren = <BigInt, List<BigInt>>{
      for (final deck in decks)
        BigInt.parse(deck.id.toString()): [
          for (final childId in storage.decks.deckIdWithChildren(deck))
            BigInt.parse(childId.toString()),
        ],
    };
    final root = collectionCardBrowserSearchNodeForRequest(
      request,
      selectedDeckId,
    );
    final usesCurrentDeck = _collectionCardBrowserUsesCurrentDeck(root);
    // Browser's deck selector is an independent filter; `deck:current`
    // instead resolves the collection's actual selected deck at search time.
    final currentDeck = usesCurrentDeck
        ? storage.decks.getDeck(storage.currentDeckId)
        : null;
    final currentDeckName = usesCurrentDeck
        ? (currentDeck?.name ?? 'Default').replaceAll('::', '\x1f')
        : null;
    final presetDecks = storage.resolveDeckPresetSearchIds(
      _collectionCardBrowserPresetNames(root),
    );
    final duplicatesContext = storage.resolveDuplicateSearchContext(
      _collectionCardBrowserDuplicateSearches(root),
    );
    final needsFieldCatalog = _collectionCardBrowserNeedsFieldCatalog(root);
    void requireCurrentFieldSearch() {
      if (generation != _searchGeneration ||
          _mode != mode ||
          _sortType != sortType ||
          !identical(localStorage, storage) ||
          !identical(collections.storage, storage) ||
          localProfile == null ||
          collections.openProfileId != localProfile ||
          !identical(collections.pendingCollectionLifecycle, localLifecycle) ||
          collections.sqliteViewTransitionPending) {
        throw StateError('Browser search was superseded');
      }
    }

    SearchSqlFieldContext? fieldSearchContext;
    if (needsFieldCatalog) {
      requireCurrentFieldSearch();
      try {
        fieldSearchContext = await storage.resolveFieldSearchContext();
      } catch (_) {
        // If the owner closed during the catalog read, reject as superseded
        // rather than exposing a closed-connection error.
        requireCurrentFieldSearch();
        rethrow;
      }
      requireCurrentFieldSearch();
    }
    final sortOrder = _compileSortOrder(sortType);
    final plan = compileSearchSqlWithSort(
      root,
      resultType: mode == BrowserColumnMode.cards
          ? SearchResultType.cards
          : SearchResultType.notes,
      timing: SearchSqlTiming(
        daysElapsed: timing.daysElapsed,
        now: BigInt.from(timing.now),
        learnAheadSecs: learnAheadSecs is int ? learnAheadSecs : 1200,
        nextDayAt: BigInt.from(timing.nextDayAt),
      ),
      currentDeckName: currentDeckName,
      duplicatesContext: duplicatesContext,
      fieldSearchContext: fieldSearchContext,
      deckIdsWithChildren: deckIdsWithChildren,
      deckIdsByPreset: {
        for (final entry in presetDecks.entries)
          if (entry.value.isNotEmpty) entry.key: entry.value,
      },
      sortOrder: sortOrder,
    );
    final ids = await storage.executeSearchPlan(plan);
    final cards = mode == BrowserColumnMode.cards
        ? await storage.getCardsByIds(
            ids.map((id) => Int64.parseInt(id.toString())),
          )
        : const <models.Card>[];
    final cardsById = {for (final card in cards) card.id.toString(): card};
    final noteIds = mode == BrowserColumnMode.notes
        ? ids.map((id) => Int64.parseInt(id.toString()))
        : cards.map((card) => card.noteId);
    final notes = await storage.getNotesByIds(noteIds.toSet());
    final notesById = {for (final note in notes) note.id.toString(): note};
    final notetypes = await storage.getNotetypesByIds(
      notes.map((note) => models.NotetypeId(note.notetypeId)),
    );
    final notetypesById = {
      for (final notetype in notetypes) notetype.id.toString(): notetype,
    };
    final decksById = {for (final deck in decks) deck.id.toString(): deck};
    final cardsByNoteId = mode == BrowserColumnMode.notes
        ? await storage.cardsOfNotes(notes.map((note) => note.id))
        : const <Int64, List<models.Card>>{};
    final configuredColumns = BrowserColumnCollection.load(
      preferenceValue: await _preferences.getString(_columnsKeyFor(mode)),
      defaultColumnKeys: _defaultColumnsFor(mode),
    );
    final rows = <CardBrowserRow>[];
    for (final id in ids) {
      final models.Card? card = mode == BrowserColumnMode.cards
          ? cardsById[id.toString()]
          : null;
      if (mode == BrowserColumnMode.cards && card == null) {
        throw StateError('Card $id disappeared during search.');
      }
      final noteId = mode == BrowserColumnMode.notes ? id : card!.noteId;
      final models.Note? note = notesById[noteId.toString()];
      if (note == null) {
        throw StateError('Note $noteId disappeared during search.');
      }
      final notetype = notetypesById[note.notetypeId.toString()];
      if (notetype == null) {
        throw StateError(
          'Notetype ${note.notetypeId} disappeared during search.',
        );
      }
      final deck = card == null ? null : decksById[card.deckId.toString()];
      final rowCards = mode == BrowserColumnMode.notes
          ? cardsByNoteId[note.id] ?? const <models.Card>[]
          : [card!];
      final rowError = mode == BrowserColumnMode.notes && rowCards.isEmpty
          ? BrowserRowError.databaseCheckRequired
          : null;
      final metadataCard = rowCards.isEmpty ? null : rowCards.first;
      final metadata = browserRowMetadata(
        mode: mode,
        note: note,
        notetype: notetype,
        card: metadataCard,
        columns: configuredColumns.columns,
      );
      final rowValues = browserRowValues(
        cards: rowCards,
        note: note,
        mode: mode,
        timing: timing,
        l10n: _l10n,
      );
      rows.add(
        CardBrowserRow(
          id: BrowserRowId.bigInt(id),
          fontName: metadata.fontName,
          fontSize: metadata.fontSize,
          color: rowError == null
              ? metadata.color
              : CardBrowserRowColor.unknown,
          error: rowError,
          rtlCells: metadata.rtlCells,
          elideModes: metadata.elideModes,
          cells: rowError != null
              ? {
                  for (final column in configuredColumns.columns)
                    column.key: _rowErrorMessage(rowError),
                }
              : {
                  for (final column in configuredColumns.columns)
                    column.key: _columnValue(
                      column,
                      note,
                      card,
                      deck,
                      mode,
                      rowCards,
                      decksById,
                      notetype,
                      rowValues,
                    ),
                },
        ),
      );
    }
    final snapshot = CardBrowserSnapshot(
      columns: [
        for (final column in configuredColumns.columns)
          CardBrowserColumn(type: column, label: _columnLabel(column, mode)),
      ],
      rows: rows,
      sortType: sortType,
      mode: mode,
    );
    if (generation != _searchGeneration ||
        _mode != mode ||
        _sortType != sortType) {
      throw StateError('Browser search was superseded');
    }
    if (needsFieldCatalog) requireCurrentFieldSearch();
    if (!snapshotOwner()) throw StateError('Browser search was superseded');
    _lastSnapshot = snapshot;
    _lastSnapshotOwnerCurrent = snapshotOwner;
    _lastSavedSearchOwnerCurrent = savedSearchOwner() ? savedSearchOwner : null;
    _cachedDeck = selector;
    // Current deck, duplicate first fields and named-field catalogs can
    // change outside this controller. Keep these local searches fresh.
    _cachedRequest =
        usesCurrentDeck || duplicatesContext != null || needsFieldCatalog
        ? null
        : request;
    return snapshot;
  }

  Future<void> _syncCoreBrowserMode(
    BrowserColumnMode mode,
    int generation, {
    bool Function()? verifyOwner,
  }) async {
    // Core resolves each browser row as a note or card using collection
    // config. The UI mode may have been restored from local preferences.
    await collections.withCoreCollection((backend, _) async {
      if (generation != _searchGeneration || !(verifyOwner?.call() ?? true)) {
        throw StateError('Browser search was superseded');
      }
      final services = _coreServicesFor(backend);
      final config = await services.getAllConfig();
      if (!(verifyOwner?.call() ?? true)) {
        throw StateError('Browser search was superseded');
      }
      final decoded = config.json.isEmpty
          ? null
          : jsonDecode(utf8.decode(config.json));
      final showNotes = decoded is Map && decoded[_modeConfigKey] == true;
      final requestedShowNotes = mode == BrowserColumnMode.notes;
      if (showNotes != requestedShowNotes) {
        if (generation != _searchGeneration) {
          throw StateError('Browser search was superseded');
        }
        await services.setConfigJsonNoUndo(
          _modeConfigKey,
          utf8.encode(jsonEncode(requestedShowNotes)),
        );
      }
    }, exclusive: true);
  }

  Future<CardBrowserSnapshot> _searchCoreRequest(
    BrowserSearchRequest request,
    int generation,
    bool Function() snapshotOwner,
    bool Function() savedSearchOwner,
  ) async {
    final selector = _selectedBrowserDeckId;
    final mode = _mode;
    final sortType = _sortType;
    final configuredColumns = BrowserColumnCollection.load(
      preferenceValue: await _preferences.getString(_columnsKeyFor(mode)),
      defaultColumnKeys: _defaultColumnsFor(mode),
    );
    final columns = configuredColumns.columns;
    if (generation != _searchGeneration || !snapshotOwner()) {
      throw StateError('Browser search was superseded');
    }
    await _core.setActiveBrowserColumns(
      columns.map((column) => column.key).toList(growable: false),
    );
    if (!snapshotOwner()) throw StateError('Browser search was superseded');
    await _syncCoreBrowserMode(mode, generation, verifyOwner: snapshotOwner);
    if (!snapshotOwner()) throw StateError('Browser search was superseded');
    final searchTerms = <String>[];
    if (request.query.isNotEmpty) searchTerms.add('(${request.query})');
    void addOrGroup(List<String> terms) {
      if (terms.length == 1) {
        searchTerms.add(terms.single);
      } else if (terms.length > 1) {
        searchTerms.add('(${terms.join(' OR ')})');
      }
    }

    addOrGroup([
      for (final deck in request.filters.decks)
        'deck:"${deck.name.replaceAll('"', r'\\"')}"',
    ]);
    addOrGroup([
      for (final tag in request.filters.tags)
        'tag:"${tag.replaceAll('"', r'\\"')}"',
    ]);
    addOrGroup([
      for (final noteType in request.filters.noteTypes)
        'note:"${noteType.name.replaceAll('"', r'\\"')}"',
    ]);
    addOrGroup([for (final flag in request.filters.flags) 'flag:$flag']);
    const cardStateSearchTerms = {
      0: 'is:new',
      1: 'is:learn',
      2: 'is:review',
      3: 'is:buried',
      4: 'is:suspended',
    };
    final cardStateTerms = request.filters.cardStateCodes
        .map((code) => cardStateSearchTerms[code])
        .whereType<String>()
        .toList(growable: false);
    if (cardStateTerms.isNotEmpty) {
      addOrGroup(cardStateTerms);
    }
    final searchQuery = searchTerms.where((term) => term.isNotEmpty).join(' ');
    final sortOrder = switch (sortType) {
      BrowserSortNoOrdering() => search_proto.SortOrder(none: generic.Empty()),
      BrowserSortCollectionOrdering(:final key, :final reverse) =>
        search_proto.SortOrder(
          builtin: search_proto.SortOrder_Builtin(
            column: key,
            reverse: reverse,
          ),
        ),
    };
    final ids = mode == BrowserColumnMode.cards
        ? (await _core.searchCards(searchQuery, order: sortOrder)).ids
        : (await _core.searchNotes(searchQuery, order: sortOrder)).ids;
    final rows = <CardBrowserRow>[];
    for (final id in ids) {
      if (generation != _searchGeneration || !snapshotOwner()) {
        throw StateError('Browser search was superseded');
      }
      final browserRow = await _core.browserRowForId(id);
      if (!snapshotOwner()) throw StateError('Browser search was superseded');
      rows.add(
        CardBrowserRow(
          id: BrowserRowId.bigInt(BigInt.parse(id.toString())),
          cells: {
            for (
              var index = 0;
              index < columns.length && index < browserRow.cells.length;
              index++
            )
              columns[index].key: browserRow.cells[index].text,
          },
          fontName: browserRow.fontName,
          fontSize: browserRow.fontSize,
          color: _coreBrowserColor(browserRow.color.value),
        ),
      );
    }
    final snapshot = CardBrowserSnapshot(
      columns: [
        for (final column in columns)
          CardBrowserColumn(type: column, label: _columnLabel(column, mode)),
      ],
      rows: rows,
      sortType: sortType,
      mode: mode,
    );
    if (generation != _searchGeneration ||
        _mode != mode ||
        _sortType != sortType) {
      throw StateError('Browser search was superseded');
    }
    if (!snapshotOwner()) throw StateError('Browser search was superseded');
    _lastSnapshot = snapshot;
    _lastSnapshotOwnerCurrent = snapshotOwner;
    _lastSavedSearchOwnerCurrent = savedSearchOwner() ? savedSearchOwner : null;
    _cachedDeck = selector;
    _cachedRequest = request;
    return snapshot;
  }

  CardBrowserRowColor _coreBrowserColor(int color) => switch (color) {
    1 => CardBrowserRowColor.marked,
    2 => CardBrowserRowColor.suspended,
    3 => CardBrowserRowColor.flagRed,
    4 => CardBrowserRowColor.flagOrange,
    5 => CardBrowserRowColor.flagGreen,
    6 => CardBrowserRowColor.flagBlue,
    7 => CardBrowserRowColor.flagPink,
    8 => CardBrowserRowColor.flagTurquoise,
    9 => CardBrowserRowColor.flagPurple,
    10 => CardBrowserRowColor.buried,
    _ => CardBrowserRowColor.defaultColor,
  };

  String _rowErrorMessage(BrowserRowError error) => switch (error) {
    BrowserRowError.databaseCheckRequired => _l10n.browserDatabaseCheckRequired,
  };

  String _columnValue(
    BrowserColumn column,
    models.Note note,
    models.Card? card,
    models.Deck? deck,
    BrowserColumnMode mode,
    List<models.Card> noteCards,
    Map<String, models.Deck> decksById,
    models.Notetype notetype,
    Map<String, String> rowValues,
  ) {
    final projectedValue = rowValues[column.key];
    if (projectedValue != null) return projectedValue;
    return switch (column) {
      BrowserColumn.question => _renderedCardSide(
        note,
        card,
        mode == BrowserColumnMode.cards ? const [] : noteCards,
        notetype,
        decksById,
        answer: false,
      ),
      BrowserColumn.answer => _renderedCardSide(
        note,
        card,
        mode == BrowserColumnMode.cards ? const [] : noteCards,
        notetype,
        decksById,
        answer: true,
      ),
      BrowserColumn.sortField => _sortField(note, notetype),
      BrowserColumn.noteType => notetype.name,
      BrowserColumn.cardType when mode == BrowserColumnMode.cards =>
        _templateName(notetype, card!),
      BrowserColumn.deck when mode == BrowserColumnMode.cards =>
        deck?.name ?? '',
      BrowserColumn.deck => _notesDeckName(noteCards, decksById),
      BrowserColumn.cardType when mode == BrowserColumnMode.notes =>
        noteCards.length.toString(),
      BrowserColumn.tags => note.tags.join(' '),
      _ => 'Unavailable',
    };
  }

  String _renderedCardSide(
    models.Note note,
    models.Card? selectedCard,
    List<models.Card> noteCards,
    models.Notetype notetype,
    Map<String, models.Deck> decksById, {
    required bool answer,
  }) {
    final card = selectedCard ?? _firstNoteCard(noteCards);
    if (card == null) return 'Unavailable';
    final deckId = card.originalDeckId.toInt() == 0
        ? card.deckId
        : card.originalDeckId;
    final sides = const models.BrowserCardTemplateRenderer().render(
      note: note,
      card: card,
      notetype: notetype,
      deckName: decksById[deckId.toString()]?.name ?? '(Deck)',
    );
    if (!sides.isAvailable) return 'Unavailable';
    final question = sides.questionHtml!;
    var html = answer ? sides.answerHtml! : question;
    if (answer && html.startsWith(question)) {
      html = html.substring(question.length);
    }
    return browserHtmlToTextLine(
      html,
      preserveMediaFilenames: _showMediaFilenames,
    );
  }

  models.Card? _firstNoteCard(List<models.Card> cards) {
    // Core renders cards[0] from all_cards_of_note(), whose query has no
    // ORDER BY. Preserve the storage adapter's returned order here too.
    return cards.isEmpty ? null : cards.first;
  }

  String _sortField(models.Note note, models.Notetype notetype) {
    final index = notetype.config.sortFieldIdx;
    // Core indexes both arrays directly; invalid stored indexes are malformed
    // collection data and must fail the row projection rather than guess.
    final field = note.fields[index];
    notetype.fields[index];
    return browserHtmlToTextLine(field, preserveMediaFilenames: true);
  }

  String _templateName(models.Notetype notetype, models.Card card) {
    final template = notetype.isCloze
        ? notetype.templates.first
        : notetype.templates[card.templateIdx];
    return notetype.isCloze
        ? '${template.name} ${card.templateIdx + 1}'
        : template.name;
  }

  String _notesDeckName(
    List<models.Card> cards,
    Map<String, models.Deck> decksById,
  ) {
    final deckIds = cards.map((card) => card.deckId.toString()).toSet();
    if (deckIds.length > 1) return '(${deckIds.length})';
    if (deckIds.isEmpty) return '';
    return decksById[deckIds.first]?.name ?? '';
  }

  String _columnLabel(BrowserColumn column, BrowserColumnMode mode) =>
      switch (column) {
        BrowserColumn.question => _l10n.browserColumnQuestion,
        BrowserColumn.answer => _l10n.browserColumnAnswer,
        BrowserColumn.sortField => _l10n.browserColumnSortField,
        BrowserColumn.deck => _l10n.browserColumnDeck,
        BrowserColumn.tags => _l10n.browserColumnTags,
        BrowserColumn.cardType when mode == BrowserColumnMode.notes =>
          _l10n.browserColumnCards,
        BrowserColumn.cardType => _l10n.browserColumnCardType,
        BrowserColumn.noteType => _l10n.browserColumnNoteType,
        BrowserColumn.due => _l10n.browserColumnDue,
        BrowserColumn.ease =>
          mode == BrowserColumnMode.notes
              ? _l10n.browserColumnAverageEase
              : _l10n.browserColumnEase,
        BrowserColumn.changed => _l10n.browserColumnCardModified,
        BrowserColumn.created => _l10n.browserColumnCreated,
        BrowserColumn.edited => _l10n.browserColumnNoteModified,
        BrowserColumn.interval =>
          mode == BrowserColumnMode.notes
              ? _l10n.browserColumnAverageInterval
              : _l10n.browserColumnInterval,
        BrowserColumn.lapses => _l10n.browserColumnLapses,
        BrowserColumn.reviews => _l10n.browserColumnReviews,
        BrowserColumn.fsrsDifficulty => _l10n.browserColumnFsrsDifficulty,
        BrowserColumn.fsrsRetrievability =>
          _l10n.browserColumnFsrsRetrievability,
        BrowserColumn.fsrsStability => _l10n.browserColumnFsrsStability,
        BrowserColumn.originalPosition => _l10n.browserColumnOriginalPosition,
      };

  SearchSqlSortOrder _compileSortOrder(BrowserSortType sortType) =>
      switch (sortType) {
        BrowserSortNoOrdering() => const SearchSqlSortOrder.none(),
        BrowserSortCollectionOrdering(:final key, :final reverse) => _sortOrder(
          key,
          reverse,
        ),
      };

  SearchSqlSortOrder _sortOrder(String key, bool reverse) {
    if (!browserSortKeyAvailable(key, _mode)) {
      throw UnsupportedError('Card Browser sorting by "$key" is unavailable.');
    }
    final column = SearchSqlSortColumn.values.where(
      (value) => value.key == key,
    );
    if (column.isEmpty || column.first == SearchSqlSortColumn.custom) {
      throw UnsupportedError('Card Browser sorting by "$key" is unavailable.');
    }
    return SearchSqlSortOrder.builtin(column.first, reverse: reverse);
  }

  @override
  Future<void> openColumnOptions(BrowserColumn column) async {}

  @override
  Future<void> manageColumns() async {}

  @override
  Future<void> updateSelection(List<BrowserRowId> selectedRows) async {
    if (!listEquals(_selectedRows, selectedRows)) _deleteSelectionGeneration++;
    _selectedRows = List.unmodifiable(selectedRows);
  }

  @override
  bool get canPreview => true;

  @override
  bool get canPerformBulkActions => true;

  @override
  bool get lastBulkActionChanged => _lastBulkActionChanged;

  @override
  Future<CardBrowserPreviewSession> loadPreview({
    required List<BrowserRowId> selectedRows,
  }) {
    if (!canPreview) {
      return Future.error(
        UnsupportedError('Card Browser preview is unavailable for Core.'),
      );
    }
    final snapshot = _lastSnapshot;
    if (snapshot == null) {
      return Future.error(StateError('Card Browser results are unavailable.'));
    }
    if (collections.coreOwnsCollection) {
      return _loadCorePreview(snapshot, selectedRows);
    }
    final rows = snapshot.rows.map((row) => row.id).toList(growable: false);
    return _previewLoader.load(
      mode: snapshot.mode,
      rowIds: rows,
      selectedRows: selectedRows,
    );
  }

  Future<CardBrowserPreviewSession> _loadCorePreview(
    CardBrowserSnapshot snapshot,
    List<BrowserRowId> selectedRows,
  ) async {
    final rowIds = snapshot.rows.map((row) => row.id).toList(growable: false);
    final cardsByNoteId = <String, List<BigInt>>{};
    if (snapshot.mode == BrowserColumnMode.notes) {
      final noteIds = <BigInt>{
        for (final row in rowIds) row.bigValue,
        for (final row in selectedRows) row.bigValue,
      };
      for (final noteId in noteIds) {
        final cards = await _core.cardsOfNote(
          Int64.parseInt(noteId.toString()),
        );
        cardsByNoteId[noteId.toString()] = cards.cids
            .map((id) => BigInt.parse(id.toString()))
            .toList(growable: false);
      }
    }
    final payload = cardBrowserPreviewPayload(
      mode: snapshot.mode,
      rowIds: rowIds,
      selectedRows: selectedRows,
      cardsByNoteId: cardsByNoteId,
    );
    if (payload.cardIds.isEmpty) {
      throw StateError('The Card Browser has no cards to preview.');
    }
    if (payload.currentIndex < 0 ||
        payload.currentIndex >= payload.cardIds.length) {
      throw StateError('The selected Card Browser row is no longer available.');
    }
    final cards = <CardBrowserPreviewCard>[];
    for (final cardId in payload.cardIds) {
      final rendered = await _core.renderExistingCard(
        rendering_proto.RenderExistingCardRequest(
          cardId: Int64.parseInt(cardId.toString()),
          browser: false,
        ),
      );
      final ordinal = (await _core.getCard(Int64.parseInt(cardId.toString())))
          .templateIdx;
      final sides = coreStudySides(
        rendered.questionNodes,
        rendered.answerNodes,
        css: rendered.css,
        ordinal: ordinal,
      );
      String wrap(String html) => models.BrowserCardTemplateRenderer.studyHtml(
        html,
        rendered.css,
        ordinal,
      );
      cards.add(
        CardBrowserPreviewCard(
          id: cardId,
          questionHtml: wrap(sides.question),
          answerHtml: wrap(sides.answer),
        ),
      );
    }
    return CardBrowserPreviewSession(
      cards: cards,
      currentIndex: payload.currentIndex,
    );
  }

  @override
  Future<void> preview(BrowserRowId rowId) =>
      loadPreview(selectedRows: _selectedRows).then((_) {});

  @override
  Future<bool> isMarked(BigInt cardId) async {
    if (collections.coreOwnsCollection) {
      final card = await _core.getCard(Int64.parseInt(cardId.toString()));
      final note = await _core.getNote(card.noteId);
      return note.tags.any((tag) => tag.toLowerCase() == 'marked');
    }
    final card = await _storage.getCard(Int64.parseInt(cardId.toString()));
    if (card == null) throw StateError('The preview card no longer exists.');
    final note = await _storage.getNote(card.noteId);
    if (note == null) throw StateError('The preview note no longer exists.');
    return note.tags.any((tag) => tag.toLowerCase() == 'marked');
  }

  @override
  Future<PreviewerFlag> flagFor(BigInt cardId) async {
    if (collections.coreOwnsCollection) {
      final card = await _core.getCard(Int64.parseInt(cardId.toString()));
      return previewerCardFlag(() => card.flags);
    }
    final card = await _storage.getCard(Int64.parseInt(cardId.toString()));
    if (card == null) throw StateError('The preview card no longer exists.');
    return previewerCardFlag(() => card.flags);
  }

  @override
  Future<void> toggleMark(BigInt cardId) async {
    if (collections.coreOwnsCollection) {
      final card = await _core.getCard(Int64.parseInt(cardId.toString()));
      final note = await _core.getNote(card.noteId);
      final marked = note.tags.any((tag) => tag.toLowerCase() == 'marked');
      if (marked) {
        note.tags.removeWhere((tag) => tag.toLowerCase() == 'marked');
      } else {
        note.tags.add('marked');
      }
      await _core.updateNote(note);
      await _recordCoreCollectionMutation();
      return;
    }
    final storage = _storage;
    final exactCardId = Int64.parseInt(cardId.toString());
    final card = await storage.getCard(exactCardId);
    if (card == null) throw StateError('The preview card no longer exists.');
    final note = await storage.getNote(card.noteId);
    if (note == null) throw StateError('The preview note no longer exists.');
    final marked = note.tags.any((tag) => tag.toLowerCase() == 'marked');
    if (marked) {
      note.tags.removeWhere((tag) => tag.toLowerCase() == 'marked');
    } else {
      note.tags.add('marked');
    }
    await storage.updateExistingNote(note);
  }

  @override
  Future<void> setFlag(BigInt cardId, PreviewerFlag flag) async {
    if (collections.coreOwnsCollection) {
      final card = await _core.getCard(Int64.parseInt(cardId.toString()));
      card.flags = flag.code;
      await _core.updateCard(card);
      await _recordCoreCollectionMutation();
      return;
    }
    final storage = _storage;
    final exactCardId = Int64.parseInt(cardId.toString());
    await storage.runUndoableCollectionOperation(
      operation: CollectionUndoOperation.custom,
      label: 'Set Card Flag',
      apply: () async {
        final card = await storage.getCard(exactCardId);
        if (card == null) {
          throw StateError('The preview card no longer exists.');
        }
        await storage.updateCard(
          models.Card.fromProto(card.toProto()..flags = flag.code),
        );
      },
    );
  }

  @override
  bool supportsBatch(BrowserBatchKind kind) =>
      collections.coreOwnsCollection ||
      (const {
            BrowserBatchKind.move,
            BrowserBatchKind.reorder,
            BrowserBatchKind.reset,
            BrowserBatchKind.due,
            BrowserBatchKind.grade,
            BrowserBatchKind.replace,
            BrowserBatchKind.addTag,
            BrowserBatchKind.removeTag,
            BrowserBatchKind.exportNotes,
            BrowserBatchKind.convert,
          }.contains(kind) &&
          collections.storage != null);
  @override
  Future<void> checkBatchSelection(
    List<BrowserRowId> rows,
    BrowserBatchKind kind,
  ) async {
    if (kind == BrowserBatchKind.exportNotes ||
        kind == BrowserBatchKind.addTag ||
        kind == BrowserBatchKind.removeTag ||
        kind == BrowserBatchKind.replace ||
        kind == BrowserBatchKind.convert ||
        collections.coreOwnsCollection) {
      return;
    }
    if (!supportsBatch(kind)) throw UnsupportedError('Requires Core');
    final storage = _storage;
    final ids = await _selectedCardIds(storage, rows);
    final cards = <models.Card>[];
    for (final id in ids) {
      final card = await storage.getCard(id);
      if (card == null || !identical(storage, collections.storage)) {
        throw StateError('Selection changed');
      }
      cards.add(card);
      final supported = switch (kind) {
        BrowserBatchKind.grade => storage.supportsManualGrade(card),
        BrowserBatchKind.move => storage.supportsBatchMove(card),
        BrowserBatchKind.reset => storage.supportsBatchReset(card),
        BrowserBatchKind.reorder => storage.supportsBatchReorder(card),
        _ => storage.supportsManualDue(card),
      };
      if (!supported) {
        if (card.originalDeckId != Int64.ZERO || card.originalDue != 0) {
          throw BrowserSchedulingLimit.filtered();
        }
        if ((kind != BrowserBatchKind.reorder && card.memoryState != null) ||
            (kind == BrowserBatchKind.grade &&
                storage.readCollectionConfig('fsrs') == true)) {
          throw BrowserSchedulingLimit.fsrs();
        }
        if (card.queue == models.CardQueue.userBuried ||
            card.queue == models.CardQueue.schedBuried) {
          throw BrowserSchedulingLimit.buried();
        }
        if (card.queue == models.CardQueue.suspended) {
          throw BrowserSchedulingLimit.suspended();
        }
        if (card.queue == models.CardQueue.learn ||
            card.queue == models.CardQueue.dayLearn) {
          throw BrowserSchedulingLimit.learning();
        }
        if (kind == BrowserBatchKind.reorder) {
          throw BrowserSchedulingLimit.newOnly();
        }
        throw UnsupportedError('Requires Core');
      }
    }
    if (kind == BrowserBatchKind.grade &&
        !storage.supportsSelectedGrade(cards)) {
      throw BrowserSchedulingLimit.siblings();
    }
  }

  @override
  Future<BrowserBatchPlan> previewConversion(
    List<BrowserRowId> rows,
    String target,
    ChooseMapping choose,
  ) => previewBatch(rows, BrowserBatchKind.convert, target, '', choose: choose);
  @override
  bool get requiresBrowserFieldConversionReceipt => !collections.coreOwnsCollection;

  @override
  Future<BrowserBatchPlan> previewFieldConversion(
    List<BrowserRowId> rows, String target, ChooseMapping choose,
    void Function() verifyRoute,
  ) => previewBatch(rows, BrowserBatchKind.convert, target, '',
    choose: choose, verifyFieldRoute: verifyRoute);

  @override
  Future<BrowserBatchPlan> previewBatch(
    List<BrowserRowId> selected,
    BrowserBatchKind kind,
    String input,
    String replacement, {
    ChooseMapping? choose,
    void Function()? verifyFieldRoute,
  }) async {
    final rows = List<BrowserRowId>.unmodifiable(selected);
    final replace = kind == BrowserBatchKind.replace;
    final number = int.tryParse(input);
    final move = kind == BrowserBatchKind.move;
    final dest = move && RegExp(r'^[1-9][0-9]*$').hasMatch(input)
        ? Int64.parseInt(input)
        : null;
    if (!supportsBatch(kind)) throw UnsupportedError('Requires Core');
    if (rows.isEmpty ||
        input.isEmpty ||
        !(switch (kind) {
          BrowserBatchKind.move => dest != null && dest.toString() == input,
          BrowserBatchKind.addTag ||
          BrowserBatchKind.removeTag => RegExp(r'^[^\s*,?]+$').hasMatch(input),
          BrowserBatchKind.convert =>
            _mode == BrowserColumnMode.notes &&
                choose != null &&
                RegExp(r'^[1-9][0-9]*$').hasMatch(input) &&
                Int64.parseInt(input).toString() == input,
          BrowserBatchKind.exportNotes => input == 'json',
          BrowserBatchKind.reset => input == 'reset',
          BrowserBatchKind.replace => input != replacement,
          _ =>
            number != null &&
                number >= 0 &&
                number <= (kind == BrowserBatchKind.grade ? 3 : 36500),
        })) {
      throw ArgumentError('Invalid batch');
    }
    final mode = _mode;
    final core = collections.coreOwnsCollection;
    final owner = core ? collections.coreBackend : collections.storage;
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final viewEpoch = collections.sqliteViewEpoch;
    final scopedConversion = !core && kind == BrowserBatchKind.convert &&
        verifyFieldRoute != null;
    void check() {
      if (!core && kind == BrowserBatchKind.convert && verifyFieldRoute != null) {
        verifyFieldRoute();
        if (profile == null || collections.openProfileId != profile ||
            collections.coreOwnsCollection ||
            !identical(lifecycle, collections.pendingCollectionLifecycle) ||
            !identical(viewEpoch, collections.sqliteViewEpoch) ||
            !collections.sqliteViewReady || collections.sqliteViewTransitionPending) {
          throw StateError('Conversion collection changed.');
        }
      }
      if (mode != _mode ||
          owner == null ||
          !identical(
            owner,
            core ? collections.coreBackend : collections.storage,
          )) {
        throw StateError('Collection changed');
      }
    }

    Future<List<Int64>> resolve() async {
      check();
      final ids = core
          ? await _selectedCoreCardIds(rows)
          : await _selectedCardIds(_storage, rows);
      check();
      return ids..sort();
    }

    final ids = await resolve();
    if (ids.isEmpty) throw StateError('Empty selection');
    final cards = <cards_proto.Card>[];
    final notes = <Int64, notes_proto.Note>{};
    final local = <models.Note>[];
    for (final id in ids) {
      check();
      final card = core
          ? await _core.getCard(id)
          : (await _storage.getCard(id))!.toProto();
      if (card.id != id) throw StateError('Card missing');
      cards.add(card);
      if (notes.containsKey(card.noteId)) continue;
      check();
      if (core) {
        notes[card.noteId] = await _core.getNote(card.noteId);
      } else {
        final note = (await _storage.getNote(card.noteId))!;
        local.add(note);
        notes[card.noteId] = note.toProto();
      }
    }
    check();
    if (mode == BrowserColumnMode.notes &&
        notes.length != rows.toSet().length) {
      throw StateError('Missing notes');
    }
    if (kind == BrowserBatchKind.reorder &&
        cards.any(
          (c) =>
              c.ctype != 0 ||
              c.queue < 0 ||
              (c.queue != 0 && c.originalDeckId == Int64.ZERO),
        )) {
      throw StateError('Expected new cards');
    }
    final deck = dest == null
        ? null
        : core
        ? await _core.getDeck(dest)
        : _storage.decks.getDeck(dest)?.toProto();
    if (move && deck == null) throw StateError('Missing destination');
    if (deck != null && !deck.hasNormal()) throw StateError('Invalid deck');
    check();
    notetypes_proto.ChangeNotetypeRequest? conversion;
    notetypes_proto.ChangeNotetypeInfo? original;
    SqliteFieldConversionSource? fieldSource;
    if (kind == BrowserBatchKind.convert) {
      final types = notes.values.map((n) => n.notetypeId).toSet();
      if (types.length != 1 || types.single.toString() == input) {
        throw IncompatibleNoteTypes();
      }
      if (scopedConversion) {
        final storage = owner as CollectionSqliteStorage;
        if (profile == null) throw StateError('Missing conversion collection.');
        final captured = await collections.withCapturedSqliteCollection(profile, storage, (actual) =>
          actual.captureFieldConversionSource(
            noteIds: local.map((note) => note.id).toList(),
            sourceTypeId: types.single, targetTypeId: Int64.parseInt(input),
            verifyOwner: check,
          ));
        check();
        final byId = {for (final note in captured.notes) note.id: note};
        if (local.any((note) => byId[note.id]?.toProto() != note.toProto())) {
          throw StateError('The selected conversion notes changed.');
        }
        fieldSource = captured;
        original = _fieldMapping(captured.sourceType.notetype, captured.targetType.notetype, captured.schema);
      } else {
        original = core
            ? await _core.getChangeNotetypeInfo(
                oldNotetypeId: types.single,
                newNotetypeId: Int64.parseInt(input),
              )
            : await _localMapping(_storage, local.first, Int64.parseInt(input));
      }
      check();
      final mapping = await choose!(
        notetypes_proto.ChangeNotetypeInfo.fromBuffer(original.writeToBuffer()),
      );
      if (mapping == null) {
        return (cards: 0, notes: 0, sample: '', apply: () async {});
      }
      if (!validMapping(
            mapping.newFields,
            original.oldFieldNames.length,
            original.newFieldNames.length,
          ) ||
          mapping.newFields.isEmpty ||
          mapping.newFields.first < 0 ||
          !validMapping(
            mapping.newTemplates,
            original.oldTemplateNames.length,
            original.input.isCloze ? 0 : original.newTemplateNames.length,
          )) {
        throw StateError('Invalid mapping');
      }
      conversion = notetypes_proto.ChangeNotetypeRequest.fromBuffer(
        original.input.writeToBuffer(),
      );
      conversion.newFields
        ..clear()
        ..addAll(mapping.newFields);
      conversion.newTemplates
        ..clear()
        ..addAll(mapping.newTemplates);
      conversion.noteIds
        ..clear()
        ..addAll(notes.keys);
    }
    final localSchedule =
        !core &&
        (kind == BrowserBatchKind.grade || kind == BrowserBatchKind.due);
    final localChange =
        !core &&
        (move ||
            kind == BrowserBatchKind.reset ||
            kind == BrowserBatchKind.reorder);
    final snapshots = localSchedule || localChange
        ? cards.map(models.Card.fromProto).toList()
        : <models.Card>[];
    final today = localSchedule ? _storage.timingTodayForNow().daysElapsed : 0;
    if ((localSchedule || localChange) &&
        (!(switch (kind) {
              BrowserBatchKind.grade => snapshots.every(
                _storage.supportsManualGrade,
              ),
              BrowserBatchKind.move => snapshots.every(
                _storage.supportsBatchMove,
              ),
              BrowserBatchKind.reset => snapshots.every(
                _storage.supportsBatchReset,
              ),
              BrowserBatchKind.reorder => snapshots.every(
                _storage.supportsBatchReorder,
              ),
              _ => snapshots.every(_storage.supportsManualDue),
            }) ||
            (kind == BrowserBatchKind.grade &&
                !_storage.supportsSelectedGrade(snapshots)))) {
      throw UnsupportedError(
        'Manual scheduling requires Core for this selection',
      );
    }
    final isTag =
        kind == BrowserBatchKind.addTag || kind == BrowserBatchKind.removeTag;
    final normalizedTag = isTag
        ? models.normalizeNoteField(input, normalizeText: true)
        : '';
    final tag = isTag ? _coreTagKeys([normalizedTag]).single : '';
    // Core preserves first occurrence order and positions siblings together.
    final reposition = kind == BrowserBatchKind.reorder;
    final positions = <Int64, int>{};
    final moving = cards
        .where(
          (c) => reposition
              ? (c.originalDeckId == Int64.ZERO ? c.due : c.originalDue) !=
                    positions.putIfAbsent(
                      c.noteId,
                      () => number! + positions.length,
                    )
              : c.deckId != dest,
        )
        .toList();
    final movingNotes = moving.map((c) => c.noteId).toSet();
    final matched = notes.values
        .where(
          (note) => switch (kind) {
            BrowserBatchKind.reorder ||
            BrowserBatchKind.move => movingNotes.contains(note.id),
            BrowserBatchKind.addTag => !_coreTagKeys(note.tags).contains(tag),
            BrowserBatchKind.removeTag => _coreTagKeys(
              note.tags,
            ).any((t) => t == tag || t.startsWith('$tag::')),
            BrowserBatchKind.replace => note.fields.any(
              (f) => f.contains(input),
            ),
            _ => true,
          },
        )
        .map((n) => n.id)
        .toSet();
    Future<Set<Int64>> siblings(CoreCollectionServices? service) async {
      final result = <Int64>{};
      for (final nid in matched) {
        check();
        if (service == null) {
          result.addAll((await _storage.allCardsOfNote(nid)).map((c) => c.id));
        } else {
          result.addAll((await service.cardsOfNote(nid)).cids);
        }
      }
      check();
      return result;
    }

    final related =
        isTag || replace || (!core && kind == BrowserBatchKind.convert)
        ? await siblings(core ? _core : null)
        : null;
    final affected =
        related?.length ??
        (move || reposition
            ? moving.length
            : cards.where((c) => matched.contains(c.noteId)).length);
    var sample = '';
    if (replace && matched.isNotEmpty) {
      final field = notes[matched.first]!.fields.firstWhere(
        (v) => v.contains(input),
      );
      final start = max(0, field.indexOf(input) - 24);
      sample = field.substring(start, min(field.length, start + 100));
    }
    var used = false;
    return (
      cards: affected,
      notes: matched.length,
      sample: sample,
      apply: () async {
        if (used || matched.isEmpty) throw StateError('No pending changes');
        used = true;
        if (!listEquals(ids, await resolve())) {
          throw StateError('Selection changed');
        }
        if (kind == BrowserBatchKind.exportNotes) {
          for (final card in cards) {
            check();
            final live = core
                ? await _core.getCard(card.id)
                : (await _storage.getCard(card.id))?.toProto();
            if (live != card) throw StateError('Card changed');
          }
          for (final note in notes.values) {
            check();
            final live = core
                ? await _core.getNote(note.id)
                : (await _storage.getNote(note.id))!.toProto();
            if (live != note) throw StateError('Note changed');
          }
          check();
          final data = utf8.encode(
            jsonEncode([
              for (final n in notes.values)
                {
                  'id': n.id.toString(),
                  'guid': n.guid,
                  'noteTypeId': n.notetypeId.toString(),
                  'fields': n.fields,
                  'tags': n.tags,
                },
            ]),
          );
          await const PlatformTextExportDelivery().save(
            TextExportArtifact(
              fileName: 'notes.json',
              bytes: data,
              mimeType: 'application/json',
            ),
          );
          return;
        }
        if (localChange) {
          final storage = _storage;
          _lastBulkActionChanged = await storage.changeSelectedCards(
            snapshots,
            destination: dest,
            start: reposition ? number : null,
            reset: kind == BrowserBatchKind.reset,
            validateSelection: () async {
              if (!listEquals(ids, await resolve()) ||
                  (dest != null &&
                      storage.decks.getDeck(dest)?.toProto() != deck)) {
                throw StateError('Selection or destination changed');
              }
            },
          );
          return;
        }
        if (localSchedule) {
          final schedule = kind == BrowserBatchKind.grade
              ? _storage.gradeSelectedNow
              : _storage.setSelectedDueDays;
          _lastBulkActionChanged = await schedule(
            snapshots,
            number!,
            today,
            validateSelection: () async {
              if (!listEquals(ids, await resolve())) {
                throw StateError('Selection changed');
              }
            },
          );
          return;
        }
        if (!core) {
          if (!setEquals(related, await siblings(null))) {
            throw StateError('Note cards changed');
          }
          if (isTag) {
            _lastBulkActionChanged = await _storage.changeSelectedNoteTags(
              local.where((n) => matched.contains(n.id)).toList(),
              {for (final c in cards) c.id: c.noteId},
              kind == BrowserBatchKind.removeTag ? tag : normalizedTag,
              remove: kind == BrowserBatchKind.removeTag,
            );
            return;
          }
          if (kind == BrowserBatchKind.convert) {
            final mapping = conversion!;
            final captured = fieldSource;
            if (scopedConversion) {
              if (captured == null || profile == null) {
                throw StateError('The original conversion receipt is missing.');
              }
              final storage = owner as CollectionSqliteStorage;
              await collections.withCapturedSqliteCollection(profile, storage, (actual) async {
                check();
                await actual.convertEditorNotes(
                  expected: local, expectedCards: cards.map(models.Card.fromProto).toList(),
                  schema: mapping.currentSchema, targetId: mapping.newNotetypeId,
                  fieldMap: mapping.newFields, templateMap: mapping.newTemplates,
                  fieldSource: captured, verifyFieldOwner: check,
                );
                check();
              });
            } else {
              await _storage.convertEditorNotes(
                expected: local,
                expectedCards: cards.map(models.Card.fromProto).toList(),
                schema: mapping.currentSchema, targetId: mapping.newNotetypeId,
                fieldMap: mapping.newFields, templateMap: mapping.newTemplates,
              );
            }
            _lastBulkActionChanged = true;
            return;
          }
          _lastBulkActionChanged = await _storage.replaceSelectedText(
            local.where((n) => matched.contains(n.id)).toList(),
            {for (final c in cards) c.id: c.noteId},
            mode == BrowserColumnMode.notes,
            input,
            replacement,
          );
          return;
        }
        await collections.withCoreCollection((backend, _) async {
          check();
          if (!identical(owner, backend)) {
            throw StateError('Collection changed');
          }
          final service = _coreServicesFor(backend);
          if (related != null && !setEquals(related, await siblings(service))) {
            throw StateError('Note cards changed');
          }
          if (mode == BrowserColumnMode.notes) {
            final locked = <Int64>{};
            for (final id in notes.keys) {
              locked.addAll((await service.cardsOfNote(id)).cids);
            }
            if (!setEquals(locked, ids.toSet())) {
              throw StateError('Note cards changed');
            }
          }
          for (final card in cards) {
            check();
            if (await service.getCard(card.id) != card) {
              throw StateError('Card changed');
            }
          }
          for (final note in notes.values) {
            check();
            if (await service.getNote(note.id) != note) {
              throw StateError('Note changed');
            }
          }
          check();
          switch (kind) {
            case BrowserBatchKind.convert:
              final request = conversion!;
              if (await service.getChangeNotetypeInfo(
                    oldNotetypeId: request.oldNotetypeId,
                    newNotetypeId: request.newNotetypeId,
                  ) !=
                  original) {
                throw StateError('Schema changed');
              }
              check();
              await service.changeNotetype(request);
              _lastBulkActionChanged = true;
            case BrowserBatchKind.exportNotes:
              throw StateError('Unexpected mutation');
            case BrowserBatchKind.reset:
              await service.resetCards(
                scheduler_proto.ScheduleCardsAsNewRequest(
                  cardIds: ids,
                  log: true,
                  restorePosition: true,
                  resetCounts: true,
                  context:
                      scheduler_proto.ScheduleCardsAsNewRequest_Context.BROWSER,
                ),
              );
              _lastBulkActionChanged = true;
            case BrowserBatchKind.reorder:
              _lastBulkActionChanged =
                  (await service.reorderCards(
                    scheduler_proto.SortCardsRequest(
                      cardIds: ids,
                      startingFrom: number!,
                      stepSize: 1,
                      randomize: false,
                      shiftExisting: false,
                    ),
                  )).count >
                  0;
            case BrowserBatchKind.move:
              if (await service.getDeck(dest!) != deck) {
                throw StateError('Deck changed');
              }
              check();
              _lastBulkActionChanged =
                  (await service.setCardsDeck(
                    cards_proto.SetDeckRequest(
                      cardIds: moving.map((c) => c.id),
                      deckId: dest,
                    ),
                  )).count >
                  0;
            case BrowserBatchKind.addTag:
            case BrowserBatchKind.removeTag:
              _lastBulkActionChanged =
                  (await service.changeTags(
                    matched,
                    normalizedTag,
                    remove: kind == BrowserBatchKind.removeTag,
                  )).count >
                  0;
            case BrowserBatchKind.replace:
              final result = await service.replaceSelectedText(
                search_proto.FindAndReplaceRequest(
                  nids: matched,
                  search: input,
                  replacement: replacement,
                  regex: false,
                  matchCase: true,
                ),
              );
              _lastBulkActionChanged = result.count > 0;
            case BrowserBatchKind.grade:
              await service.gradeSelectedNow(
                scheduler_proto.GradeNowRequest(
                  cardIds: ids,
                  rating: scheduler_proto.CardAnswer_Rating.values[number!],
                ),
              );
              _lastBulkActionChanged = true;
            case BrowserBatchKind.due:
              await service.setSelectedDueDate(
                scheduler_proto.SetDueDateRequest(
                  cardIds: ids,
                  days: number!.toString(),
                ),
              );
              _lastBulkActionChanged = true;
          }
        }, exclusive: true);
        if (_lastBulkActionChanged) await _recordCoreCollectionMutation();
      },
    );
  }

  @override
  Future<void> performBulkMarkAction(List<BrowserRowId> selectedRows) async {
    if (collections.coreOwnsCollection) {
      if (selectedRows.isEmpty) return;
      final cardIds = await _selectedCoreCardIds(selectedRows);
      if (cardIds.isEmpty) return;
      final noteIds = <Int64>{};
      for (final cardId in cardIds) {
        noteIds.add((await _core.getCard(cardId)).noteId);
      }
      final notes = <notes_proto.Note>[];
      for (final noteId in noteIds) {
        notes.add(await _core.getNote(noteId));
      }
      final wantMark = !notes.every(
        (note) => note.tags.any((tag) => tag.toLowerCase() == 'marked'),
      );
      var changed = false;
      for (final note in notes) {
        final wasMarked = note.tags.any((tag) => tag.toLowerCase() == 'marked');
        if (wasMarked == wantMark) continue;
        note.tags.removeWhere((tag) => tag.toLowerCase() == 'marked');
        if (wantMark) note.tags.add('marked');
        await _core.updateNote(note);
        changed = true;
      }
      _lastBulkActionChanged = changed;
      if (changed) await _recordCoreCollectionMutation();
      return;
    }
    final storage = _storage;
    if (selectedRows.isEmpty) return;
    late List<models.Note> before;
    late List<models.Note> after;
    late Int64 mtimeBefore;
    late Int64 mtimeAfter;
    await storage.runUndoableCollectionOperation(
      operation: CollectionUndoOperation.custom,
      label: 'Toggle Mark',
      prepare: () async {
        final cardIds = await _selectedCardIds(storage, selectedRows);
        if (cardIds.isEmpty) return false;
        final cards = await storage.getCardsByIds(cardIds);
        if (cards.length != cardIds.length) {
          throw StateError('A selected browser card no longer exists.');
        }
        final noteIds = cards.map((card) => card.noteId).toSet().toList();
        before = await storage.getNotesByIds(noteIds);
        if (before.length != noteIds.length) {
          throw StateError('A selected browser note no longer exists.');
        }
        final wantMark = !before.every(
          (note) => note.tags.any((tag) => tag.toLowerCase() == 'marked'),
        );
        final now = DateTime.now().toUtc().millisecondsSinceEpoch;
        after = before
            .map((note) {
              final updated = copyNote(note);
              updated.tags.removeWhere((tag) => tag.toLowerCase() == 'marked');
              if (wantMark) updated.tags.add('marked');
              updated.markModified(-1, mtimeSecs: now ~/ 1000);
              return updated;
            })
            .toList(growable: false);
        mtimeBefore = storage.collectionModifiedAt;
        mtimeAfter = Int64(now);
        return true;
      },
      apply: () async {
        for (final note in after) {
          await storage.updateNote(note);
        }
        await storage.updateCollectionModifiedAt(mtimeAfter);
      },
      undo: () async {
        for (final note in before) {
          await storage.updateNote(note);
        }
        storage.restoreCollectionModifiedAt(mtimeBefore);
      },
      redo: () async {
        for (final note in after) {
          await storage.updateNote(note);
        }
        storage.restoreCollectionModifiedAt(mtimeAfter);
      },
    );
  }

  @override
  Future<void> performBulkFlagAction(
    List<BrowserRowId> selectedRows,
    PreviewerFlag flag,
  ) async {
    if (collections.coreOwnsCollection) {
      if (selectedRows.isEmpty) return;
      final cardIds = await _selectedCoreCardIds(selectedRows);
      var changed = false;
      for (final cardId in cardIds) {
        final card = await _core.getCard(cardId);
        if (card.flags == flag.code) continue;
        card.flags = flag.code;
        await _core.updateCard(card);
        changed = true;
      }
      _lastBulkActionChanged = changed;
      if (changed) await _recordCoreCollectionMutation();
      return;
    }
    final storage = _storage;
    if (selectedRows.isEmpty) return;
    late List<models.Card> before;
    late List<models.Card> after;
    late Int64 mtimeBefore;
    late Int64 mtimeAfter;
    await storage.runUndoableCollectionOperation(
      operation: CollectionUndoOperation.custom,
      label: 'Set Card Flag',
      prepare: () async {
        final cardIds = await _selectedCardIds(storage, selectedRows);
        if (cardIds.isEmpty) return false;
        before = await storage.getCardsByIds(cardIds);
        if (before.length != cardIds.length) {
          throw StateError('A selected browser card no longer exists.');
        }
        final now = DateTime.now().toUtc().millisecondsSinceEpoch;
        after = before
            .where((card) => card.flags != flag.code)
            .map(
              (card) => models.Card.fromProto(
                card.toProto()
                  ..flags = flag.code
                  ..usn = -1
                  ..mtimeSecs = Int64(now ~/ 1000),
              ),
            )
            .toList(growable: false);
        if (after.isEmpty) return false;
        mtimeBefore = storage.collectionModifiedAt;
        mtimeAfter = Int64(now);
        return true;
      },
      apply: () async {
        for (final card in after) {
          await storage.updateCard(card);
        }
        await storage.updateCollectionModifiedAt(mtimeAfter);
      },
      undo: () async {
        final changedIds = after.map((card) => card.id).toSet();
        for (final card in before.where(
          (card) => changedIds.contains(card.id),
        )) {
          await storage.updateCard(card);
        }
        storage.restoreCollectionModifiedAt(mtimeBefore);
      },
      redo: () async {
        for (final card in after) {
          await storage.updateCard(card);
        }
        storage.restoreCollectionModifiedAt(mtimeAfter);
      },
    );
  }

  @override
  Future<(int, Uint8List, int)> loadMaskImage(
    Int64 mid,
    Int64? nid,
    int imageIndex,
    List<String> fields,
  ) async {
    if (!collections.coreOwnsCollection) {
      final storage = _storage;
      final type = (await storage.getNotetypesByIds([models.NotetypeId(mid)]))
          .single;
      final occlusions = _ioField(
        type,
        notetypes_proto.ImageOcclusionField.IMAGE_OCCLUSION_FIELD_OCCLUSIONS,
      );
      if (!type.isImageOcclusion ||
          occlusions == null ||
          occlusions >= fields.length ||
          imageIndex != _imageIndex(type) ||
          imageIndex >= fields.length) {
        throw const FormatException();
      }
      final markup = fields[imageIndex];
      final name = imageFilenameFromNoteEditorField(markup);
      if (markup != noteEditorImageMarkup(name)) throw const FormatException();
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in (await storage.readMedia(name))!) {
        if (bytes.length + chunk.length > 20 * 1024 * 1024) {
          throw const FormatException();
        }
        bytes.add(chunk);
      }
      var floor = 0;
      if (nid != null) {
        for (final card in await storage.allCardsOfNote(nid)) {
          floor = max(floor, card.templateIdx + 1);
        }
      }
      return (occlusions, bytes.takeBytes(), floor);
    }
    final io = (await _core.getImageOcclusionFields(mid)).fields;
    if (imageIndex != io.image ||
        io.occlusions == imageIndex ||
        io.occlusions >= fields.length) {
      throw const FormatException();
    }
    final markup = fields[imageIndex];
    final filename = imageFilenameFromNoteEditorField(markup);
    if (markup != noteEditorImageMarkup(filename)) {
      throw const FormatException();
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in (await collections.readCoreMedia(filename))!) {
      bytes.add(chunk);
    }
    // Core may keep empty cloze cards after deletion. Do not reuse their history.
    var floor = 0;
    if (nid != null) {
      for (final id in (await _core.cardsOfNote(nid)).cids) {
        final n = (await _core.getCard(id)).templateIdx + 1;
        if (n > floor) floor = n;
      }
    }
    return (io.occlusions, bytes.takeBytes(), floor);
  }

  @override
  Future<Stream<List<int>>?> readPreviewMedia(String filename) =>
      collections.coreOwnsCollection
      ? collections.readCoreMedia(filename)
      : _storage.readMedia(filename);

  @override
  Future<Int64> resolveNoteIdForPreviewCard(BigInt cardId) async {
    if (collections.coreOwnsCollection) {
      final card = await _core.getCard(Int64.parseInt(cardId.toString()));
      return (await _core.getNote(card.noteId)).id;
    }
    final card = await _storage.getCard(Int64.parseInt(cardId.toString()));
    if (card == null || await _storage.getNote(card.noteId) == null) {
      throw StateError('The preview card no longer has a note.');
    }
    return card.noteId;
  }

  @override
  Future<void> edit(BrowserRowId rowId) async {
    // The shared Card Browser screen owns Flutter navigation and opens
    // NoteEditorScreen through CardBrowserNoteEditorController. Keep this
    // controller action safe for direct callers by resolving the selected row
    // against the active collection instead of exposing a stale placeholder.
    await resolveNoteIdForRow(rowId);
  }

  @override
  Future<Int64> resolveNoteIdForRow(BrowserRowId rowId) async {
    final resolvedRowId = Int64.parseInt(rowId.bigValue.toString());
    if (collections.coreOwnsCollection) {
      final noteId = switch (_mode) {
        BrowserColumnMode.notes => resolvedRowId,
        BrowserColumnMode.cards => (await _core.getCard(resolvedRowId)).noteId,
      };
      final note = await _core.getNote(noteId);
      return note.id;
    }
    final storage = _storage;
    final noteId = switch (_mode) {
      BrowserColumnMode.notes => resolvedRowId,
      BrowserColumnMode.cards => (await storage.getCard(resolvedRowId))?.noteId,
    };
    if (noteId == null || await storage.getNote(noteId) == null) {
      throw StateError('The selected browser row no longer has a note.');
    }

    final noteCardIds = _mode == BrowserColumnMode.notes
        ? (await storage.allCardIdsOfNoteInTemplateOrder(noteId))
              .map((id) => BigInt.parse(id.toString()))
              .toList(growable: false)
        : const <BigInt>[];
    final cardIds = browserEditorCardIdsBigInt(
      resolvedRowCardId: _mode == BrowserColumnMode.cards
          ? BigInt.parse(resolvedRowId.toString())
          : (noteCardIds.isEmpty ? null : noteCardIds.first),
      mode: _mode,
      isInMultiSelectMode: _selectedRows.isNotEmpty,
      noteCardIds: noteCardIds,
      selectedCardIds: _selectedRows
          .map((row) => row.bigValue)
          .toList(growable: false),
    );
    if (cardIds.isEmpty) {
      throw StateError('The selected note has no editable cards.');
    }
    final selectedCard = await storage.getCard(
      Int64.parseInt(cardIds.first.toString()),
    );
    if (selectedCard == null || selectedCard.noteId != noteId) {
      throw StateError('The selected browser row no longer has a note.');
    }
    return noteId;
  }

  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) async {
    final owner = _draftOwner;
    if (collections.coreOwnsCollection) {
      final duplicateCapture = _captureCoreDuplicateCheck();
      final note = await _core.getNote(noteId);
      final notetype = await _core.getNotetype(note.notetypeId);
      final imageFieldIndex = await _imageOcclusionImageFieldIndex(notetype.id);
      final availableTags = await _core.getAllTags();
      final noteTypes = await _core.getNotetypeNames();
      final advisory =
          note.id == noteId &&
              note.notetypeId == notetype.id &&
              note.fields.length == notetype.fields.length
          ? duplicateCapture?.call(notetype)
          : null;
      return NoteEditorContent(
        duplicateProvenance: advisory?.provenance,
        owner: owner,
        labels: notetype.fields.map((field) => field.name).toList(),
        fieldInputLocales: [
          for (final field in notetype.fields)
            noteFieldInputLocale(field.config.other),
        ],
        values: note.fields,
        tags: note.tags,
        availableTags: availableTags.vals,
        notetypeId: note.notetypeId,
        isCloze:
            notetype.config.kind ==
            notetypes_proto.Notetype_Config_Kind.KIND_CLOZE,
        isImageOcclusion: imageFieldIndex != null,
        imageFieldIndex: imageFieldIndex,
        noteTypes: _sortedCoreNoteTypes(
          noteTypes.entries.map(
            (type) => NewNoteEditorNoteType(id: type.id, name: type.name),
          ),
        ),
      );
    }
    final storage = _storage;
    final duplicateCapture = _captureSqliteDuplicateCheck();
    final note = await storage.getNote(noteId);
    if (note == null) throw StateError('Note does not exist.');
    final notetypes = await storage.getNotetypesByIds([
      models.NotetypeId(note.notetypeId),
    ]);
    final notetype = notetypes.where(
      (type) => type.id == models.NotetypeId(note.notetypeId),
    );
    if (notetype.isEmpty) throw StateError('Note type does not exist.');
    final fields = notetype.single.fields;
    return NoteEditorContent(
      owner: owner,
      notetypeId: note.notetypeId,
      noteTypes: _sortedNewNoteTypes(
        await storage.getNotetypesByIds(await storage.getAllNotetypeIds()),
      ),
      isCloze: notetype.single.isCloze,
      isImageOcclusion: notetype.single.isImageOcclusion,
      imageFieldIndex: _imageIndex(notetype.single),
      labels: fields.map((field) => field.name).toList(growable: false),
      fieldInputLocales: [
        for (final field in fields) noteFieldInputLocale(field.config.other),
      ],
      duplicateProvenance: duplicateCapture?.call(notetype.single)?.provenance,
      values: note.fields,
      tags: note.tags,
      availableTags: storage.tags.allTags().map((tag) => tag.name).toList(),
    );
  }


  @override
  bool get requiresOrdinaryNoteSaveReceipt => !collections.coreOwnsCollection;

  @override
  Future<NoteEditorContent> loadOrdinaryNote(Int64 noteId) async {
    if (collections.coreOwnsCollection) return loadNote(noteId);
    final storage = _storage;
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    final duplicateCapture = _captureSqliteDuplicateCheck();
    if (profile == null) throw StateError('The note collection changed.');
    bool currentOwner() =>
        !collections.coreOwnsCollection &&
        collections.openProfileId == profile &&
        identical(collections.storage, storage) &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.sqliteViewEpoch, epoch) &&
        collections.sqliteViewReady &&
        !collections.sqliteViewTransitionPending;
    void verifyOwner() {
      if (!currentOwner()) throw StateError('The note collection changed.');
    }

    verifyOwner();
    return collections.withCapturedSqliteCollection(profile, storage, (owner) async {
      verifyOwner();
      final read = await owner.readOrdinaryNoteEditor(
        noteId, verifyOwner: verifyOwner,
      );
      verifyOwner();
      return _sqliteContentForRead(read, storage, profile, currentOwner,
        duplicateCapture?.call(read.notetype)?.provenance);
    });
  }

  NoteEditorContent _sqliteContentForRead(
    SqliteOrdinaryNoteEditorRead read, CollectionSqliteStorage storage,
    ProfileId profile, bool Function() currentOwner,
    NoteDuplicateProvenance? provenance,
  ) {
    final note = read.note;
    final notetype = read.notetype;
    final source = read.source;
    final receipt = source == null ? null : _SqliteOrdinaryNoteReceipt(
      issuer: this,
      source: source,
      owner: storage,
      profile: profile,
      currentOwner: currentOwner,
    );
    final fieldSource = read.fieldStructure;
    return NoteEditorContent(
      ordinarySave: receipt,
      fieldStructure: fieldSource == null ? null : _SqliteEditorFieldReceipt(
        issuer: this, source: fieldSource, owner: storage, profile: profile,
        currentOwner: currentOwner, noteIdentity: read.noteIdentity,
      ),
      owner: storage,
      notetypeId: note.notetypeId,
      noteTypes: _sortedNewNoteTypes(read.notetypes),
      isCloze: notetype.isCloze,
      isImageOcclusion: notetype.isImageOcclusion,
      imageFieldIndex: _imageIndex(notetype),
      labels: notetype.fields.map((field) => field.name).toList(growable: false),
      fieldInputLocales: [
        for (final field in notetype.fields) noteFieldInputLocale(field.config.other),
      ],
      duplicateProvenance: provenance,
      values: note.fields,
      tags: note.tags,
      availableTags: read.availableTags,
    );
  }

  @override
  Future<NoteEditorDraftConversion> prepareFieldConversion({
    required NoteEditorContent original,
    required Int64 noteId,
    required Int64 target,
    required void Function() verifyRoute,
  }) {
    final originalType = original.notetypeId;
    if (originalType == null) throw StateError('The original note type is missing.');
    final field = _requireFieldReceipt(original.fieldStructure, originalType);
    final identity = field.noteIdentity;
    final originalSave = original.ordinarySave;
    if (identity == null ||
        (!original.isImageOcclusion &&
            (originalSave is! _SqliteOrdinaryNoteReceipt ||
                !identical(originalSave.issuer, this) || originalSave._expired ||
                originalSave.source.note.id != noteId ||
                !originalSave.source.fieldStructure.sameSourceAs(field.source)))) {
      throw UnsupportedError('Reopen a safely readable original note before changing its type.');
    }
    void verify() {
      verifyRoute();
      if (!field.isCurrent) throw StateError('The original fields changed.');
    }
    verify();
    return collections.withCapturedSqliteCollection(field.profile, field.owner, (storage) async {
      final source = await storage.captureFieldConversionSource(
        noteIds: [noteId], sourceTypeId: originalType, targetTypeId: target,
        verifyOwner: verify, originalEditor: identity,
      );
      verify();
      final note = source.notes.single;
      if (!source.sourceType.fieldStructure.sameSourceAs(field.source) ||
          !listEquals(original.values, note.fields) ||
          !listEquals(original.tags, note.tags) ||
          !listEquals(original.labels, source.sourceType.notetype.fields.map((f) => f.name).toList())) {
        throw StateError('The original editor note changed.');
      }
      final info = _fieldMapping(source.sourceType.notetype, source.targetType.notetype, source.schema);
      return NoteEditorDraftConversion(info.deepCopy(),
        _SqlitePreparedFieldConversion(this, field, source, info));
    });
  }

  @override
  Future<NoteEditorContent> convertNoteWithFieldReceipt({
    required NoteEditorDraftConversion prepared,
    required notetypes_proto.ChangeNotetypeRequest mapping,
    required Int64 noteId,
    required Int64 target,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
    NoteEditorDraftMedia? media,
  }) async {
    final receipt = prepared.snapshot;
    final confirmed = mapping.deepCopy();
    if (receipt is! _SqlitePreparedFieldConversion ||
        !identical(receipt.issuer, this) || receipt.consumed ||
        receipt.source.notes.single.id != noteId ||
        receipt.source.targetType.id != target) {
      throw StateError('Invalid or consumed field conversion receipt.');
    }
    final old = receipt.field;
    final info = receipt.info;
    if (confirmed.oldNotetypeId != info.input.oldNotetypeId ||
        confirmed.newNotetypeId != info.input.newNotetypeId ||
        confirmed.currentSchema != info.input.currentSchema ||
        confirmed.isCloze != info.input.isCloze ||
        !validMapping(confirmed.newFields, info.oldFieldNames.length, info.newFieldNames.length) ||
        confirmed.newFields.isEmpty || confirmed.newFields.first < 0 ||
        !validMapping(confirmed.newTemplates, info.oldTemplateNames.length,
          info.input.isCloze ? 0 : info.newTemplateNames.length)) {
      throw StateError('The confirmed conversion mapping changed.');
    }
    void verify() {
      verifyRoute();
      if (!old.isCurrent || !receipt.source.targetType.fieldStructure.isCurrent ||
          (media != null && !identical(media.owner, old.owner))) {
        throw StateError('The original or target fields changed.');
      }
    }
    verify();
    receipt.consumed = true;
    final desiredFields = List<String>.unmodifiable(fields);
    final desiredTags = List<String>.unmodifiable(tags);
    final duplicateCapture = _captureSqliteDuplicateCheck();
    return collections.withCapturedSqliteCollection(old.profile, old.owner, (storage) async {
      verify();
      await storage.convertEditorNote(
        expected: receipt.source.notes.single,
        schema: confirmed.currentSchema, targetId: target,
        fields: desiredFields, tags: desiredTags,
        fieldMap: confirmed.newFields, templateMap: confirmed.newTemplates,
        fieldSource: receipt.source, verifyFieldOwner: verify,
        beforeEditorWrite: () {
          verify();
          if (media != null) _checkNoDraftImagesForConversion(storage, media, desiredFields);
        },
      );
      verify();
      final read = await storage.readOrdinaryNoteEditor(noteId, verifyOwner: verify);
      verify();
      final actual = _sqliteContentForRead(read, old.owner, old.profile, old.currentOwner,
        duplicateCapture?.call(read.notetype)?.provenance);
      final fresh = _requireFieldReceipt(actual.fieldStructure, target);
      if (!fresh.source.sameSourceAs(receipt.source.targetType.fieldStructure) ||
          actual.notetypeId != target) {
        throw StateError('The converted note could not be confirmed.');
      }
      return actual;
    });
  }

  @override
  Future<notetypes_proto.ChangeNotetypeInfo> prepareConversion(
    Int64 noteId,
    Int64 target,
  ) async {
    if (!collections.coreOwnsCollection) {
      final storage = _storage;
      final note = (await storage.getNote(noteId))!;
      if (_conversionSnapshots.length >= 32) {
        _conversionSnapshots.remove(_conversionSnapshots.keys.first);
      }
      _conversionSnapshots[(noteId, target)] = note;
      return _localMapping(storage, note, target);
    }
    final note = await _core.getNote(noteId);
    return _core.getChangeNotetypeInfo(
      oldNotetypeId: note.notetypeId,
      newNotetypeId: target,
    );
  }

  Future<notetypes_proto.ChangeNotetypeInfo> _localMapping(
    CollectionSqliteStorage storage,
    models.Note note,
    Int64 target,
  ) async {
    final schema = storage.editorSchema;
    final old = (await storage.getNotetypesByIds([
      models.NotetypeId(note.notetypeId),
    ])).single;
    final next = (await storage.getNotetypesByIds([models.NotetypeId(target)]))
        .single;
    return _fieldMapping(old, next, schema);
  }

  notetypes_proto.ChangeNotetypeInfo _fieldMapping(
    models.Notetype old, models.Notetype next, Int64 schema,
  ) {
    final cloze = old.isCloze || next.isCloze;
    List<int> match(List<String> from, List<String> to) {
      final indices = to.map(from.indexOf).toList();
      final spare = [
        for (var i = 0; i < from.length; i++)
          if (!indices.contains(i)) i,
      ];
      return [
        for (final i in indices)
          i < 0 && spare.isNotEmpty ? spare.removeAt(0) : i,
      ];
    }

    final a = old.fields.map((e) => e.name).toList(),
        b = next.fields.map((e) => e.name).toList();
    final x = old.templates.map((e) => e.name).toList(),
        y = next.templates.map((e) => e.name).toList();
    return notetypes_proto.ChangeNotetypeInfo(
      oldFieldNames: a,
      newFieldNames: b,
      oldTemplateNames: x,
      newTemplateNames: y,
      oldNotetypeName: old.name,
      input: notetypes_proto.ChangeNotetypeRequest(
        oldNotetypeName: old.name,
        oldNotetypeId: old.id.value,
        newNotetypeId: next.id.value,
        currentSchema: schema,
        isCloze: cloze,
        newFields: match(a, b),
        newTemplates: cloze ? [] : match(x, y),
      ),
    );
  }

  @override
  Future<NoteEditorContent> changeExistingNoteType({
    NoteEditorContent? original,
    required notetypes_proto.ChangeNotetypeRequest mapping,
    required Int64 noteId,
    required Int64 newNotetypeId,
    required List<String> fields,
    required List<String> tags,
  }) async {
    if (!collections.coreOwnsCollection) {
      final storage = _storage;
      final originalReceipt = original?.ordinarySave;
      if (originalReceipt != null &&
          (originalReceipt is! _SqliteOrdinaryNoteReceipt ||
              !identical(originalReceipt.issuer, this) ||
              !originalReceipt.currentOwner())) {
        throw StateError('The original note collection changed.');
      }
      final note = _conversionSnapshots.remove((noteId, newNotetypeId));
      if (note == null ||
          (original != null &&
              (original.notetypeId != note.notetypeId ||
                  !listEquals(original.values, note.fields) ||
                  !listEquals(original.tags, note.tags))) ||
          mapping.newNotetypeId != newNotetypeId ||
          mapping.oldNotetypeId != note.notetypeId) {
        throw StateError('Invalid note type mapping');
      }
      await storage.convertEditorNote(
        expected: note,
        schema: mapping.currentSchema,
        targetId: newNotetypeId,
        fields: fields,
        tags: tags,
        fieldMap: mapping.newFields,
        templateMap: mapping.newTemplates,
      );
      if (originalReceipt is _SqliteOrdinaryNoteReceipt) {
        if (!originalReceipt.currentOwner()) {
          throw StateError('The original note collection changed.');
        }
        return loadOrdinaryNote(noteId);
      }
      return loadNote(noteId);
    }
    final note = await _core.getNote(noteId);
    final info = await prepareConversion(noteId, newNotetypeId);
    if (mapping.oldNotetypeId != note.notetypeId ||
        mapping.newNotetypeId != newNotetypeId ||
        mapping.currentSchema != info.input.currentSchema ||
        !validMapping(
          mapping.newFields,
          info.oldFieldNames.length,
          info.newFieldNames.length,
        ) ||
        mapping.newFields.isEmpty ||
        mapping.newFields.first < 0 ||
        !validMapping(
          mapping.newTemplates,
          info.oldTemplateNames.length,
          info.input.isCloze ? 0 : info.newTemplateNames.length,
        )) {
      throw StateError('Invalid or stale note type mapping');
    }
    final request = info.input;
    request.newFields
      ..clear()
      ..addAll(mapping.newFields);
    request.newTemplates
      ..clear()
      ..addAll(mapping.newTemplates);
    await saveNote(noteId, fields, tags);
    request.noteIds.add(noteId);
    await _core.changeNotetype(request);
    _coreCanUndoNoteUpdate = false;
    return loadNote(noteId);
  }

  @override
  Future<NoteEditorDraftConversion> prepareDraftMediaConversion({
    required NoteEditorDraftMedia media,
    required NoteEditorContent original,
    required Int64 noteId,
    required Int64 target,
    required bool Function() isCurrent,
  }) => _withDraftMediaOwner(media, (storage) async {
    _checkDraftMediaRoute(isCurrent);
    if (!identical(original.owner, storage)) {
      throw StateError('Draft collection changed');
    }
    final note = await storage.getNote(noteId);
    if (note == null ||
        note.notetypeId != original.notetypeId ||
        !listEquals(note.fields, original.values) ||
        !listEquals(note.tags, original.tags)) {
      throw StateError('The original editor note changed.');
    }
    final info = await _localMapping(storage, note, target);
    _checkDraftMediaRoute(isCurrent);
    if (!listEquals(original.labels, info.oldFieldNames)) {
      throw StateError('The original editor note field order changed.');
    }
    return NoteEditorDraftConversion(info, (
      storage: storage,
      note: note,
      target: target,
    ));
  });

  @override
  Future<NoteEditorContent> convertDraftMediaNote({
    required NoteEditorDraftMedia media,
    required NoteEditorDraftConversion prepared,
    required notetypes_proto.ChangeNotetypeRequest mapping,
    required Int64 noteId,
    required Int64 target,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  }) => _withDraftMediaOwner(media, (storage) async {
    _checkDraftMediaRoute(isCurrent);
    final snapshot = prepared.snapshot;
    if (snapshot
            is! ({
              CollectionSqliteStorage storage,
              models.Note note,
              Int64 target,
            }) ||
        !identical(snapshot.storage, storage) ||
        snapshot.note.id != noteId ||
        snapshot.target != target ||
        mapping.oldNotetypeId != snapshot.note.notetypeId ||
        mapping.newNotetypeId != target ||
        mapping.currentSchema != prepared.info.input.currentSchema) {
      throw StateError('Invalid or stale note type mapping.');
    }
    await storage.convertEditorNote(
      expected: snapshot.note,
      schema: mapping.currentSchema,
      targetId: target,
      fields: fields,
      tags: tags,
      fieldMap: mapping.newFields,
      templateMap: mapping.newTemplates,
      beforeEditorWrite: () {
        _checkDraftMediaRoute(isCurrent);
        _checkNoDraftImagesForConversion(storage, media, fields);
      },
    );
    return loadNote(noteId);
  });

  @override
  bool get canChangeExistingNoteType =>
      collections.coreOwnsCollection || collections.storage != null;

  @override
  bool get canManageNoteTypes => collections.coreOwnsCollection;

  @override
  bool get canInsertImages =>
      collections.coreOwnsCollection ||
      collections.storage?.canWriteMedia == true;

  @override
  Future<String> addImageWithFieldReceipt({
    required NoteEditorContent content,
    required PickedNoteImage image,
    required void Function() verifyRoute,
  }) async {
    final typeId = content.notetypeId;
    if (typeId == null || content.isImageOcclusion) {
      throw StateError('Invalid ordinary editor media source.');
    }
    final receipt = _requireFieldReceipt(content.fieldStructure, typeId);
    void verify() {
      verifyRoute();
      if (!receipt.isCurrent) throw StateError('The media field identity changed.');
    }
    verify();
    final pending = _immediateImageReceipts[receipt];
    if (pending != null) throw pending;
    try {
      return await collections.withCapturedSqliteCollection(receipt.profile, receipt.owner, (owner) async {
        verify();
        final filename = await owner.addEditorImage(
        validateNoteEditorMediaBasename(image.name), image.bytes,
        fieldAdmission: SqliteEditorFieldAdmission(sources: [receipt.source], verifyOwner: verify),
        fieldTypeId: typeId,
        );
        _immediateImageReceipts[receipt] = NoteEditorImmediateMediaUnconfirmed(filename, true);
        verify();
        return filename;
      });
    } on SqliteEditorImageUnconfirmed catch (error) {
      final pending = NoteEditorImmediateMediaUnconfirmed(error.filename, error.publishedKnown);
      _immediateImageReceipts[receipt] = pending;
      throw pending;
    } catch (_) {
      final pending = _immediateImageReceipts[receipt];
      if (pending != null) throw pending;
      rethrow;
    }
  }

  @override
  void acknowledgeImmediateImage({
    required NoteEditorContent content,
    required String filename,
    required void Function() verifyRoute,
  }) {
    final typeId = content.notetypeId;
    if (typeId == null) throw StateError('The original media type is missing.');
    final receipt = _requireFieldReceipt(content.fieldStructure, typeId);
    verifyRoute();
    final pending = _immediateImageReceipts[receipt];
    if (pending == null || pending.filename != filename || !pending.publishedKnown) {
      throw StateError('The immediate image receipt is not confirmed.');
    }
    _immediateImageReceipts[receipt] = null;
  }

  @override
  Future<String> addImage(
    PickedNoteImage image, {
    bool retainForImageOcclusion = false,
  }) async {
    if (!collections.coreOwnsCollection) {
      return _storage.addEditorImage(
        validateNoteEditorMediaBasename(image.name),
        image.bytes,
      );
    }
    validateNoteEditorMediaBasename(image.name);
    final filename = await collections.withCoreCollection((backend, _) async {
      final result = await _coreServicesFor(backend).addMediaFile(
        media_proto.AddMediaFileRequest(
          desiredName: image.name,
          data: image.bytes,
        ),
      );
      return validateNoteEditorMediaBasename(result.val);
    });
    return filename;
  }

  @override
  void discardImage(String filename) {}

  @override
  bool canStageNoteEditorMedia(Object? owner) =>
      !collections.coreOwnsCollection &&
      owner is CollectionSqliteStorage &&
      identical(owner, collections.storage) &&
      owner.canPublishEditorMedia;

  Future<T> _withDraftMediaOwner<T>(
    NoteEditorDraftMedia media,
    Future<T> Function(CollectionSqliteStorage storage) operation,
  ) {
    final storage = media.owner;
    final profile = collections.openProfileId;
    if (profile == null ||
        storage is! CollectionSqliteStorage ||
        !canStageNoteEditorMedia(storage)) {
      throw StateError('Draft collection changed');
    }
    return collections.withCapturedSqliteCollection(
      profile,
      storage,
      operation,
    );
  }

  @override
  Future<String> suggestNoteEditorDraftImage(
    NoteEditorDraftMedia media,
    PickedNoteImage image,
  ) => _withDraftMediaOwner(
    media,
    (storage) => storage.suggestEditorImageName(
      validateNoteEditorMediaBasename(image.name),
      image.bytes,
      draftNames: media.images.keys,
    ),
  );

  void _checkDraftMediaRoute(bool Function() isCurrent) {
    if (!isCurrent()) throw StateError('The note editor changed.');
  }

  Future<void> _publishReferencedDraftImages(
    CollectionSqliteStorage storage,
    NoteEditorDraftMedia media,
    List<String> fields,
    bool Function() isCurrent, {
    required bool normalizeText,
  }) async {
    final referenced = noteEditorDraftImageReferences(
      fields,
      normalizeText: normalizeText,
    );
    final batch = <String, List<int>>{};
    final prior = <NoteEditorDraftImage>[];
    String? expectedVersion;
    for (final filename in referenced) {
      final image = media.images[filename];
      if (image == null) continue;
      switch (image.publication) {
        case NoteEditorDraftImagePublication.staged:
          batch[filename] = image.bytes;
        case NoteEditorDraftImagePublication.published:
          final version = image.publicationVersion;
          if (version == null ||
              (expectedVersion != null && expectedVersion != version)) {
            throw const NoteEditorDraftMediaException(
              NoteEditorDraftMediaError.mediaGenerationChanged,
            );
          }
          expectedVersion = version;
          prior.add(image);
        case NoteEditorDraftImagePublication.unknown:
          throw const NoteEditorDraftMediaException(
            NoteEditorDraftMediaError.publicationUnknown,
          );
      }
    }
    _checkDraftMediaRoute(isCurrent);
    if (batch.isEmpty && expectedVersion == null) return;
    for (final name in batch.keys) {
      media.images[name]!.publication = NoteEditorDraftImagePublication.unknown;
    }
    final CollectionEditorMediaPublicationResult result;
    try {
      result = await storage.publishEditorMediaIfAbsent(
        batch,
        expectedVersion: expectedVersion,
      );
    } on CollectionEditorMediaPublicationNotStarted {
      for (final name in batch.keys) {
        media.images[name]!.publication =
            NoteEditorDraftImagePublication.staged;
      }
      throw const NoteEditorDraftMediaException(
        NoteEditorDraftMediaError.publicationNotStarted,
      );
    } catch (_) {
      // Never infer ownership or success from bytes after this error.
      throw const NoteEditorDraftMediaException(
        NoteEditorDraftMediaError.publicationUnknown,
      );
    }
    if (result.outcome != CollectionEditorMediaPublication.published) {
      for (final name in batch.keys) {
        media.images[name]!.publication =
            NoteEditorDraftImagePublication.staged;
      }
      throw NoteEditorDraftMediaException(
        result.outcome == CollectionEditorMediaPublication.changed
            ? NoteEditorDraftMediaError.mediaGenerationChanged
            : NoteEditorDraftMediaError.nameTaken,
      );
    }
    final version = result.version;
    if (version == null) {
      throw const NoteEditorDraftMediaException(
        NoteEditorDraftMediaError.publicationUnknown,
      );
    }
    for (final image in prior) {
      image.publicationVersion = version;
    }
    for (final name in batch.keys) {
      final image = media.images[name]!;
      image.publication = NoteEditorDraftImagePublication.published;
      image.publicationVersion = version;
    }
    _checkDraftMediaRoute(isCurrent);
  }

  EditorMediaBeforeNoteWrite _prepareDraftMedia({
    required CollectionSqliteStorage storage,
    required NoteEditorDraftMedia media,
    required Int64 expectedType,
    required List<String> expectedLabels,
    required List<String> fields,
    required bool Function() isCurrent,
    bool validateNew = false,
  }) => (type, labels, normalizeText) async {
    _checkDraftMediaRoute(isCurrent);
    if (type != expectedType ||
        labels.length != fields.length ||
        !listEquals(labels, expectedLabels)) {
      throw StateError('The draft note type or field order changed.');
    }
    if (validateNew) {
      final check = await _validateSqliteNewNote(storage, type, fields);
      if (check is NoteFieldsCheckFailure) {
        throw UnsupportedError(
          check.localizedMessage ?? _l10n.noteEditorValidationError,
        );
      }
    }
    _checkDraftMediaRoute(isCurrent);
    await _publishReferencedDraftImages(
      storage,
      media,
      fields,
      isCurrent,
      normalizeText: normalizeText,
    );
    _checkDraftMediaRoute(isCurrent);
  };

  @override
  Future<NewNoteEditorDraft> changeNewNoteTypeWithDraftMedia({
    required NewNoteEditorDraft draft,
    required NoteEditorDraftMedia media,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  }) => _withDraftMediaOwner(media, (storage) async {
    _checkDraftMediaRoute(isCurrent);
    final note = draft.note;
    if (!identical(draft.owner, media.owner) ||
        note == null ||
        note.id != Int64.ZERO) {
      throw StateError('The editor draft changed.');
    }
    return _changeSqliteNewNoteType(
      storage: storage,
      owner: media.owner,
      draft: draft,
      notetypeId: notetypeId,
      fields: fields,
      tags: tags,
      beforeEditorDefaults: () {
        _checkDraftMediaRoute(isCurrent);
        _checkNoDraftImagesForConversion(storage, media, fields);
      },
    );
  });

  void _checkNoDraftImagesForConversion(
    CollectionSqliteStorage storage,
    NoteEditorDraftMedia media,
    List<String> fields,
  ) {
    final refs = noteEditorDraftImageReferences(
      fields,
      normalizeText: storage.editorNormalizesNoteText,
    );
    if (refs.any(media.images.containsKey)) {
      throw StateError('Resolve the editor draft images before changing type.');
    }
  }

  @override
  Future<int> saveNewNoteWithDraftMedia({
    required NewNoteEditorDraft draft,
    required NoteEditorDraftMedia media,
    required List<String> fieldLabels,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  }) => _withDraftMediaOwner(media, (storage) async {
    _checkDraftMediaRoute(isCurrent);
    final desiredFields = List<String>.unmodifiable(fields);
    final desiredTags = List<String>.unmodifiable(tags);
    final fieldReceipt = draft.content.fieldStructure == null ? null :
        _requireFieldReceipt(draft.content.fieldStructure, draft.notetypeId);
    void verify() {
      _checkDraftMediaRoute(isCurrent);
      if (fieldReceipt != null &&
          (!fieldReceipt.isCurrent || !identical(fieldReceipt.owner, storage))) {
        throw StateError('The draft note fields changed.');
      }
    }
    verify();
    final note = draft.note;
    if (!identical(draft.owner, media.owner) ||
        note == null ||
        note.notetypeId != draft.notetypeId ||
        draft.deckId == Int64.ZERO ||
        storage.decks.getDeck(draft.deckId)?.configId == null) {
      throw StateError('The draft note or destination changed.');
    }
    if (note.id != Int64.ZERO) {
      // A post-commit failure must never reissue Add for this note.
      if (fieldReceipt != null) {
        return _recoverFieldAdd(storage, note, fieldReceipt,
          desiredFields, desiredTags, verify, media: media);
      }
      await storage.flushPendingWrites();
      _checkDraftMediaRoute(isCurrent);
      final persisted = await storage.getNote(note.id);
      if (persisted == null || persisted.notetypeId != draft.notetypeId) {
        throw StateError('The original draft note changed.');
      }
      await _writeDraftMediaExisting(
        storage,
        persisted,
        media,
        fieldLabels,
        fields,
        tags,
        isCurrent,
      );
      return (await storage.allCardIdsOfNoteInTemplateOrder(note.id)).length;
    }
    note.fieldsMut()
      ..clear()
      ..addAll(desiredFields);
    note.tags
      ..clear()
      ..addAll(desiredTags);
    try {
      final result = await storage.addNoteToDeck(
        note,
        draft.deckId,
        fieldAdmission: fieldReceipt == null ? null : SqliteEditorFieldAdmission(
          sources: [fieldReceipt.source], verifyOwner: verify,
        ),
        onCommittedFieldAdd: fieldReceipt == null ? null : (actual) {
          final images = <String, (List<int>, String)>{};
          for (final name in noteEditorDraftImageReferences(
            desiredFields, normalizeText: storage.editorNormalizesNoteText,
          )) {
            final image = media.images[name];
            if (image == null) continue;
            final version = image.publicationVersion;
            if (image.publication != NoteEditorDraftImagePublication.published || version == null) {
              throw StateError('The actual staged media result was not published.');
            }
            images[name] = (image.bytes, version);
          }
          _committedFieldAdds[note] = _CommittedFieldDraftAdd(receipt: actual,
            fields: desiredFields, tags: desiredTags, media: media, images: images);
        },
        prepareEditorMedia: _prepareDraftMedia(
          storage: storage,
          media: media,
          expectedType: draft.notetypeId,
          expectedLabels: fieldLabels,
          fields: desiredFields,
          isCurrent: () { verify(); return true; },
          validateNew: true,
        ),
      );
      return result.generatedCardCount;
    } on SqliteEditorFieldMutationUnconfirmed catch (error) {
      if (!error.sqlCommitted) {
        throw NoteEditorOrdinarySaveUnconfirmed(error, requiresCollectionReopen: true);
      }
      throw const NoteEditorDraftMediaException(NoteEditorDraftMediaError.noteNotSaved);
    } on NoteEditorDraftMediaException {
      rethrow;
    } catch (_) {
      if (media.hasPublishedOrUnknown || note.id != Int64.ZERO) {
        throw const NoteEditorDraftMediaException(
          NoteEditorDraftMediaError.noteNotSaved,
        );
      }
      rethrow;
    }
  });

  @override
  Future<void> saveExistingNoteWithFieldMediaReceipt({
    required NoteEditorContent content,
    required Int64 noteId,
    required NoteEditorDraftMedia media,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
  }) async {
    final typeId = content.notetypeId;
    if (typeId == null || content.isImageOcclusion) throw StateError('Invalid ordinary note.');
    final field = _requireFieldReceipt(content.fieldStructure, typeId);
    final receipt = content.ordinarySave;
    if (receipt is! _SqliteOrdinaryNoteReceipt ||
        !identical(receipt.issuer, this) ||
        !identical(receipt.owner, field.owner) ||
        receipt.source.note.id != noteId ||
        !receipt.source.fieldStructure.sameSourceAs(field.source) ||
        !identical(media.owner, field.owner)) {
      throw UnsupportedError('This readable note has no exact safe media-save source. Copy the draft or reopen the note before saving.');
    }
    verifyRoute();
    await receipt._save(fields, tags, verifyRoute, media: media);
  }

  @override
  Future<void> saveNoteWithDraftMedia({
    required Int64 noteId,
    required Int64 notetypeId,
    required NoteEditorDraftMedia media,
    required List<String> fieldLabels,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  }) => _withDraftMediaOwner(media, (storage) async {
    _checkDraftMediaRoute(isCurrent);
    final note = await storage.getNote(noteId);
    if (note == null || note.notetypeId != notetypeId) {
      throw StateError('The original note changed.');
    }
    await _writeDraftMediaExisting(
      storage,
      note,
      media,
      fieldLabels,
      fields,
      tags,
      isCurrent,
    );
  });

  Future<void> _writeDraftMediaExisting(
    CollectionSqliteStorage storage,
    models.Note note,
    NoteEditorDraftMedia media,
    List<String> fieldLabels,
    List<String> fields,
    List<String> tags,
    bool Function() isCurrent,
  ) async {
    _checkDraftMediaRoute(isCurrent);
    if (media.noteMayNeedFlush) {
      await storage.flushPendingWrites();
      _checkDraftMediaRoute(isCurrent);
      media.noteMayNeedFlush = false;
    }
    note.fieldsMut()
      ..clear()
      ..addAll(fields);
    note.tags
      ..clear()
      ..addAll(tags);
    try {
      await storage.updateExistingNote(
        note,
        prepareEditorMedia: _prepareDraftMedia(
          storage: storage,
          media: media,
          expectedType: note.notetypeId,
          expectedLabels: fieldLabels,
          fields: fields,
          isCurrent: isCurrent,
        ),
      );
    } on NoteEditorDraftMediaException {
      rethrow;
    } catch (_) {
      // A storage failure can have happened after SQL commit but before
      // its persistent driver flush. A retry flushes before reconciling.
      media.noteMayNeedFlush = true;
      throw const NoteEditorDraftMediaException(
        NoteEditorDraftMediaError.noteNotSaved,
      );
    }
  }

  @override
  Future<List<NewNoteEditorNoteType>> loadNoteTypes() async {
    if (collections.coreOwnsCollection) {
      return _sortedCoreNoteTypes(
        (await _core.getNotetypeNames()).entries.map(
          (type) => NewNoteEditorNoteType(id: type.id, name: type.name),
        ),
      );
    }
    final storage = _storage;
    return _sortedNewNoteTypes(
          await storage.getNotetypesByIds(await storage.getAllNotetypeIds()),
        )
        .map((type) => NewNoteEditorNoteType(id: type.id, name: type.name))
        .toList(growable: false);
  }

  @override
  bool canCopyCoreNoteType(Object? owner) =>
      owner != null &&
      collections.coreOwnsCollection &&
      identical(owner, collections.coreBackend) &&
      collections.openProfileId != null;

  @override
  Future<CoreNoteTypeCopyTarget> prepareCoreNoteTypeCopy({
    required Object? owner,
    required Int64 sourceId,
    required bool Function() isCurrentEditor,
  }) async {
    final backendOwner = collections.coreBackend;
    final profile = collections.openProfileId;
    final epoch = collections.pendingCollectionLifecycle;
    void requireCurrent(CoreBackendTransport backend) {
      if (!isCurrentEditor() ||
          !canCopyCoreNoteType(owner) ||
          !identical(backend, backendOwner) ||
          !identical(collections.pendingCollectionLifecycle, epoch) ||
          collections.openProfileId != profile) {
        throw const CoreNoteTypeCopyException(CoreNoteTypeCopyError.changed);
      }
    }

    final source = await collections.withCoreCollection((backend, _) async {
      requireCurrent(backend);
      final current = await _coreServicesFor(backend).getNotetype(sourceId);
      requireCurrent(backend);
      if (current.id != sourceId) {
        throw const CoreNoteTypeCopyException(CoreNoteTypeCopyError.changed);
      }
      return current;
    });

    var addAttempted = false;
    return (
      sourceName: source.name,
      save: (requestedName) async {
        // This is the same spelling Core compares on insert. Core strips
        // quotes and normalizes names to NFC before its unicase lookup.
        final name = unorm.nfc(requestedName.trim().replaceAll('"', ''));
        if (name.trim().isEmpty) {
          throw const CoreNoteTypeCopyException(CoreNoteTypeCopyError.blank);
        }
        return collections.withCoreCollection((backend, _) async {
          requireCurrent(backend);
          if (addAttempted) {
            throw const CoreNoteTypeCopyException(
              CoreNoteTypeCopyError.unconfirmed,
            );
          }
          final services = _coreServicesFor(backend);
          if (await services.getNotetype(sourceId) != source) {
            throw const CoreNoteTypeCopyException(CoreNoteTypeCopyError.changed);
          }
          try {
            await services.getNotetypeIdByName(name);
            throw const CoreNoteTypeCopyException(
              CoreNoteTypeCopyError.duplicate,
            );
          } on CoreBackendException catch (error) {
            if (error.status != 2 ||
                backend_proto.BackendError.fromBuffer(error.bytes).kind !=
                    backend_proto.BackendError_Kind.NOT_FOUND_ERROR) {
              rethrow;
            }
          }
          requireCurrent(backend);
          final pending = source.deepCopy()
            ..id = Int64.ZERO
            ..name = name;
          addAttempted = true;
          _coreCanUndoNoteUpdate = false;
          try {
            // AnkiDroid also uses this single AddNotetype RPC. Core records
            // the new default in the same transaction for future Add Note
            // screens; the current editor keeps its original draft/type.
            final add = await services.addNotetype(pending);
            if (add.id <= Int64.ZERO || add.id == sourceId) {
              throw StateError('Core did not return a new note type ID.');
            }
            final readBack = await services.getNotetype(add.id);
            if (readBack.id != add.id ||
                readBack.name != name ||
                readBack.config != source.config ||
                !listEquals(readBack.fields, source.fields) ||
                !listEquals(readBack.templates, source.templates)) {
              throw StateError('The copy did not match the confirmed source.');
            }
            requireCurrent(backend);
            final catalog = await services.getNotetypeNames();
            requireCurrent(backend);
            return _sortedCoreNoteTypes(
              catalog.entries.map(
                (type) => NewNoteEditorNoteType(id: type.id, name: type.name),
              ),
            );
          } on Object {
            // A native RPC/receipt failure can happen after commit. Never
            // issue a second Add to recover an uncertain result.
            throw const CoreNoteTypeCopyException(
              CoreNoteTypeCopyError.unconfirmed,
            );
          }
        }, exclusive: true);
      },
    );
  }

  @override
  bool canRenameCoreNoteType(NoteDuplicateProvenance provenance) =>
      collections.coreOwnsCollection &&
      collections.coreAdvisoryReady &&
      provenance.isCurrent() &&
      !provenance.isImageOcclusion &&
      collections.openProfileId?.value == provenance.profileId &&
      identical(collections.coreBackend, provenance.owner) &&
      identical(collections.pendingCollectionLifecycle, provenance.lifecycle) &&
      identical(collections.coreAdvisoryEpoch, provenance.epoch);

  @override
  Future<CoreNoteTypeRenameTarget> prepareCoreNoteTypeRename({
    required NoteDuplicateProvenance provenance,
    required String displayedName,
    required NewNoteEditorDraft? originalDraft,
    required bool Function() isCurrentEditor,
  }) async {
    final owner = collections.coreBackend;
    final profile = collections.openProfileId;
    final sourceId = provenance.notetypeId;
    void requireCurrent(CoreBackendTransport? backend) {
      if (!isCurrentEditor() ||
          !canRenameCoreNoteType(provenance) ||
          owner == null ||
          profile == null ||
          !identical(backend, owner) ||
          collections.openProfileId != profile ||
          (originalDraft != null &&
              (originalDraft.notetypeId != sourceId ||
                  !identical(originalDraft.owner, owner) ||
                  originalDraft.duplicateCheck?.provenance.matches(
                        provenance,
                      ) !=
                      true ||
                  originalDraft.content.duplicateProvenance?.matches(
                        provenance,
                      ) !=
                      true))) {
        throw const CoreNoteTypeRenameException(
          CoreNoteTypeRenameError.changed,
        );
      }
    }

    requireCurrent(owner);
    // The read-only advisory factory captures the original lease identity
    // before any preparation await. It is not authority to update the type.
    final refreshAdvisory = _captureCoreDuplicateCheck(prior: originalDraft);
    if (refreshAdvisory == null) {
      throw const CoreNoteTypeRenameException(CoreNoteTypeRenameError.changed);
    }
    bool canonicalName(String name) =>
        name.isNotEmpty && unorm.nfc(name) == name && !name.contains('"');
    // Pinned Core fix_name would otherwise rewrite field names during even
    // a name-only UpdateNotetype. Reject these before any mutation.
    bool canonicalFieldName(String name) =>
        canonicalName(name) &&
        name.trim() == name &&
        !RegExp(r'[:{}]').hasMatch(name) &&
        !RegExp(r'^[#/^\s]').hasMatch(name);
    // Exact subset of pinned template.rs:695–706 and 635–665:
    // a single Replacement renders iff its key is nonempty, so requirements
    // are Any([that ordinal]), including the cloze filter. Core recomputes
    // this cache on every UpdateNotetype. Reject anything we cannot prove
    // before mutation, rather than discover a changed configuration after commit.
    bool canonicalRequirements(notetypes_proto.Notetype type) {
      if (type.templates.length != 1 || type.config.reqs.length != 1) {
        return false;
      }
      // For ASCII names, lowercasing is equivalent to Core UniCase for the
      // unique-name pass. Non-ASCII field/template names are not covered by
      // this bounded proof (the note type name itself remains Unicode).
      bool asciiName(String name) =>
          RegExp(r'^[A-Za-z0-9][A-Za-z0-9 _-]{0,127}$').hasMatch(name);
      if (!type.fields.every((field) => asciiName(field.name)) ||
          !type.templates.every((template) => asciiName(template.name))) {
        return false;
      }
      final front = type.templates.single.config.qFormat;
      final cloze =
          type.config.kind == notetypes_proto.Notetype_Config_Kind.KIND_CLOZE;
      final matches = type.fields.indexed
          .where(
            (entry) =>
                front ==
                (cloze ? '{{cloze:${entry.$2.name}}}' : '{{${entry.$2.name}}}'),
          )
          .toList();
      if (matches.length != 1) return false;
      final ord = matches.single.$1;
      final expected = notetypes_proto.Notetype_Config_CardRequirement(
        kind: notetypes_proto.Notetype_Config_CardRequirement_Kind.KIND_ANY,
        fieldOrds: [ord],
      );
      // card_ord is zero in the one-template subset; pinned prost emits
      // no explicit default scalar. Also compare all encoded fields so
      // unknown/malformed/noncanonical requirements fail closed.
      return listEquals(
        type.config.reqs.single.writeToBuffer(),
        expected.writeToBuffer(),
      );
    }

    bool valid(notetypes_proto.Notetype type) {
      final fields = type.fields;
      final templates = type.templates;
      return type.id == sourceId &&
          type.hasConfig() &&
          canonicalName(type.name) &&
          type.config.originalStockKind !=
              notetypes_proto
                  .StockNotetype_OriginalStockKind
                  .ORIGINAL_STOCK_KIND_IMAGE_OCCLUSION &&
          type.config.kind ==
              (provenance.isCloze
                  ? notetypes_proto.Notetype_Config_Kind.KIND_CLOZE
                  : notetypes_proto.Notetype_Config_Kind.KIND_NORMAL) &&
          fields.isNotEmpty &&
          templates.isNotEmpty &&
          type.config.sortFieldIdx >= 0 &&
          type.config.sortFieldIdx < fields.length &&
          fields.indexed.every(
            (entry) =>
                entry.$2.hasOrd() &&
                entry.$2.ord.val == entry.$1 &&
                entry.$2.hasConfig() &&
                entry.$2.config.hasId() &&
                entry.$2.config.id != Int64.ZERO &&
                canonicalFieldName(entry.$2.name),
          ) &&
          templates.indexed.every(
            (entry) =>
                entry.$2.hasOrd() &&
                entry.$2.ord.val == entry.$1 &&
                entry.$2.hasConfig() &&
                entry.$2.config.hasId() &&
                entry.$2.config.id != Int64.ZERO &&
                canonicalName(entry.$2.name),
          ) &&
          fields.map((f) => f.config.id).toSet().length == fields.length &&
          templates.map((t) => t.config.id).toSet().length ==
              templates.length &&
          fields.map((f) => f.name.toLowerCase()).toSet().length ==
              fields.length &&
          templates.map((t) => t.name.toLowerCase()).toSet().length ==
              templates.length &&
          listEquals(
            fields.map((f) => f.config.id).toList(),
            provenance.fieldIds,
          ) &&
          listEquals(fields.map((f) => f.name).toList(), provenance.labels) &&
          canonicalRequirements(type);
    }

    final source = await collections.withCoreCollection((backend, _) async {
      requireCurrent(backend);
      final current = await _coreServicesFor(backend).getNotetype(sourceId);
      requireCurrent(backend);
      if (current.id != sourceId ||
          current.name != displayedName ||
          !listEquals(
            current.fields.map((field) => field.config.id).toList(),
            provenance.fieldIds,
          ) ||
          !listEquals(
            current.fields.map((field) => field.name).toList(),
            provenance.labels,
          )) {
        throw const CoreNoteTypeRenameException(
          CoreNoteTypeRenameError.changed,
        );
      }
      if (!valid(current)) {
        throw const CoreNoteTypeRenameException(
          CoreNoteTypeRenameError.unsupported,
        );
      }
      return current.deepCopy();
    }, exclusive: true);
    final fingerprint = List<int>.unmodifiable(source.writeToBuffer());
    var updateAttempted = false;
    return (
      sourceName: source.name,
      save: (requestedName) async {
        final name = unorm.nfc(requestedName.trim().replaceAll('"', ''));
        if (name.trim().isEmpty) {
          throw const CoreNoteTypeRenameException(
            CoreNoteTypeRenameError.blank,
          );
        }
        return collections.withCoreCollection((backend, _) async {
          requireCurrent(backend);
          if (updateAttempted) {
            throw const CoreNoteTypeRenameException(
              CoreNoteTypeRenameError.unconfirmed,
            );
          }
          final services = _coreServicesFor(backend);
          final actual = await services.getNotetype(sourceId);
          requireCurrent(backend);
          if (!listEquals(actual.writeToBuffer(), fingerprint)) {
            throw const CoreNoteTypeRenameException(
              CoreNoteTypeRenameError.changed,
            );
          }
          try {
            final hit = await services.getNotetypeIdByName(name);
            if (hit.ntid != sourceId) {
              throw const CoreNoteTypeRenameException(
                CoreNoteTypeRenameError.duplicate,
              );
            }
          } on CoreBackendException catch (error) {
            if (error.status != 2 ||
                backend_proto.BackendError.fromBuffer(error.bytes).kind !=
                    backend_proto.BackendError_Kind.NOT_FOUND_ERROR) {
              rethrow;
            }
          }
          requireCurrent(backend);
          Future<(bool, Object?)> currentDefault() async {
            final bytes = await services.getAllConfig();
            final config =
                jsonDecode(utf8.decode(bytes.json)) as Map<String, Object?>;
            return (config.containsKey('curModel'), config['curModel']);
          }

          final beforeDefault = await currentDefault();
          requireCurrent(backend);
          Future<CoreNoteTypeRenameReceipt> confirm(
            notetypes_proto.Notetype readBack,
          ) async {
            requireCurrent(backend);
            final expected = source.deepCopy();
            if (name != source.name) {
              expected.name = name;
              // Core owns the transaction's modification metadata only.
              // Preserve the actual wire presence as well as its values.
              if (readBack.hasMtimeSecs()) {
                expected.mtimeSecs = readBack.mtimeSecs;
              } else {
                expected.clearMtimeSecs();
              }
              if (readBack.hasUsn()) {
                expected.usn = readBack.usn;
              } else {
                expected.clearUsn();
              }
            }
            if (!valid(readBack) ||
                readBack.id != sourceId ||
                readBack.name != name ||
                !listEquals(
                  expected.writeToBuffer(),
                  readBack.writeToBuffer(),
                ) ||
                await currentDefault() != beforeDefault) {
              throw StateError(
                'Core rename did not preserve the source type/default.',
              );
            }
            requireCurrent(backend);
            final catalog = await services.getNotetypeNames();
            requireCurrent(backend);
            final matches = catalog.entries
                .where((entry) => entry.id == sourceId)
                .toList();
            final advisory = refreshAdvisory(readBack);
            if (matches.length != 1 ||
                matches.single.name != name ||
                advisory == null ||
                !advisory.provenance.matches(provenance)) {
              throw StateError('Core rename catalog or advisory changed.');
            }
            requireCurrent(backend);
            return CoreNoteTypeRenameReceipt(
              id: sourceId,
              name: name,
              advisory: advisory,
              noteTypes: _sortedCoreNoteTypes(
                catalog.entries.map(
                  (entry) =>
                      NewNoteEditorNoteType(id: entry.id, name: entry.name),
                ),
              ),
            );
          }

          if (name == source.name) return confirm(actual);
          final renamed = source.deepCopy()..name = name;
          updateAttempted = true;
          _coreCanUndoNoteUpdate = false;
          try {
            await services.updateNotetype(renamed);
            requireCurrent(backend);
            return await confirm(await services.getNotetype(sourceId));
          } on Object {
            // A lost reply may have committed. Never repair or replay it.
            throw const CoreNoteTypeRenameException(
              CoreNoteTypeRenameError.unconfirmed,
            );
          }
        }, exclusive: true);
      },
    );
  }

  @override
  Future<void> addStockNoteType({required bool cloze}) async {
    if (!collections.coreOwnsCollection) {
      throw UnsupportedError(
        'Stock note types require the active Anki Core collection.',
      );
    }
    await _core.addStockNotetype(
      cloze
          ? notetypes_proto.StockNotetype_Kind.KIND_CLOZE
          : notetypes_proto.StockNotetype_Kind.KIND_BASIC,
    );
    _coreCanUndoNoteUpdate = false;
  }

  @override
  Future<void> addImageOcclusionNoteType() async {
    if (!collections.coreOwnsCollection) {
      throw UnsupportedError(
        'Image Occlusion note types require the active Anki Core collection.',
      );
    }
    await _core.addImageOcclusionNotetype();
    _coreCanUndoNoteUpdate = false;
  }

  @override
  Future<void> removeNoteType(Int64 notetypeId) async {
    if (!collections.coreOwnsCollection) {
      throw UnsupportedError(
        'Note type removal requires the active Anki Core collection.',
      );
    }
    await _core.removeNotetype(notetypeId);
    _coreCanUndoNoteUpdate = false;
  }

  @override
  Future<void> restoreNoteType(Int64 notetypeId) async {
    if (!collections.coreOwnsCollection) {
      throw UnsupportedError(
        'Note type restore requires the active Anki Core collection.',
      );
    }
    await _core.restoreNotetypeToStock(
      notetypes_proto.RestoreNotetypeToStockRequest(
        notetypeId: notetypes_proto.NotetypeId(ntid: notetypeId),
      ),
    );
    _coreCanUndoNoteUpdate = false;
  }

  @override
  Future<NewNoteEditorDraft> loadNewNote() => _newDraft(null);
  @override
  Future<NewNoteEditorDraft> duplicateDraft(Int64 type) => _newDraft(type);
  Object? get _draftOwner => collections.coreOwnsCollection
      ? collections.coreBackend
      : collections.storage;

  @override
  void checkMaskOwner(Object? owner) => _checkDraftOwner(owner);

  @override
  Future<void> discardUnusedMask(
    Object? owner,
    String name,
    PickedNoteImage image,
  ) async {
    // Core may reuse an existing file and has no guarded trash operation.
    try {
      if (owner == null ||
          collections.coreOwnsCollection ||
          !identical(owner, _draftOwner)) {
        return;
      }
      final storage = _storage;
      final report = await CollectionStatisticsMediaProvider(collections)
          .checkMedia();
      if (!identical(owner, _draftOwner) ||
          report.uncertain.isNotEmpty ||
          report.moveSelected == null ||
          !report.unused.contains(name)) {
        return;
      }
      final stream = await storage.readMedia(name);
      if (stream == null) return;
      var offset = 0;
      await for (final chunk in stream) {
        for (final byte in chunk) {
          if (offset >= image.bytes.length || image.bytes[offset++] != byte) {
            return;
          }
        }
      }
      // The report rechecks references and media version under the write lock.
      if (offset == image.bytes.length && identical(owner, _draftOwner)) {
        await report.moveSelected!([name]);
      }
    } catch (_) {
      // A stale report or closed collection requires manual Check Media.
    }
  }

  void _checkDraftOwner(Object? owner) {
    if (owner != null && !identical(owner, _draftOwner)) {
      throw StateError('Draft collection changed');
    }
  }

  @override
  Future<List<Locale?>?> refreshDraftFieldInputLocales(
    NewNoteEditorDraft draft,
  ) async {
    final owner = draft.owner;
    final profile = collections.openProfileId;
    final lifecycle = draft.content.fieldInputLifecycle;
    final core = collections.coreOwnsCollection;
    final ids = draft.content.fieldInputIds;
    bool isCurrent() =>
        owner != null &&
        profile != null &&
        lifecycle != null &&
        identical(owner, _draftOwner) &&
        collections.openProfileId == profile &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        collections.coreOwnsCollection == core &&
        (core ||
            (collections.sqliteViewReady &&
                !collections.sqliteViewTransitionPending));
    if (!isCurrent() ||
        ids == null ||
        ids.any((id) => id == Int64.ZERO) ||
        ids.toSet().length != ids.length) {
      return null;
    }
    final List<(Int64, String, List<int>)> fields;
    if (core) {
      final current = await _core.getNotetype(draft.notetypeId);
      if (current.id != draft.notetypeId) return null;
      fields = [
        for (final field in current.fields)
          (field.config.id, field.name, field.config.other),
      ];
    } else {
      final storage = _storage;
      final types = await storage.getNotetypesByIds([
        models.NotetypeId(draft.notetypeId),
      ]);
      if (types.length != 1 || types.single.id.value != draft.notetypeId) {
        return null;
      }
      fields = [
        for (final field in types.single.fields)
          (field.config.id, field.name, field.config.other),
      ];
    }
    if (!isCurrent() ||
        !listEquals(ids, fields.map((field) => field.$1).toList()) ||
        !listEquals(
          draft.content.labels,
          fields.map((field) => field.$2).toList(),
        )) {
      return null;
    }
    return [for (final field in fields) noteFieldInputLocale(field.$3)];
  }

  Object? _captureFieldInputLifecycle() =>
      collections.coreOwnsCollection ||
          (collections.sqliteViewReady &&
              !collections.sqliteViewTransitionPending)
      ? collections.pendingCollectionLifecycle
      : null;

  /// Capture Core advisory ownership before any metadata lookup awaits. This
  /// receipt permits read-only validation, never a new note or a save.
  NewNoteDuplicateCheck? Function(notetypes_proto.Notetype)?
  _captureCoreDuplicateCheck({NewNoteEditorDraft? prior}) {
    if (!collections.coreOwnsCollection ||
        (prior != null && prior.duplicateCheck?.isCurrent() != true)) {
      return null;
    }
    final backend = collections.coreBackend;
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.coreAdvisoryEpoch;
    if (backend == null ||
        profile == null ||
        (prior != null && !identical(prior.owner, backend))) {
      return null;
    }
    bool current() =>
        collections.coreOwnsCollection &&
        collections.openProfileId == profile &&
        identical(collections.coreBackend, backend) &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.coreAdvisoryEpoch, epoch) &&
        collections.coreAdvisoryReady;
    if (!current()) return null;

    return (type) {
      if (!type.hasConfig()) return null;
      final id = type.id;
      final cloze =
          type.config.kind == notetypes_proto.Notetype_Config_Kind.KIND_CLOZE;
      final imageOcclusion =
          type.config.originalStockKind ==
          notetypes_proto
              .StockNotetype_OriginalStockKind
              .ORIGINAL_STOCK_KIND_IMAGE_OCCLUSION;
      final fields = type.fields;
      final valid =
          id != Int64.ZERO &&
          (type.config.kind ==
                  notetypes_proto.Notetype_Config_Kind.KIND_NORMAL ||
              cloze) &&
          !imageOcclusion &&
          fields.isNotEmpty &&
          fields.indexed.every(
            (entry) =>
                entry.$2.hasOrd() &&
                entry.$2.ord.val == entry.$1 &&
                entry.$2.hasConfig() &&
                entry.$2.config.hasId() &&
                entry.$2.config.id != Int64.ZERO,
          ) &&
          fields.map((field) => field.config.id).toSet().length ==
              fields.length &&
          fields.map((field) => field.name).toSet().length == fields.length;
      if (!valid || !current()) return null;
      final fingerprint = List<int>.unmodifiable(type.writeToBuffer());
      final labels = List<String>.unmodifiable(
        fields.map((field) => field.name),
      );
      final ids = List<Int64>.unmodifiable(
        fields.map((field) => field.config.id),
      );
      return NewNoteDuplicateCheck(
        provenance: NoteDuplicateProvenance(
          owner: backend,
          profileId: profile.value,
          lifecycle: lifecycle,
          epoch: epoch,
          notetypeId: id,
          isCloze: cloze,
          isImageOcclusion: false,
          fieldIds: ids,
          labels: labels,
          isCurrent: current,
        ),
        changes: collections.coreAdvisoryChanges,
        check: (supplied) async {
          final values = List<String>.unmodifiable(supplied);
          if (!current() || values.length != ids.length) return null;
          try {
            return await collections.withCoreCollection((owner, _) async {
              if (!current() || !identical(owner, backend)) return null;
              final services = _coreServicesFor(owner);
              final actual = await services.getNotetype(id);
              if (!current() ||
                  actual.id != id ||
                  !listEquals(actual.writeToBuffer(), fingerprint)) {
                return null;
              }
              final result = await services.checkNoteFields(
                notes_proto.Note(
                  id: Int64.ZERO,
                  notetypeId: id,
                  fields: values,
                ),
              );
              return current() ? _coreNoteFieldsStatus(result.state) : null;
            }, exclusive: true);
          } on Object {
            if (!current()) return null;
            rethrow;
          }
        },
      );
    };
  }

  /// Capture the actual local view before any draft/type lookup awaits.
  /// Its existing save validation remains unchanged.
  NewNoteDuplicateCheck? Function(models.Notetype)?
  _captureSqliteDuplicateCheck({NewNoteEditorDraft? prior}) {
    if (collections.coreOwnsCollection ||
        (prior != null && prior.duplicateCheck?.isCurrent() != true)) {
      return null;
    }
    final storage = collections.storage;
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    if (storage == null ||
        profile == null ||
        (prior != null && !identical(prior.owner, storage))) {
      return null;
    }
    bool current() =>
        !collections.coreOwnsCollection &&
        collections.openProfileId == profile &&
        identical(collections.storage, storage) &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.sqliteViewEpoch, epoch) &&
        collections.sqliteViewReady &&
        !collections.sqliteViewTransitionPending;
    if (!current()) return null;
    void verify() {
      if (!current()) throw StateError('Duplicate check collection changed');
    }

    List<(int?, Int64, String)> fieldIdentity(models.Notetype type) => [
      for (final field in type.fields) (field.ord, field.config.id, field.name),
    ];
    return (type) {
      final id = type.id.value;
      final fields = List<(int?, Int64, String)>.unmodifiable(
        fieldIdentity(type),
      );
      final cloze = type.isCloze;
      final imageOcclusion = type.isImageOcclusion;
      final valid =
          fields.isNotEmpty &&
          fields.indexed.every((entry) => entry.$2.$1 == entry.$1) &&
          fields.every((field) => field.$2 != Int64.ZERO) &&
          fields.map((field) => field.$2).toSet().length == fields.length &&
          fields.map((field) => field.$3).toSet().length == fields.length;
      if (!valid || !current()) return null;
      return NewNoteDuplicateCheck(
        provenance: NoteDuplicateProvenance(
          owner: storage,
          profileId: profile.value,
          lifecycle: lifecycle,
          epoch: epoch,
          notetypeId: id,
          isCloze: cloze,
          isImageOcclusion: imageOcclusion,
          fieldIds: [for (final field in fields) field.$2],
          labels: [for (final field in fields) field.$3],
          isCurrent: current,
        ),
        changes: collections.sqliteViewChanges,
        check: (supplied) async {
          final values = List<String>.unmodifiable(supplied);
          if (imageOcclusion || values.length != fields.length) {
            return null;
          }
          verify();
          return collections.withCapturedSqliteCollection(profile, storage, (
            owner,
          ) async {
            verify();
            final types = await owner.getNotetypesByIds([
              models.NotetypeId(id),
            ]);
            verify();
            if (types.length != 1) return null;
            final actual = types.single;
            if (actual.id.value != id ||
                actual.isCloze != cloze ||
                actual.isImageOcclusion ||
                !listEquals(fieldIdentity(actual), fields)) {
              return null;
            }
            final status = _localNoteFieldsStatus(
              _rawSqliteNoteFieldsCheck(owner, actual, values),
            );
            verify();
            return status;
          });
        },
      );
    };
  }

  Future<NewNoteEditorDraft> _newDraft(Int64? sourceType) async {
    final duplicateCheck = _captureSqliteDuplicateCheck();
    final coreDuplicateCheck = _captureCoreDuplicateCheck();
    final owner = _draftOwner;
    final fieldInputLifecycle = _captureFieldInputLifecycle();
    if (collections.coreOwnsCollection) {
      final requestedDeckId = selectedNewNoteDeckId?.call() ?? Int64.ZERO;
      final defaults = await _core.defaultsForAdding();
      final notetype = await _core.getNotetype(
        sourceType ?? defaults.notetypeId,
      );
      final imageFieldIndex = await _imageOcclusionImageFieldIndex(notetype.id);
      final note = await _core.newNote(sourceType ?? defaults.notetypeId);
      final decks = await _core.getDeckNames();
      final requestedDeck = decks.entries.where(
        (deck) => deck.id == requestedDeckId,
      );
      final selectedDeckId = requestedDeck.isEmpty
          ? defaults.deckId
          : requestedDeckId;
      final selectedDeck = decks.entries.where(
        (deck) => deck.id == selectedDeckId,
      );
      if (selectedDeck.isEmpty) {
        throw StateError('The selected note deck is unavailable in Core.');
      }
      final types = await _core.getNotetypeNames();
      final tags = await _core.getAllTags();
      _checkDraftOwner(owner);
      final advisory =
          note.id == Int64.ZERO &&
              note.notetypeId == notetype.id &&
              notetype.id == (sourceType ?? defaults.notetypeId) &&
              note.fields.length == notetype.fields.length
          ? coreDuplicateCheck?.call(notetype)
          : null;
      return NewNoteEditorDraft(
        owner: owner,
        duplicateCheck: advisory,
        stickyFields: {
          for (final field in notetype.fields.indexed)
            if (field.$2.config.sticky) field.$1,
        },
        notetypeId: notetype.id,
        deckId: selectedDeckId,
        deckName: selectedDeck.single.name,
        coreNote: note,
        noteTypes: _sortedCoreNoteTypes(
          types.entries.map(
            (type) => NewNoteEditorNoteType(id: type.id, name: type.name),
          ),
        ),
        content: NoteEditorContent(
          labels: notetype.fields.map((field) => field.name).toList(),
          fieldInputLocales: [
            for (final field in notetype.fields)
              noteFieldInputLocale(field.config.other),
          ],
          fieldInputIds: [for (final field in notetype.fields) field.config.id],
          fieldInputLifecycle: fieldInputLifecycle,
          duplicateProvenance: advisory?.provenance,
          values: note.fields,
          availableTags: tags.vals,
          isCloze:
              notetype.config.kind ==
              notetypes_proto.Notetype_Config_Kind.KIND_CLOZE,
          isImageOcclusion: imageFieldIndex != null,
          imageFieldIndex: imageFieldIndex,
        ),
      );
    }
    final storage = _storage;
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    bool currentOwner() =>
        profile != null && collections.openProfileId == profile &&
        !collections.coreOwnsCollection &&
        identical(collections.storage, storage) &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.sqliteViewEpoch, epoch) &&
        collections.sqliteViewReady && !collections.sqliteViewTransitionPending;
    void verifyOwner() {
      if (!currentOwner()) throw StateError('The note collection changed.');
    }
    verifyOwner();
    if (profile == null) throw StateError('The note collection changed.');
    return collections.withCapturedSqliteCollection(profile, storage, (ownerStorage) async {
    verifyOwner();
    final allTypes = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    if (allTypes.isEmpty) throw StateError('The collection has no note types.');
    final typeById = {for (final type in allTypes) type.id.value: type};
    final currentDeck = storage.currentDeckId;
    final deck = storage.decks.getDeck(currentDeck);
    final deckNotetypeId = deck == null
        ? null
        : _legacyDeckNotetypeId(deck.common.other);
    final validDeckNotetypeId =
        deckNotetypeId != null && typeById.containsKey(deckNotetypeId)
        ? deckNotetypeId
        : null;
    final configuredTypeId =
        validDeckNotetypeId ?? storage.readCollectionConfigInt64('curModel');
    if (sourceType != null && !typeById.containsKey(sourceType)) {
      throw StateError("Missing source type");
    }
    final selectedType =
        typeById[sourceType ?? configuredTypeId] ??
        typeById[Int64.ONE] ??
        (List<models.Notetype>.of(allTypes)..sort(
              (left, right) =>
                  left.name.toLowerCase().compareTo(right.name.toLowerCase()),
            ))
            .first;
    final sortedTypes = _sortedNewNoteTypes(allTypes);
    verifyOwner();
    final captured = await ownerStorage.captureTemplateEditorSource(
      selectedType.id.value, verifyOwner: verifyOwner,
    );
    verifyOwner();
    final notetype = captured.notetype;
    final fieldReceipt = _SqliteEditorFieldReceipt(
      issuer: this, source: captured.fieldStructure, owner: storage,
      profile: profile, currentOwner: currentOwner,
    );

    final useCurrentDeck = storage.readCollectionConfig('addToCur') != false;
    final rememberedDeck = storage.readCollectionConfigInt64(
      '_nt_${notetype.id.value}_lastDeck',
    );
    final fallbackDeck = useCurrentDeck
        ? _usableDeck(storage, currentDeck)
        : _usableDeck(storage, rememberedDeck ?? currentDeck);
    final requestedDeck = selectedNewNoteDeckId?.call();
    final rememberedBrowserDeck = _browserDeckInitialized
        ? await _loadRememberedBrowserDeck(storage)
        : null;
    final selectedDeck =
        requestedDeck != null &&
            requestedDeck != Int64.ZERO &&
            _usableDeck(storage, requestedDeck) == requestedDeck
        ? requestedDeck
        : rememberedBrowserDeck ?? fallbackDeck;
    final note = models.Note.newNote(
      notetype,
      randomU64: () {
        final random = Random.secure();
        return (BigInt.from(random.nextInt(0x100000000)) << 32) |
            BigInt.from(random.nextInt(0x100000000));
      },
    );
    verifyOwner();
    if (!fieldReceipt.isCurrent) throw StateError('The note fields changed.');
    _checkDraftOwner(owner);
    final advisory = duplicateCheck?.call(notetype);
    return NewNoteEditorDraft(
      owner: owner,
      duplicateCheck: advisory,
      stickyFields: {
        for (final field in notetype.fields.indexed)
          if (field.$2.config.sticky) field.$1,
      },
      notetypeId: notetype.id.value,
      deckId: selectedDeck,
      deckName: storage.decks.getDeck(selectedDeck)!.name,
      note: note,
      noteTypes: sortedTypes,
      content: NoteEditorContent(
        owner: owner,
        notetypeId: notetype.id.value,
        fieldStructure: fieldReceipt,
        isCloze: notetype.isCloze,
        isImageOcclusion: notetype.isImageOcclusion,
        imageFieldIndex: _imageIndex(notetype),
        labels: notetype.fields.map((field) => field.name).toList(),
        fieldInputLocales: [
          for (final field in notetype.fields)
            noteFieldInputLocale(field.config.other),
        ],
        fieldInputIds: [for (final field in notetype.fields) field.config.id],
        fieldInputLifecycle: fieldInputLifecycle,
        duplicateProvenance: advisory?.provenance,
        values: note.fields,
        availableTags: storage.tags.allTags().map((tag) => tag.name).toList(),
      ),
    );
    });
  }

  @override
  Future<CardTemplateEditorDocument> loadNotetypeTemplates(
    Int64 notetypeId,
  ) async {
    if (collections.coreOwnsCollection) {
      final owner = collections.coreBackend;
      final profile = collections.openProfileId;
      final lifecycle = collections.pendingCollectionLifecycle;
      final epoch = collections.coreAdvisoryEpoch;
      bool currentOwner() =>
          owner != null &&
          profile != null &&
          identical(owner, collections.coreBackend) &&
          collections.openProfileId == profile &&
          identical(lifecycle, collections.pendingCollectionLifecycle) &&
          identical(epoch, collections.coreAdvisoryEpoch) &&
          collections.coreAdvisoryReady;
      void requireOwner() {
        if (!currentOwner()) throw StateError('Template collection changed');
      }

      requireOwner();
      final expectedPath = await collections.currentCoreCollectionLocation();
      requireOwner();
      return collections.withCoreCollection((backend, path) async {
        requireOwner();
        if (!identical(backend, owner) || path != expectedPath) {
          throw StateError('Template collection changed');
        }
        final source = await _coreServicesFor(backend).getNotetype(notetypeId);
        requireOwner();
        if (source.id != notetypeId) throw StateError('Wrong note type');
        return _coreTemplateDocument(
          source,
          owner!,
          expectedPath,
          currentOwner,
        );
      }, exclusive: true);
    }
    final storage = _storage;
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    bool currentOwner() =>
        profile != null &&
        collections.openProfileId == profile &&
        !collections.coreOwnsCollection &&
        identical(collections.storage, storage) &&
        storage.templateEditorSourceUsable &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.sqliteViewEpoch, epoch) &&
        collections.sqliteViewReady &&
        !collections.sqliteViewTransitionPending;
    void requireOwner() {
      if (!currentOwner()) throw StateError('Template collection changed');
    }

    CardTemplateEditorDocument documentFor(SqliteTemplateEditorSource source) {
      final notetype = source.notetype;
      final generations = _sqliteTemplateGenerationsFor(storage);
      final generation = generations.putIfAbsent(source.id, Object.new);
      final saveReceipt = _SqliteTemplateSaveReceipt(
        issuer: this,
        source: source,
        owner: storage,
        profile: profile!,
        currentOwner: currentOwner,
        current: () =>
            currentOwner() && source.fieldStructure.isCurrent &&
            identical(generations[source.id], generation),
        documentFor: documentFor,
      );
      final expectedBytes = List<int>.unmodifiable(
        notetype.toProto().writeToBuffer(),
      );
      final ordinal = notetype.config.sortFieldIdx;
      final validFields =
          notetype.fields.isNotEmpty &&
          ordinal >= 0 &&
          ordinal < notetype.fields.length &&
          notetype.fields.indexed.every((entry) => entry.$2.ord == entry.$1);
      final sortField = validFields
          ? _SqliteTemplateSortFieldPort(
              currentOrdinal: ordinal,
              fields: [
                for (final (index, field) in notetype.fields.indexed)
                  (ordinal: index, name: field.name),
              ],
              current: () => currentOwner() && source.fieldStructure.isCurrent,
              change: (newOrdinal, verifyRoute) async {
                void verify() {
                  verifyRoute();
                  requireOwner();
                  if (!source.fieldStructure.isCurrent) {
                    throw StateError('The note type fields changed; reopen the editor.');
                  }
                }

                verify();
                final captured = await collections.withCapturedSqliteCollection(
                  profile,
                  storage,
                  (owner) async {
                    verify();
                    final saved = await owner.updateNotetypeSortField(
                      expected: models.Notetype.fromProto(
                        notetypes_proto.Notetype.fromBuffer(expectedBytes),
                      ),
                      newOrdinal: newOrdinal,
                      verifyOwner: verify,
                      fieldStructure: source.fieldStructure,
                    );
                    verify();
                    final actual = await owner.captureTemplateEditorSource(
                      notetypeId, verifyOwner: verify,
                    );
                    verify();
                    if (!listEquals(actual.notetype.toProto().writeToBuffer(),
                        saved.toProto().writeToBuffer())) {
                      throw StateError('Saved sort field source changed.');
                    }
                    return actual;
                  },
                );
                verify();
                final saved = captured.notetype;
                _sqliteTemplateNotetypeSnapshots[notetypeId] =
                    models.Notetype.fromProto(saved.toProto().deepCopy());
                if (newOrdinal != ordinal) {
                  ++_searchGeneration;
                  _cachedRequest = null;
                }
                return documentFor(captured);
              },
            )
          : null;
      final validCloze =
          notetype.isCloze &&
          !notetype.isImageOcclusion &&
          validFields &&
          notetype.templates.length == 1 &&
          notetype.templates.single.ord == 0 &&
          notetype.fields.every(
            (field) =>
                field.name.isNotEmpty &&
                !field.name.contains(RegExp(r'[{}\r\n]')),
          ) &&
          notetype.fields.map((field) => field.name).toSet().length ==
              notetype.fields.length;
      late final CardTemplateClozeFormatPort? clozeFormat;
      models.Notetype expectedType() => models.Notetype.fromProto(
        notetypes_proto.Notetype.fromBuffer(expectedBytes),
      );
      models.Notetype checkedDraft(
        models.Notetype original,
        CardTemplateEditorDocument edited,
      ) {
        if (!identical(edited.clozeFormat, clozeFormat) ||
            !edited.canInsertClozeFields ||
            edited.notetypeId != original.id.value ||
            edited.notetypeName != original.name ||
            !original.isCloze ||
            original.isImageOcclusion ||
            original.templates.length != 1 ||
            original.templates.single.ord != 0 ||
            !listEquals(
              edited.fieldNames,
              original.fields.map((field) => field.name).toList(),
            ) ||
            original.fields.indexed.any((entry) => entry.$2.ord != entry.$1) ||
            edited.templates.length != 1 ||
            edited.templates.single.sourceOrdinal != 0 ||
            edited.templates.single.name != original.templates.single.name ||
            edited.templates.single.deck !=
                original.templates.single.config.targetDeckId) {
          throw StateError('Cloze template structure changed');
        }
        final updated = _editedSqliteType(original, edited);
        // Compare the entire proto with only supported format changes
        // applied; opaque note/field/template properties remain untouched.
        final exact = original.toProto().deepCopy()
          ..config.css = edited.styling;
        final oldTemplate = exact.templates.single.config;
        final draft = edited.templates.single;
        oldTemplate
          ..qFormat = draft.question
          ..aFormat = draft.answer;
        // Match the shared editor mapper's default/presence behavior.
        // An unchanged empty browser format may be absent on the wire.
        if (draft.browserQ != null &&
            draft.browserQ != oldTemplate.qFormatBrowser) {
          oldTemplate.qFormatBrowser = draft.browserQ!;
        }
        if (draft.browserA != null &&
            draft.browserA != oldTemplate.aFormatBrowser) {
          oldTemplate.aFormatBrowser = draft.browserA!;
        }
        if (!listEquals(
          exact.writeToBuffer(),
          updated.toProto().writeToBuffer(),
        )) {
          throw StateError('Only existing Cloze formats can change');
        }
        return updated;
      }

      Future<models.Notetype> readExpected(
        CollectionSqliteStorage owner,
        VoidCallback verify,
      ) async {
        verify();
        final current = await owner.getNotetypesByIds([
          models.NotetypeId(notetypeId),
        ]);
        verify();
        if (current.length != 1 ||
            !listEquals(
              current.single.toProto().writeToBuffer(),
              expectedBytes,
            )) {
          throw StateError('Cloze note type changed while editing');
        }
        return current.single;
      }

      clozeFormat = validCloze
          ? _SqliteClozeFormatPort(
              current: () => currentOwner() && source.fieldStructure.isCurrent,
              save: (edited, verifyRoute) async {
                void verify() {
                  verifyRoute();
                  requireOwner();
                  if (!source.fieldStructure.isCurrent) {
                    throw StateError('The note type fields changed; reopen the editor.');
                  }
                }

                verify();
                return collections.withCapturedSqliteCollection(
                  profile,
                  storage,
                  (owner) async {
                    final original = await readExpected(owner, verify);
                    final updated = checkedDraft(original, edited);
                    verify();
                    try {
                      // The real collection lifecycle lease is held to completion.
                      // The storage transaction independently verifies the original
                      // proto before writes, even when queued behind another mutation.
                      await owner.updateNotetypeTemplateFormats(
                        expected: expectedType(),
                        edited: updated,
                        fieldStructure: source.fieldStructure,
                        verifyFieldOwner: verify,
                      );
                      verify();
                      final saved = await owner.getNotetypesByIds([
                        models.NotetypeId(notetypeId),
                      ]);
                      verify();
                      if (saved.length != 1) {
                        throw StateError('Saved Cloze type not found');
                      }
                      final actual = saved.single;
                      final actualProto = actual.toProto().deepCopy();
                      final desiredProto = updated.toProto().deepCopy();
                      // Existing format save updates timestamps/usn and recomputes
                      // requirements. All other stored metadata must remain exact.
                      actualProto
                        ..mtimeSecs = desiredProto.mtimeSecs
                        ..usn = desiredProto.usn;
                      actualProto.config.reqs
                        ..clear()
                        ..addAll(desiredProto.config.reqs);
                      if (actualProto.templates.length != 1) {
                        throw StateError(
                          'Saved Cloze template structure changed',
                        );
                      }
                      actualProto.templates.single
                        ..mtimeSecs = desiredProto.templates.single.mtimeSecs
                        ..usn = desiredProto.templates.single.usn;
                      if (!listEquals(
                        actualProto.writeToBuffer(),
                        desiredProto.writeToBuffer(),
                      )) {
                        throw StateError(
                          'Saved Cloze format did not match the draft',
                        );
                      }
                      verify();
                      final captured = await owner.captureTemplateEditorSource(
                        notetypeId, verifyOwner: verify,
                      );
                      verify();
                      if (!listEquals(captured.notetype.toProto().writeToBuffer(),
                          actual.toProto().writeToBuffer())) {
                        throw StateError('Saved Cloze type source changed.');
                      }
                      _sqliteTemplateNotetypeSnapshots[notetypeId] = models
                          .Notetype.fromProto(actual.toProto().deepCopy());
                      return documentFor(captured);
                    } catch (error) {
                      throw CardTemplateClozeSaveUnconfirmed(error);
                    }
                  },
                );
              },
              preview: (edited, templateIndex, verifyRoute) async {
                void verify() {
                  verifyRoute();
                  requireOwner();
                  if (!source.fieldStructure.isCurrent) {
                    throw StateError('The note type fields changed; reopen the editor.');
                  }
                }

                verify();
                return collections.withCapturedSqliteCollection(
                  profile,
                  storage,
                  (owner) async {
                    final original = await readExpected(owner, verify);
                    final updated = checkedDraft(original, edited);
                    verify();
                    return _previewCapturedCloze(
                      owner,
                      original,
                      updated,
                      edited,
                      templateIndex,
                      verify,
                    );
                  },
                );
              },
            )
          : null;
      return CardTemplateEditorDocument(
        notetypeId: notetype.id.value,
        isCloze: notetype.isCloze,
        notetypeName: notetype.name,
        styling: notetype.config.css,
        fieldNames: notetype.fields.map((field) => field.name).toList(),
        sortField: sortField,
        sqliteSave: saveReceipt,
        fieldRename: validFields && !notetype.isImageOcclusion &&
            source.notetype.fields.every((field) => field.config.id != Int64.ZERO) &&
            source.notetype.fields.map((field) => field.config.id).toSet().length == notetype.fields.length
            ? _SqliteTemplateFieldRenamePort(saveReceipt) : null,
        canInsertClozeFields: validCloze,
        clozeFormat: clozeFormat,
        canManageTemplates: !notetype.isCloze,
        canRestoreStock: _stockFor(notetype) != null,
        templates: [
          for (final (index, template) in notetype.templates.indexed)
            CardTemplateEditorTemplate(
              name: template.name,
              question: template.config.qFormat,
              deck: template.config.targetDeckId,
              browserQ: template.config.qFormatBrowser,
              browserA: template.config.aFormatBrowser,
              answer: template.config.aFormat,
              sourceOrdinal: index,
            ),
        ],
      );
    }

    requireOwner();
    return collections.withCapturedSqliteCollection(
      profile!,
      storage,
      (owner) async {
        requireOwner();
        final source = await owner.captureTemplateEditorSource(
          notetypeId, verifyOwner: requireOwner,
        );
        requireOwner();
        _sqliteTemplateNotetypeSnapshots[notetypeId] = models.Notetype.fromProto(
          source.notetype.toProto().deepCopy(),
        );
        return documentFor(source);
      },
    );
  }

  @override
  bool get canSave => true;

  @override
  String? get saveUnavailableMessage => null;

  @override
  Future<Map<Int64, String>> templateDecks() async => {
    for (final d in await loadSelectableDecks()) d.id: d.name,
  };

  @override
  Future<void> saveNotetypeTemplates(CardTemplateEditorDocument edited) async {
    // A direct caller must present the document actually loaded from this
    // issuer. Never select a new owner or authorize a stale draft from a
    // mutable latest-loaded preview snapshot.
    final sqlite = edited.sqliteSave;
    if (sqlite != null) {
      if (sqlite is! _SqliteTemplateSaveReceipt ||
          !identical(sqlite.issuer, this)) {
        throw StateError('The note type must be loaded before it can be saved.');
      }
      await sqlite.save(edited, () {});
      return;
    }
    final receipt = edited.coreSave;
    if (receipt is! _CoreTemplateSaveReceipt ||
        !identical(receipt.issuer, this)) {
      throw StateError('The note type must be loaded before it can be saved.');
    }
    await receipt.save(edited, () {});
  }

  Future<CardTemplateEditorDocument> _renameCapturedSqliteField(
    _SqliteTemplateSaveReceipt receipt,
    models.FieldRenameProposal confirmed,
    VoidCallback verifyRoute,
  ) async {
    // The field token is intentionally invalidated by this operation at the
    // first actual write. Old source authorization is checked only before
    // dispatch; subsequent checks bind the actual owner and pure UI route.
    void verifyOwnerAndRoute() {
      verifyRoute();
      if (!identical(receipt.issuer, this) || !receipt.currentOwner()) {
        throw StateError('The note type collection changed.');
      }
    }
    void verifyInitialSource() {
      verifyOwnerAndRoute();
      if (!receipt.isCurrent || confirmed.notetypeId.value != receipt.source.id) {
        throw StateError('The field source changed; reload before renaming.');
      }
    }

    verifyInitialSource();
    var attempted = false;
    var confirmedCommit = false;
    void invalidate() {
      _sqliteTemplateGenerationsFor(receipt.owner)[receipt.source.id] = Object();
      receipt.invalidated = true;
      if (receipt.currentOwner()) {
        _sqliteTemplateNotetypeSnapshots.remove(receipt.source.id);
        ++_searchGeneration;
        _cachedRequest = null;
      }
    }
    try {
      return await collections.withCapturedSqliteCollection(
        receipt.profile, receipt.owner, (owner) async {
          verifyInitialSource();
          final result = await owner.renameEditorField(
            source: receipt.source,
            confirmed: confirmed,
            verifyOwner: verifyOwnerAndRoute,
            onMutationAttempted: () {
              verifyInitialSource();
              attempted = true;
            },
          );
          confirmedCommit = attempted;
          verifyOwnerAndRoute();
          if (result.id != receipt.source.id ||
              !result.fieldStructure.isCurrent ||
              result.notetype.fields[confirmed.fieldOrdinal].config.id != confirmed.fieldId ||
              result.notetype.fields[confirmed.fieldOrdinal].name != confirmed.newName) {
            throw const CardTemplateFieldRenameUnconfirmed(
              'The actual field rename readback did not match.',
            );
          }
          if (attempted) invalidate();
          _sqliteTemplateNotetypeSnapshots[result.id] =
              models.Notetype.fromProto(result.notetype.toProto().deepCopy());
          return receipt.documentFor(result);
        },
      );
    } on SqliteFieldRenameUnconfirmed catch (error) {
      invalidate();
      throw CardTemplateFieldRenameUnconfirmed(error);
    } on CardTemplateFieldRenameUnconfirmed {
      invalidate();
      rethrow;
    } on Object catch (error) {
      if (confirmedCommit) {
        invalidate();
        throw CardTemplateFieldRenameUnconfirmed(error);
      }
      // Storage distinguishes a known real rollback from an unconfirmed
      // commit. A caller/route failure after storage already returned a
      // committed result is handled above when validating readback.
      if (attempted && !receipt.source.fieldStructure.isCurrent) {
        invalidate();
      }
      rethrow;
    }
  }

  bool _sameSqliteTemplateEditorValues(
    models.Notetype original,
    CardTemplateEditorDocument edited,
  ) => original.config.css == edited.styling &&
      original.templates.length == edited.templates.length &&
      original.templates.indexed.every((entry) {
        final (index, template) = entry;
        final draft = edited.templates[index];
        return draft.sourceOrdinal == index &&
            draft.name == template.name &&
            draft.question == template.config.qFormat &&
            draft.answer == template.config.aFormat &&
            (draft.browserQ == null || draft.browserQ == template.config.qFormatBrowser) &&
            (draft.browserA == null || draft.browserA == template.config.aFormatBrowser) &&
            (draft.deck == null || draft.deck == template.config.targetDeckId);
      });

  Future<CardTemplateEditorDocument> _saveCapturedSqliteTemplate(
    _SqliteTemplateSaveReceipt receipt,
    CardTemplateEditorDocument edited,
    VoidCallback verifyRoute,
  ) async {
    void verify() {
      if (!receipt.owner.templateEditorSourceUsable) {
        throw const CardTemplateSqliteSaveUnconfirmed(
          'Close and reopen the collection before editing templates.',
        );
      }
      if (!identical(receipt.issuer, this) ||
          !identical(edited.sqliteSave, receipt) ||
          edited.notetypeId != receipt.source.id ||
          !receipt.isCurrent) {
        throw StateError('The note type changed; reload before saving.');
      }
      verifyRoute();
    }

    var attempted = false;
    void invalidateAfterWrite() {
      _sqliteTemplateGenerationsFor(receipt.owner)[receipt.source.id] = Object();
      if (receipt.currentOwner()) {
        _sqliteTemplateNotetypeSnapshots.remove(receipt.source.id);
        ++_searchGeneration;
        _cachedRequest = null;
      }
    }

    verify();
    try {
      return await collections.withCapturedSqliteCollection(
        receipt.profile,
        receipt.owner,
        (owner) async {
          verify();
          final original = receipt.source.notetype;
          final observed = await owner.captureTemplateEditorSource(
            receipt.source.id, verifyOwner: verify,
          );
          verify();
          if (!receipt.source.sameSourceAs(observed)) {
            receipt.invalidated = true;
            throw StateError('The note type changed; reload before saving.');
          }
          if (edited.notetypeName != original.name ||
              edited.isCloze != original.isCloze ||
              !listEquals(edited.fieldNames,
                  original.fields.map((field) => field.name).toList())) {
            throw StateError('The template editor field schema changed.');
          }
          if (_sameSqliteTemplateEditorValues(original, edited)) {
            // The exact source was checked under a real read lock. Do not
            // enter a generic no-op undo operation which would clear redo.
            return receipt.documentFor(observed);
          }
          final updated = _editedSqliteType(original, edited);
          final mapping = edited.templates
              .map((t) => t.sourceOrdinal ?? -1)
              .toList();
          final admission = SqliteTemplateSaveAdmission(
            source: receipt.source,
            verifyOwner: verify,
            onMutationAttempted: () => attempted = true,
          );
          if (mapping.length != original.templates.length ||
              mapping.indexed.any(
                (e) =>
                    e.$1 != e.$2 ||
                    original.templates[e.$1].name != edited.templates[e.$1].name,
              )) {
            await owner.restructureEditorTemplates(
              original, updated, mapping, admission: admission,
            );
          } else {
            await owner.updateNotetypeTemplateFormats(
              expected: original,
              edited: updated,
              admission: admission,
            );
          }
          verify();
          final saved = await owner.captureTemplateEditorSource(
            receipt.source.id, verifyOwner: verify,
          );
          verify();
          if (attempted) {
            if (!admission.matchesCommittedReadback(saved)) {
              throw StateError('Saved template source changed before confirmation.');
            }
          } else if (!receipt.source.sameSourceAs(saved)) {
            // A returned no-op cannot be used as proof of a different source.
            throw StateError('The note type changed; reload before saving.');
          }
          _verifyCoreTemplateReadback(
            original.toProto(), updated.toProto(), saved.notetype.toProto(),
          );
          if (attempted) invalidateAfterWrite();
          _sqliteTemplateNotetypeSnapshots[receipt.source.id] =
              models.Notetype.fromProto(saved.notetype.toProto().deepCopy());
          return receipt.documentFor(saved);
        },
      );
    } on Object catch (error) {
      if (attempted || error is SqliteTemplateSourceUnconfirmed) {
        invalidateAfterWrite();
        throw CardTemplateSqliteSaveUnconfirmed(error);
      }
      rethrow;
    }
  }

  CardTemplateEditorDocument _coreTemplateDocument(
    notetypes_proto.Notetype source,
    CoreBackendTransport owner,
    String path,
    bool Function() currentOwner,
  ) {
    final id = source.id;
    final generations = _coreTemplateGenerationsFor(owner);
    final generation = generations.putIfAbsent(id, Object.new);
    final receipt = _CoreTemplateSaveReceipt(
      issuer: this,
      id: id,
      owner: owner,
      path: path,
      source: source,
      current: () =>
          currentOwner() &&
          identical(generation, generations[id]),
      currentOwner: currentOwner,
    );
    _templateNotetypeSnapshots[id] = source.deepCopy();
    return CardTemplateEditorDocument(
      notetypeId: id,
      isCloze:
          source.config.kind == notetypes_proto.Notetype_Config_Kind.KIND_CLOZE,
      notetypeName: source.name,
      styling: source.config.css,
      fieldNames: source.fields.map((field) => field.name).toList(),
      coreSave: receipt,
      sortField: isCoreSortFieldTypeSupported(source)
          ? _CoreTemplateSortFieldPort(receipt, source)
          : null,
      canManageTemplates:
          source.config.kind ==
          notetypes_proto.Notetype_Config_Kind.KIND_NORMAL,
      canRestoreStock:
          source.config.originalStockKind !=
          notetypes_proto
              .StockNotetype_OriginalStockKind
              .ORIGINAL_STOCK_KIND_UNKNOWN,
      templates: [
        for (final (index, template) in source.templates.indexed)
          CardTemplateEditorTemplate(
            name: template.name,
            question: template.config.qFormat,
            deck: template.config.targetDeckId,
            browserQ: template.config.qFormatBrowser,
            browserA: template.config.aFormatBrowser,
            answer: template.config.aFormat,
            sourceOrdinal: index,
          ),
      ],
    );
  }

  Future<CardTemplateEditorDocument> _saveCapturedCoreTemplate(
    _CoreTemplateSaveReceipt receipt,
    CardTemplateEditorDocument edited,
    VoidCallback verifyRoute,
  ) {
    void verify() {
      if (!identical(receipt.issuer, this) ||
          !identical(edited.coreSave, receipt) ||
          edited.notetypeId != receipt.id ||
          !receipt.isCurrent) {
        throw StateError('The note type changed; reload before saving.');
      }
      verifyRoute();
    }

    verify();
    return collections.withCoreCollection((backend, path) async {
      verify();
      if (!identical(backend, receipt.owner) || path != receipt.path) {
        throw StateError('Template collection changed');
      }
      final services = _coreServicesFor(backend);
      final original = notetypes_proto.Notetype.fromBuffer(receipt.source);
      final actual = await services.getNotetype(receipt.id);
      verify();
      if (!listEquals(actual.writeToBuffer(), receipt.source)) {
        receipt.invalidated = true;
        throw StateError('The note type changed; reload before saving.');
      }
      final updated = applyCardTemplateEditorDocumentToNotetype(
        source: original,
        edited: edited,
      );
      for (final (index, t) in updated.templates.indexed) {
        final ord = edited.templates[index].sourceOrdinal;
        // Core uses the previous ordinal for its card migration.
        if (ord == null) {
          t.clearOrd();
        } else {
          t.ord = generic.UInt32(val: ord);
        }
        final deckId = t.config.targetDeckId;
        if (ord != null &&
            original.templates[ord].config.targetDeckId == deckId) {
          continue;
        }
        if (deckId != Int64.ZERO) {
          final deck = await services.getDeck(deckId);
          verify();
          if (!deck.hasNormal()) throw StateError('Invalid template deck');
        }
      }
      verify();
      // From here on, even an exception can mean Core already committed.
      // Invalidate all old receipts (including other displayed editors) on
      // either confirmed success or an unconfirmed outcome.
      _coreCanUndoNoteUpdate = false;
      try {
        await services.updateNotetype(updated);
        verify();
        final saved = await services.getNotetype(receipt.id);
        verify();
        _verifyCoreTemplateReadback(original, updated, saved);
        _coreTemplateGenerationsFor(receipt.owner)[receipt.id] = Object();
        return _coreTemplateDocument(
          saved,
          receipt.owner,
          receipt.path,
          receipt.currentOwner,
        );
      } on Object catch (error) {
        _coreTemplateGenerationsFor(receipt.owner)[receipt.id] = Object();
        _templateNotetypeSnapshots.remove(receipt.id);
        throw CardTemplateCoreSaveUnconfirmed(error);
      }
    }, exclusive: true);
  }

  Future<CardTemplateEditorDocument> _changeCapturedCoreSortField(
    _CoreTemplateSaveReceipt receipt,
    int ordinal,
    VoidCallback verifyRoute,
    CoreSortProgress progress,
    VoidCallback dispatching,
  ) async {
    void verifyOwner() {
      if (!identical(receipt.issuer, this) || !receipt.isCurrent) {
        throw const CardTemplateCoreSortRejected(
          'The note type changed. Reload before sorting.',
        );
      }
    }

    void verify() {
      verifyOwner();
      verifyRoute();
    }

    var attempted = false;
    void invalidate() {
      _coreTemplateGenerationsFor(receipt.owner)[receipt.id] = Object();
      if (receipt.currentOwner()) {
        _templateNotetypeSnapshots.remove(receipt.id);
        ++_searchGeneration;
        _cachedRequest = null;
      }
    }
    verify();
    try {
      return await collections.withCoreCollection((backend, actualPath) async {
        verify();
        if (!identical(backend, receipt.owner) || actualPath != receipt.path) {
          throw const CardTemplateCoreSortRejected('The collection changed.');
        }
        final services = _coreServicesFor(backend);
        final original = notetypes_proto.Notetype.fromBuffer(receipt.source);
        if (!isCoreSortFieldTypeSupported(original) ||
            ordinal < 0 ||
            ordinal >= original.fields.length) {
          throw const CardTemplateCoreSortRejected(
            'This sort field is not supported for safe Core sorting.',
          );
        }
        final preflight = CoreSortFieldPreflight(
          backend: backend,
          pathName: actualPath,
          verifyOwner: verifyOwner,
          verify: verify,
          progress: progress,
        );
        Future<notetypes_proto.Notetype> fresh() async {
          verify();
          final type = await services.getNotetype(receipt.id);
          verify();
          if (!listEquals(type.writeToBuffer(), receipt.source)) {
            receipt.invalidated = true;
            throw const CardTemplateCoreSortRejected(
              'The note type changed. Reload before sorting.',
            );
          }
          return type;
        }

        final current = await fresh();
        await preflight.verifyPhysicalOwner();
        verify();
        // Same ordinal is only a fresh read. Preserve the existing generation
        // so other unchanged documents remain valid.
        if (ordinal == current.config.sortFieldIdx) {
          await preflight.verifySchemaForDispatch();
          verify();
          await preflight.verifyType(current);
          verify();
          return _coreTemplateDocument(
            current, receipt.owner, receipt.path, receipt.currentOwner,
          );
        }
        await preflight.capture(current, ordinal);
        verify();
        await preflight.verifyPhysicalOwner();
        verify();
        final finalSource = await fresh();
        await preflight.verifySchemaForDispatch();
        verify();
        await preflight.verifyType(finalSource);
        verify();
        final updated = finalSource.deepCopy();
        if (ordinal == 0) {
          updated.config.clearSortFieldIdx();
        } else {
          updated.config.sortFieldIdx = ordinal;
        }
        // Check the actual old modification/schema/note stamps before
        // switching the UI to the dispatch state.
        preflight.verifyDispatchClock(DateTime.now().millisecondsSinceEpoch);
        // Cancellation is allowed until this point. The callback switches
        // the inline UI to its non-cancellable dispatch/readback state.
        dispatching();
        verify();
        final start = DateTime.now().millisecondsSinceEpoch;
        preflight.verifyDispatchClock(start);
        _coreCanUndoNoteUpdate = false;
        try {
          attempted = true;
          await services.updateNotetype(updated);
          verify();
          final end = DateTime.now().millisecondsSinceEpoch;
          final saved = await services.getNotetype(receipt.id);
          verify();
          final exact = updated.deepCopy()
            ..mtimeSecs = saved.mtimeSecs
            ..usn = saved.usn;
          if (!listEquals(saved.writeToBuffer(), exact.writeToBuffer())) {
            throw StateError('The Core sort type readback differs.');
          }
          await preflight.confirm(saved, ordinal, start, end);
          verify();
          _coreTemplateGenerationsFor(receipt.owner)[receipt.id] = Object();
          if (receipt.currentOwner()) {
            ++_searchGeneration;
            _cachedRequest = null;
          }
          return _coreTemplateDocument(
            saved, receipt.owner, receipt.path, receipt.currentOwner,
          );
        } on Object catch (_) {
          // A dispatched operation may already have committed; never replay
          // an old Save or Sort receipt, even if the response was lost.
          invalidate();
          throw const CardTemplateCoreSortUnconfirmed();
        }
      }, exclusive: true);
    } on CardTemplateCoreSortUnconfirmed {
      rethrow;
    } on CardTemplateCoreSortRejected {
      if (attempted) {
        invalidate();
        throw const CardTemplateCoreSortUnconfirmed();
      }
      rethrow;
    } on CoreSortFieldRejected catch (error) {
      if (attempted) {
        invalidate();
        throw const CardTemplateCoreSortUnconfirmed();
      }
      throw CardTemplateCoreSortRejected(error.message);
    } on Object {
      if (attempted) {
        invalidate();
        throw const CardTemplateCoreSortUnconfirmed();
      }
      throw const CardTemplateCoreSortRejected(
        'The collection could not be checked safely. No changes were attempted.',
      );
    }
  }

  void _verifyCoreTemplateReadback(
    notetypes_proto.Notetype original,
    notetypes_proto.Notetype updated,
    notetypes_proto.Notetype saved,
  ) {
    // Core recomputes requirements and assigns modification metadata and
    // destination ordinals. Do not permit a change to the field schema,
    // sort index, or any other requested template configuration.
    final expectedConfig = updated.config.deepCopy();
    final savedConfig = saved.config.deepCopy();
    // Core's prost encoding omits default non-optional proto3 scalars.
    // An ordinary editor can explicitly clear CSS or template overrides.
    // Compare these requested scalar values without conflating their wire
    // presence with the schema's actual optional fields.
    if (expectedConfig.css.isEmpty) expectedConfig.clearCss();
    if (savedConfig.css.isEmpty) savedConfig.clearCss();
    expectedConfig.reqs
      ..clear()
      ..addAll(saved.config.reqs);
    if (saved.id != original.id ||
        saved.name != original.name ||
        !listEquals(saved.fields, original.fields) ||
        !listEquals(
          savedConfig.writeToBuffer(),
          expectedConfig.writeToBuffer(),
        ) ||
        saved.templates.length != updated.templates.length) {
      throw StateError(
        'Saved note type or field schema did not match the editor.',
      );
    }
    for (final (index, template) in saved.templates.indexed) {
      final expected = updated.templates[index];
      final expectedConfig = _canonicalEditorTemplateConfig(expected.config);
      final actualConfig = _canonicalEditorTemplateConfig(template.config);
      if (!template.hasOrd() ||
          template.ord.val != index ||
          template.name.trim() != expected.name.trim() ||
          !listEquals(
            actualConfig.writeToBuffer(),
            expectedConfig.writeToBuffer(),
          )) {
        throw StateError(
          'Saved template format or position did not match the editor.',
        );
      }
    }
  }

  notetypes_proto.Notetype_Template_Config _canonicalEditorTemplateConfig(
    notetypes_proto.Notetype_Template_Config source,
  ) {
    final config = source.deepCopy();
    if (config.qFormat.isEmpty) config.clearQFormat();
    if (config.aFormat.isEmpty) config.clearAFormat();
    if (config.qFormatBrowser.isEmpty) config.clearQFormatBrowser();
    if (config.aFormatBrowser.isEmpty) config.clearAFormatBrowser();
    if (config.targetDeckId == Int64.ZERO) config.clearTargetDeckId();
    return config;
  }

  Future<CardTemplateEditorPreview> _previewCapturedCloze(
    CollectionSqliteStorage storage,
    models.Notetype source,
    models.Notetype updated,
    CardTemplateEditorDocument edited,
    int templateIndex,
    VoidCallback verify,
  ) async {
    verify();
    if (templateIndex != 0) {
      throw RangeError.index(templateIndex, edited.templates);
    }
    final noteQuery =
        'SELECT CAST(id AS TEXT) FROM notes WHERE mid = ${edited.notetypeId} ORDER BY id LIMIT 1';
    final exists = await storage.queryExists(noteQuery);
    verify();
    final models.Note note;
    if (exists) {
      final id = Int64.parseInt(await storage.queryString(noteQuery));
      verify();
      final stored = await storage.getNote(id);
      verify();
      if (stored == null || stored.notetypeId != edited.notetypeId) {
        throw StateError('The Cloze preview note changed');
      }
      note = stored;
    } else {
      note = models.Note.newNote(source, randomU64: () => BigInt.one);
      for (final (i, field) in source.fields.indexed) {
        final label = '(${htmlEscape.convert(field.name)})';
        final cloze = edited.templates.single.question.contains(
          'cloze:${field.name}}}',
        );
        note.setField(i, cloze ? '{{c1::$label}}' : label);
      }
    }
    final ordinal = note.id == Int64.ZERO
        ? 0
        : await storage.queryInt(
            'SELECT COALESCE(MIN(ord),0) FROM cards WHERE nid = ${note.id}',
          );
    verify();
    _checkSample(edited, templateIndex, ordinal);
    final card = models.Card(
      noteId: note.id,
      deckId: Int64.ONE,
      templateIdx: ordinal,
    );
    final rendered = const models.BrowserCardTemplateRenderer().render(
      note: note,
      card: card,
      notetype: updated,
      useBrowserFormats: false,
      prettifyAv: false,
      rejectCustomFilters: true,
      includeFrontSide: true,
      frontSideContent: (q) =>
          reviewerFrontSideContent(q, css: edited.styling, ordinal: ordinal),
    );
    if (!rendered.isAvailable) {
      throw UnsupportedError(
        'The existing SQLite preview renderer cannot render this template (${rendered.unavailableReason}).',
      );
    }
    verify();
    return CardTemplateEditorPreview(
      cardNumber: ordinal + 1,
      question: rendered.questionHtml!,
      answer: rendered.answerHtml!,
      styling: edited.styling,
    );
  }

  @override
  Future<CardTemplateEditorPreview> previewNotetypeTemplate(
    CardTemplateEditorDocument edited,
    int templateIndex,
  ) async {
    if (!collections.coreOwnsCollection) {
      if (templateIndex < 0 || templateIndex >= edited.templates.length) {
        throw RangeError.index(
          templateIndex,
          edited.templates,
          'templateIndex',
        );
      }
      final types = await _storage.getNotetypesByIds([
        models.NotetypeId(edited.notetypeId),
      ]);
      if (types.isEmpty) {
        throw StateError('Note type ${edited.notetypeId} does not exist.');
      }
      final source = types.single;
      final updated = _editedSqliteType(source, edited);
      final noteQuery =
          'SELECT CAST(id AS TEXT) FROM notes WHERE mid = ${edited.notetypeId} ORDER BY id LIMIT 1';
      final note = await _storage.queryExists(noteQuery)
          ? (await _storage.getNote(
              Int64.parseInt(await _storage.queryString(noteQuery)),
            ))!
          : models.Note.newNote(source, randomU64: () => BigInt.one);
      if (note.id == Int64.ZERO) {
        // Match Core fillEmpty without inserting a synthetic sample into SQLite.
        for (final (i, field) in source.fields.indexed) {
          final label = '(${htmlEscape.convert(field.name)})';
          final cloze =
              source.isCloze &&
              edited.templates[templateIndex].question.contains(
                'cloze:${field.name}}}',
              );
          note.setField(i, cloze ? '{{c1::$label}}' : label);
        }
      }
      // Cloze ordinals index deletions, not the single template.
      final ordinal = source.isCloze && note.id != Int64.ZERO
          ? await _storage.queryInt(
              'SELECT COALESCE(MIN(ord),0) FROM cards WHERE nid = ${note.id}',
            )
          : templateIndex;
      _checkSample(edited, templateIndex, ordinal);
      final card = models.Card(
        noteId: note.id,
        deckId: Int64.ONE,
        templateIdx: ordinal,
      );
      final rendered = const models.BrowserCardTemplateRenderer().render(
        note: note,
        card: card,
        notetype: updated,
        useBrowserFormats: false,
        // Preserve raw sound markers just like renderUncommittedCard.
        prettifyAv: false,
        rejectCustomFilters: true,
        includeFrontSide: true,
        frontSideContent: (q) =>
            reviewerFrontSideContent(q, css: edited.styling, ordinal: ordinal),
      );
      if (!rendered.isAvailable) {
        throw UnsupportedError(
          'The existing SQLite preview renderer cannot render this template '
          '(${rendered.unavailableReason}).',
        );
      }
      return CardTemplateEditorPreview(
        cardNumber: ordinal + 1,
        question: rendered.questionHtml!,
        answer: rendered.answerHtml!,
        styling: edited.styling,
      );
    }
    if (templateIndex < 0 || templateIndex >= edited.templates.length) {
      throw RangeError.index(templateIndex, edited.templates, 'templateIndex');
    }
    final source = _templateNotetypeSnapshots[edited.notetypeId];
    if (source == null || source.templates.isEmpty) {
      throw StateError('The note type template is unavailable for preview.');
    }
    final templateDraft = edited.templates[templateIndex];
    final sourceOrdinal = templateDraft.sourceOrdinal;
    final template =
        sourceOrdinal != null &&
            sourceOrdinal >= 0 &&
            sourceOrdinal < source.templates.length
        ? source.templates[sourceOrdinal].deepCopy()
        : notetypes_proto.Notetype_Template(
            config: notetypes_proto.Notetype_Template_Config(),
          );
    template
      ..ord = generic.UInt32(val: templateIndex)
      ..name = templateDraft.name
      ..config.qFormat = templateDraft.question
      ..config.aFormat = templateDraft.answer;
    final samples = await _core.searchNotes('mid:${edited.notetypeId}');
    final note = samples.ids.isEmpty
        ? await _core.newNote(edited.notetypeId)
        : await _core.getNote(samples.ids.first);
    if (note.notetypeId != edited.notetypeId) {
      throw StateError('Preview sample changed');
    }
    var ordinal = templateIndex;
    if (source.config.kind == notetypes_proto.Notetype_Config_Kind.KIND_CLOZE &&
        samples.ids.isNotEmpty) {
      final cards = await _core.cardsOfNote(note.id);
      if (cards.cids.isNotEmpty) {
        ordinal = (await _core.getCard(cards.cids.first)).templateIdx;
      }
    }
    _checkSample(edited, templateIndex, ordinal);
    final result = await _core.renderUncommittedCard(
      rendering_proto.RenderUncommittedCardRequest(
        note: note,
        cardOrd: ordinal,
        template: template,
        fillEmpty: samples.ids.isEmpty,
      ),
    );
    final sides = coreStudySides(
      result.questionNodes,
      result.answerNodes,
      css: edited.styling,
      ordinal: ordinal,
    );
    return CardTemplateEditorPreview(
      cardNumber: ordinal + 1,
      question: sides.question,
      answer: sides.answer,
      // Core renders the stored note type, while this editor may have
      // unsaved CSS changes. Apply the current draft stylesheet in preview.
      styling: edited.styling,
    );
  }

  models.Notetype _editedSqliteType(
    models.Notetype source,
    CardTemplateEditorDocument edited,
  ) {
    if (edited.notetypeName != source.name) {
      throw StateError('Unexpected note type rename');
    }
    return models.Notetype.fromProto(
      applyCardTemplateEditorDocumentToNotetype(
        source: source.toProto(),
        edited: edited,
      ),
    );
  }

  models.Notetype? _stockFor(models.Notetype source) {
    final names = editorStockNames(_l10n);
    for (final build in [
      models.StockNotetypeFactory.basic,
      models.StockNotetypeFactory.basicTyping,
      models.StockNotetypeFactory.basicAndReversed,
      models.StockNotetypeFactory.basicOptionalReversed,
      models.StockNotetypeFactory.cloze,
      models.StockNotetypeFactory.imageOcclusion,
    ]) {
      final stock = build(names: names, randomU64: () => BigInt.one);
      if (stock.config.originalStockKind == source.config.originalStockKind &&
          // A restoration must not guess which extra cards to delete.
          // Remove them explicitly in the template editor first.
          source.templates.length <= stock.templates.length &&
          stock.fields.length == source.fields.length &&
          stock.fields.indexed.every(
            (e) => e.$2.name == source.fields[e.$1].name,
          )) {
        final unmatched = source.templates
            .where((t) => !stock.templates.any((e) => e.name == t.name))
            .length;
        if (unmatched > 0 &&
            stock.templates.length - source.templates.length + unmatched > 1) {
          return null;
        }
        return stock;
      }
    }
    return null;
  }

  Future<CardTemplateEditorDocument> _restoreCapturedSqliteStock(
    _SqliteTemplateSaveReceipt receipt,
    VoidCallback verifyRoute,
  ) async {
    void verify() {
      if (!receipt.owner.templateEditorSourceUsable) {
        throw const CardTemplateSqliteSaveUnconfirmed(
          'Close and reopen the collection before restoring templates.',
        );
      }
      if (!identical(receipt.issuer, this) || !receipt.isCurrent) {
        throw StateError('The note type changed; reload before restoring.');
      }
      verifyRoute();
    }

    verify();
    late final CardTemplateEditorDocument fresh;
    try {
      fresh = await collections.withCapturedSqliteCollection(
      receipt.profile,
      receipt.owner,
      (owner) async {
        verify();
        final actual = await owner.captureTemplateEditorSource(
          receipt.source.id, verifyOwner: verify,
        );
        verify();
        if (!receipt.source.sameSourceAs(actual)) {
          receipt.invalidated = true;
          throw StateError('The note type changed; reload before restoring.');
        }
        return receipt.documentFor(actual);
      },
      );
    } on SqliteTemplateSourceUnconfirmed catch (error) {
      receipt.invalidated = true;
      throw CardTemplateSqliteSaveUnconfirmed(error);
    }
    verify();
    final freshReceipt = fresh.sqliteSave as _SqliteTemplateSaveReceipt;
    final snapshot = freshReceipt.source.notetype;
    final stock = _stockFor(snapshot);
    if (stock == null) throw UnsupportedError('No compatible stock template');
    final used = <int>{};
    final ordinals = [
      for (final t in stock.templates)
        snapshot.templates.indexWhere((e) => e.name == t.name),
    ];
    used.addAll(ordinals.where((i) => i >= 0));
    final spare = [
      for (var i = 0; i < snapshot.templates.length; i++)
        if (!used.contains(i)) i,
    ];
    final edited = fresh.copyWith(
      styling: stock.config.css,
      templates: [
        for (final (i, t) in stock.templates.indexed)
          CardTemplateEditorTemplate(
            name: snapshot.isCloze ? snapshot.templates.single.name : t.name,
            question: t.config.qFormat,
            deck: t.config.targetDeckId,
            browserQ: t.config.qFormatBrowser,
            browserA: t.config.aFormatBrowser,
            answer: t.config.aFormat,
            sourceOrdinal: ordinals[i] >= 0
                ? ordinals[i]
                : spare.isEmpty ? null : spare.removeAt(0),
          ),
      ],
    );
    verify();
    // The first runtime/storage lease is released; the normal bound Save
    // independently admits this exact fresh source under its own lease.
    return freshReceipt.save(edited, verifyRoute);
  }

  @override
  Future<void> restoreNotetypeToStock(Int64 notetypeId) async {
    if (!collections.coreOwnsCollection) {
      final fresh = await loadNotetypeTemplates(notetypeId);
      final receipt = fresh.sqliteSave;
      if (receipt is! _SqliteTemplateSaveReceipt ||
          !identical(receipt.issuer, this)) {
        throw StateError('Missing authenticated template source.');
      }
      await receipt.restoreStock(() {});
      return;
    }
    final source = _templateNotetypeSnapshots[notetypeId];
    if (source == null ||
        source.config.originalStockKind ==
            notetypes_proto
                .StockNotetype_OriginalStockKind
                .ORIGINAL_STOCK_KIND_UNKNOWN) {
      throw UnsupportedError('This note type has no known stock template.');
    }
    await _core.restoreNotetypeToStock(
      notetypes_proto.RestoreNotetypeToStockRequest(
        notetypeId: notetypes_proto.NotetypeId(ntid: notetypeId),
      ),
    );
    _templateNotetypeSnapshots.remove(notetypeId);
    _coreCanUndoNoteUpdate = false;
  }

  @override
  Future<NewNoteEditorDraft> changeNewNoteTypeWithFieldReceipt({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
    NoteEditorDraftMedia? media,
  }) async {
    final old = _requireFieldReceipt(draft.content.fieldStructure, draft.notetypeId);
    void verify() {
      verifyRoute();
      if (!old.isCurrent || !identical(old.owner, draft.owner) ||
          (media != null && !identical(media.owner, old.owner))) {
        throw StateError('The draft field identity changed.');
      }
    }
    verify();
    if (notetypeId == draft.notetypeId) return draft;
    return collections.withCapturedSqliteCollection(old.profile, old.owner, (storage) async {
      verify();
      final target = await storage.captureTemplateEditorSource(notetypeId, verifyOwner: verify);
      verify();
      final next = _SqliteEditorFieldReceipt(
        issuer: this, source: target.fieldStructure, owner: old.owner,
        profile: old.profile, currentOwner: old.currentOwner,
      );
      void checkBoth() {
        verify();
        if (!next.isCurrent) throw StateError('The target fields changed.');
        if (media != null) _checkNoDraftImagesForConversion(storage, media, fields);
      }
      return _changeSqliteNewNoteType(
        storage: storage, owner: old.owner, draft: draft, notetypeId: notetypeId,
        fields: fields, tags: tags, beforeEditorDefaults: checkBoth,
        originalFieldReceipt: old, targetFieldReceipt: next,
      );
    });
  }

  @override
  Future<NewNoteEditorDraft> changeNewNoteType({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
  }) async {
    final owner = draft.owner ?? _draftOwner;
    final fieldInputLifecycle = _captureFieldInputLifecycle();
    _checkDraftOwner(owner);
    if (collections.coreOwnsCollection) {
      if (notetypeId == draft.notetypeId) return draft;
      final duplicateCheck = _captureCoreDuplicateCheck(prior: draft);
      final notetype = await _core.getNotetype(notetypeId);
      final imageFieldIndex = await _imageOcclusionImageFieldIndex(notetype.id);
      final note = await _core.newNote(notetypeId);
      note.fields
        ..clear()
        ..addAll(models.fixNoteFieldCount(fields, notetype.fields.length));
      note.tags
        ..clear()
        ..addAll(tags);
      final types = await _core.getNotetypeNames();
      final availableTags = await _core.getAllTags();
      _checkDraftOwner(owner);
      final advisory =
          note.id == Int64.ZERO &&
              note.notetypeId == notetypeId &&
              notetype.id == notetypeId &&
              note.fields.length == notetype.fields.length
          ? duplicateCheck?.call(notetype)
          : null;
      return NewNoteEditorDraft(
        owner: owner,
        duplicateCheck: advisory,
        stickyFields: {
          for (final field in notetype.fields.indexed)
            if (field.$2.config.sticky) field.$1,
        },
        notetypeId: notetypeId,
        deckId: draft.deckId,
        deckName: draft.deckName,
        coreNote: note,
        noteTypes: _sortedCoreNoteTypes(
          types.entries.map(
            (type) => NewNoteEditorNoteType(id: type.id, name: type.name),
          ),
        ),
        content: NoteEditorContent(
          labels: notetype.fields.map((field) => field.name).toList(),
          fieldInputLocales: [
            for (final field in notetype.fields)
              noteFieldInputLocale(field.config.other),
          ],
          fieldInputIds: [for (final field in notetype.fields) field.config.id],
          fieldInputLifecycle: fieldInputLifecycle,
          duplicateProvenance: advisory?.provenance,
          values: note.fields,
          tags: tags,
          availableTags: availableTags.vals,
          isCloze:
              notetype.config.kind ==
              notetypes_proto.Notetype_Config_Kind.KIND_CLOZE,
          isImageOcclusion: imageFieldIndex != null,
          imageFieldIndex: imageFieldIndex,
        ),
      );
    }
    return _changeSqliteNewNoteType(
      storage: _storage,
      owner: owner,
      draft: draft,
      notetypeId: notetypeId,
      fields: fields,
      tags: tags,
    );
  }

  Future<NewNoteEditorDraft> _changeSqliteNewNoteType({
    required CollectionSqliteStorage storage,
    required Object? owner,
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
    void Function()? beforeEditorDefaults,
    _SqliteEditorFieldReceipt? originalFieldReceipt,
    _SqliteEditorFieldReceipt? targetFieldReceipt,
  }) async {
    if (notetypeId == draft.notetypeId) return draft;
    if ((originalFieldReceipt == null) != (targetFieldReceipt == null)) {
      throw StateError('Incomplete draft field identity.');
    }
    final duplicateCheck = _captureSqliteDuplicateCheck(prior: draft);
    final fieldInputLifecycle = _captureFieldInputLifecycle();
    models.Deck withDefault(models.Deck deck) {
      final common =
          deck_proto.Deck_Common.fromBuffer(deck.common.writeToBuffer())
            ..other = utf8.encode(
              _encodeDeckOtherWithNumericMid(deck.common.other, notetypeId),
            );
      return models.Deck(
        id: deck.id,
        name: deck.name,
        mtimeSecs: deck.mtimeSecs,
        usn: deck.usn,
        common: common,
        kind: deck.kind,
      );
    }

    final models.Notetype notetype;
    if (beforeEditorDefaults == null) {
      final types = await storage.getNotetypesByIds([
        models.NotetypeId(notetypeId),
      ]);
      if (types.isEmpty) throw StateError('Note type does not exist.');
      notetype = types.single;
      // Preserve the stock, non-draft editor behavior.
      await storage.writeCollectionConfigInt64('curModel', notetypeId);
      final currentDeck = storage.decks.getDeck(storage.currentDeckId);
      if (currentDeck != null) {
        storage.decks.updateDeck(withDefault(currentDeck));
        await storage.flushPendingWrites();
      }
    } else {
      notetype = await storage.writeDraftEditorTypeDefaults(
        notetypeId,
        beforeEditorWrite: beforeEditorDefaults,
        withNotetypeDefault: withDefault,
        originalTypeId: originalFieldReceipt?.source.id,
        fieldAdmission: originalFieldReceipt == null ? null : SqliteEditorFieldAdmission(
          sources: [originalFieldReceipt.source, targetFieldReceipt!.source],
          verifyOwner: beforeEditorDefaults,
        ),
      );
      beforeEditorDefaults();
    }

    var deckId = draft.deckId;
    if (storage.readCollectionConfig('addToCur') == false) {
      final rememberedDeckId = storage.readCollectionConfigInt64(
        '_nt_${notetype.id.value}_lastDeck',
      );
      final rememberedDeck = rememberedDeckId == null
          ? null
          : storage.decks.getDeck(rememberedDeckId);
      if (rememberedDeckId != null && rememberedDeck?.configId != null) {
        deckId = rememberedDeckId;
      }
    }

    final note = models.Note.newNote(
      notetype,
      randomU64: () {
        final random = Random.secure();
        return (BigInt.from(random.nextInt(0x100000000)) << 32) |
            BigInt.from(random.nextInt(0x100000000));
      },
    );
    note.fieldsMut()
      ..clear()
      ..addAll(models.fixNoteFieldCount(fields, notetype.fields.length));
    note.tags
      ..clear()
      ..addAll(tags);
    _checkDraftOwner(owner);
    final types = _sortedNewNoteTypes(
      await storage.getNotetypesByIds(await storage.getAllNotetypeIds()),
    );
    beforeEditorDefaults?.call();
    _checkDraftOwner(owner);
    final advisory = duplicateCheck?.call(notetype);
    return NewNoteEditorDraft(
      owner: owner,
      duplicateCheck: advisory,
      stickyFields: {
        for (final field in notetype.fields.indexed)
          if (field.$2.config.sticky) field.$1,
      },
      notetypeId: notetype.id.value,
      deckId: deckId,
      deckName: storage.decks.getDeck(deckId)?.name ?? draft.deckName,
      note: note,
      noteTypes: types,
      content: NoteEditorContent(
        owner: owner,
        notetypeId: notetype.id.value,
        fieldStructure: targetFieldReceipt,
        isCloze: notetype.isCloze,
        isImageOcclusion: notetype.isImageOcclusion,
        imageFieldIndex: _imageIndex(notetype),
        labels: notetype.fields.map((field) => field.name).toList(),
        fieldInputLocales: [
          for (final field in notetype.fields)
            noteFieldInputLocale(field.config.other),
        ],
        fieldInputIds: [for (final field in notetype.fields) field.config.id],
        fieldInputLifecycle: fieldInputLifecycle,
        duplicateProvenance: advisory?.provenance,
        values: note.fields,
        tags: tags,
        availableTags: storage.tags.allTags().map((tag) => tag.name).toList(),
      ),
    );
  }

  List<NewNoteEditorNoteType> _sortedNewNoteTypes(
    Iterable<models.Notetype> notetypes,
  ) {
    final indexed = notetypes.indexed.toList();
    indexed.sort((left, right) {
      final comparison = left.$2.name.toLowerCase().compareTo(
        right.$2.name.toLowerCase(),
      );
      return comparison == 0 ? left.$1.compareTo(right.$1) : comparison;
    });
    return [
      for (final (_, notetype) in indexed)
        NewNoteEditorNoteType(id: notetype.id.value, name: notetype.name),
    ];
  }

  List<NewNoteEditorNoteType> _sortedCoreNoteTypes(
    Iterable<NewNoteEditorNoteType> noteTypes,
  ) {
    final sorted = noteTypes.toList();
    sorted.sort((left, right) {
      final comparison = left.name.toLowerCase().compareTo(
        right.name.toLowerCase(),
      );
      return comparison == 0 ? left.id.compareTo(right.id) : comparison;
    });
    return sorted;
  }

  String _encodeDeckOtherWithNumericMid(
    List<int> encodedOther,
    Int64 notetypeId,
  ) {
    // Replace only the top-level `mid` token. Re-encoding the decoded map
    // would round unrelated large JSON numbers on JavaScript targets.
    String source;
    Object? decoded;
    try {
      source = utf8.decode(encodedOther);
      decoded = jsonDecode(source);
    } on Object {
      return '{"mid":$notetypeId}';
    }
    if (decoded is! Map) return '{"mid":$notetypeId}';

    final range = _topLevelJsonValueRange(source, 'mid');
    if (range != null) {
      return source.replaceRange(range.start, range.end, notetypeId.toString());
    }
    final closeBrace = source.lastIndexOf('}');
    if (closeBrace < 0) return '{"mid":$notetypeId}';
    final separator = decoded.isEmpty ? '' : ',';
    return source.replaceRange(
      closeBrace,
      closeBrace,
      '$separator"mid":$notetypeId',
    );
  }

  @override
  Future<List<NewNoteEditorDeck>> loadSelectableDecks() async {
    if (collections.coreOwnsCollection) {
      final names = await _core.getDeckNames();
      return [
        for (final deck in names.entries)
          NewNoteEditorDeck(id: deck.id, name: deck.name),
      ];
    }
    final decks = _storage.decks
        .getAllDecksInNameOrder()
        .where((deck) => deck.id != Int64.ZERO && deck.configId != null)
        .map((deck) => NewNoteEditorDeck(id: deck.id, name: deck.name))
        .toList(growable: false);
    return decks;
  }

  @override
  Future<NoteFieldsCheckResult> validateNewNote(
    Int64 notetypeId,
    List<String> fields,
  ) async {
    if (collections.coreOwnsCollection) {
      final notetype = await _core.getNotetype(notetypeId);
      final note = notes_proto.Note(notetypeId: notetypeId, fields: fields);
      final response = await _core.checkNoteFields(note);
      final status = switch (response.state) {
        note_proto.NoteFieldsCheckResponse_State.NORMAL =>
          NoteFieldsCheckStatus.normal,
        note_proto.NoteFieldsCheckResponse_State.DUPLICATE =>
          NoteFieldsCheckStatus.duplicate,
        note_proto.NoteFieldsCheckResponse_State.EMPTY =>
          NoteFieldsCheckStatus.empty,
        note_proto.NoteFieldsCheckResponse_State.MISSING_CLOZE =>
          NoteFieldsCheckStatus.missingCloze,
        note_proto.NoteFieldsCheckResponse_State.NOTETYPE_NOT_CLOZE =>
          NoteFieldsCheckStatus.noteTypeNotCloze,
        note_proto.NoteFieldsCheckResponse_State.FIELD_NOT_CLOZE =>
          NoteFieldsCheckStatus.fieldNotCloze,
        _ => NoteFieldsCheckStatus.unrecognized,
      };
      return projectNoteFieldsCheckResult(
        status: status,
        isImageOcclusion:
            notetype.config.originalStockKind ==
            notetypes_proto
                .StockNotetype_OriginalStockKind
                .ORIGINAL_STOCK_KIND_IMAGE_OCCLUSION,
        messages: NoteFieldsCheckMessages(
          imageOcclusionEmpty: _l10n.noteEditorImageOcclusionEmpty,
          firstFieldEmpty: _l10n.noteEditorFirstFieldEmpty,
          missingCloze: _l10n.noteEditorMissingCloze,
          noteTypeNotCloze: _l10n.noteEditorNoteTypeNotCloze,
          fieldNotCloze: _l10n.noteEditorFieldNotCloze,
        ),
      );
    }
    return _validateSqliteNewNote(_storage, notetypeId, fields);
  }

  NoteFieldsCheckStatus _coreNoteFieldsStatus(
    note_proto.NoteFieldsCheckResponse_State state,
  ) => switch (state) {
    note_proto.NoteFieldsCheckResponse_State.NORMAL =>
      NoteFieldsCheckStatus.normal,
    note_proto.NoteFieldsCheckResponse_State.DUPLICATE =>
      NoteFieldsCheckStatus.duplicate,
    note_proto.NoteFieldsCheckResponse_State.EMPTY =>
      NoteFieldsCheckStatus.empty,
    note_proto.NoteFieldsCheckResponse_State.MISSING_CLOZE =>
      NoteFieldsCheckStatus.missingCloze,
    note_proto.NoteFieldsCheckResponse_State.NOTETYPE_NOT_CLOZE =>
      NoteFieldsCheckStatus.noteTypeNotCloze,
    note_proto.NoteFieldsCheckResponse_State.FIELD_NOT_CLOZE =>
      NoteFieldsCheckStatus.fieldNotCloze,
    _ => NoteFieldsCheckStatus.unrecognized,
  };

  Future<NoteFieldsCheckResult> _validateSqliteNewNote(
    CollectionSqliteStorage storage,
    Int64 notetypeId,
    List<String> fields,
  ) async {
    final values = await storage.getNotetypesByIds([
      models.NotetypeId(notetypeId),
    ]);
    if (values.isEmpty) throw StateError('Note type does not exist.');
    final status = _localNoteFieldsStatus(
      _rawSqliteNoteFieldsCheck(storage, values.single, fields),
    );
    return projectNoteFieldsCheckResult(
      status: status,
      isImageOcclusion: values.single.isImageOcclusion,
      messages: NoteFieldsCheckMessages(
        imageOcclusionEmpty: _l10n.noteEditorImageOcclusionEmpty,
        firstFieldEmpty: _l10n.noteEditorFirstFieldEmpty,
        missingCloze: _l10n.noteEditorMissingCloze,
        noteTypeNotCloze: _l10n.noteEditorNoteTypeNotCloze,
        fieldNotCloze: _l10n.noteEditorFieldNotCloze,
      ),
    );
  }

  note_proto.NoteFieldsCheckResponse_State _rawSqliteNoteFieldsCheck(
    CollectionSqliteStorage storage,
    models.Notetype type,
    List<String> fields,
  ) {
    final note = models.Note(notetypeId: type.id.value, fields: fields);
    final normalize =
        storage.readCollectionConfig('normalize_note_text') ??
        storage.readCollectionConfig('normalizeNoteText');
    return models.noteFieldsCheck(
      note: note,
      getNotetype: (_) => type,
      normalizeText: normalize is bool ? normalize : true,
      loadFieldsByChecksum: storage.getNoteFieldsByChecksum,
    );
  }

  NoteFieldsCheckStatus _localNoteFieldsStatus(
    note_proto.NoteFieldsCheckResponse_State state,
  ) => switch (state) {
    note_proto.NoteFieldsCheckResponse_State.NORMAL =>
      NoteFieldsCheckStatus.normal,
    note_proto.NoteFieldsCheckResponse_State.DUPLICATE =>
      NoteFieldsCheckStatus.duplicate,
    note_proto.NoteFieldsCheckResponse_State.EMPTY =>
      NoteFieldsCheckStatus.empty,
    note_proto.NoteFieldsCheckResponse_State.MISSING_CLOZE =>
      NoteFieldsCheckStatus.missingCloze,
    note_proto.NoteFieldsCheckResponse_State.NOTETYPE_NOT_CLOZE =>
      NoteFieldsCheckStatus.noteTypeNotCloze,
    note_proto.NoteFieldsCheckResponse_State.FIELD_NOT_CLOZE =>
      NoteFieldsCheckStatus.fieldNotCloze,
    _ => NoteFieldsCheckStatus.unrecognized,
  };

  @override
  bool get requiresNoteEditorFieldReceipt => !collections.coreOwnsCollection;

  _SqliteEditorFieldReceipt _requireFieldReceipt(
    NoteEditorFieldReceipt? receipt,
    Int64 typeId,
  ) {
    if (receipt is! _SqliteEditorFieldReceipt ||
        !identical(receipt.issuer, this) ||
        receipt.source.id != typeId ||
        !receipt.isCurrent) {
      throw StateError('The note type fields changed; reopen the editor.');
    }
    return receipt;
  }

  Future<int> _recoverFieldAdd(
    CollectionSqliteStorage storage, models.Note note, _SqliteEditorFieldReceipt field,
    List<String> fields, List<String> tags, void Function() verify, {
    NoteEditorDraftMedia? media,
  }) {
    verify();
    final committed = _committedFieldAdds[note];
    if (committed == null || committed.receipt.noteId != note.id ||
        !committed.receipt.fieldStructure.sameSourceAs(field.source) ||
        !identical(committed.media, media) ||
        !listEquals(committed.fields, fields) || !listEquals(committed.tags, tags)) {
      throw UnsupportedError('This note may already be saved. Copy changed text, then reopen the actual note to edit it.');
    }
    Future<void> verifyMedia() async {
      verify();
      String? version;
      for (final entry in committed.images.entries) {
        final image = media?.images[entry.key];
        if (image == null || image.publication != NoteEditorDraftImagePublication.published ||
            image.publicationVersion != entry.value.$2 ||
            !listEquals(image.bytes, entry.value.$1) ||
            (version != null && version != entry.value.$2)) {
          throw StateError('The original published media receipt changed.');
        }
        version = entry.value.$2;
        final stream = await storage.readMedia(entry.key);
        verify();
        if (stream == null) throw StateError('The original published media is missing.');
        var offset = 0;
        await for (final bytes in stream) {
          verify();
          for (final byte in bytes) {
            if (offset >= entry.value.$1.length || entry.value.$1[offset++] != byte) {
              throw StateError('The original published media bytes changed.');
            }
          }
        }
        if (offset != entry.value.$1.length) throw StateError('The original published media size changed.');
      }
      if (version != null) {
        // Production media drivers check an empty batch against the exact
        // observed version without adding a file or advancing the version.
        final result = await storage.publishEditorMediaIfAbsent(const {}, expectedVersion: version);
        verify();
        if (result.outcome != CollectionEditorMediaPublication.published || result.version != version) {
          throw StateError('The original published media generation changed.');
        }
      }
    }
    return storage.recoverGuardedFieldAdd(committed.receipt, verifyOwner: verify,
      verifyPublishedMedia: media == null ? null : verifyMedia);
  }

  @override
  Future<int> saveNewNoteWithFieldReceipt({
    required NewNoteEditorDraft draft,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
    NoteEditorDraftMedia? media,
  }) async {
    if (!requiresNoteEditorFieldReceipt || draft.content.isImageOcclusion) {
      throw StateError('This is not a scoped ordinary SQLite draft.');
    }
    final receipt = _requireFieldReceipt(draft.content.fieldStructure, draft.notetypeId);
    final desiredFields = List<String>.unmodifiable(fields);
    final desiredTags = List<String>.unmodifiable(tags);
    final storage = receipt.owner;
    void verify() {
      verifyRoute();
      if (!receipt.isCurrent || !identical(draft.owner, storage)) {
        throw StateError('The note type fields changed; reopen the editor.');
      }
    }
    verify();
    if (media != null) {
      return saveNewNoteWithDraftMedia(
        draft: draft, media: media, fieldLabels: draft.content.labels,
        fields: desiredFields, tags: desiredTags, isCurrent: () { verify(); return true; },
      );
    }
    return collections.withCapturedSqliteCollection(receipt.profile, storage, (owner) async {
      verify();
      final note = draft.note;
      if (note == null || note.notetypeId != draft.notetypeId ||
          fields.length != draft.content.labels.length) {
        throw StateError('The new-note draft changed.');
      }
      if (note.id != Int64.ZERO) {
        return _recoverFieldAdd(owner, note, receipt, desiredFields, desiredTags, verify);
      }
      if (draft.deckId == Int64.ZERO ||
          owner.decks.getDeck(draft.deckId)?.configId == null) {
        throw StateError('The selected note deck no longer exists.');
      }
      note.fieldsMut().setAll(0, desiredFields);
      note.tags..clear()..addAll(desiredTags);
      try {
        final result = await owner.addNoteToDeck(
          note, draft.deckId,
          fieldAdmission: SqliteEditorFieldAdmission(sources: [receipt.source], verifyOwner: verify),
          onCommittedFieldAdd: (actual) => _committedFieldAdds[note] =
              _CommittedFieldDraftAdd(receipt: actual,
                fields: desiredFields, tags: desiredTags, media: null, images: const {}),
        );
        verify();
        return result.generatedCardCount;
      } on SqliteEditorFieldMutationUnconfirmed catch (error) {
        if (!error.sqlCommitted) {
          throw NoteEditorOrdinarySaveUnconfirmed(error, requiresCollectionReopen: true);
        }
        // Actual committed ID is retained for the original recover/flush path.
        rethrow;
      }
    });
  }

  @override
  Future<int> saveNewNote({
    required NewNoteEditorDraft draft,
    required List<String> fields,
    required List<String> tags,
  }) async {
    _checkDraftOwner(draft.owner);
    // A profile switch during notetype lookup or a pending Web flush
    // must never redirect a draft into the newly opened collection.
    final owner = collections.coreBackend;
    final profile = collections.openProfileId;
    if (collections.coreOwnsCollection) {
      final note = draft.coreNote;
      if (note == null || note.notetypeId != draft.notetypeId) {
        throw StateError('New-note draft is no longer valid.');
      }
      if (await _isImageOcclusionNotetype(draft.notetypeId)) {
        final currentNotetype = await _core.getNotetype(draft.notetypeId);
        final ioFields = await _core.getImageOcclusionFields(draft.notetypeId);
        final currentFieldNames = currentNotetype.fields
            .map((field) => field.name)
            .toList(growable: false);
        final standardFields = [
          ioFields.fields.occlusions,
          ioFields.fields.image,
          ioFields.fields.header,
          ioFields.fields.backExtra,
        ];
        if (fields.length != note.fields.length ||
            fields.length != currentNotetype.fields.length ||
            !listEquals(draft.content.labels, currentFieldNames) ||
            standardFields.toSet().length != 4 ||
            standardFields.any(
              (index) => index < 0 || index >= fields.length,
            )) {
          throw StateError(
            'Image Occlusion fields no longer match the note type.',
          );
        }
        String field(int index) => index < fields.length ? fields[index] : '';
        return collections.withCoreCollection((backend, _) async {
          if (!identical(backend, owner) ||
              collections.openProfileId != profile) {
            throw StateError('New-note collection changed');
          }
          final services = _coreServicesFor(backend);
          final normalizeText = await _coreNormalizesNoteText(services);
          final imageFilename = imageFilenameFromNoteEditorField(
            field(ioFields.fields.image),
          );
          if (field(ioFields.fields.image) !=
              noteEditorImageMarkup(imageFilename)) {
            throw StateError(
              'The Image Occlusion image field must contain only the selected image.',
            );
          }
          note.fields
            ..clear()
            ..addAll(fields);
          note.tags
            ..clear()
            ..addAll(tags);
          var pending = draft.pendingImageOcclusionCreation;
          if (pending != null &&
              (pending.filename != imageFilename ||
                  pending.notetypeId != draft.notetypeId ||
                  !listEquals(pending.fields, fields) ||
                  !listEquals(pending.tags, tags))) {
            throw StateError(
              'A previous Image Occlusion save is pending; retry it without changing fields, tags, or image.',
            );
          }
          final creationTag =
              pending?.tag ??
              'anki_editor_${Random.secure().nextInt(0x100000000).toRadixString(16)}';
          pending ??= PendingImageOcclusionCreation(
            filename: imageFilename,
            tag: creationTag,
            notetypeId: draft.notetypeId,
            fields: fields,
            tags: tags,
          );
          final searchQuery = 'tag:$creationTag';
          if (note.id == Int64.ZERO) {
            final matches = (await services.searchNotes(searchQuery)).ids;
            if (matches.isEmpty) {
              if (pending.addAttempted || pending.addConfirmed) {
                throw StateError(
                  'The Image Occlusion note was already created, but its recovery marker is missing. Find it in the collection before retrying.',
                );
              }
              final mediaStream = await collections.readCoreMedia(
                imageFilename,
              );
              if (mediaStream == null) {
                throw StateError(
                  'The selected Image Occlusion image is no longer available.',
                );
              }
              final bytes = BytesBuilder(copy: false);
              await for (final chunk in mediaStream) {
                bytes.add(chunk);
              }
              if (bytes.length == 0) {
                throw StateError('The selected image is empty.');
              }
              await collections.withStagedCoreMediaFile(
                imageFilename,
                bytes.takeBytes(),
                (imagePath) async {
                  pending = PendingImageOcclusionCreation(
                    filename: pending!.filename,
                    tag: pending!.tag,
                    notetypeId: pending!.notetypeId,
                    addAttempted: true,
                    fields: pending!.fields,
                    tags: pending!.tags,
                  );
                  draft.pendingImageOcclusionCreation = pending;
                  // Core's global undo state may refer to the previous note
                  // edit until this add's outcome is known. Do not expose it
                  // while the add can commit and its response may be lost.
                  _coreCanUndoNoteUpdate = false;
                  try {
                    await services.addImageOcclusionNote(
                      image_io.AddImageOcclusionNoteRequest(
                        imagePath: imagePath,
                        occlusions: field(ioFields.fields.occlusions),
                        header: field(ioFields.fields.header),
                        backExtra: field(ioFields.fields.backExtra),
                        tags: [...tags, creationTag],
                        notetypeId: draft.notetypeId,
                      ),
                    );
                    pending = PendingImageOcclusionCreation(
                      filename: pending!.filename,
                      tag: pending!.tag,
                      notetypeId: pending!.notetypeId,
                      addAttempted: true,
                      addConfirmed: true,
                      fields: pending!.fields,
                      tags: pending!.tags,
                    );
                    draft.pendingImageOcclusionCreation = pending;
                    _coreCanUndoNoteUpdate = false;
                  } catch (error, stackTrace) {
                    var afterFailure = <Int64>[];
                    try {
                      afterFailure = (await services.searchNotes(searchQuery))
                          .ids;
                      if (afterFailure.isEmpty) {
                        draft.pendingImageOcclusionCreation = null;
                      }
                    } catch (_) {
                      // Keep the pending marker if Core's commit state is
                      // unknown, so the next save can recover without duping.
                    }
                    if (afterFailure.isNotEmpty) {
                      pending = PendingImageOcclusionCreation(
                        filename: pending!.filename,
                        tag: pending!.tag,
                        notetypeId: pending!.notetypeId,
                        addAttempted: true,
                        addConfirmed: true,
                        fields: pending!.fields,
                        tags: pending!.tags,
                      );
                      draft.pendingImageOcclusionCreation = pending;
                    }
                    Error.throwWithStackTrace(error, stackTrace);
                  }
                },
              );
            } else if (matches.length != 1) {
              throw StateError(
                'The Image Occlusion image does not identify one new note.',
              );
            }
            final created = (await services.searchNotes(searchQuery)).ids;
            if (created.length != 1) {
              throw StateError(
                'The Image Occlusion note was created but could not be identified for its deck.',
              );
            }
            final createdId = created.single;
            final createdNote = await services.getNote(createdId);
            if (createdNote.notetypeId != draft.notetypeId ||
                createdNote.fields.length != fields.length ||
                !_sameCoreIoFields(
                  createdNote.fields,
                  fields,
                  imageIndex: ioFields.fields.image,
                  normalizeText: normalizeText,
                  fieldIndexes: standardFields,
                ) ||
                !_sameCoreIoRecoveryExtras(
                  createdNote.fields,
                  fields,
                  standardFields: standardFields,
                  normalizeText: normalizeText,
                )) {
              throw StateError(
                'A previous Image Occlusion save is pending; reload it before changing fields or tags.',
              );
            }
            if (!_sameCoreTagSet(createdNote.tags, [...tags, creationTag])) {
              throw StateError(
                'A previous Image Occlusion save is pending; reload it before changing fields or tags.',
              );
            }
            note.id = createdId;
            draft.pendingImageOcclusionCreation = pending;
            createdNote.fields
              ..clear()
              ..addAll(fields);
            createdNote.tags.remove(creationTag);
            await services.updateNote(createdNote);
          } else {
            final stored = await services.getNote(note.id);
            final hasCreationMarker = stored.tags.contains(creationTag);
            final tagsWithoutMarker = List<String>.of(stored.tags)
              ..remove(creationTag);
            if (stored.notetypeId != draft.notetypeId ||
                stored.fields.length != fields.length ||
                !_sameCoreIoFields(
                  stored.fields,
                  fields,
                  imageIndex: ioFields.fields.image,
                  normalizeText: normalizeText,
                  fieldIndexes: hasCreationMarker
                      ? standardFields
                      : List<int>.generate(fields.length, (index) => index),
                ) ||
                (hasCreationMarker &&
                    !_sameCoreIoRecoveryExtras(
                      stored.fields,
                      fields,
                      standardFields: standardFields,
                      normalizeText: normalizeText,
                    )) ||
                (!_sameCoreTagSet(stored.tags, tags) &&
                    !_sameCoreTagSet(tagsWithoutMarker, tags))) {
              throw StateError(
                'The Image Occlusion note was committed; retry without editing it.',
              );
            }
            if ((hasCreationMarker && !listEquals(stored.fields, fields)) ||
                !_sameCoreTagSet(stored.tags, tags)) {
              if (hasCreationMarker) {
                stored.fields
                  ..clear()
                  ..addAll(fields);
              }
              stored.tags.remove(creationTag);
              await services.updateNote(stored);
            }
          }
          final cardIds = (await services.cardsOfNote(note.id)).cids;
          final existingCards = <cards_proto.Card>[];
          for (final cardId in cardIds) {
            existingCards.add(await services.getCard(cardId));
          }
          if (existingCards.any((card) => card.deckId != draft.deckId)) {
            await services.setCardsDeck(
              cards_proto.SetDeckRequest(
                cardIds: cardIds,
                deckId: draft.deckId,
              ),
            );
            _coreCanUndoNoteUpdate = false;
          }
          draft.pendingImageOcclusionCreation = null;
          return cardIds.length;
        }, exclusive: true);
      }
      note.fields
        ..clear()
        ..addAll(fields);
      note.tags
        ..clear()
        ..addAll(tags);
      if (!identical(collections.coreBackend, owner) ||
          collections.openProfileId != profile) {
        throw StateError('New-note collection changed');
      }
      final response = await _core.addNote(
        notes_proto.AddNoteRequest(note: note, deckId: draft.deckId),
      );
      _coreCanUndoNoteUpdate = false;
      return response.changes.count;
    }
    final storage = _storage;
    final note = draft.note;
    if (note == null || note.notetypeId != draft.notetypeId) {
      throw StateError('New-note draft is no longer valid.');
    }
    if (note.id != Int64.ZERO) {
      // addNoteToDeck commits before its async driver flush. If that flush
      // failed, retry persistence then reconcile any edits made after the
      // failed save without adding the note or its cards twice.
      await storage.flushPendingWrites();
      if (!identical(collections.storage, storage) ||
          collections.openProfileId != profile) {
        throw StateError('New-note collection changed');
      }
      await saveNote(note.id, fields, tags);
      return (await storage.allCardIdsOfNoteInTemplateOrder(note.id)).length;
    }
    if (draft.deckId == Int64.ZERO ||
        storage.decks.getDeck(draft.deckId)?.configId == null) {
      throw StateError('The selected note deck no longer exists.');
    }
    note.fieldsMut()
      ..clear()
      ..addAll(fields);
    note.tags
      ..clear()
      ..addAll(tags);
    final result = await storage.addNoteToDeck(note, draft.deckId);
    return result.generatedCardCount;
  }

  Int64? _legacyDeckNotetypeId(List<int> other) {
    return legacyDeckNotetypeIdFromJsonBytes(other);
  }

  int? _ioField(models.Notetype type, notetypes_proto.ImageOcclusionField tag) {
    final matches = type.fields.indexed.where(
      (e) => e.$2.config.hasTag() && e.$2.config.tag == tag.value,
    );
    return matches.length == 1 ? matches.single.$1 : null;
  }

  int? _imageIndex(models.Notetype type) => type.isImageOcclusion
      ? _ioField(
          type,
          notetypes_proto.ImageOcclusionField.IMAGE_OCCLUSION_FIELD_IMAGE,
        )
      : null;

  Future<bool> _isImageOcclusionNotetype(Int64 notetypeId) async {
    return await _imageOcclusionImageFieldIndex(notetypeId) != null;
  }

  Future<int?> _imageOcclusionImageFieldIndex(Int64 notetypeId) async {
    final notetype = await _core.getNotetype(notetypeId);
    if (notetype.config.originalStockKind !=
        notetypes_proto
            .StockNotetype_OriginalStockKind
            .ORIGINAL_STOCK_KIND_IMAGE_OCCLUSION) {
      return null;
    }
    return (await _core.getImageOcclusionFields(notetypeId)).fields.image;
  }

  Future<Int64?> _loadRememberedBrowserDeck(
    CollectionSqliteStorage storage,
  ) async {
    final rawDeckId = await _preferences.getString(_lastDeckIdKey);
    final parsedDeckId = rawDeckId == null ? null : BigInt.tryParse(rawDeckId);
    if (parsedDeckId == null || parsedDeckId == _allDecksLastId) return null;
    try {
      final deckId = Int64.parseInt(parsedDeckId.toString());
      final deck = storage.decks.getDeck(deckId);
      return deck?.configId == null ? null : deckId;
    } on Object {
      return null;
    }
  }

  Int64 _usableDeck(CollectionSqliteStorage storage, Int64? deckId) {
    final deck = deckId == null ? null : storage.decks.getDeck(deckId);
    if (deck?.configId != null) return deckId!;
    final defaultDeck = storage.decks.getDeck(Int64.ONE);
    if (defaultDeck?.configId == null) {
      throw StateError('The collection has no usable default deck.');
    }
    return Int64.ONE;
  }

  @override
  Future<void> saveNote(
    Int64 noteId,
    List<String> fields,
    List<String> tags,
  ) async {
    if (collections.coreOwnsCollection) {
      final note = await _core.getNote(noteId);
      if (await _isImageOcclusionNotetype(note.notetypeId)) {
        final ioFields = await _core.getImageOcclusionFields(note.notetypeId);
        String field(int index) => index < fields.length ? fields[index] : '';
        final imageIndex = ioFields.fields.image;
        if (fields.length != note.fields.length ||
            imageIndex >= note.fields.length ||
            imageIndex >= fields.length) {
          throw StateError('Image Occlusion fields no longer match the note.');
        }
        final standardFieldIndexes = {
          ioFields.fields.occlusions,
          ioFields.fields.image,
          ioFields.fields.header,
          ioFields.fields.backExtra,
        };
        final additionalFieldsChanged = fields.asMap().entries.any(
          (entry) =>
              !standardFieldIndexes.contains(entry.key) &&
              entry.value != note.fields[entry.key],
        );
        if (fields[imageIndex] != note.fields[imageIndex] ||
            additionalFieldsChanged) {
          note
            ..fields.replaceRange(0, note.fields.length, fields)
            ..tags.replaceRange(0, note.tags.length, tags);
          await _core.updateNote(note);
          _coreCanUndoNoteUpdate = true;
          return;
        }
        await _core.updateImageOcclusionNote(
          image_io.UpdateImageOcclusionNoteRequest(
            noteId: noteId,
            occlusions: field(ioFields.fields.occlusions),
            header: field(ioFields.fields.header),
            backExtra: field(ioFields.fields.backExtra),
            tags: tags,
          ),
        );
        _coreCanUndoNoteUpdate = true;
        return;
      }
      if (listEquals(note.fields, fields) && listEquals(note.tags, tags)) {
        final pendingUpdate = _core.hasPendingNoteUpdate(noteId);
        await _core.finishPendingNoteUpdate(noteId);
        if (pendingUpdate) _coreCanUndoNoteUpdate = true;
        return;
      }
      note
        ..fields.replaceRange(0, note.fields.length, fields)
        ..tags.replaceRange(0, note.tags.length, tags);
      await _core.updateNote(note);
      _coreCanUndoNoteUpdate = true;
      return;
    }
    final storage = _storage;
    final note = await storage.getNote(noteId);
    if (note == null) throw StateError('Note does not exist.');
    if (listEquals(note.fields, fields) && listEquals(note.tags, tags)) return;
    final noteFields = note.fieldsMut();
    noteFields
      ..clear()
      ..addAll(fields);
    note.tags
      ..clear()
      ..addAll(tags);
    await storage.updateExistingNote(note);
  }

  /// Complete a failed save before the reviewer reloads the edited card.
  /// Core tracks post-update work on this specific service instance.
  Future<void> finishReviewEdit(Int64 id) async {
    if (collections.coreOwnsCollection) {
      await _core.finishPendingNoteUpdate(id);
    } else {
      await _storage.flushPendingWrites();
    }
  }

  /// Compatibility entry point for callers which edit fields only.
  Future<void> saveFields(Int64 noteId, List<String> fields) async {
    final note = await _storage.getNote(noteId);
    if (note == null) throw StateError('Note does not exist.');
    await saveNote(noteId, fields, note.tags);
  }

  @override
  bool get canUndoNoteUpdate => collections.coreOwnsCollection
      ? _coreCanUndoNoteUpdate
      : _storage.existingNoteUpdateUndoStatus.canUndo;

  @override
  bool get noteUpdateUndoPending => _noteUpdateUndoPending;

  @override
  Future<void> undoLastNoteUpdate() async {
    if (_noteUpdateUndoPending) return;
    _noteUpdateUndoPending = true;
    try {
      if (collections.coreOwnsCollection) {
        await _core.undoCollection();
        _coreCanUndoNoteUpdate = false;
      } else {
        await _storage.undoLastExistingNoteUpdate();
      }
    } finally {
      _noteUpdateUndoPending = false;
    }
  }

  @override
  bool get canUndoCollectionOperation => collections.coreOwnsCollection
      ? (_coreUndoStatus?.undo.isNotEmpty ?? false)
      : _storage.canUndoCollectionOperation;

  @override
  bool get canRedoCollectionOperation => collections.coreOwnsCollection
      ? (_coreUndoStatus?.redo.isNotEmpty ?? false)
      : _storage.canRedoCollectionOperation;

  @override
  String? get collectionUndoLabel => collections.coreOwnsCollection
      ? (_coreUndoStatus?.undo.isEmpty ?? true ? null : _coreUndoStatus!.undo)
      : _storage.collectionUndoLabel;

  @override
  String? get collectionRedoLabel => collections.coreOwnsCollection
      ? (_coreUndoStatus?.redo.isEmpty ?? true ? null : _coreUndoStatus!.redo)
      : _storage.collectionRedoLabel;

  @override
  bool get collectionUndoIsCustom =>
      collections.coreOwnsCollection ? false : _storage.collectionUndoIsCustom;

  @override
  bool get collectionRedoIsCustom =>
      collections.coreOwnsCollection ? false : _storage.collectionRedoIsCustom;

  @override
  int get collectionUndoGeneration => collections.coreOwnsCollection
      ? _coreUndoGeneration
      : _storage.collectionUndoGeneration;

  @override
  bool get collectionUndoHasEntryAtCurrentGeneration =>
      collections.coreOwnsCollection
      ? (_coreUndoStatus?.undo.isNotEmpty ?? false)
      : _storage.collectionUndoHasEntryAtCurrentGeneration;

  @override
  Future<void> undoLastCollectionOperation() async {
    if (collections.coreOwnsCollection) {
      final result = await _core.undoCollection();
      _coreUndoStatus = result.newStatus;
      _coreUndoGeneration++;
      _coreCanUndoNoteUpdate = false;
      return;
    }
    await _storage.undoLastCollectionOperation();
  }

  @override
  Future<void> redoLastCollectionOperation() async {
    if (collections.coreOwnsCollection) {
      final result = await _core.redoCollection();
      _coreUndoStatus = result.newStatus;
      _coreUndoGeneration++;
      _coreCanUndoNoteUpdate = false;
      return;
    }
    await _storage.redoLastCollectionOperation();
  }

  @override
  Future<CardBrowserSnapshot> refresh() => _searchRequest(_activeRequest);

  // Flags and marks can change in place without a new presentation. Compare
  // content and scheduling here, then the complete snapshots at confirmation.
  static (Object, Object) reviewRevision(
    cards_proto.Card card,
    notes_proto.Note note,
  ) {
    final schedule = card.deepCopy()
      ..clearFlags()
      ..clearUsn()
      ..clearMtimeSecs();
    final content = note.deepCopy()
      ..clearUsn()
      ..clearMtimeSecs();
    content.tags.removeWhere((tag) => tag.toLowerCase() == 'marked');
    return (schedule, content);
  }

  // Reviewer actions start in card mode, regardless of the last browser view.
  // AnkiDroid removes the note for DELETE but sets due on just the active card.
  Future<
    ({
      (Object, Object) revision,
      Set<Int64> affected,
      Future<void> Function(int) apply,
    })
  >
  prepareReviewChange(
    Int64 id, {
    bool reset = false,
    required bool delete,
    required void Function(int) onCommitted,
    required bool Function() current,
  }) async {
    final rows = [BrowserRowId.bigInt(BigInt.parse(id.toString()))];
    final core = collections.coreOwnsCollection;
    final owner = core ? collections.coreBackend : collections.storage;
    void check() {
      if (!current() ||
          !identical(
            owner,
            core ? collections.coreBackend : collections.storage,
          ) ||
          _mode != BrowserColumnMode.cards) {
        throw StateError('Review selection changed');
      }
    }

    check();
    if (reset && (!core || delete)) throw UnsupportedError('Requires Core');
    if (!delete && !reset) {
      await checkBatchSelection(rows, BrowserBatchKind.due);
    }
    check();
    Future<(cards_proto.Card, notes_proto.Note, List<Int64>)> snapshot(
      CoreCollectionServices services,
    ) async {
      check();
      final card = core
          ? await services.getCard(id)
          : (await _storage.getCard(id))?.toProto();
      check();
      if (card == null || card.id != id) {
        throw StateError('Missing review card');
      }
      final note = core
          ? await services.getNote(card.noteId)
          : (await _storage.getNote(card.noteId))?.toProto();
      check();
      if (note == null || note.id != card.noteId) {
        throw StateError('Missing review note');
      }
      final ids = !delete
          ? [id]
          : core
          ? (await services.cardsOfNote(card.noteId)).cids.toList()
          : (await _storage.allCardsOfNote(card.noteId))
                .map((c) => c.id)
                .toList();
      check();
      if (!ids.contains(id)) throw StateError('Review card changed');
      return (card, note, ids..sort());
    }

    final today = core || delete ? 0 : _storage.timingTodayForNow().daysElapsed;
    final before = await snapshot(_core);
    Future<void> validate(CoreCollectionServices services) async {
      final after = await snapshot(services);
      if (before.$1 != after.$1 ||
          before.$2 != after.$2 ||
          !listEquals(before.$3, after.$3)) {
        throw StateError('Review selection changed');
      }
      check();
    }

    var used = false;
    return (
      revision: reviewRevision(before.$1, before.$2),
      affected: Set<Int64>.unmodifiable(before.$3),
      apply: (days) async {
        if (used) throw StateError('Review action already used');
        used = true;
        check();
        if (!delete && (days < 0 || days > 36500)) {
          throw ArgumentError.value(days);
        }
        if (core) {
          // Reserve one Core turn for the complete check and mutation. Calling
          // the normal queued services inside this turn would deadlock.
          await collections.withCoreCollection((backend, _) async {
            if (!identical(owner, backend)) {
              throw StateError('Collection changed');
            }
            final services = _coreServicesFor(backend);
            await validate(services);
            check();
            if (reset) {
              await services.resetCards(
                scheduler_proto.ScheduleCardsAsNewRequest(
                  cardIds: [id],
                  log: true,
                  restorePosition: true,
                  resetCounts: true,
                  context: scheduler_proto
                      .ScheduleCardsAsNewRequest_Context
                      .REVIEWER,
                ),
              );
            } else if (delete) {
              await services.removeNotes(
                notes_proto.RemoveNotesRequest(cardIds: [id]),
              );
            } else {
              await services.setSelectedDueDate(
                scheduler_proto.SetDueDateRequest(
                  cardIds: [id],
                  days: days.toString(),
                ),
              );
            }
          }, exclusive: true);
          return;
        }
        if (delete) {
          await performBulkAction(
            CardBrowserBulkAction.delete,
            rows,
            validateDelete: () => validate(_core),
            onCommitted: onCommitted,
          );
        } else {
          await _storage.setSelectedDueDays(
            [models.Card.fromProto(before.$1)],
            days,
            today,
            validateSelection: () => validate(_core),
            onCommitted: onCommitted,
          );
        }
      },
    );
  }

  @override
  bool Function() captureSnapshotOwner(CardBrowserSnapshot snapshot) {
    final stamp = identical(_lastSnapshot, snapshot)
        ? _lastSnapshotOwnerCurrent
        : null;
    return () => stamp?.call() ?? false;
  }

  @override
  Future<BrowserDeletePlan> prepareBrowserDelete(
    CardBrowserSnapshot snapshot,
    List<BrowserRowId> rows,
    bool Function() isCurrent,
  ) async {
    final profile = collections.openProfileId;
    final storage = collections.storage;
    final backend = collections.coreBackend;
    final core = collections.coreOwnsCollection;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    final snapshotOwner = _lastSnapshotOwnerCurrent;
    final generation = _searchGeneration;
    final selectionGeneration = _deleteSelectionGeneration;
    final mode = snapshot.mode;
    final selected = List<BrowserRowId>.unmodifiable(rows);
    bool ownerCurrent() => snapshotOwner?.call() ?? false;
    bool current() =>
        isCurrent() &&
        ownerCurrent() &&
        profile != null &&
        collections.isInitialized &&
        collections.isOpenFor(profile) &&
        collections.openProfileId == profile &&
        collections.coreOwnsCollection == core &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        (core
            ? backend != null && identical(collections.coreBackend, backend)
            : storage != null &&
                  identical(collections.storage, storage) &&
                  identical(collections.sqliteViewEpoch, epoch) &&
                  collections.sqliteViewReady &&
                  !collections.sqliteViewTransitionPending) &&
        identical(_lastSnapshot, snapshot) &&
        _searchGeneration == generation &&
        _deleteSelectionGeneration == selectionGeneration &&
        _mode == mode &&
        _selectedRows.length == selected.length &&
        _selectedRows.toSet().containsAll(selected);
    void verify() {
      if (!current()) throw StateError('Deletion selection changed');
    }

    verify();
    final rowIds =
        selected
            .map((row) => Int64.parseInt(row.bigValue.toString()))
            .toSet()
            .toList()
          ..sort();

    Future<
      ({
        List<Int64> selectedCards,
        List<notes_proto.Note> notes,
        List<cards_proto.Card> affected,
      })
    >
    capture(
      Future<cards_proto.Card?> Function(Int64) getCard,
      Future<notes_proto.Note?> Function(Int64) getNote,
      Future<List<Int64>> Function(Int64) siblingIds,
    ) async {
      verify();
      final selectedCards = <Int64>{};
      if (mode == BrowserColumnMode.cards) {
        selectedCards.addAll(rowIds);
      } else {
        for (final id in rowIds) {
          final note = await getNote(id);
          verify();
          if (note == null || note.id != id) {
            throw StateError('A selected note no longer exists');
          }
          final siblings = await siblingIds(id);
          verify();
          selectedCards.addAll(siblings);
        }
      }
      final noteIds = <Int64>{};
      for (final id in selectedCards) {
        final card = await getCard(id);
        verify();
        if (card == null || card.id != id) {
          throw StateError('A selected card no longer exists');
        }
        noteIds.add(card.noteId);
      }
      final notes = <notes_proto.Note>[];
      final affected = <cards_proto.Card>[];
      for (final id in noteIds) {
        final note = await getNote(id);
        verify();
        if (note == null || note.id != id) {
          throw StateError('A selected note no longer exists');
        }
        notes.add(note.deepCopy());
        final siblings = await siblingIds(id);
        verify();
        if (siblings.toSet().length != siblings.length) {
          throw StateError('Duplicate sibling card identity');
        }
        for (final cid in siblings) {
          final card = await getCard(cid);
          verify();
          if (card == null || card.id != cid || card.noteId != id) {
            throw StateError('Deletion sibling cards changed');
          }
          affected.add(card.deepCopy());
        }
      }
      notes.sort((a, b) => a.id.compareTo(b.id));
      affected.sort((a, b) => a.id.compareTo(b.id));
      final affectedIds = affected.map((card) => card.id).toSet();
      if (affectedIds.length != affected.length ||
          !affectedIds.containsAll(selectedCards)) {
        throw StateError('Deletion sibling cards changed');
      }
      verify();
      return (
        selectedCards: selectedCards.toList()..sort(),
        notes: notes,
        affected: affected,
      );
    }

    Future<
      ({
        List<Int64> selectedCards,
        List<notes_proto.Note> notes,
        List<cards_proto.Card> affected,
      })
    >
    localCapture(CollectionSqliteStorage owner) => capture(
      (id) async => (await owner.getCard(id))?.toProto(),
      (id) async => (await owner.getNote(id))?.toProto(),
      (id) async =>
          (await owner.allCardsOfNote(id)).map((card) => card.id).toList(),
    );
    Future<
      ({
        List<Int64> selectedCards,
        List<notes_proto.Note> notes,
        List<cards_proto.Card> affected,
      })
    >
    coreCapture(CoreCollectionServices services) => capture(
      services.getCard,
      services.getNote,
      (id) async => (await services.cardsOfNote(id)).cids.toList(),
    );

    final before = core
        ? await collections.withCoreCollection((owner, _) async {
            verify();
            if (!identical(owner, backend)) {
              throw StateError('Collection changed');
            }
            return coreCapture(_coreServicesFor(owner));
          }, exclusive: true)
        : await collections.withCapturedSqliteCollection(
            profile!,
            storage!,
            localCapture,
          );
    verify();
    void equalToBefore(
      ({
        List<Int64> selectedCards,
        List<notes_proto.Note> notes,
        List<cards_proto.Card> affected,
      })
      after,
    ) {
      if (!listEquals(before.selectedCards, after.selectedCards) ||
          !listEquals(before.notes, after.notes) ||
          !listEquals(before.affected, after.affected)) {
        throw StateError('Deletion preview changed');
      }
      verify();
    }

    CollectionReplayGuard? sqliteHistory;
    collection_proto.UndoStatus? coreHistoryStatus;
    int? coreHistoryGeneration;
    Future<BrowserDeleteReceipt> history(
      bool redo,
      int expectedGeneration,
      bool Function() routeCurrent,
    ) async {
      bool canReplay() => routeCurrent() && ownerCurrent();
      if (!canReplay()) throw StateError('Collection history changed');
      if (!core) {
        final guard = sqliteHistory;
        if (guard == null ||
            guard.generation != expectedGeneration ||
            guard.redo != redo) {
          throw StateError('Collection history changed');
        }
        final result = await collections.withCapturedSqliteCollection(
          profile!,
          storage!,
          (owner) => owner.replayOwnedCollectionOperation(
            guard,
            ownerIsCurrent: canReplay,
          ),
        );
        sqliteHistory = result.next;
        return BrowserDeleteReceipt(
          changed: true,
          current: canReplay(),
          persistenceConfirmed: result.persistenceConfirmed,
          historyAvailable: result.next != null,
        );
      }
      // This is explicitly the generic latest Core Undo/Redo operation.
      // Core's status lastStep can alias through MergeUndoEntries; it is not
      // a deletion-bound receipt. Recheck the displayed status and owner in
      // one exclusive native admission, never replay an uncertain RPC.
      final expected = coreHistoryStatus;
      if (expected == null || expectedGeneration != coreHistoryGeneration) {
        throw StateError('Core collection history changed');
      }
      return collections.withCoreCollection((owner, _) async {
        void verifyHistoryOwner() {
          if (!canReplay() ||
              !identical(owner, backend) ||
              expectedGeneration != _coreUndoGeneration) {
            throw StateError('Core collection history changed');
          }
        }

        verifyHistoryOwner();
        final services = _coreServicesFor(owner);
        final live = await services.getUndoStatus();
        verifyHistoryOwner();
        if (live != expected ||
            (redo ? live.redo.isEmpty : live.undo.isEmpty)) {
          _coreUndoGeneration++;
          _coreUndoStatus = live;
          coreHistoryStatus = null;
          throw StateError('Core collection history changed');
        }
        try {
          verifyHistoryOwner();
          final result = redo
              ? await services.redoCollection()
              : await services.undoCollection();
          coreHistoryStatus = null;
          coreHistoryGeneration = null;
          if (ownerCurrent()) {
            _coreUndoGeneration++;
            final committedGeneration = _coreUndoGeneration;
            _coreCanUndoNoteUpdate = false;
            _coreUndoStatus = null;
            // Pinned Core constructs UndoOutput.new_undo_status inside the
            // transaction, before end_undoable_operation publishes the inverse
            // step. A confirmed Undo response can omit the newly available
            // Redo label (and vice versa). Read the finalized status directly
            // in this same exclusive lease; never repeat the mutation.
            try {
              final finalized = await services.getUndoStatus();
              if (ownerCurrent() &&
                  _coreUndoGeneration == committedGeneration &&
                  finalized.lastStep == result.newStatus.lastStep) {
                _coreUndoStatus = finalized;
                coreHistoryStatus = finalized.deepCopy();
                coreHistoryGeneration = committedGeneration;
              }
            } on Object {
              // Mutation succeeded. Without a matching finalized status there
              // is no confirmed next generic history action.
            }
          }
          return BrowserDeleteReceipt(
            changed: true,
            current: canReplay(),
            persistenceConfirmed: true,
            historyAvailable: coreHistoryStatus != null,
          );
        } catch (_) {
          coreHistoryStatus = null;
          if (ownerCurrent()) {
            _coreUndoGeneration++;
            _coreCanUndoNoteUpdate = false;
            _coreUndoStatus = null;
            try {
              final latest = await services.getUndoStatus();
              if (ownerCurrent()) _coreUndoStatus = latest;
            } on Object {
              // No confirmed latest status. Do not replay the old request.
            }
          }
          rethrow;
        }
      }, exclusive: true);
    }

    var used = false;
    return BrowserDeletePlan(
      noteCount: before.notes.length,
      selectedCardCount: before.selectedCards.length,
      affectedCardCount: before.affected.length,
      sampleNoteIds: before.notes.take(3).map((note) => note.id.toString()),
      isOwnerCurrent: ownerCurrent,
      history: history,
      genericHistory: core,
      apply: () async {
        if (used) throw StateError('Deletion confirmation already used');
        used = true;
        verify();
        if (before.notes.isEmpty) {
          return const BrowserDeleteReceipt(
            changed: false,
            current: true,
            persistenceConfirmed: true,
          );
        }
        if (core) {
          return collections.withCoreCollection((owner, _) async {
            verify();
            if (!identical(owner, backend)) {
              throw StateError('Collection changed');
            }
            final services = _coreServicesFor(owner);
            equalToBefore(await coreCapture(services));
            verify();
            // One direct leased RPC. Never call the queued _core service here.
            Future<void> reconcileUncertain() async {
              // The previously displayed Core Undo head is no longer safe
              // after an uncertain RPC. Reconcile read-only for this owner.
              if (!ownerCurrent()) return;
              _coreUndoGeneration++;
              _coreCanUndoNoteUpdate = false;
              _coreUndoStatus = null;
              try {
                final status = await services.getUndoStatus();
                if (ownerCurrent()) _coreUndoStatus = status;
              } on Object {
                // No confirmed status; do not advertise an old Undo head.
              }
            }

            late final collection_proto.OpChangesWithCount result;
            try {
              result = await services.removeNotes(
                notes_proto.RemoveNotesRequest(cardIds: before.selectedCards),
              );
              // Pinned Core remove_notes_inner reports removed card count.
              // A successful reply with an unexpected count is uncertain.
              if (result.count != before.affected.length) {
                throw StateError('Deletion returned an unexpected card count');
              }
              if (ownerCurrent()) {
                final remainingCards = await services.searchCards(
                  'cid:${before.affected.map((card) => card.id).join(',')}',
                );
                if (ownerCurrent()) {
                  final remainingNotes = await services.searchNotes(
                    'nid:${before.notes.map((note) => note.id).join(',')}',
                  );
                  if (ownerCurrent() &&
                      (remainingCards.ids.isNotEmpty ||
                          remainingNotes.ids.isNotEmpty)) {
                    throw StateError('Deletion result could not be verified');
                  }
                }
              }
            } catch (_) {
              await reconcileUncertain();
              rethrow;
            }
            final changed = result.count > 0;
            if (changed && ownerCurrent()) {
              collection_proto.UndoStatus? status;
              try {
                status = await services.getUndoStatus();
              } on Object {
                // Deletion confirmed; no confirmed generic history status.
              }
              if (ownerCurrent()) {
                _coreUndoGeneration++;
                _coreCanUndoNoteUpdate = false;
                _coreUndoStatus = status;
                coreHistoryStatus = status?.deepCopy();
                coreHistoryGeneration = _coreUndoGeneration;
                _lastBulkActionChanged = true;
              }
            }
            return BrowserDeleteReceipt(
              changed: changed,
              current: current(),
              persistenceConfirmed: true,
              historyAvailable: coreHistoryStatus != null,
            );
          }, exclusive: true);
        }
        var committed = false;
        var persisted = true;
        try {
          await collections.withCapturedSqliteCollection(profile!, storage!, (
            owner,
          ) async {
            verify();
            await performBulkAction(
              CardBrowserBulkAction.delete,
              selected,
              capturedDeleteMode: mode,
              verifyDeleteOwner: verify,
              onCommitted: (generation) {
                committed = true;
                sqliteHistory = owner.captureOwnedCollectionReplayGuard(
                  generation,
                );
              },
              validateDelete: () async =>
                  equalToBefore(await localCapture(owner)),
              onDeletePersistenceUnconfirmed: () => persisted = false,
            );
          });
        } catch (_) {
          if (!committed) rethrow;
          persisted = false;
        }
        if (!persisted) sqliteHistory = null;
        return BrowserDeleteReceipt(
          changed: committed,
          current: current(),
          persistenceConfirmed: persisted,
          historyAvailable: sqliteHistory != null,
        );
      },
    );
  }

  @override
  Future<void> performBulkAction(
    CardBrowserBulkAction action,
    List<BrowserRowId> selectedRows, {
    Future<void> Function()? validateDelete,
    void Function(int)? onCommitted,
    BrowserColumnMode? capturedDeleteMode,
    void Function()? verifyDeleteOwner,
    void Function()? onDeletePersistenceUnconfirmed,
  }) async {
    _lastBulkActionChanged = !collections.coreOwnsCollection;
    if (selectedRows.isEmpty) return;
    if (collections.coreOwnsCollection) {
      await _performCoreBulkAction(action, selectedRows);
      return;
    }
    final storage = _storage;

    if (action == CardBrowserBulkAction.delete) {
      late List<models.Note> notes;
      late Set<Int64> noteIds;
      late Map<Int64, List<models.Card>> cardsByNote;
      late List<models.Card> cards;
      late List<models.RevlogEntry> revlogs;
      late Map<Int64, bool> existingCardGraves;
      late Map<Int64, bool> existingNoteGraves;
      late Int64 mtimeBefore;
      late int operationTimeMillis;
      late Int64 mtimeAfter;
      final committed = await storage.runUndoableCollectionOperation(
        operation: CollectionUndoOperation.deleteCards,
        onCommitted: onCommitted,
        advanceCounterOnCommitOnly: capturedDeleteMode != null,
        physicalBrowserDeletion: capturedDeleteMode != null,
        verifyBeforeCommit: verifyDeleteOwner,
        onPersistenceUnconfirmed: onDeletePersistenceUnconfirmed,
        // Core's graveyard table has no primary key, so append its typed
        // Core card/note grave variants alongside the captured table rows.
        captureSqlChanges: true,
        prepare: () async {
          if (validateDelete != null) await validateDelete();
          operationTimeMillis = DateTime.now().toUtc().millisecondsSinceEpoch;
          mtimeAfter = Int64(operationTimeMillis);
          // AnkiDroid resolves selected note rows to their card IDs before
          // calling Core's removeNotes. A selected note with no cards therefore
          // produces no deletion, matching the upstream behavior.
          final requestedNoteIds = (await storage.getCardsByIds(
            await _selectedCardIds(
              storage,
              selectedRows,
              mode: capturedDeleteMode,
            ),
          )).map((card) => card.noteId).toSet();
          notes = await storage.getNotesByIds(requestedNoteIds);
          noteIds = notes.map((note) => note.id).toSet();
          if (noteIds.isEmpty) return false;
          cardsByNote = await storage.cardsOfNotes(noteIds);
          cards = [for (final noteId in noteIds) ...?cardsByNote[noteId]];
          revlogs = [
            for (final card in cards)
              ...storage.revlog.getRevlogEntriesForCard(card.id),
          ];
          existingCardGraves = {
            for (final card in cards)
              card.id: storage.hasDeletionGrave(card.id, note: false),
          };
          existingNoteGraves = {
            for (final noteId in noteIds)
              noteId: storage.hasDeletionGrave(noteId, note: true),
          };
          mtimeBefore = storage.collectionModifiedAt;
          verifyDeleteOwner?.call();
          return true;
        },
        apply: () async {
          verifyDeleteOwner?.call();
          for (final noteId in noteIds) {
            for (final card in cardsByNote[noteId] ?? const <models.Card>[]) {
              for (final entry in storage.revlog.getRevlogEntriesForCard(
                card.id,
              )) {
                storage.revlog.removeRevlogEntry(entry.id);
              }
              await storage.removeCard(card.id);
              if (capturedDeleteMode == null ||
                  existingCardGraves[card.id] != true) {
                storage.addDeletionGrave(card.id, note: false);
              }
            }
            await storage.removeNote(noteId);
            if (capturedDeleteMode == null ||
                existingNoteGraves[noteId] != true) {
              storage.addDeletionGrave(noteId, note: true);
            }
          }
          await storage.updateCollectionModifiedAt(Int64(operationTimeMillis));
        },
        // Guarded Browser deletion replays the exact SQLite changeset;
        // the previous model callbacks remain only for non-preview callers.
        undo: capturedDeleteMode != null
            ? null
            : () async {
                for (final note in notes) {
                  await storage.addOrUpdateNote(copyNote(note));
                  if (existingNoteGraves[note.id] != true) {
                    storage.removeDeletionGrave(note.id, note: true);
                  }
                }
                for (final card in cards) {
                  await storage.addOrUpdateCard(card);
                  if (existingCardGraves[card.id] != true) {
                    storage.removeDeletionGrave(card.id, note: false);
                  }
                }
                for (final entry in revlogs) {
                  storage.restoreRevlogEntry(entry);
                }
                storage.restoreCollectionModifiedAt(mtimeBefore);
              },
        redo: capturedDeleteMode != null
            ? null
            : () async {
                for (final entry in revlogs) {
                  storage.revlog.removeRevlogEntry(entry.id);
                }
                for (final card in cards) {
                  await storage.removeCard(card.id);
                  storage.addDeletionGrave(card.id, note: false);
                }
                for (final note in notes) {
                  await storage.removeNote(note.id);
                  storage.addDeletionGrave(note.id, note: true);
                }
                storage.restoreCollectionModifiedAt(mtimeAfter);
              },
        collectAdditionalChanges: () => [
          if (capturedDeleteMode == null ||
              !storage.canCaptureEmptyCardDeletionGraves) ...[
            for (final card in cards)
              if (existingCardGraves[card.id] != true)
                CollectionUndoChange.graveAdded(
                  kind: CollectionUndoChangeKind.card,
                  objectId: card.id,
                  graveType: 0,
                ),
            for (final note in notes)
              if (existingNoteGraves[note.id] != true)
                CollectionUndoChange.graveAdded(
                  kind: CollectionUndoChangeKind.note,
                  objectId: note.id,
                  graveType: 1,
                ),
          ],
        ],
      );
      if (!committed) return;
      if (capturedDeleteMode == null) await updateSelection(const []);
      return;
    }

    late int operationTimeMillis;
    late Int64 modifiedAt;
    late List<models.Card> updates;
    late Map<Int64, models.Card> beforeById;
    late Int64 mtimeBefore;
    late Int64 mtimeAfter;
    Future<void> applyCards(Iterable<models.Card> values) async {
      for (final card in values) {
        await storage.updateCard(card);
      }
    }

    await storage.runUndoableCollectionOperation(
      operation: switch (action) {
        CardBrowserBulkAction.suspend => CollectionUndoOperation.suspendCards,
        CardBrowserBulkAction.bury => CollectionUndoOperation.buryCards,
        CardBrowserBulkAction.delete => CollectionUndoOperation.deleteCards,
      },
      captureSqlChanges: action != CardBrowserBulkAction.delete,
      prepare: () async {
        operationTimeMillis = DateTime.now().toUtc().millisecondsSinceEpoch;
        modifiedAt = Int64(operationTimeMillis ~/ 1000);
        mtimeAfter = Int64(operationTimeMillis);
        final cardIds = await _selectedCardIds(storage, selectedRows);
        if (cardIds.isEmpty) return false;

        final cards = await storage.getCardsByIds(cardIds);
        if (cards.isEmpty) return false;
        final allSuspended = cards.every(
          (card) => card.queue == models.CardQueue.suspended,
        );
        final allBuried = cards.every(
          (card) =>
              card.queue == models.CardQueue.schedBuried ||
              card.queue == models.CardQueue.userBuried,
        );
        final shouldRestore = action == CardBrowserBulkAction.suspend
            ? allSuspended
            : allBuried;
        updates = [];
        for (final card in cards) {
          final queue = switch (action) {
            CardBrowserBulkAction.suspend =>
              shouldRestore
                  ? _queueForType(card)
                  : card.queue == models.CardQueue.suspended
                  ? card.queue
                  : models.CardQueue.suspended,
            CardBrowserBulkAction.bury =>
              shouldRestore
                  ? _queueForType(card)
                  : card.queue == models.CardQueue.suspended
                  ? card.queue
                  : models.CardQueue.userBuried,
            CardBrowserBulkAction.delete => card.queue,
          };
          if (queue != card.queue) {
            updates.add(
              models.Card.fromProto(
                card.toProto()
                  ..queue = queue.value
                  ..usn = -1
                  ..mtimeSecs = modifiedAt,
              ),
            );
          }
        }
        if (updates.isEmpty) return false;
        beforeById = {for (final card in cards) card.id: card};
        mtimeBefore = storage.collectionModifiedAt;
        return true;
      },
      apply: () async {
        await applyCards(updates);
        await storage.updateCollectionModifiedAt(mtimeAfter);
      },
      undo: () async {
        await applyCards(beforeById.values);
        storage.restoreCollectionModifiedAt(mtimeBefore);
      },
      redo: () async {
        await applyCards(updates);
        storage.restoreCollectionModifiedAt(mtimeAfter);
      },
    );
  }

  Future<void> _performCoreBulkAction(
    CardBrowserBulkAction action,
    List<BrowserRowId> selectedRows,
  ) async {
    var changed = false;
    final rowIds = selectedRows
        .map((row) => Int64.parseInt(row.bigValue.toString()))
        .toSet()
        .toList(growable: false);
    if (action == CardBrowserBulkAction.delete) {
      final cardIds = <Int64>{};
      if (_mode == BrowserColumnMode.cards) {
        cardIds.addAll(rowIds);
      } else {
        for (final noteId in rowIds) {
          cardIds.addAll((await _core.cardsOfNote(noteId)).cids);
        }
      }
      if (cardIds.isEmpty) return;
      final result = await _core.removeNotes(
        notes_proto.RemoveNotesRequest(cardIds: cardIds.toList()),
      );
      changed = result.count > 0;
    } else {
      final cardIds = <Int64>{};
      if (_mode == BrowserColumnMode.cards) {
        cardIds.addAll(rowIds);
      } else {
        for (final noteId in rowIds) {
          cardIds.addAll((await _core.cardsOfNote(noteId)).cids);
        }
      }
      final cardStates = <cards_proto.Card>[];
      for (final cardId in cardIds) {
        cardStates.add(await _core.getCard(cardId));
      }
      if (cardStates.isEmpty) return;

      final allSuspended = cardStates.every((card) => card.queue == -1);
      final allBuried = cardStates.every(
        (card) => card.queue == -2 || card.queue == -3,
      );
      final shouldRestore = action == CardBrowserBulkAction.suspend
          ? allSuspended
          : allBuried;
      if (shouldRestore) {
        final result = await _core.restoreBuriedAndSuspendedCards(
          cards_proto.CardIds(cids: cardIds.toList(growable: false)),
        );
        changed = result.card;
      } else {
        final result = await _core.buryOrSuspendCards(
          scheduler_proto.BuryOrSuspendCardsRequest(
            cardIds: _mode == BrowserColumnMode.cards ? rowIds : const [],
            noteIds: _mode == BrowserColumnMode.notes ? rowIds : const [],
            mode: action == CardBrowserBulkAction.suspend
                ? scheduler_proto.BuryOrSuspendCardsRequest_Mode.SUSPEND
                : scheduler_proto.BuryOrSuspendCardsRequest_Mode.BURY_USER,
          ),
        );
        changed = result.count > 0;
      }
    }

    _lastBulkActionChanged = changed;
    if (!changed) return;
    await _recordCoreCollectionMutation();
    if (action == CardBrowserBulkAction.delete) {
      await updateSelection(const []);
    }
  }

  Future<void> _recordCoreCollectionMutation() async {
    _coreUndoGeneration++;
    _coreCanUndoNoteUpdate = false;
    try {
      _coreUndoStatus = await _core.getUndoStatus();
    } on Object {
      // A confirmed Core mutation remains undoable even if the optional status
      // read fails. Keep that action reachable with a generic label until a
      // later Core response provides the authoritative status again.
      _coreUndoStatus = collection_proto.UndoStatus(
        undo: 'Collection operation',
      );
    }
  }

  Future<List<Int64>> _selectedCardIds(
    CollectionSqliteStorage storage,
    List<BrowserRowId> selectedRows, {
    BrowserColumnMode? mode,
  }) async {
    if ((mode ?? _mode) == BrowserColumnMode.cards) {
      return selectedRows
          .map((row) => Int64.parseInt(row.bigValue.toString()))
          .toSet()
          .toList(growable: false);
    }
    final noteIds = selectedRows
        .map((row) => Int64.parseInt(row.bigValue.toString()))
        .toSet()
        .toList(growable: false);
    final cardsByNote = await storage.cardsOfNotes(noteIds);
    return [
      for (final noteId in noteIds)
        for (final card in cardsByNote[noteId] ?? const <models.Card>[])
          card.id,
    ];
  }

  Future<List<Int64>> _selectedCoreCardIds(
    List<BrowserRowId> selectedRows,
  ) async {
    if (_mode == BrowserColumnMode.cards) {
      return selectedRows
          .map((row) => Int64.parseInt(row.bigValue.toString()))
          .toSet()
          .toList(growable: false);
    }
    final noteIds = selectedRows
        .map((row) => Int64.parseInt(row.bigValue.toString()))
        .toSet();
    final cardIds = <Int64>{};
    for (final noteId in noteIds) {
      cardIds.addAll((await _core.cardsOfNote(noteId)).cids);
    }
    return cardIds.toList(growable: false);
  }

  models.CardQueue _queueForType(models.Card card) => switch (card.ctype) {
    models.CardType.newCard => models.CardQueue.newCard,
    models.CardType.review => models.CardQueue.review,
    models.CardType.learn || models.CardType.relearn =>
      card.due > 1000000000
          ? models.CardQueue.learn
          : models.CardQueue.dayLearn,
  };
}

@visibleForTesting
String imageFilenameFromNoteEditorField(String field) {
  final src = html_parser
      .parseFragment(field)
      .querySelector('img')
      ?.attributes['src'];
  return validateNoteEditorMediaBasename(src ?? field);
}

bool _sameCoreTagSet(List<String> actual, List<String> expected) =>
    setEquals(_coreTagKeys(actual), _coreTagKeys(expected));

Set<String> _coreTagKeys(List<String> tags) {
  final keys = <String>{};
  for (final raw in tags) {
    for (final tag in raw.split(RegExp(r'[ \u3000]+'))) {
      if (tag.isEmpty) continue;
      final normalized = CollectionSqliteStorage.normalizeTagPath(tag);
      keys.add(models.unicodeCaseFold(normalized));
    }
  }
  return keys;
}

Future<bool> _coreNormalizesNoteText(CoreCollectionServices services) async {
  final response = await services.getAllConfig();
  final decoded = response.json.isEmpty
      ? null
      : jsonDecode(utf8.decode(response.json));
  if (decoded is! Map) return true;
  final value = decoded['normalize_note_text'] ?? decoded['normalizeNoteText'];
  return value is bool ? value : true;
}

bool _sameCoreNoteField(
  String actual,
  String expected, {
  required bool normalizeText,
}) =>
    models.normalizeNoteField(actual, normalizeText: normalizeText) ==
    models.normalizeNoteField(expected, normalizeText: normalizeText);

bool _sameCoreIoFields(
  List<String> actual,
  List<String> expected, {
  required int imageIndex,
  required bool normalizeText,
  required List<int> fieldIndexes,
}) =>
    actual.length == expected.length &&
    fieldIndexes.every((index) {
      if (index == imageIndex) {
        try {
          final expectedFilename = imageFilenameFromNoteEditorField(
            expected[index],
          );
          final coreMarkup = '<img src="$expectedFilename">';
          return actual[index] == coreMarkup ||
              html_parser.parseFragment(actual[index]).outerHtml ==
                  html_parser.parseFragment(expected[index]).outerHtml;
        } on ArgumentError {
          return false;
        }
      }
      return _sameCoreNoteField(
        actual[index],
        expected[index],
        normalizeText: normalizeText,
      );
    });

bool _sameCoreIoRecoveryExtras(
  List<String> actual,
  List<String> expected, {
  required List<int> standardFields,
  required bool normalizeText,
}) =>
    actual.length == expected.length &&
    List<int>.generate(expected.length, (index) => index)
        .where((index) => !standardFields.contains(index))
        .every(
          (index) =>
              _sameCoreNoteField(
                actual[index],
                '',
                normalizeText: normalizeText,
              ) ||
              _sameCoreNoteField(
                actual[index],
                expected[index],
                normalizeText: normalizeText,
              ),
        );

/// Reads the top-level legacy deck `mid` without rounding JSON Int64 values.
///
/// `jsonDecode` converts large numbers to JavaScript doubles on Web, which can
/// change an ID before it is wrapped in [Int64]. The small scanner below finds
/// only the top-level member and parses its original integer token directly.
@visibleForTesting
Int64? legacyDeckNotetypeIdFromJsonBytes(List<int> other) {
  if (other.isEmpty) return null;
  try {
    final source = utf8.decode(other);
    // Keep the previous malformed-JSON behavior; the decoded number values
    // are deliberately ignored because JavaScript may round a large `mid`.
    final decoded = jsonDecode(source);
    if (decoded is! Map) return null;
    final range = _topLevelJsonValueRange(source, 'mid');
    if (range == null) return null;
    final rawValue = source.substring(range.start, range.end).trim();
    if (rawValue.startsWith('"')) {
      final value = jsonDecode(rawValue);
      return value is String ? _parseLegacyDeckModelId(value) : null;
    }
    if (!RegExp(r'^-?(?:0|[1-9][0-9]*)$').hasMatch(rawValue)) return null;
    return _parseLegacyDeckModelId(rawValue);
  } on Object {
    return null;
  }
}

({int start, int end})? _topLevelJsonValueRange(
  String source,
  String wantedKey,
) {
  var index = _skipJsonWhitespace(source, 0);
  if (index >= source.length || source[index] != '{') return null;
  index = _skipJsonWhitespace(source, index + 1);
  ({int start, int end})? result;
  while (index < source.length && source[index] != '}') {
    if (source[index] != '"') return null;
    final keyEnd = _jsonStringEnd(source, index);
    if (keyEnd == null) return null;
    final key = jsonDecode(source.substring(index, keyEnd));
    index = _skipJsonWhitespace(source, keyEnd);
    if (index >= source.length || source[index] != ':') return null;
    final valueStart = _skipJsonWhitespace(source, index + 1);
    final valueEnd = _jsonValueEnd(source, valueStart);
    if (valueEnd == null) return null;
    if (key == wantedKey) result = (start: valueStart, end: valueEnd);
    index = _skipJsonWhitespace(source, valueEnd);
    if (index < source.length && source[index] == ',') {
      index = _skipJsonWhitespace(source, index + 1);
    } else if (index >= source.length || source[index] != '}') {
      return null;
    }
  }
  if (index >= source.length || source[index] != '}') return null;
  if (_skipJsonWhitespace(source, index + 1) != source.length) return null;
  return result;
}

Int64? _parseLegacyDeckModelId(String value) {
  try {
    return Int64.parseInt(value);
  } on FormatException {
    return null;
  }
}

int _skipJsonWhitespace(String source, int index) {
  while (index < source.length) {
    final character = source.codeUnitAt(index);
    if (character != 0x20 &&
        character != 0x09 &&
        character != 0x0a &&
        character != 0x0d) {
      break;
    }
    index++;
  }
  return index;
}

int? _jsonStringEnd(String source, int start) {
  for (var index = start + 1; index < source.length; index++) {
    final character = source.codeUnitAt(index);
    if (character == 0x5c) {
      index++;
    } else if (character == 0x22) {
      return index + 1;
    }
  }
  return null;
}

int? _jsonValueEnd(String source, int start) {
  if (start >= source.length) return null;
  if (source[start] == '"') return _jsonStringEnd(source, start);
  if (source[start] != '{' && source[start] != '[') {
    var index = start;
    while (index < source.length &&
        source[index] != ',' &&
        source[index] != '}' &&
        source[index] != ']' &&
        source[index] != ' ' &&
        source[index] != '\t' &&
        source[index] != '\n' &&
        source[index] != '\r') {
      index++;
    }
    return index == start ? null : index;
  }

  final closing = <int>[];
  for (var index = start; index < source.length; index++) {
    final character = source.codeUnitAt(index);
    if (character == 0x22) {
      final end = _jsonStringEnd(source, index);
      if (end == null) return null;
      index = end - 1;
    } else if (character == 0x7b) {
      closing.add(0x7d);
    } else if (character == 0x5b) {
      closing.add(0x5d);
    } else if (character == 0x7d || character == 0x5d) {
      if (closing.isEmpty || closing.removeLast() != character) return null;
      if (closing.isEmpty) return index + 1;
    }
  }
  return null;
}

/// Reads and renders the selected browser results from the active collection.
final class CollectionCardBrowserPreviewLoader
    implements CardBrowserPreviewLoader {
  const CollectionCardBrowserPreviewLoader(this.collections);

  final CollectionRuntime collections;

  @override
  Future<CardBrowserPreviewSession> load({
    required BrowserColumnMode mode,
    required List<BrowserRowId> rowIds,
    required List<BrowserRowId> selectedRows,
  }) async {
    final storage = collections.storage;
    if (!collections.isInitialized || storage == null) {
      throw StateError(collections.sqliteStorageUnavailableMessage);
    }
    if (rowIds.isEmpty) throw StateError('Card Browser results are empty.');

    final cardsByNoteId = <String, List<models.Card>>{};
    if (mode == BrowserColumnMode.notes) {
      final noteIdsToLoad = <BigInt>{
        for (final row in rowIds) row.bigValue,
        for (final row in selectedRows) row.bigValue,
      };
      final cardsForNotes = await storage.cardsOfNotes(
        noteIdsToLoad.map((id) => Int64.parseInt(id.toString())),
      );
      for (final entry in cardsForNotes.entries) {
        cardsByNoteId[entry.key.toString()] = entry.value;
      }
      if (rowIds.any(
        (noteId) =>
            cardsByNoteId[noteId.bigValue.toString()]?.isNotEmpty != true,
      )) {
        throw StateError('A Card Browser note no longer has a preview card.');
      }
    }
    final payload = cardBrowserPreviewPayload(
      mode: mode,
      rowIds: rowIds,
      selectedRows: selectedRows,
      cardsByNoteId: {
        for (final entry in cardsByNoteId.entries)
          entry.key: [
            for (final card in entry.value) BigInt.parse(card.id.toString()),
          ],
      },
    );
    if (payload.cardIds.isEmpty) {
      throw StateError('The preview has no cards to show.');
    }
    if (payload.currentIndex < 0 ||
        payload.currentIndex >= payload.cardIds.length) {
      throw StateError('The selected Card Browser row is no longer available.');
    }

    final cards = await storage.getCardsByIds(
      payload.cardIds.map((id) => Int64.parseInt(id.toString())),
    );
    if (cards.length != payload.cardIds.length) {
      throw StateError('A preview card is no longer available.');
    }
    final notes = await storage.getNotesByIds(cards.map((card) => card.noteId));
    final notesById = {for (final note in notes) note.id.toString(): note};
    final notetypes = await storage.getNotetypesByIds(
      notes.map((note) => models.NotetypeId(note.notetypeId)),
    );
    final notetypesById = {
      for (final notetype in notetypes) notetype.id.toString(): notetype,
    };
    final decks = storage.decks.getAllDecksInNameOrder();
    final decksById = {for (final deck in decks) deck.id.toString(): deck};
    final previewCards = <CardBrowserPreviewCard>[];
    for (final card in cards) {
      final note = notesById[card.noteId.toString()];
      if (note == null) {
        throw StateError('A preview note is no longer available.');
      }
      final notetype = notetypesById[note.notetypeId.toString()];
      if (notetype == null) {
        throw StateError('A preview card template is no longer available.');
      }
      final deckId = card.originalDeckId.toInt() == 0
          ? card.deckId
          : card.originalDeckId;
      final sides = const models.BrowserCardTemplateRenderer().renderStudy(
        frontSideContent: (q) => reviewerFrontSideContent(
          q,
          css: notetype.config.css,
          ordinal: card.templateIdx,
        ),
        note: note,
        card: card,
        notetype: notetype,
        deckName: decksById[deckId.toString()]?.name ?? '(Deck)',
      );
      if (!sides.isAvailable) {
        throw StateError(
          'The card template could not be rendered (${sides.unavailableReason}).',
        );
      }
      previewCards.add(
        CardBrowserPreviewCard(
          id: BigInt.parse(card.id.toString()),
          questionHtml: sides.questionHtml!,
          answerHtml: sides.answerHtml!,
        ),
      );
    }
    return CardBrowserPreviewSession(
      cards: previewCards,
      currentIndex: payload.currentIndex,
    );
  }
}

/// Projects note-field HTML with Anki Core's `html_to_text_line(..., true)`
/// behavior used by the Browser sort-field column.
String browserHtmlToTextLine(
  String html, {
  required bool preserveMediaFilenames,
}) {
  var text = html.replaceAll(
    RegExp(r'<br\s*/?>|<div>|\n', caseSensitive: false),
    ' ',
  );
  if (preserveMediaFilenames) {
    text = text.replaceAllMapped(
      RegExp(
        r'''<\b(?:img|audio|video|object|source)\b(?:[^>]|"[^"]+?"|'[^']+?')+?\b(?:src|data)=(?:"([^"]+?)"[^>]*>|'([^']+?)'[^>]*>|([^ >]+?)(?:\x20[^>]*>|>))''',
        caseSensitive: false,
      ),
      (match) => ' ${match[1] ?? match[2] ?? match[3]} ',
    );
  } else {
    // BrowserCardTemplateRenderer annotates audio names with this source
    // marker; AnkiDroid's BrowserMultiColumnAdapter removes it when disabled.
    text = text.replaceAll(RegExp('🔉.*?🔉'), ' ');
  }
  text = text
      .replaceAll(RegExp(r'\[\[type:[^\]]+\]\]'), '')
      .replaceAllMapped(
        RegExp(r'\[sound:([^\]]+)\]'),
        (match) => preserveMediaFilenames ? match[1]! : '',
      )
      .replaceAll(
        RegExp(
          r'<!--.*?-->|<style.*?>.*?</style>|<script.*?>.*?</script>|<.*?>',
          dotAll: true,
          caseSensitive: false,
        ),
        '',
      );
  // The shared field-text helper uses Core's strict htmlescape 0.3.1 decoder.
  // Markup has already been removed above, so its media stripping is a no-op.
  return models.stripHtmlPreservingMediaFilenames(text).trim();
}

/// Combines the user's complete query with the selected-deck constraint.
///
/// Grouping the query first preserves its `OR` precedence when the selected
/// deck constraint is applied to every matching branch.
Node collectionCardBrowserSearchNode(String query, Int64 selectedDeckId) {
  final queryNodes = parse(query);
  if (selectedDeckId == Int64.ZERO) return GroupNode(queryNodes);
  return GroupNode([
    if (queryNodes.isNotEmpty) GroupNode(queryNodes),
    if (queryNodes.isNotEmpty) const BooleanNode(NodeKind.and),
    Search(DeckIdWithChildren(selectedDeckId)),
  ]);
}

bool _collectionCardBrowserUsesCurrentDeck(Node node) => switch (node) {
  GroupNode(:final nodes) => nodes.any(_collectionCardBrowserUsesCurrentDeck),
  NegatedNode(node: final child) => _collectionCardBrowserUsesCurrentDeck(child),
  Search(value: Deck(name: 'current')) => true,
  _ => false,
};

bool _collectionCardBrowserNeedsFieldCatalog(Node node) => switch (node) {
  GroupNode(:final nodes) => nodes.any(_collectionCardBrowserNeedsFieldCatalog),
  NegatedNode(node: final child) => _collectionCardBrowserNeedsFieldCatalog(
    child,
  ),
  Search(value: SingleFieldSearch(:final field)) => !(const {
    '*',
    '_*',
    '*_',
  }).contains(field),
  _ => false,
};

Iterable<Duplicates> _collectionCardBrowserDuplicateSearches(Node node) sync* {
  switch (node) {
    case GroupNode(:final nodes):
      for (final child in nodes) {
        yield* _collectionCardBrowserDuplicateSearches(child);
      }
    case NegatedNode(node: final child):
      yield* _collectionCardBrowserDuplicateSearches(child);
    case Search(value: final Duplicates duplicate):
      yield duplicate;
    default:
      break;
  }
}

Iterable<String> _collectionCardBrowserPresetNames(Node node) sync* {
  switch (node) {
    case GroupNode(:final nodes):
      for (final child in nodes) {
        yield* _collectionCardBrowserPresetNames(child);
      }
    case NegatedNode(node: final child):
      yield* _collectionCardBrowserPresetNames(child);
    case Search(value: Preset(:final name)):
      yield name;
    default:
      break;
  }
}

/// Converts the source-derived structured request plan into the shared search
/// AST, keeping filter joins and selected-deck precedence explicit.
Node collectionCardBrowserSearchNodeForRequest(
  BrowserSearchRequest request,
  Int64 selectedDeckId,
) {
  final filters = request.filters;
  if (filters.decks.isEmpty &&
      filters.flags.isEmpty &&
      filters.tags.isEmpty &&
      filters.noteTypes.isEmpty &&
      filters.cardStateCodes.isEmpty) {
    return collectionCardBrowserSearchNode(request.query, selectedDeckId);
  }
  final planned = _browserSearchPlanNode(buildBrowserSearchNodePlan(request));
  if (selectedDeckId == Int64.ZERO) return planned;
  if (planned is GroupNode && planned.nodes.isEmpty) {
    return Search(DeckIdWithChildren(selectedDeckId));
  }
  return GroupNode([
    planned,
    const BooleanNode(NodeKind.and),
    Search(DeckIdWithChildren(selectedDeckId)),
  ]);
}

Node _browserSearchPlanNode(BrowserSearchNodePlan plan) => switch (plan) {
  BrowserSearchGroupPlan(:final joiner, :final children) => GroupNode([
    for (var index = 0; index < children.length; index++) ...[
      if (index > 0)
        BooleanNode(
          joiner == BrowserSearchJoiner.and ? NodeKind.and : NodeKind.or,
        ),
      _browserSearchPlanNode(children[index]),
    ],
  ]),
  BrowserSearchTextTermPlan(:final text) => GroupNode(
    text.isEmpty ? const [] : parse(text),
  ),
  BrowserSearchDeckTermPlan(:final name) => Search(
    SearchNodeBuilder.fromDeckName(name),
  ),
  BrowserSearchFlagTermPlan(:final value) => Search(Flag(value.index)),
  BrowserSearchTagTermPlan(:final tag) => Search(
    SearchNodeBuilder.fromTagName(tag),
  ),
  BrowserSearchNoteTypeTermPlan(:final name) => Search(
    SearchNodeBuilder.fromNotetypeName(name),
  ),
  BrowserSearchCardStateTermPlan(:final value) => Search(
    State(switch (value) {
      BrowserSearchCardStateValue.newCard => StateKind.newCard,
      BrowserSearchCardStateValue.learning => StateKind.learning,
      BrowserSearchCardStateValue.review => StateKind.review,
      BrowserSearchCardStateValue.buried => StateKind.buried,
      BrowserSearchCardStateValue.suspended => StateKind.suspended,
    }),
  ),
};

BrowserSearchRequest _withDeckFilters(
  BrowserSearchRequest request,
  List<BrowserDeckNameId> decks,
) => BrowserSearchRequest(
  query: request.query,
  filters: BrowserSearchFilters(
    decks: decks,
    flags: request.filters.flags,
    tags: request.filters.tags,
    noteTypes: request.filters.noteTypes,
    cardStateCodes: request.filters.cardStateCodes,
  ),
);

final class _SqliteClozeFormatPort implements CardTemplateClozeFormatPort {
  const _SqliteClozeFormatPort({
    required this.current,
    required this.save,
    required this.preview,
  });
  final bool Function() current;
  final Future<CardTemplateEditorDocument> Function(
    CardTemplateEditorDocument,
    VoidCallback,
  )
  save;
  final Future<CardTemplateEditorPreview> Function(
    CardTemplateEditorDocument,
    int,
    VoidCallback,
  )
  preview;
  @override
  bool get isCurrent => current();
  @override
  Future<CardTemplateEditorDocument> saveFormats(
    CardTemplateEditorDocument edited,
    VoidCallback verifyRoute,
  ) => save(edited, verifyRoute);
  @override
  Future<CardTemplateEditorPreview> previewFormats(
    CardTemplateEditorDocument edited,
    int templateIndex,
    VoidCallback verifyRoute,
  ) => preview(edited, templateIndex, verifyRoute);
}

// Two different controllers can display the same physical Core handle.
// A write invalidates both receipts even when Core returns an identical
// wire message (for example, same-second no-op saves).
final _coreTemplateSaveGenerations = Expando<Map<Int64, Object>>();
Map<Int64, Object> _coreTemplateGenerationsFor(CoreBackendTransport owner) =>
    _coreTemplateSaveGenerations[owner] ??= {};

final class _CoreTemplateSaveReceipt implements CardTemplateCoreSavePort {
  _CoreTemplateSaveReceipt({
    required this.issuer,
    required this.id,
    required this.owner,
    required this.path,
    required notetypes_proto.Notetype source,
    required this.current,
    required this.currentOwner,
  }) : source = List<int>.unmodifiable(source.writeToBuffer());

  final CollectionCardBrowserController issuer;
  final Int64 id;
  final CoreBackendTransport owner;
  final String path;
  final List<int> source;
  final bool Function() current;
  final bool Function() currentOwner;
  bool invalidated = false;

  @override
  bool get isCurrent => !invalidated && current();

  @override
  Future<CardTemplateEditorDocument> save(
    CardTemplateEditorDocument edited,
    VoidCallback verifyRoute,
  ) => issuer._saveCapturedCoreTemplate(this, edited, verifyRoute);
}

final class _CoreTemplateSortFieldPort implements CardTemplateCoreSortFieldPort {
  _CoreTemplateSortFieldPort(this.receipt, notetypes_proto.Notetype source)
      : currentOrdinal = source.config.sortFieldIdx,
        fields = List.unmodifiable([
          for (final (ordinal, field) in source.fields.indexed)
            (ordinal: ordinal, name: field.name),
        ]);

  final _CoreTemplateSaveReceipt receipt;
  @override
  final int currentOrdinal;
  @override
  final List<({int ordinal, String name})> fields;
  @override
  bool get isCurrent => receipt.isCurrent;

  @override
  Future<CardTemplateEditorDocument> changeSortField(
    int ordinal,
    VoidCallback verifyRoute,
  ) => changeSortFieldWithProgress(ordinal, verifyRoute, (_, _, _) {}, () {});

  @override
  Future<CardTemplateEditorDocument> changeSortFieldWithProgress(
    int ordinal,
    VoidCallback verifyRoute,
    void Function(String stage, int done, int total) progress,
    VoidCallback dispatching,
  ) => receipt.issuer._changeCapturedCoreSortField(
      receipt, ordinal, verifyRoute, progress, dispatching,
  );
}

// Ordinary SQLite writes invalidate only this storage/type's Save receipts.
// This is not a global undo generation or a claim about historical type ABA.
final _sqliteTemplateSaveGenerations = Expando<Map<Int64, Object>>();
Map<Int64, Object> _sqliteTemplateGenerationsFor(CollectionSqliteStorage owner) =>
    _sqliteTemplateSaveGenerations[owner] ??= {};


final class _CommittedFieldDraftAdd {
  _CommittedFieldDraftAdd({
    required this.receipt, required List<String> fields, required List<String> tags,
    required this.media, required Map<String, (List<int>, String)> images,
  }) : fields = List.unmodifiable(fields), tags = List.unmodifiable(tags),
       images = Map.unmodifiable({
         for (final entry in images.entries)
           entry.key: (List<int>.unmodifiable(entry.value.$1), entry.value.$2),
       });

  final SqliteGuardedAddReceipt receipt;
  final List<String> fields, tags;
  final NoteEditorDraftMedia? media;
  final Map<String, (List<int>, String)> images;
}

final class _SqlitePreparedFieldConversion {
  _SqlitePreparedFieldConversion(this.issuer, this.field, this.source,
      notetypes_proto.ChangeNotetypeInfo info) : info = info.deepCopy();
  final CollectionCardBrowserController issuer;
  final _SqliteEditorFieldReceipt field;
  final SqliteFieldConversionSource source;
  final notetypes_proto.ChangeNotetypeInfo info;
  bool consumed = false;
}

final class _SqliteEditorFieldReceipt implements NoteEditorFieldReceipt {
  _SqliteEditorFieldReceipt({
    required this.issuer,
    required this.source,
    required this.owner,
    required this.profile,
    required this.currentOwner,
    this.noteIdentity,
  });

  final CollectionCardBrowserController issuer;
  final SqliteFieldStructureSource source;
  final CollectionSqliteStorage owner;
  final ProfileId profile;
  final bool Function() currentOwner;
  final SqliteEditorNoteIdentitySource? noteIdentity;

  @override
  bool get isCurrent => currentOwner() && source.isCurrent;

  @override
  bool sameSourceAs(NoteEditorFieldReceipt other) =>
      other is _SqliteEditorFieldReceipt &&
      identical(other.issuer, issuer) &&
      identical(other.owner, owner) &&
      other.profile == profile &&
      other.isCurrent && isCurrent &&
      source.sameSourceAs(other.source);
}

final class _SqliteOrdinaryNoteReceipt implements NoteEditorOrdinarySaveReceipt {
  _SqliteOrdinaryNoteReceipt({
    required this.issuer,
    required this.source,
    required this.owner,
    required this.profile,
    required this.currentOwner,
  });

  final CollectionCardBrowserController issuer;
  final SqliteOrdinaryNoteSource source;
  final CollectionSqliteStorage owner;
  final ProfileId profile;
  final bool Function() currentOwner;
  bool _expired = false;

  @override
  Future<void> save(
    List<String> fields, List<String> tags, void Function() verifyRoute,
  ) => _save(fields, tags, verifyRoute);

  Future<void> _save(
    List<String> fields, List<String> tags, void Function() verifyRoute, {
    NoteEditorDraftMedia? media,
    bool alreadyHeld = false,
  }) async {
    final desiredFields = List<String>.unmodifiable(fields);
    final desiredTags = List<String>.unmodifiable(tags);
    void verify() {
      verifyRoute();
      if (_expired || !currentOwner() ||
          (media != null && !identical(media.owner, owner))) {
        throw StateError('The ordinary note editor changed; reopen before saving.');
      }
      if (!owner.ordinaryNoteSourceUsable) {
        _expired = true;
        throw NoteEditorOrdinarySaveUnconfirmed(
          StateError('The original note storage must be reopened.'),
          requiresCollectionReopen: true,
        );
      }
    }

    verify();
    SqliteOrdinaryNoteSaveAdmission? admission;
    try {
      Future<bool> write(CollectionSqliteStorage actual) async {
          if (!identical(actual, owner)) throw StateError('Wrong note storage.');
          verify();
          final edited = source.note;
          if (desiredFields.length != edited.fields.length) {
            throw StateError('The note field structure changed.');
          }
          edited.fieldsMut().setAll(0, desiredFields);
          edited.tags
            ..clear()
            ..addAll(desiredTags);
          final request = SqliteOrdinaryNoteSaveAdmission(
            source: source, verifyOwner: verify,
            allowEditorMedia: media != null,
          );
          admission = request;
          final saved = await actual.updateExistingNote(
            edited, ordinaryAdmission: request,
            prepareEditorMedia: media == null ? null : issuer._prepareDraftMedia(
              storage: actual, media: media, expectedType: edited.notetypeId,
              expectedLabels: source.notetype.fields.map((field) => field.name).toList(),
              fields: desiredFields, isCurrent: () { verify(); return true; },
            ),
          );
          verify();
          final readback = await actual.captureOrdinaryNoteSource(
            edited.id, verifyOwner: verify, includeWriteSideRows: saved.changed,
            writeSideTags: saved.undoRecord?.addedTags ?? const [],
          );
          verify();
          final note = readback.note;
          final expectedNote = media != null && !saved.changed ? source.note : saved.note;
          if (!request.matchesReadback(readback) ||
              note.id != expectedNote.id ||
              note.guid != expectedNote.guid ||
              note.notetypeId != expectedNote.notetypeId ||
              !listEquals(note.fields, expectedNote.fields) ||
              !listEquals(note.tags, expectedNote.tags)) {
            throw StateError('The ordinary note save did not match its readback.');
          }
          return saved.changed;
      }
      final changed = alreadyHeld ? await write(owner) :
          await issuer.collections.withCapturedSqliteCollection(profile, owner, write);
      verify();
      if (changed) _expired = true;
    } on Object catch (error, stack) {
      if (error is SqliteOrdinaryNoteUnconfirmed ||
          admission?.persistenceUnconfirmed == true ||
          admission?.committed == true) {
        _expired = true;
        Error.throwWithStackTrace(
          NoteEditorOrdinarySaveUnconfirmed(error,
            requiresCollectionReopen: !owner.ordinaryNoteSourceUsable), stack,
        );
      }
      rethrow;
    }
  }
}

final class _SqliteTemplateSaveReceipt implements CardTemplateSqliteSavePort {
  _SqliteTemplateSaveReceipt({
    required this.issuer,
    required this.source,
    required this.owner,
    required this.profile,
    required this.currentOwner,
    required this.current,
    required this.documentFor,
  });

  final CollectionCardBrowserController issuer;
  final SqliteTemplateEditorSource source;
  final CollectionSqliteStorage owner;
  final ProfileId profile;
  final bool Function() currentOwner;
  final bool Function() current;
  final CardTemplateEditorDocument Function(SqliteTemplateEditorSource) documentFor;
  bool invalidated = false;

  @override
  bool get isCurrent => !invalidated && current();

  @override
  Future<CardTemplateEditorDocument> save(
    CardTemplateEditorDocument edited,
    VoidCallback verifyRoute,
  ) => issuer._saveCapturedSqliteTemplate(this, edited, verifyRoute);

  @override
  Future<CardTemplateEditorDocument> restoreStock(VoidCallback verifyRoute) =>
      issuer._restoreCapturedSqliteStock(this, verifyRoute);
}

final class _SqliteTemplateFieldRenamePort implements CardTemplateFieldRenamePort {
  _SqliteTemplateFieldRenamePort(this.receipt)
      : fields = List.unmodifiable([
          for (final (ordinal, field) in receipt.source.notetype.fields.indexed)
            (ordinal: ordinal, id: field.config.id, name: field.name),
        ]);

  final _SqliteTemplateSaveReceipt receipt;
  @override
  final List<({int ordinal, Int64 id, String name})> fields;

  @override
  bool get isCurrent => receipt.isCurrent && receipt.source.fieldStructure.isCurrent;

  @override
  models.FieldRenameProposal plan(int ordinal, Int64 id, String newName) {
    if (!isCurrent) throw StateError('The field source changed; reload first.');
    return models.planFieldRename(
      notetype: receipt.source.notetype,
      fieldOrdinal: ordinal,
      fieldId: id,
      newName: newName,
    );
  }

  @override
  Future<CardTemplateEditorDocument> apply(
    models.FieldRenameProposal confirmed,
    VoidCallback verifyRoute,
  ) => receipt.issuer._renameCapturedSqliteField(receipt, confirmed, verifyRoute);
}

final class _SqliteTemplateSortFieldPort implements CardTemplateSortFieldPort {
  _SqliteTemplateSortFieldPort({
    required this.currentOrdinal,
    required List<({int ordinal, String name})> fields,
    required this.current,
    required this.change,
  }) : fields = List.unmodifiable(fields);

  @override
  final int currentOrdinal;
  @override
  final List<({int ordinal, String name})> fields;
  final bool Function() current;
  final Future<CardTemplateEditorDocument> Function(
    int ordinal,
    VoidCallback verifyRoute,
  )
  change;

  @override
  bool get isCurrent => current();

  @override
  Future<CardTemplateEditorDocument> changeSortField(
    int ordinal,
    VoidCallback verifyRoute,
  ) => change(ordinal, verifyRoute);
}

Int64 _toInt64(Object id) => Int64.parseInt(id.toString());

void _checkSample(CardTemplateEditorDocument edited, int index, int ordinal) {
  if (!edited.isCloze) return;
  final draft = edited.templates[index];
  if ([draft.question, draft.answer].any(
    (text) => templateIssue(text, edited.fieldNames, ordinal + 1) != null,
  )) {
    throw SampleTemplateIssue(ordinal + 1);
  }
}

({String question, String answer}) coreStudySides(
  Iterable<rendering_proto.RenderedTemplateNode> questionNodes,
  Iterable<rendering_proto.RenderedTemplateNode> answerNodes, {
  String css = '',
  int ordinal = 0,
}) {
  String render(
    Iterable<rendering_proto.RenderedTemplateNode> nodes,
    String front,
  ) => nodes.map((node) {
    if (node.hasText()) return node.text;
    if (!node.hasReplacement()) return '';
    return node.replacement.fieldName == 'FrontSide'
        ? front
        : node.replacement.currentText;
  }).join();
  final question = render(questionNodes, '');
  return (
    question: question,
    answer: render(
      answerNodes,
      reviewerFrontSideContent(question, css: css, ordinal: ordinal),
    ),
  );
}  final Expando<NoteEditorImmediateMediaUnconfirmed> _immediateImageReceipts =
      Expando<NoteEditorImmediateMediaUnconfirmed>('owned immediate image receipt');
  final Expando<_CommittedFieldDraftAdd> _committedFieldAdds =
      Expando<_CommittedFieldDraftAdd>('original field draft Add');

