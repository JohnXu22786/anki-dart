/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async' show unawaited;
import 'dart:collection';

import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as nt;

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart' show UnsafeClozeConversion;
import 'package:anki_dart/anki_dart.dart';
import 'package:anki_search_parser/anki_search_parser.dart' as search;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'card_browser_row_colors.dart';
import 'card_browser_preview.dart';
import 'card_browser_preview_screen.dart';
import 'card_info_screen.dart';
import 'l10n/app_localizations.dart';
import 'note_editor_screen.dart';

export 'card_browser_row_colors.dart';

/// One host-projected column in the Card Browser table.
///
/// The backend supplies its current order and localized label. [type] connects
/// the display to AnkiDroid's shared column and sorting contracts.
final class CardBrowserColumn {
  const CardBrowserColumn({required this.type, required this.label});

  final BrowserColumn type;
  final String label;
}

/// A row with a stable card or note ID and host-rendered cell text.
final class CardBrowserRow {
  CardBrowserRow({
    required this.id,
    required Map<String, String> cells,
    this.fontName = '',
    this.fontSize = 0,
    this.color = CardBrowserRowColor.defaultColor,
    this.error,
    Map<String, bool> rtlCells = const {},
    Map<String, CardBrowserElideMode> elideModes = const {},
  }) : cells = Map.unmodifiable(cells),
       rtlCells = Map.unmodifiable(rtlCells),
       elideModes = Map.unmodifiable(elideModes);

  final BrowserRowId id;
  final Map<String, String> cells;
  final String fontName;
  final int fontSize;
  final CardBrowserRowColor color;
  final BrowserRowError? error;
  final Map<String, bool> rtlCells;
  final Map<String, CardBrowserElideMode> elideModes;
}

enum BrowserRowError { databaseCheckRequired }

enum CardBrowserElideMode { right, middle }

/// The immutable data shown by one completed Card Browser request.
final class CardBrowserSnapshot {
  CardBrowserSnapshot({
    required List<CardBrowserColumn> columns,
    required List<CardBrowserRow> rows,
    this.sortType = const BrowserSortNoOrdering(),
    this.mode = BrowserColumnMode.cards,
  }) : columns = List.unmodifiable(columns),
       rows = List.unmodifiable(rows);

  final List<CardBrowserColumn> columns;
  final List<CardBrowserRow> rows;
  final BrowserSortType sortType;
  final BrowserColumnMode mode;
}

enum CardBrowserBulkAction { suspend, bury, delete }

enum _BrowserBulkMenuAction {
  suspend,
  bury,
  delete,
  mark,
  setFlag,
  due,
  grade,
  replace,
  reset,
  move,
  reorder,
  addTag,
  removeTag,
  convert,
  exportNotes,
}

final class BrowserSchedulingLimit extends UnsupportedError {
  BrowserSchedulingLimit.newOnly() : super('Only new cards can be repositioned.');
  BrowserSchedulingLimit.filtered() : super('Filtered deck');
  BrowserSchedulingLimit.fsrs() : super('FSRS');
  BrowserSchedulingLimit.siblings() : super('Sibling burial');
  BrowserSchedulingLimit.buried() : super('Buried');
  BrowserSchedulingLimit.learning() : super('Learning');
  BrowserSchedulingLimit.suspended() : super('Suspended');

  String describe(AppLocalizations strings) {
    if (message == 'Only new cards can be repositioned.') return message!;
    final reason = switch (message) {
      'FSRS' => 'FSRS',
      'Sibling burial' => strings.deckOptionsBurySiblingsTitle,
      'Buried' => strings.browserFilterCardStateBuried,
      'Learning' => strings.browserFilterCardStateLearning,
      'Suspended' => strings.browserFilterCardStateSuspended,
      _ => strings.browserDueFiltered,
    };
    return '$reason — ${strings.batchCore}';
  }
}

enum BrowserBatchKind {
  due,
  grade,
  replace,
  reset,
  move,
  reorder,
  addTag,
  removeTag,
  convert,
  exportNotes,
}

typedef BrowserBatchPlan = ({
  int cards,
  int notes,
  String sample,
  Future<void> Function() apply,
});

final class IncompatibleNoteTypes extends StateError {
  IncompatibleNoteTypes()
    : super('Select notes of one type and choose a different destination type.');
}

typedef ChooseMapping = Future<nt.ChangeNotetypeRequest?> Function(
  nt.ChangeNotetypeInfo,
);

abstract interface class BrowserConversionController {
  Future<BrowserBatchPlan> previewConversion(
    List<BrowserRowId> rows,
    String target,
    ChooseMapping choose,
  );
}

abstract interface class BrowserFieldConversionController {
  bool get requiresBrowserFieldConversionReceipt;
  Future<BrowserBatchPlan> previewFieldConversion(
    List<BrowserRowId> rows, String target, ChooseMapping choose,
    void Function() verifyRoute,
  );
}

final class _BrowserConversionRouteWitness {
  _BrowserConversionRouteWitness(this.route)
      : _animation = route.animation, _secondary = route.secondaryAnimation {
    _animation?.addStatusListener(_status);
    _secondary?.addStatusListener(_status);
    _secondary?.addListener(_observe);
    _observe();
  }
  final ModalRoute<dynamic> route;
  final Animation<double>? _animation, _secondary;
  bool _valid = true;
  bool _disposed = false;

  void _status(AnimationStatus _) => _observe();
  void _observe() {
    if (_disposed || !_valid) return;
    final animation = _animation;
    final secondary = _secondary;
    if (!route.isCurrent ||
        (animation != null && animation.status != AnimationStatus.completed) ||
        (secondary != null &&
            (secondary.status != AnimationStatus.dismissed || secondary.value != 0))) {
      _valid = false;
    }
  }
  bool get current {
    _observe();
    return _valid && !_disposed;
  }
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _valid = false;
    _animation?.removeStatusListener(_status);
    _secondary?.removeStatusListener(_status);
    _secondary?.removeListener(_observe);
  }
}

abstract interface class BrowserBatchController {
  bool supportsBatch(BrowserBatchKind kind);
  Future<void> checkBatchSelection(
    List<BrowserRowId> rows,
    BrowserBatchKind kind,
  );
  Future<BrowserBatchPlan> previewBatch(
    List<BrowserRowId> selected,
    BrowserBatchKind kind,
    String input,
    String replacement,
  );
}

/// Source-compatible mark action for selected Card Browser rows.
abstract interface class CardBrowserBulkMarkController {
  Future<void> performBulkMarkAction(List<BrowserRowId> selectedRows);
}

/// Source-compatible flag action for selected Card Browser rows.
abstract interface class CardBrowserBulkFlagController {
  Future<void> performBulkFlagAction(
    List<BrowserRowId> selectedRows,
    PreviewerFlag flag,
  );
}

abstract interface class CardBrowserBulkActionAvailability {
  bool get canPerformBulkActions;
}

/// Reports whether the last bulk action was confirmed to change the collection.
abstract interface class CardBrowserBulkActionOutcomeController {
  bool get lastBulkActionChanged;
}

/// Read-only deletion preview. Its apply capability is single-use and bound
/// to the exact collection, selection and sibling-card snapshot.
typedef BrowserDeleteHistory = Future<BrowserDeleteReceipt> Function(
  bool redo,
  int expectedGeneration,
  bool Function() isCurrent,
);

final class BrowserDeletePlan {
  BrowserDeletePlan({
    required this.noteCount,
    required this.selectedCardCount,
    required this.affectedCardCount,
    required Iterable<String> sampleNoteIds,
    required this.apply,
    required this.isOwnerCurrent,
    this.history,
    this.genericHistory = false,
  }) : sampleNoteIds = List.unmodifiable(sampleNoteIds);

  final int noteCount;
  final int selectedCardCount;
  final int affectedCardCount;
  final List<String> sampleNoteIds;
  final Future<BrowserDeleteReceipt> Function() apply;
  final bool Function() isOwnerCurrent;
  final BrowserDeleteHistory? history;
  final bool genericHistory;
}

final class BrowserDeleteReceipt {
  const BrowserDeleteReceipt({
    required this.changed,
    required this.current,
    required this.persistenceConfirmed,
    this.historyAvailable = false,
  });
  final bool changed;
  final bool current;
  final bool persistenceConfirmed;
  final bool historyAvailable;
}

abstract interface class CardBrowserDeletePreviewController {
  bool Function() captureSnapshotOwner(CardBrowserSnapshot snapshot);
  Future<BrowserDeletePlan> prepareBrowserDelete(
    CardBrowserSnapshot snapshot,
    List<BrowserRowId> rows,
    bool Function() isCurrent,
  );
}

/// One immutable read of named searches. Mutations and verification are
/// bound to the same physical/config receipt, not a later collection.
final class BrowserSavedSearchView {
  BrowserSavedSearchView({
    required Iterable<BrowserSavedSearch> entries,
    required this.verify,
    required this.add,
    required this.remove,
  }) : entries = List.unmodifiable(entries);

  final List<BrowserSavedSearch> entries;
  final Future<void> Function(bool Function() current) verify;
  final Future<(bool, List<BrowserSavedSearch>)> Function(
    BrowserSavedSearch search,
    bool Function() current,
  )
  add;
  final Future<(bool, List<BrowserSavedSearch>)> Function(
    String name,
    bool Function() current,
  )
  remove;
}

final class BrowserSavedSearchAdmission {
  const BrowserSavedSearchAdmission({
    required this.isCurrent,
    required this.collectionCurrent,
    required this.read,
  });
  final bool Function() isCurrent;
  final bool Function() collectionCurrent;
  final Future<BrowserSavedSearchView> Function(bool Function() current) read;
}

final class _SavedSearchRecovery {
  const _SavedSearchRecovery(this.controller, this.collectionCurrent);
  final CardBrowserController controller;
  final bool Function() collectionCurrent;
}

final class BrowserSavedSearchPersistenceUnconfirmed implements Exception {
  const BrowserSavedSearchPersistenceUnconfirmed();
}

abstract interface class CardBrowserSavedSearchController {
  BrowserSavedSearchAdmission? captureSavedSearches(
    CardBrowserSnapshot snapshot,
  );
}

/// Backend and navigation boundary for the cross-platform Card Browser.
///
/// Implementations execute query/search, collection IO, sort persistence,
/// selection actions, preview, and editor navigation outside the widget.
abstract interface class CardBrowserController {
  Future<CardBrowserSnapshot> load();
  Future<CardBrowserSnapshot> search(String query);
  Future<List<BrowserSavedSearch>> loadSavedSearches();
  Future<(bool, List<BrowserSavedSearch>)> addSavedSearch(
    BrowserSavedSearch savedSearch,
  );
  Future<(bool, List<BrowserSavedSearch>)> deleteSavedSearch(String name);
  Future<CardBrowserSnapshot> updateSort(BrowserSortType sortType);
  Future<void> openColumnOptions(BrowserColumn column);
  Future<void> manageColumns();
  Future<void> saveColumns(List<BrowserColumn> columns);
  Future<void> updateSelection(List<BrowserRowId> selectedRows);
  Future<void> preview(BrowserRowId rowId);
  Future<void> edit(BrowserRowId rowId);
  Future<void> performBulkAction(
    CardBrowserBulkAction action,
    List<BrowserRowId> selectedRows,
  );
}

/// Collection-backed editor and refresh capability used by the shared route.
abstract interface class CardBrowserNoteEditorController
    implements NoteEditorPort {
  Future<Int64> resolveNoteIdForRow(BrowserRowId rowId);
  Future<CardBrowserSnapshot> refresh();
}

abstract interface class CardBrowserNewNoteEditorController
    implements CardBrowserNoteEditorController, NewNoteEditorPort {}

/// Read-only Card Info capability for a selected card in the active collection.
abstract interface class CardBrowserCardInfoController {
  Future<CardInfoData?> loadCardInfo(BigInt cardId);
}

abstract interface class CardBrowserCapturedCardInfoController {
  CardInfoAdmission? captureCardInfo(
    CardBrowserSnapshot snapshot,
    BrowserRowId row,
  );
}

abstract interface class CardBrowserCardInfoAvailability {
  bool get canLoadCardInfo;
}

/// Note-update-only collection undo exposed on source-matched browser surfaces.
abstract interface class CardBrowserNoteUpdateUndoController {
  bool get canUndoNoteUpdate;
  bool get noteUpdateUndoPending;
  Future<void> undoLastNoteUpdate();
}

/// Collection operation history for source-compatible browser bulk undo.
abstract interface class CardBrowserCollectionUndoController {
  bool get canUndoCollectionOperation;
  bool get canRedoCollectionOperation;
  String? get collectionUndoLabel;
  String? get collectionRedoLabel;
  bool get collectionUndoIsCustom;
  bool get collectionRedoIsCustom;
  int get collectionUndoGeneration;
  bool get collectionUndoHasEntryAtCurrentGeneration;
  Future<void> undoLastCollectionOperation();
  Future<void> redoLastCollectionOperation();
}

String _localizedCollectionUndoLabel(
  AppLocalizations strings,
  String label, {
  bool isCustom = false,
}) => isCustom
    ? label == 'Set Card Flag'
          ? strings.collectionUndoLabelSetCardFlag
          : label == 'Toggle Mark'
          ? strings.browserPreviewMark
          : strings.collectionUndoCustomOperation(label)
    : switch (label) {
        'updateNote' => strings.collectionUndoLabelEditNote,
        'suspendCards' => strings.collectionUndoLabelSuspendCards,
        'buryCards' => strings.collectionUndoLabelBuryCards,
        'deleteCards' => strings.collectionUndoLabelDeleteCards,
        'unburyCards' => strings.collectionUndoLabelUnburyCards,
        'emptyFilteredDeck' => strings.collectionUndoLabelEmptyFilteredDeck,
        'buildFilteredDeck' => strings.collectionUndoLabelBuildFilteredDeck,
        'extendStudyLimits' => strings.collectionUndoLabelExtendStudyLimits,
        'changeDeckDescription' =>
          strings.collectionUndoLabelChangeDeckDescription,
        'changeDeckDailyLimits' => strings.collectionUndoLabelChangeDeckLimits,
        'changeDeckOptions' => strings.collectionUndoLabelChangeDeckOptions,
        'createDeck' => strings.collectionUndoLabelCreateDeck,
        'deleteDeck' => strings.collectionUndoLabelDeleteDeck,
        'renameDeck' => strings.collectionUndoLabelRenameDeck,
        _ => strings.browserCollectionAction,
      };

/// Optional mode capability for controllers backed by a collection browser.
abstract interface class CardBrowserModeController {
  Future<CardBrowserSnapshot> updateMode(BrowserColumnMode mode);
}

/// Optional request capability for controllers that restore structured
/// history filters separately from the query text.
abstract interface class CardBrowserSearchRequestController {
  Future<CardBrowserSnapshot> searchRequest(BrowserSearchRequest request);
}

/// Optional persistent search-history capability.
abstract interface class CardBrowserSearchHistoryController {
  Future<List<BrowserSearchHistoryEntry>> loadSearchHistory();
  Future<BrowserSearchRequest> restoreSearchHistoryEntry(
    BrowserSearchHistoryEntry entry,
  );
  Future<void> removeSearchHistoryEntry(BrowserSearchHistoryEntry entry);
  Future<void> clearSearchHistory();
}

/// Optional collection projection that resolves and canonicalizes history
/// entries for display without changing their persisted identity.
typedef CardBrowserSearchHistoryDisplayItem = ({
  String? searchString,
  bool includesStructuredFilters,
});

abstract interface class CardBrowserSearchHistoryDisplayController {
  Future<List<CardBrowserSearchHistoryDisplayItem>>
  loadSearchHistoryDisplayItems(List<BrowserSearchHistoryEntry> entries);
}

/// Active-collection values that can be selected in the filter editor.
final class CardBrowserSearchFilterOptions {
  CardBrowserSearchFilterOptions({
    required List<BrowserDeckNameId> decks,
    required List<BrowserNoteTypeNameId> noteTypes,
    required List<String> tags,
  }) : decks = List.unmodifiable(decks),
       noteTypes = List.unmodifiable(noteTypes),
       tags = List.unmodifiable(tags);

  final List<BrowserDeckNameId> decks;
  final List<BrowserNoteTypeNameId> noteTypes;
  final List<String> tags;
}

/// Optional collection lookup used to populate the structured filter editor.
abstract interface class CardBrowserSearchFilterOptionsController {
  Future<CardBrowserSearchFilterOptions> loadSearchFilterOptions();
}

/// Active-collection field names used by the advanced field-search chooser.
abstract interface class CardBrowserAdvancedSearchController {
  Future<List<String>> loadSearchFieldNames();
}

