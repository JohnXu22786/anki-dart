/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart' show ShortcutData;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anki_app/deck_shortcut_host.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('test/anki-shortcuts');
  final calls = <MethodCall>[];
  late MethodChannelDeckShortcutHost host;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    calls.clear();
    host = MethodChannelDeckShortcutHost(channel: channel);
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test(
    "pending delivery validates types and consumes the exact ID once",
    () async {
      final queue = <Object?>[
        42,
        true,
        "bad",
        "01",
        "-0",
        "9223372036854775808",
        "9007199254740995",
        null,
      ];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => queue.removeAt(0));
      for (var i = 0; i < 6; i++) {
        expect(await host.takePendingReviewDeckLaunch(), isNull);
      }
      expect(
        (await host.takePendingReviewDeckLaunch())!.deckId,
        9007199254740995,
      );
      expect(await host.takePendingReviewDeckLaunch(), isNull);
    },
  );

  test('reports Android capability and sends exact shortcut fields', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          if (call.method == 'isPinSupported') return true;
          return {'status': 'requested'};
        });

    expect(await host.isSupported, isTrue);
    final result = await host.requestPin(
      ShortcutData(9007199254740995, 'Science::Math::Algebra'),
      isNormalDeck: true,
    );

    expect(result.status, DeckShortcutPinStatus.requested);
    expect(calls.last.method, 'requestPin');
    expect(calls.last.arguments, {
      'deckId': '9007199254740995',
      'isNormalDeck': true,
      'shortLabel': 'Algebra',
      'longLabel': 'Science::Math::Algebra',
    });
  });

  test('keeps unsupported and failed request outcomes distinct', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return {'status': 'failed', 'error': 'system rejected request'};
        });

    final filtered = await host.requestPin(
      ShortcutData(5, 'Filtered'),
      isNormalDeck: false,
    );
    final failed = await host.requestPin(
      ShortcutData(6, 'Normal'),
      isNormalDeck: true,
    );

    expect(filtered.status, DeckShortcutPinStatus.unsupported);
    expect(calls, hasLength(1));
    expect(failed.status, DeckShortcutPinStatus.failed);
    expect(failed.error, 'system rejected request');
  });

  test('non-Android targets clearly report unsupported', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;

    expect(await host.isSupported, isFalse);
    expect(
      (await host.requestPin(
        ShortcutData(5, 'Normal'),
        isNormalDeck: true,
      )).status,
      DeckShortcutPinStatus.unsupported,
    );
    expect(calls, isEmpty);
  });
}
