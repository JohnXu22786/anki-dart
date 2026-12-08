/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';

import 'package:anki_dart/anki_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import 'app_contracts.dart';
import 'l10n/app_localizations.dart';
import 'review_reminder_localizations.dart';
import 'review_reminder_background.dart';
import 'review_reminder_service.dart';

/// Returns the next local occurrence, preserving wall-clock time across DST.
timezone.TZDateTime nextReviewReminderTime({
  required timezone.TZDateTime now,
  required ReviewReminderTime time,
}) {
  var scheduled = timezone.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    time.hour,
    time.minute,
  );
  if (!scheduled.isAfter(now)) {
    scheduled = timezone.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day + 1,
      time.hour,
      time.minute,
    );
  }
  return scheduled;
}

/// Android reminders use an AlarmManager callback that evaluates Core state at
/// firing time. Other targets stay saved but unscheduled until they expose a
/// safe background collection evaluator.
final class LocalReviewReminderNotifications
    implements ReviewReminderNotifications, AppReminderTapSource {
  LocalReviewReminderNotifications({
    FlutterLocalNotificationsPlugin? plugin,
    @visibleForTesting Future<void> Function()? initializePlugin,
    @visibleForTesting
    AppLocalizations Function(Locale locale)? localizationsForLocale,
    @visibleForTesting MethodChannel? backgroundChannel,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _backgroundChannel =
           backgroundChannel ??
           const MethodChannel('net.anki/review_reminders_background'),
       _initializePluginOverride = initializePlugin,
       _localizationsForLocale =
           localizationsForLocale ?? lookupAppLocalizations {
    _backgroundChannel.setMethodCallHandler(_handleBackgroundCall);
  }

  final FlutterLocalNotificationsPlugin _plugin;
  final MethodChannel _backgroundChannel;
  Future<String> Function(Map<Object?, Object?> request)? _onAlarm;
  final Future<void> Function()? _initializePluginOverride;
  final AppLocalizations Function(Locale locale) _localizationsForLocale;
  Future<void>? _initializing;
  final Map<String, Future<void>> _reminderOperations = {};
  void Function(String? payload)? _onTap;
  String? _pendingTapPayload;
  bool _hasPendingTap = false;
  bool _launchDetailsChecked = false;

  AppLocalizations get _strings => _localizationsForLocale(
    resolveReviewReminderLocale(PlatformDispatcher.instance.locale),
  );

  @override
  void setOnReminderTap(void Function(String? payload)? callback) {
    _onTap = callback;
    if (_hasPendingTap && callback != null) {
      _hasPendingTap = false;
      callback(_pendingTapPayload);
      _pendingTapPayload = null;
    }
  }

  @override
  Future<String?> takePendingReminderTap() async {
    if (!_supported) return null;
    await _initialize();
    final nativePayload = await _backgroundChannel.invokeMethod<String?>(
      'takeReminderTap',
    );
    if (nativePayload != null) return nativePayload;
    if (!_launchDetailsChecked) {
      final details = await _plugin.getNotificationAppLaunchDetails();
      _launchDetailsChecked = true;
      if (details?.didNotificationLaunchApp == true && !_hasPendingTap) {
        _pendingTapPayload = details?.notificationResponse?.payload ?? '';
        _hasPendingTap = true;
      }
    }
    if (!_hasPendingTap) return null;
    _hasPendingTap = false;
    final payload = _pendingTapPayload;
    _pendingTapPayload = null;
    return payload;
  }

  void _receiveTap(NotificationResponse response) {
    _receivePayload(response.payload ?? '');
  }

  void _receivePayload(String payload) {
    final callback = _onTap;
    if (callback != null) {
      callback(payload);
    } else {
      _pendingTapPayload = payload;
      _hasPendingTap = true;
    }
  }

  bool get _supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void setOnAlarm(
    Future<String> Function(Map<Object?, Object?> request) callback,
  ) {
    _onAlarm = callback;
  }

  Future<Object?> _handleBackgroundCall(MethodCall call) async {
    if (call.method == 'reminderTap') {
      _receivePayload(call.arguments as String? ?? '');
      return null;
    }
    if (call.method != 'evaluate') return 'stale';
    final callback = _onAlarm;
    if (callback == null) return 'retry';
    return callback(Map<Object?, Object?>.from(call.arguments as Map));
  }

  @override
  String get availabilityMessage {
    final strings = _strings;
    if (_supported) return strings.reviewReminderAvailable;
    if (kIsWeb) return strings.reviewReminderWebUnavailable;
    return switch (defaultTargetPlatform) {
      TargetPlatform.linux => strings.reviewReminderLinuxUnavailable,
      TargetPlatform.windows => strings.reviewReminderWindowsUnavailable,
      TargetPlatform.iOS => strings.reviewReminderIosUnavailable,
      TargetPlatform.macOS => strings.reviewReminderMacosUnavailable,
      _ => strings.reviewReminderUnavailable,
    };
  }

  Future<void> _initialize() async {
    final current = _initializing;
    if (current != null) {
      await current;
      return;
    }
    final attempt = _initializePluginOverride?.call() ?? _initializePlugin();
    _initializing = attempt;
    try {
      await attempt;
    } on Object {
      if (identical(_initializing, attempt)) _initializing = null;
      rethrow;
    }
  }

  Future<void> _initializePlugin() async {
    timezone_data.initializeTimeZones();
    final local = await FlutterTimezone.getLocalTimezone();
    timezone.setLocalLocation(timezone.getLocation(local.identifier));
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: _receiveTap,
    );
  }

  @override
  Future<ReminderPermission> requestPermission() async {
    if (!_supported) return ReminderPermission.unsupported;
    await _initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final notificationGranted = await android?.requestNotificationsPermission();
    if (notificationGranted != true) return ReminderPermission.denied;
    var exactAlarmGranted = await android?.canScheduleExactNotifications();
    if (exactAlarmGranted != true) {
      exactAlarmGranted = await android?.requestExactAlarmsPermission();
    }
    return exactAlarmGranted == true
        ? ReminderPermission.granted
        : ReminderPermission.denied;
  }

  @override
  Future<void> schedule(String profileId, ReviewReminder reminder) async {
    if (!_supported) {
      throw UnsupportedError(availabilityMessage);
    }
    await _withReminderLock(profileId, reminder.id.value, () async {
      await _initialize();
      final store = SharedPreferencesAsync();
      final generationKey = reviewReminderGenerationKey(
        profileId,
        reminder.id.value,
      );
      final generation =
          (int.tryParse(await store.getString(generationKey) ?? '') ?? 0) + 1;
      await store.setString(generationKey, '$generation');
      final fireAt = nextReviewReminderTime(
        now: timezone.TZDateTime.now(timezone.local),
        time: reminder.time,
      );
      await _backgroundChannel.invokeMethod<void>('schedule', {
        'profileId': profileId,
        'reminderId': reminder.id.value,
        'generation': generation,
        'atMillis': fireAt.millisecondsSinceEpoch,
        'hour': reminder.time.hour,
        'minute': reminder.time.minute,
      });
    });
  }

  @override
  Future<void> cancel(String profileId, ReviewReminderId id) async {
    if (!_supported) return;
    await _withReminderLock(profileId, id.value, () async {
      await _initialize();
      final store = SharedPreferencesAsync();
      final key = reviewReminderGenerationKey(profileId, id.value);
      final generation =
          (int.tryParse(await store.getString(key) ?? '') ?? 0) + 1;
      // Invalidate a callback before touching the OS alarm. A firing broadcast
      // racing cancellation will see the newer generation and never post.
      await store.setString(key, '$generation');
      await _plugin.cancel(_stableNotificationId(profileId, id));
      await _backgroundChannel.invokeMethod<void>('cancel', {
        'profileId': profileId,
        'reminderId': id.value,
      });
    });
  }

  @override
  Future<bool> notificationsEnabled() async {
    await _initialize();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.areNotificationsEnabled() == true;
  }

  @override
  Future<bool> showEvaluated({
    required String profileId,
    required ReviewReminder reminder,
    required int generation,
    required int occurrenceAtMillis,
  }) => _withReminderLock(profileId, reminder.id.value, () async {
    await _initialize();
    final store = SharedPreferencesAsync();
    final generationKey = reviewReminderGenerationKey(
      profileId,
      reminder.id.value,
    );
    if (int.tryParse(await store.getString(generationKey) ?? '') !=
        generation) {
      return false;
    }
    final deliveredKey = reviewReminderDeliveredGenerationKey(
      profileId,
      reminder.id.value,
    );
    if ((await store.getString(deliveredKey)) ==
            '$generation:$occurrenceAtMillis' ||
        !await notificationsEnabled()) {
      return false;
    }

    final strings = lookupAppLocalizations(
      resolveReviewReminderLocale(PlatformDispatcher.instance.locale),
    );
    final posted = await _backgroundChannel.invokeMethod<bool>('deliver', {
      'profileId': profileId,
      'reminderId': reminder.id.value,
      'generation': generation,
      'occurrenceAtMillis': occurrenceAtMillis,
      'title': strings.reviewReminderNotificationTitle,
      'body': strings.reviewReminderNotificationBody,
      'channelName': strings.reviewReminderChannelName,
      'channelDescription': strings.reviewReminderChannelDescription,
      'payload': '$profileId:${reminder.id.value}',
    });
    if (posted != true) return false;
    try {
      await store.setString(deliveredKey, '$generation:$occurrenceAtMillis');
    } on Object {
      // The notification is already posted. Retrying could alert twice if the
      // process restarts before the delivery marker can be stored.
    }
    return true;
  });

  Future<T> _withReminderLock<T>(
    String profileId,
    int reminderId,
    Future<T> Function() operation,
  ) async {
    final key = '$profileId:$reminderId';
    final previous = _reminderOperations[key] ?? Future<void>.value();
    final completed = Completer<void>();
    _reminderOperations[key] = completed.future;
    try {
      await previous;
      return await operation();
    } finally {
      completed.complete();
      if (identical(_reminderOperations[key], completed.future)) {
        _reminderOperations.remove(key);
      }
    }
  }

  static int _stableNotificationId(String profileId, ReviewReminderId id) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode('$profileId:${id.value}')) {
      hash = ((hash ^ byte) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
