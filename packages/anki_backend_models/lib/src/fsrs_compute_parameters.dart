// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_optimizer_run_setup.dart';
import 'fsrs_stability_initialization.dart';
import 'fsrs_training_epoch.dart';
import 'fsrs_training_input_preparation.dart';
import 'fsrs_training_items.dart';
import 'fsrs_training_loop.dart';
import 'fsrs_training_parameter_selection.dart';
import 'fsrs_training_progress.dart';

/// Immutable result of FSRS 5.2.0 parameter computation.
sealed class FsrsComputeParametersResult {
  FsrsComputeParametersResult({
    required List<double> parameters,
    required this.progress,
    required this.source,
  }) : parameters = List<double>.unmodifiable(parameters);

  /// The returned 21-value parameter vector.
  final List<double> parameters;

  /// Final, finished progress snapshot.
  final FsrsTrainingProgress progress;

  /// Branch used to produce [parameters].
  final FsrsTrainingParameterSource source;
}

/// Default parameters returned when fewer than eight training items remain.
final class FsrsDefaultParametersResult extends FsrsComputeParametersResult {
  FsrsDefaultParametersResult({
    required super.parameters,
    required super.progress,
  }) : super(source: FsrsTrainingParameterSource.defaults);
}

/// Initialized parameters returned without optimizer training.
final class FsrsInitializedParametersResult
    extends FsrsComputeParametersResult {
  FsrsInitializedParametersResult({
    required super.parameters,
    required super.progress,
  }) : super(source: FsrsTrainingParameterSource.initialized);
}

/// Optimized parameters with the best validation snapshot and loop audit data.
final class FsrsOptimizedParametersResult extends FsrsComputeParametersResult {
  FsrsOptimizedParametersResult({
    required super.parameters,
    required super.progress,
    required FsrsTrainingLoopResult trainingLoop,
  })  : trainingLoop = FsrsTrainingLoopResult(
          bestModel: trainingLoop.bestModel,
          parameters: trainingLoop.parameters,
          state: trainingLoop.state,
          progress: trainingLoop.progress,
          attemptedEpochCount: trainingLoop.attemptedEpochCount,
          completedEpochCount: trainingLoop.completedEpochCount,
          schedulerStepCount: trainingLoop.schedulerStepCount,
          outcome: trainingLoop.outcome,
        ),
        super(source: FsrsTrainingParameterSource.optimizer);

  /// Immutable Unit214 loop snapshot, including its best-model selection.
  final FsrsTrainingLoopResult trainingLoop;
}

/// Typed error corresponding to FSRS Core's `FSRSError::Interrupted`.
final class FsrsTrainingInterrupted implements Exception {
  const FsrsTrainingInterrupted();

  @override
  String toString() => 'FsrsTrainingInterrupted (FSRSError::Interrupted)';
}

/// Computes FSRS parameters using source-ordered FSRS 5.2.0 orchestration.
///
/// The optional [onProgress] callback runs after each training batch, in the
/// same order as Unit214. [onComplete] runs exactly once on source completion
/// paths, including initialization and optimizer errors and interruption, and
/// receives a finished progress snapshot. Malformed input rejected before
/// progress completion propagates without calling [onComplete]. [initialProgress]
/// supplies the initial progress snapshot for early-return branches. Collection
/// access and persistence remain caller responsibilities.
FsrsComputeParametersResult computeFsrsParameters(
  List<FsrsTrainingItem> items, {
  required bool enableShortTerm,
  int numRelearningSteps = 1,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbort,
  FsrsTrainingProgressCallback? onComplete,
  FsrsTrainingProgress? initialProgress,
}) {
  var progress = initialProgress ??
      FsrsTrainingProgress(splits: const [], finished: false);
  var completedCallbackInvoked = false;

  FsrsTrainingProgress finish(FsrsTrainingProgress value) {
    final finished = finishFsrsTrainingProgress(value);
    if (!completedCallbackInvoked) {
      completedCallbackInvoked = true;
      onComplete?.call(finished);
    }
    return finished;
  }

  late final FsrsTrainingInputPreparation prepared;
  try {
    prepared = prepareFsrsTrainingInput(items);
  } on StateError {
    finish(progress);
    rethrow;
  }

  try {
    if (prepared is FsrsDefaultTrainingInputPreparation) {
      final finished = finish(progress);
      return FsrsDefaultParametersResult(
        parameters: prepared.parameters,
        progress: finished,
      );
    }
    if (prepared is FsrsInitializedTrainingInputPreparation) {
      final finished = finish(progress);
      return FsrsInitializedParametersResult(
        parameters: prepared.initializedParameters,
        progress: finished,
      );
    }

    final optimizerInput = prepared as FsrsOptimizerTrainingInputPreparation;
    final setup = prepareFsrsOptimizerRunSetup(
      optimizerInput,
      enableShortTerm: enableShortTerm,
      numRelearningSteps: numRelearningSteps,
    );
    progress = setup.progress;
    final loop = runFsrsTrainingLoop(
      trainingLoader: setup.trainingLoader,
      validationLoader: setup.validationLoader,
      parameters: setup.parameters,
      initialParameters: setup.initialParameters,
      parameterStddevs: setup.parameterStddevs,
      scheduler: setup.scheduler,
      state: setup.adamState,
      totalSize: setup.totalSize,
      gamma: setup.gamma,
      freezeInitialStability: setup.freezeInitialStability,
      freezeShortTermStability: setup.freezeShortTermStability,
      numRelearningSteps: setup.numRelearningSteps,
      progress: progress,
      trainingSplitIndex: setup.trainingSplitIndex,
      numEpochs: setup.numEpochs,
      onProgress: (snapshot) {
        progress = snapshot;
        onProgress?.call(snapshot);
      },
      shouldAbort: shouldAbort,
      currentBest: setup.currentBest,
    );
    progress = loop.progress;
    if (loop.interrupted) {
      finish(progress);
      throw const FsrsTrainingInterrupted();
    }

    final finished = finish(progress);
    if (loop.bestModel.parameters.any((parameter) => parameter.isInfinite)) {
      throw ArgumentError.value(
        loop.bestModel.parameters,
        'optimizedParameters',
        'must not contain infinite parameters',
      );
    }
    final parameters = postProcessOptimizedFsrsParameters(
      loop.bestModel.parameters,
      optimizerInput.initializationRatingCounts,
    );
    return FsrsOptimizedParametersResult(
      parameters: parameters,
      progress: finished,
      trainingLoop: loop,
    );
  } catch (_) {
    if (!completedCallbackInvoked) finish(progress);
    rethrow;
  }
}

