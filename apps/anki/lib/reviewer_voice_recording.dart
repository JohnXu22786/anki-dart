/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:anki_dart/anki_dart.dart' show ViewerCommand;

import 'reviewer_voice_file_store.dart';

enum ReviewerVoiceCommandOperation { record, save, replay }

ReviewerVoiceCommandOperation? reviewerVoiceCommandOperation(
  ViewerCommand command,
) => switch (command) {
  ViewerCommand.RECORD_VOICE => ReviewerVoiceCommandOperation.record,
  ViewerCommand.SAVE_VOICE => ReviewerVoiceCommandOperation.save,
  ViewerCommand.REPLAY_VOICE => ReviewerVoiceCommandOperation.replay,
  _ => null,
};

AudioEncoder reviewerVoiceEncoder({required bool isWeb}) =>
    isWeb ? AudioEncoder.wav : AudioEncoder.aacLc;

String newReviewerVoiceSessionId() => List.generate(
  4,
  (_) => Random.secure().nextInt(0x100000000).toRadixString(16).padLeft(8, '0'),
).join();

bool reviewerVoiceSessionRequiresReset({
  required bool finished,
  required Object? previousCard,
  required Object? currentCard,
  required bool previousSessionHadNoCard,
}) =>
    finished ||
    currentCard == null ||
    previousSessionHadNoCard ||
    (previousCard != null && !identical(previousCard, currentCard));

bool shouldResetReviewerVoiceForLifecycle({
  required bool isResumed,
  required bool isInactive,
  required bool microphonePermissionPending,
}) => !isResumed && !(isInactive && microphonePermissionPending);

abstract interface class ReviewerVoiceMediaAdapter {
  Future<bool> hasMicrophonePermission();
  Future<void> start(String path);
  Future<String?> stopRecording();
  Future<void> play(String path);
  Future<void> stopPlayback();
  Stream<void> get playbackCompleted;
  Future<bool> isRecording();
  Future<void> dispose();
}

final class PluginReviewerVoiceMediaAdapter
    implements ReviewerVoiceMediaAdapter {
  PluginReviewerVoiceMediaAdapter()
    : _recorder = AudioRecorder(),
      _player = AudioPlayer();

  final AudioRecorder _recorder;
  final AudioPlayer _player;
  @override
  Future<bool> hasMicrophonePermission() => _recorder.hasPermission();
  @override
  Future<void> start(String path) => _recorder.start(
    RecordConfig(encoder: reviewerVoiceEncoder(isWeb: kIsWeb)),
    path: path,
  );
  @override
  Future<String?> stopRecording() => _recorder.stop();
  @override
  Future<void> play(String path) => _player.play(
    path.startsWith('blob:') ? UrlSource(path) : DeviceFileSource(path),
  );
  @override
  Future<void> stopPlayback() => _player.stop();
  @override
  Stream<void> get playbackCompleted => _player.onPlayerComplete;
  @override
  Future<bool> isRecording() => _recorder.isRecording();
  @override
  Future<void> dispose() async {
    await _recorder.dispose();
    await _player.dispose();
  }
}

enum ReviewerVoiceState { idle, resetting, recording, saving, saved, playing }

enum ReviewerVoiceStartResult { started, permissionDenied, ignored }

enum ReviewerVoiceSaveResult { saved, noRecording, failed, ignored }

/// Owns one temporary recording for the currently displayed Reviewer card.
/// Recording and playback are deliberately separate from note media and TTS.
final class ReviewerVoiceRecording {
  ReviewerVoiceRecording({
    ReviewerVoiceMediaAdapter? media,
    Future<String> Function(int generation)? recordingTarget,
    Future<bool> Function(String path)? recordingExists,
  }) : _activeMedia = media {
    _recordingTarget =
        recordingTarget ??
        (generation) =>
            reviewerVoiceRecordingTarget(generation, sessionId: _sessionId);
    _recordingExists = recordingExists ?? reviewerVoiceRecordingExists;
    if (media != null) _initialize(media);
  }

