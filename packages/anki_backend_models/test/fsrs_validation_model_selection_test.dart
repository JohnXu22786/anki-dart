// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

void main() {
  final initial = initializeFsrsTrainingModelParameters(
    freezeShortTermStability: false,
  );
  final currentParameters = List<double>.of(initial)..[0] += 0.25;
  final candidateParameters = List<double>.of(initial)..[0] += 0.1;
  final stddevs = List<double>.filled(21, 1);

  FsrsTrainingBatch batch({
    required double deltaT,
    required int label,
    required double weight,
  }) =>
      FsrsTrainingBatch(
        timeHistories: [
          [0],
        ],
        ratingHistories: [
          [3],
        ],
        deltaTs: [deltaT],
        labels: [label],
        weights: [weight],
      );

  final batches = [
    batch(deltaT: 2, label: 1, weight: 1),
    batch(deltaT: 7, label: 0, weight: 0.5),
    batch(deltaT: 4, label: 1, weight: 1),
  ];

  test('selects a lower-loss candidate and retains equal, higher, or NaN', () {
    final loss = calculateFsrsValidationLoss(
      batches,
      candidateParameters,
      initial,
      stddevs,
      totalSize: 100,
      gamma: 2,
    );
    final lower = composeFsrsValidationModelSelection(
      batches: batches,
      candidateParameters: candidateParameters,
      initialParameters: initial,
      parameterStddevs: stddevs,
      currentBest: FsrsBestModelSnapshot(
        validationLoss: loss + 1,
        parameters: currentParameters,
      ),
      totalSize: 100,
      gamma: 2,
    );
    expect(lower.validationLoss, loss);
    expect(lower.candidateSelected, isTrue);
    expect(lower.bestModel.parameters, candidateParameters);

    for (final currentLoss in [loss, loss - 1]) {
      final retained = composeFsrsValidationModelSelection(
        batches: batches,
        candidateParameters: candidateParameters,
        initialParameters: initial,
        parameterStddevs: stddevs,
        currentBest: FsrsBestModelSnapshot(
          validationLoss: currentLoss,
          parameters: currentParameters,
        ),
        totalSize: 100,
        gamma: 2,
      );
      expect(retained.validationLoss, loss);
      expect(retained.bestModel.validationLoss, currentLoss);
      expect(retained.candidateSelected, isFalse);
      expect(retained.bestModel.parameters, currentParameters);
    }

    final empty = composeFsrsValidationModelSelection(
      batches: const [],
      candidateParameters: candidateParameters,
      initialParameters: initial,
      parameterStddevs: stddevs,
      currentBest: FsrsBestModelSnapshot(
        validationLoss: 1,
        parameters: currentParameters,
      ),
      totalSize: 100,
      gamma: 2,
    );
    expect(empty.validationLoss.isNaN, isTrue);
    expect(empty.candidateSelected, isFalse);
    expect(empty.bestModel.parameters, currentParameters);
  });

  test('matches sequential validation loss and best-model selection', () {
    final expectedLoss = calculateFsrsValidationLoss(
      batches,
      candidateParameters,
      initial,
      stddevs,
      totalSize: 100,
      gamma: 2,
    );
    final currentBest = FsrsBestModelSnapshot(
      validationLoss: expectedLoss + 1,
      parameters: currentParameters,
    );
    final expectedBest = selectFsrsBestModel(
      currentBest: currentBest,
      candidate: FsrsBestModelSnapshot(
        validationLoss: expectedLoss,
        parameters: candidateParameters,
      ),
    );

    final result = composeFsrsValidationModelSelection(
      batches: batches,
      candidateParameters: candidateParameters,
      initialParameters: initial,
      parameterStddevs: stddevs,
      currentBest: currentBest,
      totalSize: 100,
      gamma: 2,
    );

    expect(result.validationLoss, expectedLoss);
    expect(result.validationLoss, expectedBest.validationLoss);
    expect(result.bestModel.validationLoss, expectedBest.validationLoss);
    expect(result.bestModel.parameters, expectedBest.parameters);
    expect(result.candidateSelected, isTrue);
  });

  test('does not mutate inputs and returns immutable snapshots', () {
    final inputBatches = List<FsrsTrainingBatch>.of(batches);
    final parameterCopy = List<double>.of(candidateParameters);
    final initialCopy = List<double>.of(initial);
    final stddevCopy = List<double>.of(stddevs);
    final currentBest = FsrsBestModelSnapshot(
      validationLoss: 0,
      parameters: currentParameters,
    );
    final result = composeFsrsValidationModelSelection(
      batches: inputBatches,
      candidateParameters: candidateParameters,
      initialParameters: initial,
      parameterStddevs: stddevs,
      currentBest: currentBest,
      totalSize: 100,
      gamma: 2,
    );

    expect(inputBatches, batches);
    expect(candidateParameters, parameterCopy);
    expect(initial, initialCopy);
    expect(stddevs, stddevCopy);
    expect(currentBest.parameters, currentParameters);
    expect(() => result.bestModel.parameters[0] = 42, throwsUnsupportedError);
  });

  test('preserves lower-level validation errors for malformed inputs', () {
    final malformed = FsrsTrainingBatch(
      timeHistories: [],
      ratingHistories: [],
      deltaTs: [2],
      labels: [],
      weights: [1],
    );

    expect(
      () => composeFsrsValidationModelSelection(
        batches: [malformed],
        candidateParameters: candidateParameters,
        initialParameters: initial,
        parameterStddevs: stddevs,
        currentBest: FsrsBestModelSnapshot(
          validationLoss: 1,
          parameters: currentParameters,
        ),
        totalSize: 100,
        gamma: 2,
      ),
      throwsArgumentError,
    );
    expect(
      () => composeFsrsValidationModelSelection(
        batches: batches,
        candidateParameters: [1, 2],
        initialParameters: initial,
        parameterStddevs: stddevs,
        currentBest: FsrsBestModelSnapshot(
          validationLoss: 1,
          parameters: currentParameters,
        ),
        totalSize: 100,
        gamma: 2,
      ),
      throwsArgumentError,
    );
  });
}
