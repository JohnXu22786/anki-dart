/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'collection_runtime.dart';

const _channel = MethodChannel('net.anki/collection_capacity');

/// Measures the app-owned Android/Linux database held by [runtime]'s current
/// Core lease. A missing or stale collection leaves its capacity unknown.
Future<({int collectionBytes, int availableBytes})?>
readAndroidCollectionVolumeCapacity(CollectionRuntime runtime) async {
  if ((!Platform.isAndroid && !Platform.isLinux) ||
      !runtime.coreOwnsCollection) {
    return null;
  }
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
      final arguments = Platform.isLinux
          ? <Uint8List>[
              Uint8List.fromList(utf8.encode(key)),
              Uint8List.fromList(utf8.encode(collectionPath)),
            ]
          : key;
      final result = await _channel.invokeMethod<Object?>(
        'readActiveProfileCapacity',
        arguments,
      );
      if (!identical(runtime.coreBackend, owner) ||
          runtime.openProfileId != profile) {
        return null;
      }
      return decodeAndroidCollectionVolumeCapacity(result);
    });
  } on PlatformException {
    return null;
  } on MissingPluginException {
    return null;
  } on StateError {
    return null;
  }
}

/// Accepts only nonnegative signed integers from the native platform codec.
@visibleForTesting
({int collectionBytes, int availableBytes})?
decodeAndroidCollectionVolumeCapacity(Object? message) {
  if (message is! Map<Object?, Object?>) return null;
  final collectionBytes = message['collectionBytes'];
  final availableBytes = message['availableBytes'];
  if (collectionBytes is! int ||
      availableBytes is! int ||
      collectionBytes < 0 ||
      availableBytes < 0) {
    return null;
  }
  return (collectionBytes: collectionBytes, availableBytes: availableBytes);
}
