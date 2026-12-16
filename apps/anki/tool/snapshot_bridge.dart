/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/portable_backup.dart';
import 'package:anki_app/snapshot_delta.dart';
import 'package:crypto/crypto.dart';

/// Single-user, single-writer snapshot store. Bind only to loopback and
/// reverse-proxy this exact route on the app's HTTPS origin. Never forward
/// the bearer token or the uploaded database to any other service.
Future<HttpServer> serveSnapshots(
  Directory root,
  String token, {
  int port = 0,
}) async {
  if (!RegExp(r'^[A-Za-z0-9_-]{32,128}$').hasMatch(token)) {
    throw ArgumentError('A random bridge token is required');
  }
  await root.create(recursive: true);
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
  final current = File('${root.path}/current');
  var writing = false;
  server.listen((request) async {
    final response = request.response;
    var streaming = false;
    try {
      response.headers.set('cache-control', 'no-store');
      response.headers.set('x-content-type-options', 'nosniff');
      if (request.uri.path != '/anki-snapshot/v1' || request.uri.hasQuery) {
        response.statusCode = 404;
        return;
      }
      if (request.headers.value('authorization') != 'Bearer $token') {
        response.statusCode = 401;
        return;
      }
      if (!{'GET', 'HEAD', 'PUT'}.contains(request.method)) {
        response.statusCode = 405;
        return;
      }
      if (writing) {
        response.statusCode = 409;
        return;
      }
      final rev = current.existsSync() ? current.readAsStringSync() : '';
      if (rev.isNotEmpty && !RegExp(r'^[0-9a-f]{64}$').hasMatch(rev)) {
        throw const FormatException();
      }
      response.headers.set(SnapshotDelta.header, SnapshotDelta.protocol);
      if (request.method != 'PUT') {
        if (rev.isEmpty) {
          response.statusCode = 404;
          return;
        }
        final file = File('${root.path}/$rev.ankibackup');
        response.headers.set('etag', '"$rev"');
        response.headers.contentType = ContentType.binary;
        response.contentLength = await file.length();
        if (request.method == 'GET') {
          streaming = true;
          await response.addStream(file.openRead());
        }
        return;
      }
      if (rev.isEmpty
          ? request.headers.value('if-none-match') != '*'
          : request.headers.value('if-match') != '"$rev"') {
        response.statusCode = 412;
        return;
      }
      final mime = request.headers.contentType?.mimeType;
      final delta = mime == SnapshotDelta.mime;
      if (delta && rev.isEmpty) {
        response.statusCode = 412;
        return;
      }
      if (!delta && mime != 'application/octet-stream') {
        response.statusCode = 415;
        return;
      }
      writing = true;
      try {
        final buffer = BytesBuilder(copy: false);
        await for (final chunk in request.timeout(
          const Duration(seconds: 30),
        )) {
          if (buffer.length + chunk.length > PortableBackup.maxBytes) {
            response.statusCode = 413;
            return;
          }
          buffer.add(chunk);
        }
        var bytes = buffer.takeBytes();
        if (delta) {
          final file = File('${root.path}/$rev.ankibackup');
          if (await file.length() > PortableBackup.maxBytes) {
            throw const FormatException();
          }
          final base = await file.readAsBytes();
          if (sha256.convert(base).toString() != rev) {
            throw const FormatException();
          }
          bytes = SnapshotDelta.apply(
            base,
            bytes,
            maxBytes: PortableBackup.maxBytes,
          );
        }
        PortableBackup.decode(bytes);
        final digest = sha256.convert(bytes).toString();
        final staged = File('${root.path}/incoming');
        await staged.writeAsBytes(bytes, flush: true);
        await staged.rename('${root.path}/$digest.ankibackup');
        final pointer = File('${root.path}/next');
        await pointer.writeAsString(digest, flush: true);
        await pointer.rename(current.path);
        response.headers.set('etag', '"$digest"');
        response.statusCode = 204;
      } finally {
        writing = false;
      }
    } on FormatException {
      if (!streaming) {
        response.statusCode = 400;
      }
    } catch (_) {
      if (!streaming) {
        response.statusCode = 500;
      }
    } finally {
      try {
        await response.close();
      } catch (_) {
        /* disconnected */
      }
    }
  });
  return server;
}

Future<void> main() async {
  final env = Platform.environment;
  final root = env['ANKI_BRIDGE_DIR'];
  if (root == null || root.isEmpty) {
    throw ArgumentError('Set ANKI_BRIDGE_DIR outside the web root');
  }
  final server = await serveSnapshots(
    Directory(root),
    env['ANKI_BRIDGE_TOKEN'] ?? '',
    port: int.parse(env['ANKI_BRIDGE_PORT'] ?? '8734'),
  );
  stdout.writeln('Snapshot bridge on loopback port ${server.port}');
}
