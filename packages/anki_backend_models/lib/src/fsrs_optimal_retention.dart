// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:math' as math;
import 'dart:typed_data';

import 'fsrs_simulation.dart';
import 'fsrs_simulation_card.dart';
import 'fsrs_simulator_config.dart';

/// Core-compatible progress for FSRS optimal-retention search.
///
/// Core does not report a total for this search, so [total] is always zero.
class FsrsComputeRetentionProgress {
  const FsrsComputeRetentionProgress({required this.current, this.total = 0});

  final int current;
  final int total;
}

/// The FSRS optimal-retention search was cancelled by its progress callback.
final class FsrsOptimalRetentionInterrupted implements Exception {
  const FsrsOptimalRetentionInterrupted();

  @override
  String toString() => 'FsrsOptimalRetentionInterrupted';
}

/// FSRS could not find an optimum inside the supported retention interval.
final class FsrsOptimalRetentionNotFound implements Exception {
  const FsrsOptimalRetentionNotFound();

  @override
  String toString() => 'FsrsOptimalRetentionNotFound';
}

/// Searches the FSRS 5.2.0 bounded desired-retention interval using seeded
/// simulations and the source's bounded Brent maximizer.
///
/// [onProgress] is invoked once before each sample. Returning false cancels the
/// search. Input cards and configuration are passed through the immutable
/// simulator and are not changed.
double computeFsrsOptimalRetention({
  required FsrsSimulatorConfig config,
  List<double>? parameters,
  List<FsrsSimulationCard>? existingCards,
  bool Function(FsrsComputeRetentionProgress progress)? onProgress,
}) {
  if (config.learnSpan <= 0) {
    throw ArgumentError.value(
        config.learnSpan, 'learnSpan', 'must be positive');
  }
  const minRetention = 0.70;
  const maxRetention = 0.95;
  const minTolerance = 1e-10;
  const golden = 0.381966;
  const maxIterations = 64;
  const tolerance = 0.01;
  final params =
      checkAndFillFsrsSimulationParameters(parameters ?? config.params);
  final sampleSize = fsrsOptimalRetentionSampleSize(config.learnSpan);
  var current = 0;

  double sample(double retention) {
    current++;
    if (!(onProgress?.call(FsrsComputeRetentionProgress(current: current)) ??
        true)) {
      throw const FsrsOptimalRetentionInterrupted();
    }
    var sum = 0.0;
    for (var index = 0; index < sampleSize; index++) {
      final result = simulateFsrsReview(
        config: config,
        parameters: params,
        desiredRetention: retention,
        seed: BigInt.from(index + 42),
        existingCards: existingCards,
      );
      final totalMemorized = result.memorizedCountPerDay.last;
      var totalCost = 0.0;
      for (final cost in result.costPerDay) {
        totalCost = _f(totalCost + cost);
      }
      final objective = totalCost / totalMemorized;
      if (!objective.isFinite) throw const FsrsOptimalRetentionNotFound();
      sum = _f(sum + _f(objective));
      if (!sum.isFinite) throw const FsrsOptimalRetentionNotFound();
    }
    return _f(sum / _f(sampleSize.toDouble()));
  }

  var x = minRetention;
  var w = x;
  var v = x;
  var fx = sample(x);
  var fw = fx;
  var fv = fx;
  var a = minRetention;
  var b = maxRetention;
  var deltaX = 0.0;
  var iteration = 0;
  var rat = 0.0;
  var u = 0.0;

  while (iteration < maxIterations) {
    final tol1 = _fma(tolerance, x.abs(), minTolerance);
    final tol2 = _f(2.0 * tol1);
    final midpoint = _f(0.5 * _f(a + b));
    if (_f(x - midpoint).abs() < _fma(0.5, -_f(b - a), tol2)) break;
    if (deltaX.abs() <= tol1) {
      deltaX = _f((x >= midpoint ? a : b) - x);
      rat = _f(golden * deltaX);
    } else {
      final tmp1 = _f(_f(x - w) * _f(fx - fv));
      var tmp2 = _f(_f(x - v) * _f(fx - fw));
      var p = _fma(_f(x - v), tmp2, -_f(_f(x - w) * tmp1));
      tmp2 = _f(2.0 * _f(tmp2 - tmp1));
      if (tmp2 > 0) p = -p;
      tmp2 = tmp2.abs();
      final deltaXTmp = deltaX;
      deltaX = rat;
      if (p > _f(tmp2 * _f(a - x)) &&
          p < _f(tmp2 * _f(b - x)) &&
          p.abs() < _f(_f(0.5 * tmp2) * deltaXTmp).abs()) {
        rat = _f(p / tmp2);
        u = _f(x + rat);
        if (_f(u - a) < tol2 || _f(b - u) < tol2) {
          rat = _xmidSign(midpoint, x, tol1);
        }
      } else {
        deltaX = _f((x >= midpoint ? a : b) - x);
        rat = _f(golden * deltaX);
      }
    }
    u = _f(x + (rat.abs() < tol1 ? _f(tol1 * (rat >= 0 ? 1.0 : -1.0)) : rat));
    final fu = sample(u);
    if (fu > fx) {
      if (u < x) {
        a = u;
      } else {
        b = u;
      }
      if (fu <= fw || w == x) {
        v = w;
        w = u;
        fv = fw;
        fw = fu;
      } else if (fu <= fv || v == x || v == w) {
        v = u;
        fv = fu;
      }
    } else {
      if (u >= x) {
        a = x;
      } else {
        b = x;
      }
      v = w;
      w = x;
      x = u;
      fv = fw;
      fw = fx;
      fx = fu;
    }
    iteration++;
  }
  if (iteration < maxIterations && x >= minRetention && x <= maxRetention) {
    return x;
  }
  throw const FsrsOptimalRetentionNotFound();
}

