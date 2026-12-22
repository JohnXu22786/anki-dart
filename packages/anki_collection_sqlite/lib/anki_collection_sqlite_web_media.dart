// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:async';
import 'dart:math';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:web/web.dart' as web;

const _storeName = 'anki_media_v1';
const _importStagePrefix = '\u0000apkg-stage:';
const _versionKey = '\u0000media-version';
const _trashPrefix = '\u0000trash:';
const _readChunkBytes = 64 * 1024;

/// Opens a collection media store in its own IndexedDB database.
///
/// The database name is selected by the host and should be stable for the
/// collection. WebKit can abort IndexedDB transactions storing Blobs
/// in ephemeral sessions. Store typed arrays and keep reading older Blobs.
/// Both formats are exposed to callers in bounded chunks.
final class IndexedDbCollectionMediaStorage
    implements
        CollectionMediaStorage,
        CollectionMediaImportStorage,
        CollectionEditorMediaPublishStorage,
        CollectionMediaTrashPurge,
        CollectionMediaTrash {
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

  /// Stores a media object as a typed array under its validated Anki filename.
  Future<void> write(String filename, Uint8List bytes) async {
    final key = validateAnkiMediaFilename(filename);
    _ensureOpen();
    final transaction = _database.transaction(_storeName.toJS, 'readwrite');
    final completed = _transactionCompleted(transaction);

    final store = transaction.objectStore(_storeName);
    store.put(_newVersion().toJS, _versionKey.toJS);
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
    final token = _newVersion();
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
      store.put(token.toJS, _versionKey.toJS);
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
  Future<CollectionEditorMediaPublicationResult> publishEditorMediaIfAbsent(
    Map<String, List<int>> files, {
    String? expectedVersion,
  }) async {
    if (files.isEmpty && expectedVersion == null) {
      return (
        outcome: CollectionEditorMediaPublication.published,
        version: null,
      );
    }
    final safeFiles = <String, Uint8List>{};
    final String version;
    final web.IDBTransaction transaction;
    try {
      _ensureOpen();
      if (files.length > CollectionSqliteStorage.editorImageDraftMaxFiles) {
        throw const FormatException();
      }
      var total = 0;
      for (final entry in files.entries) {
        final name = validateAnkiMediaFilename(entry.key);
        total += entry.value.length;
        if (name.lastIndexOf('.') <= 0 ||
            safeFiles.containsKey(name) ||
            entry.value.isEmpty ||
            entry.value.length > CollectionSqliteStorage.editorImageMaxBytes ||
            total > CollectionSqliteStorage.editorImageDraftMaxBytes) {
          throw const FormatException();
        }
        safeFiles[name] = Uint8List.fromList(entry.value);
      }
      version = _newVersion();
      transaction = _database.transaction(_storeName.toJS, 'readwrite');
    } catch (error, trace) {
      Error.throwWithStackTrace(
        CollectionEditorMediaPublicationNotStarted(error),
        trace,
      );
    }
    final completed = Completer<bool>();
    transaction.oncomplete = ((web.Event _) {
      completed.complete(true);
    }).toJS;
    transaction.onabort = ((web.Event _) {
      completed.complete(false);
    }).toJS;
    // A request error is not the terminal transaction outcome. Leave its
    // default abort behavior in place and wait for onabort/oncomplete.
    try {
      final store = transaction.objectStore(_storeName);
      // Queue both reads before awaiting. Their callbacks keep the browser
      // transaction active; no unrelated async work runs in this transaction.
      final keysFuture = _requestResult<JSArray>(store.getAllKeys());
      final versionFuture = expectedVersion == null
          ? Future<JSAny?>.value()
          : _requestResult<JSAny?>(store.get(_versionKey.toJS));
      final reads = await Future.wait<JSAny?>([keysFuture, versionFuture]);
      final keys = (reads[0] as JSArray).toDart
          .map((key) => (key as JSString).toDart)
          .toSet();
      final current = (reads[1] as JSString?)?.toDart;
      final refused = expectedVersion != null && current != expectedVersion
          ? CollectionEditorMediaPublication.changed
          : safeFiles.keys.any(keys.contains)
          ? CollectionEditorMediaPublication.nameTaken
          : null;
      if (refused != null) {
        // There are no queued mutations. Still wait for a terminal abort
        // before classifying a refusal as definitely not published.
        transaction.abort();
        if (!await completed.future) return (outcome: refused, version: null);
        throw StateError('Media refusal transaction was not aborted.');
      }
      if (safeFiles.isEmpty) {
        if (await completed.future) {
          return (
            outcome: CollectionEditorMediaPublication.published,
            version: expectedVersion,
          );
        }
        throw StateError('Media publication verification was aborted.');
      }
      store.put(version.toJS, _versionKey.toJS);
      for (final entry in safeFiles.entries) {
        store.add(entry.value.toJS, entry.key.toJS);
      }
      if (await completed.future) {
        return (
          outcome: CollectionEditorMediaPublication.published,
          version: version,
        );
      }
      throw transaction.error ?? StateError('Editor media write aborted.');
    } catch (_) {
      if (!completed.isCompleted) {
        try {
          transaction.abort();
        } catch (_) {
          // Already completing; wait for the terminal event.
        }
        await completed.future;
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
          if (removeFiles) {
            store.put(_newVersion().toJS, _versionKey.toJS);
            store.delete(name.toJS);
          }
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
        .where(
          (key) =>
              key != _versionKey &&
              !key.startsWith(_importStagePrefix) &&
              !key.startsWith(_trashPrefix),
        )
        .toList();
  }

  @override
  Future<bool> hasTrash() async => (await trashNames()).isNotEmpty;

  @override
  Future<List<String>> trashNames() async {
    _ensureOpen();
    final tx = _database.transaction(_storeName.toJS, 'readonly');
    final keys = await _requestAndTransaction<JSArray>(
      tx.objectStore(_storeName).getAllKeys(),
      _transactionCompleted(tx),
    );
    return keys.toDart
        .map((k) => (k as JSString).toDart)
        .where((name) => name.startsWith(_trashPrefix))
        .map((name) => name.substring(_trashPrefix.length))
        .toList()
      ..sort();
  }

  @override
  Future<String> mediaVersion() async {
    _ensureOpen();
    final tx = _database.transaction(_storeName.toJS, 'readonly');
    final value = await _requestAndTransaction<JSAny?>(
      tx.objectStore(_storeName).get(_versionKey.toJS),
      _transactionCompleted(tx),
    );
    return value == null ? '' : (value as JSString).toDart;
  }

  @override
  Future<void> moveToTrash(List<String> names, {required String version}) =>
      _move(names, version);
  @override
  Future<void> restoreTrash() => _move(null, null);
  @override
  Future<void> restoreTrashAtVersion(String version) => _move(null, version);

  @override
  Future<void> purgeTrash(List<String> names, {required String version}) async {
    _ensureOpen();
    final selected = names.toSet();
    if (selected.length != names.length) {
      throw ArgumentError('Duplicate media trash filename');
    }
    for (final name in selected) {
      validateAnkiMediaFilename(name);
    }
    final tx = _database.transaction(_storeName.toJS, 'readwrite');
    final done = _transactionCompleted(tx);
    try {
      final store = tx.objectStore(_storeName);
      final value = await _requestResult<JSAny?>(store.get(_versionKey.toJS));
      if (version != (value == null ? '' : (value as JSString).toDart)) {
        throw StateError('Media changed since preview.');
      }
      final keys = (await _requestResult<JSArray>(
        store.getAllKeys(),
      )).toDart.map((key) => (key as JSString).toDart).toSet();
      final trash = {
        for (final key in keys)
          if (key.startsWith(_trashPrefix)) key.substring(_trashPrefix.length),
      };
      if (trash.length != selected.length || !trash.containsAll(selected)) {
        throw StateError('Media trash changed since preview.');
      }
      // Refuse any ambiguous active or staged same-name entry; only trash keys
      // validated against the preview may be permanently removed.
      if (selected.any(
        (name) =>
            keys.contains(name) || keys.contains('$_importStagePrefix$name'),
      )) {
        throw StateError('Media name is active or being imported.');
      }
      store.put(_newVersion().toJS, _versionKey.toJS);
      for (final name in selected) {
        store.delete('$_trashPrefix$name'.toJS);
      }
      await done;
    } catch (_) {
      try {
        tx.abort();
      } catch (_) {}
      try {
        await done;
      } catch (_) {}
      rethrow;
    }
  }

  // Keep source and target in the same IDB transaction. Never overwrite a
  // replacement, or move an incompletely staged package file.
  Future<void> _move(List<String>? selected, String? version) async {
    _ensureOpen();
    final tx = _database.transaction(_storeName.toJS, 'readwrite');
    final done = _transactionCompleted(tx);
    try {
      final store = tx.objectStore(_storeName);
      final v = await _requestResult<JSAny?>(store.get(_versionKey.toJS));
      if (version != null &&
          version != (v == null ? '' : (v as JSString).toDart))
        throw StateError('Media changed since preview.');
      store.put(_newVersion().toJS, _versionKey.toJS);
      final keys = (await _requestResult<JSArray>(
        store.getAllKeys(),
      )).toDart.map((key) => (key as JSString).toDart).toSet();
      final names =
          selected?.toSet() ??
          {
            for (final key in keys)
              if (key.startsWith(_trashPrefix))
                key.substring(_trashPrefix.length),
          };
      for (final name in names) {
        validateAnkiMediaFilename(name);
        final source = selected == null ? '$_trashPrefix$name' : name;
        final dest = selected == null ? name : '$_trashPrefix$name';
        // Restore independent files while keeping both versions of conflicts.
        if (selected == null &&
            (keys.contains(dest) || keys.contains("$_importStagePrefix$name")))
          continue;
        if (keys.contains(dest) ||
            !keys.contains(source) ||
            keys.contains('$_importStagePrefix$name')) {
          throw StateError('Media changed or name already exists: $name');
        }
        final value = await _requestResult<JSAny?>(store.get(source.toJS));
        if (value == null) throw StateError('Missing file: $name');
        store.add(value, dest.toJS);
        store.delete(source.toJS);
      }
      await done;
    } catch (_) {
      try {
        tx.abort();
      } catch (_) {}
      try {
        await done;
      } catch (_) {}
      rethrow;
    }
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

// getRandomValues is available on LAN origins where randomUUID is absent.
String _newVersion() {
  final rng = Random.secure();
  return base64UrlEncode(List.generate(16, (_) => rng.nextInt(256)));
}
