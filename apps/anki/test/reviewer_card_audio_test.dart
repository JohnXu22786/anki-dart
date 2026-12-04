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
        ReviewerVideoMediaItem('card:q:1'),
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
