/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/app.dart';
import 'package:anki_dart/profile_onboarding.dart'
    show ProfileId, ProfileItem, ProfileName, ProfileSwitchBlockReason;
import 'package:anki_app/review_reminder_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('cold-start reminder tap opens the owning profile deck picker', (
    tester,
  ) async {
    final repository = _Profiles();
    final taps = _ReminderTaps(pending: 'p_12345678:4');
    final services = _services(repository, taps);

    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();

    expect(repository.active, const ProfileId('p_12345678'));
    expect(find.byType(DeckPickerScreen), findsOneWidget);
    expect(find.text('Review reminders'), findsNothing);
    expect(taps.takeCount, 1);
  });

  testWidgets(
    'foreground tap switches profiles and duplicate delivery is consumed once',
    (tester) async {
      final repository = _Profiles();
      final taps = _ReminderTaps();
      final services = _services(repository, taps);

      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Invalid reminder notification'),
        findsNothing,
      );
      taps.deliver('p_12345678:4');
      taps.deliver('p_12345678:4');
      taps.deliver('default:5');
      await tester.pumpAndSettle();
      taps.deliver('p_12345678:4');
      await tester.pumpAndSettle();

      expect(repository.active, ProfileId.defaultId);
      expect(repository.persistCount, 2);
      expect(find.byType(DeckPickerScreen), findsOneWidget);
    },
  );

  testWidgets(
    'malformed and deleted-profile taps are visible and do not switch',
    (tester) async {
      final repository = _Profiles();
      final taps = _ReminderTaps();
      final services = _services(repository, taps);

      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      taps.deliver('bad-profile:4');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Invalid reminder notification'),
        findsOneWidget,
      );
      expect(repository.active, ProfileId.defaultId);

      taps.deliver('p_deadbeef:4');
      await tester.pumpAndSettle();
      expect(
        find.textContaining('profile is no longer available'),
        findsOneWidget,
      );
      expect(repository.active, ProfileId.defaultId);
    },
  );

  testWidgets(
    'failed profile handoff keeps request for retry without permission prompt',
    (tester) async {
      final repository = _Profiles()..failNextSwitch = true;
      final taps = _ReminderTaps(pending: 'p_12345678:4');
      final services = _services(repository, taps);

      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      expect(repository.active, ProfileId.defaultId);
      expect(find.text('Try again'), findsOneWidget);
      expect(taps.permissionRequests, 0);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(repository.active, const ProfileId('p_12345678'));
      expect(find.byType(DeckPickerScreen), findsOneWidget);
      expect(taps.permissionRequests, 0);

      repository.active = ProfileId.defaultId;
      repository.blockNextSwitch = true;
      taps.deliver('p_12345678:5');
      await tester.pumpAndSettle();
      expect(repository.active, ProfileId.defaultId);
      expect(
        find.text('Profile switching is unavailable while Anki is busy'),
        findsOneWidget,
      );

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(repository.active, const ProfileId('p_12345678'));
      expect(find.byType(DeckPickerScreen), findsOneWidget);
      expect(taps.permissionRequests, 0);
    },
  );

  test(
    'unsupported targets do not initialize the notification plugin',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      var initializationCount = 0;
      final notifications = LocalReviewReminderNotifications(
        initializePlugin: () async => initializationCount++,
      );

      expect(await notifications.takePendingReminderTap(), isNull);
      expect(initializationCount, 0);
    },
  );
}

AppServices _services(_Profiles profiles, _ReminderTaps taps) => AppServices(
  startup: const _Startup(),
  profiles: profiles,
  reminderTaps: taps,
);

final class _Startup implements StartupService {
  const _Startup();

  @override
  Future<bool> isFirstRun() async => false;

  @override
  Future<void> completeOnboarding() async {}
}

final class _Profiles implements ProfileRepository {
  _Profiles()
    : items = [
        ProfileItem(id: ProfileId.defaultId, name: 'Default'),
        ProfileItem(id: const ProfileId('p_12345678'), name: 'Work'),
      ];

  final List<ProfileItem> items;
  ProfileId active = ProfileId.defaultId;
  bool failNextSwitch = false;
  bool blockNextSwitch = false;
  int persistCount = 0;

  @override
  Future<ProfileSnapshot> load() async => ProfileSnapshot(
    items: items,
    active: items.singleWhere((profile) => profile.id == active),
  );

  @override
  Future<void> persistActiveProfile(ProfileId id) async {
    persistCount++;
    if (failNextSwitch) {
      failNextSwitch = false;
      throw StateError('transient profile storage failure');
    }
    active = id;
  }

  @override
  Future<void> create(
    ProfileId id,
    ProfileName name, {
    bool isActive = false,
  }) async {}

  @override
  Future<void> rename(ProfileId id, ProfileName name) async {}

  @override
  Iterable<Future<ProfileSwitchBlockReason?> Function()>
  get profileSwitchChecks => [
    if (blockNextSwitch)
      () async {
        blockNextSwitch = false;
        return ProfileSwitchBlockReason.COLLECTION_BUSY;
      },
  ];
}

final class _ReminderTaps implements AppReminderTapSource {
  _ReminderTaps({this.pending});

  String? pending;
  void Function(String? payload)? handler;
  int takeCount = 0;
  int permissionRequests = 0;

  @override
  void setOnReminderTap(void Function(String? payload)? callback) {
    handler = callback;
  }

  @override
  Future<String?> takePendingReminderTap() async {
    takeCount++;
    final result = pending;
    pending = null;
    return result;
  }

  void deliver(String? payload) => handler?.call(payload);
}
