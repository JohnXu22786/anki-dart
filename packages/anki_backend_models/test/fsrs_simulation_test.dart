// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:async';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:fixnum/fixnum.dart';
import 'package:test/test.dart';

final class _CountingPostScheduling extends FsrsSimulatorPostScheduling {
  _CountingPostScheduling(this.onApply)
      : super(
          easyDaysPercentages: List<double>.filled(7, 1),
          nextDayAt: Int64(0),
        );

  final void Function() onApply;

  @override
  double apply({
    required double interval,
    required double maxInterval,
    required int today,
    required List<int> dueCountPerDay,
    required BigInt fuzzSeed,
  }) {
    onApply();
    return super.apply(
      interval: interval,
      maxInterval: maxInterval,
      today: today,
      dueCountPerDay: dueCountPerDay,
      fuzzSeed: fuzzSeed,
    );
  }
}

FsrsSimulatorConfig _config({
  int deckSize = 1,
  int learnSpan = 12,
  int learnLimit = 100,
  int reviewLimit = 100,
  List<double> params = const [],
  List<double>? firstRatingProb,
  List<double>? reviewRatingProb,
  List<List<double>>? stateRatingCosts,
  int learningStepCount = 2,
  int relearningStepCount = 1,
  List<List<double>>? learningStepTransitions,
  FsrsSimulatorPostScheduling? postScheduling,
}) =>
    FsrsSimulatorConfig(
      deckSize: deckSize,
      learnSpan: learnSpan,
      maxInterval: 36500,
      params: params,
      desiredRetention: 0.9,
      firstRatingProb: firstRatingProb ?? const [0.24, 0.094, 0.495, 0.171],
      reviewRatingProb: reviewRatingProb ?? const [0.224, 0.631, 0.145],
      learnLimit: learnLimit,
      reviewLimit: reviewLimit,
      newCardsIgnoreReviewLimit: true,
      suspendAfterLapses: null,
      learningStepTransitions: learningStepTransitions ??
          const [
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
      learningStepCount: learningStepCount,
      relearningStepCount: relearningStepCount,
      reviewPriority: null,
      postScheduling: postScheduling,
    );

void main() {
  group('FSRS simulation engine', () {
    test('rejects zero deck, oversized existing cards and malformed inputs',
        () {
      expect(
          () => simulateFsrsReview(
                config: _config(deckSize: 0),
                existingCards: const [],
              ),
          throwsArgumentError);
      expect(
          () => simulateFsrsReview(
                config: _config(),
                existingCards: [
                  for (var i = 0; i < 2; i++)
                    FsrsSimulationCard(
                      id: Int64(i),
                      difficulty: 5,
                      stability: 10,
                      lastDate: 0,
                      due: 0,
                      interval: 10,
                      lapses: 0,
                    ),
                ],
              ),
          throwsArgumentError);
      expect(
          () => simulateFsrsReview(
                config: _config(),
                parameters: const [double.nan],
                existingCards: const [],
              ),
          throwsArgumentError);
    });

    test('seeded synthetic deck is deterministic and snapshots are immutable',
        () {
      final config = _config(deckSize: 20);
      final first = simulateFsrsReview(config: config, seed: BigInt.from(123));
      final second = simulateFsrsReview(config: config, seed: BigInt.from(123));
      expect(first.reviewCountPerDay, second.reviewCountPerDay);
      expect(first.learnCountPerDay, second.learnCountPerDay);
      expect(first.costPerDay, second.costPerDay);
      expect(first.cards.map((card) => card.stability),
          second.cards.map((card) => card.stability));
      expect(first.cards.length, 20);
      expect(first.reviewCountPerDay, hasLength(config.learnSpan));
      expect(() => first.cards.clear(), throwsUnsupportedError);
    });

    test('filters unstable existing cards while preserving the supplied list',
        () {
      final original = [
        FsrsSimulationCard(
          id: Int64(1),
          difficulty: 5,
          stability: 10,
          lastDate: 0,
          due: 1,
          interval: 1,
          lapses: 0,
        ),
        FsrsSimulationCard(
          id: Int64(2),
          difficulty: 5,
          stability: 1e-10,
          lastDate: 0,
          due: 1,
          interval: 1,
          lapses: 0,
        ),
      ];
      final result = simulateFsrsReview(
        config: _config(deckSize: 2),
        existingCards: original,
      );
      expect(result.cards,
          hasLength(2)); // one retained card and one synthetic card
      expect(result.cards.where((card) => card.id == Int64(1)), hasLength(1));
      expect(result.cards.where((card) => card.id == Int64(2)), isEmpty);
      expect(original, hasLength(2));
    });

    test('review limits bump due cards through the simulation horizon', () {
      final card = FsrsSimulationCard(
        id: Int64(7),
        difficulty: 5,
        stability: 10,
        lastDate: -1,
        due: 0,
        interval: 1,
        lapses: 0,
      );
      final result = simulateFsrsReview(
        config: _config(reviewLimit: 0),
        existingCards: [card],
      );

      expect(result.reviewCountPerDay, everyElement(0));
      expect(result.cards.single.due, 12);
      expect(card.due, 0);
    });

    test('rejects transition rows that cannot select a rating', () {
      expect(
        () => simulateFsrsReview(
          config: _config(
            learningStepTransitions: const [
              [0, 0, 0, 0],
              [1, 0, 0, 0],
              [1, 0, 0, 0],
            ],
          ),
        ),
        throwsArgumentError,
      );
    });

    test('rejects negative learning and relearning step counts', () {
      expect(
        () => simulateFsrsReview(
          config: _config(learningStepCount: -1),
        ),
        throwsArgumentError,
      );
      expect(
        () => simulateFsrsReview(
          config: _config(relearningStepCount: -1),
        ),
        throwsArgumentError,
      );
    });

    test('uses FSRS parameters prepared in the simulator config', () {
      const parameters = [
        1.0,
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
      final result = simulateFsrsReview(
        config: _config(
          learnSpan: 1,
          params: parameters,
          firstRatingProb: const [1, 0, 0, 0],
          learningStepCount: 0,
        ),
      );

      expect(result.cards.single.stability, 1);
    });

    test('rejects finite inputs that overflow when converted to Float32', () {
      expect(
        () => simulateFsrsReview(
          config: _config(
            firstRatingProb: [double.maxFinite, 1, 1, 1],
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => simulateFsrsReview(
          config: _config(
            stateRatingCosts: [
              [double.maxFinite, 1, 1, 1],
              [1, 1, 1, 1],
              [1, 1, 1, 1],
            ],
          ),
        ),
        throwsArgumentError,
      );
    });

    test('priority queue ties follow the source heap pop ordering', () {
      final result = simulateFsrsReview(
        config: _config(
          deckSize: 3,
          learnSpan: 1,
          reviewLimit: 3,
          reviewRatingProb: const [0, 1, 0],
        ),
        seed: BigInt.from(123),
        existingCards: [
          for (var index = 0; index < 3; index++)
            FsrsSimulationCard(
              id: Int64(index + 1),
              difficulty: 5,
              stability: [5, 10, 20][index].toDouble(),
              lastDate: -1,
              due: 0,
              interval: 1,
              lapses: 0,
            ),
        ],
      );
      expect(
        result.cards.map((card) => card.stability),
        [
          closeTo(8.2692108, 1e-5),
          closeTo(13.0471706, 1e-5),
          closeTo(22.7803516, 1e-5),
        ],
      );
    });

    test('async simulation yields during card setup for cancellation',
        () async {
      var abort = false;
      var abortChecks = 0;
      await expectLater(
        simulateFsrsReviewAsync(
          config: _config(deckSize: 1000),
          shouldAbort: () {
            abortChecks++;
            Timer.run(() => abort = true);
            return abort;
          },
        ),
        throwsA(isA<FsrsSimulationInterrupted>()),
      );
      expect(abortChecks, greaterThanOrEqualTo(2));
    });

    test('async simulation uses a cumulative work budget across cards',
        () async {
      var abortChecks = 0;
      await simulateFsrsReviewAsync(
        config: _config(deckSize: 1000, learnSpan: 257, learnLimit: 0),
        existingCards: [
          for (var index = 0; index < 1000; index++)
            FsrsSimulationCard(
              id: Int64(index + 1),
              difficulty: 5,
              stability: 1,
              lastDate: 0,
              due: 257,
              interval: 257,
              lapses: 0,
            ),
        ],
        shouldAbort: () {
          abortChecks++;
          return false;
        },
      );

      // Each of these cards traverses the same day span. A cumulative work
      // budget avoids scheduling a separate timer for each card.
      expect(abortChecks, lessThan(1100));
    });

    test('async simulation snapshots cards before yielding', () async {
      final cards = <FsrsSimulationCard>[
        for (var index = 0; index < 9000; index++)
          FsrsSimulationCard(
            id: Int64(index + 1),
            difficulty: 5,
            stability: 1,
            lastDate: 0,
            due: 1,
            interval: 1,
            lapses: 0,
          ),
      ];
      var appended = false;
      final result = await simulateFsrsReviewAsync(
        config: _config(
          deckSize: 9000,
          learnSpan: 1,
          learnLimit: 0,
          reviewLimit: 0,
        ),
        existingCards: cards,
        shouldAbort: () {
          if (!appended) {
            appended = true;
            Timer.run(() {
              cards.add(
                FsrsSimulationCard(
                  id: Int64(9001),
                  difficulty: 5,
                  stability: 1,
                  lastDate: 0,
                  due: 1,
                  interval: 1,
                  lapses: 0,
                ),
              );
            });
          }
          return false;
        },
      );

      expect(cards, hasLength(9001));
      expect(result.cards, hasLength(9000));
      expect(
        (await simulateFsrsReviewAsync(
          config: _config(
            deckSize: 9000,
            learnSpan: 1,
            learnLimit: 0,
            reviewLimit: 0,
          ),
          existingCards: cards.take(9000).toList(),
          includeCards: false,
        ))
            .cards,
        isEmpty,
      );
    });

    test('load-balanced work yields by elapsed time, not each review',
        () async {
      var schedulingCalls = 0;
      var abortChecks = 0;
      await simulateFsrsReviewAsync(
        config: _config(
          deckSize: 100,
          learnSpan: 3650,
          learnLimit: 0,
          reviewLimit: 1,
          postScheduling: _CountingPostScheduling(() => schedulingCalls++),
        ),
        existingCards: [
          for (var index = 0; index < 100; index++)
            FsrsSimulationCard(
              id: Int64(index + 1),
              difficulty: 5,
              stability: 0.001,
              lastDate: -1,
              due: 0,
              interval: 1,
              lapses: 0,
            ),
        ],
        shouldAbort: () {
          abortChecks++;
          return false;
        },
      );

      expect(schedulingCalls, greaterThan(100));
      expect(abortChecks, lessThan(schedulingCalls ~/ 2));
    });
  });
}
