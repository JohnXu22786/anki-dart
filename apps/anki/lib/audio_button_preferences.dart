/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'study_preferences.dart';

extension AudioButtonPreferences on StudyPreferences {
  // Failure to read one collection preference must not discard device bindings.
  Future<bool?> tryReadAudioButtons() async {
    try {
      return await readAudioButtons();
    } on Object {
      return null;
    }
  }

  Future<bool> readAudioButtons() async {
    check();
    if (native) {
      final prefs = await core.getPreferences();
      check();
      return !prefs.reviewing.hideAudioPlayButtons;
    }
    return runtime.storage!.readCollectionConfig('hideAudioPlayButtons') !=
        true;
  }

  Future<void> saveAudioButtons(bool visible) async {
    check();
    if (native) {
      final prefs = await core.getPreferences();
      check();
      prefs.reviewing.hideAudioPlayButtons = !visible;
      await core.setPreferences(prefs);
    } else {
      await runtime.storage!.writeCollectionConfig(
        'hideAudioPlayButtons',
        !visible,
      );
    }
    check();
  }
}
