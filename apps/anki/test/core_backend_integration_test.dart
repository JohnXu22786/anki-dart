/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'package:html/parser.dart' as html_parser;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart' as rendering;
import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart' show CollectionSqliteDriver;
// Read-only closed database verification uses the registered Anki collation.
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'dart:io';
import 'dart:async';
import 'package:anki_app/study_preferences.dart';
import 'package:anki_app/audio_button_preferences.dart';
import 'dart:typed_data';

import "package:anki_app/occlusion_editor.dart";
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/card_template_editor_screen.dart'
    show CardTemplateEditorDocument, CardTemplateEditorTemplate,
        CardTemplateCoreSaveUnconfirmed, CardTemplateCoreSortFieldPort,
        CardTemplateCoreSortRejected, CardTemplateCoreSortUnconfirmed,
        CardTemplateEditorScreen, CardTemplateEditorPort, SampleTemplateIssue;
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/note_editor_media.dart';
import 'package:anki_app/import_file.dart' show ImportFile;
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart' show DeckPickerDeck;
import 'package:anki_app/deck_options_editor.dart'
    show DeckDailyLimitOverrides, DeckAutoAdvanceOptions;
import 'package:anki_app/reviewer_session_controller.dart'
    show ReviewerSessionController;
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    show Progress, Progress_Value;
import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:crypto/crypto.dart' show sha256;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:anki_dart/anki_dart.dart'
    show PreviewerFlag, ReviewRating, ReviewSessionPhase,BrowserRowId;
import 'package:anki_app/card_browser_screen.dart' show BrowserBatchKind;
import 'package:anki_dart/deck_picker.dart'
    show
        DeckPickerExportDeckRequest,
        DeckPickerExportFormat,
        DeckPickerExportOptions;
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anki_app/typed_answer_comparison.dart';
import 'browser_search_race.dart';

import 'package:flutter/foundation.dart' as sort_foundation
    show debugPrintSynchronously;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as sort_generic;
import 'package:anki_backend_protocol/anki/search.pb.dart' as sort_search;
import 'package:anki_backend_protocol/anki/ankidroid.pb.dart' as sort_db;
import 'package:anki_backend_models/anki_backend_models.dart' as sort_models;
import 'package:anki_dart/anki_dart.dart' show BrowserColumnMode, BrowserSortCollectionOrdering;

