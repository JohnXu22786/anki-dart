/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'collection_runtime.dart';
import 'core_collection_flows.dart';

import 'package:anki_dart/profile_onboarding.dart' show ProfileId;

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';

BackupHistoryActions? createWebBackupHistoryFlows(
  CollectionRuntime runtime,
  ProfileId profileId,
  CollectionOpenCallbacks Function(CollectionSqliteStorage) callbacks,
) => null;

Future<CollectionRuntime> createPlatformCollectionRuntime() => Future.error(
  UnsupportedError('Collection SQLite is unsupported on this platform.'),
);

Future<Stream<List<int>>?> readCoreMedia(
  String collectionLocation,
  String filename,
) => Future.error(
  UnsupportedError('Anki Core media files are unsupported on this platform.'),
);

Future<T> withStagedCoreMediaFile<T>(
  String filename,
  List<int> bytes,
  Future<T> Function(String path) action,
) => Future.error(
  UnsupportedError('Anki Core media files are unsupported on this platform.'),
);

Future<String> ensureCoreBackupDirectory(
  String collectionLocation, {
  bool? force,
}) => Future.error(
  UnsupportedError('Anki Core backups are unsupported on this platform.'),
);

Future<List<({String path, int size, DateTime modified})>> listCoreBackupFiles(
  String collectionLocation,
) => Future.error(
  UnsupportedError('Anki Core backups are unsupported on this platform.'),
);
