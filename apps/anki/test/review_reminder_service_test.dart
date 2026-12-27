/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';

import 'package:anki_dart/anki_dart.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/review_reminder_service.dart';
import 'package:anki_app/review_reminder_background.dart'
    show reviewReminderGenerationKey, needsForegroundReminder;
import 'package:anki_app/review_reminder_localizations.dart';
import 'package:anki_app/review_reminder_notifications.dart'
    show
        appleOccurrenceElapsed,
        latestAppleOccurrence,
        appleRepeatReference,
        updateReminderZone,
        LocalReviewReminderNotifications,
        nextReviewReminderTime;
import 'package:anki_app/review_reminders_screen.dart';
import 'package:anki_app/shared_profile_runtime.dart'
    show AppKeyValueStore, SharedProfileRuntime;
import 'package:anki_app/app.dart'
    show AppConfig, AppRouter, AppServices, CollectionRuntime;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show CollectionSqliteDriver;
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show
        AndroidFlutterLocalNotificationsPlugin,
        FlutterLocalNotificationsPlugin,
        NotificationDetails;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  late _MemoryStore store;
  late _FakeNotifications notifications;
  late ReviewReminderService service;
  const profile = ProfileId('p_one');
  const otherProfile = ProfileId('p_two');

  setUp(() {
    store = _MemoryStore();
    notifications = _FakeNotifications();
    service = ReviewReminderService(store, notifications);
  });

  test(
    'Android rule fingerprint contains all exact stable equality fields',
    () {
      final reminder = ReviewReminder.createReviewReminder(
        id: ReviewReminderId(12),
        time: ReviewReminderTime(hour: 8, minute: 15),
        latestNotifTime: BigInt.from(7),
        scope: DeckSpecificReminderScope(BigInt.parse('9007199254740993')),
        cardTriggerThreshold: ReviewReminderCardTriggerThreshold(2),
        profileID: profile.value,
        onlyNotifyIfNoReviews: true,
      );
      final wire = reviewReminderRuleSnapshot(reminder);
      expect(jsonDecode(wire), [
        1,
        profile.value,
        12,
        'deck',
        '9007199254740993',
        8,
        15,
        2,
        true,
        '7',
        true,
      ]);
      reminder.enabled = false;
      expect(reviewReminderRuleSnapshot(reminder), isNot(wire));
      reminder.enabled = true;
      expect(reviewReminderRuleSnapshot(reminder), wire);
      reminder.updateLatestNotifTime(currentTimestamp: BigInt.from(8));
      expect(reviewReminderRuleSnapshot(reminder), isNot(wire));
    },
  );

  test(
    'only exact same active startup passes snooze reconciliation mode',
    () async {
      final adapter = _ReconcileNotifications();
      final real = ReviewReminderService(store, adapter);
      final first = _reminder(profile, 5, const GlobalReminderScope());
      final second = _reminder(otherProfile, 5, const GlobalReminderScope());
      await real.save(profile, first);
      await real.save(otherProfile, second);
      expect(adapter.reconciliations, isEmpty);
      await real.reconcileProfileChange(
        previousProfile: null,
        activeProfile: profile,
      );
      expect(adapter.reconciliations, [(profile.value, false)]);
      final restarted = ReviewReminderService(store, adapter);
      await restarted.reconcileProfileChange(
        previousProfile: null,
        activeProfile: profile,
      );
      expect(adapter.reconciliations.last, (profile.value, true));
      await restarted.save(profile, first);
      expect(adapter.reconciliations, hasLength(2));
      await restarted.reconcileProfileChange(
        previousProfile: profile,
        activeProfile: otherProfile,
      );
      expect(adapter.reconciliations.last, (otherProfile.value, false));
      await restarted.reconcileProfileChange(
        previousProfile: otherProfile,
        activeProfile: profile,
      );
      expect(adapter.reconciliations.last, (profile.value, false));
    },
  );

  testWidgets('Android resume observes a changed scheduling zone', (tester) async {
    const channel = MethodChannel('flutter_timezone');
    final messenger = tester.binding.defaultBinaryMessenger;
    var zone = 'America/New_York';
    messenger.setMockMethodCallHandler(channel, (call) async => zone);
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      updateReminderZone('UTC');
    });
    final native = ReviewReminderService(store, LocalReviewReminderNotifications());
    for (final name in ['America/New_York', 'America/Havana', 'America/Denver', 'America/Phoenix']) {
      zone = name;
      expect(await native.refreshZone(), name);
      expect(timezone.local.name, name);
    }
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  test(
    'startup detects revoked delivery without replacing a live alarm on retry',
    () async {
      final reminder = _reminder(profile, 6, const GlobalReminderScope());
      notifications.permission = ReminderPermission.denied;
      await service.save(profile, reminder);
      notifications.deliveryEnabled = false;
      final restarted = ReviewReminderService(store, notifications);
      await restarted.reconcileProfileChange(
        previousProfile: null,
        activeProfile: profile,
      );
      expect(restarted.needsScheduling(profile, reminder), isTrue);
      notifications.deliveryEnabled = true;
      notifications.permission = ReminderPermission.granted;
      await restarted.retryPermission(profile);
      expect(restarted.needsScheduling(profile, reminder), isFalse);
      expect(notifications.scheduled, hasLength(1));
    },
  );

  test('persists global and deck reminders separately per profile', () async {
    await service.save(
      profile,
      _reminder(profile, 1, const GlobalReminderScope()),
    );
    await service.save(
      profile,
      _reminder(profile, 2, DeckSpecificReminderScope(BigInt.from(7))),
    );
    await service.save(
      otherProfile,
      _reminder(otherProfile, 1, const GlobalReminderScope()),
    );

    final profileReminders = await service.load(profile);
    expect(profileReminders.map((r) => r.scope).toSet(), {
      const GlobalReminderScope(),
      DeckSpecificReminderScope(BigInt.from(7)),
    });
    expect(await service.load(otherProfile), hasLength(1));
    expect(store.values.keys, contains('anki.review-reminders.p_one.deck_7'));
  });

  test('updates same reminder without duplicate entries and cancels before reschedule', () async {
    final first = _reminder(
      profile,
      4,
      DeckSpecificReminderScope(BigInt.from(2)),
    );
    await service.save(profile, first);
    final changed = ReviewReminder.createReviewReminder(
      id: first.id,
      time: ReviewReminderTime(hour: 21, minute: 5),
      scope: first.scope,
      latestNotifTime: BigInt.zero,
      profileID: profile.value,
    );
    await service.save(profile, changed);

    expect(await service.load(profile), hasLength(1));
    expect(notifications.scheduled, hasLength(2));
    expect(notifications.cancelled, hasLength(2));
    expect(notifications.events, [
      'cancel:4',
      'schedule:4',
      'cancel:4',
      'schedule:4',
    ]);
  });

  test(
    'disable and delete cancel pending operating-system notifications',
    () async {
      final reminder = _reminder(profile, 5, const GlobalReminderScope());
      await service.save(profile, reminder);
      final disabled = ReviewReminder.createReviewReminder(
        id: reminder.id,
        time: reminder.time,
        scope: reminder.scope,
        enabled: false,
        latestNotifTime: BigInt.zero,
        profileID: profile.value,
      );
      await service.save(profile, disabled);
      expect(notifications.cancelled, hasLength(2));
      await service.delete(profile, disabled);
      expect(notifications.cancelled, hasLength(3));
      expect(await service.load(profile), isEmpty);
    },
  );

  test(
    'failed cancellation leaves reminder stored so deletion can retry',
    () async {
      final reminder = _reminder(profile, 12, const GlobalReminderScope());
      await service.save(profile, reminder);
      notifications.failCancel = true;

      await expectLater(
        service.delete(profile, reminder),
        throwsA(isA<ReminderSchedulingException>()),
      );
      expect(await service.load(profile), hasLength(1));

      notifications.failCancel = false;
      await service.delete(profile, reminder);
      expect(await service.load(profile), isEmpty);
      expect(notifications.cancelled, hasLength(2));
    },
  );

  test(
    'failed delete persistence restores an enabled reminder alarm',
    () async {
      final reminder = _reminder(profile, 33, const GlobalReminderScope());
      await service.save(profile, reminder);
      notifications.cancelled.clear();
      store.failWriteKey = 'anki.review-reminders.${profile.value}.app_wide';

      await expectLater(
        service.delete(profile, reminder),
        throwsA(isA<ReminderPersistenceException>()),
      );

      expect(await service.load(profile), [reminder]);
      expect(notifications.cancelled, [reminder.id]);
      expect(notifications.scheduled, [reminder, reminder]);
    },
  );

  test('delete cannot apply a reminder object from another profile', () async {
    final source = _reminder(profile, 36, const GlobalReminderScope());
    final target = _reminder(otherProfile, 36, const GlobalReminderScope());
    await service.save(profile, source);
    await service.save(otherProfile, target);
    notifications.cancelled.clear();

    expect(() => service.delete(otherProfile, source), throwsArgumentError);

    expect(await service.load(profile), [source]);
    expect(await service.load(otherProfile), [target]);
    expect(notifications.cancelled, isEmpty);
  });

  test(
    'permission denial saves configuration and a later retry schedules it',
    () async {
      notifications.permission = ReminderPermission.denied;
      final reminder = _reminder(profile, 6, const GlobalReminderScope());
      expect(await service.save(profile, reminder), ReminderPermission.denied);
      expect(await service.load(profile), hasLength(1));
      expect(notifications.scheduled, isEmpty);

      notifications.permission = ReminderPermission.granted;
      expect(await service.save(profile, reminder), ReminderPermission.granted);
      expect(notifications.scheduled, hasLength(1));
    },
  );

  test('schema v1 data migrates when loaded', () async {
    final legacy = ReviewReminderSchemaV1(
      id: ReviewReminderId(8),
      time: ReviewReminderTime(hour: 8, minute: 30),
      cardTriggerThreshold: ReviewReminderCardTriggerThreshold.zero,
      scope: const GlobalReminderScope(),
      enabled: true,
      profileID: profile.value,
    );
    final envelope = StoredReviewReminderGroup(
      version: ReviewReminderSchemaVersion(1),
      remindersMapJson: ReviewReminderSchemaV1MapCodec.encode({
        legacy.id: legacy,
      }),
    );
    await store.write(
      'anki.review-reminders.p_one.app_wide',
      envelope.serializeToString(),
    );

    final result = await service.load(profile);
    expect(result.single.id, ReviewReminderId(0));
    expect(result.single.onlyNotifyIfNoReviews, isFalse);
  });

  test('migration load serializes before concurrent saves', () async {
    final legacy = ReviewReminderSchemaV2(
      id: ReviewReminderId(34),
      time: ReviewReminderTime(hour: 9, minute: 15),
      cardTriggerThreshold: ReviewReminderCardTriggerThreshold.zero,
      scope: const GlobalReminderScope(),
      enabled: true,
      profileID: profile.value,
      onlyNotifyIfNoReviews: false,
    );
    await store.write(
      'anki.review-reminders.${profile.value}.app_wide',
      StoredReviewReminderGroup(
        version: ReviewReminderSchemaVersion(2),
        remindersMapJson: ReviewReminderSchemaV2MapCodec.encode({
          legacy.id: legacy,
        }),
      ).serializeToString(),
    );
    store.pauseWriteKey = 'anki.review-reminders.${profile.value}.app_wide';
    store.pausedWrite = Completer<void>();
    store.resumeWrite = Completer<void>();

    final load = service.load(profile);
    await store.pausedWrite!.future;
    final save = service.save(
      profile,
      _reminder(profile, 35, const GlobalReminderScope()),
    );
    store.resumeWrite!.complete();
    await Future.wait([load, save]);

    expect((await service.load(profile)).map((item) => item.id).toSet(), {
      ReviewReminderId(0),
      ReviewReminderId(35),
    });
  });

  test('schema migration allocates IDs across all profile scopes', () async {
    final legacy = ReviewReminderSchemaV2(
      id: ReviewReminderId(0),
      time: ReviewReminderTime(hour: 8, minute: 30),
      cardTriggerThreshold: ReviewReminderCardTriggerThreshold.zero,
      scope: const GlobalReminderScope(),
      enabled: true,
      profileID: profile.value,
      onlyNotifyIfNoReviews: false,
    );
    final current = ReviewReminder.createReviewReminder(
      id: ReviewReminderId(1),
      time: ReviewReminderTime(hour: 9, minute: 0),
      scope: DeckSpecificReminderScope(BigInt.from(7)),
      latestNotifTime: BigInt.zero,
      profileID: profile.value,
    );
    await store.write(
      'anki.review-reminders.p_one.app_wide',
      StoredReviewReminderGroup(
        version: ReviewReminderSchemaVersion(2),
        remindersMapJson: ReviewReminderSchemaV2MapCodec.encode({
          legacy.id: legacy,
        }),
      ).serializeToString(),
    );
    await store.write('anki.review-reminders.p_one.scopes', 'deck_7');
    await store.write(
      'anki.review-reminders.p_one.deck_7',
      StoredReviewReminderGroup(
        version: ReviewReminderSchemaVersion(3),
        remindersMapJson: ReviewReminderGroup.fromPairs([
          MapEntry(current.id, current),
        ]).serializeToString(),
      ).serializeToString(),
    );

    final loaded = await service.load(profile);
    expect(loaded.map((reminder) => reminder.id.value).toSet(), {1, 2});
    expect(
      loaded
          .singleWhere((reminder) => reminder.scope is GlobalReminderScope)
          .id,
      ReviewReminderId(2),
    );
  });

  test(
    'adapter failures surface while preserving saved reminders for retry',
    () async {
      notifications.failSchedule = true;
      final reminder = _reminder(profile, 9, const GlobalReminderScope());
      await expectLater(
        service.save(profile, reminder),
        throwsA(isA<ReminderSchedulingException>()),
      );
      notifications.failSchedule = false;
      expect(await service.load(profile), hasLength(1));
      await service.save(profile, reminder);
      expect(notifications.scheduled, hasLength(1));
    },
  );

  test('switching reminder modes accounts for the previous occurrence', () {
    expect(
      appleOccurrenceElapsed(DateTime(2026, 3, 5, 9), DateTime(2026, 3, 7, 10)),
      isTrue,
    );
    expect(
      appleOccurrenceElapsed(DateTime(2026, 3, 5, 9), DateTime(2026, 3, 7, 8)),
      isFalse,
    );
    final now = timezone.TZDateTime.utc(2026, 3, 7, 10);
    expect(
      nextReviewReminderTime(
        now: now,
        time: ReviewReminderTime(hour: 11, minute: 0),
        skipToday: true,
      ).day,
      8,
    );
  });

  test('resume refreshes a changed time zone only once', () {
    timezone_data.initializeTimeZones();
    final old = timezone.local;
    addTearDown(() => timezone.setLocalLocation(old));
    updateReminderZone('America/New_York');
    expect(updateReminderZone('Asia/Shanghai'), isTrue);
    expect(updateReminderZone('Asia/Shanghai'), isFalse);
    expect(timezone.local.name, 'Asia/Shanghai');
    expect(updateReminderZone('UTC'), isTrue);
    expect(updateReminderZone('UTC'), isFalse);
  });
  test('next local alarm keeps its wall-clock time over daylight saving', () {
    timezone_data.initializeTimeZones();
    final location = timezone.getLocation('America/New_York');
    final now = timezone.TZDateTime(location, 2026, 3, 7, 22);
    final chicago = timezone.getLocation('America/Chicago');
    final arrival = timezone.TZDateTime(chicago, 2026, 3, 7, 8, 15);
    final first = timezone.TZDateTime(location, 2026, 3, 6, 9);
    expect(
      latestAppleOccurrence(first, arrival, location, 9, 0),
      timezone.TZDateTime(location, 2026, 3, 7, 9),
    );

    final reference = appleRepeatReference(
      now,
      1,
      ReviewReminderTime(hour: 2, minute: 30),
    );
    expect(reference.weekday, DateTime.sunday);
    expect(reference.hour, 2);
    expect(reference.minute, 30);
    expect(
      appleOccurrenceElapsed(
        DateTime(2026, 3, 8, 3, 30),
        DateTime(2026, 3, 9, 3),
        2,
        30,
      ),
      isTrue,
    );
    final scheduled = nextReviewReminderTime(
      now: now,
      time: ReviewReminderTime(hour: 9, minute: 0),
    );

    expect(scheduled.year, 2026);
    expect(scheduled.month, 3);
    expect(scheduled.day, 8);
    expect(scheduled.hour, 9);
    expect(scheduled.minute, 0);
  });

  test(
    'Android permission requests initialize and ask the notification plugin',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const pluginChannel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pluginChannel, (call) async {
            if (call.method == 'requestNotificationsPermission' ||
                call.method == 'canScheduleExactNotifications') {
              return true;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(pluginChannel, null),
      );
      var initializationAttempts = 0;
      final adapter = LocalReviewReminderNotifications(
        initializePlugin: () async {
          initializationAttempts++;
          if (initializationAttempts == 1) {
            throw StateError('transient init error');
          }
        },
      );

      await expectLater(adapter.requestPermission(), throwsStateError);
      expect(await adapter.requestPermission(), ReminderPermission.granted);
      expect(initializationAttempts, 2);
    },
  );

  test(
    'notification adapter localizes platform availability and errors',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final seenLocales = <Locale>[];
      final adapter = LocalReviewReminderNotifications(
        initializePlugin: () async => throw StateError('must not initialize'),
        localizationsForLocale: (locale) {
          seenLocales.add(locale);
          return _LocalizedReminderStrings();
        },
      );
      final strings = _LocalizedReminderStrings();

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(adapter.availabilityMessage, strings.reviewReminderAvailable);
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(
        adapter.availabilityMessage,
        strings.reviewReminderLinuxUnavailable,
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(
        adapter.availabilityMessage,
        strings.reviewReminderWindowsUnavailable,
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(adapter.availabilityMessage, strings.reviewReminderIosUnavailable);
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(
        adapter.availabilityMessage,
        strings.reviewReminderMacosUnavailable,
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
      expect(adapter.availabilityMessage, strings.reviewReminderUnavailable);
      debugDefaultTargetPlatformOverride = null;
      expect(seenLocales, isNotEmpty);
      expect(
        seenLocales,
        everyElement(
          resolveReviewReminderLocale(
            WidgetsBinding.instance.platformDispatcher.locale,
          ),
        ),
      );

      debugDefaultTargetPlatformOverride = null;
    },
  );

  test(
    'unsupported firing evaluation persists reminder and cancels stale alert',
    () async {
      notifications.permission = ReminderPermission.unsupported;
      final reminder = _reminder(
        profile,
        93,
        const GlobalReminderScope(),
        threshold: 2,
      );

      expect(
        await service.save(profile, reminder),
        ReminderPermission.unsupported,
      );
      expect(await service.load(profile), [reminder]);
      expect(notifications.cancelled, [reminder.id]);
      expect(notifications.scheduled, isEmpty);
      expect(notifications.events, ['cancel:93']);
    },
  );

  test('unsupported device locale falls back to the app catalog', () {
    const unsupportedLocale = Locale('zz');

    expect(
      resolveReviewReminderLocale(unsupportedLocale),
      AppLocalizations.supportedLocales.first,
    );
    expect(
      reviewReminderLocalizationsFor(unsupportedLocale).localeName,
      AppLocalizations.supportedLocales.first.languageCode,
    );
  });

  test(
    'Darwin checks conditional rules in foreground and schedules simple rules',
    () {
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      for (final os in [TargetPlatform.iOS, TargetPlatform.macOS]) {
        debugDefaultTargetPlatformOverride = os;
        expect(
          needsForegroundReminder(
            _reminder(profile, 3, const GlobalReminderScope()),
          ),
          isFalse,
        );
        expect(
          needsForegroundReminder(
            _reminder(profile, 3, const GlobalReminderScope(), threshold: 1),
          ),
          isTrue,
        );
        expect(
          needsForegroundReminder(
            _reminder(profile, 3, DeckSpecificReminderScope(BigInt.one)),
          ),
          isTrue,
        );
      }
    },
  );
  test(
    'foreground delivery deduplicates by day and profile across generations',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final plugin = _PostingPlugin();
      final adapter = LocalReviewReminderNotifications(
        plugin: plugin,
        initializePlugin: () async {},
      );
      Future<bool> deliver(ProfileId p, int day, int generation) async {
        final reminder = _reminder(p, 5, const GlobalReminderScope());
        await adapter.schedule(p.value, reminder);
        return adapter.showEvaluated(
          profileId: p.value,
          reminder: reminder,
          generation: generation,
          occurrenceAtMillis: DateTime(
            2026,
            7,
            day,
            9,
            15,
          ).millisecondsSinceEpoch,
        );
      }

      expect(await deliver(profile, 1, 1), isTrue);
      expect(await deliver(profile, 1, 2), isFalse);
      expect(await deliver(otherProfile, 1, 1), isTrue);
      expect(await deliver(profile, 2, 3), isTrue);
      expect(await deliver(profile, 1, 4), isFalse);
      expect(await deliver(profile, 2, 5), isFalse);
      expect(plugin.posts, 3);
    },
  );
  test(
    'Android schedule creates an evaluator alarm with a generation',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const backgroundChannel = MethodChannel(
        'net.anki/review_reminders_background',
      );
      const timezoneChannel = MethodChannel('flutter_timezone');
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(backgroundChannel, (call) async {
        calls.add(call);
        return null;
      });
      messenger.setMockMethodCallHandler(
        timezoneChannel,
        (call) async => 'UTC',
      );
      addTearDown(() {
        messenger.setMockMethodCallHandler(backgroundChannel, null);
        messenger.setMockMethodCallHandler(timezoneChannel, null);
      });
      final adapter = LocalReviewReminderNotifications(
        initializePlugin: () async {},
        backgroundChannel: backgroundChannel,
      );

      updateReminderZone("Asia/Shanghai");
      await adapter.schedule(
        profile.value,
        _reminder(profile, 91, const GlobalReminderScope()),
      );
      expect(calls.map((call) => call.method), ['schedule']);
      expect(timezone.local.name, 'UTC');
      expect(calls.single.arguments, containsPair('profileId', profile.value));
      expect(calls.single.arguments, containsPair('reminderId', 91));
      expect(calls.single.arguments, containsPair('generation', 1));
      messenger.setMockMethodCallHandler(timezoneChannel, (call) async {
        throw PlatformException(code: 'zone-unavailable');
      });
      await expectLater(
        adapter.schedule(profile.value, _reminder(profile, 91, const GlobalReminderScope())),
        throwsA(isA<PlatformException>()),
      );
      expect(calls, hasLength(1));
      expect(await SharedPreferencesAsync().getString(
        reviewReminderGenerationKey(profile.value, 91),
      ), '1');
      expect(calls.single.arguments, containsPair('hour', 9));
      expect(calls.single.arguments, containsPair('minute', 15));
      expect(calls.single.arguments, contains('atMillis'));
    },
  );

  test('Android snooze adapter never writes daily markers or falls back on reconciliation', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final previous = SharedPreferencesAsyncPlatform.instance;
    final generationKey = reviewReminderGenerationKey(profile.value, 93);
    final deliveredKey =
        'anki.review-reminders.${profile.value}.93.delivered-generation';
    final dayKey = '$deliveredKey.local-day';
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          generationKey: '4',
          deliveredKey: '4:123456',
          dayKey: '2026-12-27',
        });
    const background = MethodChannel('net.anki/review_reminders_background');
    const plugin = MethodChannel('dexterous.com/flutter/local_notifications');
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      plugin,
      (call) async => call.method == 'areNotificationsEnabled' ? true : null,
    );
    messenger.setMockMethodCallHandler(background, (call) async {
      calls.add(call);
      final args = call.arguments as Map;
      if (call.method == 'validateSnooze') {
        return args['currentGeneration'] == 4 ? 'CURRENT' : 'RECONCILE_RETRY';
      }
      if (call.method == 'deliverSnoozed') return 'DELIVERED';
      if (call.method == 'invalidateSnooze') return true;
      throw StateError('Unexpected daily delivery or scheduling');
    });
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      SharedPreferencesAsyncPlatform.instance = previous;
      messenger.setMockMethodCallHandler(plugin, null);
      messenger.setMockMethodCallHandler(background, null);
    });
    final adapter = LocalReviewReminderNotifications(
      initializePlugin: () async {},
      backgroundChannel: background,
    );
    final rule = _reminder(profile, 93, const GlobalReminderScope());
    final request = ReviewReminderSnoozeRequest.parse({
      'profileId': profile.value,
      'reminderId': 93,
      'generation': 4,
      'occurrenceAtMillis': 123456,
      'snoozeToken': '00000000-0000-4000-8000-000000000001',
      'snoozeAttempt': 0,
      'snoozeDueAtMillis': 123456,
      'snoozeOriginalDueAtMillis': 123456,
    })!;
    expect(
      await adapter.validateSnoozed(request, rule, 4),
      ReminderSnoozeResult.current,
    );
    expect(
      await adapter.showSnoozedEvaluated(
        request,
        rule,
        4,
        ownerCurrent: () => true,
      ),
      ReminderSnoozeResult.delivered,
    );
    expect(calls.map((call) => call.method), [
      'validateSnooze',
      'deliverSnoozed',
    ]);
    expect(
      calls.last.arguments,
      containsPair('snoozeRule', reviewReminderRuleSnapshot(rule)),
    );
    expect(calls.last.arguments, containsPair('snoozeToken', request.token));
    final preferences = SharedPreferencesAsync();
    expect(await preferences.getString(deliveredKey), '4:123456');
    expect(await preferences.getString(dayKey), '2026-12-27');
    await preferences.setString(generationKey, '5');
    expect(
      await adapter.showSnoozedEvaluated(
        request,
        rule,
        4,
        ownerCurrent: () => true,
      ),
      ReminderSnoozeResult.reconcilePending,
    );
    expect(calls.last.method, 'validateSnooze');
    expect(calls.last.arguments, containsPair('currentGeneration', 5));
    expect(
      calls.where((call) => call.method == 'deliverSnoozed'),
      hasLength(1),
    );
    expect(await preferences.getString(deliveredKey), '4:123456');
    expect(await preferences.getString(dayKey), '2026-12-27');
    await adapter.invalidateSnoozeBeforeMutation(profile.value, rule.id);
    expect(calls.last.method, 'invalidateSnooze');
    expect(calls.last.arguments, {
      'profileId': profile.value,
      'reminderId': 93,
    });
    expect(await preferences.getString(generationKey), '5');
    expect(await preferences.getString(deliveredKey), '4:123456');
    expect(await preferences.getString(dayKey), '2026-12-27');
    expect(
      await adapter.showSnoozedEvaluated(
        request,
        rule,
        5,
        ownerCurrent: () => false,
      ),
      ReminderSnoozeResult.retry,
    );
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(
      await adapter.validateSnoozed(request, rule, 5),
      ReminderSnoozeResult.stale,
    );
    expect(
      await adapter.showSnoozedEvaluated(
        request,
        rule,
        5,
        ownerCurrent: () => true,
      ),
      ReminderSnoozeResult.stale,
    );
    expect(calls, hasLength(4));
  });

  test(
    'eligible Android delivery uses the existing reminder tap route',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      const pluginChannel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      const timezoneChannel = MethodChannel('flutter_timezone');
      final calls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(pluginChannel, (call) async {
        calls.add(call);
        return call.method == 'initialize' ||
                call.method == 'areNotificationsEnabled'
            ? true
            : null;
      });
      messenger.setMockMethodCallHandler(
        timezoneChannel,
        (call) async => 'UTC',
      );
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        messenger.setMockMethodCallHandler(pluginChannel, null);
        messenger.setMockMethodCallHandler(timezoneChannel, null);
      });

      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            reviewReminderGenerationKey(profile.value, 93): '4',
          });
      final backgroundCalls = <MethodCall>[];
      final postResults = <bool>[false, true, true];
      const backgroundChannel = MethodChannel(
        'net.anki/review_reminders_background',
      );
      messenger.setMockMethodCallHandler(backgroundChannel, (call) async {
        backgroundCalls.add(call);
        return postResults.removeAt(0);
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(backgroundChannel, null),
      );
      final adapter = LocalReviewReminderNotifications(
        initializePlugin: () async {},
        backgroundChannel: backgroundChannel,
      );
      final reminder = _reminder(profile, 93, const GlobalReminderScope());
      expect(
        await adapter.showEvaluated(
          profileId: profile.value,
          reminder: reminder,
          generation: 4,
          occurrenceAtMillis: 123456,
        ),
        isFalse,
      );
      final delivered = await adapter.showEvaluated(
        profileId: profile.value,
        reminder: reminder,
        generation: 4,
        occurrenceAtMillis: 123456,
      );

      expect(delivered, isTrue);
      expect(backgroundCalls.map((call) => call.method), [
        'deliver',
        'deliver',
      ]);
      expect(
        backgroundCalls.last.arguments,
        containsPair('title', 'Review time'),
      );
      expect(
        backgroundCalls.last.arguments,
        containsPair('body', 'Open Anki to review your cards.'),
      );
      expect(
        backgroundCalls.last.arguments,
        containsPair('payload', '${profile.value}:93'),
      );
      expect(
        backgroundCalls.last.arguments,
        containsPair('occurrenceAtMillis', 123456),
      );
      expect(
        calls.any((call) => call.method == 'areNotificationsEnabled'),
        isTrue,
      );
      expect(calls.any((call) => call.method == 'show'), isFalse);
      expect(
        await adapter.showEvaluated(
          profileId: profile.value,
          reminder: reminder,
          generation: 4,
          occurrenceAtMillis: 123456,
        ),
        isFalse,
      );
      expect(
        await adapter.showEvaluated(
          profileId: profile.value,
          reminder: reminder,
          generation: 4,
          occurrenceAtMillis: 123457,
        ),
        isFalse,
      );
      expect(
        await adapter.showEvaluated(
          profileId: profile.value,
          reminder: reminder,
          generation: 4,
          occurrenceAtMillis: 123457 + 86400000,
        ),
        isTrue,
      );
      expect(backgroundCalls, hasLength(3));
    },
  );

  testWidgets('permission retry errors keep an actionable retry state', (
    tester,
  ) async {
    notifications.permission = ReminderPermission.denied;
    await tester.pumpWidget(
      _reminderApp(
        ReviewRemindersScreen(
          profileId: profile,
          deckId: BigInt.from(4),
          service: service,
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final strings = _screenStrings(tester);
    await tester.tap(find.text(strings.addDeckReminder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.save).last);
    await tester.pumpAndSettle();
    expect(find.text(strings.reminderSavedPermissionDenied), findsOneWidget);
    expect(find.text(strings.retryNotificationPermission), findsOneWidget);

    notifications.failPermission = true;
    await tester.tap(find.text(strings.retryNotificationPermission));
    await tester.pumpAndSettle();

    expect(
      find.text(
        strings.retryNotificationPermissionFailed(
          'Bad state: permission adapter failure',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text(strings.retryNotificationPermission), findsOneWidget);

    final firstReminder = (await service.load(profile)).single;
    final secondId = await service.allocateId(profile);
    final secondReminder = _reminder(
      profile,
      secondId.value,
      const GlobalReminderScope(),
    );
    notifications.failPermission = false;
    notifications.permission = ReminderPermission.denied;
    await service.save(profile, secondReminder);

    notifications.failPermission = false;
    notifications.permission = ReminderPermission.granted;
    notifications.failScheduleId = firstReminder.id;
    await tester.tap(find.text(strings.retryNotificationPermission));
    await tester.pumpAndSettle();

    expect(
      find.text(
        strings.reminderSchedulingFailed(
          'Could not update review reminder notification: Bad state: adapter failure',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text(strings.retryNotificationPermission), findsOneWidget);
    expect(notifications.scheduled, contains(secondReminder));

    notifications.failScheduleId = null;
    await tester.tap(find.text(strings.retryNotificationPermission));
    await tester.pumpAndSettle();

    expect(notifications.scheduled, contains(firstReminder));
    expect(find.text(strings.reminderSavedScheduled), findsOneWidget);
    expect(find.text(strings.retryNotificationPermission), findsNothing);

    // A delayed callback for the other reminder must retain its generation.
    notifications.scheduled.clear();
    final firstSwitch = find.bySemanticsLabel(
      strings.enableReminderAtTime('09:00'),
    );
    await tester.tap(firstSwitch);
    await tester.pumpAndSettle();
    expect(find.text(strings.reminderSavedDisabled), findsOneWidget);
    await tester.tap(firstSwitch);
    await tester.pumpAndSettle();
    expect(find.text(strings.reminderSavedScheduled), findsOneWidget);

    expect(notifications.scheduled.map((item) => item.id), [firstReminder.id]);
    notifications.permission = ReminderPermission.denied;
    await tester.tap(firstSwitch);
    await tester.pumpAndSettle();
    await tester.tap(firstSwitch);
    await tester.pumpAndSettle();
    expect(find.text(strings.retryNotificationPermission), findsOneWidget);
    // Granting through a different toggle also recovers the pending alarm.
    final secondSwitch = find.bySemanticsLabel(
      strings.enableReminderAtTime('09:15'),
    );
    await tester.tap(secondSwitch);
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      _reminderApp(
        ReviewRemindersScreen(
          profileId: profile,
          deckId: BigInt.from(4),
          service: service,
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(strings.retryNotificationPermission), findsOneWidget);
    await tester.tap(find.text(strings.retryNotificationPermission));
    await tester.pumpAndSettle();
    expect(find.text(strings.reminderPermissionDenied), findsOneWidget);
    notifications.scheduled.clear();
    notifications.permission = ReminderPermission.granted;
    await tester.tap(secondSwitch);
    await tester.pumpAndSettle();
    expect(
      notifications.scheduled.map((item) => item.id),
      unorderedEquals([firstReminder.id, secondReminder.id]),
    );
    expect(find.text(strings.retryNotificationPermission), findsNothing);
    notifications.permission = ReminderPermission.denied;
    await tester.tap(firstSwitch);
    await tester.pumpAndSettle();
    await tester.tap(firstSwitch);
    await tester.pumpAndSettle();
    // Turning off a different reminder must not hide the pending retry.
    await tester.tap(
      find.bySemanticsLabel(strings.enableReminderAtTime('09:15')),
    );
    await tester.pumpAndSettle();
    expect(find.text(strings.retryNotificationPermission), findsOneWidget);

    await tester.tap(find.byTooltip(strings.deleteReminderAtTime('09:00')));
    await tester.pumpAndSettle();
    expect(find.text(strings.reminderDeleted), findsOneWidget);
    expect(find.text(strings.retryNotificationPermission), findsNothing);
    notifications.permission = ReminderPermission.granted;
    final emptyRetry = await service.retryPermission(profile);
    expect(emptyRetry.scheduledCount, 0);

    expect(emptyRetry.permission, ReminderPermission.granted);
  });

  test(
    'cancel invalidates a queued firing callback before host delivery',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      const pluginChannel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      const backgroundChannel = MethodChannel(
        'net.anki/review_reminders_background',
      );
      final pluginCalls = <MethodCall>[];
      final hostCalls = <MethodCall>[];
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(pluginChannel, (call) async {
        pluginCalls.add(call);
        return call.method == 'initialize' ||
                call.method == 'areNotificationsEnabled'
            ? true
            : null;
      });
      messenger.setMockMethodCallHandler(backgroundChannel, (call) async {
        hostCalls.add(call);
        return true;
      });
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        messenger.setMockMethodCallHandler(pluginChannel, null);
        messenger.setMockMethodCallHandler(backgroundChannel, null);
      });
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            reviewReminderGenerationKey(profile.value, 94): '4',
          });
      const zoneChannel = MethodChannel('flutter_timezone');
      messenger.setMockMethodCallHandler(zoneChannel, (call) async {
        throw PlatformException(code: 'zone-unavailable');
      });
      addTearDown(() => messenger.setMockMethodCallHandler(zoneChannel, null));
      final adapter = LocalReviewReminderNotifications(
        backgroundChannel: backgroundChannel,
      );
      final reminder = _reminder(profile, 94, const GlobalReminderScope());

      final cancel = adapter.cancel(profile.value, reminder.id);
      final queuedFire = adapter.showEvaluated(
        profileId: profile.value,
        reminder: reminder,
        generation: 4,
        occurrenceAtMillis: 123456,
      );
      await cancel;

      expect(await queuedFire, isFalse);
      expect(hostCalls.map((call) => call.method), ['cancel']);
      expect(
        await SharedPreferencesAsync().getString(
          reviewReminderGenerationKey(profile.value, 94),
        ),
        '5',
      );
      expect(pluginCalls.any((call) => call.method == 'cancel'), isTrue);
    },
  );

  testWidgets('reminder edit and delete icons expose time-specific labels', (
    tester,
  ) async {
    await service.save(
      profile,
      _reminder(profile, 41, DeckSpecificReminderScope(BigInt.from(4))),
    );
    await tester.pumpWidget(
      _reminderApp(
        ReviewRemindersScreen(
          profileId: profile,
          deckId: BigInt.from(4),
          service: service,
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final strings = _screenStrings(tester);

    expect(
      tester.getSemantics(find.byIcon(Icons.arrow_back)).label,
      strings.backToDecks,
    );
    expect(
      tester
          .getSemantics(find.byTooltip(strings.editReminderAtTime('09:15')))
          .label,
      strings.editReminderAtTime('09:15'),
    );
    expect(
      tester
          .getSemantics(find.byTooltip(strings.deleteReminderAtTime('09:15')))
          .label,
      strings.deleteReminderAtTime('09:15'),
    );
  });

  testWidgets(
    'Reminder actions remain named and reachable at large text widths',
    (tester) async {
      await service.save(
        profile,
        _reminder(profile, 41, DeckSpecificReminderScope(BigInt.from(4))),
      );
      tester.view.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in [const Size(320, 640), const Size(1200, 900)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        final screen = ReviewRemindersScreen(
          profileId: profile,
          deckId: BigInt.from(4),
          service: service,
          onClose: () {},
        );
        await tester.pumpWidget(_reminderApp(screen));
        await tester.pumpAndSettle();
        final strings = _screenStrings(tester);

        final edit = find.byTooltip(strings.editReminderAtTime('09:15'));
        expect(
          tester.getSemantics(edit).label,
          strings.editReminderAtTime('09:15'),
        );
        await tester.ensureVisible(edit);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets('threshold dialog explains invalid due-card counts', (
    tester,
  ) async {
    await tester.pumpWidget(
      _reminderApp(
        ReviewRemindersScreen(
          profileId: profile,
          deckId: BigInt.from(4),
          service: service,
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final strings = _screenStrings(tester);
    await tester.tap(find.text(strings.addDeckReminder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    for (final invalid in ['', 'abc', '-1']) {
      await tester.enterText(find.byType(TextField), invalid);
      await tester.tap(find.text(strings.save));
      await tester.pumpAndSettle();
      expect(find.text(strings.reminderThresholdInvalid), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    }

    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text(strings.save));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(await service.load(profile), hasLength(1));
  });

  testWidgets('screen copy localizes both reminder scopes and error details', (
    tester,
  ) async {
    await service.save(
      profile,
      _reminder(profile, 50, const GlobalReminderScope()),
    );
    await service.save(
      profile,
      _reminder(
        profile,
        51,
        DeckSpecificReminderScope(BigInt.from(4)),
        threshold: 3,
      ),
    );
    notifications.failSchedule = true;
    await tester.pumpWidget(
      _reminderApp(
        ReviewRemindersScreen(
          profileId: profile,
          deckId: BigInt.from(4),
          service: service,
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final strings = _screenStrings(tester);

    expect(find.text(strings.reviewRemindersTitle), findsOneWidget);
    expect(find.text(strings.allDecksScope), findsOneWidget);
    expect(find.text(strings.deckReminderScope('4', 3)), findsOneWidget);
    expect(find.text(strings.addDeckReminder), findsOneWidget);
    expect(find.text(strings.addAllDecksReminder), findsOneWidget);

    await tester.tap(find.text(strings.addDeckReminder));
    await tester.pumpAndSettle();
    expect(find.text(strings.reminderTimePickerHelp), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text(strings.addReminder), findsOneWidget);
    expect(find.text(strings.minimumDueCards), findsOneWidget);
    expect(find.text(strings.reminderThresholdHelp), findsOneWidget);
    await tester.tap(find.text(strings.cancel));
    await tester.pumpAndSettle();
  });

  testWidgets('scheduling failure status localizes and interpolates details', (
    tester,
  ) async {
    notifications.failSchedule = true;
    await tester.pumpWidget(
      _reminderApp(
        ReviewRemindersScreen(
          profileId: profile,
          deckId: BigInt.from(4),
          service: service,
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final strings = _screenStrings(tester);
    await tester.tap(find.text(strings.addDeckReminder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text(strings.save).last);
    await tester.pumpAndSettle();

    expect(
      find.text(
        strings.reminderSchedulingFailed(
          'Could not update review reminder notification: Bad state: adapter failure',
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('unsupported notification status preserves localized context', (
    tester,
  ) async {
    notifications.permission = ReminderPermission.unsupported;
    await tester.pumpWidget(
      _reminderApp(
        ReviewRemindersScreen(
          profileId: profile,
          deckId: BigInt.from(4),
          service: service,
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final strings = _screenStrings(tester);
    expect(find.text(notifications.availabilityMessage), findsOneWidget);
    await tester.tap(find.text(strings.addDeckReminder));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '0');
    await tester.tap(find.text(strings.save).last);
    await tester.pumpAndSettle();

    expect(
      find.text(
        strings.reminderSavedUnsupported(notifications.availabilityMessage),
      ),
      findsOneWidget,
    );
  });

  testWidgets('load failure uses the generated screen message', (tester) async {
    store.failReads = true;
    await tester.pumpWidget(
      _reminderApp(
        ReviewRemindersScreen(
          profileId: profile,
          deckId: BigInt.from(4),
          service: service,
          onClose: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text(_screenStrings(tester).reviewRemindersLoadFailed),
      findsOneWidget,
    );
  });

  testWidgets(
    'save completion after leaving the screen does not update state',
    (tester) async {
      final permissionCompleter = Completer<ReminderPermission>();
      notifications.permissionCompleter = permissionCompleter;
      await tester.pumpWidget(
        _reminderApp(
          ReviewRemindersScreen(
            profileId: profile,
            deckId: BigInt.from(4),
            service: service,
            onClose: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add deck reminder'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save').last);
      await tester.pump();

      await tester.pumpWidget(const SizedBox());
      permissionCompleter.completeError(StateError('permission failed'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  test(
    'persistence failures are distinct and do not claim reminders were saved',
    () async {
      store.failWrites = true;
      final reminder = _reminder(profile, 10, const GlobalReminderScope());

      await expectLater(
        service.save(profile, reminder),
        throwsA(isA<ReminderPersistenceException>()),
      );
      expect(await service.load(profile), isEmpty);
      expect(notifications.scheduled, isEmpty);
    },
  );

  test(
    'scope index failure happens before deck reminder data is written',
    () async {
      store.failWriteKey = 'anki.review-reminders.p_one.scopes';
      final reminder = _reminder(
        profile,
        13,
        DeckSpecificReminderScope(BigInt.from(4)),
      );

      await expectLater(
        service.save(profile, reminder),
        throwsA(isA<ReminderPersistenceException>()),
      );
      expect(store.values['anki.review-reminders.p_one.deck_4'], isNull);
      expect(await service.load(profile), isEmpty);
      expect(notifications.scheduled, isEmpty);
    },
  );

  test(
    'profile changes cancel outgoing alarms and restore incoming alarms',
    () async {
      final outgoing = _reminder(profile, 11, const GlobalReminderScope());
      final incoming = _reminder(otherProfile, 11, const GlobalReminderScope());
      await service.save(profile, outgoing);
      await service.save(otherProfile, incoming);
      notifications.scheduled.clear();
      notifications.cancelled.clear();
      notifications.scheduledProfiles.clear();
      notifications.cancelledProfiles.clear();
      notifications.permissionRequests = 0;

      await service.reconcileProfileChange(
        previousProfile: profile,
        activeProfile: otherProfile,
      );

      expect(notifications.cancelled, [outgoing.id]);
      expect(notifications.cancelledProfiles, [profile.value]);
      expect(notifications.scheduled.single.id, incoming.id);
      expect(notifications.scheduledProfiles, [otherProfile.value]);
      expect(notifications.permissionRequests, 0);
    },
  );

  test(
    'save invalidates the old alarm before permission and profile switch',
    () async {
      final outgoing = _reminder(profile, 37, const GlobalReminderScope());
      final incoming = _reminder(otherProfile, 37, const GlobalReminderScope());
      await service.save(profile, outgoing);
      await service.save(otherProfile, incoming);
      notifications.cancelled.clear();
      notifications.cancelledProfiles.clear();
      notifications.scheduled.clear();
      notifications.scheduledProfiles.clear();
      notifications.events.clear();
      final permission = Completer<ReminderPermission>();
      final permissionStarted = Completer<void>();
      notifications.permissionCompleter = permission;
      notifications.permissionRequestStarted = permissionStarted;
      final updated = ReviewReminder.createReviewReminder(
        id: outgoing.id,
        time: ReviewReminderTime(hour: 10, minute: 0),
        scope: outgoing.scope,
        latestNotifTime: outgoing.latestNotifTime,
        profileID: profile.value,
      );

      final save = service.save(profile, updated);
      await permissionStarted.future;
      final reconcile = service.reconcileProfileChange(
        previousProfile: profile,
        activeProfile: otherProfile,
      );
      await Future<void>.delayed(Duration.zero);
      expect(notifications.events, ['cancel:37']);

      permission.complete(ReminderPermission.granted);
      await Future.wait([save, reconcile]);

      expect(notifications.cancelledProfiles, [profile.value, profile.value]);
      expect(notifications.scheduledProfiles, [
        profile.value,
        otherProfile.value,
      ]);
    },
  );

  testWidgets(
    'profile switch reconciles reminders even when collection opening fails',
    (tester) async {
      final profiles = SharedProfileRuntime(store);
      await profiles.completeOnboarding();
      await profiles.create(
        profile,
        (ProfileName.validate('One') as ProfileNameValid).name,
        isActive: true,
      );
      await profiles.create(
        otherProfile,
        (ProfileName.validate('Two') as ProfileNameValid).name,
      );
      var targetOpenFailed = false;
      final collections = CollectionRuntime(
        locationForProfile: (id) async {
          if (id == otherProfile) {
            targetOpenFailed = true;
            throw StateError('collection open failed');
          }
          return 'in-memory-collection';
        },
        createDriver: () async =>
            CollectionSqliteDriver(openDatabase: (_) => sqlite3.openInMemory()),
      );
      notifications.failSchedule = true;
      await expectLater(
        service.save(
          profile,
          _reminder(profile, 30, const GlobalReminderScope()),
        ),
        throwsA(isA<ReminderSchedulingException>()),
      );
      notifications.failSchedule = false;
      await service.save(
        otherProfile,
        _reminder(otherProfile, 30, const GlobalReminderScope()),
      );
      notifications.scheduled.clear();
      notifications.scheduledProfiles.clear();
      notifications.cancelled.clear();
      notifications.cancelledProfiles.clear();

      await tester.pumpWidget(
        AppRouter(
          config: const AppConfig(appName: 'Reminder test'),
          services: AppServices(
            startup: profiles,
            profiles: profiles,
            collections: collections,
            reviewReminders: service,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(notifications.scheduledProfiles, [profile.value]);
      notifications.scheduled.clear();
      notifications.scheduledProfiles.clear();
      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('select-${otherProfile.value}')));
      await tester.pumpAndSettle();

      expect(notifications.cancelledProfiles, [profile.value]);
      expect(notifications.scheduledProfiles, [otherProfile.value]);
      expect(targetOpenFailed, isTrue);
      expect((await profiles.load()).active?.id, otherProfile);
    },
  );

  test(
    'reconciliation cancels disabled reminders left by a failed save',
    () async {
      final enabled = _reminder(profile, 31, const GlobalReminderScope());
      await service.save(profile, enabled);
      final disabled = ReviewReminder.createReviewReminder(
        id: enabled.id,
        time: enabled.time,
        scope: enabled.scope,
        enabled: false,
        latestNotifTime: enabled.latestNotifTime,
        profileID: profile.value,
      );
      notifications.failCancel = true;

      await expectLater(
        service.save(profile, disabled),
        throwsA(isA<ReminderSchedulingException>()),
      );
      notifications.failCancel = false;
      notifications.cancelled.clear();

      await service.reconcileProfileChange(
        previousProfile: null,
        activeProfile: profile,
      );

      expect(notifications.cancelled, [enabled.id]);
      expect((await service.load(profile)).single.enabled, isFalse);
    },
  );

  test('startup cancels the last profile alarms after an interrupted profile switch', () async {
    await service.save(
      profile,
      _reminder(profile, 32, const GlobalReminderScope()),
    );
    await service.save(
      otherProfile,
      _reminder(otherProfile, 32, const GlobalReminderScope()),
    );
    await service.reconcileProfileChange(
      previousProfile: null,
      activeProfile: profile,
    );
    notifications.scheduled.clear();
    notifications.scheduledProfiles.clear();
    notifications.cancelled.clear();
    notifications.cancelledProfiles.clear();

    final restartedService = ReviewReminderService(store, notifications);
    await restartedService.reconcileProfileChange(
      previousProfile: null,
      activeProfile: otherProfile,
    );

    expect(notifications.cancelled, [ReviewReminderId(32)]);
    expect(notifications.cancelledProfiles, [profile.value]);
    expect(notifications.scheduledProfiles, [otherProfile.value]);
  });

  test(
    'one unsupported incoming reminder does not block later reminders',
    () async {
      final unsupported = _reminder(profile, 20, const GlobalReminderScope());
      final compatible = _reminder(profile, 21, const GlobalReminderScope());
      await service.save(profile, unsupported);
      await service.save(profile, compatible);
      notifications.scheduled.clear();
      notifications.scheduledProfiles.clear();
      notifications.failScheduleId = unsupported.id;

      await expectLater(
        service.reconcileProfileChange(
          previousProfile: null,
          activeProfile: profile,
        ),
        throwsA(isA<ReminderSchedulingException>()),
      );

      expect(notifications.scheduled.map((reminder) => reminder.id), [
        compatible.id,
      ]);
    },
  );

  test('known unsupported reminder is skipped without recurring reconciliation error', () async {
    final unsupported = _reminder(profile, 22, const GlobalReminderScope());
    final compatible = _reminder(profile, 23, const GlobalReminderScope());
    await service.save(profile, unsupported);
    await service.save(profile, compatible);
    notifications.scheduled.clear();
    notifications.scheduledProfiles.clear();
    notifications.unsupportedScheduleId = unsupported.id;

    await service.reconcileProfileChange(
      previousProfile: null,
      activeProfile: profile,
    );

    expect(notifications.scheduled.map((reminder) => reminder.id), [
      compatible.id,
    ]);
  });
}

ReviewReminder _reminder(
  ProfileId profile,
  int id,
  ReviewReminderScope scope, {
  int threshold = 0,
}) => ReviewReminder.createReviewReminder(
  id: ReviewReminderId(id),
  time: ReviewReminderTime(hour: 9, minute: 15),
  cardTriggerThreshold: ReviewReminderCardTriggerThreshold(threshold),
  scope: scope,
  latestNotifTime: BigInt.zero,
  profileID: profile.value,
);

AppLocalizations _screenStrings(WidgetTester tester) =>
    AppLocalizations.of(tester.element(find.byType(ReviewRemindersScreen)))!;

Widget _reminderApp(Widget home) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

final class _MemoryStore implements AppKeyValueStore {
  final values = <String, String>{};
  bool failWrites = false;
  bool failReads = false;
  String? failWriteKey;
  String? pauseWriteKey;
  Completer<void>? pausedWrite;
  Completer<void>? resumeWrite;
  bool _writePaused = false;
  @override
  Future<String?> read(String key) async {
    if (failReads) throw StateError('storage read failed');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (!_writePaused && key == pauseWriteKey) {
      _writePaused = true;
      pausedWrite?.complete();
      await resumeWrite?.future;
    }
    if (failWrites || key == failWriteKey) {
      throw StateError('storage write failed');
    }
    values[key] = value;
  }
}

final class _FakeNotifications implements ReviewReminderNotifications {
  @override
  String get availabilityMessage => 'Notifications are available.';
  ReminderPermission permission = ReminderPermission.granted;
  bool failSchedule = false;
  ReviewReminderId? failScheduleId;
  ReviewReminderId? unsupportedScheduleId;
  bool failCancel = false;
  bool failPermission = false;
  Completer<ReminderPermission>? permissionCompleter;
  Completer<void>? permissionRequestStarted;
  final scheduled = <ReviewReminder>[];
  final cancelled = <ReviewReminderId>[];
  final scheduledProfiles = <String>[];
  final cancelledProfiles = <String>[];
  final events = <String>[];
  int permissionRequests = 0;

  @override
  Future<ReminderPermission> requestPermission() async {
    permissionRequests++;
    if (permissionCompleter != null) {
      permissionRequestStarted?.complete();
      return permissionCompleter!.future;
    }
    if (failPermission) throw StateError('permission adapter failure');
    return permission;
  }

  @override
  Future<void> schedule(String profileId, ReviewReminder reminder) async {
    if (reminder.id == unsupportedScheduleId) {
      throw UnsupportedError(
        'This reminder cannot be evaluated in background.',
      );
    }
    if (failSchedule || reminder.id == failScheduleId) {
      throw StateError('adapter failure');
    }
    scheduled.add(reminder);
    scheduledProfiles.add(profileId);
    events.add('schedule:${reminder.id.value}');
  }

  @override
  Future<void> cancel(String profileId, ReviewReminderId id) async {
    if (failCancel) throw StateError('cancel failure');
    cancelled.add(id);
    cancelledProfiles.add(profileId);
    events.add('cancel:${id.value}');
  }

  bool deliveryEnabled = true;
  @override
  Future<bool> notificationsEnabled() async => deliveryEnabled;

  @override
  Future<bool> showEvaluated({
    required String profileId,
    required ReviewReminder reminder,
    required int generation,
    required int occurrenceAtMillis,
  }) async => true;
}

final class _ReconcileNotifications extends _FakeNotifications
    implements ReminderScheduleReconciliation {
  final reconciliations = <(String, bool)>[];

  @override
  Future<void> reconcileSchedule(
    String profileId,
    ReviewReminder reminder, {
    required bool unchangedActiveProfile,
  }) {
    reconciliations.add((profileId, unchangedActiveProfile));
    return schedule(profileId, reminder);
  }
}

final class _LocalizedReminderStrings extends AppLocalizationsEn {
  @override
  String get reviewReminderNotificationTitle => 'Localized title';

  @override
  String get reviewReminderNotificationBody => 'Localized body';

  @override
  String get reviewReminderChannelName => 'Localized channel';

  @override
  String get reviewReminderChannelDescription => 'Localized description';

  @override
  String get reviewReminderAvailable => 'Localized availability';

  @override
  String get reviewReminderLinuxUnavailable => 'Localized Linux explanation';

  @override
  String get reviewReminderWindowsUnavailable =>
      'Localized Windows explanation';

  @override
  String get reviewReminderUnavailable => 'Localized target explanation';

  @override
  String get reviewReminderUnsupportedThreshold =>
      'Localized threshold explanation';
}

class _PostingPlugin implements FlutterLocalNotificationsPlugin {
  int posts = 0;
  @override
  Future<void> show(
    int id,
    String? title,
    String? body,
    NotificationDetails? notificationDetails, {
    String? payload,
  }) async {
    posts++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
