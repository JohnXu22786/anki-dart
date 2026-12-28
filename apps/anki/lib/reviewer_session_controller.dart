/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:math' as math;

import 'typed_answer_comparison.dart';

import 'reviewer_card_audio.dart';
import 'collection_card_browser_controller.dart';
import 'card_browser_screen.dart' show BrowserSchedulingLimit;
import 'reviewer_video.dart';

import 'package:anki_backend_models/anki_backend_models.dart'
    as models
    show
        BrowserCardTemplateRenderer,
        Card,
        CardQueue,
        Deck,
        DeckConfig,
        MainQueueEntryKind,
        NotetypeId,
        ReviewSchedulingContext;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    as card_rendering;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/anki_dart.dart'
    show
        AnswerAction,
        AutoAdvance,
        AutoAdvanceAction,
        AutoAdvanceCancellation,
        AutoAdvanceSettings,
        AutoAdvanceSettingsAdapter,
        ViewerCommand,
        ReviewCard,
        ReviewQueueCounts,
        ReviewQueueKind,
        ReviewQueueState,
        ReviewRating,
        PreviewerFlag,
        ReviewScheduler,
        ReviewSession,
        ReviewSessionCheckpoint,
        ReviewSessionPhase,
        ReviewTimeboxReached,
        ReviewTimeboxTracker,
        CardReviewTimer,
        QuestionAction,
        ReviewerAutoAdvanceCommand,
        ReviewerAutoAdvanceFeedback,
        ReviewerAutoAdvanceSide,
        reviewerFlagToggleTarget,
        typeAnswerContentForCloze,
        typeAnswerDeclarationForQuestion,
        RequestAutoAdvanceScheduleEffect,
        SetAutoAdvanceEnabledEffect,
        PublishAutoAdvanceEnabledEffect,
        PublishAutoAdvanceFeedbackEffect,
        planReviewerAutoAdvanceToggle,
        reviewerAutoAdvanceDirective;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';

import 'collection_runtime.dart';
import 'core_collection_services.dart';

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

/// Finds the next rebuilt queue position after undo/redo without replaying
/// cards already presented in the current queue or skipping newly eligible
/// cards restored by the history operation.
int reviewerQueueResumeIndexAfterHistoryChange({
  required List<Int64> queuedCardIds,
  required Set<Int64> presentedCardIds,
  required Int64 currentCardId,
  required int fallbackIndex,
}) {
  final unseenIndex = queuedCardIds.indexWhere(
    (cardId) => !presentedCardIds.contains(cardId),
  );
  if (unseenIndex >= 0) return unseenIndex;
  final currentIndex = queuedCardIds.indexOf(currentCardId);
  return currentIndex >= 0
      ? currentIndex + 1
      : fallbackIndex.clamp(0, queuedCardIds.length);
}

/// Locates the first old-queue successor that is still eligible after a
/// current-card removal, falling back to a bounded old position when none are.
int reviewerQueueResumeIndexAfterRemoval({
  required List<Int64> rebuiltCardIds,
  required List<Int64> successorCardIds,
  required int fallbackIndex,
}) {
  for (final successorId in successorCardIds) {
    final index = rebuiltCardIds.indexOf(successorId);
    if (index >= 0) return index;
  }
  return fallbackIndex.clamp(0, rebuiltCardIds.length);
}

/// Compares the actual card scope of a suspension retry with a pending write.
bool reviewerSuspensionRequestMatchesPending({
  required List<Int64> requestedCardIds,
  required List<Int64> pendingCardIds,
}) {
  final requested = requestedCardIds.toSet();
  final pending = pendingCardIds.toSet();
  return requested.length == pending.length && pending.containsAll(requested);
}

/// A flushed pending suspension needs queue reconciliation even when a wider
/// retry made no additional collection changes.
bool reviewerSuspensionQueueNeedsRefresh({
  required bool operationChanged,
  required bool pendingWriteFlushed,
}) => operationChanged || pendingWriteFlushed;

/// Whether a failed set/toggle flag operation is being retried with the same
/// request, allowing a committed write to be flushed without applying it twice.
bool reviewerFlagRequestMatchesPending({
  required PreviewerFlag requestedFlag,
  required bool toggle,
  required PreviewerFlag pendingRequestedFlag,
  required bool pendingToggle,
}) => requestedFlag == pendingRequestedFlag && toggle == pendingToggle;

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

