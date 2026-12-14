// SPDX-License-Identifier: AGPL-3.0-or-later
part of 'collection_sqlite_storage.dart';

/// Counts produced by an atomic local CSV note import.
final class CollectionCsvImportResult {
  const CollectionCsvImportResult({
    this.added = 0,
    this.updated = 0,
    this.preserved = 0,
  });

  final int added;
  final int updated;
  final int preserved;
}

/// Shared marker for an import that committed to SQLite, but flushing the committed
/// collection to its backing store failed. Callers must reload before offering
/// another import because retrying may add the same rows again.
abstract interface class CollectionImportCommittedFlushException
    implements Exception {
  Object get cause;
}

final class CollectionCsvImportCommittedFlushException
    implements CollectionImportCommittedFlushException {
  const CollectionCsvImportCommittedFlushException(this.cause);

  final Object cause;

  @override
  String toString() => 'CSV import committed, but persistence failed: $cause';
}

final class _CsvImportNoteState {
  _CsvImportNoteState._(
    this.note,
    this.id,
    this.mtimeSecs,
    this.usn,
    this.tags,
    this.fields,
    this.sortField,
    this.checksum,
  );

  factory _CsvImportNoteState.capture(Note note) => _CsvImportNoteState._(
    note,
    note.id,
    note.mtimeSecs,
    note.usn,
    List.of(note.tags),
    List.of(note.fields),
    note.sortField,
    note.checksum,
  );

  final Note note;
  final Int64 id;
  final Int64 mtimeSecs;
  final int usn;
  final List<String> tags;
  final List<String> fields;
  final String? sortField;
  final int? checksum;

  void restore() {
    note.restoreMutableState(
      id: id,
      mtimeSecs: mtimeSecs,
      usn: usn,
      tags: tags,
      fields: fields,
      sortField: sortField,
      checksum: checksum,
    );
  }
}
