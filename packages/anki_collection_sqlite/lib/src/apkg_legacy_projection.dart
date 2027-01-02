// SPDX-License-Identifier: AGPL-3.0-or-later
part of 'collection_sqlite_storage.dart';

// Explicitly narrow stock Basic, unscheduled, single ordinary source deck.
// No source SQL is executed as DDL and no source catalog is migrated.
const _legacyQuestion = '{{Front}}';
const _legacyAnswer = '{{FrontSide}}\n\n<hr id=answer>\n\n{{Back}}';

Never _legacyReject(String reason) =>
    throw FormatException('Legacy APKG: $reason.');

final class _LegacyNumber {
  const _LegacyNumber(this.text);
  final String text;
}

// Decode strings before checking duplicate keys, preserve numeric lexemes,
// and bound recursion and token counts before allocating nested structures.
final class _LegacyJson {
  _LegacyJson(this.source);
  final String source;
  int pos = 0;
  int nodes = 0;
  Never invalid() => _legacyReject('invalid JSON');
  void space() {
    while (pos < source.length &&
        const [9, 10, 13, 32].contains(source.codeUnitAt(pos))) {
      pos++;
    }
  }

  bool take(String token) {
    space();
    if (!source.startsWith(token, pos)) return false;
    pos += token.length;
    return true;
  }

  String string() {
    space();
    if (pos == source.length || source.codeUnitAt(pos) != 34) invalid();
    final start = pos++;
    while (pos < source.length) {
      final unit = source.codeUnitAt(pos++);
      if (unit == 34) {
        final String value;
        try {
          value = jsonDecode(source.substring(start, pos)) as String;
        } on FormatException {
          invalid();
        }
        for (var i = 0; i < value.length; i++) {
          final c = value.codeUnitAt(i);
          if (c >= 0xd800 && c <= 0xdbff) {
            if (++i >= value.length ||
                value.codeUnitAt(i) < 0xdc00 ||
                value.codeUnitAt(i) > 0xdfff) {
              invalid();
            }
          } else if (c >= 0xdc00 && c <= 0xdfff) {
            invalid();
          }
        }
        return value;
      }
      if (unit == 92) {
        if (pos == source.length) invalid();
        pos++;
      } else if (unit < 32) {
        invalid();
      }
    }
    invalid();
  }

  Object? value(int depth) {
    if (depth > 24 || ++nodes > 100000) {
      _legacyReject('JSON complexity limit exceeded');
    }
    space();
    if (pos == source.length) invalid();
    if (source.codeUnitAt(pos) == 34) return string();
    if (take('{')) {
      final m = <String, Object?>{};
      if (!take('}')) {
        do {
          final key = string();
          if (m.containsKey(key)) _legacyReject('duplicate JSON key');
          if (!take(':')) invalid();
          m[key] = value(depth + 1);
        } while (take(','));
        if (!take('}')) invalid();
      }
      return Map<String, Object?>.unmodifiable(m);
    }
    if (take('[')) {
      final a = <Object?>[];
      if (!take(']')) {
        do {
          a.add(value(depth + 1));
        } while (take(','));
        if (!take(']')) invalid();
      }
      return List<Object?>.unmodifiable(a);
    }
    if (take('true')) return true;
    if (take('false')) return false;
    if (take('null')) return null;
    final number = RegExp(
      r'-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?',
    ).matchAsPrefix(source, pos);
    if (number == null || number.group(0)!.length > 64) invalid();
    pos = number.end;
    return _LegacyNumber(number.group(0)!);
  }

  Object? parse() {
    final result = value(0);
    space();
    if (pos != source.length) invalid();
    return result;
  }
}

Map<String, Object?> _legacyMap(Object? value, String reason) {
  if (value is! Map<String, Object?>) _legacyReject(reason);
  return value;
}

List<Object?> _legacyList(Object? value, String reason) {
  if (value is! List<Object?>) _legacyReject(reason);
  return value;
}

bool _legacyEqual(Object? a, Object? b) {
  if (a is _LegacyNumber && b is _LegacyNumber) return a.text == b.text;
  if (a is Map<String, Object?> && b is Map<String, Object?>) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _legacyEqual(a[k], b[k]));
  }
  if (a is List<Object?> && b is List<Object?>) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_legacyEqual(a[i], b[i])) return false;
    }
    return true;
  }
  return a.runtimeType == b.runtimeType && a == b;
}

String _legacyText(Object? bytes) {
  if (bytes is! List<int>) _legacyReject('invalid column values');
  try {
    return utf8.decode(bytes, allowMalformed: false);
  } on FormatException {
    _legacyReject('invalid UTF-8');
  }
}

Int64 _legacyId(Object? value, String reason) {
  if (value is! _LegacyNumber || !RegExp(r'^[1-9][0-9]*$').hasMatch(value.text))
    _legacyReject(reason);
  final parsed = BigInt.tryParse(value.text);
  if (parsed == null || parsed > (BigInt.one << 63) - BigInt.one) {
    _legacyReject(reason);
  }
  return Int64.parseInt(value.text);
}

bool _legacyMetaInteger(Object? value) {
  if (value is! _LegacyNumber ||
      !RegExp(r'^(?:0|-?[1-9][0-9]*)$').hasMatch(value.text))
    return false;
  final n = BigInt.tryParse(value.text);
  return n != null && n >= -(BigInt.one << 63) && n < (BigInt.one << 63);
}

bool _legacyNum(Object? value, int expected) =>
    value is _LegacyNumber && value.text == expected.toString();
void _legacyExactMap(
  Map<String, Object?> actual,
  Map<String, Object?> expected,
  Set<String> variableKeys,
  String reason,
) {
  if (actual.length != expected.length + variableKeys.length ||
      !actual.keys.every(
        (k) => expected.containsKey(k) || variableKeys.contains(k),
      ) ||
      !variableKeys.every(actual.containsKey) ||
      !expected.entries.every(
        (e) =>
            actual.containsKey(e.key) && _legacyEqual(actual[e.key], e.value),
      )) {
    _legacyReject(reason);
  }
}

Map<String, Object?> _legacyExpected(String json) =>
    _legacyMap(_LegacyJson(json).parse(), 'invalid internal template');

