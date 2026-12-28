/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_dart/profile_onboarding.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show
        ApkgImportCollection,
        CollectionApkgImportRejectedException,
        CollectionTextExportResult,
        maxLocalApkgBytes;
import 'package:anki_dart/anki_dart.dart'
    show BrowserColumn, BrowserRowId, BrowserSavedSearch, BrowserSortType;
import 'package:anki_dart/deck_picker.dart'
    show DeckPickerExportDeckRequest, DeckPickerExportFormat;
import 'package:flutter/widgets.dart' show AppLifecycleState;

import 'app_contracts.dart';
import 'card_browser_screen.dart';
import 'collection_card_browser_controller.dart';
import 'collection_runtime.dart';
import 'core_collection_flows.dart';
import 'deck_picker_screen.dart';
import 'deck_picker_repository.dart';
import 'collection_text_export.dart';
import 'profile_manager.dart';
import 'text_export_delivery.dart';
import 'import_file.dart';
import 'review_reminder_service.dart';
import 'deck_shortcut_host.dart';

export 'app_contracts.dart';
export 'deck_shortcut_host.dart';
export 'import_file.dart' show ImportFile, ImportFileKind, ImportProgress;

/// Startup and profile boundaries implemented by the platform/backend host.
///
/// Storage selection, persistence, collection opening, and profile switching
/// lifecycle remain behind these injected interfaces.
final class AppServices {
  AppServices({
    required this.startup,
    required this.profiles,
    CollectionRuntime? collections,
    DeckPickerRepository? deckPicker,
    Future<TextExportArtifact> Function(DeckPickerExportDeckRequest request)?
    exportDeck,
    Future<String> Function(
      ImportFile file, {
      void Function(ImportProgress progress)? onProgress,
    })?
    importFile,
    TextExportDelivery? exportDelivery,
    CardBrowserController? cardBrowser,
    AppRouteRequestSource? routeRequests,
    AppReminderTapSource? reminderTaps,
    AppLifecycleCoordinator? lifecycleCoordinator,
    DeckShortcutHost? deckShortcuts,
    ProfileId Function()? generateProfileId,
    this.reviewReminders,
  }) : collectionRuntimeConfigured = collections != null,
       collections = collections ?? _unconfiguredCollections,
       deckPicker =
           deckPicker ??
           (collections == null
               ? const UnavailableDeckPickerRepository()
               : CollectionDeckPickerRepository(
                   collections,
                   exportDeckHandler:
                       exportDeck ??
                       ((request) => _generateTextExport(collections, request)),
                   importFileHandler:
                       importFile ??
                       (collections.coreOwnsCollection
                           ? (file, {onProgress}) =>
                                 CoreCollectionFlows(collections)
                                     .importFile(file, onProgress: onProgress)
                           : (file, {onProgress}) async {
                               if (file.name.toLowerCase().endsWith('.colpkg') &&
                                   !collections.coreOwnsCollection) {
                                 throw UnsupportedError(
                                   'Collection package import is not supported by the local SQLite importer.',
                                 );
                               }
                               final storage = collections.storage;
                               final profile = collections.openProfileId;
                               if (file.kind == ImportFileKind.ankiPackage &&
                                   storage != null &&
                                   storage.supportsApkgImport) {
                                 bool isOriginalCollection() =>
                                     identical(collections.storage, storage) &&
                                     collections.openProfileId == profile;
                                 if (file.size != null &&
                                     file.size! > maxLocalApkgBytes) {
                                   throw const CollectionApkgImportRejectedException(
                                     'APKG files are limited to 64 MiB.',
                                   );
                                 }
                                 final bytes = <int>[];
                                 await for (final chunk in file.openRead()) {
                                   if (bytes.length + chunk.length >
                                       maxLocalApkgBytes) {
                                     throw const CollectionApkgImportRejectedException(
                                       'APKG files are limited to 64 MiB.',
                                     );
                                   }
                                   bytes.addAll(chunk);
                                 }
                                 if (!isOriginalCollection()) {
                                   throw StateError(
                                     'The active collection changed. Import was cancelled.',
                                   );
                                 }
                                 final confirmScheduling = file.confirmScheduling;
                                 final result = await storage.importApkg(
                                   bytes,
                                   deckId: storage.currentDeckId,
                                   confirmScheduling: confirmScheduling == null
                                       ? null
                                       : (cards, reviews, duplicates) async {
                                           if (!isOriginalCollection()) return false;
                                           final approved = await confirmScheduling(
                                             cards, reviews, duplicates,
                                           );
                                           return approved && isOriginalCollection();
                                         },
                                 );
                                 return 'Imported ${result.added} new notes, updated ${result.updated}, preserved ${result.preserved}, and imported ${result.media} media files.';
                               }
                               throw UnsupportedError(
                                 file.kind == ImportFileKind.ankiPackage
                                     ? 'Anki package import is not supported by the local SQLite importer yet.'
                                     : 'This file must be imported through the CSV mapping dialog.',
                               );
                             }),
                 )),
       cardBrowser =
           cardBrowser ??
           (collections == null
               ? const UnavailableCardBrowserController()
               : CollectionCardBrowserController(collections)),
       profileManager = ProfileManager(
         profiles,
         generateProfileId: generateProfileId,
         profileSwitch: collections?.switchProfile,
       ),
       exportDelivery = exportDelivery ?? const PlatformTextExportDelivery(),
       routeRequests = routeRequests ?? const NoAppRouteRequestSource(),
       reminderTaps = reminderTaps ?? const NoAppReminderTapSource(),
       lifecycleCoordinator =
           lifecycleCoordinator ??
           (collections == null
               ? const NoAppLifecycleCoordinator()
               : CollectionAppLifecycleCoordinator(collections)),
       deckShortcuts = deckShortcuts ?? const UnavailableDeckShortcutHost();

