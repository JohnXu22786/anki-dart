/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';

import 'package:anki_app/reviewer_voice_recording.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_dart/anki_dart.dart' show ViewerCommand;
import 'package:flutter_test/flutter_test.dart';
import 'package:record/record.dart' show AudioEncoder;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Reviewer temporary voice recording', () {
    late _FakeMedia media;
    late ReviewerVoiceRecording voice;
    late Directory temp;

    setUp(() async {
      media = _FakeMedia();
      temp = await Directory.systemTemp.createTemp('anki-voice-test');
      voice = ReviewerVoiceRecording(
        media: media,
        recordingTarget: (generation) async =>
            '${temp.path}/voice-$generation.m4a',
      );
    });

    tearDown(() async {
      await voice.close();
      await temp.delete(recursive: true);
    });

    test('REPLAY_VOICE routes only to temporary voice playback', () {
      expect(
        reviewerVoiceCommandOperation(ViewerCommand.REPLAY_VOICE),
        ReviewerVoiceCommandOperation.replay,
      );
      expect(reviewerVoiceCommandOperation(ViewerCommand.PLAY_MEDIA), isNull);
    });

    test('web records WAV broadly while native targets use AAC', () {
      expect(reviewerVoiceEncoder(isWeb: true), AudioEncoder.wav);
      expect(reviewerVoiceEncoder(isWeb: false), AudioEncoder.aacLc);
    });

    test(
      'each Reviewer recording session gets a unique temporary namespace',
      () {
        expect(newReviewerVoiceSessionId(), isNot(newReviewerVoiceSessionId()));
      },
    );

    test('record and playback stop tooltips are localized strings', () {
      final strings = AppLocalizationsEn();
      expect(strings.reviewerStopVoiceRecording, isNotEmpty);
      expect(strings.reviewerStopVoicePlayback, isNotEmpty);
      expect(strings.reviewerVoiceSaveFailed, isNotEmpty);
    });

    test(
      'a finished session requires cleanup even if its old card remains',
      () {
        final card = Object();
        expect(
          reviewerVoiceSessionRequiresReset(
            finished: true,
            previousCard: card,
            currentCard: card,
            previousSessionHadNoCard: false,
          ),
          isTrue,
        );
        expect(
          reviewerVoiceSessionRequiresReset(
            finished: false,
            previousCard: null,
            currentCard: card,
            previousSessionHadNoCard: true,
          ),
          isTrue,
        );
      },
    );

    test(
      'permission prompt inactivity does not cancel the pending recording',
      () async {
        media.permissionGate = Completer<bool>();
        final starting = voice.toggleRecording();
        await Future<void>.delayed(Duration.zero);

        expect(voice.isRequestingMicrophonePermission, isTrue);
        expect(
          shouldResetReviewerVoiceForLifecycle(
            isResumed: false,
            isInactive: true,
            microphonePermissionPending: voice.isRequestingMicrophonePermission,
          ),
          isFalse,
        );
        expect(
          shouldResetReviewerVoiceForLifecycle(
            isResumed: false,
            isInactive: false,
            microphonePermissionPending: voice.isRequestingMicrophonePermission,
          ),
          isTrue,
        );

        media.permissionGate!.complete(true);
        expect(await starting, ReviewerVoiceStartResult.started);
        expect(voice.isRequestingMicrophonePermission, isFalse);
      },
    );

    test(
      'a pending reset blocks a new card recording until cleanup ends',
      () async {
        await voice.toggleRecording();
        media.stopPlaybackGate = Completer<void>();
        final resetting = voice.reset();
        expect(voice.state, ReviewerVoiceState.resetting);
        expect(await voice.toggleRecording(), ReviewerVoiceStartResult.ignored);
        expect(media.startCount, 1);
        media.stopPlaybackGate!.complete();
        await resetting;
        expect(voice.state, ReviewerVoiceState.idle);
      },
    );

    test('starts, saves, and replays only the temporary recording', () async {
      expect(await voice.toggleRecording(), ReviewerVoiceStartResult.started);
      expect(voice.state, ReviewerVoiceState.recording);
      expect(await voice.save(), ReviewerVoiceSaveResult.saved);
      expect(voice.state, ReviewerVoiceState.saved);
      await voice.togglePlayback();
      expect(voice.state, ReviewerVoiceState.playing);
      expect(media.playedPath, media.lastPath);
      expect(media.playedPath, isNotNull);
    });

    test('permission denial leaves the session idle and usable', () async {
      media.permission = false;
      expect(
        await voice.toggleRecording(),
        ReviewerVoiceStartResult.permissionDenied,
      );
      expect(voice.state, ReviewerVoiceState.idle);
      media.permission = true;
      expect(await voice.toggleRecording(), ReviewerVoiceStartResult.started);
    });

    test('saving without an active recording is inert', () async {
      expect(await voice.save(), ReviewerVoiceSaveResult.noRecording);
      expect(media.stopCount, 0);
      expect(voice.state, ReviewerVoiceState.idle);
    });

    test(
      'missing save output is reported as a failed active recording save',
      () async {
        expect(await voice.toggleRecording(), ReviewerVoiceStartResult.started);
        media.stopReturnsNull = true;
        expect(await voice.save(), ReviewerVoiceSaveResult.failed);
        expect(voice.state, ReviewerVoiceState.idle);
      },
    );

    test(
      'overlapping save and record requests cannot stop one capture twice',
      () async {
        await voice.toggleRecording();
        media.stopGate = Completer<void>();
        final saving = voice.save();
        expect(voice.state, ReviewerVoiceState.saving);
        expect(await voice.save(), ReviewerVoiceSaveResult.ignored);
        expect(await voice.toggleRecording(), ReviewerVoiceStartResult.ignored);
        expect(media.stopCount, 1);
        media.stopGate!.complete();
        expect(await saving, ReviewerVoiceSaveResult.saved);
        expect(voice.state, ReviewerVoiceState.saved);
      },
    );

    test(
      'save finishing after reset removes the stale returned recording',
      () async {
        await voice.close();
        media = _FakeMedia();
        final existsGate = Completer<bool>();
        final existsStarted = Completer<void>();
        voice = ReviewerVoiceRecording(
          media: media,
          recordingTarget: (generation) async =>
              '${temp.path}/voice-$generation.m4a',
          recordingExists: (path) {
            existsStarted.complete();
            return existsGate.future;
          },
        );
        await voice.toggleRecording();
        final path = media.lastPath!;

        final saving = voice.save();
        await existsStarted.future;
        final resetting = voice.reset();
        existsGate.complete(true);

        expect(await saving, ReviewerVoiceSaveResult.ignored);
        await resetting;
        expect(voice.state, ReviewerVoiceState.idle);
        expect(File(path).existsSync(), isFalse);
      },
    );

    test(
      'starting a replacement capture removes the prior saved temp file',
      () async {
        await voice.toggleRecording();
        final previousPath = media.lastPath!;
        await voice.save();
        await voice.toggleRecording();
        expect(File(previousPath).existsSync(), isFalse);
        expect(voice.state, ReviewerVoiceState.recording);
      },
    );

    test(
      'partial recording files are removed when start or save fails',
      () async {
        media.startError = true;
        await expectLater(voice.toggleRecording(), throwsStateError);
        expect(File(media.lastPath!).existsSync(), isFalse);
        expect(voice.state, ReviewerVoiceState.idle);

        media.startError = false;
        expect(await voice.toggleRecording(), ReviewerVoiceStartResult.started);
        final path = media.lastPath!;
        media.stopError = true;
        await expectLater(voice.save(), throwsStateError);
        expect(File(path).existsSync(), isFalse);
        expect(voice.state, ReviewerVoiceState.idle);
      },
    );

    test('a late save failure cannot stop a new card recording', () async {
      await voice.toggleRecording();
      media.stopGate = Completer<void>();
      media.stopError = true;
      final saving = voice.save();
      await Future<void>.delayed(Duration.zero);
      final resetting = voice.reset();
      expect(voice.state, ReviewerVoiceState.resetting);
      expect(await voice.toggleRecording(), ReviewerVoiceStartResult.ignored);
      media.stopGate!.complete();
      expect(await saving, ReviewerVoiceSaveResult.ignored);
      await resetting;
      expect(await voice.toggleRecording(), ReviewerVoiceStartResult.started);
      final newPath = media.lastPath!;
      media.stopError = false;
      expect(voice.state, ReviewerVoiceState.recording);
      expect(media.recording, isTrue);
      expect(File(newPath).existsSync(), isTrue);
    });

    test('permission denial resolved after reset is ignored', () async {
      media.permissionGate = Completer<bool>();
      final starting = voice.toggleRecording();
      await Future<void>.delayed(Duration.zero);
      await voice.reset();
      media.permissionGate!.complete(false);
      expect(await starting, ReviewerVoiceStartResult.ignored);
      expect(voice.state, ReviewerVoiceState.idle);
    });

    test('reset stops devices and deletes the card temporary file', () async {
      await voice.toggleRecording();
      final path = media.lastPath!;
      await voice.save();
      await voice.togglePlayback();
      await voice.reset();
      expect(voice.state, ReviewerVoiceState.idle);
      expect(File(path).existsSync(), isFalse);
      expect(media.stopPlaybackCount, greaterThan(0));
    });

    test(
      'late recorder startup after reset is stopped and discarded',
      () async {
        media.startGate = Completer<void>();
        final starting = voice.toggleRecording();
        await Future<void>.delayed(Duration.zero);
        await voice.reset();
        media.startGate!.complete();
        expect(await starting, ReviewerVoiceStartResult.ignored);
        expect(voice.state, ReviewerVoiceState.idle);
        expect(File(media.lastPath!).existsSync(), isFalse);
      },
    );

    test(
      'route close waits for a pending start before disposing the recorder',
      () async {
        media.startGate = Completer<void>();
        final starting = voice.toggleRecording();
        await Future<void>.delayed(Duration.zero);
        final closing = voice.close();
        media.startGate!.complete();
        expect(await starting, ReviewerVoiceStartResult.ignored);
        await closing;
        expect(File(media.lastPath!).existsSync(), isFalse);
        expect(media.disposed, isTrue);
      },
    );

    test('close removes a saved recording and disposes the adapter', () async {
      await voice.toggleRecording();
      final path = media.lastPath!;
      await voice.save();
      await voice.close();
      expect(File(path).existsSync(), isFalse);
      expect(media.disposed, isTrue);
    });

    test(
      'late playback completion after reset cannot restore stale state',
      () async {
        await voice.toggleRecording();
        final path = media.lastPath!;
        await voice.save();
        media.playGate = Completer<void>();
        final playing = voice.togglePlayback();
        await Future<void>.delayed(Duration.zero);
        await voice.reset();
        media.playGate!.complete();
        await playing;
        expect(voice.state, ReviewerVoiceState.idle);
        expect(File(path).existsSync(), isFalse);
        expect(media.stopPlaybackCount, greaterThan(0));
      },
    );

    test(
      'late playback failure after reset is ignored as stale work',
      () async {
        await voice.toggleRecording();
        await voice.save();
        media.playGate = Completer<void>();
        media.playError = true;
        final playing = voice.togglePlayback();
        await Future<void>.delayed(Duration.zero);
        await voice.reset();
        media.playGate!.complete();
        await expectLater(playing, completes);
        expect(voice.state, ReviewerVoiceState.idle);
      },
    );

    test(
      'playback completion notifies controls to return to replay state',
      () async {
        await voice.toggleRecording();
        await voice.save();
        await voice.togglePlayback();
        expect(voice.state, ReviewerVoiceState.playing);
        media.completePlayback();
        await Future<void>.delayed(Duration.zero);
        expect(voice.state, ReviewerVoiceState.saved);
      },
    );

    test(
      'duplicate start is rejected while permission/start is pending',
      () async {
        media.startGate = Completer<void>();
        final starting = voice.toggleRecording();
        await Future<void>.delayed(Duration.zero);
        expect(await voice.toggleRecording(), ReviewerVoiceStartResult.ignored);
        media.startGate!.complete();
        expect(await starting, ReviewerVoiceStartResult.started);
        expect(media.startCount, 1);
      },
    );
  });
}

