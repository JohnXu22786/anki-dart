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
          epochTotal: 4,
          itemsProcessed: 1,
          itemsTotal: 10,
        ),
        FsrsTrainingSplitProgress(
          epoch: 1,
          epochTotal: 4,
          itemsProcessed: 0,
          itemsTotal: 10,
        ),
      ],
      finished: false,
    );

List<double> _parameters() => initializeFsrsTrainingModelParameters(
      freezeShortTermStability: false,
    );

FsrsTrainingEpochResult _train({
  required FsrsTrainingBatchLoader loader,
  required FsrsCosineAnnealingLr scheduler,
  required FsrsTrainingProgress progress,
  required List<double> parameters,
  FsrsAdamState? state,
  FsrsTrainingProgressCallback? onProgress,
  FsrsTrainingAbortCallback? shouldAbort,
}) =>
    trainFsrsTrainingEpoch(
      loader: loader,
      parameters: parameters,
      initialParameters: parameters,
      parameterStddevs: List<double>.filled(21, 1),
      scheduler: scheduler,
      state: state,
      totalSize: 32,
      gamma: 0.1,
      freezeInitialStability: false,
      freezeShortTermStability: false,
      numRelearningSteps: 0,
      epoch: 2,
      epochTotal: 4,
      progress: progress,
      splitIndex: 1,
      onProgress: onProgress,
      shouldAbort: shouldAbort,
    );

