/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import "dart:async";
import 'dart:js_interop';
import 'dart:ui';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:web/web.dart' as web;

// The plugin creates object URLs before hit testing and never releases them.
// Take ownership only while the deck picker is mounted.
void Function() listenForFiles(Future<void> Function(DropDoneDetails) receive) {
  Future<void> handle(web.CustomEvent event) async {
    if (event.detail == null) {
      await receive(
        const DropDoneDetails(
          files: [],
          localPosition: Offset.zero,
          globalPosition: Offset.zero,
        ),
      );
      return;
    }
    final file = event.detail as web.File;
    final url = web.URL.createObjectURL(file);
    try {
      await receive(
        DropDoneDetails(
          files: [DropItemFile(url, name: file.name, length: file.size)],
          localPosition: Offset.zero,
          globalPosition: Offset.zero,
        ),
      );
    } finally {
      web.URL.revokeObjectURL(url);
    }
  }

  final listener = ((web.CustomEvent event) {
    unawaited(handle(event));
  }).toJS;
  web.window.addEventListener('anki-file-drop', listener);
  return () => web.window.removeEventListener('anki-file-drop', listener);
}
