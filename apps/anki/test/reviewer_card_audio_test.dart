/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:html/parser.dart' as html_parser;

import 'dart:ui' show Size;

import 'package:anki_backend_models/anki_backend_models.dart'
    show BrowserCardTemplateRenderer;

import 'package:anki_app/reviewer_card_audio.dart';
import 'package:audioplayers/audioplayers.dart' as audioplayers;
import 'package:audioplayers_platform_interface/audioplayers_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FrontSide keeps question text without repeating media', () async {
    const q =
        '<tts service="android" hidden>secret</tts>Q[sound:q.mp3]<tts service="android">text</tts><audio src="clip.mp3"></audio>';
    final front = reviewerFrontSideContent(q);
    expect(front, contains('text'));
    Future<ReviewerCardAudioContent> prepare(
      String source,
      ReviewerAudioSide side,
    ) => prepareReviewerCardAudio(
      source,
      cardIdentity: 'front',
      side: side,
      readMedia: (_) async => Stream.value([1]),
    );
    final question = await prepare(q, ReviewerAudioSide.question);
    final answer = await prepare(
      '${front}A[sound:a.mp3]',
      ReviewerAudioSide.answer,
    );
    expect(answer.speechClips, isEmpty);
    expect(answer.html, contains('hidden='));
    expect(answer.voiceFallback?.text, isNot(contains('secret')));
    expect(answer.tracks.single.filename, 'a.mp3');
    for (final repeat in [true, false]) {
      expect(
        reviewerReplayAudioTracks(
          question: question.tracks,
          answer: answer.tracks,
          showingAnswer: true,
          replayQuestionOnAnswer: repeat,
        ).map((track) => track.filename),
        [
          if (repeat) ...['q.mp3', 'clip.mp3'],
          'a.mp3',
        ],
      );
    }
  });
  test(
    'unknown TTS service preserves text and reports unavailability',
    () async {
      final result = await prepareReviewerCardAudio(
        '<tts service="unknown">hello</tts>',
        cardIdentity: 'unknown',
        side: ReviewerAudioSide.question,
        readMedia: (_) async => null,
      );
      expect(result.speechClips, isEmpty);
      expect(result.html, contains('data-anki-tts-unavailable'));
      expect(result.html, contains('hello'));
    },
  );
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a stop during source startup settles the real player waiter', () async {
    final platform = _FakeAudioplayersPlatform();
    final globalPlatform = _FakeGlobalAudioplayersPlatform();
    AudioplayersPlatformInterface.instance = platform;
    GlobalAudioplayersPlatformInterface.instance = globalPlatform;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final player = AudioplayersReviewerAudioPlayer();
    final play = player.play(Uint8List.fromList([1]), 'audio/mpeg');
    await platform.sourceStarted.future;
    await player.stop();
    platform.releaseSource.complete();

    await expectLater(play.timeout(const Duration(seconds: 1)), completes);
    await player.dispose();
    await globalPlatform.dispose();
  });

  test('a real player completion event releases the playback waiter', () async {
    final platform = _FakeAudioplayersPlatform();
    final globalPlatform = _FakeGlobalAudioplayersPlatform();
    AudioplayersPlatformInterface.instance = platform;
    GlobalAudioplayersPlatformInterface.instance = globalPlatform;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final player = AudioplayersReviewerAudioPlayer();
    final play = player.play(Uint8List.fromList([1]), 'audio/mpeg');
    await platform.sourceStarted.future;
    platform.releaseSource.complete();
    await platform.resumed.future;
    platform.events.values.single.add(
      const audioplayers.AudioEvent(
        eventType: audioplayers.AudioEventType.complete,
      ),
    );

    await expectLater(play.timeout(const Duration(seconds: 1)), completes);
    await player.dispose();
    await globalPlatform.dispose();
  });

  test(
    'an asynchronous player failure settles the playback completion',
    () async {
      final platform = _FakeAudioplayersPlatform()..failResume = true;
      final globalPlatform = _FakeGlobalAudioplayersPlatform();
      AudioplayersPlatformInterface.instance = platform;
      GlobalAudioplayersPlatformInterface.instance = globalPlatform;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final playback = ReviewerAudioPlayback(AudioplayersReviewerAudioPlayer());
      final run = playback.playTracks([
        ReviewerAudioTrack('question.mp3', Uint8List.fromList([1])),
      ]);
      final completion = playback.playbackComplete;
      await platform.sourceStarted.future;
      platform.releaseSource.complete();

      await run.timeout(const Duration(seconds: 1));
      await completion.timeout(const Duration(seconds: 1));
      expect(playback.error, isA<StateError>());
      await playback.dispose();
      await globalPlatform.dispose();
    },
  );

  test('disposing during real playback settles the playback futures', () async {
    final platform = _FakeAudioplayersPlatform();
    final globalPlatform = _FakeGlobalAudioplayersPlatform();
    AudioplayersPlatformInterface.instance = platform;
    GlobalAudioplayersPlatformInterface.instance = globalPlatform;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final playback = ReviewerAudioPlayback(AudioplayersReviewerAudioPlayer());
    final run = playback.playTracks([
      ReviewerAudioTrack('question.mp3', Uint8List.fromList([1])),
    ]);
    final completion = playback.playbackComplete;
    await platform.sourceStarted.future;
    platform.releaseSource.complete();
    await platform.resumed.future;
    await Future<void>.delayed(Duration.zero);

    await playback.dispose();
    await completion.timeout(const Duration(seconds: 1));
    await run.timeout(const Duration(seconds: 1));

    expect(playback.isPlaying, isFalse);
    expect(platform.disposedPlayers, platform.playerIds);
    await globalPlatform.dispose();
  });

  test('replaying during real playback settles the old waiter and resumes only the replacement', () async {
    final platform = _FakeAudioplayersPlatform();
    final globalPlatform = _FakeGlobalAudioplayersPlatform();
    AudioplayersPlatformInterface.instance = platform;
    GlobalAudioplayersPlatformInterface.instance = globalPlatform;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    final playback = ReviewerAudioPlayback(AudioplayersReviewerAudioPlayer());
    final track = ReviewerAudioTrack('question.mp3', Uint8List.fromList([1]));
    final previousRun = playback.playTracks([track]);
    await platform.sourceStarted.future;
    platform.releaseSource.complete();
    await platform.resumed.future;
    await Future<void>.delayed(Duration.zero);
    final previousCompletion = playback.playbackComplete;
    final resumeCountBeforeReplay = platform.resumedPlayers.length;

    final replacementRun = playback.playTracks([track]);
    final replacementCompletion = playback.playbackComplete;
    await previousCompletion.timeout(const Duration(seconds: 1));
    await previousRun.timeout(const Duration(seconds: 1));
    await platform.waitForPlayerCount(2);
    await platform.sourceStartedFor(1);
    final replacementPlayerId = platform.playerIds[1];
    platform.releaseSourceFor(1);
    await platform.resumedFor(replacementPlayerId).future;
    expect(platform.resumedPlayers.skip(resumeCountBeforeReplay), [
      replacementPlayerId,
    ]);
    platform.events[replacementPlayerId]!.add(
      const audioplayers.AudioEvent(
        eventType: audioplayers.AudioEventType.complete,
      ),
    );
    await replacementCompletion.timeout(const Duration(seconds: 1));
    await replacementRun.timeout(const Duration(seconds: 1));

    expect(platform.disposedPlayers, platform.playerIds);
    await playback.dispose();
    await globalPlatform.dispose();
  });

  test(
    'a late startup from the previous card cannot resume replacement audio',
    () async {
      final platform = _FakeAudioplayersPlatform();
      final globalPlatform = _FakeGlobalAudioplayersPlatform();
      AudioplayersPlatformInterface.instance = platform;
      GlobalAudioplayersPlatformInterface.instance = globalPlatform;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final playback = ReviewerAudioPlayback(AudioplayersReviewerAudioPlayer());
      final previousRun = playback.playTracks([
        ReviewerAudioTrack('old.mp3', Uint8List.fromList([1])),
      ]);
      await platform.sourceStarted.future;
      final previousPlayerId = platform.playerIds.first;

      final replacementRun = playback.playTracks([
        ReviewerAudioTrack('new.mp3', Uint8List.fromList([2])),
      ]);
      await platform.waitForPlayerCount(2);
      await platform.sourceStartedFor(1);
      final replacementPlayerId = platform.playerIds[1];
      platform.releaseSourceFor(1);
      await platform.resumedFor(replacementPlayerId).future;
      platform.events[replacementPlayerId]!.add(
        const audioplayers.AudioEvent(
          eventType: audioplayers.AudioEventType.complete,
        ),
      );
      await replacementRun;

      platform.releaseSourceFor(0);
      await previousRun;
      expect(platform.resumedPlayers, [replacementPlayerId]);
      expect(platform.resumedPlayers, isNot(contains(previousPlayerId)));
      await playback.dispose();
      await globalPlatform.dispose();
    },
  );

  test(
    'a failed stop settles the old waiter and aborts replacement playback',
    () async {
      final platform = _FakeAudioplayersPlatform();
      final globalPlatform = _FakeGlobalAudioplayersPlatform();
      AudioplayersPlatformInterface.instance = platform;
      GlobalAudioplayersPlatformInterface.instance = globalPlatform;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);

      final playback = ReviewerAudioPlayback(AudioplayersReviewerAudioPlayer());
      final previousRun = playback.playTracks([
        ReviewerAudioTrack('old.mp3', Uint8List.fromList([1])),
      ]);
      await platform.sourceStarted.future;
      platform.releaseSource.complete();
      await platform.resumed.future;
      await Future<void>.delayed(Duration.zero);

      platform.failStop = true;
      final replacementRun = playback.playTracks([
        ReviewerAudioTrack('new.mp3', Uint8List.fromList([2])),
      ]);
      await replacementRun.timeout(
        const Duration(seconds: 1),
        onTimeout: () =>
            throw StateError('replacement playback did not finish'),
      );
      await previousRun.timeout(
        const Duration(seconds: 1),
        onTimeout: () => throw StateError('previous playback did not finish'),
      );
      expect(playback.error, isA<StateError>());
      expect(platform.playerIds, hasLength(1));

      platform.failStop = false;
      await playback.dispose();
      await globalPlatform.dispose();
    },
  );

  test(
    'extracts source ordered TTS markup and preserves its voice locale',
    () async {
      final content = await prepareReviewerCardAudio(
        '<p>[sound:first.mp3] [anki:tts lang=ja_JP speed=0.8 '
        'voices=voice-one,voice-two]語<b>字</b>[...]'
        '[/anki:tts] [anki:tts lang=en_GB]hello[/anki:tts]</p>',
        cardIdentity: 'tts-card',
        side: ReviewerAudioSide.question,
        clozeReplacement: 'shown',
        readMedia: (_) async => Stream<List<int>>.value([1]),
      );

      expect(
        content.speechClips.map((clip) => (clip.text, clip.locale, clip.speed)),
        [('語 字 [...]', 'ja_JP', 0.8), ('hello', 'en_GB', 1.0)],
      );
      expect(content.speechClips.first.requestedVoices, [
        'voice-one',
        'voice-two',
      ]);
      expect(content.speechClips.first.voice, 'ja_JP');
      expect(content.speechClips.first.speed, 0.8);
      expect(content.mediaItems, const [
        ReviewerAudioMediaItem(0),
        ReviewerSpeechMediaItem(0),
        ReviewerSpeechMediaItem(1),
      ]);
      expect(content.html, contains('語<b>字</b>[...]'));
      expect(content.html, isNot(contains('<tts')));
    },
  );

  test('preserves spaces in quoted requested voice names', () async {
    final content = await prepareReviewerCardAudio(
      '[anki:tts lang=en_US voices="Voice One,Voice Two"]hello[/anki:tts]',
      cardIdentity: 'quoted-voices',
      side: ReviewerAudioSide.question,
      readMedia: (_) async => null,
    );

    expect(content.speechClips.single.requestedVoices, [
      'Voice One',
      'Voice Two',
    ]);
  });

  test('question speech never substitutes data-cloze answers', () async {
    const source =
        '<tts service="android"><span data-cloze="secret">[...]</span></tts>';
    final content = await prepareReviewerCardAudio(
      source,
      cardIdentity: 'masked',
      side: ReviewerAudioSide.question,
      clozeReplacement: reviewerClozeReplacementFromHtml(source),
      readMedia: (_) async => null,
    );
    expect(content.speechClips.single.text, '[...]');
    expect(content.voiceFallback?.text, '[...]');
  });

  test('template CSS excludes hidden answer tracks and fallback', () async {
    final content = await prepareReviewerCardAudio(
      BrowserCardTemplateRenderer.studyHtml(
        'Question<div class="answer">secret [sound:answer.mp3]</div>',
        '.card.card2 .answer{display:none}',
        1,
      ),
      cardIdentity: 'style',
      side: ReviewerAudioSide.question,
      readMedia: (_) async => Stream.value([1]),
    );
    expect(content.tracks, isEmpty);
    expect(content.voiceFallback?.text, 'Question');
  });

  for (final preview in [true, false]) {
    test(
      'CSS sibling selectors suppress hidden audio preview=$preview',
      () async {
        final content = await prepareReviewerCardAudio(
          '<style>img + span {display:none}</style><img src="x.png"><span>[sound:answer.mp3]</span>',
          cardIdentity: 'sibling',
          side: ReviewerAudioSide.question,
          preserveEmbeddedMedia: preview,
          readMedia: (_) async => Stream.value([1]),
        );
        expect(content.tracks, isEmpty);
        expect(content.mediaItems, isEmpty);
      },
    );
  }

  test('hidden embedded media cannot autoplay in script previews', () async {
    final content = await prepareReviewerCardAudio(
      '<script>void 0</script><audio hidden autoplay src="a.mp3"></audio><div hidden><audio autoplay src="b.mp3"></audio><video autoplay src="v.mp4"></video></div>',
      cardIdentity: 'hidden',
      side: ReviewerAudioSide.question,
      preserveEmbeddedMedia: true,
      readMedia: (_) async => null,
    );
    expect(content.html, isNot(contains('autoplay')));
    expect(content.mediaItems, isEmpty);
  });

  for (final preview in [false, true]) {
    test(
      'TTS markers in cloze attributes stay inert preview=$preview',
      () async {
        final content = await prepareReviewerCardAudio(
          '<span data-cloze="[anki:tts lang=en_US]secret[/anki:tts]">[...]</span>',
          cardIdentity: 'attribute',
          side: ReviewerAudioSide.question,
          preserveEmbeddedMedia: preview,
          readMedia: (_) async => null,
        );
        expect(
          content.html,
          contains('data-cloze="[anki:tts lang=en_US]secret[/anki:tts]"'),
        );
        expect(content.speechClips, isEmpty);
        expect(content.voiceFallback?.text, '[...]');
      },
    );
  }
  test('hidden TTS descendants stay hidden after unwrapping', () async {
    const q =
        '<style>tts .answer{display:none}</style><tts service="android">Q<span class="answer">secret</span></tts>';
    for (final source in [q, reviewerFrontSideContent(q)]) {
      final content = await prepareReviewerCardAudio(
        source,
        cardIdentity: 'tts',
        side: ReviewerAudioSide.question,
        readMedia: (_) async => null,
      );
      expect(content.html, contains('hidden='));
      expect(content.voiceFallback?.text, 'Q');
    }
  });

  for (final preview in [false, true]) {
    test('hidden sibling survives speech preparation preview=$preview', () async {
      const q =
          '<style>tts + span{display:none}</style><tts service="android">Q</tts><span>secret</span>';
      for (final source in [q, reviewerFrontSideContent(q)]) {
        final content = await prepareReviewerCardAudio(
          source,
          cardIdentity: 'sibling',
          side: ReviewerAudioSide.question,
          preserveEmbeddedMedia: preview,
          readMedia: (_) async => null,
        );
        expect(content.html, contains('hidden='));
        expect(content.voiceFallback?.text, 'Q');
      }
    });
  }

  test('print-specific rules do not erase visible content', () async {
    final content = await prepareReviewerCardAudio(
      '<style>@media print{.question{display:none}}</style><span class="question">Visible</span>',
      cardIdentity: 'print',
      side: ReviewerAudioSide.question,
      readMedia: (_) async => null,
    );
    expect(staticCardHtml(content.html), contains('Visible'));
    expect(content.html, isNot(contains('hidden=')));
  });

  test('screen rules and card-scoped front styles hide answers', () {
    expect(
      staticCardHtml(
        '<style>@media screen{.answer{display:none}}</style><span class="answer">secret</span>',
      ),
      isNot(contains('secret')),
    );
    expect(
      staticCardHtml(
        reviewerFrontSideContent(
          '<tts service="android">Q<span class="answer">secret</span></tts>',
          css: '.card tts .answer{display:none}',
        ),
      ),
      isNot(contains('secret')),
    );
  });

  test('card-specific display takes priority over generic hiding', () {
    for (final css in [
      '.answer{display:none}.card2 .answer{display:block}',
      '.card2 .answer{display:block}.answer{display:none}',
      '.answer{display:none;display:block}',
    ]) {
      final shown = staticCardHtml(
        BrowserCardTemplateRenderer.studyHtml(
          '<span class="answer">Visible</span>',
          css,
          1,
        ),
      );
      expect(shown, contains('Visible'));
    }
  });

  test('conditional speech wrappers and print overrides do not disclose answers', () async {
    const source =
        '<style>@media screen{.answer{display:none}} @media print{.answer{display:block}} @media (min-width:1px){tts .hinted{display:none}}</style><tts service="android">Q<span class="hinted">secret</span></tts><span class="answer">secret [sound:a.mp3]</span>';
    final content = await prepareReviewerCardAudio(
      source,
      cardIdentity: 'media',
      side: ReviewerAudioSide.question,
      readMedia: (_) async => Stream.value([1]),
    );
    expect(content.tracks, isEmpty);
    expect(content.voiceFallback?.text, 'Q');
    expect(
      staticCardHtml(content.html, viewport: const Size(320, 640)),
      isNot(contains('secret')),
    );
  });

  test('responsive visibility survives audio link replacement', () async {
    final content = await prepareReviewerCardAudio(
      '<style>.prompt{display:none}@media (min-width:1px){audio + span{display:none}.prompt{display:block}}</style><audio src="q.mp3"></audio><span>secret</span><div class="prompt">prompt text</div>',
      cardIdentity: 'responsive',
      side: ReviewerAudioSide.question,
      readMedia: (_) async => Stream.value([1]),
    );
    final display = staticCardHtml(
      content.html,
      viewport: const Size(320, 640),
    );
    expect(display, isNot(contains('secret')));
    expect(display, contains('prompt text'));
  });

  for (final preview in [false, true]) {
    test(
      'responsive sibling visibility survives inserted links preview=$preview',
      () async {
        final content = await prepareReviewerCardAudio(
          '<style>@media (min-width:1px){img + span{display:none}}</style><img src="q.png">[sound:q.mp3]<span>secret</span>',
          cardIdentity: 'insert',
          side: ReviewerAudioSide.question,
          preserveEmbeddedMedia: preview,
          readMedia: (_) async => Stream.value([1]),
        );
        expect(content.tracks.single.filename, 'q.mp3');
        expect(
          staticCardHtml(content.html, viewport: const Size(320, 640)),
          isNot(contains('secret')),
        );
      },
    );
  }

  test('unconditional sibling hiding survives conditional overrides', () async {
    final content = await prepareReviewerCardAudio(
      '<style>img + span{display:none}@media(max-width:1px){span{display:block}}</style><img src="q.png">[sound:q.mp3]<span>secret</span>',
      cardIdentity: 'conditional',
      side: ReviewerAudioSide.question,
      readMedia: (_) async => Stream.value([1]),
    );
    expect(
      staticCardHtml(content.html, viewport: const Size(320, 640)),
      isNot(contains('secret')),
    );
  });

  for (final preview in [true, false]) {
    test('generated link cannot reveal a sibling preview=$preview', () async {
      final content = await prepareReviewerCardAudio(
        '<style>@media (min-width:1px){.answer{display:none} a + .answer{display:block}}</style>[sound:q.mp3]<span class="answer">secret</span>',
        cardIdentity: 'negative',
        side: ReviewerAudioSide.question,
        preserveEmbeddedMedia: preview,
        readMedia: (_) async => Stream.value([1]),
      );
      expect(
        staticCardHtml(content.html, viewport: const Size(320, 640)),
        isNot(contains('secret')),
      );
    });
  }

  test('print styles and inline comments cannot disclose answers', () async {
    const q =
        '<style>.answer{display:none}</style><style media="print">.answer{display:block}</style>Q<span class="answer">secret[sound:a.mp3]</span><span style="display: /* concealed */ none !important">secret[sound:b.mp3]</span>';
    final content = await prepareReviewerCardAudio(
      q,
      cardIdentity: 'inline',
      side: ReviewerAudioSide.question,
      readMedia: (_) async => Stream.value([1]),
    );
    expect(content.tracks, isEmpty);
    expect(content.voiceFallback?.text, 'Q');
    expect(staticCardHtml(content.html), isNot(contains('secret')));
  });

  test('nested hidden answers stay out of speech and fallback', () async {
    final content = await prepareReviewerCardAudio(
      '<tts service="android">Question<span hidden>secret</span><div style="display:none">answer</div></tts>',
      cardIdentity: 'nested',
      side: ReviewerAudioSide.question,
      readMedia: (_) async => null,
    );
    expect(content.speechClips.single.text, 'Question');
    expect(content.voiceFallback?.text, 'Question');
  });

  test(
    'TTS extraction spaces adjacent inline text and reads cloze answers',
    () async {
      final content = await prepareReviewerCardAudio(
        '<tts service="android" voice="en_GB">hello<b>there</b> [...].</tts>',
        cardIdentity: 'inline-tts',
        side: ReviewerAudioSide.answer,
        clozeReplacement: 'hidden word',
        readMedia: (_) async => null,
      );

      expect(content.speechClips.single.text, 'hello there hidden word.');
      expect(
        reviewerClozeReplacementFromHtml(
          '<span class="cloze" data-cloze="answer">[...]</span>',
        ),
        'answer',
      );
    },
  );

  test(
    'voice fallback omits script, style, and raw media references',
    () async {
      final content = await prepareReviewerCardAudio(
        '<p>hello [sound:secret.mp3] <audio src="clip.ogg"></audio> there</p>'
        '<script>secret javascript</script><style>secret css</style>',
        cardIdentity: 'voice-fallback',
        side: ReviewerAudioSide.question,
        readMedia: (_) async => null,
      );

      expect(content.speechClips, isEmpty);
      expect(content.voiceFallback?.text, 'hello there');
    },
  );

  test(
    'matched parent TTS markup suppresses nested speech extraction',
    () async {
      final content = await prepareReviewerCardAudio(
        '<tts service="android" voice="en_GB">outer '
        '<tts service="android" voice="fr_FR">inner</tts></tts>',
        cardIdentity: 'nested-tts',
        side: ReviewerAudioSide.question,
        readMedia: (_) async => null,
      );

      expect(content.speechClips.map((clip) => clip.text), ['outer inner']);
      expect(content.speechClips, hasLength(1));
      expect(
        html_parser.parseFragment(content.html).text,
        contains('outer inner'),
      );
    },
  );

  test(
    'keeps source video and audio in AV order without routing video as audio',
    () async {
      final content = await prepareReviewerCardAudio(
        '<p>[sound:clip.mkv] middle [sound:speech.mp3]</p>',
        cardIdentity: 'card-1',
        side: ReviewerAudioSide.question,
        readMedia: (filename) async => Stream<List<int>>.value(
          filename == 'speech.mp3' ? [1, 2] : [9, 9, 9],
        ),
      );

      expect(content.tracks, hasLength(1));
      expect(content.tracks.single.filename, 'speech.mp3');
      expect(content.mediaItems, [
        const ReviewerVideoMediaItem('card-1:q:0'),
        const ReviewerAudioMediaItem(0),
      ]);
      expect(content.html, contains('<video src="clip.mkv"'));
      expect(content.html, contains('data-file="clip.mkv"'));
      expect(content.html, contains('data-play="card-1:q:0"'));
      expect(content.html, contains('href="playsound:q:0"'));
    },
  );

  test(
    'tracks authored videos in side order with card-unique AV IDs',
    () async {
      const source =
          '<p>start</p><video controls autoplay>'
          '<source src="local.mp4" type="video/mp4"></video><p>end</p>';
      final firstCard = await prepareReviewerCardAudio(
        source,
        cardIdentity: 'card-10',
        side: ReviewerAudioSide.question,
        readMedia: (_) async => null,
      );
      final nextCard = await prepareReviewerCardAudio(
        source,
        cardIdentity: 'card-11',
        side: ReviewerAudioSide.question,
        readMedia: (_) async => null,
      );
      final manualVideo = await prepareReviewerCardAudio(
        '<video controls src="manual.mp4"></video>',
        cardIdentity: 'card-12',
        side: ReviewerAudioSide.question,
        readMedia: (_) async => null,
      );

      expect(firstCard.tracks, isEmpty);
      expect(firstCard.mediaItems, const [
        ReviewerVideoMediaItem('card-10:q:0'),
      ]);
      expect(nextCard.mediaItems, const [
        ReviewerVideoMediaItem('card-11:q:0'),
      ]);
      expect(firstCard.html, contains('data-play="card-10:q:0"'));
      expect(firstCard.html, contains('data-file="local.mp4"'));
      expect(firstCard.html, contains('<source src="local.mp4"'));
      expect(manualVideo.mediaItems, const [
        ReviewerVideoMediaItem('card-12:q:0', autoplay: false),
      ]);
      expect(
        reviewerReplayMediaItems(
          question: manualVideo,
          answer: null,
          showingAnswer: false,
          replayQuestionOnAnswer: true,
        ),
        const [ReviewerVideoMediaItem('card-12:q:0')],
      );
      var manualVideoStarted = false;
      await ReviewerAudioPlayback(_FakeReviewerAudioPlayer()).playMediaItems(
        manualVideo.mediaItems,
        const [],
        playVideo: (_, _) async {
          manualVideoStarted = true;
          return true;
        },
      );
      expect(manualVideoStarted, isFalse);
      expect(
        reviewerHasAudioOnSide(
          question: firstCard.tracks,
          answer: const [],
          questionItems: firstCard.mediaItems,
          showingAnswer: false,
        ),
        isTrue,
      );
    },
  );

  test('replay offsets answer audio indices after question AV items', () {
    final question = ReviewerCardAudioContent(
      html: '',
      tracks: [
        ReviewerAudioTrack('q1.mp3', Uint8List(0)),
        ReviewerAudioTrack('q2.mp3', Uint8List(0)),
      ],
      mediaItems: const [
        ReviewerAudioMediaItem(0),
        ReviewerVideoMediaItem('card:q:1'),
        ReviewerAudioMediaItem(1),
      ],
    );
    final answer = ReviewerCardAudioContent(
      html: '',
      tracks: [
        ReviewerAudioTrack('a1.mp3', Uint8List(0)),
        ReviewerAudioTrack('a2.mp3', Uint8List(0)),
      ],
      mediaItems: const [
        ReviewerVideoMediaItem('card:a:0'),
        ReviewerAudioMediaItem(0),
        ReviewerAudioMediaItem(1),
      ],
    );

    expect(
      reviewerReplayMediaItems(
        question: question,
        answer: answer,
        showingAnswer: true,
        replayQuestionOnAnswer: true,
      ),
      const [
        ReviewerAudioMediaItem(0),
        ReviewerAudioMediaItem(1),
        ReviewerVideoMediaItem('card:a:0'),
        ReviewerAudioMediaItem(2),
        ReviewerAudioMediaItem(3),
      ],
    );
  });

  test(
    'resolves local sound refs in order and leaves remote media untouched',
    () async {
      final content = await prepareReviewerCardAudio(
        '<p>before [sound:first.mp3] middle <audio src="second.ogg"></audio> '
        '<audio src="https://example.test/remote.mp3"></audio> after</p>',
        cardIdentity: 'card-2',
        side: ReviewerAudioSide.question,
        readMedia: (filename) async => Stream.value([filename.length]),
      );

      expect(content.tracks.map((track) => track.filename), [
        'first.mp3',
        'second.ogg',
      ]);
      expect(content.html, contains('playsound:q:0'));
      expect(content.html, contains('playsound:q:1'));
      expect(content.html, contains('https://example.test/remote.mp3'));
      expect(content.html, contains('<p>before'));
      expect(content.html, contains('after</p>'));
      expect(
        reviewerHasAudioOnSide(
          question: content.tracks,
          answer: const [],
          questionItems: content.mediaItems,
          showingAnswer: false,
        ),
        isTrue,
      );
      expect(
        reviewerHasAudioOnSide(
          question: content.tracks,
          answer: const [],
          showingAnswer: true,
        ),
        isFalse,
      );
    },
  );

  test(
    'resolves local card images and preserves remote or missing sources',
    () async {
      final requested = <String>[];
      final content = await prepareReviewerCardAudio(
        '<p><img src="art/front image.png" alt="front">'
        '<img src="https://cdn.example/back.jpg">'
        '<img src="missing.png"><img src="broken.png"></p>',
        cardIdentity: 'card-image',
        side: ReviewerAudioSide.question,
        readMedia: (filename) async {
          requested.add(filename);
          if (filename == 'art/front image.png') {
            return Stream<List<int>>.value([0, 1, 2]);
          }
          if (filename == 'broken.png') {
            throw StateError('media store unavailable');
          }
          return null;
        },
      );

      expect(requested, ['art/front image.png', 'missing.png', 'broken.png']);
      expect(content.html, contains('src="data:image/png;base64,AAEC"'));
      expect(content.html, contains('alt="front"'));
      expect(content.html, contains('src="https://cdn.example/back.jpg"'));
      expect(content.html, contains('src="missing.png"'));
      expect(content.html, contains('src="broken.png"'));
    },
  );

  test('missing and unavailable media keep the original card HTML', () async {
    final missing = await prepareReviewerCardAudio(
      '<p>[sound:missing.mp3]</p>',
      cardIdentity: 'card-3',
      side: ReviewerAudioSide.answer,
      readMedia: (_) async => null,
    );
    final unavailable = await prepareReviewerCardAudio(
      '<p>[sound:broken.mp3]</p>',
      cardIdentity: 'card-3',
      side: ReviewerAudioSide.answer,
      readMedia: (_) async => Stream<List<int>>.error(StateError('closed')),
    );

    expect(missing.html, '<p>[sound:missing.mp3]</p>');
    expect(unavailable.html, '<p>[sound:broken.mp3]</p>');
    expect(missing.tracks, isEmpty);
    expect(unavailable.tracks, isEmpty);
  });

  test('waits for video end before continuing the AV group and stops on early pause', () async {
    final player = _FakeReviewerAudioPlayer();
    final playback = ReviewerAudioPlayback(player);
    final track = ReviewerAudioTrack('speech.mp3', Uint8List.fromList([4]));
    final videoEnded = Completer<bool>();
    final order = <String>[];
    final run = playback.playMediaItems(
      const [ReviewerVideoMediaItem('q:0'), ReviewerAudioMediaItem(0)],
      [track],
      playVideo: (playId, _) {
        order.add(playId);
        return videoEnded.future;
      },
    );
    await Future<void>.delayed(Duration.zero);
    expect(player.played, isEmpty);
    expect(playback.isPlaying, isTrue);
    videoEnded.complete(true);
    await run;
    expect(order, ['q:0']);
    expect(player.played, [
      [4],
    ]);

    final videoPaused = Completer<bool>();
    final pauseRun = playback.playMediaItems(
      const [ReviewerVideoMediaItem('q:1'), ReviewerAudioMediaItem(0)],
      [track],
      playVideo: (_, _) => videoPaused.future,
    );
    await Future<void>.delayed(Duration.zero);
    videoPaused.complete(false);
    await pauseRun;
    expect(player.played, [
      [4],
    ]);
    expect(playback.isPlaying, isFalse);
    await playback.dispose();
  });

  test(
    'audio playback completes in order and releases wait after an error',
    () async {
      final player = _FakeReviewerAudioPlayer()..failNext = true;
      final playback = ReviewerAudioPlayback(player);
      final tracks = [
        ReviewerAudioTrack('question.mp3', Uint8List.fromList([1])),
        ReviewerAudioTrack('answer.mp3', Uint8List.fromList([2])),
      ];

      expect(reviewerAnswerAudioTracks(answer: [tracks[1]], autoplay: true), [
        tracks[1],
      ]);
      expect(
        reviewerAnswerAudioTracks(answer: [tracks[1]], autoplay: false),
        isEmpty,
      );
      expect(
        reviewerReplayAudioTracks(
          question: [tracks[0]],
          answer: [tracks[1]],
          showingAnswer: true,
          replayQuestionOnAnswer: true,
        ),
        [tracks[0], tracks[1]],
      );
      expect(
        reviewerReplayAudioTracks(
          question: [tracks[0]],
          answer: [tracks[1]],
          showingAnswer: true,
          replayQuestionOnAnswer: false,
        ),
        [tracks[1]],
      );

      await playback.playTracks(tracks);
      expect(player.played, [
        [1],
        [2],
      ]);
      expect(playback.isPlaying, isFalse);
      await playback.playbackComplete;
      expect(playback.error, isA<StateError>());

      await playback.playTracks(tracks);
      expect(player.played, [
        [1],
        [2],
        [1],
        [2],
      ]);
      expect(playback.error, isNull);

      final gate = Completer<void>();
      player.gateNext = gate;
      final previousCompletion = playback.playbackComplete;
      final run = playback.playTracks([tracks.first]);
      final completion = playback.playbackComplete;
      expect(playback.isPlaying, isTrue);
      expect(completion, isNot(same(previousCompletion)));
      gate.complete();
      await completion;
      await run;
      expect(playback.isPlaying, isFalse);

      final playGate = Completer<void>();
      final playStarted = Completer<void>();
      player.gateNext = playGate;
      player.playStarted = playStarted;
      final displacedRun = playback.playTracks([tracks.first]);
      await playStarted.future;
      final displacedCompletion = playback.playbackComplete;
      final stopGate = Completer<void>();
      player.stopGate = stopGate;
      var displacedDone = false;
      unawaited(displacedCompletion.then((_) => displacedDone = true));

      final replacementRun = playback.playTracks([tracks[1]]);
      await Future<void>.delayed(Duration.zero);
      expect(displacedDone, isFalse);
      stopGate.complete();
      await displacedCompletion;
      await displacedRun;
      await replacementRun;
      expect(displacedDone, isTrue);

      final failedStopGate = Completer<void>();
      final failedStopStarted = Completer<void>();
      player.gateNext = failedStopGate;
      player.playStarted = failedStopStarted;
      final failedStopRun = playback.playTracks([tracks.first]);
      await failedStopStarted.future;
      final failedStopCompletion = playback.playbackComplete;
      player.failStopNext = true;
      await playback.playTracks([tracks[1]]);
      await failedStopCompletion;
      expect(playback.error, isA<StateError>());
      player.activePlayGate?.complete();
      await failedStopRun;
      await playback.dispose();
    },
  );

  test('disposing playback interrupts the active audio waiter', () async {
    final player = _FakeReviewerAudioPlayer();
    final playback = ReviewerAudioPlayback(player);
    final gate = Completer<void>();
    final started = Completer<void>();
    player
      ..gateNext = gate
      ..playStarted = started;
    final track = ReviewerAudioTrack('question.mp3', Uint8List.fromList([1]));
    final run = playback.playTracks([track]);
    await started.future;
    final completion = playback.playbackComplete;

    await playback.dispose();
    await completion;
    await run;

    expect(playback.isPlaying, isFalse);
    expect(player.disposed, isTrue);
  });
}

