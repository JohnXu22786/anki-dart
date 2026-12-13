/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_backend_protocol/anki/backend.pb.dart' show BackendInit;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_dart/anki_dart.dart' show BrowserSavedSearch;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('iOS simulator opens and uses a Core-owned collection', (
    _,
  ) async {
    final root = await Directory.systemTemp.createTemp('anki-ios-core-smoke-');
    final collectionPath = path.join(root.path, 'collection.anki2');
    final mediaPath = path.join(root.path, 'media');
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
          mediaDbPath: path.join(root.path, 'media.db'),
        );
      },
    );

    try {
      await runtime.openCore(ProfileId.defaultId);
      final backend = runtime.coreBackend!;
      final services = CoreCollectionServices(
        (serviceId, methodId, request) =>
            backend.runServiceMethod(serviceId, methodId, request),
      );
      final browser = CollectionCardBrowserController(runtime);
      expect(await browser.loadSavedSearches(), isEmpty);
      expect(
        (await browser.addSavedSearch(
          const BrowserSavedSearch(name: 'Core smoke', query: 'added:1'),
        )).$1,
        isTrue,
      );
      await browser.addSavedSearch(
        const BrowserSavedSearch(name: 'Keep me', query: 'tag:kept'),
      );
      expect(await browser.loadSavedSearches(), [
        const BrowserSavedSearch(name: 'Core smoke', query: 'added:1'),
        const BrowserSavedSearch(name: 'Keep me', query: 'tag:kept'),
      ]);
      await browser.deleteSavedSearch('Core smoke');
      expect(await browser.loadSavedSearches(), [
        const BrowserSavedSearch(name: 'Keep me', query: 'tag:kept'),
      ]);
      final defaults = await services.defaultsForAdding();
      final note = await services.newNote(defaults.notetypeId);
      note.fields[0] = 'iOS simulator Core runtime smoke';
      final added = await services.addNote(
        notes.AddNoteRequest(note: note, deckId: defaults.deckId),
      );

      expect(added.noteId, isNot(Int64.ZERO));
      expect(
        (await services.getNote(added.noteId)).fields.first,
        'iOS simulator Core runtime smoke',
      );
      final removed = await services.removeNotes(
        notes.RemoveNotesRequest(noteIds: [added.noteId]),
      );
      expect(removed.count, 1);
    } finally {
      try {
        await runtime.close();
      } finally {
        await root.delete(recursive: true);
      }
    }
  });
}
