/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/reviewer_card_audio.dart';
import 'package:anki_app/reviewer_video.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

void main() {
  group('Reviewer video HTML', () {
    test('keeps video element attributes and ordered source alternatives', () {
      final document = html_parser.parseFragment('''
        <video width="640" height="360" poster="cover.jpg" controls
          muted loop style="object-fit: contain">
          <source src="clip.webm" type="video/webm">
          <source src="https://cdn.example/clip.mp4" type="video/mp4">
        </video>
      ''');

      final video = reviewerVideoElement(document.querySelector('video')!);

      expect(video.width, 640);
      expect(video.height, 360);
      expect(video.objectFit, BoxFit.contain);
      expect(video.poster, 'cover.jpg');
      expect(video.controls, isTrue);
      expect(video.muted, isTrue);
      expect(video.loop, isTrue);
      expect(video.autoplay, isFalse);
      expect(video.sources, [
        const ReviewerVideoSource('clip.webm', 'video/webm'),
        const ReviewerVideoSource('https://cdn.example/clip.mp4', 'video/mp4'),
      ]);
    });

    test('keeps percentage dimensions from attributes and inline CSS', () {
      final attributes = reviewerVideoElement(
        html_parser
            .parseFragment('<video width="50%" height="25%"></video>')
            .querySelector('video')!,
      );
      final inlineStyle = reviewerVideoElement(
        html_parser
            .parseFragment('<video style="width: 40%; height: 30%"></video>')
            .querySelector('video')!,
      );

      expect(attributes.widthPercent, 0.5);
      expect(attributes.heightPercent, 0.25);
      expect(inlineStyle.widthPercent, 0.4);
      expect(inlineStyle.heightPercent, 0.3);
    });

    test('waits for the rendered player before starting AV autoplay', () async {
      final registry = ReviewerVideoPlaybackRegistry();
      final cancelled = Completer<void>();
      final started = Completer<void>();
      final ended = Completer<bool>();
      final play = registry.play('q:0', cancelled.future);

      await Future<void>.delayed(Duration.zero);
      expect(started.isCompleted, isFalse);
      registry.register('q:0', Object(), (cancel) {
        started.complete();
        return ended.future;
      });
      await started.future;
      ended.complete(true);

      expect(await play, isTrue);
      registry.dispose();
    });

    test(
      'failed playback IDs return false on replay until re-registered',
      () async {
        final registry = ReviewerVideoPlaybackRegistry();
        final token = Object();
        registry.fail('card:q:0', token);

        expect(
          await registry.play('card:q:0', Completer<void>().future),
          isFalse,
        );

        registry.register('card:q:0', token, (_) async => true);
        expect(
          await registry.play('card:q:0', Completer<void>().future),
          isTrue,
        );
        registry.dispose();
      },
    );

    test(
      'audio-only AV cancellation stops the player and ends the group',
      () async {
        final cancel = Completer<void>();
        final userStop = Completer<void>();
        final audioGate = Completer<void>();
        var stopped = false;
        final group = reviewerPlayAudioOnlyMedia(
          play: () => audioGate.future,
          stop: () async {
            stopped = true;
            audioGate.complete();
          },
          cancel: cancel.future,
          userStop: userStop.future,
        );

        cancel.complete();

        expect(await group, isFalse);
        expect(stopped, isTrue);
      },
    );

    testWidgets('user stop in audio-only fallback stops the AV sequence', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final oldPlatform = VideoPlayerPlatform.instance;
      final platform = _FakeVideoPlayerPlatform()..videoSize = Size.zero;
      final registry = ReviewerVideoPlaybackRegistry();
      final fallbackPlayer = _FakeReviewerVideoAudioPlayer()
        ..playGate = Completer<void>();
      final queuePlayer = _FakeReviewerVideoQueueAudioPlayer();
      VideoPlayerPlatform.instance = platform;
      final playback = ReviewerAudioPlayback(queuePlayer);
      try {
        await tester.pumpWidget(
          _localizedVideoApp(
            home: ReviewerVideoWidget(
              element: reviewerVideoElement(
                html_parser
                    .parseFragment(
                      '<video src="track.mp4" data-play="card:q:0">',
                    )
                    .querySelector('video')!,
              ),
              readMedia: (_) async => [1, 2, 3],
              registry: registry,
              audioPlayerFactory: () => fallbackPlayer,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        final run = playback.playMediaItems(
          const [ReviewerVideoMediaItem('card:q:0'), ReviewerAudioMediaItem(0)],
          [
            ReviewerAudioTrack('later.mp3', Uint8List.fromList([4])),
          ],
          playVideo: registry.play,
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        expect(fallbackPlayer.playCount, 1);
        expect(find.byTooltip('Stop audio'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byTooltip('Stop audio'))
              .getSemanticsData()
              .tooltip,
          'Stop audio',
        );

        await tester.tap(find.byTooltip('Stop audio'));
        await tester.pump();
        await tester.runAsync(() => run);
        await tester.pump();

        expect(fallbackPlayer.stopCount, 1);
        expect(queuePlayer.played, isEmpty);
        expect(find.byTooltip('Play audio'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byTooltip('Play audio'))
              .getSemanticsData()
              .tooltip,
          'Play audio',
        );
      } finally {
        await playback.dispose();
        await tester.pumpWidget(const SizedBox.shrink());
        registry.dispose();
        VideoPlayerPlatform.instance = oldPlatform;
        await platform.events.close();
        semantics.dispose();
      }
    });

    testWidgets('video control names follow playback and volume state', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final oldPlatform = VideoPlayerPlatform.instance;
      final platform = _FakeVideoPlayerPlatform();
      final registry = ReviewerVideoPlaybackRegistry();
      VideoPlayerPlatform.instance = platform;
      try {
        await tester.pumpWidget(
          _localizedVideoApp(
            home: ReviewerVideoWidget(
              element: reviewerVideoElement(
                html_parser
                    .parseFragment('<video src="clip.mp4" controls></video>')
                    .querySelector('video')!,
              ),
              readMedia: (_) async => [1, 2, 3],
              registry: registry,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Play video'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byTooltip('Play video'))
              .getSemanticsData()
              .tooltip,
          'Play video',
        );
        expect(find.byTooltip('Mute video'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byTooltip('Mute video'))
              .getSemanticsData()
              .tooltip,
          'Mute video',
        );

        await tester.tap(find.byTooltip('Play video'));
        await tester.pump();
        await tester.pump();
        expect(platform.playCount, 1);
        expect(find.byTooltip('Pause video'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byTooltip('Pause video'))
              .getSemanticsData()
              .tooltip,
          'Pause video',
        );

        final pauseCountBefore = platform.pauseCount;
        await tester.tap(find.byTooltip('Pause video'));
        await tester.pump();
        await tester.pump();
        expect(platform.pauseCount, greaterThan(pauseCountBefore));
        expect(find.byTooltip('Play video'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byTooltip('Play video'))
              .getSemanticsData()
              .tooltip,
          'Play video',
        );

        await tester.tap(find.byTooltip('Mute video'));
        await tester.pump();
        expect(find.byTooltip('Unmute video'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byTooltip('Unmute video'))
              .getSemanticsData()
              .tooltip,
          'Unmute video',
        );

        await tester.tap(find.byTooltip('Unmute video'));
        await tester.pump();
        expect(find.byTooltip('Mute video'), findsOneWidget);
        expect(
          tester
              .getSemantics(find.byTooltip('Mute video'))
              .getSemanticsData()
              .tooltip,
          'Mute video',
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        registry.dispose();
        VideoPlayerPlatform.instance = oldPlatform;
        await platform.events.close();
        semantics.dispose();
      }
    });

    testWidgets('old AV cancellation cannot pause a replay on the same video', (
      tester,
    ) async {
      final oldPlatform = VideoPlayerPlatform.instance;
      final platform = _FakeVideoPlayerPlatform();
      final registry = ReviewerVideoPlaybackRegistry();
      VideoPlayerPlatform.instance = platform;
      try {
        await tester.pumpWidget(
          _localizedVideoApp(
            home: ReviewerVideoWidget(
              element: reviewerVideoElement(
                html_parser
                    .parseFragment(
                      '<video src="track.mp4" data-play="card:q:0">',
                    )
                    .querySelector('video')!,
              ),
              readMedia: (_) async => [1, 2, 3],
              registry: registry,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final pauseCountBeforePlayback = platform.pauseCount;
        platform.pauseGate = Completer<void>();

        final firstCancel = Completer<void>();
        var firstResult = true;
        unawaited(
          registry
              .play('card:q:0', firstCancel.future)
              .then((result) => firstResult = result),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        expect(platform.playCount, 1);

        firstCancel.complete();
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        expect(platform.pauseCount, pauseCountBeforePlayback + 1);

        final secondCancel = Completer<void>();
        bool? secondResult;
        unawaited(
          registry
              .play('card:q:0', secondCancel.future)
              .then((result) => secondResult = result),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();

        expect(platform.playCount, 1);
        expect(platform.pauseCount, pauseCountBeforePlayback + 1);
        expect(firstResult, isFalse);
        expect(secondResult, isNull);

        platform.pauseGate!.complete();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        expect(platform.playCount, 2);
        expect(platform.pauseCount, pauseCountBeforePlayback + 1);
        expect(secondResult, isNull);

        secondCancel.complete();
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        expect(secondResult, isFalse);
        expect(platform.pauseCount, pauseCountBeforePlayback + 2);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        registry.dispose();
        VideoPlayerPlatform.instance = oldPlatform;
        await platform.events.close();
      }
    });

    testWidgets('cancelled replay waiting for the prior run never starts', (
      tester,
    ) async {
      final oldPlatform = VideoPlayerPlatform.instance;
      final platform = _FakeVideoPlayerPlatform();
      final registry = ReviewerVideoPlaybackRegistry();
      VideoPlayerPlatform.instance = platform;
      try {
        await tester.pumpWidget(
          _localizedVideoApp(
            home: ReviewerVideoWidget(
              element: reviewerVideoElement(
                html_parser
                    .parseFragment(
                      '<video src="track.mp4" data-play="card:q:0">',
                    )
                    .querySelector('video')!,
              ),
              readMedia: (_) async => [1, 2, 3],
              registry: registry,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final pauseCountBeforePlayback = platform.pauseCount;
        platform.pauseGate = Completer<void>();

        final firstCancel = Completer<void>();
        bool? firstResult;
        unawaited(
          registry
              .play('card:q:0', firstCancel.future)
              .then((result) => firstResult = result),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        expect(platform.playCount, 1);

        firstCancel.complete();
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        expect(platform.pauseCount, pauseCountBeforePlayback + 1);

        final replayCancel = Completer<void>();
        bool? replayResult;
        unawaited(
          registry
              .play('card:q:0', replayCancel.future)
              .then((result) => replayResult = result),
        );
        replayCancel.complete();
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        expect(platform.playCount, 1);
        expect(replayResult, isFalse);

        platform.pauseGate!.complete();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
        expect(firstResult, isFalse);
        expect(platform.playCount, 1);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        registry.dispose();
        VideoPlayerPlatform.instance = oldPlatform;
        await platform.events.close();
      }
    });

    test(
      'releases queued AV playback when the route is disposed first',
      () async {
        final registry = ReviewerVideoPlaybackRegistry();
        final play = registry.play('q:0', Completer<void>().future);
        registry.dispose();

        expect(await play, isFalse);
      },
    );

    testWidgets('renders video in card HTML and disposes its player', (
      tester,
    ) async {
      final oldPlatform = VideoPlayerPlatform.instance;
      final platform = _FakeVideoPlayerPlatform();
      var mediaReadCount = 0;
      VideoPlayerPlatform.instance = platform;
      final registry = ReviewerVideoPlaybackRegistry();
      try {
        await tester.pumpWidget(
          _localizedVideoApp(
            home: Scaffold(
              body: Html(
                data: '<p>Card text</p><video src="clip.mp4" controls></video>',
                extensions: [
                  ReviewerVideoHtmlExtension(
                    readMedia: (_) async {
                      mediaReadCount++;
                      return [0, 1, 2];
                    },
                    registry: registry,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Card text'), findsOneWidget);
        expect(find.byType(ReviewerVideoWidget), findsOneWidget);
        expect(mediaReadCount, 1);
        expect(
          platform.sourceUris.single,
          startsWith('data:video/mp4;base64,'),
        );
        expect(platform.events.hasListener, isTrue);
        expect(find.bySemanticsLabel('Video unavailable'), findsNothing);
        expect(find.byType(VideoPlayer), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.runAsync(() async {
          while (platform.disposeCount == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 1));
          }
        });
        expect(platform.disposeCount, 1);
      } finally {
        registry.dispose();
        VideoPlayerPlatform.instance = oldPlatform;
        await platform.events.close();
      }
    });

    testWidgets('resolves percentage dimensions against bounded layout', (
      tester,
    ) async {
      final oldPlatform = VideoPlayerPlatform.instance;
      final platform = _FakeVideoPlayerPlatform();
      final registry = ReviewerVideoPlaybackRegistry();
      VideoPlayerPlatform.instance = platform;
      try {
        await tester.pumpWidget(
          _localizedVideoApp(
            home: Center(
              child: SizedBox(
                width: 200,
                height: 160,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: ReviewerVideoWidget(
                    element: reviewerVideoElement(
                      html_parser
                          .parseFragment(
                            '<video src="clip.mp4" width="50%" height="25%">',
                          )
                          .querySelector('video')!,
                    ),
                    readMedia: (_) async => [1, 2, 3],
                    registry: registry,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final sizedVideo = find.byWidgetPredicate(
          (widget) =>
              widget is SizedBox && widget.width == 100 && widget.height == 40,
        );
        expect(sizedVideo, findsOneWidget);
        expect(tester.getSize(sizedVideo), const Size(100, 40));
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        registry.dispose();
        VideoPlayerPlatform.instance = oldPlatform;
        await platform.events.close();
      }
    });

    testWidgets('replaces the player when a reused HTML video changes source', (
      tester,
    ) async {
      final oldPlatform = VideoPlayerPlatform.instance;
      final platform = _FakeVideoPlayerPlatform();
      VideoPlayerPlatform.instance = platform;
      final registry = ReviewerVideoPlaybackRegistry();
      String card(String source) =>
          '<video src="$source" controls data-play="question:0"></video>';
      try {
        await tester.pumpWidget(
          _localizedVideoApp(
            home: Scaffold(
              body: Html(
                data: card('first.mp4'),
                extensions: [
                  ReviewerVideoHtmlExtension(
                    readMedia: (filename) async =>
                        filename == 'first.mp4' ? [1] : [2],
                    registry: registry,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(platform.sourceUris, [startsWith('data:video/mp4;base64,AQ==')]);

        await tester.pumpWidget(
          _localizedVideoApp(
            home: Scaffold(
              body: Html(
                data: card('second.mp4'),
                extensions: [
                  ReviewerVideoHtmlExtension(
                    readMedia: (filename) async =>
                        filename == 'first.mp4' ? [1] : [2],
                    registry: registry,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(platform.sourceUris, [
          startsWith('data:video/mp4;base64,AQ=='),
          startsWith('data:video/mp4;base64,Ag=='),
        ]);
        await tester.runAsync(() async {
          while (platform.disposeCount == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 1));
          }
        });
        expect(platform.disposeCount, 1);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          while (platform.disposeCount < 2) {
            await Future<void>.delayed(const Duration(milliseconds: 1));
          }
        });
        expect(platform.disposeCount, 2);
      } finally {
        registry.dispose();
        VideoPlayerPlatform.instance = oldPlatform;
        await platform.events.close();
      }
    });

    testWidgets('tries the next source after video initialization fails', (
      tester,
    ) async {
      final oldPlatform = VideoPlayerPlatform.instance;
      final platform = _FakeVideoPlayerPlatform()
        ..failingInitializationPlayerIds.add(0);
      final registry = ReviewerVideoPlaybackRegistry();
      VideoPlayerPlatform.instance = platform;
      try {
        await tester.pumpWidget(
          _localizedVideoApp(
            home: ReviewerVideoWidget(
              element: reviewerVideoElement(
                html_parser
                    .parseFragment('''
                      <video controls>
                        <source src="unsupported.webm" type="video/webm">
                        <source src="fallback.mp4" type="video/mp4">
                      </video>
                    ''')
                    .querySelector('video')!,
              ),
              readMedia: (filename) async =>
                  filename == 'unsupported.webm' ? [1] : [2],
              registry: registry,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          while (!platform.initializedPlayerIds.contains(1)) {
            if (platform.sourceUris.length > 1 && platform.disposeCount > 0) {
              throw StateError(
                'Fallback source did not initialize: ${platform.sourceUris}',
              );
            }
            await Future<void>.delayed(const Duration(milliseconds: 1));
          }
        });
        await tester.pumpAndSettle();

        expect(platform.sourceUris, [
          startsWith('data:video/webm;base64,AQ=='),
          startsWith('data:video/mp4;base64,Ag=='),
        ]);
        expect(platform.disposeCount, 1);
        expect(find.byType(VideoPlayer), findsOneWidget);
        expect(find.bySemanticsLabel('Video unavailable'), findsNothing);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        registry.dispose();
        VideoPlayerPlatform.instance = oldPlatform;
        await platform.events.close();
      }
    });

    testWidgets('audio-only fallback respects side media scheduling', (
      tester,
    ) async {
      final oldPlatform = VideoPlayerPlatform.instance;
      final platform = _FakeVideoPlayerPlatform()..videoSize = Size.zero;
      final registry = ReviewerVideoPlaybackRegistry();
      final audioPlayer = _FakeReviewerVideoAudioPlayer();
      VideoPlayerPlatform.instance = platform;
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: ReviewerVideoWidget(
              element: reviewerVideoElement(
                html_parser
                    .parseFragment(
                      '<video src="track.mp4" autoplay data-play="card:q:0">',
                    )
                    .querySelector('video')!,
              ),
              readMedia: (_) async => [1, 2, 3],
              registry: registry,
              audioPlayerFactory: () => audioPlayer,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();

        expect(audioPlayer.playCount, 0);
        expect(platform.disposeCount, 1);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.runAsync(() async {
          while (platform.disposeCount == 0) {
            await Future<void>.delayed(const Duration(milliseconds: 1));
          }
        });
        expect(platform.disposeCount, 1);
        expect(audioPlayer.disposeCount, 0);
      } finally {
        registry.dispose();
        VideoPlayerPlatform.instance = oldPlatform;
        await platform.events.close();
      }
    });

    testWidgets('missing video media renders a nonblocking failure state', (
      tester,
    ) async {
      final strings = await AppLocalizations.delegate.load(const Locale('en'));
      final registry = ReviewerVideoPlaybackRegistry();
      await tester.pumpWidget(
        _localizedVideoApp(
          home: ReviewerVideoWidget(
            element: reviewerVideoElement(
              html_parser
                  .parseFragment('<video src="missing.mp4" controls>')
                  .querySelector('video')!,
            ),
            readMedia: (_) async => null,
            registry: registry,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.bySemanticsLabel(strings.reviewerVideoUnavailable),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      registry.dispose();
    });

    test(
      'uses video source attributes without rewriting the card fragment',
      () {
        const source =
            '<p class="keep">text</p><video src="movie.mp4" controls></video>';
        final document = html_parser.parseFragment(source);
        final video = reviewerVideoElement(document.querySelector('video')!);

        expect(video.sources, [const ReviewerVideoSource('movie.mp4', null)]);
        expect(document.outerHtml, contains('<p class="keep">text</p>'));
        expect(
          document.outerHtml,
          contains('<video src="movie.mp4" controls="">'),
        );
      },
    );

    test(
      'resolves collection media locally and leaves remote URLs intact',
      () async {
        final reads = <String>[];
        Future<List<int>?> readMedia(String filename) async {
          reads.add(filename);
          return [0, 1, 2, 3];
        }

        final local = await resolveReviewerVideoUri(
          'small clip.mp4',
          readMedia,
        );
        final remote = await resolveReviewerVideoUri(
          'https://media.example/clip.mp4',
          readMedia,
        );
        final baseUri = Uri(
          scheme: 'https',
          host: 'cards.example',
          path: '/review/',
        );
        final rootRelative = await resolveReviewerVideoUri(
          '/media/clip.mp4',
          readMedia,
          baseUri: baseUri,
        );
        final protocolRelative = await resolveReviewerVideoUri(
          '//cdn.example/clip.mp4',
          readMedia,
          baseUri: baseUri,
        );
        final unsupportedRootRelative = await resolveReviewerVideoUri(
          '/media/clip.mp4',
          readMedia,
          baseUri: Uri.parse('file:///review/card.html'),
        );
        final unsupportedProtocolRelative = await resolveReviewerVideoUri(
          '//cdn.example/clip.mp4',
          readMedia,
          baseUri: Uri.parse('file:///review/card.html'),
        );
        final relativePoster = resolveReviewerRemoteUri(
          '/posters/cover.jpg',
          baseUri: baseUri,
        );
        final protocolRelativePoster = resolveReviewerRemoteUri(
          '//cdn.example/cover.jpg',
          baseUri: baseUri,
        );
        final unsupportedNativePoster = resolveReviewerRemoteUri(
          '/posters/cover.jpg',
          baseUri: Uri.parse('file:///review/card.html'),
        );

        expect(local, Uri.dataFromBytes([0, 1, 2, 3], mimeType: 'video/mp4'));
        expect(remote, Uri.parse('https://media.example/clip.mp4'));
        expect(rootRelative, Uri.parse('https://cards.example/media/clip.mp4'));
        expect(protocolRelative, Uri.parse('https://cdn.example/clip.mp4'));
        expect(unsupportedRootRelative, isNull);
        expect(unsupportedProtocolRelative, isNull);
        expect(
          relativePoster,
          Uri.parse('https://cards.example/posters/cover.jpg'),
        );
        expect(
          protocolRelativePoster,
          Uri.parse('https://cdn.example/cover.jpg'),
        );
        expect(unsupportedNativePoster, isNull);
        expect(reads, ['small clip.mp4']);
      },
    );

    test('classifies video files for legacy sound references', () {
      expect(reviewerIsVideoReference('movie.MKV'), isTrue);
      expect(reviewerIsVideoReference('movie.mov'), isTrue);
      expect(reviewerIsVideoReference('movie.mp4'), isTrue);
      expect(reviewerIsVideoReference('movie.webm'), isTrue);
      expect(reviewerIsVideoReference('song.mp3'), isFalse);
      expect(reviewerVideoMimeType('movie.m4v'), 'video/mp4');
    });

    test(
      'a later card waits for its own unique AV player registration',
      () async {
        final registry = ReviewerVideoPlaybackRegistry();
        final oldToken = Object();
        final nextToken = Object();
        var oldCardPlayCount = 0;
        registry.register('card-1:q:0', oldToken, (_) async {
          oldCardPlayCount++;
          return true;
        });
        final cancel = Completer<void>();
        final playback = registry.play('card-2:q:0', cancel.future);
        await Future<void>.delayed(Duration.zero);

        expect(oldCardPlayCount, 0);
        var nextCardPlayCount = 0;
        registry.register('card-2:q:0', nextToken, (_) async {
          nextCardPlayCount++;
          return true;
        });

        expect(await playback, isTrue);
        expect(oldCardPlayCount, 0);
        expect(nextCardPlayCount, 1);
        registry.dispose();
      },
    );
  });
}

final class _FakeVideoPlayerPlatform extends VideoPlayerPlatform {
  final StreamController<VideoEvent> events =
      StreamController<VideoEvent>.broadcast();
  final List<String?> sourceUris = [];
  final List<int> initializedPlayerIds = [];
  Size videoSize = const Size(640, 360);
  final Set<int> failingInitializationPlayerIds = {};
  var _nextPlayerId = 0;
  int disposeCount = 0;
  int playCount = 0;
  int pauseCount = 0;
  Completer<void>? pauseGate;

  @override
  Future<void> init() async {}

  @override
  Future<int?> create(DataSource dataSource) async {
    sourceUris.add(dataSource.uri);
    return _nextPlayerId++;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    scheduleMicrotask(() {
      initializedPlayerIds.add(playerId);
      events.add(
        VideoEvent(
          eventType: VideoEventType.initialized,
          duration: const Duration(seconds: 2),
          size: videoSize,
        ),
      );
    });
    return events.stream;
  }

  @override
  Future<void> setLooping(int playerId, bool looping) async {}

  @override
  Future<void> setPreventsDisplaySleepDuringVideoPlayback(
    int playerId,
    bool value,
  ) async {
    if (failingInitializationPlayerIds.contains(playerId)) {
      throw PlatformException(
        code: 'unsupported',
        message: 'unplayable source',
      );
    }
  }

  @override
  Future<void> setVolume(int playerId, double volume) async {}

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}

  @override
  Future<void> seekTo(int playerId, Duration position) async {}

  @override
  Future<void> play(int playerId) async {
    playCount++;
    events.add(
      VideoEvent(
        eventType: VideoEventType.isPlayingStateUpdate,
        isPlaying: true,
      ),
    );
  }

  @override
  Future<void> pause(int playerId) async {
    pauseCount++;
    await pauseGate?.future;
    events.add(
      VideoEvent(
        eventType: VideoEventType.isPlayingStateUpdate,
        isPlaying: false,
      ),
    );
  }

  @override
  Future<void> dispose(int playerId) async {
    disposeCount++;
  }

  @override
  Widget buildView(int playerId) => const ColoredBox(color: Colors.black);
}

Widget _localizedVideoApp({required Widget home}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

final class _FakeReviewerVideoAudioPlayer implements ReviewerAudioPlayer {
  int playCount = 0;
  int stopCount = 0;
  int disposeCount = 0;
  Completer<void>? playGate;

  @override
  Future<void> play(Uint8List bytes, String mimeType) {
    playCount++;
    return playGate?.future ?? Future<void>.value();
  }

  @override
  Future<void> stop() async {
    stopCount++;
    if (playGate != null && !playGate!.isCompleted) playGate!.complete();
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
  }
}

final class _FakeReviewerVideoQueueAudioPlayer implements ReviewerAudioPlayer {
  final List<List<int>> played = [];

  @override
  Future<void> play(Uint8List bytes, String mimeType) async {
    played.add(bytes);
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}
