// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:async';
import 'dart:typed_data';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:typed_data/typed_buffers.dart';
import 'package:web/web.dart' as web;

import 'package:sqlite3/wasm.dart';
import 'package:typed_data/typed_data.dart';

import 'src/collection_sqlite_storage.dart';
import 'src/portable_package_io.dart';
import 'src/unicase_collation.dart';

var _snapshotVfsSerial = 0;

/// Removes an unreferenced, task-owned Web collection generation.
Future<void> deleteWebCollectionGeneration(String databaseName) =>
    IndexedDbFileSystem.deleteDatabase(databaseName);

/// Opens an existing IndexedDB database without creating a missing one.
///
/// A new database's upgrade transaction is aborted before it can commit. Only
/// the resulting AbortError from that deliberate abort means the database was
/// absent; permission, blocked, and other IndexedDB failures are rethrown.
Future<web.IDBDatabase?> openExistingWebIndexedDbDatabase(String databaseName) {
  final request = web.window.indexedDB.open(databaseName);
  final completer = Completer<web.IDBDatabase?>();
  var deliberatelyAbortedNewDatabase = false;
  request.onupgradeneeded = ((web.Event event) {
    final upgrade = event as web.IDBVersionChangeEvent;
    if (upgrade.oldVersion != 0) return;
    deliberatelyAbortedNewDatabase = true;
    request.transaction?.abort();
  }).toJS;
  request.onsuccess = ((web.Event _) {
    final database = request.result as web.IDBDatabase;
    if (completer.isCompleted) {
      database.close();
    } else {
      completer.complete(database);
    }
  }).toJS;
  request.onerror = ((web.Event _) {
    if (completer.isCompleted) return;
    final error = request.error;
    if (deliberatelyAbortedNewDatabase && error?.name == 'AbortError') {
      completer.complete(null);
    } else {
      completer.completeError(
        error ?? StateError('IndexedDB existence request failed'),
      );
    }
  }).toJS;
  request.onblocked = ((web.Event _) {
    if (!completer.isCompleted) {
      completer.completeError(
        StateError('IndexedDB existence request was blocked'),
      );
    }
  }).toJS;
  // An open queued behind an unrelated upgrade/delete may not emit
  // blocked itself. After timeout the handlers still close any late handle
  // and abort any late creation attempt.
  final timeout = Timer(const Duration(seconds: 10), () {
    if (!completer.isCompleted) {
      completer.completeError(
        TimeoutException('IndexedDB existence request timed out'),
      );
    }
  });
  return completer.future.whenComplete(timeout.cancel);
}

/// Tests a selected generation without opening a second connection.
///
/// sqlite3 3.9.1's IndexedDB VFS stores canonical paths in the version-1
/// files store's unique fileName index. Its xFullPathName delegates to
/// InMemoryFileSystem, so use the same normalization. Unsupported storage
/// layouts are errors, not evidence of a missing file.
Future<bool> existingWebCollectionGenerationContainsCollection({
  required String databaseName,
  required String collectionLocation,
}) async {
  final database = await openExistingWebIndexedDbDatabase(databaseName);
  if (database == null) return false;
  try {
    if (database.version != 1 ||
        !database.objectStoreNames.contains('files') ||
        !database.objectStoreNames.contains('blocks')) {
      throw StateError('Unsupported browser collection generation storage');
    }
    final location = InMemoryFileSystem().xFullPathName(collectionLocation);
    final files = database
        .transaction('files'.toJS, 'readonly')
        .objectStore('files');
    final request = files.index('fileName').getKey(location.toJS);
    final result = Completer<JSAny?>();
    request.onsuccess = ((web.Event _) {
      result.complete(request.result);
    }).toJS;
    request.onerror = ((web.Event _) {
      result.completeError(
        request.error ?? StateError('Browser collection file lookup failed'),
      );
    }).toJS;
    return await result.future != null;
  } finally {
    database.close();
  }
}

