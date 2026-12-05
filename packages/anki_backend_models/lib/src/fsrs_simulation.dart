// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';

import 'fsrs_simulation_card.dart';
import 'fsrs_simulator_config.dart';
import 'seeded_rng.dart';

const _sMin = 0.001;
const _sMax = 36500.0;
const _dMin = 1.0;
const _dMax = 10.0;
const _ratings = [1, 2, 3, 4];
const _maxSteps = 5;

/// Immutable statistics and final card states from a seeded FSRS simulation.
class FsrsSimulationResult {
  FsrsSimulationResult({
    required List<double> memorizedCountPerDay,
    required List<int> reviewCountPerDay,
    required List<int> learnCountPerDay,
    required List<double> costPerDay,
    required List<int> correctCountPerDay,
    required List<int> introducedCountPerDay,
    required List<FsrsSimulationCard> cards,
  })  : memorizedCountPerDay = List.unmodifiable(memorizedCountPerDay),
        reviewCountPerDay = List.unmodifiable(reviewCountPerDay),
        learnCountPerDay = List.unmodifiable(learnCountPerDay),
        costPerDay = List.unmodifiable(costPerDay),
        correctCountPerDay = List.unmodifiable(correctCountPerDay),
        introducedCountPerDay = List.unmodifiable(introducedCountPerDay),
        cards = List.unmodifiable(cards);

  final List<double> memorizedCountPerDay;
  final List<int> reviewCountPerDay;
  final List<int> learnCountPerDay;
  final List<double> costPerDay;
  final List<int> correctCountPerDay;
  final List<int> introducedCountPerDay;
  final List<FsrsSimulationCard> cards;
}

/// Simulates the FSRS 5.2.0 seeded review and learning loop.
///
/// Omitting [parameters] uses FSRS defaults; omitting [seed] uses 42, matching
/// FSRS 5.2.0. The inputs and returned snapshots are not mutated.
FsrsSimulationResult simulateFsrsReview({
  required FsrsSimulatorConfig config,
  List<double>? parameters,
  double? desiredRetention,
  BigInt? seed,
  List<FsrsSimulationCard>? existingCards,
}) {
  late FsrsSimulationResult result;
  for (final _ in _simulateFsrsReviewSteps(
    config: config,
    parameters: parameters,
    desiredRetention: desiredRetention,
    seed: seed,
    existingCards: existingCards,
    includeCards: true,
    onComplete: (value) => result = value,
  )) {}
  return result;
}

/// Simulates FSRS cooperatively, yielding after bounded chunks of card work.
///
/// When [shouldAbort] becomes true, throws [FsrsSimulationInterrupted] after
/// the current chunk and returns no partial result.
Future<FsrsSimulationResult> simulateFsrsReviewAsync({
  required FsrsSimulatorConfig config,
  List<double>? parameters,
  double? desiredRetention,
  BigInt? seed,
  List<FsrsSimulationCard>? existingCards,
  bool Function()? shouldAbort,
  bool includeCards = true,
}) async {
  final inputParameters =
      List<double>.unmodifiable(parameters ?? config.params);
  final inputCards = await snapshotFsrsSimulationCardsAsync(
    existingCards: existingCards,
    shouldAbort: shouldAbort,
  );
  return simulateFsrsReviewAsyncFromSnapshot(
    config: config,
    parameters: inputParameters,
    desiredRetention: desiredRetention,
    seed: seed,
    existingCardsSnapshot: inputCards,
    shouldAbort: shouldAbort,
    includeCards: includeCards,
  );
}

/// Takes an immutable card snapshot while allowing cancellation to run.
/// Package-internal so optimal-retention samples can reuse one snapshot.
Future<List<FsrsSimulationCard>> snapshotFsrsSimulationCardsAsync({
  List<FsrsSimulationCard>? existingCards,
  bool Function()? shouldAbort,
}) async {
  final source = existingCards ?? const <FsrsSimulationCard>[];
  final sourceLength = source.length;
  if (shouldAbort?.call() ?? false) {
    throw const FsrsSimulationInterrupted();
  }
  final snapshot = <FsrsSimulationCard>[];
  for (var index = 0; index < sourceLength; index++) {
    snapshot.add(source[index]);
    if ((index + 1) % 256 == 0) {
      await Future<void>.delayed(Duration.zero);
      if (shouldAbort?.call() ?? false) {
        throw const FsrsSimulationInterrupted();
      }
    }
  }
  if (shouldAbort?.call() ?? false) throw const FsrsSimulationInterrupted();
  return List<FsrsSimulationCard>.unmodifiable(snapshot);
}

