// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:io';

import 'package:anki_collection_schema/anki_collection_schema.dart';
import 'package:crypto/crypto.dart';
import 'package:sqlite3/sqlite3.dart';

/// Rebuilds known index-only damage in a closed, private Anki schema-11 copy.
///
/// [workspace] must be a freshly created, caller-owned temporary directory,
/// not an application profile. Its only entry must be a detached
/// collection.anki2 snapshot; the caller owns its lifetime and must not open
/// or hand it to another process while this operation runs. This API is
/// intentionally not an active-collection adapter and does not recover media.
/// It detects ordinary source changes; it does not lock paths against racing
/// processes. Unsupported catalog variations and healthy inputs are rejected.
Future<File> rebuildDetachedCollectionIndexes(
  Directory workspace, {
  bool Function()? isCancelled,
}) async {
  final workspacePath = workspace.absolute.path;
  if (await FileSystemEntity.type(workspacePath, followLinks: false) !=
          FileSystemEntityType.directory ||
      await workspace.resolveSymbolicLinks() != workspacePath) {
    throw const FormatException('Recovery workspace is not a real directory.');
  }
  final prefix = workspacePath + Platform.pathSeparator;
  final source = File(prefix + 'collection.anki2');
  Future<Digest> fingerprint() async {
    if (await FileSystemEntity.type(source.path, followLinks: false) !=
            FileSystemEntityType.file ||
        await source.resolveSymbolicLinks() != source.path) {
      throw const FormatException('Detached collection snapshot is missing.');
    }
    for (final suffix in ['-journal', '-wal', '-shm']) {
      if (await FileSystemEntity.type(
            source.path + suffix,
            followLinks: false,
          ) !=
          FileSystemEntityType.notFound) {
        throw const FormatException('Snapshot has SQLite sidecar files.');
      }
    }
    return sha256.bind(source.openRead()).single;
  }

  void checkCancelled() {
    if (isCancelled?.call() ?? false) {
      throw const FormatException('Collection recovery was cancelled.');
    }
  }

  checkCancelled();
  final entries = await workspace.list(followLinks: false).toList();
  if (entries.length != 1 || entries.single.path != source.path) {
    throw const FormatException(
      'Recovery workspace is not a detached snapshot.',
    );
  }
  final before = await fingerprint();
  final output = await workspace.createTemp('recovery-');
  var publish = false;
  try {
    // createTemp owns a fresh directory; create the staged file with
    // exclusive mode so this operation never overwrites a caller file.
    final staged = File(
      output.path + Platform.pathSeparator + 'snapshot.anki2',
    );
    await staged.create(exclusive: true);
    await source.openRead().pipe(staged.openWrite());
    if (await sha256.bind(staged.openRead()).single != before ||
        await fingerprint() != before) {
      throw const FormatException('Snapshot changed while copying.');
    }
    checkCancelled();
    // Recheck sidecars after staging too. This API cannot lock or pin the
    // caller's source; callers must provide a closed, quiescent private copy.
    if (await fingerprint() != before) {
      throw const FormatException('Snapshot changed before recovery.');
    }
    checkCancelled();
    _rebuildKnownIndexes(staged);
    checkCancelled();
    final recovered = sqlite3.open(staged.path, mode: OpenMode.readOnly);
    try {
      final checks = _integrity(recovered);
      if (checks.length != 1 || checks.single != 'ok') {
        throw const FormatException(
          'Recovered snapshot could not be reopened.',
        );
      }
    } finally {
      recovered.close();
    }
    checkCancelled();
    if (await fingerprint() != before) {
      throw const FormatException('Snapshot changed during recovery.');
    }
    publish = true;
    return staged;
  } finally {
    if (!publish) {
      // Cleanup is best-effort and limited to the temporary directory this
      // call created; don't mask the recovery error or touch the source.
      try {
        await output.delete(recursive: true);
      } on FileSystemException {
        // A failed cleanup leaves only a private temporary artifact.
      }
    }
  }
}

void _rebuildKnownIndexes(File staged) {
  final clean = sqlite3.openInMemory();
  Database? target;
  try {
    clean.execute(collectionSchema11Sql);
    final expected = _schema(clean);
    target = sqlite3.open(staged.path, mode: OpenMode.readWrite);
    target.execute('PRAGMA trusted_schema = OFF');
    if (!_sameSchema(expected, _schema(target))) {
      throw const FormatException('Snapshot is not a supported Anki schema.');
    }
    if (target.select('SELECT ver FROM col WHERE id = 1').single['ver'] != 11) {
      throw const FormatException(
        'Snapshot is not an Anki schema-11 collection.',
      );
    }
    final issues = _integrity(target);
    final indexes = expected
        .where((row) => row[0] == 'index')
        .map((row) => row[1] as String)
        .toSet();
    final damaged = <String>{};
    final missingIndexRow = RegExp(
      r'^row [0-9]+ missing from index ([a-z_]+)$',
    );
    final wrongIndexCount = RegExp(r'^wrong # of entries in index ([a-z_]+)$');
    for (final issue in issues) {
      final name =
          (missingIndexRow.firstMatch(issue) ??
                  wrongIndexCount.firstMatch(issue))
              ?.group(1);
      if (name == null || !indexes.contains(name)) {
        throw const FormatException('Cannot safely recover this corruption.');
      }
      damaged.add(name);
    }
    target.execute('BEGIN EXCLUSIVE');
    try {
      for (final name in damaged) {
        // Identifiers come only from the exact pinned schema, never source SQL.
        target.execute('REINDEX "' + name + '"');
      }
      final remaining = _integrity(target);
      if (remaining.length != 1 || remaining.single != 'ok') {
        throw const FormatException('Rebuilt collection is not consistent.');
      }
      target.execute('COMMIT');
    } on Object {
      target.execute('ROLLBACK');
      rethrow;
    }
  } on SqliteException {
    throw const FormatException(
      'Cannot read or rebuild the detached collection.',
    );
  } finally {
    target?.close();
    clean.close();
  }
}

List<List<Object?>> _schema(Database db) => db
    .select('SELECT type, name, tbl_name, sql FROM sqlite_schema ORDER BY name')
    .map((row) => row.values.toList())
    .toList();

bool _sameSchema(List<List<Object?>> a, List<List<Object?>> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    for (var j = 0; j < a[i].length; j++) {
      if (a[i][j] != b[i][j]) return false;
    }
  }
  return true;
}

List<String> _integrity(Database db) => db
    .select('PRAGMA integrity_check')
    .map((row) => row.values.single as String)
    .toList();
