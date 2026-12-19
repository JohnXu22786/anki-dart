/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/database_check_capacity_android.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const codec = StandardMethodCodec();

  Object? roundTrip(Object? data) =>
      codec.decodeEnvelope(codec.encodeSuccessEnvelope(data));

  test('Android capacity retains zero and signed 64-bit maximum', () {
    const maximum = 0x7fffffffffffffff;
    final message = roundTrip({
      'collectionBytes': maximum,
      'availableBytes': 0,
    });
    expect(
      decodeAndroidCollectionVolumeCapacity(message),
      (collectionBytes: maximum, availableBytes: 0),
    );
    expect(
      decodeAndroidCollectionVolumeCapacity(
        roundTrip({'collectionBytes': 0, 'availableBytes': maximum}),
      ),
      (collectionBytes: 0, availableBytes: maximum),
    );
  });

  test('Android capacity ignores malformed or unavailable measurements', () {
    for (final message in [
      null,
      'unknown',
      [1, 2],
      {'collectionBytes': 1},
      {'collectionBytes': -1, 'availableBytes': 0},
      {'collectionBytes': 0, 'availableBytes': -1},
      {'collectionBytes': 1.0, 'availableBytes': 2},
      {'collectionBytes': 1, 'availableBytes': 2.0},
      {'collectionBytes': 1, 'availableBytes': '2'},
    ]) {
      expect(
        decodeAndroidCollectionVolumeCapacity(roundTrip(message)),
        isNull,
        reason: 'Invalid response: $message',
      );
    }
  });
}