const _legacyColumns = <String, List<String>>{
  'col': [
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
  ],
  'notes': [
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
  ],
  'cards': [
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
  ],
  'revlog': [
    'id',
    'cid',
    'usn',
    'ease',
    'ivl',
    'lastIvl',
    'factor',
    'time',
    'type',
  ],
  'graves': ['usn', 'oid', 'type'],
};
const _legacyTextColumns = {
  'col': {'conf', 'models', 'decks', 'dconf', 'tags'},
  'notes': {'guid', 'tags', 'flds', 'data'},
  'cards': {'data'},
};
const _legacyIndexes = {
  'ix_cards_nid': 'cards',
  'ix_cards_sched': 'cards',
  'ix_cards_usn': 'cards',
  'ix_notes_csum': 'notes',
  'ix_notes_usn': 'notes',
  'ix_revlog_cid': 'revlog',
  'ix_revlog_usn': 'revlog',
};
void _legacySchema(CommonDatabase db) {
  if (db
      .select('PRAGMA database_list')
      .any((r) => r['name'] != 'main' && r['name'] != 'temp')) {
    _legacyReject('unsafe schema');
  }
  for (final row in db.select(
    'SELECT type,name,tbl_name FROM main.sqlite_schema',
  )) {
    final name = row['name'] as String;
    final kind = row['type'] as String;
    if (kind == 'table' &&
        (_legacyColumns.containsKey(name) || name == 'sqlite_stat1'))
      continue;
    if (kind == 'index' && _legacyIndexes[name] == row['tbl_name']) {
      final table = _legacyIndexes[name]!;
      final expected = switch (name) {
        'ix_cards_sched' => ['did', 'queue', 'due'],
        'ix_cards_nid' => ['nid'],
        'ix_notes_csum' => ['csum'],
        'ix_revlog_cid' => ['cid'],
        _ => ['usn'],
      };
      final index = db
          .select('PRAGMA main.index_list("$table")')
          .where((i) => i['name'] == name)
          .toList();
      if (index.length != 1 ||
          index.single['origin'] != 'c' ||
          index.single['unique'] != 0 ||
          index.single['partial'] != 0) {
        _legacyReject('unsafe schema');
      }
      final keys = db
          .select('PRAGMA main.index_xinfo("$name")')
          .where((r) => r['key'] == 1)
          .toList();
      if (keys.length != expected.length) _legacyReject('unsafe schema');
      for (final (i, key) in keys.indexed) {
        if (key['name'] != expected[i] ||
            (key['cid'] as int) < 0 ||
            key['coll'] != 'BINARY' ||
            key['desc'] != 0)
          _legacyReject('unsafe schema');
      }
      continue;
    }
    _legacyReject('unsafe schema');
  }
  final tables = db.select('PRAGMA main.table_list');
  for (final row in tables) {
    final name = row['name'] as String;
    if (name == 'sqlite_schema') continue;
    if (name == 'sqlite_stat1') {
      final info = db.select('PRAGMA main.table_xinfo(sqlite_stat1)');
      if (info.length != 3 ||
          info.any((r) => r['hidden'] != 0) ||
          info[0]['name'] != 'tbl' ||
          info[1]['name'] != 'idx' ||
          info[2]['name'] != 'stat')
        _legacyReject('unsafe schema');
    }
    if (row['type'] != 'table' ||
        (!_legacyColumns.containsKey(name) && name != 'sqlite_stat1') ||
        row['wr'] != 0 ||
        row['strict'] != 0)
      _legacyReject('unsafe schema');
  }
  for (final entry in _legacyColumns.entries) {
    final ordinary = tables.where(
      (r) => r['name'] == entry.key && r['type'] == 'table',
    );
    if (ordinary.length != 1) _legacyReject('unsafe schema');
    final table = entry.key;
    final columns = db.select('PRAGMA main.table_xinfo("$table")');
    if (columns.length != entry.value.length) _legacyReject('unsafe schema');
    for (final (i, column) in columns.indexed) {
      final name = entry.value[i];
      final isText = _legacyTextColumns[table]?.contains(name) ?? false;
      if (column['name'] != name ||
          column['hidden'] != 0 ||
          (column['type'] as String).toLowerCase() !=
              (isText ? 'text' : 'integer') ||
          column['dflt_value'] != null ||
          column['pk'] != (name == 'id' && i == 0 ? 1 : 0) ||
          column['notnull'] != (name == 'id' && i == 0 ? 0 : 1)) {
        _legacyReject('unsafe schema');
      }
    }
  }
  if ((db
              .select('SELECT COUNT(*) FROM main.notes NOT INDEXED')
              .single
              .columnAt(0)
          as int) >
      100000)
    _legacyReject('note count exceeds 100000');
  if ((db
              .select('SELECT COUNT(*) FROM main.cards NOT INDEXED')
              .single
              .columnAt(0)
          as int) >
      200000)
    _legacyReject('card count exceeds 200000');
  for (final entry in _legacyColumns.entries) {
    final table = entry.key;
    for (final name in entry.value) {
      final isText = _legacyTextColumns[table]?.contains(name) ?? false;
      if (table == 'notes' && name == 'sfld') {
        if (db
            .select(
              "SELECT 1 FROM main.notes NOT INDEXED WHERE typeof(sfld) NOT IN ('text','integer') LIMIT 1",
            )
            .isNotEmpty) {
          _legacyReject('invalid column values');
        }
        continue;
      }
      if (db.select(
        'SELECT 1 FROM main."$table" NOT INDEXED WHERE typeof("$name") != ? LIMIT 1',
        [isText ? 'text' : 'integer'],
      ).isNotEmpty) {
        _legacyReject('invalid column values');
      }
    }
  }
}

