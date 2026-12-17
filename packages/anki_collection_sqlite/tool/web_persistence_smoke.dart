// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:anki_backend_protocol/anki/import_export.pb.dart'
    as import_export;
import 'package:anki_backend_protocol/anki/import_export.pbenum.dart'
    as import_export_enum;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    as scheduler_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_web.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_web_media.dart';
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/wasm.dart';
import 'package:typed_data/typed_buffers.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  var phase = 'startup';
  try {
    const exactCsvImportId = '9007199254740995';
    final parsedCsvImportId = parsePositiveLocalCsvId(exactCsvImportId);
    if (parsedCsvImportId?.toString() != exactCsvImportId ||
        parsePositiveLocalCsvId('18446744073709551617') != null) {
      throw StateError('CSV import ID lost int64 precision in Web');
    }

    const generatedNoteId = 5000000000;
    final store = 'anki-sqlite-smoke-${DateTime.now().microsecondsSinceEpoch}';
    var mediaStorage = await IndexedDbCollectionMediaStorage.openForCollection(
      store,
    );
    var driver = await experimentalWebCollectionSqliteDriver(
      sqliteWasmUrl: 'sqlite3.wasm',
      indexedDbName: store,
      mediaStorage: mediaStorage,
    );
    phase = 'opened driver';
    final first = await CollectionSqliteStorage.open(
      driver: driver,
      location: 'collection.sqlite',
      nowMillis: () => generatedNoteId,
    );
    phase = 'opened first collection';
    await first.executeBatch(
      'create table smoke (id integer primary key, value text);'
      "insert into smoke values (1, 'persisted');",
    );
    await first.executeBatch('''
      CREATE TABLE notes (
        id INTEGER PRIMARY KEY, guid TEXT NOT NULL, mid INTEGER NOT NULL,
        mod INTEGER NOT NULL, usn INTEGER NOT NULL, tags TEXT NOT NULL,
        flds TEXT NOT NULL, sfld INTEGER NOT NULL, csum INTEGER NOT NULL,
        flags INTEGER NOT NULL, data TEXT NOT NULL
      );
    ''');
    await first.executeBatch('''
      INSERT INTO notes VALUES (
        $generatedNoteId, 'timestamp', 9, 1, 0, '', '', '', 0, 0, ''
      );
      CREATE TABLE cards (id INTEGER PRIMARY KEY, nid INTEGER, did INTEGER, ord INTEGER, mod INTEGER, usn INTEGER, type INTEGER, queue INTEGER, due INTEGER, ivl INTEGER, factor INTEGER, reps INTEGER, lapses INTEGER, left INTEGER, odue INTEGER, odid INTEGER, flags INTEGER, data TEXT);
      INSERT INTO cards (id, nid) VALUES (1, $generatedNoteId);
      INSERT INTO cards (id, nid) VALUES (2, -1);
    ''');
    await first.executeBatch('''
      CREATE TABLE col (id, crt, mod, scm, ver, dty, usn, ls, conf, models, decks, dconf, tags);
      INSERT INTO col VALUES (1, 1, 1, 1, 18, 0, 0, 0, '', '', '', '', '');
      CREATE TABLE revlog (id, cid, usn, ease, ivl, lastIvl, factor, time, type);
    ''');
    await first.addOrUpdateNote(_note(Int64.parseInt('9007199254740993')));
    final generated = _note(Int64.ZERO, field: 'before');
    await first.addNote(generated);
    if (generated.id.toString() != '9007199254740994') {
      throw StateError('inexact generated note ID: ${generated.id}');
    }
    await first.updateNote(_note(generated.id, field: 'persisted note'));
    await first.removeNote(Int64.parseInt('9007199254740993'));

    final snapshot = await first.createSnapshot();
    final repeatedSnapshot = await first.createSnapshot();
    if (repeatedSnapshot.length != snapshot.length) {
      throw StateError('Repeated Web snapshot changed database size');
    }
    phase = 'made snapshot';
    final restoreSnapshot = await first.createSnapshot();
    final restoredName = '$store-restored';
    const restoredLocation = 'profiles/restore/collection.anki2';
    await ensureFreshWebCollectionGeneration(
      databaseName: restoredName,
      collectionLocation: restoredLocation,
    );
    await installWebCollectionSnapshot(
      sqliteWasmUrl: 'sqlite3.wasm',
      indexedDbName: restoredName,
      collectionLocation: restoredLocation,
      snapshot: restoreSnapshot,
    );
    var existingGenerationRejected = false;
    try {
      await ensureFreshWebCollectionGeneration(
        databaseName: restoredName,
        collectionLocation: restoredLocation,
      );
    } on Object {
      existingGenerationRejected = true;
    }
    if (!existingGenerationRejected) {
      throw StateError('An existing collection generation was reused');
    }
    final restoredDriver = await experimentalWebCollectionSqliteDriver(
      sqliteWasmUrl: 'sqlite3.wasm',
      indexedDbName: restoredName,
    );
    final restored = await CollectionSqliteStorage.open(
      driver: restoredDriver,
      location: restoredLocation,
      nowMillis: () => generatedNoteId,
    );
    if (await restored.queryString('SELECT value FROM smoke') != 'persisted') {
      throw StateError('Restored generation did not preserve snapshot data');
    }
    await restored.close();
    var invalidSnapshotRejected = false;
    try {
      await installWebCollectionSnapshot(
        sqliteWasmUrl: 'sqlite3.wasm',
        indexedDbName: '$store-invalid',
        collectionLocation: 'profiles/restore/collection.anki2',
        snapshot: Uint8List.fromList([1, 2, 3]),
      );
    } on Object {
      invalidSnapshotRejected = true;
    }
    if (!invalidSnapshotRejected) {
      throw StateError('Invalid snapshot was accepted for restore');
    }
    phase = 'restored validated snapshot generation';
    final snapshotReader = await WasmSqlite3.loadFromUrlString('sqlite3.wasm');
    final snapshotVfs = InMemoryFileSystem(name: 'snapshot-read-smoke');
    snapshotReader.registerVirtualFileSystem(snapshotVfs);
    final snapshotPath = snapshotVfs.xFullPathName('snapshot.sqlite');
    snapshotVfs.fileData[snapshotPath] = Uint8Buffer()..addAll(snapshot);
    final snapshotDatabase = snapshotReader.open(
      'snapshot.sqlite',
      vfs: snapshotVfs.name,
    );
    final snapshotValue = snapshotDatabase
        .select('SELECT value FROM smoke')
        .single['value'];
    snapshotDatabase.close();
    snapshotVfs.fileData.clear();
    snapshotReader.unregisterVirtualFileSystem(snapshotVfs);

    await first.executeBatch("UPDATE smoke SET value = 'changed'");
    final changedValue = await first.queryString('SELECT value FROM smoke');
    phase = 'changed value';

    final mediaBytes = Uint8List.fromList(
      List<int>.generate(150000, (index) => index % 251),
    );
    await mediaStorage.write('音声.bin', mediaBytes);
    final mediaStream = await first.readMedia('音声.bin');
    if (mediaStream == null) throw StateError('Web media missing after write');
    final streamedMedia = <int>[];
    await for (final chunk in mediaStream) {
      if (chunk.length > 64 * 1024) {
        throw StateError('Web media stream exceeded the chunk bound');
      }
      streamedMedia.addAll(chunk);
    }
    if (!_sameBytes(mediaBytes, streamedMedia)) {
      throw StateError('Web media bytes did not round trip');
    }
    phase = 'media roundtrip';
    final mediaNames = (await first.listMedia()).toList();
    if (!mediaNames.contains('音声.bin')) {
      throw StateError('Web media listing omitted stored item');
    }
    final ownershipToken = await mediaStorage.addFilesIfAbsent({
      'concurrent.bin': [1, 2, 3],
    });
    if (ownershipToken == null) {
      throw StateError('APKG media staging did not return its ownership token');
    }
    await mediaStorage.write('concurrent.bin', Uint8List.fromList([4, 5, 6]));
    await mediaStorage.removeFilesIfOwned(['concurrent.bin'], ownershipToken);
    final replacement = await mediaStorage.read('concurrent.bin');
    if (replacement == null) {
      throw StateError(
        'APKG rollback removed a concurrently replaced media file',
      );
    }
    final replacementBytes = <int>[];
    await for (final chunk in replacement) {
      replacementBytes.addAll(chunk);
    }
    if (!_sameBytes([4, 5, 6], replacementBytes)) {
      throw StateError(
        'APKG rollback removed a concurrently replaced media file',
      );
    }
    final committedToken = await mediaStorage.addFilesIfAbsent({
      'committed.bin': [7, 8, 9],
    });
    if (committedToken == null) {
      throw StateError('APKG media staging did not return its ownership token');
    }
    await mediaStorage.commitFilesIfOwned(['committed.bin'], committedToken);
    await mediaStorage.removeFilesIfOwned(['committed.bin'], committedToken);
    if (await mediaStorage.read('committed.bin') == null) {
      throw StateError('Committed APKG media was still rollback-owned');
    }
    if (await first.readMedia('missing.bin') != null) {
      throw StateError('Web missing media did not return null');
    }

    await mediaStorage.write('photo.png', Uint8List.fromList([1, 2, 3]));
    final exportCollection = await CollectionSqliteStorage.open(
      driver: driver,
      location: 'apkg-export.sqlite',
      nowMillis: () => generatedNoteId,
    );
    phase = 'opened export collection';
    var randomId = BigInt.one;
    final migrations = CollectionSqliteMigrationCallbacks(
      storage: exportCollection,
      randomU64: () {
        final value = randomId;
        randomId += BigInt.one;
        return value;
      },
      clock: () => DateTime.fromMillisecondsSinceEpoch(generatedNoteId),
    );
    await openOrCreateCollection(
      exportCollection,
      CollectionSqliteInitializationCallbacks(
        storage: exportCollection,
        text: _WebCollectionText(),
        migrations: migrations,
        localMinutesWest: (_) => 0,
        randomU64: () {
          final value = randomId;
          randomId += BigInt.one;
          return value;
        },
        clock: () => DateTime.fromMillisecondsSinceEpoch(generatedNoteId),
      ),
      serverMode: false,
    );
    phase = 'initialized export collection';
    final basicId = await exportCollection.queryInt(
      "SELECT id FROM notetypes WHERE name = 'Basic'",
    );
    final basic = (await exportCollection.getNotetypesByIds([
      NotetypeId(Int64(basicId)),
    ])).single;
    final csvDocument = parseLocalCsvDocument(
      utf8.encode(
        '#separator:tab\n#html:false\n#guid column:1\n#tags column:4\n'
        'web-csv-import-1\tweb-csv-import-marker\timported answer\tweb-csv\n',
      ),
      import_export_enum.CsvMetadata_Delimiter.COMMA,
    );
    final csvMetadata = buildLocalCsvMetadata(
      csvDocument,
      delimiter: csvDocument.delimiter,
      notetypeId: basic.id.value,
      deckId: Int64.ONE,
      fieldCount: basic.fields.length,
    );
    final importedNotes = localCsvNotesFromDocument(csvDocument, csvMetadata);
    final noteCountBeforeMalformedCsv = await exportCollection.queryInt(
      'SELECT COUNT(*) FROM notes',
    );
    try {
      parseLocalCsvDocument(
        utf8.encode('front,back\n"unfinished'),
        import_export_enum.CsvMetadata_Delimiter.COMMA,
      );
      throw StateError('Malformed Web CSV parsed unexpectedly');
    } on FormatException {
      // Strict parse validation completes before the SQLite transaction.
    }
    if (await exportCollection.queryInt('SELECT COUNT(*) FROM notes') !=
        noteCountBeforeMalformedCsv) {
      throw StateError('Malformed Web CSV changed the collection');
    }
    final importResult = await exportCollection.importNotesAtomically(
      importedNotes,
      deckId: Int64.ONE,
      mappedFieldIndexes: {
        for (
          var index = 0;
          index < csvMetadata.globalNotetype.fieldColumns.length;
          index++
        )
          if (csvMetadata.globalNotetype.fieldColumns[index] > 0) index,
      },
      updateTags: csvMetadata.tagsColumn > 0,
      guidValuesToMatch: localCsvGuidValuesToMatch(csvDocument, csvMetadata),
      dupeResolution: import_export_enum.CsvMetadata_DupeResolution.PRESERVE,
      matchScope: import_export_enum.CsvMetadata_MatchScope.NOTETYPE,
    );
    if (importResult.added != 1 ||
        await exportCollection.queryInt(
              'SELECT COUNT(*) FROM cards WHERE nid = ${importedNotes.single.id}',
            ) <
            1) {
      throw StateError('Web SQLite CSV batch import did not generate cards');
    }
    try {
      await exportCollection.importNotesAtomically([
        Note(
          guid: 'web-csv-import-rollback',
          notetypeId: basic.id.value,
          fields: ['should roll back', ''],
        ),
        Note(
          guid: 'web-csv-import-invalid',
          notetypeId: Int64(999999),
          fields: ['invalid note type', ''],
        ),
      ], deckId: Int64.ONE);
      throw StateError('Malformed Web CSV batch unexpectedly committed');
    } on StateError catch (error) {
      if (error.message == 'Malformed Web CSV batch unexpectedly committed')
        rethrow;
    }
    if (await exportCollection.queryInt(
          "SELECT COUNT(*) FROM notes WHERE guid = 'web-csv-import-rollback'",
        ) !=
        0) {
      throw StateError('Malformed Web CSV batch did not roll back');
    }
    final exportNote = Note(
      id: Int64.ZERO,
      guid: 'web-apkg',
      notetypeId: basic.id.value,
      mtimeSecs: Int64(1),
      fields: ['<img src="photo.png">', 'answer'],
    );
    exportNote.prepareForUpdate(basic, normalizeText: false);
    await exportCollection.addNoteToDeck(exportNote, Int64.ONE);
    final searchNote = Note(
      id: Int64.ZERO,
      guid: 'web-search',
      notetypeId: basic.id.value,
      mtimeSecs: Int64(2),
      fields: ['web-search-marker', 'answer'],
      tags: ['web-search'],
    );
    searchNote.prepareForUpdate(basic, normalizeText: false);
    await exportCollection.addNoteToDeck(searchNote, Int64.ONE);
    final legacyApkgBytes = await exportCollection.exportApkg(
      options: const ApkgExportOptions(legacy: true, withMedia: true),
    );
    final importMedia = await IndexedDbCollectionMediaStorage.openForCollection(
      '$store-apkg-import',
    );
    final importDriver = await experimentalWebCollectionSqliteDriver(
      sqliteWasmUrl: 'sqlite3.wasm',
      indexedDbName: '$store-apkg-import',
      mediaStorage: importMedia,
    );
    final importCollection = await CollectionSqliteStorage.open(
      driver: importDriver,
      location: 'collection.sqlite',
      nowMillis: () => generatedNoteId,
    );
    var importRandomId = BigInt.from(100);
    BigInt nextImportId() {
      final next = importRandomId;
      importRandomId += BigInt.one;
      return next;
    }

    await openOrCreateCollection(
      importCollection,
      CollectionSqliteInitializationCallbacks(
        storage: importCollection,
        text: _WebCollectionText(),
        migrations: CollectionSqliteMigrationCallbacks(
          storage: importCollection,
          randomU64: nextImportId,
          clock: () => DateTime.fromMillisecondsSinceEpoch(generatedNoteId),
        ),
        localMinutesWest: (_) => 0,
        randomU64: nextImportId,
        clock: () => DateTime.fromMillisecondsSinceEpoch(generatedNoteId),
      ),
      serverMode: false,
    );
    phase = 'initialized APKG destination';
    await importCollection.executeBatch('''
      CREATE TRIGGER apkg_import_failure
      BEFORE INSERT ON cards
      BEGIN
        SELECT RAISE(ABORT, 'intentional APKG rollback test');
      END;
    ''');
    var importRolledBack = false;
    try {
      await importCollection.importApkg(legacyApkgBytes, deckId: Int64.ONE);
    } on Object {
      // Media staged before the note batch is removed on collection failure.
      importRolledBack = true;
    }
    await importCollection.executeBatch('DROP TRIGGER apkg_import_failure');
    if (!importRolledBack)
      throw StateError('APKG failure trigger did not fire');
    if (await importCollection.readMedia('photo.png') != null ||
        await importCollection.queryInt('SELECT COUNT(*) FROM notes') != 0) {
      throw StateError('Failed APKG import did not roll back staged data');
    }
    // Exercise a successful legacy merge independently of modern routing.
    final legacyWithoutMedia = await exportCollection.exportApkg(
      options: const ApkgExportOptions(legacy: true, withMedia: false),
    );
    final beforeModern = await importCollection.importApkg(
      legacyWithoutMedia,
      deckId: Int64.ONE,
    );
    if (beforeModern.added == 0) throw StateError('Legacy APKG import failed');
    await importCollection.executeBatch(
      'DELETE FROM cards; DELETE FROM notes;',
    );
    phase = 'scheduled APKG and review ID mapping';
    await exportCollection.executeBatch("""
      UPDATE cards SET type=2,queue=2,ivl=7,reps=1,due=8
      WHERE nid IN (SELECT id FROM notes WHERE guid='web-apkg');
      INSERT INTO revlog SELECT 12345,id,-1,3,7,3,2500,2000,1 FROM cards WHERE nid IN (SELECT id FROM notes WHERE guid='web-apkg');
    """);
    final scheduled = await exportCollection.exportApkg(
      options: const ApkgExportOptions(withScheduling: true, withMedia: false),
    );
    for (var pass = 0; pass < 2; pass++) {
      await importCollection.importApkg(
        scheduled,
        deckId: Int64.ONE,
        confirmScheduling: (cards, logs, duplicates) async =>
            logs == 1 && duplicates == pass,
      );
      if (await importCollection.queryInt(
            'SELECT COUNT(*) FROM revlog JOIN cards ON cid=cards.id WHERE cards.ivl=7',
          ) !=
          1)
        throw StateError('Web review mapping failed');
    }
    await importCollection.executeBatch(
      'DELETE FROM revlog; DELETE FROM cards; DELETE FROM notes;',
    );
    await exportCollection.executeBatch(
      "DELETE FROM revlog WHERE id=12345; UPDATE cards SET type=0,queue=0,ivl=0,reps=0,due=1 WHERE nid IN (SELECT id FROM notes WHERE guid='web-apkg');",
    );
    const secondDeck =
        "INSERT INTO decks (id,name,mtime_secs,usn,common,kind) SELECT 1234,'Second',mtime_secs,usn,common,kind FROM decks WHERE id=1";
    await exportCollection.executeBatch(secondDeck);
    await importCollection.executeBatch(secondDeck);
    await exportCollection.executeBatch(
      "UPDATE cards SET did=1234 WHERE nid IN (SELECT id FROM notes WHERE guid='web-search')",
    );
    await exportCollection.executeBatch(
      "UPDATE decks SET name='Renamed source' WHERE id=1",
    );
    final renamed = await exportCollection.exportApkg(
      options: const ApkgExportOptions(withMedia: false, withScheduling: true),
    );
    try {
      await importCollection.importApkg(renamed, deckId: Int64.ONE);
      throw StateError('Unmatched explicit deck was silently remapped');
    } on CollectionApkgImportRejectedException catch (e) {
      if (!e.message.contains('matching normal decks')) rethrow;
    }
    await exportCollection.executeBatch(
      "UPDATE decks SET name='Default' WHERE id=1",
    );
    final modern = await exportCollection.exportApkg(
      options: const ApkgExportOptions(legacy: false, withMedia: true),
    );
    final imported = await importCollection.importApkg(
      modern,
      deckId: Int64.ONE,
    );
    if (await importCollection.queryInt(
          "SELECT COUNT(*) FROM cards JOIN notes ON notes.id=cards.nid WHERE notes.guid='web-search' AND cards.did=1234",
        ) <
        1)
      throw StateError('Multi-deck routing lost');
    await exportCollection.executeBatch(
      'UPDATE cards SET did=1 WHERE did=1234; DELETE FROM decks WHERE id=1234;',
    );
    if (imported.added < 1 ||
        await importCollection.queryInt(
              "SELECT COUNT(*) FROM notes WHERE guid = 'web-apkg'",
            ) !=
            1) {
      throw StateError('Web APKG import did not add its Basic note');
    }
    final importedMediaStream = await importCollection.readMedia('photo.png');
    if (importedMediaStream == null) {
      throw StateError('Web APKG import omitted referenced media');
    }
    final importedMedia = <int>[];
    await for (final chunk in importedMediaStream) {
      importedMedia.addAll(chunk);
    }
    if (!_sameBytes(importedMedia, [1, 2, 3])) {
      throw StateError('Web APKG media bytes did not round trip');
    }
    final noteCountBeforeConflict = await importCollection.queryInt(
      'SELECT COUNT(*) FROM notes',
    );
    try {
      await importCollection.importApkg(legacyApkgBytes, deckId: Int64.ONE);
      throw StateError('APKG media conflict unexpectedly overwrote files');
    } on CollectionApkgImportRejectedException catch (error) {
      if (!error.message.contains('conflicts with files already')) {
        rethrow;
      }
    }
    if (await importCollection.queryInt('SELECT COUNT(*) FROM notes') !=
        noteCountBeforeConflict) {
      throw StateError('APKG media conflict wrote notes before validation');
    }
    // Optional cross-runtime fixture generated by core_package_fixture.py.
    const fixture = String.fromEnvironment('CORE_APKG_BASE64');
    if (fixture.isNotEmpty) {
      phase = 'Core APKG interoperability';
      final result = await importCollection.importApkg(
        base64Decode(fixture),
        deckId: Int64.ONE,
      );
      final audio = await importCollection.readMedia('core.mp3');
      if (result.added != 2 ||
          audio == null ||
          utf8.decode(await audio.expand((chunk) => chunk).toList()) !=
              'test media')
        throw StateError('Core import lost notes or audio');
      web.document.body!.setAttribute('data-apkg', base64Encode(modern));
    }
    await importCollection.close();
    await importMedia.close();
    phase = 'APKG import roundtrip';
    if ((await exportCollection.statisticsCards('tag:web-search')).length !=
            1 ||
        (await exportCollection.statisticsCards('is:review')).isNotEmpty)
      throw StateError('Statistics search ignored filter');
    if (!await exportCollection.hasCardsMatchingSearch('is:new') ||
        await exportCollection.hasCardsMatchingSearch('is:review')) {
      throw StateError('Web collection search did not match the card state');
    }
    final cardId = CardId(
      await exportCollection.queryInt(
        'SELECT id FROM cards WHERE nid = ${searchNote.id}',
      ),
    );
    final reviewedCard = await exportCollection.answerCard(
      cardId: cardId,
      rating: scheduler_proto.CardAnswer_Rating.GOOD,
      millisecondsTaken: 300,
      baseContext: const ReviewSchedulingContext(),
      loadBalancerEnabled: false,
      answerTiming: exportCollection.answerTimingForNow(),
    );
    if (reviewedCard.reps != 1 ||
        await exportCollection.queryInt(
              'SELECT COUNT(*) FROM revlog WHERE cid = ${cardId.toInt()}',
            ) !=
            1) {
      throw StateError('Web review did not save the answer and review log');
    }
    phase = 'added export note';
    final textExport = await exportCollection.exportText(
      cards: false,
      options: const CollectionTextExportOptions(
        includeHtml: false,
        includeTags: true,
        includeDeckName: true,
      ),
    );
    if (textExport.count != 3 ||
        !textExport.text.contains('#separator:tab') ||
        !textExport.text.contains('#tags column:')) {
      throw StateError('Web text export did not include expected note data');
    }
    final markerRow = textExport.text
        .split('\n')
        .singleWhere((line) => line.contains('web-search-marker'))
        .split('\t');
    if (markerRow.length != 4 ||
        markerRow[0].isEmpty ||
        markerRow[1] != 'web-search-marker' ||
        markerRow[2] != 'answer' ||
        markerRow[3] != 'web-search') {
      throw StateError('Web text export row was not tab-separated as expected');
    }
    phase = 'exported text';
    final apkgBytes = await exportCollection.exportApkg();
    phase = 'exported APKG';
    final apkg = ZipDecoder().decodeBytes(apkgBytes);
    final meta = import_export.PackageMetadata.fromBuffer(
      apkg.findFile('meta')!.content as List<int>,
    );
    if (meta.version !=
        import_export_enum.PackageMetadata_Version.VERSION_LATEST) {
      throw StateError('Web APKG metadata did not identify current format');
    }
    final media = import_export.MediaEntries.fromBuffer(
      _decodeRawZstandardFrame(
        Uint8List.fromList(apkg.findFile('media')!.content as List<int>),
      ),
    );
    if (media.entries.length != 1 || media.entries.single.name != 'photo.png') {
      throw StateError('Web APKG media manifest was incomplete');
    }
    if (!_sameBytes(
      _decodeRawZstandardFrame(
        Uint8List.fromList(apkg.findFile('0')!.content as List<int>),
      ),
      [1, 2, 3],
    )) {
      throw StateError('Web APKG media bytes were corrupted');
    }
    final currentVersion = await _readExportVersion(
      Uint8List.fromList(
        _decodeRawZstandardFrame(
          Uint8List.fromList(
            apkg.findFile('collection.anki21b')!.content as List<int>,
          ),
        ),
      ),
      'web-apkg-current',
    );
    final compatibilityVersion = await _readExportVersion(
      Uint8List.fromList(
        apkg.findFile('collection.anki2')!.content as List<int>,
      ),
      'web-apkg-compat',
    );
    if (currentVersion != 18 || compatibilityVersion != 11) {
      throw StateError(
        'Web APKG SQLite versions were $currentVersion/$compatibilityVersion',
      );
    }
    final staleVersion = await mediaStorage.mediaVersion();
    await mediaStorage.write('音声.bin', mediaBytes);
    var staleRejected = false;
    try {
      await mediaStorage.moveToTrash(['音声.bin'], version: staleVersion);
    } on StateError {
      staleRejected = true;
    }
    if (!staleRejected) throw StateError('Stale media selection accepted');
    await mediaStorage.moveToTrash([
      '音声.bin',
    ], version: await mediaStorage.mediaVersion());
    if (!await mediaStorage.hasTrash() ||
        (await mediaStorage.list()).contains('音声.bin')) {
      throw StateError('Media was not quarantined');
    }
    await exportCollection.close();
    phase = 'closed export collection';
    final reopenedExportCollection = await CollectionSqliteStorage.open(
      driver: driver,
      location: 'apkg-export.sqlite',
      nowMillis: () => generatedNoteId,
    );
    if (await reopenedExportCollection.queryInt(
              'SELECT reps FROM cards WHERE id = ${cardId.toInt()}',
            ) !=
            1 ||
        await reopenedExportCollection.queryInt(
              'SELECT COUNT(*) FROM revlog WHERE cid = ${cardId.toInt()}',
            ) !=
            1) {
      throw StateError('Web review and revlog did not persist after reopen');
    }
    if (await reopenedExportCollection.queryInt(
              "SELECT COUNT(*) FROM notes WHERE guid = 'web-csv-import-1'",
            ) !=
            1 ||
        await reopenedExportCollection.queryInt(
              "SELECT COUNT(*) FROM notes WHERE guid = 'web-csv-import-rollback'",
            ) !=
            0) {
      throw StateError(
        'Web CSV import or rollback did not persist after reopen',
      );
    }
    await reopenedExportCollection.close();
    try {
      await first.readMedia('../unsafe');
      throw StateError('Web media path traversal was accepted');
    } on ArgumentError {
      // The shared collection boundary rejects the unsafe name.
    }
    await first.close();
    await mediaStorage.close();
    driver = await experimentalWebCollectionSqliteDriver(
      sqliteWasmUrl: 'sqlite3.wasm',
      indexedDbName: store,
    );

    final secondProfile = await CollectionSqliteStorage.open(
      driver: driver,
      location: 'profiles/second/collection.anki2',
      nowMillis: () => generatedNoteId,
    );
    await secondProfile.executeBatch(
      'CREATE TABLE profile_marker (value TEXT);'
      "INSERT INTO profile_marker VALUES ('second profile');",
    );
    final firstProfileMarker = await CollectionSqliteStorage.open(
      driver: driver,
      location: 'profiles/first/collection.anki2',
      nowMillis: () => generatedNoteId,
    );
    await firstProfileMarker.executeBatch(
      'CREATE TABLE profile_marker (value TEXT);'
      "INSERT INTO profile_marker VALUES ('first profile');",
    );
    if (await secondProfile.queryString('SELECT value FROM profile_marker') !=
            'second profile' ||
        await firstProfileMarker.queryString(
              'SELECT value FROM profile_marker',
            ) !=
            'first profile') {
      throw StateError('Web profile collection files were not isolated');
    }
    await firstProfileMarker.close();
    await secondProfile.close();
    driver = await experimentalWebCollectionSqliteDriver(
      sqliteWasmUrl: 'sqlite3.wasm',
      indexedDbName: store,
    );

    mediaStorage = await IndexedDbCollectionMediaStorage.openForCollection(
      store,
    );
    if (!await mediaStorage.hasTrash())
      throw StateError('Media trash lost across reopen');
    await mediaStorage.restoreTrash();
    await mediaStorage.write('purge.bin', Uint8List.fromList([5]));
    await mediaStorage.moveToTrash([
      'purge.bin',
    ], version: await mediaStorage.mediaVersion());
    final purgeNames = await mediaStorage.trashNames();
    final purgeVersion = await mediaStorage.mediaVersion();
    await mediaStorage.write('independent.bin', Uint8List.fromList([3]));
    var refused = false;
    try {
      await mediaStorage.purgeTrash(purgeNames, version: purgeVersion);
    } on StateError {
      refused = true;
    }
    if (!refused || !await mediaStorage.hasTrash())
      throw StateError('Stale purge');
    await mediaStorage.purgeTrash(
      purgeNames,
      version: await mediaStorage.mediaVersion(),
    );
    if (await mediaStorage.hasTrash())
      throw StateError('Purge did not persist');
    await mediaStorage.write('replace.bin', Uint8List.fromList([1]));
    await mediaStorage.write('independent.bin', Uint8List.fromList([3]));
    await mediaStorage.moveToTrash([
      'replace.bin',
      'independent.bin',
    ], version: await mediaStorage.mediaVersion());
    await mediaStorage.write('replace.bin', Uint8List.fromList([2]));
    await mediaStorage.restoreTrash();
    if ((await (await mediaStorage.read('independent.bin'))!.first).single !=
            3 ||
        !await mediaStorage.hasTrash() ||
        (await (await mediaStorage.read('replace.bin'))!.first).single != 2)
      throw StateError('Restore overwrote a replacement');
    final persistedStream = await mediaStorage.read('音声.bin');
    if (persistedStream == null) {
      throw StateError('Web media did not persist across reopen');
    }
    final persistedMedia = <int>[];
    await for (final chunk in persistedStream) {
      persistedMedia.addAll(chunk);
    }
    if (!_sameBytes(mediaBytes, persistedMedia)) {
      throw StateError('Reopened Web media bytes changed');
    }
    final secondProfileMedia = await IndexedDbCollectionMediaStorage.open(
      'anki.collection.media.v1.c2Vjb25k',
    );
    await secondProfileMedia.write('音声.bin', Uint8List.fromList([9, 8, 7]));
    final firstProfileRead = await mediaStorage.read('音声.bin');
    final secondProfileRead = await secondProfileMedia.read('音声.bin');
    if (firstProfileRead == null || secondProfileRead == null) {
      throw StateError('Profile-specific Web media store is missing');
    }
    final firstProfileBytes = await firstProfileRead
        .expand((chunk) => chunk)
        .toList();
    final secondProfileBytes = await secondProfileRead
        .expand((chunk) => chunk)
        .toList();
    if (!_sameBytes(mediaBytes, firstProfileBytes) ||
        !_sameBytes([9, 8, 7], secondProfileBytes)) {
      throw StateError('Web profile media stores are not isolated');
    }
    await secondProfileMedia.close();
    await mediaStorage.close();

    final reopened = await CollectionSqliteStorage.open(
      driver: driver,
      location: 'collection.sqlite',
      nowMillis: () => generatedNoteId,
    );
    final value = await reopened.queryString('select value from smoke');
    final note = await reopened.queryString(
      "SELECT guid || ':' || flds FROM notes WHERE id = 9007199254740994",
    );
    await reopened.close();
    final schemaStorage = await CollectionSqliteStorage.open(
      driver: driver,
      location: 'collection.sqlite',
      nowMillis: () => generatedNoteId,
    );
    await schemaStorage.executeBatch('DROP TABLE notes');
    final incompleteSchema = await schemaStorage.createSnapshot();
    await schemaStorage.close();
    var incompleteSchemaRejected = false;
    try {
      await installWebCollectionSnapshot(
        sqliteWasmUrl: 'sqlite3.wasm',
        indexedDbName: '$store-incomplete-schema',
        collectionLocation: 'profiles/restore/collection.anki2',
        snapshot: incompleteSchema,
      );
    } on Object {
      incompleteSchemaRejected = true;
    }
    if (!incompleteSchemaRejected) {
      throw StateError('Incomplete Anki schema was accepted for restore');
    }
    final viewSchemaStorage = await CollectionSqliteStorage.open(
      driver: driver,
      location: 'collection.sqlite',
      nowMillis: () => generatedNoteId,
    );
    await viewSchemaStorage.executeBatch(
      'CREATE VIEW notes AS SELECT '
      '1 AS id, 1 AS guid, 1 AS mid, 1 AS mod, 1 AS usn, '
      "'' AS tags, '' AS flds, '' AS sfld, 1 AS csum, 1 AS flags, '' AS data",
    );
    final viewSchema = await viewSchemaStorage.createSnapshot();
    await viewSchemaStorage.close();
    var viewSchemaRejected = false;
    try {
      await installWebCollectionSnapshot(
        sqliteWasmUrl: 'sqlite3.wasm',
        indexedDbName: '$store-view-schema',
        collectionLocation: 'profiles/restore/collection.anki2',
        snapshot: viewSchema,
      );
    } on Object {
      viewSchemaRejected = true;
    }
    if (!viewSchemaRejected) {
      throw StateError('Collection with a notes view was accepted for restore');
    }
    phase = 'rejected incomplete and view-backed collection schemas';
    web.document.body?.textContent =
        value == 'changed' &&
            changedValue == 'changed' &&
            snapshotValue == 'persisted' &&
            note.endsWith(':persisted note')
        ? 'PASS'
        : 'FAIL: $value / $changedValue / $snapshotValue / $note';
  } catch (error) {
    web.document.body?.textContent = 'FAIL ($phase): $error';
  }
}

