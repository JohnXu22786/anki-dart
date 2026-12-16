/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/study_preferences.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:anki_app/audio_button_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter/material.dart';
import 'package:anki_app/backup_history_screen.dart';
import 'package:anki_app/global_preferences_screen.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _History implements BackupHistoryActions {
  @override
  bool get isBrowserLocal => false;
  @override
  Future<List<CoreBackupHistoryEntry>> listBackupHistory() async => [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'unavailable collection disables only audio, keeping device settings',
    (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'closed.anki2',
        createDriver: () async =>
            CollectionSqliteDriver(openDatabase: (_) => sqlite3.openInMemory()),
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          home: GlobalPreferencesScreen(
            studyPreferences: StudyPreferences(runtime),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('app-language')), findsOneWidget);
      final audio = find.byKey(const ValueKey('show-audio-play-buttons'));
      expect(tester.widget<SwitchListTile>(audio).onChanged, isNull);
    },
  );

  for (final reopen in [false, true]) {
    testWidgets(
      'restore reloads audio visibility after restore, reopen=$reopen',
      (tester) async {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final runtime = CollectionRuntime(
          locationForProfile: (_) async => 'settings.anki2',
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (_) => sqlite3.openInMemory(),
          ),
        );
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (s) => appCollectionOpenCallbacks(s, AppLocalizationsEn()),
        );
        final generation = ValueNotifier(0);
        addTearDown(generation.dispose);
        final preferences = StudyPreferences(runtime);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            home: ValueListenableBuilder(
              valueListenable: generation,
              builder: (context, _, _) => GlobalPreferencesScreen(
                key: ObjectKey(runtime.storage),
                studyPreferences: StudyPreferences(runtime),
                backupFlows: _History(),
                onBackupRestoreCompleted: () async {
                  generation.value++;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('backup-history-entry')));
        await tester.pumpAndSettle();
        if (reopen) {
          await runtime.close();
          await runtime.openOrCreate(
            ProfileId.defaultId,
            callbacks: (s) =>
                appCollectionOpenCallbacks(s, AppLocalizationsEn()),
          );
          expect(identical(preferences.owner, runtime.storage), isFalse);
        }
        await StudyPreferences(runtime).saveAudioButtons(false);
        final screen = tester.widget<BackupHistoryScreen>(
          find.byType(BackupHistoryScreen),
        );
        await screen.onRestoreCompleted!();
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        final toggle = find.byKey(const ValueKey('show-audio-play-buttons'));
        await tester.ensureVisible(toggle);
        expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
        await runtime.close();
      },
    );
  }
  test('audio visibility follows collection identity, even with the same profile id', () async {
    Future<StudyPreferences> create() async {
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'settings.anki2',
        createDriver: () async =>
            CollectionSqliteDriver(openDatabase: (_) => sqlite3.openInMemory()),
      );
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (s) => appCollectionOpenCallbacks(s, AppLocalizationsEn()),
      );
      addTearDown(runtime.close);
      return StudyPreferences(runtime);
    }

    final first = await create();
    final second = await create();
    await first.saveAudioButtons(false);
    expect(await first.readAudioButtons(), isFalse);
    expect(await second.readAudioButtons(), isTrue);
    expect(
      first.runtime.storage!.readCollectionConfig('hideAudioPlayButtons'),
      true,
    );
    await first.runtime.close();
    await expectLater(first.saveAudioButtons(true), throwsStateError);
    expect(await second.readAudioButtons(), isTrue);
  });
}
