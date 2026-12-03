// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

void main() {
  group('optimizeFsrsTrainingBatch', () {
    final parameters = initializeFsrsTrainingModelParameters(
      freezeShortTermStability: false,
    );
    final initialParameters = parameters;
    final stddevs = List<double>.filled(21, 1);
    final batch = FsrsTrainingBatch(
      timeHistories: const [
        [0],
        [2],
      ],
      ratingHistories: const [
        [3],
        [4],
      ],
      deltaTs: const [8],
      labels: const [1],
      weights: const [1],
    );

    test('calculates the batch gradient then advances Adam and clipping', () {
      final scheduler = FsrsCosineAnnealingLr(
        tMax: 4,
        initialLearningRate: 0.03,
      );
      final expectedScheduler = FsrsCosineAnnealingLr(
        tMax: 4,
        initialLearningRate: 0.03,
      );
      FsrsAdamState? state;
      var current = parameters;

      for (var index = 0; index < 2; index++) {
        final gradient = calculateFsrsTrainingBatchGradients(
          batch,
          current,
          initialParameters,
          stddevs,
          batchSize: batch.deltaTs.length,
          totalSize: 32,
          gamma: 0.1,
        );
        final rate = expectedScheduler.step();
        final expectedUpdate = updateFsrsTrainingParameters(
          current,
          gradient,
          state: state,
          learningRate: rate,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        );
        final result = optimizeFsrsTrainingBatch(
          batch,
          current,
          initialParameters,
          stddevs,
          scheduler,
          state: state,
          totalSize: 32,
          gamma: 0.1,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        );

        expect(result.gradients, gradient);
        expect(result.learningRate, rate);
        expect(result.parameters, expectedUpdate.parameters);
        _expectState(result.state, expectedUpdate.state);
        expect(result.schedulerStepCount, index);
        current = result.parameters;
        state = result.state;
      }
      expect(state!.time, 2);
      expect(scheduler.stepCount, 1);
    });

    test('freezes configured gradient slices and keeps input snapshots', () {
      final scheduler = FsrsCosineAnnealingLr(
        tMax: 2,
        initialLearningRate: 0.01,
      );
      final mutableParameters = [...parameters];
      final mutableInitial = [...initialParameters];
      final mutableStddevs = [...stddevs];
      final result = optimizeFsrsTrainingBatch(
        batch,
        mutableParameters,
        mutableInitial,
        mutableStddevs,
        scheduler,
        totalSize: 32,
        gamma: 0,
        freezeInitialStability: true,
        freezeShortTermStability: true,
        numRelearningSteps: 0,
      );

      expect(result.gradients, hasLength(21));
      expect(result.state.firstMoment.take(4), everyElement(0));
      expect(result.state.firstMoment.skip(17).take(3), everyElement(0));
      expect(mutableParameters, parameters);
      expect(mutableInitial, initialParameters);
      expect(mutableStddevs, stddevs);
      expect(() => result.gradients[0] = 1, throwsUnsupportedError);
      expect(() => result.parameters[0] = 1, throwsUnsupportedError);
      expect(() => result.state.firstMoment[0] = 1, throwsUnsupportedError);
    });

    test('runs clipping after a valid zero-rate update', () {
      final scheduler = FsrsCosineAnnealingLr(
        tMax: 5,
        initialLearningRate: 0,
      );
      final outOfRange = [...parameters]..[0] = 0.0005;
      final result = optimizeFsrsTrainingBatch(
        batch,
        outOfRange,
        initialParameters,
        stddevs,
        scheduler,
        totalSize: 32,
        gamma: 0,
        freezeInitialStability: false,
        freezeShortTermStability: false,
        numRelearningSteps: 0,
      );

      expect(result.learningRate, 0);
      expect(result.parameters[0], closeTo(0.001, 1e-8));
      expect(result.state.time, 1);
      expect(result.state.firstMoment.any((value) => value != 0), isTrue);
      expect(scheduler.stepCount, 0);
    });

    test('advances scheduler before invalid batch-gradient validation', () {
      final scheduler = FsrsCosineAnnealingLr(
        tMax: 3,
        initialLearningRate: 0.02,
      );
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

      expect(
        () => optimizeFsrsTrainingBatch(
          invalidBatch,
          parameters,
          initialParameters,
          stddevs,
          scheduler,
          totalSize: 32,
          gamma: 0,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        ),
        throwsArgumentError,
      );
      expect(scheduler.stepCount, 0);
    });
  });
}

void _expectState(FsrsAdamState actual, FsrsAdamState expected) {
  expect(actual.time, expected.time);
  expect(actual.firstMoment, expected.firstMoment);
  expect(actual.secondMoment, expected.secondMoment);
}
