/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/reviewer_card_audio.dart';
import 'package:anki_app/reviewer_tts.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('speech adapter forwards source locale, speed, and text', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final engine = _FakeFlutterTts();
    final player = FlutterTtsReviewerSpeechPlayer(engine: engine);

    await player.play(
      const ReviewerSpeechClip(text: 'こんにちは', locale: 'ja_JP', speed: 0.8),
    );

    expect(engine.calls, [
      'await:true',
      'language:ja-JP',
      'rate:0.8',
      'speak:こんにちは',
    ]);
  });

  test(
    'requested voice names use source order and exact locale matching',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final engine = _FakeFlutterTts()
        ..defaultEngine = 'com.android.tts'
        ..voices = [
          {'name': 'Second', 'locale': 'ja-JP'},
          {'name': 'First', 'locale': 'ja-JP'},
          {'name': 'First', 'locale': 'en-US'},
        ];
      final player = FlutterTtsReviewerSpeechPlayer(engine: engine);

      await player.play(
        const ReviewerSpeechClip(
          text: 'こんにちは',
          locale: 'ja_JP',
          requestedVoices: ['com.android.tts-First', 'com.android.tts-Second'],
        ),
      );

      expect(engine.calls, [
        'await:true',
        'language:ja-JP',
        'voices',
        'default-engine',
        'voice:First:ja-JP:',
        'rate:1.0',
        'speak:こんにちは',
      ]);
    },
  );

  test(
    'unavailable requested voices fall back to the configured locale',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final engine = _FakeFlutterTts()
        ..voices = [
          {'name': 'Other', 'locale': 'ja-JP'},
        ];
      final player = FlutterTtsReviewerSpeechPlayer(engine: engine);

      await player.play(
        const ReviewerSpeechClip(
          text: 'こんにちは',
          locale: 'ja_JP',
          requestedVoices: ['Missing'],
        ),
      );

      expect(engine.calls, [
        'await:true',
        'language:ja-JP',
        'voices',
        'default-engine',
        'rate:1.0',
        'speak:こんにちは',
      ]);
    },
  );

  test(
    'requested voice name carries the platform identifier to setVoice',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final engine = _FakeFlutterTts()
        ..voices = [
          {
            'name': 'Samantha',
            'locale': 'en-US',
            'identifier': 'com.apple.voice.compact.en-US.Samantha',
          },
        ];
      final player = FlutterTtsReviewerSpeechPlayer(engine: engine);

      await player.play(
        const ReviewerSpeechClip(
          text: 'Hello',
          locale: 'en_US',
          requestedVoices: ['Samantha'],
        ),
      );

      expect(
        engine.calls,
        contains('voice:Samantha:en-US:com.apple.voice.compact.en-US.Samantha'),
      );
    },
  );

  test('macOS and Windows use the source voice-name aliases', () async {
    for (final scenario in [
      (
        platform: TargetPlatform.macOS,
        nativeName: 'Samantha',
        requestedName: 'Apple_Samantha',
      ),
      (
        platform: TargetPlatform.windows,
        nativeName: 'Microsoft David Desktop',
        requestedName: 'Microsoft_David',
      ),
    ]) {
      debugDefaultTargetPlatformOverride = scenario.platform;
      final engine = _FakeFlutterTts()
        ..voices = [
          {'name': scenario.nativeName, 'locale': 'en-US'},
        ];
      final player = FlutterTtsReviewerSpeechPlayer(engine: engine);

      await player.play(
        ReviewerSpeechClip(
          text: 'Hello',
          locale: 'en_US',
          requestedVoices: [scenario.requestedName],
        ),
      );

      expect(engine.calls, contains('voice:${scenario.nativeName}:en-US:'));
      await player.dispose();
    }
    debugDefaultTargetPlatformOverride = null;
  });

  test('empty locales reset to the platform locale between clips', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final engine = _FakeFlutterTts();
    final player = FlutterTtsReviewerSpeechPlayer(
      engine: engine,
      defaultLocale: () => 'en_US',
    );

    await player.play(
      const ReviewerSpeechClip(text: 'bonjour', locale: 'fr_FR'),
    );
    await player.play(const ReviewerSpeechClip(text: 'hello', locale: ''));

    expect(engine.calls.where((call) => call.startsWith('language:')), [
      'language:fr-FR',
      'language:en-US',
    ]);
  });

  test(
    'stop during engine setup prevents speech from starting afterward',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final languageSetupStarted = Completer<void>();
      final languageSetupGate = Completer<void>();
      final engine = _FakeFlutterTts()
        ..languageSetupStarted = languageSetupStarted
        ..languageSetupGate = languageSetupGate;
      final player = FlutterTtsReviewerSpeechPlayer(engine: engine);

      final play = player.play(
        const ReviewerSpeechClip(text: 'hello', locale: 'en_US'),
      );
      await languageSetupStarted.future;
      await player.stop();
      languageSetupGate.complete();
      await play;

      expect(engine.calls, ['await:true', 'language:en-US', 'stop']);
    },
  );

  test('Web support is independent of the browser host platform', () {
    expect(
      reviewerSpeechEngineAvailable(
        isWeb: true,
        platform: TargetPlatform.linux,
      ),
      isTrue,
    );
    expect(
      reviewerSpeechEngineAvailable(
        isWeb: false,
        platform: TargetPlatform.linux,
      ),
      isFalse,
    );
  });

  test(
    'Linux reports speech as unavailable without claiming playback',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final engine = _FakeFlutterTts();
      final player = FlutterTtsReviewerSpeechPlayer(engine: engine);

      await expectLater(
        player.play(const ReviewerSpeechClip(text: 'hello', locale: '')),
        throwsA(isA<UnsupportedError>()),
      );
      expect(engine.calls, isEmpty);
    },
  );

  test(
    'speech queue cancellation stops the engine and settles completion',
    () async {
      final speech = _BlockingSpeechPlayer();
      final playback = ReviewerAudioPlayback(
        _NoopAudioPlayer(),
        speechPlayer: speech,
      );
      final run = playback.playMediaItems(
        const [ReviewerSpeechMediaItem(0)],
        const [],
        speechClips: const [ReviewerSpeechClip(text: 'hello', locale: 'en_GB')],
      );
      final completion = playback.playbackComplete;
      await speech.started.future;
      expect(speech.played, const [
        ReviewerSpeechClip(text: 'hello', locale: 'en_GB'),
      ]);

      await playback.stop();

      await run.timeout(const Duration(seconds: 1));
      await completion.timeout(const Duration(seconds: 1));
      expect(speech.stopCount, 1);
      expect(playback.isPlaying, isFalse);
      await playback.dispose();
    },
  );

  test(
    'speech engine failures remain visible to Reviewer playback state',
    () async {
      final failure = StateError('speech failed');
      final speech = _BlockingSpeechPlayer()..failure = failure;
      final playback = ReviewerAudioPlayback(
        _NoopAudioPlayer(),
        speechPlayer: speech,
      );

      await playback.playMediaItems(
        const [ReviewerSpeechMediaItem(0)],
        const [],
        speechClips: const [ReviewerSpeechClip(text: 'hello', locale: '')],
      );

      expect(playback.error, same(failure));
      await playback.dispose();
    },
  );

  test(
    'parsed TTS stays connected to the card-side autoplay media queue',
    () async {
      final content = await prepareReviewerCardAudio(
        '[anki:tts lang=en_US speed=0.8]hello[/anki:tts]',
        cardIdentity: 'card-1',
        side: ReviewerAudioSide.question,
        readMedia: (_) async => null,
      );
      final speech = _BlockingSpeechPlayer();
      final playback = ReviewerAudioPlayback(
        _NoopAudioPlayer(),
        speechPlayer: speech,
      );

      final autoplay = playback.playMediaItems(
        content.mediaItems,
        content.tracks,
        speechClips: content.speechClips,
      );
      await speech.started.future;

      expect(content.mediaItems, const [ReviewerSpeechMediaItem(0)]);
      expect(speech.played, const [
        ReviewerSpeechClip(text: 'hello', locale: 'en_US', speed: 0.8),
      ]);
      await playback.stop();
      await autoplay;
      await playback.dispose();
    },
  );
}

