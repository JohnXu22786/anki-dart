/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/sync_endpoint.dart';
import 'package:anki_app/sync_auth_store.dart';
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test("only explicit self-hosted endpoints", () {
    for (final v in [
      null,
      "",
      "https://sync.ankiweb.net",
      "https://AnkiWeb.net.",
      "https://user@host",
      "http://remote",
      "https://host/?key=x",
      "https://ankiuser.net",
      "https://host/#x",
    ]) {
      expect(() => requireSyncEndpoint(v), throwsFormatException);
    }
    expect(
      requireSyncEndpoint("https://home.example/path"),
      "https://home.example/path/",
    );
    expect(
      requireSyncEndpoint("http://127.0.0.1:8080"),
      "http://127.0.0.1:8080/",
    );
    expect(
      () =>
          checkServerResponse("https://home.example", "https://other.example"),
      throwsStateError,
    );
  });
  test(
    'persists only the encoded Core session and deletes malformed state',
    () async {
      final storage = _MemorySecureStorage();
      final store = SyncAuthStore(storage: storage, profile: "one");
      final auth = sync.SyncAuth(
        hkey: 'private-session',
        endpoint: 'https://sync.example/',
      );

      await store.write(auth);

      expect(await store.read(), auth);
      final other = SyncAuthStore(storage: storage, profile: "two");
      expect(await other.read(), isNull);
      await other.clear();
      expect(await store.read(), auth);
      expect(storage.value, isNot(contains('private-session')));
      expect(storage.value, isNot(contains('password')));
      storage.value = 'not-base64';
      expect(await store.read(), isNull);
      expect(storage.value, isNull);
    },
  );
}

final class _MemorySecureStorage implements SecureValueStorage {
  final values = <String, String>{};
  String? get value => values.values.firstOrNull;
  set value(String? value) {
    values[values.keys.first] = value!;
  }

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async {
    values.remove(key);
  }
}