void main() {
  testWidgets('Production Core sort UI warns, cancels, guards ABA and reloads lost result', _sortProductWidget);
  test('Production Core sort port changes Basic/Cloze and preserves exact unrelated REAL values', _sortProductSuccess);
  test('Production Core sort cancels, excludes runtime/external writer and never replays a lost response', _sortProductLease);
  test('Pinned stock Core REAL redo precision limitation (not product acceptance)',
      _sortStockRealRedoCharacterization);
  for (final value in _sortUnsafeRealValues) {
    for (final old in [true, false]) {
      test('Production Core sort refuses ${old ? 'old' : 'new'} REAL: ${value.label}',
          () => _sortProductRealRejected(value.value, old: old));
    }
  }
  for (final fault in ['version', 'source-id', 'builtin']) {
    test('Production Core sort refuses unknown undo engine: $fault',
        () => _sortProductUnknownEngine(fault));
  }
  for (final old in [true, false]) {
    testWidgets('Production Core sort explains ${old ? 'old' : 'new'} REAL refusal before dispatch',
        (tester) => _sortProductRealRejectedWidget(tester, old: old));
  }
  for (final kind in [
    ..._sortMalformedKinds, 'orphan', 'mtime-overflow', 'usn-overflow',
    'unicode-maybe', 'del', 'size-over', 'future-col-mod', 'future-col-scm',
    'future-note-mtime', 'future-type-mtime', 'nonfinite-derived',
  ]) {
    test('Production Core sort rejects original unsafe data without mutation: $kind',
        () => _sortProductRejection(kind));
  }
  test('Native Core sort lease excludes actual outside writer and runtime competitor', _sortLeaseCharacterization);
  test('Native Core sort RPC preserves raw notes, derives sort values, undo and cold reopen', _sortNativeMutationCharacterization);
  for (final kind in _sortMalformedKinds) {
    test(
      'Native Core raw preimages expose lossy typed projection without mutation: $kind',
      () => _sortMalformedCharacterization(kind),
    );
  }
  for (final kind in ['main-fk','main-trigger','main-unique','temp-shadow','temp-trigger','benign-temp']) {
    test('Production Core sort checks schema side effects before dispatch: $kind',
        () => _sortProductSchemaFixture(kind));
  }
  test('native Core roundtrips APKG media and CSV and recovers invalid replacement', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final root = await Directory.systemTemp.createTemp(
      'anki-core-data-roundtrip-',
    );
    CollectionRuntime createRuntime(String profile) => CollectionRuntime(
      locationForProfile: (_) async => '${root.path}/$profile/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) => NativeCoreBackendTransport.open(
        initRequest: BackendInit().writeToBuffer(),
      ),
      openCoreCollectionForProfile: (_, backend, collectionPath) async {
        final profileDirectory = Directory(File(collectionPath).parent.path);
        final mediaDirectory = Directory('${profileDirectory.path}/media');
        await mediaDirectory.create(recursive: true);
        await backend.openCollection(
          collectionPath: collectionPath,
          mediaFolderPath: mediaDirectory.path,
          mediaDbPath: '${profileDirectory.path}/media.db',
        );
      },
    );
    final source = createRuntime('source');
    final imported = createRuntime('imported');
    try {
      await source.openCore(const ProfileId('source'));
      final sourceServices = CoreCollectionServices(
        (serviceId, methodId, request) =>
            source.coreBackend!.runServiceMethod(serviceId, methodId, request),
      );
      final defaults = await sourceServices.defaultsForAdding();
      final note = await sourceServices.newNote(defaults.notetypeId);
      note.fields[0] = 'Roundtrip front';
      note.fields[1] = '<img src="roundtrip.png">';
      final mediaPath = '${root.path}/source/media/roundtrip.png';
      await File(mediaPath).writeAsBytes([137, 80, 78, 71, 13, 10, 26, 10]);
      final added = await sourceServices.addNote(
        notes.AddNoteRequest(note: note, deckId: defaults.deckId),
      );

      final flows = CoreCollectionFlows(source);
      final apkg = await flows.exportApkg(
        DeckPickerExportDeckRequest(
          format: DeckPickerExportFormat.apkg,
          deckId: defaults.deckId,
          options: const DeckPickerExportOptions(includeMedia: true),
        ),
      );
      expect(apkg, isNotEmpty);
      final csv = await flows.exportText(
        DeckPickerExportDeckRequest(
          format: DeckPickerExportFormat.notes,
          deckId: defaults.deckId,
          options: const DeckPickerExportOptions(
            includeHtml: true,
            includeTags: true,
            includeGuid: true,
          ),
        ),
      );
      expect(utf8.decode(csv), contains('Roundtrip front'));
      expect(utf8.decode(csv), contains('roundtrip.png'));

      await imported.openCore(const ProfileId('imported'));
      final importedFlows = CoreCollectionFlows(imported);
      await importedFlows.importFile(
        ImportFile.fromBytes(name: 'roundtrip.apkg', bytes: apkg),
      );
      final importedServices = CoreCollectionServices(
        (serviceId, methodId, request) => imported.coreBackend!
            .runServiceMethod(serviceId, methodId, request),
      );
      final importedNote = await importedServices.getNote(added.noteId);
      expect(importedNote.fields[0], 'Roundtrip front');
      expect(importedNote.fields[1], contains('roundtrip.png'));
      expect(
        await File('${root.path}/imported/media/roundtrip.png').readAsBytes(),
        [137, 80, 78, 71, 13, 10, 26, 10],
      );

      await importedServices.removeNotes(
        notes.RemoveNotesRequest(noteIds: [added.noteId]),
      );
      expect(
        await importedFlows.importCsv(
          ImportFile.fromBytes(name: 'roundtrip.csv', bytes: csv),
          configure: (metadata, {required refreshPreview}) async => metadata,
        ),
        '1 new, 0 updated',
      );
      final csvImportedIds = (await importedServices.searchNotes(
        'Roundtrip front',
      )).ids;
      expect(csvImportedIds, hasLength(1));
      expect(
        (await importedServices.getNote(csvImportedIds.single)).fields[0],
        'Roundtrip front',
      );

      for (final suffix in ['tsv', 'txt']) {
        final content = utf8.encode('Front$suffix\tBack$suffix\n');
        expect(
          await importedFlows.importCsv(
            ImportFile.fromBytes(name: 'notes.$suffix', bytes: content),
            configure: (metadata, {required refreshPreview}) async => metadata,
          ),
          '1 new, 0 updated',
        );
        final saved = await importedServices.searchNotes('Front$suffix');
        expect(
          (await importedServices.getNote(saved.ids.single)).fields.take(2),
          ['Front$suffix', 'Back$suffix'],
        );
      }

      final preserved = await importedServices.newDeck();
      preserved.name = 'Survives invalid replacement';
      final preservedDeck = await importedServices.addDeck(preserved);
      expect(await importedFlows.createBackup(force: true), isTrue);
      expect(await importedFlows.listBackupHistory(), isNotEmpty);
      expect(
        (await Directory(
          '${root.path}/imported/backups',
        ).list(recursive: true).toList()).whereType<File>(),
        isNotEmpty,
      );
      await expectLater(
        importedFlows.importFile(
          ImportFile.fromBytes(name: 'invalid.colpkg', bytes: [1, 2, 3, 4]),
        ),
        throwsA(anything),
      );
      expect(
        (await importedServices.getDeck(preservedDeck.id)).name,
        preserved.name,
      );
      expect(imported.isInitialized, isTrue);
    } finally {
      await source.close();
      await imported.close();
      await root.delete(recursive: true);
    }
  });

  test('Core editor adds image media and places Image Occlusion in selected deck', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final root = await Directory.systemTemp.createTemp('anki-core-note-media-');
    final collectionPath = '${root.path}/collection.anki2';
    final mediaPath = '${root.path}/media';
    final runtime = CollectionRuntime(
      coreOwnsCollection: true,
      locationForProfile: (_) async => collectionPath,
      createCoreBackend: (_) async => NativeCoreBackendTransport.open(
        initRequest: BackendInit().writeToBuffer(),
      ),
      openCoreCollectionForProfile: (_, backend, _) async {
        await Directory(mediaPath).create(recursive: true);
        await backend.openCollection(
          collectionPath: collectionPath,
          mediaFolderPath: mediaPath,
          mediaDbPath: '${root.path}/media.db',
        );
      },
    );

    try {
      await runtime.openCore(ProfileId.defaultId);
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            runtime.coreBackend!.runServiceMethod(serviceId, methodId, request),
      );
      final deck = await services.newDeck();
      deck.name = 'Image Occlusion destination';
      final addedDeck = await services.addDeck(deck);
      final controller = CollectionCardBrowserController(
        runtime,
        selectedNewNoteDeckId: () => addedDeck.id,
      );
      final tagSeedDraft = await controller.loadNewNote();
      await services.addNote(
        notes.AddNoteRequest(
          note: notes.Note(
            notetypeId: tagSeedDraft.notetypeId,
            fields: tagSeedDraft.content.values,
            tags: ['Biology'],
          ),
        ),
      );
      await controller.addImageOcclusionNoteType();
      final names = await services.getNotetypeNames();
      var imageOcclusionNotetypeId = Int64.ZERO;
      for (final item in names.entries) {
        final notetype = await services.getNotetype(item.id);
        if (notetype.config.originalStockKind ==
            notetypes
                .StockNotetype_OriginalStockKind
                .ORIGINAL_STOCK_KIND_IMAGE_OCCLUSION) {
          imageOcclusionNotetypeId = item.id;
          break;
        }
      }
      expect(imageOcclusionNotetypeId, isNot(Int64.ZERO));

      var draft = await controller.loadNewNote();
      draft = await controller.changeNewNoteType(
        draft: draft,
        notetypeId: imageOcclusionNotetypeId,
        fields: draft.content.values,
        tags: const [],
      );
      final imageFields = await services.getImageOcclusionFields(
        imageOcclusionNotetypeId,
      );
      final filename = await controller.addImage(
        PickedNoteImage(name: 'a&copy;.png', bytes: [137, 80, 78, 71]),
        retainForImageOcclusion: true,
      );
      expect(filename, 'a&copy;.png');
      // Core's profile media store is the durable recovery inventory, including
      // uploads that complete after the originating editor has closed.
      final abandoned = await controller.addImage(
        PickedNoteImage(name: 'abandoned.png', bytes: [137, 80, 78, 72]),
      );
      controller.discardImage(abandoned);
      final mediaChecks = CollectionStatisticsMediaProvider(runtime);
      expect((await mediaChecks.checkMedia()).unused, contains(abandoned));
      expect(
        (await (await runtime.readCoreMedia(
          filename,
        ))!.toList()).expand((chunk) => chunk).toList(),
        [137, 80, 78, 71],
      );
      final fields = List<String>.of(draft.content.values)
        ..[imageFields.fields.image] = noteEditorImageMarkup(filename)
        ..[imageFields.fields.occlusions] =
            '{{c1::image-occlusion:rect:left=.1:top=.1:width=.2:height=.2}}<br>{{c2::image-occlusion:rect:left=.5:top=.5:width=.3:height=.3:oi=1}}<br>';
      if (fields.length > 4) fields[4] = 'Comments are preserved';
      final cardCount = await controller.saveNewNote(
        draft: draft,
        fields: fields,
        tags: const ['biology::cell'],
      );
      expect(cardCount, greaterThan(0));
      final cardIds = (await services.cardsOfNote(draft.coreNote!.id)).cids;
      expect(cardIds, hasLength(2));
      final nid = draft.coreNote!.id;
      final content = await controller.loadNote(nid);
      final (index, bytes, floor) = await controller.loadMaskImage(
        imageOcclusionNotetypeId,
        nid,
        imageFields.fields.image,
        content.values,
      );
      expect(floor, 2);
      expect(bytes, [137, 80, 78, 71]);
      final original = {
        for (final id in cardIds) (await services.getCard(id)).templateIdx: id,
      };
      final masks = Mask.parse(content.values[index]);
      final moved = Mask(2, masks.last.rect.translate(-.1, -.1), masks.last.oi);
      final changed = List.of(content.values)..[index] = moved.encode();
      await controller.saveNote(nid, changed, ['Biology::cell']);
      final reopened = await controller.loadNote(nid);
      expect(
        Mask.parse(reopened.values[index]).single.encode(),
        moved.encode(),
      );
      expect((await services.cardsOfNote(nid)).cids, contains(original[1]));
      expect((await services.getCard(original[1]!)).templateIdx, 1);
      expect(cardIds, isNotEmpty);
      expect(
        (await services.getNote(draft.coreNote!.id)).fields[4],
        'Comments are preserved',
      );
      expect(
        (await services.getNote(draft.coreNote!.id))
            .fields[imageFields.fields.image],
        noteEditorImageMarkup(filename),
      );
      expect(
        (await services.getNote(draft.coreNote!.id)).tags,
        contains('Biology::cell'),
      );
      for (final cardId in cardIds) {
        expect((await services.getCard(cardId)).deckId, addedDeck.id);
      }
    } finally {
      await runtime.close();
      await root.delete(recursive: true);
    }
  });

  test(
    'Core backup writes a restorable snapshot and leaves collection usable',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final root = await Directory.systemTemp.createTemp(
        'anki-core-backup-flow-',
      );
      final location = '${root.path}/profile/collection.anki2';
      final backupFolder = '${root.path}/profile/backups';
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => location,
        coreOwnsCollection: true,
        createCoreBackend: (_) => NativeCoreBackendTransport.open(
          initRequest: BackendInit().writeToBuffer(),
        ),
        openCoreCollectionForProfile: (_, backend, collectionPath) async {
          final profileDirectory = Directory(File(collectionPath).parent.path);
          final mediaDirectory = Directory('${profileDirectory.path}/media');
          await mediaDirectory.create(recursive: true);
          await backend.openCollection(
            collectionPath: collectionPath,
            mediaFolderPath: mediaDirectory.path,
            mediaDbPath: '${profileDirectory.path}/media.db',
          );
        },
      );
      try {
        await runtime.openCore(ProfileId.defaultId);
        final services = CoreCollectionServices(
          (serviceId, methodId, request) => runtime.coreBackend!
              .runServiceMethod(serviceId, methodId, request),
        );
        final deck = await services.newDeck();
        deck.name = 'Backup roundtrip';
        await StudyPreferences(runtime).save(StudySetting.ahead,360);
        final added = await services.addDeck(deck);

        expect(
          await CoreCollectionFlows(runtime).createBackup(force: true),
          isTrue,
        );
        final snapshots = await Directory(backupFolder).list(recursive:true).toList();
        final backup = snapshots.whereType<File>().single;
        expect(backup.parent.path,contains('manual-'));
        final automatic = await runtime.coreBackupDestination(location, false);
        expect(automatic, isNot(backup.parent.path));
        final backupBytes = await backup.readAsBytes();
        expect((await services.getDeck(added.id)).name, deck.name);
        final flows = CoreCollectionFlows(runtime);
        final listedBackup = (await flows.listBackupHistory()).single;
        await services.renameDeck(added.id, 'Mutated after backup');
        await StudyPreferences(runtime).save(StudySetting.ahead, 180);
        await flows.restoreBackup(listedBackup);
        expect((await StudyPreferences(runtime).load())[StudySetting.ahead], 360);
        expect((await services.getDeck(added.id)).name, deck.name);

        await backup.copy('$automatic/backup-2025-01-01-12.30.45.colpkg');
        for (final renamed in [false, true]) {
          if (renamed) await runtime.coreBackupDestination(location, false);
          final selected = (await flows.listBackupHistory()).singleWhere(
            (item) => item.path.startsWith(automatic),
          );
          expect(selected.path.contains('kept-'), renamed);
          await services.renameDeck(added.id, 'Mutated before restore $renamed');
          await flows.restoreBackup(selected);
          expect((await services.getDeck(added.id)).name, deck.name);
        }

        final restoreLocation = '${root.path}/restored/collection.anki2';
        final restoredRuntime = CollectionRuntime(
          locationForProfile: (_) async => restoreLocation,
          coreOwnsCollection: true,
          createCoreBackend: (_) => NativeCoreBackendTransport.open(
            initRequest: BackendInit().writeToBuffer(),
          ),
          openCoreCollectionForProfile: (_, backend, collectionPath) async {
            final profileDirectory = Directory(
              File(collectionPath).parent.path,
            );
            final mediaDirectory = Directory('${profileDirectory.path}/media');
            await mediaDirectory.create(recursive: true);
            await backend.openCollection(
              collectionPath: collectionPath,
              mediaFolderPath: mediaDirectory.path,
              mediaDbPath: '${profileDirectory.path}/media.db',
            );
          },
        );
        try {
          await restoredRuntime.openCore(const ProfileId('restored'));
          final flows = CoreCollectionFlows(restoredRuntime);
          await flows.importFile(
            ImportFile.fromBytes(name: 'backup.colpkg', bytes: backupBytes),
          );
          final restoredServices = CoreCollectionServices(
            (serviceId, methodId, request) => restoredRuntime.coreBackend!
                .runServiceMethod(serviceId, methodId, request),
          );
          expect((await restoredServices.getDeck(added.id)).name, deck.name);
          await flows.importFile(
            ImportFile.fromBytes(name: 'backup.colpkg', bytes: backupBytes),
          );
          expect((await restoredServices.getDeck(added.id)).name, deck.name);
        } finally {
          await restoredRuntime.close();
        }
      } finally {
        await runtime.close();
        await root.delete(recursive: true);
      }
    },
  );

  test(
    'Native Core template receipt preserves live data, cold reopen and undo',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final root = await Directory.systemTemp.createTemp(
        'anki-core-template-receipt-',
      );
      late _FailAfterCoreOperationTransport observed;
      var nativeDrainComplete = true;
      Object? testFailure;
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async =>
            '${root.path}/${profile.value}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async {
          final native = await NativeCoreBackendTransport.open(
            initRequest: BackendInit().writeToBuffer(),
          );
          return observed = _FailAfterCoreOperationTransport(native);
        },
        openCoreCollectionForProfile: (_, backend, location) async {
          final dir = Directory(File(location).parent.path);
          final mediaDirectory = await Directory('${dir.path}/media')
              .create(recursive: true);
          await backend.openCollection(
            collectionPath: location,
            mediaFolderPath: mediaDirectory.path,
            mediaDbPath: '${dir.path}/media.db',
          );
        },
      );
      try {
        await runtime.openCore(ProfileId.defaultId);
        final services = CoreCollectionServices(runtime.runCoreServiceMethod);
        final catalog = (await services.getNotetypeNames()).entries;
        final id = catalog.firstWhere((entry) => entry.name == 'Basic').id;
        final clozeId = catalog.firstWhere((entry) => entry.name == 'Cloze').id;
        final defaults = await services.defaultsForAdding();
        final filename = (await services.addMediaFile(
          media.AddMediaFileRequest(
            desiredName: 'receipt-media.png',
            data: [0x89, 0x50, 0x4e, 0x47, 1, 2, 3],
          ),
        )).val;
        final file = File(
          '${root.path}/${ProfileId.defaultId.value}/media/$filename',
        );
        final mediaHash = sha256.convert(await file.readAsBytes());
        final note = await services.newNote(id);
        note.fields[0] = 'Front 中文 <img src="$filename">';
        note.fields[1] = 'Literal Back';
        note.tags.add('receipt');
        final nid = (await services.addNote(
          notes.AddNoteRequest(note: note, deckId: defaults.deckId),
        )).noteId;
        final cid = (await services.cardsOfNote(nid)).cids.single;
        Future<Object?> rawNote() async => jsonDecode(
          utf8.decode(
            await runtime.runCoreDbCommand(
              Uint8List.fromList(
                utf8.encode(
                  jsonEncode({
                    'kind': 'query',
                    'sql': 'SELECT *,hex(flds),hex(sfld) FROM notes WHERE id=?',
                    'args': [nid.toInt()],
                    'first_row_only': false,
                  }),
                ),
              ),
            ),
          ),
        );
        final a = CollectionCardBrowserController(runtime);
        final b = CollectionCardBrowserController(runtime);
        await (await a.previewBatch(
          [BrowserRowId.bigInt(BigInt.parse(cid.toString()))],
          BrowserBatchKind.grade,
          '2',
          '',
        )).apply();
        Future<Object?> rawReviewHistory() async => jsonDecode(
          utf8.decode(
            await runtime.runCoreDbCommand(
              Uint8List.fromList(
                utf8.encode(
                  jsonEncode({
                    'kind': 'query',
                    'sql': 'SELECT * FROM revlog WHERE cid=? ORDER BY id',
                    'args': [cid.toInt()],
                    'first_row_only': false,
                  }),
                ),
              ),
            ),
          ),
        );
        final history = await rawReviewHistory();
        expect(history, isNotEmpty);
        final raw = await rawNote();
        final initialNote = await services.getNote(nid);
        final initialType = await services.getNotetype(id);
        final first = await a.loadNotetypeTemplates(id);
        final stale = await b.loadNotetypeTemplates(id);
        final defaultPath =
            '${root.path}/${ProfileId.defaultId.value}/collection.anki2';
        final defaultMedia = '${root.path}/${ProfileId.defaultId.value}/media';
        Future<_TemplateRaw> currentRaw() =>
            _templateLiveRaw(runtime, ProfileId.defaultId, defaultPath);
        final beforeStructure = await currentRaw();
        final beforeMedia = _templateMedia(defaultMedia);
        _expectTemplateRawType(beforeStructure, initialType);

        // Foreign, fabricated and invalid-deck drafts must never dispatch a
        // real Update, nor affect any of the twelve tables or media.
        await expectLater(b.saveNotetypeTemplates(first), throwsStateError);
        final missing = CardTemplateEditorDocument(
          notetypeId: id,
          notetypeName: first.notetypeName,
          styling: first.styling,
          templates: first.templates,
        );
        await expectLater(a.saveNotetypeTemplates(missing), throwsStateError);
        final badDeck = first.copyWith(
          templates: [
            first.templates.single.copyWith(
              deck: Int64.parseInt('9223372036854775807'),
            ),
          ],
        );
        await expectLater(
          a.saveNotetypeTemplates(badDeck),
          throwsA(anyOf(isA<StateError>(), isA<CoreBackendException>())),
        );
        expect(observed.notetypeUpdateCalls, 0);
        expect(await currentRaw(), beforeStructure);
        expect(_templateMedia(defaultMedia), beforeMedia);

        final insertion = first.copyWith(
          templates: [
            const CardTemplateEditorTemplate(
              name: 'Receipt extra',
              question: '{{Back}}',
              answer: '{{Front}}',
            ),
            ...first.templates,
          ],
        );
        await a.saveNotetypeTemplates(insertion);
        final insertedCards = (await services.cardsOfNote(nid)).cids;
        expect(insertedCards.length, 2);
        final extraId = insertedCards.singleWhere((value) => value != cid);
        final extraCard = await services.getCard(extraId);
        expect(extraCard.noteId, nid);
        expect(extraCard.deckId, defaults.deckId);
        expect(extraCard.templateIdx, 0);
        expect(extraCard.queue, 0);
        expect(extraCard.ctype, 0);
        expect((await services.getCard(cid)).templateIdx, 1);
        expect(observed.notetypeUpdateCalls, 1);
        final afterInsert = await currentRaw();
        final insertedType = await services.getNotetype(id);
        _expectTemplateRawScope(
          beforeStructure,
          afterInsert,
          [insertedType],
          structure: true,
          generate: true,
        );
        expect(insertedType.templates.length, 2);
        expect(insertedType.templates.first.name, 'Receipt extra');
        expect(insertedType.templates.first.config.qFormat, '{{Back}}');
        expect(insertedType.templates.first.config.aFormat, '{{Front}}');
        expect(insertedType.templates.first.config.id, isNot(Int64.ZERO));
        expect(
          insertedType.templates.first.config.id,
          isNot(initialType.templates.single.config.id),
        );
        expect(
          insertedType.templates.first.config,
          notetypes.Notetype_Template_Config(
            id: insertedType.templates.first.config.id,
            qFormat: '{{Back}}',
            aFormat: '{{Front}}',
          ),
        );
        expect(
          insertedType.templates.last.config,
          initialType.templates.single.config,
        );
        expect(
          insertedType.templates.last.mtimeSecs,
          initialType.templates.single.mtimeSecs,
        );
        expect(
          insertedType.templates.last.usn,
          initialType.templates.single.usn,
        );
        expect(
          insertedType.templates.last.name,
          initialType.templates.single.name,
        );
        _expectTemplateStructureConfig(initialType, insertedType, [1, 0]);
        expect(
          afterInsert['cards']!.length,
          beforeStructure['cards']!.length + 1,
        );
        _expectMovedTemplateCard(beforeStructure, afterInsert, cid, 1);
        final extraRow = _templateRawRow(
          afterInsert,
          'cards',
          'id',
          _templateInteger(extraId),
        );
        expect(extraRow['nid'], _templateInteger(nid));
        expect(extraRow['did'], _templateInteger(defaults.deckId));
        expect(extraRow['ord'], _templateInteger(0));
        expect(extraRow['type'], _templateInteger(0));
        expect(extraRow['queue'], _templateInteger(0));
        expect(afterInsert['graves'], beforeStructure['graves']);
        expect(_templateMedia(defaultMedia), beforeMedia);
        await expectLater(b.saveNotetypeTemplates(stale), throwsStateError);
        expect(observed.notetypeUpdateCalls, 1);
        expect(await currentRaw(), afterInsert);
        expect(_templateMedia(defaultMedia), beforeMedia);
        final inserted = await a.loadNotetypeTemplates(id);
        await a.saveNotetypeTemplates(
          inserted.copyWith(templates: inserted.templates.reversed.toList()),
        );
        expect((await services.getCard(cid)).templateIdx, 0);
        final afterMove = await currentRaw();
        final movedType = await services.getNotetype(id);
        _expectTemplateRawScope(afterInsert, afterMove, [
          movedType,
        ], structure: true);
        expect(afterMove['cards']!.length, afterInsert['cards']!.length);
        _expectMovedTemplateCard(afterInsert, afterMove, cid, 0);
        _expectMovedTemplateCard(afterInsert, afterMove, extraId, 1);
        expect(afterMove['graves'], afterInsert['graves']);
        expect(
          movedType.templates.map((t) => t.config).toList(),
          insertedType.templates.reversed.map((t) => t.config).toList(),
        );
        _expectTemplateStructureConfig(insertedType, movedType, [0, 1]);
        expect(_templateMedia(defaultMedia), beforeMedia);
        final moved = await a.loadNotetypeTemplates(id);
        await a.saveNotetypeTemplates(
          moved.copyWith(
            templates: [
              moved.templates.first.copyWith(
                deck: defaults.deckId,
                browserQ: '{{Front}} browse',
                browserA: '{{Back}} browse',
              ),
            ],
          ),
        );
        expect((await services.cardsOfNote(nid)).cids, [cid]);
        expect(await rawNote(), raw);
        expect(await rawReviewHistory(), history);
        expect(await services.getNote(nid), initialNote);
        final afterStructure = await services.getNotetype(id);
        expect(
          afterStructure.config.sortFieldIdx,
          initialType.config.sortFieldIdx,
        );
        expect(afterStructure.fields, initialType.fields);
        expect(
          afterStructure.templates.single.config.qFormatBrowser,
          '{{Front}} browse',
        );
        expect(
          afterStructure.templates.single.config.aFormatBrowser,
          '{{Back}} browse',
        );
        expect(
          afterStructure.templates.single.config.targetDeckId,
          defaults.deckId,
        );
        expect(sha256.convert(await file.readAsBytes()), mediaHash);
        final afterDelete = await currentRaw();
        _expectTemplateRawScope(afterMove, afterDelete, [
          afterStructure,
        ], structure: true);
        _expectTemplateStructureConfig(movedType, afterStructure, [0]);
        final expectedOverride =
            notetypes.Notetype_Template_Config.fromBuffer(
                movedType.templates.first.config.writeToBuffer(),
              )
              ..targetDeckId = defaults.deckId
              ..qFormatBrowser = '{{Front}} browse'
              ..aFormatBrowser = '{{Back}} browse';
        expect(afterStructure.templates.single.config, expectedOverride);
        expect(
          afterStructure.templates.single.name,
          movedType.templates.first.name,
        );
        expect(
          afterDelete['cards'],
          afterMove['cards']!
              .where((row) => row['id'] != _templateInteger(extraId))
              .toList(),
        );
        expect(afterDelete['graves']!.length, afterMove['graves']!.length + 1);
        final grave = _templateRawRow(
          afterDelete,
          'graves',
          'oid',
          _templateInteger(extraId),
        );
        expect(grave, {
          'oid': _templateInteger(extraId),
          'type': _templateInteger(0),
          'usn': _templateInteger(-1),
        });
        expect(
          afterDelete['graves']!.where((row) => row != grave).toList(),
          afterMove['graves'],
        );
        expect(_templateMedia(defaultMedia), beforeMedia);

        final clearOverrides = await a.loadNotetypeTemplates(id);
        await a.saveNotetypeTemplates(
          clearOverrides.copyWith(
            styling: '',
            templates: [
              clearOverrides.templates.single.copyWith(
                deck: Int64.ZERO,
                browserQ: '',
                browserA: '',
              ),
            ],
          ),
        );
        final cleared = await services.getNotetype(id);
        expect(cleared.config.css, isEmpty);
        expect(cleared.templates.single.config.targetDeckId, Int64.ZERO);
        expect(cleared.templates.single.config.qFormatBrowser, isEmpty);
        expect(cleared.templates.single.config.aFormatBrowser, isEmpty);
        final afterClear = await currentRaw();
        _expectTemplateRawScope(afterDelete, afterClear, [cleared]);
        _expectTemplateFormatConfig(
          afterStructure,
          cleared,
          css: '',
          deck: Int64.ZERO,
          browserQ: '',
          browserA: '',
        );
        expect(_templateMedia(defaultMedia), beforeMedia);

        final stable = await a.loadNotetypeTemplates(id);
        final clozeBefore = await services.getNotetype(clozeId);
        final clozeChange = notetypes.Notetype.fromBuffer(
          clozeBefore.writeToBuffer(),
        )..config.css = '.card { color: green; }';
        observed.notetypeGetEntered = Completer<void>();
        final release = observed.notetypeGetRelease = Completer<void>();
        final started = <Future<({Object error, StackTrace stack})?>>[];
        ({Object error, StackTrace stack})? primary;
        late int updatesBefore;
        try {
          // Attach the outcome immediately so an RPC error cannot escape
          // while the test is still waiting on the observation gate.
          started.add(
            _templateHeldOutcome(
              a.saveNotetypeTemplates(
                stable.copyWith(styling: '.card { color: blue; }'),
              ),
            ),
          );
          await observed.notetypeGetEntered!.future.timeout(
            const Duration(seconds: 15),
          );
          updatesBefore = observed.notetypeUpdateCalls;
          started.add(_templateHeldOutcome(services.updateNotetype(clozeChange)));
          await Future<void>.delayed(Duration.zero);
          expect(observed.notetypeUpdateCalls, updatesBefore);
        } on Object catch (error, stack) {
          primary = (error: error, stack: stack);
        } finally {
          // This also releases a request that reaches the gate after the
          // observation timeout. Never abandon a held Core call.
          if (!release.isCompleted) release.complete();
          try {
            final outcomes = await Future.wait(started)
                .timeout(const Duration(seconds: 15));
            for (final outcome in outcomes) {
              primary ??= outcome;
            }
          } on Object catch (error, stack) {
            nativeDrainComplete = false;
            primary ??= (error: error, stack: stack);
          }
        }
        if (primary != null) {
          Error.throwWithStackTrace(primary.error, primary.stack);
        }
        expect(observed.notetypeUpdateCalls, updatesBefore + 2);
        expect(
          (await services.getNotetype(id)).config.css,
          '.card { color: blue; }',
        );
        expect(
          (await services.getNotetype(clozeId)).config.css,
          '.card { color: green; }',
        );

        final blue = await services.getNotetype(id);
        final green = await services.getNotetype(clozeId);
        final afterCompeting = await currentRaw();
        _expectTemplateRawScope(afterClear, afterCompeting, [blue, green]);
        _expectTemplateFormatConfig(
          cleared,
          blue,
          css: '.card { color: blue; }',
        );
        _expectTemplateFormatConfig(
          clozeBefore,
          green,
          css: '.card { color: green; }',
        );
        final cloze = await a.loadNotetypeTemplates(clozeId);
        await a.saveNotetypeTemplates(
          cloze.copyWith(styling: '.card { color: orange; }'),
        );
        expect(
          (await services.getNotetype(clozeId)).config.css,
          '.card { color: orange; }',
        );
        final orange = await services.getNotetype(clozeId);
        final beforeLoss = await currentRaw();
        _expectTemplateRawScope(afterCompeting, beforeLoss, [orange]);
        _expectTemplateFormatConfig(
          green,
          orange,
          css: '.card { color: orange; }',
        );
        final fresh = await a.loadNotetypeTemplates(id);
        final lost = fresh.copyWith(styling: '.card { color: purple; }');
        observed.loseNextNotetypeUpdateResponse = true;
        final beforeLost = observed.notetypeUpdateCalls;
        await expectLater(
          a.saveNotetypeTemplates(lost),
          throwsA(isA<CardTemplateCoreSaveUnconfirmed>()),
        );
        expect(observed.notetypeUpdateCalls, beforeLost + 1);
        final purple = await services.getNotetype(id);
        final afterLoss = await currentRaw();
        _expectTemplateRawScope(beforeLoss, afterLoss, [purple]);
        _expectTemplateFormatConfig(
          blue,
          purple,
          css: '.card { color: purple; }',
        );
        await expectLater(a.saveNotetypeTemplates(lost), throwsStateError);
        expect(observed.notetypeUpdateCalls, beforeLost + 1);
        expect(await currentRaw(), afterLoss);
        expect(_templateMedia(defaultMedia), beforeMedia);
        final reloaded = await a.loadNotetypeTemplates(id);
        expect(reloaded.styling, '.card { color: purple; }');
        expect(observed.notetypeUpdateCalls, beforeLost + 1);
        expect((await services.getUndoStatus()).undo, isNotEmpty);
        await services.undoCollection();
        expect(
          (await services.getNotetype(id)).config.css,
          '.card { color: blue; }',
        );
        final afterUndo = await currentRaw();
        // Core records Modified/Schema collection timestamp undo items too
        // (pinned collection/undo.rs). Compare the exact whole previous state.
        expect(afterUndo, beforeLoss);
        await services.redoCollection();
        expect(
          (await services.getNotetype(id)).config.css,
          '.card { color: purple; }',
        );
        final afterRedo = await currentRaw();
        expect(afterRedo, afterLoss);
        expect(_templateMedia(defaultMedia), beforeMedia);
        const alternate = ProfileId('template-receipt-alternate');
        await runtime.switchProfile(alternate, () async {});
        // Source is truly closed here; compare all raw12 rows from a separate
        // read-only SQLite handle before reopening either collection.
        expect(await _templateClosedRaw(defaultPath), afterRedo);
        expect(_templateMedia(defaultMedia), beforeMedia);
        await runtime.openCore(alternate);
        final alternateId = (await services.getNotetypeNames()).entries
            .firstWhere((entry) => entry.name == 'Basic')
            .id;
        final alternateBefore = await services.getNotetype(alternateId);
        final alternatePath =
            '${root.path}/${alternate.value}/collection.anki2';
        final alternateMedia = '${root.path}/${alternate.value}/media';
        final alternateFile = (await services.addMediaFile(
          media.AddMediaFileRequest(
            desiredName: 'alternate-receipt.png',
            data: [7, 8, 9, 10],
          ),
        )).val;
        final alternateNote = await services.newNote(alternateId);
        alternateNote.fields[0] = 'Other profile <img src="$alternateFile">';
        alternateNote.fields[1] = 'Other back';
        await services.addNote(
          notes.AddNoteRequest(
            note: alternateNote,
            deckId: (await services.defaultsForAdding()).deckId,
          ),
        );
        final alternateRaw = await _templateLiveRaw(
          runtime,
          alternate,
          alternatePath,
        );
        final alternateMediaBefore = _templateMedia(alternateMedia);
        await expectLater(a.saveNotetypeTemplates(reloaded), throwsStateError);
        expect(observed.notetypeUpdateCalls, 0);
        expect(await services.getNotetype(alternateId), alternateBefore);
        expect(
          await _templateLiveRaw(runtime, alternate, alternatePath),
          alternateRaw,
        );
        expect(_templateMedia(alternateMedia), alternateMediaBefore);
        await runtime.switchProfile(ProfileId.defaultId, () async {});
        expect(await _templateClosedRaw(alternatePath), alternateRaw);
        expect(_templateMedia(alternateMedia), alternateMediaBefore);
        await runtime.openCore(ProfileId.defaultId);
        final rawReopened = await currentRaw();
        expect(rawReopened, afterRedo);
        await expectLater(a.saveNotetypeTemplates(reloaded), throwsStateError);
        expect(observed.notetypeUpdateCalls, 0);
        expect(
          (await a.loadNotetypeTemplates(id)).styling,
          '.card { color: purple; }',
        );
        expect(await currentRaw(), rawReopened);
        expect(await rawNote(), raw);
        expect(await rawReviewHistory(), history);
        expect(await services.getNote(nid), initialNote);
        expect((await services.cardsOfNote(nid)).cids, [cid]);
        expect(sha256.convert(await file.readAsBytes()), mediaHash);
      } on Object catch (error) {
        testFailure = error;
        rethrow;
      } finally {
        if (nativeDrainComplete) {
          try {
            await runtime.close();
            await root.delete(recursive: true);
          } on Object catch (cleanupError) {
            // Preserve the assertion/timeout that first failed this fixture.
            if (testFailure == null) rethrow;
            debugPrint(
              'Native template fixture cleanup failed; retained ${root.path}: $cleanupError',
            );
          }
        } else {
          debugPrint(
            'Native template fixture call did not drain; retained ${root.path}',
          );
        }
      }
    },
  );

  test('Core Reviewer presents, grades, persists, and undoes a card', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final root = await Directory.systemTemp.createTemp('anki-core-reviewer-');
    late _FailAfterCoreOperationTransport observedTemplates;
    final runtime = CollectionRuntime(
      locationForProfile: (profileId) async =>
          '${root.path}/${profileId.value}/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async {
        final native = await NativeCoreBackendTransport.open(
          initRequest: BackendInit().writeToBuffer(),
        );
        return observedTemplates = _FailAfterCoreOperationTransport(native);
      },
      openCoreCollectionForProfile: (_, backend, location) async {
        final profileDirectory = Directory(File(location).parent.path);
        final mediaDirectory = Directory('${profileDirectory.path}/media');
        await mediaDirectory.create(recursive: true);
        await backend.openCollection(
          collectionPath: location,
          mediaFolderPath: mediaDirectory.path,
          mediaDbPath: '${profileDirectory.path}/media.db',
        );
      },
    );
    ReviewerSessionController? session;
    try {
      await runtime.openCore(ProfileId.defaultId);
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            runtime.coreBackend!.runServiceMethod(serviceId, methodId, request),
      );
      final preferences = await services.getPreferences();
      preferences.reviewing.timeLimitSecs = 1;
      await services.setPreferences(preferences);
      final defaults = await services.defaultsForAdding();
      final cardIds = <Int64>[];
      for (final text in [
        'Core reviewer first',
        'Core reviewer next',
        'Core reviewer buried',
        'Core reviewer final',
      ]) {
        final note = await services.newNote(defaults.notetypeId);
        note.fields[0] = text;
        final added = await services.addNote(
          notes.AddNoteRequest(note: note, deckId: defaults.deckId),
        );
        cardIds.addAll((await services.cardsOfNote(added.noteId)).cids);
      }
      expect(cardIds, hasLength(4));

      await checkOverlappingSearch(runtime, 'cid:${cardIds.first}');
      final samples = CollectionCardBrowserController(runtime);
      final rows = [BrowserRowId.bigInt(BigInt.parse(cardIds.first.toString()))];
      Future<List<dynamic>> logs(Int64 id) async => jsonDecode(utf8.decode(
        await _db(runtime.coreBackend!, jsonEncode({
          'kind':'query', 'sql':'select ease,time from revlog where cid=? and ease>0 order by id',
          'args':[id.toInt()], 'first_row_only':false,
        })),
      )) as List<dynamic>;
      for (final review in [false, true]) {
        if (review) {
          await (await samples.previewBatch(rows, BrowserBatchKind.due, '10', '')).apply();
        }
        for (var rating = 0; rating < 4; rating++) {
          final before = await services.getCard(cardIds.first);
          await (await samples.previewBatch(rows, BrowserBatchKind.grade, '$rating', '')).apply();
          final card = await services.getCard(cardIds.first);
          // Core fuzz depends on card ID. Compare the same interval bands
          // and exact ease factors in the SQLite fixture.
          if (review) {
            expect(card.easeFactor, [2300, 2350, 2500, 2650][rating]);
            expect(card.interval, inInclusiveRange(
              [1, 10, 21, 28][rating], [1, 14, 29, 37][rating],
            ));
          } else if (rating == 3) {
            expect(card.interval, inInclusiveRange(3, 5));
          } else {
            expect(card.ctype, 1);
          }
          final stats = (await services.getDeck(defaults.deckId)).common;
          expect(review ? stats.reviewStudied : stats.newStudied, 1);
          expect(await logs(cardIds.first), [[rating+1,0]]);
          await samples.undoLastCollectionOperation();
          expect(await logs(cardIds.first), isEmpty);
          expect(await services.getCard(cardIds.first), before);
          final restored = (await services.getDeck(defaults.deckId)).common;
          expect(review ? restored.reviewStudied : restored.newStudied, 0);
        }
        if (review) await samples.undoLastCollectionOperation();
      }

      final staleReview = await samples.prepareReviewChange(
        cardIds.first,
        delete: false,
        current: () => true,
        onCommitted: (_) => fail('Unexpected SQLite commit'),
      );
      final intervening = await samples.previewBatch(
        [BrowserRowId.bigInt(BigInt.parse(cardIds.first.toString()))],
        BrowserBatchKind.due,
        '7',
        '',
      );
      final pending = intervening.apply();
      await pending;
      await expectLater(staleReview.apply(5), throwsStateError);
      expect((await services.getCard(cardIds.first)).interval, 7);
      final scheduled = await services.getCard(cardIds.first);
      final reset = await samples.prepareReviewChange(
        scheduled.id,
        delete: false,
        reset: true,
        current: () => true,
        onCommitted: (_) => fail('Unexpected SQLite commit'),
      );
      await reset.apply(0);
      final fresh = await services.getCard(scheduled.id);
      expect(fresh.queue, 0);
      expect(fresh.interval, 0);
      await samples.undoLastCollectionOperation();
      expect(await services.getCard(scheduled.id), scheduled);
      await samples.undoLastCollectionOperation();

      for (final delete in [false, true]) {
        final before = await services.getCard(cardIds.first);
        final change = await samples.prepareReviewChange(
          before.id,
          delete: delete,
          current: () => true,
          onCommitted: (_) => fail('Unexpected SQLite commit'),
        );
        expect(change.affected, {before.id});
        await change.apply(5);
        if (delete) {
          expect((await services.cardsOfNote(before.noteId)).cids, isEmpty);
        } else {
          expect((await services.getCard(before.id)).interval, 5);
        }
        await samples.undoLastCollectionOperation();
        expect(await services.getCard(before.id), before);
      }

      final repository = CollectionDeckPickerRepository(runtime);
      final deck = DeckPickerDeck(
        id: defaults.deckId.toInt(),
        name: (await services.getDeck(defaults.deckId)).name,
        exactId: defaults.deckId,
      );
      final originalOptions = await repository.loadDeckOptions(deck);
      Future<void> steps(List<double> learn, List<double> relearn) =>
          repository.saveDeckOptions(
            deck,
            newPerDay: originalOptions.newPerDay,
            reviewsPerDay: originalOptions.reviewsPerDay,
            autoAdvance: originalOptions.autoAdvance,
            learnSteps: learn,
            relearnSteps: relearn,
          );
      await steps([1440], [1440]);
      for (final relearn in [false, true]) {
        Future<void> apply(BrowserBatchKind kind, int value) async =>
            (await samples.previewBatch(rows, kind, '$value', '')).apply();
        if (relearn) await apply(BrowserBatchKind.due, 10);
        await apply(BrowserBatchKind.grade, 0);
        final interday = await services.getCard(cardIds.first);
        final today = (await services.schedulerTimingToday()).daysElapsed;
        expect(interday.queue, 3);
        expect(interday.due, today + 1);
        expect(interday.ctype, relearn ? 3 : 1);
        await apply(BrowserBatchKind.grade, 3);
        final graduated = await services.getCard(cardIds.first);
        expect(graduated.queue, 2);
        expect(graduated.due, today + graduated.interval);
        expect(graduated.interval, relearn ? 2 : inInclusiveRange(3, 5));
        final studied = (await services.getDeck(defaults.deckId)).common;
        expect(studied.newStudied, relearn ? 0 : 1);
        expect(studied.reviewStudied, relearn ? 2 : 1);
        expect(await logs(cardIds.first), [[1, 0], [4, 0]]);
        await samples.undoLastCollectionOperation();
        expect(await services.getCard(cardIds.first), interday);
        await samples.redoLastCollectionOperation();
        expect(await services.getCard(cardIds.first), graduated);
        await samples.undoLastCollectionOperation();
        await samples.undoLastCollectionOperation();
        if (relearn) await samples.undoLastCollectionOperation();
      }
      await samples.undoLastCollectionOperation();
      await repository.selectStudyDeck(deck);
      session = repository.createReviewSession(deck);
      await session.start();
      expect(
        session.current?.schedulingSnapshot,
        cardIds.first,
        reason: 'phase=${session.phase}, error=${session.error}',
      );
      expect(
        session.current?.card.questionHtml,
        contains('Core reviewer first'),
      );
      await session.setFlag(PreviewerFlag.red);
      expect(
        (await services.getCard(cardIds.first)).flags,
        PreviewerFlag.red.code,
      );
      await session.toggleMark();
      final firstNote = await services.getNote(
        (await services.getCard(cardIds.first)).noteId,
      );
      expect(firstNote.tags, contains('marked'));
      await Future<void>.delayed(const Duration(milliseconds: 2100));
      await session.showAnswer();
      await session.answerCard(ReviewRating.easy);

      final gradedCard = await services.getCard(cardIds.first);
      expect(gradedCard.queue, isNot(0));
      expect((await services.getUndoStatus()).undo, isNotEmpty);
      expect(session.phase, ReviewSessionPhase.timeboxReached);
      expect(session.timeboxReached?.secs, 1);

      await session.continueAfterTimebox();
      expect(session.current?.schedulingSnapshot, cardIds[1]);

      await session.suspendNote();
      expect((await services.getCard(cardIds[1])).queue, -1);
      expect(session.current?.schedulingSnapshot, cardIds[2]);
      await session.buryCard();
      expect((await services.getCard(cardIds[2])).queue, -3);
      expect(session.current?.schedulingSnapshot, cardIds[3]);

      await session.showAnswer();
      await session.answerCard(ReviewRating.easy);
      expect(session.phase, ReviewSessionPhase.finished);

      await session.undo();
      expect((await services.getCard(cardIds[3])).queue, 0);
      expect(session.current, isNotNull);
      expect((await services.getUndoStatus()).redo, isNotEmpty);

      await session.redo();
      expect((await services.getCard(cardIds[3])).queue, isNot(0));
      Future<List<dynamic>> history() async => jsonDecode(
        utf8.decode(
          await _db(
            runtime.coreBackend!,
            jsonEncode({
              'kind': 'query',
              'sql': 'select * from revlog where cid = ? order by id',
              'args': [cardIds.first.toInt()],
              'first_row_only': false,
            }),
          ),
        ),
      ) as List<dynamic>;
      final priorHistory = await history();
      expect(priorHistory, isNotEmpty);
      // Move the graded card to the reverse template, preserving its identity.
      final editor = CollectionCardBrowserController(runtime);
      final selected=[BrowserRowId.bigInt(BigInt.parse(cardIds.first.toString()))];
      final destination = await services.newDeck();
      destination.name = 'Batch move test';
      final destinationId = (await services.addDeck(destination)).id;
      final move = await editor.previewBatch(selected,BrowserBatchKind.move,destinationId.toString(),'');
      expect(move.cards,1);
      expect(move.notes,1);
      await move.apply();
      expect((await services.getCard(cardIds.first)).deckId,destinationId);
      final noop = await editor.previewBatch(selected,BrowserBatchKind.move,destinationId.toString(),'');
      expect((noop.cards,noop.notes),(0,0));
      await expectLater(noop.apply(),throwsStateError);
      await expectLater(move.apply(),throwsStateError);
      await editor.undoLastCollectionOperation();
      for(final action in [BrowserBatchKind.addTag,BrowserBatchKind.removeTag]) {
        await (await editor.previewBatch(selected,action,'testBatch','')).apply();
        expect((await services.getNote(firstNote.id)).tags.contains('testBatch'),action==BrowserBatchKind.addTag);
      }
      final absent = await editor.previewBatch(selected,BrowserBatchKind.removeTag,'testbatch','');
      expect((absent.cards,absent.notes),(0,0));
      final bulkReset = await editor.previewBatch(selected,BrowserBatchKind.reset,'reset','');
      await bulkReset.apply();
      expect((await services.getCard(cardIds.first)).ctype,0);
      await (await editor.previewBatch(selected,BrowserBatchKind.reorder,'777','')).apply();
      expect((await services.getCard(cardIds.first)).due,777);
      final unchanged = await editor.previewBatch(selected,BrowserBatchKind.reorder,'777','');
      expect((unchanged.cards,unchanged.notes),(0,0));
      await expectLater(unchanged.apply(),throwsStateError);
      await editor.undoLastCollectionOperation();
      await editor.undoLastCollectionOperation();
      expect(await history(),priorHistory);
 final replace=await editor.previewBatch(selected,BrowserBatchKind.replace,'Core reviewer','Updated');
 expect(replace.notes,1);
 await replace.apply();
 expect((await services.getNote(firstNote.id)).fields.first,startsWith('Updated'));
 await editor.undoLastCollectionOperation();
 final due=await editor.previewBatch(selected,BrowserBatchKind.due,'9','');
 final oldDue=(await services.getCard(cardIds.first)).due;
 await due.apply();
 expect((await services.getCard(cardIds.first)).due,isNot(oldDue));
 await editor.undoLastCollectionOperation();
 expect((await services.getCard(cardIds.first)).due,oldDue);
 final grade=await editor.previewBatch(selected,BrowserBatchKind.grade,'2','');
 await grade.apply();
 expect((await history()).length,priorHistory.length+1);
 await editor.undoLastCollectionOperation();
 expect(await history(),priorHistory);
       final target = (await services.getNotetypeNames()).entries.firstWhere(
        (item) => item.name == 'Basic (and reversed card)',
      );
      final info = await editor.prepareConversion(firstNote.id, target.id);
      expect(info.input.newTemplates, [0, -1]);
      final mapping = info.input;
      mapping.newFields.setAll(0, [1, 0]);
      mapping.newTemplates.setAll(0, [-1, 0]);
      await editor.changeExistingNoteType(
        noteId: firstNote.id,
        newNotetypeId: target.id,
        fields: ['question', 'answer'],
        tags: firstNote.tags,
        mapping: mapping,
      );
      expect((await services.getNote(firstNote.id)).fields, [
        'answer',
        'question',
      ]);
      final retained = await services.getCard(cardIds.first);
      expect(retained.reps, gradedCard.reps);
      expect(retained.templateIdx, 1);
      expect(await history(), priorHistory);
      final original = await editor.loadNotetypeTemplates(target.id);
      final draft = original.copyWith(
        styling: 'body { color: red; }',
        templates: [
          original.templates.first.copyWith(
            question: '<b>{{Front}}</b>',
            answer: '{{FrontSide}}<i>{{Back}}</i>',
          ),
          ...original.templates.skip(1),
        ],
      );
      final preview = await editor.previewNotetypeTemplate(draft, 0);
      expect(preview.question, contains('<b>answer</b>'));
      expect(preview.answer, contains('<b>answer</b>'));
      expect(preview.answer, contains('<i>question</i>'));
      expect(preview.styling, draft.styling);
      final clozeId = (await services.getNotetypeNames()).entries
          .firstWhere((entry) => entry.name == 'Cloze')
          .id;
      final clozeNote = await services.newNote(clozeId);
      clozeNote.fields[0] = r'Sample {{c2::hidden {{c3::nested}}}} \(x+1\)';
      final insertedCloze=await services.addNote(
        notes.AddNoteRequest(note: clozeNote, deckId: defaults.deckId),
      );
      final clozePreview = await editor.previewNotetypeTemplate(
        await editor.loadNotetypeTemplates(clozeId),
        0,
      );
      final clozeCard=(await services.cardsOfNote(insertedCloze.noteId)).cids.first;
      final study=await services.renderExistingCard(rendering.RenderExistingCardRequest(cardId:clozeCard));
      String flatten(Iterable<rendering.RenderedTemplateNode> nodes)=>nodes.map((n)=>n.hasText()?n.text:n.replacement.currentText).join();
      for(final pair in [(clozePreview.question,clozePreview.answer),(flatten(study.questionNodes),flatten(study.answerNodes))]){
        expect(pair.$1,contains('x+1'));
        expect(html_parser.parseFragment(pair.$1).text,isNot(contains('hidden')));
        expect(html_parser.parseFragment(pair.$2).text,contains('hidden'));
      }
      expect(clozePreview.question, contains('Sample'));
      expect(clozePreview.answer, contains('hidden'));
      final clozeDraft = await editor.loadNotetypeTemplates(clozeId);
      await expectLater(
        editor.previewNotetypeTemplate(
          clozeDraft.copyWith(
            templates: [
              clozeDraft.templates.first.copyWith(
                question: "{{cloze:Text}}{{c1}}",
              ),
            ],
          ),
          0,
        ),
        throwsA(isA<SampleTemplateIssue>()),
      );
      expect(
        (await editor.loadNotetypeTemplates(target.id)).hasSameValues(original),
        isTrue,
      );
      await editor.saveNotetypeTemplates(original.copyWith(templates:[
        original.templates.first.copyWith(deck: defaults.deckId,browserQ:"{{Front}} browse",browserA:"{{Back}} browse"),
        ...original.templates.skip(1),
      ]));
      final updatesBeforeStale = observedTemplates.notetypeUpdateCalls;
      await expectLater(
        editor.saveNotetypeTemplates(original.copyWith(templates:[
          original.templates.first.copyWith(deck: defaults.deckId,browserQ:"{{Front}} browse",browserA:"{{Back}} again"),
          ...original.templates.skip(1),
        ])),
        throwsStateError,
      );
      expect(observedTemplates.notetypeUpdateCalls, updatesBeforeStale);
      final freshTemplate = await editor.loadNotetypeTemplates(target.id);
      await editor.saveNotetypeTemplates(freshTemplate.copyWith(templates:[
        freshTemplate.templates.first.copyWith(deck: defaults.deckId,browserQ:"{{Front}} browse",browserA:"{{Back}} again"),
        ...freshTemplate.templates.skip(1),
      ]));
      expect(observedTemplates.notetypeUpdateCalls, updatesBeforeStale + 1);
      final overrides = (await editor.loadNotetypeTemplates(target.id)).templates.first;
      expect(overrides.deck,defaults.deckId);
      expect(overrides.browserQ,"{{Front}} browse");
      expect(overrides.browserA,"{{Back}} again");
      final priorOrder=await editor.loadNotetypeTemplates(target.id);
      await editor.saveNotetypeTemplates(priorOrder.copyWith(templates:priorOrder.templates.reversed.toList()));
      final reordered=await editor.loadNotetypeTemplates(target.id);
      expect(reordered.templates.first.name,priorOrder.templates.last.name);
      expect((await services.getCard(cardIds.first)).templateIdx,0);
      final newPreview=await editor.previewNotetypeTemplate(reordered,0);
      final newStudy=await services.renderExistingCard(rendering.RenderExistingCardRequest(cardId:cardIds.first));
      expect(newPreview.question,flatten(newStudy.questionNodes));
      expect(newPreview.answer,contains('answer'));
      expect(coreStudySides(newStudy.questionNodes,newStudy.answerNodes).answer,newPreview.answer);
      await editor.saveNotetypeTemplates(reordered.copyWith(templates:reordered.templates.reversed.toList()));
      final persisted = <Int64, int>{};
      for (var rating = 0; rating < 4; rating++) {
        final note = await services.newNote(defaults.notetypeId);
        note.fields[0] = 'Persist grade $rating';
        final added = await services.addNote(notes.AddNoteRequest(note: note, deckId: defaults.deckId));
        final id = (await services.cardsOfNote(added.noteId)).cids.first;
        persisted[id] = rating;
        await (await samples.previewBatch([BrowserRowId.bigInt(BigInt.parse(id.toString()))], BrowserBatchKind.grade, '$rating', '')).apply();
      }
      await steps([1440], [1440]);
      final extra = await services.newNote(defaults.notetypeId);
      extra.fields[0] = 'Persist interday step';
      final added = await services.addNote(notes.AddNoteRequest(
        note: extra, deckId: defaults.deckId,
      ));
      final id = (await services.cardsOfNote(added.noteId)).cids.single;
      extra.fields[0] = 'Relearn after lapse';
      final second = await services.addNote(notes.AddNoteRequest(
        note: extra, deckId: defaults.deckId,
      ));
      final lapse = (await services.cardsOfNote(second.noteId)).cids.single;
      final pair=[for(final cid in [id,lapse])BrowserRowId.bigInt(BigInt.parse(cid.toString()))];
      final initialPositions=[for(final cid in [id,lapse])(await services.getCard(cid)).due];
      final staleMove=await samples.previewBatch(pair,BrowserBatchKind.move,destinationId.toString(),'');
      await (await samples.previewBatch([pair.last],BrowserBatchKind.reorder,'900','')).apply();
      await expectLater(staleMove.apply(),throwsStateError);
      await expectLater(staleMove.apply(),throwsStateError);
      for(final cid in [id,lapse]){
        expect((await services.getCard(cid)).deckId,defaults.deckId);
      }
      await samples.undoLastCollectionOperation();
      final retry=await samples.previewBatch(pair,BrowserBatchKind.move,destinationId.toString(),'');
      expect((retry.cards,retry.notes),(2,2));
      await retry.apply();
      for(final cid in [id,lapse]){
        expect((await services.getCard(cid)).deckId,destinationId);
      }
      await samples.undoLastCollectionOperation();
      await runtime.close();
      // Seed a retained history row without a live card and reviews on both
      // sides of the graph range. Run with TZ=America/New_York for DST.
      final fixture = sqlite.sqlite3.open(
        '${root.path}/${ProfileId.defaultId.value}/collection.anki2',
      );
      try {
        final now = DateTime.now();
        final today = now.hour < 4 ? now.day - 1 : now.day;
        final year = now.month > 3 ? now.year : now.year - 1;
        final march = DateTime(year, 3, 8);
        final sunday = 8 + (7 - march.weekday) % 7;
        for (final (date, card) in [
          (DateTime(now.year, now.month, today, 4), 99999999),
          (DateTime(now.year, now.month, today - 31, 12), id.toInt()),
          (DateTime(now.year, now.month, today - 32, 12), id.toInt()),
          for (final day in [sunday - 1, sunday])
            for (final hour in [3, 4])
              (DateTime(year, 3, day, hour, 30), id.toInt()),
        ]) {
          fixture.execute(
            'INSERT INTO revlog(id,cid,usn,ease,ivl,lastIvl,factor,time,type) '
            'VALUES(?,?,-1,3,25,21,2500,1200,1)',
            [date.millisecondsSinceEpoch, card],
          );
        }
      } finally {
        fixture.close();
      }
      final copy = await File(
        '${root.path}/${ProfileId.defaultId.value}/collection.anki2',
      ).copy('${root.path}/mirror.anki2');
      await runtime.openCore(ProfileId.defaultId);
      for(final item in [id,lapse].indexed){
        final restored=await services.getCard(item.$2);
        expect(restored.deckId,defaults.deckId);
        expect(restored.due,initialPositions[item.$1]);
        expect(restored.reps,0);
      }
      late sqlite.Database db;
      final mirror = CollectionRuntime(
        locationForProfile: (_) async => copy.path,
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => db = sqlite.sqlite3.open(path),
        ),
      );
      Future<void> openMirror() => mirror.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      try {
        await openMirror();
        for (final (search, period) in [('', 31), ('Persist', 31), ('', 500), ('', 0)]) {
          final core = await CollectionStatisticsMediaProvider(runtime)
              .loadStatisticsReport(search: search, days: period);
          final local = await CollectionStatisticsMediaProvider(mirror)
              .loadStatisticsReport(search: search, days: period);
          expect(local.cardCounts, core.cardCounts, reason: search);
          expect(local.today, core.today, reason: search);
          expect(local.reviews, core.reviews, reason: search);
          expect(local.trueRetention, core.trueRetention, reason: search);
        }
        final browser = CollectionCardBrowserController(mirror);
        Future<void> compare(Int64 cid) async {
          final saved = await services.getCard(cid);
          final other = (await mirror.storage!.getCard(cid))!.toProto();
          expect(other.queue, saved.queue);
          expect(other.ctype, saved.ctype);
          expect(other.due, saved.due);
          expect(other.interval, saved.interval);
          final daily = mirror.storage!.decks.getDeck(defaults.deckId)!.common;
          final counts = (await services.getDeck(defaults.deckId)).common;
          expect(daily.newStudied, counts.newStudied);
          expect(daily.reviewStudied, counts.reviewStudied);
          const query = 'select ease,time,type,ivl,lastIvl from revlog '
              'where cid=? order by id';
          final nativeLogs = jsonDecode(utf8.decode(
            await _db(runtime.coreBackend!, jsonEncode({
              'kind': 'query', 'sql': query,
              'args': [cid.toInt()], 'first_row_only': false,
            })),
          ));
          expect(db.select(query, [cid.toInt()]).map((row) => row.values.toList()),
              nativeLogs);

        }
        for (final cid in [id, lapse]) {
          final selection = [BrowserRowId.bigInt(BigInt.parse(cid.toString()))];
          for (final controller in [samples, browser]) {
            if (cid == lapse) {
              await (await controller.previewBatch(
                selection, BrowserBatchKind.due, '10', '',
              )).apply();
            }
            await (await controller.previewBatch(
              selection, BrowserBatchKind.grade, '0', '',
            )).apply();
          }
          expect((await services.getCard(cid)).queue, 3);
          await compare(cid);
          await samples.undoLastCollectionOperation();
          await browser.undoLastCollectionOperation();
          await compare(cid);
          await samples.redoLastCollectionOperation();
          await browser.redoLastCollectionOperation();
          await compare(cid);
          // Good graduates the single step at the one-day minimum, outside
          // the randomized Easy band. Compare the exact due day and interval.
          for (final controller in [samples, browser]) {
            await (await controller.previewBatch(
              selection, BrowserBatchKind.grade, '2', '',
            )).apply();
          }
          expect((await services.getCard(cid)).queue, 2);
          await compare(cid);
          await samples.undoLastCollectionOperation();
          await browser.undoLastCollectionOperation();
          await compare(cid);
          await samples.redoLastCollectionOperation();
          await browser.redoLastCollectionOperation();
          await compare(cid);
        }
        await mirror.close();
        await runtime.close();
        await runtime.openCore(ProfileId.defaultId);
        await openMirror();
        await compare(id);
        await compare(lapse);
      } finally {
        await mirror.close();
      }
      for (final entry in persisted.entries) {
        expect((await services.getCard(entry.key)).reps, 1);
        expect(await logs(entry.key), [[entry.value+1,0]]);
      }
    } finally {
      session?.dispose();
      await runtime.close();
      await root.delete(recursive: true);
    }
  });

  test(
    'Core Reviewer advances past one-card queue reads and resumes history',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final root = await Directory.systemTemp.createTemp(
        'anki-core-review-head-',
      );
      _FailAfterCoreOperationTransport? faultingBackend;
      final runtime = CollectionRuntime(
        locationForProfile: (profileId) async =>
            '${root.path}/${profileId.value}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async {
          final native = await NativeCoreBackendTransport.open(
            initRequest: BackendInit().writeToBuffer(),
          );
          return faultingBackend = _FailAfterCoreOperationTransport(native);
        },
        openCoreCollectionForProfile: (_, backend, location) async {
          final profileDirectory = Directory(File(location).parent.path);
          final mediaDirectory = Directory('${profileDirectory.path}/media');
          await mediaDirectory.create(recursive: true);
          await backend.openCollection(
            collectionPath: location,
            mediaFolderPath: mediaDirectory.path,
            mediaDbPath: '${profileDirectory.path}/media.db',
          );
        },
      );
      ReviewerSessionController? session;
      try {
        await runtime.openCore(ProfileId.defaultId);
        final services = CoreCollectionServices(
          (serviceId, methodId, request) => runtime.coreBackend!
              .runServiceMethod(serviceId, methodId, request),
        );
        final preferences = await services.getPreferences();
        preferences.reviewing.timeLimitSecs = 0;
        await services.setPreferences(preferences);
        final defaults = await services.defaultsForAdding();
        final cardIds = <Int64>[];
        for (final text in [
          'Core head first',
          'Core head second',
          'Core head suspended',
          'Core head buried',
          'Core head final',
        ]) {
          final note = await services.newNote(defaults.notetypeId);
          note.fields[0] = text;
          final added = await services.addNote(
            notes.AddNoteRequest(note: note, deckId: defaults.deckId),
          );
          cardIds.addAll((await services.cardsOfNote(added.noteId)).cids);
        }
        expect(cardIds, hasLength(5));

        final repository = CollectionDeckPickerRepository(runtime);
        final deck = DeckPickerDeck(
          id: defaults.deckId.toInt(),
          name: (await services.getDeck(defaults.deckId)).name,
          exactId: defaults.deckId,
        );
        await repository.selectStudyDeck(deck);
        session = repository.createReviewSession(deck);
        await session.start();
        expect(session.current?.schedulingSnapshot, cardIds[0]);
        expect(session.current?.counts.newCount, 5);

        faultingBackend!.failNextSetFlagResponse = true;
        await session.setFlag(PreviewerFlag.blue);
        expect(session.error, isNotNull);
        expect(
          (await services.getCard(cardIds[0])).flags,
          PreviewerFlag.blue.code,
        );
        await session.retry();
        expect(session.error, isNull);
        expect(faultingBackend!.setFlagCalls, 1);

        faultingBackend!.failNextNoteFinalizationResponse = true;
        await session.toggleMark();
        expect(session.error, isNotNull);
        final firstNoteId = (await services.getCard(cardIds[0])).noteId;
        expect((await services.getNote(firstNoteId)).tags, contains('marked'));
        await session.retry();
        expect(session.error, isNull);
        expect(faultingBackend!.noteFinalizationCalls, 1);

        await session.showAnswer();
        faultingBackend!.failNextAnswerResponseAfterCommit = true;
        await session.answerCard(ReviewRating.easy);
        expect(session.error, isNotNull);
        expect((await services.getCard(cardIds[0])).reps, 1);
        await session.retry();
        expect(session.current?.schedulingSnapshot, cardIds[1]);
        expect(session.current?.counts.newCount, 4);
        expect((await services.getCard(cardIds[0])).reps, 1);
        expect(faultingBackend!.answerCalls, 1);

        await session.undo();
        expect(session.current?.schedulingSnapshot, cardIds[1]);
        expect((await services.getCard(cardIds[0])).queue, 0);
        expect(session.current?.counts.newCount, 5);
        await session.redo();
        expect(session.current?.schedulingSnapshot, cardIds[1]);
        expect((await services.getCard(cardIds[0])).queue, isNot(0));
        expect(session.current?.counts.newCount, 4);

        await session.showAnswer();
        faultingBackend!.failNextAnswerBeforeDispatch = true;
        await session.answerCard(ReviewRating.easy);
        expect(session.error, isNotNull);
        expect((await services.getCard(cardIds[1])).reps, 0);
        faultingBackend!.failNextQueuedCardsResponse = true;
        await session.retry();
        expect(session.phase, ReviewSessionPhase.loading);
        expect((await services.getCard(cardIds[1])).reps, 1);
        expect(faultingBackend!.answerCalls, 2);
        await session.retry();
        expect(session.current?.schedulingSnapshot, cardIds[2]);
        expect(faultingBackend!.answerCalls, 2);

        await session.suspendNote();
        expect((await services.getCard(cardIds[2])).queue, -1);
        expect(session.current?.schedulingSnapshot, cardIds[3]);
        await session.buryCard();
        expect((await services.getCard(cardIds[3])).queue, -3);
        expect(session.current?.schedulingSnapshot, cardIds[4]);
        await session.showAnswer();
        faultingBackend!.failNextAnswerResponseAfterCommit = true;
        await session.answerCard(ReviewRating.easy);
        expect(session.error, isNotNull);
        expect((await services.getCard(cardIds[4])).reps, 1);
        await session.retry();
        expect(session.phase, ReviewSessionPhase.finished);
        expect((await services.getCard(cardIds[4])).reps, 1);
        expect(faultingBackend!.answerCalls, 3);

        await session.undo();
        expect(session.current?.schedulingSnapshot, cardIds[4]);
        expect((await services.getCard(cardIds[4])).queue, 0);
        await session.redo();
        expect(session.phase, ReviewSessionPhase.finished);
        expect((await services.getCard(cardIds[4])).queue, isNot(0));

        final filtered = await services.addOrUpdateFilteredDeck(
          decks.FilteredDeckForUpdate(
            name: 'Lost response Preview',
            config: decks.Deck_Filtered(
              reschedule: false,
              searchTerms: [
                decks.Deck_Filtered_SearchTerm(
                  search: 'cid:${cardIds[4]}',
                  limit: 1,
                ),
              ],
            ),
          ),
        );
        final previewDeck = DeckPickerDeck(
          id: filtered.id.toInt(),
          exactId: filtered.id,
          name: 'Lost response Preview',
        );
        await repository.selectStudyDeck(previewDeck);
        final preview = repository.createReviewSession(previewDeck);
        try {
          await preview.start();
          expect(preview.current?.schedulingSnapshot, cardIds[4]);
          await preview.showAnswer();
          faultingBackend!.failNextAnswerResponseAfterCommit = true;
          await preview.answerCard(ReviewRating.easy);
          expect(preview.error, isNotNull);
          expect((await services.getCard(cardIds[4])).reps, 1);
          await preview.retry();
          expect(preview.error, isNull);
          expect(preview.phase, ReviewSessionPhase.finished);
          expect(faultingBackend!.answerCalls, 4);
        } finally {
          preview.dispose();
        }
      } finally {
        session?.dispose();
        await runtime.close();
        await root.delete(recursive: true);
      }
    },
  );

  testWidgets('Reviewer retry does not replay a committed native rating', (
    tester,
  ) async {
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    Directory? root;
    final profile = ProfileId.defaultId;
    late _FailAfterCoreOperationTransport faultingBackend;
    late CollectionRuntime runtime;
    var originalStarted = false;
    var originalClosed = false;
    var originalReadPending = false;
    Future<bool>? originalClose;
    var freshOwnerMayBeOpen = false;
    var readOnlyProbeMayBeOpen = false;
    final questions = <Int64, String>{};
    final cardsBefore = <Int64, cards.Card>{};

    String collectionPath() => '${root!.path}/collection.anki2';
    CollectionRuntime createRuntime({required bool inject}) => CollectionRuntime(
      locationForProfile: (_) async => collectionPath(),
      coreOwnsCollection: true,
      createCoreBackend: (_) async {
        final native = await NativeCoreBackendTransport.open(
          initRequest: BackendInit().writeToBuffer(),
        );
        return inject
            ? (faultingBackend = _FailAfterCoreOperationTransport(native))
            : native;
      },
      openCoreCollectionForProfile: (_, backend, location) async {
        final media = Directory('${root!.path}/media');
        await media.create(recursive: true);
        await backend.openCollection(
          collectionPath: location,
          mediaFolderPath: media.path,
          mediaDbPath: '${root!.path}/media.db',
        );
      },
    );
    CoreCollectionServices servicesFor(CollectionRuntime owner) =>
        CoreCollectionServices(
          (serviceId, methodId, request) => owner.coreBackend!
              .runServiceMethod(serviceId, methodId, request),
        );
    Future<void> pumpUntil(Finder finder) async {
      for (var i = 0; i < 120 && finder.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(finder, findsOneWidget);
    }

    Future<T> awaitPumped<T>(
      String stage,
      Future<T> Function() start,
    ) async {
      late T result;
      Object? operationError;
      StackTrace? operationStack;
      var completed = false;
      // Start and observe the owner operation in the widget's zone. Its
      // transport tail may have been created by an earlier widget callback.
      unawaited(
        Future<T>.sync(start).then<void>(
          (value) {
            result = value;
            completed = true;
          },
          onError: (Object error, StackTrace stackTrace) {
            operationError = error;
            operationStack = stackTrace;
            completed = true;
          },
        ),
      );
      await tester.pump();
      for (var i = 0; i < 120 && !completed; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      if (!completed) throw TimeoutException('Reviewer retry: $stage');
      final error = operationError;
      if (error != null) Error.throwWithStackTrace(error, operationStack!);
      return result;
    }

    Future<bool> closeOriginal() => originalClose ??= () async {
      await runtime.close();
      originalClosed = true;
      return true;
    }();

    try {
      late DeckPickerDeck deck;
      late CollectionDeckPickerRepository repository;
      debugPrint('reviewer retry checkpoint: native fixture start');
      final initialized = await tester.runAsync(() async {
        root = await Directory.systemTemp.createTemp('anki-core-review-retry-');
        // Seed the runtime queues in the real async zone, not widget FakeAsync.
        runtime = createRuntime(inject: true);
        originalStarted = true;
        await runtime.openCore(profile);
        debugPrint('reviewer retry checkpoint: original Core opened');
        final services = servicesFor(runtime);
        final preferences = await services.getPreferences();
        preferences.reviewing.timeLimitSecs = 0;
        await services.setPreferences(preferences);
        final defaults = await services.defaultsForAdding();
        for (final front in ['Retry fixture alpha', 'Retry fixture beta']) {
          final note = await services.newNote(defaults.notetypeId);
          note.fields[0] = front;
          note.fields[1] = '$front answer';
          final saved = await services.addNote(
            notes.AddNoteRequest(note: note, deckId: defaults.deckId),
          );
          final id = (await services.cardsOfNote(saved.noteId)).cids.single;
          questions[id] = front;
          cardsBefore[id] = await services.getCard(id);
        }
        expect(questions, hasLength(2));
        deck = DeckPickerDeck(
          id: defaults.deckId.toInt(),
          exactId: defaults.deckId,
          name: (await services.getDeck(defaults.deckId)).name,
        );
        repository = CollectionDeckPickerRepository(runtime);
        await repository.selectStudyDeck(deck);
        return true;
      });
      expect(initialized, isTrue);
      debugPrint('reviewer retry checkpoint: fixture ready');
      final session = repository.createReviewSession(deck);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReviewerScreen(controller: session),
        ),
      );
      final strings = AppLocalizations.of(
        tester.element(find.byType(ReviewerScreen)),
      )!;
      final show = find.ancestor(
        of: find.text(strings.reviewerShowAnswer),
        matching: find.byType(FilledButton),
      );
      await pumpUntil(show);
      final first = session.current!.schedulingSnapshot;
      final next = questions.keys.singleWhere((id) => id != first);
      expect(find.text(questions[first]!), findsOneWidget);
      await tester.ensureVisible(show);
      await tester.tap(show);
      final easy = find.byKey(const ValueKey('review-rating-easy'));
      await pumpUntil(easy);
      faultingBackend.failNextAnswerResponseAfterCommit = true;
      await tester.ensureVisible(easy);
      await tester.tap(easy);

      final banner = find.ancestor(
        of: find.text(strings.reviewerActionFailed),
        matching: find.byType(MaterialBanner),
      );
      final retry = find.descendant(
        of: banner,
        matching: find.widgetWithText(TextButton, strings.tryAgain),
      );
      await pumpUntil(retry);
      expect(session.current?.schedulingSnapshot, first);
      expect(session.phase, ReviewSessionPhase.answer);
      expect(
        find.textContaining('${questions[first]!} answer', findRichText: true),
        findsWidgets,
      );
      expect(
        session.error,
        isA<StateError>().having(
          (error) => error.message,
          'message',
          'injected response loss after answer commit',
        ),
      );
      expect(session.audioError, isNull);
      expect(faultingBackend.failNextAnswerResponseAfterCommit, isFalse);
      expect(faultingBackend.answerCalls, 1);
      debugPrint('reviewer retry checkpoint: lost response rendered');
      final stored = await awaitPumped<({cards.Card first, cards.Card next})>(
        'original commit read',
        () async {
          originalReadPending = true;
          try {
            final services = servicesFor(runtime);
            return (
              first: await services.getCard(first),
              next: await services.getCard(next),
            );
          } finally {
            originalReadPending = false;
          }
        },
      );
      expect(stored.first.reps, cardsBefore[first]!.reps + 1);
      expect(stored.next, cardsBefore[next]);
      await tester.ensureVisible(retry);
      final visibleRetry = retry.hitTestable();
      expect(visibleRetry, findsOneWidget);
      await tester.tap(visibleRetry);
      await pumpUntil(find.text(questions[next]!));
      expect(banner, findsNothing);
      expect(session.current?.schedulingSnapshot, next);
      expect(session.error, isNull);
      expect(faultingBackend.answerCalls, 1);
      debugPrint('reviewer retry checkpoint: retry advanced');

      // The mounted ReviewerScreen owns the session and disposes it on unmount.
      await tester.pumpWidget(const SizedBox.shrink());
      debugPrint('reviewer retry checkpoint: original close start');
      expect(await awaitPumped('original close', closeOriginal), isTrue);
      debugPrint('reviewer retry checkpoint: original Core closed');
      final persisted = await tester.runAsync(() async {
        final reopened = createRuntime(inject: false);
        freshOwnerMayBeOpen = true;
        try {
          await reopened.openCore(profile);
          final services = servicesFor(reopened);
          expect(
            (await services.getCard(first)).reps,
            cardsBefore[first]!.reps + 1,
          );
          expect(await services.getCard(next), cardsBefore[next]);
        } finally {
          await reopened.close();
          freshOwnerMayBeOpen = false;
        }
        debugPrint('reviewer retry checkpoint: fresh Core checked and closed');
        final database = sqlite.sqlite3.open(
          collectionPath(),
          mode: sqlite.OpenMode.readOnly,
        );
        readOnlyProbeMayBeOpen = true;
        try {
          final logs = database.select('SELECT cid, ease FROM revlog');
          expect(logs, hasLength(1));
          expect(logs.single['cid'], first.toInt());
          expect(logs.single['ease'], 4);
        } finally {
          database.close();
          readOnlyProbeMayBeOpen = false;
        }
        return true;
      });
      expect(persisted, isTrue);
      debugPrint(
        'acceptance: Reviewer retry preserved exactly one native rating after reopen',
      );
    } finally {
      try {
        await tester.pumpWidget(const SizedBox.shrink());
        // Do not reissue a pending or failed close, or race an unsettled read.
        if (originalStarted && originalClose == null && !originalReadPending) {
          expect(
            await awaitPumped('original cleanup close', closeOriginal),
            isTrue,
          );
        }
        await tester.runAsync(() async {
          if (root != null &&
              (!originalStarted || originalClosed) &&
              !freshOwnerMayBeOpen &&
              !readOnlyProbeMayBeOpen) {
            await root!.delete(recursive: true);
          }
        });
      } finally {
        SharedPreferencesAsyncPlatform.instance = previousPreferences;
      }
    }
  }, timeout: const Timeout(Duration(minutes: 1)));

  test('native Core Deck Picker RPCs use pinned method indices', () async {
    final root = await Directory.systemTemp.createTemp('anki-core-decks-');
    final runtime = CollectionRuntime(
      locationForProfile: (profileId) async =>
          '${root.path}/${profileId.value}/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) => NativeCoreBackendTransport.open(
        initRequest: BackendInit().writeToBuffer(),
      ),
      openCoreCollectionForProfile: (_, backend, location) async {
        final profileDirectory = Directory(File(location).parent.path);
        final mediaDirectory = Directory('${profileDirectory.path}/media');
        await mediaDirectory.create(recursive: true);
        await backend.openCollection(
          collectionPath: location,
          mediaFolderPath: mediaDirectory.path,
          mediaDbPath: '${profileDirectory.path}/media.db',
        );
      },
    );
    try {
      await runtime.openCore(ProfileId.defaultId);
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            runtime.coreBackend!.runServiceMethod(serviceId, methodId, request),
      );
      final study=StudyPreferences(runtime);
      final oldStudy=await study.load();
      await study.saveAudioButtons(false);
      expect((await services.getPreferences()).reviewing.hideAudioPlayButtons, isTrue);
      expect(await study.readAudioButtons(), isFalse);
      await study.saveAudioButtons(true);
      expect(await study.readAudioButtons(), isTrue);
      await study.save(StudySetting.limit,120);
      await study.save(StudySetting.ahead,300);
      await study.save(StudySetting.rollover,5);
      await study.save(StudySetting.interval,45);
      final updated=await study.load();
      expect(updated[StudySetting.limit],120);
      expect(updated[StudySetting.ahead],300);
      expect(updated[StudySetting.rollover],5);
      expect(updated[StudySetting.interval],45);
      expect(updated[StudySetting.daily],oldStudy[StudySetting.daily]);

      final deck = await services.newDeck();
      deck.name = 'Unit17 RPC Deck';
      final added = await services.addDeck(deck);
      expect(added.id, greaterThan(Int64.ZERO));
      final savedDeck = await services.getDeck(added.id);
      expect(
        (await services.getDeckConfig(savedDeck.normal.configId)).id,
        savedDeck.normal.configId,
      );
      expect(
        (await services.getDeckConfigsForUpdate(added.id)).currentDeck.name,
        'Unit17 RPC Deck',
      );
      expect(
        (await services.schedulerTimingToday()).daysElapsed,
        greaterThanOrEqualTo(0),
      );
      final repository = CollectionDeckPickerRepository(runtime);
      await repository.loadDecks();
      final pickerDeck = DeckPickerDeck(
        id: added.id.toInt(),
        name: 'Unit17 RPC Deck',
        exactId: added.id,
      );
      final initialOptions = await repository.loadDeckOptions(pickerDeck);
      await repository.saveDeckOptions(
        pickerDeck,
        newPerDay: initialOptions.newPerDay + 1,
        reviewsPerDay: initialOptions.reviewsPerDay,
        autoAdvance: initialOptions.autoAdvance,
      );
      expect(
        (await repository.loadDeckOptions(pickerDeck)).newPerDay,
        initialOptions.newPerDay + 1,
      );
      await repository.saveDescription(
        pickerDeck,
        description: 'Core backed description',
        markdownDescription: true,
      );
      final description = await repository.loadDescription(pickerDeck);
      expect(description.description, 'Core backed description');
      expect(description.markdown, isTrue);
      try {
        await repository.saveFsrsHealthCheckEnabled(false);
      } on CoreBackendException catch (error) {
        fail(String.fromCharCodes(error.bytes));
      }
      expect(repository.fsrsHealthCheckEnabled, isFalse);
      await repository.loadDeckOptions(pickerDeck);
      expect(repository.fsrsHealthCheckEnabled, isFalse);
      await repository.saveFsrsHealthCheckEnabled(true);
      await services.renameDeck(added.id, 'Unit17 RPC Deck Renamed');
      expect(
        (await services.getDeck(added.id)).name,
        'Unit17 RPC Deck Renamed',
      );
      await services.unburyDeck(added.id);

      final filtered = await services.addOrUpdateFilteredDeck(
        decks.FilteredDeckForUpdate(
          name: 'Unit17 RPC Filtered',
          allowEmpty: true,
          config: decks.Deck_Filtered(),
        ),
      );
      await services.emptyFilteredDeck(filtered.id);
      await services.rebuildFilteredDeck(filtered.id);
      await services.removeDecks([filtered.id, added.id]);
    } finally {
      await runtime.close();
      await root.delete(recursive: true);
    }
  });

  test(
    'real Core collection export reopens the persisted collection',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-core-colpkg-');
      final runtime = CollectionRuntime(
        locationForProfile: (profileId) async =>
            '${root.path}/${profileId.value}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) => NativeCoreBackendTransport.open(
          initRequest: BackendInit().writeToBuffer(),
        ),
        openCoreCollectionForProfile: (_, backend, location) async {
          final profileDirectory = Directory(File(location).parent.path);
          final mediaDirectory = Directory('${profileDirectory.path}/media');
          await mediaDirectory.create(recursive: true);
          await backend.openCollection(
            collectionPath: location,
            mediaFolderPath: mediaDirectory.path,
            mediaDbPath: '${profileDirectory.path}/media.db',
          );
        },
      );
      try {
        await runtime.openCore(ProfileId.defaultId);
        final services = CoreCollectionServices(
          (serviceId, methodId, request) => runtime.coreBackend!
              .runServiceMethod(serviceId, methodId, request),
        );
        final deck = await services.newDeck();
        deck.name = 'Persisted after collection export';
        final added = await services.addDeck(deck);
        await CollectionDeckPickerRepository(runtime).loadDecks();

        final package = await CoreCollectionFlows(runtime)
            .exportCollectionPackage(includeMedia: false, legacy: false);

        expect(package, isNotEmpty);
        expect((await services.getDeck(added.id)).name, deck.name);
        final newDeck = await services.newDeck();
        newDeck.name = 'Collection remains writable after export';
        expect((await services.addDeck(newDeck)).id, greaterThan(Int64.ZERO));
      } finally {
        await runtime.close();
        await root.delete(recursive: true);
      }
    },
  );

  test(
    'native Core FSRS routes consume review history and persist options',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-core-fsrs-');
      final runtime = CollectionRuntime(
        locationForProfile: (profileId) async =>
            '${root.path}/${profileId.value}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) => NativeCoreBackendTransport.open(
          initRequest: BackendInit().writeToBuffer(),
        ),
        openCoreCollectionForProfile: (_, backend, location) async {
          final profileDirectory = Directory(File(location).parent.path);
          final mediaDirectory = Directory('${profileDirectory.path}/media');
          await mediaDirectory.create(recursive: true);
          await backend.openCollection(
            collectionPath: location,
            mediaFolderPath: mediaDirectory.path,
            mediaDbPath: '${profileDirectory.path}/media.db',
          );
        },
      );
      try {
        await runtime.openCore(ProfileId.defaultId);
        final services = CoreCollectionServices(
          (serviceId, methodId, request) => runtime.coreBackend!
              .runServiceMethod(serviceId, methodId, request),
        );
        final deck = await services.newDeck();
        deck.name = 'Unit17 FSRS History';
        final addedDeck = await services.addDeck(deck);
        final pickerDeck = DeckPickerDeck(
          id: addedDeck.id.toInt(),
          name: deck.name,
          exactId: addedDeck.id,
        );
        final repository = CollectionDeckPickerRepository(runtime);
        final options = await repository.loadDeckOptions(pickerDeck);
        final coreDefaults = await services.getDeckConfigsForUpdate(
          addedDeck.id,
        );
        final defaultFsrsParams = coreDefaults.defaults.config.fsrsParams6;
        expect(defaultFsrsParams, hasLength(21));
        final overrides = DeckDailyLimitOverrides(
          newLimit: 27,
          reviewLimit: 47,
          newLimitToday: 17,
          reviewLimitToday: 37,
          collectionDay: options.deckDailyLimitOverrides.collectionDay,
        );
        await repository.saveDeckOptions(
          pickerDeck,
          newPerDay: 19,
          reviewsPerDay: 39,
          autoAdvance: DeckAutoAdvanceOptions(
            questionAction: options.autoAdvance.questionAction,
            answerAction: options.autoAdvance.answerAction,
            secondsToShowQuestion: options.autoAdvance.secondsToShowQuestion,
            secondsToShowAnswer: options.autoAdvance.secondsToShowAnswer,
            waitForAudio: options.autoAdvance.waitForAudio,
            timerOptions: options.autoAdvance.timerOptions,
            deckDailyLimitOverrides: overrides,
          ),
          fsrsEnabled: true,
          fsrsParameters: defaultFsrsParams,
          newCardsIgnoreReviewLimit: true,
          applyAllParentLimits: true,
          learnSteps: const [],
          desiredRetention: 0.88,
          historicalRetention: 0.91,
          fsrsParamSearch: 'deck:"Unit17 FSRS History"',
          ignoreRevlogsBeforeDate: '',
        );
        await repository.saveFsrsHealthCheckEnabled(false);
        final savedCoreOptions = await services.getDeckConfigsForUpdate(
          addedDeck.id,
        );
        expect(savedCoreOptions.currentDeck.limits.newToday, 17);
        expect(savedCoreOptions.currentDeck.limits.reviewToday, 37);
        final reloaded = await repository.loadDeckOptions(pickerDeck);
        expect(reloaded.newPerDay, 19);
        expect(reloaded.reviewsPerDay, 39);
        expect(reloaded.deckDailyLimitOverrides.newLimit, 27);
        expect(reloaded.deckDailyLimitOverrides.reviewLimit, 47);
        expect(reloaded.deckDailyLimitOverrides.newLimitToday, 17);
        expect(reloaded.deckDailyLimitOverrides.reviewLimitToday, 37);
        expect(repository.fsrsHealthCheckEnabled, isFalse);
        expect(reloaded.fsrsEnabled, isTrue);
        expect(reloaded.newCardsIgnoreReviewLimit, isTrue);
        expect(reloaded.applyAllParentLimits, isTrue);
        expect(reloaded.fsrsParameters, hasLength(21));
        expect(reloaded.fsrsParamSearch, 'deck:"Unit17 FSRS History"');
        expect(reloaded.desiredRetention, closeTo(0.88, 1e-6));
        expect(reloaded.historicalRetention, closeTo(0.91, 1e-6));
        final search = 'deck:"Unit17 FSRS History"';
        final currentParams = reloaded.fsrsParameters;
        final emptyHistory = await services.computeFsrsParameters(
          scheduler.ComputeFsrsParamsRequest(
            search: search,
            currentParams: currentParams,
            healthCheck: false,
          ),
        );
        expect(emptyHistory.fsrsItems, 0);

        // Create cards and answer them through Core's scheduler RPC so its own
        // review service writes the revlogs consumed by FSRS operations.
        final defaults = await services.defaultsForAdding();
        for (var i = 0; i < 8; i++) {
          final note = await services.newNote(defaults.notetypeId);
          note.fields[0] = 'Core FSRS history $i';
          final addedNote = await services.addNote(
            notes.AddNoteRequest(note: note, deckId: addedDeck.id),
          );
          final cardIds = (await services.cardsOfNote(addedNote.noteId)).cids;
          expect(cardIds, hasLength(1));
          final cardId = cardIds.single;
          final firstState = scheduler.SchedulingStates.fromBuffer(
            await runtime.coreBackend!.runServiceMethod(
              CoreCollectionServices.backendSchedulerServiceId,
              23, // BackendSchedulerService.GetSchedulingStates
              cards.CardId(cid: cardId).writeToBuffer(),
            ),
          );
          final firstReviewAt = DateTime.now().subtract(Duration(days: i + 2));
          await runtime.coreBackend!.runServiceMethod(
            CoreCollectionServices.backendSchedulerServiceId,
            4, // BackendSchedulerService.AnswerCard
            scheduler.CardAnswer(
              cardId: cardId,
              currentState: firstState.current,
              newState: firstState.easy,
              rating: scheduler.CardAnswer_Rating.EASY,
              answeredAtMillis: Int64(firstReviewAt.millisecondsSinceEpoch),
              millisecondsTaken: 1200,
            ).writeToBuffer(),
          );
          final dueState = scheduler.SchedulingStates.fromBuffer(
            await runtime.coreBackend!.runServiceMethod(
              CoreCollectionServices.backendSchedulerServiceId,
              23,
              cards.CardId(cid: cardId).writeToBuffer(),
            ),
          );
          await runtime.coreBackend!.runServiceMethod(
            CoreCollectionServices.backendSchedulerServiceId,
            4,
            scheduler.CardAnswer(
              cardId: cardId,
              currentState: dueState.current,
              newState: dueState.good,
              rating: scheduler.CardAnswer_Rating.GOOD,
              answeredAtMillis: Int64(DateTime.now().millisecondsSinceEpoch),
              millisecondsTaken: 1200,
            ).writeToBuffer(),
          );
        }
        final reviewCount = jsonDecode(
          utf8.decode(
            await _db(
              runtime.coreBackend!,
              '{"kind":"query","sql":"select count(*) from revlog where type = 1","args":[],"first_row_only":true}',
            ),
          ),
        ) as List<Object?>;
        expect((reviewCount.single as List<Object?>).single, greaterThan(0));

        final computed = await services.computeFsrsParameters(
          scheduler.ComputeFsrsParamsRequest(
            search: search,
            currentParams: currentParams,
            healthCheck: false,
          ),
        );
        expect(computed.fsrsItems, greaterThan(0));
        expect(computed.params, hasLength(21));
        final params = computed.params;
        final request = scheduler.SimulateFsrsReviewRequest(
          params: params,
          desiredRetention: 0.88,
          deckSize: 20,
          daysToSimulate: 7,
          newLimit: 10,
          reviewLimit: 50,
          maxInterval: 36500,
          search: search,
          historicalRetention: 0.91,
        );
        final simulation = await repository.simulateFsrsReviewForDeck(
          pickerDeck,
          request,
        );
        expect(simulation.dailyReviewCount, hasLength(7));
        expect(simulation.accumulatedKnowledgeAcquisition, isNotEmpty);
        final workload = await repository.simulateFsrsWorkloadForDeck(
          pickerDeck,
          request,
        );
        expect(workload.cost, isNotEmpty);
        final optimal = await repository.computeOptimalRetentionForDeck(
          pickerDeck,
          request,
          onProgress: (_) => true,
        );
        expect(optimal, inInclusiveRange(0.7, 0.99));
        final evaluation = await repository.evaluateFsrsParametersLegacyForDeck(
          pickerDeck,
          search: search,
          parameters: params,
          onProgress: (_) {},
          shouldAbort: () => false,
        );
        expect(evaluation.metrics.logLoss.isFinite, isTrue);

        final optimized = await repository
            .computeCurrentPresetFsrsParametersForDeck(
              pickerDeck,
              onProgress: (_) {},
              shouldAbort: () => false,
            );
        expect(optimized.fsrsItems, greaterThan(0));
        await repository.optimizeFsrsParametersForDeck(
          pickerDeck,
          onProgress: (_) {},
          shouldAbort: () => false,
        );
        final storedConfig = await services.getDeckConfig(
          (await services.getDeck(addedDeck.id)).normal.configId,
        );
        expect(storedConfig.config.fsrsParams6, isNotEmpty);
        await services.removeDecks([addedDeck.id]);
      } finally {
        await runtime.close();
        await root.delete(recursive: true);
      }
    },
  );

  test(
    'native backend drop failure can be retried by concurrent closers',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'anki-core-close-retry-',
      );
      await Directory('${root.path}/media').create();
      final dropStarted = Completer<void>();
      final failDrop = Completer<void>();
      var dropAttempts = 0;
      final dropError = StateError('injected backend drop failure');
      final backend = await NativeCoreBackendTransport.openForTesting(
        initRequest: BackendInit().writeToBuffer(),
        beforeDrop: () async {
          dropAttempts++;
          if (dropAttempts == 1) {
            dropStarted.complete();
            await failDrop.future;
            throw dropError;
          }
        },
      );
      try {
        await backend.openCollection(
          collectionPath: '${root.path}/collection.anki2',
          mediaFolderPath: '${root.path}/media',
          mediaDbPath: '${root.path}/media.db',
        );
        await backend.closeCollection();

        final firstClose = backend.close();
        await dropStarted.future;
        final concurrentClose = backend.close();
        expect(concurrentClose, same(firstClose));
        failDrop.complete();
        await expectLater(firstClose, throwsA(same(dropError)));
        await expectLater(concurrentClose, throwsA(same(dropError)));

        // Runtime retries collection close before backend drop. That call must
        // remain safe after Core already closed the collection.
        await backend.closeCollection();
        await backend.close();
        expect(dropAttempts, 2);
        await expectLater(
          backend.runDbCommand(Uint8List(0)),
          throwsA(isA<StateError>()),
        );
      } finally {
        await backend.close();
        await root.delete(recursive: true);
      }
    },
  );

  test(
    'production Core collection runtime owns one profile at a time',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-core-runtime-');
      final firstId = const ProfileId('first');
      final secondId = const ProfileId('second');
      final runtime = CollectionRuntime(
        locationForProfile: (profileId) async =>
            '${root.path}/${profileId.value}/collection.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) => NativeCoreBackendTransport.open(
          initRequest: BackendInit().writeToBuffer(),
        ),
        openCoreCollectionForProfile: (_, backend, location) async {
          final profileDirectory = Directory(File(location).parent.path);
          final mediaDirectory = Directory('${profileDirectory.path}/media');
          await mediaDirectory.create(recursive: true);
          await backend.openCollection(
            collectionPath: location,
            mediaFolderPath: mediaDirectory.path,
            mediaDbPath: '${profileDirectory.path}/media.db',
          );
        },
      );
      try {
        await runtime.openCore(firstId);
        expect(runtime.storage, isNull);
        expect(runtime.coreBackend, isNotNull);
        final progress = Progress.fromBuffer(
          await runtime.runCoreServiceMethod(
            1,
            4,
            Empty().writeToBuffer(),
            allowConcurrent: true,
          ),
        );
        expect(progress.whichValue(), Progress_Value.notSet);
        final initialCount = await _countTags(runtime.coreBackend!);
        await runtime.runCoreDbCommand(
          Uint8List.fromList(
            utf8.encode(
              '{"kind":"executemany","sql":"insert into tags (tag, usn, collapsed) values (?, ?, ?)","args":[["runtime-profile-one",-1,0]]}',
            ),
          ),
        );
        expect(await _countTags(runtime.coreBackend!), initialCount + 1);
        await runtime.switchProfile(secondId, () async {});
        await runtime.openCore(secondId);
        expect(await _countTags(runtime.coreBackend!), initialCount);
        final pendingRead = runtime.runCoreDbCommand(
          Uint8List.fromList(
            utf8.encode(
              '{"kind":"query","sql":"with recursive seq(n) as (select 1 union all select n + 1 from seq where n < 1000000) select sum(n) from seq","args":[],"first_row_only":true}',
            ),
          ),
        );
        final closing = runtime.close();
        await expectLater(
          runtime.runCoreDbCommand(Uint8List(0)),
          throwsA(isA<StateError>()),
        );
        await pendingRead;
        await closing;
        expect(runtime.coreBackend, isNull);
      } finally {
        await runtime.close();
        await root.delete(recursive: true);
      }
    },
  );

  test('pinned Core comparison, Statistics, and Media Check reach backend services', () async {
    final root = await Directory.systemTemp.createTemp(
      'anki-core-media-stats-',
    );
    final runtime = CollectionRuntime(
      locationForProfile: (profileId) async =>
          '${root.path}/${profileId.value}/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) => NativeCoreBackendTransport.open(
        initRequest: BackendInit().writeToBuffer(),
      ),
      openCoreCollectionForProfile: (_, backend, location) async {
        final profileDirectory = Directory(File(location).parent.path);
        final mediaDirectory = Directory('${profileDirectory.path}/media');
        await mediaDirectory.create(recursive: true);
        await backend.openCollection(
          collectionPath: location,
          mediaFolderPath: mediaDirectory.path,
          mediaDbPath: '${profileDirectory.path}/media.db',
        );
      },
    );
    try {
      await runtime.openCore(ProfileId.defaultId);
      for (final (expected, provided, combining) in [
        ('<b>café</b>', 'cafe', false),
        ('café', 'cafe', true),
        ('abc', 'ac', true),
        ('ab', 'aab', true),
        ('a&nbsp;b', 'a b', true),
        ('abc', '<b>', true),
        ('a<br>b[sound:clip.mp3]', '', true),
      ]) {
        expect(
          compareSqliteTypedAnswer(expected, provided, combining: combining),
          await runtime.compareAnswer(
            expected: expected, provided: provided, combining: combining,
          ),
        );
      }
      final services = CoreCollectionServices(
        (service, method, request) =>
            runtime.coreBackend!.runServiceMethod(service, method, request),
      );
      final clozeId = (await services.getNotetypeNames()).entries
          .firstWhere((entry) => entry.name == 'Cloze').id;
      final note = await services.newNote(clozeId);
      note.fields[0] = '{{c1::first}} {{c2::second}}';
      final inserted = await services.addNote(
        notes.AddNoteRequest(note: note, deckId: (await services.defaultsForAdding()).deckId),
      );
      final ids = (await services.cardsOfNote(inserted.noteId)).cids;
      final byOrd = {for (final id in ids) (await services.getCard(id)).templateIdx: id};
      expect(await runtime.compareCoreTypeAnswerField(
        cardId: byOrd[1]!.toInt(), fieldName: 'Text', provided: 'second',
        combining: true, cloze: true,
      ), contains('class=typeGood>second</span>'));
      final accentWithoutCombining = await runtime.compareAnswer(
        expected: '<b>café</b>',
        provided: 'cafe',
        combining: false,
      );
      expect(accentWithoutCombining, contains('class=typeGood>café</span>'));
      expect(accentWithoutCombining, isNot(contains('class=typeBad')));

      final accentWithCombining = await runtime.compareAnswer(
        expected: 'café',
        provided: 'cafe',
        combining: true,
      );
      expect(accentWithCombining, contains('class=typeMissed>é</span>'));

      final differentCase = await runtime.compareAnswer(
        expected: 'Word',
        provided: 'word',
        combining: false,
      );
      expect(differentCase, contains('class=typeBad'));
      expect(differentCase, contains('class=typeMissed'));

      final extraWhitespace = await runtime.compareAnswer(
        expected: 'word',
        provided: 'word ',
        combining: false,
      );
      expect(extraWhitespace, contains('class=typeBad'));

      final provider = CollectionStatisticsMediaProvider(runtime);
      expect(await provider.loadStatisticsReport(days: 31), isNotNull);
      expect(await provider.checkMedia(), isA<MediaCheckResponse>());
    } finally {
      await runtime.close();
      await root.delete(recursive: true);
    }
  });

  test(
    'Dart FFI executes pinned Core against isolated real collections',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-core-ffi-');
      final firstPath = Directory('${root.path}/first');
      final secondPath = Directory('${root.path}/second');
      await firstPath.create();
      await secondPath.create();
      await Directory('${firstPath.path}/media').create();
      await Directory('${secondPath.path}/media').create();
      final init = BackendInit().writeToBuffer();
      final first = await NativeCoreBackendTransport.open(initRequest: init);
      final second = await NativeCoreBackendTransport.open(initRequest: init);
      try {
        await first.openCollection(
          collectionPath: '${firstPath.path}/collection.anki2',
          mediaFolderPath: '${firstPath.path}/media',
          mediaDbPath: '${firstPath.path}/media.db',
        );
        await second.openCollection(
          collectionPath: '${secondPath.path}/collection.anki2',
          mediaFolderPath: '${secondPath.path}/media',
          mediaDbPath: '${secondPath.path}/media.db',
        );

        var queryCompleted = false;
        var eventLoopRespondedBeforeQuery = false;
        final eventLoopTick = Completer<void>();
        Timer(const Duration(milliseconds: 1), () {
          eventLoopRespondedBeforeQuery = !queryCompleted;
          eventLoopTick.complete();
        });
        final slowQuery = first.runDbCommand(
          Uint8List.fromList(
            utf8.encode(
              '{"kind":"query","sql":"with recursive seq(n) as (select 1 union all select n + 1 from seq where n < 10000000) select sum(n) from seq","args":[],"first_row_only":true}',
            ),
          ),
        );
        slowQuery.then((_) => queryCompleted = true);
        await eventLoopTick.future;
        expect(eventLoopRespondedBeforeQuery, isTrue);
        await expectLater(
          first.runServiceMethod(
            0xffffffff,
            0,
            Uint8List(0),
            allowConcurrent: true,
          ),
          throwsA(isA<CoreBackendException>()),
        );
        expect(queryCompleted, isFalse);
        await slowQuery;

        final before = await _countTags(first);
        final mutableQuery = Uint8List.fromList(
          utf8.encode(
            '{"kind":"query","sql":"select count(*) from tags","args":[],"first_row_only":true}',
          ),
        );
        final queuedQuery = first.runDbCommand(mutableQuery);
        mutableQuery.fillRange(0, mutableQuery.length, 0x7b);
        expect(jsonDecode(utf8.decode(await queuedQuery)), [
          <int>[before],
        ]);

        await _db(first, '{"kind":"begin"}');
        await _db(
          first,
          '{"kind":"executemany","sql":"insert into tags (tag, usn, collapsed) values (?, ?, ?)","args":[["ffi-transaction",-1,0]]}',
        );
        await _db(first, '{"kind":"rollback"}');
        expect(await _countTags(first), before);

        await _db(first, '{"kind":"begin"}');
        await _db(
          first,
          '{"kind":"executemany","sql":"insert into tags (tag, usn, collapsed) values (?, ?, ?)","args":[["ffi-isolation",-1,0]]}',
        );
        await _db(first, '{"kind":"commit"}');
        expect(await _countTags(first), before + 1);
        expect(await _countTags(second), before);

        await expectLater(
          _db(first, '{'),
          throwsA(
            isA<CoreBackendException>().having(
              (error) => error.bytes,
              'Core encoded error payload',
              isNotEmpty,
            ),
          ),
        );
        await expectLater(
          first.runServiceMethod(0xffffffff, 0, Uint8List(0)),
          throwsA(isA<CoreBackendException>()),
        );

        await first.closeCollection();
        await second.closeCollection();
      } finally {
        await first.close();
        await second.close();
        await root.delete(recursive: true);
      }
    },
  );
  test(
    'Core note service IDs dispatch reads and writes through pinned Core',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-core-notes-');
      final media = Directory('${root.path}/media');
      await media.create();
      final backend = await NativeCoreBackendTransport.open(
        initRequest: BackendInit().writeToBuffer(),
      );
      try {
        await backend.openCollection(
          collectionPath: '${root.path}/collection.anki2',
          mediaFolderPath: media.path,
          mediaDbPath: '${root.path}/media.db',
        );
        final services = CoreCollectionServices(
          (serviceId, methodId, request) =>
              backend.runServiceMethod(serviceId, methodId, request),
        );
        final defaults = await services.defaultsForAdding();
        final note = await services.newNote(defaults.notetypeId);
        expect(note.fields, isNotEmpty);
        note.fields[0] = 'backend service ID smoke test';
        final added = await services.addNote(
          notes.AddNoteRequest(note: note, deckId: defaults.deckId),
        );
        expect(added.noteId, isNot(Int64.ZERO));

        final loaded = await services.getNote(added.noteId);
        expect(loaded.fields.first, 'backend service ID smoke test');
        loaded.fields[0] = 'updated through BackendNotesService';
        await services.updateNote(loaded);
        final updated = await services.getNote(added.noteId);
        expect(updated.fields.first, 'updated through BackendNotesService');
      } finally {
        await backend.close();
        await root.delete(recursive: true);
      }
    },
  );
}

