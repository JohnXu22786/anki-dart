// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:web/web.dart' as web;

const _storeName = 'anki_media_v1';
const _importStagePrefix = '\u0000apkg-stage:';
const _readChunkBytes = 64 * 1024;

/// Opens a collection media store in its own IndexedDB database.
///
/// The database name is selected by the host and should be stable for the
/// collection. WebKit can abort IndexedDB transactions storing Blobs
/// in ephemeral sessions. Store typed arrays and keep reading older Blobs.
/// Both formats are exposed to callers in bounded chunks.
final class IndexedDbCollectionMediaStorage
    implements CollectionMediaStorage, CollectionMediaImportStorage {
  IndexedDbCollectionMediaStorage._(this._database);

  final web.IDBDatabase _database;
  bool _closed = false;

  static Future<IndexedDbCollectionMediaStorage> open(
    String databaseName, {
    bool existingOnly = false,
  }) async {
    if (databaseName.isEmpty || databaseName.length > 128) {
      throw ArgumentError.value(databaseName, 'databaseName');
    }
    final request = web.window.indexedDB.open(databaseName, 1);
    request.onupgradeneeded = ((web.Event _) {
      // An upgrade here would silently replace lost restored media with an
      // empty database. Only initial profiles and new staging stores may create.
      if (existingOnly) {
        request.transaction!.abort();
        return;
      }
      final database = request.result as web.IDBDatabase;
      if (!database.objectStoreNames.contains(_storeName)) {
        database.createObjectStore(_storeName);
      }
    }).toJS;
    final database = await _requestResult<web.IDBDatabase>(request);
    if (!database.objectStoreNames.contains(_storeName)) {
      database.close();
      throw StateError('Missing media store');
    }
    return IndexedDbCollectionMediaStorage._(database);
  }

  /// Opens a separate stable IndexedDB database associated with a collection.
  static Future<IndexedDbCollectionMediaStorage> openForCollection(
    String collectionDatabaseName,
  ) => open('$collectionDatabaseName-media');

  /// Stores a media object as a Blob under its validated Anki filename.
  Future<void> write(String filename, Uint8List bytes) async {
    final key = validateAnkiMediaFilename(filename);
    _ensureOpen();
    final transaction = _database.transaction(_storeName.toJS, 'readwrite');
    final completed = _transactionCompleted(transaction);

    final store = transaction.objectStore(_storeName);
    store.put(bytes.toJS, key.toJS);
    store.delete('$_importStagePrefix$key'.toJS);
    final request = store.get(key.toJS);
    await _requestAndTransaction<JSAny?>(request, completed);
  }

  @override
  Future<String?> addFilesIfAbsent(Map<String, List<int>> files) async {
    _ensureOpen();
    final safeFiles = <String, Uint8List>{
      for (final entry in files.entries)
        validateAnkiMediaFilename(entry.key): Uint8List.fromList(entry.value),
    };
    if (safeFiles.isEmpty) return null;
    final token = web.window.crypto.randomUUID();
    final transaction = _database.transaction(_storeName.toJS, 'readwrite');
    final completed = _transactionCompleted(transaction);
    try {
      final store = transaction.objectStore(_storeName);
      final keys = (await _requestResult<JSArray>(
        store.getAllKeys(),
      )).toDart.map((key) => (key as JSString).toDart).toSet();
      if (safeFiles.keys.any(keys.contains)) {
        transaction.abort();
        try {
          await completed;
        } catch (_) {
          // The abort is the expected result for a name conflict.
        }
        throw StateError('APKG media would overwrite an existing file.');
      }
      for (final entry in safeFiles.entries) {
        store.add(entry.value.toJS, entry.key.toJS);
        store.put(token.toJS, '$_importStagePrefix${entry.key}'.toJS);
      }
      await completed;
      return token;
    } catch (_) {
      try {
        await completed;
      } catch (_) {
        // Preserve the first failure.
      }
      rethrow;
    }
  }

  @override
  Future<void> commitFilesIfOwned(Iterable<String> names, String token) async {
    await _updateOwnedStageMarkers(names, token, removeFiles: false);
  }

  @override
  Future<void> removeFilesIfOwned(Iterable<String> names, String token) async {
    await _updateOwnedStageMarkers(names, token, removeFiles: true);
  }

  Future<void> _updateOwnedStageMarkers(
    Iterable<String> names,
    String token, {
    required bool removeFiles,
  }) async {
    _ensureOpen();
    final safeNames = names.map(validateAnkiMediaFilename).toSet();
    if (safeNames.isEmpty) return;
    final transaction = _database.transaction(_storeName.toJS, 'readwrite');
    final completed = _transactionCompleted(transaction);
    try {
      final store = transaction.objectStore(_storeName);
      final ownership = <String, Future<JSAny?>>{
        for (final name in safeNames)
          name: _requestResult<JSAny?>(
            store.get('$_importStagePrefix$name'.toJS),
          ),
      };
      final values = await Future.wait(ownership.values);
      var index = 0;
      for (final name in safeNames) {
        final owner = values[index++];
        if (owner is JSString && owner.toDart == token) {
          if (removeFiles) store.delete(name.toJS);
          store.delete('$_importStagePrefix$name'.toJS);
        }
      }
      await completed;
    } catch (_) {
      try {
        await completed;
      } catch (_) {
        // Preserve the first failure.
      }
      rethrow;
    }
  }

  @override
  Future<Stream<List<int>>?> read(String filename) async {
    final key = validateAnkiMediaFilename(filename);
    _ensureOpen();
    final transaction = _database.transaction(_storeName.toJS, 'readonly');
    final completed = _transactionCompleted(transaction);
    final result = await _requestAndTransaction<JSAny?>(
      transaction.objectStore(_storeName).get(key.toJS),
      completed,
    );
    if (result == null) return null;
    if (result.isA<JSUint8Array>()) {
      return _streamBytes((result as JSUint8Array).toDart);
    }
    return _streamBlob(result as web.Blob);
  }

  @override
  Future<Iterable<String>> list() async {
    _ensureOpen();
    final transaction = _database.transaction(_storeName.toJS, 'readonly');
    final completed = _transactionCompleted(transaction);
    final result = await _requestAndTransaction<JSArray>(
      transaction.objectStore(_storeName).getAllKeys(),
      completed,
    );
    return result.toDart
        .map((key) => (key as JSString).toDart)
        .where((key) => !key.startsWith(_importStagePrefix))
        .toList();
  }

  /// Closes the IndexedDB connection. Reopen with [open] to access persisted
  /// objects again.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _database.close();
  }

  void _ensureOpen() {
    if (_closed) throw StateError('media storage is closed');
  }

  Stream<List<int>> _streamBytes(Uint8List bytes) async* {
    for (var i = 0; i < bytes.length; i += _readChunkBytes) {
      yield Uint8List.sublistView(
        bytes,
        i,
        (i + _readChunkBytes).clamp(0, bytes.length),
      );
    }
  }

  Stream<List<int>> _streamBlob(web.Blob blob) async* {
    for (var offset = 0; offset < blob.size; offset += _readChunkBytes) {
      final end = (offset + _readChunkBytes).clamp(0, blob.size);
      final buffer = await blob.slice(offset, end).arrayBuffer().toDart;
      yield Uint8List.fromList(buffer.toDart.asUint8List());
    }
  }
}

