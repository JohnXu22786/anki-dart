/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/app_services.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart'
    show DeckPickerDeck, DeckPickerImportProvider;
import 'package:anki_app/core_backend_transport.dart';
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/import_export.pb.dart' as io;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:anki_dart/deck_picker.dart';
import 'package:anki_dart/profile_onboarding.dart'
    show ProfileId, ProfileName, ProfileSwitchBlockReason;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'default app services expose Core file import for native collections',
    () async {
      final transport = _Transport();
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final services = AppServices(
        startup: _Startup(),
        profiles: _Profiles(),
        collections: runtime,
      );
      final importer = services.deckPicker as DeckPickerImportProvider;

      expect(importer.canImportFiles, isTrue);
      expect(
        await importer.importFile(
          ImportFile.fromBytes(name: 'deck.apkg', bytes: [1, 2, 3]),
        ),
        '1 new, 0 updated',
      );
      expect(transport.calls.map((call) => call.$2), [
        CoreServiceMethod.getImportAnkiPackagePresets,
        CoreServiceMethod.importAnkiPackage,
      ]);
      await runtime.close();
    },
  );

  test(
    'routes APKG import through pinned service methods and removes staging',
    () async {
      final transport = _Transport();
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final flows = CoreCollectionFlows(runtime);
      String? stagedPath;
      final file = ImportFile.fromBytes(name: 'deck.apkg', bytes: [1, 2, 3]);

      final progress = <ImportProgress>[];
      final summary = await flows.importFile(file, onProgress: progress.add);

      expect(summary, '1 new, 0 updated');
      expect(progress.map((item) => (item.completed, item.total)), [
        (0, 1),
        (1, 1),
      ]);
      expect(transport.calls.map((call) => (call.$1, call.$2)), [
        (
          CoreServiceMethod.backendImportExportService,
          CoreServiceMethod.getImportAnkiPackagePresets,
        ),
        (
          CoreServiceMethod.backendImportExportService,
          CoreServiceMethod.importAnkiPackage,
        ),
      ]);
      final request = io.ImportAnkiPackageRequest.fromBuffer(
        transport.calls.last.$3,
      );
      stagedPath = request.packagePath;
      expect(stagedPath, isNot(contains('content://')));
      expect(await File(stagedPath).exists(), isFalse);
      expect(request.options.hasWithScheduling(), isTrue);
    },
  );

  test('cleans temporary import data when Core returns an error', () async {
    final transport = _Transport()..importError = StateError('import failed');
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));

    await expectLater(
      CoreCollectionFlows(
        runtime,
      ).importFile(ImportFile.fromBytes(name: 'deck.apkg', bytes: [1, 2, 3])),
      throwsA(isA<StateError>()),
    );

    final stagedPath = io.ImportAnkiPackageRequest.fromBuffer(
      transport.calls.last.$3,
    ).packagePath;
    expect(await File(stagedPath).exists(), isFalse);
  });

  test(
    'maps APKG export options and deck limit to Core request bytes',
    () async {
      final transport = _Transport();
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final flows = CoreCollectionFlows(runtime);
      final request = DeckPickerExportDeckRequest(
        format: DeckPickerExportFormat.apkg,
        deckId: Int64(42),
        options: const DeckPickerExportOptions(
          includeScheduling: true,
          includeMedia: true,
          includeLegacy: true,
        ),
      );

      final exported = await flows.exportApkg(request);
      expect(exported, [1, 2, 3]);

      final call = transport.calls.single;
      expect(
        (call.$1, call.$2),
        (
          CoreServiceMethod.backendImportExportService,
          CoreServiceMethod.exportAnkiPackage,
        ),
      );
      final decoded = io.ExportAnkiPackageRequest.fromBuffer(call.$3);
      expect(decoded.limit.deckId, Int64(42));
      expect(decoded.options.withScheduling, isTrue);
      expect(decoded.options.withMedia, isTrue);
    },
  );

  test(
    'maps text export options and deck limits to Core CSV requests',
    () async {
      final transport = _Transport();
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final flows = CoreCollectionFlows(runtime);

      final notes = await flows.exportText(
        DeckPickerExportDeckRequest(
          format: DeckPickerExportFormat.notes,
          deckId: Int64(42),
          options: const DeckPickerExportOptions(
            includeHtml: true,
            includeTags: true,
            includeDeckName: true,
            includeNotetypeName: true,
            includeGuid: true,
          ),
        ),
      );
      final cards = await flows.exportText(
        DeckPickerExportDeckRequest(
          format: DeckPickerExportFormat.cards,
          deckId: null,
          options: const DeckPickerExportOptions(includeHtml: true),
        ),
      );

      expect(notes, utf8.encode('note,csv'));
      expect(cards, utf8.encode('card,csv'));
      expect(transport.calls.map((call) => (call.$1, call.$2)), [
        (
          CoreServiceMethod.backendImportExportService,
          CoreServiceMethod.exportNoteCsv,
        ),
        (
          CoreServiceMethod.backendImportExportService,
          CoreServiceMethod.exportCardCsv,
        ),
      ]);
      final noteRequest = io.ExportNoteCsvRequest.fromBuffer(
        transport.calls[0].$3,
      );
      expect(noteRequest.limit.deckId, Int64(42));
      expect(noteRequest.withHtml, isTrue);
      expect(noteRequest.withTags, isTrue);
      expect(noteRequest.withDeck, isTrue);
      expect(noteRequest.withNotetype, isTrue);
      expect(noteRequest.withGuid, isTrue);
      expect(
        io.ExportCardCsvRequest.fromBuffer(transport.calls[1].$3).withHtml,
        isTrue,
      );
    },
  );

  test(
    'gets CSV preview metadata and imports only the supplied mapping',
    () async {
      final transport = _Transport();
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final flows = CoreCollectionFlows(runtime);
      final file = ImportFile.fromBytes(name: 'notes.csv', bytes: [1, 2, 3]);

      final summary = await flows.importCsv(
        file,
        configure: (metadata) async {
          expect(metadata.columnLabels, ['Front', 'Back']);
          metadata.deckId = Int64(42);
          metadata.globalNotetype.fieldColumns
            ..clear()
            ..addAll([1, 2]);
          return metadata;
        },
      );

      expect(summary, '2 new, 1 updated');
      expect(transport.calls.map((call) => call.$2), [
        CoreServiceMethod.getCsvMetadata,
        CoreServiceMethod.importCsv,
      ]);
      final metadataRequest = io.CsvMetadataRequest.fromBuffer(
        transport.calls.first.$3,
      );
      expect(metadataRequest.path, isNotEmpty);
      final importRequest = io.ImportCsvRequest.fromBuffer(
        transport.calls.last.$3,
      );
      expect(importRequest.path, metadataRequest.path);
      expect(importRequest.metadata.deckId, Int64(42));
      expect(importRequest.metadata.globalNotetype.fieldColumns, [1, 2]);
      expect(await File(importRequest.path).exists(), isFalse);
    },
  );

  test('CSV preview cancellation does not call the import method', () async {
    final transport = _Transport();
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    final result = await CoreCollectionFlows(runtime).importCsv(
      ImportFile.fromBytes(name: 'notes.csv', bytes: [1]),
      configure: (_) async => null,
    );

    expect(result, isNull);
    expect(transport.calls.map((call) => call.$2), [
      CoreServiceMethod.getCsvMetadata,
    ]);
  });

  test(
    'CSV import cancels if the active profile changes during configuration',
    () async {
      final activeTransport = _Transport();
      final otherTransport = _Transport();
      const activeProfile = ProfileId('active');
      const otherProfile = ProfileId('other');
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async =>
            '/${profile.value}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (profile) async =>
            profile == activeProfile ? activeTransport : otherTransport,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(activeProfile);
      final configureStarted = Completer<void>();
      final continueConfiguration = Completer<io.CsvMetadata?>();
      final import = CoreCollectionFlows(runtime).importCsv(
        ImportFile.fromBytes(name: 'notes.csv', bytes: [1, 2, 3]),
        configure: (_) {
          configureStarted.complete();
          return continueConfiguration.future;
        },
      );
      await configureStarted.future;

      await runtime.switchProfile(otherProfile, () async {});
      await runtime.openCore(otherProfile);
      final approved = io.CsvMetadata(
        columnLabels: ['Front', 'Back'],
        globalNotetype: io.CsvMetadata_MappedNotetype(
          id: Int64(1),
          fieldColumns: [1, 2],
        ),
        deckId: Int64(1),
      );
      continueConfiguration.complete(approved);

      await expectLater(import, throwsStateError);
      expect(activeTransport.calls.map((call) => call.$2), [
        CoreServiceMethod.getCsvMetadata,
      ]);
      expect(otherTransport.calls, isEmpty);
      await runtime.close();
    },
  );

  test('CSV mapping with no mapped fields is rejected before import', () async {
    final transport = _Transport();
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    await expectLater(
      CoreCollectionFlows(runtime).importCsv(
        ImportFile.fromBytes(name: 'notes.csv', bytes: [1]),
        configure: (metadata) async {
          metadata.globalNotetype.fieldColumns
            ..clear()
            ..addAll([0, 0]);
          return metadata;
        },
      ),
      throwsArgumentError,
    );

    expect(transport.calls.map((call) => call.$2), [
      CoreServiceMethod.getCsvMetadata,
    ]);
  });

  test('routes media sync, status, and abort through pinned methods', () async {
    final transport = _Transport();
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    final flows = CoreCollectionFlows(runtime);
    final auth = sync.SyncAuth(hkey: 'session-key');

    await flows.syncMedia(auth);
    final status = await flows.mediaSyncStatus();
    expect(status.active, isTrue);
    expect(status.progress.checked, '3');
    await flows.abortMediaSync();

    expect(transport.calls.map((call) => call.$2), [
      CoreServiceMethod.syncMedia,
      CoreServiceMethod.mediaSyncStatus,
      CoreServiceMethod.abortMediaSync,
    ]);
    expect(sync.SyncAuth.fromBuffer(transport.calls.first.$3).hkey, auth.hkey);
    expect(transport.concurrency, [false, true, true]);
  });

  test('refuses Core imports until active and routes collection packages through Core', () async {
    final runtime = _runtime(_Transport());
    final flows = CoreCollectionFlows(runtime);
    await expectLater(
      flows.importFile(ImportFile.fromBytes(name: 'file.apkg', bytes: [1])),
      throwsA(isA<UnsupportedError>()),
    );
    await runtime.openCore(const ProfileId('active'));
    await expectLater(
      flows.importFile(
        ImportFile.fromBytes(name: 'replace.colpkg', bytes: [1]),
      ),
      completion('Collection replaced'),
    );
  });

  test(
    'routes collection package replacement through pinned Core paths',
    () async {
      final transport = _Transport();
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final summary = await CoreCollectionFlows(
        runtime,
      ).importFile(ImportFile.fromBytes(name: 'replace.colpkg', bytes: [1, 2]));

      expect(summary, 'Collection replaced');
      final call = transport.calls.single;
      expect(call.$1, CoreServiceMethod.backendImportExportService);
      expect(call.$2, 0);
      final request = io.ImportCollectionPackageRequest.fromBuffer(call.$3);
      expect(request.colPath, 'unused');
      expect(request.mediaFolder, './media');
      expect(request.mediaDb, './media.db');
      expect(request.backupPath, isNot('unused'));
      expect(await File(request.backupPath).exists(), isFalse);
    },
  );

  test(
    'collection replacement pins its path while selected file staging waits',
    () async {
      final activeTransport = _Transport();
      final otherTransport = _Transport();
      final activeProfile = const ProfileId('active');
      final otherProfile = const ProfileId('other');
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async =>
            '/${profile.value}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (profile) async =>
            profile == activeProfile ? activeTransport : otherTransport,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(activeProfile);
      final flows = CoreCollectionFlows(runtime);
      final stagingStarted = Completer<void>();
      final releaseStaging = Completer<void>();
      final file = ImportFile.fromByteStream(
        name: 'replace.colpkg',
        size: 1,
        byteStream: (() async* {
          stagingStarted.complete();
          await releaseStaging.future;
          yield Uint8List.fromList([1]);
        })(),
      );
      final import = flows.importFile(file);
      await stagingStarted.future;

      var selectionPersisted = false;
      final switching = runtime.switchProfile(otherProfile, () async {
        selectionPersisted = true;
      });
      await Future<void>.delayed(Duration.zero);
      expect(selectionPersisted, isFalse);

      releaseStaging.complete();
      await expectLater(import, completion('Collection replaced'));
      await switching;
      await runtime.openCore(otherProfile);

      final request = io.ImportCollectionPackageRequest.fromBuffer(
        activeTransport.calls.single.$3,
      );
      expect(request.colPath, '/active/collection.anki2');
      expect(otherTransport.calls, isEmpty);
      await runtime.close();
    },
  );

  test(
    'routes account, status, normal sync, and full transfer requests',
    () async {
      final transport = _Transport();
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final flows = CoreCollectionFlows(runtime);

      final auth = await flows.login(username: 'user', password: 'secret');
      expect(auth.hkey, 'session-key');
      final status = await flows.status(auth);
      expect(status.required, sync.SyncStatusResponse_Required.NORMAL_SYNC);
      expect(auth.endpoint, 'https://status.example');
      final response = await flows.syncCollection(auth);
      expect(
        response.required,
        sync.SyncCollectionResponse_ChangesRequired.NO_CHANGES,
      );
      expect(auth.endpoint, 'https://collection.example');
      final syncRequest = sync.SyncCollectionRequest.fromBuffer(
        transport.calls[2].$3,
      );
      expect(syncRequest.syncMedia, isTrue);
      expect(response.serverMediaUsn, 23);
      await flows.fullUploadOrDownload(auth, upload: true, serverUsn: 9);

      expect(transport.calls.map((call) => (call.$1, call.$2)), [
        (1, CoreServiceMethod.syncLogin),
        (1, CoreServiceMethod.syncStatus),
        (1, CoreServiceMethod.syncCollection),
        (1, CoreServiceMethod.fullUploadOrDownload),
      ]);
      expect(
        sync.SyncLoginRequest.fromBuffer(transport.calls[0].$3).username,
        'user',
      );
      expect(sync.SyncAuth.fromBuffer(transport.calls[1].$3).hkey, auth.hkey);
      final full = sync.FullUploadOrDownloadRequest.fromBuffer(
        transport.calls[3].$3,
      );
      expect(full.upload, isTrue);
      expect(full.serverUsn, 9);
      expect(full.auth.endpoint, 'https://collection.example');
    },
  );

  test(
    'reloads the active Core deck tree for Deck Picker after sync',
    () async {
      final transport = _Transport();
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final repository = CollectionDeckPickerRepository(
        runtime,
        importFileHandler: (file, {onProgress}) async => file.name,
      );

      final decks = await repository.loadDecks();

      expect(decks.single.name, 'After sync');
      expect(decks.single.exactId, Int64(42));
      expect(decks.single.newCount, 3);
      expect(repository.currentStudyDeckId, Int64(42));
      expect(transport.calls.map((call) => (call.$1, call.$2)), [
        (CoreServiceMethod.backendDecksService, CoreServiceMethod.deckTree),
        (
          CoreServiceMethod.backendDecksService,
          CoreCollectionServices.backendDeckGetCurrentMethodId,
        ),
        (
          CoreCollectionServices.backendCollectionServiceId,
          CoreCollectionServices.backendCollectionGetUndoStatusMethodId,
        ),
        (29, 1),
      ]);
      expect(
        deck_proto.DeckTreeRequest.fromBuffer(transport.calls.first.$3).now,
        greaterThan(0),
      );
    },
  );

  test('opens the note editor for a selected Core-owned deck', () async {
    final transport = _Transport();
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    final repository = CollectionDeckPickerRepository(runtime);
    final deck = DeckPickerDeck(id: 42, exactId: Int64(42), name: 'After sync');

    await repository.selectDeckForBrowse(deck);

    final port = await repository.selectDeckAndCreateNewNotePort(deck);

    expect(port, isNotNull);
    expect(transport.calls.map((call) => (call.$1, call.$2)), [
      (CoreServiceMethod.backendDecksService, CoreServiceMethod.deckTree),
      (
        CoreServiceMethod.backendDecksService,
        CoreCollectionServices.backendDeckSetCurrentMethodId,
      ),
      (CoreServiceMethod.backendDecksService, CoreServiceMethod.deckTree),
      (
        CoreServiceMethod.backendDecksService,
        CoreCollectionServices.backendDeckSetCurrentMethodId,
      ),
    ]);
  });

  test(
    'pins backend service and delegated method indexes to the Core descriptor',
    () {
      expect(CoreServiceMethod.backendImportExportService, 39);
      expect(CoreServiceMethod.backendSyncService, 1);
      expect(CoreServiceMethod.importAnkiPackage, 2);
      expect(CoreServiceMethod.getImportAnkiPackagePresets, 3);
      expect(CoreServiceMethod.exportAnkiPackage, 4);
      expect(CoreServiceMethod.getCsvMetadata, 5);
      expect(CoreServiceMethod.importCsv, 6);
      expect(CoreServiceMethod.exportNoteCsv, 7);
      expect(CoreServiceMethod.exportCardCsv, 8);
      expect(CoreServiceMethod.syncLogin, 3);
      expect(CoreServiceMethod.syncCollection, 5);
      expect(CoreServiceMethod.fullUploadOrDownload, 6);
      expect(CoreServiceMethod.backendDecksService, 7);
      expect(CoreServiceMethod.deckTree, 4);
    },
  );
}

