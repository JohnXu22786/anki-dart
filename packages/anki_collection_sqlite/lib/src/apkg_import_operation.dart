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
  /// Imports a bounded package. Scheduled packages require explicit approval
  /// after read-only conflict checks. The same checks run inside the transaction.
  ///
  /// Only existing note types with matching fields and templates are accepted.
  /// The package's `collection.anki2` compatibility database is never read.
  Future<CollectionApkgImportResult> importApkg(
    List<int> input, {
    required Int64 deckId,
    Future<bool> Function(int cards, int reviews, int duplicates)?
    confirmScheduling,
  }) async {
    final LegacyApkgContents contents;
    try {
      contents = decodeApkg(input);
    } on FormatException catch (error) {
      throw CollectionApkgImportRejectedException(error.message.toString());
    }
    final readSnapshot = _driver.readOnlySnapshot;
    if (readSnapshot == null) {
      throw const PortableIoUnsupported('isolated read-only APKG database');
    }
    // A Legacy2 wrapper can still carry the existing supported schema18.
    // Capture only a prospective read-only receipt now, before any source-read
    // await; never enforce the new guard unless the actual primary is V11.
    _LegacyApkgEntry? legacyEntry;
    _LegacyApkgTargetReceipt? legacyReceipt;
    if (contents.primaryLayout == ApkgPrimaryLayout.legacy2) {
      try {
        legacyEntry = _LegacyApkgEntry.capture(this, deckId);
      } on SqliteException {
        // Only the prospective V11 request uses this receipt; keep the
        // original normalized V18 branch and its real error contract.
      }
    }
    var legacyV11 = false;
    _ApkgSchedule? schedule;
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
        // Only a real ordinary INTEGER version cell can select the new
        // projection. Do not infer legacy from missing normalized tables.
        final versionColumns = database.select('PRAGMA main.table_xinfo(col)');
        final ordinaryVersion = versionColumns
            .where((row) => row['name'] == 'ver' && row['hidden'] == 0)
            .toList();
        if (ordinaryVersion.length == 1) {
          final versions = database.select(
            'SELECT typeof(ver),ver FROM main.col NOT INDEXED LIMIT 2',
          );
          if (versions.length == 1 &&
              versions.single.columnAt(0) == 'integer') {
            final version = versions.single.columnAt(1);
            if (version == 11) {
              if (contents.primaryLayout != ApkgPrimaryLayout.legacy2) {
                _legacyReject('incompatible package layout');
              }
              legacyV11 = true;
              return _readLegacyApkgSnapshot(database);
            }
            if (version != collectionSchemaMaximumVersion &&
                contents.primaryLayout == ApkgPrimaryLayout.legacy2) {
              throw const FormatException(
                'Only current schema 18 APKG collection databases are supported.',
              );
            }
          }
        }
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
        final tables = database.select(
          "SELECT name FROM sqlite_schema WHERE type='table' AND name='revlog' COLLATE NOCASE",
        );
        var scheduled = false;
        if (tables.isNotEmpty) {
          _validateApkgTable(database, 'revlog', ['id']);
          if (database.select('SELECT 1 FROM revlog LIMIT 1').isNotEmpty) {
            scheduled = true;
            if (confirmScheduling == null)
              throw const FormatException(
                'This deck contains review history. Restore a full COLPKG or export without scheduling.',
              );
          }
        }
        final cols = database
            .select("PRAGMA table_info(cards)")
            .map((r) => (r['name'] as String).toLowerCase())
            .toSet();
        final multi =
            cols.contains('did') &&
            database.select('SELECT DISTINCT did FROM cards LIMIT 2').length >
                1;
        if (cols.contains('type') != cols.contains('queue'))
          throw const FormatException('Incomplete APKG scheduling columns.');
        if (cols.contains('type')) {
          _validateApkgTable(database, 'cards', ['type', 'queue']);
          _validateApkgColumnTypes(database, 'cards', {
            'type': 'integer',
            'queue': 'integer',
          });
        }
        if (cols.contains('type') &&
            cols.contains('queue') &&
            database
                .select('SELECT 1 FROM cards WHERE type!=0 OR queue!=0 LIMIT 1')
                .isNotEmpty) {
          scheduled = true;
          if (confirmScheduling == null)
            throw const FormatException(
              'This deck contains scheduling. Restore a full COLPKG or export without scheduling.',
            );
        }
        final parsed = _readApkgSnapshot(database, multi);
        if (scheduled) schedule = _ApkgSchedule.read(database, parsed, this);
        return parsed;
      });
      if (legacyV11) {
        final receipt = _LegacyApkgTargetReceipt.capture(legacyEntry);
        legacyReceipt = receipt;
        if (receipt == null) {
          _legacyReject('destination owner or catalog changed');
        }
        notes = [
          for (final source in snapshot.notes)
            Note(
              notetypeId: receipt.basicId,
              guid: source.guid,
              tags: source.tags,
              fields: source.fields,
            ),
        ];
      } else {
        notes = await _compatibleApkgNotes(snapshot);
      }
    } on FormatException catch (error) {
      throw CollectionApkgImportRejectedException(error.message.toString());
    }
    if (notes.isEmpty) {
      throw const CollectionApkgImportRejectedException(
        'The APKG contains no importable notes.',
      );
    }
    if (contents.mediaFiles.isNotEmpty &&
        _driver.mediaStorage is! CollectionMediaImportStorage) {
      throw const PortableIoUnsupported('atomic collection media import');
    }
    if (legacyV11) {
      if (contents.mediaFiles.isNotEmpty) {
        throw const CollectionApkgImportRejectedException(
          'Legacy APKG: media import is unsupported.',
        );
      }
      final receipt = legacyReceipt!;
      try {
        final result = await _importNotesAtomically(
          notes,
          deckId: deckId,
          rowDeckIds: List.filled(notes.length, deckId),
          dupeResolution: protoImport.CsvMetadata_DupeResolution.PRESERVE,
          matchScope: protoImport.CsvMetadata_MatchScope.NOTETYPE_AND_DECK,
          validateBeforeWrite: () => receipt.validate(this, notes, snapshot),
          requireAllAdded: true,
          beforeCommit: () => receipt.verifyAdded(notes),
        );
        return CollectionApkgImportResult(
          added: result.added,
          updated: result.updated,
          preserved: result.preserved,
          media: 0,
        );
      } on CollectionCsvImportCommittedFlushException catch (error) {
        throw CollectionApkgImportCommittedFlushException(error.cause);
      } on FormatException catch (error) {
        throw CollectionApkgImportRejectedException(error.message.toString());
      } on StateError {
        if (_closing || _connectionClosed || _closed) {
          throw const CollectionApkgImportRejectedException(
            'Legacy APKG: destination owner or catalog changed.',
          );
        }
        rethrow;
      }
    }
    if (_deckStorage.getDeck(deckId)?.configId == null) {
      throw ArgumentError.value(
        deckId,
        'deckId',
        'must identify an existing normal deck',
      );
    }
    final history = schedule;
    final decks = snapshot.deckIds ?? List.filled(notes.length, deckId);
    if (history != null) {
      final duplicates = await _withExternalCollectionMutation(
        () => history.merge(this, notes, decks, write: false),
      );
      if (!await confirmScheduling!(
        history.cards.length,
        history.logs.length,
        duplicates,
      )) {
        throw const ApkgImportCancelled();
      }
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
      final result = await _importNotesAtomically(
        notes,
        deckId: deckId,
        rowDeckIds: decks,
        dupeResolution: history == null
            ? protoImport.CsvMetadata_DupeResolution.UPDATE
            : protoImport.CsvMetadata_DupeResolution.PRESERVE,
        beforeCommit: history == null
            ? null
            : () {
                history.merge(this, notes, decks, write: true);
              },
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

  _ApkgSnapshot _readApkgSnapshot(CommonDatabase database, bool multi) {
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
      // Core 26 exports can retain orphan rows for excluded stock types.
      // Unknown types referenced by an actual note still fail below.
      if (type == null) continue;
      type.fieldNames.add(row['name'] as String);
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
      if (type == null) continue;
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
    final destinations = <Int64, Int64>{};
    final routed = <Int64, Int64>{};
    if (multi) {
      _validateApkgTable(database, 'decks', ['id', 'name']);
      _validateApkgColumnTypes(database, 'decks', {
        'id': 'integer',
        'name': 'text',
      });
      _validateApkgColumnTypes(database, 'cards', {'did': 'integer'});
      final available = csvDecks;
      final seen = <Int64>{};
      final rows = database.select('SELECT id,name FROM decks LIMIT 10001');
      if (rows.length > 10000) throw const FormatException('Too many decks.');
      for (final row in rows) {
        final source = _readInt64(row['id']);
        if (!seen.add(source))
          throw const FormatException('Duplicate deck ID.');
        final name = (row['name'] as String).replaceAll('\x1f', '::');
        final destination = available[name];
        if (destination != null) destinations[source] = destination;
      }
      // Core omits the default deck from unscheduled packages.
      if (!seen.contains(Int64.ONE) && available.containsValue(Int64.ONE))
        destinations[Int64.ONE] = Int64.ONE;
    }
    for (final row in database.select(
      multi
          ? 'SELECT nid AS nid,ord AS ord,did AS did FROM cards LIMIT 200001'
          : 'SELECT nid AS nid, ord AS ord FROM cards LIMIT 200001',
    )) {
      final sourceNote = notesById[_readInt64(row['nid']).toString()];
      if (sourceNote == null) {
        throw const FormatException('An APKG card refers to a missing note.');
      }
      if (multi) {
        final id = _readInt64(row['nid']);
        final target = destinations[_readInt64(row['did'])];
        if (target == null)
          throw const FormatException(
            'Create matching normal decks before importing this package.',
          );
        if (routed.putIfAbsent(id, () => target) != target)
          throw const FormatException(
            'Cards of a single note span multiple decks. Restore a COLPKG instead.',
          );
      }
      final type = types[sourceNote.notetypeId.toString()]!;
      final ord = row['ord'] as int;
      if (ord < 0 ||
          (type.config.kind == protoNotetype.Notetype_Config_Kind.KIND_CLOZE
              ? ord > 499
              : ord >= type.templates.length)) {
        throw const FormatException(
          'An APKG card refers to a missing template.',
        );
      }
    }
    if (multi && routed.length != sourceNotes.length)
      throw const FormatException('Missing package deck assignment.');
    return _ApkgSnapshot(
      types.values.toList(),
      sourceNotes,
      multi ? [for (final note in sourceNotes) routed[note.id]!] : null,
    );
  }

  Future<List<Note>> _compatibleApkgNotes(_ApkgSnapshot snapshot) async {
    final destinationTypes = await getNotetypesByIds(await getAllNotetypeIds());
    final sourceToDestination = <String, Int64>{};
    for (final source in snapshot.types) {
      if (!snapshot.notes.any((note) => note.notetypeId == source.id)) continue;
      if (source.fieldNames.isEmpty || source.templates.isEmpty) {
        throw const FormatException(
          'Package note type has no fields or templates.',
        );
      }
      final matches = destinationTypes.where((target) {
        if (target.name != source.name ||
            target.isCloze !=
                (source.config.kind ==
                    protoNotetype.Notetype_Config_Kind.KIND_CLOZE) ||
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
          'The destination collection has no compatible note type.',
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
    "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = ? COLLATE NOCASE",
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
  final ordinaryColumns = columns
      .map((row) => (row['name'] as String).toLowerCase())
      .toSet();
  if (!requiredColumns.every(
        (name) => ordinaryColumns.contains(name.toLowerCase()),
      ) ||
      columns.any(
        (row) =>
            requiredColumns.any(
              (name) =>
                  name.toLowerCase() == (row['name'] as String).toLowerCase(),
            ) &&
            row['dflt_value'] != null,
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
  _ApkgType(this.id, this.name, this.config) : fieldNames = [], templates = [];
  _ApkgType.legacy(
    this.id,
    this.name,
    this.config,
    List<String> fields,
    List<protoNotetype.Notetype_Template_Config> cards,
  ) : fieldNames = List.unmodifiable(fields),
      templates = List.unmodifiable(cards);
  final Int64 id;
  final String name;
  final protoNotetype.Notetype_Config config;
  final List<String> fieldNames;
  final List<protoNotetype.Notetype_Template_Config> templates;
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
  const _ApkgSnapshot(this.types, this.notes, this.deckIds);
  final List<Int64>? deckIds;
  final List<_ApkgType> types;
  final List<_ApkgSourceNote> notes;
}

final class ApkgImportCancelled implements Exception {
  const ApkgImportCancelled();
}

// The detached source IDs are never inserted as destination note/card IDs.
// History IDs are review timestamps. Reusing one for different data is unsafe.
final class _ApkgSchedule {
  final cards = <(int, Card, String)>[];
  final logs = <List<Object?>>[];
  final _preview = <Int64, (Int64, Int64)?>{};
  static const _columns = 'type,queue,due,ivl,factor,reps,lapses,left,data';
  static const _review = 'ease,ivl,lastIvl,factor,time,type';

  static _ApkgSchedule read(
    CommonDatabase db,
    _ApkgSnapshot snapshot,
    CollectionSqliteStorage target,
  ) {
    final result = _ApkgSchedule();
    final indices = {for (final (i, n) in snapshot.notes.indexed) n.id: i};
    final ids = <Int64>{};
    final keys = <(int, int)>{};
    void integers(String table, String names) {
      final columns = names.split(',');
      _validateApkgTable(db, table, columns);
      _validateApkgColumnTypes(db, table, {
        for (final name in columns) name: 'integer',
      });
    }

    integers('col', 'crt');
    integers(
      'cards',
      'id,nid,did,ord,mod,usn,type,queue,due,ivl,factor,reps,lapses,left,odue,odid,flags',
    );
    _validateApkgTable(db, 'cards', ['data']);
    _validateApkgColumnTypes(db, 'cards', {'data': 'text'});
    final crt = _requiredSigned(
      db.select('SELECT crt FROM col').single.columnAt(0),
      64,
      'crt',
    );
    final now = DateTime.fromMillisecondsSinceEpoch(
      target._nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch,
    );
    if (crt <= 0 || crt > now.millisecondsSinceEpoch ~/ 1000 + 86400)
      throw const FormatException('Invalid APKG creation date.');
    _validateApkgTable(db, 'col', ['conf']);
    _validateApkgTable(db, 'config', ['key', 'val']);
    if (db
        .select(
          "SELECT 1 FROM config WHERE key IN ('rollover','creationOffset','schedVer') AND length(val)>64 LIMIT 1",
        )
        .isNotEmpty)
      throw const FormatException('Invalid timing configuration.');
    // Borrow the snapshot only for the synchronous timing calculation. Its
    // lifetime is owned by readOnlySnapshot; never close or flush it here.
    final sourceStorage = CollectionSqliteStorage._(
      db,
      target._driver,
      target._nowMillis,
      target._options,
    );
    final sourceToday = sourceStorage.timingTodayForNow(now: now).daysElapsed;
    final shift = target.timingTodayForNow(now: now).daysElapsed - sourceToday;
    if (db
        .select(
          "SELECT 1 FROM cards WHERE length(cast(data as blob))>65536 OR type NOT BETWEEN 0 AND 3 OR queue NOT BETWEEN -3 AND 3 OR odid!=0 OR odue!=0 OR due NOT BETWEEN -2147483648 AND 2147483647 LIMIT 1",
        )
        .isNotEmpty)
      throw const FormatException(
        'Invalid or filtered APKG scheduling. Empty filtered decks before export.',
      );
    for (final row in db.select(
      'SELECT id,nid,did,ord,mod,usn,type,queue,due,ivl,factor,reps,lapses,left,odue,odid,flags,data FROM cards',
    )) {
      try {
        final card = _cardFromRow(row);
        final index = indices[card.noteId]!;
        if (!ids.add(card.id) ||
            !keys.add((index, card.templateIdx)) ||
            card.id <= Int64.ZERO)
          throw const FormatException();
        final data = row.columnAt(17) as String;
        if (data.isNotEmpty) {
          final parsed = jsonDecode(data);
          if (parsed is! Map<String, dynamic> ||
              parsed.containsKey('s') != parsed.containsKey('d') ||
              (parsed.containsKey('cd') && parsed['cd'] is! String) ||
              (parsed.containsKey('pos') &&
                  (parsed['pos'] is! int ||
                      (parsed['pos'] as int) < 0 ||
                      (parsed['pos'] as int) > 0xffffffff)) ||
              (parsed.containsKey('lrt') &&
                  (parsed['lrt'] is! int || card.lastReviewTimeSecs == null))) {
            throw const FormatException();
          }
          for (final key in ['s', 'd', 'dr', 'decay']) {
            if (parsed.containsKey(key) &&
                !(_optionalFloat32(parsed[key])?.isFinite ?? false))
              throw const FormatException();
          }
        }
        final q = card.queue;
        if (q.value >= 0 &&
            !(switch (card.ctype) {
              CardType.newCard => q == CardQueue.newCard,
              CardType.review => q == CardQueue.review,
              CardType.learn || CardType.relearn =>
                q == CardQueue.learn || q == CardQueue.dayLearn,
            }))
          throw const FormatException();
        if ((q == CardQueue.learn && !isUnixEpochTimestamp(card.due)) ||
            (q == CardQueue.dayLearn && isUnixEpochTimestamp(card.due))) {
          throw const FormatException();
        }
        final byDay =
            card.ctype == CardType.review ||
            ((card.ctype == CardType.learn || card.ctype == CardType.relearn) &&
                !isUnixEpochTimestamp(card.due));
        final due = card.due + (byDay ? shift : 0);
        if (due < -2147483648 || due > 2147483647)
          throw const FormatException();
        if (card.ctype == CardType.newCard && (due < 0 || due >= 0x7fffffff))
          throw const FormatException();
        result.cards.add((
          index,
          Card.fromProto(card.toProto()..due = due),
          data,
        ));
      } on Object {
        throw const FormatException('Invalid APKG card schedule.');
      }
    }
    integers('revlog', 'id,cid,usn,$_review');
    if (db.select('SELECT count(*) AS n FROM revlog').single['n'] as int >
        500000)
      throw const FormatException('Too many review entries.');
    final seen = <Int64>{};
    for (final row in db.select('SELECT id,cid,$_review FROM revlog')) {
      final id = _readInt64(row.columnAt(0));
      final cid = _readInt64(row.columnAt(1));
      final kind = row.columnAt(7) as int;
      final ease = row.columnAt(2) as int;
      if (!ids.contains(cid) ||
          id <= Int64.ZERO ||
          !seen.add(id) ||
          kind < 0 ||
          kind > 5 ||
          ease < 0 ||
          ease > 4 ||
          (row.columnAt(6) as int) < 0 ||
          (row.columnAt(5) as int) < 0 ||
          (row.columnAt(5) as int) > 65535 ||
          [
            row.columnAt(3),
            row.columnAt(4),
            row.columnAt(6),
          ].cast<int>().any((v) => v < -2147483648 || v > 2147483647))
        throw const FormatException('Invalid APKG review history.');
      result.logs.add([id, cid, for (var i = 2; i < 8; i++) row.columnAt(i)]);
    }
    return result;
  }

  int merge(
    CollectionSqliteStorage storage,
    List<Note> notes,
    List<Int64> decks, {
    required bool write,
  }) {
    final db = storage._database;
    final matches = storage._csvGuidMatches(notes, guidValuesToMatch: null);
    final mapped = <Int64, Int64>{};
    Never conflict(String reason) =>
        throw CollectionApkgImportRejectedException(
          'APKG conflict: $reason. No changes applied.',
        );
    var maxPosition = -1;
    for (final (index, source, data) in cards) {
      final note = notes[index];
      final found = matches[note.notetypeId.toString() + ':' + note.guid] ?? [];
      if (found.length > 1) conflict('ambiguous note GUID');
      if (found.isEmpty) {
        if (write) conflict('missing destination note');
        _preview[source.id] = null;
        continue;
      }
      final nid = found.single.noteId;
      final rows = db.select(
        'SELECT id,did,odid,$_columns,odue FROM cards WHERE nid=? AND ord=?',
        [_toSqlInt64(nid), source.templateIdx],
      );
      if (rows.length != 1 ||
          _readInt64(rows.single['did']) != decks[index] ||
          _readInt64(rows.single['odid']) != Int64.ZERO ||
          rows.single['odue'] != 0)
        conflict('card template or deck mismatch');
      final row = rows.single;
      final id = _readInt64(row['id']);
      mapped[source.id] = id;
      if (write) {
        final prior = _preview[source.id];
        if (prior == null ? note.id != nid : prior != (nid, id))
          conflict('destination changed after preview');
      } else {
        _preview[source.id] = (nid, id);
      }
      final values = [
        source.ctype.value,
        source.queue.value,
        source.due,
        source.interval,
        source.easeFactorRaw,
        source.reps,
        source.lapses,
        source.remainingStepsRaw,
        data,
      ];
      final untouched =
          row['type'] == 0 &&
          row['queue'] == 0 &&
          row['reps'] == 0 &&
          row['ivl'] == 0 &&
          row['factor'] == 0 &&
          row['left'] == 0 &&
          row['lapses'] == 0 &&
          (row['data'] == '' || row['data'] == '{}');
      final created = write && _preview[source.id] == null;
      if (!created &&
          source.ctype == CardType.newCard &&
          row['due'] != source.due)
        conflict('new card position differs');
      if (!untouched &&
          (!List.generate(
                8,
                (i) => row.columnAt(i + 3) == values[i],
              ).every((v) => v) ||
              !_sameApkgData(row['data'] as String, data))) {
        conflict('existing study progress differs');
      }
      if (write && untouched) {
        if (source.ctype == CardType.newCard)
          maxPosition = max(maxPosition, source.due);
        db.execute(
          "UPDATE cards SET type=?,queue=?,due=?,ivl=?,factor=?,reps=?,lapses=?,left=?,data=?,mod=?,usn=-1 WHERE id=?",
          [
            ...values,
            (storage._nowMillis?.call() ??
                    DateTime.now().millisecondsSinceEpoch) ~/
                1000,
            _toSqlInt64(id),
          ],
        );
      }
    }
    if (write &&
        maxPosition >= 0 &&
        maxPosition >=
            (storage.readCollectionConfigInt64('nextPos')?.toInt() ?? 0)) {
      storage._setOperationConfig(
        'nextPos',
        jsonEncode(maxPosition + 1),
        storage._nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch,
      );
    }
    var duplicates = 0;
    for (final log in logs) {
      final id = _toSqlInt64(log[0] as Int64);
      final target = mapped[log[1]];
      final existing = db.select('SELECT cid,$_review FROM revlog WHERE id=?', [
        id,
      ]);
      if (existing.isNotEmpty) {
        final row = existing.single;
        if (target != _readInt64(row['cid']) ||
            [
              for (var i = 2; i < 8; i++) row.columnAt(i - 1) != log[i],
            ].contains(true))
          conflict('review timestamp already used');
        duplicates++;
      } else if (write) {
        db.execute(
          'INSERT INTO revlog(id,cid,usn,$_review) VALUES(?,?,-1,?,?,?,?,?,?)',
          [id, _toSqlInt64(target!), ...log.skip(2)],
        );
      }
    }
    return duplicates;
  }
}

bool _sameApkgData(String a, String b) {
  if (a == b) return true;
  bool same(Object? left, Object? right) {
    if (left is Map && right is Map)
      return left.length == right.length &&
          left.keys.every(
            (key) => right.containsKey(key) && same(left[key], right[key]),
          );
    if (left is List && right is List)
      return left.length == right.length &&
          left.asMap().entries.every((e) => same(e.value, right[e.key]));
    return left == right;
  }

  try {
    return same(
      jsonDecode(a.isEmpty ? '{}' : a),
      jsonDecode(b.isEmpty ? '{}' : b),
    );
  } on FormatException {
    return false;
  }
}
