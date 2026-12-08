/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;

import 'app_services.dart';
import 'deck_picker_screen.dart' show DeckPickerDeck;

final class AndroidHomeWidgetLaunch {
  const AndroidHomeWidgetLaunch({
    required this.action,
    this.deckId,
    this.profileId,
  });

  final String action;
  final int? deckId;
  final String? profileId;
}

const _widgetSchedulerServiceId = 13;
const _widgetTimingTodayMethodId = 2;

/// Projects only Core-backed deck-tree values into the Android host contract.
Map<String, Object?> androidWidgetDeckData(DeckPickerDeck deck) => {
  'deckId': (deck.exactId?.toString() ?? '${deck.id}'),
  'name': deck.name,
  'newCount': deck.newCount,
  'learnCount': deck.learningCount,
  'reviewCount': deck.reviewCount,
  'children': deck.children.map(androidWidgetDeckData).toList(growable: false),
};

/// Loads widget values only from the active profile's Core-owned collection.
/// A background caller can display the returned failure state instead of
/// presenting a stale or synthetic count when Core is unavailable.
Future<Map<String, Object?>> loadAndroidHomeWidgetSnapshot(
  AppServices services, {
  bool collectionAlreadyOpen = false,
}) async {
  if (!services.collections.coreOwnsCollection) {
    return const {'status': 'unavailable', 'reason': 'core-not-active'};
  }
  var opened = false;
  Map<String, Object?> result;
  try {
    final profile = await services.profiles.load();
    final active = profile.active;
    if (active == null) {
      return const {'status': 'unavailable', 'reason': 'no-active-profile'};
    }
    if (collectionAlreadyOpen) {
      if (!services.collections.isInitialized) {
        return const {'status': 'refresh-needed', 'reason': 'core-not-open'};
      }
    } else {
      await services.collections.openCore(active.id);
      opened = true;
    }
    final decks = await services.deckPicker.loadDecks();
    final timingBytes = await services.collections.runCoreServiceMethod(
      _widgetSchedulerServiceId,
      _widgetTimingTodayMethodId,
      generic.Empty().writeToBuffer(),
    );
    final timing = scheduler.SchedTimingTodayResponse.fromBuffer(timingBytes);
    final latestProfile = await services.profiles.load();
    if (latestProfile.active?.id != active.id) {
      result = const {'status': 'refresh-needed', 'reason': 'profile-changed'};
    } else {
      result = {
        'status': 'ready',
        'profileId': active.id.value,
        'updatedAt': DateTime.now().toIso8601String(),
        'nextDayAt': timing.nextDayAt.toInt(),
        'decks': decks.map(androidWidgetDeckData).toList(growable: false),
      };
    }
  } on Object {
    result = const {'status': 'refresh-needed', 'reason': 'core-read-failed'};
  }
  if (opened) {
    try {
      await services.collections.close();
    } on Object {
      return const {'status': 'refresh-needed', 'reason': 'core-close-failed'};
    }
  }
  return result;
}

/// Reads one launch request retained by MainActivity across Flutter startup.
final class AndroidHomeWidgetHost {
  AndroidHomeWidgetHost({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('net.anki/android_widgets') {
    _channel.setMethodCallHandler(_handleHostCall);
  }

  final MethodChannel _channel;
  AndroidHomeWidgetLaunch? _pendingLaunch;
  void Function(AndroidHomeWidgetLaunch launch)? _onLaunch;

  void setOnLaunch(void Function(AndroidHomeWidgetLaunch launch)? callback) {
    _onLaunch = callback;
    final pending = _pendingLaunch;
    if (pending != null && callback != null) {
      _pendingLaunch = null;
      callback(pending);
    }
  }

  Future<void> refreshFromCore(
    AppServices services, {
    bool collectionAlreadyOpen = false,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final snapshot = await loadAndroidHomeWidgetSnapshot(
      services,
      collectionAlreadyOpen: collectionAlreadyOpen,
    );
    if (snapshot['status'] == 'ready') await publishSnapshot(snapshot);
  }

  Future<void> publishSnapshot(Map<String, Object?> snapshot) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _channel.invokeMethod<void>('publishSnapshot', snapshot);
  }

  Future<AndroidHomeWidgetLaunch?> takePendingLaunch() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final pending = _pendingLaunch;
    if (pending != null) {
      _pendingLaunch = null;
      return pending;
    }
    final value = await _channel.invokeMapMethod<String, Object?>(
      'takePendingHomeWidgetLaunch',
    );
    return _decode(value);
  }

  Future<Object?> _handleHostCall(MethodCall call) async {
    if (call.method != 'homeWidgetLaunch') return null;
    final arguments = call.arguments;
    final launch = _decode(
      arguments is Map ? Map<String, Object?>.from(arguments) : null,
    );
    if (launch == null) return null;
    final callback = _onLaunch;
    if (callback == null) {
      _pendingLaunch = launch;
    } else {
      callback(launch);
    }
    return null;
  }

  AndroidHomeWidgetLaunch? _decode(Map<String, Object?>? value) {
    final action = value?['action'];
    if (action is! String ||
        !const {'add_note', 'deck_picker', 'card_analysis', 'deck_options'}
            .contains(action)) {
      return null;
    }
    final rawDeckId = value?['deckId'];
    final profileId = value?['profileId'];
    final needsDeckId = action == 'card_analysis' || action == 'deck_options';
    final deckId = !needsDeckId || rawDeckId == null
        ? null
        : int.tryParse('$rawDeckId');
    if (needsDeckId && (deckId == null || deckId <= 0)) {
      return null;
    }
    return AndroidHomeWidgetLaunch(
      action: action,
      deckId: deckId,
      profileId: profileId is String ? profileId : null,
    );
  }
}
