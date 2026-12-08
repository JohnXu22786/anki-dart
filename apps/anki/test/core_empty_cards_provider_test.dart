/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_stub.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    as card_rendering;
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Core empty-card load and preserve-note delete use pinned services',
    () async {
      final backend = _FakeCoreBackend((serviceId, methodId, request) async {
        if (serviceId == 27 && methodId == 5) {
          expect(request, Empty().writeToBuffer());
          return card_rendering.EmptyCardsReport(
            report: 'Found three empty cards.',
            notes: [
              card_rendering.EmptyCardsReport_NoteWithEmptyCards(
                noteId: Int64(10),
                cardIds: [Int64(1), Int64(2), Int64(3)],
                willDeleteNote: true,
              ),
              card_rendering.EmptyCardsReport_NoteWithEmptyCards(
                noteId: Int64(20),
                cardIds: [Int64(4)],
                willDeleteNote: false,
              ),
            ],
          ).writeToBuffer();
        }
        expect((serviceId, methodId), (5, 2));
        final parsed = cards.RemoveCardsRequest.fromBuffer(request);
        expect(parsed.cardIds, [Int64(2), Int64(3), Int64(4)]);
        return collection.OpChangesWithCount(count: 3).writeToBuffer();
      });
      final runtime = _runtime(backend);
      await runtime.openCore(const ProfileId('active'));
      addTearDown(runtime.close);
      final repository = CollectionDeckPickerRepository(runtime);

      expect(repository.isEmptyCardsAvailable, isTrue);
      final report = await repository.loadEmptyCards();
      expect(report.report, 'Found three empty cards.');
      expect(report.notes, hasLength(2));
      expect(await repository.deleteEmptyCards(report, preserveNotes: true), 3);
      expect(backend.calls, [(27, 5), (5, 2)]);
    },
  );

  test(
    'Core empty-card deletion preserves all empty notes when requested',
    () async {
      late cards.RemoveCardsRequest received;
      final backend = _FakeCoreBackend((serviceId, methodId, request) async {
        received = cards.RemoveCardsRequest.fromBuffer(request);
        return collection.OpChangesWithCount(count: 2).writeToBuffer();
      });
      final runtime = _runtime(backend);
      await runtime.openCore(const ProfileId('active'));
      addTearDown(runtime.close);
      final repository = CollectionDeckPickerRepository(runtime);
      final report = card_rendering.EmptyCardsReport(
        notes: [
          card_rendering.EmptyCardsReport_NoteWithEmptyCards(
            noteId: Int64(10),
            cardIds: [Int64(1), Int64(2)],
            willDeleteNote: true,
          ),
        ],
      );

      await repository.deleteEmptyCards(report, preserveNotes: false);

      expect(received.cardIds, [Int64(1), Int64(2)]);
    },
  );
}

CollectionRuntime _runtime(_FakeCoreBackend backend) => CollectionRuntime(
  locationForProfile: (_) async => '/tmp/core-empty-cards.anki2',
  coreOwnsCollection: true,
  createCoreBackend: (_) async => backend,
  openCoreCollectionForProfile: (_, _, _) async {},
);

final class _FakeCoreBackend implements CoreBackendTransport {
  _FakeCoreBackend(this.handler);

  final Future<Uint8List> Function(int serviceId, int methodId, Uint8List data)
  handler;
  final calls = <(int, int)>[];

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) {
    calls.add((serviceId, methodId));
    return handler(serviceId, methodId, protobufRequest);
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) =>
      throw UnimplementedError();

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
