/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:math' as math;

import 'reviewer_card_audio.dart';

import 'package:anki_backend_models/anki_backend_models.dart'
    as models
    show
        BrowserCardTemplateRenderer,
        Card,
        Deck,
        DeckConfig,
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
        ReviewSessionPhase,
        ReviewTimeboxReached,
        ReviewTimeboxTracker,
        CardReviewTimer;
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
  ReviewerAnswerTimer({this.timeNow}) : _clock = Stopwatch()..start();

  final Stopwatch _clock;
  final int Function()? timeNow;
  CardReviewTimer _timer = CardReviewTimer();
  bool _isVisible = false;
  bool _isRunning = false;
  bool _isPaused = false;
  int _limitMilliseconds = 0;

  bool get isVisible => _isVisible;

  int get elapsedMilliseconds =>
      _elapsedAt(_now()).clamp(0, 0xffffffff).toInt();

  int get displayElapsedMilliseconds =>
      math.min(elapsedMilliseconds, _limitMilliseconds);

  String get formattedElapsedTime =>
      formatElapsedAnswerTime(displayElapsedMilliseconds);

  static String formatElapsedAnswerTime(int milliseconds) {
    final seconds = math.max(0, milliseconds) ~/ 1000;
    final minutes = seconds ~/ 60;
    return '$minutes:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  void configureForCard({
    required bool showTimer,
    required int limitMilliseconds,
    bool stopTimerOnAnswer = false,
  }) => configure(
    ReviewerAnswerTimerConfiguration(
      showTimer: showTimer,
      stopTimerOnAnswer: stopTimerOnAnswer,
      limitMilliseconds: limitMilliseconds,
    ),
  );

  void configure(ReviewerAnswerTimerConfiguration configuration) {
    _isVisible = configuration.showTimer;
    _limitMilliseconds = math.max(0, configuration.limitMilliseconds);
    _timer = CardReviewTimer();
    _isRunning = true;
    _isPaused = false;
    _timer.startTimer(timeNow: _now);
  }

  void pause() {
    if (!_isRunning) return;
    _timer.stopTimer(timeNow: _now);
    _isRunning = false;
    _isPaused = true;
  }

  void resume() {
    if (!_isPaused) return;
    _timer.resumeTimer(timeNow: _now);
    _isRunning = true;
    _isPaused = false;
  }

  void stop() {
    if (_isRunning) _timer.stopTimer(timeNow: _now);
    _isRunning = false;
    _isPaused = false;
  }

  int _now() => timeNow?.call() ?? _clock.elapsedMilliseconds;

  int _elapsedAt(int now) =>
      _isRunning ? now - _timer.timerStarted : _timer.elapsedTime;
}

final class ReviewerAnswerTimerConfiguration {
  const ReviewerAnswerTimerConfiguration({
    required this.showTimer,
    required this.stopTimerOnAnswer,
    required this.limitMilliseconds,
  });

  final bool showTimer;
  final bool stopTimerOnAnswer;
  final int limitMilliseconds;
}

/// Resolves the effective home-deck timer options for a displayed card.
ReviewerAnswerTimerConfiguration reviewerAnswerTimerConfigurationForCard(
  models.Card card, {
  required models.Deck? Function(Int64 deckId) deckForId,
  required models.DeckConfig? Function(Int64 configId) configForId,
}) {
  final deckId = card.originalDeckId == Int64.ZERO
      ? card.deckId
      : card.originalDeckId;
  final configId = deckForId(deckId)?.configId;
  final inner = configId == null ? null : configForId(configId)?.inner;
  return ReviewerAnswerTimerConfiguration(
    showTimer: inner?.showTimer ?? false,
    stopTimerOnAnswer: inner?.stopTimerOnAnswer ?? false,
    limitMilliseconds: (inner?.capAnswerTimeToSecs ?? 0) * 1000,
  );
}

/// Optional host timer state exposed by collection-backed Reviewer schedulers.
abstract interface class ReviewerAnswerTimerSource {
  bool get hasVisibleAnswerTimer;
  int get answerTimerElapsedMilliseconds;
  int get answerTimerDisplayElapsedMilliseconds;

