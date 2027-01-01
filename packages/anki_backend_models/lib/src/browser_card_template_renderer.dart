// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright: Ankitects Pty Ltd and contributors
// License: GNU AGPL, version 3 or later; http://www.gnu.org/licenses/agpl.html

import 'dart:typed_data';

import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as proto;
import 'package:fixnum/fixnum.dart';
import 'package:unorm_dart/unorm_dart.dart' as unorm;

import 'card.dart';
import 'card_template.dart';
import 'blake3.dart';
import 'field_is_empty.dart';
import 'html_entity_decoder.dart';
import 'note.dart';
import 'notetype.dart';
import 'note_field.dart';
import 'unicode_casefold.dart';

/// The rendered sides needed by the Card Browser before Core's HTML-to-text
/// conversion is applied by the host row projector.
final class BrowserCardSides {
  const BrowserCardSides._({
    this.questionHtml,
    this.answerHtml,
    this.unavailableReason,
  });

  const BrowserCardSides.available(String question, String answer)
      : this._(questionHtml: question, answerHtml: answer);

  const BrowserCardSides.unavailable(String reason)
      : this._(unavailableReason: reason);

  final String? questionHtml;
  final String? answerHtml;
  final String? unavailableReason;

  bool get isAvailable => unavailableReason == null;
}

/// Renders a selected card with Anki Core's browser template formats.
///
/// This is platform-neutral. It returns an explicit unavailable result for a
/// Core-reported template error, missing field, or unsupported template
/// feature. Syntax that Core tokenizes as literal text is preserved verbatim.
final class BrowserCardTemplateRenderer {
  const BrowserCardTemplateRenderer();

  /// Study and preview share the card layout, never the list column overrides.
  BrowserCardSides renderStudy({
    required Note note,
    required Card card,
    required Notetype notetype,
    required String deckName,
    required String Function(String) frontSideContent,
  }) {
    final sides = render(
      note: note,
      card: card,
      notetype: notetype,
      deckName: deckName,
      useBrowserFormats: false,
      includeFrontSide: true,
      frontSideContent: frontSideContent,
      prettifyAv: false,
      rejectCustomFilters: true,
    );
    if (!sides.isAvailable) return sides;
    String wrap(String html) =>
        studyHtml(html, notetype.config.css, card.templateIdx);
    return BrowserCardSides.available(
      wrap(sides.questionHtml!),
      wrap(sides.answerHtml!),
    );
  }

  static String studyHtml(String html, String css, int ordinal) {
    final style = css.isEmpty ? '' : '<style>\n$css\n</style>';
    return '$style<div class="card card${ordinal + 1}">$html</div>';
  }

  BrowserCardSides render({
    required Note note,
    required Card card,
    required Notetype notetype,
    String deckName = '(Deck)',
    bool useBrowserFormats = true,
    bool includeFrontSide = false,
    String Function(String)? frontSideContent,
    bool prettifyAv = true,
    bool rejectCustomFilters = false,
  }) {
    final template = _templateFor(notetype, card);
    if (template == null) {
      return const BrowserCardSides.unavailable('missing-template');
    }
    if (note.fields.length < notetype.fields.length) {
      return const BrowserCardSides.unavailable('missing-note-field');
    }

    final fields = <String, String>{};
    for (var i = 0; i < notetype.fields.length; i++) {
      fields[notetype.fields[i].name] = note.fields[i];
    }
    void addSpecial(String name, String value) =>
        fields.putIfAbsent(name, () => value);
    addSpecial('Tags', note.tags.join(' '));
    addSpecial('Type', notetype.name);
    addSpecial('Deck', deckName);
    addSpecial('Subdeck', deckName.split('::').last);
    addSpecial('Card', template.name);
    addSpecial('CardID', card.id.toString());
    addSpecial('CardFlag', 'flag${card.flags}');
    fields.putIfAbsent('c${card.templateIdx + 1}', () => '1');

    final nonempty = <String>{
      for (final entry in fields.entries)
        if (!fieldIsEmpty(entry.value)) entry.key,
    };
    try {
      final question = _renderSide(
        useBrowserFormats
            ? _browserFormat(
                template.config.qFormatBrowser, template.config.qFormat)
            : template.config.qFormat,
        fields,
        nonempty,
        card.templateIdx,
        null,
        rejectCustomFilters,
      );
      final answer = _renderSide(
        useBrowserFormats
            ? _browserFormat(
                template.config.aFormatBrowser, template.config.aFormat)
            : template.config.aFormat,
        fields,
        nonempty,
        card.templateIdx,
        includeFrontSide ? (frontSideContent?.call(question) ?? question) : '',
        rejectCustomFilters,
      );
      if (notetype.isCloze &&
          !_containsClozeOrdinal(fields.values, card.templateIdx + 1)) {
        return const BrowserCardSides.unavailable('missing-cloze');
      }
      return BrowserCardSides.available(
        prettifyAv ? _prettifyAv(question) : question,
        prettifyAv ? _prettifyAv(answer) : answer,
      );
    } on _TemplateFailure catch (error) {
      return BrowserCardSides.unavailable(error.reason);
    }
  }

  CardTemplate? _templateFor(Notetype notetype, Card card) {
    if (notetype.isCloze) {
      return notetype.templates.isEmpty ? null : notetype.templates.first;
    }
    return card.templateIdx >= 0 && card.templateIdx < notetype.templates.length
        ? notetype.templates[card.templateIdx]
        : null;
  }
}

