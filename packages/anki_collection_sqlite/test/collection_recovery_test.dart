// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:io';
import 'dart:typed_data';

import 'package:anki_collection_schema/anki_collection_schema.dart';
import 'package:anki_collection_sqlite/src/collection_recovery.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late Directory workspace;
  late File source;

  setUp(() async {
    workspace = await Directory.systemTemp.createTemp('anki-recovery-test-');
    workspace = Directory(await workspace.resolveSymbolicLinks());
    source = File(workspace.path + Platform.pathSeparator + 'collection.anki2');
  });

  tearDown(() => workspace.delete(recursive: true));

  void createFixture({bool unknownSchema = false}) {
    final db = sqlite3.open(source.path);
    try {
      db.execute(collectionSchema11Sql);
      db.execute('UPDATE col SET ver = 11');
      db.execute(
        "INSERT INTO notes VALUES (111, 'g', 1, 0, 17, '', 'note', 12, 11, 0, '')",
      );
      if (unknownSchema) db.execute('CREATE TABLE unknown_shape (id INTEGER)');
    } finally {
      db.close();
    }
  }

  test('rebuilds real index-cell damage without changing the source', () async {
    createFixture();
    final db = sqlite3.open(source.path, mode: OpenMode.readOnly);
    late final int pageSize;
    late final int indexPage;
    try {
      pageSize = db.select('PRAGMA page_size').single.values.single as int;
      indexPage =
          db
                  .select(
                    "SELECT rootpage FROM sqlite_schema WHERE name='ix_notes_usn'",
                  )
                  .single['rootpage']
              as int;
    } finally {
      db.close();
    }

    // A one-row index has a single index-leaf cell. Change only its key's
    // one-byte integer payload, leaving the note and the entire B-tree intact.
    final bytes = await source.readAsBytes();
    final pageStart = (indexPage - 1) * pageSize;
    expect(bytes[pageStart], 0x0a);
    final cell =
        pageStart + ByteData.sublistView(bytes).getUint16(pageStart + 8);
    expect(bytes.sublist(cell, cell + 6), [5, 3, 1, 1, 17, 111]);
    bytes[cell + 4] = 18;
    await source.writeAsBytes(bytes, flush: true);

    final damaged = sqlite3.open(source.path, mode: OpenMode.readOnly);
    try {
      expect(
        damaged.select('PRAGMA integrity_check').single.values.single,
        'row 1 missing from index ix_notes_usn',
      );
    } finally {
      damaged.close();
    }

    final recovered = await rebuildDetachedCollectionIndexes(workspace);
    expect(await source.readAsBytes(), bytes);
    final result = sqlite3.open(recovered.path, mode: OpenMode.readOnly);
    try {
      expect(
        result.select('PRAGMA integrity_check').single.values.single,
        'ok',
      );
      expect(result.select('SELECT id, flds, usn FROM notes').single.values, [
        111,
        'note',
        17,
      ]);
    } finally {
      result.close();
    }
  });

  test(
    'reopens recovered snapshot with all collection records preserved',
    () async {
      createFixture();
      final setup = sqlite3.open(source.path);
      try {
        setup.execute(
          "INSERT INTO cards VALUES (222, 111, 1, 0, 1712345678, 3, 2, 2, 41, 9, 2500, 4, 1, 0, 0, 0, 5, 'opaque-card-data')",
        );
        setup.execute(
          'INSERT INTO revlog VALUES (333, 222, 1, 3, 9, -1, 2500, 20, 1)',
        );
        setup.execute(
          'INSERT INTO graves (usn, oid, type) VALUES (2, 444, 0)',
        );
        setup.execute(
          'INSERT INTO graves (usn, oid, type) VALUES (3, 555, 1)',
        );
        setup.execute(
          'UPDATE col SET crt = 123456789, mod = 1712345678, usn = 6, '
          'dty = 1, ls = 1712345600 WHERE id = 1',
        );
      } finally {
        setup.close();
      }

      List<List<Object?>> rows(Database db, String query) =>
          db.select(query).map((row) => row.values.toList()).toList();

      Map<String, List<List<Object?>>> snapshot(Database db) => {
        'col': rows(db, 'SELECT * FROM col ORDER BY id'),
        'notes': rows(db, 'SELECT * FROM notes ORDER BY id'),
        'cards': rows(db, 'SELECT * FROM cards ORDER BY id'),
        'revlog': rows(db, 'SELECT * FROM revlog ORDER BY id'),
        'graves': rows(db, 'SELECT * FROM graves ORDER BY oid, type, usn'),
      };

      final originalBytes = await source.readAsBytes();
      late final Map<String, List<List<Object?>>> expectedRows;
      final healthyDb = sqlite3.open(source.path, mode: OpenMode.readOnly);
      try {
        expectedRows = snapshot(healthyDb);
        for (final table in ['col', 'notes', 'cards', 'revlog', 'graves']) {
          expect(
            expectedRows[table],
            isNotEmpty,
            reason: '$table must be populated',
          );
        }
        expect(
          healthyDb.select('PRAGMA quick_check').single.values.single,
          'ok',
        );
        expect(
          healthyDb.select('PRAGMA integrity_check').single.values.single,
          'ok',
        );
      } finally {
        healthyDb.close();
      }

      // A healthy supported collection is not a recovery candidate. The engine
      // must not publish a second file or modify the caller-owned snapshot.
      await expectLater(
        rebuildDetachedCollectionIndexes(workspace),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('safely recover'),
          ),
        ),
      );
      expect(await source.readAsBytes(), originalBytes);
      expect((await workspace.list().toList()).map((entry) => entry.path), [
        source.path,
      ]);

      final createdDamagedWorkspace =
          await Directory.systemTemp.createTemp('anki-recovery-damaged-');
      addTearDown(() => createdDamagedWorkspace.delete(recursive: true));
      final damagedWorkspace = Directory(
        await createdDamagedWorkspace.resolveSymbolicLinks(),
      );
      final damagedSource = await source.copy(
        '${damagedWorkspace.path}${Platform.pathSeparator}collection.anki2',
      );

      final db = sqlite3.open(damagedSource.path, mode: OpenMode.readOnly);
      late final int pageSize;
      late final int indexPage;
      try {
        pageSize = db.select('PRAGMA page_size').single.values.single as int;
        indexPage =
            db
                    .select(
                      "SELECT rootpage FROM sqlite_schema "
                      "WHERE name='ix_notes_usn'",
                    )
                    .single['rootpage']
                as int;
      } finally {
        db.close();
      }

      // Corrupt only the one-row note index, preserving all table records.
      final damagedBytes = await damagedSource.readAsBytes();
      final pageStart = (indexPage - 1) * pageSize;
      expect(damagedBytes[pageStart], 0x0a);
      final cellOffset = ByteData.sublistView(damagedBytes).getUint16(
        pageStart + 8,
      );
      final cell = pageStart + cellOffset;
      expect(damagedBytes.sublist(cell, cell + 6), [5, 3, 1, 1, 17, 111]);
      damagedBytes[cell + 4] = 18;
      await damagedSource.writeAsBytes(damagedBytes, flush: true);

      final damaged = sqlite3.open(
        damagedSource.path,
        mode: OpenMode.readOnly,
      );
      late final List<String> quickCheckOutput;
      late final List<String> integrityCheckOutput;
      try {
        quickCheckOutput = damaged
            .select('PRAGMA quick_check')
            .map((row) => row.values.single as String)
            .toList();
        integrityCheckOutput = damaged
            .select('PRAGMA integrity_check')
            .map((row) => row.values.single as String)
            .toList();
      } finally {
        damaged.close();
      }

      // quick_check skips verifying index contents against table rows. The
      // full integrity_check reports this shape-preserving index key mismatch.
      print('A20-18 PRAGMA quick_check output: $quickCheckOutput');
      print('A20-18 PRAGMA integrity_check output: $integrityCheckOutput');
      expect(quickCheckOutput, ['ok']);
      expect(
        integrityCheckOutput,
        ['row 1 missing from index ix_notes_usn'],
      );

      final recovered = await rebuildDetachedCollectionIndexes(
        damagedWorkspace,
      );
      expect(recovered.path, isNot(damagedSource.path));
      expect(await recovered.exists(), isTrue);
      expect(
        await FileSystemEntity.identical(damagedSource.path, recovered.path),
        isFalse,
      );
      expect(await source.readAsBytes(), originalBytes);
      expect(await damagedSource.readAsBytes(), damagedBytes);

      final result = sqlite3.open(recovered.path, mode: OpenMode.readOnly);
      try {
        final integrityCheck = result
            .select('PRAGMA integrity_check')
            .map((row) => row.values.single)
            .toList();
        expect(integrityCheck, ['ok']);
        expect(snapshot(result), expectedRows);
      } finally {
        result.close();
      }

      // Reopening and comparing the detached result must not alter either
      // caller-owned file: the healthy baseline or the damaged snapshot.
      expect(await source.readAsBytes(), originalBytes);
      expect(await damagedSource.readAsBytes(), damagedBytes);
    },
  );

  test('rejects unsupported schema and removes only the staged copy', () async {
    createFixture(unknownSchema: true);
    final bytes = await source.readAsBytes();
    await expectLater(
      rebuildDetachedCollectionIndexes(workspace),
      throwsFormatException,
    );
    expect(await source.readAsBytes(), bytes);
    expect((await workspace.list().toList()).single.path, source.path);
  });

  test('rejects an unsafe sidecar without opening it', () async {
    createFixture();
    final wal = File(source.path + '-wal');
    await wal.writeAsString('unexpected sidecar');
    await expectLater(
      rebuildDetachedCollectionIndexes(workspace),
      throwsFormatException,
    );
    expect(await wal.readAsString(), 'unexpected sidecar');
  });

  test('rejects an unreadable header without changing the source', () async {
    final bytes = List<int>.filled(4096, 42);
    await source.writeAsBytes(bytes);
    await expectLater(
      rebuildDetachedCollectionIndexes(workspace),
      throwsFormatException,
    );
    expect(await source.readAsBytes(), bytes);
    expect((await workspace.list().toList()).single.path, source.path);
  });

  test('honors cancellation before reading the snapshot', () async {
    createFixture();
    await expectLater(
      rebuildDetachedCollectionIndexes(workspace, isCancelled: () => true),
      throwsFormatException,
    );
    expect((await workspace.list().toList()).single.path, source.path);
  });

  test('cancels after staging and leaves the original untouched', () async {
    createFixture();
    final original = await source.readAsBytes();
    var checkpoints = 0;
    await expectLater(
      rebuildDetachedCollectionIndexes(
        workspace,
        isCancelled: () => ++checkpoints == 2,
      ),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('cancelled'),
        ),
      ),
    );
    expect(await source.readAsBytes(), original);
    expect((await workspace.list().toList()).single.path, source.path);
  });

  test('rejects same-size source changes after staging', () async {
    createFixture();
    final externalBytes = await source.readAsBytes();
    externalBytes[externalBytes.length - 1] ^= 1;
    var checkpoints = 0;
    await expectLater(
      rebuildDetachedCollectionIndexes(
        workspace,
        isCancelled: () {
          if (++checkpoints == 2) {
            source.writeAsBytesSync(externalBytes, flush: true);
          }
          return false;
        },
      ),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('changed'),
        ),
      ),
    );
    expect(await source.readAsBytes(), externalBytes);
    expect((await workspace.list().toList()).single.path, source.path);
  });

  test('rejects a sidecar that appears after staging', () async {
    createFixture();
    final original = await source.readAsBytes();
    final sidecar = File(source.path + '-journal');
    var checkpoints = 0;
    await expectLater(
      rebuildDetachedCollectionIndexes(
        workspace,
        isCancelled: () {
          if (++checkpoints == 2) sidecar.writeAsStringSync('external journal');
          return false;
        },
      ),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('sidecar'),
        ),
      ),
    );
    expect(await source.readAsBytes(), original);
    expect(await sidecar.readAsString(), 'external journal');
    expect(
      (await workspace.list().toList()).map((entry) => entry.path),
      unorderedEquals([source.path, sidecar.path]),
    );
  });
}
