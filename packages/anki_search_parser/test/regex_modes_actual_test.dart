// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_search_parser/anki_search_parser.dart';
import 'package:test/test.dart';

SearchNode _value(String query) => (parse(query).single as Search).value;

void main() {
  test('A10-09 pinned regex parser preserves regexp payload and quotes', () {
    // Pinned Core parser.rs L901–911: regexp escapes survive parsing;
    // only escaping the quote is consumed.
    for (final (query, pattern) in const [
      (r'"re:\btest\%"', r'\btest\%'),
      (r're:te\"st', 'te"st'),
      (r're:\bone', r'\bone'),
      (r're:\\', r'\\'),
      ('re:[', '['),
      ('re:"(?=word)"', '(?=word)'),
      (r're:\q', r'\q'),
      ('re:"Cafe\u0301.*"', 'Cafe\u0301.*'),
    ]) {
      expect(
        _value(query),
        isA<RegexSearch>().having((node) => node.pattern, 'pattern', pattern),
        reason: query,
      );
    }
    // Parser acceptance of the last arbitrary RE patterns is not regex
    // compilation acceptance; backend-specific validation is separate.
    expect(
      _value(r'tag:re:\\'),
      isA<Tag>()
          .having((node) => node.tag, 'tag', r'\\')
          .having((node) => node.mode, 'mode', FieldSearchMode.regex),
    );
    for (final query in [r'foo:re:bar', r'foo:"re:bar"', r'"foo:re:bar"']) {
      expect(
        _value(query),
        const SingleFieldSearch(
          field: 'foo',
          text: 'bar',
          mode: FieldSearchMode.regex,
        ),
        reason: query,
      );
    }
    expect(
      _value(r'foo:nc:bar'),
      const SingleFieldSearch(
        field: 'foo',
        text: 'bar',
        mode: FieldSearchMode.noCombining,
      ),
    );
    // Core parse_single_field() treats its nc: payload like re:, unlike
    // the unqualified nc: dispatch.
    expect(
      _value(r'foo:"nc:\%\"a"'),
      const SingleFieldSearch(
        field: 'foo',
        text: r'\%"a',
        mode: FieldSearchMode.noCombining,
      ),
    );
  });

  test('A10-09 nc sc and w use the ordinary escape grammar', () {
    for (final prefix in ['nc', 'sc', 'w']) {
      for (final (suffix, expected) in const [
        (r'a\:b', 'a:b'),
        (r'a\(b\)', 'a(b)'),
        (r'a\-b', 'a-b'),
        (r'a\*b\_c', r'a\*b\_c'),
        (r'a\\b', r'a\\b'),
        (r'"a\" b"', 'a" b'),
        ('"Cafe\u0301 𐐀 😀"', 'Cafe\u0301 𐐀 😀'),
      ]) {
        final node = _value('$prefix:$suffix');
        final actual = switch (node) {
          NoCombining(:final text) when prefix == 'nc' => text,
          StripClozes(:final text) when prefix == 'sc' => text,
          WordBoundary(:final text) when prefix == 'w' => text,
          _ => fail('Wrong mode for $prefix:$suffix: $node'),
        };
        expect(actual, expected, reason: '$prefix:$suffix');
      }
    }
  });

  test('A10-09 malformed ordinary mode escaping retains exact errors', () {
    for (final prefix in ['nc', 'sc', 'w']) {
      for (final (suffix, provided) in const [
        (r'\%', r'\%'),
        (r'\foo', r'\f'),
        (r'\', r'\'),
        (r'"\ "', r'\ '),
      ]) {
        expect(
          () => parse('$prefix:$suffix'),
          throwsA(
            isA<SearchParseException>()
                .having((error) => error.code, 'code',
                    SearchErrorCode.unknownEscape)
                .having((error) => error.provided, 'provided', provided),
          ),
          reason: '$prefix:$suffix',
        );
      }
      // Don't expose the additional suffix in the dedicated provided field.
      // The existing public remaining source slice is intentionally unchanged.
      final query = '$prefix:a\\ SYNTHETIC_PRIVATE_QUERY_TAIL';
      expect(
        () => parse(query),
        throwsA(
          isA<SearchParseException>()
              .having(
                  (error) => error.code, 'code', SearchErrorCode.unknownEscape)
              .having((error) => error.provided, 'provided', r'\'),
        ),
      );
      for (final (suffix, code) in [
        ('""', SearchErrorCode.emptyQuote),
        ('"incomplete', SearchErrorCode.unclosedQuote),
      ]) {
        expect(
          () => parse('$prefix:$suffix'),
          throwsA(
              isA<SearchParseException>().having((e) => e.code, 'code', code)),
        );
      }
    }
    expect(
      () => parse('re:""'),
      throwsA(isA<SearchParseException>()
          .having((e) => e.code, 'code', SearchErrorCode.emptyQuote)),
    );
    expect(
      () => parse('re:"incomplete'),
      throwsA(isA<SearchParseException>()
          .having((e) => e.code, 'code', SearchErrorCode.unclosedQuote)),
    );
  });
}
