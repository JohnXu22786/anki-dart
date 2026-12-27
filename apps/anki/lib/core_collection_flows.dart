/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'sync_endpoint.dart';
import 'sync_transport_stub.dart' if (dart.library.io) 'sync_transport_io.dart';

import 'dart:typed_data';

import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/import_export.pb.dart' as io;
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync;
import 'package:anki_dart/deck_picker.dart'
    show DeckPickerExportDeckRequest, DeckPickerExportFormat;
import 'package:fixnum/fixnum.dart';
import 'package:path/path.dart' as path;

import 'collection_runtime.dart';
import 'core_backend_transport.dart';
import 'core_import_export_file_adapter.dart' as files;
import 'import_file.dart';

/// Pinned Core descriptor indexes from the generated descriptor set.
/// BackendImportExportService delegates ImportExportService methods after its
/// two backend-only methods, so its method indexes are offset by two.
abstract final class CoreServiceMethod {
  static const backendImportExportService = 39;
  static const backendCollectionService = 3;
  static const backendCollectionOpen = 0;
  static const backendCollectionClose = 1;
  static const backendCollectionGetUndoStatus = 7;
  static const backendCollectionCreateBackup = 2;
  static const backendSyncService = 1;
  static const backendDecksService = 7;

  static const importAnkiPackage = 2;
  static const getImportAnkiPackagePresets = 3;
  static const exportAnkiPackage = 4;
  static const getCsvMetadata = 5;
  static const importCsv = 6;
  static const exportNoteCsv = 7;
  static const exportCardCsv = 8;
  static const importCollectionPackage = 0;
  static const exportCollectionPackage = 1;

  static const syncMedia = 0;
  static const abortMediaSync = 1;
  static const mediaSyncStatus = 2;
  static const syncLogin = 3;
  static const syncStatus = 4;
  static const syncCollection = 5;
  static const fullUploadOrDownload = 6;
  static const abortSync = 7;

  static const deckTree = 4;
}

/// Import, export, and sync calls routed only through the active Core profile.
typedef CoreBackupHistoryEntry = ({String path, int size, DateTime modified});

abstract interface class CollectionPackageActions {
  Future<void> downloadCollectionPackage();
}

abstract interface class SnapshotBridgeActions {
  bool get bridgeAvailable;
  Future<bool> transferSnapshot(
    String token, {
    required bool upload,
    required Future<bool> Function(String? version) confirm,
  });
}

abstract interface class PortableBackupActions {
  Future<void> downloadPortable();
  Future<bool> importPortable(Future<bool> Function(String name) confirm);
}

abstract interface class BackupHistoryActions {
  bool get isBrowserLocal;
  Future<List<CoreBackupHistoryEntry>> listBackupHistory();
  Future<bool> createBackup({bool force = false});
  Future<void> restoreBackup(CoreBackupHistoryEntry selectedBackup);
}

final class CoreCollectionFlows implements BackupHistoryActions {
  const CoreCollectionFlows(this.collections);

  final CollectionRuntime collections;

  @override
  bool get isBrowserLocal => false;

  bool get isAvailable =>
      collections.coreOwnsCollection && collections.coreBackend != null;

  void _requireAvailable() {
    if (!isAvailable) {
      throw UnsupportedError(
        'This operation requires the active Anki Core collection runtime.',
      );
    }
  }

  Future<Uint8List> _call(int method, Uint8List request) =>
      collections.runCoreServiceMethod(
        CoreServiceMethod.backendImportExportService,
        method,
        request,
      );

  /// Asks Core to create its configured no-media collection backup.
  ///
  /// Core owns backup interval and retention policy. This call is exclusive
  /// with collection operations and waits for completion so callers never
  /// report a backup as complete while Core is still writing it.
  @override
  Future<bool> createBackup({bool force = false}) async {
    _requireAvailable();
    return collections.withCoreCollection(
      (backend, collectionPath) =>
          _createBackupWithBackend(backend, collectionPath, force: force),
      exclusive: true,
    );
  }

  Future<bool> _createBackupWithBackend(
    CoreBackendTransport backend,
    String collectionPath, {
    required bool force,
  }) async {
    final backupFolder = await collections.coreBackupDestination(
      collectionPath,
      force,
    );
    final created = await backend.runServiceMethod(
      CoreServiceMethod.backendCollectionService,
      CoreServiceMethod.backendCollectionCreateBackup,
      collection.CreateBackupRequest(
        backupFolder: backupFolder,
        force: force,
        waitForCompletion: true,
      ).writeToBuffer(),
    );
    return generic.Bool.fromBuffer(created).val;
  }

