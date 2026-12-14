/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/// Creates a readable browser-local backup ID without relying on a unique
/// clock reading.
String webBackupHistoryId(DateTime created, String uniqueToken) =>
    'Browser snapshot ${created.toUtc().toIso8601String()} $uniqueToken';

DateTime webBackupHistoryDate(String id) {
  const prefix = 'Browser snapshot ';
  if (!id.startsWith(prefix)) throw FormatException('Invalid backup ID', id);
  final suffix = id.substring(prefix.length);
  final end = suffix.indexOf(' ');
  if (end < 0) throw FormatException('Invalid backup ID', id);
  return DateTime.parse(suffix.substring(0, end));
}

String webRestoreGenerationName(String profileKey, String uniqueToken) =>
    'anki.collection.restore.$profileKey.$uniqueToken';
