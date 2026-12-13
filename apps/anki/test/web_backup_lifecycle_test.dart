/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/web_backup_lifecycle.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'does not reopen the candidate when restoring the pointer fails',
    () async {
      var reopened = false;

      final restored = await restorePreviousWebCollectionGeneration(
        isPreviousSelected: () async => false,
        restorePointer: () async => false,
        reopenPrevious: () async => reopened = true,
      );

      expect(restored, isFalse);
      expect(reopened, isFalse);
    },
  );

  test('reports failure when the previous collection cannot reopen', () async {
    final restored = await restorePreviousWebCollectionGeneration(
      isPreviousSelected: () async => false,
      restorePointer: () async => true,
      reopenPrevious: () async => throw StateError('open failed'),
    );

    expect(restored, isFalse);
  });

  test(
    'reopens the previous generation without writing an unchanged pointer',
    () async {
      var pointerWritten = false;
      var reopened = false;

      final restored = await restorePreviousWebCollectionGeneration(
        isPreviousSelected: () async => true,
        restorePointer: () async {
          pointerWritten = true;
          return false;
        },
        reopenPrevious: () async => reopened = true,
      );

      expect(restored, isTrue);
      expect(pointerWritten, isFalse);
      expect(reopened, isTrue);
    },
  );

  test(
    'explains secure-origin requirements and preserves local data guidance',
    () {
      final insecureOrigin = webProfileLockSupportMessage(
        isSecureContext: false,
        hasLockManager: false,
      );
      expect(insecureOrigin, contains('HTTPS or localhost'));
      expect(insecureOrigin, contains('exact scheme, host, and port'));
      expect(insecureOrigin, contains('will not move your collection'));
      expect(insecureOrigin, contains('until you have a migration plan'));
      expect(
        insecureOrigin,
        contains('remains stored in this browser profile'),
      );

      final unsupportedBrowser = webProfileLockSupportMessage(
        isSecureContext: true,
        hasLockManager: false,
      );
      expect(unsupportedBrowser, contains('does not support the tab locks'));
      expect(unsupportedBrowser, contains('exact scheme, host, and port'));
      expect(
        unsupportedBrowser,
        contains('remains stored in this browser profile'),
      );
    },
  );
}