  /// Lists timestamped backup packages belonging to the active profile.
  @override
  Future<List<({String path, int size, DateTime modified})>>
  listBackupHistory() async {
    _requireAvailable();
    final location = await collections.currentCoreCollectionLocation();
    return collections.listCoreBackupsForCollection(location);
  }

  /// Restores a still-current no-media backup after first requiring a fresh
  /// safety backup of the active profile. Core performs package validation
  /// and atomic replacement; both operations remain under one exclusive lease.
  @override
  Future<void> restoreBackup(
    ({String path, int size, DateTime modified}) selectedBackup,
  ) async {
    _requireAvailable();
    final expectedBackend = collections.coreBackend;
    await collections.withCoreAdvisoryTransition(() {
      return collections.withCoreCollection((backend, collectionPath) async {
        if (!identical(expectedBackend, backend)) {
          throw StateError('The active collection changed before restore.');
        }
        final backupFolder = await collections
            .ensureCoreBackupDirectoryForCollection(collectionPath);
        final expectedPath = path.normalize(selectedBackup.path);
        final root = path.normalize(backupFolder);
        final parent = path.dirname(expectedPath);
        final managed =
            path.dirname(parent) == root &&
            RegExp(r'^(automatic|protected|manual-[A-Za-z0-9_-]+)$')
                .hasMatch(path.basename(parent));
        if (parent != root && !managed) {
          throw StateError('The selected backup is not in the active profile.');
        }
        final currentHistory = await collections.listCoreBackupsForCollection(
          collectionPath,
        );
        final matchingHistory = currentHistory.where(
          (entry) =>
              path.normalize(entry.path) == expectedPath &&
              entry.size == selectedBackup.size &&
              entry.modified == selectedBackup.modified,
        );
        if (matchingHistory.isEmpty) {
          throw StateError(
            'The selected backup changed or is no longer available.',
          );
        }
        final verifiedBackup = matchingHistory.first;
        await files.withStagedBackupFile(verifiedBackup, (stagedPath) async {
          if (!await _createBackupWithBackend(
            backend,
            collectionPath,
            force: true,
          )) {
            throw StateError('A safety backup could not be created.');
          }
          await _importCollectionPackageWithBackend(
            backend,
            collectionPath,
            stagedPath,
            mediaFolder: path.join(path.dirname(stagedPath), 'isolated-media'),
            mediaDb: path.join(path.dirname(stagedPath), 'isolated-media.db'),
          );
        });
      }, exclusive: true);
    });
  }

  Future<String> importFile(
    ImportFile file, {
    void Function(ImportProgress progress)? onProgress,
  }) async {
    _requireAvailable();
    final importBackend = collections.coreBackend;
    final importProfile = collections.openProfileId;
    if (file.name.toLowerCase().endsWith('.colpkg')) {
      onProgress?.call(ImportProgress(completed: 0));
      await collections.withCoreAdvisoryTransition(() {
        return collections.withCoreCollection((backend, collectionPath) async {
          if (!identical(backend, importBackend) ||
              collections.openProfileId != importProfile) {
            throw StateError(
              'The active collection changed. Import was cancelled.',
            );
          }
          final captureReopen = collections.captureCommittedImportReopen(
            backend,
          );
          CollectionImportCommittedReopenException? committed;
          try {
            await files.withStagedImportFile(file, (packagePath) async {
              try {
                await _importCollectionPackageWithBackend(
                  backend,
                  collectionPath,
                  packagePath,
                  captureReopen: captureReopen,
                );
              } on CollectionImportCommittedReopenException catch (error) {
                committed = error;
              }
            });
          } on Object {
            if (committed == null) rethrow;
          }
          final recovery = committed;
          if (recovery != null) throw recovery;
        }, exclusive: true);
      });
      onProgress?.call(ImportProgress(completed: 1, total: 1));
      return 'Collection replaced';
    }
    if (file.kind != ImportFileKind.ankiPackage ||
        !file.name.toLowerCase().endsWith('.apkg')) {
      final message = switch (file.name.toLowerCase().split('.').last) {
        'colpkg' => 'Collection package import is unavailable on this host.',
        'csv' =>
          'CSV import needs destination and column mapping before it can run.',
        _ => 'Text import is not supported by the pinned Core import service.',
      };
      throw UnsupportedError(message);
    }
    onProgress?.call(ImportProgress(completed: 0, total: 1));
    final response = await files.withStagedImportFile(file, (path) {
      return collections.withCoreCollection((backend, _) async {
        if (!identical(backend, importBackend) ||
            collections.openProfileId != importProfile) {
          throw StateError('The active collection changed. Import was cancelled.');
        }
        final presetBytes = await backend.runServiceMethod(
          CoreServiceMethod.backendImportExportService,
          CoreServiceMethod.getImportAnkiPackagePresets,
          generic.Empty().writeToBuffer(),
        );
        final options = io.ImportAnkiPackageOptions.fromBuffer(presetBytes)
          ..withScheduling = file.withCoreApkgScheduling;
        final result = await backend.runServiceMethod(
          CoreServiceMethod.backendImportExportService,
          CoreServiceMethod.importAnkiPackage,
          io.ImportAnkiPackageRequest(packagePath: path, options: options)
              .writeToBuffer(),
        );
        return io.ImportResponse.fromBuffer(result);
      });
    });
    onProgress?.call(ImportProgress(completed: 1, total: 1));
    return '${response.log.new_1.length} new, ${response.log.updated.length} updated';
  }