/// Opens a generation and confirms its collection file is unused.
///
/// This check works in browsers without `IDBFactory.databases()` and leaves a
/// fresh IndexedDB VFS ready for [installWebCollectionSnapshot].
Future<void> ensureFreshWebCollectionGeneration({
  required String databaseName,
  required String collectionLocation,
}) async {
  final vfs = await IndexedDbFileSystem.open(
    dbName: databaseName,
    writeAutomatically: false,
  );
  try {
    if (vfs.xAccess(vfs.xFullPathName(collectionLocation), 0) != 0) {
      throw StateError('Restore generation already contains a collection');
    }
  } finally {
    await vfs.close();
  }
}

/// Checks that [databaseName] contains the collection file at [collectionLocation].
/// This works without enumerating browser databases.
Future<bool> webCollectionGenerationContainsCollection({
  required String databaseName,
  required String collectionLocation,
}) async {
  final vfs = await IndexedDbFileSystem.open(
    dbName: databaseName,
    writeAutomatically: false,
  );
  try {
    return vfs.xAccess(vfs.xFullPathName(collectionLocation), 0) != 0;
  } finally {
    await vfs.close();
  }
}

/// Retains the current generation and its immediate predecessor as a rollback
/// point while reclaiming older restore generations from browser quota.
Future<void> pruneWebCollectionGenerations(
  String prefix,
  Set<String> keep,
) async {
  if (!(web.window.indexedDB as JSObject).has('databases')) return;
  final names = await IndexedDbFileSystem.databases();
  if (names == null) return;
  for (final name in names.where(
    (name) => name.startsWith(prefix) && !keep.contains(name),
  )) {
    await IndexedDbFileSystem.deleteDatabase(name);
  }
}

/// Installs a locally generated SQLite snapshot into a fresh IndexedDB VFS.
/// The target is validated before it can be selected by the application.
Future<void> installWebCollectionSnapshot({
  required String sqliteWasmUrl,
  required String indexedDbName,
  required String collectionLocation,
  required Uint8List snapshot,
}) async {
  if (snapshot.isEmpty) throw ArgumentError('Snapshot is empty');
  final sqlite = await WasmSqlite3.loadFromUrlString(sqliteWasmUrl);
  final sourceVfs = InMemoryFileSystem(
    name: 'anki-restore-src-${_snapshotVfsSerial++}',
  );
  final sourcePath = sourceVfs.xFullPathName('snapshot.sqlite');
  sourceVfs.fileData[sourcePath] = Uint8Buffer()..addAll(snapshot);
  final targetVfs = await IndexedDbFileSystem.open(
    dbName: indexedDbName,
    writeAutomatically: false,
  );
  sqlite.registerVirtualFileSystem(sourceVfs);
  sqlite.registerVirtualFileSystem(targetVfs);
  CommonDatabase? source;
  CommonDatabase? target;
  try {
    source = sqlite.open(
      'file:snapshot.sqlite?vfs=${sourceVfs.name}',
      uri: true,
    );
    registerUnicaseCollation(source);
    _validateWebCollection(source);
    source.execute(
      "VACUUM INTO 'file:$collectionLocation?vfs=${targetVfs.name}'",
    );
    await targetVfs.flush();
    target = sqlite.open(
      'file:$collectionLocation?vfs=${targetVfs.name}',
      uri: true,
    );
    registerUnicaseCollation(target);
    _validateWebCollection(target);
    target.close();
    target = null;
  } finally {
    target?.close();
    source?.close();
    sqlite.unregisterVirtualFileSystem(sourceVfs);
    sqlite.unregisterVirtualFileSystem(targetVfs);
    await targetVfs.close();
  }
}

