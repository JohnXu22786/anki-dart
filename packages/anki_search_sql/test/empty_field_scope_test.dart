// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_search_parser/anki_search_parser.dart';
import 'package:anki_search_sql/anki_search_sql.dart';
import 'package:test/test.dart';

CompiledSearchSql _compile(
  String query, {
  SearchResultType resultType = SearchResultType.notes,
  RegexFieldsByNotetype? regex,
  SearchSqlTextContext? text,
  SearchSqlFieldContext? fields,
  bool normalize = false,
}) => compileSearchSql(
  GroupNode(parse(query)),
  resultType: resultType,
  regexFieldsByNotetype: regex,
  textSearchContext: text,
  fieldSearchContext: fields,
  normalizeNoteText: normalize,
);

RegexNotetypeSearchContext _regex(String id, int total, List<int> included) =>
    RegexNotetypeSearchContext(
      notetypeId: BigInt.parse(id),
      totalFieldsInNote: total,
      includedFieldIndices: included,
    );

TextNotetypeSearchContext _text(
  String id,
  int total,
  bool sortExcluded,
  List<SearchableFieldRange> ranges,
) => TextNotetypeSearchContext(
  notetypeId: BigInt.parse(id),
  totalFieldsInNote: total,
  sortFieldExcluded: sortExcluded,
  fieldRangesToSearch: ranges,
);

