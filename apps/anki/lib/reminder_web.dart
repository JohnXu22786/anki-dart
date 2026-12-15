/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:js_interop';

import 'package:web/web.dart' as web;

bool _unsupported = false;
bool get browserUnavailable => _unsupported;
bool get browserPermission {
  if (_unsupported) return false;
  try {
    return web.Notification.permission == 'granted';
  } catch (_) {
    return false;
  }
}

Future<bool?> askBrowser() async {
  _unsupported = false;
  try {
    return (await web.Notification.requestPermission().toDart).toDart ==
        'granted';
  } catch (_) {
    _unsupported = true;
    return null;
  }
}

Future<void> postBrowser(String title, String body, String tag) async {
  final options = web.NotificationOptions(body: body, tag: tag);
  try {
    final registration = await web.window.navigator.serviceWorker
        .getRegistration()
        .toDart;
    if (registration?.active != null) {
      await registration!.showNotification(title, options).toDart;
      return;
    }
  } catch (_) {
    /* The page API can still work without a service worker. */
  }
  try {
    web.Notification(title, options);
  } catch (_) {
    _unsupported = true;
    throw UnsupportedError(
      'Notifications need a service worker in this browser.',
    );
  }
}
