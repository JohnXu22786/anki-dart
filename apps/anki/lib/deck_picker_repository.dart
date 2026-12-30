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
import 'package:anki_backend_protocol/anki/deck_config.pb.dart'
    as deck_config_proto;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    show
        SimulateFsrsReviewRequest,
        SimulateFsrsReviewResponse,
        SimulateFsrsWorkloadResponse;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_backend_models/anki_backend_models.dart'
    show
        BrowserCardTemplateRenderer,
        clozeNumbersInFields,
        templateRendersWithFields,
        DeckConfig,
        FsrsLegacyEvaluationMetrics,
        FilteredDeckKind,
        FsrsComputeRetentionProgress,
        FsrsTrainingProgress,
        FsrsTrainingSplitProgress,
        NotetypeId,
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
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:anki_dart/deck_picker.dart'
    show DeckPickerExportDeckRequest, DeckPickerExportFormat;
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';

import 'collection_runtime.dart';
import 'database_check_capacity.dart';
import 'database_check_capacity_stub.dart'
    if (dart.library.io) 'database_check_capacity_android.dart';
import 'core_backend_transport.dart';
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
import 'sync_endpoint.dart';

Int64 _customStudyDeckId(DeckPickerDeck deck) =>
    deck.exactId ??
    (throw StateError('exact deck ID required for Custom Study'));

bool _sameEmptyCardsPreview(
  card_rendering.EmptyCardsReport preview,
  card_rendering.EmptyCardsReport current,
) {
  if (preview.report != current.report ||
      preview.notes.length != current.notes.length) {
    return false;
  }
  for (var index = 0; index < preview.notes.length; index++) {
    final oldNote = preview.notes[index];
    final newNote = current.notes[index];
    if (oldNote.noteId != newNote.noteId ||
        oldNote.willDeleteNote != newNote.willDeleteNote ||
        oldNote.cardIds.length != newNote.cardIds.length) {
      return false;
    }
    for (var cardIndex = 0; cardIndex < oldNote.cardIds.length; cardIndex++) {
      if (oldNote.cardIds[cardIndex] != newNote.cardIds[cardIndex]) {
        return false;
      }
    }
  }
  return true;
}

Future<List<int>> _readLocalCsvFile(ImportFile file) async {
  if ((file.size ?? 0) > maxLocalCsvBytes) {
    throw const FormatException('CSV files are limited to 64 MiB.');
  }
  final bytes = <int>[];
  await for (final chunk in file.openRead()) {
    if (bytes.length + chunk.length > maxLocalCsvBytes) {
      throw const FormatException('CSV files are limited to 64 MiB.');
    }
    bytes.addAll(chunk);
  }
  return bytes;
}

