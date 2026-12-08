/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/card_template_editor_core_mapping.dart';
import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'editing templates preserves typed metadata and identity across reorder',
    () {
      final source = _sourceNotetype();
      final edited = CardTemplateEditorDocument(
        notetypeId: Int64(41),
        notetypeName: 'Basic',
        styling: 'edited css',
        templates: const [
          CardTemplateEditorTemplate(
            name: 'Second',
            question: 'new second question',
            answer: 'new second answer',
            sourceOrdinal: 1,
          ),
          CardTemplateEditorTemplate(
            name: 'First',
            question: 'new first question',
            answer: 'new first answer',
            sourceOrdinal: 0,
          ),
        ],
      );

      final updated = applyCardTemplateEditorDocumentToNotetype(
        source: source,
        edited: edited,
      );

      expect(source.config.css, 'original css');
      expect(updated.name, source.name);
      expect(updated.fields.single.name, 'Front');
      expect(updated.config.originalStockKind, source.config.originalStockKind);
      expect(updated.config.other, [7, 8]);
      expect(updated.config.css, 'edited css');
      expect(updated.templates.map((template) => template.name), [
        'Second',
        'First',
      ]);
      expect(updated.templates.map((template) => template.ord.val), [0, 1]);
      expect(updated.templates[0].config.id, Int64(12));
      expect(updated.templates[0].config.qFormat, 'new second question');
      expect(updated.templates[0].config.aFormat, 'new second answer');
      expect(updated.templates[0].config.other, [5, 6]);
      expect(updated.templates[1].config.id, Int64(11));
      expect(updated.templates[1].config.qFormatBrowser, 'keep browser data');
    },
  );

  test('new templates use empty stock config and invalid identities fail', () {
    final source = _sourceNotetype();
    final edited = CardTemplateEditorDocument(
      notetypeId: Int64(41),
      notetypeName: 'Basic',
      styling: 'css',
      templates: const [
        CardTemplateEditorTemplate(
          name: 'First',
          question: '{{Front}}',
          answer: '{{FrontSide}}<hr>{{Back}}',
          sourceOrdinal: 0,
        ),
        CardTemplateEditorTemplate(
          name: 'Third',
          question: '{{Back}}',
          answer: '{{FrontSide}}',
        ),
      ],
    );

    final updated = applyCardTemplateEditorDocumentToNotetype(
      source: source,
      edited: edited,
      generateTemplateId: () => Int64(13),
    );

    expect(updated.templates.last.name, 'Third');
    expect(updated.templates.last.config.id, Int64(13));
    expect(updated.templates.last.config.qFormat, '{{Back}}');
    expect(updated.templates.last.config.qFormatBrowser, isEmpty);
    expect(updated.templates.last.mtimeSecs, Int64.ZERO);
    expect(updated.templates.last.usn, -1);
    expect(
      () => applyCardTemplateEditorDocumentToNotetype(
        source: source,
        edited: edited.copyWith(
          templates: [edited.templates.first, edited.templates.first],
        ),
      ),
      throwsArgumentError,
    );
  });
}

notetypes.Notetype _sourceNotetype() => notetypes.Notetype(
  id: Int64(41),
  name: 'Basic',
  config: notetypes.Notetype_Config(
    css: 'original css',
    originalStockKind:
        notetypes.StockNotetype_OriginalStockKind.ORIGINAL_STOCK_KIND_BASIC,
    other: [7, 8],
  ),
  fields: [
    notetypes.Notetype_Field(
      ord: generic.UInt32(val: 0),
      name: 'Front',
      config: notetypes.Notetype_Field_Config(other: [2]),
    ),
  ],
  templates: [
    notetypes.Notetype_Template(
      ord: generic.UInt32(val: 0),
      name: 'First',
      config: notetypes.Notetype_Template_Config(
        qFormat: '{{Front}}',
        aFormat: '{{Back}}',
        qFormatBrowser: 'keep browser data',
        id: Int64(11),
        other: [3, 4],
      ),
    ),
    notetypes.Notetype_Template(
      ord: generic.UInt32(val: 1),
      name: 'Second',
      config: notetypes.Notetype_Template_Config(
        qFormat: '{{Front}} 2',
        aFormat: '{{Back}} 2',
        id: Int64(12),
        other: [5, 6],
      ),
    ),
  ],
);
