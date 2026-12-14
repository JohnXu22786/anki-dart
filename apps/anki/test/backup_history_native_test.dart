/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_app/collection_runtime_platform_native.dart' as native;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;

void main() {
  test('backup history only includes Core no-media backup filenames', () async {
    final root = await Directory.systemTemp.createTemp('backup-name-test');
    try {
      final collectionDirectory = Directory('${root.path}/profile');
      final backups = Directory('${collectionDirectory.path}/backups');
      await backups.create(recursive: true);
      await File('${backups.path}/backup-2025-01-01-12.30.45.colpkg')
          .writeAsString('core backup');
      await File('${backups.path}/backup-user-export.colpkg')
          .writeAsString('arbitrary package');
      await File('${backups.path}/other.colpkg').writeAsString('other package');
      await File('${backups.path}/BACKUP-2025-01-01-12.30.45.COLPKG')
          .writeAsString('non-Core filename');

      final history = await native.listCoreBackupFiles(
        '${collectionDirectory.path}/collection.anki2',
      );

      expect(history.map((entry) => path.normalize(entry.path)), [
        path.normalize(
          path.join(backups.path, 'backup-2025-01-01-12.30.45.colpkg'),
        ),
      ]);
    } finally {
      await root.delete(recursive: true);
    }
  });

  test('backup history rejects a backup directory symlink', () async {
    final root = await Directory.systemTemp.createTemp('backup-history-test');
    try {
      final foreignBackups = Directory('${root.path}/foreign/backups');
      await foreignBackups.create(recursive: true);
      final activeDirectory = Directory('${root.path}/active');
      await activeDirectory.create();
      await Link('${activeDirectory.path}/backups').create(foreignBackups.path);

      await expectLater(
        native.listCoreBackupFiles('${activeDirectory.path}/collection.anki2'),
        throwsA(isA<FileSystemException>()),
      );
    } finally {
      await root.delete(recursive: true);
    }
  });
}
