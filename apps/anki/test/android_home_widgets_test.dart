/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:anki_app/android_home_widgets.dart';
import 'package:anki_app/app_services.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_stub.dart';
import 'package:anki_app/deck_picker_screen.dart' show DeckPickerDeck;
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('test/anki-home-widgets');
  late AndroidHomeWidgetHost host;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    host = AndroidHomeWidgetHost(channel: channel);
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('preserves source widget action and configured deck identity', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'takePendingHomeWidgetLaunch');
          return {
            'action': 'card_analysis',
            'deckId': '9007199254740993',
            'profileId': 'p_1234abcd',
          };
        });

    final launch = await host.takePendingLaunch();
    expect(launch?.action, 'card_analysis');
    expect(launch?.deckId, 9007199254740993);
    expect(launch?.profileId, 'p_1234abcd');
  });

  test('ignores malformed and unknown widget routes', () async {
    final responses = <Object?>[
      {'action': 'unknown'},
      {'action': 'card_analysis', 'deckId': 'not-a-deck'},
      {'action': 'deck_options', 'profileId': 'default'},
      {'action': 'card_analysis', 'deckId': '+7'},
      {'action': 'deck_options', 'deckId': '07'},
      {'action': 'deck_picker', 'profileId': 12},
      {'action': 'add_note', 'profileId': ' profile '},
      {'action': 'add_note', 'deckId': '0'},
      {'action': 'deck_picker', 'profileId': null},
    ];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => responses.removeAt(0));

    expect(await host.takePendingLaunch(), isNull);
    expect(await host.takePendingLaunch(), isNull);
    expect(await host.takePendingLaunch(), isNull);
    expect(await host.takePendingLaunch(), isNull);
    expect(await host.takePendingLaunch(), isNull);
    expect(await host.takePendingLaunch(), isNull);
    expect(await host.takePendingLaunch(), isNull);
    final addNote = await host.takePendingLaunch();
    expect(addNote?.action, 'add_note');
    expect(addNote?.deckId, isNull);
    expect((await host.takePendingLaunch())?.action, 'deck_picker');
  });

  test(
    'empty-deck options launches retain deck and owner profile identity',
    () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            expect(call.method, 'takePendingHomeWidgetLaunch');
            return {
              'action': 'deck_options',
              'deckId': '9007199254740995',
              'profileId': 'p_89abcdef',
            };
          });

      final launch = await host.takePendingLaunch();
      expect(launch?.action, 'deck_options');
      expect(launch?.deckId, 9007199254740995);
      expect(launch?.profileId, 'p_89abcdef');
    },
  );

  test('Core deck projection preserves counts, hierarchy, and exact IDs', () {
    final data = androidWidgetDeckData(
      DeckPickerDeck(
        id: 1,
        exactId: Int64.parseInt('9007199254740993'),
        name: 'Parent',
        newCount: 2,
        learningCount: 3,
        reviewCount: 4,
        children: const [
          DeckPickerDeck(id: 2, name: 'Parent::Child', reviewCount: 5),
        ],
      ),
    );

    expect(data['deckId'], '9007199254740993');
    expect(data['newCount'], 2);
    expect(data['learnCount'], 3);
    expect(data['reviewCount'], 4);
    expect((data['children'] as List).single, {
      'deckId': '2',
      'name': 'Parent::Child',
      'newCount': 0,
      'learnCount': 0,
      'reviewCount': 5,
      'children': const <Object?>[],
    });
  });

  test('snapshot timestamps normalize non-UTC local time to UTC', () {
    final local = DateTime.parse('2026-12-08T18:30:00+05:30');
    final snapshotAt = androidWidgetSnapshotAt(local);

    expect(snapshotAt, endsWith('Z'));
    expect(DateTime.parse(snapshotAt).toUtc(), local.toUtc());
    expect(DateTime.parse(snapshotAt).isUtc, isTrue);
  });

  test(
    'refresh publishes unavailable state instead of retaining old counts',
    () async {
      Map<Object?, Object?>? published;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            expect(call.method, 'publishSnapshot');
            published = Map<Object?, Object?>.from(call.arguments as Map);
            return null;
          });

      await host.refreshFromCore(
        AppServices(startup: _Startup(), profiles: _Profiles()),
      );

      expect(published?['status'], 'unavailable');
      expect(published?['reason'], 'core-not-active');
    },
  );

  test('background refresh loads active-profile counts through Core', () async {
    final backend = _WidgetCoreBackend();
    final profile = const ProfileItem(id: ProfileId.defaultId, name: 'Default');
    final services = AppServices(
      startup: _Startup(),
      profiles: _ActiveProfiles(profile),
      collections: CollectionRuntime(
        locationForProfile: (_) async => '/unused/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, backend, path) =>
            backend.openCollection(
              collectionPath: path,
              mediaFolderPath: '$path.media',
              mediaDbPath: '$path.media.db',
            ),
      ),
    );

    final snapshot = await loadAndroidHomeWidgetSnapshot(services);

    expect(snapshot['status'], 'ready');
    expect(snapshot['profileId'], ProfileId.defaultId.value);
    final deck = (snapshot['decks'] as List).single as Map;
    expect(deck['deckId'], '9007199254740993');
    expect(deck['newCount'], 2);
    expect(deck['learnCount'], 3);
    expect(deck['reviewCount'], 4);
    expect(backend.opened, isTrue);
    expect(backend.closed, isTrue);
  });
}

