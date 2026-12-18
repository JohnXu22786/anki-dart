/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/backup_history_screen.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/collection_runtime_platform_native.dart' as native;
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/global_preferences_screen.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/study_preferences.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show EnginePhase;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

/// Uses the production native directory listing against an isolated temporary
/// collection. The sentinel has a Core backup filename but is deliberately
/// not a valid package: this test exercises listing only and never restores it.
final class _NativeHistory implements BackupHistoryActions {
  _NativeHistory(this.collectionLocation);

  final String collectionLocation;
  final _requests = <Completer<List<CoreBackupHistoryEntry>>>[];

  @override
  bool get isBrowserLocal => false;

  @override
  Future<List<CoreBackupHistoryEntry>> listBackupHistory() {
    final request = Completer<List<CoreBackupHistoryEntry>>();
    _requests.add(request);
    return request.future;
  }

  Future<void> completeRead(WidgetTester tester, {bool fail = false}) async {
    expect(_requests, hasLength(1));
    final request = _requests.removeAt(0);
    if (fail) {
      request.completeError(
        const FileSystemException('temporary listing failure'),
      );
    } else {
      final result = await tester.runAsync(
        () => native.listCoreBackupFiles(collectionLocation).timeout(
          const Duration(seconds: 10),
        ),
      );
      expect(result, isNotNull);
      request.complete(result!);
    }
    await tester.pump();
    await _settle(tester);
  }

  @override
  Future<bool> createBackup({bool force = false}) =>
      throw UnsupportedError('Backup creation is outside this listing test.');

  @override
  Future<void> restoreBackup(CoreBackupHistoryEntry selectedBackup) =>
      throw UnsupportedError('Restoration is outside this listing test.');
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle(
    const Duration(milliseconds: 100),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 5),
  );
}

void main() {
  setUp(() {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
  });
  testWidgets(
    'settings entry lists persistent native files after reopening and keeps profiles separate',
    (tester) async {
      final root = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('backup-screen-'),
      ))!;
      addTearDown(() => root.delete(recursive: true));
      final firstLocation = path.join(root.path, 'a', 'collection.anki2');
      final secondLocation = path.join(root.path, 'b', 'collection.anki2');
      final firstProfile = _NativeHistory(firstLocation);
      final secondProfile = _NativeHistory(secondLocation);
      final backup = File(
        path.join(
          path.dirname(firstLocation),
          'backups',
          'backup-2026-01-02-03.04.05.colpkg',
        ),
      );
      await tester.runAsync(() async {
        await backup.create(recursive: true);
        await backup.writeAsBytes([0x58], flush: true);
      });

      final runtime = CollectionRuntime(
        locationForProfile: (_) async =>
            path.join(root.path, 'settings.anki2'),
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (_) => sqlite3.openInMemory(),
        ),
      );
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      addTearDown(runtime.close);

      Future<void> openPreferences(_NativeHistory flows) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            home: GlobalPreferencesScreen(
              studyPreferences: StudyPreferences(runtime),
              backupFlows: flows,
            ),
          ),
        );
        await _settle(tester);
        final entry = find.byKey(const ValueKey('backup-history-entry'));
        await tester.ensureVisible(entry);
        await tester.tap(entry);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await flows.completeRead(tester);
      }

      await openPreferences(firstProfile);
      expect(find.text('backup-2026-01-02-03.04.05.colpkg'), findsOneWidget);
      expect(await tester.runAsync(backup.exists), isTrue);

      await tester.pageBack();
      await _settle(tester);
      await openPreferences(firstProfile);
      expect(find.text('backup-2026-01-02-03.04.05.colpkg'), findsOneWidget);
      expect(find.text(AppLocalizationsEn().backupHistoryEmpty), findsNothing);

      await tester.pageBack();
      await _settle(tester);
      await openPreferences(secondProfile);
      expect(find.text(AppLocalizationsEn().backupHistoryEmpty), findsOneWidget);
      expect(find.text('backup-2026-01-02-03.04.05.colpkg'), findsNothing);
    },
  );

  testWidgets('history listing failure has an actionable retry', (tester) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('backup-retry-'),
    ))!;
    addTearDown(() => root.delete(recursive: true));
    final history = _NativeHistory(path.join(root.path, 'collection.anki2'));
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: BackupHistoryScreen(flows: history),
      ),
    );
    await history.completeRead(tester, fail: true);
    expect(find.byKey(const ValueKey('backup-history-retry')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('backup-history-retry')));
    await tester.pump();
    await history.completeRead(tester);
    expect(find.text(AppLocalizationsEn().backupHistoryEmpty), findsOneWidget);
    expect(find.byKey(const ValueKey('backup-history-retry')), findsNothing);
  });
}
