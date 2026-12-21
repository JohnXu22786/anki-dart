/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart'
    show BackendError, BackendInit;
import 'package:anki_backend_protocol/anki/cards.pb.dart' show RemoveCardsRequest;
import 'package:anki_backend_protocol/anki/generic.pb.dart' show UInt32;
import 'package:anki_backend_protocol/anki/notes.pb.dart' show AddNoteRequest;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

typedef _Row = Map<String, Object?>;
typedef _Snapshot = Map<String, List<_Row>>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('A20-10 native Core exact removal and isolated immediate undo', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);

    // Deletion is inspected through a separate closed twin. No reopening of
    // the undo subject takes place between removal and immediate Undo.
    await _withCore(fixture.deletePath, (services, _) async {
      await fixture.expectPreview(services);
      expect(await _remove(services, fixture.deletedCards), 2);
    });
    final deleted = _readClosed(fixture.deletePath);
    final before = fixture.before;
    expect(
      deleted['cards'],
      before['cards']!.where((row) =>
          !fixture.deletedCards.any((id) => id.toInt() == row['id'])),
    );
    expect(deleted['notes'], before['notes']!.where(
      (row) => row['id'] != fixture.orphanNote.toInt(),
    ));
    expect(deleted['revlog'], before['revlog']);
    // Client-mode Core uses USN -1; compare complete rows (not just keys).
    expect(deleted['graves'], unorderedEquals([
      ...before['graves']!,
      for (final id in fixture.deletedCards)
        {'oid': id.toInt(), 'type': 0, 'usn': -1},
      {'oid': fixture.orphanNote.toInt(), 'type': 1, 'usn': -1},
    ]));

    await _withCore(fixture.subjectPath, (services, _) async {
      await fixture.expectPreview(services);
      final prior = await services.getUndoStatus();
      expect(await _remove(services, fixture.deletedCards), 2);
      final after = await services.getUndoStatus();
      expect(after.undo, isNotEmpty);
      expect(after.lastStep, isNot(prior.lastStep));
      await services.undoCollection();
    });
    expect(_readClosed(fixture.subjectPath), before);
    expect(_readClosed(fixture.controlPath), before);
    debugPrintSynchronously('A20_10_NATIVE_EMPTY_CARDS_REMOVE_UNDO_CLOSED');
  });

  test('A20-10 native Core merged Remove steps alias old undo cursor', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);

    await _withCore(fixture.subjectPath, (services, dispatch) async {
      var stage = 'PREVIEW';
      try {
        debugPrintSynchronously('A20_10_NATIVE_ALIAS_STAGE $stage');
        await fixture.expectPreview(services);

        stage = 'REMOVE_A';
        debugPrintSynchronously('A20_10_NATIVE_ALIAS_STAGE $stage');
        expect(await _remove(services, [fixture.orphanCard]), 1);

        stage = 'STATUS_A';
        debugPrintSynchronously('A20_10_NATIVE_ALIAS_STAGE $stage');
        final first = await services.getUndoStatus();
        expect(first.undo, isNotEmpty);

        stage = 'REMOVE_B';
        debugPrintSynchronously('A20_10_NATIVE_ALIAS_STAGE $stage');
        expect(await _remove(services, [fixture.emptySibling]), 1);

        stage = 'STATUS_B';
        debugPrintSynchronously('A20_10_NATIVE_ALIAS_STAGE $stage');
        final second = await services.getUndoStatus();
        expect(second.lastStep, isNot(first.lastStep));
        expect(second.undo, first.undo);

        // BackendCollectionService.MergeUndoEntries; this is an isolated
        // characterization of Core, never a user-visible Undo receipt.
        stage = 'MERGE_BACKEND_3_11';
        debugPrintSynchronously('A20_10_NATIVE_ALIAS_STAGE $stage');
        await dispatch(
          CoreCollectionServices.backendCollectionServiceId,
          11,
          UInt32(val: first.lastStep).writeToBuffer(),
        );

        stage = 'STATUS_AFTER_MERGE';
        debugPrintSynchronously('A20_10_NATIVE_ALIAS_STAGE $stage');
        final merged = await services.getUndoStatus();
        expect(merged.lastStep, first.lastStep);
        expect(merged.undo, first.undo);

        stage = 'PREVIEW_AFTER_MERGE';
        debugPrintSynchronously('A20_10_NATIVE_ALIAS_STAGE $stage');
        expect((await services.getEmptyCards()).notes, isEmpty);

        stage = 'UNDO';
        debugPrintSynchronously('A20_10_NATIVE_ALIAS_STAGE $stage');
        await services.undoCollection();
      } on CoreBackendException catch (error) {
        var descriptorKind = 'unparsed';
        var targetUndoOpNotFound = false;
        if (error.bytes.length <= 4096) {
          try {
            final descriptor = BackendError.fromBuffer(error.bytes);
            descriptorKind = descriptor.hasKind()
                ? descriptor.kind.name
                : 'absent';
            targetUndoOpNotFound =
                descriptor.message.contains('target undo op not found');
          } on Object {
            descriptorKind = 'invalid-or-non-protobuf';
          }
        } else {
          descriptorKind = 'oversize';
        }
        debugPrintSynchronously(
          'A20_10_NATIVE_ALIAS_ERROR stage=$stage '
          'status=${error.status} bytes=${error.bytes.length} '
          'kind=$descriptorKind targetUndoOpNotFound=$targetUndoOpNotFound',
        );
        rethrow;
      }
    });
    expect(_readClosed(fixture.subjectPath), fixture.before);
    expect(_readClosed(fixture.controlPath), fixture.before);
    debugPrintSynchronously('A20_10_NATIVE_EMPTY_CARDS_ALIAS_UNDO_CLOSED');
  });

  test('A20-10 native Core raw rollback restores rows without Undo', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);

    // Use one exclusive lease for the raw outer transaction and Core removal.
    await _withCore(fixture.subjectPath, (services, _) async {
      await fixture.expectPreview(services);
    }, rollbackFixture: fixture);
    expect(_readClosed(fixture.subjectPath), fixture.before);
    expect(_readClosed(fixture.controlPath), fixture.before);
    debugPrintSynchronously('A20_10_NATIVE_EMPTY_CARDS_RAW_ROLLBACK_CLOSED');
  });

  test('A20-10 native Core empty request characterizes undo cursor', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.dispose);

    late String cursorObservation;
    await _withCore(fixture.subjectPath, (services, _) async {
      await fixture.expectPreview(services);
      final prior = await services.getUndoStatus();
      expect(await _remove(services, const []), 0);
      final after = await services.getUndoStatus();
      await fixture.expectPreview(services);
      final sameStep = prior.lastStep == after.lastStep;
      final sameUndo = prior.undo == after.undo;
      final sameRedo = prior.redo == after.redo;
      cursorObservation = 'sameStep=$sameStep sameUndo=$sameUndo sameRedo=$sameRedo';
    });
    expect(_readClosed(fixture.subjectPath), fixture.before);
    expect(_readClosed(fixture.controlPath), fixture.before);
    debugPrintSynchronously(
      'A20_10_NATIVE_EMPTY_CARDS_NOOP_CLOSED $cursorObservation',
    );
  });
}

