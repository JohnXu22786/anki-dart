// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:flutter_test/flutter_test.dart';

import '../tool/check_core_unicode16_quick_check.dart';

void main() {
  test('Core Unicode16 proof rejects ambiguous and malformed input', () {
    runCoreUnicode16BoundaryChecks();
  });
}
