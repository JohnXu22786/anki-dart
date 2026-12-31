// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';

import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/ankidroid.pb.dart' as db;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart' as render;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as nt;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

import 'core_backend_transport.dart';
import 'core_collection_services.dart';
import 'core_unicode16_quick_check.dart';

/// A known pre-dispatch refusal; never contains note contents or file paths.
final class CoreSortFieldRejected implements Exception {
  const CoreSortFieldRejected(this.message);
  final String message;
  @override
  String toString() => message;
}

typedef CoreSortProgress = void Function(String stage, int done, int total);

Never _reject(String reason) => throw CoreSortFieldRejected(reason);

void _require(bool ok, String reason) {
  if (!ok) {
    _reject(reason);
  }
}

const _invalid = 'The note type or collection data cannot be safely verified.';
const _tooLarge = 'A collection row or note-ID response exceeds the safe read limit.';
const _orphan = 'This note type contains a note with no cards. Use Check Database before changing the sort field.';

/// This proved subset exactly matches the pinned English Basic/Cloze stock
/// template grammar. Core recomputes names and requirements on every Update.
bool isCoreSortFieldTypeSupported(nt.Notetype type) {
  bool name(String s) =>
      RegExp(r'^[A-Za-z0-9][A-Za-z0-9 _-]{0,127}$').hasMatch(s) &&
      s.trim() == s;
  if (type.id <= Int64.ZERO ||
      type.unknownFields.isNotEmpty ||
      !type.hasConfig() ||
      !name(type.name) ||
      type.fields.length != 2 ||
      type.templates.length != 1 ||
      type.config.sortFieldIdx >= type.fields.length ||
      type.config.unknownFields.isNotEmpty ||
      type.config.other.isNotEmpty ||
      type.config.reqs.length != 1) {
    return false;
  }
  final positive = type.config.kind == nt.Notetype_Config_Kind.KIND_NORMAL &&
      type.config.originalStockKind ==
          nt.StockNotetype_OriginalStockKind.ORIGINAL_STOCK_KIND_BASIC;
  final cloze = type.config.kind == nt.Notetype_Config_Kind.KIND_CLOZE &&
      type.config.originalStockKind ==
          nt.StockNotetype_OriginalStockKind.ORIGINAL_STOCK_KIND_CLOZE;
  if (!positive && !cloze) {
    return false;
  }
  final labels = cloze ? const ['Text', 'Back Extra'] : const ['Front', 'Back'];
  final fieldIds = <Int64>{};
  for (final (index, field) in type.fields.indexed) {
    if (field.unknownFields.isNotEmpty ||
        !field.hasOrd() ||
        field.ord.unknownFields.isNotEmpty ||
        field.ord.val != index ||
        field.name != labels[index] ||
        !field.hasConfig() ||
        field.config.unknownFields.isNotEmpty ||
        !field.config.hasId() ||
        field.config.id == Int64.ZERO ||
        !fieldIds.add(field.config.id) ||
        field.config.other.isNotEmpty) {
      return false;
    }
    if (cloze) {
      if (!field.config.hasTag() ||
          field.config.tag != index ||
          field.config.preventDeletion != (index == 0)) {
        return false;
      }
    } else if (field.config.hasTag() || field.config.preventDeletion) {
      return false;
    }
  }
  final template = type.templates.single;
  final question = cloze ? '{{cloze:Text}}' : '{{Front}}';
  final answer = cloze
      ? '{{cloze:Text}}<br>\n{{Back Extra}}'
      : '{{FrontSide}}\n\n<hr id=answer>\n\n{{Back}}';
  if (template.unknownFields.isNotEmpty ||
      !template.hasOrd() ||
      template.ord.unknownFields.isNotEmpty ||
      template.ord.val != 0 ||
      !name(template.name) ||
      !template.hasConfig() ||
      template.config.unknownFields.isNotEmpty ||
      !template.config.hasId() ||
      template.config.id == Int64.ZERO ||
      template.config.other.isNotEmpty ||
      template.config.qFormat != question ||
      template.config.aFormat != answer ||
      (template.config.qFormatBrowser.isNotEmpty &&
          template.config.qFormatBrowser != question) ||
      (template.config.aFormatBrowser.isNotEmpty &&
          template.config.aFormatBrowser != answer)) {
    return false;
  }
  final req = type.config.reqs.single;
  final expected = nt.Notetype_Config_CardRequirement(
    kind: nt.Notetype_Config_CardRequirement_Kind.KIND_ANY,
    fieldOrds: [0],
  );
  return req.unknownFields.isEmpty &&
      listEquals(req.writeToBuffer(), expected.writeToBuffer());
}

// All projections have fixed, pinned schema identifiers. Do not interpolate
// identifiers obtained from SQLite. String/blob bytes use HEX because Core's
// raw TEXT projection replaces invalid UTF-8. Numeric values use the typed
// proto fixed64/Int64 path, not CAST AS BLOB or JSON numeric projection.
const _tables = <String, List<String>>{
  'notes': ['id','guid','mid','mod','usn','tags','flds','sfld','csum','flags','data'],
  'cards': ['id','nid','did','ord','mod','usn','type','queue','due','ivl','factor','reps','lapses','left','odue','odid','flags','data'],
  'revlog': ['id','cid','usn','ease','ivl','lastIvl','factor','time','type'],
  'graves': ['oid','type','usn'],
  'fields': ['ntid','ord','name','config'],
  'templates': ['ntid','ord','name','mtime_secs','usn','config'],
  'notetypes': ['id','name','mtime_secs','usn','config'],
  'decks': ['id','name','mtime_secs','usn','common','kind'],
  'deck_config': ['id','name','mtime_secs','usn','config'],
  'config': ['KEY','usn','mtime_secs','val'],
  'tags': ['tag','usn','collapsed','config'],
  'col': ['id','crt','mod','scm','ver','dty','usn','ls','conf','models','decks','dconf','tags'],
};
const _order = <String, String>{
  'notes':'id','cards':'id','revlog':'id','graves':'oid,type',
  'fields':'ntid,ord','templates':'ntid,ord','notetypes':'id',
  'decks':'id','deck_config':'id','config':'"KEY" COLLATE BINARY','tags':'tag COLLATE BINARY','col':'id',
};
const _textColumns = <String, Set<String>>{
  'notes': {'guid','tags','flds','data'},
  'cards': {'data'},
  'fields': {'name'},
  'templates': {'name'},
  'notetypes': {'name'},
  'decks': {'name'},
  'deck_config': {'name'},
  'config': {'KEY'},
  'tags': {'tag'},
  'col': {'conf','models','decks','dconf','tags'},
};
const _blobColumns = <String, Set<String>>{
  'fields': {'config'}, 'templates': {'config'}, 'notetypes': {'config'},
  'decks': {'common','kind'}, 'deck_config': {'config'},
  'config': {'val'}, 'tags': {'config'},
};
const _pk = <String, List<String>>{
  'notes':['id'],'cards':['id'],'revlog':['id'],'graves':['oid','type'],
  'fields':['ntid','ord'],'templates':['ntid','ord'],'notetypes':['id'],
  'decks':['id'],'deck_config':['id'],'config':['KEY'],'tags':['tag'],
  'col':['id'],
};