final class _FailAfterCoreOperationTransport implements CoreBackendTransport {
  _FailAfterCoreOperationTransport(this._delegate);

  final CoreBackendTransport _delegate;
  bool failNextNoteFinalizationResponse = false;
  bool failNextSetFlagResponse = false;
  bool failNextAnswerBeforeDispatch = false;
  bool failNextAnswerResponseAfterCommit = false;
  bool failNextQueuedCardsResponse = false;
  int noteFinalizationCalls = 0;
  int setFlagCalls = 0;
  int answerCalls = 0;
  int notetypeUpdateCalls = 0;
  bool loseNextNotetypeUpdateResponse = false;
  String? sortUndoEngineFault;
  int sortUndoEngineFaultHits = 0;
  Completer<void>? notetypeGetEntered;
  Completer<void>? notetypeGetRelease;
  Completer<void>? sortPostUpdateGetEntered;
  Completer<void>? sortPostUpdateGetRelease;

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    if (serviceId == 13 && methodId == 4 && failNextAnswerBeforeDispatch) {
      failNextAnswerBeforeDispatch = false;
      throw StateError('injected answer failure before dispatch');
    }
    if (serviceId == 23 && methodId == 1) {
      notetypeUpdateCalls++;
    }
    final response = await _delegate.runServiceMethod(
      serviceId,
      methodId,
      protobufRequest,
      allowConcurrent: allowConcurrent,
    );
    final engineFault = sortUndoEngineFault;
    if (engineFault != null && serviceId == 15 && methodId == 5) {
      final request = sort_generic.Json.fromBuffer(protobufRequest);
      final sql = (jsonDecode(utf8.decode(request.json)) as Map)['sql'];
      if ((engineFault == 'version' || engineFault == 'source-id') &&
          sql == 'SELECT sqlite_version(),sqlite_source_id()') {
        final actual = sort_db.DbResponse.fromBuffer(response);
        expect(actual.hasResult(), isTrue);
        expect(actual.rowCount, 1);
        expect(actual.result.rows.single.fields.length, 2);
        expect(actual.result.rows.single.fields[0].stringValue, '3.49.2');
        expect(actual.result.rows.single.fields[1].stringValue,
            _sortPinnedSqliteSource);
        actual.result.rows.single.fields[engineFault == 'version' ? 0 : 1]
            .stringValue = 'unknown test engine identity';
        sortUndoEngineFault = null;
        sortUndoEngineFaultHits++;
        return Uint8List.fromList(actual.writeToBuffer());
      }
      if (engineFault == 'builtin' && sql is String &&
          sql.startsWith('SELECT name,builtin,narg FROM pragma_function_list')) {
        final actual = sort_db.DbResponse.fromBuffer(response);
        expect(actual.hasResult(), isTrue);
        expect(actual.rowCount, 5);
        final sign = actual.result.rows.singleWhere(
          (row) => row.fields.first.stringValue == 'sign',
        );
        expect(sign.fields[1].longValue, Int64.ONE);
        sign.fields[1].longValue = Int64.ZERO;
        sortUndoEngineFault = null;
        sortUndoEngineFaultHits++;
        return Uint8List.fromList(actual.writeToBuffer());
      }
    }
    if (serviceId == 23 && methodId == 6) {
      final gate = notetypeGetRelease;
      if (gate != null) {
        notetypeGetRelease = null;
        notetypeGetEntered!.complete();
        await gate.future;
      }
    }
    if (serviceId == 23 && methodId == 1) {
      if (sortPostUpdateGetRelease != null) {
        notetypeGetEntered = sortPostUpdateGetEntered;
        notetypeGetRelease = sortPostUpdateGetRelease;
        sortPostUpdateGetRelease = null;
      }
      if (loseNextNotetypeUpdateResponse) {
        loseNextNotetypeUpdateResponse = false;
        throw StateError('injected notetype update response loss after commit');
      }
    }
    if (serviceId == 13 && methodId == 3 && failNextQueuedCardsResponse) {
      failNextQueuedCardsResponse = false;
      throw StateError('injected queue response loss');
    }
    if (serviceId == 13 && methodId == 4) {
      answerCalls++;
      if (failNextAnswerResponseAfterCommit) {
        failNextAnswerResponseAfterCommit = false;
        throw StateError('injected response loss after answer commit');
      }
    }
    if (serviceId == 25 && methodId == 9) {
      noteFinalizationCalls++;
      if (failNextNoteFinalizationResponse) {
        failNextNoteFinalizationResponse = false;
        throw StateError('injected response loss after note finalization');
      }
    }
    if (serviceId == 5 && methodId == 4) {
      setFlagCalls++;
      if (failNextSetFlagResponse) {
        failNextSetFlagResponse = false;
        throw StateError('injected response loss after setting flag');
      }
    }
    return response;
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) =>
      _delegate.runDbCommand(jsonRequest);

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => _delegate.openCollection(
    collectionPath: collectionPath,
    mediaFolderPath: mediaFolderPath,
    mediaDbPath: mediaDbPath,
  );

  @override
  Future<void> closeCollection() => _delegate.closeCollection();

  @override
  Future<void> close() => _delegate.close();
}