final class _FakeMedia implements ReviewerVoiceMediaAdapter {
  bool permission = true;
  int stopCount = 0;
  int stopPlaybackCount = 0;
  int startCount = 0;
  String? lastPath;
  String? playedPath;
  bool recording = false;
  bool disposed = false;
  bool startError = false;
  bool stopError = false;
  bool playError = false;
  bool stopReturnsNull = false;
  Completer<bool>? permissionGate;
  Completer<void>? stopGate;
  Completer<void>? startGate;
  Completer<void>? playGate;
  Completer<void>? stopPlaybackGate;
  final StreamController<void> _completed = StreamController<void>.broadcast();

  @override
  Stream<void> get playbackCompleted => _completed.stream;
  @override
  Future<bool> hasMicrophonePermission() async =>
      await permissionGate?.future ?? permission;
  @override
  Future<void> start(String path) async {
    startCount++;
    lastPath = path;
    await File(path).writeAsBytes([1, 2, 3]);
    await startGate?.future;
    recording = true;
    if (startError) throw StateError('start failed');
  }

  @override
  Future<String?> stopRecording() async {
    stopCount++;
    final stoppedPath = lastPath;
    recording = false;
    await stopGate?.future;
    if (stopError) throw StateError('stop failed');
    if (stopReturnsNull) return null;
    return stoppedPath;
  }

  @override
  Future<void> play(String path) async {
    playedPath = path;
    await playGate?.future;
    if (playError) throw StateError('play failed');
  }

  @override
  Future<void> stopPlayback() async {
    stopPlaybackCount++;
    await stopPlaybackGate?.future;
  }

  @override
  Future<bool> isRecording() async => recording;
  @override
  Future<void> dispose() async {
    disposed = true;
    await _completed.close();
  }

  void completePlayback() => _completed.add(null);
}
