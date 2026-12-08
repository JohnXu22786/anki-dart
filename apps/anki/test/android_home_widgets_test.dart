/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/android_home_widgets.dart';
import 'package:anki_app/deck_picker_screen.dart' show DeckPickerDeck;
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
          return {'action': 'card_analysis', 'deckId': '9007199254740993'};
        });

    final launch = await host.takePendingLaunch();
    expect(launch?.action, 'card_analysis');
    expect(launch?.deckId, 9007199254740993);
  });

  test('ignores malformed and unknown widget routes', () async {
    final responses = <Object?>[
      {'action': 'unknown'},
      {'action': 'card_analysis', 'deckId': 'not-a-deck'},
      {'action': 'add_note', 'deckId': '0'},
    ];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => responses.removeAt(0));

    expect(await host.takePendingLaunch(), isNull);
    expect(await host.takePendingLaunch(), isNull);
    final addNote = await host.takePendingLaunch();
    expect(addNote?.action, 'add_note');
    expect(addNote?.deckId, isNull);
  });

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
}
