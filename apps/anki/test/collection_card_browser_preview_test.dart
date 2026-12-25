/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'package:anki_app/deck_picker_repository.dart' show CollectionDeckPickerRepository;

import 'package:anki_app/statistics_media_repository.dart';

import 'package:anki_app/note_editor_media.dart';

import 'package:anki_app/card_template_editor_screen.dart'
    show SampleTemplateIssue, CardTemplateEditorTemplate;

import 'dart:io' as io;
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/card_browser_screen.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart'
    as notetypes_proto;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'browser_search_race.dart';

void main() {
  late io.Directory directory;
  late CollectionRuntime runtime;
  late CollectionSqliteStorage storage;
  late SharedPreferencesAsync preferences;
  late List<Int64> noteIds;
  late List<Int64> cardIds;
  late models.Notetype basicNotetype;
  late sqlite.Database database;
  late _Images media;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferences = SharedPreferencesAsync();
    directory = await io.Directory.systemTemp.createTemp(
      'anki-browser-preview-',
    );
    media = _Images();
    runtime = CollectionRuntime(
      locationForProfile: (_) async => '${directory.path}/collection.anki2',
      createDriver: () async => CollectionSqliteDriver(
        mediaStorage: media,
        openDatabase: (location) => database = sqlite.sqlite3.open(location),
      ),
    );
    storage = await runtime
        .openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        )
        .then((_) => runtime.storage!);
    final notetypeIds = await storage.getAllNotetypeIds();
    final notetypes = await storage.getNotetypesByIds(notetypeIds);
    final basic = notetypes.firstWhere((value) => value.name == 'Basic');
    basicNotetype = basic;
    noteIds = [];
    cardIds = [];
    for (var noteIndex = 0; noteIndex < 2; noteIndex++) {
      final note = models.Note.newNote(
        basic,
        randomU64: () => BigInt.from(noteIndex + 1),
      );
      note.setField(0, 'Question ${noteIndex + 1}');
      note.setField(1, 'Answer ${noteIndex + 1}');
      note.prepareForUpdate(basic, normalizeText: false);
      await storage.addNote(note);
      noteIds.add(note.id);
      final cardsForNote = noteIndex == 0 ? 2 : 1;
      for (var cardIndex = 0; cardIndex < cardsForNote; cardIndex++) {
        cardIds.add(
          await storage.addCard(
            models.Card.newCard(
              noteId: note.id,
              templateIdx: 0,
              deckId: Int64.ONE,
              due: cardIndex,
            ),
          ),
        );
      }
    }
  });

  test(
    'local Browser searches presets in Cards and Notes after SQLite reopen',
    () async {
      final defaultConfig = storage.deckConfigs.getDeckConfig(Int64.ONE)!;
      Int64 addPreset(String name) {
        final proto = defaultConfig.toProto()
          ..id = Int64.ZERO
          ..name = name;
        return storage.deckConfigs
            .addDeckConfig(models.DeckConfig.fromProto(proto))
            .id;
      }

      Int64 addDeck(String name, Int64 configId) {
        final proto = models.Deck.newNormal().toProto()
          ..name = name
          ..normal = decks_proto.Deck_Normal(configId: configId);
        return storage.decks.addDeck(models.Deck.fromProto(proto)).id;
      }

      final alpha = addPreset('Revision Alpha');
      final beta = addPreset('Revision Beta');
      addPreset('No assigned decks');
      expect(alpha, isNot(beta));
      final alphaDeck = addDeck('Alpha ordinary', alpha);
      final alphaOriginal = addDeck('Alpha original', alpha);
      final betaDeck = addDeck('Beta ordinary', beta);
      final betaOther = addDeck('Beta other', beta);
      final filtered = storage.decks.addDeck(
        models.Deck(
          name: 'Preset test filtered',
          kind: models.DeckKind.filtered(decks_proto.Deck_Filtered()),
        ),
      );

      final firstAlpha = (await storage.getCard(cardIds[0]))!;
      await storage.updateCard(
        models.Card.fromProto(firstAlpha.toProto()..deckId = alphaDeck),
      );
      // Put a sibling in an actual filtered deck with a different effective
      // did, but keep its Alpha original deck. The search must include it only
      // by odid and deduplicate the two siblings in Notes mode.
      database.execute('UPDATE cards SET did=?, odid=? WHERE id=?', [
        BigInt.parse(filtered.id.toString()),
        BigInt.parse(alphaOriginal.toString()),
        BigInt.parse(cardIds[1].toString()),
      ]);

      Future<(Int64, Int64)> addFixtureNote(String front, Int64 deck) async {
        final note = models.Note.newNote(
          basicNotetype,
          randomU64: () => BigInt.from(front.length),
        );
        note
          ..setField(0, front)
          ..setField(1, 'Persisted answer')
          ..prepareForUpdate(basicNotetype, normalizeText: false);
        await storage.addNote(note);
        final id = await storage.addCard(
          models.Card.newCard(
            noteId: note.id,
            templateIdx: 0,
            deckId: deck,
            due: 0,
          ),
        );
        return (id, note.id);
      }

      final (betaFirstCard, betaFirstNote) = await addFixtureNote(
        'Beta fixture one',
        betaDeck,
      );
      final (betaSecondCard, betaSecondNote) = await addFixtureNote(
        'Beta fixture other',
        betaOther,
      );
      await runtime.flushPendingWrites();

      Map<String, List<List<Object?>>> snapshot() => {
        for (final table in [
          'decks',
          'deck_config',
          'cards',
          'notes',
          'revlog',
          'graves',
        ])
          table: [
            for (final row in database.select(
              'SELECT * FROM $table ORDER BY '
              '${table == 'graves' ? 'oid, type, usn' : 'id'}',
            ))
              row.values.toList(growable: false),
          ],
      };
      final baseline = snapshot();
      final alphaCards = [cardIds[0], cardIds[1]];
      final betaCards = [betaFirstCard, betaSecondCard];
      final betaNotes = [betaFirstNote, betaSecondNote];

      Future<void> checkSearches() async {
        final controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await controller.load();
        await controller.selectBrowserDeck(null);
        Future<void> ids(String query, List<Int64> expected) async {
          final result = await controller.search(query);
          expect(
            result.rows.map((row) => row.id.bigValue),
            unorderedEquals(
              expected.map((id) => BigInt.parse(id.toString())),
            ),
            reason: query,
          );
        }

        const alphaQuery = 'preset:"Revision Alpha"';
        const betaQuery = 'preset:"Revision Beta"';
        const grouped =
            '(preset:"Revision Alpha" OR preset:Unknown) -preset:"Revision Beta"';
        await controller.updateMode(BrowserColumnMode.cards);
        await ids(alphaQuery, alphaCards);
        await ids(betaQuery, betaCards);
        await ids(grouped, alphaCards);
        await ids('-$alphaQuery', [cardIds.last, ...betaCards]);
        await ids('preset:Unknown', []);
        await ids('preset:"No assigned decks"', []);
        await ids('$alphaQuery $betaQuery', []);

        await controller.updateMode(BrowserColumnMode.notes);
        await ids(alphaQuery, [noteIds.first]);
        await ids(betaQuery, betaNotes);
        await ids(grouped, [noteIds.first]);
        await ids('-$alphaQuery', [noteIds.last, ...betaNotes]);
        await ids('preset:Unknown', []);
        await ids('preset:"No assigned decks"', []);
        expect(snapshot(), baseline);
      }

      await checkSearches();
      final oldStorage = storage;
      await runtime.close();
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      storage = runtime.storage!;
      expect(storage, isNot(same(oldStorage)));
      expect(snapshot(), baseline);
      await checkSearches();
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'local Browser resolves current deck independently of its selector after reopen',
    () async {
      final parent = await storage.getOrCreateNormalDeck('Study (A)+');
      final child = await storage.getOrCreateNormalDeck('Study (A)+::Child');
      final decoy = await storage.getOrCreateNormalDeck('Study (A)+ extra');
      final filtered = storage.decks.addDeck(
        models.Deck(
          name: 'Current deck test filtered',
          kind: models.DeckKind.filtered(decks_proto.Deck_Filtered()),
        ),
      );
      final first = (await storage.getCard(cardIds.first))!;
      await storage.updateCard(
        models.Card.fromProto(first.toProto()..deckId = parent.id),
      );
      database.execute('UPDATE cards SET did=?, odid=? WHERE id=?', [
        BigInt.parse(filtered.id.toString()),
        BigInt.parse(child.id.toString()),
        BigInt.parse(cardIds[1].toString()),
      ]);

      Future<(Int64, Int64)> addFixtureNote(String front, Int64 deck) async {
        final note = models.Note.newNote(
          basicNotetype,
          randomU64: () => BigInt.from(front.length),
        );
        note
          ..setField(0, front)
          ..setField(1, 'Persisted answer')
          ..prepareForUpdate(basicNotetype, normalizeText: false);
        await storage.addNote(note);
        final cardId = await storage.addCard(
          models.Card.newCard(
            noteId: note.id,
            templateIdx: 0,
            deckId: deck,
            due: 0,
          ),
        );
        return (cardId, note.id);
      }

      final (childCard, childNote) = await addFixtureNote(
        'Current child fixture',
        child.id,
      );
      final (decoyCard, decoyNote) = await addFixtureNote(
        'Current decoy fixture other',
        decoy.id,
      );
      await storage.selectDeck(parent.id);
      await runtime.flushPendingWrites();

      Map<String, List<List<Object?>>> snapshot() => {
        for (final table in ['cards', 'notes', 'revlog', 'graves'])
          table: [
            for (final row in database.select(
              'SELECT * FROM $table ORDER BY ${table == 'graves' ? 'oid, type, usn' : 'id'}',
            ))
              row.values.toList(growable: false),
          ],
      };
      final baseline = snapshot();

      Future<CollectionCardBrowserController> browser() async {
        final controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await controller.load();
        await controller.selectBrowserDeck(null);
        await controller.updateMode(BrowserColumnMode.cards);
        return controller;
      }

      void ids(
        CardBrowserSnapshot result,
        List<Int64> expected, {
        required String reason,
      }) {
        expect(
          result.rows.map((row) => row.id.bigValue),
          unorderedEquals(expected.map((id) => BigInt.parse(id.toString()))),
          reason: reason,
        );
      }

      List<Object?> currentConfig() => database
          .select("SELECT * FROM config WHERE key = 'curDeck'")
          .single
          .values
          .toList();

      Future<void> query(
        CollectionCardBrowserController controller,
        String search,
        List<Int64> expected,
      ) async {
        final configBefore = currentConfig();
        final decksBefore = [
          for (final row in database.select('SELECT * FROM decks ORDER BY id'))
            row.values.toList(),
        ];
        ids(await controller.search(search), expected, reason: search);
        expect(currentConfig(), configBefore);
        expect(
          database.select('SELECT * FROM decks ORDER BY id')
              .map((row) => row.values.toList()),
          decksBefore,
        );
        expect(snapshot(), baseline);
      }

      final parentCards = [cardIds[0], cardIds[1], childCard];
      final parentNotes = [noteIds.first, childNote];
      final controller = await browser();
      const current = 'deck:current';

      expect(storage.currentDeckId, parent.id);
      await query(controller, current, parentCards);
      await query(controller, 'deck:"current"', parentCards);
      await query(
        controller,
        '(deck:"current" OR deck:NoSuchDeck) -deck:Default',
        parentCards,
      );
      await query(controller, '-$current', [cardIds.last, decoyCard]);
      await query(controller, current, parentCards);
      ids(
        await controller.selectBrowserDeck(decoy.id),
        [],
        reason: 'unrelated Browser selector intersects collection current deck',
      );
      expect(storage.currentDeckId, parent.id);
      ids(
        await controller.selectBrowserDeck(filtered.id),
        [cardIds[1]],
        reason: 'current matches original deck even in a filtered deck',
      );
      ids(
        await controller.selectBrowserDeck(null),
        parentCards,
        reason: 'clearing the independent selector restores current results',
      );
      expect(storage.currentDeckId, parent.id);

      await controller.updateMode(BrowserColumnMode.notes);
      await query(controller, current, parentNotes);
      await query(controller, '-$current', [noteIds.last, decoyNote]);
      await query(controller, current, parentNotes);
      await controller.updateMode(BrowserColumnMode.cards);
      await query(controller, current, parentCards);

      // Keep the request and Browser selection unchanged. The local mode
      // cache must not reuse the old collection current deck.
      await storage.selectDeck(child.id);
      ids(
        await controller.updateMode(BrowserColumnMode.cards),
        [cardIds[1], childCard],
        reason: 'same mode observes current child deck',
      );
      await query(controller, current, [cardIds[1], childCard]);
      await storage.selectDeck(decoy.id);
      ids(
        await controller.selectBrowserDeck(null),
        [decoyCard],
        reason: 'same Browser selector observes a changed current deck',
      );
      await storage.selectDeck(parent.id);
      ids(
        await controller.updateMode(BrowserColumnMode.cards),
        parentCards,
        reason: 'same mode observes changed collection current deck',
      );

      // A missing selected deck falls back to Default without repairing or
      // otherwise mutating the stored selection.
      final missing = Int64.parseInt('9223372036854775000');
      expect(storage.decks.getDeck(missing), isNull);
      await storage.selectDeck(missing);
      await query(controller, current, [cardIds.last]);
      expect(storage.currentDeckId, missing);

      // Rename the current deck and reuse its old name for the decoy. A stale
      // name would select the wrong deck even with the same current deck ID.
      await storage.selectDeck(parent.id);
      expect(await storage.renameDeck(parent.id, 'Renamed (B)+'), isTrue);
      expect(await storage.renameDeck(decoy.id, 'Study (A)+'), isTrue);
      await query(controller, current, parentCards);
      await query(controller, '-$current', [cardIds.last, decoyCard]);
      await runtime.flushPendingWrites();
      expect(snapshot(), baseline);

      final oldStorage = storage;
      await runtime.close();
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      storage = runtime.storage!;
      expect(storage, isNot(same(oldStorage)));
      expect(storage.currentDeckId, parent.id);
      expect(snapshot(), baseline);
      final reopened = await browser();
      await query(reopened, current, parentCards);
      await query(reopened, '-$current', [cardIds.last, decoyCard]);
      await reopened.updateMode(BrowserColumnMode.notes);
      await query(reopened, 'deck:"current"', parentNotes);
      await query(reopened, '-$current', [noteIds.last, decoyNote]);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'local Browser searches duplicate first fields without mutating SQLite',
    () async {
      final otherType = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((type) => type.isCloze && !type.isImageOcclusion);
      final target = await storage.getOrCreateNormalDeck('Duplicate target');
      final outside = await storage.getOrCreateNormalDeck('Duplicate outside');
      var guidSeed = 100;
      Future<(Int64, List<Int64>)> addFixture(
        models.Notetype type,
        String front,
        String back,
        Int64 deck, {
        int siblingCount = 1,
      }) async {
        final note = models.Note.newNote(
          type,
          randomU64: () => BigInt.from(guidSeed++),
        );
        note
          ..setField(0, front)
          ..setField(1, back)
          ..prepareForUpdate(type, normalizeText: false);
        await storage.addNote(note);
        final cards = <Int64>[];
        for (var ordinal = 0; ordinal < siblingCount; ordinal++) {
          cards.add(
            await storage.addCard(
              models.Card.newCard(
                noteId: note.id,
                templateIdx: 0,
                deckId: deck,
                due: ordinal,
              ),
            ),
          );
        }
        return (note.id, cards);
      }

      const composed = 'café, fruit';
      const decomposed = 'cafe\u0301, fruit';
      final (first, firstCards) = await addFixture(
        basicNotetype,
        '<b>$composed</b>',
        'first back',
        target.id,
        siblingCount: 2,
      );
      final (second, secondCards) = await addFixture(
        basicNotetype,
        composed,
        'other back',
        outside.id,
      );
      final (raw, rawCards) = await addFixture(
        basicNotetype,
        decomposed,
        'raw unicode',
        target.id,
      );
      final (different, differentCards) = await addFixture(
        basicNotetype,
        'different',
        composed,
        target.id,
      );
      final (foreign, foreignCards) = await addFixture(
        otherType,
        composed,
        'other note type',
        target.id,
      );
      final (mediaA, mediaACards) = await addFixture(
        basicNotetype,
        '<img src="dupe-a.png">',
        '',
        target.id,
      );
      final (mediaB, mediaBCards) = await addFixture(
        basicNotetype,
        '<img src="dupe-b.png">',
        '',
        target.id,
      );
      media.files['dupe-a.png'] = [1, 2, 3];
      media.files['dupe-b.png'] = [4, 5, 6];

      // A deliberately colliding checksum is insufficient for equality.
      // Only this disposable fixture is corrupted; production reads nothing
      // but the stored notetype, checksum and full stripped first field.
      final checksum = database.select(
        'SELECT csum FROM notes WHERE id=?',
        [first.toInt()],
      ).single['csum'];
      database.execute('UPDATE notes SET csum=? WHERE id=?', [
        checksum,
        different.toInt(),
      ]);
      expect((await storage.getNote(raw))!.fields.first, decomposed);
      await storage.writeCollectionConfig('normalize_note_text', true);
      await runtime.flushPendingWrites();

      Map<String, List<List<Object?>>> snapshot() => {
        for (final table in [
          'notes', 'cards', 'revlog', 'graves', 'decks', 'config',
        ])
          table: [
            for (final row in database.select(
              'SELECT * FROM $table ORDER BY ${table == 'graves' ? 'oid, type, usn' : table == 'config' ? 'key' : 'id'}',
            ))
              row.values.toList(growable: false),
          ],
      };
      final mediaBaseline = {
        for (final entry in media.files.entries)
          entry.key: List<int>.of(entry.value),
      };
      final knownCards = [
        ...cardIds,
        ...firstCards,
        ...secondCards,
        ...rawCards,
        ...differentCards,
        ...foreignCards,
        ...mediaACards,
        ...mediaBCards,
      ];
      final knownNotes = [
        ...noteIds,
        first,
        second,
        raw,
        different,
        foreign,
        mediaA,
        mediaB,
      ];
      final mid = basicNotetype.id.value;
      String dupe(String text) => '"dupe:$mid,$text"';
      final composedQuery = dupe(composed);
      final decomposedQuery = dupe(decomposed);
      final aQuery = dupe('<img src=\\"dupe-a.png\\">');
      final bQuery = dupe('<img src=\\"dupe-b.png\\">');

      Future<CollectionCardBrowserController> browser() async {
        final controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await controller.load();
        await controller.selectBrowserDeck(null);
        await controller.updateMode(BrowserColumnMode.cards);
        return controller;
      }

      void ids(
        CardBrowserSnapshot result,
        List<Int64> expected,
        String reason,
      ) => expect(
        result.rows.map((row) => row.id.bigValue),
        unorderedEquals(expected.map((id) => BigInt.parse(id.toString()))),
        reason: reason,
      );

      Future<void> query(
        CollectionCardBrowserController controller,
        String search,
        List<Int64> expected,
      ) async {
        final before = snapshot();
        ids(await controller.search(search), expected, search);
        expect(snapshot(), before);
        expect(media.files, mediaBaseline);
        expect(media.moved, isEmpty);
      }

      final controller = await browser();
      final matches = [...firstCards, ...secondCards];
      await query(controller, composedQuery, matches);
      await query(controller, decomposedQuery, matches);
      await query(controller, aQuery, mediaACards);
      await query(controller, bQuery, mediaBCards);
      await query(controller, 'dupe:9223372036854775000,missing', []);
      await query(controller, 'dupe:$mid,missing', []);
      await query(
        controller,
        '(($composedQuery OR $aQuery) -$bQuery)',
        [...matches, ...mediaACards],
      );
      await query(
        controller,
        '-$composedQuery',
        knownCards.where((id) => !matches.contains(id)).toList(),
      );
      await query(controller, composedQuery, matches);
      ids(
        await controller.selectBrowserDeck(target.id),
        firstCards,
        'independent Browser deck intersection',
      );
      ids(
        await controller.selectBrowserDeck(outside.id),
        secondCards,
        'outside deck intersection',
      );
      ids(await controller.selectBrowserDeck(null), matches, 'all decks');

      await controller.updateMode(BrowserColumnMode.notes);
      await query(controller, composedQuery, [first, second]);
      await query(controller, '($composedQuery OR $aQuery)', [
        first, second, mediaA,
      ]);
      await query(
        controller,
        '-$composedQuery',
        knownNotes.where((id) => id != first && id != second).toList(),
      );

      await storage.writeCollectionConfig('normalize_note_text', false);
      await query(controller, decomposedQuery, [raw]);
      await query(controller, composedQuery, [first, second]);
      await storage.writeCollectionConfig('normalize_note_text', true);
      await query(controller, decomposedQuery, [first, second]);

      // The real storage edit is independent of this browser. Its next
      // unchanged mode or selector request must resolve fresh note IDs.
      final edited = (await storage.getNote(second))!..setField(0, 'edited');
      edited.prepareForUpdate(basicNotetype, normalizeText: true);
      await storage.updateNote(edited);
      final afterEdit = snapshot();
      ids(
        await controller.updateMode(BrowserColumnMode.notes),
        [first],
        'unchanged mode refreshes duplicate context after note edit',
      );
      expect(snapshot(), afterEdit);
      ids(
        await controller.selectBrowserDeck(null),
        [first],
        'unchanged browser selector refreshes duplicate context',
      );
      expect(snapshot(), afterEdit);
      await query(controller, composedQuery, [first]);
      await query(controller, 'dupe:$mid,edited', [second]);
      await runtime.flushPendingWrites();

      final persisted = snapshot();
      final oldStorage = storage;
      await runtime.close();
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      storage = runtime.storage!;
      expect(storage, isNot(same(oldStorage)));
      expect(snapshot(), persisted);
      final reopened = await browser();
      await query(reopened, composedQuery, firstCards);
      await query(reopened, decomposedQuery, firstCards);
      await query(reopened, aQuery, mediaACards);
      await query(reopened, bQuery, mediaBCards);
      await query(reopened, 'dupe:$mid,edited', secondCards);
      await reopened.updateMode(BrowserColumnMode.notes);
      await query(reopened, composedQuery, [first]);
      await query(reopened, 'dupe:$mid,edited', [second]);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'local Browser resolves named field ordinals in real SQLite after reopen',
    () async {
      final types = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final reversed = types.firstWhere(
        (type) =>
            type.templates.length == 2 &&
            type.fields.length == 2 &&
            type.fields[0].name == 'Front' &&
            type.fields[1].name == 'Back',
      );
      // No notes of this type exist yet. Exchange field names in the disposable
      // fixture before inserting notes; both template field names still exist.
      for (final (ordinal, name) in [
        (0, '__local_field_fixture_swap__'),
        (1, 'Front'),
        (0, 'Back'),
      ]) {
        database.execute('UPDATE fields SET name=? WHERE ntid=? AND ord=?', [
          name,
          reversed.id.value.toInt(),
          ordinal,
        ]);
      }
      final swapped = (await storage.getNotetypesByIds([reversed.id])).single;
      expect(swapped.fields.map((field) => field.name), ['Back', 'Front']);
      expect(swapped.fields.map((field) => field.ord), [0, 1]);

      final target = await storage.getOrCreateNormalDeck('Field target');
      final outside = await storage.getOrCreateNormalDeck('Field outside');
      var guidSeed = 300;
      Future<(Int64, List<Int64>)> addFixture(
        models.Notetype type,
        String front,
        String back,
        Int64 deck, {
        int siblings = 1,
      }) async {
        final note = models.Note.newNote(
          type,
          randomU64: () => BigInt.from(guidSeed++),
        );
        for (var index = 0; index < type.fields.length; index++) {
          note.setField(
            index,
            type.fields[index].name == 'Front' ? front : back,
          );
        }
        note.prepareForUpdate(type, normalizeText: false);
        await storage.addNote(note);
        final cards = <Int64>[];
        for (var index = 0; index < siblings; index++) {
          cards.add(
            await storage.addCard(
              models.Card.newCard(
                noteId: note.id,
                templateIdx: 0,
                deckId: deck,
                due: index,
              ),
            ),
          );
        }
        return (note.id, cards);
      }

      final (first, firstCards) = await addFixture(
        basicNotetype,
        'needle',
        'alpha',
        target.id,
        siblings: 2,
      );
      final (second, secondCards) = await addFixture(
        swapped,
        'needle',
        'beta',
        outside.id,
      );
      final (wrongBasic, wrongBasicCards) = await addFixture(
        basicNotetype,
        'other',
        'needle',
        target.id,
      );
      final (wrongSwapped, wrongSwappedCards) = await addFixture(
        swapped,
        'other',
        'needle',
        outside.id,
      );
      final (blank, blankCards) = await addFixture(
        basicNotetype,
        '',
        'needle',
        target.id,
      );
      final (accent, accentCards) = await addFixture(
        swapped,
        'Café',
        'alpha',
        outside.id,
      );
      await runtime.flushPendingWrites();

      Map<String, List<List<Object?>>> snapshot() => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid, type'),
          ('notetypes', 'id'),
          ('fields', 'ntid, ord'),
          ('templates', 'ntid, ord'),
        ])
          table: [
            for (final row in database.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
      final knownCards = [
        ...cardIds,
        ...firstCards,
        ...secondCards,
        ...wrongBasicCards,
        ...wrongSwappedCards,
        ...blankCards,
        ...accentCards,
      ];
      final knownNotes = [
        ...noteIds,
        first,
        second,
        wrongBasic,
        wrongSwapped,
        blank,
        accent,
      ];
      final matches = [...firstCards, ...secondCards];

      Future<CollectionCardBrowserController> browser() async {
        final controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await controller.load();
        await controller.selectBrowserDeck(null);
        await controller.updateMode(BrowserColumnMode.cards);
        return controller;
      }

      void ids(
        CardBrowserSnapshot result,
        List<Int64> expected,
        String reason,
      ) => expect(
        result.rows.map((row) => row.id.bigValue),
        unorderedEquals(expected.map((id) => BigInt.parse(id.toString()))),
        reason: reason,
      );

      Future<void> query(
        CollectionCardBrowserController controller,
        String search,
        List<Int64> expected,
      ) async {
        final before = snapshot();
        ids(await controller.search(search), expected, search);
        expect(snapshot(), before);
      }

      final controller = await browser();
      await query(controller, 'Front:needle', matches);
      await query(controller, 'fRoNt:needle', matches);
      await query(controller, 'Fro*:need*', matches);
      await query(controller, '*:needle', [
        ...matches,
        ...wrongBasicCards,
        ...wrongSwappedCards,
        ...blankCards,
      ]);
      await query(controller, 'UnknownField:needle', []);
      await query(controller, 'Front:', blankCards);
      await query(
        controller,
        '-Front:',
        knownCards.where((id) => !blankCards.contains(id)).toList(),
      );
      await query(controller, r'Front:re:^needle$', matches);
      await query(controller, 'Front:nc:Cafe', accentCards);
      await query(
        controller,
        '(Front:needle OR Front:nc:Cafe) -Back:alpha',
        secondCards,
      );
      await query(
        controller,
        '-Front:needle',
        knownCards.where((id) => !matches.contains(id)).toList(),
      );
      await query(controller, 'Front:needle', matches);
      ids(
        await controller.selectBrowserDeck(target.id),
        firstCards,
        'target deck',
      );
      ids(
        await controller.selectBrowserDeck(outside.id),
        secondCards,
        'outside deck',
      );
      ids(await controller.selectBrowserDeck(null), matches, 'all decks');

      await controller.updateMode(BrowserColumnMode.notes);
      await query(controller, 'Front:needle', [first, second]);
      await query(controller, 'Front:', [blank]);
      await query(
        controller,
        '-Front:',
        knownNotes.where((id) => id != blank).toList(),
      );
      await query(controller, 'Front:nc:Cafe', [accent]);
      await query(controller, '(Front:needle OR Front:nc:Cafe) -Back:alpha', [
        second,
      ]);
      await query(controller, '*:needle', [
        first,
        second,
        wrongBasic,
        wrongSwapped,
        blank,
      ]);
      await query(controller, 'Front:needle', [first, second]);

      final edited = (await storage.getNote(first))!..setField(0, 'edited');
      edited.prepareForUpdate(basicNotetype, normalizeText: false);
      await storage.updateNote(edited);
      final afterEdit = snapshot();
      ids(await controller.updateMode(BrowserColumnMode.notes), [
        second,
      ], 'same mode refreshes named-field search after external edit');
      expect(snapshot(), afterEdit);
      ids(await controller.selectBrowserDeck(null), [
        second,
      ], 'same selector refreshes named-field search');
      expect(snapshot(), afterEdit);
      await query(controller, 'Front:edited', [first]);
      await runtime.flushPendingWrites();
      final persisted = snapshot();
      final oldStorage = storage;
      await runtime.close();
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      storage = runtime.storage!;
      expect(storage, isNot(same(oldStorage)));
      expect(snapshot(), persisted);
      final reopened = await browser();
      await query(reopened, 'Front:needle', secondCards);
      await query(reopened, 'Front:edited', firstCards);
      await query(reopened, 'Front:', blankCards);
      await query(reopened, 'Front:nc:Cafe', accentCards);
      await reopened.updateMode(BrowserColumnMode.notes);
      await query(reopened, 'Front:needle', [second]);
      await query(reopened, 'Front:edited', [first]);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'named field search cannot publish rows across a same-profile reopen',
    () async {
      final prefs = _FieldSearchColumnBarrier();
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: prefs,
      );
      await controller.load();
      await controller.selectBrowserDeck(null);
      await controller.updateMode(BrowserColumnMode.cards);
      prefs.armed.complete();
      final pending = controller.search('Front:Question*');
      final rejected = expectLater(pending, throwsStateError);
      try {
        // The real catalog/search and row reads are complete; only the column
        // preference read is paused before snapshot publication.
        await prefs.entered.future.timeout(const Duration(seconds: 10));
        final previous = storage;
        await runtime.close();
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        storage = runtime.storage!;
        expect(storage, isNot(same(previous)));
        final changed = (await storage.getNote(noteIds.first))!
          ..setField(0, 'Changed after reopen');
        changed.prepareForUpdate(basicNotetype, normalizeText: false);
        await storage.updateNote(changed);
      } finally {
        prefs.release.complete();
      }
      await rejected;
      final fresh = await controller.search('Front:Question*');
      expect(fresh.rows.map((row) => row.id.bigValue), [
        BigInt.parse(cardIds.last.toString()),
      ]);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('empty cards distinguish missing cloze and rendering failure', () async {
    final repository = CollectionDeckPickerRepository(runtime);
    final type = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((t) => t.isCloze && !t.isImageOcclusion);
    final editor = CollectionCardBrowserController(runtime);
    final id = noteIds.last;
    final request = (await editor.prepareConversion(id, type.id.value)).input;
    await editor.changeExistingNoteType(
      mapping: request,
      noteId: id,
      newNotetypeId: type.id.value,
      fields: ['{{c2::hidden}}', 'extra'],
      tags: [],
    );
    expect((await repository.loadEmptyCards()).notes, isEmpty);
    database.execute('UPDATE notes SET flds=? WHERE id=?', [
      '{{c1::hidden}}\x1fextra', id.toInt(),
    ]);
    final report = await repository.loadEmptyCards();
    expect(report.notes.single.cardIds.single, cardIds.last);
    final config = notetypes_proto.Notetype_Template_Config.fromBuffer(
      basicNotetype.templates.first.config.writeToBuffer(),
    )..qFormat = '{{unknown:Front}}';
    database.execute('UPDATE templates SET config=? WHERE ntid=?', [
      Uint8List.fromList(config.writeToBuffer()), basicNotetype.id.value.toInt(),
    ]);
    await expectLater(repository.deleteEmptyCards(report, preserveNotes: false), throwsStateError);
    expect(await storage.getCard(cardIds.last), isNotNull);
  });

  test('SQLite empty cards revalidate, preserve, delete and undo', () async {
    final repository = CollectionDeckPickerRepository(runtime);
    expect(repository.isEmptyCardsAvailable, isTrue);
    expect((await repository.loadEmptyCards()).notes, isEmpty);
    database.execute('UPDATE notes SET flds=? WHERE id=?', ['\x1fAnswer', noteIds.first.toInt()]);
    final report = await repository.loadEmptyCards();
    expect(report.notes.single.cardIds, hasLength(2));
    expect(await repository.deleteEmptyCards(report, preserveNotes: true), 1);
    expect(await storage.allCardsOfNote(noteIds.first), hasLength(1));
    await expectLater(repository.deleteEmptyCards(report, preserveNotes: false), throwsStateError);
    final next = await repository.loadEmptyCards();
    expect(await repository.deleteEmptyCards(next, preserveNotes: false), 1);
    expect(await storage.getNote(noteIds.first), isNull);
    await repository.undoLastCollectionOperation();
    expect(await storage.allCardsOfNote(noteIds.first), hasLength(1));
    await repository.undoLastCollectionOperation();
    expect(await storage.allCardsOfNote(noteIds.first), hasLength(2));
  });

  test('late search cannot replace the current browser snapshot', () async {
    await checkOverlappingSearch(runtime, 'nid:${noteIds.last}');
  });

  test('restore rejects a report from a closed collection', () async {
    final report = await CollectionStatisticsMediaProvider(runtime)
        .checkMedia();
    await runtime.close();
    await expectLater(report.restoreLocal!(), throwsStateError);
  });

  test('media purge holds note mutations until deletion finishes', () async {
    final note = (await storage.getNote(noteIds.first))!;
    final locked = Completer<void>();
    final release = Completer<void>();
    final purge = storage.withStableMediaReferences(() async {
      locked.complete();
      await release.future;
    });
    await locked.future;
    var edited = false;
    final edit = storage.updateNote(note).then((_) => edited = true);
    await Future<void>.delayed(Duration.zero);
    expect(edited, isFalse);
    release.complete();
    await purge;
    await edit;
    expect(edited, isTrue);
  });

  test('field video references protect files and identify missing notes', () async {
    final config = notetypes_proto.Notetype_Template_Config.fromBuffer(
      basicNotetype.templates.first.config.writeToBuffer(),
    )..qFormat = '[video:{{Front}}]<img src="logo.png">';
    database.execute('UPDATE templates SET config=? WHERE ntid=?', [
      Uint8List.fromList(config.writeToBuffer()), basicNotetype.id.value.toInt(),
    ]);
    for (var i = 0; i < noteIds.length; i++) {
      database.execute('UPDATE notes SET flds=? WHERE id=?', [
        'clip$i.mp4\x1fAnswer', noteIds[i].toInt(),
      ]);
    }
    media.files['clip0.mp4'] = [1];
    final report = await CollectionStatisticsMediaProvider(runtime).checkMedia();
    expect(report.unused, isNot(contains('clip0.mp4')));
    expect(report.missing, contains('clip1.mp4'));
    expect(report.missing, contains('logo.png'));
    expect(await report.tagLocal!('missing-video'), 1);
    expect((await storage.getNote(noteIds.first))!.tags, isEmpty);
    expect((await storage.getNote(noteIds.last))!.tags, contains('missing-video'));
  });

  test(
    'tag missing files once, reject stale reports and support undo',
    () async {
      final provider = CollectionStatisticsMediaProvider(runtime);
      final note = (await storage.getNote(noteIds.first))!;
      note.setField(0, '[sound:lost.mp3]');
      note.prepareForUpdate(basicNotetype, normalizeText: false);
      await storage.updateNote(note);
      final report = await provider.checkMedia();
      expect(report.missing, contains('lost.mp3'));
      expect(await report.tagLocal!('missing-media'), 1);
      expect((await storage.getNote(note.id))!.tags, contains('missing-media'));
      expect((await storage.getNote(noteIds.last))!.tags, isEmpty);
      expect(await report.tagLocal!('missing-media'), 0);
      await storage.undoLastCollectionOperation();
      expect((await storage.getNote(note.id))!.tags, isEmpty);
      note.setField(0, 'fixed');
      note.prepareForUpdate(basicNotetype, normalizeText: false);
      await storage.updateNote(note);
      await expectLater(report.tagLocal!('missing-media'), throwsStateError);
    },
  );

  test('batch conversion explains incompatible cloze histories', () async {
    final type = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((t) => t.isCloze && !t.isImageOcclusion);
    final editor = CollectionCardBrowserController(runtime);
    final id = noteIds.last;
    final mapping = (await editor.prepareConversion(id, type.id.value)).input;
    await editor.changeExistingNoteType(
      mapping: mapping, noteId: id, newNotetypeId: type.id.value,
      fields: ['{{c1::a}} {{c2::b}}', 'extra'], tags: [],
    );
    await editor.load();
    await editor.updateMode(BrowserColumnMode.notes);
    final plan = await editor.previewConversion(
      [BrowserRowId.bigInt(BigInt.parse(id.toString()))],
      basicNotetype.id.value.toString(), (info) async => info.input,
    );
    await expectLater(plan.apply(), throwsA(isA<UnsafeClozeConversion>()));
    expect(await storage.allCardsOfNote(id), hasLength(2));
  });

  test('SQLite batch conversion previews, rolls back and undoes together', () async {
    database.execute('delete from cards where id=?', [cardIds[1].toInt()]);
    final editor = CollectionCardBrowserController(runtime, preferences: preferences);
    await editor.load();
    await editor.updateMode(BrowserColumnMode.notes);
    final target = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((e) => e.templates.length == 2);
    final rows = [for (final id in noteIds) BrowserRowId.bigInt(BigInt.parse(id.toString()))];
    final input = target.id.value.toString();
    database.execute('INSERT INTO revlog VALUES(1,?,-1,3,1,0,2500,100,1)', [cardIds.last.toInt()]);
    List<List<Object?>> snapshot(String table) => [
      for (final row in database.select('select * from $table order by id')) row.values.toList(),
    ];
    final original = snapshot('cards'), history = snapshot('revlog');
    await expectLater(editor.previewConversion(
      [...rows, BrowserRowId.bigInt(BigInt.from(123))], input, (info) async => info.input,
    ), throwsStateError);
    final changedCards = await editor.previewConversion(rows, input, (info) async => info.input);
    database.execute('update cards set ord=1 where id=?',[cardIds.last.toInt()]);
    await expectLater(changedCards.apply(), throwsStateError);
    database.execute('update cards set ord=0 where id=?',[cardIds.last.toInt()]);
    await expectLater(
      editor.previewConversion(rows, basicNotetype.id.value.toString(), (info) async => info.input),
      throwsA(isA<IncompatibleNoteTypes>()),
    );
    final single = (await editor.prepareConversion(noteIds.first, target.id.value)).input;
    database.execute('update notes set tags=? where id=?', [' Newer ',noteIds.first.toInt()]);
    final cancel = await editor.previewConversion(rows, input, (_) async => null);
    expect(cancel.notes, 0);
    await expectLater(editor.changeExistingNoteType(
      mapping: single, noteId: noteIds.first, newNotetypeId: target.id.value,
      fields: ['stale', 'fields'], tags: [],
    ), throwsStateError);
    final stale = await editor.previewConversion(rows, input, (info) async => info.input);
    expect(stale.notes, 2);
    database.execute('update notes set tags=? where id=?', [' Changed ',noteIds.last.toInt()]);
    await expectLater(stale.apply(), throwsStateError);
    expect((await storage.getNote(noteIds.first))!.notetypeId,basicNotetype.id.value);
    expect(snapshot('cards'), original);
    expect(snapshot('revlog'), history);
    final plan = await editor.previewConversion(rows, input, (info) async => info.input);
    await plan.apply();
    for (final id in noteIds) {
      expect((await storage.getNote(id))!.notetypeId, target.id.value);
      expect(await storage.allCardsOfNote(id),hasLength(2));
    }
    await editor.undoLastCollectionOperation();
    expect(snapshot('cards'), original);
    expect(snapshot('revlog'), history);
    for (final id in noteIds) {
      expect((await storage.getNote(id))!.notetypeId, basicNotetype.id.value);
      expect(await storage.allCardsOfNote(id),hasLength(1));
    }
  });

  test(
    'SQLite conversion preserves mapped history and rejects stale mappings',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final target = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((e) => e.templates.length == 2);
      final id = noteIds.last;
      final request = (await controller.prepareConversion(
        id,
        target.id.value,
      )).input;
      final stale = (await controller.prepareConversion(
        noteIds.first,
        target.id.value,
      )).input;
      final result = await controller.changeExistingNoteType(
        mapping: request,
        noteId: id,
        newNotetypeId: target.id.value,
        fields: ['front', 'back'],
        tags: ['tag'],
      );
      expect(result.notetypeId, target.id.value);
      expect(result.values.first, 'front');
      final cards = await storage.allCardsOfNote(id);
      expect(cards.length, 2);
      expect(cards.firstWhere((e) => e.templateIdx == 0).id, cardIds.last);
      await expectLater(
        controller.changeExistingNoteType(
          mapping: stale,
          noteId: noteIds.first,
          newNotetypeId: target.id.value,
          fields: ['a', 'b'],
          tags: [],
        ),
        throwsStateError,
      );
      await storage.undoLastCollectionOperation();
      expect((await storage.getNote(id))!.notetypeId, basicNotetype.id.value);
      expect((await storage.allCardsOfNote(id)).single.id, cardIds.last);
    },
  );
  test(
    'SQLite template insertion remaps existing cards and restores stock',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final id = basicNotetype.id.value;
      final original = await controller.loadNotetypeTemplates(id);
      final edit = original.copyWith(
        templates: [
          const CardTemplateEditorTemplate(
            name: 'Extra',
            question: '{{Back}}',
            answer: '{{Front}}',
          ),
          ...original.templates,
        ],
      );
      await controller.saveNotetypeTemplates(edit);
      final cards = await storage.allCardsOfNote(noteIds.last);
      expect(cards.length, 2);
      expect(cards.firstWhere((e) => e.templateIdx == 1).id, cardIds.last);
      await expectLater(
        controller.restoreNotetypeToStock(id),
        throwsUnsupportedError,
      );
      final after = await controller.loadNotetypeTemplates(id);
      expect(after.canRestoreStock, isFalse);
      await controller.saveNotetypeTemplates(
        after.copyWith(
          templates: [
            after.templates.last.copyWith(
              deck: Int64.ONE,
              browserQ: "override",
              browserA: "override",
            ),
          ],
        ),
      );
      await controller.restoreNotetypeToStock(id);
      expect(
        (await storage.allCardsOfNote(noteIds.last)).single.id,
        cardIds.last,
      );
      expect((await controller.loadNotetypeTemplates(id)).templates.length, 1);
      final restored = (await controller.loadNotetypeTemplates(id))
          .templates
          .single;
      expect(restored.deck, Int64.ZERO);
      expect(restored.browserQ, isEmpty);
      expect(restored.browserA, isEmpty);
      await storage.undoLastCollectionOperation();
      await storage.undoLastCollectionOperation();
      expect((await storage.allCardsOfNote(noteIds.last)).length, 2);
    },
  );

  test('conversion refuses a concurrent edit under the same schema', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    final target = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((e) => e.templates.length == 2);
    final id = noteIds.last;
    final request = (await controller.prepareConversion(
      id,
      target.id.value,
    )).input;
    final original = await controller.loadNote(id);
    final other = (await storage.getNote(id))!..setField(0, 'other');
    await storage.updateExistingNote(other);
    await expectLater(
      controller.changeExistingNoteType(
        mapping: request,
        noteId: id,
        newNotetypeId: target.id.value,
        fields: ['a', 'b'],
        tags: [],
      ),
      throwsStateError,
    );
    final lateMapping = (await controller.prepareConversion(
      id,
      target.id.value,
    )).input;
    await expectLater(
      controller.changeExistingNoteType(
        original: original,
        mapping: lateMapping,
        noteId: id,
        newNotetypeId: target.id.value,
        fields: ['a', 'b'],
        tags: [],
      ),
      throwsStateError,
    );
    expect((await storage.getNote(id))!.fields.first, 'other');
  });
  test(
    'stock cloze restoration preserves template name and deletion ordinals',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final type = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((e) => e.isCloze && !e.isImageOcclusion);
      database.execute("UPDATE templates SET name='Renamed' WHERE ntid=?", [
        type.id.value.toInt(),
      ]);
      final doc = await controller.loadNotetypeTemplates(type.id.value);
      expect(doc.canRestoreStock, isTrue);
      await controller.restoreNotetypeToStock(type.id.value);
      expect(
        (await controller.loadNotetypeTemplates(type.id.value))
            .templates
            .single
            .name,
        'Renamed',
      );
    },
  );

  for (final reversed in [false, true, null]) {
    test(
      'conversion of a lone c2 preserves the card and its review (reversed: $reversed)',
      () async {
        final type = (await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        )).firstWhere((t) => t.isCloze);
        final note = models.Note.newNote(
          type,
          randomU64: () => BigInt.from(988),
        );
        note.setField(0, 'Sample {{c2::hidden}}');
        note.setField(1, 'answer');
        note.prepareForUpdate(type, normalizeText: false);
        await storage.addNote(note);
        final cid = await storage.addCard(
          models.Card.newCard(
            noteId: note.id,
            templateIdx: 1,
            deckId: Int64.ONE,
            due: 0,
          ),
        );
        final editor = CollectionCardBrowserController(runtime);
        database.execute("INSERT INTO revlog VALUES(1,?,-1,3,1,0,2500,100,1)", [
          cid.toInt(),
        ]);
        final target = reversed != false
            ? (await storage.getNotetypesByIds(
                    await storage.getAllNotetypeIds(),
                  ))
                  .firstWhere(
                    (t) =>
                        t.templates.length == 2 &&
                        t.fields.length == (reversed == true ? 2 : 3),
                  )
                  .id
                  .value
            : basicNotetype.id.value;
        final mapping = (await editor.prepareConversion(note.id, target)).input;
        await editor.changeExistingNoteType(
          mapping: mapping,
          noteId: note.id,
          newNotetypeId: target,
          fields: note.fields,
          tags: [],
        );
        final card = (await storage.allCardsOfNote(note.id))
            .singleWhere((c) => c.id == cid);
        expect(card.id, cid);
        expect(card.templateIdx, reversed == true ? 1 : 0);
        expect(
          await storage.queryInt(
            'SELECT count(*) FROM revlog JOIN cards ON cards.id=revlog.cid',
          ),
          1,
        );
      },
    );
  }
  test(
    'SQLite editor inserts media without replacing an existing image',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      expect(controller.canInsertImages, isTrue);
      Future<String> add(int n) =>
          controller.addImage(PickedNoteImage(name: 'a.png', bytes: [n]));
      expect(await add(1), 'a.png');
      expect(await add(2), 'a_1.png');
      expect(await (await controller.readPreviewMedia('a.png'))!.single, [1]);
      media.fail = true;
      await expectLater(add(3), throwsStateError);
      expect(media.files.keys, unorderedEquals(['a.png', 'a_1.png']));
    },
  );
  test('abandoned crop cleanup verifies owner, bytes and references', () async {
    final editor = CollectionCardBrowserController(runtime);
    final image = PickedNoteImage(name: 'crop.png', bytes: [1]);
    final name = await editor.addImage(image);
    await editor.discardUnusedMask(Object(), name, image);
    media.files[name] = [2];
    await editor.discardUnusedMask(storage, name, image);
    media.files[name] = [1];
    database.execute('UPDATE notes SET flds = ?', ['<img src="crop.png">\x1fA']);
    await editor.discardUnusedMask(storage, name, image);
    expect(media.moved, isEmpty);
    database.execute('UPDATE notes SET flds = ?', ['Q\x1fA']);
    await editor.discardUnusedMask(storage, name, image);
    expect(media.moved, [name]);
  });

  test('Basic card follows the only deletion c2 during conversion', () async {
    final type = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((t) => t.isCloze && !t.isImageOcclusion);
    final editor = CollectionCardBrowserController(runtime);
    final id = noteIds.last;
    final request = (await editor.prepareConversion(id, type.id.value)).input;
    await editor.changeExistingNoteType(
      mapping: request,
      noteId: id,
      newNotetypeId: type.id.value,
      fields: ['{{c2::hidden}}', 'extra'],
      tags: [],
    );
    final card = (await storage.allCardsOfNote(id)).single;
    expect(card.id, cardIds.last);
    expect(card.templateIdx, 1);
  });
  test(
    'empty normal and cloze types have previews without persisted samples',
    () async {
      final editor = CollectionCardBrowserController(runtime);
      final types = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      for (final type in [
        types.firstWhere((t) => t.templates.length == 2),
        types.firstWhere((t) => t.isCloze && !t.isImageOcclusion),
      ]) {
        final draft = await editor.loadNotetypeTemplates(type.id.value);
        final preview = await editor.previewNotetypeTemplate(draft, 0);
        expect(preview.question, isNotEmpty);
        expect(
          preview.answer,
          contains(type.fields[type.isCloze ? 0 : 1].name),
        );
        expect(
          await storage.queryInt(
            'SELECT count(*) FROM notes WHERE mid=${type.id.value}',
          ),
          0,
        );
      }
    },
  );

  test('SQLite preview uses the actual c2 deletion', () async {
    final type = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((t) => t.isCloze);
    final note = models.Note.newNote(type, randomU64: () => BigInt.from(988));
    note.setField(0, 'Sample {{c2::hidden}}');
    note.prepareForUpdate(type, normalizeText: false);
    await storage.addNote(note);
    await storage.addCard(
      models.Card.newCard(
        noteId: note.id,
        templateIdx: 1,
        deckId: Int64.ONE,
        due: 0,
      ),
    );
    final editor = CollectionCardBrowserController(runtime);
    final draft = await editor.loadNotetypeTemplates(type.id.value);
    expect(draft.isCloze, isTrue);
    await expectLater(
      editor.previewNotetypeTemplate(
        draft.copyWith(
          templates: [
            draft.templates.first.copyWith(question: "{{cloze:Text}}{{c1}}"),
          ],
        ),
        0,
      ),
      throwsA(isA<SampleTemplateIssue>()),
    );
    final preview = await editor.previewNotetypeTemplate(
      draft.copyWith(
        templates: [
          draft.templates.first.copyWith(question: "{{cloze:Text}}{{c2}}"),
        ],
      ),
      0,
    );
    expect(preview.question, contains('Sample'));
    expect(preview.answer, contains('hidden'));
  });
  test(
    'SQLite template format edits persist without changing card identity',
    () async {
      var controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final original = await controller.loadNotetypeTemplates(
        basicNotetype.id.value,
      );
      expect(controller.canSave, isTrue);
      expect(controller.saveUnavailableMessage, isNull);
      expect(original.canManageTemplates, isTrue);
      expect(original.canRestoreStock, isTrue);
      final cardsBefore = [
        for (final noteId in noteIds) await storage.allCardsOfNote(noteId),
      ].expand((cards) => cards).map((card) => card.id).toList();
      final templateIdsBefore = basicNotetype.templates
          .map((template) => template.config.id)
          .toList();
      final reviewCountBefore = await storage.queryInt(
        'SELECT count(*) FROM revlog',
      );
      final edited = original.copyWith(
        styling: '.card { color: purple; }',
        templates: [
          for (var index = 0; index < original.templates.length; index++)
            original.templates[index].copyWith(
              deck: Int64.ONE,
              browserQ: "{{Back}} browse",
              browserA: "{{Back}} browse",
              question: index == 0 ? '{{Front}} <b>edited</b>' : null,
              answer: index == 0 ? '{{FrontSide}} {{Back}}' : null,
            ),
        ],
      );
      await controller.saveNotetypeTemplates(edited);

      await runtime.close();
      runtime = CollectionRuntime(
        locationForProfile: (_) async => '${directory.path}/collection.anki2',
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (location) => database = sqlite.sqlite3.open(location),
        ),
      );
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      storage = runtime.storage!;
      controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );

      final saved = await controller.loadNotetypeTemplates(
        basicNotetype.id.value,
      );
      expect(saved.styling, '.card { color: purple; }');
      expect(saved.templates.first.deck, Int64.ONE);
      expect(saved.templates.first.browserQ, "{{Back}} browse");
      expect(saved.templates.first.browserA, "{{Back}} browse");
      expect(saved.templates.first.question, '{{Front}} <b>edited</b>');
      expect(saved.templates.first.answer, '{{FrontSide}} {{Back}}');
      final rows = await controller.load();
      final preview = await controller.loadPreview(
        selectedRows: [rows.rows.first.id],
      );
      final question = preview.cards.first.questionHtml;
      expect(question, contains('.card { color: purple; }'));
      expect(question, contains('edited'));
      expect(question, isNot(contains(' browse')));
      expect(preview.cards.first.answerHtml, contains('edited'));

      expect(
        (await storage.getNotetypesByIds([basicNotetype.id])).single.id.value,
        basicNotetype.id.value,
      );
      expect(
        (await storage.getNotetypesByIds([basicNotetype.id])).single.templates
            .map((template) => template.config.id),
        templateIdsBefore,
      );
      expect(
        [for (final noteId in noteIds) await storage.allCardsOfNote(noteId)]
            .expand((cards) => cards)
            .map((card) => card.id)
            .toList(),
        cardsBefore,
      );
      expect(
        await storage.queryInt('SELECT count(*) FROM revlog'),
        reviewCountBefore,
      );

      database.execute('''
CREATE TRIGGER fail_template_edit BEFORE UPDATE ON templates
WHEN NEW.ord = 0 BEGIN SELECT RAISE(ABORT, 'intentional template failure'); END
''');
      final failedEdit = saved.copyWith(
        styling: '.card { color: orange; }',
        templates: [
          saved.templates.first.copyWith(question: 'partial update'),
          ...saved.templates.skip(1),
        ],
      );
      await expectLater(
        controller.saveNotetypeTemplates(failedEdit),
        throwsA(isA<Exception>()),
      );
      database.execute('DROP TRIGGER fail_template_edit');
      final afterRollback = await controller.loadNotetypeTemplates(
        basicNotetype.id.value,
      );
      expect(afterRollback.styling, saved.styling);
      expect(
        afterRollback.templates.first.question,
        saved.templates.first.question,
      );

      final expectedBeforeConcurrentEdit = (await storage.getNotetypesByIds([
        basicNotetype.id,
      ])).single;
      final concurrentConfig = notetypes_proto.Notetype_Config.fromBuffer(
        expectedBeforeConcurrentEdit.config.writeToBuffer(),
      )..css = 'concurrent css';
      final concurrentTemplate = expectedBeforeConcurrentEdit.templates.first;
      final concurrentTemplateConfig =
          notetypes_proto.Notetype_Template_Config.fromBuffer(
            concurrentTemplate.config.writeToBuffer(),
          )..qFormat = 'concurrent question';
      database.execute('UPDATE notetypes SET config = ? WHERE id = ?', [
        Uint8List.fromList(concurrentConfig.writeToBuffer()),
        basicNotetype.id.value.toInt(),
      ]);
      database.execute(
        'UPDATE templates SET config = ? WHERE ntid = ? AND ord = ?',
        [
          Uint8List.fromList(concurrentTemplateConfig.writeToBuffer()),
          basicNotetype.id.value.toInt(),
          concurrentTemplate.ord,
        ],
      );
      final staleUpdate = models.Notetype.fromProto(
        notetypes_proto.Notetype.fromBuffer(
          expectedBeforeConcurrentEdit.toProto().writeToBuffer(),
        ),
      )..config.css = 'stale css';
      staleUpdate.templates.first.config.qFormat = 'stale question';
      await expectLater(
        storage.updateNotetypeTemplateFormats(
          expected: expectedBeforeConcurrentEdit,
          edited: staleUpdate,
        ),
        throwsA(isA<StateError>()),
      );
      final preservedConcurrent = (await storage.getNotetypesByIds([
        basicNotetype.id,
      ])).single;
      expect(preservedConcurrent.config.css, 'concurrent css');
      expect(
        preservedConcurrent.templates.first.config.qFormat,
        'concurrent question',
      );

      database.execute('UPDATE notetypes SET name = ? WHERE id = ?', [
        'Renamed elsewhere',
        basicNotetype.id.value.toInt(),
      ]);
      await expectLater(
        controller.saveNotetypeTemplates(afterRollback),
        throwsA(isA<StateError>()),
      );
      database.execute('DELETE FROM notetypes WHERE id = ?', [
        basicNotetype.id.value.toInt(),
      ]);
      await expectLater(
        controller.saveNotetypeTemplates(afterRollback),
        throwsA(isA<StateError>()),
      );
    },
  );

  test(
    'SQLite format edits are undoable and redoable without card changes',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final original = await controller.loadNotetypeTemplates(
        basicNotetype.id.value,
      );
      final cardsBefore = [
        for (final noteId in noteIds) await storage.allCardsOfNote(noteId),
      ].expand((cards) => cards).map((card) => card.id).toList();
      final edited = original.copyWith(styling: '.card { color: teal; }');

      await controller.saveNotetypeTemplates(edited);
      expect(storage.canUndoCollectionOperation, isTrue);
      await storage.undoLastCollectionOperation();
      expect(
        (await controller.loadNotetypeTemplates(basicNotetype.id.value))
            .styling,
        original.styling,
      );
      await storage.redoLastCollectionOperation();
      expect(
        (await controller.loadNotetypeTemplates(basicNotetype.id.value))
            .styling,
        '.card { color: teal; }',
      );
      expect(
        [for (final noteId in noteIds) await storage.allCardsOfNote(noteId)]
            .expand((cards) => cards)
            .map((card) => card.id)
            .toList(),
        cardsBefore,
      );
    },
  );

  test(
    'SQLite preview renders the edited Q/A with existing renderer',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final original = await controller.loadNotetypeTemplates(
        basicNotetype.id.value,
      );
      final edited = original.copyWith(
        styling: 'preview css',
        templates: [
          original.templates.first.copyWith(
            question: '<b>{{Front}}</b>',
            answer: '{{FrontSide}} <hr> {{Back}}',
          ),
          ...original.templates.skip(1),
        ],
      );

      final preview = await controller.previewNotetypeTemplate(edited, 0);

      expect(preview.question, '<b>Question 1</b>');
      expect(preview.answer, contains('Answer 1'));
      expect(preview.answer, contains('<b>Question 1</b>'));
      expect(preview.styling, 'preview css');
      final draft = edited.copyWith(
        templates: [
          edited.templates.first.copyWith(
            question: '{{#Front}}<img src="a.png">{{Front}}[sound:voice.mp3]{{/Front}}{{^Back}}no{{/Back}}',
            answer: '{{#Back}}{{FrontSide}}{{/Back}} {{Back}}',
          ),
        ],
      );
      final media = await controller.previewNotetypeTemplate(draft, 0);
      expect(media.question, '<img src="a.png">Question 1[sound:voice.mp3]');
      expect(media.answer, '<img src="a.png">Question 1 Answer 1');
      for (final syntax in [
        '{{custom:Front}}',
        '{{custom:FrontSide}}',
        '{{custom:}}',
        '{{type:custom:Front}}',
      ]) {
        await expectLater(
          controller.previewNotetypeTemplate(
            edited.copyWith(
              templates: [edited.templates.first.copyWith(question: syntax)],
            ),
            0,
          ),
          throwsA(isA<UnsupportedError>()),
        );
      }
      final stored = await controller.loadNotetypeTemplates(
        basicNotetype.id.value,
      );
      expect(
        stored.templates.first.question,
        original.templates.first.question,
      );
      expect(stored.styling, original.styling);
      final unsupported = edited.copyWith(
        templates: [
          edited.templates.first.copyWith(question: '{{#Front}}oops'),
          ...edited.templates.skip(1),
        ],
      );
      await expectLater(
        controller.previewNotetypeTemplate(unsupported, 0),
        throwsA(isA<UnsupportedError>()),
      );
    },
  );

  tearDown(() async {
    await runtime.close();
    SharedPreferencesAsyncPlatform.instance = null;
    await directory.delete(recursive: true);
  });

  test('Cards mode loads rendered HTML in selected-card order', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    final snapshot = await controller.load();
    expect(snapshot.rows, hasLength(3));
    final selected = [snapshot.rows[2].id, snapshot.rows[0].id];
    final preview = await controller.loadPreview(selectedRows: selected);

    expect(preview.cards.map((card) => card.id), [
      selected[0].bigValue,
      selected[1].bigValue,
    ]);
    expect(preview.currentIndex, 0);
    expect(preview.cards.first.questionHtml, contains('Question 2'));
    expect(preview.cards.first.answerHtml, contains('Answer 2'));
  });

  test(
    'Cards mode previews all result rows when nothing is selected',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final snapshot = await controller.load();
      final preview = await controller.loadPreview(selectedRows: const []);

      expect(preview.cards.map((card) => card.id), [
        for (final row in snapshot.rows) row.id.bigValue,
      ]);
      expect(preview.currentIndex, 0);
    },
  );

  test('Notes mode expands multiple selections and uses one card per row otherwise', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    final notesSnapshot = await controller.updateMode(BrowserColumnMode.notes);
    expect(notesSnapshot.rows, hasLength(2));

    final oneSelected = [notesSnapshot.rows.last.id];
    final singlePreview = await controller.loadPreview(
      selectedRows: oneSelected,
    );
    expect(singlePreview.cards, hasLength(2));
    expect(singlePreview.currentIndex, 1);
    expect(singlePreview.cards.map((card) => card.id), [
      BigInt.parse(
        (await storage.allCardsOfNote(noteIds.first)).first.id.toString(),
      ),
      BigInt.parse(
        (await storage.allCardsOfNote(noteIds.last)).first.id.toString(),
      ),
    ]);

    final selected = [notesSnapshot.rows.last.id, notesSnapshot.rows.first.id];
    final multiPreview = await controller.loadPreview(selectedRows: selected);
    final expected = [
      for (final noteRow in selected)
        for (final card in await storage.allCardsOfNote(
          Int64.parseInt(noteRow.bigValue.toString()),
        ))
          BigInt.parse(card.id.toString()),
    ];
    expect(multiPreview.cards.map((card) => card.id), expected);
    expect(multiPreview.currentIndex, 0);
  });

  test('stale selected row is surfaced without clamping its index', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    final snapshot = await controller.load();
    await expectLater(
      controller.loadPreview(selectedRows: const [BrowserRowId(999)]),
      throwsStateError,
    );
    expect(snapshot.rows, isNotEmpty);
  });
  test(
    'abandoning duplicate draft preserves model and deck defaults',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final initial = await controller.loadNewNote();
      final previous = storage.readCollectionConfigInt64('curModel');
      final deck = storage.decks
          .getDeck(storage.currentDeckId)!
          .common
          .writeToBuffer();
      final other = initial.noteTypes.firstWhere(
        (item) => item.id != initial.notetypeId,
      );
      final draft = await controller.duplicateDraft(other.id);
      expect(draft.notetypeId, other.id);
      expect(storage.readCollectionConfigInt64('curModel'), previous);
      expect(
        storage.decks.getDeck(storage.currentDeckId)!.common.writeToBuffer(),
        deck,
      );
    },
  );
  test('both manual actions explain existing burial', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    final id = cardIds.first;
    final rows = [BrowserRowId.bigInt(BigInt.parse(id.toString()))];
    for (final queue in [-2, -3]) {
      database.execute('update cards set queue=? where id=?', [
        queue,
        id.toInt(),
      ]);
      for (final kind in [BrowserBatchKind.due, BrowserBatchKind.grade]) {
        await expectLater(
          controller.checkBatchSelection(rows, kind),
          throwsA(
            isA<BrowserSchedulingLimit>().having(
              (e) => e.describe(AppLocalizationsEn()),
              'description',
              contains('Buried'),
            ),
          ),
        );
      }
    }
  });

  test('interday sibling burial stays on Core even after preview', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    final rows = [
      for (final id in cardIds)
        BrowserRowId.bigInt(BigInt.parse(id.toString())),
    ];
    final plan = await controller.previewBatch(
      rows,
      BrowserBatchKind.grade,
      '1',
      '',
    );
    final config = storage.deckConfigs.getDeckConfig(Int64.ONE)!
      ..inner.buryInterdayLearning = true;
    storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(config);
    await controller.checkBatchSelection(rows, BrowserBatchKind.due);
    await expectLater(
      controller.checkBatchSelection(rows, BrowserBatchKind.grade),
      throwsA(
        isA<BrowserSchedulingLimit>().having(
          (e) => e.describe(AppLocalizationsEn()),
          'description',
          contains(AppLocalizationsEn().deckOptionsBurySiblingsTitle),
        ),
      ),
    );
    await expectLater(plan.apply(), throwsUnsupportedError);
    expect(database.select('select * from revlog'), isEmpty);
  });

  for (var rating = 0; rating < 4; rating++) {
    test(
      'grade now $rating schedules once and undoes as one operation',
      () async {
        final controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await controller.load();
        final rows = [
          for (final id in cardIds)
            BrowserRowId.bigInt(BigInt.parse(id.toString())),
        ];
        final before = [
          for (final id in cardIds) (await storage.getCard(id))!.toProto(),
        ];
        final plan = await controller.previewBatch(
          rows,
          BrowserBatchKind.grade,
          '$rating',
          '',
        );
        await plan.apply();
        expect(
          database.select('select * from revlog where ease=? and time=0', [
            rating + 1,
          ]),
          hasLength(3),
        );
        for (final id in cardIds) {
          final card = (await storage.getCard(id))!;
          expect(card.reps, 1);
          if (rating == 3) expect(card.interval, inInclusiveRange(3, 5));
          expect(
            card.ctype,
            rating == 3 ? models.CardType.review : models.CardType.learn,
          );
        }
        // Core grade_now uses the ordinary learning steps (1m, 10m)
        // and the midpoint for Hard. Easy graduates with interval fuzz.
        expect(storage.decks.getDeck(Int64.ONE)!.common.newStudied, 3);
        if (rating < 3) {
          final delay = [60, 330, 600][rating];
          final interday =
              (await storage.getCard(cardIds.first))!.queue ==
              models.CardQueue.dayLearn;
          expect(
            database.select('select ivl from revlog').map((row) => row['ivl']),
            everyElement(interday ? 1 : -delay),
          );
        }
        await expectLater(plan.apply(), throwsStateError);
        await controller.undoLastCollectionOperation();
        expect(database.select('select * from revlog'), isEmpty);
        expect([
          for (final id in cardIds) (await storage.getCard(id))!.toProto(),
        ], before);
        await controller.redoLastCollectionOperation();
        expect(database.select('select * from revlog'), hasLength(3));
        await runtime.close();
        runtime = CollectionRuntime(
          locationForProfile: (_) async => '${directory.path}/collection.anki2',
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (location) =>
                database = sqlite.sqlite3.open(location),
          ),
        );
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        storage = runtime.storage!;
        expect(storage.decks.getDeck(Int64.ONE)!.common.newStudied, 3);
        expect((await storage.getCard(cardIds.first))!.reps, 1);
        expect(
          database.select('select * from revlog where ease=?', [rating + 1]),
          hasLength(3),
        );
      },
    );
    test('grade review $rating updates interval and stats', () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      final id = cardIds.first;
      final rows = [BrowserRowId.bigInt(BigInt.parse(id.toString()))];
      await (await controller.previewBatch(
        rows,
        BrowserBatchKind.due,
        '10',
        '',
      )).apply();
      await (await controller.previewBatch(
        rows,
        BrowserBatchKind.grade,
        '$rating',
        '',
      )).apply();
      final card = (await storage.getCard(id))!;
      expect(
        (card.easeFactor * 1000).round(),
        [2300, 2350, 2500, 2650][rating],
      );
      expect(
        card.interval,
        inInclusiveRange([1, 10, 21, 28][rating], [1, 14, 29, 37][rating]),
      );
      final log = database.select('select * from revlog where ease=?', [
        rating + 1,
      ]).single;
      expect(log['lastIvl'], 10);
      expect(log['time'], 0);
      expect(storage.decks.getDeck(Int64.ONE)!.common.reviewStudied, 1);
      if (rating == 0) {
        expect(card.lapses, 1);
        expect(card.ctype, models.CardType.relearn);
      } else {
        expect(
          card.due,
          storage.timingTodayForNow().daysElapsed + card.interval,
        );
        expect(log['ivl'], card.interval);
        expect(card.ctype, models.CardType.review);
      }
      await controller.undoLastCollectionOperation();
      expect(storage.decks.getDeck(Int64.ONE)!.common.reviewStudied, 0);
    });
  }

  test(
    'grade selected new siblings in order with automatic new burial',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      final config = storage.deckConfigs.getDeckConfig(Int64.ONE)!
        ..inner.buryNew = true;
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(config);
      final rows = [
        for (final id in cardIds.take(2))
          BrowserRowId.bigInt(BigInt.parse(id.toString())),
      ];
      await (await controller.previewBatch(
        rows,
        BrowserBatchKind.grade,
        '2',
        '',
      )).apply();
      expect(
        database.select('select * from revlog where ease=3'),
        hasLength(2),
      );
      for (final id in cardIds.take(2)) {
        expect((await storage.getCard(id))!.ctype, models.CardType.learn);
      }
      expect(storage.decks.getDeck(Int64.ONE)!.common.newStudied, 1);
      await controller.undoLastCollectionOperation();
      expect(database.select('select * from revlog'), isEmpty);
      for (final id in cardIds.take(2)) {
        expect((await storage.getCard(id))!.queue, models.CardQueue.newCard);
      }
    },
  );

  for (final relearn in [false, true]) {
    test('interday grade and rollover rollback, relearn $relearn', () async {
      final config = storage.deckConfigs.getDeckConfig(Int64.ONE)!;
      (relearn ? config.inner.relearnSteps : config.inner.learnSteps)
        ..clear()
        ..add(1440);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(config);
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      final id = cardIds.first;
      final rows = [BrowserRowId.bigInt(BigInt.parse(id.toString()))];
      Future<void> apply(BrowserBatchKind kind, int value) async =>
          (await controller.previewBatch(rows, kind, '$value', '')).apply();
      if (relearn) await apply(BrowserBatchKind.due, 10);
      await apply(BrowserBatchKind.grade, 0);
      final card = (await storage.getCard(id))!;
      expect(card.queue, models.CardQueue.dayLearn);
      expect(
        card.ctype,
        relearn ? models.CardType.relearn : models.CardType.learn,
      );
      final today = storage.timingTodayForNow().daysElapsed;
      expect(card.due, today + 1);
      await expectLater(
        controller.checkBatchSelection(rows, BrowserBatchKind.due),
        throwsA(
          isA<BrowserSchedulingLimit>().having(
            (e) => e.describe(AppLocalizationsEn()),
            'description',
            contains('Learning'),
          ),
        ),
      );
      var checks = 0;
      await expectLater(
        storage.gradeSelectedNow(
          [card],
          3,
          today,
          validateSelection: () async {
            if (++checks == 2) {
              database.execute('update col set crt=crt-172800');
            }
          },
        ),
        throwsStateError,
      );
      expect(checks, 2);
      expect(storage.timingTodayForNow().daysElapsed, today);
      expect((await storage.getCard(id))!.toProto(), card.toProto());
      expect(
        database.select('select ease from revlog where ease>0'),
        hasLength(1),
      );
      await apply(BrowserBatchKind.grade, 3);
      expect((await storage.getCard(id))!.queue, models.CardQueue.review);
      final studied = storage.decks.getDeck(Int64.ONE)!.common;
      expect(studied.newStudied, relearn ? 0 : 1);
      expect(studied.reviewStudied, relearn ? 2 : 1);
      expect(
        database
            .select('select ease from revlog where ease>0 order by id')
            .map((r) => r['ease']),
        [1, 4],
      );
      await controller.undoLastCollectionOperation();
      expect((await storage.getCard(id))!.toProto(), card.toProto());
      await controller.redoLastCollectionOperation();
      final saved = (await storage.getCard(id))!;
      expect(saved.due, today + saved.interval);
      expect(saved.interval, relearn ? 2 : inInclusiveRange(3, 5));
      await runtime.close();
      runtime = CollectionRuntime(
        locationForProfile: (_) async => '${directory.path}/collection.anki2',
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (location) => database = sqlite.sqlite3.open(location),
        ),
      );
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      storage = runtime.storage!;
      expect((await storage.getCard(id))!.toProto(), saved.toProto());
      expect(
        storage.decks.getDeck(Int64.ONE)!.common.reviewStudied,
        studied.reviewStudied,
      );
      expect(
        database
            .select('select ease from revlog where ease>0 order by id')
            .map((r) => r['ease']),
        [1, 4],
      );
    });
  }

  for (final relearn in [false, true]) {
    for (var rating = 0; rating < 4; rating++) {
      test('grade learning step rating $rating relearn $relearn', () async {
        final controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await controller.load();
        final id = cardIds.last;
        final rows = [BrowserRowId.bigInt(BigInt.parse(id.toString()))];
        Future<void> apply(BrowserBatchKind kind, int value) async =>
            (await controller.previewBatch(rows, kind, '$value', '')).apply();
        if (relearn) await apply(BrowserBatchKind.due, 4);
        await apply(BrowserBatchKind.grade, 0);
        final before = (await storage.getCard(id))!;
        expect(
          before.ctype,
          relearn ? models.CardType.relearn : models.CardType.learn,
        );
        await expectLater(
          controller.checkBatchSelection(rows, BrowserBatchKind.due),
          throwsUnsupportedError,
        );
        await controller.checkBatchSelection(rows, BrowserBatchKind.grade);
        final logs = database.select('select * from revlog').length;
        await expectLater(
          storage.gradeSelectedNow(
            [before],
            rating,
            storage.timingTodayForNow().daysElapsed + 1,
            validateSelection: () async {},
          ),
          throwsStateError,
        );
        expect(database.select('select * from revlog'), hasLength(logs));
        await apply(BrowserBatchKind.grade, rating);
        final after = (await storage.getCard(id))!;
        expect(after.reps, before.reps + 1);
        expect(database.select('select * from revlog'), hasLength(logs + 1));
        expect(
          database
              .select('select ease from revlog order by id desc limit 1')
              .single['ease'],
          rating + 1,
        );
        if (rating == 3) expect(after.ctype, models.CardType.review);
        await controller.undoLastCollectionOperation();
        expect((await storage.getCard(id))!.toProto(), before.toProto());
        await controller.redoLastCollectionOperation();
        await runtime.close();
        runtime = CollectionRuntime(
          locationForProfile: (_) async => '${directory.path}/collection.anki2',
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (location) =>
                database = sqlite.sqlite3.open(location),
          ),
        );
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        storage = runtime.storage!;
        expect((await storage.getCard(id))!.toProto(), after.toProto());
      });
    }
  }

  test('failed final grade rolls back prior cards and logs', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    final rows = [
      for (final id in cardIds)
        BrowserRowId.bigInt(BigInt.parse(id.toString())),
    ];
    final plan = await controller.previewBatch(
      rows,
      BrowserBatchKind.grade,
      '2',
      '',
    );
    database.execute(
      "CREATE TRIGGER fail_grade BEFORE INSERT ON revlog WHEN NEW.cid=${cardIds.last} BEGIN SELECT RAISE(ABORT, 'failed'); END",
    );
    await expectLater(plan.apply(), throwsA(anything));
    expect(database.select('select * from revlog'), isEmpty);
    expect(database.select('select * from cards where reps>0'), isEmpty);
  });

  test(
    'manual due preserves review intervals and undoes the whole selection',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      final ids = [
        for (final id in cardIds)
          BrowserRowId.bigInt(BigInt.parse(id.toString())),
      ];
      final first = (await storage.getCard(cardIds.first))!;
      final today = storage.timingTodayForNow().daysElapsed;
      Future<BrowserBatchPlan> preview(int days) =>
          controller.previewBatch(ids, BrowserBatchKind.due, '$days', '');
      final plan = await preview(4);
      final stale = await preview(2);
      await plan.apply();
      final updated = (await storage.getCard(first.id))!;
      expect(updated.due, today + 4);
      expect(updated.originalPosition, first.due);
      expect(updated.interval, 4);
      expect(updated.queue, models.CardQueue.review);
      expect(
        database.select('select * from revlog where type=4 and ease=0'),
        hasLength(3),
      );
      await expectLater(stale.apply(), throwsStateError);
      await (await preview(0)).apply();
      expect((await storage.getCard(first.id))!.interval, 4);
      await controller.undoLastCollectionOperation();
      await controller.undoLastCollectionOperation();
      expect((await storage.getCard(first.id))!.toProto(), first.toProto());
      expect(database.select('select * from revlog'), isEmpty);
      await controller.redoLastCollectionOperation();
      expect((await storage.getCard(first.id))!.due, today + 4);
    },
  );

  test('local move, sibling reorder and reset use reversible transactions', () async {
    final controller = CollectionCardBrowserController(runtime, preferences: preferences);
    await controller.load();
    final rows = [
      for (final id in cardIds) BrowserRowId.bigInt(BigInt.parse(id.toString())),
    ];
    Future<BrowserBatchPlan> plan(BrowserBatchKind kind, String input) =>
        controller.previewBatch(rows, kind, input, '');
    final target = storage.decks.addDeck(models.Deck(name: 'Target', kind: models.Deck.newNormal().kind));
    final move = await plan(BrowserBatchKind.move, target.id.toString());
    expect(move.cards, 3);
    expect(move.notes, 2);
    await move.apply();
    for (final id in cardIds) {
      expect((await storage.getCard(id))!.deckId, target.id);
    }
    await controller.undoLastCollectionOperation();
    expect((await storage.getCard(cardIds.first))!.deckId, Int64.ONE);
    await controller.redoLastCollectionOperation();
    expect((await storage.getCard(cardIds.first))!.deckId, target.id);
    database.execute('update cards set data=? where id=?', [
      '{"s":2.5,"d":4.5}',
      cardIds.first.toInt(),
    ]);
    await (await plan(BrowserBatchKind.reorder, '7')).apply();
    expect((await storage.getCard(cardIds.first))!.memoryState, isNotNull);
    database.execute('update cards set data=? where id=?', ['', cardIds.first.toInt()]);
    Future<List<int>> positions() async => [
      for (final id in cardIds) (await storage.getCard(id))!.due,
    ];
    expect(await positions(), [7, 7, 8]);
    await (await plan(BrowserBatchKind.due, '3')).apply();
    await expectLater(plan(BrowserBatchKind.reorder, '1'), throwsStateError);
    final before = (await storage.getCard(cardIds.first))!.toProto();
    await (await plan(BrowserBatchKind.reset, 'reset')).apply();
    expect(await positions(), [7, 7, 8]);
    expect(database.select('select * from revlog'), hasLength(6));
    await controller.undoLastCollectionOperation();
    expect(database.select('select * from revlog'), hasLength(3));
    expect((await storage.getCard(cardIds.first))!.toProto(), before);
    await controller.redoLastCollectionOperation();
    expect(await positions(), [7, 7, 8]);
  });

  test('local move restores filtered scheduling and reset clears FSRS state', () async {
    final controller = CollectionCardBrowserController(runtime, preferences: preferences);
    await controller.load();
    final id = cardIds.first;
    final row = [BrowserRowId.bigInt(BigInt.parse(id.toString()))];
    final filteredDeck = storage.decks.addDeck(
      models.Deck(name: 'Filtered move source', kind: models.Deck.newNormal().kind),
    );
    database.execute(
      'update cards set did=?, odid=1, due=99, odue=7, data=? where id=?',
      [filteredDeck.id.toInt(), '{"s":2.5,"d":4.5}', id.toInt()],
    );
    await storage.updateCard(models.Card.fromProto(
      (await storage.getCard(id))!.toProto()
        ..desiredRetention = 0.9
        ..decay = 0.5,
    ));
    database.execute('insert into revlog values(123, ?, -1, 3, 5, 2, 2500, 3000, 1)', [id.toInt()]);
    final before = (await storage.getCard(id))!.toProto();
    expect(before.hasMemoryState(), isTrue);
    expect(before.hasDesiredRetention(), isTrue);
    expect(before.hasDecay(), isTrue);
    await (await controller.previewBatch(
      row, BrowserBatchKind.reorder, '11', '',
    )).apply();
    final reordered = (await storage.getCard(id))!;
    expect(reordered.originalDue, 11);
    expect(reordered.due, 99);
    expect(reordered.deckId, filteredDeck.id);
    expect(reordered.memoryState, isNotNull);
    await controller.undoLastCollectionOperation();
    expect((await storage.getCard(id))!.toProto(), before);
    final move = await controller.previewBatch(
      row, BrowserBatchKind.move, Int64.ONE.toString(), '',
    );
    await move.apply();
    var card = (await storage.getCard(id))!;
    expect(card.deckId, Int64.ONE);
    expect(card.originalDeckId, Int64.ZERO);
    expect(card.due, 7);
    expect(card.queue, models.CardQueue.newCard);
    expect(card.memoryState, isNull);
    expect(card.desiredRetention, isNull);
    expect(card.decay, isNull);
    final reviewId = cardIds.last;
    database.execute(
      'update cards set did=?, odid=1, due=98, odue=12, type=2, queue=4, ivl=20, reps=5, data=? where id=?',
      [filteredDeck.id.toInt(), '{"s":2.5,"d":4.5}', reviewId.toInt()],
    );
    final reviewRow = [BrowserRowId.bigInt(BigInt.parse(reviewId.toString()))];
    await (await controller.previewBatch(
      reviewRow, BrowserBatchKind.move, Int64.ONE.toString(), '',
    )).apply();
    final movedReview = (await storage.getCard(reviewId))!;
    expect(movedReview.deckId, Int64.ONE);
    expect(movedReview.originalDeckId, Int64.ZERO);
    expect(movedReview.due, 12);
    expect(movedReview.interval, 20);
    expect(movedReview.memoryState, isNull);
    expect(database.select('select id from revlog').single['id'], 123);
    await controller.undoLastCollectionOperation();
    await controller.undoLastCollectionOperation();
    card = (await storage.getCard(id))!;
    expect(card.deckId, filteredDeck.id);
    expect(card.originalDeckId, Int64.ONE);
    expect(card.due, 99);
    expect(card.toProto(), before);

    final reset = await controller.previewBatch(
      row, BrowserBatchKind.reset, 'reset', '',
    );
    await reset.apply();
    final resetCard = (await storage.getCard(id))!;
    expect(resetCard.memoryState, isNull);
    expect(resetCard.originalDeckId, Int64.ZERO);
    expect(resetCard.due, 7);
    expect(resetCard.desiredRetention, before.desiredRetention);
    expect(resetCard.decay, before.decay);
    await controller.undoLastCollectionOperation();
    expect((await storage.getCard(id))!.toProto(), before);
    expect(database.select('select id from revlog').single['id'], 123);

    database.execute(
      'update cards set did=?, odid=1, due=429496729, odue=0, queue=4 where id=?',
      [filteredDeck.id.toInt(), id.toInt()],
    );
    await storage.updateCard(
      models.Card.fromProto(
        (await storage.getCard(id))!.toProto()..originalPosition = 42,
      ),
    );
    final resetZero = await controller.previewBatch(
      row, BrowserBatchKind.reset, 'reset', '',
    );
    await resetZero.apply();
    final resetZeroCard = (await storage.getCard(id))!;
    expect(resetZeroCard.due, 0);
    expect(resetZeroCard.originalDeckId, Int64.ZERO);

    for (final state in [
      (type: 1, due: 1700000000, originalDue: 1700000000, initialQueue: 4, queue: models.CardQueue.learn),
      (type: 3, due: 99, originalDue: 5, initialQueue: 4, queue: models.CardQueue.dayLearn),
      (type: 1, due: 1700000000, originalDue: 1700000000, initialQueue: 2, queue: models.CardQueue.learn),
      (type: 1, due: 1700000000, originalDue: 1700000000, initialQueue: 1, queue: models.CardQueue.learn),
      (type: 3, due: 99, originalDue: 5, initialQueue: 3, queue: models.CardQueue.dayLearn),
    ]) {
      final sourceCard = (await storage.getCard(id))!;
      await storage.updateCard(
        models.Card.fromProto(
          sourceCard.toProto()
            ..deckId = filteredDeck.id
            ..originalDeckId = Int64.ONE
            ..originalDue = state.originalDue
            ..due = state.due
            ..ctype = state.type
            ..queue = state.initialQueue,
        ),
      );
      await (await controller.previewBatch(
        row, BrowserBatchKind.move, Int64.ONE.toString(), '',
      )).apply();
      final movedLearning = (await storage.getCard(id))!;
      expect(movedLearning.due, state.originalDue);
      expect(movedLearning.queue, state.queue);
      expect(movedLearning.originalDeckId, Int64.ZERO);
    }

    final sourceConfig = storage.deckConfigs.getDeckConfig(Int64.ONE)!;
    final targetConfigProto = sourceConfig.toProto()
      ..id = Int64.ZERO
      ..name = 'Different learning steps';
    targetConfigProto.config.learnSteps
      ..clear()
      ..addAll([1, 3, 8]);
    final targetConfig = storage.deckConfigs.addDeckConfig(
      models.DeckConfig.fromProto(targetConfigProto),
    );
    final targetProto = models.Deck.newNormal().toProto()
      ..name = 'Different learning step target'
      ..normal = decks_proto.Deck_Normal(configId: targetConfig.id);
    final targetDeck = storage.decks.addDeck(models.Deck.fromProto(targetProto));
    final current = (await storage.getCard(id))!;
    await storage.updateCard(
      models.Card.fromProto(
        current.toProto()
          ..deckId = Int64.ONE
          ..clearOriginalDeckId()
          ..originalDue = 0
          ..ctype = models.CardType.learn.value
          ..queue = models.CardQueue.learn.value
          ..remainingSteps = 1,
      ),
    );
    await (await controller.previewBatch(
      row, BrowserBatchKind.move, targetDeck.id.toString(), '',
    )).apply();
    expect((await storage.getCard(id))!.remainingSteps, 2);
  });

  test('mixed reset handles a newly filtered card without partial logs', () async {
    final controller = CollectionCardBrowserController(runtime, preferences: preferences);
    await controller.load();
    final rows = [
      for (final id in cardIds) BrowserRowId.bigInt(BigInt.parse(id.toString())),
    ];
    await (await controller.previewBatch(rows, BrowserBatchKind.due, '3', '')).apply();
    final before = (await storage.getCard(cardIds.first))!.toProto();
    final plan = await controller.previewBatch(rows, BrowserBatchKind.reset, 'reset', '');
    database.execute('update cards set odid=1 where id=?', [cardIds.last.toInt()]);
    await expectLater(plan.apply(), throwsStateError);
    final resetFiltered = await controller.previewBatch(rows, BrowserBatchKind.reset, 'reset', '');
    await resetFiltered.apply();
    final resetFirst = (await storage.getCard(cardIds.first))!;
    expect(resetFirst.toProto(), isNot(before));
    expect(resetFirst.ctype, models.CardType.newCard);
    final restored = (await storage.getCard(cardIds.last))!;
    expect(restored.originalDeckId, Int64.ZERO);
    expect(restored.due, 0);
    expect(database.select('select * from revlog'), hasLength(rows.length * 2));
    await controller.undoLastCollectionOperation();
    expect(database.select('select * from revlog'), hasLength(rows.length));
  });

  test('local reorder rejects stale last card and rolls back earlier rows', () async {
    final controller = CollectionCardBrowserController(runtime, preferences: preferences);
    await controller.load();
    final rows = [
      for (final id in cardIds) BrowserRowId.bigInt(BigInt.parse(id.toString())),
    ];
    final plan = await controller.previewBatch(rows, BrowserBatchKind.reorder, '9', '');
    database.execute('update cards set queue=-1 where id=?', [cardIds.last.toInt()]);
    await expectLater(plan.apply(), throwsStateError);
    expect((await storage.getCard(cardIds.first))!.due, 0);
    await expectLater(controller.previewBatch(rows, BrowserBatchKind.move, '999', ''), throwsStateError);
  });

  test('manual due rolls back prior writes on a stale last card', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    final ids = [
      for (final id in cardIds)
        BrowserRowId.bigInt(BigInt.parse(id.toString())),
    ];
    Future<BrowserBatchPlan> preview() =>
        controller.previewBatch(ids, BrowserBatchKind.due, '3', '');
    final plan = await preview();
    database.execute('update cards set queue=-1 where id=?', [
      cardIds.last.toInt(),
    ]);
    await expectLater(plan.apply(), throwsStateError);
    await expectLater(preview(), throwsUnsupportedError);
    expect(database.select('select * from revlog'), isEmpty);
    expect(
      (await storage.getCard(cardIds.first))!.queue,
      models.CardQueue.newCard,
    );
  });

  test(
    'FSRS without memory permits manual due but never local grading',
    () async {
      await storage.writeCollectionConfig('fsrs', true);
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      final id = cardIds.first;
      final rows = [BrowserRowId.bigInt(BigInt.parse(id.toString()))];
      for (final days in [4, 0]) {
        await expectLater(
          controller.checkBatchSelection(rows, BrowserBatchKind.grade),
          throwsUnsupportedError,
        );
        await controller.checkBatchSelection(rows, BrowserBatchKind.due);
        await (await controller.previewBatch(
          rows,
          BrowserBatchKind.due,
          '$days',
          '',
        )).apply();
        final card = (await storage.getCard(id))!;
        expect(card.memoryState, isNull);
        expect(card.interval, 4);
        expect(card.due, storage.timingTodayForNow().daysElapsed + days);
      }
      final logs = database.select('select * from revlog order by id');
      expect(logs.map((row) => row['lastIvl']), [0, 4]);
      expect(logs.map((row) => row['type']), [4, 4]);
      database.execute('update cards set data=? where id=?', [
        '{"s":2.5,"d":4.5}',
        id.toInt(),
      ]);
      expect((await storage.getCard(id))!.memoryState, isNotNull);
      await expectLater(
        controller.checkBatchSelection(rows, BrowserBatchKind.due),
        throwsUnsupportedError,
      );
    },
  );

  test('manual due rejects a changed study day and filtered cards', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    final rows = [BrowserRowId.bigInt(BigInt.parse(cardIds.first.toString()))];
    final before = storage.canUndoCollectionOperation;
    final plan = await controller.previewBatch(
      rows,
      BrowserBatchKind.due,
      '1',
      '',
    );
    // Shift creation back two days, advancing the relative study day even at DST.
    database.execute('update col set crt=crt-172800');
    await expectLater(plan.apply(), throwsStateError);
    database.execute('update cards set odid=1 where id=?', [
      cardIds.first.toInt(),
    ]);
    await expectLater(
      controller.checkBatchSelection(rows, BrowserBatchKind.due),
      throwsUnsupportedError,
    );
    expect(database.select('select * from revlog'), isEmpty);
    expect(storage.canUndoCollectionOperation, before);
  });

  test(
    'removed card cannot change a sibling through a stale preview',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      final plan = await controller.previewBatch(
        [BrowserRowId.bigInt(BigInt.parse(cardIds.first.toString()))],
        BrowserBatchKind.replace,
        'Question',
        'Prompt',
      );
      database.execute('delete from cards where id=?', [cardIds.first.toInt()]);
      await expectLater(plan.apply(), throwsStateError);
      expect(
        (await storage.getNote(noteIds.first))!.fields.first,
        'Question 1',
      );
    },
  );
  test('SQLite removes raw legacy tags with an empty component', () async {
    database.execute('update notes set tags=? where id=?', [' Topic:: ', noteIds.last.toInt()]);
    final note = (await storage.getNote(noteIds.last))!;
    await storage.changeSelectedNoteTags(
      [note], {cardIds.last: note.id}, 'topic::', remove: true,
    );
    expect((await storage.getNote(note.id))!.tags, isEmpty);
  });

  test('SQLite tagging does not regenerate a missing template', () async {
    database.execute('update cards set ord=1 where id=?', [cardIds.last.toInt()]);
    final note = (await storage.getNote(noteIds.last))!;
    await storage.changeSelectedNoteTags(
      [note], {cardIds.last: note.id}, 'Topic', remove: false,
    );
    final cards = await storage.allCardsOfNote(note.id);
    expect(cards.single.id, cardIds.last);
    expect(cards.single.templateIdx, 1);
    expect((await storage.getNote(note.id))!.fields, note.fields);
  });

  test('SQLite tag write rolls back if the second note changes', () async {
    final expected = [for (final id in noteIds) (await storage.getNote(id))!];
    final selected = {
      for (final id in cardIds) id: (await storage.getCard(id))!.noteId,
    };
    database.execute('update notes set tags=? where id=?', [' Later ', noteIds.last.toInt()]);
    await expectLater(
      storage.changeSelectedNoteTags(expected, selected, 'Rollback', remove: false),
      throwsStateError,
    );
    expect((await storage.getNote(noteIds.first))!.tags, isNot(contains('Rollback')));
    expect((await storage.getNote(noteIds.last))!.tags, contains('Later'));
  });

  test('SQLite batch tags preserve siblings and undo a hierarchy', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    final rows = [
      for (final id in cardIds) BrowserRowId.bigInt(BigInt.parse(id.toString())),
    ];
    await controller.checkBatchSelection(rows, BrowserBatchKind.addTag);
    final add = await controller.previewBatch(
      rows, BrowserBatchKind.addTag, 'Topic::Child', '',
    );
    expect(add.notes, 2);
    expect(add.cards, 3);
    // Dropping a preview (cancel) must not write either note.
    final stale = await controller.previewBatch(
      rows, BrowserBatchKind.addTag, 'Cancelled', '',
    );
    expect((await storage.getNote(noteIds.first))!.tags, isNot(contains('Cancelled')));
    await add.apply();
    for (final id in noteIds) {
      expect((await storage.getNote(id))!.tags, contains('Topic::Child'));
    }
    await expectLater(stale.apply(), throwsStateError);
    final blank = await controller.previewBatch(
      rows, BrowserBatchKind.addTag, 'Topic::', '',
    );
    await blank.apply();
    final removeBlank = await controller.previewBatch(
      rows, BrowserBatchKind.removeTag, 'topic::', '',
    );
    await removeBlank.apply();
    expect((await storage.getNote(noteIds.first))!.tags, isNot(contains('Topic::blank')));
    await expectLater(add.apply(), throwsStateError);
    final remove = await controller.previewBatch(
      rows, BrowserBatchKind.removeTag, 'topic', '',
    );
    expect(remove.notes, 2);
    await remove.apply();
    for (final id in noteIds) {
      expect((await storage.getNote(id))!.tags, isNot(contains('Topic::Child')));
    }
    await controller.undoLastCollectionOperation();
    expect((await storage.getNote(noteIds.first))!.tags, contains('Topic::Child'));
  });

  test(
    'selected replacements are one history step and stale previews fail',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      final rows = [
        for (final id in cardIds)
          BrowserRowId.bigInt(BigInt.parse(id.toString())),
      ];
      final plan = await controller.previewBatch(
        rows,
        BrowserBatchKind.replace,
        'Question',
        'Prompt',
      );
      expect(plan.cards, 3);
      expect(plan.notes, 2);
      final stale = await controller.previewBatch(
        rows,
        BrowserBatchKind.replace,
        'Question',
        'Q',
      );
      await plan.apply();
      expect((await storage.getNote(noteIds.first))!.fields.first, 'Prompt 1');
      await expectLater(plan.apply(), throwsStateError);
      await expectLater(stale.apply(), throwsStateError);
      await controller.undoLastCollectionOperation();
      expect(
        (await storage.getNote(noteIds.first))!.fields.first,
        'Question 1',
      );
      expect((await storage.getNote(noteIds.last))!.fields.first, 'Question 2');
      await controller.redoLastCollectionOperation();
      expect((await storage.getNote(noteIds.last))!.fields.first, 'Prompt 2');
    },
  );

  test(
    'suspend and bury toggle mixed and all-selected states with exact IDs',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      database.execute('UPDATE col SET mod = 1');
      final largeCardId = Int64.parseInt('9007199254740997');
      final originalLargeCard = (await storage.getCard(cardIds.first))!;
      await storage.addOrUpdateCard(
        models.Card.fromProto(originalLargeCard.toProto()..id = largeCardId),
      );
      final selected = [
        BrowserRowId.bigInt(BigInt.parse(cardIds[1].toString())),
        BrowserRowId.bigInt(BigInt.parse(largeCardId.toString())),
      ];

      await storage.updateCard(
        models.Card.fromProto(
          (await storage.getCard(cardIds[1]))!.toProto()
            ..queue = models.CardQueue.suspended.value,
        ),
      );
      await controller.performBulkAction(
        CardBrowserBulkAction.suspend,
        selected,
      );
      expect(
        (await storage.getCard(cardIds[1]))!.queue,
        models.CardQueue.suspended,
      );
      expect(
        (await storage.getCard(largeCardId))!.queue,
        models.CardQueue.suspended,
      );
      expect(
        database.select('SELECT mod FROM col').single['mod'],
        greaterThan(1),
      );
      await controller.performBulkAction(
        CardBrowserBulkAction.suspend,
        selected,
      );
      expect(
        (await storage.getCard(cardIds[1]))!.queue,
        models.CardQueue.newCard,
      );
      expect(
        (await storage.getCard(largeCardId))!.queue,
        models.CardQueue.newCard,
      );

      await storage.updateCard(
        models.Card.fromProto(
          (await storage.getCard(cardIds[1]))!.toProto()
            ..queue = models.CardQueue.userBuried.value,
        ),
      );
      await controller.performBulkAction(CardBrowserBulkAction.bury, selected);
      expect(
        (await storage.getCard(cardIds[1]))!.queue,
        models.CardQueue.userBuried,
      );
      expect(
        (await storage.getCard(largeCardId))!.queue,
        models.CardQueue.userBuried,
      );
      await storage.updateCard(
        models.Card.fromProto(
          (await storage.getCard(largeCardId))!.toProto()
            ..queue = models.CardQueue.schedBuried.value,
        ),
      );
      await controller.performBulkAction(CardBrowserBulkAction.bury, selected);
      expect(
        (await storage.getCard(cardIds[1]))!.queue,
        models.CardQueue.newCard,
      );
      expect(
        (await storage.getCard(largeCardId))!.queue,
        models.CardQueue.newCard,
      );
    },
  );

  test('Notes mode actions expand selected notes to every card', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    final notes = await controller.updateMode(BrowserColumnMode.notes);
    final selectedNote = notes.rows.first.id;
    final cardsForNote = await storage.allCardsOfNote(noteIds.first);
    expect(cardsForNote, hasLength(2));
    final largeNoteId = Int64.parseInt('9007199254740999');
    final largeCardId = Int64.parseInt('9007199254741001');
    final sourceNote = (await storage.getNote(noteIds.last))!;
    final largeNote = models.Note.fromProto(
      sourceNote.toProto()..id = largeNoteId,
    );
    final notetype = (await storage.getNotetypesByIds([
      models.NotetypeId(largeNote.notetypeId),
    ])).single;
    largeNote.prepareForUpdate(notetype, normalizeText: false);
    await storage.addOrUpdateNote(largeNote);
    final sourceCard = (await storage.getCard(cardIds.last))!;
    await storage.addOrUpdateCard(
      models.Card.fromProto(
        sourceCard.toProto()
          ..id = largeCardId
          ..noteId = largeNoteId,
      ),
    );
    final currentDeck = storage.currentDeckId;

    await controller.performBulkAction(CardBrowserBulkAction.bury, [
      selectedNote,
    ]);
    for (final card in cardsForNote) {
      expect(
        (await storage.getCard(card.id))!.queue,
        models.CardQueue.userBuried,
      );
    }
    await controller.performBulkAction(CardBrowserBulkAction.suspend, [
      selectedNote,
    ]);
    for (final card in cardsForNote) {
      expect(
        (await storage.getCard(card.id))!.queue,
        models.CardQueue.suspended,
      );
    }
    await controller.performBulkAction(CardBrowserBulkAction.suspend, [
      BrowserRowId.bigInt(BigInt.parse(largeNoteId.toString())),
    ]);
    expect(
      (await storage.getCard(largeCardId))!.queue,
      models.CardQueue.suspended,
    );
    expect(storage.currentDeckId, currentDeck);
  });

  test('failed multi-card suspend rolls back and succeeds on retry', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    final snapshot = await controller.load();
    final selected = [snapshot.rows[0].id, snapshot.rows[1].id];
    database.execute('''
      CREATE TRIGGER fail_bulk_action BEFORE UPDATE ON cards
      WHEN OLD.id = ${cardIds[1]}
      BEGIN SELECT RAISE(ABORT, 'injected bulk update failure'); END
    ''');

    await expectLater(
      controller.performBulkAction(CardBrowserBulkAction.suspend, selected),
      throwsA(isA<Object>()),
    );
    for (final id in cardIds.take(2)) {
      expect((await storage.getCard(id))!.queue, models.CardQueue.newCard);
    }

    database.execute('DROP TRIGGER fail_bulk_action');
    await controller.performBulkAction(CardBrowserBulkAction.suspend, selected);
    for (final id in cardIds.take(2)) {
      expect((await storage.getCard(id))!.queue, models.CardQueue.suspended);
    }
  });

  test(
    'queued bulk action timestamps after earlier collection writes finish',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final snapshot = await controller.load();
      final operationStarted = Completer<void>();
      final releaseOperation = Completer<void>();
      late Int64 earlierWriteTimestamp;
      final earlierWrite = storage.runUndoableCollectionOperation(
        apply: () async {
          operationStarted.complete();
          await releaseOperation.future;
          earlierWriteTimestamp = Int64(
            DateTime.now().toUtc().millisecondsSinceEpoch,
          );
          await storage.updateCollectionModifiedAt(earlierWriteTimestamp);
        },
        undo: () async {},
        redo: () async {},
      );
      await operationStarted.future;

      final bulkAction = controller.performBulkAction(
        CardBrowserBulkAction.suspend,
        [snapshot.rows.first.id],
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      releaseOperation.complete();
      await earlierWrite;
      await bulkAction;

      expect(
        storage.collectionModifiedAt,
        greaterThanOrEqualTo(earlierWriteTimestamp),
      );
    },
  );

  test(
    'bulk suspend undo restores exact queues and leaves current deck alone',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final snapshot = await controller.load();
      final selected = [snapshot.rows[0].id, snapshot.rows[1].id];
      final before = [
        for (final id in cardIds.take(2)) (await storage.getCard(id))!,
      ];
      final currentDeck = storage.currentDeckId;

      await controller.performBulkAction(
        CardBrowserBulkAction.suspend,
        selected,
      );
      expect(controller.canUndoCollectionOperation, isTrue);
      for (final id in cardIds.take(2)) {
        expect((await storage.getCard(id))!.queue, models.CardQueue.suspended);
      }

      await controller.undoLastCollectionOperation();
      for (var index = 0; index < before.length; index++) {
        expect(
          (await storage.getCard(before[index].id))!.queue,
          before[index].queue,
        );
      }
      expect(controller.canUndoCollectionOperation, isFalse);
      expect(storage.currentDeckId, currentDeck);
    },
  );

  test('later collection mutation invalidates the bulk undo step', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    final snapshot = await controller.load();
    await controller.performBulkAction(CardBrowserBulkAction.suspend, [
      snapshot.rows.first.id,
    ]);
    expect(controller.canUndoCollectionOperation, isTrue);

    await storage.updateCard((await storage.getCard(cardIds.last))!);

    expect(controller.canUndoCollectionOperation, isFalse);
  });

  test(
    'bury undo preserves a suspended card within a mixed selection',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final snapshot = await controller.load();
      final selected = [snapshot.rows[0].id, snapshot.rows[1].id];
      final suspended = models.Card.fromProto(
        (await storage.getCard(cardIds.first))!.toProto()
          ..queue = models.CardQueue.suspended.value,
      );
      await storage.updateCard(suspended);
      final before = [
        (await storage.getCard(cardIds.first))!,
        (await storage.getCard(cardIds[1]))!,
      ];

      await controller.performBulkAction(CardBrowserBulkAction.bury, selected);
      expect(
        (await storage.getCard(cardIds.first))!.queue,
        models.CardQueue.suspended,
      );
      expect(
        (await storage.getCard(cardIds[1]))!.queue,
        models.CardQueue.userBuried,
      );

      await controller.undoLastCollectionOperation();
      for (final card in before) {
        expect((await storage.getCard(card.id))!.queue, card.queue);
      }
    },
  );

  test(
    'captured delete rejects selection ABA, query, mode and replacement route',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      Future<(BrowserDeletePlan, List<BrowserRowId>)> plan() async {
        final snapshot = await controller.search('Question 1');
        final rows = [snapshot.rows.first.id];
        await controller.updateSelection(rows);
        return (
          await controller.prepareBrowserDelete(snapshot, rows, () => true),
          rows,
        );
      }

      final before = [
        for (final table in ['notes', 'cards', 'revlog', 'graves'])
          database
              .select('SELECT * FROM $table')
              .map((row) => Map<String, Object?>.of(row))
              .toList(),
      ];
      var counter = storage.collectionUndoLastStep;
      var generation = storage.collectionUndoGeneration;
      void unchanged() {
        expect([
          for (final table in ['notes', 'cards', 'revlog', 'graves'])
            database
                .select('SELECT * FROM $table')
                .map((row) => Map<String, Object?>.of(row))
                .toList(),
        ], before);
        expect(storage.collectionUndoLastStep, counter);
        expect(storage.collectionUndoGeneration, generation);
      }

      final first = await plan();
      var deletion = first.$1;
      final rows = first.$2;
      await controller.updateSelection(const []);
      await controller.updateSelection(rows);
      await expectLater(deletion.apply(), throwsStateError);
      await expectLater(deletion.apply(), throwsStateError);
      unchanged();

      deletion = (await plan()).$1;
      await controller.search('Question 2');
      await expectLater(deletion.apply(), throwsStateError);
      unchanged();

      deletion = (await plan()).$1;
      await controller.updateMode(BrowserColumnMode.notes);
      counter = storage.collectionUndoLastStep;
      generation = storage.collectionUndoGeneration;
      await expectLater(deletion.apply(), throwsStateError);
      unchanged();
      await controller.updateMode(BrowserColumnMode.cards);
      counter = storage.collectionUndoLastStep;
      generation = storage.collectionUndoGeneration;

      final shown = await controller.search('Question 1');
      final selected = [shown.rows.first.id];
      await controller.updateSelection(selected);
      var routeCurrent = true;
      deletion = await controller.prepareBrowserDelete(
        shown,
        selected,
        () => routeCurrent,
      );
      routeCurrent = false;
      await expectLater(deletion.apply(), throwsStateError);
      unchanged();
    },
  );

  test(
    'deletion receipt rejects a queued newer journal head and ABA',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final shown = await controller.search('Question 1');
      final selected = [shown.rows.first.id];
      await controller.updateSelection(selected);
      final preview = await controller.prepareBrowserDelete(
        shown,
        selected,
        () => true,
      );
      final deletion = await preview.apply();
      expect(deletion.historyAvailable, isTrue);
      final expected = controller.collectionUndoGeneration;
      final history = preview.history!;
      final oldCard = (await storage.getCard(cardIds.last))!;
      Map<String, Object?> retainedCardRow() => Map.of(
        database.select('SELECT * FROM cards WHERE id=?', [
          cardIds.last.toInt(),
        ]).single,
      );
      final oldCardRow = retainedCardRow();
      final updated = models.Card.fromProto(
        oldCard.toProto()..queue = models.CardQueue.suspended.value,
      );
      final entered = Completer<void>();
      final release = Completer<void>();
      final newer = storage.runUndoableCollectionOperation(
        operation: CollectionUndoOperation.suspendCards,
        apply: () async {
          entered.complete();
          await release.future;
          await storage.updateCard(updated);
        },
      );
      await entered.future;
      var finished = false;
      final queued = history(false, expected, () => true);
      final rejected = expectLater(
        queued,
        throwsStateError,
      ).whenComplete(() => finished = true);
      try {
        await Future<void>.delayed(Duration.zero);
        expect(finished, isFalse);
      } finally {
        release.complete();
      }
      await newer;
      final generationAfter = storage.collectionUndoGeneration;
      final counterAfter = storage.collectionUndoLastStep;
      await rejected;
      expect(await storage.getNote(noteIds.first), isNull);
      expect(
        (await storage.getCard(cardIds.last))!.queue,
        models.CardQueue.suspended,
      );
      expect(storage.collectionUndoGeneration, generationAfter);
      expect(storage.collectionUndoLastStep, counterAfter);
      await controller.undoLastCollectionOperation(); // legitimate newer change
      expect(
        (await storage.getCard(cardIds.last))!.toProto(),
        oldCard.toProto(),
      );
      expect(retainedCardRow(), oldCardRow);
      final abaGeneration = storage.collectionUndoGeneration;
      final abaCounter = storage.collectionUndoLastStep;
      await expectLater(history(false, expected, () => true), throwsStateError);
      expect(await storage.getNote(noteIds.first), isNull);
      expect(storage.collectionUndoGeneration, abaGeneration);
      expect(storage.collectionUndoLastStep, abaCounter);
      Map<String, Object> rows(sqlite.Database db) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type'),
        ])
          table: db
              .select('SELECT * FROM $table ORDER BY $order')
              .map((row) => Map<String, Object?>.of(row))
              .toList(),
      };
      final live = rows(database);
      await runtime.close();
      final cold = sqlite.sqlite3.open(
        '${directory.path}/collection.anki2',
        mode: sqlite.OpenMode.readOnly,
      );
      try {
        expect(rows(cold), live);
      } finally {
        cold.close();
      }
    },
  );

  for (final legacyGraves in [false, true]) {
    test(
      'physical Browser deletion preserves raw imported rows and keyed/legacy graves ($legacyGraves)',
      () async {
        // Exercise both storage schema shapes in independent disposable DBs.
        database.execute('DROP TABLE graves');
        database.execute(
          'CREATE TABLE graves (usn INTEGER NOT NULL, oid INTEGER NOT NULL, '
          'type INTEGER NOT NULL${legacyGraves ? '' : ', PRIMARY KEY (oid,type)'})',
        );
        expect(storage.canCaptureEmptyCardDeletionGraves, !legacyGraves);
        const rawTags = '  zeta  Alpha  ';
        const rawNoteData = ' { "legacy" : "opaque" } ';
        const rawCardData = ' { "s":2, "d":3, "unknown": [1,2] } ';
        database.execute('UPDATE notes SET flags=?,data=?,tags=? WHERE id=?', [
          7,
          rawNoteData,
          rawTags,
          noteIds.first.toInt(),
        ]);
        database.execute('UPDATE cards SET flags=?,data=? WHERE id=?', [
          3,
          rawCardData,
          cardIds.first.toInt(),
        ]);
        database.execute('UPDATE cards SET data=? WHERE id=?', [
          ' { "legacy":"control" } ',
          cardIds.last.toInt(),
        ]);
        database.execute('INSERT INTO graves (oid,type,usn) VALUES (?,?,?)', [
          cardIds[1].toInt(),
          0,
          37,
        ]);
        if (legacyGraves) {
          database.execute('INSERT INTO graves (oid,type,usn) VALUES (?,?,?)', [
            cardIds[1].toInt(),
            0,
            38,
          ]);
        }
        storage.revlog.addRevlogEntry(
          models.RevlogEntry(
            id: models.RevlogId(Int64(1700000000200)),
            cardId: cardIds.first,
            usn: -1,
            buttonChosen: 3,
            interval: 17,
            lastInterval: 8,
            easeFactor: 2500,
            takenMillis: 1234,
            reviewKind: models.RevlogReviewKind.review,
          ),
        );
        Map<String, Object> rows(sqlite.Database db) => {
          for (final (table, order) in [
            ('notes', 'id'),
            ('cards', 'id'),
            ('revlog', 'id'),
            ('graves', 'oid,type,usn'),
            ('col', 'id'),
            ('decks', 'id'),
            ('deck_config', 'id'),
            ('config', 'key'),
          ])
            table: db
                .select('SELECT * FROM $table ORDER BY $order')
                .map((row) => Map<String, Object?>.of(row))
                .toList(),
        };
        final controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        final snapshot = await controller.search('Question 1');
        final selected = [snapshot.rows.first.id];
        await controller.updateSelection(selected);
        final original = rows(database);
        final preview = await controller.prepareBrowserDelete(
          snapshot,
          selected,
          () => true,
        );
        expect(preview.affectedCardCount, 2);
        final receipt = await preview.apply();
        expect(receipt.historyAvailable, isTrue);
        final deleted = rows(database);
        expect(
          database
              .select(
                'SELECT usn FROM graves WHERE oid=? AND type=0 ORDER BY usn',
                [cardIds[1].toInt()],
              )
              .map((row) => row['usn']),
          legacyGraves ? [37, 38] : [37],
        );
        final history = preview.history!;
        final undone = await history(
          false,
          controller.collectionUndoGeneration,
          () => true,
        );
        expect(undone.persistenceConfirmed, isTrue);
        expect(undone.historyAvailable, isTrue);
        expect(rows(database), original);
        expect(
          database
              .select('SELECT flags,data,tags FROM notes WHERE id=?', [
                noteIds.first.toInt(),
              ])
              .single
              .values
              .toList(),
          [7, rawNoteData, rawTags],
        );
        expect(
          database.select('SELECT data FROM cards WHERE id=?', [
            cardIds.first.toInt(),
          ]).single['data'],
          rawCardData,
        );
        final redone = await history(
          true,
          controller.collectionUndoGeneration,
          () => true,
        );
        expect(redone.persistenceConfirmed, isTrue);
        expect(rows(database), deleted);
        final secondUndo = await history(
          false,
          controller.collectionUndoGeneration,
          () => true,
        );
        expect(secondUndo.persistenceConfirmed, isTrue);
        expect(rows(database), original);
        await runtime.close();
        final cold = sqlite.sqlite3.open(
          '${directory.path}/collection.anki2',
          mode: sqlite.OpenMode.readOnly,
        );
        try {
          expect(rows(cold), original);
        } finally {
          cold.close();
        }
      },
    );
  }

  test(
    'captured note-mode cardless selection is read-only and single-use',
    () async {
      final note =
          models.Note.newNote(basicNotetype, randomU64: () => BigInt.from(999))
            ..setField(0, 'Standalone zero card fixture')
            ..setField(1, 'Answer')
            ..prepareForUpdate(basicNotetype, normalizeText: false);
      await storage.addNote(note);
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      await controller.selectBrowserDeck(null);
      await controller.updateMode(BrowserColumnMode.notes);
      await controller.updateSort(const BrowserSortNoOrdering());
      expect(await storage.getNote(note.id), isNotNull);
      expect(await storage.allCardsOfNote(note.id), isEmpty);
      final snapshot = await controller.search('nid:${note.id}');
      expect(
        snapshot.rows.single.id.bigValue,
        BigInt.parse(note.id.toString()),
      );
      expect(snapshot.rows.single.error, BrowserRowError.databaseCheckRequired);
      final rows = [snapshot.rows.single.id];
      await controller.updateSelection(rows);
      final step = storage.collectionUndoLastStep;
      final generation = storage.collectionUndoGeneration;
      final preview = await controller.prepareBrowserDelete(
        snapshot,
        rows,
        () => true,
      );
      expect(preview.noteCount, 0);
      expect(preview.selectedCardCount, 0);
      expect(preview.affectedCardCount, 0);
      final result = await preview.apply();
      expect(result.changed, isFalse);
      expect(await storage.getNote(note.id), isNotNull);
      expect(storage.collectionUndoLastStep, step);
      expect(storage.collectionUndoGeneration, generation);
      await expectLater(preview.apply(), throwsStateError);
    },
  );

  test(
    'deleting a selected card deletes its note and refreshes the active search',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final snapshot = await controller.search('Question 1');
      expect(snapshot.rows, hasLength(2));
      final currentDeck = storage.currentDeckId;
      database.execute('UPDATE col SET mod = 1');

      await controller.performBulkAction(CardBrowserBulkAction.delete, [
        snapshot.rows.first.id,
      ]);
      final refreshed = await controller.refresh();

      expect(await storage.getNote(noteIds.first), isNull);
      expect(await storage.allCardsOfNote(noteIds.first), isEmpty);
      expect(refreshed.rows, isEmpty);
      expect(
        database.select('SELECT mod FROM col').single['mod'],
        greaterThan(1),
      );
      expect(storage.currentDeckId, currentDeck);
    },
  );

  test(
    'delete undo restores notes, sibling cards, and review history losslessly',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final snapshot = await controller.search('Question 1');
      final note = (await storage.getNote(noteIds.first))!;
      final cards = await storage.allCardsOfNote(noteIds.first);
      final revlog = models.RevlogEntry(
        id: models.RevlogId(Int64.parseInt('9007199254741123')),
        cardId: cards.first.id,
        usn: -1,
        buttonChosen: 3,
        interval: 17,
        lastInterval: 8,
        easeFactor: 2500,
        takenMillis: 1234,
        reviewKind: models.RevlogReviewKind.review,
      );
      storage.revlog.addRevlogEntry(revlog);
      final currentDeck = storage.currentDeckId;

      await controller.performBulkAction(CardBrowserBulkAction.delete, [
        snapshot.rows.first.id,
      ]);
      expect(await storage.getNote(note.id), isNull);
      expect(storage.revlog.getRevlogEntry(revlog.id), isNull);
      final deletionChanges = storage.collectionUndoChanges;
      expect(
        deletionChanges.where(
          (change) =>
              change.table == 'graves' &&
              change.kind == CollectionUndoChangeKind.card &&
              change.variant == CollectionUndoChangeVariant.graveAdded,
        ),
        hasLength(cards.length),
      );
      expect(
        deletionChanges.where(
          (change) =>
              change.table == 'graves' &&
              change.kind == CollectionUndoChangeKind.note &&
              change.variant == CollectionUndoChangeVariant.graveAdded,
        ),
        hasLength(1),
      );

      await controller.undoLastCollectionOperation();
      expect(
        (await storage.getNote(note.id))!.toProto().writeToBuffer(),
        note.toProto().writeToBuffer(),
      );
      expect(await storage.allCardsOfNote(note.id), hasLength(cards.length));
      final restoredReview = storage.revlog.getRevlogEntry(revlog.id)!;
      expect(
        restoredReview.toProto().writeToBuffer(),
        revlog.toProto().writeToBuffer(),
      );
      expect(storage.hasDeletionGrave(note.id, note: true), isFalse);
      for (final card in cards) {
        expect(storage.hasDeletionGrave(card.id, note: false), isFalse);
      }
      expect(storage.currentDeckId, currentDeck);

      await controller.redoLastCollectionOperation();
      expect(storage.hasDeletionGrave(note.id, note: true), isTrue);
      for (final card in cards) {
        expect(storage.hasDeletionGrave(card.id, note: false), isTrue);
      }
    },
  );

  test(
    'Notes mode delete follows AnkiDroid card-ID mapping for cardless notes',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.load();
      await controller.updateMode(BrowserColumnMode.notes);
      final notetypes = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final basic = notetypes.firstWhere((value) => value.name == 'Basic');
      final orphan = models.Note.newNote(
        basic,
        randomU64: () => BigInt.from(99),
      );
      orphan.setField(0, 'Orphaned question');
      orphan.setField(1, 'Orphaned answer');
      orphan.prepareForUpdate(basic, normalizeText: false);
      await storage.addNote(orphan);

      await controller.performBulkAction(CardBrowserBulkAction.delete, [
        BrowserRowId.bigInt(BigInt.parse(orphan.id.toString())),
      ]);
      expect((await storage.getNote(orphan.id))!.fields, [
        'Orphaned question',
        'Orphaned answer',
      ]);
      expect(await storage.allCardsOfNote(orphan.id), isEmpty);
    },
  );

  test('empty bulk selection leaves collection data unchanged', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await controller.load();
    for (final action in CardBrowserBulkAction.values) {
      await controller.performBulkAction(action, const []);
    }
    await controller.performBulkMarkAction(const []);
    await controller.performBulkFlagAction(const [], PreviewerFlag.red);
    for (final id in cardIds) {
      expect((await storage.getCard(id))!.queue, models.CardQueue.newCard);
    }
    for (final id in noteIds) {
      expect(await storage.getNote(id), isNotNull);
    }
  });

  test(
    'Notes mode loads retained selections outside current results',
    () async {
      final currentNote = BrowserRowId.bigInt(
        BigInt.parse(noteIds.last.toString()),
      );
      final retainedNote = BrowserRowId.bigInt(
        BigInt.parse(noteIds.first.toString()),
      );
      final preview = await CollectionCardBrowserPreviewLoader(runtime).load(
        mode: BrowserColumnMode.notes,
        rowIds: [currentNote],
        selectedRows: [retainedNote, currentNote],
      );
      final expected = [
        for (final noteId in [noteIds.first, noteIds.last])
          for (final card in await storage.allCardsOfNote(noteId))
            BigInt.parse(card.id.toString()),
      ];

      expect(preview.cards.map((card) => card.id), expected);
      expect(preview.currentIndex, 0);
    },
  );

  test(
    'Previewer mark and flag actions persist on the exact 64-bit card',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final exactCardId = Int64.parseInt('9007199254740997');
      await storage.addOrUpdateCard(
        models.Card.fromProto(
          (await storage.getCard(cardIds.first))!.toProto()..id = exactCardId,
        ),
      );
      final id = BigInt.parse(exactCardId.toString());
      final exactNoteId = noteIds.first;
      expect(await controller.resolveNoteIdForPreviewCard(id), exactNoteId);
      expect(await controller.isMarked(id), isFalse);

      await controller.toggleMark(id);
      expect(await controller.isMarked(id), isTrue);
      expect((await storage.getNote(exactNoteId))!.tags, contains('marked'));
      expect(
        (await storage.getNote(noteIds.last))!.tags,
        isNot(contains('marked')),
      );

      await controller.setFlag(id, PreviewerFlag.purple);
      expect(await controller.flagFor(id), PreviewerFlag.purple);
      expect(
        (await storage.getCard(exactCardId))!.flags,
        PreviewerFlag.purple.code,
      );
      expect(
        (await storage.getCard(cardIds.first))!.flags,
        PreviewerFlag.none.code,
      );

      await controller.toggleMark(id);
      expect(await controller.isMarked(id), isFalse);
      await expectLater(
        controller.setFlag(BigInt.from(999), PreviewerFlag.red),
        throwsStateError,
      );
    },
  );

  test(
    'bulk mark toggles every selected note and is undoable and redoable',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      await controller.updateMode(BrowserColumnMode.notes);
      final selected = [
        BrowserRowId.bigInt(BigInt.parse(noteIds.last.toString())),
        BrowserRowId.bigInt(BigInt.parse(noteIds.first.toString())),
      ];
      final firstNote = (await storage.getNote(noteIds.first))!;
      firstNote
        ..tags.add('marked')
        ..usn = 12
        ..mtimeSecs = Int64(123);
      await storage.updateNote(firstNote);
      final originalSecondNote = (await storage.getNote(noteIds.last))!;
      originalSecondNote
        ..usn = 13
        ..mtimeSecs = Int64(456);
      await storage.updateNote(originalSecondNote);

      await controller.performBulkMarkAction(selected);
      expect((await storage.getNote(noteIds.first))!.tags, contains('marked'));
      expect((await storage.getNote(noteIds.last))!.tags, contains('marked'));
      expect((await storage.getNote(noteIds.last))!.usn, -1);
      expect(
        (await storage.getNote(noteIds.last))!.mtimeSecs,
        greaterThan(Int64(456)),
      );
      expect(controller.canUndoCollectionOperation, isTrue);
      await controller.undoLastCollectionOperation();
      expect((await storage.getNote(noteIds.first))!.tags, contains('marked'));
      expect(
        (await storage.getNote(noteIds.last))!.tags,
        isNot(contains('marked')),
      );
      expect((await storage.getNote(noteIds.last))!.usn, 13);
      expect((await storage.getNote(noteIds.last))!.mtimeSecs, Int64(456));
      await controller.redoLastCollectionOperation();
      expect((await storage.getNote(noteIds.last))!.tags, contains('marked'));
      expect((await storage.getNote(noteIds.last))!.usn, -1);

      await controller.performBulkMarkAction(selected);
      expect(
        (await storage.getNote(noteIds.first))!.tags,
        isNot(contains('marked')),
      );
      expect(
        (await storage.getNote(noteIds.last))!.tags,
        isNot(contains('marked')),
      );
    },
  );

  test('Cards mode bulk mark resolves distinct selected card notes', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    final firstNote = (await storage.getNote(noteIds.first))!;
    firstNote.tags.add('marked');
    await storage.updateNote(firstNote);
    final exactCardId = Int64.parseInt('9007199254740995');
    await storage.addOrUpdateCard(
      models.Card.fromProto(
        (await storage.getCard(cardIds[1]))!.toProto()..id = exactCardId,
      ),
    );
    await controller.performBulkMarkAction([
      BrowserRowId.bigInt(BigInt.parse(exactCardId.toString())),
      BrowserRowId.bigInt(BigInt.parse(cardIds.last.toString())),
    ]);

    expect((await storage.getNote(noteIds.first))!.tags, contains('marked'));
    expect((await storage.getNote(noteIds.last))!.tags, contains('marked'));
    expect((await storage.getNote(noteIds.first))!.fields.first, 'Question 1');
  });

  test('Notes mode bulk mark skips selected notes with no cards', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    await storage.removeCard(cardIds[0]);
    await storage.removeCard(cardIds[1]);
    await controller.updateMode(BrowserColumnMode.notes);
    final generation = controller.collectionUndoGeneration;

    await controller.performBulkMarkAction([
      BrowserRowId.bigInt(BigInt.parse(noteIds.first.toString())),
    ]);

    expect(
      (await storage.getNote(noteIds.first))!.tags,
      isNot(contains('marked')),
    );
    expect(controller.collectionUndoGeneration, generation);
  });

  test('bulk flag preserves selected card IDs and clears with none', () async {
    final controller = CollectionCardBrowserController(
      runtime,
      preferences: preferences,
    );
    final exactCardId = Int64.parseInt('9007199254740997');
    await storage.addOrUpdateCard(
      models.Card.fromProto(
        (await storage.getCard(cardIds.first))!.toProto()
          ..id = exactCardId
          ..flags = PreviewerFlag.blue.code
          ..usn = 17
          ..mtimeSecs = Int64(789),
      ),
    );
    final selected = [
      BrowserRowId.bigInt(BigInt.parse(exactCardId.toString())),
      BrowserRowId.bigInt(BigInt.parse(cardIds.last.toString())),
    ];

    await controller.performBulkFlagAction(selected, PreviewerFlag.purple);
    expect((await storage.getCard(exactCardId))!.usn, -1);
    expect(
      (await storage.getCard(exactCardId))!.mtimeSecs,
      greaterThan(Int64(789)),
    );
    expect(
      (await storage.getCard(exactCardId))!.flags,
      PreviewerFlag.purple.code,
    );
    expect(
      (await storage.getCard(cardIds.last))!.flags,
      PreviewerFlag.purple.code,
    );
    expect(controller.canUndoCollectionOperation, isTrue);
    await controller.undoLastCollectionOperation();
    expect(
      (await storage.getCard(exactCardId))!.flags,
      PreviewerFlag.blue.code,
    );
    expect((await storage.getCard(exactCardId))!.usn, 17);
    expect((await storage.getCard(exactCardId))!.mtimeSecs, Int64(789));
    expect(
      (await storage.getCard(cardIds.last))!.flags,
      PreviewerFlag.none.code,
    );
    await controller.redoLastCollectionOperation();

    await controller.performBulkFlagAction(selected, PreviewerFlag.none);
    expect(
      (await storage.getCard(exactCardId))!.flags,
      PreviewerFlag.none.code,
    );
    expect(
      (await storage.getCard(cardIds.last))!.flags,
      PreviewerFlag.none.code,
    );
    expect(
      (await storage.getCard(cardIds.first))!.flags,
      PreviewerFlag.none.code,
    );
  });

  test(
    'bulk actions reject stale selected IDs without committing history',
    () async {
      final controller = CollectionCardBrowserController(
        runtime,
        preferences: preferences,
      );
      final stale = [BrowserRowId.bigInt(BigInt.from(999999))];
      final generation = controller.collectionUndoGeneration;

      await expectLater(
        controller.performBulkMarkAction(stale),
        throwsStateError,
      );
      await expectLater(
        controller.performBulkFlagAction(stale, PreviewerFlag.red),
        throwsStateError,
      );
      expect(controller.collectionUndoGeneration, generation);
    },
  );
}