// Complete tokenized DDL from the pinned schema11/14/15/17/18 migrations.
// Checking table_xinfo alone misses CHECK, conflict actions, foreign keys,
// collations, generated expressions and uniqueness that can change a write.
const _schemaTables = <String,String>{
  'col': 'create table col ( id integer primary key , crt integer not null , mod integer not null , scm integer not null , ver integer not null , dty integer not null , usn integer not null , ls integer not null , conf text not null , models text not null , decks text not null , dconf text not null , tags text not null )',
  'notes': 'create table notes ( id integer primary key , guid text not null , mid integer not null , mod integer not null , usn integer not null , tags text not null , flds text not null , sfld integer not null , csum integer not null , flags integer not null , data text not null )',
  'cards': 'create table cards ( id integer primary key , nid integer not null , did integer not null , ord integer not null , mod integer not null , usn integer not null , type integer not null , queue integer not null , due integer not null , ivl integer not null , factor integer not null , reps integer not null , lapses integer not null , left integer not null , odue integer not null , odid integer not null , flags integer not null , data text not null )',
  'revlog': 'create table revlog ( id integer primary key , cid integer not null , usn integer not null , ease integer not null , ivl integer not null , lastivl integer not null , factor integer not null , time integer not null , type integer not null )',
  'graves': 'create table graves ( oid integer not null , type integer not null , usn integer not null , primary key ( oid , type ) ) without rowid',
  'deck_config': 'create table deck_config ( id integer primary key not null , name text not null collate unicase , mtime_secs integer not null , usn integer not null , config blob not null )',
  'config': 'create table config ( key text not null primary key , usn integer not null , mtime_secs integer not null , val blob not null ) without rowid',
  'tags': 'create table tags ( tag text not null primary key collate unicase , usn integer not null , collapsed boolean not null , config blob null ) without rowid',
  'fields': 'create table fields ( ntid integer not null , ord integer not null , name text not null collate unicase , config blob not null , primary key ( ntid , ord ) ) without rowid',
  'templates': 'create table templates ( ntid integer not null , ord integer not null , name text not null collate unicase , mtime_secs integer not null , usn integer not null , config blob not null , primary key ( ntid , ord ) ) without rowid',
  'notetypes': 'create table notetypes ( id integer not null primary key , name text not null collate unicase , mtime_secs integer not null , usn integer not null , config blob not null )',
  'decks': 'create table decks ( id integer primary key not null , name text not null collate unicase , mtime_secs integer not null , usn integer not null , common blob not null , kind blob not null )',
  'sqlite_stat1': 'create table sqlite_stat1 ( tbl , idx , stat )',
  'sqlite_stat4': 'create table sqlite_stat4 ( tbl , idx , neq , nlt , ndlt , sample )',
};
const _schemaIndexes = <String,({String sql,String table,bool unique,bool partial})>{
  'ix_notes_usn': (sql:'create index ix_notes_usn on notes ( usn )',table:'notes',unique:false,partial:false),
  'ix_cards_usn': (sql:'create index ix_cards_usn on cards ( usn )',table:'cards',unique:false,partial:false),
  'ix_revlog_usn': (sql:'create index ix_revlog_usn on revlog ( usn )',table:'revlog',unique:false,partial:false),
  'ix_cards_nid': (sql:'create index ix_cards_nid on cards ( nid )',table:'cards',unique:false,partial:false),
  'ix_cards_sched': (sql:'create index ix_cards_sched on cards ( did , queue , due )',table:'cards',unique:false,partial:false),
  'ix_revlog_cid': (sql:'create index ix_revlog_cid on revlog ( cid )',table:'revlog',unique:false,partial:false),
  'ix_notes_csum': (sql:'create index ix_notes_csum on notes ( csum )',table:'notes',unique:false,partial:false),
  'idx_fields_name_ntid': (sql:'create unique index idx_fields_name_ntid on fields ( name , ntid )',table:'fields',unique:true,partial:false),
  'idx_templates_name_ntid': (sql:'create unique index idx_templates_name_ntid on templates ( name , ntid )',table:'templates',unique:true,partial:false),
  'idx_templates_usn': (sql:'create index idx_templates_usn on templates ( usn )',table:'templates',unique:false,partial:false),
  'idx_notetypes_name': (sql:'create unique index idx_notetypes_name on notetypes ( name )',table:'notetypes',unique:true,partial:false),
  'idx_notetypes_usn': (sql:'create index idx_notetypes_usn on notetypes ( usn )',table:'notetypes',unique:false,partial:false),
  'idx_decks_name': (sql:'create unique index idx_decks_name on decks ( name )',table:'decks',unique:true,partial:false),
  'idx_notes_mid': (sql:'create index idx_notes_mid on notes ( mid )',table:'notes',unique:false,partial:false),
  'idx_cards_odid': (sql:'create index idx_cards_odid on cards ( odid ) where odid != 0',table:'cards',unique:false,partial:true),
  'idx_graves_pending': (sql:'create index idx_graves_pending on graves ( usn )',table:'graves',unique:false,partial:false),
};
const _indexColumns=<String,List<String>>{
  'ix_notes_usn':['usn'],
  'ix_cards_usn':['usn'],
  'ix_revlog_usn':['usn'],
  'ix_cards_nid':['nid'],
  'ix_cards_sched':['did','queue','due'],
  'ix_revlog_cid':['cid'],
  'ix_notes_csum':['csum'],
  'idx_fields_name_ntid':['name','ntid'],
  'idx_templates_name_ntid':['name','ntid'],
  'idx_templates_usn':['usn'],
  'idx_notetypes_name':['name'],
  'idx_notetypes_usn':['usn'],
  'idx_decks_name':['name'],
  'idx_notes_mid':['mid'],
  'idx_cards_odid':['odid'],
  'idx_graves_pending':['usn'],
};
const _withoutRowid = {'fields','templates','config','tags','graves'};

