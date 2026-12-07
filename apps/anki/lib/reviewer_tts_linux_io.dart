/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart' as audio;
import 'package:flutter/foundation.dart';

import 'reviewer_tts.dart';

ReviewerSpeechPlayer createLinuxReviewerSpeechPlayer({
  ReviewerLinuxProcessRunner? processRunner,
  ReviewerSpeechAudioOutput? audioOutput,
}) => LinuxReviewerSpeechPlayer(
  processRunner: processRunner ?? IoReviewerLinuxProcessRunner(),
  audioOutput: audioOutput ?? AudioplayersReviewerSpeechOutput(),
);

final class LinuxReviewerSpeechPlayer implements ReviewerSpeechPlayer {
  LinuxReviewerSpeechPlayer({
    required this._processRunner,
    required this._audioOutput,
    String Function()? defaultLocale,
  }) : _defaultLocale =
           defaultLocale ??
           (() => PlatformDispatcher.instance.locale.toLanguageTag());

  final ReviewerLinuxProcessRunner _processRunner;
  final ReviewerSpeechAudioOutput _audioOutput;
  final String Function() _defaultLocale;
  ReviewerLinuxProcess? _process;
  bool _disposed = false;
  int _generation = 0;

  @override
  Future<void> play(ReviewerSpeechClip clip) async {
    if (_disposed) throw StateError('Speech player is disposed.');
    final generation = _generation;
    final locale = clip.locale.isEmpty ? _defaultLocale() : clip.locale;
    if (locale.isEmpty || locale == 'und') {
      throw UnsupportedError('The platform speech language is unavailable.');
    }
    final voice = await _selectVoice(locale, clip.requestedVoices);
    if (generation != _generation) return;
    final args = reviewerEspeakArguments(locale: voice, speed: clip.speed);
    final process = await _start(args);
    if (generation != _generation) {
      process.kill();
      return;
    }
    _process = process;
    process.stdin.add(utf8.encode(clip.text));
    await process.stdin.close();
    final bytes = await process.stdout;
    final exitCode = await process.exitCode;
    if (generation != _generation) return;
    if (exitCode != 0 || bytes.isEmpty) {
      throw StateError('espeak-ng could not synthesize Reviewer speech.');
    }
    await _audioOutput.play(bytes);
    if (identical(_process, process)) _process = null;
  }

  Future<String> _selectVoice(
    String locale,
    List<String> requestedVoices,
  ) async {
    final result = await _run(['--voices=${locale.replaceAll('_', '-')}']);
    if (result.exitCode != 0) {
      throw StateError('espeak-ng could not list voices for $locale.');
    }
    final rows = const LineSplitter().convert(utf8.decode(result.stdout));
    final voiceRows = <(String, String)>[];
    for (final row in rows.skip(1)) {
      final columns = row.trim().split(RegExp(r'\s+'));
      if (columns.length >= 5) voiceRows.add((columns[3], columns[4]));
    }
    if (voiceRows.isEmpty) {
      throw UnsupportedError('espeak-ng has no installed voice for $locale.');
    }
    // Like AnkiDroid, prefer an exact configured voice where available and
    // otherwise use the engine's locale default.
    for (final request in requestedVoices) {
      for (final row in voiceRows) {
        if (request == row.$1 || request == row.$2) return row.$2;
      }
    }
    return voiceRows.first.$2;
  }

  Future<ReviewerLinuxProcess> _start(List<String> args) async {
    try {
      return await _processRunner.start(args);
    } on ProcessException catch (error) {
      if (error.errorCode == 2) {
        throw UnsupportedError(
          'Install espeak-ng to use Reviewer speech on Linux (for example, '
          'sudo apt install espeak-ng).',
        );
      }
      rethrow;
    }
  }

  Future<ReviewerLinuxProcessResult> _run(List<String> args) async {
    try {
      return await _processRunner.run(args);
    } on ProcessException catch (error) {
      if (error.errorCode == 2) {
        throw UnsupportedError(
          'Install espeak-ng to use Reviewer speech on Linux (for example, '
          'sudo apt install espeak-ng).',
        );
      }
      rethrow;
    }
  }

