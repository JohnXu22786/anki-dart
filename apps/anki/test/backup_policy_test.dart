import 'dart:io';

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
import 'package:anki_app/backup_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('native estimate keeps recent copies and thins by local calendar', () {
    final paths = [
      for (final day in [1, 2, 3, 4, 5, 6])
        'backup-2026-01-0$day-12.00.00.colpkg',
    ];
    expect(
      nativeRetentionPreview(
        paths,
        DateTime(2026, 1, 6),
        daily: 1,
        weekly: 0,
        monthly: 0,
      ),
      paths.take(3).toList().reversed,
    );
  });
  test('native weekly buckets match Core across calendar year boundaries', () {
    final paths = [
      'backup-2025-12-29-12.00.00.colpkg',
      'backup-2026-01-04-12.00.00.colpkg',
      'backup-2026-01-05-12.00.00.colpkg',
      'manual-backup-2026-01-05-12.00.00.colpkg',
      'backup-2026-01-06-99.00.00.colpkg',
    ];
    final dstGap = DateTime(2026, 3, 8, 2, 30);
    final hasDstGap = dstGap.hour != 2;
    final dstGapName = 'backup-2026-03-08-02.30.00.colpkg';
    if (hasDstGap) paths.add(dstGapName);
    expect(
      nativeRetentionPreview(
        paths,
        DateTime(2026, 1, 12),
        daily: 0,
        weekly: 3,
        monthly: 0,
      ),
      // Jan 5 and Jan 4 occupy distinct Core buckets; Dec 29 shares a
      // bucket with Jan 4. The manual copy must not consume a bucket.
      [paths[0]],
    );
    if (hasDstGap) {
      expect(
        nativeRetentionPreview(
          [dstGapName],
          DateTime(2026, 3, 10),
          daily: 0,
          weekly: 0,
          monthly: 0,
        ),
        isEmpty,
      );
    }
  });
  test('native preview ignores prefixed file basenames on POSIX', () {
    if (Platform.isWindows) return;
    expect(
      nativeRetentionPreview(
        [r'/automatic/manual\backup-2026-01-05-12.00.00.colpkg'],
        DateTime(2026, 1, 10),
        daily: 0,
        weekly: 0,
        monthly: 0,
      ),
      isEmpty,
    );
  });
  test(
    'SQLite applies settings and rejects writes after profile closes',
    () async {
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'settings.anki2',
        createDriver: () async =>
            CollectionSqliteDriver(openDatabase: (_) => sqlite3.openInMemory()),
      );
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (s) => appCollectionOpenCallbacks(s, AppLocalizationsEn()),
      );
      final settings = StudyPreferences(runtime);
      expect((await settings.load())[StudySetting.hours], 0);
      for (final entry in {
        StudySetting.rollover: 6,
        StudySetting.ahead: 900,
        StudySetting.limit: 60,
        StudySetting.hours: 12,
        StudySetting.days: 42,
      }.entries) {
        await settings.save(entry.key, entry.value);
        expect((await settings.load())[entry.key], entry.value);
      }
      expect(runtime.storage!.readCollectionConfig('collapseTime'), 900);
      for (final day in [DateTime(2026, 3, 8), DateTime(2026, 11, 1)]) {
        final before = DateTime(day.year, day.month, day.day, 5, 59);
        final boundary = DateTime(day.year, day.month, day.day, 6);
        expect(
          runtime.storage!.timingTodayForNow(now: before).nextDayAt,
          boundary.millisecondsSinceEpoch ~/ 1000,
        );
        expect(
          runtime.storage!.timingTodayForNow(now: boundary).nextDayAt,
          greaterThan(boundary.millisecondsSinceEpoch ~/ 1000),
        );
      }
      await expectLater(
        settings.save(StudySetting.rollover, 24),
        throwsRangeError,
      );
      await runtime.close();
      await expectLater(settings.save(StudySetting.limit, 0), throwsStateError);
    },
  );
  test(
    'interval uses elapsed time across a DST change and ignores future clocks',
    () {
      final now = DateTime.parse('2026-03-08T03:30:00-04:00');
      final earlier = DateTime.parse('2026-03-08T01:30:00-05:00');
      expect(snapshotDue([earlier], now, 2), isFalse);
      expect(snapshotDue([earlier], now, 1), isTrue);
      expect(snapshotDue([now.add(const Duration(hours: 1))], now, 0), isFalse);
      expect(
        isAutomaticSnapshot('Browser snapshot date auto-abc-123~400'),
        isTrue,
      );
      expect(isAutomaticSnapshot('Browser snapshot date abc~400'), isFalse);
    },
  );
  group('BackupRetentionSettings', () {
    test('round trips validated values', () {
      final settings = BackupRetentionSettings.fromJson({
        'intervalHours': 12,
        'retentionDays': 7,
      });
      expect(settings.intervalHours, 12);
      expect(settings.toJson(), {'intervalHours': 12, 'retentionDays': 7});
    });
    test('rejects corrupt or out of range values', () {
      for (final value in [
        <String, Object?>{'intervalHours': '24', 'retentionDays': 3},
        <String, Object?>{'intervalHours': 0, 'retentionDays': 3},
        <String, Object?>{'intervalHours': 24, 'retentionDays': 0},
      ]) {
        expect(
          () => BackupRetentionSettings.fromJson(value),
          throwsFormatException,
        );
      }
    });
  });

  test('preview excludes manual, protects newest good and sorts equal timestamps deterministically', () {
    final now = DateTime.utc(2025, 2, 1);
    final old = now.subtract(const Duration(days: 60));
    final items = [
      BackupRetentionCandidate(id: 'b', createdAt: old),
      BackupRetentionCandidate(
        id: 'manual',
        createdAt: old,
        isAutomatic: false,
      ),
      BackupRetentionCandidate(id: 'a', createdAt: old),
      BackupRetentionCandidate(id: 'newest', createdAt: now),
      BackupRetentionCandidate(id: 'broken', createdAt: now, isValid: false),
    ];
    final result = previewBackupRetention(
      items,
      now,
      const BackupRetentionSettings(),
    );
    expect(result.map((e) => e.id), ['a', 'b']);
  });

  test('never previews deletion of the only good backup', () {
    final now = DateTime.utc(2025);
    final result = previewBackupRetention(
      [
        BackupRetentionCandidate(
          id: 'only',
          createdAt: now.subtract(const Duration(days: 400)),
        ),
      ],
      now,
      const BackupRetentionSettings(),
    );
    expect(result, isEmpty);
  });

  test('corrupt newest backup does not displace the last verified copy', () {
    final now = DateTime.utc(2025, 2, 1);
    final old = now.subtract(const Duration(days: 60));
    final result = previewBackupRetention(
      [
        BackupRetentionCandidate(id: 'last-good', createdAt: old),
        BackupRetentionCandidate(
          id: 'newest-corrupt',
          createdAt: now,
          isValid: false,
        ),
      ],
      now,
      const BackupRetentionSettings(),
    );
    expect(result, isEmpty);
  });
}
