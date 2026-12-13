/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart' show BackendInit;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import 'collection_runtime.dart';
import 'core_collection_flows.dart';
import 'core_backend_transport.dart';

BackupHistoryActions? createWebBackupHistoryFlows(
  CollectionRuntime runtime,
  ProfileId profileId,
  CollectionOpenCallbacks Function(CollectionSqliteStorage) callbacks,
) => null;

Future<CollectionRuntime> createPlatformCollectionRuntime() async {
  final supportDirectory = await getApplicationSupportDirectory();
  final collectionsDirectory = Directory(
    path.join(supportDirectory.path, 'collections'),
  );
  await collectionsDirectory.create(recursive: true);
  Future<String> locationForProfile(ProfileId profileId) async => path.join(
    collectionsDirectory.path,
    collectionProfileKey(profileId),
    'collection.anki2',
  );
  if (!Platform.isLinux &&
      !Platform.isAndroid &&
      !Platform.isIOS &&
      !Platform.isMacOS &&
      !Platform.isWindows) {
    return CollectionRuntime(
      locationForProfile: locationForProfile,
      createDriverForProfile: (profileId) async {
        final mediaDirectory = nativeCollectionMediaDirectoryForProfile(
          collectionsDirectory,
          profileId,
        );
        return nativeCollectionSqliteDriver(
          mediaStorage: DirectoryCollectionMediaStorage(mediaDirectory),
        );
      },
      optionsForProfile: (_) =>
          CollectionSqliteOptions(androidTempStore: Platform.isAndroid),
    );
  }
  return CollectionRuntime(
    locationForProfile: locationForProfile,
    coreOwnsCollection: true,
    createCoreBackend: (_) =>
        createCoreBackendTransport(initRequest: BackendInit().writeToBuffer()),
    openCoreCollectionForProfile: (_, backend, location) async {
      final profileDirectory = Directory(path.dirname(location));
      await profileDirectory.create(recursive: true);
      final mediaDirectory = Directory(
        path.join(profileDirectory.path, 'media'),
      );
      await mediaDirectory.create(recursive: true);
      final collectionFile = File(location);
      await backupLegacyCollectionBeforeCoreMigration(collectionFile);
      await backend.openCollection(
        collectionPath: location,
        mediaFolderPath: mediaDirectory.path,
        mediaDbPath: path.join(profileDirectory.path, 'media.db'),
      );
    },
  );
}

Future<Stream<List<int>>?> readCoreMedia(
  String collectionLocation,
  String filename,
) async {
  if (filename.isEmpty || path.basename(filename) != filename) return null;
  final mediaFile = File(
    path.join(path.dirname(collectionLocation), 'media', filename),
  );
  if (!await mediaFile.exists()) return null;
  return mediaFile.openRead();
}

Future<String> ensureCoreBackupDirectory(String collectionLocation) async {
  final backupPath = path.join(path.dirname(collectionLocation), 'backups');
  final entryType = await FileSystemEntity.type(backupPath, followLinks: false);
  if (entryType == FileSystemEntityType.link) {
    throw FileSystemException(
      'Backup directory must not be a symlink',
      backupPath,
    );
  }
  final backupDirectory = Directory(backupPath);
  await backupDirectory.create(recursive: true);
  return backupDirectory.path;
}

/// Lists regular Core backup files for this profile, newest first. Symlinks
/// and directories are ignored so a backup entry cannot escape its profile.
Future<List<({String path, int size, DateTime modified})>> listCoreBackupFiles(
  String collectionLocation,
) async {
  final directory = Directory(
    await ensureCoreBackupDirectory(collectionLocation),
  );
  final coreBackupName = RegExp(
    r'^backup-\d{4}-\d{2}-\d{2}-\d{2}\.\d{2}\.\d{2}\.colpkg$',
  );
  final files = <({String path, int size, DateTime modified})>[];
  await for (final entity in directory.list(followLinks: false)) {
    final basename = path.basename(entity.path);
    if (entity is! File || !coreBackupName.hasMatch(basename)) {
      continue;
    }
    final type = await FileSystemEntity.type(entity.path, followLinks: false);
    if (type == FileSystemEntityType.file) {
      final stat = await entity.stat();
      if (stat.size > 0) {
        files.add((
          path: entity.path,
          size: stat.size,
          modified: stat.modified,
        ));
      }
    }
  }
  files.sort((a, b) => b.modified.compareTo(a.modified));
  return files;
}

