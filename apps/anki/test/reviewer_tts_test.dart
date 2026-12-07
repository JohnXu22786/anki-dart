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
    'unsupported requested voice enumeration fails instead of falling back',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final engine = _FakeFlutterTts();
      final player = FlutterTtsReviewerSpeechPlayer(engine: engine);

      await expectLater(
        player.play(
          const ReviewerSpeechClip(
            text: 'hello',
            locale: 'en_GB',
            requestedVoices: ['voice-one'],
          ),
        ),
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
      expect(playback.errorWasSpeech, isTrue);
      await playback.dispose();
    },
  );
}

final class _FakeFlutterTts extends FlutterTts {
  final calls = <String>[];

  @override
  Future<dynamic> awaitSpeakCompletion(bool awaitCompletion) async {
    calls.add('await:$awaitCompletion');
    return 1;
  }

  @override
  Future<dynamic> setLanguage(String language) async {
    calls.add('language:$language');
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
