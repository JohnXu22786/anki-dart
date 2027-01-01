// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_search_parser/anki_search_parser.dart';
import 'package:anki_search_sql/anki_search_sql.dart';
import 'package:test/test.dart';

CompiledSearchSql _compile(
  String query, {
  bool normalize = false,
  SearchSqlFieldContext? fields,
  RegexFieldsByNotetype? regexContexts,
  SearchSqlTextContext? textContext,
}) => compileSearchSql(
  GroupNode(parse(query)),
  resultType: SearchResultType.notes,
  normalizeNoteText: normalize,
  fieldSearchContext: fields,
  regexFieldsByNotetype: regexContexts,
  textSearchContext: textContext,
);

final _coreFields = SearchSqlFieldContext([
  SearchSqlNotetypeFields(
    notetypeId: BigInt.parse('1581236385344'),
    fields: const [
      SearchSqlField(name: 'Front', ordinal: 0),
      SearchSqlField(name: 'Back', ordinal: 1),
    ],
  ),
  SearchSqlNotetypeFields(
    notetypeId: BigInt.parse('1581236385345'),
    fields: const [
      SearchSqlField(name: 'Front', ordinal: 0),
      SearchSqlField(name: 'Back', ordinal: 1),
      SearchSqlField(name: 'Extra', ordinal: 2),
    ],
  ),
  SearchSqlNotetypeFields(
    notetypeId: BigInt.parse('1581236385346'),
    fields: const [
      SearchSqlField(name: 'Front', ordinal: 0),
      SearchSqlField(name: 'Back', ordinal: 1),
    ],
  ),
  SearchSqlNotetypeFields(
    notetypeId: BigInt.parse('1581236385347'),
    fields: const [
      SearchSqlField(name: 'Front', ordinal: 0),
      SearchSqlField(name: 'Back', ordinal: 1),
    ],
  ),
]);

