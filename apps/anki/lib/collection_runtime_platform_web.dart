/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_web.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_web_media.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:web/web.dart' as web;

import 'package:file_picker/file_picker.dart';

import 'profile_write_web.dart' show withBrowserLock;
import 'portable_backup.dart';
import 'snapshot_bridge_web.dart';
import 'snapshot_delta.dart';
import 'import_options_web.dart';
import 'collection_runtime.dart';
import 'core_collection_flows.dart';
import 'web_backup_identity.dart';
import 'backup_policy.dart';
import 'web_backup_lifecycle.dart';

@JS('navigator.locks')
external JSAny? get _webLockManager;

const _webSqliteAsset = 'sqlite3.wasm';
const _webIndexedDbName = 'anki.collection.sqlite.v1';
const _webBackupStoreName = 'snapshots';
const _webBackupMetadataStoreName = 'metadata';
const _webActiveGenerationMetadataKey = 'active-generation';

const _webCurrentSchemaColumns = <String, List<String>>{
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
  'graves': ['oid', 'type', 'usn'],
  'deck_config': ['id', 'name', 'mtime_secs', 'usn', 'config'],
  'config': ['KEY', 'usn', 'mtime_secs', 'val'],
  'tags': ['tag', 'usn', 'collapsed', 'config'],
  'fields': ['ntid', 'ord', 'name', 'config'],
  'templates': ['ntid', 'ord', 'name', 'mtime_secs', 'usn', 'config'],
  'notetypes': ['id', 'name', 'mtime_secs', 'usn', 'config'],
  'decks': ['id', 'name', 'mtime_secs', 'usn', 'common', 'kind'],
};

String _backupDatabaseName(ProfileId id) =>
    'anki.collection.backups.${collectionProfileKey(id)}';

String _collectionLocation(ProfileId id) =>
    'profiles/${collectionProfileKey(id)}/collection.anki2';

Future<web.IDBDatabase> _openProfileBackupDatabase(ProfileId id) async {
  final request = web.window.indexedDB.open(_backupDatabaseName(id), 2);
  request.onupgradeneeded = ((web.Event _) {
    final database = request.result as web.IDBDatabase;
    if (!database.objectStoreNames.contains(_webBackupStoreName)) {
      database.createObjectStore(_webBackupStoreName);
    }
    if (!database.objectStoreNames.contains(_webBackupMetadataStoreName)) {
      database.createObjectStore(_webBackupMetadataStoreName);
    }
  }).toJS;
  return await _webRequest(request) as web.IDBDatabase;
}

// A snapshot keeps the current media store. A portable restore selects a
// fresh pair atomically. Missing legacy metadata means the original store.
Future<String> _activeMediaName(ProfileId id) async {
  final db = await _openProfileBackupDatabase(id);
  try {
    final tx = db.transaction(_webBackupMetadataStoreName.toJS, 'readonly');
    final done = _webTransaction(tx);
    final value = await _requestsAndTransaction(
      _webRequest(
        tx.objectStore(_webBackupMetadataStoreName).get('active-media'.toJS),
      ),
      done,
    );
    final name = (value as JSString?)?.toDart;
    final base = collectionMediaDatabaseName(id);
    if (name == null || name == base) return base;
    if (!name.startsWith('$base.')) {
      throw StateError('Invalid media generation');
    }
    return name;
  } finally {
    db.close();
  }
}

Future<void> _stageMedia(String name, PortableBackup backup) async {
  final store = await IndexedDbCollectionMediaStorage.open(name);
  try {
    for (final entry in backup.media.entries) {
      await store.write(entry.key, entry.value);
    }
  } finally {
    await store.close();
  }
}