  final StartupService startup;
  final ProfileRepository profiles;
  final bool collectionRuntimeConfigured;
  final CollectionRuntime collections;
  final DeckPickerRepository deckPicker;
  final TextExportDelivery exportDelivery;
  final CardBrowserController cardBrowser;
  final AppRouteRequestSource routeRequests;
  final AppReminderTapSource reminderTaps;
  final AppLifecycleCoordinator lifecycleCoordinator;
  final DeckShortcutHost deckShortcuts;
  final ReviewReminderService? reviewReminders;
  final ProfileManager profileManager;
}

Future<TextExportArtifact> _generateTextExport(
  CollectionRuntime collections,
  DeckPickerExportDeckRequest request,
) async {
  if (collections.coreOwnsCollection) {
    final flows = CoreCollectionFlows(collections);
    if (request.format == DeckPickerExportFormat.apkg) {
      final bytes = await flows.exportApkg(request);
      return createDeckPickerApkgExportArtifact(bytes);
    }
    if (request.format == DeckPickerExportFormat.collection) {
      final bytes = await flows.exportCollectionPackage(
        includeMedia: request.includeMedia,
        legacy: request.includeLegacy,
      );
      return TextExportArtifact(
        fileName: 'collection.colpkg',
        bytes: bytes,
        mimeType: 'application/octet-stream',
      );
    }
    if (request.format == DeckPickerExportFormat.notes ||
        request.format == DeckPickerExportFormat.cards) {
      final bytes = await flows.exportText(request);
      final notes = request.format == DeckPickerExportFormat.notes;
      return TextExportArtifact(
        fileName: notes ? 'notes.csv' : 'cards.csv',
        bytes: bytes,
        mimeType: 'text/csv',
      );
    }
    throw UnsupportedError('This export format is not supported yet.');
  }
  final storage = collections.storage;
  if (storage == null || !collections.isInitialized) {
    throw StateError(collections.sqliteStorageUnavailableMessage);
  }
  if (request.format == DeckPickerExportFormat.apkg) {
    final bytes = await generateDeckPickerApkgExport(storage, request);
    return createDeckPickerApkgExportArtifact(bytes);
  }
  if (request.format != DeckPickerExportFormat.notes &&
      request.format != DeckPickerExportFormat.cards) {
    throw UnsupportedError('This export format is not supported yet.');
  }
  final CollectionTextExportResult result = await generateDeckPickerTextExport(
    storage,
    request,
  );
  return createDeckPickerTextExportArtifact(request, result);
}

