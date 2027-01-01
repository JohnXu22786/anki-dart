/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert' show utf8;

import 'browser_drop_stub.dart'
    if (dart.library.js_interop) 'browser_drop_web.dart';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/foundation.dart'
    show
        ValueListenable,
        ValueNotifier,
        defaultTargetPlatform,
        kIsWeb,
        setEquals,
        visibleForTesting;

import 'package:anki_backend_protocol/anki/deck_config.pb.dart'
    show DeckConfig_Config_LeechAction;
import 'package:anki_backend_protocol/anki/import_export.pb.dart'
    as import_proto;
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync_proto;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    show
        SimulateFsrsReviewRequest,
        SimulateFsrsReviewResponse,
        SimulateFsrsWorkloadResponse;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show
        ApkgImportCancelled,
        CollectionApkgImportRejectedException,
        CsvDestinationError,
        CsvEncodingError,
        ImportDeckOverrideConflict,
        CollectionApkgImportRollbackException,
        CollectionImportCommittedFlushException,
        CollectionIntegrityException,
        DatabaseCheckProgress,
        DatabaseCheckResult,
        DatabaseCheckStage,
        FsrsCurrentPresetParametersResult,
        FsrsLegacyCollectionEvaluationResult;
import 'package:anki_backend_models/anki_backend_models.dart'
    show FsrsComputeRetentionProgress, FsrsTrainingProgress;
import 'package:anki_dart/deck_picker.dart';
import 'package:anki_dart/anki_dart.dart'
    show
        CustomStudyCardState,
        CustomStudySavedState,
        ReviewSessionCheckpoint,
        ReviewSessionPhase,
        ShortcutData;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:protobuf/protobuf.dart';
import 'package:sqlite3/common.dart' show SqliteException;
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';
import 'database_check_capacity.dart';
import 'deck_shortcut_host.dart';
import 'deck_picker_export_dialog.dart';
import 'text_export_delivery.dart';
import 'collection_runtime.dart';
import 'import_file.dart';
import 'android_external_launch.dart';
import 'local_csv_import.dart' show parsePositiveLocalCsvId;
import 'text_export_ready_dialog.dart';
import 'shared_decks.dart';
import 'note_editor_screen.dart';
import 'deck_description_editor.dart';
import 'deck_options_editor.dart'
    show
        DeckAutoAdvanceOptions,
        DeckOptionsCollectionSettings,
        DeckOptionsEditor,
        DeckOptionsValues,
        DeckPresetAssociationSource,
        IgnoredBeforeCount;
import 'card_info_screen.dart';
import 'reviewer_screen.dart';
import 'reviewer_session_controller.dart';
import 'statistics_screen.dart';
import 'local_statistics_preferences.dart';
import 'statistics_print_host.dart';
import 'empty_cards_screen.dart';
import 'media_check_screen.dart';
import 'statistics_media_repository.dart';

/// Deck tree and due counts projected by the collection host for display.
final class DeckPickerDeck {
  const DeckPickerDeck({
    required this.id,
    required this.name,
    this.exactId,
    this.newCount = 0,
    this.learningCount = 0,
    this.reviewCount = 0,
    this.children = const [],
    this.filtered = false,
    this.collapsed = false,
    this.hasBuried = false,
  });
  final int id;

  /// Exact collection deck ID for backends that preserve 64-bit IDs on Web.
  final Int64? exactId;
  final String name;
  final int newCount, learningCount, reviewCount;
  final List<DeckPickerDeck> children;
  final bool filtered, hasBuried, collapsed;
}

enum DeckPickerAction {
  addCard,
  browseCards,
  rebuildFilteredDeck,
  emptyFilteredDeck,
  renameDeck,
  createSubdeck,
  deckOptions,
  customStudy,
  exportDeck,
  unbury,
  createShortcut,
  editDescription,
  scheduleReminders,
  deleteDeck,
}

enum _CustomStudyChoice {
  tags,
  reviewAhead,
  forgotten,
  previewNewCards,
  extendNew,
  extendReview,
}

/// Values entered in filtered-deck options; query semantics belong to the host.
final class FilteredDeckRequest {
  const FilteredDeckRequest({
    required this.name,
    required this.search1,
    required this.limit1,
    required this.order1,
    required this.search2,
    required this.limit2,
    required this.order2,
    required this.secondFilterEnabled,
    required this.shouldReschedule,
    required this.delayAgain,
    required this.delayHard,
    required this.delayGood,
    required this.allowEmpty,
  });
  final String name,
      search1,
      limit1,
      search2,
      limit2,
      delayAgain,
      delayHard,
      delayGood;
  final int order1, order2;
  final bool secondFilterEnabled, shouldReschedule, allowEmpty;
}

/// A localized card-order choice paired with its backend enum number.
final class FilteredDeckOrderOption {
  const FilteredDeckOrderOption({
    required this.orderNumber,
    required this.label,
  });
  final int orderNumber;
  final String label;
}

/// Collection and navigation boundary. Implementations own persistence and Anki logic.
abstract interface class DeckPickerRepository {
  int? get currentDeckId;
  bool get scheduleRemindersEnabled;
  FilteredDeckOptions get newFilteredDeckOptions;
  List<FilteredDeckOrderOption> get filteredDeckOrderOptions;
  Future<List<DeckPickerDeck>> loadDecks();
  Future<void> selectDeck(int deckId);
  Future<void> study(int deckId);
  Future<void> toggleDeckExpand(int deckId);
  Future<void> performAction(DeckPickerAction action, Int64 deckId);
  Future<void> createDeck(String name);
  Future<void> createSharedDeck();
  Future<void> buildFilteredDeck(FilteredDeckRequest request);
}

/// Captures the actual open collection before displaying a compact toolbar
/// menu. A selection can only act on this original collection view.
abstract interface class DeckPickerCompactToolbarOwnerProvider {
  bool Function()? captureCompactToolbarOwner(String? visibleProfileId);
}

/// A one-owner capability captured from the deck row, not from a later tap.
final class CapturedDeckCollapse {
  const CapturedDeckCollapse({
    required this.ownerCurrent,
    required this.toggle,
  });

  final bool Function() ownerCurrent;
  final Future<void> Function(bool Function() routeCurrent) toggle;
}

abstract interface class DeckPickerCapturedCollapseProvider {
  CapturedDeckCollapse? captureDeckCollapse(
    Int64 deckId, {
    required String? visibleProfileId,
  });
}

/// Optional source route for opening the shared new-note editor from a deck.
abstract interface class DeckPickerNewNotePortProvider {
  Future<NewNoteEditorPort> selectDeckAndCreateNewNotePort(DeckPickerDeck deck);

  /// Opens the new-note route without an explicit deck override.
  ///
  /// The Deck Picker keyboard shortcut follows AnkiDroid's `deckId = null`
  /// behavior and lets the collection choose its current/default deck.
  Future<NewNoteEditorPort> createNewNotePortForCurrentDeck({
    Int64? selectedDeckId,
  });
}

/// Runs the shared collection database check and forwards its live progress.
typedef CapturedDatabaseCheck = Future<DatabaseCheckResult> Function({
  required void Function(DatabaseCheckProgress progress) onProgress,
});

abstract interface class DeckPickerDatabaseCheckTargetProvider {
  CapturedDatabaseCheck? captureDatabaseCheckTarget();
}

/// Capacity and execution share the same captured collection identity.
final class CapturedDatabaseCheckTarget {
  const CapturedDatabaseCheckTarget({
    required this.check,
    required this.isCurrent,
    required this.readCapacity,
  });

  final CapturedDatabaseCheck check;
  final bool Function() isCurrent;
  final Future<DatabaseCheckVolumeCapacity> Function() readCapacity;
}

abstract interface class DeckPickerDatabaseCheckCapacityTargetProvider {
  CapturedDatabaseCheckTarget? captureDatabaseCheckCapacityTarget();
}

abstract interface class DeckPickerDatabaseCheckProvider {
  Future<DatabaseCheckResult> checkDatabase({
    required void Function(DatabaseCheckProgress progress) onProgress,
  });
}

/// Optional source route that selects a deck without narrowing its 64-bit ID.
abstract interface class DeckPickerExactBrowseDeckProvider {
  Future<void> selectDeckForBrowse(DeckPickerDeck deck);
}

/// Opens a study session while retaining the source deck's exact 64-bit ID.
abstract interface class DeckPickerExactStudyProvider {
  Int64? get currentStudyDeckId;
  Future<void> selectStudyDeck(DeckPickerDeck deck);
  ReviewerSessionController createReviewSession(DeckPickerDeck deck);
}

/// Platform-neutral export request route; the host owns export execution.
abstract interface class DeckPickerExportDeckProvider {
  Future<TextExportArtifact> exportDeck(DeckPickerExportDeckRequest request);
}

/// Backend adapter for a platform-selected file. The host owns import
/// execution and returns a user-safe summary without exposing credentials or
/// platform URI details to the shared UI.
abstract interface class DeckPickerImportTargetProvider {
  bool Function() captureImportTarget();
}

abstract interface class DeckPickerCommittedImportRecoveryProvider {
  CommittedCollectionReopen? committedImportRecoveryFor(String? profileId);

  Stream<CommittedCollectionReopen> get committedImportRecoveryChanges;

  Future<bool> reopenCommittedImport(
    CommittedCollectionReopen recovery, {
    required bool Function() stillCurrent,
  });
}

abstract interface class DeckPickerImportProvider {
  bool get canImportFiles;
  Future<String> importFile(
    ImportFile file, {
    void Function(ImportProgress progress)? onProgress,
  });
}

/// Marks hosts whose collection backend can import downloaded shared decks.
abstract interface class DeckPickerPackageImportProvider {
  bool get canImportPackages;
}

/// Marks hosts whose importer can replace a collection from a .colpkg.
abstract interface class DeckPickerCollectionPackageImportProvider {
  bool get canImportCollectionPackages;
}

/// Runs a Core CSV preview, waits for the user to edit/approve its mapping, and
/// commits only the returned metadata. Returning null cancels the import.
abstract interface class DeckPickerCsvImportProvider {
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
  });
}

/// App-only CSV diagnostic; keeps generated Core metadata unchanged.
typedef DeckPickerCsvPreview = ({
  import_proto.CsvMetadata metadata,
  CsvDestinationError? rowIssue,
});

typedef DeckPickerLocalCsvConfigure =
    Future<import_proto.CsvMetadata?> Function(
      DeckPickerCsvPreview initial, {
      required Future<DeckPickerCsvPreview> Function(
        import_proto.CsvMetadata_Delimiter delimiter,
      )
      refreshPreview,
    });

abstract interface class DeckPickerLocalCsvImportProvider {
  bool get usesLocalCsv;
  Future<String?> importLocalCsvWithPreview(
    ImportFile file, {
    required DeckPickerLocalCsvConfigure configure,
    void Function(ImportProgress progress)? onProgress,
  });
}

/// Account and collection sync operations available from the Deck Picker.
/// Implementations keep authentication tokens in memory only.
abstract interface class DeckPickerSyncAccountProvider {
  bool get canSync;
  Future<sync_proto.SyncAuth> login({
    required String username,
    required String password,
  });
  Future<sync_proto.SyncStatusResponse> status(sync_proto.SyncAuth auth);
  Future<sync_proto.SyncCollectionResponse> syncCollection(
    sync_proto.SyncAuth auth,
  );
  Future<void> abortSync();
  Future<void> fullUploadOrDownload(
    sync_proto.SyncAuth auth, {
    required bool upload,
    int? serverUsn,
  });
}

/// Optional explicit self-hosted login capability, separate from mock providers.
abstract interface class SelfHostedSyncProvider {
  Future<void> backupBeforeTransfer(sync_proto.SyncAuth auth);
  Future<sync_proto.SyncAuth> loginAt({
    required String endpoint,
    required String username,
    required String password,
  });
}

abstract interface class DeckPickerMediaSyncProvider {
  Future<sync_proto.MediaSyncStatusResponse> mediaSyncStatus();
  Future<void> abortMediaSync();
}

abstract interface class DeckPickerPersistedAuthProvider {
  Future<sync_proto.SyncAuth?> loadSavedAuth();
  Future<void> saveAuth(sync_proto.SyncAuth auth);
  Future<void> clearSavedAuth();
}

/// Optional exact-ID route for Deck Picker rename, including validation used
/// while the rename dialog is open.
abstract interface class DeckPickerRenameProvider {
  bool isDeckNameAvailable(DeckPickerDeck deck, String name);
  Future<void> renameDeck(DeckPickerDeck deck, String name);
}

/// Collection-backed subdeck creation that retains the parent deck's exact ID.
abstract interface class DeckPickerCreateSubdeckProvider {
  bool isSubdeckNameAvailable(DeckPickerDeck parent, String name);
  Future<void> createSubdeck(DeckPickerDeck parent, String name);
}

/// Collection-backed delete route that preserves the deck's exact 64-bit ID.
abstract interface class DeckPickerDeleteProvider {
  Future<DeckPickerDeletionResult> deleteDeck(
    DeckPickerDeck deck, {
    required String defaultDeckName,
  });
}

typedef ConfirmedDeckDeletion = Future<DeckPickerDeletionResult> Function(
  String defaultDeckName,
);

/// Captures the actual collection and validates the displayed deletion scope.
/// The resulting operation must recheck the scope at the write boundary.
abstract interface class DeckPickerConfirmedDeleteProvider {
  bool Function() captureDeckDeletionTarget(String? visibleProfileId);

  Future<ConfirmedDeckDeletion> prepareDeckDeletion(
    DeckPickerDeck deck,
    Set<Int64> expectedDeckIds,
  );
}

/// Collection-backed Deck Picker unbury route preserving the exact deck ID.
abstract interface class DeckPickerUnburyProvider {
  Future<DeckPickerUnburyResult> unburyDeck(DeckPickerDeck deck);
}

/// Collection-backed filtered-deck empty route preserving the exact deck ID.
abstract interface class FilteredDeckEditorProvider {
  Future<
    ({
      FilteredDeckOptions options,
      Future<void> Function(FilteredDeckRequest) save,
    })
  >
  editFilteredDeck(DeckPickerDeck deck);
}

abstract interface class DeckPickerEmptyFilteredDeckProvider {
  Future<void> emptyFilteredDeck(DeckPickerDeck deck);
}

abstract interface class DeckPickerRebuildFilteredDeckProvider {
  Future<void> rebuildFilteredDeck(DeckPickerDeck deck);
}

/// One user-selected operation, shared by the menu and finished reviewer.
enum CustomStudyMode {
  tags,
  reviewAhead,
  forgotten,
  previewNewCards,
  extendNew,
  extendReview,
}

final class CustomStudyCommand {
  const CustomStudyCommand.tags(CustomStudyTagsRequest request)
    : mode = CustomStudyMode.tags,
      tags = request,
      value = 0;
  const CustomStudyCommand.days(this.mode, this.value)
    : assert(
        mode == CustomStudyMode.reviewAhead ||
            mode == CustomStudyMode.forgotten ||
            mode == CustomStudyMode.previewNewCards,
      ),
      tags = null;
  CustomStudyCommand.limits(CustomStudyLimitRequest request)
    : mode = request.kind == CustomStudyLimitKind.newCards
          ? CustomStudyMode.extendNew
          : CustomStudyMode.extendReview,
      value = request.delta,
      tags = null;

  final CustomStudyMode mode;
  final CustomStudyTagsRequest? tags;
  final int value;
  bool get createsFiltered =>
      mode != CustomStudyMode.extendNew && mode != CustomStudyMode.extendReview;
}

final class CustomStudyExecution {
  const CustomStudyExecution({
    required this.changed,
    this.filteredDeckId,
    this.selectedDeckId,
  });
  final bool changed;
  final Int64? filteredDeckId;
  final Int64? selectedDeckId;
}

/// A choice is prepared against a real collection before asking about an
/// existing session. Its execute callback is single-use and revalidates
/// the exact confirmation in the actual write lease.
final class PreparedCustomStudy {
  const PreparedCustomStudy({this.replacementName, required this.execute});
  final String? replacementName;
  final Future<CustomStudyExecution> Function({
    required bool replacementConfirmed,
    required bool Function() routeCurrent,
  })
  execute;
}

final class CapturedCustomStudyTarget {
  const CapturedCustomStudyTarget({
    required this.deckId,
    required this.isCurrent,
    required this.ownerChanges,
    required this.hasCards,
    required this.readSelectedDeckId,
    required this.tagOptions,
    required this.hasReviewAheadCards,
    required this.hasForgottenCards,
    required this.limitDefaults,
    required this.prepare,
    required this.hasUnconfirmed,
    required this.reviewUnconfirmed,
  });

  final Int64 deckId;
  final bool Function() isCurrent;
  final Stream<Object> ownerChanges;
  final Future<bool> Function(bool Function() routeCurrent) hasCards;
  final Future<Int64> Function(bool Function() routeCurrent) readSelectedDeckId;
  final Future<CustomStudyTagOptions> Function(bool Function() routeCurrent)
  tagOptions;
  final Future<bool> Function(int days, bool Function() routeCurrent)
  hasReviewAheadCards;
  final Future<bool> Function(int days, bool Function() routeCurrent)
  hasForgottenCards;
  final Future<CustomStudyLimitDefaults> Function(bool Function() routeCurrent)
  limitDefaults;
  final Future<PreparedCustomStudy> Function(
    CustomStudyCommand command,
    bool Function() routeCurrent,
  )
  prepare;
  final bool Function() hasUnconfirmed;

  /// Explicitly read actual collection state after an attempted but
  /// unconfirmed mutation. This is never another mutating request.
  final Future<String> Function(bool Function() routeCurrent) reviewUnconfirmed;
}

abstract interface class DeckPickerCustomStudyTargetProvider {
  CapturedCustomStudyTarget? captureCustomStudyTarget(
    DeckPickerDeck deck, {
    required String? visibleProfileId,
  });
}

abstract interface class DeckPickerCustomStudyProvider {
  Future<List<String>> customStudyTags(DeckPickerDeck deck);
  Future<void> createCustomStudy(
    DeckPickerDeck deck,
    CustomStudyTagsRequest request,
  );
}

/// Custom Study tags and persisted include/exclude selections supplied by a
/// backend that exposes the source defaults response.
abstract interface class DeckPickerCustomStudyTagDefaultsProvider {
  Future<CustomStudyTagOptions> customStudyTagOptions(DeckPickerDeck deck);
}

final class CustomStudyTagOptions {
  const CustomStudyTagOptions({
    required this.tags,
    this.includedTags = const [],
    this.excludedTags = const [],
  });

  final List<String> tags;
  final List<String> includedTags;
  final List<String> excludedTags;
}

abstract interface class DeckPickerReviewAheadProvider {
  Future<bool> hasReviewAheadCards(DeckPickerDeck deck, int days);
  Future<void> createReviewAhead(DeckPickerDeck deck, int days);
}

abstract interface class DeckPickerForgottenCardsProvider {
  Future<bool> hasForgottenCards(DeckPickerDeck deck, int days);
  Future<void> createForgottenCards(DeckPickerDeck deck, int days);
}

abstract interface class DeckPickerExtendLimitsProvider {
  Future<CustomStudyLimitDefaults> customStudyLimitDefaults(
    DeckPickerDeck deck,
  );
  Future<void> extendTodayLimits(
    DeckPickerDeck deck,
    CustomStudyLimitRequest request,
  );
}

enum CustomStudyLimitKind { newCards, reviewCards }

final class CustomStudyLimitRequest {
  const CustomStudyLimitRequest({required this.kind, required this.delta});
  final CustomStudyLimitKind kind;
  final int delta;
}

final class CustomStudyLimitDefaults {
  const CustomStudyLimitDefaults({
    required this.extendNew,
    required this.extendReview,
    required this.availableNew,
    required this.availableReview,
    required this.availableNewInChildren,
    required this.availableReviewInChildren,
  });
  final int extendNew,
      extendReview,
      availableNew,
      availableReview,
      availableNewInChildren,
      availableReviewInChildren;
}

abstract interface class DeckPickerPreviewNewCardsProvider {
  Future<void> createPreviewNewCards(DeckPickerDeck deck, int days);
}

final class CustomStudyTagsRequest {
  const CustomStudyTagsRequest({
    required this.state,
    required this.cardLimit,
    this.includedTags = const [],
    this.excludedTags = const [],
  });
  final CustomStudyCardState state;
  final int cardLimit;
  final List<String> includedTags, excludedTags;
}

/// Exact-ID route for loading and saving a normal deck's description.
abstract interface class DeckPickerDescriptionProvider {
  Future<DeckDescription> loadDescription(DeckPickerDeck deck);
  Future<void> saveDescription(
    DeckPickerDeck deck, {
    required String description,
    required bool markdownDescription,
  });
}

/// Optional read-only preset membership capability, separate from saving.
abstract interface class DeckPickerPresetAssociationProvider {
  DeckPresetAssociationSource capturePresetAssociation(
    DeckPickerDeck deck, {
    required String? visibleProfileId,
  });
}

/// Collection-backed daily limit editing for normal decks and their presets.
abstract interface class DeckPickerOptionsProvider {
  Future<DeckOptionsValues> loadDeckOptions(DeckPickerDeck deck);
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
  });
}

abstract interface class DeckPickerCollectionDayProvider {
  int get currentCollectionDay;
}

abstract interface class DeckPickerIgnoredBeforeCountProvider {
  Future<IgnoredBeforeCount> getIgnoredBeforeCount(
    DeckPickerDeck deck,
    String date,
    String search,
  );
}

/// Read-only current-preset FSRS computation for a normal Deck Options host.
abstract interface class DeckPickerFsrsSimulationProvider {
  Future<SimulateFsrsReviewResponse> simulateFsrsReviewForDeck(
    DeckPickerDeck deck,
    SimulateFsrsReviewRequest request,
  );
  Future<SimulateFsrsWorkloadResponse> simulateFsrsWorkloadForDeck(
    DeckPickerDeck deck,
    SimulateFsrsReviewRequest request,
  );
}

/// Optional collection-backed FSRS optimal-retention computation.
abstract interface class DeckPickerFsrsOptimalRetentionProvider {
  Future<double> computeOptimalRetentionForDeck(
    DeckPickerDeck deck,
    SimulateFsrsReviewRequest request, {
    required bool Function(FsrsComputeRetentionProgress progress) onProgress,
    bool Function()? shouldAbort,
  });
}

abstract interface class DeckPickerCurrentPresetFsrsParametersProvider {
  bool get currentPresetFsrsHealthCheckEnabled;
  bool canComputeCurrentPresetFsrsParameters(DeckPickerDeck deck);
  Future<FsrsCurrentPresetParametersResult>
  computeCurrentPresetFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  });
}

/// Read-only legacy FSRS evaluation route for the selected normal deck.
abstract interface class DeckPickerFsrsLegacyEvaluationProvider {
  Future<FsrsLegacyCollectionEvaluationResult>
  evaluateFsrsParametersLegacyForDeck(
    DeckPickerDeck deck, {
    required String search,
    required List<double> parameters,
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  });
}

/// Collection-wide health-check preference shown with FSRS Deck Options.
abstract interface class DeckPickerFsrsHealthCheckProvider {
  bool get fsrsHealthCheckEnabled;
  Future<void> saveFsrsHealthCheckEnabled(bool enabled);
}

/// Optional all-preset FSRS optimizer route for normal Deck Options hosts.
/// Implementations must keep progress and abort callbacks live while training.
abstract interface class DeckPickerFsrsOptimizationProvider {
  bool canOptimizeFsrsParameters(DeckPickerDeck deck);
  Future<void> optimizeFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  });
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
  });
}

final class DeckPickerDeletionResult {
  const DeckPickerDeletionResult({
    required this.deckName,
    required this.cardsDeleted,
    this.collectionUndoGeneration = 0,
    this.persistenceWarning = false,
  });

  final String deckName;
  final int cardsDeleted;
  final int collectionUndoGeneration;
  final bool persistenceWarning;
}

final class DeckPickerUnburyResult {
  const DeckPickerUnburyResult({
    required this.deckName,
    required this.cardsUnburied,
    required this.collectionUndoGeneration,
    this.persistenceWarning = false,
  });

  final String deckName;
  final int cardsUnburied;
  final int collectionUndoGeneration;
  final bool persistenceWarning;
}

/// Undo and redo state exposed by collection-backed Deck Picker actions.
abstract interface class DeckPickerCollectionUndoProvider {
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

/// Coherent display-only heads from one active collection.
final class DeckPickerUndoHistorySnapshot {
  const DeckPickerUndoHistorySnapshot({
    required this.canUndo,
    required this.canRedo,
    required this.undoLabel,
    required this.redoLabel,
    required this.undoIsCustom,
    required this.redoIsCustom,
    required this.generation,
    this.labelsAlreadyLocalized = false,
  });

  final bool canUndo;
  final bool canRedo;
  final String? undoLabel;
  final String? redoLabel;
  final bool undoIsCustom;
  final bool redoIsCustom;
  final int generation;
  // Core returns display labels, not Dart's SQLite operation keys.
  final bool labelsAlreadyLocalized;
}

/// A captured owner can only supply a display snapshot, never an undo receipt.
final class DeckPickerUndoHistoryLease {
  const DeckPickerUndoHistoryLease({
    required this.isCurrent,
    required this.read,
    this.readSync,
  });

  final bool Function() isCurrent;
  // SQLite's original in-memory status stays live during a popup rebuild;
  // Core never supplies this function and cannot dispatch RPCs from build.
  final DeckPickerUndoHistorySnapshot? Function()? readSync;
  final FutureOr<DeckPickerUndoHistorySnapshot?> Function(
    bool Function() stillCurrent,
  )
  read;
}

enum _UndoHistoryPhase { loading, unavailable, available }

typedef _UndoHistoryDisplay = ({
  _UndoHistoryPhase phase,
  DeckPickerUndoHistorySnapshot? snapshot,
});

/// Read-only lease; a stale or unsupported owner returns no snapshot.
abstract interface class DeckPickerUndoHistoryStatusProvider {
  Stream<Object> get undoHistoryStatusOwnerChanges;
  Object get undoHistoryStatusOwnerEpoch;
  bool get undoHistoryStatusUsesAsyncRead;
  bool undoHistoryStatusOwnerReadyFor(String? visibleProfileId);
  DeckPickerUndoHistorySnapshot? Function()? captureUndoHistoryStatus(
    String? visibleProfileId,
  );
  DeckPickerUndoHistoryLease? captureUndoHistoryView(String? visibleProfileId);
}

String _localizedDeckPickerUndoLabel(
  AppLocalizations strings,
  String? key, {
  bool isCustom = false,
}) => key == 'Optimize FSRS parameters'
    ? strings.deckOptionsFsrsUndoLabel
    : isCustom
    ? key == 'Set Card Flag'
          ? strings.collectionUndoLabelSetCardFlag
          : strings.collectionUndoCustomOperation(key ?? '')
    : switch (key) {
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
        null || '' => strings.browserCollectionAction,
        _ => strings.browserCollectionAction,
      };

/// Status text in the maintenance popup, not an action or a disabled button.
final class _CollectionUndoHistoryMenuEntry extends PopupMenuEntry<String> {
  const _CollectionUndoHistoryMenuEntry({
    required this.updates,
    required this.read,
    required this.strings,
    required this.onOpen,
    required this.onClose,
  });

  final ValueListenable<int> updates;
  final _UndoHistoryDisplay Function(Object token) read;
  final void Function(Object token, bool Function() menuCurrent) onOpen;
  final void Function(Object token) onClose;
  final AppLocalizations strings;

  @override
  double get height => 0;

  @override
  bool represents(String? value) => false;

  @override
  State<_CollectionUndoHistoryMenuEntry> createState() =>
      _CollectionUndoHistoryMenuEntryState();
}

final class _CollectionUndoHistoryMenuEntryState
    extends State<_CollectionUndoHistoryMenuEntry> {
  final _token = Object();

  @override
  void initState() {
    super.initState();
    // Capture the actual popup route after it mounts. Building status text
    // never requests a read; disposing the route invalidates queued work.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route == null || !route.isCurrent) return;
      widget.onOpen(
        _token,
        () =>
            mounted &&
            identical(ModalRoute.of(context), route) &&
            route.isCurrent,
      );
    });
  }

  @override
  void dispose() {
    widget.onClose(_token);
    super.dispose();
  }

  Widget _head(BuildContext context, String title, String value, Key key) =>
      Semantics(
        key: key,
        container: true,
        label: title,
        value: value,
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.labelLarge),
              Text(value),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: widget.updates,
    builder: (context, _, _) {
      final strings = widget.strings;
      final display = widget.read(_token);
      final status = display.snapshot;
      if (display.phase != _UndoHistoryPhase.available ||
          status == null ||
          (!status.canUndo && !status.canRedo)) {
        // No dedicated localized undo-history state strings are available.
        // Keep the narrow English fallback explicit instead of using an
        // unrelated translation or conflating empty with unavailable.
        final label = switch (display.phase) {
          _UndoHistoryPhase.loading => 'Loading undo history…',
          _UndoHistoryPhase.unavailable => 'Undo history unavailable',
          _UndoHistoryPhase.available =>
            status == null
                ? 'Undo history unavailable'
                : 'No undo or redo history',
        };
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
          child: Semantics(
            key: const ValueKey('deck-picker-undo-history-state'),
            container: true,
            label: label,
            child: ExcludeSemantics(child: Text(label)),
          ),
        );
      }
      return Padding(
        key: const ValueKey('deck-picker-undo-history-status'),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (status.canUndo)
              _head(
                context,
                strings.browserUndoBulkAction,
                status.labelsAlreadyLocalized
                    ? status.undoLabel!
                    : _localizedDeckPickerUndoLabel(
                        strings,
                        status.undoLabel,
                        isCustom: status.undoIsCustom,
                      ),
                const ValueKey('deck-picker-undo-history-head'),
              ),
            if (status.canUndo && status.canRedo) const SizedBox(height: 8),
            if (status.canRedo)
              _head(
                context,
                strings.browserRedoBulkAction,
                status.labelsAlreadyLocalized
                    ? status.redoLabel!
                    : _localizedDeckPickerUndoLabel(
                        strings,
                        status.redoLabel,
                        isCustom: status.redoIsCustom,
                      ),
                const ValueKey('deck-picker-redo-history-head'),
              ),
          ],
        ),
      );
    },
  );
}