final class _FakeFlutterTts extends FlutterTts {
  final calls = <String>[];
  List<Map<String, String>> voices = const [];
  String? defaultEngine;
  Completer<void>? languageSetupStarted;
  Completer<void>? languageSetupGate;

  @override
  Future<dynamic> get getVoices async {
    calls.add('voices');
    return voices;
  }

  @override
  Future<dynamic> get getDefaultEngine async {
    calls.add('default-engine');
    return defaultEngine;
  }

  @override
  Future<dynamic> setVoice(Map<String, String> voice) async {
    calls.add(
      'voice:${voice['name']}:${voice['locale']}:${voice['identifier'] ?? ''}',
    );
    return 1;
  }

  @override
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion) async {
    calls.add('await:$awaitCompletion');
    return 1;
  }

  @override
  Future<dynamic> setLanguage(String language) async {
    calls.add('language:$language');
    languageSetupStarted?.complete();
    await languageSetupGate?.future;
    return 1;
  }

  @override
  Future<dynamic> setSpeechRate(double rate) async {
    calls.add('rate:$rate');
    return 1;
  }

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    calls.add('speak:$text');
    return 1;
  }

  @override
  Future<dynamic> stop() async {
    calls.add('stop');
    return 1;
  }
}

final class _NoopAudioPlayer implements ReviewerAudioPlayer {
  @override
  Future<void> play(Uint8List bytes, String mimeType) async {}

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

final class _BlockingSpeechPlayer implements ReviewerSpeechPlayer {
  final started = Completer<void>();
  final cancelled = Completer<void>();
  final played = <ReviewerSpeechClip>[];
  Object? failure;
  int stopCount = 0;

  @override
  Future<void> play(ReviewerSpeechClip clip) async {
    played.add(clip);
    if (!started.isCompleted) started.complete();
    final error = failure;
    if (error != null) throw error;
    await cancelled.future;
  }

  @override
  Future<void> stop() async {
    stopCount++;
    if (!cancelled.isCompleted) cancelled.complete();
  }

  @override
  Future<void> dispose() async {}
}
