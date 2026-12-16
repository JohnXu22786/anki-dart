/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart'
    show ReviewDeckExternalLaunch, ShortcutData;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Result of asking Android to display its pinned-shortcut confirmation.
/// `requested` means the system accepted the request to display; it does not
/// mean the user pinned the shortcut.
enum DeckShortcutPinStatus { requested, unsupported, failed }

final class DeckShortcutPinResult {
  const DeckShortcutPinResult(this.status, {this.error});

  final DeckShortcutPinStatus status;
  final String? error;
}

/// Android host operations for a deck shortcut and its external launch.
abstract interface class DeckShortcutHost {
  Future<bool> get isSupported;
  Future<DeckShortcutPinResult> requestPin(
    ShortcutData shortcut, {
    required bool isNormalDeck,
  });
  void setOnReviewDeckLaunch(
    void Function(ReviewDeckExternalLaunch destination)? callback,
  );
  Future<ReviewDeckExternalLaunch?> takePendingReviewDeckLaunch();
}

final class UnavailableDeckShortcutHost implements DeckShortcutHost {
  const UnavailableDeckShortcutHost();

  @override
  Future<bool> get isSupported async => false;

  @override
  Future<DeckShortcutPinResult> requestPin(
    ShortcutData shortcut, {
    required bool isNormalDeck,
  }) async => const DeckShortcutPinResult(DeckShortcutPinStatus.unsupported);

  @override
  void setOnReviewDeckLaunch(
    void Function(ReviewDeckExternalLaunch destination)? callback,
  ) {}

  @override
  Future<ReviewDeckExternalLaunch?> takePendingReviewDeckLaunch() async => null;
}

/// Method-channel client for the Android runner's pinned-shortcut adapter.
final class MethodChannelDeckShortcutHost implements DeckShortcutHost {
  MethodChannelDeckShortcutHost({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(_channelName) {
    _channel.setMethodCallHandler(_handleHostCall);
  }

  static const _channelName = 'net.anki/shortcuts';
  static const _reviewDeckLaunchMethod = 'reviewDeckLaunch';

  final MethodChannel _channel;
  void Function(ReviewDeckExternalLaunch destination)? _onReviewDeckLaunch;
  ReviewDeckExternalLaunch? _pendingReviewDeckLaunch;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> get isSupported async {
    if (!_isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isPinSupported') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<DeckShortcutPinResult> requestPin(
    ShortcutData shortcut, {
    required bool isNormalDeck,
  }) async {
    if (!_isAndroid || !isNormalDeck) {
      return const DeckShortcutPinResult(DeckShortcutPinStatus.unsupported);
    }
    try {
      final result = await _channel.invokeMapMethod<String, Object?>(
        'requestPin',
        {
          'deckId': shortcut.deckId.toString(),
          'isNormalDeck': true,
          'shortLabel': shortcut.shortLabel,
          'longLabel': shortcut.longLabel,
        },
      );
      return switch (result?['status']) {
        'requested' => const DeckShortcutPinResult(
          DeckShortcutPinStatus.requested,
        ),
        'unsupported' => const DeckShortcutPinResult(
          DeckShortcutPinStatus.unsupported,
        ),
        'failed' => DeckShortcutPinResult(
          DeckShortcutPinStatus.failed,
          error: result?['error'] as String?,
        ),
        _ => const DeckShortcutPinResult(
          DeckShortcutPinStatus.failed,
          error: 'Android returned an invalid shortcut result.',
        ),
      };
    } on PlatformException catch (error) {
      return DeckShortcutPinResult(
        DeckShortcutPinStatus.failed,
        error: error.message ?? error.code,
      );
    } on MissingPluginException {
      return const DeckShortcutPinResult(DeckShortcutPinStatus.unsupported);
    }
  }

  @override
  void setOnReviewDeckLaunch(
    void Function(ReviewDeckExternalLaunch destination)? callback,
  ) {
    _onReviewDeckLaunch = callback;
    final pending = _pendingReviewDeckLaunch;
    if (pending != null && callback != null) {
      _pendingReviewDeckLaunch = null;
      callback(pending);
    }
  }

  @override
  Future<ReviewDeckExternalLaunch?> takePendingReviewDeckLaunch() async {
    if (!_isAndroid) return null;
    final pending = _pendingReviewDeckLaunch;
    if (pending != null) {
      _pendingReviewDeckLaunch = null;
      return pending;
    }
    final deckId = await _channel.invokeMethod<Object?>(
      'takePendingReviewDeckLaunch',
    );
    return _parseDeckId(deckId);
  }

  Future<Object?> _handleHostCall(MethodCall call) async {
    if (call.method == _reviewDeckLaunchMethod) {
      final arguments = call.arguments;
      final deckId = arguments is Map ? arguments['deckId'] : null;
      final destination = _parseDeckId(deckId);
      if (destination == null) return null;
      final callback = _onReviewDeckLaunch;
      if (callback == null) {
        _pendingReviewDeckLaunch = destination;
      } else {
        callback(destination);
      }
    }
    return null;
  }

  ReviewDeckExternalLaunch? _parseDeckId(Object? rawDeckId) {
    if (rawDeckId is! String ||
        !RegExp(r'^(0|-?[1-9][0-9]*)$').hasMatch(rawDeckId)) {
      return null;
    }
    final deckId = int.tryParse(rawDeckId);
    return deckId == null || deckId.toString() != rawDeckId
        ? null
        : ReviewDeckExternalLaunch(deckId);
  }
}