/// Explicit placeholder while a platform/backend collection service is not connected.
final class UnavailableDeckPickerRepository implements DeckPickerRepository {
  const UnavailableDeckPickerRepository();
  @override
  int? get currentDeckId => null;
  @override
  bool get scheduleRemindersEnabled => false;
  @override
  FilteredDeckOptions get newFilteredDeckOptions => const FilteredDeckOptions();
  @override
  List<FilteredDeckOrderOption> get filteredDeckOrderOptions => const [];
  Future<void> _unavailable() =>
      Future.error(UnsupportedError('Deck repository is not configured.'));
  @override
  Future<List<DeckPickerDeck>> loadDecks() =>
      Future.error(UnsupportedError('Deck repository is not configured.'));
  @override
  Future<void> selectDeck(int deckId) => _unavailable();
  @override
  Future<void> study(int deckId) => _unavailable();
  @override
  Future<void> toggleDeckExpand(int deckId) => _unavailable();
  @override
  Future<void> performAction(DeckPickerAction action, Int64 deckId) =>
      _unavailable();
  @override
  Future<void> createDeck(String name) => _unavailable();
  @override
  Future<void> createSharedDeck() => _unavailable();
  @override
  Future<void> buildFilteredDeck(FilteredDeckRequest request) => _unavailable();
}

final class DeckPickerScreen extends StatefulWidget {
  const DeckPickerScreen({
    required this.repository,
    this.exportDelivery = const PlatformTextExportDelivery(),
    this.incomingShare,
    this.importFilePicker = const PlatformImportFilePicker(),
    this.shortcutHost,
    this.onClose,
    this.onBrowseCards,
    this.onStatisticsSearch,
    this.onScheduleReminders,
    this.onOpenPreferences,
    this.onReviewerRouteChanged,
    this.onDeckDataChanged,
    this.canReopenCommittedImport,
    this.initialReviewDeckId,
    this.profileId,
    this.addNoteGeneration = 0,
    this.initialDeckOptionsId,
    this.deckOptionsLaunchGeneration = 0,
    this.reviewLaunchGeneration = 0,
    this.cardInfoLoader,
    this.debugOnDeckDeletionUndo,
    super.key,
  });
  final DeckPickerRepository repository;
  final TextExportDelivery exportDelivery;
  final IncomingShare? incomingShare;
  final ImportFilePicker importFilePicker;
  final DeckShortcutHost? shortcutHost;
  final VoidCallback? onClose;
  final ValueChanged<Int64>? onBrowseCards;
  final ValueChanged<String>? onStatisticsSearch;
  final ValueChanged<BigInt>? onScheduleReminders;
  final VoidCallback? onOpenPreferences;
  final ValueChanged<bool>? onReviewerRouteChanged;
  final Future<void> Function()? onDeckDataChanged;
  final bool Function()? canReopenCommittedImport;
  final int? initialReviewDeckId;
  final String? profileId;
  final int addNoteGeneration;
  final String? initialDeckOptionsId;
  final int deckOptionsLaunchGeneration;
  final int reviewLaunchGeneration;
  final CardInfoLoader? cardInfoLoader;

  /// Debug-only observations of the delete snackbar's Undo action.
  @visibleForTesting
  final ValueChanged<String>? debugOnDeckDeletionUndo;

  @override
  State<DeckPickerScreen> createState() => _DeckPickerScreenState();
}

final class _DeckCollapseGroup {
  _DeckCollapseGroup({
    required this.current,
    required this.history,
    required this.generation,
  });

  final bool Function() current;
  final DeckPickerCollectionUndoProvider? history;
  final int? generation;
  int pending = 0;
  bool failed = false;
}

