// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:async';
import 'dart:convert';

/// A driver capability that the selected platform cannot provide.
final class PortableIoUnsupported implements Exception {
  const PortableIoUnsupported(this.capability);
  final String capability;

  @override
  String toString() => 'Portable I/O capability unsupported: $capability';
}

/// Reads and enumerates collection media without exposing platform file APIs.
abstract interface class CollectionMediaStorage {
  Future<Stream<List<int>>?> read(String filename);
  Future<Iterable<String>> list();

  /// Releases adapter handles while retaining its stored media.
  FutureOr<void> close();
}

/// Optional media-store operations used by the local APKG importer.
///
/// Implementations must add the batch only when every name is absent and make
/// the batch atomic. The returned token ties later rollback to the staged
/// files, so concurrent replacement writes are preserved.
abstract interface class CollectionMediaImportStorage {
  Future<String?> addFilesIfAbsent(Map<String, List<int>> files);
  Future<void> commitFilesIfOwned(Iterable<String> names, String token);
  Future<void> removeFilesIfOwned(Iterable<String> names, String token);
}

/// Outcome of a batch of ordinary note-editor media publication.
enum CollectionEditorMediaPublication { published, nameTaken, changed }

/// A confirmed publication returns the media generation committed with it.
/// A collision or changed expected generation is a confirmed no-write result.
typedef CollectionEditorMediaPublicationResult = ({
  CollectionEditorMediaPublication outcome,
  String? version,
});

/// A publication attempt was rejected before any writer transaction began.
final class CollectionEditorMediaPublicationNotStarted implements Exception {
  const CollectionEditorMediaPublicationNotStarted(this.cause);

  final Object cause;
}

/// Optional atomic no-overwrite publishing for ordinary editor images.
///
/// This is not part of the note's SQLite transaction. A thrown error may
/// leave the outcome unknown, so the editor must not resend or delete files.
abstract interface class CollectionEditorMediaPublishStorage {
  Future<CollectionEditorMediaPublicationResult> publishEditorMediaIfAbsent(
    Map<String, List<int>> files, {
    String? expectedVersion,
  });
}

/// Rejects invalid names at the shared API boundary before platform access.
String validateAnkiMediaFilename(String filename) {
  if (filename.isEmpty ||
      filename == '.' ||
      filename == '..' ||
      filename.contains('/') ||
      filename.contains('\\') ||
      filename.contains(':') ||
      filename.contains('\u0000') ||
      filename.length > 1024 ||
      utf8.encode(filename).length > 1024) {
    throw ArgumentError.value(filename, 'filename', 'Invalid Anki media name');
  }
  return filename;
}

/// Atomic reversible moves, separate from package import staging.
abstract interface class CollectionMediaTrash {
  Future<bool> hasTrash();
  Future<String> mediaVersion();
  Future<void> moveToTrash(List<String> names, {required String version});
  Future<void> restoreTrash();
}

/// Optional guarded permanent deletion for stores that support media trash.
abstract interface class CollectionMediaTrashPurge {
  Future<void> restoreTrashAtVersion(String version);
  Future<List<String>> trashNames();
  Future<void> purgeTrash(List<String> names, {required String version});
}