// Only simple tokens are present in the pinned DDL above. Any other token
// (including a quoted expression/identifier or additional constraint) fails
// closed. Comments/whitespace and case of unquoted tokens are immaterial.
String _ddlTokens(String sql) {
  final lexer=RegExp(r'--[^\r\n]*|/\*[\s\S]*?\*/|\s+|[A-Za-z_][A-Za-z0-9_]*|[0-9]+|!=|[(),;]');
  var at=0;
  final tokens=<String>[];
  for(final m in lexer.allMatches(sql)){
    _require(m.start==at,_invalid);
    final token=m.group(0)!;
    at=m.end;
    if(token.startsWith('--')||token.startsWith('/*')||token.trim().isEmpty||token==';'){
      continue;
    }
    tokens.add(token.toLowerCase());
  }
  _require(at==sql.length,_invalid);
  return tokens.join(' ');
}
String _quote(String column) => '"$column"';

final class _Cell {
  _Cell(this.kind, this.bytes, [this.integer]);
  final String kind;
  final List<int> bytes;
  final Int64? integer;

  Int64 requireInteger() {
    _require(kind == 'integer' && integer != null, _invalid);
    return integer!;
  }

  String requireText() {
    _require(kind == 'text', _invalid);
    final bom = bytes.length >= 3 &&
        bytes[0] == 0xef && bytes[1] == 0xbb && bytes[2] == 0xbf;
    final decoded = (bom ? '\ufeff' : '') +
        utf8.decode(bytes, allowMalformed: false);
    _require(listEquals(utf8.encode(decoded), bytes), _invalid);
    return decoded;
  }

  bool equalsBytes(String expectedKind, List<int> expected) =>
      kind == expectedKind && listEquals(bytes, expected);
}

typedef _Row = Map<String, _Cell>;

List<int> _hex(String value) {
  _require(value.length.isEven, _invalid);
  return [
    for (var i = 0; i < value.length; i += 2)
      int.parse(value.substring(i, i + 2), radix: 16),
  ];
}

String _str(db.SqlValue v) {
  _require(v.whichData() == db.SqlValue_Data.stringValue, _invalid);
  return v.stringValue;
}
Int64 _int(db.SqlValue v) {
  _require(v.whichData() == db.SqlValue_Data.longValue, _invalid);
  return v.longValue;
}

_Cell _cell(db.SqlValue kind, db.SqlValue value) {
  final k = _str(kind);
  switch (k) {
    case 'integer':
      final n = _int(value);
      return _Cell(k, utf8.encode(n.toString()), n);
    case 'real':
      _require(value.whichData() == db.SqlValue_Data.doubleValue &&
          value.doubleValue.isFinite, _invalid);
      final data = ByteData(8)..setFloat64(0, value.doubleValue, Endian.big);
      return _Cell(k, data.buffer.asUint8List());
    case 'text':
    case 'blob':
      return _Cell(k, _hex(_str(value)));
    case 'null':
      _require(value.whichData() == db.SqlValue_Data.notSet, _invalid);
      return _Cell(k, const []);
    default:
      _reject(_invalid);
  }
}

final class _DigestSink implements Sink<Digest> {
  Digest? result;
  @override
  void add(Digest data) { result = data; }
  @override
  void close() {}
}

final class _RowHash {
  _RowHash() { _sink = sha256.startChunkedConversion(_out); }
  final _out = _DigestSink();
  late final Sink<List<int>> _sink;

  void value(List<int> bytes) {
    final length = ByteData(8)..setUint64(0, bytes.length, Endian.big);
    _sink.add(length.buffer.asUint8List());
    _sink.add(bytes);
  }
  void row(_Row row, Set<String> skip) {
    for (final entry in row.entries) {
      if (skip.contains(entry.key)) {
        continue;
      }
      value(utf8.encode(entry.key));
      value(utf8.encode(entry.value.kind));
      value(entry.value.bytes);
    }
    // An explicit row boundary, not an ambiguous concatenation.
    value(const []);
  }
  String finish() {
    _sink.close();
    return _out.result!.toString();
  }
}

final class _Summary {
  const _Summary(this.tableHashes, this.idsAndDerived, this.noteCount,
      this.syncStamp, this.oldMod, this.oldScm, this.maxNoteMtime,
      this.typeMtime, this.normalizeText);
  final Map<String, String> tableHashes;
  final String idsAndDerived;
  final int noteCount;
  final Int64 syncStamp;
  final Int64 oldMod;
  final Int64 oldScm;
  final Int64 maxNoteMtime;
  final Int64 typeMtime;
  final bool normalizeText;
}

/// One private same-owner, fixed-SELECT-only operation. It never mutates.
/// The caller holds CollectionRuntime's existing exclusive lease throughout.
final class CoreSortFieldPreflight {
  CoreSortFieldPreflight({
    required CoreBackendTransport backend,
    required this.pathName,
    required this.verifyOwner,
    required this.verify,
    required this.progress,
  }) : _backend = backend, _services =
        CoreCollectionServices((s,m,p) => backend.runServiceMethod(s,m,p));

  final CoreBackendTransport _backend;
  final CoreCollectionServices _services;
  final String pathName;
  final VoidCallback verifyOwner;
  final VoidCallback verify;
  final CoreSortProgress progress;
  static const int _pageLimit = 2 * 1024 * 1024;
  static const int _searchLimit = 16 * 1024 * 1024;
  static const int _rowsPerPage = 64;

  Future<List<db.Row>> _query(String sql, List<Object?> args) async {
    // Private callers construct only SELECTs from the pinned identifiers above.
    _require(sql.startsWith('SELECT '), _invalid);
    verify();
    final request = generic.Json(json: utf8.encode(jsonEncode({
      'kind':'query', 'sql':sql, 'args':args, 'first_row_only':false,
    })));
    // Pinned descriptor BackendAnkidroidService 15, methods 5/9/10.
    final bytes = await _backend.runServiceMethod(15, 5, request.writeToBuffer());
    // Decode only this operation's own sequence, even if route has expired.
    final first = db.DbResponse.fromBuffer(bytes);
    final seq = first.sequenceNumber;
    final rows = <db.Row>[];
    final cached = first.rowCount > first.result.rows.length;
    Object? primary;
    StackTrace? primaryStack;
    try {
      verify();
      _require(bytes.length <= _pageLimit && first.hasResult() &&
          first.startIndex == Int64.ZERO && first.rowCount >= 0 &&
          first.result.rows.length <= first.rowCount, _invalid);
      rows.addAll(first.result.rows);
      var seenBytes = bytes.length;
      while (rows.length < first.rowCount) {
        verify();
        final pageBytes = await _backend.runServiceMethod(15, 10,
            db.GetNextResultPageRequest(sequence:seq,index:Int64(rows.length)).writeToBuffer());
        verify();
        seenBytes += pageBytes.length;
        _require(seenBytes <= _pageLimit, _tooLarge);
        final p = db.DbResponse.fromBuffer(pageBytes);
        _require(p.hasResult() && p.sequenceNumber == seq &&
            p.rowCount == first.rowCount && p.startIndex == Int64(rows.length) &&
            p.result.rows.isNotEmpty &&
            rows.length + p.result.rows.length <= p.rowCount, _invalid);
        rows.addAll(p.result.rows);
      }
      _require(rows.length == first.rowCount, _invalid);
    } on Object catch (error, stack) {
      primary = error;
      primaryStack = stack;
    } finally {
      if (cached) {
        // The same physical owner is required, but a cancelled route still
        // releases its own cache sequence. Never flush another query.
        try {
          verifyOwner();
          await _backend.runServiceMethod(15, 9, generic.Int32(val:seq).writeToBuffer());
          verifyOwner();
        } on Object catch (error, stack) {
          primary ??= error;
          primaryStack ??= stack;
        }
      }
    }
    if (primary != null) {
      Error.throwWithStackTrace(primary, primaryStack!);
    }
    return rows;
  }

