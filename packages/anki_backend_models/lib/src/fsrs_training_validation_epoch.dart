// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_best_model_selection.dart';
import 'fsrs_adam.dart';
import 'fsrs_cosine_annealing_lr.dart';
import 'fsrs_training_batch_loader.dart';
import 'fsrs_training_epoch.dart';
import 'fsrs_training_progress.dart';
import 'fsrs_validation_pass.dart';

/// Immutable result of composing one FSRS training epoch and validation pass.
class FsrsTrainingValidationEpochResult {
  const FsrsTrainingValidationEpochResult({
    required this.training,
    required this.validation,
    required this.interrupted,
  });

  /// The training phase's final parameters, optimizer, scheduler, and progress.
  final FsrsTrainingEpochResult training;

  /// The validation phase's loss, selection decision, and best-model snapshot.
  final FsrsValidationPassResult validation;

  /// Whether either the training or validation phase was interrupted.
  final bool interrupted;

  /// Best-model snapshot after this paired epoch.
  FsrsBestModelSnapshot get bestModel => validation.bestModel;
}

/// Runs one source-ordered FSRS 5.2.0 training and validation epoch.
///
/// Training consumes exactly one next iterator from [trainingLoader]. Its final
/// parameters, Adam state, scheduler advancement, and progress are returned
/// unchanged in the training snapshot. The validation helper is then invoked
/// once with those parameters and [currentBest]. If training was interrupted,
/// validation follows its interrupted-entry path without creating an iterator
/// or advancing validation RNG. Otherwise it consumes one validation traversal
/// and makes the strict lower-loss best-model decision. Validation abort is
/// checked after each scored batch, preserving partial loss and selection. Any
/// exceptions propagate without rolling back loader, scheduler, or optimizer
/// side effects. Outer multi-epoch orchestration, progress locks and async
/// cancellation publication, collection integration, and UI remain caller-
/// owned.
FsrsTrainingValidationEpochResult runFsrsTrainingValidationEpoch({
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
  required int epoch,
  required int epochTotal,
  required FsrsTrainingProgress progress,
  required int trainingSplitIndex,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbortTraining,
  required FsrsBestModelSnapshot currentBest,
  FsrsValidationAbortCallback? shouldAbortValidation,
}) {
  final training = trainFsrsTrainingEpoch(
    loader: trainingLoader,
    parameters: parameters,
    initialParameters: initialParameters,
    parameterStddevs: parameterStddevs,
    scheduler: scheduler,
    state: state,
    totalSize: totalSize,
    gamma: gamma,
    freezeInitialStability: freezeInitialStability,
    freezeShortTermStability: freezeShortTermStability,
    numRelearningSteps: numRelearningSteps,
    epoch: epoch,
    epochTotal: epochTotal,
    progress: progress,
    splitIndex: trainingSplitIndex,
    onProgress: onProgress,
    shouldAbort: shouldAbortTraining,
  );
  final validation = runFsrsValidationPass(
    loader: validationLoader,
    candidateParameters: training.parameters,
    initialParameters: initialParameters,
    parameterStddevs: parameterStddevs,
    currentBest: currentBest,
    totalSize: totalSize,
    gamma: gamma,
    trainingInterrupted: training.interrupted,
    shouldAbort: shouldAbortValidation,
  );

  return FsrsTrainingValidationEpochResult(
    training: training,
    validation: validation,
    interrupted: training.interrupted || validation.interrupted,
  );
}

/// Async counterpart to [runFsrsTrainingValidationEpoch], yielding between
/// training and validation batches so progress and abort callbacks remain
/// responsive on single-isolate UI hosts.
Future<FsrsTrainingValidationEpochResult> runFsrsTrainingValidationEpochAsync({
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
  required int epoch,
  required int epochTotal,
  required FsrsTrainingProgress progress,
  required int trainingSplitIndex,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbortTraining,
  required FsrsBestModelSnapshot currentBest,
  FsrsValidationAbortCallback? shouldAbortValidation,
}) async {
  final training = await trainFsrsTrainingEpochAsync(
    loader: trainingLoader,
    parameters: parameters,
    initialParameters: initialParameters,
    parameterStddevs: parameterStddevs,
    scheduler: scheduler,
    state: state,
    totalSize: totalSize,
    gamma: gamma,
    freezeInitialStability: freezeInitialStability,
    freezeShortTermStability: freezeShortTermStability,
    numRelearningSteps: numRelearningSteps,
    epoch: epoch,
    epochTotal: epochTotal,
    progress: progress,
    splitIndex: trainingSplitIndex,
    onProgress: onProgress,
    shouldAbort: shouldAbortTraining,
  );
  final validation = await runFsrsValidationPassAsync(
    loader: validationLoader,
    candidateParameters: training.parameters,
    initialParameters: initialParameters,
    parameterStddevs: parameterStddevs,
    currentBest: currentBest,
    totalSize: totalSize,
    gamma: gamma,
    trainingInterrupted: training.interrupted,
    shouldAbort: shouldAbortValidation,
  );

  return FsrsTrainingValidationEpochResult(
    training: training,
    validation: validation,
    interrupted: training.interrupted || validation.interrupted,
  );
}
