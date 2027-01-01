// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_models/src/blake3.dart' as blake3;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as proto;
import 'package:fixnum/fixnum.dart';
import 'package:test/test.dart';

Notetype _type(
  List<List<String>> sides, {
  List<String> fields = const ['Front', 'Back', 'Front2'],
  bool cloze = false,
}) =>
    Notetype(
      id: NotetypeId(Int64(11)),
      name: 'Example',
      config: cloze ? Notetype.clozeConfig() : Notetype.defaultConfig(),
      fields: [
        for (var i = 0; i < fields.length; i++)
          NoteField(
              ord: i,
              name: fields[i],
              config: proto.Notetype_Field_Config(id: Int64(i + 101))),
      ],
      templates: [
        for (var i = 0; i < sides.length; i++)
          CardTemplate(
            ord: i,
            name: 'Card ${i + 1}',
            config: proto.Notetype_Template_Config(
              id: Int64(i + 201),
              qFormat: sides[i][0],
              aFormat: sides[i][1],
              qFormatBrowser: sides[i][2],
              aFormatBrowser: sides[i][3],
            ),
          ),
      ],
    );

FieldRenameProposal _plan(Notetype type, String name, {int ordinal = 0}) =>
    planFieldRename(
        notetype: type,
        fieldOrdinal: ordinal,
        fieldId: type.fields[ordinal].config.id,
        newName: name);

List<List<String>> _after(FieldRenameProposal plan) => [
      for (var i = 0; i < plan.sides.length; i += 4)
        [for (final side in plan.sides.sublist(i, i + 4)) side.after],
    ];

Notetype _renamed(Notetype original, FieldRenameProposal plan) {
  // Independent test materialization only; no storage writes or mutation of
  // the source model. Preserve all identities and nonformat metadata.
  final next = Notetype.fromProto(
    proto.Notetype.fromBuffer(original.toProto().writeToBuffer()),
  );
  next.fields[plan.fieldOrdinal].name = plan.newName;
  final sides = _after(plan);
  for (var i = 0; i < next.templates.length; i++) {
    final config = next.templates[i].config;
    config.qFormat = sides[i][0];
    config.aFormat = sides[i][1];
    config.qFormatBrowser = sides[i][2];
    config.aFormatBrowser = sides[i][3];
  }
  return next;
}

void _assertRenderEquivalent(
    Notetype before, Notetype after, Note note, int ordinal) {
  const renderer = BrowserCardTemplateRenderer();
  for (final browser in [false, true]) {
    final card = Card(templateIdx: ordinal);
    final a = renderer.render(
        note: note,
        card: card,
        notetype: before,
        includeFrontSide: true,
        useBrowserFormats: browser,
        rejectCustomFilters: true,
        prettifyAv: false);
    final b = renderer.render(
        note: note,
        card: card,
        notetype: after,
        includeFrontSide: true,
        useBrowserFormats: browser,
        rejectCustomFilters: true,
        prettifyAv: false);
    expect(a.isAvailable, isTrue, reason: a.unavailableReason);
    expect(b.isAvailable, isTrue, reason: b.unavailableReason);
    expect(b.questionHtml, a.questionHtml);
    expect(b.answerHtml, a.answerHtml);
  }
  final card = Card(templateIdx: ordinal);
  final left = renderer.renderStudy(
      note: note,
      card: card,
      notetype: before,
      deckName: 'Deck',
      frontSideContent: (s) => s);
  final right = renderer.renderStudy(
      note: note,
      card: card,
      notetype: after,
      deckName: 'Deck',
      frontSideContent: (s) => s);
  expect(left.isAvailable, isTrue, reason: left.unavailableReason);
  expect(right.isAvailable, isTrue, reason: right.unavailableReason);
  expect(right.questionHtml, left.questionHtml);
  expect(right.answerHtml, left.answerHtml);
}

