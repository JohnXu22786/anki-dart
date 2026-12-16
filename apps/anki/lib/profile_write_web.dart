/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'web_backup_lifecycle.dart';

@JS('navigator.locks')
external JSAny? get _locks;

Future<void> withProfileWrite(Future<void> Function() operation) async {
  final issue = webProfileLockSupportIssue(
    isSecureContext: web.window.isSecureContext,
    hasLockManager: !_locks.isUndefinedOrNull,
  );
  if (issue != null) throw WebProfileLockSupportError(issue);
  // All profiles share a single preferences record, unlike collection leases.
  return withBrowserLock('anki.shared.runtime.v1', operation);
}

Future<T> withBrowserLock<T>(
  String name,
  Future<T> Function() operation,
) async {
  // Keep failure and stack in Dart. Passing a rejected future through the
  // Web Locks callback can strand the UI after a failed generation reopen.
  late T value;
  Object? failure;
  StackTrace? trace;
  Future<JSAny?> run() async {
    try {
      value = await operation();
    } catch (error, stack) {
      failure = error;
      trace = stack;
    }
    return null;
  }

  await web.window.navigator.locks
      .request(name, (() => run().toJS).toJS)
      .toDart;
  if (failure != null) Error.throwWithStackTrace(failure!, trace!);
  return value;
}

// Web stores the same JSON in origin-local preferences under the Web Lock.
Future<String?> nativeProfileRecord(
  Future<String?> Function() legacy,
  String? Function(String?)? change,
) => throw UnsupportedError('Native profile database is unavailable on Web');
