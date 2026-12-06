/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'import_file_bytes_stub.dart'
    if (dart.library.io) 'import_file_bytes_io.dart'
    as platform;

Future<Uint8List?> readImportFileBytes(String? path) =>
    platform.readImportFileBytes(path);
