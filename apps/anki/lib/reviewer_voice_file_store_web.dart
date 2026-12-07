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
