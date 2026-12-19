/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'import_options_stub.dart'
    if (dart.library.js_interop) 'import_options_web.dart';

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

/// One selected import file with a single-use byte stream. It deliberately
/// contains no platform path or URI.
final class ImportFile {
  ImportFile.fromBytes({
    required this.name,
    required List<int> bytes,
    this.confirmScheduling,
    this.withCoreApkgScheduling = false,
  })
    : _snapshot = _copyValidatedBytes(name, bytes),
      _byteStream = null,
      size = bytes.length,
      kind = _kindForName(name);

  ImportFile.fromByteStream({
    required this.name,
    required Stream<Uint8List> byteStream,
    required this.size,
    this.confirmScheduling,
    this.withCoreApkgScheduling = false,
  }) : _snapshot = null,
       _byteStream = _requireNonEmpty(byteStream),
       kind = _kindForName(name) {
    if (name.trim().isEmpty || name.contains('/') || name.contains('\\')) {
      throw ArgumentError.value(name, 'name', 'must be a file name');
    }
    if (size == 0) throw ArgumentError.value(size, 'size', 'is empty');
  }

  /// Only consulted by the SQLite importer for packages with study data.
  final Future<bool> Function(int cards, int reviews, int duplicates)?
      confirmScheduling;

  /// Explicit opt-in for the Core APKG importer; never inherit a saved preset.
  final bool withCoreApkgScheduling;

  final String name;
  final int? size;
  final ImportFileKind kind;

  /// Exported notes.txt uses the same reviewed column mapping as CSV/TSV.
  bool get isDelimitedText =>
      kind == ImportFileKind.csv || kind == ImportFileKind.text;
  final Uint8List? _snapshot;
  final Stream<Uint8List>? _byteStream;
  bool _streamConsumed = false;

  /// Opens the selected file's byte stream. Picker-backed streams are
  /// single-use; the import callback must consume this once during the call.
  Stream<Uint8List> openRead() {
    final snapshot = _snapshot;
    if (snapshot != null) return Stream.value(Uint8List.fromList(snapshot));
    if (_streamConsumed) {
      throw StateError('The selected import file stream was already consumed.');
    }
    _streamConsumed = true;
    return _boundedStream(_byteStream!);
  }

  Stream<Uint8List> _boundedStream(Stream<Uint8List> stream) async* {
    var bytesRead = 0;
    await for (final chunk in stream) {
      bytesRead += chunk.length;
      if (size != null && bytesRead > size!) {
        throw ArgumentError('Import file exceeds its declared size limit.');
      }
      yield chunk;
    }
    if (size != null && bytesRead != size) {
      throw ArgumentError('Import file size did not match the selected file.');
    }
  }

  static Stream<Uint8List> _requireNonEmpty(Stream<Uint8List> stream) async* {
    var hasBytes = false;
    await for (final chunk in stream) {
      if (chunk.isNotEmpty) hasBytes = true;
      yield chunk;
    }
    if (!hasBytes) throw ArgumentError('bytes is empty');
  }

  static Uint8List _copyValidatedBytes(String name, List<int> bytes) {
    if (name.trim().isEmpty || name.contains('/') || name.contains('\\')) {
      throw ArgumentError.value(name, 'name', 'must be a file name');
    }
    if (bytes.isEmpty) throw ArgumentError.value(bytes, 'bytes', 'is empty');
    return Uint8List.fromList(bytes);
  }

  static ImportFileKind _kindForName(String name) {
    final extension = name.split('.').last.toLowerCase();
    return switch (extension) {
      'apkg' || 'colpkg' => ImportFileKind.ankiPackage,
      'csv' || 'tsv' => ImportFileKind.csv,
      'txt' => ImportFileKind.text,
      _ => throw ArgumentError.value(name, 'name', 'unsupported import type'),
    };
  }
}

abstract interface class ImportFilePicker {
  Future<ImportFile?> pickImportFile();
}

/// File selection stays inside the platform plugin. The app passes its
/// cross-platform, single-use byte stream to the import callback and does not
/// retain or expose the selected URI.
final class PlatformImportFilePicker implements ImportFilePicker {
  const PlatformImportFilePicker();

  @override
  Future<ImportFile?> pickImportFile() async {
    final file = await FilePicker.pickFile(
      webOptions: importOptions,
      type: FileType.custom,
      allowedExtensions: const ['apkg', 'colpkg', 'csv', 'tsv', 'txt'],
    );
    if (file == null) return null;
    return ImportFile.fromByteStream(
      name: file.name,
      size: file.lengthSync(),
      byteStream: file.readAsByteStream(),
    );
  }
}
