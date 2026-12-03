// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

FsrsOptimizerTrainingInputPreparation _input({
  List<WeightedFsrsTrainingItem>? items,
  List<double>? stabilities,
}) =>
    FsrsOptimizerTrainingInputPreparation(
      averageRecall: 0.5,
      trainingItemCount: items?.length ?? 0,
      initializationItemCount: 0,
      initialStabilities: stabilities ?? const [1, 2, 3, 4],
      initializationRatingCounts: const {},
      initializedParameters: const [1, 2, 3, 4],
      weightedTrainingItems: items ?? const [],
      weightedItemCountBeforeMaxHistoryFilter: items?.length ?? 0,
    );

FsrsTrainingItem _item(int id, int historyLength) => FsrsTrainingItem(
      reviews: [
        FsrsTrainingReview(rating: 1, deltaT: 0),
        for (var index = 1; index < historyLength - 1; index++)
          FsrsTrainingReview(rating: 2, deltaT: 1),
        FsrsTrainingReview(rating: 3, deltaT: id + 1),
      ],
    );

WeightedFsrsTrainingItem _weighted(int id, int historyLength) =>
    WeightedFsrsTrainingItem(item: _item(id, historyLength), weight: 0.5);

List<FsrsTrainingBatch> _drain(FsrsTrainingBatchIterator iterator) {
  final result = <FsrsTrainingBatch>[];
  while (true) {
    final batch = iterator.nextBatch();
    if (batch == null) return result;
    result.add(batch);
  }
}

double _f32(double value) {
  final storage = Float32List(1);
  storage[0] = value;
  return storage[0];
}