final class _DeckPickerScreenState extends State<DeckPickerScreen>
    with RestorationMixin {
  late Future<List<DeckPickerDeck>> _load;
  DeckPickerUndoHistoryLease? _undoHistoryLease;
  DeckPickerUndoHistoryLease? _undoHistoryPendingLease;
  ({
    int generation,
    DeckPickerRepository repository,
    String? profile,
  })? _undoHistoryLoadedView;
  DeckPickerUndoHistorySnapshot? _undoHistorySnapshot;
  _UndoHistoryPhase _undoHistoryPhase = _UndoHistoryPhase.unavailable;
  Object? _undoHistoryMenuToken;
  bool Function()? _undoHistoryMenuCurrent;
  Object? _undoHistoryReadToken;
  final ValueNotifier<int> _undoHistoryMenuUpdates = ValueNotifier(0);
  StreamSubscription<CommittedCollectionReopen>? _committedRecoverySubscription;
  StreamSubscription<Object>? _undoHistoryOwnerSubscription;
  int _undoHistoryOwnerSubscriptionGeneration = 0;
  CommittedCollectionReopen? _observedCommittedRecovery;
  CommittedCollectionReopen? _deferredCommittedRefresh;
  int _committedReopenViewGeneration = 0;
  Object? _compactToolbarMenu;
  _DeckCollapseGroup? _deckCollapseGroup;
  int _collapseViewGeneration = 0;
  ModalRoute<dynamic>? _collapseRoute;
  bool? _collapseRouteCurrent;
  Animation<double>? _collapseRouteSecondaryAnimation;
  final _filterController = TextEditingController();
  final _searchFocusNode = FocusNode();
  Int64? _selectedExactId;
  final RestorableStringN _customStudyDeckId = RestorableStringN(null);
  final RestorableStringN _customStudyProfileId = RestorableStringN(null);
  final RestorableStringN _customStudyDeckName = RestorableStringN(null);
  final RestorableStringN _customStudyStage = RestorableStringN(null);
  final RestorableInt _customStudyCardStateIndex = RestorableInt(-1);
  final RestorableStringN _pendingTextExportId = RestorableStringN(null);
  final RestorableStringN _reviewerDeckId = RestorableStringN(null);
  final RestorableStringN _reviewerProfileId = RestorableStringN(null);
  final RestorableStringN _reviewerCardId = RestorableStringN(null);
  final RestorableBool _reviewerShowingAnswer = RestorableBool(false);
  ReviewerSessionController? _reviewerSession;
  String? _reviewerRestoreError;
  bool _selectDeckForReview = false;
  bool _resumingCustomStudy = false;
  Object? _customStudyFlow;
  DialogRoute<dynamic>? _activeCustomStudyDialog;
  ReviewerFinishedCustomStudy? _reviewerFinishedCustomStudy;
  String _filter = '';
  bool _showFilter = false, _showAddActions = false;
  bool _hasSearchableDeckList = false;
  int _loadGeneration = 0;
  int _deckActionGeneration = 0;
  int _selectionGeneration = 0;
  bool _showingPendingTextExport = false;
  final RestorableInt _handledAddNoteGeneration = RestorableInt(0);
  final RestorableInt _handledDeckOptionsLaunchGeneration = RestorableInt(0);
  bool _checkingDatabase = false;
  bool _confirmingDatabaseCheck = false;
  Future<void> _selectionTail = Future<void>.value();
  List<DeckPickerDeck> _loadedDecks = const [];
  @override
  String? get restorationId => 'deck-picker';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    final current = ModalRoute.isCurrentOf(context);
    final secondary = route?.secondaryAnimation;
    if (!identical(secondary, _collapseRouteSecondaryAnimation)) {
      _collapseRouteSecondaryAnimation?.removeStatusListener(
        _onDeckCollapseRouteTransition,
      );
      _collapseRouteSecondaryAnimation = secondary;
      secondary?.addStatusListener(_onDeckCollapseRouteTransition);
      _invalidateDeckCollapseView();
    }
    if (!identical(route, _collapseRoute) ||
        current != _collapseRouteCurrent) {
      _invalidateDeckCollapseView();
      _collapseRoute = route;
      _collapseRouteCurrent = current;
    }
    _launchWidgetNoteIfNeeded();
    _launchWidgetDeckOptionsIfNeeded();
    if (_deferredCommittedRefresh != null) {
      // Subscribe to changes in this DeckPicker route's current status.
      ModalRoute.isCurrentOf(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _finishCommittedRefresh();
      });
    }
  }

  void _launchWidgetNoteIfNeeded() {
    if (widget.addNoteGeneration == _handledAddNoteGeneration.value) return;
    _handledAddNoteGeneration.value = widget.addNoteGeneration;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _addNoteForCurrentDeck();
    });
  }

  void _launchWidgetDeckOptionsIfNeeded() {
    final generation = widget.deckOptionsLaunchGeneration;
    final value = widget.initialDeckOptionsId;
    if (value == null ||
        generation == _handledDeckOptionsLaunchGeneration.value) {
      return;
    }
    _handledDeckOptionsLaunchGeneration.value = generation;
    final deckId = Int64.parseInt(value);
    _load.then((decks) {
      if (!mounted) return;
      final deck = _findDeck(decks, deckId);
      if (deck != null) _editDeckOptions(deck);
    });
  }

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_customStudyDeckId, 'custom-study-deck-id');
    registerForRestoration(_customStudyProfileId, 'custom-study-profile-id');
    registerForRestoration(_customStudyDeckName, 'custom-study-deck-name');
    registerForRestoration(_customStudyStage, 'custom-study-stage');
    registerForRestoration(
      _customStudyCardStateIndex,
      'custom-study-card-state-index',
    );
    registerForRestoration(_pendingTextExportId, 'pending-text-export-id');
    registerForRestoration(_reviewerDeckId, 'reviewer-deck-id');
    registerForRestoration(_reviewerProfileId, 'reviewer-profile-id');
    registerForRestoration(_reviewerCardId, 'reviewer-card-id');
    registerForRestoration(_reviewerShowingAnswer, 'reviewer-showing-answer');
    registerForRestoration(
      _handledAddNoteGeneration,
      'handled-widget-add-note-generation',
    );
    registerForRestoration(
      _handledDeckOptionsLaunchGeneration,
      'handled-widget-deck-options-generation',
    );
    if (_reviewerProfileId.value != widget.profileId) {
      _reviewerDeckId.value = null;
      _reviewerShowingAnswer.value = false;
      _reviewerCardId.value = null;
    }
    _selectDeckForReview = widget.initialReviewDeckId != null;
    if (widget.initialReviewDeckId != null &&
        widget.initialReviewDeckId.toString() != _reviewerDeckId.value) {
      _reviewerDeckId.value = widget.initialReviewDeckId.toString();
      _reviewerProfileId.value = widget.profileId;
      _reviewerCardId.value = null;
      _reviewerShowingAnswer.value = false;
    }
    if (_reviewerDeckId.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onReviewerRouteChanged?.call(true);
      });
    }
    if (_pendingTextExportId.value != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _presentPendingTextExport();
      });
    }
    if (_customStudyStage.value == 'tags') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _resumeCustomStudyTags();
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _reviewerDeckId.addListener(_invalidateDeckCollapseView);
    _stopFileDrops = listenForFiles(_receive);
    _scheduleShare();
    _selectedExactId = _currentStudyDeckId();
    _watchCommittedRecovery();
    _watchUndoHistoryOwner();
    _load = _requestDecks();
  }

  @override
  void didUpdateWidget(covariant DeckPickerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profileId != widget.profileId ||
        !identical(oldWidget.repository, widget.repository) ||
        oldWidget.initialReviewDeckId != widget.initialReviewDeckId ||
        oldWidget.reviewLaunchGeneration != widget.reviewLaunchGeneration) {
      _invalidateDeckCollapseView();
      _invalidateCustomStudyFlow();
      _reviewerFinishedCustomStudy = null;
    }
    if (oldWidget.profileId != widget.profileId ||
        !identical(oldWidget.repository, widget.repository)) {
      _committedReopenViewGeneration++;
      _deferredCommittedRefresh = null;
      _watchCommittedRecovery();
      _watchUndoHistoryOwner();
    }
    if (oldWidget.incomingShare != widget.incomingShare) _scheduleShare();
    if (oldWidget.profileId != widget.profileId &&
        _reviewerDeckId.value != null) {
      // The mounted ReviewerScreen owns disposal of its controller.
      _reviewerDeckId.value = null;
      _reviewerSession = null;
      _reviewerRestoreError = null;
      _selectDeckForReview = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _reviewerDeckId.value == null) {
          widget.onReviewerRouteChanged?.call(false);
        }
      });
      _reviewerProfileId.value = widget.profileId;
      _reviewerCardId.value = null;
      _reviewerShowingAnswer.value = false;
    }
    _launchWidgetNoteIfNeeded();
    _launchWidgetDeckOptionsIfNeeded();
    if (oldWidget.profileId != widget.profileId ||
        !identical(oldWidget.repository, widget.repository)) {
      _deckActionGeneration++;
      _loadedDecks = const [];
      _selectionGeneration++;
      _selectionTail = Future<void>.value();
      _selectedExactId = _currentStudyDeckId();
      _load = _requestDecks();
    }
    if (oldWidget.initialReviewDeckId != widget.initialReviewDeckId ||
        oldWidget.reviewLaunchGeneration != widget.reviewLaunchGeneration) {
      _deckActionGeneration++;
      _reviewerDeckId.value = widget.initialReviewDeckId?.toString();
      _reviewerProfileId.value = widget.profileId;
      _reviewerCardId.value = null;
      _reviewerSession = null;
      _reviewerRestoreError = null;
      _reviewerShowingAnswer.value = false;
      _selectDeckForReview = widget.initialReviewDeckId != null;
      _load = _requestDecks();
    }
  }

  @override
  void dispose() {
    _invalidateDeckCollapseView();
    _reviewerDeckId.removeListener(_invalidateDeckCollapseView);
    _collapseRouteSecondaryAnimation?.removeStatusListener(
      _onDeckCollapseRouteTransition,
    );
    _invalidateCustomStudyFlow();
    unawaited(_committedRecoverySubscription?.cancel());
    unawaited(_undoHistoryOwnerSubscription?.cancel());
    _stopFileDrops();
    _filterController.dispose();
    _searchFocusNode.dispose();
    _customStudyDeckId.dispose();
    _customStudyProfileId.dispose();
    _customStudyDeckName.dispose();
    _customStudyStage.dispose();
    _customStudyCardStateIndex.dispose();
    _pendingTextExportId.dispose();
    _undoHistoryMenuUpdates.dispose();
    _reviewerProfileId.dispose();
    _reviewerCardId.dispose();
    _reviewerDeckId.dispose();
    _reviewerShowingAnswer.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _filterController.clear();
    setState(() => _filter = '');
  }

  void _toggleSearch() {
    setState(() {
      _showFilter = !_showFilter;
      if (!_showFilter) {
        _filterController.clear();
        _filter = '';
      }
    });
    if (_showFilter) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _showFilter) _searchFocusNode.requestFocus();
      });
    }
  }

  void _refreshOpenUndoHistoryMenu() {
    // A popup is in the Navigator overlay, not under this State's build.
    // Notify after layout so an owner change cannot dirty a sibling in build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _undoHistoryMenuUpdates.value++;
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _watchUndoHistoryOwner() {
    unawaited(_undoHistoryOwnerSubscription?.cancel());
    final generation = ++_undoHistoryOwnerSubscriptionGeneration;
    final repository = widget.repository;
    if (repository is! DeckPickerUndoHistoryStatusProvider) {
      _undoHistoryOwnerSubscription = null;
      _resetUndoHistoryView();
      return;
    }

    final provider = repository as DeckPickerUndoHistoryStatusProvider;
    _undoHistoryOwnerSubscription = provider.undoHistoryStatusOwnerChanges
        .listen((eventEpoch) {
          if (!mounted ||
              generation != _undoHistoryOwnerSubscriptionGeneration ||
              !identical(repository, widget.repository)) {
            return;
          }
          // Ignore delayed events from an older queued collection transition.
          if (!identical(eventEpoch, provider.undoHistoryStatusOwnerEpoch)) {
            return;
          }
          if (provider.undoHistoryStatusUsesAsyncRead &&
              (_undoHistoryLease?.isCurrent() == true ||
                  _undoHistoryPendingLease?.isCurrent() == true)) {
            // A delayed ready event already represented by this exact
            // current lease must not cause a duplicate read/load.
            return;
          }
          _resetUndoHistoryView();
          if (!provider.undoHistoryStatusOwnerReadyFor(widget.profileId)) {
            return;
          }
          if (provider.undoHistoryStatusUsesAsyncRead) {
            // A consuming export or profile lifecycle can finish while
            // history is closed (or the compact menu's owner has expired).
            // Invalidate only, never queue unrelated Core deck operations.
            _ensureCoreUndoHistoryLease();
          } else {
            // Preserve SQLite's original ready-event deck/view refresh.
            setState(() {
              _load = _requestDecks();
            });
          }
        });
  }

  Future<List<DeckPickerDeck>> _requestDecks() {
    final generation = ++_loadGeneration;
    _undoHistoryLoadedView = null;
    _resetUndoHistoryView();
    if (_currentCommittedRecovery() != null) {
      return Future.value(const <DeckPickerDeck>[]);
    }
    final repository = widget.repository;
    final profile = widget.profileId;
    final undoStatus = repository is DeckPickerUndoHistoryStatusProvider
        ? (repository as DeckPickerUndoHistoryStatusProvider)
              .captureUndoHistoryView(profile)
        : null;
    if (undoStatus != null) {
      _undoHistoryPendingLease = undoStatus;
      _undoHistoryPhase = _UndoHistoryPhase.loading;
      _refreshOpenUndoHistoryMenu();
    }
    final future = Future.sync(repository.loadDecks);
    if (undoStatus != null) {
      unawaited(
        _installUndoHistoryStatus(
          undoStatus,
          future,
          generation,
          repository,
          profile,
        ),
      );
    }
    future.then(
      (decks) {
        if (mounted && generation == _loadGeneration) {
          setState(() {
            _loadedDecks = decks;
            _hasSearchableDeckList = _countDecks(decks) >= 10;
            final hostSelectedId = widget.repository.currentDeckId;
            final hostSelectedExactId = _currentStudyDeckId();
            final selectedDeck = hostSelectedExactId == null
                ? (hostSelectedId == null
                      ? null
                      : _findDeckByProjectedId(decks, hostSelectedId))
                : _findDeck(decks, hostSelectedExactId);
            _selectedExactId = selectedDeck == null
                ? null
                : selectedDeck.exactId ?? Int64(selectedDeck.id);
          });
          _restoreReviewerSession(decks);
        }
      },
      onError: (Object _) {
        if (mounted && generation == _loadGeneration) {
          setState(() {
            _hasSearchableDeckList = false;
            if (_reviewerDeckId.value != null && _reviewerSession == null) {
              _reviewerRestoreError = 'deck-unavailable';
            }
          });
        }
      },
    );
    return future;
  }

  void _resetUndoHistoryView() {
    _undoHistoryReadToken = null;
    _undoHistoryLease = null;
    _undoHistoryPendingLease = null;
    _undoHistorySnapshot = null;
    _undoHistoryPhase = _UndoHistoryPhase.unavailable;
    _refreshOpenUndoHistoryMenu();
  }

  void _openUndoHistoryMenu(Object token, bool Function() menuCurrent) {
    if (!mounted || !menuCurrent()) return;
    _undoHistoryMenuToken = token;
    _undoHistoryMenuCurrent = menuCurrent;
    final repository = widget.repository;
    if (repository is DeckPickerUndoHistoryStatusProvider &&
        (repository as DeckPickerUndoHistoryStatusProvider)
            .undoHistoryStatusUsesAsyncRead &&
        _undoHistoryLease?.isCurrent() != true) {
      _ensureCoreUndoHistoryLease();
    } else {
      _refreshUndoHistoryMenu();
    }
  }

  void _ensureCoreUndoHistoryLease() {
    final repository = widget.repository;
    final profile = widget.profileId;
    final view = _undoHistoryLoadedView;
    if (!mounted ||
        _undoHistoryMenuToken == null ||
        _undoHistoryMenuCurrent?.call() != true ||
        repository is! DeckPickerUndoHistoryStatusProvider ||
        _currentCommittedRecovery() != null) {
      return;
    }
    final provider = repository as DeckPickerUndoHistoryStatusProvider;
    if (!provider.undoHistoryStatusUsesAsyncRead ||
        !provider.undoHistoryStatusOwnerReadyFor(profile)) {
      return;
    }
    if (_undoHistoryLease?.isCurrent() == true) {
      _refreshUndoHistoryMenu();
      return;
    }
    // A genuine current-generation deck load may still be underway. Do
    // not race it or capture a new view before its actual completion.
    if (_undoHistoryPendingLease?.isCurrent() == true) {
      _refreshOpenUndoHistoryMenu();
      return;
    }
    if (view == null ||
        view.generation != _loadGeneration ||
        !identical(view.repository, repository) ||
        view.profile != profile) {
      return;
    }
    // This prior matching visible deck view is only admission to the UI,
    // not evidence of the current Core owner after an epoch transition.
    // Capture the actual new owner NOW and ask only GetUndoStatus. Never
    // reload the deck list or touch its contextual undo cache for history.
    final lease = provider.captureUndoHistoryView(profile);
    if (lease == null || !lease.isCurrent()) return;
    _undoHistoryLease = lease;
    _refreshUndoHistoryMenu();
  }

  void _closeUndoHistoryMenu(Object token) {
    if (!identical(_undoHistoryMenuToken, token)) return;
    _undoHistoryMenuToken = null;
    _undoHistoryMenuCurrent = null;
    _undoHistoryReadToken = null;
    _undoHistorySnapshot = null;
    if (_undoHistoryLease != null) {
      _undoHistoryPhase = _UndoHistoryPhase.loading;
    }
  }

  _UndoHistoryDisplay _readUndoHistoryMenu(Object token) {
    if (!mounted ||
        !identical(_undoHistoryMenuToken, token) ||
        _undoHistoryMenuCurrent?.call() != true ||
        (_undoHistoryLease != null && !_undoHistoryLease!.isCurrent())) {
      return (phase: _UndoHistoryPhase.unavailable, snapshot: null);
    }
    final readSync = _undoHistoryLease?.readSync;
    if (readSync != null) {
      final status = readSync();
      return (
        phase: status == null
            ? _UndoHistoryPhase.unavailable
            : _UndoHistoryPhase.available,
        snapshot: status,
      );
    }
    return (phase: _undoHistoryPhase, snapshot: _undoHistorySnapshot);
  }

  void _refreshUndoHistoryMenu() {
    final menuToken = _undoHistoryMenuToken;
    final menuCurrent = _undoHistoryMenuCurrent;
    final lease = _undoHistoryLease;
    if (menuToken == null || menuCurrent?.call() != true) return;
    if (lease == null || lease.readSync != null) {
      // The original SQLite view is synchronous/live and needs only the
      // usual post-frame notification, not a cached replacement snapshot.
      _refreshOpenUndoHistoryMenu();
      return;
    }
    final readToken = Object();
    final generation = _loadGeneration;
    final repository = widget.repository;
    final profile = widget.profileId;
    _undoHistoryReadToken = readToken;
    _undoHistorySnapshot = null;
    _undoHistoryPhase = _UndoHistoryPhase.loading;
    _refreshOpenUndoHistoryMenu();

    bool current() =>
        mounted &&
        generation == _loadGeneration &&
        identical(repository, widget.repository) &&
        profile == widget.profileId &&
        identical(_undoHistoryMenuToken, menuToken) &&
        identical(_undoHistoryReadToken, readToken) &&
        identical(_undoHistoryLease, lease) &&
        menuCurrent?.call() == true &&
        lease.isCurrent();
    void publish(DeckPickerUndoHistorySnapshot? status) {
      if (!current()) return;
      _undoHistorySnapshot = status;
      _undoHistoryPhase = status == null
          ? _UndoHistoryPhase.unavailable
          : _UndoHistoryPhase.available;
      _refreshOpenUndoHistoryMenu();
    }

    // Only Core queues a read here, never from build or a display getter.
    try {
      if (!current()) return;
      final result = lease.read(current);
      if (result is Future<DeckPickerUndoHistorySnapshot?>) {
        unawaited(result.then(publish, onError: (Object _) => publish(null)));
      } else {
        publish(result);
      }
    } on Object {
      publish(null);
    }
  }

  Future<void> _installUndoHistoryStatus(
    DeckPickerUndoHistoryLease lease,
    Future<List<DeckPickerDeck>> loaded,
    int generation,
    DeckPickerRepository repository,
    String? profile,
  ) async {
    bool viewCurrent() =>
        mounted &&
        generation == _loadGeneration &&
        identical(repository, widget.repository) &&
        profile == widget.profileId;
    try {
      await loaded;
      if (!viewCurrent()) return;
      if (!lease.isCurrent() ||
          !identical(_undoHistoryPendingLease, lease)) {
        _resetUndoHistoryView();
        return;
      }
      _undoHistoryPendingLease = null;
      _undoHistoryLoadedView = (
        generation: generation,
        repository: repository,
        profile: profile,
      );
      _undoHistoryLease = lease;
      _undoHistoryPhase = _UndoHistoryPhase.loading;
      _refreshUndoHistoryMenu();
    } on Object {
      if (viewCurrent()) _resetUndoHistoryView();
      // Optional status must not change the error handling for loading decks.
    }
  }

  void _restoreReviewerSession(List<DeckPickerDeck> decks) {
    final savedId = _reviewerDeckId.value;
    if (savedId == null || _reviewerSession != null) return;
    final Int64 id;
    try {
      id = Int64.parseInt(savedId);
    } on FormatException {
      setState(() => _reviewerRestoreError = 'deck-unavailable');
      return;
    }
    final deck = _findDeck(decks, id);
    if (deck == null || widget.repository is! DeckPickerExactStudyProvider) {
      setState(() => _reviewerRestoreError = 'deck-unavailable');
      return;
    }
    final provider = widget.repository as DeckPickerExactStudyProvider;
    if (_selectDeckForReview) {
      _selectDeckForReview = false;
      final profile = widget.profileId;
      final generation = widget.reviewLaunchGeneration;
      bool stillCurrent() =>
          mounted &&
          widget.profileId == profile &&
          identical(provider, widget.repository) &&
          widget.reviewLaunchGeneration == generation &&
          _reviewerDeckId.value == savedId;
      provider
          .selectStudyDeck(deck)
          .then((_) {
            if (stillCurrent()) {
              _createReviewerSession(provider, deck, savedId);
            }
          })
          .catchError((Object _) {
            if (stillCurrent()) {
              setState(() => _reviewerRestoreError = 'deck-unavailable');
            }
          });
      return;
    }
    _createReviewerSession(provider, deck, savedId);
  }

  ReviewerFinishedCustomStudy? _captureReviewerFinishedCustomStudy(
    ReviewerSessionController session,
    DeckPickerDeck deck,
  ) {
    final repository = widget.repository;
    if (repository is! DeckPickerCustomStudyTargetProvider ||
        deck.filtered ||
        deck.exactId == null) {
      return null;
    }
    final profile = widget.profileId;
    final generation = widget.reviewLaunchGeneration;
    final target = (repository as DeckPickerCustomStudyTargetProvider)
        .captureCustomStudyTarget(deck, visibleProfileId: profile);
    if (target == null) return null;
    bool ownerCurrent() =>
        mounted &&
        identical(repository, widget.repository) &&
        profile == widget.profileId &&
        widget.reviewLaunchGeneration == generation &&
        target.isCurrent();
    bool sessionCurrent() =>
        ownerCurrent() &&
        identical(session, _reviewerSession) &&
        _reviewerDeckId.value == target.deckId.toString() &&
        session.phase == ReviewSessionPhase.finished &&
        !session.isBusy &&
        session.error == null &&
        (session is! ReviewSessionControllerAdapter || !session.ratingPending);
    return ReviewerFinishedCustomStudy(
      isCurrent: sessionCurrent,
      changes: target.ownerChanges,
      hasCards: (routeCurrent) =>
          target.hasCards(() => sessionCurrent() && routeCurrent()),
      open: (routeCurrent) async {
        bool current() => sessionCurrent() && routeCurrent();
        if (!current()) return;
        final route = ModalRoute.of(context);
        if (route == null || !route.isCurrent) return;
        final result = await _customStudy(
          deck,
          reviewerTarget: target,
          reviewerCurrent: current,
        );
        if (!current() || !route.isCurrent || result == null || !result.changed) {
          return;
        }
        if (result.filteredDeckId != null) {
          // The actual write receipt has selected the filtered session.
          // Return through the existing Deck Picker close/refresh route.
          _closeReviewer();
          return;
        }
        // Limit extension changes the real scheduler queue. Never call
        // start() on the finished session or replay its previous answer.
        // First unmount/dispose the old reviewer, then open a new session
        // only if the captured owner and actual selected deck still match.
        if (result.selectedDeckId != target.deckId) {
          _closeReviewer();
          return;
        }
        _closeReviewer();
        final actionGeneration = _deckActionGeneration;
        final selectionGeneration = _selectionGeneration;
        bool canReopen() =>
            ownerCurrent() &&
            _deckActionGeneration == actionGeneration &&
            _selectionGeneration == selectionGeneration &&
            _reviewerDeckId.value == null &&
            _reviewerSession == null &&
            identical(ModalRoute.of(context), route) &&
            route.isCurrent;
        await WidgetsBinding.instance.endOfFrame;
        if (!canReopen()) return;
        final actualSelected = await target.readSelectedDeckId(canReopen);
        if (!canReopen() || actualSelected != target.deckId) return;
        if (repository is! DeckPickerExactStudyProvider) return;
        final replacement = (repository as DeckPickerExactStudyProvider)
            .createReviewSession(deck);
        if (!canReopen()) {
          replacement.dispose();
          return;
        }
        setState(() {
          _reviewerDeckId.value = target.deckId.toString();
          _reviewerProfileId.value = profile;
          _reviewerCardId.value = null;
          _reviewerShowingAnswer.value = false;
          _reviewerSession = replacement;
          _reviewerRestoreError = null;
          _reviewerFinishedCustomStudy = _captureReviewerFinishedCustomStudy(
            replacement,
            deck,
          );
        });
        widget.onReviewerRouteChanged?.call(true);
        if (mounted) _reload();
      },
    );
  }

  void _createReviewerSession(
    DeckPickerExactStudyProvider provider,
    DeckPickerDeck deck,
    String savedId,
  ) {
    try {
      final session = provider.createReviewSession(deck);
      setState(() {
        _reviewerSession = session;
        _reviewerRestoreError = null;
        _reviewerFinishedCustomStudy = _captureReviewerFinishedCustomStudy(
          session,
          deck,
        );
      });
    } on Object {
      if (mounted && _reviewerDeckId.value == savedId) {
        setState(() => _reviewerRestoreError = 'deck-unavailable');
      }
    }
  }

  void _closeReviewer() {
    _invalidateCustomStudyFlow();
    _reviewerFinishedCustomStudy = null;
    _deckActionGeneration++;
    setState(() {
      _reviewerDeckId.value = null;
      _reviewerProfileId.value = null;
      _reviewerCardId.value = null;
      _reviewerShowingAnswer.value = false;
      _reviewerSession = null;
      _reviewerRestoreError = null;
      _load = _requestDecks();
    });
    widget.onReviewerRouteChanged?.call(false);
    final refresh = widget.onDeckDataChanged;
    if (refresh != null) unawaited(refresh());
  }

  void _reload() {
    if (_customStudyFlow != null) _invalidateCustomStudyFlow();
    setState(() {
      _deckActionGeneration++;
      _load = _requestDecks();
    });
    final refresh = widget.onDeckDataChanged;
    if (refresh != null) unawaited(refresh());
  }

  DeckPickerCommittedImportRecoveryProvider? _committedRecoveryProvider() {
    final repository = widget.repository;
    return repository is DeckPickerCommittedImportRecoveryProvider
        ? repository as DeckPickerCommittedImportRecoveryProvider
        : null;
  }

  CommittedCollectionReopen? _currentCommittedRecovery() =>
      _committedRecoveryProvider()?.committedImportRecoveryFor(
        widget.profileId,
      );

  void _watchCommittedRecovery() {
    unawaited(_committedRecoverySubscription?.cancel());
    final repository = widget.repository;
    final profile = widget.profileId;
    final generation = _committedReopenViewGeneration;
    final provider = _committedRecoveryProvider();
    _observedCommittedRecovery = provider?.committedImportRecoveryFor(profile);
    if (provider == null) {
      _committedRecoverySubscription = null;
      return;
    }
    _committedRecoverySubscription = provider.committedImportRecoveryChanges
        .listen((change) {
          if (!mounted ||
              !identical(repository, widget.repository) ||
              profile != widget.profileId ||
              generation != _committedReopenViewGeneration) {
            return;
          }
          final pending = provider.committedImportRecoveryFor(profile);
          final previous = _observedCommittedRecovery;
          if (!identical(change, pending) && !identical(change, previous)) {
            return;
          }
          setState(() {
            _observedCommittedRecovery = pending;
            if (pending != null && !identical(previous, pending)) {
              _loadGeneration++;
              _loadedDecks = const [];
              _load = Future.value(const <DeckPickerDeck>[]);
            }
            if (identical(previous, change) && change.reopenedCurrentOwner) {
              _deferredCommittedRefresh = change;
            }
          });
          _finishCommittedRefresh();
        });
  }

  void _finishCommittedRefresh() {
    final recovery = _deferredCommittedRefresh;
    if (recovery == null) return;
    if (!recovery.reopenedCurrentOwner) {
      _deferredCommittedRefresh = null;
      return;
    }
    if (ModalRoute.isCurrentOf(context) == false ||
        !(widget.canReopenCommittedImport?.call() ?? true)) {
      return;
    }
    _deferredCommittedRefresh = null;
    _loadedDecks = const [];
    _selectionGeneration++;
    _selectionTail = Future<void>.value();
    _selectedExactId = null;
    _reload();
  }

  Future<void> _reopenCommittedImport(
    CommittedCollectionReopen recovery,
    DeckPickerCommittedImportRecoveryProvider provider,
  ) async {
    final owner = widget.profileId;
    final repository = widget.repository;
    final generation = _committedReopenViewGeneration;
    final route = ModalRoute.of(context);
    bool current() =>
        mounted &&
        widget.profileId == owner &&
        identical(widget.repository, repository) &&
        generation == _committedReopenViewGeneration &&
        route?.isCurrent != false &&
        (widget.canReopenCommittedImport?.call() ?? true);
    if (!current() || !recovery.isPending || recovery.isOpening) return;
    try {
      await provider.reopenCommittedImport(recovery, stillCurrent: current);
    } on Object {
      // The runtime publishes a retryable failure only to the current owner.
    }
  }

  Future<void> _checkDatabase() async {
    if (widget.repository is! DeckPickerDatabaseCheckProvider ||
        _checkingDatabase ||
        _confirmingDatabaseCheck) {
      return;
    }
    // Bind the confirmation to the collection selected when the user
    // requested the check. A profile switch while the dialog is open must not
    // redirect the repair to a different collection.
    final repository = widget.repository;
    final profileId = widget.profileId;
    final provider = repository as DeckPickerDatabaseCheckProvider;
    final capacityProvider =
        provider is DeckPickerDatabaseCheckCapacityTargetProvider
        ? provider as DeckPickerDatabaseCheckCapacityTargetProvider
        : null;
    final capacityTarget = capacityProvider
        ?.captureDatabaseCheckCapacityTarget();
    final check = capacityProvider != null
        ? capacityTarget?.check
        : provider is DeckPickerDatabaseCheckTargetProvider
        ? (provider as DeckPickerDatabaseCheckTargetProvider)
              .captureDatabaseCheckTarget()
        : provider.checkDatabase;
    final strings = AppLocalizations.of(context)!;
    if (check == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.databaseCheckFailed(strings.tryAgain))),
      );
      return;
    }
    bool targetIsCurrent() =>
        mounted &&
        widget.profileId == profileId &&
        identical(widget.repository, repository) &&
        ModalRoute.of(context)?.isCurrent != false &&
        (capacityTarget?.isCurrent() ?? true);
    setState(() => _confirmingDatabaseCheck = true);
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: Text(strings.checkDatabase),
          content: Text(strings.databaseCheckConfirmation),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(strings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(strings.ok),
            ),
          ],
        ),
      );
      if (confirmed != true || !targetIsCurrent()) return;
      // Legacy providers and failed probes cannot prove available space.
      DatabaseCheckVolumeCapacity measured = (
        collectionBytes: null,
        availableBytes: null,
        source: DatabaseCheckCapacitySource.unknown,
      );
      if (capacityTarget != null) {
        try {
          measured = await capacityTarget.readCapacity();
        } on Exception {
          // Keep the unknown measurement; programmer errors still propagate.
        }
      }
      if (!targetIsCurrent()) return;
      final capacity = classifyDatabaseCheckCapacity(
        collectionBytes: measured.collectionBytes,
        availableBytes: measured.availableBytes,
        source: measured.source,
      );
      if (capacity != DatabaseCheckCapacity.sufficient) {
        final continueAnyway = await _showDatabaseCheckCapacityWarning(
          strings,
          capacity,
          measured,
        );
        if (continueAnyway != true || !targetIsCurrent()) return;
      }
      setState(() => _checkingDatabase = true);
    } finally {
      if (mounted) setState(() => _confirmingDatabaseCheck = false);
    }
    if (!mounted) return;
    final progressNotifier = ValueNotifier<DatabaseCheckProgress?>(null);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          final strings = AppLocalizations.of(dialogContext)!;
          return PopScope(
            canPop: false,
            child: AlertDialog(
              title: Text(strings.databaseCheckProgressTitle),
              content: ValueListenableBuilder<DatabaseCheckProgress?>(
                valueListenable: progressNotifier,
                builder: (context, progress, _) => Row(
                  children: [
                    const SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Text(
                        progress == null
                            ? strings.databaseCheckProgressTitle
                            : _databaseCheckStageLabel(strings, progress),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    try {
      late final DatabaseCheckResult result;
      try {
        result = await check(
          onProgress: (progress) {
            progressNotifier.value = progress;
          },
        );
      } catch (error) {
        if (!mounted) return;
        Navigator.of(context, rootNavigator: true).pop();
        final strings = AppLocalizations.of(context)!;
        final message = error is CollectionIntegrityException
            ? strings.databaseCheckCorrupt
            : strings.databaseCheckFailed(strings.tryAgain);
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(strings.checkDatabase),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(strings.close),
              ),
            ],
          ),
        );
        return;
      }
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      await _showDatabaseCheckResult(result);
      _reload();
    } finally {
      progressNotifier.dispose();
      if (mounted) {
        setState(() {
          _checkingDatabase = false;
        });
      }
    }
  }

  Future<bool?> _showDatabaseCheckCapacityWarning(
    AppLocalizations strings,
    DatabaseCheckCapacity capacity,
    DatabaseCheckVolumeCapacity measured,
  ) {
    final bytes = measured.collectionBytes;
    final requiredSpace = bytes == null || bytes.isNegative
        ? strings.databaseCheckCapacityReference
        : strings.databaseCheckCapacityBytes((bytes * BigInt.two).toString());
    final description = capacity == DatabaseCheckCapacity.insufficient
        ? strings.databaseCheckCapacityInsufficient(
            requiredSpace,
            measured.availableBytes!.toString(),
          )
        : strings.databaseCheckCapacityUnknown(requiredSpace);
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('database-check-capacity-warning'),
        scrollable: true,
        title: Text(strings.checkDatabase),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.databaseCheckCapacityContinue),
          ),
        ],
      ),
    );
  }

  Future<void> _showDatabaseCheckResult(DatabaseCheckResult result) async {
    final strings = AppLocalizations.of(context)!;
    final messages = <String>[];
    void add(int count, String Function(int) message) {
      if (count > 0) messages.add(message(count));
    }

    if (result.coreProblems case final coreProblems?) {
      messages.addAll(coreProblems);
    } else {
      add(result.notetypesRecovered, strings.databaseCheckNotetypesRecovered);
      add(result.newCardPositionsFixed, strings.databaseCheckNewCardsFixed);
      add(
        result.invalidCardPropertiesFixed + result.filteredCardsFixed,
        strings.databaseCheckCardPropertiesFixed,
      );
      add(
        result.cardLastReviewTimesFixed,
        strings.databaseCheckLastReviewTimeFixed,
      );
      add(result.orphanedCardsRemoved, strings.databaseCheckOrphanCardsRemoved);
      add(
        result.missingDecksRecovered + result.missingDeckNamesRecovered,
        strings.databaseCheckDecksRecovered,
      );
      add(
        result.noteFieldCountMismatches,
        strings.databaseCheckNoteFieldCountsFixed,
      );
      add(result.noteTagsFixed, strings.databaseCheckNoteTagsFixed);
      add(
        result.futureNoteModificationTimesFixed,
        (count) =>
            strings.databaseCheckFutureNoteModificationTimesFixed('$count'),
      );
      add(
        result.missingCardsRegenerated,
        strings.databaseCheckMissingCardsRegenerated,
      );
      add(
        result.duplicateCardOrdinalsRemoved,
        strings.databaseCheckDuplicateCardsRemoved,
      );
      add(
        result.cardsWithoutTemplateRemoved,
        strings.databaseCheckCardsWithoutTemplateRemoved,
      );
      add(result.revlogRowsFixed, strings.databaseCheckRevlogFixed);
      add(result.invalidUtf8NotesFixed, strings.databaseCheckInvalidUtf8Fixed);
      add(result.invalidIdsFixed, strings.databaseCheckInvalidIdsFixed);
      if (result.nextNewPositionFixed) {
        messages.add(strings.databaseCheckNextPositionFixed);
      }
      if (!result.isComplete) {
        messages.addAll(result.unsupportedRepairCategories);
      }
    }
    if (messages.isEmpty) {
      messages.add(strings.databaseCheckRebuilt);
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.checkDatabase),
        content: SingleChildScrollView(child: Text(messages.join('\n'))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(strings.close),
          ),
        ],
      ),
    );
  }

  String _databaseCheckStageLabel(
    AppLocalizations strings,
    DatabaseCheckProgress progress,
  ) =>
      progress.stageLabel ??
      switch (progress.stage) {
        DatabaseCheckStage.integrity => strings.databaseCheckStageIntegrity,
        DatabaseCheckStage.optimize => strings.databaseCheckStageOptimize,
        DatabaseCheckStage.cards => strings.databaseCheckStageCards,
        DatabaseCheckStage.notes =>
          progress.total > 0
              ? strings.databaseCheckNotesProgress(
                  progress.current,
                  progress.total,
                )
              : strings.databaseCheckStageNotes,
        DatabaseCheckStage.history => strings.databaseCheckStageHistory,
      };

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final repository = widget.repository;
    if (repository is DeckPickerCommittedImportRecoveryProvider) {
      final provider = repository as DeckPickerCommittedImportRecoveryProvider;
      final recovery = provider.committedImportRecoveryFor(widget.profileId);
      if (recovery != null) {
        final busy = recovery.isOpening;
        return Scaffold(
          appBar: AppBar(
            leading: widget.onClose == null
                ? null
                : BackButton(onPressed: widget.onClose),
            title: Text(s.importDeck),
          ),
          body: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    recovery.hasReopenFailure
                        ? s.collectionImportReopenFailed
                        : s.collectionImportCommittedUnavailable,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  if (busy) const LinearProgressIndicator(),
                  FilledButton(
                    key: const ValueKey('reopen-imported-collection'),
                    onPressed: busy
                        ? null
                        : () => unawaited(
                            _reopenCommittedImport(recovery, provider),
                          ),
                    child: Text(s.collectionImportReopen),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    }
    if (_reviewerDeckId.value != null) {
      final session = _reviewerSession;
      final reviewerDeck = session == null
          ? null
          : _findDeck(_loadedDecks, Int64.parseInt(_reviewerDeckId.value!));
      final hasOptions =
          reviewerDeck != null &&
          (reviewerDeck.filtered
              ? widget.repository is FilteredDeckEditorProvider
              : widget.repository is DeckPickerOptionsProvider);
      final content = _reviewerRestoreError != null
          ? Scaffold(
              appBar: AppBar(
                leading: MergeSemantics(
                  child: Semantics(
                    label: s.backToDecks,
                    child: BackButton(onPressed: _closeReviewer),
                  ),
                ),
                title: Text(s.reviewerTitle),
              ),
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.deckActionFailed),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _closeReviewer,
                      child: Text(s.backToDecks),
                    ),
                  ],
                ),
              ),
            )
          : session == null
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : ReviewerScreen(
              key: ValueKey((widget.profileId, _reviewerDeckId.value, session)),
              controller: session,
              profileId: widget.profileId,
              selectedStudyDeckId: Int64.parseInt(_reviewerDeckId.value!),
              onClose: _closeReviewer,
              finishedCustomStudy: _reviewerFinishedCustomStudy,
              onOpenStatistics: _openStatistics,
              onOpenDeckOptions: !hasOptions
                  ? null
                  : () async {
                      if (!identical(_reviewerSession, session)) return false;
                      final deck = _findDeck(
                        _loadedDecks,
                        Int64.parseInt(_reviewerDeckId.value!),
                      );
                      if (deck == null ||
                          deck.filtered != reviewerDeck.filtered) {
                        return false;
                      }
                      final history =
                          widget.repository is DeckPickerCollectionUndoProvider
                          ? widget.repository
                                as DeckPickerCollectionUndoProvider
                          : null;
                      final before = history?.collectionUndoGeneration;
                      if (deck.filtered) {
                        await _editFilteredOptions(
                          deck,
                          ++_deckActionGeneration,
                        );
                      } else {
                        await _editDeckOptions(deck);
                      }
                      return mounted &&
                          identical(session, _reviewerSession) &&
                          history != null &&
                          history.collectionUndoGeneration != before &&
                          history.collectionUndoHasEntryAtCurrentGeneration &&
                          history.canUndoCollectionOperation;
                    },
              onOpenCardInfo: widget.cardInfoLoader == null
                  ? null
                  : (cardId) => unawaited(_openCardInfo(cardId)),
              resumeCheckpoint: _restoredReviewerCheckpoint(),
              onShowingAnswerChanged: (showingAnswer) {
                if (mounted && _reviewerDeckId.value != null) {
                  _reviewerShowingAnswer.value = showingAnswer;
                  _reviewerProfileId.value = widget.profileId;
                  _reviewerCardId.value = showingAnswer
                      ? session.current?.card.id.toString()
                      : null;
                }
              },
            );
      return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _closeReviewer();
        },
        child: content,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) =>
          _buildDeckPickerContent(context, s, constraints.maxWidth),
    );
  }

  Widget _buildDeckPickerContent(
    BuildContext context,
    AppLocalizations s,
    double availableWidth,
  ) {
    final showSearchAction = _hasSearchableDeckList || _showFilter;
    final showPreferences = !_showFilter && widget.onOpenPreferences != null;
    final syncProvider = widget.repository is DeckPickerSyncAccountProvider
        ? widget.repository as DeckPickerSyncAccountProvider
        : null;
    final showSync = !_showFilter && (syncProvider?.canSync ?? false);
    final showStatistics = !_showFilter;
    final showMedia = !_showFilter && _statisticsMediaProvider != null;
    final showMaintenance =
        !_showFilter && widget.repository is DeckPickerDatabaseCheckProvider;
    final showUnavailable =
        !_showFilter &&
        !showMaintenance &&
        ((syncProvider != null && !syncProvider.canSync) ||
            _statisticsMediaProvider == null);
    final showEmptyCards =
        !_showFilter &&
        widget.repository is EmptyCardsProvider &&
        (widget.repository as EmptyCardsProvider).isEmptyCardsAvailable;
    final secondaryActions = [
      showPreferences,
      showSync,
      showStatistics,
      showMedia,
      showUnavailable,
      showEmptyCards,
      showMaintenance,
    ].where((visible) => visible).length;
    // Preserve the normal toolbar when it fits. On small screens reserve room
    // for the leading button and title instead of shrinking touch targets.
    final leadingWidth = widget.onClose != null || Navigator.canPop(context)
        ? 56.0
        : 0.0;
    final compactActions =
        secondaryActions > 1 &&
        availableWidth <
            leadingWidth +
                96 +
                48 * (1 + (showSearchAction ? 1 : 0) + secondaryActions);
    List<PopupMenuEntry<String>> unavailableEntries() => [
      if (widget.repository is DeckPickerSyncAccountProvider &&
          !(widget.repository as DeckPickerSyncAccountProvider).canSync)
        PopupMenuItem(value: 'sync', child: Text(s.syncUnavailable)),
      if (_statisticsMediaProvider == null)
        PopupMenuItem(
          value: 'statistics-report',
          child: Text(s.statisticsReportUnavailable),
        ),
      if (_statisticsMediaProvider == null)
        PopupMenuItem(
          value: 'media-check',
          child: Text(s.mediaCheckUnavailable),
        ),
    ];

    List<PopupMenuEntry<String>> maintenanceEntries({
      bool Function()? ownerCurrent,
    }) => [
      if (widget.repository is DeckPickerUndoHistoryStatusProvider)
        _CollectionUndoHistoryMenuEntry(
          updates: _undoHistoryMenuUpdates,
          read: (token) => mounted && (ownerCurrent?.call() ?? true)
              ? _readUndoHistoryMenu(token)
              : (phase: _UndoHistoryPhase.unavailable, snapshot: null),
          strings: s,
          onOpen: (token, menuCurrent) => _openUndoHistoryMenu(
            token,
            () => menuCurrent() && (ownerCurrent?.call() ?? true),
          ),
          onClose: _closeUndoHistoryMenu,
        ),
      PopupMenuItem(
        value: 'check-database',
        enabled: !_checkingDatabase && !_confirmingDatabaseCheck,
        child: Text(s.checkDatabase),
      ),
      ...unavailableEntries(),
    ];

    Future<void> openCompactMenu(BuildContext buttonContext) async {
      if (!mounted || _compactToolbarMenu != null || _showFilter) return;
      final repository = widget.repository;
      final profile = widget.profileId;
      final generation = _committedReopenViewGeneration;
      final route = ModalRoute.of(this.context);
      final preferences = widget.onOpenPreferences;
      final ownerProvider = repository is DeckPickerCompactToolbarOwnerProvider
          ? repository as DeckPickerCompactToolbarOwnerProvider
          : null;
      final ownerCurrent = ownerProvider?.captureCompactToolbarOwner(profile);
      if (ownerProvider != null && ownerCurrent == null) return;
      bool sameOwner() =>
          mounted &&
          identical(widget.repository, repository) &&
          widget.profileId == profile &&
          generation == _committedReopenViewGeneration &&
          identical(ModalRoute.of(this.context), route) &&
          route?.isActive == true &&
          !_showFilter &&
          (ownerCurrent?.call() ?? true);
      if (!sameOwner() || route?.isCurrent != true) return;

      final sync = repository is DeckPickerSyncAccountProvider
          ? repository as DeckPickerSyncAccountProvider
          : null;
      final empty = repository is EmptyCardsProvider
          ? repository as EmptyCardsProvider
          : null;
      final maintenance = repository is DeckPickerDatabaseCheckProvider;
      final items = <PopupMenuEntry<String>>[
        if (preferences != null)
          PopupMenuItem(
            key: const ValueKey('deck-picker-preferences'),
            value: 'preferences',
            child: Text(s.preferencesTitle),
          ),
        if (sync?.canSync == true)
          PopupMenuItem(
            key: const ValueKey('deck-picker-sync'),
            value: 'sync-account',
            child: Text(s.deckPickerSyncAccount),
          ),
        PopupMenuItem(
          key: const ValueKey('deck-picker-statistics'),
          value: 'statistics',
          child: Text(s.statistics),
        ),
        if (_statisticsMediaProvider != null)
          PopupMenuItem(
            key: const ValueKey('deck-picker-media-check'),
            value: 'media',
            child: Text(s.mediaCheck),
          ),
        if (empty?.isEmptyCardsAvailable == true)
          PopupMenuItem(
            key: const ValueKey('deck-picker-empty-cards'),
            value: 'empty-cards',
            child: Text(s.emptyCardsTitle),
          ),
        if (maintenance)
          ...maintenanceEntries(
            ownerCurrent: () => buttonContext.mounted && sameOwner(),
          )
        else
          ...unavailableEntries(),
      ];

      final button = buttonContext.findRenderObject();
      final overlay = Navigator.of(buttonContext).overlay?.context
          .findRenderObject();
      if (button is! RenderBox ||
          overlay is! RenderBox ||
          !button.hasSize ||
          !overlay.hasSize) {
        return;
      }
      final position = RelativeRect.fromRect(
        Rect.fromPoints(
          button.localToGlobal(Offset.zero, ancestor: overlay),
          button.localToGlobal(
            button.size.bottomRight(Offset.zero),
            ancestor: overlay,
          ),
        ),
        Offset.zero & overlay.size,
      );
      final receipt = Object();
      _compactToolbarMenu = receipt;
      String? selected;
      try {
        // The originating closure owns the result, even if the button is
        // rebuilt, moved to the wide toolbar, or replaced while the menu is open.
        selected = await showMenu<String>(
          context: buttonContext,
          position: position,
          items: items,
        );
      } finally {
        if (identical(_compactToolbarMenu, receipt)) {
          _compactToolbarMenu = null;
        }
      }
      if (!mounted) return;
      if (selected == null || !sameOwner() || route?.isCurrent != true) return;
      switch (selected) {
        case 'preferences':
          if (identical(widget.onOpenPreferences, preferences)) {
            preferences?.call();
          }
        case 'sync-account':
          if (sync != null && sync.canSync) {
            _showSyncAccount(sync);
          }
        case 'statistics':
          _openStatistics();
        case 'media':
          if (_statisticsMediaProvider != null) {
            _openMediaCheck();
          }
        case 'empty-cards':
          if (empty != null && empty.isEmptyCardsAvailable) {
            _openEmptyCards();
          }
        case 'check-database':
          if (maintenance && !_checkingDatabase && !_confirmingDatabaseCheck) {
            _checkDatabase();
          }
        case 'sync':
          if (sync != null && !sync.canSync) {
            ScaffoldMessenger.of(this.context).showSnackBar(
              SnackBar(content: Text(_unavailableActionMessage(s, selected))),
            );
          }
        case 'statistics-report':
        case 'media-check':
          if (_statisticsMediaProvider == null) {
            ScaffoldMessenger.of(this.context).showSnackBar(
              SnackBar(content: Text(_unavailableActionMessage(s, selected))),
            );
          }
      }
    }

    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is! KeyUpEvent ||
            event.logicalKey != LogicalKeyboardKey.keyA ||
            _searchFocusNode.hasFocus) {
          return KeyEventResult.ignored;
        }
        if (widget.repository is DeckPickerNewNotePortProvider) {
          _addNoteForCurrentDeck();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Scaffold(
        appBar: AppBar(
          leading: widget.onClose == null
              ? null
              : MergeSemantics(
                  child: Semantics(
                    label: s.backToDecks,
                    child: BackButton(onPressed: widget.onClose),
                  ),
                ),
          title: _showFilter
              ? TextField(
                  autofocus: true,
                  controller: _filterController,
                  focusNode: _searchFocusNode,
                  decoration: InputDecoration(
                    hintText: s.searchDecks,
                    border: InputBorder.none,
                    suffixIcon: MergeSemantics(
                      child: Semantics(
                        label: s.clearSearch,
                        child: IconButton(
                          tooltip: s.clearSearch,
                          onPressed: _clearSearch,
                          icon: const Icon(Icons.clear),
                        ),
                      ),
                    ),
                  ),
                  onChanged: (v) => setState(() => _filter = v),
                )
              : Text(s.deckPickerTitle),
          actions: [
            if (showSearchAction)
              MergeSemantics(
                child: Semantics(
                  label: _showFilter ? s.closeSearch : s.searchDecks,
                  child: IconButton(
                    key: const ValueKey('deck-picker-search'),
                    tooltip: _showFilter ? s.closeSearch : s.searchDecks,
                    onPressed: _toggleSearch,
                    icon: Icon(_showFilter ? Icons.close : Icons.search),
                  ),
                ),
              ),
            if (!compactActions && showPreferences)
              MergeSemantics(
                child: Semantics(
                  label: s.preferencesTitle,
                  child: IconButton(
                    key: const ValueKey('deck-picker-preferences'),
                    tooltip: s.preferencesTitle,
                    onPressed: widget.onOpenPreferences,
                    icon: const Icon(Icons.settings_outlined),
                  ),
                ),
              ),
            if (!compactActions && showSync)
              IconButton(
                key: const ValueKey('deck-picker-sync'),
                tooltip: s.deckPickerSyncAccount,
                onPressed: () => _showSyncAccount(
                  widget.repository as DeckPickerSyncAccountProvider,
                ),
                icon: const Icon(Icons.sync),
              ),
            MergeSemantics(
              child: Semantics(
                label: s.refreshDecks,
                child: IconButton(
                  tooltip: s.refreshDecks,
                  onPressed: _reload,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ),
            if (!compactActions && showStatistics)
              MergeSemantics(
                child: Semantics(
                  label: s.statistics,
                  child: IconButton(
                    key: const ValueKey('deck-picker-statistics'),
                    tooltip: s.statistics,
                    onPressed: _openStatistics,
                    icon: const Icon(Icons.bar_chart),
                  ),
                ),
              ),
            if (!compactActions && showMedia)
              IconButton(
                key: const ValueKey('deck-picker-media-check'),
                tooltip: s.mediaCheck,
                onPressed: _openMediaCheck,
                icon: const Icon(Icons.perm_media_outlined),
              ),
            if (!compactActions && showUnavailable)
              PopupMenuButton<String>(
                key: const ValueKey('deck-picker-unavailable-actions'),
                tooltip: s.unavailableFeatures,
                icon: const Icon(Icons.more_vert),
                onSelected: (value) => ScaffoldMessenger.of(context)
                    .showSnackBar(
                      SnackBar(
                        content: Text(_unavailableActionMessage(s, value)),
                      ),
                    ),
                itemBuilder: (context) => unavailableEntries(),
              ),
            if (!compactActions && showEmptyCards)
              IconButton(
                key: const ValueKey('deck-picker-empty-cards'),
                tooltip: s.emptyCardsTitle,
                onPressed: _openEmptyCards,
                icon: const Icon(Icons.cleaning_services_outlined),
              ),
            if (!compactActions && showMaintenance)
              MergeSemantics(
                child: Semantics(
                  label: s.checkDatabase,
                  child: PopupMenuButton<String>(
                    key: const ValueKey('deck-picker-maintenance-menu'),
                    tooltip: s.checkDatabase,
                    onSelected: (value) {
                      if (value == 'check-database') {
                        _checkDatabase();
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(_unavailableActionMessage(s, value)),
                          ),
                        );
                      }
                    },
                    itemBuilder: (context) => maintenanceEntries(),
                  ),
                ),
              ),
            if (compactActions)
              Builder(
                builder: (buttonContext) => IconButton(
                  key: ValueKey(
                    showMaintenance
                        ? 'deck-picker-maintenance-menu'
                        : showUnavailable
                        ? 'deck-picker-unavailable-actions'
                        : 'deck-picker-more-actions',
                  ),
                  tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                  onPressed: () => openCompactMenu(buttonContext),
                  icon: const Icon(Icons.more_vert),
                ),
              ),
          ],
        ),
        body: DropTarget(
          enable: _supportsFilesByDrop,
          onDragDone: _receive,
          child: FutureBuilder<List<DeckPickerDeck>>(
            future: _load,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return Center(
                  child: Semantics(
                    label: s.loadingDecks,
                    child: const CircularProgressIndicator(),
                  ),
                );
              }
              if (snapshot.hasError) {
                final unavailable = snapshot.error is UnsupportedError;
                return _MessageState(
                  icon: unavailable
                      ? Icons.cloud_off_outlined
                      : Icons.error_outline,
                  message: unavailable ? s.decksUnavailable : s.deckLoadFailed,
                  actionLabel: unavailable ? null : s.tryAgain,
                  onAction: unavailable ? null : _reload,
                );
              }
              final decks = snapshot.data ?? const <DeckPickerDeck>[];
              if (decks.isEmpty) {
                return _MessageState(
                  icon: Icons.layers_outlined,
                  message: s.noDecks,
                );
              }
              final deckIndex = <int, DeckPickerDeck>{};
              final tree = DeckNode.syntheticRoot(
                children: decks
                    .map((deck) => _toDeckNode(deck, 0, deckIndex))
                    .toList(growable: false),
              );
              final visible = tree.filterAndFlattenDisplay(
                DeckFilters.create(_filter),
                selectedDeckId: _selectedDisplayId(deckIndex) ?? -1,
              );
              if (visible.isEmpty) {
                return _MessageState(
                  icon: Icons.search_off,
                  message: s.noDeckMatches,
                );
              }
              return LayoutBuilder(
                builder: (context, c) {
                  final wide = c.maxWidth >= 760;
                  return Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: wide ? 960 : double.infinity,
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                              children: [
                                for (final row in visible)
                                  _deckTile(row, deckIndex[row.did]!, s),
                              ],
                            ),
                          ),
                          if (_selectedExactId != null)
                            SafeArea(
                              top: false,
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  12,
                                  12,
                                  wide ? 12 : 88,
                                  12,
                                ),
                                child: SizedBox(
                                  width: wide ? 320 : double.infinity,
                                  child: FilledButton.icon(
                                    key: const ValueKey('deck-study-selected'),
                                    onPressed: () => _studyDeck(
                                      _findDeck(decks, _selectedExactId!)!,
                                    ),
                                    icon: const Icon(Icons.play_arrow),
                                    label: Text(s.study),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
        floatingActionButton: _showAddActions
            ? _addActions(s)
            : MergeSemantics(
                child: Semantics(
                  label: s.deckPickerAdd,
                  child: FloatingActionButton(
                    key: const ValueKey('deck-picker-add'),
                    heroTag: 'deck-picker-add',
                    tooltip: s.deckPickerAdd,
                    onPressed: () => setState(() => _showAddActions = true),
                    child: const Icon(Icons.add),
                  ),
                ),
              ),
      ),
    );
  }

  ReviewSessionCheckpoint? _restoredReviewerCheckpoint() {
    final profileId = widget.profileId;
    final cardId = int.tryParse(_reviewerCardId.value ?? '');
    if (!_reviewerShowingAnswer.value ||
        profileId == null ||
        _reviewerProfileId.value != profileId ||
        cardId == null) {
      return null;
    }
    return ReviewSessionCheckpoint(
      profileId: profileId,
      cardId: cardId,
      side: ReviewSessionPhase.answer,
    );
  }

  bool _syncAccountOpen = false;

  Future<void> _showSyncAccount(DeckPickerSyncAccountProvider provider) async {
    if (_syncAccountOpen) return;
    _syncAccountOpen = true;
    try {
      await _openSyncAccount(provider);
    } finally {
      _syncAccountOpen = false;
    }
  }

  Future<void> _openSyncAccount(DeckPickerSyncAccountProvider provider) async {
    final server = TextEditingController();
    final hosted = provider is SelfHostedSyncProvider
        ? provider as SelfHostedSyncProvider
        : null;
    final strings = AppLocalizations.of(context)!;
    final username = TextEditingController();
    final password = TextEditingController();
    sync_proto.SyncAuth? auth;
    var syncState = _SyncDialogState();
    var busy = false;
    var message = '';
    final persistedAuth = provider is DeckPickerPersistedAuthProvider
        ? provider as DeckPickerPersistedAuthProvider
        : null;
    if (persistedAuth != null) {
      try {
        final saved = await persistedAuth.loadSavedAuth();
        if (saved != null) {
          syncState.hasSavedAuth = true;
          server.text = saved.endpoint;
          // Inspecting or forgetting a saved account must never send its token.
          auth = saved;
          message = strings.privateSyncSaved;
        }
      } catch (_) {
        message =
            'Secure saved sign-in is unavailable. Sign in again to continue.';
      }
    }
    Completer<void>? abort;
    Future<void> finishAbort() async {
      final pending = abort;
      if (pending != null) await pending.future;
      abort = null;
    }

    try {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => PopScope<Object?>(
            canPop: !busy,
            child: AlertDialog(
              title: Text(
                hosted == null ? 'Anki account sync' : strings.privateSyncTitle,
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (hosted != null) ...[
                        Text(strings.privateSyncHint),
                        TextField(
                          key: const Key('sync-server'),
                          controller: server,
                          enabled: auth == null && !busy,
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                          enableSuggestions: false,
                          decoration: InputDecoration(
                            labelText: strings.privateSyncServer,
                            hintText: 'https://sync.example.org/',
                          ),
                        ),
                      ],
                      TextField(
                        controller: username,
                        decoration: const InputDecoration(
                          labelText: 'Username',
                        ),
                        enabled: auth == null && !busy,
                        autofillHints: const [AutofillHints.username],
                      ),
                      TextField(
                        controller: password,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Password',
                        ),
                        enabled: auth == null && !busy,
                        autofillHints: const [AutofillHints.password],
                      ),
                      if (busy) ...[
                        const SizedBox(height: 12),
                        const LinearProgressIndicator(),
                      ],
                      if (message.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SelectableText(message),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                if (syncState.hasSavedAuth && persistedAuth != null)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () async {
                            if (busy) return;
                            setDialogState(() => busy = true);
                            try {
                              await persistedAuth.clearSavedAuth();
                              if (!context.mounted) return;
                              syncState = _SyncDialogState();
                              server.clear();
                              password.clear();
                              username.clear();
                              auth = null;
                              syncState.hasSavedAuth = false;
                              setDialogState(
                                () => message = 'Saved account removed.',
                              );
                            } catch (_) {
                              if (context.mounted) {
                                setDialogState(
                                  () => message =
                                      'Secure account storage is unavailable.',
                                );
                              }
                            } finally {
                              if (context.mounted) {
                                setDialogState(() => busy = false);
                              }
                            }
                          },
                    child: const Text('Forget account'),
                  ),
                if (syncState.cancelable)
                  TextButton(
                    onPressed: syncState.cancelRequested
                        ? null
                        : () async {
                            if (syncState.cancelRequested ||
                                !syncState.cancelable) {
                              return;
                            }
                            final pending = abort = Completer<void>();
                            setDialogState(() {
                              syncState.cancelRequested = true;
                              message = 'Cancellation requested.';
                            });
                            try {
                              if (provider is DeckPickerMediaSyncProvider) {
                                await Future.wait([
                                  if (!syncState.mediaOnly)
                                    provider.abortSync(),
                                  (provider as DeckPickerMediaSyncProvider)
                                      .abortMediaSync(),
                                ]);
                              } else {
                                await provider.abortSync();
                              }
                            } catch (_) {
                              // Cancellation is best effort. The operation reports
                              // the authoritative collection and media outcome.
                            } finally {
                              pending.complete();
                            }
                          },
                    child: const Text('Cancel operation'),
                  ),
                TextButton(
                  onPressed: busy ? null : () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
                if (auth == null)
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            setDialogState(() => busy = true);
                            try {
                              final enteredUsername = username.text;
                              final enteredPassword = password.text;
                              username.clear();
                              password.clear();
                              final loggedIn = hosted != null
                                  ? await hosted.loginAt(
                                      endpoint: server.text.trim(),
                                      username: enteredUsername,
                                      password: enteredPassword,
                                    )
                                  : await provider.login(
                                      username: enteredUsername,
                                      password: enteredPassword,
                                    );
                              final currentStatus = await provider.status(
                                loggedIn,
                              );
                              auth = loggedIn;
                              server.text = loggedIn.endpoint;
                              syncState.allowFullUpload = false;
                              syncState.allowFullDownload = false;
                              syncState.transferAwaitingMedia = false;
                              syncState.awaitingMediaStatus = null;
                              var persistenceMessage = '';
                              try {
                                await persistedAuth?.saveAuth(loggedIn);
                                syncState.hasSavedAuth = persistedAuth != null;
                              } catch (_) {
                                persistenceMessage = ' Secure sign-in could not be saved; unsaved sessions end when this dialog closes.';
                              }
                              setDialogState(() {
                                message =
                                    'Signed in. Server status: '
                                    '${currentStatus.required.name}. Run collection sync to check transfer options.'
                                    '$persistenceMessage';
                              });
                            } catch (_) {
                              setDialogState(
                                () => message = 'Sign-in failed. Check the account details and try again.',
                              );
                            } finally {
                              setDialogState(() => busy = false);
                            }
                          },
                    child: const Text('Sign in'),
                  )
                else ...[
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            if (busy) return;
                            setDialogState(() {
                              busy = true;
                              syncState.cancelable = true;
                              syncState.cancelRequested = false;
                            });
                            try {
                              syncState.allowFullUpload = false;
                              syncState.allowFullDownload = false;
                              syncState.serverUsn = null;
                              final mediaProvider =
                                  provider is DeckPickerMediaSyncProvider
                                  ? provider as DeckPickerMediaSyncProvider
                                  : null;
                              var mediaProgress = '';
                              var collectionSyncFinished = false;
                              Future<void> pollMediaSync() async {
                                if (mediaProvider == null) return;
                                while (!syncState.cancelRequested) {
                                  final status = await mediaProvider
                                      .mediaSyncStatus();
                                  if (!status.active &&
                                      collectionSyncFinished) {
                                    if (status.hasProgress()) {
                                      mediaProgress =
                                          'Media: checked ${status.progress.checked}, '
                                          'added ${status.progress.added}, '
                                          'removed ${status.progress.removed}';
                                    }
                                    return;
                                  }
                                  if (status.hasProgress()) {
                                    mediaProgress =
                                        'Media: checked ${status.progress.checked}, '
                                        'added ${status.progress.added}, '
                                        'removed ${status.progress.removed}';
                                    setDialogState(
                                      () => message = mediaProgress,
                                    );
                                  }
                                  await Future<void>.delayed(
                                    const Duration(milliseconds: 500),
                                  );
                                }
                              }

                              // A failed status read cannot undo a completed
                              // collection sync. Only poll again on retry.
                              if (syncState.transferAwaitingMedia) {
                                collectionSyncFinished = true;
                                await pollMediaSync();
                                if (syncState.cancelRequested) {
                                  throw StateError('cancelled');
                                }
                                syncState.transferAwaitingMedia = false;
                                setDialogState(
                                  () => message = mediaProgress.isEmpty
                                      ? 'Collection transfer completed. Media sync is inactive. Completion could not be verified.'
                                      : 'Collection transfer completed.\n$mediaProgress',
                                );
                                return;
                              }
                              final completed = syncState.awaitingMediaStatus;
                              final syncFuture = completed == null
                                  ? provider.syncCollection(auth!)
                                  : Future.value(completed);
                              Object? pollError;
                              final mediaPollFuture = pollMediaSync()
                                  .catchError((Object error) {
                                    pollError = error;
                                  });
                              late final sync_proto.SyncCollectionResponse
                              result;
                              try {
                                result = await syncFuture;
                                if (mediaProvider != null &&
                                    (result.required ==
                                            sync_proto
                                                .SyncCollectionResponse_ChangesRequired
                                                .NO_CHANGES ||
                                        result.required ==
                                            sync_proto
                                                .SyncCollectionResponse_ChangesRequired
                                                .NORMAL_SYNC)) {
                                  syncState.awaitingMediaStatus = result;
                                  if (completed == null) _reload();
                                }
                              } finally {
                                collectionSyncFinished = true;
                                await mediaPollFuture;
                              }
                              if (syncState.cancelRequested) {
                                throw StateError(
                                  'Collection sync was cancelled.',
                                );
                              }
                              if (pollError != null &&
                                  syncState.awaitingMediaStatus != null) {
                                throw pollError!;
                              }
                              final needsMediaSync =
                                  result.required ==
                                      sync_proto
                                          .SyncCollectionResponse_ChangesRequired
                                          .NO_CHANGES ||
                                  result.required ==
                                      sync_proto
                                          .SyncCollectionResponse_ChangesRequired
                                          .NORMAL_SYNC;
                              if (mediaProvider != null &&
                                  needsMediaSync &&
                                  mediaProgress.isEmpty) {
                                var status = await mediaProvider
                                    .mediaSyncStatus();
                                if (syncState.cancelRequested) {
                                  throw StateError('Media sync was cancelled.');
                                }
                                while (status.active) {
                                  if (status.hasProgress()) {
                                    mediaProgress =
                                        'Media: checked ${status.progress.checked}, '
                                        'added ${status.progress.added}, '
                                        'removed ${status.progress.removed}';
                                    setDialogState(
                                      () => message = mediaProgress,
                                    );
                                  }
                                  await Future<void>.delayed(
                                    const Duration(milliseconds: 500),
                                  );
                                  status = await mediaProvider
                                      .mediaSyncStatus();
                                  if (syncState.cancelRequested) {
                                    throw StateError(
                                      'Media sync was cancelled.',
                                    );
                                  }
                                }
                                if (status.hasProgress()) {
                                  mediaProgress =
                                      'Media: checked ${status.progress.checked}, '
                                      'added ${status.progress.added}, '
                                      'removed ${status.progress.removed}';
                                }
                                if (mediaProgress.isEmpty) {
                                  mediaProgress = 'Media sync is inactive. Completion could not be verified.';
                                }
                              }
                              setDialogState(
                                () => syncState.cancelable = false,
                              );
                              syncState.awaitingMediaStatus = null;
                              var persistenceMessage = '';
                              try {
                                await persistedAuth?.saveAuth(auth!);
                                syncState.hasSavedAuth = persistedAuth != null;
                              } catch (_) {
                                persistenceMessage = '\nSecure sign-in could not be saved; unsaved sessions end when this dialog closes.';
                              }
                              // FULL_SYNC does not say which destructive
                              // direction the server permits. Only expose a
                              // transfer action when Core names it explicitly.
                              syncState.allowFullUpload =
                                  result.required ==
                                  sync_proto
                                      .SyncCollectionResponse_ChangesRequired
                                      .FULL_UPLOAD;
                              syncState.allowFullDownload =
                                  result.required ==
                                  sync_proto
                                      .SyncCollectionResponse_ChangesRequired
                                      .FULL_DOWNLOAD;
                              syncState.serverUsn = result.serverMediaUsn;
                              if (result.required ==
                                      sync_proto
                                          .SyncCollectionResponse_ChangesRequired
                                          .NO_CHANGES ||
                                  result.required ==
                                      sync_proto
                                          .SyncCollectionResponse_ChangesRequired
                                          .NORMAL_SYNC) {
                                if (mediaProvider == null) _reload();
                              }
                              setDialogState(() {
                                message =
                                    result.required ==
                                        sync_proto
                                            .SyncCollectionResponse_ChangesRequired
                                            .FULL_SYNC
                                    ? 'Sync conflict needs a full upload or download choice, but the backend did not specify a safe direction. No collection data was replaced.'
                                          '${result.serverMessage.isEmpty ? '' : '\n${result.serverMessage}'}'
                                    : 'Sync response: ${result.required.name}'
                                          '${result.serverMessage.isEmpty ? '' : '\n${result.serverMessage}'}';
                                if (mediaProgress.isNotEmpty) {
                                  message += '\n$mediaProgress';
                                }
                                message += persistenceMessage;
                              });
                            } catch (_) {
                              final completedAction =
                                  syncState.transferAwaitingMedia
                                  ? 'Collection transfer completed.'
                                  : 'Collection sync completed.';
                              setDialogState(
                                () => message = syncState.mediaOnly
                                    ? syncState.cancelRequested
                                          ? '$completedAction Media status check was cancelled.'
                                          : '$completedAction Media status is unavailable.'
                                    : syncState.cancelRequested
                                    ? 'Collection sync was cancelled. Retry when ready.'
                                    : 'Sync failed. Retry the collection sync when ready.',
                              );
                            } finally {
                              syncState.cancelable = false;
                              await finishAbort();
                              setDialogState(() {
                                busy = false;
                              });
                            }
                          },
                    child: Text(
                      !syncState.mediaOnly
                          ? 'Sync collection'
                          : 'Retry media status',
                    ),
                  ),
                  TextButton(
                    onPressed: busy || !syncState.allowFullDownload
                        ? null
                        : () => _confirmFullTransfer(
                            provider,
                            auth!,
                            upload: false,
                            setDialogState: setDialogState,
                            setBusy: (value) => busy = value,
                            setMessage: (value) => message = value,
                            finishAbort: finishAbort,
                            syncState: syncState,
                            setCancelable: (value) =>
                                syncState.cancelable = value,
                            isCancellationRequested: () =>
                                syncState.cancelRequested,
                            clearCancellationRequest: () =>
                                syncState.cancelRequested = false,
                            serverUsn: syncState.serverUsn,
                            clearFullTransferChoices: () {
                              syncState.allowFullUpload = false;
                              syncState.allowFullDownload = false;
                            },
                          ),
                    child: const Text('Full download'),
                  ),
                  FilledButton(
                    onPressed: busy || !syncState.allowFullUpload
                        ? null
                        : () => _confirmFullTransfer(
                            provider,
                            auth!,
                            upload: true,
                            setDialogState: setDialogState,
                            setBusy: (value) => busy = value,
                            setMessage: (value) => message = value,
                            finishAbort: finishAbort,
                            syncState: syncState,
                            setCancelable: (value) =>
                                syncState.cancelable = value,
                            isCancellationRequested: () =>
                                syncState.cancelRequested,
                            clearCancellationRequest: () =>
                                syncState.cancelRequested = false,
                            serverUsn: syncState.serverUsn,
                            clearFullTransferChoices: () {
                              syncState.allowFullUpload = false;
                              syncState.allowFullDownload = false;
                            },
                          ),
                    child: const Text('Full upload'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    } finally {
      server.dispose();
      username.dispose();
      password.dispose();
      auth = null;
    }
  }

  Future<void> _confirmFullTransfer(
    DeckPickerSyncAccountProvider provider,
    sync_proto.SyncAuth auth, {
    required bool upload,
    required StateSetter setDialogState,
    required ValueChanged<bool> setBusy,
    required ValueChanged<String> setMessage,
    required Future<void> Function() finishAbort,
    required _SyncDialogState syncState,
    required ValueChanged<bool> setCancelable,
    required bool Function() isCancellationRequested,
    required VoidCallback clearCancellationRequest,
    required int? serverUsn,
    required VoidCallback clearFullTransferChoices,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm full transfer'),
        content: Text(
          upload
              ? 'Upload this collection and replace the remote copy?'
              : 'Download and replace this local collection?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setDialogState(() {
      setBusy(true);
      setCancelable(provider is! SelfHostedSyncProvider);
      clearCancellationRequest();
    });
    var collectionTransferCompleted = false;
    try {
      if (provider is SelfHostedSyncProvider) {
        try {
          await (provider as SelfHostedSyncProvider).backupBeforeTransfer(auth);
        } catch (_) {
          setDialogState(
            () => setMessage(
              AppLocalizations.of(context)!.privateSyncBackupFailed,
            ),
          );
          return;
        }
        setDialogState(() => setCancelable(true));
      }
      await provider.fullUploadOrDownload(
        auth,
        upload: upload,
        serverUsn: serverUsn,
      );
      collectionTransferCompleted = true;
      clearFullTransferChoices();
      syncState.transferAwaitingMedia =
          serverUsn != null && provider is DeckPickerMediaSyncProvider;
      _reload();
      if (isCancellationRequested()) {
        throw StateError('Full transfer was cancelled.');
      }
      var mediaProgress = '';
      if (serverUsn != null && provider is DeckPickerMediaSyncProvider) {
        final mediaProvider = provider as DeckPickerMediaSyncProvider;
        while (true) {
          final status = await mediaProvider.mediaSyncStatus();
          if (isCancellationRequested()) {
            throw StateError('Media sync was cancelled.');
          }
          if (status.hasProgress()) {
            mediaProgress =
                'Media: checked ${status.progress.checked}, '
                'added ${status.progress.added}, '
                'removed ${status.progress.removed}';
            setDialogState(() => setMessage(mediaProgress));
          }
          if (!status.active) break;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
      }
      setDialogState(() => setCancelable(false));
      var persistenceMessage = '';
      if (provider is DeckPickerPersistedAuthProvider) {
        try {
          await (provider as DeckPickerPersistedAuthProvider).saveAuth(auth);
          syncState.hasSavedAuth = true;
        } catch (_) {
          persistenceMessage = ' Secure sign-in could not be saved; unsaved sessions end when this dialog closes.';
        }
      }
      syncState.transferAwaitingMedia = false;
      setDialogState(
        () => setMessage(
          '${upload ? 'Full upload completed.' : 'Full download completed.'}'
          '${mediaProgress.isEmpty ? '' : '\n$mediaProgress'}'
          '$persistenceMessage',
        ),
      );
    } catch (_) {
      setDialogState(
        () => setMessage(
          isCancellationRequested()
              ? collectionTransferCompleted
                    ? 'The collection transfer completed, but media sync was cancelled. Check media status again.'
                    : 'Full transfer was cancelled. Retry when ready.'
              : collectionTransferCompleted
              ? 'The full transfer completed, but media sync failed or was cancelled. Check media status again.'
              : 'Full transfer failed. Retry when ready.',
        ),
      );
    } finally {
      setCancelable(false);
      await finishAbort();
      setDialogState(() {
        setBusy(false);
      });
    }
  }

  Future<void> _openCardInfo(BigInt cardId) async {
    final loader = widget.cardInfoLoader;
    if (loader == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => CardInfoScreen(cardId: cardId, controller: loader),
      ),
    );
  }

  StatisticsMediaProvider? get _statisticsMediaProvider {
    final repository = widget.repository;
    if (repository is! StatisticsMediaProvider) return null;
    final provider = repository as StatisticsMediaProvider;
    return provider.isLocalStatisticsAvailable ? provider : null;
  }

  String _unavailableActionMessage(AppLocalizations strings, String action) =>
      switch (action) {
        'sync' => strings.syncUnavailable,
        'statistics-report' => strings.statisticsReportUnavailable,
        _ => strings.mediaCheckUnavailable,
      };

  Future<void> _openStatistics() {
    final provider = _statisticsMediaProvider;
    final repository = widget.repository;
    final localProvider =
        provider?.isCoreStatisticsAvailable == false &&
            provider is StatisticsReportSnapshotProvider
        ? provider as StatisticsReportSnapshotProvider
        : null;
    final visibleProfileId = widget.profileId;
    final localAdmission = localProvider?.captureLocalStatisticsRoute(
      visibleProfileId,
    );
    final localPreferences =
        localAdmission != null &&
            localAdmission.isCurrent() &&
            visibleProfileId != null &&
            visibleProfileId.trim().isNotEmpty
        ? LocalStatisticsPreferenceStore(
            profileId: visibleProfileId,
            admission: localAdmission,
          )
        : null;
    final localSearch = localAdmission?.bindSearch(widget.onStatisticsSearch);
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => StatisticsScreen(
          loadDecks: localProvider == null
              ? widget.repository.loadDecks
              : repository.loadDecks,
          localAdmission: localAdmission,
          localPreferences: localPreferences,
          localPreferencesRequired:
              provider?.isCoreStatisticsAvailable == false,
          reportNotice:
              localProvider == null &&
                  (provider == null || provider.isCoreStatisticsAvailable)
              ? null
              : AppLocalizations.of(context)!.statisticsLocalLimitations,
          exportDelivery: widget.exportDelivery,
          printHost:
              localProvider != null ||
                  provider?.isCoreStatisticsAvailable != true
              ? null
              : MethodChannelStatisticsPrintHost(),
          loadReport: provider == null
              ? null
              : (search, days) =>
                    provider.loadStatisticsReport(search: search, days: days),
          loadReportSnapshot: localProvider == null
              ? null
              : (search, days, allCalendarHistory) =>
                    localProvider.loadStatisticsSnapshot(
                      search: search,
                      days: days,
                      allCalendarHistory: allCalendarHistory,
                    ),
          loadGraphPreferences:
              localProvider == null &&
                  provider?.isCoreStatisticsAvailable == true
              ? provider?.loadGraphPreferences
              : null,
          saveGraphPreferences:
              localProvider == null &&
                  provider?.isCoreStatisticsAvailable == true
              ? provider?.saveGraphPreferences
              : null,
          onSearch: localAdmission == null
              ? widget.onStatisticsSearch
              : localSearch,
        ),
      ),
    );
  }

  Future<void> _openMediaCheck() {
    final repository = widget.repository;
    final provider = _statisticsMediaProvider;
    if (repository is! StatisticsMediaProvider || provider == null) {
      return Future.value();
    }
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MediaCheckScreen(provider: provider),
      ),
    );
  }

  Future<void> _openEmptyCards() async {
    final repository = widget.repository;
    if (repository is! EmptyCardsProvider) return;
    final provider = repository as EmptyCardsProvider;
    if (!provider.isEmptyCardsAvailable) return;
    final profile = widget.profileId;
    final selection = _selectionGeneration;
    final route = ModalRoute.of(context);
    bool routeIsCurrent() =>
        mounted &&
        identical(widget.repository, repository) &&
        widget.profileId == profile &&
        _selectionGeneration == selection &&
        route != null &&
        identical(ModalRoute.of(context), route) &&
        route.isCurrent;
    EmptyCardsDeletionResult? outcome;
    final deletedCount = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(
        builder: (_) => EmptyCardsScreen(
          provider: provider,
          onSearch: widget.onStatisticsSearch,
          onDeletionResult: (result) => outcome = result,
        ),
      ),
    );
    if (!mounted) return;
    final result = outcome;
    bool ownerAndRouteAreCurrent() =>
        routeIsCurrent() && (result?.isCurrent?.call() ?? true);
    if (deletedCount == null || !ownerAndRouteAreCurrent()) return;
    if (deletedCount > 0) _reload();
    final strings = AppLocalizations.of(context)!;
    final undo = result?.undo;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          (result?.persistenceUnconfirmed ?? false)
              ? strings.emptyCardsPersistenceUnconfirmed
              : strings.emptyCardsDeletedCount(deletedCount),
        ),
        action:
            deletedCount > 0 &&
                undo != null &&
                (result?.canUndo?.call() ?? false)
            ? SnackBarAction(
                label: strings.collectionOperationUndo(
                  _localizedDeckPickerUndoLabel(strings, 'deleteCards'),
                ),
                onPressed: () async {
                  if (!ownerAndRouteAreCurrent()) return;
                  final EmptyCardsUndoOutcome undoOutcome;
                  try {
                    undoOutcome = await undo(ownerAndRouteAreCurrent);
                  } on Object {
                    if (!mounted) return;
                    if (ownerAndRouteAreCurrent()) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.deckActionFailed)),
                      );
                    }
                    return;
                  }
                  if (!mounted) return;
                  if (!ownerAndRouteAreCurrent()) return;
                  if (undoOutcome != EmptyCardsUndoOutcome.unavailable) {
                    _reload();
                  }
                  final message = switch (undoOutcome) {
                    EmptyCardsUndoOutcome.applied =>
                      strings.emptyCardsUndoApplied,
                    EmptyCardsUndoOutcome.unavailable =>
                      strings.emptyCardsUndoUnavailable,
                    EmptyCardsUndoOutcome.persistenceUnconfirmed =>
                      strings.emptyCardsUndoPersistenceUnconfirmed,
                  };
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text(message)));
                },
              )
            : null,
      ),
    );
  }

  Widget _addActions(AppLocalizations s) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      // Keep import reachable when its backend is missing so the user gets
      // the localized dependency explanation instead of a silently absent route.
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.repository is DeckPickerCsvImportProvider)
            FloatingActionButton.small(
              heroTag: 'incoming-paste',
              tooltip: s.incomingPaste,
              onPressed: () => _receive(),
              child: const Icon(Icons.content_paste),
            ),
          const SizedBox(width: 8),
          Tooltip(
            message: !_supportsFilesByDrop ? s.importDeck : s.incomingHint,
            child: _AddAction(label: s.importDeck, onPressed: _importDeck),
          ),
        ],
      ),
      if (_canImportSharedDecks) ...[
        const SizedBox(height: 8),
        _AddAction(label: s.addSharedDeck, onPressed: _openSharedDecks),
        const SizedBox(height: 8),
      ],
      _AddAction(label: s.createDeck, onPressed: _createDeck),
      const SizedBox(height: 8),
      _AddAction(label: s.createFilteredDeck, onPressed: _createFilteredDeck),
      const SizedBox(height: 8),
      MergeSemantics(
        child: Semantics(
          label: s.close,
          child: FloatingActionButton.small(
            heroTag: 'deck-picker-add-close',
            tooltip: s.close,
            onPressed: () => setState(() => _showAddActions = false),
            child: const Icon(Icons.close),
          ),
        ),
      ),
    ],
  );

  void _onDeckCollapseRouteTransition(AnimationStatus status) {
    // Observe an actual transition even when route-current dependency rebuilds
    // are coalesced. A later return does not revive an admitted old callback.
    if (status != AnimationStatus.dismissed) {
      _invalidateDeckCollapseView();
      return;
    }
    // An animation can finish without another dependency rebuild. Rebind the
    // visible controls on return, without reauthorizing any old closure.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _collapseRoute?.isCurrent == true) {
        setState(() {});
      }
    });
  }

  void _invalidateDeckCollapseView() {
    _collapseViewGeneration++;
    _deckCollapseGroup = null;
  }

  VoidCallback? _captureDeckCollapseAction(DeckPickerDeck deck) {
    final repository = widget.repository;
    final profile = widget.profileId;
    final route = ModalRoute.of(context);
    final view = _collapseViewGeneration;
    final ownerView = _committedReopenViewGeneration;
    final exactId = deck.exactId;
    final provider = repository is DeckPickerCapturedCollapseProvider
        ? repository as DeckPickerCapturedCollapseProvider
        : null;
    final captured = provider == null || exactId == null
        ? null
        : provider.captureDeckCollapse(exactId, visibleProfileId: profile);
    if (provider != null && captured == null) return null;

    bool current() =>
        mounted &&
        identical(widget.repository, repository) &&
        widget.profileId == profile &&
        _collapseViewGeneration == view &&
        _committedReopenViewGeneration == ownerView &&
        identical(ModalRoute.of(context), route) &&
        (route?.isCurrent ?? (provider == null)) &&
        _reviewerDeckId.value == null &&
        (captured?.ownerCurrent() ?? true);

    if (!current()) return null;
    return () {
      if (!current()) return;
      unawaited(_runDeckCollapse(
        repository,
        current,
        captured?.toggle ?? ((_) => repository.toggleDeckExpand(deck.id)),
      ));
    };
  }

  Future<void> _runDeckCollapse(
    DeckPickerRepository repository,
    bool Function() current,
    Future<void> Function(bool Function()) toggle,
  ) async {
    if (!current()) return;
    var group = _deckCollapseGroup;
    if (group == null || !group.current()) {
      final history = repository is DeckPickerCollectionUndoProvider
          ? repository as DeckPickerCollectionUndoProvider
          : null;
      group = _DeckCollapseGroup(
        current: current,
        history: history,
        generation: history?.collectionUndoGeneration,
      );
      _deckCollapseGroup = group;
    }
    final admitted = group;
    admitted.pending++;
    if (_showAddActions) {
      setState(() => _showAddActions = false);
    }
    try {
      await toggle(() =>
          identical(_deckCollapseGroup, admitted) && current());
    } on Object {
      if (identical(_deckCollapseGroup, admitted) && current()) {
        admitted.failed = true;
      }
    } finally {
      admitted.pending--;
      if (admitted.pending == 0 &&
          identical(_deckCollapseGroup, admitted)) {
        _deckCollapseGroup = null;
        if (mounted && admitted.current()) {
          // Do not hide the row while another admitted tap is still pending.
          // The final refresh uses the actual persisted state, never the old
          // rendered boolean or a speculative count of visual clicks.
          _reload();
          final history = admitted.history;
          if (history != null &&
              admitted.generation != history.collectionUndoGeneration &&
              history.collectionUndoHasEntryAtCurrentGeneration &&
              history.canUndoCollectionOperation) {
            _showCollectionUndoSnackbar(
              history,
              generation: history.collectionUndoGeneration,
              failedAfterCommit: admitted.failed,
            );
          } else if (admitted.failed) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(AppLocalizations.of(context)!.deckActionFailed),
              ),
            );
          }
        }
      }
    }
  }

  Widget _deckTile(
    DisplayDeckNode row,
    DeckPickerDeck deck,
    AppLocalizations s,
  ) {
    final label = row.lastDeckNameComponent;
    final selected = _selectedExactId == (deck.exactId ?? Int64(deck.id));
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 500;
        final heading = Row(
          children: [
            SizedBox(
              width: row.depth.clamp(0, 5).toDouble() * (compact ? 8.0 : 20.0),
            ),
            if (row.canCollapse)
              SizedBox(
                width: 40,
                child: MergeSemantics(
                  child: Semantics(
                    label: deck.collapsed
                        ? s.expandDeck(label)
                        : s.collapseDeck(label),
                    child: IconButton(
                      tooltip: deck.collapsed
                          ? s.expandDeck(label)
                          : s.collapseDeck(label),
                      onPressed: _captureDeckCollapseAction(deck),
                      icon: Icon(
                        deck.collapsed
                            ? Icons.chevron_right
                            : Icons.expand_more,
                      ),
                    ),
                  ),
                ),
              )
            else
              const SizedBox(width: 40),
            Expanded(
              child: InkWell(
                onTap: () => _selectDeck(deck),
                onSecondaryTapDown: (_) => _showDeckActions(deck, s),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Icon(
                        deck.children.isNotEmpty
                            ? Icons.folder_open
                            : Icons.style_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: selected ? FontWeight.bold : null,
                              ),
                        ),
                      ),
                      _CountBadge(
                        value: row.newCount,
                        color: Theme.of(context).colorScheme.tertiary,
                        label: s.newCards,
                      ),
                      _CountBadge(
                        value: row.lrnCount,
                        color: Theme.of(context).colorScheme.secondary,
                        label: s.learningCards,
                      ),
                      _CountBadge(
                        value: row.revCount,
                        color: Theme.of(context).colorScheme.primary,
                        label: s.reviewCards,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            MergeSemantics(
              child: Semantics(
                label: s.studyDeck(label),
                child: IconButton(
                  key: ValueKey('deck-study-${deck.id}'),
                  tooltip: s.studyDeck(label),
                  onPressed: () => _studyDeck(deck),
                  icon: const Icon(Icons.play_arrow),
                ),
              ),
            ),
            MergeSemantics(
              child: Semantics(
                label: s.deckActions(label),
                child: IconButton(
                  tooltip: s.deckActions(label),
                  onPressed: () => _showDeckActions(deck, s),
                  icon: const Icon(Icons.more_vert),
                ),
              ),
            ),
          ],
        );
        return Card(
          color: selected
              ? Theme.of(context).colorScheme.secondaryContainer
              : null,
          child: Semantics(
            key: ValueKey('deck-row-${deck.id}'),
            container: true,
            explicitChildNodes: true,
            label:
                '$label, ${s.deckCounts(row.newCount, row.lrnCount, row.revCount)}',
            selected: selected,
            child: compact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      heading,
                      Align(alignment: Alignment.centerRight, child: actions),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: heading),
                      actions,
                    ],
                  ),
          ),
        );
      },
    );
  }

  Future<void> _showDeckActions(DeckPickerDeck deck, AppLocalizations s) async {
    final generation = ++_deckActionGeneration;
    final sourceRepository = widget.repository;
    final sourceProfileId = widget.profileId;
    final runtimeTarget = sourceRepository is DeckPickerConfirmedDeleteProvider
        ? (sourceRepository as DeckPickerConfirmedDeleteProvider)
              .captureDeckDeletionTarget(sourceProfileId)
        : null;
    bool stillOnCollection() =>
        mounted &&
        sourceProfileId == widget.profileId &&
        identical(sourceRepository, widget.repository) &&
        (runtimeTarget?.call() ?? true);
    var canCreateShortcut = false;
    final shortcutHost = widget.shortcutHost;
    if (!deck.filtered && shortcutHost != null) {
      try {
        canCreateShortcut = await shortcutHost.isSupported;
      } on Object catch (error) {
        if (mounted &&
            generation == _deckActionGeneration &&
            _isCurrentNormalDeck(deck)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(s.deckShortcutSupportFailed(error.toString())),
            ),
          );
        }
      }
    }
    if (!mounted || generation != _deckActionGeneration) return;
    if (!_isCurrentNormalDeck(deck) && !deck.filtered) return;
    final action = await showModalBottomSheet<DeckPickerAction>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                deck.name,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (final option in _actionsFor(
              deck,
              includeCreateShortcut: canCreateShortcut,
            ))
              ListTile(
                leading: Icon(_actionIcon(option)),
                title: Text(_actionLabel(option, s)),
                onTap: () => Navigator.pop(context, option),
              ),
          ],
        ),
      ),
    );
    if (action != null) {
      if (!mounted ||
          generation != _deckActionGeneration ||
          sourceProfileId != widget.profileId ||
          !identical(sourceRepository, widget.repository)) {
        return;
      }
      if (action == DeckPickerAction.createShortcut) {
        await _createDeckShortcut(deck, s, generation);
        return;
      }
      if (action == DeckPickerAction.browseCards &&
          widget.onBrowseCards != null) {
        await _browseCards(deck);
      } else if (action == DeckPickerAction.scheduleReminders &&
          widget.onScheduleReminders != null) {
        widget.onScheduleReminders!(
          BigInt.parse((deck.exactId ?? Int64(deck.id)).toString()),
        );
      } else if (action == DeckPickerAction.exportDeck) {
        final repository = widget.repository;
        if (repository is DeckPickerExportDeckProvider) {
          final provider = repository as DeckPickerExportDeckProvider;
          await showDialog<void>(
            context: context,
            builder: (context) => DeckPickerExportDialog(
              decks: _loadedDecks,
              selectedDeckId: deck.exactId ?? Int64(deck.id),
              onExport: (request) =>
                  unawaited(_runDeckExport(provider, request)),
            ),
          );
        } else {
          await _invoke(
            () => Future<void>.error(
              UnsupportedError('Deck export service is not configured.'),
            ),
          );
        }
      } else if (action == DeckPickerAction.addCard &&
          widget.repository is DeckPickerNewNotePortProvider) {
        await _addNote(deck);
      } else if (action == DeckPickerAction.renameDeck &&
          widget.repository is DeckPickerRenameProvider) {
        await _renameDeck(deck, s);
      } else if (action == DeckPickerAction.createSubdeck &&
          widget.repository is DeckPickerCreateSubdeckProvider) {
        await _createSubdeck(deck, s);
      } else if (action == DeckPickerAction.deleteDeck) {
        if (widget.repository is DeckPickerDeleteProvider) {
          if (!stillOnCollection()) return;
          await _confirmDeckDeletion(deck, s, generation, stillOnCollection);
        } else {
          // Never route destructive deletion through the generic fallback.
          return;
        }
      } else if (action == DeckPickerAction.unbury &&
          widget.repository is DeckPickerUnburyProvider) {
        await _unburyDeck(deck, s);
      } else if (action == DeckPickerAction.emptyFilteredDeck &&
          widget.repository is DeckPickerEmptyFilteredDeckProvider) {
        final provider =
            widget.repository as DeckPickerEmptyFilteredDeckProvider;
        await _invoke(() => provider.emptyFilteredDeck(deck));
      } else if (action == DeckPickerAction.rebuildFilteredDeck &&
          widget.repository is DeckPickerRebuildFilteredDeckProvider) {
        final provider =
            widget.repository as DeckPickerRebuildFilteredDeckProvider;
        await _invoke(() => provider.rebuildFilteredDeck(deck));
      } else if (action == DeckPickerAction.customStudy &&
          widget.repository is DeckPickerCustomStudyProvider) {
        await _customStudy(deck);
      } else if (action == DeckPickerAction.editDescription &&
          widget.repository is DeckPickerDescriptionProvider) {
        await _editDescription(deck);
      } else if (action == DeckPickerAction.deckOptions &&
          deck.filtered &&
          widget.repository is FilteredDeckEditorProvider) {
        await _editFilteredOptions(deck, generation);
      } else if (action == DeckPickerAction.deckOptions &&
          !deck.filtered &&
          widget.repository is DeckPickerOptionsProvider) {
        await _editDeckOptions(deck);
      } else {
        await _invoke(
          () => widget.repository.performAction(
            action,
            deck.exactId ?? Int64(deck.id),
          ),
        );
      }
    }
  }

  Future<void> _editFilteredOptions(DeckPickerDeck deck, int generation) async {
    final session = _reviewerSession;
    final reviewerId = _reviewerDeckId.value;
    await _invoke(() async {
      final editor = await (widget.repository as FilteredDeckEditorProvider)
          .editFilteredDeck(deck);
      if (!mounted ||
          generation != _deckActionGeneration ||
          !identical(session, _reviewerSession) ||
          reviewerId != _reviewerDeckId.value) {
        return;
      }
      await _createFilteredDeck(editor: editor);
    });
  }

  bool _isCurrentNormalDeck(DeckPickerDeck deck) {
    final exactId = deck.exactId ?? Int64(deck.id);
    final current = _findDeck(_loadedDecks, exactId);
    return current != null && !current.filtered && current.name == deck.name;
  }

  Future<void> _createDeckShortcut(
    DeckPickerDeck deck,
    AppLocalizations s,
    int actionGeneration,
  ) async {
    final shortcutHost = widget.shortcutHost;
    if (shortcutHost == null || deck.filtered || !_isCurrentNormalDeck(deck)) {
      return;
    }
    try {
      final result = await shortcutHost.requestPin(
        ShortcutData(deck.exactId?.toInt() ?? deck.id, deck.name),
        isNormalDeck: true,
      );
      if (!mounted ||
          actionGeneration != _deckActionGeneration ||
          !_isCurrentNormalDeck(deck)) {
        return;
      }
      final message = switch (result.status) {
        DeckShortcutPinStatus.requested => s.deckShortcutRequestSent,
        DeckShortcutPinStatus.unsupported => s.deckShortcutUnsupported,
        DeckShortcutPinStatus.failed => s.deckShortcutRequestFailed(
          result.error ?? s.deckActionFailed,
        ),
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } on Object catch (error) {
      if (!mounted ||
          actionGeneration != _deckActionGeneration ||
          !_isCurrentNormalDeck(deck)) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.deckShortcutRequestFailed(error.toString()))),
      );
    }
  }

  void _invalidateCustomStudyFlow() {
    if (_customStudyFlow != null) {
      _customStudyFlow = null;
      _customStudyStage.value = null;
    }
    final dialog = _activeCustomStudyDialog;
    if (dialog == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!identical(_activeCustomStudyDialog, dialog)) return;
      final navigator = dialog.navigator;
      if (navigator != null && dialog.isActive) navigator.removeRoute(dialog);
    });
  }

  Future<T?> _ownedCustomStudyDialog<T>(
    bool Function() current,
    Widget Function(BuildContext, bool Function()) builder,
  ) async {
    if (!current() || ModalRoute.of(context)?.isCurrent != true) return null;
    final navigator = Navigator.of(context, rootNavigator: true);
    late final DialogRoute<T> dialog;
    bool dialogCurrent() =>
        current() &&
        identical(_activeCustomStudyDialog, dialog) &&
        identical(dialog.navigator, navigator) &&
        dialog.isCurrent;
    dialog = DialogRoute<T>(
      context: context,
      themes: InheritedTheme.capture(from: context, to: navigator.context),
      builder: (context) => builder(context, dialogCurrent),
    );
    _activeCustomStudyDialog = dialog;
    try {
      final selected = await navigator.push<T>(dialog);
      await dialog.completed;
      return current() ? selected : null;
    } finally {
      if (identical(_activeCustomStudyDialog, dialog)) {
        _activeCustomStudyDialog = null;
      }
    }
  }

  Future<void> _resumeCustomStudyTags() async {
    if (!mounted || _resumingCustomStudy || _customStudyStage.value != 'tags') {
      return;
    }
    _resumingCustomStudy = true;
    try {
      final savedDeckId = Int64.parseInt(
        CustomStudySavedState(
          selectedDeckId: _customStudyDeckId.value,
          selectedCardStateIndex: _customStudyCardStateIndex.value,
        ).requiredDeckId,
      );
      final decks = await _load;
      final deck = _findDeck(decks, savedDeckId);
      if (deck == null ||
          !mounted ||
          (widget.repository is DeckPickerCustomStudyTargetProvider &&
              (_customStudyProfileId.value != widget.profileId ||
                  _customStudyDeckName.value != deck.name))) {
        _customStudyStage.value = null;
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.deckActionFailed),
            ),
          );
        }
        return;
      }
      await _customStudy(deck, resumeTags: true);
    } on Object {
      _customStudyStage.value = null;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.deckActionFailed),
          ),
        );
      }
    } finally {
      _resumingCustomStudy = false;
    }
  }

  Future<CustomStudyExecution?> _customStudy(
    DeckPickerDeck deck, {
    bool resumeTags = false,
    CapturedCustomStudyTarget? reviewerTarget,
    bool Function()? reviewerCurrent,
  }) async {
    if (!mounted || _customStudyFlow != null) return null;
    final repository = widget.repository;
    final profile = widget.profileId;
    final generation = _deckActionGeneration;
    final launchGeneration = widget.reviewLaunchGeneration;
    final session = _reviewerSession;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent || deck.filtered) return null;
    final provider = repository as DeckPickerCustomStudyProvider;
    final target =
        reviewerTarget ??
        (repository is DeckPickerCustomStudyTargetProvider
            ? (repository as DeckPickerCustomStudyTargetProvider)
                  .captureCustomStudyTarget(deck, visibleProfileId: profile)
            : null);
    if (repository is DeckPickerCustomStudyTargetProvider && target == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
      return null;
    }
    final token = Object();
    _customStudyFlow = token;
    bool current() =>
        mounted &&
        identical(_customStudyFlow, token) &&
        identical(repository, widget.repository) &&
        widget.profileId == profile &&
        generation == _deckActionGeneration &&
        launchGeneration == widget.reviewLaunchGeneration &&
        identical(session, _reviewerSession) &&
        route.isActive &&
        identical(ModalRoute.of(context), route) &&
        (target?.isCurrent() ?? true) &&
        (reviewerCurrent?.call() ?? true);
    final isReviewer = reviewerTarget != null;
    final subscription = target?.ownerChanges.listen((_) {
      if (!current() && identical(_customStudyFlow, token)) {
        _invalidateCustomStudyFlow();
      }
    });
    try {
      if (!current()) return null;
      if (target?.hasUnconfirmed() == true) {
        final report = await target!.reviewUnconfirmed(current);
        if (!current()) return null;
        await _ownedCustomStudyDialog<void>(
          current,
          (context, _) => AlertDialog(
            title: Text(AppLocalizations.of(context)!.customStudy),
            content: Text(report),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(AppLocalizations.of(context)!.close),
              ),
            ],
          ),
        );
        return null;
      }
      if (!isReviewer && !resumeTags) {
        _customStudyDeckId.value = (deck.exactId ?? Int64(deck.id)).toString();
        _customStudyProfileId.value = profile;
        _customStudyDeckName.value = deck.name;
        _customStudyStage.value = 'choice';
      }
      final choice = resumeTags
          ? _CustomStudyChoice.tags
          : await _ownedCustomStudyDialog<_CustomStudyChoice>(current, (
              context,
              dialogCurrent,
            ) {
              final strings = AppLocalizations.of(context)!;
              ListTile option(String title, _CustomStudyChoice value) =>
                  ListTile(
                    title: Text(title),
                    onTap: () {
                      if (dialogCurrent()) Navigator.pop(context, value);
                    },
                  );
              return AlertDialog(
                title: Text(strings.customStudy),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      option(
                        strings.customStudyCardStateOrTag,
                        _CustomStudyChoice.tags,
                      ),
                      if (repository is DeckPickerReviewAheadProvider)
                        option(
                          strings.reviewAhead,
                          _CustomStudyChoice.reviewAhead,
                        ),
                      if (repository is DeckPickerForgottenCardsProvider)
                        option(
                          strings.forgottenCards,
                          _CustomStudyChoice.forgotten,
                        ),
                      if (repository is DeckPickerPreviewNewCardsProvider)
                        option(
                          strings.previewNewCards,
                          _CustomStudyChoice.previewNewCards,
                        ),
                      if (repository is DeckPickerExtendLimitsProvider) ...[
                        option(
                          strings.increaseTodaysNewLimit,
                          _CustomStudyChoice.extendNew,
                        ),
                        option(
                          strings.increaseTodaysReviewLimit,
                          _CustomStudyChoice.extendReview,
                        ),
                      ],
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(strings.deckPickerCancel),
                  ),
                ],
              );
            });
      if (!mounted || choice == null || !current()) return null;
      final strings = AppLocalizations.of(context)!;
      late final CustomStudyCommand command;
      String? defaultKey;
      int? defaultValue;
      switch (choice) {
        case _CustomStudyChoice.tags:
          if (!isReviewer) _customStudyStage.value = 'tags';
          final tagOptions = target != null
              ? await target.tagOptions(current)
              : repository is DeckPickerCustomStudyTagDefaultsProvider
              ? await (repository as DeckPickerCustomStudyTagDefaultsProvider)
                    .customStudyTagOptions(deck)
              : CustomStudyTagOptions(
                  tags: await provider.customStudyTags(deck),
                );
          if (!current()) return null;
          if (!isReviewer) {
            final savedState = CustomStudySavedState(
              selectedDeckId: _customStudyDeckId.value,
              selectedCardStateIndex: _customStudyCardStateIndex.value,
            );
            if (Int64.parseInt(savedState.requiredDeckId) !=
                (deck.exactId ?? Int64(deck.id))) {
              throw StateError(
                'Restored Custom Study deck does not match its request',
              );
            }
          }
          final request = await _ownedCustomStudyDialog<CustomStudyTagsRequest>(
            current,
            (_, dialogCurrent) => _CustomStudyTagsDialog(
              tags: tagOptions.tags,
              initialIncludedTags: tagOptions.includedTags,
              initialExcludedTags: tagOptions.excludedTags,
              initialSelectedIndex: isReviewer
                  ? -1
                  : _customStudyCardStateIndex.value,
              onSelectedIndexChanged: (index) {
                if (!isReviewer && dialogCurrent()) {
                  _customStudyCardStateIndex.value = index;
                }
              },
              canConfirm: dialogCurrent,
            ),
          );
          if (request == null || !current()) return null;
          command = CustomStudyCommand.tags(request);
          defaultKey = 'amountOfCards';
          defaultValue = request.cardLimit;
        case _CustomStudyChoice.reviewAhead:
        case _CustomStudyChoice.forgotten:
          if (!isReviewer) _customStudyStage.value = null;
          final ahead = choice == _CustomStudyChoice.reviewAhead;
          final key = ahead ? 'aheadDays' : 'forgottenDays';
          final saved = await SharedPreferencesAsync().getInt(key);
          if (!current()) return null;
          final days = await _ownedCustomStudyDialog<int>(
            current,
            (_, dialogCurrent) => _ReviewAheadDialog(
              initialDays: saved ?? 1,
              hasCards: (value) {
                if (!dialogCurrent()) return Future.value(false);
                if (target != null) {
                  return ahead
                      ? target.hasReviewAheadCards(value, dialogCurrent)
                      : target.hasForgottenCards(value, dialogCurrent);
                }
                return ahead
                    ? (repository as DeckPickerReviewAheadProvider)
                          .hasReviewAheadCards(deck, value)
                    : (repository as DeckPickerForgottenCardsProvider)
                          .hasForgottenCards(deck, value);
              },
              maxDays: ahead ? 99999 : 0x7fffffff,
              title: ahead ? null : strings.forgottenCards,
              daysLabel: ahead ? null : strings.forgottenCardsDays,
              canConfirm: dialogCurrent,
            ),
          );
          if (days == null || !current()) return null;
          command = CustomStudyCommand.days(
            ahead ? CustomStudyMode.reviewAhead : CustomStudyMode.forgotten,
            days,
          );
          defaultKey = key;
          defaultValue = days;
        case _CustomStudyChoice.previewNewCards:
          if (!isReviewer) _customStudyStage.value = null;
          final saved = await SharedPreferencesAsync().getInt('previewDays');
          if (!current()) return null;
          final days = await _ownedCustomStudyDialog<int>(
            current,
            (_, dialogCurrent) => _PreviewNewCardsDialog(
              initialDays: saved ?? 1,
              title: strings.previewNewCards,
              daysLabel: strings.previewNewCardsDays,
              canConfirm: dialogCurrent,
            ),
          );
          if (days == null || !current()) return null;
          command = CustomStudyCommand.days(
            CustomStudyMode.previewNewCards,
            days,
          );
          defaultKey = 'previewDays';
          defaultValue = days;
        case _CustomStudyChoice.extendNew:
        case _CustomStudyChoice.extendReview:
          if (!isReviewer) _customStudyStage.value = null;
          final isNew = choice == _CustomStudyChoice.extendNew;
          final defaults = target != null
              ? await target.limitDefaults(current)
              : await (repository as DeckPickerExtendLimitsProvider)
                    .customStudyLimitDefaults(deck);
          if (!current()) return null;
          final value = await _ownedCustomStudyDialog<int>(
            current,
            (_, dialogCurrent) => _ExtendTodayLimitDialog(
              title: isNew
                  ? strings.increaseTodaysNewLimit
                  : strings.increaseTodaysReviewLimit,
              initialValue: isNew ? defaults.extendNew : defaults.extendReview,
              available: isNew
                  ? defaults.availableNew
                  : defaults.availableReview,
              availableInChildren: isNew
                  ? defaults.availableNewInChildren
                  : defaults.availableReviewInChildren,
              availableText: isNew
                  ? strings.availableNewCards(defaults.availableNew.toString())
                  : strings.availableReviewCards(
                      defaults.availableReview.toString(),
                    ),
              canConfirm: dialogCurrent,
            ),
          );
          if (value == null || !current()) return null;
          command = CustomStudyCommand.limits(
            CustomStudyLimitRequest(
              kind: isNew
                  ? CustomStudyLimitKind.newCards
                  : CustomStudyLimitKind.reviewCards,
              delta: value,
            ),
          );
      }
      if (!current() || !route.isCurrent) return null;
      if (!isReviewer) _customStudyStage.value = null;
      Future<void> saveDefault() async {
        if (defaultKey == null || defaultValue == null || !current()) return;
        try {
          await SharedPreferencesAsync().setInt(defaultKey, defaultValue);
        } on Object {
          // The acknowledged result is independent of a saved default.
        }
      }

      if (target == null) {
        // Existing lightweight/non-collection host providers share the same
        // chooser. Production CollectionDeckPickerRepository never falls
        // through this path when it cannot capture its collection.
        await _invoke(() async {
          if (!current()) return;
          switch (command.mode) {
            case CustomStudyMode.tags:
              await provider.createCustomStudy(deck, command.tags!);
            case CustomStudyMode.reviewAhead:
              await (repository as DeckPickerReviewAheadProvider)
                  .createReviewAhead(deck, command.value);
            case CustomStudyMode.forgotten:
              await (repository as DeckPickerForgottenCardsProvider)
                  .createForgottenCards(deck, command.value);
            case CustomStudyMode.previewNewCards:
              await (repository as DeckPickerPreviewNewCardsProvider)
                  .createPreviewNewCards(deck, command.value);
            case CustomStudyMode.extendNew:
            case CustomStudyMode.extendReview:
              await (repository as DeckPickerExtendLimitsProvider)
                  .extendTodayLimits(
                    deck,
                    CustomStudyLimitRequest(
                      kind: command.mode == CustomStudyMode.extendNew
                          ? CustomStudyLimitKind.newCards
                          : CustomStudyLimitKind.reviewCards,
                      delta: command.value,
                    ),
                  );
          }
          await saveDefault();
        }, reloadOnError: !command.createsFiltered);
        return null;
      }
      final prepared = await target.prepare(command, current);
      if (!current() || !route.isCurrent) return null;
      final replacement = prepared.replacementName;
      bool confirmed = false;
      if (replacement != null) {
        confirmed =
            await _ownedCustomStudyDialog<bool>(
              current,
              (context, dialogCurrent) => AlertDialog(
                title: Text(strings.controlsReplace),
                content: Text(
                  'Replace the existing filtered study session "$replacement"? Its cards will be returned and the session rebuilt.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(strings.deckPickerCancel),
                  ),
                  FilledButton(
                    key: const ValueKey('custom-study-replace-confirm'),
                    onPressed: () {
                      if (dialogCurrent()) Navigator.pop(context, true);
                    },
                    child: Text(strings.controlsReplace),
                  ),
                ],
              ),
            ) ==
            true;
        if (!confirmed || !current() || !route.isCurrent) return null;
      }
      final history = repository is DeckPickerCollectionUndoProvider
          ? repository as DeckPickerCollectionUndoProvider
          : null;
      final undoGeneration = history?.collectionUndoGeneration;
      final result = await prepared.execute(
        replacementConfirmed: confirmed,
        routeCurrent: () => current() && route.isCurrent,
      );
      if (!current() || !route.isCurrent) return null;
      if (result.changed) await saveDefault();
      if (!current() || !route.isCurrent) return null;
      if (!isReviewer && result.changed) {
        _reload();
        if (history != null &&
            target.isCurrent() &&
            identical(repository, widget.repository) &&
            widget.profileId == profile &&
            identical(session, _reviewerSession) &&
            route.isCurrent &&
            undoGeneration != history.collectionUndoGeneration &&
            history.collectionUndoHasEntryAtCurrentGeneration &&
            history.canUndoCollectionOperation) {
          _showCollectionUndoSnackbar(
            history,
            generation: history.collectionUndoGeneration,
          );
        }
      }
      return result;
    } on Object catch (error) {
      if (mounted && current() && route.isCurrent) {
        final unconfirmed = target?.hasUnconfirmed() ?? false;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              unconfirmed
                  ? 'Custom Study result unconfirmed: $error. Open Custom Study to review it without repeating the request.'
                  : '${AppLocalizations.of(context)!.deckActionFailed}: $error',
            ),
          ),
        );
      }
      return null;
    } finally {
      await subscription?.cancel();
      if (identical(_customStudyFlow, token)) {
        _customStudyFlow = null;
        if (!isReviewer) _customStudyStage.value = null;
      }
    }
  }

  Future<void> _editDeckOptions(DeckPickerDeck deck) async {
    final session = _reviewerSession;
    final owner = widget.repository;
    final reviewerId = _reviewerDeckId.value;
    final provider = widget.repository as DeckPickerOptionsProvider;
    final profile = widget.profileId;
    bool routeCurrent() =>
        mounted &&
        identical(owner, widget.repository) &&
        widget.profileId == profile &&
        identical(session, _reviewerSession) &&
        reviewerId == _reviewerDeckId.value;
    final association = owner is DeckPickerPresetAssociationProvider
        ? (owner as DeckPickerPresetAssociationProvider)
              .capturePresetAssociation(deck, visibleProfileId: profile)
        : null;
    bool optionsCurrent() =>
        routeCurrent() && (association?.isCurrent() ?? true);
    void requireOptionsOwner() {
      if (!optionsCurrent()) {
        throw StateError('Options collection changed');
      }
    }

    final fsrsOptimizer =
        widget.repository is DeckPickerFsrsOptimizationProvider
        ? widget.repository as DeckPickerFsrsOptimizationProvider
        : null;
    final currentPresetComputer =
        widget.repository is DeckPickerCurrentPresetFsrsParametersProvider
        ? widget.repository as DeckPickerCurrentPresetFsrsParametersProvider
        : null;
    final fsrsHealthCheckProvider =
        widget.repository is DeckPickerFsrsHealthCheckProvider
        ? widget.repository as DeckPickerFsrsHealthCheckProvider
        : null;
    final canOptimizeFsrs =
        fsrsOptimizer?.canOptimizeFsrsParameters(deck) ?? false;
    final canComputeCurrentPresetFsrs =
        currentPresetComputer?.canComputeCurrentPresetFsrsParameters(deck) ??
        false;
    final undoHistory = widget.repository is DeckPickerCollectionUndoProvider
        ? widget.repository as DeckPickerCollectionUndoProvider
        : null;
    final undoGenerationBefore = undoHistory?.collectionUndoGeneration;
    String? cardStateCustomizerToSave;
    DeckOptionsCollectionSettings? collectionSettingsToSave;
    var undoGenerationBeforeOptimization =
        undoHistory?.collectionUndoGeneration;
    try {
      requireOptionsOwner();
      final limits = await provider.loadDeckOptions(deck);
      if (!optionsCurrent()) return;
      final presetAssociation = association == null
          ? null
          : DeckPresetAssociationSource(
              isCurrent: optionsCurrent,
              available: association.available,
              changes: association.changes,
              load: () async {
                requireOptionsOwner();
                final snapshot = await association.load();
                if (!optionsCurrent() ||
                    limits.presetId == null ||
                    snapshot.presetId != limits.presetId ||
                    snapshot.selectedDeckId !=
                        (deck.exactId ?? Int64(deck.id))) {
                  throw StateError('Options preset changed');
                }
                return snapshot;
              },
            );
      final fsrsHealthCheckEnabled =
          canComputeCurrentPresetFsrs && fsrsHealthCheckProvider != null
          ? fsrsHealthCheckProvider.fsrsHealthCheckEnabled
          : true;
      if (!mounted || !optionsCurrent()) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => DeckOptionsEditor(
          deckName: deck.name,
          presetAssociation: presetAssociation,
          initialNewPerDay: limits.newPerDay,
          initialReviewsPerDay: limits.reviewsPerDay,
          initialAutoAdvance: limits.autoAdvance,
          initialDeckDailyLimitOverrides: limits.deckDailyLimitOverrides,
          initialNewCardsIgnoreReviewLimit: limits.newCardsIgnoreReviewLimit,
          initialApplyAllParentLimits: limits.applyAllParentLimits,
          onCollectionSettingsChanged: (settings) {
            collectionSettingsToSave = settings;
          },
          currentCollectionDay: provider is DeckPickerCollectionDayProvider
              ? () => (provider as DeckPickerCollectionDayProvider)
                    .currentCollectionDay
              : null,
          initialFsrsParameters: limits.fsrsParameters,
          initialFsrsParamSearch: limits.fsrsParamSearch,
          initialIgnoreRevlogsBeforeDate: limits.ignoreRevlogsBeforeDate,
          initialCardStateCustomizer: limits.cardStateCustomizer,
          onCardStateCustomizerChanged: (value) {
            cardStateCustomizerToSave = value;
          },
          onGetIgnoredBeforeCount:
              provider is DeckPickerIgnoredBeforeCountProvider
              ? (date, search) =>
                    (provider as DeckPickerIgnoredBeforeCountProvider)
                        .getIgnoredBeforeCount(deck, date, search)
              : null,
          fsrsParamSearchPlaceholder: limits.fsrsParamSearchPlaceholder,
          enableFsrsLegacyEvaluate: limits.fsrsLegacyEvaluateEnabled,
          onEvaluateFsrsParametersLegacy:
              widget.repository is DeckPickerFsrsLegacyEvaluationProvider
              ? ({
                  required search,
                  required parameters,
                  required onProgress,
                  required shouldAbort,
                }) =>
                    (widget.repository
                            as DeckPickerFsrsLegacyEvaluationProvider)
                        .evaluateFsrsParametersLegacyForDeck(
                          deck,
                          search: search,
                          parameters: parameters,
                          onProgress: onProgress,
                          shouldAbort: shouldAbort,
                        )
              : null,
          initialFsrsDesiredRetention: canComputeCurrentPresetFsrs
              ? limits.desiredRetention
              : null,
          initialHistoricalRetention: limits.historicalRetention,
          initialDefaultHistoricalRetention: limits.defaultHistoricalRetention,
          initialFsrsDeckDesiredRetention: canComputeCurrentPresetFsrs
              ? limits.deckDesiredRetention
              : null,
          enableFsrsDesiredRetentionTabs: canComputeCurrentPresetFsrs,
          initialFsrsHealthCheckEnabled: fsrsHealthCheckEnabled,
          fsrsSimulatorRequest: limits.fsrsSimulatorRequest,
          initialEasyDaysPercentages: limits.easyDaysPercentages,
          initialLearnSteps: limits.learnSteps,
          initialDefaultLearnSteps: limits.defaultLearnSteps,
          initialNewCardInsertOrder: limits.newCardInsertOrder,
          initialNewCardGatherPriority: limits.newCardGatherPriority,
          initialNewCardSortOrder: limits.newCardSortOrder,
          initialNewMix: limits.newMix,
          initialInterdayLearningMix: limits.interdayLearningMix,
          initialReviewOrder: limits.reviewOrder,
          initialDefaultNewCardGatherPriority:
              limits.defaultNewCardGatherPriority,
          initialDefaultNewCardSortOrder: limits.defaultNewCardSortOrder,
          initialDefaultNewMix: limits.defaultNewMix,
          initialDefaultInterdayLearningMix: limits.defaultInterdayLearningMix,
          initialDefaultReviewOrder: limits.defaultReviewOrder,
          initialMaximumReviewInterval: limits.maximumReviewInterval,
          initialDefaultMaximumReviewInterval:
              limits.defaultMaximumReviewInterval,
          initialInitialEase: limits.initialEase,
          initialDefaultInitialEase: limits.defaultInitialEase,
          initialEasyMultiplier: limits.easyMultiplier,
          initialDefaultEasyMultiplier: limits.defaultEasyMultiplier,
          initialIntervalMultiplier: limits.intervalMultiplier,
          initialDefaultIntervalMultiplier: limits.defaultIntervalMultiplier,
          initialHardMultiplier: limits.hardMultiplier,
          initialDefaultHardMultiplier: limits.defaultHardMultiplier,
          initialLapseMultiplier: limits.lapseMultiplier,
          initialDefaultLapseMultiplier: limits.defaultLapseMultiplier,
          initialGraduatingIntervalGood: limits.graduatingIntervalGood,
          initialGraduatingIntervalEasy: limits.graduatingIntervalEasy,
          initialDefaultGraduatingIntervalGood:
              limits.defaultGraduatingIntervalGood,
          initialDefaultGraduatingIntervalEasy:
              limits.defaultGraduatingIntervalEasy,
          initialBuryNew: limits.buryNew,
          initialBuryReviews: limits.buryReviews,
          initialBuryInterdayLearning: limits.buryInterdayLearning,
          initialDisableAutoplay: limits.disableAutoplay,
          initialDefaultDisableAutoplay: limits.defaultDisableAutoplay,
          initialCapAnswerTimeToSecs: limits.capAnswerTimeToSecs,
          initialDefaultCapAnswerTimeToSecs: limits.defaultCapAnswerTimeToSecs,
          initialShowTimer: limits.showTimer,
          initialDefaultShowTimer: limits.defaultShowTimer,
          initialStopTimerOnAnswer: limits.stopTimerOnAnswer,
          initialDefaultStopTimerOnAnswer: limits.defaultStopTimerOnAnswer,
          initialSkipQuestionWhenReplayingAnswer:
              limits.skipQuestionWhenReplayingAnswer,
          initialDefaultSkipQuestionWhenReplayingAnswer:
              limits.defaultSkipQuestionWhenReplayingAnswer,
          initialDefaultBuryNew: limits.defaultBuryNew,
          initialDefaultBuryReviews: limits.defaultBuryReviews,
          initialDefaultBuryInterdayLearning:
              limits.defaultBuryInterdayLearning,
          initialRelearnSteps: limits.relearnSteps,
          initialDefaultRelearnSteps: limits.defaultRelearnSteps,
          initialMinimumLapseInterval: limits.minimumLapseInterval,
          initialDefaultMinimumLapseInterval:
              limits.defaultMinimumLapseInterval,
          initialLeechThreshold: limits.leechThreshold,
          initialDefaultLeechThreshold: limits.defaultLeechThreshold,
          initialLeechAction: limits.leechAction,
          initialDefaultLeechAction: limits.defaultLeechAction,
          initialFsrsEnabled: limits.fsrsEnabled,
          onSimulateFsrsReview:
              widget.repository is DeckPickerFsrsSimulationProvider
              ? (request) =>
                    (widget.repository as DeckPickerFsrsSimulationProvider)
                        .simulateFsrsReviewForDeck(deck, request)
              : null,
          onSimulateFsrsWorkload:
              widget.repository is DeckPickerFsrsSimulationProvider
              ? (request) =>
                    (widget.repository as DeckPickerFsrsSimulationProvider)
                        .simulateFsrsWorkloadForDeck(deck, request)
              : null,
          onComputeOptimalRetention:
              widget.repository is DeckPickerFsrsOptimalRetentionProvider
              ? (request, {required onProgress, shouldAbort}) =>
                    (widget.repository
                            as DeckPickerFsrsOptimalRetentionProvider)
                        .computeOptimalRetentionForDeck(
                          deck,
                          request,
                          onProgress: onProgress,
                          shouldAbort: shouldAbort,
                        )
              : null,
          onFsrsHealthCheckChanged:
              canComputeCurrentPresetFsrs && fsrsHealthCheckProvider != null
              ? (enabled) async {
                  requireOptionsOwner();
                  await fsrsHealthCheckProvider.saveFsrsHealthCheckEnabled(
                    enabled,
                  );
                }
              : null,
          onSave:
              (
                newPerDay,
                reviewsPerDay,
                autoAdvance, {
                fsrsParameters,
                fsrsParamSearch,
                ignoreRevlogsBeforeDate,
                desiredRetention,
                historicalRetention,
                updateDeckDesiredRetention = false,
                deckDesiredRetention,
                fsrsReschedule = false,
                easyDaysPercentages,
                learnSteps,
                newCardInsertOrder,
                newCardGatherPriority,
                newCardSortOrder,
                newMix,
                interdayLearningMix,
                reviewOrder,
                graduatingIntervalGood,
                graduatingIntervalEasy,
                maximumReviewInterval,
                initialEase,
                easyMultiplier,
                intervalMultiplier,
                hardMultiplier,
                lapseMultiplier,
                buryNew,
                buryReviews,
                buryInterdayLearning,
                disableAutoplay,
                skipQuestionWhenReplayingAnswer,
                relearnSteps,
                minimumLapseInterval,
                leechThreshold,
                leechAction,
              }) async {
                requireOptionsOwner();
                try {
                  await provider.saveDeckOptions(
                    deck,
                    newPerDay: newPerDay,
                    reviewsPerDay: reviewsPerDay,
                    autoAdvance: autoAdvance,
                    fsrsParameters: fsrsParameters,
                    fsrsParamSearch: fsrsParamSearch,
                    ignoreRevlogsBeforeDate: ignoreRevlogsBeforeDate,
                    cardStateCustomizer: cardStateCustomizerToSave,
                    newCardsIgnoreReviewLimit:
                        collectionSettingsToSave?.newCardsIgnoreReviewLimit,
                    applyAllParentLimits:
                        collectionSettingsToSave?.applyAllParentLimits,
                    desiredRetention: desiredRetention,
                    historicalRetention: historicalRetention,
                    updateDeckDesiredRetention:
                        updateDeckDesiredRetention == true,
                    deckDesiredRetention: deckDesiredRetention,
                    fsrsReschedule: fsrsReschedule == true,
                    fsrsEnabled: collectionSettingsToSave?.fsrsEnabled,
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
                    disableAutoplay: disableAutoplay,
                    skipQuestionWhenReplayingAnswer:
                        skipQuestionWhenReplayingAnswer,
                    relearnSteps: relearnSteps,
                    minimumLapseInterval: minimumLapseInterval,
                    leechThreshold: leechThreshold,
                    leechAction: leechAction,
                  );
                } on Object {
                  // Storage may commit before a platform flush fails.
                  if (mounted) _reload();
                  rethrow;
                }
              },
          onSaveAndOptimize: canOptimizeFsrs
              ? (
                  newPerDay,
                  reviewsPerDay,
                  autoAdvance, {
                  fsrsParameters,
                  fsrsParamSearch,
                  ignoreRevlogsBeforeDate,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention = false,
                  deckDesiredRetention,
                  fsrsReschedule = false,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  required onProgress,
                  required shouldAbort,
                }) async {
                  requireOptionsOwner();
                  undoGenerationBeforeOptimization =
                      undoHistory?.collectionUndoGeneration;
                  try {
                    await fsrsOptimizer!
                        .saveDeckOptionsAndOptimizeFsrsParametersForDeck(
                          deck,
                          newPerDay: newPerDay,
                          reviewsPerDay: reviewsPerDay,
                          autoAdvance: autoAdvance,
                          fsrsParameters: fsrsParameters,
                          fsrsParamSearch: fsrsParamSearch,
                          ignoreRevlogsBeforeDate: ignoreRevlogsBeforeDate,
                          cardStateCustomizer: cardStateCustomizerToSave,
                          newCardsIgnoreReviewLimit: collectionSettingsToSave
                              ?.newCardsIgnoreReviewLimit,
                          applyAllParentLimits:
                              collectionSettingsToSave?.applyAllParentLimits,
                          desiredRetention: desiredRetention,
                          historicalRetention: historicalRetention,
                          updateDeckDesiredRetention:
                              updateDeckDesiredRetention == true,
                          deckDesiredRetention: deckDesiredRetention,
                          fsrsReschedule: fsrsReschedule == true,
                          fsrsEnabled: collectionSettingsToSave?.fsrsEnabled,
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
                          disableAutoplay: disableAutoplay,
                          skipQuestionWhenReplayingAnswer:
                              skipQuestionWhenReplayingAnswer,
                          relearnSteps: relearnSteps,
                          minimumLapseInterval: minimumLapseInterval,
                          leechThreshold: leechThreshold,
                          leechAction: leechAction,
                          onProgress: onProgress,
                          shouldAbort: shouldAbort,
                        );
                  } on Object {
                    if (!mounted) rethrow;
                    // The transaction may commit before its platform flush
                    // reports a persistence error.
                    _reload();
                    if (undoHistory != null &&
                        undoGenerationBeforeOptimization !=
                            undoHistory.collectionUndoGeneration &&
                        undoHistory.collectionUndoHasEntryAtCurrentGeneration &&
                        undoHistory.canUndoCollectionOperation) {
                      _showCollectionUndoSnackbar(
                        undoHistory,
                        generation: undoHistory.collectionUndoGeneration,
                        failedAfterCommit: true,
                      );
                    }
                    rethrow;
                  }
                }
              : null,
          onComputeFsrsParameters: canComputeCurrentPresetFsrs
              ? ({required onProgress, required shouldAbort}) =>
                    currentPresetComputer!
                        .computeCurrentPresetFsrsParametersForDeck(
                          deck,
                          onProgress: onProgress,
                          shouldAbort: shouldAbort,
                        )
              : null,
          onReloadFsrsParameters: () async =>
              (await provider.loadDeckOptions(deck)).fsrsParameters,
          onSaved: () {
            if (!mounted) return;
            _reload();
            if (undoHistory != null &&
                undoGenerationBefore != undoHistory.collectionUndoGeneration &&
                undoHistory.collectionUndoHasEntryAtCurrentGeneration &&
                undoHistory.canUndoCollectionOperation) {
              _showCollectionUndoSnackbar(
                undoHistory,
                generation: undoHistory.collectionUndoGeneration,
                completionMessage: AppLocalizations.of(context)!
                    .deckOptionsSaved,
              );
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(AppLocalizations.of(context)!.deckOptionsSaved),
                ),
              );
            }
          },
          onOptimize: canOptimizeFsrs
              ? ({
                  required void Function(FsrsTrainingProgress) onProgress,
                  required bool Function() shouldAbort,
                }) {
                  requireOptionsOwner();
                  undoGenerationBeforeOptimization =
                      undoHistory?.collectionUndoGeneration;
                  return _runFsrsOptimization(
                    fsrsOptimizer!,
                    deck,
                    onProgress: onProgress,
                    shouldAbort: shouldAbort,
                    undoHistory: undoHistory,
                    undoGenerationBefore: undoGenerationBeforeOptimization,
                  );
                }
              : null,
          onOptimized: canOptimizeFsrs
              ? () {
                  if (!mounted) return;
                  _reload();
                  if (undoHistory != null &&
                      undoGenerationBeforeOptimization !=
                          undoHistory.collectionUndoGeneration &&
                      undoHistory.collectionUndoHasEntryAtCurrentGeneration &&
                      undoHistory.canUndoCollectionOperation) {
                    _showCollectionUndoSnackbar(
                      undoHistory,
                      generation: undoHistory.collectionUndoGeneration,
                      completionMessage: AppLocalizations.of(context)!
                          .deckOptionsFsrsOptimized,
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(context)!
                              .deckOptionsFsrsOptimized,
                        ),
                      ),
                    );
                  }
                }
              : null,
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _runFsrsOptimization(
    DeckPickerFsrsOptimizationProvider optimizer,
    DeckPickerDeck deck, {
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
    required DeckPickerCollectionUndoProvider? undoHistory,
    required int? undoGenerationBefore,
  }) async {
    try {
      await optimizer.optimizeFsrsParametersForDeck(
        deck,
        onProgress: onProgress,
        shouldAbort: shouldAbort,
      );
    } on Object {
      if (!mounted) rethrow;
      // The transaction may have committed before a platform flush failed.
      _reload();
      if (undoHistory != null &&
          undoGenerationBefore != undoHistory.collectionUndoGeneration &&
          undoHistory.collectionUndoHasEntryAtCurrentGeneration &&
          undoHistory.canUndoCollectionOperation) {
        _showCollectionUndoSnackbar(
          undoHistory,
          generation: undoHistory.collectionUndoGeneration,
          failedAfterCommit: true,
        );
      }
      rethrow;
    }
  }

  Future<void> _editDescription(DeckPickerDeck deck) async {
    final provider = widget.repository as DeckPickerDescriptionProvider;
    final undoHistory = widget.repository is DeckPickerCollectionUndoProvider
        ? widget.repository as DeckPickerCollectionUndoProvider
        : null;
    final undoGenerationBefore = undoHistory?.collectionUndoGeneration;
    try {
      final initial = await provider.loadDescription(deck);
      if (!mounted) return;
      final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => DeckDescriptionEditor(
          initial: initial,
          onSave: (description, markdown) => provider.saveDescription(
            deck,
            description: description,
            markdownDescription: markdown,
          ),
        ),
      );
      if (saved == true && mounted) {
        _reload();
        if (undoHistory != null &&
            undoGenerationBefore != undoHistory.collectionUndoGeneration &&
            undoHistory.collectionUndoHasEntryAtCurrentGeneration &&
            undoHistory.canUndoCollectionOperation) {
          _showCollectionUndoSnackbar(
            undoHistory,
            generation: undoHistory.collectionUndoGeneration,
            completionMessage: AppLocalizations.of(context)!
                .deckDescriptionSaved,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.deckDescriptionSaved),
            ),
          );
        }
      }
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _unburyDeck(DeckPickerDeck deck, AppLocalizations s) async {
    final provider = widget.repository as DeckPickerUnburyProvider;
    final navigator = Navigator.of(context, rootNavigator: true);
    final progress = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 20),
              Expanded(child: Text(s.unburyingDeck)),
            ],
          ),
        ),
      ),
    );
    try {
      final result = await provider.unburyDeck(deck);
      if (navigator.canPop()) navigator.pop();
      await progress;
      if (!mounted) return;
      _reload();
      final message = result.persistenceWarning
          ? '${s.deckUnburiedResult(result.cardsUnburied, result.deckName)}\n${s.deckDeletionFlushWarning}'
          : s.deckUnburiedResult(result.cardsUnburied, result.deckName);
      final undoProvider = widget.repository;
      final undo = undoProvider is DeckPickerCollectionUndoProvider
          ? undoProvider as DeckPickerCollectionUndoProvider
          : null;
      if (undo != null &&
          result.cardsUnburied > 0 &&
          undo.canUndoCollectionOperation &&
          undo.collectionUndoHasEntryAtCurrentGeneration &&
          undo.collectionUndoGeneration == result.collectionUndoGeneration) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            action: SnackBarAction(
              label: s.collectionOperationUndo(
                _localizedDeckPickerUndoLabel(
                  s,
                  undo.collectionUndoLabel,
                  isCustom: undo.collectionUndoIsCustom,
                ),
              ),
              onPressed: () =>
                  _undoDeckUnbury(undo, result.collectionUndoGeneration),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } on Object {
      if (navigator.canPop()) navigator.pop();
      await progress;
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.deckActionFailed)));
    }
  }

  Future<void> _undoDeckUnbury(
    DeckPickerCollectionUndoProvider provider,
    int generation,
  ) async {
    if (!provider.canUndoCollectionOperation ||
        provider.collectionUndoGeneration != generation) {
      return;
    }
    try {
      await provider.undoLastCollectionOperation();
      if (!mounted) return;
      _reload();
      final redoGeneration = provider.collectionUndoGeneration;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.deckUnburyUndone),
          action: SnackBarAction(
            label: AppLocalizations.of(context)!.collectionOperationRedo(
              _localizedDeckPickerUndoLabel(
                AppLocalizations.of(context)!,
                provider.collectionRedoLabel,
                isCustom: provider.collectionRedoIsCustom,
              ),
            ),
            onPressed: () => _redoDeckUnbury(provider, redoGeneration),
          ),
        ),
      );
    } on Object {
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _redoDeckUnbury(
    DeckPickerCollectionUndoProvider provider,
    int generation,
  ) async {
    if (!provider.canRedoCollectionOperation ||
        provider.collectionUndoGeneration != generation) {
      return;
    }
    try {
      await provider.redoLastCollectionOperation();
      if (!mounted) return;
      _reload();
      final undoGeneration = provider.collectionUndoGeneration;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.deckUnburyRedone),
          action: provider.canUndoCollectionOperation
              ? SnackBarAction(
                  label: AppLocalizations.of(context)!.collectionOperationUndo(
                    _localizedDeckPickerUndoLabel(
                      AppLocalizations.of(context)!,
                      provider.collectionUndoLabel,
                      isCustom: provider.collectionUndoIsCustom,
                    ),
                  ),
                  onPressed: () => _undoDeckUnbury(provider, undoGeneration),
                )
              : null,
        ),
      );
    } on Object {
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _confirmDeckDeletion(
    DeckPickerDeck deck,
    AppLocalizations strings,
    int generation,
    bool Function() stillOnCollection,
  ) async {
    final repository = widget.repository;
    final targetId = deck.exactId ?? Int64(deck.id);
    Set<Int64> descendants(DeckPickerDeck parent) => {
      for (final child in parent.children) ...{
        child.exactId ?? Int64(child.id),
        ...descendants(child),
      },
    };

    final affectedChildren = descendants(deck);
    ConfirmedDeckDeletion? delete;
    if (repository is DeckPickerConfirmedDeleteProvider) {
      try {
        delete = await (repository as DeckPickerConfirmedDeleteProvider)
            .prepareDeckDeletion(deck, {targetId, ...affectedChildren});
      } on Object {
        if (mounted &&
            stillOnCollection() &&
            generation == _deckActionGeneration) {
          _reload();
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(strings.deckActionFailed)));
        }
        return;
      }
      if (!mounted ||
          !stillOnCollection() ||
          generation != _deckActionGeneration) {
        return;
      }
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(strings.deleteDeck),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(deck.name),
            Text(strings.deckDeletionSubdeckCount(affectedChildren.length)),
            Text(
              deck.filtered && affectedChildren.isEmpty
                  ? strings.deckDeletionFilteredWarning
                  : strings.deckDeletionRegularWarning,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            key: const ValueKey('confirm-delete-deck'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.deleteDeck),
          ),
        ],
      ),
    );
    if (!stillOnCollection() ||
        confirmed != true ||
        generation != _deckActionGeneration) {
      return;
    }
    final current = _findDeck(_loadedDecks, targetId);
    if (current == null ||
        current.name != deck.name ||
        current.filtered != deck.filtered ||
        !setEquals(descendants(current), affectedChildren)) {
      return;
    }
    await _deleteDeck(
      current,
      strings,
      confirmedDeletion: delete,
      stillOnCollection: stillOnCollection,
    );
  }

  Future<void> _deleteDeck(
    DeckPickerDeck deck,
    AppLocalizations s, {
    ConfirmedDeckDeletion? confirmedDeletion,
    required bool Function() stillOnCollection,
  }) async {
    final provider = widget.repository as DeckPickerDeleteProvider;
    final navigator = Navigator.of(context, rootNavigator: true);
    final progress = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 20),
              Expanded(child: Text(s.deletingDeck)),
            ],
          ),
        ),
      ),
    );
    try {
      final result = await (confirmedDeletion == null
          ? provider.deleteDeck(deck, defaultDeckName: s.collectionDefaultDeck)
          : confirmedDeletion(s.collectionDefaultDeck));
      if (navigator.canPop()) navigator.pop();
      await progress;
      if (!mounted || !stillOnCollection()) return;
      _reload();
      final message = result.persistenceWarning
          ? '${s.deckDeletionResult(result.cardsDeleted, result.deckName)}\n${s.deckDeletionFlushWarning}'
          : s.deckDeletionResult(result.cardsDeleted, result.deckName);
      final undoProvider = widget.repository;
      final undo = undoProvider is DeckPickerCollectionUndoProvider
          ? undoProvider as DeckPickerCollectionUndoProvider
          : null;
      if (undo != null &&
          undo.collectionUndoHasEntryAtCurrentGeneration &&
          undo.canUndoCollectionOperation &&
          undo.collectionUndoGeneration == result.collectionUndoGeneration) {
        final generation = result.collectionUndoGeneration;
        _debugTraceDeckDeletionUndo(() => 'snackbar captured=$generation');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            action: SnackBarAction(
              label: s.collectionOperationUndo(
                _localizedDeckPickerUndoLabel(
                  s,
                  undo.collectionUndoLabel,
                  isCustom: undo.collectionUndoIsCustom,
                ),
              ),
              onPressed: () =>
                  _undoDeckDeletion(undo, generation, stillOnCollection),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } on Object {
      if (navigator.canPop()) navigator.pop();
      await progress;
      if (!mounted || !stillOnCollection()) return;
      _reload();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(s.deckActionFailed)));
    }
  }

  void _debugTraceDeckDeletionUndo(String Function() message) {
    assert(() {
      if (!mounted) return true;
      widget.debugOnDeckDeletionUndo?.call(message());
      return true;
    }());
  }

  Future<void> _undoDeckDeletion(
    DeckPickerCollectionUndoProvider provider,
    int generation,
    bool Function() stillOnCollection,
  ) async {
    _debugTraceDeckDeletionUndo(() => 'callback captured=$generation');
    final onCollection = stillOnCollection();
    final canUndo = onCollection ? provider.canUndoCollectionOperation : null;
    final currentGeneration = canUndo == true
        ? provider.collectionUndoGeneration
        : null;
    _debugTraceDeckDeletionUndo(
      () =>
          'guard stillOnCollection=$onCollection canUndo=$canUndo '
          'captured=$generation current=$currentGeneration',
    );
    if (!onCollection || canUndo != true || currentGeneration != generation) {
      _debugTraceDeckDeletionUndo(() => 'guard returned');
      return;
    }
    try {
      _debugTraceDeckDeletionUndo(() => 'provider invoked');
      await provider.undoLastCollectionOperation();
      _debugTraceDeckDeletionUndo(() => 'provider returned mounted=$mounted');
      if (!mounted || !stillOnCollection()) {
        _debugTraceDeckDeletionUndo(() => 'post-provider guard returned');
        return;
      }
      _reload();
      final redoGeneration = provider.collectionUndoGeneration;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.deckDeletionUndone),
          action: SnackBarAction(
            label: AppLocalizations.of(context)!.collectionOperationRedo(
              _localizedDeckPickerUndoLabel(
                AppLocalizations.of(context)!,
                provider.collectionRedoLabel,
                isCustom: provider.collectionRedoIsCustom,
              ),
            ),
            onPressed: () =>
                _redoDeckDeletion(provider, redoGeneration, stillOnCollection),
          ),
        ),
      );
    } on Object catch (error, stack) {
      _debugTraceDeckDeletionUndo(() {
        if (error is! SqliteException) {
          return 'replay exception=${error.runtimeType}';
        }
        // Match only compile-time SQL. Never print exception messages, bound
        // parameters, unknown SQL, or filesystem locations from the driver.
        final statement = error.causingStatement?.trim().replaceAll(
          RegExp(r'\s+'),
          ' ',
        );
        const templates = <String>[
          'begin exclusive',
          'commit',
          'rollback',
          'DELETE FROM config WHERE key = ?',
          'INSERT OR REPLACE INTO config (key, usn, mtime_secs, val) VALUES (?, ?, ?, ?)',
          'INSERT OR REPLACE INTO decks (id, name, mtime_secs, usn, common, kind) VALUES (?, ?, ?, ?, ?, ?)',
          'DELETE FROM graves WHERE oid = ? AND type = 2',
          'DELETE FROM graves WHERE oid = ? AND type = ?',
          "INSERT OR REPLACE INTO notes ( id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, 0, '')",
          'INSERT OR REPLACE INTO cards ( id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          'INSERT OR IGNORE INTO revlog ( id, cid, usn, ease, ivl, lastIvl, factor, time, type ) VALUES ( CASE WHEN ?1 AND ?2 IN (SELECT id FROM revlog) THEN (SELECT max(id) + 1 FROM revlog) ELSE ?2 END, ?, ?, ?, ?, ?, ?, ?, ? )',
          'UPDATE col SET mod = ?',
        ];
        final template = templates.firstWhere(
          (candidate) => candidate == statement,
          orElse: () => '<unlisted>',
        );
        return 'deck-delete/undo sqlite primary=${error.resultCode} '
            'extended=${error.extendedResultCode} template=$template\n$stack';
      });
      if (!mounted || !stillOnCollection()) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _redoDeckDeletion(
    DeckPickerCollectionUndoProvider provider,
    int generation,
    bool Function() stillOnCollection,
  ) async {
    if (!stillOnCollection() ||
        !provider.canRedoCollectionOperation ||
        provider.collectionUndoGeneration != generation) {
      return;
    }
    try {
      await provider.redoLastCollectionOperation();
      if (!mounted || !stillOnCollection()) return;
      _reload();
      final strings = AppLocalizations.of(context)!;
      final label = _localizedDeckPickerUndoLabel(
        strings,
        provider.collectionUndoLabel,
        isCustom: provider.collectionUndoIsCustom,
      );
      final undoGeneration = provider.collectionUndoGeneration;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.deckDeletionRedone),
          action: provider.canUndoCollectionOperation
              ? SnackBarAction(
                  label: strings.collectionOperationUndo(label),
                  onPressed: () => _undoDeckDeletion(
                    provider,
                    undoGeneration,
                    stillOnCollection,
                  ),
                )
              : null,
        ),
      );
    } on Object {
      if (!mounted || !stillOnCollection()) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _renameDeck(DeckPickerDeck deck, AppLocalizations s) async {
    final provider = widget.repository as DeckPickerRenameProvider;
    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        var available = provider.isDeckNameAvailable(deck, deck.name);
        var value = deck.name;
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(s.renameDeck),
            content: TextFormField(
              key: const ValueKey('rename-deck-name'),
              initialValue: value,
              autofocus: true,
              decoration: InputDecoration(
                labelText: s.newDeckName,
                errorText: value.trim().isEmpty || available
                    ? null
                    : s.deckNameExists,
              ),
              onChanged: (newValue) => setDialogState(() {
                value = newValue;
                available = provider.isDeckNameAvailable(deck, newValue);
              }),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(s.deckPickerCancel),
              ),
              FilledButton(
                onPressed: value.trim().isEmpty || !available
                    ? null
                    : () => Navigator.pop(context, value),
                child: Text(s.rename),
              ),
            ],
          ),
        );
      },
    );
    if (name != null) {
      await _invoke(() => provider.renameDeck(deck, name), reloadOnError: true);
    }
  }

  Future<void> _createSubdeck(DeckPickerDeck parent, AppLocalizations s) async {
    final provider = widget.repository as DeckPickerCreateSubdeckProvider;
    final name = await showDialog<String>(
      context: context,
      builder: (context) {
        var available = provider.isSubdeckNameAvailable(parent, '');
        var value = '';
        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(s.createSubdeck),
            content: TextFormField(
              key: const ValueKey('subdeck-name'),
              initialValue: value,
              autofocus: true,
              decoration: InputDecoration(
                labelText: s.deckName,
                errorText:
                    value.isEmpty ||
                        value.replaceAll('"', '').isEmpty ||
                        available
                    ? null
                    : s.deckNameExists,
              ),
              onChanged: (newValue) => setDialogState(() {
                value = newValue;
                available = provider.isSubdeckNameAvailable(parent, newValue);
              }),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(s.deckPickerCancel),
              ),
              FilledButton(
                onPressed: value.isEmpty || !available
                    ? null
                    : () => Navigator.pop(context, value),
                child: Text(s.create),
              ),
            ],
          ),
        );
      },
    );
    if (name != null) {
      await _invoke(
        () => provider.createSubdeck(parent, name),
        reloadOnError: true,
      );
    }
  }

  Future<void> _addNote(DeckPickerDeck deck) async {
    final repository = widget.repository;
    if (repository is! DeckPickerNewNotePortProvider) return;
    final notePortProvider = repository as DeckPickerNewNotePortProvider;
    try {
      // AnkiDroid's DeckPickerViewModel.addNote() calls decks.select() for
      // the context-menu deck before navigating to NoteEditorDestination.AddNote.
      final newNotePort = await notePortProvider.selectDeckAndCreateNewNotePort(
        deck,
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => NoteEditorScreen.newNote(newNotePort: newNotePort),
        ),
      );
      if (!mounted) return;
      _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _addNoteForCurrentDeck() async {
    final repository = widget.repository;
    if (repository is! DeckPickerNewNotePortProvider) return;
    final portProvider = repository as DeckPickerNewNotePortProvider;
    try {
      final newNotePort = await portProvider.createNewNotePortForCurrentDeck(
        selectedDeckId: _selectedExactId,
      );
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => NoteEditorScreen.newNote(newNotePort: newNotePort),
        ),
      );
      if (!mounted) return;
      _reload();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _browseCards(DeckPickerDeck deck) async {
    setState(() => _showAddActions = false);
    try {
      final repository = widget.repository;
      if (repository is DeckPickerExactBrowseDeckProvider) {
        final exactBrowser = repository as DeckPickerExactBrowseDeckProvider;
        await exactBrowser.selectDeckForBrowse(deck);
      } else {
        await repository.selectDeck(deck.id);
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.deckActionFailed),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    _reload();
    widget.onBrowseCards?.call(deck.exactId ?? Int64(deck.id));
  }

  List<DeckPickerAction> _actionsFor(
    DeckPickerDeck d, {
    bool includeCreateShortcut = false,
  }) => [
    DeckPickerAction.addCard,
    DeckPickerAction.browseCards,
    if (d.filtered) ...[
      DeckPickerAction.rebuildFilteredDeck,
      DeckPickerAction.emptyFilteredDeck,
    ],
    DeckPickerAction.renameDeck,
    if (!d.filtered) DeckPickerAction.createSubdeck,
    DeckPickerAction.deckOptions,
    if (!d.filtered) DeckPickerAction.customStudy,
    DeckPickerAction.exportDeck,
    if (d.hasBuried) DeckPickerAction.unbury,
    if (!d.filtered) DeckPickerAction.editDescription,
    if (!d.filtered && includeCreateShortcut) DeckPickerAction.createShortcut,
    if (widget.repository.scheduleRemindersEnabled)
      DeckPickerAction.scheduleReminders,
    if (widget.repository is DeckPickerDeleteProvider)
      DeckPickerAction.deleteDeck,
  ];

  bool get _canImportSharedDecks =>
      widget.repository is DeckPickerPackageImportProvider &&
      (widget.repository as DeckPickerPackageImportProvider).canImportPackages;

  Future<void> _openSharedDecks() async {
    setState(() => _showAddActions = false);
    final repository = widget.repository;
    if (repository is! DeckPickerImportProvider ||
        repository is! DeckPickerPackageImportProvider ||
        !(repository as DeckPickerImportProvider).canImportFiles ||
        !(repository as DeckPickerPackageImportProvider).canImportPackages) {
      final strings = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.importUnavailable)));
      return;
    }
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => SharedDecksScreen(
          importer: repository as DeckPickerImportProvider,
          importFilePicker: widget.importFilePicker,
          onImported: _reload,
        ),
      ),
    );
  }

  late final VoidCallback _stopFileDrops;
  // iOS has no receiver. Android document providers grant transient
  // content URI access that desktop_drop releases before Dart reads it.
  // Keep the system picker and explicit Paste available on both.
  bool get _supportsFilesByDrop =>
      kIsWeb ||
      const {
        TargetPlatform.macOS,
        TargetPlatform.linux,
        TargetPlatform.windows,
      }.contains(defaultTargetPlatform);

  bool _receiving = false;

  // Use the same importer for file selection, drag-and-drop, and shared
  // text. On hosts without an OS share receiver (including iOS and Web),
  // the picker and paste action remain available without background reads.
  Future<void> _importDeck() async {
    if (_receiving || _currentCommittedRecovery() != null) return;
    _receiving = true;
    try {
      await _importSource();
    } finally {
      _receiving = false;
    }
  }

  void _scheduleShare() {
    final incoming = widget.incomingShare;
    final owner = widget.profileId;
    if (incoming == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          widget.profileId == owner &&
          widget.incomingShare == incoming) {
        unawaited(_receive(null, incoming).whenComplete(incoming.finish));
      }
    });
  }

  Future<void> _receive([
    DropDoneDetails? drop,
    IncomingShare? incoming,
  ]) async {
    if (_receiving ||
        _currentCommittedRecovery() != null ||
        _reviewerDeckId.value != null ||
        ModalRoute.isCurrentOf(context) == false) {
      return;
    }
    final strings = AppLocalizations.of(context)!;
    final owner = widget.profileId;
    final repository = widget.repository;
    bool active() =>
        mounted &&
        widget.profileId == owner &&
        identical(widget.repository, repository) &&
        _reviewerDeckId.value == null;
    if (incoming != null) incoming.started = true;
    _receiving = true;
    setState(() => _showAddActions = false);
    Uint8List? scope;
    try {
      final items = drop?.files ?? const <DropItem>[];
      if (items.length > 1 ||
          items.isNotEmpty && items.single is! DropItemFile) {
        throw const FormatException();
      }
      final item = items.firstOrNull;
      // On Linux rawText may be an unresolved portal transfer key.
      // Only explicit Paste can supply table text.
      var text = incoming?.text ?? '';
      if (item == null && drop != null) {
        throw const FormatException();
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(strings.incomingTitle),
          content: incoming?.file != null
              ? Text(incoming!.file!.name)
              : item == null
              ? TextFormField(
                  initialValue: text,
                  autofocus: true,
                  minLines: 3,
                  maxLines: 8,
                  decoration: InputDecoration(hintText: strings.incomingText),
                  onChanged: (value) => text = value,
                )
              : Text(item.name),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(strings.deckPickerCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.importDeck),
            ),
          ],
        ),
      );
      if (!active() || confirmed != true) return;
      final ImportFile file;
      if (incoming?.file != null) {
        file = incoming!.file!;
      } else if (item == null) {
        if (text.trim().isEmpty) throw const FormatException();
        file = ImportFile.fromBytes(
          name: 'shared.tsv',
          bytes: utf8.encode(text),
        );
      } else {
        final bookmark = item.extraAppleBookmark;
        if (bookmark != null &&
            bookmark.isNotEmpty &&
            await DesktopDrop.instance.startAccessingSecurityScopedResource(
              bookmark: bookmark,
            )) {
          scope = bookmark;
        }
        if (!active()) return;
        file = ImportFile.fromByteStream(
          name: item.name,
          size: await item.length(),
          byteStream: item.openRead(),
        );
      }
      if (active()) await _importSource(file);
    } catch (_) {
      if (mounted && active()) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.incomingInvalid)));
      }
    } finally {
      _receiving = false;
      if (scope != null) {
        try {
          await DesktopDrop.instance.stopAccessingSecurityScopedResource(
            bookmark: scope,
          );
        } on PlatformException {
          // The host already released access; never retry the import.
        }
      }
    }
  }

  bool _importPending = false;

  Future<void> _importSource([ImportFile? incoming]) async {
    if (_importPending) return;
    _importPending = true;
    try {
      await _importSelectedSource(incoming);
    } finally {
      _importPending = false;
    }
  }

  Future<void> _importSelectedSource(ImportFile? incoming) async {
    setState(() => _showAddActions = false);
    final strings = AppLocalizations.of(context)!;
    final repository = widget.repository;
    final profileId = widget.profileId;
    final importRoute = ModalRoute.of(context);
    final viewGeneration = _committedReopenViewGeneration;
    bool sameViewOwner() =>
        mounted &&
        identical(widget.repository, repository) &&
        widget.profileId == profileId &&
        viewGeneration == _committedReopenViewGeneration &&
        (widget.canReopenCommittedImport?.call() ?? true);
    bool currentViewOwner() =>
        sameViewOwner() && importRoute?.isCurrent != false;
    final isOriginalCollection = repository is DeckPickerImportTargetProvider
        ? (repository as DeckPickerImportTargetProvider).captureImportTarget()
        : null;
    bool isOriginalTarget() =>
        currentViewOwner() && (isOriginalCollection?.call() ?? true);
    if (repository is! DeckPickerImportProvider) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.importUnavailable)));
      return;
    }
    final importer = repository as DeckPickerImportProvider;
    if (!importer.canImportFiles) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.importUnavailable)));
      return;
    }

    try {
      var file = incoming ?? await widget.importFilePicker.pickImportFile();
      if (!mounted) return;
      if (!isOriginalTarget() || file == null) return;
      if (file.name.toLowerCase().endsWith('.colpkg') &&
          (repository is! DeckPickerCollectionPackageImportProvider ||
              !(repository as DeckPickerCollectionPackageImportProvider)
                  .canImportCollectionPackages)) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.restoreCollectionHint)));
        return;
      }
      if (file.kind == ImportFileKind.ankiPackage &&
          (repository is! DeckPickerPackageImportProvider ||
              !(repository as DeckPickerPackageImportProvider)
                  .canImportPackages)) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.packageUnsupported)));
        return;
      }
      if (file.name.toLowerCase().endsWith('.colpkg')) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: Text(strings.coreReplaceTitle),
            content: Text(strings.coreReplaceWarning),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(strings.deckPickerCancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(strings.coreReplaceAction),
              ),
            ],
          ),
        );
        if (!mounted) return;
        if (!isOriginalTarget() || confirmed != true) return;
      }
      if (file.name.toLowerCase().endsWith('.apkg') &&
          repository is DeckPickerCollectionPackageImportProvider &&
          (repository as DeckPickerCollectionPackageImportProvider)
              .canImportCollectionPackages) {
        var includeScheduling = false;
        final selection = await showDialog<bool>(
          context: context,
          builder: (context) => StatefulBuilder(
            builder: (context, setDialogState) => AlertDialog(
              scrollable: true,
              title: Text(strings.importDeck),
              content: CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(strings.includeScheduling),
                value: includeScheduling,
                onChanged: (value) =>
                    setDialogState(() => includeScheduling = value == true),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(strings.deckPickerCancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, includeScheduling),
                  child: Text(strings.importDeck),
                ),
              ],
            ),
          ),
        );
        if (!mounted) return;
        if (!isOriginalTarget() || selection == null) return;
        file = ImportFile.fromByteStream(
          name: file.name,
          size: file.size,
          byteStream: file.openRead(),
          withCoreApkgScheduling: selection,
        );
      }
      if (!mounted) return;
      if (!isOriginalTarget()) return;
      final progressValue = ValueNotifier<ImportProgress?>(null);
      final navigator = Navigator.of(context, rootNavigator: true);
      final progressRoute = DialogRoute<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: ValueListenableBuilder<ImportProgress?>(
              valueListenable: progressValue,
              builder: (context, progress, _) => Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: LinearProgressIndicator(value: progress?.fraction),
                  ),
                  const SizedBox(width: 20),
                  Expanded(child: Text(strings.importInProgress)),
                ],
              ),
            ),
          ),
        ),
      );
      final progress = navigator.push(progressRoute);
      // Local APKG consent runs over this exact progress route, not the
      // uncovered DeckPicker. Any other covering route still blocks consent.
      bool originalProgressTarget() =>
          sameViewOwner() &&
          importRoute?.isActive != false &&
          navigator.mounted &&
          identical(progressRoute.navigator, navigator) &&
          progressRoute.isCurrent &&
          (isOriginalCollection?.call() ?? true);
      try {
        void onProgress(ImportProgress value) {
          progressValue.value = value;
        }

        Future<String?> importCsv(ImportFile selected) {
          if (importer is DeckPickerLocalCsvImportProvider) {
            final local = importer as DeckPickerLocalCsvImportProvider;
            if (local.usesLocalCsv) {
              return local.importLocalCsvWithPreview(
                selected,
                configure: _showCsvImportPreview,
                onProgress: onProgress,
              );
            }
          }
          if (importer is DeckPickerCsvImportProvider) {
            return (importer as DeckPickerCsvImportProvider).importCsv(
              selected,
              configure: _configureCsvImport,
              onProgress: onProgress,
            );
          }
          throw UnsupportedError('CSV import is unavailable on this collection host.');
        }

        final summary = file.isDelimitedText
            ? await importCsv(file)
            : await importer.importFile(
                file.name.toLowerCase().endsWith('.apkg') &&
                        repository
                            is DeckPickerCollectionPackageImportProvider &&
                        !(repository
                                as DeckPickerCollectionPackageImportProvider)
                            .canImportCollectionPackages
                    ? ImportFile.fromByteStream(
                        name: file.name,
                        size: file.size,
                        byteStream: file.openRead(),
                        confirmScheduling: (cards, reviews, duplicates) async {
                          if (!mounted || !originalProgressTarget()) {
                            return false;
                          }
                          final schedulingRoute = DialogRoute<bool>(
                            context: context,
                            builder: (_) => ApkgScheduleDialog(
                              cards: cards,
                              reviews: reviews,
                              duplicates: duplicates,
                            ),
                          );
                          final approved = await navigator.push(
                            schedulingRoute,
                          );
                          await schedulingRoute.completed;
                          return approved == true && originalProgressTarget();
                        },
                      )
                    : file,
                onProgress: onProgress,
              );
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        if (!mounted) return;
        if (!currentViewOwner()) return;
        if (summary == null) return;
        _reload();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.importComplete(summary))),
        );
      } on CollectionImportCommittedReopenException {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        // Even an invalidated action ticket is a committed import: never
        // fall through to the generic picker Retry.
        return;
      } on CollectionImportCommittedFlushException {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        if (!mounted) return;
        if (!currentViewOwner()) return;
        _reload();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The import committed, but saving browser storage failed. '
              'Changes are in memory and may be lost on reload. '
              'Review the collection before importing again.',
            ),
          ),
        );
      } on ImportDeckOverrideConflict catch (error) {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        if (!mounted) return;
        if (!currentViewOwner()) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.importDeckConflict(error.row, error.deck)),
          ),
        );
      } on CsvEncodingError catch (error) {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        if (!mounted) return;
        if (!currentViewOwner()) return;
        // This typed error comes from the local CSV parser before any import
        // write, not from the native Core import path.
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.userMessage)));
      } on CsvDestinationError catch (error) {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        if (!mounted) return;
        if (!currentViewOwner()) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.csvDestinationError(error.row))),
        );
      } on ApkgImportCancelled {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        if (!mounted) return;
        if (!currentViewOwner()) return;
      } on CollectionApkgImportRejectedException catch (error) {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        if (!mounted) return;
        if (!currentViewOwner()) return;
        final reason = error.message.toLowerCase();
        final message = switch (reason) {
          _ when reason.startsWith('apkg conflict:') => error.message,
          _ when reason.contains("too many package entries") =>
            strings.packageEntries,
          _ when reason.contains('scheduling') || reason.contains('history') =>
            strings.packageScheduling,
          _
              when reason.contains('matching normal decks') ||
                  reason.contains('multiple decks') =>
            strings.packageDecks,
          _ when reason.contains('compatible note type') =>
            strings.packageTypes,
          _ when reason.contains('conflicts with files') =>
            strings.packageConflict,
          _ when reason.contains('card count exceeds') =>
            strings.packageLimitCards,
          _ when reason.contains('note count exceeds') =>
            strings.packageLimitNotes,
          _ when reason.contains('too many decks') => strings.packageLimitDecks,
          _ when reason.contains('note type count exceeds') =>
            strings.packageLimitTypes,
          _ when reason.contains('tag count exceeds') =>
            strings.packageLimitTags,
          _ when reason.contains('too many tags') =>
            strings.packageLimitNoteTags,
          _ when reason.contains('count exceeds 200') =>
            strings.packageLimitFields,
          _ when reason.contains('64 mib') => strings.packageSize,
          _
              when reason.contains('mib') ||
                  reason.contains('too large') ||
                  reason.contains('size limit') =>
            strings.packageCapacity,
          _ => strings.packageInvalid,
        };
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      } on CollectionApkgImportRollbackException catch (error) {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        if (!mounted) return;
        if (!currentViewOwner()) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      } on Object {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        await progress;
        if (!mounted) return;
        if (!currentViewOwner()) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.importFailed),
            action: SnackBarAction(
              label: strings.importRetry,
              onPressed: () => unawaited(_importDeck()),
            ),
          ),
        );
      } finally {
        if (navigator.mounted && progressRoute.isActive) {
          navigator.removeRoute(progressRoute);
        }
        progressValue.dispose();
      }
    } on Object {
      if (!mounted) return;
      if (!currentViewOwner()) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.importFailed),
          action: SnackBarAction(
            label: strings.importRetry,
            onPressed: () => unawaited(_importDeck()),
          ),
        ),
      );
    }
  }

  Future<import_proto.CsvMetadata?> _configureCsvImport(
    import_proto.CsvMetadata source, {
    required Future<import_proto.CsvMetadata> Function(
      import_proto.CsvMetadata_Delimiter delimiter,
    )
    refreshPreview,
  }) => _showCsvImportPreview(
    (metadata: source, rowIssue: null),
    refreshPreview: (delimiter) async => (
      metadata: await refreshPreview(delimiter),
      rowIssue: null,
    ),
  );

  Future<import_proto.CsvMetadata?> _showCsvImportPreview(
    DeckPickerCsvPreview source, {
    required Future<DeckPickerCsvPreview> Function(
      import_proto.CsvMetadata_Delimiter delimiter,
    )
    refreshPreview,
  }) async {
    final labels = AppLocalizations.of(context)!;
    var metadata = source.metadata.deepCopy();
    var rowIssue = source.rowIssue;
    final deckId = TextEditingController(
      text: metadata.hasDeckId() ? metadata.deckId.toString() : '',
    );
    final notetypeId = TextEditingController(
      text: metadata.hasGlobalNotetype()
          ? metadata.globalNotetype.id.toString()
          : '',
    );
    final fieldColumns = TextEditingController(
      text: metadata.hasGlobalNotetype()
          ? metadata.globalNotetype.fieldColumns.join(',')
          : '',
    );
    String? previewFailure;
    var previewInProgress = false;
    var previewGeneration = 0;
    try {
      return await showDialog<import_proto.CsvMetadata>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(labels.csvPreviewTitle),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.csvColumns(
                        metadata.columnLabels
                            .map(
                              (label) => switch (label) {
                                '@deck' => AppLocalizations.of(
                                  context,
                                )!.csvDeckColumn,
                                '@notetype' => AppLocalizations.of(
                                  context,
                                )!.csvTypeColumn,
                                _ => label,
                              },
                            )
                            .join(' · '),
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final row in metadata.preview.take(3))
                      Text(row.vals.join('  |  '), maxLines: 2),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<import_proto.CsvMetadata_Delimiter>(
                      initialValue: metadata.delimiter,
                      decoration: InputDecoration(
                        labelText: labels.csvPreviewDelimiter,
                      ),
                      items: [
                        for (final delimiter
                            in import_proto.CsvMetadata_Delimiter.values)
                          DropdownMenuItem(
                            value: delimiter,
                            child: Text(switch (delimiter) {
                              import_proto.CsvMetadata_Delimiter.TAB =>
                                labels.csvPreviewTab,
                              import_proto.CsvMetadata_Delimiter.COMMA =>
                                labels.csvPreviewComma,
                              import_proto.CsvMetadata_Delimiter.SEMICOLON =>
                                labels.csvPreviewSemicolon,
                              import_proto.CsvMetadata_Delimiter.PIPE =>
                                labels.csvPreviewPipe,
                              import_proto.CsvMetadata_Delimiter.COLON =>
                                labels.csvPreviewColon,
                              import_proto.CsvMetadata_Delimiter.SPACE =>
                                labels.csvPreviewSpace,
                              _ => labels.csvPreviewDelimiter,
                            }),
                          ),
                      ],
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }
                        final generation = ++previewGeneration;
                        if (value == metadata.delimiter) {
                          setDialogState(() {
                            previewFailure = null;
                            previewInProgress = false;
                          });
                          return;
                        }
                        setDialogState(() {
                          previewFailure = null;
                          previewInProgress = true;
                        });
                        unawaited(() async {
                          try {
                            final refreshed = await refreshPreview(value);
                            if (!context.mounted ||
                                generation != previewGeneration) {
                              return;
                            }
                            setDialogState(() {
                              final duplicateResolution =
                                  metadata.dupeResolution;
                              refreshed.metadata.dupeResolution = duplicateResolution;
                              metadata = refreshed.metadata;
                              rowIssue = refreshed.rowIssue;
                              previewFailure = null;
                              previewInProgress = false;
                              fieldColumns.text = metadata.hasGlobalNotetype()
                                  ? metadata.globalNotetype.fieldColumns.join(
                                      ',',
                                    )
                                  : '';
                            });
                          } on Object catch (error) {
                            if (!context.mounted ||
                                generation != previewGeneration) {
                              return;
                            }
                            setDialogState(() {
                              previewFailure = labels.csvPreviewPreviewError(
                                error.toString(),
                              );
                              previewInProgress = false;
                            });
                          }
                        }());
                      },
                    ),
                    if ((previewFailure ??
                        (rowIssue == null
                            ? null
                            : '${rowIssue!.isDeck ? labels.csvDeckColumn : labels.csvTypeColumn}: '
                                '${labels.csvDestinationError(rowIssue!.row)}'))
                        case final failure?) ...[
                      const SizedBox(height: 8),
                      Text(
                        failure,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    DropdownButtonFormField<
                      import_proto.CsvMetadata_DupeResolution
                    >(
                      initialValue: metadata.dupeResolution,
                      decoration: InputDecoration(
                        labelText: labels.csvPreviewDuplicates,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: import_proto.CsvMetadata_DupeResolution.UPDATE,
                          child: Text(labels.csvPreviewUpdate),
                        ),
                        DropdownMenuItem(
                          value:
                              import_proto.CsvMetadata_DupeResolution.PRESERVE,
                          child: Text(labels.csvPreviewKeep),
                        ),
                        DropdownMenuItem(
                          value:
                              import_proto.CsvMetadata_DupeResolution.DUPLICATE,
                          child: Text(labels.csvPreviewDuplicate),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) metadata.dupeResolution = value;
                      },
                    ),
                    const SizedBox(height: 8),
                    if (!metadata.columnLabels.contains('@deck'))
                      TextField(
                        controller: deckId,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: labels.csvPreviewDeckId,
                        ),
                      ),
                    if (!metadata.columnLabels.contains('@notetype'))
                      TextField(
                        controller: notetypeId,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: labels.csvPreviewNoteTypeId,
                        ),
                      ),
                    TextField(
                      controller: fieldColumns,
                      decoration: InputDecoration(
                        labelText: labels.csvPreviewFields,
                        helperText: labels.csvPreviewUnmapped,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(labels.deckPickerCancel),
              ),
              FilledButton(
                onPressed: previewInProgress || previewFailure != null || rowIssue != null
                    ? null
                    : () {
                        final selectedDeck =
                            metadata.columnLabels.contains('@deck')
                            ? metadata.deckId
                            : parsePositiveLocalCsvId(deckId.text);
                        final selectedNotetype =
                            metadata.columnLabels.contains('@notetype')
                            ? metadata.globalNotetype.id
                            : parsePositiveLocalCsvId(notetypeId.text);
                        final columns = fieldColumns.text
                            .split(',')
                            .map((value) => int.tryParse(value.trim()))
                            .toList();
                        if (selectedDeck == null ||
                            selectedNotetype == null ||
                            columns.isEmpty ||
                            columns.any(
                              (column) =>
                                  column == null ||
                                  column < 0 ||
                                  column > metadata.columnLabels.length,
                            ) ||
                            columns.every((column) => column == 0)) {
                          return;
                        }
                        metadata.deckId = selectedDeck;
                        final mapping = metadata.hasGlobalNotetype()
                            ? metadata.globalNotetype
                            : import_proto.CsvMetadata_MappedNotetype();
                        mapping.id = selectedNotetype;
                        mapping.fieldColumns
                          ..clear()
                          ..addAll(columns.cast<int>());
                        metadata.globalNotetype = mapping;
                        Navigator.pop(context, metadata);
                      },
                child: Text(labels.csvPreviewSubmit),
              ),
            ],
          ),
        ),
      );
    } finally {
      previewGeneration++;
      deckId.dispose();
      notetypeId.dispose();
      fieldColumns.dispose();
    }
  }

  String _actionLabel(DeckPickerAction a, AppLocalizations s) => switch (a) {
    DeckPickerAction.addCard => s.addCard,
    DeckPickerAction.browseCards => s.browseCards,
    DeckPickerAction.rebuildFilteredDeck => s.rebuildFilteredDeck,
    DeckPickerAction.emptyFilteredDeck => s.emptyFilteredDeck,
    DeckPickerAction.renameDeck => s.renameDeck,
    DeckPickerAction.createSubdeck => s.createSubdeck,
    DeckPickerAction.deckOptions => s.deckOptions,
    DeckPickerAction.customStudy => s.customStudy,
    DeckPickerAction.exportDeck => s.exportDeck,
    DeckPickerAction.unbury => s.unbury,
    DeckPickerAction.createShortcut => s.createShortcut,
    DeckPickerAction.editDescription => s.editDeckDescription,
    DeckPickerAction.scheduleReminders => s.scheduleReminders,
    DeckPickerAction.deleteDeck => s.deleteDeck,
  };
  IconData _actionIcon(DeckPickerAction a) => switch (a) {
    DeckPickerAction.addCard => Icons.note_add_outlined,
    DeckPickerAction.browseCards => Icons.view_list,
    DeckPickerAction.rebuildFilteredDeck => Icons.refresh,
    DeckPickerAction.emptyFilteredDeck => Icons.remove_circle_outline,
    DeckPickerAction.renameDeck => Icons.edit,
    DeckPickerAction.createSubdeck => Icons.create_new_folder_outlined,
    DeckPickerAction.deckOptions => Icons.tune,
    DeckPickerAction.customStudy => Icons.auto_awesome,
    DeckPickerAction.exportDeck => Icons.upload_outlined,
    DeckPickerAction.unbury => Icons.unarchive_outlined,
    DeckPickerAction.createShortcut => Icons.add_to_home_screen,
    DeckPickerAction.editDescription => Icons.description_outlined,
    DeckPickerAction.scheduleReminders => Icons.notifications_outlined,
    DeckPickerAction.deleteDeck => Icons.delete_outline,
  };

  Future<void> _createDeck() async {
    final s = AppLocalizations.of(context)!;
    final name = await showDialog<String>(
      context: context,
      builder: (_) =>
          _CreateDeckDialog(title: s.createDeck, nameLabel: s.deckName),
    );
    if (name != null) await _invoke(() => widget.repository.createDeck(name));
  }

  Future<void> _createFilteredDeck({
    ({
      FilteredDeckOptions options,
      Future<void> Function(FilteredDeckRequest) save,
    })?
    editor,
  }) async {
    if (_showAddActions) {
      setState(() => _showAddActions = false);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    final undoHistory = widget.repository is DeckPickerCollectionUndoProvider
        ? widget.repository as DeckPickerCollectionUndoProvider
        : null;
    final undoGenerationBefore = undoHistory?.collectionUndoGeneration;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => FilteredDeckOptionsScreen(
          initialOptions:
              editor?.options ?? widget.repository.newFilteredDeckOptions,
          orderOptions: widget.repository.filteredDeckOrderOptions,
          onBuild: editor?.save ?? widget.repository.buildFilteredDeck,
        ),
      ),
    );
    if (mounted) {
      _reload();
      if (undoHistory != null &&
          undoGenerationBefore != undoHistory.collectionUndoGeneration &&
          undoHistory.collectionUndoHasEntryAtCurrentGeneration &&
          undoHistory.canUndoCollectionOperation) {
        _showCollectionUndoSnackbar(
          undoHistory,
          generation: undoHistory.collectionUndoGeneration,
        );
      }
    }
  }

  Future<void> _studyDeck(DeckPickerDeck deck) async {
    setState(() => _showAddActions = false);
    final repository = widget.repository;
    final profile = widget.profileId;
    final generation = widget.reviewLaunchGeneration;
    bool stillCurrent() =>
        mounted &&
        widget.profileId == profile &&
        identical(repository, widget.repository) &&
        widget.reviewLaunchGeneration == generation;
    if (repository is! DeckPickerExactStudyProvider) {
      await _invoke(() async {
        await repository.selectDeck(deck.id);
        if (stillCurrent()) await repository.study(deck.id);
      });
      return;
    }

    final studyProvider = repository as DeckPickerExactStudyProvider;
    ReviewerSessionController? session;
    try {
      await studyProvider.selectStudyDeck(deck);
      if (!stillCurrent()) return;
      final exactId = deck.exactId ?? Int64(deck.id);
      session = studyProvider.createReviewSession(deck);
      setState(() {
        _reviewerDeckId.value = exactId.toString();
        _reviewerProfileId.value = widget.profileId;
        _reviewerCardId.value = null;
        _reviewerShowingAnswer.value = false;
        _reviewerSession = session;
        _reviewerRestoreError = null;
        _reviewerFinishedCustomStudy = _captureReviewerFinishedCustomStudy(
          session!,
          deck,
        );
      });
      widget.onReviewerRouteChanged?.call(true);
      if (mounted) _reload();
    } on Object {
      session?.dispose();
      if (mounted && stillCurrent()) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.deckActionFailed),
          ),
        );
      }
    }
  }

  Future<void> _invoke(
    Future<void> Function() action, {
    bool reloadOnError = false,
  }) async {
    setState(() => _showAddActions = false);
    final undoProvider = widget.repository;
    final history = undoProvider is DeckPickerCollectionUndoProvider
        ? undoProvider as DeckPickerCollectionUndoProvider
        : null;
    final generation = history?.collectionUndoGeneration;
    try {
      await action();
      if (!mounted) return;
      _reload();
      if (history != null &&
          generation != history.collectionUndoGeneration &&
          history.collectionUndoHasEntryAtCurrentGeneration &&
          history.canUndoCollectionOperation) {
        _showCollectionUndoSnackbar(
          history,
          generation: history.collectionUndoGeneration,
        );
      }
    } on Object {
      if (mounted) {
        if (reloadOnError ||
            (history != null &&
                generation != history.collectionUndoGeneration)) {
          _reload();
        }
        if (history != null &&
            generation != history.collectionUndoGeneration &&
            history.collectionUndoHasEntryAtCurrentGeneration &&
            history.canUndoCollectionOperation) {
          _showCollectionUndoSnackbar(
            history,
            generation: history.collectionUndoGeneration,
            failedAfterCommit: true,
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.deckActionFailed),
            ),
          );
        }
      }
    }
  }

  void _showCollectionUndoSnackbar(
    DeckPickerCollectionUndoProvider provider, {
    required int generation,
    bool failedAfterCommit = false,
    String? completionMessage,
  }) {
    if (!provider.canUndoCollectionOperation ||
        provider.collectionUndoGeneration != generation) {
      return;
    }
    final session = _reviewerSession;
    if (session is CollectionReviewerSessionController && session.isBusy) {
      unawaited(
        session.whenIdle.then((_) {
          if (mounted &&
              identical(session, _reviewerSession) &&
              generation == provider.collectionUndoGeneration) {
            _showCollectionUndoSnackbar(
              provider,
              generation: generation,
              failedAfterCommit: failedAfterCommit,
              completionMessage: completionMessage,
            );
          }
        }),
      );
      return;
    }
    final strings = AppLocalizations.of(context)!;
    final label = _localizedDeckPickerUndoLabel(
      strings,
      provider.collectionUndoLabel,
      isCustom: provider.collectionUndoIsCustom,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          failedAfterCommit
              ? strings.deckActionFailed
              : completionMessage ??
                    strings.collectionOperationCompleted(label),
        ),
        action: SnackBarAction(
          label: strings.collectionOperationUndo(label),
          onPressed: () {
            if (!mounted ||
                !identical(session, _reviewerSession) ||
                provider.collectionUndoGeneration != generation ||
                !provider.canUndoCollectionOperation) {
              return;
            }
            if (session != null) {
              // Reviewer undo invalidates the queue and refreshes the visible card.
              unawaited(session.undo());
            } else {
              unawaited(_undoCollectionOperation(provider, generation));
            }
          },
        ),
      ),
    );
  }

  Future<void> _undoCollectionOperation(
    DeckPickerCollectionUndoProvider provider,
    int generation,
  ) async {
    if (!provider.canUndoCollectionOperation ||
        provider.collectionUndoGeneration != generation) {
      return;
    }
    try {
      await provider.undoLastCollectionOperation();
      if (!mounted) return;
      _reload();
      if (provider.canRedoCollectionOperation) {
        final redoGeneration = provider.collectionUndoGeneration;
        final strings = AppLocalizations.of(context)!;
        final label = _localizedDeckPickerUndoLabel(
          strings,
          provider.collectionRedoLabel,
          isCustom: provider.collectionRedoIsCustom,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.collectionOperationUndone(label)),
            action: SnackBarAction(
              label: strings.collectionOperationRedo(label),
              onPressed: () =>
                  _redoCollectionOperation(provider, redoGeneration),
            ),
          ),
        );
      }
    } on Object {
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _redoCollectionOperation(
    DeckPickerCollectionUndoProvider provider,
    int generation,
  ) async {
    if (!provider.canRedoCollectionOperation ||
        provider.collectionUndoGeneration != generation) {
      return;
    }
    try {
      await provider.redoLastCollectionOperation();
      if (!mounted) return;
      _reload();
      if (provider.canUndoCollectionOperation) {
        final undoGeneration = provider.collectionUndoGeneration;
        final strings = AppLocalizations.of(context)!;
        final label = _localizedDeckPickerUndoLabel(
          strings,
          provider.collectionUndoLabel,
          isCustom: provider.collectionUndoIsCustom,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(strings.collectionOperationCompleted(label)),
            action: SnackBarAction(
              label: strings.collectionOperationUndo(label),
              onPressed: () =>
                  _undoCollectionOperation(provider, undoGeneration),
            ),
          ),
        );
      }
    } on Object {
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.deckActionFailed)),
      );
    }
  }

  Future<void> _runDeckExport(
    DeckPickerExportDeckProvider provider,
    DeckPickerExportDeckRequest request,
  ) async {
    try {
      final artifact = await provider.exportDeck(request);
      if (!mounted) return;
      _pendingTextExportId.value = await PendingTextExportStore.instance.put(
        artifact,
      );
      await _presentPendingTextExport();
    } on UnsupportedError {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.exportUnsupported),
          ),
        );
      }
    } on PendingTextExportTooLargeException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.exportTooLarge)),
        );
      }
    } on PendingTextExportStoreFullException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.exportPendingStoreFull),
          ),
        );
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.deckActionFailed),
          ),
        );
      }
    }
  }

  Future<void> _presentPendingTextExport() async {
    final id = _pendingTextExportId.value;
    if (!mounted || id == null || _showingPendingTextExport) return;
    final TextExportArtifact? artifact;
    try {
      artifact = await PendingTextExportStore.instance.get(id);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.deckActionFailed),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    if (artifact == null) {
      _pendingTextExportId.value = null;
      return;
    }
    final readyArtifact = artifact;
    final delivery = widget.exportDelivery;
    _showingPendingTextExport = true;
    try {
      await showDialog<bool>(
        context: context,
        builder: (context) =>
            TextExportReadyDialog(artifact: readyArtifact, delivery: delivery),
      );
      await PendingTextExportStore.instance.remove(id);
      if (mounted && _pendingTextExportId.value == id) {
        _pendingTextExportId.value = null;
      }
    } finally {
      _showingPendingTextExport = false;
    }
  }

  Int64? _currentStudyDeckId() {
    final repository = widget.repository;
    if (repository is DeckPickerExactStudyProvider) {
      return (repository as DeckPickerExactStudyProvider).currentStudyDeckId;
    }
    final id = repository.currentDeckId;
    return id == null ? null : Int64(id);
  }

  int? _selectedDisplayId(Map<int, DeckPickerDeck> deckIndex) {
    final exactId = _selectedExactId;
    if (exactId == null) return null;
    for (final entry in deckIndex.entries) {
      if ((entry.value.exactId ?? Int64(entry.value.id)) == exactId) {
        return entry.key;
      }
    }
    return null;
  }

  Future<void> _selectDeck(DeckPickerDeck deck) async {
    final selectionGeneration = ++_selectionGeneration;
    final generation = _loadGeneration;
    final repository = widget.repository;
    final exactStudyProvider = repository is DeckPickerExactStudyProvider
        ? repository as DeckPickerExactStudyProvider
        : null;
    final exactId = deck.exactId ?? Int64(deck.id);
    final selection = _selectionTail.then(
      (_) => exactStudyProvider == null
          ? repository.selectDeck(deck.id)
          : exactStudyProvider.selectStudyDeck(deck),
    );
    _selectionTail = selection.catchError((Object _) {});
    try {
      await selection;
      if (mounted && selectionGeneration == _selectionGeneration) {
        final selectedExactId = generation == _loadGeneration
            ? exactId
            : _currentStudyDeckId();
        final selectedDeck = selectedExactId == null
            ? null
            : _findDeck(_loadedDecks, selectedExactId);
        if (selectedDeck != null) {
          setState(() {
            _selectedExactId = selectedExactId;
          });
        }
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.deckActionFailed),
          ),
        );
      }
    }
  }
}

