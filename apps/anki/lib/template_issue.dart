/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_backend_models/anki_backend_models.dart'
    show isClozeConditional;

/// Returns the span of the first unbalanced conditional or template delimiter.
///
/// Conditional tags may be nested. Anki's `{{=<% %>=}}` syntax changes the
/// opening and closing delimiters for subsequent tags.
({int start, int end})? templateIssue(
  String source, [
  List<String> fields = const [],
  int? ordinal = 1,
]) {
  var open = '{{';
  var close = '}}';
  final stack = <({String name, int start, int end})>[];
  const directive = '{{=<% %>=}}';
  var cursor = source.length - source.trimLeft().length;
  while (source.startsWith(directive, cursor)) {
    open = '<%';
    close = '%>';
    cursor += directive.length;
  }

  while (cursor < source.length) {
    final start = source.indexOf(open, cursor);
    if (start < 0) break;
    final comment = source.indexOf('<!--', cursor);
    if (comment >= 0 && comment < start) {
      final end = source.indexOf('-->', comment + 4);
      cursor = end < 0 ? comment + 4 : end + 3;
      continue;
    }
    final contentStart = start + open.length;
    final end = source.indexOf(close, contentStart);
    if (end < 0) break;

    final raw = source.substring(contentStart, end);
    final tag = raw.replaceFirst(RegExp(r'^\{+'), '').trim();
    final tagEnd = end + close.length;

    final conditional = RegExp(r'^[#^/]').hasMatch(tag);
    final key = conditional ? tag.substring(1).trim() : tag.split(':').last;
    if (key.isEmpty && !tag.contains(':')) return (start: start, end: tagEnd);
    if (fields.isNotEmpty &&
        key.isNotEmpty &&
        !fields.contains(key) &&
        (conditional || key != 'FrontSide') &&
        !const {
          'Tags',
          'Type',
          'Deck',
          'Subdeck',
          'Card',
          'CardID',
          'CardFlag',
        }.contains(key) &&
        (ordinal == null || key != 'c$ordinal') &&
        !((conditional || ordinal == null) && isClozeConditional(key))) {
      return (start: start, end: tagEnd);
    }
    if (tag.startsWith('#') || tag.startsWith('^')) {
      stack.add((name: tag.substring(1).trim(), start: start, end: tagEnd));
    } else if (tag.startsWith('/')) {
      final name = tag.substring(1).trim();
      if (stack.isEmpty || stack.last.name != name) {
        return (start: start, end: tagEnd);
      }
      stack.removeLast();
    }
    cursor = tagEnd;
  }

  if (stack.isNotEmpty) {
    final issue = stack.first;
    return (start: issue.start, end: issue.end);
  }
  return null;
}