/// Runs a cooperative simulation from a previously captured immutable list.
/// Package-internal; callers should use [simulateFsrsReviewAsync].
Future<FsrsSimulationResult> simulateFsrsReviewAsyncFromSnapshot({
  required FsrsSimulatorConfig config,
  List<double>? parameters,
  double? desiredRetention,
  BigInt? seed,
  required List<FsrsSimulationCard> existingCardsSnapshot,
  bool Function()? shouldAbort,
  bool includeCards = true,
}) async {
  final inputParameters =
      List<double>.unmodifiable(parameters ?? config.params);
  final inputCards = existingCardsSnapshot;
  if (shouldAbort?.call() ?? false) throw const FsrsSimulationInterrupted();
  late FsrsSimulationResult result;
  for (final _ in _simulateFsrsReviewSteps(
    config: config,
    parameters: inputParameters,
    desiredRetention: desiredRetention,
    seed: seed,
    existingCards: inputCards,
    includeCards: includeCards,
    onComplete: (value) => result = value,
  )) {
    await Future<void>.delayed(Duration.zero);
    if (shouldAbort?.call() ?? false) throw const FsrsSimulationInterrupted();
  }
  return result;
}

/// A cooperative FSRS simulation was cancelled before it completed.
final class FsrsSimulationInterrupted implements Exception {
  const FsrsSimulationInterrupted();
}

