/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/global_preferences_screen.dart';
import 'package:anki_app/reviewer_display_preferences.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('display preferences bound invalid scales and preserve defaults', () {
    final display = ReviewerDisplayPreferences.fromValues({
      'reviewer_card_zoom': -100,
      'reviewer_image_zoom': 900,
      'reviewer_answer_button_size': 'bad',
      'reviewer_keep_screen_on': 1,
    });
    expect(
      [
        display.cardZoom,
        display.imageZoom,
        display.answerButtonSize,
        display.keepScreenOn,
      ],
      [50, 200, 100, false],
    );
  });
  test('legacy reviewer display keys are fallback-only and read-only', () {
    final source = <String, Object?>{
      'cardZoom': 125,
      'imageZoom': 'invalid',
      'keepScreenOn': true,
      'unknownLegacyValue': 'preserved',
      'reviewer_card_zoom': 150,
    };
    final projected = ReviewerDisplayPreferences.withLegacyFallbacks(source);
    final display = ReviewerDisplayPreferences.fromValues(projected);
    expect(display.cardZoom, 150); // Current preference takes precedence.
    expect(display.imageZoom, 100); // Invalid old value is ignored.
    expect(display.keepScreenOn, isTrue);
    expect(projected['imageZoom'], 'invalid');
    expect(projected['unknownLegacyValue'], 'preserved');
    expect(source, isNot(contains('reviewer_image_zoom')));

    final fallback = ReviewerDisplayPreferences.fromValues(
      ReviewerDisplayPreferences.withLegacyFallbacks({
        'cardZoom': 125,
        'imageZoom': 90,
      }),
    );
    expect(fallback.cardZoom, 125);
    expect(fallback.imageZoom, 90);
  });
  test(
    'screen awake requests are ordered and failures do not block release',
    () async {
      final calls = <bool>[];
      var errors = 0;
      final wake = ReviewWakeLock((value) async {
        calls.add(value);
        if (value) throw UnsupportedError('device');
      }, () => errors++);
      final enable = wake.update(true);
      await wake.update(false);
      await enable;
      expect(calls, [true, false]);
      expect(errors, 1);
    },
  );
  testWidgets('reading size restores and resets persisted zoom', (
    tester,
  ) async {
    final store = SharedPreferencesAsync();
    await store.setInt('reviewer_card_zoom', 150);
    await tester.pumpWidget(_app(const GlobalPreferencesScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Reading and display'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Reading and display'));
    await tester.pumpAndSettle();
    expect(find.text('Card text size: 150%'), findsOneWidget);
    final reset = find.byTooltip('Card text size – Reset to 100%');
    await tester.ensureVisible(reset);
    await tester.pumpAndSettle();
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(await store.getInt('reviewer_card_zoom'), 100);
    final slider = find.descendant(
      of: find.byKey(const ValueKey('reviewer_card_zoom')),
      matching: find.byType(Slider),
    );
    final semantics = tester.getSemantics(slider);
    expect(semantics.label, contains('Card text size'));
    expect(semantics.value, '100%');
    final format = tester.widget<Slider>(slider).semanticFormatterCallback!;
    expect([format(50), format(200)], ['50%', '200%']);
  });
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('defaults load and controls persist compatible gesture keys', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final preferences = SharedPreferencesAsync();
    await tester.pumpWidget(_app(const GlobalPreferencesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Preferences'), findsOneWidget);
    expect(await preferences.getBool('gestures'), isNull);
    expect(await preferences.getBool('gestureCornerTouch'), isNull);

    await tester.tap(find.byKey(const ValueKey('gestures-enabled')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('gestures'), isTrue);

    await tester.tap(find.byKey(const ValueKey('gesture-corner-touch')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('gestureCornerTouch'), isTrue);

    expect(find.text('Show audio replay control'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('show-audio-play-buttons')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('showAudioPlayButtons'), isFalse);

    await tester.tap(find.byKey(const ValueKey('hide-hard-and-easy')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('hideHardAndEasy'), isTrue);

    await tester.tap(find.byKey(const ValueKey('show-answer-buttons')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('showAnswerButtons'), isFalse);
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const ValueKey('hide-hard-and-easy')),
          )
          .onChanged,
      isNull,
    );

    await tester.tap(find.byKey(const ValueKey('center-vertically')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('centerVertically'), isTrue);
    await tester.tap(find.byKey(const ValueKey('answer-button-position')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(await preferences.getString('answerButtonPosition'), 'top');

    await tester.drag(
      find.byKey(const ValueKey('swipe-sensitivity')),
      const Offset(70, 0),
    );
    await tester.pumpAndSettle();
    final sensitivity = await preferences.getInt('swipeSensitivity');
    expect(sensitivity, inInclusiveRange(20, 180));

    await tester.drag(
      find.byKey(const ValueKey('double-tap-timeout')),
      const Offset(70, 0),
    );
    await tester.pumpAndSettle();
    final timeout = await preferences.getInt('doubleTapTimeout');
    expect(timeout, inInclusiveRange(0, 1000));
    expect(timeout! % 10, 0);

    await tester.tap(
      find.byKey(const ValueKey('show-browser-media-filenames')),
    );
    await tester.pumpAndSettle();
    expect(
      await preferences.getBool('card_browser_show_media_filenames'),
      isTrue,
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('browser-font-size')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(
      find.byKey(const ValueKey('browser-font-size')),
      const Offset(70, 0),
    );
    await tester.pumpAndSettle();
    final browserFontSize = await preferences.getInt(
      'relativeCardBrowserFontSize',
    );
    expect(browserFontSize, inInclusiveRange(10, 200));
  });

  testWidgets('preferences layout fits narrow and wide viewports', (
    tester,
  ) async {
    tester.view.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [const Size(320, 640), const Size(1200, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(_app(const GlobalPreferencesScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const ValueKey('app-theme')));
      expect(find.byKey(const ValueKey('app-language')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets(
    'theme and language retain the AnkiDroid keys and update app consumers',
    (tester) async {
      final preferences = SharedPreferencesAsync();
      ThemeMode? changedTheme;
      Locale? changedLocale;
      await tester.pumpWidget(
        _app(
          GlobalPreferencesScreen(
            preferences: preferences,
            onThemeModeChanged: (value) => changedTheme = value,
            onLocaleChanged: (value) => changedLocale = value,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('app-theme')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark').last);
      await tester.pumpAndSettle();
      expect(await preferences.getString('appTheme'), '2');
      expect(changedTheme, ThemeMode.dark);

      await tester.tap(find.byKey(const ValueKey('app-language')));
      await tester.pumpAndSettle();
      final afOption = find.byKey(const ValueKey('language-option-af'));
      await tester.ensureVisible(afOption);
      await tester.pumpAndSettle();
      // Flutter's dropdown overlay reuses a clipped list item render object;
      // the selected menu route still handles this gesture at the item center.
      await tester.tap(afOption, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(await preferences.getString('language'), 'af');
      expect(changedLocale, const Locale('af'));
    },
  );
}

Widget _app(Widget home) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);
