// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

FsrsTrainingBatch _batch(double deltaT) => FsrsTrainingBatch(
      timeHistories: const [
        [0],
        [2],
      ],
      ratingHistories: const [
        [3],
        [4],
      ],
      deltaTs: [deltaT],
      labels: const [1],
      weights: const [1],
    );

List<double> _parameters() => initializeFsrsTrainingModelParameters(
      freezeShortTermStability: false,
    );

FsrsTrainingProgress _progress() => FsrsTrainingProgress(
      splits: [
        FsrsTrainingSplitProgress(
          epoch: 0,
          epochTotal: 3,
          itemsProcessed: 0,
          itemsTotal: 2,
        ),
        FsrsTrainingSplitProgress(
          epoch: 1,
          epochTotal: 3,
          itemsProcessed: 0,
          itemsTotal: 2,
        ),
      ],
      finished: false,
    );

FsrsTrainingValidationEpochResult _run({
  required FsrsTrainingBatchLoader trainingLoader,
  required FsrsTrainingBatchLoader validationLoader,
  required FsrsCosineAnnealingLr scheduler,
  required List<double> parameters,
  required FsrsBestModelSnapshot currentBest,
  FsrsAdamState? state,
  FsrsTrainingAbortCallback? shouldAbortTraining,
  FsrsValidationAbortCallback? shouldAbortValidation,
  FsrsTrainingProgressCallback? onProgress,
}) =>
    runFsrsTrainingValidationEpoch(
      trainingLoader: trainingLoader,
      validationLoader: validationLoader,
      parameters: parameters,
      initialParameters: parameters,
      parameterStddevs: List<double>.filled(21, 1),
      scheduler: scheduler,
      state: state,
      totalSize: 2,
      gamma: 0.1,
      freezeInitialStability: false,
      freezeShortTermStability: false,
      numRelearningSteps: 0,
      epoch: 1,
      epochTotal: 3,
      progress: _progress(),
      trainingSplitIndex: 0,
      onProgress: onProgress,
      shouldAbortTraining: shouldAbortTraining,
      shouldAbortValidation: shouldAbortValidation,
      currentBest: currentBest,
    );

