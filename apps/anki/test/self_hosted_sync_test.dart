/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';
import 'dart:math';

import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/sync_transport_io.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'disposable self-hosted server transfers a note and image between Core profiles',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final previous = HttpOverrides.current;
      HttpOverrides.global = null;
      addTearDown(() => HttpOverrides.global = previous);
      final root = await Directory.systemTemp.createTemp(
        'anki-core-data-roundtrip-',
      );
      CollectionRuntime createRuntime(String profile) => CollectionRuntime(
        locationForProfile: (_) async =>
            '${root.path}/$profile/collection.anki2',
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
      final socket = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      final port = socket.port;
      await socket.close();
      final random = Random.secure();
      final password = List.generate(
        24,
        (_) => random.nextInt(256).toRadixString(16),
      ).join();
      final url = 'http://127.0.0.1:$port/';
      final server = await Process.start(
        'python3',
        ['-m', 'anki.syncserver'],
        environment: {
          'SYNC_USER1': 'local:$password',
          'SYNC_BASE': '${root.path}/server',
          'SYNC_PORT': '$port',
          'SYNC_HOST': '127.0.0.1',
        },
      );
      server.stdout.drain<void>().ignore();
      server.stderr.drain<void>().ignore();
      final source = createRuntime('source');
      final imported = createRuntime('imported');
      try {
        await source.openCore(const ProfileId('source'));
        final sourceServices = CoreCollectionServices(
          (serviceId, methodId, request) => source.coreBackend!
              .runServiceMethod(serviceId, methodId, request),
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
        for (var i = 0; i < 100; i++) {
          try {
            final ready = await Socket.connect('127.0.0.1', port);
            ready.destroy();
            break;
          } on SocketException {
            if (i == 99) rethrow;
            await Future<void>.delayed(const Duration(milliseconds: 100));
          }
        }
        final repository = CollectionDeckPickerRepository(source);
        expect(repository.canSync, isTrue);
        final auth = await repository.loginAt(
          username: 'local',
          password: password,
          endpoint: url,
        );
        await repository.backupBeforeTransfer(auth);
        await repository.status(auth);
        await repository.fullUploadOrDownload(auth, upload: true);
        await flows.syncMedia(auth);
        while ((await flows.mediaSyncStatus()).active) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        await imported.openCore(const ProfileId('imported'));
        final other = CoreCollectionFlows(imported);
        await other.fullUploadOrDownload(auth, upload: false);
        await other.syncMedia(auth);
        while ((await other.mediaSyncStatus()).active) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        final svc = CoreCollectionServices(
          (s, m, r) => imported.coreBackend!.runServiceMethod(s, m, r),
        );
        expect(
          (await svc.getNote(added.noteId)).fields.first,
          'Roundtrip front',
        );
        expect(
          await File('${root.path}/imported/media/roundtrip.png').readAsBytes(),
          await File(mediaPath).readAsBytes(),
        );
      } finally {
        await closeSyncTransport(url);
        server.kill();
        await server.exitCode;
        await source.close();
        await imported.close();
        await root.delete(recursive: true);
      }
    },
    skip: Platform.environment['ANKI_LOCAL_SYNC_TEST'] != '1',
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
