/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/app_services.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/deck_picker_export_dialog.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/text_export_delivery.dart';
import 'package:anki_app/text_export_ready_dialog.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config;
import 'package:anki_backend_protocol/anki/import_export.pb.dart' as archive;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sembast/sembast_memory.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  for (final legacy in [false, true]) {
    for (final withMedia in [false, true]) {
      final mode = legacy ? 'legacy' : 'current';
      testWidgets('COLPKG Deck Picker $mode withMedia=$withMedia', (tester) async {
        final root = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('colpkg-ui-'),
        ))!;
        final source = _Fixture(root, 'source');
        final control = _Fixture(root, 'control');
        final destination = _Fixture(root, 'destination');
        final requests = <archive.ExportCollectionPackageRequest>[];
        final runtime = source.runtime(requests);
        final failFirstSave = !legacy && withMedia;
        final delivery = _Delivery(
          File(path.join(root.path, 'output.colpkg')),
          failFirstSave: failFirstSave,
        );
        final previous = PendingTextExportStore.instance;
        Future<void> Function()? closePending;
        var testFailed = false;
        try {
          final pending = (await tester.runAsync(
            () => databaseFactoryMemory.openDatabase(root.path),
          ))!;
          closePending = pending.close;
          PendingTextExportStore.instance = PendingTextExportStore(
            openDatabase: () async => pending,
          );
          final fixture = await tester.runAsync(() async {
            await _seed(source, graded: true);
            await _seed(control, graded: false);
            final original = await _read(source, source, mediaPresent: true);
            final untouched = await _read(control, control, mediaPresent: true);
            await runtime.openCore(source.profile);
            return (original: original, untouched: untouched);
          });
          expect(fixture, isNotNull);
          final original = fixture!.original;
          expect(original['preset'], ['source preset', 17]);
          final history = original['revlog']! as List<Map<String, Object?>>;
          expect(history.single['ease'], 3);
          final host = _UnusedHost();
          final app = AppServices(
            startup: host,
            profiles: host,
            collections: runtime,
            exportDelivery: delivery,
          );
          await tester.pumpWidget(MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DeckPickerScreen(
              repository: app.deckPicker,
              profileId: source.profile.value,
              exportDelivery: app.exportDelivery,
            ),
          ));
          await _wait(tester, () => find.text(source.deckName).evaluate().isNotEmpty);
          final strings = AppLocalizations.of(
            tester.element(find.byType(DeckPickerScreen)),
          )!;
          final options = find.byType(DeckPickerExportDialog);
          Future<void> showOptions() async {
            await tester.tap(find.byTooltip(strings.deckActions(source.deckName)));
            await tester.pumpAndSettle();
            final entry = find.text(strings.exportDeck).hitTestable();
            if (entry.evaluate().isEmpty) {
              await tester.drag(find.byType(ListView).last, const Offset(0, -500));
              await tester.pumpAndSettle();
            }
            await tester.tap(entry);
            await tester.pumpAndSettle();
            expect(options, findsOneWidget);
            await tester.tap(find.byKey(const ValueKey('export-format')));
            await tester.pumpAndSettle();
            await tester.tap(find.text(strings.exportCollection).last);
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey('export-deck')), findsNothing);
            Future<void> setOption(String key, bool value) async {
              final field = find.byKey(ValueKey(key));
              await tester.ensureVisible(field);
              if (tester.widget<CheckboxListTile>(field).value != value) {
                await tester.tap(field);
                await tester.pumpAndSettle();
              }
              expect(tester.widget<CheckboxListTile>(field).value, value);
            }

            await setOption('include-media', withMedia);
            await setOption('include-legacy', legacy);
          }

          await showOptions();
          await tester.tap(find.descendant(
            of: options,
            matching: find.widgetWithText(TextButton, strings.deckPickerCancel),
          ));
          await tester.pumpAndSettle();
          expect(options, findsNothing);
          expect(find.byType(TextExportReadyDialog), findsNothing);
          expect(requests, isEmpty);
          expect(delivery.attempts, 0);
          expect(delivery.output.existsSync(), isFalse);

          await showOptions();
          final submit = find.descendant(
            of: options,
            matching: find.widgetWithText(FilledButton, strings.export),
          );
          await tester.runAsync(() => tester.tap(submit));
          final ready = find.byType(TextExportReadyDialog);
          await _wait(tester, () => ready.evaluate().isNotEmpty);
          expect(options, findsNothing);
          expect(requests, hasLength(1));
          expect(requests.single.legacy, legacy);
          expect(requests.single.includeMedia, withMedia);
          expect(delivery.output.existsSync(), isFalse);
          final save = find.descendant(
            of: ready,
            matching: find.widgetWithText(FilledButton, strings.exportSave),
          );
          await tester.runAsync(() => tester.tap(save));
          if (failFirstSave) {
            await _wait(tester, () => find.byKey(
              const ValueKey('export-delivery-error'),
            ).evaluate().isNotEmpty);
            expect(ready, findsOneWidget);
            expect(delivery.output.existsSync(), isFalse);
            expect(requests, hasLength(1));
            await tester.runAsync(() => tester.tap(save));
          }
          await _wait(tester, () => ready.evaluate().isEmpty);
          expect(delivery.attempts, failFirstSave ? 2 : 1);
          expect(requests, hasLength(1));
          final bytes = delivery.output.readAsBytesSync();
          _expectArchive(bytes, legacy: legacy, withMedia: withMedia);
          expect(runtime.openProfileId, source.profile);

          await tester.pumpWidget(const SizedBox.shrink());
          final verified = await tester.runAsync(() async {
            // Prove this same runtime can actually edit after Core reopens.
            final services = CoreCollectionServices(runtime.runCoreServiceMethod);
            final noteId = Int64(original['noteId']! as int);
            final note = await services.getNote(noteId);
            final question = note.fields.first;
            note.fields[0] = '$question writable';
            await services.updateNote(note);
            expect((await services.getNote(noteId)).fields.first, '$question writable');
            note.fields[0] = question;
            await services.updateNote(note);
            await runtime.flushPendingWrites();
            await runtime.close();

            final target = destination.runtime();
            try {
              await target.openCore(destination.profile);
              final mediaDir = Directory(path.join(destination.directory.path, 'media'));
              expect(await mediaDir.list().toList(), isEmpty);
              await CoreCollectionFlows(target).importFile(
                ImportFile.fromBytes(name: 'collection.colpkg', bytes: bytes),
              );
              expect(target.isInitialized, isTrue);
            } finally {
              await target.close();
            }
            expect(await _read(destination, source, mediaPresent: withMedia), original);
            expect(await _read(source, source, mediaPresent: true), original);
            expect(
              await _read(control, control, mediaPresent: true),
              fixture.untouched,
            );
            return true;
          });
          expect(verified, isTrue);
          expect(tester.takeException(), isNull);
          debugPrint('acceptance: COLPKG Deck Picker $mode withMedia=$withMedia');
        } on Object {
          testFailed = true;
          rethrow;
        } finally {
          final failures = <({Object error, StackTrace stack})>[];
          Future<void> clean(Future<void> Function() action) async {
            try {
              await action();
            } on Object catch (error, stack) {
              failures.add((error: error, stack: stack));
            }
          }

          await clean(() => tester.pumpWidget(const SizedBox.shrink()));
          PendingTextExportStore.instance = previous;
          for (final action in <Future<void> Function()>[
            runtime.close,
            if (closePending != null) closePending,
            () async { await root.delete(recursive: true); },
          ]) {
            await clean(() async {
              final done = await tester.runAsync(() async {
                await action();
                return true;
              });
              if (done != true) {
                throw tester.takeException() ?? StateError('Cleanup did not complete');
              }
            });
          }
          if (failures.isNotEmpty) {
            if (!testFailed) {
              Error.throwWithStackTrace(failures.first.error, failures.first.stack);
            }
            for (final failure in failures) {
              debugPrint('Additional COLPKG cleanup failure: ${failure.error}');
            }
          }
        }
      });
    }
  }
}