class _FieldSearchColumnBarrier extends SharedPreferencesAsync {
  final armed = Completer<void>();
  final entered = Completer<void>();
  final release = Completer<void>();

  @override
  Future<String?> getString(String key) async {
    if (armed.isCompleted && key == 'activeCols' && !entered.isCompleted) {
      entered.complete();
      await release.future;
    }
    return super.getString(key);
  }
}

class _Images
    implements
        CollectionMediaStorage,
        CollectionMediaImportStorage,
        CollectionMediaTrash {
  @override
  Future<String> mediaVersion() async => 'version';
  @override
  Future<bool> hasTrash() async => false;
  @override
  Future<void> moveToTrash(
    List<String> names, {
    required String version,
  }) async => moved.addAll(names);
  final moved = <String>[];
  @override
  Future<void> restoreTrash() async {}

  final files = <String, List<int>>{};
  bool fail = false;
  @override
  Future<Stream<List<int>>?> read(String name) async =>
      files[name] == null ? null : Stream.value(files[name]!);
  @override
  Future<Iterable<String>> list() async => files.keys;
  @override
  void close() {}
  @override
  Future<String?> addFilesIfAbsent(Map<String, List<int>> batch) async {
    if (batch.keys.any(files.containsKey)) return null;
    files.addAll(batch);
    return 'token';
  }

  @override
  Future<void> commitFilesIfOwned(Iterable<String> names, String token) async {
    if (fail) throw StateError('commit');
  }

  @override
  Future<void> removeFilesIfOwned(Iterable<String> names, String token) async {
    names.forEach(files.remove);
  }
}