void _legacyStockModel(Map<String, Object?> model, Int64 id) {
  if (_legacyId(model['id'], 'invalid model ID') != id) {
    _legacyReject('invalid model ID');
  }
  if (!_legacyNum(model['type'], 0))
    _legacyReject('unsupported note type kind');
  final fields = _legacyList(model['flds'], 'invalid field catalog');
  final templates = _legacyList(model['tmpls'], 'invalid template catalog');
  if (fields.length != 2) _legacyReject('unsupported Basic fields');
  if (templates.length != 1) _legacyReject('unsupported Basic templates');
  final fieldIds = <String>{};
  for (final (index, raw) in fields.indexed) {
    final field = _legacyMap(raw, 'invalid field catalog');
    if (!_legacyNum(field['ord'], index))
      _legacyReject('invalid field ordinal');
    if (!_legacyMetaInteger(field['id']) ||
        _legacyNum(field['id'], 0) ||
        !fieldIds.add((field['id'] as _LegacyNumber).text)) {
      _legacyReject('invalid field identity');
    }
    _legacyExactMap(
      field,
      _legacyExpected(
        jsonEncode({
          'name': index == 0 ? 'Front' : 'Back',
          'ord': index,
          'sticky': false,
          'rtl': false,
          'font': 'Arial',
          'size': 20,
          'description': '',
          'plainText': false,
          'collapsed': false,
          'excludeFromSearch': false,
          'tag': null,
          'preventDeletion': false,
        }),
      ),
      {'id'},
      'unsupported Basic field configuration',
    );
  }
  final template = _legacyMap(templates.single, 'invalid template catalog');
  if (!_legacyNum(template['ord'], 0))
    _legacyReject('invalid template ordinal');
  if (template['qfmt'] != _legacyQuestion ||
      template['afmt'] != _legacyAnswer) {
    _legacyReject('incompatible template format');
  }
  if (!_legacyMetaInteger(template['id']) || _legacyNum(template['id'], 0)) {
    _legacyReject('invalid template identity');
  }
  _legacyExactMap(
    template,
    _legacyExpected(
      jsonEncode({
        'name': 'Card 1',
        'ord': 0,
        'qfmt': _legacyQuestion,
        'afmt': _legacyAnswer,
        'bqfmt': '',
        'bafmt': '',
        'did': null,
        'bfont': '',
        'bsize': 0,
      }),
    ),
    {'id'},
    'unsupported Basic template configuration',
  );
  if (!_legacyMetaInteger(model['mod']) || !_legacyMetaInteger(model['usn'])) {
    _legacyReject('invalid model metadata');
  }
  _legacyExactMap(
    model,
    _legacyExpected(
      jsonEncode({
        'name': 'Basic',
        'type': 0,
        'sortf': 0,
        'did': null,
        'css': Notetype.defaultCss,
        'latexPre': Notetype.defaultLatexHeader,
        'latexPost': Notetype.defaultLatexFooter,
        'latexsvg': false,
        'req': [
          [
            0,
            'any',
            [0],
          ],
        ],
        'originalStockKind': 1,
      }),
    ),
    {'id', 'mod', 'usn', 'flds', 'tmpls'},
    'unsupported Basic model configuration',
  );
}

void _legacyStockDeck(Map<String, Object?> deck, Int64 id) {
  if (_legacyId(deck['id'], 'invalid deck ID') != id ||
      !_legacyMetaInteger(deck['mod']) ||
      !_legacyMetaInteger(deck['usn']) ||
      deck['name'] is! String ||
      (deck['name'] as String).isEmpty ||
      utf8.encode(deck['name'] as String).length > 256 ||
      !_legacyNum(deck['dyn'], 0) ||
      !_legacyNum(deck['conf'], 1) ||
      deck['collapsed'] is! bool ||
      deck['browserCollapsed'] is! bool) {
    _legacyReject('unsupported source deck configuration');
  }
  // Core NormalDeckSchema11 serializes all five Option fields as null;
  // the Dart trusted downgrade omits them. No non-null override is admitted.
  const optional = {
    'reviewLimit',
    'newLimit',
    'reviewLimitToday',
    'newLimitToday',
    'desiredRetention',
  };
  if (optional.any((key) => deck.containsKey(key) && deck[key] != null)) {
    _legacyReject('unsupported source deck configuration');
  }
  final ordinary = {
    for (final e in deck.entries)
      if (!optional.contains(e.key)) e.key: e.value,
  };
  _legacyExactMap(
    ordinary,
    _legacyExpected(
      '{"lrnToday":[0,0],"revToday":[0,0],"newToday":[0,0],"timeToday":[0,0],"dyn":0,"conf":1,"extendNew":0,"extendRev":0,"desc":""}',
    ),
    {'id', 'name', 'mod', 'usn', 'collapsed', 'browserCollapsed'},
    'unsupported source deck configuration',
  );
}

// Exact observed stock preset. Its contents are never copied to the target;
// accepting a changed or unrecognized scheduler contract is not yet supported.
const _legacyDefaultPreset =
    r'''{"id":1,"name":"Default","maxTaken":60,"autoplay":true,"timer":0,"replayq":true,"new":{"bury":false,"delays":[1.0,10.0],"initialFactor":2500,"ints":[1,4,0],"order":1,"perDay":20},"rev":{"bury":false,"ease4":1.2999999523162842,"ivlFct":1.0,"maxIvl":36500,"perDay":200,"hardFactor":1.2000000476837158},"lapse":{"delays":[10.0],"leechAction":1,"leechFails":8,"minInt":1,"mult":0.0},"dyn":false,"newMix":0,"newPerDayMinimum":0,"interdayLearningMix":0,"reviewOrder":0,"newSortOrder":0,"newGatherPriority":0,"buryInterdayLearning":false,"fsrsWeights":[],"fsrsParams5":[],"fsrsParams6":[],"desiredRetention":0.8999999761581421,"ignoreRevlogsBeforeDate":"","easyDaysPercentages":[1.0,1.0,1.0,1.0,1.0,1.0,1.0],"stopTimerOnAnswer":false,"secondsToShowQuestion":0.0,"secondsToShowAnswer":0.0,"questionAction":0,"answerAction":0,"waitForAudio":true,"sm2Retention":0.8999999761581421,"weightSearch":""}''';

