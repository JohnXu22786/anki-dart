/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/web_backup_identity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('snapshot IDs stay unique when the browser clock repeats', () {
    final created = DateTime.utc(2025, 1, 2, 3, 4, 5);

    final first = webBackupHistoryId(created, 'random-a');
    final second = webBackupHistoryId(created, 'random-b');

    expect(first, isNot(second));
    expect(webBackupHistoryDate(first), created);
    expect(webBackupHistoryDate(second), created);
  });

  test('restore generations are isolated by profile and unique token', () {
    expect(
      webRestoreGenerationName('profile-a', 'random-a'),
      isNot(webRestoreGenerationName('profile-a', 'random-b')),
    );
    expect(
      webRestoreGenerationName('profile-a', 'random-a'),
      isNot(webRestoreGenerationName('profile-b', 'random-a')),
    );
  });
}