Future<({Object error, StackTrace stack})?> _templateHeldOutcome<T>(
  Future<T> operation,
) async {
  try {
    await operation;
    return null;
  } on Object catch (error, stack) {
    return (error: error, stack: stack);
  }
}

typedef _TemplateRaw = Map<String, List<Map<String, String>>>;
typedef _TemplateQuery = Future<List<List<Object?>>> Function(
  String sql,
  List<Object?> args,
);

const _templateRawTables = [
  ('notes', 'id'),
  ('cards', 'id'),
  ('revlog', 'id'),
  ('graves', 'oid,type,usn'),
  ('fields', 'ntid,ord'),
  ('templates', 'ntid,ord'),
  ('notetypes', 'id'),
  ('decks', 'id'),
  ('deck_config', 'id'),
  ('config', 'key'),
  ('tags', 'tag'),
  ('col', 'id'),
];

String _templateHex(Iterable<int> bytes) => bytes
    .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
    .join()
    .toUpperCase();
String _templateInteger(Object value) =>
    'integer:${_templateHex(utf8.encode(value.toString()))}';
String _templateText(String value) =>
    'text:${_templateHex(utf8.encode(value))}';
String _templateBlob(Iterable<int> value) => 'blob:${_templateHex(value)}';

String _templateRawText(String cell, String type) {
  expect(cell.startsWith('$type:'), isTrue);
  final hex = cell.substring(type.length + 1);
  return utf8.decode([
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ], allowMalformed: false);
}

typedef _TemplateRawValidator = void Function(
  Object? actual, Object? matcher, {String? reason}
);

Future<_TemplateRaw> _templateRawSnapshot(
  _TemplateQuery query, {
  _TemplateRawValidator validate = expect,
}) async {
  final raw = <String, List<Map<String, String>>>{};
  for (final (table, order) in _templateRawTables) {
    // Use the table-valued pragma as a SELECT: Core's dbproxy interprets a
    // standalone PRAGMA as a mutation and may clear undo/study state.
    final columns = [
      for (final row in await query(
        'SELECT name FROM pragma_table_info(?) ORDER BY cid',
        [table],
      ))
        row.single as String,
    ];
    validate(columns, isNotEmpty, reason: table);
    final projection = columns
        .map((name) {
          final quoted = '"${name.replaceAll('"', '""')}"';
          return "typeof($quoted)||':'||hex(CAST($quoted AS BLOB))";
        })
        .join(',');
    final rows = await query(
      'SELECT $projection FROM $table ORDER BY $order',
      [],
    );
    raw[table] = [
      for (final row in rows)
        {
          for (final (index, name) in columns.indexed)
            name: row[index] as String,
        },
    ];
  }
  validate(raw.length, 12);
  return raw;
}

Future<_TemplateRaw> _templateLiveRaw(
  CollectionRuntime runtime,
  ProfileId profile,
  String path, {
  _TemplateRawValidator validate = expect,
}) {
  final owner = runtime.coreBackend;
  final lifecycle = runtime.pendingCollectionLifecycle;
  final epoch = runtime.coreAdvisoryEpoch;
  void checkOwner(CoreBackendTransport backend, String actualPath) {
    validate(identical(owner, backend), isTrue);
    validate(identical(owner, runtime.coreBackend), isTrue);
    validate(runtime.openProfileId, profile);
    validate(actualPath, path);
    validate(identical(runtime.pendingCollectionLifecycle, lifecycle), isTrue);
    validate(identical(runtime.coreAdvisoryEpoch, epoch), isTrue);
    validate(runtime.coreAdvisoryReady, isTrue);
  }

  return runtime.withCoreCollection((backend, actualPath) async {
    checkOwner(backend, actualPath);
    return _templateRawSnapshot((sql, args) async {
      checkOwner(backend, actualPath);
      validate(sql.startsWith('SELECT '), isTrue);
      final bytes = await backend.runDbCommand(
        Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'kind': 'query',
              'sql': sql,
              'args': args,
              'first_row_only': false,
            }),
          ),
        ),
      );
      checkOwner(backend, actualPath);
      return (jsonDecode(utf8.decode(bytes)) as List)
          .map((row) => (row as List).cast<Object?>())
          .toList();
    }, validate: validate);
  }, exclusive: true);
}

Future<_TemplateRaw> _templateClosedRaw(String path) async {
  final db = sqlite.sqlite3.open(path, mode: sqlite.OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    expect(db.select('PRAGMA quick_check').single.values.single, 'ok');
    return await _templateRawSnapshot(
      (sql, args) async => [
        for (final row in db.select(sql, args)) row.values.toList(),
      ],
    );
  } finally {
    db.close();
  }
}

Map<String, Object> _templateMedia(String path) => {
  for (final file in Directory(
    path,
  ).listSync(followLinks: false).whereType<File>())
    file.uri.pathSegments.last: (
      sha256.convert(file.readAsBytesSync()).toString(),
      file.lastModifiedSync(),
    ),
};

Map<String, String> _templateRawRow(
  _TemplateRaw raw,
  String table,
  String key,
  String value,
) => raw[table]!.singleWhere((row) => row[key] == value);

// SQLite preserves the declared column spelling (config.KEY in schema 14).
// Resolve only the column name; never case-fold the stored value. singleWhere
// also rejects an absent or ambiguous column rather than masking a row.
String _templateRawColumn(Map<String, String> row, String name) =>
    row.entries.singleWhere(
      (entry) => entry.key.toLowerCase() == name.toLowerCase(),
    ).value;

Map<String, String> _templateWithout(
  Map<String, String> row,
  Set<String> excluded,
) => Map.of(row)..removeWhere((key, _) => excluded.contains(key));

void _expectTemplateRawType(_TemplateRaw raw, notetypes.Notetype type) {
  final id = _templateInteger(type.id);
  expect(_templateRawRow(raw, 'notetypes', 'id', id), {
    'id': id,
    'name': _templateText(type.name),
    'mtime_secs': _templateInteger(type.mtimeSecs),
    'usn': _templateInteger(type.usn),
    'config': _templateBlob(type.config.writeToBuffer()),
  });
  expect(raw['templates']!.where((row) => row['ntid'] == id).toList(), [
    for (final (ord, template) in type.templates.indexed)
      {
        'ntid': id,
        'ord': _templateInteger(ord),
        'name': _templateText(template.name),
        'mtime_secs': _templateInteger(template.mtimeSecs),
        'usn': _templateInteger(template.usn),
        'config': _templateBlob(template.config.writeToBuffer()),
      },
  ]);
}

void _expectTemplateRawScope(
  _TemplateRaw before,
  _TemplateRaw after,
  List<notetypes.Notetype> changedTypes, {
  bool structure = false,
  bool generate = false,
}) {
  final ids = changedTypes.map((type) => _templateInteger(type.id)).toSet();
  for (final (table, _) in _templateRawTables) {
    switch (table) {
      case 'notetypes':
      case 'templates':
        final field = table == 'notetypes' ? 'id' : 'ntid';
        expect(
          after[table]!.where((row) => !ids.contains(row[field])).toList(),
          before[table]!.where((row) => !ids.contains(row[field])).toList(),
          reason: 'unrelated $table',
        );
      case 'col':
        // Pinned Core writes mod for completed changes and scm for ordinal
        // schema transitions. No other col column may change.
        final allowed = {'mod', if (structure) 'scm'};
        expect(
          _templateWithout(after[table]!.single, allowed),
          _templateWithout(before[table]!.single, allowed),
        );
        for (final key in allowed) {
          final old = int.parse(
            _templateRawText(before[table]!.single[key]!, 'integer'),
          );
          final time = int.parse(
            _templateRawText(after[table]!.single[key]!, 'integer'),
          );
          expect(time, greaterThanOrEqualTo(old));
          expect(
            time,
            lessThanOrEqualTo(DateTime.now().millisecondsSinceEpoch),
          );
        }
      case 'config':
        if (!generate) {
          expect(after[table], before[table], reason: table);
        } else {
          // Cardgen obtains a single nextPos when no existing new-card due
          // can be reused. Only that key may advance, and by exactly 1.
          final key = _templateText('nextPos');
          final oldRows = before[table]!;
          final newRows = after[table]!;
          final old = oldRows.singleWhere(
            (r) => _templateRawColumn(r, 'key') == key,
          );
          final next = newRows.singleWhere(
            (r) => _templateRawColumn(r, 'key') == key,
          );
          expect(
            newRows.where((row) => !identical(row, next)).toList(),
            oldRows.where((row) => !identical(row, old)).toList(),
          );
          if (old.length != next.length ||
              old.entries.any((entry) => next[entry.key] != entry.value)) {
            expect(
              _templateWithout(next, {'val', 'usn', 'mtime_secs'}),
              _templateWithout(old, {'val', 'usn', 'mtime_secs'}),
            );
            expect(
              jsonDecode(_templateRawText(next['val']!, 'blob')),
              (jsonDecode(_templateRawText(old['val']!, 'blob')) as int) + 1,
            );
            expect(_templateRawText(next['usn']!, 'integer'), '-1');
            expect(
              int.parse(_templateRawText(next['mtime_secs']!, 'integer')),
              greaterThanOrEqualTo(
                int.parse(_templateRawText(old['mtime_secs']!, 'integer')),
              ),
            );
          }
        }
      case 'cards':
      case 'graves':
        if (!structure) expect(after[table], before[table], reason: table);
      default:
        expect(after[table], before[table], reason: table);
    }
  }
  for (final type in changedTypes) {
    _expectTemplateRawType(after, type);
  }
}

void _expectMovedTemplateCard(
  _TemplateRaw before,
  _TemplateRaw after,
  Int64 cid,
  int ord,
) {
  final old = _templateRawRow(before, 'cards', 'id', _templateInteger(cid));
  final current = _templateRawRow(after, 'cards', 'id', _templateInteger(cid));
  expect(
    _templateWithout(current, {'ord', 'mod', 'usn'}),
    _templateWithout(old, {'ord', 'mod', 'usn'}),
  );
  expect(current['ord'], _templateInteger(ord));
  expect(current['usn'], _templateInteger(-1));
  expect(
    int.parse(_templateRawText(current['mod']!, 'integer')),
    greaterThanOrEqualTo(int.parse(_templateRawText(old['mod']!, 'integer'))),
  );
  expect(
    int.parse(_templateRawText(current['mod']!, 'integer')),
    lessThanOrEqualTo(DateTime.now().millisecondsSinceEpoch ~/ 1000),
  );
}

void _expectTemplateStructureConfig(
  notetypes.Notetype before,
  notetypes.Notetype after,
  List<int> requiredFields,
) {
  expect(after.id, before.id);
  expect(after.name, before.name);
  expect(after.fields, before.fields);
  final source = notetypes.Notetype_Config.fromBuffer(
    before.config.writeToBuffer(),
  );
  final result = notetypes.Notetype_Config.fromBuffer(
    after.config.writeToBuffer(),
  );
  source.reqs.clear();
  result.reqs.clear();
  expect(result, source);
  expect(after.config.reqs.length, requiredFields.length);
  for (final (ord, field) in requiredFields.indexed) {
    final requirement = after.config.reqs[ord];
    expect(requirement.cardOrd, ord);
    expect(
      requirement.kind,
      notetypes.Notetype_Config_CardRequirement_Kind.KIND_ANY,
    );
    expect(requirement.fieldOrds, [field]);
  }
}

void _expectTemplateFormatConfig(
  notetypes.Notetype before,
  notetypes.Notetype after, {
  required String css,
  Int64? deck,
  String? browserQ,
  String? browserA,
}) {
  expect(after.id, before.id);
  expect(after.name, before.name);
  expect(after.fields, before.fields);
  expect(after.config.css, css);
  final source = notetypes.Notetype_Config.fromBuffer(
    before.config.writeToBuffer(),
  )..clearCss();
  final result = notetypes.Notetype_Config.fromBuffer(
    after.config.writeToBuffer(),
  )..clearCss();
  expect(result, source);
  expect(after.templates.length, before.templates.length);
  for (final (ord, template) in after.templates.indexed) {
    final previous = before.templates[ord];
    expect(template.ord.val, ord);
    expect(template.name, previous.name);
    final old = notetypes.Notetype_Template_Config.fromBuffer(
      previous.config.writeToBuffer(),
    );
    final current = notetypes.Notetype_Template_Config.fromBuffer(
      template.config.writeToBuffer(),
    );
    if (deck != null) {
      expect(current.targetDeckId, deck);
      old.clearTargetDeckId();
      current.clearTargetDeckId();
    }
    if (browserQ != null) {
      expect(current.qFormatBrowser, browserQ);
      old.clearQFormatBrowser();
      current.clearQFormatBrowser();
    }
    if (browserA != null) {
      expect(current.aFormatBrowser, browserA);
      old.clearAFormatBrowser();
      current.clearAFormatBrowser();
    }
    expect(current, old);
  }
}

Future<int> _countTags(CoreBackendTransport backend) async {
  final response = await backend.runDbCommand(
    Uint8List.fromList(
      utf8.encode(
        '{"kind":"query","sql":"select count(*) from tags","args":[],"first_row_only":true}',
      ),
    ),
  );
  final rows = jsonDecode(utf8.decode(response)) as List<Object?>;
  return (rows.single as List<Object?>).single as int;
}

Future<Uint8List> _db(CoreBackendTransport backend, String request) =>
    backend.runDbCommand(Uint8List.fromList(utf8.encode(request)));
// Source characterization only: the application does not expose the Core sort
// mutation yet. Never run these destructive probes on a non-fixture path.
void _sortLog(String message) {
  try {
    sort_foundation.debugPrintSynchronously(message);
  } on Object {
    // A diagnostic sink must never change the test outcome.
  }
}

void _sortRememberPaths(List<String> paths, Iterable<String> values) {
  for (final value in values) {
    if (value.isEmpty) {
      continue;
    }
    for (final alias in [
      value,
      value.replaceAll('\\', '/'),
      value.replaceAll('/', '\\'),
      File(value).uri.toString(),
    ]) {
      if (!paths.contains(alias)) {
        paths.add(alias);
      }
    }
  }
}

String _sortDiagnosticText(String value, Iterable<String> fixturePaths) {
  var clean = value;
  final paths = fixturePaths.toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final path in paths) {
    if (path.isNotEmpty) {
      clean = clean.replaceAll(
        RegExp(RegExp.escape(path), caseSensitive: false),
        '<fixture>',
      );
    }
  }
  clean = clean.replaceAll(
    RegExp(r'[\x00-\x1f\x7f-\x9f\u2028\u2029]'),
    ' ',
  );
  const limit = 512;
  final runes = clean.runes;
  return runes.length > limit
      ? '${String.fromCharCodes(runes.take(limit))}…'
      : clean;
}

final class _SortNativeFixture {
  _SortNativeFixture(
    this.root, {
    this.profile = ProfileId.defaultId,
    this.diagnose = false,
  }) {
    runtime = CollectionRuntime(
      locationForProfile: (profile) async =>
          '${root.path}/${profile.value}/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async {
        observed = _FailAfterCoreOperationTransport(
          await NativeCoreBackendTransport.open(
            initRequest: BackendInit().writeToBuffer(),
          ),
        );
        return diagnose
            ? _SortMutationDiagnosticTransport(observed, this)
            : observed;
      },
      openCoreCollectionForProfile: (_, backend, path) async {
        final directory = Directory(File(path).parent.path);
        final mediaDirectory = await Directory('${directory.path}/media')
            .create(recursive: true);
        await backend.openCollection(
          collectionPath: path,
          mediaFolderPath: mediaDirectory.path,
          mediaDbPath: '${directory.path}/media.db',
        );
      },
    );
  }
  final Directory root;
  late final CollectionRuntime runtime;
  late _FailAfterCoreOperationTransport observed;
  final ProfileId profile;
  final bool diagnose;
  List<String> diagnosticPaths = [];
  ({int service, int method, Int64? rowId, CoreBackendException error})?
  lastServiceFailure;
  String stage = 'initial';
  void mark(String value) {
    stage = value;
    if (diagnose) {
      _sortLog('A13 sort stage (${profile.value}): $value');
    }
  }

  void rememberPaths(Iterable<String> paths) {
    if (diagnose) {
      try {
        _sortRememberPaths(diagnosticPaths, paths);
      } on Object {
        // Diagnostic path collection must not alter fixture execution.
      }
    }
  }

  String get path => '${root.path}/${profile.value}/collection.anki2';
  String get mediaPath => '${root.path}/${profile.value}/media';
  CoreCollectionServices get services =>
      CoreCollectionServices(runtime.runCoreServiceMethod);
  Future<void> open() => runtime.openCore(profile);
  Future<_TemplateRaw> raw() => _templateLiveRaw(runtime, profile, path);
  Future<Int64> type(String name) async => (await services.getNotetypeNames())
      .entries
      .singleWhere((entry) => entry.name == name)
      .id;
  Future<Int64> add(Int64 type, List<String> fields) async {
    final note = await services.newNote(type);
    expect(note.fields.length, fields.length);
    note.fields.setAll(0, fields);
    note.tags.addAll(['canonical', 'sort::fixture']);
    return (await services.addNote(
      notes.AddNoteRequest(
        note: note,
        deckId: (await services.defaultsForAdding()).deckId,
      ),
    )).noteId;
  }

  Future<void> close() => runtime.close();
  Future<void> dispose() async {
    await close();
    await root.delete(recursive: true);
  }
}

// Diagnostic wrapper for the isolated mutation fixture only. Delegate the
// exact original requests and preserve the actual exception/stack. No fixture
// or production request is replaced; successful calls stay quiet.
final class _SortMutationDiagnosticTransport implements CoreBackendTransport {
  _SortMutationDiagnosticTransport(this.delegate, this.fixture);
  final CoreBackendTransport delegate;
  final _SortNativeFixture fixture;

  Future<T> _observe<T>(String operation, Future<T> Function() call) async {
    try {
      return await call();
    } on CoreBackendException catch (error) {
      // Only selected diagnostic fields of this disposable synthetic test
      // error are logged. No request/response wire or backtrace is logged.
      var decoded = 'unparseable BackendError';
      try {
        final detail = BackendError.fromBuffer(error.bytes);
        final message = _sortDiagnosticText(
          detail.message,
          fixture.diagnosticPaths,
        );
        final context = _sortDiagnosticText(
          detail.context,
          fixture.diagnosticPaths,
        );
        decoded = 'kind=${detail.kind} message=$message context=$context';
      } on Object {
        // Diagnostics must never supplant the original Native exception.
      }
      _sortLog(
        'A13 sort failure (${fixture.profile.value}) stage=${fixture.stage} '
        '$operation status=${error.status} $decoded',
      );
      rethrow;
    }
  }

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) => _observe(
    'service=$serviceId method=$methodId',
    () async {
      try {
        return await delegate.runServiceMethod(
          serviceId,
          methodId,
          protobufRequest,
          allowConcurrent: allowConcurrent,
        );
      } on CoreBackendException catch (error) {
        Int64? rowId;
        if (serviceId == 29 && methodId == 7) {
          try {
            // Only the synthetic BrowserRowForId identity, never request
            // bytes or user content, is retained for the exact assertion.
            rowId = sort_generic.Int64.fromBuffer(protobufRequest).val;
          } on Object {
            // Preserve the original Native exception if decoding fails.
          }
        }
        fixture.lastServiceFailure = (
          service: serviceId,
          method: methodId,
          rowId: rowId,
          error: error,
        );
        rethrow;
      }
    },
  );

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) =>
      _observe('db proxy', () => delegate.runDbCommand(jsonRequest));

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) {
    fixture.rememberPaths([collectionPath, mediaFolderPath, mediaDbPath]);
    return _observe(
      'openCollection',
      () => delegate.openCollection(
        collectionPath: collectionPath,
        mediaFolderPath: mediaFolderPath,
        mediaDbPath: mediaDbPath,
      ),
    );
  }

  @override
  Future<void> closeCollection() =>
      _observe('closeCollection', delegate.closeCollection);

  @override
  Future<void> close() => _observe('close', delegate.close);
}

Future<List<List<Object?>>> _sortQuery(
  CoreBackendTransport backend,
  String sql,
  List<Object?> args,
) async {
  expect(sql.startsWith('SELECT '), isTrue);
  final result = await backend.runDbCommand(
    Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'kind': 'query',
          'sql': sql,
          'args': args,
          'first_row_only': false,
        }),
      ),
    ),
  );
  return (jsonDecode(utf8.decode(result)) as List)
      .map((row) => (row as List).cast<Object?>())
      .toList();
}

CoreCollectionServices _sortServices(CoreBackendTransport backend) =>
    CoreCollectionServices(
      (service, method, bytes) =>
          backend.runServiceMethod(service, method, bytes),
    );

Future<String> _sortStrip(CoreBackendTransport backend, String field) async {
  final response = await backend.runServiceMethod(
    27,
    0,
    rendering.StripHtmlRequest(
      text: field,
      mode: rendering.StripHtmlRequest_Mode.PRESERVE_MEDIA_FILENAMES,
    ).writeToBuffer(),
  );
  return sort_generic.String.fromBuffer(response).val;
}

