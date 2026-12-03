// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:math' as math;
import 'dart:typed_data';

import 'fsrs_binary_cross_entropy.dart';
import 'fsrs_l2_regularization.dart';
import 'fsrs_training_batch.dart';
import 'fsrs_training_predictions.dart';

const _parameterCount = 21;
const _stabilityMin = 0.001;
const _stabilityMax = 36500.0;
const _difficultyMin = 1.0;
const _difficultyMax = 10.0;

/// Calculates the Float32 gradient of one FSRS training batch objective.
///
/// The differentiated objective is the source model's Sum weighted BCE plus
/// its batch-scaled L2 regularization. The packed batch and parameter vectors
/// are read only. The returned 21-value gradient is an immutable Float32
/// snapshot; this function does not mask gradients or advance an optimizer.
///
/// [batchSize] must match the packed batch item count. [totalSize] and
/// [gamma] scale the L2 term using FSRS 5.2.0 semantics.
List<double> calculateFsrsTrainingBatchGradients(
  FsrsTrainingBatch batch,
  List<double> currentParameters,
  List<double> initialParameters,
  List<double> parameterStddevs, {
  required int batchSize,
  required int totalSize,
  required double gamma,
}) {
  if (currentParameters.length != _parameterCount) {
    throw ArgumentError.value(
      currentParameters.length,
      'currentParameters.length',
      'must contain exactly $_parameterCount FSRS training values',
    );
  }
  if (batchSize != batch.deltaTs.length) {
    throw ArgumentError.value(
      batchSize,
      'batchSize',
      'must match the packed batch item count (${batch.deltaTs.length})',
    );
  }

  // Reuse the package's public validation and source-compatible edge checks.
  final predictions = predictFsrsTrainingBatchRetrievability(
    batch,
    currentParameters,
  );
  calculateFsrsBinaryCrossEntropy(
    predictions,
    batch.labels.map((label) => label.toDouble()).toList(),
    batch.weights,
    reduction: FsrsBceReduction.sum,
  );
  calculateFsrsL2Regularization(
    currentParameters,
    initialParameters,
    parameterStddevs,
    batchSize: batchSize,
    totalSize: totalSize,
    gamma: gamma,
  );

  final tape = _Tape();
  final parameters = List<_Value>.generate(
    _parameterCount,
    (index) => tape.variable(_f32(currentParameters[index])),
  );
  final stability = List<_Value>.generate(batchSize, (_) => tape.constant(0));
  final difficulty = List<_Value>.generate(batchSize, (_) => tape.constant(0));

  for (var row = 0; row < batch.timeHistories.length; row++) {
    for (var item = 0; item < batchSize; item++) {
      final rating = _f32(batch.ratingHistories[row][item]);
      final deltaT = _f32(batch.timeHistories[row][item]);
      final lastS = stability[item].clamp(_stabilityMin, _stabilityMax);
      final lastD = difficulty[item].clamp(_difficultyMin, _difficultyMax);
      final retrievability = _powerForgettingCurve(
        parameters,
        tape.constant(deltaT),
        lastS,
      );

      final successBonus = rating == 2
          ? parameters[15]
          : rating == 4
              ? parameters[16]
              : tape.constant(1);
      final success = lastS *
          ((parameters[8].exp() * (tape.constant(11) - lastD)) *
                  lastS.pow(parameters[9].neg()) *
                  (((tape.constant(1) - retrievability) * parameters[10])
                          .exp() -
                      tape.constant(1)) *
                  successBonus +
              tape.constant(1));

      final failureValue = parameters[11] *
          lastD.pow(parameters[12].neg()) *
          ((lastS + tape.constant(1)).pow(parameters[13]) - tape.constant(1)) *
          ((tape.constant(1) - retrievability) * parameters[14]).exp();
      final failureMinimum = lastS / (parameters[17] * parameters[18]).exp();
      final failure = failureValue.min(failureMinimum);

      var shortFactor =
          (parameters[17] * (tape.constant(rating - 3) + parameters[18]))
                  .exp() *
              lastS.pow(parameters[19].neg());
      if (rating >= 3) {
        shortFactor = shortFactor.max(tape.constant(1));
      }
      final shortTerm = stability[item] * shortFactor;

      var newS = rating == 1 ? failure : success;
      if (deltaT == 0) newS = shortTerm;

      final deltaD = parameters[6].neg() * tape.constant(rating - 3);
      final updatedD =
          lastD + (tape.constant(10) - lastD) * (deltaD / tape.constant(9));
      final initDifficulty = parameters[4] -
          (parameters[5] * tape.constant(3)).exp() +
          tape.constant(1);
      var newD = (parameters[7] * (initDifficulty - updatedD) + updatedD)
          .clamp(_difficultyMin, _difficultyMax);

      if (row == 0 && stability[item].value == 0) {
        final initRating = rating.clamp(1, 4).toDouble();
        newS = parameters[initRating.toInt() - 1];
        newD = (parameters[4] -
                (parameters[5] * tape.constant(initRating - 1)).exp() +
                tape.constant(1))
            .clamp(_difficultyMin, _difficultyMax);
      }

      if (rating == 0) {
        newS = lastS;
        newD = lastD;
      }
      stability[item] = newS.clamp(_stabilityMin, _stabilityMax);
      difficulty[item] = newD.clamp(_difficultyMin, _difficultyMax);
    }
  }

  var objective = tape.constant(0);
  for (var item = 0; item < batchSize; item++) {
    final prediction = _powerForgettingCurve(
      parameters,
      tape.constant(_f32(batch.deltaTs[item])),
      stability[item],
    );
    final label = tape.constant(batch.labels[item].toDouble());
    final weight = tape.constant(_f32(batch.weights[item]));
    final logLoss = label * prediction.log() +
        (label.neg() + tape.constant(1)) *
            (prediction.neg() + tape.constant(1)).log();
    objective = objective + (logLoss * weight).neg();
  }

  final scale = gamma * batchSize.toDouble() / totalSize.toDouble();
  if (batchSize > 0 && scale != 0) {
    for (var index = 0; index < _parameterCount; index++) {
      final difference =
          parameters[index] - tape.constant(_f32(initialParameters[index]));
      final stddev = _f32(parameterStddevs[index]);
      final penalty = difference.pow(tape.constant(2)) /
          tape.constant(_mul32(stddev, stddev));
      objective = objective + penalty * tape.constant(_f32(scale));
    }
  }

  tape.backward(objective);
  return List<double>.unmodifiable(
    parameters.map((parameter) => _f32(parameter.gradient)),
  );
}

