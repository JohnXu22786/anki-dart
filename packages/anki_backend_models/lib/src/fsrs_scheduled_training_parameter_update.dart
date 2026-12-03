// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_adam.dart';
import 'fsrs_cosine_annealing_lr.dart';
import 'fsrs_training_parameter_update.dart';

/// Immutable result of one scheduled FSRS training batch update.
class FsrsScheduledTrainingParameterUpdateResult {
  FsrsScheduledTrainingParameterUpdateResult({
    required this.learningRate,
    required List<double> parameters,
    required this.state,
    required this.schedulerStepCount,
  }) : parameters = List<double>.unmodifiable(parameters);

  /// Learning rate produced by this batch's scheduler step.
  final double learningRate;

  /// Clipped parameter snapshot after the Adam update.
  final List<double> parameters;

  /// Adam moments produced by the update, before parameter clipping.
  final FsrsAdamState state;

  /// Scheduler step count after this batch's single advancement.
  final int schedulerStepCount;
}

/// Advances [scheduler] once, then applies one already-differentiated batch.
///
/// This preserves FSRS 5.2.0's source order: the learning-rate scheduler steps
/// before gradient masking, Adam, and clipping. If parameter-update validation
/// fails, the scheduler has still advanced. The caller owns scheduler
/// construction, batch iteration, and gradient calculation, and retains the
/// advanced scheduler for the next batch. Caller-owned inputs are not mutated.
FsrsScheduledTrainingParameterUpdateResult
    updateFsrsTrainingParametersForScheduledBatch(
  FsrsCosineAnnealingLr scheduler,
  List<double> parameters,
  List<double> gradients, {
  FsrsAdamState? state,
  required bool freezeInitialStability,
  required bool freezeShortTermStability,
  required int numRelearningSteps,
}) {
  final learningRate = scheduler.step();
  final update = updateFsrsTrainingParameters(
    parameters,
    gradients,
    state: state,
    learningRate: learningRate,
    freezeInitialStability: freezeInitialStability,
    freezeShortTermStability: freezeShortTermStability,
    numRelearningSteps: numRelearningSteps,
  );
  return FsrsScheduledTrainingParameterUpdateResult(
    learningRate: learningRate,
    parameters: update.parameters,
    state: update.state,
    schedulerStepCount: scheduler.stepCount,
  );
}