  Future<List<db.SqlValue>> _one(String sql, [List<Object?> args = const []]) async {
    final rows = await _query(sql,args);
    _require(rows.length == 1, _invalid);
    return rows.single.fields;
  }
  Future<int> _count(String table, [String where = '', List<Object?> args = const []]) async {
    final row = await _one('SELECT count(*) FROM main.$table$where',args);
    final n = _int(row.single);
    _require(n >= Int64.ZERO && n <= Int64(0x7fffffff), _tooLarge);
    return n.toInt();
  }

  // Pinned Core stores sfld as String in its undo journal. SQLite3.49.2
  // CAST(sfld AS TEXT) cannot round-trip arbitrary REAL values. Admission is
  // limited to values that the exact engine can bind back as TEXT or INTEGER.
  static const _undoNumericLimit =
      'This Core version cannot safely undo or redo this numeric sort value. '
      'No changes were attempted.';
  static const _undoEngineLimit =
      'This Core database engine could not be verified for safe sorting. '
      'No changes were attempted.';

  Future<void> _verifyUndoEngine() async {
    final identity = await _one('SELECT sqlite_version(),sqlite_source_id()');
    _require(identity.length == 2 &&
        _str(identity[0]) == '3.49.2' &&
        _str(identity[1]) ==
            '2025-05-07 10:39:52 17144570b0d96ae63cd6f3edca39e27ebd74925252bbaf6723bcb2f6b4861fb1',
        _undoEngineLimit);
    const builtins = {
      'sign': 1, 'typeof': 1, 'hex': 1,
      'sqlite_version': 0, 'sqlite_source_id': 0,
    };
    final found = <String>{};
    for (final row in await _query(
      "SELECT name,builtin,narg FROM pragma_function_list "
      "WHERE name IN ('sign','typeof','hex','sqlite_version','sqlite_source_id') "
      'ORDER BY name,builtin,narg', [],
    )) {
      _require(row.fields.length == 3, _undoEngineLimit);
      final name = _str(row.fields[0]);
      final count = builtins[name];
      _require(count != null && found.add(name) &&
          _int(row.fields[1]) == Int64.ONE &&
          _int(row.fields[2]) == Int64(count), _undoEngineLimit);
    }
    _require(setEquals(found, builtins.keys.toSet()), _undoEngineLimit);
  }

  Future<_Cell> _undoSafeSortValue(String text) async {
    // Each placeholder is independently bound to the original TEXT. In
    // SQLite 3.49.2 sign() uses sqlite3_value_numeric_type (vdbe.c 437-445),
    // whose sqlite3AtoF complete-string predicate is the same as INTEGER
    // affinity. CAST alone is not an oracle: it may accept numeric prefixes.
    final cells = await _one(
      'SELECT typeof(?),hex(CAST(? AS BLOB)),sign(?),'
      'typeof(CAST(? AS NUMERIC)),CAST(? AS NUMERIC),'
      'CAST(CAST(? AS NUMERIC) AS INTEGER),'
      'CAST(? AS NUMERIC)=CAST(CAST(? AS NUMERIC) AS INTEGER)',
      [text,text,text,text,text,text,text,text],
    );
    _require(cells.length == 7 && _str(cells[0]) == 'text' &&
        listEquals(_hex(_str(cells[1])), utf8.encode(text)), _invalid);
    final numericKind = _str(cells[3]);
    final number = cells[4];
    // Preserve the existing conservative nonfinite-prefix refusal even
    // when the actual complete string will remain TEXT.
    if (numericKind == 'real') {
      _require(number.whichData() == db.SqlValue_Data.doubleValue &&
          number.doubleValue.isFinite, _undoNumericLimit);
    } else {
      _require(numericKind == 'integer' &&
          number.whichData() == db.SqlValue_Data.longValue, _invalid);
    }
    final sign = cells[2];
    if (sign.whichData() == db.SqlValue_Data.notSet) {
      return _Cell('text', utf8.encode(text));
    }
    _require(sign.whichData() == db.SqlValue_Data.longValue &&
        sign.longValue >= Int64(-1) && sign.longValue <= Int64.ONE,
        _undoNumericLimit);
    Int64 integer;
    if (numericKind == 'integer') {
      // With sign non-NULL, CAST INT's Atoi64 or RealSameAsInt branches
      // are also exact INTEGER-affinity branches (vdbemem.c 781-804,
      // vdbe.c 325-373).
      integer = _int(number);
    } else {
      // CAST(MEM_REAL AS INTEGER) and SQLite INTEGER affinity both call
      // sqlite3RealToI64. Only exact SQL numeric equality in the open
      // signed64 interval is admissible (vdbemem.c 628-639, 690-716).
      // No Dart floating-to-integer conversion or approximate comparison.
      integer = _int(cells[5]);
      _require(integer > Int64.MIN_VALUE && integer < Int64.MAX_VALUE &&
          _int(cells[6]) == Int64.ONE, _undoNumericLimit);
    }
    return _Cell('integer', utf8.encode(integer.toString()), integer);
  }

