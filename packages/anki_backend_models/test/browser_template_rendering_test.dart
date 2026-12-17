// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_models/src/blake3.dart' as blake3;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as proto;
import 'package:fixnum/fixnum.dart';
import 'package:test/test.dart';

void main() {
  test('renderer can select standard rather than browser template formats', () {
    final type = _notetype(
      question: '{{Front}}',
      answer: '{{FrontSide}}:{{Back}}',
      questionBrowser: '{{Back}}',
      answerBrowser: '{{Front}}',
    );
    const renderer = BrowserCardTemplateRenderer();
    final note = Note(fields: ['standard', 'browser']);
    final card = Card(templateIdx: 0);
    expect(
        renderer
            .render(
                note: note,
                card: card,
                notetype: type,
                useBrowserFormats: false,
                includeFrontSide: true)
            .answerHtml,
        'standard:browser');

    expect(renderer.render(note: note, card: card, notetype: type).questionHtml,
        'browser');
    expect(
        renderer
            .render(
                note: note,
                card: card,
                notetype: type,
                useBrowserFormats: false)
            .questionHtml,
        'standard');
  });

  test('renderer can preserve Core media markers without browser prettifying',
      () {
    final type = _notetype(question: '{{Front}}', answer: '{{Back}}');
    final note = Note(fields: ['front', '[sound:voice.mp3]']);
    final sides = BrowserCardTemplateRenderer().render(
      note: note,
      card: Card(templateIdx: 0),
      notetype: type,
      useBrowserFormats: false,
      prettifyAv: false,
    );

    expect(sides.answerHtml, '[sound:voice.mp3]');
  });

  test('study and card eligibility agree on nested media conditions', () {
    const q = '{{#Front}}{{^Back}}{{Front}}{{/Back}}{{/Front}}';
    final type = _notetype(question: q, answer: '');
    for (final (front, back, visible) in [
      ('', '', false),
      ('[sound:clip.mp3]', '', true),
      ('[sound:clip.mp3]', 'filled', false),
    ]) {
      final note = Note(fields: [front, back]);
      final sides = const BrowserCardTemplateRenderer().renderStudy(
        note: note,
        card: Card(templateIdx: 0),
        notetype: type,
        deckName: 'Default',
        frontSideContent: (html) => html,
      );
      expect(sides.isAvailable, isTrue);
      expect(sides.questionHtml!.contains('[sound:clip.mp3]'), visible);
      expect(templateRendersWithFields(q, note.nonEmptyFields(type.fields)),
          visible);
    }
  });

  test('text filter strips markup from FrontSide in study mode', () {
    final sides = const BrowserCardTemplateRenderer().renderStudy(
      note: Note(fields: ['<b>word</b>', 'back']),
      card: Card(templateIdx: 0),
      notetype: _notetype(question: '{{Front}}', answer: '{{text:FrontSide}}'),
      deckName: 'Default',
      frontSideContent: (html) => html,
    );
    expect(sides.answerHtml, contains('word'));
    expect(sides.answerHtml, isNot(contains('<b>')));
  });

  test('study rendering preserves supported filters with an empty target', () {
    final sides = const BrowserCardTemplateRenderer().renderStudy(
      note: Note(fields: ['front', 'back']),
      card: Card(templateIdx: 0),
      notetype: _notetype(question: '{{text:}}', answer: ''),
      deckName: 'Default',
      frontSideContent: (html) => html,
    );

    expect(sides.isAvailable, isTrue);
    expect(sides.questionHtml, contains('<div class="card card1"></div>'));
  });

  test('study rendering accepts empty filter names as no-op filters', () {
    const renderer = BrowserCardTemplateRenderer();
    for (final question in ['{{:Front}}', '{{text::Front}}']) {
      final sides = renderer.renderStudy(
        note: Note(fields: ['front', 'back']),
        card: Card(templateIdx: 0),
        notetype: _notetype(question: question, answer: ''),
        deckName: 'Default',
        frontSideContent: (html) => html,
      );
      expect(sides.isAvailable, isTrue, reason: question);
      expect(sides.questionHtml, contains('front'), reason: question);
    }

    final frontSide = renderer.renderStudy(
      note: Note(fields: ['front', 'back']),
      card: Card(templateIdx: 0),
      notetype: _notetype(question: '{{Front}}', answer: '{{:FrontSide}}'),
      deckName: 'Default',
      frontSideContent: (html) => html,
    );
    expect(frontSide.isAvailable, isTrue);
    expect(frontSide.answerHtml, contains('front'));

    final typed = renderer.renderStudy(
      note: Note(fields: ['front', 'answer']),
      card: Card(templateIdx: 0),
      notetype: _notetype(question: '{{type::nc:Front}}', answer: ''),
      deckName: 'Default',
      frontSideContent: (html) => html,
    );
    expect(typed.isAvailable, isTrue);
    expect(typed.questionHtml, contains('[[type:nc:Front]]'));
  });

  test('study rendering rejects custom filters but keeps supported filters',
      () {
    const renderer = BrowserCardTemplateRenderer();
    final note = Note(fields: ['{{c1::word}}', '[sound:voice.mp3]']);
    final card = Card(templateIdx: 0);
    final custom = _notetype(
      question: '{{custom:Front}}',
      answer: '{{FrontSide}}',
    );

    // Browser row rendering intentionally retains its partial compatibility
    // behavior, while study and preview must not display a raw custom-filter
    // value as if it were correctly rendered.
    expect(
      renderer.render(note: note, card: card, notetype: custom).questionHtml,
      '{{c1::word}}',
    );
    expect(
      renderer
          .renderStudy(
            note: note,
            card: card,
            notetype: custom,
            deckName: 'Default',
            frontSideContent: (html) => html,
          )
          .unavailableReason,
      'unsupported-custom-filter',
    );

    final supported = renderer.renderStudy(
      note: note,
      card: card,
      notetype: _notetype(
        question: '{{cloze:Front}}',
        answer: '{{FrontSide}}<hr>{{type:nc:Back}} [sound:voice.mp3]',
        cloze: true,
      ),
      deckName: 'Default',
      frontSideContent: (html) => html,
    );
    expect(supported.isAvailable, isTrue);
    expect(supported.questionHtml, contains('data-cloze="word"'));
    expect(supported.answerHtml, contains('[[type:nc:Back]]'));
    expect(supported.answerHtml, contains('[sound:voice.mp3]'));
  });

  test('templateRendersWithFields evaluates negated conditionals like Core',
      () {
    expect(
      templateRendersWithFields(
        '{{^Front}}{{Back}}{{/Front}}',
        {'Front', 'Back'},
      ),
      isFalse,
    );
    expect(
      templateRendersWithFields('{{^Front}}{{Back}}{{/Front}}', {'Back'}),
      isTrue,
    );
  });

  test(
      'renders fields, filters, nested conditionals, comments and alternate syntax',
      () {
    final type = _notetype(
      question:
          '{{#Front}}<!-- hidden -->{{text:Front}}{{^Back}}:empty{{/Back}}{{/Front}}',
      answer: '{{=<% %>=}}<%Front%>',
    );
    final result = BrowserCardTemplateRenderer().render(
      note: Note(fields: ['<b>question &amp; answer</b>', '']),
      card: Card(templateIdx: 0),
      notetype: type,
    );

    expect(result.isAvailable, isTrue);
    expect(result.questionHtml, '<!-- hidden -->question & answer:empty');
    expect(result.answerHtml, '<b>question &amp; answer</b>');

    final tripleBrace = BrowserCardTemplateRenderer().render(
      note: Note(fields: ['triple', 'back']),
      card: Card(templateIdx: 0),
      notetype: _notetype(question: '{{{Front}}}', answer: ''),
    );
    // The third closing brace is text under Core's two-brace delimiter lexer.
    expect(tripleBrace.questionHtml, 'triple}');

    final unmatchedComment = BrowserCardTemplateRenderer().render(
      note: Note(fields: ['after-comment', 'back']),
      card: Card(templateIdx: 0),
      notetype: _notetype(question: '<!--{{Front}}', answer: ''),
    );
    expect(unmatchedComment.questionHtml, '<!--after-comment');

    final repeatedAlternateDirective = BrowserCardTemplateRenderer().render(
      note: Note(fields: ['value', '']),
      card: Card(templateIdx: 0),
      notetype: _notetype(
        question: '{{=<% %>=}}{{=<% %>=}}<%Front%>',
        answer: '',
      ),
    );
    expect(repeatedAlternateDirective.questionHtml, 'value');

    final hinted = BrowserCardTemplateRenderer().render(
      note: Note(fields: ['foo']),
      card: Card(templateIdx: 0),
      notetype: _notetype(
        question: '{{hint:field}}',
        answer: '',
        fields: ['field'],
      ),
    );
    expect(hinted.questionHtml,
        contains("document.getElementById('hint83fe48607f0f3a66')"));

    final nestedSoundInTts = BrowserCardTemplateRenderer().render(
      note: Note(fields: [
        'before [anki:foo   bar=x]custom [sound:inside-other.mp3][/anki:foo] '
            '[anki:tts lang=en_US]say [sound:inside.mp3][/anki:tts] '
            '[sound:outside.mp3] [anki:tts lang=en_US]malformed',
      ]),
      card: Card(templateIdx: 0),
      notetype: _notetype(
        question: '{{Front}}',
        answer: '',
        fields: ['Front'],
      ),
    );
    expect(
      nestedSoundInTts.questionHtml,
      'before [anki:foo bar=x]custom [sound:inside-other.mp3][/anki:foo] '
      '💬say [sound:inside.mp3]💬 '
      '🔉outside.mp3🔉 [anki:tts lang=en_US]malformed',
    );

    final unknownFilter = BrowserCardTemplateRenderer().render(
      note: Note(fields: ['foo', '']),
      card: Card(templateIdx: 0),
      notetype: _notetype(
        question: '{{hint:unknown:Front}}',
        answer: '',
      ),
    );
    expect(
      unknownFilter.questionHtml,
      'foo',
      reason: 'browser partial rendering stops before later filters',
    );

    // Official BLAKE3 test vector for the 1,025-byte repeating 0..250 input.
    final longBlake3Input = List<int>.generate(1025, (index) => index % 251);
    expect(
      blake3.blake3Prefix64HexBytes(longBlake3Input),
      'd00278ae47eb27b3',
    );

    final combinedTypingFilter = BrowserCardTemplateRenderer().render(
      note: Note(fields: ['answer', '']),
      card: Card(templateIdx: 0),
      notetype: _notetype(
        question: '{{type:cloze:Front}}',
        answer: '',
      ),
    );
    expect(combinedTypingFilter.questionHtml, '[[type:cloze:Front]]');

    for (final filters in ['nosuggest:type:nc', 'type:nosuggest:nc']) {
      final typed = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['answer', '']),
        card: Card(templateIdx: 0),
        notetype: _notetype(question: '{{${filters}:Front}}', answer: ''),
        rejectCustomFilters: true,
      );
      expect(typed.questionHtml, '[[type:nosuggest:nc:Front]]');
    }

    final filteredEmptyField = BrowserCardTemplateRenderer().render(
      note: Note(fields: ['front', 'back']),
      card: Card(templateIdx: 0),
      notetype: _notetype(question: '{{text:}}', answer: ''),
    );
    expect(filteredEmptyField.isAvailable, isTrue);
    expect(filteredEmptyField.questionHtml, '');
  });

  test(
    'renders cloze and FrontSide, and rejects invalid or unknown references',
    () {
      final type = _notetype(
        question: '{{cloze:Text}}',
        answer: '{{FrontSide}}<hr id=answer>{{Text}} [sound:voice.mp3]',
        fields: ['Text'],
        cloze: true,
      );
      final result = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['before {{c1::word}} after']),
        card: Card(templateIdx: 0),
        notetype: type,
      );

      expect(result.isAvailable, isTrue);
      expect(result.questionHtml, contains('data-cloze="word"'));
      expect(result.answerHtml, startsWith('<hr id=answer>'));
      expect(result.answerHtml, contains('🔉voice.mp3🔉'));

      for (final index in [0, 1]) {
        final shared = BrowserCardTemplateRenderer().render(
          note: Note(fields: ['{{c1,2::A & B::shared}} {{c3::other}}']),
          card: Card(templateIdx: index),
          notetype: _notetype(
              question: '{{cloze:Text}}',
              answer: '{{cloze:Text}} {{cloze-only:Text}}',
              fields: ['Text'],
              cloze: true),
        );
        expect(shared.questionHtml, contains('data-ordinal="1,2">[shared]'));
        expect(shared.questionHtml, contains('cloze-inactive'));
        expect(shared.answerHtml, contains('data-ordinal="1,2">A & B'));
        expect(shared.answerHtml, endsWith(' A & B'));
      }

      final nestedCloze = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['{{c1::a{ {{c2::b}} c}}']),
        card: Card(templateIdx: 0),
        notetype: _notetype(
          question: '{{cloze:Text}}',
          answer: '',
          fields: ['Text'],
          cloze: true,
        ),
      );
      expect(nestedCloze.isAvailable, isTrue);
      expect(nestedCloze.questionHtml, contains('data-cloze="a&#x7B;'));

      final nestedOrdinals = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['{{c1::outer {{c2::inner}}::outer hint}}']),
        card: Card(templateIdx: 1),
        notetype: _notetype(
          question: '{{cloze:Text}}',
          answer: '{{cloze-only:Text}}',
          fields: ['Text'],
          cloze: true,
        ),
      );
      expect(nestedOrdinals.isAvailable, isTrue);
      expect(nestedOrdinals.questionHtml, contains('data-cloze="inner"'));
      expect(nestedOrdinals.answerHtml, contains('inner'));

      BrowserCardSides preview(String text) =>
          BrowserCardTemplateRenderer().render(
            note: Note(fields: [text]),
            card: Card(templateIdx: 0),
            includeFrontSide: true,
            notetype: _notetype(
                question: '{{cloze:Text}} {{cloze-only:Text}}',
                answer: '{{FrontSide}}|{{cloze-only:Text}}',
                fields: ['Text'],
                cloze: true),
          );
      final comma = preview('{{c2::outer {{c1,::secret}} tail}} {{c1::other}}');
      expect(comma.questionHtml, contains('data-cloze="secret"'));
      expect(comma.questionHtml, isNot(contains('::secret')));
      expect(preview('{{c,::bad}} {{c1::other}}').isAvailable, isFalse);
      final sorted = preview('{{c2::outer {{c2,1,2::[sound:x.mp3]}}}}');
      expect(sorted.questionHtml, contains('data-ordinal="1,2"'));
      expect(
          sorted.questionHtml, contains('&#x5B;sound&#x3A;x&#x2E;mp3&#x5D;'));
      final both = preview('{{c1::outer {{c1,2::inner::B}}::A}}');
      expect(both.questionHtml, endsWith('[A]</span> A, B'));
      expect(both.questionHtml,
          contains('&lt;span&#x20;class&#x3D;&quot;cloze&quot;'));
      expect(both.answerHtml, '${both.questionHtml}|outer inner, inner');
      expect(preview('{{c1::' * 10 + 'a' + '}}' * 10).isAvailable, isTrue);
      expect(preview('{{c1::' * 11 + 'a' + '}}' * 11).unavailableReason,
          'cloze-nesting-too-deep');
      expect(preview('{{c1::outer {{c2::inner}}').unavailableReason,
          'unclosed-cloze');

      final missingCloze = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['before {{c1::word}} after']),
        card: Card(templateIdx: 1),
        notetype: type,
      );
      expect(missingCloze.isAvailable, isFalse);
      expect(missingCloze.unavailableReason, 'missing-cloze');

      final unknown = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['value']),
        card: Card(templateIdx: 0),
        notetype: _notetype(question: '{{Missing}}', answer: 'answer'),
      );
      expect(unknown.isAvailable, isFalse);
      expect(unknown.questionHtml, isNull);

      final outOfRangeOrdinal = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['front', 'back']),
        card: Card(templateIdx: -1),
        notetype: _notetype(question: '{{Front}}', answer: '{{Back}}'),
      );
      expect(outOfRangeOrdinal.isAvailable, isFalse);

      final malformed = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['value', 'other']),
        card: Card(templateIdx: 0),
        notetype: _notetype(question: '{{#Front}}oops', answer: 'answer'),
      );
      expect(malformed.isAvailable, isFalse);

      final maxClozeConditional = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['value', 'other']),
        card: Card(templateIdx: 0),
        notetype: _notetype(
          question: '{{#c4294967295}}last{{/c4294967295}}',
          answer: '',
        ),
      );
      expect(maxClozeConditional.isAvailable, isTrue);

      // Core only recognizes cN conditionals when N parses as u32; overflow is
      // an unknown conditional and produces a template error.
      final overflowClozeConditional = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['value', 'other']),
        card: Card(templateIdx: 0),
        notetype: _notetype(
          question: '{{#c4294967296}}overflow{{/c4294967296}}',
          answer: '',
        ),
      );
      expect(overflowClozeConditional.isAvailable, isFalse);

      // Core's lexer treats an incomplete handlebar as literal text.
      final incompleteHandlebar = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['value', 'other']),
        card: Card(templateIdx: 0),
        notetype: _notetype(question: '{{Front', answer: 'answer'),
      );
      expect(incompleteHandlebar.isAvailable, isTrue);
      expect(incompleteHandlebar.questionHtml, '{{Front');

      final unknownInInactiveBranch = BrowserCardTemplateRenderer().render(
        note: Note(fields: ['front', 'filled']),
        card: Card(templateIdx: 0),
        notetype: _notetype(
          question: '{{^Back}}{{Missing}}{{/Back}}',
          answer: '',
        ),
      );
      expect(
        unknownInInactiveBranch.isAvailable,
        isFalse,
        reason:
            'Core validates skipped conditional children for template errors',
      );
    },
  );
}

Notetype _notetype({
  required String question,
  required String answer,
  String? questionBrowser,
  String? answerBrowser,
  List<String> fields = const ['Front', 'Back'],
  bool cloze = false,
}) =>
    Notetype(
      id: NotetypeId(Int64(1)),
      fields: [
        for (final name in fields)
          NoteField(name: name, config: proto.Notetype_Field_Config()),
      ],
      templates: [
        CardTemplate(
          name: 'Card 1',
          config: proto.Notetype_Template_Config(
            qFormat: question,
            aFormat: answer,
            qFormatBrowser: questionBrowser ?? question,
            aFormatBrowser: answerBrowser ?? answer,
          ),
        ),
      ],
      config: proto.Notetype_Config(
        kind: cloze
            ? proto.Notetype_Config_Kind.KIND_CLOZE
            : proto.Notetype_Config_Kind.KIND_NORMAL,
      ),
    );
