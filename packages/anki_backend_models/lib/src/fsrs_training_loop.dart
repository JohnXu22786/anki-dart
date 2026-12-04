// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_adam.dart';
import 'fsrs_best_model_selection.dart';
import 'fsrs_cosine_annealing_lr.dart';
import 'fsrs_training_batch_loader.dart';
import 'fsrs_training_epoch.dart';
import 'fsrs_training_progress.dart';
import 'fsrs_training_validation_epoch.dart';

/// Outcome of the FSRS training loop.
///
/// [interrupted] corresponds to FSRS 5.2.0 returning
/// `FSRSError::Interrupted`, rather than a successful fitted model.
enum FsrsTrainingLoopOutcome { completed, interrupted }

/// Immutable final snapshot of a multi-epoch FSRS training loop.
class FsrsTrainingLoopResult {
  FsrsTrainingLoopResult({
    required FsrsBestModelSnapshot bestModel,
    required List<double> parameters,
    required this.state,
    required this.progress,
    required this.attemptedEpochCount,
    required this.completedEpochCount,
    required this.schedulerStepCount,
    required this.outcome,
  })  : bestModel = FsrsBestModelSnapshot(
          validationLoss: bestModel.validationLoss,
          parameters: bestModel.parameters,
        ),
        parameters = List<double>.unmodifiable(parameters);

  /// Best validation snapshot reached during the loop.
  final FsrsBestModelSnapshot bestModel;

  /// Last training parameters, or the supplied parameters if no batch ran.
  final List<double> parameters;

  /// Last Adam state, or the supplied state if no batch ran.
  final FsrsAdamState? state;

  /// Last training progress snapshot, or the supplied snapshot for zero epochs.
  final FsrsTrainingProgress progress;

  /// Number of epoch pairs entered before completion or interruption.
  final int attemptedEpochCount;

  /// Number of epoch pairs whose source-ordered body returned.
  ///
  /// A training interruption leaves its epoch incomplete. A validation
  /// interruption returns from that epoch's validation pass, so the outer
  /// iteration completes; a later epoch may still observe the shared abort.
  final int completedEpochCount;

  /// Scheduler step count after the last attempted update.
  final int schedulerStepCount;

  /// Completed training or the source's interrupted error outcome.
  final FsrsTrainingLoopOutcome outcome;

  bool get interrupted => outcome == FsrsTrainingLoopOutcome.interrupted;
}

/// Runs the caller-configured FSRS 5.2.0 outer epoch loop.
///
/// Each epoch delegates exactly once to [runFsrsTrainingValidationEpoch],
/// carrying its training parameters, Adam state, progress, and best model
/// forward. The caller owns model and loader creation, scheduler setup, and
/// progress lifecycle. A latched shared abort state is used by both phases:
/// training interruption skips that epoch's validation, while validation
/// interruption does not prevent the next epoch from starting. That next
/// epoch can therefore optimize one batch before its post-update callback sees
/// the already-requested interruption, matching FSRS 5.2.0 source order.
///
/// Loader permutations, scheduler steps, and optimizer updates are not rolled
/// back if an exception propagates. Zero epochs consume no loader permutations
/// and return the supplied model and progress state unchanged.
FsrsTrainingLoopResult runFsrsTrainingLoop({
  required FsrsTrainingBatchLoader trainingLoader,
  required FsrsTrainingBatchLoader validationLoader,
  required List<double> parameters,
  required List<double> initialParameters,
  required List<double> parameterStddevs,
  required FsrsCosineAnnealingLr scheduler,
  FsrsAdamState? state,
  required int totalSize,
  required double gamma,
  required bool freezeInitialStability,
  required bool freezeShortTermStability,
  required int numRelearningSteps,
  required FsrsTrainingProgress progress,
  required int trainingSplitIndex,
  required int numEpochs,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbort,
  required FsrsBestModelSnapshot currentBest,
}) {
  if (numEpochs < 0) {
    throw ArgumentError.value(numEpochs, 'numEpochs', 'must be nonnegative');
  }

  var currentParameters = parameters;
  var currentState = state;
  var currentProgress = progress;
  var bestModel = currentBest;
  var abortRequested = false;
  var attemptedEpochCount = 0;
  var completedEpochCount = 0;
  var outcome = FsrsTrainingLoopOutcome.completed;

  bool readAbortState() {
    if (!abortRequested && (shouldAbort?.call() ?? false)) {
      abortRequested = true;
    }
    return abortRequested;
  }

  for (var epoch = 1; epoch <= numEpochs; epoch++) {
    attemptedEpochCount++;
    final result = runFsrsTrainingValidationEpoch(
      trainingLoader: trainingLoader,
      validationLoader: validationLoader,
      parameters: currentParameters,
      initialParameters: initialParameters,
      parameterStddevs: parameterStddevs,
      scheduler: scheduler,
      state: currentState,
      totalSize: totalSize,
      gamma: gamma,
      freezeInitialStability: freezeInitialStability,
      freezeShortTermStability: freezeShortTermStability,
      numRelearningSteps: numRelearningSteps,
      epoch: epoch,
      epochTotal: numEpochs,
      progress: currentProgress,
      trainingSplitIndex: trainingSplitIndex,
      onProgress: onProgress,
      shouldAbortTraining: readAbortState,
      currentBest: bestModel,
      shouldAbortValidation: readAbortState,
    );

    currentParameters = result.training.parameters;
    currentState = result.training.state;
    currentProgress = result.training.progress;
    bestModel = result.bestModel;

    if (result.training.interrupted) {
      outcome = FsrsTrainingLoopOutcome.interrupted;
      break;
    }

    completedEpochCount++;
    if (epoch == numEpochs && result.validation.interrupted) {
      outcome = FsrsTrainingLoopOutcome.interrupted;
    }
  }

  return FsrsTrainingLoopResult(
    bestModel: bestModel,
    parameters: currentParameters,
    state: currentState,
    progress: currentProgress,
    attemptedEpochCount: attemptedEpochCount,
    completedEpochCount: completedEpochCount,
    schedulerStepCount: scheduler.stepCount,
    outcome: outcome,
  );
}

