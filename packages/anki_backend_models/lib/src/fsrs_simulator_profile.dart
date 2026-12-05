// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';

import 'revlog.dart';
import 'fsrs_simulation.dart' show FsrsSimulationInterrupted;

/// The revlog-derived probability and time-cost inputs used by the FSRS
/// 5.2.0 simulator.
class FsrsSimulatorProfile {
  FsrsSimulatorProfile({
    required List<double> firstRatingProb,
    required List<double> reviewRatingProb,
    required List<List<double>> learningStepTransitions,
    required List<List<double>> relearningStepTransitions,
    required List<List<double>> stateRatingCosts,
  })  : firstRatingProb = List.unmodifiable(firstRatingProb),
        reviewRatingProb = List.unmodifiable(reviewRatingProb),
        learningStepTransitions = _immutableMatrix(learningStepTransitions),
        relearningStepTransitions = _immutableMatrix(relearningStepTransitions),
        stateRatingCosts = _immutableMatrix(stateRatingCosts);

  final List<double> firstRatingProb;
  final List<double> reviewRatingProb;
  final List<List<double>> learningStepTransitions;
  final List<List<double>> relearningStepTransitions;
  final List<List<double>> stateRatingCosts;
}

/// Extracts the FSRS simulator's rating probabilities, step transitions, and
/// answer-time costs from caller-supplied review history.
///
/// [revlogs] must be grouped by card ID and ordered by revlog ID within each
/// card, as Core's storage query returns them. Rows with invalid answer times
/// or button values are skipped before bucket construction; this prevents the
/// source algorithm's `rating - 1` indexing from panicking on malformed rows.
/// The day is computed from whole Unix seconds relative to [dayCutoffSecs].
FsrsSimulatorProfile extractFsrsSimulatorProfile({
  required Iterable<RevlogEntry> revlogs,
  required int dayCutoffSecs,
  required bool smooth,
}) {
  final rows = revlogs.toList(growable: false);
  if (rows.isEmpty) return _defaultProfile();

  final costs = List.generate(3, (_) => List<double>.filled(4, 0));
  final costCounts = List.generate(3, (_) => List<int>.filled(4, 0));
  final costDurationSums = List.generate(3, (_) => List<int>.filled(4, 0));
  final buckets = <_CardDay, List<RevlogEntry>>{};

  for (final row in rows) {
    if (!_validRow(row)) continue;
    final state = row.reviewKind.value;
    final ratingIndex = row.buttonChosen - 1;
    if (state < 3) {
      costCounts[state][ratingIndex]++;
      costDurationSums[state][ratingIndex] =
          (costDurationSums[state][ratingIndex] + row.takenMillis) & 0xffffffff;
    }

    final day = (row.id.asSecs().toInt() - dayCutoffSecs) ~/ 86400;
    (buckets[_CardDay(row.cardId, day)] ??= <RevlogEntry>[]).add(row);
  }

  for (var state = 0; state < 3; state++) {
    for (var rating = 0; rating < 4; rating++) {
      final count = costCounts[state][rating];
      if (count != 0) {
        // FSRS sums durations as u32, then truncates the integer mean before
        // conversion to Float32. Mask each addition to preserve release behavior.
        final meanMillis = costDurationSums[state][rating] ~/ count;
        costs[state][rating] = _f32(meanMillis / 1000.0);
      }
    }
  }

  final firstRatingCounts = List<int>.filled(4, 0);
  final reviewRatingCounts = List<int>.filled(4, 0);
  final learningSequences = <List<int>>[];
  final relearningSequences = <List<int>>[];

  for (final entries in buckets.values) {
    if (entries.isEmpty) continue;
    final first = entries.first;
    final firstState = first.reviewKind.value;
    final firstRating = first.buttonChosen;
    if (firstState == RevlogReviewKind.learning.value) {
      firstRatingCounts[firstRating - 1]++;
      learningSequences
          .add(entries.map((entry) => entry.buttonChosen).toList());
    } else if (firstState == RevlogReviewKind.review.value) {
      reviewRatingCounts[firstRating - 1]++;
      if (firstRating == 1) {
        relearningSequences
            .add(entries.map((entry) => entry.buttonChosen).toList());
      }
    }
  }

  if (firstRatingCounts.every((count) => count == 0)) {
    firstRatingCounts.fillRange(0, 4, 1);
  }
  if (reviewRatingCounts.skip(1).every((count) => count == 0)) {
    for (var rating = 1; rating < 4; rating++) {
      reviewRatingCounts[rating] = 1;
    }
  }

  final firstRatingProb = _normalize(firstRatingCounts);
  final reviewRatingProb = _normalize(reviewRatingCounts.skip(1).toList());
  final learning = _transitions(learningSequences);
  final relearning = _transitions(relearningSequences);

  if (smooth) {
    final defaults = _defaultProfile();
    _smoothVector(firstRatingProb, defaults.firstRatingProb,
        firstRatingCounts.fold<int>(0, (sum, value) => sum + value));
    _smoothVector(reviewRatingProb, defaults.reviewRatingProb,
        reviewRatingCounts.skip(1).fold<int>(0, (sum, value) => sum + value));
    _smoothMatrix(learning, defaults.learningStepTransitions,
        _transitionCounts(learningSequences));
    _smoothMatrix(relearning, defaults.relearningStepTransitions,
        _transitionCounts(relearningSequences));
    _smoothCosts(costs, defaults.stateRatingCosts, costCounts);
  }

  return FsrsSimulatorProfile(
    firstRatingProb: firstRatingProb,
    reviewRatingProb: reviewRatingProb,
    learningStepTransitions: learning,
    relearningStepTransitions: relearning,
    stateRatingCosts: costs,
  );
}

