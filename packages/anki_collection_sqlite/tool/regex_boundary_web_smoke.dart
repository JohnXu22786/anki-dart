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

// \0 and \< / \> are separate known compatibility gaps, not newly accepted
// or asserted correct here. These escapes are genuinely illegal in Core.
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
}
