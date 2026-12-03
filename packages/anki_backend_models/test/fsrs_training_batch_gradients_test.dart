// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

void main() {
  group('calculateFsrsTrainingBatchGradients', () {
    final parameters = initializeFsrsTrainingModelParameters(
      freezeShortTermStability: false,
    );

    test('matches the pinned FSRS 5.2.0 BCE loss and gradient fixture', () {
      final batch = FsrsTrainingBatch(
        timeHistories: const [
          [0, 0, 0, 0],
          [0, 0, 0, 0],
          [0, 0, 0, 1],
          [0, 1, 1, 3],
          [1, 3, 3, 5],
          [3, 6, 6, 12],
        ],
        ratingHistories: const [
          [1, 2, 3, 4],
          [3, 4, 2, 4],
          [1, 4, 4, 3],
          [4, 3, 3, 3],
          [3, 1, 3, 3],
          [2, 3, 3, 4],
        ],
        deltaTs: const [4, 11, 12, 23],
        labels: const [1, 1, 1, 0],
        weights: const [1, 1, 1, 1],
      );

      final gradient = calculateFsrsTrainingBatchGradients(
        batch,
        parameters,
        parameters,
        List<double>.filled(21, 1),
        batchSize: 4,
        totalSize: 100,
        gamma: 0,
      );

      expect(
        calculateFsrsTrainingBatchObjective(
          predictFsrsTrainingBatchRetrievability(batch, parameters),
          batch.labels.map((label) => label.toDouble()).toList(),
          batch.weights,
          parameters,
          parameters,
          List<double>.filled(21, 1),
          batchSize: 4,
          totalSize: 100,
          gamma: 0,
        ),
        4.047897815704346,
      );
      expect(gradient, hasLength(21));
      const expected = [
        -0.095688485,
        -0.0051607806,
        -0.00080300873,
        0.007462064,
        0.03677408,
        -0.084962785,
        0.059571628,
        -2.1566951,
        0.5738574,
        -2.8749206,
        0.7123072,
        -0.028993709,
        0.0099172965,
        -0.2189217,
        -0.0017800558,
        -0.089381434,
        0.299141,
        0.0708902,
        -0.01219162,
        -0.25424173,
        0.27452517,
      ];
      for (var index = 0; index < expected.length; index++) {
        expect(gradient[index], closeTo(expected[index], 1e-5));
      }

      final branchParameters = [...parameters];
      branchParameters[0] = 0.0005;
      branchParameters[17] = 0;
      branchParameters[18] = 0;
      branchParameters[19] = 0;
      final timeRows = <List<double>>[
        [0, 0],
        [2, 0],
        [0, 0],
      ];
      final ratingRows = <List<double>>[
        [1, 4],
        [1, 0],
        [3, 0],
      ];
      final originalBranchParameters = [...branchParameters];
      final branchBatch = FsrsTrainingBatch(
        timeHistories: timeRows,
        ratingHistories: ratingRows,
        deltaTs: [4, 5],
        labels: const [1, 0],
        weights: const [1, 1],
      );
      final branchGradients = calculateFsrsTrainingBatchGradients(
        branchBatch,
        branchParameters,
        parameters,
        List<double>.filled(21, 1),
        batchSize: 2,
        totalSize: 8,
        gamma: 0,
      );

      // This batch exercises rating 1 failure, deltaT == 0 short-term,
      // a rating-3 max/clamp tie, padded rows, and initial stability clamping.
      expect(branchGradients, hasLength(21));
      expect(branchGradients.every((value) => value.isFinite), isTrue);
      expect(branchGradients[0], closeTo(0, 1e-7));
      // Burn's clamp_min mask is strict, so the tied input remains active.
      expect(branchGradients[19], isNot(0));
      expect(() => branchGradients[0] = 1, throwsUnsupportedError);
      expect(timeRows, [
        [0, 0],
        [2, 0],
        [0, 0],
      ]);
      expect(ratingRows, [
        [1, 4],
        [1, 0],
        [3, 0],
      ]);
      expect(branchParameters, originalBranchParameters);
    });

    test('adds the analytic batch-scaled L2 gradient', () {
      final batch = FsrsTrainingBatch(
        timeHistories: const [
          [1],
        ],
        ratingHistories: const [
          [3],
        ],
        deltaTs: const [1],
        labels: const [1],
        weights: const [0],
      );
      final current = [...parameters];
      current[0] = current[0] + 2;
      current[1] = current[1] + 2;
      final initial = [...parameters];
      final stddevs = List<double>.filled(21, 1);
      stddevs[0] = 2;
      stddevs[1] = 4;
      final originalCurrent = [...current];
      final originalInitial = [...initial];
      final originalStddevs = [...stddevs];

      final gradient = calculateFsrsTrainingBatchGradients(
        batch,
        current,
        initial,
        stddevs,
        batchSize: 1,
        totalSize: 2,
        gamma: 0.5,
      );

      expect(gradient[0], closeTo(0.25, 1e-7));
      expect(gradient[1], closeTo(0.0625, 1e-7));
      expect(gradient.skip(2), everyElement(0));
      expect(current, originalCurrent);
      expect(initial, originalInitial);
      expect(stddevs, originalStddevs);
      expect(
        () => calculateFsrsTrainingBatchGradients(
          batch,
          current.take(20).toList(),
          initial,
          stddevs,
          batchSize: 1,
          totalSize: 2,
          gamma: 0.5,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateFsrsTrainingBatchGradients(
          batch,
          current,
          initial.take(20).toList(),
          stddevs,
          batchSize: 1,
          totalSize: 2,
          gamma: 0.5,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateFsrsTrainingBatchGradients(
          batch,
          current,
          initial,
          stddevs,
          batchSize: 2,
          totalSize: 2,
          gamma: 0.5,
        ),
        throwsArgumentError,
      );

      final combinedBatch = FsrsTrainingBatch(
        timeHistories: const [
          [0],
          [1],
        ],
        ratingHistories: const [
          [3],
          [2],
        ],
        deltaTs: const [5],
        labels: const [1],
        weights: const [1],
      );
      final combinedCurrent = [...parameters];
      combinedCurrent[4] += 1;
      final combinedStddevs = List<double>.filled(21, 1);
      combinedStddevs[4] = 2;
      final bceGradient = calculateFsrsTrainingBatchGradients(
        combinedBatch,
        combinedCurrent,
        parameters,
        combinedStddevs,
        batchSize: 1,
        totalSize: 8,
        gamma: 0,
      );
      final combinedGradient = calculateFsrsTrainingBatchGradients(
        combinedBatch,
        combinedCurrent,
        parameters,
        combinedStddevs,
        batchSize: 1,
        totalSize: 8,
        gamma: 0.5,
      );
      final expectedCombined = Float32List.fromList(bceGradient);
      expectedCombined[4] += 0.03125;
      expect(combinedGradient, expectedCombined);
      expect(bceGradient[4], isNot(0));
    });
  });
}
