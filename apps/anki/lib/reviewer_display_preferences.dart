/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/// Validated display settings shared by reviewer UI and preferences.
/// Values are percentages so they remain platform independent.
final class ReviewerDisplayPreferences {
  const ReviewerDisplayPreferences({
    this.cardZoom = defaultZoom,
    this.imageZoom = defaultZoom,
    this.answerButtonSize = defaultButtonSize,
    this.keepScreenOn = false,
  });

  static const defaultZoom = 100;
  static const defaultButtonSize = 100;
  static const minimumCardZoom = 10;
  static const maximumCardZoom = 300;
  static const minimumImageZoom = 50;
  static const maximumImageZoom = 300;
  static const minimumButtonSize = 10;
  static const maximumButtonSize = 200;

  static const cardZoomKey = 'reviewer_card_zoom';
  static const imageZoomKey = 'reviewer_image_zoom';
  static const answerButtonSizeKey = 'reviewer_answer_button_size';
  static const keepScreenOnKey = 'reviewer_keep_screen_on';
  static const legacyCardZoomKey = 'cardZoom';
  static const legacyImageZoomKey = 'imageZoom';
  static const legacyKeepScreenOnKey = 'keepScreenOn';
  static const browserFontKey = 'relativeCardBrowserFontSize';
  static const filenamesKey = 'card_browser_show_media_filenames';
  static const importedPrefix = 'imported_';
  static const legacyPreferenceKeys = <String>{
    '$importedPrefix$cardZoomKey',
    '$importedPrefix$imageZoomKey',
    '$importedPrefix$answerButtonSizeKey',
    '$importedPrefix$keepScreenOnKey',
    '$importedPrefix$browserFontKey',
    '$importedPrefix$filenamesKey',
    ...xmlKeys,
  };
  static const xmlKeys = <String>{
    'answerButtonSize',
    'answerBtnSize',
    legacyCardZoomKey,
    legacyImageZoomKey,
    legacyKeepScreenOnKey,
    browserFontKey,
    filenamesKey,
  };
  static const preferenceKeys = <String>{
    cardZoomKey,
    imageZoomKey,
    answerButtonSizeKey,
    keepScreenOnKey,
    browserFontKey,
    filenamesKey,
  };

  final int cardZoom;
  final int imageZoom;
  final int answerButtonSize;
  final bool keepScreenOn;

  factory ReviewerDisplayPreferences.fromValues(Map<String, Object?> values) {
    int bounded(String key, int fallback, int min, int max) {
      final value = values[key];
      return (value is int ? value : fallback).clamp(min, max);
    }

    return ReviewerDisplayPreferences(
      cardZoom: bounded(
        cardZoomKey,
        defaultZoom,
        minimumCardZoom,
        maximumCardZoom,
      ),
      imageZoom: bounded(
        imageZoomKey,
        defaultZoom,
        minimumImageZoom,
        maximumImageZoom,
      ),
      answerButtonSize: bounded(
        answerButtonSizeKey,
        defaultButtonSize,
        minimumButtonSize,
        maximumButtonSize,
      ),
      keepScreenOn: values[keepScreenOnKey] is bool
          ? values[keepScreenOnKey] as bool
          : false,
    );
  }

  /// Fills absent current keys from AnkiDroid's pre-parity device preferences.
  /// Invalid legacy values and unknown entries are retained untouched; current
  /// keys always win and this projection never writes to storage.
  static Map<String, Object?> withLegacyFallbacks(
    Map<String, Object?> values,
  ) => {
    for (final key in preferenceKeys)
      if (values.containsKey('$importedPrefix$key'))
        key: values['$importedPrefix$key'],
    ...values,
    // Prefer the visible classic percentage over the hidden new-screen key.
    if (!values.containsKey(answerButtonSizeKey))
      if (values['answerButtonSize'] is int)
        answerButtonSizeKey: values['answerButtonSize']
      else if (values['answerBtnSize'] is int)
        answerButtonSizeKey: values['answerBtnSize'],
    if (!values.containsKey(cardZoomKey) &&
        values[legacyCardZoomKey] is int)
      cardZoomKey: values[legacyCardZoomKey],
    if (!values.containsKey(imageZoomKey) &&
        values[legacyImageZoomKey] is int)
      imageZoomKey: values[legacyImageZoomKey],
    if (!values.containsKey(keepScreenOnKey) &&
        values[legacyKeepScreenOnKey] is bool)
      keepScreenOnKey: values[legacyKeepScreenOnKey],
  };
}

/// Serialize platform requests so a late enable cannot outlive the review.
class ReviewWakeLock {
  ReviewWakeLock(this.toggle, this.onFailure);
  final Future<void> Function(bool) toggle;
  final void Function() onFailure;
  bool _requested = false;
  Future<void> _tail = Future.value();
  Future<void> update(bool next) {
    if (next == _requested) return _tail;
    _requested = next;
    return _tail = _tail.then((_) async {
      try {
        await toggle(next);
      } catch (_) {
        onFailure();
      }
    });
  }
}
