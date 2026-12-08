/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/statistics_print_host.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('test/statistics-print');
  final calls = <MethodCall>[];
  late MethodChannelStatisticsPrintHost host;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    calls.clear();
    host = MethodChannelStatisticsPrintHost(channel: channel);
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('Android sends the generated report to native PrintManager', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return null;
        });

    await host.printReport(
      jobName: 'Anki-stats-2026-12-08',
      html: '<html><body>Core report</body></html>',
    );

    expect(host.isSupported, isTrue);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'printReport');
    expect(calls.single.arguments, {
      'jobName': 'Anki-stats-2026-12-08',
      'html': '<html><body>Core report</body></html>',
    });
  });

  test(
    'other targets report print as unsupported without host calls',
    () async {
      for (final target in [
        TargetPlatform.iOS,
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
        TargetPlatform.fuchsia,
      ]) {
        debugDefaultTargetPlatformOverride = target;

        expect(host.isSupported, isFalse, reason: '$target');
        await expectLater(
          host.printReport(jobName: 'Stats', html: '<html></html>'),
          throwsA(isA<UnsupportedError>()),
        );
      }
      expect(calls, isEmpty);
    },
  );

  test(
    'rejects empty or oversized payloads before invoking the host',
    () async {
      expect(
        host.printReport(jobName: ' ', html: '<html></html>'),
        throwsArgumentError,
      );
      expect(
        host.printReport(jobName: 'Stats', html: 'x' * (2 * 1024 * 1024 + 1)),
        throwsArgumentError,
      );
      expect(calls, isEmpty);
    },
  );
}
