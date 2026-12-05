// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:async';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:fixnum/fixnum.dart';
import 'package:test/test.dart';

import '../lib/src/fsrs_optimal_retention.dart' as implementation;

FsrsSimulatorConfig _config({
  int learnSpan = 12,
  int deckSize = 1,
  List<List<double>>? stateRatingCosts,
}) =>
    FsrsSimulatorConfig(
      deckSize: deckSize,
      learnSpan: learnSpan,
      maxInterval: 36500,
      params: const [],
      desiredRetention: 0.9,
      firstRatingProb: const [0.24, 0.094, 0.495, 0.171],
      reviewRatingProb: const [0.224, 0.631, 0.145],
      learnLimit: 100,
      reviewLimit: 100,
      newCardsIgnoreReviewLimit: true,
      suspendAfterLapses: null,
      learningStepTransitions: const [
        [0.3686, 0.0628, 0.5108, 0.0577],
        [0.0442, 0.4553, 0.4457, 0.0549],
        [0.0519, 0.047, 0.8462, 0.055],
      ],
      relearningStepTransitions: const [
        [0.2157, 0.0643, 0.6595, 0.0604],
        [0.05, 0.4638, 0.4475, 0.0387],
        [0.1057, 0.1434, 0.7266, 0.0244],
      ],
      stateRatingCosts: stateRatingCosts ??
          const [
            [19.58, 18.79, 13.78, 10.71],
            [19.38, 17.59, 12.38, 8.94],
            [16.44, 15.25, 12.32, 8.03],
          ],
      learningStepCount: 2,
      relearningStepCount: 1,
      reviewPriority: null,
      postScheduling: null,
    );