void main() {
  test('A10-09 pinned parser to regex and word-boundary SQL vectors', () {
    // Exact original Core sqlwriter.rs L1410–1430; parsed from user syntax.
    for (final (query, pattern) in const [
      (r're:\bone', r'(?i)\bone'),
      (r'w:foo', r'(?i)\bfoo\b'),
      (r'w:*foo', r'(?i)\b.*foo\b'),
      (r'w:*fo_o*', r'(?i)\b.*fo.o.*\b'),
      (r'"re:\btest\%"', r'(?i)\btest\%'),
      (r're:te\"st', '(?i)te"st'),
      (r're:\\', r'(?i)\\'),
      (r'w:a\*b', r'(?i)\ba\*b\b'),
      ('w:𐐀_日*', r'(?i)\b𐐀.日.*\b'),
    ]) {
      final plan = _compile(query);
      expect(plan.sql, 'select n.id from notes n where (n.flds regexp ?1)');
      expect(plan.arguments, [pattern], reason: query);
      expect(plan.requiredTable, RequiredTable.notes, reason: query);
    }
    for (final (query, pattern) in const [
      ('re:[', '['),
      ('re:"(?=word)"', '(?=word)'),
      (r're:\q', r'\q'),
    ]) {
      final plan = _compile(query);
      expect(plan.sql, 'select n.id from notes n where (n.flds regexp ?1)');
      expect(plan.arguments, ['(?i)$pattern']);
      // The pure compiler intentionally binds arbitrary regexp text;
      // the actual backend owns pattern validation.
    }
  });

  test('A10-09 pinned explicit field and tag mode SQL vectors', () {
    final regex = _compile('front:re:te.*st', fields: _coreFields);
    expect(regex.arguments, ['(?i)te.*st']);
    expect(
      regex.sql,
      'select n.id from notes n where '
      '(((n.mid = 1581236385344 and regexp_fields(?1, n.flds, 0)) or '
      '(n.mid = 1581236385345 and regexp_fields(?1, n.flds, 0)) or '
      '(n.mid = 1581236385346 and regexp_fields(?1, n.flds, 0)) or '
      '(n.mid = 1581236385347 and regexp_fields(?1, n.flds, 0))))',
    );
    final nc = _compile('front:nc:frânçais', fields: _coreFields);
    expect(nc.arguments, ['francais']);
    expect(
      nc.sql,
      'select n.id from notes n where '
      "(((n.mid = 1581236385344 and (coalesce(process_text(n.flds, 1), n.flds) like '' || ?1 || '\u001f%' escape '\\')) or "
      "(n.mid = 1581236385345 and (coalesce(process_text(n.flds, 1), n.flds) like '' || ?1 || '\u001f%\u001f%' escape '\\')) or "
      "(n.mid = 1581236385346 and (coalesce(process_text(n.flds, 1), n.flds) like '' || ?1 || '\u001f%' escape '\\')) or "
      "(n.mid = 1581236385347 and (coalesce(process_text(n.flds, 1), n.flds) like '' || ?1 || '\u001f%' escape '\\'))))",
    );
    for (final (query, argument) in const [
      ('*:te*st', r'(?is)^te.*st$'),
      ('*:re:te.*st', '(?i)te.*st'),
      ('*:nc:frânçais', r'(?is)^frânçais$'),
      ('_*:re:te.*st', '(?i)te.*st'),
      ('*_:re:te.*st', '(?i)te.*st'),
    ]) {
      final plan = _compile(query, fields: _coreFields);
      expect(plan.arguments, [argument]);
      expect(
        plan.sql,
        'select n.id from notes n where (regexp_fields(?1, n.flds))',
      );
    }
    final tag = _compile('tag:re:.ne|tw.');
    expect(tag.arguments, ['(?i).ne|tw.']);
    expect(tag.sql, 'select n.id from notes n where (regexp_tags(?1, n.tags))');
    final tagNc = _compile('tag:nc:frânçais');
    expect(tagNc.arguments, [r'(?i).* francais(::| ).*']);
    expect(
      tagNc.sql,
      contains('coalesce(process_text(n.tags, 1), n.tags) regexp ?'),
    );
  });

  test('A10-09 regexp NFC and accent processing are separate flags', () {
    const query = 're:"Cafe\u0301.*"';
    final raw = _compile(query);
    final nfc = _compile(query, normalize: true);
    expect(raw.arguments, ['(?i)Cafe\u0301.*']);
    expect(nfc.arguments, ['(?i)Café.*']);
    expect(raw.sql, nfc.sql);
    const accent = SearchSqlTextContext(ignoreAccentsInSearch: true);
    final regex = _compile(query, normalize: true, textContext: accent);
    expect(regex.arguments, ['(?i)Café.*']);
    expect(regex.sql, 'select n.id from notes n where (n.flds regexp ?1)');
    final word = _compile(
      'w:"Cafe\u0301"',
      normalize: true,
      textContext: accent,
    );
    expect(word.arguments, [r'(?i)\bCafe\b']);
    expect(
      word.sql,
      'select n.id from notes n where '
      '(coalesce(process_text(n.flds, 1), n.flds) regexp ?1)',
    );
    // Pinned text.rs uses NFKD + remove marks and an explicit replacement
    // table: ß -> s (not the full Unicode field-name fold ss).
    for (final query in [
      'nc:"Über € Æ ß æ Ł ﬃ"',
      'nc:"U\u0308ber € Æ ß æ Ł ﬃ"',
    ]) {
      for (final normalize in [false, true]) {
        final plan = _compile(query, normalize: normalize);
        expect(plan.arguments, ['%Uber E AE s ae L ffi%']);
        expect(
          plan.sql,
          'select n.id from notes n where '
          "((coalesce(process_text(cast(n.sfld as text), 1), n.sfld) like ?1 escape '\\' or "
          "coalesce(process_text(n.flds, 1), n.flds) like ?1 escape '\\'))",
        );
      }
    }
  });

  test('A10-09 sc uses actual cloze-only context and flags 2 and 3', () {
    final clozeId = BigInt.parse('1581236385343');
    final basic = _compile(
      'sc:abcdef',
      textContext: SearchSqlTextContext(clozeNotetypeIds: [clozeId]),
    );
    expect(basic.arguments, ['%abcdef%']);
    expect(
      basic.sql,
      'select n.id from notes n where '
      "((n.mid = 1581236385343) and (coalesce(process_text(cast(n.sfld as text), 2), n.sfld) like ?1 escape '\\' or "
      "coalesce(process_text(n.flds, 2), n.flds) like ?1 escape '\\'))",
    );
    final scoped = _compile(
      'sc:"Café 🌏"',
      textContext: SearchSqlTextContext(
        ignoreAccentsInSearch: true,
        clozeNotetypeIds: [clozeId],
        fieldsByNotetype: [
          TextNotetypeSearchContext(
            notetypeId: clozeId,
            totalFieldsInNote: 3,
            sortFieldExcluded: true,
            fieldRangesToSearch: const [SearchableFieldRange(1, 3)],
          ),
        ],
      ),
    );
    expect(scoped.arguments, ['%Cafe 🌏%']);
    expect(
      scoped.sql,
      'select n.id from notes n where '
      "((n.mid = 1581236385343) and ((n.mid = 1581236385343 and "
      "(coalesce(process_text(n.flds, 3), n.flds) like '%\u001f' || ?1 || '' escape '\\'))))",
    );
    expect(scoped.sql, isNot(contains('n.sfld')));
    expect(() => _compile('sc:abcdef'), throwsArgumentError);
    // The prior pinned Core empty cloze-type shape was malformed (() and ...).
    // An explicit empty cloze scope now matches nothing.
    final noCloze = _compile(
      'sc:abcdef',
      textContext: const SearchSqlTextContext(),
    );
    expect(noCloze.sql, 'select n.id from notes n where (false)');
    expect(noCloze.arguments, isEmpty);
  });

  test(
    'A10-09 parsed regex and word visibility context and exact large IDs',
    () {
      final contexts = RegexFieldsByNotetype([
        RegexNotetypeSearchContext(
          notetypeId: BigInt.parse('9007199254740993'),
          totalFieldsInNote: 2,
          includedFieldIndices: const [0, 1],
        ),
        RegexNotetypeSearchContext(
          notetypeId: BigInt.parse('9223372036854775807'),
          totalFieldsInNote: 3,
          includedFieldIndices: const [0, 2],
        ),
        RegexNotetypeSearchContext(
          notetypeId: BigInt.from(8),
          totalFieldsInNote: 2,
          includedFieldIndices: const [],
        ),
      ]);
      final regex = _compile(r're:\w+', regexContexts: contexts);
      expect(regex.arguments, [r'(?i)\w+']);
      expect(
        regex.sql,
        'select n.id from notes n where '
        '(((n.mid = 9007199254740993 and n.flds regexp ?1) or '
        '(n.mid = 9223372036854775807 and regexp_fields(?1, n.flds, 0,2))))',
      );
      // The original trailing comma and empty parentheses were pinned writer
      // source shapes, not executable predicates. An empty explicit scope
      // must never broaden to an all-fields search.
      final empty = _compile(
        'w:foo',
        regexContexts: const RegexFieldsByNotetype([]),
      );
      expect(empty.arguments, isEmpty);
      expect(empty.sql, 'select n.id from notes n where (false)');
      final word = _compile(
        'w:"Café"',
        regexContexts: contexts,
        textContext: const SearchSqlTextContext(ignoreAccentsInSearch: true),
      );
      expect(word.arguments, [r'(?i)\bCafe\b']);
      expect(
        word.sql,
        contains(
          'regexp_fields(?1, coalesce(process_text(n.flds, 1), n.flds), 0,2)',
        ),
      );
      expect(word.sql, isNot(contains('n.mid = 8')));
    },
  );

  test(
    'A10-09 mixed parsed mode search keeps bindings and table requirement',
    () {
      final plan = _compile(r'note:Basic (re:\bone OR -w:foo)');
      expect(plan.arguments, ['Basic', r'(?i)\bone', r'(?i)\bfoo\b']);
      expect(
        plan.sql,
        'select n.id from notes n where '
        '(n.mid in (select id from notetypes where name = ?) and '
        '(n.flds regexp ?2 or not n.flds regexp ?3))',
      );
      expect(plan.requiredTable, RequiredTable.notes);
      final named = _compile(
        'note:Basic front:nc:frânçais',
        fields: _coreFields,
      );
      expect(named.arguments, ['Basic', 'francais']);
      expect(named.sql, contains("like '' || ?2 || '\u001f%'"));
      expect(named.requiredTable, RequiredTable.notes);
    },
  );
}
