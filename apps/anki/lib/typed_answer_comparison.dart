/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
// Behavior follows Anki rslib/src/typeanswer.rs (Ankitects and contributors).
import 'dart:convert';

import 'package:html/parser.dart' show parseFragment;
import 'package:unorm_dart/unorm_dart.dart' as unorm;

final _mark = RegExp(r'\p{M}', unicode: true);

List<String> _letters(String value, bool combining) {
  if (combining) {
    return unorm.nfc(value).runes.map(String.fromCharCode).toList();
  }
  final out = <String>[];
  for (final rune in unorm.nfkd(value).runes) {
    final char = String.fromCharCode(rune);
    if (_mark.hasMatch(char)) {
      if (out.isNotEmpty) out.last += char;
    } else {
      out.add(char);
    }
  }
  return out;
}

String compareSqliteTypedAnswer(
  String expected,
  String provided, {
  required bool combining,
}) {
  final fragment = parseFragment(
    expected
        .replaceAll(RegExp(r'\[sound:[^\]]*\]|\[anki:play:[^\]]*\]'), '')
        .replaceAll(
          RegExp(r'(\n|<br\s?/?>|</?div>)+', caseSensitive: false),
          ' ',
        ),
  );
  for (final node in fragment.querySelectorAll('style,script')) {
    node.remove();
  }
  final plain = (fragment.text ?? '').replaceAll('\u00a0', ' ').trim();
  String escape(String text) => const HtmlEscape().convert(text);
  String wrap(String text) => '<code id=typeans>$text</code>';
  if (provided.isEmpty) return wrap(escape(plain));
  final original = _letters(plain, combining);
  List<int> keys(List<String> chars) =>
      chars.map((s) => s.runes.first).toList();
  final a = keys(_letters(provided, combining));
  final b = keys(original);
  String span(String kind, String text) {
    if (text.isEmpty) return '';
    final prefix = _mark.matchAsPrefix(text) == null ? '' : '\u00a0';
    return '<span class=type$kind>$prefix${escape(text)}</span>';
  }

  if (String.fromCharCodes(a) == String.fromCharCodes(b)) {
    return wrap(span('Good', combining ? unorm.nfc(plain) : plain));
  }
  final top = StringBuffer(), bottom = StringBuffer();
  // Match contiguous runs first, with a work bound for very large pasted text.
  var budget = 2000000;
  void diff(int x, int endX, int y, int endY, int depth) {
    var best = 0, left = x, right = y;
    if (depth < 64 &&
        (endX - x) * (endY - y) <= budget &&
        x < endX &&
        y < endY) {
      budget -= (endX - x) * (endY - y);
      final lengths = List.filled(endY - y + 1, 0);
      for (var i = x; i < endX; i++) {
        var prev = 0;
        for (var j = y; j < endY; j++) {
          final k = j - y + 1;
          final old = lengths[k];
          lengths[k] = a[i] == b[j] ? prev + 1 : 0;
          prev = old;
          if (lengths[k] > best) {
            best = lengths[k];
            left = i - best + 1;
            right = j - best + 1;
          }
        }
      }
    }
    if (best == 0 && depth < 64 && (endX - x) * (endY - y) > budget) {
      // Anchor long matching blocks at either occurrence of an 8-rune
      // window. Cap extension work even on highly repetitive pasted text.
      const width = 8;
      final first = <String, int>{}, last = <String, int>{};
      for (var j = y; j + width <= endY; j++) {
        final key = String.fromCharCodes(b, j, j + width);
        first.putIfAbsent(key, () => j);
        last[key] = j;
      }
      var fuel = 4 * (endX - x + endY - y);
      for (var i = x; i + width <= endX && fuel > 0; i++) {
        final key = String.fromCharCodes(a, i, i + width);
        for (final j in {first[key], last[key]}) {
          if (j == null) continue;
          var length = width;
          while (i + length < endX &&
              j + length < endY &&
              fuel-- > 0 &&
              a[i + length] == b[j + length]) {
            length++;
          }
          if (length > best) {
            best = length;
            left = i;
            right = j;
          }
        }
        if (best >= endX - i) break;
      }
    }
    if (best == 0) {
      top.write(
        x == endX
            ? span('Missed', '-' * (endY - y))
            : span('Bad', String.fromCharCodes(a, x, endX)),
      );
      bottom.write(span('Missed', original.sublist(y, endY).join()));
      return;
    }
    diff(x, left, y, right, depth + 1);
    top.write(span('Good', String.fromCharCodes(a, left, left + best)));
    bottom.write(span('Good', original.sublist(right, right + best).join()));
    diff(left + best, endX, right + best, endY, depth + 1);
  }

  var first = 0, lastA = a.length, lastB = b.length;
  if (lastA * lastB > budget) {
    while (first < lastA && first < lastB && a[first] == b[first]) {
      first++;
    }
    while (lastA > first && lastB > first && a[lastA - 1] == b[lastB - 1]) {
      lastA--;
      lastB--;
    }
  }
  top.write(span('Good', String.fromCharCodes(a, 0, first)));
  bottom.write(span('Good', original.take(first).join()));
  diff(first, lastA, first, lastB, 0);
  top.write(span('Good', String.fromCharCodes(a, lastA)));
  bottom.write(span('Good', original.skip(lastB).join()));
  return wrap('$top<br><span id=typearrow>&darr;</span><br>$bottom');
}