void main() {
  test('all four sides and every template preserve exact unrelated source', () {
    const originals = [
      [
        '🙂 literal Front <b>{{# Front }}{{text:Front}}{{^Back}}{{{Front}}}{{/Back}}{{/ Front }}{{Front2}}</b><!-- {{Front}} -->',
        '{{FrontSide}}:{{Front}} / {{Back}}',
        '  {{=<% %>=}}{{=<% %>=}} <%# Front %><%text:Front%><%/Front%> {{Front}}',
        '{{Front}}{{Front}}',
      ],
      ['{{Back}} / {{Front}}', '{{text:Front}}', '', ''],
    ];
    const expected = [
      [
        '🙂 literal Front <b>{{# 学𐐷é }}{{text:学𐐷é}}{{^Back}}{{{学𐐷é}}}{{/Back}}{{/ 学𐐷é }}{{Front2}}</b><!-- {{Front}} -->',
        '{{FrontSide}}:{{学𐐷é}} / {{Back}}',
        '  {{=<% %>=}}{{=<% %>=}} <%# 学𐐷é %><%text:学𐐷é%><%/学𐐷é%> {{Front}}',
        '{{学𐐷é}}{{学𐐷é}}',
      ],
      ['{{Back}} / {{学𐐷é}}', '{{text:学𐐷é}}', '', ''],
    ];
    final type = _type(originals);
    final sourceBytes = type.toProto().writeToBuffer();
    final plan = _plan(type, '学𐐷é');
    expect(plan.notetypeId, type.id);
    expect(plan.fieldOrdinal, 0);
    expect(plan.fieldId, Int64(101));
    expect(plan.oldName, 'Front');
    expect(plan.isNoop, isFalse);
    expect(plan.sides.length, 8);
    expect(_after(plan), expected);
    expect(plan.sides.first.edits.length, 4);
    for (final side in plan.sides) {
      var cursor = 0;
      final reconstructed = StringBuffer();
      for (final edit in side.edits) {
        expect(edit.start, greaterThanOrEqualTo(cursor));
        expect(side.before.substring(edit.start, edit.end), 'Front');
        expect(edit.before, 'Front');
        expect(edit.after, '学𐐷é');
        reconstructed.write(side.before.substring(cursor, edit.start));
        reconstructed.write(edit.after);
        cursor = edit.end;
      }
      reconstructed.write(side.before.substring(cursor));
      expect(side.after, reconstructed.toString());
      expect(side.templateId, Int64(side.templateOrdinal + 201));
    }
    expect(() => plan.sides.clear(), throwsUnsupportedError);
    expect(() => plan.sides.first.edits.clear(), throwsUnsupportedError);
    expect(type.toProto().writeToBuffer(), sourceBytes);
    final renamed = _renamed(type, plan);
    expect(_after(_plan(renamed, 'Front')), originals);
    for (final fields in [
      ['<b>word &amp; answer</b>', '', 'adjacent'],
      ['[sound:front.mp3]', 'back', 'other'],
      ['', '', 'other'],
      ['', 'back', ''],
    ]) {
      final note = Note(fields: fields);
      for (var ordinal = 0; ordinal < 2; ordinal++) {
        _assertRenderEquivalent(type, renamed, note, ordinal);
        expect(
          templateRendersWithFields(
            renamed.templates[ordinal].config.qFormat,
            note.nonEmptyFields(renamed.fields),
          ),
          templateRendersWithFields(
            type.templates[ordinal].config.qFormat,
            note.nonEmptyFields(type.fields),
          ),
        );
      }
    }
  });

  test(
      'cloze c1 and c2, nested conditions, multiple filter order and browser overrides',
      () {
    final type = _type([
      [
        '{{#Text}}{{cloze:Text}}{{/Text}}{{^Extra}}empty{{/Extra}}',
        '{{FrontSide}}<hr>{{cloze:Text}} {{cloze-only:Text}}',
        '{{cloze:Text}}',
        '{{text:cloze-only:Text}} {{Extra}}',
      ],
    ], fields: [
      'Text',
      'Extra'
    ], cloze: true);
    final plan = _plan(type, 'Réponse');
    final renamed = _renamed(type, plan);
    expect(plan.sides.last.after, '{{text:cloze-only:Réponse}} {{Extra}}');
    expect(renamed.clozeFields, type.clozeFields);
    for (final extra in ['', '<i>extra</i>']) {
      final note = Note(fields: ['{{c1::first}} {{c2::second}}', extra]);
      for (final ordinal in [0, 1]) {
        _assertRenderEquivalent(type, renamed, note, ordinal);
      }
    }
    expect(_after(_plan(renamed, 'Text')), [
      [for (final side in plan.sides) side.before],
    ]);
  });

  test(
      'type markers keep filter sequence and explicitly track changed field label',
      () {
    final type = _type([
      [
        '{{Front}}',
        '{{nosuggest:type:nc:Front}}',
        '{{type:Front}}',
        '{{type:cloze:Front}}'
      ],
    ]);
    final plan = _plan(type, 'front');
    expect(_after(plan), [
      [
        '{{front}}',
        '{{nosuggest:type:nc:front}}',
        '{{type:front}}',
        '{{type:cloze:front}}'
      ],
    ]);
    final renamed = _renamed(type, plan);
    const renderer = BrowserCardTemplateRenderer();
    final note = Note(fields: ['same answer', '', '']);
    final card = Card(templateIdx: 0);
    final oldStudy = renderer.render(
        note: note,
        card: card,
        notetype: type,
        useBrowserFormats: false,
        rejectCustomFilters: true);
    final newStudy = renderer.render(
        note: note,
        card: card,
        notetype: renamed,
        useBrowserFormats: false,
        rejectCustomFilters: true);
    expect(oldStudy.questionHtml, 'same answer');
    expect(newStudy.questionHtml, oldStudy.questionHtml);
    expect(oldStudy.answerHtml, '[[type:nosuggest:nc:Front]]');
    expect(newStudy.answerHtml, '[[type:nosuggest:nc:front]]');
    final oldBrowser = renderer.render(note: note, card: card, notetype: type);
    final newBrowser =
        renderer.render(note: note, card: card, notetype: renamed);
    expect(oldBrowser.questionHtml, '[[type:Front]]');
    expect(newBrowser.questionHtml, '[[type:front]]');
    expect(oldBrowser.answerHtml, '[[type:cloze:Front]]');
    expect(newBrowser.answerHtml, '[[type:cloze:front]]');
    expect(_after(_plan(renamed, 'Front')), [
      [for (final side in plan.sides) side.before],
    ]);
  });

  test('no-op has zero edits and does not demand mutation-only template proof',
      () {
    final type = _type([
      ['{{Front', '', '', '']
    ]);
    final bytes = type.toProto().writeToBuffer();
    final plan = _plan(type, 'Front');
    expect(plan.isNoop, isTrue);
    expect(
        plan.sides
            .every((side) => side.edits.isEmpty && side.before == side.after),
        isTrue);
    expect(type.toProto().writeToBuffer(), bytes);
  });

  test(
      'reject malformed, ambiguous, custom and dynamic sources without changing bytes',
      () {
    const unsupported = [
      '{{Front',
      '<!--{{Front}}',
      '{{#Front}}{{Front}}',
      '{{#Front}}{{/Back}}',
      '{{/Front}}',
      '{{#}}',
      '{{#Front}}x{{/ Front2}}',
      '{{text: Front}}',
      '{{text:}}',
      '{{#Missing}}x{{/Missing}}',
      '{{front}}',
      '{{custom:Front}}',
      '{{text:hint:Front}}',
      '{{tts en_US unsupported=value:Front}}',
      '{{\uFEFFFront}}',
      '<script>const label = "Front";</script>{{Front}}',
      '<button onclick="doSomething()">x</button>{{Front}}',
      '{{=<% %>=}}<%Front',
    ];
    for (final source in unsupported) {
      // Put the unsupported source in the last browser side of the last
      // template, after valid references were already planned.
      final type = _type([
        ['{{Front}}', '{{Back}}', '', ''],
        ['{{Front}}', '', '', source],
      ]);
      final bytes = type.toProto().writeToBuffer();
      expect(
          () => _plan(type, 'Renamed'), throwsA(isA<FieldRenameUnsupported>()),
          reason: source);
      expect(type.toProto().writeToBuffer(), bytes, reason: source);
    }
  });

  test('reject invalid names and ambiguous stable identities without cleanup',
      () {
    final type = _type([
      ['{{Front}}', '{{Back}}', '', '']
    ]);
    final bytes = type.toProto().writeToBuffer();
    for (final name in [
      '',
      'Back',
      'back',
      'Front2',
      'Tags',
      'frontside',
      'c12',
      'C1',
      ' name',
      'name ',
      '#name',
      'a:b',
      '{name}',
      '"name"',
      'bad\nname',
      'bad\rname',
      'e\u0301',
      '<%name',
      'name%>',
      'name]]'
    ]) {
      expect(() => _plan(type, name), throwsA(isA<FieldRenameUnsupported>()),
          reason: name);
    }
    expect(
        () => planFieldRename(
            notetype: type,
            fieldOrdinal: 0,
            fieldId: Int64(999),
            newName: 'Target'),
        throwsA(isA<FieldRenameUnsupported>()));
    expect(type.toProto().writeToBuffer(), bytes);
    final duplicateLabels = _type([
      ['{{Front}}', '', '', '']
    ], fields: [
      'Front',
      'front'
    ]);
    expect(() => _plan(duplicateLabels, 'Other'),
        throwsA(isA<FieldRenameUnsupported>()));
    final duplicateIds = _type([
      ['{{Front}}', '', '', '']
    ]);
    duplicateIds.fields[1].config.id = duplicateIds.fields[0].config.id;
    expect(() => _plan(duplicateIds, 'Other'),
        throwsA(isA<FieldRenameUnsupported>()));
    final duplicateTemplates = _type([
      ['{{Front}}', '', '', ''],
      ['{{Back}}', '', '', '']
    ]);
    duplicateTemplates.templates[1].config.id =
        duplicateTemplates.templates[0].config.id;
    expect(() => _plan(duplicateTemplates, 'Other'),
        throwsA(isA<FieldRenameUnsupported>()));
  });
  test(
      'stock TTS preserves language, option and filter sequence in every renderer',
      () {
    const original = [
      [
        '{{tts en_US:Front}}',
        '{{tts en_US voices=Alice,Bob speed=0.5:text:Front}}',
        '{{tts ja_JP speed=1.25 voices=Kyoko,Otoya:Front}}',
        '{{tts en_US voices=Bob,Jane:Front}}'
      ],
    ];
    const expected = [
      [
        '{{tts en_US:Speech}}',
        '{{tts en_US voices=Alice,Bob speed=0.5:text:Speech}}',
        '{{tts ja_JP speed=1.25 voices=Kyoko,Otoya:Speech}}',
        '{{tts en_US voices=Bob,Jane:Speech}}'
      ],
    ];
    final type = _type(original);
    final plan = _plan(type, 'Speech');
    final after = _renamed(type, plan);
    expect(_after(plan), expected);
    expect(_after(_plan(after, 'Front')), original);
    const renderer = BrowserCardTemplateRenderer();
    final note = Note(fields: ['<b>foo</b>', '', '']);
    final card = Card(templateIdx: 0);
    for (final nt in [type, after]) {
      final study = renderer.render(
          note: note,
          card: card,
          notetype: nt,
          useBrowserFormats: false,
          prettifyAv: false,
          rejectCustomFilters: true);
      expect(study.isAvailable, isTrue);
      expect(study.questionHtml, '[anki:tts lang=en_US]<b>foo</b>[/anki:tts]');
      expect(study.answerHtml,
          '[anki:tts lang=en_US voices=Alice,Bob speed=0.5]foo[/anki:tts]');
      final actualStudy = renderer.renderStudy(
          note: note,
          card: card,
          notetype: nt,
          deckName: 'Deck',
          frontSideContent: (s) => s);
      expect(
          actualStudy.questionHtml,
          BrowserCardTemplateRenderer.studyHtml(
              study.questionHtml!, nt.config.css, 0));
      expect(
          actualStudy.answerHtml,
          BrowserCardTemplateRenderer.studyHtml(
              study.answerHtml!, nt.config.css, 0));
      final browserRaw = renderer.render(
          note: note,
          card: card,
          notetype: nt,
          prettifyAv: false,
          rejectCustomFilters: true);
      expect(browserRaw.questionHtml,
          '[anki:tts lang=ja_JP speed=1.25 voices=Kyoko,Otoya]<b>foo</b>[/anki:tts]');
      expect(browserRaw.answerHtml,
          '[anki:tts lang=en_US voices=Bob,Jane]<b>foo</b>[/anki:tts]');
      final browser = renderer.render(note: note, card: card, notetype: nt);
      expect(browser.questionHtml, '💬<b>foo</b>💬');
      expect(browser.answerHtml, '💬<b>foo</b>💬');
    }
    _assertRenderEquivalent(type, after, note, 0);
    _assertRenderEquivalent(type, after, Note(fields: ['', '', '']), 0);
  });

  test('malformed or unproved TTS forms do not acquire a rename proposal', () {
    for (final filter in [
      'tts',
      'tts en-US',
      'tts en_US ',
      'tts  en_US',
      'tts en_US voices=',
      'tts en_US voices=Alice,,Bob',
      'tts en_US voices=Alice voices=Bob',
      'tts en_US speed=1 speed=2',
      'tts en_US speed=foo',
      'tts en_US speed=0',
      'tts en_US speed=-1',
      'tts en_US speed=NaN',
      'tts en_US speed=Infinity',
      'tts en_US speed=99999999999999999999999999999999999999999999',
      'tts en_US speed=0.00000000000000000000000000000000000000000000000000001',
      'tts en_US speed=0.5\n',
      'tts en_US unknown=foo',
      'tts en_US voices="Alice Bob"',
      'tts zh_Hans_CN',
    ]) {
      final type = _type([
        ['{{Front}}', '', '', '{{$filter:Front}}']
      ]);
      final before = type.toProto().writeToBuffer();
      expect(
          () => _plan(type, 'Speech'),
          throwsA(isA<FieldRenameUnsupported>()
              .having((e) => e.reason, 'reason', 'unsupported-filter')),
          reason: filter);
      expect(type.toProto().writeToBuffer(), before);
    }
  });

  test(
      'stock hint updates the label and both linked generated IDs for identical content',
      () {
    final type = _type([
      [
        '{{hint:field}}',
        '{{hint:text:field}}',
        '{{hint:field}}',
        '{{hint:text:field}}'
      ],
    ], fields: [
      'field'
    ]);
    final plan = _plan(type, 'Label');
    final after = _renamed(type, plan);
    expect(_after(plan), [
      [
        '{{hint:Label}}',
        '{{hint:text:Label}}',
        '{{hint:Label}}',
        '{{hint:text:Label}}'
      ],
    ]);
    expect(_after(_plan(after, 'field')), [
      [
        '{{hint:field}}',
        '{{hint:text:field}}',
        '{{hint:field}}',
        '{{hint:text:field}}'
      ],
    ]);
    // Pinned Core hint_filter("foo", "field") fixture has this ID.
    expect(blake3.blake3Prefix64Hex('foofield'), '83fe48607f0f3a66');
    String expectedHint(String text, String label) {
      if (text.trim().isEmpty) return text;
      final id = blake3.blake3Prefix64Hex('$text$label');
      // The existing Dart triple-quoted literal omits its initial newline;
      // the pinned Rust raw-string fixture includes that newline.
      return '<a class=hint href="#"\n'
          'onclick="this.style.display=\'none\';\n'
          'document.getElementById(\'hint$id\').style.display=\'block\';\n'
          'return false;" draggable=false>\n'
          '$label</a>\n'
          '<div id="hint$id" class=hint style="display: none">$text</div>\n';
    }

    const renderer = BrowserCardTemplateRenderer();
    final card = Card(templateIdx: 0);
    for (final (raw, inner) in [
      ('foo', 'foo'),
      ('<b>foo</b>', 'foo'),
      ('', ''),
      ('  ', '  ')
    ]) {
      final note = Note(fields: [raw]);
      for (final nt in [type, after]) {
        final label = nt.fields.single.name;
        final expectQ = expectedHint(raw, label);
        final expectA = expectedHint(inner, label);
        for (final browser in [false, true]) {
          final rendered = renderer.render(
              note: note,
              card: card,
              notetype: nt,
              useBrowserFormats: browser,
              rejectCustomFilters: true,
              prettifyAv: false);
          expect(rendered.isAvailable, isTrue);
          expect(rendered.questionHtml, expectQ);
          expect(rendered.answerHtml, expectA);
        }
        final study = renderer.renderStudy(
            note: note,
            card: card,
            notetype: nt,
            deckName: 'Deck',
            frontSideContent: (s) => s);
        expect(study.questionHtml,
            BrowserCardTemplateRenderer.studyHtml(expectQ, nt.config.css, 0));
        expect(study.answerHtml,
            BrowserCardTemplateRenderer.studyHtml(expectA, nt.config.css, 0));
      }
    }
    expect(expectedHint('foo', 'field'), isNot(expectedHint('foo', 'Label')));
    expect(blake3.blake3Prefix64Hex('fooLabel'), isNot('83fe48607f0f3a66'));
  });

  test('hint refuses unsafe labels or unproved order without modifying source',
      () {
    for (final name in ['A<B', 'A>B', 'A&B', "A'B"]) {
      final type = _type([
        ['{{hint:Front}}', '', '', '']
      ]);
      final before = type.toProto().writeToBuffer();
      expect(
          () => _plan(type, name),
          throwsA(isA<FieldRenameUnsupported>()
              .having((e) => e.reason, 'reason', 'unsupported-hint-rename')),
          reason: name);
      expect(type.toProto().writeToBuffer(), before);
    }
    final legacy = _type([
      ['{{hint:A&B}}', '', '', '']
    ], fields: [
      'A&B'
    ]);
    expect(
        () => _plan(legacy, 'Safe'),
        throwsA(isA<FieldRenameUnsupported>()
            .having((e) => e.reason, 'reason', 'unsupported-hint-rename')));
    for (final filter in ['hint:hint', 'text:hint', 'hint:tts en_US']) {
      final type = _type([
        ['{{$filter:Front}}', '', '', '']
      ]);
      expect(
          () => _plan(type, 'Other'),
          throwsA(isA<FieldRenameUnsupported>()
              .having((e) => e.reason, 'reason', 'unsupported-hint-rename')),
          reason: filter);
    }
  });

  test('stock kanji kana and furigana retain exact output and filter order',
      () {
    final type = _type([
      [
        '{{kanji:Front}}',
        '{{kana:Front}}',
        '{{furigana:Front}}',
        '{{text:furigana:Front}}'
      ],
    ]);
    final plan = _plan(type, 'Japanese');
    final after = _renamed(type, plan);
    expect(_after(plan), [
      [
        '{{kanji:Japanese}}',
        '{{kana:Japanese}}',
        '{{furigana:Japanese}}',
        '{{text:furigana:Japanese}}'
      ],
    ]);
    expect(_after(_plan(after, 'Front')), [
      [for (final side in plan.sides) side.before],
    ]);
    const renderer = BrowserCardTemplateRenderer();
    final note = Note(fields: ['first[second]', '', '']);
    final card = Card(templateIdx: 0);
    for (final nt in [type, after]) {
      final standard = renderer.render(
          note: note,
          card: card,
          notetype: nt,
          useBrowserFormats: false,
          rejectCustomFilters: true);
      expect(standard.questionHtml, 'first');
      expect(standard.answerHtml, 'second');
      final browser = renderer.render(
          note: note, card: card, notetype: nt, rejectCustomFilters: true);
      expect(
          browser.questionHtml, '<ruby><rb>first</rb><rt>second</rt></ruby>');
      expect(browser.answerHtml, 'firstsecond');
    }
    _assertRenderEquivalent(type, after, note, 0);
    _assertRenderEquivalent(type, after, Note(fields: ['', '', '']), 0);
  });
}
