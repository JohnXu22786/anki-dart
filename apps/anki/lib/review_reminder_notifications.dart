/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';

import 'package:anki_dart/anki_dart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import 'app_contracts.dart';
import 'l10n/app_localizations.dart';
import 'review_reminder_localizations.dart';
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

/// Daily local notifications on Android, iOS, and macOS.
///
/// Linux has no scheduled-notification API in flutter_local_notifications;
/// Windows cannot repeat notifications; Web has no background scheduler here.
final class LocalReviewReminderNotifications
    implements ReviewReminderNotifications, AppReminderTapSource {
  LocalReviewReminderNotifications({
    FlutterLocalNotificationsPlugin? plugin,
    @visibleForTesting Future<void> Function()? initializePlugin,
    @visibleForTesting
    AppLocalizations Function(Locale locale)? localizationsForLocale,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _initializePluginOverride = initializePlugin,
       _localizationsForLocale =
           localizationsForLocale ?? lookupAppLocalizations;

  final FlutterLocalNotificationsPlugin _plugin;
  final Future<void> Function()? _initializePluginOverride;
  final AppLocalizations Function(Locale locale) _localizationsForLocale;
  Future<void>? _initializing;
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
    final callback = _onTap;
    if (callback != null) {
      callback(response.payload ?? '');
    } else {
      _pendingTapPayload = response.payload ?? '';
      _hasPendingTap = true;
    }
  }

  bool get _supported =>
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android ||
        TargetPlatform.iOS ||
        TargetPlatform.macOS => true,
        _ => false,
      };

  @override
  String get availabilityMessage {
    final strings = _strings;
    if (_supported) return strings.reviewReminderAvailable;
    if (kIsWeb) return strings.reviewReminderWebUnavailable;
    return switch (defaultTargetPlatform) {
      TargetPlatform.linux => strings.reviewReminderLinuxUnavailable,
      TargetPlatform.windows => strings.reviewReminderWindowsUnavailable,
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
    final bool? granted = switch (defaultTargetPlatform) {
      TargetPlatform.android =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission(),
      TargetPlatform.iOS =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: false, sound: false),
      TargetPlatform.macOS =>
        await _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: false, sound: false),
      _ => false,
    };
    return granted == false
        ? ReminderPermission.denied
        : ReminderPermission.granted;
  }

  @override
  Future<void> schedule(String profileId, ReviewReminder reminder) async {
    if (!_supported) {
      throw UnsupportedError(availabilityMessage);
    }
    if (reminder.cardTriggerThreshold.threshold > 0 ||
        reminder.onlyNotifyIfNoReviews) {
      throw UnsupportedError(_strings.reviewReminderUnsupportedThreshold);
    }
    final strings = _strings;
    await _initialize();
    final now = timezone.TZDateTime.now(timezone.local);
    final scheduled = nextReviewReminderTime(now: now, time: reminder.time);
    await _plugin.zonedSchedule(
      _notificationId(profileId, reminder.id),
      strings.reviewReminderNotificationTitle,
      strings.reviewReminderNotificationBody,
      scheduled,
      NotificationDetails(
        android: AndroidNotificationDetails(
          'review_reminders',
          strings.reviewReminderChannelName,
          channelDescription: strings.reviewReminderChannelDescription,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
        macOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
      payload: '$profileId:${reminder.id.value}',
    );
  }

  @override
  Future<void> cancel(String profileId, ReviewReminderId id) async {
    if (!_supported) return;
    await _initialize();
    await _plugin.cancel(_notificationId(profileId, id));
  }

  int _notificationId(String profileId, ReviewReminderId id) {
    var hash = 0x811c9dc5;
    for (final byte in utf8.encode('$profileId:${id.value}')) {
      hash = ((hash ^ byte) * 0x01000193) & 0x7fffffff;
    }
    return hash;
  }
}
