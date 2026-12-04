/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:anki_app/reviewer_session_controller.dart';
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as backend;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('records positive elapsed card time in milliseconds', () async {
    final timer = ReviewerAnswerTimer()
      ..configureForCard(showTimer: true, limitMilliseconds: 60000);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(timer.elapsedMilliseconds, greaterThan(0));
    timer.stop();
  });

  test('answer timer formats elapsed time and excludes paused intervals', () {
    var now = 0;
    final timer = ReviewerAnswerTimer(timeNow: () => now)
      ..configureForCard(showTimer: true, limitMilliseconds: 65000);

    now = 65000;
    expect(timer.displayElapsedMilliseconds, 65000);
    expect(timer.formattedElapsedTime, '1:05');

    timer.pause();
    now += 60000;
    expect(timer.elapsedMilliseconds, 65000);
    timer.resume();
    now += 2000;
    expect(timer.elapsedMilliseconds, 67000);
    expect(timer.displayElapsedMilliseconds, 65000);
    expect(timer.formattedElapsedTime, '1:05');

    timer.stop();
    now += 10000;
    expect(timer.elapsedMilliseconds, 67000);
  });

  test(
    'answer timer configuration selects the original deck when filtered',
    () {
      var queriedDeckId = Int64.ZERO;
      var queriedConfigId = Int64.ZERO;
      final configuration = reviewerAnswerTimerConfigurationForCard(
        backend.Card(
          id: Int64(4),
          deckId: Int64(20),
          originalDeckId: Int64(10),
        ),
        deckForId: (deckId) {
          queriedDeckId = deckId;
          return backend.Deck(
            id: deckId,
            kind: backend.NormalDeckKind(
              deck_proto.Deck_Normal(configId: Int64(7)),
            ),
          );
        },
        configForId: (configId) {
          queriedConfigId = configId;
          return backend.DeckConfig(
            id: configId,
            inner: config_proto.DeckConfig_Config(
              showTimer: true,
              stopTimerOnAnswer: true,
              capAnswerTimeToSecs: 90,
            ),
          );
        },
      );

      expect(queriedDeckId, Int64(10));
      expect(queriedConfigId, Int64(7));
      expect(configuration.showTimer, isTrue);
      expect(configuration.stopTimerOnAnswer, isTrue);
      expect(configuration.limitMilliseconds, 90000);
    },
  );

  test('disabled timer configuration is hidden without extra reads', () {
    var now = 0;
    var configLookups = 0;
    final configuration = reviewerAnswerTimerConfigurationForCard(
      backend.Card(id: Int64(4), deckId: Int64(20)),
      deckForId: (_) => backend.Deck.newNormal(),
      configForId: (_) {
        configLookups++;
        return null;
      },
    );

    expect(configuration.showTimer, isFalse);
    expect(configLookups, 1);
    final timer = ReviewerAnswerTimer(timeNow: () => now)
      ..configure(configuration);
    expect(timer.isVisible, isFalse);
    now = 1500;
    expect(timer.elapsedMilliseconds, 1500);
  });

  test('consumes due learning, main queues, and learn-ahead after main', () {
    final queue = CollectionReviewQueue(
      main: [
        MainQueueEntry(
          id: Int64(3),
          mtime: Int64(0),
          kind: MainQueueEntryKind.newCard,
        ),
        MainQueueEntry(
          id: Int64(4),
          mtime: Int64(0),
          kind: MainQueueEntryKind.review,
        ),
      ],
      learning: LearningQueue(
        nowSecs: 100,
        learningCutoffSecs: 100,
        learnAheadSecs: 20,
        nextDayAtSecs: 1000,
        entries: [
          LearningQueueEntry(
            due: Int64(90),
            id: Int64(1),
            mtime: Int64(0),
            reps: 1,
          ),
          LearningQueueEntry(
            due: Int64(110),
            id: Int64(2),
            mtime: Int64(0),
            reps: 1,
          ),
        ],
      ),
      counts: const CollectionReviewQueueCounts(
        newCards: 1,
        review: 1,
        learning: 2,
      ),
      currentDay: 0,
      buildTimeMillis: 100000,
      loadBalancer: null,
    );

    expect(reviewerQueueCards(queue), [
      (id: Int64(1), kind: ReviewQueueKind.learning),
      (id: Int64(3), kind: ReviewQueueKind.newCards),
      (id: Int64(4), kind: ReviewQueueKind.review),
    ]);

    final noMainQueue = CollectionReviewQueue(
      main: const [],
      learning: queue.learning,
      counts: queue.counts,
      currentDay: queue.currentDay,
      buildTimeMillis: queue.buildTimeMillis,
      loadBalancer: null,
    );
    expect(reviewerQueueCards(noMainQueue), [
      (id: Int64(1), kind: ReviewQueueKind.learning),
      (id: Int64(2), kind: ReviewQueueKind.learning),
    ]);
  });

  testWidgets('reveals answer and offers the four scheduler ratings', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('Question 41'), findsOneWidget);
    expect(find.text('Show answer'), findsOneWidget);
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    expect(find.text('Answer 41'), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-again')), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-hard')), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-good')), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-easy')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();
    expect(scheduler.answers.single, (Int64(41), ReviewRating.good));
    expect(
      find.text('No cards are available to study in this deck.'),
      findsOneWidget,
    );
  });

  testWidgets('shows, ticks, pauses, resumes, and disposes the answer timer', (
    tester,
  ) async {
    var now = 0;
    final scheduler =
        _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
          ..enableTimer = true
          ..timerNow = () => now;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('0:00'), findsOneWidget);
    now = 1000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:01'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now += 60000;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    now += 1000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:02'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(scheduler.timerDisposed, isTrue);
  });

  testWidgets(
    'keeps a card loaded while paused from counting background time',
    (tester) async {
      var now = 0;
      final scheduler =
          _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
            ..enableTimer = true
            ..timerNow = (() => now);
      scheduler.queueStateGate = Completer<void>();
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = 60000;
      scheduler.queueStateGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('0:00'), findsOneWidget);

      now += 60000;
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:00'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      now += 1000;
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:01'), findsOneWidget);
    },
  );

  testWidgets(
    'answer failure preserves elapsed time and success resets next card',
    (tester) async {
      var now = 0;
      final scheduler =
          _FakeReviewScheduler([
              _state(41, queue: ReviewQueueKind.newCards),
              _state(42, queue: ReviewQueueKind.review),
            ])
            ..enableTimer = true
            ..timerNow = (() => now);
      scheduler.failAnswer = true;
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();

      now = 5000;
      await tester.tap(find.text('Show answer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('review-rating-good')));
      await tester.pumpAndSettle();
      expect(controller.answerTimerText, '0:05');

      now = 9000;
      scheduler.failAnswer = false;
      await controller.retry();
      await tester.pumpAndSettle();
      expect(find.text('Question 42'), findsOneWidget);
      expect(controller.answerTimerText, '0:00');
    },
  );

  testWidgets('prevents a second rating while the answer is saving', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(21, queue: ReviewQueueKind.review),
      _state(22, queue: ReviewQueueKind.review),
    ])..answerGate = Completer<void>();
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pump();

    expect(controller.isBusy, isTrue);
    final goodButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('review-rating-good')),
    );
    expect(goodButton.onPressed, isNull);
    expect(scheduler.answers, [(Int64(21), ReviewRating.good)]);

    scheduler.answerGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Question 22'), findsOneWidget);
    expect(scheduler.answers, [(Int64(21), ReviewRating.good)]);
  });

  testWidgets('covers the selected next card until Continue is pressed', (
    tester,
  ) async {
    final first = _state(51, queue: ReviewQueueKind.review);
    final next = _state(52, queue: ReviewQueueKind.review);
    final reached = ReviewQueueState<Int64>(
      card: next.card,
      schedulingSnapshot: next.schedulingSnapshot,
      counts: next.counts,
      activeQueue: next.activeQueue,
      timeboxReached: const ReviewTimeboxReached(secs: 90, reps: 4),
    );
    final scheduler = _FakeReviewScheduler([first, reached, next]);
    var closed = false;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: controller, onClose: () => closed = true),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();

    expect(find.text('Answer 51'), findsOneWidget);
    expect(find.text('Question 52'), findsNothing);
    expect(find.text('Timebox reached'), findsOneWidget);
    expect(find.text('You have studied 4 cards in 2 minutes.'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Timebox reached'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Question 52'), findsOneWidget);
    expect(find.text('Timebox reached'), findsNothing);
    expect(closed, isFalse);
  });

  testWidgets('Finish closes the review route without another answer', (
    tester,
  ) async {
    final next = _state(61, queue: ReviewQueueKind.review);
    final reached = ReviewQueueState<Int64>(
      card: next.card,
      schedulingSnapshot: next.schedulingSnapshot,
      counts: next.counts,
      activeQueue: next.activeQueue,
      timeboxReached: const ReviewTimeboxReached(secs: 60, reps: 0),
    );
    final scheduler = _FakeReviewScheduler([reached, next]);
    var closed = false;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: controller, onClose: () => closed = true),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(scheduler.answers, isEmpty);
  });

  testWidgets('retains the answer after persistence failure for retry', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(73, queue: ReviewQueueKind.review),
    ])..failAnswer = true;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-again')));
    await tester.pumpAndSettle();

    expect(controller.phase, ReviewSessionPhase.answer);
    expect(find.text('Answer 73'), findsOneWidget);
    expect(
      find.text('The review action could not be completed.'),
      findsOneWidget,
    );
    expect(scheduler.currentStateCalls, 1);

    scheduler.failAnswer = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(scheduler.answers, [(Int64(73), ReviewRating.again)]);
    expect(controller.phase, ReviewSessionPhase.finished);
  });

  testWidgets('does not resubmit a committed answer when queue reload fails', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(32, queue: ReviewQueueKind.review),
      _state(33, queue: ReviewQueueKind.review),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    scheduler.failNextQueueRead = true;
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();

    expect(scheduler.answers, [(Int64(32), ReviewRating.good)]);
    expect(controller.phase, ReviewSessionPhase.loading);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(scheduler.answers, [(Int64(32), ReviewRating.good)]);
    expect(find.text('Question 33'), findsOneWidget);
  });

  testWidgets('loads learning cards and advances after committed answers', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(10, queue: ReviewQueueKind.learning),
      _state(11, queue: ReviewQueueKind.review),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('Question 10'), findsOneWidget);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-hard')));
    await tester.pumpAndSettle();

    expect(find.text('Question 11'), findsOneWidget);
    expect(scheduler.answers, [(Int64(10), ReviewRating.hard)]);
    expect(controller.current?.activeQueue, ReviewQueueKind.review);
  });

  testWidgets('provides an explicit return action when the queue is empty', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler(const []);
    final controller = ReviewSessionControllerAdapter(scheduler);
    var closed = false;
    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: controller, onClose: () => closed = true),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No cards are available to study in this deck.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Back to decks'));
    expect(closed, isTrue);
  });
}

