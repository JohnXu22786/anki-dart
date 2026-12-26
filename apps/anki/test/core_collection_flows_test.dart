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
import 'package:anki_app/backup_history_screen.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/app_services.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart'
    show DeckPickerDeck, DeckPickerExportDeckProvider, DeckPickerImportProvider;
import 'package:anki_app/core_backend_transport.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/import_export.pb.dart' as io;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:anki_dart/deck_picker.dart';
import 'package:anki_dart/profile_onboarding.dart'
    show ProfileId, ProfileName, ProfileSwitchBlockReason;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;

void main() {
  test(
    'Core advisory sync transitions preserve offline abort ordering',
    () async {
      for (final upload in <bool?>[null, true, false]) {
        final transport = _Transport();
        final started = Completer<void>();
        final release = Completer<void>();
        transport.syncCollectionStarted = started;
        transport.releaseSyncCollection = release;
        final runtime = _runtime(transport);
        await runtime.openCore(const ProfileId('active'));
        final flows = CoreCollectionFlows(runtime);
        final originalEpoch = runtime.coreAdvisoryEpoch;
        final common = runtime.pendingCollectionLifecycle;
        final owner = runtime.coreBackend;
        await expectLater(
          flows.fullUploadOrDownload(sync.SyncAuth(), upload: true),
          throwsFormatException,
        );
        expect(runtime.coreAdvisoryEpoch, same(originalEpoch));
        expect(transport.calls, isEmpty);
        final auth = sync.SyncAuth(
          endpoint: 'https://sync.example/',
          hkey: 'session-key',
        );
        final Future<void> operation = upload == null
            ? flows.syncCollection(auth).then<void>((_) {})
            : flows.fullUploadOrDownload(auth, upload: upload, serverUsn: 9);
        try {
          await Future.any<void>([
            started.future,
            operation.then<void>(
              (_) => throw StateError('Sync did not reach admission'),
            ),
          ]);
          expect(runtime.coreReadOnlyViewReady, isTrue);
          expect(runtime.coreAdvisoryReady, isFalse);
          expect(runtime.coreAdvisoryEpoch, isNot(same(originalEpoch)));
          expect(runtime.pendingCollectionLifecycle, same(common));
          final method = upload == null
              ? CoreServiceMethod.syncCollection
              : CoreServiceMethod.fullUploadOrDownload;
          expect(transport.calls.single.$2, method);
          if (upload != null) {
            final request = sync.FullUploadOrDownloadRequest.fromBuffer(
              transport.calls.single.$3,
            );
            expect(request.upload, upload);
            expect(request.serverUsn, 9);
          }
          await flows.abortSync();
          await operation;
          expect(transport.calls.map((call) => call.$2), [
            method,
            CoreServiceMethod.abortSync,
          ]);
          expect(transport.concurrency, [false, true]);
          expect(runtime.coreAdvisoryReady, isTrue);
          expect(runtime.coreAdvisoryEpoch, isNot(same(originalEpoch)));
          expect(runtime.pendingCollectionLifecycle, same(common));
          expect(runtime.coreBackend, same(owner));
        } finally {
          if (!release.isCompleted) release.complete();
          await operation;
          await runtime.close();
        }
      }
    },
  );

  test('backup history is scoped to the currently open profile', () async {
    final transport = _Transport();
    final locations = <String>[];
    final runtime = CollectionRuntime(
      locationForProfile: (profile) async =>
          '/${profile.value}/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => transport,
      openCoreCollectionForProfile: (_, _, _) async {},
      listCoreBackupFiles: (location) async {
        locations.add(location);
        return [
          (
            path: '$location/backups/backup-1.colpkg',
            size: 42,
            modified: DateTime.utc(2025),
          ),
        ];
      },
    );
    await runtime.openCore(const ProfileId('profile-a'));

    final history = await CoreCollectionFlows(runtime).listBackupHistory();

    expect(locations, ['/profile-a/collection.anki2']);
    expect(history.single.size, 42);
    await runtime.close();
  });

  test('restore stages the listed backup before requiring a safety backup', () async {
    final root = await Directory.systemTemp.createTemp('restore-backup-test');
    final collectionPath = '${root.path}/profile/collection.anki2';
    final backupFolder = '${root.path}/profile/backups';
    await Directory(backupFolder).create(recursive: true);
    final backupFile = File('$backupFolder/backup-2025-01-01.colpkg');
    await backupFile.writeAsString('verified no-media backup');
    final stat = await backupFile.stat();
    final listedBackup = (
      path: backupFile.path,
      size: stat.size,
      modified: stat.modified,
    );
    final foreignNested = Directory('${root.path}/foreign/nested');
    await foreignNested.create(recursive: true);
    final foreignBackup = File('${root.path}/foreign/backup-2025-01-01.colpkg');
    await foreignBackup.writeAsBytes(List.filled(stat.size, 0x78));
    await foreignBackup.setLastModified(stat.modified);
    await Link('$backupFolder/link').create(foreignNested.path);
    final callerSelected = (
      path:
          '$backupFolder${Platform.pathSeparator}link${Platform.pathSeparator}..${Platform.pathSeparator}${path.basename(backupFile.path)}',
      size: stat.size,
      modified: stat.modified,
    );
    final transport = _Transport()
      ..backupCreated = true
      ..duringBackup = () => backupFile.delete();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => collectionPath,
      coreOwnsCollection: true,
      createCoreBackend: (_) async => transport,
      openCoreCollectionForProfile: (_, _, _) async {},
      ensureCoreBackupDirectory: (_) async => backupFolder,
      listCoreBackupFiles: (_) async => [listedBackup],
    );
    try {
      await runtime.openCore(const ProfileId('active'));

      await CoreCollectionFlows(runtime).restoreBackup(callerSelected);

      expect(transport.calls.map((call) => call.$2), [
        CoreServiceMethod.backendCollectionCreateBackup,
        CoreServiceMethod.backendCollectionClose,
        CoreServiceMethod.importCollectionPackage,
        CoreServiceMethod.backendCollectionGetUndoStatus,
      ]);
      expect(transport.importedPackageContents, 'verified no-media backup');
      expect(
        transport.importCollectionRequest!.mediaFolder,
        contains('anki-backup-restore'),
      );
      expect(
        transport.importCollectionRequest!.mediaFolder,
        isNot('$backupFolder/media'),
      );
      await runtime.close();
    } finally {
      await root.delete(recursive: true);
    }
  });

  test(
    'restore refuses a stale backup before creating a safety backup',
    () async {
      final root = await Directory.systemTemp.createTemp('restore-stale-test');
      final collectionPath = '${root.path}/profile/collection.anki2';
      final backupFolder = '${root.path}/profile/backups';
      await Directory(backupFolder).create(recursive: true);
      final backupFile = File('$backupFolder/backup-2025-01-01.colpkg');
      await backupFile.writeAsString('listed bytes');
      final stat = await backupFile.stat();
      final selected = (
        path: backupFile.path,
        size: stat.size,
        modified: stat.modified,
      );
      await backupFile.writeAsString('changed bytes after listing');
      final transport = _Transport()..backupCreated = true;
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => collectionPath,
        coreOwnsCollection: true,
        createCoreBackend: (_) async => transport,
        openCoreCollectionForProfile: (_, _, _) async {},
        ensureCoreBackupDirectory: (_) async => backupFolder,
        listCoreBackupFiles: (_) async => [selected],
      );
      try {
        await runtime.openCore(const ProfileId('active'));

        await expectLater(
          CoreCollectionFlows(runtime).restoreBackup(selected),
          throwsA(isA<FileSystemException>()),
        );
        expect(transport.calls, isEmpty);
        await runtime.close();
      } finally {
        await root.delete(recursive: true);
      }
    },
  );

  test('restore refuses replacement when protection backup fails', () async {
    final root = await Directory.systemTemp.createTemp('restore-protect-test');
    final collectionPath = '${root.path}/profile/collection.anki2';
    final backupFolder = '${root.path}/profile/backups';
    await Directory(backupFolder).create(recursive: true);
    final backupFile = File('$backupFolder/backup-2025-01-01.colpkg');
    await backupFile.writeAsString('verified backup');
    final stat = await backupFile.stat();
    final selected = (
      path: backupFile.path,
      size: stat.size,
      modified: stat.modified,
    );
    final transport = _Transport();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => collectionPath,
      coreOwnsCollection: true,
      createCoreBackend: (_) async => transport,
      openCoreCollectionForProfile: (_, _, _) async {},
      ensureCoreBackupDirectory: (_) async => backupFolder,
      listCoreBackupFiles: (_) async => [selected],
    );
    try {
      await runtime.openCore(const ProfileId('active'));

      await expectLater(
        CoreCollectionFlows(runtime).restoreBackup(selected),
        throwsA(isA<StateError>()),
      );
      expect(transport.calls.map((call) => call.$2), [
        CoreServiceMethod.backendCollectionCreateBackup,
      ]);
      await runtime.close();
    } finally {
      await root.delete(recursive: true);
    }
  });

  test('failed Core restore reopens the original collection', () async {
    final root = await Directory.systemTemp.createTemp('restore-error-test');
    final collectionPath = '${root.path}/profile/collection.anki2';
    final backupFolder = '${root.path}/profile/backups';
    await Directory(backupFolder).create(recursive: true);
    final backupFile = File('$backupFolder/backup-2025-01-01.colpkg');
    await backupFile.writeAsString('verified backup');
    final stat = await backupFile.stat();
    final selected = (
      path: backupFile.path,
      size: stat.size,
      modified: stat.modified,
    );
    final transport = _Transport()
      ..backupCreated = true
      ..importError = FormatException('invalid package');
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => collectionPath,
      coreOwnsCollection: true,
      createCoreBackend: (_) async => transport,
      openCoreCollectionForProfile: (_, _, _) async {},
      ensureCoreBackupDirectory: (_) async => backupFolder,
      listCoreBackupFiles: (_) async => [selected],
    );
    try {
      await runtime.openCore(const ProfileId('active'));

      await expectLater(
        CoreCollectionFlows(runtime).restoreBackup(selected),
        throwsA(isA<FormatException>()),
      );
      expect(transport.collectionOpen, isTrue);
      expect(transport.calls.map((call) => call.$2), [
        CoreServiceMethod.backendCollectionCreateBackup,
        CoreServiceMethod.backendCollectionClose,
        CoreServiceMethod.importCollectionPackage,
        CoreServiceMethod.backendCollectionGetUndoStatus,
        CoreServiceMethod.backendCollectionOpen,
      ]);
      await runtime.close();
    } finally {
      await root.delete(recursive: true);
    }
  });

  testWidgets(
    'backup restore confirmation cancels without mutating collection',
    (tester) async {
      final actions = _BackupHistoryFake();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BackupHistoryScreen(flows: actions),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('backup-2025-01-01.colpkg'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Restore backup?'), findsOneWidget);
      expect(
        find.textContaining('Restore backup-2025-01-01.colpkg from'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(actions.restoreCount, 0);
    },
  );

  testWidgets('stale backup confirmation cannot restore a replaced profile', (
    tester,
  ) async {
    final original = _BackupHistoryFake();
    final replacement = _BackupHistoryFake();
    final current = ValueNotifier(original);
    addTearDown(current.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ValueListenableBuilder(
          valueListenable: current,
          builder: (context, flows, _) => BackupHistoryScreen(flows: flows),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('backup-2025-01-01.colpkg'));
    await tester.pumpAndSettle();
    current.value = replacement;
    await tester.pumpAndSettle();

    expect(find.text('Restore backup?'), findsNothing);
    expect(original.restoreCount, 0);
    expect(replacement.restoreCount, 0);
    expect(replacement.historyReads, greaterThan(0));
  });

  testWidgets('delayed restore does not invalidate a replacement profile', (
    tester,
  ) async {
    final original = _BackupHistoryFake()..finishRestore = Completer<void>();
    var completed = false;
    final replacement = _BackupHistoryFake();
    final current = ValueNotifier(original);
    addTearDown(current.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ValueListenableBuilder(
          valueListenable: current,
          builder: (context, flows, _) => BackupHistoryScreen(flows: flows, onRestoreCompleted: () async { completed = true; }),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('backup-2025-01-01.colpkg'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore'));
    await tester.pump();
    current.value = replacement;
    await tester.pump();
    original.finishRestore!.complete();
    await tester.pumpAndSettle();

    expect(find.text('Restore backup?'), findsNothing);
    expect(original.restoreCount, 1);
    expect(completed, isFalse);
    expect(replacement.restoreCount, 0);
    expect(replacement.historyReads, greaterThan(0));
  });

  testWidgets('failed restore refreshes history and keeps its error visible', (
    tester,
  ) async {
    final actions = _BackupHistoryFake()..failRestore = true;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BackupHistoryScreen(flows: actions),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('backup-2025-01-01.colpkg'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Could not restore backup: Try again',
      ),
      findsOneWidget,
    );
    expect(find.text('backup-2025-01-02.colpkg'), findsOneWidget);
    expect(find.textContaining('corrupt package'), findsNothing);
    expect(actions.historyReads, 2);
  });

  testWidgets('backup history cannot be closed while restore is pending', (
    tester,
  ) async {
    final actions = _BackupHistoryFake();
    final restoreStarted = Completer<void>();
    final finishRestore = Completer<void>();
    var undoCount = 0;
    actions.restoreStarted = restoreStarted;
    actions.finishRestore = finishRestore;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('create deck completed'),
                    action: SnackBarAction(
                      label: 'Undo create deck',
                      onPressed: () => undoCount++,
                    ),
                  ),
                );
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => BackupHistoryScreen(flows: actions),
                  ),
                );
              },
              child: const Text('Open backups'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open backups'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('backup-2025-01-01.colpkg'));
    await tester.pumpAndSettle();
    expect(find.text('Undo create deck'), findsOneWidget);
    await tester.tap(find.text('Restore'));
    await tester.pump();
    await restoreStarted.future;
    expect(find.text('Undo create deck'), findsNothing);
    expect(undoCount, 0);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Backups'), findsOneWidget);
    expect(find.text('Open backups'), findsNothing);
    await tester.pageBack();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Backups'), findsOneWidget);

    finishRestore.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Open backups'), findsOneWidget);
  });

  test(
    'Core backup uses configured retention and waits for completion',
    () async {
      final transport = _Transport()..backupCreated = true;
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));

      expect(await CoreCollectionFlows(runtime).createBackup(), isTrue);
      final call = transport.calls.singleWhere(
        (call) => call.$2 == CoreServiceMethod.backendCollectionCreateBackup,
      );
      expect(call.$1, CoreServiceMethod.backendCollectionService);
      expect(call.$2, CoreServiceMethod.backendCollectionCreateBackup);
      final request = collection.CreateBackupRequest.fromBuffer(call.$3);
      expect(request.backupFolder, '/profile/backups');
      expect(request.force, isFalse);
      expect(request.waitForCompletion, isTrue);
      await runtime.close();
    },
  );

  test(
    'Core backup pins its profile while directory setup is pending',
    () async {
      final activeTransport = _Transport()..backupCreated = true;
      final otherTransport = _Transport();
      final activeProfile = const ProfileId('active');
      final otherProfile = const ProfileId('other');
      final directoryStarted = Completer<void>();
      final releaseDirectory = Completer<void>();
      final preparedLocations = <String>[];
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async =>
            '/${profile.value}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (profile) async =>
            profile == activeProfile ? activeTransport : otherTransport,
        openCoreCollectionForProfile: (_, _, _) async {},
        ensureCoreBackupDirectory: (location) async {
          preparedLocations.add(location);
          if (location.startsWith('/active/')) {
            directoryStarted.complete();
            await releaseDirectory.future;
          }
          return '${location.substring(0, location.lastIndexOf('/'))}/backups';
        },
      );
      await runtime.openCore(activeProfile);
      final backup = CoreCollectionFlows(runtime).createBackup(force: true);
      await directoryStarted.future;

      var selectionPersisted = false;
      final switching = runtime.switchProfile(otherProfile, () async {
        selectionPersisted = true;
      });
      await Future<void>.delayed(Duration.zero);
      expect(selectionPersisted, isFalse);

      releaseDirectory.complete();
      expect(await backup, isTrue);
      await switching;
      expect(preparedLocations, ['/active/collection.anki2']);
      final request = collection.CreateBackupRequest.fromBuffer(
        activeTransport.calls
            .singleWhere(
              (call) =>
                  call.$2 == CoreServiceMethod.backendCollectionCreateBackup,
            )
            .$3,
      );
      expect(request.backupFolder, '/active/backups');
      expect(otherTransport.calls, isEmpty);
      await runtime.close();
    },
  );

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
      final backup = await (services.deckPicker as DeckPickerExportDeckProvider)
          .exportDeck(
            const DeckPickerExportDeckRequest(
              format: DeckPickerExportFormat.collection,
              deckId: null,
              options: DeckPickerExportOptions(
                includeMedia: false,
                includeLegacy: true,
              ),
            ),
          );
      expect(backup.fileName, 'collection.colpkg');
      expect(backup.bytes, [1, 2, 3]);
      expect(transport.calls.map((call) => call.$2), [
        CoreServiceMethod.getImportAnkiPackagePresets,
        CoreServiceMethod.importAnkiPackage,
        CoreServiceMethod.exportCollectionPackage,
        CoreServiceMethod.backendCollectionGetUndoStatus,
        CoreServiceMethod.backendCollectionOpen,
        CoreServiceMethod.backendCollectionGetUndoStatus,
      ]);
      await runtime.close();
    },
  );

  test('Core package import requires an import handler', () async {
    final runtime = _runtime(_Transport());
    await runtime.openCore(const ProfileId('active'));

    final withoutHandler = CollectionDeckPickerRepository(runtime);
    expect(withoutHandler.canImportPackages, isFalse);

    final withHandler = CollectionDeckPickerRepository(
      runtime,
      importFileHandler: (file, {onProgress}) async => file.name,
    );
    expect(withHandler.canImportPackages, isTrue);
    await runtime.close();
  });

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
      expect(request.options.withScheduling, isFalse);
    },
  );

  test('explicit APKG scheduling choice is forwarded to Core', () async {
    final transport = _Transport();
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    addTearDown(runtime.close);

    await CoreCollectionFlows(runtime).importFile(
      ImportFile.fromBytes(
        name: 'reviewed.apkg',
        bytes: [1, 2, 3],
        withCoreApkgScheduling: true,
      ),
    );

    final request = io.ImportAnkiPackageRequest.fromBuffer(
      transport.calls.last.$3,
    );
    expect(request.options.withScheduling, isTrue);
  });

  test('switch during Core APKG staging cancels before every RPC', () async {
    const originalProfile = ProfileId('original');
    const nextProfile = ProfileId('next');
    final original = _Transport();
    final next = _Transport();
    final runtime = CollectionRuntime(
      locationForProfile: (profile) async => '/${profile.value}/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (profile) async =>
          profile == originalProfile ? original : next,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    addTearDown(runtime.close);
    await runtime.openCore(originalProfile);

    final temporary = await Directory.systemTemp.createTemp('anki-import-test-');
    addTearDown(() => temporary.delete(recursive: true));
    final streamStarted = Completer<void>();
    final release = Completer<void>();
    final file = ImportFile.fromByteStream(
      name: 'switch.apkg',
      size: 2,
      byteStream: (() async* {
        yield Uint8List.fromList([1]);
        streamStarted.complete();
        await release.future;
        yield Uint8List.fromList([2]);
      })(),
    );
    final pending = IOOverrides.runZoned(
      () => CoreCollectionFlows(runtime).importFile(file),
      getSystemTempDirectory: () => temporary,
    );
    final rejected = expectLater(
      pending,
      throwsA(isA<StateError>().having(
        (error) => error.message, 'reason', contains('active collection changed'),
      )),
    );

    await streamStarted.future;
    try {
      expect(await temporary.list().toList(), hasLength(1));
      await runtime.switchProfile(nextProfile, () async {});
      await runtime.openCore(nextProfile);
    } finally {
      release.complete();
    }
    await rejected;
    expect(original.calls, isEmpty);
    expect(next.calls, isEmpty);
    expect(await temporary.list().toList(), isEmpty);
  });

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

  test('exports a full collection package with the selected media and legacy options', () async {
    final transport = _Transport();
    final exportStarted = Completer<void>();
    final releaseExport = Completer<void>();
    transport.collectionExportStarted = exportStarted;
    transport.releaseCollectionExport = releaseExport;
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    final flows = CoreCollectionFlows(runtime);

    final export = flows.exportCollectionPackage(
      includeMedia: false,
      legacy: true,
    );
    await exportStarted.future;
    final flush = runtime.flushPendingWrites();
    final concurrentStatus = flows.mediaSyncStatus();
    final queuedDeckTree = flows.deckTree(now: DateTime.utc(2026));
    await Future<void>.delayed(Duration.zero);
    expect(transport.calls.map((call) => (call.$1, call.$2)), [
      (
        CoreServiceMethod.backendImportExportService,
        CoreServiceMethod.exportCollectionPackage,
      ),
    ]);
    releaseExport.complete();
    final exported = await export;
    await flush;
    await concurrentStatus;
    await queuedDeckTree;
    final serviceCalls = transport.calls
        .map((call) => (call.$1, call.$2))
        .toList();

    expect(exported, [1, 2, 3]);
    final call = transport.calls.first;
    expect(
      (call.$1, call.$2),
      (
        CoreServiceMethod.backendImportExportService,
        CoreServiceMethod.exportCollectionPackage,
      ),
    );
    final decoded = io.ExportCollectionPackageRequest.fromBuffer(call.$3);
    expect(decoded.outPath, isNotEmpty);
    expect(decoded.includeMedia, isFalse);
    expect(decoded.legacy, isTrue);
    expect(serviceCalls.take(3), [
      (
        CoreServiceMethod.backendImportExportService,
        CoreServiceMethod.exportCollectionPackage,
      ),
      (
        CoreServiceMethod.backendCollectionService,
        CoreServiceMethod.backendCollectionGetUndoStatus,
      ),
      (
        CoreServiceMethod.backendCollectionService,
        CoreServiceMethod.backendCollectionOpen,
      ),
    ]);
    expect(serviceCalls.skip(3).toSet(), {
      (CoreServiceMethod.backendSyncService, CoreServiceMethod.mediaSyncStatus),
      (CoreServiceMethod.backendDecksService, CoreServiceMethod.deckTree),
    });
    expect(transport.collectionOpen, isTrue);
    expect(
      serviceCalls.indexOf((
            CoreServiceMethod.backendCollectionService,
            CoreServiceMethod.backendCollectionOpen,
          )) <
          serviceCalls.indexOf((
            CoreServiceMethod.backendDecksService,
            CoreServiceMethod.deckTree,
          )),
      isTrue,
    );
    expect(transport.dbFlushCount, 1);
  });

  test('exclusive export drains a status request admitted before it', () async {
    final transport = _Transport();
    final statusStarted = Completer<void>();
    final releaseStatus = Completer<void>();
    final exportStarted = Completer<void>();
    final releaseExport = Completer<void>();
    transport.mediaStatusStarted = statusStarted;
    transport.releaseMediaStatus = releaseStatus;
    transport.collectionExportStarted = exportStarted;
    transport.releaseCollectionExport = releaseExport;
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    final flows = CoreCollectionFlows(runtime);

    final status = flows.mediaSyncStatus();
    await statusStarted.future;
    final export = flows.exportCollectionPackage(
      includeMedia: true,
      legacy: false,
    );
    await Future<void>.delayed(Duration.zero);
    expect(exportStarted.isCompleted, isFalse);
    releaseStatus.complete();
    await status;
    await exportStarted.future;
    releaseExport.complete();
    await export;
  });

  test(
    'abort remains available while export waits behind a running sync',
    () async {
      final transport = _Transport();
      final syncStarted = Completer<void>();
      final releaseSync = Completer<void>();
      final exportStarted = Completer<void>();
      final releaseExport = Completer<void>();
      transport.syncCollectionStarted = syncStarted;
      transport.releaseSyncCollection = releaseSync;
      transport.collectionExportStarted = exportStarted;
      transport.releaseCollectionExport = releaseExport;
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));

      final syncCall = runtime.runCoreServiceMethod(
        CoreServiceMethod.backendSyncService,
        CoreServiceMethod.syncCollection,
        generic.Empty().writeToBuffer(),
        operationKey: 'collectionSync',
      );
      await syncStarted.future;
      final export = CoreCollectionFlows(runtime)
          .exportCollectionPackage(includeMedia: true, legacy: false);
      await runtime.runCoreServiceMethod(
        CoreServiceMethod.backendSyncService,
        CoreServiceMethod.abortSync,
        generic.Empty().writeToBuffer(),
        allowConcurrent: true,
        waitForOperationKey: 'collectionSync',
      );
      await syncCall;
      await exportStarted.future;
      releaseExport.complete();
      await export;
    },
  );

  test(
    'aborted sync conflict does not trigger a full collection overwrite',
    () async {
      final transport = _Transport()
        ..syncCollectionRequired =
            sync.SyncCollectionResponse_ChangesRequired.FULL_UPLOAD;
      final syncStarted = Completer<void>();
      final releaseSync = Completer<void>();
      transport.syncCollectionStarted = syncStarted;
      transport.releaseSyncCollection = releaseSync;
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final flows = CoreCollectionFlows(runtime);

      final syncing = flows.syncCollection(
        sync.SyncAuth(endpoint: 'https://sync.example/', hkey: 'session-key'),
      );
      await syncStarted.future;
      await flows.abortSync();
      final response = await syncing;

      expect(
        response.required,
        sync.SyncCollectionResponse_ChangesRequired.FULL_UPLOAD,
      );
      expect(
        transport.calls.where(
          (call) =>
              call.$1 == CoreServiceMethod.backendSyncService &&
              call.$2 == CoreServiceMethod.fullUploadOrDownload,
        ),
        isEmpty,
      );
      expect(transport.collectionOpen, isTrue);
      await runtime.close();
    },
  );

  test('Core flush scheduled before close remains admitted', () async {
    final transport = _Transport();
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));

    final flush = runtime.flushPendingWrites();
    final close = runtime.close();
    await Future.wait([flush, close]);

    expect(transport.dbFlushCount, 1);
    expect(runtime.coreBackend, isNull);
  });

  test('abort remains responsive after export with a queued sync', () async {
    final transport = _Transport();
    final exportStarted = Completer<void>();
    final releaseExport = Completer<void>();
    final syncStarted = Completer<void>();
    final releaseSync = Completer<void>();
    final abortStarted = Completer<void>();
    final readStarted = Completer<void>();
    final releaseRead = Completer<void>();
    final syncDispatchReached = Completer<void>();
    final releaseSyncDispatch = Completer<void>();
    transport.collectionExportStarted = exportStarted;
    transport.releaseCollectionExport = releaseExport;
    transport.syncCollectionStarted = syncStarted;
    transport.releaseSyncCollection = releaseSync;
    transport.abortSyncStarted = abortStarted;
    transport.deckTreeStarted = readStarted;
    transport.releaseDeckTree = releaseRead;
    transport.syncDispatchReached = syncDispatchReached;
    transport.releaseSyncDispatch = releaseSyncDispatch;
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    final flows = CoreCollectionFlows(runtime);

    final export = flows.exportCollectionPackage(
      includeMedia: true,
      legacy: false,
    );
    await exportStarted.future;
    final read = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendDecksService,
      CoreServiceMethod.deckTree,
      generic.Empty().writeToBuffer(),
    );
    final sync = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.syncCollection,
      generic.Empty().writeToBuffer(),
      operationKey: 'collectionSync',
    );
    final abort = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.abortSync,
      generic.Empty().writeToBuffer(),
      allowConcurrent: true,
      waitForOperationKey: 'collectionSync',
    );
    releaseExport.complete();
    await export;
    await readStarted.future;
    expect(abortStarted.isCompleted, isFalse);
    releaseRead.complete();
    await read;
    await syncDispatchReached.future;
    expect(abortStarted.isCompleted, isFalse);
    releaseSyncDispatch.complete();
    await syncStarted.future;

    var abortReachedCoreBeforeSyncFinished = false;
    try {
      await abortStarted.future.timeout(const Duration(seconds: 2));
      abortReachedCoreBeforeSyncFinished = true;
    } finally {
      if (!releaseSync.isCompleted) releaseSync.complete();
    }
    await Future.wait([sync, abort]);
    expect(abortReachedCoreBeforeSyncFinished, isTrue);
  });

  test('admitted abort can drain a sync before close', () async {
    final transport = _Transport();
    final exportStarted = Completer<void>();
    final releaseExport = Completer<void>();
    final syncStarted = Completer<void>();
    final releaseSync = Completer<void>();
    final abortStarted = Completer<void>();
    transport.collectionExportStarted = exportStarted;
    transport.releaseCollectionExport = releaseExport;
    transport.syncCollectionStarted = syncStarted;
    transport.releaseSyncCollection = releaseSync;
    transport.abortSyncStarted = abortStarted;
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    final flows = CoreCollectionFlows(runtime);

    final export = flows.exportCollectionPackage(
      includeMedia: true,
      legacy: false,
    );
    await exportStarted.future;
    final sync = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.syncCollection,
      generic.Empty().writeToBuffer(),
      operationKey: 'collectionSync',
    );
    final abort = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.abortSync,
      generic.Empty().writeToBuffer(),
      allowConcurrent: true,
      waitForOperationKey: 'collectionSync',
    );
    final close = runtime.close();
    releaseExport.complete();
    await export;
    await syncStarted.future;

    var abortReachedCore = false;
    try {
      await abortStarted.future.timeout(const Duration(seconds: 2));
      abortReachedCore = true;
    } finally {
      if (!releaseSync.isCompleted) releaseSync.complete();
    }
    await Future.wait([sync, abort, close]);
    expect(abortReachedCore, isTrue);
  });

  test('abort retries until Core registers the running sync', () async {
    final transport = _Transport();
    final exportStarted = Completer<void>();
    final releaseExport = Completer<void>();
    final syncStarted = Completer<void>();
    final releaseSync = Completer<void>();
    final syncRegistrationStarted = Completer<void>();
    final releaseSyncRegistration = Completer<void>();
    final abortStarted = Completer<void>();
    transport.collectionExportStarted = exportStarted;
    transport.releaseCollectionExport = releaseExport;
    transport.syncCollectionStarted = syncStarted;
    transport.releaseSyncCollection = releaseSync;
    transport.syncRegistrationStarted = syncRegistrationStarted;
    transport.releaseSyncRegistration = releaseSyncRegistration;
    transport.abortSyncStarted = abortStarted;
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));

    final export = CoreCollectionFlows(runtime)
        .exportCollectionPackage(includeMedia: true, legacy: false);
    await exportStarted.future;
    final sync = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.syncCollection,
      generic.Empty().writeToBuffer(),
      operationKey: 'collectionSync',
    );
    var syncFinished = false;
    unawaited(sync.then((_) => syncFinished = true));
    final abort = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.abortSync,
      generic.Empty().writeToBuffer(),
      allowConcurrent: true,
      waitForOperationKey: 'collectionSync',
      repeatWhileOperationActive: true,
    );

    releaseExport.complete();
    await export;
    await syncRegistrationStarted.future;
    await abortStarted.future.timeout(const Duration(seconds: 2));
    expect(syncFinished, isFalse);
    expect(releaseSync.isCompleted, isFalse);

    releaseSyncRegistration.complete();
    await Future.wait([sync, abort]);
    expect(transport.abortSyncCallCount, greaterThan(1));
  });

  test('next same-key sync waits for an in-flight abort RPC', () async {
    final transport = _Transport();
    final firstSyncStarted = Completer<void>();
    final releaseFirstSync = Completer<void>();
    final secondSyncStarted = Completer<void>();
    final abortDispatchStarted = Completer<void>();
    final releaseAbortDispatch = Completer<void>();
    transport.syncCollectionStarted = firstSyncStarted;
    transport.releaseSyncCollection = releaseFirstSync;
    transport.secondSyncCollectionStarted = secondSyncStarted;
    transport.abortSyncDispatchStarted = abortDispatchStarted;
    transport.releaseAbortSyncDispatch = releaseAbortDispatch;
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));

    final firstSync = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.syncCollection,
      generic.Empty().writeToBuffer(),
      operationKey: 'collectionSync',
    );
    await firstSyncStarted.future;
    final abort = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.abortSync,
      generic.Empty().writeToBuffer(),
      allowConcurrent: true,
      waitForOperationKey: 'collectionSync',
      repeatWhileOperationActive: true,
    );
    await abortDispatchStarted.future;

    releaseFirstSync.complete();
    await firstSync;
    final secondSync = runtime.runCoreServiceMethod(
      CoreServiceMethod.backendSyncService,
      CoreServiceMethod.syncCollection,
      generic.Empty().writeToBuffer(),
      operationKey: 'collectionSync',
    );
    await Future<void>.delayed(Duration.zero);
    expect(secondSyncStarted.isCompleted, isFalse);

    releaseAbortDispatch.complete();
    await abort;
    await secondSyncStarted.future;
    await secondSync;
  });

  test(
    'media status is one poll and media abort retries registration',
    () async {
      final transport = _Transport();
      final mediaSyncStarted = Completer<void>();
      final releaseMediaSync = Completer<void>();
      final mediaRegistrationStarted = Completer<void>();
      final releaseMediaRegistration = Completer<void>();
      final abortMediaStarted = Completer<void>();
      transport.mediaSyncStarted = mediaSyncStarted;
      transport.releaseMediaSync = releaseMediaSync;
      transport.mediaRegistrationStarted = mediaRegistrationStarted;
      transport.releaseMediaRegistration = releaseMediaRegistration;
      transport.abortMediaSyncStarted = abortMediaStarted;
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final flows = CoreCollectionFlows(runtime);

      final mediaSync = flows.syncMedia(
        sync.SyncAuth(endpoint: 'https://sync.example/', hkey: 'key'),
      );
      await mediaRegistrationStarted.future;
      final status = await flows.mediaSyncStatus();
      expect(status.active, isTrue);
      expect(transport.mediaSyncStatusCallCount, 1);

      final abort = flows.abortMediaSync();
      await abortMediaStarted.future.timeout(const Duration(seconds: 2));
      expect(releaseMediaSync.isCompleted, isFalse);
      releaseMediaRegistration.complete();
      await Future.wait([mediaSync, abort]);
      expect(transport.abortMediaSyncCallCount, greaterThan(1));
    },
  );

  test(
    'reopens Core collection when collection package export fails',
    () async {
      final transport = _Transport()
        ..collectionExportError = StateError(
          'export failed after Core closed it',
        );
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));
      final flows = CoreCollectionFlows(runtime);

      await expectLater(
        flows.exportCollectionPackage(includeMedia: true, legacy: false),
        throwsA(isA<StateError>()),
      );

      expect(transport.collectionOpen, isTrue);
      await flows.deckTree(now: DateTime.utc(2026));
    },
  );

  test(
    'failed collection reopen makes the profile eligible for recovery',
    () async {
      final firstTransport = _Transport()..failNextCollectionOpen = true;
      final recoveredTransport = _Transport();
      var backendCount = 0;
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'unused',
        coreOwnsCollection: true,
        createCoreBackend: (_) async =>
            backendCount++ == 0 ? firstTransport : recoveredTransport,
        openCoreCollectionForProfile: (_, backend, path) =>
            backend.openCollection(
              collectionPath: path,
              mediaFolderPath: 'media',
              mediaDbPath: 'media.db',
            ),
      );
      await runtime.openCore(const ProfileId('active'));
      addTearDown(runtime.close);
      final flows = CoreCollectionFlows(runtime);

      await expectLater(
        flows.exportCollectionPackage(includeMedia: true, legacy: false),
        throwsA(isA<StateError>()),
      );
      expect(runtime.isInitialized, isFalse);
      await expectLater(
        flows.deckTree(now: DateTime.utc(2026)),
        throwsA(isA<StateError>()),
      );

      await runtime.openCore(const ProfileId('active'));
      expect(runtime.isInitialized, isTrue);
      expect(runtime.coreBackend, same(recoveredTransport));
      await flows.deckTree(now: DateTime.utc(2026));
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
        configure: (metadata, {required refreshPreview}) async {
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
      expect(metadataRequest.hasDelimiter(), isFalse);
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
      configure: (_, {required refreshPreview}) async => null,
    );

    expect(result, isNull);
    expect(transport.calls.map((call) => call.$2), [
      CoreServiceMethod.getCsvMetadata,
    ]);
  });

  test('TSV preview requests tab-delimited metadata', () async {
    final transport = _Transport();
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    await CoreCollectionFlows(runtime).importCsv(
      ImportFile.fromBytes(name: 'notes.tsv', bytes: [1]),
      configure: (_, {required refreshPreview}) async => null,
    );
    final request = io.CsvMetadataRequest.fromBuffer(transport.calls.single.$3);
    expect(request.hasDelimiter(), isTrue);
    expect(request.delimiter, io.CsvMetadata_Delimiter.TAB);
  });

  test('delimiter changes refresh the preview through Core', () async {
    final transport = _Transport();
    final runtime = _runtime(transport);
    await runtime.openCore(const ProfileId('active'));
    await CoreCollectionFlows(runtime).importCsv(
      ImportFile.fromBytes(name: 'notes.csv', bytes: [1]),
      configure: (_, {required refreshPreview}) async {
        await refreshPreview(io.CsvMetadata_Delimiter.SEMICOLON);
        return null;
      },
    );

    expect(transport.calls.map((call) => call.$2), [
      CoreServiceMethod.getCsvMetadata,
      CoreServiceMethod.getCsvMetadata,
    ]);
    expect(
      io.CsvMetadataRequest.fromBuffer(transport.calls.last.$3).delimiter,
      io.CsvMetadata_Delimiter.SEMICOLON,
    );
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
        configure: (_, {required refreshPreview}) {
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
        configure: (metadata, {required refreshPreview}) async {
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
    final auth = sync.SyncAuth(
      endpoint: 'https://sync.example/',
      hkey: 'session-key',
    );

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
      final call = transport.calls.singleWhere(
        (call) =>
            call.$1 == CoreServiceMethod.backendImportExportService &&
            call.$2 == 0,
      );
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
    'reopens the active collection after a failed package replacement',
    () async {
      final importError = StateError('package import failed');
      final transport = _Transport()..importError = importError;
      final runtime = _runtime(transport);
      await runtime.openCore(const ProfileId('active'));

      await expectLater(
        CoreCollectionFlows(
          runtime,
        ).importFile(ImportFile.fromBytes(name: 'replace.colpkg', bytes: [1])),
        throwsA(same(importError)),
      );
      expect(transport.collectionOpen, isTrue);
      transport.importError = null;
      await CoreCollectionFlows(runtime)
          .importFile(ImportFile.fromBytes(name: 'replace.colpkg', bytes: [1]));
      expect(transport.collectionOpen, isTrue);
      await runtime.close();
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
        activeTransport.calls
            .singleWhere((call) => call.$1 == 39 && call.$2 == 0)
            .$3,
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

      await expectLater(
        flows.login(username: 'user', password: 'secret'),
        throwsFormatException,
      );
      await expectLater(
        flows.login(
          username: 'user',
          password: 'secret',
          endpoint: 'https://sync.ankiweb.net',
        ),
        throwsFormatException,
      );
      await expectLater(
        flows.syncMedia(sync.SyncAuth()),
        throwsFormatException,
      );
      await expectLater(flows.status(sync.SyncAuth()), throwsFormatException);
      await expectLater(
        flows.syncCollection(sync.SyncAuth()),
        throwsFormatException,
      );
      await expectLater(
        flows.fullUploadOrDownload(sync.SyncAuth(), upload: true),
        throwsFormatException,
      );
      expect(transport.calls, isEmpty);
      final auth = await flows.login(
        endpoint: 'https://sync.example/',
        username: 'user',
        password: 'secret',
      );
      expect(auth.hkey, 'session-key');
      final status = await flows.status(auth);
      expect(status.required, sync.SyncStatusResponse_Required.NORMAL_SYNC);
      expect(auth.endpoint, 'https://sync.example/');
      final response = await flows.syncCollection(auth);
      expect(
        response.required,
        sync.SyncCollectionResponse_ChangesRequired.NO_CHANGES,
      );
      expect(auth.endpoint, 'https://sync.example/');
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
      expect(full.auth.endpoint, startsWith('http://127.0.0.1:'));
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

final class _BackupHistoryFake implements BackupHistoryActions {
  @override
  bool get isBrowserLocal => false;
  final entry = (
    path: '/backups/backup-2025-01-01.colpkg',
    size: 128,
    modified: DateTime.utc(2025, 1, 1),
  );
  final safetyEntry = (
    path: '/backups/backup-2025-01-02.colpkg',
    size: 256,
    modified: DateTime.utc(2025, 1, 2),
  );
  var restoreCount = 0;
  var historyReads = 0;
  var failRestore = false;
  Completer<void>? restoreStarted;
  Completer<void>? finishRestore;

  @override
  Future<bool> createBackup({bool force = false}) async => true;

  @override
  Future<List<CoreBackupHistoryEntry>> listBackupHistory() async {
    historyReads++;
    return [entry, if (restoreCount > 0 && failRestore) safetyEntry];
  }

  @override
  Future<void> restoreBackup(CoreBackupHistoryEntry selectedBackup) async {
    restoreCount++;
    restoreStarted?.complete();
    await finishRestore?.future;
    if (failRestore) throw StateError('corrupt package');
  }
}

CollectionRuntime _runtime(_Transport transport) => CollectionRuntime(
  locationForProfile: (_) async => 'unused',
  coreOwnsCollection: true,
  createCoreBackend: (_) async => transport,
  openCoreCollectionForProfile: (_, _, _) async {},
  ensureCoreBackupDirectory: (_) async => '/profile/backups',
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

final class _Transport
    implements CoreBackendTransport, CoreBackendTransportWithStartAck {
  bool backupCreated = false;
  Future<void> Function()? duringBackup;
  String? importedPackageContents;
  io.ImportCollectionPackageRequest? importCollectionRequest;
  final calls = <(int, int, Uint8List)>[];
  final concurrency = <bool>[];
  Object? importError;
  Object? collectionExportError;
  bool failNextCollectionOpen = false;
  int dbFlushCount = 0;
  Completer<void>? collectionExportStarted;
  Completer<void>? releaseCollectionExport;
  Completer<void>? mediaStatusStarted;
  Completer<void>? releaseMediaStatus;
  Completer<void>? syncCollectionStarted;
  Completer<void>? releaseSyncCollection;
  Completer<void>? abortSyncStarted;
  Completer<void>? deckTreeStarted;
  Completer<void>? releaseDeckTree;
  Completer<void>? syncDispatchReached;
  Completer<void>? releaseSyncDispatch;
  Completer<void>? syncRegistrationStarted;
  Completer<void>? releaseSyncRegistration;
  Completer<void>? secondSyncCollectionStarted;
  Completer<void>? abortSyncDispatchStarted;
  Completer<void>? releaseAbortSyncDispatch;
  Completer<void>? mediaSyncStarted;
  Completer<void>? releaseMediaSync;
  Completer<void>? mediaRegistrationStarted;
  Completer<void>? releaseMediaRegistration;
  Completer<void>? abortMediaSyncStarted;
  bool mediaSyncRunning = false;
  bool mediaAbortHandleRegistered = false;
  int mediaSyncStatusCallCount = 0;
  int abortMediaSyncCallCount = 0;
  bool syncCollectionRunning = false;
  bool syncAbortHandleRegistered = false;
  int abortSyncCallCount = 0;
  int syncCollectionCallCount = 0;
  sync.SyncCollectionResponse_ChangesRequired syncCollectionRequired =
      sync.SyncCollectionResponse_ChangesRequired.NO_CHANGES;
  bool collectionOpen = true;

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {
    collectionOpen = true;
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) async {
    if (!collectionOpen) throw StateError('Core collection is closed.');
    dbFlushCount++;
    return Uint8List(0);
  }

  @override
  Future<Uint8List> runServiceMethodWithStartAck(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    required void Function() onStarted,
    bool allowConcurrent = false,
  }) async {
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.abortSync &&
        releaseAbortSyncDispatch != null) {
      if (abortSyncDispatchStarted?.isCompleted == false) {
        abortSyncDispatchStarted!.complete();
      }
      await releaseAbortSyncDispatch!.future;
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.syncCollection &&
        releaseSyncDispatch != null) {
      syncDispatchReached?.complete();
      await releaseSyncDispatch!.future;
    }
    onStarted();
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.syncCollection &&
        releaseSyncRegistration != null) {
      syncCollectionRunning = true;
      syncCollectionStarted?.complete();
      syncRegistrationStarted?.complete();
      await releaseSyncRegistration!.future;
      syncAbortHandleRegistered = true;
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.syncMedia &&
        releaseMediaRegistration != null) {
      mediaSyncRunning = true;
      mediaSyncStarted?.complete();
      mediaRegistrationStarted?.complete();
      await releaseMediaRegistration!.future;
      mediaAbortHandleRegistered = true;
    }
    return runServiceMethod(
      serviceId,
      methodId,
      protobufRequest,
      allowConcurrent: allowConcurrent,
    );
  }

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    calls.add((serviceId, methodId, Uint8List.fromList(protobufRequest)));
    concurrency.add(allowConcurrent);
    if (serviceId == CoreServiceMethod.backendCollectionService &&
        methodId == CoreServiceMethod.backendCollectionOpen) {
      collection.OpenCollectionRequest.fromBuffer(protobufRequest);
      if (failNextCollectionOpen) {
        failNextCollectionOpen = false;
        throw StateError('reopen failed');
      }
      collectionOpen = true;
      return generic.Empty().writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendCollectionService &&
        methodId == CoreServiceMethod.backendCollectionClose) {
      collectionOpen = false;
      return generic.Empty().writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendCollectionService &&
        methodId == CoreServiceMethod.backendCollectionGetUndoStatus) {
      if (!collectionOpen) throw StateError('Core collection is closed.');
      return generic.Empty().writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendCollectionService &&
        methodId == CoreServiceMethod.backendCollectionCreateBackup) {
      final request = collection.CreateBackupRequest.fromBuffer(
        protobufRequest,
      );
      if (!request.waitForCompletion) {
        throw StateError('backup must complete before returning');
      }
      await duringBackup?.call();
      return generic.Bool(val: backupCreated).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendImportExportService &&
        methodId == 0) {
      final request = io.ImportCollectionPackageRequest.fromBuffer(
        protobufRequest,
      );
      importCollectionRequest = request;
      importedPackageContents = await File(request.backupPath).readAsString();
      final error = importError;
      if (error != null) throw error;
      collectionOpen = true;
      return generic.Empty().writeToBuffer();
    }
    if (!collectionOpen) throw StateError('Core collection is closed.');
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
      mediaSyncStatusCallCount++;
      mediaStatusStarted?.complete();
      await releaseMediaStatus?.future;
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
      return sync.SyncAuth(
        endpoint: sync.SyncLoginRequest.fromBuffer(calls.last.$3).endpoint,
        hkey: 'session-key',
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.syncStatus) {
      return sync.SyncStatusResponse(
        required: sync.SyncStatusResponse_Required.NORMAL_SYNC,
        newEndpoint: 'https://sync.example/',
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.syncCollection) {
      syncCollectionCallCount++;
      syncCollectionRunning = true;
      if (releaseSyncRegistration == null) syncAbortHandleRegistered = true;
      if (syncCollectionStarted?.isCompleted == false) {
        syncCollectionStarted!.complete();
      }
      if (syncCollectionCallCount == 2) {
        secondSyncCollectionStarted?.complete();
      }
      await releaseSyncCollection?.future;
      syncCollectionRunning = false;
      return sync.SyncCollectionResponse(
        required: syncCollectionRequired,
        newEndpoint: 'https://sync.example/',
        serverMediaUsn: 23,
      ).writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.fullUploadOrDownload &&
        releaseSyncCollection != null) {
      syncCollectionRunning = true;
      syncAbortHandleRegistered = true;
      syncCollectionStarted?.complete();
      await releaseSyncCollection!.future;
      syncCollectionRunning = false;
      return generic.Empty().writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.abortSync) {
      abortSyncCallCount++;
      if (syncCollectionRunning && abortSyncStarted?.isCompleted == false) {
        abortSyncStarted!.complete();
      }
      final gate = releaseSyncCollection;
      if (syncCollectionRunning &&
          syncAbortHandleRegistered &&
          gate != null &&
          !gate.isCompleted) {
        gate.complete();
      }
      return generic.Empty().writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.syncMedia) {
      mediaSyncRunning = true;
      if (releaseMediaRegistration == null) mediaAbortHandleRegistered = true;
      if (mediaSyncStarted?.isCompleted == false) mediaSyncStarted!.complete();
      await releaseMediaSync?.future;
      mediaSyncRunning = false;
      return generic.Empty().writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendSyncService &&
        methodId == CoreServiceMethod.abortMediaSync) {
      abortMediaSyncCallCount++;
      if (mediaSyncRunning && abortMediaSyncStarted?.isCompleted == false) {
        abortMediaSyncStarted!.complete();
      }
      final gate = releaseMediaSync;
      if (mediaSyncRunning &&
          mediaAbortHandleRegistered &&
          gate != null &&
          !gate.isCompleted) {
        gate.complete();
      }
      return generic.Empty().writeToBuffer();
    }
    if (serviceId == CoreServiceMethod.backendDecksService &&
        methodId == CoreServiceMethod.deckTree) {
      deckTreeStarted?.complete();
      await releaseDeckTree?.future;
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
        methodId == CoreServiceMethod.exportCollectionPackage) {
      final request = io.ExportCollectionPackageRequest.fromBuffer(
        protobufRequest,
      );
      collectionOpen = false;
      collectionExportStarted?.complete();
      await releaseCollectionExport?.future;
      await File(request.outPath).writeAsBytes([1, 2, 3]);
      final error = collectionExportError;
      if (error != null) throw error;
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
  Future<void> closeCollection() async {
    if (!collectionOpen) {
      throw StateError('Core collection is not open.');
    }
    collectionOpen = false;
  }

  @override
  Future<void> close() async {
    collectionOpen = false;
  }
}