/// Optional collection browser deck selection and one-time route intent.
abstract interface class CardBrowserDeckSelectionController {
  Future<void> initializeBrowser({required Int64? launchDeckId});
  Future<Int64?> loadSelectedBrowserDeck();
  Future<String?> loadSelectedBrowserDeckName();
  Future<CardBrowserSnapshot> selectBrowserDeck(Int64? deckId);
}

/// Optional collection-backed support for a complete mapped launch request.
abstract interface class CardBrowserLaunchRequestController {
  int? get launchCardIdToBeScrolledTo;

  Future<void> initializeBrowserLaunchRequest({
    required Int64? launchDeckId,
    required BrowserLaunchOption? launchOption,
  });
}

/// Responsive Card Browser UI shared by Flutter's mobile and desktop targets.
final class CardBrowserScreen extends StatefulWidget {
  const CardBrowserScreen({
    required this.controller,
    this.launchDeckId,
    this.launchOption,
    this.onSearchEdited,
    this.onClose,
    super.key,
  });

  final CardBrowserController controller;
  final Int64? launchDeckId;
  final BrowserLaunchOption? launchOption;
  final ValueChanged<String>? onSearchEdited;
  final VoidCallback? onClose;

  @override
  State<CardBrowserScreen> createState() => _CardBrowserScreenState();
}

enum _BrowserLoadState { loading, loaded, searching, failed }

final class _CardBrowserScreenState extends State<CardBrowserScreen> {
  static const _wideLeadingWidth = 52.0;
  static const _wideColumnWidth = 180.0;
  static const _widePrimaryColumnWidth = 320.0;

  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _browserFocusNode = FocusNode();
  final _resultsScrollController = ScrollController();
  final LinkedHashSet<BrowserRowId> _selectedRows = LinkedHashSet();
  final BrowserSearchHistoryDisplayModel _historyDisplay =
      BrowserSearchHistoryDisplayModel();
  List<BrowserSearchHistoryEntry> _searchHistory = const [];
  List<CardBrowserSearchHistoryDisplayItem> _searchHistoryDisplayItems =
      const [];
  BrowserSearchFilters _searchFilters = const BrowserSearchFilters();
  Int64? _selectedBrowserDeckId;
  String? _selectedBrowserDeckName;
  bool _browserControllerInitialized = false;
  bool _searchFocused = false;
  CardBrowserSnapshot? _snapshot;
  _BrowserLoadState _loadState = _BrowserLoadState.loading;
  int _requestGeneration = 0;
  int _searchHistoryIntent = 0;
  Object? _savedSearchFlow;
  Object _savedSearchAttachment = Object();
  ModalRoute<dynamic>? _savedSearchRoute;
  _SavedSearchRecovery? _savedSearchRecovery;
  double _resultsScrollOffset = 0;
  bool? _lastWideLayout;
  bool? _lastShortResultsLayout;
  bool _failedDuringInitialLoad = false;
  bool _isMultiSelect = false;
  bool _noteUpdateUndoAvailable = false;
  bool _noteUpdateUndoPending = false;
  BrowserRowId? _lastSelectedRowId;
  double _fontScale = 1;

  @override
  void initState() {
    super.initState();
    _resultsScrollController.addListener(_saveResultsScrollOffset);
    _searchFocusNode.addListener(_onSearchFocusChanged);
    _searchController.addListener(() {
      widget.onSearchEdited?.call(_searchController.text);
    });
    _restoreBrowserFontScale();
    _load();
  }

  Future<void> _restoreBrowserFontScale() async {
    try {
      final store = SharedPreferencesAsync();
      final value = await store.getInt('relativeCardBrowserFontSize') ??
          await store.getInt('imported_relativeCardBrowserFontSize');
      if (!mounted) return;
      setState(() => _fontScale = ((value ?? 100).clamp(10, 200)) / 100);
    } on Object {
      // A missing global UI preference leaves browser text at its default.
    }
  }

  void _onSearchFocusChanged() {
    if (!mounted) return;
    setState(() => _searchFocused = _searchFocusNode.hasFocus);
    if (_searchFocused) _refreshSearchHistory();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Keep the actual ModalRoute identity current without querying an
    // inherited widget from an asynchronous storage admission callback.
    _savedSearchRoute = ModalRoute.of(context);
  }

  @override
  void deactivate() {
    _savedSearchRoute = null;
    _savedSearchAttachment = Object();
    super.deactivate();
  }

  @override
  void didUpdateWidget(covariant CardBrowserScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.launchDeckId != widget.launchDeckId ||
        oldWidget.launchOption != widget.launchOption) {
      _searchHistoryIntent++;
      _searchController.clear();
      _searchHistory = const [];
      _searchFilters = const BrowserSearchFilters();
      _selectedBrowserDeckId = null;
      _selectedBrowserDeckName = null;
      _browserControllerInitialized = false;
      _selectedRows.clear();
      _isMultiSelect = false;
      _lastSelectedRowId = null;
      _runAction(() => widget.controller.updateSelection(const []));
      _load();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _resultsScrollController
      ..removeListener(_saveResultsScrollOffset)
      ..dispose();
    _searchFocusNode
      ..removeListener(_onSearchFocusChanged)
      ..dispose();
    _browserFocusNode.dispose();
    super.dispose();
  }

  void _saveResultsScrollOffset() {
    if (_resultsScrollController.hasClients) {
      _resultsScrollOffset = _resultsScrollController.offset;
    }
  }