void main() {
  group('prepareFsrsOptimizerRunSetup', () {
    test('uses source defaults, exact stddevs, initial progress and best', () {
      final source = _input(stabilities: [1.23456789, 2, 3, 4]);
      final result = prepareFsrsOptimizerRunSetup(
        source,
        enableShortTerm: true,
      );

      expect(result.numEpochs, 5);
      expect(result.batchSize, 512);
      expect(result.seed, BigInt.from(2023));
      expect(result.learningRate, 0.04);
      expect(result.maxHistory, 64);
      expect(result.gamma, 1.0);
      expect(result.adamEpsilon, 1e-8);
      expect(result.parameterStddevs, [
        for (final value in [
          6.43,
          9.66,
          17.58,
          27.85,
          0.57,
          0.28,
          0.6,
          0.12,
          0.39,
          0.18,
          0.33,
          0.3,
          0.09,
          0.16,
          0.57,
          0.25,
          1.03,
          0.31,
          0.32,
          0.14,
          0.27,
        ])
          _f32(value),
      ]);
      expect(result.initialParameters, hasLength(21));
      expect(result.initialParameters.take(4), [
        _f32(1.23456789),
        2,
        3,
        4,
      ]);
      expect(result.parameters, result.initialParameters);
      expect(result.freezeInitialStability, isFalse);
      expect(result.freezeShortTermStability, isFalse);
      expect(result.adamState, isNull);
      expect(result.progress.splits, hasLength(1));
      expect(result.trainingSplitIndex, 0);
      expect(result.progress.splits.single.epoch, 0);
      expect(result.progress.splits.single.epochTotal, 5);
      expect(result.progress.splits.single.itemsProcessed, 0);
      expect(result.progress.splits.single.itemsTotal, 0);
      expect(result.progress.finished, isFalse);
      expect(result.currentBest.validationLoss, double.infinity);
      expect(result.currentBest.parameters, result.parameters);
    });

    test('maps short-term configuration to freezes and zeroed model weights',
        () {
      final enabled = prepareFsrsOptimizerRunSetup(
        _input(),
        enableShortTerm: true,
      );
      final disabled = prepareFsrsOptimizerRunSetup(
        _input(),
        enableShortTerm: false,
      );

      expect(enabled.freezeInitialStability, isFalse);
      expect(enabled.freezeShortTermStability, isFalse);
      expect(disabled.freezeInitialStability, isTrue);
      expect(disabled.freezeShortTermStability, isTrue);
      expect(disabled.parameters.sublist(17, 20), [0, 0, 0]);
      expect(enabled.parameters.sublist(17, 20), [
        _f32(0.5425),
        _f32(0.0912),
        _f32(0.0658),
      ]);
    });

    test('defaults relearning steps to one and preserves an override', () {
      expect(
        prepareFsrsOptimizerRunSetup(_input(), enableShortTerm: true)
            .numRelearningSteps,
        1,
      );
      expect(
        prepareFsrsOptimizerRunSetup(
          _input(),
          enableShortTerm: true,
          numRelearningSteps: 7,
        ).numRelearningSteps,
        7,
      );
    });

    test('stable-sorts, packs consecutive batches, and preserves item identity',
        () {
      final items = [
        _weighted(10, 3),
        _weighted(20, 2),
        _weighted(30, 3),
        _weighted(40, 2),
      ];
      final result = prepareFsrsOptimizerRunSetup(
        _input(items: items),
        enableShortTerm: true,
      );
      final batches = _drain(result.trainingLoader.iterator());

      expect(batches, hasLength(1));
      expect(batches.single.deltaTs, [21, 41, 11, 31]);
      expect(result.trainingLoader.totalItemCount, 4);
      expect(result.validationLoader.totalItemCount, 4);
    });

    test('uses 512-item boundaries and source iteration count for scheduler',
        () {
      final items = [
        for (var index = 0; index < 513; index++) _weighted(index, 2)
      ];
      final result = prepareFsrsOptimizerRunSetup(
        _input(items: items),
        enableShortTerm: true,
      );

      expect(result.totalSize, 513);
      expect(result.trainingLoader.totalItemCount, 513);
      final batchSizes = _drain(result.trainingLoader.iterator())
          .map((batch) => batch.deltaTs.length)
          .toList()
        ..sort();
      expect(batchSizes, [1, 512]);
      expect(result.scheduler.tMax, 10.0);
      expect(result.iterationCount, 10);
      expect(result.scheduler.initialLearningRate, 0.04);
      expect(result.progress.splits.single.itemsTotal, 513);
    });

    test('constructs equivalent seeded but independent loaders', () {
      final result = prepareFsrsOptimizerRunSetup(
        _input(
          items: [
            for (var index = 0; index < 2560; index++) _weighted(index, 2),
          ],
        ),
        enableShortTerm: true,
      );
      final trainA = result.trainingLoader.iterator();
      final validation = result.validationLoader.iterator();

      final trainBatch = trainA.nextBatch();
      final validationBatch = validation.nextBatch();
      expect(trainBatch?.deltaTs, validationBatch?.deltaTs);
      expect(trainA.progress.itemsProcessed, 1);
      expect(validation.progress.itemsProcessed, 1);
      trainA.nextBatch();
      expect(validation.progress.itemsProcessed, 1);
      expect(_drain(trainA).length, 3);
      expect(_drain(validation).length, 4);
      expect(result.trainingLoader.iterator().progress.itemsProcessed, 0);
      expect(
          identical(result.trainingLoader, result.validationLoader), isFalse);
    });

    test('retains valid empty optimizer input and computes its source tMax',
        () {
      final result = prepareFsrsOptimizerRunSetup(
        _input(),
        enableShortTerm: false,
      );

      expect(result.totalSize, 0);
      expect(result.trainingLoader.iterator().nextBatch(), isNull);
      expect(result.validationLoader.iterator().nextBatch(), isNull);
      expect(result.scheduler.tMax, 5.0);
      expect(result.currentBest.validationLoss, double.infinity);
      expect(result.parameters.sublist(17, 20), [0, 0, 0]);
    });

    test('rejects non-optimizer variants and propagates malformed model input',
        () {
      final defaults = FsrsDefaultTrainingInputPreparation(
        averageRecall: 0,
        trainingItemCount: 0,
        initializationItemCount: 0,
        parameters: List.filled(21, 0),
      );
      expect(
        () => prepareFsrsOptimizerRunSetup(
          defaults as dynamic,
          enableShortTerm: true,
        ),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => prepareFsrsOptimizerRunSetup(
          _input(stabilities: [1, 2, 3]),
          enableShortTerm: true,
        ),
        throwsArgumentError,
      );
      expect(
        () => prepareFsrsOptimizerRunSetup(
          _input(
            items: [
              const WeightedFsrsTrainingItem(
                item: FsrsTrainingItem(reviews: []),
                weight: 1,
              ),
            ],
          ),
          enableShortTerm: true,
        ),
        throwsArgumentError,
      );
    });

    test('snapshots values without mutating optimizer preparation', () {
      final weighted = _weighted(1, 2);
      final input = _input(items: [weighted]);
      final before = List.of(input.weightedTrainingItems);
      final result = prepareFsrsOptimizerRunSetup(input, enableShortTerm: true);

      expect(input.weightedTrainingItems, before);
      expect(identical(input.weightedTrainingItems.single, weighted), isTrue);
      expect(
          result.initialParameters, isNot(same(input.initializedParameters)));
      expect(() => result.parameters[0] = 99, throwsUnsupportedError);
    });
  });
}