  Future<void> verifyPhysicalOwner() async {
    final rows = await _query('SELECT seq,name,file FROM pragma_database_list ORDER BY seq', []);
    var mainCount = 0;
    for (final row in rows) {
      _require(row.fields.length == 3, _invalid);
      final name = _str(row.fields[1]);
      final file = _str(row.fields[2]);
      if (name == 'main') {
        mainCount++;
        // The actual file must match the captured native absolute location.
        // Reject aliases rather than guessing about symlinks/case.
        bool clean(String p) => path.isAbsolute(p) &&
            !p.split(RegExp(r'[/\\]')).any((c) => c == '.' || c == '..');
        _require(clean(file) && clean(pathName) &&
            path.normalize(file) == path.normalize(pathName), _invalid);
      } else {
        _require(name == 'temp' && file.isEmpty, _invalid);
      }
    }
    _require(mainCount == 1 &&
        _str((await _one("SELECT locking_mode FROM pragma_locking_mode WHERE schema='main'")).single) == 'exclusive' &&
        _str((await _one("SELECT journal_mode FROM pragma_journal_mode WHERE schema='main'")).single) == 'wal', _invalid);
  }

  Future<void> verifySchemaForDispatch() => _verifySchema();

  Future<void> _verifySchema() async {
    final names=<String>{};
    final indexes=<String>{};
    for(final r in await _query(
      'SELECT type,name,tbl_name,sql FROM main.sqlite_schema ORDER BY type,name', [],
    )){
      _require(r.fields.length==4,_invalid);
      final kind=_str(r.fields[0]),name=_str(r.fields[1]),table=_str(r.fields[2]);
      if(kind=='table'){
        final expected=_schemaTables[name];
        _require(expected!=null&&table==name&&
            _ddlTokens(_str(r.fields[3]))==expected,_invalid);
        _require(names.add(name),_invalid);
      } else if(kind=='index'){
        final expected=_schemaIndexes[name];
        _require(expected!=null&&expected.table==table&&
            _ddlTokens(_str(r.fields[3]))==expected.sql,_invalid);
        _require(indexes.add(name),_invalid);
      } else {
        // No main triggers or views in the pinned schema.
        _reject(_invalid);
      }
    }
    _require(names.containsAll(_tables.keys)&&
        setEquals(indexes,_schemaIndexes.keys.toSet()),_invalid);
    // Core creates scoped search_cids/search_nids and invalid_ids TEMP tables.
    // Their ordinary tables/indexes do not affect sort's no-order search or
    // main UPDATE. Never permit a shadow of any main table or any TEMP trigger
    // (including a trigger attached to a main table on this connection).
    final tempTables=<String>{};
    final tempIndexes=<String>[];
    for(final r in await _query(
      'SELECT type,name,tbl_name,sql FROM temp.sqlite_schema ORDER BY type,name', [],
    )){
      _require(r.fields.length==4,_invalid);
      final type=_str(r.fields[0]),name=_str(r.fields[1]).toLowerCase(),
          table=_str(r.fields[2]).toLowerCase();
      _require(!_schemaTables.containsKey(name)&&!_schemaTables.containsKey(table),_invalid);
      if(type=='table'){
        _require(name==table&&RegExp(r'^CREATE\s+TABLE\b',caseSensitive:false)
            .hasMatch(_str(r.fields[3])),_invalid);
        tempTables.add(name);
      } else if(type=='index'){
        tempIndexes.add(table);
      } else {
        _reject(_invalid);
      }
    }
    _require(tempIndexes.every(tempTables.contains),_invalid);
    for(final e in _tables.entries){
      final rows=await _query("SELECT name,type,pk,hidden FROM pragma_table_xinfo(?,'main') ORDER BY cid",[e.key]);
      _require(rows.length==e.value.length,_invalid);
      for(final (i,row) in rows.indexed){
        final c=e.value[i];
        final p=_pk[e.key]!.indexOf(c)+1;
        final decl=_textColumns[e.key]?.contains(c)==true?'TEXT':
            _blobColumns[e.key]?.contains(c)==true?'BLOB':
            e.key=='tags'&&c=='collapsed'?'BOOLEAN':'INTEGER';
        _require(row.fields.length==4&&_str(row.fields[0])==c&&
            _str(row.fields[1]).toUpperCase()==decl&&
            _int(row.fields[2])==Int64(p)&&_int(row.fields[3])==Int64.ZERO,_invalid);
      }
      final fk=await _one("SELECT count(*) FROM pragma_foreign_key_list(?,'main')",[e.key]);
      _require(_int(fk.single)==Int64.ZERO,_invalid);
      final actual=await _query("SELECT name,[unique],origin,partial FROM pragma_index_list(?,'main')",[e.key]);
      final expected=_schemaIndexes.entries.where((entry)=>entry.value.table==e.key).map((entry)=>entry.key).toSet();
      final seen=<String>{};
      var primary=0;
      for(final r in actual){
        _require(r.fields.length==4,_invalid);
        final name=_str(r.fields[0]),origin=_str(r.fields[2]);
        if(origin=='pk'){
          _require(_withoutRowid.contains(e.key)&&name=='sqlite_autoindex_${e.key}_1'&&
              _int(r.fields[1])==Int64.ONE&&_int(r.fields[3])==Int64.ZERO,_invalid);
          primary++;
          await _verifyIndexKeys(e.key,name,_pk[e.key]!);
        } else {
          final index=_schemaIndexes[name];
          _require(origin=='c'&&index!=null&&index.table==e.key&&
              _int(r.fields[1])==Int64(index.unique?1:0)&&
              _int(r.fields[3])==Int64(index.partial?1:0)&&seen.add(name),_invalid);
          await _verifyIndexKeys(e.key,name,_indexColumns[name]!);
        }
      }
      _require(setEquals(seen,expected)&&primary==(_withoutRowid.contains(e.key)?1:0),_invalid);
    }
  }

  Future<void> _verifyIndexKeys(String table,String index,List<String> columns) async {
    final rows=await _query(
      "SELECT seqno,cid,name,desc,coll FROM pragma_index_xinfo(?,'main') WHERE key=1 ORDER BY seqno",[index]);
    _require(rows.length==columns.length,_invalid);
    for(final (i,row) in rows.indexed){
      final c=columns[i];
      final nocase=(c=='name'&&['fields','templates','notetypes','decks','deck_config'].contains(table))||
          (table=='tags'&&c=='tag');
      _require(row.fields.length==5&&_int(row.fields[0])==Int64(i)&&
          _int(row.fields[1])==Int64(_tables[table]!.indexOf(c))&&
          _str(row.fields[2])==c&&_int(row.fields[3])==Int64.ZERO&&
          _str(row.fields[4]).toUpperCase()==(nocase?'UNICASE':'BINARY'),_invalid);
    }
  }