// Only source-derived initial config keys. The Core builder calls
// schema11_config_as_string(), adds its first stock model ID, and export
// sets/removes creationOffset. No config value is ever copied to destination.
void _legacyCollectionConfig(Map<String, Object?> config) {
  final defaults = _legacyExpected(
    '{"activeDecks":[1],"curDeck":1,"newSpread":0,"collapseTime":1200,"timeLim":0,"estTimes":true,"dueCounts":true,"nextPos":1,"sortType":"noteFld","sortBackwards":false,"addToCur":true,"dayLearnFirst":false,"schedVer":2,"sched2021":true}',
  );
  for (final e in config.entries) {
    if (e.key == 'creationOffset') {
      if (e.value == null) continue;
      if (!_legacyMetaInteger(e.value))
        _legacyReject('unsupported collection configuration');
      final offset = BigInt.parse((e.value as _LegacyNumber).text);
      if (offset < BigInt.from(-1440) || offset > BigInt.from(1440)) {
        _legacyReject('unsupported collection configuration');
      }
    } else if (e.key == 'curModel') {
      if (e.value != null)
        _legacyId(e.value, 'unsupported collection configuration');
    } else if (!defaults.containsKey(e.key) ||
        !_legacyEqual(e.value, defaults[e.key])) {
      _legacyReject('unsupported collection configuration');
    }
  }
}

void _legacyTagRegistry(Map<String, Object?> tags) {
  if (tags.length > _maxApkgTags) _legacyReject('tag count exceeds 500000');
  final seen = <String>{};
  for (final e in tags.entries) {
    if (e.key.isEmpty ||
        e.key.contains('\u0000') ||
        RegExp(r'\s').hasMatch(e.key) ||
        utf8.encode(e.key).length > 1024 ||
        !_legacyMetaInteger(e.value) ||
        !seen.add(unicodeCaseFold(e.key)))
      _legacyReject('invalid source tag registry');
    final usn = BigInt.parse((e.value as _LegacyNumber).text);
    if (usn < -(BigInt.one << 31) || usn >= (BigInt.one << 31)) {
      _legacyReject('invalid source tag registry');
    }
  }
}

// These paths are actual f32 fields in pinned deckconfig/schema11.rs. Every
// other field still uses exact JSON type/number lexemes, especially IDs.
Map<String, Object?> _legacyCanonicalPreset(Map<String, Object?> preset) {
  final expected = _legacyExpected(_legacyDefaultPreset);
  final copy = Map<String, Object?>.of(preset);
  Object? canonical(Object? actual, Object? stock) {
    if (actual is! _LegacyNumber || stock is! _LegacyNumber) {
      _legacyReject('unsupported source preset');
    }
    final a = double.tryParse(actual.text), b = double.tryParse(stock.text);
    if (a == null ||
        b == null ||
        !a.isFinite ||
        !b.isFinite ||
        a < 0 ||
        a > 36500 ||
        b < 0 ||
        b > 36500) {
      _legacyReject('unsupported source preset');
    }
    final left = ByteData(4)..setFloat32(0, a);
    final right = ByteData(4)..setFloat32(0, b);
    if (left.getUint32(0) != right.getUint32(0))
      _legacyReject('unsupported source preset');
    return stock;
  }

  Object? canonicalList(Object? a, Object? b) {
    final actual = _legacyList(a, 'unsupported source preset');
    final stock = _legacyList(b, 'unsupported source preset');
    if (actual.length != stock.length)
      _legacyReject('unsupported source preset');
    return [
      for (var i = 0; i < actual.length; i++) canonical(actual[i], stock[i]),
    ];
  }

  for (final k in [
    'desiredRetention',
    'sm2Retention',
    'secondsToShowQuestion',
    'secondsToShowAnswer',
  ]) {
    copy[k] = canonical(copy[k], expected[k]);
  }
  for (final k in [
    'fsrsWeights',
    'fsrsParams5',
    'fsrsParams6',
    'easyDaysPercentages',
  ]) {
    copy[k] = canonicalList(copy[k], expected[k]);
  }
  for (final (k, scalars, arrays) in [
    ('new', <String>[], ['delays']),
    ('rev', ['ease4', 'ivlFct', 'hardFactor'], <String>[]),
    ('lapse', ['mult'], ['delays']),
  ]) {
    final actual = Map<String, Object?>.of(
      _legacyMap(copy[k], 'unsupported source preset'),
    );
    final stock = _legacyMap(expected[k], 'unsupported source preset');
    for (final field in scalars) {
      actual[field] = canonical(actual[field], stock[field]);
    }
    for (final field in arrays) {
      actual[field] = canonicalList(actual[field], stock[field]);
    }
    copy[k] = actual;
  }
  return copy;
}

// First legacy scope is intentionally media-free, plain text. Use the actual
// production export reference extractor, plus reject raw/decoded markup and
// incomplete directives rather than allowing an unrecognized dangling URL.
void _legacyNoMedia(String field) {
  final decoded = decodeAnkiHtmlEntities(field);
  final directive = RegExp(
    r'\[(?:sound:|latex\]|\$\]|\$\$\])',
    caseSensitive: false,
  );
  // Refuse markup before running the existing extractor; do not expose its
  // HTML regex to untrusted hostile markup in this plain-text-only path.
  if (field.contains('<') ||
      decoded.contains('<') ||
      directive.hasMatch(field) ||
      directive.hasMatch(decoded)) {
    _legacyReject('media or markup references are unsupported');
  }
  final references = <String>{};
  _collectApkgMediaReferences(field, references);
  _collectApkgMediaReferences(decoded, references);
  if (references.isNotEmpty)
    _legacyReject('media or markup references are unsupported');
}

Int64 _legacySqlId(Object? raw, String reason) {
  // Every caller SELECTs CAST(id AS TEXT), after source typeof validation,
  // so the browser never narrows a SQLite i64 through a JS number.
  if (raw is! String) _legacyReject(reason);
  return _legacyId(_LegacyNumber(raw), reason);
}