/// Extracts simulator profile data cooperatively for cancellable UI work.
///
/// [shouldAbort] is polled throughout history copying, bucketing, and
/// transition counting. It throws [FsrsSimulationInterrupted] when cancelled.
Future<FsrsSimulatorProfile> extractFsrsSimulatorProfileAsync({
  required List<RevlogEntry> revlogs,
  required int dayCutoffSecs,
  required bool smooth,
  bool Function()? shouldAbort,
}) async {
  var workInChunk = 0;

  Future<void> checkpoint() async {
    if (shouldAbort?.call() ?? false) {
      throw const FsrsSimulationInterrupted();
    }
    if (++workInChunk < 1024) return;
    workInChunk = 0;
    await Future<void>.delayed(Duration.zero);
    if (shouldAbort?.call() ?? false) {
      throw const FsrsSimulationInterrupted();
    }
  }

  // The input can be caller-owned and mutated while this async extraction
  // yields. Capture its initial length and copy it cooperatively.
  final sourceLength = revlogs.length;
  final snapshot = <RevlogEntry>[];
  if (shouldAbort?.call() ?? false) {
    throw const FsrsSimulationInterrupted();
  }
  for (var index = 0; index < sourceLength; index++) {
    snapshot.add(revlogs[index]);
    await checkpoint();
  }
  final rows = List<RevlogEntry>.unmodifiable(snapshot);
  if (rows.isEmpty) return _defaultProfile();

  final costs = List.generate(3, (_) => List<double>.filled(4, 0));
  final costCounts = List.generate(3, (_) => List<int>.filled(4, 0));
  final costDurationSums = List.generate(3, (_) => List<int>.filled(4, 0));
  final buckets = <_CardDay, List<RevlogEntry>>{};

  for (final row in rows) {
    if (_validRow(row)) {
      final state = row.reviewKind.value;
      final ratingIndex = row.buttonChosen - 1;
      if (state < 3) {
        costCounts[state][ratingIndex]++;
        costDurationSums[state][ratingIndex] =
            (costDurationSums[state][ratingIndex] + row.takenMillis) &
                0xffffffff;
      }
      final day = (row.id.asSecs().toInt() - dayCutoffSecs) ~/ 86400;
      (buckets[_CardDay(row.cardId, day)] ??= <RevlogEntry>[]).add(row);
    }
    if (shouldAbort != null) await checkpoint();
  }

  for (var state = 0; state < 3; state++) {
    for (var rating = 0; rating < 4; rating++) {
      final count = costCounts[state][rating];
      if (count != 0) {
        final meanMillis = costDurationSums[state][rating] ~/ count;
        costs[state][rating] = _f32(meanMillis / 1000.0);
      }
    }
  }

  final firstRatingCounts = List<int>.filled(4, 0);
  final reviewRatingCounts = List<int>.filled(4, 0);
  final learningCounts = List.generate(4, (_) => List<double>.filled(4, 1));
  final relearningCounts = List.generate(4, (_) => List<double>.filled(4, 1));

  for (final entries in buckets.values) {
    if (entries.isEmpty) continue;
    final first = entries.first;
    final firstState = first.reviewKind.value;
    final firstRating = first.buttonChosen;
    final isLearning = firstState == RevlogReviewKind.learning.value;
    final isRelearning =
        firstState == RevlogReviewKind.review.value && firstRating == 1;
    var previousRating = 0;
    for (final entry in entries) {
      if (previousRating != 0) {
        final counts = isLearning
            ? learningCounts
            : isRelearning
                ? relearningCounts
                : null;
        if (counts != null) {
          final current = previousRating - 1;
          final next = entry.buttonChosen - 1;
          counts[current][next] = _f32(counts[current][next] + 1.0);
        }
      }
      previousRating = entry.buttonChosen;
      if (shouldAbort != null) await checkpoint();
    }
    if (firstState == RevlogReviewKind.learning.value) {
      firstRatingCounts[firstRating - 1]++;
    } else if (firstState == RevlogReviewKind.review.value) {
      reviewRatingCounts[firstRating - 1]++;
    }
    if (shouldAbort != null) await checkpoint();
  }

  if (firstRatingCounts.every((count) => count == 0)) {
    firstRatingCounts.fillRange(0, 4, 1);
  }
  if (reviewRatingCounts.skip(1).every((count) => count == 0)) {
    for (var rating = 1; rating < 4; rating++) {
      reviewRatingCounts[rating] = 1;
    }
  }

  final firstRatingProb = _normalize(firstRatingCounts);
  final reviewRatingProb = _normalize(reviewRatingCounts.skip(1).toList());
  final learning = _transitionsFromCounts(learningCounts);
  final relearning = _transitionsFromCounts(relearningCounts);

  if (smooth) {
    final defaults = _defaultProfile();
    _smoothVector(firstRatingProb, defaults.firstRatingProb,
        firstRatingCounts.fold<int>(0, (sum, value) => sum + value));
    _smoothVector(reviewRatingProb, defaults.reviewRatingProb,
        reviewRatingCounts.skip(1).fold<int>(0, (sum, value) => sum + value));
    _smoothMatrix(learning, defaults.learningStepTransitions, learningCounts);
    _smoothMatrix(
        relearning, defaults.relearningStepTransitions, relearningCounts);
    _smoothCosts(costs, defaults.stateRatingCosts, costCounts);
  }

  return FsrsSimulatorProfile(
    firstRatingProb: firstRatingProb,
    reviewRatingProb: reviewRatingProb,
    learningStepTransitions: learning,
    relearningStepTransitions: relearning,
    stateRatingCosts: costs,
  );
}

