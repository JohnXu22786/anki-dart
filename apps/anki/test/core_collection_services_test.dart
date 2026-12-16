/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_app/core_collection_services.dart';
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    as card_rendering;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/image_occlusion.pb.dart' as io;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('notetype updates and card previews use typed Core RPCs', () async {
    final calls = <(int, int, Uint8List)>[];
    final service = CoreCollectionServices((
      serviceId,
      methodId,
      request,
    ) async {
      calls.add((serviceId, methodId, request));
      return switch ((serviceId, methodId)) {
        (CoreCollectionServices.backendNotetypesServiceId, 1) =>
          collection.OpChanges().writeToBuffer(),
        (CoreCollectionServices.backendCardRenderingServiceId, 7) =>
          card_rendering.RenderCardResponse(
            questionNodes: [card_rendering.RenderedTemplateNode(text: 'front')],
            answerNodes: [card_rendering.RenderedTemplateNode(text: 'back')],
          ).writeToBuffer(),
        (CoreCollectionServices.backendCardRenderingServiceId, 6) =>
          card_rendering.RenderCardResponse(
            questionNodes: [card_rendering.RenderedTemplateNode(text: 'saved')],
          ).writeToBuffer(),
        _ => throw StateError('Unexpected Core RPC $serviceId:$methodId'),
      };
    });
    final notetype = notetypes.Notetype(id: Int64(41), name: 'Updated');
    await service.updateNotetype(notetype);
    final response = await service.renderUncommittedCard(
      card_rendering.RenderUncommittedCardRequest(
        note: notes.Note(notetypeId: Int64(41)),
        cardOrd: 0,
        template: notetypes.Notetype_Template(name: 'Card 1'),
        fillEmpty: true,
      ),
    );
    final existing = await service.renderExistingCard(
      card_rendering.RenderExistingCardRequest(
        cardId: Int64(99),
        browser: true,
      ),
    );

    expect(calls.map((call) => (call.$1, call.$2)), [
      (CoreCollectionServices.backendNotetypesServiceId, 1),
      (CoreCollectionServices.backendCardRenderingServiceId, 7),
      (CoreCollectionServices.backendCardRenderingServiceId, 6),
    ]);
    expect(notetypes.Notetype.fromBuffer(calls.first.$3).name, 'Updated');
    final preview = card_rendering.RenderUncommittedCardRequest.fromBuffer(
      calls[1].$3,
    );
    expect(preview.note.notetypeId, Int64(41));
    expect(preview.template.name, 'Card 1');
    expect(response.questionNodes.single.text, 'front');
    expect(response.answerNodes.single.text, 'back');
    final existingRequest = card_rendering.RenderExistingCardRequest.fromBuffer(
      calls.last.$3,
    );
    expect(existingRequest.cardId, Int64(99));
    expect(existingRequest.browser, isTrue);
    expect(existing.questionNodes.single.text, 'saved');
  });

  test(
    'note update retries card regeneration after a partial Core save',
    () async {
      final calls = <(int, int, Uint8List)>[];
      var failAfterUpdateOnce = true;
      final service = CoreCollectionServices((
        serviceId,
        methodId,
        request,
      ) async {
        calls.add((serviceId, methodId, request));
        if (methodId == 9 && failAfterUpdateOnce) {
          failAfterUpdateOnce = false;
          throw StateError('injected after-update failure');
        }
        return switch (methodId) {
          5 => collection.OpChanges().writeToBuffer(),
          9 => collection.OpChangesWithCount().writeToBuffer(),
          _ => throw StateError('Unexpected method $methodId'),
        };
      });
      final note = notes.Note(
        id: Int64(42),
        notetypeId: Int64(17),
        fields: ['front', 'back'],
        tags: ['tag'],
      );

      await expectLater(service.updateNote(note), throwsStateError);
      expect(service.hasPendingNoteUpdate(note.id), isTrue);
      await service.updateNote(note);

      expect(calls.map((call) => (call.$1, call.$2)), [
        (CoreCollectionServices.backendNotesServiceId, 5),
        (CoreCollectionServices.backendNotesServiceId, 9),
        (CoreCollectionServices.backendNotesServiceId, 9),
      ]);
      final update = notes.UpdateNotesRequest.fromBuffer(calls.first.$3);
      expect(update.notes.single.id, Int64(42));
      expect(update.notes.single.fields, ['front', 'back']);
      final after = notes.AfterNoteUpdatesRequest.fromBuffer(calls[1].$3);
      expect(after.nids, [Int64(42)]);
      expect(after.generateCards, isTrue);
      expect(after.markNotesModified, isTrue);
      expect(service.hasPendingNoteUpdate(note.id), isFalse);
    },
  );

  test(
    'closing an editor retries Core post-update without resubmitting the note',
    () async {
      final calls = <int>[];
      final service = CoreCollectionServices((_, method, request) async {
        calls.add(method);
        if (method == 5) return collection.OpChanges().writeToBuffer();
        expect(notes.AfterNoteUpdatesRequest.fromBuffer(request).nids, [
          Int64(42),
        ]);
        if (calls.length <= 3) throw StateError('post-update unavailable');
        return collection.OpChangesWithCount().writeToBuffer();
      });
      final note = notes.Note(id: Int64(42), fields: ['changed', 'back']);
      await expectLater(service.updateNote(note), throwsStateError);
      await expectLater(
        service.finishPendingNoteUpdate(note.id),
        throwsStateError,
      );
      await service.finishPendingNoteUpdate(note.id);
      await service.finishPendingNoteUpdate(note.id);
      expect(calls, [5, 9, 9, 9]);
    },
  );

  test(
    'edited Core values are saved after completing a pending update',
    () async {
      final calls = <int>[];
      var failAfterUpdateOnce = true;
      final service = CoreCollectionServices((_, methodId, _) async {
        calls.add(methodId);
        if (methodId == 9 && failAfterUpdateOnce) {
          failAfterUpdateOnce = false;
          throw StateError('injected after-update failure');
        }
        return switch (methodId) {
          5 => collection.OpChanges().writeToBuffer(),
          9 => collection.OpChangesWithCount().writeToBuffer(),
          _ => throw StateError('Unexpected method $methodId'),
        };
      });
      final initial = notes.Note(
        id: Int64(42),
        notetypeId: Int64(17),
        fields: ['front', 'back'],
        tags: ['tag'],
      );

      await expectLater(service.updateNote(initial), throwsStateError);
      await service.updateNote(
        notes.Note(
          id: initial.id,
          notetypeId: initial.notetypeId,
          fields: ['edited front', 'back'],
          tags: initial.tags,
        ),
      );

      expect(calls, [5, 9, 9, 5, 9]);
    },
  );

  test(
    'notetype change info preserves both IDs in the typed request',
    () async {
      Uint8List? requestBytes;
      final service = CoreCollectionServices((
        serviceId,
        methodId,
        request,
      ) async {
        expect(serviceId, CoreCollectionServices.backendNotetypesServiceId);
        expect(methodId, 14);
        requestBytes = request;
        return notetypes.ChangeNotetypeInfo().writeToBuffer();
      });

      await service.getChangeNotetypeInfo(
        oldNotetypeId: Int64(12),
        newNotetypeId: Int64(9007199254740993),
      );

      final request = notetypes.GetChangeNotetypeInfoRequest.fromBuffer(
        requestBytes!,
      );
      expect(request.oldNotetypeId, Int64(12));
      expect(request.newNotetypeId, Int64(9007199254740993));
    },
  );

  test(
    'stock note-type management uses Core get, add, remove, and restore RPCs',
    () async {
      final calls = <(int, int, Uint8List)>[];
      final service = CoreCollectionServices((
        serviceId,
        methodId,
        request,
      ) async {
        calls.add((serviceId, methodId, request));
        return switch (methodId) {
          5 => generic.Json(
            json: utf8.encode('{"name":"Basic"}'),
          ).writeToBuffer(),
          2 => collection.OpChangesWithId(id: Int64(91)).writeToBuffer(),
          11 || 17 => collection.OpChanges().writeToBuffer(),
          _ => throw StateError('Unexpected notetype method $methodId'),
        };
      });

      final added = await service.addStockNotetype(
        notetypes.StockNotetype_Kind.KIND_BASIC,
      );
      await service.removeNotetype(Int64(91));
      await service.restoreNotetypeToStock(
        notetypes.RestoreNotetypeToStockRequest(
          notetypeId: notetypes.NotetypeId(ntid: Int64(91)),
        ),
      );

      expect(added.id, Int64(91));
      expect(calls.map((call) => (call.$1, call.$2)), [
        (CoreCollectionServices.backendNotetypesServiceId, 5),
        (CoreCollectionServices.backendNotetypesServiceId, 2),
        (CoreCollectionServices.backendNotetypesServiceId, 11),
        (CoreCollectionServices.backendNotetypesServiceId, 17),
      ]);
      expect(
        notetypes.StockNotetype.fromBuffer(calls.first.$3).kind,
        notetypes.StockNotetype_Kind.KIND_BASIC,
      );
      expect(
        utf8.decode(generic.Json.fromBuffer(calls[1].$3).json),
        '{"name":"Basic"}',
      );
    },
  );

  test('new-note defaults and picker data use their Core services', () async {
    final calls = <(int, int)>[];
    final service = CoreCollectionServices((serviceId, methodId, _) async {
      calls.add((serviceId, methodId));
      return switch ((serviceId, methodId)) {
        (25, 3) => notes.DeckAndNotetype(
          deckId: Int64(9),
          notetypeId: Int64(11),
        ).writeToBuffer(),
        (23, 8) => notetypes.NotetypeNames(
          entries: [notetypes.NotetypeNameId(id: Int64(11), name: 'Basic')],
        ).writeToBuffer(),
        (7, 13) => decks.DeckNames(
          entries: [decks.DeckNameId(id: Int64(9), name: 'Default')],
        ).writeToBuffer(),
        (45, 1) => generic.StringList(vals: ['tag']).writeToBuffer(),
        _ => throw StateError('Unexpected service method $serviceId/$methodId'),
      };
    });

    final defaults = await service.defaultsForAdding();
    final types = await service.getNotetypeNames();
    final deckNames = await service.getDeckNames();
    final tags = await service.getAllTags();

    expect(defaults.deckId, Int64(9));
    expect(types.entries.single.name, 'Basic');
    expect(deckNames.entries.single.name, 'Default');
    expect(tags.vals, ['tag']);
    expect(calls, [(25, 3), (23, 8), (7, 13), (45, 1)]);
  });

  test(
    'Core browser card rows resolve through the typed card service',
    () async {
      final service = CoreCollectionServices((
        serviceId,
        methodId,
        request,
      ) async {
        expect(serviceId, 5);
        expect(methodId, 0);
        expect(cards.CardId.fromBuffer(request).cid, Int64(700));
        return cards.Card(id: Int64(700), noteId: Int64(800)).writeToBuffer();
      });

      final card = await service.getCard(Int64(700));
      expect(card.noteId, Int64(800));
    },
  );

  test(
    'Image Occlusion setup and note changes use typed service methods',
    () async {
      final methods = <int>[];
      final service = CoreCollectionServices((
        serviceId,
        methodId,
        request,
      ) async {
        expect(serviceId, 37);
        methods.add(methodId);
        switch (methodId) {
          case 3:
            generic.Empty.fromBuffer(request);
          case 4:
            final add = io.AddImageOcclusionNoteRequest.fromBuffer(request);
            expect(add.imagePath, 'image.png');
            expect(add.tags, ['tag']);
          case 5:
            final update = io.UpdateImageOcclusionNoteRequest.fromBuffer(
              request,
            );
            expect(update.noteId, Int64(42));
            expect(update.tags, ['tag']);
          default:
            throw StateError('Unexpected method $methodId');
        }
        return collection.OpChanges().writeToBuffer();
      });

      await service.addImageOcclusionNotetype();
      await service.addImageOcclusionNote(
        io.AddImageOcclusionNoteRequest(imagePath: 'image.png', tags: ['tag']),
      );
      await service.updateImageOcclusionNote(
        io.UpdateImageOcclusionNoteRequest(noteId: Int64(42), tags: ['tag']),
      );
      expect(methods, [3, 4, 5]);
    },
  );
}
