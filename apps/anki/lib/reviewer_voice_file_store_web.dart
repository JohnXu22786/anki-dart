/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:web/web.dart' as web;

Future<String> reviewerVoiceRecordingTarget(
  int generation, {
  required String sessionId,
}) async =>
    'anki-reviewer-$sessionId-$generation';

Future<bool> reviewerVoiceRecordingExists(String path) async =>
    path.startsWith('blob:');

Future<void> deleteReviewerVoiceRecording(String path) async {
  if (path.startsWith('blob:')) web.URL.revokeObjectURL(path);
}
