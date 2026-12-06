/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';
import 'dart:typed_data';

Future<Uint8List?> readImportFileBytes(String? path) async {
  if (path == null || path.isEmpty) return null;
  return File(path).readAsBytes();
}
