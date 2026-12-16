/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:math';

import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:anki_app/card_template_editor_screen.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

/// Applies editor values to a complete typed Core notetype snapshot.
///
/// Existing template protobufs are cloned by their stable source ordinal so
/// their IDs and opaque config fields survive edits and reordering. New
/// templates receive Core-compatible random IDs and AnkiDroid's empty
/// `newTemplate()` config shape.
notetypes.Notetype applyCardTemplateEditorDocumentToNotetype({
  required notetypes.Notetype source,
  required CardTemplateEditorDocument edited,
  Int64 Function()? generateTemplateId,
}) {
  if (source.id != edited.notetypeId) {
    throw ArgumentError('The edited note type does not match its source.');
  }
  if (edited.templates.isEmpty) {
    throw ArgumentError('A note type must retain at least one card template.');
  }
  final seenOrdinals = <int>{};
  final templateIds = source.templates
      .where((template) => template.config.hasId())
      .map((template) => template.config.id)
      .toSet();
  final makeTemplateId = generateTemplateId ?? _randomTemplateId;
  final updated = source.deepCopy()..config.css = edited.styling;
  updated.templates.clear();
  for (var index = 0; index < edited.templates.length; index++) {
    final value = edited.templates[index];
    final sourceOrdinal = value.sourceOrdinal;
    late final notetypes.Notetype_Template template;
    if (sourceOrdinal == null) {
      Int64 id;
      do {
        id = makeTemplateId();
      } while (!templateIds.add(id));
      template =
          notetypes.Notetype_Template(
              config: notetypes.Notetype_Template_Config(id: id),
            )
            ..mtimeSecs = Int64.ZERO
            ..usn = -1;
    } else {
      if (sourceOrdinal < 0 || sourceOrdinal >= source.templates.length) {
        throw RangeError.index(
          sourceOrdinal,
          source.templates,
          'sourceOrdinal',
        );
      }
      if (!seenOrdinals.add(sourceOrdinal)) {
        throw ArgumentError('A source template cannot appear more than once.');
      }
      template = source.templates[sourceOrdinal].deepCopy();
    }
    template
      ..ord = generic.UInt32(val: index)
      ..name = value.name
      ..config.qFormat = value.question
      ..config.aFormat = value.answer;
    if (value.deck != null && value.deck != template.config.targetDeckId) {
      template.config.targetDeckId = value.deck!;
    }
    if (value.browserQ != null &&
        value.browserQ != template.config.qFormatBrowser) {
      template.config.qFormatBrowser = value.browserQ!;
    }
    if (value.browserA != null &&
        value.browserA != template.config.aFormatBrowser) {
      template.config.aFormatBrowser = value.browserA!;
    }
    updated.templates.add(template);
  }
  return updated;
}

Int64 _randomTemplateId() {
  final random = Random.secure();
  final value =
      (BigInt.from(random.nextInt(0x80000000)) << 32) |
      BigInt.from(random.nextInt(0x100000000));
  return Int64(value.toInt());
}