Future<int> _readExportVersion(Uint8List bytes, String filename) async {
  final sqlite = await WasmSqlite3.loadFromUrlString('sqlite3.wasm');
  final vfs = InMemoryFileSystem(name: '$filename-vfs');
  sqlite.registerVirtualFileSystem(vfs);
  final path = vfs.xFullPathName('$filename.sqlite');
  vfs.fileData[path] = Uint8Buffer()..addAll(bytes);
  try {
    final database = sqlite.open('$filename.sqlite', vfs: vfs.name);
    database.createCollation(
      name: 'unicase',
      function: (left, right) =>
          (left ?? '').toLowerCase().compareTo((right ?? '').toLowerCase()),
    );
    final version = database.select('select ver from col').single['ver'] as int;
    database.close();
    return version;
  } finally {
    vfs.fileData.clear();
    sqlite.unregisterVirtualFileSystem(vfs);
  }
}

final class _WebCollectionText implements CollectionInitialTextProvider {
  @override
  String get defaultDeckName => 'Default';

  @override
  StockNotetypeNames get stockNotetypeNames => const StockNotetypeNames(
    basic: 'Basic',
    basicTyping: 'Basic (type answer)',
    basicReversed: 'Basic (and reversed card)',
    basicOptionalReversed: 'Basic (optional reversed card)',
    cloze: 'Cloze',
    frontField: 'Front',
    backField: 'Back',
    addReverseField: 'Add Reverse',
    textField: 'Text',
    backExtraField: 'Back Extra',
    commentsField: 'Comments',
    cardOne: 'Card 1',
    cardTwo: 'Card 2',
    imageOcclusion: 'Image Occlusion',
    occlusionsField: 'Occlusions',
    imageField: 'Image',
    headerField: 'Header',
    toggleMasks: 'Toggle Masks',
    errorLoadingImageOcclusion: 'Error loading Image Occlusion',
  );
}

