// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_search_parser/anki_search_parser.dart';
import 'package:anki_search_sql/anki_search_sql.dart';
import 'package:test/test.dart';

final _catalog = SearchSqlFieldContext([
  SearchSqlNotetypeFields(
    notetypeId: BigInt.from(41),
    fields: const [
      SearchSqlField(name: 'Straße', ordinal: 0),
      SearchSqlField(name: 'F_ield', ordinal: 1),
      SearchSqlField(name: 'F*ield', ordinal: 2),
      SearchSqlField(name: 'F😀', ordinal: 3),
      SearchSqlField(name: 'Café', ordinal: 4),
    ],
  ),
]);

CompiledSearchSql _compile(String query, {bool normalize = false}) =>
    compileSearchSql(
      GroupNode(parse(query)),
      resultType: SearchResultType.notes,
      fieldSearchContext: _catalog,
      normalizeNoteText: normalize,
    );

void main() {
  test('A10-10 parser to ordinary LIKE wildcard and escaping', () {
    for (final (query, pattern) in const [
      ('te*', '%te%%'),
      ('*st', '%%st%'),
      ('t**s*t', '%t%%s%t%'),
      ('t_st', '%t_st%'),
      (r'te\*st', '%te*st%'),
      (r'te\_st', r'%te\_st%'),
      (r'te\\*st', r'%te\\%st%'),
      (r'te\\\*st', r'%te\\*st%'),
      ('100%', r'%100\%%'),
      ('"te*st"', '%te%st%'),
      ('"a.*(b)"', '%a.%(b)%'),
      ('😀_', '%😀_%'),
    ]) {
      final plan = _compile(query);
      expect(plan.arguments, [pattern], reason: query);
      expect(plan.requiredTable, RequiredTable.notes, reason: query);
      expect(plan.sql, contains('n.sfld like ?1'), reason: query);
      expect(plan.sql, contains('n.flds like ?1'), reason: query);
    }
    expect(_compile('cafe\u0301').arguments, ['%cafe\u0301%']);
    expect(_compile('cafe\u0301', normalize: true).arguments, ['%café%']);
  });

  test('A10-10 field-name glob, escape parity and exact Unicode folding', () {
    for (final (query, ordinals) in const [
      ('F*:re:x', '1, 2, 3'),
      ('F_:re:x', '3'),
      (r'F\_ield:re:x', '1'),
      (r'F\*ield:re:x', '2'),
      ('"Cafe\u0301:re:x"', '4'),
      ('straße:re:x', '0'),
      // Core exact names use UniCase (full folding), not regex simple folding.
      ('STRASSE:re:x', '0'),
    ]) {
      final plan = _compile(query);
      expect(plan.arguments, ['(?i)x'], reason: query);
      expect(
        plan.sql,
        contains('regexp_fields(?1, n.flds, $ordinals)'),
        reason: query,
      );
    }
    // Glob uses Rust regex simple folding; do not expand ß to ss here.
    expect(_compile('STRASS*:re:x').arguments, isEmpty);
    expect(_compile('STRASS*:re:x').sql, endsWith('(false)'));
    expect(
      () => parse('"Cafe\u0301":re:x'),
      throwsA(
        isA<SearchParseException>().having(
          (error) => error.code,
          'code',
          SearchErrorCode.missingKey,
        ),
      ),
    );
  });

  test('A10-10 named fields whole-range LIKE and all-fields regex differ', () {
    final named = _compile('Straße:te**st');
    expect(named.arguments, ['te%%st']);
    expect(named.sql, contains("n.flds like '"));
    expect(named.sql, isNot(contains('n.sfld')));
    final joined = _compile('F*:a*b');
    expect(joined.sql, contains("'%\u001f' || ?1 || '\u001f%'"));
    final nonempty = _compile('F*:_*');
    expect(nonempty.arguments, ['_%']);
    expect('like '.allMatches(nonempty.sql), hasLength(3));
    for (final field in ['*', '_*', '*_']) {
      final all = _compile('$field:_*');
      expect(all.arguments, [r'(?is)^..*$']);
      expect(all.sql, contains('regexp_fields(?1, n.flds)'));
    }
  });

  test('A10-10 exact notetype/template vs anchored name regex', () {
    for (final prefix in ['note', 'card']) {
      for (final (query, expected) in const [
        ('Straße', 'Straße'),
        ('STRASSE', 'STRASSE'),
        ('"Cafe\u0301"', 'Café'),
        (r'F\*ield', 'F*ield'),
        (r'F\_ield', 'F_ield'),
        ('100%', '100%'),
      ]) {
        final plan = _compile('$prefix:$query');
        expect(plan.arguments, [expected], reason: '$prefix:$query');
        expect(plan.sql, contains('name = ?'));
      }
      for (final (query, expected) in const [
        ('F*', r'(?i)^F.*$'),
        ('*F', r'(?i)^.*F$'),
        ('F**_', r'(?i)^F.*.*.$'),
        ('"F.*"', r'(?i)^F\..*$'),
        (r'F\\*', r'(?i)^F\\.*$'),
      ]) {
        final plan = _compile('$prefix:$query');
        expect(plan.arguments, [expected], reason: '$prefix:$query');
        expect(plan.sql, contains('name regexp ?'));
      }
    }
    final card = _compile('card:Straße');
    expect(card.sql, startsWith('select distinct n.id'));
    expect(card.sql, contains('(n.mid,c.ord)'));
  });

  test('A10-10 deck hierarchy and tags use distinct glob boundaries', () {
    final deck = _compile(r'deck:Par*::Ch_ld');
    expect(deck.arguments, ['(?i)^Par.*\x1fCh.ld(\$\u007c\x1f)']);
    expect(deck.sql, contains('c.odid != 0'));
    expect(deck.sql, contains('c.did in'));
    expect(_compile('deck:*').arguments, isEmpty);
    expect(_compile('deck:filtered').sql, contains('c.odid != 0'));
    expect(_compile(r'deck:\*').arguments, ['(?i)^\\*(\$\u007c\x1f)']);
    for (final (query, pattern) in const [
      ('tag:a*b', r'(?i).* a\S*b(::| ).*'),
      ('tag:a_b', r'(?i).* a\Sb(::| ).*'),
      (r'tag:a\*b', r'(?i).* a\*b(::| ).*'),
      (r'tag:a\_b', r'(?i).* a_b(::| ).*'),
      ('tag:a.b', r'(?i).* a\.b(::| ).*'),
    ]) {
      final plan = _compile(query);
      expect(plan.arguments, [pattern], reason: query);
      expect(plan.sql, contains('n.tags regexp ?'));
    }
    expect(_compile('tag:*').sql, endsWith('(true)'));
    expect(_compile('tag:none').sql, contains("n.tags = ''"));
    expect(_compile('tag:"a b"').sql, endsWith('(false)'));
  });

  test('A10-10 joined named ranges retain only boundary separators', () {
    const marker = "' || ?1 || '";
    for (final (names, patterns) in const [
      (['F0', 'F1', 'X2', 'X3'], ["$marker\u001f%\u001f%"]),
      (['X0', 'F1', 'F2', 'X3'], ["%\u001f$marker\u001f%"]),
      (['X0', 'X1', 'F2', 'F3'], ["%\u001f%\u001f$marker"]),
      (['F0', 'F1', 'F2', 'F3'], [marker]),
      (
        ['F0', 'F1', 'X2', 'F3'],
        ["$marker\u001f%\u001f%", "%\u001f%\u001f%\u001f$marker"],
      ),
      (['X0', 'F1', 'X2', 'X3'], ["%\u001f$marker\u001f%\u001f%"]),
      (['F0'], [marker]),
    ]) {
      final context = SearchSqlFieldContext([
        SearchSqlNotetypeFields(
          notetypeId: BigInt.from(41),
          fields: [
            for (var index = 0; index < names.length; index++)
              SearchSqlField(name: names[index], ordinal: index),
          ],
        ),
      ]);
      for (final (mode, argument, expression) in const [
        (FieldSearchMode.normal, 'Café%', 'n.flds'),
        (
          FieldSearchMode.noCombining,
          'Cafe%',
          'coalesce(process_text(n.flds, 1), n.flds)',
        ),
      ]) {
        final plan = compileSearchSql(
          GroupNode([
            Search(SingleFieldSearch(field: 'F*', text: 'Café*', mode: mode)),
          ]),
          resultType: SearchResultType.notes,
          fieldSearchContext: context,
        );
        expect(plan.arguments, [argument], reason: '$names $mode');
        expect(plan.requiredTable, RequiredTable.notes);
        expect(
          plan.sql,
          'select n.id from notes n where '
          '(((n.mid = 41 and ('
          "${patterns.map((pattern) => "$expression like '$pattern' escape '\\'").join(' or ')}"
          '))))',
          reason: '$names $mode',
        );
      }
    }
    final nonempty = _compile('F*:_*');
    expect(nonempty.arguments, ['_%']);
    expect(nonempty.sql, contains("'%\u001f$marker\u001f%\u001f%\u001f%'"));
    expect(nonempty.sql, contains("'%\u001f%\u001f$marker\u001f%\u001f%'"));
    expect(nonempty.sql, contains("'%\u001f%\u001f%\u001f$marker\u001f%'"));
    expect('like '.allMatches(nonempty.sql), hasLength(3));
    final combined = _compile('note:Basic F*:abc');
    expect(combined.arguments, ['Basic', 'abc']);
    expect(combined.sql, contains("'%\u001f' || ?2 || '\u001f%'"));
  });

  test('A10-10 contextual text retains range boundaries and flags', () {
    const marker = "' || ?1 || '";
    final contexts = [
      TextNotetypeSearchContext(
        notetypeId: BigInt.from(41),
        totalFieldsInNote: 4,
        sortFieldExcluded: true,
        fieldRangesToSearch: const [
          SearchableFieldRange(0, 2),
          SearchableFieldRange(3, 4),
        ],
      ),
      TextNotetypeSearchContext(
        notetypeId: BigInt.from(42),
        totalFieldsInNote: 4,
        sortFieldExcluded: false,
        fieldRangesToSearch: const [SearchableFieldRange(1, 3)],
      ),
    ];
    final plan = compileSearchSql(
      GroupNode([Search(const TextSearch('ab'))]),
      resultType: SearchResultType.notes,
      textSearchContext: SearchSqlTextContext(fieldsByNotetype: contexts),
    );
    expect(plan.arguments, ['%ab%']);
    expect(plan.requiredTable, RequiredTable.notes);
    expect(
      plan.sql,
      'select n.id from notes n where '
      "(((n.mid = 41 and (n.flds like '$marker\u001f%\u001f%' escape '\\' or "
      "n.flds like '%\u001f%\u001f%\u001f$marker' escape '\\')) or "
      "(n.mid = 42 and (n.flds like '%\u001f$marker\u001f%' escape '\\' or "
      "n.sfld like ?1 escape '\\'))))",
    );
    final cloze = compileSearchSql(
      GroupNode([Search(const StripClozes('Café'))]),
      resultType: SearchResultType.notes,
      textSearchContext: SearchSqlTextContext(
        ignoreAccentsInSearch: true,
        clozeNotetypeIds: [BigInt.from(41), BigInt.from(42)],
        fieldsByNotetype: contexts,
      ),
    );
    expect(cloze.arguments, ['%Cafe%']);
    expect(cloze.sql, contains('(n.mid = 41 or n.mid = 42) and '));
    expect(
      cloze.sql,
      contains(
        "coalesce(process_text(n.flds, 3), n.flds) like '$marker\u001f%\u001f%'",
      ),
    );
    expect(
      cloze.sql,
      contains(
        "coalesce(process_text(cast(n.sfld as text), 3), n.sfld) like ?1",
      ),
    );
    expect(
      () => compileSearchSql(
        GroupNode([Search(const TextSearch('x'))]),
        textSearchContext: SearchSqlTextContext(
          fieldsByNotetype: [
            TextNotetypeSearchContext(
              notetypeId: BigInt.from(41),
              totalFieldsInNote: 2,
              sortFieldExcluded: true,
              fieldRangesToSearch: const [SearchableFieldRange(0, 3)],
            ),
          ],
        ),
      ),
      throwsRangeError,
    );
  });

  test('A10-10 exact field folds Unicode without expanding globs', () {
    final context = SearchSqlFieldContext([
      SearchSqlNotetypeFields(
        notetypeId: BigInt.from(41),
        fields: const [
          SearchSqlField(name: '日本語', ordinal: 0),
          SearchSqlField(name: 'F😀', ordinal: 1),
          SearchSqlField(name: 'Straße', ordinal: 2),
          SearchSqlField(name: '𐐀', ordinal: 3),
        ],
      ),
    ]);
    CompiledSearchSql compile(String field) => compileSearchSql(
      GroupNode([
        Search(
          SingleFieldSearch(
            field: field,
            text: 'x',
            mode: FieldSearchMode.regex,
          ),
        ),
      ]),
      resultType: SearchResultType.notes,
      fieldSearchContext: context,
    );
    for (final (field, ordinal) in const [
      ('日本語', 0),
      ('f😀', 1),
      ('STRASSE', 2),
      ('𐐨', 3),
      ('F_', 1),
    ]) {
      final plan = compile(field);
      expect(plan.arguments, ['(?i)x'], reason: field);
      expect(plan.sql, contains('regexp_fields(?1, n.flds, $ordinal)'));
      expect(plan.requiredTable, RequiredTable.notes);
    }
    for (final field in ['日本字', 'F😃', 'STRASS*', 'STRASZE']) {
      final plan = compile(field);
      expect(plan.arguments, isEmpty, reason: field);
      expect(plan.sql, endsWith('(false)'), reason: field);
    }
  });
}
