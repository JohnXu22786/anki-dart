/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/// Shared, deterministic retention policy for automatic collection backups.
/// Deletion is deliberately a separate, explicit operation by the caller.
library;

import 'package:path/path.dart' as path;

final class BackupRetentionSettings {
  const BackupRetentionSettings({
    this.intervalHours = 24,
    this.retentionDays = 30,
  }) : assert(intervalHours >= 1 && intervalHours <= 8760),
       assert(retentionDays >= 1 && retentionDays <= 3650);

  final int intervalHours;
  final int retentionDays;

  factory BackupRetentionSettings.fromJson(Map<String, Object?> json) {
    final interval = json['intervalHours'];
    final retention = json['retentionDays'];
    if (interval is! int ||
        interval < 1 ||
        interval > 8760 ||
        retention is! int ||
        retention < 1 ||
        retention > 3650) {
      throw const FormatException('Invalid backup retention settings');
    }
    return BackupRetentionSettings(
      intervalHours: interval,
      retentionDays: retention,
    );
  }

  Map<String, Object> toJson() => {
    'intervalHours': intervalHours,
    'retentionDays': retentionDays,
  };
}

final class BackupRetentionCandidate {
  const BackupRetentionCandidate({
    required this.id,
    required this.createdAt,
    this.isAutomatic = true,
    this.isValid = true,
  });
  final String id;
  final DateTime createdAt;
  final bool isAutomatic;
  final bool isValid;
}

/// Returns eligible old automatic backups, protecting the newest valid backup.
List<BackupRetentionCandidate> previewBackupRetention(
  Iterable<BackupRetentionCandidate> backups,
  DateTime now,
  BackupRetentionSettings settings,
) {
  final entries = backups.toList()
    ..sort((a, b) {
      final order = a.createdAt.compareTo(b.createdAt);
      return order == 0 ? a.id.compareTo(b.id) : order;
    });
  final valid = entries.where((b) => b.isAutomatic && b.isValid).toList();
  final newestGood = valid.isEmpty ? null : valid.last.id;
  final cutoff = now.subtract(Duration(days: settings.retentionDays));
  return entries
      .where(
        (b) =>
            b.isAutomatic &&
            b.isValid &&
            b.id != newestGood &&
            b.createdAt.isBefore(cutoff),
      )
      .toList(growable: false);
}

const autoBackupHoursKey = 'ankiDartAutoBackupHours';
const autoBackupDaysKey = 'ankiDartAutoBackupDays';
bool isAutomaticSnapshot(String path) =>
    RegExp(r' auto-[a-zA-Z0-9-]+~[0-9]+$').hasMatch(path);
bool snapshotDue(Iterable<DateTime> times, DateTime now, int intervalHours) {
  if (intervalHours < 1 || intervalHours > 8760) return false;
  final cutoff = now.toUtc().subtract(Duration(hours: intervalHours));
  return !times.any((date) => date.isAfter(cutoff) && !date.isAfter(now));
}

abstract interface class SnapshotRetentionActions {
  Future<List<String>> verifiedCandidates(int days, {List<String>? confirmed});
}

// Preview Core BackupFilter (e64c6b1, rslib/src/collection/backup.rs).
// Use filename calendar dates, never file mtimes or elapsed 24-hour windows.
// Core owns pruning; this function never touches a file.
List<String> nativeRetentionPreview(
  Iterable<String> paths,
  DateTime now, {
  required int daily,
  required int weekly,
  required int monthly,
}) {
  final pattern = RegExp(
    r'^backup-(\d{4})-(\d\d)-(\d\d)-(\d\d)\.(\d\d)\.(\d\d)\.colpkg$',
  );
  bool validName(String name) {
    final match = pattern.firstMatch(name);
    if (match == null) return false;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final hour = int.parse(match[4]!);
    final minute = int.parse(match[5]!);
    final second = int.parse(match[6]!);
    final local = DateTime(year, month, day, hour, minute, second);
    final date = DateTime.utc(year, month, day);
    return date.year == year &&
        date.month == month &&
        date.day == day &&
        hour < 24 &&
        minute < 60 &&
        second < 60 &&
        local.year == year &&
        local.month == month &&
        local.day == day &&
        local.hour == hour &&
        local.minute == minute &&
        local.second == second;
  }

  final names = paths.map(path.basename).where(validName).toList()..sort();
  final yesterday = DateTime.utc(now.year, now.month, now.day - 1);
  DateTime? last;
  final obsolete = <String>[];
  // Match Core's serial week buckets: day 1 (0001-01-01) is Monday and
  // each bucket is exactly seven days. This stays continuous across ISO year
  // boundaries, where an ISO week-year can differ from the calendar year.
  int coreWeek(DateTime date) => (date.difference(DateTime.utc(1)).inDays) ~/ 7;
  for (final name in names.reversed) {
    final match = pattern.firstMatch(name)!;
    final date = DateTime.utc(
      int.parse(match[1]!),
      int.parse(match[2]!),
      int.parse(match[3]!),
    );
    if (date.isBefore(yesterday)) {
      if (daily > 0) {
        if (date == last) {
          obsolete.add(name);
          continue;
        }
        daily--;
      } else if (weekly > 0) {
        if (last != null && coreWeek(date) == coreWeek(last)) {
          obsolete.add(name);
          continue;
        }
        weekly--;
      } else if (monthly > 0) {
        if (last != null &&
            date.month == last.month &&
            date.year == last.year) {
          obsolete.add(name);
          continue;
        }
        monthly--;
      } else {
        obsolete.add(name);
        continue;
      }
    }
    last = date;
  }
  return obsolete;
}

String pruningKey(String location) => 'anki.autoPrune.v1.$location';
