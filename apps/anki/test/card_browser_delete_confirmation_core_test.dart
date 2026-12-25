/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/card_browser_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as types;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

Finder _enabledHistoryAction(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is SnackBarAction && widget.label == label,
  ),
  matching: find.byWidgetPredicate(
    (widget) => widget is TextButton && widget.onPressed != null,
  ),
);

final class _NativeDeleteFixtureAsync {
  _NativeDeleteFixtureAsync(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('Native deletion fixture: $stage');
    for (var frame = 0; frame < 480 && !ready(); frame++) {
      final tick = await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 25));
        return true;
      });
      if (tick != true) {
        throw tester.takeException() ?? StateError('Incomplete frame: $stage');
      }
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(ready(), isTrue, reason: stage);
  }

  Future<T> real<T extends Object>(
    String stage,
    Future<T> Function() work,
  ) async {
    debugPrint('Native deletion fixture: $stage (start)');
    Future<void>? receipt;
    T? result;
    (Object, StackTrace)? failure;
    var completed = false;
    try {
      final admitted = await tester.runAsync(() async {
        receipt = Future<T>.sync(work).then<void>(
          (value) {
            result = value;
            completed = true;
          },
          onError: (Object error, StackTrace stack) {
            failure = (error, stack);
            completed = true;
          },
        );
        return true;
      });
      if (admitted != true) {
        throw tester.takeException() ??
            StateError('Incomplete admission: $stage');
      }
      await until('$stage receipt', () => completed);
      final joined = await tester.runAsync(() async {
        await receipt!.timeout(const Duration(seconds: 12));
        return true;
      });
      if (joined != true) {
        throw tester.takeException() ?? StateError('Incomplete join: $stage');
      }
      if (failure case final error?) {
        Error.throwWithStackTrace(error.$1, error.$2);
      }
      debugPrint('Native deletion fixture: $stage (done)');
      return result!;
    } catch (_) {
      if (receipt != null && !completed) uncertain = true;
      rethrow;
    }
  }

  Future<void> action(String stage, Future<void> Function() work) async {
    await real(stage, () async {
      await work();
      return true;
    });
  }

  Future<void> settle(String stage) async {
    await tester.pump();
    await until(stage, () => !tester.binding.hasScheduledFrame);
  }

  Future<void> tap(String stage, Finder target) async {
    await until('$stage exists', () => target.evaluate().length == 1);
    await tester.ensureVisible(target);
    await until(
      '$stage visible',
      () => target.hitTestable().evaluate().length == 1,
    );
    debugPrint('Native deletion fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('Native deletion fixture: $stage (tap done)');
    await tester.pump();
  }
}

/// Fail only the result of a real, completed native RemoveNotes call.
final class _UncertainRemoveTransport implements CoreBackendTransport {
  _UncertainRemoveTransport(this.delegate, {this.loseRemoveResponse = true});
  final CoreBackendTransport delegate;
  final bool loseRemoveResponse;
  int removeCalls = 0;
  bool traceHistory = false;
  int undoDispatches = 0;
  int redoDispatches = 0;
  int historyResponses = 0;
  int historyErrors = 0;
  final historyEvents = <String>[];
  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List request, {
    bool allowConcurrent = false,
  }) async {
    final isCollection =
        serviceId == CoreCollectionServices.backendCollectionServiceId;
    final undo =
        isCollection &&
        methodId == CoreCollectionServices.backendCollectionUndoMethodId;
    final redo =
        isCollection &&
        methodId == CoreCollectionServices.backendCollectionRedoMethodId;
    final status =
        isCollection &&
        methodId ==
            CoreCollectionServices.backendCollectionGetUndoStatusMethodId;
    final trace = traceHistory && (undo || redo || status);
    final name = undo
        ? 'Undo'
        : redo
        ? 'Redo'
        : 'GetUndoStatus';
    if (trace) {
      if (undo) undoDispatches++;
      if (redo) redoDispatches++;
      historyEvents.add('$name dispatch');
    }
    late final Uint8List result;
    try {
      result = await delegate.runServiceMethod(
        serviceId,
        methodId,
        request,
        allowConcurrent: allowConcurrent,
      );
    } catch (error) {
      if (trace) {
        if (undo || redo) historyErrors++;
        historyEvents.add('$name error: $error');
      }
      rethrow;
    }
    if (trace) {
      if (undo || redo) historyResponses++;
      final value = status
          ? collection.UndoStatus.fromBuffer(result)
          : collection.OpChangesAfterUndo.fromBuffer(result).newStatus;
      historyEvents.add('$name response: $value');
    }
    if (serviceId == CoreCollectionServices.backendNotesServiceId &&
        methodId == CoreCollectionServices.backendNotesRemoveNotesMethodId) {
      removeCalls++;
      if (loseRemoveResponse) {
        throw StateError('Fixture lost a completed native response');
      }
    }
    return result;
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List request) =>
      delegate.runDbCommand(request);
  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => delegate.openCollection(
    collectionPath: collectionPath,
    mediaFolderPath: mediaFolderPath,
    mediaDbPath: mediaDbPath,
  );
  @override
  Future<void> closeCollection() => delegate.closeCollection();
  @override
  Future<void> close() => delegate.close();
}