void _validateLocalCsvMetadata(import_proto.CsvMetadata metadata, int columns) {
  if (!metadata.hasGlobalNotetype() ||
      metadata.globalNotetype.id <= 0 ||
      !metadata.hasDeckId() ||
      metadata.deckId <= 0) {
    throw ArgumentError('Choose a valid note type and destination deck.');
  }
  final mapping = metadata.globalNotetype.fieldColumns;
  if (mapping.isEmpty ||
      mapping.every((column) => column == 0) ||
      mapping.any((column) => column < 0 || column > columns)) {
    throw ArgumentError('Map at least one CSV column to a note field.');
  }
  for (final column in [metadata.tagsColumn, metadata.guidColumn]) {
    if (column < 0 || column > columns) {
      throw ArgumentError('CSV metadata references a missing column.');
    }
  }
}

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
        DeckPickerCompactToolbarOwnerProvider,
        DeckPickerNewNotePortProvider,
        DeckPickerExactBrowseDeckProvider,
        DeckPickerExactStudyProvider,
        DeckPickerExportDeckProvider,
        DeckPickerImportProvider,
        DeckPickerImportTargetProvider,
        DeckPickerCommittedImportRecoveryProvider,
        DeckPickerPackageImportProvider,
        DeckPickerCollectionPackageImportProvider,
        DeckPickerCsvImportProvider,
        DeckPickerLocalCsvImportProvider,
        DeckPickerSyncAccountProvider,
        SelfHostedSyncProvider,
        DeckPickerMediaSyncProvider,
        DeckPickerPersistedAuthProvider,
        DeckPickerRenameProvider,
        DeckPickerCreateSubdeckProvider,
        DeckPickerDeleteProvider,
        DeckPickerConfirmedDeleteProvider,
        DeckPickerRebuildFilteredDeckProvider,
        DeckPickerUnburyProvider,
        FilteredDeckEditorProvider,
        DeckPickerEmptyFilteredDeckProvider,
        DeckPickerDescriptionProvider,
        DeckPickerCollectionDayProvider,
        DeckPickerCustomStudyProvider,
        DeckPickerCustomStudyTagDefaultsProvider,
        DeckPickerReviewAheadProvider,
        DeckPickerForgottenCardsProvider,
        DeckPickerPreviewNewCardsProvider,
        DeckPickerOptionsProvider,
        DeckPickerPresetAssociationProvider,
        DeckPickerIgnoredBeforeCountProvider,
        DeckPickerFsrsSimulationProvider,
        DeckPickerFsrsOptimalRetentionProvider,
        DeckPickerCurrentPresetFsrsParametersProvider,
        DeckPickerFsrsLegacyEvaluationProvider,
        DeckPickerFsrsHealthCheckProvider,
        DeckPickerFsrsOptimizationProvider,
        DeckPickerExtendLimitsProvider,
        DeckPickerCollectionUndoProvider,
        DeckPickerUndoHistoryStatusProvider,
        DeckPickerDatabaseCheckProvider,
        DeckPickerDatabaseCheckTargetProvider,
        DeckPickerDatabaseCheckCapacityTargetProvider,
        StatisticsMediaProvider,
        StatisticsReportSnapshotProvider,
        EmptyCardsReceiptProvider {
  @override
  bool Function()? captureCompactToolbarOwner(String? visibleProfileId) {
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final core = collections.coreOwnsCollection;
    final storage = collections.storage;
    final backend = collections.coreBackend;
    final epoch = core
        ? collections.coreAdvisoryEpoch
        : collections.sqliteViewEpoch;
    bool current() =>
        visibleProfileId != null &&
        visibleProfileId.isNotEmpty &&
        profile != null &&
        profile.value == visibleProfileId &&
        collections.isInitialized &&
        collections.openProfileId == profile &&
        collections.isOpenFor(profile) &&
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
    return current() ? current : null;
  }

  @override
  bool get isCoreStatisticsAvailable => collections.coreOwnsCollection;

  @override
  bool get isLocalStatisticsAvailable =>
      collections.coreOwnsCollection ||
      (collections.isInitialized && collections.storage != null);

  @override
  bool get canModifyMedia =>
      CollectionStatisticsMediaProvider(collections).canModifyMedia;

  @override
  Future<GraphsResponse> loadStatisticsReport({
    String search = '',
    int days = 31,
  }) =>
      CollectionStatisticsMediaProvider(collections)
          .loadStatisticsReport(search: search, days: days);

  @override
  LocalStatisticsRouteAdmission captureLocalStatisticsRoute(
    String? visibleProfileId,
  ) =>
      CollectionStatisticsMediaProvider(collections)
          .captureLocalStatisticsRoute(visibleProfileId);

  @override
  Future<StatisticsReportSnapshot> loadStatisticsSnapshot({
    String search = '',
    int days = 31,
    bool allCalendarHistory = false,
  }) => CollectionStatisticsMediaProvider(collections).loadStatisticsSnapshot(
    search: search,
    days: days,
    allCalendarHistory: allCalendarHistory,
  );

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
  bool get isEmptyCardsAvailable =>
      collections.coreOwnsCollection || collections.storage != null;

  Future<card_rendering.EmptyCardsReport> _localEmptyCards(
    CollectionSqliteStorage storage,
  ) async {
    final result = card_rendering.EmptyCardsReport();
    final types = {
      for (final type in await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      ))
        type.id.value: type,
    };
    final ids = (await storage.getAllNoteIds()).toList()..sort();
    for (final id in ids) {
      final note = await storage.getNote(id);
      if (note == null) throw StateError('Collection changed');
      final type = types[note.notetypeId];
      if (type == null) throw StateError('Missing note type');
      final siblings = (await storage.allCardsOfNote(id)).toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      final fields = note.nonEmptyFields(type.fields);
      if (note.tags.isNotEmpty) fields.add('Tags');
      final clozes = type.isCloze ? clozeNumbersInFields(note.fields) : null;
      final empty = <Int64>[];
      for (final card in siblings) {
        final ord = card.templateIdx;
        // Rendering failures are not evidence that a card is empty.
        final render = const BrowserCardTemplateRenderer().render(
          note: note,
          card: card,
          notetype: type,
          useBrowserFormats: false,
          rejectCustomFilters: true,
        );
        if (!render.isAvailable &&
            !(type.isCloze && render.unavailableReason == 'missing-cloze')) {
          throw StateError('Cannot validate empty cards');
        }
        if (clozes != null
            ? !clozes.any((number) => (number - 1).clamp(0, 499) == ord)
            : !templateRendersWithFields(
                type.templates[ord].config.qFormat,
                fields,
              )) {
          empty.add(card.id);
        }
      }
      if (empty.isNotEmpty) {
        result.notes.add(
          card_rendering.EmptyCardsReport_NoteWithEmptyCards(
            noteId: id,
            cardIds: empty,
            willDeleteNote: empty.length == siblings.length,
          ),
        );
      }
    }
    if (!identical(collections.storage, storage)) {
      throw StateError('Collection changed');
    }
    return result;
  }

  final _emptyCardsTargets =
      Expando<
        ({
          CollectionSqliteStorage storage,
          ProfileId profile,
          Object lifecycle,
          card_rendering.EmptyCardsReport snapshot,
        })
      >();

  @override
  Future<card_rendering.EmptyCardsReport> loadEmptyCards() async {
    if (!collections.coreOwnsCollection) {
      final storage = _storage;
      final profile = collections.openProfileId;
      if (profile == null) throw StateError('No active collection');
      final lifecycle = collections.pendingCollectionLifecycle;
      return collections.withCapturedSqliteCollection(profile, storage, (
        _,
      ) async {
        if (!identical(collections.pendingCollectionLifecycle, lifecycle)) {
          throw StateError('Collection changed');
        }
        final report = await _localEmptyCards(storage);
        if (!identical(collections.pendingCollectionLifecycle, lifecycle)) {
          throw StateError('Collection changed');
        }
        _emptyCardsTargets[report] = (
          storage: storage,
          profile: profile,
          lifecycle: lifecycle,
          snapshot: card_rendering.EmptyCardsReport.fromBuffer(
            report.writeToBuffer(),
          ),
        );
        return report;
      });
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
  }) async => (await deleteEmptyCardsWithReceipt(
    report,
    preserveNotes: preserveNotes,
  )).count;

  @override
  Future<EmptyCardsDeletionResult> deleteEmptyCardsWithReceipt(
    card_rendering.EmptyCardsReport report, {
    required bool preserveNotes,
  }) async {
    if (!collections.coreOwnsCollection) {
      final target = _emptyCardsTargets[report];
      if (target == null || !_sameEmptyCardsPreview(target.snapshot, report)) {
        throw StateError('Empty-card report changed; reload before deleting.');
      }
      final storage = target.storage;
      bool currentOwner() =>
          identical(collections.storage, storage) &&
          collections.openProfileId == target.profile &&
          identical(collections.pendingCollectionLifecycle, target.lifecycle);
      return collections.withCapturedSqliteCollection(target.profile, storage, (
        _,
      ) async {
        Future<card_rendering.EmptyCardsReport> validate() async {
          if (!currentOwner()) throw StateError('Collection changed');
          final current = await _localEmptyCards(storage);
          if (!currentOwner() ||
              !_sameEmptyCardsPreview(target.snapshot, current)) {
            throw StateError(
              'Empty-card report changed; reload before deleting.',
            );
          }
          return current;
        }

        final preview = await validate();
        if (preview.notes.every(
          (note) =>
              note.cardIds.length <=
              (preserveNotes && note.willDeleteNote ? 1 : 0),
        )) {
          return EmptyCardsDeletionResult(count: 0, isCurrent: currentOwner);
        }

        var count = 0;
        var persistenceUnconfirmed = false;
        CollectionUndoReceipt? receipt;
        await storage.runUndoableCollectionOperation(
          label: 'Delete Cards',
          operation: CollectionUndoOperation.deleteCards,
          onReceipt: (value) => receipt = value,
          onPersistenceUnconfirmed: () => persistenceUnconfirmed = true,
          verifyBeforeCommit: () {
            if (!currentOwner()) throw StateError('Collection changed');
          },
          apply: () async {
            final current = await validate();
            if (!currentOwner()) throw StateError('Collection changed');
            if (!storage.canCaptureEmptyCardDeletionGraves) {
              throw StateError(
                'Collection schema cannot safely undo card deletion',
              );
            }
            for (final note in current.notes) {
              final keep = preserveNotes && note.willDeleteNote;
              for (final id in note.cardIds.skip(keep ? 1 : 0)) {
                await storage.removeCard(id);
                storage.addDeletionGrave(id, note: false);
                count++;
              }
              if (!keep && note.willDeleteNote) {
                await storage.removeNote(note.noteId);
                storage.addDeletionGrave(note.noteId, note: true);
              }
            }
          },
        );
        final committed = receipt;
        if (committed == null) {
          return EmptyCardsDeletionResult(
            count: count,
            isCurrent: currentOwner,
            persistenceUnconfirmed: persistenceUnconfirmed,
          );
        }
        return EmptyCardsDeletionResult(
          count: count,
          isCurrent: currentOwner,
          canUndo: () => currentOwner() && storage.ownsUndoReceipt(committed),
          undo: (routeIsCurrent) async {
            bool valid() => routeIsCurrent() && currentOwner();
            if (!valid()) return EmptyCardsUndoOutcome.unavailable;
            return collections.withCapturedSqliteCollection(
              target.profile,
              storage,
              (_) async {
                var persistenceUnconfirmed = false;
                final applied = await storage.undoCollectionReceipt(
                  committed,
                  ownerIsCurrent: valid,
                  onPersistenceUnconfirmed: () => persistenceUnconfirmed = true,
                );
                if (!applied) return EmptyCardsUndoOutcome.unavailable;
                return persistenceUnconfirmed
                    ? EmptyCardsUndoOutcome.persistenceUnconfirmed
                    : EmptyCardsUndoOutcome.applied;
              },
            );
          },
        );
      });
    }
    final changes = await collections.withCoreCollection((backend, _) async {
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );
      // Keep validation and removal under one exclusive lease. Otherwise an
      // intervening collection edit could invalidate either the preview or
      // the preserve-last-card decision after it was checked.
      final currentReport = await services.getEmptyCards();
      if (!_sameEmptyCardsPreview(report, currentReport)) {
        throw StateError('Empty-card report changed; reload before deleting.');
      }
      final cardIds = [
        for (final note in currentReport.notes)
          ...((preserveNotes && note.willDeleteNote)
              ? note.cardIds.skip(1)
              : note.cardIds),
      ];
      if (cardIds.isEmpty) return collection_proto.OpChangesWithCount();
      return services.removeCards(cards.RemoveCardsRequest(cardIds: cardIds));
    }, exclusive: true);
    return EmptyCardsDeletionResult(count: changes.count);
  }

  CollectionDeckPickerRepository(
    this.collections, {
    this.exportDeckHandler,
    this.importFileHandler,
    this.databaseCheckCapacityProbe,
  });

  final CollectionRuntime collections;
  final Future<DatabaseCheckVolumeCapacity> Function(CollectionRuntime runtime)?
  databaseCheckCapacityProbe;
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
  String? _coreCurrentStudyDeckName;
  bool _coreCurrentStudyDeckFiltered = false;
  bool? _coreFsrsHealthCheck;
  int _coreCurrentCollectionDay = 0;
  Int64? _coreDeckOptionsDeckId;
  collection_proto.UndoStatus? _coreUndoStatus;
  int _coreUndoGeneration = 0;
  int _coreUndoStatusEpoch = 0;

  CoreCollectionServices _coreServices(CoreBackendTransport backend) =>
      CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );

  Future<void> _refreshCoreUndoStatus({bool mutation = false}) async {
    if (!collections.coreOwnsCollection) return;
    final epoch = _coreUndoStatusEpoch;
    collection_proto.UndoStatus? status;
    try {
      status = await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).getUndoStatus(),
      );
    } on Object {
      status = mutation
          ? collection_proto.UndoStatus(undo: 'Collection operation')
          : null;
    }
    if (epoch != _coreUndoStatusEpoch) return;
    _coreUndoStatus = status;
    if (mutation) _coreUndoGeneration++;
  }

  @override
  CommittedCollectionReopen? committedImportRecoveryFor(String? profileId) =>
      collections.committedImportRecoveryFor(profileId);

  @override
  Stream<CommittedCollectionReopen> get committedImportRecoveryChanges =>
      collections.committedReopenChanges;

  @override
  Future<bool> reopenCommittedImport(
    CommittedCollectionReopen recovery, {
    required bool Function() stillCurrent,
  }) {
    if (!collections.ownsPendingCommittedReopen(recovery)) {
      return Future.value(false);
    }
    return recovery.reopen(
      stillCurrent: stillCurrent,
      invalidateUndo: _clearUndoAfterCollectionReplacement,
    );
  }

  void _clearUndoAfterCollectionReplacement() {
    _coreUndoStatusEpoch++;
    _coreUndoGeneration++;
    _coreUndoStatus = collection_proto.UndoStatus();
  }

  /// Clears any cached undo entries after a collection backup replaces data.
  Future<void> invalidateUndoAfterCollectionRestore() async {
    if (!collections.coreOwnsCollection) return;
    _clearUndoAfterCollectionReplacement();
    await _refreshCoreUndoStatus();
  }

  @override
  bool Function() captureImportTarget() {
    final profileId = collections.openProfileId;
    final backend = collections.coreBackend;
    final storage = collections.storage;
    return () =>
        profileId != null &&
        profileId == collections.openProfileId &&
        identical(backend, collections.coreBackend) &&
        identical(storage, collections.storage);
  }

  @override
  bool get canImportFiles =>
      importFileHandler != null ||
      (collections.coreOwnsCollection || collections.storage != null);

  @override
  bool get canImportPackages =>
      (collections.coreOwnsCollection && importFileHandler != null) ||
      (importFileHandler != null &&
          collections.storage?.supportsApkgImport == true);

  @override
  bool get canImportCollectionPackages =>
      collections.coreOwnsCollection && importFileHandler != null;

  @override
  Future<String> importFile(
    ImportFile file, {
    void Function(ImportProgress progress)? onProgress,
  }) {
    if (file.name.toLowerCase().endsWith('.colpkg') &&
        !canImportCollectionPackages) {
      return Future.error(
        UnsupportedError(
          'Collection package import is not supported by this host.',
        ),
      );
    }
    if (file.kind == ImportFileKind.ankiPackage && !canImportPackages) {
      return Future.error(
        UnsupportedError('Package import is not supported by this host.'),
      );
    }
    final handler = importFileHandler;
    if (handler == null) {
      // PARTIAL: import needs both Core's import/export service and a host file
      // adapter. Do not report a successful import while either is absent.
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
      import_proto.CsvMetadata metadata, {
      required Future<import_proto.CsvMetadata> Function(
        import_proto.CsvMetadata_Delimiter delimiter,
      )
      refreshPreview,
    })
    configure,
    void Function(ImportProgress progress)? onProgress,
  }) async {
    if (collections.coreOwnsCollection) {
      return _coreFlows.importCsv(
        file,
        configure: configure,
        onProgress: onProgress,
      );
    }
    return importLocalCsvWithPreview(
      file,
      configure: (initial, {required refreshPreview}) => configure(
        initial.metadata,
        refreshPreview: (delimiter) async =>
            (await refreshPreview(delimiter)).metadata,
      ),
      onProgress: onProgress,
    );
  }

  @override
  bool get usesLocalCsv => !collections.coreOwnsCollection;

  @override
  Future<String?> importLocalCsvWithPreview(
    ImportFile file, {
    required DeckPickerLocalCsvConfigure configure,
    void Function(ImportProgress progress)? onProgress,
  }) async {
    if (!file.isDelimitedText) {
      throw UnsupportedError(
        'Only CSV, TSV and TXT imports are supported in this collection.',
      );
    }
    final profile = collections.openProfileId;
    final storage = collections.storage;
    if (profile == null || storage == null || !usesLocalCsv) {
      throw StateError('No local collection is open.');
    }
    final lifecycle = collections.pendingCollectionLifecycle;
    void requireOriginalCollection() {
      if (!identical(lifecycle, collections.pendingCollectionLifecycle) ||
          collections.openProfileId != profile ||
          !identical(collections.storage, storage) ||
          !usesLocalCsv) {
        throw StateError('The active collection changed.');
      }
    }

    final approvedDecks = Map<String, Int64>.unmodifiable(storage.csvDecks);
    final bytes = await _readLocalCsvFile(file);
    requireOriginalCollection();
    final initialDocument = parseLocalCsvDocument(
      bytes,
      localCsvDelimiterForFile(file.name, const {}),
    );
    final notetypeIds = await storage.getAllNotetypeIds();
    requireOriginalCollection();
    final notetypes = await storage.getNotetypesByIds(notetypeIds);
    requireOriginalCollection();
    if (notetypes.isEmpty) {
      throw StateError('The collection has no note types.');
    }
    final configuredNotetypeId = storage.readCollectionConfigInt64('curModel');
    final configuredNotetype = configuredNotetypeId == null
        ? null
        : notetypes.where((type) => type.id.value == configuredNotetypeId);
    final defaultNotetype =
        configuredNotetype?.firstOrNull ??
        notetypes.where((type) => type.id.value == Int64.ONE).firstOrNull ??
        (List.of(notetypes)..sort(
              (left, right) =>
                  left.name.toLowerCase().compareTo(right.name.toLowerCase()),
            ))
            .first;
    final defaultDeck = storage.currentDeckId;
    final typeMap = {
      for (final type in notetypes)
        type.name: (type.id.value, type.fields.length),
    };
    final typeIndex = LocalCsvNotetypeIndex(typeMap);
    final approvedCatalog = {
      for (final type in notetypes)
        type.id: List<int>.unmodifiable(type.toProto().writeToBuffer()),
    };

    DeckPickerCsvPreview preview(LocalCsvDocument document) {
      var widest = defaultNotetype;
      CsvDestinationError? firstIssue;
      final typeColumn = document.directiveColumn('notetype');
      if (typeColumn != null) {
        final selectedIds = <Int64>{};
        for (final (i, row) in document.rows.indexed) {
          final target = typeIndex.resolve(
            typeColumn <= row.length ? row[typeColumn - 1] : '',
          );
          if (target == null) {
            firstIssue ??= CsvDestinationError(
              i + 1,
              'Unknown note type on CSV data row ${i + 1}.',
            );
          } else {
            selectedIds.add(target.$1);
          }
        }
        final selected = notetypes.where((t) => selectedIds.contains(t.id.value));
        if (selected.isNotEmpty) {
          widest = selected.reduce(
            (a, b) => a.fields.length >= b.fields.length ? a : b,
          );
        }
      }
      final deckColumn = document.directiveColumn('deck');
      if (deckColumn != null) {
        for (final (i, row) in document.rows.indexed) {
          if (firstIssue != null && firstIssue.row < i + 1) break;
          try {
            localCsvResolveRowDeck(
              localCsvRowDeckName(row, deckColumn),
              approvedDecks,
              i + 1,
            );
          } on CsvDestinationError catch (error) {
            firstIssue = error;
            break;
          }
        }
      }
      final metadata = buildLocalCsvMetadata(
        document,
        delimiter: document.delimiter,
        notetypeId: widest.id.value,
        deckId: defaultDeck,
        fieldCount: widest.fields.length,
      );
      return (metadata: metadata, rowIssue: firstIssue);
    }

    LocalCsvDocument withDelimiter(import_proto.CsvMetadata_Delimiter delimiter) =>
        parseLocalCsvDocument(
          bytes,
          delimiter,
          honorSeparatorDirective: false,
          detectDelimiterOnFailure: false,
        );

    final approved = await configure(
      preview(initialDocument),
      refreshPreview: (nextDelimiter) async {
        requireOriginalCollection();
        return preview(withDelimiter(nextDelimiter));
      },
    );
    if (approved == null) return null;
    requireOriginalCollection();
    final result = await collections.withCapturedSqliteCollection(
      profile,
      storage,
      (storage) async {
        requireOriginalCollection();
        final document = withDelimiter(approved.delimiter);
        final rowIssue = preview(document).rowIssue;
        if (rowIssue != null) throw rowIssue;
        final columnCount = document.rows
            .map((row) => row.length)
            .reduce((left, right) => left > right ? left : right);
        _validateLocalCsvMetadata(approved, columnCount);
        final selectedTypes = await storage.getNotetypesByIds([
          NotetypeId(approved.globalNotetype.id),
        ]);
        if (selectedTypes.isEmpty) throw ArgumentError('Choose a valid note type.');
        final notetype = selectedTypes.single;
        final fields = approved.globalNotetype.fieldColumns;
        if (fields.length != notetype.fields.length) {
          throw ArgumentError(
            'CSV field mapping does not match the selected note type.',
          );
        }
        final deckColumn = document.directiveColumn('deck');
        final (notes, destinations) = localCsvBatch(
          document,
          approved,
          approvedDecks,
          typeMap,
          typeIndex: typeIndex,
        );
        onProgress?.call(ImportProgress(completed: 0));
        requireOriginalCollection();
        return storage.importNotesAtomically(
          notes,
          deckId: approved.deckId,
          expectedCsvNotetypes: document.directiveColumn('notetype') == null
              ? null
              : approvedCatalog,
          rowDeckIds: deckColumn == null ? null : destinations,
          expectedCsvDeckNames: deckColumn == null
              ? null
              : [
                  for (final row in document.rows)
                    localCsvRowDeckName(row, deckColumn),
                ],
          mappedFieldIndexes: {
            for (var index = 0; index < fields.length; index++)
              if (fields[index] > 0) index,
          },
          updateTags: approved.tagsColumn > 0,
          guidValuesToMatch: localCsvGuidValuesToMatch(document, approved),
          dupeResolution: approved.dupeResolution,
          matchScope: document.directiveColumn('deck') == null
              ? approved.matchScope
              : import_proto.CsvMetadata_MatchScope.NOTETYPE_AND_DECK,
        );
      },
    );
    onProgress?.call(ImportProgress(completed: 1, total: 1));
    return '${result.added} new, ${result.updated} updated';
  }

  CoreCollectionFlows get _coreFlows => CoreCollectionFlows(collections);

  @override
  bool get canSync =>
      _coreFlows.isAvailable && collections.openProfileId != null;

  String get _profile =>
      collections.openProfileId?.value ?? (throw StateError('Profile closed'));
  final _sessions = Expando<(String, String)>();
  sync_proto.SyncAuth _checked(sync_proto.SyncAuth auth) {
    if (_sessions[auth] != (_profile, requireSyncEndpoint(auth.endpoint))) {
      throw StateError('Sign in again for the current profile and server');
    }
    return auth;
  }

  @override
  Future<sync_proto.SyncAuth> loginAt({
    required String endpoint,
    required String username,
    required String password,
  }) async {
    final profile = _profile;
    final server = requireSyncEndpoint(endpoint);
    final auth = await _coreFlows.login(
      username: username,
      password: password,
      endpoint: server,
    );
    _sessions[auth] = (profile, server);
    return _checked(auth);
  }

  @override
  Future<sync_proto.SyncAuth> login({
    required String username,
    required String password,
  }) async => throw StateError('Explicit server required');

  SyncAuthStore get _syncAuthStore => SyncAuthStore(profile: _profile);

  @override
  Future<sync_proto.SyncAuth?> loadSavedAuth() async {
    final profile = _profile;
    final auth = await _syncAuthStore.read();
    if (auth == null) return null;
    _sessions[auth] = (profile, requireSyncEndpoint(auth.endpoint));
    return _checked(auth);
  }

  @override
  Future<void> saveAuth(sync_proto.SyncAuth auth) =>
      _syncAuthStore.write(_checked(auth));

  @override
  Future<void> clearSavedAuth() => _syncAuthStore.clear();

  @override
  Future<sync_proto.SyncStatusResponse> status(sync_proto.SyncAuth auth) =>
      _coreFlows.status(_checked(auth));

  @override
  Future<void> backupBeforeTransfer(sync_proto.SyncAuth auth) async {
    _checked(auth);
    if (!await _coreFlows.createBackup(force: true)) {
      throw StateError('Backup failed');
    }
    _checked(auth);
  }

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
  ) => _coreFlows.syncCollection(_checked(auth));

  @override
  Future<void> fullUploadOrDownload(
    sync_proto.SyncAuth auth, {
    required bool upload,
    int? serverUsn,
  }) => _coreFlows.fullUploadOrDownload(
    _checked(auth),
    upload: upload,
    serverUsn: serverUsn,
  );

  @override
  int get currentCollectionDay => collections.coreOwnsCollection
      ? _coreCurrentCollectionDay
      : _storage.timingTodayForNow().daysElapsed.toInt();

  @override
  Future<DatabaseCheckResult> checkDatabase({
    required void Function(DatabaseCheckProgress progress) onProgress,
  }) => collections.coreOwnsCollection
      ? _checkCoreDatabase(onProgress)
      : _storage.checkDatabase(onProgress: onProgress);

  @override
  CapturedDatabaseCheck? captureDatabaseCheckTarget() =>
      captureDatabaseCheckCapacityTarget()?.check;

  @override
  CapturedDatabaseCheckTarget? captureDatabaseCheckCapacityTarget() {
    final profileId = collections.openProfileId;
    if (profileId == null) return null;
    if (collections.coreOwnsCollection) {
      final owner = collections.coreBackend;
      if (owner == null) return null;
      bool isCurrent() =>
          collections.coreOwnsCollection &&
          identical(collections.coreBackend, owner) &&
          collections.openProfileId == profileId;
      return CapturedDatabaseCheckTarget(
        isCurrent: isCurrent,
        readCapacity: _readDatabaseCheckCapacity,
        check: ({required onProgress}) => _checkCoreDatabase(
          onProgress,
          validateTarget: (current) {
            if (!identical(current, owner) || !isCurrent()) {
              throw StateError('The active collection changed.');
            }
          },
        ),
      );
    }
    final storage = collections.storage;
    if (storage == null) return null;
    bool isCurrent() =>
        !collections.coreOwnsCollection &&
        identical(collections.storage, storage) &&
        collections.openProfileId == profileId;
    return CapturedDatabaseCheckTarget(
      isCurrent: isCurrent,
      readCapacity: _readDatabaseCheckCapacity,
      check: ({required onProgress}) {
        if (!isCurrent()) {
          throw StateError('The active collection changed.');
        }
        return storage.checkDatabase(onProgress: onProgress);
      },
    );
  }

  Future<DatabaseCheckVolumeCapacity> _readDatabaseCheckCapacity() async {
    final probe = databaseCheckCapacityProbe;
    if (probe != null) return probe(collections);

    final measured = await readAndroidCollectionVolumeCapacity(collections);
    // A browser's quota is not capacity on the collection's filesystem.
    // Other platforms need their own same-volume read-only adapters.
    return measured == null
        ? (
            collectionBytes: null,
            availableBytes: null,
            source: DatabaseCheckCapacitySource.unknown,
          )
        : (
            collectionBytes: BigInt.from(measured.collectionBytes),
            availableBytes: BigInt.from(measured.availableBytes),
            source: DatabaseCheckCapacitySource.collectionVolume,
          );
  }

  Future<DatabaseCheckResult> _checkCoreDatabase(
    void Function(DatabaseCheckProgress progress) onProgress, {
    void Function(Object backend)? validateTarget,
  }) => collections.withCoreCollection((backend, _) async {
    validateTarget?.call(backend);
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
  Future<TextExportArtifact> exportDeck(
    DeckPickerExportDeckRequest request,
  ) async {
    final handler = exportDeckHandler;
    if (handler == null) {
      throw UnsupportedError('Deck export service is not configured.');
    }
    if (collections.coreOwnsCollection &&
        request.format == DeckPickerExportFormat.collection) {
      _coreUndoStatusEpoch++;
      _coreUndoGeneration++;
      _coreUndoStatus = collection_proto.UndoStatus();
      try {
        return await handler(request);
      } finally {
        // ExportCollectionPackage closes Core's collection. Refresh the undo
        // state after it is reopened. The generation was advanced before
        // starting the export so pending actions cannot replay stale IDs.
        await _refreshCoreUndoStatus();
      }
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
      await _setCoreCurrentDeck(id, name: deck.name, filtered: deck.filtered);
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
      await _setCoreCurrentDeck(id, name: deck.name, filtered: deck.filtered);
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
    final deck =
        !collections.coreOwnsCollection &&
            collections.isInitialized &&
            storage != null
        ? storage.decks.getDeck(storage.currentDeckId)
        : null;
    final defaultSearch = collections.coreOwnsCollection
        ? (_coreCurrentStudyDeckName == null || _coreCurrentStudyDeckFiltered
              ? ''
              : deckSearch(_coreCurrentStudyDeckName!))
        : deck == null || deck.kind is FilteredDeckKind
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
      _coreCurrentStudyDeckName = currentDeck.name;
      _coreCurrentStudyDeckFiltered = currentDeck.hasFiltered();
      // Deck tree rendering does not depend on the optional undo toolbar
      // status, so keep the picker available if that RPC is unavailable.
      await _refreshCoreUndoStatus();
      return collections.withCoreCollection((backend, _) {
        final services = _coreServices(backend);
        return Future.wait(
          tree.children.map((node) => _projectCore(node, '', services)),
        );
      });
    }
    final tree = await _storage.deckTreeForNow();
    return tree.children.map((node) => _project(node, '')).toList();
  }

  Future<DeckPickerDeck> _projectCore(
    DeckTreeNode node,
    String parentName,
    CoreCollectionServices services,
  ) async {
    final name = parentName.isEmpty ? node.name : '$parentName::${node.name}';
    final id = node.deckId;
    final hasBuried = (await services.searchCards(
      '${deckSearch(name)} is:buried',
    )).ids.isNotEmpty;
    final children = await Future.wait(
      node.children.map((child) => _projectCore(child, name, services)),
    );
    return DeckPickerDeck(
      id: id.toInt(),
      exactId: id,
      name: name,
      newCount: node.newCount,
      learningCount: node.learnCount,
      reviewCount: node.reviewCount,
      collapsed: node.collapsed,
      filtered: node.filtered,
      hasBuried: hasBuried,
      children: children,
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
        ? _setCoreCurrentDeck(id, name: deck.name, filtered: deck.filtered)
        : _storage.selectDeck(id);
  }

  Future<void> _setCoreCurrentDeck(
    Int64 id, {
    String? name,
    bool? filtered,
  }) async {
    final current = await collections.withCoreCollection((backend, _) async {
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );
      await services.setCurrentDeck(deck_proto.DeckId(did: id));
      if (name != null && filtered != null) return null;
      return services.getDeck(id);
    });
    _coreCurrentStudyDeckId = id;
    _coreCurrentStudyDeckName = name ?? current?.name;
    _coreCurrentStudyDeckFiltered = filtered ?? current?.hasFiltered() ?? false;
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
    if (collections.coreOwnsCollection) {
      final tree = await _coreFlows.deckTree();
      final node = _findCoreDeck(tree.children, Int64(deckId));
      if (node == null) throw StateError('deck not found: $deckId');
      await collections.withCoreCollection((backend, _) async {
        await _coreServices(backend).setDeckCollapsed(
          deck_proto.SetDeckCollapsedRequest(
            deckId: node.deckId,
            collapsed: !node.collapsed,
            scope: deck_proto.SetDeckCollapsedRequest_Scope.REVIEWER,
          ),
        );
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    final deck = _storage.decks.getDeck(Int64(deckId));
    if (deck == null) throw StateError('deck not found: $deckId');
    await _storage.setDeckCollapsed(
      deck.id,
      collapsed: !deck.common.studyCollapsed,
    );
  }

  DeckTreeNode? _findCoreDeck(Iterable<DeckTreeNode> nodes, Int64 id) {
    for (final node in nodes) {
      if (node.deckId == id) return node;
      final child = _findCoreDeck(node.children, id);
      if (child != null) return child;
    }
    return null;
  }

  @override
  Future<void> performAction(DeckPickerAction action, Int64 deckId) async {
    if (collections.coreOwnsCollection) {
      if (action == DeckPickerAction.rebuildFilteredDeck) {
        final result = await collections.withCoreCollection(
          (backend, _) => _coreServices(backend).rebuildFilteredDeck(deckId),
        );
        if (result.count > 0 ||
            result.changes.card ||
            result.changes.deck ||
            result.changes.studyQueues) {
          await _refreshCoreUndoStatus(mutation: true);
        }
        return;
      }
      if (action == DeckPickerAction.emptyFilteredDeck) {
        final result = await collections.withCoreCollection(
          (backend, _) => _coreServices(backend).emptyFilteredDeck(deckId),
        );
        if (result.card || result.note || result.deck || result.studyQueues) {
          await _refreshCoreUndoStatus(mutation: true);
        }
        return;
      }
      // NOT_IMPLEMENTED: Core supports only the explicitly routed filtered
      // deck maintenance actions above. Add a Core service route before
      // exposing another action to users.
      throw UnsupportedError(
        'Deck action ${action.name} is not implemented for Core.',
      );
    }
    if (action == DeckPickerAction.rebuildFilteredDeck) {
      final id = deckId;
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
      await _storage.emptyFilteredDeck(deckId);
      return;
    }
    // NOT_IMPLEMENTED: add an explicit SQLite implementation before exposing
    // this action; never return a placeholder success.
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
    if (collections.coreOwnsCollection) {
      final stored = await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).getDeck(id),
      );
      if (!stored.hasNormal()) throw StateError('normal deck required: $id');
      return DeckDescription(
        description: stored.normal.description,
        markdown: stored.normal.markdownDescription,
      );
    }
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
  }) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final stored = await services.getDeck(id);
        if (!stored.hasNormal()) throw StateError('normal deck required: $id');
        stored.normal
          ..description = description
          ..markdownDescription = markdownDescription;
        await services.updateDeck(stored);
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.updateDeckDescription(
      id,
      description: description,
      markdownDescription: markdownDescription,
    );
  }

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
  DeckPresetAssociationSource capturePresetAssociation(
    DeckPickerDeck deck, {
    required String? visibleProfileId,
  }) {
    final id = deck.exactId ?? Int64(deck.id);
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final core = collections.coreOwnsCollection;
    final storage = collections.storage;
    final backend = collections.coreBackend;
    final epoch = collections.sqliteViewEpoch;

    bool current() =>
        visibleProfileId != null &&
        visibleProfileId.isNotEmpty &&
        profile != null &&
        profile.value == visibleProfileId &&
        !deck.filtered &&
        collections.isInitialized &&
        collections.openProfileId == profile &&
        collections.isOpenFor(profile) &&
        collections.coreOwnsCollection == core &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        (core
            ? backend != null && identical(collections.coreBackend, backend)
            : storage != null &&
                  identical(collections.storage, storage) &&
                  collections.sqliteViewReady &&
                  !collections.sqliteViewTransitionPending &&
                  identical(collections.sqliteViewEpoch, epoch));

    void requireCurrent() {
      if (!current()) throw StateError('Preset association collection changed');
    }

    DeckPresetAssociation result(
      Int64 presetId,
      String name,
      List<({Int64 id, String name})> members,
    ) {
      requireCurrent();
      members.sort((left, right) {
        final byName = left.name.compareTo(right.name);
        return byName == 0 ? left.id.compareTo(right.id) : byName;
      });
      if (members.where((member) => member.id == id).length != 1 ||
          members.map((member) => member.id).toSet().length != members.length) {
        throw StateError('Invalid preset association membership');
      }
      return DeckPresetAssociation(
        presetId: presetId,
        presetName: name,
        selectedDeckId: id,
        decks: members,
      );
    }

    Future<DeckPresetAssociation> load() async {
      requireCurrent();
      if (core) {
        throw UnsupportedError('Preset membership unavailable for Anki Core');
      }
      final snapshot = await collections.withCapturedSqliteCollection(
        profile!,
        storage!,
        (owner) async {
          requireCurrent();
          final selected = owner.decks.getDeck(id);
          final configId = selected?.configId;
          if (configId == null) throw StateError('Normal deck required');
          final config = owner.deckConfigs.getDeckConfig(configId);
          if (config == null) throw StateError('Preset not found');
          return result(configId, config.name, [
            for (final candidate in owner.decks.getAllDecksInNameOrder())
              if (candidate.configId == configId)
                (
                  id: candidate.id,
                  name: candidate.name.replaceAll('\x1f', '::'),
                ),
          ]);
        },
      );
      requireCurrent();
      return snapshot;
    }

    return DeckPresetAssociationSource(
      isCurrent: current,
      load: load,
      available: !core,
      changes: core
          ? const Stream<Object>.empty()
          : collections.sqliteViewChanges,
    );
  }

  @override
  Future<DeckOptionsValues> loadDeckOptions(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    late final DeckConfig config;
    late final deck_proto.Deck_Normal normal;
    late final int today;
    late final bool fsrsEnabled;
    late final bool newCardsIgnoreReviewLimit;
    late final bool applyAllParentLimits;
    late final String cardStateCustomizer;
    late final bool fsrsLegacyEvaluateEnabled;
    deck_config_proto.DeckConfigsForUpdate_CurrentDeck_Limits? coreLimits;
    if (collections.coreOwnsCollection) {
      _coreDeckOptionsDeckId = id;
      final values = await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final stored = await services.getDeck(id);
        if (!stored.hasNormal()) throw StateError('normal deck required: $id');
        final coreConfigId = stored.normal.configId;
        final response = await services.getDeckConfig(coreConfigId);
        final configForUpdate = await services.getDeckConfigsForUpdate(id);
        final timing = await services.schedulerTimingToday();
        return (
          DeckConfig.fromProto(response),
          stored.normal,
          timing.daysElapsed,
          configForUpdate.fsrs,
          configForUpdate.newCardsIgnoreReviewLimit,
          configForUpdate.applyAllParentLimits,
          configForUpdate.cardStateCustomizer,
          configForUpdate.fsrsLegacyEvaluate,
          configForUpdate.fsrsHealthCheck,
          configForUpdate.currentDeck.limits,
        );
      });
      config = values.$1;
      normal = values.$2;
      today = values.$3;
      _coreCurrentCollectionDay = today;
      fsrsEnabled = values.$4;
      newCardsIgnoreReviewLimit = values.$5;
      applyAllParentLimits = values.$6;
      cardStateCustomizer = values.$7;
      fsrsLegacyEvaluateEnabled = values.$8;
      _coreFsrsHealthCheck = values.$9;
      coreLimits = values.$10;
    } else {
      final stored = _storage.decks.getDeck(id);
      if (stored == null) throw StateError('deck not found: $id');
      final sqliteConfigId = stored.configId;
      if (sqliteConfigId == null) throw StateError('normal deck required: $id');
      final sqliteConfig = _storage.deckConfigs.getDeckConfig(sqliteConfigId);
      if (sqliteConfig == null) {
        throw StateError('missing deck configuration: $sqliteConfigId');
      }
      config = sqliteConfig;
      normal = (stored.kind as NormalDeckKind).value;
      today = currentCollectionDay;
      fsrsEnabled = _storage.readCollectionConfig('fsrs') == true;
      newCardsIgnoreReviewLimit =
          _storage.readCollectionConfig('newCardsIgnoreReviewLimit') == true;
      applyAllParentLimits =
          _storage.readCollectionConfig('applyAllParentLimits') == true;
      cardStateCustomizer = _storage.readCardStateCustomizer();
      fsrsLegacyEvaluateEnabled =
          _storage.readCollectionConfig('fsrsLegacyEvaluate') == true;
    }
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
      presetId: config.id,
      newPerDay: config.inner.newPerDay,
      reviewsPerDay: config.inner.reviewsPerDay,
      newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
      applyAllParentLimits: applyAllParentLimits,
      deckDailyLimitOverrides: DeckDailyLimitOverrides(
        newLimit: normal.hasNewLimit() ? normal.newLimit : null,
        reviewLimit: normal.hasReviewLimit() ? normal.reviewLimit : null,
        newLimitToday: coreLimits == null
            ? activeTodayLimit(normal.hasNewLimitToday(), normal.newLimitToday)
            : coreLimits.newTodayActive
            ? coreLimits.newToday
            : null,
        reviewLimitToday: coreLimits == null
            ? activeTodayLimit(
                normal.hasReviewLimitToday(),
                normal.reviewLimitToday,
              )
            : coreLimits.reviewTodayActive
            ? coreLimits.reviewToday
            : null,
        collectionDay: today,
      ),
      fsrsParameters: config.fsrsParams,
      fsrsParamSearch: config.inner.paramSearch,
      ignoreRevlogsBeforeDate: config.inner.ignoreRevlogsBeforeDate,
      cardStateCustomizer: cardStateCustomizer,
      fsrsParamSearchPlaceholder: 'preset:"$escapedPresetName" -is:suspended',
      fsrsLegacyEvaluateEnabled: fsrsLegacyEvaluateEnabled,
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
        newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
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
    if (collections.coreOwnsCollection) {
      final response = await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).getIgnoredBeforeCount(
          deck_config_proto.GetIgnoredBeforeCountRequest(
            ignoreRevlogsBeforeDate: date,
            search: search,
          ),
        ),
      );
      return IgnoredBeforeCount(
        included: BigInt.from(response.included.toInt()),
        total: BigInt.from(response.total.toInt()),
      );
    }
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
    if (collections.coreOwnsCollection) {
      if (deck.filtered) {
        throw StateError('legacy FSRS evaluation requires a normal deck');
      }
      if (shouldAbort()) throw StateError('FSRS evaluation was cancelled.');
      final result = await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final stored = await services.getDeck(id);
        if (!stored.hasNormal()) {
          throw StateError('legacy FSRS evaluation requires a normal deck');
        }
        final config = await services.getDeckConfig(stored.normal.configId);
        final query = search.trim().isEmpty
            ? 'preset:"${config.name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}" -is:suspended'
            : search;
        final ignoreBefore = config.hasConfig()
            ? config.config.ignoreRevlogsBeforeDate
            : '';
        final ignoreBeforeMs = _fsrsIgnoreRevlogsBefore(ignoreBefore);
        final metrics = await services.evaluateFsrsParametersLegacy(
          scheduler.EvaluateParamsLegacyRequest(
            params: checkAndFillFsrsSimulationParameters(parameters),
            search: query,
            ignoreRevlogsBeforeMs: ignoreBeforeMs,
          ),
        );
        final count = await services.getIgnoredBeforeCount(
          deck_config_proto.GetIgnoredBeforeCountRequest(
            ignoreRevlogsBeforeDate: ignoreBefore,
            search: query,
          ),
        );
        return (metrics, count.total.toInt());
      });
      if (shouldAbort()) throw StateError('FSRS evaluation was cancelled.');
      onProgress(
        FsrsTrainingProgress(
          splits: [
            FsrsTrainingSplitProgress(
              epoch: 1,
              epochTotal: 1,
              itemsProcessed: result.$2,
              itemsTotal: result.$2,
            ),
          ],
          finished: true,
          reviews: result.$2,
        ),
      );
      return FsrsLegacyCollectionEvaluationResult(
        metrics: FsrsLegacyEvaluationMetrics(
          logLoss: result.$1.logLoss,
          rmseBins: result.$1.rmseBins,
        ),
        reviewCount: result.$2,
      );
    }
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
    if (collections.coreOwnsCollection) {
      return collections.withCoreCollection(
        (backend, _) => _coreServices(backend).simulateFsrsReview(request),
      );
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
    if (collections.coreOwnsCollection) {
      return collections.withCoreCollection(
        (backend, _) => _coreServices(backend).simulateFsrsWorkload(request),
      );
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
    if (collections.coreOwnsCollection) {
      return collections.withCoreCollection((backend, _) async {
        if (shouldAbort?.call() == true) {
          throw StateError('FSRS retention computation was cancelled.');
        }
        final result = await _coreServices(backend)
            .computeOptimalRetention(request);
        if (shouldAbort?.call() == true) {
          throw StateError('FSRS retention computation was cancelled.');
        }
        return result.optimalRetention;
      });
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
    if (collections.coreOwnsCollection) return true;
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
    if (collections.coreOwnsCollection) return true;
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
  bool get fsrsHealthCheckEnabled => collections.coreOwnsCollection
      ? (_coreFsrsHealthCheck ?? true)
      : _storage.readCollectionConfig('fsrsHealthCheck') != false;

  @override
  Future<void> saveFsrsHealthCheckEnabled(bool enabled) async {
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final deckId =
            _coreDeckOptionsDeckId ??
            _coreCurrentStudyDeckId ??
            (await services.getCurrentDeck()).id;
        final state = await services.getDeckConfigsForUpdate(deckId);
        final storedDeck = await services.getDeck(deckId);
        if (!storedDeck.hasNormal()) {
          throw StateError('FSRS health check requires a normal deck');
        }
        final config = await services.getDeckConfig(storedDeck.normal.configId);
        await services.updateDeckConfigs(
          deck_config_proto.UpdateDeckConfigsRequest(
            targetDeckId: deckId,
            configs: [config],
            mode: deck_config_proto
                .UpdateDeckConfigsMode
                .UPDATE_DECK_CONFIGS_MODE_NORMAL,
            cardStateCustomizer: state.cardStateCustomizer,
            fsrs: state.fsrs,
            fsrsHealthCheck: enabled,
            applyAllParentLimits: state.applyAllParentLimits,
            newCardsIgnoreReviewLimit: state.newCardsIgnoreReviewLimit,
            limits: state.currentDeck.limits,
          ),
        );
      });
      _coreFsrsHealthCheck = enabled;
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.writeCollectionConfig('fsrsHealthCheck', enabled);
  }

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
    if (collections.coreOwnsCollection) {
      return collections.withCoreCollection((backend, _) async {
        if (shouldAbort()) throw StateError('FSRS computation was cancelled.');
        final services = _coreServices(backend);
        final stored = await services.getDeck(deck.exactId!);
        if (!stored.hasNormal()) {
          throw StateError(
            'Current-preset FSRS computation requires a normal deck.',
          );
        }
        final config = await services.getDeckConfig(stored.normal.configId);
        final inner = config.hasConfig()
            ? config.config
            : deck_config_proto.DeckConfig_Config();
        final search =
            'preset:"${config.name.replaceAll(r'\', r'\\').replaceAll('"', r'\"')}" -is:suspended';
        final response = await services.computeFsrsParameters(
          scheduler.ComputeFsrsParamsRequest(
            search: search,
            currentParams: DeckConfig.fromProto(config).fsrsParams,
            ignoreRevlogsBeforeMs: _fsrsIgnoreRevlogsBefore(
              inner.ignoreRevlogsBeforeDate,
            ),
            numOfRelearningSteps: inner.relearnSteps.length,
            healthCheck: currentPresetFsrsHealthCheckEnabled,
          ),
        );
        if (shouldAbort()) throw StateError('FSRS computation was cancelled.');
        final reviewCount = (await services.getIgnoredBeforeCount(
          deck_config_proto.GetIgnoredBeforeCountRequest(
            ignoreRevlogsBeforeDate: inner.ignoreRevlogsBeforeDate,
            search: search,
          ),
        )).total.toInt();
        final progress = FsrsTrainingProgress(
          splits: [
            FsrsTrainingSplitProgress(
              epoch: 1,
              epochTotal: 1,
              itemsProcessed: response.fsrsItems,
              itemsTotal: response.fsrsItems,
            ),
          ],
          finished: true,
          reviews: reviewCount,
        );
        onProgress(progress);
        return FsrsCurrentPresetParametersResult(
          parameters: response.params,
          fsrsItems: response.fsrsItems,
          healthCheckPassed: response.hasHealthCheckPassed()
              ? response.healthCheckPassed
              : null,
          progress: progress,
        );
      });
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
    if (collections.coreOwnsCollection) {
      final result = await computeCurrentPresetFsrsParametersForDeck(
        deck,
        onProgress: onProgress,
        shouldAbort: shouldAbort,
      );
      if (shouldAbort()) throw StateError('FSRS optimization was cancelled.');
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final stored = await services.getDeck(deck.exactId!);
        final config = await services.getDeckConfig(stored.normal.configId);
        if (!config.hasConfig()) {
          config.config = deck_config_proto.DeckConfig_Config();
        }
        config.config.fsrsParams4.clear();
        config.config.fsrsParams5.clear();
        config.config.fsrsParams6
          ..clear()
          ..addAll(result.parameters);
        final state = await services.getDeckConfigsForUpdate(deck.exactId!);
        await services.updateDeckConfigs(
          deck_config_proto.UpdateDeckConfigsRequest(
            targetDeckId: deck.exactId!,
            configs: [config],
            mode: deck_config_proto
                .UpdateDeckConfigsMode
                .UPDATE_DECK_CONFIGS_MODE_NORMAL,
            cardStateCustomizer: state.cardStateCustomizer,
            fsrs: state.fsrs,
            fsrsHealthCheck: state.fsrsHealthCheck,
            newCardsIgnoreReviewLimit: state.newCardsIgnoreReviewLimit,
            applyAllParentLimits: state.applyAllParentLimits,
            limits: state.currentDeck.limits,
          ),
        );
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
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
    if (collections.coreOwnsCollection) {
      await saveDeckOptions(
        deck,
        newPerDay: newPerDay,
        reviewsPerDay: reviewsPerDay,
        autoAdvance: autoAdvance,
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
      );
      await optimizeFsrsParametersForDeck(
        deck,
        onProgress: onProgress,
        shouldAbort: shouldAbort,
      );
      return;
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
  }) async {
    if (collections.coreOwnsCollection) {
      final id = deck.exactId ?? Int64(deck.id);
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final storedDeck = await services.getDeck(id);
        if (!storedDeck.hasNormal()) {
          throw StateError('normal deck required: $id');
        }
        final configId = storedDeck.normal.configId;
        final config = await services.getDeckConfig(configId);
        if (!config.hasConfig()) {
          config.config = deck_config_proto.DeckConfig_Config();
        }
        final inner = config.config;
        final update = await services.getDeckConfigsForUpdate(id);
        inner
          ..newPerDay = newPerDay
          ..reviewsPerDay = reviewsPerDay
          ..questionAction =
              deck_config_proto.DeckConfig_Config_QuestionAction.valueOf(
                autoAdvance.questionAction.code,
              ) ??
              (throw ArgumentError('unsupported question action'))
          ..answerAction =
              deck_config_proto.DeckConfig_Config_AnswerAction.valueOf(
                autoAdvance.answerAction.code,
              ) ??
              (throw ArgumentError('unsupported answer action'))
          ..secondsToShowQuestion = autoAdvance.secondsToShowQuestion
          ..secondsToShowAnswer = autoAdvance.secondsToShowAnswer
          ..waitForAudio = autoAdvance.waitForAudio;
        if (fsrsParameters != null) {
          inner.fsrsParams4.clear();
          inner.fsrsParams5.clear();
          inner.fsrsParams6.clear();
          switch (fsrsParameters.length) {
            case 17:
              inner.fsrsParams4.addAll(fsrsParameters);
            case 19:
              inner.fsrsParams5.addAll(fsrsParameters);
            case 21:
              inner.fsrsParams6.addAll(fsrsParameters);
            default:
              throw ArgumentError.value(fsrsParameters, 'fsrsParameters');
          }
        }
        if (fsrsParamSearch != null) inner.paramSearch = fsrsParamSearch;
        if (ignoreRevlogsBeforeDate != null) {
          _fsrsIgnoreRevlogsBefore(ignoreRevlogsBeforeDate);
          inner.ignoreRevlogsBeforeDate = ignoreRevlogsBeforeDate;
        }
        if (desiredRetention != null) inner.desiredRetention = desiredRetention;
        if (historicalRetention != null) {
          inner.historicalRetention = historicalRetention;
        }
        if (easyDaysPercentages != null) {
          if (easyDaysPercentages.length != 7 ||
              easyDaysPercentages.any(
                (value) => !value.isFinite || value < 0 || value > 1,
              )) {
            throw ArgumentError.value(
              easyDaysPercentages,
              'easyDaysPercentages',
            );
          }
          inner.easyDaysPercentages
            ..clear()
            ..addAll(easyDaysPercentages);
        }
        if (learnSteps != null) {
          inner.learnSteps
            ..clear()
            ..addAll(learnSteps);
        }
        if (relearnSteps != null) {
          inner.relearnSteps
            ..clear()
            ..addAll(relearnSteps);
        }
        if (newCardInsertOrder != null) {
          final value = deck_config_proto
              .DeckConfig_Config_NewCardInsertOrder.valueOf(newCardInsertOrder);
          if (value == null) throw ArgumentError.value(newCardInsertOrder);
          inner.newCardInsertOrder = value;
        }
        if (newCardGatherPriority != null) {
          final value =
              deck_config_proto.DeckConfig_Config_NewCardGatherPriority.valueOf(
                newCardGatherPriority,
              );
          if (value == null) throw ArgumentError.value(newCardGatherPriority);
          inner.newCardGatherPriority = value;
        }
        if (newCardSortOrder != null) {
          final value = deck_config_proto
              .DeckConfig_Config_NewCardSortOrder.valueOf(newCardSortOrder);
          if (value == null) throw ArgumentError.value(newCardSortOrder);
          inner.newCardSortOrder = value;
        }
        if (newMix != null) {
          final value = deck_config_proto.DeckConfig_Config_ReviewMix.valueOf(
            newMix,
          );
          if (value == null) throw ArgumentError.value(newMix);
          inner.newMix = value;
        }
        if (interdayLearningMix != null) {
          final value = deck_config_proto.DeckConfig_Config_ReviewMix.valueOf(
            interdayLearningMix,
          );
          if (value == null) throw ArgumentError.value(interdayLearningMix);
          inner.interdayLearningMix = value;
        }
        if (reviewOrder != null) {
          final value = deck_config_proto
              .DeckConfig_Config_ReviewCardOrder.valueOf(reviewOrder);
          if (value == null) throw ArgumentError.value(reviewOrder);
          inner.reviewOrder = value;
        }
        if (graduatingIntervalGood != null) {
          inner.graduatingIntervalGood = graduatingIntervalGood;
        }
        if (graduatingIntervalEasy != null) {
          inner.graduatingIntervalEasy = graduatingIntervalEasy;
        }
        if (maximumReviewInterval != null) {
          inner.maximumReviewInterval = maximumReviewInterval;
        }
        if (initialEase != null) inner.initialEase = initialEase;
        if (easyMultiplier != null) inner.easyMultiplier = easyMultiplier;
        if (intervalMultiplier != null) {
          inner.intervalMultiplier = intervalMultiplier;
        }
        if (hardMultiplier != null) inner.hardMultiplier = hardMultiplier;
        if (lapseMultiplier != null) inner.lapseMultiplier = lapseMultiplier;
        if (buryNew != null) inner.buryNew = buryNew;
        if (buryReviews != null) inner.buryReviews = buryReviews;
        if (buryInterdayLearning != null) {
          inner.buryInterdayLearning = buryInterdayLearning;
        }
        if (disableAutoplay != null) inner.disableAutoplay = disableAutoplay;
        if (skipQuestionWhenReplayingAnswer != null) {
          inner.skipQuestionWhenReplayingAnswer =
              skipQuestionWhenReplayingAnswer;
        }
        if (autoAdvance.timerOptions case final timer?) {
          inner
            ..capAnswerTimeToSecs = timer.capAnswerTimeToSecs
            ..showTimer = timer.showTimer
            ..stopTimerOnAnswer = timer.stopTimerOnAnswer;
        }
        if (minimumLapseInterval != null) {
          inner.minimumLapseInterval = minimumLapseInterval;
        }
        if (leechThreshold != null) inner.leechThreshold = leechThreshold;
        if (leechAction != null) inner.leechAction = leechAction;
        final overrides = autoAdvance.deckDailyLimitOverrides;
        final currentLimits = update.currentDeck.limits;
        final limits =
            deck_config_proto.DeckConfigsForUpdate_CurrentDeck_Limits(
              review: overrides == null
                  ? currentLimits.review
                  : overrides.reviewLimit,
              new_2: overrides == null
                  ? currentLimits.new_2
                  : overrides.newLimit,
              reviewToday: overrides == null
                  ? currentLimits.reviewToday
                  : overrides.reviewLimitToday,
              newToday: overrides == null
                  ? currentLimits.newToday
                  : overrides.newLimitToday,
              reviewTodayActive: overrides != null
                  ? overrides.reviewLimitToday != null
                  : currentLimits.reviewTodayActive,
              newTodayActive: overrides != null
                  ? overrides.newLimitToday != null
                  : currentLimits.newTodayActive,
              desiredRetention: updateDeckDesiredRetention
                  ? deckDesiredRetention
                  : (storedDeck.normal.hasDesiredRetention()
                        ? storedDeck.normal.desiredRetention
                        : null),
            );
        await services.updateDeckConfigs(
          deck_config_proto.UpdateDeckConfigsRequest(
            targetDeckId: id,
            configs: [config],
            mode: deck_config_proto
                .UpdateDeckConfigsMode
                .UPDATE_DECK_CONFIGS_MODE_NORMAL,
            cardStateCustomizer:
                cardStateCustomizer ?? update.cardStateCustomizer,
            limits: limits,
            newCardsIgnoreReviewLimit:
                newCardsIgnoreReviewLimit ?? update.newCardsIgnoreReviewLimit,
            fsrs: fsrsEnabled ?? update.fsrs,
            applyAllParentLimits:
                applyAllParentLimits ?? update.applyAllParentLimits,
            fsrsReschedule: fsrsReschedule,
            fsrsHealthCheck: update.fsrsHealthCheck,
          ),
        );
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.updateDeckOptions(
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
  Stream<Object> get undoHistoryStatusOwnerChanges =>
      collections.coreOwnsCollection
      ? collections.coreAdvisoryChanges
      : collections.sqliteViewChanges;

  @override
  Object get undoHistoryStatusOwnerEpoch => collections.coreOwnsCollection
      ? collections.coreAdvisoryEpoch
      : collections.sqliteViewEpoch;

  @override
  bool get undoHistoryStatusUsesAsyncRead => collections.coreOwnsCollection;

  @override
  bool undoHistoryStatusOwnerReadyFor(String? visibleProfileId) =>
      visibleProfileId != null &&
      collections.openProfileId?.value == visibleProfileId &&
      (collections.coreOwnsCollection
          ? collections.coreAdvisoryReady
          : collections.sqliteViewReady &&
                !collections.sqliteViewTransitionPending);

  @override
  DeckPickerUndoHistorySnapshot? Function()? captureUndoHistoryStatus(
    String? visibleProfileId,
  ) => _captureSqliteUndoHistory(visibleProfileId)?.read;

  ({bool Function() isCurrent, DeckPickerUndoHistorySnapshot? Function() read})?
  _captureSqliteUndoHistory(String? visibleProfileId) {
    final owner = collections.storage;
    final profile = collections.openProfileId;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    if (collections.coreOwnsCollection ||
        !collections.sqliteViewReady ||
        collections.sqliteViewTransitionPending ||
        owner == null ||
        profile == null ||
        visibleProfileId != profile.toString()) {
      return null;
    }

    bool isCurrent() =>
        collections.sqliteViewReady &&
        !collections.sqliteViewTransitionPending &&
        collections.openProfileId == profile &&
        identical(collections.storage, owner) &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.sqliteViewEpoch, epoch);
    DeckPickerUndoHistorySnapshot? read() {
      if (!isCurrent()) return null;
      final snapshot = DeckPickerUndoHistorySnapshot(
        canUndo: owner.canUndoCollectionOperation,
        canRedo: owner.canRedoCollectionOperation,
        undoLabel: owner.collectionUndoLabel,
        redoLabel: owner.collectionRedoLabel,
        undoIsCustom: owner.collectionUndoIsCustom,
        redoIsCustom: owner.collectionRedoIsCustom,
        generation: owner.collectionUndoGeneration,
      );
      return isCurrent() ? snapshot : null;
    }

    // Do not enqueue observation of an in-memory status on the collection
    // lifecycle queue. Its admission epoch, pending flag and exact handle
    // fence capture and every later synchronous read, with no await between
    // the freshness check and access to that handle.
    return isCurrent() ? (isCurrent: isCurrent, read: read) : null;
  }

  @override
  DeckPickerUndoHistoryLease? captureUndoHistoryView(String? visibleProfileId) {
    if (!collections.coreOwnsCollection) {
      final lease = _captureSqliteUndoHistory(visibleProfileId);
      if (lease == null) return null;
      return DeckPickerUndoHistoryLease(
        isCurrent: lease.isCurrent,
        read: (stillCurrent) => stillCurrent() ? lease.read() : null,
        readSync: lease.read,
      );
    }
    final profile = collections.openProfileId;
    final backend = collections.coreBackend;
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.coreAdvisoryEpoch;
    bool current() =>
        profile != null &&
        visibleProfileId == profile.value &&
        backend != null &&
        collections.openProfileId == profile &&
        collections.isOpenFor(profile) &&
        identical(collections.coreBackend, backend) &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.coreAdvisoryEpoch, epoch) &&
        collections.coreAdvisoryReady;
    if (!current()) return null;

    Future<DeckPickerUndoHistorySnapshot?> read(
      bool Function() stillCurrent,
    ) async {
      bool admitted() => current() && stillCurrent();
      try {
        if (!admitted()) return null;
        final expectedPath = await collections.currentCoreCollectionLocation();
        if (!admitted()) return null;
        final snapshot = await collections.withCoreCollection((actual, path) async {
          // The runtime awaits its collection path before calling us. A
          // request captured for the old handle/path must not even dispatch
          // GetUndoStatus to a successor, including same-profile reopen.
          if (!admitted() ||
              !identical(actual, backend) ||
              path != expectedPath) {
            return null;
          }
          final status = await _coreServices(actual).getUndoStatus();
          if (!admitted()) return null;
          return DeckPickerUndoHistorySnapshot(
            canUndo: status.undo.isNotEmpty,
            canRedo: status.redo.isNotEmpty,
            undoLabel: status.undo.isEmpty ? null : status.undo,
            redoLabel: status.redo.isEmpty ? null : status.redo,
            undoIsCustom: false,
            redoIsCustom: false,
            generation: status.lastStep,
            labelsAlreadyLocalized: true,
          );
        }, exclusive: true);
        return admitted() ? snapshot : null;
      } on Object {
        // A failure is not an empty undo stack. Do not fall back to the
        // contextual operation cache, which may contain a synthetic label.
        return null;
      }
    }

    return DeckPickerUndoHistoryLease(isCurrent: current, read: read);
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
    if (!collections.coreOwnsCollection) {
      await _storage.undoLastCollectionOperation();
      return;
    }
    final epoch = _coreUndoStatusEpoch;
    final result = await collections.withCoreCollection(
      (backend, _) => _coreServices(backend).undoCollection(),
    );
    if (epoch != _coreUndoStatusEpoch) return;
    _coreUndoStatus = result.newStatus;
    _coreUndoGeneration++;
  }

  @override
  Future<void> redoLastCollectionOperation() async {
    if (!collections.coreOwnsCollection) {
      await _storage.redoLastCollectionOperation();
      return;
    }
    final epoch = _coreUndoStatusEpoch;
    final result = await collections.withCoreCollection(
      (backend, _) => _coreServices(backend).redoCollection(),
    );
    if (epoch != _coreUndoStatusEpoch) return;
    _coreUndoStatus = result.newStatus;
    _coreUndoGeneration++;
  }

  @override
  bool Function() captureDeckDeletionTarget(String? visibleProfileId) {
    final profile = collections.openProfileId;
    final owner = collections.coreBackend ?? collections.storage;
    return () =>
        profile != null &&
        (visibleProfileId == null || profile.toString() == visibleProfileId) &&
        owner != null &&
        collections.openProfileId == profile &&
        identical(collections.coreBackend ?? collections.storage, owner);
  }

  @override
  Future<ConfirmedDeckDeletion> prepareDeckDeletion(
    DeckPickerDeck deck,
    Set<Int64> expectedDeckIds,
  ) async {
    final id = deck.exactId ?? Int64(deck.id);
    final expected = Set<Int64>.unmodifiable(expectedDeckIds);
    final profile = collections.openProfileId;
    if (profile == null || !expected.contains(id)) {
      throw StateError('No active collection or invalid deletion scope.');
    }

    void checkIds(Iterable<Int64> actual) {
      final current = actual.toSet();
      if (current.length != expected.length || !current.containsAll(expected)) {
        throw StateError('The deck changed before deletion.');
      }
    }

    if (collections.coreOwnsCollection) {
      final owner = collections.coreBackend;
      if (owner == null) throw StateError('The active collection changed.');

      Future<void> validate(
        CoreBackendTransport backend,
        CoreCollectionServices services,
      ) async {
        if (!identical(backend, owner) ||
            collections.openProfileId != profile) {
          throw StateError('The active collection changed.');
        }
        final root = await services.getDeck(id);
        if (root.name.replaceAll('\x1f', '::') != deck.name ||
            root.hasFiltered() != deck.filtered) {
          throw StateError('The deck changed before deletion.');
        }
        final tree = await services.deckTree(
          deck_proto.DeckTreeRequest(
            now: Int64(DateTime.now().millisecondsSinceEpoch ~/ 1000),
          ),
        );
        DeckTreeNode? find(DeckTreeNode node) {
          if (node.deckId == id) return node;
          for (final child in node.children) {
            final match = find(child);
            if (match != null) return match;
          }
          return null;
        }

        Iterable<Int64> ids(DeckTreeNode node) sync* {
          yield node.deckId;
          for (final child in node.children) {
            yield* ids(child);
          }
        }

        final subtree = find(tree);
        if (subtree == null) {
          throw StateError('The deck changed before deletion.');
        }
        checkIds(ids(subtree));
      }

      await collections.withCoreCollection((backend, _) async {
        await validate(backend, _coreServices(backend));
      }, exclusive: true);
      return (defaultDeckName) async {
        final result = await collections.withCoreCollection((backend, _) async {
          final services = _coreServices(backend);
          // The active profile and complete subtree must still match consent.
          // No other app Core call may interleave between validate and remove.
          await validate(backend, services);
          return services.removeDecks([id]);
        }, exclusive: true);
        if (identical(collections.coreBackend, owner) &&
            collections.openProfileId == profile &&
            (result.count > 0 || result.changes.deck || result.changes.card)) {
          await _refreshCoreUndoStatus(mutation: true);
        }
        return DeckPickerDeletionResult(
          deckName: deck.name,
          cardsDeleted: result.count,
          collectionUndoGeneration: _coreUndoGeneration,
        );
      };
    }

    final storage = _storage;
    final root = storage.decks.getDeck(id);
    if (root == null ||
        root.name.replaceAll('\x1f', '::') != deck.name ||
        (root.kind is FilteredDeckKind) != deck.filtered) {
      throw StateError('The deck changed before deletion.');
    }
    checkIds(storage.decks.deckWithChildren(id).map((deck) => deck.id));
    return (defaultDeckName) async {
      final result = await collections.withCapturedSqliteCollection(
        profile,
        storage,
        (owner) => owner.removeDeckAndChildren(
          id,
          defaultDeckName: defaultDeckName,
          expectedDeckIds: expected,
          expectedDeckName: deck.name,
          expectedFiltered: deck.filtered,
        ),
      );
      return DeckPickerDeletionResult(
        deckName: result.deckName,
        cardsDeleted: result.cardsDeleted,
        collectionUndoGeneration: result.collectionUndoGeneration,
        persistenceWarning: result.persistenceWarning,
      );
    };
  }

  @override
  Future<DeckPickerDeletionResult> deleteDeck(
    DeckPickerDeck deck, {
    required String defaultDeckName,
  }) async {
    if (collections.coreOwnsCollection) {
      final deckId = deck.exactId ?? Int64(deck.id);
      final result = await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).removeDecks([deckId]),
      );
      if (result.count > 0 || result.changes.deck || result.changes.card) {
        await _refreshCoreUndoStatus(mutation: true);
      }
      return DeckPickerDeletionResult(
        deckName: deck.name,
        cardsDeleted: result.count,
        collectionUndoGeneration: _coreUndoGeneration,
      );
    }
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
    if (collections.coreOwnsCollection) {
      final deckId = deck.exactId ?? Int64(deck.id);
      final unburied = await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final matching = await services.searchCards(
          '${deckSearch(deck.name)} is:buried',
        );
        await services.unburyDeck(deckId);
        return matching.ids.length;
      });
      if (unburied > 0) await _refreshCoreUndoStatus(mutation: true);
      return DeckPickerUnburyResult(
        deckName: deck.name,
        cardsUnburied: unburied,
        collectionUndoGeneration: _coreUndoGeneration,
      );
    }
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
    await performAction(
      DeckPickerAction.emptyFilteredDeck,
      deck.exactId ?? Int64(deck.id),
    );
  }

  @override
  Future<void> rebuildFilteredDeck(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      await performAction(DeckPickerAction.rebuildFilteredDeck, id);
      return;
    }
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
    if (collections.coreOwnsCollection) return true;
    final storage = _storage;
    final normalized = normalizeDeckName(name).replaceAll('::', '\x1f');
    final existingId = storage.decks.getDeckId(normalized);
    final deckId = deck.exactId ?? Int64(deck.id);
    return existingId == null || existingId == deckId;
  }

  @override
  Future<void> renameDeck(DeckPickerDeck deck, String name) async {
    final deckId = deck.exactId ?? Int64(deck.id);
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection(
        (backend, _) => _coreServices(backend).renameDeck(deckId, name),
      );
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.renameDeck(deckId, name);
  }

  @override
  bool isSubdeckNameAvailable(DeckPickerDeck parent, String name) {
    if (name.isEmpty || name.replaceAll('"', '').isEmpty) return false;
    if (collections.coreOwnsCollection) return true;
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
    if (collections.coreOwnsCollection) {
      final fullName = normalizeDeckName('${parent.name}::$name');
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final deck = await services.newDeck();
        deck.name = fullName;
        await services.addDeck(deck);
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.createSubdeck(parent.exactId ?? Int64(parent.id), name);
  }

  @override
  Future<void> createDeck(String name) async {
    if (name.trim().isEmpty) throw ArgumentError.value(name, 'name');
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection((backend, _) async {
        final services = _coreServices(backend);
        final deck = await services.newDeck();
        deck.name = normalizeDeckName(name);
        await services.addDeck(deck);
      });
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.getOrCreateNormalDeckUndoable(name);
  }

  @override
  Future<void> createSharedDeck() => Future.error(
    UnsupportedError('Shared deck downloads are not implemented yet.'),
  );

  @override
  Future<
    ({
      FilteredDeckOptions options,
      Future<void> Function(FilteredDeckRequest) save,
    })
  >
  editFilteredDeck(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    final owner = collections.coreBackend ?? collections.storage;
    Future<deck_proto.Deck_Filtered> load() async {
      if (owner == null ||
          !identical(owner, collections.coreBackend ?? collections.storage)) {
        throw StateError('Profile changed');
      }
      if (collections.coreOwnsCollection) {
        final current = await collections.withCoreCollection(
          (backend, _) => _coreServices(backend).getDeck(id),
        );
        if (!current.hasFiltered() ||
            current.name.replaceAll('\x1f', '::') != deck.name) {
          throw StateError('Filtered deck changed');
        }
        return current.filtered.deepCopy();
      }
      final current = _storage.decks.getDeck(id);
      if (current == null ||
          current.name.replaceAll('\x1f', '::') != deck.name ||
          current.kind is! FilteredDeckKind) {
        throw StateError('Filtered deck changed');
      }
      return (current.kind as FilteredDeckKind).value.deepCopy();
    }

    final config = await load();
    final terms = config.searchTerms;
    if (terms.isEmpty ||
        terms.length > 2 ||
        terms.any(
          (term) =>
              term.unknownFields.hasField(3) ||
              !filteredDeckOrderOptions.any(
                (o) => o.orderNumber == term.order.value,
              ),
        )) {
      throw UnsupportedError('Unsupported filtered deck search terms');
    }
    SearchTermState term(int i) => SearchTermState(
      search: terms[i].search,
      limit: terms[i].limit.toString(),
      index: terms[i].order.value,
    );
    return (
      options: FilteredDeckOptions(
        name: deck.name,
        title: deck.name,
        filter1State: term(0),
        filter2State: terms.length > 1 ? term(1) : const SearchTermState(),
        isSecondFilterEnabled: terms.length > 1,
        shouldReschedule: config.reschedule,
        delayAgain: config.previewAgainSecs.toString(),
        delayHard: config.previewHardSecs.toString(),
        delayGood: config.previewGoodSecs.toString(),
      ),
      save: (FilteredDeckRequest request) async {
        if ((await load()) != config) {
          throw StateError('Filtered deck settings changed');
        }
        await _saveFilteredDeck(request, id, config);
      },
    );
  }

  @override
  Future<void> buildFilteredDeck(FilteredDeckRequest request) =>
      _saveFilteredDeck(request, Int64.ZERO, null);

  Future<void> _saveFilteredDeck(
    FilteredDeckRequest request,
    Int64 id,
    deck_proto.Deck_Filtered? original,
  ) async {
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
    final config = original?.deepCopy() ?? deck_proto.Deck_Filtered();
    config.reschedule = request.shouldReschedule;
    for (var i = 0; i < terms.length; i++) {
      final term = terms[i];
      if (i >= config.searchTerms.length) {
        config.searchTerms.add(term);
      } else {
        config.searchTerms[i]
          ..search = term.search
          ..limit = term.limit
          ..order = term.order;
      }
    }
    if (config.searchTerms.length > terms.length) {
      config.searchTerms.removeLast();
    }
    config.previewAgainSecs = int.tryParse(request.delayAgain) ?? 60;
    config.previewHardSecs = int.tryParse(request.delayHard) ?? 600;
    config.previewGoodSecs = int.tryParse(request.delayGood) ?? 0;
    final coreRequest = deck_proto.FilteredDeckForUpdate(
      id: id,
      name: request.name,
      allowEmpty: request.allowEmpty,
      config: config,
    );
    if (collections.coreOwnsCollection) {
      await collections.withCoreCollection(
        (backend, _) =>
            _coreServices(backend).addOrUpdateFilteredDeck(coreRequest),
      );
      await _refreshCoreUndoStatus(mutation: true);
      return;
    }
    await _storage.buildFilteredDeck(coreRequest);
  }
}
