/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'dart:typed_data';

import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Dart FFI executes pinned Core against isolated real collections',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-core-ffi-');
      final firstPath = Directory('${root.path}/first');
      final secondPath = Directory('${root.path}/second');
      await firstPath.create();
      await secondPath.create();
      await Directory('${firstPath.path}/media').create();
      await Directory('${secondPath.path}/media').create();
      final init = BackendInit().writeToBuffer();
      final first = await NativeCoreBackendTransport.open(initRequest: init);
      final second = await NativeCoreBackendTransport.open(initRequest: init);
      try {
        await first.openCollection(
          collectionPath: '${firstPath.path}/collection.anki2',
          mediaFolderPath: '${firstPath.path}/media',
          mediaDbPath: '${firstPath.path}/media.db',
        );
        await second.openCollection(
          collectionPath: '${secondPath.path}/collection.anki2',
          mediaFolderPath: '${secondPath.path}/media',
          mediaDbPath: '${secondPath.path}/media.db',
        );

        var queryCompleted = false;
        var eventLoopRespondedBeforeQuery = false;
        final eventLoopTick = Completer<void>();
        Timer(const Duration(milliseconds: 1), () {
          eventLoopRespondedBeforeQuery = !queryCompleted;
          eventLoopTick.complete();
        });
        final slowQuery = first.runDbCommand(
          Uint8List.fromList(
            utf8.encode(
              '{"kind":"query","sql":"with recursive seq(n) as (select 1 union all select n + 1 from seq where n < 10000000) select sum(n) from seq","args":[],"first_row_only":true}',
            ),
          ),
        );
        slowQuery.then((_) => queryCompleted = true);
        await eventLoopTick.future;
        expect(eventLoopRespondedBeforeQuery, isTrue);
        await expectLater(
          first.runServiceMethod(
            0xffffffff,
            0,
            Uint8List(0),
            allowConcurrent: true,
          ),
          throwsA(isA<CoreBackendException>()),
        );
        expect(queryCompleted, isFalse);
        await slowQuery;

        final before = await _countTags(first);
        final mutableQuery = Uint8List.fromList(
          utf8.encode(
            '{"kind":"query","sql":"select count(*) from tags","args":[],"first_row_only":true}',
          ),
        );
        final queuedQuery = first.runDbCommand(mutableQuery);
        mutableQuery.fillRange(0, mutableQuery.length, 0x7b);
        expect(jsonDecode(utf8.decode(await queuedQuery)), [
          <int>[before],
        ]);

        await _db(first, '{"kind":"begin"}');
        await _db(
          first,
          '{"kind":"executemany","sql":"insert into tags (tag, usn, collapsed) values (?, ?, ?)","args":[["ffi-transaction",-1,0]]}',
        );
        await _db(first, '{"kind":"rollback"}');
        expect(await _countTags(first), before);

        await _db(first, '{"kind":"begin"}');
        await _db(
          first,
          '{"kind":"executemany","sql":"insert into tags (tag, usn, collapsed) values (?, ?, ?)","args":[["ffi-isolation",-1,0]]}',
        );
        await _db(first, '{"kind":"commit"}');
        expect(await _countTags(first), before + 1);
        expect(await _countTags(second), before);

        await expectLater(
          _db(first, '{'),
          throwsA(
            isA<CoreBackendException>().having(
              (error) => error.bytes,
              'Core encoded error payload',
              isNotEmpty,
            ),
          ),
        );
        await expectLater(
          first.runServiceMethod(0xffffffff, 0, Uint8List(0)),
          throwsA(isA<CoreBackendException>()),
        );

        await first.closeCollection();
        await second.closeCollection();
      } finally {
        await first.close();
        await second.close();
        await root.delete(recursive: true);
      }
    },
  );
}

Future<int> _countTags(NativeCoreBackendTransport backend) async {
  final response = await backend.runDbCommand(
    Uint8List.fromList(
      utf8.encode(
        '{"kind":"query","sql":"select count(*) from tags","args":[],"first_row_only":true}',
      ),
    ),
  );
  final rows = jsonDecode(utf8.decode(response)) as List<Object?>;
  return (rows.single as List<Object?>).single as int;
}

Future<Uint8List> _db(NativeCoreBackendTransport backend, String request) =>
    backend.runDbCommand(Uint8List.fromList(utf8.encode(request)));