// External process control: the child must open the exact persisted fixture in
// rw mode. A successful BEGIN/UPDATE while Core is held is a failed lock proof,
// even if the rollback prevented damage. The positive control after close must
// actually change the value inside a transaction and roll it back.
const _sortWriterProbe = r'''
import json, pathlib, sqlite3, sys
p = pathlib.Path(sys.argv[1]).resolve(strict=True)
nid = int(sys.argv[2]); db = None; stage = 'connect'
result = {'path': str(p), 'nid': str(nid)}
try:
    db = sqlite3.connect(p.as_uri()+'?mode=rw', uri=True, timeout=0, isolation_level=None)
    stage = 'begin'; db.execute('BEGIN IMMEDIATE')
    stage = 'select'; old = db.execute('SELECT tags FROM notes WHERE id=?', (nid,)).fetchone()
    if old is None: raise RuntimeError('missing fixture note')
    sentinel = ' external-sort-lock-probe '
    if old[0] == sentinel: raise RuntimeError('sentinel collision')
    stage = 'update'; cur = db.execute('UPDATE notes SET tags=? WHERE id=?', (sentinel,nid))
    if cur.rowcount != 1: raise RuntimeError('wrong updated row count')
    stage = 'read'; actual = db.execute('SELECT tags FROM notes WHERE id=?',(nid,)).fetchone()
    if actual != (sentinel,): raise RuntimeError('sentinel not read back')
    stage = 'rollback'; db.execute('ROLLBACK')
    if db.execute('SELECT tags FROM notes WHERE id=?',(nid,)).fetchone() != old: raise RuntimeError('rollback changed fixture')
    result.update(outcome='wrote_rolled_back', stage=stage)
except sqlite3.Error as e:
    result.update(outcome='sqlite_error', stage=stage, code=getattr(e,'sqlite_errorcode',-1), message=str(e))
finally:
    if db is not None:
        if db.in_transaction: db.execute('ROLLBACK')
        db.close()
print(json.dumps(result), flush=True)
''';

Future<Map<String, Object?>> _sortOutsideWriter(String path, Int64 id) async {
  final absolute = await File(path).resolveSymbolicLinks();
  final process = await Process.start(
    Platform.isWindows ? 'python' : 'python3',
    ['-c', _sortWriterProbe, absolute, id.toString()],
    runInShell: false,
  );
  final stdout = process.stdout.transform(utf8.decoder).join();
  final stderr = process.stderr.transform(utf8.decoder).join();
  int status;
  try {
    status = await process.exitCode.timeout(const Duration(seconds: 10));
  } on TimeoutException {
    process.kill(ProcessSignal.sigkill);
    await process.exitCode.timeout(const Duration(seconds: 5));
    await Future.wait([stdout, stderr]).timeout(const Duration(seconds: 5));
    throw StateError('External SQLite writer probe timed out and was reaped');
  }
  final out = await stdout;
  final err = await stderr;
  final stderrPaths = <String>[];
  try {
    _sortRememberPaths(stderrPaths, [
      path,
      absolute,
      File(path).parent.path,
      File(absolute).parent.path,
    ]);
  } on Object {
    // Keep the actual process exit assertion even if diagnostics fail.
  }
  var safeStderr = 'diagnostic unavailable';
  try {
    safeStderr = _sortDiagnosticText(err, stderrPaths);
  } on Object {
    // Keep the actual process exit assertion even if diagnostics fail.
  }
  expect(status, 0, reason: 'External SQLite probe stderr: $safeStderr');
  final result = (jsonDecode(out) as Map).cast<String, Object?>();
  expect(await File(result['path'] as String).resolveSymbolicLinks(), absolute);
  expect(result['nid'], id.toString());
  _sortLog('A13 outside writer: ${_sortOutsideWriterSummary(result)}');
  return result;
}

String _sortOutsideWriterSummary(Map<String, Object?> result) =>
    'outcome=${result['outcome']} stage=${result['stage']} '
    'code=${result['code']} nid=${result['nid']} path-match=true';

void _sortExpectLocked(Map<String, Object?> result) {
  expect(
    result['outcome'],
    'sqlite_error',
    reason: _sortOutsideWriterSummary(result),
  );
  // A connect failure cannot establish an attempted write on this collection.
  // Acquiring BEGIN IMMEDIATE is already a failure of the lock proof,
  // even if a later UPDATE is refused.
  expect(result['stage'], 'begin', reason: _sortOutsideWriterSummary(result));
  expect(
    (result['code'] as int) & 255,
    anyOf(5, 6),
    reason: _sortOutsideWriterSummary(result),
  );
}

Future<void> _sortLeaseCharacterization() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final f = _SortNativeFixture(
    await Directory.systemTemp.createTemp('anki-core-sort-lock-'),
  );
  final entered = Completer<void>();
  final release = Completer<void>();
  Future<({Object error, StackTrace stack})?>? leaseOutcome;
  Future<({Object error, StackTrace stack})?>? competitorOutcome;
  Object? primary;
  StackTrace? primaryStack;
  try {
    await f.open();
    final type = await f.type('Basic');
    final nid = await f.add(type, ['lock control', 'sentinel control']);
    await f.close();
    final closedBefore = await _templateClosedRaw(f.path);
    await f.open();
    final before = await f.raw();
    expect(before, closedBefore);
    final original = await f.services.getNotetype(type);
    final updated = notetypes.Notetype.fromBuffer(original.writeToBuffer())
      ..config.css = '${original.config.css}\n/* actual queue competitor */';
    final undo = await f.services.getUndoStatus();
    final media = _templateMedia(f.mediaPath);
    final owner = f.runtime.coreBackend;
    final lifecycle = f.runtime.pendingCollectionLifecycle;
    final epoch = f.runtime.coreAdvisoryEpoch;
    final attempts = f.observed.notetypeUpdateCalls;
    leaseOutcome = _templateHeldOutcome(
      f.runtime.withCoreCollection((backend, path) async {
        void verify() {
          expect(identical(backend, owner), isTrue);
          expect(identical(f.runtime.coreBackend, owner), isTrue);
          expect(f.runtime.openProfileId, f.profile);
          expect(path, f.path);
          expect(
            identical(f.runtime.pendingCollectionLifecycle, lifecycle),
            isTrue,
          );
          expect(identical(f.runtime.coreAdvisoryEpoch, epoch), isTrue);
          expect(f.runtime.coreAdvisoryReady, isTrue);
        }

        verify();
        expect(
          await _sortQuery(
            backend,
            'SELECT locking_mode FROM pragma_locking_mode',
            [],
          ),
          [
            ['exclusive'],
          ],
        );
        expect(
          await _sortQuery(
            backend,
            'SELECT journal_mode FROM pragma_journal_mode',
            [],
          ),
          [
            ['wal'],
          ],
        );
        expect(
          await _sortQuery(
            backend,
            'SELECT CAST(id AS TEXT) FROM notes WHERE id=CAST(? AS INTEGER)',
            [nid.toString()],
          ),
          [
            [nid.toString()],
          ],
        );
        entered.complete();
        await release.future;
        verify();
        _sortExpectLocked(await _sortOutsideWriter(path, nid));
        expect(await _sortServices(backend).getNotetype(type), original);
        expect(
          await _sortStrip(backend, '<b>lock control</b>'),
          'lock control',
        );
        verify();
        _sortExpectLocked(await _sortOutsideWriter(path, nid));
        expect(
          await _templateRawSnapshot(
            (sql, args) => _sortQuery(backend, sql, args),
          ),
          before,
        );
        expect(await _sortServices(backend).getUndoStatus(), undo);
        expect(_templateMedia(f.mediaPath), media);
        expect(f.observed.notetypeUpdateCalls, attempts);
      }, exclusive: true),
    );
    await Future.any<void>([
      entered.future,
      leaseOutcome.then((result) {
        if (result != null) {
          Error.throwWithStackTrace(result.error, result.stack);
        }
        if (!entered.isCompleted) {
          throw StateError('Native lease ended before first real read');
        }
      }),
    ]).timeout(const Duration(seconds: 15));
    var competitorFinished = false;
    // Starting this future through the actual runtime queues the mutation;
    // the wrapper counter increments before the actual Native delegate.
    competitorOutcome = _templateHeldOutcome(f.services.updateNotetype(updated))
        .whenComplete(() => competitorFinished = true);
    await Future<void>.delayed(Duration.zero);
    expect(competitorFinished, isFalse);
    expect(f.observed.notetypeUpdateCalls, attempts);
    release.complete();
    final leaseError = await leaseOutcome.timeout(const Duration(seconds: 45));
    if (leaseError != null) {
      Error.throwWithStackTrace(leaseError.error, leaseError.stack);
    }
    final competingError = await competitorOutcome.timeout(
      const Duration(seconds: 15),
    );
    if (competingError != null) {
      Error.throwWithStackTrace(competingError.error, competingError.stack);
    }
    expect(f.observed.notetypeUpdateCalls, attempts + 1);
    expect((await f.services.getNotetype(type)).config.css, updated.config.css);
    final after = await f.raw();
    expect(after['notes'], before['notes']);
    expect(_templateMedia(f.mediaPath), media);
    await f.close();
    expect(await _templateClosedRaw(f.path), after);
    final positive = await _sortOutsideWriter(f.path, nid);
    expect(positive['outcome'], 'wrote_rolled_back');
    expect(await _templateClosedRaw(f.path), after);
    expect(_templateMedia(f.mediaPath), media);
  } on Object catch (error, stack) {
    primary = error;
    primaryStack = stack;
  } finally {
    if (!release.isCompleted) release.complete();
    try {
      if (leaseOutcome != null) {
        await leaseOutcome.timeout(const Duration(seconds: 45));
      }
      if (competitorOutcome != null) {
        await competitorOutcome.timeout(const Duration(seconds: 15));
      }
      await f.dispose().timeout(const Duration(seconds: 15));
    } on Object catch (error, stack) {
      primary ??= error;
      primaryStack ??= stack;
      _sortLog(
        'A13 lock cleanup retained fixture if unresolved: ${error.runtimeType}',
      );
    }
    if (primary != null) Error.throwWithStackTrace(primary, primaryStack!);
  }
}

String _sortDecode(String cell, String kind) {
  expect(cell.startsWith('$kind:'), isTrue, reason: cell);
  final hex = cell.substring(kind.length + 1);
  final raw = [
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ];
  // Dart utf8.decode strips an initial BOM. Explicitly preserve it and prove
  // the complete byte roundtrip, including a deliberate literal BOM.
  final hasBom =
      raw.length >= 3 && raw[0] == 239 && raw[1] == 187 && raw[2] == 191;
  final value =
      (hasBom ? '\uFEFF' : '') + utf8.decode(raw, allowMalformed: false);
  expect(utf8.encode(value), raw);
  return value;
}

Int64 _sortId(String cell) {
  final text = _sortDecode(cell, 'integer');
  final id = Int64.parseInt(text);
  expect(id.toString(), text);
  return id;
}

Future<List<Int64>> _sortPageIds(
  CoreBackendTransport backend,
  Int64 mid,
) async {
  final ids = <Int64>[];
  Int64? last;
  while (true) {
    final rows = await _sortQuery(
      backend,
      'SELECT typeof(id),CAST(id AS TEXT) FROM notes WHERE mid=CAST(? AS INTEGER) '
      '${last == null ? '' : 'AND id>CAST(? AS INTEGER) '}ORDER BY id LIMIT ?',
      [mid.toString(), if (last != null) last.toString(), 2],
    );
    expect(rows.length, lessThanOrEqualTo(2));
    if (rows.isEmpty) break;
    for (final row in rows) {
      expect(row.length, 2);
      expect(row[0], 'integer');
      final id = Int64.parseInt(row[1] as String);
      expect(id.toString(), row[1]);
      if (last != null) expect(id > last, isTrue);
      ids.add(id);
      last = id;
    }
  }
  expect(
    await _sortQuery(
      backend,
      'SELECT CAST(count(*) AS TEXT) FROM notes WHERE mid=CAST(? AS INTEGER)',
      [mid.toString()],
    ),
    [
      [ids.length.toString()],
    ],
  );
  return ids;
}

Future<void> _sortCheckTypeRaw(
  _TemplateRaw raw,
  notetypes.Notetype type,
) async {
  _expectTemplateRawType(raw, type);
  final id = _templateInteger(type.id);
  expect(raw['fields']!.where((row) => row['ntid'] == id).toList(), [
    for (final (ord, field) in type.fields.indexed)
      {
        'ntid': id,
        'ord': _templateInteger(ord),
        'name': _templateText(field.name),
        'config': _templateBlob(field.config.writeToBuffer()),
      },
  ]);
}

Future<void> _sortCheckConfig(
  CoreBackendTransport backend,
  _TemplateRaw raw,
  bool expected,
) async {
  final matches = raw['config']!
      .where(
        (row) =>
            _templateRawColumn(row, 'key') ==
            _templateText('normalize_note_text'),
      )
      .toList();
  expect(matches.length, lessThanOrEqualTo(1));
  if (matches.isEmpty) {
    expect(expected, isTrue);
  } else {
    expect(
      matches.single['val'],
      _templateBlob(utf8.encode(expected.toString())),
    );
  }
  final all = jsonDecode(
    utf8.decode((await _sortServices(backend).getAllConfig()).json),
  ) as Map;
  expect(all['normalize_note_text'] ?? true, expected);
}

Future<
  ({
    List<Int64> ids,
    Map<Int64, notes.Note> typed,
    Map<Int64, String> selected,
    Map<Int64, int> checksum,
  })
>
_sortPreimage(
  CoreBackendTransport backend,
  _TemplateRaw raw,
  notetypes.Notetype type,
  int target,
) async {
  final services = _sortServices(backend);
  final ids = await _sortPageIds(backend, type.id);
  final typedIds = (await services.searchNotes(
    'mid:${type.id}',
    order: sort_search.SortOrder(none: Empty()),
  )).ids;
  expect(typedIds.toSet().length, typedIds.length);
  expect(typedIds, unorderedEquals(ids));
  final rows = raw['notes']!
      .where((r) => r['mid'] == _templateInteger(type.id))
      .toList();
  expect(rows.map((r) => _sortId(r['id']!)), ids);
  final typed = <Int64, notes.Note>{};
  final selected = <Int64, String>{};
  final checksum = <Int64, int>{};
  for (final row in rows) {
    final id = _sortId(row['id']!);
    final note = await services.getNote(id);
    expect(note.id, id);
    expect(note.notetypeId, type.id);
    expect(row['guid'], _templateText(note.guid));
    expect(row['mod'], _templateInteger(note.mtimeSecs));
    expect(row['usn'], _templateInteger(note.usn));
    expect(note.fields.length, type.fields.length);
    expect(_sortDecode(row['flds']!, 'text'), note.fields.join('\x1f'));
    expect(
      _sortDecode(row['tags']!, 'text'),
      note.tags.isEmpty ? '' : ' ${note.tags.join(' ')} ',
    );
    typed[id] = note;
    final first = await _sortStrip(backend, note.fields.first);
    checksum[id] = sort_models.fieldChecksum(first);
    expect(row['csum'], _templateInteger(checksum[id]!));
    selected[id] = await _sortStrip(backend, note.fields[target]);
  }
  return (ids: ids, typed: typed, selected: selected, checksum: checksum);
}

Future<void> _sortCheckDerived(
  CoreBackendTransport backend,
  _TemplateRaw raw,
  Map<Int64, String> selected,
  Map<Int64, int> checksum,
) async {
  for (final entry in selected.entries) {
    final id = entry.key;
    final value = entry.value;
    final row = _templateRawRow(raw, 'notes', 'id', _templateInteger(id));
    // Real column affinity is applied to the bound expected TEXT; no
    // arbitrary CAST of nonnumeric strings to zero. Assert exact TEXT bytes.
    final actual = await _sortQuery(
      backend,
      'SELECT typeof(sfld), sfld COLLATE BINARY = ?, CAST(csum AS TEXT) '
      'FROM notes WHERE id=CAST(? AS INTEGER)',
      [value, id.toString()],
    );
    expect(actual.single[0], anyOf('integer', 'real', 'text'));
    expect(actual.single[1], 1, reason: 'sfld affinity for $id ($value)');
    expect(actual.single[2], checksum[id].toString());
    expect(row['csum'], _templateInteger(checksum[id]!));
    if (actual.single[0] == 'text') expect(row['sfld'], _templateText(value));
    if (value == '00123') expect(row['sfld'], _templateInteger(123));
    if (value == '1e2') expect(row['sfld'], _templateInteger(100));
    if (value == '') expect(row['sfld'], _templateText(''));
  }
}

void _sortExpectScope(
  _TemplateRaw before,
  _TemplateRaw after,
  notetypes.Notetype prior,
  notetypes.Notetype next,
  Map<Int64, notes.Note> typed,
  int startMillis,
  int endMillis,
) {
  final id = _templateInteger(prior.id);
  final targetIds = typed.keys.map(_templateInteger).toSet();
  for (final (table, _) in _templateRawTables) {
    if (table == 'notetypes') {
      expect(
        after[table]!.where((r) => r['id'] != id).toList(),
        before[table]!.where((r) => r['id'] != id).toList(),
      );
      final old = _templateRawRow(before, table, 'id', id);
      final saved = _templateRawRow(after, table, 'id', id);
      expect(
        _templateWithout(saved, {'config', 'mtime_secs', 'usn'}),
        _templateWithout(old, {'config', 'mtime_secs', 'usn'}),
      );
      expect(saved['config'], _templateBlob(next.config.writeToBuffer()));
      expect(saved['usn'], _templateInteger(-1));
      expect(
        int.parse(_sortDecode(saved['mtime_secs']!, 'integer')),
        inInclusiveRange(startMillis ~/ 1000, endMillis ~/ 1000),
      );
    } else if (table == 'notes') {
      expect(
        after[table]!.where((r) => !targetIds.contains(r['id'])).toList(),
        before[table]!.where((r) => !targetIds.contains(r['id'])).toList(),
      );
      for (final nid in typed.keys) {
        final old = _templateRawRow(before, table, 'id', _templateInteger(nid));
        final saved = _templateRawRow(
          after,
          table,
          'id',
          _templateInteger(nid),
        );
        expect(
          _templateWithout(saved, {'sfld', 'csum', 'mod', 'usn'}),
          _templateWithout(old, {'sfld', 'csum', 'mod', 'usn'}),
        );
        expect(saved['usn'], _templateInteger(-1));
        expect(
          int.parse(_sortDecode(saved['mod']!, 'integer')),
          inInclusiveRange(startMillis ~/ 1000, endMillis ~/ 1000),
        );
      }
    } else if (table == 'col') {
      final old = before[table]!.single;
      final saved = after[table]!.single;
      expect(
        _templateWithout(saved, {'mod', 'scm'}),
        _templateWithout(old, {'mod', 'scm'}),
      );
      for (final key in ['mod', 'scm']) {
        expect(
          int.parse(_sortDecode(saved[key]!, 'integer')),
          inInclusiveRange(startMillis, endMillis),
        );
      }
      expect(
        int.parse(_sortDecode(saved['scm']!, 'integer')),
        greaterThan(int.parse(_sortDecode(saved['ls']!, 'integer'))),
      );
    } else {
      expect(after[table], before[table], reason: table);
    }
  }
}

Future<List<Int64>> _sortExactBrowserOrder(
  CoreBackendTransport backend,
  Int64 mid, {
  required bool cardsMode,
  required bool reverse,
  List<Int64>? actual,
  Int64? excludedOrphan,
}) async {
  if (excludedOrphan != null) {
    expect(actual, isNotNull, reason: 'only valid browser display is filtered');
  }
  final sql = cardsMode
      ? 'SELECT CAST(c.id AS TEXT),typeof(n.sfld)||\':\'||hex(CAST(n.sfld AS BLOB)) FROM cards c JOIN notes n ON c.nid=n.id '
      : 'SELECT CAST(n.id AS TEXT),typeof(n.sfld)||\':\'||hex(CAST(n.sfld AS BLOB)) FROM notes n ';
  final rows = await _sortQuery(
    backend,
    '$sql WHERE n.mid=CAST(? AS INTEGER) '
    '${excludedOrphan == null ? '' : 'AND n.id<>CAST(? AS INTEGER) '}'
    'ORDER BY n.sfld COLLATE NOCASE ${reverse ? 'DESC' : 'ASC'}'
    '${cardsMode ? ', c.ord ${reverse ? 'DESC' : 'ASC'}' : ''}',
    [mid.toString(), if (excludedOrphan != null) excludedOrphan.toString()],
  );
  final map = {
    for (final row in rows) Int64.parseInt(row[0] as String): row[1] as String,
  };
  final order = sort_search.SortOrder(
    builtin: sort_search.SortOrder_Builtin(column: 'noteFld', reverse: reverse),
  );
  final services = _sortServices(backend);
  final ids =
      actual ??
      (cardsMode
              ? await services.searchCards('mid:$mid', order: order)
              : await services.searchNotes('mid:$mid', order: order))
          .ids;
  expect(ids, unorderedEquals(map.keys));
  // Equal sort values need not have a fixed row-ID tie ordering.
  expect(ids.map((id) => map[id]), rows.map((row) => row[1]));
  return ids;
}

// Pinned browser_table.rs rejects a real note with no cards in Note Mode.
// Confirm the exact observed failure at the real BrowserRowForId RPC, not a
// generic status. Any other failure remains red and must be investigated.
Future<void> _sortExpectOrphanBrowserFailure(
  _SortNativeFixture fixture,
  Int64 orphan,
  Future<Object?> Function() read,
) async {
  fixture.lastServiceFailure = null;
  CoreBackendException? failure;
  try {
    await read();
  } on CoreBackendException catch (error) {
    failure = error;
  }
  expect(failure, isNotNull, reason: 'the orphan cannot supply a browser row');
  final actual = failure!;
  final recorded = fixture.lastServiceFailure;
  expect(recorded, isNotNull);
  final rpc = recorded!;
  expect(rpc.service, 29);
  expect(rpc.method, 7);
  expect(rpc.rowId, orphan);
  expect(identical(rpc.error, actual), isTrue);
  expect(actual.status, 2);
  final detail = BackendError.fromBuffer(actual.bytes);
  expect(detail.kind, BackendError_Kind.INVALID_INPUT);
  expect(
    detail.message,
    'Please use the Check Database action, then try again.',
  );
}

// The real Core mode setter is a no-undo config write (and its legitimate
// collection modification stamp). No other physical row may differ. A
// failed mode switch restores cards mode, not the original config metadata.
void _sortExpectBrowserModeOnly(
  _TemplateRaw before,
  _TemplateRaw after, {
  required bool notesMode,
  required int startMillis,
  required int endMillis,
}) {
  const modeKey = 'browserTableShowNotesMode';
  final key = _templateText(modeKey);
  for (final (table, _) in _templateRawTables) {
    if (table == 'config') {
      final oldRows = before[table]!;
      final newRows = after[table]!;
      final oldMode = oldRows.where(
        (row) => _templateRawColumn(row, 'key') == key,
      ).toList();
      final newMode = newRows.singleWhere(
        (row) => _templateRawColumn(row, 'key') == key,
      );
      expect(oldMode.length, lessThanOrEqualTo(1));
      expect(
        newRows.where((row) => !identical(row, newMode)).toList(),
        oldRows.where((row) => _templateRawColumn(row, 'key') != key).toList(),
      );
      expect(
        newMode.keys,
        unorderedEquals(['KEY', 'usn', 'mtime_secs', 'val']),
      );
      expect(
        newMode['val'],
        _templateBlob(utf8.encode(notesMode.toString())),
      );
      expect(newMode['usn'], _templateInteger(-1));
      final time = int.parse(_sortDecode(newMode['mtime_secs']!, 'integer'));
      if (oldMode.isEmpty ||
          oldMode.single.entries.any((e) => newMode[e.key] != e.value)) {
        expect(time, inInclusiveRange(startMillis ~/ 1000, endMillis ~/ 1000));
      }
    } else if (table == 'col') {
      final old = before[table]!.single;
      final saved = after[table]!.single;
      expect(
        _templateWithout(saved, {'mod'}),
        _templateWithout(old, {'mod'}),
      );
      final oldMod = int.parse(_sortDecode(old['mod']!, 'integer'));
      final newMod = int.parse(_sortDecode(saved['mod']!, 'integer'));
      expect(newMod, greaterThanOrEqualTo(oldMod));
      if (newMod != oldMod) {
        expect(newMod, inInclusiveRange(startMillis, endMillis));
      }
    } else {
      expect(after[table], before[table], reason: table);
    }
  }
}

Future<bool> _sortCoreNotesMode(_SortNativeFixture fixture) async {
  final config = jsonDecode(
    utf8.decode((await fixture.services.getAllConfig()).json),
  ) as Map;
  return config['browserTableShowNotesMode'] == true;
}

Future<({Object error, StackTrace stack})?> _sortCleanupFixture(
  _SortNativeFixture fixture,
) async {
  try {
    final closed = await _templateHeldOutcome(fixture.close())
        .timeout(const Duration(seconds: 15));
    if (closed != null) {
      Error.throwWithStackTrace(closed.error, closed.stack);
    }
    await fixture.root.delete(recursive: true);
    return null;
  } on Object catch (error, stack) {
    _sortLog(
      'A13 fixture cleanup failed; retained if unresolved: ${error.runtimeType}',
    );
    return (error: error, stack: stack);
  }
}