bool _validRow(RevlogEntry row) =>
    row.takenMillis > 0 &&
    row.takenMillis < 1200000 &&
    row.buttonChosen >= 1 &&
    row.buttonChosen <= 4;

List<double> _normalize(List<int> counts) {
  final total = counts.fold<int>(0, (sum, count) => sum + count);
  final totalF32 = _f32(total.toDouble());
  return counts
      .map((count) => _f32(_f32(count.toDouble()) / totalF32))
      .toList();
}

List<List<double>> _transitions(List<List<int>> sequences) {
  final counts = _transitionCounts(sequences);
  return _transitionsFromCounts(counts);
}

List<List<double>> _transitionsFromCounts(List<List<double>> counts) {
  return List.generate(3, (state) {
    var rowTotal = 0.0;
    for (final count in counts[state]) {
      rowTotal = _f32(rowTotal + count);
    }
    return List.generate(
      4,
      (rating) => _f32(counts[state][rating] / rowTotal),
    );
  });
}

List<List<double>> _transitionCounts(List<List<int>> sequences) {
  final counts = List.generate(4, (_) => List<double>.filled(4, 1));
  for (final sequence in sequences) {
    for (var index = 0; index + 1 < sequence.length; index++) {
      final current = sequence[index] - 1;
      final next = sequence[index + 1] - 1;
      counts[current][next] = _f32(counts[current][next] + 1.0);
    }
  }
  return counts;
}

