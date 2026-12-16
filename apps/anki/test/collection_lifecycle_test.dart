/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';
import 'package:flutter/services.dart';

import 'package:anki_app/app.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/anki_dart.dart'
    show BrowserSortCollectionOrdering, ReviewDeckExternalLaunch, ShortcutData;
import 'package:anki_dart/profile_onboarding.dart'
    show ProfileId, ProfileName, ProfileNameValid;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

void main() {
  late Directory directory;
  late _MemoryStore store;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    directory = await Directory.systemTemp.createTemp('anki-collection-app-');
    store = _MemoryStore();
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  testWidgets('first run creates a collection and the next launch reopens it', (
    tester,
  ) async {
    var services = _services(directory, store);
    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set up Anki'));
    await tester.pumpAndSettle();

    expect(find.text('Active profile: Default'), findsOneWidget);
    expect(services.collections.isInitialized, isTrue);
    final firstStorage = services.collections.storage!;
    expect(await firstStorage.queryInt('select ver from col'), 18);
    expect(await firstStorage.queryInt('select count(*) from decks'), 1);
    expect(await firstStorage.queryInt('select count(*) from notetypes'), 6);
    expect(services.deckPicker, isA<CollectionDeckPickerRepository>());
    expect((await services.deckPicker.loadDecks()).map((deck) => deck.name), [
      'Default',
    ]);
    await tester.tap(find.text('Open decks'));
    await tester.pumpAndSettle();
    expect(find.text('Default'), findsOneWidget);
    final secondDeck = await firstStorage.getOrCreateNormalDeck('Second');
    await expectLater(
      services.deckPicker.study(secondDeck.id.toInt()),
      throwsUnsupportedError,
    );
    expect(services.deckPicker.currentDeckId, 1);
    await services.collections.close();

    await tester.pumpWidget(const SizedBox.shrink());
    services = _services(directory, store);
    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();

    expect(find.text('Active profile: Default'), findsOneWidget);
    expect(
      await services.collections.storage!.queryInt('select ver from col'),
      18,
    );
    expect(
      await services.collections.storage!.queryInt(
        'select count(*) from decks',
      ),
      2,
    );
    expect(
      await services.collections.storage!.queryInt(
        'select count(*) from notetypes',
      ),
      6,
    );
  });

  testWidgets('duplicate shortcut delivery coalesces only within a frame', (
    tester,
  ) async {
    final shortcuts = _DeckShortcutFake();
    final services = _services(directory, store, deckShortcuts: shortcuts);
    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set up Anki'));
    await tester.pumpAndSettle();
    shortcuts.deliver(ReviewDeckExternalLaunch(0));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewerScreen), findsNothing);
    shortcuts.deliver(ReviewDeckExternalLaunch(1));
    shortcuts.deliver(ReviewDeckExternalLaunch(1));
    await tester.pumpAndSettle();
    int generation() => tester
        .widget<DeckPickerScreen>(find.byType(DeckPickerScreen))
        .reviewLaunchGeneration;
    expect(generation(), 1);
    shortcuts.deliver(ReviewDeckExternalLaunch(1));
    await tester.pumpAndSettle();
    expect(generation(), 2);
  });
  testWidgets(
    'cold shortcut launch selects its deck in the active profile Reviewer',
    (tester) async {
      final shortcuts = _DeckShortcutFake(pending: ReviewDeckExternalLaunch(1));
      final services = _services(directory, store, deckShortcuts: shortcuts);
      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set up Anki'));
      await tester.pumpAndSettle();

      expect(services.collections.storage!.currentDeckId, Int64.ONE);
      expect(find.byType(DeckPickerScreen), findsOneWidget);
      expect(find.byType(ReviewerScreen), findsOneWidget);
    },
  );

  testWidgets('restored app drains a shortcut launch after browser check', (
    tester,
  ) async {
    final shortcuts = _DeckShortcutFake();
    final services = _services(directory, store, deckShortcuts: shortcuts);
    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set up Anki'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewerScreen), findsNothing);

    shortcuts.pending = ReviewDeckExternalLaunch(1);
    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(services.collections.storage!.currentDeckId, Int64.ONE);
    expect(find.byType(ReviewerScreen), findsOneWidget);
  });

  testWidgets('Deck Picker study selection survives collection reopen', (
    tester,
  ) async {
    var services = _services(directory, store);
    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set up Anki'));
    await tester.pumpAndSettle();

    final storage = services.collections.storage!;
    final deck = await storage.getOrCreateNormalDeck('Remembered study deck');
    final repository = services.deckPicker as CollectionDeckPickerRepository;
    await repository.selectStudyDeck(
      DeckPickerDeck(id: deck.id.toInt(), exactId: deck.id, name: deck.name),
    );
    expect(storage.currentDeckId, deck.id);
    await services.collections.close();

    await tester.pumpWidget(const SizedBox.shrink());
    services = _services(directory, store);
    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();

    expect(services.collections.storage!.currentDeckId, deck.id);
  });

  testWidgets('Deck Picker browsing opens the shared Card Browser route', (
    tester,
  ) async {
    final services = _services(directory, store);
    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set up Anki'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open decks'));
    await tester.pumpAndSettle();
    expect((await services.cardBrowser.search('missing')).rows, isEmpty);
    expect(
      (await services.cardBrowser.updateSort(
        const BrowserSortCollectionOrdering(key: 'noteFld', reverse: false),
      )).rows,
      isEmpty,
    );
    await tester.tap(find.byTooltip('More actions for Default'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse cards'));
    await tester.pumpAndSettle();

    expect(find.byType(CardBrowserScreen), findsOneWidget);
    expect(find.text('No cards found'), findsOneWidget);
    expect(find.byKey(const ValueKey('browser-row-1')), findsNothing);
    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<CardBrowserScreen>(find.byType(CardBrowserScreen))
          .launchDeckId,
      Int64.ONE,
    );
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    expect(find.byType(DeckPickerScreen), findsOneWidget);
  });

  testWidgets('Android cold and warm searches drain once and respect profiles',
      (tester) async {
    final profiles = SharedProfileRuntime(store);
    await profiles.create(
      const ProfileId('work'),
      (ProfileName.validate('Work') as ProfileNameValid).name,
    );
    await profiles.completeOnboarding();
    const channel = MethodChannel('net.anki/external_launch');
    final messenger = tester.binding.defaultBinaryMessenger;
    final pending = ['dog'];
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'clearExternalLaunches') {
        pending.clear();
        return null;
      }
      if (call.method == 'ackExternalLaunch') {
        if (call.arguments != pending.first) throw StateError("Unexpected launch ID");
        pending.removeAt(0);
        return null;
      }
      if (pending.isEmpty) return null;
      return {
        'id': pending.first,
        'payload': pending.first == 'share'
            ? {'text': 'a\tb'}
            : {'url': 'anki://x-callback-url/browser?search=${pending.first}'},
      };
    });
    await tester.pumpWidget(AppRouter(services: _services(directory, store)));
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('browser-search'));
    expect(tester.widget<TextField>(search).controller!.text, 'dog');
    await tester.enterText(search, 'cat');
    pending.add('dog');
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall('available')),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, 'dog');
    await tester.enterText(search, 'cat');
    // Saved searches replace controller text without calling TextField.onChanged.
    tester.widget<TextField>(search).controller!.text = 'saved';
    pending.add('share');
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall('available')),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('Open shared content?'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, 'saved');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(CardBrowserScreen), findsNothing);
    await tester.tap(find.text('Profiles'));
    await tester.pumpAndSettle();
    pending.add('old');
    await tester.tap(find.byKey(const Key('select-work')));
    await tester.pumpAndSettle();
    expect(pending, isEmpty);
    expect(find.byType(CardBrowserScreen), findsNothing);
  });

  testWidgets(
    'pending browser launch waits for collection readiness and restores once',
    (tester) async {
      late AppServices services;
      final requestSource = _QueuedAppRouteRequests(
        AppBrowserLaunchRequest.fromInput(
          searchQueryJs: 'from-js',
          allDecks: false,
          launchDeckId: Int64.ONE,
        )!,
        isReady: () => services.collections.isInitialized,
      );
      services = _services(directory, store, routeRequests: requestSource);
      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      expect(requestSource.takeCount, 0);
      expect(find.text('Welcome to Anki'), findsOneWidget);

      await tester.tap(find.text('Set up Anki'));
      await tester.pumpAndSettle();
      expect(requestSource.takeCount, 1);
      expect(requestSource.readyWhenTaken, [true]);
      expect(find.byType(CardBrowserScreen), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('browser-search')))
            .controller!
            .text,
        'from-js',
      );
      expect(
        await (services.cardBrowser as CardBrowserDeckSelectionController)
            .loadSelectedBrowserDeck(),
        Int64.ONE,
      );

      await tester.restartAndRestore();
      await tester.pumpAndSettle();
      expect(find.byType(CardBrowserScreen), findsOneWidget);
      expect(requestSource.takeCount, 1);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('browser-search')))
            .controller!
            .text,
        'from-js',
      );
    },
  );

  testWidgets(
    'ready app routes card-scroll launch through browser controller',
    (tester) async {
      final profiles = SharedProfileRuntime(store);
      await profiles.completeOnboarding();
      late AppServices services;
      final requestSource = _QueuedAppRouteRequests(
        AppBrowserLaunchRequest.fromInput(cardId: 41, launchDeckId: Int64.ONE)!,
        isReady: () => services.collections.isInitialized,
      );
      services = _services(directory, store, routeRequests: requestSource);

      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      expect(find.byType(CardBrowserScreen), findsOneWidget);
      expect(requestSource.takeCount, 1);
      expect(requestSource.readyWhenTaken, [true]);
      expect(
        (services.cardBrowser as CardBrowserLaunchRequestController)
            .launchCardIdToBeScrolledTo,
        41,
      );

      await tester.restartAndRestore();
      await tester.pumpAndSettle();
      expect(requestSource.takeCount, 1);
      expect(
        (services.cardBrowser as CardBrowserLaunchRequestController)
            .launchCardIdToBeScrolledTo,
        41,
      );
    },
  );

  testWidgets('mapped all-decks launch overrides the requested deck', (
    tester,
  ) async {
    final profiles = SharedProfileRuntime(store);
    await profiles.completeOnboarding();
    late AppServices services;
    final requestSource = _QueuedAppRouteRequests(
      AppBrowserLaunchRequest.fromInput(
        searchQueryJs: 'all cards',
        allDecks: true,
        launchDeckId: Int64.ONE,
      )!,
      isReady: () => services.collections.isInitialized,
    );
    services = _services(directory, store, routeRequests: requestSource);

    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();
    expect(find.byType(CardBrowserScreen), findsOneWidget);
    expect(
      await (services.cardBrowser as CardBrowserDeckSelectionController)
          .loadSelectedBrowserDeck(),
      isNull,
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('browser-search')))
          .controller!
          .text,
      'all cards',
    );
  });

  testWidgets(
    'switch flushes old collection before selection and opens target',
    (tester) async {
      final events = <String>[];
      final profileStore = _MemoryStore(events: events);
      final profiles = SharedProfileRuntime(profileStore);
      await profiles.create(
        const ProfileId('work'),
        (ProfileName.validate('Work') as ProfileNameValid).name,
      );
      await profiles.completeOnboarding();
      final services = _services(directory, profileStore, events: events);
      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      events.clear();

      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('select-work')));
      await tester.pumpAndSettle();

      final oldFlush = events.indexOf('flush:default');
      final selectionWrite = events.indexOf('persist');
      final targetOpen = events.indexOf('open:work');
      expect(oldFlush, greaterThanOrEqualTo(0));
      expect(selectionWrite, greaterThan(oldFlush));
      expect(targetOpen, greaterThan(selectionWrite));
      expect(
        tester.widget<ListTile>(find.byKey(const Key('select-work'))).selected,
        isTrue,
      );
    },
  );

  testWidgets(
    'default lifecycle handling flushes and retries collection writes',
    (tester) async {
      final events = <String>[];
      var failFlush = false;
      final services = _services(
        directory,
        store,
        events: events,
        flushFailure: () =>
            failFlush ? StateError('lifecycle flush failed') : null,
      );
      await tester.pumpWidget(AppRouter(services: services));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set up Anki'));
      await tester.pumpAndSettle();
      events.clear();

      failFlush = true;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      expect(events, ['flush:default']);

      failFlush = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(events, ['flush:default', 'flush:default']);
    },
  );

  testWidgets('creation failures retry and invalid collection bytes survive', (
    tester,
  ) async {
    final events = <String>[];
    var failOpenOnce = true;
    final collections = CollectionRuntime(
      locationForProfile: (id) async {
        return '${directory.path}/${id.value}.anki2';
      },
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (location) {
          events.add('open');
          if (failOpenOnce) {
            failOpenOnce = false;
            throw StateError('transient database open failure');
          }
          return sqlite.sqlite3.open(location);
        },
      ),
    );
    final profiles = SharedProfileRuntime(store);
    final services = AppServices(
      startup: profiles,
      profiles: profiles,
      collections: collections,
    );
    await tester.pumpWidget(AppRouter(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Set up Anki'));
    await tester.pumpAndSettle();
    expect(find.text('Collection could not be opened'), findsOneWidget);
    expect(collections.storage, isNull);
    expect(collections.isInitialized, isFalse);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Active profile: Default'), findsOneWidget);
    expect(collections.isInitialized, isTrue);
    expect(
      await collections.storage!.queryInt('select count(*) from decks'),
      1,
    );

    await collections.close();
    final path = '${directory.path}/corrupt.anki2';
    final originalBytes = [
      0x6e,
      0x6f,
      0x74,
      0x2d,
      0x73,
      0x71,
      0x6c,
      0x69,
      0x74,
      0x65,
    ];
    await tester.runAsync(() => File(path).writeAsBytes(originalBytes));
    final corruptRuntime = CollectionRuntime(
      locationForProfile: (_) async => path,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (location) => sqlite.sqlite3.open(location),
      ),
    );
    final corruptServices = AppServices(
      startup: profiles,
      profiles: profiles,
      collections: corruptRuntime,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(AppRouter(services: corruptServices));
    await tester.pumpAndSettle();
    expect(find.text('Collection could not be opened'), findsOneWidget);
    expect(corruptRuntime.isInitialized, isFalse);
    expect(
      await tester.runAsync(() => File(path).readAsBytes()),
      originalBytes,
    );
  });
}