Future<String> _activeDatabaseName(ProfileId profileId) async {
  final database = await _openProfileBackupDatabase(profileId);
  String? selected;
  try {
    final transaction = database.transaction(
      _webBackupMetadataStoreName.toJS,
      'readonly',
    );
    final complete = _webTransaction(transaction);
    selected = (await _requestsAndTransaction(
      _webRequest(
        transaction
            .objectStore(_webBackupMetadataStoreName)
            .get(_webActiveGenerationMetadataKey.toJS),
      ),
      complete,
    ) as JSString?)?.toDart;
  } finally {
    database.close();
  }

  if (selected == null) {
    selected = web.window.localStorage.getItem(
      'anki.collection.active.${collectionProfileKey(profileId)}',
    );
    if (selected == null) return _webIndexedDbName;
    await _writeActiveDatabaseName(profileId, selected);
  }

  if (!await webCollectionGenerationContainsCollection(
    databaseName: selected,
    collectionLocation: _collectionLocation(profileId),
  )) {
    throw StateError('The selected browser collection generation is missing.');
  }
  return selected;
}

Future<void> _writeActiveDatabaseName(
  ProfileId profileId,
  String? databaseName, {
  String? mediaName,
}) async {
  final database = await _openProfileBackupDatabase(profileId);
  try {
    final transaction = database.transaction(
      _webBackupMetadataStoreName.toJS,
      'readwrite',
    );
    final complete = _webTransaction(transaction);
    final store = transaction.objectStore(_webBackupMetadataStoreName);
    if (mediaName != null) store.put(mediaName.toJS, 'active-media'.toJS);
    if (databaseName == null) {
      store.delete(_webActiveGenerationMetadataKey.toJS);
    } else {
      store.put(databaseName.toJS, _webActiveGenerationMetadataKey.toJS);
    }
    await complete;
  } finally {
    database.close();
  }
  try {
    final key = 'anki.collection.active.${collectionProfileKey(profileId)}';
    if (databaseName == null) {
      web.window.localStorage.removeItem(key);
    } else {
      web.window.localStorage.setItem(key, databaseName);
    }
  } catch (_) {
    // IndexedDB metadata is authoritative; this only mirrors older builds.
  }
}

/// Resolves an explicit ordinary-startup selection without creating storage.
/// A missing pointer keeps the existing first-run/default behavior.
Future<({String database, bool fromLegacy})?> _preflightOrdinarySelectedCollection(
  ProfileId profileId,
) async {
  String? selected;
  var selectedFromLegacy = false;
  final backup = await openExistingWebIndexedDbDatabase(
    _backupDatabaseName(profileId),
  );
  if (backup != null) {
    try {
      if (backup.objectStoreNames.contains(_webBackupMetadataStoreName)) {
        final transaction = backup.transaction(
          _webBackupMetadataStoreName.toJS,
          'readonly',
        );
        final complete = _webTransaction(transaction);
        final store = transaction.objectStore(_webBackupMetadataStoreName);
        final key = _webActiveGenerationMetadataKey.toJS;
        final results = await _requestsAndTransaction(
          Future.wait<JSAny?>([
            _webRequest(store.count(key)),
            _webRequest(store.get(key)),
          ]),
          complete,
        );
        // IndexedDB get() alone cannot tell a missing key from a stored null
        // or undefined. A malformed authoritative entry never falls back.
        if ((results[0] as JSNumber).toDartInt != 0) {
          final pointer = results[1];
          if (pointer == null || !pointer.isA<JSString>()) {
            throw StateError('Web collection generation metadata is invalid.');
          }
          selected = (pointer as JSString).toDart;
        }
      } else if (backup.version != 1 ||
          !backup.objectStoreNames.contains(_webBackupStoreName)) {
        throw StateError('Web collection metadata store is missing.');
      }
    } finally {
      backup.close();
    }
  }
  if (selected == null) {
    selected = web.window.localStorage.getItem(
      'anki.collection.active.' + collectionProfileKey(profileId),
    );
    selectedFromLegacy = selected != null;
  }
  if (selected == null) return null;
  if (selected.isEmpty) {
    throw StateError('Web collection generation metadata is empty.');
  }

  if (!await existingWebCollectionGenerationContainsCollection(
    databaseName: selected,
    collectionLocation: _collectionLocation(profileId),
  )) {
    throw const WebSelectedCollectionUnavailable();
  }
  return (database: selected, fromLegacy: selectedFromLegacy);
}

