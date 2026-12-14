// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:io';
import 'dart:typed_data';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  test(
    'rejects a generated col.ver column before reading the schema version',
    () async {
      await _expectRejectedSource('''
      CREATE TABLE col (
        id INTEGER,
        ver INTEGER GENERATED ALWAYS AS (18) VIRTUAL
      );
      INSERT INTO col (id) VALUES (1);
    ''', 'The APKG collection table col is invalid.');
    },
  );

  test('rejects unknown note type kind enum wire values', () async {
    await _expectRejectedSource('''
      CREATE TABLE col (ver INTEGER);
      INSERT INTO col VALUES (18);
      INSERT INTO notetypes VALUES (1, 'Basic', X'0802');
    ''', 'The APKG contains an unsupported note type kind.');
  });

  test('rejects malformed note type protobuf with a static message', () async {
    await _expectRejectedSource('''
      CREATE TABLE col (ver INTEGER);
      INSERT INTO col VALUES (18);
      INSERT INTO notetypes VALUES (1, 'Basic', X'0A80');
    ''', 'An APKG note type configuration is invalid.');
  });

  test('rejects malformed template protobuf with a static message', () async {
    await _expectRejectedSource('''
      CREATE TABLE col (ver INTEGER);
      INSERT INTO col VALUES (18);
      INSERT INTO notetypes VALUES (1, 'Basic', X'');
      INSERT INTO templates VALUES (1, 0, X'0A80');
    ''', 'An APKG template configuration is invalid.');
  });

  test('rejects non-integer IDs without formatting their values', () async {
    await _expectRejectedSource('''
      CREATE TABLE col (ver INTEGER);
      INSERT INTO col VALUES (18);
      INSERT INTO notetypes VALUES (zeroblob(1000000), 'Basic', X'');
    ''', 'The APKG collection has invalid column values.');
  });

  test(
    'rejects over-limit note type counts before selecting config blobs',
    () async {
      await _expectRejectedSource('''
      CREATE TABLE col (ver INTEGER);
      INSERT INTO col VALUES (18);
      WITH RECURSIVE numbers(value) AS (
        SELECT 1 UNION ALL SELECT value + 1 FROM numbers WHERE value < 101
      )
      INSERT INTO notetypes SELECT value, 'Basic', X'' FROM numbers;
      INSERT INTO notetypes VALUES (0, 'Basic', zeroblob(1048577));
    ''', 'APKG note type count exceeds 100.');
    },
  );
}

Future<void> _expectRejectedSource(
  String sourceSetup,
  String expectedMessage,
) async {
  final directory = await Directory.systemTemp.createTemp('anki-apkg-schema-');
  final sourcePath = '${directory.path}/source.sqlite';
  final source = sqlite3.open(sourcePath);
  source.execute('''
    CREATE TABLE notetypes (id INTEGER, name TEXT, config BLOB);
    CREATE TABLE fields (ntid INTEGER, ord INTEGER, name TEXT);
    CREATE TABLE templates (ntid INTEGER, ord INTEGER, config BLOB);
    CREATE TABLE notes (id INTEGER, mid INTEGER, guid TEXT, tags TEXT, flds TEXT);
    CREATE TABLE cards (nid INTEGER, ord INTEGER);
    $sourceSetup
    CREATE TABLE IF NOT EXISTS col (ver INTEGER);
  ''');
  source.close();
  final package = ApkgPackageBuilder.build(
    collectionDatabase: await File(sourcePath).readAsBytes(),
    compatibilityDatabase: Uint8List.fromList([0]),
    legacy: true,
  );

  final storage = await CollectionSqliteStorage.open(
    driver: CollectionSqliteDriver(
      openDatabase: (_) => sqlite3.openInMemory(),
      readOnlySnapshot: <T>(bytes, read) async {
        final database = sqlite3.open(sourcePath, mode: OpenMode.readOnly);
        try {
          return await read(database);
        } finally {
          database.close();
        }
      },
    ),
    location: ':memory:',
  );
  try {
    await expectLater(
      storage.importApkg(package, deckId: Int64.ZERO),
      throwsA(
        isA<CollectionApkgImportRejectedException>().having(
          (error) => error.message,
          'message',
          expectedMessage,
        ),
      ),
    );
  } finally {
    await storage.close();
    await directory.delete(recursive: true);
  }
}