const _existingGrave = 123456;

typedef _Dispatch = Future<Uint8List> Function(
  int serviceId,
  int methodId,
  Uint8List request,
);

Future<void> _withCore(
  String path,
  Future<void> Function(CoreCollectionServices, _Dispatch) action, {
  _Fixture? rollbackFixture,
}) async {
  final runtime = CollectionRuntime(
    locationForProfile: (_) async => path,
    coreOwnsCollection: true,
    createCoreBackend: (_) => NativeCoreBackendTransport.open(
      initRequest: BackendInit().writeToBuffer(),
    ),
    openCoreCollectionForProfile: (_, backend, location) async {
      final media = Directory('$location.media');
      await media.create(recursive: true);
      await backend.openCollection(
        collectionPath: location,
        mediaFolderPath: media.path,
        mediaDbPath: '$location.media.db',
      );
    },
  );
  try {
    await runtime.openCore(ProfileId.defaultId);
    await runtime.withCoreCollection((backend, _) async {
      Future<Uint8List> dispatch(int service, int method, Uint8List request) =>
          backend.runServiceMethod(service, method, request);
      final services = CoreCollectionServices(dispatch);
      await action(services, dispatch);
      if (rollbackFixture != null) {
        Future<void> db(String command) async {
          await backend.runDbCommand(Uint8List.fromList(utf8.encode(command)));
        }
        await db('{"kind":"begin"}');
        try {
          expect(await _remove(services, rollbackFixture.deletedCards), 2);
          // Check the transaction's actual rows through the same Core backend;
          // a successful RPC count alone does not establish what was removed.
          final response = await backend.runDbCommand(
            Uint8List.fromList(
              utf8.encode(jsonEncode({
                'kind': 'query',
                'sql': '''
                  SELECT
                    (SELECT count(*) FROM cards WHERE id IN (?, ?)),
                    (SELECT count(*) FROM notes WHERE id = ?),
                    (SELECT count(*) FROM cards WHERE id = ? AND nid = ?),
                    (SELECT count(*) FROM notes WHERE id = ?),
                    (SELECT count(*) FROM revlog WHERE cid = ? AND ease = 4)
                ''',
                'args': [
                  rollbackFixture.orphanCard.toInt(),
                  rollbackFixture.emptySibling.toInt(),
                  rollbackFixture.orphanNote.toInt(),
                  rollbackFixture.healthySibling.toInt(),
                  rollbackFixture.mixedNote.toInt(),
                  rollbackFixture.mixedNote.toInt(),
                  rollbackFixture.orphanCard.toInt(),
                ],
                'first_row_only': true,
              })),
            ),
          );
          expect(jsonDecode(utf8.decode(response)), [
            [0, 0, 1, 1, 1],
          ]);
        } finally {
          await db('{"kind":"rollback"}');
        }
        // Do not use undo history from an out-of-band rolled-back transaction.
      }
    }, exclusive: true);
  } finally {
    await runtime.close();
  }
}