  String _projection(List<String> columns) => columns.map((c) {
    final q = _quote(c);
    return "typeof($q),CASE WHEN typeof($q) IN ('text','blob') THEN hex(CAST($q AS BLOB)) ELSE $q END";
  }).join(',');
  String _sizeProjection(List<String> columns) => columns.map((c) {
    final q = _quote(c);
    return "CASE WHEN typeof($q) IN ('text','blob') THEN length(CAST($q AS BLOB))*2+40 ELSE 48 END";
  }).join('+');

  int _compareKey(_Cell a, _Cell b) {
    _require(a.kind == b.kind, _invalid);
    if (a.kind == 'integer') {
      return a.requireInteger().compareTo(b.requireInteger());
    }
    _require(a.kind == 'text', _invalid);
    final limit = a.bytes.length < b.bytes.length ? a.bytes.length : b.bytes.length;
    for (var i = 0; i < limit; i++) {
      if (a.bytes[i] != b.bytes[i]) {
        return a.bytes[i].compareTo(b.bytes[i]);
      }
    }
    return a.bytes.length.compareTo(b.bytes.length);
  }

  /// Complete keyset paging for normal integer/composite/text primary keys,
  /// including all target notes. Text cursors are bound as raw BLOB bytes and
  /// cast to TEXT inside SQLite with the same BINARY comparison as ORDER BY.
  /// If an unrelated legacy composite key has an abnormal storage class,
  /// use bounded, stable ordered offsets for that table under the exclusive
  /// lease instead of coercing, rejecting or skipping its physical value.
  Stream<_Row> _rows(String table, {
    String where = '',
    List<Object?> args = const [],
    required int count,
  }) async* {
    final columns = _tables[table]!;
    final keys = _pk[table]!;
    bool textKey(String k) => _textColumns[table]?.contains(k) == true;
    final integerKey = keys.length == 1 && keys.single == 'id';
    final join = where.isEmpty ? ' WHERE ' : ' AND ';
    var keyset = true;
    if (!integerKey && count > 0) {
      final invalid = keys.map((k) =>
          "typeof(${_quote(k)})!='${textKey(k) ? 'text' : 'integer'}'").join(' OR ');
      keyset = await _count(table, '$where$join($invalid)', args) == 0;
    }
    String tuple(List<String> items) =>
        items.length == 1 ? items.single : '(${items.join(',')})';
    final lhs = tuple(keys.map((k) => textKey(k)
        ? '${_quote(k)} COLLATE BINARY' : _quote(k)).toList());
    final rhs = tuple(keys.map((k) =>
        textKey(k) ? 'CAST(? AS TEXT)' : 'CAST(? AS INTEGER)').toList());
    List<_Cell>? cursor;
    var offset = 0;
    while (offset < count) {
      verify();
      final prior = cursor;
      final keyFilter = keyset && prior != null ? '$join$lhs>$rhs' : '';
      final prefix = ' FROM main.$table$where$keyFilter ORDER BY ${_order[table]} LIMIT ?'
          '${keyset ? '' : ' OFFSET ?'}';
      List<Object?> queryArgs(int limit) => [
        ...args,
        if (keyset && prior != null)
          for (final cell in prior)
            cell.kind == 'integer' ? cell.requireInteger().toString() : cell.bytes,
        limit,
        if (!keyset) offset,
      ];
      var limit = (count-offset).clamp(1,_rowsPerPage).toInt();
      while (true) {
        final size = await _one(
            'SELECT coalesce(sum(sz),0),count(*) FROM (SELECT ${_sizeProjection(columns)}+128 AS sz$prefix)',
            queryArgs(limit));
        final n = _int(size[1]);
        _require(n == Int64(limit), _invalid);
        if (_int(size[0]) <= Int64(_pageLimit)) {
          break;
        }
        if (limit == 1) {
          _reject(_tooLarge);
        }
        limit = (limit ~/ 2).clamp(1,_rowsPerPage).toInt();
      }
      final page = await _query('SELECT ${_projection(columns)}$prefix',queryArgs(limit));
      _require(page.length == limit, _invalid);
      for (final p in page) {
        _require(p.fields.length == columns.length*2, _invalid);
        final row = <String,_Cell>{
          for (final (i,c) in columns.indexed) c:_cell(p.fields[i*2],p.fields[i*2+1]),
        };
        if (keyset) {
          final next = keys.map((k) => row[k]!).toList();
          for (final (i,k) in keys.indexed) {
            _require(next[i].kind == (textKey(k) ? 'text' : 'integer'), _invalid);
          }
          final current = cursor;
          if (current != null) {
            var comparison = 0;
            for (var i = 0; i < keys.length; i++) {
              comparison = _compareKey(next[i], current[i]);
              if (comparison != 0) {
                break;
              }
            }
            _require(comparison > 0, _invalid);
          }
          cursor = next;
        }
        offset++;
        verify();
        yield row;
        verify();
      }
    }
    _require(offset == count, _invalid);
  }

  Future<_Row> _singleRaw(String table, String where, List<Object?> args) async {
    final count = await _count(table,where,args);
    _require(count == 1, _invalid);
    return await _rows(table,where:where,args:args,count:count).single;
  }

  void _equalText(_Cell c, String s) => _require(c.equalsBytes('text',utf8.encode(s)),_invalid);
  void _equalBlob(_Cell c,List<int> b) => _require(c.equalsBytes('blob',b),_invalid);
  void _equalInt(_Cell c,Int64 n) => _require(c.requireInteger()==n,_invalid);
  void _signed32(_Cell c,int value) {
    final n=c.requireInteger();
    _require(n>=Int64(-2147483648)&&n<=Int64(2147483647)&&n==Int64(value),_invalid);
  }

  Future<void> verifyType(nt.Notetype type) async {
    _require(isCoreSortFieldTypeSupported(type), 'This note type is not supported for safe Core sorting.');
    final args=[type.id.toString()];
    final row=await _singleRaw('notetypes',' WHERE id=CAST(? AS INTEGER)',args);
    _equalInt(row['id']!,type.id);
    _equalText(row['name']!,type.name);
    _equalInt(row['mtime_secs']!,type.mtimeSecs);
    _signed32(row['usn']!,type.usn);
    _equalBlob(row['config']!,type.config.writeToBuffer());
    final nameRows=await _query('SELECT id FROM main.notetypes WHERE name=? COLLATE unicase LIMIT 2',[type.name]);
    _require(nameRows.length==1&&_int(nameRows.single.fields.single)==type.id,_invalid);
    final found=await _services.getNotetypeIdByName(type.name);
    verify();
    _require(found.ntid==type.id,_invalid);
    for (final table in ['fields','templates']) {
      final count=await _count(table,' WHERE ntid=CAST(? AS INTEGER)',args);
      _require(count==(table=='fields'?type.fields.length:type.templates.length),_invalid);
      var i=0;
      await for (final r in _rows(table,where:' WHERE ntid=CAST(? AS INTEGER)',args:args,count:count)) {
        _equalInt(r['ntid']!,type.id);
        _equalInt(r['ord']!,Int64(i));
        if (table=='fields') {
          final f=type.fields[i];
          _equalText(r['name']!,f.name);
          _equalBlob(r['config']!,f.config.writeToBuffer());
        } else {
          final t=type.templates[i];
          _equalText(r['name']!,t.name);
          _equalInt(r['mtime_secs']!,t.mtimeSecs);
          _signed32(r['usn']!,t.usn);
          _equalBlob(r['config']!,t.config.writeToBuffer());
        }
        i++;
      }
    }
  }

