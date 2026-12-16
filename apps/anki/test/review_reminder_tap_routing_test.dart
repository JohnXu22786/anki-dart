/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/app.dart';
import 'package:anki_app/review_reminder_service.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/review_reminder_notifications.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('reminder destination shell title uses app localization', (
    tester,
  ) async {
    final services = AppServices(
      startup: const _Startup(),
      profiles: _Profiles(),
      deckPicker: _ReminderDeckPicker(),
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          _ReminderTitleLocalizationsDelegate(),
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: StartupShell(config: const AppConfig(), services: services),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open decks'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Default'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Schedule review reminders'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Schedule review reminders'));
    await tester.pumpAndSettle();

    expect(find.text('Localized reminder title'), findsOneWidget);
  });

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
      final strings = await AppLocalizations.delegate.load(const Locale('en'));
      final repository = _Profiles();
      final taps = _ReminderTaps();
      final services = _services(repository, taps);

      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      taps.deliver('bad-profile:4');
      await tester.pumpAndSettle();
      expect(find.text(strings.invalidReminderNotification), findsOneWidget);
      expect(repository.active, ProfileId.defaultId);

      taps.deliver('p_deadbeef:4');
      await tester.pumpAndSettle();
      expect(find.text(strings.reminderProfileUnavailable), findsOneWidget);
      expect(repository.active, ProfileId.defaultId);
    },
  );

  testWidgets('reminder tap read errors use generated localized text', (
    tester,
  ) async {
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    final repository = _Profiles();
    final taps = _ReminderTaps()..takeError = StateError('tap source failed');
    final services = _services(repository, taps);

    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();

    expect(
      find.text(strings.reminderTapReadFailed('Bad state: tap source failed')),
      findsOneWidget,
    );
    expect(repository.active, ProfileId.defaultId);
  });

  testWidgets('reminder reconciliation errors use generated localized text', (
    tester,
  ) async {
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    final repository = _Profiles();
    final taps = _ReminderTaps();
    final store = _ReminderStore();
    final services = _services(
      repository,
      taps,
      reviewReminders: ReviewReminderService(store, const _Notifications()),
    );

    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();
    store.failNextRead = true;

    taps.deliver('p_12345678:4');
    await tester.pumpAndSettle();

    expect(
      find.text(
        strings.reminderProfileOpenedRestoreFailed(
          'Could not persist review reminder: Bad state: reminder storage failed',
        ),
      ),
      findsOneWidget,
    );
    expect(repository.active, const ProfileId('p_12345678'));
  });

  testWidgets(
    'failed profile handoff keeps request for retry without permission prompt',
    (tester) async {
      final strings = await AppLocalizations.delegate.load(const Locale('en'));
      final repository = _Profiles()..failNextSwitch = true;
      final taps = _ReminderTaps(pending: 'p_12345678:4');
      final services = _services(repository, taps);

      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      expect(repository.active, ProfileId.defaultId);
      expect(find.text('Try again'), findsOneWidget);
      expect(
        find.text(
          strings.reminderProfileOpenFailed(
            'Bad state: transient profile storage failure',
          ),
        ),
        findsOneWidget,
      );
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
    'Linux startup skips unsupported notification launch details',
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

  test(
    'unsupported targets do not initialize the notification plugin',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      debugDefaultTargetPlatformOverride = TargetPlatform.fuchsia;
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

final class _ReminderTitleLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _ReminderTitleLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => locale.languageCode == 'en';

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      _ReminderTitleLocalizations();

  @override
  bool shouldReload(_ReminderTitleLocalizationsDelegate old) => false;
}

final class _ReminderTitleLocalizations extends AppLocalizationsEn {
  @override
  String get reviewRemindersTitle => 'Localized reminder title';
}

final class _ReminderDeckPicker implements DeckPickerRepository {
  @override
  int? get currentDeckId => null;

  @override
  bool get scheduleRemindersEnabled => true;

  @override
  FilteredDeckOptions get newFilteredDeckOptions => const FilteredDeckOptions();

  @override
  List<FilteredDeckOrderOption> get filteredDeckOrderOptions => const [];

  @override
  Future<List<DeckPickerDeck>> loadDecks() async => [
    const DeckPickerDeck(id: 1, name: 'Default'),
  ];

  @override
  Future<void> selectDeck(int deckId) async {}

  @override
  Future<void> study(int deckId) async {}

  @override
  Future<void> toggleDeckExpand(int deckId) async {}

  @override
  Future<void> performAction(DeckPickerAction action, Int64 deckId) async {}

  @override
  Future<void> createDeck(String name) async {}

  @override
  Future<void> createSharedDeck() async {}

  @override
  Future<void> buildFilteredDeck(FilteredDeckRequest request) async {}
}

AppServices _services(
  _Profiles profiles,
  _ReminderTaps taps, {
  ReviewReminderService? reviewReminders,
}) => AppServices(
  startup: const _Startup(),
  profiles: profiles,
  reminderTaps: taps,
  reviewReminders: reviewReminders,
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
  Object? takeError;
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
    if (takeError != null) throw takeError!;
    final result = pending;
    pending = null;
    return result;
  }

  void deliver(String? payload) => handler?.call(payload);
}

final class _ReminderStore implements AppKeyValueStore {
  bool failNextRead = false;

  @override
  Future<String?> read(String key) async {
    if (failNextRead) {
      failNextRead = false;
      throw StateError('reminder storage failed');
    }
    return null;
  }

  @override
  Future<void> write(String key, String value) async {}
}

final class _Notifications implements ReviewReminderNotifications {
  const _Notifications();

  @override
  String get availabilityMessage => '';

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
  }) async => true;
}