final class _Startup implements StartupService {
  @override
  Future<bool> isFirstRun() async => false;

  @override
  Future<void> completeOnboarding() async {}
}

final class _Profiles implements ProfileRepository {
  @override
  Future<ProfileSnapshot> load() async =>
      ProfileSnapshot(items: const [], active: null);

  @override
  Future<void> create(
    ProfileId id,
    ProfileName name, {
    bool isActive = false,
  }) async {}

  @override
  Future<void> rename(ProfileId id, ProfileName name) async {}

  @override
  Future<void> persistActiveProfile(ProfileId id) async {}

  @override
  Iterable<Future<ProfileSwitchBlockReason?> Function()>
  get profileSwitchChecks => const [];
}

final class _ActiveProfiles implements ProfileRepository {
  const _ActiveProfiles(this.profile);

  final ProfileItem profile;

  @override
  Future<ProfileSnapshot> load() async =>
      ProfileSnapshot(items: [profile], active: profile);

  @override
  Future<void> create(
    ProfileId id,
    ProfileName name, {
    bool isActive = false,
  }) async {}

  @override
  Future<void> rename(ProfileId id, ProfileName name) async {}

  @override
  Future<void> persistActiveProfile(ProfileId id) async {}

  @override
  Iterable<Future<ProfileSwitchBlockReason?> Function()>
  get profileSwitchChecks => const [];
}

final class _WidgetCoreBackend implements CoreBackendTransport {
  bool opened = false;
  bool closed = false;

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {
    opened = true;
  }

  @override
  Future<void> closeCollection() async {
    closed = true;
  }

  @override
  Future<void> close() async {}

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) async => Uint8List(0);

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    if (serviceId == 7 && methodId == 4) {
      return decks.DeckTreeNode(
        children: [
          decks.DeckTreeNode(
            deckId: Int64.parseInt('9007199254740993'),
            name: 'Review deck',
            newCount: 2,
            learnCount: 3,
            reviewCount: 4,
          ),
        ],
      ).writeToBuffer();
    }
    if (serviceId == 7 && methodId == 23) {
      return decks.Deck(id: Int64.ONE, name: 'Default').writeToBuffer();
    }
    if (serviceId == 29 && methodId == 1) {
      return search.SearchResponse().writeToBuffer();
    }
    if (serviceId == 13 && methodId == 2) {
      return scheduler.SchedTimingTodayResponse(
        nextDayAt: Int64(
          DateTime.now()
                  .add(const Duration(hours: 12))
                  .millisecondsSinceEpoch ~/
              1000,
        ),
      ).writeToBuffer();
    }
    throw StateError('Unexpected Core service $serviceId method $methodId');
  }
}
