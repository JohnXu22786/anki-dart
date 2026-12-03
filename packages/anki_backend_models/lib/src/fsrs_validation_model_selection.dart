// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_best_model_selection.dart';
import 'fsrs_training_batch.dart';
import 'fsrs_validation_loss.dart';

/// The result of scoring a candidate FSRS model and considering it for best.
class FsrsValidationModelSelectionResult {
  const FsrsValidationModelSelectionResult({
    required this.validationLoss,
    required this.bestModel,
    required this.candidateSelected,
  });

  /// The candidate model's loss over the supplied validation batches.
  final double validationLoss;

  /// The selected immutable best-model snapshot.
  final FsrsBestModelSnapshot bestModel;

  /// Whether the candidate had a strictly lower loss than the existing best.
  final bool candidateSelected;
}

/// Scores caller-ordered validation [batches] and considers candidate model
/// parameters for selection as the new best snapshot.
///
/// Scoring delegates to [calculateFsrsValidationLoss], and selection delegates
/// to [selectFsrsBestModel], retaining its strict comparison and NaN behavior.
/// Inputs are not modified. An empty batch list produces a NaN loss and keeps
/// [currentBest], matching the source's `0 / 0` and strict comparison behavior.
FsrsValidationModelSelectionResult composeFsrsValidationModelSelection({
  required List<FsrsTrainingBatch> batches,
  required List<double> candidateParameters,
  required List<double> initialParameters,
  required List<double> parameterStddevs,
  required FsrsBestModelSnapshot currentBest,
  required int totalSize,
  required double gamma,
}) {
  final validationLoss = calculateFsrsValidationLoss(
    batches,
    candidateParameters,
    initialParameters,
    parameterStddevs,
    totalSize: totalSize,
    gamma: gamma,
  );
  final candidate = FsrsBestModelSnapshot(
    validationLoss: validationLoss,
    parameters: candidateParameters,
  );
  final bestModel = selectFsrsBestModel(
    currentBest: currentBest,
    candidate: candidate,
  );

  return FsrsValidationModelSelectionResult(
    validationLoss: validationLoss,
    bestModel: bestModel,
    candidateSelected: validationLoss < currentBest.validationLoss,
  );
}