CollectionRuntime _runtime(_Transport transport) => CollectionRuntime(
  locationForProfile: (_) async => 'unused',
  coreOwnsCollection: true,
  createCoreBackend: (_) async => transport,
  openCoreCollectionForProfile: (_, _, _) async {},
);

final class _Startup implements StartupService {
  @override
  Future<void> completeOnboarding() async {}

  @override
  Future<bool> isFirstRun() async => false;
}

final class _Profiles implements ProfileRepository {
  @override
  Future<void> create(
    ProfileId id,
    ProfileName name, {
    bool isActive = false,
  }) async {}

  @override
  Future<ProfileSnapshot> load() async => ProfileSnapshot(items: const []);

  @override
  Iterable<Future<ProfileSwitchBlockReason?> Function()>
  get profileSwitchChecks => const [];

  @override
  Future<void> persistActiveProfile(ProfileId id) async {}

  @override
  Future<void> rename(ProfileId id, ProfileName name) async {}
}

final class _Transport implements CoreBackendTransport {
  final calls = <(int, int, Uint8List)>[];
  final concurrency = <bool>[];
  Object? importError;

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {}

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) async => Uint8List(0);

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    calls.add((serviceId, methodId, Uint8List.fromList(protobufRequest)));
    concurrency.add(allowConcurrent);
    if (serviceId == CoreServiceMethod.backendImportExportService &&
        methodId == CoreServiceMethod.getCsvMetadata) {
      return io.CsvMetadata(
        columnLabels: ['Front', 'Back'],
        globalNotetype: io.CsvMetadata_MappedNotetype(
          id: Int64(1),
          fieldColumns: [1, 2],
        ),
        deckId: Int64(1),
        preview: [
          generic.StringList(vals: ['Question', 'Answer']),
        ],
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendImportExportService &&
        methodId == CoreServiceMethod.importCsv) {
      return io.ImportResponse(
        log: io.ImportResponse_Log(
          new_1: [io.ImportResponse_Note(), io.ImportResponse_Note()],
          updated: [io.ImportResponse_Note()],
          foundNotes: 3,
        ),
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.mediaSyncStatus) {
      return sync.MediaSyncStatusResponse(
        active: true,
        progress: sync.MediaSyncProgress(checked: '3', added: '1'),
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendImportExportService &&
        methodId == CoreServiceMethod.getImportAnkiPackagePresets) {
      return io.ImportAnkiPackageOptions(withScheduling: true).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendImportExportService &&
        methodId == CoreServiceMethod.importAnkiPackage) {
      final error = importError;
      if (error != null) throw error;
      return io.ImportResponse(
        log: io.ImportResponse_Log(new_1: [io.ImportResponse_Note()]),
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.syncLogin) {
      return sync.SyncAuth(hkey: 'session-key').writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.syncStatus) {
      return sync.SyncStatusResponse(
        required: sync.SyncStatusResponse_Required.NORMAL_SYNC,
        newEndpoint: 'https://status.example',
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.syncCollection) {
      return sync.SyncCollectionResponse(
        required: sync.SyncCollectionResponse_ChangesRequired.NO_CHANGES,
        newEndpoint: 'https://collection.example',
        serverMediaUsn: 23,
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendDecksService &&
        methodId == CoreServiceMethod.deckTree) {
      return deck_proto.DeckTreeNode(
        children: [
          deck_proto.DeckTreeNode(
            deckId: Int64(42),
            name: 'After sync',
            newCount: 3,
          ),
        ],
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendDecksService &&
        methodId == CoreCollectionServices.backendDeckGetCurrentMethodId) {
      return deck_proto.Deck(id: Int64(42), name: 'After sync').writeToBuffer();
    }
    if (serviceId == 29 && methodId == 1) {
      return search.SearchResponse().writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendImportExportService &&
        methodId == CoreServiceMethod.exportAnkiPackage) {
      final request = io.ExportAnkiPackageRequest.fromBuffer(protobufRequest);
      await File(request.outPath).writeAsBytes([1, 2, 3]);
      return Uint8List(0);
    }
    if (serviceId == CoreServiceMethod.backendImportExportService &&
        methodId == CoreServiceMethod.exportNoteCsv) {
      final request = io.ExportNoteCsvRequest.fromBuffer(protobufRequest);
      await File(request.outPath).writeAsString('note,csv');
      return Uint8List(0);
    }
    if (serviceId == CoreServiceMethod.backendImportExportService &&
        methodId == CoreServiceMethod.exportCardCsv) {
      final request = io.ExportCardCsvRequest.fromBuffer(protobufRequest);
      await File(request.outPath).writeAsString('card,csv');
      return Uint8List(0);
    }
    return generic.Empty().writeToBuffer();
  }

  @override
  Future<void> closeCollection() async {}

  @override
  Future<void> close() async {}
}
