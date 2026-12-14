/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';
import 'dart:typed_data';

import 'import_file.dart';

Future<T> withStagedImportFile<T>(
  ImportFile file,
  Future<T> Function(String path) operation,
) async {
  final directory = await Directory.systemTemp.createTemp('anki-import-');
  try {
    final safeExtension = file.name.split('.').last.toLowerCase();
    final staged = File('${directory.path}/import.$safeExtension');
    final sink = staged.openWrite();
    try {
      await sink.addStream(file.openRead());
    } finally {
      await sink.close();
    }
    return await operation(staged.path);
  } finally {
    await directory.delete(recursive: true);
  }
}

/// Copies a listed Core backup into a private temporary file after verifying
/// that its current filesystem identity still matches the history row.
Future<T> withStagedBackupFile<T>(
  ({String path, int size, DateTime modified}) backup,
  Future<T> Function(String path) operation,
) async {
  final source = File(backup.path);
  Future<void> verify() async {
    if (await FileSystemEntity.type(backup.path, followLinks: false) !=
        FileSystemEntityType.file) {
      throw FileSystemException(
        'Backup is no longer a regular file',
        backup.path,
      );
    }
    final stat = await source.stat();
    if (stat.size != backup.size || stat.modified != backup.modified) {
      throw FileSystemException(
        'Backup changed since it was listed',
        backup.path,
      );
    }
  }

  await verify();
  final directory = await Directory.systemTemp.createTemp(
    'anki-backup-restore-',
  );
  try {
    final staged = File('${directory.path}/restore.colpkg');
    final sink = staged.openWrite();
    try {
      await sink.addStream(source.openRead());
    } finally {
      await sink.close();
    }
    await verify();
    return await operation(staged.path);
  } finally {
    try {
      await directory.delete(recursive: true);
    } on Object {
      // Temp cleanup must not turn a committed collection replacement into a
      // reported restore failure.
    }
  }
}

Future<Uint8List> withTemporaryOutputFile(
  String extension,
  Future<void> Function(String path) operation,
) async {
  final directory = await Directory.systemTemp.createTemp('anki-export-');
  try {
    final path = '${directory.path}/export.$extension';
    await operation(path);
    return await File(path).readAsBytes();
  } finally {
    await directory.delete(recursive: true);
  }
}