final class _UnusedHost implements StartupService, ProfileRepository {
  // No startup/profile commands take part in the real export route.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Delivery implements TextExportDelivery {
  _Delivery(this.output, {required this.failFirstSave});

  final File output;
  final bool failFirstSave;
  int attempts = 0;

  @override
  Future<bool> save(TextExportArtifact artifact) async {
    attempts++;
    expect(artifact.fileName, 'collection.colpkg');
    expect(artifact.mimeType, 'application/octet-stream');
    expect(artifact.text, isNull);
    if (failFirstSave && attempts == 1) {
      throw StateError('Test delivery failed before writing');
    }
    output.writeAsBytesSync(artifact.bytes, flush: true);
    return true;
  }

  @override
  Future<bool> share(TextExportArtifact artifact) => throw UnsupportedError('Save test');
}

final class _Fixture {
  _Fixture(Directory root, this.name)
    : directory = Directory(path.join(root.path, name)),
      profile = ProfileId('colpkg-$name');

  final String name;
  final ProfileId profile;
  final Directory directory;
  String get deckName => '$name export deck';
  String get mediaName => '$name-fixture.svg';
  List<int> get mediaBytes => utf8.encode(
    '<svg xmlns="http://www.w3.org/2000/svg"><text>$name</text></svg>',
  );

