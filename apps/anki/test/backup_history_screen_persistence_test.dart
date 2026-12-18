/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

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
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

/// Uses the production native directory listing against an isolated temporary
/// collection. The sentinel has a Core backup filename but is deliberately
/// not a valid package: this test exercises listing only and never restores it.
final class _NativeHistory implements BackupHistoryActions {
  _NativeHistory(this.collectionLocation);

  final String collectionLocation;
  bool failNextRead = false;

  @override
  bool get isBrowserLocal => false;

  @override
  Future<List<CoreBackupHistoryEntry>> listBackupHistory() async {
    if (failNextRead) {
      failNextRead = false;
      throw const FileSystemException('temporary listing failure');
    }
    return native.listCoreBackupFiles(collectionLocation);
  }

  @override
  Future<bool> createBackup({bool force = false}) =>
      throw UnsupportedError('Backup creation is outside this listing test.');

  @override
  Future<void> restoreBackup(CoreBackupHistoryEntry selectedBackup) async {}
}

void main() {
  testWidgets(
    'settings entry lists persistent native files after reopening and keeps profiles separate',
    (tester) async {
      final root = await Directory.systemTemp.createTemp('backup-screen-');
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
      await backup.create(recursive: true);
      await backup.writeAsBytes([0x58], flush: true);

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

      Future<void> openPreferences(BackupHistoryActions flows) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            home: GlobalPreferencesScreen(
              studyPreferences: StudyPreferences(runtime),
              backupFlows: flows,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('backup-history-entry')));
        await tester.pumpAndSettle();
      }

      await openPreferences(firstProfile);
      expect(find.text('backup-2026-01-02-03.04.05.colpkg'), findsOneWidget);
      expect(await backup.exists(), isTrue);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await openPreferences(firstProfile);
      expect(find.text('backup-2026-01-02-03.04.05.colpkg'), findsOneWidget);
      expect(find.text(AppLocalizationsEn().backupHistoryEmpty), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await openPreferences(secondProfile);
      expect(find.text(AppLocalizationsEn().backupHistoryEmpty), findsOneWidget);
      expect(find.text('backup-2026-01-02-03.04.05.colpkg'), findsNothing);
    },
  );

  testWidgets('history listing failure has an actionable retry', (tester) async {
    final root = await Directory.systemTemp.createTemp('backup-retry-');
    addTearDown(() => root.delete(recursive: true));
    final history = _NativeHistory(path.join(root.path, 'collection.anki2'))
      ..failNextRead = true;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: BackupHistoryScreen(flows: history),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('backup-history-retry')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('backup-history-retry')));
    await tester.pumpAndSettle();
    expect(find.text(AppLocalizationsEn().backupHistoryEmpty), findsOneWidget);
    expect(find.byKey(const ValueKey('backup-history-retry')), findsNothing);
  });
}
