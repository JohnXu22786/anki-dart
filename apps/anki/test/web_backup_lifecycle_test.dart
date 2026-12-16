/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/web_backup_lifecycle.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final failure in ['open', 'quota', 'none']) {
    test('publish only after trial open with $failure', () async {
      const old = (database: 'old', media: 'old-media');
      const next = (database: 'new', media: 'new-media');
      var saved = old;
      var opened = false;
      Future<void> run() => openBeforePublishing(
        profile: 'one',
        candidate: next,
        reopen: () async {
          await Future<void>.delayed(Duration.zero);
          expect(restoreCandidateFor('one'), next);
          expect(restoreCandidateFor('two'), isNull);
          expect(saved, old);
          if (failure == 'open') throw StateError('cannot open');
          opened = true;
        },
        publish: () async {
          expect(opened, isTrue);
          if (failure == 'quota') throw StateError('quota exceeded');
          saved = next;
        },
      );
      if (failure == 'none') {
        await run();
      } else {
        await expectLater(run(), throwsStateError);
      }
      expect(restoreCandidateFor('one'), isNull);
      expect(saved, failure == 'none' ? next : old);
    });
  }

  for (final failure in ['quota', 'stale media', 'read failure', 'none']) {
    test('rollback verifies both generation pointers after $failure', () async {
      var selected = false;
      var reopened = false;
      final restored = await restorePreviousWebCollectionGeneration(
        isPreviousSelected: () async {
          if (failure == 'read failure') throw StateError('metadata unavailable');
          return selected;
        },
        restorePointer: () async {
          if (failure == 'quota') throw StateError('quota exceeded');
          selected = failure != 'stale media';
          return true;
        },
        reopenPrevious: () async => reopened = true,
      );
      expect(restored, failure == 'none');
      expect(reopened, restored);
    });
  }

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
    var selected = false;
    final restored = await restorePreviousWebCollectionGeneration(
      isPreviousSelected: () async => selected,
      restorePointer: () async => selected = true,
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

  test('classifies secure-origin and Web Locks support failures', () {
    expect(
      webProfileLockSupportIssue(isSecureContext: false, hasLockManager: false),
      WebProfileLockSupportIssue.insecureOrigin,
    );
    expect(
      webProfileLockSupportIssue(isSecureContext: true, hasLockManager: false),
      WebProfileLockSupportIssue.locksUnavailable,
    );
    expect(
      webProfileLockSupportIssue(isSecureContext: true, hasLockManager: true),
      isNull,
    );
  });
}
