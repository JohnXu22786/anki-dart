/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'collection_runtime.dart';

const _channel = MethodChannel('net.anki/collection_capacity');

/// Measures the app-owned Android database held by [runtime]'s current Core
/// lease. A missing or stale collection leaves its capacity unknown.
Future<({int collectionBytes, int availableBytes})?>
readAndroidCollectionVolumeCapacity(CollectionRuntime runtime) async {
  if (!Platform.isAndroid || !runtime.coreOwnsCollection) return null;
  final profile = runtime.openProfileId;
  final owner = runtime.coreBackend;
  if (profile == null || owner == null) return null;
  try {
    return await runtime.withCoreCollection((backend, collectionPath) async {
      if (!identical(backend, owner) || runtime.openProfileId != profile) {
        return null;
      }
      final root = await getApplicationSupportDirectory();
      final key = collectionProfileKey(profile);
      final expected = path.join(
        root.path,
        'collections',
        key,
        'collection.anki2',
      );
      if (collectionPath != expected || runtime.openProfileId != profile) {
        return null;
      }
      final result = await _channel.invokeMapMethod<String, int>(
        'readActiveProfileCapacity',
        key,
      );
      if (!identical(runtime.coreBackend, owner) ||
          runtime.openProfileId != profile) {
        return null;
      }
      final collectionBytes = result?['collectionBytes'];
      final availableBytes = result?['availableBytes'];
      if (collectionBytes == null ||
          availableBytes == null ||
          collectionBytes < 0 ||
          availableBytes < 0) {
        return null;
      }
      return (collectionBytes: collectionBytes, availableBytes: availableBytes);
    });
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  } on StateError {
    return null;
  }
}
