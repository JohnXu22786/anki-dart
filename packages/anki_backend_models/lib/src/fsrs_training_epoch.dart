// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_adam.dart';
import 'fsrs_cosine_annealing_lr.dart';
import 'fsrs_training_batch_loader.dart';
import 'fsrs_training_batch_step.dart';
import 'fsrs_training_progress.dart';

/// Receives one immutable aggregate training-progress snapshot.
typedef FsrsTrainingProgressCallback = void Function(
  FsrsTrainingProgress progress,
);

/// Returns whether the caller has requested training interruption.
typedef FsrsTrainingAbortCallback = bool Function();

/// Immutable result of one FSRS training epoch's batch loop.
class FsrsTrainingEpochResult {
  FsrsTrainingEpochResult({
    required List<double> parameters,
    required this.state,
    required this.progress,
    required this.schedulerStepCount,
    required this.batchCount,
    required this.interrupted,
  }) : parameters = List<double>.unmodifiable(parameters);

  /// Final clipped parameters after the last optimized batch.
  final List<double> parameters;

  /// Final Adam moments, or the supplied state unchanged if no batch ran.
  final FsrsAdamState? state;

  /// Last progress snapshot, or the supplied snapshot for an empty loader.
  final FsrsTrainingProgress progress;

  /// Scheduler step count after this epoch's updates.
  final int schedulerStepCount;

  /// Number of batches optimized in this epoch.
  final int batchCount;

  /// Whether the abort callback requested interruption after a batch update.
  final bool interrupted;
}

/// Runs one source-ordered FSRS 5.2.0 training epoch over one seeded traversal.
///
/// One iterator is created from [loader]. Each batch is optimized exactly once,
/// with clipped parameters and Adam moments carried into the next update. The
/// scheduler and loader remain caller-owned stateful objects and are not rolled
/// back if a batch update or callback throws. After each successful update the
/// selected split's progress is replaced from the iterator's batch counts,
/// [onProgress] is invoked, and then [shouldAbort] is queried. Lock ownership,
/// asynchronous cancellation publication, callback delivery, outer epoch
/// lifecycle, validation, best-model selection, collection integration, and
/// UI remain caller-owned.
FsrsTrainingEpochResult trainFsrsTrainingEpoch({
  required FsrsTrainingBatchLoader loader,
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
  required int splitIndex,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbort,
}) {
  final iterator = loader.iterator();
  var currentParameters = parameters;
  var currentState = state;
  var currentProgress = progress;
  var batchCount = 0;
  var interrupted = false;

  while (true) {
    final batch = iterator.nextBatch();
    if (batch == null) break;

    final update = optimizeFsrsTrainingBatch(
      batch,
      currentParameters,
      initialParameters,
      parameterStddevs,
      scheduler,
      state: currentState,
      totalSize: totalSize,
      gamma: gamma,
      freezeInitialStability: freezeInitialStability,
      freezeShortTermStability: freezeShortTermStability,
      numRelearningSteps: numRelearningSteps,
    );
    currentParameters = update.parameters;
    currentState = update.state;
    batchCount++;

    final batchProgress = iterator.progress;
    currentProgress = updateFsrsTrainingProgressSplit(
      progress: currentProgress,
      splitIndex: splitIndex,
      epoch: epoch,
      epochTotal: epochTotal,
      itemsProcessed: batchProgress.itemsProcessed,
      itemsTotal: batchProgress.itemsTotal,
    );
    onProgress?.call(currentProgress);
    if (shouldAbort?.call() ?? false) {
      interrupted = true;
      break;
    }
  }

  return FsrsTrainingEpochResult(
    parameters: currentParameters,
    state: currentState,
    progress: currentProgress,
    schedulerStepCount: scheduler.stepCount,
    batchCount: batchCount,
    interrupted: interrupted,
  );
}

/// Async counterpart to [trainFsrsTrainingEpoch] that yields after each
/// optimized batch so UI hosts can publish progress and observe cancellation.
/// Batch order and callback-before-abort ordering are identical to the
/// synchronous API.
Future<FsrsTrainingEpochResult> trainFsrsTrainingEpochAsync({
  required FsrsTrainingBatchLoader loader,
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
  required int splitIndex,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbort,
}) async {
  final iterator = loader.iterator();
  var currentParameters = parameters;
  var currentState = state;
  var currentProgress = progress;
  var batchCount = 0;
  var interrupted = false;

  while (true) {
    final batch = iterator.nextBatch();
    if (batch == null) break;

    final update = optimizeFsrsTrainingBatch(
      batch,
      currentParameters,
      initialParameters,
      parameterStddevs,
      scheduler,
      state: currentState,
      totalSize: totalSize,
      gamma: gamma,
      freezeInitialStability: freezeInitialStability,
      freezeShortTermStability: freezeShortTermStability,
      numRelearningSteps: numRelearningSteps,
    );
    currentParameters = update.parameters;
    currentState = update.state;
    batchCount++;

    final batchProgress = iterator.progress;
    currentProgress = updateFsrsTrainingProgressSplit(
      progress: currentProgress,
      splitIndex: splitIndex,
      epoch: epoch,
      epochTotal: epochTotal,
      itemsProcessed: batchProgress.itemsProcessed,
      itemsTotal: batchProgress.itemsTotal,
    );
    onProgress?.call(currentProgress);
    await Future<void>.delayed(Duration.zero);
    if (shouldAbort?.call() ?? false) {
      interrupted = true;
      break;
    }
  }

  return FsrsTrainingEpochResult(
    parameters: currentParameters,
    state: currentState,
    progress: currentProgress,
    schedulerStepCount: scheduler.stepCount,
    batchCount: batchCount,
    interrupted: interrupted,
  );
}
