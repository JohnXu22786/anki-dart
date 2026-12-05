// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:async';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:fixnum/fixnum.dart';
import 'package:test/test.dart';

RevlogEntry _entry(
  int idMillis, {
  int cardId = 1,
  int rating = 3,
  int duration = 1000,
  RevlogReviewKind kind = RevlogReviewKind.learning,
}) =>
    RevlogEntry(
      id: RevlogId(Int64(idMillis)),
      cardId: Int64(cardId),
      buttonChosen: rating,
      takenMillis: duration,
      reviewKind: kind,
    );

FsrsSimulatorProfile _profile(
  List<RevlogEntry> entries, {
  int cutoff = 0,
  bool smooth = false,
}) =>
    extractFsrsSimulatorProfile(
      revlogs: entries,
      dayCutoffSecs: cutoff,
      smooth: smooth,
    );

void main() {
  group('FSRS simulator profile', () {
    test('empty histories preserve simulator defaults', () {
      final result = _profile(const []);
      expect(result.firstRatingProb, listCloseTo([0.24, 0.094, 0.495, 0.171]));
      expect(result.reviewRatingProb, listCloseTo([0.224, 0.631, 0.145]));
      expect(
          result.learningStepTransitions,
          matrixCloseTo([
            [0.3686, 0.0628, 0.5108, 0.0577],
            [0.0442, 0.4553, 0.4457, 0.0549],
            [0.0519, 0.047, 0.8462, 0.055],
          ]));
      expect(
          result.relearningStepTransitions,
          matrixCloseTo([
            [0.2157, 0.0643, 0.6595, 0.0604],
            [0.05, 0.4638, 0.4475, 0.0387],
            [0.1057, 0.1434, 0.7266, 0.0244],
          ]));
      expect(
          result.stateRatingCosts,
          matrixCloseTo([
            [19.58, 18.79, 13.78, 10.71],
            [19.38, 17.59, 12.38, 8.94],
            [16.44, 15.25, 12.32, 8.03],
          ]));
    });

    test('async extraction matches sync and yields for cancellation', () async {
      final entries = List.generate(
        2048,
        (index) => _entry(
          index * 1000 + 1000,
          cardId: index ~/ 2,
          rating: index.isEven ? 1 : 3,
          kind: index.isEven
              ? RevlogReviewKind.learning
              : RevlogReviewKind.review,
        ),
      );
      final sync = extractFsrsSimulatorProfile(
        revlogs: entries,
        dayCutoffSecs: 0,
        smooth: true,
      );
      final async = await extractFsrsSimulatorProfileAsync(
        revlogs: entries,
        dayCutoffSecs: 0,
        smooth: true,
      );
      expect(async.firstRatingProb, sync.firstRatingProb);
      expect(async.reviewRatingProb, sync.reviewRatingProb);
      expect(async.learningStepTransitions, sync.learningStepTransitions);
      expect(async.relearningStepTransitions, sync.relearningStepTransitions);
      expect(async.stateRatingCosts, sync.stateRatingCosts);

      final mutableEntries = List<RevlogEntry>.of(entries);
      var mutationScheduled = false;
      final snapshotted = await extractFsrsSimulatorProfileAsync(
        revlogs: mutableEntries,
        dayCutoffSecs: 0,
        smooth: true,
        shouldAbort: () {
          if (!mutationScheduled) {
            mutationScheduled = true;
            Timer.run(() => mutableEntries.add(_entry(9000000)));
          }
          return false;
        },
      );
      expect(mutableEntries, hasLength(entries.length + 1));
      expect(snapshotted.firstRatingProb, sync.firstRatingProb);

      var aborted = false;
      await expectLater(
        extractFsrsSimulatorProfileAsync(
          revlogs: entries,
          dayCutoffSecs: 0,
          smooth: true,
          shouldAbort: () {
            if (!aborted) Timer.run(() => aborted = true);
            return aborted;
          },
        ),
        throwsA(isA<FsrsSimulationInterrupted>()),
      );
    });

    test('first row per ordered card/day bucket uses exact Int64 card IDs', () {
      final highCard = 9007199254740993;
      final result = _profile([
        _entry(86399000, cardId: highCard, rating: 1),
        _entry(86400000, cardId: highCard, rating: 4),
        _entry(86400001, cardId: highCard, rating: 2),
        _entry(86400000, cardId: highCard + 1, rating: 3),
      ]);

      // The first day contributes rating 1; the second contributes rating 4
      // for one card and rating 3 for its adjacent, non-colliding Int64 ID.
      expect(result.firstRatingProb, listCloseTo([1 / 3, 0, 1 / 3, 1 / 3]));

      final cutoff = _profile([
        _entry(172798000, cardId: 9, rating: 1),
        _entry(172799000, cardId: 9, rating: 4),
        _entry(172800000, cardId: 9, rating: 2),
      ], cutoff: 86399);
      expect(cutoff.firstRatingProb, listCloseTo([0.5, 0, 0, 0.5]));
    });

    test('invalid ratings and durations do not enter costs or buckets', () {
      final result = _profile([
        _entry(1000, rating: 0),
        _entry(2000, rating: 5),
        _entry(3000, rating: 2, duration: 0),
        _entry(4000, rating: 2, duration: 1200000),
        _entry(5000, rating: 2, duration: 1999),
        _entry(6000,
            cardId: 2,
            rating: 2,
            duration: 2000,
            kind: RevlogReviewKind.filtered),
      ]);

      expect(result.stateRatingCosts[0][1], closeTo(1.999, 1e-6));
      expect(result.firstRatingProb, [0, 1, 0, 0]);
    });

    test('rating distributions use source fallbacks and normalization', () {
      final noLearning = _profile([
        _entry(1000, rating: 1, kind: RevlogReviewKind.review),
        _entry(2000, cardId: 2, rating: 1, kind: RevlogReviewKind.review),
      ]);
      expect(noLearning.firstRatingProb, [0.25, 0.25, 0.25, 0.25]);
      expect(noLearning.reviewRatingProb, listCloseTo([1 / 3, 1 / 3, 1 / 3]));

      final counts = _profile([
        _entry(1000, cardId: 1, rating: 1),
        _entry(2000, cardId: 2, rating: 1),
        _entry(3000, cardId: 3, rating: 4),
        _entry(4000, cardId: 4, rating: 1, kind: RevlogReviewKind.review),
        _entry(5000, cardId: 5, rating: 3, kind: RevlogReviewKind.review),
        _entry(6000, cardId: 6, rating: 4, kind: RevlogReviewKind.review),
      ]);
      expect(counts.firstRatingProb, listCloseTo([2 / 3, 0, 0, 1 / 3]));
      expect(counts.reviewRatingProb, [0, 0.5, 0.5]);
    });

    test('same-day sequences produce four-state Laplace transitions', () {
      final result = _profile([
        _entry(1000, cardId: 1, rating: 1, kind: RevlogReviewKind.learning),
        _entry(2000, cardId: 1, rating: 2, kind: RevlogReviewKind.learning),
        _entry(3000, cardId: 1, rating: 4, kind: RevlogReviewKind.learning),
        _entry(4000, cardId: 2, rating: 1, kind: RevlogReviewKind.review),
        _entry(5000, cardId: 2, rating: 3, kind: RevlogReviewKind.review),
        _entry(6000, cardId: 3, rating: 2, kind: RevlogReviewKind.review),
        _entry(7000, cardId: 3, rating: 4, kind: RevlogReviewKind.review),
      ]);

      expect(
          result.learningStepTransitions[0], listCloseTo([0.2, 0.4, 0.2, 0.2]));
      expect(
          result.learningStepTransitions[1], listCloseTo([0.2, 0.2, 0.2, 0.4]));
      expect(result.relearningStepTransitions[0],
          listCloseTo([0.2, 0.2, 0.4, 0.2]));
      expect(result.relearningStepTransitions[1], [0.25, 0.25, 0.25, 0.25]);
    });

    test('cost means truncate milliseconds before seconds conversion', () {
      final result = _profile([
        _entry(1000, rating: 2, duration: 1001),
        _entry(2000, rating: 2, duration: 2000),
        _entry(3000, rating: 2, duration: 1999),
      ]);
      expect(result.stateRatingCosts[0][1], closeTo(1666 / 1000, 1e-6));
    });

    test('cost millisecond sums retain the source u32 accumulator behavior',
        () {
      final result = _profile(List.generate(
        4000,
        (index) => _entry(index * 1000 + 1000,
            cardId: index + 1, rating: 2, duration: 1100000),
      ));
      expect(result.stateRatingCosts[0][1], closeTo(26.258, 1e-6));
    });

    test('smoothing blends observed probabilities and rounds costs', () {
      final entries = List.generate(
        60,
        (index) => _entry(index * 1000 + 1000,
            cardId: index + 1, rating: 1, duration: 1234),
      );
      final empirical = _profile(entries);
      final smoothed = _profile(entries, smooth: true);
      final t = 60 / 110;
      expect(smoothed.firstRatingProb[0], closeTo(t + (1 - t) * 0.24, 1e-6));
      final transitionWeight = 4 / 54;
      expect(
        smoothed.learningStepTransitions[0][0],
        closeTo(
            transitionWeight * 0.25 + (1 - transitionWeight) * 0.3686, 1e-6),
      );
      expect(smoothed.stateRatingCosts[0][0], closeTo(9.57, 1e-6));
      expect(empirical.stateRatingCosts[0][0], closeTo(1.234, 1e-6));
    });

    test('empirical output is immutable and retains source-shaped matrices',
        () {
      final result = _profile([
        _entry(1000, rating: 3),
        _entry(2000, cardId: 2, rating: 2),
      ]);
      expect(result.learningStepTransitions, hasLength(3));
      expect(result.learningStepTransitions.first, hasLength(4));
      expect(() => result.firstRatingProb[0] = 0, throwsUnsupportedError);
      expect(() => result.learningStepTransitions[0][0] = 0,
          throwsUnsupportedError);
      expect(() => result.stateRatingCosts[0][0] = 0, throwsUnsupportedError);
    });
  });
}

Matcher listCloseTo(List<double> expected, [double delta = 1e-6]) =>
    predicate<List<double>>(
      (actual) =>
          actual.length == expected.length &&
          List.generate(actual.length, (i) => (actual[i] - expected[i]).abs())
              .every((difference) => difference <= delta),
      'approximately equals $expected',
    );

Matcher matrixCloseTo(List<List<double>> expected) =>
    predicate<List<List<double>>>(
      (actual) =>
          actual.length == expected.length &&
          List.generate(actual.length, (i) {
            if (actual[i].length != expected[i].length) return false;
            return List.generate(
              actual[i].length,
              (j) => (actual[i][j] - expected[i][j]).abs(),
            ).every((difference) => difference <= 1e-6);
          }).every((matches) => matches),
      'approximately equals $expected',
    );
