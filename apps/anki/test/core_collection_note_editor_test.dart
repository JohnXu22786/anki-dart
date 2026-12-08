/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as notetypes;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Core new-note selection falls back from an unavailable deck', () async {
    final backend = _NoteEditorCoreBackend();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);

    final controller = CollectionCardBrowserController(
      runtime,
      selectedNewNoteDeckId: () => Int64(50),
    );
    final draft = await controller.loadNewNote();

    expect(draft.deckId, Int64.ONE);
    expect(draft.deckName, 'Default');
  });
}

final class _NoteEditorCoreBackend implements CoreBackendTransport {
  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async => switch ((serviceId, methodId)) {
    (25, 3) => notes.DeckAndNotetype(
      deckId: Int64.ONE,
      notetypeId: Int64(2),
    ).writeToBuffer(),
    (23, 6) => notetypes.Notetype(
      id: Int64(2),
      name: 'Basic',
      fields: [notetypes.Notetype_Field(name: 'Front')],
    ).writeToBuffer(),
    (25, 0) => notes.Note(notetypeId: Int64(2), fields: ['']).writeToBuffer(),
    (7, 13) => decks.DeckNames(
      entries: [decks.DeckNameId(id: Int64.ONE, name: 'Default')],
    ).writeToBuffer(),
    (23, 8) => notetypes.NotetypeNames(
      entries: [notetypes.NotetypeNameId(id: Int64(2), name: 'Basic')],
    ).writeToBuffer(),
    (45, 1) => generic.StringList().writeToBuffer(),
    _ => throw StateError('Unexpected Core call $serviceId/$methodId'),
  };

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) async => Uint8List(0);

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {}

  @override
  Future<void> closeCollection() async {}

  @override
  Future<void> close() async {}
}