void main() {
  test('selects source-compatible sample sizes at span boundaries', () {
    expect(implementation.fsrsOptimalRetentionSampleSize(30), 180);
    expect(implementation.fsrsOptimalRetentionSampleSize(31), 181);
    expect(implementation.fsrsOptimalRetentionSampleSize(364), 16);
    expect(implementation.fsrsOptimalRetentionSampleSize(365), 16);
  });

  test('uses default parameters and leaves existing card inputs unchanged', () {
    final card = FsrsSimulationCard(
      id: Int64(1),
      difficulty: 5,
      stability: 10,
      lastDate: 0,
      due: 1,
      interval: 1,
      lapses: 0,
    );
    final defaultParameters = const [
      0.212,
      1.2931,
      2.3065,
      8.2956,
      6.4133,
      0.8334,
      3.0194,
      0.001,
      1.8722,
      0.1666,
      0.796,
      1.4835,
      0.0614,
      0.2629,
      1.6483,
      0.6014,
      1.8729,
      0.5425,
      0.0912,
      0.0658,
      0.1542,
    ];
    final resultWithDefaults = computeFsrsOptimalRetention(
      config: _config(),
      existingCards: [card],
    );
    final resultWithExplicitDefaults = computeFsrsOptimalRetention(
      config: _config(),
      parameters: defaultParameters,
      existingCards: [card],
    );

    expect(resultWithDefaults, resultWithExplicitDefaults);
    expect(card.difficulty, 5);
    expect(card.stability, 10);
    expect(card.lastDate, 0);
    expect(card.due, 1);
    expect(card.interval, 1);
    expect(card.lapses, 0);
  });

  test(
      'searches the bounded interval with seeded samples and total-zero progress',
      () {
    final progress = <FsrsComputeRetentionProgress>[];
    final result = computeFsrsOptimalRetention(
      config: _config(),
      onProgress: (value) {
        progress.add(value);
        return true;
      },
    );

    expect(result, inInclusiveRange(0.70, 0.95));
    expect(progress.length, greaterThan(1));
    expect(progress.map((item) => item.current),
        List<int>.generate(progress.length, (index) => index + 1));
    expect(progress.every((item) => item.total == 0), isTrue);
    expect(
      computeFsrsOptimalRetention(config: _config()),
      result,
    );
  });

  test('cancellation and invalid simulator inputs are reported', () {
    var cancellationCallbacks = 0;
    expect(
      () => computeFsrsOptimalRetention(
        config: _config(),
        onProgress: (_) {
          cancellationCallbacks++;
          return false;
        },
      ),
      throwsA(isA<FsrsOptimalRetentionInterrupted>()),
    );
    expect(cancellationCallbacks, 1);
    expect(
      () => computeFsrsOptimalRetention(config: _config(learnSpan: 0)),
      throwsArgumentError,
    );
    var invalidParameterProgressCalled = false;
    expect(
      () => computeFsrsOptimalRetention(
        config: _config(),
        parameters: const [double.nan],
        onProgress: (_) {
          invalidParameterProgressCalled = true;
          return true;
        },
      ),
      throwsArgumentError,
    );
    expect(invalidParameterProgressCalled, isFalse);
  });

  test('async search yields so cancellation can interrupt a seeded sample',
      () async {
    var abort = false;
    var abortChecks = 0;
    final progress = <FsrsComputeRetentionProgress>[];
    await expectLater(
      computeFsrsOptimalRetentionAsync(
        config: _config(),
        onProgress: (value) {
          progress.add(value);
          Timer.run(() => abort = true);
          return true;
        },
        shouldAbort: () {
          abortChecks++;
          return abort;
        },
      ),
      throwsA(isA<FsrsOptimalRetentionInterrupted>()),
    );
    expect(progress, hasLength(1));
    expect(progress.single.current, 1);
    expect(abortChecks, 3);
  });

  test('async search yields while snapshotting large existing card inputs',
      () async {
    final config = _config(deckSize: 9000);
    final cards = [
      for (var index = 0; index < 9000; index++)
        FsrsSimulationCard(
          id: Int64(index + 1),
          difficulty: 5,
          stability: 1,
          lastDate: 0,
          due: 365,
          interval: 365,
          lapses: 0,
        ),
    ];
    var abort = false;
    var abortChecks = 0;
    var progressCalls = 0;
    await expectLater(
      computeFsrsOptimalRetentionAsync(
        config: config,
        existingCards: cards,
        onProgress: (_) {
          progressCalls++;
          return true;
        },
        shouldAbort: () {
          abortChecks++;
          if (abortChecks == 1) Timer.run(() => abort = true);
          return abort;
        },
      ),
      throwsA(isA<FsrsOptimalRetentionInterrupted>()),
    );
    expect(abortChecks, greaterThanOrEqualTo(2));
    expect(progressCalls, 0);
  });

  test('async and sync searches return the same recommendation', () async {
    final synchronous = computeFsrsOptimalRetention(config: _config());
    final asynchronous = await computeFsrsOptimalRetentionAsync(
      config: _config(),
    );
    expect(asynchronous, synchronous);
  });

  test('async search snapshots cards across seeded samples', () async {
    final config = _config(learnSpan: 365);
    final cards = <FsrsSimulationCard>[
      FsrsSimulationCard(
        id: Int64(1),
        difficulty: 5,
        stability: 10,
        lastDate: 0,
        due: 365,
        interval: 365,
        lapses: 0,
      ),
    ];
    final synchronous = computeFsrsOptimalRetention(
      config: config,
      existingCards: cards,
    );
    var appended = false;
    final asynchronous = await computeFsrsOptimalRetentionAsync(
      config: config,
      existingCards: cards,
      onProgress: (_) {
        if (!appended) {
          appended = true;
          cards.add(
            FsrsSimulationCard(
              id: Int64(2),
              difficulty: 5,
              stability: 10,
              lastDate: 0,
              due: 365,
              interval: 365,
              lapses: 0,
            ),
          );
        }
        return true;
      },
    );

    expect(cards, hasLength(2));
    expect(asynchronous, synchronous);
  });

  test('rejects a non-finite aggregate optimization objective', () async {
    final config = _config(
      learnSpan: 2,
      stateRatingCosts: const [
        [2e38, 2e38, 2e38, 2e38],
        [1, 1, 1, 1],
        [1, 1, 1, 1],
      ],
    );
    expect(
      () => computeFsrsOptimalRetention(config: config),
      throwsA(isA<FsrsOptimalRetentionNotFound>()),
    );
    await expectLater(
      computeFsrsOptimalRetentionAsync(config: config),
      throwsA(isA<FsrsOptimalRetentionNotFound>()),
    );
  });
}
