/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';
import 'dart:async';

import 'package:anki_app/reviewer_card_audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'resolves local sound refs in order and leaves remote media untouched',
    () async {
      final content = await prepareReviewerCardAudio(
        '<p>before [sound:first.mp3] middle <audio src="second.ogg"></audio> '
        '<audio src="https://example.test/remote.mp3"></audio> after</p>',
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

  test('missing and unavailable media keep the original card HTML', () async {
    final missing = await prepareReviewerCardAudio(
      '<p>[sound:missing.mp3]</p>',
      side: ReviewerAudioSide.answer,
      readMedia: (_) async => null,
    );
    final unavailable = await prepareReviewerCardAudio(
      '<p>[sound:broken.mp3]</p>',
      side: ReviewerAudioSide.answer,
      readMedia: (_) async => Stream<List<int>>.error(StateError('closed')),
    );

    expect(missing.html, '<p>[sound:missing.mp3]</p>');
    expect(unavailable.html, '<p>[sound:broken.mp3]</p>');
    expect(missing.tracks, isEmpty);
    expect(unavailable.tracks, isEmpty);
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
  Future<void> dispose() async {}
}