Iterable<int> _simulateFsrsReviewSteps({
  required FsrsSimulatorConfig config,
  List<double>? parameters,
  double? desiredRetention,
  BigInt? seed,
  List<FsrsSimulationCard>? existingCards,
  required bool includeCards,
  required void Function(FsrsSimulationResult result) onComplete,
}) sync* {
  if (config.deckSize <= 0) {
    throw ArgumentError.value(config.deckSize, 'deckSize', 'must be positive');
  }
  if (config.learnSpan < 0 ||
      config.learnLimit < 0 ||
      config.reviewLimit < 0 ||
      config.learningStepCount < 0 ||
      config.relearningStepCount < 0) {
    throw ArgumentError('simulation spans and limits must be nonnegative');
  }
  final weights = _checkAndFill(parameters ?? config.params);
  final inputCards = existingCards ?? const <FsrsSimulationCard>[];
  if (inputCards.length > config.deckSize) {
    throw ArgumentError.value(
        inputCards.length, 'existingCards.length', 'cannot exceed deck size');
  }
  final first =
      _validateDistribution(config.firstRatingProb, 4, 'firstRatingProb');
  final review =
      _validateDistribution(config.reviewRatingProb, 3, 'reviewRatingProb');
  final learnTransitions = _transitionMatrix(
      config.learningStepTransitions, 'learningStepTransitions');
  final relearnTransitions = _transitionMatrix(
      config.relearningStepTransitions, 'relearningStepTransitions');
  final costs = _matrix(config.stateRatingCosts, 'stateRatingCosts');
  final retention = _f(desiredRetention ?? config.desiredRetention);
  final maxInterval = _f(config.maxInterval);
  final span = config.learnSpan;
  final reviews = List<int>.filled(span, 0);
  final learns = List<int>.filled(span, 0);
  final memorized = List<double>.filled(span, 0);
  final dailyCost = List<double>.filled(span, 0);
  final dueCounts = List<int>.filled(span + span ~/ 2, 0);
  final correct = List<int>.filled(span, 0);
  final introduced = List<int>.filled(span, 0);
  final rng = SeededStdRng(seed ?? BigInt.from(42));
  final cards = <_SimCard>[];

  final workChunkSize = math.max(8192, dueCounts.length);
  const maxYieldDelay = Duration(milliseconds: 8);
  final workTimer = Stopwatch()..start();
  var workInChunk = 0;

  bool recordWork([int units = 1]) {
    workInChunk += units;
    if (workInChunk < workChunkSize) return false;
    workInChunk = 0;
    if (workTimer.elapsed < maxYieldDelay) return false;
    workTimer.reset();
    return true;
  }

  for (var index = 0; index < inputCards.length; index++) {
    final card = inputCards[index];
    if (card.stability > 1e-9) cards.add(_SimCard.fromInput(card));
    if (recordWork()) yield 0;
  }
  var existingIntroduced = 0;
  for (var index = 0; index < cards.length; index++) {
    if (cards[index].lastDate != double.negativeInfinity) existingIntroduced++;
    if (recordWork()) yield 0;
  }
  if (existingIntroduced > 0) {
    for (var day = 0; day < span; day++) {
      introduced[day] += existingIntroduced;
      if (recordWork()) yield 0;
    }
  }
  for (var cardIndex = 0; cardIndex < cards.length; cardIndex++) {
    final card = cards[cardIndex];
    // Rust casts f32 to usize before checking the histogram bound; NaN and
    // negative due values therefore map to day zero.
    final index = _toUsize(card.due);
    if (index < dueCounts.length) dueCounts[index]++;
    if (recordWork()) yield 0;
  }
  if (config.learnLimit > 0) {
    final count = config.deckSize - cards.length;
    for (var index = 0; index < count; index++) {
      cards.add(_SimCard(
        id: -Int64(index),
        difficulty: double.negativeInfinity,
        stability: double.negativeInfinity,
        lastDate: double.negativeInfinity,
        due: (index ~/ config.learnLimit).toDouble(),
        interval: double.negativeInfinity,
        lapses: 0,
      ));
      if (recordWork()) yield 0;
    }
  }

  final queue = <int>[];
  final positions = List<int>.filled(cards.length, -1);
  final maxLapses = config.suspendAfterLapses ?? 0xffffffff;
  int priority(_SimCard card, bool learning) {
    final retrievability =
        _retention(weights, card.due - card.lastDate, card.stability);
    final key = config.reviewPriorityFor(
          card.toPublic(),
          retrievability: retrievability,
          randomValue:
              config.reviewPriority == FsrsSimulatorReviewPriorityMode.random
                  ? _randRange(rng, config.deckSize)
                  : null,
        ) ??
        _toI32(_f(card.difficulty * 100));
    return key;
  }

  final priorities = <int>[];
  for (var index = 0; index < cards.length; index++) {
    final card = cards[index];
    priorities.add(priority(card, card.lastDate == double.negativeInfinity));
    if (recordWork()) yield 0;
  }

  int compareIndex(int left, int right) {
    final a = cards[left];
    final b = cards[right];
    final dueCompare = _toI32(a.due).compareTo(_toI32(b.due));
    if (dueCompare != 0) return dueCompare;
    final aLearn = a.lastDate == double.negativeInfinity;
    final bLearn = b.lastDate == double.negativeInfinity;
    if (aLearn != bLearn) return aLearn ? 1 : -1;
    return priorities[left].compareTo(priorities[right]);
  }

  // PriorityQueue 2.5.0 is a max heap over Reverse((due, learn, priority)).
  // Keep its strict comparisons and pop replacement behavior for equal keys.
  int heapPriorityCompare(int left, int right) => compareIndex(right, left);

  void swapHeap(int left, int right) {
    final item = queue[left];
    queue[left] = queue[right];
    queue[right] = item;
    positions[queue[left]] = left;
    positions[queue[right]] = right;
  }

  int bubbleUp(int position) {
    final item = queue[position];
    while (position > 0) {
      final parent = (position - 1) ~/ 2;
      if (heapPriorityCompare(queue[parent], item) >= 0) break;
      queue[position] = queue[parent];
      positions[queue[position]] = position;
      position = parent;
    }
    queue[position] = item;
    positions[item] = position;
    return position;
  }

  void heapify(int position) {
    while (true) {
      final left = position * 2 + 1;
      final right = left + 1;
      var largest = position;
      if (left < queue.length &&
          heapPriorityCompare(queue[left], queue[largest]) > 0) {
        largest = left;
      }
      if (right < queue.length &&
          heapPriorityCompare(queue[right], queue[largest]) > 0) {
        largest = right;
      }
      if (largest == position) return;
      swapHeap(position, largest);
      position = largest;
    }
  }

  void upHeapify(int position) {
    final newPosition = bubbleUp(position);
    heapify(newPosition);
  }

  int popHighestPriority() {
    final removed = queue.first;
    positions[removed] = -1;
    if (queue.length == 1) {
      queue.removeLast();
      return removed;
    }
    final last = queue.removeLast();
    queue[0] = last;
    positions[last] = 0;
    heapify(0);
    return removed;
  }

  void changePriority(int cardIndex, bool isLearn) {
    priorities[cardIndex] = priority(cards[cardIndex], isLearn);
    upHeapify(positions[cardIndex]);
  }

  for (var index = 0; index < cards.length; index++) {
    queue.add(index);
    positions[index] = queue.length - 1;
    bubbleUp(queue.length - 1);
    if (recordWork()) yield 0;
  }

  while (queue.isNotEmpty) {
    if (recordWork()) yield 0;
    final cardIndex = queue.first;
    final card = cards[cardIndex];
    final dayIndex = _toUsize(card.due);
    final isLearn = card.lastDate == double.negativeInfinity;
    final lastDateIndex = _toUsize(card.lastDate);
    if (card.due >= span || card.lapses >= maxLapses) {
      if (!isLearn) {
        for (var day = math.max(0, lastDateIndex); day < span; day++) {
          memorized[day] = _add(
              memorized[day],
              _retention(
                  weights, day.toDouble() - card.lastDate, card.stability));
          if (recordWork()) yield 0;
        }
      }
      popHighestPriority();
      continue;
    }
    final todaysLearn = learns[dayIndex];
    final todaysReview = reviews[dayIndex];
    final overLimit = switch ((config.newCardsIgnoreReviewLimit, isLearn)) {
      (true, true) => todaysLearn + 1 > config.learnLimit,
      (false, true) => todaysLearn + todaysReview + 1 > config.reviewLimit ||
          todaysLearn + 1 > config.learnLimit,
      (_, false) => todaysReview + 1 > config.reviewLimit,
    };
    if (overLimit || dailyCost[dayIndex] > config.maxCostPerDay) {
      if (!isLearn) {
        dueCounts[dayIndex]--;
        if (dayIndex + 1 < dueCounts.length) dueCounts[dayIndex + 1]++;
      }
      card.due = dayIndex + 1.0;
      changePriority(cardIndex, isLearn);
      continue;
    }

    if (isLearn) {
      final rating = _ratings[_sampleWeighted(first, rng)];
      final startS = weights[rating - 1];
      final startD =
          _initDifficulty(weights, rating).clamp(_dMin, _dMax).toDouble();
      final (newS, newD, cost) = _memoryShortTerm(
        weights,
        startS,
        startD,
        rating,
        costs[0],
        learnTransitions,
        config.learningStepCount,
        rng,
      );
      card.stability = newS;
      card.difficulty = newD;
      learns[dayIndex]++;
      dailyCost[dayIndex] = _add(dailyCost[dayIndex], cost);
      for (var day = dayIndex; day < span; day++) {
        introduced[day]++;
        if (recordWork()) yield 0;
      }
    } else {
      final lastStability = card.stability;
      final retrievability =
          _retention(weights, card.due - card.lastDate, card.stability);
      final forget = _nextDouble(rng) >= retrievability;
      if (forget) card.lapses++;
      if (!forget) correct[dayIndex]++;
      final rating = forget ? 1 : _sampleWeighted(review, rng) + 2;
      late final (double, double, double) updated;
      if (forget) {
        final failedS = _stabilityFailure(
            weights, lastStability, retrievability, card.difficulty);
        final failedD = _nextDifficulty(weights, card.difficulty, rating);
        final (newS, newD, shortCost) = _memoryShortTerm(
          weights,
          failedS,
          failedD,
          null,
          costs[2],
          relearnTransitions,
          config.relearningStepCount,
          rng,
        );
        updated = (newS, newD, _add(costs[1][rating - 1], shortCost));
      } else {
        updated = (
          _stabilitySuccess(
              weights, lastStability, retrievability, card.difficulty, rating),
          _nextDifficulty(weights, card.difficulty, rating),
          costs[1][rating - 1],
        );
      }
      reviews[dayIndex]++;
      dailyCost[dayIndex] = _add(dailyCost[dayIndex], updated.$3);
      for (var day = math.max(0, lastDateIndex); day < dayIndex; day++) {
        memorized[day] = _add(
            memorized[day],
            _retention(
                weights, day.toDouble() - card.lastDate, card.stability));
        if (recordWork()) yield 0;
      }
      card.stability = updated.$1;
      card.difficulty = updated.$2;
    }

    var interval = _nextInterval(weights, card.stability, retention)
        .roundToDouble()
        .clamp(1.0, maxInterval)
        .toDouble();
    card.lastDate = dayIndex.toDouble();
    card.interval = interval;
    card.due = _f(dayIndex + interval);
    final callback = config.postScheduling;
    if (callback != null) {
      if (recordWork(dueCounts.length)) yield 0;
      // Core draws a u64 seed from the same stream before invoking this hook.
      interval = _f(callback.apply(
        interval: card.interval,
        maxInterval: maxInterval,
        today: dayIndex,
        dueCountPerDay: List.unmodifiable(dueCounts),
        fuzzSeed:
            BigInt.from(rng.nextWord()) | (BigInt.from(rng.nextWord()) << 32),
      ));
      card.interval = interval;
      card.due = _f(dayIndex + interval);
    }
    if (card.due < dueCounts.length) {
      final index = _toUsize(card.due);
      if (index < dueCounts.length) dueCounts[index]++;
    }
    changePriority(cardIndex, false);
  }

  yield 0;
  final publicCards = <FsrsSimulationCard>[];
  if (includeCards) {
    for (final card in cards) {
      publicCards.add(card.toPublic());
      if (recordWork()) yield 0;
    }
  }
  onComplete(FsrsSimulationResult(
    memorizedCountPerDay: memorized,
    reviewCountPerDay: reviews,
    learnCountPerDay: learns,
    costPerDay: dailyCost,
    correctCountPerDay: correct,
    introducedCountPerDay: introduced,
    cards: publicCards,
  ));
}

