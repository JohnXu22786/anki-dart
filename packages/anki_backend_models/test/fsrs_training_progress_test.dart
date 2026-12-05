// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

FsrsTrainingSplitProgress _split({
  required int epoch,
  required int epochTotal,
  required int itemsProcessed,
  required int itemsTotal,
}) =>
    FsrsTrainingSplitProgress(
      epoch: epoch,
      epochTotal: epochTotal,
      itemsProcessed: itemsProcessed,
      itemsTotal: itemsTotal,
    );

void main() {
  group('FSRS training progress projection', () {
    test('preserves review and preset metadata across split updates and finish',
        () {
      final progress = FsrsTrainingProgress(
        splits: [
          _split(epoch: 1, epochTotal: 3, itemsProcessed: 2, itemsTotal: 10),
        ],
        finished: false,
        reviews: 37,
        currentPreset: 2,
        totalPresets: 4,
      );

      final updated = updateFsrsTrainingProgressSplit(
        progress: progress,
        splitIndex: 0,
        epoch: 2,
        epochTotal: 3,
        itemsProcessed: 4,
        itemsTotal: 10,
      );
      final finished = finishFsrsTrainingProgress(updated);

      expect(progress.reviews, 37);
      expect(updated.reviews, 37);
      expect(updated.currentPreset, 2);
      expect(updated.totalPresets, 4);
      expect(finished.finished, isTrue);
      expect(finished.reviews, 37);
      expect(finished.currentPreset, 2);
      expect(finished.totalPresets, 4);
    });

    test('calculates current progress at epoch zero, one, and later epochs',
        () {
      expect(
        _split(epoch: 0, epochTotal: 5, itemsProcessed: 3, itemsTotal: 10)
            .current,
        3,
      );
      expect(
        _split(epoch: 1, epochTotal: 5, itemsProcessed: 3, itemsTotal: 10)
            .current,
        3,
      );
      expect(
        _split(epoch: 4, epochTotal: 5, itemsProcessed: 3, itemsTotal: 10)
            .current,
        33,
      );
    });

    test('calculates total from epoch and item totals, including zero totals',
        () {
      expect(
        _split(epoch: 2, epochTotal: 5, itemsProcessed: 3, itemsTotal: 10)
            .total,
        50,
      );
      expect(
        _split(epoch: 2, epochTotal: 5, itemsProcessed: 0, itemsTotal: 0).total,
        0,
      );
    });

    test('aggregates multiple splits and retains their input order', () {
      final splits = [
        _split(epoch: 2, epochTotal: 5, itemsProcessed: 3, itemsTotal: 10),
        _split(epoch: 1, epochTotal: 4, itemsProcessed: 2, itemsTotal: 7),
      ];

      final progress = FsrsTrainingProgress(splits: splits, finished: false);

      expect(progress.splits, orderedEquals(splits));
      expect(progress.current, 15);
      expect(progress.total, 78);
    });

    test('empty split lists have zero current progress and total', () {
      final progress = FsrsTrainingProgress(splits: [], finished: false);

      expect(progress.current, 0);
      expect(progress.total, 0);
    });

    test('passes through the explicit finished flag', () {
      expect(FsrsTrainingProgress(splits: [], finished: true).finished, isTrue);
      expect(
          FsrsTrainingProgress(splits: [], finished: false).finished, isFalse);
    });

    test('copies caller splits and exposes immutable split values', () {
      final splits = [
        _split(epoch: 1, epochTotal: 2, itemsProcessed: 1, itemsTotal: 4),
      ];
      final progress = FsrsTrainingProgress(splits: splits, finished: false);
      splits.clear();

      expect(progress.splits, hasLength(1));
      expect(() => progress.splits.clear(), throwsUnsupportedError);
      expect(progress.splits.single.epoch, 1);
    });

    test('rejects negative and non-integer counts with ArgumentError', () {
      expect(
        () => FsrsTrainingSplitProgress(
          epoch: -1,
          epochTotal: 1,
          itemsProcessed: 0,
          itemsTotal: 1,
        ),
        throwsArgumentError,
      );
      expect(
        () => FsrsTrainingSplitProgress(
          epoch: 0,
          epochTotal: 1,
          itemsProcessed: 0,
          itemsTotal: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => FsrsTrainingSplitProgress(
          epoch: 0,
          epochTotal: 1,
          itemsProcessed: 0.5,
          itemsTotal: 1,
        ),
        throwsArgumentError,
      );
    });
  });
  group('FSRS training progress split updates', () {
    FsrsTrainingProgress progressFor(List<FsrsTrainingSplitProgress> splits,
            {bool finished = false}) =>
        FsrsTrainingProgress(splits: splits, finished: finished);

    FsrsTrainingProgress update(
      FsrsTrainingProgress progress,
      int splitIndex, {
      required int epoch,
      required int epochTotal,
      required int itemsProcessed,
      required int itemsTotal,
    }) =>
        updateFsrsTrainingProgressSplit(
          progress: progress,
          splitIndex: splitIndex,
          epoch: epoch,
          epochTotal: epochTotal,
          itemsProcessed: itemsProcessed,
          itemsTotal: itemsTotal,
        );

    test('replaces the first, middle, and last split without changing others',
        () {
      final originalSplits = [
        _split(epoch: 1, epochTotal: 2, itemsProcessed: 1, itemsTotal: 5),
        _split(epoch: 2, epochTotal: 3, itemsProcessed: 2, itemsTotal: 7),
        _split(epoch: 3, epochTotal: 4, itemsProcessed: 3, itemsTotal: 11),
      ];
      final original = progressFor(originalSplits, finished: true);

      for (final index in [0, 1, 2]) {
        final updated = update(
          original,
          index,
          epoch: 4,
          epochTotal: 6,
          itemsProcessed: 8,
          itemsTotal: 13,
        );

        expect(updated, isNot(same(original)));
        expect(updated.splits, hasLength(3));
        expect(updated.finished, isTrue);
        expect(updated.splits[index].epoch, 4);
        expect(updated.splits[index].epochTotal, 6);
        expect(updated.splits[index].itemsProcessed, 8);
        expect(updated.splits[index].itemsTotal, 13);
        for (var other = 0; other < 3; other++) {
          if (other != index) {
            expect(updated.splits[other], same(original.splits[other]));
          }
        }
        expect(original.splits, orderedEquals(originalSplits));
      }
    });

    test('copies the source list and exposes an immutable updated snapshot',
        () {
      final sourceSplits = [
        _split(epoch: 1, epochTotal: 2, itemsProcessed: 1, itemsTotal: 4),
        _split(epoch: 2, epochTotal: 3, itemsProcessed: 2, itemsTotal: 5),
      ];
      final original = progressFor(sourceSplits);
      final updated = update(
        original,
        1,
        epoch: 3,
        epochTotal: 4,
        itemsProcessed: 3,
        itemsTotal: 6,
      );
      final updatedSnapshot =
          List<FsrsTrainingSplitProgress>.of(updated.splits);

      sourceSplits.clear();
      expect(original.splits, hasLength(2));
      expect(updated.splits, orderedEquals(updatedSnapshot));
      expect(() => updated.splits.clear(), throwsUnsupportedError);
      expect(
          () => updated.splits[0] = original.splits[0], throwsUnsupportedError);
    });

    test('recalculates aggregate current and total from updated values', () {
      final original = progressFor([
        _split(epoch: 2, epochTotal: 5, itemsProcessed: 3, itemsTotal: 10),
        _split(epoch: 1, epochTotal: 4, itemsProcessed: 2, itemsTotal: 7),
      ]);
      final updated = update(
        original,
        0,
        epoch: 4,
        epochTotal: 6,
        itemsProcessed: 8,
        itemsTotal: 13,
      );

      expect(updated.current, 49);
      expect(updated.total, 106);
    });

    test('rejects negative counts through split value validation', () {
      final original = progressFor([
        _split(epoch: 1, epochTotal: 2, itemsProcessed: 1, itemsTotal: 4),
      ]);

      expect(
        () => update(original, 0,
            epoch: -1, epochTotal: 2, itemsProcessed: 1, itemsTotal: 4),
        throwsArgumentError,
      );
      expect(
        () => update(original, 0,
            epoch: 1, epochTotal: 2, itemsProcessed: 1, itemsTotal: -4),
        throwsArgumentError,
      );
      expect(original.splits.single.epoch, 1);
    });

    test('reports negative and high split indexes as range errors', () {
      final original = progressFor([
        _split(epoch: 1, epochTotal: 2, itemsProcessed: 1, itemsTotal: 4),
      ]);

      expect(
        () => update(original, -1,
            epoch: 2, epochTotal: 3, itemsProcessed: 2, itemsTotal: 5),
        throwsRangeError,
      );
      expect(
        () => update(original, 1,
            epoch: 2, epochTotal: 3, itemsProcessed: 2, itemsTotal: 5),
        throwsRangeError,
      );
      expect(original.splits.single.epoch, 1);
    });
  });
  group('FSRS training progress completion', () {
    test('finishes a nonempty snapshot without changing progress values', () {
      final splits = [
        _split(epoch: 2, epochTotal: 5, itemsProcessed: 3, itemsTotal: 10),
        _split(epoch: 1, epochTotal: 4, itemsProcessed: 2, itemsTotal: 7),
      ];
      final original = FsrsTrainingProgress(splits: splits, finished: false);

      final completed = finishFsrsTrainingProgress(original);

      expect(completed, isNot(same(original)));
      expect(completed.finished, isTrue);
      expect(original.finished, isFalse);
      expect(completed.splits, orderedEquals(splits));
      expect(completed.splits[0], same(original.splits[0]));
      expect(completed.splits[1], same(original.splits[1]));
      expect(completed.current, original.current);
      expect(completed.total, original.total);
    });

    test('finishes an empty snapshot with zero current and total', () {
      final original = FsrsTrainingProgress(splits: [], finished: false);

      final completed = finishFsrsTrainingProgress(original);

      expect(completed.finished, isTrue);
      expect(completed.splits, isEmpty);
      expect(completed.current, 0);
      expect(completed.total, 0);
      expect(original.finished, isFalse);
    });

    test('finishing an already-finished snapshot remains idempotent', () {
      final original = FsrsTrainingProgress(
        splits: [
          _split(epoch: 3, epochTotal: 4, itemsProcessed: 2, itemsTotal: 6)
        ],
        finished: true,
      );

      final completed = finishFsrsTrainingProgress(original);
      final completedAgain = finishFsrsTrainingProgress(completed);

      expect(completed.finished, isTrue);
      expect(completedAgain.finished, isTrue);
      expect(completed, isNot(same(original)));
      expect(completedAgain, isNot(same(completed)));
      expect(completedAgain.splits, orderedEquals(original.splits));
      expect(completedAgain.current, original.current);
      expect(completedAgain.total, original.total);
    });
  });
  group('FSRS training collector transition', () {
    FsrsTrainingProgress sourceProgress() => FsrsTrainingProgress(
          splits: [
            _split(epoch: 1, epochTotal: 2, itemsProcessed: 1, itemsTotal: 4),
            _split(epoch: 2, epochTotal: 3, itemsProcessed: 2, itemsTotal: 5),
          ],
          finished: true,
        );

    FsrsTrainingProgressCollectorTransition transition(
      FsrsTrainingProgress progress, {
      required bool abortRequested,
    }) =>
        transitionFsrsTrainingProgressCollector(
          progress: progress,
          splitIndex: 1,
          epoch: 3,
          epochTotal: 4,
          itemsProcessed: 3,
          itemsTotal: 6,
          abortRequested: abortRequested,
        );

    test('without abort, replaces only the selected split', () {
      final original = sourceProgress();

      final result = transition(original, abortRequested: false);

      expect(result.shouldInterrupt, isFalse);
      expect(result.progress.finished, isTrue);
      expect(result.progress.splits, hasLength(2));
      expect(result.progress.splits[0], same(original.splits[0]));
      expect(result.progress.splits[1].epoch, 3);
      expect(result.progress.splits[1].epochTotal, 4);
      expect(result.progress.splits[1].itemsProcessed, 3);
      expect(result.progress.splits[1].itemsTotal, 6);
      expect(original.splits[1].epoch, 2);
    });

    test('with abort, returns the updated snapshot before interruption', () {
      final original = sourceProgress();

      final result = transition(original, abortRequested: true);

      expect(result.shouldInterrupt, isTrue);
      expect(result.progress.splits[1].epoch, 3);
      expect(result.progress.splits[1].epochTotal, 4);
      expect(result.progress.splits[1].itemsProcessed, 3);
      expect(result.progress.splits[1].itemsTotal, 6);
      expect(result.progress.finished, isTrue);
    });

    test('returns immutable snapshots without changing caller-owned state', () {
      final original = sourceProgress();

      final result = transition(original, abortRequested: false);

      expect(result.progress, isNot(same(original)));
      expect(() => result.progress.splits.clear(), throwsUnsupportedError);
      expect(
        () => result.progress.splits[0] = original.splits[1],
        throwsUnsupportedError,
      );
      expect(original.splits[1].epoch, 2);
      expect(original.splits[1].itemsTotal, 5);
      expect(original.finished, isTrue);
    });

    test('propagates existing split index and count validation errors', () {
      final original = sourceProgress();
      expect(
        () => transitionFsrsTrainingProgressCollector(
          progress: original,
          splitIndex: -1,
          epoch: 3,
          epochTotal: 4,
          itemsProcessed: 3,
          itemsTotal: 6,
          abortRequested: true,
        ),
        throwsRangeError,
      );
      expect(
        () => transitionFsrsTrainingProgressCollector(
          progress: original,
          splitIndex: 1,
          epoch: -1,
          epochTotal: 4,
          itemsProcessed: 3,
          itemsTotal: 6,
          abortRequested: true,
        ),
        throwsArgumentError,
      );
      expect(original.splits[1].epoch, 2);
    });
  });
}
