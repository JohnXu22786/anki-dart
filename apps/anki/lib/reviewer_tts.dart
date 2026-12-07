/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'reviewer_tts_linux_stub.dart'
    if (dart.library.io) 'reviewer_tts_linux_io.dart'
    as linux_tts;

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

/// Builds an espeak-ng command that writes a WAV stream to stdout.
List<String> reviewerEspeakArguments({
  required String locale,
  required double speed,
}) {
  if (!speed.isFinite || speed <= 0) {
    throw UnsupportedError('The configured speech rate must be positive.');
  }
  final boundedSpeed = speed.clamp(80 / 175, 450 / 175);
  final wordsPerMinute = (175 * boundedSpeed).round();
  final voice = locale.replaceAll('_', '-');
  return ['-v', voice, '-s', '$wordsPerMinute', '--stdout', '--stdin'];
}

/// The minimum process boundary needed by the Linux speech adapter.
abstract interface class ReviewerLinuxProcess {
  Future<Uint8List> get stdout;
  Future<int> get exitCode;
  ReviewerLinuxInput get stdin;
  bool kill();
}

abstract interface class ReviewerLinuxInput {
  void add(List<int> bytes);
  Future<void> close();
}

abstract interface class ReviewerLinuxProcessRunner {
  Future<ReviewerLinuxProcess> start(List<String> arguments);
  Future<ReviewerLinuxProcessResult> run(List<String> arguments);
}

final class ReviewerLinuxProcessResult {
  const ReviewerLinuxProcessResult(this.stdout, this.exitCode);
  final Uint8List stdout;
  final int exitCode;
}

abstract interface class ReviewerSpeechAudioOutput {
  Future<void> play(Uint8List wavBytes);
  Future<void> stop();
  Future<void> dispose();
}

ReviewerSpeechPlayer createLinuxReviewerSpeechPlayer({
  ReviewerLinuxProcessRunner? processRunner,
  ReviewerSpeechAudioOutput? audioOutput,
}) => linux_tts.createLinuxReviewerSpeechPlayer(
  processRunner: processRunner,
  audioOutput: audioOutput,
);

ReviewerSpeechPlayer createDefaultReviewerSpeechPlayer({
  required bool isWeb,
  required TargetPlatform platform,
  ReviewerLinuxProcessRunner? processRunner,
  ReviewerSpeechAudioOutput? audioOutput,
}) => !isWeb && platform == TargetPlatform.linux
    ? createLinuxReviewerSpeechPlayer(
        processRunner: processRunner,
        audioOutput: audioOutput,
      )
    : FlutterTtsReviewerSpeechPlayer();