/// Computes FSRS 5.2.0 retrievability at [daysElapsed] for [stability].
///
/// Uses the same validated parameter conversion and Float32 operations as the
/// simulator, for collection projections that do not run review events.
double computeFsrsRetention({
  required List<double> parameters,
  required double daysElapsed,
  required double stability,
}) =>
    _retention(_checkAndFill(parameters), daysElapsed, stability);

/// Validates and fills FSRS parameters with the same conversion used by the
/// simulator.
List<double> checkAndFillFsrsSimulationParameters(List<double> parameters) =>
    _checkAndFill(parameters);

class _SimCard {
  _SimCard(
      {required this.id,
      required this.difficulty,
      required this.stability,
      required this.lastDate,
      required this.due,
      required this.interval,
      required this.lapses});
  factory _SimCard.fromInput(FsrsSimulationCard card) => _SimCard(
        id: card.id,
        difficulty: _f(card.difficulty),
        stability: _f(card.stability),
        lastDate: _f(card.lastDate),
        due: _f(card.due),
        interval: _f(card.interval),
        lapses: card.lapses,
      );
  final Int64 id;
  double difficulty, stability, lastDate, due, interval;
  int lapses;
  FsrsSimulationCard toPublic() => FsrsSimulationCard(
        id: id,
        difficulty: difficulty,
        stability: stability,
        lastDate: lastDate,
        due: due,
        interval: interval,
        lapses: lapses,
      );
}