  Future<void> _importCollectionPackageWithBackend(
    CoreBackendTransport backend,
    String collectionPath,
    String packagePath, {
    String? mediaFolder,
    String? mediaDb,
    CommittedCollectionReopen? Function()? captureReopen,
  }) async {
    final directory = path.dirname(collectionPath);
    final targetMediaFolder = mediaFolder ?? path.join(directory, 'media');
    final targetMediaDb = mediaDb ?? path.join(directory, 'media.db');
    Object? importError;
    StackTrace? importStackTrace;
    try {
      await backend.runServiceMethod(
        CoreServiceMethod.backendCollectionService,
        CoreServiceMethod.backendCollectionClose,
        generic.Empty().writeToBuffer(),
      );
      await backend.runServiceMethod(
        CoreServiceMethod.backendImportExportService,
        CoreServiceMethod.importCollectionPackage,
        io.ImportCollectionPackageRequest(
          colPath: collectionPath,
          backupPath: packagePath,
          mediaFolder: targetMediaFolder,
          mediaDb: targetMediaDb,
        ).writeToBuffer(),
      );
    } on Object catch (error, stackTrace) {
      importError = error;
      importStackTrace = stackTrace;
    }
    try {
      await _ensureCoreCollectionOpen(backend, collectionPath);
    } on Object catch (reopenError, stackTrace) {
      collections.markCoreCollectionUnavailable();
      if (importError == null && captureReopen != null) {
        // A stale profile removes the action, not the fact of the commit.
        Error.throwWithStackTrace(
          CollectionImportCommittedReopenException(captureReopen()),
          stackTrace,
        );
      }
      final message = importError == null
          ? 'The collection package was imported, but the collection could not be reopened: $reopenError'
          : 'Collection package import failed ($importError), and reopening the collection also failed ($reopenError).';
      Error.throwWithStackTrace(StateError(message), stackTrace);
    }
    if (importError != null) {
      Error.throwWithStackTrace(importError, importStackTrace!);
    }
  }

