/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:anki_app/reviewer_session_controller.dart';
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('records positive elapsed card time in milliseconds', () async {
    final timer = ReviewerAnswerTimer()..start();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(timer.elapsedMilliseconds, greaterThan(0));
    timer.stop();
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

final class _FakeReviewScheduler implements ReviewScheduler<Int64> {
  _FakeReviewScheduler(this.states);

  final List<ReviewQueueState<Int64>> states;
  final answers = <(Int64, ReviewRating)>[];
  int currentStateCalls = 0;
  int _index = 0;
  bool failAnswer = false;
  bool failNextQueueRead = false;
  Completer<void>? answerGate;
  ReviewQueueState<Int64>? _current;

  @override
  Future<ReviewQueueState<Int64>?> currentQueueState() async {
    currentStateCalls++;
    if (failNextQueueRead) {
      failNextQueueRead = false;
      throw StateError('queue reload failed');
    }
    if (_index >= states.length) return null;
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
    if (failAnswer) throw StateError('answer persistence failed');
    answers.add((state.schedulingSnapshot, rating));
    await answerGate?.future;
  }
}