_Value _powerForgettingCurve(
  List<_Value> parameters,
  _Value time,
  _Value stability,
) {
  final decay = parameters[20].neg();
  final factor =
      (decay.pow(tapeConstant(-1)) * _Value.constant(_f32(math.log(0.9))))
              .exp() -
          _Value.constant(1);
  return ((time / stability) * factor + _Value.constant(1)).pow(decay);
}

_Value tapeConstant(double value) => _Value.constant(value);

class _Tape {
  final nodes = <_Value>[];

  _Value variable(double value) => _append(_Value(this, value, true));

  _Value constant(double value) => _append(_Value(this, _f32(value), false));

  _Value _append(_Value value) {
    nodes.add(value);
    return value;
  }

  void backward(_Value output) {
    output.gradient = 1;
    for (var index = nodes.length - 1; index >= 0; index--) {
      final node = nodes[index];
      for (final edge in node.parents) {
        edge.parent.gradient = _add32(
          edge.parent.gradient,
          _mul32(node.gradient, edge.derivative),
        );
      }
    }
  }
}

class _Edge {
  const _Edge(this.parent, this.derivative);

  final _Value parent;
  final double derivative;
}

class _Value {
  _Value(this.tape, this.value, this.trainable);

  factory _Value.constant(double value) => _Value(null, _f32(value), false);

  final _Tape? tape;
  final double value;
  final bool trainable;
  final parents = <_Edge>[];
  double gradient = 0;

  _Value _result(double result, List<_Edge> edges) {
    final tape = this.tape ?? edges.firstOrNull?.parent.tape;
    if (tape == null) return _Value.constant(result);
    final value = tape._append(_Value(tape, _f32(result), false));
    value.parents.addAll(edges);
    return value;
  }

  _Value _binary(_Value other, double result, double leftDerivative,
      double rightDerivative) {
    final edges = <_Edge>[];
    if (trainable || parents.isNotEmpty) {
      edges.add(_Edge(this, _f32(leftDerivative)));
    }
    if (other.trainable || other.parents.isNotEmpty) {
      edges.add(_Edge(other, _f32(rightDerivative)));
    }
    return _result(result, edges);
  }

  _Value operator +(_Value other) =>
      _binary(other, _add32(value, other.value), 1, 1);

  _Value operator -(_Value other) =>
      _binary(other, _sub32(value, other.value), 1, -1);

  _Value operator *(_Value other) =>
      _binary(other, _mul32(value, other.value), other.value, value);

  _Value operator /(_Value other) => _binary(
        other,
        _div32(value, other.value),
        _div32(1, other.value),
        _div32(-value, _mul32(other.value, other.value)),
      );

  _Value neg() => this * _Value.constant(-1);

  _Value exp() {
    final result = _f32(math.exp(value));
    return _unary(result, result);
  }

  _Value log() => _unary(_f32(math.log(value)), _div32(1, value));

  _Value pow(_Value exponent) {
    final result = _f32(math.pow(value, exponent.value));
    final left = _mul32(
        exponent.value, _f32(math.pow(value, _sub32(exponent.value, 1))));
    final right = _mul32(result, _f32(math.log(value)));
    return _binary(exponent, result, left, right);
  }

  _Value clamp(double min, double max) {
    final bounded = value.clamp(min, max).toDouble();
    return _unary(_f32(bounded), value < min || value > max ? 0 : 1);
  }

  // Source masks use strict comparisons, so ties keep the original input.
  _Value min(_Value other) => value <= other.value ? this : other;

  _Value max(_Value other) => value >= other.value ? this : other;

  _Value _unary(double result, double derivative) {
    final edges = trainable || parents.isNotEmpty
        ? <_Edge>[_Edge(this, _f32(derivative))]
        : <_Edge>[];
    return _result(result, edges);
  }
}

double _f32(num value) => (Float32List(1)..[0] = value.toDouble())[0];
double _add32(num a, num b) => _f32(_f32(a) + _f32(b));
double _sub32(num a, num b) => _f32(_f32(a) - _f32(b));
double _mul32(num a, num b) => _f32(_f32(a) * _f32(b));
double _div32(num a, num b) => _f32(_f32(a) / _f32(b));