void _smoothVector(
    List<double> observed, List<double> defaults, int sampleCount) {
  final count = _f32(sampleCount.toDouble());
  final weight = _f32(count / _f32(50.0 + count));
  for (var i = 0; i < observed.length; i++) {
    observed[i] = _lerp(observed[i], defaults[i], weight);
  }
}

void _smoothMatrix(
  List<List<double>> observed,
  List<List<double>> defaults,
  List<List<double>> counts,
) {
  for (var state = 0; state < 3; state++) {
    var total = 0.0;
    for (final count in counts[state]) {
      total = _f32(total + count);
    }
    final weight = _f32(total / _f32(50.0 + total));
    for (var rating = 0; rating < 4; rating++) {
      observed[state][rating] =
          _lerp(observed[state][rating], defaults[state][rating], weight);
    }
  }
}

void _smoothCosts(
  List<List<double>> costs,
  List<List<double>> defaults,
  List<List<int>> counts,
) {
  for (var state = 0; state < 3; state++) {
    for (var rating = 0; rating < 4; rating++) {
      final count = _f32(counts[state][rating].toDouble());
      final weight = _f32(count / _f32(50.0 + count));
      final blended =
          _lerp(costs[state][rating], defaults[state][rating], weight);
      costs[state][rating] = _f32(_f32(blended * 100.0).round() / 100.0);
    }
  }
}

double _lerp(double observed, double defaultValue, double weight) =>
    _f32(_f32(weight * observed) + _f32(_f32(1.0 - weight) * defaultValue));

double _f32(double value) => (Float32List(1)..[0] = value)[0];

List<List<double>> _immutableMatrix(List<List<double>> values) =>
    List.unmodifiable(values.map(List<double>.unmodifiable));

FsrsSimulatorProfile _defaultProfile() => FsrsSimulatorProfile(
      firstRatingProb: _float32Vector([0.24, 0.094, 0.495, 0.171]),
      reviewRatingProb: _float32Vector([0.224, 0.631, 0.145]),
      learningStepTransitions: _float32Matrix([
        [0.3686, 0.0628, 0.5108, 0.0577],
        [0.0442, 0.4553, 0.4457, 0.0549],
        [0.0519, 0.047, 0.8462, 0.055],
      ]),
      relearningStepTransitions: _float32Matrix([
        [0.2157, 0.0643, 0.6595, 0.0604],
        [0.05, 0.4638, 0.4475, 0.0387],
        [0.1057, 0.1434, 0.7266, 0.0244],
      ]),
      stateRatingCosts: _float32Matrix([
        [19.58, 18.79, 13.78, 10.71],
        [19.38, 17.59, 12.38, 8.94],
        [16.44, 15.25, 12.32, 8.03],
      ]),
    );

List<double> _float32Vector(List<double> values) =>
    values.map(_f32).toList(growable: false);

List<List<double>> _float32Matrix(List<List<double>> values) =>
    values.map(_float32Vector).toList(growable: false);

class _CardDay {
  const _CardDay(this.cardId, this.day);

  final Int64 cardId;
  final int day;

  @override
  bool operator ==(Object other) =>
      other is _CardDay && other.cardId == cardId && other.day == day;

  @override
  int get hashCode => Object.hash(cardId, day);
}