/// Async counterpart to [runFsrsTrainingLoop]. It preserves source ordering
/// while the epoch pipeline yields between each training and validation batch.
/// If cancellation interrupts validation, it stops before the next epoch so
/// the responsive UI path does not publish another training batch after cancel.
Future<FsrsTrainingLoopResult> runFsrsTrainingLoopAsync({
  required FsrsTrainingBatchLoader trainingLoader,
  required FsrsTrainingBatchLoader validationLoader,
  required List<double> parameters,
  required List<double> initialParameters,
  required List<double> parameterStddevs,
  required FsrsCosineAnnealingLr scheduler,
  FsrsAdamState? state,
  required int totalSize,
  required double gamma,
  required bool freezeInitialStability,
  required bool freezeShortTermStability,
  required int numRelearningSteps,
  required FsrsTrainingProgress progress,
  required int trainingSplitIndex,
  required int numEpochs,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbort,
  required FsrsBestModelSnapshot currentBest,
}) async {
  if (numEpochs < 0) {
    throw ArgumentError.value(numEpochs, 'numEpochs', 'must be nonnegative');
  }

  var currentParameters = parameters;
  var currentState = state;
  var currentProgress = progress;
  var bestModel = currentBest;
  var abortRequested = false;
  var attemptedEpochCount = 0;
  var completedEpochCount = 0;
  var outcome = FsrsTrainingLoopOutcome.completed;

  bool readAbortState() {
    if (!abortRequested && (shouldAbort?.call() ?? false)) {
      abortRequested = true;
    }
    return abortRequested;
  }

  for (var epoch = 1; epoch <= numEpochs; epoch++) {
    attemptedEpochCount++;
    final result = await runFsrsTrainingValidationEpochAsync(
      trainingLoader: trainingLoader,
      validationLoader: validationLoader,
      parameters: currentParameters,
      initialParameters: initialParameters,
      parameterStddevs: parameterStddevs,
      scheduler: scheduler,
      state: currentState,
      totalSize: totalSize,
      gamma: gamma,
      freezeInitialStability: freezeInitialStability,
      freezeShortTermStability: freezeShortTermStability,
      numRelearningSteps: numRelearningSteps,
      epoch: epoch,
      epochTotal: numEpochs,
      progress: currentProgress,
      trainingSplitIndex: trainingSplitIndex,
      onProgress: onProgress,
      shouldAbortTraining: readAbortState,
      currentBest: bestModel,
      shouldAbortValidation: readAbortState,
    );

    currentParameters = result.training.parameters;
    currentState = result.training.state;
    currentProgress = result.training.progress;
    bestModel = result.bestModel;

    if (result.training.interrupted) {
      outcome = FsrsTrainingLoopOutcome.interrupted;
      break;
    }

    completedEpochCount++;
    if (result.validation.interrupted) {
      outcome = FsrsTrainingLoopOutcome.interrupted;
      break;
    }
  }

  return FsrsTrainingLoopResult(
    bestModel: bestModel,
    parameters: currentParameters,
    state: currentState,
    progress: currentProgress,
    attemptedEpochCount: attemptedEpochCount,
    completedEpochCount: completedEpochCount,
    schedulerStepCount: scheduler.stepCount,
    outcome: outcome,
  );
}
