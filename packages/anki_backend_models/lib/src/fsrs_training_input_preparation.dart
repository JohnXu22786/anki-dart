// SPDX-License-Identifier: AGPL-3.0-or-later
import 'fsrs_stability_initialization.dart';
import 'fsrs_training_items.dart';
import 'fsrs_training_model_parameters.dart';
import 'fsrs_training_parameter_selection.dart';

/// Immutable result of preparing FSRS 5.2.0 inputs up to the training loop.
///
/// The concrete subtype identifies whether the source returns default
/// parameters, initialized parameters, or prepared items for optimization.
sealed class FsrsTrainingInputPreparation {
  const FsrsTrainingInputPreparation({
    required this.averageRecall,
    required this.trainingItemCount,
    required this.initializationItemCount,
  });

  /// Selected source branch.
  FsrsTrainingParameterSource get source;

  /// Recall average over the prepared, outlier-filtered training items.
  final double averageRecall;

  /// Number of training items after outlier filtering, before max-history
  /// filtering.
  final int trainingItemCount;

  /// Number of initialization items retained by preparation.
  final int initializationItemCount;
}

/// The source's fewer-than-eight-items default-parameter early return.
final class FsrsDefaultTrainingInputPreparation
    extends FsrsTrainingInputPreparation {
  FsrsDefaultTrainingInputPreparation({
    required super.averageRecall,
    required super.trainingItemCount,
    required super.initializationItemCount,
    required List<double> parameters,
  }) : parameters = List.unmodifiable(parameters);

  @override
  FsrsTrainingParameterSource get source =>
      FsrsTrainingParameterSource.defaults;

  /// Immutable default 21-value parameter vector.
  final List<double> parameters;
}

/// The source's initialized-parameter early return.
final class FsrsInitializedTrainingInputPreparation
    extends FsrsTrainingInputPreparation {
  FsrsInitializedTrainingInputPreparation({
    required super.averageRecall,
    required super.trainingItemCount,
    required super.initializationItemCount,
    required List<double> initialStabilities,
    required Map<int, int> initializationRatingCounts,
    required List<double> initializedParameters,
  })  : initialStabilities = List.unmodifiable(initialStabilities),
        initializationRatingCounts =
            Map.unmodifiable(initializationRatingCounts),
        initializedParameters = List.unmodifiable(initializedParameters);

  @override
  FsrsTrainingParameterSource get source =>
      FsrsTrainingParameterSource.initialized;

  /// Immutable initial stability for ratings 1 through 4.
  final List<double> initialStabilities;

  /// Immutable retained initialization count by first rating.
  final Map<int, int> initializationRatingCounts;

  /// Initial stabilities followed by FSRS default weights 4 through 20.
  final List<double> initializedParameters;
}

/// Inputs ready for the caller to construct and invoke the optimizer loop.
final class FsrsOptimizerTrainingInputPreparation
    extends FsrsTrainingInputPreparation {
  FsrsOptimizerTrainingInputPreparation({
    required super.averageRecall,
    required super.trainingItemCount,
    required super.initializationItemCount,
    required List<double> initialStabilities,
    required Map<int, int> initializationRatingCounts,
    required List<double> initializedParameters,
    required List<WeightedFsrsTrainingItem> weightedTrainingItems,
    required this.weightedItemCountBeforeMaxHistoryFilter,
  })  : initialStabilities = List.unmodifiable(initialStabilities),
        initializationRatingCounts =
            Map.unmodifiable(initializationRatingCounts),
        initializedParameters = List.unmodifiable(initializedParameters),
        weightedTrainingItems = List.unmodifiable(weightedTrainingItems);

  @override
  FsrsTrainingParameterSource get source =>
      FsrsTrainingParameterSource.optimizer;

  /// Immutable initial stability for ratings 1 through 4.
  final List<double> initialStabilities;

  /// Immutable retained initialization count by first rating.
  final Map<int, int> initializationRatingCounts;

  /// Initial stabilities followed by FSRS default weights 4 through 20.
  final List<double> initializedParameters;

  /// Recency-weighted items remaining after the 64-review history limit.
  final List<WeightedFsrsTrainingItem> weightedTrainingItems;

  /// Number of items weighted before applying the max-history filter.
  final int weightedItemCountBeforeMaxHistoryFilter;

  /// Number of items remaining after the max-history filter.
  int get retainedWeightedItemCount => weightedTrainingItems.length;
}

/// Prepares source-ordered FSRS 5.2.0 training inputs up to `train()`.
///
/// The helper prepares and outlier-filters data, calculates average recall,
/// and returns the source's default or initialized parameter early return when
/// applicable. Only the optimizer branch assigns recency weights and removes
/// histories longer than 64 reviews. It does not construct loaders or a
/// scheduler, invoke the training loop, post-process optimized parameters,
/// report progress, access a collection, or update UI. Input lists and review
/// histories are never modified; all returned collections are immutable
/// snapshots and training item identities are preserved.
FsrsTrainingInputPreparation prepareFsrsTrainingInput(
  List<FsrsTrainingItem> items,
) {
  final preparedData = prepareFsrsTrainingData(items, filterOutliers: true);
  final trainingItems = preparedData.trainingItems;
  final averageRecall = calculateAverageFsrsRecall(trainingItems);
  final defaults = initializeFsrsTrainingModelParameters(
    freezeShortTermStability: false,
  );

  if (trainingItems.length < 8) {
    return FsrsDefaultTrainingInputPreparation(
      averageRecall: averageRecall,
      trainingItemCount: trainingItems.length,
      initializationItemCount: preparedData.initializationItems.length,
      parameters: defaults,
    );
  }

  final stability = initializeFsrsStabilityParameters(
    preparedData.initializationItems,
    averageRecall: averageRecall,
  );
  final initializedParameters = initializeFsrsTrainingModelParameters(
    initialStability: stability.stabilities,
    freezeShortTermStability: false,
  );
  final selection = selectFsrsTrainingParameters(
    trainingItemCount: trainingItems.length,
    initializationItemCount: preparedData.initializationItems.length,
    defaultParameters: defaults,
    initializedParameters: initializedParameters,
  );

  if (selection.source == FsrsTrainingParameterSource.initialized) {
    return FsrsInitializedTrainingInputPreparation(
      averageRecall: averageRecall,
      trainingItemCount: trainingItems.length,
      initializationItemCount: preparedData.initializationItems.length,
      initialStabilities: stability.stabilities,
      initializationRatingCounts: stability.ratingCounts,
      initializedParameters: selection.parameters!,
    );
  }

  final weightedItems = weightFsrsTrainingItemsByRecency(trainingItems);
  final maxHistoryItems =
      filterFsrsTrainingItemsByMaxSequenceLength(weightedItems);
  return FsrsOptimizerTrainingInputPreparation(
    averageRecall: averageRecall,
    trainingItemCount: trainingItems.length,
    initializationItemCount: preparedData.initializationItems.length,
    initialStabilities: stability.stabilities,
    initializationRatingCounts: stability.ratingCounts,
    initializedParameters: initializedParameters,
    weightedTrainingItems: maxHistoryItems,
    weightedItemCountBeforeMaxHistoryFilter: weightedItems.length,
  );
}
