/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_collection_sqlite/anki_collection_sqlite_web.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_web_media.dart';

import 'collection_runtime.dart';

const _webSqliteAsset = 'sqlite3.wasm';
const _webIndexedDbName = 'anki.collection.sqlite.v1';

Future<CollectionRuntime> createPlatformCollectionRuntime() async =>
    CollectionRuntime(
      locationForProfile: (profileId) async =>
          'profiles/${collectionProfileKey(profileId)}/collection.anki2',
      createDriverForProfile: (profileId) async {
        final mediaStorage = await IndexedDbCollectionMediaStorage.open(
          collectionMediaDatabaseName(profileId),
        );
        try {
          return await experimentalWebCollectionSqliteDriver(
            sqliteWasmUrl: _webSqliteAsset,
            indexedDbName: _webIndexedDbName,
            mediaStorage: mediaStorage,
          );
        } catch (_) {
          await mediaStorage.close();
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

Future<String> ensureCoreBackupDirectory(String collectionLocation) =>
    Future.error(UnsupportedError('Anki Core backups are unavailable on Web.'));

// REQUIRES_NATIVE: Browser backup history needs the future server snapshot API.
Future<List<({String path, int size, DateTime modified})>> listCoreBackupFiles(
  String collectionLocation,
) => Future.error(
  UnsupportedError('Anki Core backup history is unavailable on Web.'),
);
