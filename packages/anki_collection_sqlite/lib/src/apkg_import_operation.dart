// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

part of 'collection_sqlite_storage.dart';

const _maxApkgTags = 500000;
const _maxApkgTagsPerNote = 10000;

/// Summary returned after importing supported notes from a local APKG.
final class CollectionApkgImportResult {
  const CollectionApkgImportResult({
    required this.added,
    required this.updated,
    required this.preserved,
    required this.media,
  });

  final int added;
  final int updated;
  final int preserved;
  final int media;
}

/// Import data committed, but the backing-store flush failed.
final class CollectionApkgImportCommittedFlushException
    implements CollectionImportCommittedFlushException {
  const CollectionApkgImportCommittedFlushException(this.cause);

  @override
  final Object cause;

  @override
  String toString() => 'APKG import committed, but persistence failed: $cause';
}

/// A package is structurally valid enough to inspect but outside the safe
/// subset supported by this local importer.
final class CollectionApkgImportRejectedException implements Exception {
  const CollectionApkgImportRejectedException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The note transaction failed and the staged media cleanup also failed.
final class CollectionApkgImportRollbackException implements Exception {
  const CollectionApkgImportRollbackException(this.importError, this.cause);

  final Object importError;
  final Object cause;

  String get message =>
      'APKG import failed and staged media could not be rolled back. '
      'Review collection media before retrying. ($importError; cleanup: $cause)';

