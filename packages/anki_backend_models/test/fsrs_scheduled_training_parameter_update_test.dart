// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

void main() {
  group('updateFsrsTrainingParametersForScheduledBatch', () {
    final parameters = List<double>.generate(21, (index) => 0.2 + index / 10);
    final gradients = List<double>.generate(21, (index) => (index + 1) / 10);

    test('uses successive scheduled rates and matches explicit composition',
        () {
      final scheduler = FsrsCosineAnnealingLr(
        tMax: 4,
        initialLearningRate: 0.03,
      );
      final expectedScheduler = FsrsCosineAnnealingLr(
        tMax: 4,
        initialLearningRate: 0.03,
      );
      FsrsAdamState? state;
      List<double> currentParameters = parameters;

      for (var batch = 0; batch < 3; batch++) {
        final expectedRate = expectedScheduler.step();
        final expected = updateFsrsTrainingParameters(
          currentParameters,
          gradients,
          state: state,
          learningRate: expectedRate,
          freezeInitialStability: batch == 1,
          freezeShortTermStability: batch == 2,
          numRelearningSteps: batch,
        );
        final actual = updateFsrsTrainingParametersForScheduledBatch(
          scheduler,
          currentParameters,
          gradients,
          state: state,
          freezeInitialStability: batch == 1,
          freezeShortTermStability: batch == 2,
          numRelearningSteps: batch,
        );

        expect(actual.learningRate, expectedRate);
        expect(actual.parameters, expected.parameters);
        _expectState(actual.state, expected.state);
        expect(actual.schedulerStepCount, batch);
        expect(scheduler.stepCount, batch);
        currentParameters = actual.parameters;
        state = actual.state;
      }
    });

    test('applies the cosine trough rate as a zero-rate Adam update', () {
      final scheduler = FsrsCosineAnnealingLr(
        tMax: 5,
        initialLearningRate: 0.04,
      );
      final expectedScheduler = FsrsCosineAnnealingLr(
        tMax: 5,
        initialLearningRate: 0.04,
      );
      FsrsAdamState? state;
      var currentParameters = parameters;
      late final FsrsScheduledTrainingParameterUpdateResult trough;

      for (var batch = 0; batch <= 5; batch++) {
        final expectedRate = expectedScheduler.step();
        final expected = updateFsrsTrainingParameters(
          currentParameters,
          gradients,
          state: state,
          learningRate: expectedRate,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        );
        final actual = updateFsrsTrainingParametersForScheduledBatch(
          scheduler,
          currentParameters,
          gradients,
          state: state,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        );
        expect(actual.learningRate, expectedRate);
        expect(actual.parameters, expected.parameters);
        _expectState(actual.state, expected.state);
        expect(actual.schedulerStepCount, batch);
        currentParameters = actual.parameters;
        state = actual.state;
        if (batch == 5) trough = actual;
      }

      expect(trough.learningRate, 0);
      expect(trough.state.time, 6);
      expect(trough.parameters, currentParameters);
      expect(trough.state.firstMoment.any((value) => value != 0), isTrue);
    });

    test('does not mutate inputs and returns immutable update snapshots', () {
      final inputParameters = List<double>.of(parameters);
      final inputGradients = List<double>.of(gradients);
      final state = stepFsrsAdam(
        parameters,
        gradients,
        learningRate: 0.01,
      ).state;
      final firstMomentBefore = List<double>.of(state.firstMoment);
      final secondMomentBefore = List<double>.of(state.secondMoment);
      final result = updateFsrsTrainingParametersForScheduledBatch(
        FsrsCosineAnnealingLr(tMax: 4, initialLearningRate: 0.03),
        inputParameters,
        inputGradients,
        state: state,
        freezeInitialStability: false,
        freezeShortTermStability: false,
        numRelearningSteps: 0,
      );

      expect(inputParameters, parameters);
      expect(inputGradients, gradients);
      expect(state.firstMoment, firstMomentBefore);
      expect(state.secondMoment, secondMomentBefore);
      expect(() => result.parameters[0] = 0, throwsUnsupportedError);
      expect(() => result.state.firstMoment[0] = 0, throwsUnsupportedError);
      expect(() => result.state.secondMoment[0] = 0, throwsUnsupportedError);
    });

    test('advances the rate before rejecting malformed update arguments', () {
      final scheduler = FsrsCosineAnnealingLr(
        tMax: 4,
        initialLearningRate: 0.03,
      );

      expect(
        () => updateFsrsTrainingParametersForScheduledBatch(
          scheduler,
          parameters,
          List<double>.filled(20, 1),
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        ),
        throwsArgumentError,
      );
      expect(scheduler.stepCount, 0);

      expect(
        () => updateFsrsTrainingParametersForScheduledBatch(
          scheduler,
          parameters,
          gradients,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: -1,
        ),
        throwsArgumentError,
      );
      expect(scheduler.stepCount, 1);
    });
  });
}

void _expectState(FsrsAdamState actual, FsrsAdamState expected) {
  expect(actual.time, expected.time);
  expect(actual.firstMoment, expected.firstMoment);
  expect(actual.secondMoment, expected.secondMoment);
}
