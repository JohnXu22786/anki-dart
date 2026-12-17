/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'package:anki_app/typed_answer_comparison.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('long shared runs survive the matching work limit', () {
    final shifted = 'ab' * 750;
    expect(
      compareSqliteTypedAnswer(
        'x${shifted}yz',
        'uv${shifted}w',
        combining: true,
      ),
      contains('class=typeGood>$shifted</span>'),
    );
    final side = 'x' * 1500;
    expect(
      compareSqliteTypedAnswer('a${side}b', 'c${side}d', combining: true),
      contains('class=typeGood>$side</span>'),
    );
    final result = compareSqliteTypedAnswer(
      '${side}b$side',
      '${side}c$side',
      combining: true,
    );
    expect(result, contains('class=typeBad>c</span>'));
    expect(result, contains('class=typeMissed>b</span>'));
  });
  test('SQLite compares accents with Core nc semantics', () {
    expect(
      compareSqliteTypedAnswer('<b>café</b>', 'cafe', combining: false),
      '<code id=typeans><span class=typeGood>café</span></code>',
    );
    expect(
      compareSqliteTypedAnswer('café', 'cafe', combining: true),
      contains('class=typeBad>e</span>'),
    );
    expect(
      compareSqliteTypedAnswer('café', 'cafe\u0301', combining: true),
      isNot(contains('typeBad')),
    );
  });
  test(
    'SQLite shows escaped missing text, empty answers, and sound markers',
    () {
      expect(
        compareSqliteTypedAnswer('abc', 'ac', combining: true),
        contains('class=typeMissed>-</span>'),
      );
      expect(
        compareSqliteTypedAnswer('a<br>b[sound:x]', '', combining: true),
        '<code id=typeans>a b</code>',
      );
      expect(
        compareSqliteTypedAnswer('x', '<script>', combining: true),
        contains('&lt;script&gt;'),
      );
    },
  );
}