  @override
  String toString() => message;
}

extension ApkgImportCollection on CollectionSqliteStorage {
  /// Imports a bounded legacy APKG into one existing deck.
  ///
  /// Only Basic note types with matching fields and templates are accepted.
  /// The package's `collection.anki2` compatibility database is never read.
  Future<CollectionApkgImportResult> importApkg(
    List<int> input, {
    required Int64 deckId,
  }) async {
    final LegacyApkgContents contents;
    try {
      contents = decodeLegacyApkg(input);
    } on FormatException catch (error) {
      throw CollectionApkgImportRejectedException(error.message.toString());
    }
    final readSnapshot = _driver.readOnlySnapshot;
    if (readSnapshot == null) {
      throw const PortableIoUnsupported('isolated read-only APKG database');
    }
    final _ApkgSnapshot snapshot;
    final List<Note> notes;
    try {
      snapshot = await readSnapshot(contents.collectionDatabase, (
        database,
      ) async {
        database.execute('PRAGMA trusted_schema = OFF');
        database.execute('PRAGMA query_only = ON');
        registerUnicaseCollation(database);
        _validateApkgTable(database, 'col', ['ver']);
        for (final entry in const <String, List<String>>{
          'notetypes': ['id', 'name', 'config'],
          'fields': ['ntid', 'ord', 'name'],
          'templates': ['ntid', 'ord', 'config'],
          'notes': ['id', 'mid', 'guid', 'tags', 'flds'],
          'cards': ['nid', 'ord'],
        }.entries) {
          _validateApkgTable(database, entry.key, entry.value);
        }
        for (final entry in const <String, Map<String, String>>{
          'col': {'ver': 'integer'},
          'notetypes': {'id': 'integer', 'name': 'text', 'config': 'blob'},
          'fields': {'ntid': 'integer', 'ord': 'integer', 'name': 'text'},
          'templates': {'ntid': 'integer', 'ord': 'integer', 'config': 'blob'},
          'notes': {
            'id': 'integer',
            'mid': 'integer',
            'guid': 'text',
            'tags': 'text',
            'flds': 'text',
          },
          'cards': {'nid': 'integer', 'ord': 'integer'},
        }.entries) {
          _validateApkgColumnTypes(database, entry.key, entry.value);
        }
        final versionRows = database.select('SELECT ver FROM col LIMIT 2');
        if (versionRows.length != 1 ||
            versionRows.single.columnAt(0) != collectionSchemaMaximumVersion) {
          throw const FormatException(
            'Only current schema 18 APKG collection databases are supported.',
          );
        }
        return _readApkgSnapshot(database);
      });
      notes = await _compatibleApkgNotes(snapshot);
    } on FormatException catch (error) {
      throw CollectionApkgImportRejectedException(error.message.toString());
    }
    if (notes.isEmpty) {
      throw const CollectionApkgImportRejectedException(
        'The APKG contains no importable Basic notes.',
      );
    }
    if (contents.mediaFiles.isNotEmpty &&
        _driver.mediaStorage is! CollectionMediaImportStorage) {
      throw const PortableIoUnsupported('atomic collection media import');
    }
    if (_deckStorage.getDeck(deckId)?.configId == null) {
      throw ArgumentError.value(
        deckId,
        'deckId',
        'must identify an existing normal deck',
      );
    }
    final mediaStore = _driver.mediaStorage;
    final CollectionMediaImportStorage? mediaImporter =
        mediaStore is CollectionMediaImportStorage
        ? mediaStore as CollectionMediaImportStorage
        : null;
    String? stagedMediaToken;
    if (mediaImporter != null) {
      try {
        stagedMediaToken = await mediaImporter.addFilesIfAbsent(
          contents.mediaFiles,
        );
      } on StateError catch (error) {
        if (error.message == 'APKG media would overwrite an existing file.') {
          throw const CollectionApkgImportRejectedException(
            'The package media conflicts with files already in this collection.',
          );
        }
        rethrow;
      }
    }
    Future<void> commitMediaMarkers() async {
      final token = stagedMediaToken;
      if (mediaImporter == null || token == null) return;
      try {
        await mediaImporter.commitFilesIfOwned(contents.mediaFiles.keys, token);
      } on Object {
        // Notes and media are already committed; an orphaned internal marker
        // is safe and must not turn success into a retryable import failure.
      }
    }

    try {
      final result = await importNotesAtomically(
        notes,
        deckId: deckId,
        matchScope: protoImport.CsvMetadata_MatchScope.NOTETYPE_AND_DECK,
      );
      await commitMediaMarkers();
      return CollectionApkgImportResult(
        added: result.added,
        updated: result.updated,
        preserved: result.preserved,
        media: contents.mediaFiles.length,
      );
    } on CollectionCsvImportCommittedFlushException catch (error) {
      // The SQLite transaction committed; removing media now would leave the
      // committed notes with broken references. The caller must reload.
      await commitMediaMarkers();
      throw CollectionApkgImportCommittedFlushException(error.cause);
    } catch (error, stackTrace) {
      if (mediaImporter != null && stagedMediaToken != null) {
        try {
          await mediaImporter.removeFilesIfOwned(
            contents.mediaFiles.keys,
            stagedMediaToken,
          );
        } catch (rollbackError) {
          throw CollectionApkgImportRollbackException(error, rollbackError);
        }
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  _ApkgSnapshot _readApkgSnapshot(CommonDatabase database) {
    final typeCount =
        database.select('SELECT COUNT(*) FROM notetypes').single.columnAt(0)
            as int;
    if (typeCount == 0) {
      throw const FormatException('The APKG has no note types.');
    }
    if (typeCount > 100) {
      throw const FormatException('APKG note type count exceeds 100.');
    }
    if ((database.select('SELECT COUNT(*) FROM fields').single.columnAt(0)
                as int) >
            200 ||
        (database.select('SELECT COUNT(*) FROM templates').single.columnAt(0)
                as int) >
            200) {
      throw const FormatException('APKG field or template count exceeds 200.');
    }
    final sourceNoteCount =
        database.select('SELECT COUNT(*) FROM notes').single.columnAt(0) as int;
    if (sourceNoteCount > 100000) {
      throw const FormatException('APKG note count exceeds 100000.');
    }
    final cardCount =
        database.select('SELECT COUNT(*) FROM cards').single.columnAt(0) as int;
    if (cardCount > 200000) {
      throw const FormatException('APKG card count exceeds 200000.');
    }
    if (database.select('''
      SELECT 1 FROM notetypes
      WHERE length(CAST(name AS BLOB)) > 256
         OR length(CAST(config AS BLOB)) > 1048576
      LIMIT 1
    ''').isNotEmpty ||
        database.select('''
      SELECT 1 FROM fields
      WHERE length(CAST(name AS BLOB)) > 256 LIMIT 1
    ''').isNotEmpty ||
        database.select('''
      SELECT 1 FROM templates
      WHERE length(CAST(config AS BLOB)) > 1048576 LIMIT 1
    ''').isNotEmpty ||
        database.select('''
      SELECT 1 FROM notes
      WHERE length(CAST(guid AS BLOB)) > 256
         OR length(CAST(tags AS BLOB)) > 65536
         OR length(CAST(flds AS BLOB)) > 1048576
      LIMIT 1
    ''').isNotEmpty) {
      throw const FormatException(
        'APKG note or template data exceeds its size limit.',
      );
    }
    final sourceTypes = database.select(
      'SELECT id, name, config FROM notetypes ORDER BY id LIMIT 101',
    );
    if (sourceTypes.length != typeCount) {
      throw const FormatException('APKG note type count exceeds 100.');
    }
    final types = <String, _ApkgType>{};
    for (final row in sourceTypes) {
      final id = _readInt64(row['id']);
      if (types.containsKey(id.toString())) {
        throw const FormatException(
          'The APKG contains duplicate note type IDs.',
        );
      }
      final protoNotetype.Notetype_Config config;
      try {
        config = protoNotetype.Notetype_Config.fromBuffer(
          row['config'] as List<int>,
        );
      } on Object {
        throw const FormatException(
          'An APKG note type configuration is invalid.',
        );
      }
      if (config.unknownFields.hasField(1)) {
        throw const FormatException(
          'The APKG contains an unsupported note type kind.',
        );
      }
      final type = _ApkgType(id, row['name'] as String, config);
      types[id.toString()] = type;
    }
    final fieldRows =
        database.select('SELECT ntid, ord, name FROM fields LIMIT 201').toList()
          ..sort((left, right) {
            final typeOrder = _readInt64(
              left['ntid'],
            ).compareTo(_readInt64(right['ntid']));
            return typeOrder != 0
                ? typeOrder
                : (left['ord'] as int).compareTo(right['ord'] as int);
          });
    if (fieldRows.length > 200) {
      throw const FormatException('APKG field count exceeds 200.');
    }
    for (final row in fieldRows) {
      final type = types[_readInt64(row['ntid']).toString()];
      if (type == null)
        throw const FormatException('Unknown APKG field owner.');
      type.fieldNames.add(row['name'] as String);
      if (type.fieldNames.length > 2) {
        throw const FormatException(
          'Only two-field Basic note types are supported.',
        );
      }
      if (row['ord'] != type.fieldNames.length - 1) {
        throw const FormatException('APKG fields are not sequential.');
      }
    }
    final templateRows =
        database
            .select('SELECT ntid, ord, config FROM templates LIMIT 201')
            .toList()
          ..sort((left, right) {
            final typeOrder = _readInt64(
              left['ntid'],
            ).compareTo(_readInt64(right['ntid']));
            return typeOrder != 0
                ? typeOrder
                : (left['ord'] as int).compareTo(right['ord'] as int);
          });
    if (templateRows.length > 200) {
      throw const FormatException('APKG template count exceeds 200.');
    }
    for (final row in templateRows) {
      final type = types[_readInt64(row['ntid']).toString()];
      if (type == null) {
        throw const FormatException('Unknown APKG template owner.');
      }
      final ord = row['ord'] as int;
      if (ord != type.templates.length) {
        throw const FormatException('APKG templates are not sequential.');
      }
      try {
        type.templates.add(
          protoNotetype.Notetype_Template_Config.fromBuffer(
            row['config'] as List<int>,
          ),
        );
      } on Object {
        throw const FormatException(
          'An APKG template configuration is invalid.',
        );
      }
    }
    final sourceNotes = <_ApkgSourceNote>[];
    final notesById = <String, _ApkgSourceNote>{};
    var totalTags = 0;
    for (final row in database.select(
      'SELECT id, mid, guid, tags, flds FROM notes ORDER BY id LIMIT 100001',
    )) {
      final noteTypeId = _readInt64(row['mid']);
      final type = types[noteTypeId.toString()];
      if (type == null) {
        throw const FormatException('An APKG note refers to a missing type.');
      }
      final fields = _splitApkgFields(
        row['flds'] as String,
        type.fieldNames.length,
      );
      final guid = row['guid'] as String;
      if (guid.isEmpty)
        throw const FormatException('An APKG note has no GUID.');
      final id = _readInt64(row['id']);
      if (notesById.containsKey(id.toString())) {
        throw const FormatException('The APKG contains duplicate note IDs.');
      }
      final tags = _splitApkgTags(row['tags'] as String);
      totalTags += tags.length;
      if (totalTags > _maxApkgTags) {
        throw const FormatException('APKG tag count exceeds 500000.');
      }
      sourceNotes.add(_ApkgSourceNote(id, noteTypeId, guid, tags, fields));
      notesById[id.toString()] = sourceNotes.last;
    }
    for (final row in database.select(
      'SELECT nid, ord FROM cards LIMIT 200001',
    )) {
      final sourceNote = notesById[_readInt64(row['nid']).toString()];
      if (sourceNote == null) {
        throw const FormatException('An APKG card refers to a missing note.');
      }
      final type = types[sourceNote.notetypeId.toString()]!;
      final ord = row['ord'] as int;
      if (ord < 0 || ord >= type.templates.length) {
        throw const FormatException(
          'An APKG card refers to a missing template.',
        );
      }
    }
    return _ApkgSnapshot(types.values.toList(), sourceNotes);
  }

  Future<List<Note>> _compatibleApkgNotes(_ApkgSnapshot snapshot) async {
    final destinationTypes = await getNotetypesByIds(await getAllNotetypeIds());
    final sourceToDestination = <String, Int64>{};
    for (final source in snapshot.types) {
      if (source.name != 'Basic' ||
          source.config.kind !=
              protoNotetype.Notetype_Config_Kind.KIND_NORMAL ||
          source.fieldNames.length != 2 ||
          source.fieldNames[0] != 'Front' ||
          source.fieldNames[1] != 'Back' ||
          source.templates.isEmpty ||
          source.templates.length > 2) {
        throw const FormatException(
          'Only standard Basic note types with templates are supported.',
        );
      }
      final matches = destinationTypes.where((target) {
        if (target.name != 'Basic' ||
            target.isCloze ||
            target.fields.length != source.fieldNames.length ||
            target.templates.length != source.templates.length) {
          return false;
        }
        for (var index = 0; index < source.fieldNames.length; index++) {
          if (target.fields[index].ord != index ||
              target.fields[index].name != source.fieldNames[index]) {
            return false;
          }
        }
        for (var index = 0; index < source.templates.length; index++) {
          final expected = source.templates[index];
          final actual = target.templates[index];
          if (actual.ord != index ||
              actual.config.qFormat != expected.qFormat ||
              actual.config.aFormat != expected.aFormat) {
            return false;
          }
        }
        return true;
      }).toList();
      if (matches.length != 1) {
        throw const FormatException(
          'The destination collection has no compatible Basic note type.',
        );
      }
      sourceToDestination[source.id.toString()] = matches.single.id.value;
    }
    final destinationGuids = <String>{};
    for (final source in snapshot.notes) {
      final destinationId = sourceToDestination[source.notetypeId.toString()];
      final key = '$destinationId\u0000${source.guid}';
      if (!destinationGuids.add(key)) {
        throw const FormatException(
          'The APKG contains duplicate GUIDs for a compatible note type.',
        );
      }
    }
    return [
      for (final source in snapshot.notes)
        Note(
          notetypeId: sourceToDestination[source.notetypeId.toString()]!,
          guid: source.guid,
          tags: source.tags,
          fields: source.fields,
        ),
    ];
  }
}

void _validateApkgTable(
  CommonDatabase database,
  String name,
  List<String> requiredColumns,
) {
  final definitions = database.select(
    "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ?",
    [name],
  );
  if (definitions.length != 1 ||
      (definitions.single['sql'] as String?)?.toUpperCase().contains(
            'CREATE VIRTUAL TABLE',
          ) ==
          true) {
    throw FormatException('The APKG collection table $name is invalid.');
  }
  final columns = database.select('PRAGMA table_info("$name")').toList();
  final ordinaryColumns = columns.map((row) => row['name'] as String).toSet();
  if (!requiredColumns.every(ordinaryColumns.contains) ||
      columns.any(
        (row) =>
            requiredColumns.contains(row['name']) && row['dflt_value'] != null,
      )) {
    throw FormatException('The APKG collection table $name is invalid.');
  }
}

void _validateApkgColumnTypes(
  CommonDatabase database,
  String table,
  Map<String, String> columns,
) {
  for (final entry in columns.entries) {
    if (database
        .select(
          'SELECT 1 FROM "$table" WHERE typeof("${entry.key}") != \'${entry.value}\' LIMIT 1',
        )
        .isNotEmpty) {
      throw const FormatException(
        'The APKG collection has invalid column values.',
      );
    }
  }
}

List<String> _splitApkgFields(String value, int expectedCount) {
  final fields = <String>[];
  var start = 0;
  for (var index = 0; index < value.length; index++) {
    if (value.codeUnitAt(index) != 0x1f) continue;
    if (fields.length >= expectedCount - 1) {
      throw const FormatException('An APKG note has an invalid field count.');
    }
    fields.add(value.substring(start, index));
    start = index + 1;
  }
  fields.add(value.substring(start));
  if (fields.length != expectedCount) {
    throw const FormatException('An APKG note has an invalid field count.');
  }
  return fields;
}

List<String> _splitApkgTags(String value) {
  final tags = <String>[];
  for (final match in RegExp(r'\S+').allMatches(value)) {
    if (tags.length >= _maxApkgTagsPerNote) {
      throw const FormatException('An APKG note has too many tags.');
    }
    tags.add(match[0]!);
  }
  return tags;
}

final class _ApkgType {
  _ApkgType(this.id, this.name, this.config);
  final Int64 id;
  final String name;
  final protoNotetype.Notetype_Config config;
  final List<String> fieldNames = [];
  final List<protoNotetype.Notetype_Template_Config> templates = [];
}

final class _ApkgSourceNote {
  const _ApkgSourceNote(
    this.id,
    this.notetypeId,
    this.guid,
    this.tags,
    this.fields,
  );
  final Object id;
  final Int64 notetypeId;
  final String guid;
  final List<String> tags;
  final List<String> fields;
}

final class _ApkgSnapshot {
  const _ApkgSnapshot(this.types, this.notes);
  final List<_ApkgType> types;
  final List<_ApkgSourceNote> notes;
}