  CollectionRuntime runtime([List<archive.ExportCollectionPackageRequest>? calls]) =>
      CollectionRuntime(
        locationForProfile: (_) async => path.join(directory.path, 'collection.anki2'),
        coreOwnsCollection: true,
        createCoreBackend: (_) async {
          final native = await NativeCoreBackendTransport.open(
            initRequest: BackendInit().writeToBuffer(),
          );
          return calls == null ? native : _Observer(native, calls);
        },
        openCoreCollectionForProfile: (_, backend, location) async {
          final media = await Directory(path.join(directory.path, 'media'))
              .create(recursive: true);
          await backend.openCollection(
            collectionPath: location,
            mediaFolderPath: media.path,
            mediaDbPath: path.join(directory.path, 'media.db'),
          );
        },
      );
}

Future<void> _seed(_Fixture fixture, {required bool graded}) async {
  final runtime = fixture.runtime();
  final services = CoreCollectionServices(runtime.runCoreServiceMethod);
  try {
    await runtime.openCore(fixture.profile);
    final repository = CollectionDeckPickerRepository(runtime);
    await repository.createDeck(fixture.deckName);
    final deck = (await repository.loadDecks()).singleWhere(
      (deck) => deck.name == fixture.deckName,
    );
    final deckId = deck.exactId ?? Int64(deck.id);
    final defaults = await services.defaultsForAdding();
    final note = await services.newNote(defaults.notetypeId);
    final mediaFile = await services.addMediaFile(media.AddMediaFileRequest(
      desiredName: fixture.mediaName,
      data: fixture.mediaBytes,
    ));
    expect(mediaFile.val, fixture.mediaName);
    note.fields[0] = 'Question ${fixture.name}';
    note.fields[1] = 'Answer <img src="${fixture.mediaName}">';
    final noteId = (await services.addNote(
      notes.AddNoteRequest(note: note, deckId: deckId),
    )).noteId;
    final cardId = (await services.cardsOfNote(noteId)).cids.single;
    if (graded) {
      final states = scheduler.SchedulingStates.fromBuffer(
        await runtime.coreBackend!.runServiceMethod(
          CoreCollectionServices.backendSchedulerServiceId,
          23, // BackendSchedulerService.GetSchedulingStates.
          cards.CardId(cid: cardId).writeToBuffer(),
        ),
      );
      await services.answerCard(scheduler.CardAnswer(
        cardId: cardId,
        currentState: states.current,
        newState: states.good,
        rating: scheduler.CardAnswer_Rating.GOOD,
        answeredAtMillis: Int64(DateTime.now().millisecondsSinceEpoch),
        millisecondsTaken: 1200,
      ));
    }

    final stored = await services.getDeck(deckId);
    final original = await services.getDeckConfig(stored.normal.configId);
    final state = await services.getDeckConfigsForUpdate(deckId);
    await services.updateDeckConfigs(config.UpdateDeckConfigsRequest(
      targetDeckId: deckId,
      configs: [
        config.DeckConfig(
          name: '${fixture.name} preset',
          config: config.DeckConfig_Config.fromBuffer(original.config.writeToBuffer())
            ..newPerDay = graded ? 17 : 29,
        ),
      ],
      mode: config.UpdateDeckConfigsMode.UPDATE_DECK_CONFIGS_MODE_NORMAL,
      cardStateCustomizer: state.cardStateCustomizer,
      fsrs: state.fsrs,
      fsrsHealthCheck: state.fsrsHealthCheck,
      applyAllParentLimits: state.applyAllParentLimits,
      newCardsIgnoreReviewLimit: state.newCardsIgnoreReviewLimit,
      limits: state.currentDeck.limits,
    ));
    await runtime.flushPendingWrites();
  } finally {
    await runtime.close();
  }
}

