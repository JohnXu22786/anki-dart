/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/card_browser_preview.dart';
import 'package:anki_app/card_browser_preview_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('preview icon controls expose screen-reader names', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: 'Question',
            answerHtml: 'Answer',
          ),
          CardBrowserPreviewCard(
            id: BigInt.two,
            questionHtml: 'Next question',
            answerHtml: 'Next answer',
          ),
        ]),
        actions: _FakePreviewActions(),
        onEditCard: (_) async {},
      ),
    );
    await tester.pumpAndSettle();

    for (final label in [
      strings.browserPreviewMark,
      strings.browserPreviewFlag,
      strings.browserPreviewEdit,
      strings.browserPreviewPrevious,
      strings.browserPreviewNext,
    ]) {
      expect(tester.getSemantics(find.byTooltip(label)).label, label);
    }
    semantics.dispose();
  });

  testWidgets('one-card preview renders HTML and hides progress controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.from(1),
            questionHtml: '<p><strong>Question HTML</strong></p>',
            answerHtml: '<p>Answer HTML</p>',
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Question HTML'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('browser-preview-progress')),
      findsNothing,
    );
    expect(find.byType(Slider), findsNothing);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('Answer HTML'), findsOneWidget);
  });

  testWidgets('multi-card preview advances, flips and toggles back-side-only', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.from(1),
            questionHtml: '<p>Q1</p>',
            answerHtml: '<p>A1</p>',
          ),
          CardBrowserPreviewCard(
            id: BigInt.from(2),
            questionHtml: '<p>Q2</p>',
            answerHtml: '<p>A2</p>',
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 of 2'), findsOneWidget);
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('A1'), findsOneWidget);
    await tester.tap(find.byTooltip('Next card').last);
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    expect(find.text('Q2'), findsOneWidget);

    await tester.tap(find.text('Show answers only'));
    await tester.pumpAndSettle();
    expect(find.text('A2'), findsOneWidget);
    await tester.tap(find.text('Show answers only'));
    await tester.pumpAndSettle();
    expect(find.text('Q2'), findsOneWidget);
  });

  testWidgets('keyboard navigation uses the shared model', (tester) async {
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.from(1),
            questionHtml: '<p>Q1</p>',
            answerHtml: '<p>A1</p>',
          ),
          CardBrowserPreviewCard(
            id: BigInt.from(2),
            questionHtml: '<p>Q2</p>',
            answerHtml: '<p>A2</p>',
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('A1'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Q2'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('Q1'), findsOneWidget);
  });

  testWidgets('load failures show a localized recoverable state', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      _app(() {
        attempts++;
        return attempts == 1
            ? Future.error(StateError('stale card'))
            : _session([
                CardBrowserPreviewCard(
                  id: BigInt.from(1),
                  questionHtml: 'Recovered',
                  answerHtml: 'A',
                ),
              ]);
      }),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('This preview could not be loaded'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Recovered'), findsOneWidget);
  });

  testWidgets('preview actions receive the current exact card ID', (
    tester,
  ) async {
    final actions = _FakePreviewActions();
    final id = BigInt.parse('9007199254740997');
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(id: id, questionHtml: 'Q', answerHtml: 'A'),
        ]),
        actions: actions,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Toggle mark'));
    await tester.pumpAndSettle();
    expect(actions.markIds, [id]);
    expect(find.byIcon(Icons.bookmark), findsOneWidget);

    await tester.tap(find.byTooltip('Set flag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Purple flag').last);
    await tester.pumpAndSettle();
    expect(actions.flagWrites, [(id, PreviewerFlag.purple)]);
  });

  testWidgets('failed Previewer action-state reads can be retried', (
    tester,
  ) async {
    final actions = _FakePreviewActions()..failFirstStateRead = true;
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: 'Q',
            answerHtml: 'A',
          ),
        ]),
        actions: actions,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Try again'), findsOneWidget);

    await tester.tap(find.byTooltip('Try again'));
    await tester.pumpAndSettle();
    expect(actions.stateReads, 2);
    expect(find.byTooltip('Try again'), findsNothing);
  });

  testWidgets('failed reads clear prior-card state and disable mutations', (
    tester,
  ) async {
    final actions = _FakePreviewActions()
      ..markedCardId = BigInt.one
      ..failCardId = BigInt.two;
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: 'Q1',
            answerHtml: 'A1',
          ),
          CardBrowserPreviewCard(
            id: BigInt.two,
            questionHtml: 'Q2',
            answerHtml: 'A2',
          ),
        ]),
        actions: actions,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark), findsOneWidget);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next card').last);
    await tester.pumpAndSettle();
    expect(find.text('Q2'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark_border), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.widgetWithIcon(IconButton, Icons.bookmark_border),
          )
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<PopupMenuButton<PreviewerFlag>>(
            find.byType(PopupMenuButton<PreviewerFlag>),
          )
          .enabled,
      isFalse,
    );
  });

  testWidgets('preview reloads after the shared note editor returns', (
    tester,
  ) async {
    final actions = _FakePreviewActions();
    var revision = 0;
    var editedId = BigInt.zero;
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.parse('9007199254740997'),
            questionHtml: revision == 0 ? 'Before edit' : 'After edit',
            answerHtml: 'Answer',
          ),
          if (revision > 0)
            CardBrowserPreviewCard(
              id: BigInt.from(9007199254740998),
              questionHtml: 'New card',
              answerHtml: 'New answer',
            ),
        ]),
        actions: actions,
        onEditCard: (id) async {
          editedId = id;
          revision++;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Before edit'), findsOneWidget);

    await tester.tap(find.text('Show answers only'));
    await tester.pumpAndSettle();
    expect(find.text('Answer'), findsOneWidget);
    await tester.tap(find.byTooltip('Edit note'));
    await tester.pumpAndSettle();
    expect(editedId, BigInt.parse('9007199254740997'));
    expect(find.text('Answer'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Next card').last);
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    expect(find.text('New answer'), findsOneWidget);
  });
}

Future<CardBrowserPreviewSession> _session(
  List<CardBrowserPreviewCard> cards,
) async => CardBrowserPreviewSession(cards: cards, currentIndex: 0);

Widget _app(
  Future<CardBrowserPreviewSession> Function() load, {
  CardBrowserPreviewActions? actions,
  Future<void> Function(BigInt cardId)? onEditCard,
}) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: CardBrowserPreviewScreen(
    controller: load,
    actions: actions,
    onEditCard: onEditCard,
  ),
);

final class _FakePreviewActions implements CardBrowserPreviewActions {
  final markIds = <BigInt>[];
  final flagWrites = <(BigInt, PreviewerFlag)>[];
  bool failFirstStateRead = false;
  BigInt? failCardId;
  BigInt? markedCardId;
  int stateReads = 0;

  @override
  Future<bool> isMarked(BigInt cardId) async {
    stateReads++;
    if (cardId == failCardId) {
      throw StateError('collection read failed');
    }
    if (failFirstStateRead) {
      failFirstStateRead = false;
      throw StateError('collection read failed');
    }
    return cardId == markedCardId;
  }

  @override
  Future<PreviewerFlag> flagFor(BigInt cardId) async => PreviewerFlag.none;

  @override
  Future<void> toggleMark(BigInt cardId) async => markIds.add(cardId);

  @override
  Future<void> setFlag(BigInt cardId, PreviewerFlag flag) async =>
      flagWrites.add((cardId, flag));

  @override
  Future<Int64> resolveNoteIdForPreviewCard(BigInt cardId) async => Int64.ONE;
}
