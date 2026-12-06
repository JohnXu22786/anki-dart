/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'import_file_bytes.dart';

enum ImportFileKind { ankiPackage, csv, text }

final class ImportProgress {
  ImportProgress({required this.completed, this.total}) {
    if (completed < 0 ||
        (total != null && (total! < 1 || completed > total!))) {
      throw ArgumentError(
        'Import progress must have a valid completed/total pair.',
      );
    }
  }

  final int completed;
  final int? total;

  double? get fraction => total == null ? null : completed / total!;
}

/// File-picker output copied into app-owned immutable bytes before crossing
/// the backend boundary. It deliberately contains no platform path or URI.
final class ImportFile {
  ImportFile.fromBytes({required this.name, required List<int> bytes})
    : bytes = List<int>.unmodifiable(bytes),
      kind = _kindForName(name) {
    if (name.trim().isEmpty || name.contains('/') || name.contains('\\')) {
      throw ArgumentError.value(name, 'name', 'must be a file name');
    }
    if (bytes.isEmpty) throw ArgumentError.value(bytes, 'bytes', 'is empty');
  }

  final String name;
  final List<int> bytes;
  final ImportFileKind kind;

  Uint8List get byteData => Uint8List.fromList(bytes);

  static ImportFileKind _kindForName(String name) {
    final extension = name.split('.').last.toLowerCase();
    return switch (extension) {
      'apkg' || 'colpkg' => ImportFileKind.ankiPackage,
      'csv' => ImportFileKind.csv,
      'txt' => ImportFileKind.text,
      _ => throw ArgumentError.value(name, 'name', 'unsupported import type'),
    };
  }
}

abstract interface class ImportFilePicker {
  Future<ImportFile?> pickImportFile();
}

/// Native and Web file selection stays inside the platform plugin. The app
/// receives bytes only and does not retain or expose the selected URI.
final class PlatformImportFilePicker implements ImportFilePicker {
  const PlatformImportFilePicker();

  @override
  Future<ImportFile?> pickImportFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['apkg', 'colpkg', 'csv', 'txt'],
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final file = result.files.single;
    final bytes = file.bytes ?? await readImportFileBytes(file.path);
    if (bytes == null) {
      throw StateError(
        'The selected file could not be read. Reopen it and retry.',
      );
    }
    return ImportFile.fromBytes(name: file.name, bytes: bytes);
  }
}
