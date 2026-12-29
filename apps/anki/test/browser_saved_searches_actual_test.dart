/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/card_browser_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/config.pb.dart' as config;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show DirectoryCollectionMediaStorage;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart' show BrowserSavedSearch, ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

final class _SavedSearchHarness {
  _SavedSearchHarness(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('Saved search fixture: $stage');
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
    debugPrint('Saved search fixture: $stage (start)');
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
      debugPrint('Saved search fixture: $stage (done)');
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
    debugPrint('Saved search fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('Saved search fixture: $stage (tap done)');
    await tester.pump();
  }
}

final class _SavedFilterTrace implements CoreBackendTransport {
  _SavedFilterTrace(this.delegate);
  final CoreBackendTransport delegate;
  int writes = 0;
  bool loseNextSavedFilterResponse = false;

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List request, {
    bool allowConcurrent = false,
  }) async {
    final saved =
        serviceId == CoreCollectionServices.backendConfigServiceId &&
        methodId ==
            CoreCollectionServices.backendConfigSetConfigJsonNoUndoMethodId &&
        config.SetConfigJsonRequest.fromBuffer(request).key == 'savedFilters';
    if (saved) writes++;
    final response = await delegate.runServiceMethod(
      serviceId,
      methodId,
      request,
      allowConcurrent: allowConcurrent,
    );
    if (saved && loseNextSavedFilterResponse) {
      loseNextSavedFilterResponse = false;
      throw StateError('Completed savedFilters response lost');
    }
    return response;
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

Map<String, List<String>> _physical(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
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
                .map((row) => jsonEncode(Map<String, Object?>.of(row)))
                .toList()
              ..sort(),
    };
  } finally {
    db.close();
  }
}

Map<String, List<int>> _media(io.Directory dir) => {
  for (final file in dir.listSync().whereType<io.File>())
    file.uri.pathSegments.last: file.readAsBytesSync(),
};

Object? _column(Map<String, Object?> row, String lowerName) => row.entries
    .singleWhere((entry) => entry.key.toLowerCase() == lowerName)
    .value;

bool _isSavedFilters(Map<String, Object?> row) =>
    _column(row, 'key') == 'savedFilters';

List<String> _withoutSavedFilters(List<String> configRows) => [
  for (final row in configRows)
    if (!_isSavedFilters(jsonDecode(row) as Map<String, Object?>)) row,
];

void _assertOnlySavedFilters(
  Map<String, List<String>> before,
  Map<String, List<String>> after, {
  required bool core,
}) {
  for (final table in before.keys) {
    if (table == 'config') {
      expect(
        _withoutSavedFilters(after[table]!),
        _withoutSavedFilters(before[table]!),
      );
    } else if (table == 'col' && core) {
      // Core config transaction may advance mod only, not schema/data/usn.
      final old = Map<String, Object?>.from(
        jsonDecode(before[table]!.single) as Map,
      );
      final now = Map<String, Object?>.from(
        jsonDecode(after[table]!.single) as Map,
      );
      expect(now['mod'], greaterThanOrEqualTo(old['mod'] as int));
      old.remove('mod');
      now.remove('mod');
      expect(now, old);
    } else {
      expect(after[table], before[table], reason: table);
    }
  }
}

Map<String, String> _values(List<BrowserSavedSearch> entries) => {
  for (final entry in entries) entry.name: entry.query,
};

Widget _app(CollectionCardBrowserController controller) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: CardBrowserScreen(controller: controller),
);

