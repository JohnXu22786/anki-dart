// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

void main() {
  group('updateFsrsTrainingParameters', () {
    final parameters = List<double>.generate(21, (index) => 0.2 + index / 10);
    final gradients = List<double>.generate(21, (index) => (index + 1) / 10);

    test('matches source-ordered helper calls for first and continued steps',
        () {
      final first = updateFsrsTrainingParameters(
        parameters,
        gradients,
        learningRate: 0.03,
        freezeInitialStability: true,
        freezeShortTermStability: false,
        numRelearningSteps: 0,
      );
      final firstExpectedAdam = stepFsrsAdam(
        parameters,
        maskFsrsParameterGradients(
          gradients,
          freezeInitialStability: true,
          freezeShortTermStability: false,
        ),
        learningRate: 0.03,
      );
      expect(
        first.parameters,
        clipFsrsParameters(
          firstExpectedAdam.parameters,
          numRelearningSteps: 0,
          enableShortTerm: true,
        ),
      );
      _expectState(first.state, firstExpectedAdam.state);

      final continuedGradients = gradients.reversed.toList();
      final continued = updateFsrsTrainingParameters(
        first.parameters,
        continuedGradients,
        learningRate: 0.02,
        state: first.state,
        freezeInitialStability: false,
        freezeShortTermStability: true,
        numRelearningSteps: 2,
      );
      final continuedExpectedAdam = stepFsrsAdam(
        first.parameters,
        maskFsrsParameterGradients(
          continuedGradients,
          freezeInitialStability: false,
          freezeShortTermStability: true,
        ),
        learningRate: 0.02,
        state: first.state,
      );
      expect(
        continued.parameters,
        clipFsrsParameters(
          continuedExpectedAdam.parameters,
          numRelearningSteps: 2,
          enableShortTerm: false,
        ),
      );
      _expectState(continued.state, continuedExpectedAdam.state);
    });

    test('freezes only configured gradient slices and selects short-term floor',
        () {
      final initialFrozen = updateFsrsTrainingParameters(
        [...parameters.take(19), -1.0, parameters[20]],
        gradients,
        learningRate: 0.03,
        freezeInitialStability: true,
        freezeShortTermStability: false,
        numRelearningSteps: 0,
      );
      final unmaskedInitial = stepFsrsAdam(
        [...parameters.take(19), -1.0, parameters[20]],
        List<double>.generate(21, (index) => index < 4 ? 0 : gradients[index]),
        learningRate: 0.03,
      );
      _expectState(initialFrozen.state, unmaskedInitial.state);

      final shortTermFrozen = updateFsrsTrainingParameters(
        [...parameters.take(19), -1.0, parameters[20]],
        gradients,
        learningRate: 0.03,
        freezeInitialStability: false,
        freezeShortTermStability: true,
        numRelearningSteps: 0,
      );
      final unmaskedShortTerm = stepFsrsAdam(
        [...parameters.take(19), -1.0, parameters[20]],
        List<double>.generate(
          21,
          (index) => index >= 17 && index < 20 ? 0 : gradients[index],
        ),
        learningRate: 0.03,
      );
      _expectState(shortTermFrozen.state, unmaskedShortTerm.state);
      expect(shortTermFrozen.parameters[17], lessThanOrEqualTo(2.0));
      expect(shortTermFrozen.parameters[18], lessThanOrEqualTo(2.0));
      expect(shortTermFrozen.parameters[19], 0.0);
      expect(initialFrozen.parameters[19], closeTo(0.01, 1e-8));
      expect(shortTermFrozen.parameters[20], closeTo(0.8, 1e-7));
      expect(initialFrozen.state.firstMoment[4], isNot(0.0));
      expect(shortTermFrozen.state.firstMoment[16], isNot(0.0));
      expect(shortTermFrozen.state.firstMoment[20], isNot(0.0));
    });

    test('clips after Adam while preserving pre-clip optimizer moments', () {
      final update = updateFsrsTrainingParameters(
        [200, ...List<double>.filled(20, 0.5)],
        List<double>.filled(21, -1),
        learningRate: 10,
        freezeInitialStability: false,
        freezeShortTermStability: false,
        numRelearningSteps: 0,
      );
      final adamOnly = stepFsrsAdam(
        [200, ...List<double>.filled(20, 0.5)],
        List<double>.filled(21, -1),
        learningRate: 10,
      );
      expect(
          update.parameters,
          clipFsrsParameters(
            adamOnly.parameters,
            numRelearningSteps: 0,
            enableShortTerm: true,
          ));
      _expectState(update.state, adamOnly.state);
      expect(adamOnly.parameters[0], greaterThan(100.0));
      expect(update.parameters[0], 100.0);
      expect(update.state.firstMoment[0], closeTo(-0.1, 1e-7));
    });

    test('zero rate still updates Adam moments and clips the parameters', () {
      final originalParameters = <double>[
        200,
        ...List<double>.filled(20, 0.5),
      ];
      final zeroRate = updateFsrsTrainingParameters(
        originalParameters,
        List<double>.filled(21, -1),
        learningRate: 0,
        freezeInitialStability: false,
        freezeShortTermStability: false,
        numRelearningSteps: 0,
      );
      final adamOnly = stepFsrsAdam(
        originalParameters,
        List<double>.filled(21, -1),
        learningRate: 0,
      );

      expect(
        zeroRate.parameters,
        clipFsrsParameters(
          originalParameters,
          numRelearningSteps: 0,
          enableShortTerm: true,
        ),
      );
      expect(zeroRate.parameters[0], 100);
      expect(zeroRate.state.time, 1);
      expect(zeroRate.state.firstMoment, adamOnly.state.firstMoment);
      expect(zeroRate.state.secondMoment, adamOnly.state.secondMoment);
      expect(zeroRate.state.firstMoment[0], closeTo(-0.1, 1e-7));
    });

    test('rejects malformed vectors, state, options, and nonfinite inputs', () {
      for (final length in [20, 22]) {
        expect(
          () => updateFsrsTrainingParameters(
            List<double>.filled(length, 1),
            List<double>.filled(21, 1),
            learningRate: 0.1,
            freezeInitialStability: false,
            freezeShortTermStability: false,
            numRelearningSteps: 0,
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => updateFsrsTrainingParameters(
          parameters,
          List<double>.filled(20, 1),
          learningRate: 0.1,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        ),
        throwsArgumentError,
      );
      final incompatibleState = FsrsAdamState(
        time: 1,
        firstMoment: [1],
        secondMoment: [1],
      );
      expect(
        () => updateFsrsTrainingParameters(
          parameters,
          gradients,
          learningRate: 0.1,
          state: incompatibleState,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: 0,
        ),
        throwsArgumentError,
      );
      for (final learningRate in [-0.1, double.nan, double.infinity]) {
        expect(
          () => updateFsrsTrainingParameters(
            parameters,
            gradients,
            learningRate: learningRate,
            freezeInitialStability: false,
            freezeShortTermStability: false,
            numRelearningSteps: 0,
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => updateFsrsTrainingParameters(
          parameters,
          gradients,
          learningRate: 0.1,
          freezeInitialStability: false,
          freezeShortTermStability: false,
          numRelearningSteps: -1,
        ),
        throwsArgumentError,
      );
      for (final bad in [double.nan, double.infinity]) {
        final badParameters = List<double>.of(parameters)..[5] = bad;
        final badGradients = List<double>.of(gradients)..[5] = bad;
        expect(
          () => updateFsrsTrainingParameters(
            badParameters,
            gradients,
            learningRate: 0.1,
            freezeInitialStability: false,
            freezeShortTermStability: false,
            numRelearningSteps: 0,
          ),
          throwsArgumentError,
        );
        expect(
          () => updateFsrsTrainingParameters(
            parameters,
            badGradients,
            learningRate: 0.1,
            freezeInitialStability: true,
            freezeShortTermStability: false,
            numRelearningSteps: 0,
          ),
          throwsArgumentError,
        );
      }
    });

    test('returns immutable snapshots without mutating caller-owned values',
        () {
      final inputParameters = List<double>.of(parameters);
      final inputGradients = List<double>.of(gradients);
      final prior = stepFsrsAdam(
        inputParameters,
        inputGradients,
        learningRate: 0.01,
      ).state;
      final parametersBefore = List<double>.of(inputParameters);
      final gradientsBefore = List<double>.of(inputGradients);
      final priorMoment1Before = List<double>.of(prior.firstMoment);
      final priorMoment2Before = List<double>.of(prior.secondMoment);
      final update = updateFsrsTrainingParameters(
        inputParameters,
        inputGradients,
        learningRate: 0.01,
        state: prior,
        freezeInitialStability: false,
        freezeShortTermStability: false,
        numRelearningSteps: 0,
      );

      expect(inputParameters, parametersBefore);
      expect(inputGradients, gradientsBefore);
      expect(prior.firstMoment, priorMoment1Before);
      expect(prior.secondMoment, priorMoment2Before);
      expect(() => update.parameters[0] = 0, throwsUnsupportedError);
      expect(() => update.state.firstMoment[0] = 0, throwsUnsupportedError);
      expect(() => update.state.secondMoment[0] = 0, throwsUnsupportedError);
    });
  });
}

void _expectState(FsrsAdamState actual, FsrsAdamState expected) {
  expect(actual.time, expected.time);
  expect(actual.firstMoment, expected.firstMoment);
  expect(actual.secondMoment, expected.secondMoment);
}
