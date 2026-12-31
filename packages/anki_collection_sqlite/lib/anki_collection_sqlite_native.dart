// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:io';

import 'package:sqlite3/sqlite3.dart';
import 'package:sqlite3/common.dart';

import 'src/collection_sqlite_storage.dart';
import 'src/portable_package_io.dart';

/// Flat, directory-backed Anki media storage for native application hosts.
final class DirectoryCollectionMediaStorage implements CollectionMediaStorage {
  const DirectoryCollectionMediaStorage(this.directory);

  final Directory directory;

  @override
  Future<void> close() async {}

  @override
  Future<Stream<List<int>>?> read(String filename) async {
    final name = validateAnkiMediaFilename(filename);
    final file = File('${directory.path}${Platform.pathSeparator}$name');
    if (await FileSystemEntity.type(file.path, followLinks: false) !=
        FileSystemEntityType.file) {
      return null;
    }
    return file.openRead();
  }

  @override
  Future<Iterable<String>> list() async {
    final names = <String>[];
    await for (final entity in directory.list(followLinks: false)) {
      if (await FileSystemEntity.type(entity.path, followLinks: false) ==
          FileSystemEntityType.file) {
        names.add(entity.uri.pathSegments.last);
      }
    }
    return names;
  }
}

/// Verifies the native connection really uses the specified physical main
/// file. A memory DB, URI alias, unavailable file or virtual/cache wrapper
/// must not authorize a positive cold Custom Study receipt.
bool verifyNativeCustomStudyPhysicalFile(
  CommonDatabase database,
  String location,
) {
  if (database is! Database || location.isEmpty || location == ':memory:')
    return false;
  try {
    final main = database
        .select('PRAGMA database_list')
        .where((row) => row['name'] == 'main')
        .toList();
    if (main.length != 1 || main.single['file'] is! String) return false;
    final actual = main.single['file'] as String;
    if (actual.isEmpty ||
        FileSystemEntity.typeSync(actual) != FileSystemEntityType.file ||
        FileSystemEntity.typeSync(location) != FileSystemEntityType.file)
      return false;
    return FileSystemEntity.identicalSync(actual, location);
  } on Object {
    return false;
  }
}

/// Builds a driver for native SQLite platforms using sqlite3's bundled SQLite.
CollectionSqliteDriver nativeCollectionSqliteDriver({
  Sqlite3? engine,
  CollectionMediaStorage? mediaStorage,
}) {
  final sqlite = engine ?? sqlite3;
  return CollectionSqliteDriver(
    openDatabase: (location) => sqlite.open(location),
    verifyCustomStudyPhysicalFile: verifyNativeCustomStudyPhysicalFile,
    mediaStorage: mediaStorage,
    snapshot: (CommonDatabase database) async {
      final source = database as Database;
      final directory = await Directory.systemTemp.createTemp('anki-snapshot-');
      final path = '${directory.path}${Platform.pathSeparator}collection.db';
      Database? destination;
      try {
        destination = sqlite.open(path);
        await source.backup(destination).drain<void>();
        destination.close();
        destination = null;
        return await File(path).readAsBytes();
      } finally {
        destination?.close();
        await directory.delete(recursive: true);
      }
    },
    exportFromSnapshot: (CommonDatabase database, build) async {
      final source = database as Database;
      final directory = await Directory.systemTemp.createTemp('anki-export-');
      final path = '${directory.path}${Platform.pathSeparator}collection.db';
      Database? copy;
      try {
        copy = sqlite.open(path);
        await source.backup(copy).drain<void>();
        return await build(copy);
      } finally {
        copy?.close();
        await directory.delete(recursive: true);
      }
    },
  );
}