Future<int> _remove(CoreCollectionServices services, List<Int64> ids) async =>
    (await services.removeCards(RemoveCardsRequest(cardIds: ids))).count;

_Snapshot _readClosed(String path) {
  final db = sqlite.sqlite3.open(path, mode: sqlite.OpenMode.readOnly);
  try {
    return {
      for (final table in ['notes', 'cards', 'revlog', 'graves'])
        table: [
          for (final row in db.select('SELECT * FROM $table ORDER BY 1,2'))
            Map<String, Object?>.from(row),
        ],
    };
  } finally {
    db.close();
  }
}

final class _Fixture {
  const _Fixture(this.root, this.before, this.orphanNote, this.orphanCard,
      this.mixedNote, this.emptySibling, this.healthySibling);

  final Directory root;
  final _Snapshot before;
  final Int64 orphanNote;
  final Int64 orphanCard;
  final Int64 mixedNote;
  final Int64 emptySibling;
  final Int64 healthySibling;

  String get subjectPath => '${root.path}/subject.anki2';
  String get deletePath => '${root.path}/delete.anki2';
  String get controlPath => '${root.path}/control.anki2';
  List<Int64> get deletedCards => [orphanCard, emptySibling];

  Future<void> dispose() async {
    await root.delete(recursive: true);
  }

  Future<void> expectPreview(CoreCollectionServices services) async {
    final preview = await services.getEmptyCards();
    expect(preview.notes, hasLength(2));
    final groups = {for (final group in preview.notes) group.noteId: group};
    expect(groups.keys, unorderedEquals([orphanNote, mixedNote]));
    expect(groups[orphanNote]!.willDeleteNote, isTrue);
    expect(groups[orphanNote]!.cardIds, [orphanCard]);
    expect(groups[mixedNote]!.willDeleteNote, isFalse);
    expect(groups[mixedNote]!.cardIds, [emptySibling]);
    expect((await services.getCard(healthySibling)).noteId, mixedNote);
  }