AppServices _services(
  Directory directory,
  _MemoryStore store, {
  List<String>? events,
  AppRouteRequestSource? routeRequests,
  DeckShortcutHost? deckShortcuts,
  Object? Function()? flushFailure,
}) {
  final profiles = SharedProfileRuntime(store);
  return AppServices(
    startup: profiles,
    profiles: profiles,
    routeRequests: routeRequests,
    deckShortcuts: deckShortcuts,
    collections: CollectionRuntime(
      locationForProfile: (id) async {
        return '${directory.path}/${id.value}.anki2';
      },
      createDriver: () async {
        var openedPath = '';
        return CollectionSqliteDriver(
          openDatabase: (location) {
            openedPath = location;
            events?.add('open:${location.split('/').last.split('.').first}');
            return sqlite.sqlite3.open(location);
          },
          flush: () {
            events?.add('flush:${openedPath.split('/').last.split('.').first}');
            final error = flushFailure?.call();
            if (error != null) throw error;
          },
        );
      },
    ),
  );
}

final class _DeckShortcutFake implements DeckShortcutHost {
  _DeckShortcutFake({this.pending});

  ReviewDeckExternalLaunch? pending;
  void Function(ReviewDeckExternalLaunch destination)? callback;

  void deliver(ReviewDeckExternalLaunch destination) {
    final currentCallback = callback;
    if (currentCallback == null) {
      pending = destination;
    } else {
      currentCallback(destination);
    }
  }