Future<void> _sortNativeMutationCharacterization() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final previousPreferences = SharedPreferencesAsyncPlatform.instance;
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final f = _SortNativeFixture(
    await Directory.systemTemp.createTemp('anki-core-sort-mutation-'),
    diagnose: true,
  );
  final other = _SortNativeFixture(
    await Directory.systemTemp.createTemp('anki-core-sort-other-'),
    profile: const ProfileId('sort-other'),
    diagnose: true,
  );
  Object? primary;
  StackTrace? primaryStack;
  try {
    // Both fixtures share all known literal, slash-normalized and resolved
    // path aliases. Capture them before either backend can fail to open.
    final diagnosticPaths = <String>[];
    for (final fixture in [f, other]) {
      fixture.diagnosticPaths = diagnosticPaths;
      fixture.rememberPaths([
        fixture.root.path,
        fixture.root.absolute.path,
        fixture.path,
        fixture.mediaPath,
      ]);
      try {
        fixture.rememberPaths([fixture.root.resolveSymbolicLinksSync()]);
      } on Object {
        // The literal fixture paths remain available for redaction.
      }
    }
    other.mark('seed-other-open');
    await other.open();
    other.mark('seed-other-media-note');
    final otherFilename = (await other.services.addMediaFile(
      media.AddMediaFileRequest(
        desiredName: 'other-sort.png',
        data: [4, 5, 6, 7],
      ),
    )).val;
    await other.add(await other.type('Basic'), [
      'unrelated profile <img src="$otherFilename">',
      'private',
    ]);
    other.mark('seed-other-raw');
    final otherRaw = await other.raw();
    final otherMedia = _templateMedia(other.mediaPath);
    other.mark('seed-other-close');
    await other.close();
    f.mark('seed-main-open');
    await f.open();
    f.mark('seed-main-types');
    final basic = await f.type('Basic');
    final cloze = await f.type('Cloze');
    final outside = await f.type('Basic (and reversed card)');
    f.mark('seed-main-media');
    final filename = (await f.services.addMediaFile(
      media.AddMediaFileRequest(
        desiredName: 'sort-probe.png',
        data: [137, 80, 78, 71, 1, 2, 3],
      ),
    )).val;
    f.mark('seed-main-basic-notes');
    final first = await f.add(basic, [
      'Front Z 中文 <img src="$filename">',
      'Aardvark',
    ]);
    await f.add(basic, ['Front A', 'Zulu <img src="$filename">']);
    await f.add(basic, ['Front B', '00123']);
    await f.add(basic, ['Front C', '1e2']);
    await f.add(basic, ['Front D', '']);
    await f.add(basic, ['Front E', 'Aardvark']);
    f.mark('seed-main-cloze-notes');
    await f.add(cloze, ['{{c1::Cloze B}}', 'Xylophone']);
    await f.add(cloze, ['{{c1::Cloze A}}', '中文']);
    await f.add(cloze, ['{{c1::Cloze C}}', '']);
    f.mark('seed-control-type');
    await f.add(outside, ['Control front', 'Control back']);
    f.mark('seed-card-lookup-and-grade');
    final cid = (await f.services.cardsOfNote(first)).cids.single;
    final controller = CollectionCardBrowserController(f.runtime);
    await (await controller.previewBatch(
      [BrowserRowId.bigInt(BigInt.parse(cid.toString()))],
      BrowserBatchKind.grade,
      '2',
      '',
    )).apply();
    final mediaBefore = _templateMedia(f.mediaPath);
    f.mark('seed-close-before-offline-wide-orphan');
    await f.close();
    const wideNote = 9007199254741991;
    const wideCard = 9007199254741993;
    const orphan = 9007199254741995;
    // Only the closed disposable fixture is seeded by SQL. The actual sort
    // operation below is a real Native UpdateNotetype RPC, not SQL.
    f.mark('offline-wide-orphan-edit');
    final db = sqlite.sqlite3.open(f.path);
    try {
      registerUnicaseCollation(db);
      db.execute('BEGIN IMMEDIATE');
      try {
        db.execute("DELETE FROM config WHERE KEY='normalize_note_text'");
        db.execute('UPDATE notes SET id=? WHERE id=?', [
          wideNote,
          first.toInt(),
        ]);
        db.execute('UPDATE cards SET id=?,nid=? WHERE id=?', [
          wideCard,
          wideNote,
          cid.toInt(),
        ]);
        db.execute('UPDATE revlog SET cid=? WHERE cid=?', [
          wideCard,
          cid.toInt(),
        ]);
        db.execute(
          'INSERT INTO notes(id,guid,mid,mod,usn,tags,flds,sfld,csum,flags,data) SELECT ?,?,mid,mod,usn,tags,flds,sfld,csum,flags,data FROM notes WHERE id=?',
          [orphan, 'sort-orphan-guid', wideNote],
        );
        expect(
          db.select('SELECT id FROM cards WHERE nid=?', [orphan]),
          isEmpty,
        );
        db.execute('COMMIT');
      } on Object {
        db.execute('ROLLBACK');
        rethrow;
      }
    } finally {
      db.close();
    }
    f.mark('offline-raw12-before-reopen');
    final seeded = await _templateClosedRaw(f.path);
    f.mark('reopen-seeded-wide-orphan');
    await f.open();
    f.mark('reopened-raw12-and-card-lookup');
    expect(await f.raw(), seeded);
    expect((await f.services.cardsOfNote(Int64(orphan))).cids, isEmpty);
    expect((await f.services.cardsOfNote(Int64(wideNote))).cids, [
      Int64(wideCard),
    ]);
    expect(
      seeded['revlog']!.any((r) => r['cid'] == _templateInteger(wideCard)),
      isTrue,
    );
    for (final mid in [basic, cloze]) {
      // Missing/default true and explicit true/false are characterized. Set
      // only the disposable fixture config before taking its mutation baseline.
      final normalize = mid == basic;
      final label = mid == basic ? 'Basic' : 'Cloze';
      f.mark('$label normalize-config-preflight');
      if (!normalize) {
        await f.services.setConfigJsonNoUndo(
          'normalize_note_text',
          utf8.encode('true'),
        );
        final explicitTrue = await f.raw();
        await f.runtime.withCoreCollection(
          (backend, _) => _sortCheckConfig(backend, explicitTrue, true),
          exclusive: true,
        );
        await f.services.setConfigJsonNoUndo(
          'normalize_note_text',
          utf8.encode('false'),
        );
      }
      f.mark('$label baseline-raw12-type-undo');
      final before = await f.raw();
      final undoBefore = await f.services.getUndoStatus();
      final original = await f.services.getNotetype(mid);
      expect(original.config.sortFieldIdx, 0);
      final count = f.observed.notetypeUpdateCalls;
      late _TemplateRaw after;
      late notetypes.Notetype confirmed;
      await f.runtime.withCoreCollection((backend, path) async {
        expect(identical(backend, f.runtime.coreBackend), isTrue);
        expect(path, f.path);
        final services = _sortServices(backend);
        f.mark('$label raw-type-config-proof');
        await _sortCheckTypeRaw(before, original);
        await _sortCheckConfig(backend, before, normalize);
        f.mark('$label exact-strip-html-media');
        expect(await _sortStrip(backend, '<b>中</b>'), '中');
        expect(
          await _sortStrip(backend, '<img src="$filename">'),
          ' $filename ',
        );
        f.mark('$label preflight-complete-raw-typed-notes');
        final pre = await _sortPreimage(backend, before, original, 1);
        if (mid == basic) {
          expect(pre.ids, containsAll([Int64(wideNote), Int64(orphan)]));
          expect(pre.typed[Int64(wideNote)]!.fields[0], contains(filename));
        }
        f.mark('$label direct-notes-and-cards-order-before');
        await _sortExactBrowserOrder(
          backend,
          mid,
          cardsMode: false,
          reverse: false,
        );
        await _sortExactBrowserOrder(
          backend,
          mid,
          cardsMode: true,
          reverse: true,
        );
        expect(
          await _templateRawSnapshot(
            (sql, args) => _sortQuery(backend, sql, args),
          ),
          before,
        );
        expect(await services.getUndoStatus(), undoBefore);
        expect(_templateMedia(f.mediaPath), mediaBefore);
        expect(f.observed.notetypeUpdateCalls, count);
        f.mark('$label exact-sort-only-request-and-fresh-type');
        final request = notetypes.Notetype.fromBuffer(original.writeToBuffer())
          ..config.sortFieldIdx = 1;
        final reconstruct = notetypes.Notetype.fromBuffer(
          request.writeToBuffer(),
        );
        if (original.config.hasSortFieldIdx()) {
          reconstruct.config.sortFieldIdx = original.config.sortFieldIdx;
        } else {
          reconstruct.config.clearSortFieldIdx();
        }
        expect(reconstruct, original);
        expect(await services.getNotetype(mid), original);
        final start = DateTime.now().millisecondsSinceEpoch;
        f.mark('$label native-sort-update-dispatch');
        await services.updateNotetype(request);
        f.mark('$label native-sort-update-returned');
        final end = DateTime.now().millisecondsSinceEpoch;
        expect(f.observed.notetypeUpdateCalls, count + 1);
        f.mark('$label full-type-readback');
        confirmed = await services.getNotetype(mid);
        final expected = notetypes.Notetype.fromBuffer(
          confirmed.writeToBuffer(),
        );
        expected.mtimeSecs = original.mtimeSecs;
        expected.usn = original.usn;
        // Scalar proto3 default presence can be omitted by prost. Compare
        // complete type after replacing the two legitimate metadata scalars.
        if (!original.hasMtimeSecs()) expected.clearMtimeSecs();
        if (!original.hasUsn()) expected.clearUsn();
        expect(expected, request);
        f.mark('$label raw12-scope-readback');
        after = await _templateRawSnapshot(
          (sql, args) => _sortQuery(backend, sql, args),
        );
        _sortExpectScope(
          before,
          after,
          original,
          confirmed,
          pre.typed,
          start,
          end,
        );
        await _sortCheckTypeRaw(after, confirmed);
        f.mark('$label derived-sfld-checksum-and-typed-readback');
        await _sortCheckDerived(backend, after, pre.selected, pre.checksum);
        expect(await _sortPageIds(backend, mid), pre.ids);
        for (final entry in pre.typed.entries) {
          final saved = await services.getNote(entry.key);
          expect(saved.id, entry.key);
          expect(saved.guid, entry.value.guid);
          expect(saved.notetypeId, mid);
          expect(saved.fields, entry.value.fields);
          expect(saved.tags, entry.value.tags);
          expect(saved.usn, -1);
        }
        expect(await services.getUndoStatus(), isNot(undoBefore));
        f.mark('$label direct-notes-and-cards-order-after');
        for (final cardsMode in [false, true]) {
          final asc = await _sortExactBrowserOrder(
            backend,
            mid,
            cardsMode: cardsMode,
            reverse: false,
          );
          final desc = await _sortExactBrowserOrder(
            backend,
            mid,
            cardsMode: cardsMode,
            reverse: true,
          );
          expect(asc, unorderedEquals(desc));
          if (mid == basic) {
            expect(asc, contains(cardsMode ? Int64(wideCard) : Int64(orphan)));
          }
        }
        expect(
          await _templateRawSnapshot(
            (sql, args) => _sortQuery(backend, sql, args),
          ),
          after,
        );
      }, exclusive: true);
      expect(_templateMedia(f.mediaPath), mediaBefore);
      f.mark('$label undo-and-raw12');
      await f.services.undoCollection();
      expect(await f.raw(), before);
      expect(await f.services.getNotetype(mid), original);
      f.mark('$label redo-and-raw12');
      await f.services.redoCollection();
      expect(await f.raw(), after);
      expect(await f.services.getNotetype(mid), confirmed);
      f.mark('$label close-and-independent-raw12');
      await f.close();
      expect(await _templateClosedRaw(f.path), after);
      expect(_templateMedia(f.mediaPath), mediaBefore);
      f.mark('$label cold-reopen-raw12-type');
      await f.open();
      expect(await f.raw(), after);
      expect(await f.services.getNotetype(mid), confirmed);
    }
    f.mark('all-sort-mutations-undo-redo-cold-complete');
    expect(await _templateClosedRaw(other.path), otherRaw);
    expect(_templateMedia(other.mediaPath), otherMedia);
    // Actual browser controller mode changes may themselves persist the
    // browserTableShowNotesMode config. Do not mix those writes into the
    // preceding sort-only raw12/Undo/Redo/cold evidence.
    final browser = CollectionCardBrowserController(f.runtime);
    final beforeBrowser = await f.raw();
    final browserUpdates = f.observed.notetypeUpdateCalls;
    final browserStart = DateTime.now().millisecondsSinceEpoch;
    final orphanId = Int64(orphan);
    expect(await _sortCoreNotesMode(f), isFalse);

    // Keep the actual unfiltered entry point. The previous formal Linux App
    // and Windows Native runs reached this exact RPC after both complete
    // sort/Undo/Redo/cold paths and failed because this note has no cards.
    f.mark('browser unfiltered notes mode: actual orphan failure');
    await _sortExpectOrphanBrowserFailure(
      f,
      orphanId,
      () => browser.updateMode(BrowserColumnMode.notes),
    );
    expect(await _sortCoreNotesMode(f), isFalse);
    expect(f.observed.notetypeUpdateCalls, browserUpdates);
    final afterFailedMode = await f.raw();
    _sortExpectBrowserModeOnly(
      beforeBrowser,
      afterFailedMode,
      notesMode: false,
      startMillis: browserStart,
      endMillis: DateTime.now().millisecondsSinceEpoch,
    );
    expect(_templateMedia(f.mediaPath), mediaBefore);
    expect((await f.services.cardsOfNote(orphanId)).cids, isEmpty);
    await f.runtime.withCoreCollection((backend, _) async {
      final complete = await _sortExactBrowserOrder(
        backend,
        basic,
        cardsMode: false,
        reverse: false,
      );
      expect(complete, containsAll([Int64(wideNote), orphanId]));
    }, exclusive: true);

    // Recovery begins with a real valid cards query in the restored mode,
    // excluding only the single known unrenderable note by its exact wide ID.
    // This changes the browser query, never the underlying note collection.
    final validBasicQuery = 'mid:$basic -nid:$orphanId';
    final validCards = await browser.search(validBasicQuery);
    expect(validCards.mode, BrowserColumnMode.cards);
    expect(
      validCards.rows.map((row) => row.id.bigValue),
      contains(BigInt.parse(Int64(wideCard).toString())),
    );
    final validNotes = await browser.updateMode(BrowserColumnMode.notes);
    expect(validNotes.mode, BrowserColumnMode.notes);
    expect(await _sortCoreNotesMode(f), isTrue);
    expect(
      validNotes.rows.map((row) => row.id.bigValue),
      contains(BigInt.parse(Int64(wideNote).toString())),
    );
    expect(
      validNotes.rows.map((row) => row.id.bigValue),
      isNot(contains(BigInt.parse(orphanId.toString()))),
    );

    // Actual notes mode and active columns are now installed by the real
    // controller, so the same orphan must fail an independent direct row read.
    f.mark('browser direct orphan row failure in actual notes mode');
    final beforeOrphanRow = await f.raw();
    final beforeOrphanUndo = await f.services.getUndoStatus();
    await _sortExpectOrphanBrowserFailure(
      f,
      orphanId,
      () => f.services.browserRowForId(orphanId),
    );
    expect(await f.raw(), beforeOrphanRow);
    expect(await f.services.getUndoStatus(), beforeOrphanUndo);
    expect(f.observed.notetypeUpdateCalls, browserUpdates);
    expect(await _sortCoreNotesMode(f), isTrue);
    expect(_templateMedia(f.mediaPath), mediaBefore);

    for (final mode in [BrowserColumnMode.notes, BrowserColumnMode.cards]) {
      f.mark('browser updateMode=${mode.name}, valid current query');
      await browser.updateMode(mode);
      for (final mid in [basic, cloze]) {
        f.mark('browser search mode=${mode.name} mid=$mid');
        await browser.search(mid == basic ? validBasicQuery : 'mid:$mid');
        for (final reverse in [false, true]) {
          f.mark('browser sort mode=${mode.name} mid=$mid reverse=$reverse');
          final view = await browser.updateSort(
            BrowserSortCollectionOrdering(key: 'noteFld', reverse: reverse),
          );
          expect(view.mode, mode);
          expect(view.rows, isNotEmpty);
          final actual = view.rows
              .map((r) => Int64.parseInt(r.id.bigValue.toString()))
              .toList();
          await f.runtime.withCoreCollection(
            (backend, _) => _sortExactBrowserOrder(
              backend,
              mid,
              cardsMode: mode == BrowserColumnMode.cards,
              reverse: reverse,
              actual: actual,
              excludedOrphan: mid == basic ? orphanId : null,
            ),
            exclusive: true,
          );
          if (mid == basic) {
            expect(
              actual,
              contains(
                mode == BrowserColumnMode.cards
                    ? Int64(wideCard)
                    : Int64(wideNote),
              ),
            );
            if (mode == BrowserColumnMode.notes) {
              expect(actual, isNot(contains(orphanId)));
            }
            expect(
              view.rows.any(
                (row) => row.cells['noteFld']?.contains('Aardvark') ?? false,
              ),
              isTrue,
            );
            final wide = BigInt.parse(
              (mode == BrowserColumnMode.cards ? wideCard : wideNote).toString(),
            );
            expect(
              view.rows
                  .singleWhere((row) => row.id.bigValue == wide)
                  .cells['noteFld'],
              contains('Aardvark'),
            );
          } else {
            expect(
              view.rows.any(
                (row) => row.cells['noteFld']?.contains('Xylophone') ?? false,
              ),
              isTrue,
            );
          }
        }
      }
    }
    // The filtered display never removed the orphan, changed any note or
    // card, or issued another type mutation. Complete direct note search still
    // includes it with its derived sort value and exact physical raw row.
    expect(f.observed.notetypeUpdateCalls, browserUpdates);
    expect((await f.services.cardsOfNote(orphanId)).cids, isEmpty);
    await f.runtime.withCoreCollection((backend, _) async {
      for (final reverse in [false, true]) {
        final complete = await _sortExactBrowserOrder(
          backend,
          basic,
          cardsMode: false,
          reverse: reverse,
        );
        expect(complete, containsAll([Int64(wideNote), orphanId]));
      }
    }, exclusive: true);
    expect(await _sortCoreNotesMode(f), isFalse);
    final afterBrowser = await f.raw();
    _sortExpectBrowserModeOnly(
      beforeBrowser,
      afterBrowser,
      notesMode: false,
      startMillis: browserStart,
      endMillis: DateTime.now().millisecondsSinceEpoch,
    );
    expect(_templateMedia(f.mediaPath), mediaBefore);
    expect(await _templateClosedRaw(other.path), otherRaw);
    expect(_templateMedia(other.mediaPath), otherMedia);
    f.mark('browser-checks-complete');
  } on Object catch (error, stack) {
    primary = error;
    primaryStack = stack;
    _sortLog('A13 sort primary failure at ${f.stage}; other=${other.stage}');
  } finally {
    for (final fixture in [f, other]) {
      final cleanup = await _sortCleanupFixture(fixture);
      if (cleanup != null) {
        primary ??= cleanup.error;
        primaryStack ??= cleanup.stack;
      }
    }
    SharedPreferencesAsyncPlatform.instance = previousPreferences;
    if (primary != null) {
      Error.throwWithStackTrace(primary, primaryStack!);
    }
  }
}

List<int> _sortMoveFirstWireField(List<int> bytes) {
  // Stock Basic's first present config field is length-delimited CSS tag3.
  expect(bytes.first, 0x1a);
  var pos = 1;
  var length = 0;
  var shift = 0;
  while (true) {
    final b = bytes[pos++];
    length |= (b & 127) << shift;
    if (b < 128) break;
    shift += 7;
    expect(shift, lessThan(35));
  }
  final end = pos + length;
  expect(end, lessThan(bytes.length));
  return [...bytes.sublist(end), ...bytes.sublist(0, end)];
}

const _sortMalformedKinds = [
  'unknown',
  'duplicate',
  'default',
  'order',
  'enum',
  'field-unknown',
  'template-unknown',
  'tags',
  'utf8',
  'storage',
  'control',
  'decomposed',
  'count',
  'config',
];

Future<void> _sortMalformedCharacterization(String kind) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Each registered test has its own disposable fixture; failures cannot
  // suppress the other thirteen independent physical preimages.
  {
    final f = _SortNativeFixture(
      await Directory.systemTemp.createTemp('anki-core-sort-raw-$kind-'),
    );
    Object? primary;
    StackTrace? primaryStack;
    try {
      await f.open();
      final mid = await f.type('Basic');
      final nid = await f.add(mid, ['known front', 'known back']);
      final type = await f.services.getNotetype(mid);
      final mediaBefore = _templateMedia(f.mediaPath);
      await f.close();
      final canonical = await _templateClosedRaw(f.path);
      final db = sqlite.sqlite3.open(f.path);
      try {
        registerUnicaseCollation(db);
        switch (kind) {
          case 'unknown':
          case 'duplicate':
          case 'default':
          case 'order':
          case 'enum':
            final bytes = type.config.writeToBuffer();
            final suffix = switch (kind) {
              'unknown' => [0xa0, 0x06, 1],
              // Explicit sort-field scalar twice; default kind explicitly set.
              'duplicate' => [0x10, 0, 0x10, 0],
              'default' => [0x08, 0],
              _ => [0x08, 127],
            };
            final replacement = kind == 'order'
                ? _sortMoveFirstWireField(bytes)
                : [...bytes, ...suffix];
            db.execute('UPDATE notetypes SET config=? WHERE id=?', [
              Uint8List.fromList(replacement),
              mid.toInt(),
            ]);
          case 'field-unknown':
            db.execute('UPDATE fields SET config=? WHERE ntid=? AND ord=0', [
              Uint8List.fromList([
                ...type.fields.first.config.writeToBuffer(),
                0xa0,
                0x06,
                1,
              ]),
              mid.toInt(),
            ]);
          case 'template-unknown':
            db.execute('UPDATE templates SET config=? WHERE ntid=? AND ord=0', [
              Uint8List.fromList([
                ...type.templates.first.config.writeToBuffer(),
                0xa0,
                0x06,
                1,
              ]),
              mid.toInt(),
            ]);
          case 'tags':
            db.execute('UPDATE notes SET tags=? WHERE id=?', [
              '  canonical\u3000sort::fixture  ',
              nid.toInt(),
            ]);
          case 'utf8':
            db.execute(
              "UPDATE notes SET flds=CAST(X'FF1F6261636B' AS TEXT) WHERE id=?",
              [nid.toInt()],
            );
          case 'storage':
            db.execute('UPDATE notes SET flds=? WHERE id=?', [
              Uint8List.fromList(utf8.encode('known front\x1fknown back')),
              nid.toInt(),
            ]);
          case 'control':
            db.execute('UPDATE notes SET flds=? WHERE id=?', [
              'known\u0001front\x1fknown back',
              nid.toInt(),
            ]);
          case 'decomposed':
            db.execute('UPDATE notes SET flds=? WHERE id=?', [
              'e\u0301\x1fknown back',
              nid.toInt(),
            ]);
          case 'count':
            db.execute('UPDATE notes SET flds=? WHERE id=?', [
              'one field only',
              nid.toInt(),
            ]);
          case 'config':
            db.execute(
              'INSERT OR REPLACE INTO config(KEY,usn,mtime_secs,val) VALUES(?,?,?,?)',
              [
                'normalize_note_text',
                -1,
                1,
                Uint8List.fromList(utf8.encode('"not-a-bool"')),
              ],
            );
        }
      } finally {
        db.close();
      }
      final raw = await _templateClosedRaw(f.path);
      expect(raw, isNot(canonical), reason: kind);
      Object? openError;
      try {
        await f.open();
      } on CoreBackendException catch (error) {
        openError = error;
      }
      if (openError != null) {
        _sortLog('A13 malformed $kind actual Core open refusal: $openError');
        expect(f.observed.notetypeUpdateCalls, 0);
        await f.close();
        expect(
          await _templateClosedRaw(f.path),
          raw,
          reason: 'open refusal must not repair $kind silently',
        );
        expect(_templateMedia(f.mediaPath), mediaBefore);
        return;
      }
      final live = await f.raw();
      expect(
        live,
        raw,
        reason: 'actual Core open changed physical preimage $kind',
      );
      Object? readError;
      notetypes.Notetype? actualType;
      notes.Note? actualNote;
      try {
        actualType = await f.services.getNotetype(mid);
        actualNote = await f.services.getNote(nid);
      } on CoreBackendException catch (error) {
        readError = error;
      }
      if (readError != null) {
        _sortLog('A13 malformed $kind actual typed refusal: $readError');
      } else {
        final typed = actualNote!;
        final row = _templateRawRow(live, 'notes', 'id', _templateInteger(nid));
        if ([
          'unknown',
          'duplicate',
          'default',
          'order',
          'enum',
        ].contains(kind)) {
          final physical = _templateRawRow(
            live,
            'notetypes',
            'id',
            _templateInteger(mid),
          )['config'];
          // Unknown enum may survive prost but Dart cannot treat its unknown
          // value as the default known type; exact raw byte/known projection
          // distinction is the characterization, not an unsafe update.
          expect(physical, isNot(_templateBlob(type.config.writeToBuffer())));
          if (kind != 'enum') {
            expect(
              physical,
              isNot(_templateBlob(actualType!.config.writeToBuffer())),
            );
          } else {
            expect(
              actualType!.config.writeToBuffer(),
              isNot(type.config.writeToBuffer()),
            );
          }
        } else if (kind == 'field-unknown' || kind == 'template-unknown') {
          final table = kind == 'field-unknown' ? 'fields' : 'templates';
          final rawConfig = live[table]!.singleWhere(
            (r) =>
                r['ntid'] == _templateInteger(mid) &&
                r['ord'] == _templateInteger(0),
          )['config'];
          final typedConfig = kind == 'field-unknown'
              ? actualType!.fields.first.config.writeToBuffer()
              : actualType!.templates.first.config.writeToBuffer();
          expect(rawConfig, isNot(_templateBlob(typedConfig)));
        } else if (kind == 'tags') {
          expect(
            row['tags'],
            isNot(_templateText(' ${typed.tags.join(' ')} ')),
          );
          expect(typed.tags, ['canonical', 'sort::fixture']);
        } else if (kind == 'utf8' || kind == 'storage') {
          expect(row['flds'], isNot(_templateText(typed.fields.join('\x1f'))));
        } else if (kind == 'control') {
          expect(typed.fields.first, contains('\u0001'));
        } else if (kind == 'decomposed') {
          expect(typed.fields.first, 'e\u0301');
        } else if (kind == 'count') {
          expect(typed.fields.length, isNot(type.fields.length));
        } else {
          final cfg = live['config']!.singleWhere(
            (r) =>
                _templateRawColumn(r, 'key') ==
                _templateText('normalize_note_text'),
          );
          expect(cfg['val'], _templateBlob(utf8.encode('"not-a-bool"')));
          final all = jsonDecode(
            utf8.decode((await f.services.getAllConfig()).json),
          ) as Map;
          expect(all['normalize_note_text'], isNot(isA<bool>()));
        }
        _sortLog(
          'A13 malformed $kind decoded with distinct physical preimage',
        );
      }
      expect(f.observed.notetypeUpdateCalls, 0);
      expect(await f.raw(), raw);
      expect(_templateMedia(f.mediaPath), mediaBefore);
      await f.close();
      expect(await _templateClosedRaw(f.path), raw);
      expect(_templateMedia(f.mediaPath), mediaBefore);
    } on Object catch (error, stack) {
      primary = error;
      primaryStack = stack;
    } finally {
      final cleanup = await _sortCleanupFixture(f);
      if (cleanup != null) {
        primary ??= cleanup.error;
        primaryStack ??= cleanup.stack;
      }
      if (primary != null) {
        Error.throwWithStackTrace(primary, primaryStack!);
      }
    }
  }
}

// All production paths below use the receipt returned by the real editor
// controller. SQL writes are limited to closed disposable fixture setup.
Future<_SortNativeFixture> _sortProductFixture(String label) async {
  final dir = await Directory.systemTemp.createTemp('anki-product-sort-$label-');
  // Core reports the actual SQLite absolute pathname.
  return _SortNativeFixture(Directory(await dir.resolveSymbolicLinks()));
}

CardTemplateCoreSortFieldPort _sortProductAccess(CardTemplateEditorDocument doc) {
  expect(doc.sortField, isA<CardTemplateCoreSortFieldPort>());
  expect(doc.coreSave, isNotNull);
  return doc.sortField! as CardTemplateCoreSortFieldPort;
}

String _sortProductBits(double value) {
  final data=ByteData(8)..setFloat64(0,value,Endian.big);
  return _templateHex(data.buffer.asUint8List());
}

Map<String,({String bits,String castText,String dataHex})> _sortProductPhysicalReal(
  String file,Int64 mid,
) {
  final db=sqlite.sqlite3.open(file,mode:sqlite.OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    return {
      for(final row in db.select(
          "SELECT id,typeof(sfld) AS kind,sfld,hex(CAST(sfld AS BLOB)) AS projected,CASE WHEN length(CAST(data AS BLOB))<16 THEN hex(CAST(data AS BLOB)) ELSE 'large-preserved-by-raw12' END AS datahex FROM notes WHERE mid=? ORDER BY id",
          [mid.toInt()]))
        (row['id'] as int).toString():(
          bits:_sortProductBits(row['sfld'] as double),
          castText:row['projected'] as String,
          dataHex:row['datahex'] as String,
        ),
    };
  } finally {
    db.close();
  }
}

Future<Map<String,({String bits,String castText,String dataHex})>> _sortProductLiveReal(
  _SortNativeFixture f,Int64 mid,
) => f.runtime.withCoreCollection((backend,actualPath) async {
  expect(actualPath,f.path);
  final answer=await backend.runServiceMethod(15,5,sort_generic.Json(json:utf8.encode(jsonEncode({
    'kind':'query',
    'sql':"SELECT id,typeof(sfld),sfld,hex(CAST(sfld AS BLOB)),CASE WHEN length(CAST(data AS BLOB))<16 THEN hex(CAST(data AS BLOB)) ELSE 'large-preserved-by-raw12' END FROM notes WHERE mid=CAST(? AS INTEGER) ORDER BY id",
    'args':[mid.toString()], 'first_row_only':false,
  }))).writeToBuffer());
  final response=sort_db.DbResponse.fromBuffer(answer);
  expect(response.hasResult(),isTrue);
  expect(response.startIndex,Int64.ZERO);
  expect(response.rowCount,response.result.rows.length);
  expect(response.rowCount,5);
  final result=<String,({String bits,String castText,String dataHex})>{};
  for(final row in response.result.rows){
    expect(row.fields.length,5);
    expect(row.fields[0].whichData(),sort_db.SqlValue_Data.longValue);
    expect(row.fields[1].stringValue,'real');
    expect(row.fields[2].whichData(),sort_db.SqlValue_Data.doubleValue);
    result[row.fields[0].longValue.toString()]=(
      bits:_sortProductBits(row.fields[2].doubleValue),
      castText:row.fields[3].stringValue,
      dataHex:row.fields[4].stringValue,
    );
  }
  return result;
},exclusive:true);


// The production check promises actual SQLite numeric semantics, not that
// INTEGER and REAL equality identifies a storage class. A separate genuine
// SQLite INTEGER-affinity table gives an independent stored-class oracle for
// each synthetic value, including the floating-point boundary cases.
Future<void> _sortProductDerivedAffinity(
  _SortNativeFixture f,Map<Int64,String> selected,
) async {
  final reference=sqlite.sqlite3.openInMemory();
  try {
    reference.execute('CREATE TABLE expected(v INTEGER NOT NULL)');
    await f.runtime.withCoreCollection((backend,_) async {
      for(final entry in selected.entries){
        reference.execute('DELETE FROM expected');
        reference.execute('INSERT INTO expected(v) VALUES(?)',[entry.value]);
        final expected=reference.select('SELECT typeof(v) AS kind,v,hex(CAST(v AS BLOB)) AS raw FROM expected').single;
        final answer=await backend.runServiceMethod(15,5,sort_generic.Json(json:utf8.encode(jsonEncode({
          'kind':'query',
          'sql':"SELECT typeof(sfld),CASE WHEN typeof(sfld)='text' THEN hex(CAST(sfld AS BLOB)) ELSE sfld END FROM main.notes WHERE id=CAST(? AS INTEGER)",
          'args':[entry.key.toString()], 'first_row_only':false,
        }))).writeToBuffer());
        final actual=sort_db.DbResponse.fromBuffer(answer);
        expect(actual.hasResult(),isTrue);
        expect(actual.rowCount,1);
        expect(actual.startIndex,Int64.ZERO);
        final row=actual.result.rows.single.fields;
        expect(row.length,2);
        expect(row[0].stringValue,expected['kind']);
        switch(expected['kind']){
          case 'integer':
            expect(row[1].whichData(),sort_db.SqlValue_Data.longValue);
            expect(row[1].longValue,Int64(expected['v'] as int));
          case 'real':
            expect(row[1].whichData(),sort_db.SqlValue_Data.doubleValue);
            expect(_sortProductBits(row[1].doubleValue),_sortProductBits(expected['v'] as double));
          case 'text':
            expect(row[1].whichData(),sort_db.SqlValue_Data.stringValue);
            expect(row[1].stringValue,expected['raw']);
          default:
            fail('Unexpected independent SQLite affinity class');
        }
      }
    },exclusive:true);
  } finally {
    reference.close();
  }
}

// This success fixture uses two actual SQLite builds, which can render the
// same finite REAL differently in CAST AS TEXT/BLOB. Preserve every raw12
// cell, replacing only proven REAL projections with actual IEEE-754 bits.
typedef _SortProductRealCell = ({Int64 id, double value, String projected});

const _sortProductAllRealSql =
    "SELECT id,typeof(sfld),sfld,hex(CAST(sfld AS BLOB)) "
    "FROM main.notes WHERE typeof(sfld)='real' ORDER BY id";

Future<_TemplateRaw> _sortProductExactRaw(
  _TemplateQuery query,
  Future<List<_SortProductRealCell>> Function() queryReal,
) async {
  final raw = await _templateRawSnapshot(query);
  final realCells = <String, Map<String, String>>{};
  for (final (table, _) in _templateRawTables) {
    final rows = raw[table]!;
    final count = await query('SELECT CAST(count(*) AS TEXT) FROM main.$table', []);
    final columns = await query(
      "SELECT name FROM pragma_table_info(?, 'main') ORDER BY cid", [table],
    );
    expect(count.length, 1);
    expect(count.single.length, 1);
    expect(rows.length, int.parse(count.single.single as String));
    final names = columns.map((row) => row.single as String).toList();
    expect(names, isNotEmpty);
    for (final row in rows) {
      expect(row.keys.toList(), names);
      for (final cell in row.entries) {
        if (cell.value.startsWith('real:')) {
          // The full actual fixture must prove this scope, never silently
          // ignore a REAL in a different row or column.
          expect(table, 'notes');
          expect(cell.key, 'sfld');
          final id = row['id']!;
          expect(id.startsWith('integer:'), isTrue);
          expect(realCells.containsKey(id), isFalse);
          realCells[id] = row;
        }
      }
    }
  }
  final typed = await queryReal();
  expect(typed.length, realCells.length);
  final seen = <String>{};
  for (final cell in typed) {
    final id = _templateInteger(cell.id);
    expect(seen.add(id), isTrue);
    final row = realCells[id];
    expect(row, isNotNull);
    expect(cell.value.isFinite, isTrue);
    // Tie the independently typed row to the same engine's original exact
    // projection, not the other SQLite build's rendering of that value.
    expect(row!['sfld'], 'real:${cell.projected}');
    row['sfld'] = 'real:${_sortProductBits(cell.value)}';
  }
  expect(seen, realCells.keys.toSet());
  return raw;
}

Future<List<_SortProductRealCell>> _sortProductExactLiveReal(
  CoreBackendTransport backend,
  void Function() verifyOwner,
) async {
  verifyOwner();
  final bytes = await backend.runServiceMethod(
    15, 5,
    sort_generic.Json(json: utf8.encode(jsonEncode({
      'kind': 'query',
      'sql': _sortProductAllRealSql,
      'args': <Object?>[],
      'first_row_only': false,
    }))).writeToBuffer(),
  );
  final first = sort_db.DbResponse.fromBuffer(bytes);
  final seq = first.sequenceNumber;
  final cached = first.rowCount > first.result.rows.length;
  final rows = <sort_db.Row>[];
  Object? primary;
  StackTrace? primaryStack;
  const pageLimit = 2 * 1024 * 1024;
  try {
    verifyOwner();
    expect(bytes.length, lessThanOrEqualTo(pageLimit));
    expect(first.hasResult(), isTrue);
    expect(first.startIndex, Int64.ZERO);
    expect(first.rowCount, greaterThanOrEqualTo(0));
    expect(first.result.rows.length, lessThanOrEqualTo(first.rowCount));
    rows.addAll(first.result.rows);
    while (rows.length < first.rowCount) {
      verifyOwner();
      final pageBytes = await backend.runServiceMethod(
        15, 10,
        sort_db.GetNextResultPageRequest(
          sequence: seq, index: Int64(rows.length),
        ).writeToBuffer(),
      );
      verifyOwner();
      expect(pageBytes.length, lessThanOrEqualTo(pageLimit));
      final page = sort_db.DbResponse.fromBuffer(pageBytes);
      expect(page.hasResult(), isTrue);
      expect(page.sequenceNumber, seq);
      expect(page.rowCount, first.rowCount);
      expect(page.startIndex, Int64(rows.length));
      expect(page.result.rows, isNotEmpty);
      expect(rows.length + page.result.rows.length,
          lessThanOrEqualTo(first.rowCount));
      rows.addAll(page.result.rows);
    }
    expect(rows.length, first.rowCount);
    return rows.map((row) {
      final fields = row.fields;
      expect(fields.length, 4);
      expect(fields[0].whichData(), sort_db.SqlValue_Data.longValue);
      expect(fields[1].whichData(), sort_db.SqlValue_Data.stringValue);
      expect(fields[1].stringValue, 'real');
      expect(fields[2].whichData(), sort_db.SqlValue_Data.doubleValue);
      expect(fields[3].whichData(), sort_db.SqlValue_Data.stringValue);
      return (id: fields[0].longValue, value: fields[2].doubleValue,
          projected: fields[3].stringValue);
    }).toList();
  } on Object catch (error, stack) {
    primary = error;
    primaryStack = stack;
    rethrow;
  } finally {
    if (cached) {
      try {
        verifyOwner();
        await backend.runServiceMethod(
          15, 9, sort_generic.Int32(val: seq).writeToBuffer(),
        );
        verifyOwner();
      } on Object catch (error, stack) {
        // Preserve the initial actual fixture error if cleanup also fails.
        if (primary != null) {
          Error.throwWithStackTrace(primary, primaryStack!);
        }
        Error.throwWithStackTrace(error, stack);
      }
    }
  }
}

Future<_TemplateRaw> _sortProductExactLiveRaw(_SortNativeFixture f) {
  final runtime = f.runtime;
  final owner = runtime.coreBackend;
  final lifecycle = runtime.pendingCollectionLifecycle;
  final epoch = runtime.coreAdvisoryEpoch;
  return runtime.withCoreCollection((backend, actualPath) async {
    void verifyOwner() {
      expect(identical(owner, backend), isTrue);
      expect(identical(owner, runtime.coreBackend), isTrue);
      expect(runtime.openProfileId, f.profile);
      expect(actualPath, f.path);
      expect(identical(runtime.pendingCollectionLifecycle, lifecycle), isTrue);
      expect(identical(runtime.coreAdvisoryEpoch, epoch), isTrue);
      expect(runtime.coreAdvisoryReady, isTrue);
    }

    verifyOwner();
    final result = await _sortProductExactRaw((sql, args) async {
      verifyOwner();
      expect(sql.startsWith('SELECT '), isTrue);
      final bytes = await backend.runDbCommand(Uint8List.fromList(
        utf8.encode(jsonEncode({
          'kind': 'query', 'sql': sql, 'args': args, 'first_row_only': false,
        })),
      ));
      verifyOwner();
      return (jsonDecode(utf8.decode(bytes)) as List)
          .map((row) => (row as List).cast<Object?>()).toList();
    }, () => _sortProductExactLiveReal(backend, verifyOwner));
    verifyOwner();
    return result;
  }, exclusive: true);
}

Future<_TemplateRaw> _sortProductExactClosedRaw(String path) async {
  final db = sqlite.sqlite3.open(path, mode: sqlite.OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    expect(db.select('PRAGMA quick_check').single.values.single, 'ok');
    // Both the entire byte snapshot and typed REAL rows use this exact
    // independent read-only connection to the same closed physical file.
    return await _sortProductExactRaw(
      (sql, args) async => [
        for (final row in db.select(sql, args)) row.values.toList(),
      ],
      () async => db.select(_sortProductAllRealSql).map((row) {
        expect(row.values.length, 4);
        expect(row.values[1], 'real');
        return (
          id: Int64(row.values[0] as int),
          value: row.values[2] as double,
          projected: row.values[3] as String,
        );
      }).toList(),
    );
  } finally {
    db.close();
  }
}

Map<String, ({String bits, String dataHex})> _sortProductRealComparable(
  Map<String, ({String bits, String castText, String dataHex})> input,
) => {
  for (final entry in input.entries)
    entry.key: (bits: entry.value.bits, dataHex: entry.value.dataHex),
};

const _sortPinnedSqliteSource =
    '2025-05-07 10:39:52 17144570b0d96ae63cd6f3edca39e27ebd74925252bbaf6723bcb2f6b4861fb1';

const _sortUnsafeRealValues = [
  (label: 'fractional adjacent', value: '1.0000000000000002'),
  (label: 'negative pi', value: '-3.141592653589793'),
  (label: 'subnormal', value: '5e-324'),
  (label: 'large finite', value: '1e300'),
  (label: 'positive signed64 overflow', value: '9223372036854775808'),
  (label: 'rounded positive real boundary', value: '9223372036854775807.0'),
  (label: 'negative real boundary', value: '-9223372036854775808.0'),
  (label: 'negative signed64 overflow', value: '-9223372036854775809'),
];

