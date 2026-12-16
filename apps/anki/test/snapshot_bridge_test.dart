/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/portable_backup.dart';
import 'package:anki_app/snapshot_delta.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/snapshot_bridge.dart';

void main() {
  test(
    'loopback snapshot transfer authenticates and refuses stale writers',
    () async {
      final root = await Directory.systemTemp.createTemp('bridge-test');
      final token = 'a' * 40;
      final server = await serveSnapshots(root, token);
      final client = HttpClient()..findProxy = (_) => 'DIRECT';
      addTearDown(() async {
        client.close(force: true);
        await server.close(force: true);
        await root.delete(recursive: true);
      });
      Future<(int, String?, List<int>)> request(
        String method, {
        String? version,
        List<int>? data,
        bool delta = false,
        bool authorized = true,
      }) async {
        final r = await client.open(
          method,
          '127.0.0.1',
          server.port,
          '/anki-snapshot/v1',
        );
        if (authorized) r.headers.set('authorization', 'Bearer $token');
        if (data != null) {
          r.headers.contentType = delta
              ? ContentType.parse(SnapshotDelta.mime)
              : ContentType.binary;
          r.headers.set(
            version == null ? 'If-None-Match' : 'If-Match',
            version ?? '*',
          );
          r.add(data);
        }
        final response = await r.close();
        if (method == 'HEAD' && response.statusCode == 200) {
          expect(
            response.headers.value(SnapshotDelta.header),
            SnapshotDelta.protocol,
          );
        }
        return (
          response.statusCode,
          response.headers.value('etag'),
          await response.fold<List<int>>([], (a, b) => a..addAll(b)),
        );
      }

      expect((await request('GET', authorized: false)).$1, 401);
      expect((await request('HEAD')).$1, 404);
      final initial = PortableBackup(Uint8List.fromList([1, 2]), {
        'image.png': Uint8List.fromList([3, 4]),
      }).encode();
      final put = await request('PUT', data: initial);
      expect(put.$1, 204);
      expect((await request('HEAD')).$2, put.$2);
      expect((await request('GET')).$3, initial);
      expect((await request('PUT', data: initial)).$1, 412);
      expect((await request('PUT', data: [1], version: put.$2)).$1, 400);
      expect((await request('GET')).$3, initial);
      final next = PortableBackup(Uint8List.fromList([2, 3]), {}).encode();
      final patch = SnapshotDelta.encode(initial, next);
      expect(
        (await request('PUT', data: [1], version: put.$2, delta: true)).$1,
        400,
      );
      expect((await request('GET')).$3, initial);
      expect(
        (await request('PUT', data: patch, version: put.$2, delta: true)).$1,
        204,
      );
      expect(
        (await request('PUT', data: patch, version: put.$2, delta: true)).$1,
        412,
      );
      expect((await request('PUT', data: initial, version: put.$2)).$1, 412);
      expect((await request('GET')).$3, next);
      expect(
        root.listSync().where((f) => f.path.endsWith('.ankibackup')),
        hasLength(2),
      );

      // Fault injection at both boundaries of an ambiguous PUT. Only a new
      // HEAD can tell whether a lost response followed publication.
      final cache = SnapshotBaseline();
      final large = PortableBackup(Uint8List(2048), {}).encode();
      final edited = PortableBackup(Uint8List(2048)..[0] = 1, {}).encode();
      for (final published in [false, true]) {
        final current = (await request('HEAD')).$2!;
        final seed = await request('PUT', data: large, version: current);
        expect(seed.$1, 204);
        cache.remember(token, seed.$2!, large);
        await expectLater(
          cache.upload(token, edited, seed.$2, SnapshotDelta.protocol, (
            payload,
            delta,
          ) async {
            expect(delta, isTrue);
            if (published) {
              final result = await request(
                'PUT',
                data: payload,
                delta: delta,
                version: seed.$2,
              );
              expect(result.$1, 204);
            }
            throw const SocketException('connection lost');
          }),
          throwsA(isA<SocketException>()),
        );
        final revision = (await request('HEAD')).$2!;
        expect(revision == seed.$2, !published);
        expect((await request('GET')).$3, published ? edited : large);
        await cache.upload(token, initial, revision, SnapshotDelta.protocol, (
          payload,
          delta,
        ) async {
          expect(delta, isFalse);
          final result = await request('PUT', data: payload, version: revision);
          expect(result.$1, 204);
          return result.$2!;
        });
        expect((await request('GET')).$3, initial);
      }
      final revision = (await request('HEAD')).$2!;
      await cache.upload(token, initial, revision, null, (
        payload,
        delta,
      ) async {
        expect(delta, isFalse);
        expect(payload, initial);
        return (await request('PUT', data: payload, version: revision)).$2!;
      });
    },
  );
}
