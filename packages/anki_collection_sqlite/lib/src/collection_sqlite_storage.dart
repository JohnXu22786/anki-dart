// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as backendModels;
import 'package:anki_backend_storage/anki_backend_storage.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as protoDeck;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as protoConfig;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as protoNotetype;
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    as protoCollection;
import 'package:anki_backend_protocol/anki/import_export.pbenum.dart'
    as protoImport;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as protoScheduler;
import 'package:anki_collection_schema/anki_collection_schema.dart';
import 'package:anki_scheduler_timing/anki_scheduler_timing.dart';
import 'package:anki_search_sql/anki_search_sql.dart';
import 'package:anki_search_parser/anki_search_parser.dart' as searchParser;
import 'package:fixnum/fixnum.dart';
import 'package:crypto/crypto.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:protobuf/protobuf.dart';
import 'package:sqlite3/common.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'card_data_functions.dart';
import 'fnvhash.dart';
import 'fsrs_retrievability_functions.dart';
import 'fsrs_short_term_settings.dart';
import 'fsrs_variable_function.dart';
import 'lossless_json.dart';
import 'process_text.dart';
import 'regex_functions.dart';
import 'search_executor.dart';
import 'unicase_collation.dart';
import 'deck_tree.dart';
import 'note_update.dart';
import 'core_random_position.dart';
import 'add_note.dart';
import 'text_export.dart';
import 'portable_package_io.dart';
import 'intraday_learning_candidate.dart';
import 'due_card_candidate.dart';
import 'due_card_history_card.dart';
import 'new_card_candidate.dart';
import 'apkg_package_builder.dart';
import 'apkg_import.dart';
import 'apkg_exporter.dart';
import 'local_csv_import.dart' show CsvDestinationError;

part 'legacy_collection_migrations.dart';
part 'apkg_export_operation.dart';
part 'apkg_import_operation.dart';
part 'database_check.dart';
part 'csv_import.dart';

final class _SqliteTemplateRawSnapshot {
  _SqliteTemplateRawSnapshot(Map<String, List<List<String>>> rows)
    : rows = Map.unmodifiable({
        for (final entry in rows.entries)
          entry.key: List<List<String>>.unmodifiable(
            entry.value.map((row) => List<String>.unmodifiable(row)),
          ),
      });

  final Map<String, List<List<String>>> rows;
  String get encoded => jsonEncode(rows);
  bool sameAs(_SqliteTemplateRawSnapshot other) => encoded == other.encoded;
}

/// Exact field-structure authority issued by the physical owning SQLite
/// connection. It is separate from note content and template format history.
final class SqliteFieldStructureSource {
  SqliteFieldStructureSource._(
    this._owner,
    this.id,
    List<List<String>> fields,
    this._kind,
    this._version,
    this._identity,
  ) : _fields = List.unmodifiable(
        fields.map((row) => List<String>.unmodifiable(row)),
      );

  final CollectionSqliteStorage _owner;
  final Int64 id;
  final List<List<String>> _fields;
  final protoNotetype.Notetype_Config_Kind _kind;
  final Int64 _version;
  final Object _identity;

  /// Advisory in-memory check only. The real write must recheck raw fields and
  /// the actual data_version while holding its own transaction.
  bool get isCurrent =>
      _owner.ordinaryNoteSourceUsable &&
      !_owner._closing &&
      !_owner._connectionClosed &&
      !_owner._closed &&
      identical(_owner._fieldStructureIdentities[id], _identity);

  bool sameSourceAs(SqliteFieldStructureSource other) =>
      identical(_owner, other._owner) &&
      id == other.id &&
      identical(_identity, other._identity) &&
      _version == other._version &&
      _kind == other._kind &&
      jsonEncode(_fields) == jsonEncode(other._fields);
}

/// The non-staging media fallback may already have published this exact
/// candidate. Its outcome is not permission to resend or delete the file.
final class SqliteEditorImageUnconfirmed implements Exception {
  const SqliteEditorImageUnconfirmed(
    this.filename,
    this.publishedKnown,
    this.cause,
    this.stack,
  );
  final String filename;
  final bool publishedKnown;
  final Object cause;
  final StackTrace stack;
  @override
  String toString() => 'The editor image publication requires inspection.';
}

/// A guarded editor operation may have committed or failed to release its
/// SQL transaction. A confirmed committed note ID is never added again.
final class SqliteEditorFieldMutationUnconfirmed implements Exception {
  const SqliteEditorFieldMutationUnconfirmed(
    this.cause,
    this.stack, {
    required this.sqlCommitted,
    this.releaseFailure,
    this.releaseStack,
  });
  final Object cause;
  final StackTrace stack;
  final bool sqlCommitted;
  final Object? releaseFailure;
  final StackTrace? releaseStack;
  @override
  String toString() => 'The editor operation is unconfirmed. $cause';
}

/// Exact original readable editor note identity for conversion only. It
/// authorizes no ordinary note save or media write.
final class SqliteEditorNoteIdentitySource {
  SqliteEditorNoteIdentitySource._(
    this._owner,
    Note note,
    this._raw,
    this._cards,
    this._identity,
    this.fieldStructure,
  ) : _note = copyNote(note);
  final CollectionSqliteStorage _owner;
  final Note _note;
  final _OrdinaryNoteRaw _raw;
  final _OrdinaryCardHistory _cards;
  final Object _identity;
  final SqliteFieldStructureSource fieldStructure;

  void _verifyLocked(CollectionSqliteStorage owner, Int64 id) {
    if (!identical(_owner, owner) ||
        id != _note.id ||
        !identical(owner._ordinaryNoteIdentities[id], _identity)) {
      throw StateError('The original editor note identity changed.');
    }
    owner._verifyFieldStructureLocked(fieldStructure);
    if (!owner._ordinaryNoteRaw(id, _note.notetypeId).sameAs(_raw) ||
        !owner._ordinaryCardHistory(id).sameAs(_cards)) {
      throw StateError('The original editor note or card history changed.');
    }
  }
}

/// True SQL-committed original Add identity. Recovery verifies this exact
/// row and card history; an ID alone can never authorize a second write.
final class SqliteGuardedAddReceipt {
  SqliteGuardedAddReceipt._(
    this._owner,
    Note note,
    this._raw,
    this._cards,
    this._identity,
    this.fieldStructure,
    this.cardCount,
  ) : _note = copyNote(note);
  final CollectionSqliteStorage _owner;
  final Note _note;
  final _OrdinaryNoteRaw _raw;
  final _OrdinaryCardHistory _cards;
  final Object _identity;
  final SqliteFieldStructureSource fieldStructure;
  final int cardCount;
  Int64 get noteId => _note.id;

  void _verifyLocked(CollectionSqliteStorage owner) {
    if (!identical(owner, _owner) ||
        !identical(owner._ordinaryNoteIdentities[noteId], _identity)) {
      throw StateError('The original committed draft note changed.');
    }
    owner._verifyFieldStructureLocked(fieldStructure);
    if (!owner._ordinaryNoteRaw(noteId, _note.notetypeId).sameAs(_raw) ||
        !owner._ordinaryCardHistory(noteId).sameAs(_cards)) {
      throw StateError('The original committed draft rows changed.');
    }
  }
}

/// Exact source/target field and template identities, and the actual selected
/// note/card preimages of one user-confirmed conversion.
final class SqliteFieldConversionSource {
  SqliteFieldConversionSource._(
    this._owner,
    this.sourceType,
    this.targetType,
    this.schema,
    Map<Int64, (Note, _OrdinaryNoteRaw, _OrdinaryCardHistory, Object)> notes,
  ) : _notes = Map.unmodifiable(notes);

  final CollectionSqliteStorage _owner;
  final SqliteTemplateEditorSource sourceType;
  final SqliteTemplateEditorSource targetType;
  final Int64 schema;
  final Map<Int64, (Note, _OrdinaryNoteRaw, _OrdinaryCardHistory, Object)>
  _notes;

  List<Note> get notes =>
      List.unmodifiable(_notes.values.map((row) => copyNote(row.$1)));

  void _verifyTypes(
    CollectionSqliteStorage owner,
    void Function() verifyOwner,
  ) {
    owner._verifyFieldCallback(verifyOwner);
    if (!identical(owner, _owner)) {
      throw StateError('The conversion source or target owner changed.');
    }
    void verifyType(SqliteTemplateEditorSource expected) {
      owner._verifyFieldStructureLocked(expected.fieldStructure);
      final actual = owner._templateEditorRaw(expected.id);
      // Mapping binds the ordered names/ordinals and stable template IDs,
      // not unrelated CSS, format or modification-clock editing.
      List<Object> identities(_SqliteTemplateRawSnapshot source) => [
        for (final row in source.rows['templates']!)
          (() {
            if (row[row.length - 2] != 'blob') {
              throw StateError(
                'The conversion template identity storage changed.',
              );
            }
            final config = protoNotetype.Notetype_Template_Config.fromBuffer(
              owner._templateUnhex(row.last),
            );
            return [...row.sublist(0, 6), config.hasId(), config.id.toString()];
          })(),
      ];
      if (jsonEncode(identities(expected._raw)) !=
          jsonEncode(identities(actual))) {
        throw StateError('The conversion template identity changed.');
      }
    }

    verifyType(sourceType);
    verifyType(targetType);
  }

  void _verifyNote(
    CollectionSqliteStorage owner,
    Note expected,
    void Function() verifyOwner,
  ) {
    _verifyTypes(owner, verifyOwner);
    final before = _notes[expected.id];
    if (before == null ||
        !identical(owner._ordinaryNoteIdentities[expected.id], before.$4) ||
        !owner._sameBytes(
          before.$1.toProto().writeToBuffer(),
          expected.toProto().writeToBuffer(),
        ) ||
        !owner
            ._ordinaryNoteRaw(expected.id, expected.notetypeId)
            .sameAs(before.$2) ||
        !owner._ordinaryCardHistory(expected.id).sameAs(before.$3) ||
        owner.editorSchema != schema) {
      throw StateError('The selected conversion note or card history changed.');
    }
  }
}

/// Field-identity authority for an existing user-facing editor action. The
/// private captured sources cannot be manufactured from current labels.
final class SqliteEditorFieldAdmission {
  SqliteEditorFieldAdmission({
    required Iterable<SqliteFieldStructureSource> sources,
    required this.verifyOwner,
  }) : _sources = List.unmodifiable(sources);

  final List<SqliteFieldStructureSource> _sources;
  final void Function() verifyOwner;

  void _verify(CollectionSqliteStorage owner, Iterable<Int64> requiredIds) {
    owner._verifyFieldCallback(verifyOwner);
    final actual = _sources.map((source) => source.id).toSet();
    final expected = requiredIds.toSet();
    if (actual.length != _sources.length ||
        actual.length != expected.length ||
        !actual.containsAll(expected)) {
      throw StateError('The editor field sources do not match the action.');
    }
    for (final source in _sources) {
      owner._verifyFieldStructureLocked(source);
    }
  }
}

/// Immutable source of one ordinary existing-note editor. The physical row,
/// ordered field configuration, observed connection version and identity token
/// are captured on the owning storage; caller-supplied models are not receipts.
final class SqliteOrdinaryNoteSource {
  SqliteOrdinaryNoteSource._(
    this._owner,
    Note note,
    Notetype type,
    this._raw,
    this._cards,
    this._sideRows,
    this._identity,
    this.fieldStructure,
  ) : _note = copyNote(note),
      _type = Notetype.fromProto(type.toProto().deepCopy());

  final CollectionSqliteStorage _owner;
  final Note _note;
  final Notetype _type;
  final _OrdinaryNoteRaw _raw;
  final _OrdinaryCardHistory _cards;
  final _OrdinaryNoteSideRows? _sideRows;
  final Object _identity;
  final SqliteFieldStructureSource fieldStructure;

  Note get note => copyNote(_note);
  Notetype get notetype => Notetype.fromProto(_type.toProto().deepCopy());
}

/// The ordinary editor's actual readable content, captured under the same
/// owner and storage transaction as its optional write authorization.
final class SqliteOrdinaryNoteEditorRead {
  SqliteOrdinaryNoteEditorRead._(
    Note note,
    Notetype type,
    Iterable<Notetype> types,
    Iterable<String> availableTags,
    this.source,
    this.fieldStructure,
    this.noteIdentity,
  ) : _note = copyNote(note),
      _type = Notetype.fromProto(type.toProto().deepCopy()),
      _types = List.unmodifiable(
        types.map((type) => type.toProto().deepCopy()),
      ),
      availableTags = List.unmodifiable(availableTags);
  final Note _note;
  final Notetype _type;
  final List<protoNotetype.Notetype> _types;
  final List<String> availableTags;
  final SqliteOrdinaryNoteSource? source;
  final SqliteFieldStructureSource? fieldStructure;
  final SqliteEditorNoteIdentitySource? noteIdentity;

  Note get note => copyNote(_note);
  Notetype get notetype => Notetype.fromProto(_type.toProto().deepCopy());
  List<Notetype> get notetypes => List.unmodifiable(
    _types.map((type) => Notetype.fromProto(type.deepCopy())),
  );
}

final class _OrdinaryNoteRaw {
  _OrdinaryNoteRaw(
    List<String> row,
    List<List<String>> fields,
    this.kind,
    this.version,
  ) : row = List.unmodifiable(row),
      fields = List.unmodifiable(fields.map(List<String>.unmodifiable));

  final List<String> row;
  final List<List<String>> fields;
  final protoNotetype.Notetype_Config_Kind kind;
  final Int64 version;

  bool sameFields(_OrdinaryNoteRaw other) =>
      kind == other.kind && jsonEncode(fields) == jsonEncode(other.fields);
  bool sameAs(_OrdinaryNoteRaw other) =>
      version == other.version &&
      sameFields(other) &&
      jsonEncode(row) == jsonEncode(other.row);
}

final class _OrdinaryCardHistory {
  const _OrdinaryCardHistory(this.cards, this.revlog);
  final List<List<String>> cards;
  final List<List<String>> revlog;
  bool sameAs(_OrdinaryCardHistory other) =>
      jsonEncode(cards) == jsonEncode(other.cards) &&
      jsonEncode(revlog) == jsonEncode(other.revlog);
}

/// This transaction/readback failed after its outcome became uncertain.
/// The originating editor must reopen; it must not send its old draft again.
final class SqliteOrdinaryNoteUnconfirmed implements Exception {
  const SqliteOrdinaryNoteUnconfirmed(
    this.cause,
    this.stack, {
    this.releaseFailure,
    this.releaseStack,
  });
  final Object cause;
  final StackTrace stack;
  final Object? releaseFailure;
  final StackTrace? releaseStack;
}

/// A readable old document cannot be authorized for an ordinary write.
final class SqliteOrdinaryNoteSourceUnsupported extends StateError {
  SqliteOrdinaryNoteSourceUnsupported(super.message);
}

final class _OrdinaryDigestSink implements Sink<Digest> {
  Digest? result;
  @override
  void add(Digest value) {
    if (result != null) throw StateError('Duplicate ordinary note digest.');
    result = value;
  }

  @override
  void close() {}
}

final class _OrdinaryNoteSideRows {
  const _OrdinaryNoteSideRows(
    this.tags,
    this.config,
    this.col,
    this.tagCount,
    this.tagDigest,
    this.otherTagCount,
    this.otherTagDigest,
  );
  final List<List<String>> tags;
  final List<List<String>> config;
  final List<List<String>> col;
  final int tagCount;
  final String tagDigest;
  final int otherTagCount;
  final String otherTagDigest;
  bool sameAs(_OrdinaryNoteSideRows other) =>
      tagCount == other.tagCount &&
      tagDigest == other.tagDigest &&
      otherTagCount == other.otherTagCount &&
      otherTagDigest == other.otherTagDigest &&
      jsonEncode(tags) == jsonEncode(other.tags) &&
      jsonEncode(config) == jsonEncode(other.config) &&
      jsonEncode(col) == jsonEncode(other.col);
}

final class _OrdinaryNoteReplayChange {
  const _OrdinaryNoteReplayChange(
    this.forward,
    this.inverse,
    this.before,
    this.after,
    this.beforeCards,
    this.afterCards,
    this.beforeSideRows,
    this.afterSideRows,
    this.step,
  );
  final Changeset forward;
  final Changeset inverse;
  final _OrdinaryNoteRaw before;
  final _OrdinaryNoteRaw after;
  final _OrdinaryCardHistory beforeCards;
  final _OrdinaryCardHistory afterCards;
  final _OrdinaryNoteSideRows beforeSideRows;
  final _OrdinaryNoteSideRows afterSideRows;
  final _ExistingNoteUpdateUndoStep step;
}

final class SqliteOrdinaryNoteSaveAdmission {
  SqliteOrdinaryNoteSaveAdmission({
    required this.source,
    required this.verifyOwner,
    this.allowEditorMedia = false,
  });

  final SqliteOrdinaryNoteSource source;
  final void Function() verifyOwner;
  final bool allowEditorMedia;
  bool _attempted = false;
  bool _committed = false;
  bool _uncertain = false;
  _OrdinaryNoteRaw? _after;
  _OrdinaryCardHistory? _beforeCards;
  _OrdinaryCardHistory? _afterCards;
  _OrdinaryNoteSideRows? _beforeSideRows;
  _OrdinaryNoteSideRows? _afterSideRows;
  List<String> _addedTags = const [];

  bool get persistenceUnconfirmed => _uncertain;
  bool get committed => _committed;
  bool matchesReadback(SqliteOrdinaryNoteSource actual) =>
      identical(actual._owner, source._owner) &&
      actual._note.id == source._note.id &&
      actual._note.notetypeId == source._note.notetypeId &&
      actual._raw.sameAs(_after ?? source._raw) &&
      identical(
        actual._owner._ordinaryNoteIdentities[actual._note.id],
        actual._identity,
      ) &&
      actual._owner.ordinaryNoteSourceUsable &&
      source.fieldStructure.sameSourceAs(actual.fieldStructure) &&
      (_afterCards ?? _beforeCards)?.sameAs(actual._cards) == true &&
      (_afterSideRows == null ||
          (actual._sideRows != null &&
              _afterSideRows!.sameAs(actual._sideRows)));

  void _verifyOwner(CollectionSqliteStorage owner) {
    verifyOwner();
    if (!owner.ordinaryNoteSourceUsable ||
        !source.fieldStructure.isCurrent ||
        !identical(source._owner, owner) ||
        !identical(
          owner._ordinaryNoteIdentities[source._note.id],
          source._identity,
        )) {
      throw StateError('The note editor source changed; reopen before saving.');
    }
  }

  void _verifyBeforeWrite(CollectionSqliteStorage owner, Note edited) {
    _verifyOwner(owner);
    owner._verifyFieldStructureLocked(source.fieldStructure);
    if (owner._database.autocommit ||
        edited.id != source._note.id ||
        edited.guid != source._note.guid ||
        edited.notetypeId != source._note.notetypeId ||
        edited.fields.length != source._note.fields.length ||
        !owner
            ._ordinaryNoteRaw(edited.id, edited.notetypeId)
            .sameAs(source._raw)) {
      throw StateError('The note or its fields changed; reopen before saving.');
    }
    verifyOwner();
  }

  void _verifyOriginal(CollectionSqliteStorage owner, Note original) {
    _verifyBeforeWrite(owner, original);
    if (!owner._sameBytes(
      original.toProto().writeToBuffer(),
      source._note.toProto().writeToBuffer(),
    )) {
      throw StateError('The original note changed; reopen before saving.');
    }
    _beforeCards = owner._ordinaryCardHistory(original.id);
  }

  void _beginWrite(CollectionSqliteStorage owner, Note edited, Notetype type) {
    _verifyBeforeWrite(owner, edited);
    owner._verifyOrdinaryNoteFieldShape(source._raw, type);
    owner._verifyOrdinaryNoteWriteSchema();
    if (_beforeCards == null ||
        !owner._ordinaryCardHistory(edited.id).sameAs(_beforeCards!)) {
      throw StateError('The original note card history changed before saving.');
    }
    _beforeSideRows = owner._ordinaryNoteSideRows();
    if (_attempted) throw StateError('The note editor admission was consumed.');
    _attempted = true;
  }

  void _captureAfterWrite(
    CollectionSqliteStorage owner,
    Note edited,
    List<Card> addedCards,
    List<String> addedTags,
  ) {
    _verifyOwner(owner);
    if (!_attempted || owner._database.autocommit) {
      throw StateError('Ordinary note write escaped its transaction.');
    }
    final after = owner._ordinaryNoteRaw(edited.id, edited.notetypeId);
    owner._verifyOrdinaryNotePost(source._raw, after, edited);
    final afterCards = owner._ordinaryCardHistory(edited.id);
    owner._verifyOrdinaryCardHistory(_beforeCards!, afterCards, addedCards);
    _afterCards = afterCards;
    _addedTags = List.unmodifiable(addedTags);
    _afterSideRows = owner._ordinaryNoteSideRows(touchedTags: _addedTags);
    _after = after;
    verifyOwner();
  }

  void _verifyBeforeCommit(CollectionSqliteStorage owner, Note edited) {
    _verifyOwner(owner);
    if (!_attempted ||
        owner._database.autocommit ||
        _after == null ||
        _afterCards == null ||
        _afterSideRows == null ||
        !owner._ordinaryNoteRaw(edited.id, edited.notetypeId).sameAs(_after!) ||
        !owner._ordinaryCardHistory(edited.id).sameAs(_afterCards!) ||
        !owner
            ._ordinaryNoteSideRows(touchedTags: _addedTags)
            .sameAs(_afterSideRows!)) {
      throw StateError('Ordinary note changed before commit.');
    }
    verifyOwner();
  }
}

/// A source read could not release its exclusive lock. This owner cannot
/// issue or reuse template write capabilities until it has actually closed.
final class SqliteTemplateSourceUnconfirmed implements Exception {
  const SqliteTemplateSourceUnconfirmed(
    this.primary,
    this.release,
    this.releaseStack,
  );
  final Object? primary;
  final Object release;
  final StackTrace releaseStack;
  @override
  String toString() =>
      'The template source read lock could not be confirmed closed. '
      'Close and reopen the collection before editing. '
      'Original error: $primary; lock release error: $release';
}

/// The immutable physical and typed source captured by this SQLite owner.
/// Its constructor and raw bytes are private to the collection adapter.
final class SqliteTemplateEditorSource {
  SqliteTemplateEditorSource._(
    this._owner,
    this.id,
    List<int> wire,
    this._raw,
    this.fieldStructure,
  ) : _wire = List<int>.unmodifiable(wire);

  final CollectionSqliteStorage _owner;
  final Int64 id;
  final List<int> _wire;
  final _SqliteTemplateRawSnapshot _raw;
  final SqliteFieldStructureSource fieldStructure;

  Notetype get notetype =>
      Notetype.fromProto(protoNotetype.Notetype.fromBuffer(_wire));

  bool sameSourceAs(SqliteTemplateEditorSource other) =>
      identical(_owner, other._owner) &&
      id == other.id &&
      fieldStructure.sameSourceAs(other.fieldStructure) &&
      _raw.sameAs(other._raw) &&
      _owner._sameBytes(_wire, other._wire);
}

/// A field rename may have committed or its actual transaction could not
/// be confirmed released. The old owner must not issue another write receipt.
final class SqliteFieldRenameUnconfirmed implements Exception {
  const SqliteFieldRenameUnconfirmed(
    this.cause,
    this.stack, {
    this.releaseFailure,
    this.releaseStack,
  });
  final Object cause;
  final StackTrace stack;
  final Object? releaseFailure;
  final StackTrace? releaseStack;
  @override
  String toString() =>
      'The field rename is unconfirmed. Close and reopen the collection. $cause';
}

final class _FieldRenameReplay {
  _FieldRenameReplay({
    required this.id,
    required this.before,
    required this.after,
    required List<List<String>> colBefore,
    required List<List<String>> colAfter,
    required this.forward,
    required this.inverse,
    required Set<String> changedKeys,
  }) : colBefore = List.unmodifiable(colBefore.map(List<String>.unmodifiable)),
       colAfter = List.unmodifiable(colAfter.map(List<String>.unmodifiable)),
       changedKeys = Set.unmodifiable(changedKeys);

  final Int64 id;
  final _SqliteTemplateRawSnapshot before;
  final _SqliteTemplateRawSnapshot after;
  final List<List<String>> colBefore;
  final List<List<String>> colAfter;
  final Changeset forward;
  final Changeset inverse;
  final Set<String> changedKeys;
}

/// A specialized ordinary template mutation admission. The source cannot be
/// constructed from a caller-supplied model or substituted after admission.
final class SqliteTemplateSaveAdmission {
  SqliteTemplateSaveAdmission({
    required this.source,
    required this.verifyOwner,
    required this.onMutationAttempted,
  });

  final SqliteTemplateEditorSource source;
  final void Function() verifyOwner;
  final void Function() onMutationAttempted;
  _SqliteTemplateRawSnapshot? _afterRaw;
  bool _mutationAttempted = false;

  bool matchesCommittedReadback(SqliteTemplateEditorSource actual) =>
      identical(source._owner, actual._owner) &&
      source.id == actual.id &&
      source.fieldStructure.sameSourceAs(actual.fieldStructure) &&
      _mutationAttempted &&
      _afterRaw != null &&
      _afterRaw!.sameAs(actual._raw);

  void _checkSource(CollectionSqliteStorage owner, Notetype expected) {
    verifyOwner();
    if (!owner.templateEditorSourceUsable ||
        !source.fieldStructure.isCurrent ||
        !identical(source._owner, owner) ||
        source.id != expected.id.value ||
        !owner._sameBytes(source._wire, expected.toProto().writeToBuffer())) {
      throw StateError('The template editor source changed.');
    }
  }

  void _verifyBeforeWrite(CollectionSqliteStorage owner, Notetype expected) {
    _checkSource(owner, expected);
    owner._verifyFieldStructureLocked(source.fieldStructure);
    if (owner._database.autocommit ||
        !owner._templateEditorRaw(source.id).sameAs(source._raw)) {
      throw StateError('The note type changed; reload before saving.');
    }
    verifyOwner();
  }

  void _beginWrite(CollectionSqliteStorage owner, Notetype expected) {
    _verifyBeforeWrite(owner, expected);
    owner._verifyTemplateRawTyped(
      source._raw,
      expected,
      canonicalRewrite: true,
    );
    if (_mutationAttempted) {
      throw StateError('Template mutation admission was already used.');
    }
    _mutationAttempted = true;
    onMutationAttempted();
  }

  Future<void> _captureAfterWrite(
    CollectionSqliteStorage owner,
    Notetype planned,
  ) async {
    verifyOwner();
    if (!_mutationAttempted || owner._database.autocommit) {
      throw StateError('Template mutation escaped its transaction.');
    }
    final expectedRaw = owner._templateExpectedAfter(source._raw, planned);
    final actualRaw = owner._templateEditorRaw(source.id);
    if (!actualRaw.sameAs(expectedRaw)) {
      throw StateError('Template mutation changed unrequested physical rows.');
    }
    final types = await owner.getNotetypesByIds([NotetypeId(source.id)]);
    verifyOwner();
    if (owner._database.autocommit ||
        !owner._templateEditorRaw(source.id).sameAs(expectedRaw) ||
        types.length != 1 ||
        !owner._sameBytes(
          types.single.toProto().writeToBuffer(),
          planned.toProto().writeToBuffer(),
        )) {
      throw StateError('Template mutation did not match its expected type.');
    }
    owner._verifyTemplateRawTyped(
      actualRaw,
      types.single,
      canonicalRewrite: true,
    );
    // Retain only the proved expected after-image, not whatever a trigger or
    // a stale writer happened to leave in the database.
    _afterRaw = expectedRaw;
    verifyOwner();
  }

  void _verifyBeforeCommit(CollectionSqliteStorage owner) {
    verifyOwner();
    owner._verifyFieldStructureLocked(source.fieldStructure);
    if (owner._database.autocommit ||
        !_mutationAttempted ||
        _afterRaw == null ||
        !owner._templateEditorRaw(source.id).sameAs(_afterRaw!)) {
      throw StateError('Template mutation changed before commit.');
    }
    verifyOwner();
  }
}

final class UnsafeClozeConversion extends StateError {
  UnsafeClozeConversion()
    : super('The selected note type cannot preserve all cloze card histories.');
}

final class ImportDeckOverrideConflict extends FormatException {
  const ImportDeckOverrideConflict(this.row, this.deck)
    : super('Conflicting template deck override');
  final int row;
  final String deck;
}

const _preparedStatementCacheCapacity = 50;
final _collectionUndoOperationZoneKey = Object();
final _externalCollectionMutationZoneKey = Object();
final _closeMigrationMutationZoneKey = Object();
// Carries answerCard's snapshot through existing apply helpers to the
// transaction's prepare check without changing their public signatures.
final _answerCardExpectedSnapshotZoneKey = Object();
final _answerDeckStatsInputZoneKey = Object();
final _answerSiblingBuryInputZoneKey = Object();

final class _AnswerDeckStatsInput {
  const _AnswerDeckStatsInput({
    required this.daysElapsed,
    required this.millisecondsTaken,
    required this.usn,
  });

  final int daysElapsed;
  final int millisecondsTaken;
  final int usn;
}

final class _AnswerSiblingBuryInput {
  const _AnswerSiblingBuryInput({
    required this.buryNew,
    required this.buryReviews,
    required this.buryDayLearning,
    required this.usn,
  });

  final bool buryNew;
  final bool buryReviews;
  final bool buryDayLearning;
  final int usn;
}

/// Exact savedFilters row snapshot. Absence differs from a stored JSON null;
/// malformed data cannot authorize a rewrite of the collection preference.
final class BrowserSavedSearchConfigSnapshot {
  BrowserSavedSearchConfigSnapshot._(
    this._owner,
    Map<String, String> values,
    this._raw,
    this._usn,
    this._mtimeSecs,
  ) : values = Map.unmodifiable(values);

  final Object _owner;
  final Map<String, String> values;
  final List<int>? _raw; // Present values must have SQLite storage class BLOB.
  final int? _usn;
  final Int64? _mtimeSecs;
  bool get present => _raw != null;

  bool sameAs(BrowserSavedSearchConfigSnapshot other) =>
      identical(_owner, other._owner) &&
      _usn == other._usn &&
      _mtimeSecs == other._mtimeSecs &&
      _sameSavedFilterBytes(_raw, other._raw);
}

enum BrowserSavedSearchConfigWrite { stale, unchanged, written, unconfirmed }

bool _sameSavedFilterMap(Map<String, String> left, Map<String, String> right) =>
    left.length == right.length &&
    left.entries.every((entry) => right[entry.key] == entry.value);

bool _sameSavedFilterBytes(List<int>? left, List<int>? right) {
  if (left == null || right == null) return left == right;
  if (left.length != right.length) return false;
  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) return false;
  }
  return true;
}

/// Parses only the persisted savedFilters object-of-strings grammar. Unlike
/// jsonDecode of an entire object, this refuses duplicate decoded keys rather
/// than silently discarding an earlier entry. JSON string escape semantics
/// still come from the standard decoder; legal JSON whitespace is accepted.
Map<String, String> _parseSavedFilterBlob(List<int> bytes) {
  const error = FormatException('Invalid saved search config');
  if (bytes.length >= 3 &&
      bytes[0] == 0xef &&
      bytes[1] == 0xbb &&
      bytes[2] == 0xbf) {
    throw error;
  }
  final source = utf8.decode(bytes);
  var offset = 0;
  void whitespace() {
    while (offset < source.length &&
        const [0x20, 0x09, 0x0a, 0x0d].contains(source.codeUnitAt(offset))) {
      offset++;
    }
  }

  bool take(int code) {
    whitespace();
    if (offset >= source.length || source.codeUnitAt(offset) != code) {
      return false;
    }
    offset++;
    return true;
  }

  String string() {
    whitespace();
    final start = offset;
    if (offset >= source.length || source.codeUnitAt(offset++) != 0x22) {
      throw error;
    }
    while (offset < source.length) {
      final code = source.codeUnitAt(offset++);
      if (code == 0x5c) {
        if (offset >= source.length) throw error;
        offset++;
      } else if (code == 0x22) {
        final decoded = jsonDecode(source.substring(start, offset));
        if (decoded is! String) throw error;
        return decoded;
      }
    }
    throw error;
  }

  if (!take(0x7b)) throw error;
  final values = <String, String>{};
  if (!take(0x7d)) {
    while (true) {
      final key = string();
      if (values.containsKey(key) || !take(0x3a)) throw error;
      values[key] = string();
      if (take(0x7d)) break;
      if (!take(0x2c)) throw error;
    }
  }
  whitespace();
  if (offset != source.length) throw error;
  return values;
}

/// Read-only result of computing FSRS parameters for one deck's assigned preset.
final class FsrsCurrentPresetParametersResult {
  FsrsCurrentPresetParametersResult({
    required Iterable<double> parameters,
    required this.fsrsItems,
    required this.healthCheckPassed,
    required this.progress,
  }) : parameters = List.unmodifiable(parameters);

  final List<double> parameters;
  final int fsrsItems;
  final bool? healthCheckPassed;
  final FsrsTrainingProgress progress;
}

/// Metrics and retained review count from read-only legacy parameter evaluation.
final class FsrsLegacyCollectionEvaluationResult {
  const FsrsLegacyCollectionEvaluationResult({
    required this.metrics,
    required this.reviewCount,
  });

  final FsrsLegacyEvaluationMetrics metrics;
  final int reviewCount;
}

int _wrapInt32(int value) {
  final wrapped = value & 0xffffffff;
  return wrapped >= 0x80000000 ? wrapped - 0x100000000 : wrapped;
}

int _fsrsRescheduleFuzz({
  required double interval,
  required int minimumInterval,
  required int maximumInterval,
  required BigInt fuzzSeed,
}) {
  final (lower, upper) = constrainedFuzzBounds(
    interval,
    minimumInterval,
    maximumInterval,
  );
  final width = (upper - lower + 1).toUnsigned(32);
  final factor = seededStdRngFuzzFactor(fuzzSeed);
  final float32 = Float32List(1);
  float32[0] = factor;
  final fuzzedWidth = Float32List(1)..[0] = width.toDouble();
  final product = Float32List(1)..[0] = float32[0] * fuzzedWidth[0];
  final sum = Float32List(1)..[0] = lower.toDouble() + product[0];
  return sum[0].floor().clamp(minimumInterval, maximumInterval);
}

int _fsrsRevlogEaseFactor(FsrsMemoryState state) {
  final normalized = Float32List(1)..[0] = (state.difficulty - 1.0) / 9.0;
  final shifted = Float32List(1)..[0] = normalized[0] + 0.1;
  final scaled = Float32List(1)..[0] = shifted[0] * 1000.0;
  return scaled[0].toInt().clamp(0, 0xffff);
}

Map<CardId, _LastFsrsRescheduleInfo> _lastFsrsRescheduleInfo(
  Iterable<List<RevlogEntry>> revlogsByCard,
) {
  final result = <CardId, _LastFsrsRescheduleInfo>{};
  for (final revlogs in revlogsByCard) {
    if (revlogs.isEmpty) continue;
    var lastReviewedAt = 0;
    var previousInterval = 0;
    var hasLastReview = false;
    var hasPreviousInterval = false;
    for (final entry in revlogs) {
      if (entry.hasRatingAndAffectsScheduling) {
        lastReviewedAt = entry.id.asSecs().toInt();
        hasLastReview = true;
        if (entry.lastInterval >= 0 && entry.buttonChosen > 1) {
          previousInterval = entry.lastInterval;
          hasPreviousInterval = true;
        } else {
          hasPreviousInterval = false;
        }
      } else if (entry.isReset) {
        hasLastReview = false;
        hasPreviousInterval = false;
      }
    }
    result[revlogs.first.cardId] = _LastFsrsRescheduleInfo(
      lastReviewedAt: hasLastReview ? TimestampSecs(lastReviewedAt) : null,
      previousInterval: hasPreviousInterval ? previousInterval : null,
    );
  }
  return result;
}

final class _LastFsrsRescheduleInfo {
  const _LastFsrsRescheduleInfo({
    required this.lastReviewedAt,
    required this.previousInterval,
  });

  final TimestampSecs? lastReviewedAt;
  final int? previousInterval;
}

/// Derives Core's normal-answering fuzz seed from a Card ID and reps count.
///
/// The ID is interpreted as a u64 bit pattern, reps is truncated to u32, and
/// their sum wraps as u64, matching `get_fuzz_seed_for_id_and_reps()`.
BigInt answerFuzzSeedForCardIdAndReps({
  required BigInt cardId,
  required int reps,
}) {
  final u64Mask = BigInt.parse('ffffffffffffffff', radix: 16);
  final u32Mask = BigInt.from(0xffffffff);
  final unsignedCardId = cardId & u64Mask;
  final unsignedReps = BigInt.from(reps) & u32Mask;
  return (unsignedCardId + unsignedReps) & u64Mask;
}

/// Today's new/review queue counts and extension increments for custom study.
final class CollectionCustomStudyLimitDefaults {
  const CollectionCustomStudyLimitDefaults({
    required this.extendNew,
    required this.extendReview,
    required this.availableNew,
    required this.availableReview,
    required this.availableNewInChildren,
    required this.availableReviewInChildren,
  });
  final int extendNew, extendReview, availableNew, availableReview;
  final int availableNewInChildren, availableReviewInChildren;
}

/// Current collection timing and load-balancer inputs from one day snapshot.
final class CollectionLoadBalancerContext {
  const CollectionLoadBalancerContext({
    required this.daysElapsed,
    required this.nextDayAt,
    required this.cache,
  });

  final int daysElapsed;
  final TimestampSecs nextDayAt;
  final LoadBalancerCache cache;

  /// Adds a successfully answered review [card] to its home preset's cache.
  ///
  /// The caller supplies the already-resolved home deck config ID. Cards that
  /// did not finish in the review queue, or have no home config, are ignored.
  /// Unknown presets and intervals outside the cache are ignored by
  /// [LoadBalancerCache.addCard]. This only updates the in-memory cache.
  void addAnsweredReviewCard(Card card, DeckConfigId? homeDeckConfigId) {
    if (card.queue != CardQueue.review || homeDeckConfigId == null) return;
    cache.addCard(card.id, card.noteId, homeDeckConfigId, card.interval);
  }

  /// Creates a resolver that reuses this context's timing and cache snapshot.
  ///
  /// The selected preset, note, and fuzz seed are fixed for every interval
  /// resolved by the returned callback. Creating the callback does not read or
  /// mutate collection state.
  ReviewLoadBalancerIntervalResolver reviewIntervalResolver({
    required DeckConfigId deckConfigId,
    required NoteId? noteId,
    required BigInt? fuzzSeed,
  }) =>
      (double interval, int minimum, int maximum) => findLoadBalancedInterval(
        daysByPreset: cache.daysByPreset,
        easyDaysByPreset: cache.easyDaysByPreset,
        nextDayAt: nextDayAt,
        deckConfigId: deckConfigId,
        noteId: noteId,
        interval: interval,
        minimum: minimum,
        maximum: maximum,
        fuzzSeed: fuzzSeed,
      );
}

/// The source-ordered queues and counts assembled for one selected deck.
final class CollectionReviewQueue {
  const CollectionReviewQueue({
    required this.main,
    required this.learning,
    required this.counts,
    required this.currentDay,
    required this.buildTimeMillis,
    required this.loadBalancer,
  });

  final List<MainQueueEntry> main;
  final LearningQueue learning;
  final CollectionReviewQueueCounts counts;
  final int currentDay;
  final int buildTimeMillis;
  final CollectionLoadBalancerContext? loadBalancer;
}

/// Core queue counts calculated from the gathered, admitted candidates.
final class CollectionReviewQueueCounts {
  const CollectionReviewQueueCounts({
    required this.newCards,
    required this.review,
    required this.learning,
  });

  final int newCards;
  final int review;
  final int learning;
}

QueueDeckLimit _queueDeckLimit(
  Deck deck,
  Map<Int64, DeckConfig> configs,
  int today,
  bool newCardsIgnoreReviewLimit,
) {
  if (deck.kind is! NormalDeckKind || deck.configId == null) {
    return const QueueDeckLimit(review: 9999, newCards: 9999);
  }
  final config = configs[deck.configId];
  if (config == null) {
    return const QueueDeckLimit(review: 9999, newCards: 9999);
  }
  final normal = (deck.kind as NormalDeckKind).value;
  final reviewLimit =
      normal.hasReviewLimitToday() && normal.reviewLimitToday.today == today
      ? normal.reviewLimitToday.limit
      : normal.hasReviewLimit()
      ? normal.reviewLimit
      : config.inner.reviewsPerDay;
  final newLimit =
      normal.hasNewLimitToday() && normal.newLimitToday.today == today
      ? normal.newLimitToday.limit
      : normal.hasNewLimit()
      ? normal.newLimit
      : config.inner.newPerDay;
  final studiedToday = deck.common.lastDayStudied == today;
  var remainingReview =
      reviewLimit - (studiedToday ? deck.common.reviewStudied : 0);
  var remainingNew = newLimit - (studiedToday ? deck.common.newStudied : 0);
  if (!newCardsIgnoreReviewLimit) {
    if (studiedToday) remainingReview -= deck.common.newStudied;
    if (remainingNew > remainingReview) remainingNew = remainingReview;
  }
  return QueueDeckLimit(
    review: remainingReview < 0 ? 0 : remainingReview,
    newCards: remainingNew < 0 ? 0 : remainingNew,
  );
}

int? _minQueueLimit(int? one, int? two) {
  if (one == null) return two;
  if (two == null) return one;
  return one < two ? one : two;
}

ReviewCardOrder _reviewCardOrder(int value) => switch (value) {
  0 => ReviewCardOrder.day,
  1 => ReviewCardOrder.dayThenDeck,
  2 => ReviewCardOrder.deckThenDay,
  3 => ReviewCardOrder.intervalsAscending,
  4 => ReviewCardOrder.intervalsDescending,
  5 => ReviewCardOrder.easeAscending,
  6 => ReviewCardOrder.easeDescending,
  7 => ReviewCardOrder.retrievabilityAscending,
  8 => ReviewCardOrder.random,
  9 => ReviewCardOrder.added,
  10 => ReviewCardOrder.reverseAdded,
  11 => ReviewCardOrder.retrievabilityDescending,
  12 => ReviewCardOrder.relativeOverdueness,
  _ => throw ArgumentError.value(value, 'reviewOrder'),
};

/// Answer timing inputs resolved from one collection day snapshot.
final class CollectionAnswerTiming {
  const CollectionAnswerTiming({
    required this.now,
    int? answeredAtMillis,
    required this.daysElapsed,
    required this.nextDayAt,
    required this.secsUntilDayRollover,
  }) : answeredAtMillis = answeredAtMillis ?? now * 1000;

  /// Current Unix timestamp in seconds from the timing snapshot.
  final int now;

  /// Current Unix timestamp in milliseconds from the same captured instant.
  final int answeredAtMillis;

  /// Collection day from the timing snapshot.
  final int daysElapsed;

  /// Next rollover Unix timestamp in seconds from the timing snapshot.
  final int nextDayAt;

  /// Unsigned seconds from [now] until [nextDayAt].
  final int secsUntilDayRollover;
}

/// Resolves a Review answer's due day from one generated next state and timing
/// snapshot, using Core's unsigned day sum and signed i32 Card representation.
///
/// This pure operation performs no collection reads and does not derive or
/// alter the scheduling state.
int resolveReviewAnswerDueDay({
  required ReviewCardState nextState,
  required CollectionAnswerTiming answerTiming,
}) => (answerTiming.daysElapsed + nextState.scheduledDays).toSigned(32);

/// Resolves a Learning or Relearning answer's due day when its step crosses
/// the collection's inclusive day-rollover barrier.
///
/// Returns `null` for an intraday step. This pure operation performs no
/// collection reads or scheduling transitions.
int? resolveLearningAnswerDueDay({
  required int scheduledSecs,
  required CollectionAnswerTiming answerTiming,
}) {
  if (scheduledSecs < answerTiming.secsUntilDayRollover) return null;
  final days =
      ((scheduledSecs - answerTiming.secsUntilDayRollover) ~/ 86400) + 1;
  return (answerTiming.daysElapsed + days).toSigned(32);
}

/// Resolves the elapsed seconds for a stored Learning or Relearning Card using
/// the caller-resolved current step and the answer's captured timing snapshot.
///
/// This follows Core's `normal_study_state()` conversions. Intraday Learning
/// cards use the prior step due origin with the seed for `reps - 1`; DayLearn
/// cards derive elapsed time from their stored due day. Other queues return
/// zero, matching Core's unused-queue fallback.
int resolveLearningAnswerElapsedSecs({
  required Card card,
  required int scheduledSecs,
  required CollectionAnswerTiming answerTiming,
}) {
  if (card.ctype != CardType.learn && card.ctype != CardType.relearn) {
    throw ArgumentError.value(
      card.ctype,
      'card.ctype',
      'expected Learn or Relearn',
    );
  }
  _requiredUnsigned(scheduledSecs, 32, 'scheduledSecs');
  _requiredUnsigned(card.reps, 32, 'card.reps');
  _requiredUnsigned(answerTiming.daysElapsed, 32, 'daysElapsed');

  if (card.queue == CardQueue.learn) {
    _requiredUnsigned(answerTiming.now, 32, 'now');
    final cardIdAsU64 = BigInt.from(card.id.toInt()).toUnsigned(64);
    final previousReps = BigInt.from(card.reps - 1).toUnsigned(32);
    final seed = (cardIdAsU64 + previousReps).toUnsigned(64);
    final previousStepSecs = fuzzLearningIntervalSecs(scheduledSecs, seed);
    final previousAnswerOrigin = card.due - previousStepSecs;
    return (answerTiming.now - previousAnswerOrigin) & 0xffffffff;
  }

  if (card.queue == CardQueue.dayLearn) {
    final lastIntervalDays = max(scheduledSecs ~/ 86400, 1);
    final elapsedDays = _wrapInt32(
      answerTiming.daysElapsed - card.due + lastIntervalDays,
    );
    return _wrapInt32(elapsedDays * 86400) & 0xffffffff;
  }

  return 0;
}

/// Resolves an intraday Learning or Relearning due timestamp from a
/// fuzz-resolved interval and one captured answer timing snapshot.
///
/// This pure operation performs no collection reads or scheduling transitions.
int resolveLearningAnswerDueTimestamp({
  required int fuzzedLearningSecs,
  required CollectionAnswerTiming answerTiming,
}) {
  _requiredUnsigned(fuzzedLearningSecs, 32, 'fuzzedLearningSecs');
  _requiredUnsigned(answerTiming.now, 32, 'now');
  _requiredUnsigned(answerTiming.daysElapsed, 32, 'daysElapsed');
  _requiredUnsigned(answerTiming.nextDayAt, 32, 'nextDayAt');
  _requiredUnsigned(
    answerTiming.secsUntilDayRollover,
    32,
    'secsUntilDayRollover',
  );
  return (answerTiming.now + fuzzedLearningSecs).toSigned(32);
}

/// Opens a SQLite database for the caller-selected platform and location.
///
/// The driver owns platform-specific database configuration and can capture
/// any additional options in this callback. The adapter passes [location]
/// through unchanged and never removes or replaces an existing file.
final class CollectionSqliteDriver {
  const CollectionSqliteDriver({
    required this.openDatabase,
    this.flush,
    this.snapshot,
    this.exportFromSnapshot,
    this.mediaStorage,
    this.readOnlySnapshot,
    this.verifyCustomStudyPhysicalFile,
    this.close,
    this.closeDriverOnStorageClose = false,
  });

  final FutureOr<CommonDatabase> Function(String location) openDatabase;

  /// Persists pending driver writes, when the platform has asynchronous
  /// storage such as the Web IndexedDB virtual file system.
  final FutureOr<void> Function()? flush;

  /// Creates a consistent byte snapshot without closing the live database.
  final Future<Uint8List> Function(CommonDatabase database)? snapshot;

  /// Clones [source] into an independent SQLite connection and runs [build]
  /// against that copy. Implementations must discard the copy after [build],
  /// including when it throws.
  final Future<Uint8List> Function(
    CommonDatabase source,
    Future<Uint8List> Function(CommonDatabase copy) build,
  )?
  exportFromSnapshot;

  /// Optional platform-owned collection media store.
  final CollectionMediaStorage? mediaStorage;

  /// Opens an isolated temporary SQLite snapshot in a read-only query mode.
  /// Web drivers provide this so imported packages never touch the live DB.
  final Future<T> Function<T>(
    Uint8List bytes,
    Future<T> Function(CommonDatabase database) read,
  )?
  readOnlySnapshot;

  /// Optional native-only verification of the actual open physical main file.
  /// Not a snapshot of an in-memory/cache connection; absent on Web.
  final bool Function(CommonDatabase database, String openedLocation)?
  verifyCustomStudyPhysicalFile;

  /// Closes a driver-owned backing resource when explicitly enabled.
  final FutureOr<void> Function()? close;

  /// Whether [close] follows the lifetime of each opened storage.
  final bool closeDriverOnStorageClose;
}

/// SQLite connection settings aligned with Anki Core's collection opener.
final class CollectionSqliteOptions {
  const CollectionSqliteOptions({
    this.androidTempStore = false,
    this.configureConnection,
  });

  /// Android has no `/tmp` directory, so Anki Core stores temporary tables in
  /// memory there. The caller selects this from its platform entry point.
  final bool androidTempStore;

  /// Registers additional source-specific SQL functions and collations before
  /// the collection schema is inspected. `field_at_index`, `process_text`,
  /// `fnvhash`, `extract_original_position`, `extract_custom_data`, and
  /// `extract_fsrs_variable`, both FSRS retrievability functions, `regexp`,
  /// `regexp_fields`, `regexp_tags`, and `unicase` are installed by default;
  /// remaining Core functions are host-provided.
  final FutureOr<void> Function(CommonDatabase database)? configureConnection;
}

/// Collection row category represented by a Core-transaction SQLite change.
enum CollectionUndoChangeKind {
  card,
  note,
  noteTags,
  deck,
  deckConfig,
  tag,
  revlog,
  queue,
  config,
  collection,
  notetype,
  custom,
}

/// The source-derived mutation represented by a typed collection change.
enum CollectionUndoChangeVariant {
  added,
  updated,
  removed,
  graveAdded,
  graveRemoved,
  tagsUpdated,
  cardAnswered,
  cardAnswerUndone,
  modified,
  schemaModified,
  custom,
}

/// A supported collection operation. Names are stable localization keys for
/// host UI code and mirror the operation identity kept by the journal.
enum CollectionUndoOperation {
  updateNote,
  deleteCards,
  suspendCards,
  buryCards,
  unburyCards,
  deleteDeck,
  emptyFilteredDeck,
  buildFilteredDeck,
  extendStudyLimits,
  changeDeckDescription,
  changeDeckDailyLimits,
  changeDeckOptions,
  createDeck,
  renameDeck,
  answerCard,
  custom,
}

/// Typed row-level inverse metadata captured for a collection transaction.
final class CollectionUndoChange {
  const CollectionUndoChange({
    required this.kind,
    required this.variant,
    required this.table,
    required this.columns,
    required this.operation,
    required this.before,
    required this.after,
  });

  factory CollectionUndoChange.graveAdded({
    required CollectionUndoChangeKind kind,
    required Int64 objectId,
    required int graveType,
  }) => CollectionUndoChange(
    kind: kind,
    variant: CollectionUndoChangeVariant.graveAdded,
    table: 'graves',
    columns: const ['oid', 'type', 'usn'],
    operation: SqliteUpdateKind.insert,
    before: null,
    after: [objectId, graveType, -1],
  );

  final CollectionUndoChangeKind kind;
  final CollectionUndoChangeVariant variant;
  final String table;
  final List<String> columns;
  final SqliteUpdateKind operation;
  final List<Object?>? before;
  final List<Object?>? after;
}

/// Name and deleted-card count returned by a collection deck removal.
final class DeckRemovalResult {
  const DeckRemovalResult({
    required this.deckName,
    required this.cardsDeleted,
    required this.collectionUndoGeneration,
    this.persistenceWarning = false,
  });

  final String deckName;
  final int cardsDeleted;
  final int collectionUndoGeneration;
  final bool persistenceWarning;
}

/// Number of cards restored by a collection-backed deck unbury operation.
final class DeckUnburyResult {
  const DeckUnburyResult({
    required this.deckName,
    required this.cardsUnburied,
    required this.collectionUndoGeneration,
    this.persistenceWarning = false,
  });

  final String deckName;
  final int cardsUnburied;
  final int collectionUndoGeneration;
  final bool persistenceWarning;
}

/// Home-deck settings from a stored Card that supply `answerCard()` inputs.
final class CollectionAnswerDeckConfig {
  const CollectionAnswerDeckConfig({
    required this.homeDeckConfigId,
    required this.capAnswerTimeToSecs,
    required this.suspendLeechedCards,
    required this.buryNewSiblings,
    required this.buryInterdayLearningSiblings,
    required this.buryReviewSiblings,
  });

  final DeckConfigId homeDeckConfigId;
  final int capAnswerTimeToSecs;
  final bool suspendLeechedCards;
  final bool buryNewSiblings;
  final bool buryInterdayLearningSiblings;
  final bool buryReviewSiblings;
}

/// Number of cards returned by a collection-backed filtered-deck empty.
final class FilteredDeckEmptyResult {
  const FilteredDeckEmptyResult({
    required this.deckName,
    required this.cardsReturned,
    required this.collectionUndoGeneration,
    this.persistenceWarning = false,
  });

  final String deckName;
  final int cardsReturned;
  final int collectionUndoGeneration;
  final bool persistenceWarning;
}

/// Admission for an owner-bound Custom Study request. Existing unguarded
/// storage callers keep their original behavior. The caller is responsible
/// for binding these callbacks to the original collection/route, not the
/// active collection at callback time.
final class CustomStudyMutationAdmission {
  const CustomStudyMutationAdmission({
    required this.requireCurrent,
    required this.verifyBeforeWrite,
    required this.onCommitted,
    this.transactionReceipt,
    this.sourceDeckId,
  });

  final CustomStudyTransactionReceipt? transactionReceipt;
  final Int64? sourceDeckId;

  /// Throws when the originating collection or user action is no longer valid.
  final void Function() requireCurrent;

  /// Read-only validation of the exact source deck and any confirmed target.
  /// Invoked inside the storage's actual undo transaction before first write.
  /// Must not acquire another undo operation or lifecycle lease.
  final Future<void> Function() verifyBeforeWrite;

  /// Nonthrowing observation of post-commit undo bookkeeping, before persistence is flushed.
  /// A later exception is not permission to replay the mutation.
  final void Function(int generation) onCommitted;
}

/// Actual guarded SQLite transaction outcome; never inferred from errors.
enum CustomStudyTransactionState {
  notEntered,
  uncertain,
  active,
  rolledBack,
  sqlCommitted,
  persistenceConfirmed,
}

typedef _CustomStudyRawScope = (String, String, Object);

/// Single-use observation populated only by the two guarded operations.
final class CustomStudyTransactionReceipt {
  CustomStudyTransactionReceipt();
  CustomStudyTransactionState _state = CustomStudyTransactionState.notEntered;
  CollectionSqliteStorage? _storage;
  String? _location;
  bool _physicalFileAtBind = false;
  final Map<_CustomStudyRawScope, String> _before = {};
  Map<_CustomStudyRawScope, String>? _after;
  bool _complete = true;
  String? _coverageIssue;
  Int64? _filteredDeckId;
  Int64? _insertedDeckId;
  int? _cardsMoved;

  CustomStudyTransactionState get state => _state;

  /// Bounded schema/coverage diagnostic; never includes raw row values.
  String? get coverageIssue => _coverageIssue;
  Int64? get filteredDeckId => _filteredDeckId;
  int? get cardsMoved => _cardsMoved;
  bool get definitelyNotApplied =>
      _state == CustomStudyTransactionState.notEntered ||
      _state == CustomStudyTransactionState.rolledBack;

  void _bind(CollectionSqliteStorage storage) {
    if (_storage != null) throw StateError('Custom Study receipt already used');
    _storage = storage;
    _location = storage._openedLocation;
    _physicalFileAtBind = storage._verifyCustomStudyPhysicalFile();
  }

  void _capture(CollectionSqliteStorage storage, _CustomStudyRawScope scope) {
    _before.putIfAbsent(scope, () => storage._customStudyRawDigest(scope));
  }

  void _captureAfter(CollectionSqliteStorage storage) {
    _after = {
      for (final scope in _before.keys)
        scope: storage._customStudyRawDigest(scope),
    };
  }
}

enum CustomStudyReceiptReadback {
  confirmedCurrentPersistence,
  matchingConnectionNotConfirmed,
  changedOrIncomplete,
}

/// Result of creating or rebuilding a filtered deck in the collection.
final class FilteredDeckBuildResult {
  const FilteredDeckBuildResult({
    required this.deckId,
    required this.cardsMoved,
  });

  final Int64 deckId;
  final int cardsMoved;
}

/// Prepared collection inputs for the FSRS simulation loop.
final class FsrsSimulatorInputs {
  FsrsSimulatorInputs({
    required this.config,
    required List<FsrsSimulationCard> cards,
    required List<RevlogEntry> revlogs,
  }) : cards = List.unmodifiable(cards),
       revlogs = List.unmodifiable(revlogs);

  final FsrsSimulatorConfig config;
  final List<FsrsSimulationCard> cards;
  final List<RevlogEntry> revlogs;
}

/// A concrete adapter for the source-compatible collection open sequence.
///
/// This configures SQLite before schema inspection with zero busy timeout,
/// exclusive locking, 4096-byte pages, a 40 MiB page cache, the source's
/// legacy-file-format setting, WAL, and a bounded cache for the hot exclusive
/// transaction statements. Core's `field_at_index`, `process_text`,
/// `fnvhash`, card-data, FSRS, and regex extraction functions and `unicase`
/// collation are installed on every connection; other functions are not.

final class _DeckOptionsOptimizationDraft {
  const _DeckOptionsOptimizationDraft({
    required this.newPerDay,
    required this.reviewsPerDay,
    required this.questionActionCode,
    required this.answerActionCode,
    required this.secondsToShowQuestion,
    required this.secondsToShowAnswer,
    required this.waitForAudio,
    required this.updateDeckDailyLimitOverrides,
    required this.deckDailyLimitOverridesDay,
    required this.deckNewLimit,
    required this.deckReviewLimit,
    required this.todayNewLimit,
    required this.todayReviewLimit,
    required this.fsrsParameters,
    required this.fsrsParamSearch,
    required this.ignoreRevlogsBeforeDate,
    required this.desiredRetention,
    required this.historicalRetention,
    required this.updateDeckDesiredRetention,
    required this.deckDesiredRetention,
    required this.fsrsReschedule,
    this.fsrsEnabled,
    required this.easyDaysPercentages,
    this.learnSteps,
    this.newCardInsertOrder,
    this.newCardGatherPriority,
    this.newCardSortOrder,
    this.newMix,
    this.interdayLearningMix,
    this.reviewOrder,
    this.graduatingIntervalGood,
    this.graduatingIntervalEasy,
    this.maximumReviewInterval,
    this.initialEase,
    this.easyMultiplier,
    this.intervalMultiplier,
    this.hardMultiplier,
    this.lapseMultiplier,
    this.buryNew,
    this.buryReviews,
    this.buryInterdayLearning,
    this.disableAutoplay,
    this.skipQuestionWhenReplayingAnswer,
    this.capAnswerTimeToSecs,
    this.showTimer,
    this.stopTimerOnAnswer,
    this.relearnSteps,
    this.minimumLapseInterval,
    this.leechThreshold,
    this.leechAction,
    this.newCardsIgnoreReviewLimit,
    this.applyAllParentLimits,
    this.cardStateCustomizer,
  });

  final int newPerDay;
  final int reviewsPerDay;
  final int questionActionCode;
  final int answerActionCode;
  final double secondsToShowQuestion;
  final double secondsToShowAnswer;
  final bool waitForAudio;
  final bool updateDeckDailyLimitOverrides;
  final int? deckDailyLimitOverridesDay;
  final int? deckNewLimit;
  final int? deckReviewLimit;
  final int? todayNewLimit;
  final int? todayReviewLimit;
  final List<double>? fsrsParameters;
  final String? fsrsParamSearch;
  final String? ignoreRevlogsBeforeDate;
  final double? desiredRetention;
  final double? historicalRetention;
  final bool updateDeckDesiredRetention;
  final double? deckDesiredRetention;
  final bool fsrsReschedule;
  final bool? fsrsEnabled;
  final List<double>? easyDaysPercentages;
  final List<double>? learnSteps;
  final int? newCardInsertOrder;
  final int? newCardGatherPriority;
  final int? newCardSortOrder;
  final int? newMix;
  final int? interdayLearningMix;
  final int? reviewOrder;
  final int? graduatingIntervalGood;
  final int? graduatingIntervalEasy;
  final int? maximumReviewInterval;
  final double? initialEase;
  final double? easyMultiplier;
  final double? intervalMultiplier;
  final double? hardMultiplier;
  final double? lapseMultiplier;
  final bool? buryNew;
  final bool? buryReviews;
  final bool? buryInterdayLearning;
  final bool? disableAutoplay;
  final bool? skipQuestionWhenReplayingAnswer;
  final int? capAnswerTimeToSecs;
  final bool? showTimer;
  final bool? stopTimerOnAnswer;
  final List<double>? relearnSteps;
  final int? minimumLapseInterval;
  final int? leechThreshold;
  final protoConfig.DeckConfig_Config_LeechAction? leechAction;
  final bool? newCardsIgnoreReviewLimit;
  final bool? applyAllParentLimits;
  final String? cardStateCustomizer;
}

/// Runs a bounded ordinary editor-media action under the note-mutation lock.
/// The fields are the exact ordered names used by the pending SQLite write.
/// The participant may only perform media work and check the captured route;
/// it must not re-enter collection mutations, close, or the runtime lifecycle.
/// Media persistence is independent of the SQLite transaction.
typedef EditorMediaBeforeNoteWrite =
    Future<void> Function(
      Int64 notetypeId,
      List<String> fieldNames,
      bool normalizeNoteText,
    );

typedef StatisticsScheduledCard = ({
  int type,
  int queue,
  int interval,
  int due,
  int originalDue,
  Int64 originalDeckId,
});

/// Raw SM-2 factor and actual decoded per-card FSRS memory presence.
typedef StatisticsEaseCard = ({int? factor, bool hasMemoryState});

typedef StatisticsReportCardData = ({
  Map<Int64, StatisticsScheduledCard> scheduledCards,
  Map<Int64, StatisticsEaseCard> easeCards,
});

/// A separate, conservative read-only projection for the FSRS graphs.
/// Unknown input is distinct from a valid card without memory state.
enum StatisticsMemoryKind { noMemory, memory, unavailable }

typedef StatisticsMemoryCard = ({
  StatisticsMemoryKind kind,
  double? stability,
  double? difficulty,
});

typedef StatisticsReportCardDataWithMemory = ({
  Map<Int64, StatisticsScheduledCard> scheduledCards,
  Map<Int64, StatisticsEaseCard> easeCards,
  Map<Int64, StatisticsMemoryCard> memoryCards,
});

final class CollectionSqliteStorage
    implements CollectionOpenDatabase, CollectionSchemaMigrationDatabase {
  static const _validFsrsParameterCounts = {0, 17, 19, 21};
  static const _cardStateCustomizerKey = 'cardStateCustomizer';

  CollectionSqliteStorage._(
    this._database,
    this._driver,
    this._nowMillis,
    this._options, [
    this._openedLocation,
  ]);

  final String? _openedLocation;
  final CommonDatabase _database;
  final CollectionSqliteDriver _driver;
  final int Function()? _nowMillis;
  final CollectionSqliteOptions _options;

  /// Whether this host can safely import package collection snapshots.
  bool get supportsApkgImport => _driver.readOnlySnapshot != null;
  final Map<String, CommonPreparedStatement> _statementCache = {};
  Future<void> _searchQueue = Future<void>.value();
  Future<void> _existingNoteUpdateQueue = Future<void>.value();
  // Only notes actually opened by ordinary editors have active identity
  // tokens. Conversion/removal/replay invalidates that note, not the journal.
  final Map<Int64, Object> _ordinaryNoteIdentities = {};
  final Map<Int64, Object> _fieldStructureIdentities = {};

  void _invalidateFieldStructureIdentity(Int64 id) {
    _fieldStructureIdentities.remove(id);
  }

  SqliteFieldStructureSource _captureFieldStructureLocked(
    Int64 id,
    List<List<String>> fields,
    protoNotetype.Notetype_Config_Kind kind,
    Int64 version,
  ) {
    if (_database.autocommit || !templateEditorSourceUsable) {
      throw StateError('Field source capture requires its owning transaction.');
    }
    return SqliteFieldStructureSource._(
      this,
      id,
      fields,
      kind,
      version,
      _fieldStructureIdentities.putIfAbsent(id, Object.new),
    );
  }

  void _verifyFieldStructureLocked(SqliteFieldStructureSource source) {
    if (!identical(source._owner, this) ||
        !source.isCurrent ||
        _database.autocommit ||
        _ordinaryDataVersion() != source._version) {
      throw StateError('The note type fields changed; reopen the editor.');
    }
    final actual = _templateEditorRaw(source.id);
    final config = actual.rows['notetypes']!.single;
    if (config[config.length - 2] != 'blob') {
      throw StateError('The stored note type config changed.');
    }
    final kind = protoNotetype.Notetype_Config.fromBuffer(
      _templateUnhex(config.last),
    ).kind;
    if (kind != source._kind ||
        jsonEncode(actual.rows['fields']) != jsonEncode(source._fields)) {
      throw StateError('The note type fields changed; reopen the editor.');
    }
  }

  bool _ordinaryNoteSourceUnconfirmed = false;

  bool get ordinaryNoteSourceUsable =>
      !_ordinaryNoteSourceUnconfirmed && templateEditorSourceUsable;

  void _invalidateOrdinaryNoteIdentity(Int64 id) {
    _ordinaryNoteIdentities.remove(id);
  }

  final List<_CollectionUndoStep> _collectionUndoSteps = [];
  final List<_CollectionUndoStep> _collectionRedoSteps = [];
  int _noteUpdateUndoCounter = 0;
  int _collectionUndoStepCounter = 0;
  int _collectionUndoExternalMutationGeneration = 0;
  int _collectionUndoGeneration = 0;
  int _collectionUndoLastEntryGeneration = -1;
  Completer<void>? _collectionUndoOperationDone;
  Completer<void>? _portableSnapshotDone;
  bool _portableSnapshotStarting = false;
  late final DeckStorage _deckStorage = DeckStorage(
    _DeckStorageDatabase(this, _invalidateOperationHistoryAfterSubstoreWrite),
  );
  late final DeckConfigStorage _deckConfigStorage = DeckConfigStorage(
    _DeckStorageDatabase(this, _invalidateOperationHistoryAfterSubstoreWrite),
  );
  late final TagStorage _tagStorage = TagStorage(
    _DeckStorageDatabase(this, _invalidateOperationHistoryAfterSubstoreWrite),
  );
  late final NoteStorage _noteStorage = NoteStorage(
    _CollectionNoteStorageDatabase(this),
    nowMillis: _nowMillis,
  );
  late final RevlogStorage _revlogStorage = RevlogStorage(
    _DeckStorageDatabase(this, _invalidateOperationHistoryAfterSubstoreWrite),
  );
  bool _connectionClosed = false;
  bool _closed = false;
  bool _mediaStorageClosed = false;
  bool _driverClosed = false;
  bool _closing = false;
  bool _fsrsSimulatorMemoryDataNeedsFlush = false;

  /// Executes a compiled Core-compatible search and sort plan against this
  /// collection. Sort preparation and the final ID query share this connection.
  Future<List<BigInt>> executeSearchPlan(CompiledSearchSqlWithSort plan) {
    if (_closing || _connectionClosed || _closed) {
      return Future.error(StateError('collection storage is closing'));
    }
    final result = _searchQueue.then(
      (_) =>
          executeSearchSqlPlan(CollectionSqliteSearchExecutor(_database), plan),
    );
    _searchQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  /// Use the same card search context as the simulator, preserving int64 IDs.
  Future<Map<Int64, ({int type, int queue, int interval})>> statisticsCards(
    String search,
  ) async {
    final ids = search.trim().isEmpty ? null : await _statisticsCardIds(search);
    final result = <Int64, ({int type, int queue, int interval})>{};
    for (final row in _database.select('SELECT id,type,queue,ivl FROM cards')) {
      final id = _readInt64(row['id']);
      if (ids == null || ids.contains(BigInt.parse(id.toString()))) {
        result[id] = (
          type: row['type'] as int,
          queue: row['queue'] as int,
          interval: row['ivl'] as int,
        );
      }
    }
    return result;
  }

  /// The same selected-card projection, including the scheduling fields needed
  /// by statistics graphs. All chart inputs come from one selected-card scan.
  Future<Map<Int64, StatisticsScheduledCard>> statisticsCardsWithSchedule(
    String search, {
    DateTime? now,
  }) async => (await _statisticsReportCardData(
    search,
    now: now,
    includeEase: false,
  )).scheduledCards;

  /// Enrich the existing selected-card scan for the actual statistics report.
  /// The legacy scheduled projection does not decode or validate ease data.
  Future<StatisticsReportCardData> statisticsCardsForReport(
    String search, {
    DateTime? now,
  }) async {
    final data = await _statisticsReportCardData(
      search,
      now: now,
      includeEase: true,
    );
    return (scheduledCards: data.scheduledCards, easeCards: data.easeCards);
  }

  /// Enrich the same single selected-card scan with known/unknown FSRS state
  /// while preserving the legacy scheduled/ease return contract.
  Future<StatisticsReportCardDataWithMemory> statisticsCardsForReportWithMemory(
    String search, {
    DateTime? now,
  }) => _statisticsReportCardData(
    search,
    now: now,
    includeEase: true,
    includeMemory: true,
  );

  Future<StatisticsReportCardDataWithMemory> _statisticsReportCardData(
    String search, {
    DateTime? now,
    required bool includeEase,
    bool includeMemory = false,
  }) async {
    final ids = search.trim().isEmpty
        ? null
        : await _statisticsCardIds(search, now: now);
    final result = <Int64, StatisticsScheduledCard>{};
    final ease = <Int64, StatisticsEaseCard>{};
    final memory = <Int64, StatisticsMemoryCard>{};
    for (final row in _database.select(
      includeMemory
          ? 'SELECT id,type,queue,ivl,due,odue,odid,factor,data,'
                'typeof(data) AS statistics_data_type,'
                'hex(CAST(data AS BLOB)) AS statistics_data_hex FROM cards ORDER BY id'
          : includeEase
          ? 'SELECT id,type,queue,ivl,due,odue,odid,factor,data FROM cards ORDER BY id'
          : 'SELECT id,type,queue,ivl,due,odue,odid FROM cards ORDER BY id',
    )) {
      final id = _readInt64(row['id']);
      if (ids == null || ids.contains(BigInt.parse(id.toString()))) {
        result[id] = (
          type: row['type'] as int,
          queue: row['queue'] as int,
          interval: _requiredUnsigned(row['ivl'], 32, 'ivl'),
          due: _optionalInt32(row['due']) ?? 0,
          originalDue: _optionalInt32(row['odue']) ?? 0,
          originalDeckId: _readInt64(row['odid']),
        );
        if (includeEase) {
          ease[id] = (
            factor: _optionalUnsigned(row['factor'], 16),
            hasMemoryState: _cardData(row['data']).memoryState != null,
          );
        }
        if (includeMemory) {
          memory[id] = _statisticsMemoryCard(
            row['statistics_data_type'],
            row['statistics_data_hex'],
          );
        }
      }
    }
    return (scheduledCards: result, easeCards: ease, memoryCards: memory);
  }

  Future<Set<BigInt>> _statisticsCardIds(String search, {DateTime? now}) async {
    final nodes = searchParser.parse(search);
    final ctx = await _fsrsSimulatorSearchContext([search]);
    final plan = compileSearchSqlWithSort(
      nodes.length == 1 ? nodes.single : searchParser.GroupNode(nodes),
      timing: _filteredSearchTiming(now: now),
      currentDeckName: ctx.currentDeckName,
      deckIdsByPreset: ctx.deckIdsByPreset,
      deckIdsWithChildren: ctx.deckIdsWithChildren,
      regexFieldsByNotetype: ctx.regexFieldsByNotetype,
      normalizeNoteText: ctx.normalizeNoteText,
      textSearchContext: ctx.textSearchContext,
      fieldSearchContext: ctx.fieldSearchContext,
      duplicatesContext: ctx.duplicatesContext,
      sortOrder: const SearchSqlSortOrder.none(),
    );
    return (await executeSearchPlan(plan)).toSet();
  }

  /// Returns whether a Core search matches at least one card in this
  /// collection. This uses the same parser, timing context and SQL compiler as
  /// filtered-deck construction, while limiting work to one result.
  Future<bool> hasCardsMatchingSearch(String search) async {
    final nodes = searchParser.parse(search);
    final node = nodes.length == 1
        ? nodes.single
        : searchParser.GroupNode(nodes);
    final plan = compileSearchSqlWithSort(
      node,
      timing: _filteredSearchTiming(),
      sortOrder: SearchSqlSortOrder.custom('c.id limit 1'),
    );
    return (await executeSearchPlan(plan)).isNotEmpty;
  }

  /// Builds the collection-backed FSRS simulator configuration and card inputs.
  /// Search results and their revlogs follow Core's card ID/revlog ID order.
  Future<FsrsSimulatorInputs> fsrsSimulatorInputsForRequest(
    protoScheduler.SimulateFsrsReviewRequest inputRequest, {
    DateTime? now,
    bool Function()? shouldAbort,
  }) async {
    final request = inputRequest.deepCopy();
    validateFsrsParameters(request.params);
    parseEasyDaysPercentages(request.easyDaysPercentages);
    final capturedNow = now ?? DateTime.now();
    return _withExternalCollectionMutation(() async {
      var memoryDataSavepointOpen = false;
      var workSinceYield = 0;

      // Invoke caller code in the root zone. This prevents timers and writes
      // scheduled by the callback from inheriting the collection-mutation
      // zone while a metadata savepoint is open.
      bool shouldAbortFromRoot() =>
          Zone.root.run(() => shouldAbort?.call() ?? false);

      void checkAbort() {
        if (shouldAbortFromRoot()) {
          throw const FsrsOptimalRetentionInterrupted();
        }
      }

      Future<void> preparationCheckpoint() async {
        if (shouldAbort == null) return;
        checkAbort();
        if (++workSinceYield < 256) return;
        workSinceYield = 0;
        await Future<void>.delayed(Duration.zero);
        checkAbort();
      }

      try {
        checkAbort();
        if (_fsrsSimulatorMemoryDataNeedsFlush) {
          await _flushIfAutocommit(preserveNoteUpdateHistory: true);
          checkAbort();
          _fsrsSimulatorMemoryDataNeedsFlush = false;
        }
        final timing = timingTodayForNow(now: capturedNow);
        final searchTiming = SearchSqlTiming(
          daysElapsed: timing.daysElapsed,
          now: BigInt.from(timing.now),
          learnAheadSecs: _readSearchIntConfig(
            'collapseTime',
            defaultValue: 1200,
          ),
          nextDayAt: BigInt.from(timing.nextDayAt),
        );
        final searchContext = await _fsrsSimulatorSearchContext([
          request.search,
          '${request.search} introduced:1',
        ]);
        final introducedNodes = searchParser.parse(
          '${request.search} introduced:1',
        );
        final introducedRoot = introducedNodes.length == 1
            ? introducedNodes.single
            : searchParser.GroupNode(introducedNodes);
        final introducedPlan = compileSearchSqlWithSort(
          introducedRoot,
          timing: searchTiming,
          currentDeckName: searchContext.currentDeckName,
          deckIdsByPreset: searchContext.deckIdsByPreset,
          deckIdsWithChildren: searchContext.deckIdsWithChildren,
          regexFieldsByNotetype: searchContext.regexFieldsByNotetype,
          normalizeNoteText: searchContext.normalizeNoteText,
          textSearchContext: searchContext.textSearchContext,
          fieldSearchContext: searchContext.fieldSearchContext,
          duplicatesContext: searchContext.duplicatesContext,
          sortOrder: const SearchSqlSortOrder.none(),
        );
        if (introducedPlan.preparationSql.isNotEmpty) {
          throw StateError(
            'simulator search unexpectedly requires preparation',
          );
        }
        final cardIds = await _searchCardIds(
          request.search,
          now: capturedNow,
          searchTiming: searchTiming,
          deckIdsByPreset: searchContext.deckIdsByPreset,
          deckIdsWithChildren: searchContext.deckIdsWithChildren,
          currentDeckName: searchContext.currentDeckName,
          regexFieldsByNotetype: searchContext.regexFieldsByNotetype,
          normalizeNoteText: searchContext.normalizeNoteText,
          textSearchContext: searchContext.textSearchContext,
          fieldSearchContext: searchContext.fieldSearchContext,
          duplicatesContext: searchContext.duplicatesContext,
          shouldAbort: shouldAbort == null ? null : shouldAbortFromRoot,
        );
        final cards = await getCardsByIds(
          cardIds.map((id) => Int64.parseInt(id.toString())),
          shouldAbort: shouldAbort == null ? null : shouldAbortFromRoot,
        );
        checkAbort();
        late final List<RevlogEntry> revlogs;
        try {
          if (shouldAbort == null) {
            revlogs = _revlogStorage.getRevlogEntriesForCardsInCardOrder(
              cards.map((card) => card.id),
            );
          } else {
            revlogs = await _revlogStorage
                .getRevlogEntriesForCardsInCardOrderAsync(
                  cards.map((card) => card.id),
                  shouldAbort: shouldAbortFromRoot,
                  cardIdsSortedAndUnique: true,
                );
          }
        } on FsrsSimulationInterrupted {
          throw const FsrsOptimalRetentionInterrupted();
        }
        checkAbort();
        final revlogsByCard = <Int64, List<RevlogEntry>>{};
        for (final revlog in revlogs) {
          (revlogsByCard[revlog.cardId] ??= <RevlogEntry>[]).add(revlog);
          if (shouldAbort != null) await preparationCheckpoint();
        }
        final converted = <FsrsSimulationCard>[];
        final memoryDataUpdates = <Card>[];

        for (var index = 0; index < cards.length; index++) {
          if (shouldAbort != null) await preparationCheckpoint();
          var card = cards[index];
          if (!isIncludedFsrsSimulatorCard(card) || card.memoryState != null) {
            continue;
          }
          final homeDeckId = card.originalDeckId != Int64.ZERO
              ? card.originalDeckId
              : card.deckId;
          final deck = _deckStorage.getDeck(homeDeckId);
          if (deck == null || deck.configId == null) {
            throw StateError('missing simulator card deck config: $homeDeckId');
          }
          final deckConfig = _deckConfigStorage.getDeckConfig(deck.configId!);
          if (deckConfig == null) {
            throw StateError('missing simulator deck config: ${deck.configId}');
          }
          final memoryState = computeFsrsMemoryState(
            revlogs: revlogsByCard[card.id] ?? const <RevlogEntry>[],
            nextDayAt: Int64(timing.nextDayAt),
            params: deckConfig.fsrsParams,
            historicalRetention: deckConfig.inner.historicalRetention,
            ignoreRevlogsBefore: _fsrsIgnoreRevlogsBefore(
              deckConfig.inner.ignoreRevlogsBeforeDate,
            ),
          );
          card = _copyCardWithFsrsData(
            card,
            memoryState: memoryState,
            desiredRetention: deck.effectiveDesiredRetention(deckConfig.inner),
            decay: fsrsDecayFromParams(deckConfig.fsrsParams),
            mtimeSecs: card.mtimeSecs,
            usn: card.usn,
          );
          memoryDataUpdates.add(card);
          cards[index] = card;
        }
        checkAbort();
        if (request.deckSize < 0) {
          throw ArgumentError.value(
            request.deckSize,
            'extraDeckSize',
            'must be nonnegative',
          );
        }
        if (request.newLimit < 0) {
          throw ArgumentError.value(
            request.newLimit,
            'newLimit',
            'must be nonnegative',
          );
        }

        for (final card in cards) {
          if (shouldAbort != null) await preparationCheckpoint();
          if (!isIncludedFsrsSimulatorCard(card)) continue;
          final FsrsMemoryState memoryState;
          if (card.memoryState != null) {
            memoryState = card.memoryState!;
          } else {
            try {
              memoryState = fsrsMemoryStateFromSm2(
                ease: card.easeFactor,
                interval: card.interval.toDouble(),
                historicalRetention: request.historicalRetention,
                params: request.params,
              );
            } on InvalidModelValue {
              // Core drops cards when neither revlogs nor SM-2 data yield a state.
              continue;
            }
          }
          final projected = convertCardToFsrsSimulationCard(
            card: card,
            daysElapsed: timing.daysElapsed,
            memoryState: memoryState,
          );
          if (projected != null) converted.add(projected);
        }

        var storedNewCards = 0;
        for (final card in cards) {
          if (card.ctype == CardType.newCard &&
              card.queue != CardQueue.suspended) {
            storedNewCards++;
          }
          if (shouldAbort != null) await preparationCheckpoint();
        }
        final profile = await backendModels
            .extractFsrsSimulatorProfileAsync(
              revlogs: revlogs,
              dayCutoffSecs: timing.nextDayAt,
              smooth: true,
              shouldAbort: shouldAbort == null ? null : shouldAbortFromRoot,
            )
            .catchError((Object error, StackTrace stackTrace) {
              if (error is FsrsSimulationInterrupted) {
                throw const FsrsOptimalRetentionInterrupted();
              }
              Error.throwWithStackTrace(error, stackTrace);
            });
        checkAbort();
        memoryDataSavepointOpen = await _persistFsrsSimulatorMemoryDataAsync(
          memoryDataUpdates,
          shouldAbort: shouldAbort == null ? null : shouldAbortFromRoot,
        );
        var introducedToday = 0;
        if (request.newLimit > 0) {
          final count =
              _database
                      .select(
                        'SELECT COUNT(*) FROM (${introducedPlan.search.sql} LIMIT ?) '
                        'AS introduced_today',
                        [...introducedPlan.search.arguments, request.newLimit],
                      )
                      .first
                      .columnAt(0)
                  as int;
          introducedToday = count.clamp(0, request.newLimit);
        }
        final syntheticNewCardCount = storedNewCards + request.deckSize;
        if (request.newLimit > 0) {
          for (var index = 0; index < syntheticNewCardCount; index++) {
            if (shouldAbort != null) await preparationCheckpoint();
            converted.add(
              FsrsSimulationCard(
                id: -Int64(index),
                difficulty: double.negativeInfinity,
                stability: 1e-8,
                lastDate: double.negativeInfinity,
                due: ((introducedToday + index) ~/ request.newLimit).toDouble(),
                interval: double.negativeInfinity,
                lapses: 0,
              ),
            );
          }
        }
        final postScheduling = _loadBalancerEnabledForFsrsSimulator()
            ? FsrsSimulatorPostScheduling(
                easyDaysPercentages: request.easyDaysPercentages,
                nextDayAt: Int64(timing.nextDayAt),
              )
            : null;
        final config = FsrsSimulatorConfig(
          deckSize: converted.length,
          learnSpan: request.daysToSimulate,
          maxInterval: request.maxInterval.toDouble(),
          params: request.params,
          desiredRetention: request.desiredRetention,
          firstRatingProb: profile.firstRatingProb,
          reviewRatingProb: profile.reviewRatingProb,
          learnLimit: request.newLimit,
          reviewLimit: request.reviewLimit,
          newCardsIgnoreReviewLimit: request.newCardsIgnoreReviewLimit,
          suspendAfterLapses: request.hasSuspendAfterLapseCount()
              ? request.suspendAfterLapseCount
              : null,
          learningStepTransitions: profile.learningStepTransitions,
          relearningStepTransitions: profile.relearningStepTransitions,
          stateRatingCosts: profile.stateRatingCosts,
          learningStepCount: request.learningStepCount,
          relearningStepCount: request.relearningStepCount,
          reviewPriority: _fsrsSimulatorReviewPriority(request),
          postScheduling: postScheduling,
        );
        final result = FsrsSimulatorInputs(
          config: config,
          cards: List.unmodifiable(converted),
          revlogs: List.unmodifiable(revlogs),
        );
        if (memoryDataSavepointOpen) {
          _database.execute('RELEASE fsrs_simulator_memory_data');
          memoryDataSavepointOpen = false;
          _fsrsSimulatorMemoryDataNeedsFlush = true;
          await _flushIfAutocommit(preserveNoteUpdateHistory: true);
          _fsrsSimulatorMemoryDataNeedsFlush = false;
        }
        return result;
      } catch (error, stackTrace) {
        if (memoryDataSavepointOpen) {
          try {
            _database.execute('ROLLBACK TO fsrs_simulator_memory_data');
            _database.execute('RELEASE fsrs_simulator_memory_data');
          } catch (_) {
            // Preserve the original preparation failure.
          }
        }
        Error.throwWithStackTrace(error, stackTrace);
      }
    });
  }

  /// Simulates the collection's FSRS reviews and returns Core's response shape.
  ///
  /// The simulation uses FSRS's default seed (42), and propagates preparation
  /// and simulator errors without applying simulated card state to the
  /// collection.
  Future<protoScheduler.SimulateFsrsReviewResponse> simulateFsrsReview(
    protoScheduler.SimulateFsrsReviewRequest inputRequest, {
    DateTime? now,
  }) async {
    final request = inputRequest.deepCopy();
    final inputs = await fsrsSimulatorInputsForRequest(request, now: now);
    if (inputs.config.deckSize == 0) {
      final days = request.daysToSimulate;
      return protoScheduler.SimulateFsrsReviewResponse(
        accumulatedKnowledgeAcquisition: List<double>.filled(days, 0),
        dailyReviewCount: List<int>.filled(days, 0),
        dailyNewCount: List<int>.filled(days, 0),
        dailyTimeCost: List<double>.filled(days, 0),
      );
    }
    final result = backendModels.simulateFsrsReview(
      config: inputs.config,
      parameters: request.params,
      existingCards: inputs.cards,
    );
    return protoScheduler.SimulateFsrsReviewResponse(
      accumulatedKnowledgeAcquisition: result.memorizedCountPerDay,
      dailyReviewCount: result.reviewCountPerDay,
      dailyNewCount: result.learnCountPerDay,
      dailyTimeCost: result.costPerDay,
    );
  }

  /// Computes the collection's FSRS desired-retention recommendation.
  ///
  /// Progress is reported before each deterministic simulation sample. The
  /// callback receives Core-compatible `total == 0`; returning false cancels
  /// the search and throws [FsrsOptimalRetentionInterrupted]. [shouldAbort] is
  /// polled between seeded simulations for responsive cancellation.
  Future<double> computeOptimalRetention(
    protoScheduler.SimulateFsrsReviewRequest inputRequest, {
    DateTime? now,
    bool Function(FsrsComputeRetentionProgress progress)? onProgress,
    bool Function()? shouldAbort,
  }) async {
    final request = inputRequest.deepCopy();
    if (request.daysToSimulate == 0) {
      throw ArgumentError.value(
        request.daysToSimulate,
        'daysToSimulate',
        'no days to simulate',
      );
    }
    final inputs = await fsrsSimulatorInputsForRequest(
      request,
      now: now,
      shouldAbort: shouldAbort,
    );
    final retention = await backendModels.computeFsrsOptimalRetentionAsync(
      config: inputs.config,
      parameters: request.params,
      existingCards: inputs.cards,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );
    return retention.clamp(0.70, 0.95).toDouble();
  }

  /// Simulates FSRS workload across Core's supported desired-retention range.
  Future<protoScheduler.SimulateFsrsWorkloadResponse> simulateFsrsWorkload(
    protoScheduler.SimulateFsrsReviewRequest inputRequest, {
    DateTime? now,
  }) async {
    final request = inputRequest.deepCopy();
    final inputs = await fsrsSimulatorInputsForRequest(request, now: now);
    final memorized = <int, double>{};
    final cost = <int, double>{};
    final reviewCount = <int, int>{};

    double sumFloat32(Iterable<double> values) {
      final value = Float32List(1);
      for (final item in values) {
        value[0] = value[0] + item;
      }
      return value[0];
    }

    int sumAsU32(Iterable<int> values) {
      var sum = 0;
      for (final item in values) {
        sum = (sum + item).toUnsigned(32);
      }
      return sum;
    }

    for (var percent = 70; percent <= 99; percent++) {
      if (inputs.config.deckSize == 0) {
        memorized[percent] = 0;
        cost[percent] = 0;
        reviewCount[percent] = 0;
      } else {
        final result = backendModels.simulateFsrsReview(
          config: inputs.config,
          parameters: request.params,
          desiredRetention: percent / 100,
          existingCards: inputs.cards,
        );
        memorized[percent] = result.memorizedCountPerDay.isEmpty
            ? 0
            : result.memorizedCountPerDay.last;
        cost[percent] = sumFloat32(result.costPerDay);
        reviewCount[percent] =
            (sumAsU32(result.reviewCountPerDay) +
                    sumAsU32(result.learnCountPerDay))
                .toUnsigned(32);
      }
    }

    final reviewlessEndMemorized = sumFloat32(
      inputs.cards.map(
        (card) => computeFsrsRetention(
          parameters: request.params,
          daysElapsed: request.daysToSimulate.toDouble() - card.lastDate,
          stability: card.stability,
        ),
      ),
    );

    return protoScheduler.SimulateFsrsWorkloadResponse(
      memorized: memorized,
      cost: cost,
      reviewCount: reviewCount,
      reviewlessEndMemorized: reviewlessEndMemorized,
    );
  }

  /// Resolves requested preset names to exact IDs of their ordinary decks.
  ///
  /// Unknown names are omitted. Known presets with no decks have an empty list.
  /// Use the stored name lookup, not Dart case folding or JS numeric IDs.
  Map<String, List<BigInt>> resolveDeckPresetSearchIds(Iterable<String> names) {
    final presetConfigIds = <String, Int64>{};
    for (final name in names.toSet()) {
      final configId = _deckConfigStorage.getDeckConfigIdByName(name);
      if (configId != null) presetConfigIds[name] = configId;
    }
    if (presetConfigIds.isEmpty) return const {};

    final neededConfigIds = presetConfigIds.values.toSet();
    final deckIdsByConfig = <Int64, List<BigInt>>{};
    for (final deck in _deckStorage.getAllDecks()) {
      final configId = deck.configId;
      if (configId == null || !neededConfigIds.contains(configId)) continue;
      (deckIdsByConfig[configId] ??= <BigInt>[]).add(
        BigInt.parse(deck.id.toString()),
      );
    }
    return {
      for (final entry in presetConfigIds.entries)
        entry.key: deckIdsByConfig[entry.value] ?? const <BigInt>[],
    };
  }

  Future<
    ({
      Map<String, List<BigInt>> deckIdsByPreset,
      Map<BigInt, List<BigInt>> deckIdsWithChildren,
      String currentDeckName,
      RegexFieldsByNotetype? regexFieldsByNotetype,
      bool normalizeNoteText,
      SearchSqlTextContext? textSearchContext,
      SearchSqlFieldContext? fieldSearchContext,
      SearchSqlDuplicatesContext? duplicatesContext,
    })
  >
  _fsrsSimulatorSearchContext(Iterable<String> searches) async {
    final searchNodes = <searchParser.SearchNode>[];
    for (final search in searches) {
      final nodes = searchParser.parse(search);
      final root = nodes.length == 1
          ? nodes.single
          : searchParser.GroupNode(nodes);
      searchNodes.addAll(_searchNodes(root));
    }
    final deckIdsByPreset = resolveDeckPresetSearchIds(
      searchNodes.whereType<searchParser.Preset>().map((preset) => preset.name),
    );
    final deckIdsWithChildren = <BigInt, List<BigInt>>{};
    for (final parentSearch
        in searchNodes.whereType<searchParser.DeckIdWithChildren>()) {
      final parent = _deckStorage.getDeck(parentSearch.id);
      if (parent == null) {
        throw StateError('deck not found: ${parentSearch.id}');
      }
      deckIdsWithChildren[BigInt.parse(parent.id.toString())] = _deckStorage
          .deckIdWithChildren(parent)
          .map((id) => BigInt.parse(id.toString()))
          .toList(growable: false);
    }
    final needsCurrentDeckName = searchNodes.any(
      (node) => node is searchParser.Deck && node.name == 'current',
    );
    final selectedDeckName = needsCurrentDeckName
        ? _deckStorage.getDeck(_currentDeckIdForFsrsSimulator())?.name ??
              'Default'
        : 'Default';
    final normalizeNoteText = _readSearchBooleanConfig(
      'normalize_note_text',
      defaultValue: true,
    );
    final ignoreAccents = _readSearchBooleanConfig(
      'ignoreAccentsInSearch',
      defaultValue: false,
    );
    final needsNotetypeFields = searchNodes.any(
      (node) =>
          node is searchParser.SingleFieldSearch ||
          node is searchParser.TextSearch ||
          node is searchParser.NoCombining ||
          node is searchParser.StripClozes ||
          node is searchParser.RegexSearch ||
          node is searchParser.WordBoundary,
    );
    final notetypes = needsNotetypeFields
        ? await getNotetypesByIds(await getAllNotetypeIds())
        : const <Notetype>[];
    final hasExcludedFields = notetypes.any(
      (notetype) =>
          notetype.fields.any((field) => field.config.excludeFromSearch),
    );
    final fieldSearchContext =
        searchNodes.any((node) => node is searchParser.SingleFieldSearch)
        ? _fieldSearchContextFromNotetypes(notetypes)
        : null;
    final includedRegexContexts = <RegexNotetypeSearchContext>[];
    final includedTextContexts = <TextNotetypeSearchContext>[];
    final clozeNotetypeIds = <BigInt>[];
    for (final notetype in notetypes) {
      final fields = notetype.fields;
      if (notetype.isCloze) {
        clozeNotetypeIds.add(BigInt.parse(notetype.id.value.toString()));
      }
      final included = <int>[];
      for (var index = 0; index < fields.length; index++) {
        final ordinal = fields[index].ord ?? index;
        if (!fields[index].config.excludeFromSearch) included.add(ordinal);
      }
      if (included.isEmpty) continue;
      includedRegexContexts.add(
        RegexNotetypeSearchContext(
          notetypeId: BigInt.parse(notetype.id.value.toString()),
          totalFieldsInNote: fields.length,
          includedFieldIndices: included,
        ),
      );
      includedTextContexts.add(
        TextNotetypeSearchContext(
          notetypeId: BigInt.parse(notetype.id.value.toString()),
          totalFieldsInNote: fields.length,
          sortFieldExcluded: fields.any(
            (field) =>
                field.config.excludeFromSearch &&
                (field.ord ?? fields.indexOf(field)) ==
                    notetype.config.sortFieldIdx,
          ),
          fieldRangesToSearch: _searchableFieldRanges(included),
        ),
      );
    }
    final hasRegexOrTextSearch = searchNodes.any(
      (node) =>
          node is searchParser.TextSearch ||
          node is searchParser.NoCombining ||
          node is searchParser.StripClozes ||
          node is searchParser.RegexSearch ||
          node is searchParser.WordBoundary,
    );
    final duplicatesContext = resolveDuplicateSearchContext(
      searchNodes.whereType<searchParser.Duplicates>(),
      normalizeNoteText: normalizeNoteText,
    );
    return (
      deckIdsByPreset: deckIdsByPreset,
      deckIdsWithChildren: deckIdsWithChildren,
      currentDeckName: selectedDeckName.replaceAll('::', '\x1f'),
      regexFieldsByNotetype: hasRegexOrTextSearch && hasExcludedFields
          ? RegexFieldsByNotetype(includedRegexContexts)
          : null,
      normalizeNoteText: normalizeNoteText,
      textSearchContext: hasRegexOrTextSearch
          ? SearchSqlTextContext(
              ignoreAccentsInSearch: ignoreAccents,
              fieldsByNotetype: hasExcludedFields ? includedTextContexts : null,
              clozeNotetypeIds: clozeNotetypeIds,
            )
          : null,
      fieldSearchContext: fieldSearchContext,
      duplicatesContext: duplicatesContext,
    );
  }

  /// Resolves named-field searches against the actual collection catalog.
  /// Callers should only request this context when a predicate needs it;
  /// all-field aliases do not need to load note types.
  Future<SearchSqlFieldContext> resolveFieldSearchContext() async =>
      _fieldSearchContextFromNotetypes(
        await getNotetypesByIds(await getAllNotetypeIds()),
      );

  SearchSqlFieldContext _fieldSearchContextFromNotetypes(
    Iterable<Notetype> notetypes,
  ) => SearchSqlFieldContext([
    for (final notetype in notetypes)
      SearchSqlNotetypeFields(
        notetypeId: BigInt.parse(notetype.id.value.toString()),
        fields: [
          for (var index = 0; index < notetype.fields.length; index++)
            SearchSqlField(
              name: notetype.fields[index].name,
              ordinal: notetype.fields[index].ord ?? index,
            ),
        ],
      ),
  ]);

  Iterable<searchParser.SearchNode> _searchNodes(searchParser.Node node) sync* {
    switch (node) {
      case searchParser.Search(:final value):
        yield value;
      case searchParser.GroupNode(:final nodes):
        for (final child in nodes) {
          yield* _searchNodes(child);
        }
      case searchParser.NegatedNode(:final node):
        yield* _searchNodes(node);
      case searchParser.BooleanNode():
        break;
    }
  }

  List<SearchableFieldRange> _searchableFieldRanges(List<int> included) {
    if (included.isEmpty) return const [];
    final ranges = <SearchableFieldRange>[];
    var start = included.first;
    var previous = start;
    for (final ordinal in included.skip(1)) {
      if (ordinal != previous + 1) {
        ranges.add(SearchableFieldRange(start, previous + 1));
        start = ordinal;
      }
      previous = ordinal;
    }
    ranges.add(SearchableFieldRange(start, previous + 1));
    return ranges;
  }

  /// Resolves duplicate predicates against the current collection without
  /// modifying notes or config. Each predicate keeps its original query text
  /// for SQL compilation; checksum matches are verified against the full
  /// stripped first field, so collisions do not produce false matches. Hosts
  /// with a captured search configuration can pass its normalization value.
  SearchSqlDuplicatesContext? resolveDuplicateSearchContext(
    Iterable<searchParser.Duplicates> duplicates, {
    bool? normalizeNoteText,
  }) {
    if (duplicates.isEmpty) return null;
    final normalize =
        normalizeNoteText ??
        _readSearchBooleanConfig('normalize_note_text', defaultValue: true);
    return SearchSqlDuplicatesContext([
      for (final duplicate in duplicates)
        _duplicateSearchMatch(duplicate, normalize),
    ]);
  }

  SearchSqlDuplicateMatch _duplicateSearchMatch(
    searchParser.Duplicates duplicate,
    bool normalizeNoteText,
  ) {
    final normalized = normalizeNoteText
        ? unorm.nfc(duplicate.text)
        : duplicate.text;
    final textWithoutHtml = stripHtmlPreservingMediaFilenames(normalized);
    final checksum = fieldChecksum(textWithoutHtml);
    final matchingIds = getNoteFieldsByChecksum(duplicate.notetypeId, checksum)
        .where(
          (match) =>
              stripHtmlPreservingMediaFilenames(match.firstField) ==
              textWithoutHtml,
        )
        .map((match) => BigInt.parse(match.noteId.toString()))
        .toList(growable: false);
    return SearchSqlDuplicateMatch(
      notetypeId: BigInt.parse(duplicate.notetypeId.toString()),
      queryText: duplicate.text,
      noteIds: matchingIds,
    );
  }

  /// Persists derived FSRS fields with bounded yields. The callback runs in the
  /// root zone so work it schedules cannot escape the collection mutation lock.
  Future<bool> _persistFsrsSimulatorMemoryDataAsync(
    List<Card> cards, {
    bool Function()? shouldAbort,
  }) async {
    if (cards.isEmpty) return false;
    _database.execute('SAVEPOINT fsrs_simulator_memory_data');
    try {
      for (var index = 0; index < cards.length; index++) {
        if (shouldAbort?.call() ?? false) {
          throw const FsrsOptimalRetentionInterrupted();
        }
        final card = cards[index];
        _database.execute('UPDATE cards SET data = ? WHERE id = ?', [
          _cardDataJson(card),
          _toSqlInt64(card.id),
        ]);
        if (_database.updatedRows == 0) {
          throw StateError(
            'card disappeared while preparing simulator: ${card.id}',
          );
        }
        if ((index + 1) % 256 == 0) {
          await Future<void>.delayed(Duration.zero);
          if (shouldAbort?.call() ?? false) {
            throw const FsrsOptimalRetentionInterrupted();
          }
        }
      }
      return true;
    } catch (error, stackTrace) {
      try {
        _database.execute('ROLLBACK TO fsrs_simulator_memory_data');
        _database.execute('RELEASE fsrs_simulator_memory_data');
      } catch (_) {
        // Preserve the original persistence failure.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  FsrsSimulatorReviewPriorityMode? _fsrsSimulatorReviewPriority(
    protoScheduler.SimulateFsrsReviewRequest request,
  ) {
    // Protobuf keeps unknown enum varints outside the generated getter, whose
    // default would otherwise turn an unknown Core value into DAY.
    if (request.unknownFields.hasField(11)) return null;
    return switch (request.reviewOrder.value) {
      0 => FsrsSimulatorReviewPriorityMode.day,
      1 => FsrsSimulatorReviewPriorityMode.dayThenDeck,
      2 => FsrsSimulatorReviewPriorityMode.deckThenDay,
      3 => FsrsSimulatorReviewPriorityMode.intervalsAscending,
      4 => FsrsSimulatorReviewPriorityMode.intervalsDescending,
      5 => FsrsSimulatorReviewPriorityMode.easeAscending,
      6 => FsrsSimulatorReviewPriorityMode.easeDescending,
      7 => FsrsSimulatorReviewPriorityMode.retrievabilityAscending,
      11 => FsrsSimulatorReviewPriorityMode.retrievabilityDescending,
      8 => FsrsSimulatorReviewPriorityMode.random,
      _ => null,
    };
  }

  bool _loadBalancerEnabledForFsrsSimulator() {
    final value = _readSimulatorConfigValue('loadBalancerEnabled');
    return value is bool ? value : true;
  }

  bool _readSearchBooleanConfig(String key, {required bool defaultValue}) {
    final value = _readSimulatorConfigValue(key);
    return value is bool ? value : defaultValue;
  }

  int _readSearchIntConfig(String key, {required int defaultValue}) {
    try {
      final value = _readConfigJsonInteger(key);
      if (value == null ||
          value < BigInt.zero ||
          value > BigInt.from(0xffffffff)) {
        return defaultValue;
      }
      return value.toInt();
    } on FormatException {
      // Invalid optional config is treated as absent by Core.
      return defaultValue;
    }
  }

  int? _readOptionalConfigInt(
    String key, {
    int minValue = 0,
    required int maxValue,
  }) {
    try {
      final value = _readConfigJsonInteger(key);
      if (value == null ||
          value < BigInt.from(minValue) ||
          value > BigInt.from(maxValue)) {
        return null;
      }
      return value.toInt();
    } on FormatException {
      return null;
    }
  }

  Int64 _currentDeckIdForFsrsSimulator() {
    try {
      return readCollectionConfigInt64('curDeck') ?? Int64.ONE;
    } on FormatException {
      return Int64.ONE;
    }
  }

  /// Reads a JSON value from the collection config table.
  Object? readCollectionConfig(String key) {
    final rows = _database.select('SELECT val FROM config WHERE key = ?', [
      key,
    ]);
    if (rows.isEmpty) return null;
    return _decodeJsonValue(rows.single['val']);
  }

  /// Reads the named Browser searches without conflating absent and malformed
  /// config rows. Keeps the physical row receipt for a later exact comparison.
  BrowserSavedSearchConfigSnapshot readBrowserSavedSearchConfig() {
    final rows = _database.select(
      "SELECT typeof(val) AS value_type, usn, mtime_secs, val "
      "FROM config WHERE key = 'savedFilters'",
    );
    if (rows.isEmpty) {
      return BrowserSavedSearchConfigSnapshot._(
        this,
        const {},
        null,
        null,
        null,
      );
    }
    final row = rows.single;
    final raw = row['val'];
    if (row['value_type'] != 'blob' || raw is! List<int>) {
      throw const FormatException('Invalid saved search config storage class');
    }
    final bytes = List<int>.unmodifiable(raw);
    return BrowserSavedSearchConfigSnapshot._(
      this,
      _parseSavedFilterBlob(bytes),
      bytes,
      (row['usn'] as num).toInt(),
      _readInt64(row['mtime_secs']),
    );
  }

  /// Compares and writes only savedFilters under the existing physical mutation
  /// lock. The route/owner check runs in that lock immediately before the
  /// single SQL write, not before a potentially queued write acquisition.
  Future<BrowserSavedSearchConfigWrite> compareAndWriteBrowserSavedSearchConfig(
    BrowserSavedSearchConfigSnapshot expected,
    Map<String, String> values, {
    required bool Function() isCurrent,
  }) {
    final intended = Map<String, String>.unmodifiable(values);
    for (final entry in intended.entries) {
      if (utf8.decode(utf8.encode('x${entry.key}')).substring(1) != entry.key ||
          utf8.decode(utf8.encode('x${entry.value}')).substring(1) !=
              entry.value) {
        throw const FormatException('Invalid Unicode in saved search');
      }
    }
    final encoded = jsonEncode(intended);
    final intendedBytes = utf8.encode(encoded);
    if (!_sameSavedFilterMap(_parseSavedFilterBlob(intendedBytes), intended)) {
      throw const FormatException('Saved search encoding is not lossless');
    }
    return _withExternalCollectionMutation(() async {
      if (!isCurrent() ||
          !identical(expected._owner, this) ||
          !_database.autocommit ||
          !readBrowserSavedSearchConfig().sameAs(expected) ||
          !isCurrent()) {
        return BrowserSavedSearchConfigWrite.stale;
      }
      if (_sameSavedFilterMap(expected.values, intended)) {
        return BrowserSavedSearchConfigWrite.unchanged;
      }
      // Lock out other SQLite connections between the final raw comparison
      // and the write. There is no await while this transaction is open.
      _database.execute('BEGIN IMMEDIATE');
      var commitStarted = false;
      try {
        if (!isCurrent() ||
            !readBrowserSavedSearchConfig().sameAs(expected) ||
            !isCurrent()) {
          _database.execute('ROLLBACK');
          return BrowserSavedSearchConfigWrite.stale;
        }
        _writeConfigValueSync('savedFilters', encoded);
        commitStarted = true;
        _database.execute('COMMIT');
      } on Object {
        try {
          if (_database.autocommit) {
            // A failed COMMIT with no live transaction has no rollback proof.
            if (commitStarted) return BrowserSavedSearchConfigWrite.unconfirmed;
          } else {
            _database.execute('ROLLBACK');
            if (!_database.autocommit) {
              return BrowserSavedSearchConfigWrite.unconfirmed;
            }
          }
        } on Object {
          return BrowserSavedSearchConfigWrite.unconfirmed;
        }
        // A rejected statement (including trigger side effects) was rolled
        // back. Preserve its original exception and stack for the caller.
        rethrow;
      }
      try {
        discardExistingNoteUpdateUndoHistory();
        await _flushIfAutocommit();
        if (!isCurrent()) return BrowserSavedSearchConfigWrite.unconfirmed;
        final readback = readBrowserSavedSearchConfig();
        return _sameSavedFilterBytes(readback._raw, intendedBytes) &&
                readback._usn == -1
            ? BrowserSavedSearchConfigWrite.written
            : BrowserSavedSearchConfigWrite.unconfirmed;
      } on Object {
        // COMMIT succeeded. A flush or readback failure cannot establish
        // durable status and must not authorize a replay.
        return BrowserSavedSearchConfigWrite.unconfirmed;
      }
    });
  }

  /// Reads Anki Core's collection-wide custom scheduling script verbatim.
  String readCardStateCustomizer() => _readStoredCardStateCustomizer() ?? '';

  String? _readStoredCardStateCustomizer() {
    final value = readCollectionConfig(_cardStateCustomizerKey);
    if (value == null) return null;
    if (value is String) return value;
    throw const FormatException('Invalid cardStateCustomizer config value');
  }

  void _writeCardStateCustomizerSync(String? value) {
    if (value == null) {
      _database.execute('DELETE FROM config WHERE key = ?', [
        _cardStateCustomizerKey,
      ]);
    } else {
      _writeConfigValueSync(_cardStateCustomizerKey, jsonEncode(value));
    }
  }

  void _restoreCollectionConfigSync(String key, Object? value) {
    if (value == null) {
      _database.execute('DELETE FROM config WHERE key = ?', [key]);
    } else {
      _writeConfigValueSync(key, jsonEncode(value));
    }
  }

  Object? _readSimulatorConfigValue(String key) {
    final rows = _database.select('SELECT val FROM config WHERE key = ?', [
      key,
    ]);
    if (rows.isEmpty) return null;
    final raw = rows.single['val'];
    if (raw is! List<int> || _hasUtf8Bom(raw)) return null;
    try {
      return jsonDecode(utf8.decode(raw));
    } on FormatException {
      return null;
    }
  }

  static bool _hasUtf8Bom(List<int> bytes) =>
      bytes.length >= 3 &&
      bytes[0] == 0xef &&
      bytes[1] == 0xbb &&
      bytes[2] == 0xbf;

  /// Reads an integer from the legacy collection-level `col.conf` object.
  ///
  /// AnkiDroid's `Preferences.reviewing.timeLimitSecs` is stored as the
  /// scheduler's `timeLim` value in this object by the collection runtime.
  int? readLegacyCollectionConfigInt(String key) {
    final row = _database.select('SELECT conf FROM col').single;
    final config = _decodeJsonObjectOrEmpty(row['conf']);
    return _optionalJsonInt(config[key]);
  }

  /// Reads an integer config value without routing it through a JS number.
  Int64? readCollectionConfigInt64(String key) => _readConfigInt64(key);

  ExistingNoteUpdateConfigSnapshot? _readExistingNoteUpdateConfigSnapshot(
    String key,
  ) {
    final rows = _database.select(
      'SELECT key AS config_key, usn, mtime_secs, val FROM config WHERE key = ?',
      [key],
    );
    if (rows.isEmpty) return null;
    final row = rows.single;
    return ExistingNoteUpdateConfigSnapshot(
      key: row['config_key'] as String,
      usn: (row['usn'] as num).toInt(),
      mtimeSecs: _readInt64(row['mtime_secs']),
      value: row['val'] as List<int>,
    );
  }

  void _restoreExistingNoteUpdateConfigSnapshot(
    ExistingNoteUpdateConfigSnapshot? snapshot,
  ) {
    if (snapshot == null) {
      _database.execute('DELETE FROM config WHERE key = ?', ['nextPos']);
      return;
    }
    _database.execute(
      'INSERT OR REPLACE INTO config (key, usn, mtime_secs, val) '
      'VALUES (?, ?, ?, ?)',
      [
        snapshot.key,
        snapshot.usn,
        _toSqlInt64(snapshot.mtimeSecs),
        snapshot.value,
      ],
    );
  }

  /// Writes one JSON value to the collection config table and flushes it.
  Future<void> writeCollectionConfig(String key, Object value) =>
      _writeConfigValue(key, jsonEncode(value));

  /// Writes an integer config value without losing precision above 2^53.
  Future<void> writeCollectionConfigInt64(String key, Int64 value) =>
      _writeConfigValue(key, value.toString());

  /// Changes the current model and current deck's legacy editor default
  /// together, with no asynchronous gap after checking the draft route.
  Future<Notetype> writeDraftEditorTypeDefaults(
    Int64 notetypeId, {
    required void Function() beforeEditorWrite,
    required Deck Function(Deck) withNotetypeDefault,
    SqliteEditorFieldAdmission? fieldAdmission,
    Int64? originalTypeId,
  }) async {
    if ((fieldAdmission == null) != (originalTypeId == null)) {
      throw StateError('Invalid draft type-selection source.');
    }
    Future<Notetype> mutate() async {
      final ids = [if (originalTypeId != null) originalTypeId, notetypeId];
      fieldAdmission?._verify(this, ids);
      final values = await getNotetypesByIds([NotetypeId(notetypeId)]);
      if (values.length != 1 || _closing || _connectionClosed || _closed) {
        throw StateError('The editor collection or target note type changed.');
      }
      final deck = _deckStorage.getDeck(currentDeckId);
      final updated = deck == null
          ? null
          : fieldAdmission == null
          ? withNotetypeDefault(deck)
          : _verifyFieldCallback(() => withNotetypeDefault(deck));
      if (fieldAdmission == null) {
        beforeEditorWrite();
      } else {
        fieldAdmission._verify(this, ids);
      }
      _database.execute('SAVEPOINT scoped_editor_type_defaults');
      try {
        _writeConfigValueSync('curModel', notetypeId.toString());
        if (updated != null) _deckStorage.updateDeck(updated);
        _database.execute('RELEASE scoped_editor_type_defaults');
      } catch (error, trace) {
        try {
          _database.execute('ROLLBACK TO scoped_editor_type_defaults');
          _database.execute('RELEASE scoped_editor_type_defaults');
        } catch (_) {
          // Preserve the original failure.
        }
        Error.throwWithStackTrace(error, trace);
      }
      if (fieldAdmission == null) discardExistingNoteUpdateUndoHistory();
      return values.single;
    }

    if (fieldAdmission != null) {
      return _withGuardedEditorFieldMutation(fieldAdmission, [
        originalTypeId!,
        notetypeId,
      ], mutate);
    }
    final notetype = await _withExternalCollectionMutation(mutate);
    await _flushIfAutocommit();
    return notetype;
  }

  /// Returns source-compatible Deck row operations on this collection.
  DeckStorage get decks => _deckStorage;

  /// Returns source-compatible deck configuration row operations.
  DeckConfigStorage get deckConfigs => _deckConfigStorage;

  /// Returns source-compatible collection tag row operations.
  TagStorage get tags => _tagStorage;

  /// Updates a note after its derived fields have been prepared.
  Future<void> updateNote(Note note) async {
    await _withExternalCollectionMutation(() {
      if (_ordinaryNoteIdentities.containsKey(note.id)) {
        final rows = _database.select(
          'SELECT mid,guid FROM main.notes WHERE id=?',
          [_toSqlInt64(note.id)],
        );
        if (rows.length != 1 ||
            _readInt64(rows.single.columnAt(0)) != note.notetypeId ||
            rows.single.columnAt(1) != note.guid) {
          _invalidateOrdinaryNoteIdentity(note.id);
        }
      }
      _noteStorage.updateNote(note);
    });
    await _flushIfAutocommit();
  }

  static const _ordinaryNoteColumns = [
    'id',
    'guid',
    'mid',
    'mod',
    'usn',
    'tags',
    'flds',
    'sfld',
    'csum',
    'flags',
    'data',
  ];

  Int64 _ordinaryDataVersion() {
    final rows = _database.select('PRAGMA main.data_version');
    if (rows.length != 1 || rows.single.values.length != 1) {
      throw StateError('SQLite data version is unavailable.');
    }
    final value = _readInt64(rows.single.columnAt(0));
    if (value <= Int64.ZERO) {
      throw StateError('SQLite data version is invalid.');
    }
    return value;
  }

  _OrdinaryNoteRaw _ordinaryNoteRaw(Int64 id, Int64 typeId) {
    // The existing model SQL is not schema-qualified. Check the same fixed
    // physical collection tables/shadows as the scoped template editor.
    final typeRaw = _templateEditorRaw(
      typeId,
      unsupported: SqliteOrdinaryNoteSourceUnsupported.new,
    );
    final fieldSchema = _database.select('PRAGMA main.table_xinfo(fields)');
    const fieldColumns = ['ntid', 'ord', 'name', 'config'];
    if (fieldSchema.length != fieldColumns.length ||
        jsonEncode(fieldSchema.map((row) => row['name']).toList()) !=
            jsonEncode(fieldColumns) ||
        fieldSchema.any(
          (row) =>
              row['hidden'] != 0 ||
              row['notnull'] != 1 ||
              (row['type'] as String).toLowerCase() !=
                  const {
                    'ntid': 'integer',
                    'ord': 'integer',
                    'name': 'text',
                    'config': 'blob',
                  }[row['name']] ||
              row['pk'] !=
                  (row['name'] == 'ntid'
                      ? 1
                      : row['name'] == 'ord'
                      ? 2
                      : 0),
        )) {
      throw SqliteOrdinaryNoteSourceUnsupported(
        'Unsupported ordinary field schema.',
      );
    }
    final rows = _ordinaryPhysicalRows('notes', _ordinaryNoteColumns, 'id=?', [
      _toSqlInt64(id),
    ], 'id');
    if (rows.length != 1)
      throw StateError('The original note no longer exists.');
    final values = rows.single;
    final typeConfig = typeRaw.rows['notetypes']!.single;
    if (typeConfig[typeConfig.length - 2] != 'blob') {
      throw SqliteOrdinaryNoteSourceUnsupported(
        'Unsupported ordinary note type configuration.',
      );
    }
    final kind = protoNotetype.Notetype_Config.fromBuffer(
      _templateUnhex(typeConfig.last),
    ).kind;
    return _OrdinaryNoteRaw(
      values,
      typeRaw.rows['fields']!,
      kind,
      _ordinaryDataVersion(),
    );
  }

  // Only fixed storage table/column/predicate strings supplied by the three
  // callers below. REAL cells use their actual binary64 rather than a cast.

  void _verifyOrdinaryPhysicalSchema(
    String table,
    List<String> columns,
    String primaryKey,
  ) {
    final declarations = switch (table) {
      'notes' => {
        for (final name in columns)
          name: const ['guid', 'tags', 'flds', 'data'].contains(name)
              ? 'text'
              : 'integer',
      },
      'cards' => {
        for (final name in columns) name: name == 'data' ? 'text' : 'integer',
      },
      'revlog' => {for (final name in columns) name: 'integer'},
      'col' => {
        for (final name in columns)
          name:
              const ['conf', 'models', 'decks', 'dconf', 'tags'].contains(name)
              ? 'text'
              : 'integer',
      },
      'tags' => const {
        'tag': 'text',
        'usn': 'integer',
        'collapsed': 'boolean',
        'config': 'blob',
      },
      'config' => const {
        'KEY': 'text',
        'usn': 'integer',
        'mtime_secs': 'integer',
        'val': 'blob',
      },
      _ => throw StateError('Unknown ordinary note physical table.'),
    };
    final schema = _database.select('PRAGMA main.table_xinfo($table)');
    final actual = schema.map((row) => row['name'] as String).toList();
    final withoutRowid = table == 'tags' || table == 'config';
    final tableRows = _database.select(
      "SELECT type,wr,strict FROM pragma_table_list WHERE schema='main' AND name=?",
      [table],
    );
    if (schema.length != columns.length ||
        jsonEncode(actual) != jsonEncode(columns) ||
        tableRows.length != 1 ||
        tableRows.single['type'] != 'table' ||
        tableRows.single['wr'] != (withoutRowid ? 1 : 0) ||
        tableRows.single['strict'] != 0 ||
        schema.any((row) {
          final name = row['name'];
          return row['hidden'] != 0 ||
              row['pk'] != (name == primaryKey ? 1 : 0) ||
              (row['type'] as String).toLowerCase() != declarations[name] ||
              row['notnull'] !=
                  ((name == 'id' && !withoutRowid) ||
                          (table == 'tags' && name == 'config')
                      ? 0
                      : 1);
        })) {
      throw SqliteOrdinaryNoteSourceUnsupported(
        'Unsupported ordinary note physical schema.',
      );
    }
    final indices = _database.select(
      "SELECT name FROM pragma_index_list(?, 'main') WHERE origin='pk'",
      [table],
    );
    if (withoutRowid) {
      if (indices.length != 1) {
        throw SqliteOrdinaryNoteSourceUnsupported(
          'Unsupported ordinary note primary key.',
        );
      }
      final key = _database.select(
        "SELECT name,coll,\"desc\" FROM pragma_index_xinfo(?, 'main') WHERE \"key\"=1",
        [indices.single['name']],
      );
      if (key.length != 1 ||
          key.single['name'] != primaryKey ||
          (key.single['coll'] as String).toLowerCase() !=
              (table == 'tags' ? 'unicase' : 'binary') ||
          key.single['desc'] != 0) {
        throw SqliteOrdinaryNoteSourceUnsupported(
          'Unsupported ordinary note primary-key collation.',
        );
      }
    } else if (indices.isNotEmpty) {
      throw SqliteOrdinaryNoteSourceUnsupported(
        'Unsupported ordinary note rowid primary key.',
      );
    }
  }

  List<List<String>> _ordinaryPhysicalRows(
    String table,
    List<String> expectedColumns,
    String predicate,
    List<Object?> parameters,
    String order, {
    String primaryKey = 'id',
  }) {
    _verifyOrdinaryPhysicalSchema(table, expectedColumns, primaryKey);
    final projection = expectedColumns
        .expand(
          (column) => [
            'typeof("$column")',
            "CASE WHEN typeof(\"$column\")='real' THEN \"$column\" "
                'ELSE hex(CAST("$column" AS BLOB)) END',
          ],
        )
        .join(',');
    final rows = _database.select(
      'SELECT $projection FROM main.$table WHERE $predicate ORDER BY $order',
      parameters,
    );
    return List.unmodifiable([
      for (final row in rows)
        List<String>.unmodifiable([
          for (var index = 0; index < expectedColumns.length; index++)
            ..._ordinaryPhysicalCell(
              row.columnAt(index * 2),
              row.columnAt(index * 2 + 1),
            ),
        ]),
    ]);
  }

  List<String> _ordinaryPhysicalCell(Object? type, Object? value) {
    if (type == 'real' && value is double && value.isFinite) {
      final bytes = ByteData(8)..setFloat64(0, value, Endian.big);
      return ['real', _templateHex(bytes.buffer.asUint8List())];
    }
    if (type is String &&
        const ['null', 'integer', 'text', 'blob'].contains(type) &&
        value is String) {
      return [type, value];
    }
    throw SqliteOrdinaryNoteSourceUnsupported(
      'Unsupported ordinary note storage class.',
    );
  }

  static const _ordinaryTagColumns = ['tag', 'usn', 'collapsed', 'config'];
  static const _ordinaryConfigColumns = ['KEY', 'usn', 'mtime_secs', 'val'];
  static const _ordinaryColColumns = [
    'id',
    'crt',
    'mod',
    'scm',
    'ver',
    'dty',
    'usn',
    'ls',
    'conf',
    'models',
    'decks',
    'dconf',
    'tags',
  ];

  _OrdinaryNoteSideRows _ordinaryNoteSideRows({
    Iterable<String> touchedTags = const [],
  }) {
    _verifyOrdinaryPhysicalSchema('tags', _ordinaryTagColumns, 'tag');
    final selected = touchedTags
        .map((tag) => jsonEncode(_templateText(tag)))
        .toSet();
    final tags = <List<String>>[];
    final fullSink = _OrdinaryDigestSink();
    final otherSink = _OrdinaryDigestSink();
    final full = sha256.startChunkedConversion(fullSink);
    final other = sha256.startChunkedConversion(otherSink);
    var tagCount = 0;
    var otherCount = 0;
    String? previousKey;
    final projection = _ordinaryTagColumns
        .expand(
          (column) => [
            'typeof("$column")',
            "CASE WHEN typeof(\"$column\")='real' THEN \"$column\" "
                'ELSE hex(CAST("$column" AS BLOB)) END',
          ],
        )
        .join(',');
    // One real cursor over a complete raw key order. No Dart list or
    // retained history of unrelated tag rows, no LIMIT/truncation.
    final stmt = _database.prepare(
      'SELECT $projection FROM main.tags ORDER BY typeof(tag),hex(CAST(tag AS BLOB))',
    );
    try {
      final cursor = stmt.selectCursor();
      while (cursor.moveNext()) {
        final row = cursor.current;
        final values = [
          for (var index = 0; index < _ordinaryTagColumns.length; index++)
            ..._ordinaryPhysicalCell(
              row.columnAt(index * 2),
              row.columnAt(index * 2 + 1),
            ),
        ];
        if (values.first == 'real') {
          throw SqliteOrdinaryNoteSourceUnsupported(
            'Unsupported real tag primary key.',
          );
        }
        final key = '${values.first}:${values[1]}';
        if (previousKey != null && previousKey.compareTo(key) >= 0) {
          throw StateError('Duplicate or unordered ordinary note tag key.');
        }
        previousKey = key;
        final bytes = utf8.encode(jsonEncode(values));
        final prefix = utf8.encode('${bytes.length}:');
        full
          ..add(prefix)
          ..add(bytes);
        tagCount++;
        if (selected.contains(jsonEncode(values.sublist(0, 2)))) {
          tags.add(List.unmodifiable(values));
        } else {
          other
            ..add(prefix)
            ..add(bytes);
          otherCount++;
        }
      }
    } finally {
      stmt.close();
    }
    full.close();
    other.close();
    final actualCount = _database
        .select('SELECT count(*) FROM main.tags')
        .single
        .columnAt(0);
    if (tagCount != actualCount || tagCount != otherCount + tags.length) {
      throw StateError('Ordinary note tag scan was incomplete.');
    }
    final config = _ordinaryPhysicalRows(
      'config',
      _ordinaryConfigColumns,
      'KEY=?',
      ['nextPos'],
      'KEY',
      primaryKey: 'KEY',
    );
    final col = _ordinaryPhysicalRows(
      'col',
      _ordinaryColColumns,
      '1=1',
      [],
      'id',
    );
    if (col.length != 1 || config.length > 1) {
      throw StateError('Unsupported ordinary note side-table row identity.');
    }
    return _OrdinaryNoteSideRows(
      List.unmodifiable(tags),
      config,
      col,
      tagCount,
      fullSink.result!.toString(),
      otherCount,
      otherSink.result!.toString(),
    );
  }

  static const _ordinaryCardColumns = [
    'id',
    'nid',
    'did',
    'ord',
    'mod',
    'usn',
    'type',
    'queue',
    'due',
    'ivl',
    'factor',
    'reps',
    'lapses',
    'left',
    'odue',
    'odid',
    'flags',
    'data',
  ];
  static const _ordinaryRevlogColumns = [
    'id',
    'cid',
    'usn',
    'ease',
    'ivl',
    'lastIvl',
    'factor',
    'time',
    'type',
  ];

  _OrdinaryCardHistory _ordinaryCardHistory(Int64 id) {
    final sqlId = _toSqlInt64(id);
    return _OrdinaryCardHistory(
      _ordinaryPhysicalRows('cards', _ordinaryCardColumns, 'nid=?', [
        sqlId,
      ], 'id'),
      _ordinaryPhysicalRows(
        'revlog',
        _ordinaryRevlogColumns,
        'cid IN (SELECT id FROM main.cards WHERE nid=?)',
        [sqlId],
        'id',
      ),
    );
  }

  void _verifyOrdinaryCardHistory(
    _OrdinaryCardHistory before,
    _OrdinaryCardHistory after,
    List<Card> added,
  ) {
    final old = {
      for (final row in before.cards) jsonEncode(row.sublist(0, 2)): row,
    };
    final next = {
      for (final row in after.cards) jsonEncode(row.sublist(0, 2)): row,
    };
    final expectedNewIds = {
      for (final card in added) jsonEncode(_templateInteger(card.id)),
    };
    if (old.length != before.cards.length ||
        next.length != after.cards.length ||
        expectedNewIds.length != added.length ||
        !old.entries.every(
          (entry) => jsonEncode(next[entry.key]) == jsonEncode(entry.value),
        ) ||
        next.keys.toSet().difference(old.keys.toSet()).length !=
            expectedNewIds.length ||
        !next.keys
            .toSet()
            .difference(old.keys.toSet())
            .containsAll(expectedNewIds) ||
        jsonEncode(before.revlog) != jsonEncode(after.revlog)) {
      throw StateError(
        'Ordinary note save changed existing cards or review history.',
      );
    }
  }

  void _verifyOrdinaryNoteWriteSchema() {
    // Stock collection tables have no triggers or foreign keys. The legacy
    // ordinary save does not specify semantics for arbitrary collateral DDL.
    if (_database
        .select(
          "SELECT name FROM main.sqlite_schema WHERE type='trigger' "
          "UNION ALL SELECT name FROM temp.sqlite_schema WHERE type='trigger'",
        )
        .isNotEmpty) {
      throw StateError('Unsupported trigger in ordinary note storage.');
    }
    if (_database.select('PRAGMA foreign_keys').single.columnAt(0) == 1) {
      for (final row in _database.select(
        "SELECT name FROM main.sqlite_schema WHERE type='table'",
      )) {
        if (_database.select(
          "SELECT id FROM pragma_foreign_key_list(?, 'main')",
          [row['name']],
        ).isNotEmpty) {
          throw StateError(
            'Unsupported foreign-key side effects in ordinary note storage.',
          );
        }
      }
    }
  }

  List<String> _ordinaryCell(_OrdinaryNoteRaw raw, String column) {
    final index = _ordinaryNoteColumns.indexOf(column) * 2;
    return raw.row.sublist(index, index + 2);
  }

  bool _ordinaryCellEquals(
    _OrdinaryNoteRaw raw,
    String column,
    List<String> expected,
  ) => jsonEncode(_ordinaryCell(raw, column)) == jsonEncode(expected);

  void _verifyOrdinaryNoteFieldShape(_OrdinaryNoteRaw raw, Notetype type) {
    if (type.isImageOcclusion ||
        raw.kind != type.config.kind ||
        type.fields.isEmpty ||
        type.fields.length != raw.fields.length ||
        type.fields.any(
          (field) => field.config.id == Int64.ZERO || field.name.isEmpty,
        ) ||
        type.fields.map((field) => field.config.id).toSet().length !=
            type.fields.length ||
        type.fields.map((field) => field.name).toSet().length !=
            type.fields.length) {
      throw SqliteOrdinaryNoteSourceUnsupported(
        'The ordinary note field structure changed.',
      );
    }
    for (final (ordinal, field) in type.fields.indexed) {
      final actual = raw.fields[ordinal];
      final expected = _templateFieldRow(type, field);
      if (field.ord != ordinal ||
          actual.length != expected.length ||
          actual[actual.length - 2] != 'blob' ||
          jsonEncode(actual.sublist(0, actual.length - 2)) !=
              jsonEncode(expected.sublist(0, expected.length - 2)) ||
          actual.last != expected.last) {
        throw SqliteOrdinaryNoteSourceUnsupported(
          'The stored note field identity changed.',
        );
      }
    }
  }

  void _verifyOrdinaryNoteTyped(_OrdinaryNoteRaw raw, Note note) {
    final expected = <String, List<String>>{
      'id': _templateInteger(note.id),
      'guid': _templateText(note.guid),
      'mid': _templateInteger(note.notetypeId),
      'mod': _templateInteger(note.mtimeSecs),
      'usn': _templateInteger(note.usn),
      'tags': _templateText(
        note.tags.isEmpty ? '' : ' ${note.tags.join(' ')} ',
      ),
      'flds': _templateText(note.fields.join('\x1f')),
      if (note.checksum != null) 'csum': _templateInteger(note.checksum!),
    };
    if (note.checksum == null ||
        note.sortField == null ||
        note.fields.length != raw.fields.length ||
        !expected.entries.every(
          (entry) => _ordinaryCellEquals(raw, entry.key, entry.value),
        ) ||
        !const [
          'text',
          'integer',
          'real',
        ].contains(_ordinaryCell(raw, 'sfld').first)) {
      throw SqliteOrdinaryNoteSourceUnsupported(
        'Unsupported or changed physical note source.',
      );
    }
    // The existing note model projects numeric sfld as text. It is not
    // authority for the original raw value: the captured fixed64/integer
    // representation above is compared directly, including for stale saves.
    if (_ordinaryCell(raw, 'sfld').first == 'text' &&
        !_ordinaryCellEquals(raw, 'sfld', _templateText(note.sortField!))) {
      throw SqliteOrdinaryNoteSourceUnsupported(
        'The note sort field projection changed.',
      );
    }
  }

  void _verifyOrdinaryNotePost(
    _OrdinaryNoteRaw before,
    _OrdinaryNoteRaw after,
    Note edited,
  ) {
    _verifyOrdinaryNoteTyped(after, edited);
    if (before.version != after.version ||
        !before.sameFields(after) ||
        !const ['id', 'guid', 'mid', 'flags', 'data'].every(
          (column) =>
              _ordinaryCellEquals(after, column, _ordinaryCell(before, column)),
        )) {
      throw StateError('Ordinary note save changed unrelated physical values.');
    }
    // Compare the derived value using the actual SQLite column affinity.
    // The resulting INTEGER/REAL/TEXT class and REAL bits are retained in
    // the complete raw after-image and compared again at readback.
    final derived = _database.select(
      'SELECT sfld COLLATE BINARY = ? FROM main.notes WHERE id=? AND mid=?',
      [
        edited.sortField,
        _toSqlInt64(edited.id),
        _toSqlInt64(edited.notetypeId),
      ],
    );
    if (derived.length != 1 || derived.single.columnAt(0) != 1) {
      throw StateError('Ordinary note derived sort field changed.');
    }
  }

  /// Captures the real row/field source on one physical connection while
  /// holding the collection mutation lease and an exclusive read-only SQL
  /// transaction. Never enter a transaction owned by another operation.
  Future<SqliteOrdinaryNoteSource> captureOrdinaryNoteSource(
    Int64 id, {
    required void Function() verifyOwner,
    bool includeWriteSideRows = false,
    Iterable<String> writeSideTags = const [],
  }) async {
    final read = await _readOrdinaryNoteEditor(
      id,
      verifyOwner: verifyOwner,
      includeEditorMetadata: false,
      includeWriteSideRows: includeWriteSideRows,
      writeSideTags: writeSideTags,
    );
    return read.source!;
  }

  /// This entry alone permits a known old/unsupported but readable note
  /// or actual Image Occlusion note to open without ordinary write rights.
  Future<SqliteOrdinaryNoteEditorRead> readOrdinaryNoteEditor(
    Int64 id, {
    required void Function() verifyOwner,
  }) => _readOrdinaryNoteEditor(
    id,
    verifyOwner: verifyOwner,
    includeEditorMetadata: true,
  );

  Future<SqliteOrdinaryNoteEditorRead> _readOrdinaryNoteEditor(
    Int64 id, {
    required void Function() verifyOwner,
    required bool includeEditorMetadata,
    bool includeWriteSideRows = false,
    Iterable<String> writeSideTags = const [],
  }) => _withExternalCollectionMutation(() async {
    verifyOwner();
    if (!ordinaryNoteSourceUsable || !_database.autocommit) {
      throw StateError('Close and reopen the collection before editing notes.');
    }
    var entered = false;
    (Object, StackTrace)? primary;
    try {
      await beginExclusive();
      entered = !_database.autocommit;
      if (!entered)
        throw StateError('Ordinary note source lock was not acquired.');
      void verifyReadableOwner() {
        verifyOwner();
        _verifyOrdinaryReadableTables();
      }

      verifyReadableOwner();
      final note = await getNote(id);
      verifyReadableOwner();
      if (note == null) throw StateError('The original note no longer exists.');
      final types = await getNotetypesByIds([NotetypeId(note.notetypeId)]);
      verifyReadableOwner();
      if (note.id != id ||
          types.length != 1 ||
          types.single.id.value != note.notetypeId) {
        throw StateError('The note changed while being read.');
      }
      final type = types.single;
      if (note.fields.length != type.fields.length) {
        throw StateError('The typed note field count does not match its type.');
      }
      SqliteOrdinaryNoteSource? source;
      // A known old physical representation can be readable without being
      // an authority for ordinary writes. IO keeps its own existing editor.
      // All model/owner/lock/shadow errors remain distinct.
      if (!includeEditorMetadata || !type.isImageOcclusion) {
        try {
          final raw = _ordinaryNoteRaw(id, note.notetypeId);
          _verifyOrdinaryNoteFieldShape(raw, type);
          _verifyOrdinaryNoteTyped(raw, note);
          final cards = _ordinaryCardHistory(id);
          _verifyOrdinaryPhysicalSchema('tags', _ordinaryTagColumns, 'tag');
          _verifyOrdinaryPhysicalSchema(
            'config',
            _ordinaryConfigColumns,
            'KEY',
          );
          _verifyOrdinaryPhysicalSchema('col', _ordinaryColColumns, 'id');
          final sideRows = includeWriteSideRows
              ? _ordinaryNoteSideRows(touchedTags: writeSideTags)
              : null;
          source = SqliteOrdinaryNoteSource._(
            this,
            note,
            type,
            raw,
            cards,
            sideRows,
            _ordinaryNoteIdentities.putIfAbsent(id, Object.new),
            _captureFieldStructureLocked(
              note.notetypeId,
              raw.fields,
              raw.kind,
              raw.version,
            ),
          );
        } on SqliteOrdinaryNoteSourceUnsupported {
          if (!includeEditorMetadata) rethrow;
        }
      }
      verifyReadableOwner();
      if (source != null &&
          (!_ordinaryNoteRaw(id, note.notetypeId).sameAs(source._raw) ||
              !_ordinaryCardHistory(id).sameAs(source._cards) ||
              (source._sideRows != null &&
                  !_ordinaryNoteSideRows(
                    touchedTags: writeSideTags,
                  ).sameAs(source._sideRows)))) {
        throw StateError('The note changed while being read.');
      }
      List<Notetype> selectable = const [];
      List<String> availableTags = const [];
      if (includeEditorMetadata) {
        final ids = await getAllNotetypeIds();
        verifyReadableOwner();
        selectable = await getNotetypesByIds(ids);
        verifyReadableOwner();
        final currentType = selectable
            .where((candidate) => candidate.id == type.id)
            .toList();
        if (currentType.length != 1 ||
            !_sameBytes(
              currentType.single.toProto().writeToBuffer(),
              type.toProto().writeToBuffer(),
            )) {
          throw StateError(
            'The selectable note type changed while being read.',
          );
        }
        availableTags = tags.allTags().map((tag) => tag.name).toList();
        verifyReadableOwner();
        final actual = await getNote(id);
        verifyReadableOwner();
        final actualTypes = await getNotetypesByIds([
          NotetypeId(note.notetypeId),
        ]);
        verifyReadableOwner();
        if (actual == null ||
            !_sameBytes(
              actual.toProto().writeToBuffer(),
              note.toProto().writeToBuffer(),
            ) ||
            actualTypes.length != 1 ||
            !_sameBytes(
              actualTypes.single.toProto().writeToBuffer(),
              type.toProto().writeToBuffer(),
            )) {
          throw StateError('The note changed while being read.');
        }
        if (source != null &&
            (!_ordinaryNoteRaw(id, note.notetypeId).sameAs(source._raw) ||
                !_ordinaryCardHistory(id).sameAs(source._cards))) {
          throw StateError('The note changed while being read.');
        }
      }
      verifyReadableOwner();
      var fieldStructure = source?.fieldStructure;
      if (fieldStructure == null) {
        // A readable note may be ineligible for exact ordinary-note save
        // (for example, legacy physical note metadata). Field identity is
        // separately capturable without authorizing that ordinary write.
        try {
          final rawType = _templateEditorRaw(
            note.notetypeId,
            unsupported: SqliteOrdinaryNoteSourceUnsupported.new,
          );
          fieldStructure = _captureFieldStructureLocked(
            note.notetypeId,
            rawType.rows['fields']!,
            type.config.kind,
            _ordinaryDataVersion(),
          );
        } on SqliteOrdinaryNoteSourceUnsupported {
          // Retain the strictly read-only viewer; do not invent a receipt.
        }
      }
      verifyReadableOwner();
      SqliteEditorNoteIdentitySource? noteIdentity;
      if (fieldStructure != null) {
        _verifyFieldStructureLocked(fieldStructure);
        if (source != null) {
          noteIdentity = SqliteEditorNoteIdentitySource._(
            this,
            note,
            source._raw,
            source._cards,
            source._identity,
            fieldStructure,
          );
        } else if (type.isImageOcclusion) {
          // IO keeps its specialized Save, but a real conversion must still
          // bind the actual original note and fields seen by its editor.
          try {
            final raw = _ordinaryNoteRaw(id, note.notetypeId);
            _verifyOrdinaryNoteTyped(raw, note);
            noteIdentity = SqliteEditorNoteIdentitySource._(
              this,
              note,
              raw,
              _ordinaryCardHistory(id),
              _ordinaryNoteIdentities.putIfAbsent(id, Object.new),
              fieldStructure,
            );
          } on SqliteOrdinaryNoteSourceUnsupported {
            // Preserve the original IO reader; unsafe conversion has no receipt.
          }
        }
      }
      verifyReadableOwner();
      noteIdentity?._verifyLocked(this, id);
      return SqliteOrdinaryNoteEditorRead._(
        note,
        type,
        selectable,
        availableTags,
        source,
        fieldStructure,
        noteIdentity,
      );
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      try {
        if (entered || !_database.autocommit) {
          _executeCached('rollback');
          if (!_database.autocommit) {
            throw StateError(
              'Ordinary note source read did not close its lock.',
            );
          }
        }
      } on Object catch (error, stack) {
        _ordinaryNoteSourceUnconfirmed = true;
        Error.throwWithStackTrace(
          SqliteOrdinaryNoteUnconfirmed(
            primary?.$1 ?? error,
            primary?.$2 ?? stack,
            releaseFailure: error,
            releaseStack: stack,
          ),
          primary?.$2 ?? stack,
        );
      }
      // Do not report a receipt after a stale owner transition while closing
      // the read transaction. Keep the original primary if there was one.
      if (primary == null) verifyOwner();
    }
  });

  /// Updates an existing note with Anki Core's editor-save behavior.
  ///
  /// The operation compares semantic content before preparing fields, keeps
  /// the stored timestamp on no-op detection, resolves the stored notetype and
  /// normalization setting, and adds any newly required cards in the same
  /// savepoint as the note update. Existing cards are left untouched. The
  /// returned undo record contains Core's old-note snapshot, and this storage
  /// records its inverse in the same bounded collection journal used by
  /// callback-backed collection operations.
  Future<ExistingNoteUpdateResult> updateExistingNote(
    Note edited, {
    EditorMediaBeforeNoteWrite? prepareEditorMedia,
    SqliteOrdinaryNoteSaveAdmission? ordinaryAdmission,
  }) => _serializeNoteUpdate(() async {
    final operationDone = await _acquireCollectionUndoOperation();
    if (ordinaryAdmission == null && prepareEditorMedia == null) {
      _collectionUndoStepCounter++;
    }
    Session? session;
    var ownTransaction = false;
    var checkedAutocommit = false;
    var commitAttempted = false;
    var rollbackAttempted = false;
    (Object, StackTrace)? primaryFailure;
    try {
      if (ordinaryAdmission != null) {
        if ((prepareEditorMedia != null &&
                !ordinaryAdmission.allowEditorMedia) ||
            !_database.autocommit) {
          throw StateError(
            'Ordinary note admission requires its own transaction.',
          );
        }
        ordinaryAdmission._verifyOwner(this);
        checkedAutocommit = true;
        await beginExclusive();
        ownTransaction = !_database.autocommit;
        if (!ownTransaction) {
          throw StateError('Ordinary note transaction did not begin.');
        }
        ordinaryAdmission._verifyBeforeWrite(this, edited);
      }
      session = _createCollectionUndoSession();
      final operationTimeMillis =
          _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
      final historyGenerationAtStart =
          _collectionUndoExternalMutationGeneration;
      final result = await runZoned(
        () => _updateExistingNote(
          edited,
          operationTimeMillis: operationTimeMillis,
          prepareEditorMedia: prepareEditorMedia,
          ordinaryAdmission: ordinaryAdmission,
        ),
        zoneValues: {_collectionUndoOperationZoneKey: this},
      );
      if (result.changed) {
        final changeset = session.changeset();
        final typedChanges = _collectionUndoChangesFromChangeset(changeset);
        if (ordinaryAdmission == null) _noteUpdateUndoCounter++;
        final record = result.undoRecord!;
        final afterMillis = _readInt64(
          _database.select('SELECT mod FROM col').single['mod'],
        );
        final step = _ExistingNoteUpdateUndoStep(
          before: record.oldNote,
          after: result.note,
          addedCards: result.addedCards,
          addedTags: record.addedTags,
          collectionMtimeBefore: record.collectionMtimeMillis,
          collectionMtimeAfter: afterMillis,
          nextCardPositionConfigBefore: record.nextCardPositionConfigBefore,
          nextCardPositionConfigAfter: record.nextCardPositionConfigAfter,
          operationTimestampSecs: operationTimeMillis ~/ 1000,
        );
        if (_collectionUndoExternalMutationGeneration !=
            historyGenerationAtStart) {
          if (ordinaryAdmission != null) {
            throw StateError('Ordinary note history changed before commit.');
          }
          return result;
        }
        final coalesceTimeSecs =
            (_nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch) ~/
            1000;
        final prior = _collectionUndoSteps.isEmpty
            ? null
            : _collectionUndoSteps.last;
        if (ordinaryAdmission == null) {
          // Keep the original unguarded journal behavior and ordering.
          _collectionRedoSteps.clear();
          if (prior?.actions.every(
                    (action) => action.ordinaryNoteChangesets == null,
                  ) ==
                  true &&
              (prior?.noteUpdate?.canCoalesceWith(
                    step,
                    coalesceTimeSecs: coalesceTimeSecs,
                  ) ??
                  false)) {
            final merged = prior!.noteUpdate!.coalesceAfter(step);
            final mergedChanges = _mergeCollectionUndoChanges(
              prior.changes.toList(),
              typedChanges,
            );
            _collectionUndoSteps[_collectionUndoSteps.length -
                1] = _noteUpdateJournalStep(
              merged,
              counter: prior.counter,
              changes: mergedChanges,
            );
          } else {
            _collectionUndoSteps.add(
              _noteUpdateJournalStep(step, changes: typedChanges),
            );
            if (_collectionUndoSteps.length > 30) {
              _collectionUndoSteps.removeAt(0);
            }
          }
        } else {
          // Guarded history must never rebind a model's text projection of
          // sfld, as that can lose physical REAL or imported numeric bits.
          // Capture the actual SQL forward and inverse bytes before COMMIT.
          _verifyOrdinaryNoteChangeset(
            changeset,
            result,
            ordinaryAdmission,
            step,
          );
          if (changeset.isEmpty) {
            throw StateError('Ordinary note write has no exact inverse.');
          }
          final captured = _OrdinaryNoteReplayChange(
            changeset,
            -changeset,
            ordinaryAdmission.source._raw,
            ordinaryAdmission._after!,
            ordinaryAdmission._beforeCards!,
            ordinaryAdmission._afterCards!,
            ordinaryAdmission._beforeSideRows!,
            ordinaryAdmission._afterSideRows!,
            step,
          );
          final priorExact = prior?.actions.length == 1
              ? prior!.actions.single.ordinaryNoteChangesets
              : null;
          final canCoalesce =
              priorExact != null &&
              (prior?.noteUpdate?.canCoalesceWith(
                    step,
                    coalesceTimeSecs: coalesceTimeSecs,
                  ) ??
                  false);
          final _CollectionUndoStep planned;
          if (canCoalesce) {
            final merged = prior!.noteUpdate!.coalesceAfter(step);
            final mergedChanges = _mergeCollectionUndoChanges(
              prior.changes.toList(),
              typedChanges,
            );
            planned = _ordinaryNoteJournalStep(
              merged,
              counter: prior.counter,
              changes: mergedChanges,
              changesets: [...priorExact, captured],
            );
          } else {
            planned = _ordinaryNoteJournalStep(
              step,
              counter: _collectionUndoStepCounter + 1,
              changes: typedChanges,
              changesets: [captured],
            );
          }
          // No await or intervening action between final verification and
          // COMMIT. The original synchronous note SAVEPOINT has released
          // only its inner savepoint, not this outer write transaction.
          ordinaryAdmission._verifyBeforeCommit(this, result.note);
          commitAttempted = true;
          _executeCached('commit');
          if (!_database.autocommit) {
            throw StateError('Ordinary note commit was not confirmed.');
          }
          ownTransaction = false;
          ordinaryAdmission._committed = true;
          _invalidateOrdinaryNoteIdentity(edited.id);
          _collectionUndoStepCounter++;
          _noteUpdateUndoCounter++;
          _collectionRedoSteps.clear();
          if (canCoalesce) {
            _collectionUndoSteps[_collectionUndoSteps.length - 1] = planned;
          } else {
            _collectionUndoSteps.add(planned);
            if (_collectionUndoSteps.length > 30) {
              _collectionUndoSteps.removeAt(0);
            }
          }
        }
        _collectionUndoGeneration++;
        _collectionUndoLastEntryGeneration = _collectionUndoGeneration;
        await _flushIfAutocommit(preserveNoteUpdateHistory: true);
      } else if (ordinaryAdmission != null) {
        // A guarded semantic no-op is a read-only admission. Preserve the
        // current Undo/Redo stack and its actual generation/counter.
        ordinaryAdmission._verifyBeforeWrite(this, edited);
        if (ordinaryAdmission._beforeCards == null ||
            !_ordinaryCardHistory(
              edited.id,
            ).sameAs(ordinaryAdmission._beforeCards!)) {
          throw StateError('Ordinary note card history changed before no-op.');
        }
        rollbackAttempted = true;
        _executeCached('rollback');
        if (!_database.autocommit) {
          throw StateError('Ordinary note no-op lock was not released.');
        }
        ownTransaction = false;
      } else if (prepareEditorMedia == null &&
          _collectionRedoSteps.isNotEmpty) {
        // Core starts a normal undoable step before it knows whether the
        // operation changes anything, so even a semantic no-op invalidates
        // redo history.
        _collectionRedoSteps.clear();
        _collectionUndoGeneration++;
      }
      return result;
    } on Object catch (error, stack) {
      primaryFailure = (error, stack);
      if (ordinaryAdmission != null) {
        var rollbackConfirmed = true;
        var rolledBackOwn = false;
        (Object, StackTrace)? release;
        // Autocommit was observed true after acquiring our storage lock.
        // If BEGIN threw after entering, it can only be our transaction.
        if (ownTransaction || (checkedAutocommit && !_database.autocommit)) {
          if (!_database.autocommit && !rollbackAttempted) {
            try {
              rollbackAttempted = true;
              _executeCached('rollback');
              if (!_database.autocommit) {
                throw StateError('Ordinary note rollback was not confirmed.');
              }
              rolledBackOwn = true;
            } on Object catch (failure, failureStack) {
              rollbackConfirmed = false;
              release = (failure, failureStack);
              _ordinaryNoteSourceUnconfirmed = true;
            }
          } else if (!commitAttempted || !_database.autocommit) {
            // We did not request COMMIT, or our one release failed. An unexpectedly lost lock cannot
            // authorize another edit through this same owner.
            rollbackConfirmed = false;
            _ordinaryNoteSourceUnconfirmed = true;
          }
        }
        if ((commitAttempted && !rolledBackOwn) ||
            !rollbackConfirmed ||
            ordinaryAdmission._committed) {
          ordinaryAdmission._uncertain = true;
          _invalidateOrdinaryNoteIdentity(edited.id);
          Error.throwWithStackTrace(
            SqliteOrdinaryNoteUnconfirmed(
              error,
              stack,
              releaseFailure: release?.$1,
              releaseStack: release?.$2,
            ),
            stack,
          );
        }
      }
      rethrow;
    } finally {
      if (ordinaryAdmission == null) {
        session?.delete();
        _releaseCollectionUndoOperation(operationDone);
      } else {
        try {
          session?.delete();
        } on Object catch (error, stack) {
          // Once a real committed write exists a failed session release is
          // an uncertain result, never an invitation to repeat the Save.
          if (ordinaryAdmission._committed || ordinaryAdmission._uncertain) {
            ordinaryAdmission._uncertain = true;
            _invalidateOrdinaryNoteIdentity(edited.id);
          }
          if (primaryFailure == null) {
            if (ordinaryAdmission._uncertain) {
              Error.throwWithStackTrace(
                SqliteOrdinaryNoteUnconfirmed(error, stack),
                stack,
              );
            }
            Error.throwWithStackTrace(error, stack);
          }
          // Preserve the operation's original primary stack.
        } finally {
          _releaseCollectionUndoOperation(operationDone);
        }
      }
    }
  });

  /// Compatibility view for the most recent note update in the shared journal.
  ExistingNoteUpdateUndoStatus get existingNoteUpdateUndoStatus =>
      ExistingNoteUpdateUndoStatus(
        canUndo:
            _collectionUndoSteps.isNotEmpty &&
            _collectionUndoSteps.last.noteUpdate != null,
        canRedo:
            _collectionRedoSteps.isNotEmpty &&
            _collectionRedoSteps.last.noteUpdate != null,
        lastStep: _noteUpdateUndoCounter,
      );

  _CollectionUndoStep _noteUpdateJournalStep(
    _ExistingNoteUpdateUndoStep step, {
    int? counter,
    List<CollectionUndoChange> changes = const [],
  }) => _CollectionUndoStep(
    label: CollectionUndoOperation.updateNote.name,
    counter: counter ?? _collectionUndoStepCounter,
    noteUpdate: step,
    actions: [
      _CollectionUndoAction(
        undo: () async => _applyExistingNoteUpdateUndoStep(step, undo: true),
        redo: () async => _applyExistingNoteUpdateUndoStep(step, undo: false),
        changes: changes,
      ),
    ],
  );

  _CollectionUndoStep _ordinaryNoteJournalStep(
    _ExistingNoteUpdateUndoStep step, {
    required int counter,
    required List<CollectionUndoChange> changes,
    required List<_OrdinaryNoteReplayChange> changesets,
  }) => _CollectionUndoStep(
    label: CollectionUndoOperation.updateNote.name,
    counter: counter,
    noteUpdate: step,
    actions: [
      _CollectionUndoAction(
        ordinaryNoteChangesets: List.unmodifiable(changesets),
        ordinaryNoteUpdate: step,
        changes: List.unmodifiable(changes),
      ),
    ],
  );

  Map<String, List<String>> _ordinaryRowsByKey(List<List<String>> rows) {
    final result = <String, List<String>>{};
    for (final row in rows) {
      final key = jsonEncode(row.sublist(0, 2));
      if (result.containsKey(key))
        throw StateError('Duplicate ordinary note history row identity.');
      result[key] = row;
    }
    return result;
  }

  List<String> _ordinaryHistoryCell(Object? value) {
    if (value == null) return ['null', ''];
    if (value is int || value is BigInt || value is Int64) {
      return _templateInteger(value is Int64 ? value : _readInt64(value));
    }
    if (value is String) return _templateText(value);
    if (value is List<int>) return _templateBlob(value);
    if (value is double && value.isFinite)
      return _ordinaryPhysicalCell('real', value);
    throw StateError('Ordinary note history has an unknown physical cell.');
  }

  void _verifyOrdinaryNoteChangeset(
    Changeset changeset,
    ExistingNoteUpdateResult result,
    SqliteOrdinaryNoteSaveAdmission admission,
    _ExistingNoteUpdateUndoStep step,
  ) {
    final beforeSides = admission._beforeSideRows!;
    final afterSides = admission._afterSideRows!;
    final afterTags = _ordinaryRowsByKey(afterSides.tags);
    final newTagKeys = step.addedTags
        .map((tag) => jsonEncode(_templateText(tag)))
        .toSet();
    // Before any SQL we streamed every actual tag. After SQL, excluding
    // only the actual newly inserted names must reproduce that entire
    // raw digest and count. No old tag with those keys can have existed,
    // and no unrelated tag may have changed or disappeared.
    if (beforeSides.tags.isNotEmpty ||
        beforeSides.tagCount != beforeSides.otherTagCount ||
        beforeSides.tagDigest != beforeSides.otherTagDigest ||
        beforeSides.tagCount != afterSides.otherTagCount ||
        beforeSides.tagDigest != afterSides.otherTagDigest ||
        afterSides.tagCount != beforeSides.tagCount + newTagKeys.length ||
        newTagKeys.length != step.addedTags.length ||
        afterTags.length != newTagKeys.length ||
        !afterTags.keys.toSet().containsAll(newTagKeys)) {
      throw StateError('Ordinary note wrote unexpected physical tags.');
    }
    for (final tag in step.addedTags) {
      final row = afterTags[jsonEncode(_templateText(tag))];
      final expected = [
        ..._templateText(tag),
        ..._templateInteger(-1),
        ..._templateInteger(1),
        'null',
        '',
      ];
      if (jsonEncode(row) != jsonEncode(expected)) {
        throw StateError('Ordinary note added a noncanonical tag row.');
      }
    }
    final expectedCol = [...beforeSides.col.single];
    final modIndex = _ordinaryColColumns.indexOf('mod') * 2;
    if (jsonEncode(expectedCol.sublist(modIndex, modIndex + 2)) !=
        jsonEncode(_templateInteger(step.collectionMtimeBefore))) {
      throw StateError('Ordinary note source collection stamp differs.');
    }
    expectedCol.replaceRange(
      modIndex,
      modIndex + 2,
      _templateInteger(step.collectionMtimeAfter),
    );
    if (jsonEncode(expectedCol) != jsonEncode(afterSides.col.single)) {
      throw StateError('Ordinary note wrote unexpected collection metadata.');
    }
    List<List<String>> configRows(ExistingNoteUpdateConfigSnapshot? value) =>
        value == null
        ? []
        : [
            [
              ..._templateText(value.key),
              ..._templateInteger(value.usn),
              ..._templateInteger(value.mtimeSecs),
              ..._templateBlob(value.value),
            ],
          ];
    if (jsonEncode(beforeSides.config) !=
            jsonEncode(configRows(step.nextCardPositionConfigBefore)) ||
        jsonEncode(afterSides.config) !=
            jsonEncode(configRows(step.nextCardPositionConfigAfter)) ||
        (jsonEncode(beforeSides.config) != jsonEncode(afterSides.config) &&
            result.addedCards.isEmpty)) {
      throw StateError('Ordinary note wrote unexpected next-position data.');
    }

    final scopes =
        <String, (List<String>, List<List<String>>, List<List<String>>)>{
          'notes': (
            _ordinaryNoteColumns,
            [admission.source._raw.row],
            [admission._after!.row],
          ),
          'cards': (
            _ordinaryCardColumns,
            admission._beforeCards!.cards,
            admission._afterCards!.cards,
          ),
          'tags': (_ordinaryTagColumns, beforeSides.tags, afterSides.tags),
          'config': (
            _ordinaryConfigColumns,
            beforeSides.config,
            afterSides.config,
          ),
          'col': (_ordinaryColColumns, beforeSides.col, afterSides.col),
        };
    final expected =
        <(String, String), (List<String>, List<String>?, List<String>?)>{};
    for (final entry in scopes.entries) {
      final (columns, before, after) = entry.value;
      final old = _ordinaryRowsByKey(before);
      final next = _ordinaryRowsByKey(after);
      for (final key in {...old.keys, ...next.keys}) {
        if (jsonEncode(old[key]) != jsonEncode(next[key])) {
          expected[(entry.key, key)] = (columns, old[key], next[key]);
        }
      }
    }
    if (!expected.keys.any((key) => key.$1 == 'notes')) {
      throw StateError(
        'Ordinary note changed result has no physical note change.',
      );
    }
    final iterator = changeset.iterator;
    (Object, StackTrace)? primary;
    try {
      while (iterator.moveNext()) {
        final change = iterator.current;
        final columns = scopes[change.table]?.$1;
        if (columns == null || change.columnCount != columns.length) {
          throw StateError(
            'Ordinary note history has an unknown table or schema.',
          );
        }
        // The table is an already admitted, fixed physical table. Use actual
        // main schema column positions for the raw SQLite operation, not the
        // public history disclosure (which intentionally adds noteTags).
        final schema = _database.select(
          'PRAGMA main.table_info(${change.table})',
        );
        final actualSchema = schema
            .map((row) => row['name'] as String)
            .toList();
        if (actualSchema.length != columns.length ||
            jsonEncode(actualSchema) != jsonEncode(columns) ||
            schema[actualSchema.indexOf(columns.first)]['pk'] != 1) {
          throw StateError(
            'Ordinary note history has an unknown table or schema.',
          );
        }
        if ((change.oldValues != null &&
                change.oldValues!.length != columns.length) ||
            (change.newValues != null &&
                change.newValues!.length != columns.length)) {
          throw StateError('Ordinary note history row width changed.');
        }
        final pk = actualSchema.indexOf(columns.first);
        final rawKey = change.oldValues?[pk] ?? change.newValues?[pk];
        if (rawKey == null)
          throw StateError('Ordinary note history omitted a primary key.');
        final match = expected.remove((
          change.table,
          jsonEncode(_ordinaryHistoryCell(rawKey)),
        ));
        if (match == null)
          throw StateError(
            'Ordinary note history has an unexpected or duplicate row.',
          );
        final (actualColumns, before, after) = match;
        final operation = before == null
            ? SqliteUpdateKind.insert
            : after == null
            ? SqliteUpdateKind.delete
            : SqliteUpdateKind.update;
        if (change.operation != operation ||
            (before == null) != (change.oldValues == null) ||
            (after == null) != (change.newValues == null) ||
            (change.oldValues != null &&
                change.oldValues!.length != actualColumns.length) ||
            (change.newValues != null &&
                change.newValues!.length != actualColumns.length)) {
          throw StateError(
            'Ordinary note history has an incorrect row operation.',
          );
        }
        for (final (index, column) in actualColumns.indexed) {
          final actualIndex = actualSchema.indexOf(column);
          final oldRaw = before?.sublist(index * 2, index * 2 + 2);
          final newRaw = after?.sublist(index * 2, index * 2 + 2);
          final changed = jsonEncode(oldRaw) != jsonEncode(newRaw);
          bool matches(Object? value, List<String>? raw) {
            if (raw == null) return value == null;
            // The public iterator represents both omitted values and SQL
            // NULL as null. Complete physical pre/post rows, not this sparse
            // projection, determine actual presence and replay verification.
            if (value == null && !changed) return true;
            return jsonEncode(_ordinaryHistoryCell(value)) == jsonEncode(raw);
          }

          if (!matches(change.oldValues?[actualIndex], oldRaw) ||
              !matches(change.newValues?[actualIndex], newRaw)) {
            throw StateError(
              'Ordinary note history omitted or projected a physical cell.',
            );
          }
        }
      }
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      try {
        iterator.finalize();
      } on Object catch (error, stack) {
        if (primary == null) Error.throwWithStackTrace(error, stack);
      }
    }
    if (expected.isNotEmpty) {
      throw StateError('Ordinary note history omitted a physical row.');
    }
  }

  /// Invalidates the scoped history after direct substore writes or a caller
  /// transaction that changes collection state outside this adapter.
  void discardExistingNoteUpdateUndoHistory() {
    if (identical(Zone.current[_collectionUndoOperationZoneKey], this)) return;
    _collectionUndoExternalMutationGeneration++;
    _collectionUndoSteps.clear();
    _collectionRedoSteps.clear();
    _collectionUndoGeneration++;
  }

  void _invalidateOperationHistoryAfterSubstoreWrite() {
    discardExistingNoteUpdateUndoHistory();
  }

  /// Reverts the latest successful [updateExistingNote] operation.
  Future<void> undoLastExistingNoteUpdate() => _serializeNoteUpdate(() async {
    if (_collectionUndoSteps.isEmpty ||
        _collectionUndoSteps.last.noteUpdate == null) {
      throw StateError('no existing-note update to undo');
    }
    await undoLastCollectionOperation();
  });

  /// Reapplies the latest undone [updateExistingNote] operation.
  Future<void> redoLastExistingNoteUpdate() => _serializeNoteUpdate(() async {
    if (_collectionRedoSteps.isEmpty ||
        _collectionRedoSteps.last.noteUpdate == null) {
      throw StateError('no existing-note update to redo');
    }
    await redoLastCollectionOperation();
  });

  Future<T> _withExternalCollectionMutation<T>(
    FutureOr<T> Function() mutation,
  ) async {
    if (identical(Zone.current[_collectionUndoOperationZoneKey], this) ||
        identical(Zone.current[_externalCollectionMutationZoneKey], this) ||
        identical(Zone.current[_closeMigrationMutationZoneKey], this)) {
      return await mutation();
    }
    if (_closing || _connectionClosed || _closed) {
      throw StateError('collection storage is closing');
    }
    final operationDone = await _acquireCollectionUndoOperation();
    try {
      if (_closing || _connectionClosed || _closed) {
        throw StateError('collection storage is closing');
      }
      return await runZoned(
        () async => await mutation(),
        zoneValues: {_externalCollectionMutationZoneKey: this},
      );
    } finally {
      _releaseCollectionUndoOperation(operationDone);
    }
  }

  Future<T> _serializeNoteUpdate<T>(Future<T> Function() operation) {
    final result = _existingNoteUpdateQueue.then((_) => operation());
    _existingNoteUpdateQueue = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  void _applyExistingNoteUpdateUndoStep(
    _ExistingNoteUpdateUndoStep step, {
    required bool undo,
  }) {
    if (_closing || _connectionClosed || _closed) {
      throw StateError('collection storage is closing');
    }
    _database.execute('SAVEPOINT core_note_update_undo');
    try {
      if (undo) {
        for (final card in step.addedCards.reversed) {
          _database.execute('DELETE FROM cards WHERE id = ?', [
            _toSqlInt64(card.id),
          ]);
        }
        _noteStorage.updateNote(copyNote(step.before));
        for (final tag in step.addedTags.reversed) {
          _tagStorage.removeSingleTag(tag);
        }
        _restoreExistingNoteUpdateConfigSnapshot(
          step.nextCardPositionConfigBefore,
        );
        _database.execute('UPDATE col SET mod = ?', [
          _toSqlInt64(step.collectionMtimeBefore),
        ]);
      } else {
        _noteStorage.updateNote(copyNote(step.after));
        for (final tag in step.addedTags) {
          _database.execute(
            'INSERT OR IGNORE INTO tags (tag, usn, collapsed) VALUES (?, -1, 1)',
            [tag],
          );
        }
        for (final card in step.addedCards) {
          _database.execute(
            '''
INSERT OR REPLACE INTO cards (
  id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps,
  lapses, left, odue, odid, flags, data
) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
''',
            [_toSqlInt64(card.id), ..._cardValues(card)],
          );
        }
        _restoreExistingNoteUpdateConfigSnapshot(
          step.nextCardPositionConfigAfter,
        );
        _database.execute('UPDATE col SET mod = ?', [
          _toSqlInt64(step.collectionMtimeAfter),
        ]);
      }
      _database.execute('RELEASE core_note_update_undo');
    } catch (error, stackTrace) {
      try {
        _database.execute('ROLLBACK TO core_note_update_undo');
        _database.execute('RELEASE core_note_update_undo');
      } catch (_) {
        // Preserve the original failure.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// One journal entry for all replacements, including derived fields and
  /// generated cards. Reject stale previews within the write transaction.
  Future<bool> replaceSelectedText(
    List<Note> expected,
    Map<Int64, Int64> cardNotes,
    bool wholeNotes,
    String search,
    String replacement,
  ) {
    if (search.isEmpty || expected.isEmpty || search == replacement) {
      throw ArgumentError('Empty replacement plan');
    }
    return _serializeNoteUpdate(
      () => runUndoableCollectionOperation(
        label: 'Find and replace',
        operation: CollectionUndoOperation.custom,
        apply: () async {
          final now =
              _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
          final selected = await getCardsByIds(cardNotes.keys.toList());
          if (selected.length != cardNotes.length ||
              selected.any((c) => cardNotes[c.id] != c.noteId)) {
            throw StateError('Selected cards changed');
          }
          if (wholeNotes) {
            final current = await cardsOfNotes(
              cardNotes.values.toSet().toList(),
            );
            if (current.values.expand((v) => v).length != selected.length) {
              throw StateError('Note cards changed');
            }
          }
          for (final snapshot in expected) {
            final current = await getNote(snapshot.id);
            if (current == null || current.toProto() != snapshot.toProto()) {
              throw StateError('Selection changed');
            }
            final original = List<String>.of(current.fields);
            current.fieldsMut().replaceRange(
              0,
              original.length,
              original.map((value) => value.replaceAll(search, replacement)),
            );
            await _updateExistingNote(current, operationTimeMillis: now);
          }
        },
      ),
    );
  }

  static String normalizeTagPath(String tag) => tag
      .split('::')
      .map((component) {
        final cleaned = unorm
            .nfc(component)
            .replaceAll(RegExp(r'[\x00-\x1f\x7f \u3000]'), '')
            .trim();
        return cleaned.isEmpty ? 'blank' : cleaned;
      })
      .join('::');

  /// Applies a tag change to selected notes as one undoable operation.
  Future<bool> changeSelectedNoteTags(
    List<Note> expected,
    Map<Int64, Int64> cardNotes,
    String tag, {
    required bool remove,
  }) {
    if (tag.isEmpty || expected.isEmpty) {
      throw ArgumentError('Empty tag plan');
    }
    var changed = false;
    return _serializeNoteUpdate(
      () => runUndoableCollectionOperation(
        label: remove ? 'Remove tags' : 'Add tags',
        operation: CollectionUndoOperation.custom,
        apply: () async {
          final now =
              _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
          final selected = await getCardsByIds(cardNotes.keys.toList());
          if (selected.length != cardNotes.length ||
              selected.any((c) => cardNotes[c.id] != c.noteId)) {
            throw StateError('Selected cards changed');
          }
          final foldedTag = unicodeCaseFold(normalizeTagPath(tag));
          for (final snapshot in expected) {
            final note = await getNote(snapshot.id);
            if (note == null || note.toProto() != snapshot.toProto()) {
              throw StateError('Selection changed');
            }
            final oldTags = List<String>.of(note.tags);
            if (remove) {
              note.tags.removeWhere((existing) {
                final folded = unicodeCaseFold(normalizeTagPath(existing));
                return folded == foldedTag || folded.startsWith('$foldedTag::');
              });
            } else if (!note.tags.any(
              (existing) =>
                  unicodeCaseFold(normalizeTagPath(existing)) == foldedTag,
            )) {
              note.tags.add(tag);
            }
            if (note.tags.toSet().length != oldTags.toSet().length ||
                !note.tags.toSet().containsAll(oldTags)) {
              // Tags alone must never regenerate absent sibling cards.
              _canonifyEditedTags(note);
              note.markModified(-1, mtimeSecs: now ~/ 1000);
              _noteStorage.updateNote(note);
              _database.execute('UPDATE col SET mod = ?', [now]);
              changed = true;
            }
          }
        },
      ),
    ).then((_) => changed);
  }

  Future<ExistingNoteUpdateResult> _updateExistingNote(
    Note edited, {
    required int operationTimeMillis,
    EditorMediaBeforeNoteWrite? prepareEditorMedia,
    SqliteOrdinaryNoteSaveAdmission? ordinaryAdmission,
  }) async {
    if (_closing || _connectionClosed || _closed) {
      throw StateError('collection storage is closing');
    }
    final original = await getNote(edited.id);
    if (original == null) throw StateError('note not found: ${edited.id}');
    ordinaryAdmission?._verifyOriginal(this, original);

    // Core's note_differs_from_db ignores stored derived values and trusts
    // the persisted mtime over a stale editor copy.
    final candidate = copyNote(edited)
      ..mtimeSecs = original.mtimeSecs
      ..fieldsMut();
    edited.mtimeSecs = original.mtimeSecs;
    final editorNormalizeText = prepareEditorMedia == null
        ? null
        : _normalizeNoteText;
    if (editorNormalizeText != null) {
      // Compare the projected *persisted* fields on the scoped path. In
      // particular, a no-op must not publish a normalized filename while
      // leaving a previously persisted, non-normalized reference behind.
      final projected = candidate.fields
          .map(
            (value) =>
                normalizeNoteField(value, normalizeText: editorNormalizeText),
          )
          .toList(growable: false);
      candidate.fieldsMut().setAll(0, projected);
    }
    final unchanged = !_semanticNoteDiffers(original, candidate);
    if (unchanged && prepareEditorMedia == null) {
      return ExistingNoteUpdateResult(
        changed: false,
        note: edited,
        addedCards: const [],
      );
    }

    final notetypes = await getNotetypesByIds([NotetypeId(edited.notetypeId)]);
    if (notetypes.isEmpty) {
      throw StateError('edited note type not found: ${edited.notetypeId}');
    }
    final notetype = notetypes.single;
    final existingCards = await allCardsOfNote(edited.id);
    final normalizeText = editorNormalizeText ?? _normalizeNoteText;
    if (prepareEditorMedia != null) {
      // The real ordinary source is still held under the actual outer
      // transaction before any driver publication or draft status change.
      ordinaryAdmission?._verifyBeforeWrite(this, original);
      if (original.notetypeId != edited.notetypeId) {
        throw StateError('The original editor note type changed.');
      }
      final mediaStamp = ordinaryAdmission == null
          ? null
          : _fieldCallbackStamp();
      await _runEditorMediaBeforeNoteWrite(
        notetype,
        prepareEditorMedia,
        normalizeText,
      );
      if (mediaStamp != null && _fieldCallbackStamp() != mediaStamp) {
        throw StateError('Editor media preparation changed database state.');
      }
      ordinaryAdmission?._verifyBeforeWrite(this, original);
      if (unchanged) {
        return ExistingNoteUpdateResult(
          changed: false,
          note: edited,
          addedCards: const [],
        );
      }
      if (ordinaryAdmission == null) _collectionUndoStepCounter++;
    }
    final nextPositionConfigBefore = _readExistingNoteUpdateConfigSnapshot(
      'nextPos',
    );
    final collectionMtimeMillis = _readInt64(
      _database.select('SELECT mod FROM col').single['mod'],
    );
    final modifiedAtMillis = operationTimeMillis;

    // No await occurs inside this savepoint. The update queue prevents stale
    // concurrent editor saves, and synchronous row writes cannot interleave
    // with other storage calls before release.
    ordinaryAdmission?._beginWrite(this, edited, notetype);
    _database.execute('SAVEPOINT core_update_existing_note');
    late final ExistingNoteUpdateResult result;
    try {
      final addedTags = _canonifyEditedTags(edited);
      edited.prepareForUpdate(notetype, normalizeText: normalizeText);
      edited.markModified(-1, mtimeSecs: modifiedAtMillis ~/ 1000);

      _noteStorage.updateNote(edited);
      final addedCards = <Card>[];
      final requiredOrdinals = _requiredCardOrdinals(
        edited,
        notetype,
        existingCards,
      );
      if (requiredOrdinals.isNotEmpty) {
        final targetDeck = _deckForGeneratedCard(
          existingCards,
          notetype.id.value,
        );
        final existingDue = _existingNewCardDue(existingCards);
        final duePosition = existingDue == null
            ? _nextGeneratedCardPosition()
            : null;
        for (final ordinal in requiredOrdinals) {
          final templateIndex = notetype.isCloze ? 0 : ordinal;
          final templateTarget = notetype.isCloze
              ? Int64.ZERO
              : notetype.templates[templateIndex].config.targetDeckId;
          final deckId = _deckForAdding(
            templateTarget == Int64.ZERO ? targetDeck : templateTarget,
          );
          final due = existingDue ?? _dueForDeck(duePosition!, deckId);
          final card = Card.newCard(
            noteId: edited.id,
            templateIdx: ordinal,
            deckId: deckId,
            due: due,
          );
          final id = _addCardSync(card);
          addedCards.add(_cardWithId(card, id));
        }
      }
      _database.execute('UPDATE col SET mod = ?', [modifiedAtMillis]);
      ordinaryAdmission?._captureAfterWrite(
        this,
        edited,
        addedCards,
        addedTags,
      );
      _database.execute('RELEASE core_update_existing_note');
      result = ExistingNoteUpdateResult(
        changed: true,
        note: edited,
        addedCards: List.unmodifiable(addedCards),
        undoRecord: UpdatedNoteUndoRecord(
          original,
          collectionMtimeMillis: collectionMtimeMillis,
          nextCardPositionConfigBefore: nextPositionConfigBefore,
          nextCardPositionConfigAfter: _readExistingNoteUpdateConfigSnapshot(
            'nextPos',
          ),
          addedTags: addedTags,
        ),
      );
    } catch (error, stackTrace) {
      try {
        _database.execute('ROLLBACK TO core_update_existing_note');
        _database.execute('RELEASE core_update_existing_note');
      } catch (_) {
        // Keep the operation's original failure observable.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
    return result;
  }

  /// Current persistence policy for ordinary editor field projection.
  bool get editorNormalizesNoteText => _normalizeNoteText;

  bool get _normalizeNoteText {
    final value =
        readCollectionConfig('normalize_note_text') ??
        readCollectionConfig('normalizeNoteText');
    return value is bool ? value : true;
  }

  List<String> _canonifyEditedTags(Note note) {
    final canonicalByFoldedName = <String, String>{};
    final addedTags = <String>[];
    for (final raw in note.tags) {
      for (final tag in raw.split(RegExp(r'[ \u3000]+'))) {
        if (tag.isEmpty) continue;
        final normalized = normalizeTagPath(tag);
        var preferred = _tagStorage.preferredTagCase(normalized);
        if (preferred == null) {
          final components = normalized.split('::');
          for (
            var parentCount = components.length - 1;
            parentCount > 0 && preferred == null;
            parentCount--
          ) {
            final parent = components.take(parentCount).join('::');
            final storedParent = _tagStorage.preferredTagCase(parent);
            if (storedParent != null) {
              preferred =
                  '$storedParent::${components.skip(parentCount).join('::')}';
            }
          }
        }
        final finalName = preferred ?? normalized;
        final folded = unicodeCaseFold(finalName);
        canonicalByFoldedName.putIfAbsent(folded, () => finalName);
        if (_tagStorage.preferredTagCase(finalName) == null) {
          _database.execute(
            'INSERT OR IGNORE INTO tags (tag, usn, collapsed) VALUES (?, -1, 1)',
            [finalName],
          );
          addedTags.add(finalName);
        }
      }
    }
    final canonical = canonicalByFoldedName.keys.toList()..sort();
    note.tags
      ..clear()
      ..addAll(canonical.map((folded) => canonicalByFoldedName[folded]!));
    return addedTags;
  }

  List<int> _requiredCardOrdinals(
    Note note,
    Notetype notetype,
    List<Card> existing,
  ) {
    final existingOrds = existing.map((card) => card.templateIdx).toSet();
    final ordinals = <int>[];
    if (notetype.isCloze) {
      final clozes = clozeNumbersInFields(
        note.fields,
      ).map((number) => (number - 1).clamp(0, 499)).toSet();
      ordinals.addAll(
        clozes.where((ordinal) => !existingOrds.contains(ordinal)),
      );
    } else {
      for (var ordinal = 0; ordinal < notetype.templates.length; ordinal++) {
        if (existingOrds.contains(ordinal)) {
          continue;
        }
        if (_normalTemplateRendersForNote(note, notetype, ordinal)) {
          ordinals.add(ordinal);
        }
      }
    }
    if (existing.isEmpty && ordinals.isEmpty) return [0];
    ordinals.sort();
    return ordinals;
  }

  bool _normalTemplateRendersForNote(
    Note note,
    Notetype notetype,
    int ordinal,
  ) {
    if (ordinal < 0 || ordinal >= notetype.templates.length) return false;
    final nonempty = note.nonEmptyFields(notetype.fields);
    if (note.tags.isNotEmpty) nonempty.add('Tags');
    return templateRendersWithFields(
      notetype.templates[ordinal].config.qFormat,
      nonempty,
    );
  }

  Int64 _deckForGeneratedCard(List<Card> existing, Int64 notetypeId) {
    final deckIds = existing
        .map(
          (card) => card.originalDeckId == Int64.ZERO
              ? card.deckId
              : card.originalDeckId,
        )
        .toSet();
    if (deckIds.length == 1 && deckIds.single != Int64.ZERO) {
      final existingDeck = _deckStorage.getDeck(deckIds.single);
      if (existingDeck?.configId != null) return deckIds.single;
    }
    final lastDeck = _readConfigInt64('_nt_${notetypeId}_lastDeck');
    if (lastDeck != null) {
      final deck = _deckStorage.getDeck(lastDeck);
      if (deck?.configId != null) return lastDeck;
    }
    return Int64.ONE;
  }

  int? _existingNewCardDue(List<Card> existing) {
    final priorNew = existing.where((card) => card.ctype == CardType.newCard);
    if (priorNew.isNotEmpty) {
      final card = priorNew.first;
      final position = card.originalDue != 0 ? card.originalDue : card.due;
      return position < 0 ? 0 : position;
    }
    return null;
  }

  int _nextGeneratedCardPosition({int? modifiedAtMillis}) {
    final next = readCollectionConfig('nextPos');
    final position = next is int ? next : 0;
    _setOperationConfig(
      'nextPos',
      jsonEncode((position + 1) & 0xffffffff),
      modifiedAtMillis ?? DateTime.now().millisecondsSinceEpoch,
    );
    return position;
  }

  bool _setOperationConfig(String key, String encodedJson, int nowMillis) {
    final rows = _database.select('SELECT val FROM config WHERE key = ?', [
      key,
    ]);
    if (rows.isNotEmpty &&
        utf8.decode(rows.single['val'] as List<int>) == encodedJson) {
      return false;
    }
    _database.execute(
      'INSERT OR REPLACE INTO config (key, usn, mtime_secs, val) VALUES (?, -1, ?, ?)',
      [key, nowMillis ~/ 1000, utf8.encode(encodedJson)],
    );
    return true;
  }

  int _dueForDeck(int position, Int64 deckId) {
    final deck = _deckStorage.getDeck(deckId);
    if (deck == null || deck.configId == null) {
      throw StateError('deck does not exist or is filtered: $deckId');
    }
    final config = _deckConfigStorage.getDeckConfig(deck.configId!);
    if (config == null) {
      throw StateError('missing deck configuration: ${deck.configId}');
    }
    final random =
        config.inner.newCardInsertOrder ==
        protoConfig
            .DeckConfig_Config_NewCardInsertOrder
            .NEW_CARD_INSERT_ORDER_RANDOM;
    return random ? coreRandomPosition(position) : position;
  }

  Int64 _deckForAdding(Int64 targetDeckId) {
    final deck = _deckStorage.getDeck(targetDeckId);
    if (deck?.configId != null) return targetDeckId;
    final defaultDeck = _deckStorage.getDeck(Int64.ONE);
    if (defaultDeck?.configId == null) {
      throw StateError('invalid default deck');
    }
    return Int64.ONE;
  }

  Card _cardWithId(Card card, Int64 id) => Card(
    id: id,
    noteId: card.noteId,
    deckId: card.deckId,
    templateIdx: card.templateIdx,
    mtimeSecs: card.mtimeSecs,
    usn: card.usn,
    ctype: card.ctype,
    queue: card.queue,
    due: card.due,
    interval: card.interval,
    easeFactorRaw: card.easeFactorRaw,
    reps: card.reps,
    lapses: card.lapses,
    remainingStepsRaw: card.remainingStepsRaw,
    originalDue: card.originalDue,
    originalDeckId: card.originalDeckId,
    flags: card.flags,
    originalPosition: card.originalPosition,
    memoryState: card.memoryState,
    desiredRetention: card.desiredRetention,
    decay: card.decay,
    lastReviewTimeSecs: card.lastReviewTimeSecs,
    customData: card.customData,
  );

  /// Inserts a new note, assigning its generated SQLite row ID to [note].
  Future<void> addNote(Note note) async {
    await _withExternalCollectionMutation(() {
      _noteStorage.addNote(note);
      _invalidateOrdinaryNoteIdentity(note.id);
    });
    await _flushIfAutocommit();
  }

  /// Retries persistence of writes already committed to SQLite.
  ///
  /// This is useful after an operation reports a driver flush failure after
  /// its SQLite transaction has committed. It does not run a transaction or
  /// change collection data. A retry is only valid while storage is open and
  /// no SQLite transaction is active.
  Future<void> flushPendingWrites() async {
    if (_closing || _connectionClosed || _closed) {
      throw StateError('collection storage is closing');
    }
    if (!_database.autocommit) throw StateError('active transaction');
    await _flush();
  }

  /// Returns a portable SQLite backup of committed collection state.
  ///
  /// The driver uses SQLite's backup operation, so the live connection stays
  /// open and subsequent writes do not alter the returned bytes. An active
  /// transaction is rejected because its commit state is ambiguous.
  Future<Uint8List> createSnapshot() async {
    if (_closing || _connectionClosed || _closed) {
      throw StateError('collection storage is closing');
    }
    final snapshot = _driver.snapshot;
    if (snapshot == null) {
      throw const PortableIoUnsupported('database snapshot');
    }
    final operationDone = await _acquireCollectionUndoOperation();
    final snapshotDone = Completer<void>();
    _portableSnapshotDone = snapshotDone;
    _portableSnapshotStarting = true;
    try {
      if (_closing || _connectionClosed || _closed) {
        throw StateError('collection storage is closing');
      }
      if (!_database.autocommit) throw StateError('active transaction');
      await _flush();
      if (!_database.autocommit) throw StateError('active transaction');
      return await snapshot(_database);
    } finally {
      _portableSnapshotStarting = false;
      if (identical(_portableSnapshotDone, snapshotDone)) {
        _portableSnapshotDone = null;
      }
      snapshotDone.complete();
      _releaseCollectionUndoOperation(operationDone);
    }
  }

  /// Runs [build] against a detached database copy while blocking collection
  /// mutations and returning only the complete result.
  Future<Uint8List> exportFromSnapshot(
    Future<Uint8List> Function(CommonDatabase copy) build,
  ) async {
    if (_closing || _connectionClosed || _closed) {
      throw StateError('collection storage is closing');
    }
    final exportSnapshot = _driver.exportFromSnapshot;
    if (exportSnapshot == null) {
      throw const PortableIoUnsupported('detached database export');
    }
    final operationDone = await _acquireCollectionUndoOperation();
    final snapshotDone = Completer<void>();
    _portableSnapshotDone = snapshotDone;
    _portableSnapshotStarting = true;
    try {
      if (_closing || _connectionClosed || _closed) {
        throw StateError('collection storage is closing');
      }
      if (!_database.autocommit) throw StateError('active transaction');
      await _flush();
      if (!_database.autocommit) throw StateError('active transaction');
      return await exportSnapshot(_database, (copy) async {
        await _configureApkgClone(copy, _options);
        return build(copy);
      });
    } finally {
      _portableSnapshotStarting = false;
      if (identical(_portableSnapshotDone, snapshotDone)) {
        _portableSnapshotDone = null;
      }
      snapshotDone.complete();
      _releaseCollectionUndoOperation(operationDone);
    }
  }

  Int64 get editorSchema =>
      _readInt64(_database.select('SELECT scm FROM col').single['scm']);

  Future<SqliteFieldConversionSource> captureFieldConversionSource({
    required List<Int64> noteIds,
    required Int64 sourceTypeId,
    required Int64 targetTypeId,
    required void Function() verifyOwner,
    SqliteEditorNoteIdentitySource? originalEditor,
  }) => _withExternalCollectionMutation(() async {
    verifyOwner();
    if (!templateEditorSourceUsable ||
        !_database.autocommit ||
        noteIds.isEmpty ||
        noteIds.toSet().length != noteIds.length ||
        sourceTypeId == targetTypeId ||
        (originalEditor != null && noteIds.length != 1)) {
      throw StateError('Invalid field conversion source.');
    }
    var entered = false;
    (Object, StackTrace)? primary;
    try {
      await beginExclusive();
      entered = !_database.autocommit;
      if (!entered) throw StateError('Conversion source lock failed.');
      _verifyFieldCallback(verifyOwner);
      _verifyOrdinaryReadableTables();
      originalEditor?._verifyLocked(this, noteIds.single);
      final version = _ordinaryDataVersion(), schema = editorSchema;
      Future<SqliteTemplateEditorSource> type(Int64 id) async {
        _verifyFieldCallback(verifyOwner);
        final raw = _templateEditorRaw(id);
        final loaded = await getNotetypesByIds([NotetypeId(id)]);
        _verifyFieldCallback(verifyOwner);
        if (loaded.length != 1 ||
            loaded.single.id.value != id ||
            !_templateEditorRaw(id).sameAs(raw)) {
          throw StateError('The conversion type changed while being read.');
        }
        _verifyTemplateRawTyped(raw, loaded.single, canonicalRewrite: false);
        return SqliteTemplateEditorSource._(
          this,
          id,
          loaded.single.toProto().writeToBuffer(),
          raw,
          _captureFieldStructureLocked(
            id,
            raw.rows['fields']!,
            loaded.single.config.kind,
            version,
          ),
        );
      }

      final old = await type(sourceTypeId);
      final target = await type(targetTypeId);
      final rows =
          <Int64, (Note, _OrdinaryNoteRaw, _OrdinaryCardHistory, Object)>{};
      for (final id in noteIds) {
        _verifyFieldCallback(verifyOwner);
        final note = await getNote(id);
        _verifyFieldCallback(verifyOwner);
        if (note == null ||
            note.id != id ||
            note.notetypeId != sourceTypeId ||
            note.fields.length != old.notetype.fields.length) {
          throw StateError('The selected conversion note changed.');
        }
        final raw = _ordinaryNoteRaw(id, sourceTypeId);
        _verifyOrdinaryNoteTyped(raw, note);
        rows[id] = (
          copyNote(note),
          raw,
          _ordinaryCardHistory(id),
          _ordinaryNoteIdentities.putIfAbsent(id, Object.new),
        );
      }
      final result = SqliteFieldConversionSource._(
        this,
        old,
        target,
        schema,
        rows,
      );
      for (final note in result.notes) {
        result._verifyNote(this, note, verifyOwner);
      }
      if (originalEditor != null) {
        originalEditor._verifyLocked(this, noteIds.single);
      }
      return result;
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      try {
        if (entered || !_database.autocommit) {
          _executeCached('rollback');
          if (!_database.autocommit)
            throw StateError('Conversion source lock release failed.');
        }
      } on Object catch (error, stack) {
        _templateEditorSourceUnconfirmed = true;
        Error.throwWithStackTrace(
          SqliteTemplateSourceUnconfirmed(primary?.$1, error, stack),
          primary?.$2 ?? stack,
        );
      }
      if (primary == null) verifyOwner();
    }
  });

  Future<void> convertEditorNote({
    required Note expected,
    required Int64 schema,
    required Int64 targetId,
    required List<String> fields,
    required List<String> tags,
    required List<int> fieldMap,
    required List<int> templateMap,
    void Function()? beforeEditorWrite,
    SqliteFieldConversionSource? fieldSource,
    void Function()? verifyFieldOwner,
  }) async {
    if ((fieldSource == null) != (verifyFieldOwner == null) ||
        (fieldSource != null &&
            (fieldSource.schema != schema ||
                fieldSource.sourceType.id != expected.notetypeId ||
                fieldSource.targetType.id != targetId ||
                fieldSource._notes.length != 1))) {
      throw StateError('Invalid field conversion receipt.');
    }
    final snapshot = List.of(fields), savedTags = List.of(tags);
    final sources = List.of(fieldMap), templates = List.of(templateMap);
    await runUndoableCollectionOperation(
      label: 'Change note type',
      operation: CollectionUndoOperation.custom,
      advanceCounterOnCommitOnly: fieldSource != null,
      verifyScopedTemplateBeforeCapture: fieldSource == null
          ? null
          : () => fieldSource._verifyTypes(this, verifyFieldOwner!),
      apply: () => _applyEditorNoteConversion(
        expected: expected,
        schema: schema,
        targetId: targetId,
        fields: snapshot,
        tags: savedTags,
        fieldMap: sources,
        templateMap: templates,
        beforeEditorWrite: beforeEditorWrite,
        fieldSource: fieldSource,
        verifyFieldOwner: verifyFieldOwner,
      ),
    );
  }

  Future<void> convertEditorNotes({
    required List<Card> expectedCards,
    required List<Note> expected,
    required Int64 schema,
    required Int64 targetId,
    required List<int> fieldMap,
    required List<int> templateMap,
    SqliteFieldConversionSource? fieldSource,
    void Function()? verifyFieldOwner,
  }) async {
    if ((fieldSource == null) != (verifyFieldOwner == null) ||
        (fieldSource != null &&
            (fieldSource.schema != schema ||
                fieldSource.targetType.id != targetId ||
                fieldSource._notes.length != expected.length ||
                expected.any(
                  (note) => note.notetypeId != fieldSource.sourceType.id,
                )))) {
      throw StateError('Invalid batch field conversion receipt.');
    }
    final snapshots = expected
        .map((note) => Note.fromProto(note.toProto()))
        .toList();
    final sources = List<int>.of(fieldMap);
    final templates = List<int>.of(templateMap);
    await runUndoableCollectionOperation(
      label: 'Change note type',
      operation: CollectionUndoOperation.custom,
      advanceCounterOnCommitOnly: fieldSource != null,
      verifyScopedTemplateBeforeCapture: fieldSource == null
          ? null
          : () => fieldSource._verifyTypes(this, verifyFieldOwner!),
      apply: () async {
        if (fieldSource != null) {
          for (final note in snapshots) {
            fieldSource._verifyNote(this, note, verifyFieldOwner!);
          }
        }
        if (schema != editorSchema) {
          throw StateError('Stale note type mapping');
        }
        final live = await cardsOfNotes(snapshots.map((n) => n.id).toList());
        final byId = {
          for (final group in live.values)
            for (final card in group) card.id: card,
        };
        if (expectedCards.length != byId.length ||
            expectedCards.any((c) => byId[c.id]?.toProto() != c.toProto())) {
          throw StateError('Previewed cards changed');
        }
        for (final note in snapshots) {
          await _applyEditorNoteConversion(
            expected: note,
            schema: schema,
            targetId: targetId,
            fields: note.fields,
            tags: note.tags,
            fieldMap: sources,
            templateMap: templates,
            advanceSchema: false,
            fieldSource: fieldSource,
            verifyFieldOwner: verifyFieldOwner,
          );
        }
        _advanceEditorSchema(
          _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch,
        );
      },
    );
  }

  Future<void> _applyEditorNoteConversion({
    required Note expected,
    required Int64 schema,
    required Int64 targetId,
    required List<String> fields,
    required List<String> tags,
    required List<int> fieldMap,
    required List<int> templateMap,
    bool advanceSchema = true,
    void Function()? beforeEditorWrite,
    SqliteFieldConversionSource? fieldSource,
    void Function()? verifyFieldOwner,
  }) async {
    final snapshot = List.of(fields), savedTags = List.of(tags);
    final sources = List.of(fieldMap), templates = List.of(templateMap);
    final current = await getNote(expected.id);
    if (current == null ||
        schema != editorSchema ||
        current.notetypeId != expected.notetypeId ||
        _semanticNoteDiffers(current, expected) ||
        current.fields.length != snapshot.length ||
        targetId == current.notetypeId)
      throw StateError('Stale note type mapping');
    final old = (await getNotetypesByIds([
      NotetypeId(current.notetypeId),
    ])).single;
    final type = (await getNotetypesByIds([NotetypeId(targetId)])).single;
    final cloze = old.isCloze || type.isCloze;
    _checkEditorMap(sources, old.fields.length, type.fields.length);
    _checkEditorMap(
      templates,
      old.templates.length,
      cloze ? 0 : type.templates.length,
    );
    if (sources.isEmpty || sources.first < 0)
      throw StateError('Missing first field');
    final now = _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
    final note = Note(
      id: current.id,
      guid: current.guid,
      notetypeId: targetId,
      fields: [for (final i in sources) i < 0 ? '' : snapshot[i]],
      tags: savedTags,
    );
    if (beforeEditorWrite != null) {
      if (_closing || _connectionClosed || _closed) {
        throw StateError('collection storage is closing');
      }
      if (fieldSource == null) {
        beforeEditorWrite();
      } else {
        _verifyFieldCallback(beforeEditorWrite);
      }
    }
    if (fieldSource != null) {
      fieldSource._verifyNote(this, expected, verifyFieldOwner!);
    }
    _canonifyEditedTags(note);
    note.prepareForUpdate(type, normalizeText: _normalizeNoteText);
    note.markModified(-1, mtimeSecs: now ~/ 1000);
    // Both real single-note and bulk conversions enter this same path.
    // Do not revive a previously captured note identity even if an Undo
    // restores its original raw bytes later.
    _invalidateOrdinaryNoteIdentity(note.id);
    _noteStorage.updateNote(note);
    await _mapEditorCards(note, type, cloze ? null : templates, now);
    if (advanceSchema) _advanceEditorSchema(now);
  }

  void _advanceEditorSchema(int now) {
    _database.execute('UPDATE col SET mod=?, scm=max(scm+1,?)', [now, now]);
  }

  void _checkEditorMap(List<int> map, int from, int to) {
    final used = <int>{};
    if (map.length != to ||
        map.any((i) => i < -1 || i >= from || (i >= 0 && !used.add(i))))
      throw StateError('Invalid editor mapping');
  }

  /// Changes only the stored sort field and its derived per-note sort text.
  /// A full note-type snapshot and caller lifecycle lease are required.
  Future<Notetype> updateNotetypeSortField({
    required Notetype expected,
    required int newOrdinal,
    required void Function() verifyOwner,
    SqliteFieldStructureSource? fieldStructure,
  }) async {
    void verifyScopedOwner() {
      if (fieldStructure != null && !_database.autocommit) {
        _verifyFieldCallback(verifyOwner);
      } else {
        verifyOwner();
      }
    }

    void verifyLocked() {
      verifyScopedOwner();
      if (fieldStructure != null) {
        if (fieldStructure.id != expected.id.value) {
          throw StateError('The sort field source has a different type.');
        }
        _verifyFieldStructureLocked(fieldStructure);
      }
    }

    final expectedBytes = List<int>.unmodifiable(
      expected.toProto().writeToBuffer(),
    );
    final id = expected.id;
    final sqlId = _toSqlInt64(id.value);
    Future<Notetype> loadCurrent() async {
      verifyScopedOwner();
      final types = await getNotetypesByIds([id]);
      verifyScopedOwner();
      if (types.length != 1) throw StateError('Note type no longer exists');
      return types.single;
    }

    void validate(Notetype current) {
      if (!_sameBytes(current.toProto().writeToBuffer(), expectedBytes)) {
        throw StateError('The note type changed before sort field update');
      }
      final width = current.fields.length;
      if (width == 0 ||
          current.config.sortFieldIdx >= width ||
          current.config.sortFieldIdx < 0 ||
          newOrdinal < 0 ||
          newOrdinal >= width ||
          current.fields.indexed.any((entry) => entry.$2.ord != entry.$1)) {
        throw StateError('Invalid note type field ordinals');
      }
    }

    List<({Int64 id, String fields, String sortText})> noteInputs(int width) {
      final notes = <({Int64 id, String fields, String sortText})>[];
      for (final row in _database.select(
        'SELECT id,flds FROM notes WHERE mid=? ORDER BY id',
        [sqlId],
      )) {
        final raw = row['flds'];
        if (raw is! String) throw const FormatException('Invalid note fields');
        final fields = raw.split('\x1f');
        if (fields.length != width) {
          throw const FormatException(
            'Note field width does not match note type',
          );
        }
        notes.add((
          id: _readInt64(row['id']),
          fields: raw,
          sortText: stripHtmlPreservingMediaFilenames(fields[newOrdinal]),
        ));
      }
      return notes;
    }

    void requireOneChange() {
      if (_database.select('SELECT changes()').single.columnAt(0) != 1) {
        throw StateError('Sort field update affected an unexpected row count');
      }
    }

    void verifyNoteInputs(
      List<({Int64 id, String fields, String sortText})> inputs,
      int nowSecs,
    ) {
      final count = _database
          .select('SELECT count(*) FROM notes WHERE mid=?', [sqlId])
          .single
          .columnAt(0);
      if (count != inputs.length) throw StateError('Note membership changed');
      for (final note in inputs) {
        // SQLite gives sfld numeric affinity. Compare with that column's
        // affinity, rather than demanding a numeric-looking string stay TEXT.
        final rows = _database.select(
          'SELECT flds,sfld=? AS matches,mod,usn FROM notes WHERE id=? AND mid=?',
          [note.sortText, _toSqlInt64(note.id), sqlId],
        );
        if (rows.length != 1 ||
            rows.single['flds'] != note.fields ||
            rows.single['matches'] != 1 ||
            _readInt64(rows.single['mod']) != Int64(nowSecs) ||
            rows.single['usn'] != -1) {
          throw StateError('Sort field derived note values did not match');
        }
      }
    }

    final Notetype original;
    if (fieldStructure == null) {
      original = await loadCurrent();
    } else {
      final source = await captureTemplateEditorSource(
        expected.id.value,
        verifyOwner: verifyScopedOwner,
      );
      if (!source.fieldStructure.sameSourceAs(fieldStructure)) {
        throw StateError('The note type fields changed; reopen the editor.');
      }
      verifyScopedOwner();
      if (!fieldStructure.isCurrent) {
        throw StateError('The note type fields changed; reopen the editor.');
      }
      original = source.notetype;
    }
    validate(original);
    // A valid same-ordinal request is read-only and must not enter the
    // journal, which normally increments a step and invalidates Redo.
    if (newOrdinal == original.config.sortFieldIdx) return original;
    noteInputs(original.fields.length);
    verifyScopedOwner();

    late Notetype updated;
    late List<({Int64 id, String fields, String sortText})> inputs;
    late int nowSecs;
    var persistenceUnconfirmed = false;
    await runUndoableCollectionOperation(
      label: 'Change sort field',
      operation: CollectionUndoOperation.custom,
      advanceCounterOnCommitOnly: true,
      apply: () async {
        if (fieldStructure != null) verifyLocked();
        final live = await loadCurrent();
        validate(live);
        if (fieldStructure != null) verifyLocked();
        // Revalidate every raw input before any write under BEGIN EXCLUSIVE.
        inputs = noteInputs(live.fields.length);
        final now = _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
        nowSecs = now ~/ 1000;
        final schema = editorSchema;
        final config = live.config.deepCopy()..sortFieldIdx = newOrdinal;
        updated = Notetype(
          id: live.id,
          name: live.name,
          mtimeSecs: Int64(nowSecs),
          usn: -1,
          fields: live.fields,
          templates: live.templates,
          config: config,
        );
        verifyLocked();
        _database.execute(
          'UPDATE notetypes SET mtime_secs=?,usn=-1,config=? WHERE id=?',
          [nowSecs, Uint8List.fromList(config.writeToBuffer()), sqlId],
        );
        requireOneChange();
        for (final note in inputs) {
          _database.execute(
            'UPDATE notes SET sfld=?,mod=?,usn=-1 WHERE id=? AND mid=?',
            [note.sortText, nowSecs, _toSqlInt64(note.id), sqlId],
          );
          requireOneChange();
        }
        _advanceEditorSchema(now);
        if (editorSchema <= schema) {
          throw StateError('Sort field schema generation did not advance');
        }
        final readback = await loadCurrent();
        if (!_sameBytes(
          readback.toProto().writeToBuffer(),
          updated.toProto().writeToBuffer(),
        )) {
          throw StateError('Sort field note type did not match before commit');
        }
        verifyNoteInputs(inputs, nowSecs);
      },
      verifyBeforeCommit: fieldStructure == null ? verifyOwner : null,
      verifyScopedTemplateBeforeCapture: fieldStructure == null
          ? null
          : verifyLocked,
      onPersistenceUnconfirmed: () => persistenceUnconfirmed = true,
    );
    if (persistenceUnconfirmed) {
      throw StateError(
        'Sort field committed but persistence is unconfirmed; reload before retrying',
      );
    }
    final saved = await loadCurrent();
    if (!_sameBytes(
      saved.toProto().writeToBuffer(),
      updated.toProto().writeToBuffer(),
    )) {
      throw StateError('Saved sort field could not be confirmed');
    }
    verifyNoteInputs(inputs, nowSecs);
    verifyScopedOwner();
    return saved;
  }

  // Read all stored source columns, not a projection which drops a
  // configuration field or a 64-bit identity. Fixed table/column names only;
  // SQLite storage classes and byte payloads are part of the comparison.
  bool _templateEditorSourceUnconfirmed = false;

  bool get templateEditorSourceUsable => !_templateEditorSourceUnconfirmed;

  static const _editorStorageTableNames = [
    'notetypes',
    'fields',
    'templates',
    'notes',
    'cards',
    'revlog',
    'graves',
    'col',
    'config',
    'decks',
    'deck_config',
    'tags',
  ];

  void _verifyTemplateSourceNoShadows() {
    // Ordinary edit SQL is unqualified in the existing implementation. Never
    // authorize it from main while a temporary table shadows those rows.

    final shadows = _database.select(
      'SELECT name FROM temp.sqlite_schema WHERE type IN (\'table\',\'view\')',
    );
    if (shadows.any(
      (row) => _editorStorageTableNames.contains(
        (row['name'] as String).toLowerCase(),
      ),
    )) {
      throw StateError('Temporary collection table shadows template storage.');
    }
  }

  void _verifyOrdinaryReadableTables() {
    _verifyTemplateSourceNoShadows();
    // Do not let an attached database or a view supply a missing main
    // table to any of the existing unqualified typed reader methods.
    final tables = _database
        .select("SELECT name FROM main.sqlite_schema WHERE type='table'")
        .map((row) => row['name'])
        .toSet();
    if (!_editorStorageTableNames.every(tables.contains)) {
      throw StateError('The ordinary editor main collection tables changed.');
    }
  }

  _SqliteTemplateRawSnapshot _templateEditorRaw(
    Int64 id, {
    StateError Function(String)? unsupported,
  }) {
    StateError unsupportedSource(String message) =>
        unsupported?.call(message) ?? StateError(message);
    const tables = {
      'notetypes': (['id', 'name', 'mtime_secs', 'usn', 'config'], 'id', 'id'),
      'fields': (['ntid', 'ord', 'name', 'config'], 'ntid', 'ord'),
      'templates': (
        ['ntid', 'ord', 'name', 'mtime_secs', 'usn', 'config'],
        'ntid',
        'ord',
      ),
    };
    final raw = <String, List<List<String>>>{};
    _verifyTemplateSourceNoShadows();
    for (final MapEntry(:key, :value) in tables.entries) {
      final (columns, idColumn, order) = value;
      final actualColumns = _database
          .select('PRAGMA main.table_info($key)')
          .map((row) => row['name'] as String)
          .toList();
      if (actualColumns.length != columns.length ||
          !actualColumns.toSet().containsAll(columns)) {
        throw unsupportedSource('Unexpected template source schema.');
      }
      final projection = columns
          .expand((column) => ['typeof($column)', 'hex(CAST($column AS BLOB))'])
          .join(',');
      final rows = _database.select(
        'SELECT $projection FROM main.$key WHERE $idColumn=? ORDER BY $order',
        [_toSqlInt64(id)],
      );
      if ((key == 'notetypes' && rows.length != 1) ||
          (key != 'notetypes' && rows.isEmpty)) {
        throw StateError('Missing template source rows.');
      }
      final values = <List<String>>[];
      for (final row in rows) {
        final fields = <String>[];
        for (var index = 0; index < columns.length; index++) {
          final type = row.columnAt(index * 2);
          final hex = row.columnAt(index * 2 + 1);
          if (type is! String ||
              hex is! String ||
              !const ['null', 'integer', 'text', 'blob'].contains(type)) {
            // REAL would need a fixed64 representation, not a string cast.
            throw unsupportedSource(
              'Unsupported template source storage class.',
            );
          }
          fields.addAll([type, hex]);
        }
        values.add(fields);
      }
      raw[key] = values;
    }
    return _SqliteTemplateRawSnapshot(raw);
  }

  String _templateHex(List<int> bytes) => bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join()
      .toUpperCase();

  List<int> _templateUnhex(String hex) {
    if (hex.length.isOdd) throw StateError('Invalid template source bytes.');
    return [
      for (var index = 0; index < hex.length; index += 2)
        int.parse(hex.substring(index, index + 2), radix: 16),
    ];
  }

  List<String> _templateInteger(Object value) => [
    'integer',
    _templateHex(utf8.encode(value.toString())),
  ];
  List<String> _templateText(String value) => [
    'text',
    _templateHex(utf8.encode(value)),
  ];
  List<String> _templateBlob(List<int> value) => ['blob', _templateHex(value)];

  List<String> _templateTypeRow(Notetype type) => [
    ..._templateInteger(type.id.value),
    ..._templateText(type.name),
    ..._templateInteger(type.mtimeSecs),
    ..._templateInteger(type.usn),
    ..._templateBlob(type.config.writeToBuffer()),
  ];

  List<String> _templateFieldRow(Notetype type, NoteField field) => [
    ..._templateInteger(type.id.value),
    ..._templateInteger(field.ord ?? -1),
    ..._templateText(field.name),
    ..._templateBlob(field.config.writeToBuffer()),
  ];

  List<String> _templateCardRow(Notetype type, CardTemplate template) => [
    ..._templateInteger(type.id.value),
    ..._templateInteger(template.ord ?? -1),
    ..._templateText(template.name),
    ..._templateInteger(template.mtimeSecs),
    ..._templateInteger(template.usn),
    ..._templateBlob(template.config.writeToBuffer()),
  ];

  /// Before mutating, prove the exact raw row identities, names, integer
  /// metadata and configuration bytes from which the actual typed model was
  /// decoded. In particular, a duplicate/noncanonical protobuf field cannot
  /// be silently rewritten into a canonical buffer by a format-only edit.
  /// Existing field config bytes may be noncanonical: they are decoded to
  /// check the actual model, and must remain byte-identical across mutation.
  void _verifyTemplateRawTyped(
    _SqliteTemplateRawSnapshot raw,
    Notetype type, {
    required bool canonicalRewrite,
  }) {
    void match(
      List<String> actual,
      List<String> expected,
      GeneratedMessage Function(List<int>) decode, {
      required bool canonical,
    }) {
      if (actual.length != expected.length ||
          actual[actual.length - 2] != 'blob' ||
          jsonEncode(actual.sublist(0, actual.length - 2)) !=
              jsonEncode(expected.sublist(0, expected.length - 2))) {
        throw StateError('Template source raw identity or metadata changed.');
      }
      final actualBytes = _templateUnhex(actual.last);
      if (_templateHex(decode(actualBytes).writeToBuffer()) != expected.last ||
          (canonical && actual.last != expected.last)) {
        throw StateError('Unsupported raw template configuration.');
      }
    }

    final typeRows = raw.rows['notetypes']!;
    final fields = raw.rows['fields']!;
    final templates = raw.rows['templates']!;
    if (typeRows.length != 1 ||
        fields.length != type.fields.length ||
        templates.length != type.templates.length) {
      throw StateError('Template source row count changed.');
    }
    match(
      typeRows.single,
      _templateTypeRow(type),
      protoNotetype.Notetype_Config.fromBuffer,
      canonical: canonicalRewrite,
    );
    for (final (index, field) in type.fields.indexed) {
      match(
        fields[index],
        _templateFieldRow(type, field),
        protoNotetype.Notetype_Field_Config.fromBuffer,
        canonical: false,
      );
    }
    for (final (index, template) in type.templates.indexed) {
      match(
        templates[index],
        _templateCardRow(type, template),
        protoNotetype.Notetype_Template_Config.fromBuffer,
        canonical: canonicalRewrite,
      );
    }
  }

  _SqliteTemplateRawSnapshot _templateExpectedAfter(
    _SqliteTemplateRawSnapshot source,
    Notetype planned,
  ) => _SqliteTemplateRawSnapshot({
    'notetypes': [_templateTypeRow(planned)],
    'fields': source.rows['fields']!,
    'templates': [
      for (final template in planned.templates)
        _templateCardRow(planned, template),
    ],
  });

  /// Captures one physical source and its matching complete model under the
  /// existing collection mutation lease and a read-only exclusive SQL lock.
  /// A successful read never changes the undo stack or redo validity.
  Future<SqliteTemplateEditorSource> captureTemplateEditorSource(
    Int64 id, {
    required void Function() verifyOwner,
  }) => _withExternalCollectionMutation(() async {
    verifyOwner();
    if (!templateEditorSourceUsable || !_database.autocommit) {
      throw StateError(
        'Close and reopen the collection before editing templates.',
      );
    }
    var entered = false;
    (Object, StackTrace)? primary;
    try {
      // Autocommit was true under the actual held storage lease. Only release
      // a lock acquired by this read; never enter a foreign transaction.
      await beginExclusive();
      entered = !_database.autocommit;
      if (!entered)
        throw StateError('Template source read did not acquire a lock.');
      verifyOwner();
      final raw = _templateEditorRaw(id);
      final types = await getNotetypesByIds([NotetypeId(id)]);
      verifyOwner();
      if (types.length != 1 ||
          types.single.id.value != id ||
          !_templateEditorRaw(id).sameAs(raw)) {
        throw StateError('The note type changed while being read.');
      }
      return SqliteTemplateEditorSource._(
        this,
        id,
        types.single.toProto().writeToBuffer(),
        raw,
        _captureFieldStructureLocked(
          id,
          raw.rows['fields']!,
          types.single.config.kind,
          _ordinaryDataVersion(),
        ),
      );
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      try {
        if (entered || !_database.autocommit) {
          _executeCached('rollback');
          if (!_database.autocommit) {
            throw StateError('Template source read did not close its lock.');
          }
        }
      } on Object catch (error, stack) {
        _templateEditorSourceUnconfirmed = true;
        // Do not retry the same lock or discard the primary error/stack.
        Error.throwWithStackTrace(
          SqliteTemplateSourceUnconfirmed(primary?.$1, error, stack),
          primary?.$2 ?? stack,
        );
      }
    }
  });

  // Only the fixed schema-18 tables/columns can enter a field rename Session.
  // All twelve have a real non-null primary key: the rowid aliases or declared
  // NOT NULL composite/without-rowid keys. No arbitrary table scan is needed.
  static const _renameTableSpecs = <String, (List<String>, List<String>, bool)>{
    'col': (_ordinaryColColumns, ['id'], false),
    'notes': (_ordinaryNoteColumns, ['id'], false),
    'cards': (_ordinaryCardColumns, ['id'], false),
    'revlog': (_ordinaryRevlogColumns, ['id'], false),
    'graves': (['oid', 'type', 'usn'], ['oid', 'type'], true),
    'config': (_ordinaryConfigColumns, ['KEY'], true),
    'tags': (_ordinaryTagColumns, ['tag'], true),
    'notetypes': (['id', 'name', 'mtime_secs', 'usn', 'config'], ['id'], false),
    'fields': (['ntid', 'ord', 'name', 'config'], ['ntid', 'ord'], true),
    'templates': (
      ['ntid', 'ord', 'name', 'mtime_secs', 'usn', 'config'],
      ['ntid', 'ord'],
      true,
    ),
    'decks': (
      ['id', 'name', 'mtime_secs', 'usn', 'common', 'kind'],
      ['id'],
      false,
    ),
    'deck_config': (
      ['id', 'name', 'mtime_secs', 'usn', 'config'],
      ['id'],
      false,
    ),
  };

  // Actual pinned schema11/15 DDL of the only four writable tables. Refuse
  // unknown CHECK/generated expressions, collation, keys or indexes rather
  // than discovering a collateral behavior after a mutation.
  static const _renameWrittenDdl = <String, String>{
    'col':
        'CREATE TABLE col (id integer PRIMARY KEY, crt integer NOT NULL, '
        'mod integer NOT NULL, scm integer NOT NULL, ver integer NOT NULL, '
        'dty integer NOT NULL, usn integer NOT NULL, ls integer NOT NULL, '
        'conf text NOT NULL, models text NOT NULL, decks text NOT NULL, '
        'dconf text NOT NULL, tags text NOT NULL)',
    'notetypes':
        'CREATE TABLE notetypes (id integer NOT NULL PRIMARY KEY, '
        'name text NOT NULL COLLATE unicase, mtime_secs integer NOT NULL, '
        'usn integer NOT NULL, config blob NOT NULL)',
    'fields':
        'CREATE TABLE fields (ntid integer NOT NULL, ord integer NOT NULL, '
        'name text NOT NULL COLLATE unicase, config blob NOT NULL, '
        'PRIMARY KEY (ntid, ord)) without rowid',
    'templates':
        'CREATE TABLE templates (ntid integer NOT NULL, '
        'ord integer NOT NULL, name text NOT NULL COLLATE unicase, '
        'mtime_secs integer NOT NULL, usn integer NOT NULL, config blob NOT NULL, '
        'PRIMARY KEY (ntid, ord)) without rowid',
  };
  static const _renameWrittenIndexes = <String, String>{
    'idx_fields_name_ntid':
        'CREATE UNIQUE INDEX idx_fields_name_ntid ON fields (name, ntid)',
    'idx_templates_name_ntid':
        'CREATE UNIQUE INDEX idx_templates_name_ntid ON templates (name, ntid)',
    'idx_templates_usn': 'CREATE INDEX idx_templates_usn ON templates (usn)',
    'idx_notetypes_name':
        'CREATE UNIQUE INDEX idx_notetypes_name ON notetypes (name)',
    'idx_notetypes_usn': 'CREATE INDEX idx_notetypes_usn ON notetypes (usn)',
  };

  String _renameDdlTokens(String sql) =>
      sql.replaceAll(RegExp(r'[\t\n\r ]+'), '').toLowerCase();

  String _renameDeclaration(String table, String name) {
    if (table == 'tags' && name == 'collapsed') return 'boolean';
    if (const ['config', 'val', 'common', 'kind'].contains(name) &&
        table != 'col') {
      return 'blob';
    }
    if (const [
      'guid',
      'tags',
      'flds',
      'data',
      'conf',
      'models',
      'decks',
      'dconf',
      'tag',
      'KEY',
      'name',
    ].contains(name)) {
      return 'text';
    }
    return 'integer';
  }

  void _verifyFieldRenameSchema() {
    if (!templateEditorSourceUsable || _database.autocommit) {
      throw StateError('Field rename requires an owned SQLite transaction.');
    }
    _verifyTemplateSourceNoShadows();
    final objects = _database.select(
      "SELECT name,type,sql,tbl_name FROM main.sqlite_schema "
      "WHERE type IN ('table','index','trigger')",
    );
    final tables = {
      for (final row in objects)
        if (row['type'] == 'table' &&
            !(row['name'] as String).startsWith('sqlite_'))
          row['name'] as String: row,
    };
    if (tables.keys
            .toSet()
            .difference(_renameTableSpecs.keys.toSet())
            .isNotEmpty ||
        !_renameTableSpecs.keys.every(tables.containsKey) ||
        objects.any((row) => row['type'] == 'trigger') ||
        _database
            .select("SELECT name FROM temp.sqlite_schema WHERE type='trigger'")
            .isNotEmpty) {
      throw StateError('Unsupported collection schema for field rename.');
    }
    for (final MapEntry(:key, :value) in _renameTableSpecs.entries) {
      final (columns, keys, withoutRowid) = value;
      final table = _database.select(
        "SELECT type,wr,strict FROM pragma_table_list WHERE schema='main' AND name=?",
        [key],
      );
      final actual = _database.select('PRAGMA main.table_xinfo($key)');
      if (table.length != 1 ||
          table.single['type'] != 'table' ||
          table.single['wr'] != (withoutRowid ? 1 : 0) ||
          table.single['strict'] != 0 ||
          actual.length != columns.length ||
          !actual.indexed.every((entry) {
            final (index, row) = entry;
            final name = columns[index];
            final pk = keys.indexOf(name) + 1;
            // An INTEGER PRIMARY KEY rowid alias cannot contain SQL NULL,
            // even on older stock DDL with no explicit NOT NULL.
            return row['name'] == name &&
                row['hidden'] == 0 &&
                row['pk'] == pk &&
                (row['type'] as String).toLowerCase() ==
                    _renameDeclaration(key, name) &&
                (pk == 0 || (!withoutRowid && pk == 1) || row['notnull'] == 1);
          }) ||
          _database.select(
            "SELECT id FROM pragma_foreign_key_list(?, 'main')",
            [key],
          ).isNotEmpty) {
        throw StateError('Unsupported field rename table identity: $key.');
      }
      final primary = _database.select(
        "SELECT name FROM pragma_index_list(?, 'main') WHERE origin='pk'",
        [key],
      );
      if ((!withoutRowid && primary.isNotEmpty) ||
          (withoutRowid && primary.length != 1)) {
        throw StateError('Unsupported field rename primary key: $key.');
      }
      if (withoutRowid) {
        final pk = _database.select(
          'SELECT name,coll,"desc" FROM pragma_index_xinfo(?, \'main\') '
          'WHERE "key"=1 ORDER BY seqno',
          [primary.single['name']],
        );
        if (pk.length != keys.length ||
            !pk.indexed.every((entry) {
              final (index, row) = entry;
              return row['name'] == keys[index] &&
                  row['desc'] == 0 &&
                  (row['coll'] as String).toLowerCase() ==
                      (key == 'tags' ? 'unicase' : 'binary');
            })) {
          throw StateError(
            'Unsupported field rename primary-key collation: $key.',
          );
        }
      }
      final expected = _renameWrittenDdl[key];
      if (expected != null &&
          _renameDdlTokens(tables[key]!['sql'] as String) !=
              _renameDdlTokens(expected)) {
        throw StateError('Unsupported written field rename table DDL: $key.');
      }
    }
    final explicit = {
      for (final row in objects)
        if (row['type'] == 'index' &&
            row['sql'] != null &&
            _renameWrittenDdl.containsKey(row['tbl_name']))
          row['name'] as String: row['sql'] as String,
    };
    if (explicit.length != _renameWrittenIndexes.length ||
        !_renameWrittenIndexes.entries.every(
          (entry) =>
              explicit.containsKey(entry.key) &&
              _renameDdlTokens(explicit[entry.key]!) ==
                  _renameDdlTokens(entry.value),
        )) {
      throw StateError('Unsupported written field rename indices.');
    }
    final cols = _database.select('SELECT id,ver FROM main.col');
    if (cols.length != 1 ||
        _readInt64(cols.single['id']) != Int64.ONE ||
        _readInt64(cols.single['ver']) != Int64(18)) {
      throw StateError('Unsupported field rename collection metadata.');
    }
  }

  Session _createFieldRenameSession() {
    _verifyFieldRenameSchema();
    final session = Session(_database);
    try {
      for (final table in _renameTableSpecs.keys) {
        session.attach(table);
      }
      return session;
    } on Object {
      session.delete();
      rethrow;
    }
  }

  bool _sameFieldRenamePlan(FieldRenameProposal a, FieldRenameProposal b) {
    if (a.notetypeId != b.notetypeId ||
        a.fieldOrdinal != b.fieldOrdinal ||
        a.fieldId != b.fieldId ||
        a.oldName != b.oldName ||
        a.newName != b.newName ||
        a.sides.length != b.sides.length) {
      return false;
    }
    for (var i = 0; i < a.sides.length; i++) {
      final x = a.sides[i];
      final y = b.sides[i];
      if (x.templateOrdinal != y.templateOrdinal ||
          x.templateId != y.templateId ||
          x.templateName != y.templateName ||
          x.side != y.side ||
          x.before != y.before ||
          x.after != y.after ||
          x.edits.length != y.edits.length) {
        return false;
      }
      for (var j = 0; j < x.edits.length; j++) {
        final left = x.edits[j];
        final right = y.edits[j];
        if (left.start != right.start ||
            left.end != right.end ||
            left.before != right.before ||
            left.after != right.after) {
          return false;
        }
      }
    }
    return true;
  }

  List<List<String>> _fieldRenameCol() =>
      _ordinaryPhysicalRows('col', _ordinaryColColumns, '1=1', [], 'id');

  Map<String, (String, List<String>, List<String>)> _fieldRenameExpectedChanges(
    _SqliteTemplateRawSnapshot before,
    _SqliteTemplateRawSnapshot after,
    List<List<String>> colBefore,
    List<List<String>> colAfter,
  ) {
    final rows = <String, (String, List<String>, List<String>)>{};
    void add(String table, List<List<String>> old, List<List<String>> next) {
      final keys = _renameTableSpecs[table]!.$2.length * 2;
      if (old.length != next.length)
        throw StateError('Field rename row count changed.');
      for (var i = 0; i < old.length; i++) {
        final a = old[i];
        final b = next[i];
        if (a.length != b.length ||
            jsonEncode(a.sublist(0, keys)) != jsonEncode(b.sublist(0, keys))) {
          throw StateError('Field rename physical key changed.');
        }
        if (jsonEncode(a) == jsonEncode(b)) continue;
        final key = jsonEncode([table, ...a.sublist(0, keys)]);
        if (rows.containsKey(key))
          throw StateError('Duplicate field rename key.');
        rows[key] = (table, a, b);
      }
    }

    for (final key in ['notetypes', 'fields', 'templates']) {
      add(key, before.rows[key]!, after.rows[key]!);
    }
    add('col', colBefore, colAfter);
    return rows;
  }

  List<String> _fieldRenameChangeCell(Object value) => switch (value) {
    Int64 v => _templateInteger(v),
    int v => _templateInteger(v),
    BigInt v => _templateInteger(v),
    String v => _templateText(v),
    Uint8List v => _templateBlob(v),
    _ => throw StateError('Unsupported field rename changed cell.'),
  };

  // The pinned native iterator owns a SQLite changeset cursor; close it
  // even on an early mismatch, without replacing a primary verification error.
  void _visitFieldRenameChangeset(
    Changeset changeset,
    void Function(ChangesetOperation change) visit,
  ) {
    final iterator = changeset.iterator;
    (Object, StackTrace)? primary;
    try {
      while (iterator.moveNext()) {
        visit(iterator.current);
      }
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      try {
        iterator.finalize();
      } on Object catch (error, stack) {
        if (primary == null) Error.throwWithStackTrace(error, stack);
      }
    }
  }

  void _verifyFieldRenameGuardWithoutWrites(void Function() guard) {
    _verifyFieldRenameSchema();
    final session = _createFieldRenameSession();
    try {
      guard();
      _verifyFieldRenameSchema();
      _visitFieldRenameChangeset(session.changeset(), (_) {
        throw StateError('Field rename replay owner guard changed a row.');
      });
    } finally {
      session.delete();
    }
  }

  Set<String> _verifyFieldRenameChangeset(
    Changeset changeset,
    _SqliteTemplateRawSnapshot before,
    _SqliteTemplateRawSnapshot after,
    List<List<String>> colBefore,
    List<List<String>> colAfter,
  ) {
    final expected = _fieldRenameExpectedChanges(
      before,
      after,
      colBefore,
      colAfter,
    );
    final keys = expected.keys.toSet();
    if (expected.isEmpty) {
      throw StateError('Missing actual field rename changeset.');
    }
    _visitFieldRenameChangeset(changeset, (change) {
      final table = change.table;
      final spec = _renameTableSpecs[table];
      final old = change.oldValues;
      final next = change.newValues;
      if (spec == null ||
          !_renameWrittenDdl.containsKey(table) ||
          change.operation != SqliteUpdateKind.update ||
          old == null ||
          next == null ||
          old.length != spec.$1.length ||
          next.length != old.length) {
        throw StateError('Unexpected actual field rename operation.');
      }
      final keyParts = <String>[];
      for (var i = 0; i < spec.$2.length; i++) {
        final primary = old[i];
        if (primary == null)
          throw StateError('Missing field rename change key.');
        keyParts.addAll(_fieldRenameChangeCell(primary));
      }
      final key = jsonEncode([table, ...keyParts]);
      final row = expected.remove(key);
      if (row == null || table != row.$1) {
        throw StateError('Missing, duplicate or unexpected field rename key.');
      }
      for (var i = 0; i < old.length; i++) {
        final a = row.$2.sublist(i * 2, i * 2 + 2);
        final b = row.$3.sublist(i * 2, i * 2 + 2);
        bool matches(Object? value, List<String> wanted) =>
            value != null &&
            jsonEncode(_fieldRenameChangeCell(value)) == jsonEncode(wanted);
        if (i < spec.$2.length) {
          if (!matches(old[i], a) ||
              (next[i] != null && !matches(next[i], b))) {
            throw StateError('Unexpected field rename primary-key value.');
          }
        } else if (jsonEncode(a) == jsonEncode(b)) {
          // SQLite UPDATE omits unchanged columns. All permitted changed
          // cells in this operation are non-null, so absence is unambiguous.
          if (old[i] != null || next[i] != null) {
            throw StateError('Unexpected unchanged field rename cell.');
          }
        } else if (!matches(old[i], a) || !matches(next[i], b)) {
          throw StateError('Field rename changeset cell mismatch.');
        }
      }
    });
    // Even an iterator that terminates early cannot hide a missing actual
    // expected change.
    if (expected.isNotEmpty)
      throw StateError('Incomplete actual field rename changeset.');
    return keys;
  }

  /// Dedicated name/ref-only change. Never invokes the general format writer
  /// or card generation. The passed plan is a preview, not write authority.
  Future<SqliteTemplateEditorSource> renameEditorField({
    required SqliteTemplateEditorSource source,
    required FieldRenameProposal confirmed,
    required void Function() verifyOwner,
    required void Function() onMutationAttempted,
  }) async {
    verifyOwner();
    if (!identical(source._owner, this) ||
        source.id != confirmed.notetypeId.value ||
        !source.fieldStructure.isCurrent) {
      throw StateError('The note type field source changed.');
    }
    FieldRenameProposal plan(Notetype current) => planFieldRename(
      notetype: current,
      fieldOrdinal: confirmed.fieldOrdinal,
      fieldId: confirmed.fieldId,
      newName: confirmed.newName,
    );
    if (confirmed.isNoop) {
      final observed = await captureTemplateEditorSource(
        source.id,
        verifyOwner: verifyOwner,
      );
      verifyOwner();
      if (!source.sameSourceAs(observed) ||
          !_sameFieldRenamePlan(confirmed, plan(observed.notetype))) {
        throw StateError('The note type field source changed.');
      }
      return observed;
    }

    final operationDone = await _acquireCollectionUndoOperation();
    var commitAttempted = false;
    var committed = false;
    var entered = false;
    var beginAllowed = false;
    try {
      verifyOwner();
      if (!templateEditorSourceUsable || !_database.autocommit) {
        throw StateError('Field rename cannot enter this transaction.');
      }
      beginAllowed = true;
      await beginExclusive();
      entered = !_database.autocommit;
      if (!entered) throw StateError('Field rename lock was not acquired.');
      final externalGeneration = _collectionUndoExternalMutationGeneration;
      final result = await runZoned(() async {
        verifyOwner();
        _verifyFieldRenameSchema();
        _verifyFieldStructureLocked(source.fieldStructure);
        final before = _templateEditorRaw(source.id);
        final loaded = await getNotetypesByIds([NotetypeId(source.id)]);
        verifyOwner();
        _verifyFieldStructureLocked(source.fieldStructure);
        if (!before.sameAs(source._raw) ||
            !_templateEditorRaw(source.id).sameAs(before) ||
            loaded.length != 1 ||
            !_sameBytes(
              loaded.single.toProto().writeToBuffer(),
              source._wire,
            )) {
          throw StateError('The field rename source changed.');
        }
        final old = loaded.single;
        _verifyTemplateRawTyped(before, old, canonicalRewrite: false);
        final actualPlan = plan(old);
        if (!_sameFieldRenamePlan(confirmed, actualPlan) || actualPlan.isNoop) {
          throw StateError('The confirmed field rename changed.');
        }
        final colBefore = _fieldRenameCol();
        if (colBefore.length != 1) {
          throw StateError('Invalid field rename collection row.');
        }
        final now = _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
        final nowSecs = now ~/ 1000;
        final oldClock = Int64.parseInt(
          utf8.decode(_templateUnhex(colBefore.single[5])),
        );
        if (colBefore.single[4] != 'integer' ||
            Int64(now) < oldClock ||
            Int64(nowSecs) < old.mtimeSecs) {
          throw StateError(
            'The clock precedes existing collection modifications.',
          );
        }
        final updatedWire = old.toProto().deepCopy()
          ..mtimeSecs = Int64(nowSecs)
          ..usn = -1;
        updatedWire.fields[confirmed.fieldOrdinal].name = confirmed.newName;
        final changedTemplates = <int>{};
        for (final side in actualPlan.sides) {
          if (side.edits.isEmpty) continue;
          final ordinal = side.templateOrdinal;
          final template = updatedWire.templates[ordinal];
          if (changedTemplates.add(ordinal)) {
            final original = old.templates[ordinal];
            // Only affected template configs are rewritten. Their exact
            // original protobuf BLOB must already round-trip canonically.
            if (before.rows['templates']![ordinal].last !=
                    _templateHex(original.config.writeToBuffer()) ||
                Int64(nowSecs) < original.mtimeSecs) {
              throw StateError(
                'Unsupported template config or modification clock.',
              );
            }
            template
              ..mtimeSecs = Int64(nowSecs)
              ..usn = -1;
          }
          final config = template.config;
          switch (side.side) {
            case FieldRenameTemplateSide.question:
              config.qFormat = side.after;
            case FieldRenameTemplateSide.answer:
              config.aFormat = side.after;
            case FieldRenameTemplateSide.browserQuestion:
              config.qFormatBrowser = side.after;
            case FieldRenameTemplateSide.browserAnswer:
              config.aFormatBrowser = side.after;
          }
        }
        final updated = Notetype.fromProto(updatedWire);
        if (old.isCloze &&
            (old.clozeFields.length != updated.clozeFields.length ||
                !old.clozeFields.containsAll(updated.clozeFields))) {
          throw StateError('The field rename changed Cloze field eligibility.');
        }
        final typeRow = List<String>.of(before.rows['notetypes']!.single)
          ..setRange(4, 6, _templateInteger(nowSecs))
          ..setRange(6, 8, _templateInteger(-1));
        final fieldRows = [
          for (final row in before.rows['fields']!) List<String>.of(row),
        ];
        fieldRows[confirmed.fieldOrdinal].setRange(
          4,
          6,
          _templateText(confirmed.newName),
        );
        final templateRows = [
          for (final (ordinal, row) in before.rows['templates']!.indexed)
            if (changedTemplates.contains(ordinal))
              _templateCardRow(updated, updated.templates[ordinal])
            else
              List<String>.of(row),
        ];
        final after = _SqliteTemplateRawSnapshot({
          'notetypes': [typeRow],
          'fields': fieldRows,
          'templates': templateRows,
        });
        final colAfter = [
          List<String>.of(colBefore.single)
            ..setRange(4, 6, _templateInteger(now)),
        ];
        final session = _createFieldRenameSession();
        late final _FieldRenameReplay replay;
        late final _CollectionUndoStep step;
        try {
          verifyOwner();
          _verifyFieldStructureLocked(source.fieldStructure);
          if (!_templateEditorRaw(source.id).sameAs(before) ||
              jsonEncode(_fieldRenameCol()) != jsonEncode(colBefore) ||
              externalGeneration != _collectionUndoExternalMutationGeneration) {
            throw StateError('Field rename source changed before dispatch.');
          }
          onMutationAttempted();
          verifyOwner();
          _verifyFieldStructureLocked(source.fieldStructure);
          // The old epoch is consumed only for this exact type. From here
          // the operation checks its private expected after-image, never the
          // intentionally invalidated old receipt.
          _invalidateFieldStructureIdentity(source.id);
          void write(String sql, List<Object?> args) {
            _database.execute(sql, args);
            if (_database.updatedRows != 1) {
              throw StateError('Field rename did not update one exact row.');
            }
          }

          final sqlId = _toSqlInt64(source.id);
          write(
            'UPDATE main.fields SET name=? WHERE ntid=? AND ord=? AND name COLLATE BINARY=?',
            [
              confirmed.newName,
              sqlId,
              confirmed.fieldOrdinal,
              confirmed.oldName,
            ],
          );
          write('UPDATE main.notetypes SET mtime_secs=?,usn=-1 WHERE id=?', [
            nowSecs,
            sqlId,
          ]);
          for (final ordinal in changedTemplates) {
            final template = updated.templates[ordinal];
            write(
              'UPDATE main.templates SET mtime_secs=?,usn=-1,config=? '
              'WHERE ntid=? AND ord=? AND name COLLATE BINARY=?',
              [
                nowSecs,
                Uint8List.fromList(template.config.writeToBuffer()),
                sqlId,
                ordinal,
                template.name,
              ],
            );
          }
          write('UPDATE main.col SET mod=? WHERE id=1', [now]);
          final readback = await getNotetypesByIds([NotetypeId(source.id)]);
          verifyOwner();
          _verifyFieldRenameSchema();
          final rawAfter = _templateEditorRaw(source.id);
          if (readback.length != 1 ||
              !rawAfter.sameAs(after) ||
              jsonEncode(_fieldRenameCol()) != jsonEncode(colAfter) ||
              !_sameBytes(
                readback.single.toProto().writeToBuffer(),
                updated.toProto().writeToBuffer(),
              )) {
            throw StateError(
              'Field rename did not match the exact planned rows.',
            );
          }
          _verifyTemplateRawTyped(
            rawAfter,
            readback.single,
            canonicalRewrite: false,
          );
          verifyOwner();
          _verifyFieldRenameSchema();
          if (!_templateEditorRaw(source.id).sameAs(after) ||
              jsonEncode(_fieldRenameCol()) != jsonEncode(colAfter) ||
              externalGeneration != _collectionUndoExternalMutationGeneration) {
            throw StateError('Field rename rows changed before commit.');
          }
          // The final caller guard is still covered by Session. No caller
          // callback or await is permitted between capture and commit.
          final forward = session.changeset();
          final keys = _verifyFieldRenameChangeset(
            forward,
            before,
            after,
            colBefore,
            colAfter,
          );
          final inverse = -forward;
          _verifyFieldRenameChangeset(
            inverse,
            after,
            before,
            colAfter,
            colBefore,
          );
          replay = _FieldRenameReplay(
            id: source.id,
            before: before,
            after: after,
            colBefore: colBefore,
            colAfter: colAfter,
            forward: forward,
            inverse: inverse,
            changedKeys: keys,
          );
          step = _CollectionUndoStep(
            label: 'Rename field',
            counter: _collectionUndoStepCounter + 1,
            isCustom: true,
            actions: [
              _CollectionUndoAction(
                fieldRename: replay,
                changes: List.unmodifiable(
                  _collectionUndoChangesFromChangeset(
                    forward,
                    exactFieldRename: true,
                  ),
                ),
              ),
            ],
          );
        } finally {
          session.delete();
        }
        // Final checks and captured history above precede synchronous commit.
        commitAttempted = true;
        _executeCached('commit');
        if (!_database.autocommit) {
          throw StateError('Field rename commit could not be confirmed.');
        }
        entered = false;
        beginAllowed = false;
        committed = true;
        _collectionUndoStepCounter++;
        _collectionRedoSteps.clear();
        _collectionUndoSteps.add(step);
        if (_collectionUndoSteps.length > 30) _collectionUndoSteps.removeAt(0);
        _collectionUndoGeneration++;
        _collectionUndoLastEntryGeneration = _collectionUndoGeneration;
        return (after: after, col: colAfter, updated: updated);
      }, zoneValues: {_collectionUndoOperationZoneKey: this});
      await _flush();
      verifyOwner();

      // The mutation and persistent driver flush have completed. Hold the
      // same storage mutation lease for a new read-only data-lock capture.
      if (!_database.autocommit)
        throw StateError('Field rename readback is not autocommit.');
      beginAllowed = true;
      await beginExclusive();
      entered = !_database.autocommit;
      if (!entered)
        throw StateError('Field rename readback lock was not acquired.');
      verifyOwner();
      _verifyFieldRenameSchema();
      final actual = _templateEditorRaw(source.id);
      final types = await getNotetypesByIds([NotetypeId(source.id)]);
      verifyOwner();
      if (!actual.sameAs(result.after) ||
          !_templateEditorRaw(source.id).sameAs(result.after) ||
          jsonEncode(_fieldRenameCol()) != jsonEncode(result.col) ||
          types.length != 1 ||
          !_sameBytes(
            types.single.toProto().writeToBuffer(),
            result.updated.toProto().writeToBuffer(),
          )) {
        throw StateError('Saved field rename could not be confirmed.');
      }
      final confirmedSource = SqliteTemplateEditorSource._(
        this,
        source.id,
        types.single.toProto().writeToBuffer(),
        actual,
        _captureFieldStructureLocked(
          source.id,
          actual.rows['fields']!,
          types.single.config.kind,
          _ordinaryDataVersion(),
        ),
      );
      _executeCached('rollback');
      if (!_database.autocommit) {
        throw StateError('Field rename readback lock could not be released.');
      }
      entered = false;
      beginAllowed = false;
      verifyOwner();
      return confirmedSource;
    } on Object catch (error, stack) {
      Object? releaseFailure;
      StackTrace? releaseStack;
      if (beginAllowed && (entered || !_database.autocommit)) {
        try {
          _executeCached('rollback');
          if (!_database.autocommit)
            throw StateError('Field rename rollback was not confirmed.');
        } on Object catch (release, trace) {
          releaseFailure = release;
          releaseStack = trace;
        }
      }
      if (commitAttempted || committed || releaseFailure != null) {
        _templateEditorSourceUnconfirmed = true;
        _invalidateFieldStructureIdentity(source.id);
        Error.throwWithStackTrace(
          SqliteFieldRenameUnconfirmed(
            error,
            stack,
            releaseFailure: releaseFailure,
            releaseStack: releaseStack,
          ),
          stack,
        );
      }
      Error.throwWithStackTrace(error, stack);
    } finally {
      _releaseCollectionUndoOperation(operationDone);
    }
  }

  Future<void> restructureEditorTemplates(
    Notetype expected,
    Notetype updated,
    List<int> sourceOrdinals, {
    SqliteTemplateSaveAdmission? admission,
  }) async {
    admission?._checkSource(this, expected);
    final edited = Notetype.fromProto(updated.toProto().deepCopy());
    final mapping = List.of(sourceOrdinals);
    _checkEditorMap(
      mapping,
      expected.templates.length,
      edited.templates.length,
    );
    if (edited.id != expected.id ||
        expected.isCloze ||
        mapping.isEmpty ||
        edited.templates
                .map((t) => t.name.trim().toLowerCase())
                .toSet()
                .length !=
            mapping.length ||
        edited.templates.any((t) => t.name.trim().isEmpty))
      throw StateError('Invalid template structure');
    try {
      await runUndoableCollectionOperation(
        label: 'Change card templates',
        operation: CollectionUndoOperation.custom,
        advanceCounterOnCommitOnly: admission != null,
        verifyBeforeCommit: admission == null
            ? null
            : () => admission._verifyBeforeCommit(this),
        apply: () async {
          admission?._verifyBeforeWrite(this, expected);
          for (final (index, template) in edited.templates.indexed) {
            final target = template.config.targetDeckId;
            final old = mapping[index];
            if (old >= 0 &&
                expected.templates[old].config.targetDeckId == target)
              continue;
            if (target != Int64.ZERO &&
                _deckStorage.getDeck(target)?.configId == null)
              throw StateError("Invalid template deck");
          }
          final current = (await getNotetypesByIds([expected.id])).single;
          if (!_sameBytes(
            current.toProto().writeToBuffer(),
            expected.toProto().writeToBuffer(),
          ))
            throw StateError('Stale template snapshot');
          admission?._beginWrite(this, expected);
          final now =
              _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
          final id = _toSqlInt64(current.id.value);
          final config = current.config.deepCopy()..css = edited.config.css;
          config.reqs
            ..clear()
            ..addAll(_stockTemplateRequirements(edited));
          _database.execute(
            'UPDATE notetypes SET mtime_secs=?,usn=-1,config=? WHERE id=?',
            [now ~/ 1000, Uint8List.fromList(config.writeToBuffer()), id],
          );
          _database.execute('DELETE FROM templates WHERE ntid=?', [id]);
          for (final (i, t) in edited.templates.indexed) {
            _database.execute(
              'INSERT INTO templates (ntid,ord,name,mtime_secs,usn,config) VALUES (?,?,?,?,-1,?)',
              [
                id,
                i,
                t.name,
                now ~/ 1000,
                Uint8List.fromList(t.config.writeToBuffer()),
              ],
            );
          }
          for (final row in _database.select(
            'SELECT id FROM notes WHERE mid=?',
            [id],
          )) {
            final note = (await getNote(_readInt64(row['id'])))!;
            admission?.verifyOwner();
            await _mapEditorCards(note, edited, mapping, now);
            admission?.verifyOwner();
          }
          _advanceEditorSchema(now);
          if (admission != null) {
            await admission._captureAfterWrite(
              this,
              Notetype(
                id: current.id,
                name: current.name,
                mtimeSecs: Int64(now ~/ 1000),
                usn: -1,
                config: config,
                fields: current.fields,
                templates: [
                  for (final (i, t) in edited.templates.indexed)
                    CardTemplate(
                      ord: i,
                      name: t.name,
                      mtimeSecs: Int64(now ~/ 1000),
                      usn: -1,
                      config: t.config,
                    ),
                ],
              ),
            );
          }
        },
      );
    } on Object {
      if (admission != null && !_database.autocommit) {
        // A failure after acquiring a transaction without a confirmed rollback
        // must not be treated as a replayable pre-write rejection.
        admission.onMutationAttempted();
      }
      rethrow;
    }
  }

  Future<void> _mapEditorCards(
    Note edited,
    Notetype notetype,
    List<int>? mapping,
    int now, {
    bool generateOnly = false,
  }) async {
    final before = await allCardsOfNote(edited.id);
    // A cloze ordinal denotes a deletion number, not a normal template.
    // An implicit conversion must never drop the associated review history.
    if (!generateOnly && mapping == null) {
      final targets = _requiredCardOrdinals(edited, notetype, const []).toSet();
      final source = before.map((c) => c.templateIdx).toSet();
      final missing = source.difference(targets);
      final available = targets.difference(source);
      if (missing.isNotEmpty &&
          (missing.length != 1 || available.length != 1)) {
        throw UnsafeClozeConversion();
      }
      mapping = List.filled(targets.reduce((a, b) => a > b ? a : b) + 1, -1);
      for (final i in source.intersection(targets)) {
        mapping[i] = i;
      }
      if (missing.isNotEmpty) {
        mapping[available.single] = missing.single;
      }
    }
    if (!generateOnly)
      for (final c in before) {
        final ordinal = mapping?.indexOf(c.templateIdx) ?? c.templateIdx;
        if (ordinal < 0 ||
            (!notetype.isCloze && ordinal >= notetype.templates.length)) {
          _database.execute('DELETE FROM cards WHERE id=?', [
            _toSqlInt64(c.id),
          ]);
        } else if (ordinal != c.templateIdx) {
          _database.execute('UPDATE cards SET ord=?,mod=?,usn=-1 WHERE id=?', [
            ordinal,
            now ~/ 1000,
            _toSqlInt64(c.id),
          ]);
        }
      }
    final existingCards = await allCardsOfNote(edited.id);
    final requiredOrdinals = _requiredCardOrdinals(
      edited,
      notetype,
      existingCards,
    );
    if (requiredOrdinals.isNotEmpty) {
      final targetDeck = _deckForGeneratedCard(before, notetype.id.value);
      final existingDue = _existingNewCardDue(existingCards);
      final duePosition = existingDue == null
          ? _nextGeneratedCardPosition()
          : null;
      for (final ordinal in requiredOrdinals) {
        final templateIndex = notetype.isCloze ? 0 : ordinal;
        final templateTarget = notetype.isCloze
            ? Int64.ZERO
            : notetype.templates[templateIndex].config.targetDeckId;
        final deckId = _deckForAdding(
          templateTarget == Int64.ZERO ? targetDeck : templateTarget,
        );
        final due = existingDue ?? _dueForDeck(duePosition!, deckId);
        final card = Card.newCard(
          noteId: edited.id,
          templateIdx: ordinal,
          deckId: deckId,
          due: due,
        );
        _addCardSync(card);
      }
    }
  }

  bool get canWriteMedia =>
      _driver.mediaStorage is CollectionMediaImportStorage;

  bool get canPublishEditorMedia =>
      _driver.mediaStorage is CollectionEditorMediaPublishStorage;

  static const editorImageMaxBytes = 20 * 1024 * 1024;
  static const editorImageDraftMaxBytes = 48 * 1024 * 1024;
  static const editorImageDraftMaxFiles = 32;

  void _validateEditorImage(String name, List<int> bytes) {
    validateAnkiMediaFilename(name);
    if (name.lastIndexOf('.') <= 0 ||
        bytes.isEmpty ||
        bytes.length > editorImageMaxBytes) {
      throw const FormatException();
    }
  }

  Iterable<String> _editorImageNames(String name) sync* {
    final dot = name.lastIndexOf('.');
    for (var i = 0; i < 1000; i++) {
      yield i == 0
          ? name
          : validateAnkiMediaFilename(
              '${name.substring(0, dot)}_$i${name.substring(dot)}',
            );
    }
  }

  /// Chooses a usable provisional basename without writing to media storage.
  Future<String> suggestEditorImageName(
    String name,
    List<int> bytes, {
    required Iterable<String> draftNames,
  }) async {
    // Canonicalize before reserving an exact destination; ordinary editor
    // markup will then use the same basename as the published file.
    final normalized = unorm.nfc(name);
    _validateEditorImage(normalized, bytes);
    final occupied = {...(await listMedia()), ...draftNames};
    for (final candidate in _editorImageNames(normalized)) {
      if (!occupied.contains(candidate)) return candidate;
    }
    throw StateError('Too many files with the same name');
  }

  /// Publishes exact names together or reports a known no-write collision.
  /// Does not roll back media after a note error.
  Future<CollectionEditorMediaPublicationResult> publishEditorMediaIfAbsent(
    Map<String, List<int>> files, {
    String? expectedVersion,
  }) async {
    final store = _driver.mediaStorage;
    try {
      if (store is! CollectionEditorMediaPublishStorage) {
        throw const PortableIoUnsupported('editor media publication');
      }
      if (files.length > editorImageDraftMaxFiles)
        throw const FormatException();
      var total = 0;
      for (final entry in files.entries) {
        _validateEditorImage(entry.key, entry.value);
        total += entry.value.length;
        if (total > editorImageDraftMaxBytes) throw const FormatException();
      }
    } catch (error, trace) {
      Error.throwWithStackTrace(
        CollectionEditorMediaPublicationNotStarted(error),
        trace,
      );
    }
    return (store as CollectionEditorMediaPublishStorage)
        .publishEditorMediaIfAbsent(files, expectedVersion: expectedVersion);
  }

  Future<String> addEditorImage(
    String name,
    List<int> bytes, {
    SqliteEditorFieldAdmission? fieldAdmission,
    Int64? fieldTypeId,
  }) async {
    if ((fieldAdmission == null) != (fieldTypeId == null)) {
      throw StateError('Invalid editor media field identity.');
    }
    String? candidateAttempt;
    var knownPublished = false;
    void verifyFields() {
      if (fieldAdmission != null) fieldAdmission._verify(this, [fieldTypeId!]);
    }

    Future<String> publish() async {
      verifyFields();
      validateAnkiMediaFilename(name);
      final store = _driver.mediaStorage;
      if (store is! CollectionMediaImportStorage)
        throw const PortableIoUnsupported('media insertion');
      final writer = store as CollectionMediaImportStorage;
      _validateEditorImage(name, bytes);
      final occupied = (await listMedia()).toSet();
      verifyFields();
      for (final candidate in _editorImageNames(name)) {
        verifyFields();
        if (occupied.contains(candidate)) continue;
        if (fieldAdmission != null) candidateAttempt = candidate;
        final token = await writer.addFilesIfAbsent({candidate: bytes});
        if (token == null) {
          candidateAttempt = null;
          continue;
        }
        try {
          verifyFields();
          await writer.commitFilesIfOwned([candidate], token);
          if (fieldAdmission != null) knownPublished = true;
        } on Object catch (error, stack) {
          if (fieldAdmission == null) {
            await writer.removeFilesIfOwned([candidate], token);
            rethrow;
          }
          try {
            // Ownership may already have ended if the publication response
            // was lost. Only the driver's own exact token can compensate.
            await writer.removeFilesIfOwned([candidate], token);
          } on Object {
            // Preserve the original publication/route failure; the outer
            // guard reports an unconfirmed candidate and requires inspection.
          }
          Error.throwWithStackTrace(error, stack);
        }
        // After a genuine media commit, a stale route is not proof that
        // this file is still owned by this invocation or safe to remove.
        verifyFields();
        return candidate;
      }
      throw StateError('Too many files with the same name');
    }

    if (fieldAdmission == null) return publish();
    return _withExternalCollectionMutation(() async {
      fieldAdmission.verifyOwner();
      if (!_database.autocommit || !templateEditorSourceUsable) {
        throw StateError('The editor media field lock cannot be entered.');
      }
      var entered = false;
      (Object, StackTrace)? primary;
      try {
        await beginExclusive();
        entered = !_database.autocommit;
        if (!entered) throw StateError('The editor media field lock failed.');
        final result = await publish();
        verifyFields();
        return result;
      } on Object catch (error, stack) {
        primary = (error, stack);
        final candidate = candidateAttempt;
        if (candidate != null) {
          Error.throwWithStackTrace(
            SqliteEditorImageUnconfirmed(
              candidate,
              knownPublished,
              error,
              stack,
            ),
            stack,
          );
        }
        rethrow;
      } finally {
        try {
          if (entered || !_database.autocommit) {
            _executeCached('rollback');
            if (!_database.autocommit)
              throw StateError('The media field lock release failed.');
          }
        } on Object catch (error, stack) {
          _templateEditorSourceUnconfirmed = true;
          final candidate = candidateAttempt;
          if (candidate != null) {
            Error.throwWithStackTrace(
              SqliteEditorImageUnconfirmed(
                candidate,
                knownPublished,
                primary?.$1 ?? error,
                primary?.$2 ?? stack,
              ),
              primary?.$2 ?? stack,
            );
          }
          Error.throwWithStackTrace(
            SqliteEditorFieldMutationUnconfirmed(
              primary?.$1 ?? error,
              primary?.$2 ?? stack,
              sqlCommitted: false,
              releaseFailure: error,
              releaseStack: stack,
            ),
            primary?.$2 ?? stack,
          );
        }
      }
    });
  }

  /// Reads a named media object. Names are validated before reaching the host.
  Future<Stream<List<int>>?> readMedia(String filename) {
    final safeName = validateAnkiMediaFilename(filename);
    final media = _driver.mediaStorage;
    if (media == null) {
      throw const PortableIoUnsupported('collection media read');
    }
    return media.read(safeName);
  }

  /// Lists media filenames available to this collection.
  CollectionMediaTrash? get mediaTrash {
    final store = _driver.mediaStorage;
    return store is CollectionMediaTrash ? store as CollectionMediaTrash : null;
  }

  Future<Iterable<String>> listMedia() async {
    final media = _driver.mediaStorage;
    if (media == null) {
      throw const PortableIoUnsupported('collection media listing');
    }
    return (await media.list()).map(validateAnkiMediaFilename).toList();
  }

  /// Adds a new note to [deckId], generating the cards Core requires.
  ///
  /// The caller selects the deck (including resolving any host-side default
  /// deck preference). The note, registered tags, cards, config updates, and
  /// collection modification time are committed together. Note, SQL, card,
  /// and config failures before savepoint release roll back and leave [note]
  /// with its original ID. The driver's async flush occurs after SQLite
  /// commits; if that flush fails, this future reports a post-commit error and
  /// the caller must re-read the collection before retrying.
  Future<void> _runEditorMediaBeforeNoteWrite(
    Notetype notetype,
    EditorMediaBeforeNoteWrite prepare,
    bool normalizeText,
  ) async {
    if (_closing || _connectionClosed || _closed || notetype.isImageOcclusion) {
      throw StateError('The ordinary editor collection or note type changed.');
    }
    await prepare(
      notetype.id.value,
      List<String>.unmodifiable(notetype.fields.map((field) => field.name)),
      normalizeText,
    );
    if (_closing || _connectionClosed || _closed) {
      throw StateError('collection storage is closing');
    }
  }

  // A route/owner/default callback is a read-only witness, not a SQL
  // mutation capability. Check the connection's actual 64-bit total changes
  // (including trigger and rolled-back changes) and schema boundaries around
  // it while the real write transaction is held. The selected storage
  // methods issue their own fixed SQL only after this check.
  (Int64, Object?, Object?, bool) _fieldCallbackStamp() => (
    _readInt64(_database.select('SELECT total_changes()').single.columnAt(0)),
    _database.select('PRAGMA main.schema_version').single.columnAt(0),
    _database.select('PRAGMA temp.schema_version').single.columnAt(0),
    _database.autocommit,
  );

  T _verifyFieldCallback<T>(T Function() callback) {
    final before = _fieldCallbackStamp();
    final result = callback();
    if (_fieldCallbackStamp() != before) {
      throw StateError('The editor field callback changed database state.');
    }
    return result;
  }

  Future<T> _withGuardedEditorFieldMutation<T>(
    SqliteEditorFieldAdmission admission,
    List<Int64> ids,
    Future<T> Function() mutate, {
    void Function()? onConfirmedRollback,
    void Function()? verifyCapturedResult,
    void Function()? onSqlCommitted,
  }) => _withExternalCollectionMutation(() async {
    admission.verifyOwner();
    if (!templateEditorSourceUsable || !_database.autocommit) {
      throw StateError(
        'The editor field mutation cannot enter this transaction.',
      );
    }
    var commitAttempted = false;
    var entered = false;
    var committed = false;
    try {
      await beginExclusive();
      entered = !_database.autocommit;
      if (!entered)
        throw StateError('Editor field mutation lock was not acquired.');
      admission._verify(this, ids);
      final result = await runZoned(
        mutate,
        zoneValues: {_collectionUndoOperationZoneKey: this},
      );
      admission._verify(this, ids);
      verifyCapturedResult?.call();
      commitAttempted = true;
      _executeCached('commit');
      if (!_database.autocommit) {
        throw StateError('Editor field mutation commit was not confirmed.');
      }
      entered = false;
      committed = true;
      // These existing add/default operations are not journal entries. Only
      // their actual successful commit invalidates the prior undo history.
      discardExistingNoteUpdateUndoHistory();
      onSqlCommitted?.call();
      await _flush();
      admission.verifyOwner();
      return result;
    } on Object catch (error, stack) {
      (Object, StackTrace)? release;
      if (entered || !_database.autocommit) {
        try {
          if (_database.autocommit) {
            throw StateError('Editor field mutation lost its transaction.');
          }
          _executeCached('rollback');
          if (!_database.autocommit) {
            throw StateError(
              'Editor field mutation rollback was not confirmed.',
            );
          }
        } on Object catch (failure, failureStack) {
          release = (failure, failureStack);
        }
      }
      if (commitAttempted || committed || release != null) {
        if (!committed || release != null)
          _templateEditorSourceUnconfirmed = true;
        Error.throwWithStackTrace(
          SqliteEditorFieldMutationUnconfirmed(
            error,
            stack,
            sqlCommitted: committed,
            releaseFailure: release?.$1,
            releaseStack: release?.$2,
          ),
          stack,
        );
      }
      onConfirmedRollback?.call();
      Error.throwWithStackTrace(error, stack);
    }
  });

  Future<AddNoteResult> addNoteToDeck(
    Note note,
    Int64 deckId, {
    EditorMediaBeforeNoteWrite? prepareEditorMedia,
    SqliteEditorFieldAdmission? fieldAdmission,
    void Function(SqliteGuardedAddReceipt)? onCommittedFieldAdd,
  }) async {
    if (onCommittedFieldAdd != null && fieldAdmission == null) {
      throw StateError(
        'An original field Add receipt requires field admission.',
      );
    }
    SqliteGuardedAddReceipt? capturedAdd;
    var startedOwnAdd = false;
    Future<AddNoteResult> mutate() async {
      void verifyFields() => fieldAdmission?._verify(this, [note.notetypeId]);
      if (_closing || _connectionClosed || _closed) {
        throw StateError('collection storage is closing');
      }
      verifyFields();
      if (note.id != Int64.ZERO) {
        throw StateError('note ID must be zero before it can be added');
      }
      final notetypes = await getNotetypesByIds([NotetypeId(note.notetypeId)]);
      if (notetypes.isEmpty) {
        throw StateError('missing note type: ${note.notetypeId}');
      }
      // Another call may have saved this same mutable Note while the lookup was
      // pending.
      if (note.id != Int64.ZERO) {
        throw StateError('note ID must be zero before it can be added');
      }
      verifyFields();
      final notetype = notetypes.single;
      final normalizeText = _normalizeNoteText;
      if (prepareEditorMedia != null) {
        if (_deckStorage.getDeck(deckId)?.configId == null) {
          throw StateError('The selected note deck no longer exists.');
        }
        final stamp = fieldAdmission == null ? null : _fieldCallbackStamp();
        await _runEditorMediaBeforeNoteWrite(
          notetype,
          prepareEditorMedia,
          normalizeText,
        );
        if (stamp != null && _fieldCallbackStamp() != stamp) {
          throw StateError('Editor media preparation changed database state.');
        }
        verifyFields();
        if (note.id != Int64.ZERO ||
            note.notetypeId != notetype.id.value ||
            _deckStorage.getDeck(deckId)?.configId == null) {
          throw StateError(
            'The editor note or deck changed during media preparation.',
          );
        }
      }
      final operationMillis =
          _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
      verifyFields();
      final originalId = note.id;
      _database.execute('SAVEPOINT core_add_note');
      startedOwnAdd = true;
      late final AddNoteResult result;
      try {
        final addedTags = _canonifyEditedTags(note);
        note.prepareForUpdate(notetype, normalizeText: normalizeText);
        note.markModified(-1, mtimeSecs: operationMillis ~/ 1000);
        _noteStorage.addNote(note);
        _invalidateOrdinaryNoteIdentity(note.id);

        final lastDeckConfigKey = '_nt_${note.notetypeId}_lastDeck';
        final lastNotetypeConfigKey = '_deck_${deckId}_lastNotetype';
        var configChanged = false;
        var nextPositionChanged = false;
        var generatedCardCount = 0;
        final ordinals = _requiredCardOrdinals(note, notetype, const []);
        if (ordinals.isNotEmpty) {
          final nextPosition = _nextGeneratedCardPosition(
            modifiedAtMillis: operationMillis,
          );
          nextPositionChanged = true;
          for (final ordinal in ordinals) {
            final hasTemplateTarget =
                !notetype.isCloze &&
                _normalTemplateRendersForNote(note, notetype, ordinal);
            final templateTargetDeck = hasTemplateTarget
                ? notetype.templates[ordinal].config.targetDeckId
                : Int64.ZERO;
            final targetDeck = templateTargetDeck == Int64.ZERO
                ? deckId
                : templateTargetDeck;
            final actualDeck = _deckForAdding(targetDeck);
            final due = _dueForDeck(nextPosition, actualDeck);
            final card = Card.newCard(
              noteId: note.id,
              templateIdx: ordinal,
              deckId: actualDeck,
              due: due,
            );
            _addCardSync(card);
            generatedCardCount++;
          }
        }

        final configMillis = operationMillis;
        configChanged |= _setOperationConfig(
          lastDeckConfigKey,
          _jsonInt64(deckId),
          configMillis,
        );
        configChanged |= _setOperationConfig(
          lastNotetypeConfigKey,
          _jsonInt64(note.notetypeId),
          configMillis,
        );
        configChanged |= _setOperationConfig(
          'curModel',
          _jsonInt64(note.notetypeId),
          configMillis,
        );
        _database.execute('UPDATE col SET mod = ?', [operationMillis]);
        _database.execute('RELEASE core_add_note');
        result = AddNoteResult(
          note: note,
          generatedCardCount: generatedCardCount,
          changes: protoCollection.OpChanges(
            note: true,
            card: generatedCardCount > 0,
            tag: addedTags.isNotEmpty,
            config: configChanged || nextPositionChanged,
            mtime: true,
          ),
        );
      } catch (error, stackTrace) {
        try {
          _database.execute('ROLLBACK TO core_add_note');
          _database.execute('RELEASE core_add_note');
        } catch (_) {
          // Preserve the original failure.
        }
        note.id = originalId;
        Error.throwWithStackTrace(error, stackTrace);
      }
      if (onCommittedFieldAdd != null) {
        verifyFields();
        final actual = await getNote(note.id);
        verifyFields();
        if (actual == null ||
            actual.id != note.id ||
            actual.guid != note.guid ||
            actual.notetypeId != note.notetypeId ||
            jsonEncode(actual.fields) != jsonEncode(note.fields) ||
            jsonEncode(actual.tags) != jsonEncode(note.tags)) {
          throw StateError('The actual newly inserted note did not match.');
        }
        final raw = _ordinaryNoteRaw(note.id, note.notetypeId);
        _verifyOrdinaryNoteTyped(raw, actual);
        final cards = _ordinaryCardHistory(note.id);
        if (cards.cards.length != result.generatedCardCount) {
          throw StateError('The actual new note cards did not match.');
        }
        capturedAdd = SqliteGuardedAddReceipt._(
          this,
          actual,
          raw,
          cards,
          _ordinaryNoteIdentities.putIfAbsent(note.id, Object.new),
          fieldAdmission!._sources.single,
          result.generatedCardCount,
        );
      }
      return result;
    }

    if (fieldAdmission != null) {
      return _withGuardedEditorFieldMutation(
        fieldAdmission,
        [note.notetypeId],
        mutate,
        onConfirmedRollback: () {
          if (startedOwnAdd) note.id = Int64.ZERO;
        },
        verifyCapturedResult: onCommittedFieldAdd == null
            ? null
            : () => capturedAdd!._verifyLocked(this),
        onSqlCommitted: onCommittedFieldAdd == null
            ? null
            : () => onCommittedFieldAdd(capturedAdd!),
      );
    }
    final operationResult = await _withExternalCollectionMutation(mutate);
    await _flushIfAutocommit();
    return operationResult;
  }

  /// Confirm the original committed Add and retry only the driver's flush.
  /// No note/card/config SQL write, no history entry or fresh write receipt.
  Future<int> recoverGuardedFieldAdd(
    SqliteGuardedAddReceipt receipt, {
    required void Function() verifyOwner,
    Future<void> Function()? verifyPublishedMedia,
  }) => _withExternalCollectionMutation(() async {
    verifyOwner();
    if (!ordinaryNoteSourceUsable ||
        !_database.autocommit ||
        !identical(receipt._owner, this)) {
      throw StateError(
        'Reopen the original collection to inspect the committed note.',
      );
    }
    Future<void> read() async {
      var entered = false;
      (Object, StackTrace)? primary;
      try {
        await beginExclusive();
        entered = !_database.autocommit;
        if (!entered) throw StateError('The committed note read lock failed.');
        _verifyFieldCallback(verifyOwner);
        receipt._verifyLocked(this);
        if (verifyPublishedMedia != null) {
          final stamp = _fieldCallbackStamp();
          await verifyPublishedMedia();
          if (_fieldCallbackStamp() != stamp) {
            throw StateError(
              'The media recovery check changed database state.',
            );
          }
        }
        _verifyFieldCallback(verifyOwner);
        receipt._verifyLocked(this);
      } on Object catch (error, stack) {
        primary = (error, stack);
        rethrow;
      } finally {
        try {
          if (entered || !_database.autocommit) {
            _executeCached('rollback');
            if (!_database.autocommit)
              throw StateError('The committed note read lock release failed.');
          }
        } on Object catch (error, stack) {
          _templateEditorSourceUnconfirmed = true;
          Error.throwWithStackTrace(
            SqliteEditorFieldMutationUnconfirmed(
              primary?.$1 ?? error,
              primary?.$2 ?? stack,
              sqlCommitted: true,
              releaseFailure: error,
              releaseStack: stack,
            ),
            primary?.$2 ?? stack,
          );
        }
      }
      verifyOwner();
    }

    await read();
    // No _flushIfAutocommit/history invalidation: this is only durability of
    // the actual previously committed data, never a new edit or Add.
    await _flush();
    await read();
    return receipt.cardCount;
  });

  Map<String, Int64> get csvDecks => {
    for (final deck in _deckStorage.getAllDecks())
      if (deck.configId != null) deck.name.replaceAll('\x1f', '::'): deck.id,
  };

  /// Imports prepared CSV notes as one SQLite transaction, including cards.
  /// A malformed note or failed card generation rolls back every row in the
  /// batch. The driver's flush happens after commit and may report a
  /// post-commit persistence error; callers should reload before retrying.
  Future<CollectionCsvImportResult> importNotesAtomically(
    List<Note> notes, {
    required Int64 deckId,
    List<Int64>? rowDeckIds,
    List<String>? expectedCsvDeckNames,
    Set<int>? mappedFieldIndexes,
    Map<NotetypeId, List<int>>? expectedCsvNotetypes,
    bool updateTags = true,
    Set<String>? guidValuesToMatch,
    protoImport.CsvMetadata_DupeResolution dupeResolution =
        protoImport.CsvMetadata_DupeResolution.UPDATE,
    protoImport.CsvMetadata_MatchScope matchScope =
        protoImport.CsvMetadata_MatchScope.NOTETYPE,
  }) => _importNotesAtomically(
    notes,
    deckId: deckId,
    rowDeckIds: rowDeckIds,
    expectedCsvDeckNames: expectedCsvDeckNames,
    mappedFieldIndexes: mappedFieldIndexes,
    expectedCsvNotetypes: expectedCsvNotetypes,
    updateTags: updateTags,
    guidValuesToMatch: guidValuesToMatch,
    dupeResolution: dupeResolution,
    matchScope: matchScope,
  );

  Future<CollectionCsvImportResult> _importNotesAtomically(
    List<Note> notes, {
    required Int64 deckId,
    List<Int64>? rowDeckIds,
    List<String>? expectedCsvDeckNames,
    Set<int>? mappedFieldIndexes,
    Map<NotetypeId, List<int>>? expectedCsvNotetypes,
    bool updateTags = true,
    Set<String>? guidValuesToMatch,
    protoImport.CsvMetadata_DupeResolution dupeResolution =
        protoImport.CsvMetadata_DupeResolution.UPDATE,
    protoImport.CsvMetadata_MatchScope matchScope =
        protoImport.CsvMetadata_MatchScope.NOTETYPE,
    void Function()? beforeCommit,
  }) async {
    if (notes.length > 100000) {
      throw ArgumentError.value(notes.length, 'notes', 'exceeds import limit');
    }
    if (notes.isEmpty) return const CollectionCsvImportResult();
    // Capture the approved catalog before waiting for the write lock. The
    // entire catalog is needed: a new numeric ID can supersede a name.
    final expected = expectedCsvNotetypes == null
        ? null
        : {
            for (final entry in expectedCsvNotetypes.entries)
              entry.key: List<int>.unmodifiable(entry.value),
          };
    final expectedDeckNames = expectedCsvDeckNames == null
        ? null
        : List<String>.unmodifiable(expectedCsvDeckNames);
    return _withExternalCollectionMutation(() async {
      if (_closing || _connectionClosed || _closed) {
        throw StateError('collection storage is closing');
      }
      final destinations = rowDeckIds == null
          ? null
          : List<Int64>.of(rowDeckIds);
      if (destinations != null && destinations.length != notes.length) {
        throw ArgumentError('Every CSV row must have a destination.');
      }
      if (expectedDeckNames == null) {
        for (final id in destinations?.toSet() ?? {deckId}) {
          if (_deckStorage.getDeck(id)?.configId == null) {
            throw ArgumentError.value(
              id,
              'deckId',
              'must identify an existing normal deck',
            );
          }
        }
      }
      // Validate and snapshot only after acquiring the collection mutation
      // lock. A concurrent import of the same caller-owned Note may have
      // committed and assigned its ID while this call was waiting.
      for (final note in notes) {
        if (note.id != Int64.ZERO) {
          throw StateError('imported note ID must be zero');
        }
      }
      final originalStates = notes.map(_CsvImportNoteState.capture).toList();
      final result = await runZoned(() async {
        await beginExclusive();
        var added = 0;
        var updated = 0;
        var preserved = 0;
        try {
          if (expectedDeckNames != null) {
            if (destinations == null ||
                expectedDeckNames.length != notes.length) {
              throw ArgumentError(
                'Every CSV row must have an approved deck name.',
              );
            }
            // The confirmation captured both name and identity. Do not silently
            // reroute after a rename, deletion, or replacement while it was open.
            final currentDecks = csvDecks;
            for (final (index, name) in expectedDeckNames.indexed) {
              if (currentDecks[name] != destinations[index]) {
                throw CsvDestinationError(
                  index + 1,
                  'Normal deck changed on CSV row ${index + 1}.',
                  isDeck: true,
                );
              }
            }
          }
          if (expected != null) {
            final ids = await getAllNotetypeIds();
            final current = await getNotetypesByIds(ids);
            if (current.length != expected.length ||
                current.length != ids.length ||
                current.any((type) {
                  final before = expected[type.id];
                  return before == null ||
                      !_sameBytes(before, type.toProto().writeToBuffer());
                }) ||
                notes.any((note) {
                  return !expected.containsKey(NotetypeId(note.notetypeId));
                })) {
              throw const FormatException(
                'CSV note types changed. Reopen import and check the preview.',
              );
            }
          }
          final guidMatches =
              dupeResolution !=
                      protoImport.CsvMetadata_DupeResolution.DUPLICATE &&
                  notes.any(
                    (note) =>
                        note.guid.isNotEmpty &&
                        (guidValuesToMatch == null ||
                            guidValuesToMatch.contains(note.guid)),
                  )
              ? _csvGuidMatches(notes, guidValuesToMatch: guidValuesToMatch)
              : const <String, List<NoteChecksumMatch>>{};
          final notetypeCache = <String, Notetype>{};
          final random = Random.secure();
          for (final (index, note) in notes.indexed) {
            final targetDeck = destinations?[index] ?? deckId;
            final notetypeKey = note.notetypeId.toString();
            var notetype = notetypeCache[notetypeKey];
            if (notetype == null) {
              final loaded = await getNotetypesByIds([
                NotetypeId(note.notetypeId),
              ]);
              if (loaded.isEmpty) {
                throw StateError('missing note type: ${note.notetypeId}');
              }
              notetype = loaded.single;
              notetypeCache[notetypeKey] = notetype;
            }
            if (destinations != null &&
                !notetype.isCloze &&
                notetype.templates.any((template) {
                  final override = template.config.targetDeckId;
                  return override != Int64.ZERO && override != targetDeck;
                })) {
              throw ImportDeckOverrideConflict(
                index + 1,
                _deckStorage.getDeck(targetDeck)!.name.replaceAll('\x1f', '::'),
              );
            }
            note.prepareForUpdate(notetype, normalizeText: _normalizeNoteText);
            final duplicate =
                dupeResolution ==
                    protoImport.CsvMetadata_DupeResolution.DUPLICATE
                ? null
                : _csvDuplicateForNote(
                    note,
                    deckId: targetDeck,
                    matchScope: matchScope,
                    hasSuppliedGuid:
                        note.guid.isNotEmpty &&
                        (guidValuesToMatch == null ||
                            guidValuesToMatch.contains(note.guid)),
                    guidMatches: guidMatches,
                  );
            if (duplicate != null &&
                dupeResolution ==
                    protoImport.CsvMetadata_DupeResolution.PRESERVE) {
              preserved++;
              continue;
            }
            if (duplicate != null &&
                dupeResolution ==
                    protoImport.CsvMetadata_DupeResolution.UPDATE) {
              final existing = await getNote(duplicate.noteId);
              if (existing == null) {
                throw StateError(
                  'duplicate note disappeared during CSV import',
                );
              }
              final edited = Note(
                id: existing.id,
                guid: existing.guid,
                notetypeId: existing.notetypeId,
                usn: existing.usn,
                tags: updateTags ? note.tags : existing.tags,
                fields: [
                  for (var index = 0; index < note.fields.length; index++)
                    if (mappedFieldIndexes == null ||
                        mappedFieldIndexes.contains(index))
                      note.fields[index]
                    else if (index < existing.fields.length)
                      existing.fields[index]
                    else
                      '',
                ],
              );
              final result = await _updateExistingNote(
                edited,
                operationTimeMillis:
                    _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch,
              );
              if (result.changed) {
                updated++;
              } else {
                preserved++;
              }
              continue;
            }
            if (dupeResolution ==
                protoImport.CsvMetadata_DupeResolution.DUPLICATE) {
              // An intentional copy is a new identity, even if the input
              // carries a GUID used by a previous import.
              final copy = Note(
                notetypeId: note.notetypeId,
                guid: base64Url.encode(
                  List.generate(12, (_) => random.nextInt(256)),
                ),
                fields: note.fields,
                tags: note.tags,
              );
              await addNoteToDeck(copy, targetDeck);
              // The input retains its source GUID and must not acquire the
              // database identity of a different, independently editable note.
            } else {
              await addNoteToDeck(note, targetDeck);
            }
            added++;
            if ((guidValuesToMatch == null ||
                    guidValuesToMatch.contains(note.guid)) &&
                dupeResolution !=
                    protoImport.CsvMetadata_DupeResolution.DUPLICATE &&
                note.guid.isNotEmpty) {
              guidMatches
                  .putIfAbsent('${note.notetypeId}:${note.guid}', () => [])
                  .add(
                    NoteChecksumMatch(
                      noteId: note.id,
                      firstField: note.fields.firstOrNull ?? '',
                    ),
                  );
            }
          }
          beforeCommit?.call();
          _database.execute('COMMIT');
        } catch (error, stackTrace) {
          var rolledBack = _database.autocommit;
          if (!rolledBack) {
            try {
              _database.execute('ROLLBACK');
              rolledBack = true;
            } catch (_) {
              // Preserve the original import error.
            }
          }
          if (rolledBack) {
            for (final state in originalStates) {
              state.restore();
            }
            try {
              await _flush();
            } catch (_) {
              // Preserve the original import error after restoring inputs.
            }
          }
          Error.throwWithStackTrace(error, stackTrace);
        }
        return CollectionCsvImportResult(
          added: added,
          updated: updated,
          preserved: preserved,
        );
      }, zoneValues: {_collectionUndoOperationZoneKey: this});
      discardExistingNoteUpdateUndoHistory();
      // A flush failure happens after SQLite committed, so history must already
      // be invalidated before the error is surfaced to the caller.
      try {
        await _flush();
      } catch (error) {
        throw CollectionCsvImportCommittedFlushException(error);
      }
      return result;
    });
  }

  NoteChecksumMatch? _csvDuplicateForNote(
    Note note, {
    required Int64 deckId,
    required protoImport.CsvMetadata_MatchScope matchScope,
    required bool hasSuppliedGuid,
    required Map<String, List<NoteChecksumMatch>> guidMatches,
  }) {
    if (hasSuppliedGuid && note.guid.isNotEmpty) {
      final matches =
          guidMatches['${note.notetypeId}:${note.guid}'] ?? const [];
      NoteChecksumMatch? selected;
      for (final guidMatch in matches) {
        if (matchScope !=
                protoImport.CsvMetadata_MatchScope.NOTETYPE_AND_DECK ||
            _database.select(
              'SELECT 1 FROM cards WHERE nid = ? AND did = ? LIMIT 1',
              [_toSqlInt64(guidMatch.noteId), _toSqlInt64(deckId)],
            ).isNotEmpty) {
          if (selected != null) {
            throw StateError('More than one note matches the imported GUID.');
          }
          selected = guidMatch;
        }
      }
      return selected;
    }
    if (note.fields.isEmpty) return null;
    final firstField = stripHtmlPreservingMediaFilenames(note.fields.first);
    if (firstField.trim().isEmpty) return null;
    NoteChecksumMatch? selected;
    for (final match in getNoteFieldsByChecksum(
      note.notetypeId,
      note.checksum ?? 0,
    )) {
      if (stripHtmlPreservingMediaFilenames(match.firstField) != firstField) {
        continue;
      }
      if (matchScope == protoImport.CsvMetadata_MatchScope.NOTETYPE_AND_DECK) {
        final exists = _database.select(
          'SELECT 1 FROM cards WHERE nid = ? AND did = ? LIMIT 1',
          [_toSqlInt64(match.noteId), _toSqlInt64(deckId)],
        );
        if (exists.isEmpty) continue;
      }
      if (selected != null) {
        throw StateError(
          'More than one note matches the imported first field.',
        );
      }
      selected = match;
    }
    return selected;
  }

  Map<String, List<NoteChecksumMatch>> _csvGuidMatches(
    List<Note> notes, {
    required Set<String>? guidValuesToMatch,
  }) {
    final uniqueKeys = <String, (Int64, String)>{};
    for (final note in notes) {
      if (note.guid.isEmpty ||
          (guidValuesToMatch != null &&
              !guidValuesToMatch.contains(note.guid))) {
        continue;
      }
      uniqueKeys['${note.notetypeId}:${note.guid}'] = (
        note.notetypeId,
        note.guid,
      );
    }
    if (uniqueKeys.isEmpty) return const {};
    _database.execute('DROP TABLE IF EXISTS temp.csv_import_guid_keys');
    _database.execute('''
      CREATE TEMP TABLE csv_import_guid_keys (
        mid INTEGER NOT NULL,
        guid TEXT NOT NULL,
        PRIMARY KEY (mid, guid)
      ) WITHOUT ROWID
    ''');
    try {
      for (final (mid, guid) in uniqueKeys.values) {
        _database.execute(
          'INSERT OR IGNORE INTO temp.csv_import_guid_keys (mid, guid) VALUES (?, ?)',
          [_toSqlInt64(mid), guid],
        );
      }
      final rows = _database.select('''
        SELECT n.id, n.guid, n.mid, n.mod, n.usn, n.tags,
          CASE WHEN typeof(n.flds)='text' THEN 'x'||n.flds ELSE n.flds END AS flds,
          'x'||cast(n.sfld AS text) AS sfld, n.csum, n.flags, n.data
        FROM notes AS n
        INNER JOIN temp.csv_import_guid_keys AS g
          ON g.mid = n.mid AND g.guid = n.guid
      ''');
      final matches = <String, List<NoteChecksumMatch>>{};
      for (final row in rows) {
        final existing = _noteFromRow(row);
        matches
            .putIfAbsent('${row['mid']}:${row['guid']}', () => [])
            .add(
              NoteChecksumMatch(
                noteId: existing.id,
                firstField: existing.fields.firstOrNull ?? '',
              ),
            );
      }
      return matches;
    } finally {
      _database.execute('DROP TABLE IF EXISTS temp.csv_import_guid_keys');
    }
  }

  /// Inserts [note] only when its ID is unused.
  Future<bool> addNoteIfUnique(Note note) async {
    final inserted = await _withExternalCollectionMutation(() {
      final inserted = _noteStorage.addNoteIfUnique(note);
      if (inserted) _invalidateOrdinaryNoteIdentity(note.id);
      return inserted;
    });
    await _flushIfAutocommit();
    return inserted;
  }

  /// Inserts or replaces the row with [note]'s ID.
  Future<void> addOrUpdateNote(Note note) async {
    await _withExternalCollectionMutation(() {
      _invalidateOrdinaryNoteIdentity(note.id);
      _noteStorage.addOrUpdateNote(note);
    });
    await _flushIfAutocommit();
  }

  /// Removes a note; a missing ID is a successful no-op.
  Future<void> removeNote(Int64 noteId) async {
    await _withExternalCollectionMutation(() {
      _invalidateOrdinaryNoteIdentity(noteId);
      _noteStorage.removeNote(noteId);
    });
    await _flushIfAutocommit();
  }

  /// Returns source-compatible review log row operations on this collection.
  RevlogStorage get revlog => _revlogStorage;

  /// Projects this collection's revlog history into FSRS training examples.
  ///
  /// The timing and cutoff inputs are explicit, and reading the history does
  /// not mutate collection state.
  FsrsTrainingItems fsrsTrainingItems({
    required TimestampSecs nextDayAt,
    required Int64 ignoreRevlogsBefore,
  }) {
    final revlogsByCard = <List<RevlogEntry>>[];
    Int64? currentCardId;
    for (final entry in _revlogStorage.getAllRevlogEntriesInCardOrder()) {
      if (currentCardId != entry.cardId) {
        currentCardId = entry.cardId;
        revlogsByCard.add(<RevlogEntry>[]);
      }
      revlogsByCard.last.add(entry);
    }
    return computeFsrsTrainingItems(
      revlogsByCard: revlogsByCard,
      nextDayAt: nextDayAt,
      ignoreRevlogsBefore: ignoreRevlogsBefore,
    );
  }

  /// Evaluates current FSRS parameters against histories selected by [search].
  ///
  /// A null or empty search denotes Core's whole-collection fast path, which
  /// includes revlogs whose cards have been deleted. A non-empty search uses
  /// the collection search planner and includes histories only for matching
  /// cards. The operation captures timing once and does not mutate storage.
  Future<FsrsLegacyCollectionEvaluationResult> evaluateFsrsParametersLegacy({
    required String? search,
    required Int64 ignoreRevlogsBefore,
    required List<double> parameters,
    DateTime? now,
    bool Function(FsrsTrainingProgress progress)? onProgress,
  }) async {
    final capturedNow = now ?? DateTime.now();
    final timing = timingTodayForNow(now: capturedNow);
    final isWholeCollection = search == null || search.trim().isEmpty;
    Set<Int64>? selectedCardIds;
    if (!isWholeCollection) {
      final searchTiming = SearchSqlTiming(
        daysElapsed: timing.daysElapsed,
        now: BigInt.from(timing.now),
        learnAheadSecs: _readSearchIntConfig(
          'collapseTime',
          defaultValue: 1200,
        ),
        nextDayAt: BigInt.from(timing.nextDayAt),
      );
      final searchContext = await _fsrsSimulatorSearchContext([search]);
      selectedCardIds = (await _searchCardIds(
        search,
        searchTiming: searchTiming,
        deckIdsByPreset: searchContext.deckIdsByPreset,
        deckIdsWithChildren: searchContext.deckIdsWithChildren,
        currentDeckName: searchContext.currentDeckName,
        regexFieldsByNotetype: searchContext.regexFieldsByNotetype,
        normalizeNoteText: searchContext.normalizeNoteText,
        textSearchContext: searchContext.textSearchContext,
        fieldSearchContext: searchContext.fieldSearchContext,
        duplicatesContext: searchContext.duplicatesContext,
      )).map((id) => Int64.parseInt(id.toString())).toSet();
    }
    final revlogsByCard = <Int64, List<RevlogEntry>>{};
    final revlogs = selectedCardIds == null
        ? _revlogStorage.getAllRevlogEntriesInCardOrder()
        : _revlogStorage.getRevlogEntriesForCardsInCardOrder(selectedCardIds);
    for (final entry in revlogs) {
      (revlogsByCard[entry.cardId] ??= <RevlogEntry>[]).add(entry);
    }
    final trainingItems = computeFsrsTrainingItems(
      revlogsByCard: revlogsByCard.values.toList(growable: false),
      nextDayAt: TimestampSecs(timing.nextDayAt),
      ignoreRevlogsBefore: ignoreRevlogsBefore,
    );
    final metrics = await evaluateFsrsParametersLegacyAsync(
      trainingItems.items,
      parameters,
      onProgress: (progress) =>
          onProgress?.call(
            FsrsTrainingProgress(
              splits: [
                FsrsTrainingSplitProgress(
                  epoch: 1,
                  epochTotal: 1,
                  itemsProcessed: progress.current,
                  itemsTotal: progress.total,
                ),
              ],
              finished: progress.current == progress.total,
              reviews: trainingItems.reviewCount,
            ),
          ) ??
          true,
    );
    return FsrsLegacyCollectionEvaluationResult(
      metrics: metrics,
      reviewCount: trainingItems.reviewCount,
    );
  }

  /// Recomputes and stores FSRS memory data for cards belonging to [deckIds].
  ///
  /// Selected IDs must refer to stored normal decks. Cards currently assigned
  /// to one of those decks, including cards temporarily in a filtered deck
  /// with an original deck in the selection, are updated as one undoable
  /// collection operation. Review history is projected only when FSRS is
  /// enabled. Scheduling fields and revlogs are left untouched unless
  /// [reschedule] is true; then eligible review cards are rescheduled in the
  /// same operation.
  Future<void> updateFsrsMemoryStateForDecks(
    Set<DeckId> deckIds, {
    DateTime? now,
    bool reschedule = false,
  }) async {
    if (deckIds.isEmpty) return;
    late ({List<Card> cards, List<RevlogEntry> revlogs}) update;
    await runUndoableCollectionOperation(
      label: 'Update FSRS memory state',
      operation: CollectionUndoOperation.custom,
      captureSqlChanges: true,
      prepare: () async {
        update = await _prepareFsrsMemoryStateForDecks(
          deckIds,
          now: now,
          reschedule: reschedule,
        );
        return true;
      },
      apply: () => _applyFsrsMemoryStateUpdate(update),
    );
  }

  Future<({List<Card> cards, List<RevlogEntry> revlogs})>
  _prepareFsrsMemoryStateForDecks(
    Set<DeckId> deckIds, {
    DateTime? now,
    bool reschedule = false,
    Map<DeckId, Deck> deckOverrides = const {},
    Map<DeckConfigId, DeckConfig> configOverrides = const {},
  }) async {
    if (deckIds.isEmpty)
      return (cards: const <Card>[], revlogs: const <RevlogEntry>[]);
    final capturedNow = now ?? DateTime.now();
    final mtimeSecs = Int64(capturedNow.millisecondsSinceEpoch ~/ 1000);
    final selectedDecks = <DeckId, (Deck, DeckConfig?)>{};
    final fsrsEnabled = readCollectionConfig('fsrs') == true;
    final timing = timingTodayForNow(now: capturedNow);
    final updatedRevlogs = <RevlogEntry>[];
    for (final deckId in deckIds) {
      final deck = deckOverrides[deckId] ?? _deckStorage.getDeck(deckId);
      if (deck == null) throw StateError('deck not found: $deckId');
      final configId = deck.configId;
      if (configId == null) throw StateError('normal deck required: $deckId');
      final config =
          configOverrides[configId] ??
          _deckConfigStorage.getDeckConfig(configId);
      if (fsrsEnabled && config == null) {
        throw StateError('missing deck configuration: $configId');
      }
      selectedDecks[deckId] = (deck, config);
    }
    final ids = deckIds.toList(growable: false);
    final placeholders = List.filled(ids.length, '?').join(', ');
    final rows = _database.select(
      'SELECT id FROM cards WHERE did IN ($placeholders) '
      'OR odid IN ($placeholders) ORDER BY id',
      [...ids.map(_toSqlInt64), ...ids.map(_toSqlInt64)],
    );
    final storedCards = <Card>[];
    for (final row in rows) {
      final cardId = Int64(_requiredSigned(row['id'], 64, 'card id'));
      final card = await getCard(cardId);
      if (card != null) storedCards.add(card);
    }
    if (!fsrsEnabled) {
      final cards = storedCards
          .map(
            (card) => _copyCardWithClearedFsrsData(
              card,
              mtimeSecs: mtimeSecs,
              usn: -1,
            ),
          )
          .toList(growable: false);
      return (cards: cards, revlogs: updatedRevlogs);
    }

    final cardsWithHistory = storedCards
        .where((card) => card.ctype != CardType.newCard)
        .map((card) => card.id)
        .toSet();
    final revlogsByCard = <CardId, List<RevlogEntry>>{};
    for (final entry in _revlogStorage.getAllRevlogEntriesInCardOrder()) {
      if (cardsWithHistory.contains(entry.cardId)) {
        (revlogsByCard[entry.cardId] ??= <RevlogEntry>[]).add(entry);
      }
    }
    final cards = <Card>[];
    final rescheduler =
        reschedule && readCollectionConfig('loadBalancerEnabled') == true
        ? await _fsrsReschedulerForTiming(timing, selectedDecks)
        : null;
    final lastRevlogInfo = reschedule
        ? _lastFsrsRescheduleInfo(revlogsByCard.values)
        : const <CardId, _LastFsrsRescheduleInfo>{};
    for (final card in storedCards) {
      // Filtered-deck cards use the selected normal deck recorded in odid.
      final selectedDeckId = deckIds.contains(card.deckId)
          ? card.deckId
          : card.originalDeckId;
      final (deck, config) = selectedDecks[selectedDeckId]!;
      final selectedConfig = config!;
      final memoryState = card.ctype == CardType.newCard
          ? null
          : computeFsrsMemoryState(
              revlogs: revlogsByCard[card.id] ?? const <RevlogEntry>[],
              nextDayAt: TimestampSecs(timing.nextDayAt),
              params: selectedConfig.fsrsParams,
              historicalRetention: selectedConfig.inner.historicalRetention,
              ignoreRevlogsBefore: _fsrsIgnoreRevlogsBefore(
                selectedConfig.inner.ignoreRevlogsBeforeDate,
              ),
            );
      var nextCard = _copyCardWithFsrsData(
        card,
        memoryState: memoryState,
        desiredRetention: deck.effectiveDesiredRetention(selectedConfig.inner),
        decay: fsrsDecayFromParams(selectedConfig.fsrsParams),
        mtimeSecs: mtimeSecs,
        usn: -1,
      );
      final lastReviewInfo = lastRevlogInfo[card.id];
      if (reschedule &&
          memoryState != null &&
          card.ctype == CardType.review &&
          card.queue != CardQueue.suspended &&
          lastReviewInfo?.lastReviewedAt != null) {
        final lastReviewedAt = lastReviewInfo!.lastReviewedAt!;
        final daysElapsed = max(
          (timing.nextDayAt - lastReviewedAt.toInt()) ~/ 86400,
          0,
        );
        final targetInterval = computeFsrsNextInterval(
          stability: memoryState.stability,
          desiredRetention: nextCard.desiredRetention!,
          params: selectedConfig.fsrsParams,
        );
        final maximumInterval = selectedConfig.inner.maximumReviewInterval;
        final targetWholeDays = targetInterval.toInt();
        final previousInterval = lastReviewInfo.previousInterval ?? 0;
        final minimumInterval = targetWholeDays > previousInterval
            ? previousInterval + 1
            : 1;
        final boundedMinimum = minimumInterval.clamp(1, maximumInterval);
        final fuzzSeed = answerFuzzSeedForCardIdAndReps(
          cardId: BigInt.parse(card.id.toString()),
          reps: max(card.reps - 1, 0),
        );
        final newInterval =
            rescheduler?.findInterval(
              interval: targetInterval,
              minimumInterval: boundedMinimum,
              maximumInterval: maximumInterval,
              daysElapsed: daysElapsed,
              deckConfigId: selectedConfig.id,
              fuzzSeed: fuzzSeed,
            ) ??
            _fsrsRescheduleFuzz(
              interval: targetInterval,
              minimumInterval: boundedMinimum,
              maximumInterval: maximumInterval,
              fuzzSeed: fuzzSeed,
            );
        final dueBefore = card.originalDue != 0 ? card.originalDue : card.due;
        final newDue =
            (timing.daysElapsed.toSigned(32) -
                    daysElapsed.toSigned(32) +
                    newInterval.toSigned(32))
                .toSigned(32);
        if (rescheduler != null) {
          rescheduler.updateDueCountPerDay(
            dueBefore: dueBefore,
            dueAfter: newDue,
            deckConfigId: selectedConfig.id,
          );
        }
        nextCard = _copyCardWithFsrsData(
          card,
          memoryState: memoryState,
          desiredRetention: nextCard.desiredRetention!,
          decay: nextCard.decay!,
          mtimeSecs: mtimeSecs,
          usn: -1,
          interval: newInterval,
          due: card.originalDue == 0 ? newDue : card.due,
          originalDue: card.originalDue == 0 ? card.originalDue : newDue,
        );
        updatedRevlogs.add(
          RevlogEntry(
            id: RevlogId(Int64(capturedNow.millisecondsSinceEpoch)),
            cardId: card.id,
            usn: -1,
            buttonChosen: 0,
            interval: newInterval,
            lastInterval: card.interval,
            easeFactor: _fsrsRevlogEaseFactor(memoryState),
            takenMillis: 0,
            reviewKind: RevlogReviewKind.rescheduled,
          ),
        );
      }
      cards.add(nextCard);
    }
    return (cards: cards, revlogs: updatedRevlogs);
  }

  Future<void> _applyFsrsMemoryStateUpdate(
    ({List<Card> cards, List<RevlogEntry> revlogs}) update,
  ) async {
    for (final card in update.cards) {
      _updateCardSync(card);
    }
    for (final revlog in update.revlogs) {
      if (_revlogStorage.addRevlogEntry(revlog, uniquify: true) == null) {
        throw StateError(
          'failed to add rescheduled revlog for ${revlog.cardId}',
        );
      }
    }
  }

  Future<FsrsRescheduler> _fsrsReschedulerForTiming(
    SchedTimingToday timing,
    Map<DeckId, (Deck, DeckConfig?)> selectedDecks,
  ) async {
    final configsByDeck = <DeckId, DeckConfigId>{};
    for (final deck in _deckStorage.getAllDecks()) {
      final configId = deck.configId;
      if (configId != null) configsByDeck[deck.id] = configId;
    }
    final dueCounts = <DeckConfigId, Map<int, int>>{};
    for (final row in _database.select(
      '''
SELECT CASE WHEN odid = 0 THEN did ELSE odid END AS deck_id,
  CASE WHEN odid = 0 THEN due ELSE odue END AS due_day, COUNT(*) AS count
FROM cards
WHERE type = ? AND queue != ?
GROUP BY deck_id, due_day
''',
      [CardType.review.value, CardQueue.suspended.value],
    )) {
      final configId =
          configsByDeck[Int64(_requiredSigned(row['deck_id'], 64, 'deck_id'))];
      if (configId == null) continue;
      final dueDay = _requiredSigned(row['due_day'], 32, 'due_day');
      final count = _requiredSigned(row['count'], 64, 'count');
      final counts = dueCounts.putIfAbsent(configId, () => <int, int>{});
      counts[dueDay] = (counts[dueDay] ?? 0) + count;
    }
    final dueToday = <DeckConfigId, int>{};
    for (final entry in dueCounts.entries) {
      dueToday[entry.key] = entry.value.entries
          .where((entry) => entry.key <= timing.daysElapsed.toSigned(32))
          .fold(0, (sum, entry) => sum + entry.value);
    }
    final reviewedToday = <DeckConfigId, int>{};
    final studiedRows = _database.select(
      '''
SELECT CASE WHEN c.odid = 0 THEN c.did ELSE c.odid END AS deck_id,
  COUNT(DISTINCT r.cid) AS count
FROM revlog AS r JOIN cards AS c ON r.cid = c.id
WHERE r.id > ? AND r.ease > 0 AND (r.type < 3 OR r.factor != 0)
GROUP BY deck_id
''',
      [(timing.nextDayAt - 86400) * 1000],
    );
    for (final row in studiedRows) {
      final configId =
          configsByDeck[Int64(_requiredSigned(row['deck_id'], 64, 'deck_id'))];
      if (configId == null) continue;
      reviewedToday[configId] = _requiredSigned(row['count'], 64, 'count');
    }
    final selectedConfigs = <DeckConfigId, DeckConfig>{
      for (final entry in selectedDecks.entries)
        if (entry.value.$2 != null) entry.value.$2!.id: entry.value.$2!,
    };
    final cache = await buildLoadBalancerCacheFromCollection(
      today: timing.daysElapsed,
      additionalConfigs: selectedConfigs,
    );
    return FsrsRescheduler(
      today: timing.daysElapsed.toSigned(32),
      nextDayAt: TimestampSecs(timing.nextDayAt),
      dueCountPerDayByPreset: dueCounts,
      dueTodayByPreset: dueToday,
      reviewedTodayByPreset: reviewedToday,
      easyDaysPercentagesByPreset: cache.easyDaysByPreset,
    );
  }

  /// Optimizes the FSRS parameters for the preset assigned to [deckId].
  ///
  /// The deck, preset, eligible card IDs, revlogs, timing, and cutoff are read
  /// before training starts. Training is read-only; only a successful result
  /// is committed to the preset and collection optimization timestamp.
  Future<FsrsComputeParametersResult> optimizeFsrsParametersForDeck(
    Int64 deckId, {
    DateTime? now,
    FsrsTrainingAbortCallback? shouldAbort,
    FsrsTrainingProgressCallback? onProgress,
  }) => _optimizeFsrsParametersForDeck(
    deckId,
    now: now,
    shouldAbort: shouldAbort,
    onProgress: onProgress,
  );

  /// Saves the current Deck Options values and optimizes every preset in one
  /// undoable transaction. The selected deck ID remains an exact Int64.
  Future<FsrsComputeParametersResult>
  saveDeckOptionsAndOptimizeFsrsParametersForDeck(
    Int64 deckId, {
    required int newPerDay,
    required int reviewsPerDay,
    required int questionActionCode,
    required int answerActionCode,
    required double secondsToShowQuestion,
    required double secondsToShowAnswer,
    required bool waitForAudio,
    bool updateDeckDailyLimitOverrides = false,
    int? deckDailyLimitOverridesDay,
    int? deckNewLimit,
    int? deckReviewLimit,
    int? todayNewLimit,
    int? todayReviewLimit,
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    double? desiredRetention,
    double? historicalRetention,
    bool updateDeckDesiredRetention = false,
    double? deckDesiredRetention,
    bool fsrsReschedule = false,
    bool? fsrsEnabled,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    int? capAnswerTimeToSecs,
    bool? showTimer,
    bool? stopTimerOnAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    protoConfig.DeckConfig_Config_LeechAction? leechAction,
    bool? newCardsIgnoreReviewLimit,
    bool? applyAllParentLimits,
    String? cardStateCustomizer,
    DateTime? now,
    FsrsTrainingAbortCallback? shouldAbort,
    FsrsTrainingProgressCallback? onProgress,
  }) {
    return _optimizeFsrsParametersForDeck(
      deckId,
      now: now,
      shouldAbort: shouldAbort,
      onProgress: onProgress,
      options: _DeckOptionsOptimizationDraft(
        newPerDay: newPerDay,
        reviewsPerDay: reviewsPerDay,
        questionActionCode: questionActionCode,
        answerActionCode: answerActionCode,
        secondsToShowQuestion: secondsToShowQuestion,
        secondsToShowAnswer: secondsToShowAnswer,
        waitForAudio: waitForAudio,
        updateDeckDailyLimitOverrides: updateDeckDailyLimitOverrides,
        deckDailyLimitOverridesDay: deckDailyLimitOverridesDay,
        deckNewLimit: deckNewLimit,
        deckReviewLimit: deckReviewLimit,
        todayNewLimit: todayNewLimit,
        todayReviewLimit: todayReviewLimit,
        fsrsParameters: fsrsParameters,
        fsrsParamSearch: fsrsParamSearch,
        ignoreRevlogsBeforeDate: ignoreRevlogsBeforeDate,
        desiredRetention: desiredRetention,
        historicalRetention: historicalRetention,
        updateDeckDesiredRetention: updateDeckDesiredRetention,
        deckDesiredRetention: deckDesiredRetention,
        fsrsReschedule: fsrsReschedule,
        fsrsEnabled: fsrsEnabled,
        easyDaysPercentages: easyDaysPercentages,
        learnSteps: learnSteps,
        newCardInsertOrder: newCardInsertOrder,
        newCardGatherPriority: newCardGatherPriority,
        newCardSortOrder: newCardSortOrder,
        newMix: newMix,
        interdayLearningMix: interdayLearningMix,
        reviewOrder: reviewOrder,
        graduatingIntervalGood: graduatingIntervalGood,
        graduatingIntervalEasy: graduatingIntervalEasy,
        maximumReviewInterval: maximumReviewInterval,
        initialEase: initialEase,
        easyMultiplier: easyMultiplier,
        intervalMultiplier: intervalMultiplier,
        hardMultiplier: hardMultiplier,
        lapseMultiplier: lapseMultiplier,
        buryNew: buryNew,
        buryReviews: buryReviews,
        buryInterdayLearning: buryInterdayLearning,
        disableAutoplay: disableAutoplay,
        skipQuestionWhenReplayingAnswer: skipQuestionWhenReplayingAnswer,
        capAnswerTimeToSecs: capAnswerTimeToSecs,
        showTimer: showTimer,
        stopTimerOnAnswer: stopTimerOnAnswer,
        relearnSteps: relearnSteps,
        minimumLapseInterval: minimumLapseInterval,
        leechThreshold: leechThreshold,
        leechAction: leechAction,
        newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
        applyAllParentLimits: applyAllParentLimits,
        cardStateCustomizer: cardStateCustomizer,
      ),
    );
  }

  Future<FsrsComputeParametersResult> _optimizeFsrsParametersForDeck(
    Int64 deckId, {
    required DateTime? now,
    required FsrsTrainingAbortCallback? shouldAbort,
    required FsrsTrainingProgressCallback? onProgress,
    _DeckOptionsOptimizationDraft? options,
  }) async {
    void throwIfInterrupted() {
      if (shouldAbort?.call() ?? false) {
        throw const FsrsTrainingInterrupted();
      }
    }

    late FsrsComputeParametersResult result;
    late List<DeckConfig> updatedConfigs;
    late List<Card> updatedMemoryCards;
    late List<RevlogEntry> updatedRescheduleRevlogs;
    late SchedTimingToday timing;
    late DateTime capturedNow;
    Deck? editedDeck;
    Int64? selectedConfigId;
    var selectedDeckRetentionChanged = false;
    var selectedOptionsChanged = false;
    var cardStateCustomizerChanged = false;
    var newCardsIgnoreReviewLimitChanged = false;
    var applyAllParentLimitsChanged = false;
    var selectedEasyDaysChanged = false;
    var fsrsEnabled = false;
    Object? beforeFsrsEnabled;
    var fsrsEnabledChanged = false;
    await runUndoableCollectionOperation(
      label: 'Optimize FSRS parameters',
      operation: CollectionUndoOperation.custom,
      captureSqlChanges: true,
      prepare: () async {
        final deck = _deckStorage.getDeck(deckId);
        if (deck == null) throw StateError('deck not found: $deckId');
        final configId = deck.configId;
        if (configId == null) {
          throw StateError('normal deck required: $deckId');
        }
        final storedSelected = _deckConfigStorage.getDeckConfig(configId);
        if (storedSelected == null) {
          throw StateError('missing deck configuration: $configId');
        }
        capturedNow = now ?? DateTime.now();
        beforeFsrsEnabled = readCollectionConfig('fsrs');
        fsrsEnabled = options?.fsrsEnabled ?? (beforeFsrsEnabled == true);
        fsrsEnabledChanged =
            options?.fsrsEnabled != null &&
            options!.fsrsEnabled != (beforeFsrsEnabled == true);
        timing = timingTodayForNow(now: capturedNow);
        var selected = storedSelected;
        selectedConfigId = configId;
        if (options?.cardStateCustomizer case final customizer?) {
          cardStateCustomizerChanged = customizer != readCardStateCustomizer();
        }
        if (options?.newCardsIgnoreReviewLimit case final value?) {
          newCardsIgnoreReviewLimitChanged =
              value !=
              (readCollectionConfig('newCardsIgnoreReviewLimit') == true);
        }
        if (options?.applyAllParentLimits case final value?) {
          applyAllParentLimitsChanged =
              value != (readCollectionConfig('applyAllParentLimits') == true);
        }
        if (options != null) {
          _validateDailyLimit('newPerDay', options.newPerDay);
          _validateDailyLimit('reviewsPerDay', options.reviewsPerDay);
          if (options.updateDeckDailyLimitOverrides) {
            for (final (name, value) in [
              ('deckNewLimit', options.deckNewLimit),
              ('deckReviewLimit', options.deckReviewLimit),
              ('todayNewLimit', options.todayNewLimit),
              ('todayReviewLimit', options.todayReviewLimit),
            ]) {
              if (value != null) _validateDailyLimit(name, value);
            }
          }
          if (options.capAnswerTimeToSecs != null &&
              (options.capAnswerTimeToSecs! < 1 ||
                  options.capAnswerTimeToSecs! > 7200)) {
            throw ArgumentError.value(
              options.capAnswerTimeToSecs,
              'capAnswerTimeToSecs',
            );
          }
          final questionSeconds = _toDeckConfigFloat(
            options.secondsToShowQuestion,
          );
          final answerSeconds = _toDeckConfigFloat(options.secondsToShowAnswer);
          if (!questionSeconds.isFinite || questionSeconds < 0) {
            throw ArgumentError.value(
              options.secondsToShowQuestion,
              'secondsToShowQuestion',
            );
          }
          if (!answerSeconds.isFinite || answerSeconds < 0) {
            throw ArgumentError.value(
              options.secondsToShowAnswer,
              'secondsToShowAnswer',
            );
          }
          final questionAction =
              protoConfig.DeckConfig_Config_QuestionAction.valueOf(
                options.questionActionCode,
              );
          final answerAction = protoConfig
              .DeckConfig_Config_AnswerAction.valueOf(options.answerActionCode);
          if (questionAction == null || answerAction == null) {
            throw ArgumentError('unsupported Auto Advance action');
          }
          final storedParameters = options.fsrsParameters
              ?.map<double>(_fsrsFloat32)
              .toList(growable: false);
          if (storedParameters != null &&
              (!_validFsrsParameterCounts.contains(storedParameters.length) ||
                  storedParameters.any((parameter) => !parameter.isFinite))) {
            throw ArgumentError.value(options.fsrsParameters, 'fsrsParameters');
          }
          final storedEasyDays = options.easyDaysPercentages
              ?.map(_toDeckConfigFloat)
              .toList(growable: false);
          final storedLearnSteps = options.learnSteps?.toList(growable: false);
          final storedRelearnSteps = options.relearnSteps?.toList(
            growable: false,
          );
          final storedGraduatingGood = options.graduatingIntervalGood;
          final storedMaximum = options.maximumReviewInterval;
          final storedInitialEase = options.initialEase == null
              ? null
              : _toDeckConfigFloat(options.initialEase!);
          final storedEasyMultiplier = options.easyMultiplier == null
              ? null
              : _toDeckConfigFloat(options.easyMultiplier!);
          final storedIntervalMultiplier = options.intervalMultiplier == null
              ? null
              : _toDeckConfigFloat(options.intervalMultiplier!);
          final storedHardMultiplier = options.hardMultiplier == null
              ? null
              : _toDeckConfigFloat(options.hardMultiplier!);
          final storedLapseMultiplier = options.lapseMultiplier == null
              ? null
              : _toDeckConfigFloat(options.lapseMultiplier!);
          if (storedMaximum != null &&
              (storedMaximum < 1 || storedMaximum > 36500))
            throw ArgumentError.value(storedMaximum, 'maximumReviewInterval');
          if (storedInitialEase != null &&
                  (!options.initialEase!.isFinite ||
                      !storedInitialEase.isFinite ||
                      options.initialEase! < 1.31 ||
                      options.initialEase! > 5) ||
              storedEasyMultiplier != null &&
                  (!options.easyMultiplier!.isFinite ||
                      !storedEasyMultiplier.isFinite ||
                      options.easyMultiplier! < 1 ||
                      options.easyMultiplier! > 5) ||
              storedIntervalMultiplier != null &&
                  (!options.intervalMultiplier!.isFinite ||
                      !storedIntervalMultiplier.isFinite ||
                      options.intervalMultiplier! < 0.5 ||
                      options.intervalMultiplier! > 2) ||
              storedHardMultiplier != null &&
                  (!options.hardMultiplier!.isFinite ||
                      !storedHardMultiplier.isFinite ||
                      options.hardMultiplier! < 0.5 ||
                      options.hardMultiplier! > 1.3) ||
              storedLapseMultiplier != null &&
                  (!options.lapseMultiplier!.isFinite ||
                      !storedLapseMultiplier.isFinite ||
                      options.lapseMultiplier! < 0 ||
                      options.lapseMultiplier! > 1))
            throw ArgumentError(
              'SM-2 modifiers are outside their valid ranges',
            );
          final storedGraduatingEasy = options.graduatingIntervalEasy;
          if ((storedGraduatingGood != null &&
                  (storedGraduatingGood < 0 || storedGraduatingGood > 9999)) ||
              (storedGraduatingEasy != null &&
                  (storedGraduatingEasy < 0 || storedGraduatingEasy > 9999))) {
            throw ArgumentError(
              'graduating intervals must be between 0 and 9999',
            );
          }
          if (storedLearnSteps != null &&
              storedLearnSteps.any((step) => !step.isFinite || step < 0)) {
            throw ArgumentError.value(options.learnSteps, 'learnSteps');
          }
          if (storedRelearnSteps != null &&
              storedRelearnSteps.any((step) => !step.isFinite || step < 0)) {
            throw ArgumentError.value(options.relearnSteps, 'relearnSteps');
          }
          if ((options.minimumLapseInterval != null &&
                  (options.minimumLapseInterval! < 1 ||
                      options.minimumLapseInterval! > 9999)) ||
              (options.leechThreshold != null &&
                  (options.leechThreshold! < 1 ||
                      options.leechThreshold! > 9999))) {
            throw ArgumentError(
              'lapse intervals and leech thresholds must be between 1 and 9999',
            );
          }
          if (options.leechAction != null &&
              !protoConfig.DeckConfig_Config_LeechAction.values.contains(
                options.leechAction,
              )) {
            throw ArgumentError.value(options.leechAction, 'leechAction');
          }
          final storedInsertOrder = options.newCardInsertOrder == null
              ? null
              : protoConfig.DeckConfig_Config_NewCardInsertOrder.valueOf(
                  options.newCardInsertOrder!,
                );
          if (options.newCardInsertOrder != null && storedInsertOrder == null) {
            throw ArgumentError.value(
              options.newCardInsertOrder,
              'newCardInsertOrder',
            );
          }
          final storedGatherPriority = options.newCardGatherPriority == null
              ? null
              : protoConfig.DeckConfig_Config_NewCardGatherPriority.valueOf(
                  options.newCardGatherPriority!,
                );
          final storedSortOrder = options.newCardSortOrder == null
              ? null
              : protoConfig.DeckConfig_Config_NewCardSortOrder.valueOf(
                  options.newCardSortOrder!,
                );
          final storedNewMix = options.newMix == null
              ? null
              : protoConfig.DeckConfig_Config_ReviewMix.valueOf(
                  options.newMix!,
                );
          final storedInterdayLearningMix = options.interdayLearningMix == null
              ? null
              : protoConfig.DeckConfig_Config_ReviewMix.valueOf(
                  options.interdayLearningMix!,
                );
          final storedReviewOrder = options.reviewOrder == null
              ? null
              : protoConfig.DeckConfig_Config_ReviewCardOrder.valueOf(
                  options.reviewOrder!,
                );
          if (options.newCardGatherPriority != null &&
                  storedGatherPriority == null ||
              options.newCardSortOrder != null && storedSortOrder == null ||
              options.newMix != null && storedNewMix == null ||
              options.interdayLearningMix != null &&
                  storedInterdayLearningMix == null ||
              options.reviewOrder != null && storedReviewOrder == null) {
            throw ArgumentError('unsupported display-order enum value');
          }
          if (storedEasyDays != null &&
              (storedEasyDays.length != 7 ||
                  storedEasyDays.any(
                    (value) => !value.isFinite || value < 0 || value > 1,
                  ))) {
            throw ArgumentError.value(
              options.easyDaysPercentages,
              'easyDaysPercentages',
            );
          }
          final storedRetention = options.desiredRetention == null
              ? null
              : _toDeckConfigFloat(options.desiredRetention!);
          final storedHistoricalRetention = options.historicalRetention == null
              ? null
              : _toDeckConfigFloat(options.historicalRetention!);
          if (storedHistoricalRetention != null &&
              (!options.historicalRetention!.isFinite ||
                  options.historicalRetention! < 0.5 ||
                  options.historicalRetention! > 1.0 ||
                  !storedHistoricalRetention.isFinite)) {
            throw ArgumentError.value(
              options.historicalRetention,
              'historicalRetention',
            );
          }
          if (storedRetention != null &&
              (!options.desiredRetention!.isFinite ||
                  options.desiredRetention! < 0.7 ||
                  options.desiredRetention! > 0.99 ||
                  !storedRetention.isFinite)) {
            throw ArgumentError.value(
              options.desiredRetention,
              'desiredRetention',
            );
          }
          final storedDeckRetention = options.deckDesiredRetention == null
              ? null
              : _toDeckConfigFloat(options.deckDesiredRetention!);
          if (options.updateDeckDesiredRetention &&
              options.deckDesiredRetention != null &&
              (!options.deckDesiredRetention!.isFinite ||
                  options.deckDesiredRetention! < 0.7 ||
                  options.deckDesiredRetention! > 0.99 ||
                  !storedDeckRetention!.isFinite)) {
            throw ArgumentError.value(
              options.deckDesiredRetention,
              'deckDesiredRetention',
            );
          }
          final current = storedSelected.inner;
          final defaults = DeckConfig.defaults().inner;
          final currentEasyDays = current.easyDaysPercentages.length == 7
              ? current.easyDaysPercentages
              : defaults.easyDaysPercentages;
          selectedEasyDaysChanged =
              storedEasyDays != null &&
              !_sameDoubleList(currentEasyDays, storedEasyDays);
          final easyDaysConfigChanged =
              storedEasyDays != null &&
              !_sameDoubleList(current.easyDaysPercentages, storedEasyDays);
          final learnStepsChanged =
              storedLearnSteps != null &&
              !_sameDoubleList(current.learnSteps, storedLearnSteps);
          final relearnStepsChanged =
              storedRelearnSteps != null &&
              !_sameDoubleList(current.relearnSteps, storedRelearnSteps);
          final insertOrderChanged =
              storedInsertOrder != null &&
              (current.newCardInsertOrder != storedInsertOrder ||
                  current.unknownFields.getField(20)?.varints.isNotEmpty ==
                      true);
          final displayOrderChanged =
              storedGatherPriority != null &&
                  (current.newCardGatherPriority != storedGatherPriority ||
                      current.unknownFields.getField(34)?.varints.isNotEmpty ==
                          true) ||
              storedSortOrder != null &&
                  (current.newCardSortOrder != storedSortOrder ||
                      current.unknownFields.getField(32)?.varints.isNotEmpty ==
                          true) ||
              storedNewMix != null &&
                  (current.newMix != storedNewMix ||
                      current.unknownFields.getField(30)?.varints.isNotEmpty ==
                          true) ||
              storedInterdayLearningMix != null &&
                  (current.interdayLearningMix != storedInterdayLearningMix ||
                      current.unknownFields.getField(31)?.varints.isNotEmpty ==
                          true) ||
              storedReviewOrder != null &&
                  (current.reviewOrder != storedReviewOrder ||
                      current.unknownFields.getField(33)?.varints.isNotEmpty ==
                          true);
          final graduatingIntervalChanged =
              !fsrsEnabled &&
              ((storedGraduatingGood != null &&
                      (current.hasGraduatingIntervalGood()
                              ? current.graduatingIntervalGood
                              : defaults.graduatingIntervalGood) !=
                          storedGraduatingGood) ||
                  (storedGraduatingEasy != null &&
                      (current.hasGraduatingIntervalEasy()
                              ? current.graduatingIntervalEasy
                              : defaults.graduatingIntervalEasy) !=
                          storedGraduatingEasy));
          final advancedOptionsChanged =
              (storedMaximum != null &&
                  current.maximumReviewInterval != storedMaximum) ||
              (!fsrsEnabled &&
                  ((storedInitialEase != null &&
                          (current.hasInitialEase()
                                  ? current.initialEase
                                  : defaults.initialEase) !=
                              storedInitialEase) ||
                      (storedEasyMultiplier != null &&
                          (current.hasEasyMultiplier()
                                  ? current.easyMultiplier
                                  : defaults.easyMultiplier) !=
                              storedEasyMultiplier) ||
                      (storedIntervalMultiplier != null &&
                          (current.hasIntervalMultiplier()
                                  ? current.intervalMultiplier
                                  : defaults.intervalMultiplier) !=
                              storedIntervalMultiplier) ||
                      (storedHardMultiplier != null &&
                          (current.hasHardMultiplier()
                                  ? current.hardMultiplier
                                  : defaults.hardMultiplier) !=
                              storedHardMultiplier) ||
                      (storedLapseMultiplier != null &&
                          (current.hasLapseMultiplier()
                                  ? current.lapseMultiplier
                                  : defaults.lapseMultiplier) !=
                              storedLapseMultiplier)));
          final buryOptionsChanged =
              (options.buryNew != null &&
                  (current.hasBuryNew() ? current.buryNew : defaults.buryNew) !=
                      options.buryNew) ||
              (options.buryReviews != null &&
                  (current.hasBuryReviews()
                          ? current.buryReviews
                          : defaults.buryReviews) !=
                      options.buryReviews) ||
              (options.buryInterdayLearning != null &&
                  (current.hasBuryInterdayLearning()
                          ? current.buryInterdayLearning
                          : defaults.buryInterdayLearning) !=
                      options.buryInterdayLearning);
          final audioOptionsChanged =
              (options.disableAutoplay != null &&
                  (current.hasDisableAutoplay()
                          ? current.disableAutoplay
                          : defaults.disableAutoplay) !=
                      options.disableAutoplay) ||
              (options.skipQuestionWhenReplayingAnswer != null &&
                  (current.hasSkipQuestionWhenReplayingAnswer()
                          ? current.skipQuestionWhenReplayingAnswer
                          : defaults.skipQuestionWhenReplayingAnswer) !=
                      options.skipQuestionWhenReplayingAnswer);
          final timerOptionsChanged =
              (options.capAnswerTimeToSecs != null &&
                  current.capAnswerTimeToSecs != options.capAnswerTimeToSecs) ||
              (options.showTimer != null &&
                  current.showTimer != options.showTimer) ||
              (options.stopTimerOnAnswer != null &&
                  current.stopTimerOnAnswer != options.stopTimerOnAnswer);
          final lapseOptionsChanged =
              relearnStepsChanged ||
              (options.minimumLapseInterval != null &&
                  current.minimumLapseInterval !=
                      options.minimumLapseInterval) ||
              (options.leechThreshold != null &&
                  (current.hasLeechThreshold()
                          ? current.leechThreshold
                          : defaults.leechThreshold) !=
                      options.leechThreshold) ||
              (options.leechAction != null &&
                  (current.hasLeechAction()
                          ? current.leechAction
                          : defaults.leechAction) !=
                      options.leechAction);
          final currentQuestion = current.hasQuestionAction()
              ? current.questionAction
              : defaults.questionAction;
          final currentAnswer = current.hasAnswerAction()
              ? current.answerAction
              : defaults.answerAction;
          final currentQuestionSeconds = current.hasSecondsToShowQuestion()
              ? current.secondsToShowQuestion
              : defaults.secondsToShowQuestion;
          final currentAnswerSeconds = current.hasSecondsToShowAnswer()
              ? current.secondsToShowAnswer
              : defaults.secondsToShowAnswer;
          final currentWaitForAudio = current.hasWaitForAudio()
              ? current.waitForAudio
              : defaults.waitForAudio;
          selectedOptionsChanged =
              current.newPerDay != options.newPerDay ||
              current.reviewsPerDay != options.reviewsPerDay ||
              currentQuestion != questionAction ||
              currentAnswer != answerAction ||
              currentQuestionSeconds != questionSeconds ||
              currentAnswerSeconds != answerSeconds ||
              currentWaitForAudio != options.waitForAudio ||
              easyDaysConfigChanged ||
              learnStepsChanged ||
              insertOrderChanged ||
              displayOrderChanged ||
              graduatingIntervalChanged ||
              advancedOptionsChanged ||
              buryOptionsChanged ||
              audioOptionsChanged ||
              timerOptionsChanged ||
              lapseOptionsChanged ||
              (storedRetention != null &&
                  current.desiredRetention != storedRetention) ||
              (storedHistoricalRetention != null &&
                  current.historicalRetention != storedHistoricalRetention) ||
              (options.fsrsParamSearch != null &&
                  current.paramSearch != options.fsrsParamSearch) ||
              (options.ignoreRevlogsBeforeDate != null &&
                  current.ignoreRevlogsBeforeDate !=
                      options.ignoreRevlogsBeforeDate) ||
              (storedParameters != null &&
                  (!_sameFsrsParameters(
                        current.fsrsParams6,
                        storedParameters,
                      ) ||
                      (storedParameters.isEmpty &&
                          (current.fsrsParams5.isNotEmpty ||
                              current.fsrsParams4.isNotEmpty))));
          final updatedInner = current.deepCopy()
            ..newPerDay = options.newPerDay
            ..reviewsPerDay = options.reviewsPerDay;
          if (storedEasyDays != null) {
            updatedInner.easyDaysPercentages
              ..clear()
              ..addAll(storedEasyDays);
          }
          if (storedLearnSteps != null) {
            updatedInner.learnSteps
              ..clear()
              ..addAll(storedLearnSteps);
          }
          if (storedRelearnSteps != null) {
            updatedInner.relearnSteps
              ..clear()
              ..addAll(storedRelearnSteps);
          }
          if (options.minimumLapseInterval != null) {
            updatedInner.minimumLapseInterval = options.minimumLapseInterval!;
          }
          if (options.leechThreshold != null) {
            updatedInner.leechThreshold = options.leechThreshold!;
          }
          if (options.leechAction != null) {
            updatedInner.leechAction = options.leechAction!;
          }
          if (storedInsertOrder != null) {
            updatedInner.unknownFields.clearField(20);
            updatedInner.newCardInsertOrder = storedInsertOrder;
          }
          if (storedGatherPriority != null) {
            updatedInner.unknownFields.clearField(34);
            updatedInner.newCardGatherPriority = storedGatherPriority;
          }
          if (storedSortOrder != null) {
            updatedInner.unknownFields.clearField(32);
            updatedInner.newCardSortOrder = storedSortOrder;
          }
          if (storedNewMix != null) {
            updatedInner.unknownFields.clearField(30);
            updatedInner.newMix = storedNewMix;
          }
          if (storedInterdayLearningMix != null) {
            updatedInner.unknownFields.clearField(31);
            updatedInner.interdayLearningMix = storedInterdayLearningMix;
          }
          if (storedReviewOrder != null) {
            updatedInner.unknownFields.clearField(33);
            updatedInner.reviewOrder = storedReviewOrder;
          }
          if (!fsrsEnabled && storedGraduatingGood != null) {
            updatedInner.graduatingIntervalGood = storedGraduatingGood;
          }
          if (!fsrsEnabled && storedGraduatingEasy != null) {
            updatedInner.graduatingIntervalEasy = storedGraduatingEasy;
          }
          if (storedMaximum != null)
            updatedInner.maximumReviewInterval = storedMaximum;
          if (!fsrsEnabled && storedInitialEase != null)
            updatedInner.initialEase = storedInitialEase;
          if (!fsrsEnabled && storedEasyMultiplier != null)
            updatedInner.easyMultiplier = storedEasyMultiplier;
          if (!fsrsEnabled && storedIntervalMultiplier != null)
            updatedInner.intervalMultiplier = storedIntervalMultiplier;
          if (!fsrsEnabled && storedHardMultiplier != null)
            updatedInner.hardMultiplier = storedHardMultiplier;
          if (!fsrsEnabled && storedLapseMultiplier != null)
            updatedInner.lapseMultiplier = storedLapseMultiplier;
          if (options.buryNew != null) {
            updatedInner.buryNew = options.buryNew!;
          }
          if (options.buryReviews != null) {
            updatedInner.buryReviews = options.buryReviews!;
          }
          if (options.buryInterdayLearning != null) {
            updatedInner.buryInterdayLearning = options.buryInterdayLearning!;
          }
          if (options.disableAutoplay != null) {
            updatedInner.disableAutoplay = options.disableAutoplay!;
          }
          if (options.skipQuestionWhenReplayingAnswer != null) {
            updatedInner.skipQuestionWhenReplayingAnswer =
                options.skipQuestionWhenReplayingAnswer!;
          }
          if (options.capAnswerTimeToSecs != null) {
            updatedInner.capAnswerTimeToSecs = options.capAnswerTimeToSecs!;
          }
          if (options.showTimer != null) {
            updatedInner.showTimer = options.showTimer!;
          }
          if (options.stopTimerOnAnswer != null) {
            updatedInner.stopTimerOnAnswer = options.stopTimerOnAnswer!;
          }
          if (storedParameters != null) {
            updatedInner
              ..fsrsParams6.clear()
              ..fsrsParams6.addAll(storedParameters);
            if (storedParameters.isEmpty) {
              updatedInner
                ..fsrsParams5.clear()
                ..fsrsParams4.clear();
            }
          }
          if (storedRetention != null) {
            updatedInner.desiredRetention = storedRetention;
          }
          if (storedHistoricalRetention != null) {
            updatedInner.historicalRetention = storedHistoricalRetention;
          }
          if (options.fsrsParamSearch != null) {
            updatedInner.paramSearch = options.fsrsParamSearch!;
          }
          if (options.ignoreRevlogsBeforeDate != null) {
            updatedInner.ignoreRevlogsBeforeDate =
                options.ignoreRevlogsBeforeDate!;
          }
          if (current.hasQuestionAction() ||
              questionAction != defaults.questionAction) {
            updatedInner.questionAction = questionAction;
          }
          if (current.hasAnswerAction() ||
              answerAction != defaults.answerAction) {
            updatedInner.answerAction = answerAction;
          }
          if (current.hasSecondsToShowQuestion() ||
              questionSeconds != defaults.secondsToShowQuestion) {
            updatedInner.secondsToShowQuestion = questionSeconds;
          }
          if (current.hasSecondsToShowAnswer() ||
              answerSeconds != defaults.secondsToShowAnswer) {
            updatedInner.secondsToShowAnswer = answerSeconds;
          }
          if (current.hasWaitForAudio() ||
              options.waitForAudio != defaults.waitForAudio) {
            updatedInner.waitForAudio = options.waitForAudio;
          }
          selected = DeckConfig(
            id: storedSelected.id,
            name: storedSelected.name,
            mtimeSecs: Int64(capturedNow.millisecondsSinceEpoch ~/ 1000),
            usn: -1,
            inner: updatedInner,
          );
          final normal = (deck.kind as NormalDeckKind).value;
          final today = timing.daysElapsed.toInt();
          final todayOverridesAreCurrent =
              options.deckDailyLimitOverridesDay == null ||
              options.deckDailyLimitOverridesDay == today;
          final todayNewLimit = todayOverridesAreCurrent
              ? options.todayNewLimit
              : null;
          final todayReviewLimit = todayOverridesAreCurrent
              ? options.todayReviewLimit
              : null;
          if (options.updateDeckDesiredRetention) {
            selectedDeckRetentionChanged = storedDeckRetention == null
                ? normal.hasDesiredRetention()
                : !normal.hasDesiredRetention() ||
                      normal.desiredRetention != storedDeckRetention;
          }
          final selectedDeckDailyLimitsChanged =
              options.updateDeckDailyLimitOverrides &&
              _deckDailyLimitOverridesDiffer(
                normal,
                newLimit: options.deckNewLimit,
                reviewLimit: options.deckReviewLimit,
                newLimitToday: todayNewLimit,
                reviewLimitToday: todayReviewLimit,
                today: today,
              );
          if (selectedDeckRetentionChanged || selectedDeckDailyLimitsChanged) {
            final updatedNormal = normal.deepCopy();
            if (selectedDeckRetentionChanged) {
              if (storedDeckRetention == null) {
                updatedNormal.clearDesiredRetention();
              } else {
                updatedNormal.desiredRetention = storedDeckRetention;
              }
            }
            if (selectedDeckDailyLimitsChanged) {
              if (options.deckNewLimit == null) {
                updatedNormal.clearNewLimit();
              } else {
                updatedNormal.newLimit = options.deckNewLimit!;
              }
              if (options.deckReviewLimit == null) {
                updatedNormal.clearReviewLimit();
              } else {
                updatedNormal.reviewLimit = options.deckReviewLimit!;
              }
              if (todayNewLimit == null) {
                updatedNormal.clearNewLimitToday();
              } else {
                updatedNormal.newLimitToday = protoDeck.Deck_Normal_DayLimit(
                  limit: todayNewLimit,
                  today: today,
                );
              }
              if (todayReviewLimit == null) {
                updatedNormal.clearReviewLimitToday();
              } else {
                updatedNormal.reviewLimitToday = protoDeck.Deck_Normal_DayLimit(
                  limit: todayReviewLimit,
                  today: today,
                );
              }
            }
            editedDeck = Deck(
              id: deck.id,
              name: deck.name,
              mtimeSecs: Int64(capturedNow.millisecondsSinceEpoch ~/ 1000),
              usn: -1,
              common: deck.common,
              kind: NormalDeckKind(updatedNormal),
            );
          }
        }
        final configs = _deckConfigStorage
            .allDeckConfigs()
            .map((config) => config.id == configId ? selected : config)
            .toList();
        final selectedIndex = configs.indexWhere((item) => item.id == configId);
        if (selectedIndex < 0) {
          throw StateError('missing deck configuration: $configId');
        }
        final selectedConfig = configs.removeAt(selectedIndex);
        configs.sort((left, right) {
          final nameOrder = left.name.compareTo(right.name);
          return nameOrder != 0 ? nameOrder : left.id.compareTo(right.id);
        });
        configs.add(selectedConfig);
        result = FsrsDefaultParametersResult(
          parameters: selectedConfig.fsrsParams,
          progress: FsrsTrainingProgress(splits: [], finished: true),
        );
        final revlogsByCard = <Int64, List<RevlogEntry>>{};
        for (final entry in _revlogStorage.getAllRevlogEntriesInCardOrder()) {
          (revlogsByCard[entry.cardId] ??= <RevlogEntry>[]).add(entry);
        }
        updatedConfigs = <DeckConfig>[];
        final effectiveParamsByConfig = <DeckConfigId, List<double>>{};
        for (var presetIndex = 0; presetIndex < configs.length; presetIndex++) {
          final config = configs[presetIndex];
          final currentPreset = presetIndex + 1;
          final search = config.inner.paramSearch.trim().isEmpty
              ? null
              : config.inner.paramSearch;
          final eligibleCardIds = search == null
              ? _cardsForConfig(config.id)
              : (await _searchCardIds(
                  search,
                  now: capturedNow,
                )).map((id) => Int64.parseInt(id.toString())).toSet();
          final items = computeFsrsTrainingItems(
            revlogsByCard: revlogsByCard.entries
                .where((entry) => eligibleCardIds.contains(entry.key))
                .map((entry) => entry.value)
                .toList(growable: false),
            nextDayAt: TimestampSecs(timing.nextDayAt),
            ignoreRevlogsBefore: _fsrsIgnoreRevlogsBefore(
              config.inner.ignoreRevlogsBeforeDate,
            ),
          );
          FsrsComputeParametersResult computed;
          void publishProgress(FsrsTrainingProgress progress) {
            if (items.items.isEmpty) return;
            onProgress?.call(
              progress.withMetadata(
                reviews: items.reviewCount,
                currentPreset: currentPreset,
                totalPresets: configs.length,
              ),
            );
          }

          try {
            computed = await computeFsrsParametersAsync(
              items.items,
              enableShortTerm: true,
              numRelearningSteps: config.inner.relearnSteps.length,
              onProgress: publishProgress,
              onComplete: publishProgress,
              shouldAbort: shouldAbort,
            );
          } on FsrsTrainingInterrupted {
            rethrow;
          } catch (_) {
            // Core keeps the existing preset parameters and records the
            // optimization attempt when a non-interruption optimizer error
            // occurs.
            computed = FsrsDefaultParametersResult(
              parameters: config.fsrsParams,
              progress: FsrsTrainingProgress(splits: [], finished: true),
            );
          }
          if (items.items.isEmpty) {
            computed = FsrsDefaultParametersResult(
              parameters: config.fsrsParams,
              progress: computed.progress,
            );
          } else if (_shouldRetainCurrentFsrsParameters(
            items.items,
            current: config.fsrsParams,
            optimized: computed.parameters,
            relearningSteps: config.inner.relearnSteps.length,
          )) {
            computed = _withFsrsParameters(computed, config.fsrsParams);
          }
          computed = _withFsrsProgressMetadata(
            computed,
            reviews: items.reviewCount,
            currentPreset: currentPreset,
            totalPresets: configs.length,
          );
          final parametersChanged = !_sameDoubleList(
            config.inner.fsrsParams6,
            computed.parameters,
          );
          final inner = config.inner.deepCopy()
            ..fsrsParams6.clear()
            ..fsrsParams6.addAll(computed.parameters);
          final updated = parametersChanged
              ? DeckConfig(
                  id: config.id,
                  name: config.name,
                  mtimeSecs: Int64(capturedNow.millisecondsSinceEpoch ~/ 1000),
                  usn: -1,
                  inner: inner,
                )
              : config;
          updatedConfigs.add(updated);
          effectiveParamsByConfig[config.id] = computed.parameters;
          if (config.id == configId) result = computed;
        }
        updatedMemoryCards = <Card>[];
        throwIfInterrupted();
        for (final config in configs) {
          final updatedParams = effectiveParamsByConfig[config.id]!;
          final paramsChanged = !_sameDoubleList(
            config.fsrsParams,
            updatedParams,
          );
          final refreshSelectedDeck =
              config.id == configId &&
              options != null &&
              (selectedDeckRetentionChanged ||
                  (selectedEasyDaysChanged &&
                      options.fsrsReschedule &&
                      fsrsEnabled));
          if (!paramsChanged && !refreshSelectedDeck) continue;
          final presetEasyDaysRescheduled =
              config.id == configId &&
              selectedEasyDaysChanged &&
              options?.fsrsReschedule == true &&
              fsrsEnabled;
          final deckIds = paramsChanged || presetEasyDaysRescheduled
              ? _deckStorage
                    .getAllDecks()
                    .where((candidate) => candidate.configId == config.id)
                    .map((candidate) => candidate.id)
                    .toList(growable: false)
              : [deckId];
          if (deckIds.isEmpty) continue;
          final cardIds = _memoryStateCardIds(deckIds);
          for (final cardId in cardIds.where(revlogsByCard.containsKey)) {
            throwIfInterrupted();
            final card = await getCard(cardId);
            throwIfInterrupted();
            if (card == null) continue;
            final revlogs = revlogsByCard[cardId] ?? const <RevlogEntry>[];
            final memoryState = computeFsrsMemoryState(
              revlogs: revlogs,
              nextDayAt: TimestampSecs(timing.nextDayAt),
              params: updatedParams,
              historicalRetention: config.inner.historicalRetention,
              ignoreRevlogsBefore: _fsrsIgnoreRevlogsBefore(
                config.inner.ignoreRevlogsBeforeDate,
              ),
            );
            final homeDeckId = card.originalDeckId == Int64.ZERO
                ? card.deckId
                : card.originalDeckId;
            final homeDeck = homeDeckId == deckId && editedDeck != null
                ? editedDeck
                : _deckStorage.getDeck(homeDeckId);
            final desiredRetention = homeDeck == null
                ? config.inner.desiredRetention
                : homeDeck.effectiveDesiredRetention(config.inner);
            updatedMemoryCards.add(
              _copyCardWithFsrsData(
                card,
                memoryState: memoryState,
                desiredRetention: desiredRetention,
                decay: fsrsDecayFromParams(updatedParams),
                mtimeSecs: Int64(capturedNow.millisecondsSinceEpoch ~/ 1000),
                usn: -1,
              ),
            );
          }
        }
        updatedRescheduleRevlogs = <RevlogEntry>[];
        if (options?.fsrsReschedule == true) {
          final selectedUpdatedConfig = updatedConfigs.firstWhere(
            (config) => config.id == configId,
          );
          final selectedParametersChanged = !_sameDoubleList(
            storedSelected.fsrsParams,
            selectedUpdatedConfig.fsrsParams,
          );
          final selectedPresetRetentionChanged =
              storedSelected.inner.desiredRetention !=
              selectedUpdatedConfig.inner.desiredRetention;
          if (selectedParametersChanged ||
              selectedPresetRetentionChanged ||
              selectedDeckRetentionChanged ||
              (selectedEasyDaysChanged && fsrsEnabled)) {
            final rescheduleDeckIds =
                selectedParametersChanged ||
                    selectedPresetRetentionChanged ||
                    (selectedEasyDaysChanged && fsrsEnabled)
                ? _deckStorage
                      .getAllDecks()
                      .where((candidate) => candidate.configId == configId)
                      .map((candidate) => candidate.id)
                      .toSet()
                : <DeckId>{deckId};
            final rescheduled = await _prepareFsrsMemoryStateForDecks(
              rescheduleDeckIds,
              now: capturedNow,
              reschedule: true,
              deckOverrides: editedDeck == null
                  ? const {}
                  : {deckId: editedDeck!},
              configOverrides: {configId: selectedUpdatedConfig},
            );
            final rescheduledCardIds = rescheduled.cards
                .map((card) => card.id)
                .toSet();
            updatedMemoryCards.removeWhere(
              (card) => rescheduledCardIds.contains(card.id),
            );
            updatedMemoryCards.addAll(rescheduled.cards);
            updatedRescheduleRevlogs = rescheduled.revlogs;
          }
        }
        throwIfInterrupted();
        return true;
      },
      apply: () async {
        for (final config in updatedConfigs) {
          throwIfInterrupted();
          if (options != null &&
              config.id == selectedConfigId &&
              selectedOptionsChanged) {
            // The complete selected configuration, including ordinary Deck
            // Options fields, shares the optimizer's SQLite transaction.
            _deckConfigStorage.updateDeckConfig(config);
          } else if (!_sameDoubleList(
            config.inner.fsrsParams6,
            _deckConfigStorage.getDeckConfig(config.id)!.inner.fsrsParams6,
          )) {
            _deckConfigStorage.updateDeckConfig(config);
          }
        }
        if (editedDeck != null) _deckStorage.updateDeck(editedDeck!);
        for (final card in updatedMemoryCards) {
          throwIfInterrupted();
          _updateCardSync(card);
        }
        for (final revlog in updatedRescheduleRevlogs) {
          throwIfInterrupted();
          if (_revlogStorage.addRevlogEntry(revlog, uniquify: true) == null) {
            throw StateError(
              'failed to add rescheduled revlog for ${revlog.cardId}',
            );
          }
        }
        _writeConfigValueSync(
          'lastFsrsOptimize',
          jsonEncode(timing.daysElapsed),
        );
        if (cardStateCustomizerChanged) {
          _writeCardStateCustomizerSync(options!.cardStateCustomizer);
        }
        if (newCardsIgnoreReviewLimitChanged) {
          _writeConfigValueSync(
            'newCardsIgnoreReviewLimit',
            jsonEncode(options!.newCardsIgnoreReviewLimit),
          );
        }
        if (applyAllParentLimitsChanged) {
          _writeConfigValueSync(
            'applyAllParentLimits',
            jsonEncode(options!.applyAllParentLimits),
          );
        }
        if (fsrsEnabledChanged) {
          _writeConfigValueSync('fsrs', jsonEncode(options!.fsrsEnabled));
        }
      },
    );
    return result;
  }

  /// Computes parameters for the preset assigned to [deckId] without writing
  /// configuration, card data, or collection undo history. [shouldAbort] applies
  /// to parameter computation; Core's optional health check is not cancellable.
  Future<FsrsCurrentPresetParametersResult>
  computeCurrentPresetFsrsParametersForDeck(
    Int64 deckId, {
    DateTime? now,
    bool healthCheck = false,
    FsrsTrainingAbortCallback? shouldAbort,
    FsrsTrainingProgressCallback? onProgress,
  }) async {
    final deck = _deckStorage.getDeck(deckId);
    if (deck == null) throw StateError('deck not found: $deckId');
    final configId = deck.configId;
    if (configId == null) throw StateError('normal deck required: $deckId');
    final config = _deckConfigStorage.getDeckConfig(configId);
    if (config == null) {
      throw StateError('missing deck configuration: $configId');
    }

    final capturedNow = now ?? DateTime.now();
    final timing = timingTodayForNow(now: capturedNow);
    final search = config.inner.paramSearch.trim().isEmpty
        ? 'preset:"${_quoteSearchValue(config.name)}" -is:suspended'
        : config.inner.paramSearch;
    final deckIdsByPreset = <String, List<BigInt>>{};
    final decks = _deckStorage.getAllDecks();
    final deckIdsWithChildren = <BigInt, List<BigInt>>{};
    for (final parent in decks) {
      final parentId = BigInt.parse(parent.id.toString());
      deckIdsWithChildren[parentId] = decks
          .where(
            (candidate) =>
                candidate.id == parent.id ||
                candidate.name.startsWith('${parent.name}::'),
          )
          .map((candidate) => BigInt.parse(candidate.id.toString()))
          .toList(growable: false);
    }
    for (final preset in _deckConfigStorage.allDeckConfigs()) {
      deckIdsByPreset[preset.name] = decks
          .where((candidate) => candidate.configId == preset.id)
          .map((candidate) => BigInt.parse(candidate.id.toString()))
          .toList(growable: false);
    }
    final cardIds = (await _searchCardIds(
      search,
      now: capturedNow,
      deckIdsByPreset: deckIdsByPreset,
      deckIdsWithChildren: deckIdsWithChildren,
    )).map((id) => Int64.parseInt(id.toString())).toSet();
    final revlogsByCard = <Int64, List<RevlogEntry>>{};
    for (final entry in _revlogStorage.getAllRevlogEntriesInCardOrder()) {
      if (cardIds.contains(entry.cardId)) {
        (revlogsByCard[entry.cardId] ??= <RevlogEntry>[]).add(entry);
      }
    }
    final trainingItems = computeFsrsTrainingItems(
      revlogsByCard: revlogsByCard.values.toList(growable: false),
      nextDayAt: TimestampSecs(timing.nextDayAt),
      ignoreRevlogsBefore: _fsrsIgnoreRevlogsBefore(
        config.inner.ignoreRevlogsBeforeDate,
      ),
    );
    final items = trainingItems.items;
    if (items.isEmpty) {
      if (shouldAbort?.call() ?? false) {
        throw const FsrsTrainingInterrupted();
      }
      return FsrsCurrentPresetParametersResult(
        parameters: config.fsrsParams,
        fsrsItems: 0,
        healthCheckPassed: null,
        progress: FsrsTrainingProgress(
          splits: const [],
          finished: true,
          reviews: trainingItems.reviewCount,
        ),
      );
    }

    var relearningStepsInDay = 0;
    var accumulatedMinutes = 0.0;
    for (final minutes in config.inner.relearnSteps) {
      accumulatedMinutes += minutes;
      if (accumulatedMinutes >= 1440) break;
      relearningStepsInDay++;
    }
    void publishProgress(FsrsTrainingProgress progress) {
      onProgress?.call(
        progress.withMetadata(reviews: trainingItems.reviewCount),
      );
    }

    var computed = await computeFsrsParametersAsync(
      items,
      enableShortTerm: true,
      numRelearningSteps: relearningStepsInDay,
      onProgress: publishProgress,
      onComplete: publishProgress,
      shouldAbort: shouldAbort,
    );
    if (_shouldRetainCurrentFsrsParameters(
      items,
      current: config.fsrsParams,
      optimized: computed.parameters,
      relearningSteps: relearningStepsInDay,
    )) {
      computed = _withFsrsParameters(computed, config.fsrsParams);
    }
    final healthCheckPassed = healthCheck && items.length > 300
        ? await _evaluateCurrentFsrsHealth(
            items,
            numRelearningSteps: relearningStepsInDay,
          )
        : null;
    return FsrsCurrentPresetParametersResult(
      parameters: computed.parameters,
      fsrsItems: items.length,
      healthCheckPassed: healthCheckPassed,
      progress: computed.progress.withMetadata(
        reviews: trainingItems.reviewCount,
      ),
    );
  }

  Future<bool?> _evaluateCurrentFsrsHealth(
    List<FsrsTrainingItem> items, {
    required int numRelearningSteps,
  }) async {
    try {
      final splits = splitFsrsTrainingItemsByTimeSeries(items, nSplits: 5);
      if (splits.isEmpty) return null;
      final predictions = <double>[];
      final labels = <double>[];
      final bins = <(int, int, int), List<(double, double)>>{};
      for (final split in splits) {
        final parameters = await computeFsrsParametersAsync(
          split.trainingItems,
          enableShortTerm: true,
          numRelearningSteps: numRelearningSteps,
        );
        final weighted = split.validationItems
            .map((item) => WeightedFsrsTrainingItem(item: item, weight: 1))
            .toList(growable: false);
        final batch = packFsrsTrainingBatch(weighted);
        final retrievabilities = predictFsrsTrainingBatchRetrievability(
          batch,
          parameters.parameters,
        );
        for (var index = 0; index < split.validationItems.length; index++) {
          final item = split.validationItems[index];
          final prediction = retrievabilities[index];
          final label = item.reviews.last.rating > 1 ? 1.0 : 0.0;
          predictions.add(prediction);
          labels.add(label);
          bins.putIfAbsent(_fsrsHealthBin(item), () => []).add((
            prediction,
            label,
          ));
        }
      }
      final logLoss = calculateFsrsBinaryCrossEntropy(
        predictions,
        labels,
        List<double>.filled(predictions.length, 1),
        reduction: FsrsBceReduction.mean,
      );
      final rmse = _fsrsHealthRmse(bins);
      final averageRecall = calculateAverageFsrsRecall(items);
      final adjustedLogLoss =
          logLoss / _fsrsHealthLogLossAdjustment(averageRecall);
      final adjustedRmse =
          rmse / _fsrsHealthRmseAdjustment(averageRecall, items.length);
      return adjustedLogLoss <= 1.11 || adjustedRmse <= 1.53;
    } on FsrsTrainingInterrupted {
      return null;
    } on Object {
      return null;
    }
  }

  (int, int, int) _fsrsHealthBin(FsrsTrainingItem item) {
    final current = item.reviews.last;
    final deltaBin = (2.48 * current.deltaT * 100).round();
    final longTermReviews = item.reviews
        .where((review) => review.deltaT > 0)
        .length;
    final length = longTermReviews + 1;
    final lengthBin = (1.99 * length).round();
    final lapses = item.reviews
        .take(item.reviews.length - 1)
        .where((review) => review.rating == 1 && review.deltaT > 0)
        .length;
    final lapseBin = lapses == 0 ? 0 : (1.65 * lapses).round();
    return (deltaBin, lengthBin, lapseBin);
  }

  double _fsrsHealthRmse(Map<(int, int, int), List<(double, double)>> bins) {
    final storage = Float32List(1);
    double round32(double value) {
      storage[0] = value;
      return storage[0];
    }

    var weightedSquaredError = 0.0;
    var totalWeight = 0.0;
    for (final values in bins.values) {
      var predicted = 0.0;
      var actual = 0.0;
      var count = 0.0;
      var weight = 0.0;
      for (final value in values) {
        predicted = round32(predicted + value.$1);
        actual = round32(actual + value.$2);
        count = round32(count + 1);
        weight = round32(weight + 1);
      }
      final difference = round32(
        round32(predicted / count) - round32(actual / count),
      );
      final squared = round32(difference * difference);
      weightedSquaredError = round32(
        weightedSquaredError + round32(squared * weight),
      );
      totalWeight = round32(totalWeight + weight);
    }
    return round32(sqrt(round32(weightedSquaredError / totalWeight)));
  }

  double _fsrsHealthLogLossAdjustment(double recall) {
    final f32 = Float32List(1);
    double round32(double value) {
      f32[0] = value;
      return f32[0];
    }

    final balancedRecall = round32(
      round32(round32(4 * recall) * round32(1 - recall)),
    );
    return round32(0.623 * round32(pow(balancedRecall, 0.738).toDouble()));
  }

  double _fsrsHealthRmseAdjustment(double recall, int count) {
    final f32 = Float32List(1);
    double round32(double value) {
      f32[0] = value;
      return f32[0];
    }

    final recallBase = round32(
      round32(pow(recall, 0.504).toDouble()) - round32(1.14),
    );
    final itemBase = round32(
      round32(pow(round32(count / 1000), 0.825).toDouble()) + round32(2.22),
    );
    return round32(
      round32(round32(0.0135) / recallBase) +
          round32(round32(0.176) / itemBase) +
          round32(0.101),
    );
  }

  String _quoteSearchValue(String value) =>
      value.replaceAll(r'\', r'\\').replaceAll('"', r'\"');

  Set<Int64> _cardsForConfig(DeckConfigId configId) {
    final deckIds = _deckStorage
        .getAllDecks()
        .where((candidate) => candidate.configId == configId)
        .map((candidate) => candidate.id)
        .toList(growable: false);
    if (deckIds.isEmpty) return const {};
    return _database
        .select(
          'SELECT c.id FROM cards c WHERE (c.did IN '
          '(${deckIds.map((_) => '?').join(',')}) OR c.odid IN '
          '(${deckIds.map((_) => '?').join(',')})) '
          'AND c.queue != -1',
          [
            ...deckIds.map((id) => BigInt.parse(id.toString())),
            ...deckIds.map((id) => BigInt.parse(id.toString())),
          ],
        )
        .map((row) => Int64(_requiredSigned(row['id'], 64, 'card id')))
        .toSet();
  }

  Set<CardId> _memoryStateCardIds(List<DeckId> deckIds) {
    return _database
        .select(
          'SELECT c.id FROM cards c WHERE (c.did IN '
          '(${deckIds.map((_) => '?').join(',')}) OR c.odid IN '
          '(${deckIds.map((_) => '?').join(',')})) AND c.queue != ?',
          [
            ...deckIds.map((id) => BigInt.parse(id.toString())),
            ...deckIds.map((id) => BigInt.parse(id.toString())),
            CardQueue.newCard.value,
          ],
        )
        .map((row) => Int64(_requiredSigned(row['id'], 64, 'card id')))
        .toSet();
  }

  Future<List<BigInt>> _searchCardIds(
    String search, {
    DateTime? now,
    SearchSqlTiming? searchTiming,
    Map<String, List<BigInt>> deckIdsByPreset = const {},
    Map<BigInt, List<BigInt>> deckIdsWithChildren = const {},
    String? currentDeckName,
    RegexFieldsByNotetype? regexFieldsByNotetype,
    bool normalizeNoteText = false,
    SearchSqlTextContext? textSearchContext,
    SearchSqlFieldContext? fieldSearchContext,
    SearchSqlDuplicatesContext? duplicatesContext,
    bool Function()? shouldAbort,
  }) async {
    final nodes = searchParser.parse(search);
    final node = nodes.length == 1
        ? nodes.single
        : searchParser.GroupNode(nodes);
    final plan = compileSearchSqlWithSort(
      node,
      timing: searchTiming ?? _filteredSearchTiming(now: now),
      currentDeckName: currentDeckName,
      deckIdsByPreset: deckIdsByPreset,
      deckIdsWithChildren: deckIdsWithChildren,
      regexFieldsByNotetype: regexFieldsByNotetype,
      normalizeNoteText: normalizeNoteText,
      textSearchContext: textSearchContext,
      fieldSearchContext: fieldSearchContext,
      duplicatesContext: duplicatesContext,
      sortOrder: SearchSqlSortOrder.custom('c.id'),
    );
    if (shouldAbort == null) return executeSearchPlan(plan);
    if (shouldAbort()) throw const FsrsOptimalRetentionInterrupted();
    for (final sql in plan.preparationSql) {
      await CollectionSqliteSearchExecutor(_database).executeBatch(sql);
      if (shouldAbort()) throw const FsrsOptimalRetentionInterrupted();
    }
    const pageSize = 512;
    final queryExecutor = CollectionSqliteSearchExecutor(_database);
    final ids = <BigInt>[];
    BigInt? lastId;
    while (true) {
      if (shouldAbort()) throw const FsrsOptimalRetentionInterrupted();
      final pageSql = lastId == null
          ? 'SELECT matched_cards.id FROM (${plan.search.sql}) '
                'AS matched_cards ORDER BY matched_cards.id LIMIT ?'
          : 'SELECT matched_cards.id FROM (${plan.search.sql}) '
                'AS matched_cards WHERE matched_cards.id > ? '
                'ORDER BY matched_cards.id LIMIT ?';
      final pageArgs = lastId == null
          ? [...plan.search.arguments, '$pageSize']
          : [...plan.search.arguments, lastId.toString(), '$pageSize'];
      final page = await queryExecutor.queryIds(pageSql, pageArgs);
      ids.addAll(page);
      if (page.length < pageSize) break;
      lastId = page.last;
      await Future<void>.delayed(Duration.zero);
      if (shouldAbort()) throw const FsrsOptimalRetentionInterrupted();
    }
    return ids;
  }

  /// Counts Core's eligible FSRS cards for the selected preset cutoff.
  Future<(BigInt included, BigInt total)> ignoredBeforeCardCountForDeck(
    Int64 deckId,
    String date, {
    String search = '',
  }) async {
    final deck = _deckStorage.getDeck(deckId);
    if (deck == null) throw StateError('deck not found: $deckId');
    final configId = deck.configId;
    if (configId == null) throw StateError('normal deck required: $deckId');
    final config = _deckConfigStorage.getDeckConfig(configId);
    if (config == null)
      throw StateError('missing deck configuration: $configId');
    final parsed = DateTime.parse(date);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) ||
        parsed.toIso8601String().substring(0, 10) != date) {
      throw FormatException('expected ISO date YYYY-MM-DD', date);
    }
    final timestamp = BigInt.from(
      DateTime.utc(
        parsed.year,
        parsed.month,
        parsed.day,
      ).millisecondsSinceEpoch,
    );
    final customSearch = search.trim().isNotEmpty
        ? search.trim()
        : config.inner.paramSearch.trim();
    final preset = _quoteSearchValue(config.name);
    final query = customSearch.isNotEmpty
        ? '$customSearch -is:new'
        : 'preset:"$preset" -is:suspended -is:new';
    final decks = _deckStorage.getAllDecks();
    final presetIds = <String, List<BigInt>>{};
    final children = <BigInt, List<BigInt>>{};
    for (final presetConfig in _deckConfigStorage.allDeckConfigs()) {
      presetIds[presetConfig.name] = decks
          .where((candidate) => candidate.configId == presetConfig.id)
          .map((candidate) => BigInt.parse(candidate.id.toString()))
          .toList(growable: false);
    }
    for (final candidate in decks) {
      final id = BigInt.parse(candidate.id.toString());
      children[id] = decks
          .where(
            (child) =>
                child.id == candidate.id ||
                child.name.startsWith('${candidate.name}::'),
          )
          .map((child) => BigInt.parse(child.id.toString()))
          .toList(growable: false);
    }
    final cardIds = (await _searchCardIds(
      query,
      deckIdsByPreset: presetIds,
      deckIdsWithChildren: children,
    )).toSet();
    var included = BigInt.zero;
    for (var offset = 0; offset < cardIds.length; offset += 500) {
      final chunk = cardIds.skip(offset).take(500).toList(growable: false);
      final ids = chunk.map((_) => '?').join(',');
      final count = _database.select(
        'SELECT COUNT(DISTINCT cid) AS count FROM revlog '
        'WHERE id > ? AND type = 0 AND cid IN ($ids)',
        [timestamp, ...chunk],
      ).first['count'];
      included += BigInt.parse(count.toString());
    }
    return (included, BigInt.from(cardIds.length));
  }

  bool _shouldRetainCurrentFsrsParameters(
    List<FsrsTrainingItem> items, {
    required List<double> current,
    required List<double> optimized,
    required int relearningSteps,
  }) {
    late final List<double> currentParameters;
    try {
      currentParameters = _fsrsEvaluationParameters(current);
    } on Object {
      // Core skips the comparison when the current model cannot be created.
      return false;
    }
    late final double currentLoss;
    late final double optimizedLoss;
    try {
      currentLoss = _fsrsEvaluationLogLoss(items, currentParameters);
      optimizedLoss = _fsrsEvaluationLogLoss(items, optimized);
    } on Object {
      // Core treats evaluation errors as a failed preset optimization and
      // keeps its current parameters in the outer per-preset error handler.
      return true;
    }
    if (currentLoss > optimizedLoss) return false;
    if (relearningSteps <= 1) return true;

    try {
      var memory = FsrsMemoryState(stability: 1, difficulty: 1);
      memory = computeFsrsNextStates(
        currentMemoryState: memory,
        daysElapsed: 2,
        desiredRetention: 0.9,
        params: current,
      ).again.memoryState;
      for (var step = 0; step < relearningSteps; step++) {
        memory = computeFsrsNextStates(
          currentMemoryState: memory,
          daysElapsed: 0,
          desiredRetention: 0.9,
          params: current,
        ).good.memoryState;
      }
      return memory.stability < 1;
    } on Object {
      return true;
    }
  }

  double _fsrsEvaluationLogLoss(
    List<FsrsTrainingItem> items,
    List<double> input,
  ) {
    final parameters = _fsrsEvaluationParameters(input);
    final clipped = clipFsrsParameters(
      parameters,
      numRelearningSteps: 1,
      enableShortTerm: true,
    );
    final weighted = weightFsrsTrainingItemsByRecency(items);
    final batch = packFsrsTrainingBatch(weighted);
    return calculateFsrsBinaryCrossEntropy(
      predictFsrsTrainingBatchRetrievability(batch, clipped),
      batch.labels.map((label) => label.toDouble()).toList(growable: false),
      batch.weights,
      reduction: FsrsBceReduction.auto,
    );
  }

  List<double> _fsrsEvaluationParameters(List<double> input) {
    final parameters = input.map(_fsrsFloat32).toList();
    if (parameters.isEmpty) {
      return initializeFsrsTrainingModelParameters(
        freezeShortTermStability: false,
      );
    }
    if (parameters.length == 17) {
      parameters[4] = _fsrsFloat32(parameters[5] * 2 + parameters[4]);
      parameters[5] = _fsrsFloat32(
        log(_fsrsFloat32(parameters[5] * 3 + 1)) / 3,
      );
      parameters[6] = _fsrsFloat32(parameters[6] + 0.5);
      parameters.addAll([0, 0, 0, 0.5]);
    } else if (parameters.length == 19) {
      parameters.addAll([0, 0.5]);
    }
    if (parameters.length != 21 || parameters.any((value) => !value.isFinite)) {
      throw const InvalidModelValue('invalid FSRS parameters');
    }
    return parameters;
  }

  double _fsrsFloat32(double value) => (Float32List(1)..[0] = value)[0];

  bool _sameDoubleList(List<double> left, List<double> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (_fsrsFloat32(left[index]) != _fsrsFloat32(right[index])) {
        return false;
      }
    }
    return true;
  }

  FsrsComputeParametersResult _withFsrsParameters(
    FsrsComputeParametersResult result,
    List<double> parameters,
  ) => switch (result) {
    FsrsDefaultParametersResult() => FsrsDefaultParametersResult(
      parameters: parameters,
      progress: result.progress,
    ),
    FsrsInitializedParametersResult() => FsrsInitializedParametersResult(
      parameters: parameters,
      progress: result.progress,
    ),
    FsrsOptimizedParametersResult() => FsrsOptimizedParametersResult(
      parameters: parameters,
      progress: result.progress,
      trainingLoop: result.trainingLoop,
    ),
  };

  FsrsComputeParametersResult _withFsrsProgressMetadata(
    FsrsComputeParametersResult result, {
    required int reviews,
    required int currentPreset,
    required int totalPresets,
  }) {
    final progress = result.progress.withMetadata(
      reviews: reviews,
      currentPreset: currentPreset,
      totalPresets: totalPresets,
    );
    return switch (result) {
      FsrsDefaultParametersResult() => FsrsDefaultParametersResult(
        parameters: result.parameters,
        progress: progress,
      ),
      FsrsInitializedParametersResult() => FsrsInitializedParametersResult(
        parameters: result.parameters,
        progress: progress,
      ),
      FsrsOptimizedParametersResult() => FsrsOptimizedParametersResult(
        parameters: result.parameters,
        progress: progress,
        trainingLoop: result.trainingLoop,
      ),
    };
  }

  static Int64 _fsrsIgnoreRevlogsBefore(String value) {
    if (value.isEmpty) return Int64.ZERO;
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
    if (match == null)
      throw FormatException('invalid ignore-before date: $value');
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = DateTime.utc(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      throw FormatException('invalid ignore-before date: $value');
    }
    return Int64(date.millisecondsSinceEpoch);
  }

  bool get canUndoCollectionOperation => _collectionUndoSteps.isNotEmpty;
  bool get canRedoCollectionOperation => _collectionRedoSteps.isNotEmpty;
  String? get collectionUndoLabel =>
      _collectionUndoSteps.isEmpty ? null : _collectionUndoSteps.last.label;
  String? get collectionRedoLabel =>
      _collectionRedoSteps.isEmpty ? null : _collectionRedoSteps.last.label;
  bool get collectionUndoIsCustom =>
      _collectionUndoSteps.isNotEmpty && _collectionUndoSteps.last.isCustom;
  bool get collectionRedoIsCustom =>
      _collectionRedoSteps.isNotEmpty && _collectionRedoSteps.last.isCustom;
  List<CollectionUndoChange> get collectionUndoChanges =>
      _collectionUndoSteps.isEmpty
      ? const []
      : List.unmodifiable(_collectionUndoSteps.last.changes);
  List<CollectionUndoChange> get collectionRedoChanges =>
      _collectionRedoSteps.isEmpty
      ? const []
      : List.unmodifiable(
          _inverseCollectionUndoChanges(_collectionRedoSteps.last.changes),
        );
  int get collectionUndoLastStep => _collectionUndoStepCounter;
  int get collectionUndoGeneration => _collectionUndoGeneration;
  bool get collectionUndoHasEntryAtCurrentGeneration =>
      _collectionUndoLastEntryGeneration == _collectionUndoGeneration;

  /// Adds a named empty step that later operations can be merged into.
  int addCustomUndoEntry(String name) {
    if (name.isEmpty)
      throw ArgumentError.value(name, 'name', 'must not be empty');
    _collectionUndoStepCounter++;
    _collectionRedoSteps.clear();
    _collectionUndoSteps.add(
      _CollectionUndoStep(
        label: name,
        counter: _collectionUndoStepCounter,
        actions: [],
        isCustom: true,
      ),
    );
    if (_collectionUndoSteps.length > 30) _collectionUndoSteps.removeAt(0);
    _collectionUndoGeneration++;
    _collectionUndoLastEntryGeneration = _collectionUndoGeneration;
    return _collectionUndoStepCounter;
  }

  /// Merges newer undo entries into [target], matching Core's custom-step
  /// restore-point behavior. The target keeps its operation label and counter.
  void mergeUndoEntries(int target) {
    final targetIndex = _collectionUndoSteps.indexWhere(
      (step) => step.counter == target,
    );
    if (targetIndex < 0) {
      throw ArgumentError.value(target, 'target', 'undo step was not found');
    }
    final merged = _collectionUndoSteps.sublist(targetIndex + 1);
    final targetStep = _collectionUndoSteps[targetIndex];
    for (final step in merged) {
      targetStep.actions.addAll(step.actions);
    }
    if (merged.isNotEmpty) {
      _collectionUndoSteps.removeRange(
        targetIndex + 1,
        _collectionUndoSteps.length,
      );
    }
    _collectionUndoStepCounter = target;
    _collectionUndoGeneration++;
    _collectionUndoLastEntryGeneration = _collectionUndoGeneration;
  }

  // Core e64c6b1 scheduler/reviews.rs set_due_date checks the card's
  // memory state, independent of the collection FSRS switch. Defer the
  // elapsed-time calculation and filtered deck restoration to Core.
  bool _plainSchedule(Card card) =>
      card.originalDeckId == Int64.ZERO &&
      card.originalDue == 0 &&
      card.memoryState == null;

  bool supportsManualDue(Card card) =>
      _plainSchedule(card) &&
      ((card.ctype == CardType.newCard && card.queue == CardQueue.newCard) ||
          (card.ctype == CardType.review && card.queue == CardQueue.review));

  bool _supportsFilteredBatchChange(Card card) =>
      _deckStorage
          .getDeck(
            card.originalDeckId != Int64.ZERO
                ? card.originalDeckId
                : card.deckId,
          )
          ?.configId !=
      null;

  bool supportsBatchMove(Card card) => _supportsFilteredBatchChange(card);

  bool supportsBatchReset(Card card) => _supportsFilteredBatchChange(card);

  bool supportsBatchReorder(Card card) =>
      card.ctype == CardType.newCard &&
      card.queue.value >= 0 &&
      (card.originalDeckId != Int64.ZERO ||
          (card.originalDue == 0 && card.queue == CardQueue.newCard)) &&
      _supportsFilteredBatchChange(card);

  // Grading needs the FSRS scheduler even for a first answer.
  bool supportsManualGrade(Card card) =>
      readCollectionConfig('fsrs') != true &&
      (supportsManualDue(card) ||
          (_plainSchedule(card) &&
              (card.ctype == CardType.learn ||
                  card.ctype == CardType.relearn) &&
              (card.queue == CardQueue.learn ||
                  card.queue == CardQueue.dayLearn)));

  // Core reviews.rs grades in order. A newly buried sibling is still
  // graded but answering/mod.rs counts only the original New queue.
  // Leave interday and review burial combinations to Core.
  bool supportsSelectedGrade(List<Card> cards) {
    final counts = <NoteId, int>{};
    for (final card in cards) {
      counts.update(card.noteId, (n) => n + 1, ifAbsent: () => 1);
    }
    for (final card in cards) {
      if (counts[card.noteId] == 1) continue;
      final config = _homeDeckAndConfigForCard(card).config.inner;
      if (config.buryReviews || config.buryInterdayLearning) {
        return false;
      }
    }
    return true;
  }

  static final _batchGradeKey = Object();

  Future<bool> gradeSelectedNow(
    List<Card> expected,
    int rating,
    int today, {
    required Future<void> Function() validateSelection,
  }) async {
    if (rating < 0 ||
        rating > 3 ||
        expected.isEmpty ||
        expected.map((c) => c.id).toSet().length != expected.length) {
      throw ArgumentError('Invalid manual scheduling request');
    }
    return runUndoableCollectionOperation(
      operation: CollectionUndoOperation.custom,
      label: 'Grade now',
      apply: () async {
        await validateSelection();
        if (timingTodayForNow().daysElapsed != today) {
          throw StateError('Study day changed');
        }
        final timing = answerTimingForNow();
        for (final snapshot in expected) {
          final card = await getCard(snapshot.id);
          if (card == null ||
              !_sameCardSnapshot(card, snapshot) ||
              !supportsManualGrade(card)) {
            throw StateError('Card changed before grading');
          }
        }
        if (!supportsSelectedGrade(expected)) {
          throw UnsupportedError('Sibling burial requires Core');
        }
        await runZoned(() async {
          for (final card in expected) {
            await answerCard(
              cardId: card.id,
              rating: protoScheduler.CardAnswer_Rating.values[rating],
              millisecondsTaken: 0,
              baseContext: ReviewSchedulingContext(),
              loadBalancerEnabled: false,
              answerTiming: timing,
            );
          }
        }, zoneValues: {_batchGradeKey: this});
        await validateSelection();
        if (timingTodayForNow().daysElapsed != today) {
          throw StateError('Study day changed');
        }
      },
    );
  }

  Future<bool> changeSelectedCards(
    List<Card> expected, {
    Int64? destination,
    int? start,
    bool reset = false,
    required Future<void> Function() validateSelection,
  }) async {
    if ([destination != null, start != null, reset].where((v) => v).length !=
            1 ||
        expected.isEmpty ||
        expected.map((c) => c.id).toSet().length != expected.length ||
        (start != null && (start < 0 || start > 36500))) {
      throw ArgumentError('Invalid card operation');
    }
    return runUndoableCollectionOperation(
      operation: CollectionUndoOperation.custom,
      label: reset
          ? 'Reset cards'
          : start != null
          ? 'Reorder cards'
          : 'Move cards',
      apply: () async {
        await validateSelection();
        if (destination != null &&
            _deckStorage.getDeck(destination)?.configId == null) {
          throw StateError('Invalid destination');
        }
        final now = _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
        final positions = <Int64, int>{};
        for (final snapshot in expected) {
          final card = await getCard(snapshot.id);
          if (card == null ||
              !_sameCardSnapshot(card, snapshot) ||
              !(destination != null
                  ? supportsBatchMove(card)
                  : start != null
                  ? supportsBatchReorder(card)
                  : supportsBatchReset(card))) {
            throw StateError('Card changed or requires Core');
          }
          final restored = start == null && card.originalDeckId != Int64.ZERO
              ? _copyCardAfterEmptyFilteredDeck(
                  card,
                  mtimeSecs: Int64(now ~/ 1000),
                )
              : card;
          final proto = restored.toProto();
          if (destination != null &&
              (card.ctype == CardType.learn ||
                  card.ctype == CardType.relearn)) {
            final targetConfigId = _deckStorage.getDeck(destination)?.configId;
            final targetConfig = targetConfigId == null
                ? null
                : _deckConfigStorage.getDeckConfig(targetConfigId)?.inner;
            if (targetConfigId != null) {
              // Core falls back to the default preset, then built-in defaults.
              final fallback =
                  _deckConfigStorage.getDeckConfig(Int64.ONE) ??
                  DeckConfig.defaults();
              final target = targetConfig ?? fallback.inner;
              final sourceId = _deckStorage.getDeck(restored.deckId)!.configId!;
              final sourceConfig =
                  (_deckConfigStorage.getDeckConfig(sourceId) ?? fallback)
                      .inner;
              final sourceSteps = card.ctype == CardType.learn
                  ? sourceConfig.learnSteps
                  : sourceConfig.relearnSteps;
              final targetSteps = card.ctype == CardType.learn
                  ? target.learnSteps
                  : target.relearnSteps;
              if (sourceSteps.isNotEmpty) {
                final lastIndex = sourceSteps.length - card.remainingSteps - 1;
                final position = lastIndex < 0
                    ? -1
                    : targetSteps.reversed.toList().indexWhere(
                        (step) => step <= sourceSteps[lastIndex],
                      );
                final newRemaining = max(
                  1,
                  position < 0 ? targetSteps.length : position,
                );
                if (newRemaining != card.remainingSteps) {
                  proto.remainingSteps = newRemaining;
                }
              }
            }
          }
          if (destination != null) {
            if (card.originalDeckId == Int64.ZERO &&
                card.deckId == destination) {
              continue;
            }
            proto.deckId = destination;
            proto
              ..clearMemoryState()
              ..clearDesiredRetention()
              ..clearDecay();
          } else if (start != null) {
            final due = positions.putIfAbsent(
              card.noteId,
              () => start + positions.length,
            );
            if (card.originalDeckId != Int64.ZERO) {
              if (due == card.originalDue) continue;
              proto.originalDue = due;
            } else {
              if (due == card.due) continue;
              proto.due = due;
            }
          } else {
            final position = card.ctype == CardType.newCard
                ? (card.originalDeckId != Int64.ZERO
                      ? card.originalDue
                      : card.due)
                : card.originalPosition ??
                      _nextGeneratedCardPosition(modifiedAtMillis: now);
            if (position < 0 || position >= 0x7fffffff) {
              throw StateError('Invalid new position');
            }
            proto
              ..deckId = restored.deckId
              ..clearOriginalDeckId()
              ..originalDue = 0
              ..ctype = CardType.newCard.value
              ..queue = CardQueue.newCard.value
              ..due = position
              ..interval = 0
              ..easeFactor = 0
              ..reps = 0
              ..lapses = 0
              ..clearOriginalPosition()
              ..clearMemoryState();
            if (_revlogStorage.addRevlogEntry(
                  RevlogEntry(
                    id: RevlogId(Int64(now)),
                    cardId: card.id,
                    usn: -1,
                    buttonChosen: 0,
                    interval: 0,
                    lastInterval: card.interval,
                    easeFactor: 0,
                    takenMillis: 0,
                    reviewKind: RevlogReviewKind.manual,
                  ),
                  uniquify: true,
                ) ==
                null)
              throw StateError('Reset log failed');
          }
          proto
            ..mtimeSecs = Int64(now ~/ 1000)
            ..usn = -1;
          if (_updateCardSync(Card.fromProto(proto)) != 1) {
            throw StateError('Card write failed');
          }
        }
        await validateSelection();
      },
    );
  }

  Future<bool> setSelectedDueDays(
    List<Card> expected,
    int days,
    int today, {
    required Future<void> Function() validateSelection,
    void Function(int)? onCommitted,
  }) async {
    if (days < 0 ||
        days > 36500 ||
        expected.isEmpty ||
        expected.map((c) => c.id).toSet().length != expected.length) {
      throw ArgumentError('Invalid manual scheduling request');
    }
    return runUndoableCollectionOperation(
      operation: CollectionUndoOperation.custom,
      onCommitted: onCommitted,
      label: 'Set due date',
      apply: () async {
        await validateSelection();
        if (timingTodayForNow().daysElapsed != today) {
          throw StateError('Study day changed');
        }
        final now = _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
        for (final snapshot in expected) {
          final card = await getCard(snapshot.id);
          if (card == null ||
              !_sameCardSnapshot(card, snapshot) ||
              !supportsManualDue(card)) {
            throw StateError('Card changed before rescheduling');
          }
          final fresh = card.ctype == CardType.newCard;
          final config = _homeDeckAndConfigForCard(card).config.inner;
          final proto = card.toProto()
            ..mtimeSecs = Int64(now ~/ 1000)
            ..usn = -1
            ..due = today + days
            ..ctype = CardType.review.value
            ..queue = CardQueue.review.value
            ..interval = max(1, fresh ? days : card.interval);
          if (fresh) proto.originalPosition = card.due;
          if (card.easeFactorRaw == 0) {
            proto.easeFactor = (config.initialEase * 1000).round();
          }
          final updated = Card.fromProto(proto);
          if (_updateCardSync(updated) != 1 ||
              _revlogStorage.addRevlogEntry(
                    RevlogEntry(
                      id: RevlogId(Int64(now)),
                      cardId: card.id,
                      usn: -1,
                      buttonChosen: 0,
                      interval: updated.interval,
                      lastInterval: card.interval,
                      easeFactor: updated.easeFactorRaw,
                      takenMillis: 0,
                      reviewKind: RevlogReviewKind.manual,
                    ),
                    uniquify: true,
                  ) ==
                  null) {
            throw StateError('Manual scheduling write failed');
          }
        }
      },
    );
  }

  /// Commits one collection operation and retains its exact inverse in the
  /// same bounded, process-local history used by Card Browser bulk actions.
  Future<bool> runUndoableCollectionOperation({
    String label = 'Collection operation',
    CollectionUndoOperation? operation,
    bool captureSqlChanges = true,
    List<CollectionUndoChange> additionalChanges = const [],
    List<CollectionUndoChange> Function()? collectAdditionalChanges,
    Future<bool> Function()? prepare,
    required Future<void> Function() apply,
    Future<void> Function()? undo,
    Future<void> Function()? redo,
    void Function(int generation)? onCommitted,
    void Function(CollectionUndoReceipt receipt)? onReceipt,
    void Function()? verifyBeforeCommit,
    void Function()? verifyScopedTemplateBeforeCapture,
    void Function()? onPersistenceUnconfirmed,
    bool advanceCounterOnCommitOnly = false,
    bool physicalBrowserDeletion = false,
    CustomStudyTransactionReceipt? customStudyReceipt,
  }) async {
    if (verifyScopedTemplateBeforeCapture != null &&
        (operation != CollectionUndoOperation.custom ||
            (label != 'Change sort field' &&
                label != 'Update card templates' &&
                label != 'Change note type') ||
            !captureSqlChanges ||
            !advanceCounterOnCommitOnly ||
            verifyBeforeCommit != null ||
            customStudyReceipt != null ||
            physicalBrowserDeletion ||
            undo != null ||
            redo != null)) {
      throw ArgumentError('Invalid scoped template commit boundary.');
    }
    if (customStudyReceipt != null &&
        (operation != CollectionUndoOperation.buildFilteredDeck &&
                operation != CollectionUndoOperation.extendStudyLimits ||
            !identical(customStudyReceipt._storage, this) ||
            !captureSqlChanges)) {
      throw ArgumentError(
        'Custom Study receipt requires its original specialized transaction',
      );
    }
    if (physicalBrowserDeletion &&
        (operation != CollectionUndoOperation.deleteCards ||
            !captureSqlChanges ||
            undo != null ||
            redo != null ||
            !advanceCounterOnCommitOnly)) {
      throw ArgumentError(
        'Physical Browser deletion requires a captured deletion transaction',
      );
    }
    final operationDone = await _acquireCollectionUndoOperation();
    if (!advanceCounterOnCommitOnly) _collectionUndoStepCounter++;
    final scoped = verifyScopedTemplateBeforeCapture != null;
    var scopedEntered = false;
    var scopedCommitAttempted = false;
    var scopedCommitted = false;
    (Object, StackTrace)? scopedPrimary;
    Never releaseScoped(Object error, StackTrace stack) {
      (Object, StackTrace)? release;
      var rolledBack = false;
      try {
        if (!_database.autocommit) {
          _executeCached('rollback');
          if (!_database.autocommit) {
            throw StateError(
              'Scoped field transaction rollback was not confirmed.',
            );
          }
          rolledBack = true;
        } else if (scopedEntered && !scopedCommitted) {
          throw StateError('Scoped field commit result is unconfirmed.');
        }
      } on Object catch (failure, failureStack) {
        release = (failure, failureStack);
      }
      if (release != null ||
          (scopedCommitAttempted && !scopedCommitted && !rolledBack)) {
        _templateEditorSourceUnconfirmed = true;
        Error.throwWithStackTrace(
          SqliteEditorFieldMutationUnconfirmed(
            error,
            stack,
            sqlCommitted: scopedCommitted,
            releaseFailure: release?.$1,
            releaseStack: release?.$2,
          ),
          stack,
        );
      }
      Error.throwWithStackTrace(error, stack);
    }

    try {
      if (verifyScopedTemplateBeforeCapture != null && !_database.autocommit) {
        throw StateError('Scoped template cannot enter a foreign transaction.');
      }
      if (customStudyReceipt != null) {
        if (!_database.autocommit) {
          throw StateError('Custom Study cannot enter a foreign transaction');
        }
        customStudyReceipt._state = CustomStudyTransactionState.uncertain;
      }
      try {
        await beginExclusive();
      } on Object catch (error, stack) {
        if (scoped) releaseScoped(error, stack);
        if (customStudyReceipt != null && _database.autocommit) {
          customStudyReceipt._state = CustomStudyTransactionState.notEntered;
        }
        rethrow;
      }
      if (scoped) {
        scopedEntered = !_database.autocommit;
        if (!scopedEntered)
          throw StateError('Scoped field transaction did not begin.');
      }
      if (customStudyReceipt != null) {
        if (_database.autocommit) {
          throw StateError('Custom Study transaction did not begin');
        }
        customStudyReceipt._state = CustomStudyTransactionState.active;
      }
      final externalMutationGeneration =
          _collectionUndoExternalMutationGeneration;
      final Session? session;
      try {
        session = captureSqlChanges ? _createCollectionUndoSession() : null;
      } on Object catch (error, stack) {
        if (scoped) releaseScoped(error, stack);
        // Only this guarded operation observes its own confirmed BEGIN.
        if (customStudyReceipt != null) {
          try {
            _executeCached('rollback');
            if (_database.autocommit) {
              customStudyReceipt._state =
                  CustomStudyTransactionState.rolledBack;
            }
          } on Object {
            customStudyReceipt._state = CustomStudyTransactionState.uncertain;
          }
        }
        rethrow;
      }
      Changeset? changeset;
      List<CollectionUndoChange>? capturedBrowserGraves;
      late final bool prepared;
      try {
        prepared = await runZoned(() async {
          if (physicalBrowserDeletion) _validatePhysicalBrowserDeleteSchema();
          if (prepare != null && !await prepare()) {
            if (physicalBrowserDeletion) {
              throw StateError('Physical Browser deletion target disappeared');
            }
            _executeCached('rollback');
            if (customStudyReceipt != null && _database.autocommit) {
              customStudyReceipt._state =
                  CustomStudyTransactionState.rolledBack;
            }
            return false;
          }
          await apply();
          // Only the actual scoped local Sort/Cloze editor uses this earlier
          // boundary. Its final synchronous owner guard is captured in the
          // original Session before commit. All legacy hooks remain below.
          verifyScopedTemplateBeforeCapture?.call();
          changeset = session?.changeset();
          if (physicalBrowserDeletion) {
            if (changeset == null ||
                changeset!.isEmpty ||
                !changeset!.any(
                  (change) =>
                      change.table == 'notes' &&
                      change.operation == SqliteUpdateKind.delete,
                ) ||
                !changeset!.any(
                  (change) =>
                      change.table == 'cards' &&
                      change.operation == SqliteUpdateKind.delete,
                )) {
              throw StateError('Physical Browser deletion has no row inverse');
            }
            capturedBrowserGraves = [
              ...additionalChanges,
              ...?collectAdditionalChanges?.call(),
            ];
            _validateCapturedBrowserGraves(capturedBrowserGraves!, undo: true);
          }
          if (customStudyReceipt != null) {
            customStudyReceipt._captureAfter(this);
            customStudyReceipt._complete = _customStudyChangesCovered(
              customStudyReceipt,
              changeset,
            );
            if (!customStudyReceipt._complete) {
              throw StateError(
                'Custom Study unsupported transaction coverage: ${customStudyReceipt.coverageIssue}',
              );
            }
          }
          verifyBeforeCommit?.call();
          if (customStudyReceipt != null) {
            customStudyReceipt._state = CustomStudyTransactionState.uncertain;
          }
          if (scoped) scopedCommitAttempted = true;
          _executeCached('commit');
          if (scoped) {
            if (!_database.autocommit) {
              throw StateError('Scoped field commit was not confirmed.');
            }
            scopedCommitted = true;
          }
          if (customStudyReceipt != null && _database.autocommit) {
            customStudyReceipt._state =
                CustomStudyTransactionState.sqlCommitted;
          }
          return true;
        }, zoneValues: {_collectionUndoOperationZoneKey: this});
      } catch (error, stackTrace) {
        if (scoped) {
          scopedPrimary = (error, stackTrace);
          releaseScoped(error, stackTrace);
        }
        try {
          _executeCached('rollback');
          if (customStudyReceipt != null && _database.autocommit) {
            customStudyReceipt._state = CustomStudyTransactionState.rolledBack;
          }
        } catch (_) {
          if (customStudyReceipt != null) {
            customStudyReceipt._state = CustomStudyTransactionState.uncertain;
          }
          // Keep the operation failure visible.
        }
        Error.throwWithStackTrace(error, stackTrace);
      } finally {
        if (!scoped) {
          session?.delete();
        } else {
          try {
            session?.delete();
          } on Object catch (error, stack) {
            if (scopedPrimary == null) {
              _templateEditorSourceUnconfirmed = true;
              Error.throwWithStackTrace(
                SqliteEditorFieldMutationUnconfirmed(
                  error,
                  stack,
                  sqlCommitted: scopedCommitted,
                ),
                stack,
              );
            }
          }
        }
      }
      if (!prepared) {
        if (_collectionRedoSteps.isNotEmpty) {
          _collectionRedoSteps.clear();
          _collectionUndoGeneration++;
        }
        return false;
      }
      if (advanceCounterOnCommitOnly) _collectionUndoStepCounter++;
      final hasChangeset = changeset?.isNotEmpty == true;
      final capturedChanges = hasChangeset
          ? _collectionUndoChangesFromChangeset(changeset!)
          : const <CollectionUndoChange>[];
      final extraChanges =
          capturedBrowserGraves ??
          [...additionalChanges, ...?collectAdditionalChanges?.call()];
      final hasCallbacks = undo != null && redo != null;
      if (captureSqlChanges &&
          !hasChangeset &&
          extraChanges.isEmpty &&
          !hasCallbacks) {
        if (_collectionRedoSteps.isNotEmpty) {
          _collectionRedoSteps.clear();
          _collectionUndoGeneration++;
        }
        return true;
      }
      if (!hasChangeset && !hasCallbacks && extraChanges.isEmpty) return true;
      _CollectionUndoStep? committedStep;
      if (externalMutationGeneration ==
          _collectionUndoExternalMutationGeneration) {
        _collectionRedoSteps.clear();
        committedStep = _CollectionUndoStep(
          label: operation == CollectionUndoOperation.custom
              ? label
              : operation?.name ?? _operationKeyFromLegacyLabel(label),
          counter: _collectionUndoStepCounter,
          isCustom: operation == CollectionUndoOperation.custom,
          actions: [
            _CollectionUndoAction(
              undo: undo,
              redo: redo,
              undoChangeset: hasChangeset ? -changeset! : null,
              redoChangeset: hasChangeset ? changeset : null,
              physicalBrowserGraves: physicalBrowserDeletion
                  ? List.unmodifiable(extraChanges)
                  : null,
              changes: List.unmodifiable([...capturedChanges, ...extraChanges]),
            ),
          ],
        );
        _collectionUndoSteps.add(committedStep);
        if (_collectionUndoSteps.length > 30) _collectionUndoSteps.removeAt(0);
      }
      _collectionUndoGeneration++;
      _collectionUndoLastEntryGeneration = _collectionUndoGeneration;
      final generation = _collectionUndoGeneration;
      onCommitted?.call(generation);
      try {
        await _flush();
        if (customStudyReceipt != null &&
            customStudyReceipt._state ==
                CustomStudyTransactionState.sqlCommitted &&
            (_driver.flush != null || customStudyReceipt._physicalFileAtBind)) {
          customStudyReceipt._state =
              CustomStudyTransactionState.persistenceConfirmed;
        }
      } on Object {
        if (onPersistenceUnconfirmed == null) rethrow;
        // SQL has committed, but persistence beyond this connection was not
        // confirmed. Do not rerun deletion or advertise an Undo receipt.
        onPersistenceUnconfirmed();
        return true;
      }
      if (committedStep != null && onReceipt != null) {
        final receipt = CollectionUndoReceipt._(committedStep, generation);
        if (committedStep.actions.length == 1 && ownsUndoReceipt(receipt)) {
          final action = committedStep.actions.single;
          if (action.undo == null &&
              action.redo == null &&
              action.undoChangeset != null) {
            onReceipt(receipt);
          }
        }
      }
      return true;
    } finally {
      if (identical(_collectionUndoOperationDone, operationDone)) {
        _collectionUndoOperationDone = null;
      }
      operationDone.complete();
    }
  }

  /// Starts a Core-compatible SQLite session over collection tables with a
  /// declared primary key. The session captures row-level inverses for notes,
  /// cards, decks, tags, revlogs, collection configuration, and custom rows
  /// changed by the operation, including trigger effects.
  Session _createCollectionUndoSession() {
    final session = Session(_database);
    try {
      final tables = _database.select(
        "SELECT name FROM sqlite_master WHERE type = 'table' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY name",
      );
      for (final row in tables) {
        final name = row['name'] as String;
        final quotedName = '"${name.replaceAll('"', '""')}"';
        final columns = _database.select('PRAGMA table_info($quotedName)');
        if (columns.any((column) => (column['pk'] as int) > 0)) {
          session.attach(name);
        }
      }
      return session;
    } on Object {
      session.delete();
      rethrow;
    }
  }

  List<CollectionUndoChange> _collectionUndoChangesFromChangeset(
    Changeset changeset, {
    bool exactFieldRename = false,
  }) {
    final changes = <CollectionUndoChange>[];
    void disclose(ChangesetOperation change) {
      final table = change.table;
      final kind = switch (table) {
        'cards' => CollectionUndoChangeKind.card,
        'notes' => CollectionUndoChangeKind.note,
        'decks' => CollectionUndoChangeKind.deck,
        'deck_config' => CollectionUndoChangeKind.deckConfig,
        'tags' => CollectionUndoChangeKind.tag,
        'revlog' => CollectionUndoChangeKind.revlog,
        'config' => CollectionUndoChangeKind.config,
        'col' => CollectionUndoChangeKind.collection,
        'notetypes' ||
        'fields' ||
        'templates' => CollectionUndoChangeKind.notetype,
        _ => CollectionUndoChangeKind.custom,
      };
      final variant = switch (change.operation) {
        SqliteUpdateKind.insert => CollectionUndoChangeVariant.added,
        SqliteUpdateKind.update =>
          table == 'col'
              ? CollectionUndoChangeVariant.modified
              : CollectionUndoChangeVariant.updated,
        SqliteUpdateKind.delete => CollectionUndoChangeVariant.removed,
      };
      final before = change.oldValues == null
          ? null
          : List<Object?>.unmodifiable(change.oldValues!);
      final after = change.newValues == null
          ? null
          : List<Object?>.unmodifiable(change.newValues!);
      changes.add(
        CollectionUndoChange(
          kind: kind,
          variant: variant,
          table: table,
          columns: _collectionColumnsForTable(table),
          operation: change.operation,
          before: before,
          after: after,
        ),
      );
      if (table == 'notes' &&
          _changesetColumnChanged(
            table,
            'tags',
            change.oldValues,
            change.newValues,
          )) {
        changes.add(
          CollectionUndoChange(
            kind: CollectionUndoChangeKind.noteTags,
            variant: CollectionUndoChangeVariant.tagsUpdated,
            table: table,
            columns: _collectionColumnsForTable(table),
            operation: change.operation,
            before: before,
            after: after,
          ),
        );
      }
      if (table == 'col' &&
          _changesetColumnChanged(
            table,
            'scm',
            change.oldValues,
            change.newValues,
          )) {
        changes.add(
          CollectionUndoChange(
            kind: CollectionUndoChangeKind.collection,
            variant: CollectionUndoChangeVariant.schemaModified,
            table: table,
            columns: _collectionColumnsForTable(table),
            operation: change.operation,
            before: before,
            after: after,
          ),
        );
      }
    }

    if (exactFieldRename) {
      _visitFieldRenameChangeset(changeset, disclose);
    } else {
      for (final change in changeset) {
        disclose(change);
      }
    }
    return List.unmodifiable(changes);
  }

  List<String> _collectionColumnsForTable(String table) {
    final quotedTable = '"${table.replaceAll('"', '""')}"';
    return List.unmodifiable(
      _database
          .select('PRAGMA table_info($quotedTable)')
          .map((row) => row['name'] as String),
    );
  }

  bool _changesetColumnChanged(
    String table,
    String column,
    List<Object?>? before,
    List<Object?>? after,
  ) {
    if (before == null || after == null) return false;
    final quotedTable = '"${table.replaceAll('"', '""')}"';
    final columns = _database.select('PRAGMA table_info($quotedTable)');
    final index = columns.indexWhere((row) => row['name'] == column);
    return index >= 0 &&
        index < before.length &&
        index < after.length &&
        before[index] != after[index];
  }

  List<CollectionUndoChange> _mergeCollectionUndoChanges(
    List<CollectionUndoChange> earlier,
    List<CollectionUndoChange> later,
  ) {
    final merged = [...earlier];
    for (final change in later) {
      final key = _collectionUndoChangeKey(change);
      final index = key == null
          ? -1
          : merged.indexWhere(
              (existing) => _collectionUndoChangeKey(existing) == key,
            );
      if (index < 0) {
        merged.add(change);
        continue;
      }
      final previous = merged[index];
      final before = previous.before;
      final after = change.after;
      if (before == null && after == null) {
        merged.removeAt(index);
        continue;
      }
      final variant = previous.kind == CollectionUndoChangeKind.noteTags
          ? CollectionUndoChangeVariant.tagsUpdated
          : before == null
          ? CollectionUndoChangeVariant.added
          : after == null
          ? CollectionUndoChangeVariant.removed
          : CollectionUndoChangeVariant.updated;
      final operation = switch (variant) {
        CollectionUndoChangeVariant.added => SqliteUpdateKind.insert,
        CollectionUndoChangeVariant.removed => SqliteUpdateKind.delete,
        _ => SqliteUpdateKind.update,
      };
      merged[index] = CollectionUndoChange(
        kind: previous.kind,
        variant: variant,
        table: previous.table,
        columns: previous.columns,
        operation: operation,
        before: before,
        after: after,
      );
    }
    return List.unmodifiable(merged);
  }

  List<CollectionUndoChange> _inverseCollectionUndoChanges(
    Iterable<CollectionUndoChange> changes,
  ) => [
    for (final change in changes.toList().reversed)
      CollectionUndoChange(
        kind: change.kind,
        variant: switch (change.variant) {
          CollectionUndoChangeVariant.added =>
            CollectionUndoChangeVariant.removed,
          CollectionUndoChangeVariant.removed =>
            CollectionUndoChangeVariant.added,
          CollectionUndoChangeVariant.graveAdded =>
            CollectionUndoChangeVariant.graveRemoved,
          CollectionUndoChangeVariant.graveRemoved =>
            CollectionUndoChangeVariant.graveAdded,
          CollectionUndoChangeVariant.cardAnswered =>
            CollectionUndoChangeVariant.cardAnswerUndone,
          CollectionUndoChangeVariant.cardAnswerUndone =>
            CollectionUndoChangeVariant.cardAnswered,
          CollectionUndoChangeVariant.updated ||
          CollectionUndoChangeVariant.tagsUpdated ||
          CollectionUndoChangeVariant.modified ||
          CollectionUndoChangeVariant.schemaModified ||
          CollectionUndoChangeVariant.custom => change.variant,
        },
        table: change.table,
        columns: change.columns,
        operation: switch (change.operation) {
          SqliteUpdateKind.insert => SqliteUpdateKind.delete,
          SqliteUpdateKind.delete => SqliteUpdateKind.insert,
          SqliteUpdateKind.update => SqliteUpdateKind.update,
        },
        before: change.after,
        after: change.before,
      ),
  ];

  String? _collectionUndoChangeKey(CollectionUndoChange change) {
    final values = change.before ?? change.after;
    if (values == null) return null;
    final table = '"${change.table.replaceAll('"', '""')}"';
    final schema = _database.select('PRAGMA table_info($table)');
    final keys = <(String, int)>[
      for (var index = 0; index < schema.length; index++)
        if ((schema[index]['pk'] as int) > 0)
          (schema[index]['name'] as String, index),
    ];
    if (keys.isEmpty) return null;
    return [
      change.kind.name,
      change.table,
      for (final (name, index) in keys) '$name=${values[index]}',
    ].join('|');
  }

  String _operationKeyFromLegacyLabel(String label) => switch (label) {
    'Edit Note' => CollectionUndoOperation.updateNote.name,
    'Delete Cards' => CollectionUndoOperation.deleteCards.name,
    'Suspend Cards' => CollectionUndoOperation.suspendCards.name,
    'Bury Cards' => CollectionUndoOperation.buryCards.name,
    'Unbury Cards' => CollectionUndoOperation.unburyCards.name,
    'Delete Deck' => CollectionUndoOperation.deleteDeck.name,
    'Empty Filtered Deck' => CollectionUndoOperation.emptyFilteredDeck.name,
    'Build Filtered Deck' => CollectionUndoOperation.buildFilteredDeck.name,
    "Extend Today's Study Limits" =>
      CollectionUndoOperation.extendStudyLimits.name,
    'Change Deck Description' =>
      CollectionUndoOperation.changeDeckDescription.name,
    'Change Deck Daily Limits' =>
      CollectionUndoOperation.changeDeckDailyLimits.name,
    'Create Deck' => CollectionUndoOperation.createDeck.name,
    _ => label,
  };

  Future<Completer<void>> _acquireCollectionUndoOperation() {
    if (identical(Zone.current[_collectionUndoOperationZoneKey], this)) {
      return Future.error(StateError('nested undoable collection operation'));
    }
    final activeOperation = _collectionUndoOperationDone;
    if (activeOperation == null) {
      final operationDone = Completer<void>();
      _collectionUndoOperationDone = operationDone;
      return Future.value(operationDone);
    }
    return activeOperation.future.then(
      (_) => _acquireCollectionUndoOperation(),
    );
  }

  void _releaseCollectionUndoOperation(Completer<void> operationDone) {
    if (identical(_collectionUndoOperationDone, operationDone)) {
      _collectionUndoOperationDone = null;
    }
    operationDone.complete();
  }

  void _throwIfExternalCollectionUndoOperationIsActive() {
    if (_collectionUndoOperationDone != null &&
        !identical(Zone.current[_collectionUndoOperationZoneKey], this) &&
        !identical(Zone.current[_externalCollectionMutationZoneKey], this)) {
      throw StateError('collection mutation during undoable operation');
    }
  }

  bool ownsUndoReceipt(CollectionUndoReceipt receipt) =>
      receipt._generation == _collectionUndoGeneration &&
      _collectionUndoSteps.isNotEmpty &&
      identical(receipt._step, _collectionUndoSteps.last);

  bool get canCaptureEmptyCardDeletionGraves {
    final keys = _database
        .select('PRAGMA table_info(graves)')
        .where((column) => (column['pk'] as int) > 0)
        .map((column) => column['name'])
        .toSet();
    return keys.length == 2 && keys.contains('oid') && keys.contains('type');
  }

  /// Consumes exactly this step. Only the automatic single-action changeset
  /// is replayed, synchronously, after all asynchronous locking.
  Future<bool> undoCollectionReceipt(
    CollectionUndoReceipt receipt, {
    required bool Function() ownerIsCurrent,
    void Function()? onPersistenceUnconfirmed,
  }) async {
    final operationDone = await _acquireCollectionUndoOperation();
    try {
      await beginExclusive();
      try {
        final applied = runZoned(() {
          if (!ownerIsCurrent() || !ownsUndoReceipt(receipt)) {
            _executeCached('rollback');
            return false;
          }
          final step = receipt._step;
          final action = step.actions.single;
          final inverse = action.undoChangeset;
          if (action.undo != null ||
              action.redo != null ||
              action.ordinaryNoteChangesets != null ||
              action.fieldRename != null ||
              inverse == null) {
            _executeCached('rollback');
            return false;
          }
          _invalidateOrdinaryNoteReplayIdentities(action);
          _invalidateFieldStructureReplayIdentities(action);
          inverse.applyTo(_database);
          _executeCached('commit');
          _collectionUndoSteps.removeLast();
          step.counter = ++_collectionUndoStepCounter;
          _collectionRedoSteps.add(step);
          _collectionUndoGeneration++;
          return true;
        }, zoneValues: {_collectionUndoOperationZoneKey: this});
        if (!applied) return false;
      } catch (error, stackTrace) {
        try {
          _executeCached('rollback');
        } catch (_) {}
        Error.throwWithStackTrace(error, stackTrace);
      }
      // SQL is committed and the exact receipt consumed. A failed flush is
      // not a rollback and must not invite another undo attempt.
      try {
        await _flushAfterCommittedUndoRedo(surfaceFailure: true);
      } on Object {
        if (onPersistenceUnconfirmed == null) rethrow;
        onPersistenceUnconfirmed();
      }
      return true;
    } finally {
      _releaseCollectionUndoOperation(operationDone);
    }
  }

  /// Captures the exact current journal head from a confirmed commit.
  /// Consumers must replay it through [replayOwnedCollectionOperation].
  CollectionReplayGuard? captureOwnedCollectionReplayGuard(int generation) {
    if (generation != _collectionUndoGeneration ||
        _collectionUndoLastEntryGeneration != generation ||
        _collectionUndoSteps.isEmpty)
      return null;
    final step = _collectionUndoSteps.last;
    if (step.counter != _collectionUndoStepCounter) return null;
    return CollectionReplayGuard._(step, generation, step.counter, false);
  }

  /// Replay only the captured head, under the same exclusive SQLite and
  /// collection-operation locks as ordinary undo/redo. Do not move the stack
  /// or advance history until SQL commit succeeds.
  Future<({CollectionReplayGuard? next, bool persistenceConfirmed})>
  replayOwnedCollectionOperation(
    CollectionReplayGuard guard, {
    required bool Function() ownerIsCurrent,
  }) async {
    final operationDone = await _acquireCollectionUndoOperation();
    try {
      if (guard._step.actions.any((action) => action.fieldRename != null)) {
        final from = guard._redo ? _collectionRedoSteps : _collectionUndoSteps;
        final to = guard._redo ? _collectionUndoSteps : _collectionRedoSteps;
        final externalGeneration = _collectionUndoExternalMutationGeneration;
        bool current() =>
            ownerIsCurrent() &&
            _collectionUndoGeneration == guard._generation &&
            _collectionUndoExternalMutationGeneration == externalGeneration &&
            from.isNotEmpty &&
            identical(from.last, guard._step) &&
            guard._step.counter == guard._counter;
        await _replayFieldRenameCollectionOperation(
          () async {
            _verifyFieldRenameGuardWithoutWrites(() {
              if (!current()) throw StateError('Collection history changed');
            });
            final actions = guard._redo
                ? guard._step.actions
                : guard._step.actions.reversed;
            for (final action in actions) {
              await _applyCollectionUndoAction(action, undo: !guard._redo);
            }
          },
          finalGuard: () {
            if (!current()) throw StateError('Collection history changed');
          },
        );
        final step = from.removeLast();
        step.counter = ++_collectionUndoStepCounter;
        if (step.noteUpdate != null) _noteUpdateUndoCounter++;
        to.add(step);
        _collectionUndoGeneration++;
        final next = CollectionReplayGuard._(
          step,
          _collectionUndoGeneration,
          step.counter,
          !guard._redo,
        );
        try {
          await _flushFieldRenameReplay();
        } on Object {
          return (next: null, persistenceConfirmed: false);
        }
        return (next: next, persistenceConfirmed: true);
      }
      await beginExclusive();
      final from = guard._redo ? _collectionRedoSteps : _collectionUndoSteps;
      final to = guard._redo ? _collectionUndoSteps : _collectionRedoSteps;
      final externalGeneration = _collectionUndoExternalMutationGeneration;
      bool current() =>
          ownerIsCurrent() &&
          _collectionUndoGeneration == guard._generation &&
          _collectionUndoExternalMutationGeneration == externalGeneration &&
          from.isNotEmpty &&
          identical(from.last, guard._step) &&
          guard._step.counter == guard._counter;
      try {
        await runZoned(() async {
          if (!current()) throw StateError('Collection history changed');
          final actions = guard._redo
              ? guard._step.actions
              : guard._step.actions.reversed;
          for (final action in actions) {
            await _applyCollectionUndoAction(action, undo: !guard._redo);
          }
          if (!current()) throw StateError('Collection history changed');
          _executeCached('commit');
        }, zoneValues: {_collectionUndoOperationZoneKey: this});
      } catch (error, stackTrace) {
        try {
          _executeCached('rollback');
        } catch (_) {}
        Error.throwWithStackTrace(error, stackTrace);
      }
      final step = from.removeLast();
      step.counter = ++_collectionUndoStepCounter;
      if (step.noteUpdate != null) _noteUpdateUndoCounter++;
      to.add(step);
      _collectionUndoGeneration++;
      final next = CollectionReplayGuard._(
        step,
        _collectionUndoGeneration,
        step.counter,
        !guard._redo,
      );
      try {
        await _flushAfterCommittedUndoRedo(surfaceFailure: true);
      } on Object {
        return (next: null, persistenceConfirmed: false);
      }
      return (next: next, persistenceConfirmed: true);
    } finally {
      _releaseCollectionUndoOperation(operationDone);
    }
  }

  Future<void> undoLastCollectionOperation() async {
    final operationDone = await _acquireCollectionUndoOperation();
    try {
      if (_collectionUndoSteps.isEmpty) {
        throw StateError('no collection operation to undo');
      }
      final externalMutationGeneration =
          _collectionUndoExternalMutationGeneration;
      final step = _collectionUndoSteps.removeLast();
      final rename = step.actions.any((action) => action.fieldRename != null);
      if (!rename) {
        _collectionUndoStepCounter++;
        if (step.noteUpdate != null) _noteUpdateUndoCounter++;
      }
      try {
        await _replayCollectionOperation(() async {
          for (final action in step.actions.reversed) {
            await _applyCollectionUndoAction(action, undo: true);
          }
        }, exactFieldRename: rename);
      } catch (_) {
        if (externalMutationGeneration ==
            _collectionUndoExternalMutationGeneration) {
          _collectionUndoSteps.add(step);
        }
        rethrow;
      }
      if (rename) {
        _collectionUndoStepCounter++;
        if (step.noteUpdate != null) _noteUpdateUndoCounter++;
      }
      if (externalMutationGeneration ==
          _collectionUndoExternalMutationGeneration) {
        step.counter = _collectionUndoStepCounter;
        _collectionRedoSteps.add(step);
      }
      _collectionUndoGeneration++;
      if (rename) {
        await _flushFieldRenameReplay();
      } else {
        await _flushAfterCommittedUndoRedo();
      }
    } finally {
      _releaseCollectionUndoOperation(operationDone);
    }
  }

  Future<void> _replayFieldRenameCollectionOperation(
    Future<void> Function() action, {
    void Function()? finalGuard,
  }) async {
    if (!templateEditorSourceUsable || !_database.autocommit) {
      throw StateError(
        'Field rename replay cannot enter a foreign transaction.',
      );
    }
    var commitAttempted = false;
    // Proven autocommit under the actual held undo operation. Only this own
    // BEGIN may be released, even if its response itself throws.
    try {
      await beginExclusive();
      if (_database.autocommit)
        throw StateError('Field rename replay lock was not acquired.');
      await runZoned(() async {
        await action();
        if (finalGuard != null) {
          _verifyFieldRenameGuardWithoutWrites(finalGuard);
        }
        commitAttempted = true;
        _executeCached('commit');
        if (!_database.autocommit)
          throw StateError('Field rename replay commit unconfirmed.');
      }, zoneValues: {_collectionUndoOperationZoneKey: this});
    } on Object catch (error, stack) {
      Object? releaseFailure;
      StackTrace? releaseStack;
      if (!_database.autocommit) {
        try {
          _executeCached('rollback');
          if (!_database.autocommit)
            throw StateError('Field rename replay rollback unconfirmed.');
        } on Object catch (release, trace) {
          releaseFailure = release;
          releaseStack = trace;
        }
      }
      if (commitAttempted || releaseFailure != null) {
        _templateEditorSourceUnconfirmed = true;
        Error.throwWithStackTrace(
          SqliteFieldRenameUnconfirmed(
            error,
            stack,
            releaseFailure: releaseFailure,
            releaseStack: releaseStack,
          ),
          stack,
        );
      }
      Error.throwWithStackTrace(error, stack);
    }
  }

  Future<void> _flushFieldRenameReplay() async {
    try {
      await _flushAfterCommittedUndoRedo(surfaceFailure: true);
    } on Object catch (error, stack) {
      _templateEditorSourceUnconfirmed = true;
      Error.throwWithStackTrace(
        SqliteFieldRenameUnconfirmed(error, stack),
        stack,
      );
    }
  }

  Future<void> _replayCollectionOperation(
    Future<void> Function() action, {
    bool exactFieldRename = false,
  }) async {
    if (exactFieldRename) {
      await _replayFieldRenameCollectionOperation(action);
      return;
    }
    await beginExclusive();
    try {
      await runZoned(() async {
        await action();
        _executeCached('commit');
      }, zoneValues: {_collectionUndoOperationZoneKey: this});
    } catch (error, stackTrace) {
      try {
        _executeCached('rollback');
      } catch (_) {}
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  /// Reapplies the most recently undone browser collection operation.
  Future<void> redoLastCollectionOperation() async {
    final operationDone = await _acquireCollectionUndoOperation();
    try {
      if (_collectionRedoSteps.isEmpty) {
        throw StateError('no collection operation to redo');
      }
      final externalMutationGeneration =
          _collectionUndoExternalMutationGeneration;
      final step = _collectionRedoSteps.removeLast();
      final rename = step.actions.any((action) => action.fieldRename != null);
      if (!rename) {
        _collectionUndoStepCounter++;
        if (step.noteUpdate != null) _noteUpdateUndoCounter++;
      }
      try {
        await _replayCollectionOperation(() async {
          for (final action in step.actions) {
            await _applyCollectionUndoAction(action, undo: false);
          }
        }, exactFieldRename: rename);
      } catch (_) {
        if (externalMutationGeneration ==
            _collectionUndoExternalMutationGeneration) {
          _collectionRedoSteps.add(step);
        }
        rethrow;
      }
      if (rename) {
        _collectionUndoStepCounter++;
        if (step.noteUpdate != null) _noteUpdateUndoCounter++;
      }
      if (externalMutationGeneration ==
          _collectionUndoExternalMutationGeneration) {
        step.counter = _collectionUndoStepCounter;
        _collectionUndoSteps.add(step);
      }
      _collectionUndoGeneration++;
      if (rename) {
        await _flushFieldRenameReplay();
      } else {
        await _flushAfterCommittedUndoRedo();
      }
    } finally {
      _releaseCollectionUndoOperation(operationDone);
    }
  }

  void _validatePhysicalBrowserDeleteSchema() {
    for (final table in ['notes', 'cards', 'revlog', 'col']) {
      if (!_database
          .select('PRAGMA table_info($table)')
          .any((column) => (column['pk'] as int) > 0)) {
        throw StateError('Physical Browser deletion cannot capture $table');
      }
    }
    final gravesHasKey = _database
        .select('PRAGMA table_info(graves)')
        .any((column) => (column['pk'] as int) > 0);
    if (gravesHasKey && !canCaptureEmptyCardDeletionGraves) {
      throw StateError('Unsupported keyed graves schema');
    }
  }

  /// The session covers a keyed graves table as ordinary physical rows. For
  /// an unkeyed legacy table, only newly inserted typed graves supplement
  /// that changeset. Existing graves must be left untouched.
  void _validateCapturedBrowserGraves(
    List<CollectionUndoChange> changes, {
    required bool undo,
  }) {
    if (changes.isNotEmpty && canCaptureEmptyCardDeletionGraves) {
      throw StateError('Keyed graves are already in the changeset');
    }
    final seen = <(Int64, int)>{};
    for (final change in changes) {
      final values = change.after;
      if (change.table != 'graves' ||
          change.variant != CollectionUndoChangeVariant.graveAdded ||
          change.operation != SqliteUpdateKind.insert ||
          change.before != null ||
          values == null ||
          values.length != 3 ||
          values[0] is! Int64 ||
          (values[1] != 0 && values[1] != 1) ||
          values[2] != -1) {
        throw StateError('Unsupported physical deletion grave');
      }
      final objectId = values[0] as Int64;
      final type = values[1] as int;
      if (!seen.add((objectId, type))) {
        throw StateError('Duplicate physical deletion grave');
      }
      final rows = _database.select(
        'SELECT usn FROM graves WHERE oid=? AND type=?',
        [_toSqlInt64(objectId), type],
      );
      if (undo
          ? rows.length != 1 || rows.single['usn'] != -1
          : rows.isNotEmpty) {
        throw StateError('Physical deletion grave changed');
      }
    }
  }

  // Changed MID, insertion and deletion are identity changes. For SQLite
  // UPDATE changesets an unchanged column is omitted (null on both sides);
  // the old primary-key value is present even when the new one is omitted.
  // Use actual typed changes from the journal, not a global history counter,
  // and leave the existing callback/changeset replay semantics untouched.
  // Actual field-table operations and type insert/remove/kind changes
  // invalidate only the corresponding stored type token. Use the raw SQLite
  // operation iterator rather than derived user-facing disclosure rows.
  void _invalidateFieldStructureReplayIdentities(_CollectionUndoAction action) {
    if (_fieldStructureIdentities.isEmpty) return;
    final changeset = action.redoChangeset ?? action.undoChangeset;
    if (changeset == null) return;
    try {
      _visitFieldRenameChangeset(changeset, (change) {
        if (change.table != 'fields' && change.table != 'notetypes') return;
        final table = change.table;
        final columns = _database.select('PRAGMA main.table_xinfo($table)');
        final id = table == 'fields' ? 'ntid' : 'id';
        final expected = columns.indexWhere((column) => column['name'] == id);
        if (expected < 0 || columns[expected]['pk'] != 1) {
          throw StateError('Unidentifiable field history primary key.');
        }
        Object? at(List<Object?>? values, int index) =>
            values != null && index >= 0 && index < values.length
            ? values[index]
            : null;
        if (table == 'notetypes' &&
            change.operation == SqliteUpdateKind.update) {
          final index = columns.indexWhere(
            (column) => column['name'] == 'config',
          );
          if (index < 0) throw StateError('Missing type history config.');
          final old = at(change.oldValues, index);
          final fresh = at(change.newValues, index);
          if (old == null && fresh == null) return;
          if (old is Uint8List &&
              fresh is Uint8List &&
              protoNotetype.Notetype_Config.fromBuffer(old).kind ==
                  protoNotetype.Notetype_Config.fromBuffer(fresh).kind) {
            return;
          }
        }
        final keys = [
          at(change.oldValues, expected),
          at(change.newValues, expected),
        ].where((value) => value != null).toList();
        if (keys.isEmpty ||
            keys.any(
              (value) => value is! int && value is! BigInt && value is! Int64,
            )) {
          throw StateError('Unidentifiable field history type ID.');
        }
        for (final key in keys) {
          _invalidateFieldStructureIdentity(
            key is Int64 ? key : _readInt64(key),
          );
        }
      });
    } on Object {
      // Iterator and finalize failures also invalidate uncertain identity.
      // Preserve the existing history replay semantics.
      _fieldStructureIdentities.clear();
    }
  }

  void _invalidateOrdinaryNoteReplayIdentities(_CollectionUndoAction action) {
    if (_ordinaryNoteIdentities.isEmpty) return;
    for (final change in action.changes) {
      if (change.table != 'notes' ||
          change.kind != CollectionUndoChangeKind.note) {
        continue;
      }
      final idIndex = change.columns.indexOf('id');
      final midIndex = change.columns.indexOf('mid');
      final guidIndex = change.columns.indexOf('guid');
      Object? cell(List<Object?>? values, int index) =>
          values != null && index >= 0 && index < values.length
          ? values[index]
          : null;
      final changedIdentity =
          change.operation != SqliteUpdateKind.update ||
          midIndex < 0 ||
          guidIndex < 0 ||
          cell(change.before, midIndex) != cell(change.after, midIndex) ||
          cell(change.before, guidIndex) != cell(change.after, guidIndex);
      if (!changedIdentity) continue;
      final id = cell(change.before, idIndex) ?? cell(change.after, idIndex);
      if (id is int || id is BigInt || id is Int64) {
        _invalidateOrdinaryNoteIdentity(id is Int64 ? id : _readInt64(id));
      } else {
        // An unidentifiable actual note identity change cannot authorize
        // reuse of any old receipt. Do not synthesize IDs or alter history.
        _ordinaryNoteIdentities.clear();
      }
    }
  }

  _OrdinaryNoteSideRows _verifyOrdinaryReplayBoundary(
    Int64 id,
    Int64 mid,
    _OrdinaryNoteReplayChange pair, {
    required bool undo,
    required bool afterApply,
    _OrdinaryNoteSideRows? prior,
  }) {
    final useBefore = undo == afterApply;
    final expected = useBefore ? pair.before : pair.after;
    final cards = useBefore ? pair.beforeCards : pair.afterCards;
    final expectedSide = useBefore ? pair.beforeSideRows : pair.afterSideRows;
    final current = _ordinaryNoteRaw(id, mid);
    if (!current.sameFields(expected) ||
        jsonEncode(current.row) != jsonEncode(expected.row) ||
        !_ordinaryCardHistory(id).sameAs(cards)) {
      throw StateError('Ordinary note history source or result changed.');
    }
    final side = _ordinaryNoteSideRows(touchedTags: pair.step.addedTags);
    final colChanged =
        jsonEncode(pair.beforeSideRows.col) !=
        jsonEncode(pair.afterSideRows.col);
    final configChanged =
        jsonEncode(pair.beforeSideRows.config) !=
        jsonEncode(pair.afterSideRows.config);
    if (jsonEncode(side.tags) != jsonEncode(expectedSide.tags) ||
        (colChanged && jsonEncode(side.col) != jsonEncode(expectedSide.col)) ||
        (configChanged &&
            jsonEncode(side.config) != jsonEncode(expectedSide.config))) {
      throw StateError('Ordinary note history side-table row changed.');
    }
    if (prior != null &&
        (prior.otherTagCount != side.otherTagCount ||
            prior.otherTagDigest != side.otherTagDigest ||
            (!colChanged && jsonEncode(prior.col) != jsonEncode(side.col)) ||
            (!configChanged &&
                jsonEncode(prior.config) != jsonEncode(side.config)))) {
      throw StateError(
        'Ordinary note replay changed unrelated side-table rows.',
      );
    }
    return side;
  }

  void _replayExactFieldRename(
    _FieldRenameReplay change, {
    required bool undo,
  }) {
    _verifyFieldRenameSchema();
    final before = undo ? change.after : change.before;
    final after = undo ? change.before : change.after;
    final colBefore = undo ? change.colAfter : change.colBefore;
    final colAfter = undo ? change.colBefore : change.colAfter;
    if (!_templateEditorRaw(change.id).sameAs(before) ||
        jsonEncode(_fieldRenameCol()) != jsonEncode(colBefore)) {
      throw StateError('The field rename history no longer matches its rows.');
    }
    final session = _createFieldRenameSession();
    try {
      _invalidateFieldStructureIdentity(change.id);
      // sqlite3.applyTo does not expose every return code. The actual
      // physical postimage and a fresh all-twelve-table Session prove its
      // actual effect, including omitted/extra/partial operations.
      (undo ? change.inverse : change.forward).applyTo(_database);
      if (!_templateEditorRaw(change.id).sameAs(after) ||
          jsonEncode(_fieldRenameCol()) != jsonEncode(colAfter)) {
        throw StateError('Field rename replay did not restore the exact rows.');
      }
      final actual = session.changeset();
      final keys = _verifyFieldRenameChangeset(
        actual,
        before,
        after,
        colBefore,
        colAfter,
      );
      if (keys.length != change.changedKeys.length ||
          !keys.containsAll(change.changedKeys)) {
        throw StateError(
          'Field rename replay changed unexpected row identities.',
        );
      }
    } finally {
      session.delete();
    }
  }

  Future<void> _applyCollectionUndoAction(
    _CollectionUndoAction action, {
    required bool undo,
  }) async {
    _invalidateOrdinaryNoteReplayIdentities(action);
    _invalidateFieldStructureReplayIdentities(action);
    final rename = action.fieldRename;
    if (rename != null) {
      if (_database.autocommit ||
          _collectionUndoOperationDone == null ||
          !identical(Zone.current[_collectionUndoOperationZoneKey], this) ||
          action.undo != null ||
          action.redo != null ||
          action.undoChangeset != null ||
          action.redoChangeset != null ||
          action.ordinaryNoteChangesets != null ||
          action.ordinaryNoteUpdate != null ||
          action.physicalBrowserGraves != null) {
        throw StateError(
          'Field rename replay requires its own captured transaction.',
        );
      }
      _replayExactFieldRename(rename, undo: undo);
      return;
    }
    final exact = action.ordinaryNoteChangesets;
    if (exact != null) {
      final update = action.ordinaryNoteUpdate;
      if (update == null ||
          exact.isEmpty ||
          action.undo != null ||
          action.redo != null ||
          action.undoChangeset != null ||
          action.redoChangeset != null ||
          action.physicalBrowserGraves != null ||
          _database.autocommit ||
          _collectionUndoOperationDone == null ||
          !identical(Zone.current[_collectionUndoOperationZoneKey], this)) {
        throw StateError(
          'Ordinary note replay requires its exact transaction.',
        );
      }
      final id = update.before.id;
      _verifyOrdinaryNoteWriteSchema();
      _invalidateOrdinaryNoteIdentity(id);
      final expected = undo ? exact.first.before : exact.last.after;
      final expectedCards = undo
          ? exact.first.beforeCards
          : exact.last.afterCards;
      final rawMid = _ordinaryCell(expected, 'mid');
      if (rawMid.first != 'integer') {
        throw StateError('Ordinary note replay has no type identity.');
      }
      final mid = Int64.parseInt(utf8.decode(_templateUnhex(rawMid.last)));
      // Ensure the physical table shapes are still appropriate before
      // letting SQLite apply its own exact changesets.
      _ordinaryNoteRaw(id, mid);
      _ordinaryCardHistory(id);
      for (final pair in undo ? exact.reversed : exact) {
        // package:sqlite3 3.9.1's applyTo returns void and does not surface
        // every sqlite3changeset_apply result code. Check each physical
        // touched value before and after the real attempt, not merely the
        // overall chain. A failed or silently skipped pair must roll back
        // the outer transaction including every earlier pair.
        final sideBefore = _verifyOrdinaryReplayBoundary(
          id,
          mid,
          pair,
          undo: undo,
          afterApply: false,
        );
        (undo ? pair.inverse : pair.forward).applyTo(_database);
        _verifyOrdinaryReplayBoundary(
          id,
          mid,
          pair,
          undo: undo,
          afterApply: true,
          prior: sideBefore,
        );
      }
      final observed = _ordinaryNoteRaw(id, mid);
      final col = _database.select('SELECT mod FROM main.col');
      final expectedMod = undo
          ? update.collectionMtimeBefore
          : update.collectionMtimeAfter;
      final expectedConfig = undo
          ? update.nextCardPositionConfigBefore
          : update.nextCardPositionConfigAfter;
      if (!observed.sameFields(expected) ||
          jsonEncode(observed.row) != jsonEncode(expected.row) ||
          !_ordinaryCardHistory(id).sameAs(expectedCards) ||
          col.length != 1 ||
          _readInt64(col.single.columnAt(0)) != expectedMod ||
          !_sameExistingNoteUpdateConfigSnapshot(
            _readExistingNoteUpdateConfigSnapshot('nextPos'),
            expectedConfig,
          )) {
        throw StateError(
          'Ordinary note replay did not restore its exact physical rows.',
        );
      }
      for (final tag in update.addedTags) {
        final rows = _database.select(
          'SELECT typeof(tag),hex(CAST(tag AS BLOB)),typeof(usn),usn,'
          'typeof(collapsed),collapsed FROM main.tags WHERE tag COLLATE BINARY=?',
          [tag],
        );
        if (undo
            ? rows.isNotEmpty
            : rows.length != 1 ||
                  jsonEncode(rows.single.values.toList()) !=
                      jsonEncode([
                        'text',
                        _templateHex(utf8.encode(tag)),
                        'integer',
                        -1,
                        'integer',
                        1,
                      ])) {
          throw StateError(
            'Ordinary note replay did not restore its exact added tags.',
          );
        }
      }
      return;
    }
    final physicalGraves = action.physicalBrowserGraves;
    if (physicalGraves != null) {
      _validatePhysicalBrowserDeleteSchema();
      _validateCapturedBrowserGraves(physicalGraves, undo: undo);
      final changeset = undo ? action.undoChangeset : action.redoChangeset;
      if (changeset == null || changeset.isEmpty) {
        throw StateError('Physical Browser deletion inverse unavailable');
      }
      // Restore the exact SQLite rows, not model projections. In particular
      // imported note flags/data/raw tags and card data are not reconstructed.
      changeset.applyTo(_database);
      for (final change in physicalGraves) {
        final values = change.after!;
        final oid = _toSqlInt64(values[0] as Int64);
        final type = values[1] as int;
        if (undo) {
          _database.execute(
            'DELETE FROM graves WHERE oid=? AND type=? AND usn=-1',
            [oid, type],
          );
        } else {
          _database.execute(
            'INSERT INTO graves (oid,type,usn) VALUES (?,?,-1)',
            [oid, type],
          );
        }
        if (_database.select('SELECT changes()').single.columnAt(0) != 1) {
          throw StateError(
            'Physical deletion grave replay affected unexpected rows',
          );
        }
      }
      _validateCapturedBrowserGraves(physicalGraves, undo: !undo);
      return;
    }
    // Explicit actions may include state outside captured SQLite tables
    // (such as the current deck selection). They define the complete logical
    // replay when supplied; changesets are the automatic fallback.
    final callback = undo ? action.undo : action.redo;
    if (callback != null) {
      await callback();
      return;
    }
    final changeset = undo ? action.undoChangeset : action.redoChangeset;
    if (changeset != null) {
      changeset.applyTo(_database);
      return;
    }
    throw StateError(
      undo
          ? 'collection undo entry has no inverse'
          : 'collection redo entry has no forward action',
    );
  }

  Future<void> _flushAfterCommittedUndoRedo({
    bool surfaceFailure = false,
  }) async {
    try {
      await _flush();
    } on Object {
      // SQLite has already committed and history has advanced. Retry once,
      // then leave the committed undo/redo outcome reachable to its caller.
      try {
        await flushPendingWrites();
      } on Object {
        if (surfaceFailure) rethrow;
        // As with deck removal, a persistent driver failure must not make a
        // committed collection operation look like it was rolled back.
      }
    }
  }

  /// Removes a deck and its descendants using Anki Core's deck removal rules.
  ///
  /// Cards in normal decks and notes left without cards are deleted. Cards in
  /// filtered decks are returned to their original deck and scheduling state.
  /// The operation is atomic and participates in the collection undo history.
  Future<DeckRemovalResult> removeDeckAndChildren(
    Int64 deckId, {
    String defaultDeckName = 'Default',
    Set<Int64>? expectedDeckIds,
    String? expectedDeckName,
    bool? expectedFiltered,
  }) async {
    final expectedIds = expectedDeckIds == null
        ? null
        : Set<Int64>.of(expectedDeckIds);
    late Deck target;
    late List<Deck> decks;
    late int now;
    late Int64 afterMtime;
    late Int64 beforeMtime;
    late bool currentDeckWasDeleted;
    final cardsToDelete = <Card>[];
    final cardsToReturn = <Card>[];
    final revlogs = <RevlogEntry>[];
    // Snapshot the exact stored values rather than normalizing them through
    // Note, which omits legacy flags/data and can re-encode cached fields.
    const noteColumns = [
      'id',
      'guid',
      'mid',
      'mod',
      'usn',
      'tags',
      'flds',
      'sfld',
      'csum',
      'flags',
      'data',
    ];
    final noteColumnSql = noteColumns.join(', ');
    final noteValuesSql = List.filled(noteColumns.length, '?').join(', ');
    final deletedNoteRows = <NoteId, List<Object?>>{};
    final cardGraves = <Int64, bool>{};
    final noteGraves = <Int64, bool>{};
    final auxConfigRows = <Map<String, Object?>>[];
    final decksToRemove = <Deck>[];
    final deckGraves = <Int64, bool>{};
    late List<Map<String, Object?>> currentDeckConfig;

    var committed = false;
    var prepared = false;
    var persistenceWarning = false;
    var committedUndoGeneration = 0;
    try {
      committed = await runUndoableCollectionOperation(
        operation: CollectionUndoOperation.deleteDeck,
        captureSqlChanges: true,
        prepare: () async {
          final currentTarget = _deckStorage.getDeck(deckId);
          if (currentTarget == null) {
            throw StateError('deck not found: $deckId');
          }
          target = currentTarget;
          decks = _deckStorage.deckWithChildren(deckId);
          // Consent applies to this exact subtree, not whatever descendants
          // happen to exist when deletion eventually gets the transaction.
          final actualIds = decks.map((deck) => deck.id).toSet();
          if ((expectedIds != null &&
                  (actualIds.length != expectedIds.length ||
                      !actualIds.containsAll(expectedIds))) ||
              (expectedDeckName != null &&
                  target.name.replaceAll('\x1f', '::') != expectedDeckName) ||
              (expectedFiltered != null &&
                  (target.kind is FilteredDeckKind) != expectedFiltered)) {
            throw StateError('The deck changed before deletion.');
          }
          now = DateTime.now().toUtc().millisecondsSinceEpoch;
          afterMtime = Int64(now);
          beforeMtime = collectionModifiedAt;
          currentDeckWasDeleted = decks.any((deck) => deck.id == currentDeckId);
          currentDeckConfig = _database.select(
            'SELECT key AS entry_key, usn AS entry_usn, '
            'mtime_secs AS entry_mtime_secs, val AS entry_val '
            'FROM config WHERE key = ?',
            ['curDeck'],
          );
          for (final deck in decks) {
            decksToRemove.add(Deck.fromProto(deck.toProto()));
            if (deck.id != Int64.ONE) {
              deckGraves[deck.id] = hasDeckDeletionGrave(deck.id);
            }
            final rows = _database.select(
              'SELECT id, nid, did, ord, cast(mod AS integer), usn, type, queue, '
              'due, cast(ivl AS integer), factor, reps, lapses, left, odue, odid, '
              'flags, data FROM cards WHERE did = ?',
              [_toSqlInt64(deck.id)],
            );
            final deckCards = rows.map(_cardFromRow).toList(growable: false);
            if (deck.kind is FilteredDeckKind) {
              cardsToReturn.addAll(deckCards);
            } else {
              cardsToDelete.addAll(deckCards);
              for (final card in deckCards) {
                revlogs.addAll(_revlogStorage.getRevlogEntriesForCard(card.id));
                cardGraves[card.id] = hasDeletionGrave(card.id, note: false);
              }
            }
            final prefix = '_deck_${deck.id}_';
            auxConfigRows.addAll(
              _database.select(
                'SELECT key AS entry_key, usn AS entry_usn, '
                'mtime_secs AS entry_mtime_secs, val AS entry_val '
                'FROM config WHERE substr(key, 1, length(?)) = ?',
                [prefix, prefix],
              ),
            );
          }
          final deletedNoteIds = cardsToDelete
              .map((card) => card.noteId)
              .toSet();
          final cardsByNote = await cardsOfNotes(deletedNoteIds);
          final deletedCardIds = cardsToDelete.map((card) => card.id).toSet();
          final orphanedNoteIds = [
            for (final id in deletedNoteIds)
              if ((cardsByNote[id] ?? const <Card>[]).every(
                (card) => deletedCardIds.contains(card.id),
              ))
                id,
          ];
          for (var start = 0; start < orphanedNoteIds.length; start += 500) {
            final chunk = orphanedNoteIds.skip(start).take(500).toList();
            final placeholders = List.filled(chunk.length, '?').join(', ');
            final rows = _database.select(
              'SELECT $noteColumnSql FROM notes WHERE id IN ($placeholders)',
              chunk.map(_toSqlInt64).toList(growable: false),
            );
            for (final row in rows) {
              final id = _readInt64(row.columnAt(0));
              deletedNoteRows[id] = List<Object?>.generate(
                noteColumns.length,
                row.columnAt,
                growable: false,
              );
              noteGraves[id] = hasDeletionGrave(id, note: true);
            }
          }
          prepared = true;
          return true;
        },
        apply: () async {
          for (final card in cardsToReturn) {
            await addOrUpdateCard(_cardRestoredFromFilteredDeck(card));
          }
          for (final entry in revlogs) {
            _revlogStorage.removeRevlogEntry(entry.id);
          }
          for (final card in cardsToDelete) {
            await removeCard(card.id);
            addDeletionGrave(card.id, note: false);
          }
          for (final noteId in deletedNoteRows.keys) {
            await removeNote(noteId);
            addDeletionGrave(noteId, note: true);
          }
          for (final deck in decks) {
            final prefix = '_deck_${deck.id}_';
            _database.execute(
              'DELETE FROM config WHERE substr(key, 1, length(?)) = ?',
              [prefix, prefix],
            );
            if (deck.id == Int64.ONE) {
              final reset = Deck(
                id: deck.id,
                name: defaultDeckName,
                mtimeSecs: Int64(now ~/ 1000),
                usn: -1,
                common: deck.common,
                kind: deck.kind,
              );
              _deckStorage.updateDeck(reset);
            } else {
              _deckStorage.removeDeck(deck.id);
              addDeckDeletionGrave(deck.id);
            }
          }
          if (currentDeckWasDeleted) await selectDeck(Int64.ONE);
          _database.execute('UPDATE col SET mod = ?', [
            _toSqlInt64(afterMtime),
          ]);
        },
        undo: () async {
          if (currentDeckConfig.isEmpty) {
            _database.execute('DELETE FROM config WHERE key = ?', ['curDeck']);
          } else {
            final row = currentDeckConfig.single;
            _database.execute(
              'INSERT OR REPLACE INTO config (key, usn, mtime_secs, val) '
              'VALUES (?, ?, ?, ?)',
              [
                row['entry_key'],
                row['entry_usn'],
                row['entry_mtime_secs'],
                row['entry_val'],
              ],
            );
          }
          for (final row in auxConfigRows) {
            _database.execute(
              'INSERT OR REPLACE INTO config (key, usn, mtime_secs, val) '
              'VALUES (?, ?, ?, ?)',
              [
                row['entry_key'],
                row['entry_usn'],
                row['entry_mtime_secs'],
                row['entry_val'],
              ],
            );
          }
          for (final deck in decksToRemove) {
            _deckStorage.addOrUpdateDeckWithExistingId(deck);
            if (deck.id != Int64.ONE && deckGraves[deck.id] != true) {
              removeDeckDeletionGrave(deck.id);
            }
          }
          for (final card in cardsToReturn) {
            await addOrUpdateCard(card);
          }
          for (final entry in deletedNoteRows.entries) {
            _invalidateOrdinaryNoteIdentity(entry.key);
            _database.execute(
              'INSERT INTO notes ($noteColumnSql) VALUES ($noteValuesSql)',
              entry.value,
            );
            if (noteGraves[entry.key] != true) {
              removeDeletionGrave(entry.key, note: true);
            }
          }
          for (final card in cardsToDelete) {
            await addOrUpdateCard(card);
            if (cardGraves[card.id] != true) {
              removeDeletionGrave(card.id, note: false);
            }
          }
          for (final entry in revlogs) {
            restoreRevlogEntry(entry);
          }
          restoreCollectionModifiedAt(beforeMtime);
        },
        redo: () async {
          for (final card in cardsToReturn) {
            await addOrUpdateCard(_cardRestoredFromFilteredDeck(card));
          }
          for (final entry in revlogs) {
            _revlogStorage.removeRevlogEntry(entry.id);
          }
          for (final card in cardsToDelete) {
            await removeCard(card.id);
            addDeletionGrave(card.id, note: false);
          }
          for (final noteId in deletedNoteRows.keys) {
            await removeNote(noteId);
            addDeletionGrave(noteId, note: true);
          }
          for (final deck in decks) {
            final prefix = '_deck_${deck.id}_';
            _database.execute(
              'DELETE FROM config WHERE substr(key, 1, length(?)) = ?',
              [prefix, prefix],
            );
            if (deck.id == Int64.ONE) {
              _deckStorage.updateDeck(
                Deck(
                  id: deck.id,
                  name: defaultDeckName,
                  mtimeSecs: Int64(now ~/ 1000),
                  usn: -1,
                  common: deck.common,
                  kind: deck.kind,
                ),
              );
            } else {
              _deckStorage.removeDeck(deck.id);
              addDeckDeletionGrave(deck.id);
            }
          }
          if (currentDeckWasDeleted) await selectDeck(Int64.ONE);
          restoreCollectionModifiedAt(afterMtime);
        },
        collectAdditionalChanges: () => [
          for (final deck in decks)
            if (deck.id != Int64.ONE && deckGraves[deck.id] != true)
              CollectionUndoChange.graveAdded(
                kind: CollectionUndoChangeKind.deck,
                objectId: deck.id,
                graveType: 2,
              ),
          for (final card in cardsToDelete)
            if (cardGraves[card.id] != true)
              CollectionUndoChange.graveAdded(
                kind: CollectionUndoChangeKind.card,
                objectId: card.id,
                graveType: 0,
              ),
          for (final noteId in deletedNoteRows.keys)
            if (noteGraves[noteId] != true)
              CollectionUndoChange.graveAdded(
                kind: CollectionUndoChangeKind.note,
                objectId: noteId,
                graveType: 1,
              ),
        ],
        onCommitted: (generation) => committedUndoGeneration = generation,
      );
    } catch (error, stackTrace) {
      if (!prepared) Error.throwWithStackTrace(error, stackTrace);
      final applied =
          decks.every(
            (deck) => deck.id == Int64.ONE
                ? _deckStorage.getDeck(deck.id)?.name == defaultDeckName
                : _deckStorage.getDeck(deck.id) == null,
          ) &&
          cardsToDelete.every(
            (card) => _database.select('SELECT 1 FROM cards WHERE id = ?', [
              _toSqlInt64(card.id),
            ]).isEmpty,
          ) &&
          deletedNoteRows.keys.every(
            (noteId) => _database.select('SELECT 1 FROM notes WHERE id = ?', [
              _toSqlInt64(noteId),
            ]).isEmpty,
          ) &&
          _readInt64(_database.select('SELECT mod FROM col').single['mod']) ==
              afterMtime;
      if (!applied || !_database.autocommit) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      // A flush can fail after SQLite commits. Retry persistence once after
      // reconciling the collection rows; never report a rollback in that case.
      try {
        await flushPendingWrites();
      } on Object {
        persistenceWarning = true;
      }
      committed = true;
    }
    // A Web driver may fail after SQLite committed. The operation and history
    // remain committed in that case; callers reconcile from the collection.
    if (!committed) throw StateError('deck removal was not committed');
    return DeckRemovalResult(
      deckName: target.name,
      cardsDeleted: cardsToDelete.length,
      collectionUndoGeneration: committedUndoGeneration,
      persistenceWarning: persistenceWarning,
    );
  }

  /// Unburies buried cards in [deckId] and all of its child decks.
  ///
  /// Queue restoration follows Core's card-type/due rule and does not touch
  /// suspended or otherwise active cards. The snapshots are retained as one
  /// undoable collection operation. A post-commit flush failure is reconciled
  /// as a committed result, like deck removal.
  Future<DeckUnburyResult> unburyDeck(Int64 deckId) async {
    final target = _deckStorage.getDeck(deckId);
    if (target == null) throw StateError('deck not found: $deckId');

    var deckIds = <Int64>[];
    var cardsBefore = <Card>[];
    var cardsAfter = <Card>[];
    var beforeMtime = Int64.ZERO;
    var afterMtime = Int64.ZERO;
    var committedUndoGeneration = collectionUndoGeneration;
    var persistenceWarning = false;
    var prepared = false;

    bool rowsMatchAfter() {
      for (final expected in cardsAfter) {
        final rows = _database.select(
          'SELECT id, nid, did, ord, cast(mod AS integer), usn, type, queue, '
          'due, cast(ivl AS integer), factor, reps, lapses, left, odue, odid, '
          'flags, data FROM cards WHERE id = ?',
          [_toSqlInt64(expected.id)],
        );
        if (rows.isEmpty || _cardFromRow(rows.single).queue != expected.queue) {
          return false;
        }
      }
      return collectionModifiedAt == afterMtime;
    }

    try {
      final changed = await runUndoableCollectionOperation(
        operation: CollectionUndoOperation.unburyCards,
        captureSqlChanges: true,
        prepare: () async {
          final current = _deckStorage.getDeck(deckId);
          if (current == null) throw StateError('deck not found: $deckId');
          deckIds = _deckStorage.deckIdWithChildren(current);
          if (deckIds.isEmpty) return false;
          final placeholders = List.filled(deckIds.length, '?').join(', ');
          final rows = _database.select(
            'SELECT id, nid, did, ord, cast(mod AS integer), usn, type, queue, '
            'due, cast(ivl AS integer), factor, reps, lapses, left, odue, odid, '
            'flags, data FROM cards WHERE did IN ($placeholders) AND queue IN (?, ?) '
            'ORDER BY id',
            [
              ...deckIds.map(_toSqlInt64),
              CardQueue.schedBuried.value,
              CardQueue.userBuried.value,
            ],
          );
          cardsBefore = rows.map(_cardFromRow).toList(growable: false);
          if (cardsBefore.isEmpty) return false;
          final now =
              _nowMillis?.call() ??
              DateTime.now().toUtc().millisecondsSinceEpoch;
          beforeMtime = collectionModifiedAt;
          afterMtime = Int64(now);
          final cardMtimeSecs = Int64(now ~/ 1000);
          cardsAfter = cardsBefore
              .map(
                (card) => _copyCardWithQueue(
                  card,
                  queue: _queueAfterUnbury(card),
                  mtimeSecs: cardMtimeSecs,
                  usn: -1,
                ),
              )
              .toList(growable: false);
          prepared = true;
          return true;
        },
        apply: () async {
          for (final card in cardsAfter) {
            await updateCard(card);
          }
          restoreCollectionModifiedAt(afterMtime);
        },
        undo: () async {
          for (final card in cardsBefore) {
            await updateCard(card);
          }
          restoreCollectionModifiedAt(beforeMtime);
        },
        redo: () async {
          for (final card in cardsAfter) {
            await updateCard(card);
          }
          restoreCollectionModifiedAt(afterMtime);
        },
        onCommitted: (generation) => committedUndoGeneration = generation,
      );
      if (!changed) {
        return DeckUnburyResult(
          deckName: target.name,
          cardsUnburied: 0,
          collectionUndoGeneration: collectionUndoGeneration,
        );
      }
    } catch (error, stackTrace) {
      if (!prepared) Error.throwWithStackTrace(error, stackTrace);
      if (!_database.autocommit || !rowsMatchAfter()) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      try {
        await flushPendingWrites();
      } on Object {
        persistenceWarning = true;
      }
    }

    return DeckUnburyResult(
      deckName: target.name,
      cardsUnburied: cardsAfter.length,
      collectionUndoGeneration: committedUndoGeneration,
      persistenceWarning: persistenceWarning,
    );
  }

  /// Returns cards from exactly [deckId] to their home decks using Core's
  /// filtered-deck queue restoration rules, as one undoable collection change.
  Future<FilteredDeckEmptyResult> emptyFilteredDeck(Int64 deckId) async {
    final target = _deckStorage.getDeck(deckId);
    if (target == null) throw StateError('deck not found: $deckId');
    if (target.kind is! FilteredDeckKind) {
      throw StateError('filtered deck required: $deckId');
    }

    var cardsBefore = <Card>[];
    var cardsAfter = <Card>[];
    var beforeMtime = Int64.ZERO;
    var afterMtime = Int64.ZERO;
    var committedUndoGeneration = collectionUndoGeneration;
    var persistenceWarning = false;
    var prepared = false;

    bool rowsMatchAfter() {
      for (final expected in cardsAfter) {
        final rows = _database.select(
          'SELECT id, nid, did, ord, cast(mod AS integer), usn, type, queue, '
          'due, cast(ivl AS integer), factor, reps, lapses, left, odue, odid, '
          'flags, data FROM cards WHERE id = ?',
          [_toSqlInt64(expected.id)],
        );
        if (rows.isEmpty) return false;
        final actual = _cardFromRow(rows.single);
        if (actual.deckId != expected.deckId ||
            actual.queue != expected.queue ||
            actual.due != expected.due ||
            actual.originalDeckId != expected.originalDeckId ||
            actual.originalDue != expected.originalDue ||
            actual.mtimeSecs != expected.mtimeSecs ||
            actual.usn != expected.usn) {
          return false;
        }
      }
      return collectionModifiedAt == afterMtime;
    }

    try {
      final changed = await runUndoableCollectionOperation(
        operation: CollectionUndoOperation.emptyFilteredDeck,
        captureSqlChanges: true,
        prepare: () async {
          final current = _deckStorage.getDeck(deckId);
          if (current == null) throw StateError('deck not found: $deckId');
          if (current.kind is! FilteredDeckKind) {
            throw StateError('filtered deck required: $deckId');
          }
          final rows = _database.select(
            'SELECT id, nid, did, ord, cast(mod AS integer), usn, type, queue, '
            'due, cast(ivl AS integer), factor, reps, lapses, left, odue, odid, '
            'flags, data FROM cards WHERE did = ? ORDER BY id',
            [_toSqlInt64(deckId)],
          );
          cardsBefore = rows.map(_cardFromRow).toList(growable: false);
          if (cardsBefore.isEmpty) return false;
          final now = Int64(
            _nowMillis?.call() ?? DateTime.now().toUtc().millisecondsSinceEpoch,
          );
          beforeMtime = collectionModifiedAt;
          afterMtime = now;
          final cardMtimeSecs = Int64(now.toInt() ~/ 1000);
          cardsAfter = cardsBefore
              .map(
                (card) => _copyCardAfterEmptyFilteredDeck(
                  card,
                  mtimeSecs: cardMtimeSecs,
                ),
              )
              .toList(growable: false);
          prepared = true;
          return true;
        },
        apply: () async {
          for (final card in cardsAfter) {
            await updateCard(card);
          }
          restoreCollectionModifiedAt(afterMtime);
        },
        undo: () async {
          for (final card in cardsBefore) {
            await updateCard(card);
          }
          restoreCollectionModifiedAt(beforeMtime);
        },
        redo: () async {
          for (final card in cardsAfter) {
            await updateCard(card);
          }
          restoreCollectionModifiedAt(afterMtime);
        },
        onCommitted: (generation) => committedUndoGeneration = generation,
      );
      if (!changed) {
        return FilteredDeckEmptyResult(
          deckName: target.name,
          cardsReturned: 0,
          collectionUndoGeneration: collectionUndoGeneration,
        );
      }
    } catch (error, stackTrace) {
      if (!prepared) Error.throwWithStackTrace(error, stackTrace);
      if (!_database.autocommit || !rowsMatchAfter()) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      try {
        await flushPendingWrites();
      } on Object {
        persistenceWarning = true;
      }
    }

    return FilteredDeckEmptyResult(
      deckName: target.name,
      cardsReturned: cardsAfter.length,
      collectionUndoGeneration: committedUndoGeneration,
      persistenceWarning: persistenceWarning,
    );
  }

  /// Actual present member count; a filtered session's original deck IDs
  /// are not membership of the session being confirmed or reviewed.
  int customStudyFilteredTargetMemberCount(Int64 deckId) {
    final deck = _deckStorage.getDeck(deckId);
    if (deck == null || deck.kind is! FilteredDeckKind) {
      throw StateError('filtered Custom Study target required: $deckId');
    }
    return _database
            .select('SELECT count(1) FROM cards WHERE did = ?', [
              _toSqlInt64(deckId),
            ])
            .single
            .columnAt(0)
        as int;
  }

  /// Exact read-only fingerprint for a filtered deck replacement confirmation.
  /// Includes the physical deck row, schema column order and every actual
  /// member card row (did, not home odid). Text/BLOB bytes are obtained by SQL
  /// hex rather than through a lossy Dart text decoder; integer values use
  /// Int64 and REAL values retain their IEEE bits.
  String customStudyFilteredTargetFingerprint(Int64 deckId) {
    final deck = _deckStorage.getDeck(deckId);
    if (deck == null || deck.kind is! FilteredDeckKind) {
      throw StateError('filtered Custom Study target required: $deckId');
    }

    final snapshot = jsonEncode([
      _customStudyRawRows(('decks', 'id', deckId)),
      _customStudyRawRows(('cards', 'did', deckId)),
    ]);
    return sha256.convert(utf8.encode(snapshot)).toString();
  }

  Object _customStudyRawRows(_CustomStudyRawScope scope) {
    final (table, condition, key) = scope;
    if (!const {
      ('decks', 'id'),
      ('decks', 'name'),
      ('cards', 'id'),
      ('cards', 'did'),
      ('config', 'key'),
      ('col', 'id'),
    }.contains((table, condition))) {
      throw StateError('Unsupported Custom Study receipt scope');
    }
    final orderColumn = table == 'config' ? 'key' : 'id';
    final info = _database.select('PRAGMA table_info($table)');
    final columns = info
        .map((row) => row['name'] as String)
        .toList(growable: false);
    if (columns.isEmpty) throw StateError('Missing table: $table');
    String quote(String value) => '"${value.replaceAll('"', '""')}"';
    final projections = <String>[
      for (final column in columns) ...[
        'typeof(${quote(column)})',
        "CASE WHEN typeof(${quote(column)}) IN ('text','blob') "
            'THEN hex(CAST(${quote(column)} AS BLOB)) '
            'ELSE ${quote(column)} END',
      ],
    ];
    final rows = _database.select(
      'SELECT ${projections.join(', ')} FROM $table '
      'WHERE $condition = ? ORDER BY $orderColumn',
      [key is Int64 ? _toSqlInt64(key) : key],
    );
    return [
      info.map((row) => row.values.toList()).toList(),
      columns,
      for (final row in rows)
        [
          for (var index = 0; index < columns.length; index++)
            [
              row.columnAt(index * 2),
              switch (row.columnAt(index * 2) as String) {
                'null' => null,
                'integer' => _readInt64(row.columnAt(index * 2 + 1)).toString(),
                'text' || 'blob' => row.columnAt(index * 2 + 1) as String,
                'real' => base64Encode(
                  (ByteData(8)..setFloat64(
                        0,
                        row.columnAt(index * 2 + 1) as double,
                        Endian.big,
                      ))
                      .buffer
                      .asUint8List(),
                ),
                _ => throw StateError('Unsupported SQLite storage class'),
              },
            ],
        ],
    ];
  }

  String _customStudyRawDigest(_CustomStudyRawScope scope) => sha256
      .convert(utf8.encode(jsonEncode(_customStudyRawRows(scope))))
      .toString();

  bool _customStudyChangesCovered(
    CustomStudyTransactionReceipt receipt,
    Changeset? changeset,
  ) {
    bool incomplete(String reason) {
      receipt._coverageIssue = reason;
      return false;
    }

    if (changeset == null || receipt._before.isEmpty) {
      return incomplete('missing captured change or receipt scope');
    }
    try {
      var confirmedInsert = receipt._insertedDeckId == null;
      for (final change in changeset) {
        final keyColumn = change.table == 'config' ? 'key' : 'id';
        final columns = _collectionColumnsForTable(change.table);
        final indices = <int>[
          for (var i = 0; i < columns.length; i++)
            if (columns[i].toLowerCase() == keyColumn) i,
        ];
        if (indices.length != 1) {
          return incomplete(
            'missing or ambiguous ${change.table}.$keyColumn column',
          );
        }
        final index = indices.single;
        final key = change.oldValues?[index] ?? change.newValues?[index];
        if (key == null)
          return incomplete('unavailable ${change.table}.$keyColumn identity');
        final Object exact = keyColumn == 'key' ? key : _readInt64(key);
        if (!receipt._before.containsKey((change.table, keyColumn, exact))) {
          return incomplete('uncovered ${change.table}.$keyColumn change');
        }
        if (change.table == 'decks' && exact == receipt._insertedDeckId) {
          confirmedInsert = change.operation == SqliteUpdateKind.insert;
        }
      }
      return confirmedInsert || incomplete('new deck insertion not proven');
    } on Object {
      // An unsupported change cannot prove recovery. It must not cause a
      // misleading complete receipt or introduce a new post-commit exception.
      return incomplete('unsupported captured changeset shape');
    }
  }

  bool _verifyCustomStudyPhysicalFile() {
    final location = _openedLocation;
    final verify = _driver.verifyCustomStudyPhysicalFile;
    if (location == null ||
        location.isEmpty ||
        location == ':memory:' ||
        verify == null)
      return false;
    try {
      return verify(_database, location);
    } on Object {
      return false;
    }
  }

  CustomStudyReceiptReadback readCustomStudyReceipt(
    CustomStudyTransactionReceipt receipt,
  ) {
    if (_openedLocation == null ||
        _openedLocation.isEmpty ||
        _openedLocation == ':memory:' ||
        receipt._location != _openedLocation ||
        !receipt._complete ||
        receipt._after == null ||
        !_database.autocommit ||
        (receipt.state != CustomStudyTransactionState.sqlCommitted &&
            receipt.state !=
                CustomStudyTransactionState.persistenceConfirmed)) {
      return CustomStudyReceiptReadback.changedOrIncomplete;
    }
    try {
      for (final entry in receipt._after!.entries) {
        if (_customStudyRawDigest(entry.key) != entry.value) {
          return CustomStudyReceiptReadback.changedOrIncomplete;
        }
      }
    } on Object {
      return CustomStudyReceiptReadback.changedOrIncomplete;
    }
    if (identical(receipt._storage, this) &&
        receipt.state == CustomStudyTransactionState.persistenceConfirmed) {
      return CustomStudyReceiptReadback.confirmedCurrentPersistence;
    }
    // A different wrapper or matching location string alone proves nothing.
    // Require actual original native file connection, its completed closure,
    // and an independently opened actual native file with matching rows.
    // This establishes current physical state, not identity across replacement.
    if (!identical(receipt._storage, this) &&
        receipt._physicalFileAtBind &&
        receipt._storage?._closed == true &&
        _verifyCustomStudyPhysicalFile()) {
      return CustomStudyReceiptReadback.confirmedCurrentPersistence;
    }
    return CustomStudyReceiptReadback.matchingConnectionNotConfirmed;
  }

  /// Creates/updates a filtered deck and moves matching cards into it.
  /// Search parsing, filtering, ordering and limits run on this collection.
  Future<FilteredDeckBuildResult> buildFilteredDeck(
    protoDeck.FilteredDeckForUpdate request, {
    CustomStudyMutationAdmission? admission,
  }) async {
    final receipt = admission?.transactionReceipt;
    receipt?._bind(this);
    admission?.requireCurrent();
    if (request.config.searchTerms.isEmpty ||
        request.config.searchTerms.length > 2) {
      throw ArgumentError('filtered decks require one or two search terms');
    }
    if (request.config.searchTerms.any((term) => term.limit > 0x7fffffff)) {
      throw RangeError('filtered deck limits must fit a signed Kotlin Int');
    }
    if (request.name.trim().isEmpty) {
      throw ArgumentError.value(request.name, 'name');
    }
    final name = normalizeDeckName(request.name.trim());

    var deckId = request.id;
    final existing = deckId == Int64.ZERO ? null : _deckStorage.getDeck(deckId);
    if (deckId != Int64.ZERO && existing == null) {
      throw StateError('deck not found: $deckId');
    }
    if (existing != null && existing.kind is! FilteredDeckKind) {
      throw StateError('filtered deck required: $deckId');
    }
    final conflictingDeck = _deckStorage.getAllDecks().any(
      (deck) =>
          deck.id != deckId &&
          compareUniCase(normalizeDeckName(deck.name), name) == 0,
    );
    if (conflictingDeck) {
      throw StateError('deck name already exists: $name');
    }

    final config = request.config.deepCopy();
    for (final term in config.searchTerms) {
      term.search = searchParser.normalizeSearch(term.search);
    }
    final previousDeck = existing;
    final previousCurrentDeckId = currentDeckId;
    final cardsBefore = <String, Card>{};
    final cardsAfter = <String, Card>{};
    final beforeMtime = collectionModifiedAt;
    var afterMtime = beforeMtime;
    Deck? deckAfter;
    FilteredDeckBuildResult? result;
    await runUndoableCollectionOperation(
      operation: CollectionUndoOperation.buildFilteredDeck,
      captureSqlChanges: true,
      advanceCounterOnCommitOnly: admission != null,
      verifyBeforeCommit: admission?.requireCurrent,
      onCommitted: admission?.onCommitted,
      customStudyReceipt: receipt,
      prepare: () async {
        if (admission != null) {
          admission.requireCurrent();
          // The request was assembled outside the undo queue. Check all
          // precomputed target/undo inputs again while holding the actual
          // SQLite transaction, before reading/moving any session cards.
          final liveExisting = deckId == Int64.ZERO
              ? null
              : _deckStorage.getDeck(deckId);
          if ((existing == null) != (liveExisting == null) ||
              (existing != null &&
                  !_sameBytes(
                    existing.toProto().writeToBuffer(),
                    liveExisting!.toProto().writeToBuffer(),
                  )) ||
              currentDeckId != previousCurrentDeckId ||
              collectionModifiedAt != beforeMtime ||
              _deckStorage.getAllDecks().any(
                (deck) =>
                    deck.id != deckId &&
                    compareUniCase(normalizeDeckName(deck.name), name) == 0,
              )) {
            throw StateError('Custom Study target changed before write');
          }
          await admission.verifyBeforeWrite();
          admission.requireCurrent();
        }
        if (existing != null) {
          final rows = _database.select(
            'SELECT id FROM cards WHERE did = ? ORDER BY id',
            [_toSqlInt64(existing.id)],
          );
          final cards = await getCardsByIds(
            rows.map((row) => _readInt64(row['id'])),
          );
          admission?.requireCurrent();
          for (final card in cards) {
            cardsBefore[card.id.toString()] = card;
          }
        }
        return true;
      },
      apply: () async {
        admission?.requireCurrent();
        final targetName = name;
        receipt?._capture(this, ('config', 'key', 'curDeck'));
        receipt?._capture(this, ('col', 'id', Int64.ONE));
        final sourceId = admission?.sourceDeckId;
        if (receipt != null && sourceId != null) {
          receipt._capture(this, ('decks', 'id', sourceId));
        }
        receipt?._capture(this, (
          'decks',
          'name',
          targetName.replaceAll('::', '\u001f'),
        ));
        if (existing != null) {
          receipt?._capture(this, ('decks', 'id', existing.id));
        }
        var targetDeck = existing;
        if (targetDeck == null) {
          final now = Int64(
            (_nowMillis?.call() ??
                    DateTime.now().toUtc().millisecondsSinceEpoch) ~/
                1000,
          );
          targetDeck = _deckStorage.addDeck(
            Deck(
              name: targetName,
              mtimeSecs: now,
              usn: -1,
              common: Deck.newNormal().common,
              kind: FilteredDeckKind(config),
            ),
          );
          deckId = targetDeck.id;
          if (receipt != null) {
            // The successful new INSERT has a previously absent primary key.
            // The changeset coverage check also verifies the actual inserted ID.
            final raw = _customStudyRawRows(('decks', 'id', deckId)) as List;
            receipt._insertedDeckId = deckId;
            receipt._before[('decks', 'id', deckId)] = sha256
                .convert(utf8.encode(jsonEncode([raw[0], raw[1]])))
                .toString();
          }
        } else {
          targetDeck = Deck(
            id: targetDeck.id,
            name: targetName,
            mtimeSecs: Int64(
              (_nowMillis?.call() ??
                      DateTime.now().toUtc().millisecondsSinceEpoch) ~/
                  1000,
            ),
            usn: -1,
            common: targetDeck.common,
            kind: FilteredDeckKind(config),
          );
          _deckStorage.updateDeck(targetDeck);
        }

        // Rebuilding first returns cards already in this deck to their home queues.
        receipt?._capture(this, ('cards', 'did', deckId));
        final inDeck = await getCardsByIds(
          _database
              .select('SELECT id FROM cards WHERE did = ? ORDER BY id', [
                _toSqlInt64(deckId),
              ])
              .map((row) => Int64.parseInt(_readInt64(row['id']).toString())),
        );
        admission?.requireCurrent();
        for (final card in inDeck) {
          admission?.requireCurrent();
          cardsBefore.putIfAbsent(card.id.toString(), () => card);
          receipt?._capture(this, ('cards', 'id', card.id));
          await updateCard(_cardRestoredFromFilteredDeck(card));
          admission?.requireCurrent();
          cardsAfter[card.id.toString()] = _cardRestoredFromFilteredDeck(card);
        }

        var position = -100000;
        final searchTiming = _filteredSearchTiming();
        final movedIds = <String>{};
        for (final term in config.searchTerms) {
          admission?.requireCurrent();
          final order = _filteredOrderSql(term.order.value, searchTiming);
          final query = term.search.trim().isEmpty
              ? '-is:suspended -is:buried'
              : '(${term.search}) -is:suspended -is:buried';
          final nodes = searchParser.parse(query);
          final node = nodes.length == 1
              ? nodes.single
              : searchParser.GroupNode(nodes);
          final compiledPlan = compileSearchSqlWithSort(
            node,
            timing: searchTiming,
            sortOrder: SearchSqlSortOrder.custom(
              '$order, fnvhash(c.id, c.mod) limit ${term.limit}',
            ),
          );
          // Core's `-deck:filtered` predicate means cards currently in any
          // filtered deck; this is stored directly in cards.odid, not a deck name.
          final plan = CompiledSearchSqlWithSort(
            search: CompiledSearchSql(
              sql: compiledPlan.search.sql.replaceFirst(
                RegExp(r' order by '),
                ' and c.odid = 0 order by ',
              ),
              arguments: compiledPlan.search.arguments,
              requiredTable: compiledPlan.search.requiredTable,
            ),
            preparationSql: compiledPlan.preparationSql,
          );
          final ids = await executeSearchPlan(plan);
          admission?.requireCurrent();
          for (final bigId in ids) {
            final id = Int64.parseInt(bigId.toString());
            if (movedIds.contains(id.toString())) continue;
            final card = await getCard(id);
            admission?.requireCurrent();
            if (card == null || card.originalDeckId != Int64.ZERO) continue;
            cardsBefore.putIfAbsent(card.id.toString(), () => card);
            receipt?._capture(this, ('cards', 'id', card.id));
            movedIds.add(id.toString());
            final moved = Card.fromProto(
              card.toProto()
                ..deckId = deckId
                ..originalDeckId = card.deckId
                ..originalDue = card.due
                ..queue = config.reschedule
                    ? card.queue.value
                    : CardQueue.review.value
                // Core assigns search positions only to positive due values.
                ..due = card.due > 0 ? position : card.due
                ..usn = -1,
            );
            await updateCard(moved);
            admission?.requireCurrent();
            cardsAfter[id.toString()] = moved;
            position++;
          }
        }
        if (movedIds.isEmpty && !request.allowEmpty) {
          throw StateError('filtered deck search returned no cards');
        }
        admission?.requireCurrent();
        await selectDeck(deckId);
        admission?.requireCurrent();
        deckAfter = _deckStorage.getDeck(deckId);
        afterMtime = Int64(
          (_nowMillis?.call() ??
                  DateTime.now().toUtc().millisecondsSinceEpoch) ~/
              1000,
        );
        restoreCollectionModifiedAt(afterMtime);
        result = FilteredDeckBuildResult(
          deckId: deckId,
          cardsMoved: movedIds.length,
        );
        if (receipt != null) {
          receipt._filteredDeckId = deckId;
          receipt._cardsMoved = movedIds.length;
        }
      },
      undo: () async {
        for (final card in cardsBefore.values) {
          await updateCard(card);
        }
        if (previousDeck == null) {
          _deckStorage.removeDeck(deckId);
        } else {
          _deckStorage.addOrUpdateDeckWithExistingId(previousDeck);
        }
        await selectDeck(previousCurrentDeckId);
        restoreCollectionModifiedAt(beforeMtime);
      },
      redo: () async {
        final deck = deckAfter;
        if (deck == null) throw StateError('filtered deck redo state missing');
        _deckStorage.addOrUpdateDeckWithExistingId(deck);
        for (final card in cardsAfter.values) {
          await updateCard(card);
        }
        await selectDeck(deck.id);
        restoreCollectionModifiedAt(afterMtime);
      },
    );
    return result!;
  }

  SearchSqlTiming _filteredSearchTiming({DateTime? now}) {
    final nowMillis =
        now?.millisecondsSinceEpoch ??
        _nowMillis?.call() ??
        DateTime.now().millisecondsSinceEpoch;
    final fallbackNow = nowMillis ~/ 1000;
    late final SchedTimingToday timing;
    try {
      timing = timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(nowMillis).toLocal(),
      );
    } on Object {
      // Small in-memory test collections may not contain Core's timing rows.
      timing = SchedTimingToday(
        now: fallbackNow,
        daysElapsed: fallbackNow ~/ 86400,
        nextDayAt: (fallbackNow ~/ 86400 + 1) * 86400,
      );
    }
    return SearchSqlTiming(
      daysElapsed: timing.daysElapsed,
      now: BigInt.from(timing.now),
      learnAheadSecs: _readSearchIntConfig('collapseTime', defaultValue: 1200),
      nextDayAt: BigInt.from(timing.nextDayAt),
    );
  }

  String _filteredOrderSql(int order, SearchSqlTiming timing) {
    final now = timing.now;
    final day = timing.daysElapsed;
    final nextDay = timing.nextDayAt!;
    final fsrsEnabled = readCollectionConfig('fsrs') == true;
    return switch (order) {
      0 => '(select max(id) from revlog where cid=c.id)',
      1 => 'random()',
      2 => 'c.ivl',
      3 => 'c.ivl desc',
      4 => 'c.lapses desc',
      5 => 'n.id, c.ord',
      6 =>
        '(case when c.due > 1000000000 then c.due else (c.due - $day) * 86400 + $now end), c.ord',
      7 => 'n.id desc, c.ord asc',
      8 when fsrsEnabled =>
        "extract_fsrs_retrievability(c.data, case when c.odue != 0 then c.odue else c.due end, c.ivl, $day, $nextDay, $now) asc",
      8 => 'fnvhash(c.id, c.mod)',
      9 when fsrsEnabled =>
        "extract_fsrs_retrievability(c.data, case when c.odue != 0 then c.odue else c.due end, c.ivl, $day, $nextDay, $now) desc",
      9 => 'fnvhash(c.id, c.mod)',
      10 =>
        "extract_fsrs_relative_retrievability(c.data, case when c.odue != 0 then c.odue else c.due end, c.ivl, $day, $nextDay, $now) asc",
      _ => throw ArgumentError.value(order, 'order'),
    };
  }

  /// Restores a review log entry with its original 64-bit ID.
  void restoreRevlogEntry(RevlogEntry entry) {
    _throwIfExternalCollectionUndoOperationIsActive();
    final restored = _revlogStorage.addRevlogEntry(entry);
    if (restored == null) throw StateError('revlog ID is already in use');
  }

  /// Opens [location] through the chosen [driver] and applies collection
  /// connection pragmas before returning the database adapter.
  ///
  /// [nowMillis] overrides the clock used for generated note row IDs. It is
  /// intended for deterministic tests; callers should normally omit it.
  static Future<CollectionSqliteStorage> open({
    required CollectionSqliteDriver driver,
    required String location,
    CollectionSqliteOptions options = const CollectionSqliteOptions(),
    int Function()? nowMillis,
  }) async {
    CommonDatabase? database;
    try {
      final openedDatabase = await Future<CommonDatabase>.sync(
        () => driver.openDatabase(location),
      );
      database = openedDatabase;
      _registerCoreFieldIndexFunction(openedDatabase);
      registerProcessTextFunction(openedDatabase);
      registerFnvHashFunction(openedDatabase);
      registerCardDataFunctions(openedDatabase);
      registerFsrsVariableFunction(openedDatabase);
      registerFsrsRetrievabilityFunctions(openedDatabase);
      registerRegexFunctions(openedDatabase);
      registerUnicaseCollation(openedDatabase);
      openedDatabase.execute('pragma busy_timeout = 0');
      openedDatabase.execute('pragma locking_mode = exclusive');
      openedDatabase.execute('pragma page_size = 4096');
      openedDatabase.execute('pragma cache_size = -40960');
      openedDatabase.execute('pragma legacy_file_format = off');
      openedDatabase.execute('pragma journal_mode = wal');
      if (options.androidTempStore) {
        openedDatabase.execute('pragma temp_store = memory');
      }
      final configureConnection = options.configureConnection;
      if (configureConnection != null) {
        await Future<void>.sync(() => configureConnection(openedDatabase));
      }
      await Future<void>.sync(() => driver.flush?.call());
      return CollectionSqliteStorage._(
        openedDatabase,
        driver,
        nowMillis,
        options,
        location,
      );
    } catch (error, stackTrace) {
      try {
        database?.close();
      } catch (_) {
        // Keep the initialization failure as the observable error.
      }
      try {
        final mediaStorage = driver.mediaStorage;
        if (mediaStorage != null) {
          await Future<void>.sync(mediaStorage.close);
        }
      } catch (_) {
        // Preserve the initialization failure; callers can retry the open.
      }
      if (driver.closeDriverOnStorageClose) {
        try {
          await Future<void>.sync(() => driver.close?.call());
        } catch (_) {
          // Keep the initialization failure as the observable error.
        }
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  @override
  Future<bool> queryExists(String sql) async =>
      _database.select(sql).isNotEmpty;

  @override
  Future<int> queryInt(String sql) async =>
      _database.select(sql).first.columnAt(0) as int;

  @override
  Future<String> queryString(String sql) async =>
      _database.select(sql).first.columnAt(0) as String;

  /// Serialize the final reference scan and trash operation with note edits.
  Future<void> withStableMediaReferences(Future<void> Function() action) =>
      _withExternalCollectionMutation(action);

  // Cast before crossing the browser number boundary.
  Map<Int64, String> mediaFieldsByNote() => {
    for (final row in _database.select(
      'SELECT cast(id as text), flds FROM notes',
    ))
      Int64.parseInt(row.columnAt(0) as String): row.columnAt(1) as String,
  };

  /// Reads stored note fields for a read-only collection media report.
  List<String> noteFieldsForMediaReport() => _database
      .select('SELECT flds FROM notes')
      .map((row) => row.columnAt(0) as String)
      .toList(growable: false);

  /// Builds Core's due tree for scheduler-resolved timing and collection
  /// preferences. [daysElapsed] and [learnCutoff] are the same values Core
  /// passes to `SqliteStorage::due_counts()` for the requested timestamp.
  Future<protoDeck.DeckTreeNode> deckTree({
    required int daysElapsed,
    required int learnCutoff,
    bool browser = false,
    bool newCardsIgnoreReviewLimit = false,
    bool applyAllParentLimits = false,
  }) async {
    _requiredUnsigned(daysElapsed, 32, 'daysElapsed');
    _requiredUnsigned(learnCutoff, 32, 'learnCutoff');
    final dueCounts = <Int64, protoDeck.DeckTreeNode>{};
    final rows = _database.select(
      '''
SELECT did,
  sum(queue = 0) AS new_count,
  sum(queue = 2 AND due <= ?) AS review_count,
  sum(queue = 3 AND due <= ?) AS interday_learning,
  sum((queue = 1 AND due < ?) OR (queue = 4 AND due <= ?)) AS intraday_learning,
  count(1) AS total_cards
FROM cards
GROUP BY did
''',
      [daysElapsed, daysElapsed, learnCutoff, learnCutoff],
    );
    for (final row in rows) {
      final id = _readInt64(row['did']);
      final newCount = _requiredUnsigned(row['new_count'], 32, 'new_count');
      final reviewCount = _requiredUnsigned(
        row['review_count'],
        32,
        'review_count',
      );
      final interday = _requiredUnsigned(
        row['interday_learning'],
        32,
        'interday_learning',
      );
      final intraday = _requiredUnsigned(
        row['intraday_learning'],
        32,
        'intraday_learning',
      );
      dueCounts[id] = protoDeck.DeckTreeNode(
        deckId: id,
        newCount: newCount,
        reviewCount: reviewCount,
        learnCount: intraday + interday,
        intradayLearning: intraday,
        interdayLearningUncapped: interday,
        newUncapped: newCount,
        reviewUncapped: reviewCount,
        totalInDeck: _requiredUnsigned(row['total_cards'], 32, 'total_cards'),
      );
    }
    final orderedDecks = _deckStorage.getAllDecksInNameOrder();
    return buildCoreDeckTree(
      decksInNameOrder: orderedDecks,
      dueCountsByDeck: dueCounts,
      deckConfigs: _deckConfigStorage.getDeckConfigMap(),
      today: daysElapsed,
      defaultDeckIsEmpty: _database
          .select('SELECT 1 FROM cards WHERE did = 1 LIMIT 1')
          .isEmpty,
      browser: browser,
      newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
      applyAllParentLimits: applyAllParentLimits,
    );
  }

  /// Builds the current study deck tree using the collection's source
  /// scheduler settings and the current platform timezone.
  Future<protoDeck.DeckTreeNode> deckTreeForNow({DateTime? now}) async {
    final timing = timingTodayForNow(now: now);
    await _unburyIfDayRolledOver(timing.daysElapsed);
    final currentSecs = timing.now;
    final learnAhead = _readConfigInt('collapseTime') ?? 1200;
    return deckTree(
      daysElapsed: timing.daysElapsed,
      learnCutoff: (currentSecs + learnAhead).toUnsigned(32),
      newCardsIgnoreReviewLimit:
          _readConfigBool('newCardsIgnoreReviewLimit') ?? false,
      applyAllParentLimits: _readConfigBool('applyAllParentLimits') ?? false,
    );
  }

  /// Resolves scheduler timing from the collection's creation and rollover
  /// settings using [now] and the active platform timezone.
  SchedTimingToday timingTodayForNow({DateTime? now}) {
    final current = now ?? DateTime.now();
    final currentSecs = current.millisecondsSinceEpoch ~/ 1000;
    final metadata = _database.select('SELECT crt, conf FROM col').single;
    final creationSecs = _requiredSigned(metadata['crt'], 64, 'crt');
    final collectionConfig = _decodeJsonObjectOrEmpty(metadata['conf']);
    final schedulerVersion =
        _readOptionalConfigInt('schedVer', maxValue: 0xffffffff) ??
        _optionalJsonInt(collectionConfig['schedVer']) ??
        1;
    final rollover = schedulerVersion == 2
        ? (_readOptionalConfigInt('rollover', maxValue: 0xff) ?? 4).clamp(0, 23)
        : null;
    final creationOffset =
        _readOptionalConfigInt(
          'creationOffset',
          minValue: -0x80000000,
          maxValue: 0x7fffffff,
        ) ??
        _optionalJsonInt(collectionConfig['creationOffset']);
    final minutesWest = -current.toLocal().timeZoneOffset.inMinutes;
    final timing = schedTimingToday(
      creationSecs: creationSecs,
      currentSecs: currentSecs,
      creationUtcOffsetMinutesWest: creationOffset,
      currentUtcOffsetMinutesWest: minutesWest,
      rolloverHour: rollover,
    );
    return timing;
  }

  /// Resolves the shared day and rollover inputs used by [answerCard].
  ///
  /// Timing is resolved once, so [now], [answeredAtMillis], [daysElapsed], and
  /// [nextDayAt] all describe the same collection snapshot. The rollover
  /// duration is checked before returning because [answerCard] accepts it as a
  /// uint32.
  CollectionAnswerTiming answerTimingForNow({DateTime? now}) {
    final capturedNow = now ?? DateTime.now();
    final timing = timingTodayForNow(now: capturedNow);
    final secsUntilDayRollover = timing.nextDayAt - timing.now;
    if (secsUntilDayRollover < 0 || secsUntilDayRollover > 0xffffffff) {
      throw ArgumentError.value(
        secsUntilDayRollover,
        'secsUntilDayRollover',
        'expected a uint32 nonnegative duration',
      );
    }
    return CollectionAnswerTiming(
      now: timing.now,
      answeredAtMillis: capturedNow.millisecondsSinceEpoch,
      daysElapsed: timing.daysElapsed,
      nextDayAt: timing.nextDayAt,
      secsUntilDayRollover: secsUntilDayRollover,
    );
  }

  /// Returns Core's configured current deck, or its source default ID.
  Int64 get currentDeckId => readCollectionConfigInt64('curDeck') ?? Int64.ONE;

  /// Returns the collection modification value exactly as stored by Core.
  Int64 get collectionModifiedAt =>
      _readInt64(_database.select('SELECT mod FROM col').single['mod']);

  /// Restores the exact stored collection modification value during undo.
  void restoreCollectionModifiedAt(Int64 value) {
    _throwIfExternalCollectionUndoOperationIsActive();
    _invalidateOperationHistoryAfterSubstoreWrite();
    _database.execute('UPDATE col SET mod = ?', [_toSqlInt64(value)]);
  }

  /// Records a Core-compatible card or note deletion grave.
  void addDeletionGrave(Int64 objectId, {required bool note}) {
    _throwIfExternalCollectionUndoOperationIsActive();
    _invalidateOperationHistoryAfterSubstoreWrite();
    _database.execute(
      'INSERT OR IGNORE INTO graves (oid, type, usn) VALUES (?, ?, -1)',
      [_toSqlInt64(objectId), note ? 1 : 0],
    );
  }

  /// Reports whether the collection already has this grave before an action.
  bool hasDeletionGrave(Int64 objectId, {required bool note}) =>
      _database.select('SELECT 1 FROM graves WHERE oid = ? AND type = ?', [
        _toSqlInt64(objectId),
        note ? 1 : 0,
      ]).isNotEmpty;

  /// Removes a deletion grave when an operation is undone.
  void removeDeletionGrave(Int64 objectId, {required bool note}) {
    _throwIfExternalCollectionUndoOperationIsActive();
    _invalidateOperationHistoryAfterSubstoreWrite();
    _database.execute('DELETE FROM graves WHERE oid = ? AND type = ?', [
      _toSqlInt64(objectId),
      note ? 1 : 0,
    ]);
  }

  /// Records a deleted deck using Core's distinct deck-grave type.
  void addDeckDeletionGrave(Int64 deckId) {
    _throwIfExternalCollectionUndoOperationIsActive();
    _invalidateOperationHistoryAfterSubstoreWrite();
    _database.execute(
      'INSERT OR IGNORE INTO graves (oid, type, usn) VALUES (?, 2, -1)',
      [_toSqlInt64(deckId)],
    );
  }

  /// Reports whether a deck deletion grave already existed.
  bool hasDeckDeletionGrave(Int64 deckId) => _database.select(
    'SELECT 1 FROM graves WHERE oid = ? AND type = 2',
    [_toSqlInt64(deckId)],
  ).isNotEmpty;

  /// Removes a deck grave when a deletion is undone.
  void removeDeckDeletionGrave(Int64 deckId) {
    _throwIfExternalCollectionUndoOperationIsActive();
    _invalidateOperationHistoryAfterSubstoreWrite();
    _database.execute('DELETE FROM graves WHERE oid = ? AND type = 2', [
      _toSqlInt64(deckId),
    ]);
  }

  /// Marks the collection as modified at [modifiedAtMillis].
  ///
  /// Higher-level collection operations use this alongside card or note row
  /// changes so the collection metadata reflects the committed operation.
  Future<void> updateCollectionModifiedAt(Int64 modifiedAtMillis) async {
    await _withExternalCollectionMutation(() {
      _database.execute('UPDATE col SET mod = ?', [
        _toSqlInt64(modifiedAtMillis),
      ]);
      discardExistingNoteUpdateUndoHistory();
    });
    await _flushIfAutocommit();
  }

  /// Selects [deckId], matching Core's non-undoable current-deck setting.
  Future<void> selectDeck(Int64 deckId) =>
      _writeConfigValue('curDeck', deckId.toString());

  /// Persists the reviewer or browser collapsed state of a deck.
  Future<void> setDeckCollapsed(
    Int64 deckId, {
    required bool collapsed,
    bool browser = false,
  }) async {
    await _withExternalCollectionMutation(() {
      final deck = _deckStorage.getDeck(deckId);
      if (deck == null) throw StateError('deck not found: $deckId');
      final common = deck.common.deepCopy();
      if (browser) {
        common.browserCollapsed = collapsed;
      } else {
        common.studyCollapsed = collapsed;
      }
      _deckStorage.updateDeck(
        Deck(
          id: deck.id,
          name: deck.name,
          mtimeSecs: Int64(DateTime.now().millisecondsSinceEpoch ~/ 1000),
          // Anki Core's client-side Collection.usn() returns -1. The update
          // path marks modified decks with that value before writing them.
          usn: -1,
          common: common,
          kind: deck.kind,
        ),
      );
    });
    await _flushIfAutocommit();
  }

  /// Returns today's custom-study extension defaults and uncapped queue counts.
  Future<CollectionCustomStudyLimitDefaults> customStudyLimitDefaults(
    Int64 deckId,
  ) async {
    final deck = _deckStorage.getDeck(deckId);
    if (deck == null) throw StateError('deck not found: $deckId');
    if (deck.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $deckId');
    }
    final tree = await deckTreeForNow();
    protoDeck.DeckTreeNode? find(protoDeck.DeckTreeNode node) {
      if (node.deckId == deckId) return node;
      for (final child in node.children) {
        final match = find(child);
        if (match != null) return match;
      }
      return null;
    }

    final node = find(tree);
    if (node == null) throw StateError('deck not found in tree: $deckId');
    var childrenNew = 0;
    var childrenReview = 0;
    void sumChildren(protoDeck.DeckTreeNode parent) {
      for (final child in parent.children) {
        childrenNew += child.newUncapped;
        childrenReview += child.reviewUncapped;
        sumChildren(child);
      }
    }

    sumChildren(node);
    final normal = (deck.kind as NormalDeckKind).value;
    return CollectionCustomStudyLimitDefaults(
      extendNew: normal.extendNew,
      extendReview: normal.extendReview,
      availableNew: node.newUncapped,
      availableReview: node.reviewUncapped,
      availableNewInChildren: childrenNew,
      availableReviewInChildren: childrenReview,
    );
  }

  /// Extends today's queue by changing studied-today counts, matching Core.
  Future<void> extendCustomStudyLimits(
    Int64 deckId, {
    int newDelta = 0,
    int reviewDelta = 0,
    CustomStudyMutationAdmission? admission,
  }) async {
    final receipt = admission?.transactionReceipt;
    receipt?._bind(this);
    admission?.requireCurrent();
    if (newDelta < -0x80000000 ||
        newDelta > 0x7fffffff ||
        reviewDelta < -0x80000000 ||
        reviewDelta > 0x7fffffff) {
      throw RangeError('limit delta must fit in int32');
    }
    final selected = _deckStorage.getDeck(deckId);
    if (selected == null) throw StateError('deck not found: $deckId');
    if (selected.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $deckId');
    }
    if (newDelta == 0 && reviewDelta == 0) return;
    final today = timingTodayForNow().daysElapsed;
    final applyParentLimits = _readConfigBool('applyAllParentLimits') ?? false;
    List<Deck> limitTargets(Deck deck) {
      final targets = <Deck>[deck];
      if (applyParentLimits) {
        final names = deck.name.split('::');
        for (var i = 1; i < names.length; i++) {
          final parent = _deckStorage.getDeckByName(
            names.take(i).join('\u001f'),
          );
          if (parent != null) targets.add(parent);
        }
      }
      return targets;
    }

    final before = limitTargets(selected);
    final after = <Deck>[];
    for (final deck in before) {
      final common = deck.common.deepCopy();
      if (common.lastDayStudied != today) {
        common
          ..lastDayStudied = today
          ..newStudied = 0
          ..reviewStudied = 0;
      }
      common
        ..newStudied -= newDelta
        ..reviewStudied -= reviewDelta;
      var kind = deck.kind;
      if (deck.id == deckId && (newDelta > 0 || reviewDelta > 0)) {
        final normal = (deck.kind as NormalDeckKind).value.deepCopy();
        if (newDelta > 0) normal.extendNew = newDelta;
        if (reviewDelta > 0) normal.extendReview = reviewDelta;
        kind = NormalDeckKind(normal);
      }
      after.add(
        Deck(
          id: deck.id,
          name: deck.name,
          mtimeSecs: Int64(
            (_nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch) ~/
                1000,
          ),
          usn: -1,
          common: common,
          kind: kind,
        ),
      );
    }
    await runUndoableCollectionOperation(
      operation: CollectionUndoOperation.extendStudyLimits,
      captureSqlChanges: true,
      advanceCounterOnCommitOnly: admission != null,
      verifyBeforeCommit: admission?.requireCurrent,
      onCommitted: admission?.onCommitted,
      customStudyReceipt: receipt,
      prepare: admission == null
          ? null
          : () async {
              admission.requireCurrent();
              final live = _deckStorage.getDeck(deckId);
              if (live == null ||
                  live.kind is! NormalDeckKind ||
                  timingTodayForNow().daysElapsed != today ||
                  (_readConfigBool('applyAllParentLimits') ?? false) !=
                      applyParentLimits) {
                throw StateError('Custom Study limit target changed');
              }
              final targets = limitTargets(live);
              if (targets.length != before.length) {
                throw StateError('Custom Study limit inputs changed');
              }
              for (var index = 0; index < before.length; index++) {
                if (!_sameBytes(
                  before[index].toProto().writeToBuffer(),
                  targets[index].toProto().writeToBuffer(),
                )) {
                  throw StateError('Custom Study limit inputs changed');
                }
              }
              await admission.verifyBeforeWrite();
              admission.requireCurrent();
              return true;
            },
      apply: () async {
        admission?.requireCurrent();
        receipt?._capture(this, ('config', 'key', 'applyAllParentLimits'));
        receipt?._capture(this, ('config', 'key', 'curDeck'));
        for (final key in ['schedVer', 'rollover', 'creationOffset']) {
          receipt?._capture(this, ('config', 'key', key));
        }
        receipt?._capture(this, ('col', 'id', Int64.ONE));
        for (final deck in before) {
          receipt?._capture(this, ('decks', 'id', deck.id));
        }
        for (final deck in after) {
          admission?.requireCurrent();
          _deckStorage.updateDeck(deck);
        }
      },
      undo: () async {
        for (final deck in before) {
          _deckStorage.updateDeck(deck);
        }
      },
      redo: () async {
        for (final deck in after) {
          _deckStorage.updateDeck(deck);
        }
      },
    );
  }

  /// Updates a normal deck's description using an undoable collection write.
  /// The deck ID is kept as an [Int64] so Web callers do not narrow it.
  Future<void> updateDeckDescription(
    Int64 deckId, {
    required String description,
    required bool markdownDescription,
  }) async {
    final before = _deckStorage.getDeck(deckId);
    if (before == null) throw StateError('deck not found: $deckId');
    if (before.kind is! NormalDeckKind) {
      throw StateError('normal deck required: $deckId');
    }

    final normal = (before.kind as NormalDeckKind).value.deepCopy()
      ..description = description
      ..markdownDescription = markdownDescription;
    final after = Deck(
      id: before.id,
      name: before.name,
      mtimeSecs: Int64(
        (_nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch) ~/ 1000,
      ),
      usn: -1,
      common: before.common,
      kind: NormalDeckKind(normal),
    );

    await runUndoableCollectionOperation(
      operation: CollectionUndoOperation.changeDeckDescription,
      captureSqlChanges: true,
      apply: () async => _deckStorage.updateDeck(after),
      undo: () async => _deckStorage.updateDeck(before),
      redo: () async => _deckStorage.updateDeck(after),
    );
  }

  /// Updates the two daily limits in the normal deck's existing preset.
  ///
  /// Presets are shared by decks, so every deck using this configuration sees
  /// the change. Other configuration values are retained and the mutation is
  /// atomic and available through collection undo/redo.
  Future<void> updateDeckDailyLimits(
    Int64 deckId, {
    required int newPerDay,
    required int reviewsPerDay,
  }) async {
    _validateDailyLimit('newPerDay', newPerDay);
    _validateDailyLimit('reviewsPerDay', reviewsPerDay);
    final deck = _deckStorage.getDeck(deckId);
    if (deck == null) throw StateError('deck not found: $deckId');
    final configId = deck.configId;
    if (configId == null) throw StateError('normal deck required: $deckId');
    final before = _deckConfigStorage.getDeckConfig(configId);
    if (before == null) {
      throw StateError('missing deck configuration: $configId');
    }
    if (before.inner.newPerDay == newPerDay &&
        before.inner.reviewsPerDay == reviewsPerDay) {
      // A preceding save may have committed the in-memory/SQLite change but
      // failed while flushing it to the host. Let retrying Save flush that
      // already-committed value without creating another undo step.
      if (_database.autocommit) await _flush();
      return;
    }
    final after = DeckConfig(
      id: before.id,
      name: before.name,
      mtimeSecs: Int64(
        (_nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch) ~/ 1000,
      ),
      usn: -1,
      inner: before.inner.deepCopy()
        ..newPerDay = newPerDay
        ..reviewsPerDay = reviewsPerDay,
    );
    await runUndoableCollectionOperation(
      operation: CollectionUndoOperation.changeDeckDailyLimits,
      captureSqlChanges: true,
      apply: () async => _deckConfigStorage.updateDeckConfig(after),
      undo: () async => _deckConfigStorage.updateDeckConfig(before),
      redo: () async => _deckConfigStorage.updateDeckConfig(after),
    );
  }

  /// Updates deck options and optional current-preset FSRS settings as one
  /// undoable change. [desiredRetention] updates the shared preset; when
  /// [updateDeckDesiredRetention] is true, [deckDesiredRetention] sets or clears
  /// only the selected normal deck's override.
  Future<void> updateDeckOptions(
    Int64 deckId, {
    required int newPerDay,
    required int reviewsPerDay,
    required int questionActionCode,
    required int answerActionCode,
    required double secondsToShowQuestion,
    required double secondsToShowAnswer,
    required bool waitForAudio,
    bool updateDeckDailyLimitOverrides = false,
    int? deckDailyLimitOverridesDay,
    int? deckNewLimit,
    int? deckReviewLimit,
    int? todayNewLimit,
    int? todayReviewLimit,
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    double? desiredRetention,
    double? historicalRetention,
    bool updateDeckDesiredRetention = false,
    double? deckDesiredRetention,
    bool fsrsReschedule = false,
    bool? fsrsEnabled,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    int? capAnswerTimeToSecs,
    bool? showTimer,
    bool? stopTimerOnAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    protoConfig.DeckConfig_Config_LeechAction? leechAction,
    bool? newCardsIgnoreReviewLimit,
    bool? applyAllParentLimits,
    String? cardStateCustomizer,
  }) async {
    _validateDailyLimit('newPerDay', newPerDay);
    _validateDailyLimit('reviewsPerDay', reviewsPerDay);
    if (updateDeckDailyLimitOverrides) {
      for (final (name, value) in [
        ('deckNewLimit', deckNewLimit),
        ('deckReviewLimit', deckReviewLimit),
        ('todayNewLimit', todayNewLimit),
        ('todayReviewLimit', todayReviewLimit),
      ]) {
        if (value != null) _validateDailyLimit(name, value);
      }
    }
    if (capAnswerTimeToSecs != null &&
        (capAnswerTimeToSecs < 1 || capAnswerTimeToSecs > 7200)) {
      throw ArgumentError.value(capAnswerTimeToSecs, 'capAnswerTimeToSecs');
    }
    final storedQuestionSeconds = _toDeckConfigFloat(secondsToShowQuestion);
    final storedAnswerSeconds = _toDeckConfigFloat(secondsToShowAnswer);
    final storedDesiredRetention = desiredRetention == null
        ? null
        : _toDeckConfigFloat(desiredRetention);
    final storedHistoricalRetention = historicalRetention == null
        ? null
        : _toDeckConfigFloat(historicalRetention);
    final storedMaximum = maximumReviewInterval;
    final storedInitialEase = initialEase == null
        ? null
        : _toDeckConfigFloat(initialEase);
    final storedEasyMultiplier = easyMultiplier == null
        ? null
        : _toDeckConfigFloat(easyMultiplier);
    final storedIntervalMultiplier = intervalMultiplier == null
        ? null
        : _toDeckConfigFloat(intervalMultiplier);
    final storedHardMultiplier = hardMultiplier == null
        ? null
        : _toDeckConfigFloat(hardMultiplier);
    final storedLapseMultiplier = lapseMultiplier == null
        ? null
        : _toDeckConfigFloat(lapseMultiplier);
    if (storedMaximum != null && (storedMaximum < 1 || storedMaximum > 36500))
      throw ArgumentError.value(storedMaximum, 'maximumReviewInterval');
    if (storedInitialEase != null &&
            (!initialEase!.isFinite ||
                !storedInitialEase.isFinite ||
                initialEase < 1.31 ||
                initialEase > 5) ||
        storedEasyMultiplier != null &&
            (!easyMultiplier!.isFinite ||
                !storedEasyMultiplier.isFinite ||
                easyMultiplier < 1 ||
                easyMultiplier > 5) ||
        storedIntervalMultiplier != null &&
            (!intervalMultiplier!.isFinite ||
                !storedIntervalMultiplier.isFinite ||
                intervalMultiplier < 0.5 ||
                intervalMultiplier > 2) ||
        storedHardMultiplier != null &&
            (!hardMultiplier!.isFinite ||
                !storedHardMultiplier.isFinite ||
                hardMultiplier < 0.5 ||
                hardMultiplier > 1.3) ||
        storedLapseMultiplier != null &&
            (!lapseMultiplier!.isFinite ||
                !storedLapseMultiplier.isFinite ||
                lapseMultiplier < 0 ||
                lapseMultiplier > 1))
      throw ArgumentError('SM-2 modifiers are outside their valid ranges');
    final storedEasyDays = easyDaysPercentages
        ?.map(_toDeckConfigFloat)
        .toList();
    final storedLearnSteps = learnSteps?.toList(growable: false);
    final storedRelearnSteps = relearnSteps?.toList(growable: false);
    if ((graduatingIntervalGood != null &&
            (graduatingIntervalGood < 0 || graduatingIntervalGood > 9999)) ||
        (graduatingIntervalEasy != null &&
            (graduatingIntervalEasy < 0 || graduatingIntervalEasy > 9999))) {
      throw ArgumentError('graduating intervals must be between 0 and 9999');
    }
    if (storedLearnSteps != null &&
        storedLearnSteps.any((step) => !step.isFinite || step < 0)) {
      throw ArgumentError.value(learnSteps, 'learnSteps');
    }
    if (storedRelearnSteps != null &&
        storedRelearnSteps.any((step) => !step.isFinite || step < 0)) {
      throw ArgumentError.value(relearnSteps, 'relearnSteps');
    }
    if ((minimumLapseInterval != null &&
            (minimumLapseInterval < 1 || minimumLapseInterval > 9999)) ||
        (leechThreshold != null &&
            (leechThreshold < 1 || leechThreshold > 9999))) {
      throw ArgumentError(
        'lapse intervals and leech thresholds must be between 1 and 9999',
      );
    }
    final storedInsertOrder = newCardInsertOrder == null
        ? null
        : protoConfig.DeckConfig_Config_NewCardInsertOrder.valueOf(
            newCardInsertOrder,
          );
    if (newCardInsertOrder != null && storedInsertOrder == null) {
      throw ArgumentError.value(newCardInsertOrder, 'newCardInsertOrder');
    }
    final storedGatherPriority = newCardGatherPriority == null
        ? null
        : protoConfig.DeckConfig_Config_NewCardGatherPriority.valueOf(
            newCardGatherPriority,
          );
    final storedSortOrder = newCardSortOrder == null
        ? null
        : protoConfig.DeckConfig_Config_NewCardSortOrder.valueOf(
            newCardSortOrder,
          );
    final storedNewMix = newMix == null
        ? null
        : protoConfig.DeckConfig_Config_ReviewMix.valueOf(newMix);
    final storedInterdayLearningMix = interdayLearningMix == null
        ? null
        : protoConfig.DeckConfig_Config_ReviewMix.valueOf(interdayLearningMix);
    final storedReviewOrder = reviewOrder == null
        ? null
        : protoConfig.DeckConfig_Config_ReviewCardOrder.valueOf(reviewOrder);
    if (newCardGatherPriority != null && storedGatherPriority == null ||
        newCardSortOrder != null && storedSortOrder == null ||
        newMix != null && storedNewMix == null ||
        interdayLearningMix != null && storedInterdayLearningMix == null ||
        reviewOrder != null && storedReviewOrder == null) {
      throw ArgumentError('unsupported display-order enum value');
    }
    if (leechAction != null &&
        !protoConfig.DeckConfig_Config_LeechAction.values.contains(
          leechAction,
        )) {
      throw ArgumentError.value(leechAction, 'leechAction');
    }
    if (storedEasyDays != null &&
        (storedEasyDays.length != 7 ||
            storedEasyDays.any(
              (value) => !value.isFinite || value < 0 || value > 1,
            ))) {
      throw ArgumentError.value(easyDaysPercentages, 'easyDaysPercentages');
    }
    if (storedDesiredRetention != null &&
        (!desiredRetention!.isFinite ||
            desiredRetention < 0.7 ||
            desiredRetention > 0.99 ||
            !storedDesiredRetention.isFinite)) {
      throw ArgumentError.value(desiredRetention, 'desiredRetention');
    }
    if (storedHistoricalRetention != null &&
        (!historicalRetention!.isFinite ||
            historicalRetention < 0.5 ||
            historicalRetention > 1.0 ||
            !storedHistoricalRetention.isFinite)) {
      throw ArgumentError.value(historicalRetention, 'historicalRetention');
    }
    final storedDeckDesiredRetention = deckDesiredRetention == null
        ? null
        : _toDeckConfigFloat(deckDesiredRetention);
    if (updateDeckDesiredRetention &&
        deckDesiredRetention != null &&
        (!deckDesiredRetention.isFinite ||
            deckDesiredRetention < 0.7 ||
            deckDesiredRetention > 0.99 ||
            !storedDeckDesiredRetention!.isFinite)) {
      throw ArgumentError.value(deckDesiredRetention, 'deckDesiredRetention');
    }
    if (!storedQuestionSeconds.isFinite || storedQuestionSeconds < 0) {
      throw ArgumentError.value(secondsToShowQuestion, 'secondsToShowQuestion');
    }
    if (!storedAnswerSeconds.isFinite || storedAnswerSeconds < 0) {
      throw ArgumentError.value(secondsToShowAnswer, 'secondsToShowAnswer');
    }
    final questionAction = protoConfig.DeckConfig_Config_QuestionAction.valueOf(
      questionActionCode,
    );
    final answerAction = protoConfig.DeckConfig_Config_AnswerAction.valueOf(
      answerActionCode,
    );
    if (questionAction == null || answerAction == null) {
      throw ArgumentError('unsupported Auto Advance action');
    }

    final deck = _deckStorage.getDeck(deckId);
    if (deck == null) throw StateError('deck not found: $deckId');
    final configId = deck.configId;
    if (configId == null) throw StateError('normal deck required: $deckId');
    final before = _deckConfigStorage.getDeckConfig(configId);
    if (before == null) {
      throw StateError('missing deck configuration: $configId');
    }
    final defaults = DeckConfig.defaults().inner;
    final current = before.inner;
    final currentEasyDays = current.easyDaysPercentages.length == 7
        ? current.easyDaysPercentages
        : defaults.easyDaysPercentages;
    final easyDaysChanged =
        storedEasyDays != null &&
        !_sameDoubleList(currentEasyDays, storedEasyDays);
    final easyDaysConfigChanged =
        storedEasyDays != null &&
        !_sameDoubleList(current.easyDaysPercentages, storedEasyDays);
    final learnStepsChanged =
        storedLearnSteps != null &&
        !_sameDoubleList(current.learnSteps, storedLearnSteps);
    final relearnStepsChanged =
        storedRelearnSteps != null &&
        !_sameDoubleList(current.relearnSteps, storedRelearnSteps);
    final insertOrderChanged =
        storedInsertOrder != null &&
        (current.newCardInsertOrder != storedInsertOrder ||
            current.unknownFields.getField(20)?.varints.isNotEmpty == true);
    final displayOrderChanged =
        storedGatherPriority != null &&
            (current.newCardGatherPriority != storedGatherPriority ||
                current.unknownFields.getField(34)?.varints.isNotEmpty ==
                    true) ||
        storedSortOrder != null &&
            (current.newCardSortOrder != storedSortOrder ||
                current.unknownFields.getField(32)?.varints.isNotEmpty ==
                    true) ||
        storedNewMix != null &&
            (current.newMix != storedNewMix ||
                current.unknownFields.getField(30)?.varints.isNotEmpty ==
                    true) ||
        storedInterdayLearningMix != null &&
            (current.interdayLearningMix != storedInterdayLearningMix ||
                current.unknownFields.getField(31)?.varints.isNotEmpty ==
                    true) ||
        storedReviewOrder != null &&
            (current.reviewOrder != storedReviewOrder ||
                current.unknownFields.getField(33)?.varints.isNotEmpty == true);
    final fsrsEnabledForOptions =
        fsrsEnabled ?? (readCollectionConfig('fsrs') == true);
    final normalDeck = (deck.kind as NormalDeckKind).value;
    final currentQuestion = current.hasQuestionAction()
        ? current.questionAction
        : defaults.questionAction;
    final currentAnswer = current.hasAnswerAction()
        ? current.answerAction
        : defaults.answerAction;
    final currentQuestionSeconds = current.hasSecondsToShowQuestion()
        ? current.secondsToShowQuestion
        : defaults.secondsToShowQuestion;
    final currentAnswerSeconds = current.hasSecondsToShowAnswer()
        ? current.secondsToShowAnswer
        : defaults.secondsToShowAnswer;
    final currentWaitForAudio = current.hasWaitForAudio()
        ? current.waitForAudio
        : defaults.waitForAudio;
    final storedFsrsParameters = fsrsParameters
        ?.map<double>(_fsrsFloat32)
        .toList(growable: false);
    if (storedFsrsParameters != null &&
        (!_validFsrsParameterCounts.contains(storedFsrsParameters.length) ||
            storedFsrsParameters.any((parameter) => !parameter.isFinite))) {
      throw ArgumentError.value(fsrsParameters, 'fsrsParameters');
    }
    final configChanged =
        current.newPerDay != newPerDay ||
        current.reviewsPerDay != reviewsPerDay ||
        currentQuestion != questionAction ||
        currentAnswer != answerAction ||
        currentQuestionSeconds != storedQuestionSeconds ||
        currentAnswerSeconds != storedAnswerSeconds ||
        currentWaitForAudio != waitForAudio ||
        easyDaysConfigChanged ||
        learnStepsChanged ||
        relearnStepsChanged ||
        insertOrderChanged ||
        displayOrderChanged ||
        (storedMaximum != null &&
            current.maximumReviewInterval != storedMaximum) ||
        (!fsrsEnabledForOptions &&
            ((storedInitialEase != null &&
                    (current.hasInitialEase()
                            ? current.initialEase
                            : defaults.initialEase) !=
                        storedInitialEase) ||
                (storedEasyMultiplier != null &&
                    (current.hasEasyMultiplier()
                            ? current.easyMultiplier
                            : defaults.easyMultiplier) !=
                        storedEasyMultiplier) ||
                (storedIntervalMultiplier != null &&
                    (current.hasIntervalMultiplier()
                            ? current.intervalMultiplier
                            : defaults.intervalMultiplier) !=
                        storedIntervalMultiplier) ||
                (storedHardMultiplier != null &&
                    (current.hasHardMultiplier()
                            ? current.hardMultiplier
                            : defaults.hardMultiplier) !=
                        storedHardMultiplier) ||
                (storedLapseMultiplier != null &&
                    (current.hasLapseMultiplier()
                            ? current.lapseMultiplier
                            : defaults.lapseMultiplier) !=
                        storedLapseMultiplier))) ||
        (!fsrsEnabledForOptions &&
            ((graduatingIntervalGood != null &&
                    (current.hasGraduatingIntervalGood()
                            ? current.graduatingIntervalGood
                            : defaults.graduatingIntervalGood) !=
                        graduatingIntervalGood) ||
                (graduatingIntervalEasy != null &&
                    (current.hasGraduatingIntervalEasy()
                            ? current.graduatingIntervalEasy
                            : defaults.graduatingIntervalEasy) !=
                        graduatingIntervalEasy))) ||
        (buryNew != null &&
            (current.hasBuryNew() ? current.buryNew : defaults.buryNew) !=
                buryNew) ||
        (buryReviews != null &&
            (current.hasBuryReviews()
                    ? current.buryReviews
                    : defaults.buryReviews) !=
                buryReviews) ||
        (buryInterdayLearning != null &&
            (current.hasBuryInterdayLearning()
                    ? current.buryInterdayLearning
                    : defaults.buryInterdayLearning) !=
                buryInterdayLearning) ||
        (disableAutoplay != null &&
            (current.hasDisableAutoplay()
                    ? current.disableAutoplay
                    : defaults.disableAutoplay) !=
                disableAutoplay) ||
        (skipQuestionWhenReplayingAnswer != null &&
            (current.hasSkipQuestionWhenReplayingAnswer()
                    ? current.skipQuestionWhenReplayingAnswer
                    : defaults.skipQuestionWhenReplayingAnswer) !=
                skipQuestionWhenReplayingAnswer) ||
        (capAnswerTimeToSecs != null &&
            current.capAnswerTimeToSecs != capAnswerTimeToSecs) ||
        (showTimer != null && current.showTimer != showTimer) ||
        (stopTimerOnAnswer != null &&
            current.stopTimerOnAnswer != stopTimerOnAnswer) ||
        (minimumLapseInterval != null &&
            current.minimumLapseInterval != minimumLapseInterval) ||
        (leechThreshold != null &&
            (current.hasLeechThreshold()
                    ? current.leechThreshold
                    : defaults.leechThreshold) !=
                leechThreshold) ||
        (leechAction != null &&
            (current.hasLeechAction()
                    ? current.leechAction
                    : defaults.leechAction) !=
                leechAction) ||
        (storedDesiredRetention != null &&
            current.desiredRetention != storedDesiredRetention) ||
        (storedHistoricalRetention != null &&
            current.historicalRetention != storedHistoricalRetention) ||
        (fsrsParamSearch != null && current.paramSearch != fsrsParamSearch) ||
        (ignoreRevlogsBeforeDate != null &&
            current.ignoreRevlogsBeforeDate != ignoreRevlogsBeforeDate) ||
        (storedFsrsParameters != null &&
            (!_sameFsrsParameters(
                  before.inner.fsrsParams6,
                  storedFsrsParameters,
                ) ||
                (storedFsrsParameters.isEmpty &&
                    (before.inner.fsrsParams5.isNotEmpty ||
                        before.inner.fsrsParams4.isNotEmpty))));
    final today = timingTodayForNow().daysElapsed.toInt();
    final todayOverridesAreCurrent =
        deckDailyLimitOverridesDay == null ||
        deckDailyLimitOverridesDay == today;
    final effectiveTodayNewLimit = todayOverridesAreCurrent
        ? todayNewLimit
        : null;
    final effectiveTodayReviewLimit = todayOverridesAreCurrent
        ? todayReviewLimit
        : null;
    final deckDesiredRetentionChanged =
        updateDeckDesiredRetention &&
        (storedDeckDesiredRetention == null
            ? normalDeck.hasDesiredRetention()
            : !normalDeck.hasDesiredRetention() ||
                  normalDeck.desiredRetention != storedDeckDesiredRetention);
    final deckDailyLimitsChanged =
        updateDeckDailyLimitOverrides &&
        _deckDailyLimitOverridesDiffer(
          normalDeck,
          newLimit: deckNewLimit,
          reviewLimit: deckReviewLimit,
          newLimitToday: effectiveTodayNewLimit,
          reviewLimitToday: effectiveTodayReviewLimit,
          today: today,
        );
    final fsrsParametersChanged =
        storedFsrsParameters != null &&
        !_sameFsrsParameters(before.fsrsParams, storedFsrsParameters);
    final presetRetentionChanged =
        storedDesiredRetention != null &&
        current.desiredRetention != storedDesiredRetention;
    final fsrsConfigChanged = fsrsParametersChanged || presetRetentionChanged;
    final beforeCardStateCustomizer = _readStoredCardStateCustomizer();
    final beforeNewCardsIgnoreReviewLimit = readCollectionConfig(
      'newCardsIgnoreReviewLimit',
    );
    final beforeApplyAllParentLimits = readCollectionConfig(
      'applyAllParentLimits',
    );
    final beforeFsrsEnabled = readCollectionConfig('fsrs');
    final cardStateCustomizerChanged =
        cardStateCustomizer != null &&
        cardStateCustomizer != (beforeCardStateCustomizer ?? '');
    final newCardsIgnoreReviewLimitChanged =
        newCardsIgnoreReviewLimit != null &&
        newCardsIgnoreReviewLimit !=
            (readCollectionConfig('newCardsIgnoreReviewLimit') == true);
    final applyAllParentLimitsChanged =
        applyAllParentLimits != null &&
        applyAllParentLimits !=
            (readCollectionConfig('applyAllParentLimits') == true);
    final fsrsEnabledChanged =
        fsrsEnabled != null && fsrsEnabled != (beforeFsrsEnabled == true);
    if (!configChanged &&
        !deckDesiredRetentionChanged &&
        !deckDailyLimitsChanged &&
        !cardStateCustomizerChanged &&
        !newCardsIgnoreReviewLimitChanged &&
        !applyAllParentLimitsChanged &&
        !fsrsEnabledChanged) {
      // Retry a prior flush failure without adding another undo step.
      if (_database.autocommit) await _flush();
      return;
    }

    final updatedInner = current.deepCopy()
      ..newPerDay = newPerDay
      ..reviewsPerDay = reviewsPerDay;
    if (storedEasyDays != null) {
      updatedInner.easyDaysPercentages
        ..clear()
        ..addAll(storedEasyDays);
    }
    if (storedLearnSteps != null) {
      updatedInner.learnSteps
        ..clear()
        ..addAll(storedLearnSteps);
    }
    if (storedRelearnSteps != null) {
      updatedInner.relearnSteps
        ..clear()
        ..addAll(storedRelearnSteps);
    }
    if (minimumLapseInterval != null) {
      updatedInner.minimumLapseInterval = minimumLapseInterval;
    }
    if (leechThreshold != null) updatedInner.leechThreshold = leechThreshold;
    if (leechAction != null) updatedInner.leechAction = leechAction;
    if (storedInsertOrder != null) {
      updatedInner.unknownFields.clearField(20);
      updatedInner.newCardInsertOrder = storedInsertOrder;
    }
    if (storedGatherPriority != null) {
      updatedInner.unknownFields.clearField(34);
      updatedInner.newCardGatherPriority = storedGatherPriority;
    }
    if (storedSortOrder != null) {
      updatedInner.unknownFields.clearField(32);
      updatedInner.newCardSortOrder = storedSortOrder;
    }
    if (storedNewMix != null) {
      updatedInner.unknownFields.clearField(30);
      updatedInner.newMix = storedNewMix;
    }
    if (storedInterdayLearningMix != null) {
      updatedInner.unknownFields.clearField(31);
      updatedInner.interdayLearningMix = storedInterdayLearningMix;
    }
    if (storedReviewOrder != null) {
      updatedInner.unknownFields.clearField(33);
      updatedInner.reviewOrder = storedReviewOrder;
    }
    if (!fsrsEnabledForOptions && graduatingIntervalGood != null) {
      updatedInner.graduatingIntervalGood = graduatingIntervalGood;
    }
    if (!fsrsEnabledForOptions && graduatingIntervalEasy != null) {
      updatedInner.graduatingIntervalEasy = graduatingIntervalEasy;
    }
    if (storedMaximum != null)
      updatedInner.maximumReviewInterval = storedMaximum;
    if (!fsrsEnabledForOptions && storedInitialEase != null)
      updatedInner.initialEase = storedInitialEase;
    if (!fsrsEnabledForOptions && storedEasyMultiplier != null)
      updatedInner.easyMultiplier = storedEasyMultiplier;
    if (!fsrsEnabledForOptions && storedIntervalMultiplier != null)
      updatedInner.intervalMultiplier = storedIntervalMultiplier;
    if (!fsrsEnabledForOptions && storedHardMultiplier != null)
      updatedInner.hardMultiplier = storedHardMultiplier;
    if (!fsrsEnabledForOptions && storedLapseMultiplier != null)
      updatedInner.lapseMultiplier = storedLapseMultiplier;
    if (buryNew != null) updatedInner.buryNew = buryNew;
    if (buryReviews != null) updatedInner.buryReviews = buryReviews;
    if (buryInterdayLearning != null) {
      updatedInner.buryInterdayLearning = buryInterdayLearning;
    }
    if (disableAutoplay != null) {
      updatedInner.disableAutoplay = disableAutoplay;
    }
    if (skipQuestionWhenReplayingAnswer != null) {
      updatedInner.skipQuestionWhenReplayingAnswer =
          skipQuestionWhenReplayingAnswer;
    }
    if (capAnswerTimeToSecs != null) {
      updatedInner.capAnswerTimeToSecs = capAnswerTimeToSecs;
    }
    if (showTimer != null) updatedInner.showTimer = showTimer;
    if (stopTimerOnAnswer != null) {
      updatedInner.stopTimerOnAnswer = stopTimerOnAnswer;
    }
    if (storedFsrsParameters != null) {
      updatedInner
        ..fsrsParams6.clear()
        ..fsrsParams6.addAll(storedFsrsParameters);
      if (storedFsrsParameters.isEmpty) {
        // Prevent legacy fallback from resurrecting weights cleared in the UI.
        updatedInner
          ..fsrsParams5.clear()
          ..fsrsParams4.clear();
      }
    }
    if (storedDesiredRetention != null) {
      updatedInner.desiredRetention = storedDesiredRetention;
    }
    if (storedHistoricalRetention != null) {
      updatedInner.historicalRetention = storedHistoricalRetention;
    }
    if (fsrsParamSearch != null) {
      updatedInner.paramSearch = fsrsParamSearch;
    }
    if (ignoreRevlogsBeforeDate != null) {
      updatedInner.ignoreRevlogsBeforeDate = ignoreRevlogsBeforeDate;
    }
    if (current.hasQuestionAction() ||
        questionAction != defaults.questionAction) {
      updatedInner.questionAction = questionAction;
    }
    if (current.hasAnswerAction() || answerAction != defaults.answerAction) {
      updatedInner.answerAction = answerAction;
    }
    if (current.hasSecondsToShowQuestion() ||
        storedQuestionSeconds != defaults.secondsToShowQuestion) {
      updatedInner.secondsToShowQuestion = storedQuestionSeconds;
    }
    if (current.hasSecondsToShowAnswer() ||
        storedAnswerSeconds != defaults.secondsToShowAnswer) {
      updatedInner.secondsToShowAnswer = storedAnswerSeconds;
    }
    if (current.hasWaitForAudio() || waitForAudio != defaults.waitForAudio) {
      updatedInner.waitForAudio = waitForAudio;
    }
    final after = DeckConfig(
      id: before.id,
      name: before.name,
      mtimeSecs: Int64(
        (_nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch) ~/ 1000,
      ),
      usn: -1,
      inner: updatedInner,
    );
    Deck? afterDeck;
    if (deckDesiredRetentionChanged || deckDailyLimitsChanged) {
      final updatedNormalDeck = normalDeck.deepCopy();
      if (deckDesiredRetentionChanged) {
        if (storedDeckDesiredRetention == null) {
          updatedNormalDeck.clearDesiredRetention();
        } else {
          updatedNormalDeck.desiredRetention = storedDeckDesiredRetention;
        }
      }
      if (deckDailyLimitsChanged) {
        if (deckNewLimit == null) {
          updatedNormalDeck.clearNewLimit();
        } else {
          updatedNormalDeck.newLimit = deckNewLimit;
        }
        if (deckReviewLimit == null) {
          updatedNormalDeck.clearReviewLimit();
        } else {
          updatedNormalDeck.reviewLimit = deckReviewLimit;
        }
        if (effectiveTodayNewLimit == null) {
          updatedNormalDeck.clearNewLimitToday();
        } else {
          updatedNormalDeck.newLimitToday = protoDeck.Deck_Normal_DayLimit(
            limit: effectiveTodayNewLimit,
            today: today,
          );
        }
        if (effectiveTodayReviewLimit == null) {
          updatedNormalDeck.clearReviewLimitToday();
        } else {
          updatedNormalDeck.reviewLimitToday = protoDeck.Deck_Normal_DayLimit(
            limit: effectiveTodayReviewLimit,
            today: today,
          );
        }
      }
      afterDeck = Deck(
        id: deck.id,
        name: deck.name,
        mtimeSecs: Int64(
          (_nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch) ~/ 1000,
        ),
        usn: -1,
        common: deck.common,
        kind: NormalDeckKind(updatedNormalDeck),
      );
    }
    final memoryDeckIds = <DeckId>{};
    if (fsrsConfigChanged ||
        (easyDaysChanged && fsrsReschedule && fsrsEnabledForOptions)) {
      memoryDeckIds.addAll(
        _deckStorage
            .getAllDecks()
            .where((candidate) => candidate.configId == configId)
            .map((candidate) => candidate.id),
      );
    } else if (deckDesiredRetentionChanged) {
      memoryDeckIds.add(deckId);
    }
    if (memoryDeckIds.isNotEmpty) {
      late ({List<Card> cards, List<RevlogEntry> revlogs}) memoryUpdate;
      await runUndoableCollectionOperation(
        operation: CollectionUndoOperation.changeDeckOptions,
        captureSqlChanges: true,
        prepare: () async {
          if (configChanged) _deckConfigStorage.updateDeckConfig(after);
          if (afterDeck != null) _deckStorage.updateDeck(afterDeck);
          memoryUpdate = await _prepareFsrsMemoryStateForDecks(
            memoryDeckIds,
            reschedule: fsrsReschedule && fsrsEnabledForOptions,
          );
          return true;
        },
        apply: () async {
          await _applyFsrsMemoryStateUpdate(memoryUpdate);
          if (cardStateCustomizerChanged) {
            _writeCardStateCustomizerSync(cardStateCustomizer);
          }
          if (newCardsIgnoreReviewLimitChanged) {
            _writeConfigValueSync(
              'newCardsIgnoreReviewLimit',
              jsonEncode(newCardsIgnoreReviewLimit),
            );
          }
          if (applyAllParentLimitsChanged) {
            _writeConfigValueSync(
              'applyAllParentLimits',
              jsonEncode(applyAllParentLimits),
            );
          }
          if (fsrsEnabledChanged) {
            _writeConfigValueSync('fsrs', jsonEncode(fsrsEnabled));
          }
        },
      );
      return;
    }
    await runUndoableCollectionOperation(
      operation: CollectionUndoOperation.changeDeckOptions,
      captureSqlChanges: true,
      apply: () async {
        if (configChanged) _deckConfigStorage.updateDeckConfig(after);
        if (afterDeck != null) _deckStorage.updateDeck(afterDeck);
        if (cardStateCustomizerChanged) {
          _writeCardStateCustomizerSync(cardStateCustomizer);
        }
        if (newCardsIgnoreReviewLimitChanged) {
          _writeConfigValueSync(
            'newCardsIgnoreReviewLimit',
            jsonEncode(newCardsIgnoreReviewLimit),
          );
        }
        if (applyAllParentLimitsChanged) {
          _writeConfigValueSync(
            'applyAllParentLimits',
            jsonEncode(applyAllParentLimits),
          );
        }
        if (fsrsEnabledChanged) {
          _writeConfigValueSync('fsrs', jsonEncode(fsrsEnabled));
        }
      },
      undo: () async {
        if (configChanged) _deckConfigStorage.updateDeckConfig(before);
        if (afterDeck != null) _deckStorage.updateDeck(deck);
        if (cardStateCustomizerChanged) {
          _writeCardStateCustomizerSync(beforeCardStateCustomizer);
        }
        if (newCardsIgnoreReviewLimitChanged) {
          _restoreCollectionConfigSync(
            'newCardsIgnoreReviewLimit',
            beforeNewCardsIgnoreReviewLimit,
          );
        }
        if (applyAllParentLimitsChanged) {
          _restoreCollectionConfigSync(
            'applyAllParentLimits',
            beforeApplyAllParentLimits,
          );
        }
        if (fsrsEnabledChanged) {
          _restoreCollectionConfigSync('fsrs', beforeFsrsEnabled);
        }
      },
      redo: () async {
        if (configChanged) _deckConfigStorage.updateDeckConfig(after);
        if (afterDeck != null) _deckStorage.updateDeck(afterDeck);
        if (cardStateCustomizerChanged) {
          _writeCardStateCustomizerSync(cardStateCustomizer);
        }
        if (newCardsIgnoreReviewLimitChanged) {
          _writeConfigValueSync(
            'newCardsIgnoreReviewLimit',
            jsonEncode(newCardsIgnoreReviewLimit),
          );
        }
        if (applyAllParentLimitsChanged) {
          _writeConfigValueSync(
            'applyAllParentLimits',
            jsonEncode(applyAllParentLimits),
          );
        }
        if (fsrsEnabledChanged) {
          _writeConfigValueSync('fsrs', jsonEncode(fsrsEnabled));
        }
      },
    );
  }

  static double _toDeckConfigFloat(double value) {
    final data = ByteData(4)..setFloat32(0, value);
    return data.getFloat32(0);
  }

  static bool _sameFsrsParameters(List<double> a, List<double> b) =>
      a.length == b.length &&
      List.generate(
        a.length,
        (index) => index,
      ).every((index) => a[index] == b[index]);

  static void _validateDailyLimit(String name, int value) {
    if (value < 0 || value > 9999) {
      throw ArgumentError.value(value, name, 'must be between 0 and 9999');
    }
  }

  static bool _deckDailyLimitOverridesDiffer(
    protoDeck.Deck_Normal deck, {
    required int? newLimit,
    required int? reviewLimit,
    required int? newLimitToday,
    required int? reviewLimitToday,
    required int today,
  }) {
    bool differs(bool present, int value, int? requested) =>
        requested == null ? present : !present || value != requested;

    bool todayDiffers(
      bool present,
      protoDeck.Deck_Normal_DayLimit value,
      int? requested,
    ) => requested == null
        ? present
        : !present ||
              !value.hasLimit() ||
              !value.hasToday() ||
              value.today != today ||
              value.limit != requested;

    return differs(deck.hasNewLimit(), deck.newLimit, newLimit) ||
        differs(deck.hasReviewLimit(), deck.reviewLimit, reviewLimit) ||
        todayDiffers(
          deck.hasNewLimitToday(),
          deck.newLimitToday,
          newLimitToday,
        ) ||
        todayDiffers(
          deck.hasReviewLimitToday(),
          deck.reviewLimitToday,
          reviewLimitToday,
        );
  }

  /// Returns whether [deckId] or any of its descendants contains buried cards.
  bool deckHasBuriedCards(Int64 deckId) {
    final deck = _deckStorage.getDeck(deckId);
    if (deck == null) return false;
    final ids = _deckStorage.deckIdWithChildren(deck);
    final placeholders = List.filled(ids.length, '?').join(',');
    return _database
        .select(
          'SELECT 1 FROM cards WHERE did IN ($placeholders) AND queue IN (-2, -3) LIMIT 1',
          ids.map(_toSqlInt64).toList(growable: false),
        )
        .isNotEmpty;
  }

  /// Creates missing normal-deck ancestors and returns the requested deck.
  Future<Deck> getOrCreateNormalDeck(String name) async {
    final normalized = normalizeDeckName(name);
    final components = normalized.split('::');
    var result = _deckStorage.getDeck(Int64.ONE);
    for (var count = 1; count <= components.length; count++) {
      final currentName = components.take(count).join('::');
      final nativeName = currentName.replaceAll('::', '\x1f');
      final existingId = _deckStorage.getDeckId(nativeName);
      if (existingId != null) {
        result = _deckStorage.getDeck(existingId);
        continue;
      }
      final added = await _withExternalCollectionMutation(() {
        final initial = Deck.newNormal();
        return _deckStorage.addDeck(
          Deck(name: currentName, common: initial.common, kind: initial.kind),
        );
      });
      result = added;
      await _flushIfAutocommit();
    }
    if (result == null) throw StateError('default deck not found');
    return result;
  }

  /// Gets or creates a normal deck through the shared collection journal.
  /// Newly created ancestors and the requested deck are replayed with their
  /// original IDs; requesting an existing path is a no-op journal step.
  Future<Deck> getOrCreateNormalDeckUndoable(String name) async {
    final normalized = normalizeDeckName(name);
    if (normalized.isEmpty) throw ArgumentError.value(name, 'name');
    final requestedId = _deckStorage.getDeckId(
      normalized.replaceAll('::', '\x1f'),
    );
    Deck? result = requestedId == null
        ? null
        : _deckStorage.getDeck(requestedId);
    await runUndoableCollectionOperation(
      operation: CollectionUndoOperation.createDeck,
      captureSqlChanges: true,
      prepare: () async {
        final components = normalized.split('::');
        var prefix = '';
        for (final component in components) {
          prefix = prefix.isEmpty ? component : '$prefix::$component';
          if (_deckStorage.getDeckId(prefix.replaceAll('::', '\x1f')) == null) {
            return true;
          }
        }
        return false;
      },
      apply: () async => result = await getOrCreateNormalDeck(normalized),
    );
    final resolved =
        result ??
        _deckStorage.getDeck(
          _deckStorage.getDeckId(normalized.replaceAll('::', '\x1f')) ??
              Int64.ZERO,
        );
    if (resolved == null) throw StateError('created deck was not found');
    return resolved;
  }

  /// Creates a child under [parentId], rejecting missing or filtered parents
  /// and an already-existing normalized child name. The child is selected
  /// after it has been persisted, matching Deck Picker creation behavior.
  Future<Deck> createSubdeck(Int64 parentId, String subdeckName) async {
    if (subdeckName.isEmpty || subdeckName.replaceAll('"', '').isEmpty) {
      throw ArgumentError.value(subdeckName, 'subdeckName');
    }
    final parent = _deckStorage.getDeck(parentId);
    if (parent == null) throw StateError('deck not found: $parentId');
    if (parent.kind is FilteredDeckKind) {
      throw StateError('normal deck required: $parentId');
    }

    String validate() {
      final currentParent = _deckStorage.getDeck(parentId);
      if (currentParent == null) throw StateError('deck not found: $parentId');
      if (currentParent.kind is FilteredDeckKind) {
        throw StateError('normal deck required: $parentId');
      }

      var fullName = normalizeDeckName(currentParent.name);
      final parentComponents = fullName.split('::');
      for (var count = 1; count < parentComponents.length; count++) {
        final ancestorName = parentComponents.take(count).join('::');
        final ancestorId = _deckStorage.getDeckId(
          ancestorName.replaceAll('::', '\x1f'),
        );
        final ancestor = ancestorId == null
            ? null
            : _deckStorage.getDeck(ancestorId);
        if (ancestor?.kind case FilteredDeckKind()) {
          throw StateError('filtered deck ancestor: $ancestorName');
        }
      }

      final childComponents = subdeckName
          .split('::')
          .map(normalizeDeckName)
          .toList(growable: false);
      for (var index = 0; index < childComponents.length; index++) {
        final candidateName = normalizeDeckName(
          '$fullName::${childComponents[index]}',
        );
        final candidateId = _deckStorage.getDeckId(
          candidateName.replaceAll('::', '\x1f'),
        );
        final candidate = candidateId == null
            ? null
            : _deckStorage.getDeck(candidateId);
        final isFinalComponent = index == childComponents.length - 1;
        if (candidate != null && !isFinalComponent) {
          if (candidate.kind is FilteredDeckKind) {
            throw StateError('filtered deck ancestor: ${candidate.name}');
          }
          // Core carries the stored parent spelling forward when a path
          // component resolves case-insensitively to an existing deck.
          fullName = candidate.name;
        } else if (candidate != null) {
          throw StateError('deck already exists: $candidateName');
        } else {
          fullName = candidateName;
        }
      }

      return fullName;
    }

    var fullName = validate();
    late Deck child;
    var createdDecks = <Deck>[];
    var previousCurrentDeckId = currentDeckId;
    final originalIds = <Int64>{};
    final committed = await runUndoableCollectionOperation(
      operation: CollectionUndoOperation.createDeck,
      captureSqlChanges: true,
      prepare: () async {
        fullName = validate();
        previousCurrentDeckId = currentDeckId;
        originalIds.addAll(_deckStorage.getAllDecks().map((deck) => deck.id));
        return true;
      },
      apply: () async {
        child = await getOrCreateNormalDeck(fullName);
        createdDecks = _deckStorage
            .getAllDecks()
            .where((deck) => !originalIds.contains(deck.id))
            .toList(growable: false);
        await selectDeck(child.id);
      },
      undo: () async {
        for (final deck in createdDecks.reversed) {
          _deckStorage.removeDeck(deck.id);
        }
        await selectDeck(previousCurrentDeckId);
      },
      redo: () async {
        for (final deck in createdDecks) {
          _deckStorage.addOrUpdateDeckWithExistingId(deck);
        }
        await selectDeck(child.id);
      },
    );
    if (!committed) throw StateError('subdeck creation was not committed');
    return child;
  }

  /// Renames a deck and its descendants, preserving their IDs and payloads.
  /// Returns false when the normalized target name is already the current name.
  /// The operation is atomic so a duplicate or filtered-ancestor failure does
  /// not leave partially renamed descendants or newly-created parent decks.
  Future<bool> renameDeck(Int64 deckId, String newName) async {
    if (newName.trim().isEmpty) throw ArgumentError.value(newName, 'newName');
    final sourceDeck = _deckStorage.getDeck(deckId);
    if (sourceDeck == null) throw StateError('deck not found: $deckId');

    final normalizedName = normalizeDeckName(newName);
    final sourceDecks = _deckStorage.deckWithChildren(deckId);
    final movedIds = sourceDecks.map((deck) => deck.id).toSet();
    final currentName = normalizeDeckName(sourceDeck.name);
    if (normalizedName == currentName) {
      await _flush();
      return false;
    }
    final targetComponents = normalizedName.split('::');
    final sourceComponents = currentName.split('::');
    if (targetComponents.length > sourceComponents.length &&
        compareUniCase(
              targetComponents.take(sourceComponents.length).join('::'),
              currentName,
            ) ==
            0) {
      throw StateError('cannot rename a deck into its own hierarchy');
    }

    final allDecks = _deckStorage.getAllDecksInNameOrder();
    final renamedNames = <String>[];
    for (final deck in sourceDecks) {
      final suffix = deck.name == sourceDeck.name
          ? ''
          : deck.name.substring(sourceDeck.name.length);
      renamedNames.add('$normalizedName$suffix');
    }
    if (renamedNames.toSet().length != renamedNames.length) {
      throw StateError('duplicate deck name');
    }
    final namesById = {for (final deck in allDecks) deck.id: deck.name};
    for (var index = 0; index < renamedNames.length; index++) {
      final existingId = _deckStorage.getDeckId(
        renamedNames[index].replaceAll('::', '\x1f'),
      );
      if (existingId != null &&
          (!movedIds.contains(existingId) ||
              namesById[existingId] != sourceDecks[index].name)) {
        throw StateError('duplicate deck name: ${renamedNames[index]}');
      }
    }

    final components = normalizedName.split('::');
    var ancestorName = '';
    for (final component in components.take(components.length - 1)) {
      ancestorName = ancestorName.isEmpty
          ? component
          : '$ancestorName::$component';
      final ancestorId = _deckStorage.getDeckId(
        ancestorName.replaceAll('::', '\x1f'),
      );
      if (ancestorId != null &&
          _deckStorage.getDeck(ancestorId)?.kind is FilteredDeckKind) {
        throw StateError('cannot rename a deck under a filtered deck');
      }
    }

    await runUndoableCollectionOperation(
      operation: CollectionUndoOperation.renameDeck,
      captureSqlChanges: true,
      apply: () async {
        var ancestorName = '';
        for (final component in components.take(components.length - 1)) {
          ancestorName = ancestorName.isEmpty
              ? component
              : '$ancestorName::$component';
          final nativeName = ancestorName.replaceAll('::', '\x1f');
          if (_deckStorage.getDeckId(nativeName) == null) {
            final initial = Deck.newNormal();
            _deckStorage.addDeck(
              Deck(
                name: ancestorName,
                common: initial.common,
                kind: initial.kind,
              ),
            );
          }
        }
        for (var index = 0; index < sourceDecks.length; index++) {
          final deck = sourceDecks[index];
          _deckStorage.updateDeck(
            Deck(
              id: deck.id,
              name: renamedNames[index],
              mtimeSecs: Int64(DateTime.now().millisecondsSinceEpoch ~/ 1000),
              usn: -1,
              common: deck.common,
              kind: deck.kind,
            ),
          );
        }
      },
    );
    return true;
  }

  Future<void> _unburyIfDayRolledOver(
    int today,
  ) => _withExternalCollectionMutation(() async {
    final lastUnburied = _readConfigInt('lastUnburied') ?? 0;
    if (!(lastUnburied < today || today + 7 < lastUnburied)) return;
    _database.execute('begin');
    try {
      _database.execute('''
UPDATE cards
SET queue = CASE
  WHEN type = 0 THEN 0
  WHEN type = 2 THEN 2
  WHEN type IN (1, 3) THEN CASE WHEN due > 1000000000 THEN 1 ELSE 3 END
  ELSE queue
END
WHERE queue IN (-2, -3)
''');
      _database.execute(
        'INSERT OR REPLACE INTO config (key, usn, mtime_secs, val) VALUES (?, -1, ?, ?)',
        [
          'lastUnburied',
          DateTime.now().millisecondsSinceEpoch ~/ 1000,
          utf8.encode(jsonEncode(today)),
        ],
      );
      _database.execute('commit');
      discardExistingNoteUpdateUndoHistory();
      await _flush();
    } catch (error, stackTrace) {
      try {
        _database.execute('rollback');
      } catch (_) {
        // Preserve the unbury failure.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  });

  int? _readConfigInt(String key) {
    final rows = _database.select('SELECT val FROM config WHERE key = ?', [
      key,
    ]);
    if (rows.isEmpty) return null;
    final value = _decodeJsonValue(rows.single['val']);
    return value is int ? value : null;
  }

  BigInt? _readConfigJsonInteger(String key) {
    final rows = _database.select('SELECT val FROM config WHERE key = ?', [
      key,
    ]);
    if (rows.isEmpty) return null;
    final raw = rows.single['val'];
    if (raw is! List<int> || _hasUtf8Bom(raw)) return null;
    final String value;
    try {
      value = utf8
          .decode(raw)
          .replaceAll(RegExp(r'^[ \t\r\n]+|[ \t\r\n]+$'), '');
    } on FormatException {
      return null;
    }
    if (value == '-0' || !RegExp(r'^-?(?:0|[1-9][0-9]*)$').hasMatch(value)) {
      return null;
    }
    try {
      return BigInt.parse(value);
    } on FormatException {
      return null;
    }
  }

  /// Reads an integer JSON config value without routing it through a JS number.
  Int64? _readConfigInt64(String key) {
    final rows = _database.select('SELECT val FROM config WHERE key = ?', [
      key,
    ]);
    if (rows.isEmpty) return null;
    final raw = rows.single['val'];
    if (raw is! List<int> || _hasUtf8Bom(raw)) return null;
    final String value;
    try {
      value = utf8
          .decode(raw)
          .replaceAll(RegExp(r'^[ \t\r\n]+|[ \t\r\n]+$'), '');
    } on FormatException {
      return null;
    }
    if (value == '-0' || !RegExp(r'^-?(?:0|[1-9][0-9]*)$').hasMatch(value)) {
      return null;
    }
    try {
      final parsed = BigInt.parse(value);
      if (parsed < BigInt.parse('-9223372036854775808') ||
          parsed > BigInt.parse('9223372036854775807')) {
        return null;
      }
      return Int64.parseInt(value);
    } on FormatException {
      return null;
    } on RangeError {
      return null;
    }
  }

  Future<void> _writeConfigValue(String key, String encodedJson) async {
    await _withExternalCollectionMutation(() {
      _writeConfigValueSync(key, encodedJson);
      discardExistingNoteUpdateUndoHistory();
    });
    await _flushIfAutocommit();
  }

  void _writeConfigValueSync(String key, String encodedJson) {
    _database.execute(
      'INSERT OR REPLACE INTO config (key, usn, mtime_secs, val) VALUES (?, -1, ?, ?)',
      [
        key,
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        utf8.encode(encodedJson),
      ],
    );
  }

  bool? _readConfigBool(String key) {
    final rows = _database.select('SELECT val FROM config WHERE key = ?', [
      key,
    ]);
    if (rows.isEmpty) return null;
    final value = _decodeJsonValue(rows.single['val']);
    return value is bool ? value : null;
  }

  static Map<String, Object?> _decodeJsonObjectOrEmpty(Object? value) {
    if (value == null || value == '') return const {};
    final decoded = _decodeJsonValue(value);
    if (decoded is Map<String, Object?>) return decoded;
    throw const FormatException('Invalid collection config JSON object');
  }

  static Object? _decodeJsonValue(Object? value) {
    final text = switch (value) {
      String string => string,
      Uint8List bytes => utf8.decode(bytes),
      List<int> bytes => utf8.decode(bytes),
      _ => throw FormatException('Invalid JSON config value: $value'),
    };
    return jsonDecode(text);
  }

  static int? _optionalJsonInt(Object? value) => value is int ? value : null;

  /// Returns a stored card, or null when no card has [id].
  Future<Card?> getCard(CardId id) async {
    final rows = _database.select(
      'SELECT id, nid, did, ord, cast(mod AS integer), usn, type, queue, '
      'due, cast(ivl AS integer), factor, reps, lapses, left, odue, odid, '
      'flags, data FROM cards WHERE id = ?',
      [_toSqlInt64(id)],
    );
    return rows.isEmpty ? null : _cardFromRow(rows.first);
  }

  /// Reads the current scheduling state for a review card in a normal deck.
  ///
  /// The card's assigned deck must be a stored normal deck. The card's due
  /// day is clamped to Core's current collection day before projecting, and
  /// both that day and elapsed-day calculation use one timing snapshot. This
  /// is a read-only projection; it does not resolve filtered-deck preview
  /// state or derive FSRS memory state.
  Future<ReviewCardState> currentReviewCardStateForNow({
    required CardId cardId,
    DateTime? now,
  }) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    _validateNormalReviewCard(card);
    return _currentReviewCardStateForCardAtTiming(
      card,
      timingTodayForNow(now: now),
    );
  }

  /// Reads the current state for a Review card in a filtered deck that
  /// reschedules cards.
  ///
  /// Core uses the card's nonzero original due day, falling back to its stored
  /// due day, without clamping it to today's collection day. Both the due
  /// resolution and elapsed-day calculation use the supplied timing snapshot.
  /// This is a read-only projection of the unwrapped Review state; it does not
  /// read deck config, revlogs, or load-balancer history.
  Future<ReviewCardState> currentReschedulingFilteredReviewCardStateForNow({
    required CardId cardId,
    DateTime? now,
  }) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    if (card.ctype != CardType.review) {
      throw StateError('card is not a review card: $cardId');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    final kind = deck.kind;
    if (kind is! FilteredDeckKind) {
      throw StateError('filtered deck required: ${card.deckId}');
    }
    if (!kind.value.reschedule) {
      throw StateError('filtered deck does not reschedule cards: ${deck.id}');
    }

    final timing = timingTodayForNow(now: now);
    final effectiveDue = card.originalDue != 0 ? card.originalDue : card.due;
    return ReviewCardState.fromCard(
      card,
      effectiveDue: effectiveDue,
      daysElapsed: timing.daysElapsed,
    );
  }

  /// Calculates current and Again/Hard/Good/Easy states for a stored Review
  /// card assigned to a rescheduling filtered deck, wrapping each state in
  /// Core's filtered-rescheduling protocol shape.
  ///
  /// One collection timing snapshot is shared by current-state elapsed days,
  /// FSRS history and next-state derivation, and optional load-balancer
  /// resolution. The home deck supplies the scheduler config; missing config
  /// rows use Core defaults. This is read-only and does not apply or persist
  /// answers.
  Future<protoScheduler.SchedulingStates>
  reschedulingFilteredReviewCardSchedulingStatesForCardForNow({
    required CardId cardId,
    required ReviewSchedulingContext baseContext,
    required bool loadBalancerEnabled,
    required BigInt? fuzzSeed,
    DateTime? now,
  }) async {
    late final Card card;
    try {
      final storedCard = await getCard(cardId);
      if (storedCard == null) throw StateError('card not found: $cardId');
      card = storedCard;
    } on InvalidModelValue catch (error) {
      throw StateError('invalid stored card value: $error');
    }
    if (card.ctype != CardType.review) {
      throw StateError('card is not a review card: $cardId');
    }

    final filteredDeck = _deckStorage.getDeck(card.deckId);
    if (filteredDeck == null) {
      throw StateError('deck not found: ${card.deckId}');
    }
    final filteredKind = filteredDeck.kind;
    if (filteredKind is! FilteredDeckKind) {
      throw StateError('filtered deck required: ${card.deckId}');
    }
    if (!filteredKind.value.reschedule) {
      throw StateError(
        'filtered deck does not reschedule cards: ${filteredDeck.id}',
      );
    }
    if (card.originalDeckId == Int64.ZERO) {
      throw StateError('card has no original deck ID: $cardId');
    }
    final homeDeck = _deckStorage.getDeck(card.originalDeckId);
    if (homeDeck == null) {
      throw StateError('home deck not found: ${card.originalDeckId}');
    }
    if (homeDeck.kind is! NormalDeckKind) {
      throw StateError('home deck is not a normal deck: ${homeDeck.id}');
    }
    final deckConfigId = homeDeck.configId;
    if (deckConfigId == null || deckConfigId == Int64.ZERO) {
      throw StateError('home deck has no config ID: ${homeDeck.id}');
    }

    final storedConfig = _deckConfigStorage.getDeckConfig(deckConfigId);
    final config =
        storedConfig ??
        DeckConfig(id: deckConfigId, inner: DeckConfig.defaults().inner);
    final timing = timingTodayForNow(now: now);
    final fsrsEnabled = readCollectionConfig('fsrs') == true;
    final context = baseContext
        .withDeckConfig(config)
        .withFsrsShortTermSettings(
          allowShortTerm: allowsFsrsShortTerm(
            fsrsEnabled: fsrsEnabled,
            params: config.fsrsParams,
          ),
          shortTermWithStepsEnabled:
              readCollectionConfig('fsrs_short_term_with_steps_enabled') ==
              true,
        );
    final effectiveDue = card.originalDue != 0 ? card.originalDue : card.due;
    var state = ReviewCardState.fromCard(
      card,
      effectiveDue: effectiveDue,
      daysElapsed: timing.daysElapsed,
    );
    if (fsrsEnabled && card.memoryState == null) {
      final revlogs = _revlogStorage.getRevlogEntriesForCard(card.id)
        ..sort((a, b) => a.id.value.compareTo(b.id.value));
      final memoryState = computeFsrsMemoryState(
        revlogs: revlogs,
        nextDayAt: TimestampSecs(timing.nextDayAt),
        params: config.fsrsParams,
        historicalRetention: config.inner.historicalRetention,
        ignoreRevlogsBefore: _ignoreRevlogsBefore(config),
      );
      if (memoryState != null) {
        state = ReviewCardState(
          scheduledDays: state.scheduledDays,
          elapsedDays: state.elapsedDays,
          easeFactor: state.easeFactor,
          lapses: state.lapses,
          leeched: state.leeched,
          memoryState: memoryState,
        );
      }
    }
    var resolvedContext = context;
    if (fsrsEnabled) {
      final lastReviewTime =
          card.lastReviewTimeSecs ?? _revlogStorage.timeOfLastReview(card.id);
      final elapsedSeconds = lastReviewTime == null
          ? 0
          : (timing.nextDayAt - lastReviewTime.toInt()).toInt();
      final daysElapsed = elapsedSeconds <= 0 ? 0 : elapsedSeconds ~/ 86400;
      final calculated = computeFsrsNextStates(
        currentMemoryState: state.memoryState,
        daysElapsed: daysElapsed,
        desiredRetention: homeDeck.effectiveDesiredRetention(config.inner),
        params: config.fsrsParams,
      );
      resolvedContext = resolvedContext.withFsrsNextStates(
        FsrsReviewNextStates(
          again: FsrsReviewNextState(
            interval: calculated.again.interval,
            memoryState: calculated.again.memoryState,
          ),
          hard: FsrsReviewNextState(
            interval: calculated.hard.interval,
            memoryState: calculated.hard.memoryState,
          ),
          good: FsrsReviewNextState(
            interval: calculated.good.interval,
            memoryState: calculated.good.memoryState,
          ),
          easy: FsrsReviewNextState(
            interval: calculated.easy.interval,
            memoryState: calculated.easy.memoryState,
          ),
        ),
      );
    }
    if (loadBalancerEnabled) {
      final loadBalancerContext = await _loadBalancerContextForTiming(
        timing,
        additionalConfigs: storedConfig == null
            ? {deckConfigId: config}
            : const {},
      );
      final noteId = config.inner.buryReviews ? card.noteId : null;
      resolvedContext = resolvedContext.withLoadBalancedIntervalResolver(
        loadBalancerContext.reviewIntervalResolver(
          deckConfigId: deckConfigId,
          noteId: noteId,
          fuzzSeed: fuzzSeed,
        ),
      );
    }

    final transitions = state.nextStates(resolvedContext);
    protoScheduler.SchedulingState wrap(ReviewCardTransition transition) =>
        protoScheduler.SchedulingState(
          filtered: protoScheduler.SchedulingState_Filtered(
            rescheduling: protoScheduler.SchedulingState_ReschedulingFilter(
              originalState: _reviewCardTransitionToNormalProto(transition),
            ),
          ),
        );

    return protoScheduler.SchedulingStates(
      current: wrap(transitions.current),
      again: wrap(transitions.again),
      hard: wrap(transitions.hard),
      good: wrap(transitions.good),
      easy: wrap(transitions.easy),
    );
  }

  protoScheduler.SchedulingState_Normal _reviewCardTransitionToNormalProto(
    ReviewCardTransition transition,
  ) {
    final review = transition.review;
    final reviewProto = protoScheduler.SchedulingState_Review(
      scheduledDays: review.scheduledDays,
      elapsedDays: review.elapsedDays,
      easeFactor: review.easeFactor,
      lapses: review.lapses,
      leeched: review.leeched,
      memoryState: review.memoryState?.toProto(),
    );
    return switch (transition.kind) {
      ReviewScheduleKind.review => protoScheduler.SchedulingState_Normal(
        review: reviewProto,
      ),
      ReviewScheduleKind.relearning => protoScheduler.SchedulingState_Normal(
        relearning: protoScheduler.SchedulingState_Relearning(
          review: reviewProto,
          learning: protoScheduler.SchedulingState_Learning(
            remainingSteps: transition.learning!.remainingSteps,
            scheduledSecs: transition.learning!.scheduledSecs,
            elapsedSecs: transition.learning!.elapsedSecs,
            memoryState: transition.learning!.memoryState?.toProto(),
          ),
        ),
      ),
    };
  }

  /// Reads the current New state for a card in a rescheduling filtered deck.
  ///
  /// Core uses the card's nonzero original due value, falling back to its
  /// stored due value, and clamps the resulting New position to zero. This
  /// read-only projection does not read deck config, revlogs, or load-balancer
  /// cache/history and does not calculate answer outcomes.
  Future<NewCardState> currentReschedulingFilteredNewCardState({
    required CardId cardId,
  }) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    if (card.ctype != CardType.newCard) {
      throw StateError('card is not a new card: $cardId');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    final kind = deck.kind;
    if (kind is! FilteredDeckKind) {
      throw StateError('filtered deck required: ${card.deckId}');
    }
    if (!kind.value.reschedule) {
      throw StateError('filtered deck does not reschedule cards: ${deck.id}');
    }

    final effectiveDue = card.originalDue != 0 ? card.originalDue : card.due;
    return NewCardState(position: max(effectiveDue, 0));
  }

  /// Reads the current state for a Learn card in a rescheduling filtered deck.
  ///
  /// [scheduledSecs] and [elapsedSecs] are resolved by the caller from Core's
  /// current learning step and scheduler timing snapshot. Neither value is
  /// inferred from stored queue, due, or timestamps. This read-only projection
  /// preserves stored remaining steps and memory state, and does not read deck
  /// config, revlogs, or load-balancer cache/history.
  Future<LearningCardState> currentReschedulingFilteredLearningCardState({
    required CardId cardId,
    required int scheduledSecs,
    required int elapsedSecs,
  }) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    if (card.ctype != CardType.learn) {
      throw StateError('card is not a learning card: $cardId');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    final kind = deck.kind;
    if (kind is! FilteredDeckKind) {
      throw StateError('filtered deck required: ${card.deckId}');
    }
    if (!kind.value.reschedule) {
      throw StateError('filtered deck does not reschedule cards: ${deck.id}');
    }

    return LearningCardState.fromCard(
      card,
      scheduledSecs: scheduledSecs,
      elapsedSecs: elapsedSecs,
    );
  }

  /// Reads the paired current Relearn state for a card in a rescheduling
  /// filtered deck.
  ///
  /// [scheduledSecs] and [elapsedSecs] are resolved by the caller from Core's
  /// current relearning step and scheduler timing snapshot. Neither value is
  /// inferred from stored queue, due, or timestamps. This read-only projection
  /// preserves stored remaining steps and review fields, and does not read deck
  /// config, revlogs, or load-balancer cache/history.
  Future<RelearningCardState> currentReschedulingFilteredRelearningCardState({
    required CardId cardId,
    required int scheduledSecs,
    required int elapsedSecs,
  }) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    if (card.ctype != CardType.relearn) {
      throw StateError('card is not a relearning card: $cardId');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    final kind = deck.kind;
    if (kind is! FilteredDeckKind) {
      throw StateError('filtered deck required: ${card.deckId}');
    }
    if (!kind.value.reschedule) {
      throw StateError('filtered deck does not reschedule cards: ${deck.id}');
    }

    return RelearningCardState.fromCard(
      card,
      scheduledSecs: scheduledSecs,
      elapsedSecs: elapsedSecs,
    );
  }

  /// Reads and wraps the current state of a stored card in a rescheduling
  /// filtered deck in Core's generated [protoScheduler.SchedulingState] shape.
  ///
  /// Learn and Relearn cards require caller-resolved [scheduledSecs] and
  /// [elapsedSecs] from the same scheduler snapshot. These values are never
  /// inferred from stored queue, due, or timestamps. Review state uses the
  /// supplied [now] to resolve one collection timing snapshot. This read-only
  /// method delegates the current-state calculations to the existing card
  /// projections and does not calculate answer states or mutate collection
  /// data.
  Future<protoScheduler.SchedulingState>
  currentReschedulingFilteredCardSchedulingState({
    required CardId cardId,
    int? scheduledSecs,
    int? elapsedSecs,
    DateTime? now,
  }) async {
    Card card;
    try {
      final storedCard = await getCard(cardId);
      if (storedCard == null) throw StateError('card not found: $cardId');
      card = storedCard;
    } on InvalidModelValue catch (error) {
      throw StateError('unsupported card type or stored card value: $error');
    }

    final protoScheduler.SchedulingState_Normal normal = await switch (card
        .ctype) {
      CardType.newCard => () async {
        final state = await currentReschedulingFilteredNewCardState(
          cardId: cardId,
        );
        return protoScheduler.SchedulingState_Normal(
          new_1: protoScheduler.SchedulingState_New(position: state.position),
        );
      }(),
      CardType.learn => () async {
        if (scheduledSecs == null || elapsedSecs == null) {
          throw StateError(
            'scheduledSecs and elapsedSecs are required for Learn cards',
          );
        }
        final state = await currentReschedulingFilteredLearningCardState(
          cardId: cardId,
          scheduledSecs: scheduledSecs,
          elapsedSecs: elapsedSecs,
        );
        return protoScheduler.SchedulingState_Normal(
          learning: protoScheduler.SchedulingState_Learning(
            remainingSteps: state.remainingSteps,
            scheduledSecs: state.scheduledSecs,
            elapsedSecs: state.elapsedSecs,
            memoryState: state.memoryState?.toProto(),
          ),
        );
      }(),
      CardType.review => () async {
        final state = await currentReschedulingFilteredReviewCardStateForNow(
          cardId: cardId,
          now: now,
        );
        return protoScheduler.SchedulingState_Normal(
          review: protoScheduler.SchedulingState_Review(
            scheduledDays: state.scheduledDays,
            elapsedDays: state.elapsedDays,
            easeFactor: state.easeFactor,
            lapses: state.lapses,
            leeched: state.leeched,
            memoryState: state.memoryState?.toProto(),
          ),
        );
      }(),
      CardType.relearn => () async {
        if (scheduledSecs == null || elapsedSecs == null) {
          throw StateError(
            'scheduledSecs and elapsedSecs are required for Relearn cards',
          );
        }
        final state = await currentReschedulingFilteredRelearningCardState(
          cardId: cardId,
          scheduledSecs: scheduledSecs,
          elapsedSecs: elapsedSecs,
        );
        return protoScheduler.SchedulingState_Normal(
          relearning: protoScheduler.SchedulingState_Relearning(
            review: protoScheduler.SchedulingState_Review(
              scheduledDays: state.review.scheduledDays,
              elapsedDays: state.review.elapsedDays,
              easeFactor: state.review.easeFactor,
              lapses: state.review.lapses,
              leeched: state.review.leeched,
              memoryState: state.review.memoryState?.toProto(),
            ),
            learning: protoScheduler.SchedulingState_Learning(
              remainingSteps: state.learning.remainingSteps,
              scheduledSecs: state.learning.scheduledSecs,
              elapsedSecs: state.learning.elapsedSecs,
              memoryState: state.learning.memoryState?.toProto(),
            ),
          ),
        );
      }(),
    };

    return protoScheduler.SchedulingState(
      filtered: protoScheduler.SchedulingState_Filtered(
        rescheduling: protoScheduler.SchedulingState_ReschedulingFilter(
          originalState: normal,
        ),
      ),
    );
  }

  ReviewCardState _currentReviewCardStateForCardAtTiming(
    Card card,
    SchedTimingToday timing,
  ) {
    return ReviewCardState.fromCard(
      card,
      effectiveDue: min(card.due, timing.daysElapsed),
      daysElapsed: timing.daysElapsed,
    );
  }

  /// Calculates current and Again/Hard/Good/Easy states for a stored New card
  /// assigned to a rescheduling filtered deck, wrapping each state in Core's
  /// filtered-rescheduling protocol shape.
  ///
  /// The current position uses the filtered card's nonzero original due value,
  /// otherwise its stored due value, and clamps negative values to zero. The
  /// answer transitions use the original home deck's scheduler config, with
  /// Core defaults when the config row is absent, and collection FSRS
  /// short-term settings. Other dynamic values from [baseContext] are
  /// preserved. This read-only path does not read revlogs, FSRS memory
  /// history, or load-balancer cache/history, and does not persist answers.
  Future<protoScheduler.SchedulingStates>
  reschedulingFilteredNewCardSchedulingStatesForCard({
    required CardId cardId,
    required ReviewSchedulingContext baseContext,
  }) async {
    late final Card card;
    try {
      final storedCard = await getCard(cardId);
      if (storedCard == null) throw StateError('card not found: $cardId');
      card = storedCard;
    } on InvalidModelValue catch (error) {
      throw StateError('invalid stored card value: $error');
    }
    if (card.ctype != CardType.newCard) {
      throw StateError('card is not a new card: $cardId');
    }

    final filteredDeck = _deckStorage.getDeck(card.deckId);
    if (filteredDeck == null) {
      throw StateError('deck not found: ${card.deckId}');
    }
    final filteredKind = filteredDeck.kind;
    if (filteredKind is! FilteredDeckKind) {
      throw StateError('filtered deck required: ${card.deckId}');
    }
    if (!filteredKind.value.reschedule) {
      throw StateError(
        'filtered deck does not reschedule cards: ${filteredDeck.id}',
      );
    }
    if (card.originalDeckId == Int64.ZERO) {
      throw StateError('card has no original deck ID: $cardId');
    }
    final homeDeck = _deckStorage.getDeck(card.originalDeckId);
    if (homeDeck == null) {
      throw StateError('home deck not found: ${card.originalDeckId}');
    }
    if (homeDeck.kind is! NormalDeckKind) {
      throw StateError('home deck is not a normal deck: ${homeDeck.id}');
    }
    final deckConfigId = homeDeck.configId;
    if (deckConfigId == null || deckConfigId == Int64.ZERO) {
      throw StateError('home deck has no config ID: ${homeDeck.id}');
    }

    final storedConfig = _deckConfigStorage.getDeckConfig(deckConfigId);
    final config =
        storedConfig ??
        DeckConfig(id: deckConfigId, inner: DeckConfig.defaults().inner);
    final context = baseContext
        .withDeckConfig(config)
        .withFsrsShortTermSettings(
          allowShortTerm: allowsFsrsShortTerm(
            fsrsEnabled: readCollectionConfig('fsrs') == true,
            params: config.fsrsParams,
          ),
          shortTermWithStepsEnabled:
              readCollectionConfig('fsrs_short_term_with_steps_enabled') ==
              true,
        );
    final currentState = await currentReschedulingFilteredNewCardState(
      cardId: cardId,
    );
    final transitions = NewCardState(
      position: currentState.position,
    ).nextStates(context);

    protoScheduler.SchedulingState wrap(LearningCardTransition transition) =>
        protoScheduler.SchedulingState(
          filtered: protoScheduler.SchedulingState_Filtered(
            rescheduling: protoScheduler.SchedulingState_ReschedulingFilter(
              originalState: _newCardTransitionToNormalProto(transition),
            ),
          ),
        );

    return protoScheduler.SchedulingStates(
      current: wrap(transitions.current),
      again: wrap(transitions.again),
      hard: wrap(transitions.hard),
      good: wrap(transitions.good),
      easy: wrap(transitions.easy),
    );
  }

  protoScheduler.SchedulingState_Normal _newCardTransitionToNormalProto(
    LearningCardTransition transition,
  ) => switch (transition.kind) {
    LearningTransitionKind.newCard => protoScheduler.SchedulingState_Normal(
      new_1: protoScheduler.SchedulingState_New(
        position: transition.newCard!.position,
      ),
    ),
    LearningTransitionKind.learning => protoScheduler.SchedulingState_Normal(
      learning: protoScheduler.SchedulingState_Learning(
        remainingSteps: transition.learning!.remainingSteps,
        scheduledSecs: transition.learning!.scheduledSecs,
        elapsedSecs: transition.learning!.elapsedSecs,
        memoryState: transition.learning!.memoryState?.toProto(),
      ),
    ),
    LearningTransitionKind.review => protoScheduler.SchedulingState_Normal(
      review: protoScheduler.SchedulingState_Review(
        scheduledDays: transition.review!.scheduledDays,
        elapsedDays: transition.review!.elapsedDays,
        easeFactor: transition.review!.easeFactor,
        lapses: transition.review!.lapses,
        leeched: transition.review!.leeched,
        memoryState: transition.review!.memoryState?.toProto(),
      ),
    ),
    LearningTransitionKind.relearning => throw StateError(
      'New card transition cannot be relearning',
    ),
  };

  /// Calculates current and Again/Hard/Good/Easy states for a stored Learn
  /// card assigned to a rescheduling filtered deck, wrapping each state in
  /// Core's filtered-rescheduling protocol shape.
  ///
  /// [scheduledSecs] is the current learning-step delay resolved by the
  /// caller, and [elapsedSecs] comes from the same scheduler timing snapshot.
  /// Neither value is inferred from stored queue, due, or timestamps. The
  /// stored remaining steps and memory state are projected by
  /// [LearningCardState.fromCard]. Answer transitions use the home deck's
  /// scheduler config, with Core defaults when the config row is absent, and
  /// collection FSRS short-term settings. Other dynamic values from
  /// [baseContext] are preserved. This read-only path does not read revlogs,
  /// FSRS memory history, or load-balancer cache/history, and does not persist
  /// answers.
  Future<protoScheduler.SchedulingStates>
  reschedulingFilteredLearningCardSchedulingStatesForCard({
    required CardId cardId,
    required int scheduledSecs,
    required int elapsedSecs,
    required ReviewSchedulingContext baseContext,
  }) async {
    late final Card card;
    try {
      final storedCard = await getCard(cardId);
      if (storedCard == null) throw StateError('card not found: $cardId');
      card = storedCard;
    } on InvalidModelValue catch (error) {
      throw StateError('invalid stored card value: $error');
    }
    if (card.ctype != CardType.learn) {
      throw StateError('card is not a learning card: $cardId');
    }

    final filteredDeck = _deckStorage.getDeck(card.deckId);
    if (filteredDeck == null) {
      throw StateError('deck not found: ${card.deckId}');
    }
    final filteredKind = filteredDeck.kind;
    if (filteredKind is! FilteredDeckKind) {
      throw StateError('filtered deck required: ${card.deckId}');
    }
    if (!filteredKind.value.reschedule) {
      throw StateError(
        'filtered deck does not reschedule cards: ${filteredDeck.id}',
      );
    }
    if (card.originalDeckId == Int64.ZERO) {
      throw StateError('card has no original deck ID: $cardId');
    }
    final homeDeck = _deckStorage.getDeck(card.originalDeckId);
    if (homeDeck == null) {
      throw StateError('home deck not found: ${card.originalDeckId}');
    }
    if (homeDeck.kind is! NormalDeckKind) {
      throw StateError('home deck is not a normal deck: ${homeDeck.id}');
    }
    final deckConfigId = homeDeck.configId;
    if (deckConfigId == null || deckConfigId == Int64.ZERO) {
      throw StateError('home deck has no config ID: ${homeDeck.id}');
    }

    final storedConfig = _deckConfigStorage.getDeckConfig(deckConfigId);
    final config =
        storedConfig ??
        DeckConfig(id: deckConfigId, inner: DeckConfig.defaults().inner);
    final context = baseContext
        .withDeckConfig(config)
        .withFsrsShortTermSettings(
          allowShortTerm: allowsFsrsShortTerm(
            fsrsEnabled: readCollectionConfig('fsrs') == true,
            params: config.fsrsParams,
          ),
          shortTermWithStepsEnabled:
              readCollectionConfig('fsrs_short_term_with_steps_enabled') ==
              true,
        );
    final transitions = LearningCardState.fromCard(
      card,
      scheduledSecs: scheduledSecs,
      elapsedSecs: elapsedSecs,
    ).nextStates(context);

    protoScheduler.SchedulingState wrap(LearningCardTransition transition) =>
        protoScheduler.SchedulingState(
          filtered: protoScheduler.SchedulingState_Filtered(
            rescheduling: protoScheduler.SchedulingState_ReschedulingFilter(
              originalState: _learningCardTransitionToNormalProto(transition),
            ),
          ),
        );

    return protoScheduler.SchedulingStates(
      current: wrap(transitions.current),
      again: wrap(transitions.again),
      hard: wrap(transitions.hard),
      good: wrap(transitions.good),
      easy: wrap(transitions.easy),
    );
  }

  protoScheduler.SchedulingState_Normal _learningCardTransitionToNormalProto(
    LearningCardTransition transition,
  ) => switch (transition.kind) {
    LearningTransitionKind.learning => protoScheduler.SchedulingState_Normal(
      learning: protoScheduler.SchedulingState_Learning(
        remainingSteps: transition.learning!.remainingSteps,
        scheduledSecs: transition.learning!.scheduledSecs,
        elapsedSecs: transition.learning!.elapsedSecs,
        memoryState: transition.learning!.memoryState?.toProto(),
      ),
    ),
    LearningTransitionKind.review => protoScheduler.SchedulingState_Normal(
      review: protoScheduler.SchedulingState_Review(
        scheduledDays: transition.review!.scheduledDays,
        elapsedDays: transition.review!.elapsedDays,
        easeFactor: transition.review!.easeFactor,
        lapses: transition.review!.lapses,
        leeched: transition.review!.leeched,
        memoryState: transition.review!.memoryState?.toProto(),
      ),
    ),
    LearningTransitionKind.newCard => throw StateError(
      'Learn card transition cannot be New',
    ),
    LearningTransitionKind.relearning => throw StateError(
      'Learn card transition cannot be Relearn',
    ),
  };

  /// Calculates current and Again/Hard/Good/Easy states for a stored Relearn
  /// card assigned to a rescheduling filtered deck, wrapping each state in
  /// Core's filtered-rescheduling protocol shape.
  ///
  /// [scheduledSecs] and [elapsedSecs] are caller-resolved from the same
  /// scheduler snapshot. The card's original/home deck supplies the scheduler
  /// config; missing config rows use Core defaults. Collection FSRS short-term
  /// settings are composed with [baseContext] while retaining its dynamic
  /// values. This read-only method does not read revlogs, FSRS history, or
  /// load-balancer cache/history, and does not persist answers.
  Future<protoScheduler.SchedulingStates>
  reschedulingFilteredRelearningCardSchedulingStatesForCard({
    required CardId cardId,
    required int scheduledSecs,
    required int elapsedSecs,
    required ReviewSchedulingContext baseContext,
  }) async {
    late final Card card;
    try {
      final storedCard = await getCard(cardId);
      if (storedCard == null) throw StateError('card not found: $cardId');
      card = storedCard;
    } on InvalidModelValue catch (error) {
      throw StateError('invalid stored card value: $error');
    }
    if (card.ctype != CardType.relearn) {
      throw StateError('card is not a Relearn card: $cardId');
    }

    final filteredDeck = _deckStorage.getDeck(card.deckId);
    if (filteredDeck == null) {
      throw StateError('deck not found: ${card.deckId}');
    }
    final filteredKind = filteredDeck.kind;
    if (filteredKind is! FilteredDeckKind) {
      throw StateError('filtered deck required: ${card.deckId}');
    }
    if (!filteredKind.value.reschedule) {
      throw StateError(
        'filtered deck does not reschedule cards: ${filteredDeck.id}',
      );
    }
    if (card.originalDeckId == Int64.ZERO) {
      throw StateError('card has no original deck ID: $cardId');
    }
    final homeDeck = _deckStorage.getDeck(card.originalDeckId);
    if (homeDeck == null) {
      throw StateError('home deck not found: ${card.originalDeckId}');
    }
    if (homeDeck.kind is! NormalDeckKind) {
      throw StateError('home deck is not a normal deck: ${homeDeck.id}');
    }
    final deckConfigId = homeDeck.configId;
    if (deckConfigId == null || deckConfigId == Int64.ZERO) {
      throw StateError('home deck has no config ID: ${homeDeck.id}');
    }

    final storedConfig = _deckConfigStorage.getDeckConfig(deckConfigId);
    final config =
        storedConfig ??
        DeckConfig(id: deckConfigId, inner: DeckConfig.defaults().inner);
    final context = baseContext
        .withDeckConfig(config)
        .withFsrsShortTermSettings(
          allowShortTerm: allowsFsrsShortTerm(
            fsrsEnabled: readCollectionConfig('fsrs') == true,
            params: config.fsrsParams,
          ),
          shortTermWithStepsEnabled:
              readCollectionConfig('fsrs_short_term_with_steps_enabled') ==
              true,
        );
    final transitions = RelearningCardState.fromCard(
      card,
      scheduledSecs: scheduledSecs,
      elapsedSecs: elapsedSecs,
    ).nextStates(context);

    protoScheduler.SchedulingState wrap(LearningCardTransition transition) =>
        protoScheduler.SchedulingState(
          filtered: protoScheduler.SchedulingState_Filtered(
            rescheduling: protoScheduler.SchedulingState_ReschedulingFilter(
              originalState: _relearningCardTransitionToNormalProto(transition),
            ),
          ),
        );

    return protoScheduler.SchedulingStates(
      current: wrap(transitions.current),
      again: wrap(transitions.again),
      hard: wrap(transitions.hard),
      good: wrap(transitions.good),
      easy: wrap(transitions.easy),
    );
  }

  protoScheduler.SchedulingState_Normal _relearningCardTransitionToNormalProto(
    LearningCardTransition transition,
  ) => switch (transition.kind) {
    LearningTransitionKind.relearning => protoScheduler.SchedulingState_Normal(
      relearning: protoScheduler.SchedulingState_Relearning(
        learning: protoScheduler.SchedulingState_Learning(
          remainingSteps: transition.learning!.remainingSteps,
          scheduledSecs: transition.learning!.scheduledSecs,
          elapsedSecs: transition.learning!.elapsedSecs,
          memoryState: transition.learning!.memoryState?.toProto(),
        ),
        review: protoScheduler.SchedulingState_Review(
          scheduledDays: transition.review!.scheduledDays,
          elapsedDays: transition.review!.elapsedDays,
          easeFactor: transition.review!.easeFactor,
          lapses: transition.review!.lapses,
          leeched: transition.review!.leeched,
          memoryState: transition.review!.memoryState?.toProto(),
        ),
      ),
    ),
    LearningTransitionKind.learning => protoScheduler.SchedulingState_Normal(
      learning: protoScheduler.SchedulingState_Learning(
        remainingSteps: transition.learning!.remainingSteps,
        scheduledSecs: transition.learning!.scheduledSecs,
        elapsedSecs: transition.learning!.elapsedSecs,
        memoryState: transition.learning!.memoryState?.toProto(),
      ),
    ),
    LearningTransitionKind.review => protoScheduler.SchedulingState_Normal(
      review: protoScheduler.SchedulingState_Review(
        scheduledDays: transition.review!.scheduledDays,
        elapsedDays: transition.review!.elapsedDays,
        easeFactor: transition.review!.easeFactor,
        lapses: transition.review!.lapses,
        leeched: transition.review!.leeched,
        memoryState: transition.review!.memoryState?.toProto(),
      ),
    ),
    LearningTransitionKind.newCard => throw StateError(
      'Relearn card transition cannot be New',
    ),
  };

  Deck _validateNormalReviewCard(Card card) {
    final cardId = card.id;
    if (card.ctype != CardType.review) {
      throw StateError('card is not a review card: $cardId');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    if (deck.kind is FilteredDeckKind) {
      throw StateError('filtered deck is not supported: ${card.deckId}');
    }
    return deck;
  }

  /// Calculates the four answer-button states for a stored normal-deck new
  /// card using its stored position and resolved deck scheduler config.
  ///
  /// The stored due value is clamped to zero before constructing Core's
  /// [NewCardState]. [baseContext] supplies dynamic scheduler inputs; the
  /// normalized deck config and collection FSRS short-term flags are
  /// projected without replacing caller-owned context fields. Missing config
  /// rows use Core defaults. This read-only path does not read revlogs, FSRS
  /// memory history, or load-balancer cache/history, and does not persist
  /// answer results.
  Future<LearningCardSchedulingStates> newCardSchedulingStatesForCard({
    required CardId cardId,
    required ReviewSchedulingContext baseContext,
  }) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    if (card.ctype != CardType.newCard) {
      throw StateError('card is not a new card: $cardId');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    if (deck.kind is FilteredDeckKind) {
      throw StateError('filtered deck is not supported: ${card.deckId}');
    }
    final deckConfigId = deck.configId;
    if (deckConfigId == null || deckConfigId == Int64.ZERO) {
      throw StateError('deck has no config ID: ${deck.id}');
    }
    final storedConfig = _deckConfigStorage.getDeckConfig(deckConfigId);
    final config =
        storedConfig ??
        DeckConfig(id: deckConfigId, inner: DeckConfig.defaults().inner);
    final fsrsEnabled = readCollectionConfig('fsrs') == true;
    final context = baseContext
        .withDeckConfig(config)
        .withFsrsShortTermSettings(
          allowShortTerm: allowsFsrsShortTerm(
            fsrsEnabled: fsrsEnabled,
            params: config.fsrsParams,
          ),
          shortTermWithStepsEnabled:
              readCollectionConfig('fsrs_short_term_with_steps_enabled') ==
              true,
        );
    return NewCardState(position: max(card.due, 0)).nextStates(context);
  }

  /// Calculates the four answer-button states for a stored normal-deck Learn
  /// card using caller-resolved step delay and elapsed time.
  ///
  /// [scheduledSecs] is the current step delay already resolved by Core, and
  /// [elapsedSecs] comes from the same scheduler timing snapshot. Neither is
  /// derived from stored queue, due, or timestamps. The stored remaining steps
  /// and FSRS memory state are projected by [LearningCardState.fromCard]. The
  /// normalized deck config and collection FSRS short-term flags are composed
  /// with [baseContext], preserving caller-owned dynamic values. Missing config
  /// rows use Core defaults. This read-only path does not read revlogs or
  /// load-balancer cache/history and does not persist answer results.
  Future<LearningCardSchedulingStates> learningCardSchedulingStatesForCard({
    required CardId cardId,
    required int scheduledSecs,
    required int elapsedSecs,
    required ReviewSchedulingContext baseContext,
  }) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    if (card.ctype != CardType.learn) {
      throw StateError('card is not a learning card: $cardId');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    if (deck.kind is FilteredDeckKind) {
      throw StateError('filtered deck is not supported: ${card.deckId}');
    }
    final deckConfigId = deck.configId;
    if (deckConfigId == null || deckConfigId == Int64.ZERO) {
      throw StateError('deck has no config ID: ${deck.id}');
    }
    final storedConfig = _deckConfigStorage.getDeckConfig(deckConfigId);
    final config =
        storedConfig ??
        DeckConfig(id: deckConfigId, inner: DeckConfig.defaults().inner);
    final context = baseContext
        .withDeckConfig(config)
        .withFsrsShortTermSettings(
          allowShortTerm: allowsFsrsShortTerm(
            fsrsEnabled: readCollectionConfig('fsrs') == true,
            params: config.fsrsParams,
          ),
          shortTermWithStepsEnabled:
              readCollectionConfig('fsrs_short_term_with_steps_enabled') ==
              true,
        );
    return LearningCardState.fromCard(
      card,
      scheduledSecs: scheduledSecs,
      elapsedSecs: elapsedSecs,
    ).nextStates(context);
  }

  /// Calculates the four answer-button states for a stored normal-deck Relearn
  /// card using caller-resolved step delay and elapsed time.
  ///
  /// [scheduledSecs] and [elapsedSecs] must come from the same scheduler
  /// timing snapshot; neither is inferred from queue, due, or timestamps. The
  /// stored remaining steps and paired review state are projected by
  /// [RelearningCardState.fromCard]. The normalized deck config and collection
  /// FSRS short-term flags are composed with [baseContext], preserving
  /// caller-owned dynamic values. Missing config rows use Core defaults. This
  /// read-only path does not read revlogs or load-balancer cache/history and
  /// does not persist answer results.
  Future<LearningCardSchedulingStates> relearningCardSchedulingStatesForCard({
    required CardId cardId,
    required int scheduledSecs,
    required int elapsedSecs,
    required ReviewSchedulingContext baseContext,
  }) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    if (card.ctype != CardType.relearn) {
      throw StateError('card is not a Relearn card: $cardId');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    if (deck.kind is FilteredDeckKind) {
      throw StateError('filtered deck is not supported: ${card.deckId}');
    }
    final deckConfigId = deck.configId;
    if (deckConfigId == null || deckConfigId == Int64.ZERO) {
      throw StateError('deck has no config ID: ${deck.id}');
    }
    final storedConfig = _deckConfigStorage.getDeckConfig(deckConfigId);
    final config =
        storedConfig ??
        DeckConfig(id: deckConfigId, inner: DeckConfig.defaults().inner);
    final context = baseContext
        .withDeckConfig(config)
        .withFsrsShortTermSettings(
          allowShortTerm: allowsFsrsShortTerm(
            fsrsEnabled: readCollectionConfig('fsrs') == true,
            params: config.fsrsParams,
          ),
          shortTermWithStepsEnabled:
              readCollectionConfig('fsrs_short_term_with_steps_enabled') ==
              true,
        );
    return RelearningCardState.fromCard(
      card,
      scheduledSecs: scheduledSecs,
      elapsedSecs: elapsedSecs,
    ).nextStates(context);
  }

  /// Calculates current and Again/Hard/Good/Easy Preview states for a stored
  /// card assigned to a non-rescheduling filtered deck.
  ///
  /// The deck's stored preview delays are passed directly to the pure
  /// [FilteredPreviewState] transition model. Core treats the current state as
  /// unfinished even when Again's configured delay is zero. This read-only
  /// assembly does not resolve scheduler timing, mutate collection state, or
  /// support filtered decks that reschedule cards.
  Future<FilteredPreviewSchedulingStates>
  filteredPreviewSchedulingStatesForCard({required CardId cardId}) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    final kind = deck.kind;
    if (kind is! FilteredDeckKind) {
      throw StateError('filtered deck required: ${card.deckId}');
    }
    if (kind.value.reschedule) {
      throw StateError(
        'filtered deck rescheduling is not supported: ${deck.id}',
      );
    }

    final againDelaySecs = kind.value.previewAgainSecs;
    return FilteredPreviewState.current(
      scheduledSecs: againDelaySecs,
    ).nextStates(
      againDelaySecs: againDelaySecs,
      hardDelaySecs: kind.value.previewHardSecs,
      goodDelaySecs: kind.value.previewGoodSecs,
    );
  }

  /// Returns generated protocol states for a stored card in a non-rescheduling
  /// filtered deck, wrapping each Preview state in Core's filtered Preview
  /// oneofs.
  ///
  /// Card/deck validation and delay calculation are delegated to
  /// [filteredPreviewSchedulingStatesForCard]. This read-only assembly does
  /// not resolve scheduler timing, mutate collection state, or apply answers.
  Future<protoScheduler.SchedulingStates>
  filteredPreviewSchedulingStatesProtoForCard({required CardId cardId}) async {
    final states = await filteredPreviewSchedulingStatesForCard(cardId: cardId);

    protoScheduler.SchedulingState wrap(FilteredPreviewState state) =>
        protoScheduler.SchedulingState(
          filtered: protoScheduler.SchedulingState_Filtered(
            preview: protoScheduler.SchedulingState_Preview(
              scheduledSecs: state.scheduledSecs,
              finished: state.finished,
            ),
          ),
        );

    return protoScheduler.SchedulingStates(
      current: wrap(states.current),
      again: wrap(states.again),
      hard: wrap(states.hard),
      good: wrap(states.good),
      easy: wrap(states.easy),
    );
  }

  /// Returns generated scheduler states for a stored card in a normal deck.
  ///
  /// The calculation is delegated to the existing collection-backed normal
  /// card projections. [baseContext] supplies caller-owned scheduler inputs.
  /// Review cards use [now], [loadBalancerEnabled], and [fuzzSeed] to resolve
  /// collection timing and load-balancer behavior. Learn and Relearn cards
  /// require caller-resolved [scheduledSecs] and [elapsedSecs] from one
  /// scheduler timing snapshot. Those values are never inferred from stored
  /// queue, due, or timestamps. This read-only method does not apply answers,
  /// persist revlogs, or mutate caches.
  Future<protoScheduler.SchedulingStates>
  normalCardSchedulingStatesProtoForCard({
    required CardId cardId,
    required ReviewSchedulingContext baseContext,
    int? scheduledSecs,
    int? elapsedSecs,
    required bool loadBalancerEnabled,
    required BigInt? fuzzSeed,
    DateTime? now,
  }) async {
    late final Card card;
    try {
      final storedCard = await getCard(cardId);
      if (storedCard == null) throw StateError('card not found: $cardId');
      card = storedCard;
    } on InvalidModelValue catch (error) {
      throw StateError('invalid stored card value: $error');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');
    if (deck.kind is FilteredDeckKind) {
      throw StateError('filtered deck is not supported: ${card.deckId}');
    }
    if (deck.kind is! NormalDeckKind) {
      throw StateError('normal deck required: ${card.deckId}');
    }

    if (card.ctype == CardType.learn || card.ctype == CardType.relearn) {
      if (scheduledSecs == null || elapsedSecs == null) {
        final name = card.ctype == CardType.learn ? 'Learn' : 'Relearn';
        throw StateError(
          'scheduledSecs and elapsedSecs are required for $name cards',
        );
      }
    } else if (scheduledSecs != null || elapsedSecs != null) {
      throw StateError(
        'scheduledSecs and elapsedSecs only apply to Learn and Relearn cards',
      );
    }

    late final protoScheduler.SchedulingStates states;
    switch (card.ctype) {
      case CardType.newCard:
        states = _learningSchedulingStatesToProto(
          await newCardSchedulingStatesForCard(
            cardId: cardId,
            baseContext: baseContext,
          ),
          _newCardTransitionToNormalProto,
        );
      case CardType.learn:
        states = _learningSchedulingStatesToProto(
          await learningCardSchedulingStatesForCard(
            cardId: cardId,
            scheduledSecs: scheduledSecs!,
            elapsedSecs: elapsedSecs!,
            baseContext: baseContext,
          ),
          _learningCardTransitionToNormalProto,
        );
      case CardType.review:
        states = _reviewSchedulingStatesToProto(
          await reviewCardSchedulingStatesForCardForNow(
            cardId: cardId,
            baseContext: baseContext,
            loadBalancerEnabled: loadBalancerEnabled,
            fuzzSeed: fuzzSeed,
            now: now,
          ),
        );
      case CardType.relearn:
        states = _learningSchedulingStatesToProto(
          await relearningCardSchedulingStatesForCard(
            cardId: cardId,
            scheduledSecs: scheduledSecs!,
            elapsedSecs: elapsedSecs!,
            baseContext: baseContext,
          ),
          _relearningCardTransitionToNormalProto,
        );
    }
    return states;
  }

  /// Returns generated current and Again/Hard/Good/Easy scheduling states for
  /// a stored card, dispatching by its assigned deck mode and card type.
  ///
  /// Normal decks use [normalCardSchedulingStatesProtoForCard], filtered decks
  /// that reschedule cards use the corresponding filtered-rescheduling
  /// projection, and other filtered decks use the Preview projection. Review
  /// cards preserve [now], [loadBalancerEnabled], [fuzzSeed], and
  /// [baseContext]; Learn and Relearn cards preserve caller-resolved
  /// [scheduledSecs] and [elapsedSecs]. The delegated projections retain
  /// their validation and read-only behavior.
  Future<protoScheduler.SchedulingStates> schedulingStatesProtoForCard({
    required CardId cardId,
    required ReviewSchedulingContext baseContext,
    int? scheduledSecs,
    int? elapsedSecs,
    required bool loadBalancerEnabled,
    required BigInt? fuzzSeed,
    DateTime? now,
  }) async {
    late final Card card;
    try {
      final storedCard = await getCard(cardId);
      if (storedCard == null) throw StateError('card not found: $cardId');
      card = storedCard;
    } on InvalidModelValue catch (error) {
      throw StateError('invalid stored card value: $error');
    }

    final deck = _deckStorage.getDeck(card.deckId);
    if (deck == null) throw StateError('deck not found: ${card.deckId}');

    if (deck.kind is NormalDeckKind) {
      return normalCardSchedulingStatesProtoForCard(
        cardId: cardId,
        baseContext: baseContext,
        scheduledSecs: scheduledSecs,
        elapsedSecs: elapsedSecs,
        loadBalancerEnabled: loadBalancerEnabled,
        fuzzSeed: fuzzSeed,
        now: now,
      );
    }

    final kind = deck.kind;
    if (kind is! FilteredDeckKind) {
      throw StateError('normal or filtered deck required: ${card.deckId}');
    }
    if (!kind.value.reschedule) {
      return filteredPreviewSchedulingStatesProtoForCard(cardId: cardId);
    }

    return switch (card.ctype) {
      CardType.newCard => reschedulingFilteredNewCardSchedulingStatesForCard(
        cardId: cardId,
        baseContext: baseContext,
      ),
      CardType.learn => reschedulingFilteredLearningCardSchedulingStatesForCard(
        cardId: cardId,
        scheduledSecs: scheduledSecs ?? _missingLearningTiming('Learn'),
        elapsedSecs: elapsedSecs ?? _missingLearningTiming('Learn'),
        baseContext: baseContext,
      ),
      CardType.review =>
        reschedulingFilteredReviewCardSchedulingStatesForCardForNow(
          cardId: cardId,
          baseContext: baseContext,
          loadBalancerEnabled: loadBalancerEnabled,
          fuzzSeed: fuzzSeed,
          now: now,
        ),
      CardType.relearn =>
        reschedulingFilteredRelearningCardSchedulingStatesForCard(
          cardId: cardId,
          scheduledSecs: scheduledSecs ?? _missingLearningTiming('Relearn'),
          elapsedSecs: elapsedSecs ?? _missingLearningTiming('Relearn'),
          baseContext: baseContext,
        ),
    };
  }

  /// Builds a generated answer request for a stored card without applying it.
  ///
  /// The stored card's assigned deck mode selects normal, rescheduling-filtered,
  /// or filtered-Preview scheduling states through
  /// [schedulingStatesProtoForCard]. [rating], [customData], [answeredAtMillis], and
  /// [millisecondsTaken] are then passed unchanged to
  /// [cardAnswerFromSchedulingStates]. [customData] comes from the Card
  /// snapshot held by the caller because the scheduler does not populate it.
  /// Review timing and context, load-balancer
  /// settings, fuzz seed, and caller-resolved Learn/Relearn timing are forwarded
  /// to the state dispatcher. This method does not mutate the card, revlog,
  /// cache, or collection state.
  Future<protoScheduler.CardAnswer> cardAnswerRequestForCard({
    required CardId cardId,
    required protoScheduler.CardAnswer_Rating rating,
    required String customData,
    required Int64 answeredAtMillis,
    required int millisecondsTaken,
    required ReviewSchedulingContext baseContext,
    int? scheduledSecs,
    int? elapsedSecs,
    required bool loadBalancerEnabled,
    required BigInt? fuzzSeed,
    DateTime? now,
  }) async {
    final states = await schedulingStatesProtoForCard(
      cardId: cardId,
      baseContext: baseContext,
      scheduledSecs: scheduledSecs,
      elapsedSecs: elapsedSecs,
      loadBalancerEnabled: loadBalancerEnabled,
      fuzzSeed: fuzzSeed,
      now: now,
    );
    return cardAnswerFromSchedulingStates(
      cardId: cardId,
      states: states,
      rating: rating,
      customData: customData,
      answeredAtMillis: answeredAtMillis,
      millisecondsTaken: millisecondsTaken,
    );
  }

  /// Persists a caller-computed post-answer [card] and its [revlog] together.
  ///
  /// The card must already exist and both values must identify the same card.
  /// The update and revlog insertion commit as one undoable `answerCard`
  /// collection operation. When [loadBalancerContext] is supplied, the
  /// already-resolved [homeDeckConfigId] is used to update its in-memory cache
  /// only after that operation commits. Scheduling and revlog derivation
  /// remain the caller's responsibility.
  Future<void> recordCardAnswerResult({
    required Card card,
    required RevlogEntry revlog,
    NoteId? leechTagNoteId,
    int? leechTagUsn,
    CollectionLoadBalancerContext? loadBalancerContext,
    DeckConfigId? homeDeckConfigId,
    void Function()? onAnswerCommitted,
  }) async {
    if (card.id != revlog.cardId) {
      throw ArgumentError.value(
        revlog.cardId,
        'revlog.cardId',
        'must match card.id (${card.id})',
      );
    }
    if ((leechTagNoteId == null) != (leechTagUsn == null)) {
      throw ArgumentError(
        'leechTagNoteId and leechTagUsn must be supplied together',
      );
    }
    if (leechTagNoteId != null && leechTagNoteId != card.noteId) {
      throw ArgumentError.value(
        leechTagNoteId,
        'leechTagNoteId',
        'must match card.noteId (${card.noteId})',
      );
    }
    Note? noteWithLeechTag;
    var registerLeechTag = false;
    List<Deck>? decksAfterAnswer;
    var siblingsAfterAnswer = const <Card>[];
    final batch = identical(Zone.current[_batchGradeKey], this);
    Future<void> commitAnswer({
      required Future<bool> Function() prepare,
      required Future<void> Function() apply,
      required void Function(int) onCommitted,
    }) async {
      if (batch) {
        // The outer transaction owns history and flushes once for all rows.
        if (!identical(Zone.current[_collectionUndoOperationZoneKey], this) ||
            loadBalancerContext != null ||
            onAnswerCommitted != null ||
            !await prepare()) {
          throw StateError('Invalid batch answer');
        }
        await apply();
        return;
      }
      await runUndoableCollectionOperation(
        operation: CollectionUndoOperation.answerCard,
        prepare: prepare,
        apply: apply,
        onCommitted: onCommitted,
      );
    }

    await commitAnswer(
      prepare: () async {
        final existingCard = await getCard(card.id);
        if (existingCard == null) {
          throw StateError('card not found: ${card.id}');
        }
        final expectedCard = Zone.current[_answerCardExpectedSnapshotZoneKey];
        if (expectedCard is Card &&
            !_sameCardSnapshot(existingCard, expectedCard)) {
          throw StateError('card changed while preparing answer: ${card.id}');
        }
        final statsInput = Zone.current[_answerDeckStatsInputZoneKey];
        if (expectedCard is Card && statsInput is _AnswerDeckStatsInput) {
          decksAfterAnswer = _decksAfterAnswer(
            card: expectedCard,
            daysElapsed: statsInput.daysElapsed,
            millisecondsTaken: statsInput.millisecondsTaken,
            usn: statsInput.usn,
          );
        }
        final siblingBuryInput = Zone.current[_answerSiblingBuryInputZoneKey];
        if (expectedCard is Card &&
            siblingBuryInput is _AnswerSiblingBuryInput) {
          final nowSecs =
              (_nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch) ~/
              1000;
          siblingsAfterAnswer = [
            for (final sibling in await allCardsOfNote(expectedCard.noteId))
              if (sibling.id != expectedCard.id &&
                  ((sibling.queue == CardQueue.newCard &&
                          siblingBuryInput.buryNew) ||
                      (sibling.queue == CardQueue.review &&
                          siblingBuryInput.buryReviews) ||
                      (sibling.queue == CardQueue.dayLearn &&
                          siblingBuryInput.buryDayLearning)))
                Card.fromProto(
                  sibling.toProto()
                    ..queue = CardQueue.schedBuried.value
                    ..mtimeSecs = Int64(nowSecs)
                    ..usn = siblingBuryInput.usn,
                ),
          ];
        } else {
          siblingsAfterAnswer = const [];
        }
        if (leechTagNoteId case final noteId?) {
          if (existingCard.noteId != noteId) {
            throw StateError(
              'leech tag note no longer matches answered card: ${card.id}',
            );
          }
          final note = await getNote(noteId);
          if (note == null) throw StateError('note not found: $noteId');
          if (!note.tags.any((tag) => unicodeCaseFold(tag) == 'leech')) {
            final canonifiedTags = <String, String>{};
            for (final tag in note.tags) {
              canonifiedTags.putIfAbsent(unicodeCaseFold(tag), () => tag);
            }
            canonifiedTags.putIfAbsent(
              'leech',
              () => _tagStorage.preferredTagCase('leech') ?? 'leech',
            );
            final updatedTags = canonifiedTags.values.toList()
              ..sort(
                (first, second) =>
                    unicodeCaseFold(first).compareTo(unicodeCaseFold(second)),
              );
            noteWithLeechTag = copyNote(note);
            noteWithLeechTag!.tags
              ..clear()
              ..addAll(updatedTags);
            noteWithLeechTag!.markModified(
              leechTagUsn!,
              mtimeSecs:
                  (_nowMillis?.call() ??
                      DateTime.now().millisecondsSinceEpoch) ~/
                  1000,
            );
          }
          registerLeechTag = _tagStorage.preferredTagCase('leech') == null;
        }
        return true;
      },
      apply: () async {
        final updatedRows = await _withExternalCollectionMutation(
          () => _updateCardSync(card),
        );
        if (updatedRows == 0) {
          throw StateError('card update did not affect card: ${card.id}');
        }
        if (_revlogStorage.addRevlogEntry(revlog, uniquify: batch) == null) {
          throw StateError('revlog ID is already in use: ${revlog.id.value}');
        }
        if (noteWithLeechTag case final note?) {
          await _withExternalCollectionMutation(
            () => _noteStorage.updateNote(note),
          );
        }
        if (registerLeechTag) {
          await _withExternalCollectionMutation(
            () => _tagStorage.registerTag(
              Tag(name: 'leech', usn: leechTagUsn!, expanded: false),
            ),
          );
        }
        for (final deck in decksAfterAnswer ?? const <Deck>[]) {
          await _withExternalCollectionMutation(
            () => _deckStorage.updateDeck(deck),
          );
        }
        for (final sibling in siblingsAfterAnswer) {
          await _withExternalCollectionMutation(() => _updateCardSync(sibling));
        }
      },
      onCommitted: (_) {
        onAnswerCommitted?.call();
        loadBalancerContext?.addAnsweredReviewCard(card, homeDeckConfigId);
      },
    );
  }

  /// Applies a caller-generated Normal [answer] to a caller-held [card]
  /// snapshot and persists the resulting Card and RevlogEntry atomically.
  ///
  /// Learning and Relearning answers require caller-resolved [learningQueue]
  /// and [learningDue]; Review answers require [reviewDueDay]. These due values,
  /// [desiredRetention], [usn], and [secsUntilDayRollover] are explicit inputs:
  /// this method does not read timing, deck configuration, or collection state
  /// to resolve them. Filtered wrappers are unsupported. The applied Card is
  /// returned only after [recordCardAnswerResult] commits both rows.
  Future<Card> applyAndRecordCardAnswerResult({
    required Card card,
    required protoScheduler.CardAnswer answer,
    required int usn,
    required int secsUntilDayRollover,
    required double? desiredRetention,
    CardQueue? learningQueue,
    int? learningDue,
    int? reviewDueDay,
    CollectionLoadBalancerContext? loadBalancerContext,
    DeckConfigId? homeDeckConfigId,
  }) async {
    if (card.id != answer.cardId) {
      throw ArgumentError.value(
        answer.cardId,
        'answer.cardId',
        'must match card.id (${card.id})',
      );
    }
    if (!answer.hasCurrentState() ||
        answer.currentState.whichKind() !=
            protoScheduler.SchedulingState_Kind.normal) {
      throw ArgumentError.value(
        answer.currentState,
        'answer.currentState',
        'expected a Normal state',
      );
    }
    if (!answer.hasNewState() ||
        answer.newState.whichKind() !=
            protoScheduler.SchedulingState_Kind.normal) {
      throw ArgumentError.value(
        answer.newState,
        'answer.newState',
        'expected a Normal state',
      );
    }
    _validateNormalCardAnswerState(
      answer.currentState.normal,
      'answer.currentState.normal',
    );
    _validateNormalCardAnswerState(
      answer.newState.normal,
      'answer.newState.normal',
    );

    final appliedCard = switch (answer.newState.normal.whichKind()) {
      protoScheduler.SchedulingState_Normal_Kind.new_1 =>
        applyNewCardAnswerState(
          card: card,
          answer: answer,
          desiredRetention: desiredRetention,
        ),
      protoScheduler.SchedulingState_Normal_Kind.learning => () {
        if (learningQueue == null || learningDue == null) {
          throw ArgumentError(
            'learningQueue and learningDue are required for Normal/Learning',
          );
        }
        return applyLearningCardAnswerState(
          card: card,
          answer: answer,
          queue: learningQueue,
          due: learningDue,
          desiredRetention: desiredRetention,
        );
      }(),
      protoScheduler.SchedulingState_Normal_Kind.review => () {
        if (reviewDueDay == null) {
          throw ArgumentError.value(
            reviewDueDay,
            'reviewDueDay',
            'is required for Normal/Review',
          );
        }
        return applyReviewCardAnswerState(
          card: card,
          answer: answer,
          dueDay: reviewDueDay,
          desiredRetention: desiredRetention,
        );
      }(),
      protoScheduler.SchedulingState_Normal_Kind.relearning => () {
        if (learningQueue == null || learningDue == null) {
          throw ArgumentError(
            'learningQueue and learningDue are required for Normal/Relearning',
          );
        }
        return applyRelearningCardAnswerState(
          card: card,
          answer: answer,
          queue: learningQueue,
          due: learningDue,
          desiredRetention: desiredRetention,
        );
      }(),
      protoScheduler.SchedulingState_Normal_Kind.notSet =>
        throw ArgumentError.value(
          answer.newState.normal,
          'answer.newState.normal',
          'must contain a Normal state variant',
        ),
    };
    final revlog = revlogEntryFromCardAnswer(
      answer: answer,
      usn: usn,
      secsUntilDayRollover: secsUntilDayRollover,
    );
    await recordCardAnswerResult(
      card: appliedCard,
      revlog: revlog,
      loadBalancerContext: loadBalancerContext,
      homeDeckConfigId: homeDeckConfigId,
    );
    return appliedCard;
  }

  /// Applies a generated filtered Preview [answer] to a caller-held [card]
  /// snapshot and persists the updated Card and derived RevlogEntry atomically.
  ///
  /// [usn], [secsUntilDayRollover], and, for unfinished Preview answers,
  /// [dueTimestampSecs] are caller-resolved inputs. This method does not read
  /// timing, deck configuration, stored Card values, or collection state to
  /// construct the snapshot or resolve the due timestamp. The updated Card is
  /// returned only after [recordCardAnswerResult] commits both rows.
  Future<Card> applyAndRecordFilteredPreviewCardAnswerResult({
    required Card card,
    required protoScheduler.CardAnswer answer,
    required int usn,
    required int secsUntilDayRollover,
    int? dueTimestampSecs,
    CollectionLoadBalancerContext? loadBalancerContext,
    DeckConfigId? homeDeckConfigId,
  }) async {
    final appliedCard = applyFilteredPreviewCardAnswerState(
      card: card,
      answer: answer,
      dueTimestampSecs: dueTimestampSecs,
    );
    final revlog = revlogEntryFromCardAnswer(
      answer: answer,
      usn: usn,
      secsUntilDayRollover: secsUntilDayRollover,
    );
    await recordCardAnswerResult(
      card: appliedCard,
      revlog: revlog,
      loadBalancerContext: loadBalancerContext,
      homeDeckConfigId: homeDeckConfigId,
    );
    return appliedCard;
  }

  /// Applies a generated rescheduling-filtered [answer] to a caller-held
  /// [card] snapshot, derives its RevlogEntry, and persists both atomically.
  ///
  /// Learning and Relearning answers require caller-resolved
  /// [learningQueue] and [learningDue]; Review answers require
  /// [reviewDueDay]. The caller also supplies [desiredRetention], [usn], and
  /// [secsUntilDayRollover]. This method does not read timing, deck
  /// configuration, or stored Card values to resolve scheduling inputs. The
  /// updated Card is returned only after [recordCardAnswerResult] commits both
  /// rows.
  Future<Card> applyAndRecordReschedulingFilteredCardAnswerResult({
    required Card card,
    required protoScheduler.CardAnswer answer,
    required int usn,
    required int secsUntilDayRollover,
    required double? desiredRetention,
    CardQueue? learningQueue,
    int? learningDue,
    int? reviewDueDay,
    CollectionLoadBalancerContext? loadBalancerContext,
    DeckConfigId? homeDeckConfigId,
  }) async {
    final appliedCard = applyReschedulingFilteredCardAnswerState(
      card: card,
      answer: answer,
      learningQueue: learningQueue,
      learningDue: learningDue,
      reviewDueDay: reviewDueDay,
      desiredRetention: desiredRetention,
    );
    final currentState =
        answer.currentState.filtered.rescheduling.originalState;
    final nextState =
        answer.newState.whichKind() ==
            protoScheduler.SchedulingState_Kind.normal
        ? answer.newState.normal
        : answer.newState.filtered.rescheduling.originalState;
    _validateNormalCardAnswerState(
      currentState,
      'answer.currentState.filtered.rescheduling.originalState',
    );
    _validateNormalCardAnswerState(
      nextState,
      answer.newState.whichKind() == protoScheduler.SchedulingState_Kind.normal
          ? 'answer.newState.normal'
          : 'answer.newState.filtered.rescheduling.originalState',
    );
    final revlog = revlogEntryFromCardAnswer(
      answer: answer,
      usn: usn,
      secsUntilDayRollover: secsUntilDayRollover,
    );
    await recordCardAnswerResult(
      card: appliedCard,
      revlog: revlog,
      loadBalancerContext: loadBalancerContext,
      homeDeckConfigId: homeDeckConfigId,
    );
    return appliedCard;
  }

  /// Resolves the stored Card's home DeckConfig settings used by `answerCard`.
  ///
  /// The assigned deck is validated first. A nonzero
  /// [Card.originalDeckId] selects the home deck for filtered cards; otherwise
  /// the assigned deck is the home deck. Missing config rows use Core's
  /// default settings while retaining the home deck's config ID. This
  /// read-only resolver does not resolve timing, scheduling context, due
  /// values, or fuzz inputs.
  Future<CollectionAnswerDeckConfig> answerDeckConfigForCard(
    CardId cardId,
  ) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');

    final home = _homeDeckAndConfigForCard(card);
    final config = home.config;
    final settings = config.inner;
    return CollectionAnswerDeckConfig(
      homeDeckConfigId: config.id,
      capAnswerTimeToSecs: settings.capAnswerTimeToSecs,
      suspendLeechedCards:
          settings.leechAction ==
          protoConfig.DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
      buryNewSiblings: settings.buryNew,
      buryInterdayLearningSiblings: settings.buryInterdayLearning,
      buryReviewSiblings: settings.buryReviews,
    );
  }

  ({Deck deck, DeckConfig config}) _homeDeckAndConfigForCard(Card card) {
    final assignedDeck = _deckStorage.getDeck(card.deckId);
    if (assignedDeck == null) {
      throw StateError('deck not found: ${card.deckId}');
    }
    final homeDeckId = card.originalDeckId == Int64.ZERO
        ? card.deckId
        : card.originalDeckId;
    final homeDeck = _deckStorage.getDeck(homeDeckId);
    if (homeDeck == null) {
      throw StateError('home deck not found: $homeDeckId');
    }
    final deckConfigId = homeDeck.configId;
    if (deckConfigId == null || deckConfigId <= Int64.ZERO) {
      throw StateError('home deck has no config ID: ${homeDeck.id}');
    }

    final storedConfig = _deckConfigStorage.getDeckConfig(deckConfigId);
    return (
      deck: homeDeck,
      config:
          storedConfig ??
          DeckConfig(id: deckConfigId, inner: DeckConfig.defaults().inner),
    );
  }

  FsrsReviewNextStates _fsrsNextStatesForStoredAnswer({
    required Card card,
    required Deck homeDeck,
    required DeckConfig config,
    required CollectionAnswerTiming timing,
  }) {
    var memoryState = card.ctype == CardType.newCard ? null : card.memoryState;
    if (card.ctype != CardType.newCard && memoryState == null) {
      final revlogs = _revlogStorage.getRevlogEntriesForCard(card.id)
        ..sort((a, b) => a.id.value.compareTo(b.id.value));
      memoryState = computeFsrsMemoryState(
        revlogs: revlogs,
        nextDayAt: TimestampSecs(timing.nextDayAt),
        params: config.fsrsParams,
        historicalRetention: config.inner.historicalRetention,
        ignoreRevlogsBefore: _ignoreRevlogsBefore(config),
      );
    }

    final lastReviewTime =
        card.lastReviewTimeSecs ?? _revlogStorage.timeOfLastReview(card.id);
    final elapsedSeconds = lastReviewTime == null
        ? 0
        : timing.nextDayAt - lastReviewTime.toInt();
    final daysElapsed = elapsedSeconds <= 0 ? 0 : elapsedSeconds ~/ 86400;
    final calculated = computeFsrsNextStates(
      currentMemoryState: memoryState,
      daysElapsed: daysElapsed,
      desiredRetention: homeDeck.effectiveDesiredRetention(config.inner),
      params: config.fsrsParams,
    );
    FsrsReviewNextState result(FsrsCalculatedState state) =>
        FsrsReviewNextState(
          interval: state.interval,
          memoryState: state.memoryState,
        );
    return FsrsReviewNextStates(
      again: result(calculated.again),
      hard: result(calculated.hard),
      good: result(calculated.good),
      easy: result(calculated.easy),
    );
  }

  /// Answers one stored card by dispatching its scheduling states, selecting
  /// the requested rating, then applying and recording that answer atomically.
  ///
  /// Timing inputs and dynamic scheduler values are caller-resolved. Static
  /// scheduler settings, answer cap, leech action, sibling-bury flags, and the
  /// load-balancer config ID come from the stored Card's home config;
  /// [answerTiming] carries the caller-resolved answer timestamp, collection
  /// day, and rollover duration from one collection timing snapshot. The
  /// current Learning/Relearning step delay comes from the same resolved home
  /// config. Review due day and Learning/Relearning queue and
  /// due values are derived from generated next states and [answerTiming].
  /// Scheduler settings are projected from the stored Card's home config,
  /// while caller-owned dynamic context values remain intact. The Review fuzz
  /// factor is derived from the stored Card's answer fuzz seed.
  /// Intraday Learning/Relearning and unfinished filtered Preview intervals
  /// are fuzzed from the stored Card's ID and reps and resolved from
  /// [answerTiming]. Learning and Relearning elapsed seconds are derived from
  /// the stored Card and the resolved current step delay. The generated
  /// answer is capped before applying its Card and Revlog
  /// results. The stored Card's custom data is copied into the generated
  /// answer. The updated Card is returned only after its Card and Revlog rows
  /// commit successfully.
  Future<Card> answerCard({
    required CardId cardId,
    required protoScheduler.CardAnswer_Rating rating,
    required int millisecondsTaken,
    required ReviewSchedulingContext baseContext,
    required bool loadBalancerEnabled,
    required CollectionAnswerTiming answerTiming,
    CollectionLoadBalancerContext? loadBalancerContext,
    // Runs after SQLite commits, before the driver flush can fail.
    void Function()? onAnswerCommitted,
  }) async {
    const answerUsn = -1;
    _requiredUnsigned(answerTiming.daysElapsed, 32, 'daysElapsed');
    _requiredUnsigned(
      answerTiming.secsUntilDayRollover,
      32,
      'secsUntilDayRollover',
    );
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    final fuzzSeed = answerFuzzSeedForCardIdAndReps(
      cardId: BigInt.parse(card.id.toString()),
      reps: card.reps,
    );
    final home = _homeDeckAndConfigForCard(card);
    final homeDeckConfig = home.config;
    final answerContext = _answerContextWithRelearningAgainSettings(
      baseContext.withDeckConfig(homeDeckConfig),
      homeDeckConfig,
    ).withFuzzFactor(seededStdRngFuzzFactor(fuzzSeed));
    final config = homeDeckConfig.inner;
    final fsrsEnabled = readCollectionConfig('fsrs') == true;
    final desiredRetention = fsrsEnabled
        ? home.deck.effectiveDesiredRetention(config)
        : null;
    final capAnswerTimeToSecs = config.capAnswerTimeToSecs;
    final suspendLeechedCards =
        config.leechAction ==
        protoConfig.DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND;
    final buryNewSiblings = config.buryNew;
    final buryInterdayLearningSiblings = config.buryInterdayLearning;
    final buryReviewSiblings = config.buryReviews;
    _requiredUnsigned(capAnswerTimeToSecs, 32, 'capAnswerTimeToSecs');
    // This product fits in signed 64-bit arithmetic, while
    // CardAnswer.millisecondsTaken is uint32.
    final capAnswerTimeToMillis = capAnswerTimeToSecs * 1000;
    final scheduledSecs = switch (card.ctype) {
      CardType.learn || CardType.relearn => resolveCurrentLearningStepDelaySecs(
        steps: card.ctype == CardType.learn
            ? config.learnSteps
            : config.relearnSteps,
        remainingSteps: card.remainingSteps,
      ),
      _ => null,
    };

    final elapsedSecs = switch (card.ctype) {
      CardType.learn || CardType.relearn => resolveLearningAnswerElapsedSecs(
        card: card,
        scheduledSecs: scheduledSecs!,
        answerTiming: answerTiming,
      ),
      _ => null,
    };
    var composedAnswerContext = answerContext;
    if (card.ctype == CardType.newCard ||
        card.ctype == CardType.learn ||
        card.ctype == CardType.relearn) {
      final fsrsNextStates = fsrsEnabled
          ? _fsrsNextStatesForStoredAnswer(
              card: card,
              homeDeck: home.deck,
              config: homeDeckConfig,
              timing: answerTiming,
            )
          : null;
      composedAnswerContext = _answerContextWithFsrsNextStates(
        answerContext,
        fsrsNextStates,
        clearFsrs: !fsrsEnabled,
      );
    } else if (!fsrsEnabled) {
      composedAnswerContext = _answerContextWithFsrsNextStates(
        answerContext,
        null,
        clearFsrs: true,
      );
    }
    final answer = await cardAnswerRequestForCard(
      cardId: cardId,
      rating: rating,
      customData: card.customData,
      answeredAtMillis: Int64(answerTiming.answeredAtMillis),
      millisecondsTaken: millisecondsTaken,
      baseContext: composedAnswerContext,
      scheduledSecs: scheduledSecs,
      elapsedSecs: elapsedSecs,
      loadBalancerEnabled: loadBalancerEnabled,
      fuzzSeed: fuzzSeed,
      now: DateTime.fromMillisecondsSinceEpoch(answerTiming.answeredAtMillis),
    );
    final cappedAnswer = answer.deepCopy()
      ..millisecondsTaken = min(
        answer.millisecondsTaken,
        capAnswerTimeToMillis,
      );

    final storedCardAfterDispatch = await getCard(cardId);
    if (storedCardAfterDispatch == null ||
        !_sameCardSnapshot(storedCardAfterDispatch, card)) {
      throw StateError('card changed while preparing answer: $cardId');
    }

    if (!cappedAnswer.hasCurrentState() || !cappedAnswer.hasNewState()) {
      throw ArgumentError.value(
        cappedAnswer,
        'answer',
        'both states are required',
      );
    }
    final currentKind = cappedAnswer.currentState.whichKind();
    final newKind = cappedAnswer.newState.whichKind();
    final normalNewState = switch (newKind) {
      protoScheduler.SchedulingState_Kind.normal =>
        cappedAnswer.newState.normal,
      protoScheduler.SchedulingState_Kind.filtered =>
        cappedAnswer.newState.filtered.whichKind() ==
                protoScheduler.SchedulingState_Filtered_Kind.rescheduling
            ? cappedAnswer.newState.filtered.rescheduling.originalState
            : null,
      protoScheduler.SchedulingState_Kind.notSet => null,
    };
    final isReviewAnswer =
        normalNewState?.whichKind() ==
        protoScheduler.SchedulingState_Normal_Kind.review;
    final resolvedReviewDueDay = isReviewAnswer
        ? resolveReviewAnswerDueDay(
            nextState: ReviewCardState(
              scheduledDays: normalNewState!.review.scheduledDays,
            ),
            answerTiming: answerTiming,
          )
        : null;
    final learningScheduledSecs = switch (normalNewState?.whichKind()) {
      protoScheduler.SchedulingState_Normal_Kind.learning =>
        normalNewState!.learning.scheduledSecs,
      protoScheduler.SchedulingState_Normal_Kind.relearning =>
        normalNewState!.relearning.learning.scheduledSecs,
      _ => null,
    };
    final resolvedLearningDueDay = learningScheduledSecs == null
        ? null
        : resolveLearningAnswerDueDay(
            scheduledSecs: learningScheduledSecs,
            answerTiming: answerTiming,
          );
    final resolvedLearningQueue = resolvedLearningDueDay == null
        ? CardQueue.learn
        : CardQueue.dayLearn;
    final resolvedLearningDue =
        resolvedLearningDueDay ??
        (learningScheduledSecs == null
            ? null
            : resolveLearningAnswerDueTimestamp(
                fuzzedLearningSecs: fuzzLearningIntervalSecs(
                  learningScheduledSecs,
                  fuzzSeed,
                ),
                answerTiming: answerTiming,
              ));
    final cardToApply =
        currentKind == protoScheduler.SchedulingState_Kind.normal ||
            (currentKind == protoScheduler.SchedulingState_Kind.filtered &&
                cappedAnswer.currentState.filtered.whichKind() ==
                    protoScheduler.SchedulingState_Filtered_Kind.rescheduling)
        ? Card.fromProto(
            card.toProto()
              ..lastReviewTimeSecs = Int64(
                answerTiming.answeredAtMillis ~/ 1000,
              ),
          )
        : card;
    late Card appliedCard;
    if (currentKind == protoScheduler.SchedulingState_Kind.normal) {
      if (newKind != protoScheduler.SchedulingState_Kind.normal) {
        throw ArgumentError.value(
          cappedAnswer.newState,
          'answer.newState',
          'must match the current Normal state wrapper',
        );
      }
      appliedCard = _applyNormalCardAnswerState(
        card: cardToApply,
        answer: cappedAnswer,
        desiredRetention: desiredRetention,
        learningQueue: resolvedLearningQueue,
        learningDue: resolvedLearningDue,
        reviewDueDay: resolvedReviewDueDay,
      );
    } else if (currentKind != protoScheduler.SchedulingState_Kind.filtered) {
      throw ArgumentError.value(
        cappedAnswer.currentState,
        'answer.currentState',
        'must contain a Normal or filtered state wrapper',
      );
    } else {
      final currentFilteredKind = cappedAnswer.currentState.filtered
          .whichKind();
      if (currentFilteredKind ==
          protoScheduler.SchedulingState_Filtered_Kind.preview) {
        if (newKind != protoScheduler.SchedulingState_Kind.filtered ||
            cappedAnswer.newState.filtered.whichKind() !=
                protoScheduler.SchedulingState_Filtered_Kind.preview) {
          throw ArgumentError.value(
            cappedAnswer.newState,
            'answer.newState',
            'must contain a filtered Preview state matching current state',
          );
        }
        final nextPreview = cappedAnswer.newState.filtered.preview;
        final previewDueTimestampSecs = nextPreview.finished
            ? null
            : resolveLearningAnswerDueTimestamp(
                fuzzedLearningSecs: fuzzLearningIntervalSecs(
                  nextPreview.scheduledSecs,
                  fuzzSeed,
                ),
                answerTiming: answerTiming,
              );
        appliedCard = applyFilteredPreviewCardAnswerState(
          card: cardToApply,
          answer: cappedAnswer,
          dueTimestampSecs: previewDueTimestampSecs,
        );
      } else if (currentFilteredKind ==
          protoScheduler.SchedulingState_Filtered_Kind.rescheduling) {
        if (newKind != protoScheduler.SchedulingState_Kind.normal &&
            (newKind != protoScheduler.SchedulingState_Kind.filtered ||
                cappedAnswer.newState.filtered.whichKind() !=
                    protoScheduler
                        .SchedulingState_Filtered_Kind
                        .rescheduling)) {
          throw ArgumentError.value(
            cappedAnswer.newState,
            'answer.newState',
            'must contain a Normal or filtered rescheduling state',
          );
        }
        appliedCard = applyReschedulingFilteredCardAnswerState(
          card: cardToApply,
          answer: cappedAnswer,
          learningQueue: resolvedLearningQueue,
          learningDue: resolvedLearningDue,
          reviewDueDay: resolvedReviewDueDay,
          desiredRetention: desiredRetention,
        );
        final currentState =
            cappedAnswer.currentState.filtered.rescheduling.originalState;
        final nextState = newKind == protoScheduler.SchedulingState_Kind.normal
            ? cappedAnswer.newState.normal
            : cappedAnswer.newState.filtered.rescheduling.originalState;
        _validateNormalCardAnswerState(
          currentState,
          'answer.currentState.filtered.rescheduling.originalState',
        );
        _validateNormalCardAnswerState(
          nextState,
          newKind == protoScheduler.SchedulingState_Kind.normal
              ? 'answer.newState.normal'
              : 'answer.newState.filtered.rescheduling.originalState',
        );
      } else {
        throw ArgumentError.value(
          cappedAnswer.currentState.filtered,
          'answer.currentState.filtered',
          'must contain a Preview or rescheduling state',
        );
      }
    }

    if (suspendLeechedCards &&
        normalNewState != null &&
        _normalCardAnswerStateIsLeeched(normalNewState)) {
      appliedCard = Card.fromProto(
        appliedCard.toProto()..queue = CardQueue.suspended.value,
      );
    }
    appliedCard = Card.fromProto(appliedCard.toProto()..usn = answerUsn);

    final revlog = revlogEntryFromCardAnswer(
      answer: cappedAnswer,
      usn: answerUsn,
      secsUntilDayRollover: answerTiming.secsUntilDayRollover,
    );
    final newStateIsLeeched =
        normalNewState != null &&
        _normalCardAnswerStateIsLeeched(normalNewState);
    await runZoned(
      () => recordCardAnswerResult(
        onAnswerCommitted: onAnswerCommitted,
        card: appliedCard,
        revlog: revlog,
        leechTagNoteId: newStateIsLeeched ? card.noteId : null,
        leechTagUsn: newStateIsLeeched ? answerUsn : null,
        loadBalancerContext: loadBalancerContext,
        homeDeckConfigId: homeDeckConfig.id,
      ),
      zoneValues: {
        _answerCardExpectedSnapshotZoneKey: card,
        _answerDeckStatsInputZoneKey: _AnswerDeckStatsInput(
          daysElapsed: answerTiming.daysElapsed,
          millisecondsTaken: cappedAnswer.millisecondsTaken,
          usn: answerUsn,
        ),
        _answerSiblingBuryInputZoneKey: _AnswerSiblingBuryInput(
          buryNew: buryNewSiblings,
          buryReviews:
              buryReviewSiblings &&
              switch (card.queue) {
                CardQueue.learn ||
                CardQueue.previewRepeat ||
                CardQueue.dayLearn ||
                CardQueue.review => true,
                CardQueue.newCard ||
                CardQueue.suspended ||
                CardQueue.schedBuried ||
                CardQueue.userBuried => false,
              },
          buryDayLearning:
              buryInterdayLearningSiblings &&
              switch (card.queue) {
                CardQueue.learn ||
                CardQueue.previewRepeat ||
                CardQueue.dayLearn => true,
                CardQueue.newCard ||
                CardQueue.review ||
                CardQueue.suspended ||
                CardQueue.schedBuried ||
                CardQueue.userBuried => false,
              },
          usn: answerUsn,
        ),
      },
    );
    return appliedCard;
  }

  List<Deck> _decksAfterAnswer({
    required Card card,
    required int daysElapsed,
    required int millisecondsTaken,
    required int usn,
  }) {
    final assignedDeck = _deckStorage.getDeck(card.deckId);
    if (assignedDeck == null) return const [];
    final decks = <Deck>[assignedDeck];
    final names = assignedDeck.name.split('::');
    for (var depth = 1; depth < names.length; depth++) {
      final parent = _deckStorage.getDeckByName(
        names.take(depth).join('\u001f'),
      );
      if (parent != null) decks.add(parent);
    }

    final queue = card.queue;
    final newDelta = queue == CardQueue.newCard ? 1 : 0;
    final reviewDelta = queue == CardQueue.review || queue == CardQueue.dayLearn
        ? 1
        : 0;
    final nowSecs =
        (_nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch) ~/ 1000;
    return [
      for (final deck in decks)
        () {
          final common = deck.common.deepCopy();
          if (common.lastDayStudied != daysElapsed) {
            common
              ..lastDayStudied = daysElapsed
              ..newStudied = 0
              ..learningStudied = 0
              ..reviewStudied = 0
              ..millisecondsStudied = 0;
          }
          common
            ..newStudied = _wrapInt32(common.newStudied + newDelta)
            ..reviewStudied = _wrapInt32(common.reviewStudied + reviewDelta)
            ..millisecondsStudied = _wrapInt32(
              common.millisecondsStudied + millisecondsTaken,
            );
          return Deck(
            id: deck.id,
            name: deck.name,
            mtimeSecs: Int64(nowSecs),
            usn: usn,
            common: common,
            kind: deck.kind,
          );
        }(),
    ];
  }

  Card _applyNormalCardAnswerState({
    required Card card,
    required protoScheduler.CardAnswer answer,
    required double? desiredRetention,
    CardQueue? learningQueue,
    int? learningDue,
    int? reviewDueDay,
  }) {
    final normal = answer.newState.normal;
    _validateNormalCardAnswerState(
      answer.currentState.normal,
      'answer.currentState.normal',
    );
    _validateNormalCardAnswerState(normal, 'answer.newState.normal');
    return switch (normal.whichKind()) {
      protoScheduler.SchedulingState_Normal_Kind.new_1 =>
        applyNewCardAnswerState(
          card: card,
          answer: answer,
          desiredRetention: desiredRetention,
        ),
      protoScheduler.SchedulingState_Normal_Kind.learning => () {
        if (learningQueue == null || learningDue == null) {
          throw ArgumentError(
            'learningQueue and learningDue are required for Normal/Learning',
          );
        }
        return applyLearningCardAnswerState(
          card: card,
          answer: answer,
          queue: learningQueue,
          due: learningDue,
          desiredRetention: desiredRetention,
        );
      }(),
      protoScheduler.SchedulingState_Normal_Kind.review => () {
        if (reviewDueDay == null) {
          throw ArgumentError.value(
            reviewDueDay,
            'reviewDueDay',
            'is required for Normal/Review',
          );
        }
        return applyReviewCardAnswerState(
          card: card,
          answer: answer,
          dueDay: reviewDueDay,
          desiredRetention: desiredRetention,
        );
      }(),
      protoScheduler.SchedulingState_Normal_Kind.relearning => () {
        if (learningQueue == null || learningDue == null) {
          throw ArgumentError(
            'learningQueue and learningDue are required for Normal/Relearning',
          );
        }
        return applyRelearningCardAnswerState(
          card: card,
          answer: answer,
          queue: learningQueue,
          due: learningDue,
          desiredRetention: desiredRetention,
        );
      }(),
      protoScheduler.SchedulingState_Normal_Kind.notSet =>
        throw ArgumentError.value(
          normal,
          'answer.newState.normal',
          'must contain a Normal state variant',
        ),
    };
  }

  bool _normalCardAnswerStateIsLeeched(
    protoScheduler.SchedulingState_Normal state,
  ) => switch (state.whichKind()) {
    protoScheduler.SchedulingState_Normal_Kind.review => state.review.leeched,
    protoScheduler.SchedulingState_Normal_Kind.relearning =>
      state.relearning.review.leeched,
    protoScheduler.SchedulingState_Normal_Kind.new_1 ||
    protoScheduler.SchedulingState_Normal_Kind.learning ||
    protoScheduler.SchedulingState_Normal_Kind.notSet => false,
  };

  bool _sameCardSnapshot(Card first, Card second) =>
      base64Encode(first.toProto().writeToBuffer()) ==
      base64Encode(second.toProto().writeToBuffer());

  void _validateNormalCardAnswerState(
    protoScheduler.SchedulingState_Normal state,
    String argumentName,
  ) {
    void require(bool valid, Object value, String field) {
      if (!valid) {
        throw ArgumentError.value(
          value,
          '$argumentName.$field',
          'is missing a required field',
        );
      }
    }

    switch (state.whichKind()) {
      case protoScheduler.SchedulingState_Normal_Kind.new_1:
        require(state.new_1.hasPosition(), state.new_1, 'new.position');
      case protoScheduler.SchedulingState_Normal_Kind.learning:
        final learning = state.learning;
        require(
          learning.hasRemainingSteps() &&
              learning.hasScheduledSecs() &&
              learning.hasElapsedSecs(),
          learning,
          'learning',
        );
      case protoScheduler.SchedulingState_Normal_Kind.review:
        final review = state.review;
        require(
          review.hasScheduledDays() &&
              review.hasElapsedDays() &&
              review.hasEaseFactor() &&
              review.hasLapses(),
          review,
          'review',
        );
      case protoScheduler.SchedulingState_Normal_Kind.relearning:
        final relearning = state.relearning;
        require(
          relearning.hasReview() && relearning.hasLearning(),
          relearning,
          'relearning',
        );
        final review = relearning.review;
        require(
          review.hasScheduledDays() &&
              review.hasElapsedDays() &&
              review.hasEaseFactor() &&
              review.hasLapses(),
          review,
          'relearning.review',
        );
        final learning = relearning.learning;
        require(
          learning.hasRemainingSteps() &&
              learning.hasScheduledSecs() &&
              learning.hasElapsedSecs(),
          learning,
          'relearning.learning',
        );
      case protoScheduler.SchedulingState_Normal_Kind.notSet:
        throw ArgumentError.value(
          state,
          argumentName,
          'must contain a Normal state variant',
        );
    }
  }

  Never _missingLearningTiming(String cardType) => throw StateError(
    'scheduledSecs and elapsedSecs are required for $cardType cards',
  );

  protoScheduler.SchedulingStates _learningSchedulingStatesToProto(
    LearningCardSchedulingStates states,
    protoScheduler.SchedulingState_Normal Function(LearningCardTransition)
    toProto,
  ) {
    protoScheduler.SchedulingState wrap(LearningCardTransition state) =>
        protoScheduler.SchedulingState(normal: toProto(state));

    return protoScheduler.SchedulingStates(
      current: wrap(states.current),
      again: wrap(states.again),
      hard: wrap(states.hard),
      good: wrap(states.good),
      easy: wrap(states.easy),
    );
  }

  protoScheduler.SchedulingStates _reviewSchedulingStatesToProto(
    ReviewCardSchedulingStates states,
  ) {
    protoScheduler.SchedulingState wrap(ReviewCardTransition state) =>
        protoScheduler.SchedulingState(
          normal: _reviewCardTransitionToNormalProto(state),
        );

    return protoScheduler.SchedulingStates(
      current: wrap(states.current),
      again: wrap(states.again),
      hard: wrap(states.hard),
      good: wrap(states.good),
      easy: wrap(states.easy),
    );
  }

  /// Returns the union of note tags in [deckId] and its descendants.
  ///
  /// The host combines these with the collection tag table to preserve
  /// TagsDialog's custom-study selection and hierarchy behavior.
  Future<List<String>> tagsForDeck(Int64 deckId) async {
    final deck = _deckStorage.getDeck(deckId);
    if (deck == null) throw StateError('deck not found: $deckId');
    final ids = _deckStorage.deckIdWithChildren(deck).toList(growable: false);
    if (ids.isEmpty) return const [];
    final placeholders = List.filled(ids.length, '?').join(', ');
    final rows = _database.select(
      'SELECT n.tags FROM cards c JOIN notes n ON n.id = c.nid '
      'WHERE c.did IN ($placeholders) ORDER BY n.id, c.id',
      ids.map(_toSqlInt64).toList(growable: false),
    );
    final tagsOnNotes = <String>{};
    for (final row in rows) {
      tagsOnNotes.addAll(_splitTags(row['tags'] as String));
    }
    return tagsOnNotes.toList(growable: false);
  }

  /// Returns stored cards in the requested ID order, omitting missing IDs.
  ///
  /// IDs are chunked to stay below conservative SQLite bind-parameter limits.
  Future<List<Card>> getCardsByIds(
    Iterable<CardId> ids, {
    bool Function()? shouldAbort,
  }) async {
    var workSinceYield = 0;
    Future<void> checkpoint() async {
      if (shouldAbort?.call() ?? false) {
        throw const FsrsOptimalRetentionInterrupted();
      }
      if (++workSinceYield < 256) return;
      workSinceYield = 0;
      await Future<void>.delayed(Duration.zero);
      if (shouldAbort?.call() ?? false) {
        throw const FsrsOptimalRetentionInterrupted();
      }
    }

    if (shouldAbort?.call() ?? false) {
      throw const FsrsOptimalRetentionInterrupted();
    }
    final orderedIds = <CardId>[];
    for (final id in ids) {
      orderedIds.add(id);
      if (shouldAbort != null) await checkpoint();
    }
    if (orderedIds.isEmpty) return const [];
    final cardsById = <String, Card>{};
    for (var start = 0; start < orderedIds.length; start += 500) {
      final chunk = orderedIds.skip(start).take(500).toList(growable: false);
      final placeholders = List.filled(chunk.length, '?').join(', ');
      final rows = _database.select(
        'SELECT id, nid, did, ord, cast(mod AS integer), usn, type, queue, '
        'due, cast(ivl AS integer), factor, reps, lapses, left, odue, odid, '
        'flags, data FROM cards WHERE id IN ($placeholders)',
        chunk.map(_toSqlInt64).toList(growable: false),
      );
      for (final row in rows) {
        final card = _cardFromRow(row);
        cardsById[card.id.toString()] = card;
        if (shouldAbort != null) await checkpoint();
      }
    }
    final result = <Card>[];
    for (final id in orderedIds) {
      if (cardsById[id.toString()] case final card?) result.add(card);
      if (shouldAbort != null) await checkpoint();
    }
    return result;
  }

  /// Generates Notes or Cards text for the whole collection or a selected
  /// deck and its descendants. This only returns memory text; file delivery is
  /// the responsibility of the platform host.
  Future<CollectionTextExportResult> exportText({
    required bool cards,
    required CollectionTextExportOptions options,
    Int64? deckId,
  }) async {
    final deckIds = deckId == null
        ? null
        : _deckStorage
              .deckIdWithChildren(
                _deckStorage.getDeck(deckId) ??
                    (throw StateError('deck not found: $deckId')),
              )
              .toList();
    if (deckIds != null && deckIds.isEmpty) {
      return generateCollectionTextExport(
        cards: cards,
        options: options,
        notes: const [],
        cardRecords: const [],
      );
    }
    final selectedCards = _database
        .select(
          deckIds == null
              ? 'SELECT id FROM cards ORDER BY id'
              : 'SELECT id FROM cards WHERE did IN (${List.filled(deckIds.length, '?').join(',')}) ORDER BY id',
          deckIds?.map(_toSqlInt64).toList() ?? const [],
        )
        .map((row) => _readInt64(row.columnAt(0)))
        .toList();
    final cardValues = await getCardsByIds(selectedCards);
    final deckNames = {
      for (final deck in _deckStorage.getAllDecks()) deck.id: deck.name,
    };
    if (cards) {
      final noteValues = await getNotesByIds(
        cardValues.map((card) => card.noteId).toSet(),
      );
      final notesById = {for (final note in noteValues) note.id: note};
      final typeIds = noteValues
          .map((note) => NotetypeId(note.notetypeId))
          .toSet();
      final types = await getNotetypesByIds(typeIds);
      final typesById = {for (final type in types) type.id.value: type};
      const renderer = BrowserCardTemplateRenderer();
      final rendered = <CollectionTextExportCard>[];
      for (final card in cardValues) {
        final note = notesById[card.noteId];
        final type = note == null ? null : typesById[note.notetypeId];
        if (note == null || type == null) continue;
        final sides = renderer.render(
          note: note,
          card: card,
          notetype: type,
          deckName: deckNames[card.deckId] ?? '',
          useBrowserFormats: false,
          prettifyAv: false,
        );
        if (!sides.isAvailable) {
          throw StateError(
            'Unable to render card ${card.id}: ${sides.unavailableReason}',
          );
        }
        rendered.add(
          CollectionTextExportCard(
            id: card.id,
            question: exportTextField(sides.questionHtml!, options.includeHtml),
            answer: exportCardAnswer(sides.answerHtml!, options.includeHtml),
          ),
        );
      }
      return generateCollectionTextExport(
        cards: true,
        options: options,
        notes: const [],
        cardRecords: rendered,
      );
    }
    final noteIds = cardValues.map((card) => card.noteId).toSet().toList()
      ..sort((a, b) => a.compareTo(b));
    final notes = await getNotesByIds(noteIds);
    final noteDecks = <Int64, Int64>{};
    final allCardsByNote = await cardsOfNotes(noteIds);
    for (final entry in allCardsByNote.entries) {
      final noteCards = entry.value.toList()
        ..sort((a, b) => a.templateIdx.compareTo(b.templateIdx));
      if (noteCards.isNotEmpty) noteDecks[entry.key] = noteCards.first.deckId;
    }
    final types = await getNotetypesByIds(
      notes.map((note) => NotetypeId(note.notetypeId)).toSet(),
    );
    final typesById = {for (final type in types) type.id.value: type};
    final fieldColumnCount = types.fold<int>(
      0,
      (max, type) => type.fields.length > max ? type.fields.length : max,
    );
    final records = [
      for (final note in notes)
        CollectionTextExportNote(
          guid: note.guid,
          notetypeName: typesById[note.notetypeId]?.name ?? '',
          deckName: deckNames[noteDecks[note.id]] ?? '',
          fields: note.fields
              .map((field) => exportTextField(field, options.includeHtml))
              .toList(),
          tags: note.tags,
        ),
    ];
    return generateCollectionTextExport(
      cards: false,
      options: options,
      notes: records,
      cardRecords: const [],
      fieldColumnCount: fieldColumnCount,
    );
  }

  /// Updates all persisted scheduling fields for [card].
  Future<void> updateCard(Card card) async {
    await _withExternalCollectionMutation(() => _updateCardSync(card));
    await _flushIfAutocommit();
  }

  int _updateCardSync(Card card) {
    _database.execute('''
      UPDATE cards SET nid = ?, did = ?, ord = ?, mod = ?, usn = ?,
        type = ?, queue = ?, due = ?, ivl = ?, factor = ?, reps = ?,
        lapses = ?, left = ?, odue = ?, odid = ?, flags = ?, data = ?
      WHERE id = ?
    ''', _cardValues(card)..add(_toSqlInt64(card.id)));
    final updatedRows = _database.updatedRows;
    if (updatedRows > 0) discardExistingNoteUpdateUndoHistory();
    return updatedRows;
  }

  Future<CardId> addCard(Card card) async {
    final id = await _withExternalCollectionMutation(() {
      final inserted = _addCardSync(card);
      discardExistingNoteUpdateUndoHistory();
      return inserted;
    });
    await _flushIfAutocommit();
    return id;
  }

  CardId _addCardSync(Card card) {
    final values = _cardValues(card);
    final now = _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
    // Partial migration databases may not yet have a review log. Never
    // reattach orphan reviews when the clock repeats a deleted card ID.
    final hasReviews = _database
        .select(
          "SELECT 1 FROM sqlite_master WHERE type='table' AND name='revlog'",
        )
        .isNotEmpty;
    final historical = hasReviews
        ? 'EXISTS(SELECT 1 FROM revlog WHERE cid=?1)'
        : '0';
    final highest = hasReviews
        ? 'coalesce((SELECT max(cid) FROM revlog),0)'
        : '0';
    final statement = _database.prepare('''
      INSERT INTO cards (
        id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps,
        lapses, left, odue, odid, flags, data
      ) VALUES (
        CASE WHEN ?1 IN (SELECT id FROM cards) OR $historical
          THEN max(coalesce((SELECT max(id) FROM cards),0),
                   $highest) + 1
          ELSE ?1 END,
        ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
      )
    ''');
    late final CardId id;
    try {
      statement.execute([now, ...values]);
      id = _readInt64(
        _database
            .select('SELECT id FROM cards WHERE rowid = last_insert_rowid()')
            .single
            .columnAt(0),
      );
    } finally {
      statement.close();
    }
    return id;
  }

  Future<bool> addCardIfUnique(Card card) async {
    final inserted = await _withExternalCollectionMutation(() {
      final values = _cardValues(card);
      final statement = _database.prepare('''
      INSERT OR IGNORE INTO cards (
        id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps,
        lapses, left, odue, odid, flags, data
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''');
      late final bool inserted;
      try {
        statement.execute([_toSqlInt64(card.id), ...values]);
        inserted = _database.updatedRows == 1;
      } finally {
        statement.close();
      }
      if (inserted) discardExistingNoteUpdateUndoHistory();
      return inserted;
    });
    await _flushIfAutocommit();
    return inserted;
  }

  Future<void> addOrUpdateCard(Card card) async {
    await _withExternalCollectionMutation(() {
      _database.execute(
        '''
      INSERT OR REPLACE INTO cards (
        id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps,
        lapses, left, odue, odid, flags, data
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''',
        [_toSqlInt64(card.id), ..._cardValues(card)],
      );
      if (_database.updatedRows > 0) discardExistingNoteUpdateUndoHistory();
    });
    await _flushIfAutocommit();
  }

  Future<void> removeCard(CardId id) async {
    await _withExternalCollectionMutation(() {
      _database.execute('DELETE FROM cards WHERE id = ?', [_toSqlInt64(id)]);
      if (_database.updatedRows > 0) discardExistingNoteUpdateUndoHistory();
    });
    await _flushIfAutocommit();
  }

  List<Object?> _cardValues(Card card) => [
    _toSqlInt64(card.noteId),
    _toSqlInt64(card.deckId),
    card.templateIdx,
    _toSqlInt64(card.mtimeSecs),
    card.usn,
    card.ctype.value,
    card.queue.value,
    card.due,
    card.interval,
    card.easeFactorRaw,
    card.reps,
    card.lapses,
    card.remainingStepsRaw,
    card.originalDue,
    _toSqlInt64(card.originalDeckId),
    card.flags,
    _cardDataJson(card),
  ];

  /// Returns due review or interday-learning cards in the explicitly supplied
  /// active decks, in Core's selected review order. Timing and FSRS state are
  /// caller inputs; this query does not inspect collection configuration.
  Future<List<DueCardCandidate>> dueCardCandidates({
    required Iterable<Int64> activeDeckIds,
    required DueCardKind kind,
    required ReviewCardOrder reviewOrder,
    required bool fsrsEnabled,
    required int daysElapsed,
    required Int64 now,
    required Int64 nextDayAt,
  }) async {
    _requiredUnsigned(daysElapsed, 32, 'daysElapsed');
    final deckIds = <Int64>[];
    final seenDeckIds = <String>{};
    for (final deckId in activeDeckIds) {
      if (seenDeckIds.add(deckId.toString())) deckIds.add(deckId);
    }
    if (deckIds.isEmpty) return const [];

    // The CTE preserves the caller's deck order for Core's Deck subclause.
    // Typed Int64 decimal literals avoid SQLite's bound-variable limit.
    final activeDeckValues = deckIds.indexed
        .map((entry) => '(${entry.$2}, ${entry.$1 + 1})')
        .join(', ');
    final orderBy = _dueCardReviewOrderSql(
      reviewOrder: reviewOrder,
      fsrsEnabled: fsrsEnabled,
      daysElapsed: daysElapsed,
      now: now,
      nextDayAt: nextDayAt,
    );
    final queue = kind == DueCardKind.review ? 2 : 3;
    final rows = _database.select(
      'WITH active_decks(id, deck_order) AS (VALUES $activeDeckValues) '
      'SELECT c.id, c.nid, c.due, cast(c.ivl AS integer) AS ivl, '
      'cast(c.mod AS integer) AS mtime_secs, c.did, c.odid, c.reps '
      'FROM cards c WHERE c.did IN '
      '(SELECT id FROM active_decks) AND c.queue = ? AND c.due <= ? '
      'ORDER BY $orderBy',
      [queue, BigInt.from(daysElapsed)],
    );
    return rows
        .map(
          (row) => DueCardCandidate(
            id: _readInt64(row['id']),
            noteId: _readInt64(row['nid']),
            due: _optionalInt32(row['due']) ?? 0,
            interval: _readInt64(row['ivl']),
            mtimeSecs: _readInt64(row['mtime_secs']),
            currentDeckId: _readInt64(row['did']),
            originalDeckId: _readInt64(row['odid']),
            reps: _requiredUnsigned(row['reps'], 32, 'reps'),
            kind: kind,
          ),
        )
        .toList(growable: false);
  }

  /// Builds review queues for a normal or already built filtered [deckId], or
  /// the currently selected deck when omitted. The collection is read only;
  /// the caller owns filtered-deck building, rollover unburying, and any later
  /// scheduling or answer operations.
  Future<CollectionReviewQueue> buildReviewQueue({
    Int64? deckId,
    DateTime? now,
  }) async {
    final capturedNow = now ?? DateTime.now();
    final timing = timingTodayForNow(now: capturedNow);
    final rootId = deckId ?? currentDeckId;
    final root = _deckStorage.getDeck(rootId);
    if (root == null) throw StateError('deck not found: $rootId');
    final configMap = _deckConfigStorage.getDeckConfigMap();
    final rootConfig = root.configId == null ? null : configMap[root.configId];
    final defaultConfig = DeckConfig.defaults().inner;
    final config = rootConfig?.inner;
    final activeDecks = root.kind is FilteredDeckKind
        ? <Deck>[root]
        : <Deck>[
            root,
            ..._deckStorage
                .childDecks(root)
                .where((deck) => deck.kind is NormalDeckKind),
          ];
    final activeDeckIds = activeDecks.map((deck) => deck.id).toList();
    final applyAllParentLimits =
        _readConfigBool('applyAllParentLimits') ?? false;
    final newCardsIgnoreReviewLimit =
        _readConfigBool('newCardsIgnoreReviewLimit') ?? false;
    final limitsDecks = <Deck>[...activeDecks];
    if (applyAllParentLimits) {
      final activeNames = activeDecks.map((deck) => deck.name).toSet();
      for (final deck in _deckStorage.getAllDecksInNameOrder()) {
        if (deck.name != root.name &&
            root.name.startsWith('${deck.name}::') &&
            !activeNames.contains(deck.name)) {
          limitsDecks.add(deck);
        }
      }
    }

    final parents = <Int64, Int64?>{};
    final decksByName = {for (final deck in limitsDecks) deck.name: deck};
    for (final deck in limitsDecks) {
      if (deck.id == root.id) continue;
      final separator = deck.name.lastIndexOf('::');
      if (separator >= 0) {
        final parent = decksByName[deck.name.substring(0, separator)];
        if (parent != null) parents[deck.id] = parent.id;
      }
    }

    final deckLimits = <Int64, QueueDeckLimit>{};
    for (final deck in limitsDecks) {
      if (deck.id == root.id) continue;
      deckLimits[deck.id] = _queueDeckLimit(
        deck,
        configMap,
        timing.daysElapsed,
        newCardsIgnoreReviewLimit,
      );
    }
    var rootLimit = _queueDeckLimit(
      root,
      configMap,
      timing.daysElapsed,
      newCardsIgnoreReviewLimit,
    );
    if (applyAllParentLimits) {
      for (final parent in limitsDecks) {
        if (parent.id == root.id || !root.name.startsWith('${parent.name}::')) {
          continue;
        }
        final parentLimit = _queueDeckLimit(
          parent,
          configMap,
          timing.daysElapsed,
          newCardsIgnoreReviewLimit,
        );
        rootLimit = QueueDeckLimit(
          review: _minQueueLimit(rootLimit.review, parentLimit.review),
          newCards: _minQueueLimit(rootLimit.newCards, parentLimit.newCards),
        );
      }
    }

    final reviewOrder = _reviewCardOrder(config?.reviewOrder.value ?? 0);
    final fsrsEnabled = _readConfigBool('fsrs') ?? false;
    final intraday = await intradayLearningCandidates(
      activeDeckIds: activeDeckIds,
      learnCutoffSecs: Int64(timing.nextDayAt),
    );
    final dayLearning = await dueCardCandidates(
      activeDeckIds: activeDeckIds,
      kind: DueCardKind.interdayLearning,
      reviewOrder: reviewOrder,
      fsrsEnabled: fsrsEnabled,
      daysElapsed: timing.daysElapsed,
      now: Int64(timing.now),
      nextDayAt: Int64(timing.nextDayAt),
    );
    final reviews = await dueCardCandidates(
      activeDeckIds: activeDeckIds,
      kind: DueCardKind.review,
      reviewOrder: reviewOrder,
      fsrsEnabled: fsrsEnabled,
      daysElapsed: timing.daysElapsed,
      now: Int64(timing.now),
      nextDayAt: Int64(timing.nextDayAt),
    );

    final gatherPriority = config?.newCardGatherPriority.value ?? 0;
    final gatherByDeck = gatherPriority == 0 || gatherPriority == 5;
    final salt =
        ((BigInt.from(timing.daysElapsed) * BigInt.from(2654435761)) &
                BigInt.from(0xffffffff))
            .toInt();
    final gatherSorting = switch (gatherPriority) {
      0 => NewCardCandidateSorting.lowestPosition,
      1 => NewCardCandidateSorting.lowestPosition,
      2 => NewCardCandidateSorting.highestPosition,
      3 || 5 => NewCardCandidateSorting.randomNotes,
      4 => NewCardCandidateSorting.randomCards,
      _ => throw ArgumentError.value(gatherPriority, 'newCardGatherPriority'),
    };
    final newByDeck = <Int64, List<NewCardCandidate>>{};
    var sortedNew = <NewCardCandidate>[];
    if (gatherByDeck) {
      for (final activeDeck in activeDecks) {
        newByDeck[activeDeck.id] = await newCardCandidates(
          deckId: activeDeck.id,
          sorting: gatherSorting,
          salt: gatherSorting == NewCardCandidateSorting.randomNotes
              ? salt
              : null,
        );
      }
    } else {
      sortedNew = await activeNewCardCandidates(
        activeDeckIds: activeDeckIds,
        sorting: gatherSorting,
        salt:
            gatherSorting == NewCardCandidateSorting.randomNotes ||
                gatherSorting == NewCardCandidateSorting.randomCards
            ? salt
            : null,
      );
    }
    final mtimeById = <Int64, Int64>{
      for (final card in intraday) card.id: card.mtimeSecs,
      for (final card in dayLearning) card.id: card.mtimeSecs,
      for (final card in reviews) card.id: card.mtimeSecs,
      for (final card in sortedNew) card.id: card.mtimeSecs,
      for (final cards in newByDeck.values)
        for (final card in cards) card.id: card.mtimeSecs,
    };
    final newById = <Int64, NewCardCandidate>{
      for (final card in sortedNew) card.id: card,
      for (final cards in newByDeck.values)
        for (final card in cards) card.id: card,
    };

    final decksById = {
      for (final deck in _deckStorage.getAllDecks()) deck.id: deck,
    };
    QueueBuryMode buryMode(Int64 id) {
      final deck = decksById[id];
      if (deck == null) return const QueueBuryMode();
      final configId = deck.configId;
      final inner = configId == null ? null : configMap[configId]?.inner;
      return QueueBuryMode(
        buryNew: inner?.buryNew ?? false,
        buryReviews: inner?.buryReviews ?? false,
        buryInterdayLearning: inner?.buryInterdayLearning ?? false,
      );
    }

    QueueCandidate<Int64, Int64, Int64> queueCandidate({
      required Int64 cardId,
      required Int64 noteId,
      required Int64 currentDeckId,
      required Int64 originalDeckId,
    }) => QueueCandidate(
      cardId: cardId,
      noteId: noteId,
      currentDeckId: currentDeckId,
      originalDeckId: originalDeckId,
      buryMode: buryMode(
        originalDeckId == Int64.ZERO ? currentDeckId : originalDeckId,
      ),
    );

    final admitted = admitQueueCandidates<Int64, Int64, Int64>(
      QueueAdmissionInput(
        time: QueueAdmissionTime(
          nowSecs: timing.now,
          daysElapsed: timing.daysElapsed,
          nextDayAtSecs: timing.nextDayAt,
        ),
        rootDeckId: root.id,
        intradayCandidatesForBuryState: [
          for (final card in intraday)
            queueCandidate(
              cardId: card.id,
              noteId: card.noteId,
              currentDeckId: card.currentDeckId,
              originalDeckId: card.originalDeckId,
            ),
        ],
        dayLearningCandidates: [
          for (final card in dayLearning)
            queueCandidate(
              cardId: card.id,
              noteId: card.noteId,
              currentDeckId: card.currentDeckId,
              originalDeckId: card.originalDeckId,
            ),
        ],
        reviewCandidates: [
          for (final card in reviews)
            queueCandidate(
              cardId: card.id,
              noteId: card.noteId,
              currentDeckId: card.currentDeckId,
              originalDeckId: card.originalDeckId,
            ),
        ],
        newCandidates: [
          for (final card in sortedNew)
            queueCandidate(
              cardId: card.id,
              noteId: card.noteId,
              currentDeckId: card.currentDeckId,
              originalDeckId: card.originalDeckId,
            ),
        ],
        newCandidatesByDeck: {
          for (final entry in newByDeck.entries)
            entry.key: [
              for (final card in entry.value)
                queueCandidate(
                  cardId: card.id,
                  noteId: card.noteId,
                  currentDeckId: card.currentDeckId,
                  originalDeckId: card.originalDeckId,
                ),
            ],
        },
        newDeckOrder: activeDeckIds,
        newGatherPath: gatherByDeck
            ? NewCardGatherPath.byDeck
            : NewCardGatherPath.sorted,
        newCardsIgnoreReviewLimit: newCardsIgnoreReviewLimit,
        rootReviewLimit: rootLimit.review,
        rootNewLimit: rootLimit.newCards,
        deckLimits: deckLimits,
        parentDeckIds: parents,
      ),
    );

    final admittedReviews = [
      for (final candidate in admitted.reviews)
        ReviewQueueEntry(
          id: candidate.cardId,
          mtime: mtimeById[candidate.cardId]!,
          kind: ReviewQueueEntryKind.review,
        ),
    ];
    final admittedDayLearning = [
      for (final candidate in admitted.dayLearning)
        ReviewQueueEntry(
          id: candidate.cardId,
          mtime: mtimeById[candidate.cardId]!,
          kind: ReviewQueueEntryKind.learning,
        ),
    ];
    final main = composeMainQueue(
      reviews: admittedReviews,
      dayLearning: admittedDayLearning,
      newCards: [
        for (final candidate in admitted.newCards)
          MainQueueSortCandidate(
            id: candidate.cardId,
            noteId: candidate.noteId,
            templateIndex: newById[candidate.cardId]!.templateOrdinal,
            mtime: newById[candidate.cardId]!.mtimeSecs,
          ),
      ],
      sortOrder: config == null
          ? protoConfig
                .DeckConfig_Config_NewCardSortOrder
                .NEW_CARD_SORT_ORDER_NO_SORT
          : config.newCardSortOrder,
      daysElapsed: timing.daysElapsed,
      dayLearningMix:
          config?.interdayLearningMix ?? defaultConfig.interdayLearningMix,
      newReviewMix: config?.newMix ?? defaultConfig.newMix,
    );
    final learnAheadSecs = _readConfigInt('collapseTime') ?? 1200;
    final learningQueue = LearningQueue(
      nowSecs: timing.now,
      learningCutoffSecs: timing.now,
      learnAheadSecs: learnAheadSecs,
      nextDayAtSecs: timing.nextDayAt,
      mainQueueIsEmpty: main.isEmpty,
      entries: [
        for (final card in intraday)
          LearningQueueEntry(
            due: Int64(card.due),
            id: card.id,
            mtime: card.mtimeSecs,
            reps: card.reps,
          ),
      ],
    );
    final loadBalancer = (_readConfigBool('loadBalancer') ?? false)
        ? await _loadBalancerContextForTiming(timing)
        : null;
    return CollectionReviewQueue(
      main: List.unmodifiable(main),
      learning: learningQueue,
      counts: CollectionReviewQueueCounts(
        newCards: admitted.newCards.length,
        review: admitted.reviews.length,
        learning: learningQueue.learningCount + admitted.dayLearning.length,
      ),
      currentDay: timing.daysElapsed,
      buildTimeMillis: capturedNow.millisecondsSinceEpoch,
      loadBalancer: loadBalancer,
    );
  }

  /// Returns stored cards due in the half-open day range `[minDay, maxDay)`.
  ///
  /// The result has one bucket per day, including empty days. Cards retain
  /// SQLite's natural query order within each bucket. Queue and deck state are
  /// intentionally not filtered because Core's load-balancer history query
  /// includes every card due in the requested range.
  Future<List<List<DueCardHistoryCard>>> getAllCardsDueInRange({
    required int minDay,
    required int maxDay,
  }) async {
    if (minDay < 0 || minDay > 0xffffffff) {
      throw RangeError.range(minDay, 0, 0xffffffff, 'minDay');
    }
    if (maxDay < 0 || maxDay > 0xffffffff) {
      throw RangeError.range(maxDay, 0, 0xffffffff, 'maxDay');
    }
    if (maxDay <= minDay) {
      throw ArgumentError.value(
        maxDay,
        'maxDay',
        'must be greater than minDay',
      );
    }
    final dayCount = maxDay - minDay;
    // The only Core caller requests LOAD_BALANCE_DAYS (99). Keep this public
    // query bounded to that source window instead of allocating an enormous
    // vector for an otherwise valid u32 span.
    if (dayCount > 99) {
      throw RangeError.range(dayCount, 1, 99, 'dayCount');
    }

    final buckets = List<List<DueCardHistoryCard>>.generate(
      dayCount,
      (_) => <DueCardHistoryCard>[],
    );
    final rows = _database.select(
      'SELECT id, nid, did, due FROM cards WHERE due >= ? AND due < ?',
      [minDay, maxDay],
    );
    for (final row in rows) {
      final dueDay = _requiredSigned(row['due'], 32, 'due');
      buckets[dueDay - minDay].add(
        DueCardHistoryCard(
          id: _readInt64(row['id']),
          noteId: _readInt64(row['nid']),
          deckId: _readInt64(row['did']),
          dueDay: dueDay,
        ),
      );
    }
    return buckets;
  }

  /// Builds Core's initial load-balancer cache from collection card history.
  ///
  /// [today] is the caller-derived collection day, and
  /// [deckConfigByDeck] is the caller-resolved mapping from deck IDs to preset
  /// IDs. The method reads cards in Core's 99-day half-open range and loads all
  /// stored deck configs. [additionalConfigs] fill only IDs with no stored row,
  /// such as a selected config using Core defaults, before delegating grouping
  /// to [LoadBalancerCache.fromHistory]. It does not derive either input.
  Future<LoadBalancerCache> buildLoadBalancerCache({
    required int today,
    required Map<DeckId, DeckConfigId> deckConfigByDeck,
    Map<DeckConfigId, DeckConfig> additionalConfigs = const {},
  }) async {
    final history = await getAllCardsDueInRange(
      minDay: today,
      maxDay: today + 99,
    );
    final historyRows = history
        .map(
          (day) => day
              .map((card) => (card.id, card.noteId, card.deckId))
              .toList(growable: false),
        )
        .toList(growable: false);
    final configs = _deckConfigStorage.getDeckConfigMap();
    for (final entry in additionalConfigs.entries) {
      configs.putIfAbsent(entry.key, () => entry.value);
    }
    return LoadBalancerCache.fromHistory(
      cardsByDay: historyRows,
      deckConfigByDeck: deckConfigByDeck,
      configs: configs,
    );
  }

  /// Builds Core's initial load-balancer cache from stored collection decks.
  ///
  /// The deck-to-config mapping follows Core's `Deck::config_id()`: normal
  /// decks map to their stored config ID, including IDs without a matching
  /// config row, while filtered decks are omitted. Cards whose deck is absent
  /// from the mapping are skipped by [LoadBalancerCache.fromHistory].
  /// [today] is the caller-derived collection day; history still uses Core's
  /// 99-day half-open window and all stored configs are loaded.
  Future<LoadBalancerCache> buildLoadBalancerCacheFromCollection({
    required int today,
    Map<DeckConfigId, DeckConfig> additionalConfigs = const {},
  }) {
    final deckConfigByDeck = <DeckId, DeckConfigId>{};
    for (final deck in _deckStorage.getAllDecks()) {
      final configId = deck.configId;
      if (configId != null) deckConfigByDeck[deck.id] = configId;
    }
    return buildLoadBalancerCache(
      today: today,
      deckConfigByDeck: deckConfigByDeck,
      additionalConfigs: additionalConfigs,
    );
  }

  /// Builds the current collection timing and load-balancer cache together.
  ///
  /// Timing is resolved once from [now] (or the current time) and supplies both
  /// [CollectionLoadBalancerContext.daysElapsed] and [nextDayAt]. The cache is
  /// built from the same collection day using Core's deck mapping behavior.
  Future<CollectionLoadBalancerContext> loadBalancerContextForNow({
    DateTime? now,
  }) async {
    final timing = timingTodayForNow(now: now);
    return _loadBalancerContextForTiming(timing);
  }

  Future<CollectionLoadBalancerContext> _loadBalancerContextForTiming(
    SchedTimingToday timing, {
    Map<DeckConfigId, DeckConfig> additionalConfigs = const {},
  }) async {
    final cache = await buildLoadBalancerCacheFromCollection(
      today: timing.daysElapsed,
      additionalConfigs: additionalConfigs,
    );
    return CollectionLoadBalancerContext(
      daysElapsed: timing.daysElapsed,
      nextDayAt: TimestampSecs(timing.nextDayAt),
      cache: cache,
    );
  }

  /// Attaches a fixed collection load-balancer resolver to [baseContext].
  ///
  /// The supplied preset, note, fuzz seed, and [now] are used unchanged. One
  /// collection timing/cache context is resolved and captured by the returned
  /// callback, which then reuses that snapshot for each review interval.
  Future<ReviewSchedulingContext>
  reviewSchedulingContextWithLoadBalancerForNow({
    required ReviewSchedulingContext baseContext,
    required DeckConfigId deckConfigId,
    required NoteId? noteId,
    required BigInt? fuzzSeed,
    DateTime? now,
  }) async {
    final loadBalancerContext = await loadBalancerContextForNow(now: now);
    return baseContext.withLoadBalancedIntervalResolver(
      loadBalancerContext.reviewIntervalResolver(
        deckConfigId: deckConfigId,
        noteId: noteId,
        fuzzSeed: fuzzSeed,
      ),
    );
  }

  /// Assembles a review context using the stored card's home-deck config.
  ///
  /// When [loadBalancerEnabled] is false, [baseContext] is returned without
  /// reading card, deck, config, timing, or cache state. When enabled, the
  /// card's [Card.originalDeckId] is preferred when nonzero, matching Core's
  /// home-deck resolution for filtered cards. A filtered home deck has no
  /// config ID and leaves the base context unchanged. A missing config row
  /// keeps the deck's config ID and uses a null note ID, matching Core's
  /// default `bury_reviews == false` behavior.
  ///
  /// The resolver uses the supplied [fuzzSeed] unchanged and captures one
  /// timing/cache snapshot for [now]. This method does not write card or
  /// scheduling state.
  Future<ReviewSchedulingContext>
  reviewSchedulingContextWithCardLoadBalancerForNow({
    required ReviewSchedulingContext baseContext,
    required CardId cardId,
    required bool loadBalancerEnabled,
    required BigInt? fuzzSeed,
    DateTime? now,
  }) async {
    if (!loadBalancerEnabled) return baseContext;

    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');
    return _reviewSchedulingContextWithCardAtTiming(
      baseContext: baseContext,
      card: card,
      fuzzSeed: fuzzSeed,
      now: now,
    );
  }

  Future<ReviewSchedulingContext> _reviewSchedulingContextWithCardAtTiming({
    required ReviewSchedulingContext baseContext,
    required Card card,
    required BigInt? fuzzSeed,
    SchedTimingToday? timing,
    DateTime? now,
  }) async {
    final homeDeckId = card.originalDeckId == Int64.ZERO
        ? card.deckId
        : card.originalDeckId;
    final homeDeck = _deckStorage.getDeck(homeDeckId);
    if (homeDeck == null) throw StateError('deck not found: $homeDeckId');
    final deckConfigId = homeDeck.configId;
    if (deckConfigId == null) return baseContext;

    final config = _deckConfigStorage.getDeckConfig(deckConfigId);
    final noteId = config?.inner.buryReviews == true ? card.noteId : null;
    final snapshot = timing ?? timingTodayForNow(now: now);
    final loadBalancerContext = await _loadBalancerContextForTiming(snapshot);
    return baseContext.withLoadBalancedIntervalResolver(
      loadBalancerContext.reviewIntervalResolver(
        deckConfigId: deckConfigId,
        noteId: noteId,
        fuzzSeed: fuzzSeed,
      ),
    );
  }

  /// Calculates the four answer-button states for a stored normal-deck review
  /// card from one caller-selected collection timing snapshot.
  ///
  /// [baseContext] supplies dynamic non-config scheduler inputs, which remain
  /// intact while scheduler settings are projected from the card's assigned
  /// deck config. A missing config row uses Core-compatible defaults; config ID
  /// zero is invalid. When enabled, the card state and load-balancer resolver
  /// share one [now] and collection-day snapshot. When disabled, deck config is
  /// still read but load-balancer history is not. When collection FSRS is
  /// enabled, a missing stored memory state is derived from the card's revlogs
  /// using the resolved deck config and the same timing snapshot. Missing
  /// cards, non-review cards, missing decks, and filtered decks preserve
  /// [currentReviewCardStateForNow] errors. This is read-only and does not
  /// persist answer results.
  Future<ReviewCardSchedulingStates> reviewCardSchedulingStatesForCardForNow({
    required CardId cardId,
    required ReviewSchedulingContext baseContext,
    required bool loadBalancerEnabled,
    required BigInt? fuzzSeed,
    DateTime? now,
  }) async {
    final card = await getCard(cardId);
    if (card == null) throw StateError('card not found: $cardId');

    final deck = _validateNormalReviewCard(card);
    final deckConfigId = deck.configId;
    if (deckConfigId == null || deckConfigId == Int64.ZERO) {
      throw StateError('deck has no config ID: ${deck.id}');
    }
    final storedConfig = _deckConfigStorage.getDeckConfig(deckConfigId);
    final config =
        storedConfig ??
        DeckConfig(id: deckConfigId, inner: DeckConfig.defaults().inner);
    final timing = timingTodayForNow(now: now);
    final fsrsEnabled = readCollectionConfig('fsrs') == true;
    final fsrsShortTermWithStepsEnabled =
        readCollectionConfig('fsrs_short_term_with_steps_enabled') == true;
    final fsrsParams = config.fsrsParams;
    final fsrsAllowShortTerm = allowsFsrsShortTerm(
      fsrsEnabled: fsrsEnabled,
      params: fsrsParams,
    );
    var state = _currentReviewCardStateForCardAtTiming(card, timing);
    if (fsrsEnabled &&
        card.memoryState == null &&
        card.ctype != CardType.newCard) {
      final revlogs = _revlogStorage.getRevlogEntriesForCard(card.id)
        ..sort((a, b) => a.id.value.compareTo(b.id.value));
      final memoryState = computeFsrsMemoryState(
        revlogs: revlogs,
        nextDayAt: TimestampSecs(timing.nextDayAt),
        params: config.fsrsParams,
        historicalRetention: config.inner.historicalRetention,
        ignoreRevlogsBefore: _ignoreRevlogsBefore(config),
      );
      if (memoryState != null) {
        state = ReviewCardState(
          scheduledDays: state.scheduledDays,
          elapsedDays: state.elapsedDays,
          easeFactor: state.easeFactor,
          lapses: state.lapses,
          leeched: state.leeched,
          memoryState: memoryState,
        );
      }
    }
    var context = baseContext
        .withDeckConfig(config)
        .withFsrsShortTermSettings(
          allowShortTerm: fsrsAllowShortTerm,
          shortTermWithStepsEnabled: fsrsShortTermWithStepsEnabled,
        );
    if (fsrsEnabled) {
      final lastReviewTime =
          card.lastReviewTimeSecs ?? _revlogStorage.timeOfLastReview(card.id);
      final elapsedSeconds = lastReviewTime == null
          ? 0
          : (timing.nextDayAt - lastReviewTime.toInt()).toInt();
      final daysElapsed = elapsedSeconds <= 0 ? 0 : elapsedSeconds ~/ 86400;
      final calculated = computeFsrsNextStates(
        currentMemoryState: state.memoryState,
        daysElapsed: daysElapsed,
        desiredRetention: deck.effectiveDesiredRetention(config.inner),
        params: config.fsrsParams,
      );
      context = context.withFsrsNextStates(
        FsrsReviewNextStates(
          again: FsrsReviewNextState(
            interval: calculated.again.interval,
            memoryState: calculated.again.memoryState,
          ),
          hard: FsrsReviewNextState(
            interval: calculated.hard.interval,
            memoryState: calculated.hard.memoryState,
          ),
          good: FsrsReviewNextState(
            interval: calculated.good.interval,
            memoryState: calculated.good.memoryState,
          ),
          easy: FsrsReviewNextState(
            interval: calculated.easy.interval,
            memoryState: calculated.easy.memoryState,
          ),
        ),
      );
    }
    if (loadBalancerEnabled) {
      final loadBalancerContext = await _loadBalancerContextForTiming(
        timing,
        additionalConfigs: storedConfig == null
            ? {deckConfigId: config}
            : const {},
      );
      final noteId = config.inner.buryReviews ? card.noteId : null;
      context = context.withLoadBalancedIntervalResolver(
        loadBalancerContext.reviewIntervalResolver(
          deckConfigId: deckConfigId,
          noteId: noteId,
          fuzzSeed: fuzzSeed,
        ),
      );
    }
    return state.nextStates(context);
  }

  /// Calculates answer-button states for a caller-resolved review [state].
  ///
  /// [state] and [baseContext] must be derived from the same host snapshot.
  /// This method does not derive current card state or FSRS inputs. When load
  /// balancing is enabled, it composes the card-specific resolver once using
  /// [cardId], [fuzzSeed], and [now]; when disabled, it uses [baseContext]
  /// without collection reads. It returns [ReviewCardState.nextStates]
  /// unchanged, which may calculate FSRS answer outcomes from [baseContext],
  /// and does not persist or mutate card, revlog, or cache state.
  Future<ReviewCardSchedulingStates>
  reviewCardSchedulingStatesWithCardLoadBalancerForNow({
    required ReviewCardState state,
    required ReviewSchedulingContext baseContext,
    required CardId cardId,
    required bool loadBalancerEnabled,
    required BigInt? fuzzSeed,
    DateTime? now,
  }) async {
    final context = loadBalancerEnabled
        ? await reviewSchedulingContextWithCardLoadBalancerForNow(
            baseContext: baseContext,
            cardId: cardId,
            loadBalancerEnabled: true,
            fuzzSeed: fuzzSeed,
            now: now,
          )
        : baseContext;
    return state.nextStates(context);
  }

  /// Selects an interval using the collection cache and timing for [now].
  ///
  /// This reads the current collection context once and delegates the pure
  /// decision to [findLoadBalancedInterval]. It does not query or mutate cards
  /// beyond the history read used to build that context, and does not change
  /// cache or collection state.
  Future<int?> findLoadBalancedIntervalForNow({
    required DeckConfigId deckConfigId,
    required NoteId? noteId,
    required double interval,
    required int minimum,
    required int maximum,
    required BigInt? fuzzSeed,
    DateTime? now,
  }) async {
    final context = await loadBalancerContextForNow(now: now);
    return findLoadBalancedInterval(
      daysByPreset: context.cache.daysByPreset,
      easyDaysByPreset: context.cache.easyDaysByPreset,
      nextDayAt: context.nextDayAt,
      deckConfigId: deckConfigId,
      noteId: noteId,
      interval: interval,
      minimum: minimum,
      maximum: maximum,
      fuzzSeed: fuzzSeed,
    );
  }

  String _dueCardReviewOrderSql({
    required ReviewCardOrder reviewOrder,
    required bool fsrsEnabled,
    required int daysElapsed,
    required Int64 now,
    required Int64 nextDayAt,
  }) {
    final primaryOrder = switch (reviewOrder) {
      ReviewCardOrder.day => 'c.due',
      ReviewCardOrder.dayThenDeck =>
        'c.due, (SELECT deck_order FROM active_decks ad WHERE ad.id = c.did)',
      ReviewCardOrder.deckThenDay =>
        '(SELECT deck_order FROM active_decks ad WHERE ad.id = c.did), c.due',
      ReviewCardOrder.intervalsAscending => 'c.ivl ASC',
      ReviewCardOrder.intervalsDescending => 'c.ivl DESC',
      ReviewCardOrder.easeAscending =>
        fsrsEnabled
            ? "extract_fsrs_variable(c.data, 'd') DESC"
            : 'c.factor ASC',
      ReviewCardOrder.easeDescending =>
        fsrsEnabled
            ? "extract_fsrs_variable(c.data, 'd') ASC"
            : 'c.factor DESC',
      ReviewCardOrder.retrievabilityAscending =>
        'extract_fsrs_retrievability(c.data, '
            'case when c.odue != 0 then c.odue else c.due end, c.ivl, '
            '$daysElapsed, ${nextDayAt.toString()}, ${now.toString()}) ASC',
      ReviewCardOrder.retrievabilityDescending =>
        'extract_fsrs_retrievability(c.data, '
            'case when c.odue != 0 then c.odue else c.due end, c.ivl, '
            '$daysElapsed, ${nextDayAt.toString()}, ${now.toString()}) DESC',
      ReviewCardOrder.random => '',
      ReviewCardOrder.added => 'c.nid ASC, c.ord ASC',
      ReviewCardOrder.reverseAdded => 'c.nid DESC, c.ord ASC',
      ReviewCardOrder.relativeOverdueness when fsrsEnabled =>
        'extract_fsrs_relative_retrievability(c.data, '
            'case when c.odue != 0 then c.odue else c.due end, c.ivl, '
            '$daysElapsed, ${nextDayAt.toString()}, ${now.toString()}) ASC',
      ReviewCardOrder.relativeOverdueness =>
        '-(1 + cast($daysElapsed-c.due+0.001 as real)/c.ivl) ASC',
    };
    return primaryOrder.isEmpty
        ? 'fnvhash(c.id, c.mod)'
        : '$primaryOrder, fnvhash(c.id, c.mod)';
  }

  /// Returns all stored cards for [noteId], in SQLite's natural query order.
  Future<List<Card>> allCardsOfNote(NoteId noteId) async => _database
      .select(
        'SELECT id, nid, did, ord, cast(mod AS integer), usn, type, queue, '
        'due, cast(ivl AS integer), factor, reps, lapses, left, odue, odid, '
        'flags, data FROM cards WHERE nid = ?',
        [_toSqlInt64(noteId)],
      )
      .map(_cardFromRow)
      .toList(growable: false);

  /// Returns due learning and preview-repeat cards in the supplied active
  /// decks, preserving SQLite's natural query order.
  Future<List<IntradayLearningCandidate>> intradayLearningCandidates({
    required Iterable<Int64> activeDeckIds,
    required Int64 learnCutoffSecs,
  }) async {
    final deckIds = activeDeckIds.toList(growable: false);
    if (deckIds.isEmpty) return const [];

    // Deck IDs are typed integers, so their decimal literals are safe here and
    // avoid SQLite's bind-parameter limit for large active-deck sets.
    final deckIdList = deckIds.map((id) => id.toString()).join(', ');
    final rows = _database.select(
      'SELECT id, nid, due, cast(mod AS integer) AS mtime_secs, did, odid, reps '
      'FROM cards WHERE did IN ($deckIdList) '
      'AND queue IN (1, 4) AND due <= ?',
      [_toSqlInt64(learnCutoffSecs)],
    );
    return rows
        .map(
          (row) => IntradayLearningCandidate(
            id: _readInt64(row['id']),
            noteId: _readInt64(row['nid']),
            due: _optionalInt32(row['due']) ?? 0,
            mtimeSecs: _readInt64(row['mtime_secs']),
            currentDeckId: _readInt64(row['did']),
            originalDeckId: _readInt64(row['odid']),
            reps: _requiredUnsigned(row['reps'], 32, 'reps'),
          ),
        )
        .toList(growable: false);
  }

  /// Returns new-card candidates from exactly [deckId], in Core's requested
  /// gather order. Random modes require a stable unsigned 32-bit [salt].
  /// Deck selection, candidate limits, and later queue sorting belong to the
  /// scheduler caller.
  Future<List<NewCardCandidate>> newCardCandidates({
    required Int64 deckId,
    required NewCardCandidateSorting sorting,
    int? salt,
  }) async {
    final orderBy = switch (sorting) {
      NewCardCandidateSorting.lowestPosition => 'due ASC, ord ASC',
      NewCardCandidateSorting.highestPosition => 'due DESC, ord ASC',
      NewCardCandidateSorting.randomNotes => 'fnvhash(nid, ?), ord ASC',
      NewCardCandidateSorting.randomCards => 'fnvhash(id, ?)',
    };
    final random =
        sorting == NewCardCandidateSorting.randomNotes ||
        sorting == NewCardCandidateSorting.randomCards;
    if (random && salt == null) {
      throw ArgumentError.value(salt, 'salt', 'required for random sorting');
    }
    if (!random && salt != null) {
      throw ArgumentError.value(salt, 'salt', 'only valid for random sorting');
    }
    if (salt != null && (salt < 0 || salt > 0xffffffff)) {
      throw RangeError.range(salt, 0, 0xffffffff, 'salt');
    }

    final arguments = <Object?>[_toSqlInt64(deckId)];
    if (salt != null) arguments.add(BigInt.from(salt));
    final rows = _database.select(
      'SELECT id, nid, ord, cast(mod AS integer), did, odid '
      'FROM cards WHERE did = ? AND queue = 0 ORDER BY $orderBy',
      arguments,
    );
    return rows
        .map(
          (row) => NewCardCandidate(
            id: _readInt64(row.columnAt(0)),
            noteId: _readInt64(row.columnAt(1)),
            templateOrdinal: _requiredUnsigned(row.columnAt(2), 32, 'ord'),
            mtimeSecs: _readInt64(row.columnAt(3)),
            currentDeckId: _readInt64(row.columnAt(4)),
            originalDeckId: _readInt64(row.columnAt(5)),
          ),
        )
        .toList(growable: false);
  }

  /// Returns new-card candidates from exactly the supplied active deck IDs,
  /// in Core's requested gather order. Random modes require a stable unsigned
  /// 32-bit [salt]. Deck selection, candidate limits, and later queue sorting
  /// belong to the scheduler caller.
  Future<List<NewCardCandidate>> activeNewCardCandidates({
    required Iterable<Int64> activeDeckIds,
    required NewCardCandidateSorting sorting,
    int? salt,
  }) async {
    final orderBy = switch (sorting) {
      NewCardCandidateSorting.lowestPosition => 'due ASC, ord ASC',
      NewCardCandidateSorting.highestPosition => 'due DESC, ord ASC',
      NewCardCandidateSorting.randomNotes => 'fnvhash(nid, ?), ord ASC',
      NewCardCandidateSorting.randomCards => 'fnvhash(id, ?)',
    };
    final random =
        sorting == NewCardCandidateSorting.randomNotes ||
        sorting == NewCardCandidateSorting.randomCards;
    if (random && salt == null) {
      throw ArgumentError.value(salt, 'salt', 'required for random sorting');
    }
    if (!random && salt != null) {
      throw ArgumentError.value(salt, 'salt', 'only valid for random sorting');
    }
    if (salt != null && (salt < 0 || salt > 0xffffffff)) {
      throw RangeError.range(salt, 0, 0xffffffff, 'salt');
    }

    final deckIds = activeDeckIds.toSet().toList(growable: false);
    if (deckIds.isEmpty) return const [];

    // Int64 values have an exact, safe decimal representation in SQL. This
    // avoids SQLite's bind-variable limit while keeping deck IDs typed.
    final deckIdList = deckIds.map((id) => id.toString()).join(', ');
    final arguments = <Object?>[];
    if (salt != null) arguments.add(BigInt.from(salt));
    final rows = _database.select(
      'SELECT id, nid, ord, cast(mod AS integer), did, odid '
      'FROM cards WHERE did IN ($deckIdList) AND queue = 0 '
      'ORDER BY $orderBy',
      arguments,
    );
    return rows
        .map(
          (row) => NewCardCandidate(
            id: _readInt64(row.columnAt(0)),
            noteId: _readInt64(row.columnAt(1)),
            templateOrdinal: _requiredUnsigned(row.columnAt(2), 32, 'ord'),
            mtimeSecs: _readInt64(row.columnAt(3)),
            currentDeckId: _readInt64(row.columnAt(4)),
            originalDeckId: _readInt64(row.columnAt(5)),
          ),
        )
        .toList(growable: false);
  }

  /// Loads cards grouped by requested note IDs using bounded SQLite queries.
  /// Notes without cards are present with an empty list.
  Future<Map<NoteId, List<Card>>> cardsOfNotes(Iterable<NoteId> noteIds) async {
    final requestedIds = noteIds.toSet().toList(growable: false);
    if (requestedIds.isEmpty) return const {};
    final grouped = <NoteId, List<Card>>{
      for (final noteId in requestedIds) noteId: <Card>[],
    };
    for (var start = 0; start < requestedIds.length; start += 500) {
      final chunk = requestedIds.skip(start).take(500).toList(growable: false);
      final placeholders = List.filled(chunk.length, '?').join(', ');
      final rows = _database.select(
        'SELECT id, nid, did, ord, cast(mod AS integer), usn, type, queue, '
        'due, cast(ivl AS integer), factor, reps, lapses, left, odue, odid, '
        'flags, data FROM cards WHERE nid IN ($placeholders)',
        chunk.map(_toSqlInt64).toList(growable: false),
      );
      for (final row in rows) {
        final card = _cardFromRow(row);
        grouped[card.noteId]!.add(card);
      }
    }
    return Map.unmodifiable({
      for (final entry in grouped.entries)
        entry.key: List<Card>.unmodifiable(entry.value),
    });
  }

  /// Returns card IDs ordered by their template ordinal for [noteId].
  Future<List<CardId>> allCardIdsOfNoteInTemplateOrder(NoteId noteId) async =>
      _database
          .select('SELECT id FROM cards WHERE nid = ? ORDER BY ord', [
            _toSqlInt64(noteId),
          ])
          .map((row) => _readInt64(row.columnAt(0)))
          .toList(growable: false);

  /// Returns a stored note, or null when no note has [noteId].
  Future<Note?> getNote(NoteId noteId) async {
    final rows = _database.select(
      'SELECT id, guid, mid, mod, usn, tags, '
      "CASE WHEN typeof(flds)='text' THEN 'x'||flds ELSE flds END AS flds, "
      "'x'||cast(sfld AS text) AS sfld, csum "
      'FROM notes WHERE id = ?',
      [_toSqlInt64(noteId)],
    );
    return rows.isEmpty ? null : _noteFromRow(rows.first);
  }

  /// Returns stored notes in the requested ID order, omitting missing IDs.
  ///
  /// IDs are chunked to stay below conservative SQLite bind-parameter limits.
  Future<List<Note>> getNotesByIds(Iterable<NoteId> ids) async {
    final orderedIds = ids.toList(growable: false);
    if (orderedIds.isEmpty) return const [];
    final notesById = <String, Note>{};
    for (var start = 0; start < orderedIds.length; start += 500) {
      final chunk = orderedIds.skip(start).take(500).toList(growable: false);
      final placeholders = List.filled(chunk.length, '?').join(', ');
      final rows = _database.select(
        'SELECT id, guid, mid, mod, usn, tags, '
        "CASE WHEN typeof(flds)='text' THEN 'x'||flds ELSE flds END AS flds, "
        "'x'||cast(sfld AS text) AS sfld, csum "
        'FROM notes WHERE id IN ($placeholders)',
        chunk.map(_toSqlInt64).toList(growable: false),
      );
      for (final row in rows) {
        final note = _noteFromRow(row);
        notesById[note.id.toString()] = note;
      }
    }
    return [
      for (final id in orderedIds)
        if (notesById[id.toString()] case final note?) note,
    ];
  }

  /// Returns first fields for notes whose notetype and Core checksum match.
  ///
  /// This is the storage half of `Note.fieldsCheck()` duplicate detection;
  /// field normalization and exact text comparison remain in the model layer.
  List<NoteChecksumMatch> getNoteFieldsByChecksum(
    Int64 notetypeId,
    int checksum,
  ) => _database
      .select(
        'SELECT id, guid, mid, mod, usn, tags, '
        "CASE WHEN typeof(flds)='text' THEN 'x'||flds ELSE flds END AS flds, "
        "'x'||cast(sfld AS text) AS sfld, csum "
        'FROM notes WHERE mid = ? AND csum = ?',
        [_toSqlInt64(notetypeId), checksum.toUnsigned(32)],
      )
      .map((row) {
        final note = _noteFromRow(row);
        return NoteChecksumMatch(
          noteId: note.id,
          firstField: note.fields.first,
        );
      })
      .toList(growable: false);

  /// Loads stored note types for [ids], including their fields and templates.
  /// Each table is read in bounded batches, independent of the number of rows.
  Future<List<Notetype>> getNotetypesByIds(Iterable<NotetypeId> ids) async {
    final orderedIds = ids.toList(growable: false);
    if (orderedIds.isEmpty) return const [];
    final uniqueIds = orderedIds.toSet().toList(growable: false);
    final values = <String, Notetype>{};
    for (var start = 0; start < uniqueIds.length; start += 500) {
      final chunk = uniqueIds.skip(start).take(500).toList(growable: false);
      final placeholders = List.filled(chunk.length, '?').join(', ');
      final rows = _database.select(
        'SELECT id, name, mtime_secs, usn, config FROM notetypes '
        'WHERE id IN ($placeholders)',
        chunk.map((id) => _toSqlInt64(id.value)).toList(growable: false),
      );
      for (final row in rows) {
        final id = _readInt64(row.columnAt(0));
        final config = protoNotetype.Notetype_Config.fromBuffer(
          row.columnAt(4) as List<int>,
        );
        values[id.toString()] = Notetype(
          id: NotetypeId(id),
          name: row.columnAt(1) as String,
          mtimeSecs: _readInt64(row.columnAt(2)),
          usn: row.columnAt(3) as int,
          config: config,
        );
      }
    }
    if (values.isEmpty) return const [];
    final foundIds = values.values.map((value) => value.id).toList();
    for (var start = 0; start < foundIds.length; start += 500) {
      final chunk = foundIds.skip(start).take(500).toList(growable: false);
      final placeholders = List.filled(chunk.length, '?').join(', ');
      final args = chunk.map((id) => _toSqlInt64(id.value)).toList();
      final fieldRows = _database.select(
        'SELECT ntid, ord, name, config FROM fields '
        'WHERE ntid IN ($placeholders) ORDER BY ntid, ord',
        args,
      );
      for (final row in fieldRows) {
        final notetype = values[_readInt64(row.columnAt(0)).toString()]!;
        notetype.fields.add(
          NoteField(
            ord: row.columnAt(1) as int,
            name: row.columnAt(2) as String,
            config: protoNotetype.Notetype_Field_Config.fromBuffer(
              row.columnAt(3) as List<int>,
            ),
          ),
        );
      }
      final templateRows = _database.select(
        'SELECT ntid, ord, name, mtime_secs, usn, config FROM templates '
        'WHERE ntid IN ($placeholders) ORDER BY ntid, ord',
        args,
      );
      for (final row in templateRows) {
        final notetype = values[_readInt64(row.columnAt(0)).toString()]!;
        notetype.templates.add(
          CardTemplate(
            ord: row.columnAt(1) as int,
            name: row.columnAt(2) as String,
            mtimeSecs: _readInt64(row.columnAt(3)),
            usn: row.columnAt(4) as int,
            config: protoNotetype.Notetype_Template_Config.fromBuffer(
              row.columnAt(5) as List<int>,
            ),
          ),
        );
      }
    }
    return [
      for (final id in orderedIds)
        if (values[id.toString()] case final notetype?) notetype,
    ];
  }

  /// Persists only CSS and existing template Q/A formats for [edited].
  ///
  /// Structural changes are intentionally rejected: reconciling cards after
  /// adding, removing, or reordering templates is a Core operation. The
  /// transaction captures SQLite row changes for undo/redo and confirms the
  /// stored values after the commit is flushed.
  Future<bool> updateNotetypeTemplateFormats({
    required Notetype expected,
    required Notetype edited,
    SqliteTemplateSaveAdmission? admission,
    SqliteFieldStructureSource? fieldStructure,
    void Function()? verifyFieldOwner,
  }) async {
    if ((fieldStructure == null) != (verifyFieldOwner == null) ||
        (fieldStructure != null &&
            (fieldStructure.id != expected.id.value ||
                admission != null ||
                !expected.isCloze ||
                expected.isImageOcclusion))) {
      throw StateError('Invalid template field source.');
    }
    void verifyFieldLocked() {
      if (fieldStructure == null) return;
      _verifyFieldCallback(verifyFieldOwner!);
      _verifyFieldStructureLocked(fieldStructure);
    }

    admission?._checkSource(this, expected);
    late Notetype current;
    void validateAgainstCurrent(Notetype candidate) {
      if (candidate.id.value != edited.id.value ||
          candidate.fields.length != edited.fields.length ||
          candidate.templates.length != edited.templates.length ||
          candidate.name != edited.name ||
          candidate.mtimeSecs != edited.mtimeSecs ||
          candidate.usn != edited.usn) {
        throw StateError(
          'Only existing template formats and CSS can be edited.',
        );
      }
      for (var index = 0; index < candidate.fields.length; index++) {
        final before = candidate.fields[index];
        final after = edited.fields[index];
        if (before.ord != after.ord ||
            before.name != after.name ||
            !_sameBytes(
              before.config.writeToBuffer(),
              after.config.writeToBuffer(),
            )) {
          throw StateError('Note type fields cannot be changed here.');
        }
      }
      for (var index = 0; index < candidate.templates.length; index++) {
        final before = candidate.templates[index];
        final after = edited.templates[index];
        final id = after.config.targetDeckId;
        if (id != before.config.targetDeckId &&
            id != Int64.ZERO &&
            _deckStorage.getDeck(id)?.configId == null)
          throw StateError('Invalid template deck');
        final beforeConfig = before.config.deepCopy()
          ..clearQFormat()
          ..clearAFormat()
          ..clearQFormatBrowser()
          ..clearAFormatBrowser()
          ..clearTargetDeckId();
        final afterConfig = after.config.deepCopy()
          ..clearQFormat()
          ..clearAFormat()
          ..clearQFormatBrowser()
          ..clearAFormatBrowser()
          ..clearTargetDeckId();
        if (before.ord != after.ord ||
            before.name != after.name ||
            !_sameBytes(
              beforeConfig.writeToBuffer(),
              afterConfig.writeToBuffer(),
            )) {
          throw StateError('Template structure cannot be changed here.');
        }
      }
    }

    Future<Notetype> loadCurrent() async {
      final loaded = await getNotetypesByIds([edited.id]);
      if (loaded.isEmpty) throw StateError('Note type ${edited.id} not found.');
      return loaded.single;
    }

    if (admission == null) {
      if (fieldStructure == null) {
        current = await loadCurrent();
      } else {
        final fieldOwner =
            verifyFieldOwner ??
            (throw StateError('The template field owner is missing.'));
        final observed = await captureTemplateEditorSource(
          expected.id.value,
          verifyOwner: () {
            if (_database.autocommit) {
              fieldOwner();
            } else {
              _verifyFieldCallback(fieldOwner);
            }
          },
        );
        if (!observed.fieldStructure.sameSourceAs(fieldStructure)) {
          throw StateError('The note type fields changed; reopen the editor.');
        }
        fieldOwner();
        if (!fieldStructure.isCurrent) {
          throw StateError('The note type fields changed; reopen the editor.');
        }
        current = observed.notetype;
      }
    } else {
      final observed = await captureTemplateEditorSource(
        expected.id.value,
        verifyOwner: admission.verifyOwner,
      );
      admission._checkSource(this, expected);
      if (!observed._raw.sameAs(admission.source._raw) ||
          !_sameBytes(observed._wire, admission.source._wire)) {
        throw StateError('The note type changed; reload before saving.');
      }
      current = observed.notetype;
    }
    if (!_sameBytes(
      current.toProto().writeToBuffer(),
      expected.toProto().writeToBuffer(),
    )) {
      throw StateError(
        'The note type changed before template formats were saved.',
      );
    }
    validateAgainstCurrent(current);
    final css = edited.config.css;
    final templateFormats = [
      for (final t in edited.templates) t.config.deepCopy(),
    ];
    final changed =
        current.config.css != css ||
        current.templates.indexed.any(
          (e) => e.$2.config != templateFormats[e.$1],
        );
    if (!changed) return false;
    final nowMillis =
        _nowMillis?.call() ?? DateTime.now().millisecondsSinceEpoch;
    final nowSecs = nowMillis ~/ 1000;

    late final bool committed;
    try {
      committed = await runUndoableCollectionOperation(
        label: 'Update card templates',
        operation: CollectionUndoOperation.custom,
        advanceCounterOnCommitOnly: admission != null || fieldStructure != null,
        verifyBeforeCommit: admission == null
            ? null
            : () => admission._verifyBeforeCommit(this),
        verifyScopedTemplateBeforeCapture: fieldStructure == null
            ? null
            : verifyFieldLocked,
        prepare: () async {
          verifyFieldLocked();
          admission?._verifyBeforeWrite(this, expected);
          current = await loadCurrent();
          verifyFieldLocked();
          admission?._verifyBeforeWrite(this, expected);
          if (!_sameBytes(
            current.toProto().writeToBuffer(),
            expected.toProto().writeToBuffer(),
          )) {
            throw StateError(
              'The note type changed before template formats were saved.',
            );
          }
          validateAgainstCurrent(current);
          return true;
        },
        apply: () async {
          verifyFieldLocked();
          admission?._beginWrite(this, expected);
          final config = current.config.deepCopy()..css = css;
          config.reqs
            ..clear()
            ..addAll(_stockTemplateRequirements(edited));
          _database.execute(
            'UPDATE notetypes SET mtime_secs = ?, usn = -1, config = ? WHERE id = ?',
            [
              nowSecs,
              Uint8List.fromList(config.writeToBuffer()),
              _toSqlInt64(edited.id.value),
            ],
          );
          if (_database.select('SELECT changes()').single.columnAt(0) != 1) {
            throw StateError('Note type ${edited.id} could not be updated.');
          }
          _database.execute('UPDATE col SET mod = ?', [nowMillis]);
          for (var index = 0; index < current.templates.length; index++) {
            final template = current.templates[index];
            final templateConfig = templateFormats[index];
            _database.execute(
              'UPDATE templates SET mtime_secs = ?, usn = -1, config = ? '
              'WHERE ntid = ? AND ord = ? AND name = ?',
              [
                nowSecs,
                Uint8List.fromList(templateConfig.writeToBuffer()),
                _toSqlInt64(edited.id.value),
                template.ord ?? index,
                template.name,
              ],
            );
            if (_database.select('SELECT changes()').single.columnAt(0) != 1) {
              throw StateError(
                'Template ${template.ord ?? index} could not be updated.',
              );
            }
          }
          if (!current.isCloze &&
              current.templates.indexed.any(
                (e) => e.$2.config.qFormat != templateFormats[e.$1].qFormat,
              )) {
            for (final row in _database.select(
              'SELECT id FROM notes WHERE mid=?',
              [_toSqlInt64(current.id.value)],
            )) {
              final note = (await getNote(_readInt64(row['id'])))!;
              admission?.verifyOwner();
              await _mapEditorCards(
                note,
                edited,
                null,
                nowMillis,
                generateOnly: true,
              );
              admission?.verifyOwner();
            }
          }
          if (admission != null) {
            await admission._captureAfterWrite(
              this,
              Notetype(
                id: current.id,
                name: current.name,
                mtimeSecs: Int64(nowSecs),
                usn: -1,
                config: config,
                fields: current.fields,
                templates: [
                  for (final (index, t) in current.templates.indexed)
                    CardTemplate(
                      ord: t.ord ?? index,
                      name: t.name,
                      mtimeSecs: Int64(nowSecs),
                      usn: -1,
                      config: templateFormats[index],
                    ),
                ],
              ),
            );
          }
        },
      );
    } on Object {
      if (admission != null && !_database.autocommit) {
        admission.onMutationAttempted();
      }
      rethrow;
    }
    if (!committed) return false;

    final saved = await loadCurrent();
    if (saved.config.css != css ||
        List.generate(
          saved.templates.length,
          (index) =>
              saved.templates[index].config.qFormat !=
                  templateFormats[index].qFormat ||
              saved.templates[index].config.aFormat !=
                  templateFormats[index].aFormat,
        ).any((value) => value)) {
      throw StateError('Saved template formats did not match the editor.');
    }
    return true;
  }

  bool _sameBytes(List<int> left, List<int> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  /// Returns the IDs of every stored note type, including types without notes.
  Future<Set<NotetypeId>> getAllNotetypeIds() async => _database
      .select('SELECT id FROM notetypes')
      .map((row) => NotetypeId(_readInt64(row.columnAt(0))))
      .toSet();

  /// Returns a stored note without loading its fields.
  Future<Note?> getNoteWithoutFields(NoteId noteId) async {
    final rows = _database.select(
      "SELECT id, guid, mid, mod, usn, tags, 'x' AS flds, 'x'||cast(sfld AS text) AS sfld, csum "
      'FROM notes WHERE id = ?',
      [_toSqlInt64(noteId)],
    );
    return rows.isEmpty ? null : _noteFromRow(rows.first);
  }

  /// Returns the set of IDs for all stored notes.
  Future<Set<NoteId>> getAllNoteIds() async => _database
      .select('SELECT id FROM notes')
      .map((row) => _readInt64(row.columnAt(0)))
      .toSet();

  @override
  Future<void> beginExclusive() async {
    if (_portableSnapshotStarting) {
      throw StateError(
        'cannot begin a transaction during a collection snapshot',
      );
    }
    _executeCached('begin exclusive');
  }

  @override
  Future<void> executeBatch(String sql) async {
    // This escape hatch can mutate any collection table, so it invalidates
    // note-update history even when the caller's batch later fails.
    await _withExternalCollectionMutation(() {
      discardExistingNoteUpdateUndoHistory();
      // The unrestricted SQL escape hatch may replace any note identity.
      // Ordinary review and specific writes never use this broad fallback.
      _ordinaryNoteIdentities.clear();
      _fieldStructureIdentities.clear();
      _database.execute(sql);
    });
    if (_database.autocommit) await _flush();
  }

  /// Writes the source schema-11 collection metadata for a newly-created file.
  Future<void> initializeMetadata({
    required bool serverMode,
    required DateTime now,
    required int Function(DateTime timestamp) localMinutesWest,
  }) async {
    final creation = _v1CreationDate(now, localMinutesWest(now));
    final creationDate = DateTime.fromMillisecondsSinceEpoch(
      creation * 1000,
      isUtc: true,
    ).toLocal();
    final creationOffset = serverMode ? null : localMinutesWest(creationDate);
    final config = <String, Object?>{
      'activeDecks': [1],
      'curDeck': 1,
      'newSpread': 0,
      'collapseTime': 1200,
      'timeLim': 0,
      'estTimes': true,
      'dueCounts': true,
      'curModel': null,
      'nextPos': 1,
      'sortType': 'noteFld',
      'sortBackwards': false,
      'addToCur': true,
      'dayLearnFirst': false,
      'schedVer': 2,
      'creationOffset': creationOffset,
      'sched2021': true,
    };
    _database.execute('UPDATE col SET crt = ?, scm = ?, ver = ?, conf = ?', [
      creation,
      now.millisecondsSinceEpoch,
      collectionSchemaStartingVersion,
      jsonEncode(config),
    ]);
    await _flushIfAutocommit();
  }

  /// Adds the pinned Core default deck configuration with its localized name.
  Future<void> addInitialDeckConfig(String name) async {
    final config = DeckConfig(
      id: Int64.ONE,
      name: name,
      inner: DeckConfig.defaults().inner,
    );
    _deckConfigStorage.addOrUpdateDeckConfigWithExistingId(config);
    await _flushIfAutocommit();
  }

  /// Adds the pinned Core default deck with its localized name.
  Future<void> addInitialDeck(String name) async {
    final deck = Deck(
      id: Int64.ONE,
      name: name,
      common: protoDeck.Deck_Common(
        studyCollapsed: true,
        browserCollapsed: true,
      ),
      kind: NormalDeckKind(protoDeck.Deck_Normal(configId: Int64.ONE)),
    );
    _deckStorage.addOrUpdateDeckWithExistingId(deck);
    await _flushIfAutocommit();
  }

  /// Persists Core's stock notetypes and sets the first as the current one.
  Future<void> addInitialStockNoteTypes({
    required StockNotetypeNames names,
    required BigInt Function() randomU64,
    required DateTime now,
  }) async {
    final notetypes = [
      StockNotetypeFactory.basic(names: names, randomU64: randomU64),
      StockNotetypeFactory.basicAndReversed(names: names, randomU64: randomU64),
      StockNotetypeFactory.basicOptionalReversed(
        names: names,
        randomU64: randomU64,
      ),
      StockNotetypeFactory.basicTyping(names: names, randomU64: randomU64),
      StockNotetypeFactory.cloze(names: names, randomU64: randomU64),
      StockNotetypeFactory.imageOcclusion(names: names, randomU64: randomU64),
    ];
    var firstId = Int64.ZERO;
    for (final notetype in notetypes) {
      notetype.normalizeNames();
      notetype.fixFieldNames();
      notetype.fixTemplateNames();
      notetype.ensureNamesUnique();
      notetype.config.reqs.addAll(_stockTemplateRequirements(notetype));
      final nowMillis = now.millisecondsSinceEpoch;
      final id = _readInt64(
        _database
            .select(
              'SELECT CASE WHEN ? IN (SELECT id FROM notetypes) THEN (SELECT max(id) + 1 FROM notetypes) ELSE ? END',
              [nowMillis, nowMillis],
            )
            .single
            .columnAt(0),
      );
      final config = notetype.config;
      _invalidateFieldStructureIdentity(id);
      _database.execute(
        'INSERT INTO notetypes (id, name, mtime_secs, usn, config) VALUES (?, ?, ?, ?, ?)',
        [
          _toSqlInt64(id),
          notetype.name,
          0,
          0,
          Uint8List.fromList(config.writeToBuffer()),
        ],
      );
      for (var index = 0; index < notetype.fields.length; index++) {
        final field = notetype.fields[index];
        _database.execute(
          'INSERT INTO fields (ntid, ord, name, config) VALUES (?, ?, ?, ?)',
          [
            _toSqlInt64(id),
            index,
            field.name,
            Uint8List.fromList(field.config.writeToBuffer()),
          ],
        );
      }
      for (var index = 0; index < notetype.templates.length; index++) {
        final template = notetype.templates[index];
        _database.execute(
          'INSERT INTO templates (ntid, ord, name, mtime_secs, usn, config) VALUES (?, ?, ?, ?, ?, ?)',
          [
            _toSqlInt64(id),
            index,
            template.name,
            0,
            0,
            Uint8List.fromList(template.config.writeToBuffer()),
          ],
        );
      }
      if (firstId == Int64.ZERO) firstId = id;
    }
    _database.execute(
      'INSERT OR REPLACE INTO config (key, usn, mtime_secs, val) VALUES (?, ?, ?, ?)',
      [
        'curModel',
        0,
        now.millisecondsSinceEpoch ~/ 1000,
        Uint8List.fromList(utf8.encode(firstId.toString())),
      ],
    );
    await _flushIfAutocommit();
  }

  @override
  Future<void> commit() async {
    if (_collectionUndoOperationDone != null) {
      throw StateError('cannot commit during an undoable operation');
    }
    if (_database.autocommit) return;
    _executeCached('commit');
    await _flush();
  }

  @override
  Future<void> rollback() async {
    if (_collectionUndoOperationDone != null) {
      throw StateError('cannot roll back during an undoable operation');
    }
    if (_database.autocommit) return;
    _database.execute('rollback');
    await _flush();
  }

  /// Optionally downgrades the collection, flushes pending platform writes,
  /// and closes the connection once.
  ///
  /// [desiredVersion] supports 18 as a no-op and 11 as the catalogued schema
  /// downgrade followed by switching SQLite to delete journal mode. A schema
  /// 11 downgrade requires its host callbacks. Repeated calls are harmless.
  /// The collection file is never deleted.
  Future<void> close({
    int? desiredVersion,
    CollectionSchemaMigrationCallbacks? callbacks,
  }) async {
    if (_closed) return;
    _closing = true;
    await _portableSnapshotDone?.future;
    await _collectionUndoOperationDone?.future;
    await _searchQueue;
    Object? closeError;
    StackTrace? closeStack;
    var flushFailed = false;

    try {
      if (desiredVersion != null) {
        if (desiredVersion != 11 && desiredVersion != 18) {
          throw ArgumentError.value(
            desiredVersion,
            'desiredVersion',
            'must be 11 or 18',
          );
        }
        if (desiredVersion == 11) {
          if (callbacks == null) {
            throw ArgumentError.notNull('callbacks');
          }
          await runZoned(
            () => downgradeCollectionSchema(
              this,
              callbacks,
              toVersion: desiredVersion,
            ),
            zoneValues: {_closeMigrationMutationZoneKey: this},
          );
          final journalMode = _database
              .select('pragma journal_mode = delete')
              .first
              .columnAt(0);
          if (journalMode != 'delete') {
            throw StateError('unable to switch journal mode to delete');
          }
        }
      }
    } catch (error, stackTrace) {
      closeError = error;
      closeStack = stackTrace;
    }

    for (final statement in _statementCache.values.toList()) {
      try {
        statement.close();
      } catch (error, stackTrace) {
        closeError ??= error;
        closeStack ??= stackTrace;
      }
    }
    _statementCache.clear();
    if (!_connectionClosed) {
      try {
        _database.close();
        _connectionClosed = true;
      } catch (error, stackTrace) {
        closeError ??= error;
        closeStack ??= stackTrace;
      }
    }
    try {
      await _flush();
    } catch (error, stackTrace) {
      flushFailed = true;
      closeError ??= error;
      closeStack ??= stackTrace;
    }
    if (!_mediaStorageClosed) {
      try {
        final mediaStorage = _driver.mediaStorage;
        if (mediaStorage != null) await Future<void>.sync(mediaStorage.close);
        _mediaStorageClosed = true;
      } catch (error, stackTrace) {
        closeError ??= error;
        closeStack ??= stackTrace;
      }
    }
    final driver = _driver;
    if (driver.closeDriverOnStorageClose && !flushFailed && !_driverClosed) {
      try {
        await Future<void>.sync(() => driver.close?.call());
        _driverClosed = true;
      } catch (error, stackTrace) {
        closeError ??= error;
        closeStack ??= stackTrace;
      }
    }
    if (_connectionClosed &&
        !flushFailed &&
        _mediaStorageClosed &&
        (!driver.closeDriverOnStorageClose || _driverClosed)) {
      _closed = true;
    }
    if (closeError != null) {
      Error.throwWithStackTrace(closeError, closeStack!);
    }
  }

  /// Alias for [close] for callers using disposable-resource terminology.
  Future<void> dispose() => close();

  Future<void> _flush() async {
    await Future<void>.sync(() => _driver.flush?.call());
  }

  Future<void> _flushIfAutocommit({
    bool preserveNoteUpdateHistory = false,
  }) async {
    if (!preserveNoteUpdateHistory &&
        !identical(Zone.current[_collectionUndoOperationZoneKey], this)) {
      discardExistingNoteUpdateUndoHistory();
    }
    if (_database.autocommit) await _flush();
  }

  /// Flushes the WAL into the database and truncates it.
  ///
  /// Checkpointing requires an idle connection and surfaces SQLite's return
  /// code instead of treating a busy result as success.
  Future<void> checkpoint() async {
    if (!_database.autocommit) throw StateError('active transaction');
    final result = _database.select('pragma wal_checkpoint(truncate)');
    final returnCode = result.first.columnAt(0) as int;
    if (returnCode != 0) throw StateError('unable to checkpoint');
    await _flush();
  }

  /// Returns true when SQLite reports corruption or cannot run quick_check.
  Future<bool> quickCheckCorrupt() async {
    try {
      final result = _database.select('pragma quick_check');
      return result.first.columnAt(0) != 'ok';
    } catch (_) {
      return true;
    }
  }

  /// Runs Anki Core's database maintenance statements in source order.
  Future<void> optimize() async {
    await executeBatch('vacuum; reindex; analyze');
  }

  void _executeCached(String sql) {
    _prepareCached(sql).execute();
  }

  CommonPreparedStatement _prepareCached(String sql) {
    var statement = _statementCache[sql];
    if (statement == null) {
      statement = _database.prepare(sql, persistent: true);
      if (_statementCache.length >= _preparedStatementCacheCapacity) {
        final oldestSql = _statementCache.keys.first;
        _statementCache.remove(oldestSql)!.close();
      }
      _statementCache[sql] = statement;
    }
    return statement;
  }
}

ReviewSchedulingContext _answerContextWithFsrsNextStates(
  ReviewSchedulingContext context,
  FsrsReviewNextStates? states, {
  bool clearFsrs = false,
}) => ReviewSchedulingContext(
  hardMultiplier: context.hardMultiplier,
  easyMultiplier: context.easyMultiplier,
  intervalMultiplier: context.intervalMultiplier,
  maximumReviewInterval: context.maximumReviewInterval,
  leechThreshold: context.leechThreshold,
  lapseMultiplier: context.lapseMultiplier,
  minimumLapseInterval: context.minimumLapseInterval,
  fuzzFactor: context.fuzzFactor,
  loadBalancedIntervalResolver: context.loadBalancedIntervalResolver,
  fsrsNextStates: states,
  fsrsParams: clearFsrs ? null : context.fsrsParams,
  fsrsDesiredRetention: clearFsrs ? null : context.fsrsDesiredRetention,
  relearningAgainDelaySecs: context.relearningAgainDelaySecs,
  relearningRemainingSteps: context.relearningRemainingSteps,
  fsrsAllowShortTerm: clearFsrs ? false : context.fsrsAllowShortTerm,
  fsrsShortTermWithStepsEnabled: clearFsrs
      ? false
      : context.fsrsShortTermWithStepsEnabled,
  relearningStepsEmpty: context.relearningStepsEmpty,
  learningStepsMinutes: context.learningStepsMinutes,
  relearningStepsMinutes: context.relearningStepsMinutes,
  graduatingIntervalGood: context.graduatingIntervalGood,
  graduatingIntervalEasy: context.graduatingIntervalEasy,
);

ReviewSchedulingContext _answerContextWithRelearningAgainSettings(
  ReviewSchedulingContext context,
  DeckConfig config,
) {
  final steps = config.inner.relearnSteps;
  return ReviewSchedulingContext(
    hardMultiplier: context.hardMultiplier,
    easyMultiplier: context.easyMultiplier,
    intervalMultiplier: context.intervalMultiplier,
    maximumReviewInterval: context.maximumReviewInterval,
    leechThreshold: context.leechThreshold,
    lapseMultiplier: context.lapseMultiplier,
    minimumLapseInterval: context.minimumLapseInterval,
    fuzzFactor: context.fuzzFactor,
    loadBalancedIntervalResolver: context.loadBalancedIntervalResolver,
    fsrsNextStates: context.fsrsNextStates,
    fsrsParams: context.fsrsParams,
    fsrsDesiredRetention: context.fsrsDesiredRetention,
    relearningAgainDelaySecs: steps.isEmpty
        ? null
        : _learningStepMinutesToSecs(steps.first),
    relearningRemainingSteps: steps.length,
    fsrsAllowShortTerm: context.fsrsAllowShortTerm,
    fsrsShortTermWithStepsEnabled: context.fsrsShortTermWithStepsEnabled,
    relearningStepsEmpty: context.relearningStepsEmpty,
    learningStepsMinutes: context.learningStepsMinutes,
    relearningStepsMinutes: context.relearningStepsMinutes,
    graduatingIntervalGood: context.graduatingIntervalGood,
    graduatingIntervalEasy: context.graduatingIntervalEasy,
  );
}

int _learningStepMinutesToSecs(double minutes) {
  final seconds = Float32List(1)..[0] = minutes * 60.0;
  return seconds[0].toInt();
}

Int64 _ignoreRevlogsBefore(DeckConfig config) {
  final value = config.inner.ignoreRevlogsBeforeDate;
  if (value.isEmpty) return Int64.ZERO;

  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) throw FormatException('Error parsing date: $value');
  final year = int.parse(match[1]!);
  final month = int.parse(match[2]!);
  final day = int.parse(match[3]!);
  final utcMidnight = DateTime.utc(year, month, day);
  if (utcMidnight.year != year ||
      utcMidnight.month != month ||
      utcMidnight.day != day) {
    throw FormatException('Error parsing date: $value');
  }
  return Int64(utcMidnight.millisecondsSinceEpoch);
}

/// Opaque identity of one exact SQLite undo/redo journal head.
final class CollectionReplayGuard {
  const CollectionReplayGuard._(
    this._step,
    this._generation,
    this._counter,
    this._redo,
  );
  final _CollectionUndoStep _step;
  final int _generation;
  final int _counter;
  final bool _redo;
  int get generation => _generation;
  bool get redo => _redo;
}

/// A process-local capability for an exact, newly appended history entry.
final class CollectionUndoReceipt {
  const CollectionUndoReceipt._(this._step, this._generation);

  final _CollectionUndoStep _step;
  final int _generation;
}

final class _CollectionUndoStep {
  _CollectionUndoStep({
    required this.label,
    required this.counter,
    required this.actions,
    this.noteUpdate,
    this.isCustom = false,
  });

  final String label;
  int counter;
  final List<_CollectionUndoAction> actions;
  final _ExistingNoteUpdateUndoStep? noteUpdate;
  final bool isCustom;

  Iterable<CollectionUndoChange> get changes =>
      actions.expand((action) => action.changes);
}

final class _CollectionUndoAction {
  const _CollectionUndoAction({
    this.undo,
    this.redo,
    this.undoChangeset,
    this.redoChangeset,
    this.physicalBrowserGraves,
    this.ordinaryNoteChangesets,
    this.ordinaryNoteUpdate,
    this.fieldRename,
    this.changes = const [],
  });

  final Future<void> Function()? undo;
  final Future<void> Function()? redo;
  final Changeset? undoChangeset;
  final Changeset? redoChangeset;
  final List<CollectionUndoChange>? physicalBrowserGraves;
  final List<_OrdinaryNoteReplayChange>? ordinaryNoteChangesets;
  final _ExistingNoteUpdateUndoStep? ordinaryNoteUpdate;
  final _FieldRenameReplay? fieldRename;
  final List<CollectionUndoChange> changes;
}

final class _CollectionNoteStorageDatabase implements NoteStorageDatabase {
  const _CollectionNoteStorageDatabase(this.storage);

  final CollectionSqliteStorage storage;

  @override
  Int64 get lastInsertRowId {
    // CommonDatabase.lastInsertRowId is a Dart int. On JavaScript targets,
    // values above 2^53 can lose precision there, while SQLite result columns
    // preserve them as BigInt. Read the connection value through SQLite itself.
    final value = storage._database
        .select('SELECT last_insert_rowid()')
        .single
        .columnAt(0);
    return _readInt64(value);
  }

  @override
  NoteStorageStatement prepareCached(String sql) =>
      _CollectionNoteStorageStatement(storage, storage._prepareCached(sql));
}

final class _CollectionNoteStorageStatement implements NoteStorageStatement {
  const _CollectionNoteStorageStatement(this.storage, this.statement);

  final CollectionSqliteStorage storage;
  final CommonPreparedStatement statement;

  @override
  int execute(List<Object?> parameters) {
    storage._throwIfExternalCollectionUndoOperationIsActive();
    statement.execute([
      for (final parameter in parameters)
        if (parameter is Int64) _toSqlInt64(parameter) else parameter,
    ]);
    final updatedRows = storage._database.updatedRows;
    if (updatedRows > 0) storage.discardExistingNoteUpdateUndoHistory();
    return updatedRows;
  }
}

final class _DeckStorageDatabase
    implements
        DeckStorageDatabase,
        DeckConfigStorageDatabase,
        TagStorageDatabase,
        RevlogStorageDatabase {
  const _DeckStorageDatabase(this.storage, this.onWrite);

  final CollectionSqliteStorage storage;
  final void Function() onWrite;

  CommonDatabase get database => storage._database;

  @override
  Int64 get lastInsertRowId => Int64(database.lastInsertRowId);

  @override
  List<Map<String, Object?>> select(
    String sql, [
    List<Object?> parameters = const [],
  ]) {
    final rows = database.select(sql, _sqliteParameters(parameters));
    final names = rows.columnNames;
    return rows
        .map(
          (row) => {
            for (var index = 0; index < names.length; index++)
              names[index]: row.columnAt(index),
          },
        )
        .toList(growable: false);
  }

  @override
  int execute(String sql, [List<Object?> parameters = const []]) {
    storage._throwIfExternalCollectionUndoOperationIsActive();
    database.execute(sql, _sqliteParameters(parameters));
    final updatedRows = database.updatedRows;
    if (updatedRows > 0) onWrite();
    return updatedRows;
  }

  static List<Object?> _sqliteParameters(List<Object?> parameters) => parameters
      .map((value) => value is Int64 ? value.toString() : value)
      .toList(growable: false);
}

void _registerCoreFieldIndexFunction(CommonDatabase database) {
  database.createFunction(
    functionName: 'field_at_index',
    argumentCount: const AllowedArgumentCount(2),
    deterministic: true,
    directOnly: false,
    function: (arguments) {
      final fields = arguments[0];
      if (fields is! String) {
        throw ArgumentError.value(
          fields,
          'fields',
          'must be stored field text',
        );
      }
      final index = arguments[1];
      if (index is! int || index < 0 || index > 0xffff) {
        throw RangeError('field_at_index index must fit Core u16');
      }
      final values = fields.split('\x1f');
      return index < values.length ? values[index] : '';
    },
  );
}

Card _cardRestoredFromFilteredDeck(Card card) {
  final queue = card.queue.value < 0
      ? card.queue
      : switch (card.ctype) {
          CardType.newCard => CardQueue.newCard,
          CardType.review => CardQueue.review,
          CardType.learn || CardType.relearn =>
            card.originalDue > 1000000000
                ? CardQueue.learn
                : CardQueue.dayLearn,
        };
  return Card.fromProto(
    card.toProto()
      ..deckId = card.originalDeckId
      ..due = card.originalDue
      ..queue = queue.value
      ..originalDeckId = Int64.ZERO
      ..originalDue = 0,
  );
}

Card _cardFromRow(Row row) {
  final data = _cardData(row.columnAt(17));
  final rawType = _castToUnsigned8(row.columnAt(6));
  final rawQueue = _castToSigned8(row.columnAt(7));
  return Card(
    id: _readInt64(row.columnAt(0)),
    noteId: _readInt64(row.columnAt(1)),
    deckId: _readInt64(row.columnAt(2)),
    templateIdx: _requiredUnsigned(row.columnAt(3), 16, 'ord'),
    mtimeSecs: _readInt64(row.columnAt(4)),
    usn: _requiredSigned(row.columnAt(5), 32, 'usn'),
    ctype: CardType.fromRaw(rawType),
    queue: CardQueue.fromRaw(rawQueue),
    due: _optionalInt32(row.columnAt(8)) ?? 0,
    interval: _requiredUnsigned(row.columnAt(9), 32, 'ivl'),
    easeFactorRaw: _requiredUnsigned(row.columnAt(10), 16, 'factor'),
    reps: _requiredUnsigned(row.columnAt(11), 32, 'reps'),
    lapses: _requiredUnsigned(row.columnAt(12), 32, 'lapses'),
    remainingStepsRaw: _requiredUnsigned(row.columnAt(13), 32, 'left'),
    originalDue: _optionalInt32(row.columnAt(14)) ?? 0,
    originalDeckId: _readInt64(row.columnAt(15)),
    flags: _requiredUnsigned(row.columnAt(16), 8, 'flags'),
    originalPosition: data.originalPosition,
    memoryState: data.memoryState,
    desiredRetention: data.desiredRetention,
    decay: data.decay,
    lastReviewTimeSecs: data.lastReviewTimeSecs,
    customData: data.customData,
  );
}

String _cardDataJson(Card card) {
  final data = <String>[];
  void add(String key, Object? value) =>
      data.add('${jsonEncode(key)}:${jsonEncode(value)}');
  void addFloat(String key, double value, int decimalPlaces) => data.add(
    '${jsonEncode(key)}:${_roundCardDataFloat(value, decimalPlaces)}',
  );

  if (card.originalPosition != null) add('pos', card.originalPosition);
  final memoryState = card.memoryState;
  if (memoryState != null) {
    addFloat('s', memoryState.stability, 4);
    addFloat('d', memoryState.difficulty, 3);
  }
  if (card.desiredRetention != null) {
    addFloat('dr', card.desiredRetention!, 2);
  }
  if (card.decay != null) addFloat('decay', card.decay!, 3);
  if (card.lastReviewTimeSecs != null) {
    data.add('"lrt":${card.lastReviewTimeSecs}');
  }
  if (card.customData.isNotEmpty && card.customData != '{}') {
    add('cd', card.customData);
  }
  return '{${data.join(',')}}';
}

String _roundCardDataFloat(double value, int decimalPlaces) {
  if (!value.isFinite) return 'null';
  final factor = switch (decimalPlaces) {
    2 => 100.0,
    3 => 1000.0,
    4 => 10000.0,
    _ => throw ArgumentError.value(decimalPlaces, 'decimalPlaces'),
  };
  final float32 = Float32List(1);
  float32[0] = value * factor;
  if (!float32[0].isFinite) return 'null';
  final rounded = float32[0].roundToDouble();
  float32[0] = rounded / factor;
  final roundedFloat = float32[0];
  for (var precision = 1; precision <= 9; precision++) {
    var shortest = roundedFloat.toStringAsPrecision(precision);
    float32[0] = double.parse(shortest);
    if (float32[0] == roundedFloat) {
      if (!shortest.contains('.') && !shortest.contains('e')) {
        shortest = '$shortest.0';
      }
      return _normalizeCardDataExponent(shortest);
    }
  }
  return roundedFloat.toString();
}

String _normalizeCardDataExponent(String value) {
  final exponentMarker = value.indexOf('e');
  if (exponentMarker == -1) return value;
  final exponent = int.parse(value.substring(exponentMarker + 1));
  if (exponent < 0 || exponent >= 16) return value.replaceFirst('e+', 'e');

  final mantissa = value.substring(0, exponentMarker);
  final sign = mantissa.startsWith('-') ? '-' : '';
  final decimalIndex = mantissa.indexOf('.');
  final digits = mantissa.replaceAll(RegExp(r'[.-]'), '');
  final integerDigits =
      (decimalIndex == -1 ? mantissa.length : decimalIndex) -
      sign.length +
      exponent;
  if (integerDigits >= digits.length) {
    return '$sign$digits${List.filled(integerDigits - digits.length, '0').join()}.0';
  }
  return '$sign${digits.substring(0, integerDigits)}.${digits.substring(integerDigits)}';
}

// sqlite3's native TEXT decoder uses utf8.decode(), which consumes a
// leading UTF-8 BOM even when those bytes are ordinary field content.
// Every _noteFromRow query prefixes the two TEXT projections with one
// ASCII sentinel; strip exactly that sentinel, not any field characters.
// Do not coerce malformed flds BLOB/NULL values into text. sfld keeps
// the existing numeric-affinity cast at the SQL boundary.
String _readPrefixedNoteText(Object? raw, String column) {
  if (raw is! String || !raw.startsWith('x')) {
    throw FormatException('Invalid projected note text: $column');
  }
  return raw.substring(1);
}

Note _noteFromRow(Row row) => Note(
  id: _readInt64(row.columnAt(0)),
  guid: row.columnAt(1) as String,
  notetypeId: _readInt64(row.columnAt(2)),
  mtimeSecs: _readInt64(row.columnAt(3)),
  usn: _requiredSigned(row.columnAt(4), 32, 'usn'),
  tags: _splitTags(row.columnAt(5) as String),
  fields: _readPrefixedNoteText(row.columnAt(6), 'flds').split('\x1f'),
  sortField: _readPrefixedNoteText(row.columnAt(7), 'sfld'),
  checksum: _optionalUnsigned(row.columnAt(8), 32) ?? 0,
);

List<String> _splitTags(String tags) => tags
    .split(RegExp('[ \\u3000]'))
    .where((tag) => tag.isNotEmpty)
    .toList(growable: false);

// This projection deliberately does not change _cardData (and therefore
// the legacy ease graph). Core CardData's entire value defaults on invalid
// input; an uncertain local decode cannot establish a known sample count.
StatisticsMemoryCard _statisticsMemoryCard(Object? storageType, Object? hex) {
  const unavailable = (
    kind: StatisticsMemoryKind.unavailable,
    stability: null,
    difficulty: null,
  );
  const noMemory = (
    kind: StatisticsMemoryKind.noMemory,
    stability: null,
    difficulty: null,
  );
  if (storageType != 'text' || hex is! String || hex.length.isOdd) {
    return unavailable;
  }
  // The host's decoded TEXT can silently strip a UTF-8 BOM. Core reads the
  // actual column bytes. Preserve the old ease path, and independently
  // verify the exact new projection bytes before decoding any JSON.
  final bytes = Uint8List(hex.length ~/ 2);
  for (var i = 0; i < bytes.length; i++) {
    final byte = int.tryParse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    if (byte == null || byte < 0 || byte > 255) return unavailable;
    bytes[i] = byte;
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xef &&
      bytes[1] == 0xbb &&
      bytes[2] == 0xbf) {
    return unavailable;
  }
  if (bytes.isEmpty) return noMemory; // Core CardData::from_str defaults.
  try {
    final rawData = utf8.decode(bytes);
    final roundtrip = utf8.encode(rawData);
    if (roundtrip.length != bytes.length) return unavailable;
    for (var i = 0; i < bytes.length; i++) {
      if (roundtrip[i] != bytes[i]) return unavailable;
    }
    final decoded = parseLosslessCardData(rawData);
    // Core also accepts sequence storage; until the entire sequence contract
    // is verified here, do not present uncertain samples as no memory.
    if (decoded is! Map<String, Object?> ||
        (decoded.containsKey('cd') && decoded['cd'] is! String) ||
        !_validStatisticsJsonUnicode(decoded)) {
      return unavailable;
    }
    // The entire typed CardData struct must be decodable. Serde first
    // deserializes optional fields as JSON Values, so an unproven optional
    // field (even one not used by these graphs) cannot establish memory.
    const keys = {'pos', 's', 'd', 'dr', 'decay', 'lrt', 'cd'};
    if (decoded.keys.any((key) => !keys.contains(key))) return unavailable;
    final rawPosition = decoded['pos'];
    final position = losslessJsonInteger(rawPosition);
    if (rawPosition != null &&
        (position == null ||
            position < BigInt.zero ||
            position > BigInt.from(0xffffffff))) {
      return unavailable;
    }
    final rawReview = decoded['lrt'];
    final review = losslessJsonInteger(rawReview);
    if (rawReview != null &&
        (review == null ||
            review < -(BigInt.one << 63) ||
            review > (BigInt.one << 63) - BigInt.one)) {
      return unavailable;
    }
    final floats = <String, double?>{};
    for (final field in ['s', 'd', 'dr', 'decay']) {
      final raw = decoded[field];
      final value = losslessJsonFloat32(raw);
      if (raw != null && (value == null || !value.isFinite)) return unavailable;
      floats[field] = value;
    }
    final stability = floats['s'];
    final difficulty = floats['d'];
    if (stability == null || difficulty == null) return noMemory;
    return (
      kind: StatisticsMemoryKind.memory,
      stability: stability,
      difficulty: difficulty,
    );
  } on FormatException {
    return unavailable;
  } on StackOverflowError {
    // The input cannot safely be decoded; keep the other graphs available.
    return unavailable;
  }
}

bool _validStatisticsJsonUnicode(Object? value) {
  if (value is String) {
    final units = value.codeUnits;
    for (var i = 0; i < units.length; i++) {
      final unit = units[i];
      if (unit >= 0xd800 && unit <= 0xdbff) {
        if (++i >= units.length || units[i] < 0xdc00 || units[i] > 0xdfff) {
          return false;
        }
      } else if (unit >= 0xdc00 && unit <= 0xdfff) {
        return false;
      }
    }
  } else if (value is Map<String, Object?>) {
    return value.entries.every(
      (e) =>
          _validStatisticsJsonUnicode(e.key) &&
          _validStatisticsJsonUnicode(e.value),
    );
  } else if (value is List<Object?>) {
    return value.every(_validStatisticsJsonUnicode);
  }
  return true;
}

_StoredCardData _cardData(Object? rawData) {
  if (rawData is! String) return const _StoredCardData();
  Object? decoded;
  try {
    decoded = jsonDecode(rawData);
  } on FormatException {
    return const _StoredCardData();
  }
  if (decoded is! Map<String, dynamic>) return const _StoredCardData();
  if (decoded.containsKey('cd') && decoded['cd'] is! String) {
    return const _StoredCardData();
  }

  final position = _optionalInt(decoded['pos']);
  final stability = _optionalFloat32(decoded['s']);
  final difficulty = _optionalFloat32(decoded['d']);
  return _StoredCardData(
    originalPosition: position == null ? null : position.toUnsigned(32),
    memoryState: stability == null || difficulty == null
        ? null
        : FsrsMemoryState(stability: stability, difficulty: difficulty),
    desiredRetention: _optionalFloat32(decoded['dr']),
    decay: _optionalFloat32(decoded['decay']),
    lastReviewTimeSecs: _optionalInt64(decoded['lrt']),
    customData: decoded['cd'] is String ? decoded['cd'] as String : '',
  );
}

Int64 _readInt64(Object? value) => switch (value) {
  int integer => Int64(integer),
  BigInt integer => Int64.parseInt(integer.toString()),
  _ => throw FormatException('Expected SQLite 64-bit integer, got $value'),
};

BigInt _toSqlInt64(Int64 value) => BigInt.parse(value.toString());

String _jsonInt64(Int64 value) => value.toString();

BigInt? _asBigInt(Object? value) => switch (value) {
  int integer => BigInt.from(integer),
  BigInt integer => integer,
  _ => null,
};

int _requiredUnsigned(Object? value, int bits, String field) {
  final integer = _optionalUnsigned(value, bits);
  if (integer == null) {
    throw FormatException('Invalid unsigned $bits-bit SQLite value for $field');
  }
  return integer;
}

int? _optionalUnsigned(Object? value, int bits) {
  final integer = _asBigInt(value);
  final maximum = (BigInt.one << bits) - BigInt.one;
  if (integer == null || integer < BigInt.zero || integer > maximum)
    return null;
  return integer.toInt();
}

int _requiredSigned(Object? value, int bits, String field) {
  final integer = _asBigInt(value);
  final minimum = -(BigInt.one << (bits - 1));
  final maximum = (BigInt.one << (bits - 1)) - BigInt.one;
  if (integer == null || integer < minimum || integer > maximum) {
    throw FormatException('Invalid signed $bits-bit SQLite value for $field');
  }
  return integer.toInt();
}

int _castToUnsigned8(Object? value) {
  final integer = _asBigInt(value);
  if (integer == null) throw const FormatException('Invalid SQLite card type');
  return (integer % BigInt.from(256)).toInt();
}

int _castToSigned8(Object? value) {
  final unsigned = _castToUnsigned8(value);
  return unsigned >= 128 ? unsigned - 256 : unsigned;
}

int? _optionalInt(Object? value) {
  if (value is int) return value >= 0 && value <= 0xffffffff ? value : null;
  if (value is BigInt &&
      value >= BigInt.zero &&
      value <= BigInt.from(0xffffffff)) {
    return value.toInt();
  }
  return null;
}

int? _optionalInt32(Object? value) {
  if (value is int) {
    return value >= -0x80000000 && value <= 0x7fffffff ? value : null;
  }
  if (value is BigInt &&
      value >= BigInt.from(-0x80000000) &&
      value <= BigInt.from(0x7fffffff)) {
    return value.toInt();
  }
  return null;
}

double? _optionalFloat32(Object? value) {
  final number = switch (value) {
    int integer => integer.toDouble(),
    double floatingPoint => floatingPoint,
    _ => null,
  };
  const maximum = 3.4028234663852886e38;
  if (number == null || number < -maximum || number > maximum) return null;
  return number;
}

Int64? _optionalInt64(Object? value) => switch (value) {
  int integer => _int64IfInRange(BigInt.from(integer)),
  BigInt integer => _int64IfInRange(integer),
  _ => null,
};

Int64? _int64IfInRange(BigInt integer) {
  if (integer < -(BigInt.one << 63) ||
      integer > (BigInt.one << 63) - BigInt.one) {
    return null;
  }
  return Int64.parseInt(integer.toString());
}

final class _StoredCardData {
  const _StoredCardData({
    this.originalPosition,
    this.memoryState,
    this.desiredRetention,
    this.decay,
    this.lastReviewTimeSecs,
    this.customData = '',
  });

  final int? originalPosition;
  final FsrsMemoryState? memoryState;
  final double? desiredRetention;
  final double? decay;
  final Int64? lastReviewTimeSecs;
  final String customData;
}

/// Localized values used while creating a new collection.
abstract interface class CollectionInitialTextProvider {
  String get defaultDeckName;

  StockNotetypeNames get stockNotetypeNames;
}

/// Source-compatible initial collection callbacks for [openOrCreateCollection].
///
/// Migration transformations remain supplied by the host until their separate
/// implementation unit is available. The callback uses the same storage
/// connection and transaction as schema creation.
final class CollectionSqliteInitializationCallbacks
    implements CollectionOpenCallbacks {
  const CollectionSqliteInitializationCallbacks({
    required this.storage,
    required this.text,
    required this.migrations,
    required this.localMinutesWest,
    required this.randomU64,
    this.clock = _now,
  });

  final CollectionSqliteStorage storage;
  final CollectionInitialTextProvider text;
  final CollectionSchemaMigrationCallbacks migrations;
  final int Function(DateTime timestamp) localMinutesWest;
  final BigInt Function() randomU64;
  final DateTime Function() clock;

  @override
  Future<void> initializeCollectionMetadata({required bool serverMode}) =>
      storage.initializeMetadata(
        serverMode: serverMode,
        now: clock(),
        localMinutesWest: localMinutesWest,
      );

  @override
  Future<void> addDefaultDeckConfig() =>
      storage.addInitialDeckConfig(text.defaultDeckName);

  @override
  Future<void> addDefaultDeck() => storage.addInitialDeck(text.defaultDeckName);

  @override
  Future<void> addStockNoteTypes() => storage.addInitialStockNoteTypes(
    names: text.stockNotetypeNames,
    randomU64: randomU64,
    now: clock(),
  );

  @override
  Future<void> run(String name, {bool? serverMode}) =>
      Future<void>.sync(() => migrations.run(name, serverMode: serverMode));
}

DateTime _now() => DateTime.now();

int _v1CreationDate(DateTime now, int minutesWest) {
  final localNowMillis =
      now.toUtc().millisecondsSinceEpoch -
      minutesWest * Duration.millisecondsPerMinute;
  final localNow = DateTime.fromMillisecondsSinceEpoch(
    localNowMillis,
    isUtc: true,
  );
  final fourAmLocalMillis = DateTime.utc(
    localNow.year,
    localNow.month,
    localNow.day,
    4,
  ).millisecondsSinceEpoch;
  final fourAmUtcMillis =
      fourAmLocalMillis + minutesWest * Duration.millisecondsPerMinute;
  final creationMillis = fourAmUtcMillis > now.toUtc().millisecondsSinceEpoch
      ? fourAmUtcMillis - Duration.millisecondsPerDay
      : fourAmUtcMillis;
  return creationMillis ~/ Duration.millisecondsPerSecond;
}

List<protoNotetype.Notetype_Config_CardRequirement> _stockTemplateRequirements(
  Notetype notetype,
) {
  final fieldOrdinals = <String, int>{
    for (var index = 0; index < notetype.fields.length; index++)
      notetype.fields[index].name: index,
  };
  return [
    for (var index = 0; index < notetype.templates.length; index++)
      _stockTemplateRequirement(
        index,
        _parseStockTemplate(notetype.templates[index].config.qFormat),
        fieldOrdinals,
      ),
  ];
}

protoNotetype.Notetype_Config_CardRequirement _stockTemplateRequirement(
  int cardOrdinal,
  List<_StockTemplateNode> nodes,
  Map<String, int> fieldOrdinals,
) {
  final fields = fieldOrdinals.keys.toList(growable: false);
  final any = <int>{};
  for (final field in fields) {
    if (_stockTemplateRenders(nodes, {field})) any.add(fieldOrdinals[field]!);
  }
  if (any.isNotEmpty) {
    return protoNotetype.Notetype_Config_CardRequirement(
      cardOrd: cardOrdinal,
      kind: protoNotetype.Notetype_Config_CardRequirement_Kind.KIND_ANY,
      fieldOrds: any.toList()..sort(),
    );
  }

  final all = fieldOrdinals.values.toSet();
  for (final field in fields) {
    if (_stockTemplateRenders(
      nodes,
      fields.where((item) => item != field).toSet(),
    )) {
      all.remove(fieldOrdinals[field]);
    }
  }
  if (all.isNotEmpty && _stockTemplateRenders(nodes, fields.toSet())) {
    return protoNotetype.Notetype_Config_CardRequirement(
      cardOrd: cardOrdinal,
      kind: protoNotetype.Notetype_Config_CardRequirement_Kind.KIND_ALL,
      fieldOrds: all.toList()..sort(),
    );
  }
  return protoNotetype.Notetype_Config_CardRequirement(
    cardOrd: cardOrdinal,
    kind: protoNotetype.Notetype_Config_CardRequirement_Kind.KIND_NONE,
  );
}

bool _stockTemplateRenders(List<_StockTemplateNode> nodes, Set<String> fields) {
  for (final node in nodes) {
    switch (node) {
      case _StockTemplateField(:final name):
        if (fields.contains(name)) return true;
      case _StockTemplateSection(:final name, :final negated, :final children):
        if ((negated || fields.contains(name)) &&
            _stockTemplateRenders(children, fields)) {
          return true;
        }
    }
  }
  return false;
}

List<_StockTemplateNode> _parseStockTemplate(String source) {
  final roots = <_StockTemplateNode>[];
  final stack = <List<_StockTemplateNode>>[roots];
  final sections = <_StockTemplateSection>[];
  for (final match in RegExp(
    r'\{\{(.*?)\}\}',
    dotAll: true,
  ).allMatches(source)) {
    final tag = match.group(1)!.trim();
    if (tag.isEmpty) continue;
    final marker = tag[0];
    final body = tag.substring(1).trim();
    if (marker == '!') continue;
    if (marker == '# ' || marker == '^ ') continue;
    if (marker == '#' || marker == '^') {
      final name = _templateFieldName(body);
      final section = _StockTemplateSection(name, marker == '^');
      stack.last.add(section);
      sections.add(section);
      stack.add(section.children);
    } else if (marker == '/') {
      if (stack.length > 1) {
        stack.removeLast();
        sections.removeLast();
      }
    } else if (marker == '>') {
      continue;
    } else {
      final name = _templateFieldName(tag);
      stack.last.add(_StockTemplateField(name));
    }
  }
  return roots;
}

String _templateFieldName(String value) {
  final colon = value.lastIndexOf(':');
  return (colon < 0 ? value : value.substring(colon + 1)).trim();
}

sealed class _StockTemplateNode {}

final class _StockTemplateField extends _StockTemplateNode {
  _StockTemplateField(this.name);

  final String name;
}

final class _StockTemplateSection extends _StockTemplateNode {
  _StockTemplateSection(this.name, this.negated);

  final String name;
  final bool negated;
  final List<_StockTemplateNode> children = [];
}

bool _semanticNoteDiffers(Note stored, Note edited) {
  if (stored.id != edited.id ||
      stored.guid != edited.guid ||
      stored.notetypeId != edited.notetypeId ||
      stored.usn != edited.usn ||
      !_sameStrings(stored.tags, edited.tags) ||
      !_sameStrings(stored.fields, edited.fields)) {
    return true;
  }
  // Core clears `sfld` and `csum` before comparing and ignores the incoming
  // mtime, which is synchronized to the stored timestamp before this check.
  return false;
}

bool _sameStrings(List<String> left, List<String> right) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

final class _ExistingNoteUpdateUndoStep {
  _ExistingNoteUpdateUndoStep({
    required Note before,
    required Note after,
    required Iterable<Card> addedCards,
    required Iterable<String> addedTags,
    required this.collectionMtimeBefore,
    required this.collectionMtimeAfter,
    required this.nextCardPositionConfigBefore,
    required this.nextCardPositionConfigAfter,
    required this.operationTimestampSecs,
  }) : before = copyNote(before),
       after = copyNote(after),
       addedCards = List.unmodifiable(
         addedCards.map((card) => _copyCard(card)),
       ),
       addedTags = List.unmodifiable(addedTags);

  final Note before;
  final Note after;
  final List<Card> addedCards;
  final List<String> addedTags;
  final Int64 collectionMtimeBefore;
  final Int64 collectionMtimeAfter;
  final ExistingNoteUpdateConfigSnapshot? nextCardPositionConfigBefore;
  final ExistingNoteUpdateConfigSnapshot? nextCardPositionConfigAfter;
  final int operationTimestampSecs;

  bool get _containsOnlyNoteAndCollectionChanges =>
      addedCards.isEmpty &&
      addedTags.isEmpty &&
      _sameExistingNoteUpdateConfigSnapshot(
        nextCardPositionConfigBefore,
        nextCardPositionConfigAfter,
      );

  bool canCoalesceWith(
    _ExistingNoteUpdateUndoStep next, {
    required int coalesceTimeSecs,
  }) =>
      before.id == next.before.id &&
      coalesceTimeSecs - operationTimestampSecs < 60 &&
      _containsOnlyNoteAndCollectionChanges &&
      next._containsOnlyNoteAndCollectionChanges;

  _ExistingNoteUpdateUndoStep coalesceAfter(_ExistingNoteUpdateUndoStep next) =>
      _ExistingNoteUpdateUndoStep(
        before: before,
        after: next.after,
        addedCards: [...addedCards, ...next.addedCards],
        addedTags: [...addedTags, ...next.addedTags],
        collectionMtimeBefore: collectionMtimeBefore,
        collectionMtimeAfter: next.collectionMtimeAfter,
        nextCardPositionConfigBefore: nextCardPositionConfigBefore,
        nextCardPositionConfigAfter: next.nextCardPositionConfigAfter,
        operationTimestampSecs: operationTimestampSecs,
      );
}

bool _sameExistingNoteUpdateConfigSnapshot(
  ExistingNoteUpdateConfigSnapshot? left,
  ExistingNoteUpdateConfigSnapshot? right,
) {
  if (identical(left, right)) return true;
  if (left == null || right == null) return false;
  if (left.key != right.key ||
      left.usn != right.usn ||
      left.mtimeSecs != right.mtimeSecs ||
      left.value.length != right.value.length) {
    return false;
  }
  for (var index = 0; index < left.value.length; index++) {
    if (left.value[index] != right.value[index]) return false;
  }
  return true;
}

Card _copyCard(Card card) => Card(
  id: card.id,
  noteId: card.noteId,
  deckId: card.deckId,
  templateIdx: card.templateIdx,
  mtimeSecs: card.mtimeSecs,
  usn: card.usn,
  ctype: card.ctype,
  queue: card.queue,
  due: card.due,
  interval: card.interval,
  easeFactorRaw: card.easeFactorRaw,
  reps: card.reps,
  lapses: card.lapses,
  remainingStepsRaw: card.remainingStepsRaw,
  originalDue: card.originalDue,
  originalDeckId: card.originalDeckId,
  flags: card.flags,
  originalPosition: card.originalPosition,
  memoryState: card.memoryState,
  desiredRetention: card.desiredRetention,
  decay: card.decay,
  lastReviewTimeSecs: card.lastReviewTimeSecs,
  customData: card.customData,
);

Card _copyCardWithFsrsData(
  Card card, {
  required FsrsMemoryState? memoryState,
  required double desiredRetention,
  required double decay,
  required Int64 mtimeSecs,
  required int usn,
  int? due,
  int? originalDue,
  int? interval,
}) => Card(
  id: card.id,
  noteId: card.noteId,
  deckId: card.deckId,
  templateIdx: card.templateIdx,
  mtimeSecs: mtimeSecs,
  usn: usn,
  ctype: card.ctype,
  queue: card.queue,
  due: due ?? card.due,
  interval: interval ?? card.interval,
  easeFactorRaw: card.easeFactorRaw,
  reps: card.reps,
  lapses: card.lapses,
  remainingStepsRaw: card.remainingStepsRaw,
  originalDue: originalDue ?? card.originalDue,
  originalDeckId: card.originalDeckId,
  flags: card.flags,
  originalPosition: card.originalPosition,
  memoryState: memoryState,
  desiredRetention: desiredRetention,
  decay: decay,
  lastReviewTimeSecs: card.lastReviewTimeSecs,
  customData: card.customData,
);

Card _copyCardWithClearedFsrsData(
  Card card, {
  required Int64 mtimeSecs,
  required int usn,
}) => Card(
  id: card.id,
  noteId: card.noteId,
  deckId: card.deckId,
  templateIdx: card.templateIdx,
  mtimeSecs: mtimeSecs,
  usn: usn,
  ctype: card.ctype,
  queue: card.queue,
  due: card.due,
  interval: card.interval,
  easeFactorRaw: card.easeFactorRaw,
  reps: card.reps,
  lapses: card.lapses,
  remainingStepsRaw: card.remainingStepsRaw,
  originalDue: card.originalDue,
  originalDeckId: card.originalDeckId,
  flags: card.flags,
  originalPosition: card.originalPosition,
  lastReviewTimeSecs: card.lastReviewTimeSecs,
  customData: card.customData,
);

CardQueue _queueAfterUnbury(Card card) => switch (card.ctype) {
  CardType.newCard => CardQueue.newCard,
  CardType.review => CardQueue.review,
  CardType.learn || CardType.relearn =>
    isUnixEpochTimestamp(card.due) ? CardQueue.learn : CardQueue.dayLearn,
};

Card _copyCardAfterEmptyFilteredDeck(Card card, {required Int64 mtimeSecs}) {
  var deckId = card.deckId;
  var due = card.due;
  var queue = card.queue;
  if (card.originalDeckId != Int64.ZERO) {
    deckId = card.originalDeckId;
    if (card.originalDue != 0) due = card.originalDue;
    if (queue.value >= 0) {
      queue = switch (card.ctype) {
        CardType.newCard => CardQueue.newCard,
        CardType.review => CardQueue.review,
        CardType.learn || CardType.relearn =>
          isUnixEpochTimestamp(due) ? CardQueue.learn : CardQueue.dayLearn,
      };
    }
  }
  return Card(
    id: card.id,
    noteId: card.noteId,
    deckId: deckId,
    templateIdx: card.templateIdx,
    mtimeSecs: mtimeSecs,
    usn: -1,
    ctype: card.ctype,
    queue: queue,
    due: due,
    interval: card.interval,
    easeFactorRaw: card.easeFactorRaw,
    reps: card.reps,
    lapses: card.lapses,
    remainingStepsRaw: card.remainingStepsRaw,
    originalDue: 0,
    originalDeckId: Int64.ZERO,
    flags: card.flags,
    originalPosition: card.originalPosition,
    memoryState: card.memoryState,
    desiredRetention: card.desiredRetention,
    decay: card.decay,
    lastReviewTimeSecs: card.lastReviewTimeSecs,
    customData: card.customData,
  );
}

Card _copyCardWithQueue(
  Card card, {
  required CardQueue queue,
  required Int64 mtimeSecs,
  required int usn,
}) => Card(
  id: card.id,
  noteId: card.noteId,
  deckId: card.deckId,
  templateIdx: card.templateIdx,
  mtimeSecs: mtimeSecs,
  usn: usn,
  ctype: card.ctype,
  queue: queue,
  due: card.due,
  interval: card.interval,
  easeFactorRaw: card.easeFactorRaw,
  reps: card.reps,
  lapses: card.lapses,
  remainingStepsRaw: card.remainingStepsRaw,
  originalDue: card.originalDue,
  originalDeckId: card.originalDeckId,
  flags: card.flags,
  originalPosition: card.originalPosition,
  memoryState: card.memoryState,
  desiredRetention: card.desiredRetention,
  decay: card.decay,
  lastReviewTimeSecs: card.lastReviewTimeSecs,
  customData: card.customData,
);
