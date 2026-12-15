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
  static const minimumZoom = 50;
  static const maximumZoom = 200;
  static const minimumButtonSize = 80;
  static const maximumButtonSize = 160;

  static const cardZoomKey = 'reviewer_card_zoom';
  static const imageZoomKey = 'reviewer_image_zoom';
  static const answerButtonSizeKey = 'reviewer_answer_button_size';
  static const keepScreenOnKey = 'reviewer_keep_screen_on';
  static const preferenceKeys = <String>{
    cardZoomKey,
    imageZoomKey,
    answerButtonSizeKey,
    keepScreenOnKey,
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
      cardZoom: bounded(cardZoomKey, defaultZoom, minimumZoom, maximumZoom),
      imageZoom: bounded(imageZoomKey, defaultZoom, minimumZoom, maximumZoom),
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