  /// Keeps the staged CSV alive while the caller reviews Core's preview and
  /// returns an explicitly approved mapping. Returning null cancels without
  /// making an ImportCsv call.
  Future<String?> importCsv(
    ImportFile file, {
    required Future<io.CsvMetadata?> Function(
      io.CsvMetadata metadata, {
      required Future<io.CsvMetadata> Function(
        io.CsvMetadata_Delimiter delimiter,
      )
      refreshPreview,
    })
    configure,
    void Function(ImportProgress progress)? onProgress,
  }) async {
    _requireAvailable();
    if (!file.isDelimitedText) {
      throw ArgumentError.value(file.kind, 'file.kind', 'not a CSV import');
    }
    onProgress?.call(ImportProgress(completed: 0));
    return files.withStagedImportFile(file, (path) async {
      late CoreBackendTransport previewBackend;
      late String previewCollectionPath;
      final metadataBytes = await collections.withCoreCollection((
        backend,
        collectionPath,
      ) async {
        previewBackend = backend;
        previewCollectionPath = collectionPath;
        return backend.runServiceMethod(
          CoreServiceMethod.backendImportExportService,
          CoreServiceMethod.getCsvMetadata,
          io.CsvMetadataRequest(
            path: path,
            delimiter: file.name.toLowerCase().endsWith('.tsv')
                ? io.CsvMetadata_Delimiter.TAB
                : null,
          ).writeToBuffer(),
        );
      });
      Future<io.CsvMetadata> refreshPreview(
        io.CsvMetadata_Delimiter delimiter,
      ) async {
        return collections.withCoreCollection((backend, collectionPath) async {
          if (!identical(backend, previewBackend) ||
              collectionPath != previewCollectionPath) {
            throw StateError(
              'The active collection changed while CSV import was being configured.',
            );
          }
          final bytes = await backend.runServiceMethod(
            CoreServiceMethod.backendImportExportService,
            CoreServiceMethod.getCsvMetadata,
            io.CsvMetadataRequest(
              path: path,
              delimiter: delimiter,
            ).writeToBuffer(),
          );
          return io.CsvMetadata.fromBuffer(bytes);
        });
      }

      final approved = await configure(
        io.CsvMetadata.fromBuffer(metadataBytes),
        refreshPreview: refreshPreview,
      );
      if (approved == null) return null;
      _validateCsvMetadata(approved);
      final importBytes = await collections.withCoreCollection((
        backend,
        collectionPath,
      ) async {
        if (!identical(backend, previewBackend) ||
            collectionPath != previewCollectionPath) {
          throw StateError(
            'The active collection changed while CSV import was being configured. Import was cancelled.',
          );
        }
        return backend.runServiceMethod(
          CoreServiceMethod.backendImportExportService,
          CoreServiceMethod.importCsv,
          io.ImportCsvRequest(path: path, metadata: approved).writeToBuffer(),
        );
      });
      final response = io.ImportResponse.fromBuffer(importBytes);
      onProgress?.call(ImportProgress(completed: 1, total: 1));
      return '${response.log.new_1.length} new, ${response.log.updated.length} updated';
    });
  }

  void _validateCsvMetadata(io.CsvMetadata metadata) {
    if (!metadata.hasGlobalNotetype() || metadata.globalNotetype.id <= 0) {
      throw ArgumentError('Choose a valid note type before importing CSV.');
    }
    if (!metadata.hasDeckId() || metadata.deckId <= 0) {
      throw ArgumentError(
        'Choose a valid destination deck before importing CSV.',
      );
    }
    if (metadata.globalNotetype.fieldColumns.isEmpty ||
        metadata.globalNotetype.fieldColumns.every((column) => column == 0) ||
        metadata.globalNotetype.fieldColumns.any(
          (column) => column > metadata.columnLabels.length,
        )) {
      throw ArgumentError('Map at least one CSV column to a note field.');
    }
  }

  Future<Uint8List> exportApkg(DeckPickerExportDeckRequest request) async {
    _requireAvailable();
    final mapped = mapCoreApkgExportRequest(request);
    return files.withTemporaryOutputFile('apkg', (path) async {
      final output = io.ExportAnkiPackageRequest(
        outPath: path,
        options: mapped.options,
        limit: mapped.limit,
      );
      await _call(CoreServiceMethod.exportAnkiPackage, output.writeToBuffer());
    });
  }

  /// Exports the active collection as a restorable .colpkg package.
  ///
  /// This is distinct from APKG export: Core includes the collection config
  /// and can optionally include media, while preserving the live collection.
  Future<Uint8List> exportCollectionPackage({
    required bool includeMedia,
    required bool legacy,
  }) async {
    _requireAvailable();
    return collections.withCoreAdvisoryTransition(() {
      return collections.withCoreCollection((backend, collectionPath) async {
        Uint8List? exportedBytes;
        Object? exportError;
        StackTrace? exportStackTrace;
        try {
          exportedBytes = await files.withTemporaryOutputFile('colpkg', (
            outPath,
          ) async {
            await backend.runServiceMethod(
              CoreServiceMethod.backendImportExportService,
              CoreServiceMethod.exportCollectionPackage,
              io.ExportCollectionPackageRequest(
                outPath: outPath,
                includeMedia: includeMedia,
                legacy: legacy,
              ).writeToBuffer(),
            );
          });
        } on Object catch (error, stackTrace) {
          exportError = error;
          exportStackTrace = stackTrace;
        }

        try {
          await _ensureCoreCollectionOpen(backend, collectionPath);
        } on Object catch (error, stackTrace) {
          collections.markCoreCollectionUnavailable();
          final message = exportError == null
              ? 'The collection package was created, but the collection could not be reopened: $error'
              : 'Collection package export failed ($exportError), and reopening the collection also failed ($error).';
          Error.throwWithStackTrace(StateError(message), stackTrace);
        }

        if (exportError != null) {
          Error.throwWithStackTrace(exportError, exportStackTrace!);
        }
        return exportedBytes!;
      }, exclusive: true);
    });
  }

