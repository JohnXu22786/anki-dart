// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:async';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

FsrsTrainingItem _item(int rating, int deltaT, {int priorRating = 3}) =>
    FsrsTrainingItem(
      reviews: [
        FsrsTrainingReview(rating: priorRating, deltaT: 0),
        FsrsTrainingReview(rating: rating, deltaT: deltaT),
      ],
    );

final _parameters = <double>[
  0.335561,
  1.6840581,
  5.166598,
  11.659035,
  7.466705,
  0.7205129,
  2.622295,
  0.001,
  1.315015,
  0.10468433,
  0.8349206,
  1.822305,
  0.12473127,
  0.26111007,
  2.3030033,
  0.13117497,
  3.0265594,
  0.41468078,
  0.09714265,
  0.106824234,
  0.20447432,
];

void main() {
  group('evaluateFsrsParametersLegacy', () {
    test('matches a pinned FSRS 5.2.0 evaluation fixture', () {
      final result = evaluateFsrsParametersLegacy([
        _item(3, 7),
        _item(1, 2),
        _item(4, 14),
        _item(2, 1),
      ], _parameters);

      expect(result.logLoss, closeTo(0.5060285329818726, 1e-7));
      expect(result.rmseBins, closeTo(0.3852364420890808, 1e-7));
    });

    test('rejects empty items and malformed model inputs', () {
      expect(
        () => evaluateFsrsParametersLegacy(const [], _parameters),
        throwsA(isA<FsrsEvaluationNotEnoughData>()),
      );
      expect(
        () => evaluateFsrsParametersLegacy([
          _item(3, 7),
        ], _parameters.take(20).toList()),
        throwsArgumentError,
      );
      expect(
        () => evaluateFsrsParametersLegacy([
          _item(3, 7),
        ], (List<double>.of(_parameters)..[0] = double.nan)),
        throwsArgumentError,
      );
      expect(
        () => evaluateFsrsParametersLegacy([
          const FsrsTrainingItem(reviews: []),
        ], _parameters),
        throwsArgumentError,
      );
    });

    test('clips parameters with the default FSRS model configuration', () {
      final items = [_item(3, 7, priorRating: 1), _item(1, 2), _item(4, 14)];
      final overMaximum = List<double>.of(_parameters)..[0] = 200;
      final maximum = List<double>.of(_parameters)..[0] = 100;

      expect(
        evaluateFsrsParametersLegacy(items, overMaximum).logLoss,
        evaluateFsrsParametersLegacy(items, maximum).logLoss,
      );
      expect(
        evaluateFsrsParametersLegacy(items, overMaximum).rmseBins,
        evaluateFsrsParametersLegacy(items, maximum).rmseBins,
      );
    });

    test('reports each 512 item chunk and final partial chunk in order', () {
      final progress = <FsrsEvaluationProgress>[];
      final result = evaluateFsrsParametersLegacy(
        List.generate(
          1025,
          (index) => _item(index.isEven ? 3 : 1, index % 20 + 1),
        ),
        _parameters,
        onProgress: (value) {
          progress.add(value);
          return true;
        },
      );

      expect(progress.map((value) => (value.current, value.total)), [
        (512, 1025),
        (1024, 1025),
        (1025, 1025),
      ]);
      expect(result.logLoss.isFinite, isTrue);
    });

    test(
      'async evaluation yields between chunks and matches sync metrics',
      () async {
        final items = List.generate(
          1025,
          (index) => _item(index.isEven ? 3 : 1, index % 20 + 1),
        );
        final synchronousProgress = <(int, int)>[];
        final synchronous = evaluateFsrsParametersLegacy(
          items,
          _parameters,
          onProgress: (value) {
            synchronousProgress.add((value.current, value.total));
            return true;
          },
        );
        final asynchronousProgress = <(int, int)>[];
        var eventLoopRan = false;
        final asynchronous = await evaluateFsrsParametersLegacyAsync(
          items,
          _parameters,
          onProgress: (value) {
            asynchronousProgress.add((value.current, value.total));
            if (value.current == 512) {
              Timer.run(() => eventLoopRan = true);
            } else if (value.current == 1024) {
              expect(eventLoopRan, isTrue);
            }
            return true;
          },
        );

        expect(asynchronousProgress, synchronousProgress);
        expect(asynchronous.logLoss, synchronous.logLoss);
        expect(asynchronous.rmseBins, synchronous.rmseBins);
      },
    );

    test('publishes current progress before typed cancellation', () {
      final progress = <FsrsEvaluationProgress>[];

      expect(
        () => evaluateFsrsParametersLegacy(
          List.generate(513, (index) => _item(index.isEven ? 3 : 1, 5)),
          _parameters,
          onProgress: (value) {
            progress.add(value);
            return false;
          },
        ),
        throwsA(isA<FsrsTrainingInterrupted>()),
      );
      expect(progress.map((value) => (value.current, value.total)), [
        (512, 513),
      ]);
    });
  });
}
