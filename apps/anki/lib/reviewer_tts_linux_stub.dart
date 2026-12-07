/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'reviewer_tts.dart';

ReviewerSpeechPlayer createLinuxReviewerSpeechPlayer({
  ReviewerLinuxProcessRunner? processRunner,
  ReviewerSpeechAudioOutput? audioOutput,
}) => throw UnsupportedError('Linux speech is available only on Linux.');