  void pauseAnswerTimer();
  void resumeAnswerTimer();
  void onReviewerAnswerShown();
  void disposeAnswerTimer();
}

/// Media effects supplied by collection-backed Reviewer schedulers.
abstract interface class ReviewerAudioSource implements Listenable {
  bool get isPlayingAudio;
  Object? get audioError;
  Future<void> get audioPlaybackComplete;
  bool hasAudioOnSide({required bool showingAnswer});

  void configureCardAudio({
    required ReviewerCardAudioContent question,
    required ReviewerCardAudioContent answer,
    required bool autoplay,
    required bool replayQuestionOnAnswer,
  });
  void onQuestionDisplayed();
  void onAnswerDisplayed();
  Future<void> replayVisibleSide({required bool showingAnswer});
  Future<void> playAudioLink(String url);
  void clearAudioError();
  Future<void> disposeAudio();
}

/// A shared screen-facing session controller. The controller owns its
/// collection session and should be disposed when the Reviewer route closes.
abstract interface class ReviewerSessionController implements Listenable {
  ReviewSessionPhase get phase;
  String? get visibleContent;
  ReviewQueueState<Int64>? get current;
  bool get hasVisibleAnswerTimer;
  String get answerTimerText;
  ReviewTimeboxReached? get timeboxReached;
  Object? get error;
  bool get isBusy;
  bool get hasAudioOnVisibleSide;
  bool get isPlayingAudio;
  Object? get audioError;
  Future<void> get audioPlaybackComplete;

  Future<void> start();
  Future<void> retry();
  Future<void> showAnswer();
  Future<void> answerCard(ReviewRating rating);
  Future<void> replayAudio();
  Future<void> playAudioLink(String url);
  void clearAudioError();
  Future<void> continueAfterTimebox();
  void pauseAnswerTimer();
  void resumeAnswerTimer();
  void clearError();
  void dispose();
}

