/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'shared_decks_file_store.dart';

Future<SharedDecksTempFile> createSharedDecksTempFile(
  String name, {
  String? temporaryRoot,
}) => Future.error(UnsupportedError('Shared deck downloads are unavailable.'));

final class UnsupportedSharedDecksTempFile implements SharedDecksTempFile {
  @override
  String get path =>
      throw UnsupportedError('Shared deck downloads are unavailable.');
  @override
  Future<void> delete() => Future.value();
  @override
  Future<bool> hasZipPackageSignature() => Future.value(false);
  @override
  Future<int> length() => Future.value(0);
  @override
  Stream<Uint8List> openRead() => const Stream.empty();
}
