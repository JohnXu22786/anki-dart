/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_dart/anki_dart.dart';
import 'package:anki_app/app.dart' show AppServices, CollectionRuntime;
import 'package:anki_app/core_backend_transport.dart' show CoreBackendTransport;
import 'package:anki_app/review_reminder_background.dart';
import 'package:anki_app/review_reminder_service.dart';
import 'package:anki_app/shared_profile_runtime.dart'
    show AppKeyValueStore, SharedProfileRuntime;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

bool _didShow = false;

void main() {
  test(
    'previous rollover follows the local calendar across DST transitions',
    () {
      for (final next in [DateTime(2026, 3, 8, 4), DateTime(2026, 11, 1, 4)]) {
        expect(
          previousReminderRollover(next.millisecondsSinceEpoch ~/ 1000),
          DateTime(
            next.year,
            next.month,
            next.day - 1,
            4,
          ).millisecondsSinceEpoch,
        );
      }
    },
  );
  decks.DeckTreeNode node(
    int id, {
    int newCount = 0,
    int learnCount = 0,
    int reviewCount = 0,
    List<decks.DeckTreeNode> children = const [],
  }) => decks.DeckTreeNode(
    deckId: Int64(id),
    newCount: newCount,
    learnCount: learnCount,
    reviewCount: reviewCount,
    children: children,
  );

  test('foreground reminders catch up only after local wall time', () {
    final time = ReviewReminderTime(hour: 9, minute: 30);
    expect(reminderOccurrence(DateTime(2026, 8, 1, 9, 29), time), isNull);
    expect(
      reminderOccurrence(DateTime(2026, 8, 1, 19), time),
      DateTime(2026, 8, 1, 9, 30),
    );
    expect(reminderOccurrence(DateTime(2026, 8, 2), time), isNull);
  });
  test('uses the pinned delegated Core descriptor indices', () {
    expect(reviewReminderDecksServiceId, 7);
    expect(reviewReminderDeckTreeMethodId, 4);
    expect(reviewReminderSchedulerServiceId, 13);
    expect(reviewReminderTimingTodayMethodId, 2);
  });

  test('global due total sums only top-level aggregates once', () {
    final tree = node(
      0,
      children: [
        node(
          1,
          newCount: 2,
          learnCount: 3,
          reviewCount: 4,
          children: [node(2, newCount: 20, reviewCount: 10)],
        ),
        node(3, newCount: 1, reviewCount: 5),
      ],
    );

    // The node's Core counts already include descendants. The child's counts
    // must not be added a second time.
    expect(reminderDueTotal(tree, const GlobalReminderScope()), 15);
  });

  test('selected deck uses its aggregate Core node', () {
    final tree = node(
      0,
      children: [
        node(
          10,
          newCount: 2,
          learnCount: 1,
          reviewCount: 5,
          children: [node(11, newCount: 50, reviewCount: 50)],
        ),
      ],
    );

    expect(
      reminderDueTotal(tree, DeckSpecificReminderScope(BigInt.from(10))),
      8,
    );
    expect(
      reminderDueTotal(tree, DeckSpecificReminderScope(BigInt.from(11))),
      100,
    );
  });

  test('missing selected deck is a non-delivery error', () {
    final tree = node(0, children: [node(1)]);
    expect(
      () => reminderDueTotal(tree, DeckSpecificReminderScope(BigInt.from(8))),
      throwsStateError,
    );
  });

  test('threshold below/equal/above and review suppression match source', () {
    bool eligible(
      int due, {
      bool reviewed = false,
      bool onlyNoReviews = false,
    }) => shouldNotifyForReminder(
      dueTotal: due,
      threshold: 5,
      reviewedToday: reviewed,
      onlyNotifyIfNoReviews: onlyNoReviews,
    );

    expect(eligible(4), isFalse);
    expect(eligible(5), isTrue);
    expect(eligible(6), isTrue);
    expect(eligible(5, reviewed: true, onlyNoReviews: true), isFalse);
    expect(eligible(5, reviewed: true), isTrue);
    expect(eligible(5, onlyNoReviews: true), isTrue);
  });

  test(
    'deck review suppression uses the source exact deck ID filter',
    () async {
      _didShow = false;
      const profile = ProfileId('review-filter-profile');
      final profileStore = _MemoryStore();
      final profiles = SharedProfileRuntime(profileStore);
      await profiles.create(
        profile,
        ProfileName.fromTrustedSource('Review filter profile'),
        isActive: true,
      );
      final reminders = ReviewReminderService(profileStore, _Notifications());
      final reminder = ReviewReminder.createReviewReminder(
        id: ReviewReminderId(6),
        time: ReviewReminderTime(hour: 9, minute: 0),
        profileID: profile.value,
        latestNotifTime: BigInt.zero,
        scope: DeckSpecificReminderScope(BigInt.from(10)),
        onlyNotifyIfNoReviews: true,
        cardTriggerThreshold: ReviewReminderCardTriggerThreshold(1),
      );
      await reminders.save(profile, reminder);
      const generation = 2;
      const occurrence = 1000;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            reviewReminderGenerationKey(profile.value, 6): '$generation',
          });
      final backend = _FakeCoreBackendTransport();
      final collections = CollectionRuntime(
        locationForProfile: (_) async => '/unused/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      final services = AppServices(
        startup: profiles,
        profiles: profiles,
        collections: collections,
        reviewReminders: reminders,
      );

      final result = await const ReviewReminderCoreEvaluator().evaluate(
        services,
        {
          'profileId': profile.value,
          'reminderId': 6,
          'generation': generation,
          'occurrenceAtMillis': occurrence,
        },
      );

      expect(result, ReviewReminderFireResult.skipped);
      final query = jsonDecode(utf8.decode(backend.lastDbCommand!)) as Map;
      expect(query['sql'], contains('AND cards.did = 10'));
      expect(query['sql'], isNot(contains('cards.did IN')));
      expect(query['args'], hasLength(1));
      expect(query['first_row_only'], isFalse);
      expect(_didShow, isFalse);
    },
  );

  test(
    'Core contention retries and a delivered generation deduplicates',
    () async {
      _didShow = false;
      const profile = ProfileId('reminder-profile');
      final profileStore = _MemoryStore();
      final profiles = SharedProfileRuntime(profileStore);
      await profiles.create(
        profile,
        ProfileName.fromTrustedSource('Reminder profile'),
        isActive: true,
      );
      final reminders = ReviewReminderService(profileStore, _Notifications());
      final reminder = ReviewReminder.createReviewReminder(
        id: ReviewReminderId(4),
        time: ReviewReminderTime(hour: 9, minute: 0),
        profileID: profile.value,
        latestNotifTime: BigInt.zero,
        scope: const GlobalReminderScope(),
      );
      await reminders.save(profile, reminder);

      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            reviewReminderGenerationKey(profile.value, 4): '8',
          });
      var posted = false;
      final collections = CollectionRuntime(
        locationForProfile: (_) async => '/unused/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => throw StateError('exclusive Core lock'),
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      final services = AppServices(
        startup: profiles,
        profiles: profiles,
        collections: collections,
        reviewReminders: reminders,
      );

      final result = await const ReviewReminderCoreEvaluator().evaluate(
        services,
        {
          'profileId': profile.value,
          'reminderId': 4,
          'generation': 8,
          'occurrenceAtMillis': 1000,
        },
      );
      posted = _didShow;
      expect(result, ReviewReminderFireResult.retry);
      expect(posted, isFalse);

      final preferences = SharedPreferencesAsync();
      await preferences.setString(
        reviewReminderDeliveredGenerationKey(profile.value, 4),
        '8:1000',
      );
      final duplicate = await const ReviewReminderCoreEvaluator().evaluate(
        services,
        {
          'profileId': profile.value,
          'reminderId': 4,
          'generation': 8,
          'occurrenceAtMillis': 1000,
        },
      );
      expect(duplicate, ReviewReminderFireResult.skipped);
      expect(posted, isFalse);
    },
  );

  test('profile/reminder generation rejects stale and duplicate callbacks', () {
    expect(isReviewReminderGenerationCurrent(7, 7), isTrue);
    expect(isReviewReminderGenerationCurrent(8, 7), isFalse);
    expect(isReviewReminderGenerationCurrent(null, 7), isFalse);
    expect(isReviewReminderOccurrenceDelivered('7:1000', 7, 1000), isTrue);
    expect(isReviewReminderOccurrenceDelivered('7:1000', 7, 2000), isFalse);
    expect(
      shouldSuppressForReviews(
        reviewedToday: true,
        onlyNotifyIfNoReviews: true,
      ),
      isTrue,
    );
    expect(
      shouldSuppressForReviews(
        reviewedToday: true,
        onlyNotifyIfNoReviews: false,
      ),
      isFalse,
    );
  });
}