/// Computes FSRS parameters while yielding between the same ordered training
/// and validation batches as [computeFsrsParameters]. This variant is intended
/// for single-isolate UI hosts that must render progress and service aborts.
Future<FsrsComputeParametersResult> computeFsrsParametersAsync(
  List<FsrsTrainingItem> items, {
  required bool enableShortTerm,
  int numRelearningSteps = 1,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbort,
  FsrsTrainingProgressCallback? onComplete,
  FsrsTrainingProgress? initialProgress,
}) async {
  var progress = initialProgress ??
      FsrsTrainingProgress(splits: const [], finished: false);
  var completedCallbackInvoked = false;

  FsrsTrainingProgress finish(FsrsTrainingProgress value) {
    final finished = finishFsrsTrainingProgress(value);
    if (!completedCallbackInvoked) {
      completedCallbackInvoked = true;
      onComplete?.call(finished);
    }
    return finished;
  }

  late final FsrsTrainingInputPreparation prepared;
  try {
    if (shouldAbort?.call() ?? false) {
      finish(progress);
      throw const FsrsTrainingInterrupted();
    }
    prepared = prepareFsrsTrainingInput(items);
    await Future<void>.delayed(Duration.zero);
    if (shouldAbort?.call() ?? false) {
      finish(progress);
      throw const FsrsTrainingInterrupted();
    }
  } on StateError {
    finish(progress);
    rethrow;
  }

  try {
    if (prepared is FsrsDefaultTrainingInputPreparation) {
      final finished = finish(progress);
      return FsrsDefaultParametersResult(
        parameters: prepared.parameters,
        progress: finished,
      );
    }
    if (prepared is FsrsInitializedTrainingInputPreparation) {
      final finished = finish(progress);
      return FsrsInitializedParametersResult(
        parameters: prepared.initializedParameters,
        progress: finished,
      );
    }

    final optimizerInput = prepared as FsrsOptimizerTrainingInputPreparation;
    final setup = prepareFsrsOptimizerRunSetup(
      optimizerInput,
      enableShortTerm: enableShortTerm,
      numRelearningSteps: numRelearningSteps,
    );
    progress = setup.progress;
    final loop = await runFsrsTrainingLoopAsync(
      trainingLoader: setup.trainingLoader,
      validationLoader: setup.validationLoader,
      parameters: setup.parameters,
      initialParameters: setup.initialParameters,
      parameterStddevs: setup.parameterStddevs,
      scheduler: setup.scheduler,
      state: setup.adamState,
      totalSize: setup.totalSize,
      gamma: setup.gamma,
      freezeInitialStability: setup.freezeInitialStability,
      freezeShortTermStability: setup.freezeShortTermStability,
      numRelearningSteps: setup.numRelearningSteps,
      progress: progress,
      trainingSplitIndex: setup.trainingSplitIndex,
      numEpochs: setup.numEpochs,
      onProgress: (snapshot) {
        progress = snapshot;
        onProgress?.call(snapshot);
      },
      shouldAbort: shouldAbort,
      currentBest: setup.currentBest,
    );
    progress = loop.progress;
    if (loop.interrupted) {
      finish(progress);
      throw const FsrsTrainingInterrupted();
    }

    final finished = finish(progress);
    if (loop.bestModel.parameters.any((parameter) => parameter.isInfinite)) {
      throw ArgumentError.value(
        loop.bestModel.parameters,
        'optimizedParameters',
        'must not contain infinite parameters',
      );
    }
    final parameters = postProcessOptimizedFsrsParameters(
      loop.bestModel.parameters,
      optimizerInput.initializationRatingCounts,
    );
    return FsrsOptimizedParametersResult(
      parameters: parameters,
      progress: finished,
      trainingLoop: loop,
    );
  } catch (_) {
    if (!completedCallbackInvoked) finish(progress);
    rethrow;
  }
}
