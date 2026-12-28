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
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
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