Future<void> _sortProductRealRejected(String value, {required bool old}) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final f = await _sortProductFixture(old ? 'old-real-reject' : 'new-real-reject');
  Object? primary;
  StackTrace? primaryStack;
  try {
    await f.open();
    final mid = await f.type('Basic');
    final mediaFile = (await f.services.addMediaFile(
      media.AddMediaFileRequest(desiredName: 'safe-real-refusal.png', data: [7,8,9]),
    )).val;
    final nid = await f.add(mid, old
        ? [value, 'Safe <img src="$mediaFile">']
        : ['Safe <img src="$mediaFile">', value]);
    final baseline = await _sortProductExactLiveRaw(f);
    final note = _templateRawRow(baseline, 'notes', 'id', _templateInteger(nid));
    expect(note['sfld']!.startsWith(old ? 'real:' : 'text:'), isTrue);
    final original = await f.services.getNotetype(mid);
    final undo = await f.services.getUndoStatus();
    final mediaBefore = _templateMedia(f.mediaPath);
    final attempts = f.observed.notetypeUpdateCalls;
    final controller = CollectionCardBrowserController(f.runtime);
    final document = await controller.loadNotetypeTemplates(mid);
    final access = _sortProductAccess(document);
    var dispatches = 0;
    await expectLater(
      access.changeSortFieldWithProgress(
        1, () {}, (_, _, _) {}, () { dispatches++; },
      ),
      throwsA(isA<CardTemplateCoreSortRejected>().having(
        (error) => error.toString(), 'explicit Core numeric undo refusal',
        contains('cannot safely undo or redo'),
      )),
    );
    expect(dispatches, 0);
    expect(f.observed.notetypeUpdateCalls, attempts);
    expect(access.isCurrent, isTrue);
    expect(document.coreSave!.isCurrent, isTrue);
    expect(await f.services.getNotetype(mid), original);
    expect(await f.services.getUndoStatus(), undo);
    expect(await _sortProductExactLiveRaw(f), baseline);
    expect(_templateMedia(f.mediaPath), mediaBefore);
    await f.close();
    expect(await _sortProductExactClosedRaw(f.path), baseline);
    expect(_templateMedia(f.mediaPath), mediaBefore);
  } on Object catch (error, stack) {
    primary = error;
    primaryStack = stack;
  } finally {
    final cleanup = await _sortCleanupFixture(f);
    if (cleanup != null) {
      primary ??= cleanup.error;
      primaryStack ??= cleanup.stack;
    }
    if (primary != null) Error.throwWithStackTrace(primary, primaryStack!);
  }
}

Future<void> _sortProductUnknownEngine(String fault) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final f = await _sortProductFixture('unknown-engine');
  Object? primary;
  StackTrace? primaryStack;
  try {
    await f.open();
    final mid = await f.type('Basic');
    final mediaFile = (await f.services.addMediaFile(
      media.AddMediaFileRequest(desiredName: 'unknown-engine.png', data: [1,2,3]),
    )).val;
    await f.add(mid, ['Known <img src="$mediaFile">', 'Safe']);
    final baseline = await _sortProductExactLiveRaw(f);
    final original = await f.services.getNotetype(mid);
    final undo = await f.services.getUndoStatus();
    final mediaBefore = _templateMedia(f.mediaPath);
    final attempts = f.observed.notetypeUpdateCalls;
    final document = await CollectionCardBrowserController(f.runtime)
        .loadNotetypeTemplates(mid);
    final access = _sortProductAccess(document);
    // Fault injection after the genuine native SELECT response: this tests
    // rejection of an unverified response, not an alternate installed engine.
    f.observed.sortUndoEngineFault = fault;
    var dispatches = 0;
    await expectLater(
      access.changeSortFieldWithProgress(
        1, () {}, (_, _, _) {}, () { dispatches++; },
      ),
      throwsA(isA<CardTemplateCoreSortRejected>().having(
        (error) => error.toString(), 'explicit engine refusal',
        contains('could not be verified for safe sorting'),
      )),
    );
    expect(f.observed.sortUndoEngineFaultHits, 1);
    expect(f.observed.sortUndoEngineFault, isNull);
    expect(dispatches, 0);
    expect(f.observed.notetypeUpdateCalls, attempts);
    expect(document.coreSave!.isCurrent, isTrue);
    expect(await f.services.getNotetype(mid), original);
    expect(await f.services.getUndoStatus(), undo);
    expect(await _sortProductExactLiveRaw(f), baseline);
    expect(_templateMedia(f.mediaPath), mediaBefore);
    await f.close();
    expect(await _sortProductExactClosedRaw(f.path), baseline);
    expect(_templateMedia(f.mediaPath), mediaBefore);
  } on Object catch (error, stack) {
    primary = error;
    primaryStack = stack;
  } finally {
    final cleanup = await _sortCleanupFixture(f);
    if (cleanup != null) {
      primary ??= cleanup.error;
      primaryStack ??= cleanup.stack;
    }
    if (primary != null) Error.throwWithStackTrace(primary, primaryStack!);
  }
}

Future<void> _sortStockRealRedoCharacterization() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final f = await _sortProductFixture('stock-real-redo-characterization');
  Object? primary;
  StackTrace? primaryStack;
  try {
    await f.open();
    final mid = await f.type('Basic');
    final fractional = await f.add(mid, ['Fractional','1.0000000000000002']);
    await f.add(mid, ['Exact integer boundary','9007199254740992.0']);
    await f.add(mid, ['Subnormal','5e-324']);
    final negative = await f.add(mid, ['Negative finite','-3.141592653589793']);
    await f.add(mid, ['Large finite','1e300']);
    final outside = await f.type('Basic (and reversed card)');
    await f.add(outside, ['1.0000000000000004', 'Unrelated']);
    final baseline = await _sortProductExactLiveRaw(f);
    final mediaBefore = _templateMedia(f.mediaPath);
    final prior = await f.services.getNotetype(mid);
    final expected = await f.runtime.withCoreCollection(
      (backend, _) => _sortPreimage(backend, baseline, prior, 1),
      exclusive: true,
    );
    final updated = notetypes.Notetype.fromBuffer(prior.writeToBuffer())
      ..config.sortFieldIdx = 1;
    final attempts = f.observed.notetypeUpdateCalls;
    final start = DateTime.now().millisecondsSinceEpoch;
    // Direct pinned stock RPC, deliberately not the guarded product path.
    await f.services.updateNotetype(updated);
    final end = DateTime.now().millisecondsSinceEpoch;
    expect(f.observed.notetypeUpdateCalls, attempts + 1);
    final actual = await f.services.getNotetype(mid);
    final exact = notetypes.Notetype.fromBuffer(updated.writeToBuffer())
      ..mtimeSecs = actual.mtimeSecs
      ..usn = actual.usn;
    expect(actual, exact);
    final after = await _sortProductExactLiveRaw(f);
    _sortExpectScope(baseline, after, prior, actual, expected.typed, start, end);
    await f.runtime.withCoreCollection((backend, _) async {
      await _sortCheckDerived(backend, after, expected.selected, expected.checksum);
      await _sortCheckTypeRaw(after, actual);
    }, exclusive: true);
    await _sortProductDerivedAffinity(f, expected.selected);
    expect(_templateRawRow(after, 'notes', 'id', _templateInteger(fractional))['sfld'],
        'real:3FF0000000000001');
    expect(_templateRawRow(after, 'notes', 'id', _templateInteger(negative))['sfld'],
        'real:C00921FB54442D18');
    await f.services.undoCollection();
    expect(await _sortProductExactLiveRaw(f), baseline);
    expect(await f.services.getNotetype(mid), prior);
    await f.services.redoCollection();
    final redone = await _sortProductExactLiveRaw(f);
    // This MUST NOT be counted as feature success. The original acceptance is
    // exact equality to after; the known pinned stock implementation fails it.
    // Detect that precise remaining defect without changing the product gate.
    expect(redone, isNot(after),
        reason: 'Pinned stock Core still violates exact REAL redo acceptance');
    final knownLoss = <String, List<Map<String, String>>>{
      for (final entry in after.entries)
        entry.key: [for (final row in entry.value) Map<String,String>.of(row)],
    };
    _templateRawRow(knownLoss, 'notes', 'id', _templateInteger(fractional))['sfld'] =
        'integer:31';
    _templateRawRow(knownLoss, 'notes', 'id', _templateInteger(negative))['sfld'] =
        'real:C00921FB54442D11';
    expect(redone, knownLoss,
        reason: 'Characterization only: exactly two derived sfld values lose precision');
    expect(await f.services.getNotetype(mid), actual);
    expect(_templateMedia(f.mediaPath), mediaBefore);
    await f.close();
    expect(await _sortProductExactClosedRaw(f.path), redone);
    expect(_templateMedia(f.mediaPath), mediaBefore);
    _sortLog('A13 pinned stock REAL redo precision defect reproduced; '
        'full REAL product acceptance remains blocked');
  } on Object catch (error, stack) {
    primary = error;
    primaryStack = stack;
  } finally {
    final cleanup = await _sortCleanupFixture(f);
    if (cleanup != null) {
      primary ??= cleanup.error;
      primaryStack ??= cleanup.stack;
    }
    if (primary != null) Error.throwWithStackTrace(primary, primaryStack!);
  }
}

Future<void> _sortProductSuccess() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final previous=SharedPreferencesAsyncPlatform.instance;
  SharedPreferencesAsyncPlatform.instance=InMemorySharedPreferencesAsync.empty();
  final f=await _sortProductFixture('success');
  final other=await _sortProductFixture('other');
  Object? primary;
  StackTrace? primaryStack;
  try {
    await other.open();
    final otherMid=await other.type('Basic');
    await other.add(otherMid,['Private','Other']);
    final otherRaw=await _sortProductExactLiveRaw(other);
    final otherMedia=_templateMedia(other.mediaPath);
    await other.close();
    await f.open();
    final basic=await f.type('Basic'),cloze=await f.type('Cloze');
    final outside=await f.type('Basic (and reversed card)');
    final filename=(await f.services.addMediaFile(media.AddMediaFileRequest(
      desiredName:'product-sort.png',data:[137,80,78,71,2,3],
    ))).val;
    final first=await f.add(basic,['Front Z 中文 <img src="$filename">','Aardvark']);
    await f.add(basic,['Front A','Zulu <img src="$filename">']);
    await f.add(basic,['Front B','00123']);
    await f.add(basic,['Front C','1e2']);
    await f.add(basic,['Front D','']);
    await f.add(basic,['Front E','Aardvark']);
    // The original fractional/subnormal/negative/large REAL rows are
    // exercised by the separate stock characterization and zero-write
    // product rejection matrix; full REAL undo parity remains unfulfilled.
    await f.add(basic,['Exact integer boundary','9007199254740992.0']);
    await f.add(basic,['Exact next representable integer','9007199254740994.0']);
    await f.add(basic,['Maximum integer','9223372036854775807']);
    await f.add(basic,['Minimum integer','-9223372036854775808']);
    await f.add(basic,['Near maximum exact integer','9223372036854774784.0']);
    await f.add(basic,['Near minimum exact integer','-9223372036854774784.0']);
    await f.add(basic,['Numeric looking text','1.25 trailing']);
    await f.add(basic,['Whitespace integer','  42  ']);
    await f.add(basic,['9223372036854775807','Old max to text']);
    await f.add(basic,['-9223372036854775808','Old min to text']);
    await f.add(basic,['12 prefix','Old numeric looking text']);
    await f.add(cloze,['{{c1::Cloze B}}','Xylophone']);
    await f.add(cloze,['{{c1::Cloze A}}','中文']);
    await f.add(cloze,['{{c1::Cloze C}}','']);
    await f.add(cloze,['{{c1::Cloze D}}','9223372036854775807']);
    await f.add(cloze,['{{c1::Cloze E}}','-9223372036854775808']);
    await f.add(cloze,['{{c1::Cloze F}}','1.25 trailing']);
    final outsideIds=<Int64>[];
    for(var i=0;i<5;i++){
      outsideIds.add(await f.add(outside,['Other $i','Unrelated']));
    }
    final cid=(await f.services.cardsOfNote(first)).cids.single;
    await (await CollectionCardBrowserController(f.runtime).previewBatch(
        [BrowserRowId.bigInt(BigInt.parse(cid.toString()))],
        BrowserBatchKind.grade,'2','')).apply();
    final mediaBefore=_templateMedia(f.mediaPath);
    await f.close();
    const wideNote=9007199254741991,wideCard=9007199254741993;
    // Two adjacent representable values expose precision lost by a 15-digit
    // projection. The actual SQLite CAST may preserve all distinguishable bits.
    final realValues=[1.0000000000000002,1.0000000000000004,5e-324,-3.141592653589793,1e300];
    final physical=sqlite.sqlite3.open(f.path);
    try {
      registerUnicaseCollation(physical);
      physical.execute("DELETE FROM config WHERE KEY='normalize_note_text'");
      physical.execute('UPDATE notes SET id=? WHERE id=?',[wideNote,first.toInt()]);
      physical.execute('UPDATE cards SET id=?,nid=? WHERE id=?',[wideCard,wideNote,cid.toInt()]);
      physical.execute('UPDATE revlog SET cid=? WHERE cid=?',[wideCard,cid.toInt()]);
      for(final (i,id) in outsideIds.indexed){
        physical.execute('UPDATE notes SET sfld=? WHERE id=?',[realValues[i],id.toInt()]);
      }
      final truncated = physical.select(
        "SELECT printf('%.15g',sfld) AS projected FROM notes WHERE id IN (?,?) ORDER BY id",
        [outsideIds[0].toInt(), outsideIds[1].toInt()],
      );
      expect(truncated.length, 2);
      expect(truncated[0]['projected'], truncated[1]['projected']);
      // This unrelated TEXT is intentionally malformed UTF-8, not a user
      // field being rewritten. The production proof must preserve bytes.
      physical.execute("UPDATE notes SET data=CAST(X'FF80' AS TEXT) WHERE id=?",[outsideIds.first.toInt()]);
      // Realistic large unrelated TEXT still fits a bounded 2 MiB page.
      physical.execute("UPDATE notes SET data='' WHERE id=?",[outsideIds.last.toInt()]);
      final fit=_sortProductRowCapacity(physical,outsideIds.last);
      expect(fit,greaterThan(262144));
      physical.execute('UPDATE notes SET data=? WHERE id=?',['x'*fit,outsideIds.last.toInt()]);
      expect(_sortProductRowCapacity(physical,outsideIds.last),0);
    } finally {
      physical.close();
    }
    final realBefore=_sortProductPhysicalReal(f.path,outside);
    expect(realBefore.length,5);
    final a=realBefore[outsideIds[0].toString()]!;
    final b=realBefore[outsideIds[1].toString()]!;
    expect(a.bits,isNot(b.bits));
    _sortLog('A13 actual SQLite CAST equal=${a.castText == b.castText} '
        'first=${a.castText} second=${b.castText}; 15-digit projection equal');
    expect(realBefore[outsideIds.first.toString()]!.dataHex,'FF80');
    for(final (i,id) in outsideIds.indexed){
      expect(realBefore[id.toString()]!.bits,_sortProductBits(realValues[i]));
    }
    final seeded=await _sortProductExactClosedRaw(f.path);
    await f.open();
    expect(await _sortProductExactLiveRaw(f),seeded);
    final beforeRealUndo=await f.services.getUndoStatus();
    final liveRealBefore = await _sortProductLiveReal(f, outside);
    expect(_sortProductRealComparable(liveRealBefore),
        _sortProductRealComparable(realBefore));
    _sortLog('A13 pinned Core actual CAST first=${liveRealBefore[outsideIds[0].toString()]!.castText} '
        'second=${liveRealBefore[outsideIds[1].toString()]!.castText}');
    expect(await f.services.getUndoStatus(),beforeRealUndo);
    expect(await _sortProductExactLiveRaw(f),seeded);
    for(final mid in [basic,cloze]){
      if(mid==cloze){
        await f.services.setConfigJsonNoUndo('normalize_note_text',utf8.encode('false'));
      }
      final controller=CollectionCardBrowserController(f.runtime);
      final loaded=await controller.loadNotetypeTemplates(mid);
      final access=_sortProductAccess(loaded);
      expect(access.currentOrdinal,0);
      expect(access.fields.length,2);
      final baseline=await _sortProductExactLiveRaw(f);
      final prior=await f.services.getNotetype(mid);
      final undoBefore=await f.services.getUndoStatus();
      final count=f.observed.notetypeUpdateCalls;
      final noop=await access.changeSortField(0,(){});
      expect(_sortProductAccess(noop).currentOrdinal,0);
      expect(access.isCurrent,isTrue);
      expect(await _sortProductExactLiveRaw(f),baseline);
      expect(f.observed.notetypeUpdateCalls,count);
      final expected=await f.runtime.withCoreCollection(
          (backend,_)=>_sortPreimage(backend,baseline,prior,1),exclusive:true);
      final start=DateTime.now().millisecondsSinceEpoch;
      final stages=<String>{};
      var dispatches=0;
      final saved=await access.changeSortFieldWithProgress(1,(){},(stage,done,total){
        expect(done,inInclusiveRange(0,total));
        stages.add(stage);
      },(){dispatches++;});
      final end=DateTime.now().millisecondsSinceEpoch;
      expect(dispatches,1);
      expect(stages,containsAll(['Checking notes','Checking collection','Confirming notes','Confirming collection']));
      expect(_sortProductAccess(saved).currentOrdinal,1);
      expect(access.isCurrent,isFalse);
      expect(loaded.coreSave!.isCurrent,isFalse);
      expect(noop.coreSave!.isCurrent,isFalse);
      expect(f.observed.notetypeUpdateCalls,count+1);
      final actual=await f.services.getNotetype(mid);
      final expectedType=notetypes.Notetype.fromBuffer(prior.writeToBuffer())..config.sortFieldIdx=1
        ..mtimeSecs=actual.mtimeSecs..usn=actual.usn;
      expect(actual,expectedType);
      final after=await _sortProductExactLiveRaw(f);
      _sortExpectScope(baseline,after,prior,actual,expected.typed,start,end);
      await f.runtime.withCoreCollection((backend,_) async {
        await _sortCheckDerived(backend,after,expected.selected,expected.checksum);
        await _sortCheckTypeRaw(after,actual);
      },exclusive:true);
      await _sortProductDerivedAffinity(f,expected.selected);
      expect(await f.services.getUndoStatus(),isNot(undoBefore));
      expect(await _sortProductLiveReal(f,outside),liveRealBefore);
      expect(_templateMedia(f.mediaPath),mediaBefore);
      await expectLater(access.changeSortField(0,(){}),throwsA(isA<CardTemplateCoreSortRejected>()));
      await expectLater(
        Future<CardTemplateEditorDocument>.sync(
          () => loaded.coreSave!.save(loaded, () {}),
        ),
        throwsStateError,
      );
      expect(f.observed.notetypeUpdateCalls,count+1);
      expect(await _sortProductExactLiveRaw(f),after);
      await f.services.undoCollection();
      expect(await _sortProductExactLiveRaw(f),baseline);
      expect(await f.services.getNotetype(mid),prior);
      await f.services.redoCollection();
      expect(await _sortProductExactLiveRaw(f),after);
      expect(await f.services.getNotetype(mid),actual);
      await f.close();
      expect(await _sortProductExactClosedRaw(f.path),after);
      expect(_sortProductPhysicalReal(f.path,outside),realBefore);
      expect(_templateMedia(f.mediaPath),mediaBefore);
      await f.open();
      expect(await _sortProductExactLiveRaw(f),after);
      expect(await f.services.getNotetype(mid),actual);
      expect(await _sortProductLiveReal(f,outside),liveRealBefore);
    }
    final browser=CollectionCardBrowserController(f.runtime);
    final beforeBrowser=await _sortProductExactLiveRaw(f);
    final browserStart=DateTime.now().millisecondsSinceEpoch;
    final browserUpdates=f.observed.notetypeUpdateCalls;
    for(final mode in [BrowserColumnMode.notes,BrowserColumnMode.cards]){
      await browser.updateMode(mode);
      for(final mid in [basic,cloze]){
        await browser.search('mid:$mid');
        for(final reverse in [false,true]){
          final view=await browser.updateSort(BrowserSortCollectionOrdering(key:'noteFld',reverse:reverse));
          final ids=view.rows.map((r)=>Int64.parseInt(r.id.bigValue.toString())).toList();
          await f.runtime.withCoreCollection((backend,_)=>_sortExactBrowserOrder(
            backend,mid,cardsMode:mode==BrowserColumnMode.cards,reverse:reverse,actual:ids,
          ),exclusive:true);
          expect(view.mode,mode);
          if(mid==basic){
            final wide=mode==BrowserColumnMode.cards?wideCard:wideNote;
            expect(ids,contains(Int64(wide)));
            expect(view.rows.singleWhere((row)=>row.id.bigValue==BigInt.from(wide)).cells['noteFld'],contains('Aardvark'));
          }else{
            expect(view.rows.any((row)=>row.cells['noteFld']?.contains('Xylophone')??false),isTrue);
          }
        }
      }
    }
    expect(f.observed.notetypeUpdateCalls,browserUpdates);
    _sortExpectBrowserModeOnly(beforeBrowser,await _sortProductExactLiveRaw(f),notesMode:false,
      startMillis:browserStart,endMillis:DateTime.now().millisecondsSinceEpoch);
    final controller=CollectionCardBrowserController(f.runtime);
    final fresh=await controller.loadNotetypeTemplates(basic);
    final freshAccess=_sortProductAccess(fresh);
    expect(freshAccess.currentOrdinal,1);
    final edited=fresh.copyWith(styling:'${fresh.styling}\n/* production sort retained */');
    final ordinary=await fresh.coreSave!.save(edited,(){});
    expect((await f.services.getNotetype(basic)).config.sortFieldIdx,1);
    expect(_sortProductAccess(ordinary).currentOrdinal,1);
    expect(await _sortProductLiveReal(f,outside),liveRealBefore);
    expect(await _sortProductExactClosedRaw(other.path),otherRaw);
    expect(_templateMedia(other.mediaPath),otherMedia);
    expect(_templateMedia(f.mediaPath),mediaBefore);
    final finalRaw=await _sortProductExactLiveRaw(f);
    await f.close();
    expect(await _sortProductExactClosedRaw(f.path),finalRaw);
    expect(_sortProductPhysicalReal(f.path,outside),realBefore);
  } on Object catch(error,stack){
    primary=error;
    primaryStack=stack;
  } finally {
    for(final fixture in [f,other]){
      final result=await _sortCleanupFixture(fixture);
      if(result!=null){primary??=result.error;primaryStack??=result.stack;}
    }
    SharedPreferencesAsyncPlatform.instance=previous;
    if (primary!=null) {
      Error.throwWithStackTrace(primary,primaryStack!);
    }
  }
}

Future<void> _sortProductLease() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final f=await _sortProductFixture('lease');
  Object? primary;
  StackTrace? primaryStack;
  Completer<void>? release;
  Future<({Object error,StackTrace stack})?>? held;
  Future<({Object error,StackTrace stack})?>? queued;
  try {
    await f.open();
    final mid=await f.type('Basic');
    final nid=await f.add(mid,['Front','Back']);
    final controller=CollectionCardBrowserController(f.runtime);
    final loaded=await controller.loadNotetypeTemplates(mid);
    final access=_sortProductAccess(loaded);
    final peer=await CollectionCardBrowserController(f.runtime).loadNotetypeTemplates(mid);
    final before=await f.raw();
    final mediaBefore=_templateMedia(f.mediaPath);
    final attempts=f.observed.notetypeUpdateCalls;
    var cancelled=false;
    await expectLater(access.changeSortFieldWithProgress(1,(){
      if (cancelled) {
        throw const CardTemplateCoreSortRejected('Cancelled');
      }
    },(stage,done,total){if(done>0) cancelled=true;},(){fail('cancel must not dispatch');}),
        throwsA(isA<CardTemplateCoreSortRejected>()));
    expect(cancelled,isTrue);
    expect(await f.raw(),before);
    expect(f.observed.notetypeUpdateCalls,attempts);
    expect(access.isCurrent,isTrue);
    final entered=Completer<void>();
    release=Completer<void>();
    f.observed.notetypeGetEntered=entered;
    f.observed.notetypeGetRelease=release;
    CardTemplateEditorDocument? saved;
    held=_templateHeldOutcome(access.changeSortField(1,(){}).then<void>((value){saved=value;}));
    await Future.any<void>([entered.future,held.then((result){
      if (result!=null) {
        Error.throwWithStackTrace(result.error,result.stack);
      }
      if (!entered.isCompleted) {
        throw StateError('Expected actual held Core GetNotetype');
      }
    })]).timeout(const Duration(seconds:15));
    _sortExpectLocked(await _sortOutsideWriter(f.path,nid));
    var competitorFinished=false;
    queued=_templateHeldOutcome(peer.coreSave!.save(peer,(){}).then<void>((_){}))
        .whenComplete(()=>competitorFinished=true);
    await Future<void>.delayed(Duration.zero);
    expect(competitorFinished,isFalse);
    expect(f.observed.notetypeUpdateCalls,attempts);
    // Arm a second actual GetNotetype gate before releasing the first.
    final secondEntered=Completer<void>();
    final secondRelease=Completer<void>();
    f.observed.notetypeGetEntered=secondEntered;
    f.observed.notetypeGetRelease=secondRelease;
    release.complete();
    release=secondRelease;
    await Future.any<void>([secondEntered.future,held.then((result){
      if (result!=null) {
        Error.throwWithStackTrace(result.error,result.stack);
      }
      if (!secondEntered.isCompleted) {
        throw StateError('Expected second actual Core read');
      }
    })]).timeout(const Duration(seconds:15));
    _sortExpectLocked(await _sortOutsideWriter(f.path,nid));
    expect(f.observed.notetypeUpdateCalls,attempts);
    expect(competitorFinished,isFalse);
    release.complete();
    final failure=await held.timeout(const Duration(seconds:45));
    if (failure!=null) {
      Error.throwWithStackTrace(failure.error,failure.stack);
    }
    final rejected=await queued.timeout(const Duration(seconds:15));
    expect(rejected?.error,isA<StateError>());
    expect(f.observed.notetypeUpdateCalls,attempts+1);
    expect(_sortProductAccess(saved!).currentOrdinal,1);
    final stale=_sortProductAccess(peer);
    expect(stale.isCurrent,isFalse);
    final ready=_sortProductAccess(saved!);
    f.observed.loseNextNotetypeUpdateResponse=true;
    await expectLater(ready.changeSortField(0,(){}),throwsA(isA<CardTemplateCoreSortUnconfirmed>()));
    expect(f.observed.notetypeUpdateCalls,attempts+2);
    expect(ready.isCurrent,isFalse);
    expect(saved!.coreSave!.isCurrent,isFalse);
    await expectLater(ready.changeSortField(0,(){}),throwsA(isA<CardTemplateCoreSortRejected>()));
    expect(f.observed.notetypeUpdateCalls,attempts+2);
    final fresh=await controller.loadNotetypeTemplates(mid);
    expect(_sortProductAccess(fresh).currentOrdinal,0);
    final after=await f.raw();
    expect(_templateMedia(f.mediaPath),mediaBefore);
    await f.close();
    expect(await _templateClosedRaw(f.path),after);
    final positive=await _sortOutsideWriter(f.path,nid);
    expect(positive['outcome'],'wrote_rolled_back');
    expect(await _templateClosedRaw(f.path),after);
    await f.open();
    expect(f.observed.notetypeUpdateCalls,0);
    final reopened=await CollectionCardBrowserController(f.runtime).loadNotetypeTemplates(mid);
    expect(_sortProductAccess(reopened).currentOrdinal,0);
    expect(await f.raw(),after);
    final aba=_sortProductAccess(reopened);
    const alternate = ProfileId('sort-aba');
    final selectedHistory = <ProfileId>[];
    var selected = f.profile;
    Future<void> selectProfile(ProfileId target) async {
      await f.runtime.switchProfile(target, () async {
        selected = target;
        selectedHistory.add(target);
      });
      expect(selected, target);
      expect(f.runtime.openProfileId, isNull);
      await f.runtime.openCore(target);
      expect(f.runtime.openProfileId, target);
    }

    final firstBackend = f.runtime.coreBackend;
    expect(firstBackend, isNotNull);
    await selectProfile(alternate);
    final alternateBackend = f.runtime.coreBackend;
    expect(alternateBackend, isNotNull);
    expect(identical(alternateBackend, firstBackend), isFalse);
    final alternatePath = '${f.root.path}/${alternate.value}/collection.anki2';
    final alternateMedia = '${f.root.path}/${alternate.value}/media';
    expect(alternatePath, isNot(f.path));
    expect(await f.runtime.currentCoreCollectionLocation(), alternatePath);
    final alternateMid = await f.type('Basic');
    final alternateFile = (await f.services.addMediaFile(
      media.AddMediaFileRequest(
        desiredName: 'sort-aba.png',
        data: [7, 8, 9, 10],
      ),
    )).val;
    await f.add(alternateMid, ['Other <img src="$alternateFile">', 'Other back']);
    final alternateRaw = await _templateLiveRaw(
      f.runtime, alternate, alternatePath,
    );
    final alternateMediaBefore = _templateMedia(alternateMedia);
    final alternateAttempts = f.observed.notetypeUpdateCalls;
    expect(alternateAttempts, 0);
    expect(aba.isCurrent, isFalse);
    await expectLater(
      aba.changeSortField(1, () {}),
      throwsA(isA<CardTemplateCoreSortRejected>()),
    );
    expect(f.observed.notetypeUpdateCalls, alternateAttempts);
    expect(await _templateLiveRaw(f.runtime, alternate, alternatePath),
        alternateRaw);
    expect(_templateMedia(alternateMedia), alternateMediaBefore);
    await selectProfile(f.profile);
    final returnedBackend = f.runtime.coreBackend;
    expect(returnedBackend, isNotNull);
    expect(identical(returnedBackend, firstBackend), isFalse);
    expect(identical(returnedBackend, alternateBackend), isFalse);
    expect(selectedHistory, [alternate, f.profile]);
    expect(await f.runtime.currentCoreCollectionLocation(), f.path);
    expect(await _templateClosedRaw(alternatePath), alternateRaw);
    expect(_templateMedia(alternateMedia), alternateMediaBefore);
    final countAfterAba=f.observed.notetypeUpdateCalls;
    await expectLater(aba.changeSortField(1,(){}),throwsA(isA<CardTemplateCoreSortRejected>()));
    expect(f.observed.notetypeUpdateCalls,countAfterAba);
    expect(await f.raw(),after);
    expect(_templateMedia(f.mediaPath), mediaBefore);
  } on Object catch(error,stack){
    primary=error; primaryStack=stack;
  } finally {
    if (release!=null&&!release.isCompleted) {
      release.complete();
    }
    try{
      if(held!=null) await held.timeout(const Duration(seconds:45));
      if(queued!=null) await queued.timeout(const Duration(seconds:15));
      final cleanup=await _sortCleanupFixture(f);
      if(cleanup!=null){primary??=cleanup.error;primaryStack??=cleanup.stack;}
    } on Object catch(error,stack){primary??=error;primaryStack??=stack;}
    if (primary!=null) {
      Error.throwWithStackTrace(primary,primaryStack!);
    }
  }
}

int _sortProductRowCapacity(sqlite.Database db,Int64 id) {
  const columns=['id','guid','mid','mod','usn','tags','flds','sfld','csum','flags','data'];
  final estimate=columns.map((c){
    final q='"$c"';
    return "CASE WHEN typeof($q) IN ('text','blob') THEN length(CAST($q AS BLOB))*2+40 ELSE 48 END";
  }).join('+');
  final size=db.select('SELECT $estimate+128 AS bytes FROM notes WHERE id=?',[id.toInt()]).single['bytes'] as int;
  return ((2*1024*1024-size)/2).floor();
}