  void _initialize(ReviewerVoiceMediaAdapter media) {
    _completionSubscription = media.playbackCompleted.listen((_) {
      if (!_closed && state == ReviewerVoiceState.playing) {
        state = ReviewerVoiceState.saved;
      }
    });
  }

  // Opening a card should not initialize recorder or player plugins.
  ReviewerVoiceMediaAdapter? _activeMedia;
  ReviewerVoiceMediaAdapter get _media {
    final existing = _activeMedia;
    if (existing != null) return existing;
    final media = PluginReviewerVoiceMediaAdapter();
    _initialize(media);
    return _activeMedia = media;
  }

  final String _sessionId = newReviewerVoiceSessionId();
  late final Future<String> Function(int generation) _recordingTarget;
  late final Future<bool> Function(String path) _recordingExists;
  StreamSubscription<void>? _completionSubscription;
  final ValueNotifier<ReviewerVoiceState> stateListenable = ValueNotifier(
    ReviewerVoiceState.idle,
  );
  ReviewerVoiceState get state => stateListenable.value;
  set state(ReviewerVoiceState value) => stateListenable.value = value;
  bool get isRequestingMicrophonePermission => _requestingMicrophonePermission;
  String? _path;
  int _generation = 0;
  bool _closed = false;
  bool _saving = false;
  bool _requestingMicrophonePermission = false;
  Completer<void>? _starting;
  Future<void>? _resetOperation;
  Completer<void>? _savingCompleter;

  Future<ReviewerVoiceStartResult> toggleRecording() async {
    if (_closed) return ReviewerVoiceStartResult.ignored;
    if (_starting != null || _resetOperation != null || _saving) {
      return ReviewerVoiceStartResult.ignored;
    }
    if (state == ReviewerVoiceState.recording) {
      return await save() == ReviewerVoiceSaveResult.saved
          ? ReviewerVoiceStartResult.started
          : ReviewerVoiceStartResult.ignored;
    }
    final requestGeneration = _generation;
    var operationGeneration = requestGeneration;
    final starting = Completer<void>();
    _starting = starting;
    String? attemptedPath;
    try {
      _requestingMicrophonePermission = true;
      late final bool hasPermission;
      try {
        hasPermission = await _media.hasMicrophonePermission();
      } finally {
        _requestingMicrophonePermission = false;
      }
      if (_closed || requestGeneration != _generation) {
        return ReviewerVoiceStartResult.ignored;
      }
      if (!hasPermission) return ReviewerVoiceStartResult.permissionDenied;
      if (_path != null) {
        final resetFuture = reset();
        final resetGeneration = _generation;
        operationGeneration = resetGeneration;
        await resetFuture;
        if (_closed || resetGeneration != _generation) {
          return ReviewerVoiceStartResult.ignored;
        }
      }
      if (_closed) return ReviewerVoiceStartResult.ignored;
      final generation = operationGeneration;
      final path = await _recordingTarget(generation);
      attemptedPath = path;
      if (_closed || generation != _generation) {
        await deleteReviewerVoiceRecording(path);
        return ReviewerVoiceStartResult.ignored;
      }
      await _media.start(path);
      if (_closed || generation != _generation) {
        final stoppedPath = await _media.stopRecording();
        if (stoppedPath != null && stoppedPath != path) {
          await deleteReviewerVoiceRecording(stoppedPath);
        }
        await deleteReviewerVoiceRecording(path);
        return ReviewerVoiceStartResult.ignored;
      }
      _path = path;
      state = ReviewerVoiceState.recording;
      return ReviewerVoiceStartResult.started;
    } catch (_) {
      await _stopAndDelete(attemptedPath);
      _path = null;
      if (_closed || operationGeneration != _generation) {
        return ReviewerVoiceStartResult.ignored;
      }
      state = ReviewerVoiceState.idle;
      rethrow;
    } finally {
      if (identical(_starting, starting)) _starting = null;
      starting.complete();
    }
  }