void main() {
  final initial = _parameters();
  final best = FsrsBestModelSnapshot(
    validationLoss: double.infinity,
    parameters: initial,
  );
  final trainingBatches = [_batch(4), _batch(8)];
  final validationBatches = [_batch(10), _batch(12)];

  test('trains first then makes one validation pass with final state', () {
    final events = <String>[];
    final scheduler = FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02);
    final result = _run(
      trainingLoader: FsrsTrainingBatchLoader(trainingBatches, BigInt.zero),
      validationLoader: FsrsTrainingBatchLoader(validationBatches, BigInt.zero),
      scheduler: scheduler,
      parameters: initial,
      currentBest: best,
      onProgress: (_) => events.add('training'),
      shouldAbortValidation: () {
        events.add('validation');
        return false;
      },
    );

    expect(events, ['training', 'training', 'validation', 'validation']);
    expect(result.training.batchCount, 2);
    expect(result.validation.processedBatchCount, 2);
    expect(result.interrupted, isFalse);
    expect(result.training.schedulerStepCount, scheduler.stepCount);
    expect(result.training.state?.time, 2);
    expect(result.validation.bestModel.parameters, result.training.parameters);
  });

  test('training interruption skips validation RNG and retains current best',
      () {
    const seed = 81;
    final validationLoader =
        FsrsTrainingBatchLoader(validationBatches, BigInt.from(seed));
    final expectedLoader =
        FsrsTrainingBatchLoader(validationBatches, BigInt.from(seed));
    final customBest = FsrsBestModelSnapshot(
      validationLoss: 0,
      parameters: initial,
    );
    final events = <String>[];
    final result = _run(
      trainingLoader: FsrsTrainingBatchLoader(trainingBatches, BigInt.zero),
      validationLoader: validationLoader,
      scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
      parameters: initial,
      currentBest: customBest,
      onProgress: (_) => events.add('progress'),
      shouldAbortTraining: () {
        events.add('abort');
        return true;
      },
      shouldAbortValidation: () {
        events.add('validation');
        return false;
      },
    );

    expect(events, ['progress', 'abort']);
    expect(result.training.batchCount, 1);
    expect(result.validation.interrupted, isTrue);
    expect(result.validation.processedBatchCount, 0);
    expect(result.validation.validationLoss.isNaN, isTrue);
    expect(result.validation.bestModel, same(customBest));
    expect(result.interrupted, isTrue);
    final nextPass = runFsrsValidationPass(
      loader: validationLoader,
      candidateParameters: initial,
      initialParameters: initial,
      parameterStddevs: List<double>.filled(21, 1),
      currentBest: best,
      totalSize: 2,
      gamma: 0.1,
    );
    final expectedPass = runFsrsValidationPass(
      loader: expectedLoader,
      candidateParameters: initial,
      initialParameters: initial,
      parameterStddevs: List<double>.filled(21, 1),
      currentBest: best,
      totalSize: 2,
      gamma: 0.1,
    );
    expect(nextPass.validationLoss, expectedPass.validationLoss);
  });

  test('validation interruption preserves its partial loss and selection', () {
    final result = _run(
      trainingLoader: FsrsTrainingBatchLoader([], BigInt.zero),
      validationLoader: FsrsTrainingBatchLoader(validationBatches, BigInt.zero),
      scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
      parameters: initial,
      currentBest: best,
      shouldAbortValidation: () => true,
    );

    final expectedValidation = runFsrsValidationPass(
      loader: FsrsTrainingBatchLoader(validationBatches, BigInt.zero),
      candidateParameters: initial,
      initialParameters: initial,
      parameterStddevs: List<double>.filled(21, 1),
      currentBest: best,
      totalSize: 2,
      gamma: 0.1,
      shouldAbort: () => true,
    );
    expect(result.validation.processedBatchCount, 1);
    expect(result.validation.interrupted, isTrue);
    expect(result.validation.candidateSelected, isTrue);
    expect(result.validation.validationLoss, expectedValidation.validationLoss);
    expect(result.interrupted, isTrue);
    expect(result.bestModel, same(result.validation.bestModel));
  });

  test('training and validation errors retain loader and optimizer effects',
      () {
    final malformedTraining = FsrsTrainingBatch(
      timeHistories: const [
        [0, 1],
      ],
      ratingHistories: const [
        [3],
      ],
      deltaTs: const [4],
      labels: const [1],
      weights: const [1],
    );
    final scheduler = FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02);
    expect(
      () => _run(
        trainingLoader: FsrsTrainingBatchLoader(
          [malformedTraining, _batch(8)],
          BigInt.from(13),
        ),
        validationLoader:
            FsrsTrainingBatchLoader(validationBatches, BigInt.zero),
        scheduler: scheduler,
        parameters: initial,
        currentBest: best,
      ),
      throwsArgumentError,
    );
    expect(scheduler.stepCount, 1);

    final malformedValidation = FsrsTrainingBatch(
      timeHistories: const [],
      ratingHistories: const [],
      deltaTs: const [4],
      labels: const [],
      weights: const [1],
    );
    final validationLoader = FsrsTrainingBatchLoader(
      [malformedValidation, _batch(8)],
      BigInt.from(14),
    );
    final expectedLoader = FsrsTrainingBatchLoader(
      [malformedValidation, _batch(8)],
      BigInt.from(14),
    );
    for (final loader in [validationLoader, expectedLoader]) {
      expect(
        () => _run(
          trainingLoader: FsrsTrainingBatchLoader([], BigInt.zero),
          validationLoader: loader,
          scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
          parameters: initial,
          currentBest: best,
        ),
        throwsArgumentError,
      );
    }
    // Both failed passes consumed the seeded iterator and reached the same
    // malformed item, so the next valid traversal is aligned as well.
    final callbacksBeforeSecondFailure = <int>[];
    for (final loader in [validationLoader, expectedLoader]) {
      var callbackCount = 0;
      expect(
        () => runFsrsValidationPass(
          loader: loader,
          candidateParameters: initial,
          initialParameters: initial,
          parameterStddevs: List<double>.filled(21, 1),
          currentBest: best,
          totalSize: 2,
          gamma: 0.1,
          shouldAbort: () {
            callbackCount++;
            return false;
          },
        ),
        throwsArgumentError,
      );
      callbacksBeforeSecondFailure.add(callbackCount);
    }
    expect(
        callbacksBeforeSecondFailure.first, callbacksBeforeSecondFailure.last);
  });

  test('inputs and returned phase snapshots are immutable', () {
    final inputParameters = [...initial];
    final result = _run(
      trainingLoader: FsrsTrainingBatchLoader([_batch(4)], BigInt.zero),
      validationLoader: FsrsTrainingBatchLoader([_batch(8)], BigInt.zero),
      scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
      parameters: inputParameters,
      currentBest: best,
    );

    expect(inputParameters, initial);
    expect(() => result.training.parameters[0] = 0, throwsUnsupportedError);
    expect(() => result.bestModel.parameters[0] = 0, throwsUnsupportedError);
    expect(
        () => result.training.progress.splits.add(
              result.training.progress.splits.first,
            ),
        throwsUnsupportedError);
    expect(() => result.training.state!.firstMoment[0] = 0,
        throwsUnsupportedError);
  });
}