/// A source edit is expressed in UTF-16 code units of the original side.
/// No template serialization or literal-text substitution is performed.
final class FieldRenameSpan {
  const FieldRenameSpan._(this.start, this.end, this.before, this.after);

  final int start;
  final int end;
  final String before;
  final String after;
}

enum FieldRenameTemplateSide {
  question,
  answer,
  browserQuestion,
  browserAnswer
}

/// An immutable preview of one actual template side. Empty browser overrides
/// stay empty; callers must not materialize their standard-format fallback.
final class FieldRenameSideProposal {
  FieldRenameSideProposal._({
    required this.templateOrdinal,
    required this.templateId,
    required this.templateName,
    required this.side,
    required this.before,
    required this.after,
    required List<FieldRenameSpan> edits,
  }) : edits = List.unmodifiable(edits);

  final int templateOrdinal;
  final Int64 templateId;
  final String templateName;
  final FieldRenameTemplateSide side;
  final String before;
  final String after;
  final List<FieldRenameSpan> edits;
}

/// Pure planning result, not authority to write a collection. A caller must
/// re-plan from the exact current type under its real transaction admission.
final class FieldRenameProposal {
  FieldRenameProposal._({
    required this.notetypeId,
    required this.fieldOrdinal,
    required this.fieldId,
    required this.oldName,
    required this.newName,
    required List<FieldRenameSideProposal> sides,
  }) : sides = List.unmodifiable(sides);

  final NotetypeId notetypeId;
  final int fieldOrdinal;
  final Int64 fieldId;
  final String oldName;
  final String newName;
  final List<FieldRenameSideProposal> sides;

  bool get isNoop => oldName == newName;
}

/// Explicit refusal of an unproven source shape. The existing renderer keeps
/// its tolerant read-only behavior; only this edit planner is strict.
final class FieldRenameUnsupported implements Exception {
  const FieldRenameUnsupported(this.reason);
  final String reason;

  @override
  String toString() => 'FieldRenameUnsupported: $reason';
}

/// Plan an exact field-name change over all four sides of every template.
/// The source type is never modified. No implicit name cleanup is accepted:
/// the caller may explicitly apply the desired input policy before planning.
FieldRenameProposal planFieldRename({
  required Notetype notetype,
  required int fieldOrdinal,
  required Int64 fieldId,
  required String newName,
}) {
  if (notetype.id.value == Int64.ZERO ||
      fieldOrdinal < 0 ||
      fieldOrdinal >= notetype.fields.length ||
      notetype.templates.isEmpty ||
      notetype.isImageOcclusion) {
    throw const FieldRenameUnsupported('unsupported-type-identity');
  }
  final fieldNames = <String>{};
  final foldedNames = <String>{};
  final fieldIds = <Int64>{};
  for (var ordinal = 0; ordinal < notetype.fields.length; ordinal++) {
    final field = notetype.fields[ordinal];
    if (field.ord != ordinal ||
        !field.config.hasId() ||
        field.config.id == Int64.ZERO ||
        !fieldIds.add(field.config.id) ||
        !_isRenameFieldName(field.name) ||
        !fieldNames.add(field.name) ||
        !foldedNames.add(unicodeCaseFold(field.name))) {
      throw const FieldRenameUnsupported('ambiguous-field-identity');
    }
  }
  final target = notetype.fields[fieldOrdinal];
  if (target.config.id != fieldId) {
    throw const FieldRenameUnsupported('field-identity-mismatch');
  }
  final oldName = target.name;
  if (!_isRenameFieldName(newName) ||
      notetype.fields.any((field) =>
          field.ord != fieldOrdinal &&
          unicodeCaseFold(field.name) == unicodeCaseFold(newName))) {
    throw const FieldRenameUnsupported('invalid-or-duplicate-field-name');
  }
  final nextNames = {...fieldNames}..remove(oldName);
  nextNames.add(newName);
  final templateIds = <Int64>{};
  final sides = <FieldRenameSideProposal>[];
  for (var ordinal = 0; ordinal < notetype.templates.length; ordinal++) {
    final template = notetype.templates[ordinal];
    if (template.ord != ordinal ||
        !template.config.hasId() ||
        template.config.id == Int64.ZERO ||
        !templateIds.add(template.config.id)) {
      throw const FieldRenameUnsupported('ambiguous-template-identity');
    }
    final formats = <FieldRenameTemplateSide, String>{
      FieldRenameTemplateSide.question: template.config.qFormat,
      FieldRenameTemplateSide.answer: template.config.aFormat,
      FieldRenameTemplateSide.browserQuestion: template.config.qFormatBrowser,
      FieldRenameTemplateSide.browserAnswer: template.config.aFormatBrowser,
    };
    for (final entry in formats.entries) {
      final before = entry.value;
      final edits = <FieldRenameSpan>[];
      var after = before;
      if (oldName != newName) {
        final tokens = _renameTokens(before, fieldNames);
        for (final token in tokens) {
          if (token.key != oldName) continue;
          if (token.filters.contains('hint') &&
              (!_safeHintRenameName(oldName) ||
                  !_safeHintRenameName(newName) ||
                  !_supportedHintRenameFilters(token.filters))) {
            // The stock hint filter emits its label as HTML text and derives
            // a DOM ID from the input plus that label. Only admit its proven
            // direct/outermost form with safe names and key-independent input.
            throw const FieldRenameUnsupported('unsupported-hint-rename');
          }
          edits.add(FieldRenameSpan._(
            token.start,
            token.end,
            oldName,
            newName,
          ));
        }
        final output = StringBuffer();
        var cursor = 0;
        for (final edit in edits) {
          if (edit.start < cursor ||
              before.substring(edit.start, edit.end) != edit.before) {
            throw const FieldRenameUnsupported('span-mismatch');
          }
          output.write(before.substring(cursor, edit.start));
          output.write(edit.after);
          cursor = edit.end;
        }
        output.write(before.substring(cursor));
        after = output.toString();
        final checked = _renameTokens(after, nextNames);
        if (tokens.length != checked.length) {
          throw const FieldRenameUnsupported('rename-token-shape-changed');
        }
        for (var index = 0; index < tokens.length; index++) {
          final original = tokens[index];
          final actual = checked[index];
          final expected = original.key == oldName ? newName : original.key;
          if (actual.kind != original.kind ||
              actual.negated != original.negated ||
              actual.key != expected ||
              actual.literal != original.literal ||
              !_sameRenameStrings(actual.filters, original.filters)) {
            throw const FieldRenameUnsupported('rename-token-shape-changed');
          }
        }
      }
      sides.add(FieldRenameSideProposal._(
        templateOrdinal: ordinal,
        templateId: template.config.id,
        templateName: template.name,
        side: entry.key,
        before: before,
        after: after,
        edits: edits,
      ));
    }
  }
  return FieldRenameProposal._(
    notetypeId: notetype.id,
    fieldOrdinal: fieldOrdinal,
    fieldId: fieldId,
    oldName: oldName,
    newName: newName,
    sides: sides,
  );
}

