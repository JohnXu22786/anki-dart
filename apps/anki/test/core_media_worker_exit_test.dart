/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:anki_app/collection_runtime_platform_native.dart'
    as native_runtime;
import 'package:flutter_test/flutter_test.dart';

void _exitBeforeMediaReply(List<dynamic> _) {
  Isolate.exit();
}

void _throwUnexpectedWorkerError(List<dynamic> _) {
  throw StateError('private path: /device/collection.anki2');
}

Future<void> _exitAfterReadyAndFirstChunk(List<dynamic> message) async {
  final reply = message[0] as SendPort;
  final commands = ReceivePort();
  final iterator = StreamIterator<dynamic>(commands);
  try {
    reply.send({'type': 'ready', 'control': commands.sendPort});

    if (!await iterator.moveNext() || iterator.current != 'continue') {
      return;
    }
    reply.send({
      'type': 'chunk',
      'bytes': TransferableTypedData.fromList([
        Uint8List.fromList([1, 2, 3]),
      ]),
    });

    // The reader asks for another chunk only after the first has been consumed.
    if (!await iterator.moveNext() || iterator.current != 'continue') {
      return;
    }
    Isolate.exit();
  } finally {
    await iterator.cancel();
    commands.close();
  }
}

void main() {
  test('Core media worker exit before ready fails instead of hanging', () async {
    await expectLater(
      native_runtime.readCoreMediaWithWorkerForTesting(
        '/unused/collection.anki2',
        'fixture.png',
        _exitBeforeMediaReply,
      ),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('Core media worker fatal error is reported without VM details', () async {
    await expectLater(
      native_runtime.readCoreMediaWithWorkerForTesting(
        '/unused/collection.anki2',
        'fixture.png',
        _throwUnexpectedWorkerError,
      ),
      throwsA(
        predicate(
          (error) =>
              error is FileSystemException &&
              !error.message.contains('private path'),
        ),
      ),
    );
  });

  test(
    'Core media worker exit after a chunk is a terminal stream error',
    () async {
      final stream = await native_runtime.readCoreMediaWithWorkerForTesting(
        '/unused/collection.anki2',
        'fixture.png',
        _exitAfterReadyAndFirstChunk,
      );
      expect(stream, isNotNull);

      final chunks = <List<int>>[];
      final completed = Completer<Object?>();
      final subscription = stream!.listen(
        chunks.add,
        onError: (Object error, StackTrace _) {
          if (!completed.isCompleted) completed.complete(error);
        },
        onDone: () {
          if (!completed.isCompleted) completed.complete(null);
        },
      );
      final terminal = await completed.future.timeout(
        const Duration(seconds: 3),
      );
      expect(chunks, [
        [1, 2, 3],
      ]);
      expect(terminal, isA<FileSystemException>());
      await subscription.cancel();
    },
  );

  test('Core media reader returns null for an actually missing file', () async {
    final root = await Directory.systemTemp.createTemp('anki-media-missing-');
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/media').create();

    expect(
      await native_runtime.readCoreMedia(
        '${root.path}/collection.anki2',
        'missing.png',
      ),
      isNull,
    );
  });

  test('Core media stream can be cancelled after one real chunk', () async {
    final root = await Directory.systemTemp.createTemp('anki-media-cancel-');
    addTearDown(() => root.delete(recursive: true));
    final mediaDirectory = Directory('${root.path}/media');
    await mediaDirectory.create();
    await File('${mediaDirectory.path}/large.png').writeAsBytes(
      List<int>.generate(100000, (index) => index % 251),
    );

    final stream = await native_runtime.readCoreMedia(
      '${root.path}/collection.anki2',
      'large.png',
    );
    expect(stream, isNotNull);
    final chunks = await stream!.take(1).toList();
    expect(chunks, hasLength(1));
    expect(chunks.single, isNotEmpty);
    expect(chunks.single, hasLength(lessThan(100000)));
  });
}
