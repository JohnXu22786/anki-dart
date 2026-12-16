/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;
import 'package:crypto/crypto.dart';

import 'portable_backup.dart';
import 'snapshot_delta.dart';

/// A snapshot bridge is separate from Core incremental sync. Opt in at build
/// time. No browser passwords, persistent tokens or cross-origin requests.
const bridgeEnabled = bool.fromEnvironment('ANKI_SNAPSHOT_BRIDGE');

Future<web.Response> bridgeRequest(
  String method,
  String token, {
  bool delta = false,
  Uint8List? bytes,
  String? version,
}) async {
  final origin = Uri.base;
  if (!bridgeEnabled ||
      !(origin.scheme == 'https' ||
          (origin.scheme == 'http' &&
              {'localhost', '127.0.0.1', '::1'}.contains(origin.host))) ||
      !RegExp(r'^[A-Za-z0-9_-]{32,128}$').hasMatch(token)) {
    throw const FormatException('Invalid bridge configuration');
  }
  final headers = web.Headers()..set('Authorization', 'Bearer $token');
  if (bytes != null) {
    headers.set(
      'Content-Type',
      delta ? SnapshotDelta.mime : 'application/octet-stream',
    );
    if (version == null) {
      headers.set('If-None-Match', '*');
    } else {
      headers.set('If-Match', version);
    }
  }
  final options = web.RequestInit(
    method: method,
    headers: headers,
    redirect: 'error',
    mode: 'same-origin',
    credentials: 'omit',
    cache: 'no-store',
    signal: web.AbortSignal.timeout(120000),
  );
  if (bytes != null) options.body = bytes.toJS;
  final response = await web.window
      .fetch('/anki-snapshot/v1'.toJS, options)
      .toDart;
  if (method == 'HEAD' && response.status == 404) return response;
  if (!response.ok) {
    throw StateError('Snapshot HTTP ${response.status}');
  }
  return response;
}

String bridgeVersion(web.Response response) {
  final version = response.headers.get('etag');
  if (version == null || !RegExp(r'^"[0-9a-f]{64}"$').hasMatch(version)) {
    throw const FormatException('Invalid snapshot version');
  }
  return version;
}

Future<PortableBackup> downloadSnapshot(
  String token,
  SnapshotBaseline cache,
) async {
  final response = await bridgeRequest('GET', token);
  final length = int.tryParse(response.headers.get('content-length') ?? '');
  if (length == null ||
      length <= 0 ||
      length > PortableBackup.maxBytes ||
      response.headers.has('content-encoding')) {
    throw const FormatException('Invalid snapshot size');
  }
  final bytes = (await response.arrayBuffer().toDart).toDart.asUint8List();
  if (bytes.length != length ||
      bridgeVersion(response) != '"${sha256.convert(bytes)}"') {
    throw const FormatException('Snapshot checksum failed');
  }
  final backup = PortableBackup.decode(bytes);
  if (response.headers.get(SnapshotDelta.header) == SnapshotDelta.protocol) {
    cache.remember(token, bridgeVersion(response), bytes);
  }
  return backup;
}

Future<void> uploadSnapshot(
  String token,
  Uint8List bytes,
  String? version,
  SnapshotBaseline cache,
  String? capability,
) => cache.upload(token, bytes, version, capability, (payload, delta) async {
  final response = await bridgeRequest(
    'PUT',
    token,
    bytes: payload,
    delta: delta,
    version: version,
  );
  if (response.status != 204) {
    throw const FormatException('Snapshot upload failed');
  }
  return bridgeVersion(response);
});