const _renameSpecialNames = {
  'Tags',
  'Type',
  'Deck',
  'Subdeck',
  'Card',
  'CardID',
  'CardFlag',
  'FrontSide',
};

bool _validRenameScalars(String text) {
  for (var i = 0; i < text.length; i++) {
    final unit = text.codeUnitAt(i);
    if (unit >= 0xd800 && unit <= 0xdbff) {
      if (++i == text.length) return false;
      final low = text.codeUnitAt(i);
      if (low < 0xdc00 || low > 0xdfff) return false;
    } else if (unit >= 0xdc00 && unit <= 0xdfff) {
      return false;
    }
  }
  return true;
}

bool _isRenameFieldName(String name) {
  if (!_validRenameScalars(name) ||
      name.isEmpty ||
      name.runes.any((rune) => rune < 0x20 || (rune >= 0x7f && rune <= 0x9f)) ||
      unorm.nfc(name) != name ||
      name.trim() != name ||
      name.contains('<%') ||
      name.contains('%>') ||
      name.contains('[') ||
      name.contains(']')) {
    return false;
  }
  final folded = unicodeCaseFold(name);
  if (_renameSpecialNames
          .any((special) => unicodeCaseFold(special) == folded) ||
      isClozeConditional(folded)) {
    return false;
  }
  // Use the existing pinned cleanup implementation on a disposable field,
  // never on the user's source model.
  final candidate =
      NoteField(name: name, config: proto.Notetype_Field_Config());
  try {
    candidate.fixName();
  } on InvalidModelValue {
    return false;
  }
  return candidate.name == name;
}

// Source: pinned Core template_filters.rs tts_filter() and card_rendering/
// parser.rs TTS option extraction. The filter string is passed through to the
// actual renderer unchanged. Admit only the proved canonical language and
// voices/speed options; unknown, repeated or malformed options stay explicit.
bool _supportedRenameTts(String filter) {
  if (!filter.startsWith('tts ')) return false;
  final parts = filter.split(' ');
  if (parts.length < 2 ||
      parts.first != 'tts' ||
      !_exactRenameOption(RegExp(r'^[a-z]{2,3}_[A-Z]{2}$'), parts[1])) {
    return false;
  }
  final seen = <String>{};
  for (final option in parts.skip(2)) {
    final equal = option.indexOf('=');
    if (equal < 1) return false;
    final key = option.substring(0, equal);
    final value = option.substring(equal + 1);
    if (!seen.add(key)) return false;
    if (key == 'voices') {
      if (!_exactRenameOption(
          RegExp(r'^[A-Za-z0-9_]+(?:,[A-Za-z0-9_]+)*$'), value)) {
        return false;
      }
    } else if (key == 'speed') {
      if (!_exactRenameOption(
          RegExp(r'^(?:0|[1-9][0-9]*)(?:\.[0-9]+)?$'), value)) {
        return false;
      }
      final speed = double.tryParse(value);
      if (speed == null || !speed.isFinite || speed <= 0) return false;
      // The actual Core TtsDirective speed is f32.
      final actual = (Float32List(1)..[0] = speed).single;
      if (!actual.isFinite || actual <= 0) return false;
    } else {
      return false;
    }
  }
  return true;
}

bool _exactRenameOption(RegExp pattern, String value) =>
    pattern.matchAsPrefix(value)?.end == value.length;

bool _safeHintRenameName(String name) => !RegExp(r"""[<>&'"]""").hasMatch(name);