void main() {
  test('explicitly empty regex and text scopes are false without bindings', () {
    for (final regex in [
      const RegexFieldsByNotetype([]),
      RegexFieldsByNotetype([_regex('7', 2, []), _regex('8', 0, [])]),
    ]) {
      for (final query in ['re:x', 'w:x']) {
        final notes = _compile(query, regex: regex);
        expect(notes.sql, 'select n.id from notes n where (false)');
        expect(notes.arguments, isEmpty);
        expect(notes.requiredTable, RequiredTable.notes);
        final cards = _compile(
          query,
          resultType: SearchResultType.cards,
          regex: regex,
        );
        expect(
          cards.sql,
          'select c.id from cards c, notes n where c.nid=n.id and (false)',
        );
        expect(cards.arguments, isEmpty);
        expect(cards.requiredTable, RequiredTable.cardsAndNotes);
      }
    }
    for (final contexts in [
      const <TextNotetypeSearchContext>[],
      [_text('7', 2, true, []), _text('8', 0, false, [])],
    ]) {
      final text = SearchSqlTextContext(
        fieldsByNotetype: contexts,
        clozeNotetypeIds: [BigInt.from(7)],
      );
      for (final query in ['x', 'nc:x', 'sc:x']) {
        final notes = _compile(query, text: text);
        expect(notes.sql, 'select n.id from notes n where (false)');
        expect(notes.arguments, isEmpty);
        final cards = _compile(
          query,
          resultType: SearchResultType.cards,
          text: text,
        );
        expect(
          cards.sql,
          'select c.id from cards c, notes n where c.nid=n.id and (false)',
        );
        expect(cards.arguments, isEmpty);
      }
    }
    // With no eligible rows there is no regexp invocation. Invalid pattern
    // rejection in a nonempty scope belongs to actual backend execution.
    expect(
      _compile('re:[', regex: const RegexFieldsByNotetype([])).arguments,
      isEmpty,
    );
    expect(_compile('re:[').arguments, ['(?i)[']);
  });

  test('empty term preserves boolean complement and compact binding order', () {
    const regex = RegexFieldsByNotetype([]);
    const text = SearchSqlTextContext(fieldsByNotetype: []);
    final negated = _compile('-w:x', regex: regex);
    expect(negated.sql, 'select n.id from notes n where (not false)');
    expect(negated.arguments, isEmpty);
    final mixed = _compile(
      'note:Basic (re:x OR -nc:y) tag:re:z',
      regex: regex,
      text: text,
    );
    expect(
      mixed.sql,
      'select n.id from notes n where '
      '(n.mid in (select id from notetypes where name = ?) and '
      '(false or not false) and regexp_tags(?2, n.tags))',
    );
    expect(mixed.arguments, ['Basic', '(?i)z']);
    final fields = SearchSqlFieldContext([
      SearchSqlNotetypeFields(
        notetypeId: BigInt.from(9),
        fields: const [SearchSqlField(name: 'Front', ordinal: 0)],
      ),
    ]);
    final named = _compile('re:x front:re:y', regex: regex, fields: fields);
    expect(
      named.sql,
      'select n.id from notes n where '
      '(false and ((n.mid = 9 and regexp_fields(?1, n.flds, 0))))',
    );
    expect(named.arguments, ['(?i)y']);
  });

  test('regex mixed scope keeps wide ID and valid unordered ordinals', () {
    final regex = RegexFieldsByNotetype([
      _regex('7', 2, []),
      _regex('9007199254740993', 3, [2, 0]),
      _regex('8', 0, []),
      _regex('9223372036854775807', 2, [1, 0]),
    ]);
    final plan = _compile(
      'w:"Cafe\u0301"',
      regex: regex,
      text: const SearchSqlTextContext(ignoreAccentsInSearch: true),
      normalize: true,
    );
    expect(plan.arguments, [r'(?i)\bCafe\b']);
    expect(
      plan.sql,
      'select n.id from notes n where '
      '(((n.mid = 9007199254740993 and '
      'regexp_fields(?1, coalesce(process_text(n.flds, 1), n.flds), 2,0)) or '
      '(n.mid = 9223372036854775807 and '
      'coalesce(process_text(n.flds, 1), n.flds) regexp ?1)))',
    );
    final raw = _compile('re:"Cafe\u0301"', regex: regex);
    expect(raw.arguments, ['(?i)Cafe\u0301']);
    final nfc = _compile('re:"Cafe\u0301"', regex: regex, normalize: true);
    expect(nfc.arguments, ['(?i)Café']);
    expect(raw.sql, nfc.sql);
  });

  test('regex validates each explicit scope before empty or full shortcut', () {
    for (final invalid in [
      _regex('7', -1, []),
      _regex('7', 0, [0]),
      _regex('7', 2, [0, 0]),
      _regex('7', 2, [-1, 1]),
      _regex('7', 2, [0, 2]),
    ]) {
      for (final query in ['re:x', 'w:x']) {
        expect(
          () => _compile(
            query,
            regex: RegexFieldsByNotetype([_regex('8', 2, []), invalid]),
          ),
          throwsRangeError,
        );
      }
    }
  });

  test('text scope preserves visible sort only and field-only predicates', () {
    final text = SearchSqlTextContext(
      fieldsByNotetype: [
        _text('7', 2, true, []),
        _text('8', 0, false, []),
        _text('9007199254740993', 2, false, []),
        _text('9223372036854775807', 3, true, const [
          SearchableFieldRange(1, 3),
        ]),
      ],
    );
    final plan = _compile('x', text: text);
    expect(plan.arguments, ['%x%']);
    expect(
      plan.sql,
      'select n.id from notes n where '
      "(((n.mid = 9007199254740993 and (n.sfld like ?1 escape '\\')) or "
      "(n.mid = 9223372036854775807 and (n.flds like '%\u001f' || ?1 || '' escape '\\'))))",
    );
    final noCloze = _compile('sc:x', text: text);
    expect(noCloze.sql, 'select n.id from notes n where (false)');
    expect(noCloze.arguments, isEmpty);
    final restricted = _compile(
      'sc:x',
      text: SearchSqlTextContext(
        fieldsByNotetype: text.fieldsByNotetype,
        clozeNotetypeIds: [BigInt.from(7)],
      ),
    );
    // The two nonempty scopes are disjoint; there is no all-field fallback.
    expect(
      restricted.sql,
      'select n.id from notes n where '
      "((n.mid = 7) and ((n.mid = 9007199254740993 and (coalesce(process_text(cast(n.sfld as text), 2), n.sfld) like ?1 escape '\\')) or "
      "(n.mid = 9223372036854775807 and (coalesce(process_text(n.flds, 2), n.flds) like '%\u001f' || ?1 || '' escape '\\'))))",
    );
    expect(restricted.arguments, ['%x%']);
  });

  test('malformed text ranges are rejected even without cloze types', () {
    for (final invalid in [
      _text('7', -1, true, []),
      _text('7', 2, true, const [SearchableFieldRange(-1, 1)]),
      _text('7', 2, true, const [SearchableFieldRange(1, 1)]),
      _text('7', 2, true, const [SearchableFieldRange(1, 3)]),
      _text('7', 0, false, const [SearchableFieldRange(0, 1)]),
    ]) {
      final text = SearchSqlTextContext(
        fieldsByNotetype: [_text('8', 2, true, []), invalid],
      );
      for (final query in ['x', 'nc:x', 'sc:x']) {
        expect(() => _compile(query, text: text), throwsRangeError);
      }
    }
  });

  test(
    'null scope and explicit field aliases retain independent semantics',
    () {
      expect(
        _compile('re:x').sql,
        'select n.id from notes n where (n.flds regexp ?1)',
      );
      expect(
        _compile('x').sql,
        'select n.id from notes n where '
        "((n.sfld like ?1 escape '\\' or n.flds like ?1 escape '\\'))",
      );
      expect(() => _compile('sc:x'), throwsArgumentError);
      for (final alias in ['*', '_*', '*_']) {
        final plan = _compile(
          '$alias:re:x',
          regex: const RegexFieldsByNotetype([]),
          text: const SearchSqlTextContext(fieldsByNotetype: []),
        );
        expect(
          plan.sql,
          'select n.id from notes n where (regexp_fields(?1, n.flds))',
        );
        expect(plan.arguments, ['(?i)x']);
      }
    },
  );
}
