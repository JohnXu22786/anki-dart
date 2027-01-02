// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_collection_sqlite/src/regex_functions.dart';

// Shared synthetic cases for the native registered functions and the actual
// production helper compiled to JS. Fixed finite input; no match iteration.
Iterable<(String, String, bool)> boundaryEscapeCases() sync* {
  // Pinned regex-syntax 0.8.6 accepts escaped ASCII punctuation and control
  // characters except ASCII alphanumerics and the special < / > assertions.
  for (var code = 0; code <= 0x7f; code++) {
    if ((code >= 0x30 && code <= 0x39) ||
        (code >= 0x41 && code <= 0x5a) ||
        (code >= 0x61 && code <= 0x7a) ||
        code == 0x3c ||
        code == 0x3e) {
      continue;
    }
    final value = String.fromCharCode(code);
    final escaped = '\\' + value;
    for (final pattern in [
      '^' + escaped + r'$',
      '^[' + escaped + r']$',
      '(?x)^' + escaped + r'$',
      '(?x)^[' + escaped + r']$',
      '(?-u:^' + escaped + r'$)',
      '(?-u:^[' + escaped + r']$)',
    ]) {
      yield (pattern, value, true);
      yield (pattern, 'A', false);
    }
  }
  yield* const [
    (r'^\%$', '%', true),
    (r'^\\%$', r'\%', true),
    (r'^\\\%$', r'\%', true),
    (r'^\\\%$', '%', false),
    (r'^[\-\-\&\&\~\~]+$', '--&&~~', true),
    (r'^[\-\-\&\&\~\~]+$', 'A', false),
    (r'^[\%-\/]$', '&', true),
    (r'^[\%-\/]$', '0', false),
    (r'^[^\%]$', '%', false),
    (r'^[^\%]$', 'A', true),
    (r'^[\%&&[\%]]$', '%', true),
    (r'^[\%&&[\%]]$', 'A', false),
    (r'^[\%--[A]]$', '%', true),
    (r'^[\%--[A]]$', 'A', false),
    (r'^[\%~~[A]]$', 'A', true),
    (r'^[a[\%]]$', '%', true),
    ('(?x)^a # comment\n' + r'\#\ $', 'a# ', true),
    ('(?x)^a # comment\n' + r'\#\ $', 'a#', false),
    (r'(?i)^\p{L}\%$', 'A%', true),
    (r'^\u0061\%$', 'a%', true),
    (r'^\x41\%$', 'A%', true),
    (r'\B', '𐐀', false),
    (r'\B', '𐐀𐐨', true),
    (r'\B', 'a😀b', false),
    (r'\B', '😀', true),
    (r'\b', '😀😀', false),
    (r'\b', '𐐀', true),
    (r'𐐀\B𐐨', '𐐀𐐨', true),
    (r'𐐀\B😀', '𐐀😀', false),
    (r'😀\B😀', '😀😀', true),
    (r'^\B.$', '𐐀', false),
    (r'^\B.$', '😀', true),
    (r'(?-u:\B)', '𐐀', true),
    (r'(?-u:\b)', '𐐀', false),
    (r'(?-u:\B)', 'a', false),
    (r'(?-u:\b)a\b', 'aé', false),
    (r'(?-u:\b)a(?-u:\b)', 'aé', true),
    (r'(?-u:\b{start})', '𐐀', false),
    (r'(?-u:\b{end})', '𐐀', false),
    (r'(?-u:\b{start})a(?-u:\b{end})', 'éaé', true),
    (r'\b{start}a\b{end}', 'éaé', false),
    (r'\b{start}𐐀\b{end}', '😀𐐀😀', true),
    (r'\b{start}𐐀\b{end}', 'a𐐀b', false),
    (r'^.\b{start-half}.$', '𐐀😀', false),
    (r'^.\b{start-half}.$', '😀𐐀', true),
    (r'^.\b{end-half}.$', '😀𐐀', false),
    (r'^.\b{end-half}.$', '𐐀😀', true),
    (r'(?-u:^.\b{start-half}.$)', '𐐀😀', true),
    (r'(?-u:^.\b{end-half}.$)', '😀𐐀', true),
    (r'^\\b\{start\}$', r'\b{start}', true),
    (r'^\\b\{start\}$', 'b{start}', false),
    (r'^\\\b{start}word\b{end}$', r'\word', true),
  ];
  // Actual raw-hex diagnostics gave identical 8/27 mismatches on both
  // Native and JS before the fixed-width index repair. Keep all 27 controls.
  yield* const [
    (r'^\x41$', 'A', true),
    (r'^\x41$', 'AX', false),
    (r'^\x41$', 'B', false),
    (r'^\x41\*$', 'A*', true),
    (r'^\x41\*$', 'A', false),
    (r'^\x41\*$', 'AA', false),
    (r'^\x41\%$', 'A%', true),
    (r'^\x41\%$', 'AX', false),
    (r'^\x41Z$', 'AZ', true),
    (r'^\x41Z$', 'A', false),
    (r'^[\x41Z]$', 'A', true),
    (r'^[\x41Z]$', 'Z', true),
    (r'^[\x41Z]$', 'B', false),
    (r'^[\x41-\x43]$', 'A', true),
    (r'^[\x41-\x43]$', 'B', true),
    (r'^[\x41-\x43]$', 'C', true),
    (r'^[\x41-\x43]$', 'D', false),
    (r'^[Z\x41]$', 'Z', true),
    (r'^[Z\x41]$', 'A', true),
    (r'^[Z\x41]$', 'B', false),
    (r'^\x{41}$', 'A', true),
    (r'^\x{41}$', 'AX', false),
    (r'^\x{41}\*$', 'A*', true),
    (r'^\x{41}\*$', 'A', false),
    (r'^[\x{41}Z]$', 'Z', true),
    (r'^[\x{41}-\x{43}]$', 'B', true),
    (r'^[\x{41}-\x{43}]$', 'D', false),
  ];
  yield (r'\B', 'e\u0301', true);
  yield (r'\bfoo\b', 'foo\u200c', false);
  yield (r'\bfoo\b', 'foo\u200d', false);
}

