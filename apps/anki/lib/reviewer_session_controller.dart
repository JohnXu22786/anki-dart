/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_backend_models/anki_backend_models.dart'
    as models
    show
        BrowserCardTemplateRenderer,
        MainQueueEntryKind,
        NotetypeId,
        ReviewSchedulingContext;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/anki_dart.dart'
    show
        ReviewCard,
        ReviewQueueCounts,
        ReviewQueueKind,
        ReviewQueueState,
        ReviewRating,
        ReviewScheduler,
        ReviewSession,
        ReviewSessionPhase;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';

import 'collection_runtime.dart';

/// Consumes due-now learning before the source-ordered main queue. Learn-ahead
/// entries are available only after the main queue is empty, matching Core.
List<({Int64 id, ReviewQueueKind kind})> reviewerQueueCards(
  CollectionReviewQueue queue,
) => [
  for (final entry in queue.learning.intradayNow)
    (id: entry.id, kind: ReviewQueueKind.learning),
  for (final entry in queue.main)
    (
      id: entry.id,
      kind: switch (entry.kind) {
        models.MainQueueEntryKind.newCard => ReviewQueueKind.newCards,
        models.MainQueueEntryKind.interdayLearning => ReviewQueueKind.learning,
        models.MainQueueEntryKind.review => ReviewQueueKind.review,
      },
    ),
  if (queue.main.isEmpty)
    for (final entry in queue.learning.intradayAhead)
      (id: entry.id, kind: ReviewQueueKind.learning),
];

/// Measures the displayed card duration in milliseconds for Core's answer
/// request. Collection answer handling applies the deck's configured cap.
final class ReviewerAnswerTimer {
  Stopwatch? _stopwatch;

  void start() => _stopwatch = Stopwatch()..start();

  int get elapsedMilliseconds =>
      (_stopwatch?.elapsedMilliseconds ?? 0).clamp(0, 0xffffffff).toInt();

  void stop() => _stopwatch?.stop();
}

/// A shared screen-facing session controller. The controller owns its
/// collection session and should be disposed when the Reviewer route closes.
abstract interface class ReviewerSessionController implements Listenable {
  ReviewSessionPhase get phase;
  String? get visibleContent;
  ReviewQueueState<Int64>? get current;
  Object? get error;
  bool get isBusy;

  Future<void> start();
  Future<void> retry();
  Future<void> showAnswer();
  Future<void> answerCard(ReviewRating rating);
  void clearError();
  void dispose();
}

