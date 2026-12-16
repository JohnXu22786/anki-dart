/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';
import 'dart:async';

import 'package:anki_dart/profile_onboarding.dart';
import 'package:anki_dart/anki_dart.dart'
    show BrowserLaunchDeepLink, BrowserLaunchScrollToCard;
import 'package:anki_app/app.dart';
import 'package:anki_app/web_backup_lifecycle.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('startup diagnostic messages interpolate error details', () {
    final strings = AppLocalizationsEn();

    expect(
      strings.profileLoadedReminderRestoreFailed('permission denied'),
      'Profile loaded, but reminder notifications could not be restored: permission denied',
    );
    expect(
      strings.collectionOpenReminderReconcileFailed(
        'Collection could not be opened',
        'busy',
      ),
      'Collection could not be opened Reminder notifications could not be reconciled: busy',
    );
    expect(
      strings.reminderStorageNotConfigured,
      'Reminder storage is not configured.',
    );
    expect(
      strings.reminderDestinationInvalid,
      'The saved reminder destination is invalid.',
    );
  });

  testWidgets('startup and profile controls have accessible names', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final events = <String>[];
    await tester.pumpWidget(
      AppRouter(
        services: AppServices(
          startup: _Startup(firstRun: false, events: events),
          profiles: _Profiles(events)
            ..items.add(const ProfileItem(id: ProfileId('p1'), name: 'Work')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Open decks'), findsOneWidget);
    expect(find.text('Profiles'), findsOneWidget);
    await tester.tap(find.text('Profiles'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Edit profile Work'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const Key('rename-p1'))).tooltip,
      'Edit profile Work',
    );
    expect(find.text('Add profile'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets(
    'first-run setup opens profiles and supports create, rename, switch, and cancel',
    (tester) async {
      final events = <String>[];
      final profiles = _Profiles(events);
      await tester.pumpWidget(
        AppRouter(
          config: const AppConfig(appName: 'Anki Test'),
          services: AppServices(
            startup: _Startup(firstRun: true, events: events),
            profiles: profiles,
            generateProfileId: () => ProfileId('p1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
        'Anki Test',
      );

      expect(find.text('Welcome to Anki'), findsOneWidget);
      await tester.tap(find.text('Set up Anki'));
      await tester.pumpAndSettle();
      expect(find.text('Active profile: Default'), findsOneWidget);
      expect(events.take(3), ['inspect', 'complete', 'load']);

      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Active profile: Default'), findsOneWidget);
      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-profile')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile-name')), '   ');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Profile name can’t be empty'), findsOneWidget);
      await tester.enterText(find.byKey(const Key('profile-name')), 'a' * 51);
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(
        find.text('Profile name must be 50 characters or fewer'),
        findsOneWidget,
      );

      profiles.failNextCreate = true;
      await tester.enterText(find.byKey(const Key('profile-name')), 'Ignored');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(find.text('Profile could not be saved'), findsOneWidget);
      expect(profiles.items.any((item) => item.name == 'Ignored'), isFalse);

      await tester.tap(find.byKey(const Key('add-profile')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile-name')), 'Work');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      expect(profiles.items.any((item) => item.name == 'Work'), isTrue);

      profiles.failNextRename = true;
      await tester.tap(find.byKey(const Key('rename-p1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile-name')), 'Ignored');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Profile could not be saved'), findsOneWidget);
      expect(profiles.items.any((item) => item.name == 'Work'), isTrue);

      await tester.tap(find.byKey(const Key('rename-p1')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile-name')), 'Study');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(profiles.items.any((item) => item.name == 'Study'), isTrue);

      profiles.failNextSwitch = true;
      await tester.tap(find.byKey(const Key('select-p1')));
      await tester.pumpAndSettle();
      expect(find.text('Profile could not be switched'), findsOneWidget);
      expect(profiles.active.id.value, 'default');

      await tester.tap(find.byKey(const Key('select-p1')));
      await tester.pumpAndSettle();
      expect(profiles.active.id.value, 'p1');
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('add-profile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-name')), findsNothing);
    },
  );

  for (final issue in WebProfileLockSupportIssue.values) {
    testWidgets('onboarding explains $issue and supports retry', (tester) async {
      final startup = _Startup(firstRun: true, events: <String>[])
        ..setupIssue = issue;
      await tester.pumpWidget(
        AppRouter(
          services: AppServices(
            startup: startup,
            profiles: _Profiles(startup.events),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set up Anki'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining(
          issue == WebProfileLockSupportIssue.insecureOrigin
              ? 'Anki Web needs a secure browser origin'
              : 'This browser does not support the tab locks',
        ),
        findsOneWidget,
      );
      startup.setupIssue = null;
      await tester.ensureVisible(find.text('Try again'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Active profile: Default'), findsOneWidget);
    });
  }

  testWidgets('storage failure is surfaced and setup can be retried', (
    tester,
  ) async {
    final startup = _Startup(firstRun: true, events: <String>[])
      ..failOnce = true;
    await tester.pumpWidget(
      AppRouter(
        services: AppServices(
          startup: startup,
          profiles: _Profiles(startup.events),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set up Anki'));
    await tester.pumpAndSettle();
    expect(find.text('Storage setup failed'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Active profile: Default'), findsOneWidget);
  });

  testWidgets('startup inspection failure has a specific retry path', (
    tester,
  ) async {
    final events = <String>[];
    final startup = _Startup(firstRun: true, events: events)
      ..failInspectOnce = true;
    await tester.pumpWidget(
      AppRouter(
        services: AppServices(startup: startup, profiles: _Profiles(events)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Startup setup status could not be checked'),
      findsOneWidget,
    );

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Anki'), findsOneWidget);
  });

  testWidgets('profile-load failure retries without repeating storage setup', (
    tester,
  ) async {
    final events = <String>[];
    final startup = _Startup(firstRun: true, events: events);
    final profiles = _Profiles(events)..failNextLoad = true;
    await tester.pumpWidget(
      AppRouter(
        services: AppServices(startup: startup, profiles: profiles),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Set up Anki'));
    await tester.pumpAndSettle();
    expect(find.text('Profiles could not be loaded'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Active profile: Default'), findsOneWidget);
    expect(startup.completionCount, 1);
    expect(events.where((event) => event == 'load').length, 2);
  });

  testWidgets('switch refresh failure hides the stale profile until retry', (
    tester,
  ) async {
    final events = <String>[];
    final profiles = _Profiles(events)
      ..items.add(const ProfileItem(id: ProfileId('p1'), name: 'Work'));
    await tester.pumpWidget(
      AppRouter(
        services: AppServices(
          startup: _Startup(firstRun: false, events: events),
          profiles: profiles,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profiles'));
    await tester.pumpAndSettle();

    profiles.failNextLoad = true;
    await tester.tap(find.byKey(const Key('select-p1')));
    await tester.pumpAndSettle();
    expect(find.text('Profiles could not be loaded'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ListTile>(find.byKey(const Key('select-p1'))).selected,
      isTrue,
    );
  });

  testWidgets('short onboarding viewport keeps setup reachable by scrolling', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 200);
    tester.view.devicePixelRatio = 1;
    final events = <String>[];
    await tester.pumpWidget(
      AppRouter(
        services: AppServices(
          startup: _Startup(firstRun: true, events: events),
          profiles: _Profiles(events),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Set up Anki'));
    await tester.tap(find.text('Set up Anki'));
    await tester.pumpAndSettle();
    expect(find.text('Active profile: Default'), findsOneWidget);
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets(
    'startup and Profiles actions stay reachable at large text on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      tester.view.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
      final events = <String>[];
      final profiles = _Profiles(events);
      await tester.pumpWidget(
        AppRouter(
          services: AppServices(
            startup: _Startup(firstRun: true, events: events),
            profiles: profiles,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final setup = find.text('Set up Anki');
      await tester.ensureVisible(setup);
      expect(tester.takeException(), isNull);
      await tester.tap(setup);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Add profile'));
      await tester.tap(find.byKey(const Key('add-profile')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('profile-name')), 'Keyboard');
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();

      expect(find.text('Keyboard'), findsOneWidget);
      expect(profiles.items.any((item) => item.name == 'Keyboard'), isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'active profile opens the portable deck picker and returns home',
    (tester) async {
      final events = <String>[];
      await tester.pumpWidget(
        AppRouter(
          services: AppServices(
            startup: _Startup(firstRun: false, events: events),
            profiles: _Profiles(events),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open decks'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Decks are unavailable until a collection service is connected.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Active profile: Default'), findsOneWidget);
    },
  );

  testWidgets(
    'Deck Picker opens shared Preferences and returns to the deck route',
    (tester) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      final events = <String>[];
      await tester.pumpWidget(
        AppRouter(
          services: AppServices(
            startup: _Startup(firstRun: false, events: events),
            profiles: _Profiles(events),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open decks'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('deck-picker-preferences')));
      await tester.pumpAndSettle();

      expect(find.text('Preferences'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Nine-point touch gestures'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Nine-point touch gestures'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.byType(DeckPickerScreen), findsOneWidget);
    },
  );

  testWidgets('saved global theme and language restore in AppRouter', (
    tester,
  ) async {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
    final preferences = SharedPreferencesAsync();
    await preferences.setString('appTheme', '2');
    await preferences.setString('language', 'af');
    final events = <String>[];

    await tester.pumpWidget(
      AppRouter(
        services: AppServices(
          startup: _Startup(firstRun: false, events: events),
          profiles: _Profiles(events),
        ),
      ),
    );
    await tester.pumpAndSettle();
    var app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(app.locale, const Locale('af'));

    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(app.locale, const Locale('af'));
  });

  testWidgets('deck route is restored after an app restart', (tester) async {
    final events = <String>[];
    final services = AppServices(
      startup: _Startup(firstRun: false, events: events),
      profiles: _Profiles(events),
    );
    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open decks'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckPickerScreen), findsOneWidget);

    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    expect(find.byType(DeckPickerScreen), findsOneWidget);
  });

  testWidgets('startup completion after removal is safe', (tester) async {
    final startup = _PendingStartup();
    final events = <String>[];
    await tester.pumpWidget(
      AppRouter(
        services: AppServices(startup: startup, profiles: _Profiles(events)),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    startup.firstRun.complete(true);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  test('app browser launch request keeps mapped source precedence', () {
    final request = AppBrowserLaunchRequest.fromInput(
      deepLinkUri: 'anki://browser?search=from-link',
      searchQueryJs: 'from-js',
      allDecks: true,
      cardId: 41,
      actionIsProcessText: true,
      processTextSearch: 'from-text',
      launchDeckId: Int64(7),
    );

    expect(request!.option, const BrowserLaunchDeepLink('from-link'));
    expect(request.launchDeckId, Int64(7));
    expect(
      AppBrowserLaunchRequest.tryDeserialize(request.serialize())!.option,
      const BrowserLaunchDeepLink('from-link'),
    );
  });

  test('app browser launch request restores a card scroll target exactly', () {
    final request = AppBrowserLaunchRequest.fromInput(
      cardId: 9223372036854775807,
    );

    expect(
      AppBrowserLaunchRequest.tryDeserialize(request!.serialize())!.option,
      const BrowserLaunchScrollToCard(9223372036854775807),
    );
  });

  testWidgets('app lifecycle events reach the coordinator in order', (
    tester,
  ) async {
    final events = <AppLifecycleState>[];
    await tester.pumpWidget(
      AppRouter(
        services: AppServices(
          startup: _Startup(firstRun: true, events: <String>[]),
          profiles: _Profiles(<String>[]),
          lifecycleCoordinator: _RecordingLifecycleCoordinator(events),
        ),
      ),
    );
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(events, [
      AppLifecycleState.inactive,
      AppLifecycleState.paused,
      AppLifecycleState.resumed,
    ]);
  });

  testWidgets(
    'lifecycle coordinator failures appear in the app error surface',
    (tester) async {
      final events = <AppLifecycleState>[];
      await tester.pumpWidget(
        AppRouter(
          services: AppServices(
            startup: _Startup(firstRun: true, events: <String>[]),
            profiles: _Profiles(<String>[]),
            lifecycleCoordinator: _RecordingLifecycleCoordinator(
              events,
              failOn: AppLifecycleState.paused,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(events, [AppLifecycleState.paused, AppLifecycleState.resumed]);
      expect(find.text('Bad state: lifecycle failed'), findsOneWidget);
    },
  );

  testWidgets(
    'queued lifecycle notifications stop when the shell is disposed',
    (tester) async {
      final events = <AppLifecycleState>[];
      final coordinator = _BlockingLifecycleCoordinator(events);
      await tester.pumpWidget(
        AppRouter(
          services: AppServices(
            startup: _Startup(firstRun: true, events: <String>[]),
            profiles: _Profiles(<String>[]),
            lifecycleCoordinator: coordinator,
          ),
        ),
      );
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(events, [AppLifecycleState.paused]);

      await tester.pumpWidget(const SizedBox.shrink());
      coordinator.pending.complete();
      await tester.pump();
      expect(events, [AppLifecycleState.paused]);
      expect(tester.takeException(), isNull);
    },
  );

  test('Flutter UI keeps its dependency on the separate pure Dart package', () {
    final appManifest = File('pubspec.yaml').readAsStringSync();
    final domainManifest = File('../../pubspec.yaml').readAsStringSync();

    expect(appManifest, contains('anki_dart:'));
    expect(appManifest, contains('path: ../..'));
    expect(domainManifest, isNot(contains('flutter:')));
  });
}

final class _PendingStartup implements StartupService {
  final firstRun = Completer<bool>();

  @override
  Future<bool> isFirstRun() => firstRun.future;

  @override
  Future<void> completeOnboarding() async {}
}

final class _RecordingLifecycleCoordinator implements AppLifecycleCoordinator {
  _RecordingLifecycleCoordinator(this.events, {this.failOn});

  final List<AppLifecycleState> events;
  final AppLifecycleState? failOn;

  @override
  Future<void> onLifecycleStateChanged(AppLifecycleState state) async {
    events.add(state);
    if (state == failOn) throw StateError('lifecycle failed');
  }
}

final class _BlockingLifecycleCoordinator implements AppLifecycleCoordinator {
  _BlockingLifecycleCoordinator(this.events);

  final List<AppLifecycleState> events;
  final pending = Completer<void>();

  @override
  Future<void> onLifecycleStateChanged(AppLifecycleState state) {
    events.add(state);
    return pending.future;
  }
}

final class _Startup implements StartupService {
  _Startup({required this.firstRun, required this.events});
  final bool firstRun;
  final List<String> events;
  bool failOnce = false;
  WebProfileLockSupportIssue? setupIssue;
  bool failInspectOnce = false;
  bool _completed = false;
  int completionCount = 0;

  @override
  Future<bool> isFirstRun() async {
    events.add('inspect');
    if (failInspectOnce) {
      failInspectOnce = false;
      throw StateError('startup state unavailable');
    }
    return firstRun && !_completed;
  }

  @override
  Future<void> completeOnboarding() async {
    events.add('complete');
    completionCount++;
    if (setupIssue case final issue?) throw WebProfileLockSupportError(issue);
    if (failOnce) {
      failOnce = false;
      throw StateError('storage unavailable');
    }
    _completed = true;
  }
}

final class _Profiles implements ProfileRepository {
  _Profiles(this.events);

  final List<String> events;
  bool failNextLoad = false;
  bool failNextCreate = false;
  bool failNextRename = false;
  bool failNextSwitch = false;
  final items = <ProfileItem>[
    const ProfileItem(id: ProfileId.defaultId, name: 'Default'),
  ];
  ProfileItem active = const ProfileItem(
    id: ProfileId.defaultId,
    name: 'Default',
  );

  @override
  Future<ProfileSnapshot> load() async {
    events.add('load');
    if (failNextLoad) {
      failNextLoad = false;
      throw StateError('profile registry unavailable');
    }
    return ProfileSnapshot(items: items, active: active);
  }

  @override
  Future<void> create(
    ProfileId id,
    ProfileName name, {
    bool isActive = false,
  }) async {
    if (failNextCreate) {
      failNextCreate = false;
      throw StateError('profile create failed');
    }
    final item = ProfileItem(id: id, name: name.value);
    final index = items.indexWhere((profile) => profile.id == id);
    if (index < 0) {
      items.add(item);
    } else {
      items[index] = item;
    }
    if (isActive) active = item;
  }

  @override
  Future<void> rename(ProfileId id, ProfileName name) async {
    if (failNextRename) {
      failNextRename = false;
      throw StateError('profile rename failed');
    }
    final index = items.indexWhere((item) => item.id == id);
    items[index] = ProfileItem(id: id, name: name.value);
    if (active.id == id) active = items[index];
  }

  @override
  Future<void> persistActiveProfile(ProfileId id) async {
    if (failNextSwitch) {
      failNextSwitch = false;
      throw StateError('profile switch failed');
    }
    active = items.singleWhere((item) => item.id == id);
  }

  @override
  Iterable<Future<ProfileSwitchBlockReason?> Function()>
  get profileSwitchChecks => const [];
}