// The original illegal escape controls are unchanged. Directional and numeric
// cases are independently covered below.
const boundaryEscapeInvalidPatterns = [
  r'\e',
  r'\q',
  r'\j',
  r'\8',
  r'\1',
  r'\é',
  r'\😀',
  r'[\e]',
  r'[\q]',
  r'[\8]',
  r'[\é]',
];

// Pinned regex-syntax 0.8.6 parse_escape (ASCII digits rejected with
// octal off), into_class_set_item (assertions invalid in a class), and
// HIR translate.rs (angle and braced directional boundaries share Look).
// Fixed bounded hasMatch only; the old 861 cases are unchanged.
Iterable<(String, String, bool)> directionalAliasCases() sync* {
  yield* const [
    (r'\<foo\>', 'foo', true),
    (r'\<foo\>', '😀foo😀', true),
    (r'\<foo\>', 'swordfoo', false),
    (r'\<foo\>', 'foobar', false),
    (r'\<foo\>', 'foo_', false),
    (r'\<foo\>', 'foo\u0301', false),
    (r'\<foo\>', 'foo\u200c', false),
    (r'\<foo\>', 'foo\u200d', false),
    (r'\<foo\>', 'éfooé', false),
    (r'\<foo', 'foobar', true),
    (r'\<foo', 'swordfoo', false),
    (r'foo\>', 'swordfoo', true),
    (r'foo\>', 'foobar', false),
    (r'(?-u:\<foo\>)', 'éfooé', true),
    (r'(?-u:\<foo\>)', 'afooé', false),
    (r'(?-u:\<foo\>)', 'éfoobar', false),
    (r'(?-u:\<)foo\>', 'éfooé', false),
    (r'\<foo(?-u:\>)', 'éfooé', false),
    (r'(?-u:\<)foo(?-u:\>)', 'éfooé', true),
    (r'\<𐐀\>', '𐐀', true),
    (r'\<𐐀\>', '😀𐐀😀', true),
    (r'\<𐐀\>', 'a𐐀b', false),
    (r'\<𐐀\>', '𐐀𐐨', false),
    (r'(?i)\<𐐨\>', '𐐀', true),
    (r'\<', '😀', false),
    (r'\>', '😀', false),
    (r'\<', '', false),
    (r'\>', '', false),
    (r'(?-u:\<)', '𐐀', false),
    (r'(?-u:\>)', '𐐀', false),
    (r'^.\<.$', '😀𐐀', true),
    (r'^.\<.$', '𐐀😀', false),
    (r'^.\>.$', '𐐀😀', true),
    (r'^.\>.$', '😀𐐀', false),
    (r'^\<.$', '𐐀', true),
    (r'^.\>$', '𐐀', true),
    (r'^\<.$', '😀', false),
    (r'^.\>$', '😀', false),
    (r'^\\0$', r'\0', true),
    (r'^\\0$', '0', false),
    (r'^\\0$', '\x00', false),
    (r'^\\0$', '00', false),
    (r'^[\\0]$', r'\', true),
    (r'^[\\0]$', '0', true),
    (r'^[\\0]$', '\x00', false),
    (r'^\\<$', r'\<', true),
    (r'^\\<$', '<', false),
    (r'^\\>$', r'\>', true),
    (r'^\\>$', '>', false),
    (r'^\\\<foo\>$', r'\foo', true),
    (r'^\\\<foo\>$', 'foo', false),
    (r'^[\\<>]$', r'\', true),
    (r'^[\\<>]$', '<', true),
    (r'^[\\<>]$', '>', true),
    (r'^[\\<>]$', 'a', false),
    (r'^\x00$', '\x00', true),
    (r'^\x00$', '0', false),
    (r'^\x00$', r'\0', false),
    (r'^[\x00]$', '\x00', true),
    (r'^[\x00]$', '0', false),
    (r'^\x{0}$', '\x00', true),
    (r'^[\x{0}]$', '\x00', true),
    (r'^\x3c$', '<', true),
    (r'^\x3e$', '>', true),
    (r'(?-u:^\x00$)', '\x00', true),
    ('(?x)# ignored ' + r'\0 \< \>' + '\n' + r'^word$', 'word', true),
    ('(?x)# ignored ' + r'\0 \< \>' + '\n' + r'^word$', 'sword', false),
    ('(?x:# ignored ' + r'\0' + '\n' + r'\<word\>)', 'word', true),
    ('(?x:# ignored ' + r'\0' + '\n' + r'\<word\>)', 'sword', false),
    ('(?x)^[# ignored ' + r'\0 \< \>' + '\n' + r'a]$', 'a', true),
    ('(?x)^[# ignored ' + r'\0 \< \>' + '\n' + r'a]$', '0', false),
    // Moving the numeric rejection to the active escape lexer must not
    // reject digits in ignored comments, even inside extended classes.
    ('(?x)# ignored ' + r'\1/\9' + '\n' + r'^word$', 'word', true),
    ('(?x)# ignored ' + r'\1/\9' + '\n' + r'^word$', 'sword', false),
    ('(?x)^[# ignored ' + r'\1/\9' + '\n' + r'a]$', 'a', true),
    ('(?x)^[# ignored ' + r'\1/\9' + '\n' + r'a]$', '9', false),
    (r'^\\1$', r'\1', true),
    (r'^\\9$', r'\9', true),
    (r'^[\\19]$', r'\', true),
    (r'^[\\19]$', '9', true),
  ];
}

// Actual octal is disabled by Core's Regex::new. Raw backslash parity
// is significant: these are escape tokens, not escaped literal backslashes.
const directionalAliasInvalidPatterns = [
  r'\0',
  r'\00',
  r'\000',
  r'\01',
  r'\07',
  r'\08',
  r'\09',
  r'[\0]',
  r'[\00]',
  r'[\07]',
  r'[\08]',
  r'[\09]',
  r'\\\0',
  r'[\\\0]',
  r'(?-u:\0)',
  r'(?-u:[\0])',
  r'(?x)\0',
  r'(?x)[\0]',
  r'(?x:(?-x:\0))',
  r'[\<]',
  r'[\>]',
  r'[[\<]]',
  r'[[\>]]',
  r'[a-\>]',
  r'(?-u:[\<])',
  r'(?x)[\<]',
  r'\1',
  r'[\1]',
  r'\2',
  r'\3',
  r'\4',
  r'\5',
  r'\6',
  r'\7',
  r'\8',
  r'\9',
  r'[\2]',
  r'[\3]',
  r'[\4]',
  r'[\5]',
  r'[\6]',
  r'[\7]',
  r'[\8]',
  r'[\9]',
  r'\\\9',
  r'[\\\9]',
  r'(?x:(?-x:\9))',
];

void checkDirectionalAliasSmoke() {
  final failures = <String>[];
  var count = 0;
  for (final (pattern, value, expected) in directionalAliasCases()) {
    try {
      final actual = coreRegexHasMatch(pattern, value);
      if (actual != expected) {
        failures.add(
          '$pattern on ${value.codeUnits}: expected $expected got $actual',
        );
      }
    } catch (error) {
      failures.add('$pattern on ${value.codeUnits}: unexpected $error');
    }
    count++;
  }
  for (final pattern in directionalAliasInvalidPatterns) {
    try {
      final result = coreRegexHasMatch(pattern, 'word');
      failures.add('invalid $pattern returned $result');
    } on FormatException {
      // The backend must reject this syntax, not silently return no matches.
    } catch (error) {
      failures.add('invalid $pattern wrong error $error');
    }
    count++;
  }
  if (failures.isNotEmpty) {
    throw StateError(
      'A10-09 directional/numeric escape failures ($count):\n${failures.join('\n')}',
    );
  }
  print('A10-09 directional/numeric escape helper: $count cases passed');
}

void main() {
  var count = 0;
  for (final (pattern, value, expected) in boundaryEscapeCases()) {
    final actual = coreRegexHasMatch(pattern, value);
    if (actual != expected) {
      throw StateError(
        'Unexpected regex result: $pattern / ' +
            value.codeUnits.toString() +
            ' expected $expected, got $actual',
      );
    }
    count++;
  }
  for (final pattern in boundaryEscapeInvalidPatterns) {
    try {
      coreRegexHasMatch(pattern, 'x');
    } on FormatException {
      count++;
      continue;
    }
    throw StateError('Invalid regex accepted: $pattern');
  }
  print('A10-09 bounded production regex helper: $count cases passed');
  checkDirectionalAliasSmoke();
}