  Future<void> _load() async {
    final generation = ++_requestGeneration;
    setState(() {
      _loadState = _BrowserLoadState.loading;
      _failedDuringInitialLoad = false;
    });
    try {
      final deckController = widget.controller;
      if (deckController is CardBrowserDeckSelectionController) {
        final initializeBrowser = !_browserControllerInitialized;
        _browserControllerInitialized = true;
        if (initializeBrowser) {
          if (deckController is CardBrowserLaunchRequestController) {
            await (deckController as CardBrowserLaunchRequestController)
                .initializeBrowserLaunchRequest(
                  launchDeckId: widget.launchDeckId,
                  launchOption: widget.launchOption,
                );
          } else {
            await (deckController as CardBrowserDeckSelectionController)
                .initializeBrowser(launchDeckId: widget.launchDeckId);
          }
        }
        _selectedBrowserDeckId =
            await (deckController as CardBrowserDeckSelectionController)
                .loadSelectedBrowserDeck();
        _selectedBrowserDeckName =
            await (deckController as CardBrowserDeckSelectionController)
                .loadSelectedBrowserDeckName();
        final selectedDeckFilters = _selectedBrowserDeckId == null
            ? const <BrowserDeckNameId>[]
            : [
                BrowserDeckNameId(
                  name:
                      _selectedBrowserDeckName ??
                      _selectedBrowserDeckId.toString(),
                  id: BigInt.parse(_selectedBrowserDeckId.toString()),
                ),
              ];
        _searchFilters = BrowserSearchFilters(
          decks: selectedDeckFilters,
          flags: _searchFilters.flags,
          tags: _searchFilters.tags,
          noteTypes: _searchFilters.noteTypes,
          cardStateCodes: _searchFilters.cardStateCodes,
        );
      }
      final snapshot = await widget.controller.load();
      if (!mounted || generation != _requestGeneration) return;
      final launchPatch = projectBrowserLaunchState(widget.launchOption);
      if (launchPatch.searchTerms case BrowserLaunchAssigned(:final value)) {
        _searchController.text = value;
      }
      setState(() {
        _snapshot = snapshot;
        _loadState = _BrowserLoadState.loaded;
      });
      _refreshNoteUpdateUndoStatus();
      await _refreshSearchHistory();
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _loadState = _BrowserLoadState.failed;
        _failedDuringInitialLoad = true;
      });
      _refreshNoteUpdateUndoStatus();
    }
  }

  Future<void> _search(String query, {bool retain = false}) async {
    await _searchRequest(
      BrowserSearchRequest(query: query, filters: _searchFilters),
      retain: retain,
    );
  }

  void _submitSearch(TextEditingValue value) {
    // Browsers may report the IME's composition confirmation as a submit.
    // Keep the query editable until composition has ended.
    if (!value.composing.isCollapsed) return;
    _searchHistoryIntent++;
    _searchFocusNode.unfocus();
    _browserFocusNode.requestFocus();
    unawaited(_search(value.text));
  }

  Future<void> _searchRequest(
    BrowserSearchRequest request, {
    bool retain = false,
  }) async {
    final previous = retain ? _selectedRows.toSet() : <BrowserRowId>{};
    final previousSnapshot = _snapshot;
    final previousMode = previousSnapshot?.mode;
    final previousController = widget.controller;
    final previousOwner =
        previousSnapshot != null &&
            previousController is CardBrowserDeletePreviewController
        ? (previousController as CardBrowserDeletePreviewController)
              .captureSnapshotOwner(previousSnapshot)
        : () => true;
    final generation = ++_requestGeneration;
    // A selection belongs to the result set that produced it. Drop it before
    // an asynchronous refresh so bulk actions cannot target stale rows.
    if (_selectedRows.isNotEmpty) {
      _lastSelectedRowId = null;
      _publishSelection(const [], false);
    }
    setState(() {
      _loadState = _BrowserLoadState.searching;
      _failedDuringInitialLoad = false;
    });
    try {
      final searchController = widget.controller;
      final snapshot = searchController is CardBrowserSearchRequestController
          ? await (searchController as CardBrowserSearchRequestController)
                .searchRequest(request)
          : await searchController.search(request.query);
      if (!mounted || generation != _requestGeneration) return;
      if (_lastSelectedRowId != null &&
          !snapshot.rows.any((row) => row.id == _lastSelectedRowId)) {
        _lastSelectedRowId = null;
      }
      setState(() {
        _snapshot = snapshot;
        _loadState = _BrowserLoadState.loaded;
      });
      if (previous.isNotEmpty &&
          previousMode == snapshot.mode &&
          identical(widget.controller, previousController) &&
          previousOwner()) {
        final kept = [
          for (final row in snapshot.rows)
            if (row.error == null && previous.contains(row.id)) row.id,
        ];
        if (kept.isNotEmpty) {
          _lastSelectedRowId = kept.last;
          _publishSelection(kept, true);
        }
      }
      _refreshNoteUpdateUndoStatus();
      await _refreshSearchHistory();
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() {
        _loadState = _BrowserLoadState.failed;
      });
      _refreshNoteUpdateUndoStatus();
      await _refreshSearchHistory();
    }
  }

  Future<void> _refreshSearchHistory() async {
    final controller = widget.controller;
    if (controller is! CardBrowserSearchHistoryController) return;
    try {
      final entries = await (controller as CardBrowserSearchHistoryController)
          .loadSearchHistory();
      var displayItems = [
        for (final entry in entries)
          (
            searchString: entry.query.isEmpty ? null : entry.query,
            includesStructuredFilters: false,
          ),
      ];
      if (controller is CardBrowserSearchHistoryDisplayController) {
        try {
          final projected =
              await (controller as CardBrowserSearchHistoryDisplayController)
                  .loadSearchHistoryDisplayItems(entries);
          if (projected.length == entries.length) displayItems = projected;
        } catch (_) {
          // History remains editable if a display-only projection fails.
        }
      }
      if (!mounted || controller != widget.controller) return;
      setState(() {
        _searchHistory = entries;
        _searchHistoryDisplayItems = displayItems;
      });
    } catch (error) {
      _showActionError(error);
    }
  }

  Future<void> _selectSearchHistoryEntry(
    BrowserSearchHistoryEntry entry, {
    required bool submit,
  }) async {
    final historyController = widget.controller;
    if (historyController is! CardBrowserSearchHistoryController) return;
    final intent = ++_searchHistoryIntent;
    final requestGeneration = _requestGeneration;
    bool isCurrentIntent() =>
        mounted &&
        identical(historyController, widget.controller) &&
        intent == _searchHistoryIntent &&
        requestGeneration == _requestGeneration;

    await _runAction(
      () async {
        final request =
            await (historyController as CardBrowserSearchHistoryController)
                .restoreSearchHistoryEntry(entry);
        if (!isCurrentIntent()) return;
        final restoredDeck = request.filters.decks.firstOrNull;
        if (historyController is CardBrowserDeckSelectionController) {
          final deckController =
              historyController as CardBrowserDeckSelectionController;
          final selectedDeckId = await deckController.loadSelectedBrowserDeck();
          if (!isCurrentIntent()) return;
          final selectedDeckName =
              await deckController.loadSelectedBrowserDeckName();
          if (!isCurrentIntent()) return;
          setState(() {
            _selectedBrowserDeckId = selectedDeckId;
            _selectedBrowserDeckName = selectedDeckName;
            _searchFilters = request.filters;
          });
        } else {
          setState(() {
            _selectedBrowserDeckId = restoredDeck == null
                ? null
                : Int64.parseInt(restoredDeck.id.toString());
            _selectedBrowserDeckName = restoredDeck?.name;
            _searchFilters = request.filters;
          });
        }
        if (!isCurrentIntent()) return;
        _searchController.text = request.query.replaceAll('\n', ' ');
        _searchFocusNode.unfocus();
        if (submit) _browserFocusNode.requestFocus();
        if (submit && isCurrentIntent()) {
          await _searchRequest(request);
        }
      },
      isCurrent: isCurrentIntent,
    );
  }

  Future<void> _editSearchFilters() async {
    final current = _searchFilters;
    final filterController = widget.controller;
    if (filterController is! CardBrowserSearchFilterOptionsController) return;
    late final CardBrowserSearchFilterOptions options;
    try {
      options =
          await (filterController as CardBrowserSearchFilterOptionsController)
              .loadSearchFilterOptions();
    } catch (error) {
      _showActionError(error);
      return;
    }
    if (!mounted || filterController != widget.controller) return;
    final noteTypesById = <String, BrowserNoteTypeNameId>{
      for (final noteType in options.noteTypes)
        noteType.id.toString(): noteType,
      for (final noteType in current.noteTypes)
        noteType.id.toString(): noteType,
    };
    final selectedNoteTypes = List<BrowserNoteTypeNameId>.of(current.noteTypes);
    final selectedTags = current.tags.toSet();
    final selectedFlags = current.flags.toSet();
    final selectedCardStates = current.cardStateCodes.toSet();
    final labels = AppLocalizations.of(context)!;
    final updated = await showDialog<BrowserSearchFilters>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, updateDialog) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.browserFilters),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppLocalizations.of(context)!.browserFilterNoteTypes),
                for (final noteType in noteTypesById.values)
                  CheckboxListTile(
                    dense: true,
                    key: ValueKey('browser-filter-note-type-${noteType.id}'),
                    contentPadding: EdgeInsets.zero,
                    value: selectedNoteTypes.any(
                      (selected) =>
                          selected.id.toString() == noteType.id.toString(),
                    ),
                    title: Text(noteType.name),
                    onChanged: (value) => updateDialog(() {
                      selectedNoteTypes.removeWhere(
                        (selected) =>
                            selected.id.toString() == noteType.id.toString(),
                      );
                      if (value == true) selectedNoteTypes.add(noteType);
                    }),
                  ),
                Text(AppLocalizations.of(context)!.browserFilterTags),
                for (final tag in {...options.tags, ...selectedTags})
                  CheckboxListTile(
                    dense: true,
                    key: ValueKey('browser-filter-tag-$tag'),
                    contentPadding: EdgeInsets.zero,
                    value: selectedTags.contains(tag),
                    title: Text(tag),
                    onChanged: (value) => updateDialog(() {
                      if (value == true) {
                        selectedTags.add(tag);
                      } else {
                        selectedTags.remove(tag);
                      }
                    }),
                  ),
                const SizedBox(height: 12),
                Text(labels.browserFilterFlags),
                for (final option in [
                  (0, labels.browserFilterFlagNone),
                  (1, labels.browserFilterFlagRed),
                  (2, labels.browserFilterFlagOrange),
                  (3, labels.browserFilterFlagGreen),
                  (4, labels.browserFilterFlagBlue),
                  (5, labels.browserFilterFlagPink),
                  (6, labels.browserFilterFlagTurquoise),
                  (7, labels.browserFilterFlagPurple),
                ])
                  CheckboxListTile(
                    dense: true,
                    key: ValueKey('browser-filter-flag-${option.$1}'),
                    contentPadding: EdgeInsets.zero,
                    value: selectedFlags.contains(option.$1),
                    title: Text(option.$2),
                    onChanged: (value) => updateDialog(() {
                      if (value == true) {
                        selectedFlags.add(option.$1);
                      } else {
                        selectedFlags.remove(option.$1);
                      }
                    }),
                  ),
                Text(labels.browserFilterCardStates),
                for (final option in [
                  (0, labels.browserFilterCardStateNew),
                  (1, labels.browserFilterCardStateLearning),
                  (2, labels.browserFilterCardStateReview),
                  (3, labels.browserFilterCardStateBuried),
                  (4, labels.browserFilterCardStateSuspended),
                ])
                  CheckboxListTile(
                    dense: true,
                    key: ValueKey('browser-filter-card-state-${option.$1}'),
                    contentPadding: EdgeInsets.zero,
                    value: selectedCardStates.contains(option.$1),
                    title: Text(option.$2),
                    onChanged: (value) => updateDialog(() {
                      if (value == true) {
                        selectedCardStates.add(option.$1);
                      } else {
                        selectedCardStates.remove(option.$1);
                      }
                    }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            FilledButton(
              key: const ValueKey('browser-filter-apply'),
              onPressed: () {
                var filters = BrowserSearchFilters(
                  decks: current.decks,
                  flags: current.flags,
                  tags: current.tags,
                  noteTypes: selectedNoteTypes,
                  cardStateCodes: current.cardStateCodes,
                );
                filters = (browserSetTagsFilter(
                  currentFilters: filters,
                  tags: selectedTags.toList(),
                ) as BrowserFilterUpdateUser).state;
                filters = (browserSetFlagsFilter(
                  currentFilters: filters,
                  flags: [
                    for (var code = 0; code <= 7; code++)
                      if (selectedFlags.contains(code)) code,
                  ],
                ) as BrowserFilterUpdateUser).state;
                filters = (browserSetCardStateFilter(
                  currentFilters: filters,
                  cardStateCodes: [
                    for (var code = 0; code <= 4; code++)
                      if (selectedCardStates.contains(code)) code,
                  ],
                ) as BrowserFilterUpdateUser).state;
                Navigator.pop(dialogContext, filters);
              },
              child: Text(AppLocalizations.of(context)!.browserApply),
            ),
          ],
        ),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _searchFilters = updated);
    await _searchRequest(
      BrowserSearchRequest(query: _searchController.text, filters: updated),
    );
  }

  Future<void> _insertAdvancedFieldSearch() async {
    final controller = widget.controller;
    if (controller is! CardBrowserAdvancedSearchController) return;
    final fieldController = controller as CardBrowserAdvancedSearchController;
    late final List<String> fields;
    try {
      fields = await fieldController.loadSearchFieldNames();
    } catch (error) {
      _showActionError(error);
      return;
    }
    if (!mounted || controller != widget.controller || fields.isEmpty) return;

    final query = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        var selectedType = const ResultType('field');
        var selectedField = fields.first;
        var fieldText = '';
        return StatefulBuilder(
          builder: (context, updateDialog) {
            final strings = AppLocalizations.of(context)!;
            final option = advancedSearchFieldsOptions[selectedType]!;
            return AlertDialog(
              title: Text(strings.browserAdvancedFieldSearch),
              content: SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<ResultType>(
                        key: const ValueKey('browser-advanced-option'),
                        initialValue: selectedType,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(context)!
                              .browserAdvancedSearchType,
                        ),
                        items: [
                          for (final entry
                              in advancedSearchFieldsOptions.entries)
                            DropdownMenuItem(
                              key: ValueKey(
                                'browser-advanced-option-${entry.key.value}',
                              ),
                              value: entry.key,
                              child: Text(
                                _advancedSearchOptionLabel(strings, entry.key),
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            updateDialog(() {
                              selectedType = value;
                              if (advancedSearchFieldsOptions[value]!
                                  .fieldText
                                  .isEmpty) {
                                fieldText = '';
                              }
                            });
                          }
                        },
                      ),
                      DropdownButtonFormField<String>(
                        key: const ValueKey('browser-advanced-field'),
                        initialValue: selectedField,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: AppLocalizations.of(context)!
                              .browserAdvancedSearchField,
                        ),
                        items: [
                          for (final field in fields)
                            DropdownMenuItem(value: field, child: Text(field)),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            updateDialog(() => selectedField = value);
                          }
                        },
                      ),
                      if (option.fieldText.isNotEmpty)
                        TextField(
                          key: const ValueKey('browser-advanced-field-text'),
                          onChanged: (value) =>
                              updateDialog(() => fieldText = value),
                          decoration: InputDecoration(
                            labelText: AppLocalizations.of(context)!
                                .browserAdvancedSearchText,
                            hintText: option.example,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(AppLocalizations.of(context)!.cancel),
                ),
                FilledButton(
                  key: const ValueKey('browser-advanced-insert'),
                  onPressed: () {
                    final selectedOption = AdvancedSearchFieldOption(
                      title: _advancedSearchOptionLabel(
                        AppLocalizations.of(context)!,
                        selectedType,
                      ),
                      example: option.example,
                      fieldText: option.fieldText.isEmpty ? '' : fieldText,
                      appendBefore: option.appendBefore,
                      appendAfter: option.appendAfter,
                    );
                    final result = selectedOption.buildSearchString(
                      fieldName: selectedField,
                      buildFieldNode: (fieldName, text) => search.Search(
                        search.SingleFieldSearch(
                          field: fieldName,
                          text: text,
                          mode: search.FieldSearchMode.normal,
                        ),
                      ),
                      buildHostSearchString: search.writeNode,
                    );
                    Navigator.pop(dialogContext, result);
                  },
                  child: Text(
                    AppLocalizations.of(context)!.browserAdvancedSearchInsert,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
    if (!mounted || controller != widget.controller || query == null) return;
    final current = _searchController.text;
    final separator = current.isEmpty || current.endsWith(' ') ? '' : ' ';
    _searchController.text = '$current$separator$query';
    _searchController.selection = TextSelection.collapsed(
      offset: _searchController.text.length,
    );
    _searchFocusNode.requestFocus();
  }

  Future<void> _editBrowserDeck() async {
    final controller = widget.controller;
    if (controller is! CardBrowserDeckSelectionController ||
        controller is! CardBrowserSearchFilterOptionsController) {
      return;
    }
    late final CardBrowserSearchFilterOptions options;
    try {
      options = await (controller as CardBrowserSearchFilterOptionsController)
          .loadSearchFilterOptions();
    } catch (error) {
      _showActionError(error);
      return;
    }
    if (!mounted || controller != widget.controller) return;
    final selected = _selectedBrowserDeckId ?? Int64.ZERO;
    final result = await showDialog<Int64>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.browserFilterDecks),
        content: SizedBox(
          width: 420,
          child: RadioGroup<Int64>(
            groupValue: selected,
            onChanged: (value) => Navigator.pop(dialogContext, value),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RadioListTile<Int64>(
                    key: const ValueKey('browser-deck-all'),
                    value: Int64.ZERO,
                    title: Text(AppLocalizations.of(context)!.browserAllDecks),
                  ),
                  for (final deck in options.decks)
                    RadioListTile<Int64>(
                      key: ValueKey('browser-deck-${deck.id}'),
                      value: Int64.parseInt(deck.id.toString()),
                      title: Text(deck.name),
                    ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(AppLocalizations.of(context)!.cancel),
          ),
        ],
      ),
    );
    if (!mounted ||
        !identical(controller, widget.controller) ||
        result == null) {
      return;
    }
    _searchHistoryIntent++;
    final deckId = result == Int64.ZERO ? null : result;
    await _runAction(() async {
      final snapshot = await (controller as CardBrowserDeckSelectionController)
          .selectBrowserDeck(deckId);
      final selectedDeck = deckId == null
          ? const <BrowserDeckNameId>[]
          : [
              options.decks.firstWhere(
                (deck) => deck.id.toString() == deckId.toString(),
              ),
            ];
      setState(() {
        _selectedBrowserDeckId = deckId;
        _selectedBrowserDeckName = selectedDeck.isEmpty
            ? null
            : selectedDeck.single.name;
        _searchFilters = BrowserSearchFilters(
          decks: selectedDeck,
          flags: _searchFilters.flags,
          tags: _searchFilters.tags,
          noteTypes: _searchFilters.noteTypes,
          cardStateCodes: _searchFilters.cardStateCodes,
        );
        _snapshot = snapshot;
      });
    });
  }

  Future<void> _removeSearchHistoryEntry(
    BrowserSearchHistoryEntry entry,
  ) async {
    final controller = widget.controller;
    if (controller is! CardBrowserSearchHistoryController) return;
    await _runAction(() async {
      await (controller as CardBrowserSearchHistoryController)
          .removeSearchHistoryEntry(entry);
      await _refreshSearchHistory();
    });
  }

  Future<void> _clearSearchHistory() async {
    final controller = widget.controller;
    if (controller is! CardBrowserSearchHistoryController) return;
    await _runAction(() async {
      await (controller as CardBrowserSearchHistoryController)
          .clearSearchHistory();
      await _refreshSearchHistory();
    });
  }

  String? _searchHistoryFilterSummary(BrowserSearchHistoryEntry entry) {
    final labels = AppLocalizations.of(context)!;
    final parts = <String>[];
    if (entry.deckIds.isNotEmpty) {
      parts.add(
        '${labels.browserFilterDecks}: ${entry.deckIds.map((id) => '#$id').join(', ')}',
      );
    }
    if (entry.flags.isNotEmpty) {
      final names = [
        labels.browserFilterFlagNone,
        labels.browserFilterFlagRed,
        labels.browserFilterFlagOrange,
        labels.browserFilterFlagGreen,
        labels.browserFilterFlagBlue,
        labels.browserFilterFlagPink,
        labels.browserFilterFlagTurquoise,
        labels.browserFilterFlagPurple,
      ];
      parts.add(
        '${labels.browserFilterFlags}: ${entry.flags.map((code) => names[code]).join(', ')}',
      );
    }
    if (entry.tags.isNotEmpty) {
      parts.add('${labels.browserFilterTags}: ${entry.tags.join(', ')}');
    }
    if (entry.noteTypeIds.isNotEmpty) {
      parts.add(
        '${labels.browserFilterNoteTypes}: ${entry.noteTypeIds.map((id) => '#$id').join(', ')}',
      );
    }
    if (entry.cardStateCodes.isNotEmpty) {
      final names = [
        labels.browserFilterCardStateNew,
        labels.browserFilterCardStateLearning,
        labels.browserFilterCardStateReview,
        labels.browserFilterCardStateBuried,
        labels.browserFilterCardStateSuspended,
      ];
      parts.add(
        '${labels.browserFilterCardStates}: ${entry.cardStateCodes.map((code) => names[code]).join(', ')}',
      );
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Widget _buildSearchHistory() {
    if (!_searchFocused ||
        widget.controller is! CardBrowserSearchHistoryController ||
        _searchHistory.isEmpty) {
      return const SizedBox.shrink();
    }
    final items = BrowserSearchHistoryLoaded([
      for (var index = 0; index < _searchHistory.length; index++)
        (
          entry: _searchHistory[index],
          searchString: _searchHistoryDisplayItems[index].searchString,
        ),
    ]);
    final projection = _historyDisplay.project(items);
    final visibleEntries = projection.items.entryToSearchString;
    return TextFieldTapRegion(
      child: Card(
        key: const ValueKey('browser-search-history'),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var index = 0; index < visibleEntries.length; index++)
              ListTile(
                dense: true,
                key: ValueKey('browser-history-entry-$index'),
                title: Text(
                  visibleEntries[index].searchString ??
                      (visibleEntries[index].entry.isSearchEmpty
                          ? AppLocalizations.of(context)!.browserHistoryAllCards
                          : AppLocalizations.of(context)!
                                .browserHistoryFiltered),
                ),
                subtitle: switch (_searchHistoryDisplayItems[index]
                        .includesStructuredFilters
                    ? null
                    : _searchHistoryFilterSummary(
                        visibleEntries[index].entry,
                      )) {
                  final String summary => Text(
                    summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  _ => null,
                },
                onTap: () => _selectSearchHistoryEntry(
                  visibleEntries[index].entry,
                  submit: true,
                ),
                trailing: Wrap(
                  spacing: 0,
                  children: [
                    IconButton(
                      key: ValueKey('browser-history-edit-$index'),
                      tooltip: AppLocalizations.of(context)!.browserHistoryEdit,
                      onPressed: () => _selectSearchHistoryEntry(
                        visibleEntries[index].entry,
                        submit: false,
                      ),
                      icon: Icon(
                        Icons.edit_outlined,
                        semanticLabel: AppLocalizations.of(context)!
                            .browserHistoryEdit,
                      ),
                    ),
                    IconButton(
                      key: ValueKey('browser-history-remove-$index'),
                      tooltip: AppLocalizations.of(context)!
                          .browserHistoryRemove,
                      onPressed: () => _removeSearchHistoryEntry(
                        visibleEntries[index].entry,
                      ),
                      icon: Icon(
                        Icons.close,
                        semanticLabel: AppLocalizations.of(context)!
                            .browserHistoryRemove,
                      ),
                    ),
                  ],
                ),
              ),
            if (_searchHistory.length > 5 || _searchHistory.isNotEmpty)
              Align(
                key: const ValueKey('browser-history-actions'),
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  children: [
                    if (projection.showHistoryToggle)
                      TextButton(
                        key: const ValueKey('browser-history-toggle'),
                        onPressed: () =>
                            setState(_historyDisplay.toggleHistoryExpanded),
                        child: Text(
                          _historyDisplay.isHistoryExpanded
                              ? AppLocalizations.of(context)!
                                    .browserHistoryShowLess
                              : AppLocalizations.of(context)!
                                    .browserHistoryShowMore,
                        ),
                      ),
                    TextButton(
                      key: const ValueKey('browser-history-clear'),
                      onPressed: _clearSearchHistory,
                      child: Text(
                        AppLocalizations.of(context)!.browserHistoryClear,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _sort(BrowserSortType next) async {
    if (_loadState != _BrowserLoadState.loaded) return;
    final generation = ++_requestGeneration;
    setState(() => _loadState = _BrowserLoadState.loaded);
    try {
      final snapshot = await widget.controller.updateSort(next);
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _snapshot = snapshot);
      _refreshNoteUpdateUndoStatus();
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      _showActionError(error);
      _refreshNoteUpdateUndoStatus();
    }
  }

  BrowserSavedSearchAdmission _legacySavedSearchAdmission(
    CardBrowserController controller,
    bool Function() current,
    bool Function() collectionCurrent,
  ) => BrowserSavedSearchAdmission(
    isCurrent: current,
    collectionCurrent: collectionCurrent,
    read: (uiCurrent) async {
      void requireCurrent() {
        if (!uiCurrent()) throw StateError('Saved search route changed');
      }

      requireCurrent();
      final entries = List<BrowserSavedSearch>.unmodifiable(
        await controller.loadSavedSearches(),
      );
      requireCurrent();
      Future<void> verify(bool Function() verifyCurrent) async {
        if (!verifyCurrent()) throw StateError('Saved search route changed');
        final actual = await controller.loadSavedSearches();
        if (!verifyCurrent() || !listEquals(entries, actual)) {
          throw StateError('Saved searches changed; reopen the list');
        }
      }

      return BrowserSavedSearchView(
        entries: entries,
        verify: verify,
        add: (search, verifyCurrent) async {
          await verify(verifyCurrent);
          if (!verifyCurrent()) throw StateError('Saved search route changed');
          return controller.addSavedSearch(search);
        },
        remove: (name, verifyCurrent) async {
          await verify(verifyCurrent);
          if (!verifyCurrent()) throw StateError('Saved search route changed');
          return controller.deleteSavedSearch(name);
        },
      );
    },
  );

  bool get _canStartSavedSearchFlow =>
      _savedSearchFlow == null &&
      _snapshot != null &&
      _loadState == _BrowserLoadState.loaded;

  Future<void> _withSavedSearchFlow(
    Future<void> Function(
      BrowserSavedSearchAdmission admission,
      bool Function() current,
      bool Function() actionCurrent,
    )
    work, {
    bool allowRecovery = false,
  }) async {
    if (!mounted || !_canStartSavedSearchFlow) {
      return;
    }
    final token = Object();
    final controller = widget.controller;
    final attachment = _savedSearchAttachment;
    final snapshot = _snapshot!;
    final generation = _requestGeneration;
    final initialQuery = _searchController.text;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    _savedSearchRoute = route;
    final outstanding = _savedSearchRecovery;
    if (outstanding != null &&
        (!identical(outstanding.controller, controller) ||
            !outstanding.collectionCurrent())) {
      _savedSearchRecovery = null;
    }
    final recovery = _savedSearchRecovery;
    if (recovery != null && !allowRecovery) {
      _showActionError(const BrowserSavedSearchPersistenceUnconfirmed());
      return;
    }
    setState(() => _savedSearchFlow = token);
    bool collectionViewCurrent() =>
        mounted &&
        identical(_savedSearchAttachment, attachment) &&
        identical(widget.controller, controller);
    bool sameView() =>
        collectionViewCurrent() &&
        identical(_savedSearchFlow, token) &&
        identical(_savedSearchRoute, route) &&
        identical(_snapshot, snapshot) &&
        generation == _requestGeneration &&
        _searchController.text == initialQuery &&
        route.isActive;

    try {
      final admission = controller is CardBrowserSavedSearchController
          ? (controller as CardBrowserSavedSearchController)
                .captureSavedSearches(snapshot)
          : _legacySavedSearchAdmission(
              controller,
              sameView,
              collectionViewCurrent,
            );
      if (admission == null || !admission.isCurrent()) {
        if (sameView()) {
          _showActionError(StateError('Saved searches unavailable'));
        }
        return;
      }
      bool current() => sameView() && admission.isCurrent();
      bool actionCurrent() => current() && route.isCurrent;
      await _runAction(() async {
        try {
          if (recovery != null) {
            await _readbackSavedSearches(
              admission,
              recovery,
              current,
              actionCurrent,
            );
          } else {
            await work(admission, current, actionCurrent);
          }
        } on BrowserSavedSearchPersistenceUnconfirmed {
          if (mounted &&
              identical(widget.controller, controller) &&
              admission.collectionCurrent()) {
            _savedSearchRecovery = _SavedSearchRecovery(
              controller,
              admission.collectionCurrent,
            );
          }
          rethrow;
        }
      }, isCurrent: actionCurrent);
    } finally {
      if (identical(_savedSearchFlow, token)) {
        if (mounted) {
          setState(() => _savedSearchFlow = null);
        } else {
          _savedSearchFlow = null;
        }
      }
    }
  }

  Widget _stackedSavedSearchRow(
    BuildContext context,
    BrowserSavedSearch search,
    List<Widget> actions,
  ) {
    final theme = Theme.of(context);
    return Semantics(
      key: ValueKey('browser-saved-search-${search.name}'),
      container: true,
      explicitChildNodes: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(search.name, style: theme.textTheme.bodyLarge),
            Text(search.query, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [
                for (final action in actions)
                  SizedBox(width: 48, height: 48, child: action),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _savedSearchRow(BrowserSavedSearch search, List<Widget> actions) =>
      LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 360) {
            // Keep the established wide row and its action semantics.
            return ListTile(
              key: ValueKey('browser-saved-search-${search.name}'),
              title: Text(search.name),
              subtitle: Text(search.query),
              trailing: actions.length == 1
                  ? actions.single
                  : Wrap(spacing: 4, children: actions),
            );
          }
          // A phone dialog can have less than 152 logical pixels after padding:
          // the three 48px actions cannot be a ListTile trailing widget there.
          return _stackedSavedSearchRow(context, search, actions);
        },
      );

  /// A failed response may have committed. The same mounted collection first
  /// needs an explicit fresh readback; this list cannot dispatch changes.
  Future<void> _readbackSavedSearches(
    BrowserSavedSearchAdmission admission,
    _SavedSearchRecovery recovery,
    bool Function() current,
    bool Function() actionCurrent,
  ) async {
    final view = await admission.read(actionCurrent);
    if (!actionCurrent()) return;
    final inspected = await _savedSearchDialog<bool>(current, (
      dialogContext,
      complete,
      cancel,
    ) {
      final strings = AppLocalizations.of(dialogContext)!;
      return AlertDialog(
        title: Text(strings.browserSavedSearches),
        scrollable: true,
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Review the current saved searches, then close this list before making changes.',
              ),
              if (view.entries.isEmpty) Text(strings.browserNoSavedSearches),
              for (final search in view.entries)
                _stackedSavedSearchRow(dialogContext, search, [
                  IconButton(
                    key: ValueKey('browser-saved-search-delete-${search.name}'),
                    onPressed: null,
                    tooltip: strings.browserDelete,
                    icon: const Icon(Icons.delete_outline),
                  ),
                ]),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: cancel, child: Text(strings.cancel)),
          TextButton(
            onPressed: () => complete(true),
            child: Text(strings.close),
          ),
        ],
      );
    });
    if (inspected != true || !actionCurrent()) return;
    await view.verify(actionCurrent);
    if (!mounted ||
        !actionCurrent() ||
        !identical(_savedSearchRecovery, recovery)) {
      return;
    }
    _savedSearchRecovery = null;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Saved searches checked. You can now make changes.'),
      ),
    );
  }

  /// An owned route carries the exact choice back to the originating flow;
  /// the dialog callback never dispatches against a rebuilt controller.
  Future<T?> _savedSearchDialog<T>(
    bool Function() current,
    Widget Function(BuildContext, void Function(T?), VoidCallback) build,
  ) async {
    if (!mounted || !current()) return null;
    final navigator = Navigator.of(context, rootNavigator: true);
    late final DialogRoute<T> dialog;
    void complete(T? value) {
      if (identical(dialog.navigator, navigator) && dialog.isCurrent) {
        navigator.pop<T>(current() ? value : null);
      }
    }

    void cancel() {
      if (identical(dialog.navigator, navigator) && dialog.isCurrent) {
        navigator.pop<T>();
      }
    }

    dialog = DialogRoute<T>(
      context: context,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (dialogContext) => build(dialogContext, complete, cancel),
    );
    final selected = await navigator.push<T>(dialog);
    await dialog.completed;
    return selected;
  }

  Future<void> _saveSearch() async {
    final query = browserSaveSearchPromptQuery(_searchController.text);
    if (query == null) return;
    await _withSavedSearchFlow((admission, current, actionCurrent) async {
      final view = await admission.read(actionCurrent);
      if (!actionCurrent()) return;
      final nameController = TextEditingController();
      String? name;
      try {
        name = await _savedSearchDialog<String>(current, (
          dialogContext,
          complete,
          cancel,
        ) {
          final strings = AppLocalizations.of(dialogContext)!;
          return AlertDialog(
            title: Text(strings.browserSaveSearch),
            content: TextField(
              key: const ValueKey('browser-saved-search-name'),
              controller: nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: strings.browserSavedSearchName,
              ),
              onSubmitted: (value) {
                if (value.isNotEmpty) complete(value);
              },
            ),
            actions: [
              TextButton(onPressed: cancel, child: Text(strings.cancel)),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: nameController,
                builder: (_, value, _) => FilledButton(
                  key: const ValueKey('browser-saved-search-confirm'),
                  onPressed: value.text.isEmpty
                      ? null
                      : () => complete(value.text),
                  child: Text(strings.save),
                ),
              ),
            ],
          );
        });
      } finally {
        nameController.dispose();
      }
      if (name == null || name.isEmpty || !actionCurrent()) return;
      final (added, _) = await view.add(
        BrowserSavedSearch(name: name, query: query),
        actionCurrent,
      );
      if (!mounted || !actionCurrent()) return;
      if (!added) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.browserSavedSearchDuplicate,
            ),
          ),
        );
      }
    });
  }

  Future<void> _showSavedSearches() => _withSavedSearchFlow((
    admission,
    current,
    actionCurrent,
  ) async {
    while (actionCurrent()) {
      final view = await admission.read(actionCurrent);
      if (!actionCurrent()) return;
      final selection = await _savedSearchDialog<(String, BrowserSavedSearch)>(
        current,
        (dialogContext, complete, cancel) {
          final strings = AppLocalizations.of(dialogContext)!;
          return AlertDialog(
            title: Text(strings.browserSavedSearches),
            content: SizedBox(
              width: 480,
              child: view.entries.isEmpty
                  ? Text(strings.browserNoSavedSearches)
                  : SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final search in view.entries)
                            _savedSearchRow(search, [
                              IconButton(
                                key: ValueKey(
                                  'browser-saved-search-submit-${search.name}',
                                ),
                                tooltip: strings.browserSubmitSavedSearch,
                                onPressed: () => complete(('submit', search)),
                                icon: Icon(
                                  Icons.search,
                                  semanticLabel:
                                      strings.browserSubmitSavedSearch,
                                ),
                              ),
                              IconButton(
                                key: ValueKey(
                                  'browser-saved-search-apply-${search.name}',
                                ),
                                tooltip: strings.browserApplySavedSearch,
                                onPressed: () => complete(('apply', search)),
                                icon: Icon(
                                  Icons.edit_outlined,
                                  semanticLabel:
                                      strings.browserApplySavedSearch,
                                ),
                              ),
                              IconButton(
                                key: ValueKey(
                                  'browser-saved-search-delete-${search.name}',
                                ),
                                tooltip: strings.browserDelete,
                                onPressed: () => complete(('delete', search)),
                                icon: Icon(
                                  Icons.delete_outline,
                                  semanticLabel: strings.browserDelete,
                                ),
                              ),
                            ]),
                        ],
                      ),
                    ),
            ),
            actions: [
              TextButton(onPressed: cancel, child: Text(strings.close)),
            ],
          );
        },
      );
      if (selection == null || !actionCurrent()) return;
      final (action, search) = selection;
      if (action != 'delete') {
        await view.verify(actionCurrent);
        if (!actionCurrent()) return;
        if (action == 'submit') {
          _searchController.text = search.query;
          await _search(search.query);
        } else {
          _searchController.text = '${search.query} ';
        }
        return;
      }
      // Confirm the exact named entry, not merely the number of searches.
      // Cancel returns to a freshly read list of the same collection.
      await view.verify(actionCurrent);
      if (!actionCurrent()) return;
      final confirmed = await _savedSearchDialog<bool>(current, (
        dialogContext,
        complete,
        cancel,
      ) {
        final strings = AppLocalizations.of(dialogContext)!;
        return AlertDialog(
          title: Text(strings.browserDelete),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [Text(search.name), Text(search.query)],
          ),
          actions: [
            TextButton(onPressed: cancel, child: Text(strings.cancel)),
            FilledButton(
              key: const ValueKey('browser-saved-search-delete-confirm'),
              onPressed: () => complete(true),
              child: Text(strings.browserDelete),
            ),
          ],
        );
      });
      if (!actionCurrent()) return;
      if (confirmed != true) continue;
      await view.remove(search.name, actionCurrent);
    }
  }, allowRecovery: true);

  void _toggleRow(BrowserRowId rowId) {
    if (_loadState != _BrowserLoadState.loaded) return;
    final transition = toggleBrowserRowSelection(
      selectedRows: _selectedRows,
      selection: BrowserRowSelection(rowId: rowId, topOffset: 0),
      isInMultiSelectMode: _isMultiSelect,
    );
    _lastSelectedRowId = transition.lastSelectedRowId;
    _publishSelection(transition.selectedRows, transition.isInMultiSelectMode);
  }

  void _handleLongPress(BrowserRowId rowId) =>
      _handleRowSelection(rowId, isRightClick: false);

  void _handleRightClick(BrowserRowId rowId) =>
      _handleRowSelection(rowId, isRightClick: true);

  void _handleRowSelection(BrowserRowId rowId, {required bool isRightClick}) {
    if (_loadState != _BrowserLoadState.loaded) return;
    final selection = BrowserRowSelection(rowId: rowId, topOffset: 0);
    final directive = isRightClick
        ? planBrowserRowRightClick(
            selection: selection,
            isInMultiSelectMode: _isMultiSelect,
            lastSelectedRowId: _lastSelectedRowId,
          )
        : planBrowserRowLongPress(
            selection: selection,
            isInMultiSelectMode: _isMultiSelect,
            lastSelectedRowId: _lastSelectedRowId,
          );
    switch (directive) {
      case BrowserRowToggleSelectionDirective(:final selection):
        _toggleRow(selection.rowId);
      case BrowserRowRangeSelectionDirective(
        :final startRowId,
        :final endRowId,
      ):
        final rowIds =
            _snapshot?.rows.map((row) => row.id).toList() ?? const [];
        final transition = planBrowserSelectRowsBetween(
          selectedRows: _selectedRows,
          rowIds: rowIds,
          startRowId: startRowId,
          endRowId: endRowId,
          isInMultiSelectMode: _isMultiSelect,
        );
        if (transition.changed) {
          _lastSelectedRowId = endRowId;
          _publishSelection(
            transition.selectedRows,
            transition.isInMultiSelectMode,
          );
        }
    }
  }

  void _publishSelection(List<BrowserRowId> rows, bool multiSelect) {
    _deleteSelectionRevision++;
    setState(() {
      _selectedRows
        ..clear()
        ..addAll(rows);
      _isMultiSelect = multiSelect;
    });
    _runAction(() => widget.controller.updateSelection(rows));
  }

  void _selectAllVisibleRows() {
    final snapshot = _snapshot;
    if (snapshot == null || _loadState != _BrowserLoadState.loaded) return;
    final rows = snapshot.rows
        .where((row) => row.error == null)
        .map((row) => row.id)
        .toList(growable: false);
    _lastSelectedRowId = rows.isEmpty ? null : rows.last;
    _publishSelection(rows, rows.isNotEmpty);
  }

  KeyEventResult _handleBrowserKey(FocusNode node, KeyEvent event) {
    final primaryPressed =
        HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    if (event is! KeyDownEvent ||
        !primaryPressed ||
        event.logicalKey != LogicalKeyboardKey.keyA ||
        _searchFocusNode.hasFocus) {
      return KeyEventResult.ignored;
    }
    _selectAllVisibleRows();
    return KeyEventResult.handled;
  }

  void _activateRow(BrowserRowId rowId) {
    if (_loadState != _BrowserLoadState.loaded) return;
    if (_isMultiSelect) {
      _toggleRow(rowId);
    } else {
      _editRow(rowId);
    }
  }

  bool get _canPreview {
    final controller = widget.controller;
    if (controller is CardBrowserPreviewAvailability) {
      return (controller as CardBrowserPreviewAvailability).canPreview;
    }
    if (controller is CardBrowserPreviewController) return true;
    // Older controllers expose preview(rowId) on the base interface. Keep
    // that action selection-gated, while route-based preview can open with no
    // selected rows.
    return _selectedRows.isNotEmpty;
  }

  bool get _canPerformBulkActions {
    final controller = widget.controller;
    return controller is! CardBrowserBulkActionAvailability ||
        (controller as CardBrowserBulkActionAvailability).canPerformBulkActions;
  }

  Future<void> _previewSelected() async {
    final controller = widget.controller;
    if (controller is CardBrowserPreviewController && _canPreview) {
      final selectedRows = List<BrowserRowId>.unmodifiable(_selectedRows);
      final previewActions = controller is CardBrowserPreviewActions
          ? controller as CardBrowserPreviewActions
          : null;
      final editor = controller is CardBrowserNoteEditorController
          ? controller as CardBrowserNoteEditorController
          : null;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => CardBrowserPreviewScreen(
            controller: () => (controller as CardBrowserPreviewController)
                .loadPreview(selectedRows: selectedRows),
            actions: previewActions,
            onEditCard: previewActions == null || editor == null
                ? null
                : (cardId) => _editPreviewCard(cardId, previewActions, editor),
          ),
        ),
      );
      if (!mounted || editor == null) return;
      await _runAction(() async {
        final snapshot = await editor.refresh();
        if (mounted) setState(() => _snapshot = snapshot);
      });
      _refreshNoteUpdateUndoStatus();
      return;
    }
    final id = _selectedRows.firstOrNull;
    if (id != null) _runAction(() => controller.preview(id));
  }

  Future<void> _editPreviewCard(
    BigInt cardId,
    CardBrowserPreviewActions actions,
    CardBrowserNoteEditorController editor,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorScreen(
          resolveNoteId: () => actions.resolveNoteIdForPreviewCard(cardId),
          port: editor,
        ),
      ),
    );
  }

  void _editSelected() {
    final id = _selectedRows.firstOrNull;
    if (id != null) _editRow(id);
  }

  Future<void> _openCardInfo() async {
    if (_selectedRows.length != 1 ||
        _snapshot?.mode != BrowserColumnMode.cards ||
        widget.controller is! CardBrowserCardInfoController) {
      return;
    }
    final row = _selectedRows.single;
    final cardId = row.bigValue;
    final controller = widget.controller as CardBrowserCardInfoController;
    final CardInfoAdmission? admission;
    try {
      admission = controller is CardBrowserCapturedCardInfoController
          ? (controller as CardBrowserCapturedCardInfoController)
                .captureCardInfo(_snapshot!, row)
          : null;
    } catch (error) {
      if (mounted) _showActionError(error);
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CardInfoScreen(
          cardId: cardId,
          controller: controller.loadCardInfo,
          admission: admission,
        ),
      ),
    );
  }

  Future<void> _editRow(BrowserRowId rowId) async {
    final controller = widget.controller;
    if (controller is! CardBrowserNoteEditorController) {
      await _runAction(() => controller.edit(rowId));
      return;
    }
    final editorController = controller as CardBrowserNoteEditorController;
    try {
      // Ask the active collection controller to resolve the row before
      // presenting the editor. This keeps stale rows and closed collections
      // on the browser error path instead of opening an unusable editor.
      await controller.edit(rowId);
    } catch (error) {
      if (mounted) _showActionError(error);
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorScreen(
          resolveNoteId: () => editorController.resolveNoteIdForRow(rowId),
          port: editorController,
        ),
      ),
    );
    if (!mounted) return;
    await _runAction(() async {
      final snapshot = await editorController.refresh();
      if (mounted) setState(() => _snapshot = snapshot);
    });
    _refreshNoteUpdateUndoStatus();
  }

  Future<void> _addNewNote() async {
    final controller = widget.controller;
    if (controller is! CardBrowserNewNoteEditorController) return;
    final newNoteController = controller as CardBrowserNewNoteEditorController;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) =>
            NoteEditorScreen.newNote(newNotePort: newNoteController),
      ),
    );
    if (!mounted) return;
    await _runAction(() async {
      final snapshot = await newNoteController.refresh();
      if (mounted) setState(() => _snapshot = snapshot);
    });
    _refreshNoteUpdateUndoStatus();
  }

  void _refreshNoteUpdateUndoStatus() {
    final controller = widget.controller;
    var available = false;
    if (controller is CardBrowserNoteUpdateUndoController) {
      try {
        available = (controller as CardBrowserNoteUpdateUndoController)
            .canUndoNoteUpdate;
      } catch (_) {
        available = false;
      }
    }
    if (!mounted) return;
    setState(() => _noteUpdateUndoAvailable = available);
  }

  bool get _undoActionAvailable {
    final controller = widget.controller;
    if (controller is! CardBrowserNoteUpdateUndoController ||
        _noteUpdateUndoPending) {
      return false;
    }
    final undoController = controller as CardBrowserNoteUpdateUndoController;
    try {
      return !undoController.noteUpdateUndoPending &&
          undoController.canUndoNoteUpdate;
    } catch (_) {
      return false;
    }
  }

  Future<void> _undoLastNoteUpdate() async {
    final controller = widget.controller;
    if (controller is! CardBrowserNoteUpdateUndoController) {
      _refreshNoteUpdateUndoStatus();
      return;
    }
    final undoController = controller as CardBrowserNoteUpdateUndoController;
    try {
      if (_noteUpdateUndoPending ||
          undoController.noteUpdateUndoPending ||
          !undoController.canUndoNoteUpdate) {
        _refreshNoteUpdateUndoStatus();
        return;
      }
    } catch (error) {
      _showActionError(error);
      _refreshNoteUpdateUndoStatus();
      return;
    }
    setState(() => _noteUpdateUndoPending = true);
    var undone = false;
    try {
      await undoController.undoLastNoteUpdate();
      undone = true;
    } catch (error) {
      _showActionError(error);
    }
    try {
      if (undone) {
        final editorController = widget.controller;
        if (editorController is CardBrowserNoteEditorController) {
          final snapshot =
              await (editorController as CardBrowserNoteEditorController)
                  .refresh();
          if (mounted) setState(() => _snapshot = snapshot);
        }
      }
    } catch (error) {
      _showActionError(error);
    } finally {
      if (mounted) {
        var available = false;
        try {
          available = undoController.canUndoNoteUpdate;
        } catch (_) {
          available = false;
        }
        setState(() {
          _noteUpdateUndoPending = false;
          _noteUpdateUndoAvailable = available;
        });
      }
    }
  }

  Future<void> _setMode(BrowserColumnMode mode) async {
    final controller = widget.controller;
    if (controller is! CardBrowserModeController ||
        _snapshot?.mode == mode ||
        _loadState != _BrowserLoadState.loaded) {
      return;
    }
    final modeController = controller as CardBrowserModeController;
    final generation = ++_requestGeneration;
    final previousLoadState = _loadState;
    _lastSelectedRowId = null;
    if (_selectedRows.isNotEmpty) _publishSelection(const [], false);
    setState(() => _loadState = _BrowserLoadState.searching);
    try {
      final snapshot = await modeController.updateMode(mode);
      if (!mounted || generation != _requestGeneration) return;
      _selectedRows.clear();
      _lastSelectedRowId = null;
      _isMultiSelect = false;
      setState(() {
        _snapshot = snapshot;
        _loadState = _BrowserLoadState.loaded;
      });
      await _runAction(() => widget.controller.updateSelection(const []));
    } catch (error) {
      if (!mounted || generation != _requestGeneration) return;
      setState(() => _loadState = previousLoadState);
      _showActionError(error);
      _refreshNoteUpdateUndoStatus();
    }
  }

  bool _deletePending = false;
  int _deleteSelectionRevision = 0;

  Future<void> _confirmBrowserDelete() async {
    if (_deletePending || _selectedRows.isEmpty) return;
    final controller = widget.controller;
    final snapshot = _snapshot;
    if (snapshot == null || controller is! CardBrowserDeletePreviewController) {
      _showActionError(StateError('Safe deletion preview unavailable'));
      return;
    }
    final selected = List<BrowserRowId>.unmodifiable(_selectedRows);
    final requestGeneration = _requestGeneration;
    final selectionRevision = _deleteSelectionRevision;
    final search = _searchController.text;
    bool current() =>
        mounted &&
        identical(widget.controller, controller) &&
        identical(_snapshot, snapshot) &&
        _requestGeneration == requestGeneration &&
        _deleteSelectionRevision == selectionRevision &&
        _searchController.text == search &&
        _selectedRows.length == selected.length &&
        _selectedRows.containsAll(selected);
    _deletePending = true;
    try {
      final plan = await (controller as CardBrowserDeletePreviewController)
          .prepareBrowserDelete(snapshot, selected, current);
      if (!mounted || !current()) return;
      if (plan.noteCount == 0 || plan.affectedCardCount == 0) return;
      final strings = AppLocalizations.of(context)!;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(strings.browserDelete),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notes to delete: ${plan.noteCount}'),
                Text('Selected cards: ${plan.selectedCardCount}'),
                Text('All affected cards: ${plan.affectedCardCount}'),
                if (plan.affectedCardCount > plan.selectedCardCount)
                  Text(
                    '${plan.affectedCardCount - plan.selectedCardCount} additional sibling cards will also be deleted.',
                  ),
                if (plan.sampleNoteIds.isNotEmpty)
                  Text('Note IDs: ${plan.sampleNoteIds.join(', ')}'),
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const ValueKey('browser-delete-cancel'),
              onPressed: () {
                if (ModalRoute.of(dialogContext)?.isCurrent == true) {
                  Navigator.of(dialogContext).pop(false);
                }
              },
              child: Text(
                MaterialLocalizations.of(dialogContext).cancelButtonLabel,
              ),
            ),
            FilledButton(
              key: const ValueKey('browser-delete-confirm'),
              onPressed: () {
                if (ModalRoute.of(dialogContext)?.isCurrent == true) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              child: Text(strings.browserDelete),
            ),
          ],
        ),
      );
      if (confirmed != true || !current()) return;
      final undo = controller is CardBrowserCollectionUndoController
          ? controller as CardBrowserCollectionUndoController
          : null;
      final generationBefore = undo?.collectionUndoGeneration;
      final BrowserDeleteReceipt receipt;
      try {
        receipt = await plan.apply();
      } catch (_) {
        if (mounted && current()) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Deletion could not be confirmed. Refresh and preview again; do not retry the old confirmation.',
              ),
            ),
          );
        }
        return;
      }
      if (!mounted || !current()) return;
      if (!receipt.current) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Collection changed. Preview the selection again.'),
          ),
        );
        return;
      }
      if (!receipt.changed) return;
      final committed =
          undo != null &&
          undo.collectionUndoGeneration != generationBefore &&
          undo.collectionUndoHasEntryAtCurrentGeneration;
      if (!plan.isOwnerCurrent()) return;
      final confirmedUndoGeneration = undo?.collectionUndoGeneration;
      _lastSelectedRowId = null;
      _publishSelection(const [], false);
      final refreshGeneration = _requestGeneration + 1;
      await _search(_searchController.text, retain: true);
      bool receiptOwnerCurrent() =>
          mounted &&
          identical(widget.controller, controller) &&
          plan.isOwnerCurrent();
      if (!mounted ||
          !receiptOwnerCurrent() ||
          _requestGeneration != refreshGeneration) {
        return;
      }
      if (!receipt.persistenceConfirmed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Deletion committed, but persistence could not be confirmed.',
            ),
          ),
        );
        return;
      }
      if (undo != null &&
          plan.history != null &&
          receipt.historyAvailable &&
          committed &&
          undo.canUndoCollectionOperation &&
          undo.collectionUndoGeneration == confirmedUndoGeneration) {
        _showCollectionHistorySnackbar(
          undo,
          redo: false,
          ownerGuard: receiptOwnerCurrent,
          deleteHistory: plan.history,
          genericHistory: plan.genericHistory,
        );
      }
    } catch (error) {
      if (current()) _showActionError(error);
    } finally {
      _deletePending = false;
      if (current()) _refreshNoteUpdateUndoStatus();
    }
  }

  void _runBulkAction(CardBrowserBulkAction action) {
    if (action == CardBrowserBulkAction.delete) {
      unawaited(_confirmBrowserDelete());
      return;
    }
    _runAction(() async {
      final controller = widget.controller;
      final undoController = controller is CardBrowserCollectionUndoController
          ? controller as CardBrowserCollectionUndoController
          : null;
      final generationBefore = undoController?.collectionUndoGeneration;
      Object? actionError;
      try {
        await widget.controller.performBulkAction(
          action,
          List.unmodifiable(_selectedRows),
        );
      } catch (error) {
        actionError = error;
      }
      final committed =
          actionError == null ||
          (undoController != null &&
              undoController.collectionUndoGeneration != generationBefore &&
              undoController.collectionUndoHasEntryAtCurrentGeneration);
      if (!committed) {
        Error.throwWithStackTrace(actionError, StackTrace.current);
      }
      if (!mounted) return;
      final changed = controller is CardBrowserBulkActionOutcomeController
          ? (controller as CardBrowserBulkActionOutcomeController)
                .lastBulkActionChanged
          : true;
      if (action == CardBrowserBulkAction.delete && changed) {
        _lastSelectedRowId = null;
        _publishSelection(const [], false);
      }
      await _search(_searchController.text, retain: true);
      if (!mounted) return;
      if (actionError != null) _showActionError(actionError);
      if (undoController != null &&
          undoController.canUndoCollectionOperation &&
          undoController.collectionUndoGeneration != generationBefore &&
          undoController.collectionUndoHasEntryAtCurrentGeneration) {
        _showCollectionHistorySnackbar(undoController, redo: false);
      }
    });
  }

  bool _batchPending = false;
  Future<void> _batch(BrowserBatchKind kind) async {
    if (_batchPending || _selectedRows.isEmpty) return;
    final controller = widget.controller as BrowserBatchController;
    final selected = List<BrowserRowId>.unmodifiable(_selectedRows);
    final snapshot = _snapshot;
    final route = ModalRoute.of(context);
    final requestGeneration = _requestGeneration;
    final selectionRevision = _deleteSelectionRevision;
    final originalQuery = _searchController.text;
    _BrowserConversionRouteWitness? conversionWitness;
    final Object conversionCandidate = controller;
    final fieldController = kind == BrowserBatchKind.convert &&
        conversionCandidate is BrowserFieldConversionController &&
        conversionCandidate.requiresBrowserFieldConversionReceipt
        ? conversionCandidate : null;
    bool current() =>
        identical(widget.controller, controller) &&
        identical(_snapshot, snapshot) &&
        _selectedRows.length == selected.length &&
        _selectedRows.containsAll(selected) &&
        (fieldController == null || (_requestGeneration == requestGeneration &&
            _deleteSelectionRevision == selectionRevision && _searchController.text == originalQuery));
    void verifyConversionRoute() {
      if (!mounted || !current() || route?.isCurrent != true ||
          conversionWitness?.current != true) {
        throw StateError('The conversion selection or editor changed.');
      }
    }
    final s = AppLocalizations.of(context)!;
    final replace = kind == BrowserBatchKind.replace;
    final grade = kind == BrowserBatchKind.grade;
    if (!controller.supportsBatch(kind)) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.batchCore)));
      return;
    }
    _batchPending = true;
    try {
      if (fieldController != null) {
        if (route == null) return;
        await awaitFieldEditorPickerRoute(route, () => mounted && current());
        conversionWitness = _BrowserConversionRouteWitness(route);
        verifyConversionRoute();
      }
      await controller.checkBatchSelection(selected, kind);
      if (!mounted || !current()) return;
      final convert = kind == BrowserBatchKind.convert;
      final export = kind == BrowserBatchKind.exportNotes;
      final move = kind == BrowserBatchKind.move || convert;
      final reset = kind == BrowserBatchKind.reset;
      final tag =
          kind == BrowserBatchKind.addTag || kind == BrowserBatchKind.removeTag;
      final reorder = kind == BrowserBatchKind.reorder;
      final decks = convert
          ? [
              for (final t
                  in await (controller as NoteTypeManagementPort)
                      .loadNoteTypes())
                NewNoteEditorDeck(id: t.id, name: t.name),
            ]
          : move
          ? await (controller as NewNoteEditorPort).loadSelectableDecks()
          : <NewNoteEditorDeck>[];
      if (!mounted || !current()) return;
      final title = switch (kind) {
        BrowserBatchKind.reset => s.reviewResetProgress,
        BrowserBatchKind.convert => s.noteEditorNoteType,
        BrowserBatchKind.exportNotes => s.batchExport,
        BrowserBatchKind.move => s.batchMove,
        BrowserBatchKind.reorder => s.batchReorder,
        BrowserBatchKind.addTag => s.noteEditorAddTag,
        BrowserBatchKind.removeTag => s.batchRemoveTag,
        _ =>
          replace
              ? s.batchReplace
              : grade
              ? s.batchGrade
              : s.batchDue,
      };
      final ratings = [
        s.reviewerAgain,
        s.reviewerHard,
        s.reviewerGood,
        s.reviewerEasy,
      ];
      var input = export
          ? 'json'
          : reset
          ? 'reset'
          : '';
      var replacement = '';
      Widget chooseTarget(BuildContext context, FieldConversionDialogScope<bool>? scope) =>
          StatefulBuilder(
                  builder: (context, refresh) {
                    final days = int.tryParse(input);
                    final valid = move
                        ? input.isNotEmpty
                        : tag
                        ? RegExp(r'^[^\s*,?]+$').hasMatch(input)
                        : replace
                        ? input.isNotEmpty && input != replacement
                        : days != null &&
                              days >= 0 &&
                              days <= (grade ? 3 : 36500);
                    return AlertDialog(
                      scrollable: true,
                      title: Text(title),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (move)
                            if (scope != null)
                              scope.choice<String>(
                                key: const Key('field-conversion-browser-target'),
                                label: title,
                                value: input.isEmpty ? null : input,
                                options: [
                                  for (final deck in decks)
                                    (deck.id.toString(), deck.name),
                                ],
                                onChanged: (v) => refresh(() => input = v),
                              )
                            else
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                items: [
                                  for (final deck in decks)
                                    DropdownMenuItem(
                                      value: deck.id.toString(),
                                      child: Text(deck.name, overflow: TextOverflow.ellipsis),
                                    ),
                                ],
                                onChanged: (v) => refresh(() => input = v ?? ''),
                              )
                          else if (grade) ...[
                            Text(s.batchHistory),
                            for (final (i, rating) in ratings.indexed)
                              ChoiceChip(
                                label: Text(rating),
                                selected: input == '$i',
                                onSelected: (_) => refresh(() => input = '$i'),
                              ),
                          ] else
                            TextField(
                              autofocus: true,
                              keyboardType: replace || tag
                                  ? TextInputType.text
                                  : TextInputType.number,
                              decoration: InputDecoration(
                                labelText: tag || reorder
                                    ? title
                                    : replace
                                    ? s.batchSearch
                                    : s.batchDays,
                              ),
                              onChanged: (v) => refresh(() => input = v),
                            ),
                          if (replace) ...[
                            TextField(
                              decoration: InputDecoration(
                                labelText: s.batchTarget,
                              ),
                              onChanged: (v) => refresh(() => replacement = v),
                            ),
                            Text(s.batchLiteral),
                          ],
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            MaterialLocalizations.of(context).cancelButtonLabel,
                          ),
                        ),
                        FilledButton(
                          onPressed: valid
                              ? () {
                                  if (scope != null) {
                                    scope.accept(true);
                                  } else {
                                    Navigator.pop(context, true);
                                  }
                                }
                              : null,
                          child: Text(s.batchReview),
                        ),
                      ],
                    );
                  },
                );
      final bool proceed;
      if (fieldController != null) {
        verifyConversionRoute();
        conversionWitness?.dispose();
        conversionWitness = null;
        proceed = await showFieldConversionDialog<bool>(
          context, sourceCurrent: () => mounted && current(),
          builder: (context, scope) => chooseTarget(context, scope),
        ) == true;
        if (!mounted || !proceed || !current() || route == null) return;
        conversionWitness = _BrowserConversionRouteWitness(route);
        verifyConversionRoute();
      } else {
        proceed = reset || export ||
            await showDialog<bool>(context: context,
                builder: (context) => chooseTarget(context, null)) == true;
      }
      if (!mounted || proceed != true || !current()) {
        return;
      }
      final plan = fieldController != null
          ? await fieldController.previewFieldConversion(
              selected, input,
              (info) async {
                verifyConversionRoute();
                conversionWitness?.dispose();
                conversionWitness = null;
                final mapping = await showConversionMapping(context, info,
                  waitForRouteCompletion: true,
                  isCurrentSelection: () => mounted && current(),
                );
                if (mapping == null || !mounted || !current() || route == null) return null;
                conversionWitness = _BrowserConversionRouteWitness(route);
                verifyConversionRoute();
                return mapping;
              },
              verifyConversionRoute,
            )
          : convert
          ? await (controller as BrowserConversionController).previewConversion(
              selected,
              input,
              (info) async {
                if (!mounted || !current()) return null;
                return showConversionMapping(context, info);
              },
            )
          : await controller.previewBatch(selected, kind, input, replacement);
      if (!mounted || !current()) return;
      if (convert && plan.cards == 0) return;
      final detail = export
          ? s.batchExport
          : reset
          ? s.batchResetWarning
          : move
          ? decks.firstWhere((d) => d.id.toString() == input).name
          : tag || reorder
          ? input
          : grade
          ? ratings[int.parse(input)]
          : replace
          ? '$input → $replacement'
          : '+$input';
      Widget confirmation(BuildContext context, FieldConversionDialogScope<bool>? scope) =>
        AlertDialog(
          scrollable: true,
          title: Text(title),
          content: Text(
            '$detail\n${s.batchScope}: ${plan.cards}\n${s.batchNotes}: ${plan.notes}\n${plan.sample}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: plan.notes == 0 ? null : () {
                if (scope != null) {
                  scope.accept(true);
                } else {
                  Navigator.pop(context, true);
                }
              },
              child: Text(export ? s.batchExport : s.batchCommit),
            ),
          ],
        );
      final bool? confirmed;
      if (fieldController != null) {
        verifyConversionRoute();
        conversionWitness?.dispose();
        conversionWitness = null;
        confirmed = await showFieldConversionDialog<bool>(
          context, sourceCurrent: () => mounted && current(),
          builder: (context, scope) => confirmation(context, scope),
        );
      } else {
        confirmed = await showDialog<bool>(
          context: context, builder: (context) => confirmation(context, null),
        );
      }
      if (mounted && confirmed == true && current()) {
        if (fieldController != null) {
          if (route == null) return;
          conversionWitness = _BrowserConversionRouteWitness(route);
          verifyConversionRoute();
        }
        if (export) {
          await plan.apply();
        } else {
          await _runBulkCollectionAction(plan.apply);
        }
      }
    } on UnsupportedError {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.batchCore)));
      }
    } catch (e) {
      _showActionError(e);
    } finally {
      conversionWitness?.dispose();
      _batchPending = false;
    }
  }

  void _runBulkMarkAction() {
    final controller = widget.controller;
    if (controller is! CardBrowserBulkMarkController) return;
    _runBulkCollectionAction(
      () => (controller as CardBrowserBulkMarkController).performBulkMarkAction(
        List.unmodifiable(_selectedRows),
      ),
    );
  }

  Future<void> _chooseBulkFlag() async {
    final flagController = widget.controller;
    if (flagController is! CardBrowserBulkFlagController) return;
    final strings = AppLocalizations.of(context)!;
    final flag = await showDialog<PreviewerFlag>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(strings.browserPreviewFlag),
        children: [
          for (final flag in PreviewerFlag.values)
            SimpleDialogOption(
              key: ValueKey('browser-bulk-flag-${flag.code}'),
              onPressed: () => Navigator.of(context).pop(flag),
              child: Text(_bulkFlagLabel(strings, flag)),
            ),
        ],
      ),
    );
    if (flag == null || !mounted) return;
    _runBulkCollectionAction(
      () => (flagController as CardBrowserBulkFlagController)
          .performBulkFlagAction(List.unmodifiable(_selectedRows), flag),
    );
  }

  Future<void> _runBulkCollectionAction(Future<void> Function() action) async {
    await _runAction(() async {
      final controller = widget.controller;
      final undoController = controller is CardBrowserCollectionUndoController
          ? controller as CardBrowserCollectionUndoController
          : null;
      final generationBefore = undoController?.collectionUndoGeneration;
      Object? actionError;
      try {
        await action();
      } catch (error) {
        actionError = error;
      }
      final committed =
          actionError == null ||
          (undoController != null &&
              undoController.collectionUndoGeneration != generationBefore &&
              undoController.collectionUndoHasEntryAtCurrentGeneration);
      if (!committed) {
        Error.throwWithStackTrace(actionError, StackTrace.current);
      }
      if (!mounted) return;
      await _search(_searchController.text, retain: true);
      if (!mounted) return;
      if (actionError != null) _showActionError(actionError);
      if (undoController != null &&
          undoController.canUndoCollectionOperation &&
          undoController.collectionUndoGeneration != generationBefore &&
          undoController.collectionUndoHasEntryAtCurrentGeneration) {
        _showCollectionHistorySnackbar(undoController, redo: false);
      }
    });
  }

  String _bulkFlagLabel(AppLocalizations strings, PreviewerFlag flag) =>
      switch (flag) {
        PreviewerFlag.none => strings.browserPreviewFlagNone,
        PreviewerFlag.red => strings.browserPreviewFlagRed,
        PreviewerFlag.orange => strings.browserPreviewFlagOrange,
        PreviewerFlag.green => strings.browserPreviewFlagGreen,
        PreviewerFlag.blue => strings.browserPreviewFlagBlue,
        PreviewerFlag.pink => strings.browserPreviewFlagPink,
        PreviewerFlag.turquoise => strings.browserPreviewFlagTurquoise,
        PreviewerFlag.purple => strings.browserPreviewFlagPurple,
      };

  void _showCollectionHistorySnackbar(
    CardBrowserCollectionUndoController controller, {
    required bool redo,
    bool retryAfterFailure = false,
    bool Function()? ownerGuard,
    BrowserDeleteHistory? deleteHistory,
    bool genericHistory = false,
  }) {
    if (!(ownerGuard?.call() ?? true)) return;
    final strings = AppLocalizations.of(context)!;
    final canAct = redo
        ? controller.canRedoCollectionOperation
        : controller.canUndoCollectionOperation;
    if (!canAct) return;
    final expectedGeneration = controller.collectionUndoGeneration;
    final operation = redo
        ? controller.collectionRedoLabel
        : controller.collectionUndoLabel;
    final isCustom = redo
        ? controller.collectionRedoIsCustom
        : controller.collectionUndoIsCustom;
    final localizedOperation = operation == null
        ? strings.browserCollectionAction
        : _localizedCollectionUndoLabel(strings, operation, isCustom: isCustom);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          retryAfterFailure
              ? strings.browserActionFailed
              : redo
              ? strings.browserCollectionOperationUndone(localizedOperation)
              : strings.browserCollectionOperationCompleted(localizedOperation),
        ),
        action: SnackBarAction(
          label: genericHistory
              ? (redo
                    ? 'Redo last collection operation'
                    : 'Undo last collection operation')
              : redo
              ? strings.browserCollectionOperationRedo(
                  _localizedCollectionUndoLabel(
                    strings,
                    controller.collectionRedoLabel ??
                        strings.browserCollectionAction,
                    isCustom: controller.collectionRedoIsCustom,
                  ),
                )
              : strings.browserCollectionOperationUndo(
                  _localizedCollectionUndoLabel(
                    strings,
                    controller.collectionUndoLabel ??
                        strings.browserCollectionAction,
                    isCustom: controller.collectionUndoIsCustom,
                  ),
                ),
          onPressed: () {
            if (deleteHistory != null && ownerGuard != null) {
              unawaited(
                _runDeletionHistory(
                  controller,
                  redo,
                  expectedGeneration,
                  ownerGuard,
                  deleteHistory,
                  genericHistory,
                ),
              );
            } else if (redo) {
              unawaited(
                _redoLastCollectionOperation(
                  expectedGeneration,
                  ownerGuard: ownerGuard,
                ),
              );
            } else {
              unawaited(
                _undoLastCollectionOperation(
                  expectedGeneration,
                  ownerGuard: ownerGuard,
                ),
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _runDeletionHistory(
    CardBrowserCollectionUndoController controller,
    bool redo,
    int expectedGeneration,
    bool Function() ownerGuard,
    BrowserDeleteHistory history,
    bool genericHistory,
  ) async {
    if (!mounted ||
        !ownerGuard() ||
        !identical(widget.controller, controller) ||
        controller.collectionUndoGeneration != expectedGeneration) {
      return;
    }
    try {
      final receipt = await history(redo, expectedGeneration, ownerGuard);
      if (!mounted || !ownerGuard() || !receipt.current || !receipt.changed) {
        return;
      }
      final generation = controller.collectionUndoGeneration;
      final refreshGeneration = _requestGeneration + 1;
      await _search(_searchController.text);
      if (!mounted ||
          !ownerGuard() ||
          _requestGeneration != refreshGeneration ||
          controller.collectionUndoGeneration != generation) {
        return;
      }
      if (!receipt.persistenceConfirmed) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'History changed, but persistence could not be confirmed.',
            ),
          ),
        );
        return;
      }
      if (!receipt.historyAvailable) return;
      _showCollectionHistorySnackbar(
        controller,
        redo: !redo,
        ownerGuard: ownerGuard,
        deleteHistory: history,
        genericHistory: genericHistory,
      );
    } catch (_) {
      if (mounted && ownerGuard()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'History changed or could not be confirmed. Refresh before another operation.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _undoLastCollectionOperation(
    int expectedGeneration, {
    bool Function()? ownerGuard,
  }) async {
    if (!(ownerGuard?.call() ?? true)) return;
    final controller = widget.controller;
    if (controller is! CardBrowserCollectionUndoController) {
      return;
    }
    final undoController = controller as CardBrowserCollectionUndoController;
    if (!undoController.canUndoCollectionOperation ||
        undoController.collectionUndoGeneration != expectedGeneration) {
      return;
    }
    var failed = false;
    await _runAction(() async {
      try {
        await undoController.undoLastCollectionOperation();
        if (!mounted || !(ownerGuard?.call() ?? true)) return;
        final refreshGeneration = _requestGeneration + 1;
        await _search(_searchController.text);
        if (mounted &&
            (ownerGuard?.call() ?? true) &&
            (ownerGuard == null || _requestGeneration == refreshGeneration)) {
          _showCollectionHistorySnackbar(
            undoController,
            redo: true,
            ownerGuard: ownerGuard,
          );
        }
      } catch (_) {
        failed = true;
        rethrow;
      }
    }, isCurrent: ownerGuard);
    if (!failed || !mounted || !(ownerGuard?.call() ?? true)) return;
    final committed =
        undoController.collectionUndoGeneration != expectedGeneration;
    if (committed) await _search(_searchController.text);
    if (!mounted || !(ownerGuard?.call() ?? true)) return;
    if (!committed &&
        undoController.canUndoCollectionOperation &&
        undoController.collectionUndoGeneration == expectedGeneration) {
      _showCollectionHistorySnackbar(
        undoController,
        redo: false,
        retryAfterFailure: true,
        ownerGuard: ownerGuard,
      );
    } else if (undoController.canRedoCollectionOperation) {
      _showCollectionHistorySnackbar(
        undoController,
        redo: true,
        retryAfterFailure: true,
        ownerGuard: ownerGuard,
      );
    }
  }

  Future<void> _redoLastCollectionOperation(
    int expectedGeneration, {
    bool Function()? ownerGuard,
  }) async {
    if (!(ownerGuard?.call() ?? true)) return;
    final controller = widget.controller;
    if (controller is! CardBrowserCollectionUndoController) return;
    final undoController = controller as CardBrowserCollectionUndoController;
    if (!undoController.canRedoCollectionOperation ||
        undoController.collectionUndoGeneration != expectedGeneration) {
      return;
    }
    var failed = false;
    await _runAction(() async {
      try {
        await undoController.redoLastCollectionOperation();
        if (!mounted || !(ownerGuard?.call() ?? true)) return;
        final refreshGeneration = _requestGeneration + 1;
        await _search(_searchController.text);
        if (mounted &&
            (ownerGuard?.call() ?? true) &&
            (ownerGuard == null || _requestGeneration == refreshGeneration)) {
          _showCollectionHistorySnackbar(
            undoController,
            redo: false,
            ownerGuard: ownerGuard,
          );
        }
      } catch (_) {
        failed = true;
        rethrow;
      }
    }, isCurrent: ownerGuard);
    if (!failed || !mounted || !(ownerGuard?.call() ?? true)) return;
    final committed =
        undoController.collectionUndoGeneration != expectedGeneration;
    if (committed) await _search(_searchController.text);
    if (!mounted || !(ownerGuard?.call() ?? true)) return;
    if (!committed &&
        undoController.canRedoCollectionOperation &&
        undoController.collectionUndoGeneration == expectedGeneration) {
      _showCollectionHistorySnackbar(
        undoController,
        redo: true,
        retryAfterFailure: true,
        ownerGuard: ownerGuard,
      );
    } else if (undoController.canUndoCollectionOperation) {
      _showCollectionHistorySnackbar(
        undoController,
        redo: false,
        retryAfterFailure: true,
        ownerGuard: ownerGuard,
      );
    }
  }

  Future<void> _runAction(
    Future<void> Function() action, {
    bool Function()? isCurrent,
  }) async {
    try {
      await action();
    } catch (error) {
      if (isCurrent?.call() ?? true) _showActionError(error);
    } finally {
      if (isCurrent?.call() ?? true) _refreshNoteUpdateUndoStatus();
    }
  }

  void _showActionError(Object error) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (error) {
          IncompatibleNoteTypes() => error.message,
          UnsafeClozeConversion() => error.message,
          BrowserSavedSearchPersistenceUnconfirmed() => 'The saved search change could not be confirmed. Reopen saved searches before making another change.',
          _ => AppLocalizations.of(context)!.browserActionFailed,
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final snapshot = _snapshot;
    return Focus(
      focusNode: _browserFocusNode,
      autofocus: true,
      onKeyEvent: _handleBrowserKey,
      child: Scaffold(
        appBar: AppBar(
          leading: widget.onClose == null
              ? null
              : BackButton(onPressed: widget.onClose),
          titleSpacing: 0,
          title: Row(
            children: [
              if (MediaQuery.sizeOf(context).width >= 380)
                Flexible(
                  flex: 1,
                  child: Text(
                    s.cardBrowserTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              Expanded(
                flex: 5,
                child: SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: SingleChildScrollView(
                    key: ValueKey(_selectedRows.isNotEmpty),
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_selectedRows.isNotEmpty) ...[
                          if (_selectedRows.length == 1 &&
                              _snapshot?.mode == BrowserColumnMode.cards &&
                              widget.controller
                                  is CardBrowserCardInfoController &&
                              (widget.controller
                                      is! CardBrowserCardInfoAvailability ||
                                  (widget.controller
                                          as CardBrowserCardInfoAvailability)
                                      .canLoadCardInfo))
                            IconButton(
                              key: const ValueKey('browser-card-info'),
                              tooltip: s.cardInfoTitle,
                              onPressed: _openCardInfo,
                              icon: const Icon(Icons.info_outline),
                            ),
                          IconButton(
                            key: const ValueKey('browser-edit'),
                            tooltip: s.browserEdit,
                            onPressed: _editSelected,
                            icon: Icon(
                              Icons.edit_outlined,
                              semanticLabel: s.browserEdit,
                            ),
                          ),
                          if (_canPerformBulkActions)
                            Builder(
                              builder: (anchor) => IconButton(
                                tooltip: s.browserBulkActions,
                                icon: Icon(
                                  Icons.more_vert,
                                  semanticLabel: s.browserBulkActions,
                                ),
                                onPressed: () async {
                                  final controller = widget.controller;
                                  final rows = List<BrowserRowId>.unmodifiable(
                                    _selectedRows,
                                  );
                                  final snapshot = _snapshot;
                                  bool current() =>
                                      mounted &&
                                      anchor.mounted &&
                                      identical(snapshot, _snapshot) &&
                                      identical(
                                        controller,
                                        widget.controller,
                                      ) &&
                                      _canPerformBulkActions &&
                                      rows.length == _selectedRows.length &&
                                      _selectedRows.containsAll(rows);
                                  var dueReason = s.batchCore;
                                  var gradeReason = s.batchCore;
                                  var due = false;
                                  var grade = false;
                                  if (controller is BrowserBatchController) {
                                    try {
                                      await (controller
                                              as BrowserBatchController)
                                          .checkBatchSelection(
                                            rows,
                                            BrowserBatchKind.due,
                                          );
                                      due = true;
                                    } on BrowserSchedulingLimit catch (limit) {
                                      dueReason = limit.describe(s);
                                    } on UnsupportedError {
                                      due = false;
                                    } catch (e) {
                                      if (current()) _showActionError(e);
                                      return;
                                    }
                                    if (!current()) return;
                                    try {
                                      if ((controller as BrowserBatchController)
                                          .supportsBatch(
                                            BrowserBatchKind.grade,
                                          )) {
                                        await (controller
                                                as BrowserBatchController)
                                            .checkBatchSelection(
                                              rows,
                                              BrowserBatchKind.grade,
                                            );
                                        grade = true;
                                      }
                                    } on BrowserSchedulingLimit catch (limit) {
                                      gradeReason = limit.describe(s);
                                    } on UnsupportedError {
                                      grade = false;
                                    } catch (e) {
                                      if (current()) _showActionError(e);
                                      return;
                                    }
                                  }
                                  if (!mounted ||
                                      !anchor.mounted ||
                                      !current()) {
                                    return;
                                  }
                                  final button =
                                      anchor.findRenderObject()! as RenderBox;
                                  final overlay =
                                      Overlay.of(anchor).context
                                              .findRenderObject()!
                                          as RenderBox;
                                  final action = await showMenu<_BrowserBulkMenuAction>(
                                    context: anchor,
                                    position: RelativeRect.fromRect(
                                      button.localToGlobal(
                                            Offset.zero,
                                            ancestor: overlay,
                                          ) &
                                          button.size,
                                      Offset.zero & overlay.size,
                                    ),
                                    items: [
                                      if (widget.controller
                                          is BrowserBatchController) ...[
                                        PopupMenuItem(
                                          value: _BrowserBulkMenuAction.due,
                                          enabled: due,
                                          child: Text(
                                            due
                                                ? s.batchDue
                                                : '${s.batchDue} — $dueReason',
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: _BrowserBulkMenuAction.grade,
                                          enabled: grade,
                                          child: Text(
                                            grade
                                                ? s.batchGrade
                                                : '${s.batchGrade} — $gradeReason',
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: _BrowserBulkMenuAction.replace,
                                          child: Text(s.batchReplace),
                                        ),
                                        for (final item in [
                                          (
                                            _BrowserBulkMenuAction.reset,
                                            BrowserBatchKind.reset,
                                            s.reviewResetProgress,
                                          ),
                                          if (controller is NewNoteEditorPort)
                                            (
                                              _BrowserBulkMenuAction.move,
                                              BrowserBatchKind.move,
                                              s.batchMove,
                                            ),
                                          (
                                            _BrowserBulkMenuAction.reorder,
                                            BrowserBatchKind.reorder,
                                            s.batchReorder,
                                          ),
                                          (
                                            _BrowserBulkMenuAction.addTag,
                                            BrowserBatchKind.addTag,
                                            s.noteEditorAddTag,
                                          ),
                                          (
                                            _BrowserBulkMenuAction.removeTag,
                                            BrowserBatchKind.removeTag,
                                            s.batchRemoveTag,
                                          ),
                                          if (controller
                                                  is BrowserConversionController &&
                                              controller
                                                  is NoteTypeManagementPort &&
                                              snapshot?.mode ==
                                                  BrowserColumnMode.notes)
                                            (
                                              _BrowserBulkMenuAction.convert,
                                              BrowserBatchKind.convert,
                                              s.noteEditorNoteType,
                                            ),
                                          (
                                            _BrowserBulkMenuAction.exportNotes,
                                            BrowserBatchKind.exportNotes,
                                            s.batchExport,
                                          ),
                                        ])
                                          PopupMenuItem(
                                            value: item.$1,
                                            enabled:
                                                (controller
                                                        as BrowserBatchController)
                                                    .supportsBatch(item.$2),
                                            child: Text(
                                              (controller as BrowserBatchController)
                                                      .supportsBatch(item.$2)
                                                  ? item.$3
                                                  : '${item.$3} — Anki Core',
                                            ),
                                          ),
                                      ],
                                      PopupMenuItem(
                                        key: const ValueKey(
                                          'browser-bulk-suspend',
                                        ),
                                        value: _BrowserBulkMenuAction.suspend,
                                        child: Text(s.browserSuspend),
                                      ),
                                      PopupMenuItem(
                                        key: const ValueKey(
                                          'browser-bulk-bury',
                                        ),
                                        value: _BrowserBulkMenuAction.bury,
                                        child: Text(s.browserBury),
                                      ),
                                      PopupMenuItem(
                                        key: const ValueKey(
                                          'browser-bulk-delete',
                                        ),
                                        value: _BrowserBulkMenuAction.delete,
                                        child: Text(s.browserDelete),
                                      ),
                                      if (widget.controller
                                          is CardBrowserBulkMarkController)
                                        PopupMenuItem(
                                          key: const ValueKey(
                                            'browser-bulk-mark',
                                          ),
                                          value: _BrowserBulkMenuAction.mark,
                                          child: Text(s.browserPreviewMark),
                                        ),
                                      if (widget.controller
                                          is CardBrowserBulkFlagController)
                                        PopupMenuItem(
                                          key: const ValueKey(
                                            'browser-bulk-flag',
                                          ),
                                          value: _BrowserBulkMenuAction.setFlag,
                                          child: Text(s.browserPreviewFlag),
                                        ),
                                    ],
                                  );
                                  if (!current() || action == null) return;
                                  void run() => switch (action) {
                                    _BrowserBulkMenuAction.due => _batch(
                                      BrowserBatchKind.due,
                                    ),
                                    _BrowserBulkMenuAction.grade => _batch(
                                      BrowserBatchKind.grade,
                                    ),
                                    _BrowserBulkMenuAction.replace => _batch(
                                      BrowserBatchKind.replace,
                                    ),
                                    _BrowserBulkMenuAction.convert => _batch(
                                      BrowserBatchKind.convert,
                                    ),
                                    _BrowserBulkMenuAction.exportNotes =>
                                      _batch(BrowserBatchKind.exportNotes),
                                    _BrowserBulkMenuAction.reset => _batch(
                                      BrowserBatchKind.reset,
                                    ),
                                    _BrowserBulkMenuAction.move => _batch(
                                      BrowserBatchKind.move,
                                    ),
                                    _BrowserBulkMenuAction.reorder => _batch(
                                      BrowserBatchKind.reorder,
                                    ),
                                    _BrowserBulkMenuAction.addTag => _batch(
                                      BrowserBatchKind.addTag,
                                    ),
                                    _BrowserBulkMenuAction.removeTag => _batch(
                                      BrowserBatchKind.removeTag,
                                    ),
                                    _BrowserBulkMenuAction.mark =>
                                      _runBulkMarkAction(),
                                    _BrowserBulkMenuAction.setFlag =>
                                      _chooseBulkFlag(),
                                    _BrowserBulkMenuAction.suspend =>
                                      _runBulkAction(
                                        CardBrowserBulkAction.suspend,
                                      ),
                                    _BrowserBulkMenuAction.bury =>
                                      _runBulkAction(
                                        CardBrowserBulkAction.bury,
                                      ),
                                    _BrowserBulkMenuAction.delete =>
                                      _confirmBrowserDelete(),
                                  };
                                  run();
                                },
                              ),
                            ),
                        ],
                        if (widget.controller
                            is CardBrowserNewNoteEditorController)
                          IconButton(
                            key: const ValueKey('browser-add-note'),
                            tooltip: s.noteEditorAddTitle,
                            onPressed: _addNewNote,
                            icon: Icon(
                              Icons.add,
                              semanticLabel: s.noteEditorAddTitle,
                            ),
                          ),
                        if (_noteUpdateUndoAvailable)
                          PopupMenuButton<String>(
                            key: const ValueKey(
                              'browser-note-update-undo-menu',
                            ),
                            tooltip: s.browserUndoNoteEdit,
                            icon: Icon(
                              Icons.more_vert,
                              semanticLabel: s.browserUndoNoteEdit,
                            ),
                            onOpened: _refreshNoteUpdateUndoStatus,
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                key: const ValueKey('browser-note-update-undo'),
                                value: 'undo',
                                enabled: _undoActionAvailable,
                                child: Text(s.browserUndoNoteEdit),
                              ),
                            ],
                            onSelected: (_) => _undoLastNoteUpdate(),
                          ),
                        IconButton(
                          key: const ValueKey('browser-manage-columns'),
                          tooltip: s.browserManageColumns,
                          onPressed: _manageColumns,
                          icon: Icon(
                            Icons.view_column_outlined,
                            semanticLabel: s.browserManageColumns,
                          ),
                        ),
                        if (_snapshot != null &&
                            widget.controller is CardBrowserModeController)
                          PopupMenuButton<BrowserColumnMode>(
                            key: const ValueKey('browser-mode-menu'),
                            tooltip: s.browserMode,
                            enabled: _loadState == _BrowserLoadState.loaded,
                            icon: Icon(
                              Icons.view_list_outlined,
                              semanticLabel: s.browserMode,
                            ),
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: BrowserColumnMode.cards,
                                child: Text(s.browserModeCards),
                              ),
                              PopupMenuItem(
                                value: BrowserColumnMode.notes,
                                child: Text(s.browserModeNotes),
                              ),
                            ],
                            onSelected: _setMode,
                          ),
                        IconButton(
                          key: const ValueKey('browser-save-search'),
                          tooltip: s.browserSaveSearch,
                          onPressed: _canStartSavedSearchFlow
                              ? _saveSearch
                              : null,
                          icon: Icon(
                            Icons.bookmark_add_outlined,
                            semanticLabel: s.browserSaveSearch,
                          ),
                        ),
                        IconButton(
                          key: const ValueKey('browser-saved-searches'),
                          tooltip: s.browserSavedSearches,
                          onPressed: _canStartSavedSearchFlow
                              ? _showSavedSearches
                              : null,
                          icon: Icon(
                            Icons.bookmarks_outlined,
                            semanticLabel: s.browserSavedSearches,
                          ),
                        ),
                        if (snapshot != null)
                          PopupMenuButton<BrowserColumn>(
                            key: const ValueKey('browser-column-options-menu'),
                            tooltip: s.browserColumnOptions,
                            icon: Icon(
                              Icons.more_horiz,
                              semanticLabel: s.browserColumnOptions,
                            ),
                            itemBuilder: (context) => [
                              for (final column in snapshot.columns)
                                PopupMenuItem(
                                  value: column.type,
                                  child: Text(column.label),
                                ),
                            ],
                            onSelected: _openColumnOptions,
                          ),
                        if (snapshot != null)
                          PopupMenuButton<BrowserSortType>(
                            key: const ValueKey('browser-sort-menu'),
                            tooltip: s.browserSort,
                            enabled: _loadState == _BrowserLoadState.loaded,
                            icon: Icon(
                              Icons.sort,
                              semanticLabel: s.browserSort,
                            ),
                            itemBuilder: (context) {
                              final options = buildBrowserSortOptions(
                                mode: snapshot.mode,
                                activeColumns: snapshot.columns.map(
                                  (column) => column.type,
                                ),
                                labels: {
                                  for (final column in BrowserColumn.values)
                                    column: _browserColumnSortLabel(
                                      s,
                                      column,
                                      snapshot.mode,
                                    ),
                                  for (final column in snapshot.columns)
                                    column.type: column.label,
                                },
                                selectedSort: snapshot.sortType,
                              );
                              final entries = <PopupMenuEntry<BrowserSortType>>[
                                PopupMenuItem(
                                  value: const BrowserSortNoOrdering(),
                                  child: Text(s.browserSortNoOrdering),
                                ),
                              ];
                              BrowserSortOptionSection? previousSection;
                              for (final option in options) {
                                if (previousSection != option.section) {
                                  entries.add(
                                    PopupMenuItem<BrowserSortType>(
                                      enabled: false,
                                      child: Text(switch (option.section) {
                                        BrowserSortOptionSection.active =>
                                          s.browserSortActiveSection,
                                        BrowserSortOptionSection.other =>
                                          s.browserSortOtherSection,
                                        BrowserSortOptionSection.unavailable =>
                                          s.browserSortUnavailableSection,
                                      }),
                                    ),
                                  );
                                  previousSection = option.section;
                                }
                                entries.add(
                                  PopupMenuItem(
                                    value: BrowserSortCollectionOrdering(
                                      key: option.column.key,
                                      reverse:
                                          snapshot.sortType
                                                  is BrowserSortCollectionOrdering &&
                                              (snapshot.sortType
                                                          as BrowserSortCollectionOrdering)
                                                      .key ==
                                                  option.column.key
                                          ? !(snapshot.sortType
                                                    as BrowserSortCollectionOrdering)
                                                .reverse
                                          : false,
                                    ),
                                    enabled: option.column.canSort(
                                      snapshot.mode,
                                    ),
                                    child: ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(option.label),
                                      subtitle: Text(
                                        _sortOptionSubtitle(s, option),
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return entries;
                            },
                            onSelected: (sortType) =>
                                _runAction(() => _sort(sortType)),
                          ),
                        if (_snapshot?.rows.isNotEmpty == true && _canPreview)
                          IconButton(
                            key: const ValueKey('browser-preview'),
                            tooltip: s.browserPreview,
                            onPressed: _previewSelected,
                            icon: Icon(
                              Icons.visibility_outlined,
                              semanticLabel: s.browserPreview,
                            ),
                          ),
                        if (_snapshot?.rows.any((row) => row.error == null) ==
                            true)
                          MediaQuery.sizeOf(context).width < 600
                              ? PopupMenuButton<String>(
                                  key: const ValueKey(
                                    'browser-select-all-menu',
                                  ),
                                  tooltip: s.browserSelectAll,
                                  enabled:
                                      _loadState == _BrowserLoadState.loaded,
                                  icon: const Icon(Icons.more_horiz),
                                  itemBuilder: (context) => [
                                    PopupMenuItem(
                                      key: const ValueKey('browser-select-all'),
                                      value: 'select-all',
                                      child: Text(s.browserSelectAll),
                                    ),
                                  ],
                                  onSelected: (_) => _selectAllVisibleRows(),
                                )
                              : IconButton(
                                  key: const ValueKey('browser-select-all'),
                                  tooltip: s.browserSelectAll,
                                  onPressed:
                                      _loadState == _BrowserLoadState.loaded
                                      ? _selectAllVisibleRows
                                      : null,
                                  icon: Icon(
                                    Icons.select_all,
                                    semanticLabel: s.browserSelectAll,
                                  ),
                                ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final searchControls = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: TextField(
                    key: const ValueKey('browser-search'),
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    textInputAction: TextInputAction.search,
                    onEditingComplete: () =>
                        _submitSearch(_searchController.value),
                    decoration: InputDecoration(
                      hintText: s.browserSearchHint,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        tooltip: s.search,
                        onPressed: () => _submitSearch(_searchController.value),
                        icon: Icon(
                          Icons.arrow_forward,
                          semanticLabel: s.search,
                        ),
                      ),
                      border: const OutlineInputBorder(),
                    ),
                  ),
                ),
                if (widget.controller is CardBrowserAdvancedSearchController)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const ValueKey('browser-advanced-search'),
                      onPressed: _insertAdvancedFieldSearch,
                      icon: const Icon(Icons.manage_search),
                      label: Text(s.browserAdvancedFieldSearch),
                    ),
                  ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const ValueKey('browser-selected-deck'),
                    onPressed: _editBrowserDeck,
                    icon: const Icon(Icons.layers_outlined),
                    label: Text(
                      _selectedBrowserDeckId == null
                          ? s.browserAllDecks
                          : s.browserSelectedDeck(
                              _selectedBrowserDeckName ??
                                  _selectedBrowserDeckId.toString(),
                            ),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const ValueKey('browser-search-filters'),
                    onPressed: _editSearchFilters,
                    icon: const Icon(Icons.filter_list),
                    label: Text(
                      _searchFilters.tags.isEmpty &&
                              _searchFilters.decks.isEmpty &&
                              _searchFilters.noteTypes.isEmpty &&
                              _searchFilters.flags.isEmpty &&
                              _searchFilters.cardStateCodes.isEmpty
                          ? s.browserFilters
                          : '${s.browserFilters} (${_searchFilters.decks.length + _searchFilters.noteTypes.length + _searchFilters.tags.length + _searchFilters.flags.length + _searchFilters.cardStateCodes.length})',
                    ),
                  ),
                ),
                _buildSearchHistory(),
                if (_loadState == _BrowserLoadState.searching ||
                    _loadState == _BrowserLoadState.loading)
                  const LinearProgressIndicator(
                    key: ValueKey('browser-search-progress'),
                  ),
              ],
            );
            return Column(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: constraints.maxHeight / 2,
                  ),
                  child: SingleChildScrollView(
                    key: const ValueKey('browser-controls-scroll'),
                    child: searchControls,
                  ),
                ),
                Expanded(child: _buildResults(context, snapshot)),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildResults(BuildContext context, CardBrowserSnapshot? snapshot) {
    final s = AppLocalizations.of(context)!;
    if (_loadState == _BrowserLoadState.failed ||
        _loadState == _BrowserLoadState.loading ||
        snapshot == null ||
        snapshot.rows.isEmpty) {
      _resultsScrollOffset = 0;
      _lastWideLayout = null;
      _lastShortResultsLayout = null;
    }
    if (_loadState == _BrowserLoadState.failed) {
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.browserLoadFailed),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      key: const ValueKey('browser-search-retry'),
                      onPressed: _failedDuringInitialLoad
                          ? _load
                          : () => _search(_searchController.text),
                      icon: const Icon(Icons.refresh),
                      label: Text(s.tryAgain),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    if (snapshot == null || _loadState == _BrowserLoadState.loading) {
      return Center(child: Text(s.browserLoading));
    }
    if (snapshot.rows.isEmpty) {
      return Center(
        child: Text(
          snapshot.mode == BrowserColumnMode.cards
              ? s.browserNoCards
              : s.browserNoNotes,
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;
        final shortResults = constraints.maxHeight < 100;
        final previousWideLayout = _lastWideLayout;
        final previousShortResultsLayout = _lastShortResultsLayout;
        _lastWideLayout = isWide;
        _lastShortResultsLayout = shortResults;
        if ((previousWideLayout != null && previousWideLayout != isWide) ||
            (previousShortResultsLayout != null &&
                previousShortResultsLayout != shortResults)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !_resultsScrollController.hasClients) return;
            final position = _resultsScrollController.position;
            final offset = _resultsScrollOffset
                .clamp(position.minScrollExtent, position.maxScrollExtent)
                .toDouble();
            _resultsScrollController.jumpTo(offset);
          });
        }
        return Semantics(
          key: ValueKey(
            isWide ? 'browser-layout-wide' : 'browser-layout-narrow',
          ),
          child: isWide
              ? _buildWideTable(
                  snapshot,
                  constraints.maxWidth,
                  constraints.maxHeight,
                )
              : _buildNarrowRows(snapshot),
        );
      },
    );
  }

  Widget _buildWideTable(
    CardBrowserSnapshot snapshot,
    double viewportWidth,
    double viewportHeight,
  ) {
    final s = AppLocalizations.of(context)!;
    final requiredWidth =
        _wideLeadingWidth +
        snapshot.columns.fold<double>(
          0,
          (width, column) => width + _wideColumnWidthFor(column),
        );
    Widget buildDataRow(int index) {
      final row = snapshot.rows[index];
      final selected = row.error == null && _selectedRows.contains(row.id);
      return MediaQuery(
        key: ValueKey('card-browser-font-scale-${row.id.bigValue}'),
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(_fontScale)),
        child: Semantics(
          key: ValueKey('browser-row-${row.id.bigValue}'),
          container: true,
          button: true,
          selected: selected,
          label: _rowLabel(row, snapshot.columns),
          child: InkWell(
            onTap: () => _activateRow(row.id),
            onLongPress: () => _handleLongPress(row.id),
            onSecondaryTap: () => _handleRightClick(row.id),
            child: Ink(
              color: _rowBackground(row, Theme.of(context)),
              child: _buildWideRow(
                leading: SizedBox(
                  width: _wideLeadingWidth,
                  child: _isMultiSelect
                      ? Checkbox(
                          value: selected,
                          onChanged: (_) => _toggleRow(row.id),
                          semanticLabel: s.browserSelectRow(_rowTitle(row)),
                        )
                      : const Icon(Icons.drag_indicator, size: 18),
                ),
                columns: snapshot.columns,
                row: row,
                isHeader: false,
                sortType: snapshot.sortType,
              ),
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      key: const ValueKey('browser-wide-horizontal-scroll'),
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: requiredWidth > viewportWidth ? requiredWidth : viewportWidth,
        height: viewportHeight,
        child: viewportHeight < 100
            ? CustomScrollView(
                key: const ValueKey('browser-short-wide-results-scroll'),
                controller: _resultsScrollController,
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildWideRow(
                      leading: const SizedBox(width: _wideLeadingWidth),
                      columns: snapshot.columns,
                      isHeader: true,
                      sortType: snapshot.sortType,
                    ),
                  ),
                  const SliverToBoxAdapter(child: Divider(height: 1)),
                  SliverList.separated(
                    itemCount: snapshot.rows.length,
                    itemBuilder: (context, index) => buildDataRow(index),
                    separatorBuilder: (context, index) => Divider(
                      key: ValueKey('browser-row-separator-$index'),
                      height: 1,
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  _buildWideRow(
                    leading: const SizedBox(width: _wideLeadingWidth),
                    columns: snapshot.columns,
                    isHeader: true,
                    sortType: snapshot.sortType,
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.separated(
                      controller: _resultsScrollController,
                      itemCount: snapshot.rows.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) => buildDataRow(index),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  double _wideColumnWidthFor(CardBrowserColumn column) =>
      column.type == BrowserColumn.question ||
          column.type == BrowserColumn.answer
      ? _widePrimaryColumnWidth
      : _wideColumnWidth;

  Widget _buildWideRow({
    required Widget leading,
    required List<CardBrowserColumn> columns,
    required bool isHeader,
    required BrowserSortType sortType,
    CardBrowserRow? row,
  }) => Row(
    children: [
      leading,
      for (final column in columns)
        SizedBox(
          width: _wideColumnWidthFor(column),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: isHeader
                ? _buildHeading(column, sortType)
                : Text(
                    row!.cells[column.type.key] ?? '',
                    style: TextStyle(
                      color: resolveCardBrowserRowForegroundColor(
                        row.color,
                        Theme.of(context),
                        deleted: row.error != null,
                      ),
                      decoration: row.error == null
                          ? null
                          : TextDecoration.lineThrough,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        ),
    ],
  );

  Future<void> _openColumnOptions(BrowserColumn column) async {
    final strings = AppLocalizations.of(context)!;
    final mode = _snapshot?.mode ?? BrowserColumnMode.cards;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              title: Text(_browserColumnSortLabel(strings, column, mode)),
              subtitle: Text(strings.browserColumnOptions),
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline),
              title: Text(AppLocalizations.of(context)!.browserRemoveColumn),
              enabled: (_snapshot?.columns.length ?? 0) > 1,
              onTap: () => Navigator.pop(context, 'remove'),
            ),
            ListTile(
              leading: const Icon(Icons.tune),
              title: Text(AppLocalizations.of(context)!.browserManageColumns),
              onTap: () => Navigator.pop(context, 'manage'),
            ),
          ],
        ),
      ),
    );
    if (action == 'manage') return _manageColumns();
    if (action == 'remove') {
      final columns =
          _snapshot?.columns.map((item) => item.type).toList() ?? [];
      columns.remove(column);
      await _runAction(() async {
        await widget.controller.saveColumns(columns);
        await _load();
      });
    }
  }

  Future<void> _manageColumns() async {
    final strings = AppLocalizations.of(context)!;
    final selected =
        _snapshot?.columns.map((column) => column.type).toList() ??
        [
          BrowserColumn.sortField,
          BrowserColumn.cardType,
          BrowserColumn.due,
          BrowserColumn.deck,
        ];
    final result = await showDialog<List<BrowserColumn>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AppLocalizations.of(context)!.browserManageColumns),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final column in [
                    ...selected,
                    ...BrowserColumn.values.where(
                      (column) => !selected.contains(column),
                    ),
                  ])
                    CheckboxListTile(
                      key: ValueKey('browser-column-${column.key}'),
                      dense: true,
                      value: selected.contains(column),
                      title: Text(
                        _browserColumnSortLabel(
                          strings,
                          column,
                          _snapshot?.mode ?? BrowserColumnMode.cards,
                        ),
                      ),
                      onChanged: (checked) => setDialogState(() {
                        if (checked == true && !selected.contains(column)) {
                          selected.add(column);
                        } else {
                          selected.remove(column);
                        }
                      }),
                      secondary: selected.contains(column)
                          ? Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: AppLocalizations.of(context)!
                                      .browserMoveColumnUp,
                                  onPressed: selected.indexOf(column) <= 0
                                      ? null
                                      : () => setDialogState(() {
                                          final index = selected.indexOf(
                                            column,
                                          );
                                          final value = selected.removeAt(
                                            index,
                                          );
                                          selected.insert(index - 1, value);
                                        }),
                                  icon: Icon(
                                    Icons.arrow_upward,
                                    semanticLabel: AppLocalizations.of(context)!
                                        .browserMoveColumnUp,
                                  ),
                                ),
                                IconButton(
                                  tooltip: AppLocalizations.of(context)!
                                      .browserMoveColumnDown,
                                  onPressed:
                                      selected.indexOf(column) >=
                                          selected.length - 1
                                      ? null
                                      : () => setDialogState(() {
                                          final index = selected.indexOf(
                                            column,
                                          );
                                          final value = selected.removeAt(
                                            index,
                                          );
                                          selected.insert(index + 1, value);
                                        }),
                                  icon: Icon(
                                    Icons.arrow_downward,
                                    semanticLabel: AppLocalizations.of(context)!
                                        .browserMoveColumnDown,
                                  ),
                                ),
                              ],
                            )
                          : null,
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(AppLocalizations.of(context)!.cancel),
            ),
            TextButton(
              onPressed: selected.isEmpty
                  ? null
                  : () => Navigator.pop(context, List.of(selected)),
              child: Text(AppLocalizations.of(context)!.browserApply),
            ),
          ],
        ),
      ),
    );
    if (result == null) return;
    await _runAction(() async {
      await widget.controller.saveColumns(result);
      await _load();
    });
  }

  Widget _buildHeading(CardBrowserColumn column, BrowserSortType sortType) {
    final active =
        sortType is BrowserSortCollectionOrdering &&
        sortType.key == column.type.key;
    return TextButton(
      key: ValueKey('browser-heading-${column.type.key}'),
      onPressed: () => _openColumnOptions(column.type),
      onLongPress: _manageColumns,
      style: TextButton.styleFrom(alignment: Alignment.centerLeft),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(column.label, overflow: TextOverflow.ellipsis)),
          if (active)
            Icon(
              sortType.reverse ? Icons.arrow_downward : Icons.arrow_upward,
              size: 16,
            ),
        ],
      ),
    );
  }

  Widget _buildNarrowRows(CardBrowserSnapshot snapshot) => ListView.separated(
    controller: _resultsScrollController,
    itemCount: snapshot.rows.length,
    separatorBuilder: (context, index) => const SizedBox(height: 4),
    padding: const EdgeInsets.all(8),
    itemBuilder: (context, index) {
      final row = snapshot.rows[index];
      final selected = row.error == null && _selectedRows.contains(row.id);
      final foreground = resolveCardBrowserRowForegroundColor(
        row.color,
        Theme.of(context),
        deleted: row.error != null,
      );
      return MediaQuery(
        key: ValueKey('card-browser-font-scale-${row.id.bigValue}'),
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(_fontScale)),
        child: Semantics(
          key: ValueKey('browser-row-${row.id.bigValue}'),
          container: true,
          button: true,
          selected: selected,
          label: _rowLabel(row, snapshot.columns),
          child: Card(
            color: _rowBackground(row, Theme.of(context)),
            surfaceTintColor: Colors.transparent,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _activateRow(row.id),
              onLongPress: () => _handleLongPress(row.id),
              onSecondaryTap: () => _handleRightClick(row.id),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_isMultiSelect)
                      Checkbox(
                        value: selected,
                        onChanged: (_) => _toggleRow(row.id),
                        semanticLabel: AppLocalizations.of(context)!
                            .browserSelectRow(_rowTitle(row)),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final column in snapshot.columns)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 92,
                                    child: Text(
                                      column.label,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium
                                          ?.copyWith(color: foreground),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      row.cells[column.type.key] ?? '',
                                      style: TextStyle(
                                        color: foreground,
                                        decoration: row.error == null
                                            ? null
                                            : TextDecoration.lineThrough,
                                      ),
                                      maxLines:
                                          column.type ==
                                                  BrowserColumn.question ||
                                              column.type ==
                                                  BrowserColumn.answer
                                          ? 4
                                          : 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  IconButton(
                                    key: ValueKey(
                                      'browser-column-options-${column.type.key}',
                                    ),
                                    tooltip: AppLocalizations.of(context)!
                                        .browserColumnOptionsForColumn(
                                          column.label,
                                        ),
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () =>
                                        _openColumnOptions(column.type),
                                    icon: Icon(
                                      Icons.more_vert,
                                      size: 18,
                                      color: foreground,
                                      semanticLabel:
                                          AppLocalizations.of(context)!
                                              .browserColumnOptionsForColumn(
                                                column.label,
                                              ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  String _rowTitle(CardBrowserRow row) {
    final columns = _snapshot?.columns ?? const <CardBrowserColumn>[];
    if (columns.isEmpty) return row.id.bigValue.toString();
    return row.cells[columns.first.type.key] ?? row.id.bigValue.toString();
  }

  Color _rowBackground(CardBrowserRow row, ThemeData theme) =>
      resolveCardBrowserRowColor(row.color, theme, deleted: row.error != null);

  String _rowLabel(CardBrowserRow row, List<CardBrowserColumn> columns) =>
      columns
          .map(
            (column) => '${column.label}: ${row.cells[column.type.key] ?? ''}',
          )
          .join(', ');
}

String _sortOptionSubtitle(AppLocalizations s, BrowserSortOption option) {
  if (!option.column.canSort(option.mode)) {
    return switch (option.unavailableReason) {
      BrowserColumnSortUnavailableReason.renderedTemplate =>
        s.browserSortUseField,
      BrowserColumnSortUnavailableReason.cardsModeOnly =>
        s.browserSortCardsOnly,
      BrowserColumnSortUnavailableReason.unsupported || null => '',
    };
  }
  return switch (option.selectedExplanation) {
    BrowserSortExplanation.textAscending => s.browserSortTextAscending,
    BrowserSortExplanation.textDescending => s.browserSortTextDescending,
    BrowserSortExplanation.numericAscending => s.browserSortNumericAscending,
    BrowserSortExplanation.numericDescending => s.browserSortNumericDescending,
    BrowserSortExplanation.dateAscending => s.browserSortDateAscending,
    BrowserSortExplanation.dateDescending => s.browserSortDateDescending,
    null => '',
  };
}

String _advancedSearchOptionLabel(AppLocalizations s, ResultType type) =>
    switch (type.value) {
      'field' => s.browserAdvancedSearchNamedField,
      'field_exact_match' => s.browserAdvancedSearchExactField,
      'field_empty' => s.browserAdvancedSearchEmptyField,
      'field_non_empty' => s.browserAdvancedSearchNonEmptyField,
      'field_either_empty' => s.browserAdvancedSearchEitherEmptyField,
      _ => type.value,
    };

String _browserColumnSortLabel(
  AppLocalizations s,
  BrowserColumn column,
  BrowserColumnMode mode,
) => switch (column) {
  BrowserColumn.question => s.browserColumnQuestion,
  BrowserColumn.answer => s.browserColumnAnswer,
  BrowserColumn.sortField => s.browserColumnSortField,
  BrowserColumn.deck => s.browserColumnDeck,
  BrowserColumn.tags => s.browserColumnTags,
  BrowserColumn.cardType when mode == BrowserColumnMode.notes =>
    s.browserColumnCards,
  BrowserColumn.cardType => s.browserColumnCardType,
  BrowserColumn.noteType => s.browserColumnNoteType,
  BrowserColumn.due => s.browserColumnDue,
  BrowserColumn.ease =>
    mode == BrowserColumnMode.notes
        ? s.browserColumnAverageEase
        : s.browserColumnEase,
  BrowserColumn.changed => s.browserColumnCardModified,
  BrowserColumn.created => s.browserColumnCreated,
  BrowserColumn.edited => s.browserColumnNoteModified,
  BrowserColumn.interval =>
    mode == BrowserColumnMode.notes
        ? s.browserColumnAverageInterval
        : s.browserColumnInterval,
  BrowserColumn.lapses => s.browserColumnLapses,
  BrowserColumn.reviews => s.browserColumnReviews,
  BrowserColumn.fsrsDifficulty => s.browserColumnFsrsDifficulty,
  BrowserColumn.fsrsRetrievability => s.browserColumnFsrsRetrievability,
  BrowserColumn.fsrsStability => s.browserColumnFsrsStability,
  BrowserColumn.originalPosition => s.browserColumnOriginalPosition,
};
