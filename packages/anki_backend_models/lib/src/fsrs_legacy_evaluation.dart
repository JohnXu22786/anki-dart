// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'fsrs_binary_cross_entropy.dart';
import 'fsrs_training_batch.dart';
import 'fsrs_training_items.dart';
import 'fsrs_training_predictions.dart';
import 'fsrs_compute_parameters.dart';
import 'fsrs_parameter_clipping.dart';

/// Processed item counts published after one legacy evaluation chunk.
class FsrsEvaluationProgress {
  const FsrsEvaluationProgress({required this.current, required this.total});

  final int current;
  final int total;
}

/// Metrics returned by the pure FSRS 5.2.0 legacy parameter evaluator.
class FsrsLegacyEvaluationMetrics {
  const FsrsLegacyEvaluationMetrics({
    required this.logLoss,
    required this.rmseBins,
  });

  /// Weighted binary cross entropy using Burn's `Reduction::Auto`.
  final double logLoss;

  /// Core's binned RMSE metric, before any UI percentage conversion.
  final double rmseBins;
}

/// Typed equivalent of FSRS 5.2.0 `FSRSError::NotEnoughData`.
final class FsrsEvaluationNotEnoughData implements Exception {
  const FsrsEvaluationNotEnoughData();

  @override
  String toString() => 'FsrsEvaluationNotEnoughData (FSRSError::NotEnoughData)';
}

/// Evaluates prepared, caller-ordered review histories with legacy FSRS 5.2.0.
/// The supplied 21-value vector is clipped using Core's default model
/// configuration before predictions are made.
///
/// This pure model operation does not gather collection data or mutate storage.
/// Each 512-item chunk is reported after it has been evaluated. Returning false
/// from [onProgress] throws [FsrsTrainingInterrupted] after publishing that
/// chunk's processed and total item counts.
FsrsLegacyEvaluationMetrics evaluateFsrsParametersLegacy(
  List<FsrsTrainingItem> items,
  List<double> parameters, {
  bool Function(FsrsEvaluationProgress progress)? onProgress,
}) {
  final evaluator = _FsrsLegacyEvaluator(items, parameters);
  for (var start = 0; start < items.length; start += 512) {
    evaluator.evaluateChunk(start, math.min(start + 512, items.length));
    evaluator.publishProgress(onProgress);
  }
  return evaluator.finish();
}

/// Asynchronously evaluates prepared histories using the same predictions and
/// metric arithmetic as [evaluateFsrsParametersLegacy]. It yields to the event
/// loop after each reported 512-item chunk so collection/UI work can run.
Future<FsrsLegacyEvaluationMetrics> evaluateFsrsParametersLegacyAsync(
  List<FsrsTrainingItem> items,
  List<double> parameters, {
  bool Function(FsrsEvaluationProgress progress)? onProgress,
}) async {
  final evaluator = _FsrsLegacyEvaluator(items, parameters);
  for (var start = 0; start < items.length; start += 512) {
    evaluator.evaluateChunk(start, math.min(start + 512, items.length));
    evaluator.publishProgress(onProgress);
    await Future<void>.delayed(Duration.zero);
  }
  return evaluator.finish();
}

final class _FsrsLegacyEvaluator {
  _FsrsLegacyEvaluator(List<FsrsTrainingItem> items, List<double> parameters)
      : _items = items {
    if (parameters.length != 21) {
      throw ArgumentError.value(
        parameters.length,
        'parameters.length',
        'must contain exactly 21 FSRS training values',
      );
    }
    final parameterStorage = Float32List(1);
    for (var index = 0; index < parameters.length; index++) {
      parameterStorage[0] = parameters[index];
      if (!parameters[index].isFinite || !parameterStorage[0].isFinite) {
        throw ArgumentError.value(
          parameters[index],
          'parameters[$index]',
          'must be finite as a Float32 value',
        );
      }
    }
    if (items.isEmpty) throw const FsrsEvaluationNotEnoughData();

    // FSRS::new uses the default ModelConfig: one relearning step and short-term
    // stability disabled, so inference clips this exact model vector first.
    _clippedParameters = clipFsrsParameters(
      parameters,
      numRelearningSteps: 1,
      enableShortTerm: false,
    );
    _weightedItems = weightFsrsTrainingItemsByRecency(items);
  }

