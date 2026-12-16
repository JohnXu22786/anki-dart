/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_contracts.dart';
import 'import_file.dart';

/// External text and files always go through the shared import confirmation.
final class IncomingShare {
  IncomingShare({this.text, this.file});
  final _done = Completer<void>();
  Future<void> get done => _done.future;
  bool started = false;
  void finish() {
    if (!_done.isCompleted) _done.complete();
  }

  final String? text;
  final ImportFile? file;
}

Object? parseExternalLaunch(Object? payload) {
  if (payload is! Map) return null;
  if (payload.length == 2 && payload['bytes'] is Uint8List) {
    final bytes = payload['bytes'] as Uint8List;
    final name = payload['name'];
    if (bytes.isEmpty ||
        bytes.length > 8 * 1024 * 1024 ||
        !const {'shared.csv', 'shared.tsv', 'shared.apkg'}.contains(name)) {
      return null;
    }
    return IncomingShare(
      file: ImportFile.fromBytes(name: name as String, bytes: bytes),
    );
  }
  if (payload.length != 1) return null;
  final value = payload.values.single;
  if (value is! String ||
      value.trim().isEmpty ||
      value.length > 8192 ||
      value.contains('\x00')) {
    return null;
  }
  if (payload.containsKey('text')) return IncomingShare(text: value);
  if (!payload.containsKey('url') ||
      !value.startsWith('anki://x-callback-url/browser?search=') ||
      value.contains('#') ||
      value.contains('&')) {
    return null;
  }
  try {
    final query = Uri.decodeQueryComponent(
      value.substring('anki://x-callback-url/browser?search='.length),
    );
    if (query.trim().isEmpty || RegExp(r'[\x00-\x1f]').hasMatch(query)) {
      return null;
    }
    return AppBrowserLaunchRequest.fromInput(deepLinkUri: value);
  } on ArgumentError {
    return null;
  } on FormatException {
    return null;
  }
}

final class AndroidExternalLaunchSource {
  static const _channel = MethodChannel('net.anki/external_launch');
  bool get enabled =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  void listen(VoidCallback? available) {
    if (!enabled) return;
    _channel.setMethodCallHandler(
      available == null
          ? null
          : (call) async {
              if (call.method == 'available') available();
            },
    );
  }

  Future<void> clear() async {
    if (!enabled) return;
    try {
      await _channel.invokeMethod<void>('clearExternalLaunches');
    } on MissingPluginException {
      // No native queue on hosts without this channel.
    }
  }

  String? _pendingId;

  Future<void> acknowledge() async {
    final id = _pendingId;
    _pendingId = null;
    if (id == null) return;
    try {
      await _channel.invokeMethod<void>('ackExternalLaunch', id);
    } on MissingPluginException {
      // The old activity may have been detached before presentation.
    }
  }

  Future<Object?> take() async {
    if (!enabled) return null;
    try {
      final value = await _channel.invokeMethod<Object>(
        'takePendingExternalLaunch',
      );
      if (value == null) return null;
      if (value is Map && value['id'] is String) {
        _pendingId = value['id'] as String;
        return parseExternalLaunch(value['payload']) ??
            (throw const FormatException());
      }
      return parseExternalLaunch(value) ?? (throw const FormatException());
    } on MissingPluginException {
      return null;
    }
  }
}
