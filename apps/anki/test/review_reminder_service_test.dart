/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_dart/anki_dart.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/review_reminder_service.dart';
import 'package:anki_app/review_reminder_localizations.dart';
import 'package:anki_app/review_reminder_notifications.dart'
    show LocalReviewReminderNotifications, nextReviewReminderTime;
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
    show AndroidFlutterLocalNotificationsPlugin;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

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

  test('next local alarm keeps its wall-clock time over daylight saving', () {
    timezone_data.initializeTimeZones();
    final location = timezone.getLocation('America/New_York');
    final now = timezone.TZDateTime(location, 2026, 3, 7, 22);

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
    'permission requests stay unavailable without a firing evaluator',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      var initializationAttempts = 0;
      final adapter = LocalReviewReminderNotifications(
        initializePlugin: () async {
          initializationAttempts++;
          if (initializationAttempts == 1) {
            throw StateError('transient init error');
          }
        },
      );

      expect(await adapter.requestPermission(), ReminderPermission.unsupported);
      expect(initializationAttempts, 0);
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
      expect(
        adapter.availabilityMessage,
        strings.reviewReminderUnsupportedThreshold,
      );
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

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      for (final reminder in [
        _reminder(profile, 90, const GlobalReminderScope()),
        _reminder(profile, 91, const GlobalReminderScope(), threshold: 1),
        ReviewReminder.createReviewReminder(
          id: ReviewReminderId(92),
          time: ReviewReminderTime(hour: 9, minute: 0),
          scope: const GlobalReminderScope(),
          latestNotifTime: BigInt.zero,
          onlyNotifyIfNoReviews: true,
          profileID: profile.value,
        ),
      ]) {
        await expectLater(
          adapter.schedule(profile.value, reminder),
          throwsA(
            isA<UnsupportedError>().having(
              (error) => error.message,
              'message',
              strings.reviewReminderUnsupportedThreshold,
            ),
          ),
        );
      }
      expect(calls.map((call) => call.method), everyElement('cancel'));
      expect(calls, hasLength(3));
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
    'scheduled reminder clears stale alarm without creating a static alert',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return true;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      final strings = _LocalizedReminderStrings();
      final adapter = LocalReviewReminderNotifications(
        initializePlugin: () async => throw StateError('must not initialize'),
        localizationsForLocale: (_) => strings,
      );

      await expectLater(
        adapter.schedule(
          profile.value,
          _reminder(profile, 91, const GlobalReminderScope()),
        ),
        throwsA(
          isA<UnsupportedError>().having(
            (error) => error.message,
            'message',
            strings.reviewReminderUnsupportedThreshold,
          ),
        ),
      );
      expect(calls.map((call) => call.method), ['cancel']);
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
  });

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

  test('profile switch waits for an outgoing reminder save before canceling alarms', () async {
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
    expect(notifications.events, isEmpty);

    permission.complete(ReminderPermission.granted);
    await Future.wait([save, reconcile]);

    expect(notifications.cancelledProfiles, [profile.value, profile.value]);
    expect(notifications.scheduledProfiles, [
      profile.value,
      otherProfile.value,
    ]);
  });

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
