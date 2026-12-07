/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_dart/anki_dart.dart' show CardTemplateEditorEditTab;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';

void main() {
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

Widget _app(_FakeCardTemplateEditorPort port, {VoidCallback? onClose}) =>
    MaterialApp(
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
      ),
      CardTemplateEditorTemplate(
        name: 'Second',
        question: '{{Front}} 2',
        answer: '{{Back}} 2',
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
  int saveCalls = 0;
  int loadCalls = 0;

  @override
  bool get canSave => true;

  @override
  String? get saveUnavailableMessage => null;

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
    document = edited;
  }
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
}