final class _FakeReviewerAudioPlayer implements ReviewerAudioPlayer {
  final List<List<int>> played = [];
  bool failNext = false;
  bool failStopNext = false;
  Completer<void>? gateNext;
  Completer<void>? playStarted;
  Completer<void>? stopGate;

  @override
  Future<void> play(Uint8List bytes, String _) async {
    played.add(bytes.toList());
    if (failNext) {
      failNext = false;
      throw StateError('playback failed');
    }
    final gate = gateNext;
    gateNext = null;
    if (gate != null) {
      activePlayGate = gate;
      playStarted?.complete();
      playStarted = null;
      await gate.future;
      activePlayGate = null;
    }
  }

  Completer<void>? activePlayGate;
  bool disposed = false;

  @override
  Future<void> stop() async {
    if (failStopNext) {
      failStopNext = false;
      throw StateError('stop failed');
    }
    final active = activePlayGate;
    if (active != null && !active.isCompleted) active.complete();
    activePlayGate = null;
    final stopping = stopGate;
    stopGate = null;
    if (stopping != null) await stopping.future;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

final class _FakeAudioplayersPlatform extends AudioplayersPlatformInterface {
  final Map<String, StreamController<audioplayers.AudioEvent>> events = {};
  final List<String> playerIds = [];
  final List<String> disposedPlayers = [];
  final sourceStarted = Completer<void>();
  final releaseSource = Completer<void>();
  final resumed = Completer<void>();
  final Map<String, Completer<void>> _sourceStarted = {};
  final Map<String, Completer<void>> _releaseSource = {};
  final Map<String, Completer<void>> _resumed = {};
  final Map<int, Completer<void>> _playerCountCompleters = {};
  final List<String> resumedPlayers = [];
  bool failResume = false;
  bool failStop = false;

  @override
  Future<void> create(String playerId) async {
    playerIds.add(playerId);
    events[playerId] = StreamController<audioplayers.AudioEvent>.broadcast();
    for (final entry in _playerCountCompleters.entries) {
      if (playerIds.length >= entry.key && !entry.value.isCompleted) {
        entry.value.complete();
      }
    }
  }

  @override
  Future<void> dispose(String playerId) async {
    disposedPlayers.add(playerId);
    await events.remove(playerId)?.close();
  }

  @override
  Future<void> setSourceBytes(
    String playerId,
    Uint8List bytes, {
    String? mimeType,
  }) async {
    final started = _sourceStarted.putIfAbsent(playerId, Completer<void>.new);
    if (!started.isCompleted) started.complete();
    if (playerIds.first == playerId && !sourceStarted.isCompleted) {
      sourceStarted.complete();
    }
    final controller = events[playerId]!;
    final release = _releaseSource.putIfAbsent(
      playerId,
      () => playerIds.first == playerId ? releaseSource : Completer<void>(),
    );
    await release.future;
    controller.add(
      const audioplayers.AudioEvent(
        eventType: audioplayers.AudioEventType.prepared,
        isPrepared: true,
      ),
    );
  }

  @override
  Future<void> resume(String playerId) async {
    if (failResume) throw StateError('native playback failed');
    resumedPlayers.add(playerId);
    final resumed = _resumed.putIfAbsent(playerId, Completer<void>.new);
    if (!resumed.isCompleted) resumed.complete();
    if (playerIds.first == playerId && !this.resumed.isCompleted) {
      this.resumed.complete();
    }
  }

  Future<void> sourceStartedFor(int index) =>
      _sourceStarted.putIfAbsent(playerIds[index], Completer<void>.new).future;

  Future<void> waitForPlayerCount(int count) {
    if (playerIds.length >= count) return Future<void>.value();
    return _playerCountCompleters
        .putIfAbsent(count, Completer<void>.new)
        .future;
  }

  void releaseSourceFor(int index) =>
      _releaseSource[playerIds[index]]!.complete();

  Completer<void> resumedFor(String playerId) =>
      _resumed.putIfAbsent(playerId, Completer<void>.new);

  @override
  Future<int?> getCurrentPosition(String playerId) async => 0;

  @override
  Future<int?> getDuration(String playerId) async => 0;

  @override
  Future<void> stop(String playerId) async {
    if (failStop) throw StateError('native stop failed');
  }

  @override
  Future<void> release(String playerId) async {}

  @override
  Stream<audioplayers.AudioEvent> getEventStream(String playerId) =>
      events[playerId]!.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _FakeGlobalAudioplayersPlatform
    extends GlobalAudioplayersPlatformInterface {
  final events = StreamController<audioplayers.GlobalAudioEvent>.broadcast();

  @override
  Future<void> init() async {}

  @override
  Stream<audioplayers.GlobalAudioEvent> getGlobalEventStream() => events.stream;

  Future<void> dispose() => events.close();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
