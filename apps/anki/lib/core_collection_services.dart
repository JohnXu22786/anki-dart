/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_backend_protocol/anki/image_occlusion.pb.dart' as io;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessage;

/// Typed access to the pinned Core service descriptors used by note editing.
///
/// Service and method IDs are the descriptor IDs in
/// `anki_descriptors.bin`; messages are the generated versions of the pinned
/// Core protobufs. Keeping the transport callback injectable makes the wire
/// contract testable without a platform backend.
final class CoreCollectionServices {
  CoreCollectionServices(this._run);

  final Future<Uint8List> Function(int serviceId, int methodId, Uint8List data)
  _run;

  static const notesServiceId = 24;
  static const notetypesServiceId = 22;
  static const imageOcclusionServiceId = 36;
  static const decksServiceId = 4;
  static const tagsServiceId = 44;
  static const cardsServiceId = 2;
  final Map<Int64, Uint8List> _pendingAfterUpdates = {};

  Future<TResponse> _call<TResponse>(
    int serviceId,
    int methodId,
    Object request,
    TResponse Function(List<int>) decode,
  ) async => decode(
    await _run(
      serviceId,
      methodId,
      Uint8List.fromList((request as GeneratedMessage).writeToBuffer()),
    ),
  );

  // NotesService methods follow the descriptor order in notes.proto.
  Future<notes.Note> getNote(Int64 noteId) => _call(
    notesServiceId,
    6,
    notes.NoteId(nid: noteId),
    notes.Note.fromBuffer,
  );

  Future<cards.Card> getCard(Int64 cardId) => _call(
    cardsServiceId,
    0,
    cards.CardId(cid: cardId),
    cards.Card.fromBuffer,
  );

  Future<notes.Note> newNote(Int64 notetypeId) => _call(
    notesServiceId,
    0,
    notetypes.NotetypeId(ntid: notetypeId),
    notes.Note.fromBuffer,
  );

  Future<notes.DeckAndNotetype> defaultsForAdding({
    Int64 homeDeckId = Int64.ZERO,
  }) => _call(
    notesServiceId,
    3,
    notes.DefaultsForAddingRequest(homeDeckOfCurrentReviewCard: homeDeckId),
    notes.DeckAndNotetype.fromBuffer,
  );

  Future<notes.AddNoteResponse> addNote(notes.AddNoteRequest request) =>
      _call(notesServiceId, 1, request, notes.AddNoteResponse.fromBuffer);

  Future<notetypes.NotetypeNames> getNotetypeNames() => _call(
    notetypesServiceId,
    8,
    generic.Empty(),
    notetypes.NotetypeNames.fromBuffer,
  );

  Future<decks.DeckNames> getDeckNames() => _call(
    decksServiceId,
    13,
    decks.GetDeckNamesRequest(skipEmptyDefault: false, includeFiltered: false),
    decks.DeckNames.fromBuffer,
  );

  Future<generic.StringList> getAllTags() =>
      _call(tagsServiceId, 1, generic.Empty(), generic.StringList.fromBuffer);

  Future<void> updateNote(notes.Note note) async {
    final previous = _pendingAfterUpdates[note.id];
    if (previous != null) {
      await finishPendingNoteUpdate(note.id);
      if (_bytesEqual(previous, note.writeToBuffer())) return;
    }
    await _call(
      notesServiceId,
      5,
      notes.UpdateNotesRequest(notes: [note]),
      collection.OpChanges.fromBuffer,
    );
    _pendingAfterUpdates[note.id] = Uint8List.fromList(note.writeToBuffer());
    await finishPendingNoteUpdate(note.id);
  }

  bool hasPendingNoteUpdate(Int64 noteId) =>
      _pendingAfterUpdates.containsKey(noteId);

  Future<void> finishPendingNoteUpdate(Int64 noteId) async {
    if (!_pendingAfterUpdates.containsKey(noteId)) return;
    await _call(
      notesServiceId,
      9,
      notes.AfterNoteUpdatesRequest(
        nids: [noteId],
        markNotesModified: true,
        generateCards: true,
      ),
      collection.OpChangesWithCount.fromBuffer,
    );
    _pendingAfterUpdates.remove(noteId);
  }

  bool _bytesEqual(List<int> left, List<int> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  Future<notes.NoteFieldsCheckResponse> checkNoteFields(notes.Note note) =>
      _call(notesServiceId, 11, note, notes.NoteFieldsCheckResponse.fromBuffer);

  // NotetypesService methods follow the descriptor order in notetypes.proto.
  Future<notetypes.Notetype> getNotetype(Int64 id) => _call(
    notetypesServiceId,
    6,
    notetypes.NotetypeId(ntid: id),
    notetypes.Notetype.fromBuffer,
  );

  Future<collection.OpChangesWithId> addNotetype(notetypes.Notetype type) =>
      _call(notetypesServiceId, 0, type, collection.OpChangesWithId.fromBuffer);

  Future<collection.OpChanges> updateNotetype(notetypes.Notetype type) =>
      _call(notetypesServiceId, 1, type, collection.OpChanges.fromBuffer);

  Future<collection.OpChanges> removeNotetype(Int64 id) => _call(
    notetypesServiceId,
    11,
    notetypes.NotetypeId(ntid: id),
    collection.OpChanges.fromBuffer,
  );

  Future<notetypes.ChangeNotetypeInfo> getChangeNotetypeInfo({
    required Int64 oldNotetypeId,
    required Int64 newNotetypeId,
  }) => _call(
    notetypesServiceId,
    14,
    notetypes.GetChangeNotetypeInfoRequest(
      oldNotetypeId: oldNotetypeId,
      newNotetypeId: newNotetypeId,
    ),
    notetypes.ChangeNotetypeInfo.fromBuffer,
  );

  Future<collection.OpChanges> changeNotetype(
    notetypes.ChangeNotetypeRequest request,
  ) => _call(notetypesServiceId, 15, request, collection.OpChanges.fromBuffer);

  Future<collection.OpChanges> restoreNotetypeToStock(
    notetypes.RestoreNotetypeToStockRequest request,
  ) => _call(notetypesServiceId, 17, request, collection.OpChanges.fromBuffer);

  // ImageOcclusionService methods follow image_occlusion.proto order.
  Future<collection.OpChanges> addImageOcclusionNotetype() => _call(
    imageOcclusionServiceId,
    3,
    generic.Empty(),
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChanges> addImageOcclusionNote(
    io.AddImageOcclusionNoteRequest request,
  ) => _call(
    imageOcclusionServiceId,
    4,
    request,
    collection.OpChanges.fromBuffer,
  );

  Future<collection.OpChanges> updateImageOcclusionNote(
    io.UpdateImageOcclusionNoteRequest request,
  ) => _call(
    imageOcclusionServiceId,
    5,
    request,
    collection.OpChanges.fromBuffer,
  );
}