/// Resolves Auto Advance options from a card's effective home-deck config.
AutoAdvanceSettings reviewerAutoAdvanceSettingsForCard(
  models.Card card, {
  required models.Deck? Function(Int64 deckId) deckForId,
  required models.DeckConfig? Function(Int64 configId) configForId,
}) {
  final homeDeckId = card.originalDeckId == Int64.ZERO
      ? card.deckId
      : card.originalDeckId;
  final configId = deckForId(homeDeckId)?.configId;
  final defaults = models.DeckConfig.defaults().inner;
  final inner = configId == null ? null : configForId(configId)?.inner;
  return AutoAdvanceSettings(
    questionAction: QuestionAction.fromCode(
      inner?.hasQuestionAction() == true
          ? inner!.questionAction.value
          : defaults.questionAction.value,
    ),
    answerAction: AnswerAction.fromCode(
      inner?.hasAnswerAction() == true
          ? inner!.answerAction.value
          : defaults.answerAction.value,
    ),
    durationToShowQuestionFor: Duration(
      microseconds:
          ((inner?.hasSecondsToShowQuestion() == true
                      ? inner!.secondsToShowQuestion
                      : defaults.secondsToShowQuestion) *
                  Duration.microsecondsPerSecond)
              .round(),
    ),
    durationToShowAnswerFor: Duration(
      microseconds:
          ((inner?.hasSecondsToShowAnswer() == true
                      ? inner!.secondsToShowAnswer
                      : defaults.secondsToShowAnswer) *
                  Duration.microsecondsPerSecond)
              .round(),
    ),
    waitForAudio: inner?.hasWaitForAudio() == true
        ? inner!.waitForAudio
        : defaults.waitForAudio,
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

abstract interface class ReviewerVideoMediaSource {
  Future<Stream<List<int>>?> readReviewerVideoMedia(String filename);
  void attachReviewerVideoRegistry(ReviewerVideoPlaybackRegistry registry);
}

/// Bury operation exposed by schedulers that can persist collection changes.
abstract interface class ReviewerCardBurySource {
  Future<void> buryReviewCard(Int64 cardId);
}

/// Collection-backed Reviewer actions that mutate current card or note state.
abstract interface class ReviewerCollectionActionSource {
  Future<void> suspendReviewCard(Int64 cardId);
  Future<void> suspendReviewNoteForCard(Int64 cardId);
  Future<void> toggleReviewMark(Int64 cardId);
  Future<void> setReviewFlag(Int64 cardId, PreviewerFlag flag);
  Future<void> toggleReviewFlag(Int64 cardId, PreviewerFlag flag);
  Future<void> undoReviewerAction(Int64 currentCardId);
  Future<void> redoReviewerAction(Int64 currentCardId);
}

/// Core's history can restore a card after the current review queue finishes.
abstract interface class ReviewerPostFinishHistorySource {
  bool get supportsPostFinishHistory;
}

/// A shared screen-facing session controller. The controller owns its
/// collection session and should be disposed when the Reviewer route closes.
abstract interface class ReviewerSessionController implements Listenable {
  ReviewSessionPhase get phase;
  String? get visibleContent;
  ReviewQueueState<Int64>? get current;
  Int64? get previousAnsweredCardId;
  bool get hasVisibleAnswerTimer;
  String get answerTimerText;
  ReviewTimeboxReached? get timeboxReached;
  Object? get error;
  bool get isBusy;
  bool get isAutoAdvanceEnabled;
  bool get hasAudioOnVisibleSide;
  bool get isPlayingAudio;
  Object? get audioError;
  Future<void> get audioPlaybackComplete;

  Future<void> start();
  Future<void> resumeFromCheckpoint(
    ReviewSessionCheckpoint checkpoint, {
    required String profileId,
  });
  Future<void> retry();
  Future<void> showAnswer();
  Future<void> answerCard(ReviewRating rating);
  Future<void> buryCard();
  Future<void> suspendCard();
  Future<void> suspendNote();
  Future<void> toggleMark();
  Future<void> setFlag(PreviewerFlag flag);
  Future<void> toggleFlag(PreviewerFlag flag);
  Future<void> undo();
  Future<void> redo();
  Future<String> toggleAutoAdvance({
    required String activatedMessage,
    required String deactivatedMessage,
  });
  void setAutoAdvanceReminderMessages({
    required String questionReminder,
    required String answerReminder,
  });
  void setAutoAdvanceFeedbackHandler(void Function(String message)? handler);
  void stopAutoAdvance();
  void setAutoAdvanceLifecycleActive(bool isActive);
  Future<void> replayAudio();
  Future<List<int>?> readVideoMedia(String filename);
  ReviewerVideoPlaybackRegistry get videoPlaybackRegistry;
  Future<void> playAudioLink(String url);
  void clearAudioError();
  Future<void> continueAfterTimebox();
  void pauseAnswerTimer();
  void resumeAnswerTimer();
  void clearError();
  void dispose();
}

abstract interface class ReviewerTypeAnswerSource {
  Future<String> compareTypedAnswer({
    required String question,
    required String provided,
  });
}

abstract interface class ReviewerAnswerRevealOverride {
  void setAnswerRevealOverride(Future<void> Function()? override);
  Future<void> revealAnswerWithoutOverride();
}

/// Collection-backed implementation shared by every Flutter target.
class ReviewSessionControllerAdapter extends ChangeNotifier
    implements ReviewerSessionController, ReviewerAnswerRevealOverride {
  ReviewSessionControllerAdapter(ReviewScheduler<Int64> scheduler)
    : _session = ReviewSession<Int64>(scheduler),
      _timerSource = scheduler is ReviewerAnswerTimerSource
          ? scheduler as ReviewerAnswerTimerSource
          : null,
      _audioSource = scheduler is ReviewerAudioSource
          ? scheduler as ReviewerAudioSource
          : null,
      _videoMediaSource = scheduler is ReviewerVideoMediaSource
          ? scheduler as ReviewerVideoMediaSource
          : null,
      _burySource = scheduler is ReviewerCardBurySource
          ? scheduler as ReviewerCardBurySource
          : null,
      _collectionActionSource = scheduler is ReviewerCollectionActionSource
          ? scheduler as ReviewerCollectionActionSource
          : null {
    _audioSource?.addListener(_onAudioChanged);
    _videoMediaSource?.attachReviewerVideoRegistry(_videoRegistry);
    _autoAdvance = AutoAdvance<Int64>(
      initialCard: Int64.ZERO,
      settingsAdapter: _AutoAdvanceSettingsAdapterWithNoInitialCard(
        scheduler is AutoAdvanceSettingsAdapter<Int64>
            ? scheduler as AutoAdvanceSettingsAdapter<Int64>
            : _DefaultAutoAdvanceSettingsAdapter(),
      ),
      listener: _onAutoAdvanceAction,
    );
  }

  final ReviewSession<Int64> _session;
  final ReviewerAnswerTimerSource? _timerSource;
  final ReviewerAudioSource? _audioSource;
  final ReviewerVideoMediaSource? _videoMediaSource;
  final ReviewerVideoPlaybackRegistry _videoRegistry =
      ReviewerVideoPlaybackRegistry();
  final ReviewerCardBurySource? _burySource;
  final ReviewerCollectionActionSource? _collectionActionSource;
  late final AutoAdvance<Int64> _autoAdvance;
  Int64? _autoAdvanceCardId;
  String _questionReminderMessage = '';
  String _answerReminderMessage = '';
  void Function(String message)? _autoAdvanceFeedbackHandler;
  bool _wasPlayingAudio = false;
  bool _drawing = false;
  void setDrawing(bool drawing) {
    if (_drawing == drawing) return;
    _drawing = drawing;
    _autoAdvanceLifecycleGeneration++;
    if (drawing) {
      stopAutoAdvance();
    } else {
      unawaited(_scheduleAutoAdvanceForVisibleSide().catchError((Object _) {}));
    }
  }

  bool _autoAdvanceLifecycleActive = true;
  int _autoAdvanceLifecycleGeneration = 0;
  Object? _error;
  ({ReviewRating rating, Int64 cardId})? _failedRating;
  bool get ratingPending => _failedRating != null;
  Future<void> Function()? _failedOperation;
  bool _busy = false;
  Int64? _previousAnsweredCardId;
  Int64? _removedHistoryCardId;
  Completer<void> _operationIdle = Completer<void>()..complete();
  bool _disposed = false;

  @override
  ReviewSessionPhase get phase => _session.phase;

  @override
  String? get visibleContent => _session.visibleContent;

  @override
  ReviewQueueState<Int64>? get current => _session.current;

  @override
  Int64? get previousAnsweredCardId => _previousAnsweredCardId;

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
  bool get isAutoAdvanceEnabled => _autoAdvance.isEnabled;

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
    if (_disposed) return;
    _syncAutoAdvanceCard();
    if (_session.phase == ReviewSessionPhase.question) {
      _audioSource?.onQuestionDisplayed();
      await _scheduleAutoAdvanceForVisibleSide();
    }
  });

  @override
  Future<void> resumeFromCheckpoint(
    ReviewSessionCheckpoint checkpoint, {
    required String profileId,
  }) => _perform(() async {
    await _session.resume(checkpoint, profileId: profileId);
    await _presentRestoredSide();
  });

  Future<void> _presentRestoredSide() async {
    if (_disposed) return;
    _syncAutoAdvanceCard();
    if (_session.phase == ReviewSessionPhase.answer) {
      _timerSource?.onReviewerAnswerShown();
      _audioSource?.onAnswerDisplayed();
      await _scheduleAutoAdvanceForVisibleSide();
    } else if (_session.phase == ReviewSessionPhase.question) {
      _audioSource?.onQuestionDisplayed();
      await _scheduleAutoAdvanceForVisibleSide();
    }
  }

  @override
  Future<void> retry() {
    final failedRating = _failedRating;
    if (failedRating != null &&
        failedRating.cardId == current?.schedulingSnapshot) {
      return _perform(() async {
        final answeredCardId =
            current?.schedulingSnapshot ?? _previousAnsweredCardId;
        try {
          await _session.answerCard(failedRating.rating);
          _previousAnsweredCardId = answeredCardId;
          if (_disposed) return;
          _failedRating = null;
          _syncAutoAdvanceCard();
          if (_session.phase == ReviewSessionPhase.question) {
            _audioSource?.onQuestionDisplayed();
            await _scheduleAutoAdvanceForVisibleSide();
          }
        } on Object {
          if (_session.current == null &&
              _session.phase == ReviewSessionPhase.loading) {
            _previousAnsweredCardId = answeredCardId;
            _failedRating = null;
          }
          rethrow;
        }
      }, retryRating: true);
    }
    final failedOperation = _failedOperation;
    if (failedOperation != null && phase != ReviewSessionPhase.loading) {
      return _perform(failedOperation);
    }
    return _perform(() async {
      await _session.retryCurrentQueueState();
      await _presentRestoredSide();
    });
  }

  @override
  Future<void> showAnswer() {
    final override = _answerRevealOverride;
    return override == null ? _showAnswerWithoutOverride() : override();
  }

  Future<void> _showAnswerWithoutOverride() => _perform(() async {
    await _session.showAnswer();
    _timerSource?.onReviewerAnswerShown();
    _audioSource?.onAnswerDisplayed();
    await _scheduleAutoAdvanceForVisibleSide();
  });

  Future<void> Function()? _answerRevealOverride;

  @override
  void setAnswerRevealOverride(Future<void> Function()? override) {
    _answerRevealOverride = override;
  }

  @override
  Future<void> revealAnswerWithoutOverride() => _showAnswerWithoutOverride();

  @override
  Future<void> answerCard(ReviewRating rating) => _perform(() async {
    final id = current?.schedulingSnapshot;
    if (id == null) return;
    _failedRating = (rating: rating, cardId: id);
    // Invalidate restoration before a write whose response may be lost.
    notifyListeners();
    final answeredCardId = current?.schedulingSnapshot;
    try {
      await _session.answerCard(rating);
      _previousAnsweredCardId = answeredCardId;
      _failedRating = null;
      _syncAutoAdvanceCard();
      if (_session.phase == ReviewSessionPhase.question) {
        _audioSource?.onQuestionDisplayed();
        await _scheduleAutoAdvanceForVisibleSide();
      }
    } on Object {
      // The collection write may succeed before fetching the next queue fails.
      // In that case the session has cleared its current card; retry the queue
      // read instead of submitting this rating a second time.
      if (_session.current == null &&
          _session.phase == ReviewSessionPhase.loading) {
        _previousAnsweredCardId = answeredCardId;
        _failedRating = null;
      }
      rethrow;
    }
  });

  @override
  Future<void> buryCard() => _perform(() async {
    final burySource = _burySource;
    if (burySource == null) {
      throw StateError('The active Reviewer scheduler cannot bury cards.');
    }
    await _session.performCurrentCardOperation(
      (state) => burySource.buryReviewCard(state.schedulingSnapshot),
    );
    _syncAutoAdvanceCard();
    if (_session.phase == ReviewSessionPhase.question) {
      _audioSource?.onQuestionDisplayed();
      await _scheduleAutoAdvanceForVisibleSide();
    }
  });

  @override
  Future<void> suspendCard() => _perform(() async {
    final source = _requireCollectionActionSource();
    await _session.performCurrentCardOperation(
      (state) => source.suspendReviewCard(state.schedulingSnapshot),
    );
    _syncAutoAdvanceCard();
    if (_session.phase == ReviewSessionPhase.question) {
      _audioSource?.onQuestionDisplayed();
      await _scheduleAutoAdvanceForVisibleSide();
    }
  });

  @override
  Future<void> suspendNote() => _perform(() async {
    final source = _requireCollectionActionSource();
    await _session.performCurrentCardOperation(
      (state) => source.suspendReviewNoteForCard(state.schedulingSnapshot),
    );
    _syncAutoAdvanceCard();
    if (_session.phase == ReviewSessionPhase.question) {
      _audioSource?.onQuestionDisplayed();
      await _scheduleAutoAdvanceForVisibleSide();
    }
  });

  @override
  Future<void> toggleMark() => _perform(() async {
    final cardId = current?.schedulingSnapshot;
    if (cardId == null) throw StateError('There is no current review card.');
    await _requireCollectionActionSource().toggleReviewMark(cardId);
  });

  @override
  Future<void> setFlag(PreviewerFlag flag) => _perform(() async {
    final cardId = current?.schedulingSnapshot;
    if (cardId == null) throw StateError('There is no current review card.');
    await _requireCollectionActionSource().setReviewFlag(cardId, flag);
  });

  @override
  Future<void> toggleFlag(PreviewerFlag flag) => _perform(() async {
    final cardId = current?.schedulingSnapshot;
    if (cardId == null) throw StateError('There is no current review card.');
    await _requireCollectionActionSource().toggleReviewFlag(cardId, flag);
  });

  @override
  Future<void> undo() => _perform(() async {
    final source = _requireCollectionActionSource();
    final finishedCardId = _finishedHistoryCardId;
    if (finishedCardId != null) {
      await source.undoReviewerAction(finishedCardId);
      _removedHistoryCardId = null;
      await _session.reloadAfterHistoryChange();
      await _refreshAfterHistoryChange();
      return;
    }
    var mutationCompleted = false;
    try {
      await _session.performCurrentCardOperation((state) async {
        await source.undoReviewerAction(state.schedulingSnapshot);
        mutationCompleted = true;
      });
    } on Object {
      if (mutationCompleted &&
          _session.current == null &&
          _session.phase == ReviewSessionPhase.loading) {
        _failedOperation = null;
      }
      rethrow;
    }
    await _refreshAfterHistoryChange();
  });

  @override
  Future<void> redo() => _perform(() async {
    final source = _requireCollectionActionSource();
    final finishedCardId = _finishedHistoryCardId;
    if (finishedCardId != null) {
      await source.redoReviewerAction(finishedCardId);
      await _session.reloadAfterHistoryChange();
      await _refreshAfterHistoryChange();
      return;
    }
    var mutationCompleted = false;
    try {
      await _session.performCurrentCardOperation((state) async {
        await source.redoReviewerAction(state.schedulingSnapshot);
        _removedHistoryCardId = state.schedulingSnapshot;
        mutationCompleted = true;
      });
    } on Object {
      if (mutationCompleted &&
          _session.current == null &&
          _session.phase == ReviewSessionPhase.loading) {
        _failedOperation = null;
      }
      rethrow;
    }
    await _refreshAfterHistoryChange();
  });

  Future<void> _refreshAfterHistoryChange() async {
    _syncAutoAdvanceCard();
    if (_session.phase == ReviewSessionPhase.question) {
      _audioSource?.onQuestionDisplayed();
      await _scheduleAutoAdvanceForVisibleSide();
    }
  }

  ReviewerCollectionActionSource _requireCollectionActionSource() =>
      _collectionActionSource ??
      (throw StateError('The active Reviewer scheduler cannot mutate cards.'));

  Future<void> get whenIdle => _operationIdle.future;

  bool get canUndoFinishedReview => _finishedHistoryCardId != null;

  Int64? get _finishedHistoryCardId => phase == ReviewSessionPhase.finished
      ? _removedHistoryCardId ?? _answeredHistoryCardId
      : null;

  Int64? get _answeredHistoryCardId =>
      _session.current == null &&
          _session.phase == ReviewSessionPhase.finished &&
          _collectionActionSource is ReviewerPostFinishHistorySource &&
          (_collectionActionSource as ReviewerPostFinishHistorySource)
              .supportsPostFinishHistory
      ? _previousAnsweredCardId
      : null;

  @override
  Future<String> toggleAutoAdvance({
    required String activatedMessage,
    required String deactivatedMessage,
  }) async {
    final lifecycleGeneration = _autoAdvanceLifecycleGeneration;
    try {
      final effects = planReviewerAutoAdvanceToggle(
        wasEnabled: _autoAdvance.isEnabled,
        activatedMessage: activatedMessage,
        deactivatedMessage: deactivatedMessage,
        shouldWaitForAudio: await _autoAdvance.shouldWaitForAudio(),
        isPlaying: isPlayingAudio,
        showingAnswer: phase == ReviewSessionPhase.answer,
      );
      String? feedback;
      for (final effect in effects) {
        switch (effect) {
          case SetAutoAdvanceEnabledEffect(:final enabled):
            _autoAdvance.isEnabled = enabled;
          case PublishAutoAdvanceEnabledEffect():
            if (!_disposed) notifyListeners();
          case PublishAutoAdvanceFeedbackEffect(:final message):
            feedback = message;
          case RequestAutoAdvanceScheduleEffect():
            await _scheduleAutoAdvanceForVisibleSide(
              lifecycleGeneration: lifecycleGeneration,
            );
        }
      }
      return feedback ?? '';
    } on Object catch (error) {
      _recordAutoAdvanceError(error);
      return '';
    }
  }

  @override
  void setAutoAdvanceReminderMessages({
    required String questionReminder,
    required String answerReminder,
  }) {
    _questionReminderMessage = questionReminder;
    _answerReminderMessage = answerReminder;
  }

  @override
  void setAutoAdvanceFeedbackHandler(void Function(String message)? handler) {
    _autoAdvanceFeedbackHandler = handler;
  }

  @override
  void stopAutoAdvance() => _autoAdvance.cancelQuestionAndAnswerActionJobs();

  @override
  void setAutoAdvanceLifecycleActive(bool isActive) {
    if (_autoAdvanceLifecycleActive == isActive) return;
    _autoAdvanceLifecycleGeneration++;
    _autoAdvanceLifecycleActive = isActive;
    if (!isActive) stopAutoAdvance();
  }

  @override
  Future<void> replayAudio() =>
      _audioSource?.replayVisibleSide(
        showingAnswer: _session.phase == ReviewSessionPhase.answer,
      ) ??
      Future<void>.value();

  @override
  ReviewerVideoPlaybackRegistry get videoPlaybackRegistry => _videoRegistry;

  @override
  Future<List<int>?> readVideoMedia(String filename) async {
    try {
      final stream = await _videoMediaSource?.readReviewerVideoMedia(filename);
      return await stream?.expand((chunk) => chunk).toList();
    } on Object {
      return null;
    }
  }

  @override
  Future<void> playAudioLink(String url) async {
    await _audioSource?.playAudioLink(url);
  }

  @override
  void clearAudioError() => _audioSource?.clearAudioError();

  void _onAudioChanged() {
    if (_disposed) return;
    notifyListeners();
    final isPlaying = isPlayingAudio;
    final playbackJustCompleted = _wasPlayingAudio && !isPlaying;
    _wasPlayingAudio = isPlaying;
    if (playbackJustCompleted && phase != ReviewSessionPhase.timeboxReached) {
      unawaited(_scheduleAutoAdvanceAfterAudio());
    }
  }

  Future<void> _scheduleAutoAdvanceAfterAudio() async {
    final lifecycleGeneration = _autoAdvanceLifecycleGeneration;
    try {
      if (!_isAutoAdvanceLifecycleGenerationCurrent(lifecycleGeneration)) {
        return;
      }
      final shouldWaitForAudio = await _autoAdvance.shouldWaitForAudio();
      if (!shouldWaitForAudio ||
          !_isAutoAdvanceLifecycleGenerationCurrent(lifecycleGeneration)) {
        return;
      }
      await _scheduleAutoAdvanceForVisibleSide(
        lifecycleGeneration: lifecycleGeneration,
      );
    } on Object catch (error) {
      _recordAutoAdvanceError(error);
    }
  }

  void _recordAutoAdvanceError(Object error) {
    if (_disposed) return;
    _error = error;
    _failedOperation = _retryAutoAdvanceSchedule;
    notifyListeners();
  }

  Future<void> _retryAutoAdvanceSchedule() async {
    final cardId = _session.current?.schedulingSnapshot;
    if (cardId == null) return;
    _autoAdvance.onCardChange(cardId);
    await _scheduleAutoAdvanceForVisibleSide();
  }

  void _syncAutoAdvanceCard() {
    final cardId = _session.current?.schedulingSnapshot;
    if (cardId == null) {
      _autoAdvance.cancelQuestionAndAnswerActionJobs();
      _autoAdvanceCardId = null;
      return;
    }
    if (_autoAdvanceCardId == cardId) return;
    _autoAdvanceCardId = cardId;
    _autoAdvance.onCardChange(cardId);
  }

  Future<void> _scheduleAutoAdvanceForVisibleSide({
    int? lifecycleGeneration,
  }) async {
    final generation = lifecycleGeneration ?? _autoAdvanceLifecycleGeneration;
    if (!_isAutoAdvanceLifecycleGenerationCurrent(generation)) return;
    final side = switch (phase) {
      ReviewSessionPhase.question => ReviewerAutoAdvanceSide.question,
      ReviewSessionPhase.answer => ReviewerAutoAdvanceSide.answer,
      _ => null,
    };
    if (side == null) return;
    try {
      final shouldWaitForAudio = await _autoAdvance.shouldWaitForAudio();
      if (!_isAutoAdvanceLifecycleGenerationCurrent(generation)) return;
      if (shouldWaitForAudio && isPlayingAudio) return;
      switch (side) {
        case ReviewerAutoAdvanceSide.question:
          await _autoAdvance.onShowQuestion();
        case ReviewerAutoAdvanceSide.answer:
          await _autoAdvance.onShowAnswer();
      }
    } on Object catch (error) {
      _recordAutoAdvanceError(error);
      rethrow;
    }
  }

  bool _isAutoAdvanceLifecycleGenerationCurrent(int generation) =>
      !_disposed &&
      !_drawing &&
      _autoAdvanceLifecycleActive &&
      _autoAdvanceLifecycleGeneration == generation;

  Future<void> _onAutoAdvanceAction(
    AutoAdvanceAction action,
    AutoAdvanceCancellation cancellation,
  ) async {
    try {
      if (await _autoAdvance.shouldWaitForAudio()) {
        while (isPlayingAudio) {
          await Future.any<void>([
            audioPlaybackComplete,
            cancellation.whenCancelled,
          ]);
          if (cancellation.isCancelled) return;
        }
      }
      if (cancellation.isCancelled || _disposed) return;
      while (_busy) {
        await Future.any<void>([
          _operationIdle.future,
          cancellation.whenCancelled,
        ]);
        if (cancellation.isCancelled || _disposed) return;
      }
      final directive = reviewerAutoAdvanceDirective(
        action,
        questionReminderText: _questionReminderMessage,
        answerReminderText: _answerReminderMessage,
      );
      switch (directive) {
        case ReviewerAutoAdvanceFeedback(:final message):
          _autoAdvanceFeedbackHandler?.call(message);
        case ReviewerAutoAdvanceCommand(:final command):
          switch (command) {
            case ViewerCommand.SHOW_ANSWER:
              await showAnswer();
            case ViewerCommand.ANSWER_AGAIN:
              await answerCard(ReviewRating.again);
            case ViewerCommand.ANSWER_HARD:
              await answerCard(ReviewRating.hard);
            case ViewerCommand.ANSWER_GOOD:
              await answerCard(ReviewRating.good);
            case ViewerCommand.BURY_CARD:
              await buryCard();
            default:
              break;
          }
      }
    } on Object catch (error) {
      if (cancellation.isCancelled) return;
      _recordAutoAdvanceError(error);
    }
  }

  @override
  Future<void> continueAfterTimebox() => _perform(() async {
    await _session.continueAfterTimebox();
    _syncAutoAdvanceCard();
    if (_session.phase == ReviewSessionPhase.question) {
      _audioSource?.onQuestionDisplayed();
      await _scheduleAutoAdvanceForVisibleSide();
    }
  });

  @override
  void pauseAnswerTimer() => _timerSource?.pauseAnswerTimer();

  @override
  void resumeAnswerTimer() => _timerSource?.resumeAnswerTimer();

  @override
  void clearError() {
    if (_error == null || _disposed) return;
    _error = null;
    _failedOperation = null;
    notifyListeners();
  }

  Future<void> _perform(
    Future<void> Function() action, {
    bool retryRating = false,
  }) async {
    if (_busy || _disposed || (ratingPending && !retryRating)) return;
    _busy = true;
    _operationIdle = Completer<void>();
    _error = null;
    _failedOperation = null;
    notifyListeners();
    try {
      await action();
    } on Object catch (error) {
      _error = error;
      _failedOperation ??= action;
    } finally {
      // A removal can finish loading through retry as well as the initial
      // operation. Only the immediately finished queue owns that undo ID.
      if (current != null) _removedHistoryCardId = null;
      if (_failedRating?.cardId != current?.schedulingSnapshot) {
        _failedRating = null;
      }
      _busy = false;
      if (!_operationIdle.isCompleted) _operationIdle.complete();
      if (_disposed) {
        // A queue read may finish after the route closes and create its timer
        // after dispose() already released the previous card's timer.
        _timerSource?.disposeAnswerTimer();
      } else {
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    setAutoAdvanceLifecycleActive(false);
    _autoAdvance.cancelQuestionAndAnswerActionJobs();
    _audioSource?.removeListener(_onAudioChanged);
    _timerSource?.disposeAnswerTimer();
    unawaited(_audioSource?.disposeAudio());
    _videoRegistry.dispose();
    super.dispose();
  }
}

/// Collection-backed implementation shared by every Flutter target.
final class CollectionReviewerSessionController
    extends ReviewSessionControllerAdapter
    implements ReviewerTypeAnswerSource {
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
       ) {
    // Bind only whiteboard export identity at actual controller admission.
    // Existing scheduling and collection-action ownership semantics stay intact.
    final lifecycle = collections.pendingCollectionLifecycle;
    final epoch = collections.sqliteViewEpoch;
    final profile = collections.openProfileId;
    final storage = collections.storage;
    final backend = collections.coreBackend;
    bool ready() => backend != null
        ? collections.coreReadOnlyViewReady
        : collections.sqliteViewReady &&
              !collections.sqliteViewTransitionPending;
    final admitted = profile != null && ownsOpenCollection && ready();
    _whiteboardExportOwner = () =>
        admitted &&
        !_disposed &&
        ownsOpenCollection &&
        ready() &&
        collections.openProfileId == profile &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.storage, storage) &&
        identical(collections.coreBackend, backend) &&
        (backend != null || identical(collections.sqliteViewEpoch, epoch));

    // Link navigation is a separate read-only capability bound at actual
    // session construction, never reauthorized by mounting an old reviewer.
    final core = collections.coreOwnsCollection;
    final advisoryEpoch = collections.coreAdvisoryEpoch;
    bool linkReady() => core
        ? backend != null &&
              collections.coreAdvisoryReady &&
              identical(collections.coreAdvisoryEpoch, advisoryEpoch)
        : storage != null &&
              backend == null &&
              collections.sqliteViewReady &&
              !collections.sqliteViewTransitionPending &&
              identical(collections.sqliteViewEpoch, epoch);
    final linkAdmitted = profile != null && ownsOpenCollection && linkReady();
    _linkNavigationOwner = (visibleProfile) =>
        linkAdmitted &&
        !_disposed &&
        visibleProfile == profile?.value &&
        ownsOpenCollection &&
        collections.coreOwnsCollection == core &&
        collections.openProfileId == profile &&
        identical(collections.pendingCollectionLifecycle, lifecycle) &&
        identical(collections.storage, storage) &&
        identical(collections.coreBackend, backend) &&
        linkReady();
    linkNavigationOwnerChanges = core
        ? collections.coreAdvisoryChanges
        : collections.sqliteViewChanges;
  }

  late final bool Function(String?) _linkNavigationOwner;
  late final Stream<Object> linkNavigationOwnerChanges;

  bool isLinkNavigationOwnerCurrent(String? visibleProfile) =>
      _linkNavigationOwner(visibleProfile);

  late final bool Function() _whiteboardExportOwner;
  bool get isWhiteboardExportOwnerCurrent => _whiteboardExportOwner();

  bool get ownsOpenCollection =>
      (_session.scheduler as _CollectionReviewScheduler).ownsOpenCollection;

  final CollectionRuntime collections;
  final Int64 deckId;

  @visibleForTesting
  int get elapsedReviewMilliseconds =>
      _timerSource?.answerTimerElapsedMilliseconds ?? 0;

  Future<void> Function()? _pendingEditRestore;

  @override
  Future<void> retry() {
    final restore = _pendingEditRestore;
    return restore == null ? super.retry() : _perform(restore);
  }

  @override
  Future<void> continueAfterTimebox() {
    final restore = _pendingEditRestore;
    if (restore == null) return super.continueAfterTimebox();
    return _perform(() async {
      await _session.continueAfterTimebox();
      await restore();
    });
  }

  Future<void> editCurrent(
    Future<bool> Function(Int64) edit, {
    Future<void> Function()? refreshInput,
    Future<void> Function()? flushEdit,
    bool rebuildQueue = false,
    bool Function()? canUndoRemoval,
  }) => _perform(() async {
    final id = current?.schedulingSnapshot;
    if (id == null) return;
    final profile = collections.openProfileId;
    final wasAnswer = phase == ReviewSessionPhase.answer;
    stopAutoAdvance();
    _timerSource?.pauseAnswerTimer();
    try {
      final saved = await edit(id);
      if (_disposed ||
          collections.openProfileId != profile ||
          current?.schedulingSnapshot != id) {
        return;
      }
      if (!saved) {
        await _scheduleAutoAdvanceForVisibleSide();
        return;
      }
      final scheduler = _session.scheduler as _CollectionReviewScheduler;
      final paused = scheduler._cardTimer;
      if (rebuildQueue) {
        // Detach the paused timer before invalidation stops cached timers.
        scheduler._cardTimer = null;
        if (canUndoRemoval?.call() == true) _removedHistoryCardId = id;
        // The browser can remove, move or suspend any number of cards.
        scheduler._resetQueueAfterHistoryChange(id);
        scheduler._lastState = null;
      } else {
        scheduler.revisit(id, flushEdit);
      }
      // Retry the read only. The editor has already committed its changes.
      Future<void> restore() async {
        if (_disposed || profile != collections.openProfileId) {
          throw StateError('Review profile changed');
        }
        if (phase == ReviewSessionPhase.loading) {
          await _session.retryCurrentQueueState();
        }
        if (phase == ReviewSessionPhase.timeboxReached) return;
        if (current?.schedulingSnapshot == id) {
          if (!identical(scheduler._cardTimer, paused)) {
            scheduler._cardTimer?.stop();
            scheduler._cardTimer = paused;
          }
          await refreshInput?.call();
          if (wasAnswer && phase == ReviewSessionPhase.question) {
            await _session.showAnswer();
          }
        }
        _pendingEditRestore = null;
        if (!_disposed) _timerSource?.resumeAnswerTimer();
        await _presentRestoredSide();
      }

      _pendingEditRestore = restore;
      await _session.reloadAfterHistoryChange();
      await restore();
    } finally {
      if (!_disposed && _pendingEditRestore == null) {
        _timerSource?.resumeAnswerTimer();
      }
    }
  });

  @override
  bool get canUndoFinishedReview =>
      ownsOpenCollection && super.canUndoFinishedReview;

  bool get canUndoFinishedRemoval =>
      ownsOpenCollection &&
      phase == ReviewSessionPhase.finished &&
      _removedHistoryCardId != null;

  Future<void> changeReviewCard({
    bool resetProgress = false,
    required bool delete,
    required bool Function() isCurrent,
    required Future<int?> Function(int count) confirm,
    required void Function(BrowserSchedulingLimit limitation) unsupported,
  }) {
    final id = current?.schedulingSnapshot;
    final storage = collections.storage;
    bool valid() =>
        !_disposed &&
        ownsOpenCollection &&
        isCurrent() &&
        current?.schedulingSnapshot == id;
    return _perform(() async {
      if (id == null || !valid()) return;
      stopAutoAdvance();
      _timerSource?.pauseAnswerTimer();
      final scheduler = _session.scheduler as _CollectionReviewScheduler;
      try {
        final browser = CollectionCardBrowserController(collections);
        var committed = false;
        final plan = await browser.prepareReviewChange(
          id,
          reset: resetProgress,
          onCommitted: (_) => committed = true,
          delete: delete,
          current: valid,
        );
        if (!valid()) return;
        if (scheduler._displayRevision != plan.revision) {
          // Do not offer destruction of a newer revision than the one shown.
          scheduler._resetQueueAfterHistoryChange(id);
          scheduler._lastState = null;
          await _session.reloadAfterHistoryChange();
          await _refreshAfterHistoryChange();
          return;
        }
        final days = await confirm(plan.affected.length);
        if (days == null || !valid()) return;
        void reset() {
          scheduler._clearPendingReviewerWriteRetries();
          scheduler._resetQueueAfterCurrentCard(
            id,
            removedCardIds: plan.affected,
          );
          if (!delete && days == 0) {
            // Due today can still be at the head. A removal cursor would
            // incorrectly finish a one-card queue instead of presenting it.
            scheduler._queueResumeCardId = null;
            scheduler._queueResumeIndex = null;
            scheduler._queuePresentedCardIds = null;
            scheduler._queueResumeSuccessorIds = const [];
          }
          scheduler._lastState = null;
          _removedHistoryCardId = id;
        }

        await _session.performCurrentCardOperation((state) async {
          if (!valid() || state.schedulingSnapshot != id) {
            throw StateError('Review card changed');
          }
          try {
            await plan.apply(days);
          } catch (_) {
            if (storage != null && committed && valid()) {
              // SQLite commits before the Web driver flushes. Never repeat
              // deletion or write a second manual log when retrying that flush.
              _failedOperation = () async {
                if (!valid()) return;
                await storage.flushPendingWrites();
                if (!valid()) return;
                reset();
                if (_autoAdvanceLifecycleActive) {
                  _timerSource?.resumeAnswerTimer();
                }
                await _session.reloadAfterHistoryChange();
                await _refreshAfterHistoryChange();
              };
            }
            rethrow;
          }
          reset();
        });
        await _refreshAfterHistoryChange();
      } on BrowserSchedulingLimit catch (limit) {
        unsupported(limit);
      } finally {
        if (!_disposed &&
            _failedOperation == null &&
            _autoAdvanceLifecycleActive) {
          _timerSource?.resumeAnswerTimer();
          if (valid()) await _scheduleAutoAdvanceForVisibleSide();
        }
      }
    });
  }

  Future<void> buryNote() => _perform(() async {
    final id = current?.schedulingSnapshot;
    if (id == null) return;
    final scheduler = _session.scheduler as _CollectionReviewScheduler;
    await _session.performCurrentCardOperation((state) async {
      await scheduler._changeNoteQueue(state.schedulingSnapshot, bury: true);
      _removedHistoryCardId = id;
    });

    await _refreshAfterHistoryChange();
  });

  @override
  Future<String> compareTypedAnswer({
    required String question,
    required String provided,
  }) async {
    final state = current;
    if (state == null) {
      throw StateError('The active review collection is unavailable.');
    }
    final declaration = typeAnswerDeclarationForQuestion(question, 0);
    if (declaration == null) {
      throw StateError('The current card has no type-answer field.');
    }
    if (collections.coreOwnsCollection) {
      return collections.compareCoreTypeAnswerField(
        cardId: state.card.id,
        fieldName: declaration.modifiers.fieldName,
        provided: provided,
        combining: declaration.modifiers.combining,
        cloze: declaration.modifiers.cloze,
      );
    }

    final storage = collections.storage;
    if (storage == null) {
      throw StateError('The active review collection is unavailable.');
    }
    final card = await storage.getCard(Int64(state.card.id));
    if (card == null) throw StateError('The current card is unavailable.');
    final note = await storage.getNote(card.noteId);
    if (note == null) throw StateError('The current note is unavailable.');
    final notetypes = await storage.getNotetypesByIds([
      models.NotetypeId(note.notetypeId),
    ]);
    if (notetypes.isEmpty) {
      throw StateError('The current note type is unavailable.');
    }
    final notetype = notetypes.single;
    final field = notetype.fields
        .where((field) => field.name == declaration.modifiers.fieldName)
        .firstOrNull;
    final fieldOrdinal = field?.ord;
    if (field == null ||
        fieldOrdinal == null ||
        fieldOrdinal < 0 ||
        fieldOrdinal >= note.fields.length) {
      throw StateError('The type-answer field is unavailable.');
    }
    final rawExpected = note.fields[fieldOrdinal];
    final clozeIndex = declaration.modifiers.cloze ? card.templateIdx + 1 : 0;
    final expected = clozeIndex == 0
        ? rawExpected
        : typeAnswerContentForCloze(rawExpected, clozeIndex) ?? '';
    return compareSqliteTypedAnswer(
      expected,
      provided,
      combining: declaration.modifiers.combining,
    );
  }
}


