/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// A source-parsed Reviewer speech request.
///
/// AnkiDroid's TtsParser supplies the `voice` attribute as its locale and uses
/// a speed of 1.0 for markup playback. No named host voice is inferred here.
final class ReviewerSpeechClip {
  const ReviewerSpeechClip({
    required this.text,
    required this.locale,
    this.speed = 1.0,
    this.requestedVoices = const [],
  });

  final String text;
  final String locale;
  final double speed;
  final List<String> requestedVoices;

  /// The upstream attribute is called `voice`, though it contains a locale.
  String get voice => locale;

  @override
  bool operator ==(Object other) =>
      other is ReviewerSpeechClip &&
      other.text == text &&
      other.locale == locale &&
      other.speed == speed &&
      listEquals(other.requestedVoices, requestedVoices);

  @override
  int get hashCode =>
      Object.hash(text, locale, speed, Object.hashAll(requestedVoices));
}

abstract interface class ReviewerSpeechPlayer {
  Future<void> play(ReviewerSpeechClip clip);
  Future<void> stop();
  Future<void> dispose();
}

bool reviewerSpeechEngineAvailable({
  required bool isWeb,
  required TargetPlatform platform,
}) => isWeb || platform != TargetPlatform.linux;

/// Uses the operating system speech engine through flutter_tts.
///
/// flutter_tts declares Android, iOS, macOS, Web, and Windows support. Linux
/// has no registered plugin in that package and receives an explicit error.
final class FlutterTtsReviewerSpeechPlayer implements ReviewerSpeechPlayer {
  FlutterTtsReviewerSpeechPlayer({
    FlutterTts? engine,
    String Function()? defaultLocale,
  }) : _engine = engine ?? FlutterTts(),
       _defaultLocale =
           defaultLocale ??
           (() => PlatformDispatcher.instance.locale.toLanguageTag());

  final FlutterTts _engine;
  final String Function() _defaultLocale;
  bool _disposed = false;

  @override
  Future<void> play(ReviewerSpeechClip clip) async {
    if (_disposed) throw StateError('Speech player is disposed.');
    if (!reviewerSpeechEngineAvailable(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
    )) {
      throw UnsupportedError('Reviewer speech is unavailable on Linux.');
    }
    if (clip.requestedVoices.isNotEmpty) {
      throw UnsupportedError(
        'Configured Anki voice lists are not available through this adapter.',
      );
    }
    if (!clip.speed.isFinite) {
      throw UnsupportedError('The configured speech rate is not finite.');
    }
    await _engine.awaitSpeakCompletion(true);
    final locale = clip.locale.isEmpty ? _defaultLocale() : clip.locale;
    if (locale.isEmpty || locale == 'und') {
      throw UnsupportedError('The platform speech language is unavailable.');
    }
    if (locale.isNotEmpty) {
      final language = locale.replaceAll('_', '-');
      if (kIsWeb) {
        final available = await _engine.isLanguageAvailable(language);
        if (available != true && available != 1) {
          throw UnsupportedError(
            'The browser speech engine does not support $language.',
          );
        }
      }
      final languageResult = await _engine.setLanguage(language);
      if (languageResult is int && languageResult != 1) {
        throw UnsupportedError(
          'The platform speech engine does not support $language.',
        );
      }
    }
    final rateResult = await _engine.setSpeechRate(clip.speed);
    if (rateResult is int && rateResult != 1) {
      throw StateError('The platform speech engine rejected the speech rate.');
    }
    final result = await _engine.speak(clip.text);
    if (result is int && result != 1) {
      throw StateError('The platform speech engine rejected playback.');
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    if (!reviewerSpeechEngineAvailable(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
    )) {
      return;
    }
    await _engine.stop();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
  }
}
