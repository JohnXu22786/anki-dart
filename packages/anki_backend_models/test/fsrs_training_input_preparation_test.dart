// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

FsrsTrainingItem _item(
  int firstRating,
  List<int> deltas, {
  int currentRating = 2,
}) =>
    FsrsTrainingItem(
      reviews: [
        for (var index = 0; index < deltas.length; index++)
          FsrsTrainingReview(
            rating: index == 0
                ? firstRating
                : index == deltas.length - 1
                    ? currentRating
                    : 2,
            deltaT: deltas[index],
          ),
      ],
    );

List<FsrsTrainingItem> _multiReviewItems(int count, {int reviews = 3}) => [
      for (var index = 0; index < count; index++)
        _item(
            (index % 4) + 1,
            [
              0,
              ...List.filled(reviews - 2, 1),
              2,
            ],
            currentRating: index.isEven ? 1 : 3),
    ];

void main() {
  group('prepareFsrsTrainingInput', () {
    test('returns defaults below eight without initializing stability', () {
      final items = _multiReviewItems(7);

      final result = prepareFsrsTrainingInput(items);

      expect(result, isA<FsrsDefaultTrainingInputPreparation>());
      expect(result.source, FsrsTrainingParameterSource.defaults);
      expect(result.trainingItemCount, 7);
      expect(result.initializationItemCount, 0);
      expect(result.averageRecall, closeTo(3 / 7, 1e-7));
      final defaults = result as FsrsDefaultTrainingInputPreparation;
      expect(defaults.parameters, hasLength(21));
      expect(defaults.parameters[0], closeTo(0.212, 0.0001));
    });

    test('returns initialized parameters when all prepared counts match', () {
      final items = [
        for (var index = 0; index < 20; index++)
          _item(1, [0, 5], currentRating: index.isEven ? 1 : 3),
      ];

      final result = prepareFsrsTrainingInput(items);

      expect(result, isA<FsrsInitializedTrainingInputPreparation>());
      expect(result.source, FsrsTrainingParameterSource.initialized);
      expect(result.trainingItemCount, 20);
      expect(result.initializationItemCount, 20);
      final initialized = result as FsrsInitializedTrainingInputPreparation;
      expect(initialized.initialStabilities, hasLength(4));
      expect(initialized.initializationRatingCounts, {1: 20});
      expect(initialized.initializedParameters, hasLength(21));
      expect(initialized.initializedParameters.take(4),
          initialized.initialStabilities);
    });

    test('returns initialized parameters for unequal counts below 64', () {
      final initialization = [
        for (var index = 0; index < 20; index++) _item(2, [0, 3]),
      ];
      final items = [...initialization, ..._multiReviewItems(8)];

      final result = prepareFsrsTrainingInput(items);

      expect(result, isA<FsrsInitializedTrainingInputPreparation>());
      expect(result.trainingItemCount, 28);
      expect(result.initializationItemCount, 20);
      final initialized = result as FsrsInitializedTrainingInputPreparation;
      expect(initialized.initializationRatingCounts, {2: 20});
      expect(initialized.initializedParameters, hasLength(21));
    });

    test('uses the 64-item threshold before max-history filtering', () {
      final initialization = [
        for (var index = 0; index < 20; index++) _item(2, [0, 3]),
      ];
      final at63 = [...initialization, ..._multiReviewItems(43)];
      final at64 = [...initialization, ..._multiReviewItems(44)];

      final initialized = prepareFsrsTrainingInput(at63);
      final optimizer = prepareFsrsTrainingInput(at64);

      expect(initialized, isA<FsrsInitializedTrainingInputPreparation>());
      expect(initialized.trainingItemCount, 63);
      expect(optimizer, isA<FsrsOptimizerTrainingInputPreparation>());
      final optimizerResult =
          optimizer as FsrsOptimizerTrainingInputPreparation;
      expect(optimizerResult.trainingItemCount, 64);
      expect(optimizerResult.weightedItemCountBeforeMaxHistoryFilter, 64);
      expect(optimizerResult.weightedTrainingItems, hasLength(64));
      expect(optimizerResult.retainedWeightedItemCount, 64);
    });

    test('propagates initialization rating counts to optimizer input', () {
      final initialization = [
        for (var index = 0; index < 20; index++) _item(1, [0, 3]),
        for (var index = 0; index < 20; index++) _item(4, [0, 5]),
      ];
      final items = [...initialization, ..._multiReviewItems(64)];

      final result = prepareFsrsTrainingInput(items);

      expect(result, isA<FsrsOptimizerTrainingInputPreparation>());
      final optimizer = result as FsrsOptimizerTrainingInputPreparation;
      expect(optimizer.initializationItemCount, 40);
      expect(optimizer.initializationRatingCounts, {1: 20, 4: 20});
      expect(optimizer.initialStabilities, hasLength(4));
      expect(optimizer.initializedParameters, hasLength(21));
    });

    test('computes average recall over outlier-filtered training items', () {
      final retained = [
        for (var index = 0; index < 20; index++)
          _item(1, [0, 1], currentRating: 2),
      ];
      final removed = [
        for (var index = 0; index < 20; index++)
          _item(1, [0, 101], currentRating: 1),
      ];
      final nonInitialization = [
        for (var index = 0; index < 8; index++)
          _item(1, [0, 5, 2], currentRating: 1),
      ];

      final result = prepareFsrsTrainingInput([
        ...retained,
        ...removed,
        ...nonInitialization,
      ]);

      expect(result.trainingItemCount, 28);
      expect(result.initializationItemCount, 20);
      expect(result.averageRecall, closeTo(20 / 28, 1e-7));
    });

    test('weights in source order before filtering histories over 64', () {
      final initialization = [
        for (var index = 0; index < 20; index++) _item(2, [0, 3]),
      ];
      final ordinary = _multiReviewItems(44);
      final tooLong = _item(3, [0, ...List.filled(64, 1), 2]);
      final items = [...initialization, ...ordinary, tooLong];

      final result = prepareFsrsTrainingInput(items);

      expect(result, isA<FsrsOptimizerTrainingInputPreparation>());
      final optimizer = result as FsrsOptimizerTrainingInputPreparation;
      expect(optimizer.weightedItemCountBeforeMaxHistoryFilter, 65);
      expect(optimizer.retainedWeightedItemCount, 64);
      expect(optimizer.weightedTrainingItems.map((item) => item.item), [
        ...initialization,
        ...ordinary,
      ]);
      expect(optimizer.weightedTrainingItems.first.weight, 0.25);
      expect(
          optimizer.weightedTrainingItems.last.weight, closeTo(0.965, 0.001));
      expect(optimizer.weightedTrainingItems.last.item, same(ordinary.last));
    });

    test('propagates insufficient initialization errors after eight items', () {
      expect(
        () => prepareFsrsTrainingInput(_multiReviewItems(8)),
        throwsStateError,
      );
    });

    test('rejects malformed input without mutating caller-owned histories', () {
      final malformed = [const FsrsTrainingItem(reviews: [])];
      expect(() => prepareFsrsTrainingInput(malformed), throwsArgumentError);

      final mutableReviews = <FsrsTrainingReview>[
        const FsrsTrainingReview(rating: 2, deltaT: 0),
        const FsrsTrainingReview(rating: 2, deltaT: 2),
      ];
      final valid = FsrsTrainingItem(reviews: mutableReviews);
      final input = <FsrsTrainingItem>[
        valid,
        for (var index = 1; index < 20; index++) _item(2, [0, 2]),
      ];
      final before = List<FsrsTrainingReview>.of(mutableReviews);

      final result = prepareFsrsTrainingInput(input);

      expect(input.first, same(valid));
      expect(input, hasLength(20));
      expect(mutableReviews, before);
      expect(result, isA<FsrsInitializedTrainingInputPreparation>());
      expect(() => input.add(valid), returnsNormally);
      final initialized = result as FsrsInitializedTrainingInputPreparation;
      expect(() => initialized.initializedParameters.add(1),
          throwsUnsupportedError);
      expect(
          () => initialized.initialStabilities.add(1), throwsUnsupportedError);
      expect(() => initialized.initializationRatingCounts[1] = 10,
          throwsUnsupportedError);
    });
  });
}
