/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io' as io;
import 'dart:async';

import 'package:anki_app/app.dart';
import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as proto;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:flutter_test/flutter_test.dart';
import 'package:fixnum/fixnum.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart';

void main() {
  late io.Directory directory;
  late CollectionRuntime runtime;
  late sqlite.Database ownedDatabase;
  late SharedPreferencesAsync preferences;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = SharedPreferencesAsync();
    directory = await io.Directory.systemTemp.createTemp('anki-browser-prefs-');
    runtime = CollectionRuntime(
      locationForProfile: (_) async => '${directory.path}/collection.anki2',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (path) => ownedDatabase = sqlite.sqlite3.open(path),
      ),
    );
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
  });

  tearDown(() async {
    await runtime.close();
    SharedPreferencesAsyncPlatform.instance = null;
    await directory.delete(recursive: true);
  });

  test(
    'browser launch and remembered decks preserve exact IDs independently',
    () async {
      final storage = runtime.storage!;
      final wideDeckId = Int64.parseInt('9007199254740995');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'Wide browser deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final currentDeckId = storage.currentDeckId;
      final first = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await first.initializeBrowser(launchDeckId: wideDeckId);
      await first.load();

      expect(await first.loadSelectedBrowserDeck(), wideDeckId);
      expect(
        await preferences.getString('anki.browser.lastDeckId'),
        '9007199254740995',
      );
      expect(storage.currentDeckId, currentDeckId);

      final reopened = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await reopened.initializeBrowser(launchDeckId: null);
      await reopened.load();

      expect(await reopened.loadSelectedBrowserDeck(), wideDeckId);
      expect(storage.currentDeckId, currentDeckId);

      await reopened.selectBrowserDeck(null);
      expect(await preferences.getString('anki.browser.lastDeckId'), '-1');
      final allDecksReopened = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await allDecksReopened.initializeBrowser(launchDeckId: null);
      await allDecksReopened.load();
      expect(await allDecksReopened.loadSelectedBrowserDeck(), isNull);
      expect(storage.currentDeckId, currentDeckId);
    },
  );

  test(
    'invalid launch deck is consumed and falls back to remembered deck',
    () async {
      final storage = runtime.storage!;
      final rememberedDeckId = Int64(2);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: rememberedDeckId,
          name: 'Remembered browser deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      await preferences.setString('anki.browser.lastDeckId', '2');
      final currentDeckId = storage.currentDeckId;
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.initializeBrowser(launchDeckId: Int64(987654321));
      await controller.load();

      expect(await controller.loadSelectedBrowserDeck(), rememberedDeckId);
      expect(storage.currentDeckId, currentDeckId);

      await preferences.setString(
        'anki.browser.lastDeckId',
        '999999999999999999999999999999999999',
      );
      final malformedPreference = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await malformedPreference.initializeBrowser(launchDeckId: null);
      await malformedPreference.load();
      expect(
        await malformedPreference.loadSelectedBrowserDeck(),
        currentDeckId,
      );
    },
  );

  test(
    'browser deck changes persist before search and retain other filters',
    () async {
      final storage = runtime.storage!;
      final wideDeckId = Int64.parseInt('9007199254740995');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: wideDeckId,
          name: 'Wide selection deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      final currentDeckId = storage.currentDeckId;
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      await controller.searchRequest(
        const BrowserSearchRequest(
          query: 'tag:preserved',
          filters: BrowserSearchFilters(
            flags: [3],
            tags: ['preserved'],
            cardStateCodes: [1],
          ),
        ),
      );

      await controller.selectBrowserDeck(wideDeckId);

      expect(
        await preferences.getString('anki.browser.lastDeckId'),
        '9007199254740995',
      );
      expect(await controller.loadSelectedBrowserDeck(), wideDeckId);
      expect(storage.currentDeckId, currentDeckId);
    },
  );

  test('active column order persists when a new controller loads', () async {
    final first = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await first.saveColumns([BrowserColumn.tags, BrowserColumn.deck]);
    expect((await first.load()).columns.map((column) => column.type), [
      BrowserColumn.tags,
      BrowserColumn.deck,
    ]);

    final reopened = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    expect((await reopened.load()).columns.map((column) => column.type), [
      BrowserColumn.tags,
      BrowserColumn.deck,
    ]);
  });

  test(
    'structured searches persist and restore history across controllers',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      final filterOptions = await controller.loadSearchFilterOptions();
      expect(filterOptions.decks.map((deck) => deck.name), contains('Default'));
      expect(
        filterOptions.noteTypes.map((noteType) => noteType.name),
        containsAll([
          'Basic',
          'Basic (and reversed card)',
          'Basic (optional reversed card)',
          'Basic (type answer)',
          'Cloze',
          'Image Occlusion',
        ]),
        reason: 'unused note types remain available as filter choices',
      );
      const request = BrowserSearchRequest(
        query: '  tag:biology  ',
        filters: BrowserSearchFilters(
          flags: [1],
          tags: ['biology'],
          cardStateCodes: [4],
        ),
      );
      await controller.searchRequest(request);

      final historyEntry = (await controller.loadSearchHistory()).single;
      expect(historyEntry, request.toHistoryEntry());

      final reopened = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      expect(await reopened.loadSearchHistory(), [historyEntry]);
      final restored = await reopened.restoreSearchHistoryEntry(historyEntry);
      expect(restored.query, 'tag:biology');
      expect(restored.filters.flags, [1]);
      expect(restored.filters.tags, ['biology']);
      expect(restored.filters.cardStateCodes, [4]);

      await reopened.removeSearchHistoryEntry(historyEntry);
      expect(await reopened.loadSearchHistory(), isEmpty);
      await reopened.searchRequest(request);
      await reopened.clearSearchHistory();
      expect(await reopened.loadSearchHistory(), isEmpty);
    },
  );

  test(
    'restoring history projects its first deck without changing last deck',
    () async {
      final storage = runtime.storage!;
      final secondDeckId = Int64(2);
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: secondDeckId,
          name: 'Second history deck',
          kind: NormalDeckKind(deck_proto.Deck_Normal(configId: Int64.ONE)),
        ),
      );
      await preferences.setString('anki.browser.lastDeckId', '2');
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.initializeBrowser(launchDeckId: null);
      await controller.load();

      final restored = await controller.restoreSearchHistoryEntry(
        BrowserSearchHistoryEntry(
          query: 'tag:history',
          deckIds: [BigInt.one, BigInt.two],
        ),
      );

      expect(restored.filters.decks.map((deck) => deck.id), [
        BigInt.one,
        BigInt.two,
      ]);
      expect(await controller.loadSelectedBrowserDeck(), Int64.ONE);
      expect(await controller.loadSelectedBrowserDeckName(), 'Default');
      expect(await preferences.getString('anki.browser.lastDeckId'), '2');
    },
  );

  test(
    'history display resolves current names and preserves filter order',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final storage = runtime.storage!;
      final originalDeck = storage.decks.getDeck(Int64.ONE)!;
      final noteTypeId = (await storage.getAllNotetypeIds()).first.value;
      // These history IDs outlive the names that were current when saved.
      final entries = <BrowserSearchHistoryEntry>[
        const BrowserSearchHistoryEntry(query: '  tag:query  '),
        const BrowserSearchHistoryEntry(query: '  (  '),
        const BrowserSearchHistoryEntry(query: '  broken OR  ', deckIds: [999]),
      ];
      entries.insert(
        1,
        BrowserSearchHistoryEntry(
          query: '',
          deckIds: [
            BigInt.parse(originalDeck.id.toString()),
            BigInt.parse(originalDeck.id.toString()),
          ],
          flags: [1, 1, 3],
          tags: ['cell', 'cell', 'biology'],
          noteTypeIds: [
            BigInt.parse(noteTypeId.toString()),
            BigInt.parse(noteTypeId.toString()),
          ],
          cardStateCodes: [0, 0, 4],
        ),
      );
      storage.decks.updateDeck(
        Deck(
          id: originalDeck.id,
          name: 'Renamed Default',
          mtimeSecs: originalDeck.mtimeSecs,
          usn: -1,
          common: originalDeck.common,
          kind: originalDeck.kind,
        ),
      );
      await storage.executeBatch(
        "UPDATE notetypes SET name = 'Renamed Basic' WHERE id = $noteTypeId",
      );
      final display = await controller.loadSearchHistoryDisplayItems(entries);

      expect(display, hasLength(4));
      expect(display[0].searchString, 'tag:query');
      expect(display[0].includesStructuredFilters, isFalse);
      expect(display[1].searchString, contains('Renamed Default'));
      expect(display[1].searchString, contains('flag:1'));
      expect(display[1].searchString, contains('tag:cell'));
      expect(display[1].searchString, contains('Renamed Basic'));
      expect(display[1].searchString, contains('is:new'));
      expect(
        display[1].searchString!.indexOf('flag:1'),
        lessThan(display[1].searchString!.indexOf('flag:3')),
      );
      expect(
        display[1].searchString!.indexOf('tag:cell'),
        lessThan(display[1].searchString!.indexOf('tag:biology')),
      );
      expect(display[1].searchString!.split('flag:1').length - 1, 2);
      expect(display[1].searchString!.split('tag:cell').length - 1, 2);
      expect(display[1].includesStructuredFilters, isTrue);
      expect(display[2].searchString, '  (  ');
      expect(display[2].includesStructuredFilters, isFalse);
      expect(display[3].searchString, '  broken OR  ');
      expect(display[3].includesStructuredFilters, isFalse);
    },
  );

  test(
    'history display resolves IDs above JavaScript safe integer exactly',
    () async {
      final storage = runtime.storage!;
      final base = storage.decks.getDeck(Int64.ONE)!;
      final exactId = Int64.parseInt('9007199254740995');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: exactId,
          name: 'Large Exact ID',
          mtimeSecs: base.mtimeSecs,
          usn: -1,
          common: base.common,
          kind: base.kind,
        ),
      );
      await storage.executeBatch('''
        INSERT INTO notetypes (id, name, mtime_secs, usn, config)
        VALUES ($exactId, 'Large Exact Notetype ID', 0, 0, X'')
      ''');
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final display = await controller.loadSearchHistoryDisplayItems([
        BrowserSearchHistoryEntry(
          query: '',
          deckIds: [BigInt.parse(exactId.toString())],
          noteTypeIds: [BigInt.parse(exactId.toString())],
        ),
      ]);

      expect(display.single.searchString, contains('Large Exact ID'));
      expect(display.single.searchString, contains('Large Exact Notetype ID'));
      expect(display.single.includesStructuredFilters, isTrue);
    },
  );

  test(
    'history display falls back to raw query when name lookup fails',
    () async {
      final uninitializedRuntime = CollectionRuntime(
        locationForProfile: (_) async => '${directory.path}/unopened.anki2',
        createDriver: () async =>
            CollectionSqliteDriver(openDatabase: sqlite.sqlite3.open),
      );
      final controller = CollectionCardBrowserController(
        uninitializedRuntime,
        preferences: preferences,
      );
      const entry = BrowserSearchHistoryEntry(
        query: '  raw query  ',
        tags: ['cell'],
      );

      final display = await controller.loadSearchHistoryDisplayItems([entry]);

      expect(display.single.searchString, '  raw query  ');
      expect(display.single.includesStructuredFilters, isFalse);
    },
  );

  test('concurrent searches do not lose history entries', () async {
    final gatedPreferences = _FirstSearchHistoryReadGate();
    SharedPreferencesAsyncPlatform.instance = gatedPreferences;
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: SharedPreferencesAsync(),
    );
    await controller.load();

    final first = controller.searchRequest(
      const BrowserSearchRequest(query: 'tag:first'),
    );
    await gatedPreferences.firstHistoryRead.future;
    final second = controller.searchRequest(
      const BrowserSearchRequest(query: 'tag:second'),
    );
    await Future<void>.delayed(Duration.zero);
    gatedPreferences.releaseFirstHistoryRead.complete();
    // Superseded rows must not replace the new result, but both queries
    // must still be persisted in submission order.
    await expectLater(first, throwsA(isA<StateError>().having(
      (error) => error.message, 'message', 'Browser search was superseded',
    )));
    await second;

    expect((await controller.loadSearchHistory()).map((entry) => entry.query), [
      'tag:second',
      'tag:first',
    ]);
  });

  test(
    'same owner context submissions both persist, only latest rows publish',
    () async {
      final storage = runtime.storage!;
      final basic = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).singleWhere((type) => type.name == 'Basic');
      final ids = <BigInt>[];
      for (final marker in ['firstneedle', 'secondneedle']) {
        final note = Note(
          notetypeId: basic.id.value,
          guid: marker,
          fields: [marker, 'answer'],
          tags: const [],
        );
        expect(
          (await storage.addNoteToDeck(note, Int64.ONE)).generatedCardCount,
          1,
        );
        final card = (await storage.cardsOfNotes([note.id]))[note.id]!.single;
        ids.add(BigInt.parse(card.id.toString()));
      }
      final gated = _ScopedBrowserPreferenceGate(
        keyName: 'anki.browser.searchHistory',
        operation: 'getString',
      );
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: gated,
      );
      await controller.load();
      await controller.selectBrowserDeck(null);
      gated.arm();
      final first = controller
          .search('re:firstneedle')
          .then<Object>(
            (snapshot) => snapshot,
            onError: (Object e, StackTrace s) => e,
          );
      try {
        await gated.entered.future.timeout(const Duration(seconds: 5));
        final second = controller
            .search('re:secondneedle')
            .then<Object>(
              (snapshot) => snapshot,
              onError: (Object e, StackTrace s) => e,
            );
        gated.release.complete();
        expect(
          await first.timeout(const Duration(seconds: 5)),
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'Browser search was superseded',
          ),
        );
        final actual = await second.timeout(const Duration(seconds: 5));
        expect(actual, isA<CardBrowserSnapshot>());
        expect(
          (actual as CardBrowserSnapshot).rows.map((row) => row.id.bigValue),
          [ids[1]],
        );
        expect(
          (await controller.loadSearchHistory()).map((entry) => entry.query),
          ['re:secondneedle', 're:firstneedle'],
        );
      } finally {
        if (!gated.release.isCompleted) gated.release.complete();
        await first.timeout(const Duration(seconds: 5));
      }
    },
  );

  for (final earlier in ['sort', 'mode', 'deck']) {
    test(
      'context request waits for already ordered $earlier admission',
      () async {
        final storage = runtime.storage!;
        final basic = (await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        )).singleWhere((type) => type.name == 'Basic');
        final outside = (await storage.getOrCreateNormalDeck('Search outside'))
            .id;
        final ids = <BigInt>[];
        final nids = <BigInt>[];
        for (final (deck, marker) in [
          (Int64.ONE, 'first'),
          (outside, 'second'),
        ]) {
          final note = Note(
            notetypeId: basic.id.value,
            guid: 'ordered-$marker',
            fields: ['needle $marker', 'answer'],
            tags: const [],
          );
          final result = await storage.addNoteToDeck(note, deck);
          expect(result.generatedCardCount, 1);
          nids.add(BigInt.parse(note.id.toString()));
          final card = (await storage.cardsOfNotes([note.id]))[note.id]!.single;
          ids.add(BigInt.parse(card.id.toString()));
        }
        final gated = _ScopedBrowserPreferenceGate(
          keyName: earlier == 'deck'
              ? 'anki.browser.lastDeckId'
              : 'anki.browser.noSorting',
          operation: switch (earlier) {
            'mode' => 'getBool',
            'deck' => 'setString',
            _ => 'setBool',
          },
        );
        final controller = CollectionCardBrowserController(
          runtime,
          preferences: gated,
        );
        await controller.load();
        await controller.selectBrowserDeck(null);
        gated.arm();
        final earlierWrite = switch (earlier) {
          'mode' => controller.updateMode(BrowserColumnMode.notes),
          'deck' => controller.selectBrowserDeck(outside),
          _ => controller.updateSort(
            const BrowserSortCollectionOrdering(key: 'deck', reverse: true),
          ),
        };
        // Attach both outcomes before releasing the real preferences gate.
        final prior = earlierWrite.then<Object>(
          (snapshot) => snapshot,
          onError: (Object e, StackTrace s) => e,
        );
        try {
          await gated.entered.future.timeout(const Duration(seconds: 5));
          final newest = controller.search('re:needle');
          final receipt = newest.then<Object>(
            (snapshot) => snapshot,
            onError: (Object e, StackTrace s) => e,
          );
          gated.release.complete();
          expect(
            await prior.timeout(const Duration(seconds: 5)),
            isA<StateError>(),
          );
          final latest = await receipt.timeout(const Duration(seconds: 5));
          expect(latest, isA<CardBrowserSnapshot>());
          final snapshot = latest as CardBrowserSnapshot;
          final rowIds = snapshot.rows.map((row) => row.id.bigValue);
          if (earlier == 'sort') {
            // Descending deck name: Search outside, then Default.
            expect(rowIds, orderedEquals([ids[1], ids[0]]));
          } else {
            expect(
              rowIds,
              unorderedEquals(earlier == 'mode' ? nids : [ids[1]]),
            );
          }
          expect(
            snapshot.mode,
            earlier == 'mode'
                ? BrowserColumnMode.notes
                : BrowserColumnMode.cards,
          );
          if (earlier == 'sort') {
            expect(
              snapshot.sortType,
              const BrowserSortCollectionOrdering(key: 'deck', reverse: true),
            );
          }
          if (earlier == 'deck') {
            expect(await controller.loadSelectedBrowserDeck(), outside);
          }
        } finally {
          if (!gated.release.isCompleted) gated.release.complete();
          await prior.timeout(const Duration(seconds: 5));
        }
      },
    );
  }

  for (final failure in ['getString', 'setString']) {
    test(
      'current history $failure failure preserves submitted context for Retry',
      () async {
        final storage = runtime.storage!;
        final basic = (await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        )).singleWhere((type) => type.name == 'Basic');
        final note = Note(
          notetypeId: basic.id.value,
          guid: 'history-retry',
          fields: ['retryneedle', 'answer'],
          tags: const [],
        );
        final result = await storage.addNoteToDeck(note, Int64.ONE);
        expect(result.generatedCardCount, 1);
        final card = (await storage.cardsOfNotes([note.id]))[note.id]!.single;
        final gated = _ScopedBrowserPreferenceGate(
          keyName: 'anki.browser.searchHistory',
          operation: failure,
          fail: true,
        );
        final controller = CollectionCardBrowserController(
          runtime,
          preferences: gated,
        );
        await controller.load();
        await controller.selectBrowserDeck(null);
        final oldHistory = await preferences.getString(
          'anki.browser.searchHistory',
        );
        gated.arm();
        final failed = controller
            .search('re:retryneedle')
            .then<Object>(
              (snapshot) => snapshot,
              onError: (Object e, StackTrace s) => e,
            );
        try {
          await gated.entered.future.timeout(const Duration(seconds: 5));
          gated.release.complete();
          expect(
            await failed.timeout(const Duration(seconds: 5)),
            isA<StateError>().having(
              (e) => e.message,
              'message',
              'test history failure',
            ),
          );
          expect(
            await preferences.getString('anki.browser.searchHistory'),
            oldHistory,
          );
          final retried = await controller.refresh();
          expect(retried.rows.map((row) => row.id.bigValue), [
            BigInt.parse(card.id.toString()),
          ]);
        } finally {
          if (!gated.release.isCompleted) gated.release.complete();
          await failed.timeout(const Duration(seconds: 5));
        }
      },
    );
  }

  test(
    'mode defaults to cards and loads the active collection setting',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final defaults = await controller.load();

      expect(defaults.mode, BrowserColumnMode.cards);
      expect(defaults.columns.map((column) => column.type), [
        BrowserColumn.sortField,
        BrowserColumn.cardType,
        BrowserColumn.due,
        BrowserColumn.deck,
      ]);

      await runtime.storage!.writeCollectionConfig(
        'browserTableShowNotesMode',
        true,
      );
      final notes = await CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      ).load();
      expect(notes.mode, BrowserColumnMode.notes);
      expect(notes.columns.map((column) => column.type), [
        BrowserColumn.sortField,
        BrowserColumn.noteType,
        BrowserColumn.cardType,
        BrowserColumn.tags,
      ]);
    },
  );

  test(
    'switching mode persists first and a same-value switch is a no-op',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      await runtime.storage!.executeBatch('''
      CREATE TRIGGER reject_same_browser_mode
      BEFORE INSERT ON config
      WHEN NEW.key = 'browserTableShowNotesMode'
      BEGIN SELECT RAISE(ABORT, 'unexpected mode write'); END;
    ''');

      expect(
        (await controller.updateMode(BrowserColumnMode.cards)).mode,
        BrowserColumnMode.cards,
      );
      await expectLater(
        controller.updateMode(BrowserColumnMode.notes),
        throwsA(isA<Object>()),
      );
      expect(
        runtime.storage!.readCollectionConfig('browserTableShowNotesMode'),
        isNull,
      );
      expect((await controller.search('')).mode, BrowserColumnMode.cards);
    },
  );

  test('mode-specific columns and sort keys reload independently', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    await controller.saveColumns([BrowserColumn.tags, BrowserColumn.deck]);
    await controller.updateSort(
      const BrowserSortCollectionOrdering(key: 'deck', reverse: true),
    );
    await controller.updateMode(BrowserColumnMode.notes);
    await controller.saveColumns([
      BrowserColumn.noteType,
      BrowserColumn.sortField,
    ]);
    await controller.updateSort(
      const BrowserSortCollectionOrdering(key: 'noteTags', reverse: true),
    );

    expect(runtime.storage!.readCollectionConfig('sortType'), 'deck');
    expect(runtime.storage!.readCollectionConfig('sortBackwards'), isTrue);
    expect(runtime.storage!.readCollectionConfig('noteSortType'), 'noteTags');
    expect(
      runtime.storage!.readCollectionConfig('browserNoteSortBackwards'),
      isTrue,
    );

    final reopened = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    final notes = await reopened.load();
    expect(notes.mode, BrowserColumnMode.notes);
    expect(notes.columns.map((column) => column.type), [
      BrowserColumn.noteType,
      BrowserColumn.sortField,
    ]);
    expect(
      notes.sortType,
      const BrowserSortCollectionOrdering(key: 'noteTags', reverse: true),
    );

    final cards = await reopened.updateMode(BrowserColumnMode.cards);
    expect(cards.columns.map((column) => column.type), [
      BrowserColumn.tags,
      BrowserColumn.deck,
    ]);
    expect(
      cards.sortType,
      const BrowserSortCollectionOrdering(key: 'deck', reverse: true),
    );
  });

  test(
    'notes search preserves sorted Note IDs, deck scoping and wide IDs',
    () async {
      final noteIds = [
        BigInt.parse('9007199254740995'),
        BigInt.parse('9007199254740994'),
      ];
      await runtime.storage!.executeBatch('''
      INSERT INTO notetypes (id, name, mtime_secs, usn, config)
      VALUES (1, 'Fixture Basic', 0, 0, X'1001');
      INSERT INTO fields (ntid, ord, name, config) VALUES
        (1, 0, 'Front', X''), (1, 1, 'Back', X'');
      INSERT INTO templates (ntid, ord, name, mtime_secs, usn, config) VALUES
        (1, 0, 'Card 1', 0, 0, X''), (1, 1, 'Card 2', 0, 0, X'');
    ''');
      for (var i = 0; i < noteIds.length; i++) {
        final id = noteIds[i];
        await runtime.storage!.executeBatch('''
        INSERT INTO notes (id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data)
        VALUES ($id, 'guid$i', 1, 0, -1, ' shared ', 'field$i', '${i == 0 ? 'zeta' : 'alpha'}', 0, 0, '');
        INSERT INTO cards (id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data)
        VALUES (${100 + i}, $id, 1, ${i == 0 ? 1 : 0}, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, '');
      ''');
      }
      await runtime.storage!.executeBatch('''
      UPDATE notes SET flds = 'front' || char(31) || '<b>back</b> &amp; <img src="sort.png">'
        WHERE id = ${noteIds[0]};
      UPDATE notes SET flds = 'front' || char(31) || 'second'
        WHERE id = ${noteIds[1]};
    ''');
      await runtime.storage!.executeBatch('''
      INSERT INTO cards (id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data)
      VALUES (200, ${noteIds[0]}, 2, 1, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, '');
      UPDATE notes SET tags = ' marked shared ' WHERE id = ${noteIds[0]};
    ''');
      await runtime.storage!.executeBatch('''
      INSERT INTO notes (id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data)
      VALUES (700, 'other-deck', 1, 0, -1, ' shared ', 'outside', 'outside', 0, 0, '');
      INSERT INTO cards (id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data)
      VALUES (700, 700, 2, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, '');
    ''');
      await runtime.storage!.writeCollectionConfig(
        'browserTableShowNotesMode',
        true,
      );
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      await controller.saveColumns([
        BrowserColumn.sortField,
        BrowserColumn.noteType,
        BrowserColumn.cardType,
        BrowserColumn.deck,
        BrowserColumn.tags,
      ]);
      final result = await controller.search('tag:shared');

      expect(result.mode, BrowserColumnMode.notes);
      expect(result.rows.map((row) => row.id.bigValue), [
        noteIds[1],
        noteIds[0],
      ]);
      expect(result.rows.first.cells['noteFld'], 'second');
      expect(result.rows.first.cells['template'], '1');
      expect(result.rows.first.cells['note'], 'Fixture Basic');
      expect(result.rows.last.cells['noteFld'], 'back &  sort.png');
      expect(result.rows.first.cells['deck'], isNotEmpty);
      expect(result.rows.first.cells['noteTags'], 'shared');
      expect(result.rows.last.cells['noteTags'], 'marked shared');
      expect(result.rows.last.cells['note'], 'Fixture Basic');
      expect(result.rows.last.cells['template'], '2');
      expect(result.rows.last.cells['deck'], '(2)');
      expect(result.rows.last.color, CardBrowserRowColor.marked);
      expect(result.rows.last.fontName, '');
      expect(result.rows.last.fontSize, 0);
      expect(result.rows.last.rtlCells['noteFld'], isFalse);
      expect(result.rows.last.elideModes['deck'], CardBrowserElideMode.middle);
      expect(
        result.rows.last.elideModes['noteFld'],
        CardBrowserElideMode.right,
      );
      expect(
        result.rows.every((row) => row.id.bigValue != BigInt.from(700)),
        isTrue,
      );
      await runtime.storage!.executeBatch('''
      UPDATE cards SET flags = 2 WHERE id = 101;
      UPDATE cards SET queue = -1 WHERE id = 100;
      UPDATE notes SET tags = ' shared ' WHERE id = ${noteIds[0]};
    ''');
      final cards = await controller.updateMode(BrowserColumnMode.cards);
      expect(cards.rows.map((row) => row.id.bigValue), [
        BigInt.from(101),
        BigInt.from(100),
      ]);
      expect(cards.rows.first.color, CardBrowserRowColor.flagOrange);
      expect(cards.rows.last.color, CardBrowserRowColor.suspended);
      expect(cards.rows.first.elideModes['deck'], CardBrowserElideMode.middle);
      await controller.saveColumns([
        BrowserColumn.noteType,
        BrowserColumn.cardType,
      ]);
      final standardCards = await controller.search('tag:shared');
      expect(standardCards.rows.map((row) => row.cells['template']).toSet(), {
        'Card 1',
        'Card 2',
      });
      expect(standardCards.rows.first.cells['note'], 'Fixture Basic');
      expect(standardCards.columns.map((column) => column.label), [
        'Note type',
        'Card type',
      ]);
      await runtime.storage!.executeBatch('''
      INSERT INTO notetypes (id, name, mtime_secs, usn, config)
      VALUES (2, 'Fixture Cloze', 0, 0, X'0801');
      INSERT INTO fields (ntid, ord, name, config) VALUES (2, 0, 'Text', X'');
      INSERT INTO templates (ntid, ord, name, mtime_secs, usn, config) VALUES
        (2, 0, 'Cloze', 0, 0, X'');
      INSERT INTO notes (id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data)
      VALUES (901, 'cloze', 2, 0, 0, '', 'cloze text', 'cloze text', 0, 0, '');
      INSERT INTO cards (id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data)
      VALUES (901, 901, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, '');
    ''');
      await controller.saveColumns([
        BrowserColumn.noteType,
        BrowserColumn.cardType,
      ]);
      final withCloze = await controller.search('');
      final clozeRow = withCloze.rows.singleWhere(
        (row) => row.id.bigValue == BigInt.from(901),
      );
      expect(clozeRow.cells['note'], 'Fixture Cloze');
      expect(clozeRow.cells['template'], 'Cloze 2');
      expect(withCloze.columns.map((column) => column.label), [
        'Note type',
        'Card type',
      ]);

      await runtime.storage!.executeBatch('''
      INSERT INTO notes (id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data)
      VALUES (902, 'missing-notetype', 404, 0, 0, '', 'field', 'field', 0, 0, '');
      INSERT INTO cards (id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data)
      VALUES (902, 902, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, '');
    ''');
      await expectLater(controller.search(''), throwsA(isA<StateError>()));
      await runtime.storage!.executeBatch('''
      DELETE FROM cards WHERE id = 902;
      DELETE FROM notes WHERE id = 902;
      UPDATE notetypes SET config = X'08011001' WHERE id = 2;
    ''');
      await controller.saveColumns([BrowserColumn.sortField]);
      await expectLater(controller.search(''), throwsA(isA<RangeError>()));
    },
  );

  test('empty stored sort key resolves to no ordering', () async {
    await runtime.storage!.writeCollectionConfig('sortType', '');
    await preferences.setBool('anki.browser.noSorting', false);
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    expect((await controller.load()).sortType, isA<BrowserSortNoOrdering>());
  });

  test(
    'saved searches persist in active collection config and reload',
    () async {
      final first = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );

      expect(await first.loadSavedSearches(), isEmpty);
      final (added, saved) = await first.addSavedSearch(
        const BrowserSavedSearch(name: 'A', query: '  tag:one \t'),
      );
      expect(added, isTrue);
      expect(saved, [const BrowserSavedSearch(name: 'A', query: 'tag:one')]);
      expect(runtime.storage!.readCollectionConfig('savedFilters'), {
        'A': 'tag:one',
      });

      final reopened = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      expect(await reopened.loadSavedSearches(), [
        const BrowserSavedSearch(name: 'A', query: 'tag:one'),
      ]);
    },
  );

  test(
    'saved search names are case-sensitive and duplicate add is a no-op',
    () async {
      await runtime.storage!.writeCollectionConfig('savedFilters', {
        'a': 'lower',
        'Z': 'last',
        'A': 'upper',
      });
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );

      expect(
        (await controller.loadSavedSearches()).map((search) => search.name),
        ['A', 'Z', 'a'],
      );
      final (changed, values) = await controller.addSavedSearch(
        const BrowserSavedSearch(name: 'A', query: 'replacement'),
      );
      expect(changed, isFalse);
      expect(values.first.query, 'upper');
      expect(runtime.storage!.readCollectionConfig('savedFilters'), {
        'a': 'lower',
        'Z': 'last',
        'A': 'upper',
      });
      final (lowerAdded, _) = await controller.addSavedSearch(
        const BrowserSavedSearch(name: 'aA', query: 'q'),
      );
      expect(lowerAdded, isTrue);
    },
  );

  List<List<Object?>> savedSearchRows(sqlite.Database db) => db
      .select(
        "SELECT key, typeof(val), hex(val), usn, mtime_secs FROM config "
        "WHERE key IN ('savedFilters', 'savedFilterTestSentinel') ORDER BY key",
      )
      .map((row) => row.values.toList())
      .toList();

  List<List<Object?>> coldSavedSearchRows() {
    final db = sqlite.sqlite3.open(
      '${directory.path}/collection.anki2',
      mode: sqlite.OpenMode.readOnly,
    );
    try {
      return savedSearchRows(db);
    } finally {
      db.close();
    }
  }

  test('malformed saved-search config loads empty and missing delete does not write', () async {
    await runtime.storage!.writeCollectionConfig('savedFilters', ['bad']);
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );

    final before = savedSearchRows(ownedDatabase);
    expect(before.single.first, 'savedFilters');
    expect(await controller.loadSavedSearches(), isEmpty);
    final (deleted, values) = await controller.deleteSavedSearch('missing');
    expect(deleted, isFalse);
    expect(values, isEmpty);
    expect(runtime.storage!.readCollectionConfig('savedFilters'), ['bad']);
    final snapshot = await controller.load();
    final admission = controller.captureSavedSearches(snapshot)!;
    await expectLater(
      admission.read(admission.isCurrent),
      throwsA(isA<FormatException>()),
    );
    await expectLater(
      controller.addSavedSearch(
        const BrowserSavedSearch(name: 'A', query: 'q'),
      ),
      throwsA(isA<FormatException>()),
    );
    expect(savedSearchRows(ownedDatabase), before);
    await runtime.close();
    expect(coldSavedSearchRows(), before);
  });

  test('saved search deletion removes only an exact matching name', () async {
    await runtime.storage!.writeCollectionConfig('savedFilters', {
      'A': 'upper',
      'a': 'lower',
    });
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );

    final (deleted, values) = await controller.deleteSavedSearch('A');
    expect(deleted, isTrue);
    expect(values, [const BrowserSavedSearch(name: 'a', query: 'lower')]);
    expect(runtime.storage!.readCollectionConfig('savedFilters'), {
      'a': 'lower',
    });
  });

  test('saved search config write failures propagate unchanged', () async {
    await runtime.close();
    final triggerDatabase = sqlite.sqlite3.open(
      '${directory.path}/collection.anki2',
    );
    triggerDatabase.execute('''
      CREATE TRIGGER reject_saved_filters
      BEFORE INSERT ON config
      WHEN NEW.key = 'savedFilters'
      BEGIN SELECT RAISE(ABORT, 'saved filters rejected'); END
    ''');
    triggerDatabase.close();
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );

    await expectLater(
      controller.addSavedSearch(
        const BrowserSavedSearch(name: 'A', query: 'tag:one'),
      ),
      throwsA(isA<sqlite.SqliteException>()),
    );
    expect(runtime.storage!.readCollectionConfig('savedFilters'), isNull);
  });

  test(
    'saved search statement failure rolls back trigger side effects',
    () async {
      await runtime.close();
      final db = sqlite.sqlite3.open('${directory.path}/collection.anki2');
      try {
        db.execute("""
        CREATE TRIGGER fail_after_saved_filters AFTER INSERT ON config
        WHEN NEW.key = 'savedFilters' BEGIN
          INSERT INTO config (key, usn, mtime_secs, val)
            VALUES ('savedFilterTestSentinel', -1, 42, X'31');
          SELECT RAISE(FAIL, 'saved search statement failed');
        END
      """);
      } finally {
        db.close();
      }
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final before = savedSearchRows(ownedDatabase);
      await expectLater(
        controller.addSavedSearch(
          const BrowserSavedSearch(name: 'A', query: 'q'),
        ),
        throwsA(isA<sqlite.SqliteException>()),
      );
      expect(savedSearchRows(ownedDatabase), before);
      await runtime.close();
      expect(coldSavedSearchRows(), before);
    },
  );

  test('saved search CAS does not end a caller-owned transaction', () async {
    final storage = runtime.storage!;
    final before = savedSearchRows(ownedDatabase);
    final receipt = storage.readBrowserSavedSearchConfig();
    await storage.executeBatch('BEGIN IMMEDIATE');
    try {
      await storage.executeBatch(
        "INSERT INTO config (key, usn, mtime_secs, val) "
        "VALUES ('savedFilterTestSentinel', -1, 42, X'31')",
      );
      final result = await storage.compareAndWriteBrowserSavedSearchConfig(
        receipt,
        {'A': 'q'},
        isCurrent: () => true,
      );
      expect(result, BrowserSavedSearchConfigWrite.stale);
      expect(storage.readCollectionConfig('savedFilterTestSentinel'), 1);
      expect(storage.readBrowserSavedSearchConfig().sameAs(receipt), isTrue);
      expect(
        savedSearchRows(ownedDatabase)
            .where((row) => row.first == 'savedFilters'),
        before,
      );
    } finally {
      await storage.executeBatch('ROLLBACK');
    }
    expect(storage.readCollectionConfig('savedFilterTestSentinel'), isNull);
    expect(savedSearchRows(ownedDatabase), before);
    await runtime.close();
    expect(coldSavedSearchRows(), before);
  });

  test(
    'sort config reloads and rejects unsupported sort choices before saving',
    () async {
      final first = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await first.updateSort(
        const BrowserSortCollectionOrdering(key: 'deck', reverse: true),
      );
      final reopened = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      expect(
        (await reopened.load()).sortType,
        const BrowserSortCollectionOrdering(key: 'deck', reverse: true),
      );

      await expectLater(
        reopened.updateSort(
          const BrowserSortCollectionOrdering(key: 'garbage', reverse: true),
        ),
        throwsUnsupportedError,
      );
      expect(runtime.storage!.readCollectionConfig('sortType'), 'deck');
      expect(runtime.storage!.readCollectionConfig('sortBackwards'), isTrue);
      expect(await preferences.getBool('anki.browser.noSorting'), isFalse);
    },
  );

  test(
    'mode-incompatible persisted sort falls back without compiling it',
    () async {
      await runtime.storage!.writeCollectionConfig(
        'browserTableShowNotesMode',
        true,
      );
      await runtime.storage!.writeCollectionConfig(
        'noteSortType',
        'difficulty',
      );
      await runtime.storage!.writeCollectionConfig(
        'browserNoteSortBackwards',
        true,
      );
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );

      final snapshot = await controller.load();
      expect(snapshot.sortType, isA<BrowserSortNoOrdering>());
      await expectLater(
        controller.updateSort(
          const BrowserSortCollectionOrdering(key: 'question', reverse: false),
        ),
        throwsUnsupportedError,
      );
    },
  );

  test(
    'advertised timing-based sorts compile in their supported modes',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      await controller.updateSort(
        const BrowserSortCollectionOrdering(key: 'cardDue', reverse: false),
      );
      await controller.updateSort(
        const BrowserSortCollectionOrdering(
          key: 'retrievability',
          reverse: false,
        ),
      );
      await controller.updateMode(BrowserColumnMode.notes);
      await controller.updateSort(
        const BrowserSortCollectionOrdering(key: 'cardDue', reverse: false),
      );
    },
  );

  test('question and answer columns render selected cards and mark invalid templates unavailable', () async {
    final normalConfig = proto.Notetype_Config(
      kind: proto.Notetype_Config_Kind.KIND_NORMAL,
    );
    final templates = [
      proto.Notetype_Template_Config(
        qFormat: '{{#c1}}one {{Front}}{{/c1}}',
        aFormat: '{{FrontSide}}<hr id=answer>{{Back}}',
        qFormatBrowser: '{{#c1}}one {{Front}}{{/c1}} [sound:question.mp3]',
        aFormatBrowser:
            '{{FrontSide}}<hr id=answer>{{Back}} [sound:answer.mp3]',
      ),
      proto.Notetype_Template_Config(
        qFormat: '{{#c2}}two {{Front}}{{/c2}}',
        aFormat: '{{FrontSide}}<hr id=answer>{{Back}}',
        qFormatBrowser: '{{#c2}}two {{Front}}{{/c2}} [sound:question.mp3]',
        aFormatBrowser:
            '{{FrontSide}}<hr id=answer>{{Back}} [sound:answer.mp3]',
      ),
    ];
    final invalidTemplate = proto.Notetype_Template_Config(
      qFormatBrowser: '{{Missing}}',
      aFormatBrowser: '{{FrontSide}}',
    );
    await runtime.storage!.executeBatch('''
      INSERT INTO notetypes (id, name, mtime_secs, usn, config)
      VALUES (900, 'Renderer fixture', 0, 0, ${_sqlBlob(normalConfig.writeToBuffer())});
      INSERT INTO fields (ntid, ord, name, config) VALUES
        (900, 0, 'Front', X''), (900, 1, 'Back', X'');
      INSERT INTO templates (ntid, ord, name, mtime_secs, usn, config) VALUES
        (900, 0, 'Card 1', 0, 0, ${_sqlBlob(templates[0].writeToBuffer())}),
        (900, 1, 'Card 2', 0, 0, ${_sqlBlob(templates[1].writeToBuffer())});
      INSERT INTO notetypes (id, name, mtime_secs, usn, config)
      VALUES (901, 'Invalid renderer fixture', 0, 0, ${_sqlBlob(normalConfig.writeToBuffer())});
      INSERT INTO fields (ntid, ord, name, config) VALUES
        (901, 0, 'Front', X''), (901, 1, 'Back', X'');
      INSERT INTO templates (ntid, ord, name, mtime_secs, usn, config)
      VALUES (901, 0, 'Card 1', 0, 0, ${_sqlBlob(invalidTemplate.writeToBuffer())});
      INSERT INTO notes (id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data)
      VALUES (920, 'renderer-guid', 900, 0, -1, ' unit22 ', 'front' || char(31) || 'back', 'front', 0, 0, '');
      INSERT INTO cards (id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data)
      VALUES (930, 920, 1, 1, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, '');
      INSERT INTO cards (id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data)
      VALUES (931, 920, 1, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, '');
      INSERT INTO notes (id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data)
      VALUES (921, 'invalid-renderer-guid', 901, 0, -1, ' broken ', 'front' || char(31) || 'back', 'front', 0, 0, '');
      INSERT INTO cards (id, nid, did, ord, mod, usn, type, queue, due, ivl, factor, reps, lapses, left, odue, odid, flags, data)
      VALUES (940, 921, 1, 0, 0, -1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, '');
    ''');

    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    await controller.saveColumns([
      BrowserColumn.question,
      BrowserColumn.answer,
    ]);
    final cardRows = await controller.search('nid:920');
    expect(cardRows.columns.map((column) => column.label), [
      'Question',
      'Answer',
    ]);
    expect(cardRows.rows.map((row) => row.cells['question']), [
      'one front',
      'two front',
    ]);
    expect(cardRows.rows.map((row) => row.cells['answer']), ['back', 'back']);

    await controller.updateMode(BrowserColumnMode.notes);
    await controller.saveColumns([
      BrowserColumn.question,
      BrowserColumn.answer,
    ]);
    final noteRow = (await controller.search('tag:unit22')).rows.single;
    expect(noteRow.cells['question'], 'two front');
    expect(noteRow.cells['answer'], 'back');
    final invalidRow = (await controller.search('tag:broken')).rows.single;
    expect(invalidRow.cells['question'], 'Unavailable');
    expect(invalidRow.cells['answer'], 'Unavailable');

    await preferences.setBool('card_browser_show_media_filenames', true);
    final filenameController = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await filenameController.load();
    await filenameController.updateMode(BrowserColumnMode.cards);
    await filenameController.saveColumns([
      BrowserColumn.question,
      BrowserColumn.answer,
    ]);
    final filenameRows = (await filenameController.search('nid:920')).rows;
    expect(filenameRows.map((row) => row.cells['question']), [
      'one front 🔉question.mp3🔉',
      'two front 🔉question.mp3🔉',
    ]);
    expect(filenameRows.map((row) => row.cells['answer']), [
      'back 🔉answer.mp3🔉',
      'back 🔉answer.mp3🔉',
    ]);
  });

  test('notes search preserves Core database-check error for notes without cards', () async {
    // Core RowContext::new() rejects Notes-mode rows whose all_cards_of_note()
    // result is empty with DatabaseCheckRequired. Notes-only SQL searches can
    // select a persisted note without joining the cards table.
    await runtime.storage!.executeBatch('''
      INSERT INTO notes (id, guid, mid, mod, usn, tags, flds, sfld, csum, flags, data)
      VALUES (950, 'orphan-note-guid', (SELECT id FROM notetypes LIMIT 1), 0, -1, ' orphan ', 'front', 'front', 0, 0, '');
    ''');
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await runtime.storage!.selectDeck(Int64.ZERO);
    await controller.updateMode(BrowserColumnMode.notes);
    await controller.saveColumns([BrowserColumn.sortField, BrowserColumn.tags]);

    final row = (await controller.search('tag:orphan')).rows.single;

    expect(row.id.bigValue, BigInt.from(950));
    expect(row.error, BrowserRowError.databaseCheckRequired);
    expect(row.color, CardBrowserRowColor.unknown);
    expect(
      row.cells.values,
      everyElement('Please use the Check Database action, then try again.'),
    );
  });
}