Future<void> _sortProductRejection(String kind) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final f=await _sortProductFixture('reject-$kind');
  Object? primary;
  StackTrace? primaryStack;
  try {
    await f.open();
    final mid=await f.type('Basic');
    final nid=await f.add(mid,['known front','known back']);
    final type=await f.services.getNotetype(mid);
    final outsideId=kind=='size-over'
        ? await f.add(await f.type('Basic (and reversed card)'),['Unrelated','large'])
        : null;
    final mediaBefore=_templateMedia(f.mediaPath);
    await f.close();
    final canonical=await _templateClosedRaw(f.path);
    final db=sqlite.sqlite3.open(f.path);
    try {
      registerUnicaseCollation(db);
        switch (kind) {
          case 'unknown':
          case 'duplicate':
          case 'default':
          case 'order':
          case 'enum':
            final bytes = type.config.writeToBuffer();
            final suffix = switch (kind) {
              'unknown' => [0xa0, 0x06, 1],
              // Explicit sort-field scalar twice; default kind explicitly set.
              'duplicate' => [0x10, 0, 0x10, 0],
              'default' => [0x08, 0],
              _ => [0x08, 127],
            };
            final replacement = kind == 'order'
                ? _sortMoveFirstWireField(bytes)
                : [...bytes, ...suffix];
            db.execute('UPDATE notetypes SET config=? WHERE id=?', [
              Uint8List.fromList(replacement),
              mid.toInt(),
            ]);
          case 'field-unknown':
            db.execute('UPDATE fields SET config=? WHERE ntid=? AND ord=0', [
              Uint8List.fromList([
                ...type.fields.first.config.writeToBuffer(),
                0xa0,
                0x06,
                1,
              ]),
              mid.toInt(),
            ]);
          case 'template-unknown':
            db.execute('UPDATE templates SET config=? WHERE ntid=? AND ord=0', [
              Uint8List.fromList([
                ...type.templates.first.config.writeToBuffer(),
                0xa0,
                0x06,
                1,
              ]),
              mid.toInt(),
            ]);
          case 'tags':
            db.execute('UPDATE notes SET tags=? WHERE id=?', [
              '  canonical\u3000sort::fixture  ',
              nid.toInt(),
            ]);
          case 'utf8':
            db.execute(
              "UPDATE notes SET flds=CAST(X'FF1F6261636B' AS TEXT) WHERE id=?",
              [nid.toInt()],
            );
          case 'storage':
            db.execute('UPDATE notes SET flds=? WHERE id=?', [
              Uint8List.fromList(utf8.encode('known front\x1fknown back')),
              nid.toInt(),
            ]);
          case 'control':
            db.execute('UPDATE notes SET flds=? WHERE id=?', [
              'known\u0001front\x1fknown back',
              nid.toInt(),
            ]);
          case 'decomposed':
            db.execute('UPDATE notes SET flds=? WHERE id=?', [
              'e\u0301\x1fknown back',
              nid.toInt(),
            ]);
          case 'count':
            db.execute('UPDATE notes SET flds=? WHERE id=?', [
              'one field only',
              nid.toInt(),
            ]);
          case 'config':
            db.execute(
              'INSERT OR REPLACE INTO config(KEY,usn,mtime_secs,val) VALUES(?,?,?,?)',
              [
                'normalize_note_text',
                -1,
                1,
                Uint8List.fromList(utf8.encode('"not-a-bool"')),
              ],
            );
          case 'orphan':
            db.execute('DELETE FROM cards WHERE nid=?',[nid.toInt()]);
          case 'mtime-overflow':
            db.execute('UPDATE notes SET mod=? WHERE id=?',[4294967296,nid.toInt()]);
          case 'usn-overflow':
            db.execute('UPDATE notes SET usn=? WHERE id=?',[2147483648,nid.toInt()]);
          case 'unicode-maybe':
            db.execute('UPDATE notes SET flds=? WHERE id=?',['\u0301\x1fknown back',nid.toInt()]);
          case 'del':
            db.execute('UPDATE notes SET flds=? WHERE id=?',['front\x7f\x1fknown back',nid.toInt()]);
            db.execute('INSERT OR REPLACE INTO config(KEY,usn,mtime_secs,val) VALUES(?,?,?,?)',
                ['normalize_note_text',-1,1,Uint8List.fromList(utf8.encode('false'))]);
          case 'future-col-mod':
            db.execute('UPDATE col SET mod=?',[DateTime.now().millisecondsSinceEpoch+86400000]);
          case 'future-col-scm':
            db.execute('UPDATE col SET scm=?',[DateTime.now().millisecondsSinceEpoch+86400000]);
          case 'future-note-mtime':
            db.execute('UPDATE notes SET mod=? WHERE id=?',[DateTime.now().millisecondsSinceEpoch~/1000+86400,nid.toInt()]);
          case 'future-type-mtime':
            db.execute('UPDATE notetypes SET mtime_secs=? WHERE id=?',[DateTime.now().millisecondsSinceEpoch~/1000+86400,mid.toInt()]);
          case 'nonfinite-derived':
            db.execute('UPDATE notes SET flds=? WHERE id=?',['known front\x1f1e999',nid.toInt()]);
          case 'size-over':
            final target=outsideId!;
            db.execute("UPDATE notes SET data='' WHERE id=?",[target.toInt()]);
            final bounds=_sortProductRowCapacity(db,target);
            db.execute('UPDATE notes SET data=? WHERE id=?',['z'*(bounds+1),target.toInt()]);
            expect(_sortProductRowCapacity(db,target),lessThan(0));

        }
    } finally {
      db.close();
    }
    final raw=await _templateClosedRaw(f.path);
    expect(raw,isNot(canonical));
    Object? openFailure;
    try{await f.open();} on CoreBackendException catch(error){openFailure=error;}
    if(openFailure==null){
      expect(await f.raw(),raw);
      final count=f.observed.notetypeUpdateCalls;
      final undo=await f.services.getUndoStatus();
      CardTemplateEditorDocument? loaded;
      try{
        loaded=await CollectionCardBrowserController(f.runtime).loadNotetypeTemplates(mid);
      } on CoreBackendException {
        // The actual typed source is unreadable; never invent a capability.
      }
      if(loaded!=null&&loaded.sortField!=null){
        final access=_sortProductAccess(loaded);
        var dispatches=0;
        await expectLater(access.changeSortFieldWithProgress(1,(){},(_,_,_){},(){dispatches++;}),
            throwsA(isA<CardTemplateCoreSortRejected>()));
        expect(dispatches,0);
      } else {
        expect(kind,anyOf('unknown','duplicate','default','order','enum','field-unknown','template-unknown'),
            reason:'a readable canonical type must reach the actual production preflight');
      }
      expect(f.observed.notetypeUpdateCalls,count);
      expect(await f.services.getUndoStatus(),undo);
      expect(await f.raw(),raw);
      expect(_templateMedia(f.mediaPath),mediaBefore);
    } else {
      expect(f.observed.notetypeUpdateCalls,0);
      expect(
        const <String>[
          'unknown', 'duplicate', 'default', 'order', 'enum',
          'field-unknown', 'template-unknown', 'utf8', 'storage',
          'usn-overflow', 'mtime-overflow',
        ],
        contains(kind),
        reason: 'unexpected collection-open refusal before testing the product',
      );
    }
    await f.close();
    expect(await _templateClosedRaw(f.path),raw);
    expect(_templateMedia(f.mediaPath),mediaBefore);
  } on Object catch(error,stack){
    primary=error;primaryStack=stack;
  } finally {
    final cleanup=await _sortCleanupFixture(f);
    if(cleanup!=null){primary??=cleanup.error;primaryStack??=cleanup.stack;}
    if (primary!=null) {
      Error.throwWithStackTrace(primary,primaryStack!);
    }
  }
}


Future<_TemplateRaw> _sortProductMainRaw(_SortNativeFixture f) =>
    f.runtime.withCoreCollection((backend,_) => _templateRawSnapshot((sql,args) {
      final main=sql.replaceFirst('pragma_table_info(?)',"pragma_table_info(?,'main')")
          .replaceFirstMapped(RegExp(r' FROM ([A-Za-z_][A-Za-z0-9_]*) ORDER BY'),
              (m)=>' FROM main.${m.group(1)} ORDER BY');
      return _sortQuery(backend,main,args);
    }),exclusive:true);

Future<List<List<Object?>>> _sortProductSchemaRows(_SortNativeFixture f,String schema) {
  expect(['main','temp'],contains(schema));
  return f.runtime.withCoreCollection((backend,_) => _sortQuery(backend,
    "SELECT type,name,tbl_name,coalesce(sql,'') FROM $schema.sqlite_schema ORDER BY type,name",[]),
    exclusive:true);
}

/// Test-only same-connection DDL for an actual disposable collection.
/// The production helper never calls this mutation route. Commit the fixture
/// setup and take its real main baseline afterwards (dbproxy may update col.mod).
Future<void> _sortProductInstallTemp(_SortNativeFixture f,String kind) =>
    f.runtime.withCoreCollection((backend,_) async {
      Future<void> command(Map<String,Object?> value) async {
        await backend.runDbCommand(Uint8List.fromList(utf8.encode(jsonEncode(value))));
      }
      Future<void> ddl(String sql) => command({
        'kind':'query','sql':sql,'args':[],'first_row_only':false,
      });
      await command({'kind':'begin'});
      try {
        switch(kind){
          case 'temp-shadow':
            await ddl('CREATE TEMP TABLE notes (id INTEGER PRIMARY KEY, sfld TEXT)');
            await ddl("INSERT INTO temp.notes VALUES(7,'shadow value')");
          case 'temp-trigger':
            await ddl('CREATE TEMP TRIGGER a13_temp_write AFTER UPDATE OF sfld ON main.notes BEGIN UPDATE cards SET flags=flags+1 WHERE nid=NEW.id; END');
          case 'benign-temp':
            // Exact legitimate Core search-table definitions; sort's direct
            // NoOrder search must not reject them merely for existing.
            await ddl('CREATE TEMP TABLE search_nids (nid integer PRIMARY KEY NOT NULL)');
            await ddl('CREATE TEMP TABLE search_cids (cid integer NOT NULL)');
          default:
            fail('Unexpected disposable temp fixture');
        }
        await command({'kind':'commit'});
      } on Object {
        await command({'kind':'rollback'});
        rethrow;
      }
    },exclusive:true);

Future<void> _sortProductSchemaFixture(String kind) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final f=await _sortProductFixture('schema-$kind');
  Object? primary;
  StackTrace? primaryStack;
  try {
    await f.open();
    final mid=await f.type('Basic');
    final nid=await f.add(mid,['First','Second']);
    final mediaBefore=_templateMedia(f.mediaPath);
    final temp=kind.startsWith('temp-')||kind=='benign-temp';
    if(temp){
      await _sortProductInstallTemp(f,kind);
    }else{
      await f.close();
      final db=sqlite.sqlite3.open(f.path);
      try {
        registerUnicaseCollation(db);
        switch(kind){
          case 'main-fk':
            // Same column order/ordinary indexes as the pinned notes table,
            // but a genuine nonstandard cascading FK.
            db.execute('PRAGMA foreign_keys=OFF');
            db.execute('ALTER TABLE notes RENAME TO notes_before_fk');
            db.execute('''CREATE TABLE notes (
              id integer PRIMARY KEY, guid text NOT NULL, mid integer NOT NULL,
              mod integer NOT NULL, usn integer NOT NULL, tags text NOT NULL,
              flds text NOT NULL, sfld integer NOT NULL, csum integer NOT NULL,
              flags integer NOT NULL, data text NOT NULL,
              FOREIGN KEY(mid) REFERENCES notetypes(id) ON DELETE CASCADE
            )''');
            db.execute('INSERT INTO notes SELECT * FROM notes_before_fk');
            db.execute('DROP TABLE notes_before_fk');
            db.execute('CREATE INDEX ix_notes_usn ON notes(usn)');
            db.execute('CREATE INDEX ix_notes_csum ON notes(csum)');
            db.execute('CREATE INDEX idx_notes_mid ON notes(mid)');
            expect(db.select("SELECT [table],[from],[to],on_delete FROM pragma_foreign_key_list('notes','main')").single['on_delete'],'CASCADE');
          case 'main-trigger':
            db.execute('CREATE TRIGGER a13_main_write AFTER UPDATE OF sfld ON notes BEGIN UPDATE cards SET flags=flags+1 WHERE nid=NEW.id; END');
          case 'main-unique':
            db.execute('CREATE UNIQUE INDEX a13_extra_sort ON notes(sfld)');
        }
      } finally {
        db.close();
      }
      await f.open();
    }
    final existingMain=await _sortProductSchemaRows(f,'main');
    final existingTemp=await _sortProductSchemaRows(f,'temp');
    if(kind=='temp-shadow'){
      expect(existingTemp.any((r)=>r[0]=='table'&&r[1]=='notes'),isTrue);
      await f.runtime.withCoreCollection((backend,_) async {
        expect(await _sortQuery(backend,'SELECT CAST(id AS TEXT) FROM notes',[]),[['7']]);
        expect(await _sortQuery(backend,'SELECT CAST(id AS TEXT) FROM main.notes',[]),[[nid.toString()]]);
      },exclusive:true);
    }else if(kind=='temp-trigger'){
      expect(existingTemp.any((r)=>r[0]=='trigger'&&r[1]=='a13_temp_write'&&r[2]=='notes'),isTrue);
    }else if(kind=='main-fk'){
      await f.runtime.withCoreCollection((backend,_) async {
        expect(await _sortQuery(backend,"SELECT [table],[from],[to],on_delete FROM pragma_foreign_key_list('notes','main')",[]),
            [['notetypes','mid','id','CASCADE']]);
      },exclusive:true);
    }else if(kind=='main-trigger'){
      expect(existingMain.any((r)=>r[0]=='trigger'&&r[1]=='a13_main_write'),isTrue);
    }else if(kind=='main-unique'){
      expect(existingMain.any((r)=>r[0]=='index'&&r[1]=='a13_extra_sort'),isTrue);
    }
    final before=await _sortProductMainRaw(f);
    final undo=await f.services.getUndoStatus();
    final attempts=f.observed.notetypeUpdateCalls;
    final controller=CollectionCardBrowserController(f.runtime);
    final doc=await controller.loadNotetypeTemplates(mid);
    final access=_sortProductAccess(doc);
    var dispatches=0;
    if(kind=='benign-temp'){
      expect(existingTemp.any((r)=>r[1]=='search_nids'),isTrue);
      expect(existingTemp.any((r)=>r[1]=='search_cids'),isTrue);
      final original=await f.services.getNotetype(mid);
      final expected=await f.runtime.withCoreCollection(
          (backend,_)=>_sortPreimage(backend,before,original,1),exclusive:true);
      final start=DateTime.now().millisecondsSinceEpoch;
      final result=await access.changeSortFieldWithProgress(1,(){},(_,_,_){},(){dispatches++;});
      final end=DateTime.now().millisecondsSinceEpoch;
      expect(_sortProductAccess(result).currentOrdinal,1);
      expect(dispatches,1);
      expect(f.observed.notetypeUpdateCalls,attempts+1);
      final saved=await f.services.getNotetype(mid);
      final after=await _sortProductMainRaw(f);
      _sortExpectScope(before,after,original,saved,expected.typed,start,end);
      expect(await _sortProductSchemaRows(f,'main'),existingMain);
      expect(await _sortProductSchemaRows(f,'temp'),existingTemp);
      await f.close();
      expect(await _templateClosedRaw(f.path),after);
    }else{
      await expectLater(access.changeSortFieldWithProgress(1,(){},(_,_,_){},(){dispatches++;}),
          throwsA(isA<CardTemplateCoreSortRejected>()));
      expect(dispatches,0);
      expect(f.observed.notetypeUpdateCalls,attempts);
      expect(await f.services.getUndoStatus(),undo);
      expect(await _sortProductMainRaw(f),before);
      expect(await _sortProductSchemaRows(f,'main'),existingMain);
      expect(await _sortProductSchemaRows(f,'temp'),existingTemp);
      await f.close();
      expect(await _templateClosedRaw(f.path),before);
    }
    final closedDb=sqlite.sqlite3.open(f.path,mode:sqlite.OpenMode.readOnly);
    try {
      final closedSchema=closedDb.select(
        "SELECT type,name,tbl_name,coalesce(sql,'') AS ddl FROM main.sqlite_schema ORDER BY type,name",
      ).map((r)=>[r['type'],r['name'],r['tbl_name'],r['ddl']]).toList();
      expect(closedSchema,existingMain);
    } finally {
      closedDb.close();
    }
    expect(_templateMedia(f.mediaPath),mediaBefore);
  } on Object catch(error,stack){
    primary=error;primaryStack=stack;
  } finally {
    final cleanup=await _sortCleanupFixture(f);
    if(cleanup!=null){primary??=cleanup.error;primaryStack??=cleanup.stack;}
    if(primary!=null){
      Error.throwWithStackTrace(primary,primaryStack!);
    }
  }
}

Future<void> _sortProductWidgetUntil(
  WidgetTester tester,String stage,bool Function() ready,
) async {
  // Real execution yields only; runtime calls stay in the widget test zone.
  for(var i=0;i<1500&&!ready();i++){
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds:10));
    });
    await tester.pump(const Duration(milliseconds:16));
  }
  expect(ready(),isTrue,reason:'A13 production widget stage: $stage');
}

Future<T> _sortProductWidgetOperation<T>(
  WidgetTester tester, String stage, Future<T> Function() operation,
) async {
  var complete = false;
  final actual = Future<T>.sync(operation);
  final observed = actual.then<void>((_) {
    complete = true;
  }, onError: (Object _, StackTrace _) {
    complete = true;
  });
  await _sortProductWidgetUntil(tester, stage, () => complete);
  await observed;
  return await actual;
}

Future<void> _sortProductRealRejectedWidget(
  WidgetTester tester, {required bool old}
) async {
  final dir = await tester.runAsync(() async {
    final temporary = await Directory.systemTemp.createTemp('anki-sort-undo-ui-');
    return Directory(await temporary.resolveSymbolicLinks());
  });
  final f = _SortNativeFixture(dir!);
  Object? primary;
  StackTrace? primaryStack;
  final sort = find.byKey(const Key('card-template-sort-field'));
  final apply = find.byKey(const Key('card-template-sort-field-apply'));
  final picker = find.byKey(const Key('card-template-sort-field-ordinal'));
  bool enabled() => sort.evaluate().length == 1 &&
      tester.widget<TextButton>(sort).onPressed != null;
  Future<_TemplateRaw> readRaw() => _templateLiveRaw(
    f.runtime, f.profile, f.path, validate: expectSync,
  );
  Future<List<String>> readRealBits() async {
    final answer = await _sortProductWidgetOperation(
      tester, 'actual raw REAL typed query',
      () => f.runtime.withCoreCollection(
        (backend, _) => backend.runServiceMethod(
          15, 5, sort_generic.Json(json: utf8.encode(jsonEncode({
            'kind': 'query', 'sql': _sortProductAllRealSql,
            'args': <Object?>[], 'first_row_only': false,
          }))).writeToBuffer(),
        ), exclusive: true,
      ),
    );
    final result = sort_db.DbResponse.fromBuffer(answer);
    expect(result.hasResult(), isTrue);
    expect(result.startIndex, Int64.ZERO);
    expect(result.rowCount, result.result.rows.length);
    expect(result.rowCount, old ? 1 : 0);
    return result.result.rows.map((row) {
      expect(row.fields[0].whichData(), sort_db.SqlValue_Data.longValue);
      expect(row.fields[1].stringValue, 'real');
      expect(row.fields[2].whichData(), sort_db.SqlValue_Data.doubleValue);
      return '${row.fields[0].longValue}:${_sortProductBits(row.fields[2].doubleValue)}';
    }).toList();
  }
  try {
    await tester.binding.setSurfaceSize(const Size(420, 640));
    await _sortProductWidgetOperation(tester, 'open actual Core', f.open);
    final mid = await _sortProductWidgetOperation(
      tester, 'load Basic', () => f.type('Basic'),
    );
    final file = await _sortProductWidgetOperation(
      tester, 'seed actual media', () => f.services.addMediaFile(
        media.AddMediaFileRequest(desiredName: 'real-refusal-ui.png', data: [1,2,3]),
      ),
    );
    final note = await _sortProductWidgetOperation(
      tester, 'actual new note', () => f.services.newNote(mid),
    );
    expect(note.fields.length, 2);
    final safe = 'Safe <img src="${file.val}">';
    final fields = old
        ? ['1.0000000000000002', safe] : [safe, '1.0000000000000002'];
    note.fields.setAll(0, fields);
    note.tags.addAll(['canonical', 'sort::fixture']);
    final defaults = await _sortProductWidgetOperation(
      tester, 'actual defaults', f.services.defaultsForAdding,
    );
    final added = await _sortProductWidgetOperation(
      tester, 'actual add note',
      () => f.services.addNote(notes.AddNoteRequest(note: note, deckId: defaults.deckId)),
    );
    expect(added.noteId > Int64.ZERO, isTrue);
    final baseline = await _sortProductWidgetOperation(tester, 'raw baseline', readRaw);
    final bits = await readRealBits();
    if (old) {
      expect(bits.single, '${added.noteId}:3FF0000000000001');
    }
    final undo = await _sortProductWidgetOperation(
      tester, 'undo baseline', f.services.getUndoStatus,
    );
    final mediaBefore = _templateMedia(f.mediaPath);
    final attempts = f.observed.notetypeUpdateCalls;
    final controller = CollectionCardBrowserController(f.runtime);
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: CardTemplateEditorScreen(port: controller, notetypeId: mid),
    ));
    await _sortProductWidgetUntil(tester, 'editor loaded', enabled);
    expect(find.text('Sort field: Front'), findsOneWidget);
    await tester.ensureVisible(sort);
    await tester.pump();
    expect(sort.hitTestable(), findsOneWidget);
    await tester.tap(sort);
    await _sortProductWidgetUntil(tester, 'confirmation visible', () =>
      apply.hitTestable().evaluate().length == 1 &&
      ModalRoute.of(tester.element(apply))?.animation?.status == AnimationStatus.completed);
    expect(find.textContaining('full sync'), findsOneWidget);
    await tester.ensureVisible(picker);
    await tester.tap(picker);
    await _sortProductWidgetUntil(tester, 'dropdown visible', () =>
        find.text('2. Back').hitTestable().evaluate().isNotEmpty);
    await tester.tap(find.text('2. Back').hitTestable().last);
    await _sortProductWidgetUntil(tester, 'dropdown closed', () =>
        apply.hitTestable().evaluate().length == 1 &&
        ModalRoute.of(tester.element(apply))?.isCurrent == true);
    expect(tester.widget<FilledButton>(apply).onPressed, isNotNull);
    await tester.tap(apply);
    final refusal = find.textContaining('cannot safely undo or redo');
    await _sortProductWidgetUntil(tester, 'actual refusal', () =>
        enabled() && refusal.evaluate().length == 1);
    expect(refusal, findsOneWidget);
    expect(find.text('Sort field: Front'), findsOneWidget);
    expect(find.text('Sort field saved'), findsNothing);
    expect(find.byKey(const Key('card-template-editor-reload')), findsNothing);
    expect(f.observed.notetypeUpdateCalls, attempts);
    expect(await _sortProductWidgetOperation(tester, 'raw after refusal', readRaw), baseline);
    expect(await readRealBits(), bits);
    expect(await _sortProductWidgetOperation(
      tester, 'undo after refusal', f.services.getUndoStatus,
    ), undo);
    expect(_templateMedia(f.mediaPath), mediaBefore);
  } on Object catch (error, stack) {
    primary = error;
    primaryStack = stack;
  } finally {
    try {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await _sortProductWidgetOperation(tester, 'close actual Core', f.close);
      await tester.runAsync(() => f.root.delete(recursive: true));
    } on Object catch (error, stack) {
      primary ??= error;
      primaryStack ??= stack;
    }
    try {
      await tester.binding.setSurfaceSize(null);
    } on Object catch (error, stack) {
      primary ??= error;
      primaryStack ??= stack;
    }
    if (primary != null) Error.throwWithStackTrace(primary, primaryStack!);
  }
}

Future<void> _sortProductWidget(WidgetTester tester) async {
  final dir=await tester.runAsync(() async {
    final temporary=await Directory.systemTemp.createTemp('anki-core-sort-widget-');
    return Directory(await temporary.resolveSymbolicLinks());
  });
  final f=_SortNativeFixture(dir!);
  ValueNotifier<CardTemplateEditorPort>? visible;
  Completer<void>? release;
  Object? primary;
  StackTrace? primaryStack;
  final sort=find.byKey(const Key('card-template-sort-field'));
  final apply=find.byKey(const Key('card-template-sort-field-apply'));
  final field=find.byKey(const Key('card-template-editor-text'),skipOffstage:false);
  final progress=find.byKey(const Key('card-template-core-sort-progress'));
  final cancelProgress=find.byKey(const Key('card-template-core-sort-cancel'));
  // Raw snapshot checks run as asynchronous Core callbacks concurrent with
  // the explicit pump. Keep the same matcher assertions without guardSync.
  Future<_TemplateRaw> readRaw() => _templateLiveRaw(
    f.runtime, f.profile, f.path, validate: expectSync,
  );
  bool enabled()=>sort.evaluate().length==1&&tester.widget<TextButton>(sort).onPressed!=null;
  Future<void> openPicker() async {
    await _sortProductWidgetUntil(tester,'sort entry enabled',enabled);
    await tester.ensureVisible(sort);
    await tester.pump();
    expect(sort.hitTestable(),findsOneWidget);
    await tester.tap(sort);
    await _sortProductWidgetUntil(tester,'confirmation visible',()=>apply.hitTestable().evaluate().length==1&&
        ModalRoute.of(tester.element(apply))?.animation?.status==AnimationStatus.completed);
    expect(find.textContaining('full sync'),findsOneWidget);
  }
  Future<void> choose(String text) async {
    final picker=find.byKey(const Key('card-template-sort-field-ordinal'));
    await tester.ensureVisible(picker);
    await tester.tap(picker);
    await _sortProductWidgetUntil(tester,'dropdown option $text',()=>find.text(text).hitTestable().evaluate().isNotEmpty);
    await tester.tap(find.text(text).hitTestable().last);
    await _sortProductWidgetUntil(tester,'dropdown closed',()=>apply.hitTestable().evaluate().length==1&&
        ModalRoute.of(tester.element(apply))?.isCurrent==true);
  }
  Future<void> tapApply() async {
    expect(apply.hitTestable(),findsOneWidget);
    expect(tester.widget<FilledButton>(apply).onPressed,isNotNull);
    await tester.tap(apply);
  }
  try {
    await tester.binding.setSurfaceSize(const Size(420,640));
    await _sortProductWidgetOperation(tester,'open actual Core',f.open);
    final mid=await _sortProductWidgetOperation(tester,'load Basic',()=>f.type('Basic'));
    final note = await _sortProductWidgetOperation(
      tester, 'seed actual new note', () => f.services.newNote(mid),
    );
    expect(note.fields.length, 2);
    note.fields.setAll(0, ['Front', 'Back']);
    note.tags.addAll(['canonical', 'sort::fixture']);
    final deckId = (await _sortProductWidgetOperation(
      tester, 'seed actual defaults', f.services.defaultsForAdding,
    )).deckId;
    final seededNote = await _sortProductWidgetOperation(
      tester, 'seed actual add note',
      () => f.services.addNote(notes.AddNoteRequest(note: note, deckId: deckId)),
    );
    expect(seededNote.noteId > Int64.ZERO, isTrue);
    final rawBefore=await _sortProductWidgetOperation(tester,'raw baseline',readRaw);
    final controller=CollectionCardBrowserController(f.runtime);
    final other=CollectionCardBrowserController(f.runtime);
    final notifier=visible=ValueNotifier<CardTemplateEditorPort>(controller);
    await tester.pumpWidget(MaterialApp(
      locale:const Locale('en'),
      localizationsDelegates:AppLocalizations.localizationsDelegates,
      supportedLocales:AppLocalizations.supportedLocales,
      home:ValueListenableBuilder<CardTemplateEditorPort>(
        valueListenable:notifier,
        builder:(_,port,_)=>CardTemplateEditorScreen(port:port,notetypeId:mid),
      ),
    ));
    await _sortProductWidgetUntil(tester,'actual editor loaded',enabled);
    expect(find.text('Sort field: Front'),findsOneWidget);
    final attempts=f.observed.notetypeUpdateCalls;
    // Dirty editor disables sort. Restore exact text without a write.
    final original=tester.widget<TextField>(field).controller!.text;
    await tester.ensureVisible(field);
    await tester.enterText(field,'$original dirty');
    await tester.pump();
    expect(tester.widget<TextButton>(sort).onPressed,isNull);
    await tester.enterText(field,original);
    await tester.pump();
    await openPicker();
    final cancel=find.widgetWithText(TextButton,'Cancel').hitTestable();
    expect(cancel,findsOneWidget);
    await tester.tap(cancel);
    await _sortProductWidgetUntil(tester,'dialog cancelled',enabled);
    expect(f.observed.notetypeUpdateCalls,attempts);
    await openPicker();
    await tapApply(); // current ordinal, fresh read only
    await _sortProductWidgetUntil(tester,'no-op complete',enabled);
    expect(f.observed.notetypeUpdateCalls,attempts);
    expect(await _sortProductWidgetOperation(tester,'raw after noop',readRaw),rawBefore);
    // Invalidate a held confirmation through same-ID route ABA.
    await openPicker();
    await choose('2. Back');
    notifier.value=other;
    await tester.pump();
    await _sortProductWidgetUntil(tester,'other editor loaded',()=>field.evaluate().isNotEmpty);
    notifier.value=controller;
    await tester.pump();
    await _sortProductWidgetUntil(tester,'old target shown again',()=>field.evaluate().isNotEmpty);
    await tapApply();
    await _sortProductWidgetUntil(tester,'stale dialog dismissed',()=>enabled()&&apply.evaluate().isEmpty);
    expect(f.observed.notetypeUpdateCalls,attempts);
    // Hold an actual Core response, cancel before any mutation.
    await openPicker();
    await choose('2. Back');
    final entered=Completer<void>();
    release=Completer<void>();
    f.observed.notetypeGetEntered=entered;
    f.observed.notetypeGetRelease=release;
    await tapApply();
    await _sortProductWidgetUntil(tester,'actual preflight held',()=>entered.isCompleted&&progress.evaluate().isNotEmpty);
    await tester.ensureVisible(cancelProgress);
    await tester.pump();
    expect(cancelProgress.hitTestable(),findsOneWidget);
    await tester.tap(cancelProgress);
    release.complete();
    await _sortProductWidgetUntil(tester,'preflight cancelled',enabled);
    expect(f.observed.notetypeUpdateCalls,attempts);
    expect(await _sortProductWidgetOperation(tester,'raw after cancel',readRaw),rawBefore);
    // Real Navigator coverage ABA on the same editor, same port, same ID.
    // The held RPC must not revive the previously confirmed operation.
    await openPicker();
    await choose('2. Back');
    final coveredRead=Completer<void>();
    release=Completer<void>();
    f.observed.notetypeGetEntered=coveredRead;
    f.observed.notetypeGetRelease=release;
    await tapApply();
    await _sortProductWidgetUntil(tester,'held actual preflight before route cover',()=>coveredRead.isCompleted&&progress.evaluate().isNotEmpty);
    final editor=find.byType(CardTemplateEditorScreen);
    final editorRoute=ModalRoute.of(tester.element(editor));
    final navigator=Navigator.of(tester.element(editor));
    final cover=MaterialPageRoute<void>(builder:(_)=>const Scaffold(
      body:Center(child:Text('Temporary cover',key:Key('a13-real-route-cover'))),
    ));
    final covered=navigator.push(cover);
    final coverFinder=find.byKey(const Key('a13-real-route-cover'));
    await _sortProductWidgetUntil(tester,'real route pushed',()=>coverFinder.hitTestable().evaluate().length==1&&cover.animation?.status==AnimationStatus.completed);
    expect(editorRoute?.isCurrent,isFalse);
    var coverExited=false;
    final exited=cover.completed.then<void>((_){coverExited=true;});
    navigator.pop();
    await _sortProductWidgetUntil(tester,'real route popped',()=>coverExited&&coverFinder.evaluate().isEmpty&&editorRoute?.isCurrent==true);
    await covered;
    await exited;
    expect(f.observed.notetypeUpdateCalls,attempts);
    release.complete();
    await _sortProductWidgetUntil(tester,'covered preflight permanently discarded',enabled);
    expect(f.observed.notetypeUpdateCalls,attempts);
    expect(await _sortProductWidgetOperation(tester,'raw after real route ABA',readRaw),rawBefore);
    // Reuse the actual same fixture at desktop width, then a fresh explicit
    // confirmation is the only operation allowed to commit.
    await tester.binding.setSurfaceSize(const Size(1000,800));
    await tester.pump();
    await tester.ensureVisible(sort);
    await tester.pump();
    expect(sort.hitTestable(),findsOneWidget);
    expect(tester.takeException(),isNull);
    await openPicker();
    await choose('2. Back');
    expect(tester.takeException(),isNull);
    final committedRead = Completer<void>();
    release = Completer<void>();
    f.observed.sortPostUpdateGetEntered = committedRead;
    f.observed.sortPostUpdateGetRelease = release;
    await tapApply();
    await _sortProductWidgetUntil(tester,'actual Update committed before readback',()=>committedRead.isCompleted);
    expect(f.observed.notetypeUpdateCalls,attempts+1);
    expect(cancelProgress,findsNothing);
    expect(find.textContaining('cannot cancel'),findsOneWidget);
    release.complete();
    await _sortProductWidgetUntil(tester,'real success',()=>enabled()&&find.text('Sort field: Back').evaluate().length==1);
    expect(f.observed.notetypeUpdateCalls,attempts+1);
    expect(find.text('Sort field saved'),findsOneWidget);
    // Actual committed response lost, the stale receipt cannot replay.
    await openPicker();
    await choose('1. Front');
    f.observed.loseNextNotetypeUpdateResponse=true;
    await tapApply();
    final reload=find.byKey(const Key('card-template-editor-reload'));
    await _sortProductWidgetUntil(tester,'lost committed response',()=>reload.evaluate().length==1);
    expect(f.observed.notetypeUpdateCalls,attempts+2);
    expect(find.textContaining('Reload before retrying'),findsOneWidget);
    await tester.ensureVisible(reload);
    await tester.pump();
    expect(reload.hitTestable(),findsOneWidget);
    await tester.tap(reload);
    await _sortProductWidgetUntil(tester,'explicit reload',()=>enabled()&&find.text('Sort field: Front').evaluate().length==1);
    expect(f.observed.notetypeUpdateCalls,attempts+2);
    final current=await _sortProductWidgetOperation(tester,'actual type after reload',()=>f.services.getNotetype(mid));
    expect(current.config.sortFieldIdx,0);
    // After an actual commit, a newly visible same-ID editor must not receive
    // the old operation's success, error or saving-state changes.
    await openPicker();
    await choose('2. Back');
    final staleRead = Completer<void>();
    release = Completer<void>();
    f.observed.sortPostUpdateGetEntered = staleRead;
    f.observed.sortPostUpdateGetRelease = release;
    await tapApply();
    await _sortProductWidgetUntil(tester,'held committed stale readback',()=>staleRead.isCompleted);
    expect(f.observed.notetypeUpdateCalls,attempts+3);
    notifier.value=other;
    await tester.pump();
    release.complete();
    await _sortProductWidgetUntil(tester,'new editor after held commit',()=>enabled()&&find.text('Sort field: Back').evaluate().length==1);
    expect(find.byKey(const Key('card-template-saved-message')),findsNothing);
    expect(find.byKey(const Key('card-template-save-error')),findsNothing);
    expect(f.observed.notetypeUpdateCalls,attempts+3);
  } on Object catch(error,stack){
    primary=error;primaryStack=stack;
  } finally {
    if (release!=null&&!release.isCompleted) {
      release.complete();
    }
    try{
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      visible?.dispose();
      await _sortProductWidgetOperation(tester,'close actual Core',f.close);
      await tester.runAsync(()=>f.root.delete(recursive:true));
    } on Object catch(error,stack){primary??=error;primaryStack??=stack;}
    try {
      await tester.binding.setSurfaceSize(null);
    } on Object catch(error,stack) { primary??=error;primaryStack??=stack; }
    if (primary!=null) {
      Error.throwWithStackTrace(primary,primaryStack!);
    }
  }
}