  /// Core takes its open collection out of the backend while exporting a
  /// collection package. Probe that state and restore the same profile before
  /// releasing the runtime's active-call lease, including after export errors.
  Future<void> _ensureCoreCollectionOpen(
    CoreBackendTransport backend,
    String collectionPath,
  ) async {
    try {
      await backend.runServiceMethod(
        CoreServiceMethod.backendCollectionService,
        CoreServiceMethod.backendCollectionGetUndoStatus,
        generic.Empty().writeToBuffer(),
      );
      return;
    } on Object {
      final collectionDirectory = path.dirname(collectionPath);
      await backend.runServiceMethod(
        CoreServiceMethod.backendCollectionService,
        CoreServiceMethod.backendCollectionOpen,
        collection.OpenCollectionRequest(
          collectionPath: collectionPath,
          mediaFolderPath: path.join(collectionDirectory, 'media'),
          mediaDbPath: path.join(collectionDirectory, 'media.db'),
        ).writeToBuffer(),
      );
    }
  }

  Future<Uint8List> exportText(DeckPickerExportDeckRequest request) async {
    _requireAvailable();
    final limit = request.deckId == null
        ? null
        : io.ExportLimit(deckId: request.deckId);
    return files.withTemporaryOutputFile('csv', (path) async {
      switch (request.format) {
        case DeckPickerExportFormat.notes:
          final output = io.ExportNoteCsvRequest(
            outPath: path,
            withHtml: request.includeHtml,
            withTags: request.includeTags,
            withDeck: request.includeDeckName,
            withNotetype: request.includeNotetypeName,
            withGuid: request.includeGuid,
            limit: limit,
          );
          await _call(CoreServiceMethod.exportNoteCsv, output.writeToBuffer());
          break;
        case DeckPickerExportFormat.cards:
          final output = io.ExportCardCsvRequest(
            outPath: path,
            withHtml: request.includeHtml,
            limit: limit,
          );
          await _call(CoreServiceMethod.exportCardCsv, output.writeToBuffer());
          break;
        case DeckPickerExportFormat.collection:
        case DeckPickerExportFormat.apkg:
          throw ArgumentError.value(
            request.format,
            'request.format',
            'not a text export',
          );
      }
    });
  }

  // Resolving a relay is asynchronous. Bind the request to the profile
  // and backend that owned the credentials before that await.
  void Function() _syncGuard() {
    final profile = collections.openProfileId;
    final backend = collections.coreBackend;
    return () {
      _requireAvailable();
      if (profile != collections.openProfileId ||
          !identical(backend, collections.coreBackend)) {
        throw StateError('The active collection changed before sync');
      }
    };
  }

