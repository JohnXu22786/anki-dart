/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'shared_decks_file_store.dart';

Future<SharedDecksTempFile> createSharedDecksTempFile(
  String name, {
  String? temporaryRoot,
}) async {
  final cacheDirectory = temporaryRoot == null
      ? await getTemporaryDirectory()
      : Directory(temporaryRoot);
  await Directory(cacheDirectory.path).create(recursive: true);
  final directory = await Directory(cacheDirectory.path)
      .createTemp('anki-shared-deck-');
  final file = File('${directory.path}${Platform.pathSeparator}$name');
  return _NativeSharedDecksTempFile(directory, file);
}

final class _NativeSharedDecksTempFile implements SharedDecksTempFile {
  const _NativeSharedDecksTempFile(this.directory, this.file);

  final Directory directory;
  final File file;

  @override
  String get path => file.path;

  @override
  Future<int> length() => file.length();

  @override
  Future<bool> hasZipPackageSignature() async {
    if (!await file.exists() || await file.length() < 4) return false;
    final header = await file.openRead(0, 4).first;
    return header.length >= 4 &&
        header[0] == 0x50 &&
        header[1] == 0x4b &&
        ((header[2] == 0x03 && header[3] == 0x04) ||
            (header[2] == 0x05 && header[3] == 0x06) ||
            (header[2] == 0x07 && header[3] == 0x08));
  }

  @override
  Stream<Uint8List> openRead() =>
      file.openRead().map((chunk) => Uint8List.fromList(chunk));

  @override
  Future<void> delete() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  }
}