/// Asynchronous counterpart to [computeFsrsOptimalRetention].
///
/// It yields between seeded simulations so callers can render progress and
/// cancel a long search without blocking the UI isolate. [shouldAbort] is
/// polled after each yield and seeded simulation.
Future<double> computeFsrsOptimalRetentionAsync({
  required FsrsSimulatorConfig config,
  List<double>? parameters,
  List<FsrsSimulationCard>? existingCards,
  bool Function(FsrsComputeRetentionProgress progress)? onProgress,
  bool Function()? shouldAbort,
}) async {
  if (config.learnSpan <= 0) {
    throw ArgumentError.value(
        config.learnSpan, 'learnSpan', 'must be positive');
  }
  const minRetention = 0.70;
  const maxRetention = 0.95;
  const minTolerance = 1e-10;
  const golden = 0.381966;
  const maxIterations = 64;
  const tolerance = 0.01;
  final params =
      checkAndFillFsrsSimulationParameters(parameters ?? config.params);
  final inputParameters = List<double>.unmodifiable(params);
  final List<FsrsSimulationCard> inputCards;
  try {
    inputCards = await snapshotFsrsSimulationCardsAsync(
      existingCards: existingCards,
      shouldAbort: shouldAbort,
    );
  } on FsrsSimulationInterrupted {
    throw const FsrsOptimalRetentionInterrupted();
  }
  final sampleSize = fsrsOptimalRetentionSampleSize(config.learnSpan);
  var current = 0;

  Future<double> sample(double retention) async {
    current++;
    if (!(onProgress?.call(FsrsComputeRetentionProgress(current: current)) ??
        true)) {
      throw const FsrsOptimalRetentionInterrupted();
    }
    // Yield between samples so progress can render and callers can cancel.
    await Future<void>.delayed(Duration.zero);
    var sum = 0.0;
    for (var index = 0; index < sampleSize; index++) {
      await Future<void>.delayed(Duration.zero);
      if (shouldAbort?.call() ?? false) {
        throw const FsrsOptimalRetentionInterrupted();
      }
      late final FsrsSimulationResult result;
      try {
        result = await simulateFsrsReviewAsyncFromSnapshot(
          config: config,
          parameters: inputParameters,
          desiredRetention: retention,
          seed: BigInt.from(index + 42),
          existingCardsSnapshot: inputCards,
          shouldAbort: shouldAbort,
          includeCards: false,
        );
      } on FsrsSimulationInterrupted {
        throw const FsrsOptimalRetentionInterrupted();
      }
      await Future<void>.delayed(Duration.zero);
      final totalMemorized = result.memorizedCountPerDay.last;
      var totalCost = 0.0;
      for (final cost in result.costPerDay) {
        totalCost = _f(totalCost + cost);
      }
      if (shouldAbort?.call() ?? false) {
        throw const FsrsOptimalRetentionInterrupted();
      }
      final objective = totalCost / totalMemorized;
      if (!objective.isFinite) throw const FsrsOptimalRetentionNotFound();
      sum = _f(sum + _f(objective));
      if (!sum.isFinite) throw const FsrsOptimalRetentionNotFound();
    }
    return _f(sum / _f(sampleSize.toDouble()));
  }

  var x = minRetention;
  var w = x;
  var v = x;
  var fx = await sample(x);
  var fw = fx;
  var fv = fx;
  var a = minRetention;
  var b = maxRetention;
  var deltaX = 0.0;
  var iteration = 0;
  var rat = 0.0;
  var u = 0.0;

  while (iteration < maxIterations) {
    final tol1 = _fma(tolerance, x.abs(), minTolerance);
    final tol2 = _f(2.0 * tol1);
    final midpoint = _f(0.5 * _f(a + b));
    if (_f(x - midpoint).abs() < _fma(0.5, -_f(b - a), tol2)) break;
    if (deltaX.abs() <= tol1) {
      deltaX = _f((x >= midpoint ? a : b) - x);
      rat = _f(golden * deltaX);
    } else {
      final tmp1 = _f(_f(x - w) * _f(fx - fv));
      var tmp2 = _f(_f(x - v) * _f(fx - fw));
      var p = _fma(_f(x - v), tmp2, -_f(_f(x - w) * tmp1));
      tmp2 = _f(2.0 * _f(tmp2 - tmp1));
      if (tmp2 > 0) p = -p;
      tmp2 = tmp2.abs();
      final deltaXTmp = deltaX;
      deltaX = rat;
      if (p > _f(tmp2 * _f(a - x)) &&
          p < _f(tmp2 * _f(b - x)) &&
          p.abs() < _f(_f(0.5 * tmp2) * deltaXTmp).abs()) {
        rat = _f(p / tmp2);
        u = _f(x + rat);
        if (_f(u - a) < tol2 || _f(b - u) < tol2) {
          rat = _xmidSign(midpoint, x, tol1);
        }
      } else {
        deltaX = _f((x >= midpoint ? a : b) - x);
        rat = _f(golden * deltaX);
      }
    }
    u = _f(x + (rat.abs() < tol1 ? _f(tol1 * (rat >= 0 ? 1.0 : -1.0)) : rat));
    final fu = await sample(u);
    if (fu > fx) {
      if (u < x) {
        a = u;
      } else {
        b = u;
      }
      if (fu <= fw || w == x) {
        v = w;
        w = u;
        fv = fw;
        fw = fu;
      } else if (fu <= fv || v == x || v == w) {
        v = u;
        fv = fu;
      }
    } else {
      if (u >= x) {
        a = x;
      } else {
        b = x;
      }
      v = w;
      w = x;
      x = u;
      fv = fw;
      fw = fx;
      fx = fu;
    }
    iteration++;
  }
  if (iteration < maxIterations && x >= minRetention && x <= maxRetention) {
    return x;
  }
  throw const FsrsOptimalRetentionNotFound();
}

