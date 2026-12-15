/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:anki_app/sync_transport_io.dart';

void main() {
  test('rejects redirects before Core or the client can follow', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final endpoint = 'http://127.0.0.1:${server.port}/';
    final route = await syncTransport(endpoint);
    final client = HttpClient();
    addTearDown(() async {
      client.close(force: true);
      await closeSyncTransport(endpoint);
      await server.close(force: true);
    });
    final seen = <String>[];
    server.listen((req) async {
      seen.add(req.uri.path);
      await req.drain<void>();
      if (req.uri.path == '/msync/begin') {
        req.response.headers.set('content-encoding', 'gzip');
        req.response.add(gzip.encode([1, 2, 3]));
        await req.response.close();
        return;
      }
      req.response.statusCode = 308;
      req.response.headers.set('location', '${endpoint}other');
      await req.response.close();
    });
    final out = await client.postUrl(Uri.parse('${route}sync/meta'));
    out.headers.set('anki-sync', '{}');
    out.add([1, 2]);
    final reply = await out.close();
    expect(reply.statusCode, 502);
    expect(reply.headers.value('location'), isNull);
    expect(seen, ['/sync/meta']);
    final media = await client.postUrl(Uri.parse('${route}msync/begin'));
    media.headers.set('anki-sync', '{}');
    final data = await media.close();
    expect((await data.toList()).expand((c) => c), [1, 2, 3]);
  });
}