String _sqlBlob(List<int> bytes) =>
    "X'${bytes.map((value) => value.toRadixString(16).padLeft(2, '0')).join()}'";

final class _FirstSearchHistoryReadGate extends InMemorySharedPreferencesAsync {
  _FirstSearchHistoryReadGate() : super.empty();

  final firstHistoryRead = Completer<void>();
  final releaseFirstHistoryRead = Completer<void>();
  bool _shouldPause = true;

  @override
  Future<String?> getString(
    String key,
    SharedPreferencesOptions options,
  ) async {
    final value = await super.getString(key, options);
    if (key == 'anki.browser.searchHistory' && _shouldPause) {
      _shouldPause = false;
      firstHistoryRead.complete();
      await releaseFirstHistoryRead.future;
    }
    return value;
  }
}

final class _ScopedBrowserPreferenceObservation {
  bool armed = false;
}

final class _ScopedBrowserPreferenceGate extends SharedPreferencesAsync {
  _ScopedBrowserPreferenceGate({
    required this.keyName,
    required this.operation,
    this.fail = false,
  });
  final String keyName;
  final String operation;
  final bool fail;
  final entered = Completer<void>();
  final release = Completer<void>();
  final _observation = _ScopedBrowserPreferenceObservation();

  void arm() => _observation.armed = true;

  Future<void> _gate(String key, String action) async {
    if (!_observation.armed ||
        entered.isCompleted ||
        key != keyName ||
        action != operation) {
      return;
    }
    entered.complete();
    await release.future;
    if (fail) throw StateError('test history failure');
  }

  @override
  Future<String?> getString(String key) async {
    final result = await super.getString(key);
    await _gate(key, 'getString');
    return result;
  }

  @override
  Future<bool?> getBool(String key) async {
    final result = await super.getBool(key);
    await _gate(key, 'getBool');
    return result;
  }

  @override
  Future<void> setString(String key, String value) async {
    await _gate(key, 'setString');
    await super.setString(key, value);
  }

  @override
  Future<void> setBool(String key, bool value) async {
    await _gate(key, 'setBool');
    await super.setBool(key, value);
  }
}
