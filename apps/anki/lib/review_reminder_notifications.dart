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
import 'package:path_provider/path_provider.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

import 'app_contracts.dart';
import 'reminder_stub.dart' if (dart.library.js_interop) 'reminder_web.dart';
import 'l10n/app_localizations.dart';
import 'review_reminder_localizations.dart';
import 'review_reminder_background.dart';
import 'review_reminder_service.dart';

/// Returns the next local occurrence, preserving wall-clock time across DST.
timezone.TZDateTime nextReviewReminderTime({
  required timezone.TZDateTime now,
  required ReviewReminderTime time,
  bool skipToday = false,
}) {
  var scheduled = timezone.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    time.hour,
    time.minute,
  );
  if (skipToday || !scheduled.isAfter(now)) {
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

// Darwin does not acknowledge delivery while the app is closed. Treat an
// elapsed scheduled occurrence as consumed when switching to foreground rules.
bool appleOccurrenceElapsed(
  DateTime first,
  DateTime now, [
  int? hour,
  int? minute,
]) =>
    !now.isBefore(first) &&
    !now.isBefore(
      DateTime(
        now.year,
        now.month,
        now.day,
        hour ?? first.hour,
        minute ?? first.minute,
      ),
    );

DateTime? latestAppleOccurrence(
  DateTime first,
  DateTime now,
  timezone.Location zone,
  int hour,
  int minute,
) {
  final there = timezone.TZDateTime.from(now, zone);
  for (var offset = 0; offset < 2; offset++) {
    final at = timezone.TZDateTime(
      zone,
      there.year,
      there.month,
      there.day - offset,
      hour,
      minute,
    );
    if (!at.isAfter(now) && !at.isBefore(first)) return at;
  }
  return null;
}

String _localDay(DateTime now) => '${now.year}-${now.month}-${now.day}';

bool _zonesLoaded = false;
void _ensureZones() {
  if (_zonesLoaded) return;
  timezone_data.initializeTimeZones();
  _zonesLoaded = true;
}

bool updateReminderZone(String identifier) {
  _ensureZones();
  if (timezone.local.name == identifier) return false;
  timezone.setLocalLocation(timezone.getLocation(identifier));
  return true;
}

// Android alarms, like calendar notifications, were scheduled against a
// previous local zone. Let the shared resume check reconcile both. A closed
// app may keep the old absolute fire time until the platform wakes it.
Future<String?> refreshScheduledReminderZone() async {
  if (kIsWeb ||
      !{
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform)) {
    return null;
  }
  final local = await FlutterTimezone.getLocalTimezone();
  _ensureZones();
  updateReminderZone(local.identifier);
  return local.identifier;
}

// Darwin extracts only the weekday and clock components. Avoid normalizing
// a permanent repeating trigger to a different hour in a DST gap.
timezone.TZDateTime appleRepeatReference(
  timezone.TZDateTime start,
  int offset,
  ReviewReminderTime time,
) {
  for (var i = 0; i < 4; i++) {
    final at = timezone.TZDateTime(
      start.location,
      start.year,
      start.month,
      start.day + offset + i * 7,
      time.hour,
      time.minute,
    );
    if (at.hour == time.hour &&
        at.minute == time.minute &&
        at.weekday == (start.weekday - 1 + offset) % 7 + 1) {
      return at;
    }
  }
  throw StateError('Unable to resolve local reminder time');
}

/// Android reminders use an AlarmManager callback that evaluates Core state at
/// firing time. Darwin schedules unconditional alerts. Rules requiring a
/// collection are evaluated in the foreground on other platforms.
final class LocalReviewReminderNotifications
    implements
        ReviewReminderNotifications,
        AppReminderTapSource,
        ReminderZoneSource,
        ReminderScheduleReconciliation,
        AndroidReminderSnoozeDelivery {
  @override
  Future<String?> refreshZone() => refreshScheduledReminderZone();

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
    if (!_supported || kIsWeb) return null;
    // The Linux plugin exposes live taps but no cold-launch details.
    // Defer D-Bus initialization until a notification operation needs it.
    if (defaultTargetPlatform == TargetPlatform.linux) {
      return _consumePendingTap();
    }
    await _initialize();
    if (_android) {
      final nativePayload = await _backgroundChannel.invokeMethod<String?>(
        'takeReminderTap',
      );
      if (nativePayload != null) return nativePayload;
    }
    if (!_launchDetailsChecked) {
      final details = await _plugin.getNotificationAppLaunchDetails();
      _launchDetailsChecked = true;
      if (details?.didNotificationLaunchApp == true && !_hasPendingTap) {
        _pendingTapPayload = details?.notificationResponse?.payload ?? '';
        _hasPendingTap = true;
      }
    }
    return _consumePendingTap();
  }

  String? _consumePendingTap() {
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
      kIsWeb || defaultTargetPlatform != TargetPlatform.fuchsia;
  bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get _apple =>
      !kIsWeb &&
      {
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);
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
    if (_android) return strings.reviewReminderAvailable;
    if (kIsWeb && browserUnavailable) {
      return strings.reviewReminderNotificationUnavailable;
    }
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
    if (kIsWeb) return;
    if (_android || _apple) {
      _ensureZones();
      // Cancellation and stale-generation invalidation must also work when
      // the host cannot resolve its local zone. Resolve it in schedule().
    }
    final initialized = await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        linux: LinuxInitializationSettings(defaultActionName: 'Open'),
        windows: WindowsInitializationSettings(
          appName: 'Anki',
          appUserModelId: 'AnkiDart.Review.Reminders',
          guid: 'c2d8f847-8bbb-45b1-ae6e-4dd51b9225aa',
        ),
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
    if (initialized == false) {
      throw StateError(_strings.reviewReminderNotificationUnavailable);
    }
  }

  @override
  Future<ReminderPermission> requestPermission() async {
    if (!_supported) return ReminderPermission.unsupported;
    if (kIsWeb) {
      final granted = await askBrowser();
      return granted == null
          ? ReminderPermission.unsupported
          : granted
          ? ReminderPermission.granted
          : ReminderPermission.denied;
    }
    await _initialize();
    if (_apple) {
      final granted = defaultTargetPlatform == TargetPlatform.iOS
          ? await _plugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, badge: true, sound: true)
          : await _plugin
                .resolvePlatformSpecificImplementation<
                  MacOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted == true
          ? ReminderPermission.granted
          : ReminderPermission.denied;
    }
    if (!_android) return ReminderPermission.granted;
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
  Future<void> schedule(String profileId, ReviewReminder reminder) =>
      _schedule(profileId, reminder, reconcile: false);

  @override
  Future<void> reconcileSchedule(
    String profileId,
    ReviewReminder reminder, {
    required bool unchangedActiveProfile,
  }) => _schedule(
    profileId,
    reminder,
    reconcile: _android && unchangedActiveProfile,
  );

  Future<void> _schedule(
    String profileId,
    ReviewReminder reminder, {
    required bool reconcile,
  }) async {
    if (!_supported) {
      throw UnsupportedError(availabilityMessage);
    }
    await _withReminderLock(profileId, reminder.id.value, () async {
      await _initialize();
      // Keep an existing generation valid if the host cannot identify its zone.
      if (_android || _apple) {
        updateReminderZone((await FlutterTimezone.getLocalTimezone()).identifier);
      }
      final store = SharedPreferencesAsync();
      final generationKey = reviewReminderGenerationKey(
        profileId,
        reminder.id.value,
      );
      final previousGeneration =
          int.tryParse(await store.getString(generationKey) ?? '') ?? 0;
      final generation = previousGeneration + 1;
      await store.setString(generationKey, '$generation');
      if (_apple) {
        // Keep a recurring alarm until a replacement can be registered
        // without repeating today's alert. The foreground timer retries.
        await _consumeAppleSchedule(
          store,
          profileId,
          reminder.id,
          retain: true,
        );
      }
      if (!_android) {
        if (!_apple) return;
        if (needsForegroundReminder(reminder)) {
          await _cancelApple(profileId, reminder.id);
          await store.remove('$generationKey.apple-first');
          return;
        }
      }
      final dayKey =
          '${reviewReminderDeliveredGenerationKey(profileId, reminder.id.value)}.local-day';
      final fireAt = nextReviewReminderTime(
        skipToday: await reminderDayDelivered(
          store,
          dayKey,
          _localDay(DateTime.now()),
        ),
        now: timezone.TZDateTime.now(timezone.local),
        time: reminder.time,
      );
      if (_android) {
        String? support;
        try {
          support = (await getApplicationSupportDirectory()).path;
        } on Object {
          // Do not change the established daily scheduling path if the
          // advisory-only profile store cannot be verified.
        }
        await _backgroundChannel.invokeMethod<void>('schedule', {
          'profileId': profileId,
          'reminderId': reminder.id.value,
          'generation': generation,
          'atMillis': fireAt.millisecondsSinceEpoch,
          'hour': reminder.time.hour,
          'minute': reminder.time.minute,
          'previousGeneration': previousGeneration,
          'snoozeRule': reviewReminderRuleSnapshot(reminder),
          'snoozeReconcile': reconcile,
          'profileSupportDirectory': support,
        });
      } else {
        // Repeating calendar triggers ignore the starting date. Do not
        // promise a tomorrow-only start for a later time today.
        final now = timezone.TZDateTime.now(timezone.local);
        final first = nextReviewReminderTime(now: now, time: reminder.time);
        if (first.isBefore(fireAt)) {
          throw StateError(_strings.reminderRetryAfterTime);
        }
        await _cancelApple(profileId, reminder.id);
        await store.remove('$generationKey.apple-first');
        final mac = defaultTargetPlatform == TargetPlatform.macOS;
        // Version 19.5.0 includes the day of month in macOS .time.
        // Use one weekday trigger per day there instead.
        try {
          for (var i = 0; i < (mac ? 7 : 1); i++) {
            final at = appleRepeatReference(fireAt, i, reminder.time);
            await _plugin.zonedSchedule(
              _stableNotificationId(
                mac ? '$profileId/weekday/${at.weekday}' : profileId,
                reminder.id,
              ),
              _strings.reviewReminderNotificationTitle,
              _strings.reviewReminderNotificationBody,
              at,
              const NotificationDetails(
                iOS: DarwinNotificationDetails(),
                macOS: DarwinNotificationDetails(),
              ),
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              matchDateTimeComponents: mac
                  ? DateTimeComponents.dayOfWeekAndTime
                  : DateTimeComponents.time,
              payload: '$profileId:${reminder.id.value}',
            );
          }
        } catch (_) {
          await _cancelApple(profileId, reminder.id);
          rethrow;
        }
        await store.setString(
          '$generationKey.apple-first',
          '${fireAt.millisecondsSinceEpoch}:${reminder.time.hour}:${reminder.time.minute}:${fireAt.location.name}',
        );
      }
    });
  }

  Future<void> _cancelApple(String profile, ReviewReminderId id) async {
    await _plugin.cancel(_stableNotificationId(profile, id));
    if (defaultTargetPlatform == TargetPlatform.macOS) {
      for (var day = 1; day <= 7; day++) {
        await _plugin.cancel(
          _stableNotificationId('$profile/weekday/$day', id),
        );
      }
    }
  }

  Future<void> _consumeAppleSchedule(
    SharedPreferencesAsync store,
    String profile,
    ReviewReminderId id, {
    bool retain = false,
  }) async {
    final key = '${reviewReminderGenerationKey(profile, id.value)}.apple-first';
    final parts = (await store.getString(key) ?? '').split(':');
    final first = int.tryParse(parts.first);
    if (first == null) return;
    final now = DateTime.now();
    final start = DateTime.fromMillisecondsSinceEpoch(first);
    final zone = parts.length == 4
        ? timezone.timeZoneDatabase.locations[parts.last]
        : null;
    final hour = parts.length >= 3 ? int.tryParse(parts[1]) : null;
    final minute = parts.length >= 3 ? int.tryParse(parts[2]) : null;
    final occurrence = zone != null && hour != null && minute != null
        ? latestAppleOccurrence(start, now, zone, hour, minute)
        : appleOccurrenceElapsed(start, now, hour, minute)
        ? now
        : null;
    if (occurrence != null) {
      final dailyKey =
          '${reviewReminderDeliveredGenerationKey(profile, id.value)}.local-day';
      await recordReminderDay(store, dailyKey, _localDay(occurrence));
      final local = DateTime.fromMillisecondsSinceEpoch(
        occurrence.millisecondsSinceEpoch,
      );
      if (_localDay(local) != _localDay(occurrence)) {
        await recordReminderDay(store, dailyKey, _localDay(local));
      }
    }
    if (!retain) await store.remove(key);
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
      if (_apple) {
        await _cancelApple(profileId, id);
        await _consumeAppleSchedule(store, profileId, id);
      } else if (!kIsWeb) {
        await _plugin.cancel(_stableNotificationId(profileId, id));
      }
      if (_android) {
        await _backgroundChannel.invokeMethod<void>('cancel', {
          'profileId': profileId,
          'reminderId': id.value,
        });
      }
    });
  }

  @override
  Future<bool> notificationsEnabled() async {
    if (kIsWeb) return browserPermission;
    await _initialize();
    if (_apple) {
      final state = defaultTargetPlatform == TargetPlatform.iOS
          ? await _plugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.checkPermissions()
          : await _plugin
                .resolvePlatformSpecificImplementation<
                  MacOSFlutterLocalNotificationsPlugin
                >()
                ?.checkPermissions();
      return state?.isEnabled == true;
    }
    if (!_android) return _supported;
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
    final dailyKey = '$deliveredKey.local-day';
    final occurrence = DateTime.fromMillisecondsSinceEpoch(occurrenceAtMillis);
    final day = '${occurrence.year}-${occurrence.month}-${occurrence.day}';
    if (await reminderDayDelivered(store, dailyKey, day)) return false;
    if (!_android) {
      final id = _stableNotificationId(profileId, reminder.id);
      if (kIsWeb) {
        await postBrowser(
          strings.reviewReminderNotificationTitle,
          strings.reviewReminderNotificationBody,
          '$id',
        );
      } else {
        await _plugin.show(
          id,
          strings.reviewReminderNotificationTitle,
          strings.reviewReminderNotificationBody,
          const NotificationDetails(
            iOS: DarwinNotificationDetails(),
            macOS: DarwinNotificationDetails(),
            linux: LinuxNotificationDetails(),
            windows: WindowsNotificationDetails(),
          ),
          payload: '$profileId:${reminder.id.value}',
        );
      }
    } else {
      final posted = await _backgroundChannel.invokeMethod<bool>('deliver', {
        'profileId': profileId,
        'reminderId': reminder.id.value,
        'generation': generation,
        'occurrenceAtMillis': occurrenceAtMillis,
        'snoozeRule': reviewReminderRuleSnapshot(reminder),
        'title': strings.reviewReminderNotificationTitle,
        'body': strings.reviewReminderNotificationBody,
        'channelName': strings.reviewReminderChannelName,
        'channelDescription': strings.reviewReminderChannelDescription,
        'payload': '$profileId:${reminder.id.value}',
      });
      if (posted != true) return false;
    }
    try {
      await recordReminderDay(store, dailyKey, day);
      await store.setString(deliveredKey, '$generation:$occurrenceAtMillis');
    } on Object {
      // The notification is already posted. Retrying could alert twice if the
      // process restarts before the delivery marker can be stored.
    }
    return true;
  });

  ReminderSnoozeResult _decodeSnooze(String? result) => switch (result) {
    'CURRENT' => ReminderSnoozeResult.current,
    'DELIVERED' => ReminderSnoozeResult.delivered,
    'SKIPPED' => ReminderSnoozeResult.skipped,
    'STALE' => ReminderSnoozeResult.stale,
    'RECONCILE_RETRY' => ReminderSnoozeResult.reconcilePending,
    'PROFILE_UNAVAILABLE' => ReminderSnoozeResult.profileUnavailable,
    'NOT_DUE' => ReminderSnoozeResult.notDue,
    _ => ReminderSnoozeResult.retry,
  };

  bool _validSnoozeRule(
    ReviewReminderSnoozeRequest request,
    ReviewReminder reminder,
  ) =>
      _android &&
      reminder.enabled &&
      reminder.profileID == request.profileId &&
      reminder.id.value == request.reminderId;

  @override
  Future<void> invalidateSnoozeBeforeMutation(
    String profileId,
    ReviewReminderId id,
  ) async {
    if (!_android) return;
    await _withReminderLock(profileId, id.value, () async {
      final invalidated = await _backgroundChannel.invokeMethod<bool>(
        'invalidateSnooze',
        {'profileId': profileId, 'reminderId': id.value},
      );
      if (invalidated != true) {
        throw StateError('Native snooze invalidation was not confirmed');
      }
    });
  }

  @override
  Future<ReminderSnoozeResult> validateSnoozed(
    ReviewReminderSnoozeRequest request,
    ReviewReminder reminder,
    int currentGeneration,
  ) async {
    if (!_validSnoozeRule(request, reminder)) return ReminderSnoozeResult.stale;
    return _decodeSnooze(
      await _backgroundChannel.invokeMethod<String>('validateSnooze', {
        ...request.toMap(),
        'currentGeneration': currentGeneration,
        'snoozeRule': reviewReminderRuleSnapshot(reminder),
      }),
    );
  }

  @override
  Future<ReminderSnoozeResult> showSnoozedEvaluated(
    ReviewReminderSnoozeRequest request,
    ReviewReminder reminder,
    int currentGeneration, {
    required bool Function() ownerCurrent,
  }) => _withReminderLock(request.profileId, request.reminderId, () async {
    if (!_validSnoozeRule(request, reminder)) return ReminderSnoozeResult.stale;
    if (!ownerCurrent()) return ReminderSnoozeResult.retry;
    await _initialize();
    final store = SharedPreferencesAsync();
    final current = int.tryParse(
      await store.getString(
            reviewReminderGenerationKey(request.profileId, request.reminderId),
          ) ??
          '',
    );
    if (current == null) return ReminderSnoozeResult.stale;
    if (current != currentGeneration || current != request.generation) {
      // A reconciliation may have advanced Dart before the native durable
      // generation. Ask the exact native token, never fall back to daily.
      final result = await validateSnoozed(request, reminder, current);
      return result == ReminderSnoozeResult.current
          ? ReminderSnoozeResult.reconcilePending
          : result;
    }
    if (!await notificationsEnabled()) return ReminderSnoozeResult.skipped;
    final strings = lookupAppLocalizations(
      resolveReviewReminderLocale(PlatformDispatcher.instance.locale),
    );
    // These native one-shot calls never read/write day or delivered markers.
    // The actual collection owner must still match after the awaited checks.
    if (!ownerCurrent()) return ReminderSnoozeResult.retry;
    return _decodeSnooze(
      await _backgroundChannel.invokeMethod<String>('deliverSnoozed', {
        ...request.toMap(),
        'currentGeneration': current,
        'snoozeRule': reviewReminderRuleSnapshot(reminder),
        'title': strings.reviewReminderNotificationTitle,
        'body': strings.reviewReminderNotificationBody,
        'channelName': strings.reviewReminderChannelName,
        'channelDescription': strings.reviewReminderChannelDescription,
        'payload': '${request.profileId}:${request.reminderId}',
      }),
    );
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
