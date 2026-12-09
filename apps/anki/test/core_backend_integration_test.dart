/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'dart:typed_data';

import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart' show DeckPickerDeck;
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    show Progress, Progress_Value;
import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