List<double> _checkAndFill(List<double> source) {
  var values = source.map(_f).toList();
  if (values.isEmpty) {
    values = [
      0.212,
      1.2931,
      2.3065,
      8.2956,
      6.4133,
      0.8334,
      3.0194,
      0.001,
      1.8722,
      0.1666,
      0.796,
      1.4835,
      0.0614,
      0.2629,
      1.6483,
      0.6014,
      1.8729,
      0.5425,
      0.0912,
      0.0658,
      0.1542
    ].map(_f).toList();
  } else if (values.length == 17) {
    values[4] = _f(values[4] + _f(values[5] * 2));
    values[5] = _f(math.log(_f(values[5] * 3 + 1)) / 3);
    values[6] = _f(values[6] + 0.5);
    values.addAll([0.0, 0.0, 0.0, 0.5].map(_f));
  } else if (values.length == 19) {
    values.addAll([0.0, 0.5].map(_f));
  } else if (values.length != 21) {
    throw ArgumentError('invalid FSRS parameter length');
  }
  if (values.any((value) => !value.isFinite))
    throw ArgumentError('invalid FSRS parameters');
  return values;
}

List<double> _validateDistribution(
    List<double> values, int length, String name) {
  if (values.length != length || values.any((x) => !x.isFinite || x < 0)) {
    throw ArgumentError.value(
        values, name, 'must contain valid nonnegative weights');
  }
  final converted = values.map(_f).toList();
  final total = converted.fold<double>(0.0, _add);
  if (converted.any((x) => !x.isFinite || x < 0) ||
      !total.isFinite ||
      total <= 0) {
    throw ArgumentError.value(
        values, name, 'must contain valid nonnegative Float32 weights');
  }
  return converted;
}

