/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'sync_endpoint.dart';

// Core retries 308 internally, before Dart can inspect newEndpoint. Give it
// only a random, loopback-only route to one fixed origin. Stream compressed
// requests unchanged. Do not forward cookies, redirects or proxy headers.
final _routes = <String, Future<_Route>>{};
Future<String> syncTransport(String endpoint) async {
  final key = requireSyncEndpoint(endpoint);
  final pending = _routes.putIfAbsent(key, () => _Route.start(key));
  try {
    final route = await pending;
    route.touch();
    return route.address;
  } catch (_) {
    if (identical(_routes[key], pending)) _routes.remove(key);
    rethrow;
  }
}

Future<void> closeSyncTransport(String endpoint) async {
  final pending = _routes.remove(requireSyncEndpoint(endpoint));
  if (pending != null) (await pending).close();
}

class _Route {
  _Route(this.key, this.server, this.token);
  final String key, token;
  final HttpServer server;
  final clients = <HttpClient>{};
  Timer? idle;
  int active = 0;
  bool closed = false;
  String get address => 'http://127.0.0.1:${server.port}/$token/';
  static Future<_Route> start(String key) async {
    final rng = Random.secure();
    final token = base64Url.encode(List.generate(24, (_) => rng.nextInt(256)));
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final route = _Route(key, server, token);
    server.listen(route.handle);
    return route;
  }

  void touch() {
    idle?.cancel();
    if (!closed && active == 0) {
      idle = Timer(const Duration(minutes: 5), () {
        _routes.remove(key);
        close();
      });
    }
  }

  void close() {
    closed = true;
    idle?.cancel();
    for (final client in clients) {
      client.close(force: true);
    }
    unawaited(server.close(force: true));
  }

  Future<void> handle(HttpRequest request) async {
    active++;
    idle?.cancel();
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 30)
      ..findProxy = (_) => 'DIRECT';
    clients.add(client);
    final response = request.response;
    try {
      final parts = request.uri.pathSegments;
      if (request.method != 'POST' ||
          parts.length != 3 ||
          parts.first != token ||
          !{'sync', 'msync'}.contains(parts[1]) ||
          !RegExp(r'^[A-Za-z0-9_]+$').hasMatch(parts.last) ||
          request.headers.value('anki-sync') == null) {
        response.statusCode = 404;
        return;
      }
      final out = await client.postUrl(
        Uri.parse(key).resolve('${parts[1]}/${parts.last}'),
      );
      out.followRedirects = false;
      out.headers.set('anki-sync', request.headers.value('anki-sync')!);
      out.headers.contentType = ContentType.binary;
      await out.addStream(request).timeout(const Duration(minutes: 2));
      final upstream = await out.close().timeout(const Duration(minutes: 2));
      if (upstream.statusCode >= 300 && upstream.statusCode < 400) {
        response.statusCode = 502;
        await upstream.listen((_) {}).cancel();
        return;
      }
      response.statusCode = upstream.statusCode;
      for (final h in ['anki-original-size', 'content-type']) {
        final value = upstream.headers.value(h);
        if (value != null) response.headers.set(h, value);
      }
      await response.addStream(upstream.timeout(const Duration(minutes: 2)));
    } catch (_) {
      try {
        response.statusCode = 502;
      } catch (_) {}
    } finally {
      clients.remove(client);
      client.close(force: true);
      try {
        await response.close();
      } catch (_) {}
      active--;
      touch();
    }
  }
}