Future<Map<String, Object?>> _read(
  _Fixture location, _Fixture expected, {required bool mediaPresent}
) async {
  final runtime = location.runtime();
  final services = CoreCollectionServices(runtime.runCoreServiceMethod);
  late final List<Object> preset;
  late final Int64 deckId;
  try {
    await runtime.openCore(location.profile);
    final repository = CollectionDeckPickerRepository(runtime);
    final deck = (await repository.loadDecks()).singleWhere(
      (deck) => deck.name == expected.deckName,
    );
    deckId = deck.exactId ?? Int64(deck.id);
    final stored = await services.getDeck(deckId);
    final settings = await services.getDeckConfig(stored.normal.configId);
    preset = [settings.name, settings.config.newPerDay];
  } finally {
    await runtime.close();
  }
  final file = File(path.join(location.directory.path, 'media', expected.mediaName));
  expect(await file.exists(), mediaPresent);
  if (mediaPresent) expect(await file.readAsBytes(), expected.mediaBytes);

  final db = sqlite3.open(
    path.join(location.directory.path, 'collection.anki2'),
    mode: OpenMode.readOnly,
  );
  try {
    final note = Map<String, Object?>.from(
      db.select('SELECT id, mid, tags, flds, sfld FROM notes').single,
    );
    final card = Map<String, Object?>.from(db.select(
      'SELECT id, nid, did, ord, type, queue, due, ivl, factor, '
      'reps, lapses, left, odue, odid FROM cards',
    ).single);
    final history = db.select(
      'SELECT id, cid, ease, ivl, lastIvl, factor, time, type FROM revlog ORDER BY id',
    ).map((row) => Map<String, Object?>.from(row)).toList();
    expect(note['flds'], 'Question ${expected.name}\u001fAnswer <img src="${expected.mediaName}">');
    expect(card['nid'], note['id']);
    expect(card['did'], deckId.toInt());
    for (final review in history) {
      expect(review['cid'], card['id']);
    }
    return {
      'preset': preset,
      'noteId': note['id'],
      'note': note,
      'card': card,
      'revlog': history,
    };
  } finally {
    db.close();
  }
}

Future<void> _wait(WidgetTester tester, bool Function() ready) async {
  for (var i = 0; i < 160 && !ready(); i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(ready(), isTrue, reason: 'COLPKG UI did not settle');
}

/// Core writes a stored protobuf meta member, a real schema-specific payload
/// and a dummy collection.anki2 in both formats. Read the central directory
/// for these tiny fixture archives instead of trusting a filename extension.
void _expectArchive(Uint8List bytes, {
  required bool legacy,
  required bool withMedia,
}) {
  final data = ByteData.sublistView(bytes);
  int u16(int offset) => data.getUint16(offset, Endian.little);
  int u32(int offset) => data.getUint32(offset, Endian.little);
  final end = bytes.length - 22;
  expect(u32(end), 0x06054b50);
  expect(u16(end + 20), 0);
  final count = u16(end + 10);
  var cursor = u32(end + 16);
  final names = <String>{};
  final metadata = <archive.PackageMetadata_Version>[];
  for (var i = 0; i < count; i++) {
    expect(u32(cursor), 0x02014b50);
    final length = u16(cursor + 28);
    final name = utf8.decode(bytes.sublist(cursor + 46, cursor + 46 + length));
    expect(names.add(name), isTrue);
    if (name == 'meta') {
      expect(u16(cursor + 10), 0);
      final local = u32(cursor + 42);
      expect(u32(local), 0x04034b50);
      final start = local + 30 + u16(local + 26) + u16(local + 28);
      final size = u32(cursor + 24);
      metadata.add(archive.PackageMetadata.fromBuffer(
        bytes.sublist(start, start + size),
      ).version);
    }
    cursor += 46 + length + u16(cursor + 30) + u16(cursor + 32);
  }
  expect(cursor, end);
  expect(metadata, [
    legacy
        ? archive.PackageMetadata_Version.VERSION_LEGACY_2
        : archive.PackageMetadata_Version.VERSION_LATEST,
  ]);
  expect(names, {
    'meta', 'media', 'collection.anki2',
    legacy ? 'collection.anki21' : 'collection.anki21b',
    if (withMedia) '0',
  });
}

/// Passive observation for cancellation and RPC flags; no mocked Core result.
final class _Observer implements CoreBackendTransport, CoreBackendTransportWithStartAck {
  _Observer(this.native, this.calls);
  final NativeCoreBackendTransport native;
  final List<archive.ExportCollectionPackageRequest> calls;

  void _record(int service, int method, Uint8List request) {
    if (service == CoreServiceMethod.backendImportExportService &&
        method == CoreServiceMethod.exportCollectionPackage) {
      calls.add(archive.ExportCollectionPackageRequest.fromBuffer(request));
    }
  }

  @override
  Future<Uint8List> runServiceMethod(int service, int method, Uint8List request, {
    bool allowConcurrent = false,
  }) {
    _record(service, method, request);
    return native.runServiceMethod(
      service, method, request, allowConcurrent: allowConcurrent,
    );
  }

  @override
  Future<Uint8List> runServiceMethodWithStartAck(int service, int method, Uint8List request, {
    required void Function() onStarted, bool allowConcurrent = false,
  }) {
    _record(service, method, request);
    return native.runServiceMethodWithStartAck(
      service, method, request, onStarted: onStarted, allowConcurrent: allowConcurrent,
    );
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List request) => native.runDbCommand(request);

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => native.openCollection(
    collectionPath: collectionPath, mediaFolderPath: mediaFolderPath, mediaDbPath: mediaDbPath,
  );

  @override
  Future<void> closeCollection() => native.closeCollection();

  @override
  Future<void> close() => native.close();
}
