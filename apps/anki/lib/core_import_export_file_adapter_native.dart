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