  final List<FsrsTrainingItem> _items;
  late final List<double> _clippedParameters;
  late final List<WeightedFsrsTrainingItem> _weightedItems;
  final List<double> _predicted = [];
  final List<double> _labels = [];
  final List<double> _weights = [];
  final Map<(int, int, int), _FsrsEvaluationBin> _bins = {};
  var _current = 0;

  void evaluateChunk(int start, int end) {
    final chunk = _weightedItems.sublist(start, end);
    final batch = packFsrsTrainingBatch(chunk);
    final chunkPredictions = predictFsrsTrainingBatchRetrievability(
      batch,
      _clippedParameters,
    );
    _predicted.addAll(chunkPredictions);
    _labels.addAll(batch.labels.map((label) => label.toDouble()));
    _weights.addAll(batch.weights);

    for (var index = 0; index < chunk.length; index++) {
      final weightedItem = chunk[index];
      final key = _rMatrixIndex(weightedItem.item);
      final bin = _bins.putIfAbsent(key, _FsrsEvaluationBin.new);
      bin.add(
        chunkPredictions[index],
        batch.labels[index],
        weightedItem.weight,
      );
    }

    _current += chunk.length;
  }

  void publishProgress(
    bool Function(FsrsEvaluationProgress progress)? onProgress,
  ) {
    final progress = FsrsEvaluationProgress(
      current: _current,
      total: _items.length,
    );
    if (onProgress != null && !onProgress(progress)) {
      throw const FsrsTrainingInterrupted();
    }
  }

  FsrsLegacyEvaluationMetrics finish() {
    final storage = Float32List(1);
    double f32(double value) {
      storage[0] = value;
      return storage[0];
    }

    var weightedSquaredError = 0.0;
    var totalBinWeight = 0.0;
    for (final bin in _bins.values) {
      final predictedRecall = f32(bin.predicted / bin.count);
      final actualRecall = f32(bin.actual / bin.count);
      final error = f32(predictedRecall - actualRecall);
      final squaredError = f32(error * error);
      weightedSquaredError = f32(
        weightedSquaredError + f32(squaredError * bin.weight),
      );
      totalBinWeight = f32(totalBinWeight + bin.weight);
    }
    final meanSquaredError = f32(weightedSquaredError / totalBinWeight);
    final rmseBins = f32(math.sqrt(meanSquaredError));
    final logLoss = calculateFsrsBinaryCrossEntropy(
      _predicted,
      _labels,
      _weights,
      reduction: FsrsBceReduction.auto,
    );
    return FsrsLegacyEvaluationMetrics(logLoss: logLoss, rmseBins: rmseBins);
  }
}

(int, int, int) _rMatrixIndex(FsrsTrainingItem item) {
  final reviews = item.reviews;
  if (reviews.isEmpty) {
    throw ArgumentError.value(
      item,
      'items',
      'each FSRS training item must contain at least one review',
    );
  }
  final currentDelta = reviews.last.deltaT.toDouble();
  int roundPositive(double value) => value.round();
  final deltaTBin = currentDelta == 0
      ? 0
      : roundPositive(
          (2.48 *
                  math.pow(
                    3.62,
                    (math.log(currentDelta) / math.log(3.62)).floor(),
                  ) *
                  100.0)
              .toDouble(),
        );
  final longTermReviewCount =
      reviews.where((review) => review.deltaT > 0).length;
  final length = longTermReviewCount + 1.0;
  final lengthBin = roundPositive(
    1.99 * math.pow(1.89, (math.log(length) / math.log(1.89)).floor()),
  );
  final lapses = reviews
      .take(reviews.length - 1)
      .where((review) => review.rating == 1 && review.deltaT > 0)
      .length;
  final lapseBin = lapses == 0
      ? 0
      : roundPositive(
          (1.65 * math.pow(1.73, (math.log(lapses) / math.log(1.73)).floor()))
              .toDouble(),
        );
  return (deltaTBin, lengthBin, lapseBin);
}

final class _FsrsEvaluationBin {
  double predicted = 0;
  double actual = 0;
  double count = 0;
  double weight = 0;

  void add(double prediction, int label, double itemWeight) {
    final storage = Float32List(1);
    double f32(double value) {
      storage[0] = value;
      return storage[0];
    }

    predicted = f32(predicted + f32(prediction));
    actual = f32(actual + f32(label.toDouble()));
    count = f32(count + 1.0);
    weight = f32(weight + f32(itemWeight));
  }
}