  static Future<_Fixture> create() async {
    final root = await Directory.systemTemp.createTemp('anki-a20-10-native-');
    try {
      final seedPath = '${root.path}/seed.anki2';
      late Int64 orphanNote, orphanCard, mixedNote, emptySibling, healthySibling;
      await _withCore(seedPath, (services, _) async {
        final defaults = await services.defaultsForAdding();
        final cloze = (await services.getNotetypeNames()).entries
            .firstWhere((entry) => entry.name == 'Cloze');
        Future<Int64> add(Int64 type, String front, String back) async {
          final note = await services.newNote(type);
          note.fields[0] = front;
          note.fields[1] = back;
          return (await services.addNote(AddNoteRequest(
            note: note, deckId: defaults.deckId,
          ))).noteId;
        }

        orphanNote = await add(defaults.notetypeId, 'Will go empty', 'Retained back');
        orphanCard = (await services.cardsOfNote(orphanNote)).cids.single;
        final beforeAnswer = await services.getCard(orphanCard);
        final queue = await services.getQueuedCards(
          scheduler.GetQueuedCardsRequest(fetchLimit: 1),
        );
        expect(queue.cards, hasLength(1));
        final queued = queue.cards.single;
        expect(queued.card.id, orphanCard);
        await services.answerCard(scheduler.CardAnswer(
          cardId: orphanCard,
          currentState: queued.states.current,
          newState: scheduler.SchedulingState()
            ..mergeFromMessage(queued.states.easy)
            ..customData = queued.card.customData,
          rating: scheduler.CardAnswer_Rating.EASY,
          answeredAtMillis: Int64(DateTime.now().millisecondsSinceEpoch),
          millisecondsTaken: 1200,
        ));
        expect((await services.getCard(orphanCard)).reps, beforeAnswer.reps + 1);
        mixedNote = await add(cloze.id, '{{c1::keep}} {{c2::remove}}', 'Extra');
        final ordinals = <int, Int64>{
          for (final cid in (await services.cardsOfNote(mixedNote)).cids)
            (await services.getCard(cid)).templateIdx: cid,
        };
        expect(ordinals.keys, unorderedEquals([0, 1]));
        healthySibling = ordinals[0]!;
        emptySibling = ordinals[1]!;
        await add(defaults.notetypeId, 'Unrelated healthy note', 'Control');
      });

      // Seed the exact stale generated cards with a fixture-only field edit
      // while Core is closed. Scheduling and the review log came from Core.
      final db = sqlite.sqlite3.open(seedPath);
      try {
        for (final (note, text, sort) in [
          (orphanNote, '\u001fRetained back', ''),
          (mixedNote, '{{c1::keep}}\u001fExtra', 'keep'),
        ]) {
          db.execute('UPDATE notes SET flds=?, sfld=? WHERE id=?',
              [text, sort, note.toInt()]);
        }
        db.execute('INSERT INTO graves (oid,type,usn) VALUES (?,1,-1)',
            [_existingGrave]);
        final checkpoint = db.select('PRAGMA wal_checkpoint(TRUNCATE)').single;
        expect(checkpoint.columnAt(0), 0);
      } finally {
        db.close();
      }
      final preimage = _readClosed(seedPath);
      final reviews = preimage['revlog']!;
      expect(reviews, hasLength(1));
      expect(reviews.single['cid'], orphanCard.toInt());
      expect(reviews.single['ease'], 4);
      final fixture = _Fixture(root, preimage, orphanNote, orphanCard,
          mixedNote, emptySibling, healthySibling);
      for (final path in [fixture.subjectPath, fixture.deletePath, fixture.controlPath]) {
        await File(seedPath).copy(path);
      }
      return fixture;
    } catch (_) {
      await root.delete(recursive: true);
      rethrow;
    }
  }
}