/// Collection-backed implementation shared by every Flutter target.
class ReviewSessionControllerAdapter extends ChangeNotifier
    implements ReviewerSessionController {
  ReviewSessionControllerAdapter(ReviewScheduler<Int64> scheduler)
    : _session = ReviewSession<Int64>(scheduler);

  final ReviewSession<Int64> _session;
  Object? _error;
  ReviewRating? _failedRating;
  bool _busy = false;
  bool _disposed = false;

  @override
  ReviewSessionPhase get phase => _session.phase;

  @override
  String? get visibleContent => _session.visibleContent;

  @override
  ReviewQueueState<Int64>? get current => _session.current;

  @override
  Object? get error => _error;

  @override
  bool get isBusy => _busy;

  @override
  Future<void> start() => _perform(_session.start);

  @override
  Future<void> retry() {
    final failedRating = _failedRating;
    if (failedRating != null) {
      return _perform(() async {
        await _session.answerCard(failedRating);
        _failedRating = null;
      });
    }
    return _perform(_session.retryCurrentQueueState);
  }

  @override
  Future<void> showAnswer() => _perform(_session.showAnswer);

  @override
  Future<void> answerCard(ReviewRating rating) => _perform(() async {
    _failedRating = rating;
    try {
      await _session.answerCard(rating);
      _failedRating = null;
    } on Object {
      // The collection write may succeed before fetching the next queue fails.
      // In that case the session has cleared its current card; retry the queue
      // read instead of submitting this rating a second time.
      if (_session.current == null &&
          _session.phase == ReviewSessionPhase.loading) {
        _failedRating = null;
      }
      rethrow;
    }
  });

  @override
  void clearError() {
    if (_error == null || _disposed) return;
    _error = null;
    notifyListeners();
  }

  Future<void> _perform(Future<void> Function() action) async {
    if (_busy || _disposed) return;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on Object catch (error) {
      _error = error;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Collection-backed implementation shared by every Flutter target.
final class CollectionReviewerSessionController
    extends ReviewSessionControllerAdapter {
  CollectionReviewerSessionController(this.collections, this.deckId)
    : super(_CollectionReviewScheduler(collections, deckId));

  final CollectionRuntime collections;
  final Int64 deckId;
}

final class _CollectionReviewScheduler implements ReviewScheduler<Int64> {
  _CollectionReviewScheduler(this.collections, this.deckId);

  final CollectionRuntime collections;
  final Int64 deckId;
  CollectionReviewQueue? _queue;
  List<({Int64 id, ReviewQueueKind kind})> _cards = const [];
  int _nextIndex = 0;
  ReviewerAnswerTimer? _cardTimer;

  CollectionSqliteStorage get _storage {
    final storage = collections.storage;
    if (storage == null || !collections.isInitialized) {
      throw StateError('The active profile collection is not open.');
    }
    return storage;
  }

  @override
  Future<ReviewQueueState<Int64>?> currentQueueState() async {
    final queue = await _loadQueueIfNeeded();
    if (_nextIndex >= _cards.length) return null;
    final selected = _cards[_nextIndex];
    final card = await _storage.getCard(selected.id);
    if (card == null) {
      throw StateError('review card no longer exists: ${selected.id}');
    }
    final note = await _storage.getNote(card.noteId);
    if (note == null) throw StateError('review note no longer exists.');
    final notetypes = await _storage.getNotetypesByIds([
      models.NotetypeId(note.notetypeId),
    ]);
    if (notetypes.isEmpty) {
      throw StateError('review card template no longer exists.');
    }
    final notetype = notetypes.first;
    final homeDeckId = card.originalDeckId == Int64.ZERO
        ? card.deckId
        : card.originalDeckId;
    final sides = const models.BrowserCardTemplateRenderer().render(
      note: note,
      card: card,
      notetype: notetype,
      deckName: _storage.decks.getDeck(homeDeckId)?.name ?? '(Deck)',
    );
    if (!sides.isAvailable) {
      throw StateError('The card template could not be rendered.');
    }
    final loadedQueue = queue;
    final state = ReviewQueueState<Int64>(
      card: ReviewCard(
        id: selected.id.toInt(),
        questionHtml: sides.questionHtml!,
        answerHtml: sides.answerHtml!,
      ),
      schedulingSnapshot: selected.id,
      counts: ReviewQueueCounts(
        newCount: loadedQueue.counts.newCards,
        learnCount: loadedQueue.counts.learning,
        reviewCount: loadedQueue.counts.review,
      ),
      activeQueue: selected.kind,
    );
    _nextIndex++;
    _lastState = state;
    _cardTimer = ReviewerAnswerTimer()..start();
    return state;
  }

  @override
  Future<ReviewQueueState<Int64>?> waitForCurrentCardStateMutation() async =>
      _lastState;
  ReviewQueueState<Int64>? _lastState;

  @override
  Future<void> answerCard(
    ReviewQueueState<Int64> state,
    ReviewRating rating,
  ) async {
    final storage = _storage;
    final queue = _queue;
    if (queue == null) throw StateError('review queue is not loaded.');
    final answerTimer = _cardTimer;
    final millisecondsTaken = answerTimer?.elapsedMilliseconds ?? 0;
    answerTimer?.stop();
    await storage.answerCard(
      cardId: state.schedulingSnapshot,
      rating: _rating(rating),
      millisecondsTaken: millisecondsTaken,
      baseContext: models.ReviewSchedulingContext(),
      loadBalancerEnabled: queue.loadBalancer != null,
      answerTiming: storage.answerTimingForNow(),
      loadBalancerContext: queue.loadBalancer,
    );
    // Invalidate only after the transactional answer succeeds. The session
    // loads the rebuilt queue after this method returns, so a transient queue
    // read failure cannot leave the answered card active for a duplicate retry.
    _cardTimer?.stop();
    _cardTimer = null;
    _queue = null;
    _cards = const [];
    _nextIndex = 0;
    _lastState = null;
  }

  Future<CollectionReviewQueue> _loadQueueIfNeeded() async {
    final existing = _queue;
    if (existing != null) return existing;
    final storage = _storage;
    if (storage.decks.getDeck(deckId) == null) {
      throw StateError('deck not found: $deckId');
    }
    await storage.selectDeck(deckId);
    final queue = await storage.buildReviewQueue(deckId: deckId);
    _queue = queue;
    _cards = reviewerQueueCards(queue);
    return queue;
  }

  static scheduler.CardAnswer_Rating _rating(ReviewRating rating) =>
      switch (rating) {
        ReviewRating.again => scheduler.CardAnswer_Rating.AGAIN,
        ReviewRating.hard => scheduler.CardAnswer_Rating.HARD,
        ReviewRating.good => scheduler.CardAnswer_Rating.GOOD,
        ReviewRating.easy => scheduler.CardAnswer_Rating.EASY,
      };
}