  Future<sync.SyncAuth> login({
    required String username,
    required String password,
    String? endpoint,
  }) async {
    _requireAvailable();
    if (username.trim().isEmpty || password.isEmpty) {
      throw ArgumentError('Username and password are required.');
    }
    final check = _syncGuard();
    final route = await syncTransport(requireSyncEndpoint(endpoint));
    check();
    final result = await collections.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.syncLogin,
      sync.SyncLoginRequest(
        username: username,
        password: password,
        endpoint: route,
      ).writeToBuffer(),
    );
    final auth = sync.SyncAuth.fromBuffer(result);
    if (auth.endpoint != route) throw StateError('Unexpected login endpoint');
    return auth..endpoint = requireSyncEndpoint(endpoint);
  }

  Future<decks.DeckTreeNode> deckTree({DateTime? now}) async {
    _requireAvailable();
    final timestamp = now ?? DateTime.now();
    final request = decks.DeckTreeRequest(
      now: Int64(timestamp.millisecondsSinceEpoch ~/ 1000),
    );
    final result = await collections.runCoreServiceMethod(
      CoreServiceMethod.backendDecksService,
      CoreServiceMethod.deckTree,
      request.writeToBuffer(),
    );
    return decks.DeckTreeNode.fromBuffer(result);
  }

  Future<sync.SyncStatusResponse> status(sync.SyncAuth auth) async {
    final check = _syncGuard();
    final local = sync.SyncAuth.fromBuffer(auth.writeToBuffer())
      ..endpoint = await syncTransport(auth.endpoint);
    check();
    final result = await collections.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.syncStatus,
      local.writeToBuffer(),
    );
    final response = sync.SyncStatusResponse.fromBuffer(result);
    if (response.hasNewEndpoint() && response.newEndpoint.isNotEmpty) {
      checkServerResponse(auth.endpoint, response.newEndpoint);
    }
    return response;
  }

  Future<sync.SyncCollectionResponse> syncCollection(
    sync.SyncAuth auth, {
    bool syncMedia = true,
  }) async {
    final check = _syncGuard();
    final local = sync.SyncAuth.fromBuffer(auth.writeToBuffer())
      ..endpoint = await syncTransport(auth.endpoint);
    check();
    return collections.withCoreAdvisoryTransition(() async {
      final result = await collections.runCoreServiceMethod(
        CoreServiceMethod.backendSyncService,
        CoreServiceMethod.syncCollection,
        sync.SyncCollectionRequest(
          auth: local,
          syncMedia: syncMedia,
        ).writeToBuffer(),
        operationKey: 'collectionSync',
      );
      final response = sync.SyncCollectionResponse.fromBuffer(result);
      if (response.hasNewEndpoint() && response.newEndpoint.isNotEmpty) {
        checkServerResponse(auth.endpoint, response.newEndpoint);
      }
      return response;
    });
  }

  Future<void> abortSync() async {
    _requireAvailable();
    await collections.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.abortSync,
      generic.Empty().writeToBuffer(),
      allowConcurrent: true,
      waitForOperationKey: 'collectionSync',
      repeatWhileOperationActive: true,
    );
  }

  Future<void> syncMedia(sync.SyncAuth auth) async {
    final check = _syncGuard();
    final local = sync.SyncAuth.fromBuffer(auth.writeToBuffer())
      ..endpoint = await syncTransport(auth.endpoint);
    check();
    await collections.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.syncMedia,
      local.writeToBuffer(),
      operationKey: 'mediaSync',
    );
  }

  Future<sync.MediaSyncStatusResponse> mediaSyncStatus() async {
    _requireAvailable();
    final result = await collections.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.mediaSyncStatus,
      generic.Empty().writeToBuffer(),
      allowConcurrent: true,
      waitForOperationKey: 'mediaSync',
    );
    return sync.MediaSyncStatusResponse.fromBuffer(result);
  }

  Future<void> abortMediaSync() async {
    _requireAvailable();
    await collections.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.abortMediaSync,
      generic.Empty().writeToBuffer(),
      allowConcurrent: true,
      waitForOperationKey: 'mediaSync',
      repeatWhileOperationActive: true,
    );
  }

  Future<void> fullUploadOrDownload(
    sync.SyncAuth auth, {
    required bool upload,
    int? serverUsn,
  }) async {
    final check = _syncGuard();
    final local = sync.SyncAuth.fromBuffer(auth.writeToBuffer())
      ..endpoint = await syncTransport(auth.endpoint);
    check();
    await collections.withCoreAdvisoryTransition(() {
      return collections.runCoreServiceMethod(
        CoreServiceMethod.backendSyncService,
        CoreServiceMethod.fullUploadOrDownload,
        sync.FullUploadOrDownloadRequest(
          auth: local,
          upload: upload,
          serverUsn: serverUsn,
        ).writeToBuffer(),
        operationKey: 'collectionSync',
      );
    });
  }
}

({io.ExportAnkiPackageOptions options, io.ExportLimit? limit})
mapCoreApkgExportRequest(DeckPickerExportDeckRequest request) {
  final options = io.ExportAnkiPackageOptions(
    withScheduling: request.includeScheduling,
    withDeckConfigs: request.includeDeckConfigs,
    withMedia: request.includeMedia,
    legacy: request.includeLegacy,
  );
  final deckId = request.deckId;
  return (
    options: options,
    limit: deckId == null ? null : io.ExportLimit(deckId: deckId),
  );
}
