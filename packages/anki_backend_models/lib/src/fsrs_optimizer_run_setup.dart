// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:typed_data';

import 'fsrs_best_model_selection.dart';
import 'fsrs_cosine_annealing_lr.dart';
import 'fsrs_adam.dart';
import 'fsrs_training_batch.dart';
import 'fsrs_training_batch_loader.dart';
import 'fsrs_training_input_preparation.dart';
import 'fsrs_training_iteration_count.dart';
import 'fsrs_training_items.dart';
import 'fsrs_training_model_parameters.dart';
import 'fsrs_training_progress.dart';

const _batchSize = 512;
const _numEpochs = 5;
const _seed = 2023;
const _learningRate = 0.04;
const _maxHistory = 64;
const _gamma = 1.0;
const _adamEpsilon = 1e-8;
const _parameterStddevs = <double>[
  6.43,
  9.66,
  17.58,
  27.85,
  0.57,
  0.28,
  0.6,
  0.12,
  0.39,
  0.18,
  0.33,
  0.3,
  0.09,
  0.16,
  0.57,
  0.25,
  1.03,
  0.31,
  0.32,
  0.14,
  0.27,
];

/// Immutable construction-time inputs for the FSRS optimizer training loop.
///
/// Loader shuffle streams and the cosine scheduler remain stateful, as they
/// are consumed by [runFsrsTrainingLoop]. All model and progress snapshots
/// are immutable. This value does not invoke the loop or finish progress.
class FsrsOptimizerRunSetup {
  FsrsOptimizerRunSetup({
    required this.trainingLoader,
    required this.validationLoader,
    required this.scheduler,
    required List<double> parameters,
    required List<double> initialParameters,
    required List<double> parameterStddevs,
    required this.adamState,
    required this.totalSize,
    required this.gamma,
    required this.freezeInitialStability,
    required this.freezeShortTermStability,
    required this.numRelearningSteps,
    required this.progress,
    required this.trainingSplitIndex,
    required this.numEpochs,
    required FsrsBestModelSnapshot currentBest,
    required this.batchSize,
    required this.seed,
    required this.learningRate,
    required this.maxHistory,
    required this.adamEpsilon,
    required this.iterationCount,
  })  : parameters = List.unmodifiable(parameters),
        initialParameters = List.unmodifiable(initialParameters),
        parameterStddevs = List.unmodifiable(parameterStddevs),
        currentBest = FsrsBestModelSnapshot(
          validationLoss: currentBest.validationLoss,
          parameters: currentBest.parameters,
        );

  final FsrsTrainingBatchLoader trainingLoader;
  final FsrsTrainingBatchLoader validationLoader;
  final FsrsCosineAnnealingLr scheduler;
  final List<double> parameters;
  final List<double> initialParameters;
  final List<double> parameterStddevs;
  final FsrsAdamState? adamState;
  final int totalSize;
  final double gamma;
  final bool freezeInitialStability;
  final bool freezeShortTermStability;
  final int numRelearningSteps;
  final FsrsTrainingProgress progress;
  final int trainingSplitIndex;
  final int numEpochs;
  final FsrsBestModelSnapshot currentBest;
  final int batchSize;
  final BigInt seed;
  final double learningRate;
  final int maxHistory;
  final double adamEpsilon;
  final int iterationCount;
}

/// Builds FSRS 5.2.0 `train()` setup from optimizer-branch prepared input.
///
/// Weighted items are stably sorted by review-history length and packed into
/// consecutive batches of at most 512. The training and validation loaders
/// own separate seeded shuffle streams over equivalent immutable batches.
/// This mirrors setup immediately before `train()`; it does not run training,
/// complete progress, post-process parameters, or integrate with a collection
/// or UI.
FsrsOptimizerRunSetup prepareFsrsOptimizerRunSetup(
  FsrsOptimizerTrainingInputPreparation input, {
  required bool enableShortTerm,
  int numRelearningSteps = 1,
}) {
  if (numRelearningSteps < 0) {
    throw ArgumentError.value(
      numRelearningSteps,
      'numRelearningSteps',
      'must not be negative',
    );
  }

  final freezeShortTermStability = !enableShortTerm;
  final parameters = initializeFsrsTrainingModelParameters(
    initialStability: input.initialStabilities,
    freezeShortTermStability: freezeShortTermStability,
  );
  final parameterStddevs = List<double>.unmodifiable(
    Float32List.fromList(_parameterStddevs),
  );
  final itemBatches = sortAndChunkFsrsTrainingItemsByReviewLength(
    input.weightedTrainingItems,
    batchSize: _batchSize,
  );
  final batches = List<FsrsTrainingBatch>.unmodifiable(
    itemBatches.map(packFsrsTrainingBatch),
  );
  final totalSize = input.weightedTrainingItems.length;
  final iterationCount = calculateFsrsTrainingIterationCount(
    itemsTotal: totalSize,
    batchSize: _batchSize,
    epochTotal: _numEpochs,
  );
  final scheduler = FsrsCosineAnnealingLr(
    tMax: iterationCount.toDouble(),
    initialLearningRate: _learningRate,
  );
  final progress = FsrsTrainingProgress(
    splits: [
      FsrsTrainingSplitProgress(
        epoch: 0,
        epochTotal: _numEpochs,
        itemsProcessed: 0,
        itemsTotal: totalSize,
      ),
    ],
    finished: false,
  );
  final currentBest = FsrsBestModelSnapshot(
    validationLoss: double.infinity,
    parameters: parameters,
  );

  return FsrsOptimizerRunSetup(
    trainingLoader: FsrsTrainingBatchLoader(batches, BigInt.from(_seed)),
    validationLoader: FsrsTrainingBatchLoader(batches, BigInt.from(_seed)),
    scheduler: scheduler,
    parameters: parameters,
    initialParameters: parameters,
    parameterStddevs: parameterStddevs,
    adamState: null,
    totalSize: totalSize,
    gamma: _gamma,
    freezeInitialStability: freezeShortTermStability,
    freezeShortTermStability: freezeShortTermStability,
    numRelearningSteps: numRelearningSteps,
    progress: progress,
    trainingSplitIndex: 0,
    numEpochs: _numEpochs,
    currentBest: currentBest,
    batchSize: _batchSize,
    seed: BigInt.from(_seed),
    learningRate: _learningRate,
    maxHistory: _maxHistory,
    adamEpsilon: _adamEpsilon,
    iterationCount: iterationCount,
  );
}
