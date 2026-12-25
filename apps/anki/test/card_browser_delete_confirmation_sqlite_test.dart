/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:async';
import 'dart:io' as io;

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/card_browser_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart';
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

final class _DeleteFixtureAsync {
  _DeleteFixtureAsync(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('Deletion fixture: $stage');
    for (var frame = 0; frame < 120 && !ready(); frame++) {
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
    debugPrint('Deletion fixture: $stage (start)');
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
      debugPrint('Deletion fixture: $stage (done)');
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
    debugPrint('Deletion fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('Deletion fixture: $stage (tap done)');
    await tester.pump();
  }
}

Map<String, Object> _snapshot(Database db) => {
  for (final (table, order) in [
    ('notes', 'id'),
    ('cards', 'id'),
    ('revlog', 'id'),
    ('graves', 'oid,type'),
    ('decks', 'id'),
    ('deck_config', 'id'),
    ('config', 'key'),
  ])
    table: [
      for (final row in db.select('SELECT * FROM $table ORDER BY $order'))
        Map<String, Object?>.of(row),
    ],
};
Map<String, Object> _cold(String path) {
  final connection = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(connection);
    return _snapshot(connection);
  } finally {
    connection.close();
  }
}

// Hold the UI's existing retain-refresh path without performing an unrelated
// Suspend mutation. All searches, owner stamps, selection and delete previews
// still go through the actual SQLite Browser controller.
final class _RetainRefreshProbeController
    implements
        CardBrowserController,
        CardBrowserSearchRequestController,
        CardBrowserDeletePreviewController {
  _RetainRefreshProbeController(this.delegate);
  final CollectionCardBrowserController delegate;
  final entered = Completer<void>();
  final release = Completer<void>();
  var selection = <BrowserRowId>[];
  CardBrowserSnapshot? freshSearch;
  @override
  Future<CardBrowserSnapshot> load() => delegate.load();
  @override
  Future<CardBrowserSnapshot> search(String query) => delegate.search(query);
  @override
  Future<CardBrowserSnapshot> searchRequest(
    BrowserSearchRequest request,
  ) async {
    final result = await delegate.searchRequest(request);
    freshSearch = result;
    return result;
  }

  @override
  Future<void> updateSelection(List<BrowserRowId> selectedRows) async {
    selection = List.of(selectedRows);
    await delegate.updateSelection(selectedRows);
  }

  @override
  Future<void> performBulkAction(
    CardBrowserBulkAction action,
    List<BrowserRowId> rows,
  ) async {
    expect(action, CardBrowserBulkAction.suspend);
    entered.complete();
    await release.future;
  }

  @override
  bool Function() captureSnapshotOwner(CardBrowserSnapshot snapshot) =>
      delegate.captureSnapshotOwner(snapshot);
  @override
  Future<BrowserDeletePlan> prepareBrowserDelete(
    CardBrowserSnapshot snapshot,
    List<BrowserRowId> rows,
    bool Function() isCurrent,
  ) => delegate.prepareBrowserDelete(snapshot, rows, isCurrent);
  @override
  Future<List<BrowserSavedSearch>> loadSavedSearches() =>
      delegate.loadSavedSearches();
  @override
  Future<(bool, List<BrowserSavedSearch>)> addSavedSearch(
    BrowserSavedSearch savedSearch,
  ) => delegate.addSavedSearch(savedSearch);
  @override
  Future<(bool, List<BrowserSavedSearch>)> deleteSavedSearch(String name) =>
      delegate.deleteSavedSearch(name);
  @override
  Future<CardBrowserSnapshot> updateSort(BrowserSortType sortType) =>
      delegate.updateSort(sortType);
  @override
  Future<void> openColumnOptions(BrowserColumn column) =>
      delegate.openColumnOptions(column);
  @override
  Future<void> manageColumns() => delegate.manageColumns();
  @override
  Future<void> saveColumns(List<BrowserColumn> columns) =>
      delegate.saveColumns(columns);
  @override
  Future<void> preview(BrowserRowId id) => delegate.preview(id);
  @override
  Future<void> edit(BrowserRowId id) => delegate.edit(id);
}

Widget _app(CardBrowserController controller) => MaterialApp(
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
    'real Browser delete confirmation protects exact siblings and history',
    (tester) async {
      final previousPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(
        () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
      );
      await tester.binding.setSurfaceSize(const Size(1100, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final f = _DeleteFixtureAsync(tester);
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-browser-delete-',
      );
      final a = ProfileId.defaultId;
      const b = ProfileId('delete-control');
      String path(ProfileId id) => '${directory.path}/${id.value}.anki2';
      late CollectionRuntime runtime;
      late SharedPreferencesAsync preferences;
      late Database db;
      late CollectionCardBrowserController controller;
      var created = false;
      var closed = true;
      late Int64 noteId;
      late Int64 controlNoteId;
      final cardA = Int64.parseInt('9007199254741101');
      final cardB = Int64.parseInt('9007199254741102');
      final controlCard = Int64.parseInt('9007199254741103');
      late Map<String, Object> baseline;
      late Map<String, Object> controlBaseline;
      Future<void> open(ProfileId profile) async {
        if (!closed && runtime.openProfileId != profile) {
          await runtime.switchProfile(profile, () async {});
        }
        closed = false;
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        expect(runtime.openProfileId, profile);
      }

      Finder row(Int64 id) => find.byKey(ValueKey('browser-row-$id'));
      Future<void> mount() async {
        controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await tester.pumpWidget(_app(controller));
        await f.until(
          'actual Browser rows',
          () => row(cardA).evaluate().length == 1,
        );
        await f.settle('Browser loaded');
      }

      Future<void> unmount() async {
        await tester.pumpWidget(const SizedBox());
        await f.settle('unmount Browser');
      }

      Future<void> select(Int64 id) async {
        await tester.ensureVisible(row(id));
        await tester.longPress(row(id).hitTestable());
        await tester.pump();
        await f.settle('selected $id');
      }

      Future<void> preview(int selected, int affected) async {
        await f.tap('bulk menu', find.byTooltip('Actions for selected cards'));
        await f.settle('menu visible');
        await f.tap(
          'delete menu',
          find.byKey(const ValueKey('browser-bulk-delete')),
        );
        await f.until(
          'preview ready',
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
        if (selected < affected) {
          expect(
            find.text(
              '${affected - selected} additional sibling cards will also be deleted.',
            ),
            findsOneWidget,
          );
        }
      }

      Future<void> confirm() async {
        await f.tap(
          'confirm',
          find.byKey(const ValueKey('browser-delete-confirm')),
        );
        await f.until(
          'dialog dismissed',
          () => find
              .byKey(const ValueKey('browser-delete-confirm'))
              .evaluate()
              .isEmpty,
        );
      }

      Future<void> stale(
        Map<String, Object> before,
        int generation,
        int step,
      ) async {
        await confirm();
        await f.until(
          'stale rejected',
          () => find
              .textContaining('Deletion could not be confirmed')
              .evaluate()
              .isNotEmpty,
        );
        expect(_snapshot(db), before);
        expect(runtime.storage!.collectionUndoGeneration, generation);
        expect(runtime.storage!.collectionUndoLastStep, step);
        ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
            .hideCurrentSnackBar();
        await f.settle('dismiss rejection');
      }

      try {
        await f.action('construct in real zone', () async {
          preferences = SharedPreferencesAsync();
          runtime = CollectionRuntime(
            locationForProfile: (id) async => path(id),
            createDriver: () async => CollectionSqliteDriver(
              openDatabase: (file) => db = sqlite3.open(file),
            ),
          );
          created = true;
        });
        await f.action('open A', () => open(a));
        await f.action('seed two templates and exact wide cards', () async {
          final storage = runtime.storage!;
          final types = await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          );
          final reversed = types.firstWhere(
            (type) => type.templates.length == 2 && type.fields.length == 2,
          );
          for (var index = 0; index < 2; index++) {
            final note =
                models.Note.newNote(
                    reversed,
                    randomU64: () => BigInt.from(index + 1),
                  )
                  ..setField(0, 'Delete fixture $index')
                  ..setField(1, 'Answer $index')
                  ..prepareForUpdate(reversed, normalizeText: false);
            await storage.addNote(note);
            if (index == 0) {
              noteId = note.id;
            } else {
              controlNoteId = note.id;
            }
            for (var ord = 0; ord < (index == 0 ? 2 : 1); ord++) {
              final generated = await storage.addCard(
                models.Card.newCard(
                  noteId: note.id,
                  templateIdx: ord,
                  deckId: Int64.ONE,
                  due: ord,
                ),
              );
              final wide = index == 1
                  ? controlCard
                  : ord == 0
                  ? cardA
                  : cardB;
              db.execute('UPDATE cards SET id=? WHERE id=?', [
                wide.toInt(),
                generated.toInt(),
              ]);
              storage.revlog.addRevlogEntry(
                models.RevlogEntry(
                  id: models.RevlogId(Int64(1700000000101 + index * 2 + ord)),
                  cardId: wide,
                  usn: -1,
                  buttonChosen: 3,
                  interval: 17,
                  lastInterval: 8,
                  easeFactor: 2500,
                  takenMillis: 1234,
                  reviewKind: models.RevlogReviewKind.review,
                ),
              );
            }
          }
          // Imported legacy rows can have noncanonical tags and opaque data
          // that the model projection does not round-trip. Both target and
          // retained control carry physically distinct raw values.
          const targetTags = '  zeta  Alpha  ';
          const targetData = ' { "opaque" : [1,2], "legacy" : true } ';
          const targetCardData = ' { "s":2, "d":3, "legacy":"preserve" } ';
          db.execute('UPDATE notes SET flags=?,data=?,tags=? WHERE id=?', [
            7,
            targetData,
            targetTags,
            noteId.toInt(),
          ]);
          db.execute('UPDATE notes SET flags=?,data=?,tags=? WHERE id=?', [
            3,
            '{"control":"unchanged"}',
            '  Control   tag ',
            controlNoteId.toInt(),
          ]);
          db.execute('UPDATE cards SET flags=?,data=? WHERE id=?', [
            3,
            targetCardData,
            cardA.toInt(),
          ]);
          db.execute('UPDATE cards SET flags=?,data=? WHERE id=?', [
            2,
            ' { "legacy" : "sibling" } ',
            cardB.toInt(),
          ]);
          db.execute('UPDATE cards SET flags=?,data=? WHERE id=?', [
            1,
            ' { "legacy" : "control" } ',
            controlCard.toInt(),
          ]);
          // A legacy preexisting grave must not be duplicated or erased.
          db.execute('INSERT INTO graves (oid,type,usn) VALUES (?,?,?)', [
            cardB.toInt(),
            0,
            37,
          ]);
          final targetRaw = db.select(
            'SELECT flags,data,tags FROM notes WHERE id=?',
            [noteId.toInt()],
          ).single;
          expect(targetRaw['flags'], 7);
          expect(targetRaw['data'], targetData);
          expect(targetRaw['tags'], targetTags);
          expect(
            db.select('SELECT data FROM cards WHERE id=?', [
              cardA.toInt(),
            ]).single['data'],
            targetCardData,
          );
          await runtime.flushPendingWrites();
          baseline = _snapshot(db);
          controlBaseline = baseline;
        });
        await f.action(
          'close and clone same IDs into independent profile',
          () async {
            await runtime.close();
            closed = true;
            expect(_cold(path(a)), baseline);
            io.File(path(a)).copySync(path(b));
          },
        );
        await f.action('reopen A', () => open(a));
        await mount();
        await select(cardA);
        await f.tap(
          'second sibling checkbox',
          find.descendant(of: row(cardB), matching: find.byType(Checkbox)),
        );
        await f.settle('two selected cards');
        final generation = runtime.storage!.collectionUndoGeneration;
        final step = runtime.storage!.collectionUndoLastStep;
        final undo = controller.canUndoCollectionOperation;
        final redo = controller.canRedoCollectionOperation;
        await preview(2, 2);
        await f.tap(
          'cancel',
          find.byKey(const ValueKey('browser-delete-cancel')),
        );
        await f.settle('cancelled');
        expect(_snapshot(db), baseline);
        expect(runtime.storage!.collectionUndoGeneration, generation);
        expect(runtime.storage!.collectionUndoLastStep, step);
        expect(controller.canUndoCollectionOperation, undo);
        expect(controller.canRedoCollectionOperation, redo);
        await unmount();
        await f.action('cancel cold receipt', () async {
          await runtime.close();
          closed = true;
          expect(_cold(path(a)), baseline);
          expect(_cold(path(b)), baseline);
        });
        await f.action('reopen A for confirmation', () => open(a));
        await mount();
        await select(cardA);
        await preview(1, 2);
        late Int64 added;
        await f.action('legal new sibling', () async {
          added = await runtime.storage!.addCard(
            models.Card.newCard(
              noteId: noteId,
              templateIdx: 1,
              deckId: Int64.ONE,
              due: 4,
            ),
          );
        });
        await stale(
          _snapshot(db),
          runtime.storage!.collectionUndoGeneration,
          runtime.storage!.collectionUndoLastStep,
        );
        await f.action('remove fixture sibling', () async {
          await runtime.storage!.removeCard(added);
        });
        expect(_snapshot(db), baseline);
        await preview(1, 2);
        final replacement = Int64.parseInt('9007199254741199');
        await f.action('same-size sibling ID replacement', () async {
          db.execute('UPDATE cards SET id=? WHERE id=?', [
            replacement.toInt(),
            cardB.toInt(),
          ]);
          db.execute('UPDATE revlog SET cid=? WHERE cid=?', [
            replacement.toInt(),
            cardB.toInt(),
          ]);
        });
        await stale(
          _snapshot(db),
          runtime.storage!.collectionUndoGeneration,
          runtime.storage!.collectionUndoLastStep,
        );
        await f.action('restore original fixture ID', () async {
          db.execute('UPDATE cards SET id=? WHERE id=?', [
            cardB.toInt(),
            replacement.toInt(),
          ]);
          db.execute('UPDATE revlog SET cid=? WHERE cid=?', [
            cardB.toInt(),
            replacement.toInt(),
          ]);
        });
        expect(_snapshot(db), baseline);
        await preview(1, 2);
        // Hold the real transition callback across the user's confirmation.
        // Join the marked native receipt before any further close or deletion.
        late Completer<void> release;
        var entered = false;
        var transitionDone = false;
        (Object, StackTrace)? transitionError;
        Future<void>? transitionReceipt;
        try {
          final admitted = await tester.runAsync(() async {
            release = Completer<void>();
            transitionReceipt = runtime
                .switchProfile(a, () async {
                  entered = true;
                  await release.future;
                })
                .then<void>(
                  (_) => transitionDone = true,
                  onError: (Object error, StackTrace stack) {
                    transitionError = (error, stack);
                    transitionDone = true;
                  },
                );
            return true;
          });
          expect(admitted, isTrue);
          await f.until('held same-profile transition entered', () => entered);
          expect(runtime.sqliteViewTransitionPending, isTrue);
          await stale(
            baseline,
            runtime.storage!.collectionUndoGeneration,
            runtime.storage!.collectionUndoLastStep,
          );
        } finally {
          if (transitionReceipt != null) {
            final released = await tester.runAsync(() async {
              if (!release.isCompleted) release.complete();
              return true;
            });
            if (released != true) f.uncertain = true;
            try {
              await f.until('held transition settled', () => transitionDone);
            } catch (_) {
              f.uncertain = true;
              rethrow;
            }
            if (transitionError case final error?) {
              Error.throwWithStackTrace(error.$1, error.$2);
            }
          }
        }
        expect(runtime.sqliteViewTransitionPending, isFalse);
        // Fresh owner search is required after the old snapshot lost its lease.
        await unmount();
        await mount();
        await select(cardA);
        await preview(1, 2);
        await f.action('switch to same-ID control profile', () => open(b));
        await stale(
          baseline,
          runtime.storage!.collectionUndoGeneration,
          runtime.storage!.collectionUndoLastStep,
        );
        expect(_cold(path(a)), baseline);
        // The mounted A rows are still visible with the same exact IDs after B
        // is fully open. A *new* preview must not silently bind those rows to B.
        await f.tap(
          'old A bulk menu after settled B',
          find.byTooltip('Actions for selected cards'),
        );
        await f.settle('old menu visible');
        await f.tap(
          'old A delete after settled B',
          find.byKey(const ValueKey('browser-bulk-delete')),
        );
        await f.until(
          'stale published snapshot rejected',
          () => find.byType(SnackBar).evaluate().isNotEmpty,
        );
        expect(
          find.byKey(const ValueKey('browser-delete-confirm')),
          findsNothing,
        );
        expect(_snapshot(db), baseline);
        await unmount();
        await f.action('return A for retained selection race', () => open(a));
        final delegate = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        final probe = _RetainRefreshProbeController(delegate);
        try {
          await tester.pumpWidget(_app(probe));
          await f.until(
            'real A probe rows',
            () => row(cardA).evaluate().length == 1,
          );
          await f.settle('probe loaded');
          await select(cardA);
          expect(probe.selection, hasLength(1));
          await f.tap(
            'probe bulk menu',
            find.byTooltip('Actions for selected cards'),
          );
          await f.settle('probe menu');
          await f.tap(
            'hold retain refresh',
            find.byKey(const ValueKey('browser-bulk-suspend')),
          );
          await f.until(
            'probe action entered',
            () => probe.entered.isCompleted,
          );
          await f.action(
            'settled B with same IDs before retained refresh',
            () => open(b),
          );
          probe.release.complete();
          await f.until(
            'B result published with selection cleared',
            () =>
                probe.freshSearch != null &&
                probe.captureSnapshotOwner(probe.freshSearch!)() &&
                row(cardA).evaluate().length == 1 &&
                probe.selection.isEmpty &&
                find.byTooltip('Actions for selected cards').evaluate().isEmpty,
          );
          await f.settle('real retained refresh finished');
          expect(
            find.byKey(const ValueKey('browser-delete-confirm')),
            findsNothing,
          );
          expect(_snapshot(db), baseline);
          await select(cardA);
          expect(probe.selection, hasLength(1));
          await preview(1, 2);
        } finally {
          if (!probe.release.isCompleted) probe.release.complete();
        }
        await f.tap(
          'fresh B preview cancel',
          find.byKey(const ValueKey('browser-delete-cancel')),
        );
        await f.settle('fresh B cancel');
        expect(_snapshot(db), baseline);
        await unmount();
        await f.action('return original profile', () => open(a));
        await mount();
        await select(cardA);
        await preview(1, 2);
        await f.action(
          'change actual controller query behind opened UI dialog',
          () async {
            await controller.search('Delete fixture 1');
          },
        );
        await stale(
          baseline,
          runtime.storage!.collectionUndoGeneration,
          runtime.storage!.collectionUndoLastStep,
        );
        await unmount();
        await mount();
        await select(cardA);
        await preview(1, 2);
        await f.action(
          'change actual controller mode behind opened UI dialog',
          () async {
            await controller.updateMode(BrowserColumnMode.notes);
          },
        );
        // Mode preferences may legitimately update config, so capture that
        // physical result, not the pre-mode configuration, before confirming.
        final afterMode = _snapshot(db);
        await stale(
          afterMode,
          runtime.storage!.collectionUndoGeneration,
          runtime.storage!.collectionUndoLastStep,
        );
        await f.action('restore actual cards mode', () async {
          await controller.updateMode(BrowserColumnMode.cards);
        });
        // Config's mode entry may be materialized by the valid transition;
        // preserve the resulting legitimate data rather than comparing it away.
        baseline = _snapshot(db);
        await unmount();
        await mount();
        await select(cardA);
        await preview(1, 2);
        final priorController = controller;
        controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await tester.pumpWidget(_app(controller));
        await f.until(
          'replacement controller rows',
          () => row(cardA).evaluate().length == 1,
        );
        await confirm();
        await f.settle('old controller dialog dismissed');
        expect(_snapshot(db), baseline);
        expect(controller, isNot(same(priorController)));
        await unmount();
        await mount();
        await select(cardA);
        await preview(1, 2);
        await confirm();
        await f.until(
          'note and siblings removed in Browser',
          () =>
              row(cardA).evaluate().isEmpty &&
              row(cardB).evaluate().isEmpty &&
              row(controlCard).evaluate().length == 1 &&
              controller.canUndoCollectionOperation,
        );
        final deleted = _snapshot(db);
        expect(db.select('SELECT id FROM notes').map((r) => r['id']), [
          controlNoteId.toInt(),
        ]);
        expect(db.select('SELECT id FROM cards').map((r) => r['id']), [
          controlCard.toInt(),
        ]);
        expect(db.select('SELECT cid FROM revlog').map((r) => r['cid']), [
          controlCard.toInt(),
        ]);
        expect(
          db
              .select('SELECT oid,type FROM graves')
              .map((r) => (r['oid'], r['type']))
              .toSet(),
          {(noteId.toInt(), 1), (cardA.toInt(), 0), (cardB.toInt(), 0)},
        );
        expect(
          db
              .select('SELECT usn FROM graves WHERE oid=? AND type=0', [
                cardB.toInt(),
              ])
              .map((row) => row['usn']),
          [37],
        );
        for (final table in ['decks', 'deck_config', 'config']) {
          expect(deleted[table], baseline[table]);
        }
        final strings = AppLocalizationsEn();
        final deleteLabel = strings.collectionUndoLabelDeleteCards;
        await f.tap(
          'Undo deletion',
          _enabledHistoryAction(
            strings.browserCollectionOperationUndo(deleteLabel),
          ),
        );
        await f.until(
          'Undo restored actual rows',
          () =>
              row(cardA).evaluate().length == 1 &&
              row(cardB).evaluate().length == 1 &&
              controller.canRedoCollectionOperation,
        );
        expect(_snapshot(db), baseline);
        // The exact raw values must survive real UI Undo, not just model reads.
        expect(
          db
              .select('SELECT flags,tags FROM notes WHERE id=?', [
                noteId.toInt(),
              ])
              .single
              .values
              .toList(),
          [7, '  zeta  Alpha  '],
        );
        expect(
          db.select('SELECT data FROM cards WHERE id=?', [
            cardA.toInt(),
          ]).single['data'],
          ' { "s":2, "d":3, "legacy":"preserve" } ',
        );
        expect(
          db
              .select('SELECT usn FROM graves WHERE oid=? AND type=0', [
                cardB.toInt(),
              ])
              .map((row) => row['usn']),
          [37],
        );
        final beforeRedoGeneration = controller.collectionUndoGeneration;
        expect(controller.canRedoCollectionOperation, isTrue);
        expect(_snapshot(db), baseline);
        await f.tap(
          'Redo deletion',
          _enabledHistoryAction(
            strings.browserCollectionOperationRedo(deleteLabel),
          ),
        );
        await f.until(
          'Redo removed actual rows',
          () =>
              row(cardA).evaluate().isEmpty &&
              row(cardB).evaluate().isEmpty &&
              controller.canUndoCollectionOperation,
        );
        expect(
          controller.collectionUndoGeneration,
          greaterThan(beforeRedoGeneration),
        );
        expect(controller.canUndoCollectionOperation, isTrue);
        expect(controller.canRedoCollectionOperation, isFalse);
        expect(_snapshot(db), deleted);
        await unmount();
        await f.action('final cold receipt', () async {
          await runtime.close();
          closed = true;
          expect(_cold(path(a)), deleted);
          expect(_cold(path(b)), controlBaseline);
        });
        await f.action('cold reopen', () => open(a));
        await f.action('cold Browser search', () async {
          final reopened = CollectionCardBrowserController(
            runtime,
            preferences: preferences,
          );
          final result = await reopened.load();
          expect(result.rows.map((row) => row.id.bigValue), [
            BigInt.parse(controlCard.toString()),
          ]);
          expect(_snapshot(db), deleted);
        });
        await f.action('close final', () async {
          await runtime.close();
          closed = true;
        });
      } finally {
        await unmount();
        if (created && !closed && !f.uncertain) {
          await f.action('cleanup close', runtime.close);
          closed = true;
        }
        if ((!created || closed) && !f.uncertain) {
          directory.deleteSync(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
