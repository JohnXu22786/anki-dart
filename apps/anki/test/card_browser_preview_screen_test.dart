/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:anki_app/card_browser_preview.dart';
import 'package:anki_app/card_browser_preview_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/previewer_javascript.dart' show PreviewerScriptView;
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:anki_app/reviewer_card_audio.dart' show ReviewerAudioPlayer;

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

  testWidgets(
    'preview navigation stays reachable at large text on both widths',
    (tester) async {
      tester.view.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in [const Size(320, 640), const Size(1200, 900)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        await tester.pumpWidget(
          _app(
            () => _session([
              CardBrowserPreviewCard(
                id: BigInt.one,
                questionHtml: 'First question',
                answerHtml: 'First answer',
              ),
              CardBrowserPreviewCard(
                id: BigInt.two,
                questionHtml: 'Second question',
                answerHtml: 'Second answer',
              ),
            ]),
            actions: _FakePreviewActions(),
            onEditCard: (_) async {},
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('First question'), findsOneWidget);
        expect(find.byTooltip('Next card'), findsOneWidget);
        expect(find.text('Show answer'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Show answer'));
        await tester.tap(find.text('Show answer'));
        await tester.pumpAndSettle();
        expect(find.text('First answer'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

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

  testWidgets('custom preview keys and gesture use shared navigation', (
    tester,
  ) async {
    final old = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = old);
    await SharedPreferencesAsync().setStringList('reviewControlsV1', [
      'preview.D=next',
      'preview.left=next',
      'preview.F=flip',
      'preview.A=previous',
      'preview.B=backSideOnly',
    ]);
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

    await tester.sendKeyEvent(LogicalKeyboardKey.keyD);
    await tester.pumpAndSettle();
    expect(find.text('A1'), findsOneWidget);
    await tester.fling(find.text('A1'), const Offset(-250, 0), 800);
    await tester.pumpAndSettle();
    expect(find.text('Q2'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.pumpAndSettle();
    expect(find.text('A2'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.pumpAndSettle();
    expect(find.text('Q2'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pumpAndSettle();
    expect(find.text('Q1'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.pumpAndSettle();
    expect(find.text('A1'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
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

  testWidgets('tapped local sound links play collection bytes on either side', (
    tester,
  ) async {
    final actions = _FakePreviewActions();
    final player = _FakeAudioPlayer();
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<p>[sound:question.mp3]</p>',
            answerHtml: '<p>[sound:answer.ogg]</p>',
          ),
        ]),
        actions: actions,
        audioPlayerFactory: () => player,
      ),
    );
    await tester.pumpAndSettle();

    expect(actions.mediaReads, ['question.mp3']);
    await _tapPlayLink(tester);
    await tester.pumpAndSettle();
    expect(player.playedBytes, [
      <int>[1, 2, 3],
    ]);
    expect(player.playedMimeTypes, ['audio/mpeg']);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(actions.mediaReads, ['question.mp3', 'answer.ogg']);
    await _tapPlayLink(tester);
    await tester.pumpAndSettle();
    expect(player.playedBytes.last, [4, 5]);
    expect(player.playedMimeTypes.last, 'audio/ogg');
  });

  testWidgets('side and card changes stop current preview audio', (
    tester,
  ) async {
    final player = _FakeAudioPlayer();
    final actions = _FakePreviewActions();
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<p>[sound:first.mp3]</p>',
            answerHtml: 'A1',
          ),
          CardBrowserPreviewCard(
            id: BigInt.two,
            questionHtml: '<p>[sound:next.mp3]</p>',
            answerHtml: 'A2',
          ),
        ]),
        actions: actions,
        audioPlayerFactory: () => player,
      ),
    );
    await tester.pumpAndSettle();
    await _tapPlayLink(tester);
    await tester.pump();
    expect(player.playing, isTrue);

    player.stopGate = Completer<void>();
    await tester.tap(find.text('Show answer'));
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    player.stopGate!.complete();
    player.stopGate = null;
    await tester.pumpAndSettle();
    expect(player.stopCount, greaterThanOrEqualTo(1));
    expect(player.playing, isFalse);
    expect(find.text('A1'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Next card').last);
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    expect(actions.mediaReads, contains('next.mp3'));
    await _tapPlayLink(tester);
    await tester.pump();
    expect(player.playing, isTrue);
    player.failNextStop = true;
    tester.widget<Slider>(find.byType(Slider)).onChanged!(1);
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    expect(
      find.text('The preview action could not be completed.'),
      findsNWidgets(2),
    );
    expect(
      find.byKey(const ValueKey('browser-preview-stop-retry')),
      findsOneWidget,
    );
    await tester.drag(find.byType(SnackBar), const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(
      find.text('The preview action could not be completed.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('browser-preview-stop-retry')));
    await tester.pumpAndSettle();
    expect(player.playing, isFalse);
    expect(find.text('1 of 2'), findsOneWidget);
  });

  testWidgets('repeated retry taps apply a pending navigation once', (
    tester,
  ) async {
    final player = _FakeAudioPlayer()..failNextStop = true;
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
        actions: _FakePreviewActions(),
        audioPlayerFactory: () => player,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('browser-preview-stop-retry')),
      findsOneWidget,
    );

    player.stopGate = Completer<void>();
    await tester.tap(find.byKey(const ValueKey('browser-preview-stop-retry')));
    await tester.tap(find.byKey(const ValueKey('browser-preview-stop-retry')));
    player.stopGate!.complete();
    player.stopGate = null;
    await tester.pumpAndSettle();

    expect(find.text('A1'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
  });

  testWidgets('failed navigation keeps edit disabled until retry succeeds', (
    tester,
  ) async {
    final player = _FakeAudioPlayer()..failNextStop = true;
    var editCalls = 0;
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
        actions: _FakePreviewActions(),
        audioPlayerFactory: () => player,
        onEditCard: (_) async => editCalls++,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit note'));
    expect(editCalls, 0);

    await tester.tap(find.byKey(const ValueKey('browser-preview-stop-retry')));
    await tester.pumpAndSettle();

    expect(find.text('A1'), findsOneWidget);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(editCalls, 0);
  });

  testWidgets('a pending side read never exposes the prior side track', (
    tester,
  ) async {
    final actions = _FakePreviewActions();
    final pendingRead = Completer<Stream<List<int>>?>();
    actions.pendingMediaReads['new-card.mp3'] = pendingRead;
    final player = _FakeAudioPlayer();
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<p>[sound:old-question.mp3]</p>',
            answerHtml: '<p>[sound:old-answer.mp3]</p>',
          ),
          CardBrowserPreviewCard(
            id: BigInt.two,
            questionHtml: '<p>[sound:new-card.mp3]</p>',
            answerHtml: 'A2',
          ),
        ]),
        actions: actions,
        audioPlayerFactory: () => player,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('▶'), findsOneWidget);

    await tester.tap(find.byTooltip('Next card').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('[sound:new-card.mp3]'), findsOneWidget);
    expect(find.text('▶'), findsNothing);

    pendingRead.complete(Stream.value([9, 8]));
    await tester.pumpAndSettle();
    expect(find.text('▶'), findsOneWidget);
    await _tapPlayLink(tester);
    await tester.pump();
    expect(player.playedBytes.single, [9, 8]);
  });

  testWidgets('video sound references keep their existing Previewer markup', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<p>[sound:clip.mp4]</p>',
            answerHtml: 'A',
          ),
        ]),
        actions: _FakePreviewActions(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('[sound:clip.mp4]'), findsOneWidget);
    expect(find.text('▶'), findsNothing);
  });

  testWidgets('authored image and audio tags retain their Previewer markup', (
    tester,
  ) async {
    final actions = _FakePreviewActions();
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml:
                '<img src="picture.jpg"><audio src="clip.mp3"></audio>',
            answerHtml: 'A',
          ),
        ]),
        actions: actions,
      ),
    );
    await tester.pumpAndSettle();

    final renderedHtml = tester.widget<Html>(find.byType(Html)).data!;
    expect(renderedHtml, contains('<img src="picture.jpg">'));
    expect(renderedHtml, contains('<audio src="clip.mp3"></audio>'));
    expect(actions.mediaReads, isEmpty);
  });

  testWidgets('audio failures offer retry and route disposal releases player', (
    tester,
  ) async {
    final player = _FakeAudioPlayer()..failNextPlay = true;
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<p>[sound:clip.mp3]</p>',
            answerHtml: 'A',
          ),
        ]),
        actions: _FakePreviewActions(),
        audioPlayerFactory: () => player,
      ),
    );
    await tester.pumpAndSettle();
    await _tapPlayLink(tester);
    await tester.pumpAndSettle();
    expect(
      find.text('The preview action could not be completed.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again').last);
    await tester.pumpAndSettle();
    expect(player.playCount, 2);

    player.failNextPlay = true;
    await _tapPlayLink(tester);
    await tester.pumpAndSettle();
    expect(player.playCount, 3);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(find.text('A'), findsOneWidget);
    await tester.tap(find.text('Try again').last);
    await tester.pumpAndSettle();
    expect(player.playCount, 3);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(player.disposed, isTrue);
    expect(player.playing, isFalse);
  });

  testWidgets('audio links stay active when note editing fails', (
    tester,
  ) async {
    final player = _FakeAudioPlayer();
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<p>[sound:clip.mp3]</p>',
            answerHtml: 'A',
          ),
        ]),
        actions: _FakePreviewActions(),
        audioPlayerFactory: () => player,
        onEditCard: (_) async => throw StateError('editor unavailable'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Edit note'));
    await tester.pumpAndSettle();
    expect(
      find.text('The preview action could not be completed.'),
      findsOneWidget,
    );
    await _tapPlayLink(tester);
    await tester.pump();
    expect(player.playedMimeTypes, ['audio/mpeg']);
  });

  testWidgets('edit waits for playback stop and ignores duplicate taps', (
    tester,
  ) async {
    final player = _FakeAudioPlayer();
    var editCalls = 0;
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<p>[sound:clip.mp3]</p>',
            answerHtml: 'A',
          ),
        ]),
        actions: _FakePreviewActions(),
        audioPlayerFactory: () => player,
        onEditCard: (_) async => editCalls++,
      ),
    );
    await tester.pumpAndSettle();
    await _tapPlayLink(tester);
    await tester.pump();

    player.stopGate = Completer<void>();
    final editButton = find.byTooltip('Edit note');
    await tester.tap(editButton);
    await tester.pump();
    await tester.tap(editButton);
    await tester.pump();

    expect(editCalls, 0);
    player.stopGate!.complete();
    player.stopGate = null;
    await tester.pumpAndSettle();

    expect(editCalls, 1);
  });

  testWidgets('media read failures preserve HTML and can be retried', (
    tester,
  ) async {
    final actions = _FakePreviewActions()..failMediaReadCount = 1;
    final player = _FakeAudioPlayer();
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<p>[sound:read-error.mp3]</p>',
            answerHtml: 'A',
          ),
        ]),
        actions: actions,
        audioPlayerFactory: () => player,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('[sound:read-error.mp3]'), findsOneWidget);
    expect(
      find.text('The preview action could not be completed.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(actions.mediaReads, ['read-error.mp3', 'read-error.mp3']);
    expect(
      find.text('The preview action could not be completed.'),
      findsNothing,
    );
    await _tapPlayLink(tester);
    await tester.pump();
    expect(player.playedMimeTypes, ['audio/mpeg']);
  });

  testWidgets('hidden sound is excluded from preview playback', (tester) async {
    final actions = _FakePreviewActions();
    final player = _FakeAudioPlayer();
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<div style="display:none">[sound:answer.mp3]</div><p>[sound:visible.mp3]</p>',
            answerHtml: 'A',
          ),
        ]),
        actions: actions,
        audioPlayerFactory: () => player,
      ),
    );
    await tester.pumpAndSettle();
    expect(actions.mediaReads, ['visible.mp3']);
    await _tapPlayLink(tester);
    await tester.pump();
    expect(player.playedMimeTypes, ['audio/mpeg']);
  });

  testWidgets('screen width controls static preview visibility', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<style>.front{display:none}@media screen and (min-width: 1px){.answer{display:none}.front{display:block}} @media (max-width: 1px){.front{display:none}}</style><span class="front">Prompt</span><span class="answer">Secret</span>',
            answerHtml: 'A',
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Secret', findRichText: true), findsNothing);
    expect(find.textContaining('Prompt', findRichText: true), findsWidgets);
  });

  testWidgets('hidden speech has no media notice', (tester) async {
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<div style="display:none"><tts service="unknown">hidden</tts></div>',
            answerHtml: 'A',
          ),
        ]),
        actions: _FakePreviewActions(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Some media cannot be played here.'), findsNothing);
  });

  for (final markup in [
    '[sound:clip.mp3]',
    '[sound:https://example.org/clip.mp3]',
    '[sound:clip.mp4]',
    '<script>void 0</script>[sound:clip.mp4]',
    '<img src="diagram.png">',
    '<script>void 0</script><img src="diagram.png">',
    '<audio src="clip.mp3"></audio>',
    '<video src="clip.mp4"></video>',
    '<tts service="unknown">test</tts>',
    '<script>void 0</script><tts service="unknown">test</tts>',
  ]) {
    testWidgets('unsupported media is visible in preview $markup', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          () => _session([
            CardBrowserPreviewCard(
              id: BigInt.one,
              questionHtml: markup,
              answerHtml: 'a',
            ),
          ]),
          actions:
              markup == '[sound:clip.mp3]' || markup.contains('diagram.png')
              ? null
              : _FakePreviewActions(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Some media cannot be played here.'), findsOneWidget);
    });
  }
  testWidgets('script previews expose retry after a media read failure', (
    tester,
  ) async {
    final actions = _FakePreviewActions()..failMediaReadCount = 1;
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml:
                '<script>window.previewReady = true;</script>'
                '<audio src="read-error.mp3"></audio>',
            answerHtml: 'A',
          ),
        ]),
        actions: actions,
      ),
    );
    await tester.pumpAndSettle();

    final previousScriptViewKey = tester
        .widget<PreviewerScriptView>(find.byType(PreviewerScriptView))
        .key;
    expect(
      find.text('The preview action could not be completed.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    final retriedScriptViewKey = tester
        .widget<PreviewerScriptView>(find.byType(PreviewerScriptView))
        .key;
    expect(retriedScriptViewKey, isNot(previousScriptViewKey));
    expect(actions.mediaReads, ['read-error.mp3', 'read-error.mp3']);
    expect(
      find.text('The preview action could not be completed.'),
      findsNothing,
    );
  });

  testWidgets('missing and empty local media show retry without hiding HTML', (
    tester,
  ) async {
    final actions = _FakePreviewActions()
      ..missingMediaOnce.add('missing.mp3')
      ..emptyMediaOnce.add('empty.mp3');
    final player = _FakeAudioPlayer();
    await tester.pumpWidget(
      _app(
        () => _session([
          CardBrowserPreviewCard(
            id: BigInt.one,
            questionHtml: '<p>[sound:missing.mp3]</p>',
            answerHtml: 'A1',
          ),
          CardBrowserPreviewCard(
            id: BigInt.two,
            questionHtml: '<p>[sound:empty.mp3]</p>',
            answerHtml: 'A2',
          ),
        ]),
        actions: actions,
        audioPlayerFactory: () => player,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('[sound:missing.mp3]'), findsOneWidget);
    expect(
      find.text('The preview action could not be completed.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(
      find.text('The preview action could not be completed.'),
      findsNothing,
    );
    expect(find.text('▶'), findsOneWidget);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Next card').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('[sound:empty.mp3]'), findsOneWidget);
    expect(
      find.text('The preview action could not be completed.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(
      find.text('The preview action could not be completed.'),
      findsNothing,
    );
    expect(find.text('▶'), findsOneWidget);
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
  ReviewerAudioPlayer Function()? audioPlayerFactory,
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
    audioPlayerFactory: audioPlayerFactory,
  ),
);

final class _FakePreviewActions implements CardBrowserPreviewActions {
  final markIds = <BigInt>[];
  final flagWrites = <(BigInt, PreviewerFlag)>[];
  bool failFirstStateRead = false;
  BigInt? failCardId;
  BigInt? markedCardId;
  int stateReads = 0;
  final mediaReads = <String>[];
  int failMediaReadCount = 0;
  final missingMediaOnce = <String>{};
  final emptyMediaOnce = <String>{};
  final pendingMediaReads = <String, Completer<Stream<List<int>>?>>{};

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

  @override
  Future<Stream<List<int>>?> readPreviewMedia(String filename) async {
    mediaReads.add(filename);
    if (failMediaReadCount > 0) {
      failMediaReadCount--;
      throw StateError('temporary collection media failure');
    }
    if (missingMediaOnce.remove(filename)) return null;
    if (emptyMediaOnce.remove(filename)) return Stream.value(const <int>[]);
    final pendingRead = pendingMediaReads.remove(filename);
    if (pendingRead != null) return pendingRead.future;
    return Stream.value(filename == 'answer.ogg' ? [4, 5] : [1, 2, 3]);
  }
}

final class _FakeAudioPlayer implements ReviewerAudioPlayer {
  final playedBytes = <List<int>>[];
  final playedMimeTypes = <String>[];
  int playCount = 0;
  int stopCount = 0;
  bool failNextPlay = false;
  bool failNextStop = false;
  bool playing = false;
  bool disposed = false;
  Completer<void>? _completion;
  Completer<void>? stopGate;

  @override
  Future<void> play(Uint8List bytes, String mimeType) async {
    playCount++;
    if (failNextPlay) {
      failNextPlay = false;
      throw StateError('platform playback failed');
    }
    playedBytes.add(bytes);
    playedMimeTypes.add(mimeType);
    playing = true;
    _completion = Completer<void>();
    await _completion!.future;
  }

  @override
  Future<void> stop() async {
    stopCount++;
    if (failNextStop) {
      failNextStop = false;
      throw StateError('platform stop failed');
    }
    await stopGate?.future;
    playing = false;
    if (!(_completion?.isCompleted ?? true)) _completion!.complete();
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await stop();
  }
}

Future<void> _tapPlayLink(WidgetTester tester) async {
  final topLeft = tester.getTopLeft(find.text('▶'));
  await tester.tapAt(topLeft + const Offset(2, 10));
}
