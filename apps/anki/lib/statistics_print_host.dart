/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Host operation matching AnkiDroid's Android PrintManager report flow.
abstract interface class StatisticsPrintHost {
  bool get isSupported;

  Future<void> printReport({required String jobName, required String html});
}

final class MethodChannelStatisticsPrintHost implements StatisticsPrintHost {
  MethodChannelStatisticsPrintHost({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName);

  static const _channelName = 'net.anki/statistics_print';
  static const _maxHtmlCharacters = 2 * 1024 * 1024;

  final MethodChannel _channel;

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<void> printReport({required String jobName, required String html}) {
    if (!isSupported) {
      return Future.error(
        UnsupportedError('Statistics printing is only available on Android.'),
      );
    }
    if (jobName.trim().isEmpty || jobName.length > 128) {
      return Future.error(ArgumentError.value(jobName, 'jobName'));
    }
    if (html.isEmpty || html.length > _maxHtmlCharacters) {
      return Future.error(ArgumentError.value(html.length, 'html.length'));
    }
    return _channel.invokeMethod<void>('printReport', {
      'jobName': jobName,
      'html': html,
    });
  }
}