Widget _app(Widget home) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

ReviewQueueState<Int64> _state(int id, {required ReviewQueueKind queue}) =>
    ReviewQueueState<Int64>(
      card: ReviewCard(
        id: id,
        questionHtml: '<p>Question $id</p>',
        answerHtml: '<p>Answer $id</p>',
      ),
      schedulingSnapshot: Int64(id),
      counts: const ReviewQueueCounts(
        newCount: 3,
        learnCount: 2,
        reviewCount: 1,
      ),
      activeQueue: queue,
    );

final class _FakeReviewScheduler
    implements ReviewScheduler<Int64>, ReviewerAnswerTimerSource {
  _FakeReviewScheduler(this.states);

  final List<ReviewQueueState<Int64>> states;
  final answers = <(Int64, ReviewRating)>[];
  int currentStateCalls = 0;
  int _index = 0;
  bool failAnswer = false;
  bool failNextQueueRead = false;
  Completer<void>? answerGate;
  Completer<void>? queueStateGate;
  ReviewQueueState<Int64>? _current;
  bool enableTimer = false;
  int Function() timerNow = () => 0;
  ReviewerAnswerTimer? _timer;
  bool timerDisposed = false;

  @override
  bool get hasVisibleAnswerTimer => _timer?.isVisible ?? false;

  @override
  int get answerTimerElapsedMilliseconds => _timer?.elapsedMilliseconds ?? 0;

  @override
  int get answerTimerDisplayElapsedMilliseconds =>
      _timer?.displayElapsedMilliseconds ?? 0;

  bool _lifecyclePaused = false;

  @override
  void pauseAnswerTimer() {
    _lifecyclePaused = true;
    _timer?.pause();
  }

  @override
  void resumeAnswerTimer() {
    _lifecyclePaused = false;
    _timer?.resume();
  }

  @override
  void onReviewerAnswerShown() {}

  @override
  void disposeAnswerTimer() {
    _timer?.stop();
    _timer = null;
    timerDisposed = true;
  }

  @override
  Future<ReviewQueueState<Int64>?> currentQueueState() async {
    currentStateCalls++;
    if (failNextQueueRead) {
      failNextQueueRead = false;
      throw StateError('queue reload failed');
    }
    await queueStateGate?.future;
    if (_index >= states.length) return null;
    _timer = ReviewerAnswerTimer(timeNow: timerNow)
      ..configureForCard(showTimer: enableTimer, limitMilliseconds: 120000);
    if (_lifecyclePaused) _timer!.pause();
    timerDisposed = false;
    return _current = states[_index++];
  }

  @override
  Future<ReviewQueueState<Int64>?> waitForCurrentCardStateMutation() async =>
      _current;

  @override
  Future<void> answerCard(
    ReviewQueueState<Int64> state,
    ReviewRating rating,
  ) async {
    _timer?.stop();
    if (failAnswer) throw StateError('answer persistence failed');
    answers.add((state.schedulingSnapshot, rating));
    await answerGate?.future;
  }
}
