/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/reviewer_input_preferences.dart';
import 'package:anki_dart/anki_dart.dart' show TapGestureMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test(
    'loads source keys and supplies the values used by Reviewer gestures',
    () async {
      final store = SharedPreferencesAsync();
      await store.setBool('gestureCornerTouch', true);
      await store.setBool('gestures', true);
      await store.setBool('showAnswerButtons', false);
      await store.setBool('hideHardAndEasy', true);
      await store.setBool('centerVertically', true);
      await store.setString('answerButtonPosition', 'top');
      await store.setInt('swipeSensitivity', 140);
      await store.setInt('doubleTapTimeout', 350);

      final settings = await ReviewerInputPreferences.load(store);
      final parser = settings.toGestureParserConfig(doubleTapEnabled: true);

      expect(settings.gestureCornerTouch, isTrue);
      expect(settings.gesturesEnabled, isTrue);
      expect(settings.showAnswerButtons, isFalse);
      expect(settings.hideHardAndEasy, isTrue);
      expect(settings.centerVertically, isTrue);
      expect(settings.answerButtonPosition, 'top');
      expect(parser.gestureMode, TapGestureMode.ninePoint);
      expect(parser.swipeSensitivity, closeTo(1.4, 0.00001));
      expect(parser.doubleTapTimeout, const Duration(milliseconds: 350));
    },
  );

  test(
    'uses safe defaults and clamps invalid persisted numeric values',
    () async {
      final store = SharedPreferencesAsync();
      await store.setInt('swipeSensitivity', 999);
      await store.setInt('doubleTapTimeout', -4);

      final settings = await ReviewerInputPreferences.load(store);
      const defaultSettings = ReviewerInputPreferences();
      final defaults = defaultSettings.toGestureParserConfig(
        doubleTapEnabled: false,
      );
      final sanitized = settings.toGestureParserConfig(doubleTapEnabled: false);

      expect(defaults.gestureMode, TapGestureMode.fourPoint);
      expect(defaultSettings.gesturesEnabled, isFalse);
      expect(defaultSettings.showAnswerButtons, isTrue);
      expect(defaultSettings.hideHardAndEasy, isFalse);
      expect(defaultSettings.centerVertically, isFalse);
      expect(defaultSettings.answerButtonPosition, 'bottom');
      expect(defaults.swipeSensitivity, 1);
      expect(defaults.doubleTapTimeout, const Duration(milliseconds: 200));
      expect(sanitized.swipeSensitivity, closeTo(1.8, 0.00001));
      expect(sanitized.doubleTapTimeout, Duration.zero);
    },
  );
}
