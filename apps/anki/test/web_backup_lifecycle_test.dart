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
}