List<List<double>> _matrix(List<List<double>> values, String name) {
  if (values.length != 3 ||
      values.any(
          (row) => row.length != 4 || row.any((x) => !x.isFinite || x < 0))) {
    throw ArgumentError.value(
        values, name, 'must be a 3 by 4 matrix of finite nonnegative values');
  }
  final converted = values.map((row) => row.map(_f).toList()).toList();
  if (converted.any((row) => row.any((x) => !x.isFinite || x < 0))) {
    throw ArgumentError.value(
        values, name, 'must contain finite nonnegative Float32 values');
  }
  return converted;
}

List<List<double>> _transitionMatrix(List<List<double>> values, String name) {
  final result = _matrix(values, name);
  for (final row in result) {
    final total = row.fold<double>(0.0, _add);
    if (!total.isFinite || total <= 0) {
      throw ArgumentError.value(
          values, name, 'each transition row must have positive finite weight');
    }
  }
  return result;
}

int _sampleWeighted(List<double> weights, SeededStdRng rng) {
  var total = 0.0;
  for (final weight in weights) {
    total = _add(total, weight);
  }
  final sample = _f(_unitFloat(rng) * total);
  var cumulative = 0.0;
  for (var i = 0; i < weights.length; i++) {
    cumulative = _add(cumulative, weights[i]);
    if (sample < cumulative || i == weights.length - 1) return i;
  }
  return weights.length - 1;
}

double _unitFloat(SeededStdRng rng) {
  final bits = 0x3f800000 | (rng.nextWord() >> 9);
  final data = ByteData(4)..setUint32(0, bits, Endian.little);
  return data.getFloat32(0, Endian.little) - 1;
}

double _nextDouble(SeededStdRng rng) {
  final lowWord = rng.nextWord();
  final highWord = rng.nextWord();
  // rand 0.9.4 forms next_u64 as low | high << 32, then takes its top 53 bits.
  final bits = (highWord << 21) | (lowWord >> 11);
  return bits / 9007199254740992.0;
}

int _randRange(SeededStdRng rng, int bound) =>
    rand094RandomRangeU32(bound, rng.nextWord);

double _initDifficulty(List<double> w, int rating) =>
    _f(_f(w[4] - _f(math.exp(_f(w[5] * (rating - 1))))) + 1);
double _nextDifficulty(List<double> w, double d, int rating) {
  final delta = _f(-w[6] * (rating - 3));
  final damped = _f(_f(_f(10 - d) / 9) * delta);
  final current = _f(d + damped);
  final init = _initDifficulty(w, 4);
  final revert = _f(1 - w[7]);
  return _f((_f(_f(w[7] * init) + _f(revert * current))).clamp(_dMin, _dMax));
}