double _xmidSign(double midpoint, double x, double tolerance) =>
    _f(midpoint - x) >= 0 ? tolerance : -tolerance;

/// Returns FSRS's source-selected number of seeded simulations per sample.
int fsrsOptimalRetentionSampleSize(int learnSpan) {
  if (learnSpan <= 30) return 180;
  if (learnSpan < 365) {
    final span = _f(learnSpan.toDouble());
    final factor = _fma(
      _f(span * span),
      8.20e-7,
      _f(_f(span * 2.41e-3) + 1.30e-2),
    );
    return _f(16.0 / factor).round();
  }
  return 16;
}

double _f(double value) => (Float32List(1)..[0] = value)[0];

// Correctly rounds a Float32 fused multiply-add using its exact dyadic form.
double _fma(double a, double b, double c) {
  final left = _dyadic(_f(a));
  final right = _dyadic(_f(b));
  final addend = _dyadic(_f(c));
  if (left == null || right == null || addend == null) {
    return _f(_f(a) * _f(b) + _f(c));
  }
  final productExponent = left.exponent + right.exponent;
  final commonExponent = math.min(productExponent, addend.exponent);
  final exact = (left.significand * right.significand <<
          (productExponent - commonExponent)) +
      (addend.significand << (addend.exponent - commonExponent));
  return _roundDyadicToFloat32(exact, commonExponent);
}

final class _Dyadic {
  const _Dyadic(this.significand, this.exponent);
  final BigInt significand;
  final int exponent;
}

_Dyadic? _dyadic(double value) {
  if (!value.isFinite) return null;
  final bytes = ByteData(4)..setFloat32(0, value, Endian.host);
  final bits = bytes.getUint32(0, Endian.host);
  final sign = bits >> 31 == 0 ? BigInt.one : -BigInt.one;
  final exponent = (bits >> 23) & 0xff;
  final fraction = bits & 0x7fffff;
  if (exponent == 0) return _Dyadic(sign * BigInt.from(fraction), -149);
  return _Dyadic(sign * BigInt.from((1 << 23) | fraction), exponent - 150);
}

double _roundDyadicToFloat32(BigInt significand, int exponent) {
  if (significand == BigInt.zero) return 0;
  final negative = significand.isNegative;
  final magnitude = significand.abs();
  var topExponent = magnitude.bitLength - 1 + exponent;
  if (topExponent > 127) {
    return negative ? double.negativeInfinity : double.infinity;
  }
  if (topExponent >= -126) {
    final shift = magnitude.bitLength - 24;
    var rounded =
        shift > 0 ? _roundShiftToEven(magnitude, shift) : magnitude << -shift;
    if (rounded.bitLength > 24) {
      rounded >>= 1;
      topExponent++;
      if (topExponent > 127) {
        return negative ? double.negativeInfinity : double.infinity;
      }
    }
    final value = rounded.toDouble() * math.pow(2, topExponent - 23);
    return _f(negative ? -value : value);
  }
  final shift = -(exponent + 149);
  final rounded =
      shift > 0 ? _roundShiftToEven(magnitude, shift) : magnitude << -shift;
  final value = rounded.toDouble() * math.pow(2, -149);
  return _f(negative ? -value : value);
}

BigInt _roundShiftToEven(BigInt value, int shift) {
  final roundedDown = value >> shift;
  final remainder = value - (roundedDown << shift);
  final halfway = BigInt.one << (shift - 1);
  return remainder > halfway || (remainder == halfway && roundedDown.isOdd)
      ? roundedDown + BigInt.one
      : roundedDown;
}