void main() {
  for (final core in [false, true]) {
    testWidgets(
      'actual ${core ? 'Native Core' : 'SQLite'} Browser named saved searches confirm and persist exact owner-bound config',
      (tester) async {
        final h = _SavedSearchHarness(tester);
        final root = io.Directory.systemTemp.createTempSync(
          'anki-saved-search-',
        );
        final a = ProfileId('saved-search-a');
        final b = ProfileId('saved-search-b');
        final dirs = {
          for (final id in [a, b])
            id: io.Directory('${root.path}/${id.value}')..createSync(),
        };
        final media = {
          for (final id in [a, b])
            id: io.Directory('${dirs[id]!.path}/media')..createSync(),
        };
        String path(ProfileId id) => '${dirs[id]!.path}/collection.anki2';
        final previous = SharedPreferencesAsyncPlatform.instance;
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1100, 850);
        late CollectionRuntime runtime;
        late CollectionCardBrowserController controller;
        late SharedPreferencesAsync preferences;
        Database? activeDb;
        var initialized = false;
        BrowserSavedSearchConfigSnapshot? controlAbsent;
        var flushes = 0;
        var failNextFlush = false;
        Completer<void>? flushEntered;
        Completer<void>? releaseFlush;
        final strings = AppLocalizationsEn();
        final searchField = find.byKey(const ValueKey('browser-search'));
        final saveButton = find.byKey(const ValueKey('browser-save-search'));
        final listButton = find.byKey(const ValueKey('browser-saved-searches'));
        final nameField = find.byKey(
          const ValueKey('browser-saved-search-name'),
        );
        final nameConfirm = find.byKey(
          const ValueKey('browser-saved-search-confirm'),
        );
        final deleteConfirm = find.byKey(
          const ValueKey('browser-saved-search-delete-confirm'),
        );
        Finder row(Int64 id) => find.byKey(ValueKey('browser-row-$id'));
        Finder action(String name, String operation) =>
            find.byKey(ValueKey('browser-saved-search-$operation-$name'));

        Future<void> open(ProfileId id) async {
          if (core) {
            await runtime.openCore(id);
          } else {
            await runtime.openOrCreate(
              id,
              callbacks: (storage) =>
                  appCollectionOpenCallbacks(storage, strings),
            );
          }
        }

        Future<({List<Int64> notes, List<Int64> cards})> seed(
          ProfileId id,
        ) async {
          final noteIds = <Int64>[];
          final cardIds = <Int64>[];
          for (var index = 0; index < 2; index++) {
            final marker = '${id.value} field $index';
            if (core) {
              final services = CoreCollectionServices(
                runtime.runCoreServiceMethod,
              );
              final type = (await services.getNotetypeIdByName('Basic')).ntid;
              final note = await services.newNote(type);
              note.fields[0] = marker;
              note.fields[1] = 'Answer $index';
              final nid = (await services.addNote(
                notes.AddNoteRequest(note: note, deckId: Int64.ONE),
              )).noteId;
              noteIds.add(nid);
              cardIds.add((await services.cardsOfNote(nid)).cids.single);
            } else {
              final storage = runtime.storage!;
              final types = await storage.getNotetypesByIds(
                await storage.getAllNotetypeIds(),
              );
              final type = types.firstWhere(
                (type) =>
                    type.fields.length == 2 &&
                    type.templates.length == 1 &&
                    !type.isCloze,
              );
              final note =
                  models.Note.newNote(
                      type,
                      randomU64: () => BigInt.from(index + (id == a ? 10 : 20)),
                    )
                    ..setField(0, marker)
                    ..setField(1, 'Answer $index')
                    ..prepareForUpdate(type, normalizeText: false);
              await storage.addNote(note);
              noteIds.add(note.id);
              cardIds.add(
                await storage.addCard(
                  models.Card.newCard(
                    noteId: note.id,
                    templateIdx: 0,
                    deckId: Int64.ONE,
                    due: index + 1,
                  ),
                ),
              );
            }
          }
          if (!core) {
            // The disposable fixture starts with no savedFilters row on
            // either profile, so equal absence cannot authorize cross-owner CAS.
            activeDb!.execute("DELETE FROM config WHERE key='savedFilters'");
          }
          io.File('${media[id]!.path}/control.bin')
              .writeAsBytesSync([0, id == a ? 1 : 2, 255]);
          await runtime.flushPendingWrites();
          return (notes: noteIds, cards: cardIds);
        }

        Future<void> mount(List<Int64> cards) async {
          controller = CollectionCardBrowserController(
            runtime,
            preferences: preferences,
          );
          await tester.pumpWidget(_app(controller));
          await h.until(
            'actual browser rows',
            () => cards.every((id) => row(id).evaluate().length == 1),
          );
          await h.settle('actual browser ready');
        }

        Future<void> unmount() async {
          await tester.pumpWidget(const SizedBox());
          await h.settle('unmount browser');
        }

        Future<Map<String, String>> actualMap() => h.real(
          'actual named config',
          () async => _values(await controller.loadSavedSearches()),
        );

        Future<void> waitMap(Map<String, String> expected) async {
          Map<String, String> actual = {};
          for (var attempt = 0; attempt < 30; attempt++) {
            actual = await actualMap();
            if (actual.length == expected.length &&
                expected.entries.every(
                  (entry) => actual[entry.key] == entry.value,
                )) {
              break;
            }
            await tester.pump(const Duration(milliseconds: 32));
          }
          expect(actual, expected);
          await h.settle('named config complete');
        }

        Future<void> nameDialog(String query) async {
          await tester.enterText(searchField, query);
          await h.tap('save icon', saveButton);
          await h.until('named dialog', () => nameField.evaluate().length == 1);
          expect(tester.widget<FilledButton>(nameConfirm).onPressed, isNull);
        }

        Future<void> enterName(String name) async {
          await tester.enterText(nameField, name);
          await tester.pump();
          expect(tester.widget<FilledButton>(nameConfirm).onPressed, isNotNull);
        }

        Future<void> save(String name, String query) async {
          await nameDialog(query);
          await enterName(name);
          await h.tap('save named query', nameConfirm);
          await h.until(
            'name dialog closed',
            () => nameField.evaluate().isEmpty,
          );
          await h.settle('name dialog transition');
        }

        Future<void> openList() async {
          await h.tap('saved queries list', listButton);
          await h.until(
            'saved list visible',
            () =>
                find.text(strings.browserSavedSearches).evaluate().length == 1,
          );
          await h.settle('saved list open');
        }

        Future<void> closeList() async {
          await h.tap(
            'close saved list',
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text(strings.close),
            ),
          );
          await h.settle('saved list closed');
        }

        Future<void> deletePrompt(String name) async {
          await h.tap('delete $name', action(name, 'delete'));
          await h.until(
            'explicit named delete confirmation',
            () => deleteConfirm.evaluate().length == 1,
          );
          expect(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text(name),
            ),
            findsOneWidget,
          );
        }

        int writes() =>
            core ? (runtime.coreBackend! as _SavedFilterTrace).writes : flushes;

        try {
          await h.action('construct actual runtime', () async {
            preferences = SharedPreferencesAsync();
            runtime = core
                ? CollectionRuntime(
                    locationForProfile: (id) async => path(id),
                    coreOwnsCollection: true,
                    createCoreBackend: (_) async => _SavedFilterTrace(
                      await NativeCoreBackendTransport.open(
                        initRequest: BackendInit().writeToBuffer(),
                      ),
                    ),
                    openCoreCollectionForProfile: (id, backend, location) =>
                        backend.openCollection(
                          collectionPath: location,
                          mediaFolderPath: media[id]!.path,
                          mediaDbPath: '${dirs[id]!.path}/media.db',
                        ),
                  )
                : CollectionRuntime(
                    locationForProfile: (id) async => path(id),
                    createDriverForProfile: (id) async =>
                        CollectionSqliteDriver(
                          openDatabase: (location) =>
                              activeDb = sqlite3.open(location),
                          mediaStorage: DirectoryCollectionMediaStorage(
                            media[id]!,
                          ),
                          flush: () async {
                            flushes++;
                            if (failNextFlush) {
                              failNextFlush = false;
                              throw StateError('Actual flush receipt lost');
                            }
                            final entered = flushEntered;
                            final release = releaseFlush;
                            if (entered != null &&
                                release != null &&
                                !entered.isCompleted) {
                              entered.complete();
                              await release.future;
                            }
                          },
                        ),
                  );
            initialized = true;
          });
          final control = await h.real('seed B actual notes', () async {
            await open(b);
            final seeded = await seed(b);
            if (!core) {
              controlAbsent = runtime.storage!.readBrowserSavedSearchConfig();
            }
            final writer = CollectionCardBrowserController(
              runtime,
              preferences: preferences,
            );
            await writer.addSavedSearch(
              BrowserSavedSearch(
                name: 'Alpha',
                query: 'nid:${seeded.notes.first}',
              ),
            );
            return seeded;
          });
          await mount(control.cards);
          await unmount();
          await h.action('close B baseline', runtime.close);
          final bBefore = _physical(path(b));
          final bMedia = _media(media[b]!);
          final source = await h.real('seed A actual notes', () async {
            await runtime.switchProfile(a, () async {});
            await open(a);
            return seed(a);
          });
          await mount(source.cards);
          await unmount();
          await h.action('close A baseline', runtime.close);
          final aBefore = _physical(path(a));
          final aMedia = _media(media[a]!);
          final q1 = 'nid:${source.notes.first}';
          final q2 = 'nid:${source.notes.last}';
          await h.action('open A for actual user operations', () => open(a));
          await mount(source.cards);
          expect(await actualMap(), isEmpty);
          if (!core) {
            final beforeProof = writes();
            final proof = await h.real(
              'actual cross-storage and same-map no-op CAS',
              () async {
                final storage = runtime.storage!;
                final own = storage.readBrowserSavedSearchConfig();
                final foreign = controlAbsent!;
                final cross = await storage
                    .compareAndWriteBrowserSavedSearchConfig(foreign, {
                      'Foreign': q1,
                    }, isCurrent: () => true);
                final unchanged = await storage
                    .compareAndWriteBrowserSavedSearchConfig(
                      own,
                      own.values,
                      isCurrent: () => true,
                    );
                var lossy = false;
                try {
                  await storage.compareAndWriteBrowserSavedSearchConfig(own, {
                    String.fromCharCode(0xd800): q1,
                  }, isCurrent: () => true);
                } on FormatException {
                  lossy = true;
                }
                return (
                  absentOwn: !own.present,
                  absentForeign: !foreign.present,
                  cross: cross,
                  unchanged: unchanged,
                  lossy: lossy,
                  exact: storage.readBrowserSavedSearchConfig().sameAs(own),
                );
              },
            );
            expect(proof.absentOwn, isTrue);
            expect(proof.absentForeign, isTrue);
            expect(proof.cross, BrowserSavedSearchConfigWrite.stale);
            expect(proof.unchanged, BrowserSavedSearchConfigWrite.unchanged);
            expect(proof.lossy, isTrue);
            expect(proof.exact, isTrue);
            expect(writes(), beforeProof);
          }

          final beforeCancel = writes();
          await nameDialog(q1);
          await h.tap(
            'cancel blank name',
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text(strings.cancel),
            ),
          );
          await h.settle('cancel named save');
          expect(await actualMap(), isEmpty);
          expect(writes(), beforeCancel);
          await save('Alpha', '  $q1  ');
          await waitMap({'Alpha': q1});
          final firstWrite = writes();
          await save('Alpha', q2);
          await h.until(
            'duplicate refused',
            () => find
                .text(strings.browserSavedSearchDuplicate)
                .evaluate()
                .isNotEmpty,
          );
          expect(await actualMap(), {'Alpha': q1});
          expect(writes(), firstWrite);
          ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
              .hideCurrentSnackBar();
          await h.settle('dismiss duplicate message');
          await save('alpha', q2);
          await waitMap({'Alpha': q1, 'alpha': q2});
          await save('Renamed', q1);
          await waitMap({'Alpha': q1, 'Renamed': q1, 'alpha': q2});
          await openList();
          final ordered = ['Alpha', 'Renamed', 'alpha'];
          for (var i = 1; i < ordered.length; i++) {
            expect(
              tester.getTopLeft(action(ordered[i], 'apply')).dy,
              greaterThan(
                tester.getTopLeft(action(ordered[i - 1], 'apply')).dy,
              ),
            );
          }
          await h.tap('apply without searching', action('Alpha', 'apply'));
          await h.settle('apply only');
          expect(
            tester.widget<TextField>(searchField).controller!.text,
            '$q1 ',
          );
          expect(row(source.cards.first), findsOneWidget);
          expect(row(source.cards.last), findsOneWidget);
          await openList();
          await h.tap('submit actual named query', action('alpha', 'submit'));
          await h.until(
            'only second real card matches',
            () =>
                row(source.cards.last).evaluate().length == 1 &&
                row(source.cards.first).evaluate().isEmpty,
          );
          await h.settle('submitted query');
          expect(tester.widget<TextField>(searchField).controller!.text, q2);

          await openList();
          await deletePrompt('Alpha');
          final beforeDeleteCancel = writes();
          await h.tap(
            'cancel actual delete',
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text(strings.cancel),
            ),
          );
          await h.until(
            'delete cancel returns to list',
            () => action('Alpha', 'delete').evaluate().length == 1,
          );
          expect(await actualMap(), {'Alpha': q1, 'Renamed': q1, 'alpha': q2});
          expect(writes(), beforeDeleteCancel);
          await deletePrompt('Alpha');
          await h.tap('confirm actual delete', deleteConfirm);
          await h.until(
            'confirmed deletion reloads list',
            () =>
                action('Renamed', 'delete').evaluate().length == 1 &&
                action('Alpha', 'delete').evaluate().isEmpty,
          );
          await waitMap({'Renamed': q1, 'alpha': q2});
          await closeList();

          // A concurrent named config writer after the old entry was displayed
          // invalidates the complete old map, not just the selected name/count.
          await openList();
          await deletePrompt('Renamed');
          await h.action('independent real config writer', () async {
            await controller.addSavedSearch(
              BrowserSavedSearch(name: 'Concurrent', query: q2),
            );
          });
          final beforeStaleDelete = writes();
          await h.tap('confirm obsolete map', deleteConfirm);
          await h.until(
            'stale map refused',
            () => find.text(strings.browserActionFailed).evaluate().isNotEmpty,
          );
          expect(await actualMap(), {
            'Concurrent': q2,
            'Renamed': q1,
            'alpha': q2,
          });
          expect(writes(), beforeStaleDelete);
          ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
              .hideCurrentSnackBar();
          await h.settle('dismiss stale map message');
          await unmount();
          await h.action('close A accepted searches', runtime.close);
          final afterAccepted = _physical(path(a));
          _assertOnlySavedFilters(aBefore, afterAccepted, core: core);
          expect(_media(media[a]!), aMedia);
          expect(_physical(path(b)), bBefore);
          expect(_media(media[b]!), bMedia);

          final expectedA = <String, String>{
            'Concurrent': q2,
            'Renamed': q1,
            'alpha': q2,
          };
          Map<String, List<String>>? corePostExport;
          await h.action('reopen saved-search A', () => open(a));
          await mount(source.cards);
          expect(await actualMap(), expectedA);
          await openList();
          expect(action('Concurrent', 'submit'), findsOneWidget);
          expect(action('Renamed', 'submit'), findsOneWidget);
          expect(action('alpha', 'submit'), findsOneWidget);
          await closeList();

          // A same-owner real Browser refresh supersedes the originally
          // displayed snapshot even when the collection itself is unchanged.
          await nameDialog(q1);
          await enterName('Old refreshed view');
          await h.real('actual same-owner Browser refresh', controller.load);
          final beforeRefreshOld = writes();
          await h.tap('obsolete snapshot confirm', nameConfirm);
          await h.settle('obsolete snapshot dialog closed');
          expect(await actualMap(), expectedA);
          expect(writes(), beforeRefreshOld);
          await unmount();
          await mount(source.cards);
          await save('Fresh snapshot', q1);
          expectedA['Fresh snapshot'] = q1;
          await waitMap(expectedA);

          await nameDialog(q1);
          await enterName('Old same-profile');
          final sameBefore = writes();
          final backendBefore = runtime.coreBackend;
          final storageBefore = runtime.storage;
          await h.action(
            'actual same-profile lifecycle rotation',
            () => runtime.switchProfile(a, () async {}),
          );
          expect(identical(runtime.coreBackend, backendBefore), isTrue);
          expect(identical(runtime.storage, storageBefore), isTrue);
          await h.tap('stale same-profile save', nameConfirm);
          await h.settle('stale same-profile dialog closed');
          expect(await actualMap(), expectedA);
          expect(writes(), sameBefore);
          // The old Browser is still mounted, with its former snapshot. A
          // fresh click must not mint a new owner for that old visible view.
          await h.tap('old visible Browser saved list after ABA', listButton);
          await h.until(
            'old view cannot reopen saved list',
            () => find.text(strings.browserActionFailed).evaluate().length == 1,
          );
          expect(find.byType(AlertDialog), findsNothing);
          expect(writes(), sameBefore);
          ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
              .hideCurrentSnackBar();
          await h.settle('old view refusal');
          await unmount();
          await mount(source.cards);

          if (core) {
            await unmount();
            await h.action('close exact preexport baseline', runtime.close);
            final preExport = _physical(path(a));
            _assertOnlySavedFilters(aBefore, preExport, core: true);
            expect(_media(media[a]!), aMedia);
            await h.action('reopen for genuine export', () => open(a));
            await mount(source.cards);
            await nameDialog(q1);
            await enterName('Old consuming export');
            final epoch = runtime.coreAdvisoryEpoch;
            final lifecycle = runtime.pendingCollectionLifecycle;
            final oldBackend = runtime.coreBackend;
            final export = await h.real(
              'genuine consuming Core export',
              () => CoreCollectionFlows(runtime)
                  .exportCollectionPackage(includeMedia: false, legacy: false),
            );
            expect(export, isNotEmpty);
            expect(identical(runtime.coreBackend, oldBackend), isTrue);
            expect(
              identical(runtime.pendingCollectionLifecycle, lifecycle),
              isTrue,
            );
            expect(identical(runtime.coreAdvisoryEpoch, epoch), isFalse);
            final beforeOld = writes();
            await h.tap('stale export save', nameConfirm);
            await h.settle('stale export dialog closed');
            expect(await actualMap(), expectedA);
            expect(writes(), beforeOld);
            await unmount();
            await h.action('close exact postexport baseline', runtime.close);
            corePostExport = _physical(path(a));
            // Pinned Core current-format export closes at schema18
            // (storage downgrade_to(V18) is a no-op), changes journal mode,
            // and opens the already-current schema. No config/data row is
            // authorized to change by this operation.
            expect(corePostExport, preExport);
            expect(_media(media[a]!), aMedia);
            await h.action('reopen exact postexport baseline', () => open(a));
            await mount(source.cards);
          }

          // The mutation genuinely wrote once, but its response/flush was lost.
          // The UI must not replay it or certify persistence without readback.
          await nameDialog(q1);
          await enterName('Unconfirmed');
          final beforeUnconfirmed = writes();
          if (core) {
            (runtime.coreBackend! as _SavedFilterTrace)
                    .loseNextSavedFilterResponse =
                true;
          } else {
            failNextFlush = true;
          }
          await h.tap('one actual uncertain save', nameConfirm);
          await h.until(
            'uncertainty explicitly surfaced',
            () =>
                find
                    .textContaining(
                      'saved search change could not be confirmed',
                    )
                    .evaluate()
                    .length ==
                1,
          );
          expect(writes(), beforeUnconfirmed + 1);
          expectedA['Unconfirmed'] = q1;
          expect(await actualMap(), expectedA);
          expect(writes(), beforeUnconfirmed + 1);
          ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
              .hideCurrentSnackBar();
          await h.settle('dismiss uncertainty');
          // Another Save in the same mounted owner must be blocked before
          // opening a new name dialog. A readback list is intentionally
          // read-only, including its actual disabled Delete controls.
          await h.tap('blocked fresh Save before readback', saveButton);
          await h.until(
            'uncertainty blocks another save',
            () =>
                find
                    .textContaining(
                      'saved search change could not be confirmed',
                    )
                    .evaluate()
                    .length ==
                1,
          );
          expect(nameField, findsNothing);
          expect(writes(), beforeUnconfirmed + 1);
          ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
              .hideCurrentSnackBar();
          await h.settle('dismiss block message');
          await openList();
          final disabledDelete = action('Unconfirmed', 'delete');
          expect(tester.widget<IconButton>(disabledDelete).onPressed, isNull);
          expect(disabledDelete.hitTestable(), findsOneWidget);
          await tester.tap(disabledDelete.hitTestable());
          await h.settle('disabled recovery delete');
          expect(deleteConfirm, findsNothing);
          expect(await actualMap(), expectedA);
          expect(writes(), beforeUnconfirmed + 1);
          await h.tap(
            'cancel readback without recovering',
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text(strings.cancel),
            ),
          );
          await h.settle('readback cancelled');
          await h.tap('still blocked after cancelled readback', saveButton);
          await h.until(
            'cancel did not clear uncertainty',
            () =>
                find
                    .textContaining(
                      'saved search change could not be confirmed',
                    )
                    .evaluate()
                    .length ==
                1,
          );
          expect(nameField, findsNothing);
          expect(writes(), beforeUnconfirmed + 1);
          ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
              .hideCurrentSnackBar();
          await h.settle('dismiss still blocked');
          await openList();
          await closeList();
          await h.until(
            'explicit readback completed',
            () =>
                find
                    .text('Saved searches checked. You can now make changes.')
                    .evaluate()
                    .length ==
                1,
          );
          ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
              .hideCurrentSnackBar();
          await h.settle('dismiss recovery success');
          await save('After readback', q2);
          expectedA['After readback'] = q2;
          await waitMap(expectedA);

          // A later uncertain response remains blocked in this mounted view,
          // but a real same-profile owner epoch replacement followed by a
          // visible fresh Browser search must not inherit that old block.
          await nameDialog(q1);
          await enterName('Old epoch uncertainty');
          if (core) {
            (runtime.coreBackend! as _SavedFilterTrace)
                    .loseNextSavedFilterResponse =
                true;
          } else {
            failNextFlush = true;
          }
          await h.tap('second actual uncertain save', nameConfirm);
          await h.until(
            'second uncertainty',
            () =>
                find
                    .textContaining(
                      'saved search change could not be confirmed',
                    )
                    .evaluate()
                    .length ==
                1,
          );
          expectedA['Old epoch uncertainty'] = q1;
          expect(await actualMap(), expectedA);
          ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
              .hideCurrentSnackBar();
          await h.settle('dismiss old epoch uncertainty');
          await h.action(
            'replace actual owner while retaining mounted Browser',
            () => runtime.switchProfile(a, () async {}),
          );
          await tester.enterText(searchField, q1);
          await h.tap(
            'fresh visible search after actual owner epoch change',
            find.descendant(
              of: searchField,
              matching: find.byTooltip(strings.search),
            ),
          );
          await h.until(
            'fresh owner real first result',
            () =>
                row(source.cards.first).evaluate().length == 1 &&
                row(source.cards.last).evaluate().isEmpty,
          );
          await h.settle('fresh visible owner search complete');
          await save('Fresh epoch', q2);
          expectedA['Fresh epoch'] = q2;
          await waitMap(expectedA);
          await unmount();
          await h.action('reopen after actual uncertain response', () async {
            await runtime.close();
            await open(a);
          });
          await mount(source.cards);
          expect(await actualMap(), expectedA);

          // Hold a real profile transition while an old A dialog is visible.
          // Attach its handled receipt at admission, and release on all paths.
          await nameDialog(q2);
          await enterName('Old profile A');
          final entered = Completer<void>();
          final release = Completer<void>();
          Future<void>? switchReceipt;
          (Object, StackTrace)? switchFailure;
          var switched = false;
          late Map<String, List<String>> aBeforeB;
          try {
            await h.action('admit actual held A to B', () async {
              switchReceipt = runtime
                  .switchProfile(b, () async {
                    entered.complete();
                    await release.future;
                  })
                  .then<void>(
                    (_) {
                      switched = true;
                    },
                    onError: (Object error, StackTrace stack) {
                      switchFailure = (error, stack);
                      switched = true;
                    },
                  );
            });
            await h.until(
              'actual profile persistence entered',
              () => entered.isCompleted || switched,
            );
            if (!entered.isCompleted) {
              throw StateError(
                'Actual profile switch never reached held persistence',
              );
            }
            aBeforeB = _physical(path(a));
            await h.tap('old A confirmation while switch held', nameConfirm);
            await h.settle('old A dialog closed');
          } finally {
            if (!release.isCompleted) release.complete();
            if (switchReceipt != null) {
              try {
                await h.until('held switch actual receipt', () => switched);
                await h.action('join held switch', () => switchReceipt!);
              } on Object {
                h.uncertain = !switched;
                rethrow;
              }
            }
          }
          if (switchFailure case final failure?) {
            Error.throwWithStackTrace(failure.$1, failure.$2);
          }
          await unmount();
          await h.action('open B after actual transition', () => open(b));
          await mount(control.cards);
          final bQuery = 'nid:${control.notes.first}';
          expect(await actualMap(), {'Alpha': bQuery});
          await save('Fresh B', 'nid:${control.notes.last}');
          await waitMap({
            'Alpha': bQuery,
            'Fresh B': 'nid:${control.notes.last}',
          });
          await unmount();
          await h.action('close B fresh user operation', runtime.close);
          _assertOnlySavedFilters(bBefore, _physical(path(b)), core: core);
          expect(_media(media[b]!), bMedia);
          expect(_physical(path(a)), aBeforeB);
          expect(_media(media[a]!), aMedia);
          await h.action('return to A after B', () async {
            await runtime.switchProfile(a, () async {});
            await open(a);
          });
          await mount(source.cards);
          expect(await actualMap(), expectedA);
          await unmount();

          final replay = await h.real('actual one-use view receipt', () async {
            final snapshot = await controller.load();
            final admission = controller.captureSavedSearches(snapshot)!;
            final view = await admission.read(admission.isCurrent);
            final initial = await view.add(
              BrowserSavedSearch(name: 'Renamed', query: q2),
              admission.isCurrent,
            );
            var refused = false;
            try {
              await view.add(
                BrowserSavedSearch(name: 'Replayed', query: q1),
                admission.isCurrent,
              );
            } on StateError {
              refused = true;
            }
            return (
              changed: initial.$1,
              refused: refused,
              values: _values(await controller.loadSavedSearches()),
            );
          });
          expect(replay.changed, isFalse);
          expect(replay.refused, isTrue);
          expect(replay.values, expectedA);

          if (!core) {
            // The actual storage mutation lock, not just the runtime queue,
            // must serialize compare/write against an already queued writer.
            final result = await h.real(
              'real queued SQLite savedFilters writer',
              () async {
                final storage = runtime.storage!;
                final before = storage.readBrowserSavedSearchConfig();
                final firstValues = {
                  ...before.values,
                  'Held writer': q1,
                  '\uFEFF encoded name': q1,
                };
                final entered = Completer<void>();
                final release = Completer<void>();
                flushEntered = entered;
                releaseFlush = release;
                final first = storage.compareAndWriteBrowserSavedSearchConfig(
                  before,
                  firstValues,
                  isCurrent: () => true,
                );
                BrowserSavedSearchConfigWrite? firstOutcome;
                (Object, StackTrace)? firstFailure;
                final firstReceipt = first.then<void>(
                  (outcome) {
                    firstOutcome = outcome;
                  },
                  onError: (Object error, StackTrace stack) {
                    firstFailure = (error, stack);
                  },
                );
                try {
                  await Future.any<void>([entered.future, firstReceipt]);
                  if (!entered.isCompleted) {
                    if (firstFailure case final error?) {
                      Error.throwWithStackTrace(error.$1, error.$2);
                    }
                    throw StateError('Actual config flush was not held');
                  }
                  final during = storage.readBrowserSavedSearchConfig();
                  final intended = {...during.values, 'Competing writer': q2};
                  final writer = storage.writeCollectionConfig(
                    'savedFilters',
                    intended,
                  );
                  final stale = storage.compareAndWriteBrowserSavedSearchConfig(
                    during,
                    {...during.values, 'Must not appear': q1},
                    isCurrent: () => true,
                  );
                  final queued = Future.wait<Object?>([
                    writer.then((_) => true),
                    stale,
                  ]);
                  release.complete();
                  final joined = await Future.wait<Object?>([
                    firstReceipt.then((_) => true),
                    queued,
                  ]);
                  final outcomes = joined[1] as List<Object?>;
                  if (firstFailure case final error?) {
                    Error.throwWithStackTrace(error.$1, error.$2);
                  }
                  final rejected = outcomes[1] as BrowserSavedSearchConfigWrite;
                  return (
                    first: firstOutcome!,
                    rejected: rejected,
                    actual: storage.readBrowserSavedSearchConfig().values,
                    intended: intended,
                  );
                } finally {
                  if (!release.isCompleted) release.complete();
                  await firstReceipt;
                  flushEntered = null;
                  releaseFlush = null;
                }
              },
            );
            expect(result.first, BrowserSavedSearchConfigWrite.written);
            expect(result.rejected, BrowserSavedSearchConfigWrite.stale);
            expect(result.actual, result.intended);
            expect(result.actual['\uFEFF encoded name'], q1);
            expect(result.actual, isNot(contains('Must not appear')));

            // Physical malformed BLOBs are never normalized/repaired by a
            // named-search read or attempted Save. The fixture restores its
            // exact prior row; no production recovery write is involved.
            final malformed = await h.real(
              'actual strict BLOB cases',
              () async {
                final db = activeDb!;
                final original = Map<String, Object?>.of(
                  db
                      .select("SELECT * FROM config WHERE key = 'savedFilters'")
                      .single,
                );
                final failures = <bool>[];
                final legitimate = utf8.encode(
                  r' { "\u0041" : "line\nvalue", "Case" : "\u2603" } ',
                );
                db.execute(
                  "UPDATE config SET val = ? WHERE key = 'savedFilters'",
                  [Uint8List.fromList(legitimate)],
                );
                final validRead = _values(await controller.loadSavedSearches());
                final readRaw = db
                    .select(
                      "SELECT hex(val) FROM config WHERE key='savedFilters'",
                    )
                    .single
                    .values
                    .single;
                final expectedHex = legitimate
                    .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
                    .join()
                    .toUpperCase();
                failures.add(
                  validRead['A'] == 'line\nvalue' &&
                      validRead['Case'] == '☃' &&
                      validRead.length == 2 &&
                      readRaw == expectedHex,
                );
                for (final raw in <List<int>>[
                  utf8.encode('null'),
                  utf8.encode('[]'),
                  utf8.encode('{"name":3}'),
                  utf8.encode('{"A":"one","\\u0041":"two"}'),
                  [0xef, 0xbb, 0xbf, ...utf8.encode('{}')],
                  [0x7b, 0xff, 0x7d],
                ]) {
                  db.execute(
                    "UPDATE config SET val = ? WHERE key = 'savedFilters'",
                    [Uint8List.fromList(raw)],
                  );
                  final before = db
                      .select(
                        "SELECT hex(val), usn, mtime_secs FROM config WHERE key='savedFilters'",
                      )
                      .single
                      .values
                      .toList();
                  var refused = false;
                  try {
                    await controller.addSavedSearch(
                      BrowserSavedSearch(name: 'Should not write', query: q1),
                    );
                  } on FormatException {
                    refused = true;
                  }
                  final after = db
                      .select(
                        "SELECT hex(val), usn, mtime_secs FROM config WHERE key='savedFilters'",
                      )
                      .single
                      .values
                      .toList();
                  failures.add(
                    refused && jsonEncode(before) == jsonEncode(after),
                  );
                }
                db.execute(
                  "UPDATE config SET val=?,usn=?,mtime_secs=? WHERE key='savedFilters'",
                  [original['val'], original['usn'], original['mtime_secs']],
                );
                return failures;
              },
            );
            expect(malformed, everyElement(isTrue));
            expect(malformed, hasLength(7));
          } else {
            final malformed = await h.real(
              'actual Core parsed invalid savedFilters values',
              () async {
                final services = CoreCollectionServices(
                  runtime.runCoreServiceMethod,
                );
                final trace = runtime.coreBackend! as _SavedFilterTrace;
                final original = _values(await controller.loadSavedSearches());
                final results = <bool>[];
                for (final invalid in [
                  null,
                  <Object>[],
                  {'entry': 7},
                ]) {
                  await services.setConfigJsonNoUndo(
                    'savedFilters',
                    utf8.encode(jsonEncode(invalid)),
                  );
                  final before = jsonDecode(
                    utf8.decode((await services.getAllConfig()).json),
                  ) as Map;
                  final writesBefore = trace.writes;
                  var refused = false;
                  try {
                    await controller.addSavedSearch(
                      BrowserSavedSearch(name: 'Should not write', query: q1),
                    );
                  } on FormatException {
                    refused = true;
                  }
                  final after = jsonDecode(
                    utf8.decode((await services.getAllConfig()).json),
                  ) as Map;
                  results.add(
                    before.containsKey('savedFilters') &&
                        jsonEncode(before['savedFilters']) ==
                            jsonEncode(after['savedFilters']) &&
                        refused &&
                        writesBefore == trace.writes,
                  );
                }
                await services.setConfigJsonNoUndo(
                  'savedFilters',
                  utf8.encode(jsonEncode(original)),
                );
                return results;
              },
            );
            expect(malformed, [true, true, true]);
          }

          await h.action('final close A', runtime.close);
          final afterAll = _physical(path(a));
          final finalConfig = afterAll['config']!
              .map((row) => jsonDecode(row) as Map<String, Object?>)
              .singleWhere(_isSavedFilters);
          final finalValues = jsonDecode(
            utf8.decode(List<int>.from(_column(finalConfig, 'val') as List)),
          ) as Map;
          expect(finalValues['Unconfirmed'], q1);
          expect(finalValues.containsKey('Old profile A'), isFalse);
          expect(finalValues.containsKey('Old same-profile'), isFalse);
          expect(finalValues.containsKey('Old refreshed view'), isFalse);
          expect(finalValues['Fresh snapshot'], q1);
          expect(finalValues['After readback'], q2);
          expect(finalValues['Old epoch uncertainty'], q1);
          expect(finalValues['Fresh epoch'], q2);
          expect(finalValues.containsKey('Old consuming export'), isFalse);
          expect(finalValues.containsKey('Must not appear'), isFalse);
          _assertOnlySavedFilters(
            core ? corePostExport! : aBefore,
            afterAll,
            core: core,
          );
          expect(_media(media[a]!), aMedia);
          expect(tester.takeException(), isNull);
        } finally {
          if (releaseFlush case final release?) {
            if (!release.isCompleted) release.complete();
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          try {
            if (initialized && !h.uncertain) {
              await h.action('cleanup close', runtime.close);
              root.deleteSync(recursive: true);
            }
          } finally {
            SharedPreferencesAsyncPlatform.instance = previous;
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }
}