final class _CreateDeckDialog extends StatefulWidget {
  const _CreateDeckDialog({required this.title, required this.nameLabel});

  final String title;
  final String nameLabel;

  @override
  State<_CreateDeckDialog> createState() => _CreateDeckDialogState();
}

final class _CreateDeckDialogState extends State<_CreateDeckDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      key: const ValueKey('deck-name'),
      controller: _controller,
      autofocus: true,
      decoration: InputDecoration(labelText: widget.nameLabel),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(AppLocalizations.of(context)!.deckPickerCancel),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text),
        child: Text(AppLocalizations.of(context)!.create),
      ),
    ],
  );
}

final class FilteredDeckOptionsScreen extends StatefulWidget {
  const FilteredDeckOptionsScreen({
    required this.initialOptions,
    required this.orderOptions,
    required this.onBuild,
    super.key,
  });
  final FilteredDeckOptions initialOptions;
  final List<FilteredDeckOrderOption> orderOptions;
  final Future<void> Function(FilteredDeckRequest) onBuild;
  @override
  State<FilteredDeckOptionsScreen> createState() =>
      _FilteredDeckOptionsScreenState();
}

final class _FilteredDeckOptionsScreenState
    extends State<FilteredDeckOptionsScreen> {
  late final TextEditingController _name,
      _search1,
      _limit1,
      _search2,
      _limit2,
      _again,
      _hard,
      _good;
  bool _second = false, _reschedule = true, _allowEmpty = true;
  int _order1 = 0, _order2 = 0;
  late final List<FilteredDeckOrderOption> _orderOptions;
  bool _building = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final options = widget.initialOptions;
    _name = TextEditingController(text: options.name);
    _search1 = TextEditingController(text: options.filter1State.search);
    _limit1 = TextEditingController(text: options.filter1State.limit);
    _search2 = TextEditingController(text: options.filter2State?.search ?? '');
    _limit2 = TextEditingController(text: options.filter2State?.limit ?? '100');
    _again = TextEditingController(text: options.delayAgain);
    _hard = TextEditingController(text: options.delayHard);
    _good = TextEditingController(text: options.delayGood);
    _second = options.isSecondFilterEnabled;
    _reschedule = options.shouldReschedule;
    _allowEmpty = options.allowEmpty;
    _order1 = options.filter1State.index;
    _order2 = options.filter2State?.index ?? 0;
    _orderOptions = widget.orderOptions;
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _search1,
      _limit1,
      _search2,
      _limit2,
      _again,
      _hard,
      _good,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initialOptions.title.isEmpty
              ? s.filteredDeckOptions
              : widget.initialOptions.title,
        ),
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) => Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: c.maxWidth >= 760 ? 680 : double.infinity,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const ValueKey('filtered-deck-name'),
                      controller: _name,
                      decoration: InputDecoration(labelText: s.deckName),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.filter,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const ValueKey('filtered-search-1'),
                      controller: _search1,
                      decoration: InputDecoration(labelText: s.search),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const ValueKey('filtered-limit-1'),
                      controller: _limit1,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: s.limitTo),
                    ),
                    if (_orderOptions.isNotEmpty)
                      DropdownButtonFormField<int>(
                        key: const ValueKey('filtered-order-1'),
                        initialValue: _validOrder(_order1),
                        decoration: InputDecoration(
                          labelText: s.cardsSelectedBy,
                        ),
                        items: [
                          for (final option in _orderOptions)
                            DropdownMenuItem(
                              value: option.orderNumber,
                              child: Text(_filteredDeckOrderLabel(s, option)),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null) setState(() => _order1 = value);
                        },
                      ),
                    SwitchListTile(
                      key: const ValueKey('filtered-second-filter-toggle'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.enableSecondFilter),
                      value: _second,
                      onChanged: (v) => setState(() => _second = v),
                    ),
                    if (_second) ...[
                      TextField(
                        key: const ValueKey('filtered-search-2'),
                        controller: _search2,
                        decoration: InputDecoration(labelText: s.secondSearch),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        key: const ValueKey('filtered-limit-2'),
                        controller: _limit2,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.secondLimit),
                      ),
                      if (_orderOptions.isNotEmpty)
                        DropdownButtonFormField<int>(
                          key: const ValueKey('filtered-order-2'),
                          initialValue: _validOrder(_order2),
                          decoration: InputDecoration(
                            labelText: s.cardsSelectedBy,
                          ),
                          items: [
                            for (final option in _orderOptions)
                              DropdownMenuItem(
                                value: option.orderNumber,
                                child: Text(_filteredDeckOrderLabel(s, option)),
                              ),
                          ],
                          onChanged: (value) {
                            if (value != null) setState(() => _order2 = value);
                          },
                        ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      s.options,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SwitchListTile(
                      key: const ValueKey('filtered-reschedule'),
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.rescheduleCards),
                      value: _reschedule,
                      onChanged: (v) => setState(() => _reschedule = v),
                    ),
                    if (!_reschedule) ...[
                      TextField(
                        key: const ValueKey('filtered-delay-again'),
                        controller: _again,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.delayAgain),
                      ),
                      TextField(
                        key: const ValueKey('filtered-delay-hard'),
                        controller: _hard,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.delayHard),
                      ),
                      TextField(
                        key: const ValueKey('filtered-delay-good'),
                        controller: _good,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.delayGood),
                      ),
                    ],
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(s.createEvenIfEmpty),
                      value: _allowEmpty,
                      onChanged: (v) => setState(() => _allowEmpty = v),
                    ),
                    if (_error != null)
                      Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _building ? null : _build,
                      child: _building
                          ? const CircularProgressIndicator()
                          : Text(s.build),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  int? _validOrder(int orderNumber) =>
      _orderOptions.any((option) => option.orderNumber == orderNumber)
      ? orderNumber
      : null;

  Future<void> _build() async {
    setState(() {
      _building = true;
      _error = null;
    });
    try {
      await widget.onBuild(
        FilteredDeckRequest(
          name: _name.text,
          search1: _search1.text,
          limit1: _limit1.text,
          order1: _order1,
          search2: _search2.text,
          limit2: _limit2.text,
          order2: _order2,
          secondFilterEnabled: _second,
          shouldReschedule: _reschedule,
          delayAgain: _again.text,
          delayHard: _hard.text,
          delayGood: _good.text,
          allowEmpty: _allowEmpty,
        ),
      );
      if (mounted) Navigator.pop(context);
    } on Object {
      if (mounted) {
        setState(() {
          _building = false;
          _error = AppLocalizations.of(context)!.filteredDeckBuildFailed;
        });
      }
    }
  }
}

