/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'shared_decks_file_store_stub.dart'
    if (dart.library.io) 'shared_decks_file_store_native.dart'
    as platform;

abstract interface class SharedDecksTempFile {
  String get path;
  Future<int> length();
  Future<bool> hasZipPackageSignature();
  Stream<Uint8List> openRead();
  Future<void> delete();
}

Future<SharedDecksTempFile> createSharedDecksTempFile(
  String name, {
  String? temporaryRoot,
}) => platform.createSharedDecksTempFile(name, temporaryRoot: temporaryRoot);