  Future<ReviewerVoiceSaveResult> save() async {
    if (_closed || _saving) return ReviewerVoiceSaveResult.ignored;
    if (state != ReviewerVoiceState.recording) {
      return ReviewerVoiceSaveResult.noRecording;
    }
    _saving = true;
    final savingCompleter = Completer<void>();
    _savingCompleter = savingCompleter;
    state = ReviewerVoiceState.saving;
    final generation = _generation;
    final recordingPath = _path;
    try {
      final result = await _media.stopRecording();
      if (_closed || generation != _generation) {
        if (result != null) await deleteReviewerVoiceRecording(result);
        return ReviewerVoiceSaveResult.ignored;
      }
      final resultExists = result != null && await _recordingExists(result);
      if (_closed || generation != _generation) {
        if (result != null) await deleteReviewerVoiceRecording(result);
        return ReviewerVoiceSaveResult.ignored;
      }
      if (result == null || !resultExists) {
        if (recordingPath != null) {
          await deleteReviewerVoiceRecording(recordingPath);
        }
        _path = null;
        state = ReviewerVoiceState.idle;
        return ReviewerVoiceSaveResult.failed;
      }
      _path = result;
      state = ReviewerVoiceState.saved;
      return ReviewerVoiceSaveResult.saved;
    } catch (_) {
      if (_closed || generation != _generation) {
        return ReviewerVoiceSaveResult.ignored;
      }
      if (!_closed && generation == _generation) {
        await _stopAndDelete(recordingPath);
        state = ReviewerVoiceState.idle;
        _path = null;
      }
      rethrow;
    } finally {
      _saving = false;
      if (identical(_savingCompleter, savingCompleter)) {
        _savingCompleter = null;
      }
      savingCompleter.complete();
    }
  }

  Future<void> togglePlayback() async {
    if (_closed ||
        _path == null ||
        state == ReviewerVoiceState.recording ||
        state == ReviewerVoiceState.saving ||
        state == ReviewerVoiceState.resetting) {
      return;
    }
    final generation = _generation;
    try {
      if (state == ReviewerVoiceState.playing) {
        await _media.stopPlayback();
        if (!_closed && generation == _generation) {
          state = ReviewerVoiceState.saved;
        }
      } else {
        await _media.play(_path!);
        if (_closed || generation != _generation) {
          await _media.stopPlayback();
          return;
        }
        state = ReviewerVoiceState.playing;
      }
    } catch (_) {
      if (_closed || generation != _generation) return;
      state = ReviewerVoiceState.saved;
      rethrow;
    }
  }

  /// Invalidates in-flight work before stopping devices and deleting media.
  Future<void> reset() {
    if (_closed) return Future<void>.value();
    if (_resetOperation case final reset?) return reset;
    _generation++;
    final resetGeneration = _generation;
    final path = _path;
    _path = null;
    final saving = _savingCompleter?.future;
    state = ReviewerVoiceState.resetting;
    late final Future<void> reset;
    reset =
        (() async {
          if (saving != null) await saving;
          await _stopAndDelete(path);
        })().whenComplete(() {
          if (!_closed && _generation == resetGeneration) {
            state = ReviewerVoiceState.idle;
          }
          if (identical(_resetOperation, reset)) _resetOperation = null;
        });
    _resetOperation = reset;
    return reset;
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _generation++;
    final path = _path;
    _path = null;
    state = ReviewerVoiceState.idle;
    await _resetOperation;
    await _savingCompleter?.future;
    await _stopAndDelete(path);
    await _starting?.future;
    await _completionSubscription?.cancel();
    await _activeMedia?.dispose();
    stateListenable.dispose();
  }

  Future<void> _stopAndDelete(String? path) async {
    if (_activeMedia == null) return;
    try {
      await _media.stopPlayback();
    } catch (_) {}
    try {
      if (await _media.isRecording()) {
        final stoppedPath = await _media.stopRecording();
        if (stoppedPath != null && stoppedPath != path) {
          await deleteReviewerVoiceRecording(stoppedPath);
        }
      }
    } catch (_) {}
    if (path != null) {
      try {
        await deleteReviewerVoiceRecording(path);
      } catch (_) {}
    }
  }
}