  Future<bool> _normalize() async {
    final count=await _count('config',' WHERE "KEY"=?',['normalize_note_text']);
    _require(count<=1,_invalid);
    var result=true;
    if (count==1) {
      final row=await _singleRaw('config',' WHERE "KEY"=?',['normalize_note_text']);
      _equalText(row['KEY']!,'normalize_note_text');
      final val=row['val']!;
      if (val.equalsBytes('blob',utf8.encode('false'))) {
        result=false;
      } else {
        _equalBlob(val,utf8.encode('true'));
      }
    }
    // Bound the actual whole-config RPC before materialising it.
    final size=await _one('SELECT coalesce(sum(length(CAST("KEY" AS BLOB))+length(CAST(val AS BLOB))+32),0) FROM main.config');
    _require(_int(size.single)<=Int64(_pageLimit ~/ 6),_tooLarge);
    final config=await _services.getAllConfig();
    verify();
    _require(config.json.length<=_pageLimit,_tooLarge);
    final all=jsonDecode(utf8.decode(config.json,allowMalformed:false));
    _require(all is Map,_invalid);
    final map=all as Map;
    _require((map.containsKey('normalize_note_text')?map['normalize_note_text']:true)==result,_invalid);
    return result;
  }

  Future<String> _strip(String value) async {
    verify();
    final result=await _backend.runServiceMethod(27,0,
        render.StripHtmlRequest(text:value,mode:render.StripHtmlRequest_Mode.PRESERVE_MEDIA_FILENAMES).writeToBuffer());
    verify();
    _require(result.length<=_pageLimit,_tooLarge);
    return generic.String.fromBuffer(result).val;
  }
  Future<List<Int64>> _searchIds(Int64 mid,int count) async {
    // A signed Int64 varint costs at most 10 bytes; conservatively reserve
    // 13 per ID including tag/length overhead plus fixed response overhead.
    _require(count<=(_searchLimit-64)~/13,_tooLarge);
    verify();
    final bytes=await _backend.runServiceMethod(29,2,
        search.SearchRequest(search:'mid:$mid',order:search.SortOrder(none:generic.Empty())).writeToBuffer());
    verify();
    _require(bytes.length<=_searchLimit,_tooLarge);
    final ids=search.SearchResponse.fromBuffer(bytes).ids.toList()..sort();
    _require(ids.length==count,_invalid);
    for(var i=1;i<ids.length;i++){
      _require(ids[i]>ids[i-1],_invalid);
    }
    return ids;
  }

  int _encodedCellBudget(_Cell c) =>
      c.kind == 'text' || c.kind == 'blob' ? c.bytes.length * 2 + 40 : 48;

  int _rowBudget(_Row row) =>
      row.values.fold<int>(128, (sum, c) => sum + _encodedCellBudget(c));

  Future<({String digest, Int64 maxMtime})> _inspectTarget(nt.Notetype type,int selected,
      bool normalize,int count,{required bool post,required int start,required int end}) async {
    progress(post ? 'Confirming notes' : 'Checking notes', 0, count);
    final ids=await _searchIds(type.id,count);
    final digest=_RowHash();
    var maxMtime=Int64.ZERO;
    var i=0;
    await for(final r in _rows('notes',where:' WHERE mid=CAST(? AS INTEGER)',args:[type.id.toString()],count:count)){
      verify();
      final id=r['id']!.requireInteger();
      _require(id==ids[i],_invalid);
      _equalInt(r['mid']!,type.id);
      final mod=r['mod']!.requireInteger();
      _require(mod>=Int64.ZERO&&mod<=Int64(4294967295),_invalid);
      if(mod>maxMtime){
        maxMtime=mod;
      }
      final note=await _services.getNote(id);
      verify();
      _require(note.id==id&&note.notetypeId==type.id&&mod==Int64(note.mtimeSecs)&&
          note.fields.length==type.fields.length,_invalid);
      _signed32(r['usn']!,note.usn);
      _equalText(r['guid']!,note.guid);
      _equalText(r['flds']!,note.fields.join('\x1f'));
      _equalText(r['tags']!,note.tags.isEmpty?'':' ${note.tags.join(' ')} ');
      _require(r['flds']!.requireText().split('\x1f').length==type.fields.length&&
          note.fields.every((v)=>!v.contains('\x1f')&&isCoreNoteFieldUnchanged(v,normalizeText:normalize)),_invalid);
      _require(r['tags']!.requireText()==(note.tags.isEmpty?'':' ${note.tags.join(' ')} '),_invalid);
      r['guid']!.requireText();
      // flags/data are not rewritten by Core's note UPDATE. Preserve their
      // exact storage cells in the digest without decoding irrelevant bytes.
      final cards=await _one('SELECT EXISTS(SELECT 1 FROM main.cards WHERE nid=CAST(? AS INTEGER))',[id.toString()]);
      _require(_int(cards.single)==Int64.ONE,_orphan);
      final first=await _strip(note.fields.first);
      final expected=models.fieldChecksum(first);
      _equalInt(r['csum']!,Int64(expected));
      final oldField=await _strip(note.fields[type.config.sortFieldIdx]);
      final oldCell = r['sfld']!;
      // Both directions matter: Update reads the old value for Undo,
      // and Undo reads the new value for Redo through Core's lossy CAST.
      _require(oldCell.kind != 'real', _undoNumericLimit);
      final oldExpected = await _undoSafeSortValue(oldField);
      _require(oldCell.equalsBytes(oldExpected.kind, oldExpected.bytes), _invalid);
      final current = await _one(
        'SELECT typeof(sfld),sfld COLLATE BINARY = ?,'
        'hex(CAST(sfld AS TEXT)) FROM main.notes WHERE id=CAST(? AS INTEGER)',
        [oldField,id.toString()],
      );
      _require(current.length == 3 &&
          _str(current[0]) == oldCell.kind && _int(current[1]) == Int64.ONE &&
          listEquals(_hex(_str(current[2])), oldCell.bytes), _invalid);
      // Core's actual CAST text must re-bind to precisely the same class and
      // value, including old signed64 decimal values and nonnumeric TEXT.
      final castText = oldCell.kind == 'integer'
          ? oldCell.requireInteger().toString() : oldCell.requireText();
      final rebound = await _undoSafeSortValue(castText);
      _require(oldCell.equalsBytes(rebound.kind, rebound.bytes), _undoNumericLimit);
      final target=selected==type.config.sortFieldIdx?oldField:await _strip(note.fields[selected]);
      final targetCell = target == oldField ? oldExpected : await _undoSafeSortValue(target);
      if (!post) {
        // A changed sfld may be larger than the old value. Reject before the
        // write if even its conservative TEXT representation cannot fit.
        final textBudget = utf8.encode(target).length * 2 + 40;
        final projected = _rowBudget(r) - _encodedCellBudget(oldCell) +
            (textBudget > 48 ? textBudget : 48);
        _require(projected <= _pageLimit, _tooLarge);
      }
      // Hash the proven exact derived storage class/value in both phases,
      // not just the field text and a numeric SQL equality.
      digest.row(r,{'mod','usn','sfld','csum'});
      digest.value(utf8.encode(target));
      digest.value(utf8.encode(targetCell.kind));
      digest.value(targetCell.bytes);
      digest.value(utf8.encode(expected.toString()));
      if(post) {
        _require(note.usn==-1&&mod>=Int64(start~/1000)&&mod<=Int64(end~/1000),_invalid);
      }
      progress(post?'Confirming notes':'Checking notes',++i,count);
    }
    _require(i==count,_invalid);
    return (digest:digest.finish(),maxMtime:maxMtime);
  }