String _filteredDeckOrderLabel(
  AppLocalizations s,
  FilteredDeckOrderOption option,
) => switch (option.orderNumber) {
  0 => s.filteredDeckOrderOldestReviewedFirst,
  1 => s.filteredDeckOrderRandom,
  2 => s.filteredDeckOrderIntervalsAscending,
  3 => s.filteredDeckOrderIntervalsDescending,
  4 => s.filteredDeckOrderLapses,
  5 => s.filteredDeckOrderAdded,
  6 => s.filteredDeckOrderDue,
  7 => s.filteredDeckOrderReverseAdded,
  8 => s.filteredDeckOrderRetrievabilityAscending,
  9 => s.filteredDeckOrderRetrievabilityDescending,
  10 => s.filteredDeckOrderRelativeOverdueness,
  _ => option.label,
};

int _countDecks(Iterable<DeckPickerDeck> decks) =>
    decks.fold(0, (count, deck) => count + 1 + _countDecks(deck.children));

DeckPickerDeck? _findDeckByProjectedId(Iterable<DeckPickerDeck> decks, int id) {
  for (final deck in decks) {
    if (deck.id == id) return deck;
    final child = _findDeckByProjectedId(deck.children, id);
    if (child != null) return child;
  }
  return null;
}

DeckPickerDeck? _findDeck(Iterable<DeckPickerDeck> decks, Int64 exactId) {
  for (final deck in decks) {
    if ((deck.exactId ?? Int64(deck.id)) == exactId) return deck;
    final child = _findDeck(deck.children, exactId);
    if (child != null) return child;
  }
  return null;
}

