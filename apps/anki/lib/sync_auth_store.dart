/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';

import 'sync_endpoint.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync;

abstract interface class SecureValueStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

final class FlutterSecureValueStorage implements SecureValueStorage {
  FlutterSecureValueStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Persists only Core's session token and current endpoint in the platform's
/// secure credential store. Passwords are never retained.
final class SyncAuthStore {
  SyncAuthStore({SecureValueStorage? storage, required String profile})
    : _storage = storage ?? FlutterSecureValueStorage(),
      _key =
          'anki.self-hosted.auth.v3.${base64Url.encode(utf8.encode(profile))}';

  final String _key;
  final SecureValueStorage _storage;

  static bool get isSupportedTarget =>
      kIsWeb ||
      const {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.linux,
        TargetPlatform.macOS,
        TargetPlatform.windows,
      }.contains(defaultTargetPlatform);

  void _requireSupported() {
    if (!isSupportedTarget) {
      throw UnsupportedError(
        'Secure sync account storage is unavailable on this platform.',
      );
    }
  }

  Future<sync.SyncAuth?> read() async {
    _requireSupported();
    final encoded = await _storage.read(_key);
    if (encoded == null) return null;
    try {
      final auth = sync.SyncAuth.fromBuffer(base64Decode(encoded));
      requireSyncEndpoint(auth.endpoint);
      if (auth.hkey.isEmpty) throw const FormatException();
      return auth;
    } on Object {
      await _storage.delete(_key);
      return null;
    }
  }

  Future<void> write(sync.SyncAuth auth) async {
    _requireSupported();
    requireSyncEndpoint(auth.endpoint);
    if (auth.hkey.isEmpty) throw const FormatException();
    await _storage.write(_key, base64Encode(auth.writeToBuffer()));
  }

  Future<void> clear() async {
    _requireSupported();
    await _storage.delete(_key);
  }
}