Future<T> _requestResult<T extends JSAny?>(web.IDBRequest request) {
  final completer = Completer<T>();
  request.onsuccess = ((web.Event _) {
    if (!completer.isCompleted) completer.complete(request.result as T);
  }).toJS;
  request.onerror = ((web.Event _) {
    if (!completer.isCompleted) {
      completer.completeError(
        request.error ?? StateError('IndexedDB request failed'),
      );
    }
  }).toJS;
  return completer.future;
}

Future<T> _requestAndTransaction<T extends JSAny?>(
  web.IDBRequest request,
  Future<void> completed,
) async {
  try {
    final value = await _requestResult<T>(request);
    await completed;
    return value;
  } catch (_) {
    try {
      await completed;
    } catch (_) {
      // Preserve the request or transaction error already being returned.
    }
    rethrow;
  }
}

Future<void> _transactionCompleted(web.IDBTransaction transaction) {
  final completer = Completer<void>();
  transaction.oncomplete = ((web.Event _) {
    if (!completer.isCompleted) completer.complete();
  }).toJS;
  void fail(web.Event _) {
    if (!completer.isCompleted) {
      completer.completeError(
        transaction.error ?? StateError('IndexedDB transaction failed'),
      );
    }
  }

  transaction.onerror = fail.toJS;
  transaction.onabort = fail.toJS;
  return completer.future;
}