bool _sameBytes(List<int> left, List<int> right) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

Uint8List _decodeRawZstandardFrame(Uint8List frame) {
  if (frame.length < 6 ||
      frame[0] != 0x28 ||
      frame[1] != 0xb5 ||
      frame[2] != 0x2f ||
      frame[3] != 0xfd) {
    throw StateError('invalid Zstandard frame header');
  }
  final descriptor = frame[4];
  if ((descriptor & 0x20) == 0 || (descriptor & 0x1f) != 0) {
    throw StateError('unsupported Zstandard frame flags');
  }
  final sizeFlag = descriptor >> 6;
  final sizeWidth = switch (sizeFlag) {
    0 => 1,
    1 => 2,
    2 => 4,
    _ => 8,
  };
  var offset = 5;
  var contentSize = 0;
  for (var index = 0; index < sizeWidth; index++) {
    contentSize += frame[offset + index] << (8 * index);
  }
  if (sizeFlag == 1) contentSize += 256;
  offset += sizeWidth;
  final output = BytesBuilder(copy: false);
  var lastBlock = false;
  while (!lastBlock) {
    final header =
        frame[offset] | (frame[offset + 1] << 8) | (frame[offset + 2] << 16);
    offset += 3;
    lastBlock = (header & 1) != 0;
    final blockType = (header >> 1) & 3;
    final blockSize = header >> 3;
    if (blockType != 0 || offset + blockSize > frame.length) {
      throw StateError('unsupported or truncated Zstandard block');
    }
    output.add(frame.sublist(offset, offset + blockSize));
    offset += blockSize;
  }
  final bytes = output.takeBytes();
  if (offset != frame.length || bytes.length != contentSize) {
    throw StateError('Zstandard frame content size mismatch');
  }
  return bytes;
}

Note _note(Int64 id, {String field = 'value'}) {
  final note = Note(
    id: id,
    guid: 'web-$id-$field',
    notetypeId: Int64(9),
    mtimeSecs: Int64(1),
    fields: [field],
  );
  note.prepareForUpdate(
    Notetype(
      id: NotetypeId(Int64(9)),
      fields: [NoteField.newField('Front', randomU64: () => BigInt.one)],
      config: Notetype.defaultConfig(),
    ),
    normalizeText: false,
  );
  return note;
}
