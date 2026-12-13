/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';
import 'dart:ffi';

import 'package:anki_app/collection_runtime_platform_native.dart'
    as native_runtime;
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Core media reader rejects a symlinked media directory', () async {
    final root = await Directory.systemTemp.createTemp('anki-media-link-');
    addTearDown(() => root.delete(recursive: true));
    final outside = Directory('${root.path}/outside');
    await outside.create();
    await File('${outside.path}/image.png').writeAsBytes([1, 2, 3]);
    await Link('${root.path}/media').create(outside.path);

    expect(
      await native_runtime.readCoreMedia(
        '${root.path}/collection.anki2',
        'image.png',
      ),
      isNull,
    );
  }, skip: Platform.isWindows);

  test(
    'Core media reader rejects C1 control characters in basenames',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-media-name-');
      addTearDown(() => root.delete(recursive: true));
      final mediaDirectory = Directory('${root.path}/media');
      await mediaDirectory.create();
      await File('${mediaDirectory.path}/bad\u0085name.png').writeAsBytes([1]);

      expect(
        await native_runtime.readCoreMedia(
          '${root.path}/collection.anki2',
          'bad\u0085name.png',
        ),
        isNull,
      );
    },
    skip: Platform.isWindows,
  );

  test(
    'Core media stream is stable if its path is replaced by a symlink',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-media-swap-');
      addTearDown(() => root.delete(recursive: true));
      final mediaDirectory = Directory('${root.path}/media');
      await mediaDirectory.create();
      final mediaFile = File('${mediaDirectory.path}/image.png');
      await mediaFile.writeAsBytes([1, 2, 3]);
      final outside = File('${root.path}/outside.png');
      await outside.writeAsBytes([4, 5, 6]);

      final stream = await native_runtime.readCoreMedia(
        '${root.path}/collection.anki2',
        'image.png',
      );
      await mediaFile.delete();
      await Link(mediaFile.path).create(outside.path);

      expect(stream, isNotNull);
      expect(await stream!.expand((chunk) => chunk).toList(), [1, 2, 3]);
    },
    skip: Platform.isWindows,
  );

  test(
    'Core media reader preserves data across multiple buffer blocks',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-media-large-');
      addTearDown(() => root.delete(recursive: true));
      final mediaDirectory = Directory('${root.path}/media');
      await mediaDirectory.create();
      final expected = List<int>.generate(
        100000,
        (index) => ((index ~/ (32 * 1024)) * 67 + index * 37) % 256,
      );
      await File('${mediaDirectory.path}/large.png').writeAsBytes(expected);

      final stream = await native_runtime.readCoreMedia(
        '${root.path}/collection.anki2',
        'large.png',
      );

      expect(await stream!.expand((chunk) => chunk).toList(), expected);
    },
  );

  test('Core media reader rejects a FIFO without blocking', () async {
    final root = await Directory.systemTemp.createTemp('anki-media-fifo-');
    addTearDown(() => root.delete(recursive: true));
    final mediaDirectory = Directory('${root.path}/media');
    await mediaDirectory.create();
    final fifoPath = '${mediaDirectory.path}/blocked.png'.toNativeUtf8();
    try {
      final mkfifo = DynamicLibrary.process()
          .lookupFunction<_MkfifoNative, _MkfifoDart>('mkfifo');
      expect(mkfifo(fifoPath, 0x180), 0);
    } finally {
      malloc.free(fifoPath);
    }

    expect(
      await native_runtime.readCoreMedia(
        '${root.path}/collection.anki2',
        'blocked.png',
      ),
      isNull,
    );
  }, skip: Platform.isWindows);
}

typedef _MkfifoNative = Int32 Function(Pointer<Utf8>, Uint32);
typedef _MkfifoDart = int Function(Pointer<Utf8>, int);