final class _MemoryStore implements AppKeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }
}

final class _FakeCoreBackendTransport implements CoreBackendTransport {
  Uint8List? lastDbCommand;

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    if (serviceId == reviewReminderDecksServiceId &&
        methodId == reviewReminderDeckTreeMethodId) {
      return decks.DeckTreeNode(
        children: [
          decks.DeckTreeNode(
            deckId: Int64(10),
            newCount: 2,
            children: [decks.DeckTreeNode(deckId: Int64(11), newCount: 1)],
          ),
        ],
      ).writeToBuffer();
    }
    if (serviceId == reviewReminderSchedulerServiceId &&
        methodId == reviewReminderTimingTodayMethodId) {
      return scheduler.SchedTimingTodayResponse(nextDayAt: Int64(100000))
          .writeToBuffer();
    }
    throw StateError('Unexpected Core service $serviceId method $methodId');
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) async {
    lastDbCommand = jsonRequest;
    return Uint8List.fromList(utf8.encode('[[1]]'));
  }

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {}

  @override
  Future<void> closeCollection() async {}

  @override
  Future<void> close() async {}
}

final class _Notifications implements ReviewReminderNotifications {
  @override
  String get availabilityMessage => 'Android reminders available';

  @override
  Future<ReminderPermission> requestPermission() async =>
      ReminderPermission.granted;

  @override
  Future<void> schedule(String profileId, ReviewReminder reminder) async {}

  @override
  Future<void> cancel(String profileId, ReviewReminderId id) async {}

  @override
  Future<bool> notificationsEnabled() async => true;

  @override
  Future<bool> showEvaluated({
    required String profileId,
    required ReviewReminder reminder,
    required int generation,
    required int occurrenceAtMillis,
  }) async {
    _didShow = true;
    return true;
  }
}