  @override
  Future<void> stop() async {
    if (_disposed) return;
    _generation++;
    final process = _process;
    _process = null;
    process?.kill();
    await _audioOutput.stop();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
    await _audioOutput.dispose();
  }
}

final class IoReviewerLinuxProcessRunner implements ReviewerLinuxProcessRunner {
  @override
  Future<ReviewerLinuxProcess> start(List<String> arguments) async =>
      _IoReviewerLinuxProcess(await Process.start('espeak-ng', arguments));

  @override
  Future<ReviewerLinuxProcessResult> run(List<String> arguments) async {
    final result = await Process.run(
      'espeak-ng',
      arguments,
      stdoutEncoding: null,
    );
    return ReviewerLinuxProcessResult(
      Uint8List.fromList((result.stdout as List<int>)),
      result.exitCode,
    );
  }
}

final class _IoReviewerLinuxProcess implements ReviewerLinuxProcess {
  _IoReviewerLinuxProcess(this._process);
  final Process _process;
  @override
  Future<Uint8List> get stdout async => Uint8List.fromList(
    await _process.stdout.expand((chunk) => chunk).toList(),
  );
  @override
  Future<int> get exitCode => _process.exitCode;
  @override
  ReviewerLinuxInput get stdin => _IoReviewerLinuxInput(_process.stdin);
  @override
  bool kill() => _process.kill();
}

final class _IoReviewerLinuxInput implements ReviewerLinuxInput {
  _IoReviewerLinuxInput(this._sink);
  final IOSink _sink;
  @override
  void add(List<int> bytes) => _sink.add(bytes);
  @override
  Future<void> close() => _sink.close();
}

final class AudioplayersReviewerSpeechOutput
    implements ReviewerSpeechAudioOutput {
  audio.AudioPlayer? _player;
  Completer<void>? _activeCompletion;
  final Set<audio.AudioPlayer> _players = {};
  final Map<audio.AudioPlayer, Future<void>> _disposingPlayers = {};
  bool _disposed = false;
  int _generation = 0;

  @override
  Future<void> play(Uint8List wavBytes) async {
    if (_disposed) return;
    final generation = _generation;
    final player = audio.AudioPlayer();
    _players.add(player);
    _player = player;
    final completed = Completer<void>();
    _activeCompletion = completed;
    final completion = player.onPlayerComplete.listen((_) {
      if (!completed.isCompleted) completed.complete();
    });
    final stopped = player.onPlayerStateChanged.listen((state) {
      if (state == audio.PlayerState.stopped && !completed.isCompleted) {
        completed.complete();
      }
    });
    final errors = player.eventStream.listen(
      (_) {},
      onError: (Object error, StackTrace stack) {
        if (!completed.isCompleted) completed.completeError(error, stack);
      },
    );
    try {
      await player.play(audio.BytesSource(wavBytes, mimeType: 'audio/wav'));
      if (generation == _generation) await completed.future;
    } finally {
      await completion.cancel();
      await stopped.cancel();
      await errors.cancel();
      if (identical(_activeCompletion, completed)) _activeCompletion = null;
      if (identical(_player, player)) _player = null;
      await _disposePlayer(player);
    }
  }

  @override
  Future<void> stop() async {
    _generation++;
    final player = _player;
    final completion = _activeCompletion;
    _player = null;
    if (player == null) return;
    try {
      await player.stop();
    } finally {
      if (completion != null && !completion.isCompleted) completion.complete();
      await _disposePlayer(player);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await stop();
  }

  Future<void> _disposePlayer(audio.AudioPlayer player) async {
    if (!_players.contains(player)) return;
    final existing = _disposingPlayers[player];
    if (existing != null) return existing;
    final future = () async {
      await player.dispose();
      _players.remove(player);
    }();
    _disposingPlayers[player] = future;
    try {
      await future;
    } finally {
      _disposingPlayers.remove(player);
    }
  }
}
