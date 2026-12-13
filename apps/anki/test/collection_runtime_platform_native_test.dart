/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_app/collection_runtime_platform_native.dart' as native;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('backup history rejects a backup directory symlink', () async {
    final root = await Directory.systemTemp.createTemp('backup-history-test');
    try {
      final foreignBackups = Directory('${root.path}/foreign/backups');
      await foreignBackups.create(recursive: true);
      final activeDirectory = Directory('${root.path}/active');
      await activeDirectory.create();
      await Link('${activeDirectory.path}/backups').create(
        foreignBackups.path,
      );

      await expectLater(
        native.listCoreBackupFiles('${activeDirectory.path}/collection.anki2'),
        throwsA(isA<FileSystemException>()),
      );
    } finally {
      await root.delete(recursive: true);
    }
  });
}
