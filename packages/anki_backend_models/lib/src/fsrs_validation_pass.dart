// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_best_model_selection.dart';
import 'fsrs_training_batch.dart';
import 'fsrs_training_batch_loader.dart';
import 'fsrs_training_batch_objective.dart';
import 'fsrs_training_predictions.dart';

/// Returns whether validation should stop after the current batch.
typedef FsrsValidationAbortCallback = bool Function();

/// Result of one source-ordered validation traversal and best-model decision.
class FsrsValidationPassResult {
  const FsrsValidationPassResult({
    required this.validationLoss,
    required this.processedBatchCount,
    required this.bestModel,
    required this.candidateSelected,
    required this.interrupted,
  });

  /// Accumulated batch loss divided by the full validation item count.
  final double validationLoss;

  /// Number of validation batches scored before completion or interruption.
  final int processedBatchCount;

  /// Immutable best-model snapshot after this pass.
  final FsrsBestModelSnapshot bestModel;

  /// Whether the candidate loss was strictly lower than the prior best.
  final bool candidateSelected;

  /// Whether training or the post-batch callback requested interruption.
  final bool interrupted;
}

/// Scores one seeded validation traversal and considers its candidate model.
///
/// This follows FSRS 5.2.0 `training.rs::train()`: an interruption already
/// requested by the training epoch prevents validation iterator creation and
/// model selection. Otherwise exactly one iterator is consumed, and each
/// batch's Float32 Sum BCE plus batch-scaled L2 objective is accumulated in
/// Float64. The optional [shouldAbort] callback is checked after every scored
/// batch. A partial pass is divided by the loader's full item count, preserving
/// the upstream denominator. Empty validation produces NaN (`0 / 0`) and strict
/// selection retains the current best. Loader RNG advances once validation
/// begins; malformed batches keep iterator and RNG consumption side effects.
FsrsValidationPassResult runFsrsValidationPass({
  required FsrsTrainingBatchLoader loader,
  required List<double> candidateParameters,
  required List<double> initialParameters,
  required List<double> parameterStddevs,
  required FsrsBestModelSnapshot currentBest,
  required int totalSize,
  required double gamma,
  bool trainingInterrupted = false,
  FsrsValidationAbortCallback? shouldAbort,
}) {
  if (trainingInterrupted) {
    return FsrsValidationPassResult(
      validationLoss: double.nan,
      processedBatchCount: 0,
      bestModel: currentBest,
      candidateSelected: false,
      interrupted: true,
    );
  }

  final iterator = loader.iterator();
  var totalLoss = 0.0;
  var processedBatchCount = 0;
  var interrupted = false;
  while (true) {
    final FsrsTrainingBatch? batch = iterator.nextBatch();
    if (batch == null) break;

    final retrievabilities = predictFsrsTrainingBatchRetrievability(
      batch,
      candidateParameters,
    );
    final batchSize = batch.deltaTs.length;
    totalLoss += calculateFsrsTrainingBatchObjective(
      retrievabilities,
      batch.labels.map((label) => label.toDouble()).toList(),
      batch.weights,
      candidateParameters,
      initialParameters,
      parameterStddevs,
      batchSize: batchSize,
      totalSize: totalSize,
      gamma: gamma,
    );
    processedBatchCount++;

    if (shouldAbort?.call() ?? false) {
      interrupted = true;
      break;
    }
  }

  final validationLoss = totalLoss / loader.totalItemCount;
  final candidate = FsrsBestModelSnapshot(
    validationLoss: validationLoss,
    parameters: candidateParameters,
  );
  final bestModel = selectFsrsBestModel(
    currentBest: currentBest,
    candidate: candidate,
  );

  return FsrsValidationPassResult(
    validationLoss: validationLoss,
    processedBatchCount: processedBatchCount,
    bestModel: bestModel,
    candidateSelected: validationLoss < currentBest.validationLoss,
    interrupted: interrupted,
  );
}

/// Async counterpart to [runFsrsValidationPass] that yields after each scored
/// batch while preserving the synchronous traversal and selection order.
Future<FsrsValidationPassResult> runFsrsValidationPassAsync({
  required FsrsTrainingBatchLoader loader,
  required List<double> candidateParameters,
  required List<double> initialParameters,
  required List<double> parameterStddevs,
  required FsrsBestModelSnapshot currentBest,
  required int totalSize,
  required double gamma,
  bool trainingInterrupted = false,
  FsrsValidationAbortCallback? shouldAbort,
}) async {
  if (trainingInterrupted) {
    return FsrsValidationPassResult(
      validationLoss: double.nan,
      processedBatchCount: 0,
      bestModel: currentBest,
      candidateSelected: false,
      interrupted: true,
    );
  }

  final iterator = loader.iterator();
  var totalLoss = 0.0;
  var processedBatchCount = 0;
  var interrupted = false;
  while (true) {
    final FsrsTrainingBatch? batch = iterator.nextBatch();
    if (batch == null) break;

    final retrievabilities = predictFsrsTrainingBatchRetrievability(
      batch,
      candidateParameters,
    );
    final batchSize = batch.deltaTs.length;
    totalLoss += calculateFsrsTrainingBatchObjective(
      retrievabilities,
      batch.labels.map((label) => label.toDouble()).toList(),
      batch.weights,
      candidateParameters,
      initialParameters,
      parameterStddevs,
      batchSize: batchSize,
      totalSize: totalSize,
      gamma: gamma,
    );
    processedBatchCount++;

    await Future<void>.delayed(Duration.zero);
    if (shouldAbort?.call() ?? false) {
      interrupted = true;
      break;
    }
  }

  final validationLoss = totalLoss / loader.totalItemCount;
  final candidate = FsrsBestModelSnapshot(
    validationLoss: validationLoss,
    parameters: candidateParameters,
  );
  final bestModel = selectFsrsBestModel(
    currentBest: currentBest,
    candidate: candidate,
  );

  return FsrsValidationPassResult(
    validationLoss: validationLoss,
    processedBatchCount: processedBatchCount,
    bestModel: bestModel,
    candidateSelected: validationLoss < currentBest.validationLoss,
    interrupted: interrupted,
  );
}