_ApkgSnapshot _readLegacyApkgSnapshot(CommonDatabase db) {
  _legacySchema(db);
  if (db.select('SELECT 1 FROM main.revlog NOT INDEXED LIMIT 1').isNotEmpty) {
    _legacyReject('review history is unsupported');
  }
  if (db.select('SELECT 1 FROM main.graves NOT INDEXED LIMIT 1').isNotEmpty) {
    _legacyReject('source graves are unsupported');
  }
  if (db
          .select(
            'SELECT 1 FROM main.col NOT INDEXED WHERE length(CAST(models AS BLOB))>1048576 OR length(CAST(decks AS BLOB))>1048576 OR length(CAST(dconf AS BLOB))>1048576 OR length(CAST(conf AS BLOB))>1048576 OR length(CAST(tags AS BLOB))>1048576 LIMIT 1',
          )
          .isNotEmpty ||
      db
          .select(
            'SELECT 1 FROM main.notes NOT INDEXED WHERE length(CAST(guid AS BLOB))>256 OR length(CAST(tags AS BLOB))>65536 OR length(CAST(flds AS BLOB))>1048576 OR length(CAST(data AS BLOB))>1048576 LIMIT 1',
          )
          .isNotEmpty ||
      db
          .select(
            'SELECT 1 FROM main.cards NOT INDEXED WHERE length(CAST(data AS BLOB))>1048576 LIMIT 1',
          )
          .isNotEmpty) {
    _legacyReject('catalog or row size limit exceeded');
  }
  final col = db.select(
    'SELECT id,ver,CAST(models AS BLOB) AS models,CAST(decks AS BLOB) AS decks,CAST(dconf AS BLOB) AS dconf,CAST(conf AS BLOB) AS conf,CAST(tags AS BLOB) AS tags FROM main.col NOT INDEXED LIMIT 2',
  );
  if (col.length != 1 || col.single['id'] != 1 || col.single['ver'] != 11) {
    _legacyReject('unsupported database version');
  }
  Map<String, Object?> catalog(String key) => _legacyMap(
    _LegacyJson(_legacyText(col.single[key])).parse(),
    'invalid JSON catalog',
  );
  final models = catalog('models');
  if (models.length > 100) _legacyReject('note type count exceeds 100');
  var fields = 0;
  var templates = 0;
  for (final raw in models.values) {
    final model = _legacyMap(raw, 'invalid model catalog');
    fields += _legacyList(model['flds'], 'invalid field catalog').length;
    templates += _legacyList(model['tmpls'], 'invalid template catalog').length;
  }
  if (fields > 200) _legacyReject('field count exceeds 200');
  if (templates > 200) _legacyReject('template count exceeds 200');
  if (models.length != 1)
    _legacyReject('only one stock Basic model is supported');
  final modelEntry = models.entries.single;
  final modelId = _legacyId(_LegacyNumber(modelEntry.key), 'invalid model ID');
  _legacyStockModel(
    _legacyMap(modelEntry.value, 'invalid model catalog'),
    modelId,
  );
  _legacyCollectionConfig(catalog('conf'));
  _legacyTagRegistry(catalog('tags'));
  final presets = catalog('dconf');
  if (presets.length != 1 || !presets.containsKey('1')) {
    _legacyReject('unsupported source preset');
  }
  final preset = _legacyMap(presets['1'], 'unsupported source preset');
  if (!_legacyMetaInteger(preset['mod']) ||
      !_legacyMetaInteger(preset['usn'])) {
    _legacyReject('unsupported source preset');
  }
  // Float32 fields can have either Core's shortest decimal or Dart's widened
  // decimal. Only the same finite f32 bits are allowed, not arbitrary numbers.
  final canonicalPreset = _legacyCanonicalPreset(preset);
  _legacyExactMap(canonicalPreset, _legacyExpected(_legacyDefaultPreset), {
    'mod',
    'usn',
  }, 'unsupported source preset');
  if (db
      .select(
        'SELECT 1 FROM main.cards NOT INDEXED WHERE odid!=0 OR odue!=0 LIMIT 1',
      )
      .isNotEmpty) {
    _legacyReject('filtered card origin is unsupported');
  }
  if (db
      .select(
        "SELECT 1 FROM main.cards NOT INDEXED WHERE type!=0 OR queue!=0 OR due<0 OR ivl!=0 OR factor!=0 OR reps!=0 OR lapses!=0 OR left!=0 OR flags!=0 OR data NOT IN ('','{}') LIMIT 1",
      )
      .isNotEmpty) {
    _legacyReject('non-new scheduling is unsupported');
  }
  final sourceDids = db.select(
    'SELECT DISTINCT CAST(did AS TEXT) FROM main.cards NOT INDEXED LIMIT 2',
  );
  if (sourceDids.length > 1)
    _legacyReject('multiple source decks are unsupported');
  if (sourceDids.isEmpty) _legacyReject('source has no ordinary cards');
  final sourceDid = _legacySqlId(
    sourceDids.single.columnAt(0),
    'invalid deck ID',
  );
  final decks = catalog('decks');
  if (decks.isEmpty || decks.length > 2)
    _legacyReject('unsupported source deck catalog');
  for (final entry in decks.entries) {
    final id = _legacyId(_LegacyNumber(entry.key), 'invalid deck ID');
    final deck = _legacyMap(entry.value, 'unsupported source deck catalog');
    _legacyStockDeck(deck, id);
    if (id != sourceDid && (id != Int64.ONE || deck['name'] != 'Default')) {
      _legacyReject('unsupported source deck catalog');
    }
  }
  if (!decks.containsKey(sourceDid.toString()))
    _legacyReject('missing source deck');
  final tomorrow = Int64(DateTime.now().millisecondsSinceEpoch + 86400000);
  final notes = <_ApkgSourceNote>[];
  final noteIds = <Int64>{};
  final guids = <String>{};
  var totalTags = 0;
  for (final row in db.select(
    'SELECT CAST(id AS TEXT) AS id,CAST(mid AS TEXT) AS mid,CAST(guid AS BLOB) AS guid,CAST(tags AS BLOB) AS tags,CAST(flds AS BLOB) AS flds,flags,CAST(data AS BLOB) AS data FROM main.notes NOT INDEXED ORDER BY id LIMIT 100001',
  )) {
    final id = _legacySqlId(row['id'], 'invalid note ID');
    if (id > tomorrow) _legacyReject('source note or card ID exceeds tomorrow');
    if (!noteIds.add(id)) _legacyReject('duplicate note ID');
    if (row['mid'] != modelId.toString())
      _legacyReject('missing model reference');
    final guid = _legacyText(row['guid']);
    if (guid.isEmpty || guid.contains('\u0000')) _legacyReject('invalid GUID');
    if (!guids.add(guid)) _legacyReject('duplicate source GUID');
    if (row['flags'] != 0 || _legacyText(row['data']).isNotEmpty) {
      _legacyReject('unsupported note metadata');
    }
    final value = _legacyText(row['flds']);
    if (value.contains('\u0000')) _legacyReject('invalid field values');
    final fieldValues = _splitApkgFields(value, 2);
    for (final field in fieldValues) {
      _legacyNoMedia(field);
    }
    if (fieldIsEmpty(fieldValues.first))
      _legacyReject('Basic question is empty');
    final rawTags = _legacyText(row['tags']);
    if (rawTags.contains('\u0000')) _legacyReject('invalid tag values');
    final tags = _splitApkgTags(rawTags);
    totalTags += tags.length;
    if (totalTags > _maxApkgTags) _legacyReject('tag count exceeds 500000');
    notes.add(
      _ApkgSourceNote(
        id,
        modelId,
        guid,
        List.unmodifiable(tags),
        List.unmodifiable(fieldValues),
      ),
    );
  }
  final cardIds = <Int64>{};
  final covered = <Int64>{};
  for (final row in db.select(
    'SELECT CAST(id AS TEXT) AS id,CAST(nid AS TEXT) AS nid,CAST(did AS TEXT) AS did,ord FROM main.cards NOT INDEXED LIMIT 200001',
  )) {
    final cardId = _legacySqlId(row['id'], 'invalid card ID');
    if (cardId > tomorrow)
      _legacyReject('source note or card ID exceeds tomorrow');
    if (!cardIds.add(cardId)) _legacyReject('duplicate card ID');
    final nid = _legacySqlId(row['nid'], 'invalid card reference');
    if (!noteIds.contains(nid) ||
        !covered.add(nid) ||
        row['did'] != sourceDid.toString() ||
        row['ord'] != 0) {
      _legacyReject('invalid card reference');
    }
  }
  if (covered.length != notes.length) _legacyReject('invalid card reference');
  final cfg = protoNotetype.Notetype_Config(
    kind: protoNotetype.Notetype_Config_Kind.KIND_NORMAL,
  );
  final tmpl = protoNotetype.Notetype_Template_Config(
    qFormat: _legacyQuestion,
    aFormat: _legacyAnswer,
  );
  cfg.freeze();
  tmpl.freeze();
  final type = _ApkgType.legacy(
    modelId,
    'Basic',
    cfg,
    ['Front', 'Back'],
    [tmpl],
  );
  return _ApkgSnapshot(
    List.unmodifiable([type]),
    List.unmodifiable(notes),
    null,
  );
}