final class _CoreFixture {
  _CoreFixture(Directory root, String name)
    : directory = Directory('${root.path}/$name'),
      profile = ProfileId('browser-delete-$name');
  final Directory directory;
  final ProfileId profile;
  String get collectionPath => '${directory.path}/collection.anki2';
  CollectionRuntime createRuntime({
    Future<CoreBackendTransport> Function()? createTransport,
  }) => CollectionRuntime(
    locationForProfile: (_) async => collectionPath,
    coreOwnsCollection: true,
    createCoreBackend: (_) =>
        createTransport?.call() ??
        NativeCoreBackendTransport.open(
          initRequest: BackendInit().writeToBuffer(),
        ),
    openCoreCollectionForProfile: (_, backend, location) async {
      final media = await Directory('${directory.path}/media')
          .create(recursive: true);
      await backend.openCollection(
        collectionPath: location,
        mediaFolderPath: media.path,
        mediaDbPath: '${directory.path}/media.db',
      );
    },
  );
  Map<String, List<List<Object?>>> snapshot() {
    final db = sqlite3.open(collectionPath, mode: OpenMode.readOnly);
    try {
      registerUnicaseCollation(db);
      return {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type'),
          ('config', 'key'),
        ])
          table: [
            for (final row in db.select(
              table == 'graves'
                  ? 'SELECT oid,type,usn FROM graves ORDER BY oid,type'
                  : 'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
    } finally {
      db.close();
    }
  }
}

Future<Int64> _seedNote(
  CollectionRuntime runtime,
  CoreCollectionServices services,
  Int64 type,
  String marker,
) async {
  final note = await services.newNote(type);
  for (final (i, _) in note.fields.indexed) {
    note.fields[i] = '$marker field $i';
  }
  final id = (await services.addNote(
    notes.AddNoteRequest(note: note, deckId: Int64.ONE),
  )).noteId;
  final card = (await services.cardsOfNote(id)).cids.first;
  final states = scheduler.SchedulingStates.fromBuffer(
    await runtime.runCoreServiceMethod(
      CoreCollectionServices.backendSchedulerServiceId,
      23, // GetSchedulingStates
      cards.CardId(cid: card).writeToBuffer(),
    ),
  );
  await services.answerCard(
    scheduler.CardAnswer(
      cardId: card,
      currentState: states.current,
      newState: states.good,
      rating: scheduler.CardAnswer_Rating.GOOD,
      answeredAtMillis: Int64(DateTime.now().millisecondsSinceEpoch),
      millisecondsTaken: 1200,
    ),
  );
  await runtime.flushPendingWrites();
  return id;
}

Widget _app(CollectionCardBrowserController controller) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: CardBrowserScreen(controller: controller),
);

void main() {
  testWidgets(
    'native Core Browser confirmation removes only selected note and genuine siblings',
    (tester) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      await tester.binding.setSurfaceSize(const Size(1100, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final f = _NativeDeleteFixtureAsync(tester);
      final root = Directory.systemTemp.createTempSync(
        'anki-native-browser-delete-',
      );
      final source = _CoreFixture(root, 'source');
      final control = _CoreFixture(root, 'control');
      late CollectionRuntime runtime;
      late _UncertainRemoveTransport sourceTransport;
      late CollectionRuntime other;
      late CoreCollectionServices services;
      late CoreCollectionServices controlServices;
      late SharedPreferencesAsync preferences;
      late CollectionCardBrowserController controller;
      var created = false;
      var sourceClosed = true;
      var controlClosed = true;
      late Int64 target;
      late Int64 retained;
      late List<Int64> siblings;
      late Int64 retainedCard;
      late Map<String, List<List<Object?>>> sourceBefore;
      late Map<String, List<List<Object?>>> controlBefore;
      Finder row(Int64 id) => find.byKey(ValueKey('browser-row-$id'));
      Future<void> openSource() async {
        sourceClosed = false;
        await runtime.openCore(source.profile);
        expect(runtime.openProfileId, source.profile);
      }

      Future<void> mount() async {
        controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await tester.pumpWidget(_app(controller));
        await f.until(
          'native Browser target rows',
          () => row(siblings.first).evaluate().length == 1,
        );
        await f.settle('native Browser loaded');
      }

      Future<void> unmount() async {
        await tester.pumpWidget(const SizedBox());
        await f.settle('unmount native Browser');
      }

      Future<void> select() async {
        await tester.ensureVisible(row(siblings.first));
        await tester.longPress(row(siblings.first).hitTestable());
        await tester.pump();
        await f.settle('native card selected');
      }

      Future<void> preview(int selected, int affected) async {
        await f.tap(
          'native bulk menu',
          find.byTooltip('Actions for selected cards'),
        );
        await f.settle('native menu open');
        await f.tap(
          'native delete menu',
          find.byKey(const ValueKey('browser-bulk-delete')),
        );
        await f.until(
          'native preview ready',
          () =>
              find
                  .byKey(const ValueKey('browser-delete-confirm'))
                  .evaluate()
                  .length ==
              1,
        );
        expect(find.text('Notes to delete: 1'), findsOneWidget);
        expect(find.text('Selected cards: $selected'), findsOneWidget);
        expect(find.text('All affected cards: $affected'), findsOneWidget);
      }

      Future<void> confirm() async {
        await f.tap(
          'native confirm',
          find.byKey(const ValueKey('browser-delete-confirm')),
        );
        await f.until(
          'native modal dismissed',
          () => find
              .byKey(const ValueKey('browser-delete-confirm'))
              .evaluate()
              .isEmpty,
        );
      }

      try {
        await f.action('construct native owners in real zone', () async {
          runtime = source.createRuntime(
            createTransport: () async {
              sourceTransport = _UncertainRemoveTransport(
                await NativeCoreBackendTransport.open(
                  initRequest: BackendInit().writeToBuffer(),
                ),
                loseRemoveResponse: false,
              );
              return sourceTransport;
            },
          );
          other = control.createRuntime();
          services = CoreCollectionServices(runtime.runCoreServiceMethod);
          controlServices = CoreCollectionServices(other.runCoreServiceMethod);
          preferences = SharedPreferencesAsync();
          created = true;
        });
        await f.action('seed and close independent control', () async {
          controlClosed = false;
          await other.openCore(control.profile);
          await _seedNote(
            other,
            controlServices,
            (await controlServices.defaultsForAdding()).notetypeId,
            'Control',
          );
          await other.close();
          controlClosed = true;
          controlBefore = control.snapshot();
          expect(controlBefore['revlog'], hasLength(1));
        });
        await f.action(
          'seed source custom Basic with reverse template',
          () async {
            await openSource();
            final basicId = (await services.getNotetypeIdByName('Basic')).ntid;
            final custom = (await services.getNotetype(basicId))
              ..id = Int64.ZERO
              ..name = 'Delete fixture two-template Basic';
            custom.templates.add(
              types.Notetype_Template(
                name: 'Reverse card',
                config: types.Notetype_Template_Config(
                  qFormat: '{{Back}}',
                  aFormat: '{{FrontSide}}<hr id=answer>{{Front}}',
                ),
              ),
            );
            final type = (await services.addNotetype(custom)).id;
            target = await _seedNote(runtime, services, type, 'Target');
            retained = await _seedNote(runtime, services, basicId, 'Retained');
            siblings = (await services.cardsOfNote(target)).cids.toList()
              ..sort();
            retainedCard = (await services.cardsOfNote(retained)).cids.single;
            expect(siblings, hasLength(2));
            await runtime.close();
            sourceClosed = true;
            sourceBefore = source.snapshot();
            expect(sourceBefore['notes'], hasLength(2));
            expect(sourceBefore['cards'], hasLength(3));
            expect(sourceBefore['revlog'], hasLength(2));
            expect(sourceBefore['graves'], isEmpty);
          },
        );

        await f.action('native source reopen', openSource);
        await mount();
        await select();
        await f.tap(
          'native sibling checkbox',
          find.descendant(
            of: row(siblings.last),
            matching: find.byType(Checkbox),
          ),
        );
        await f.settle('two selected native cards');
        final beforeStatus = await f.real(
          'native undo status before cancel',
          services.getUndoStatus,
        );
        final beforeConfig = await f.real(
          'native config before cancel',
          services.getAllConfig,
        );
        await preview(2, 2);
        await f.tap(
          'native cancel',
          find.byKey(const ValueKey('browser-delete-cancel')),
        );
        await f.settle('native cancel complete');
        await f.action('native cancel unchanged', () async {
          expect(await services.getUndoStatus(), beforeStatus);
          // The native map's JSON serialization order is not stable; compare
          // every decoded key and value, with the cold physical check below.
          expect(
            jsonDecode(utf8.decode((await services.getAllConfig()).json)),
            jsonDecode(utf8.decode(beforeConfig.json)),
          );
          expect(
            (await services.cardsOfNote(target)).cids.toSet(),
            siblings.toSet(),
          );
        });
        await unmount();
        await f.action('native cancel cold receipt', () async {
          await runtime.close();
          sourceClosed = true;
          expect(source.snapshot(), sourceBefore);
          expect(control.snapshot(), controlBefore);
        });

        await f.action('native reopen before stale preview', openSource);
        await mount();
        await select();
        final originalBackend = runtime.coreBackend;
        await f.action('rotate actual native same-profile lifecycle', () async {
          await runtime.switchProfile(source.profile, () async {});
          expect(runtime.coreBackend, same(originalBackend));
        });
        final rotatedStatus = await f.real(
          'native status after lifecycle rotation',
          services.getUndoStatus,
        );
        await f.tap(
          'stale native bulk menu',
          find.byTooltip('Actions for selected cards'),
        );
        await f.settle('stale native menu');
        await f.tap(
          'stale native delete before preview',
          find.byKey(const ValueKey('browser-bulk-delete')),
        );
        await f.until(
          'stale native snapshot rejected',
          () => find.byType(SnackBar).evaluate().isNotEmpty,
        );
        expect(
          find.byKey(const ValueKey('browser-delete-confirm')),
          findsNothing,
        );
        await f.action('native stale snapshot did not mutate', () async {
          expect(await services.getUndoStatus(), rotatedStatus);
          expect(
            (await services.cardsOfNote(target)).cids.toSet(),
            siblings.toSet(),
          );
        });
        await unmount();
        await mount();
        await select();
        await preview(1, 2);
        await f.action('native legal sibling removal during modal', () async {
          await services.removeCards(
            cards.RemoveCardsRequest(cardIds: [siblings.last]),
          );
        });
        final legalStatus = await f.real(
          'native status after legal sibling removal',
          services.getUndoStatus,
        );
        await confirm();
        await f.until(
          'native stale modal rejected',
          () => find
              .textContaining('Deletion could not be confirmed')
              .evaluate()
              .isNotEmpty,
        );
        await f.action('native exact stale rejection', () async {
          expect((await services.cardsOfNote(target)).cids, [siblings.first]);
          expect((await services.getNote(retained)).id, retained);
          expect(await services.getUndoStatus(), legalStatus);
          await services.undoCollection();
          expect(
            (await services.cardsOfNote(target)).cids.toSet(),
            siblings.toSet(),
          );
        });
        await unmount();
        await mount();
        await select();
        await preview(1, 2);
        sourceTransport.traceHistory = true;
        await confirm();
        await f.until(
          'native actual target deleted and Browser refreshed',
          () =>
              row(siblings.first).evaluate().isEmpty &&
              row(siblings.last).evaluate().isEmpty &&
              row(retainedCard).evaluate().length == 1 &&
              controller.canUndoCollectionOperation,
        );
        await f.action('native direct readback after delete', () async {
          expect((await services.searchNotes('nid:$target')).ids, isEmpty);
          expect(
            (await services.searchCards('cid:${siblings.join(',')}')).ids,
            isEmpty,
          );
          expect((await services.getNote(retained)).id, retained);
        });
        final preUndo = await f.real(
          'actual native pre-Undo status',
          services.getUndoStatus,
        );
        final preUndoGeneration = controller.collectionUndoGeneration;
        debugPrint(
          'Native history pre-tap: generation=$preUndoGeneration; '
          'controller undo=${controller.canUndoCollectionOperation}, redo=${controller.canRedoCollectionOperation}; status=$preUndo',
        );
        expect(controller.canUndoCollectionOperation, isTrue);
        expect(preUndo.undo, isNotEmpty);
        expect(sourceTransport.undoDispatches, 0);
        await f.tap(
          'native generic Undo',
          _enabledHistoryAction('Undo last collection operation'),
        );
        try {
          await f.until(
            'native Undo restores both rows',
            () =>
                row(siblings.first).evaluate().length == 1 &&
                row(siblings.last).evaluate().length == 1 &&
                controller.canRedoCollectionOperation,
          );
        } finally {
          debugPrint(
            'Native history after tap: generation=${controller.collectionUndoGeneration}; '
            'controller undo=${controller.canUndoCollectionOperation}, redo=${controller.canRedoCollectionOperation}; '
            'rows=${row(siblings.first).evaluate().length},${row(siblings.last).evaluate().length}; '
            'UI=${find.descendant(of: find.byType(SnackBar), matching: find.byType(Text)).evaluate().map((element) => (element.widget as Text).data).toList()}',
          );
          debugPrint(
            'Native history trace: ${sourceTransport.historyEvents.join(" | ")}',
          );
          if (sourceTransport.undoDispatches >
              sourceTransport.historyResponses +
                  sourceTransport.historyErrors) {
            f.uncertain = true;
          } else {
            await f.action('native read-only Undo outcome', () async {
              final status = await services.getUndoStatus();
              final noteIds = (await services.searchNotes('nid:$target')).ids;
              final cardIds = (await services.searchCards(
                'cid:${siblings.join(",")}',
              )).ids;
              debugPrint(
                'Native direct Undo outcome: status=$status; notes=$noteIds; cards=$cardIds',
              );
            });
          }
        }
        expect(sourceTransport.undoDispatches, 1);
        expect(sourceTransport.historyResponses, 1);
        expect(sourceTransport.historyErrors, 0);
        expect(
          controller.collectionUndoGeneration,
          greaterThan(preUndoGeneration),
        );
        await f.action('native readback after Undo', () async {
          expect(
            (await services.cardsOfNote(target)).cids.toSet(),
            siblings.toSet(),
          );
          expect((await services.getNote(target)).id, target);
        });
        final preRedo = await f.real(
          'actual native pre-Redo status',
          services.getUndoStatus,
        );
        expect(preRedo.redo, isNotEmpty);
        expect(controller.canRedoCollectionOperation, isTrue);
        expect(controller.collectionRedoLabel, preRedo.redo);
        await f.tap(
          'native generic Redo',
          _enabledHistoryAction('Redo last collection operation'),
        );
        await f.until(
          'native Redo removes siblings',
          () =>
              row(siblings.first).evaluate().isEmpty &&
              row(siblings.last).evaluate().isEmpty &&
              controller.canUndoCollectionOperation,
        );
        expect(sourceTransport.redoDispatches, 1);
        expect(sourceTransport.historyResponses, 2);
        expect(sourceTransport.historyErrors, 0);
        final postRedo = await f.real(
          'actual native post-Redo finalized status',
          services.getUndoStatus,
        );
        expect(postRedo.undo, isNotEmpty);
        expect(controller.collectionUndoLabel, postRedo.undo);
        debugPrint(
          'Native history final trace: ${sourceTransport.historyEvents.join(" | ")}',
        );
        await unmount();
        await f.action('native cold deletion physical receipt', () async {
          await runtime.close();
          sourceClosed = true;
          final after = source.snapshot();
          expect(
            after['notes'],
            sourceBefore['notes']!
                .where((row) => row.first == retained.toInt())
                .toList(),
          );
          expect(
            after['cards'],
            sourceBefore['cards']!
                .where((row) => row.first == retainedCard.toInt())
                .toList(),
          );
          // Pinned Core removes the card rows and creates graves, but keeps
          // their review history (including the now-orphaned revlog entries).
          expect(after['revlog'], sourceBefore['revlog']);
          // Schema 18 stores oid,type,usn; read the three named columns
          // rather than assuming the old schema 11 physical column order.
          expect(
            after['graves'],
            unorderedEquals([
              [target.toInt(), 1, -1],
              for (final card in siblings) [card.toInt(), 0, -1],
            ]),
          );
          expect(control.snapshot(), controlBefore);
        });
        await f.action('native cold reopen and search', () async {
          await openSource();
          final reopened = CollectionCardBrowserController(
            runtime,
            preferences: preferences,
          );
          final result = await reopened.load();
          expect(result.rows.map((row) => row.id.bigValue), [
            BigInt.parse(retainedCard.toString()),
          ]);
          await runtime.close();
          sourceClosed = true;
        });
      } finally {
        await unmount();
        if (created && !f.uncertain) {
          if (!sourceClosed) {
            await f.action('cleanup source', runtime.close);
            sourceClosed = true;
          }
          if (!controlClosed) {
            await f.action('cleanup control', other.close);
            controlClosed = true;
          }
        }
        if ((!created || (sourceClosed && controlClosed)) && !f.uncertain) {
          root.deleteSync(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
  test(
    'native lost deletion response invalidates old history and never replays',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final root = Directory.systemTemp.createTempSync(
        'anki-native-lost-delete-',
      );
      final fixture = _CoreFixture(root, 'source');
      late _UncertainRemoveTransport transport;
      final runtime = fixture.createRuntime(
        createTransport: () async {
          transport = _UncertainRemoveTransport(
            await NativeCoreBackendTransport.open(
              initRequest: BackendInit().writeToBuffer(),
            ),
          );
          return transport;
        },
      );
      try {
        await runtime.openCore(fixture.profile);
        final services = CoreCollectionServices(runtime.runCoreServiceMethod);
        final reversed = (await services.getNotetypeIdByName(
          'Basic (and reversed card)',
        )).ntid;
        final basic = (await services.getNotetypeIdByName('Basic')).ntid;
        final target = await _seedNote(
          runtime,
          services,
          reversed,
          'Uncertain target',
        );
        final retained = await _seedNote(
          runtime,
          services,
          basic,
          'Uncertain retained',
        );
        final siblings = (await services.cardsOfNote(target)).cids.toList();
        expect(siblings, hasLength(2));
        final controller = CollectionCardBrowserController(runtime);
        final shown = await controller.search('Uncertain target');
        final rows = [shown.rows.first.id];
        await controller.updateSelection(rows);
        final plan = await controller.prepareBrowserDelete(
          shown,
          rows,
          () => true,
        );
        final generation = controller.collectionUndoGeneration;
        await expectLater(plan.apply(), throwsStateError);
        expect(transport.removeCalls, 1);
        expect(controller.collectionUndoGeneration, greaterThan(generation));
        expect((await services.searchNotes('nid:$target')).ids, isEmpty);
        expect(
          (await services.searchCards('cid:${siblings.join(',')}')).ids,
          isEmpty,
        );
        expect((await services.getNote(retained)).id, retained);
        await expectLater(plan.apply(), throwsStateError);
        await expectLater(
          plan.history!(false, controller.collectionUndoGeneration, () => true),
          throwsStateError,
        );
        expect(transport.removeCalls, 1);
        await runtime.close();
        final after = fixture.snapshot();
        expect(after['notes'], hasLength(1));
        expect(after['revlog'], hasLength(2));
        expect(after['graves'], hasLength(3));
      } finally {
        SharedPreferencesAsyncPlatform.instance = previous;
        await runtime.close();
        root.deleteSync(recursive: true);
      }
    },
  );
}