/// Collection-backed implementation shared by every Flutter target.
class ReviewSessionControllerAdapter extends ChangeNotifier
    implements ReviewerSessionController {
  ReviewSessionControllerAdapter(ReviewScheduler<Int64> scheduler)
    : _session = ReviewSession<Int64>(scheduler),
      _timerSource = scheduler is ReviewerAnswerTimerSource
          ? scheduler as ReviewerAnswerTimerSource
          : null,
      _audioSource = scheduler is ReviewerAudioSource
          ? scheduler as ReviewerAudioSource
          : null {
    _audioSource?.addListener(_onAudioChanged);
  }

  final ReviewSession<Int64> _session;
  final ReviewerAnswerTimerSource? _timerSource;
  final ReviewerAudioSource? _audioSource;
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
  bool get hasVisibleAnswerTimer =>
      _timerSource?.hasVisibleAnswerTimer ?? false;

  @override
  String get answerTimerText => ReviewerAnswerTimer.formatElapsedAnswerTime(
    _timerSource?.answerTimerDisplayElapsedMilliseconds ?? 0,
  );

  @override
  ReviewTimeboxReached? get timeboxReached => _session.timeboxReached;

  @override
  Object? get error => _error;

  @override
  bool get isBusy => _busy;

  @override
  bool get hasAudioOnVisibleSide =>
      _audioSource?.hasAudioOnSide(
        showingAnswer: _session.phase == ReviewSessionPhase.answer,
      ) ??
      false;

  @override
  bool get isPlayingAudio => _audioSource?.isPlayingAudio ?? false;

  @override
  Object? get audioError => _audioSource?.audioError;

  @override
  Future<void> get audioPlaybackComplete =>
      _audioSource?.audioPlaybackComplete ?? Future<void>.value();

  @override
  Future<void> start() => _perform(() async {
    await _session.start();
    if (_session.phase == ReviewSessionPhase.question) {
      _audioSource?.onQuestionDisplayed();
    }
  });

  @override
  Future<void> retry() {
    final failedRating = _failedRating;
    if (failedRating != null) {
      return _perform(() async {
        await _session.answerCard(failedRating);
        _failedRating = null;
        if (_session.phase == ReviewSessionPhase.question) {
          _audioSource?.onQuestionDisplayed();
        }
      });
    }
    return _perform(() async {
      await _session.retryCurrentQueueState();
      if (_session.phase == ReviewSessionPhase.question) {
        _audioSource?.onQuestionDisplayed();
      }
    });
  }

  @override
  Future<void> showAnswer() => _perform(() async {
    await _session.showAnswer();
    _timerSource?.onReviewerAnswerShown();
    _audioSource?.onAnswerDisplayed();
  });

  @override
  Future<void> answerCard(ReviewRating rating) => _perform(() async {
    _failedRating = rating;
    try {
      await _session.answerCard(rating);
      _failedRating = null;
      if (_session.phase == ReviewSessionPhase.question) {
        _audioSource?.onQuestionDisplayed();
      }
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
  Future<void> replayAudio() =>
      _audioSource?.replayVisibleSide(
        showingAnswer: _session.phase == ReviewSessionPhase.answer,
      ) ??
      Future<void>.value();

  @override
  Future<void> playAudioLink(String url) async {
    await _audioSource?.playAudioLink(url);
  }

  @override
  void clearAudioError() => _audioSource?.clearAudioError();

  void _onAudioChanged() {
    if (!_disposed) notifyListeners();
  }

  @override
  Future<void> continueAfterTimebox() =>
      _perform(_session.continueAfterTimebox);

  @override
  void pauseAnswerTimer() => _timerSource?.pauseAnswerTimer();

  @override
  void resumeAnswerTimer() => _timerSource?.resumeAnswerTimer();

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
    _audioSource?.removeListener(_onAudioChanged);
    _timerSource?.disposeAnswerTimer();
    unawaited(_audioSource?.disposeAudio());
    super.dispose();
  }
}

/// Collection-backed implementation shared by every Flutter target.
final class CollectionReviewerSessionController
    extends ReviewSessionControllerAdapter {
  CollectionReviewerSessionController(
    this.collections,
    this.deckId, {
    int Function()? timeboxTimeNowMilliseconds,
    ReviewerAudioPlayer? audioPlayer,
  }) : super(
         _CollectionReviewScheduler(
           collections,
           deckId,
           timeboxTimeNowMilliseconds: timeboxTimeNowMilliseconds,
           audioPlayer: audioPlayer,
         ),
       );

  final CollectionRuntime collections;
  final Int64 deckId;
}

final class _ReviewerAudioNotifier extends ChangeNotifier {
  void emit() => notifyListeners();
}

final class _CollectionReviewScheduler
    implements
        ReviewScheduler<Int64>,
        ReviewerAnswerTimerSource,
        ReviewerAudioSource {
  _CollectionReviewScheduler(
    this.collections,
    this.deckId, {
    int Function()? timeboxTimeNowMilliseconds,
    ReviewerAudioPlayer? audioPlayer,
  }) : _providedTimeboxTimeNowMilliseconds = timeboxTimeNowMilliseconds,
       _audioPlayback = ReviewerAudioPlayback(
         audioPlayer ?? AudioplayersReviewerAudioPlayer(),
       ) {
    _audioPlayback.addListener(_audioNotifier.emit);
  }

  final CollectionRuntime collections;
  final Int64 deckId;
  final Stopwatch _monotonicClock = Stopwatch()..start();
  final int Function()? _providedTimeboxTimeNowMilliseconds;
  final ReviewerAudioPlayback _audioPlayback;
  final _ReviewerAudioNotifier _audioNotifier = _ReviewerAudioNotifier();
  int _activeMilliseconds = 0;
  int? _timeboxClockStartedAt;
  int _answersRecorded = 0;
  bool _timeboxStarted = false;
  late final ReviewTimeboxTracker _timeboxTracker = ReviewTimeboxTracker(
    intTimeSeconds: () => _activeTimeMilliseconds() ~/ 1000,
    timeboxSeconds: () =>
        _storage.readLegacyCollectionConfigInt('timeLim') ?? 0,
    numberOfAnswersRecorded: () => _answersRecorded,
  );
  CollectionReviewQueue? _queue;
  List<({Int64 id, ReviewQueueKind kind})> _cards = const [];
  int _nextIndex = 0;
  ReviewerAnswerTimer? _cardTimer;
  bool _stopTimerOnAnswer = false;
  bool _lifecyclePaused = false;
  ReviewerCardAudioContent? _questionAudio;
  ReviewerCardAudioContent? _answerAudio;
  bool _autoplayAudio = true;
  bool _replayQuestionOnAnswer = true;

  @override
  bool get isPlayingAudio => _audioPlayback.isPlaying;

  @override
  bool hasAudioOnSide({required bool showingAnswer}) => reviewerHasAudioOnSide(
    question: _questionAudio?.tracks ?? const [],
    answer: _answerAudio?.tracks ?? const [],
    showingAnswer: showingAnswer,
  );

  @override
  Object? get audioError => _audioPlayback.error;

  @override
  Future<void> get audioPlaybackComplete => _audioPlayback.playbackComplete;

  @override
  void addListener(VoidCallback listener) =>
      _audioNotifier.addListener(listener);

  @override
  void removeListener(VoidCallback listener) =>
      _audioNotifier.removeListener(listener);

  @override
  void configureCardAudio({
    required ReviewerCardAudioContent question,
    required ReviewerCardAudioContent answer,
    required bool autoplay,
    required bool replayQuestionOnAnswer,
  }) {
    _questionAudio = question;
    _answerAudio = answer;
    _autoplayAudio = autoplay;
    _replayQuestionOnAnswer = replayQuestionOnAnswer;
  }

  @override
  void onQuestionDisplayed() {
    unawaited(
      _audioPlayback.playTracks(
        _autoplayAudio ? _questionAudio?.tracks ?? const [] : const [],
      ),
    );
  }

  @override
  void onAnswerDisplayed() {
    unawaited(_audioPlayback.playTracks(_answerDisplayTracks));
  }

  List<ReviewerAudioTrack> get _answerDisplayTracks =>
      reviewerAnswerAudioTracks(
        answer: _answerAudio?.tracks ?? const [],
        autoplay: _autoplayAudio,
      );

  @override
  Future<void> replayVisibleSide({required bool showingAnswer}) =>
      _audioPlayback.playTracks(
        reviewerReplayAudioTracks(
          question: _questionAudio?.tracks ?? const [],
          answer: _answerAudio?.tracks ?? const [],
          showingAnswer: showingAnswer,
          replayQuestionOnAnswer: _replayQuestionOnAnswer,
        ),
      );

  @override
  Future<void> playAudioLink(String url) {
    final match = RegExp(r'^playsound:([qa]):(\d+)$').firstMatch(url);
    if (match == null) return Future<void>.value();
    final tracks = match.group(1) == 'q'
        ? _questionAudio?.tracks
        : _answerAudio?.tracks;
    final index = int.parse(match.group(2)!);
    if (tracks == null || index >= tracks.length) {
      return Future<void>.value();
    }
    return _audioPlayback.playTracks([tracks[index]]);
  }

  @override
  void clearAudioError() => _audioPlayback.clearError();

  @override
  Future<void> disposeAudio() async {
    _audioPlayback.removeListener(_audioNotifier.emit);
    await _audioPlayback.dispose();
    _audioNotifier.dispose();
  }

  int _timeNowMilliseconds() =>
      _providedTimeboxTimeNowMilliseconds?.call() ??
      _monotonicClock.elapsedMilliseconds;

  int _activeTimeMilliseconds() {
    final startedAt = _timeboxClockStartedAt;
    if (startedAt == null) return _activeMilliseconds;
    return _activeMilliseconds + _timeNowMilliseconds() - startedAt;
  }

  void _startTimeboxIfNeeded() {
    if (_timeboxStarted) return;
    _timeboxStarted = true;
    if (!_lifecyclePaused) {
      _timeboxClockStartedAt = _timeNowMilliseconds();
    }
    _timeboxTracker.startTimebox();
  }

  void _pauseTimebox() {
    final startedAt = _timeboxClockStartedAt;
    if (startedAt == null) return;
    _activeMilliseconds += _timeNowMilliseconds() - startedAt;
    _timeboxClockStartedAt = null;
  }

  void _resumeTimebox() {
    if (_timeboxStarted && _timeboxClockStartedAt == null) {
      _timeboxClockStartedAt = _timeNowMilliseconds();
    }
  }

  @override
  bool get hasVisibleAnswerTimer => _cardTimer?.isVisible ?? false;

  @override
  int get answerTimerElapsedMilliseconds =>
      _cardTimer?.elapsedMilliseconds ?? 0;

  @override
  int get answerTimerDisplayElapsedMilliseconds =>
      _cardTimer?.displayElapsedMilliseconds ?? 0;

  @override
  void pauseAnswerTimer() {
    _lifecyclePaused = true;
    _cardTimer?.pause();
    _pauseTimebox();
  }

  @override
  void resumeAnswerTimer() {
    _lifecyclePaused = false;
    _cardTimer?.resume();
    _resumeTimebox();
  }

  @override
  void onReviewerAnswerShown() {
    if (hasVisibleAnswerTimer && _stopTimerOnAnswer) _cardTimer?.stop();
  }

  @override
  void disposeAnswerTimer() {
    _cardTimer?.stop();
    _cardTimer = null;
  }

  CollectionSqliteStorage get _storage {
    final storage = collections.storage;
    if (storage == null || !collections.isInitialized) {
      throw StateError('The active profile collection is not open.');
    }
    return storage;
  }

  @override
  Future<ReviewQueueState<Int64>?> currentQueueState() async {
    _startTimeboxIfNeeded();
    final queue = await _loadQueueIfNeeded();
    if (_nextIndex >= _cards.length) return null;
    final selected = _cards[_nextIndex];
    final storage = _storage;
    final card = await storage.getCard(selected.id);
    if (card == null) {
      throw StateError('review card no longer exists: ${selected.id}');
    }
    final note = await storage.getNote(card.noteId);
    if (note == null) throw StateError('review note no longer exists.');
    final notetypes = await storage.getNotetypesByIds([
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
      deckName: storage.decks.getDeck(homeDeckId)?.name ?? '(Deck)',
    );
    if (!sides.isAvailable) {
      throw StateError('The card template could not be rendered.');
    }
    final questionAudio = await prepareReviewerCardAudio(
      sides.questionHtml!,
      side: ReviewerAudioSide.question,
      readMedia: storage.readMedia,
    );
    final answerAudio = await prepareReviewerCardAudio(
      sides.answerHtml!,
      side: ReviewerAudioSide.answer,
      readMedia: storage.readMedia,
    );
    final homeDeckConfig = storage.deckConfigs
        .getDeckConfig(
          storage.decks.getDeck(homeDeckId)?.configId ?? Int64.ZERO,
        )
        ?.inner;
    configureCardAudio(
      question: questionAudio,
      answer: answerAudio,
      autoplay: !(homeDeckConfig?.disableAutoplay ?? false),
      replayQuestionOnAnswer:
          !(homeDeckConfig?.skipQuestionWhenReplayingAnswer ?? false),
    );
    final loadedQueue = queue;
    final state = ReviewQueueState<Int64>(
      card: ReviewCard(
        id: selected.id.toInt(),
        questionHtml: questionAudio.html,
        answerHtml: answerAudio.html,
      ),
      schedulingSnapshot: selected.id,
      counts: ReviewQueueCounts(
        newCount: loadedQueue.counts.newCards,
        learnCount: loadedQueue.counts.learning,
        reviewCount: loadedQueue.counts.review,
      ),
      activeQueue: selected.kind,
    );
    final reached = _timeboxTracker.timeboxReached();
    if (reached != null) {
      return ReviewQueueState<Int64>(
        card: state.card,
        schedulingSnapshot: state.schedulingSnapshot,
        counts: state.counts,
        activeQueue: state.activeQueue,
        timeboxReached: reached,
      );
    }
    _nextIndex++;
    _lastState = state;
    final timerConfiguration = reviewerAnswerTimerConfigurationForCard(
      card,
      deckForId: storage.decks.getDeck,
      configForId: storage.deckConfigs.getDeckConfig,
    );
    _stopTimerOnAnswer = timerConfiguration.stopTimerOnAnswer;
    _cardTimer = ReviewerAnswerTimer()..configure(timerConfiguration);
    if (_lifecyclePaused) _cardTimer!.pause();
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
    _answersRecorded++;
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