// Tiny admission capture only: no catalog scan/serialization at Legacy2
// wrapper decode. Scalar total_changes catches same-handle commits, rollbacks
// and ABA; data_version catches other-connection commits. Not a cross-process
// CAS. Full wire receipt is captured only after genuine V11 identification.
final class _LegacyApkgEntry {
  _LegacyApkgEntry(
    this.owner,
    this.database,
    this.deckId,
    this.generation,
    this.step,
    this.dataVersion,
    this.totalChanges,
  );
  final CollectionSqliteStorage owner;
  final CommonDatabase database;
  final Int64 deckId;
  final int generation, step;
  final String dataVersion, totalChanges;

  static _LegacyApkgEntry? capture(
    CollectionSqliteStorage storage,
    Int64 deckId,
  ) {
    if (storage._closing ||
        storage._connectionClosed ||
        storage._closed ||
        !storage._database.autocommit)
      return null;
    final db = storage._database;
    return _LegacyApkgEntry(
      storage,
      db,
      deckId,
      storage.collectionUndoGeneration,
      storage.collectionUndoLastStep,
      db.select('PRAGMA main.data_version').single.columnAt(0).toString(),
      db
          .select('SELECT CAST(total_changes() AS TEXT)')
          .single
          .columnAt(0)
          .toString(),
    );
  }

  bool same(CollectionSqliteStorage storage, {bool requireAutocommit = false}) {
    if (!identical(owner, storage) ||
        !identical(database, storage._database) ||
        storage._closing ||
        storage._connectionClosed ||
        storage._closed ||
        (requireAutocommit && !database.autocommit))
      return false;
    return storage.collectionUndoGeneration == generation &&
        storage.collectionUndoLastStep == step &&
        database
                .select('PRAGMA main.data_version')
                .single
                .columnAt(0)
                .toString() ==
            dataVersion &&
        database
                .select('SELECT CAST(total_changes() AS TEXT)')
                .single
                .columnAt(0)
                .toString() ==
            totalChanges;
  }
}

// Entry-time owner and full, bounded catalog/selected deck/preset receipt.
// No source IDs, target preferences, or catalog rows are written here.
final class _LegacyApkgTargetReceipt {
  _LegacyApkgTargetReceipt(this.entry, this.token, this.basicId);
  final _LegacyApkgEntry entry;
  CollectionSqliteStorage get owner => entry.owner;
  CommonDatabase get database => entry.database;
  Int64 get deckId => entry.deckId;
  final String token;
  final Int64 basicId;

  static _LegacyApkgTargetReceipt? capture(_LegacyApkgEntry? entry) {
    if (entry == null) return null;
    final storage = entry.owner;
    final deckId = entry.deckId;
    if (!entry.same(storage, requireAutocommit: true)) return null;
    final deck = storage._deckStorage.getDeck(deckId);
    if (deck?.configId == null) return null;
    final basics = storage._database.select(
      'SELECT CAST(id AS TEXT) FROM main.notetypes WHERE name COLLATE BINARY=? LIMIT 2',
      ['Basic'],
    );
    if (basics.length != 1) return null;
    final basicId = _legacySqlId(
      basics.single.columnAt(0),
      'invalid destination model ID',
    );
    final token = _token(storage, deckId, deck!.configId!);
    if (!entry.same(storage, requireAutocommit: true)) return null;
    return _LegacyApkgTargetReceipt(entry, token, basicId);
  }