double _stabilitySuccess(
    List<double> w, double s, double r, double d, int rating) {
  final hard = rating == 2 ? w[15] : 1.0;
  final easy = rating == 4 ? w[16] : 1.0;
  var x = _f(_exp(w[8]) * _f(11 - d));
  x = _f(x * _pow(s, -w[9]));
  final retentionDelta = _f(1 - r);
  x = _f(x * _f(_exp(_f(retentionDelta * w[10])) - 1));
  x = _f(x * hard);
  // Both operands are Float32; the double intermediate retains the exact
  // product before the final Float32 conversion, matching Rust's mul_add.
  return _f((_f(s * _f(x * easy + 1))).clamp(_sMin, _sMax));
}

double _stabilityFailure(List<double> w, double s, double r, double d) {
  final minimum = _f(s / _exp(_f(w[17] * w[18])));
  var value = _f(w[11] * _pow(d, -w[12]));
  value = _f(value * _f(_pow(_f(s + 1), w[13]) - 1));
  value = _f(value * _exp(_f(_f(1 - r) * w[14])));
  return _f(math.min(value, minimum).clamp(_sMin, _sMax));
}

double _stabilityShort(List<double> w, double s, int rating) {
  final ratingDelta = _f(_f(rating - 3) + w[18]);
  final exponent = _f(w[17] * ratingDelta);
  final increment = _f(_exp(exponent) * _pow(s, -w[19]));
  final multiplier = rating >= 3 ? math.max(increment, 1.0) : increment;
  return _f((_f(s * multiplier)).clamp(_sMin, _sMax));
}

(double, double, double) _memoryShortTerm(
    List<double> w,
    double s,
    double d,
    int? initialRating,
    List<double> ratingCosts,
    List<List<double>> transitions,
    int stepCount,
    SeededStdRng rng) {
  var consecutive = 0;
  var rating = initialRating ?? 1;
  var cost = initialRating == null ? 0.0 : ratingCosts[rating - 1];
  var newS = s, newD = d;
  final maximum = rating > 2 ? math.max(0, stepCount - 1) : stepCount;
  for (var step = 0; step < _maxSteps; step++) {
    if (consecutive >= maximum || rating >= 4) break;
    rating = _ratings[_sampleWeighted(transitions[rating - 1], rng)];
    newS = _stabilityShort(w, newS, rating);
    newD = _nextDifficulty(w, newD, rating);
    cost = _add(cost, ratingCosts[rating - 1]);
    if (rating > 2) {
      consecutive++;
    } else if (rating == 1) {
      consecutive = 0;
    }
  }
  return (_f(newS.clamp(_sMin, _sMax)), _f(newD.clamp(_dMin, _dMax)), cost);
}

double _retention(List<double> w, double t, double s) {
  final decay = _f(-w[20]);
  final factor = _f(_pow(0.9, _f(1 / decay)) - 1);
  final ratio = _f(_f(t) / _f(s));
  // Rust uses `mul_add` for the final multiply/add after Float32 division.
  return _pow(_f(ratio * factor + 1), decay);
}

double _nextInterval(List<double> w, double stability, double desired) {
  final decay = _f(-w[20]);
  final factor = _f(_pow(0.9, _f(1 / decay)) - 1);
  return _f(_f(stability / factor) * _f(_pow(desired, _f(1 / decay)) - 1));
}

double _pow(double a, double b) => _f(math.pow(_f(a), _f(b)).toDouble());
double _exp(double value) => _f(math.exp(_f(value)));
double _add(double a, double b) => _f(_f(a) + _f(b));
double _f(double value) => (Float32List(1)..[0] = value)[0];
int _toI32(double value) {
  if (value.isNaN) return 0;
  if (value >= 0x7fffffff) return 0x7fffffff;
  if (value <= -0x80000000) return -0x80000000;
  return value.toInt();
}

int _toUsize(double value) {
  if (value.isNaN || value <= 0) return 0;
  // Collection lengths and indexes are signed 32-bit-sized on all supported
  // Dart targets; saturating here also avoids an inexact JS integer literal.
  if (!value.isFinite || value >= 0x7fffffff) {
    return 0x7fffffff;
  }
  return value.toInt();
}