void main() {
  group('trainFsrsTrainingEpoch', () {
    test('consumes the next seeded permutation in iterator order', () {
      final batches = List.generate(5, (index) => _batch(index + 1.0));
      const seed = 71;
      final loader = FsrsTrainingBatchLoader(batches, BigInt.from(seed));
      final expectedLoader =
          FsrsTrainingBatchLoader(batches, BigInt.from(seed));
      final expected = expectedLoader.iterator();
      final expectedScheduler =
          FsrsCosineAnnealingLr(tMax: 8, initialLearningRate: 0.01);
      final initialParameters = _parameters();
      var expectedParameters = initialParameters;
      FsrsAdamState? expectedState;
      var expectedBatchCount = 0;
      FsrsTrainingBatch? batch;
      while ((batch = expected.nextBatch()) != null) {
        final update = optimizeFsrsTrainingBatch(
          batch!,
          expectedParameters,
          initialParameters,
          List<double>.filled(21, 1),
          expectedScheduler,
          state: expectedState,
          totalSize: 32,
          gamma: 0.1,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        );
        expectedParameters = update.parameters;
        expectedState = update.state;
        expectedBatchCount++;
      }

      final result = _train(
        loader: loader,
        scheduler: FsrsCosineAnnealingLr(tMax: 8, initialLearningRate: 0.01),
        progress: _progress(),
        parameters: _parameters(),
        onProgress: (_) {},
      );

      expect(result.batchCount, expectedBatchCount);
      expect(result.parameters, expectedParameters);
      expect(result.state?.firstMoment, expectedState?.firstMoment);
    });

    test('carries updated parameters and Adam moments through each batch', () {
      final batches = [_batch(8), _batch(12)];
      final parameters = _parameters();
      final initialParameters = [...parameters];
      final stddevs = List<double>.filled(21, 1);
      final expectedIterator =
          FsrsTrainingBatchLoader(batches, BigInt.zero).iterator();
      final expectedScheduler =
          FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02);
      var expectedParameters = parameters;
      FsrsAdamState? expectedState;
      FsrsTrainingBatch? batch;
      while ((batch = expectedIterator.nextBatch()) != null) {
        final expected = optimizeFsrsTrainingBatch(
          batch!,
          expectedParameters,
          initialParameters,
          stddevs,
          expectedScheduler,
          state: expectedState,
          totalSize: 32,
          gamma: 0.1,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        );
        expectedParameters = expected.parameters;
        expectedState = expected.state;
      }
      final result = _train(
        loader: FsrsTrainingBatchLoader(batches, BigInt.zero),
        scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
        progress: _progress(),
        parameters: parameters,
      );

      expect(result.parameters, expectedParameters);
      expect(result.state?.time, expectedState?.time);
      expect(result.state?.firstMoment, expectedState?.firstMoment);
      expect(result.state?.secondMoment, expectedState?.secondMoment);
      expect(result.schedulerStepCount, 1);
    });

    test('publishes progress after every optimized batch', () {
      final snapshots = <FsrsTrainingProgress>[];
      final result = _train(
        loader: FsrsTrainingBatchLoader(
          [_batch(8), _batch(12), _batch(16)],
          BigInt.zero,
        ),
        scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
        progress: _progress(),
        parameters: _parameters(),
        onProgress: snapshots.add,
      );

      expect(snapshots.map((snapshot) => snapshot.splits[1].itemsProcessed),
          [1, 2, 3]);
      expect(snapshots.map((snapshot) => snapshot.splits[1].itemsTotal),
          everyElement(3));
      expect(snapshots.map((snapshot) => snapshot.current), [5, 6, 7]);
      expect(
          snapshots.every((snapshot) => snapshot.splits[0].itemsProcessed == 1),
          isTrue);
      expect(result.progress, same(snapshots.last));
    });

    test('invokes the progress callback before the abort callback', () {
      final events = <String>[];
      _train(
        loader: FsrsTrainingBatchLoader([_batch(8)], BigInt.zero),
        scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
        progress: _progress(),
        parameters: _parameters(),
        onProgress: (_) => events.add('progress'),
        shouldAbort: () {
          events.add('abort');
          return false;
        },
      );

      expect(events, ['progress', 'abort']);
    });

    test('stops after the first updated batch when abort is requested', () {
      final batches = [_batch(8), _batch(12), _batch(16)];
      final snapshots = <FsrsTrainingProgress>[];
      final result = _train(
        loader: FsrsTrainingBatchLoader(batches, BigInt.zero),
        scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
        progress: _progress(),
        parameters: _parameters(),
        onProgress: snapshots.add,
        shouldAbort: () => true,
      );

      expect(result.interrupted, isTrue);
      expect(result.batchCount, 1);
      expect(result.schedulerStepCount, 0);
      expect(result.state?.time, 1);
      expect(result.progress, same(snapshots.single));
      expect(result.progress.splits[1].itemsProcessed, 1);
    });

    test('empty loader completes without callbacks or optimizer updates', () {
      final progress = _progress();
      var callbackCount = 0;
      final initialState = FsrsAdamState(
        time: 3,
        firstMoment: List<double>.filled(21, 0.25),
        secondMoment: List<double>.filled(21, 0.5),
      );
      final scheduler =
          FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02);
      final result = _train(
        loader: FsrsTrainingBatchLoader([], BigInt.zero),
        scheduler: scheduler,
        progress: progress,
        parameters: _parameters(),
        state: initialState,
        onProgress: (_) => callbackCount++,
        shouldAbort: () {
          callbackCount++;
          return true;
        },
      );

      expect(result.batchCount, 0);
      expect(result.interrupted, isFalse);
      expect(result.state, same(initialState));
      expect(result.schedulerStepCount, -1);
      expect(scheduler.stepCount, -1);
      expect(result.progress, same(progress));
      expect(callbackCount, 0);
    });

    test('retains scheduler advancement when batch optimization throws', () {
      final invalidBatch = FsrsTrainingBatch(
        timeHistories: const [
          [0, 1],
        ],
        ratingHistories: const [
          [3],
        ],
        deltaTs: const [8],
        labels: const [1],
        weights: const [1],
      );
      final scheduler =
          FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02);

      expect(
        () => _train(
          loader: FsrsTrainingBatchLoader([invalidBatch], BigInt.zero),
          scheduler: scheduler,
          progress: _progress(),
          parameters: _parameters(),
        ),
        throwsArgumentError,
      );
      expect(scheduler.stepCount, 0);
    });

    test('keeps input lists unchanged and returns immutable snapshots', () {
      final parameters = _parameters();
      final initial = [...parameters];
      final stddevs = List<double>.filled(21, 1);
      final originalParameters = [...parameters];
      final result = trainFsrsTrainingEpoch(
        loader: FsrsTrainingBatchLoader([_batch(8), _batch(12)], BigInt.zero),
        parameters: parameters,
        initialParameters: initial,
        parameterStddevs: stddevs,
        scheduler: FsrsCosineAnnealingLr(tMax: 5, initialLearningRate: 0.02),
        totalSize: 32,
        gamma: 0.1,
        freezeInitialStability: false,
        freezeShortTermStability: false,
        numRelearningSteps: 0,
        epoch: 2,
        epochTotal: 4,
        progress: _progress(),
        splitIndex: 1,
      );

      expect(parameters, originalParameters);
      expect(initial, originalParameters);
      expect(stddevs, everyElement(1));
      expect(() => result.parameters[0] = 0, throwsUnsupportedError);
      expect(() => result.progress.splits.add(result.progress.splits.first),
          throwsUnsupportedError);
      expect(() => result.state!.firstMoment[0] = 0, throwsUnsupportedError);
    });
  });
}
