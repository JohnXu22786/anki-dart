Future<String> reviewerVoiceRecordingTarget(
  int generation, {
  required String sessionId,
}) async =>
    'anki-reviewer-$sessionId-$generation.m4a';

Future<bool> reviewerVoiceRecordingExists(String path) async => false;

Future<void> deleteReviewerVoiceRecording(String path) async {}