final class _ReviewerAudioNotifier extends ChangeNotifier {
  void emit() => notifyListeners();
}

final class _DefaultAutoAdvanceSettingsAdapter
    implements AutoAdvanceSettingsAdapter<Int64> {
  const _DefaultAutoAdvanceSettingsAdapter();

  @override
  Future<AutoAdvanceSettings> loadForCard(Int64 card) async =>
      const AutoAdvanceSettings(
        questionAction: QuestionAction.showAnswer,
        answerAction: AnswerAction.buryCard,
        durationToShowQuestionFor: Duration.zero,
        durationToShowAnswerFor: Duration.zero,
        waitForAudio: true,
      );
}

final class _AutoAdvanceSettingsAdapterWithNoInitialCard
    implements AutoAdvanceSettingsAdapter<Int64> {
  const _AutoAdvanceSettingsAdapterWithNoInitialCard(this.delegate);

  final AutoAdvanceSettingsAdapter<Int64> delegate;

  @override
  Future<AutoAdvanceSettings> loadForCard(Int64 card) => card == Int64.ZERO
      ? const _DefaultAutoAdvanceSettingsAdapter().loadForCard(card)
      : delegate.loadForCard(card);
}

final class _CollectionReviewScheduler
    implements
        ReviewScheduler<Int64>,
        ReviewerAnswerTimerSource,
        ReviewerAudioSource,
        ReviewerVideoMediaSource,
        AutoAdvanceSettingsAdapter<Int64>,
        ReviewerCardBurySource,
        ReviewerCollectionActionSource,
        ReviewerPostFinishHistorySource {
  _CollectionReviewScheduler(
    this.collections,
    this.deckId, {
    int Function()? timeboxTimeNowMilliseconds,
    ReviewerAudioPlayer? audioPlayer,
  }) : _owner = collections.coreBackend ?? collections.storage,
       _profile = collections.openProfileId,
       _providedTimeboxTimeNowMilliseconds = timeboxTimeNowMilliseconds,
       _audioPlayback = ReviewerAudioPlayback(
         audioPlayer ?? AudioplayersReviewerAudioPlayer(),
       ) {
    _audioPlayback.addListener(_audioNotifier.emit);
  }

  // Card IDs are collection-local. A stale screen can display an ID that
  // also exists in a newly opened profile, even before a dialog is shown.
  final Object? _owner;
  final Object? _profile;
  bool get ownsOpenCollection =>
      _owner != null &&
      _profile == collections.openProfileId &&
      identical(_owner, collections.coreBackend ?? collections.storage);

  final CollectionRuntime collections;
  final Int64 deckId;

  @override
  bool get supportsPostFinishHistory {
    if (!ownsOpenCollection) return false;
    if (collections.coreOwnsCollection) return true;
    final storage = collections.storage!;
    return storage.canUndoCollectionOperation &&
        _lastAnswerGeneration == storage.collectionUndoGeneration;
  }

  int? _lastAnswerGeneration;
  final Stopwatch _monotonicClock = Stopwatch()..start();
  final int Function()? _providedTimeboxTimeNowMilliseconds;
  final ReviewerAudioPlayback _audioPlayback;
  final _ReviewerAudioNotifier _audioNotifier = _ReviewerAudioNotifier();
  ReviewerVideoPlaybackRegistry? _videoRegistry;

  @override
  void attachReviewerVideoRegistry(ReviewerVideoPlaybackRegistry registry) {
    _videoRegistry = registry;
  }

  @override
  Future<Stream<List<int>>?> readReviewerVideoMedia(String filename) =>
      collections.coreOwnsCollection
      ? collections.readCoreMedia(filename)
      : _storage.readMedia(filename);
  int _activeMilliseconds = 0;
  int? _timeboxClockStartedAt;
  int _answersRecorded = 0;
  bool _timeboxStarted = false;
  int? _coreTimeboxSeconds;
  late final ReviewTimeboxTracker _timeboxTracker = ReviewTimeboxTracker(
    intTimeSeconds: () => _activeTimeMilliseconds() ~/ 1000,
    timeboxSeconds: () => collections.coreOwnsCollection
        ? _coreTimeboxSeconds ?? 0
        : switch (_storage.readCollectionConfig('timeLim')) {
            final int seconds when seconds >= 0 => seconds,
            _ => _storage.readLegacyCollectionConfigInt('timeLim') ?? 0,
          },
    numberOfAnswersRecorded: () => _answersRecorded,
  );
  CollectionReviewQueue? _queue;
  scheduler.QueuedCards? _coreQueue;
  final Map<Int64, scheduler.QueuedCards_QueuedCard> _coreQueueEntries = {};
  final Set<Int64> _corePresentedCardIds = {};
  final Map<Int64, ({models.Deck deck, models.DeckConfig config})>
  _coreDeckSettings = {};
  List<({Int64 id, ReviewQueueKind kind})> _cards = const [];
  int _nextIndex = 0;
  Int64? _queueResumeCardId;
  int? _queueResumeIndex;
  Set<Int64>? _queuePresentedCardIds;
  List<Int64> _queueResumeSuccessorIds = const [];
  ReviewerAnswerTimer? _cardTimer;
  bool _pendingBury = false;
  final Map<Int64, List<Int64>> _pendingReviewerSuspensions = {};
  final Map<Int64, bool> _pendingReviewerMarkFlushes = {};
  ({Int64 cardId, int repsBefore})? _pendingCoreAnswer;
  Int64? _committedLocalAnswer;
  final Map<
    Int64,
    ({PreviewerFlag requested, bool toggle, PreviewerFlag target})
  >
  _pendingReviewerFlagFlushes = {};
  bool _stopTimerOnAnswer = false;
  bool _lifecyclePaused = false;
  ReviewerCardAudioContent? _questionAudio;
  ReviewerCardAudioContent? _answerAudio;
  bool _autoplayAudio = true;
  bool _replayQuestionOnAnswer = true;

  void _clearPendingReviewerWriteRetries({bool clearSuspensions = true}) {
    if (clearSuspensions) _pendingReviewerSuspensions.clear();
    _pendingReviewerMarkFlushes.clear();
    _pendingReviewerFlagFlushes.clear();
  }

  @override
  bool get isPlayingAudio => _audioPlayback.isPlaying;

  @override
  bool hasAudioOnSide({required bool showingAnswer}) =>
      (_showingMediaContent(showingAnswer)?.mediaItems.isNotEmpty ?? false) ||
      (showingAnswer &&
          _replayQuestionOnAnswer &&
          (_questionAudio?.mediaItems.any(
                (item) => item is! ReviewerVideoMediaItem,
              ) ??
              false));

  ReviewerCardAudioContent? _showingMediaContent(bool showingAnswer) =>
      showingAnswer ? _answerAudio : _questionAudio;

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
      _audioPlayback.playMediaItems(
        _autoplayAudio ? _questionAudio?.mediaItems ?? const [] : const [],
        _questionAudio?.tracks ?? const [],
        speechClips: _questionAudio?.speechClips ?? const [],
        playVideo: _videoRegistry?.play,
      ),
    );
  }

  @override
  void onAnswerDisplayed() {
    unawaited(
      _audioPlayback.playMediaItems(
        _autoplayAudio ? _answerAudio?.mediaItems ?? const [] : const [],
        _answerAudio?.tracks ?? const [],
        speechClips: _answerAudio?.speechClips ?? const [],
        playVideo: _videoRegistry?.play,
      ),
    );
  }

  @override
  Future<void> replayVisibleSide({required bool showingAnswer}) =>
      _audioPlayback.playMediaItems(
        reviewerReplayMediaItems(
          question: _questionAudio,
          answer: _answerAudio,
          showingAnswer: showingAnswer,
          replayQuestionOnAnswer: _replayQuestionOnAnswer,
        ),
        reviewerReplayAudioTracks(
          question: _questionAudio?.tracks ?? const [],
          answer: _answerAudio?.tracks ?? const [],
          showingAnswer: showingAnswer,
          replayQuestionOnAnswer: _replayQuestionOnAnswer,
        ),
        speechClips: reviewerReplaySpeechClips(
          question: _questionAudio,
          answer: _answerAudio,
          showingAnswer: showingAnswer,
          replayQuestionOnAnswer: _replayQuestionOnAnswer,
        ),
        playVideo: _videoRegistry?.play,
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
    if (!ownsOpenCollection || storage == null || !collections.isInitialized) {
      throw StateError(collections.sqliteStorageUnavailableMessage);
    }
    return storage;
  }

  // currentQueueState advances the cursor when presenting a card.
  Future<void> Function()? _flushBeforeRead;
  void revisit(Int64 id, Future<void> Function()? flushEdit) {
    if (_nextIndex < 1 || _cards[_nextIndex - 1].id != id) {
      throw StateError('Review card changed during editing');
    }
    _flushBeforeRead = flushEdit;
    _nextIndex--;
  }

  @override
  Future<ReviewQueueState<Int64>?> currentQueueState() async {
    // Flush before publishing the next presentation. A failure leaves the
    // session loading and retryable, without exposing a half-restored card.
    if (_flushBeforeRead case final flush?) {
      await flush();
      _flushBeforeRead = null;
    }
    if (collections.coreOwnsCollection) await _loadCoreTimeboxIfNeeded();
    _startTimeboxIfNeeded();
    if (collections.coreOwnsCollection) {
      return _currentCoreQueueState();
    }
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
    final sides = const models.BrowserCardTemplateRenderer().renderStudy(
      frontSideContent: (q) => reviewerFrontSideContent(
        q,
        css: notetype.config.css,
        ordinal: card.templateIdx,
      ),
      note: note,
      card: card,
      notetype: notetype,
      deckName: storage.decks.getDeck(homeDeckId)?.name ?? '(Deck)',
    );
    if (!sides.isAvailable) {
      throw StateError('The card template could not be rendered (${sides.unavailableReason}).');
    }
    final questionAudio = await prepareReviewerCardAudio(
      sides.questionHtml!,
      cardIdentity: selected.id.toString(),
      side: ReviewerAudioSide.question,
      readMedia: storage.readMedia,
      prepareHintLinks: true,
      clozeReplacement: reviewerClozeReplacementFromHtml(sides.questionHtml!),
    );
    final answerAudio = await prepareReviewerCardAudio(
      sides.answerHtml!,
      cardIdentity: selected.id.toString(),
      side: ReviewerAudioSide.answer,
      readMedia: storage.readMedia,
      prepareHintLinks: true,
      clozeReplacement: reviewerClozeReplacementFromHtml(sides.answerHtml!),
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
    _displayRevision = CollectionCardBrowserController.reviewRevision(
      card.toProto(),
      note.toProto(),
    );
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

  Future<void> _loadCoreTimeboxIfNeeded() async {
    if (_coreTimeboxSeconds != null) return;
    final preferences = await _withCoreServices(
      (services) => services.getPreferences(),
    );
    _coreTimeboxSeconds = preferences.reviewing.timeLimitSecs;
  }

  Future<ReviewQueueState<Int64>?> _currentCoreQueueState() async {
    final queue = await _loadCoreQueueIfNeeded();
    if (_nextIndex >= _cards.length) return null;
    final selected = _cards[_nextIndex];
    final entry = _coreQueueEntries[selected.id];
    if (entry == null || !entry.hasCard() || !entry.hasStates()) {
      throw StateError('The Core review queue returned an incomplete card.');
    }
    final card = models.Card.fromProto(entry.card);
    final deckSettings = await _coreDeckSettingsForCard(card);
    final displayedNote = await _withCoreServices(
      (services) => services.getNote(card.noteId),
    );
    final rendered = await _withCoreServices(
      (services) => services.renderExistingCard(
        card_rendering.RenderExistingCardRequest(cardId: selected.id),
      ),
    );
    final sides = coreStudySides(
      rendered.questionNodes,
      rendered.answerNodes,
      css: rendered.css,
      ordinal: card.templateIdx,
    );
    String wrap(String html) => models.BrowserCardTemplateRenderer.studyHtml(
      html,
      rendered.css,
      card.templateIdx,
    );
    final question = wrap(sides.question);
    final answer = wrap(sides.answer);
    final questionAudio = await prepareReviewerCardAudio(
      question,
      cardIdentity: selected.id.toString(),
      side: ReviewerAudioSide.question,
      readMedia: collections.readCoreMedia,
      prepareHintLinks: true,
      clozeReplacement: reviewerClozeReplacementFromHtml(question),
    );
    final answerAudio = await prepareReviewerCardAudio(
      answer,
      cardIdentity: selected.id.toString(),
      side: ReviewerAudioSide.answer,
      readMedia: collections.readCoreMedia,
      prepareHintLinks: true,
      clozeReplacement: reviewerClozeReplacementFromHtml(answer),
    );
    configureCardAudio(
      question: questionAudio,
      answer: answerAudio,
      autoplay: !deckSettings.config.inner.disableAutoplay,
      replayQuestionOnAnswer:
          !deckSettings.config.inner.skipQuestionWhenReplayingAnswer,
    );
    final state = ReviewQueueState<Int64>(
      card: ReviewCard(
        id: selected.id.toInt(),
        questionHtml: questionAudio.html,
        answerHtml: answerAudio.html,
      ),
      schedulingSnapshot: selected.id,
      counts: ReviewQueueCounts(
        newCount: queue.newCount,
        learnCount: queue.learningCount,
        reviewCount: queue.reviewCount,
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
    _corePresentedCardIds.add(selected.id);
    _displayRevision = CollectionCardBrowserController.reviewRevision(
      entry.card,
      displayedNote,
    );
    _lastState = state;
    final timerConfiguration = reviewerAnswerTimerConfigurationForCard(
      card,
      deckForId: (id) => id == deckSettings.deck.id ? deckSettings.deck : null,
      configForId: (id) =>
          id == deckSettings.config.id ? deckSettings.config : null,
    );
    _stopTimerOnAnswer = timerConfiguration.stopTimerOnAnswer;
    _cardTimer = ReviewerAnswerTimer()..configure(timerConfiguration);
    if (_lifecyclePaused) _cardTimer!.pause();
    return state;
  }

  Future<scheduler.QueuedCards> _loadCoreQueueIfNeeded() async {
    final existing = _coreQueue;
    if (existing != null) return existing;
    final presentedCardIds = _queuePresentedCardIds;
    // Normal study asks Core for its head card only. History reloads request
    // enough cards to skip IDs already presented in this session; this API has
    // no pagination token for a smaller offset-based read.
    final fetchLimit = presentedCardIds == null
        ? 1
        : math.min(0xffffffff, presentedCardIds.length + 1).toInt();
    final queue = await _withCoreServices(
      (services) => services.getQueuedCards(
        scheduler.GetQueuedCardsRequest(fetchLimit: fetchLimit),
      ),
    );
    _coreQueue = queue;
    _coreQueueEntries
      ..clear()
      ..addEntries(queue.cards.map((entry) => MapEntry(entry.card.id, entry)));
    _cards = [
      for (final entry in queue.cards)
        (
          id: entry.card.id,
          kind: switch (entry.queue) {
            scheduler.QueuedCards_Queue.NEW => ReviewQueueKind.newCards,
            scheduler.QueuedCards_Queue.LEARNING => ReviewQueueKind.learning,
            scheduler.QueuedCards_Queue.REVIEW => ReviewQueueKind.review,
            _ => throw StateError('Core returned an unknown review queue.'),
          },
        ),
    ];
    final resumeCardId = _queueResumeCardId;
    if (resumeCardId != null) {
      final presented = _queuePresentedCardIds;
      _nextIndex = presented != null
          ? reviewerQueueResumeIndexAfterHistoryChange(
              queuedCardIds: _cards.map((card) => card.id).toList(),
              presentedCardIds: presented,
              currentCardId: resumeCardId,
              fallbackIndex: _queueResumeIndex ?? 0,
            )
          : _resumeIndexAfterCurrent(resumeCardId, _queueResumeIndex);
      _queueResumeCardId = null;
      _queueResumeIndex = null;
      _queuePresentedCardIds = null;
    }
    return queue;
  }

  Future<T> _withCoreServices<T>(
    Future<T> Function(CoreCollectionServices services) action,
  ) => collections.withCoreCollection((backend, _) {
    if (!ownsOpenCollection || !identical(_owner, backend)) {
      throw StateError('Review collection changed');
    }
    return action(
      CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      ),
    );
  });

  Future<({models.Deck deck, models.DeckConfig config})>
  _coreDeckSettingsForCard(models.Card card) async {
    final homeDeckId = card.originalDeckId == Int64.ZERO
        ? card.deckId
        : card.originalDeckId;
    final cached = _coreDeckSettings[homeDeckId];
    if (cached != null) return cached;
    final settings = await _withCoreServices((services) async {
      final deckProto = await services.getDeck(homeDeckId);
      if (!deckProto.hasNormal()) {
        throw StateError('review card home deck is not a normal deck.');
      }
      final configProto = await services.getDeckConfig(
        deckProto.normal.configId,
      );
      return (
        deck: models.Deck.fromProto(deckProto),
        config: models.DeckConfig.fromProto(configProto),
      );
    });
    _coreDeckSettings[homeDeckId] = settings;
    return settings;
  }

  @override
  Future<ReviewQueueState<Int64>?> waitForCurrentCardStateMutation() async =>
      _lastState;
  (Object, Object)? _displayRevision;
  ReviewQueueState<Int64>? _lastState;

  @override
  Future<AutoAdvanceSettings> loadForCard(Int64 cardId) async {
    if (collections.coreOwnsCollection) {
      final entry = _coreQueueEntries[cardId];
      if (entry == null || !entry.hasCard()) {
        throw StateError('The active Core review card is unavailable.');
      }
      final card = models.Card.fromProto(entry.card);
      final settings = await _coreDeckSettingsForCard(card);
      return reviewerAutoAdvanceSettingsForCard(
        card,
        deckForId: (id) => id == settings.deck.id ? settings.deck : null,
        configForId: (id) => id == settings.config.id ? settings.config : null,
      );
    }
    final storage = _storage;
    final card = await storage.getCard(cardId);
    if (card == null) {
      throw StateError('review card no longer exists: $cardId');
    }
    return reviewerAutoAdvanceSettingsForCard(
      card,
      deckForId: storage.decks.getDeck,
      configForId: storage.deckConfigs.getDeckConfig,
    );
  }

  @override
  Future<void> buryReviewCard(Int64 cardId) async {
    if (collections.coreOwnsCollection) {
      final result = await _withCoreServices(
        (services) => services.buryOrSuspendCards(
          scheduler.BuryOrSuspendCardsRequest(
            cardIds: [cardId],
            mode: scheduler.BuryOrSuspendCardsRequest_Mode.BURY_USER,
          ),
        ),
      );
      if (result.count > 0) {
        _clearPendingReviewerWriteRetries();
      }
      _resetQueueAfterCurrentCard(cardId, removedCardIds: {cardId});
      _lastState = null;
      return;
    }
    final storage = _storage;
    models.Card? before;
    models.Card? after;
    Int64? modifiedAtBefore;
    final modifiedAt = Int64(DateTime.now().toUtc().millisecondsSinceEpoch);
    final committed = await storage.runUndoableCollectionOperation(
      label: 'Bury card',
      operation: CollectionUndoOperation.buryCards,
      prepare: () async {
        final card = await storage.getCard(cardId);
        if (card == null) {
          throw StateError('review card no longer exists: $cardId');
        }
        if (card.queue == models.CardQueue.suspended ||
            card.queue == models.CardQueue.userBuried ||
            card.queue == models.CardQueue.schedBuried) {
          return false;
        }
        before = card;
        modifiedAtBefore = storage.collectionModifiedAt;
        after = models.Card.fromProto(
          card.toProto()
            ..queue = models.CardQueue.userBuried.value
            ..usn = -1
            ..mtimeSecs = Int64(modifiedAt.toInt() ~/ 1000),
        );
        return true;
      },
      apply: () async {
        await storage.updateCard(after!);
        await storage.updateCollectionModifiedAt(modifiedAt);
      },
      undo: () async {
        await storage.updateCard(before!);
        storage.restoreCollectionModifiedAt(modifiedAtBefore!);
      },
      redo: () async {
        await storage.updateCard(after!);
        storage.restoreCollectionModifiedAt(modifiedAt);
      },
    );
    if (!committed) {
      return;
    }
    _clearPendingReviewerWriteRetries();
    _resetQueueAfterCurrentCard(cardId);
    _lastState = null;
  }

  @override
  Future<void> undoReviewerAction(Int64 currentCardId) async {
    if (collections.coreOwnsCollection) {
      await _withCoreServices((services) => services.undoCollection());
      _clearPendingReviewerWriteRetries();
      _resetQueueAfterHistoryChange(currentCardId);
      _coreQueue = null;
      _coreQueueEntries.clear();
      _lastState = null;
      return;
    }
    await _storage.undoLastCollectionOperation();
    _clearPendingReviewerWriteRetries();
    _resetQueueAfterHistoryChange(currentCardId);
    _lastState = null;
  }

  @override
  Future<void> redoReviewerAction(Int64 currentCardId) async {
    if (collections.coreOwnsCollection) {
      await _withCoreServices((services) => services.redoCollection());
      _clearPendingReviewerWriteRetries();
      _resetQueueAfterHistoryChange(currentCardId);
      _coreQueue = null;
      _coreQueueEntries.clear();
      _lastState = null;
      return;
    }
    await _storage.redoLastCollectionOperation();
    _clearPendingReviewerWriteRetries();
    _resetQueueAfterHistoryChange(currentCardId);
    _lastState = null;
  }

  @override
  Future<void> suspendReviewCard(Int64 cardId) =>
      _suspendReviewerCards([cardId], currentCardId: cardId);

  @override
  Future<void> suspendReviewNoteForCard(Int64 cardId) =>
      _changeNoteQueue(cardId, bury: false);

  Future<void> _changeNoteQueue(Int64 cardId, {required bool bury}) async {
    if (collections.coreOwnsCollection) {
      final card = await _withCoreServices(
        (services) => services.getCard(cardId),
      );
      final removedCardIds = {
        for (final entry in _coreQueueEntries.values)
          if (entry.card.noteId == card.noteId) entry.card.id,
      };
      await _suspendReviewerCards(
        const [],
        noteIds: [card.noteId],
        currentCardId: cardId,
        bury: bury,
        affectedQueueCardIds: removedCardIds,
      );
      return;
    }
    final storage = _storage;
    final card = await storage.getCard(cardId);
    if (card == null) {
      throw StateError('review card no longer exists: $cardId');
    }
    final cardsByNote = await storage.cardsOfNotes([card.noteId]);
    await _suspendReviewerCards(
      (cardsByNote[card.noteId] ?? const <models.Card>[])
          .map((candidate) => candidate.id)
          .toList(growable: false),
      currentCardId: cardId,
      bury: bury,
    );
  }

  Future<void> _suspendReviewerCards(
    List<Int64> cardIds, {
    List<Int64> noteIds = const [],
    Set<Int64> affectedQueueCardIds = const {},
    required Int64 currentCardId,
    bool bury = false,
  }) async {
    if (collections.coreOwnsCollection) {
      final result = await _withCoreServices(
        (services) => services.buryOrSuspendCards(
          scheduler.BuryOrSuspendCardsRequest(
            cardIds: cardIds,
            noteIds: noteIds,
            mode: bury
                ? scheduler.BuryOrSuspendCardsRequest_Mode.BURY_USER
                : scheduler.BuryOrSuspendCardsRequest_Mode.SUSPEND,
          ),
        ),
      );
      if (result.count > 0) {
        _clearPendingReviewerWriteRetries();
      }
      _resetQueueAfterCurrentCard(
        currentCardId,
        removedCardIds: {...cardIds, ...affectedQueueCardIds},
      );
      _lastState = null;
      return;
    }
    final storage = _storage;
    final pending = _pendingReviewerSuspensions[currentCardId];
    List<Int64>? flushedPendingCardIds;
    var queueResetForCurrentCard = _queueWasResetAfterCurrentCard(
      currentCardId,
    );
    if (pending != null) {
      await storage.flushPendingWrites();
      _clearPendingReviewerWriteRetries();
      flushedPendingCardIds = pending;
      if (_pendingBury == bury &&
          reviewerSuspensionRequestMatchesPending(
            requestedCardIds: cardIds,
            pendingCardIds: pending,
          )) {
        if (queueResetForCurrentCard) {
          _queueResumeSuccessorIds = [
            for (final successorId in _queueResumeSuccessorIds)
              if (!pending.contains(successorId)) successorId,
          ];
        } else {
          _resetQueueAfterCurrentCard(
            currentCardId,
            removedCardIds: pending.toSet(),
          );
        }
        _lastState = null;
        return;
      }
      if (!queueResetForCurrentCard) {
        _resetQueueAfterCurrentCard(
          currentCardId,
          removedCardIds: pending.toSet(),
        );
        queueResetForCurrentCard = true;
      }
    }
    final before = <models.Card>[];
    final after = <models.Card>[];
    var beforeMtime = Int64.ZERO;
    var afterMtime = Int64.ZERO;
    late final bool changed;
    try {
      changed = await storage.runUndoableCollectionOperation(
        operation: bury
            ? CollectionUndoOperation.buryCards
            : CollectionUndoOperation.suspendCards,
        prepare: () async {
          final now = DateTime.now().toUtc().millisecondsSinceEpoch;
          for (final cardId in cardIds) {
            final card = await storage.getCard(cardId);
            if (card == null) {
              throw StateError('review card no longer exists: $cardId');
            }
            if (card.queue == models.CardQueue.suspended ||
                (bury && card.queue == models.CardQueue.userBuried)) {
              continue;
            }
            before.add(card);
            after.add(
              models.Card.fromProto(
                card.toProto()
                  ..queue =
                      (bury
                              ? models.CardQueue.userBuried
                              : models.CardQueue.suspended)
                          .value
                  ..usn = -1
                  ..mtimeSecs = Int64(now ~/ 1000),
              ),
            );
          }
          if (after.isEmpty) return false;
          beforeMtime = storage.collectionModifiedAt;
          afterMtime = Int64(now);
          return true;
        },
        apply: () async {
          for (final card in after) {
            await storage.updateCard(card);
          }
          await storage.updateCollectionModifiedAt(afterMtime);
        },
        undo: () async {
          for (final card in before) {
            await storage.updateCard(card);
          }
          storage.restoreCollectionModifiedAt(beforeMtime);
        },
        redo: () async {
          for (final card in after) {
            await storage.updateCard(card);
          }
          storage.restoreCollectionModifiedAt(afterMtime);
        },
      );
      if (changed) _clearPendingReviewerWriteRetries();
    } on Object catch (error, stackTrace) {
      try {
        if (after.isNotEmpty) {
          final cards = await Future.wait(cardIds.map(storage.getCard));
          if (cards.every(
            (card) =>
                card?.queue == models.CardQueue.suspended ||
                (bury && card?.queue == models.CardQueue.userBuried),
          )) {
            _pendingBury = bury;
            _pendingReviewerSuspensions[currentCardId] = cardIds;
          }
        }
      } on Object {
        // Preserve the original collection write/flush failure.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
    if (queueResetForCurrentCard ||
        reviewerSuspensionQueueNeedsRefresh(
          operationChanged: changed,
          pendingWriteFlushed: flushedPendingCardIds != null,
        )) {
      final removedCardIds = {...?flushedPendingCardIds, ...cardIds};
      if (queueResetForCurrentCard) {
        _queueResumeSuccessorIds = [
          for (final successorId in _queueResumeSuccessorIds)
            if (!removedCardIds.contains(successorId)) successorId,
        ];
      } else {
        _resetQueueAfterCurrentCard(
          currentCardId,
          removedCardIds: removedCardIds,
        );
      }
      _lastState = null;
    }
  }

  void _resetQueueAfterCurrentCard(
    Int64 cardId, {
    Set<Int64> removedCardIds = const {},
  }) {
    if (collections.coreOwnsCollection) {
      _cardTimer?.stop();
      _cardTimer = null;
      _queue = null;
      _coreQueue = null;
      _coreQueueEntries.clear();
      _cards = const [];
      _nextIndex = 0;
      _queueResumeCardId = null;
      _queueResumeIndex = null;
      _queuePresentedCardIds = null;
      _queueResumeSuccessorIds = const [];
      return;
    }
    final oldIndex = _cards.indexWhere((card) => card.id == cardId);
    final fallback = oldIndex < 0
        ? _nextIndex
        : oldIndex -
              _cards
                  .take(oldIndex)
                  .where((card) => removedCardIds.contains(card.id))
                  .length;
    _queueResumeSuccessorIds = oldIndex < 0
        ? const []
        : [
            for (final card in _cards.skip(oldIndex + 1))
              if (!removedCardIds.contains(card.id)) card.id,
          ];
    _queueResumeCardId = cardId;
    _queueResumeIndex = fallback;
    _cardTimer?.stop();
    _cardTimer = null;
    _queue = null;
    _coreQueue = null;
    _coreQueueEntries.clear();
    _cards = const [];
    _nextIndex = 0;
  }

  bool _queueWasResetAfterCurrentCard(Int64 cardId) =>
      _queue == null && _cards.isEmpty && _queueResumeCardId == cardId;

  void _resetQueueAfterHistoryChange(Int64 currentCardId) {
    _coreDeckSettings.clear();
    if (collections.coreOwnsCollection) {
      _queuePresentedCardIds = {..._corePresentedCardIds}
        ..remove(currentCardId);
      _queueResumeCardId = currentCardId;
      _queueResumeIndex = 0;
      _queue = null;
      _coreQueue = null;
      _coreQueueEntries.clear();
      _cards = const [];
      _nextIndex = 0;
      _lastState = null;
      return;
    }
    final oldIndex = _cards.indexWhere((card) => card.id == currentCardId);
    final previouslyPassedCount = oldIndex < 0
        ? math.max(0, _nextIndex - 1)
        : oldIndex;
    _queuePresentedCardIds = {
      for (final card in _cards.take(previouslyPassedCount)) card.id,
    };
    _resetQueueAfterCurrentCard(currentCardId);
    _queueResumeSuccessorIds = const [];
    _queueResumeIndex = oldIndex < 0 ? _nextIndex : oldIndex;
  }

  @override
  Future<void> toggleReviewMark(Int64 cardId) async {
    if (collections.coreOwnsCollection) {
      var desiredMark = _pendingReviewerMarkFlushes[cardId];
      try {
        await _withCoreServices((services) async {
          final card = await services.getCard(cardId);
          final note = await services.getNote(card.noteId);
          final marked = note.tags.any((tag) => tag.toLowerCase() == 'marked');
          final targetMark = desiredMark ?? !marked;
          desiredMark = targetMark;
          if (marked == targetMark) return;
          if (targetMark) {
            note.tags.add('marked');
          } else {
            note.tags.removeWhere((tag) => tag.toLowerCase() == 'marked');
          }
          await services.updateNote(note);
        });
        _pendingReviewerMarkFlushes.remove(cardId);
      } on Object {
        if (desiredMark != null) {
          _pendingReviewerMarkFlushes[cardId] = desiredMark!;
        }
        rethrow;
      }
      return;
    }
    final storage = _storage;
    final pending = _pendingReviewerMarkFlushes[cardId];
    if (pending != null) {
      await storage.flushPendingWrites();
      _clearPendingReviewerWriteRetries(clearSuspensions: false);
      return;
    }
    final card = await storage.getCard(cardId);
    if (card == null) {
      throw StateError('review card no longer exists: $cardId');
    }
    final note = await storage.getNote(card.noteId);
    if (note == null) throw StateError('review note no longer exists.');
    final marked = note.tags.any((tag) => tag.toLowerCase() == 'marked');
    final desiredMark = !marked;
    if (marked) {
      note.tags.removeWhere((tag) => tag.toLowerCase() == 'marked');
    } else {
      note.tags.add('marked');
    }
    try {
      await storage.updateExistingNote(note);
      _clearPendingReviewerWriteRetries(clearSuspensions: false);
    } on Object catch (error, stackTrace) {
      try {
        final persistedNote = await storage.getNote(card.noteId);
        final persistedMark =
            persistedNote?.tags.any((tag) => tag.toLowerCase() == 'marked') ??
            false;
        if (persistedMark == desiredMark) {
          _pendingReviewerMarkFlushes[cardId] = desiredMark;
        }
      } on Object {
        // Preserve the original collection write/flush failure.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  @override
  Future<void> setReviewFlag(Int64 cardId, PreviewerFlag flag) =>
      _updateReviewerFlag(cardId, flag, toggle: false);

  @override
  Future<void> toggleReviewFlag(Int64 cardId, PreviewerFlag flag) =>
      _updateReviewerFlag(cardId, flag, toggle: true);

  Future<void> _updateReviewerFlag(
    Int64 cardId,
    PreviewerFlag requestedFlag, {
    required bool toggle,
  }) async {
    if (collections.coreOwnsCollection) {
      final pending = _pendingReviewerFlagFlushes[cardId];
      PreviewerFlag? targetFlag;
      try {
        await _withCoreServices((services) async {
          final card = await services.getCard(cardId);
          final currentFlag = PreviewerFlag.fromCode(card.flags);
          final matchesPending =
              pending != null &&
              reviewerFlagRequestMatchesPending(
                requestedFlag: requestedFlag,
                toggle: toggle,
                pendingRequestedFlag: pending.requested,
                pendingToggle: pending.toggle,
              );
          final target = matchesPending
              ? pending.target
              : toggle
              ? reviewerFlagToggleTarget(currentFlag, requestedFlag)
              : requestedFlag;
          targetFlag = target;
          if (currentFlag == target) return;
          await services.setCardFlag(
            cards.SetFlagRequest(cardIds: [cardId], flag: target.code),
          );
        });
        _pendingReviewerFlagFlushes.remove(cardId);
      } on Object {
        if (targetFlag != null) {
          _pendingReviewerFlagFlushes[cardId] = (
            requested: requestedFlag,
            toggle: toggle,
            target: targetFlag!,
          );
        }
        rethrow;
      }
      return;
    }
    final storage = _storage;
    final pending = _pendingReviewerFlagFlushes[cardId];
    if (pending != null) {
      await storage.flushPendingWrites();
      _clearPendingReviewerWriteRetries(clearSuspensions: false);
      if (reviewerFlagRequestMatchesPending(
        requestedFlag: requestedFlag,
        toggle: toggle,
        pendingRequestedFlag: pending.requested,
        pendingToggle: pending.toggle,
      )) {
        return;
      }
    }
    models.Card? updatedCard;
    PreviewerFlag? targetFlag;
    try {
      final changed = await storage.runUndoableCollectionOperation(
        operation: CollectionUndoOperation.custom,
        label: 'Set Card Flag',
        prepare: () async {
          final card = await storage.getCard(cardId);
          if (card == null) {
            throw StateError('review card no longer exists: $cardId');
          }
          final currentFlag = PreviewerFlag.fromCode(card.flags);
          targetFlag = toggle
              ? reviewerFlagToggleTarget(currentFlag, requestedFlag)
              : requestedFlag;
          if (currentFlag == targetFlag) return false;
          updatedCard = models.Card.fromProto(
            card.toProto()..flags = targetFlag!.code,
          );
          return true;
        },
        apply: () async => storage.updateCard(updatedCard!),
      );
      if (changed) {
        _clearPendingReviewerWriteRetries(clearSuspensions: false);
      }
    } on Object catch (error, stackTrace) {
      try {
        final desired = targetFlag;
        if (desired != null &&
            (await storage.getCard(cardId))?.flags == desired.code) {
          _pendingReviewerFlagFlushes[cardId] = (
            requested: requestedFlag,
            toggle: toggle,
            target: desired,
          );
        }
      } on Object {
        // Preserve the original collection write/flush failure.
      }
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  @override
  Future<void> answerCard(
    ReviewQueueState<Int64> state,
    ReviewRating rating,
  ) async {
    if (collections.coreOwnsCollection) {
      final entry = _coreQueueEntries[state.schedulingSnapshot];
      if (entry == null || !entry.hasStates()) {
        throw StateError('The active Core scheduling state is unavailable.');
      }
      final pending = _pendingCoreAnswer;
      if (pending != null && pending.cardId == state.schedulingSnapshot) {
        final latestCard = await _withCoreServices(
          (services) => services.getCard(state.schedulingSnapshot),
        );
        // Core Preview may return a card to its home deck without
        // incrementing reps. Re-read the queue instead of replaying an
        // ambiguous grade. An uncommitted preview is presented again.
        if (entry.states.current.filtered.hasPreview()) {
          _finishCoreAnswerWrite(countAnswer: false);
          return;
        }
        if (latestCard.reps > pending.repsBefore) {
          _finishCoreAnswerWrite();
          return;
        }
      }
      final states = entry.states;
      final protoRating = switch (rating) {
        ReviewRating.again => scheduler.CardAnswer_Rating.AGAIN,
        ReviewRating.hard => scheduler.CardAnswer_Rating.HARD,
        ReviewRating.good => scheduler.CardAnswer_Rating.GOOD,
        ReviewRating.easy => scheduler.CardAnswer_Rating.EASY,
      };
      final nextState = switch (rating) {
        ReviewRating.again => states.again,
        ReviewRating.hard => states.hard,
        ReviewRating.good => states.good,
        ReviewRating.easy => states.easy,
      };
      final answerState = scheduler.SchedulingState()
        ..mergeFromMessage(nextState)
        ..customData = entry.card.customData;
      final answerTimer = _cardTimer;
      final millisecondsTaken = answerTimer?.elapsedMilliseconds ?? 0;
      answerTimer?.stop();
      try {
        await _withCoreServices(
          (services) => services.answerCard(
            scheduler.CardAnswer(
              cardId: state.schedulingSnapshot,
              currentState: states.current,
              newState: answerState,
              rating: protoRating,
              answeredAtMillis: Int64(DateTime.now().millisecondsSinceEpoch),
              millisecondsTaken: millisecondsTaken,
            ),
          ),
        );
      } on Object catch (error, stackTrace) {
        _pendingCoreAnswer = (
          cardId: state.schedulingSnapshot,
          repsBefore: entry.card.reps,
        );
        Error.throwWithStackTrace(error, stackTrace);
      }
      _finishCoreAnswerWrite();
      return;
    }
    final storage = _storage;
    final queue = _queue;
    if (queue == null) throw StateError('review queue is not loaded.');
    final answerTimer = _cardTimer;
    final millisecondsTaken = answerTimer?.elapsedMilliseconds ?? 0;
    answerTimer?.stop();
    // Preview grades can leave reps unchanged. Only the SQLite commit
    // callback distinguishes a failed transaction from a failed flush.
    if (_committedLocalAnswer == state.schedulingSnapshot) {
      await storage.flushPendingWrites();
    } else {
      await storage.answerCard(
        onAnswerCommitted: () {
          _committedLocalAnswer = state.schedulingSnapshot;
          _lastAnswerGeneration = storage.collectionUndoGeneration;
        },
        cardId: state.schedulingSnapshot,
        rating: _rating(rating),
        millisecondsTaken: millisecondsTaken,
        baseContext: models.ReviewSchedulingContext(),
        loadBalancerEnabled: queue.loadBalancer != null,
        answerTiming: storage.answerTimingForNow(),
        loadBalancerContext: queue.loadBalancer,
      );
    }
    _committedLocalAnswer = null;
    _clearPendingReviewerWriteRetries();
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

  void _finishCoreAnswerWrite({bool countAnswer = true}) {
    _pendingCoreAnswer = null;
    if (countAnswer) _answersRecorded++;
    _cardTimer?.stop();
    _cardTimer = null;
    _queue = null;
    _coreQueue = null;
    _coreQueueEntries.clear();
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
    if (storage.currentDeckId != deckId) await storage.selectDeck(deckId);
    final queue = await storage.buildReviewQueue(deckId: deckId);
    _queue = queue;
    _cards = reviewerQueueCards(queue);
    final resumeCardId = _queueResumeCardId;
    final resumeIndex = _queueResumeIndex;
    if (resumeCardId != null) {
      final presented = _queuePresentedCardIds;
      _nextIndex = presented != null
          ? reviewerQueueResumeIndexAfterHistoryChange(
              queuedCardIds: _cards.map((card) => card.id).toList(),
              presentedCardIds: presented,
              currentCardId: resumeCardId,
              fallbackIndex: resumeIndex ?? 0,
            )
          : _queueResumeSuccessorIds.isNotEmpty
          ? reviewerQueueResumeIndexAfterRemoval(
              rebuiltCardIds: _cards.map((card) => card.id).toList(),
              successorCardIds: _queueResumeSuccessorIds,
              fallbackIndex: resumeIndex ?? 0,
            )
          : _resumeIndexAfterCurrent(resumeCardId, resumeIndex);
      _queueResumeCardId = null;
      _queueResumeIndex = null;
      _queuePresentedCardIds = null;
      _queueResumeSuccessorIds = const [];
    }
    return queue;
  }

  int _resumeIndexAfterCurrent(Int64 cardId, int? fallbackIndex) {
    final currentIndex = _cards.indexWhere((card) => card.id == cardId);
    return currentIndex >= 0
        ? currentIndex + 1
        : (fallbackIndex ?? 0).clamp(0, _cards.length);
  }

  static scheduler.CardAnswer_Rating _rating(ReviewRating rating) =>
      switch (rating) {
        ReviewRating.again => scheduler.CardAnswer_Rating.AGAIN,
        ReviewRating.hard => scheduler.CardAnswer_Rating.HARD,
        ReviewRating.good => scheduler.CardAnswer_Rating.GOOD,
        ReviewRating.easy => scheduler.CardAnswer_Rating.EASY,
      };
}