final class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}

final class _CountBadge extends StatelessWidget {
  const _CountBadge({
    required this.value,
    required this.color,
    required this.label,
  });
  final int value;
  final Color color;
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 3),
    child: Semantics(
      label: '$label: $value',
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minWidth: 28),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text('$value', textAlign: TextAlign.center),
        ),
      ),
    ),
  );
}

final class _SyncDialogState {
  bool hasSavedAuth = false;
  bool transferAwaitingMedia = false;
  sync_proto.SyncCollectionResponse? awaitingMediaStatus;
  bool get mediaOnly => transferAwaitingMedia || awaitingMediaStatus != null;
  bool allowFullUpload = false;
  bool allowFullDownload = false;
  bool cancelable = false;
  bool cancelRequested = false;
  int? serverUsn;
}

final class _AddAction extends StatelessWidget {
  const _AddAction({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => FloatingActionButton.extended(
    heroTag: label,
    onPressed: onPressed,
    label: Text(label),
  );
}

DeckNode _toDeckNode(
  DeckPickerDeck deck,
  int depth,
  Map<int, DeckPickerDeck> deckIndex,
) {
  // The tree model uses Dart int keys, which are not exact for all IDs on Web.
  // These projection-only keys keep row lookup unique; actions use deck IDs.
  final displayId = deckIndex.length + 1;
  deckIndex[displayId] = deck;
  return DeckNode(
    did: displayId,
    fullDeckName: deck.name,
    depth: depth,
    collapsed: deck.collapsed,
    filtered: deck.filtered,
    newCount: deck.newCount,
    lrnCount: deck.learningCount,
    revCount: deck.reviewCount,
    children: [
      for (final child in deck.children)
        _toDeckNode(child, depth + 1, deckIndex),
    ],
  );
}

final class _ExtendTodayLimitDialog extends StatefulWidget {
  const _ExtendTodayLimitDialog({
    required this.title,
    required this.initialValue,
    required this.available,
    required this.availableInChildren,
    required this.availableText,
    this.canConfirm,
  });
  final bool Function()? canConfirm;
  final String title, availableText;
  final int initialValue, available, availableInChildren;
  @override
  State<_ExtendTodayLimitDialog> createState() =>
      _ExtendTodayLimitDialogState();
}

class _ExtendTodayLimitDialogState extends State<_ExtendTodayLimitDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialValue.toString(),
  );
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.availableInChildren == 0
              ? widget.availableText
              : '${widget.availableText} ${AppLocalizations.of(context)!.inSubdecks(widget.availableInChildren)}',
        ),
        TextField(
          key: const ValueKey('custom-study-limit-delta'),
          controller: _controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(signed: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^-?\d*')),
          ],
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(AppLocalizations.of(context)!.deckPickerCancel),
      ),
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: _controller,
        builder: (context, editingValue, child) {
          final parsed = int.tryParse(editingValue.text);
          final value =
              parsed != null && parsed >= -0x80000000 && parsed <= 0x7fffffff
              ? parsed
              : null;
          return TextButton(
            onPressed: value == null || value == 0
                ? null
                : () {
                    if (mounted && (widget.canConfirm?.call() ?? true)) {
                      Navigator.pop(context, value);
                    }
                  },
            child: child!,
          );
        },
        child: Text(AppLocalizations.of(context)!.deckPickerOk),
      ),
    ],
  );
}