/// Explicit failure boundary until a collection-backed browser controller is
/// connected; opening the route never presents placeholder rows.
final class UnavailableCardBrowserController
    implements CardBrowserController, CardBrowserSavedSearchController {
  const UnavailableCardBrowserController();

  @override
  BrowserSavedSearchAdmission? captureSavedSearches(
    CardBrowserSnapshot snapshot,
  ) => null;

  UnsupportedError get _unavailable =>
      UnsupportedError('Card Browser collection services are not configured.');

  @override
  Future<CardBrowserSnapshot> load() => Future.error(_unavailable);

  @override
  Future<CardBrowserSnapshot> search(String query) =>
      Future.error(_unavailable);

  @override
  Future<List<BrowserSavedSearch>> loadSavedSearches() =>
      Future.error(_unavailable);

  @override
  Future<(bool, List<BrowserSavedSearch>)> addSavedSearch(
    BrowserSavedSearch savedSearch,
  ) => Future.error(_unavailable);

  @override
  Future<(bool, List<BrowserSavedSearch>)> deleteSavedSearch(String name) =>
      Future.error(_unavailable);

  @override
  Future<CardBrowserSnapshot> updateSort(BrowserSortType sortType) =>
      Future.error(_unavailable);

  @override
  Future<void> openColumnOptions(BrowserColumn column) =>
      Future.error(_unavailable);

  @override
  Future<void> manageColumns() => Future.error(_unavailable);

  @override
  Future<void> saveColumns(List<BrowserColumn> columns) =>
      Future.error(_unavailable);

  @override
  Future<void> updateSelection(List<BrowserRowId> selectedRows) =>
      Future.error(_unavailable);

  @override
  Future<void> preview(BrowserRowId rowId) => Future.error(_unavailable);

  @override
  Future<void> edit(BrowserRowId rowId) => Future.error(_unavailable);

  @override
  Future<void> performBulkAction(
    CardBrowserBulkAction action,
    List<BrowserRowId> selectedRows,
  ) => Future.error(_unavailable);
}

/// Flushes committed collection writes when the app leaves the foreground.
/// A failed flush remains pending and is retried on the next lifecycle event.
final class CollectionAppLifecycleCoordinator
    implements AppLifecycleCoordinator {
  CollectionAppLifecycleCoordinator(this._collections);

  final CollectionRuntime _collections;
  bool _flushPending = false;

  @override
  Future<void> onLifecycleStateChanged(AppLifecycleState state) async {
    final shouldFlush = switch (state) {
      AppLifecycleState.inactive ||
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => true,
      AppLifecycleState.resumed => _flushPending,
    };
    if (!shouldFlush) return;
    if ((!_collections.coreOwnsCollection && _collections.storage == null) ||
        !_collections.isInitialized) {
      return;
    }
    try {
      await _collections.flushPendingWrites();
      _flushPending = false;
    } catch (_) {
      _flushPending = true;
      rethrow;
    }
  }
}

final _unconfiguredCollections = CollectionRuntime(
  locationForProfile: (_) => Future.error(
    UnsupportedError('Collection storage adapter is not configured.'),
  ),
  createDriver: () => Future.error(
    UnsupportedError('Collection storage adapter is not configured.'),
  ),
);

/// Default host boundary until platform storage and backend adapters are wired.
final class UnconfiguredAppServices
    implements StartupService, ProfileRepository {
  const UnconfiguredAppServices();

  @override
  Future<bool> isFirstRun() async => true;

  @override
  Future<void> completeOnboarding() => Future.error(
    UnsupportedError('Platform storage adapter is not configured.'),
  );

  @override
  Future<ProfileSnapshot> load() => Future.error(
    UnsupportedError('Profile storage adapter is not configured.'),
  );

  @override
  Future<void> create(
    ProfileId id,
    ProfileName name, {
    bool isActive = false,
  }) => Future.error(
    UnsupportedError('Profile storage adapter is not configured.'),
  );

  @override
  Future<void> rename(ProfileId id, ProfileName name) => Future.error(
    UnsupportedError('Profile storage adapter is not configured.'),
  );

  @override
  Future<void> persistActiveProfile(ProfileId id) => Future.error(
    UnsupportedError('Profile storage adapter is not configured.'),
  );

  @override
  Iterable<Future<ProfileSwitchBlockReason?> Function()>
  get profileSwitchChecks => const [];
}
