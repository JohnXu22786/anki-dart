/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/database_check_capacity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final size = BigInt.from(100);
  final requiredBytes = BigInt.from(200);

  DatabaseCheckCapacity classify(BigInt? collection, BigInt? available) {
    return classifyDatabaseCheckCapacity(
      collectionBytes: collection,
      availableBytes: available,
      source: DatabaseCheckCapacitySource.collectionVolume,
    );
  }

  test('same-volume capacity at or above twice the collection size passes', () {
    expect(classify(size, requiredBytes), DatabaseCheckCapacity.sufficient);
    expect(
      classify(size, requiredBytes + BigInt.one),
      DatabaseCheckCapacity.sufficient,
    );
    expect(
      classify(BigInt.zero, BigInt.zero),
      DatabaseCheckCapacity.sufficient,
    );
  });

  test('same-volume capacity one byte short is insufficient', () {
    expect(
      classify(size, requiredBytes - BigInt.one),
      DatabaseCheckCapacity.insufficient,
    );
    expect(classify(size, BigInt.zero), DatabaseCheckCapacity.insufficient);
  });

  test('missing or negative byte counts leave capacity unknown', () {
    expect(classify(null, requiredBytes), DatabaseCheckCapacity.unknown);
    expect(classify(size, null), DatabaseCheckCapacity.unknown);
    expect(classify(-BigInt.one, requiredBytes), DatabaseCheckCapacity.unknown);
    expect(classify(size, -BigInt.one), DatabaseCheckCapacity.unknown);
  });

  test('origin quota and unknown sources cannot prove volume capacity', () {
    for (final source in [
      DatabaseCheckCapacitySource.webOrigin,
      DatabaseCheckCapacitySource.unknown,
    ]) {
      expect(
        classifyDatabaseCheckCapacity(
          collectionBytes: size,
          availableBytes: requiredBytes,
          source: source,
        ),
        DatabaseCheckCapacity.unknown,
      );
    }
  });

  test('doubling the size beyond the signed 64-bit limit remains exact', () {
    final collection = BigInt.one << 62;
    final threshold = BigInt.one << 63;
    expect(
      classify(collection, threshold - BigInt.one),
      DatabaseCheckCapacity.insufficient,
    );
    expect(classify(collection, threshold), DatabaseCheckCapacity.sufficient);
  });
}
