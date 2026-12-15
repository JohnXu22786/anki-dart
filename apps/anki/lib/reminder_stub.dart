/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

bool get browserPermission => false;
Future<bool?> askBrowser() async => null;
Future<void> postBrowser(String title, String body, String tag) =>
    throw UnsupportedError('Browser required');

bool get browserUnavailable => false;
