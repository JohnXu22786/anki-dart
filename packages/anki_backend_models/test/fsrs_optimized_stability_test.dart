// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:test/test.dart';

void main() {
  group('postProcessOptimizedFsrsParameters', () {
    test('keeps ordered optimized stabilities and remaining weights', () {
      final parameters = <double>[
        0.5,
        1.5,
        2.5,
        8.5,
        for (var index = 4; index < 21; index++) index + 0.25,
      ];
      final original = parameters.toList();
      final counts = <int, int>{1: 8, 2: 7, 3: 6, 4: 5};

      final result = postProcessOptimizedFsrsParameters(parameters, counts);

      expect(result, hasLength(21));
      expect(result.take(4), Float32List.fromList(original).take(4));
      expect(result.skip(4), Float32List.fromList(original).skip(4));
      expect(parameters, original);
      expect(counts, {1: 8, 2: 7, 3: 6, 4: 5});
      expect(() => result[0] = 99, throwsUnsupportedError);
    });

    test('removes missing ratings before filling from retained values', () {
      final parameters = <double>[
        2.0,
        3.0,
        10.0,
        40.0,
        ...List<double>.filled(17, 1.25),
      ];

      final result = postProcessOptimizedFsrsParameters(
        parameters,
        {1: 0, 2: 3, 3: 0, 4: 1},
      );

      // FSRS 5.2.0's two-rating (2, 4) geometric interpolation and f32
      // operation order produce these values for the absent ratings 1 and 3.
      expect(result.take(4).toList(), [
        closeTo(0.4008312, 0.000001),
        3.0,
        closeTo(12.1503325, 0.000001),
        40.0,
      ]);
    });

    test('uses retained rating counts when correcting monotonic stabilities',
        () {
      final parameters = <double>[
        8.0,
        2.0,
        1.0,
        1.0,
        ...List<double>.filled(17, 1.25),
      ];
      final moreEasy = postProcessOptimizedFsrsParameters(
        parameters,
        {1: 20, 2: 1},
      );
      final moreHard = postProcessOptimizedFsrsParameters(
        parameters,
        {1: 1, 2: 20},
      );

      expect(moreEasy[0], 8.0);
      expect(moreEasy[1], 8.0);
      expect(moreHard[0], 2.0);
      expect(moreHard[1], 2.0);
    });

    test('validates source-compatible optimized input boundaries', () {
      final parameters = <double>[1, 2, 3, 4, ...List<double>.filled(17, 1)];
      expect(
        () => postProcessOptimizedFsrsParameters(
            parameters.sublist(0, 20), {1: 1}),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => postProcessOptimizedFsrsParameters(
          [...parameters]..[4] = double.infinity,
          {1: 1},
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => postProcessOptimizedFsrsParameters(parameters, {}),
        throwsA(isA<StateError>()),
      );
      expect(
        () => postProcessOptimizedFsrsParameters(parameters, {1: 0, 2: 0}),
        throwsA(isA<StateError>()),
      );
      expect(
        () => postProcessOptimizedFsrsParameters(parameters, {1: -1}),
        throwsA(isA<ArgumentError>()),
      );

      final nanParameters = [...parameters]..[7] = double.nan;
      final result = postProcessOptimizedFsrsParameters(nanParameters, {1: 1});
      expect(result[7].isNaN, isTrue);
    });
  });
}
