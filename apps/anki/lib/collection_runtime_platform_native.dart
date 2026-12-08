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
import 'core_backend_transport.dart';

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
  if (!Platform.isLinux) {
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
      final migrationBackup = File('$location.pre-core-v1');
      if (await collectionFile.exists() && !await migrationBackup.exists()) {
        // Preserve the existing Dart-owned collection before Core is allowed
        // to apply its pinned schema migrations in place. Copy a pending WAL
        // too, so committed data remains recoverable after an interrupted
        // previous process.
        await collectionFile.copy(migrationBackup.path);
        final writeAheadLog = File('$location-wal');
        if (await writeAheadLog.exists()) {
          await writeAheadLog.copy('${migrationBackup.path}-wal');
        }
      }
      await backend.openCollection(
        collectionPath: location,
        mediaFolderPath: mediaDirectory.path,
        mediaDbPath: path.join(profileDirectory.path, 'media.db'),
      );
    },
  );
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