void _validateWebCollection(CommonDatabase database) {
  final result = database.select('PRAGMA integrity_check');
  if (result.length != 1 || result.single.values.first != 'ok') {
    throw StateError('Backup is not a valid SQLite database');
  }
  const requiredColumns = {
    'col': [
      'id',
      'crt',
      'mod',
      'scm',
      'ver',
      'dty',
      'usn',
      'ls',
      'conf',
      'models',
      'decks',
      'dconf',
      'tags',
    ],
    'notes': [
      'id',
      'guid',
      'mid',
      'mod',
      'usn',
      'tags',
      'flds',
      'sfld',
      'csum',
      'flags',
      'data',
    ],
    'cards': [
      'id',
      'nid',
      'did',
      'ord',
      'mod',
      'usn',
      'type',
      'queue',
      'due',
      'ivl',
      'factor',
      'reps',
      'lapses',
      'left',
      'odue',
      'odid',
      'flags',
      'data',
    ],
    'revlog': [
      'id',
      'cid',
      'usn',
      'ease',
      'ivl',
      'lastIvl',
      'factor',
      'time',
      'type',
    ],
  };
  for (final entry in requiredColumns.entries) {
    final objects = database.select(
      "SELECT type FROM sqlite_schema WHERE name='${entry.key}'",
    );
    if (objects.length != 1 || objects.single['type'] != 'table') {
      throw StateError('Backup is missing required Anki ${entry.key} table');
    }
    final columns = database
        .select('PRAGMA table_info(${entry.key})')
        .map((row) => row['name'] as String)
        .toSet();
    if (!columns.containsAll(entry.value)) {
      throw StateError('Backup is missing required Anki ${entry.key} columns');
    }
  }
  final version = database.select('SELECT ver FROM col');
  if (version.length != 1 || version.single['ver'] is! int) {
    throw StateError('Backup has invalid Anki collection metadata');
  }
}

