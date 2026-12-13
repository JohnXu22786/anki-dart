/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'import_file.dart';

Future<T> withStagedImportFile<T>(
  ImportFile file,
  Future<T> Function(String path) operation,
) => Future.error(UnsupportedError('Local file paths are unavailable.'));

Future<T> withStagedBackupFile<T>(
  ({String path, int size, DateTime modified}) backup,
  Future<T> Function(String path) operation,
) => Future.error(UnsupportedError('Local file paths are unavailable.'));

Future<Uint8List> withTemporaryOutputFile(
  String extension,
  Future<void> Function(String path) operation,
) => Future.error(UnsupportedError('Local file paths are unavailable.'));