  Future<_Summary> _snapshot(nt.Notetype type,int target,{
    required bool post,required int start,required int end,
  }) async {
    await verifyPhysicalOwner();
    await _verifyUndoEngine();
    await _verifySchema();
    await verifyType(type);
    if (!post) {
      final rawType = await _singleRaw('notetypes', ' WHERE id=CAST(? AS INTEGER)', [type.id.toString()]);
      final updated = nt.Notetype.fromBuffer(type.writeToBuffer());
      if (target == 0) {
        updated.config.clearSortFieldIdx();
      } else {
        updated.config.sortFieldIdx = target;
      }
      final projected = _rowBudget(rawType) - _encodedCellBudget(rawType['config']!) +
          updated.config.writeToBuffer().length * 2 + 40;
      _require(projected <= _pageLimit, _tooLarge);
    }
    final normalize=await _normalize();
    final col=await _singleRaw('col',' WHERE id=1',[]);
    _equalInt(col['ver']!,Int64(18));
    final sync=col['ls']!.requireInteger();
    final colMod=col['mod']!.requireInteger();
    final colSchema=col['scm']!.requireInteger();
    final colUsn=col['usn']!.requireInteger();
    _require(sync>=Int64.ZERO&&colMod>=Int64.ZERO&&colSchema>=Int64.ZERO&&
        colUsn>=Int64(-2147483648)&&colUsn<=Int64(2147483647),_invalid);
    _require(type.mtimeSecs>=Int64.ZERO,_invalid);
    if(post){
      final before=_before??_reject(_invalid);
      _require(colSchema>sync&&colSchema>=before.oldScm&&
          colSchema>=Int64(start)&&colSchema<=Int64(end)&&
          colMod>=before.oldMod&&colMod>=Int64(start)&&colMod<=Int64(end)&&
          type.usn==-1&&type.mtimeSecs>=before.typeMtime&&
          type.mtimeSecs>=Int64(start~/1000)&&type.mtimeSecs<=Int64(end~/1000),_invalid);
    } else {
      final now=DateTime.now().millisecondsSinceEpoch;
      _require(Int64(now)>sync&&Int64(now)>=colMod&&Int64(now)>=colSchema&&
          Int64(now~/1000)>=type.mtimeSecs&&now~/1000<=4294967295,
          'The collection modification time is later than this device clock.');
    }
    final count=await _count('notes',' WHERE mid=CAST(? AS INTEGER)',[type.id.toString()]);
    final targetProof=await _inspectTarget(type,target,normalize,count,post:post,start:start,end:end);
    final counts=<String,int>{};
    var total=0;
    for(final t in _tables.keys){
      final n=await _count(t);
      counts[t]=n;
      total+=n;
    }
    _require(counts['col']==1,_invalid);
    var done=0;
    progress(post?'Confirming collection':'Checking collection',done,total);
    final hashes=<String,String>{};
    for(final t in _tables.keys){
      final hash=_RowHash();
      await for(final r in _rows(t,count:counts[t]!)){
        final skip=<String>{};
        if(t=='notes'&&r['mid']!.integer==type.id){
          skip.addAll(['mod','usn','sfld','csum']);
        } else if(t=='notetypes'&&r['id']!.integer==type.id){
          skip.addAll(['mtime_secs','usn','config']);
        } else if(t=='col'){
          skip.addAll(['mod','scm']);
        }
        hash.row(r,skip);
        progress(post?'Confirming collection':'Checking collection',++done,total);
      }
      hashes[t]=hash.finish();
    }
    return _Summary(hashes,targetProof.digest,count,sync,colMod,colSchema,
        targetProof.maxMtime,type.mtimeSecs,normalize);
  }

  Future<void> capture(nt.Notetype type,int target) async {
    _before=await _snapshot(type,target,post:false,start:0,end:0);
  }
  _Summary? _before;

  void verifyDispatchClock(int now) {
    final prior = _before ?? _reject(_invalid);
    _require(Int64(now)>prior.syncStamp&&Int64(now)>=prior.oldMod&&
        Int64(now)>=prior.oldScm&&Int64(now~/1000)>=prior.maxNoteMtime&&
        Int64(now~/1000)>=prior.typeMtime&&now~/1000<=4294967295,
        'The collection modification time is later than this device clock.');
  }

  Future<void> confirm(nt.Notetype type,int target,int start,int end) async {
    final prior=_before ?? _reject(_invalid);
    final after=await _snapshot(type,target,post:true,start:start,end:end);
    _require(after.noteCount==prior.noteCount&&after.idsAndDerived==prior.idsAndDerived&&
        after.syncStamp==prior.syncStamp&&after.normalizeText==prior.normalizeText&&
        mapEquals(after.tableHashes,prior.tableHashes),_invalid);
  }
}
