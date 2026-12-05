/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/learning_steps.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('learning-step conversion follows Core units and parser boundaries', () {
    expect(
      stepsToString([1 / 60, 1, 60, 1440, 43200, 43800, 43801, 44640, 525600]),
      '1s 1m 1h 1d 30d 30d 43801m 31d 365d',
    );
    expect(stringToSteps('30s 2m 3h 4d 5w 0m bad 12'), [
      0.5,
      2,
      180,
      5760,
      5,
      12,
    ]);
    expect(stringToSteps(' 1m  2m '), [1, 2]);
    expect(stringToSteps('999999999999999999999d').single, 2147483648 / 60);
  });
}