final Map<String, _WebProfileLease> _webProfileLeases = {};

final class _WebProfileLease {
  _WebProfileLease(this.profileKey, this._released);

  final String profileKey;
  final Completer<void> _released;
  var _references = 1;

  void retain() => _references++;

  void release() {
    if (_references == 0) return;
    _references--;
    if (_references == 0) {
      if (identical(_webProfileLeases[profileKey], this)) {
        _webProfileLeases.remove(profileKey);
      }
      _released.complete();
    }
  }
}

Future<_WebProfileLease> _acquireWebProfileLease(ProfileId profileId) async {
  _requireWebProfileLockSupport();
  final profileKey = collectionProfileKey(profileId);
  final existing = _webProfileLeases[profileKey];
  if (existing != null) {
    existing.retain();
    return existing;
  }
  final acquired = Completer<_WebProfileLease>();
  final released = Completer<void>();
  final callback = ((web.Lock? lock) {
    if (lock == null) {
      acquired.completeError(const WebProfileAlreadyOpenError());
      return Future<JSAny?>.value(null).toJS;
    }
    final lease = _WebProfileLease(profileKey, released);
    _webProfileLeases[profileKey] = lease;
    acquired.complete(lease);
    return released.future.then<JSAny?>((_) => null).toJS;
  }).toJS;
  try {
    final request = web.window.navigator.locks.request(
      'anki.collection.profile.$profileKey',
      web.LockOptions(ifAvailable: true),
      callback,
    );
    unawaited(
      request.toDart.then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          if (!acquired.isCompleted) {
            acquired.completeError(error, stackTrace);
          }
        },
      ),
    );
    return await acquired.future;
  } on Object catch (error, stackTrace) {
    if (!acquired.isCompleted) acquired.completeError(error, stackTrace);
    return acquired.future;
  }
}

_WebProfileLease _retainWebProfileLease(ProfileId profileId) {
  final key = collectionProfileKey(profileId);
  final lease = _webProfileLeases[key];
  if (lease == null) {
    throw StateError('The active Web profile lease is missing');
  }
  lease.retain();
  return lease;
}

Future<CollectionRuntime> createPlatformCollectionRuntime() async =>
    CollectionRuntime(
      locationForProfile: (profileId) async => _collectionLocation(profileId),
      createDriverForProfile: (profileId) async {
        final lease = await _acquireWebProfileLease(profileId);
        IndexedDbCollectionMediaStorage? mediaStorage;
        try {
          final trial = restoreCandidateFor(collectionProfileKey(profileId));
          final selected = trial == null
              ? await _preflightOrdinarySelectedCollection(profileId)
              : null;
          Future<IndexedDbCollectionMediaStorage> openMedia() async {
            final selectedMedia =
                trial?.media ?? await _activeMediaName(profileId);
            final opened = await IndexedDbCollectionMediaStorage.open(
              selectedMedia,
              existingOnly:
                  selectedMedia != collectionMediaDatabaseName(profileId),
            );
            mediaStorage = opened;
            return opened;
          }

          if (selected == null) await openMedia();
          return await experimentalWebCollectionSqliteDriver(
            sqliteWasmUrl: _webSqliteAsset,
            indexedDbName:
                trial?.database ?? selected?.database ?? _webIndexedDbName,
            mediaStorage: mediaStorage,
            closeDriverOnStorageClose: true,
            onClose: () async => lease.release(),
            requiredExistingLocation: selected == null
                ? null
                : _collectionLocation(profileId),
            openMediaAfterExistingCheck: selected == null ? null : openMedia,
            onExistingDatabaseOpened: selected != null && selected.fromLegacy
                ? () => _writeActiveDatabaseName(profileId, selected.database)
                : null,
          );
        } catch (_) {
          try {
            await mediaStorage?.close();
          } finally {
            lease.release();
          }
          rethrow;
        }
      },
    );

