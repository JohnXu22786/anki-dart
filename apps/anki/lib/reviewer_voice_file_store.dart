/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

export 'reviewer_voice_file_store_stub.dart'
    if (dart.library.io) 'reviewer_voice_file_store_io.dart'
    if (dart.library.js_interop) 'reviewer_voice_file_store_web.dart';