final class _ReviewAheadDialog extends StatefulWidget {
  const _ReviewAheadDialog({
    required this.initialDays,
    required this.hasCards,
    this.maxDays = 99999,
    this.title,
    this.daysLabel,
    this.canConfirm,
  });
  final bool Function()? canConfirm;

  final int initialDays;
  final Future<bool> Function(int days) hasCards;
  final int maxDays;
  final String? title;
  final String? daysLabel;

  @override
  State<_ReviewAheadDialog> createState() => _ReviewAheadDialogState();
}

final class _PreviewNewCardsDialog extends StatefulWidget {
  const _PreviewNewCardsDialog({
    required this.initialDays,
    required this.title,
    required this.daysLabel,
    this.canConfirm,
  });
  final bool Function()? canConfirm;

  final int initialDays;
  final String title;
  final String daysLabel;

  @override
  State<_PreviewNewCardsDialog> createState() => _PreviewNewCardsDialogState();
}

final class _PreviewNewCardsDialogState extends State<_PreviewNewCardsDialog> {
  late final TextEditingController days;
  bool _validInput = true;

  @override
  void initState() {
    super.initState();
    days = TextEditingController(
      text: widget.initialDays.clamp(1, 0x7fffffff).toString(),
    );
  }

  @override
  void dispose() {
    days.dispose();
    super.dispose();
  }