  static String _token(
    CollectionSqliteStorage storage,
    Int64 deckId,
    Int64 presetId,
  ) {
    final db = storage._database;
    // Read actual wire BLOBs, not reserialized protobuf or stale model objects.
    List<Object?> rows(String sql, List<Object?> params) => [
      for (final row in db.select(sql, params))
        [
          for (final v in row.values)
            if (v is List<int>)
              ['blob', base64.encode(v)]
            else if (v is int || v is Int64 || v is BigInt)
              ['integer', v.toString()]
            else if (v is String)
              ['text', v]
            else
              _legacyReject('invalid destination catalog values'),
        ],
    ];
    for (final (table, limit) in [
      ('notetypes', 100),
      ('fields', 200),
      ('templates', 200),
    ]) {
      if ((db.select('SELECT COUNT(*) FROM main."$table"').single.columnAt(0)
              as int) >
          limit) {
        _legacyReject('destination catalog exceeds the supported limit');
      }
      if (db
          .select(
            'SELECT 1 FROM main."$table" WHERE length(CAST(name AS BLOB))>256 OR length(CAST(config AS BLOB))>1048576 LIMIT 1',
          )
          .isNotEmpty) {
        _legacyReject('destination catalog exceeds the supported limit');
      }
    }
    final totalSize =
        db
                .select(
                  'SELECT (SELECT coalesce(sum(length(config)+length(CAST(name AS BLOB))),0) FROM main.notetypes)+(SELECT coalesce(sum(length(config)+length(CAST(name AS BLOB))),0) FROM main.fields)+(SELECT coalesce(sum(length(config)+length(CAST(name AS BLOB))),0) FROM main.templates)',
                )
                .single
                .columnAt(0)
            as int;
    if (totalSize > 16 * 1024 * 1024 ||
        db.select(
          'SELECT 1 FROM main.decks WHERE id=? AND (length(common)>1048576 OR length(kind)>1048576 OR length(CAST(name AS BLOB))>256)',
          [_toSqlInt64(deckId)],
        ).isNotEmpty ||
        db.select(
          'SELECT 1 FROM main.deck_config WHERE id=? AND (length(config)>1048576 OR length(CAST(name AS BLOB))>256)',
          [_toSqlInt64(presetId)],
        ).isNotEmpty ||
        db
            .select(
              "SELECT 1 FROM main.config WHERE KEY IN ('normalize_note_text','normalizeNoteText') AND length(val)>1048576",
            )
            .isNotEmpty) {
      _legacyReject('destination catalog exceeds the supported limit');
    }
    final deck = rows(
      'SELECT typeof(id),CAST(id AS TEXT),name,typeof(mtime_secs),CAST(mtime_secs AS TEXT),typeof(usn),CAST(usn AS TEXT),common,kind FROM main.decks WHERE id=?',
      [_toSqlInt64(deckId)],
    );
    final preset = rows(
      'SELECT typeof(id),CAST(id AS TEXT),name,typeof(mtime_secs),CAST(mtime_secs AS TEXT),typeof(usn),CAST(usn AS TEXT),config FROM main.deck_config WHERE id=?',
      [_toSqlInt64(presetId)],
    );
    if (deck.length != 1 || preset.length != 1)
      _legacyReject('destination deck or preset changed');
    return jsonEncode([
      deck,
      preset,
      rows(
        'SELECT typeof(id),CAST(id AS TEXT),name,typeof(mtime_secs),CAST(mtime_secs AS TEXT),typeof(usn),CAST(usn AS TEXT),config FROM main.notetypes ORDER BY id',
        [],
      ),
      rows(
        'SELECT typeof(ntid),CAST(ntid AS TEXT),typeof(ord),CAST(ord AS TEXT),name,config FROM main.fields ORDER BY ntid,ord',
        [],
      ),
      rows(
        'SELECT typeof(ntid),CAST(ntid AS TEXT),typeof(ord),CAST(ord AS TEXT),name,typeof(mtime_secs),CAST(mtime_secs AS TEXT),typeof(usn),CAST(usn AS TEXT),config FROM main.templates ORDER BY ntid,ord',
        [],
      ),
      rows(
        "SELECT KEY,typeof(usn),CAST(usn AS TEXT),typeof(mtime_secs),CAST(mtime_secs AS TEXT),val FROM main.config WHERE KEY IN ('normalize_note_text','normalizeNoteText') ORDER BY KEY",
        [],
      ),
    ]);
  }

