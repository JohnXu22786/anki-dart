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

FsrsTrainingProgress _progress() => FsrsTrainingProgress(
      splits: [
        FsrsTrainingSplitProgress(
          epoch: 0,
          epochTotal: 3,
          itemsProcessed: 0,
          itemsTotal: 3,
        ),
      ],
      finished: false,
    );

List<double> _parameters() => initializeFsrsTrainingModelParameters(
      freezeShortTermStability: false,
    );

FsrsBestModelSnapshot _best(List<double> parameters) => FsrsBestModelSnapshot(
    validationLoss: double.infinity, parameters: parameters);

FsrsTrainingLoopResult _run({
  required int numEpochs,
  required FsrsTrainingBatchLoader trainingLoader,
  required FsrsTrainingBatchLoader validationLoader,
  required FsrsCosineAnnealingLr scheduler,
  required List<double> parameters,
  required FsrsBestModelSnapshot currentBest,
  FsrsAdamState? state,
  FsrsTrainingProgress? progress,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbort,
}) =>
    runFsrsTrainingLoop(
      trainingLoader: trainingLoader,
      validationLoader: validationLoader,
      parameters: parameters,
      initialParameters: parameters,
      parameterStddevs: List<double>.filled(21, 1),
      scheduler: scheduler,
      state: state,
      totalSize: 3,
      gamma: 0.1,
      freezeInitialStability: false,
      freezeShortTermStability: false,
      numRelearningSteps: 0,
      progress: progress ?? _progress(),
      trainingSplitIndex: 0,
      numEpochs: numEpochs,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
      currentBest: currentBest,
    );

Future<FsrsTrainingLoopResult> _runAsync({
  required int numEpochs,
  required FsrsTrainingBatchLoader trainingLoader,
  required FsrsTrainingBatchLoader validationLoader,
  required FsrsCosineAnnealingLr scheduler,
  required List<double> parameters,
  required FsrsBestModelSnapshot currentBest,
  FsrsAdamState? state,
  FsrsTrainingProgress? progress,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbort,
}) =>
    runFsrsTrainingLoopAsync(
      trainingLoader: trainingLoader,
      validationLoader: validationLoader,
      parameters: parameters,
      initialParameters: parameters,
      parameterStddevs: List<double>.filled(21, 1),
      scheduler: scheduler,
      state: state,
      totalSize: 3,
      gamma: 0.1,
      freezeInitialStability: false,
      freezeShortTermStability: false,
      numRelearningSteps: 0,
      progress: progress ?? _progress(),
      trainingSplitIndex: 0,
      numEpochs: numEpochs,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
      currentBest: currentBest,
    );