/// Retains the Dart-owned collection before Core can migrate it in place.
Future<void> backupLegacyCollectionBeforeCoreMigration(
  File collectionFile,
) async {
  if (!await collectionFile.exists()) return;
  final backup = File('${collectionFile.path}.pre-core-v1');
  final backupWal = File('${backup.path}-wal');
  final completeMarker = File('${backup.path}.complete');
  final pendingMarker = File('${backup.path}.pending');
  final sourceWal = File('${collectionFile.path}-wal');

  final backupPending = await pendingMarker.exists();
  if (!backupPending &&
      await completeMarker.exists() &&
      await backup.exists()) {
    final markerContents = await completeMarker.readAsString();
    if (markerContents == 'wal' && await backupWal.exists()) return;
    if (markerContents == 'no-wal' && !await backupWal.exists()) return;
  } else if (!backupPending &&
      await backup.exists() &&
      !await completeMarker.exists()) {
    // Adopt backups written by the previous implementation. A database-only
    // backup is incomplete while the source WAL still exists; the old code
    // had not reached Core collection open yet, so that WAL can be recopied.
    final sourceHasWal = await sourceWal.exists();
    final backupHasWal = await backupWal.exists();
    final databaseMatches = await _sameFileContents(collectionFile, backup);
    if (databaseMatches) {
      if (sourceHasWal &&
          (!backupHasWal || !await _sameFileContents(sourceWal, backupWal))) {
        await _replaceFileFromSource(sourceWal, backupWal);
      }
      await _writeCompleteMarker(
        completeMarker,
        backupHasWal || sourceHasWal ? 'wal' : 'no-wal',
      );
    } else {
      // The unmarked database may be a partial copy or an older valid snapshot.
      // Preserve it as unverified and create a new verified snapshot from the
      // active collection before Core can migrate that collection.
      await _preserveUnverifiedLegacyBackup(backup, backupWal);
    }
    if (await completeMarker.exists()) return;
  }

  final stagingDirectory = await Directory(backup.parent.path)
      .createTemp('.pre-core-v1-');
  try {
    final stagedBackup = File(
      path.join(stagingDirectory.path, path.basename(backup.path)),
    );
    final stagedWal = File('${stagedBackup.path}-wal');
    final stagedMarker = File('${stagedBackup.path}.complete');
    final hasWal = await sourceWal.exists();

    await collectionFile.copy(stagedBackup.path);
    if (hasWal) await sourceWal.copy(stagedWal.path);
    await stagedMarker.writeAsString(hasWal ? 'wal' : 'no-wal', flush: true);

    await _writeCompleteMarker(pendingMarker, 'pending');
    if (await completeMarker.exists()) await completeMarker.delete();
    if (await backup.exists()) await backup.delete();
    await stagedBackup.rename(backup.path);
    if (hasWal) {
      if (await backupWal.exists()) await backupWal.delete();
      await stagedWal.rename(backupWal.path);
    } else if (await backupWal.exists()) {
      await backupWal.delete();
    }
    await stagedMarker.rename(completeMarker.path);
    if (await pendingMarker.exists()) await pendingMarker.delete();
  } finally {
    await stagingDirectory.delete(recursive: true);
  }
}

Future<void> _writeCompleteMarker(File marker, String contents) async {
  final stagingDirectory = await Directory(marker.parent.path)
      .createTemp('.pre-core-marker-');
  try {
    final stagedMarker = File(
      path.join(stagingDirectory.path, path.basename(marker.path)),
    );
    await stagedMarker.writeAsString(contents, flush: true);
    if (await marker.exists()) await marker.delete();
    await stagedMarker.rename(marker.path);
  } finally {
    await stagingDirectory.delete(recursive: true);
  }
}

Future<void> _replaceFileFromSource(File source, File destination) async {
  final stagingDirectory = await Directory(destination.parent.path)
      .createTemp('.pre-core-file-');
  try {
    final stagedFile = File(
      path.join(stagingDirectory.path, path.basename(destination.path)),
    );
    await source.copy(stagedFile.path);
    if (await destination.exists()) await destination.delete();
    await stagedFile.rename(destination.path);
  } finally {
    await stagingDirectory.delete(recursive: true);
  }
}

Future<void> _preserveUnverifiedLegacyBackup(
  File backup,
  File backupWal,
) async {
  final unverifiedDirectory = await Directory(backup.parent.path)
      .createTemp('.pre-core-v1-unverified-');
  try {
    await backup.copy(
      path.join(unverifiedDirectory.path, path.basename(backup.path)),
    );
    if (await backupWal.exists()) {
      await backupWal.copy(
        path.join(unverifiedDirectory.path, path.basename(backupWal.path)),
      );
    }
    await File(path.join(unverifiedDirectory.path, 'STATUS'))
        .writeAsString('unverified legacy backup', flush: true);
  } catch (_) {
    await unverifiedDirectory.delete(recursive: true);
    rethrow;
  }

  if (await backupWal.exists()) await backupWal.delete();
  await backup.delete();
}

Future<bool> _sameFileContents(File first, File second) async {
  if (await first.length() != await second.length()) return false;
  final firstFile = await first.open();
  final secondFile = await second.open();
  try {
    while (true) {
      final firstChunk = await firstFile.read(64 * 1024);
      final secondChunk = await secondFile.read(64 * 1024);
      if (firstChunk.length != secondChunk.length) return false;
      if (firstChunk.isEmpty) return true;
      for (var index = 0; index < firstChunk.length; index++) {
        if (firstChunk[index] != secondChunk[index]) return false;
      }
    }
  } finally {
    await firstFile.close();
    await secondFile.close();
  }
}

/// Returns the retained native media directory belonging to [profileId].
Directory nativeCollectionMediaDirectoryForProfile(
  Directory collectionsDirectory,
  ProfileId profileId,
) => Directory(
  path.join(
    collectionsDirectory.path,
    collectionProfileKey(profileId),
    'media',
  ),
);
