// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_collection_sqlite/src/regex_functions.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import '../tool/regex_boundary_web_smoke.dart'
    show directionalAliasCases, directionalAliasInvalidPatterns;

void main() {
  test('Core regex matching supports the generated global flag prefixes', () {
    expect(coreRegexHasMatch(r'(?i)needle', 'hay NEEDLE'), isTrue);
    expect(coreRegexHasMatch(r'(?is)^a.b$', 'a\nb'), isTrue);
    expect(coreRegexHasMatch(r'\p{L}+', 'éclair'), isTrue);
    expect(coreRegexHasMatch(r'\d+', '١٢٣'), isTrue);
    expect(coreRegexHasMatch(r'\w+', 'éclair'), isTrue);
    expect(coreRegexHasMatch(r'\s', '\u00a0'), isTrue);
    expect(coreRegexHasMatch(r'\bword\b', 'a word!'), isTrue);
    expect(coreRegexHasMatch(r'\W', '☃'), isTrue);
    expect(coreRegexHasMatch(r'\Astart\z', 'start'), isTrue);
    expect(coreRegexHasMatch(r'\b{start}word', 'a word'), isTrue);
    expect(coreRegexHasMatch(r'\b{start}word', 'sword'), isFalse);
    expect(coreRegexHasMatch(r'word\b{end}', 'word!'), isTrue);
    expect(coreRegexHasMatch(r'\p{Greek}+', 'αβ'), isTrue);
    expect(coreRegexHasMatch(r'(?P<word>needle)', 'hay needle'), isTrue);
    expect(coreRegexHasMatch(r'[\W]+', '☃'), isTrue);
    expect(coreRegexHasMatch(r'[a\W]+', 'a☃'), isTrue);
    expect(coreRegexHasMatch(r'(?i)a+(?-i)b+', 'AAAbbb'), isTrue);
    expect(coreRegexHasMatch(r'(?i)a+(?-i)b+', 'AAABBB'), isFalse);
    expect(coreRegexHasMatch(r'foo(?i:bar)', 'fooBAR'), isTrue);
    expect(coreRegexHasMatch(r'(?m)^foo$', 'x\nfoo\ny'), isTrue);
    expect(coreRegexHasMatch(r'(?s)a.b', 'a\nb'), isTrue);
    expect(coreRegexHasMatch(r'(?s:.)', '\n'), isTrue);
    expect(coreRegexHasMatch(r'(?i)[a-z]', 'A'), isTrue);
    expect(coreRegexHasMatch(r'(?i)[α]', 'Α'), isTrue);
    expect(coreRegexHasMatch(r'(?i)\p{Lu}', 'a'), isTrue);
    expect(coreRegexHasMatch(r'(?i)\p{Lu}', '漢'), isFalse);
    expect(coreRegexHasMatch(r'(?i)[\p{Lu}]', 'a'), isTrue);
    expect(coreRegexHasMatch(r'(?i)[\x{e0}-\x{e9}]', 'É'), isTrue);
    expect(coreRegexHasMatch(r'(?i)é', 'É'), isTrue);
    expect(coreRegexHasMatch(r'(?i)\x{e9}', 'É'), isTrue);
    expect(coreRegexHasMatch(r'(?i)\p{Greek}+', 'ΑΒ'), isTrue);
    expect(coreRegexHasMatch(r'(?i)\b{start}word', ' word'), isTrue);
    expect(coreRegexHasMatch(r'(?i)Σ', 'ς'), isTrue);
    expect(coreRegexHasMatch(r'(?i)(?P<word>É)', 'é'), isTrue);
    expect(coreRegexHasMatch(r'(?i-m)needle', 'NEEDLE'), isTrue);
    expect(coreRegexHasMatch(r'(?x)a b # ignored comment', 'ab'), isTrue);
    expect(coreRegexHasMatch(r'(?x)[a b]', ' '), isFalse);
    expect(coreRegexHasMatch(r'\pN+', '123'), isTrue);
    expect(coreRegexHasMatch(r'\p{XID_Start}+', 'abc'), isTrue);
    expect(coreRegexHasMatch(r'\p{gc=Lu}', 'A'), isTrue);
    expect(coreRegexHasMatch(r'\p{sc=Grek}', 'α'), isTrue);
    expect(coreRegexHasMatch(r'\p{digit}', '7'), isTrue);
    expect(coreRegexHasMatch(r'\p{greek}', 'α'), isTrue);
    expect(coreRegexHasMatch(r'\p{Alpha}', 'α'), isTrue);
    expect(coreRegexHasMatch(r'(?-u:\w+)', 'abc'), isTrue);
    expect(coreRegexHasMatch(r'(?-u:\w+)', 'αβ'), isFalse);
    expect(coreRegexHasMatch(r'(?-u:[\S])', '\u00a0'), isTrue);
    expect(coreRegexHasMatch(r'(?-u:[\D])', 'A'), isTrue);
    expect(coreRegexHasMatch(r'(?-u:[\W])', '²'), isTrue);
    expect(coreRegexHasMatch(r'(?-u:[\S])', ' '), isFalse);
    expect(coreRegexHasMatch(r'\a', '\x07'), isTrue);
    expect(coreRegexHasMatch(r'\x41', 'A'), isTrue);
    expect(coreRegexHasMatch(r'[\x41]', 'A'), isTrue);
    expect(coreRegexHasMatch(r'[\x{1F600}]', '😀'), isTrue);
    expect(coreRegexHasMatch(r'\w', '²'), isFalse);
    expect(coreRegexHasMatch(r'\b²\b', ' ² '), isFalse);
    expect(coreRegexHasMatch(r'\w', '٣'), isTrue);
    expect(coreRegexHasMatch(r'\w', 'Ⅷ'), isTrue);
    expect(coreRegexHasMatch(r'\PN+', 'abc'), isTrue);
    expect(coreRegexHasMatch(r'\P{Greek}+', 'abc'), isTrue);
    expect(coreRegexHasMatch(r'\b{start-half}word', ' word'), isTrue);
    expect(coreRegexHasMatch(r'\b{end-half}word', 'word'), isFalse);
    expect(coreRegexHasMatch(r'[\p{Greek}&&\p{L}]+', 'αβ'), isTrue);
    expect(coreRegexHasMatch(r'[\p{Greek}--[α]]+', 'β'), isTrue);
    expect(coreRegexHasMatch(r'[\p{Greek}--[α]]+', 'α'), isFalse);
    expect(coreRegexHasMatch(r'[a-g~~b-h]', 'a'), isTrue);
    expect(coreRegexHasMatch(r'[a-g~~b-h]', 'h'), isTrue);
    expect(coreRegexHasMatch(r'[a-g~~b-h]', 'c'), isFalse);
    expect(coreRegexHasMatch(r'[\W&&a]', 'a'), isFalse);
    expect(coreRegexHasMatch(r'[\\W]', r'\'), isTrue);
    expect(coreRegexHasMatch(r'[\\W]', 'W'), isTrue);
    expect(coreRegexHasMatch(r'[\\W]', 'a'), isFalse);
    expect(coreRegexHasMatch(r'[a[b]]', 'a'), isTrue);
    expect(coreRegexHasMatch(r'[a[b]]', 'b'), isTrue);
    expect(coreRegexHasMatch(r'[a[b]]', 'c'), isFalse);
    expect(coreRegexHasMatch(r'[\W&&\p{Greek}]', 'α'), isFalse);
    expect(coreRegexHasMatch(r'[\p{Greek}&&\p{L}]', '1'), isFalse);
    expect(coreRegexHasMatch(r'(?m)a$', 'a\r\n'), isFalse);
    expect(coreRegexHasMatch(r'(?mR)a$', 'a\r\n'), isTrue);
    expect(coreRegexHasMatch(r'(?mR)^b', 'a\r\nb'), isTrue);
    expect(coreRegexHasMatch(r'(?mR)^\n', '\r\n'), isFalse);
    expect(coreRegexHasMatch(r'(?mR)$foo', 'x\r\nfoo'), isFalse);
    expect(coreRegexHasMatch(r'(?mR).', '\r'), isFalse);
    expect(coreRegexHasMatch('.', '\r'), isTrue);
    expect(coreRegexHasMatch('.', '\u2028'), isTrue);
    expect(coreRegexHasMatch(r'\(?i:foo\)', 'i:foo)'), isTrue);
    expect(coreRegexHasMatch('needle', 'hay'), isFalse);
  });

  test('absolute regex anchors never match inside a Unicode scalar', () {
    const emptyPatterns = [
      r'^$',
      r'(?i)^$',
      r'\A\z',
      r'(?i)\A\z',
      r'(?m)^$',
      r'(?mR)^$',
      r'(?m:^$)',
      r'(?mR:^$)',
      r'(?m:\A\z)',
      r'(?mR:\A\z)',
    ];
    const nonempty = ['x', '漢', 'e\u0301', '😀', 'x😀y', '😀😀'];
    for (final pattern in emptyPatterns) {
      expect(coreRegexHasMatch(pattern, ''), isTrue, reason: pattern);
      for (final text in nonempty) {
        expect(
          coreRegexHasMatch(pattern, text),
          isFalse,
          reason: '$pattern on $text',
        );
      }
    }
    for (final pattern in [r'^$', r'(?i)^$', r'\A\z', r'(?m:\A\z)']) {
      for (final text in ['\n', '\r\n', '😀\n', 'x\n']) {
        expect(
          coreRegexHasMatch(pattern, text),
          isFalse,
          reason: '$pattern on ${text.codeUnits}',
        );
      }
    }
    expect(coreRegexHasMatch(r'^😀$', '😀'), isTrue);
    expect(coreRegexHasMatch(r'^😀$', '😀\n'), isFalse);
    expect(coreRegexHasMatch(r'\A😀\z', '😀\r\n'), isFalse);
    expect(coreRegexHasMatch(r'(?m:^😀$)', 'x\n😀\ny'), isTrue);
    expect(coreRegexHasMatch(r'(?mR:^😀$)', 'x\r\n😀\r\ny'), isTrue);
    expect(coreRegexHasMatch(r'(?m:^$)', 'x\n\ny'), isTrue);
    expect(coreRegexHasMatch(r'(?mR:\A😀\z)', 'x\r\n😀\r\ny'), isFalse);
    expect(coreRegexHasMatch(r'\^\$', r'^$'), isTrue);
    expect(coreRegexHasMatch(r'^[\^$]{2}$', r'^$'), isTrue);
  });

  test(
    'registered regexp_fields keeps empty and nonempty Unicode distinct',
    () {
      final database = sqlite3.openInMemory();
      addTearDown(database.close);
      registerRegexFunctions(database);

      for (final pattern in [r'(?i)^$', r'(?i)\A\z', r'(?m:^$)', r'(?mR:^$)']) {
        for (final field in ['', 'x', 'e\u0301', '😀', 'x😀y', '😀😀']) {
          final expected = field.isEmpty ? 1 : 0;
          final direct = database.select(
            'SELECT regexp(?, ?) AS direct, regexp_tags(?, ?) AS tags',
            [pattern, field, pattern, field],
          ).single;
          expect(direct['direct'], expected, reason: '$pattern on $field');
          expect(direct['tags'], expected, reason: '$pattern on $field');
          expect(
            database.select('SELECT regexp_fields(?, ?, 1)', [
              pattern,
              'front\x1f$field',
            ]).single[0],
            expected,
            reason: '$pattern on $field',
          );
          expect(
            database.select('SELECT regexp_fields(?, ?, 0)', [
              pattern,
              'front\x1f$field',
            ]).single[0],
            0,
          );
        }
      }
    },
  );

  test('regexp_fields splits fields and optionally filters field ordinals', () {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    registerRegexFunctions(database);

    expect(
      database.select(r"SELECT regexp_fields('^c$', ?)", [
        'a\x1fb\x1fc',
      ]).single[0],
      1,
    );
    expect(
      database.select(r"SELECT regexp_fields('^c$', ?, 2)", [
        'a\x1fb\x1fc',
      ]).single[0],
      1,
    );
    expect(
      database.select(r"SELECT regexp_fields('^c$', ?, 2, 2)", [
        'a\x1fb\x1fc',
      ]).single[0],
      1,
    );
    expect(
      database.select(r"SELECT regexp_fields('^c$', ?, 1)", [
        'a\x1fb\x1fc',
      ]).single[0],
      0,
    );
    expect(
      database.select(r"SELECT regexp_fields('^b$', ?, 0, 1)", [
        'a\x1fb\x1fc',
      ]).single[0],
      1,
    );
    expect(
      database.select(r"SELECT regexp_fields('^$', ?)", ['a\x1f']).single[0],
      1,
    );
    expect(
      database.select(r"SELECT regexp_fields('^c$', ?, 8)", [
        'a\x1fb\x1fc',
      ]).single[0],
      0,
    );
  });

  test('regexp and regexp_tags match the Core SQL calling convention', () {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    registerRegexFunctions(database);

    expect(
      database.select("SELECT regexp('needle', 'hay needle')").single[0],
      1,
    );
    expect(database.select(r"SELECT regexp_tags('^b$', 'a  b')").single[0], 1);
    expect(database.select(r"SELECT regexp_tags('^$', 'a  b')").single[0], 1);
    expect(
      database
          .select(r"SELECT regexp_tags('a\tb', 'a' || char(9) || 'b')")
          .single[0],
      1,
    );
    expect(database.select(r"SELECT regexp_tags('^z$', 'a b')").single[0], 0);
  });

  test('invalid patterns, unsupported syntax, and invalid SQL types error', () {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    registerRegexFunctions(database);

    expect(
      () => database.select("SELECT regexp('[', 'text')"),
      throwsA(isA<SqliteException>()),
    );
    expect(
      () => database.select("SELECT regexp('(?=a)', 'a')"),
      throwsA(isA<SqliteException>()),
    );
    expect(
      () => database.select("SELECT regexp(1, 'a')"),
      throwsA(isA<SqliteException>()),
    );
    expect(
      () => database.select('SELECT regexp_tags(1, \'tags\')'),
      throwsA(isA<SqliteException>()),
    );
    expect(
      () => database.select("SELECT regexp_fields('a', 1)"),
      throwsA(isA<SqliteException>()),
    );
    expect(
      () => database.select("SELECT regexp_fields('a', 'a', -1)"),
      throwsA(isA<SqliteException>()),
    );
    expect(
      () => database.select('SELECT regexp_fields()'),
      throwsA(isA<SqliteException>()),
    );
  });

  test(
    'A10-09 directional aliases and disabled octal in real registered regex functions',
    () {
      final db = sqlite3.openInMemory();
      addTearDown(db.close);
      registerRegexFunctions(db);
      final failures = <String>[];
      for (final (pattern, value, expected) in directionalAliasCases()) {
        final expectedSql = expected ? 1 : 0;
        final sqliteResultCases = <(String, Object? Function())>[
          ('helper', () => coreRegexHasMatch(pattern, value) ? 1 : 0),
          (
            'regexp',
            () => db.select('SELECT regexp(?, ?)', [pattern, value]).single[0],
          ),
          (
            'regexp_fields ordinal 1',
            () => db.select('SELECT regexp_fields(?, ?, 1)', [
              pattern,
              'control\x1f$value',
            ]).single[0],
          ),
          // Tag atoms cannot contain a space or NUL. These are ordinary
          // tag values, while the NUL tests above are synthetic raw SQL.
          if (value.isNotEmpty &&
              !value.contains(' ') &&
              !value.contains('\x00'))
            (
              'regexp_tags',
              () => db.select('SELECT regexp_tags(?, ?)', [
                pattern,
                value,
              ]).single[0],
            ),
        ];
        for (final (label, run) in sqliteResultCases) {
          try {
            final actual = run();
            if (actual != expectedSql) {
              failures.add(
                '$label $pattern on ${value.codeUnits}: expected $expectedSql got $actual',
              );
            }
          } catch (error) {
            failures.add(
              '$label $pattern on ${value.codeUnits}: unexpected $error',
            );
          }
        }
      }
      // Verify the ordinal argument cannot match a different field and tags
      // preserve their actual whitespace-splitting semantics.
      for (final (sql, params, expected) in <(String, List<Object?>, int)>[
        ('SELECT regexp_fields(?, ?, 0)', [r'\<foo\>', 'foo\x1fother'], 1),
        ('SELECT regexp_fields(?, ?, 1)', [r'\<foo\>', 'foo\x1fother'], 0),
        ('SELECT regexp_fields(?, ?, 0)', [r'\<foo\>', 'suffixfoo\x1ffoo'], 0),
        ('SELECT regexp_fields(?, ?, 1)', [r'\<foo\>', 'suffixfoo\x1ffoo'], 1),
        ('SELECT regexp_fields(?, ?)', [r'\<foo\>', 'suffixfoo\x1ffoo'], 1),
        ('SELECT regexp_tags(?, ?)', [r'\<foo\>', ' other foo '], 1),
        ('SELECT regexp_tags(?, ?)', [r'\<foo\>', ' word_foo foo\u0301 '], 0),
        ('SELECT regexp_tags(?, ?)', [r'\<foo\>', ' 😀foo😀 '], 1),
      ]) {
        try {
          final actual = db.select(sql, params).single[0];
          if (actual != expected)
            failures.add('$sql $params expected $expected got $actual');
        } catch (error) {
          failures.add('$sql $params unexpected $error');
        }
      }
      for (final pattern in directionalAliasInvalidPatterns) {
        try {
          final actual = coreRegexHasMatch(pattern, 'word');
          failures.add('invalid helper $pattern returned $actual');
        } on FormatException {
          // The pinned grammar rejects the complete pattern.
        } catch (error) {
          failures.add('invalid helper $pattern wrong error $error');
        }
        for (final (sql, data) in [
          ('SELECT regexp(?, ?)', 'word'),
          ('SELECT regexp_fields(?, ?)', 'word\x1fother'),
          ('SELECT regexp_fields(?, ?, 1)', 'other\x1fword'),
          ('SELECT regexp_tags(?, ?)', ' word other '),
        ]) {
          try {
            final actual = db.select(sql, [pattern, data]).single[0];
            failures.add('invalid $sql / $pattern returned $actual');
          } on SqliteException {
            // Native callback error, not an empty result.
          } catch (error) {
            failures.add('invalid $sql / $pattern wrong error $error');
          }
          // Same connection and same UDF immediately recovers.
          expect(db.select(sql, [r'^word$', data]).single[0], 1, reason: sql);
        }
      }
      expect(failures, isEmpty);
    },
  );
}
