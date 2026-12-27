/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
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
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sembast/sembast_memory.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test(
    'native advisory epoch rejects held and queued old reads across COLPKG',
    () async {
      final root = await Directory.systemTemp.createTemp('core-advisory-');
      final donor = _Fixture(root, 'donor');
      final target = _Fixture(root, 'target');
      final control = _Fixture(root, 'control');
      final runtime = target.runtime();
      final donorRuntime = donor.runtime();
      final pending = <Object>{};
      Completer<void>? releaseOutstanding;
      var calls = 0;
      Future<T> stage<T>(String label, Future<T> Function() action) {
        final token = Object();
        pending.add(token);
        final work = Future<T>.sync(action)
            .whenComplete(() => pending.remove(token));
        return work.timeout(
          const Duration(seconds: 12),
          onTimeout: () {
            throw StateError('Native advisory stage incomplete: $label');
          },
        );
      }

      Future<T> replaceWithHeldCheck<T>(
        Future<T> Function() replacement,
        Int64 oldNoteId,
      ) async {
        final owner = runtime.coreBackend;
        final lifecycle = runtime.pendingCollectionLifecycle;
        final epoch = runtime.coreAdvisoryEpoch;
        expect(runtime.coreAdvisoryReady, isTrue);
        final old = await stage(
          'get actual existing note',
          () =>
              CoreCollectionServices(runtime.runCoreServiceMethod)
                  .getNote(oldNoteId),
        );
        bool current() =>
            runtime.coreAdvisoryReady &&
            identical(runtime.coreBackend, owner) &&
            identical(runtime.pendingCollectionLifecycle, lifecycle) &&
            identical(runtime.coreAdvisoryEpoch, epoch);
        final returned = Completer<void>();
        final release = Completer<void>();
        releaseOutstanding = release;
        Future<bool> probe({required bool hold}) => runtime.withCoreCollection((
          backend,
          _,
        ) async {
          if (!current()) return false;
          final services = CoreCollectionServices((service, method, request) {
            calls++;
            return backend.runServiceMethod(service, method, request);
          });
          final status = await services.checkNoteFields(
            notes.Note(
              id: Int64.ZERO,
              notetypeId: old.notetypeId,
              fields: old.fields,
            ),
          );
          expect(status.state, notes.NoteFieldsCheckResponse_State.DUPLICATE);
          if (hold) {
            returned.complete();
            await release.future;
          }
          return current();
        }, exclusive: true);

        // Attach handlers at admission, before waiting for a separate gate.
        (Object, StackTrace)? failure;
        Future<void> observe(Future<void> work) => work.then<void>(
          (_) {},
          onError: (Object error, StackTrace stack) {
            failure ??= (error, stack);
          },
        );
        void verify() {
          if (failure case final error?) {
            Error.throwWithStackTrace(error.$1, error.$2);
          }
        }

        final before = calls;
        final held = observe(
          stage(
            'held actual NoteFieldsCheck',
            () => probe(hold: true),
          ).then<void>((result) => expect(result, isFalse)),
        );
        Future<void>? queued;
        Future<void>? replacing;
        T? receipt;
        try {
          await stage(
            'native receipt reached',
            () => Future.any<void>([
              returned.future,
              held.then<void>((_) {
                verify();
                if (!returned.isCompleted) {
                  throw StateError('Native read did not reach receipt');
                }
              }),
            ]),
          );
          expect(calls, before + 1);
          queued = observe(
            stage(
              'queued old NoteFieldsCheck',
              () => probe(hold: false),
            ).then<void>((result) => expect(result, isFalse)),
          );
          replacing = observe(
            stage('actual replacement', replacement).then<void>((value) {
              receipt = value;
            }),
          );
          expect(current(), isFalse);
          expect(runtime.coreAdvisoryReady, isFalse);
        } finally {
          release.complete();
          await held;
          await queued;
          await replacing;
        }
        verify();
        expect(calls, before + 1, reason: 'old queued read made no native RPC');
        expect(runtime.coreBackend, same(owner));
        expect(runtime.pendingCollectionLifecycle, same(lifecycle));
        expect(runtime.coreAdvisoryReady, isTrue);
        expect(runtime.coreAdvisoryEpoch, isNot(same(epoch)));
        expect(current(), isFalse);
        return receipt as T;
      }

      try {
        await stage('seed donor', () => _seed(donor, graded: true));
        await stage('seed target', () => _seed(target, graded: true));
        await stage('seed control', () => _seed(control, graded: false));
        final original = await stage(
          'initial target',
          () => _read(target, target, mediaPresent: true),
        );
        final source = await stage(
          'initial donor',
          () => _read(donor, donor, mediaPresent: true),
        );
        final untouched = await stage(
          'initial control',
          () => _read(control, control, mediaPresent: true),
        );
        final targetRaw = _advisoryRawRows(target);
        final donorRaw = _advisoryRawRows(donor);
        final controlRaw = _advisoryRawRows(control);

        await stage('open donor', () => donorRuntime.openCore(donor.profile));
        final package = await stage(
          'actual donor export',
          () =>
              CoreCollectionFlows(donorRuntime)
                  .exportCollectionPackage(includeMedia: true, legacy: false),
        );
        await stage('close donor', donorRuntime.close);

        await stage(
          'open original target',
          () => runtime.openCore(target.profile),
        );
        final oldId = Int64(original['noteId']! as int);
        final ownPackage = await replaceWithHeldCheck(
          () =>
              CoreCollectionFlows(runtime)
                  .exportCollectionPackage(includeMedia: true, legacy: false),
          oldId,
        );
        expect(ownPackage, isNotEmpty);
        await stage('close after export', runtime.close);
        expect(
          await stage(
            'read original target',
            () => _read(target, target, mediaPresent: true),
          ),
          original,
        );
        final afterExport = _advisoryRawRows(target);
        // Export itself may change collection/config metadata. Do not mistake
        // that legitimate operation for a read-only advisory observation.
        for (final table in targetRaw.keys.where(
          (name) => name != 'col' && name != 'config',
        )) {
          expect(afterExport[table], targetRaw[table], reason: table);
        }

        await stage(
          'open target before import',
          () => runtime.openCore(target.profile),
        );
        final imported = await replaceWithHeldCheck(
          () => CoreCollectionFlows(runtime).importFile(
            ImportFile.fromBytes(name: 'replacement.colpkg', bytes: package),
          ),
          oldId,
        );
        expect(imported, 'Collection replaced');
        final services = CoreCollectionServices(runtime.runCoreServiceMethod);
        final sourceId = Int64(source['noteId']! as int);
        final importedNote = await stage(
          'read actual imported note',
          () => services.getNote(sourceId),
        );
        expect(importedNote.fields.first, 'Question donor');
        await stage('close imported target', runtime.close);
        expect(
          await stage(
            'read cold imported target',
            () => _read(target, donor, mediaPresent: true),
          ),
          source,
        );
        final importedRaw = _advisoryRawRows(target);
        // Establish the legitimate postreplacement baseline, and compare the
        // live and cold data before/after the next read-only actual advisory.
        await stage(
          'open postreplacement baseline',
          () => runtime.openCore(target.profile),
        );
        final live = await stage(
          'live all twelve tables',
          () => _advisoryLiveRows(runtime),
        );
        final fresh = await stage(
          'actual postreplacement NoteFieldsCheck',
          () => services.checkNoteFields(
            notes.Note(
              id: Int64.ZERO,
              notetypeId: importedNote.notetypeId,
              fields: importedNote.fields,
            ),
          ),
        );
        expect(fresh.state, notes.NoteFieldsCheckResponse_State.DUPLICATE);
        expect(
          await stage('live after advisory', () => _advisoryLiveRows(runtime)),
          live,
        );
        await stage('close postreplacement', runtime.close);
        expect(_advisoryRawRows(target), importedRaw);
        expect(
          await stage(
            'read original donor',
            () => _read(donor, donor, mediaPresent: true),
          ),
          source,
        );
        final afterDonorExport = _advisoryRawRows(donor);
        for (final table in donorRaw.keys.where(
          (name) => name != 'col' && name != 'config',
        )) {
          expect(afterDonorExport[table], donorRaw[table], reason: table);
        }
        expect(
          await stage(
            'read independent control',
            () => _read(control, control, mediaPresent: true),
          ),
          untouched,
        );
        expect(_advisoryRawRows(control), controlRaw);
      } finally {
        final outstanding = releaseOutstanding;
        if (outstanding != null && !outstanding.isCompleted) {
          outstanding.complete();
        }
        // A timeout is not a native receipt: never race uncertain work with
        // either backend close or deletion of its files.
        if (pending.isEmpty) {
          await stage('close native holder', runtime.close);
          await stage('close donor holder', donorRuntime.close);
          await root.delete(recursive: true);
        }
      }
    },
  );

  for (final legacy in [false, true]) {
    for (final withMedia in [false, true]) {
      final mode = legacy ? 'legacy' : 'current';
      testWidgets('COLPKG Deck Picker $mode withMedia=$withMedia', (tester) async {
        final root = Directory.systemTemp.createTempSync('colpkg-ui-');
        _checkpoint('fixture directory created');
        final source = _Fixture(root, 'source');
        final control = _Fixture(root, 'control');
        final destination = _Fixture(root, 'destination');
        final requests = <archive.ExportCollectionPackageRequest>[];
        final runtime = source.runtime(calls: requests);
        final failFirstSave = !legacy && withMedia;
        final delivery = _Delivery(
          File(path.join(root.path, 'output.colpkg')),
          failFirstSave: failFirstSave,
        );
        final previous = PendingTextExportStore.instance;
        Future<void> Function()? closePending;
        CollectionRuntime? restoreRuntime;
        var testFailed = false;
        var exportOutstanding = false;
        final unconfirmedNative = <String>{};
        Future<T> nativeStage<T extends Object>(
          String stage,
          Future<T> Function() action,
        ) async {
          unconfirmedNative.add(stage);
          final result = await _real(tester, stage, action);
          // An error or timeout proves neither completion nor disposal of the
          // underlying work. Record confirmation only on successful return.
          unconfirmedNative.remove(stage);
          return result;
        }

        try {
          // Sembast memory store belongs to the normal widget zone, matching
          // the existing Deck Picker pending-export tests. It performs no IO.
          final factory = newDatabaseFactoryMemory();
          PendingTextExportStore.instance = PendingTextExportStore(
            openDatabase: () async {
              final pending = await factory.openDatabase(root.path);
              closePending = pending.close;
              _checkpoint('pending memory store opened');
              return pending;
            },
          );
          await nativeStage('seed source', () async {
            await _seed(source, graded: true);
            return true;
          });
          await nativeStage('seed control', () async {
            await _seed(control, graded: false);
            return true;
          });
          final original = await nativeStage(
            'reopen seed source',
            () => _read(source, source, mediaPresent: true),
          );
          final untouched = await nativeStage(
            'reopen seed control',
            () => _read(control, control, mediaPresent: true),
          );
          await nativeStage('open active source', () async {
            await runtime.openCore(source.profile);
            return true;
          });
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
          await _wait(
            tester,
            'active deck visible',
            () => find.text(source.deckName).evaluate().isNotEmpty,
          );
          final strings = AppLocalizations.of(
            tester.element(find.byType(DeckPickerScreen)),
          )!;
          final options = find.byType(DeckPickerExportDialog);
          Future<void> showOptions() async {
            await tester.tap(find.byTooltip(strings.deckActions(source.deckName)));
            await _settle(tester);
            final entry = find.text(strings.exportDeck).hitTestable();
            if (entry.evaluate().isEmpty) {
              await tester.drag(find.byType(ListView).last, const Offset(0, -500));
              await _settle(tester);
            }
            await tester.tap(entry);
            await _settle(tester);
            expect(options, findsOneWidget);
            await tester.tap(find.byKey(const ValueKey('export-format')));
            await _settle(tester);
            await tester.tap(find.text(strings.exportCollection).last);
            await _settle(tester);
            expect(find.byKey(const ValueKey('export-deck')), findsNothing);
            Future<void> setOption(String key, bool value) async {
              final field = find.byKey(ValueKey(key));
              await tester.ensureVisible(field);
              if (tester.widget<CheckboxListTile>(field).value != value) {
                await tester.tap(field);
                await _settle(tester);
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
          await _settle(tester);
          expect(options, findsNothing);
          expect(find.byType(TextExportReadyDialog), findsNothing);
          expect(requests, isEmpty);
          expect(delivery.attempts, 0);
          expect(delivery.output.existsSync(), isFalse);
          _checkpoint('cancelled without request or artifact');

          await showOptions();
          final submit = find.descendant(
            of: options,
            matching: find.widgetWithText(FilledButton, strings.export),
          );
          // Keep widget gestures in the widget zone. Allow actual Core/file
          // IO to progress between frames rather than awaiting a gesture in
          // runAsync (that gesture can depend on the test microtask queue).
          exportOutstanding = true;
          _checkpoint('submit real export');
          await tester.tap(submit);
          final ready = find.byType(TextExportReadyDialog);
          await _wait(tester, 'export ready UI', () => ready.evaluate().isNotEmpty);
          expect(options, findsNothing);
          expect(requests, hasLength(1));
          expect(requests.single.legacy, legacy);
          expect(requests.single.includeMedia, withMedia);
          expect(runtime.isInitialized, isTrue);
          // Ready is produced only after generation and Core reopen finish.
          exportOutstanding = false;
          expect(delivery.output.existsSync(), isFalse);
          final save = find.descendant(
            of: ready,
            matching: find.widgetWithText(FilledButton, strings.exportSave),
          );
          _checkpoint('tap Save');
          await tester.tap(save);
          if (failFirstSave) {
            await _wait(tester, 'delivery error visible', () => find.byKey(
              const ValueKey('export-delivery-error'),
            ).evaluate().isNotEmpty);
            expect(ready, findsOneWidget);
            expect(delivery.output.existsSync(), isFalse);
            expect(requests, hasLength(1));
            await tester.tap(save);
          }
          await _wait(tester, 'Save dismissed ready dialog', () => ready.evaluate().isEmpty);
          expect(delivery.attempts, failFirstSave ? 2 : 1);
          expect(requests, hasLength(1));
          final bytes = delivery.output.readAsBytesSync();
          _expectArchive(bytes, legacy: legacy, withMedia: withMedia);
          expect(runtime.openProfileId, source.profile);

          await tester.pumpWidget(const SizedBox.shrink());
          await nativeStage('edit and close live source', () async {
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
            return true;
          });

          final target = await nativeStage('construct and open fresh target', () async {
            // CollectionRuntime initializes its lifecycle Future queue at
            // construction. Create it in the real zone that does the first
            // open rather than depending on a widget-zone Future to run.
            final runtime = destination.runtime(observeRestore: true);
            restoreRuntime = runtime;
            await runtime.openCore(destination.profile);
            expect(runtime.openProfileId, destination.profile);
            return runtime;
          });
          await nativeStage('verify fresh target media is empty', () async {
            final mediaDir = Directory(
              path.join(destination.directory.path, 'media'),
            );
            expect(await mediaDir.list().toList(), isEmpty);
            return true;
          });
          final progress = <int>[];
          final result = await nativeStage('restore actual package into fresh target', () {
            return CoreCollectionFlows(target).importFile(
              ImportFile.fromBytes(name: 'collection.colpkg', bytes: bytes),
              onProgress: (event) {
                progress.add(event.completed);
                _checkpoint('target import progress ${event.completed}');
              },
            );
          });
          expect(result, 'Collection replaced');
          expect(progress, [0, 1]);
          expect(target.isInitialized, isTrue);
          expect(target.openProfileId, destination.profile);
          await nativeStage('close imported target', () async {
            await target.close();
            return true;
          });
          restoreRuntime = null;
          final restored = await nativeStage(
            'reopen target and verify SQLite plus referenced media',
            () => _read(destination, source, mediaPresent: withMedia),
          );
          expect(restored, original);
          final reopenedSource = await nativeStage(
            'reopen and verify original source',
            () => _read(source, source, mediaPresent: true),
          );
          expect(reopenedSource, original);
          final reopenedControl = await nativeStage(
            'reopen and verify untouched control',
            () => _read(control, control, mediaPresent: true),
          );
          expect(reopenedControl, untouched);
          expect(tester.takeException(), isNull);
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

          var routeDisposed = false;
          await clean(() async {
            await tester.pumpWidget(const SizedBox.shrink());
            expect(
              find.byType(DeckPickerScreen, skipOffstage: false),
              findsNothing,
              reason: 'Deck Picker must be disposed before native cleanup',
            );
            routeDisposed = true;
          });
          PendingTextExportStore.instance = previous;
          await clean(() => _disposeMemory(tester, closePending));

          // Future.timeout only completes the wrapper, not the native work.
          // Never race a possible live Core connection or file operation with
          // cleanup, even if a failed test will not use this fixture again.
          if (routeDisposed && !exportOutstanding && unconfirmedNative.isEmpty) {
            final activeRestore = restoreRuntime;
            await clean(() async {
              await nativeStage('close source fixture', () async {
                await runtime.close();
                return true;
              });
            });
            if (activeRestore != null && unconfirmedNative.isEmpty) {
              await clean(() async {
                await nativeStage('close restore fixture', () async {
                  await activeRestore.close();
                  return true;
                });
              });
            }
            if (unconfirmedNative.isEmpty) {
              await clean(() async {
                await _real(tester, 'delete fixture tree', () async {
                  await root.delete(recursive: true);
                  return true;
                });
              });
            }
          }
          if (!routeDisposed || exportOutstanding || unconfirmedNative.isNotEmpty) {
            _checkpoint('retained temporary fixture: native completion not confirmed');
          }
          if (failures.isNotEmpty) {
            if (!testFailed) {
              Error.throwWithStackTrace(failures.first.error, failures.first.stack);
            }
            for (final failure in failures) {
              debugPrint('Additional COLPKG cleanup failure: ${failure.error.runtimeType}');
            }
          }
        }
        debugPrint('acceptance: COLPKG Deck Picker $mode withMedia=$withMedia');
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

  CollectionRuntime runtime({
    List<archive.ExportCollectionPackageRequest>? calls,
    bool observeRestore = false,
  }) => CollectionRuntime(
        locationForProfile: (_) async => path.join(directory.path, 'collection.anki2'),
        coreOwnsCollection: true,
        createCoreBackend: (_) async {
          if (observeRestore) _checkpoint('target Core transport bootstrap invoked');
          final native = await NativeCoreBackendTransport.open(
            initRequest: BackendInit().writeToBuffer(),
          );
          if (observeRestore) _checkpoint('target Core transport bootstrap returned');
          if (!observeRestore && calls == null) return native;
          return _Observer(native, calls, observeRestore: observeRestore);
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
    _checkpoint('${fixture.name} seed Core opened');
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
      _checkpoint('${fixture.name} seed real scheduler request');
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
    _checkpoint('${fixture.name} seed flushed');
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

Map<String, List<String>> _advisoryRawRows(_Fixture fixture) {
  final db = sqlite3.open(
    path.join(fixture.directory.path, 'collection.anki2'),
    mode: OpenMode.readOnly,
  );
  try {
    registerUnicaseCollation(db);
    return {
      for (final table in [
        'notes',
        'cards',
        'revlog',
        'graves',
        'notetypes',
        'fields',
        'templates',
        'decks',
        'deck_config',
        'tags',
        'config',
        'col',
      ])
        table:
            db
                .select('SELECT * FROM $table')
                .map((row) => jsonEncode(Map<String, Object?>.from(row)))
                .toList()
              ..sort(),
    };
  } finally {
    db.close();
  }
}

Future<Map<String, Object>> _advisoryLiveRows(CollectionRuntime runtime) =>
    runtime.withCoreCollection((backend, _) async {
      Future<List<Object?>> query(String sql) async {
        final response = await backend.runDbCommand(
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                'kind': 'query',
                'sql': sql,
                'args': <Object>[],
                'first_row_only': false,
              }),
            ),
          ),
        );
        return (jsonDecode(utf8.decode(response)) as List).cast<Object?>();
      }

      final rows = <String, Object>{};
      for (final table in [
        'notes',
        'cards',
        'revlog',
        'graves',
        'notetypes',
        'fields',
        'templates',
        'decks',
        'deck_config',
        'tags',
        'config',
        'col',
      ]) {
        final names = (await query('PRAGMA table_info($table)'))
            .map((row) => (row! as List)[1] as String);
        final cells = names
            .map((name) {
              final column = '"${name.replaceAll('"', '""')}"';
              return "typeof($column)||':'||hex($column)";
            })
            .join(',');
        rows[table] = (await query(
          'SELECT $cells FROM $table',
        )).map(jsonEncode).toList()..sort();
      }
      return rows;
    }, exclusive: true);

void _checkpoint(String stage) => debugPrint('COLPKG UI: $stage');

Future<T> _real<T extends Object>(
  WidgetTester tester, String stage, Future<T> Function() action,
) async {
  _checkpoint('$stage starting');
  // Apply the deadline inside runAsync so the binding releases its pending
  // real-zone slot when the stage times out, instead of abandoning its Future.
  final result = await tester.runAsync(
    () => Future<T>.sync(action).timeout(
      const Duration(seconds: 25),
      onTimeout: () => throw StateError('COLPKG real-time deadline: $stage'),
    ),
  );
  if (result == null) {
    throw tester.takeException() ?? StateError('COLPKG stage did not finish: $stage');
  }
  if (result is bool) {
    expect(result, isTrue, reason: 'COLPKG stage returned incomplete: $stage');
  }
  _checkpoint('$stage complete');
  return result;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pumpAndSettle(
    const Duration(milliseconds: 50),
    EnginePhase.sendSemanticsUpdate,
    const Duration(seconds: 8),
  );
}

Future<void> _wait(
  WidgetTester tester, String stage, bool Function() ready,
) async {
  _checkpoint('$stage waiting');
  for (var i = 0; i < 300 && !ready(); i++) {
    // Do not open any other runAsync slot until this real pause completed.
    final paused = await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
      return true;
    });
    if (paused != true) {
      throw tester.takeException() ?? StateError('COLPKG pump pause failed: $stage');
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(ready(), isTrue, reason: 'COLPKG UI did not settle: $stage');
  _checkpoint('$stage complete');
}

Future<void> _disposeMemory(
  WidgetTester tester, Future<void> Function()? close,
) async {
  if (close == null) return;
  var done = false;
  Object? error;
  StackTrace? stack;
  // Queue the pure-memory store close in the same widget zone that opened it.
  // Pump to a bounded completion rather than awaiting an unbounded zone future.
  unawaited(Future<void>.sync(close).then<void>((_) {
    done = true;
  }, onError: (Object caught, StackTrace caughtStack) {
    error = caught;
    stack = caughtStack;
    done = true;
  }));
  await _wait(tester, 'close pending memory store', () => done);
  if (error != null) Error.throwWithStackTrace(error!, stack!);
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

/// Passive observation only; every recorded call still executes in real Core.
final class _Observer
    implements CoreBackendTransport, CoreBackendTransportWithStartAck {
  _Observer(this.native, this.calls, {required this.observeRestore});

  final NativeCoreBackendTransport native;
  final List<archive.ExportCollectionPackageRequest>? calls;
  final bool observeRestore;

  void _record(int service, int method, Uint8List request) {
    if (service == CoreServiceMethod.backendImportExportService &&
        method == CoreServiceMethod.exportCollectionPackage) {
      calls?.add(archive.ExportCollectionPackageRequest.fromBuffer(request));
      _checkpoint('real export RPC forwarded');
    }
  }

  String? _restoreStep(int service, int method) {
    if (!observeRestore) return null;
    if (service == CoreServiceMethod.backendImportExportService &&
        method == CoreServiceMethod.importCollectionPackage) {
      return 'target ImportCollectionPackage RPC';
    }
    if (service == CoreServiceMethod.backendCollectionService) {
      return switch (method) {
        CoreServiceMethod.backendCollectionClose => 'target Close RPC',
        CoreServiceMethod.backendCollectionGetUndoStatus =>
          'target GetUndoStatus RPC',
        CoreServiceMethod.backendCollectionOpen => 'target Open RPC',
        _ => null,
      };
    }
    return null;
  }

  Future<T> _trace<T>(String? step, Future<T> Function() run) {
    if (step == null) return run();
    return _traceNative(step, run);
  }

  Future<T> _traceNative<T>(String step, Future<T> Function() run) async {
    _checkpoint('$step invoked');
    try {
      final result = await run();
      _checkpoint('$step returned');
      return result;
    } on Object catch (error) {
      // The post-import undo status error can be expected before Core reopen.
      // Do not log paths, request bytes, or response bytes.
      _checkpoint('$step raised ${error.runtimeType}');
      rethrow;
    }
  }

  @override
  Future<Uint8List> runServiceMethod(
    int service,
    int method,
    Uint8List request, {
    bool allowConcurrent = false,
  }) {
    _record(service, method, request);
    return _trace(
      _restoreStep(service, method),
      () => native.runServiceMethod(
        service, method, request, allowConcurrent: allowConcurrent,
      ),
    );
  }

  @override
  Future<Uint8List> runServiceMethodWithStartAck(
    int service,
    int method,
    Uint8List request, {
    required void Function() onStarted,
    bool allowConcurrent = false,
  }) {
    _record(service, method, request);
    final step = _restoreStep(service, method);
    return _trace(
      step,
      () => native.runServiceMethodWithStartAck(
        service,
        method,
        request,
        onStarted: step == null
            ? onStarted
            : () {
                _checkpoint('$step native start acknowledged');
                onStarted();
              },
        allowConcurrent: allowConcurrent,
      ),
    );
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List request) => native.runDbCommand(request);

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => _trace(
    observeRestore ? 'target lifecycle open collection' : null,
    () => native.openCollection(
      collectionPath: collectionPath,
      mediaFolderPath: mediaFolderPath,
      mediaDbPath: mediaDbPath,
    ),
  );

  @override
  Future<void> closeCollection() => _trace(
    observeRestore ? 'target lifecycle close collection' : null,
    native.closeCollection,
  );

  @override
  Future<void> close() => _trace(
    observeRestore ? 'target lifecycle dispose Core transport' : null,
    native.close,
  );
}