// REQUIRES_NATIVE: Core's collection-owned media filesystem is not available
// in the browser build. A server-backed media service is the future connection.
Future<Stream<List<int>>?> readCoreMedia(
  String collectionLocation,
  String filename,
) => Future.error(
  UnsupportedError('Anki Core media files are unavailable on Web.'),
);

Future<T> withStagedCoreMediaFile<T>(
  String filename,
  List<int> bytes,
  Future<T> Function(String path) action,
) => Future.error(
  UnsupportedError('Anki Core media files are unavailable on Web.'),
);

Future<String> ensureCoreBackupDirectory(
  String collectionLocation, {
  bool? force,
}) =>
    Future.error(UnsupportedError('Anki Core backups are unavailable on Web.'));

/// Browser-local backup operations; snapshots are profile-scoped and contain
/// collection data only (media is stored separately).
final class WebBackupHistoryFlows
    implements
        BackupHistoryActions,
        SnapshotRetentionActions,
        PortableBackupActions,
        CollectionPackageActions,
        SnapshotBridgeActions {
  WebBackupHistoryFlows(this.runtime, this.profileId, this.callbacks);
  final CollectionRuntime runtime;
  final ProfileId profileId;
  final CollectionOpenCallbacks Function(CollectionSqliteStorage) callbacks;

  @override
  bool get isBrowserLocal => true;

  Future<web.IDBDatabase> _open() => _openProfileBackupDatabase(profileId);

  @override
  Future<bool> createBackup({bool force = false}) async {
    return runtime.withActiveProfileLifecycle(profileId, callbacks, (
      _,
      _,
    ) async {
      final bytes = await runtime.storage!.createSnapshot();
      await _saveHistory(bytes, automatic: !force);
      return true;
    });
  }

  // WebKit ephemeral IndexedDB rejects Blobs. Keep legacy Blob reads.
  Future<void> _saveHistory(Uint8List bytes, {bool automatic = false}) async {
    final created = DateTime.now();
    final token =
        '${automatic ? 'auto-' : ''}${web.window.crypto.randomUUID()}~${bytes.length}';
    final id = webBackupHistoryId(
      created,
      PortableBackup.hasHeader(bytes) ? '$token.ankibackup' : token,
    );
    final db = await _open();
    try {
      final tx = db.transaction(_webBackupStoreName.toJS, 'readwrite');
      final done = _webTransaction(tx);
      tx.objectStore(_webBackupStoreName).add(bytes.toJS, id.toJS);
      await done;
    } finally {
      db.close();
    }
  }

  @override
  Future<List<CoreBackupHistoryEntry>> listBackupHistory() async {
    final db = await _open();
    try {
      final tx = db.transaction(_webBackupStoreName.toJS, 'readonly');
      final done = _webTransaction(tx);
      final keysFuture = _webRequest(
        tx.objectStore(_webBackupStoreName).getAllKeys(),
      );
      // A typed array is materialized on read. Enumerate IDs only and read
      // legacy records individually so opening history never loads all copies.
      final keys = await _requestsAndTransaction(keysFuture, done) as JSArray;
      final result = <CoreBackupHistoryEntry>[];
      for (final key in keys.toDart) {
        final id = (key as JSString).toDart;
        final match = RegExp(r'~([0-9]+)(?:\.ankibackup)?$').firstMatch(id);
        int size;
        if (match != null) {
          size = int.parse(match[1]!);
        } else {
          final read = db.transaction(_webBackupStoreName.toJS, 'readonly');
          final completed = _webTransaction(read);
          final value = await _requestsAndTransaction(
            _webRequest(read.objectStore(_webBackupStoreName).get(key)),
            completed,
          );
          if (value == null) continue;
          size = value.isA<JSUint8Array>()
              ? (value as JSUint8Array).toDart.length
              : (value as web.Blob).size;
        }
        result.add((path: id, size: size, modified: webBackupHistoryDate(id)));
      }
      return result..sort((a, b) => b.modified.compareTo(a.modified));
    } finally {
      db.close();
    }
  }

  Future<Uint8List> _portableBytes() async => await runtime
      .withActiveProfileLifecycle(profileId, callbacks, (_, _) async {
        final storage = runtime.storage!;
        final snapshot = await storage.createSnapshot();
        var total = snapshot.length;
        final media = <String, Uint8List>{};
        for (final name in await storage.listMedia()) {
          if (media.length >= 20000) throw StateError('Too many media files');
          final stream = await storage.readMedia(name);
          if (stream == null) throw StateError('Missing media during export');
          final buffer = BytesBuilder(copy: false);
          await for (final chunk in stream) {
            total += chunk.length;
            if (total > PortableBackup.maxBytes) {
              throw StateError('Backup exceeds 128 MiB');
            }
            buffer.add(chunk);
          }
          media[name] = buffer.takeBytes();
        }
        return PortableBackup(snapshot, media).encode();
      });

  @override
  bool get bridgeAvailable => bridgeEnabled;

  // Settings routes are rebuilt after restores. Retain one verified baseline
  // per live runtime, and discard it when another profile uses the bridge.
  static final _baselines = Expando<({String key, SnapshotBaseline cache})>();
  SnapshotBaseline get _baseline {
    final key = collectionProfileKey(profileId);
    final current = _baselines[runtime];
    if (current != null && current.key == key) return current.cache;
    final cache = SnapshotBaseline();
    _baselines[runtime] = (key: key, cache: cache);
    return cache;
  }

  @override
  Future<bool> transferSnapshot(
    String token, {
    required bool upload,
    required Future<bool> Function(String? version) confirm,
  }) async {
    if (!bridgeEnabled) throw UnsupportedError('Snapshot bridge disabled');
    final baseline = _baseline;
    if (upload) {
      final info = await bridgeRequest('HEAD', token);
      final version = info.status == 404 ? null : bridgeVersion(info);
      if (!await confirm(version)) return false;
      final bytes = await _portableBytes();
      await uploadSnapshot(token, bytes, version, baseline,
        info.headers.get(SnapshotDelta.header));
    } else {
      final backup = await downloadSnapshot(token, baseline);
      if (!await confirm(null)) return false;
      // Complete the safety copy including media before switching generations.
      await _saveHistory(await _portableBytes());
      await _restore(null, backup);
    }
    return true;
  }

  @override
  Future<void> downloadPortable() async {
    final bytes = await _portableBytes();
    _download(bytes, 'ankibackup');
  }

  @override
  Future<void> downloadCollectionPackage() async {
    final bytes = await runtime.withActiveProfileLifecycle(
      profileId,
      callbacks,
      (_, _) => runtime.storage!.exportCollectionPackage(),
    );
    _download(bytes, 'colpkg');
  }

  void _download(Uint8List bytes, String extension) {
    final url = web.URL.createObjectURL(web.Blob([bytes.toJS].toJS));
    try {
      (web.HTMLAnchorElement()
            ..href = url
            ..download =
                'anki-${DateTime.now().millisecondsSinceEpoch}.$extension')
          .click();
    } finally {
      Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
    }
  }

  @override
  Future<bool> importPortable(Future<bool> Function(String) confirm) async {
    final file = await FilePicker.pickFile(
      webOptions: importOptions,
      type: FileType.custom,
      allowedExtensions: const ['ankibackup', 'colpkg'],
    );
    if (file == null) return false;
    final collectionPackage = file.name.toLowerCase().endsWith('.colpkg');
    final limit = collectionPackage
        ? maxLocalApkgBytes
        : PortableBackup.maxBytes;
    final tooLarge = FormatException('Backup exceeds ${limit ~/ 1048576} MiB');
    if ((file.lengthSync() ?? 0) > limit) {
      throw tooLarge;
    }
    final buffer = BytesBuilder(copy: false);
    await for (final chunk in file.readAsByteStream()) {
      if (buffer.length + chunk.length > limit) {
        throw tooLarge;
      }
      buffer.add(chunk);
    }
    final bytes = buffer.takeBytes();
    final portable = collectionPackage
        ? PortableBackup.fromCollectionPackage(bytes)
        : PortableBackup.decode(bytes);
    final requiredBytes =
        portable.database.length +
        portable.media.values.fold<int>(0, (sum, b) => sum + b.length);
    final estimate = await web.window.navigator.storage.estimate().toDart;
    if (estimate.quota - estimate.usage < requiredBytes) {
      throw StateError('Insufficient browser storage');
    }
    if (!await confirm(file.name)) return false;
    await _restore(null, portable);
    return true;
  }

  @override
  Future<void> restoreBackup(CoreBackupHistoryEntry selectedBackup) =>
      _restore(selectedBackup, null);

  @override
  Future<List<String>> verifiedCandidates(
    int days, {
    List<String>? confirmed,
  }) async {
    final settings = BackupRetentionSettings.fromJson({
      'intervalHours': 1,
      'retentionDays': days,
    });
    final history =
        (await listBackupHistory())
            .where((h) => isAutomaticSnapshot(h.path))
            .toList()
          ..sort((a, b) {
            final time = a.modified.compareTo(b.modified);
            return time == 0 ? a.path.compareTo(b.path) : time;
          });
    if (history.length < 2) return const [];
    final latest = history.last;
    final ids = previewBackupRetention(
      [
        for (final h in history)
          BackupRetentionCandidate(id: h.path, createdAt: h.modified),
      ],
      DateTime.now().toUtc(),
      settings,
    ).map((h) => h.id).toList();
    if (ids.isEmpty) return const [];
    await _restore(
      latest,
      null,
      afterValidation: () async {
        if (confirmed == null) return;
        if (ids.length != confirmed.length ||
            !ids.toSet().containsAll(confirmed) ||
            ids.contains(latest.path)) {
          throw StateError('Backup selection changed');
        }
        final current = (await listBackupHistory())
            .where((h) => isAutomaticSnapshot(h.path))
            .toSet();
        if (current.length != history.length || !current.containsAll(history)) {
          throw StateError('Backup history changed');
        }
        if ((runtime.storage!.readCollectionConfig(autoBackupDaysKey) ?? 30) !=
            days) {
          throw StateError('Backup policy changed');
        }
        final db = await _open();
        try {
          final tx = db.transaction(_webBackupStoreName.toJS, 'readwrite');
          final done = _webTransaction(tx);
          for (final id in ids) {
            tx.objectStore(_webBackupStoreName).delete(id.toJS);
          }
          await done;
        } finally {
          db.close();
        }
      },
    );
    return ids;
  }

  Future<void> _restore(
    CoreBackupHistoryEntry? selectedBackup,
    PortableBackup? portable, {
    Future<void> Function()? afterValidation,
  }) async {
    await runtime.withActiveProfileLifecycle(
      profileId,
      callbacks,
      (
        closeCurrent,
        reopenCurrent,
      ) => _withBrowserRestoreLock(profileId, () async {
        final Uint8List bytes;
        if (portable != null) {
          bytes = portable!.database;
        } else {
          final db = await _open();
          late JSAny stored;
          try {
            final tx = db.transaction(_webBackupStoreName.toJS, 'readonly');
            final done = _webTransaction(tx);
            final value = await _requestsAndTransaction(
              _webRequest(
                tx
                    .objectStore(_webBackupStoreName)
                    .get(selectedBackup!.path.toJS),
              ),
              done,
            );
            if (value == null) throw StateError('Backup no longer exists');
            stored = value;
          } finally {
            db.close();
          }
          final raw = stored.isA<JSUint8Array>()
              ? (stored as JSUint8Array).toDart
              : (await (stored as web.Blob).arrayBuffer().toDart).toDart
                    .asUint8List();
          if (PortableBackup.hasHeader(raw) !=
              selectedBackup.path.endsWith('.ankibackup')) {
            throw const FormatException('Unexpected backup format');
          }
          if (PortableBackup.hasHeader(raw)) {
            portable = PortableBackup.decode(raw);
            bytes = portable!.database;
          } else {
            bytes = raw;
          }
        }
        final oldMedia = await _activeMediaName(profileId);
        final stagedMedia = portable == null
            ? null
            : '${collectionMediaDatabaseName(profileId)}.${web.window.crypto.randomUUID()}';
        final previous = await _activeDatabaseName(profileId);
        final profileKey = collectionProfileKey(profileId);
        final prefix = 'anki.collection.restore.$profileKey.';
        final generation = webRestoreGenerationName(
          profileKey,
          web.window.crypto.randomUUID(),
        );
        final location = _collectionLocation(profileId);
        await ensureFreshWebCollectionGeneration(
          databaseName: generation,
          collectionLocation: location,
        );
        try {
          await installWebCollectionSnapshot(
            sqliteWasmUrl: _webSqliteAsset,
            indexedDbName: generation,
            collectionLocation: location,
            snapshot: bytes,
          );
          final candidateDriver = await experimentalWebCollectionSqliteDriver(
            sqliteWasmUrl: _webSqliteAsset,
            indexedDbName: generation,
            closeDriverOnStorageClose: true,
          );
          CollectionSqliteStorage? candidate;
          try {
            candidate = await CollectionSqliteStorage.open(
              driver: candidateDriver,
              location: location,
            );
            if (portable != null) {
              await _validateCurrentWebCollectionSchema(candidate);
            }
            await openOrCreateCollection(
              candidate,
              callbacks(candidate),
              serverMode: false,
            );
            await _validateCurrentWebCollectionSchema(candidate);
            if (await candidate.quickCheckCorrupt()) {
              throw StateError('Restored collection failed SQLite quick_check');
            }
          } finally {
            await candidate?.close();
          }
          if (portable != null) await _stageMedia(stagedMedia!, portable!);
        } catch (_) {
          try {
            if (stagedMedia != null) {
              await deleteWebCollectionGeneration(stagedMedia);
            }
            await deleteWebCollectionGeneration(generation);
          } catch (_) {
            // A blocked browser deletion is recoverable; the generation is not selected.
          }
          rethrow;
        }

        if (afterValidation != null) {
          // Validation uses the restore path in a temporary generation. Never
          // switch the active pointer or close the live collection during preview.
          await deleteWebCollectionGeneration(generation);
          await afterValidation();
          return;
        }
        final leasePin = _retainWebProfileLease(profileId);
        try {
          try {
            await closeCurrent();
          } catch (_) {
            try {
              await closeCurrent();
              await reopenCurrent();
            } catch (_) {
              // Keep the original close error; the old generation remains selected.
            }
            try {
              if (stagedMedia != null) {
                await deleteWebCollectionGeneration(stagedMedia);
              }
              await deleteWebCollectionGeneration(generation);
            } catch (_) {}
            rethrow;
          }
          try {
            await openBeforePublishing(
              profile: collectionProfileKey(profileId),
              candidate: (database: generation, media: stagedMedia ?? oldMedia),
              reopen: reopenCurrent,
              publish: () => _writeActiveDatabaseName(
                profileId,
                generation,
                mediaName: stagedMedia,
              ),
            );
          } catch (error, stackTrace) {
            try {
              await closeCurrent();
            } catch (_) {}
            final restoredPrevious =
                await restorePreviousWebCollectionGeneration(
                  isPreviousSelected: () async =>
                      await _activeDatabaseName(profileId) == previous &&
                      await _activeMediaName(profileId) == oldMedia,
                  restorePointer: () async {
                    try {
                      await _writeActiveDatabaseName(
                        profileId,
                        previous,
                        mediaName: oldMedia,
                      );
                      return true;
                    } on Object {
                      return false;
                    }
                  },
                  reopenPrevious: reopenCurrent,
                );
            if (restoredPrevious) {
              try {
                if (stagedMedia != null) {
                  await deleteWebCollectionGeneration(stagedMedia);
                }
                await deleteWebCollectionGeneration(generation);
              } catch (_) {}
            } else {
              throw StateError(
                'Restore failed and the previous collection could not be reopened. '
                'The collection is closed; reload after browser storage is available.',
              );
            }
            Error.throwWithStackTrace(error, stackTrace);
          }
          if (stagedMedia != null) {
            try {
              await pruneWebCollectionGenerations(
                '${collectionMediaDatabaseName(profileId)}.',
                {oldMedia, stagedMedia},
              );
            } catch (_) {
              // A blocked deletion must not undo the successful restore.
            }
          }
          try {
            await pruneWebCollectionGenerations(prefix, {generation, previous});
          } catch (_) {
            // A completed restore must remain a success if browser deletion is blocked.
          }
        } finally {
          leasePin.release();
        }
      }),
    );
  }
}