  @override
  Future<bool> get isSupported async => true;

  @override
  Future<DeckShortcutPinResult> requestPin(
    ShortcutData shortcut, {
    required bool isNormalDeck,
  }) async => const DeckShortcutPinResult(DeckShortcutPinStatus.requested);

  @override
  void setOnReviewDeckLaunch(
    void Function(ReviewDeckExternalLaunch destination)? callback,
  ) {
    this.callback = callback;
  }

  @override
  Future<ReviewDeckExternalLaunch?> takePendingReviewDeckLaunch() async {
    final launch = pending;
    pending = null;
    return launch;
  }
}

final class _QueuedAppRouteRequests implements AppRouteRequestSource {
  _QueuedAppRouteRequests(this.request, {required this.isReady});

  final AppBrowserLaunchRequest request;
  final bool Function() isReady;
  int takeCount = 0;
  final readyWhenTaken = <bool>[];

  @override
  Future<AppBrowserLaunchRequest?> takePendingBrowserLaunchRequest() async {
    takeCount++;
    readyWhenTaken.add(isReady());
    return takeCount == 1 ? request : null;
  }
}

final class _MemoryStore implements AppKeyValueStore {
  _MemoryStore({this.events});

  final Map<String, String> values = {};
  final List<String>? events;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
    events?.add('persist');
  }
}
