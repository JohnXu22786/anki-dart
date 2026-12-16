/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:typed_data';

import 'package:anki_app/snapshot_delta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only the verified identity and version can consume a baseline', () {
    final cache = SnapshotBaseline();
    final bytes = Uint8List(32);
    cache.remember('a', 'v1', bytes);
    expect(cache.take('b', 'v1'), isNull);
    expect(cache.take('a', 'v1'), isNull);
    cache.remember('a', 'v1', bytes);
    expect(cache.take('a', 'v2'), isNull);
    cache.remember('a', 'v2', bytes);
    expect(cache.take('a', 'v2'), bytes);
    expect(cache.take('a', 'v2'), isNull);
  });

  test('insertion, removal, unchanged and empty regions round trip', () {
    for (final size in [0, 1, 32, 128]) {
      final base = Uint8List(size);
      for (final next in [Uint8List(0), base, Uint8List(64)..[30] = 1]) {
        final patch = SnapshotDelta.encode(base, next);
        expect(SnapshotDelta.apply(base, patch, maxBytes: 128), next);
        ByteData.sublistView(patch).setUint32(8, 0xffffffff);
        expect(
          () => SnapshotDelta.apply(base, patch, maxBytes: 128),
          throwsFormatException,
        );
      }
    }
  });

  test('prefix/suffix delta reconstructs target and rejects wrong bases', () {
    final base = Uint8List.fromList([1, 2, 3, 4, 5]);
    final target = Uint8List.fromList([1, 2, 8, 9, 5]);
    final delta = SnapshotDelta.encode(base, target);
    expect(SnapshotDelta.apply(base, delta, maxBytes: 32), target);
    expect(
      () => SnapshotDelta.apply(Uint8List(4), delta, maxBytes: 32),
      throwsFormatException,
    );
    expect(
      () => SnapshotDelta.apply(base, delta, maxBytes: 4),
      throwsFormatException,
    );
  });
}
