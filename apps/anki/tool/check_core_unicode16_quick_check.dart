// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/core_unicode16_quick_check.dart';

void runCoreUnicode16BoundaryChecks() {
  void check(bool actual, bool expected, String description) {
    if (actual != expected) {
      throw StateError('$description: expected $expected, got $actual');
    }
  }

  final fieldCases = <(String, bool, bool, String)>[
    ('', true, true, 'empty field'),
    ('ascii\n\t', true, true, 'LF and TAB retained'),
    ('中文 😀 <img src="a.png">', true, true, 'CJK/media/astral'),
    ('\u00e9', true, true, 'precomposed Latin'),
    ('e\u0301', false, true, 'decomposed letter'),
    ('\u0301', false, true, 'Maybe combining mark'),
    ('\u0340', false, true, 'NFC No'),
    ('\u0345\u0315', false, true, 'combining order cannot be proven'),
    ('\u0315\u0316', false, true, 'decreasing CCC, both QC Yes'),
    ('\u0316\u0315', true, true, 'increasing CCC, both QC Yes'),
    ('\u0315a\u0316', true, true, 'ASCII CCC reset'),
    ('\u0315中\u0316', true, true, 'CJK CCC reset'),
    ('\uac00', true, true, 'precomposed Hangul'),
    ('\u1100\u1161', false, true, 'Hangul Jamo composition'),
    ('\u{10FFFF}', true, true, 'Unicode16 default scalar'),
    ('\u{1CCFA}', true, true, 'unassigned in Unicode16, inert default'),
    (String.fromCharCodes([0xd800]), false, false, 'unpaired high surrogate'),
    (String.fromCharCodes([0xdc00]), false, false, 'unpaired low surrogate'),
    (
      String.fromCharCodes([0xd800, 0x61]),
      false,
      false,
      'high surrogate followed by ASCII',
    ),
    ('\ufffd', true, true, 'literal replacement character is valid'),
  ];
  for (final (value, whenEnabled, whenDisabled, description) in fieldCases) {
    check(
      isCoreNoteFieldUnchanged(value, normalizeText: true),
      whenEnabled,
      '$description, NFC enabled',
    );
    check(
      isCoreNoteFieldUnchanged(value, normalizeText: false),
      whenDisabled,
      '$description, NFC disabled',
    );
  }
  for (final cp in [...List.generate(32, (i) => i), 0x7f]) {
    for (final normalize in [true, false]) {
      check(
        isCoreNoteFieldUnchanged(
          String.fromCharCode(cp),
          normalizeText: normalize,
        ),
        cp == 0x09 || cp == 0x0a,
        'ASCII control $cp, NFC=$normalize',
      );
    }
  }
  for (final raw in [
    [0xc0, 0xaf], // overlong
    [0xed, 0xa0, 0x80], // encoded surrogate
    [0xf4, 0x90, 0x80, 0x80], // > 10FFFF
    [0xf0, 0x9f], // truncated
    [0x80], // orphan continuation
    [0xff], // invalid prefix
  ]) {
    for (final normalize in [true, false]) {
      check(
        areCoreNoteFieldBytesUnchanged(
          Uint8List.fromList(raw),
          normalizeText: normalize,
        ),
        false,
        'malformed UTF-8 $raw, NFC=$normalize',
      );
    }
  }
  check(
    areCoreNoteFieldBytesUnchanged(
      Uint8List.fromList(utf8.encode('中文\ufffd\n')),
      normalizeText: true,
    ),
    true,
    'valid UTF-8 and literal replacement character',
  );
  check(
    areCoreNoteFieldBytesUnchanged(
      Uint8List.fromList(utf8.encode('\ufeff\ufeff中文')),
      normalizeText: true,
    ),
    true,
    'leading literal BOMs must round-trip',
  );
  check(
    areCoreNoteFieldBytesUnchanged(
      Uint8List.fromList(utf8.encode('\ufeffe\u0301')),
      normalizeText: true,
    ),
    false,
    'literal BOM must not hide decomposed field',
  );
}

/// Checks the actual Dart predicate on every Unicode 16 conformance column.
/// The offline generator verifies this exact input's SHA-256 before use.
void checkConformanceVectors(File file) {
  final lines = file.readAsLinesSync(encoding: utf8);
  if (!lines.first.startsWith('# NormalizationTest-16.0.0.txt')) {
    throw StateError('Unexpected Unicode version');
  }
  var rows = 0;
  var accepted = 0;
  var falseNegatives = 0;
  for (final line in lines) {
    final text = line.split('#').first.trim();
    if (text.isEmpty || text.startsWith('@')) continue;
    final vectors = text.split(';').take(5).map((part) {
      return String.fromCharCodes(
        part
            .trim()
            .split(RegExp(r'\s+'))
            .map((hex) => int.parse(hex, radix: 16)),
      );
    }).toList();
    if (vectors.length != 5) throw StateError('Malformed vector');
    rows++;
    for (var col = 0; col < 5; col++) {
      final expected = vectors[col] == vectors[col < 3 ? 1 : 3];
      if (isProvablyNfcUnicode16(vectors[col])) {
        if (!expected) throw StateError('Accepted non-NFC vector: $text');
        accepted++;
      } else if (expected) {
        falseNegatives++;
      }
    }
  }
  if ((rows, accepted, falseNegatives) != (19965, 64461, 4257)) {
    throw StateError(
      'Unexpected conformance totals: $rows/$accepted/$falseNegatives',
    );
  }
  stdout.writeln(
    'Dart conformance: ${rows * 5} columns, $accepted accepted, '
    '0 false positives, $falseNegatives conservative false negatives.',
  );
}

void main(List<String> args) {
  if (args.length > 1) {
    throw ArgumentError('Pass optional Unicode16 NormalizationTest.txt path');
  }
  runCoreUnicode16BoundaryChecks();
  stdout.writeln('Core Unicode16 boundary checks passed.');
  if (args.isNotEmpty) checkConformanceVectors(File(args.single));
}
