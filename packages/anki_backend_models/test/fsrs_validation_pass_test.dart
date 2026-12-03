// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

FsrsTrainingBatch _batch(List<double> deltaTs, {int label = 1}) =>
    FsrsTrainingBatch(
      timeHistories: [List<double>.filled(deltaTs.length, 0)],
      ratingHistories: [List<double>.filled(deltaTs.length, 3)],
      deltaTs: deltaTs,
      labels: List<int>.filled(deltaTs.length, label),
      weights: List<double>.filled(deltaTs.length, 1),
    );

void main() {
  final initial = initializeFsrsTrainingModelParameters(
    freezeShortTermStability: false,
  );
  final candidateParameters = List<double>.of(initial)..[0] += 0.1;
  final stddevs = List<double>.filled(21, 1);
  final batches = [
    _batch([2]),
    _batch([4, 7]),
    _batch([10]),
  ];

  double batchSum(FsrsTrainingBatch batch, {required int totalSize}) =>
      calculateFsrsValidationLoss(
        [batch],
        candidateParameters,
        initial,
        stddevs,
        totalSize: totalSize,
        gamma: 2,
      ) *
      batch.deltaTs.length;

  test('consumes one seeded permutation and preserves the next permutation',
      () {
    final seed = BigInt.from(42);
    final loader = FsrsTrainingBatchLoader(batches, seed);
    final expectedShuffle = FsrsTrainingBatchShuffle(seed);
    for (var pass = 0; pass < 2; pass++) {
      final expectedOrder = expectedShuffle
          .nextPermutation(batches.length)
          .map((index) => batches[index])
          .toList();
      final expectedLoss = expectedOrder.fold<double>(
            0,
            (sum, batch) => sum + batchSum(batch, totalSize: 20),
          ) /
          4;
      final result = runFsrsValidationPass(
        loader: loader,
        candidateParameters: candidateParameters,
        initialParameters: initial,
        parameterStddevs: stddevs,
        currentBest: FsrsBestModelSnapshot(
          validationLoss: double.infinity,
          parameters: initial,
        ),
        totalSize: 20,
        gamma: 2,
      );
      expect(result.validationLoss, expectedLoss);
      expect(result.processedBatchCount, batches.length);
      expect(result.interrupted, isFalse);
      expect(result.candidateSelected, isTrue);
    }
  });

  test('retains Float32 batch objectives and Float64 ordered accumulation', () {
    final loader = FsrsTrainingBatchLoader(batches, BigInt.from(4));
    final order = FsrsTrainingBatchShuffle(BigInt.from(4))
        .nextPermutation(batches.length)
        .map((index) => batches[index]);
    var expectedSum = 0.0;
    for (final batch in order) {
      final objectiveAsFloat32 = Float32List(1)
        ..[0] = batchSum(batch, totalSize: 20);
      expect(batchSum(batch, totalSize: 20), objectiveAsFloat32[0]);
      expectedSum += objectiveAsFloat32[0];
    }
    final result = runFsrsValidationPass(
      loader: loader,
      candidateParameters: candidateParameters,
      initialParameters: initial,
      parameterStddevs: stddevs,
      currentBest: FsrsBestModelSnapshot(
        validationLoss: double.infinity,
        parameters: initial,
      ),
      totalSize: 20,
      gamma: 2,
    );
    expect(result.validationLoss, expectedSum / 4);
  });

  test('applies strict best-model selection and preserves input snapshots', () {
    final candidateLoss = runFsrsValidationPass(
      loader: FsrsTrainingBatchLoader(batches, BigInt.from(42)),
      candidateParameters: candidateParameters,
      initialParameters: initial,
      parameterStddevs: stddevs,
      currentBest: FsrsBestModelSnapshot(
        validationLoss: double.infinity,
        parameters: initial,
      ),
      totalSize: 20,
      gamma: 2,
    );
    for (final bestLoss in [
      candidateLoss.validationLoss,
      candidateLoss.validationLoss - 1,
      double.nan,
    ]) {
      final originalBest = FsrsBestModelSnapshot(
        validationLoss: bestLoss,
        parameters: initial,
      );
      final result = runFsrsValidationPass(
        loader: FsrsTrainingBatchLoader(batches, BigInt.from(42)),
        candidateParameters: candidateParameters,
        initialParameters: initial,
        parameterStddevs: stddevs,
        currentBest: originalBest,
        totalSize: 20,
        gamma: 2,
      );
      expect(result.candidateSelected, isFalse);
      if (bestLoss.isNaN) {
        expect(result.bestModel.validationLoss.isNaN, isTrue);
      } else {
        expect(result.bestModel.validationLoss, bestLoss);
      }
      expect(result.bestModel.parameters, initial);
      expect(originalBest.parameters, initial);
      expect(() => result.bestModel.parameters[0] = 1, throwsUnsupportedError);
    }
  });

  test('pre-validation interruption skips iterator and model selection', () {
    final seed = BigInt.from(91);
    final loader = FsrsTrainingBatchLoader(batches, seed);
    final best = FsrsBestModelSnapshot(validationLoss: 1, parameters: initial);
    final result = runFsrsValidationPass(
      loader: loader,
      candidateParameters: candidateParameters,
      initialParameters: initial,
      parameterStddevs: stddevs,
      currentBest: best,
      totalSize: 20,
      gamma: 2,
      trainingInterrupted: true,
    );
    expect(result.validationLoss.isNaN, isTrue);
    expect(result.processedBatchCount, 0);
    expect(result.interrupted, isTrue);
    expect(result.candidateSelected, isFalse);
    expect(result.bestModel, same(best));

    final expectedFirstOrder = FsrsTrainingBatchShuffle(seed)
        .nextPermutation(batches.length)
        .map((index) => batches[index]);
    final expectedLoss = expectedFirstOrder.fold<double>(
          0,
          (sum, batch) => sum + batchSum(batch, totalSize: 20),
        ) /
        4;
    final next = runFsrsValidationPass(
      loader: loader,
      candidateParameters: candidateParameters,
      initialParameters: initial,
      parameterStddevs: stddevs,
      currentBest: best,
      totalSize: 20,
      gamma: 2,
    );
    expect(next.validationLoss, expectedLoss);
  });

  test('stops after each batch and divides partial loss by full set size', () {
    final seed = BigInt.from(7);
    final expectedOrder = FsrsTrainingBatchShuffle(seed)
        .nextPermutation(batches.length)
        .map((index) => batches[index])
        .toList();
    for (var stopAfter = 1; stopAfter <= batches.length; stopAfter++) {
      var callbackCount = 0;
      final best = FsrsBestModelSnapshot(
        validationLoss: 0,
        parameters: initial,
      );
      final result = runFsrsValidationPass(
        loader: FsrsTrainingBatchLoader(batches, seed),
        candidateParameters: candidateParameters,
        initialParameters: initial,
        parameterStddevs: stddevs,
        currentBest: best,
        totalSize: 20,
        gamma: 2,
        shouldAbort: () => ++callbackCount == stopAfter,
      );
      final expectedPartialLoss = expectedOrder.take(stopAfter).fold<double>(
                0,
                (sum, batch) => sum + batchSum(batch, totalSize: 20),
              ) /
          4;
      expect(result.validationLoss, expectedPartialLoss);
      expect(result.processedBatchCount, stopAfter);
      expect(callbackCount, stopAfter);
      expect(result.interrupted, isTrue);
      expect(result.candidateSelected, isFalse);
      expect(result.bestModel.validationLoss, best.validationLoss);
      expect(result.bestModel.parameters, initial);
    }
  });

  test('empty validation returns NaN and keeps the best model', () {
    final best = FsrsBestModelSnapshot(validationLoss: 1, parameters: initial);
    final result = runFsrsValidationPass(
      loader: FsrsTrainingBatchLoader([], BigInt.from(1)),
      candidateParameters: candidateParameters,
      initialParameters: initial,
      parameterStddevs: stddevs,
      currentBest: best,
      totalSize: 20,
      gamma: 2,
    );
    expect(result.validationLoss.isNaN, isTrue);
    expect(result.processedBatchCount, 0);
    expect(result.interrupted, isFalse);
    expect(result.candidateSelected, isFalse);
    expect(result.bestModel.parameters, initial);
  });

  test('malformed validation batch throws after consuming that traversal', () {
    final malformed = FsrsTrainingBatch(
      timeHistories: const [],
      ratingHistories: const [],
      deltaTs: [2],
      labels: const [],
      weights: const [1],
    );
    final valid = _batch([4]);
    final loader = FsrsTrainingBatchLoader(
      [malformed, valid],
      BigInt.from(13),
    );
    final expectedShuffle = FsrsTrainingBatchShuffle(BigInt.from(13));
    final orderedBatches = [malformed, valid];
    for (var pass = 0; pass < 2; pass++) {
      final order = expectedShuffle.nextPermutation(2);
      final malformedIndex = order.indexOf(0);
      var callbackCount = 0;
      expect(
        () => runFsrsValidationPass(
          loader: loader,
          candidateParameters: candidateParameters,
          initialParameters: initial,
          parameterStddevs: stddevs,
          currentBest: FsrsBestModelSnapshot(
            validationLoss: 1,
            parameters: initial,
          ),
          totalSize: 20,
          gamma: 2,
          shouldAbort: () {
            callbackCount++;
            return false;
          },
        ),
        throwsArgumentError,
      );
      expect(callbackCount, malformedIndex);
      expect(orderedBatches[order[malformedIndex]], same(malformed));
    }
  });
}