  void _validate(String text) {
    final value = int.tryParse(text);
    setState(
      () => _validInput = value != null && value > 0 && value <= 0x7fffffff,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: days,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(10),
        ],
        onChanged: _validate,
        decoration: InputDecoration(
          labelText: widget.daysLabel,
          suffixText: int.tryParse(days.text) == 1 ? s.day : s.days,
          errorText: days.text == '0' ? s.reviewAheadMinimumDays : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.deckPickerCancel),
        ),
        FilledButton(
          onPressed: _validInput
              ? () {
                  if (mounted && (widget.canConfirm?.call() ?? true)) {
                    Navigator.pop(context, int.parse(days.text));
                  }
                }
              : null,
          child: Text(s.create),
        ),
      ],
    );
  }
}

final class _ReviewAheadDialogState extends State<_ReviewAheadDialog> {
  late final TextEditingController days;
  int _queryGeneration = 0;
  bool _hasCards = false;
  bool _checking = false;
  bool _validInput = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDays.clamp(1, widget.maxDays);
    days = TextEditingController(text: initial.toString());
    _refresh(days.text);
  }

  @override
  void dispose() {
    days.dispose();
    super.dispose();
  }

  Future<void> _refresh(String text) async {
    final value = int.tryParse(text);
    final valid = value != null && value >= 1 && value <= widget.maxDays;
    final generation = ++_queryGeneration;
    setState(() {
      _validInput = valid;
      _hasCards = false;
      _checking = valid;
      _error = valid
          ? null
          : (value == 0
                ? AppLocalizations.of(context)!.reviewAheadMinimumDays
                : null);
    });
    if (!valid) return;
    try {
      final found = await widget.hasCards(value);
      if (!mounted || generation != _queryGeneration) return;
      setState(() {
        _hasCards = found;
        _checking = false;
        _error = found
            ? null
            : AppLocalizations.of(context)!.customStudyNoCards;
      });
    } on Object {
      if (!mounted || generation != _queryGeneration) return;
      setState(() {
        _checking = false;
        _error = AppLocalizations.of(context)!.deckActionFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.title ?? s.reviewAhead),
      content: TextField(
        controller: days,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(widget.maxDays.toString().length),
        ],
        onChanged: _refresh,
        decoration: InputDecoration(
          labelText: widget.daysLabel ?? s.reviewAheadDays,
          suffixText: int.tryParse(days.text) == 1 ? s.day : s.days,
          errorText: _error,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.deckPickerCancel),
        ),
        FilledButton(
          onPressed: !_validInput || !_hasCards || _checking
              ? null
              : () {
                  if (mounted && (widget.canConfirm?.call() ?? true)) {
                    Navigator.pop(context, int.parse(days.text));
                  }
                },
          child: Text(s.create),
        ),
      ],
    );
  }
}

final class _CustomStudyTagsDialog extends StatefulWidget {
  const _CustomStudyTagsDialog({
    required this.tags,
    required this.initialIncludedTags,
    required this.initialExcludedTags,
    required this.initialSelectedIndex,
    required this.onSelectedIndexChanged,
    this.canConfirm,
  });
  final bool Function()? canConfirm;
  final List<String> tags;
  final List<String> initialIncludedTags;
  final List<String> initialExcludedTags;
  final int initialSelectedIndex;
  final ValueChanged<int> onSelectedIndexChanged;
  @override
  State<_CustomStudyTagsDialog> createState() => _CustomStudyTagsDialogState();
}

final class _CustomStudyTagsDialogState extends State<_CustomStudyTagsDialog> {
  late CustomStudyCardState state;
  final count = TextEditingController(text: '100');
  final included = <String>{};
  final excluded = <String>{};
  String? inputError;
  @override
  void initState() {
    super.initState();
    included.addAll(widget.initialIncludedTags);
    excluded.addAll(widget.initialExcludedTags);
    state =
        CustomStudyCardState.values[widget.initialSelectedIndex == -1
            ? 0
            : widget.initialSelectedIndex];
    SharedPreferencesAsync().getInt('amountOfCards').then((saved) {
      if (mounted && saved != null && count.text == '100') {
        count.text = saved.toString();
      }
    });
  }

  @override
  void dispose() {
    count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(s.customStudyCardStateOrTag),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<CustomStudyCardState>(
                initialValue: state,
                items: [
                  DropdownMenuItem(
                    value: CustomStudyCardState.NewCardsOnly,
                    child: Text(s.customStudyNewCardsOnly),
                  ),
                  DropdownMenuItem(
                    value: CustomStudyCardState.DueCardsOnly,
                    child: Text(s.customStudyDueCardsOnly),
                  ),
                  DropdownMenuItem(
                    value: CustomStudyCardState.ReviewCardsRandom,
                    child: Text(s.customStudyReviewCardsRandom),
                  ),
                  DropdownMenuItem(
                    value: CustomStudyCardState.AllCardsRandom,
                    child: Text(s.customStudyAllCardsRandom),
                  ),
                ],
                onChanged: (v) => setState(() {
                  state = v ?? state;
                  widget.onSelectedIndexChanged(state.index);
                }),
              ),
              TextField(
                controller: count,
                onChanged: (_) => setState(() => inputError = null),
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: s.customStudyCardsToStudy,
                  errorText: inputError,
                ),
              ),
              Row(
                children: [
                  const Spacer(),
                  SizedBox(
                    width: 48,
                    child: Text(
                      s.customStudyInclude,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  SizedBox(
                    width: 48,
                    child: Text(
                      s.customStudyExclude,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
              for (final tag in widget.tags)
                Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: 16.0 * (tag.split('::').length - 1),
                        ),
                        child: Text(tag),
                      ),
                    ),
                    Checkbox(
                      semanticLabel: s.customStudyIncludeTag(tag),
                      value: included.contains(tag),
                      onChanged: (v) => setState(() {
                        inputError = null;
                        if (v == true) {
                          included.add(tag);
                          excluded.remove(tag);
                        } else {
                          included.remove(tag);
                        }
                      }),
                    ),
                    Checkbox(
                      semanticLabel: s.customStudyExcludeTag(tag),
                      value: excluded.contains(tag),
                      onChanged: (v) => setState(() {
                        inputError = null;
                        if (v == true) {
                          excluded.add(tag);
                          included.remove(tag);
                        } else {
                          excluded.remove(tag);
                        }
                      }),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.deckPickerCancel),
        ),
        FilledButton(
          onPressed: () {
            if (!mounted || !(widget.canConfirm?.call() ?? true)) return;
            final limit = int.tryParse(count.text);
            if (limit == null ||
                limit < 1 ||
                limit > 0x7fffffff ||
                included.length + excluded.length > 100) {
              setState(
                () => inputError = included.length + excluded.length > 100
                    ? s.customStudyTooManyTags
                    : s.customStudyPositiveCount,
              );
              return;
            }
            Navigator.pop(
              context,
              CustomStudyTagsRequest(
                state: state,
                cardLimit: limit,
                includedTags: included.toList(),
                excludedTags: excluded.toList(),
              ),
            );
          },
          child: Text(s.create),
        ),
      ],
    );
  }
}

class ApkgScheduleDialog extends StatefulWidget {
  const ApkgScheduleDialog({
    super.key,
    required this.cards,
    required this.reviews,
    required this.duplicates,
  });

  final int cards;
  final int reviews;
  final int duplicates;

  @override
  State<ApkgScheduleDialog> createState() => _ApkgScheduleDialogState();
}

class _ApkgScheduleDialogState extends State<ApkgScheduleDialog> {
  bool _confirmed = false;
  bool _closing = false;

  void _finish(bool approved) {
    if (_closing || ModalRoute.of(context)?.isCurrent != true) return;
    _closing = true;
    Navigator.pop(context, approved);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AlertDialog(
      scrollable: true,
      title: const Text('Import study progress?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${widget.cards} cards · ${widget.reviews - widget.duplicates} new reviews'
            '\n${widget.duplicates} duplicate reviews will be skipped.',
          ),
          const Text(
            'Existing notes are kept. Conflicting progress stops the import.',
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: _confirmed,
            title: const Text('Include scheduling and review history'),
            onChanged: (value) => setState(() => _confirmed = value == true),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => _finish(false),
          child: Text(strings.deckPickerCancel),
        ),
        FilledButton(
          onPressed: _confirmed ? () => _finish(true) : null,
          child: Text(strings.importDeck),
        ),
      ],
    );
  }
}