  Future<void> validate(
    CollectionSqliteStorage storage,
    List<Note> notes,
    _ApkgSnapshot snapshot,
  ) async {
    if (!identical(owner, storage) ||
        !identical(database, storage._database) ||
        storage._closing ||
        storage._connectionClosed ||
        storage._closed) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination owner or catalog changed.',
      );
    }
    final deck = storage._deckStorage.getDeck(deckId);
    final presetId = deck?.configId;
    if (presetId == null || _token(storage, deckId, presetId) != token) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination deck or catalog changed.',
      );
    }
    final db = storage._database;
    final deckValue = _toSqlInt64(deckId);
    if (db.select('SELECT 1 FROM main.cards WHERE did=? OR odid=? LIMIT 1', [
      deckValue,
      deckValue,
    ]).isNotEmpty) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination target is occupied.',
      );
    }
    if (db
            .select(
              'SELECT 1 FROM main.cards c LEFT JOIN main.notes n ON n.id=c.nid WHERE n.id IS NULL LIMIT 1',
            )
            .isNotEmpty ||
        db
            .select(
              'SELECT 1 FROM main.notes n LEFT JOIN main.notetypes t ON t.id=n.mid WHERE t.id IS NULL OR NOT EXISTS(SELECT 1 FROM main.cards c WHERE c.nid=n.id) LIMIT 1',
            )
            .isNotEmpty) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: ambiguous destination references.',
      );
    }
    final allGuids = notes.map((n) => n.guid).toSet();
    if ((db.select('SELECT COUNT(*) FROM main.notes').single.columnAt(0)
                as int) >
            200000 ||
        db
            .select(
              "SELECT 1 FROM main.notes WHERE typeof(guid)!='text' OR length(CAST(guid AS BLOB))>256 LIMIT 1",
            )
            .isNotEmpty) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination GUID scan exceeds supported limit.',
      );
    }
    for (final row in db.select(
      'SELECT CAST(guid AS BLOB) FROM main.notes NOT INDEXED LIMIT 200001',
    )) {
      if (allGuids.contains(_legacyText(row.columnAt(0)))) {
        throw const CollectionApkgImportRejectedException(
          'Legacy APKG: destination GUID already exists.',
        );
      }
    }
    if (!entry.same(storage)) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination owner or catalog changed.',
      );
    }
    final matching = await storage._compatibleApkgNotes(snapshot);
    if (matching.length != notes.length ||
        matching.any((n) => n.notetypeId != basicId)) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination compatible Basic changed.',
      );
    }
    final ids = await storage.getAllNotetypeIds();
    final models = await storage.getNotetypesByIds(ids);
    final candidates = models.where((t) => t.name == 'Basic').toList();
    if (candidates.length != 1 ||
        notes.any((n) => n.notetypeId != candidates.single.id.value)) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination compatible Basic changed.',
      );
    }
    final target = candidates.single;
    final normal = target.config;
    if (target.isCloze ||
        normal.kind != protoNotetype.Notetype_Config_Kind.KIND_NORMAL ||
        normal.originalStockKind !=
            protoNotetype
                .StockNotetype_OriginalStockKind
                .ORIGINAL_STOCK_KIND_BASIC ||
        normal.sortFieldIdx != 0 ||
        normal.targetDeckIdUnused != Int64.ZERO ||
        normal.css != Notetype.defaultCss ||
        normal.latexPre != Notetype.defaultLatexHeader ||
        normal.latexPost != Notetype.defaultLatexFooter ||
        normal.latexSvg ||
        normal.hasOriginalId() ||
        normal.other.isNotEmpty ||
        !normal.unknownFields.isEmpty ||
        normal.reqs.length != 1 ||
        normal.reqs.single.cardOrd != 0 ||
        normal.reqs.single.kind !=
            protoNotetype.Notetype_Config_CardRequirement_Kind.KIND_ANY ||
        normal.reqs.single.fieldOrds.length != 1 ||
        normal.reqs.single.fieldOrds.single != 0 ||
        !normal.reqs.single.unknownFields.isEmpty ||
        target.fields.length != 2 ||
        target.templates.length != 1) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination Basic configuration is unsupported.',
      );
    }
    for (final (i, field) in target.fields.indexed) {
      final f = field.config;
      if (field.ord != i ||
          field.name != (i == 0 ? 'Front' : 'Back') ||
          f.sticky ||
          f.rtl ||
          f.fontName != 'Arial' ||
          f.fontSize != 20 ||
          f.description.isNotEmpty ||
          f.plainText ||
          f.collapsed ||
          f.excludeFromSearch ||
          !f.hasId() ||
          f.id == Int64.ZERO ||
          f.hasTag() ||
          f.preventDeletion ||
          f.other.isNotEmpty ||
          !f.unknownFields.isEmpty) {
        throw const CollectionApkgImportRejectedException(
          'Legacy APKG: destination Basic field configuration is unsupported.',
        );
      }
    }
    final t = target.templates.single;
    final c = t.config;
    if (t.ord != 0 ||
        t.name != 'Card 1' ||
        c.qFormat != _legacyQuestion ||
        c.aFormat != _legacyAnswer ||
        c.qFormatBrowser.isNotEmpty ||
        c.aFormatBrowser.isNotEmpty ||
        c.targetDeckId != Int64.ZERO ||
        c.browserFontName.isNotEmpty ||
        c.browserFontSize != 0 ||
        !c.hasId() ||
        c.id == Int64.ZERO ||
        c.other.isNotEmpty ||
        !c.unknownFields.isEmpty) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination Basic template or override is unsupported.',
      );
    }
    // A source field can become empty after destination normalization.
    // Verify actual generation contract on detached destination copies.
    for (final note in notes) {
      final probe = copyNote(note);
      probe.prepareForUpdate(target, normalizeText: storage._normalizeNoteText);
      // Control removal (even with NFC disabled) can assemble a previously
      // split sound directive or HTML entity. Check the actual detached
      // normalized fields under the admitted, unchanged configuration.
      for (final field in probe.fields) {
        _legacyNoMedia(field);
      }
      final ords = storage._requiredCardOrdinals(probe, target, const []);
      if (ords.length != 1 ||
          ords.single != 0 ||
          !storage._normalTemplateRendersForNote(probe, target, 0)) {
        throw const CollectionApkgImportRejectedException(
          'Legacy APKG: destination cannot generate the Basic card.',
        );
      }
    }
    if (!entry.same(storage) || _token(storage, deckId, presetId) != token) {
      throw const CollectionApkgImportRejectedException(
        'Legacy APKG: destination owner or catalog changed.',
      );
    }
  }

  void verifyAdded(List<Note> notes) {
    for (final note in notes) {
      if (note.id == Int64.ZERO) {
        throw const CollectionApkgImportRejectedException(
          'Legacy APKG: import did not add every note.',
        );
      }
      final id = _toSqlInt64(note.id);
      final saved = database.select(
        'SELECT guid,CAST(mid AS TEXT) AS mid,CAST(mod AS TEXT) AS mod,usn,tags,flds,sfld=? AS sort_matches,csum,flags,data FROM main.notes WHERE id=?',
        [note.sortField, id],
      );
      final cards = database.select(
        'SELECT CAST(did AS TEXT) AS did,ord,CAST(odid AS TEXT) AS odid,type,queue,odue,ivl,factor,reps,lapses,left,flags,data FROM main.cards WHERE nid=?',
        [id],
      );
      if (saved.length != 1 ||
          saved.single['guid'] != note.guid ||
          saved.single['mid'] != note.notetypeId.toString() ||
          saved.single['mod'] != note.mtimeSecs.toString() ||
          saved.single['usn'] != note.usn ||
          saved.single['tags'] !=
              (note.tags.isEmpty ? '' : ' ' + note.tags.join(' ') + ' ') ||
          saved.single['flds'] != note.fields.join('\x1f') ||
          saved.single['sort_matches'] != 1 ||
          saved.single['csum'] != note.checksum ||
          saved.single['flags'] != 0 ||
          saved.single['data'] != '' ||
          cards.length != 1 ||
          cards.single['did'] != deckId.toString() ||
          cards.single['ord'] != 0 ||
          cards.single['odid'] != '0' ||
          cards.single['type'] != 0 ||
          cards.single['queue'] != 0 ||
          [
            'odue',
            'ivl',
            'factor',
            'reps',
            'lapses',
            'left',
            'flags',
          ].any((key) => cards.single[key] != 0) ||
          cards.single['data'] != '{}') {
        throw const CollectionApkgImportRejectedException(
          'Legacy APKG: unexpected inserted note or card.',
        );
      }
      // Independently inspect persisted values before COMMIT too. Identical
      // values alone do not establish that this import is media-free.
      for (final field in _splitApkgFields(saved.single['flds'] as String, 2)) {
        _legacyNoMedia(field);
      }
    }
  }
}
