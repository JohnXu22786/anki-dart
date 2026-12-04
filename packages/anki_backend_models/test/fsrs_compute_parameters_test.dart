// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:async';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

FsrsTrainingItem _item(int rating, List<int> deltas, {int currentRating = 2}) =>
    FsrsTrainingItem(
      reviews: [
        for (var index = 0; index < deltas.length; index++)
          FsrsTrainingReview(
            rating: index == 0
                ? rating
                : index == deltas.length - 1
                    ? currentRating
                    : 2,
            deltaT: deltas[index],
          ),
      ],
    );

List<FsrsTrainingItem> _optimizerItems({
  int trainingItems = 64,
  int historyLength = 3,
}) =>
    [
      for (var index = 0; index < 20; index++) _item(1, [0, 5]),
      for (var index = 0; index < trainingItems; index++)
        _item(
            (index % 4) + 1,
            [
              0,
              ...List.filled(historyLength - 2, 1),
              2,
            ],
            currentRating: index.isEven ? 1 : 3),
    ];

void main() {
  group('computeFsrsParameters', () {
    test(
      'returns finished defaults below eight without optimizer callbacks',
      () {
        var completed = 0;
        final result = computeFsrsParameters(
          [
            for (var index = 0; index < 7; index++) _item(1, [0, 2]),
          ],
          enableShortTerm: true,
          initialProgress: FsrsTrainingProgress(
            splits: [
              FsrsTrainingSplitProgress(
                epoch: 3,
                epochTotal: 5,
                itemsProcessed: 7,
                itemsTotal: 10,
              ),
            ],
            finished: false,
          ),
          onProgress: (_) => fail('default branch must not train'),
          onComplete: (progress) {
            completed++;
            expect(progress.finished, isTrue);
            expect(progress.splits.single.current, 27);
          },
        );

        expect(result, isA<FsrsDefaultParametersResult>());
        expect(result.source, FsrsTrainingParameterSource.defaults);
        expect(result.parameters, hasLength(21));
        expect(result.progress.finished, isTrue);
        expect(result.progress.splits.single.current, 27);
        expect(completed, 1);
        expect(() => result.parameters[0] = 0, throwsUnsupportedError);
      },
    );

    test('returns initialized parameters without optimizer work', () {
      var completed = 0;
      final result = computeFsrsParameters(
        [
          for (var index = 0; index < 20; index++) _item(1, [0, 5]),
        ],
        enableShortTerm: false,
        initialProgress: FsrsTrainingProgress(
          splits: [
            FsrsTrainingSplitProgress(
              epoch: 2,
              epochTotal: 5,
              itemsProcessed: 3,
              itemsTotal: 10,
            ),
          ],
          finished: false,
        ),
        onProgress: (_) => fail('initialized branch must not train'),
        onComplete: (_) => completed++,
      );

      expect(result, isA<FsrsInitializedParametersResult>());
      expect(result.source, FsrsTrainingParameterSource.initialized);
      expect(result.parameters, hasLength(21));
      expect(result.progress.finished, isTrue);
      expect(result.progress.splits.single.current, 13);
      expect(completed, 1);
    });

    test('returns initialized parameters below 64 without optimizer work', () {
      final result = computeFsrsParameters(
        _optimizerItems(trainingItems: 8),
        enableShortTerm: true,
        onProgress: (_) => fail('sub-64 branch must not train'),
      );

      expect(result, isA<FsrsInitializedParametersResult>());
      expect(result.source, FsrsTrainingParameterSource.initialized);
      expect(result.progress.finished, isTrue);
      expect(result.progress.splits, isEmpty);
    });

    test('uses best validation model and post-processes its stabilities', () {
      final progressUpdates = <FsrsTrainingProgress>[];
      final completionUpdates = <FsrsTrainingProgress>[];
      final result = computeFsrsParameters(
        _optimizerItems(),
        enableShortTerm: true,
        onProgress: progressUpdates.add,
        onComplete: completionUpdates.add,
      ) as FsrsOptimizedParametersResult;

      final expected = postProcessOptimizedFsrsParameters(
        result.trainingLoop.bestModel.parameters,
        {1: 20},
      );
      expect(result.source, FsrsTrainingParameterSource.optimizer);
      expect(result.parameters, expected);
      expect(result.parameters, hasLength(21));
      expect(result.trainingLoop.attemptedEpochCount, 5);
      expect(result.trainingLoop.bestModel.parameters, hasLength(21));
      expect(result.progress.finished, isTrue);
      expect(result.progress.splits, hasLength(1));
      expect(progressUpdates, hasLength(5));
      expect(completionUpdates, hasLength(1));
      expect(completionUpdates.single, same(result.progress));
      expect(progressUpdates.every((progress) => !progress.finished), isTrue);
      expect(() => result.parameters.add(1), throwsUnsupportedError);
      expect(
        () => result.trainingLoop.bestModel.parameters.add(1),
        throwsUnsupportedError,
      );
    });

    test(
      'async optimizer yields and matches synchronous training order',
      () async {
        final synchronousProgress = <int>[];
        final synchronous = computeFsrsParameters(
          _optimizerItems(),
          enableShortTerm: true,
          onProgress: (progress) => synchronousProgress.add(progress.current),
        ) as FsrsOptimizedParametersResult;

        final asynchronousProgress = <int>[];
        var eventLoopRan = false;
        Timer.run(() => eventLoopRan = true);
        final asynchronous = await computeFsrsParametersAsync(
          _optimizerItems(),
          enableShortTerm: true,
          onProgress: (progress) => asynchronousProgress.add(progress.current),
        ) as FsrsOptimizedParametersResult;

        expect(eventLoopRan, isTrue);
        expect(asynchronous.parameters, synchronous.parameters);
        expect(
          asynchronous.trainingLoop.bestModel.parameters,
          synchronous.trainingLoop.bestModel.parameters,
        );
        expect(
          asynchronous.trainingLoop.completedEpochCount,
          synchronous.trainingLoop.completedEpochCount,
        );
        expect(asynchronousProgress, synchronousProgress);
        expect(asynchronous.progress.finished, isTrue);
      },
    );

    test(
      'async cancellation interrupts default and initialized early returns',
      () async {
        for (final items in [
          [
            for (var index = 0; index < 7; index++) _item(1, [0, 2])
          ],
          _optimizerItems(trainingItems: 8),
        ]) {
          FsrsTrainingProgress? completed;
          await expectLater(
            computeFsrsParametersAsync(
              items,
              enableShortTerm: true,
              shouldAbort: () => true,
              onComplete: (progress) => completed = progress,
            ),
            throwsA(isA<FsrsTrainingInterrupted>()),
          );
          expect(completed!.finished, isTrue);
        }
      },
    );

    test('async early-return preparation yields for cancellation', () async {
      var cancelRequested = false;
      FsrsTrainingProgress? completed;
      Timer.run(() => cancelRequested = true);

      await expectLater(
        computeFsrsParametersAsync(
          _optimizerItems(trainingItems: 8),
          enableShortTerm: true,
          shouldAbort: () => cancelRequested,
          onComplete: (progress) => completed = progress,
        ),
        throwsA(isA<FsrsTrainingInterrupted>()),
      );

      expect(cancelRequested, isTrue);
      expect(completed!.finished, isTrue);
    });

    test('preserves callback order and batch progress side effects', () {
      final events = <String>[];
      final result = computeFsrsParameters(
        _optimizerItems(),
        enableShortTerm: true,
        onProgress: (progress) {
          events.add('progress:${progress.current}');
        },
        shouldAbort: () {
          events.add('abort-check');
          return false;
        },
      ) as FsrsOptimizedParametersResult;

      expect(events, hasLength(15));
      for (var index = 0; index < events.length; index += 3) {
        expect(events[index], startsWith('progress:'));
        expect(events[index + 1], 'abort-check');
        expect(events[index + 2], 'abort-check');
      }
      expect(result.trainingLoop.completedEpochCount, 5);
    });

    test(
      'finishes progress and invokes completion before rethrowing init error',
      () {
        FsrsTrainingProgress? completed;
        var completedCount = 0;
        expect(
          () => computeFsrsParameters(
            [
              for (var index = 0; index < 8; index++) _item(1, [0, 2, 3]),
            ],
            enableShortTerm: true,
            onComplete: (progress) {
              completed = progress;
              completedCount++;
            },
          ),
          throwsStateError,
        );
        expect(completedCount, 1);
        expect(completed?.finished, isTrue);
        expect(completed?.splits, isEmpty);
      },
    );

    test('reports interruption as a typed error with finished progress', () {
      FsrsTrainingProgress? completed;
      final events = <String>[];
      expect(
        () => computeFsrsParameters(
          _optimizerItems(),
          enableShortTerm: true,
          onProgress: (_) => events.add('progress'),
          shouldAbort: () {
            events.add('abort');
            return true;
          },
          onComplete: (progress) => completed = progress,
        ),
        throwsA(isA<FsrsTrainingInterrupted>()),
      );
      expect(events, ['progress', 'abort']);
      expect(completed?.finished, isTrue);
      expect(completed?.current, greaterThan(0));
    });

    test('finishes latest progress when a training abort callback throws', () {
      FsrsTrainingProgress? completed;
      expect(
        () => computeFsrsParameters(
          _optimizerItems(),
          enableShortTerm: true,
          onProgress: (_) {},
          shouldAbort: () => throw StateError('training failed'),
          onComplete: (progress) => completed = progress,
        ),
        throwsA(isA<StateError>()),
      );
      expect(completed?.finished, isTrue);
      expect(completed?.current, greaterThan(0));
    });

    test('propagates malformed input before progress completion', () {
      FsrsTrainingProgress? completed;
      expect(
        () => computeFsrsParameters(
          [const FsrsTrainingItem(reviews: [])],
          enableShortTerm: true,
          onComplete: (progress) => completed = progress,
        ),
        throwsArgumentError,
      );
      expect(completed, isNull);
    });

    test('supports all weighted items removed by the max-history filter', () {
      final result = computeFsrsParameters(
        [
          for (var index = 0; index < 20; index++)
            FsrsTrainingItem(reviews: [
              const FsrsTrainingReview(rating: 1, deltaT: 0),
              ...List.generate(
                  63, (_) => const FsrsTrainingReview(rating: 2, deltaT: 0)),
              const FsrsTrainingReview(rating: 2, deltaT: 5),
            ]),
          for (var index = 0; index < 64; index++)
            FsrsTrainingItem(reviews: [
              FsrsTrainingReview(rating: (index % 4) + 1, deltaT: 0),
              const FsrsTrainingReview(rating: 2, deltaT: 1),
              ...List.generate(
                  62, (_) => const FsrsTrainingReview(rating: 2, deltaT: 0)),
              FsrsTrainingReview(
                rating: index.isEven ? 1 : 3,
                deltaT: 2,
              ),
            ]),
        ],
        enableShortTerm: true,
      ) as FsrsOptimizedParametersResult;

      expect(result.trainingLoop.attemptedEpochCount, 5);
      expect(result.trainingLoop.schedulerStepCount, -1);
      expect(result.trainingLoop.bestModel.validationLoss, double.infinity);
      expect(result.progress.finished, isTrue);
      expect(result.parameters, hasLength(21));
    });
  });
}
