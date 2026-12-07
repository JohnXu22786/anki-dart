/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String> reviewerVoiceRecordingTarget(
  int generation, {
  required String sessionId,
}) async {
  final directory = await getTemporaryDirectory();
  return p.join(directory.path, 'anki-reviewer-$sessionId-$generation.m4a');
}

Future<bool> reviewerVoiceRecordingExists(String path) => File(path).exists();

Future<void> deleteReviewerVoiceRecording(String path) async {
  try {
    await File(path).delete();
  } on FileSystemException {
    // The temporary file may already have been removed by the platform.
  }
}
