// SPDX-License-Identifier: AGPL-3.0-or-later

/// Progress for one split in FSRS 5.2.0 training.
///
/// This is a value projection of Core's `ProgressState` arithmetic. Native
/// Core `usize` counts have target-width overflow behavior outside the
/// realistic training-count domain; this Dart projection uses Dart integer
/// arithmetic.
class FsrsTrainingSplitProgress {
  FsrsTrainingSplitProgress({
    required Object? epoch,
    required Object? epochTotal,
    required Object? itemsProcessed,
    required Object? itemsTotal,
  })  : epoch = _nonnegativeCount(epoch, 'epoch'),
        epochTotal = _nonnegativeCount(epochTotal, 'epochTotal'),
        itemsProcessed = _nonnegativeCount(itemsProcessed, 'itemsProcessed'),
        itemsTotal = _nonnegativeCount(itemsTotal, 'itemsTotal');

  final int epoch;
  final int epochTotal;
  final int itemsProcessed;
  final int itemsTotal;

  /// Completed work across prior epochs plus work processed in this epoch.
  int get current => (epoch > 1 ? epoch - 1 : 0) * itemsTotal + itemsProcessed;

  /// Total item work across all epochs.
  int get total => epochTotal * itemsTotal;
}

/// Immutable aggregate progress across FSRS training splits.
class FsrsTrainingProgress {
  FsrsTrainingProgress({
    required Iterable<FsrsTrainingSplitProgress> splits,
    required this.finished,
    this.reviews = 0,
    this.currentPreset,
    this.totalPresets,
  }) : splits = List.unmodifiable(splits);

  /// Per-split progress in the order supplied by the caller.
  final List<FsrsTrainingSplitProgress> splits;

  /// Whether the caller's training process has finished.
  final bool finished;

  /// Number of eligible review revlogs represented by the active computation.
  /// This is distinct from FSRS training items and optimizer iterations.
  final int reviews;

  /// One-based preset position for all-preset optimization, matching Core.
  final int? currentPreset;

  /// Number of presets in an all-preset optimization, matching Core.
  final int? totalPresets;

  /// Sum of current progress across all splits.
  int get current => splits.fold(0, (sum, split) => sum + split.current);

  /// Sum of total progress across all splits.
  int get total => splits.fold(0, (sum, split) => sum + split.total);

  /// Returns a snapshot with collection-level progress metadata attached.
  FsrsTrainingProgress withMetadata({
    int? reviews,
    int? currentPreset,
    int? totalPresets,
  }) =>
      FsrsTrainingProgress(
        splits: splits,
        finished: finished,
        reviews: reviews ?? this.reviews,
        currentPreset: currentPreset ?? this.currentPreset,
        totalPresets: totalPresets ?? this.totalPresets,
      );
}

int _nonnegativeCount(Object? value, String name) {
  if (value is! int || value < 0) {
    throw ArgumentError.value(value, name, 'must be a nonnegative integer');
  }
  return value;
}

/// Returns a progress snapshot with one split's training counts replaced.
///
/// The split index is checked against [progress.splits] before validating the
/// supplied counts. All other splits and [FsrsTrainingProgress.finished] are
/// preserved.
FsrsTrainingProgress updateFsrsTrainingProgressSplit({
  required FsrsTrainingProgress progress,
  required int splitIndex,
  required int epoch,
  required int epochTotal,
  required int itemsProcessed,
  required int itemsTotal,
}) {
  if (splitIndex < 0 || splitIndex >= progress.splits.length) {
    throw RangeError.index(
      splitIndex,
      progress.splits,
      'splitIndex',
      'split index out of range',
    );
  }

  final updatedSplit = FsrsTrainingSplitProgress(
    epoch: epoch,
    epochTotal: epochTotal,
    itemsProcessed: itemsProcessed,
    itemsTotal: itemsTotal,
  );
  final updatedSplits = List<FsrsTrainingSplitProgress>.of(progress.splits);
  updatedSplits[splitIndex] = updatedSplit;

  return FsrsTrainingProgress(
    splits: updatedSplits,
    finished: progress.finished,
    reviews: progress.reviews,
    currentPreset: progress.currentPreset,
    totalPresets: progress.totalPresets,
  );
}

/// Immutable value result of projecting one FSRS training collector callback.
class FsrsTrainingProgressCollectorTransition {
  const FsrsTrainingProgressCollectorTransition({
    required this.progress,
    required this.shouldInterrupt,
  });

  /// The updated progress snapshot produced before checking interruption.
  final FsrsTrainingProgress progress;

  /// Whether the caller should request interruption after publishing progress.
  final bool shouldInterrupt;
}

/// Projects the value-level transition from one FSRS training callback.
///
/// Replaces the selected split's counts before returning the abort snapshot,
/// matching FSRS 5.2.0 `ProgressCollector::render_train()` ordering. Mutex or
/// lock ownership, shared abort publication, `TrainingInterrupter.stop()`,
/// callback delivery, and host lifecycle remain the caller's responsibility.
FsrsTrainingProgressCollectorTransition
    transitionFsrsTrainingProgressCollector({
  required FsrsTrainingProgress progress,
  required int splitIndex,
  required int epoch,
  required int epochTotal,
  required int itemsProcessed,
  required int itemsTotal,
  required bool abortRequested,
}) {
  final updatedProgress = updateFsrsTrainingProgressSplit(
    progress: progress,
    splitIndex: splitIndex,
    epoch: epoch,
    epochTotal: epochTotal,
    itemsProcessed: itemsProcessed,
    itemsTotal: itemsTotal,
  );
  return FsrsTrainingProgressCollectorTransition(
    progress: updatedProgress,
    shouldInterrupt: abortRequested,
  );
}

/// Returns a new progress snapshot with [FsrsTrainingProgress.finished] set.
///
/// Split values and their order are preserved. The supplied [progress] is not
/// modified.
FsrsTrainingProgress finishFsrsTrainingProgress(
  FsrsTrainingProgress progress,
) =>
    FsrsTrainingProgress(
      splits: progress.splits,
      finished: true,
      reviews: progress.reviews,
      currentPreset: progress.currentPreset,
      totalPresets: progress.totalPresets,
    );
