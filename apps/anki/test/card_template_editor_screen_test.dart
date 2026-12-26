/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/template_issue.dart';

import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/previewer_javascript.dart' show PreviewerScriptView;
import 'package:anki_dart/anki_dart.dart' show CardTemplateEditorEditTab;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('narrow save reveals a distant template issue', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    final input = find.byKey(const Key('card-template-editor-text'));
    await tester.enterText(input, '${"line\n" * 80}{{#Unclosed}}');
    await tester.pumpAndSettle();
    final outer = tester.state<ScrollableState>(find.byType(Scrollable).first);
    outer.position.jumpTo(0);
    await tester.pump();
    await tester.tap(find.byKey(const Key('card-template-save')));
    await tester.pumpAndSettle();
    expect(outer.position.pixels, greaterThan(0));
    final field = tester.widget<TextField>(input);
    expect(field.focusNode!.hasFocus, isTrue);
    expect(
      field.controller!.selection.textInside(field.controller!.text),
      '{{#Unclosed}}',
    );
    expect(port.saveCalls, 0);
  });
  testWidgets('renames selected template in draft and persists with ordinal', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-rename')));
    await tester.pumpAndSettle();
    final input = find.byKey(const Key('card-template-rename-name'));
    expect(tester.widget<TextFormField>(input).initialValue, 'First');
    await tester.enterText(input, 'Renamed');
    await tester.tap(find.byKey(const Key('card-template-rename-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Renamed'), findsOneWidget);
    expect(port.saveCalls, 0);
    await tester.tap(find.byKey(const Key('card-template-save')));
    await tester.pumpAndSettle();
    expect(port.saveCalls, 1);
    expect(port.document.templates.first.name, 'Renamed');
    expect(port.document.templates.first.sourceOrdinal, 0);
    expect(port.document.templates.first.question, '{{Front}}');
    expect(port.document.templates.first.answer, '{{FrontSide}}<hr>{{Back}}');
    expect(port.document.templates.last.name, 'Second');
  });

  testWidgets('rename rejects empty, same, and case-insensitive duplicate names', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-rename')));
    await tester.pumpAndSettle();
    final input = find.byKey(const Key('card-template-rename-name'));
    final confirm = find.byKey(const Key('card-template-rename-confirm'));
    for (final name in ['', ' fIrSt ', ' SECOND ']) {
      await tester.enterText(input, name);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      final decorator = find.descendant(
        of: input,
        matching: find.byType(InputDecorator),
      );
      expect(
        tester.widget<InputDecorator>(decorator).decoration.errorText,
        isNotNull,
      );
    }
    expect(port.saveCalls, 0);
    expect(port.document.templates.first.name, 'First');
  });

  testWidgets('canceling template rename leaves the document unchanged', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-rename')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('card-template-rename-name')),
      'Unsaved name',
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(port.saveCalls, 0);
    expect(port.document.templates.first.name, 'First');
    expect(find.text('First'), findsOneWidget);
  });

  test('template diagnostics ignore comments and resolve filtered fields', () {
    expect(templateIssue('{{cnull}}', ['Text'], null), isNotNull);
    expect(templateIssue('{{cloze:Text}}{{c2}}', ['Text'], null), isNull);
    expect(
      templateIssue('{{#c4294967296}}{{Front}}{{/c4294967296}}', ['Front']),
      isNotNull,
    );
    expect(templateIssue('{{c2}}', ['Front']), isNotNull);
    expect(templateIssue('{{#c2}}{{Front}}{{/c2}}', ['Front']), isNull);
    expect(templateIssue('{{c2}}', ['Front'], 2), isNull);
    expect(
      templateIssue('{{#FrontSide}}{{Back}}{{/FrontSide}}', ['Back']),
      isNotNull,
    );
    expect(templateIssue('{{=<% %>=}}{{=<% %>=}}<%Front%>', ['Front']), isNull);
    expect(
      templateIssue('<!-- {{#Front}} -->{{text:Front}}', ['Front']),
      isNull,
    );
    expect(
      templateIssue('{{#text:Front}}{{Front}}{{/text:Front}}', ['Front']),
      isNotNull,
    );
    expect(templateIssue('{{Frnot}}', ['Front']), (start: 0, end: 9));
    expect(
      templateIssue('{{=<% %>=}}<%#Front%><%Front%><%/Front%>', ['Front']),
      isNull,
    );
  });
  testWidgets('template issues select the faulty side before save', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('card-template-editor-text'));
    await tester.enterText(field, 'prefix {{#Front}}broken');
    await tester.pump();
    await tester.tap(find.byKey(const Key('card-template-tab-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-save')));
    await tester.pumpAndSettle();
    final editing = tester.widget<TextField>(field).controller!;
    expect(editing.selection.textInside(editing.text), '{{#Front}}');
    await tester.enterText(field, '{{Front}}{{}}');
    await tester.pump();
    await tester.tap(find.byKey(const Key('card-template-save')));
    await tester.pumpAndSettle();
    expect(editing.selection.textInside(editing.text), '{{}}');
    expect(port.saveCalls, 0);
  });
  testWidgets('live preview renders the latest unsaved edit', (tester) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(900, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpAndSettle();
    final toggle = find.byKey(const Key('live-preview'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pump();
    final field = find.byKey(const Key('card-template-editor-text'));
    await tester.enterText(field, '[sound:missing.mp3]latest sample {{');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    for (final side in ['question', 'answer']) {
      expect(
        tester
            .widget<PreviewerScriptView>(
              find.byKey(Key('card-template-preview-$side')),
            )
            .document,
        contains('<body class="card card1">'),
      );
    }
    expect(find.text('Some media cannot be played here.'),findsOneWidget);
    expect(find.byKey(const Key('preview-allow-script')),findsNWidgets(2));
    final preview = find.byKey(const Key('card-template-preview-question'));
    expect(
      tester.widget<PreviewerScriptView>(preview).document,
      contains('latest sample {{'),
    );
    await tester.enterText(field, '<video src="missing.mp4"></video>');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('Some media cannot be played here.'),findsOneWidget);
    await tester.enterText(field, '<img src="diagram.png">');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text("Some media cannot be played here."),findsOneWidget);
    expect(port.saveCalls, 0);
    await tester.tap(find.byKey(const Key('card-template-save')));
    await tester.pumpAndSettle();
    expect(port.saveCalls, 1);
  });
  testWidgets(
    'SQLite template capability message follows English and Chinese locale',
    (tester) async {
      final port = _FakeCardTemplateEditorPort();
      port.document = port.document.copyWith(canManageTemplates: false);
      for (final locale in [const Locale('en'), const Locale('zh', 'CN')]) {
        await tester.pumpWidget(_app(port, locale: locale));
        await tester.pumpAndSettle();
        final strings = await AppLocalizations.delegate.load(locale);
        expect(
          strings.cardTemplateSaveUnavailable,
          locale.languageCode == 'zh'
              ? '此牌组可以保存问题、答案和样式编辑，但目前无法添加、删除或排序卡片模板、插入字段或恢复默认模板。请使用 Anki 桌面版或移动版进行这些更改。'
              : 'This collection can save question, answer, and style edits. Adding, removing, or reordering templates, inserting fields, and restoring defaults are not supported here. Use the Anki desktop or mobile app for those changes.',
        );
        expect(find.text(strings.cardTemplateSaveUnavailable), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('back control and icon tabs expose localized names', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    final strings = AppLocalizations.of(
      tester.element(find.byKey(const Key('card-template-editor-back'))),
    )!;

    final back = tester
        .getSemantics(find.byKey(const Key('card-template-editor-back')))
        .getSemanticsData();
    expect(back.label, strings.back);
    expect(back.hasAction(SemanticsAction.tap), isTrue);

    for (final tab in [
      (
        key: const Key('card-template-tab-front'),
        label: strings.cardTemplateFrontTab,
      ),
      (
        key: const Key('card-template-tab-back'),
        label: strings.cardTemplateBackTab,
      ),
      (
        key: const Key('card-template-tab-styling'),
        label: strings.cardTemplateStylingTab,
      ),
    ]) {
      final tabSemantics = tester
          .getSemantics(find.byKey(tab.key))
          .getSemanticsData();
      expect(tabSemantics.label, tab.label);
      expect(tabSemantics.hasAction(SemanticsAction.tap), isTrue);
    }
    semantics.dispose();
  });

  testWidgets('template ordering and field controls expose localized names', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort()
      ..document = CardTemplateEditorDocument(
        notetypeId: Int64(12),
        notetypeName: 'Basic',
        styling: '.card { color: black; }',
        fieldNames: const ['Front'],
        templates: const [
          CardTemplateEditorTemplate(
            name: 'First',
            question: '{{Front}}',
            answer: '{{FrontSide}}<hr>{{Back}}',
            sourceOrdinal: 0,
          ),
          CardTemplateEditorTemplate(
            name: 'Second',
            question: '{{Front}} 2',
            answer: '{{Back}} 2',
            sourceOrdinal: 1,
          ),
        ],
      );
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    final semantics = tester.ensureSemantics();
    final strings = AppLocalizations.of(
      tester.element(find.byKey(const Key('card-template-move-up'))),
    )!;

    for (final control in [
      (
        key: const Key('card-template-move-up'),
        label: strings.cardTemplateMoveUp,
        enabled: false,
      ),
      (
        key: const Key('card-template-move-down'),
        label: strings.cardTemplateMoveDown,
        enabled: true,
      ),
      (
        key: const Key('card-template-insert-field'),
        label: strings.cardTemplateInsertField,
        enabled: true,
      ),
    ]) {
      final data = tester
          .getSemantics(find.byKey(control.key))
          .getSemanticsData();
      expect(data.tooltip, control.label);
      expect(data.hasAction(SemanticsAction.tap), control.enabled);
    }
    semantics.dispose();
  });

  testWidgets('template editor remains laid out on a narrow scaled screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final port = _FakeCardTemplateEditorPort();

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: Scaffold(
            body: CardTemplateEditorScreen(port: port, notetypeId: Int64(12)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Question'), findsOneWidget);
    expect(find.text('Answer'), findsOneWidget);
    expect(find.text('Styling'), findsOneWidget);

    tester.view.physicalSize = const Size(1280, 780);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Question'), findsOneWidget);
    expect(find.text('Answer'), findsOneWidget);
    expect(find.text('Styling'), findsOneWidget);
  });

  testWidgets('keyboard traversal can activate the editor back control', (
    tester,
  ) async {
    var closed = false;
    await tester.pumpWidget(
      _app(_FakeCardTemplateEditorPort(), onClose: () => closed = true),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(closed, isTrue);
  });

  testWidgets('selection and view stay stable while editing a template', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('card-template-select-template')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Second').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-tab-back')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('card-template-editor-text')),
      'edited answer',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('card-template-editor-text')))
          .controller!
          .text,
      'edited answer',
    );
    await tester.tap(find.byKey(const Key('card-template-tab-styling')));
    await tester.pumpAndSettle();

    expect(port.document.templates[1].name, 'Second');
    expect(
      tester
          .widget<SegmentedButton<CardTemplateEditorEditTab>>(
            find.byType(SegmentedButton<CardTemplateEditorEditTab>),
          )
          .selected,
      {CardTemplateEditorEditTab.STYLING},
    );
    expect(find.text('Template CSS'), findsOneWidget);
    await tester.tap(find.byKey(const Key('card-template-tab-back')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('card-template-editor-text')))
          .controller!
          .text,
      'edited answer',
    );
    expect(find.text('Second'), findsOneWidget);
  });

  testWidgets(
    'cancelling replacement leaves the original templates untouched',
    (tester) async {
      final port = _FakeCardTemplateEditorPort();
      await tester.pumpWidget(_app(port));
      await tester.pumpAndSettle();
      for (final action in ['remove', 'add', 'save']) {
        await tester.tap(find.byKey(Key('card-template-$action')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(port.saveCalls, 0);
      expect(port.document.templates.first.name, 'First');
    },
  );

  testWidgets('add, remove, and reorder preserve template identity and draft', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('card-template-select-template')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Second').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-move-up')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-add')));
    await tester.pumpAndSettle();
    final added = tester.widget<DropdownButtonFormField<int>>(
      find.byKey(const Key('card-template-select-template')),
    );
    expect(added.initialValue, 2);
    await tester.tap(find.byKey(const Key('card-template-select-template')));
    await tester.pumpAndSettle();
    final templateLabel = AppLocalizations.of(
      tester.element(find.byKey(const Key('card-template-editor-text'))),
    )!.cardTemplate;
    expect(find.text('$templateLabel 3'), findsWidgets);
    await tester.tap(find.text('$templateLabel 3').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-remove')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-save')));
    await tester.pumpAndSettle();
    expect(port.document.templates, hasLength(2));
    expect(port.document.templates.map((item) => item.name), [
      'Second',
      'First',
    ]);
    expect(port.lastSavedDraft!.templates.map((item) => item.sourceOrdinal), [
      1,
      0,
    ]);
    expect(port.document.templates.map((item) => item.sourceOrdinal), [0, 1]);
    expect(port.loadCalls, 2);
    expect(
      find.byKey(const Key('card-template-saved-message')),
      findsOneWidget,
    );
  });

  testWidgets('adds then removes a non-final template using persisted slots', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();

    final save = find.byKey(const Key('card-template-save'));
    final saved = find.byKey(const Key('card-template-saved-message'));
    await tester.tap(find.byKey(const Key('card-template-add')));
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(port.lastSavedDraft!.templates.map((item) => item.sourceOrdinal), [
      0,
      1,
      null,
    ]);
    expect(port.document.templates.map((item) => item.sourceOrdinal), [
      0,
      1,
      2,
    ]);
    final addedName = port.document.templates.last.name;
    expect(saved, findsOneWidget);

    await tester.tap(find.byKey(const Key('card-template-select-template')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('First').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-remove')));
    await tester.pumpAndSettle();
    await tester.tap(save);
    // _save intentionally keeps an indeterminate progress indicator active
    // while the destructive slot-mapping confirmation is open. Pump only the
    // route transition instead of waiting for the whole scheduler to settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    final confirmation = find.widgetWithText(FilledButton, 'Save');
    expect(confirmation, findsOneWidget);
    await tester.tap(confirmation);
    await tester.pumpAndSettle();

    expect(port.lastSavedDraft!.templates.map((item) => item.sourceOrdinal), [
      1,
      2,
    ]);
    expect(port.document.templates.map((item) => item.sourceOrdinal), [0, 1]);
    expect(port.document.templates.map((item) => item.name), [
      'Second',
      addedName,
    ]);
    expect(port.saveCalls, 2);
    expect(port.loadCalls, 3);
    expect(saved, findsOneWidget);
  });

  testWidgets('a mismatched readback cannot replay a completed write', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort()..omitLastTemplateOnSave = true;
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-add')));
    await tester.pumpAndSettle();

    final save = find.byKey(const Key('card-template-save'));
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(port.saveCalls, 1);
    expect(port.loadCalls, 2);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('card-template-save-error')))
          .data,
      contains('its result could not be confirmed'),
    );
    expect(find.byKey(const Key('card-template-saved-message')), findsNothing);
    expect(tester.widget<TextButton>(save).onPressed, isNull);

    await tester.tap(find.byKey(const Key('card-template-editor-reload')));
    await tester.pumpAndSettle();
    expect(port.saveCalls, 1);
    expect(port.loadCalls, 3);
    expect(find.byKey(const Key('card-template-save-error')), findsNothing);
    expect(find.text('First'), findsOneWidget);
  });

  testWidgets(
    'field insertion uses the current selection and preview callback',
    (tester) async {
      final port =
          _FakeCardTemplateEditorPort(
              templates: const [
                CardTemplateEditorTemplate(
                  name: 'Front',
                  question: '',
                  answer: '{{FrontSide}}',
                ),
              ],
            )
            ..document = CardTemplateEditorDocument(
              notetypeId: Int64(12),
              notetypeName: 'Basic',
              styling: 'body { color: purple; }',
              fieldNames: const ['Front'],
              templates: const [
                CardTemplateEditorTemplate(
                  name: 'Front',
                  question: 'before after',
                  answer: '{{FrontSide}}',
                ),
              ],
            );
      await tester.pumpWidget(_app(port));
      await tester.pumpAndSettle();

      final editor = tester.widget<TextField>(
        find.byKey(const Key('card-template-editor-text')),
      );
      editor.controller!.selection = const TextSelection(
        baseOffset: 7,
        extentOffset: 12,
      );
      await tester.tap(find.byKey(const Key('card-template-insert-field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Front').last);
      await tester.pumpAndSettle();
      expect(editor.controller!.text, 'before {{Front}}');

      await tester.tap(find.byKey(const Key('card-template-preview')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('card-template-preview-question')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<PreviewerScriptView>(
              find.byKey(const Key('card-template-preview-question')),
            )
            .document,
        contains('<style>body { color: purple; }</style>'),
      );
    },
  );

  testWidgets('dirty Back navigation asks before discarding edits', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => CardTemplateEditorScreen(
                    port: port,
                    notetypeId: Int64(12),
                  ),
                ),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('card-template-editor-text')),
      'unsaved front',
    );

    await tester.tap(find.byKey(const Key('card-template-editor-back')));
    await tester.pumpAndSettle();
    expect(find.text('Discard unsaved changes?'), findsOneWidget);
    expect(find.text('Open editor'), findsNothing);

    await tester.tap(find.byKey(const Key('card-template-discard-cancel')));
    await tester.pumpAndSettle();
    expect(find.text('Open editor'), findsNothing);

    await tester.tap(find.byKey(const Key('card-template-editor-back')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-discard-confirm')));
    await tester.pumpAndSettle();
    expect(find.text('Open editor'), findsOneWidget);
  });

  testWidgets('failed saves remain visible and can be retried', (tester) async {
    final port = _FakeCardTemplateEditorPort()..failSave = true;
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('card-template-editor-text')),
      'edited front',
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('card-template-save')))
          .onPressed,
      isNotNull,
    );

    await tester.tap(find.byKey(const Key('card-template-save')));
    await tester.pumpAndSettle();
    expect(port.saveCalls, 1);
    await tester.scrollUntilVisible(
      find.byKey(const Key('card-template-save-error')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('card-template-save-error')))
          .data,
      contains('Notetype persistence is unavailable.'),
    );
    expect(find.text('Card templates saved.'), findsNothing);

    await tester.tap(find.byKey(const Key('card-template-save')));
    await tester.pumpAndSettle();
    expect(port.saveCalls, 2);
    expect(
      tester
          .widget<Text>(find.byKey(const Key('card-template-save-error')))
          .data,
      contains('Notetype persistence is unavailable.'),
    );
  });

  testWidgets(
    'save stays disabled when the active storage target is read-only',
    (tester) async {
      final port = _FakeCardTemplateEditorPort()..savingAvailable = false;
      await tester.pumpWidget(_app(port));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('card-template-editor-text')),
        'changed question',
      );

      expect(
        tester
            .widget<TextButton>(find.byKey(const Key('card-template-save')))
            .onPressed,
        isNull,
      );
      expect(
        find.text('Saving is unavailable for this target.'),
        findsOneWidget,
      );
      expect(port.saveCalls, 0);
    },
  );

  testWidgets('SQLite capability disables structural template actions', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort();
    port.document = port.document.copyWith(
      canManageTemplates: false,
      fieldNames: const ['Front', 'Back'],
    );
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();

    for (final key in const [
      Key('card-template-add'),
      Key('card-template-remove'),
      Key('card-template-move-up'),
      Key('card-template-move-down'),
    ]) {
      expect(tester.widget<IconButton>(find.byKey(key)).onPressed, isNull);
    }
    expect(
      tester
          .widget<PopupMenuButton<String>>(
            find.byKey(const Key('card-template-insert-field')),
          )
          .enabled,
      isFalse,
    );
  });

  testWidgets(
    'normal unfocused invalid selection appends a field at the exact end',
    (tester) async {
      final port = _FakeCardTemplateEditorPort();
      port.document = port.document.copyWith(
        fieldNames: const ['Front', 'Back'],
      );
      await tester.pumpWidget(_app(port));
      await tester.pumpAndSettle();
      final input = tester.widget<TextField>(
        find.byKey(const Key('card-template-editor-text')),
      );
      final editor = input.controller!;
      expect(input.focusNode!.hasFocus, isFalse);
      final before = editor.text;
      editor.value = editor.value.copyWith(
        selection: const TextSelection.collapsed(offset: -1),
      );
      expect(editor.selection.isValid, isFalse);
      final insert = find.byKey(const Key('card-template-insert-field'));
      await tester.ensureVisible(insert);
      await tester.pumpAndSettle();
      await tester.tap(insert.hitTestable());
      await tester.pumpAndSettle();
      final choice = find.widgetWithText(PopupMenuItem<String>, 'Front');
      expect(choice.hitTestable(), findsOneWidget);
      await tester.tap(choice.hitTestable());
      await tester.pumpAndSettle();
      expect(editor.text, '$before{{Front}}');
      expect(editor.selection.baseOffset, editor.text.length);
      expect(port.saveCalls, 0);
    },
  );

  testWidgets(
    'owner-bound Cloze field insertion uses real choices and preserves disabled structure',
    (tester) async {
      final port = _FakeCardTemplateEditorPort();
      final owner = _FakeClozeFormat();
      final sort = _FakeClozeSort(owner);
      port.document = CardTemplateEditorDocument(
        notetypeId: Int64(12),
        notetypeName: 'Cloze',
        styling: '.card {}',
        isCloze: true,
        canManageTemplates: false,
        canInsertClozeFields: true,
        clozeFormat: owner,
        sortField: sort,
        fieldNames: const ['Text', 'Back Extra'],
        templates: const [
          CardTemplateEditorTemplate(
            name: 'Cloze',
            question: '{{cloze:Text}} tail',
            answer: '{{cloze:Text}}',
            sourceOrdinal: 0,
          ),
        ],
      );
      await tester.pumpWidget(_app(port));
      await tester.pumpAndSettle();
      final insert = find.byKey(const Key('card-template-insert-field'));
      final input = find.byKey(const Key('card-template-editor-text'));
      TextEditingController editor() =>
          tester.widget<TextField>(input).controller!;
      for (final key in const [
        'add',
        'rename',
        'remove',
        'move-up',
        'move-down',
      ]) {
        expect(
          tester
              .widget<IconButton>(find.byKey(Key('card-template-$key')))
              .onPressed,
          isNull,
        );
      }
      Future<void> choose(String field) async {
        await tester.ensureVisible(insert);
        await tester.pumpAndSettle();
        expect(insert.hitTestable(), findsOneWidget);
        await tester.tap(insert.hitTestable());
        await tester.pumpAndSettle();
        final item = find.widgetWithText(PopupMenuItem<String>, field);
        expect(item.hitTestable(), findsOneWidget);
        await tester.tap(item.hitTestable());
        await tester.pumpAndSettle();
      }

      editor().selection = TextSelection(
        baseOffset: editor().text.length,
        extentOffset: 15,
      );
      await choose('Text');
      expect(editor().text, '{{cloze:Text}} {{Text}}');
      expect(editor().selection.baseOffset, editor().text.length);
      await tester.tap(find.byKey(const Key('card-template-tab-back')));
      await tester.pumpAndSettle();
      editor().selection = TextSelection.collapsed(
        offset: editor().text.length,
      );
      await choose('Back Extra');
      expect(editor().text, '{{cloze:Text}}{{Back Extra}}');
      expect(port.saveCalls, 0);
      expect(owner.saves, 0);

      // CSS has no insertion control; returning to back maintains live draft.
      await tester.tap(find.byKey(const Key('card-template-tab-styling')));
      await tester.pumpAndSettle();
      expect(insert, findsNothing);
      await tester.tap(find.byKey(const Key('card-template-tab-back')));
      await tester.pumpAndSettle();
      final back = editor().text;
      await tester.tap(insert);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(editor().text, back);
      expect(owner.saves, 0);

      // A programmatic tab ABA while the actual popup is open expires its
      // original target even when the final tab and text look identical.
      await tester.tap(insert);
      await tester.pumpAndSettle();
      final tabs = tester.widget<SegmentedButton<CardTemplateEditorEditTab>>(
        find.byWidgetPredicate(
          (w) => w is SegmentedButton<CardTemplateEditorEditTab>,
          skipOffstage: false,
        ),
      );
      tabs.onSelectionChanged!({CardTemplateEditorEditTab.FRONT});
      await tester.pump();
      tabs.onSelectionChanged!({CardTemplateEditorEditTab.BACK});
      await tester.pump();
      final abaItem = find.widgetWithText(PopupMenuItem<String>, 'Text');
      expect(abaItem.hitTestable(), findsOneWidget);
      await tester.tap(abaItem.hitTestable());
      await tester.pumpAndSettle();
      expect(editor().text, back);

      // The actual popup remains visible while its owner is invalidated.
      await tester.tap(insert);
      await tester.pumpAndSettle();
      owner.current = false;
      final staleItem = find.widgetWithText(PopupMenuItem<String>, 'Text');
      expect(staleItem.hitTestable(), findsOneWidget);
      await tester.tap(staleItem.hitTestable());
      await tester.pumpAndSettle();
      expect(editor().text, back);
      expect(owner.saves, 0);
      expect(
        tester
            .widget<TextButton>(find.byKey(const Key('card-template-save')))
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets('old popup cannot insert into a replaced clean target', (
    tester,
  ) async {
    final old = _FakeCardTemplateEditorPort();
    old.document = CardTemplateEditorDocument(
      notetypeId: Int64(12),
      notetypeName: 'Old type',
      styling: '',
      fieldNames: const ['Front'],
      templates: const [
        CardTemplateEditorTemplate(
          name: 'First',
          question: 'old',
          answer: 'old back',
          sourceOrdinal: 0,
        ),
      ],
    );
    final replacement = _FakeCardTemplateEditorPort(notetypeId: Int64(99));
    replacement.document = CardTemplateEditorDocument(
      notetypeId: Int64(99),
      notetypeName: 'Replacement type',
      styling: '',
      fieldNames: const ['New'],
      templates: const [
        CardTemplateEditorTemplate(
          name: 'First',
          question: 'fresh question',
          answer: 'fresh answer',
          sourceOrdinal: 0,
        ),
      ],
    );
    CardTemplateEditorPort active = old;
    Int64 id = Int64(12);
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return CardTemplateEditorScreen(port: active, notetypeId: id);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final insert = find.byKey(const Key('card-template-insert-field'));
    await tester.tap(insert);
    await tester.pumpAndSettle();
    final oldItem = find.widgetWithText(PopupMenuItem<String>, 'Front');
    expect(oldItem.hitTestable(), findsOneWidget);
    rebuild(() {
      active = replacement;
      id = Int64(99);
    });
    await tester.pumpAndSettle();
    expect(oldItem.hitTestable(), findsOneWidget);
    await tester.tap(oldItem.hitTestable());
    await tester.pumpAndSettle();
    final controller = tester
        .widget<TextField>(find.byKey(const Key('card-template-editor-text')))
        .controller!;
    expect(controller.text, 'fresh question');
    expect(old.saveCalls, 0);
    expect(replacement.saveCalls, 0);
  });

  testWidgets(
    'invalid old owner popup cannot paint an error on a clean replacement target',
    (tester) async {
      final owner = _FakeClozeFormat();
      final old = _FakeCardTemplateEditorPort()
        ..document = _clozeDocument(owner);
      final replacement = _FakeCardTemplateEditorPort(notetypeId: Int64(99));
      replacement.document = CardTemplateEditorDocument(
        notetypeId: Int64(99),
        notetypeName: 'Fresh target',
        styling: '',
        fieldNames: const ['New'],
        templates: const [
          CardTemplateEditorTemplate(
            name: 'Fresh',
            question: 'new question',
            answer: 'new answer',
            sourceOrdinal: 0,
          ),
        ],
      );
      CardTemplateEditorPort active = old;
      var id = Int64(12);
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return CardTemplateEditorScreen(port: active, notetypeId: id);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final insert = find.byKey(const Key('card-template-insert-field'));
      await tester.ensureVisible(insert);
      await tester.pumpAndSettle();
      await tester.tap(insert.hitTestable());
      await tester.pumpAndSettle();
      final oldChoice = find.widgetWithText(
        PopupMenuItem<String>,
        'Back Extra',
      );
      expect(oldChoice.hitTestable(), findsOneWidget);
      owner.current = false;
      rebuild(() {
        active = replacement;
        id = Int64(99);
      });
      await tester.pumpAndSettle();
      expect(oldChoice.hitTestable(), findsOneWidget);
      await tester.tap(oldChoice.hitTestable());
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.byKey(const Key('card-template-editor-text')),
            )
            .controller!
            .text,
        'new question',
      );
      expect(find.textContaining('The collection changed'), findsNothing);
      expect(old.saveCalls, 0);
      expect(replacement.saveCalls, 0);
    },
  );

  testWidgets(
    'held obsolete Cloze preview failure does not paint replacement error',
    (tester) async {
      final owner = _FakeClozeFormat()
        ..previewGate = Completer<CardTemplateEditorPreview>();
      final old = _FakeCardTemplateEditorPort()
        ..document = _clozeDocument(owner);
      final replacement = _FakeCardTemplateEditorPort(notetypeId: Int64(99));
      replacement.document = CardTemplateEditorDocument(
        notetypeId: Int64(99),
        notetypeName: 'Fresh preview target',
        styling: '',
        templates: const [
          CardTemplateEditorTemplate(
            name: 'Fresh',
            question: 'fresh preview question',
            answer: 'fresh answer',
            sourceOrdinal: 0,
          ),
        ],
      );
      CardTemplateEditorPort active = old;
      var id = Int64(12);
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return CardTemplateEditorScreen(port: active, notetypeId: id);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final preview = find.byKey(const Key('card-template-preview'));
      await tester.ensureVisible(preview);
      await tester.pumpAndSettle();
      await tester.tap(preview.hitTestable());
      await tester.pump();
      expect(owner.previews, 1);
      owner.current = false;
      rebuild(() {
        active = replacement;
        id = Int64(99);
      });
      await tester.pumpAndSettle();
      owner.previewGate!.completeError(StateError('obsolete preview failure'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.byKey(const Key('card-template-editor-text')),
            )
            .controller!
            .text,
        'fresh preview question',
      );
      expect(find.textContaining('obsolete preview failure'), findsNothing);
      expect(find.textContaining('The collection changed'), findsNothing);
      expect(
        find.byKey(const Key('card-template-preview-answer')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'previously captured unconfirmed retry cannot reload a different owner',
    (tester) async {
      final owner = _FakeClozeFormat()..failSaveUnconfirmed = true;
      final port = _FakeCardTemplateEditorPort()
        ..document = _clozeDocument(owner);
      await tester.pumpWidget(_app(port));
      await tester.pumpAndSettle();
      final input = find.byKey(const Key('card-template-editor-text'));
      await tester.ensureVisible(input);
      await tester.enterText(input, '{{cloze:Text}} changed');
      await tester.pumpAndSettle();
      final save = find.byKey(const Key('card-template-save'));
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(owner.saves, 1);
      final retry = find.byKey(const Key('card-template-editor-reload'));
      final lateRetry = tester.widget<TextButton>(retry).onPressed!;
      final loads = port.loadCalls;
      owner.current = false;
      lateRetry();
      await tester.pumpAndSettle();
      expect(port.loadCalls, loads);
      expect(owner.saves, 1);
      expect(find.byKey(const Key('card-template-save-error')), findsOneWidget);
      expect(
        find.textContaining('result could not be confirmed'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Cloze without explicit owner capability and readonly Cloze remain disabled',
    (tester) async {
      final port = _FakeCardTemplateEditorPort();
      final owner = _FakeClozeFormat();
      CardTemplateEditorDocument doc({required bool enabled}) =>
          CardTemplateEditorDocument(
            notetypeId: Int64(12),
            notetypeName: 'Cloze or IO',
            styling: '',
            isCloze: true,
            canManageTemplates: false,
            canInsertClozeFields: enabled,
            clozeFormat: enabled ? owner : null,
            sortField: _FakeClozeSort(owner),
            fieldNames: const ['Text', 'Back Extra'],
            templates: const [
              CardTemplateEditorTemplate(
                name: 'Only',
                question: '{{cloze:Text}}',
                answer: '{{Back Extra}}',
                sourceOrdinal: 0,
              ),
            ],
          );
      final insert = find.byKey(const Key('card-template-insert-field'));
      port.document = doc(enabled: false);
      await tester.pumpWidget(_app(port));
      await tester.pumpAndSettle();
      expect(tester.widget<PopupMenuButton<String>>(insert).enabled, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      port.document = doc(enabled: true);
      port.savingAvailable = false;
      await tester.pumpWidget(_app(port));
      await tester.pumpAndSettle();
      expect(tester.widget<PopupMenuButton<String>>(insert).enabled, isFalse);
    },
  );

  testWidgets('a newer target load wins when an older load completes last', (
    tester,
  ) async {
    final oldPort = _DelayedCardTemplateEditorPort();
    final newPort = _FakeCardTemplateEditorPort(
      notetypeId: Int64(99),
      notetypeName: 'New type',
    );
    CardTemplateEditorPort port = oldPort;
    var notetypeId = Int64(12);
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return Scaffold(
              body: CardTemplateEditorScreen(
                key: const ValueKey('template-editor'),
                port: port,
                notetypeId: notetypeId,
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();
    expect(oldPort.loadCalls, 1);

    rebuild(() {
      port = newPort;
      notetypeId = Int64(99);
    });
    await tester.pumpAndSettle();
    oldPort.completeLoad();
    await tester.pumpAndSettle();

    expect(find.text('New type'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('card-template-editor-text')))
          .controller!
          .text,
      '{{Front}}',
    );
  });

  testWidgets('a target change keeps the dirty draft until it is closed', (
    tester,
  ) async {
    final firstPort = _FakeCardTemplateEditorPort();
    final nextPort = _FakeCardTemplateEditorPort(
      notetypeId: Int64(99),
      notetypeName: 'Next type',
    );
    var port = firstPort;
    var notetypeId = Int64(12);
    late StateSetter rebuild;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return Scaffold(
              body: CardTemplateEditorScreen(
                key: const ValueKey('template-editor'),
                port: port,
                notetypeId: notetypeId,
              ),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('card-template-editor-text')),
      'unsaved template',
    );
    rebuild(() {
      port = nextPort;
      notetypeId = Int64(99);
    });
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextField>(find.byKey(const Key('card-template-editor-text')))
          .controller!
          .text,
      'unsaved template',
    );
    expect(find.textContaining('Your current draft is kept'), findsOneWidget);
    expect(nextPort.loadCalls, 0);
  });

  testWidgets('styling remains editable when the note type has no templates', (
    tester,
  ) async {
    final port = _FakeCardTemplateEditorPort(
      templates: const [],
      styling: 'body { color: purple; }',
    );
    await tester.pumpWidget(_app(port));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-tab-styling')));
    await tester.pumpAndSettle();

    final editor = tester.widget<TextField>(
      find.byKey(const Key('card-template-editor-text')),
    );
    expect(editor.controller!.text, 'body { color: purple; }');
    expect(editor.enabled, isTrue);
  });
}

Widget _app(
  _FakeCardTemplateEditorPort port, {
  VoidCallback? onClose,
  Locale? locale,
}) => MaterialApp(
  locale: locale ?? const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: CardTemplateEditorScreen(
      port: port,
      notetypeId: Int64(12),
      onClose: onClose,
    ),
  ),
);

CardTemplateEditorDocument _clozeDocument(_FakeClozeFormat owner) =>
    CardTemplateEditorDocument(
      notetypeId: Int64(12),
      notetypeName: 'Cloze',
      styling: '',
      isCloze: true,
      canManageTemplates: false,
      canInsertClozeFields: true,
      clozeFormat: owner,
      sortField: _FakeClozeSort(owner),
      fieldNames: const ['Text', 'Back Extra'],
      templates: const [
        CardTemplateEditorTemplate(
          name: 'Cloze',
          question: '{{cloze:Text}}',
          answer: '{{cloze:Text}}',
          sourceOrdinal: 0,
        ),
      ],
    );

final class _FakeClozeFormat implements CardTemplateClozeFormatPort {
  bool current = true;
  bool failSaveUnconfirmed = false;
  Completer<CardTemplateEditorPreview>? previewGate;
  int saves = 0;
  int previews = 0;
  @override
  bool get isCurrent => current;
  @override
  Future<CardTemplateEditorDocument> saveFormats(
    CardTemplateEditorDocument edited,
    VoidCallback verifyRoute,
  ) async {
    verifyRoute();
    saves++;
    if (failSaveUnconfirmed) {
      throw const CardTemplateClozeSaveUnconfirmed('held fixture save');
    }
    return edited;
  }

  @override
  Future<CardTemplateEditorPreview> previewFormats(
    CardTemplateEditorDocument edited,
    int templateIndex,
    VoidCallback verifyRoute,
  ) async {
    verifyRoute();
    previews++;
    final gate = previewGate;
    if (gate != null) return gate.future;
    return CardTemplateEditorPreview(
      question: edited.templates[templateIndex].question,
      answer: edited.templates[templateIndex].answer,
      styling: edited.styling,
    );
  }
}

final class _FakeClozeSort implements CardTemplateSortFieldPort {
  const _FakeClozeSort(this.owner);
  final _FakeClozeFormat owner;
  @override
  int get currentOrdinal => 0;
  @override
  List<({int ordinal, String name})> get fields => const [
    (ordinal: 0, name: 'Text'),
    (ordinal: 1, name: 'Back Extra'),
  ];
  @override
  bool get isCurrent => owner.isCurrent;
  @override
  Future<CardTemplateEditorDocument> changeSortField(
    int ordinal,
    VoidCallback verifyRoute,
  ) => throw UnsupportedError('Not part of the field insertion fixture');
}

final class _FakeCardTemplateEditorPort implements CardTemplateEditorPort {
  _FakeCardTemplateEditorPort({
    Int64? notetypeId,
    String notetypeName = 'Basic',
    String styling = '.card { color: black; }',
    List<CardTemplateEditorTemplate> templates = const [
      CardTemplateEditorTemplate(
        name: 'First',
        question: '{{Front}}',
        answer: '{{FrontSide}}<hr>{{Back}}',
        sourceOrdinal: 0,
      ),
      CardTemplateEditorTemplate(
        name: 'Second',
        question: '{{Front}} 2',
        answer: '{{Back}} 2',
        sourceOrdinal: 1,
      ),
    ],
  }) : document = CardTemplateEditorDocument(
         notetypeId: notetypeId ?? Int64(12),
         notetypeName: notetypeName,
         styling: styling,
         templates: templates,
       );
  late CardTemplateEditorDocument document;
  bool failSave = false;
  bool omitLastTemplateOnSave = false;
  CardTemplateEditorDocument? lastSavedDraft;
  bool savingAvailable = true;
  int saveCalls = 0;
  int loadCalls = 0;

  @override
  bool get canSave => savingAvailable;

  @override
  String? get saveUnavailableMessage => !savingAvailable
      ? 'Saving is unavailable for this target.'
      : document.canManageTemplates
      ? null
      : 'Template structure requires Core.';

  @override
  Future<CardTemplateEditorDocument> loadNotetypeTemplates(
    Int64 notetypeId,
  ) async {
    loadCalls++;
    return document;
  }

  @override
  Future<void> saveNotetypeTemplates(CardTemplateEditorDocument edited) async {
    saveCalls++;
    if (failSave) {
      throw UnsupportedError('Notetype persistence is unavailable.');
    }
    lastSavedDraft = edited;
    final persisted = omitLastTemplateOnSave
        ? edited.templates.take(edited.templates.length - 1)
        : edited.templates;
    document = edited.copyWith(
      templates: [
        for (final (index, template) in persisted.indexed)
          template.copyWith(sourceOrdinal: index),
      ],
    );
  }

  @override
  Future<CardTemplateEditorPreview> previewNotetypeTemplate(
    CardTemplateEditorDocument edited,
    int templateIndex,
  ) async => CardTemplateEditorPreview(
    question: edited.templates[templateIndex].question,
    answer: edited.templates[templateIndex].answer,
    styling: edited.styling,
  );

  @override
  Future<void> restoreNotetypeToStock(Int64 notetypeId) async {}
}

final class _DelayedCardTemplateEditorPort implements CardTemplateEditorPort {
  final Completer<CardTemplateEditorDocument> _pending =
      Completer<CardTemplateEditorDocument>();
  int loadCalls = 0;

  @override
  bool get canSave => true;

  @override
  String? get saveUnavailableMessage => null;

  void completeLoad() => _pending.complete(
    CardTemplateEditorDocument(
      notetypeId: Int64(12),
      notetypeName: 'Old type',
      styling: '.old {}',
      templates: const [
        CardTemplateEditorTemplate(
          name: 'Old card',
          question: '{{Old}}',
          answer: '{{OldBack}}',
        ),
      ],
    ),
  );

  @override
  Future<CardTemplateEditorDocument> loadNotetypeTemplates(Int64 notetypeId) {
    loadCalls++;
    return _pending.future;
  }

  @override
  Future<void> saveNotetypeTemplates(CardTemplateEditorDocument edited) async {}

  @override
  Future<CardTemplateEditorPreview> previewNotetypeTemplate(
    CardTemplateEditorDocument edited,
    int templateIndex,
  ) async => CardTemplateEditorPreview(
    question: edited.templates[templateIndex].question,
    answer: edited.templates[templateIndex].answer,
    styling: edited.styling,
  );

  @override
  Future<void> restoreNotetypeToStock(Int64 notetypeId) async {}
}
