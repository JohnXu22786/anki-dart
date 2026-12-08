/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart'
    show GestureParserConfig, TapGestureMode;
import 'package:shared_preferences/shared_preferences.dart';

/// Validated AnkiDroid-compatible gesture preferences consumed by Reviewer.
final class ReviewerInputPreferences {
  const ReviewerInputPreferences({
    this.gesturesEnabled = false,
    this.gestureCornerTouch = false,
    this.showAudioPlayButtons = true,
    this.showAnswerButtons = true,
    this.hideHardAndEasy = false,
    this.centerVertically = false,
    this.answerButtonPosition = 'bottom',
    this.showTopbar = true,
    this.swipeSensitivity = defaultSwipeSensitivity,
    this.doubleTapTimeout = defaultDoubleTapTimeout,
  });

  static const gesturesEnabledKey = 'gestures';
  static const gestureCornerTouchKey = 'gestureCornerTouch';
  static const showAudioPlayButtonsKey = 'showAudioPlayButtons';
  static const showAnswerButtonsKey = 'showAnswerButtons';
  static const hideHardAndEasyKey = 'hideHardAndEasy';
  static const centerVerticallyKey = 'centerVertically';
  static const answerButtonPositionKey = 'answerButtonPosition';
  static const showTopbarKey = 'showTopbar';
  static const swipeSensitivityKey = 'swipeSensitivity';
  static const doubleTapTimeoutKey = 'doubleTapTimeout';
  static const preferenceKeys = {
    gesturesEnabledKey,
    gestureCornerTouchKey,
    showAudioPlayButtonsKey,
    showAnswerButtonsKey,
    hideHardAndEasyKey,
    centerVerticallyKey,
    answerButtonPositionKey,
    showTopbarKey,
    swipeSensitivityKey,
    doubleTapTimeoutKey,
  };

  static const defaultSwipeSensitivity = 100;
  static const minimumSwipeSensitivity = 20;
  static const maximumSwipeSensitivity = 180;
  static const defaultDoubleTapTimeout = 200;
  static const minimumDoubleTapTimeout = 0;
  static const maximumDoubleTapTimeout = 1000;

  final bool gesturesEnabled;
  final bool gestureCornerTouch;
  final bool showAudioPlayButtons;
  final bool showAnswerButtons;
  final bool hideHardAndEasy;
  final bool centerVertically;
  final String answerButtonPosition;
  final bool showTopbar;
  final int swipeSensitivity;
  final int doubleTapTimeout;

  static Future<ReviewerInputPreferences> load(
    SharedPreferencesAsync preferences,
  ) async {
    final values = await preferences.getAll(allowList: preferenceKeys);
    return fromValues(values);
  }

  static ReviewerInputPreferences fromValues(Map<String, Object?> values) {
    final sensitivity = values[swipeSensitivityKey];
    final timeout = values[doubleTapTimeoutKey];
    return ReviewerInputPreferences(
      gesturesEnabled: values[gesturesEnabledKey] is bool
          ? values[gesturesEnabledKey] as bool
          : false,
      gestureCornerTouch: values[gestureCornerTouchKey] is bool
          ? values[gestureCornerTouchKey] as bool
          : false,
      showAudioPlayButtons: values[showAudioPlayButtonsKey] is bool
          ? values[showAudioPlayButtonsKey] as bool
          : true,
      showAnswerButtons: values[showAnswerButtonsKey] is bool
          ? values[showAnswerButtonsKey] as bool
          : true,
      hideHardAndEasy: values[hideHardAndEasyKey] is bool
          ? values[hideHardAndEasyKey] as bool
          : false,
      centerVertically: values[centerVerticallyKey] is bool
          ? values[centerVerticallyKey] as bool
          : false,
      answerButtonPosition: switch (values[answerButtonPositionKey]) {
        'top' => 'top',
        'none' => 'none',
        _ => 'bottom',
      },
      showTopbar: values[showTopbarKey] is bool
          ? values[showTopbarKey] as bool
          : true,
      swipeSensitivity:
          (sensitivity is int ? sensitivity : defaultSwipeSensitivity).clamp(
            minimumSwipeSensitivity,
            maximumSwipeSensitivity,
          ),
      doubleTapTimeout: (timeout is int ? timeout : defaultDoubleTapTimeout)
          .clamp(minimumDoubleTapTimeout, maximumDoubleTapTimeout),
    );
  }

  GestureParserConfig toGestureParserConfig({required bool doubleTapEnabled}) =>
      GestureParserConfig(
        isDoubleTapEnabled: doubleTapEnabled,
        gestureMode: gestureCornerTouch
            ? TapGestureMode.ninePoint
            : TapGestureMode.fourPoint,
        swipeSensitivity: swipeSensitivity / 100,
        doubleTapTimeout: Duration(milliseconds: doubleTapTimeout),
      );
}