void main() {
  final parameters = _parameters();
  final best = _best(parameters);
  final batches = [_batch(4), _batch(8), _batch(12)];

  test('carries state, selects best models, and advances seeded loaders', () {
    final actualTraining = FsrsTrainingBatchLoader(batches, BigInt.from(81));
    final expectedTraining = FsrsTrainingBatchLoader(batches, BigInt.from(81));
    final actualValidation = FsrsTrainingBatchLoader(batches, BigInt.from(82));
    final expectedValidation =
        FsrsTrainingBatchLoader(batches, BigInt.from(82));
    final scheduler =
        FsrsCosineAnnealingLr(tMax: 10, initialLearningRate: 0.02);
    final result = _run(
      numEpochs: 3,
      trainingLoader: actualTraining,
      validationLoader: actualValidation,
      scheduler: scheduler,
      parameters: parameters,
      currentBest: best,
    );

    var expectedParameters = parameters;
    FsrsAdamState? expectedState;
    var expectedBest = best;
    var expectedProgress = _progress();
    final expectedScheduler = FsrsCosineAnnealingLr(
      tMax: 10,
      initialLearningRate: 0.02,
    );
    for (var epoch = 1; epoch <= 3; epoch++) {
      final epochResult = runFsrsTrainingValidationEpoch(
        trainingLoader: expectedTraining,
        validationLoader: expectedValidation,
        parameters: expectedParameters,
        initialParameters: parameters,
        parameterStddevs: List<double>.filled(21, 1),
        scheduler: expectedScheduler,
        state: expectedState,
        totalSize: 3,
        gamma: 0.1,
        freezeInitialStability: false,
        freezeShortTermStability: false,
        numRelearningSteps: 0,
        epoch: epoch,
        epochTotal: 3,
        progress: expectedProgress,
        trainingSplitIndex: 0,
        currentBest: expectedBest,
      );
      expectedParameters = epochResult.training.parameters;
      expectedState = epochResult.training.state;
      expectedProgress = epochResult.training.progress;
      expectedBest = epochResult.bestModel;
    }

    expect(result.parameters, expectedParameters);
    expect(result.state?.time, expectedState?.time);
    expect(result.progress.splits.single.epoch, 3);
    expect(result.bestModel.validationLoss, expectedBest.validationLoss);
    expect(result.bestModel.parameters, expectedBest.parameters);
    expect(result.schedulerStepCount, expectedScheduler.stepCount);
    expect(result.schedulerStepCount, scheduler.stepCount);
    expect(result.attemptedEpochCount, 3);
    expect(result.completedEpochCount, 3);
    expect(result.interrupted, isFalse);
    expect(result.outcome, FsrsTrainingLoopOutcome.completed);

    for (final pair in [
      (actualTraining, expectedTraining),
      (actualValidation, expectedValidation),
    ]) {
      expect(
        List.generate(3, (_) => pair.$1.iterator().nextBatch()!.deltaTs.single),
        List.generate(3, (_) => pair.$2.iterator().nextBatch()!.deltaTs.single),
      );
    }

    final preservedBest = FsrsBestModelSnapshot(
      validationLoss: 0,
      parameters: List<double>.filled(21, 0.25),
    );
    final retained = _run(
      numEpochs: 1,
      trainingLoader: FsrsTrainingBatchLoader([], BigInt.zero),
      validationLoader: FsrsTrainingBatchLoader([_batch(4)], BigInt.one),
      scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
      parameters: parameters,
      currentBest: preservedBest,
    );
    expect(retained.bestModel.validationLoss, preservedBest.validationLoss);
    expect(retained.bestModel.parameters, preservedBest.parameters);
  });

  test('zero epochs preserve state and consume no loader permutations', () {
    final actualTraining = FsrsTrainingBatchLoader(batches, BigInt.from(27));
    final expectedTraining = FsrsTrainingBatchLoader(batches, BigInt.from(27));
    final actualValidation = FsrsTrainingBatchLoader(batches, BigInt.from(28));
    final expectedValidation =
        FsrsTrainingBatchLoader(batches, BigInt.from(28));
    final scheduler = FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02);
    final state = FsrsAdamState(
      time: 3,
      firstMoment: List<double>.filled(21, 0.1),
      secondMoment: List<double>.filled(21, 0.2),
    );
    final result = _run(
      numEpochs: 0,
      trainingLoader: actualTraining,
      validationLoader: actualValidation,
      scheduler: scheduler,
      parameters: parameters,
      currentBest: best,
      state: state,
    );
    expect(result.parameters, parameters);
    expect(result.state, same(state));
    expect(result.progress.splits.single.itemsProcessed, 0);
    expect(result.bestModel.validationLoss, best.validationLoss);
    expect(result.attemptedEpochCount, 0);
    expect(result.completedEpochCount, 0);
    expect(result.schedulerStepCount, scheduler.stepCount);
    expect(result.outcome, FsrsTrainingLoopOutcome.completed);
    for (final pair in [
      (actualTraining, expectedTraining),
      (actualValidation, expectedValidation),
    ]) {
      expect(
        List.generate(2, (_) => pair.$1.iterator().nextBatch()!.deltaTs.single),
        List.generate(2, (_) => pair.$2.iterator().nextBatch()!.deltaTs.single),
      );
    }
  });

  test('training interruption skips validation and returns source error', () {
    var abortCalls = 0;
    final validation = FsrsTrainingBatchLoader(batches, BigInt.from(10));
    final untouched = FsrsTrainingBatchLoader(batches, BigInt.from(10));
    final result = _run(
      numEpochs: 3,
      trainingLoader: FsrsTrainingBatchLoader(batches, BigInt.zero),
      validationLoader: validation,
      scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
      parameters: parameters,
      currentBest: best,
      shouldAbort: () {
        abortCalls++;
        return true;
      },
    );
    expect(abortCalls, 1);
    expect(result.attemptedEpochCount, 1);
    expect(result.completedEpochCount, 0);
    expect(result.interrupted, isTrue);
    expect(result.outcome, FsrsTrainingLoopOutcome.interrupted);
    expect(
      List.generate(
          2, (_) => validation.iterator().nextBatch()!.deltaTs.single),
      List.generate(2, (_) => untouched.iterator().nextBatch()!.deltaTs.single),
    );
  });

  test('nonfinal validation interruption allows one next-epoch training batch',
      () {
    final events = <String>[];
    var abortCalls = 0;
    final result = _run(
      numEpochs: 3,
      trainingLoader: FsrsTrainingBatchLoader([_batch(4)], BigInt.zero),
      validationLoader: FsrsTrainingBatchLoader(batches, BigInt.one),
      scheduler: FsrsCosineAnnealingLr(tMax: 8, initialLearningRate: 0.02),
      parameters: parameters,
      currentBest: best,
      onProgress: (progress) =>
          events.add('train:${progress.splits.single.epoch}'),
      shouldAbort: () {
        abortCalls++;
        events.add('abort:$abortCalls');
        return abortCalls == 2 || abortCalls == 3;
      },
    );
    expect(events, [
      'train:1',
      'abort:1',
      'abort:2',
      'train:2',
    ]);
    expect(result.attemptedEpochCount, 2);
    expect(result.completedEpochCount, 1);
    expect(result.schedulerStepCount, 1);
    expect(result.state?.time, 2);
    expect(result.interrupted, isTrue);
    expect(result.outcome, FsrsTrainingLoopOutcome.interrupted);
  });

  test('async validation interruption stops before the next training batch',
      () async {
    final events = <String>[];
    var abortCalls = 0;
    final result = await _runAsync(
      numEpochs: 3,
      trainingLoader: FsrsTrainingBatchLoader([_batch(4)], BigInt.zero),
      validationLoader: FsrsTrainingBatchLoader(batches, BigInt.one),
      scheduler: FsrsCosineAnnealingLr(tMax: 8, initialLearningRate: 0.02),
      parameters: parameters,
      currentBest: best,
      onProgress: (progress) =>
          events.add('train:${progress.splits.single.epoch}'),
      shouldAbort: () {
        abortCalls++;
        events.add('abort:$abortCalls');
        return abortCalls == 2;
      },
    );

    expect(events, ['train:1', 'abort:1', 'abort:2']);
    expect(result.attemptedEpochCount, 1);
    expect(result.completedEpochCount, 1);
    expect(result.outcome, FsrsTrainingLoopOutcome.interrupted);
  });

  test('final validation interruption is reported after the final epoch', () {
    var abortCalls = 0;
    final result = _run(
      numEpochs: 1,
      trainingLoader: FsrsTrainingBatchLoader([], BigInt.zero),
      validationLoader: FsrsTrainingBatchLoader(batches, BigInt.zero),
      scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
      parameters: parameters,
      currentBest: best,
      shouldAbort: () => ++abortCalls == 1,
    );
    expect(abortCalls, 1);
    expect(result.attemptedEpochCount, 1);
    expect(result.completedEpochCount, 1);
    expect(result.interrupted, isTrue);
    expect(result.outcome, FsrsTrainingLoopOutcome.interrupted);
  });

  test('one shared abort callback is used in training and validation', () {
    final calls = <int>[];
    final result = _run(
      numEpochs: 1,
      trainingLoader: FsrsTrainingBatchLoader([_batch(4)], BigInt.zero),
      validationLoader: FsrsTrainingBatchLoader([_batch(8)], BigInt.zero),
      scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
      parameters: parameters,
      currentBest: best,
      onProgress: (_) {},
      shouldAbort: () {
        calls.add(calls.length + 1);
        return false;
      },
    );
    expect(calls, [1, 2]);
    expect(result.interrupted, isFalse);
  });

  test('exceptions propagate while prior scheduler effects remain', () {
    final malformed = FsrsTrainingBatch(
      timeHistories: const [
        [0, 1]
      ],
      ratingHistories: const [
        [3]
      ],
      deltaTs: const [4],
      labels: const [1],
      weights: const [1],
    );
    final scheduler = FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02);
    expect(
      () => _run(
        numEpochs: 2,
        trainingLoader:
            // The zero-seed two-item permutation is [1, 0], so the valid
            // update runs before the malformed batch throws.
            FsrsTrainingBatchLoader([malformed, _batch(8)], BigInt.zero),
        validationLoader: FsrsTrainingBatchLoader(batches, BigInt.zero),
        scheduler: scheduler,
        parameters: parameters,
        currentBest: best,
      ),
      throwsArgumentError,
    );
    expect(scheduler.stepCount, 1);
  });

  test('result and caller parameter vectors are immutable snapshots', () {
    final sourceParameters = List<double>.of(parameters);
    final result = _run(
      numEpochs: 0,
      trainingLoader: FsrsTrainingBatchLoader(batches, BigInt.zero),
      validationLoader: FsrsTrainingBatchLoader(batches, BigInt.one),
      scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
      parameters: sourceParameters,
      currentBest: best,
    );
    expect(() => result.parameters[0] = 999, throwsUnsupportedError);
    expect(() => result.bestModel.parameters[0] = 999, throwsUnsupportedError);
    expect(() => sourceParameters[0] = 999, returnsNormally);
    expect(result.parameters[0], isNot(999));
  });
}