BackupHistoryActions createWebBackupHistoryFlows(
  CollectionRuntime runtime,
  ProfileId profileId,
  CollectionOpenCallbacks Function(CollectionSqliteStorage) callbacks,
) => WebBackupHistoryFlows(runtime, profileId, callbacks);

Future<T> _withBrowserRestoreLock<T>(
  ProfileId profileId,
  Future<T> Function() operation,
) async {
  _requireWebProfileLockSupport();
  return withBrowserLock('anki.collection.restore.${collectionProfileKey(profileId)}',operation);
}

void _requireWebProfileLockSupport() {
  final isSecureContext = web.window.isSecureContext;
  final hasLockManager = !_webLockManager.isUndefinedOrNull;
  final issue = webProfileLockSupportIssue(
    isSecureContext: isSecureContext,
    hasLockManager: hasLockManager,
  );
  if (issue != null) {
    throw WebProfileLockSupportError(issue);
  }
}

Future<void> _validateCurrentWebCollectionSchema(
  CollectionSqliteStorage storage,
) async {
  if (await storage.queryInt('SELECT ver FROM col') != 18) {
    throw StateError('Restored collection was not upgraded to schema 18');
  }
  for (final entry in _webCurrentSchemaColumns.entries) {
    final type = await storage.queryString(
      "SELECT type FROM sqlite_schema WHERE name='${entry.key}'",
    );
    if (type != 'table') {
      throw StateError(
        'Restored collection is missing required ${entry.key} table',
      );
    }
    final names = entry.value.map((name) => "'$name'").join(', ');
    final present = await storage.queryInt(
      "SELECT COUNT(*) FROM pragma_table_info('${entry.key}') "
      'WHERE name IN ($names)',
    );
    if (present != entry.value.length) {
      throw StateError(
        'Restored collection is missing required ${entry.key} columns',
      );
    }
  }
}