bool _supportedHintRenameFilters(List<String> filters) {
  final active = filters.where((filter) => filter.isNotEmpty).toList();
  return active.isNotEmpty &&
      active.first == 'hint' &&
      active.skip(1).every(const {
            'text',
            'kanji',
            'kana',
            'furigana',
            'cloze',
            'cloze-only',
          }.contains);
}

bool _sameRenameStrings(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _rustRenameWhitespace(int rune) =>
    (rune >= 0x9 && rune <= 0xd) ||
    rune == 0x20 ||
    rune == 0x85 ||
    rune == 0xa0 ||
    rune == 0x1680 ||
    (rune >= 0x2000 && rune <= 0x200a) ||
    rune == 0x2028 ||
    rune == 0x2029 ||
    rune == 0x202f ||
    rune == 0x205f ||
    rune == 0x3000;

String _rustRenameTrim(String input, {bool leftOnly = false}) {
  var start = 0;
  var end = input.length;
  while (start < end && _rustRenameWhitespace(input.codeUnitAt(start))) {
    start++;
  }
  if (!leftOnly) {
    while (end > start && _rustRenameWhitespace(input.codeUnitAt(end - 1))) {
      end--;
    }
  }
  return input.substring(start, end);
}

final class _RenameToken {
  const _RenameToken({
    required this.kind,
    required this.negated,
    required this.start,
    required this.end,
    this.key,
    this.literal,
    this.filters = const [],
  });
  final _TokenKind kind;
  final bool negated;
  final int start;
  final int end;
  final String? key;
  final String? literal;
  final List<String> filters;
}

List<_RenameToken> _renameTokens(String template, Set<String> fields) {
  if (!_validRenameScalars(template)) {
    throw const FieldRenameUnsupported('invalid-template-unicode');
  }
  const directive = '{{=<% %>=}}';
  final rustLeft = _rustRenameTrim(template, leftOnly: true);
  final dartLeft = template.trimLeft();
  final alternate = rustLeft.startsWith(directive);
  if (alternate != dartLeft.startsWith(directive)) {
    throw const FieldRenameUnsupported('ambiguous-directive-whitespace');
  }
  var sourceOffset = 0;
  if (alternate) {
    sourceOffset = template.length - rustLeft.length;
    while (template.startsWith(directive, sourceOffset)) {
      sourceOffset += directive.length;
    }
  }
  final source = template.substring(sourceOffset);
  final result = <_RenameToken>[];
  final stack = <String>[];
  final staticText = StringBuffer();
  try {
    _tokenize(
      source,
      alternate ? '<%' : '{{',
      alternate ? '%>' : '}}',
      renameObserver: (token, start, end) {
        final kind = token.kind;
        if (kind == _TokenKind.text || kind == _TokenKind.comment) {
          if (kind == _TokenKind.text) staticText.write(token.value);
          result.add(_RenameToken(
            kind: kind,
            negated: false,
            start: sourceOffset + start,
            end: sourceOffset + end,
            literal: token.value,
          ));
          return;
        }
        staticText.write('\u0000');
        final raw = source.substring(start, end);
        var leading = 0;
        while (leading < raw.length && raw[leading] == '{') {
          leading++;
        }
        final stripped = raw.substring(leading);
        final trimmed = _rustRenameTrim(stripped);
        if (trimmed != stripped.trim() || trimmed.isEmpty) {
          throw const FieldRenameUnsupported('ambiguous-handle-whitespace');
        }
        leading +=
            stripped.length - _rustRenameTrim(stripped, leftOnly: true).length;
        var content = trimmed;
        if (kind != _TokenKind.replacement) {
          final remaining = trimmed.substring(1);
          content = _rustRenameTrim(remaining, leftOnly: true);
          if (content.isEmpty || content != remaining.trimLeft()) {
            throw const FieldRenameUnsupported('ambiguous-conditional');
          }
          leading += 1 + remaining.length - content.length;
        } else if (trimmed.startsWith('#') ||
            trimmed.startsWith('^') ||
            trimmed.startsWith('/')) {
          throw const FieldRenameUnsupported('ambiguous-conditional');
        }
        if (content != token.value ||
            content.contains('{{') ||
            content.contains('<%') ||
            content.contains('}}') ||
            content.contains('%>')) {
          throw const FieldRenameUnsupported('ambiguous-handle');
        }
        final parts =
            kind == _TokenKind.replacement ? content.split(':') : [content];
        final key = parts.last;
        final filters = parts.take(parts.length - 1).toList(growable: false);
        if (key.isEmpty ||
            (!fields.contains(key) &&
                !_renameSpecialNames.contains(key) &&
                !(kind != _TokenKind.replacement && isClozeConditional(key)))) {
          throw const FieldRenameUnsupported('unknown-field-reference');
        }
        if (kind != _TokenKind.replacement && key == 'FrontSide') {
          throw const FieldRenameUnsupported('unsupported-conditional-field');
        }
        if (kind == _TokenKind.replacement) {
          final typed = _typedMarker(filters, key) != null;
          const simple = {
            '',
            'text',
            'kanji',
            'kana',
            'furigana',
            'hint',
            'cloze',
            'cloze-only'
          };
          if (!typed &&
              !filters.every((filter) =>
                  simple.contains(filter) || _supportedRenameTts(filter))) {
            throw const FieldRenameUnsupported('unsupported-filter');
          }
        } else if (kind == _TokenKind.open) {
          if (stack.length >= 256) {
            throw const FieldRenameUnsupported('conditional-depth');
          }
          stack.add(key);
        } else if (stack.isEmpty || stack.removeLast() != key) {
          throw const FieldRenameUnsupported('conditional-close-mismatch');
        }
        final keyStart =
            sourceOffset + start + leading + content.length - key.length;
        result.add(_RenameToken(
          kind: kind,
          negated: token.negated,
          start: keyStart,
          end: keyStart + key.length,
          key: key,
          filters: filters,
        ));
      },
    );
  } on _TemplateFailure catch (error) {
    throw FieldRenameUnsupported(error.reason);
  }
  if (stack.isNotEmpty) {
    throw const FieldRenameUnsupported('conditional-not-closed');
  }
  // Dynamic references in opaque executable markup cannot be proven by
  // the static template grammar. Complete comments were not included here.
  if (RegExp(
          r'<\s*(?:script|iframe|object|embed)\b|\bon[a-z]+\s*=|javascript\s*:',
          caseSensitive: false)
      .hasMatch(staticText.toString())) {
    throw const FieldRenameUnsupported('opaque-executable-template');
  }
  return result;
}

/// Whether a parsed question template can render nonempty content from
/// [nonemptyFields], matching Core's `ParsedTemplate::renders_with_fields`.
/// Literal text alone does not make a template render a card.
bool templateRendersWithFields(
  String template,
  Set<String> nonemptyFields,
) {
  const alternateDirective = '{{=<% %>=}}';
  var source = template;
  var alternate = false;
  if (template.trimLeft().startsWith(alternateDirective)) {
    source = template.trimLeft();
    while (source.startsWith(alternateDirective)) {
      source = source.substring(alternateDirective.length);
    }
    alternate = true;
  }
  try {
    final nodes = _parse(
      _tokenize(source, alternate ? '<%' : '{{', alternate ? '%>' : '}}'),
    );
    return _nodesRenderContent(nodes, nonemptyFields);
  } on _TemplateFailure {
    return false;
  }
}

bool _nodesRenderContent(List<_Node> nodes, Set<String> nonemptyFields) {
  for (final node in nodes) {
    switch (node.kind) {
      case _NodeKind.text:
        break;
      case _NodeKind.replacement:
        if (nonemptyFields.contains(node.value)) return true;
        break;
      case _NodeKind.conditional:
        final active = nonemptyFields.contains(node.value);
        final shouldRender = node.negated ? !active : active;
        if (shouldRender &&
            _nodesRenderContent(node.children, nonemptyFields)) {
          return true;
        }
        break;
    }
  }
  return false;
}

String _browserFormat(String browser, String standard) =>
    browser.isEmpty ? standard : browser;

bool _containsClozeOrdinal(Iterable<String> fields, int ordinal) {
  final opening = RegExp(r'\{\{c([0-9,]+)::');
  for (final field in fields) {
    for (final match in opening.allMatches(field)) {
      if (_ordinals(match).contains(ordinal) &&
          field.indexOf('}}', match.end) >= 0) {
        return true;
      }
    }
  }
  return false;
}

String _renderSide(
  String template,
  Map<String, String> fields,
  Set<String> nonempty,
  int cardOrdinal,
  String? frontSide,
  bool rejectCustomFilters,
) {
  const alternateDirective = '{{=<% %>=}}';
  var source = template;
  var alternate = false;
  if (template.trimLeft().startsWith(alternateDirective)) {
    source = template.trimLeft();
    while (source.startsWith(alternateDirective)) {
      source = source.substring(alternateDirective.length);
    }
    alternate = true;
  }
  final start = alternate ? '<%' : '{{';
  final end = alternate ? '%>' : '}}';
  final tokens = _tokenize(source, start, end);
  final nodes = _parse(tokens);
  return _renderNodes(
      nodes, fields, nonempty, cardOrdinal, frontSide, rejectCustomFilters);
}

List<_Token> _tokenize(
  String source,
  String start,
  String end, {
  void Function(_Token, int, int)? renameObserver,
}) {
  final tokens = <_Token>[];
  var cursor = 0;
  while (cursor < source.length) {
    final tagAt = source.indexOf(start, cursor);
    final commentAt = source.indexOf('<!--', cursor);
    final next = [tagAt, commentAt].where((index) => index >= 0).fold<int?>(
          null,
          (best, index) => best == null || index < best ? index : best,
        );
    if (next == null) {
      final token = _Token.text(source.substring(cursor));
      tokens.add(token);
      renameObserver?.call(token, cursor, source.length);
      break;
    }
    if (next > cursor) {
      final token = _Token.text(source.substring(cursor, next));
      tokens.add(token);
      renameObserver?.call(token, cursor, next);
    }
    if (next == commentAt) {
      final closing = source.indexOf('-->', next + 4);
      if (closing < 0) {
        if (renameObserver != null) {
          throw const _TemplateFailure('unclosed-comment');
        }
        // Core keeps an unclosed comment opener as text, then resumes scanning
        // for handlebars and any later well-formed comments.
        tokens.add(_Token.text(source.substring(next, next + 4)));
        cursor = next + 4;
        continue;
      }
      final token = _Token.comment(source.substring(next, closing + 3));
      tokens.add(token);
      renameObserver?.call(token, next, closing + 3);
      cursor = closing + 3;
      continue;
    }
    final closing = source.indexOf(end, next + start.length);
    if (closing < 0) {
      if (renameObserver != null) {
        throw const _TemplateFailure('unclosed-handle');
      }
      tokens.add(_Token.text(source.substring(next)));
      break;
    }
    // Core's classify_handle() strips leading opening braces before trimming.
    final content = source
        .substring(next + start.length, closing)
        .replaceFirst(RegExp(r'^\{+'), '')
        .trim();
    if (content.startsWith('#')) {
      tokens.add(_Token.open(content.substring(1).trimLeft(), false));
    } else if (content.startsWith('^')) {
      tokens.add(_Token.open(content.substring(1).trimLeft(), true));
    } else if (content.startsWith('/')) {
      tokens.add(_Token.close(content.substring(1).trimLeft()));
    } else {
      tokens.add(_Token.replacement(content));
    }
    renameObserver?.call(tokens.last, next + start.length, closing);
    cursor = closing + end.length;
  }
  return tokens;
}

List<_Node> _parse(List<_Token> tokens) {
  var cursor = 0;
  List<_Node> parseChildren(String? openKey) {
    final result = <_Node>[];
    while (cursor < tokens.length) {
      final token = tokens[cursor++];
      switch (token.kind) {
        case _TokenKind.text:
          result.add(_Node.text(token.value));
        case _TokenKind.comment:
          result.add(_Node.text(token.value));
        case _TokenKind.replacement:
          final parts = token.value.split(':');
          result.add(
            _Node.replacement(
              parts.last,
              parts.take(parts.length - 1).toList(),
            ),
          );
        case _TokenKind.open:
          result.add(
            _Node.conditional(
              token.value,
              token.negated,
              parseChildren(token.value),
            ),
          );
        case _TokenKind.close:
          if (openKey == null || token.value != openKey) {
            throw const _TemplateFailure('conditional-close-mismatch');
          }
          return result;
      }
    }
    if (openKey != null) throw const _TemplateFailure('conditional-not-closed');
    return result;
  }

  return parseChildren(null);
}

String _renderNodes(
  List<_Node> nodes,
  Map<String, String> fields,
  Set<String> nonempty,
  int ordinal,
  String? frontSide,
  bool rejectCustomFilters,
) {
  final output = StringBuffer();
  for (final node in nodes) {
    switch (node.kind) {
      case _NodeKind.text:
        output.write(node.value);
      case _NodeKind.replacement:
        // Check before the FrontSide, empty-field and type shortcuts.
        if (rejectCustomFilters) {
          const known = {
            '',
            'text',
            'kanji',
            'kana',
            'furigana',
            'hint',
            'cloze',
            'cloze-only',
            'type'
          };
          final typed = _typedMarker(node.filters, node.value) != null;
          for (final filter in node.filters) {
            if (!typed &&
                !known.contains(filter) &&
                !filter.startsWith('tts ')) {
              throw const _TemplateFailure('unsupported-custom-filter');
            }
          }
        }
        if (node.value == 'FrontSide') {
          output.write(_applyFilters(frontSide ?? '', node.filters, node.value,
              ordinal, frontSide, rejectCustomFilters));
          continue;
        }
        // Core's partial browser renderer accepts a filtered empty field name
        // as an empty Replacement; browser_table later projects its empty text.
        if (node.value.isEmpty && node.filters.isNotEmpty) continue;
        final value = fields[node.value];
        if (value == null) throw const _TemplateFailure('unknown-field');
        output.write(
          _applyFilters(value, node.filters, node.value, ordinal, frontSide,
              rejectCustomFilters),
        );
      case _NodeKind.conditional:
        final knownCloze = isClozeConditional(node.value);
        if (!fields.containsKey(node.value) && !knownCloze) {
          throw const _TemplateFailure('unknown-conditional-field');
        }
        final active = nonempty.contains(node.value);
        final show = node.negated ? !active : active;
        final rendered = _renderNodes(
          node.children,
          fields,
          nonempty,
          ordinal,
          frontSide,
          rejectCustomFilters,
        );
        if (show) output.write(rendered);
    }
  }
  return output.toString();
}

bool isClozeConditional(String key) {
  if (!key.startsWith('c')) return false;
  final ordinal = int.tryParse(key.substring(1));
  return ordinal != null && ordinal >= 0 && ordinal <= 0xffffffff;
}

// AnkiDroid can apply nosuggest outside type or inside the marker.
String? _typedMarker(List<String> filters, String field) {
  final normalized = filters.where((filter) => filter.isNotEmpty).toList();
  if (normalized.isEmpty) return null;
  final outer = normalized.first == 'nosuggest';
  final typeIndex = outer ? 1 : 0;
  if (normalized.length <= typeIndex || normalized[typeIndex] != 'type') {
    return null;
  }
  final modifiers = normalized.skip(typeIndex + 1);
  if (!modifiers.every(const {'nc', 'cloze', 'nosuggest'}.contains)) {
    return null;
  }
  final parts = [
    'type',
    if (outer && !modifiers.contains('nosuggest')) 'nosuggest',
    ...modifiers,
    field
  ];
  return '[[${parts.join(':')}]]';
}

String _applyFilters(
  String input,
  List<String> filters,
  String field,
  int ordinal,
  String? frontSide,
  bool rejectCustomFilters,
) {
  final typed = _typedMarker(filters, field);
  if (typed != null) return typed;
  var value = input;
  var names =
      filters.where((filter) => filter.isNotEmpty).toList().reversed.toList();
  if (names.length == 2 && names[0] == 'cloze' && names[1] == 'type') {
    names = ['type-cloze'];
  } else if (names.length == 2 && names[0] == 'nc' && names[1] == 'type') {
    names = ['type-nc'];
  } else if (names.isNotEmpty && names.last == 'type') {
    names = ['type'];
  }
  for (final filter in names) {
    switch (filter) {
      case '':
        break;
      case 'text':
        value = decodeAnkiHtmlEntities(
          value.replaceAll(
            RegExp(
              r'<!--.*?-->|<style.*?>.*?</style>|<script.*?>.*?</script>|<.*?>',
              dotAll: true,
              caseSensitive: false,
            ),
            '',
          ),
        );
      case 'kanji':
        value = _furigana(value, 1);
      case 'kana':
        value = _furigana(value, 2);
      case 'furigana':
        value = _furigana(value, 0);
      case 'hint':
        value = _hintFilter(value, field);
      case 'cloze':
        value = _renderClozes(value, ordinal + 1, frontSide == null, true);
      case 'cloze-only':
        value = _renderClozes(value, ordinal + 1, frontSide == null, false);
      case 'type':
        value = '[[' + 'type:$field' + ']]';
      case 'type-cloze':
        value = '[[type:cloze:$field]]';
      case 'type-nc':
        value = '[[type:nc:$field]]';
      default:
        if (filter.startsWith('tts ')) {
          value = '[anki:tts lang=${filter.substring(4)}]$value[/anki:tts]';
        } else {
          if (rejectCustomFilters) {
            throw const _TemplateFailure('unsupported-custom-filter');
          }
          // Browser partial rendering stops at the first custom filter and
          // passes the current text to the caller unchanged.
          return value;
        }
      // Core's browser partial renderer leaves unknown filters for its caller;
      // browser_table converts the current text node and ignores the filter.
    }
  }
  return value;
}

String _furigana(String value, int mode) =>
    value.replaceAll('&nbsp;', ' ').replaceAllMapped(
      RegExp(r' ?([^ >]+?)\[(.+?)\]'),
      (match) {
        if (match[2]!.startsWith('sound:')) return match[0]!;
        return switch (mode) {
          1 => match[1]!,
          2 => match[2]!,
          _ => '<ruby><rb>${match[1]}</rb><rt>${match[2]}</rt></ruby>',
        };
      },
    );

String _hintFilter(String value, String field) {
  if (value.trim().isEmpty) return value;
  final id = blake3Prefix64Hex('$value$field');
  return '''
<a class=hint href="#"
onclick="this.style.display='none';
document.getElementById('hint$id').style.display='block';
return false;" draggable=false>
$field</a>
<div id="hint$id" class=hint style="display: none">$value</div>
''';
}

// Match Core cloze.rs: the active ordinal can be any member of the list.
List<int> _ordinals(Match match) => match[1]!
    .split(',')
    .map(int.tryParse)
    .whereType<int>()
    .where((value) => value <= 65535)
    .toList();

String _renderClozes(String input, int ordinal, bool question, bool withHtml) {
  if (input.contains('<anki-mathjax') &&
      _containsClozeOrdinal([input], ordinal)) {
    throw const _TemplateFailure('unsupported-mathjax-cloze');
  }
  if (RegExp(r'\{\{c[0-9,]+::image-occlusion:').hasMatch(input)) {
    throw const _TemplateFailure('unsupported-image-occlusion');
  }
  // Core cloze.rs splits hints per text token. A child can be active even
  // when its parent isn't. Never render the raw child markup as a hint.
  final stack = [_ClozeFrame(const [])];
  final token = RegExp(r'\{\{c([0-9,]+)::|\}\}');
  var offset = 0;
  var found = false;
  for (final match in token.allMatches(input)) {
    stack.last.append(input.substring(offset, match.start));
    offset = match.end;
    if (match[1] != null) {
      // Decline excessive nesting rather than exposing hidden answers.
      if (stack.length > 10) {
        throw const _TemplateFailure('cloze-nesting-too-deep');
      }
      final ids = _ordinals(match).toSet().toList()..sort();
      if (ids.isEmpty) throw const _TemplateFailure('invalid-ordinal');
      stack.add(_ClozeFrame(ids));
    } else if (stack.length == 1) {
      stack.last.append('}}');
    } else {
      final child = stack.removeLast();
      final active = child.ids.contains(ordinal);
      found |= active;
      final parent = stack.last;
      parent.plain.write(child.plain);
      if (!withHtml) {
        if (active) {
          parent.answers.add(question ? child.hint : child.plain.toString());
        }
        parent.answers.addAll(child.answers);
        continue;
      }
      final index = child.ids.join(',');
      if (question && active) {
        parent.html.write(
          '<span class="cloze" data-cloze="${_escapeAttribute(child.html.toString())}" data-ordinal="$index">[${child.hint}]</span>',
        );
      } else {
        parent.html.write(
          '<span class="cloze${active ? '' : '-inactive'}" data-ordinal="$index">${child.html}</span>',
        );
      }
    }
  }
  if (stack.length != 1) throw const _TemplateFailure('unclosed-cloze');
  if (!found) return '';
  stack.single.append(input.substring(offset));
  return withHtml
      ? stack.single.html.toString()
      : stack.single.answers.join(', ');
}

final class _ClozeFrame {
  _ClozeFrame(this.ids);
  final List<int> ids;
  final html = StringBuffer();
  final plain = StringBuffer();
  final answers = <String>[];
  String hint = '...';

  void append(String text) {
    final separator = ids.isEmpty ? -1 : text.indexOf('::');
    if (separator >= 0) {
      hint = text.substring(separator + 2);
      text = text.substring(0, separator);
    }
    html.write(text);
    plain.write(text);
  }
}

// Core uses htmlescape::encode_attribute, including Latin-1 punctuation.
// Bound expansion when active clozes recursively encode child attributes.
String _escapeAttribute(String value) {
  final result = StringBuffer();
  for (final c in value.runes) {
    if (result.length > 8 * 1024 * 1024) {
      throw const _TemplateFailure('cloze-attribute-too-large');
    }
    if (c >= 256 ||
        (c >= 48 && c <= 57) ||
        (c >= 65 && c <= 90) ||
        (c >= 97 && c <= 122)) {
      result.writeCharCode(c);
    } else {
      result.write(switch (c) {
        34 => '&quot;',
        38 => '&amp;',
        60 => '&lt;',
        62 => '&gt;',
        _ => '&#x${c.toRadixString(16).toUpperCase().padLeft(2, '0')};',
      });
    }
  }
  return result.toString();
}

String _prettifyAv(String value) {
  return value.replaceAllMapped(
    RegExp(
      r'\[anki:tts(?=\s|\])((?:"[^"]*"|[^\]])*)\](.*?)\[/anki:tts\]|'
      r'\[anki:([^\]\s]+)((?:"[^"]*"|[^\]])*)\](.*?)\[/anki:\3\]|'
      r'\[sound:([^\]]+)\]',
      dotAll: true,
    ),
    (match) {
      if (match[1] != null) return '💬${match[2]}💬';
      if (match[3] != null) {
        final options = _formatDirectiveOptions(match[4]!);
        if (options == null) return match[0]!;
        final name = match[3]!;
        return '[anki:$name$options]${match[5]}[/anki:$name]';
      }
      return '🔉${match[6]}🔉';
    },
  );
}

String? _formatDirectiveOptions(String source) {
  final options = <(String, String)>[];
  var cursor = 0;
  bool isWhitespace(int codeUnit) =>
      codeUnit == 0x20 || (codeUnit >= 0x09 && codeUnit <= 0x0d);

  while (cursor < source.length) {
    while (cursor < source.length && isWhitespace(source.codeUnitAt(cursor))) {
      cursor++;
    }
    if (cursor == source.length) break;

    final keyStart = cursor;
    while (cursor < source.length &&
        !isWhitespace(source.codeUnitAt(cursor)) &&
        source[cursor] != '=') {
      cursor++;
    }
    if (cursor == keyStart ||
        cursor == source.length ||
        source[cursor] != '=') {
      return null;
    }
    final key = source.substring(keyStart, cursor);
    cursor++;

    late final String value;
    if (cursor < source.length && source[cursor] == '"') {
      final valueStart = ++cursor;
      final closingQuote = source.indexOf('"', cursor);
      if (closingQuote < 0) return null;
      value = source.substring(valueStart, closingQuote);
      cursor = closingQuote + 1;
    } else {
      final valueStart = cursor;
      while (cursor < source.length &&
          !isWhitespace(source.codeUnitAt(cursor)) &&
          source[cursor] != '"') {
        cursor++;
      }
      value = source.substring(valueStart, cursor);
    }
    options.add((key, value));
  }

  final formatted = options.map((option) {
    final (key, value) = option;
    return value.contains(RegExp(r'[\] \t\r\n]'))
        ? ' $key="$value"'
        : ' $key=$value';
  }).join();
  return formatted;
}

enum _TokenKind { text, comment, replacement, open, close }

final class _Token {
  const _Token(this.kind, this.value, this.negated);
  const _Token.text(String value) : this(_TokenKind.text, value, false);
  const _Token.comment(String value) : this(_TokenKind.comment, value, false);
  const _Token.replacement(String value)
      : this(_TokenKind.replacement, value, false);
  const _Token.open(String value, bool negated)
      : this(_TokenKind.open, value, negated);
  const _Token.close(String value) : this(_TokenKind.close, value, false);
  final _TokenKind kind;
  final String value;
  final bool negated;
}

enum _NodeKind { text, replacement, conditional }

final class _Node {
  const _Node(this.kind, this.value, this.filters, this.children, this.negated);
  const _Node.text(String value)
      : this(_NodeKind.text, value, const [], const [], false);
  const _Node.replacement(String value, List<String> filters)
      : this(_NodeKind.replacement, value, filters, const [], false);
  const _Node.conditional(String value, bool negated, List<_Node> children)
      : this(_NodeKind.conditional, value, const [], children, negated);
  final _NodeKind kind;
  final String value;
  final List<String> filters;
  final List<_Node> children;
  final bool negated;
}

final class _TemplateFailure implements Exception {
  const _TemplateFailure(this.reason);
  final String reason;
}
