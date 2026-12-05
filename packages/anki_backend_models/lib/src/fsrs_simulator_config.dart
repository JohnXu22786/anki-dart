// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';

import 'easy_day_load.dart';
import 'fsrs_simulation_card.dart';
import 'ids.dart';
import 'interval_load_weight.dart';
import 'interval_to_weekday.dart';
import 'review_state.dart' show constrainedFuzzBounds;
import 'weighted_interval_selection.dart';

/// The FSRS simulator's supported card-priority rules.
enum FsrsSimulatorReviewPriorityMode {
  easeAscending,
  easeDescending,
  intervalsAscending,
  intervalsDescending,
  retrievabilityAscending,
  retrievabilityDescending,
  day,
  dayThenDeck,
  deckThenDay,
  random,
}

/// Collection-context callback equivalent to Core's simulator post-scheduler.
class FsrsSimulatorPostScheduling {
  FsrsSimulatorPostScheduling({
    required List<double> easyDaysPercentages,
    required this.nextDayAt,
  }) : easyDays = List.unmodifiable(
          parseEasyDaysPercentages(easyDaysPercentages),
        );

  final List<EasyDay> easyDays;
  final TimestampSecs nextDayAt;

  /// Rebalances an interval with due counts and an injectable Core RNG seed.
  /// Throws [StateError] when weighted selection cannot choose an interval.
  double apply({
    required double interval,
    required double maxInterval,
    required int today,
    required List<int> dueCountPerDay,
    required BigInt fuzzSeed,
  }) {
    final maxIntervalF32 = _float32(maxInterval);
    final bounds = constrainedFuzzBounds(
      interval,
      1,
      maxIntervalF32.toInt().clamp(0, 0xffffffff),
    );
    final (lower, upper) = bounds;
    final start = today + lower;
    final end = (today + upper + 1).clamp(0, dueCountPerDay.length);
    final counts = <int>[];
    for (var index = lower; index <= upper; index++) {
      final dueIndex = today + index;
      counts.add(
        dueIndex >= 0 && dueIndex < dueCountPerDay.length
            ? dueCountPerDay[dueIndex]
            : 0,
      );
    }
    // Match Core's window truncation when today's range begins beyond the data.
    if (start >= dueCountPerDay.length || end <= start) {
      for (var index = 0; index < counts.length; index++) {
        counts[index] = 0;
      }
    }
    final weekdays = List<int>.generate(
      upper - lower + 1,
      (index) =>
          intervalToWeekday(lower + index, nextDayAt + Int64(today * 86400)),
    );
    final easyModifiers = calculateEasyDaysModifiers(
      easyDays,
      weekdays,
      counts,
    );
    final selected = selectWeightedInterval(
      List.generate(
        counts.length,
        (index) => IntervalLoadCandidate(
          targetInterval: lower + index,
          reviewCount: counts[index],
          easyDaysModifier: easyModifiers[index],
        ),
      ),
      fuzzSeed,
    );
    if (selected == null) {
      throw StateError('Unable to select a load-balanced interval');
    }
    return _float32(selected.toDouble());
  }
}

/// Complete settings used to invoke FSRS 5.2.0's simulator.
///
/// [params] and [desiredRetention] are passed alongside the upstream
/// `SimulatorConfig`, rather than stored in that library's struct.
class FsrsSimulatorConfig {
  FsrsSimulatorConfig({
    required this.deckSize,
    required this.learnSpan,
    required double maxInterval,
    required List<double> params,
    required double desiredRetention,
    required List<double> firstRatingProb,
    required List<double> reviewRatingProb,
    required this.learnLimit,
    required this.reviewLimit,
    required this.newCardsIgnoreReviewLimit,
    required this.suspendAfterLapses,
    required List<List<double>> learningStepTransitions,
    required List<List<double>> relearningStepTransitions,
    required List<List<double>> stateRatingCosts,
    required this.learningStepCount,
    required this.relearningStepCount,
    required this.reviewPriority,
    required this.postScheduling,
  })  : firstRatingProb = List.unmodifiable(firstRatingProb),
        reviewRatingProb = List.unmodifiable(reviewRatingProb),
        learningStepTransitions = _immutableMatrix(learningStepTransitions),
        relearningStepTransitions = _immutableMatrix(relearningStepTransitions),
        stateRatingCosts = _immutableMatrix(stateRatingCosts),
        maxInterval = _float32(maxInterval),
        params = List.unmodifiable(params.map(_float32)),
        desiredRetention = _float32(desiredRetention);

  final int deckSize;
  final int learnSpan;
  final double maxInterval;
  final List<double> params;
  final double desiredRetention;
  final double maxCostPerDay = 3.4028234663852886e38;
  final List<double> firstRatingProb;
  final List<double> reviewRatingProb;
  final int learnLimit;
  final int reviewLimit;
  final bool newCardsIgnoreReviewLimit;
  final int? suspendAfterLapses;
  final List<List<double>> learningStepTransitions;
  final List<List<double>> relearningStepTransitions;
  final List<List<double>> stateRatingCosts;
  final int learningStepCount;
  final int relearningStepCount;
  final FsrsSimulatorReviewPriorityMode? reviewPriority;
  final FsrsSimulatorPostScheduling? postScheduling;

  /// Computes Core's priority key; stochastic and retrievability inputs are
  /// supplied by the simulation loop that owns its RNG and model weights.
  int? reviewPriorityFor(
    FsrsSimulationCard card, {
    double? retrievability,
    int? randomValue,
  }) {
    final mode = reviewPriority;
    if (mode == null) return null;
    return switch (mode) {
      FsrsSimulatorReviewPriorityMode.easeAscending =>
        _toI32(-_float32(card.difficulty * 100)),
      FsrsSimulatorReviewPriorityMode.easeDescending =>
        _toI32(_float32(card.difficulty * 100)),
      FsrsSimulatorReviewPriorityMode.intervalsAscending =>
        _toI32(card.interval),
      FsrsSimulatorReviewPriorityMode.intervalsDescending =>
        _saturatingNeg(_toI32(card.interval)),
      FsrsSimulatorReviewPriorityMode.retrievabilityAscending =>
        retrievability == null
            ? null
            : _toI32(_float32(_float32(retrievability) * 1000)),
      FsrsSimulatorReviewPriorityMode.retrievabilityDescending =>
        retrievability == null
            ? null
            : _toI32(-_float32(_float32(retrievability) * 1000)),
      FsrsSimulatorReviewPriorityMode.day ||
      FsrsSimulatorReviewPriorityMode.dayThenDeck ||
      FsrsSimulatorReviewPriorityMode.deckThenDay =>
        _toI32(_float32(card.lastDate + card.interval)),
      FsrsSimulatorReviewPriorityMode.random => randomValue,
    };
  }
}

List<List<double>> _immutableMatrix(List<List<double>> values) =>
    List.unmodifiable(values.map(List<double>.unmodifiable));

int _toI32(double value) {
  if (value.isNaN) return 0;
  if (value >= 0x7fffffff) return 0x7fffffff;
  if (value <= -0x80000000) return -0x80000000;
  return value.toInt();
}

int _saturatingNeg(int value) => value == -0x80000000 ? 0x7fffffff : -value;

double _float32(double value) => (Float32List(1)..[0] = value)[0];
