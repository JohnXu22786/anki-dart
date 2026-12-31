/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart' show DeckPickerDeck;
import 'package:anki_app/text_export_delivery.dart';
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:anki_backend_protocol/anki/import_export.pb.dart' as io;
import 'package:anki_dart/profile_onboarding.dart';
import 'package:anki_dart/deck_picker.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Core export waits for nested deck projection to finish', () async {
    final parentSearchStarted = Completer<void>();
    final releaseParentSearch = Completer<void>();
    final childSearchStarted = Completer<void>();
    final releaseChildSearch = Completer<void>();
    var collectionOpen = true;
    var exportStarted = false;
    final backend = _FakeCoreBackend((serviceId, methodId, request) async {
      if (serviceId == CoreCollectionServices.backendDecksServiceId &&
          methodId == CoreCollectionServices.backendDeckTreeMethodId) {
        return decks.DeckTreeNode(
          children: [
            decks.DeckTreeNode(
              deckId: Int64(1),
              name: 'Parent',
              children: [decks.DeckTreeNode(deckId: Int64(2), name: 'Child')],
            ),
          ],
        ).writeToBuffer();
      }
      if (serviceId == CoreCollectionServices.backendDecksServiceId &&
          methodId == CoreCollectionServices.backendDeckGetCurrentMethodId) {
        return decks.Deck(id: Int64(1), name: 'Default').writeToBuffer();
      }
      if (serviceId == CoreCollectionServices.backendSearchServiceId &&
          methodId == 1) {
        final query = search.SearchRequest.fromBuffer(request).search;
        if (query.contains('Parent') && !parentSearchStarted.isCompleted) {
          parentSearchStarted.complete();
          await releaseParentSearch.future;
        }
        if (query.contains('Child') && !childSearchStarted.isCompleted) {
          childSearchStarted.complete();
          await releaseChildSearch.future;
        }
        if (!collectionOpen) throw StateError('collection is closed');
        return search.SearchResponse().writeToBuffer();
      }
      if (serviceId == CoreCollectionServices.backendCollectionServiceId &&
          methodId ==
              CoreCollectionServices.backendCollectionGetUndoStatusMethodId) {
        if (!collectionOpen) throw StateError('collection is closed');
        return collection.UndoStatus().writeToBuffer();
      }
      if (serviceId == CoreServiceMethod.backendImportExportService &&
          methodId == CoreServiceMethod.exportCollectionPackage) {
        exportStarted = true;
        collectionOpen = false;
        final output = io.ExportCollectionPackageRequest.fromBuffer(request);
        await File(output.outPath).writeAsBytes([1, 2, 3]);
        return Uint8List(0);
      }
      if (serviceId == CoreServiceMethod.backendCollectionService &&
          methodId == CoreServiceMethod.backendCollectionOpen) {
        collectionOpen = true;
        return Uint8List(0);
      }
      throw StateError('Unexpected Core RPC $serviceId:$methodId');
    });
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => '/tmp/core-projection-export.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(const ProfileId('active'));
    addTearDown(runtime.close);
    final repository = CollectionDeckPickerRepository(runtime);
    final flows = CoreCollectionFlows(runtime);

    final loading = repository.loadDecks();
    await parentSearchStarted.future;
    final exporting = flows.exportCollectionPackage(
      includeMedia: true,
      legacy: false,
    );
    await Future<void>.delayed(Duration.zero);
    expect(exportStarted, isFalse);
    releaseParentSearch.complete();
    await childSearchStarted.future;
    await Future<void>.delayed(Duration.zero);
    expect(exportStarted, isFalse);
    releaseChildSearch.complete();
    final loaded = await loading;
    expect(loaded.single.children.single.name, 'Parent::Child');
    await exporting;
    expect(exportStarted, isTrue);
  });

  test(
    'collection export refreshes Core undo state after success and failure',
    () async {
      var undoStatus = collection.UndoStatus(undo: 'Previous collection edit');
      var studyCollapsed = false;
      var failExport = false;
      final backend = _FakeCoreBackend((serviceId, methodId, request) async {
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId == CoreCollectionServices.backendDeckGetMethodId) {
          expect(decks.DeckId.fromBuffer(request).did, Int64(41));
          return decks.Deck(
            id: Int64(41),
            name: 'Core deck',
            common: decks.Deck_Common(studyCollapsed: studyCollapsed),
          ).writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId == CoreCollectionServices.backendDeckTreeMethodId) {
          return decks.DeckTreeNode(
            children: [
              decks.DeckTreeNode(
                deckId: Int64(41),
                name: 'Core deck',
                collapsed: studyCollapsed,
              ),
            ],
          ).writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId ==
                CoreCollectionServices.backendDeckSetCollapsedMethodId) {
          final change = decks.SetDeckCollapsedRequest.fromBuffer(request);
          expect(change.deckId, Int64(41));
          expect(change.scope, decks.SetDeckCollapsedRequest_Scope.REVIEWER);
          expect(change.collapsed, !studyCollapsed);
          studyCollapsed = change.collapsed;
          undoStatus = collection.UndoStatus(undo: 'Collection edit');
          return generic.Empty().writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendCollectionServiceId &&
            methodId ==
                CoreCollectionServices.backendCollectionGetUndoStatusMethodId) {
          return undoStatus.writeToBuffer();
        }
        throw StateError('Unexpected Core RPC $serviceId:$methodId');
      });
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => '/tmp/core-export-undo.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(const ProfileId('active'));
      addTearDown(runtime.close);
      final repository = CollectionDeckPickerRepository(
        runtime,
        exportDeckHandler: (_) async {
          undoStatus = collection.UndoStatus();
          if (failExport) throw StateError('package export failed');
          return TextExportArtifact(
            fileName: 'collection.colpkg',
            bytes: Uint8List.fromList([1]),
          );
        },
      );
      const request = DeckPickerExportDeckRequest(
        format: DeckPickerExportFormat.collection,
        deckId: null,
        options: DeckPickerExportOptions(includeMedia: true),
      );

      await repository.toggleDeckExpand(41);
      expect(repository.canUndoCollectionOperation, isTrue);
      final generationBeforeSuccess = repository.collectionUndoGeneration;
      await repository.exportDeck(request);
      expect(repository.collectionUndoGeneration, generationBeforeSuccess + 1);
      expect(repository.canUndoCollectionOperation, isFalse);
      expect(repository.collectionUndoLabel, isNull);

      await repository.toggleDeckExpand(41);
      expect(repository.canUndoCollectionOperation, isTrue);
      final generationBeforeFailure = repository.collectionUndoGeneration;
      failExport = true;
      await expectLater(
        repository.exportDeck(request),
        throwsA(isA<StateError>()),
      );
      expect(repository.collectionUndoGeneration, generationBeforeFailure + 1);
      expect(repository.canUndoCollectionOperation, isFalse);
      expect(repository.collectionUndoLabel, isNull);
    },
  );

  test(
    'collection export invalidates earlier undo actions before it starts',
    () async {
      var undoStatus = collection.UndoStatus(undo: 'Previous collection edit');
      var studyCollapsed = false;
      final backend = _FakeCoreBackend((serviceId, methodId, request) async {
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId == CoreCollectionServices.backendDeckGetMethodId) {
          expect(decks.DeckId.fromBuffer(request).did, Int64(41));
          return decks.Deck(
            id: Int64(41),
            name: 'Core deck',
            common: decks.Deck_Common(studyCollapsed: studyCollapsed),
          ).writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId == CoreCollectionServices.backendDeckTreeMethodId) {
          return decks.DeckTreeNode(
            children: [
              decks.DeckTreeNode(
                deckId: Int64(41),
                name: 'Core deck',
                collapsed: studyCollapsed,
              ),
            ],
          ).writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId ==
                CoreCollectionServices.backendDeckSetCollapsedMethodId) {
          final change = decks.SetDeckCollapsedRequest.fromBuffer(request);
          expect(change.deckId, Int64(41));
          expect(change.scope, decks.SetDeckCollapsedRequest_Scope.REVIEWER);
          expect(change.collapsed, !studyCollapsed);
          studyCollapsed = change.collapsed;
          return generic.Empty().writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendCollectionServiceId &&
            methodId ==
                CoreCollectionServices.backendCollectionGetUndoStatusMethodId) {
          return undoStatus.writeToBuffer();
        }
        throw StateError('Unexpected Core RPC $serviceId:$methodId');
      });
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => '/tmp/core-export-undo-pending.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(const ProfileId('active'));
      addTearDown(runtime.close);
      final exportStarted = Completer<void>();
      final releaseExport = Completer<void>();
      final repository = CollectionDeckPickerRepository(
        runtime,
        exportDeckHandler: (_) async {
          exportStarted.complete();
          await releaseExport.future;
          undoStatus = collection.UndoStatus();
          return TextExportArtifact(
            fileName: 'collection.colpkg',
            bytes: Uint8List.fromList([1]),
          );
        },
      );
      const request = DeckPickerExportDeckRequest(
        format: DeckPickerExportFormat.collection,
        deckId: null,
        options: DeckPickerExportOptions(includeMedia: true),
      );

      await repository.toggleDeckExpand(41);
      final originalGeneration = repository.collectionUndoGeneration;
      expect(repository.canUndoCollectionOperation, isTrue);

      final exporting = repository.exportDeck(request);
      await exportStarted.future;
      expect(repository.collectionUndoGeneration, originalGeneration + 1);
      expect(repository.canUndoCollectionOperation, isFalse);

      releaseExport.complete();
      await exporting;
      expect(repository.canUndoCollectionOperation, isFalse);
    },
  );

  test('collection export ignores undo refreshes started before it', () async {
    var undoStatus = collection.UndoStatus(undo: 'Previous collection edit');
    var studyCollapsed = false;
    var gateNextUndoStatus = false;
    final undoStatusReadStarted = Completer<void>();
    final releaseUndoStatus = Completer<void>();
    final backend = _FakeCoreBackend((serviceId, methodId, request) async {
      if (serviceId == CoreCollectionServices.backendDecksServiceId &&
          methodId == CoreCollectionServices.backendDeckGetMethodId) {
        expect(decks.DeckId.fromBuffer(request).did, Int64(41));
        return decks.Deck(
          id: Int64(41),
          name: 'Core deck',
          common: decks.Deck_Common(studyCollapsed: studyCollapsed),
        ).writeToBuffer();
      }
      if (serviceId == CoreCollectionServices.backendDecksServiceId &&
          methodId == CoreCollectionServices.backendDeckTreeMethodId) {
        return decks.DeckTreeNode(
          children: [
            decks.DeckTreeNode(
              deckId: Int64(41),
              name: 'Core deck',
              collapsed: studyCollapsed,
            ),
          ],
        ).writeToBuffer();
      }
      if (serviceId == CoreCollectionServices.backendDecksServiceId &&
          methodId == CoreCollectionServices.backendDeckSetCollapsedMethodId) {
        final change = decks.SetDeckCollapsedRequest.fromBuffer(request);
        expect(change.deckId, Int64(41));
        expect(change.scope, decks.SetDeckCollapsedRequest_Scope.REVIEWER);
        expect(change.collapsed, !studyCollapsed);
        studyCollapsed = change.collapsed;
        return generic.Empty().writeToBuffer();
      }
      if (serviceId == CoreCollectionServices.backendCollectionServiceId &&
          methodId ==
              CoreCollectionServices.backendCollectionGetUndoStatusMethodId) {
        if (gateNextUndoStatus) {
          gateNextUndoStatus = false;
          undoStatusReadStarted.complete();
          await releaseUndoStatus.future;
        }
        return undoStatus.writeToBuffer();
      }
      throw StateError('Unexpected Core RPC $serviceId:$methodId');
    });
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => '/tmp/core-export-undo-refresh.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(const ProfileId('active'));
    addTearDown(runtime.close);
    final exportStarted = Completer<void>();
    final releaseExport = Completer<void>();
    final repository = CollectionDeckPickerRepository(
      runtime,
      exportDeckHandler: (_) async {
        exportStarted.complete();
        await releaseExport.future;
        undoStatus = collection.UndoStatus();
        return TextExportArtifact(
          fileName: 'collection.colpkg',
          bytes: Uint8List.fromList([1]),
        );
      },
    );
    const request = DeckPickerExportDeckRequest(
      format: DeckPickerExportFormat.collection,
      deckId: null,
      options: DeckPickerExportOptions(includeMedia: true),
    );

    await repository.toggleDeckExpand(41);
    expect(repository.canUndoCollectionOperation, isTrue);
    final originalGeneration = repository.collectionUndoGeneration;
    gateNextUndoStatus = true;
    final pendingToggle = repository.toggleDeckExpand(41);
    await undoStatusReadStarted.future;

    final exporting = repository.exportDeck(request);
    await exportStarted.future;
    expect(repository.collectionUndoGeneration, originalGeneration + 1);
    expect(repository.canUndoCollectionOperation, isFalse);

    releaseUndoStatus.complete();
    await pendingToggle;
    final generationWhileExporting = repository.collectionUndoGeneration;
    final canUndoWhileExporting = repository.canUndoCollectionOperation;

    releaseExport.complete();
    await exporting;
    expect(generationWhileExporting, originalGeneration + 1);
    expect(canUndoWhileExporting, isFalse);
    expect(repository.canUndoCollectionOperation, isFalse);
  });

  test(
    'Core Deck Picker collapse and undo actions use Core services',
    () async {
      final calls = <(int, int, Uint8List)>[];
      var undoStatus = collection.UndoStatus(undo: 'Create Deck');
      var studyCollapsed = false;
      final backend = _FakeCoreBackend((serviceId, methodId, request) async {
        calls.add((serviceId, methodId, request));
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId == CoreCollectionServices.backendDeckGetMethodId) {
          expect(decks.DeckId.fromBuffer(request).did, Int64(41));
          return decks.Deck(
            id: Int64(41),
            name: 'Core deck',
            common: decks.Deck_Common(studyCollapsed: studyCollapsed),
          ).writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId == CoreCollectionServices.backendDeckTreeMethodId) {
          return decks.DeckTreeNode(
            children: [
              decks.DeckTreeNode(
                deckId: Int64(41),
                name: 'Core deck',
                collapsed: studyCollapsed,
              ),
            ],
          ).writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId == CoreCollectionServices.backendDeckGetCurrentMethodId) {
          return decks.Deck(id: Int64(1), name: 'Default').writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendSearchServiceId &&
            methodId == 1) {
          return search.SearchResponse().writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendCollectionServiceId &&
            methodId ==
                CoreCollectionServices.backendCollectionGetUndoStatusMethodId) {
          return undoStatus.writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendDecksServiceId &&
            methodId ==
                CoreCollectionServices.backendDeckSetCollapsedMethodId) {
          final change = decks.SetDeckCollapsedRequest.fromBuffer(request);
          expect(change.deckId, Int64(41));
          expect(change.scope, decks.SetDeckCollapsedRequest_Scope.REVIEWER);
          expect(change.collapsed, !studyCollapsed);
          studyCollapsed = change.collapsed;
          undoStatus = collection.UndoStatus(undo: 'Change deck collapse');
          return generic.Empty().writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendSchedulerServiceId &&
            methodId ==
                CoreCollectionServices
                    .backendSchedulerEmptyFilteredDeckMethodId) {
          undoStatus = collection.UndoStatus(undo: 'Empty Filtered Deck');
          return collection.OpChanges(card: true).writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendSchedulerServiceId &&
            methodId ==
                CoreCollectionServices
                    .backendSchedulerRebuildFilteredDeckMethodId) {
          undoStatus = collection.UndoStatus(undo: 'Rebuild Filtered Deck');
          return collection.OpChangesWithCount(count: 2).writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendCollectionServiceId &&
            methodId == CoreCollectionServices.backendCollectionUndoMethodId) {
          studyCollapsed = false;
          undoStatus = collection.UndoStatus(redo: 'Change deck collapse');
          return collection.OpChangesAfterUndo(newStatus: undoStatus)
              .writeToBuffer();
        }
        if (serviceId == CoreCollectionServices.backendCollectionServiceId &&
            methodId == CoreCollectionServices.backendCollectionRedoMethodId) {
          studyCollapsed = true;
          undoStatus = collection.UndoStatus(undo: 'Change deck collapse');
          return collection.OpChangesAfterUndo(newStatus: undoStatus)
              .writeToBuffer();
        }
        throw StateError('Unexpected Core RPC $serviceId:$methodId');
      });
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => '/tmp/core-deck-picker.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(const ProfileId('active'));
      addTearDown(runtime.close);
      final repository = CollectionDeckPickerRepository(runtime);

      final decksBefore = await repository.loadDecks();
      expect(decksBefore.single.name, 'Core deck');
      expect(repository.canUndoCollectionOperation, isTrue);
      expect(repository.collectionUndoLabel, 'Create Deck');

      await repository.toggleDeckExpand(41);
      final collapseCall = calls.lastWhere(
        (call) =>
            call.$1 == CoreCollectionServices.backendDecksServiceId &&
            call.$2 == CoreCollectionServices.backendDeckSetCollapsedMethodId,
      );
      final collapseRequest = decks.SetDeckCollapsedRequest.fromBuffer(
        collapseCall.$3,
      );
      expect(collapseRequest.deckId, Int64(41));
      expect(collapseRequest.collapsed, isTrue);
      expect(
        collapseRequest.scope,
        decks.SetDeckCollapsedRequest_Scope.REVIEWER,
      );
      expect(repository.collectionUndoGeneration, 1);
      expect(repository.collectionUndoLabel, 'Change deck collapse');

      await repository.undoLastCollectionOperation();
      expect(repository.canUndoCollectionOperation, isFalse);
      expect(repository.canRedoCollectionOperation, isTrue);
      expect(repository.collectionRedoLabel, 'Change deck collapse');
      await repository.redoLastCollectionOperation();
      expect(repository.canUndoCollectionOperation, isTrue);
      expect(repository.canRedoCollectionOperation, isFalse);
      expect(repository.collectionUndoGeneration, 3);

      final wideDeckId = Int64.parseInt('9007199254740995');
      final filteredDeck = DeckPickerDeck(
        id: 52,
        exactId: wideDeckId,
        name: 'Filtered',
        filtered: true,
      );
      await repository.emptyFilteredDeck(filteredDeck);
      final emptyCall = calls.lastWhere(
        (call) =>
            call.$1 == CoreCollectionServices.backendSchedulerServiceId &&
            call.$2 ==
                CoreCollectionServices
                    .backendSchedulerEmptyFilteredDeckMethodId,
      );
      expect(decks.DeckId.fromBuffer(emptyCall.$3).did, wideDeckId);
      expect(repository.collectionUndoLabel, 'Empty Filtered Deck');

      await repository.rebuildFilteredDeck(filteredDeck);
      final rebuildCall = calls.lastWhere(
        (call) =>
            call.$1 == CoreCollectionServices.backendSchedulerServiceId &&
            call.$2 ==
                CoreCollectionServices
                    .backendSchedulerRebuildFilteredDeckMethodId,
      );
      expect(decks.DeckId.fromBuffer(rebuildCall.$3).did, wideDeckId);
      expect(repository.collectionUndoLabel, 'Rebuild Filtered Deck');
    },
  );
}

final class _FakeCoreBackend implements CoreBackendTransport {
  _FakeCoreBackend(this.handler);

  final Future<Uint8List> Function(int, int, Uint8List) handler;

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) => handler(serviceId, methodId, protobufRequest);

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