Future<JSAny?> _webRequest(web.IDBRequest request) {
  final completer = Completer<JSAny?>();
  request.onsuccess = ((web.Event _) => completer.complete(
    request.result,
  )).toJS;
  request.onerror = ((web.Event _) => completer.completeError(
    request.error ?? StateError('IndexedDB request failed'),
  )).toJS;
  return completer.future;
}

Future<void> _webTransaction(web.IDBTransaction tx) {
  final completer = Completer<void>();
  tx.oncomplete = ((web.Event _) {
    if (!completer.isCompleted) completer.complete();
  }).toJS;
  void fail(web.Event _) {
    if (!completer.isCompleted) {
      completer.completeError(
        tx.error ?? StateError('IndexedDB transaction failed'),
      );
    }
  }

  tx.onerror = fail.toJS;
  tx.onabort = fail.toJS;
  return completer.future;
}

Future<T> _requestsAndTransaction<T>(
  Future<T> request,
  Future<void> completed,
) async {
  try {
    final value = await request;
    await completed;
    return value;
  } catch (_) {
    try {
      await completed;
    } catch (_) {
      // Keep the request failure if the transaction aborts too.
    }
    rethrow;
  }
}

// REQUIRES_NATIVE: Core-owned backup packages are unavailable on Web.
Future<List<({String path, int size, DateTime modified})>> listCoreBackupFiles(
  String collectionLocation,
) => Future.error(
  UnsupportedError('Anki Core backup history is unavailable on Web.'),
);
