/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:typed_data';

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_stub.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart'
    show
        CustomStudyLimitKind,
        CustomStudyLimitRequest,
        CustomStudyTagsRequest,
        DeckPickerDeck;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:anki_dart/anki_dart.dart' show CustomStudyCardState;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show DatabaseCheckProgress, DatabaseCheckStage;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'all custom study variants use active Core Scheduler services',
    () async {
      final submitted = <scheduler.CustomStudyRequest>[];
      final backend = _FakeCoreBackend((serviceId, methodId, request, _) async {
        if (serviceId == 7 && methodId == 22) {
          final deck = decks.DeckId.fromBuffer(request);
          expect(deck.did, Int64(123));
          return Empty().writeToBuffer();
        }
        if (serviceId == 29 && methodId == 1) {
          final query = search.SearchRequest.fromBuffer(request);
          expect(query.search, contains('deck:Default'));
          return search.SearchResponse(ids: [Int64(42)]).writeToBuffer();
        }
        if (serviceId == 13 && methodId == 28) {
          final defaults = scheduler.CustomStudyDefaultsRequest.fromBuffer(
            request,
          );
          expect(defaults.deckId, Int64(123));
          return scheduler.CustomStudyDefaultsResponse(
            tags: [
              scheduler.CustomStudyDefaultsResponse_Tag(
                name: 'biology',
                include: true,
              ),
              scheduler.CustomStudyDefaultsResponse_Tag(
                name: 'history',
                exclude: true,
              ),
            ],
            extendNew: 10,
            extendReview: 20,
            availableNew: 30,
            availableReview: 40,
            availableNewInChildren: 3,
            availableReviewInChildren: 4,
          ).writeToBuffer();
        }
        expect((serviceId, methodId), (13, 27));
        final study = scheduler.CustomStudyRequest.fromBuffer(request);
        expect(study.deckId, Int64(123));
        submitted.add(study);
        return collection.OpChanges().writeToBuffer();
      });
      final runtime = _runtime(backend);
      await runtime.openCore(const ProfileId('active'));
      addTearDown(runtime.close);
      final repository = CollectionDeckPickerRepository(runtime);
      final deck = DeckPickerDeck(
        id: 123,
        exactId: Int64(123),
        name: 'Default',
      );

      await repository.selectStudyDeck(deck);
      expect(await repository.customStudyTags(deck), ['biology', 'history']);
      final tagOptions = await repository.customStudyTagOptions(deck);
      expect(tagOptions.includedTags, ['biology']);
      expect(tagOptions.excludedTags, ['history']);
      await repository.createCustomStudy(
        deck,
        const CustomStudyTagsRequest(
          state: CustomStudyCardState.NewCardsOnly,
          cardLimit: 25,
          includedTags: ['biology'],
          excludedTags: ['history'],
        ),
      );
      expect(await repository.hasReviewAheadCards(deck, 5), isTrue);
      await repository.createReviewAhead(deck, 5);
      expect(await repository.hasForgottenCards(deck, 3), isTrue);
      await repository.createForgottenCards(deck, 3);
      await repository.createPreviewNewCards(deck, 4);
      final limits = await repository.customStudyLimitDefaults(deck);
      expect(limits.extendNew, 10);
      expect(limits.extendReview, 20);
      expect(limits.availableNew, 30);
      expect(limits.availableReview, 40);
      expect(limits.availableNewInChildren, 3);
      expect(limits.availableReviewInChildren, 4);
      await repository.extendTodayLimits(
        deck,
        const CustomStudyLimitRequest(
          kind: CustomStudyLimitKind.newCards,
          delta: 7,
        ),
      );
      await repository.extendTodayLimits(
        deck,
        const CustomStudyLimitRequest(
          kind: CustomStudyLimitKind.reviewCards,
          delta: 9,
        ),
      );

      expect(submitted, hasLength(6));
      expect(
        submitted[0].cram.kind,
        scheduler.CustomStudyRequest_Cram_CramKind.CRAM_KIND_NEW,
      );
      expect(submitted[0].cram.cardLimit, 25);
      expect(submitted[0].cram.tagsToInclude, ['biology']);
      expect(submitted[0].cram.tagsToExclude, ['history']);
      expect(submitted[1].reviewAheadDays, 5);
      expect(submitted[2].forgotDays, 3);
      expect(submitted[3].previewDays, 4);
      expect(submitted[4].newLimitDelta, 7);
      expect(submitted[5].reviewLimitDelta, 9);
      expect(backend.calls.where((call) => call.$2 == 27), hasLength(6));
      expect(backend.calls.where((call) => call.$2 == 28), hasLength(3));
      expect(backend.calls.where((call) => call.$2 == 1), hasLength(2));
      expect(backend.calls.where((call) => call.$2 == 22), hasLength(1));
    },
  );

  test(
    'Core database check reports Core findings and localized progress',
    () async {
      final progressSeen = Completer<void>();
      final checkResult = Completer<Uint8List>();
      var progressSent = false;
      final backend = _FakeCoreBackend((
        serviceId,
        methodId,
        request,
        concurrent,
      ) async {
        expect(serviceId, 3);
        if (methodId == 6) {
          expect(request, Empty().writeToBuffer());
          expect(concurrent, isFalse);
          return checkResult.future;
        }
        expect(methodId, 4);
        expect(request, Empty().writeToBuffer());
        expect(concurrent, isTrue);
        if (!progressSent) {
          progressSent = true;
          progressSeen.complete();
        }
        return collection.Progress(
          databaseCheck: collection.Progress_DatabaseCheck(
            stage: 'Checking cards',
            stageCurrent: 2,
            stageTotal: 8,
          ),
        ).writeToBuffer();
      });
      final runtime = _runtime(backend);
      await runtime.openCore(const ProfileId('active'));
      addTearDown(runtime.close);
      final repository = CollectionDeckPickerRepository(runtime);
      final progress = <DatabaseCheckProgress>[];

      final resultFuture = repository.checkDatabase(onProgress: progress.add);
      await progressSeen.future;
      checkResult.complete(
        collection.CheckDatabaseResponse(
          problems: [
            'Core finding: repaired one card',
            'Core finding: no issues',
          ],
        ).writeToBuffer(),
      );

      final result = await resultFuture;
      expect(result.coreProblems, [
        'Core finding: repaired one card',
        'Core finding: no issues',
      ]);
      expect(result.isComplete, isTrue);
      expect(progress, hasLength(1));
      expect(progress.single.stage, DatabaseCheckStage.integrity);
      expect(progress.single.stageLabel, 'Checking cards');
      expect(progress.single.current, 2);
      expect(progress.single.total, 8);
      expect(backend.calls.map((call) => call.$2), [6, 4]);
    },
  );

  test(
    'captured repair rejects a switched runtime on the same repository',
    () async {
      const beforePrompt = ProfileId('before-prompt');
      const afterPrompt = ProfileId('after-prompt');
      const beforePath = '/tmp/core-check-before-prompt.anki2';
      const afterPath = '/tmp/core-check-after-prompt.anki2';
      var selectedProfile = beforePrompt;
      final openedCollections = <(ProfileId, String)>[];
      final repairedCollections = <(ProfileId, String)>[];
      final backend = _FakeCoreBackend((serviceId, methodId, _, _) async {
        expect(serviceId, 3);
        if (methodId == 4) return collection.Progress().writeToBuffer();
        expect(methodId, 6);
        repairedCollections.add(openedCollections.last);
        return collection.CheckDatabaseResponse().writeToBuffer();
      });
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async =>
            profile == beforePrompt ? beforePath : afterPath,
        coreOwnsCollection: true,
        // Reuse the transport identity to test the profile guard separately.
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (profile, _, path) async {
          expect(profile, selectedProfile);
          openedCollections.add((profile, path));
        },
      );
      addTearDown(runtime.close);
      await runtime.openCore(beforePrompt);
      final repository = CollectionDeckPickerRepository(runtime);
      final prior = repository.captureDatabaseCheckTarget()!;

      await runtime.switchProfile(afterPrompt, () async {
        selectedProfile = afterPrompt;
      });
      expect(runtime.openProfileId, isNull);
      await runtime.openCore(afterPrompt);
      expect(runtime.openProfileId, afterPrompt);
      expect(openedCollections, [
        (beforePrompt, beforePath),
        (afterPrompt, afterPath),
      ]);
      await expectLater(
        prior(onProgress: (_) {}),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'The active collection changed.',
          ),
        ),
      );
      expect(backend.calls, isEmpty);
      expect(repairedCollections, isEmpty);

      final current = repository.captureDatabaseCheckTarget()!;
      expect((await current(onProgress: (_) {})).isComplete, isTrue);
      expect(backend.calls.where((call) => call.$2 == 6), hasLength(1));
      expect(repairedCollections, [(afterPrompt, afterPath)]);
    },
  );

  test(
    'Core database check holds its active collection lease through completion',
    () async {
      final checkResult = Completer<Uint8List>();
      final backend = _FakeCoreBackend((
        serviceId,
        methodId,
        request,
        concurrent,
      ) async {
        if (methodId == 6) return checkResult.future;
        return collection.Progress().writeToBuffer();
      });
      final runtime = _runtime(backend);
      await runtime.openCore(const ProfileId('active'));

      final resultFuture = CollectionDeckPickerRepository(runtime)
          .checkDatabase(onProgress: (_) {});
      await Future<void>.delayed(const Duration(milliseconds: 10));
      var closed = false;
      final closeFuture = runtime.close().then((_) => closed = true);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(closed, isFalse);

      checkResult.complete(
        collection.CheckDatabaseResponse(problems: ['done']).writeToBuffer(),
      );
      expect((await resultFuture).coreProblems, ['done']);
      await closeFuture;
      expect(closed, isTrue);
      expect(backend.closeCalls, 1);
    },
  );
}

CollectionRuntime _runtime(_FakeCoreBackend backend) => CollectionRuntime(
  locationForProfile: (_) async => '/tmp/core-check.anki2',
  coreOwnsCollection: true,
  createCoreBackend: (_) async => backend,
  openCoreCollectionForProfile: (_, _, _) async {},
);

final class _FakeCoreBackend implements CoreBackendTransport {
  _FakeCoreBackend(this.handler);

  final Future<Uint8List> Function(
    int serviceId,
    int methodId,
    Uint8List request,
    bool allowConcurrent,
  )
  handler;
  final calls = <(int, int, bool)>[];
  int closeCalls = 0;

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) {
    calls.add((serviceId, methodId, allowConcurrent));
    return handler(serviceId, methodId, protobufRequest, allowConcurrent);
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
  Future<void> close() async {
    closeCalls++;
  }
}
