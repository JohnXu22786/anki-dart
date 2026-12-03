// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_adam.dart';
import 'fsrs_cosine_annealing_lr.dart';
import 'fsrs_training_batch.dart';
import 'fsrs_training_batch_gradients.dart';
import 'fsrs_training_parameter_update.dart';

/// Immutable evidence returned after one FSRS training-batch optimization step.
class FsrsTrainingBatchStepResult {
  FsrsTrainingBatchStepResult({
    required this.learningRate,
    required List<double> gradients,
    required List<double> parameters,
    required this.state,
    required this.schedulerStepCount,
  })  : gradients = List<double>.unmodifiable(gradients),
        parameters = List<double>.unmodifiable(parameters);

  /// Learning rate scheduled for this batch.
  final double learningRate;

  /// Objective gradient before the configured freeze masks are applied.
  final List<double> gradients;

  /// Clipped parameter snapshot to use for the next batch.
  final List<double> parameters;

  /// Adam moments and update count to use for the next batch.
  final FsrsAdamState state;

  /// Scheduler step count after this batch's advancement.
  final int schedulerStepCount;
}

/// Calculates and applies one source-ordered FSRS 5.2.0 training batch step.
///
/// The caller supplies the already-packed [batch], current and initial model
/// parameters, parameter standard deviations, and mutable scheduler. The
/// scheduler advances before batch gradients are calculated, then the batch's
/// Sum weighted BCE plus batch-scaled L2 gradient is passed through the
/// existing freeze-mask, Adam, and parameter-clipping update. The returned
/// gradient is the unmasked objective gradient. Caller-owned inputs and
/// optional [state] are not mutated; returned vectors and Adam moments are
/// immutable snapshots. A zero scheduled learning rate remains valid and
/// still advances Adam moments and runs clipping.
FsrsTrainingBatchStepResult optimizeFsrsTrainingBatch(
  FsrsTrainingBatch batch,
  List<double> currentParameters,
  List<double> initialParameters,
  List<double> parameterStddevs,
  FsrsCosineAnnealingLr scheduler, {
  FsrsAdamState? state,
  required int totalSize,
  required double gamma,
  required bool freezeInitialStability,
  required bool freezeShortTermStability,
  required int numRelearningSteps,
}) {
  final learningRate = scheduler.step();
  final gradients = calculateFsrsTrainingBatchGradients(
    batch,
    currentParameters,
    initialParameters,
    parameterStddevs,
    batchSize: batch.deltaTs.length,
    totalSize: totalSize,
    gamma: gamma,
  );
  final update = updateFsrsTrainingParameters(
    currentParameters,
    gradients,
    state: state,
    learningRate: learningRate,
    freezeInitialStability: freezeInitialStability,
    freezeShortTermStability: freezeShortTermStability,
    numRelearningSteps: numRelearningSteps,
  );

  return FsrsTrainingBatchStepResult(
    learningRate: learningRate,
    gradients: gradients,
    parameters: update.parameters,
    state: update.state,
    schedulerStepCount: scheduler.stepCount,
  );
}