/// Creates a Web SQLite driver backed by IndexedDB rather than memory-only
/// storage.
///
/// The sqlite3 WebAssembly and IndexedDB implementations are experimental and
/// do not guarantee crash durability. Applications requiring durable
/// collections must treat this driver as unsupported for that requirement or
/// supply a separately validated [CollectionSqliteDriver]. Snapshots use
/// SQLite's `VACUUM INTO` command with a temporary in-memory VFS. The host must copy
/// the version-matched `sqlite3.wasm` asset to its web assets and provide its
/// URL. [indexedDbName] is owned by the caller and is not inferred from the
/// collection location. Pass an opened [CollectionMediaStorage] to expose
/// Web media through the shared collection API.
///
/// For an explicit existing selection, [requiredExistingLocation] rejects an
/// absent file without initializing SQLite. [openMediaAfterExistingCheck]
/// runs only after that guard. The driver invokes [onExistingDatabaseOpened]
/// after the SQLite open and read of the collection table marker, not merely
/// after opening the IndexedDB VFS.
Future<CollectionSqliteDriver> experimentalWebCollectionSqliteDriver({
  required String sqliteWasmUrl,
  required String indexedDbName,
  CollectionMediaStorage? mediaStorage,
  bool closeDriverOnStorageClose = false,
  Future<void> Function()? onClose,
  String? requiredExistingLocation,
  Future<CollectionMediaStorage> Function()? openMediaAfterExistingCheck,
  Future<void> Function()? onExistingDatabaseOpened,
}) async {
  assert(mediaStorage == null || openMediaAfterExistingCheck == null);
  assert(
    requiredExistingLocation != null ||
        (openMediaAfterExistingCheck == null &&
            onExistingDatabaseOpened == null),
  );
  final sqlite = await WasmSqlite3.loadFromUrlString(sqliteWasmUrl);
  final fileSystem = await IndexedDbFileSystem.open(
    dbName: indexedDbName,
    writeAutomatically: false,
  );
  final requiredLocation = requiredExistingLocation;
  if (requiredLocation != null &&
      fileSystem.xAccess(fileSystem.xFullPathName(requiredLocation), 0) == 0) {
    await fileSystem.close();
    // A browser-side deletion outside the app's profile lease could race the
    // handoff. Upstream may have created an empty IDB shell; don't initialize
    // a SQLite file in it, switch to a default collection or delete the shell.
    throw StateError('Selected browser collection changed before opening');
  }
  late final CollectionMediaStorage? resolvedMedia;
  try {
    resolvedMedia = openMediaAfterExistingCheck == null
        ? mediaStorage
        : await openMediaAfterExistingCheck();
  } catch (_) {
    await fileSystem.close();
    rethrow;
  }
  sqlite.registerVirtualFileSystem(fileSystem, makeDefault: true);
  return CollectionSqliteDriver(
    openDatabase: requiredLocation == null
        ? (location) => sqlite.open(location, uri: true)
        : (location) async {
            if (location != requiredLocation) {
              throw StateError('Unexpected browser collection file');
            }
            final opened = sqlite.open(
              location,
              uri: true,
              mode: OpenMode.readWrite,
            );
            try {
              final schema = opened.select(
                'SELECT 1 FROM sqlite_schema WHERE name = ? AND type = ?',
                ['col', 'table'],
              );
              if (schema.isEmpty) {
                throw StateError('Selected collection schema is missing');
              }
              await onExistingDatabaseOpened?.call();
              return opened;
            } catch (_) {
              opened.close();
              rethrow;
            }
          },
    flush: fileSystem.flush,
    close: () async {
      await fileSystem.close();
      await onClose?.call();
    },
    closeDriverOnStorageClose: closeDriverOnStorageClose,
    mediaStorage: resolvedMedia,
    snapshot: (database) async {
      final vfsName = 'anki-snapshot-${_snapshotVfsSerial++}';
      final snapshotVfs = InMemoryFileSystem(name: vfsName);
      sqlite.registerVirtualFileSystem(snapshotVfs);
      try {
        database.execute(
          "VACUUM INTO 'file:collection-snapshot.db?vfs=$vfsName'",
        );
        final data = snapshotVfs.fileData.values.single;
        if (data == null || data.isEmpty) {
          throw StateError('SQLite returned an empty Web snapshot');
        }
        return Uint8List.fromList(data);
      } finally {
        snapshotVfs.fileData.clear();
        sqlite.unregisterVirtualFileSystem(snapshotVfs);
      }
    },
    exportFromSnapshot: (CommonDatabase database, build) async {
      final vfsName = 'anki-export-${_snapshotVfsSerial++}';
      final filename = 'collection-export-${_snapshotVfsSerial++}.sqlite';
      final exportVfs = InMemoryFileSystem(name: vfsName);
      sqlite.registerVirtualFileSystem(exportVfs);
      CommonDatabase? copy;
      try {
        database.execute("VACUUM INTO 'file:$filename?vfs=$vfsName'");
        copy = sqlite.open('file:$filename?vfs=$vfsName', uri: true);
        return await build(copy);
      } finally {
        copy?.close();
        exportVfs.fileData.clear();
        sqlite.unregisterVirtualFileSystem(exportVfs);
      }
    },
    readOnlySnapshot: <T>(Uint8List bytes, read) async {
      final vfsName = 'anki-apkg-import-${_snapshotVfsSerial++}';
      const filename = 'apkg-import.sqlite';
      final tempVfs = InMemoryFileSystem(name: vfsName);
      sqlite.registerVirtualFileSystem(tempVfs);
      CommonDatabase? snapshot;
      try {
        tempVfs.fileData[tempVfs.xFullPathName(filename)] = Uint8Buffer()
          ..addAll(bytes);
        snapshot = sqlite.open('file:$filename?vfs=$vfsName', uri: true);
        snapshot.execute('PRAGMA trusted_schema = OFF');
        snapshot.execute('PRAGMA query_only = ON');
        return await read(snapshot);
      } finally {
        snapshot?.close();
        tempVfs.fileData.clear();
        sqlite.unregisterVirtualFileSystem(tempVfs);
      }
    },
  );
}