/// Uses the operating system speech engine through flutter_tts.
///
/// flutter_tts has real speech implementations on Android, iOS, macOS, Web,
/// and Windows. Linux has no implementation in that package and receives an
/// explicit error.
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
  int _playbackGeneration = 0;

  @override
  Future<void> play(ReviewerSpeechClip clip) async {
    if (_disposed) throw StateError('Speech player is disposed.');
    final playbackGeneration = _playbackGeneration;
    if (!reviewerSpeechEngineAvailable(
      isWeb: kIsWeb,
      platform: defaultTargetPlatform,
    )) {
      throw UnsupportedError('Reviewer speech is unavailable on Linux.');
    }
    if (!clip.speed.isFinite) {
      throw UnsupportedError('The configured speech rate is not finite.');
    }
    await _engine.awaitSpeakCompletion(true);
    if (playbackGeneration != _playbackGeneration) return;
    final locale = clip.locale.isEmpty ? _defaultLocale() : clip.locale;
    if (locale.isEmpty || locale == 'und') {
      throw UnsupportedError('The platform speech language is unavailable.');
    }
    if (locale.isNotEmpty) {
      final language = locale.replaceAll('_', '-');
      if (kIsWeb) {
        final available = await _engine.isLanguageAvailable(language);
        if (playbackGeneration != _playbackGeneration) return;
        if (available != true && available != 1) {
          throw UnsupportedError(
            'The browser speech engine does not support $language.',
          );
        }
        if (playbackGeneration != _playbackGeneration) return;
      }
      final languageResult = await _engine.setLanguage(language);
      if (playbackGeneration != _playbackGeneration) return;
      if (languageResult is int && languageResult != 1) {
        throw UnsupportedError(
          'The platform speech engine does not support $language.',
        );
      }
    }
    final requestedVoice = clip.requestedVoices.isEmpty
        ? null
        : await _findRequestedVoice(clip.requestedVoices, locale);
    if (playbackGeneration != _playbackGeneration) return;
    if (requestedVoice != null) {
      final voiceResult = await _engine.setVoice(requestedVoice);
      if (playbackGeneration != _playbackGeneration) return;
      if (voiceResult is int && voiceResult != 1) {
        throw StateError('The platform speech engine rejected the voice.');
      }
    }
    final rateResult = await _engine.setSpeechRate(clip.speed);
    if (playbackGeneration != _playbackGeneration) return;
    if (rateResult is int && rateResult != 1) {
      throw StateError('The platform speech engine rejected the speech rate.');
    }
    final result = await _engine.speak(clip.text);
    if (playbackGeneration != _playbackGeneration) return;
    if (result is int && result != 1) {
      throw StateError('The platform speech engine rejected playback.');
    }
  }

  /// Resolves the first configured voice that the platform advertises for the
  /// requested locale. Anki's order is preference order; engine order only
  /// breaks duplicate-name ties. If none match, the source behavior falls
  /// back to the first voice for the locale (already selected by setLanguage).
  Future<Map<String, String>?> _findRequestedVoice(
    List<String> requestedVoices,
    String locale,
  ) async {
    final rawVoices = await _engine.getVoices;
    if (rawVoices is! List) {
      throw UnsupportedError(
        'The platform speech engine cannot enumerate voices.',
      );
    }
    final androidEngine =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? await _engine.getDefaultEngine as String?
        : null;
    final voices = <Map<String, String>>[];
    for (final rawVoice in rawVoices) {
      if (rawVoice is! Map) continue;
      final voice = <String, String>{};
      for (final entry in rawVoice.entries) {
        if (entry.key is String && entry.value is String) {
          voice[entry.key as String] = entry.value as String;
        }
      }
      voices.add(voice);
    }

    final targetLocale = _normalizeSpeechLocale(locale);
    for (final requestedVoice in requestedVoices) {
      for (final voice in voices) {
        final voiceLocale = voice['locale'];
        final name = voice['name'];
        if (voiceLocale != null &&
            _normalizeSpeechLocale(voiceLocale) == targetLocale &&
            _matchesSourceVoiceName(
              requestedVoice,
              voiceName: name,
              platform: kIsWeb ? null : defaultTargetPlatform,
              androidEngine: androidEngine,
            )) {
          return voice;
        }
      }
    }
    return null;
  }

  String _normalizeSpeechLocale(String locale) =>
      locale.replaceAll('_', '-').toLowerCase();

  bool _matchesSourceVoiceName(
    String requestedVoice, {
    required String? voiceName,
    required TargetPlatform? platform,
    required String? androidEngine,
  }) {
    if (voiceName == null) return false;
    final sourceName = switch (platform) {
      TargetPlatform.android =>
        androidEngine == null ? null : '$androidEngine-$voiceName',
      TargetPlatform.macOS => 'Apple_${voiceName.replaceAll(' ', '_')}',
      TargetPlatform.windows => _windowsSourceVoiceName(voiceName),
      _ => voiceName,
    };
    return requestedVoice == sourceName;
  }

  String _windowsSourceVoiceName(String voiceName) {
    final match = RegExp(r'^Microsoft (.+) Desktop$').firstMatch(voiceName);
    if (match != null) {
      return 'Microsoft_${match.group(1)!.replaceAll(' ', '_')}';
    }
    return voiceName.replaceAll(' ', '_');
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    _playbackGeneration++;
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
