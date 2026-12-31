/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show DirectoryCollectionMediaStorage;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

Map<String, List<String>> _coldRows(String path) {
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

Map<String, List<int>> _media(Directory path) => {
  for (final entry in path.listSync().whereType<File>())
    entry.uri.pathSegments.last: entry.readAsBytesSync(),
};

Iterable<DeckPickerDeck> _flatten(Iterable<DeckPickerDeck> decks) sync* {
  for (final deck in decks) {
    yield deck;
    yield* _flatten(deck.children);
  }
}

void main() {
  _collapseRegressionTests();
  _collapseAdditionalTests();
  for (final nativeCore in [false, true]) {
    testWidgets(
      'actual ${nativeCore ? 'native Core' : 'SQLite'} Deck Picker search restores persisted collapsed paths on Clear, Close and reopen',
      (tester) async {
        final directory = Directory.systemTemp.createTempSync(
          'anki-deck-search-',
        );
        final media = Directory('${directory.path}/media')..createSync();
        final path = '${directory.path}/collection.anki2';
        final otherProfile = ProfileId('actual-search-other');
        final otherPath = '${directory.path}/other.anki2';
        final otherMedia = Directory('${directory.path}/other-media')
          ..createSync();
        final profile = ProfileId(
          'actual-search-${nativeCore ? 'core' : 'sqlite'}',
        );
        final previousPrefs = SharedPreferencesAsyncPlatform.instance;
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1100, 900);
        final semantics = tester.ensureSemantics();
        final runtime = nativeCore
            ? CollectionRuntime(
                locationForProfile: (_) async => path,
                coreOwnsCollection: true,
                createCoreBackend: (_) => NativeCoreBackendTransport.open(
                  initRequest: BackendInit().writeToBuffer(),
                ),
                openCoreCollectionForProfile: (_, backend, location) =>
                    backend.openCollection(
                      collectionPath: location,
                      mediaFolderPath: media.path,
                      mediaDbPath: '${directory.path}/media.db',
                    ),
              )
            : CollectionRuntime(
                locationForProfile: (selected) async =>
                    selected == otherProfile ? otherPath : path,
                createDriverForProfile: (selected) async =>
                    CollectionSqliteDriver(
                      openDatabase: (location) => sqlite3.open(location),
                      mediaStorage: DirectoryCollectionMediaStorage(
                        selected == otherProfile ? otherMedia : media,
                      ),
                    ),
              );
        final repository = CollectionDeckPickerRepository(runtime);
        Future<void> open([ProfileId? requested]) async {
          final selected = requested ?? profile;
          if (nativeCore) {
            await runtime.openCore(selected);
          } else {
            await runtime.openOrCreate(
              selected,
              callbacks: (storage) =>
                  appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
            );
          }
        }

        var uncertain = false;
        final unconfirmed = <Object>{};
        Future<T> native<T extends Object>(
          String stage,
          Future<T> Function() work,
        ) async {
          final token = Object();
          unconfirmed.add(token);
          const limit = Duration(seconds: 30);
          final elapsed = Stopwatch()..start();
          Future<void>? receipt;
          T? result;
          (Object, StackTrace)? failure;
          var settled = false;
          void markSettled() {
            settled = true;
            unconfirmed.remove(token);
          }

          final admitted = await tester.runAsync(() async {
            receipt = Future<T>.sync(work).then<void>(
              (value) {
                result = value;
                markSettled();
              },
              onError: (Object error, StackTrace stack) {
                failure = (error, stack);
                markSettled();
              },
            );
            return true;
          });
          if (admitted != true) {
            uncertain = true;
            throw tester.takeException() ??
                StateError('Deck search stage admission incomplete: $stage');
          }
          // A real collection queue may wait for an already admitted widget
          // callback whose completion belongs to the Flutter fake zone.
          // Pump both zones while the handled receipt is outstanding.
          while (!settled && elapsed.elapsed < limit) {
            await tester.pump(const Duration(milliseconds: 32));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 16)),
            );
          }
          if (!settled) {
            uncertain = true;
            // The deadline does not cancel a native action. Keep its token
            // outstanding until actual settlement and preserve the files.
            throw TimeoutException('Deck search fixture: $stage');
          }
          final remaining = limit - elapsed.elapsed;
          final joined = await tester.runAsync(() async {
            await receipt!.timeout(
              remaining.isNegative ? Duration.zero : remaining,
            );
            return true;
          });
          if (joined != true) {
            uncertain = true;
            throw tester.takeException() ?? StateError('No receipt: $stage');
          }
          if (failure case final error?) {
            Error.throwWithStackTrace(error.$1, error.$2);
          }
          return result!;
        }

        Future<void> until(String stage, bool Function() ready) async {
          for (var frame = 0; frame < 180 && !ready(); frame++) {
            final ticked = await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 20));
              return true;
            });
            if (ticked != true) {
              uncertain = true;
              throw tester.takeException() ??
                  StateError('Incomplete frame: $stage');
            }
            await tester.pump(const Duration(milliseconds: 20));
          }
          if (!ready()) {
            uncertain = true;
            fail('Incomplete Deck Picker stage: $stage');
          }
        }

        final strings = AppLocalizationsEn();
        final search = find.byKey(const ValueKey('deck-picker-search'));
        Finder field() => find.byType(TextField);
        Finder row(Int64 id) => find.byKey(ValueKey('deck-row-${id.toInt()}'));
        List<String> mountedRowKeys() => tester
            .widgetList<Semantics>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Semantics &&
                    widget.key is ValueKey<String> &&
                    (widget.key! as ValueKey<String>).value.startsWith(
                      'deck-row-',
                    ),
              ),
            )
            .map((widget) => (widget.key! as ValueKey<String>).value)
            .toList();

        late Map<String, Int64> ids;
        late Map<String, bool> collapsedBefore;
        Future<Map<String, DeckPickerDeck>> actualDecks() async => {
          for (final deck in _flatten(await repository.loadDecks()))
            deck.name: deck,
        };
        Map<String, bool> collapseMap(Map<String, DeckPickerDeck> decks) => {
          for (final entry in decks.entries) entry.key: entry.value.collapsed,
        };
        Map<String, Int64> idMap(Map<String, DeckPickerDeck> decks) => {
          for (final entry in decks.entries) entry.key: entry.value.exactId!,
        };
        Int64 id(String name) => ids[name]!;

        Future<void> tap(String stage, Finder finder) async {
          final visible = finder.hitTestable();
          await until(
            '$stage hit-testable',
            () => visible.evaluate().length == 1,
          );
          await tester.tap(visible);
          await tester.pump();
        }

        var preferencesOpened = 0;

        Future<void> mount(Size size) async {
          tester.view.physicalSize = size;
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: DeckPickerScreen(
                repository: repository,
                profileId: profile.value,
                onOpenPreferences: () => preferencesOpened++,
                onClose: () {},
              ),
            ),
          );
          await until(
            'real picker ready',
            () =>
                search.hitTestable().evaluate().length == 1 &&
                row(id('Alpha')).hitTestable().evaluate().length == 1 &&
                row(id('Beta')).hitTestable().evaluate().length == 1,
          );
          await tester.pumpAndSettle();
        }

        void assertCleared({required bool searchOpen}) {
          expect(row(id('Alpha')), findsOneWidget);
          expect(row(id('Alpha::Middle')), findsNothing);
          expect(row(id('Alpha::Middle::TargetÉcole')), findsNothing);
          expect(row(id('Alpha::Sibling')), findsNothing);
          expect(row(id('Beta')), findsOneWidget);
          expect(row(id('Beta::Branch')), findsOneWidget);
          expect(row(id('Beta::Branch::Hidden')), findsNothing);
          expect(
            find.byTooltip(strings.expandDeck('Alpha')).hitTestable(),
            findsOneWidget,
          );
          expect(
            find.byTooltip(strings.collapseDeck('Beta')).hitTestable(),
            findsOneWidget,
          );
          expect(
            find.byTooltip(strings.expandDeck('Branch')).hitTestable(),
            findsOneWidget,
          );
          if (searchOpen) {
            expect(field(), findsOneWidget);
            expect(tester.widget<TextField>(field()).controller!.text, isEmpty);
            expect(
              find.byTooltip(strings.closeSearch).hitTestable(),
              findsOneWidget,
            );
          } else {
            expect(field(), findsNothing);
            expect(
              find.byTooltip(strings.searchDecks).hitTestable(),
              findsOneWidget,
            );
          }
        }

        Future<void> openSearch() async {
          expect(
            tester.getSemantics(find.byTooltip(strings.searchDecks)).label,
            contains(strings.searchDecks),
          );
          await tap('open search button', search);
          await tester.pumpAndSettle();
          expect(field(), findsOneWidget);
          expect(tester.widget<TextField>(field()).focusNode!.hasFocus, isTrue);
          expect(tester.widget<TextField>(field()).controller!.text, isEmpty);
          expect(
            tester.getSemantics(find.byTooltip(strings.closeSearch)).label,
            contains(strings.closeSearch),
          );
        }

        Future<void> query(String text) async {
          await tester.enterText(field(), text);
          await tester.pumpAndSettle();
          expect(tester.widget<TextField>(field()).controller!.text, text);
          expect(tester.widget<TextField>(field()).focusNode!.hasFocus, isTrue);
        }

        void exactPath(List<String> names) {
          final expected = [
            for (final name in names) 'deck-row-${id(name).toInt()}',
          ];
          expect(mountedRowKeys(), expected);
          for (final name in names) {
            final finder = row(id(name));
            expect(finder.hitTestable(), findsOneWidget, reason: name);
            expect(
              tester.getSemantics(finder).label,
              contains(name.split('::').last),
            );
          }
          for (var i = 1; i < names.length; i++) {
            expect(
              tester.getTopLeft(row(id(names[i]))).dy,
              greaterThan(tester.getTopLeft(row(id(names[i - 1]))).dy),
            );
          }
        }

        void leafPath() {
          exactPath(['Alpha', 'Alpha::Middle', 'Alpha::Middle::TargetÉcole']);
          expect(row(id('Alpha::Sibling')), findsNothing);
          expect(row(id('Beta')), findsNothing);
          expect(row(id('Control09')), findsNothing);
          // The unmatched ancestor path ignores collapse, without controls.
          for (final name in ['Alpha', 'Middle', 'TargetÉcole']) {
            expect(find.byTooltip(strings.expandDeck(name)), findsNothing);
            expect(find.byTooltip(strings.collapseDeck(name)), findsNothing);
          }
          expect(
            tester.getTopLeft(find.text('Middle')).dx,
            greaterThan(tester.getTopLeft(find.text('Alpha')).dx),
          );
          expect(
            tester.getTopLeft(find.text('TargetÉcole')).dx,
            greaterThan(tester.getTopLeft(find.text('Middle')).dx),
          );
        }

        Future<void> fullSearch(Size size) async {
          await mount(size);
          assertCleared(searchOpen: false);
          if (size.width >= 1100) {
            for (final key in [
              'deck-picker-preferences',
              'deck-picker-statistics',
              'deck-picker-media-check',
              'deck-picker-empty-cards',
              if (repository.canSync) 'deck-picker-sync',
            ]) {
              expect(find.byKey(ValueKey(key)).hitTestable(), findsOneWidget);
            }
          }
          await openSearch();
          // The physical keyboard shortcut must not route away while the
          // real TextField owns focus; text is delivered through the test IME.
          await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
          await tester.pump();
          expect(field(), findsOneWidget);
          expect(tester.widget<TextField>(field()).focusNode!.hasFocus, isTrue);
          tester.testTextInput.enterText('Target');
          await tester.pumpAndSettle();
          leafPath();
          for (final text in [
            'TARGETÉCOLE',
            'targetécole',
            'Alpha Middle Target',
            'Middle::Target',
            'Alpha::Middle::Target',
          ]) {
            await query(text);
            leafPath();
          }
          for (final text in [
            'Midd::Target',
            'Alpha nonexistent',
            'NotADeckAtAll',
          ]) {
            await query(text);
            expect(find.text(strings.noDeckMatches), findsOneWidget);
            expect(mountedRowKeys(), isEmpty);
          }

          // Pinned DisplayDeckNode.kt addVisibleToList respects collapse when
          // the node itself matches; only unmatched ancestors are traversed
          // regardless of collapse. Matching nonleaf nodes retain controls.
          await query('Alpha');
          exactPath(['Alpha']);
          expect(
            find.byTooltip(strings.expandDeck('Alpha')).hitTestable(),
            findsOneWidget,
          );
          await query('Beta');
          exactPath(['Beta', 'Beta::Branch']);
          expect(
            find.byTooltip(strings.collapseDeck('Beta')).hitTestable(),
            findsOneWidget,
          );
          expect(
            find.byTooltip(strings.expandDeck('Branch')).hitTestable(),
            findsOneWidget,
          );
          expect(row(id('Beta::Branch::Hidden')), findsNothing);

          await query('Target');
          leafPath();
          expect(
            tester.getSemantics(find.byTooltip(strings.clearSearch)).label,
            contains(strings.clearSearch),
          );
          await tap('Clear search', find.byTooltip(strings.clearSearch));
          await tester.pumpAndSettle();
          assertCleared(searchOpen: true);

          await query('Target');
          leafPath();
          await tap(
            'refresh with active search',
            find.byTooltip(strings.refreshDecks),
          );
          await until(
            'real reloaded search',
            () =>
                row(id('Alpha::Middle::TargetÉcole'))
                    .hitTestable()
                    .evaluate()
                    .length ==
                1,
          );
          await tester.pumpAndSettle();
          leafPath();
          await tap('Close search', search);
          await tester.pumpAndSettle();
          assertCleared(searchOpen: false);
          await openSearch();
          assertCleared(searchOpen: true);
          await tap('Close empty search', search);
          await tester.pumpAndSettle();
          assertCleared(searchOpen: false);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }

        try {
          final seeded = await native('seed actual deck hierarchy', () async {
            await open();
            final openedProfile = runtime.openProfileId;
            for (final name in [
              'Alpha',
              'Alpha::Middle',
              'Alpha::Middle::TargetÉcole',
              'Alpha::Sibling',
              'Beta',
              'Beta::Branch',
              'Beta::Branch::Hidden',
              for (var index = 0; index < 12; index++)
                'Control${index.toString().padLeft(2, '0')}',
            ]) {
              await repository.createDeck(name);
            }
            final initial = await actualDecks();
            final initialIds = Map<String, Int64>.unmodifiable(idMap(initial));
            for (final name in [
              'Alpha',
              'Alpha::Middle',
              'Beta::Branch',
              'Beta',
            ]) {
              final desired = name != 'Beta';
              if (initial[name]!.collapsed != desired) {
                await repository.toggleDeckExpand(initialIds[name]!.toInt());
              }
            }
            final configured = await actualDecks();
            final configuredIds = Map<String, Int64>.unmodifiable(
              idMap(configured),
            );
            final configuredCollapse = Map<String, bool>.unmodifiable(
              collapseMap(configured),
            );
            File('${media.path}/search-control.bin')
                .writeAsBytesSync([0, 4, 17, 255]);
            await runtime.flushPendingWrites();
            await actualDecks(); // Prime real read paths before cold baseline.
            await runtime.close();
            return (
              profile: openedProfile,
              initialIds: initialIds,
              configuredIds: configuredIds,
              collapse: configuredCollapse,
            );
          });
          // The native receipt can settle while a guarded WidgetTester.pump
          // is still running. All matcher assertions belong to its caller.
          expect(seeded.profile, profile);
          ids = seeded.initialIds;
          expect(ids.length, greaterThan(10));
          expect(ids.values.toSet().length, ids.length);
          expect(
            ids.keys,
            containsAll([
              'Alpha',
              'Alpha::Middle',
              'Alpha::Middle::TargetÉcole',
              'Alpha::Sibling',
              'Beta',
              'Beta::Branch',
              'Beta::Branch::Hidden',
              for (var index = 0; index < 12; index++)
                'Control${index.toString().padLeft(2, '0')}',
            ]),
          );
          expect(seeded.configuredIds, ids);
          collapsedBefore = seeded.collapse;
          expect(collapsedBefore['Alpha'], isTrue);
          expect(collapsedBefore['Alpha::Middle'], isTrue);
          expect(collapsedBefore['Beta'], isFalse);
          expect(collapsedBefore['Beta::Branch'], isTrue);
          final before = _coldRows(path);
          final mediaBefore = _media(media);
          expect(mediaBefore['search-control.bin'], [0, 4, 17, 255]);
          expect(before['notes'], isEmpty);
          expect(before['cards'], isEmpty);
          expect(before['revlog'], isEmpty);
          final reopenedBaseline = await native(
            'cold reopen baseline',
            () async {
              await open();
              final actual = await actualDecks();
              return (
                profile: runtime.openProfileId,
                ids: Map<String, Int64>.unmodifiable(idMap(actual)),
                collapse: Map<String, bool>.unmodifiable(collapseMap(actual)),
              );
            },
          );
          expect(reopenedBaseline.profile, profile);
          expect(reopenedBaseline.ids, ids);
          expect(reopenedBaseline.collapse, collapsedBefore);

          await mount(const Size(320, 844));
          assertCleared(searchOpen: false);
          final compactMenu = find.byKey(
            const ValueKey('deck-picker-maintenance-menu'),
          );
          expect(compactMenu.hitTestable(), findsOneWidget);
          expect(tester.getSize(compactMenu).width, greaterThanOrEqualTo(48));
          expect(search.hitTestable(), findsOneWidget);
          expect(
            find.byTooltip(strings.refreshDecks).hitTestable(),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('deck-picker-statistics')),
            findsNothing,
          );
          await tap('compact overflow', compactMenu);
          await tester.pumpAndSettle();
          for (final key in [
            'deck-picker-preferences',
            'deck-picker-statistics',
            'deck-picker-media-check',
            'deck-picker-empty-cards',
            if (repository.canSync) 'deck-picker-sync',
          ]) {
            final item = find.byKey(ValueKey(key));
            expect(item.hitTestable(), findsOneWidget, reason: key);
            expect(tester.getSize(item).height, greaterThanOrEqualTo(48));
          }
          expect(
            find.text(strings.checkDatabase).hitTestable(),
            findsOneWidget,
          );
          if (!repository.canSync) {
            expect(
              find.text(strings.syncUnavailable).hitTestable(),
              findsOneWidget,
            );
          }
          final beforePreferences = preferencesOpened;
          await tap(
            'compact Preferences',
            find.byKey(const ValueKey('deck-picker-preferences')),
          );
          await tester.pumpAndSettle();
          expect(preferencesOpened, beforePreferences + 1);
          expect(
            find.byKey(const ValueKey('deck-picker-statistics')),
            findsNothing,
          );
          expect(tester.takeException(), isNull);
          await openSearch();
          expect(compactMenu, findsNothing);
          await query('Alpha');
          exactPath(['Alpha']);
          await tap('compact Clear', find.byTooltip(strings.clearSearch));
          await tester.pumpAndSettle();
          assertCleared(searchOpen: true);
          await tap('compact Close', search);
          await tester.pumpAndSettle();
          assertCleared(searchOpen: false);
          expect(compactMenu.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();

          await fullSearch(const Size(390, 844));
          await fullSearch(const Size(1100, 900));
          final afterLayouts = await native(
            'close after both actual widget layouts',
            () async {
              final actual = await actualDecks();
              final actualIds = Map<String, Int64>.unmodifiable(idMap(actual));
              final actualCollapse = Map<String, bool>.unmodifiable(
                collapseMap(actual),
              );
              await runtime.close();
              return (ids: actualIds, collapse: actualCollapse);
            },
          );
          expect(afterLayouts.ids, ids);
          expect(afterLayouts.collapse, collapsedBefore);
          expect(_coldRows(path), before);
          expect(_media(media), mediaBefore);

          final reopenedAfterSearch = await native(
            'cold reopen real state after search',
            () async {
              await open();
              final actual = await actualDecks();
              return (
                profile: runtime.openProfileId,
                ids: Map<String, Int64>.unmodifiable(idMap(actual)),
                collapse: Map<String, bool>.unmodifiable(collapseMap(actual)),
              );
            },
          );
          expect(reopenedAfterSearch.profile, profile);
          expect(reopenedAfterSearch.ids, ids);
          expect(reopenedAfterSearch.collapse, collapsedBefore);
          await mount(const Size(390, 844));
          assertCleared(searchOpen: false);
          await openSearch();
          await query('Target');
          leafPath();
          await tap(
            'Clear after cold reopen',
            find.byTooltip(strings.clearSearch),
          );
          await tester.pumpAndSettle();
          assertCleared(searchOpen: true);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
          await native('final close', () async {
            await runtime.close();
            return true;
          });
          expect(_coldRows(path), before);
          expect(_media(media), mediaBefore);
          expect(tester.takeException(), isNull);

          // Independent compact-menu admission regression, after preserving the
          // original search-only physical acceptance above.
          await native('open A for owner checks', () async {
            await open();
            return true;
          });
          await mount(const Size(320, 844));
          final menu = find.byKey(
            const ValueKey('deck-picker-maintenance-menu'),
          );
          final preference = find.byKey(
            const ValueKey('deck-picker-preferences'),
          );
          Future<void> showPreferencesMenu() async {
            await tap('open owner-bound compact menu', menu);
            await tester.pumpAndSettle();
            expect(preference.hitTestable(), findsOneWidget);
          }

          Future<void> choosePreferences({required bool accepts}) async {
            final count = preferencesOpened;
            await tap('choose actual Preferences item', preference);
            await tester.pumpAndSettle();
            expect(preference, findsNothing);
            expect(preferencesOpened, count + (accepts ? 1 : 0));
          }

          final oldSame = repository.captureCompactToolbarOwner(profile.value)!;
          final oldStorage = runtime.storage;
          final oldBackend = runtime.coreBackend;
          await showPreferencesMenu();
          await native('same-profile actual owner transition', () async {
            await runtime.switchProfile(profile, () async {});
            return true;
          });
          expect(runtime.openProfileId, profile);
          expect(identical(runtime.storage, oldStorage), isTrue);
          expect(identical(runtime.coreBackend, oldBackend), isTrue);
          expect(oldSame(), isFalse);
          expect(
            repository.captureCompactToolbarOwner(profile.value)!(),
            isTrue,
          );
          await choosePreferences(accepts: false);
          await showPreferencesMenu();
          await choosePreferences(accepts: true);

          if (nativeCore) {
            final oldExport = repository.captureCompactToolbarOwner(
              profile.value,
            )!;
            final epoch = runtime.coreAdvisoryEpoch;
            final lifecycle = runtime.pendingCollectionLifecycle;
            final backend = runtime.coreBackend;
            await showPreferencesMenu();
            final package = await native(
              'actual same-backend consuming collection export',
              () => CoreCollectionFlows(runtime)
                  .exportCollectionPackage(includeMedia: false, legacy: false),
            );
            expect(package, isNotEmpty);
            expect(runtime.openProfileId, profile);
            expect(identical(runtime.coreBackend, backend), isTrue);
            expect(
              identical(runtime.pendingCollectionLifecycle, lifecycle),
              isTrue,
            );
            expect(identical(runtime.coreAdvisoryEpoch, epoch), isFalse);
            expect(runtime.coreAdvisoryReady, isTrue);
            expect(oldExport(), isFalse);
            await choosePreferences(accepts: false);
            await showPreferencesMenu();
            await choosePreferences(accepts: true);
            await tester.pumpWidget(const SizedBox());
            await tester.pumpAndSettle();
            await native('close after actual export', () async {
              await runtime.close();
              return true;
            });
            final postExport = _coldRows(path);
            // A genuine Core export can update col/config metadata. Preserve
            // every other physical table and media, then establish the exact
            // post-export baseline for the subsequent read-only fresh menu.
            for (final table in before.keys.where(
              (name) => name != 'col' && name != 'config',
            )) {
              expect(postExport[table], before[table], reason: table);
            }
            expect(_media(media), mediaBefore);
            await native('reopen after actual export', () async {
              await open();
              return true;
            });
            await mount(const Size(320, 844));
            await showPreferencesMenu();
            await choosePreferences(accepts: true);
            await tester.pumpWidget(const SizedBox());
            await tester.pumpAndSettle();
            await native('close after fresh owner menu', () async {
              await runtime.close();
              return true;
            });
            expect(_coldRows(path), postExport);
            expect(_media(media), mediaBefore);
          } else {
            final oldA = repository.captureCompactToolbarOwner(profile.value)!;
            await showPreferencesMenu();
            await native('switch to independently stored B', () async {
              await runtime.switchProfile(otherProfile, () async {});
              await open(otherProfile);
              await repository.createDeck('Independent B');
              await runtime.close();
              return true;
            });
            final bRows = _coldRows(otherPath);
            final bMedia = _media(otherMedia);
            final bReady = await native('reopen B actual collection', () async {
              await open(otherProfile);
              final actual = await actualDecks();
              return (
                profile: runtime.openProfileId,
                names: List<String>.unmodifiable(actual.keys),
              );
            });
            expect(bReady.profile, otherProfile);
            expect(bReady.names, contains('Independent B'));
            expect(bReady.names, isNot(contains('Alpha')));
            expect(oldA(), isFalse);
            expect(
              repository.captureCompactToolbarOwner(profile.value),
              isNull,
            );
            await choosePreferences(accepts: false);
            await tester.pumpWidget(
              MaterialApp(
                locale: const Locale('en'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: DeckPickerScreen(
                  repository: repository,
                  profileId: otherProfile.value,
                  onOpenPreferences: () => preferencesOpened++,
                  onClose: () {},
                ),
              ),
            );
            await until(
              'fresh B menu and real deck',
              () =>
                  menu.hitTestable().evaluate().length == 1 &&
                  find.text('Independent B').hitTestable().evaluate().length ==
                      1,
            );
            await tester.pumpAndSettle();
            await showPreferencesMenu();
            await choosePreferences(accepts: true);
            await tester.pumpWidget(const SizedBox());
            await tester.pumpAndSettle();
            await native('close independent B', () async {
              await runtime.close();
              await runtime.switchProfile(profile, () async {});
              return true;
            });
            expect(_coldRows(otherPath), bRows);
            expect(_media(otherMedia), bMedia);
            expect(_coldRows(path), before);
            expect(_media(media), mediaBefore);
          }
          expect(tester.takeException(), isNull);
        } finally {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          try {
            if (!uncertain && unconfirmed.isEmpty) {
              await native('cleanup close', () async {
                await runtime.close();
                return true;
              });
              directory.deleteSync(recursive: true);
            }
          } finally {
            SharedPreferencesAsyncPlatform.instance = previousPrefs;
            semantics.dispose();
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }
}

final class _CollapseTrace implements CoreBackendTransport {
  _CollapseTrace(this.delegate, this.observe);
  final CoreBackendTransport delegate;
  final void Function(ProfileId, Object, (Int64, bool), bool) observe;
  ProfileId? owner;
  Object ownerHandle = Object();
  Set<Int64> targets = {};
  final reads = <String>[];
  final dispatches = <(Int64, bool)>[];
  final writes = <(Int64, bool)>[];
  Completer<void>? gate;
  bool held = false;
  bool loseNextSetResponse = false;
  int lostResponses = 0;

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List request, {
    bool allowConcurrent = false,
  }) async {
    final isDeck = serviceId == CoreCollectionServices.backendDecksServiceId;
    final activeOwner = owner;
    final activeHandle = ownerHandle;
    final isWrite = isDeck &&
        methodId == CoreCollectionServices.backendDeckSetCollapsedMethodId;
    if (isWrite) {
      final value = decks.SetDeckCollapsedRequest.fromBuffer(request);
      final event = (value.deckId, value.collapsed);
      dispatches.add(event);
      if (activeOwner != null) observe(activeOwner, activeHandle, event, false);
    }
    final response = await delegate.runServiceMethod(
      serviceId,
      methodId,
      request,
      allowConcurrent: allowConcurrent,
    );
    if (isWrite) {
      final value = decks.SetDeckCollapsedRequest.fromBuffer(request);
      if (value.scope != decks.SetDeckCollapsedRequest_Scope.REVIEWER) {
        throw StateError('unexpected non-reviewer collapse write');
      }
      final event = (value.deckId, value.collapsed);
      writes.add(event);
      if (activeOwner != null) observe(activeOwner, activeHandle, event, true);
      if (loseNextSetResponse) {
        loseNextSetResponse = false;
        lostResponses++;
        throw StateError('Actual Core collapse response lost');
      }
      return response;
    }
    if (!isDeck || targets.isEmpty) return response;
    if (methodId == CoreCollectionServices.backendDeckTreeMethodId) {
      void record(decks.DeckTreeNode node) {
        if (targets.contains(node.deckId)) {
          reads.add('tree:${node.deckId}:${node.collapsed}');
        }
        for (final child in node.children) {
          record(child);
        }
      }

      record(decks.DeckTreeNode.fromBuffer(response));
    } else if (methodId == CoreCollectionServices.backendDeckGetMethodId) {
      final id = decks.DeckId.fromBuffer(request).did;
      if (!targets.contains(id)) return response;
      final deck = decks.Deck.fromBuffer(response);
      if (deck.id != id) throw StateError('unexpected collapse read ID');
      reads.add('get:${deck.id}:${deck.common.studyCollapsed}');
    } else {
      return response;
    }
    final release = gate;
    if (release != null && !held) {
      held = true;
      await release.future;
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

final class _CollapseFixture {
  _CollapseFixture(this.core) {
    for (final id in [a, b]) {
      media(id).createSync(recursive: true);
      File('${media(id).path}/control.bin').writeAsBytesSync([0, 4, 17, 255]);
    }
    runtime = core
        ? CollectionRuntime(
            locationForProfile: (id) async => path(id),
            coreOwnsCollection: true,
            createCoreBackend: (_) async => _CollapseTrace(
              await NativeCoreBackendTransport.open(
                initRequest: BackendInit().writeToBuffer(),
              ),
              observeCore,
            ),
            openCoreCollectionForProfile: (id, backend, location) {
              (backend as _CollapseTrace)
                ..owner = id
                ..ownerHandle = Object();
              return backend.openCollection(
                  collectionPath: location,
                  mediaFolderPath: media(id).path,
                  mediaDbPath: '${root.path}/${id.value}/media.db',
                );
            },
          )
        : CollectionRuntime(
            locationForProfile: (id) async => path(id),
            createDriverForProfile: (id) async => CollectionSqliteDriver(
              openDatabase: (location) {
                final db = sqlite3.open(location);
                dbs[id] = db;
                installProbe(db, id);
                return db;
              },
              mediaStorage: DirectoryCollectionMediaStorage(media(id)),
              flush: () async {
                if (loseFlushOwner == id &&
                    observeWrites &&
                    events(id).length > loseFlushAfter) {
                  loseFlushOwner = null;
                  lostFlushes++;
                  throw StateError('Actual SQLite collapse flush response lost');
                }
                if (captureFlush && observedTargets.isNotEmpty &&
                    observedProfile == id &&
                    runtime.openProfileId == id && runtime.storage != null) {
                  final storage = runtime.storage!;
                  flushStates.add({
                    for (final id in observedTargets)
                      id: storage.decks.getDeck(id)!.common.studyCollapsed,
                  });
                }
              },
            ),
          );
    repository = CollectionDeckPickerRepository(runtime);
  }

  final bool core;
  final root = Directory.systemTemp.createTempSync('anki-collapse-actual-');
  final a = const ProfileId('collapse-a');
  final b = const ProfileId('collapse-b');
  late final CollectionRuntime runtime;
  late final CollectionDeckPickerRepository repository;
  final dbs = <ProfileId, Database>{};
  ProfileId? observedProfile;
  Set<Int64> observedTargets = {};
  bool observeWrites = false;
  bool captureFlush = false;
  ProfileId? loseFlushOwner;
  int loseFlushAfter = 0;
  int lostFlushes = 0;
  final byProfile = <ProfileId, List<(Int64, bool)>>{};
  final dispatchedByProfile = <ProfileId, List<(Int64, bool)>>{};
  final handleEvents = <(ProfileId, Object, (Int64, bool), bool)>[];
  int burstStart = 0;
  List<(Int64, bool)> events(ProfileId id) =>
      byProfile.putIfAbsent(id, () => []);
  List<(Int64, bool)> dispatches(ProfileId id) =>
      dispatchedByProfile.putIfAbsent(id, () => []);
  List<(Int64, bool)> get sqlWrites => events(observedProfile!).sublist(burstStart);
  void observeCore(ProfileId owner, Object handle, (Int64, bool) event, bool acknowledged) {
    if (!observeWrites) return;
    handleEvents.add((owner, handle, event, acknowledged));
    (acknowledged ? events(owner) : dispatches(owner)).add(event);
  }

  void installProbe(Database db, ProfileId owner, {bool register = true}) {
    // Every handle registers the observer before opening an existing profile;
    // the new empty seed receives the trigger after actual schema creation.
    if (register) {
      db.createFunction(
      functionName: 'collapse_probe_update',
      argumentCount: const AllowedArgumentCount(2),
      deterministic: false,
      directOnly: false,
      function: (arguments) {
        if (observeWrites) {
          final id = Int64.parseInt(arguments[0] as String);
          final common = decks.Deck_Common.fromBuffer(arguments[1] as Uint8List);
          handleEvents.add((owner, db, (id, common.studyCollapsed), true));
          events(owner).add((id, common.studyCollapsed));
          dispatches(owner).add((id, common.studyCollapsed));
        }
        return 0;
      },
      );
    }
    if (db.select("SELECT name FROM sqlite_master WHERE type='table' AND name='decks'").isNotEmpty) {
      db.execute('CREATE TEMP TRIGGER IF NOT EXISTS collapse_probe_update '
          'AFTER UPDATE ON main.decks BEGIN '
          'SELECT collapse_probe_update(CAST(new.id AS TEXT),new.common); END');
    }
  }
  final flushStates = <Map<Int64, bool>>[];
  String path(ProfileId id) => '${root.path}/${id.value}/collection.anki2';
  Directory media(ProfileId id) => Directory('${root.path}/${id.value}/media');
  _CollapseTrace get trace => runtime.coreBackend! as _CollapseTrace;
  int get writes => core ? trace.writes.length : sqlWrites.length;
  int totalWrites(ProfileId id) => events(id).length;

  Future<void> open(ProfileId id) async {
    if (core) {
      await runtime.openCore(id);
    } else {
      await runtime.openOrCreate(
        id,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      installProbe(dbs[id]!, id, register: false);
    }
  }

  Future<Map<String, DeckPickerDeck>> actual() async => {
    for (final deck in _flatten(await repository.loadDecks())) deck.name: deck,
  };

  Future<bool> state(Int64 id) async => core
      ? (await CoreCollectionServices(runtime.runCoreServiceMethod).getDeck(id))
            .common.studyCollapsed
      : runtime.storage!.decks.getDeck(id)!.common.studyCollapsed;

  void arm(Set<Int64> ids) {
    if (core) {
      trace
        ..targets = ids
        ..reads.clear()
        ..dispatches.clear()
        ..writes.clear()
        ..held = false;
    } else {
      observedTargets = ids;
      observedProfile = runtime.openProfileId!;
      captureFlush = true;
      burstStart = events(observedProfile!).length;
      flushStates.clear();
    }
  }

  void disarm() {
    if (core) {
      trace.targets = {};
    } else {
      captureFlush = false;
      observedTargets = {};
      observedProfile = null;
    }
  }

  void cloneClosed(ProfileId source, ProfileId target) {
    expect(runtime.openProfileId, isNull);
    expect(runtime.isOpenFor(source), isFalse);
    expect(runtime.isOpenFor(target), isFalse);
    final sourcePath = path(source);
    final targetPath = path(target);
    for (final suffix in ['', '-wal', '-shm']) {
      expect(
        File('$targetPath$suffix').existsSync(),
        isFalse,
        reason: 'new disposable clone has no prior database or sidecars',
      );
    }

    final before = _coldRows(path(source));
    final media = File(
      '${root.path}/${source.value}/media/control.bin',
    ).readAsBytesSync();

    // A genuinely closed SQLite connection can leave persistent sidecar
    // files. Do not discard a WAL or copy a main file with uncheckpointed
    // frames. This connection belongs only to the disposable fixture.
    final checkpointDb = sqlite3.open(sourcePath);
    try {
      registerUnicaseCollation(checkpointDb);
      checkpointDb.execute('PRAGMA busy_timeout = 0');
      expect(
        checkpointDb
            .select('PRAGMA locking_mode = EXCLUSIVE')
            .single
            .columnAt(0),
        'exclusive',
      );
      final journalMode = checkpointDb
          .select('PRAGMA journal_mode')
          .single
          .columnAt(0);
      final checkpoint = checkpointDb
          .select('PRAGMA wal_checkpoint(TRUNCATE)')
          .single;
      final busy = checkpoint.columnAt(0);
      final logFrames = checkpoint.columnAt(1);
      final copiedFrames = checkpoint.columnAt(2);
      expect(busy, 0, reason: 'actual checkpoint must not be busy');
      if (journalMode == 'wal') {
        expect(logFrames, isA<int>());
        expect(logFrames, greaterThanOrEqualTo(0));
        expect(copiedFrames, logFrames, reason: 'all WAL frames checkpointed');
      } else {
        expect(logFrames, -1, reason: 'non-WAL source has no WAL frames');
        expect(copiedFrames, -1);
      }
      debugPrint(
        'A01-03 cold clone: journal=$journalMode '
        'checkpoint=[$busy,$logFrames,$copiedFrames]',
      );
      // Independently obtain and release the real exclusive transaction on
      // the same connection; no data write is performed.
      checkpointDb.execute('BEGIN EXCLUSIVE');
      try {
        expect(checkpointDb.autocommit, isFalse);
      } finally {
        checkpointDb.execute('ROLLBACK');
      }
      expect(checkpointDb.autocommit, isTrue);
    } finally {
      checkpointDb.close();
    }

    void expectNoWalFrames() {
      final wal = File('$sourcePath-wal');
      final length = wal.existsSync() ? wal.lengthSync() : 0;
      expect(length, 0, reason: 'no actual WAL header/frames remain');
      debugPrint(
        'A01-03 closed source sidecars: WAL bytes=$length, '
        'SHM exists=${File('$sourcePath-shm').existsSync()}',
      );
    }
    expectNoWalFrames();
    expect(_coldRows(path(source)), before);
    expectNoWalFrames();
    expect(
      File(
        '${root.path}/${source.value}/media/control.bin',
      ).readAsBytesSync(),
      media,
    );

    // The fixture alone owns both paths. Source main bytes are now complete;
    // neither source sidecar is deleted or copied to the new target.
    expectNoWalFrames();
    final bytes = File(sourcePath).readAsBytesSync();
    expectNoWalFrames();
    File(sourcePath).copySync(targetPath);
    for (final suffix in ['-wal', '-shm']) {
      expect(File('$targetPath$suffix').existsSync(), isFalse);
    }
    expect(
      File(targetPath).readAsBytesSync(),
      bytes,
      reason: 'byte-identical physical fixture clones',
    );
    expect(_coldRows(path(target)), before);
    expect(
      File(
        '${root.path}/${target.value}/media/control.bin',
      ).readAsBytesSync(),
      media,
    );
    expect(_coldRows(path(source)), before);
    expectNoWalFrames();
  }
}

void _expectCollapseCold(
  Map<String, List<String>> before,
  Map<String, List<String>> after,
  Map<Int64, bool> changed,
) {
  expect(after.keys, before.keys);
  for (final table in before.keys.where((t) => t != 'decks' && t != 'col')) {
    expect(after[table], before[table], reason: table);
  }
  Map<Int64, Map<String, dynamic>> rows(List<String> input) => {
    for (final row in input.map((s) => jsonDecode(s) as Map<String, dynamic>))
      Int64.parseInt(row['id'].toString()): row,
  };
  final oldDecks = rows(before['decks']!);
  final newDecks = rows(after['decks']!);
  expect(newDecks.keys.toSet(), oldDecks.keys.toSet());
  for (final id in oldDecks.keys) {
    final oldRow = oldDecks[id]!;
    final newRow = newDecks[id]!;
    if (!changed.containsKey(id)) {
      expect(newRow, oldRow, reason: 'untouched physical deck $id');
      continue;
    }
    final oldCommon = decks.Deck_Common.fromBuffer(
      (oldRow['common'] as List).cast<int>(),
    );
    final newCommon = decks.Deck_Common.fromBuffer(
      (newRow['common'] as List).cast<int>(),
    );
    expect(newCommon.studyCollapsed, changed[id], reason: 'cold deck $id');
    expect(newCommon.browserCollapsed, oldCommon.browserCollapsed);
    oldCommon.clearStudyCollapsed();
    newCommon.clearStudyCollapsed();
    expect(newCommon.writeToBuffer(), oldCommon.writeToBuffer());
    expect(newRow['mtime_secs'], greaterThanOrEqualTo(oldRow['mtime_secs']));
    expect(newRow['usn'], -1);
    final expected = Map<String, dynamic>.of(oldRow)
      ..['common'] = newRow['common']
      ..['mtime_secs'] = newRow['mtime_secs']
      ..['usn'] = newRow['usn'];
    expect(newRow, expected, reason: 'only reviewer collapse and deck metadata');
  }
  final oldCol = jsonDecode(before['col']!.single) as Map<String, dynamic>;
  final newCol = jsonDecode(after['col']!.single) as Map<String, dynamic>;
  expect(newCol['mod'], greaterThanOrEqualTo(oldCol['mod']));
  expect(newCol, Map<String, dynamic>.of(oldCol)..['mod'] = newCol['mod']);
}

void _collapseRegressionTests() {
  for (final core in [false, true]) {
    for (final stale in [false, true]) {
      testWidgets(
        'A01-03 actual ${core ? 'native Core' : 'SQLite'} '
        '${stale ? 'queued collapse rejects replaced owner and ABA' : 'rapid collapse click parity and cold reload'}',
        (tester) async {
          final f = _CollapseFixture(core);
          final previousPrefs = SharedPreferencesAsyncPlatform.instance;
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.empty();
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(1100, 900);
          final semantics = tester.ensureSemantics();
          final pending = <Object>{};
          Completer<void>? release;
          (Object, StackTrace)? primary;
          final failures = <(Object, StackTrace)>[];

          Future<bool Function()> start(
            String stage,
            Future<void> Function() work,
          ) async {
            final token = Object();
            pending.add(token);
            var settled = false;
            final admitted = await tester.runAsync(() async {
              unawaited(
                Future<void>.sync(work).then<void>(
                  (_) {
                    settled = true;
                    pending.remove(token);
                  },
                  onError: (Object error, StackTrace stack) {
                    settled = true;
                    pending.remove(token);
                    failures.add((error, stack));
                  },
                ),
              );
              return true;
            });
            if (admitted != true) {
              throw tester.takeException() ??
                  StateError('A01-03 admission incomplete: $stage');
            }
            return () => settled;
          }

          Future<void> until(String stage, bool Function() ready) async {
            final clock = Stopwatch()..start();
            while (!ready() && clock.elapsed < const Duration(seconds: 30)) {
              await tester.pump(const Duration(milliseconds: 16));
              final tick = await tester.runAsync(() async {
                await Future<void>.delayed(const Duration(milliseconds: 10));
                return true;
              });
              if (tick != true) throw StateError('A01-03 tick failed: $stage');
            }
            if (!ready()) throw TimeoutException('A01-03 $stage');
            if (failures.isNotEmpty) {
              Error.throwWithStackTrace(failures.first.$1, failures.first.$2);
            }
          }

          Future<T> real<T>(String stage, Future<T> Function() work) async {
            late T value;
            final done = await start(stage, () async {
              value = await work();
            });
            await until(stage, done);
            return value;
          }

          final strings = AppLocalizationsEn();
          final observed = <String>[];
          final refreshes = <(ProfileId, int)>[];
          late Map<String, Int64> ids;
          Int64 id(String name) => ids[name]!;
          Finder row(String name) =>
              find.byKey(ValueKey('deck-row-${id(name).toInt()}'));
          Finder button(String name, bool collapsed) => find.byWidgetPredicate(
            (widget) => widget is IconButton &&
                widget.tooltip == (collapsed
                    ? strings.expandDeck(name)
                    : strings.collapseDeck(name)),
          ).hitTestable();
          bool ready(String name, bool collapsed) {
            final control = button(name, collapsed);
            return control.evaluate().length == 1 &&
                tester.widget<IconButton>(control).onPressed != null &&
                ModalRoute.of(tester.element(control))?.isCurrent == true;
          }

          Future<void> mount(ProfileId profile) async {
            await tester.pumpWidget(
              MaterialApp(
                locale: const Locale('en'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: DeckPickerScreen(
                  repository: f.repository,
                  profileId: profile.value,
                  onClose: () {},
                  onDeckDataChanged: () async {
                    refreshes.add((profile, f.totalWrites(profile)));
                  },
                ),
              ),
            );
            await until(
              'current visible parent and independent control',
              () => row('Parent').hitTestable().evaluate().length == 1 &&
                  row('Control').hitTestable().evaluate().length == 1 &&
                  (ready('Parent', true) || ready('Parent', false)),
            );
          }

          Future<bool Function()> hold(Set<Int64> targets) async {
            f.arm(targets);
            release = Completer<void>();
            final gate = release!;
            if (core) {
              f.trace.gate = gate;
              return () => true;
            }
            var locked = false;
            final storage = f.runtime.storage!;
            final done = await start('real SQLite external mutation lock', () {
              return storage.withStableMediaReferences(() async {
                locked = true;
                await gate.future;
              });
            });
            await until('actual SQLite external lock acquired', () => locked);
            return done;
          }

          void unlock() {
            final gate = release;
            if (gate != null && !gate.isCompleted) gate.complete();
          }

          Future<void> drain(ProfileId owner) async {
            await real('drain genuine current owner queue', () async {
              if (core) {
                await f.runtime.withCoreCollection((_, _) async {},
                    exclusive: true);
              } else {
                final storage = f.runtime.storage!;
                await f.runtime.withCapturedSqliteCollection(
                  owner, storage,
                  (actual) => actual.withStableMediaReferences(() async {}),
                );
              }
            });
            await tester.pump(const Duration(milliseconds: 16));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 10)),
            );
          }

          Future<void> tap(String name, bool collapsed) async {
            expect(ready(name, collapsed), isTrue, reason: 'admitted $name');
            await tester.tap(button(name, collapsed));
            observed.add(name);
            await tester.pump();
          }

          try {
            final seeded = await real('seed genuine hierarchy', () async {
              await f.open(f.a);
              for (final name in [
                'Parent', 'Parent::Middle', 'Parent::Middle::Leaf',
                'Control', 'Control::Child',
              ]) {
                await f.repository.createDeck(name);
              }
              final before = await f.actual();
              for (final name in ['Parent', 'Parent::Middle', 'Control']) {
                if (before[name]!.collapsed) {
                  await f.repository.toggleDeckExpand(before[name]!.id);
                }
              }
              final configured = await f.actual();
              await f.runtime.flushPendingWrites();
              await f.runtime.close();
              return {
                for (final item in configured.entries)
                  item.key: item.value.exactId!,
              };
            });
            ids = seeded;
            expect(ids.values.toSet().length, ids.length);
            final baseline = _coldRows(f.path(f.a));
            final media = _media(f.media(f.a));
            f.cloneClosed(f.a, f.b);
            final baselineB = _coldRows(f.path(f.b));
            expect(baselineB, baseline);
            f.observeWrites = true;
            await real('open actual A', () => f.open(f.a));
            await mount(f.a);
            expect(ready('Parent', false), isTrue);
            expect(ready('Control', false), isTrue);
            expect(row('Parent::Middle::Leaf').hitTestable(), findsOneWidget);
            final targets = {id('Parent'), id('Control')};

            if (!stale) {
              final defects = <String>[];
              final expectedFinal = {id('Parent'): false, id('Control'): false};
              for (final burst in [
                ['Parent'],
                ['Parent', 'Parent'],
                ['Parent', 'Parent', 'Parent'],
                ['Control', 'Parent', 'Control'],
              ]) {
                final initial = await real('read exact before burst', () async => {
                  for (final name in ['Parent', 'Control'])
                    name: await f.state(id(name)),
                });
                final refreshStart = refreshes.length;
                final writeStart = f.totalWrites(f.a);
                final holder = await hold(targets);
                final trace = core ? f.trace : null;
                observed.clear();
                await tap(burst.first, initial[burst.first]!);
                if (trace != null) {
                  await until('actual Core read held', () => trace.held);
                  expect(trace.dispatches, isEmpty);
                }
                for (final name in burst.skip(1)) {
                  await tap(name, initial[name]!);
                }
                expect(observed, burst);
                expect(f.writes, 0, reason: 'hold precedes all acknowledged writes');
                final expected = Map<String, bool>.of(initial);
                final expectedWrites = <(Int64, bool)>[];
                final expectedFlush = <Map<Int64, bool>>[];
                for (final name in burst) {
                  expected[name] = !expected[name]!;
                  expectedFinal[id(name)] = !expectedFinal[id(name)]!;
                  expectedWrites.add((id(name), expected[name]!));
                  expectedFlush.add({
                    for (final entry in expected.entries) id(entry.key): entry.value,
                  });
                }
                unlock();
                await until('actual held operation released', holder);
                await until('all individually admitted writes acknowledged',
                    () => f.writes >= burst.length);
                await until('real final refresh requested after acknowledged writes',
                    () => refreshes.skip(refreshStart).any((event) =>
                        event.$1 == f.a && event.$2 >= writeStart + burst.length));
                await drain(f.a);
                // The real write receipt does not substitute for a real view.
                final actual = await real('read true persisted owner state', () async => {
                  for (final name in ['Parent', 'Control'])
                    name: await f.state(id(name)),
                });
                await until('real refreshed visible controls',
                    () => ready('Parent', actual['Parent']!) &&
                        ready('Control', actual['Control']!));
                for (var i = 0; i < 2; i++) {
                  await tester.pump(const Duration(milliseconds: 16));
                  await tester.runAsync(
                    () => Future<void>.delayed(const Duration(milliseconds: 10)),
                  );
                }
                expect(find.byType(CircularProgressIndicator).hitTestable(), findsNothing);
                expect(ready('Parent', actual['Parent']!), isTrue);
                expect(ready('Control', actual['Control']!), isTrue);
                expect(row('Parent::Middle::Leaf').hitTestable(),
                    actual['Parent']! ? findsNothing : findsOneWidget);
                expect(row('Control::Child').hitTestable(),
                    actual['Control']! ? findsNothing : findsOneWidget);
                final writes = trace == null
                    ? f.flushStates.map((e) => Map<Int64, bool>.of(e)).toList()
                    : List<(Int64, bool)>.of(trace.writes);
                debugPrint('A01-03 actual burst=$burst initial=$initial '
                    'reads=${trace?.reads} dispatch=${trace?.dispatches} '
                    'writes=$writes actual=$actual expected=$expected');
                final exactSqlWrites = core ? null : List<(Int64, bool)>.of(f.sqlWrites);
                f.disarm();
                if (core) {
                  if (!_collapseEqual(trace!.dispatches, expectedWrites) ||
                      !_collapseEqual(trace.writes, expectedWrites)) {
                    defects.add('Core write order/state $burst: $writes expected $expectedWrites');
                  }
                } else if (!_collapseEqual(exactSqlWrites, expectedWrites) ||
                    !_collapseEqual(writes, expectedFlush)) {
                  defects.add('SQLite actual UPDATE order $exactSqlWrites; flush state '
                      '$burst: $writes expected $expectedWrites and $expectedFlush');
                }
                if (!_collapseEqual(actual, expected)) {
                  defects.add('real state lost click $burst: $actual expected $expected');
                }
              }
              await tester.pumpWidget(const SizedBox());
              await tester.pump();
              await real('close A after rapid taps', f.runtime.close);
              final cold = _coldRows(f.path(f.a));
              final expectedCold = Map<Int64, bool>.of(expectedFinal);
              // Do not conceal a real parity failure by choosing the observed
              // final state. Report all isolated burst traces before asserting.
              expect(defects, isEmpty, reason: 'A01-03 real click parity');
              _expectCollapseCold(baseline, cold, expectedCold);
              expect(_media(f.media(f.a)), media);
              await real('reopen A after rapid taps', () => f.open(f.a));
              await mount(f.a);
              expect(ready('Parent', expectedFinal[id('Parent')]!), isTrue);
              expect(ready('Control', expectedFinal[id('Control')]!), isTrue);
              await tester.pumpWidget(const SizedBox());
              await tester.pump();
              await real('close cold reopened A', f.runtime.close);
              expect(_coldRows(f.path(f.a)), cold);
              expect(_coldRows(f.path(f.b)), baselineB);
            } else {
              final defects = <String>[];
              void checkEqual(Object? actual, Object? expected, String stage) {
                if (!_collapseEqual(actual, expected)) {
                  defects.add('$stage: actual=$actual expected=$expected');
                }
              }

              final staleButton = tester.widget<IconButton>(button('Parent', false)).onPressed!;
              final oldOwner = f.repository.captureCompactToolbarOwner(f.a.value)!;
              final holder = await hold(targets);
              final trace = core ? f.trace : null;
              await tap('Parent', false);
              if (trace != null) {
                await until('old Core read held before dispatch', () => trace.held);
                expect(trace.dispatches, isEmpty);
              }
              await tap('Parent', false);
              expect(f.writes, 0);
              // Flush may run after the storage closes its connection;
              // retain the synchronous per-handle UPDATE observer but turn
              // off live row snapshots before requesting any lifecycle action.
              f.captureFlush = false;
              final switching = await start('actual lifecycle switch to B', () async {
                await f.runtime.switchProfile(f.b, () async {});
                await f.open(f.b);
              });
              await until('old owner invalidated before releasing queue', () => !oldOwner());
              unlock();
              await until('old lock released', holder);
              await until('physical B open', switching);
              expect(f.runtime.openProfileId, f.b);
              checkEqual(f.events(f.a).length, 0, 'old A acknowledged UPDATEs');
              checkEqual(f.dispatches(f.a).length, 0, 'old A actual dispatches');
              checkEqual(f.events(f.b).length, 0, 'B already written before mount');
              checkEqual(f.dispatches(f.b).length, 0, 'B dispatches before mount');
              await mount(f.b);
              final bBefore = await real('B state before captured callback', () => f.state(id('Parent')));
              await until('B reflects actual state', () => ready('Parent', bBefore));
              checkEqual(bBefore, false, 'B initial collapse');
              final newOwner = f.repository.captureCompactToolbarOwner(f.b.value)!;
              expect(newOwner(), isTrue);
              final bWritesBefore = f.events(f.b).length;
              final bDispatchesBefore = f.dispatches(f.b).length;
              staleButton(); // actual captured old widget callback, not a B tap
              await tester.pump();
              await real('drain real B reads after old callback', () => f.actual());
              await drain(f.b);
              final actualB = await real('B exact physical collapsed state', () => f.state(id('Parent')));
              await until('B visible after old callback', () => ready('Parent', actualB));
              checkEqual(f.events(f.b).length, bWritesBefore, 'stale B acknowledged writes');
              checkEqual(f.dispatches(f.b).length, bDispatchesBefore, 'stale B dispatches');
              checkEqual(actualB, false, 'B collapsed after stale callback');
              await real('close independent B', f.runtime.close);
              final coldB = _coldRows(f.path(f.b));
              final bMedia = _media(f.media(f.b));
              final oldColdA = _coldRows(f.path(f.a));
              await real('actual A same-ID ABA', () async {
                await f.runtime.switchProfile(f.a, () async {});
                await f.open(f.a);
              });
              await mount(f.a);
              expect(oldOwner(), isFalse);
              final aBefore = await real('A actual pre-callback state', () => f.state(id('Parent')));
              await until('A reflects actual state', () => ready('Parent', aBefore));
              checkEqual(aBefore, false, 'ABA initial collapse');
              final aWritesBefore = f.events(f.a).length;
              final aDispatchesBefore = f.dispatches(f.a).length;
              staleButton();
              await tester.pump();
              await real('drain actual ABA reads', () => f.actual());
              await drain(f.a);
              final actualA = await real('ABA exact physical state', () => f.state(id('Parent')));
              await until('A visible after old callback', () => ready('Parent', actualA));
              checkEqual(f.events(f.a).length, aWritesBefore, 'old A callback acknowledged writes');
              checkEqual(f.dispatches(f.a).length, aDispatchesBefore, 'old A callback dispatches');
              checkEqual(actualA, false, 'ABA collapsed after stale callback');
              await tester.pumpWidget(const SizedBox());
              await tester.pump();
              await real('close ABA A', f.runtime.close);
              final coldA = _coldRows(f.path(f.a));
              final aMedia = _media(f.media(f.a));
              debugPrint('A01-03 stale A dispatch=${f.dispatches(f.a)} '
                  'A writes=${f.events(f.a)} B dispatch=${f.dispatches(f.b)} '
                  'B writes=${f.events(f.b)} handles='
                  '${f.handleEvents.map((e) => (e.$1.value, identityHashCode(e.$2), e.$3, e.$4)).toList()} '
                  'defects=$defects');
              // Keep exact physical assertions even when earlier semantic
              // defects are present; report all independent stale stages.
              checkEqual(coldB, baselineB, 'B physical twelve tables');
              checkEqual(bMedia, media, 'B media');
              checkEqual(oldColdA, baseline, 'old A physical twelve tables');
              checkEqual(coldA, baseline, 'ABA A physical twelve tables');
              checkEqual(aMedia, media, 'ABA A media');
              checkEqual(f.events(f.a).length, 0, 'total A writes');
              checkEqual(f.dispatches(f.a).length, 0, 'total A dispatches');
              checkEqual(f.events(f.b).length, 0, 'total B writes');
              checkEqual(f.dispatches(f.b).length, 0, 'total B dispatches');
              expect(defects, isEmpty, reason: 'A01-03 all stale stages and raw evidence');
            }
            expect(tester.takeException(), isNull);
          } catch (error, stack) {
            primary = (error, stack);
            rethrow;
          } finally {
            unlock();
            f.captureFlush = false;
            try {
              await tester.pumpWidget(const SizedBox());
              await tester.pump();
              // A timeout is not cancellation. Preserve unresolved real
              // collections and the primary error rather than deleting them.
              if (pending.isEmpty) {
                await real('cleanup true close', f.runtime.close);
                expect(f.runtime.openProfileId, isNull);
                expect(f.runtime.isOpenFor(f.a), isFalse);
                expect(f.runtime.isOpenFor(f.b), isFalse);
                if (primary == null) f.root.deleteSync(recursive: true);
              }
            } catch (error, stack) {
              if (primary == null) {
                primary = (error, stack);
                rethrow;
              }
              debugPrint(
                'Secondary A01-03 fixture cleanup error: ${error.runtimeType}',
              );
            } finally {
              (Object, StackTrace)? resetFailure;
              void reset(String stage, void Function() action) {
                try {
                  action();
                } catch (error, stack) {
                  if (primary == null && resetFailure == null) {
                    resetFailure = (error, stack);
                  } else {
                    debugPrint(
                      'Secondary A01-03 reset $stage: ${error.runtimeType}',
                    );
                  }
                }
              }

              reset('preferences', () {
                SharedPreferencesAsyncPlatform.instance = previousPrefs;
              });
              reset('semantics', semantics.dispose);
              reset('physical size', tester.view.resetPhysicalSize);
              reset('pixel ratio', tester.view.resetDevicePixelRatio);
              if (resetFailure case final error?) {
                Error.throwWithStackTrace(error.$1, error.$2);
              }
            }
          }
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );
    }
  }
}

bool _collapseEqual(Object? actual, Object? expected) {
  if (actual is Map && expected is Map) {
    return actual.length == expected.length &&
        actual.keys.every((key) => expected.containsKey(key) &&
            _collapseEqual(actual[key], expected[key]));
  }
  if (actual is List && expected is List) {
    return actual.length == expected.length &&
        List.generate(actual.length, (i) => _collapseEqual(actual[i], expected[i]))
            .every((value) => value);
  }
  return actual == expected;
}

void _collapseAdditionalTests() {
  for (final core in [false, true]) {
    for (final routeAba in [false, true]) {
      testWidgets(
        'A01-03 actual ${core ? 'native Core' : 'SQLite'} '
        '${routeAba ? 'held tap and old callback after route push/pop' : 'lost mutation receipt is not replayed'}',
        (tester) async {
          final f = _CollapseFixture(core);
          final previous = SharedPreferencesAsyncPlatform.instance;
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.empty();
          final pending = <Object>{};
          final failures = <(Object, StackTrace)>[];
          (Object, StackTrace)? primary;
          Completer<void>? gate;
          late Int64 parent;
          late Int64 child;

          Future<void> until(String stage, bool Function() ready) async {
            final clock = Stopwatch()..start();
            while (!ready() && clock.elapsed < const Duration(seconds: 30)) {
              await tester.pump(const Duration(milliseconds: 16));
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 10)),
              );
            }
            if (!ready()) throw TimeoutException('A01-03 $stage');
            if (failures.isNotEmpty) {
              Error.throwWithStackTrace(failures.first.$1, failures.first.$2);
            }
          }

          Future<bool Function()> start(String stage, Future<void> Function() work) async {
            var done = false;
            final token = Object();
            pending.add(token);
            final admitted = await tester.runAsync(() async {
              unawaited(Future<void>.sync(work).then<void>(
                (_) {
                  done = true;
                  pending.remove(token);
                },
                onError: (Object error, StackTrace stack) {
                  failures.add((error, stack));
                  done = true;
                  pending.remove(token);
                },
              ));
              return true;
            });
            if (admitted != true) throw StateError('A01-03 admission: $stage');
            return () => done;
          }

          Future<T> real<T>(String stage, Future<T> Function() work) async {
            late T result;
            final done = await start(stage, () async {
              result = await work();
            });
            await until(stage, done);
            return result;
          }

          Future<void> drain() async {
            await real('actual same-owner queue drained', () async {
              if (core) {
                await f.runtime.withCoreCollection((_, _) async {}, exclusive: true);
              } else {
                final storage = f.runtime.storage!;
                await f.runtime.withCapturedSqliteCollection(
                  f.a, storage, (owner) => owner.withStableMediaReferences(() async {}),
                );
              }
            });
          }

          final strings = AppLocalizationsEn();
          Finder action(bool collapsed) => find.byWidgetPredicate(
            (w) => w is IconButton && w.tooltip ==
                (collapsed ? strings.expandDeck('Parent') : strings.collapseDeck('Parent')),
          ).hitTestable();
          bool ready(bool collapsed) =>
              action(collapsed).evaluate().length == 1 &&
              tester.widget<IconButton>(action(collapsed)).onPressed != null &&
              ModalRoute.of(tester.element(action(collapsed)))?.isCurrent == true;
          final refreshes = <int>[];
          final undoAtRefresh = <(int, bool)>[];
          Future<void> mount(bool collapsed) async {
            await tester.pumpWidget(MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: DeckPickerScreen(
                repository: f.repository,
                profileId: f.a.value,
                onClose: () {},
                onDeckDataChanged: () async {
                  refreshes.add(f.totalWrites(f.a));
                  undoAtRefresh.add((f.totalWrites(f.a), f.repository.canUndoCollectionOperation));
                },
              ),
            ));
            await until('current enabled original button', () => ready(collapsed));
          }

          try {
            final ids = await real('seed genuine parent and child', () async {
              await f.open(f.a);
              await f.repository.createDeck('Parent');
              await f.repository.createDeck('Parent::Child');
              final before = await f.actual();
              if (before['Parent']!.collapsed) {
                await f.repository.toggleDeckExpand(before['Parent']!.id);
              }
              await f.actual();
              await f.runtime.flushPendingWrites();
              await f.runtime.close();
              return (before['Parent']!.exactId!, before['Parent::Child']!.exactId!);
            });
            parent = ids.$1;
            child = ids.$2;
            final before = _coldRows(f.path(f.a));
            final mediaBefore = _media(f.media(f.a));
            f.observeWrites = true;
            await real('actual owner open', () => f.open(f.a));
            await mount(false);
            expect(find.byKey(ValueKey('deck-row-${child.toInt()}')), findsOneWidget);
            final ownerCurrent = f.repository.captureCompactToolbarOwner(f.a.value)!;
            final oldCallback = tester.widget<IconButton>(action(false)).onPressed!;
            final route = ModalRoute.of(tester.element(action(false)))!;

            if (routeAba) {
              f.arm({parent});
              f.captureFlush = false;
              gate = Completer<void>();
              final held = gate!;
              bool Function() holder = () => true;
              if (core) {
                f.trace.gate = held;
              } else {
                var locked = false;
                final storage = f.runtime.storage!;
                holder = await start('actual SQLite lock acquired', () =>
                    storage.withStableMediaReferences(() async {
                      locked = true;
                      await held.future;
                    }));
                await until('actual external mutation lock', () => locked);
              }
              await tester.tap(action(false));
              await tester.pump();
              if (core) await until('actual GetDeck held', () => f.trace.held);
              expect(ready(false), isTrue);
              await tester.tap(action(false));
              await tester.pump();
              expect(f.dispatches(f.a), isEmpty);

              final navigator = Navigator.of(tester.element(action(false)));
              var returned = false;
              final navigation = navigator.push<void>(MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  body: Center(
                    child: FilledButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Return to picker'),
                    ),
                  ),
                ),
              ));
              unawaited(navigation.then<void>(
                (_) { returned = true; },
                onError: (Object error, StackTrace stack) {
                  failures.add((error, stack));
                  returned = true;
                },
              ));
              final returnButton = find.text('Return to picker').hitTestable();
              await until('actual covered route', () =>
                  !route.isCurrent && returnButton.evaluate().length == 1);
              expect(ownerCurrent(), isTrue);
              expect(f.dispatches(f.a), isEmpty);
              await tester.tap(returnButton);
              await until('actual same route returned', () =>
                  returned && route.isCurrent && ready(false));
              await until('actual route animation dismissed', () =>
                  route.secondaryAnimation?.status == AnimationStatus.dismissed);
              await tester.pump(const Duration(milliseconds: 16));
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 10)),
              );
              await until('fresh actual callback rebound after route return', () =>
                  ready(false) &&
                  !identical(tester.widget<IconButton>(action(false)).onPressed,
                      oldCallback));
              // The owner is unchanged but its old route admission expired
              // while the physical operation was actually held.
              expect(ownerCurrent(), isTrue);
              held.complete();
              await until('real held operation released', holder);
              await drain();
              expect(f.dispatches(f.a), isEmpty, reason: 'held old route writes');
              expect(f.events(f.a), isEmpty);
              oldCallback();
              await tester.pump();
              await drain();
              expect(f.dispatches(f.a), isEmpty, reason: 'captured pre-push callback');
              expect(f.events(f.a), isEmpty);
              expect(await real('old route left actual state unchanged', () => f.state(parent)), isFalse);
              expect(ready(false), isTrue);
              // Fresh actual action on the returned route still works.
              f.disarm();
              expect(ready(false), isTrue);
              expect(
                identical(tester.widget<IconButton>(action(false)).onPressed,
                    oldCallback),
                isFalse,
              );
              await tester.tap(action(false));
            } else {
              if (core) {
                f.trace.loseNextSetResponse = true;
              } else {
                f.loseFlushOwner = f.a;
                f.loseFlushAfter = f.events(f.a).length;
              }
              await tester.tap(action(false));
            }
            await until('one actual mutation and genuine refresh', () =>
                f.events(f.a).length >= 1 &&
                refreshes.any((count) => count >= 1) && ready(true));
            await drain();
            expect(f.dispatches(f.a), [(parent, true)]);
            expect(f.events(f.a), [(parent, true)]);
            expect(ready(true), isTrue);
            expect(find.byKey(ValueKey('deck-row-${child.toInt()}')), findsNothing);
            if (!routeAba) {
              expect(core ? f.trace.lostResponses : f.lostFlushes, 1);
              if (core) {
                expect(undoAtRefresh.firstWhere((entry) => entry.$1 == 1).$2, isFalse,
                    reason: 'unknown Core write must invalidate old undo head before refresh');
              }
              expect(find.text(strings.deckActionFailed), findsOneWidget);
            }
            expect(await real('actual persisted collapse after one mutation', () => f.state(parent)), isTrue);
            await tester.pumpWidget(const SizedBox());
            await tester.pump();
            await real('actual cold close', f.runtime.close);
            final after = _coldRows(f.path(f.a));
            _expectCollapseCold(before, after, {parent: true});
            expect(_media(f.media(f.a)), mediaBefore);
            expect(f.dispatches(f.a), [(parent, true)]);
            expect(f.events(f.a), [(parent, true)]);
            expect(tester.takeException(), isNull);
            debugPrint('A01-03 actual ${routeAba ? 'route ABA' : 'lost receipt'} '
                'one genuine mutation / no replay ${core ? 'Core' : 'SQLite'}');
          } catch (error, stack) {
            primary = (error, stack);
            rethrow;
          } finally {
            if (gate != null && !gate!.isCompleted) gate!.complete();
            f.captureFlush = false;
            try {
              await tester.pumpWidget(const SizedBox());
              await tester.pump();
              if (pending.isEmpty) {
                await real('bounded fixture close', f.runtime.close);
                expect(f.runtime.openProfileId, isNull);
                if (primary == null) f.root.deleteSync(recursive: true);
              }
            } catch (error, stack) {
              if (primary == null) {
                primary = (error, stack);
                rethrow;
              }
              debugPrint('Secondary A01-03 cleanup: ${error.runtimeType}');
            } finally {
              try {
                SharedPreferencesAsyncPlatform.instance = previous;
              } catch (error) {
                if (primary == null) rethrow;
                debugPrint('Secondary A01-03 preferences reset: ${error.runtimeType}');
              }
            }
          }
        },
        timeout: const Timeout(Duration(minutes: 3)),
      );
    }
  }
}
