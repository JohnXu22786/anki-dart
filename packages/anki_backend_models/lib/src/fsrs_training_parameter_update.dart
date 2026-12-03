// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_adam.dart';
import 'fsrs_gradient_masking.dart';
import 'fsrs_parameter_clipping.dart';

const _fsrsTrainingParameterCount = 21;

/// Immutable result of one source-ordered FSRS training parameter update.
class FsrsTrainingParameterUpdateResult {
  FsrsTrainingParameterUpdateResult({
    required List<double> parameters,
    required this.state,
  }) : parameters = List<double>.unmodifiable(parameters);

  /// Clipped parameter snapshot after the Adam update.
  final List<double> parameters;

  /// Adam moments produced by the update, before parameter clipping.
  final FsrsAdamState state;
}

/// Composes one FSRS 5.2.0 training parameter update in source order.
///
/// This ports only one already-differentiated training update: gradients are
/// supplied by the caller, and this helper does not calculate gradients or
/// execute training epochs. It masks configured frozen gradients, applies one
/// Burn-compatible Adam step, then clips the updated parameters. Caller-owned
/// lists and the optional [state] are never mutated. A zero learning rate is
/// valid: Adam moments still advance, the parameters are unchanged by Adam,
/// and clipping still runs.
FsrsTrainingParameterUpdateResult updateFsrsTrainingParameters(
  List<double> parameters,
  List<double> gradients, {
  FsrsAdamState? state,
  required double learningRate,
  required bool freezeInitialStability,
  required bool freezeShortTermStability,
  required int numRelearningSteps,
}) {
  _validateFsrsTrainingVector(parameters, 'parameters');
  _validateFsrsTrainingVector(gradients, 'gradients');
  if (state != null &&
      (state.firstMoment.length != _fsrsTrainingParameterCount ||
          state.secondMoment.length != _fsrsTrainingParameterCount)) {
    throw ArgumentError('Adam state must contain exactly 21 moments');
  }
  if (!learningRate.isFinite || learningRate < 0) {
    throw ArgumentError.value(
      learningRate,
      'learningRate',
      'must be finite and nonnegative',
    );
  }
  if (numRelearningSteps < 0) {
    throw ArgumentError.value(
      numRelearningSteps,
      'numRelearningSteps',
      'must not be negative',
    );
  }

  final maskedGradients = maskFsrsParameterGradients(
    gradients,
    freezeInitialStability: freezeInitialStability,
    freezeShortTermStability: freezeShortTermStability,
  );
  final adamResult = stepFsrsAdam(
    parameters,
    maskedGradients,
    learningRate: learningRate,
    state: state,
  );
  final clippedParameters = clipFsrsParameters(
    adamResult.parameters,
    numRelearningSteps: numRelearningSteps,
    enableShortTerm: !freezeShortTermStability,
  );
  return FsrsTrainingParameterUpdateResult(
    parameters: clippedParameters,
    state: adamResult.state,
  );
}

void _validateFsrsTrainingVector(List<double> values, String name) {
  if (values.length != _fsrsTrainingParameterCount) {
    throw ArgumentError.value(
      values.length,
      '$name.length',
      'must be $_fsrsTrainingParameterCount',
    );
  }
  for (var index = 0; index < values.length; index++) {
    if (!values[index].isFinite) {
      throw ArgumentError.value(
          values[index], '$name[$index]', 'must be finite');
    }
  }
}
