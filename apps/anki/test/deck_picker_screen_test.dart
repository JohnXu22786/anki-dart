/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:desktop_drop/desktop_drop.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';
import 'dart:ui' show Tristate;

import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show DirectoryCollectionMediaStorage;
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:sqlite3/sqlite3.dart' as sqlite;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_app/deck_shortcut_host.dart';
import 'package:anki_app/text_export_delivery.dart';
import 'package:anki_app/import_file.dart';
import 'package:anki_app/deck_description_editor.dart';
import 'package:anki_app/deck_options_editor.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show GraphPreferences, GraphsResponse;
import 'package:anki_app/media_check_screen.dart';
import 'package:anki_backend_models/anki_backend_models.dart'
    show FsrsTrainingProgress, FsrsTrainingSplitProgress, normalizeDeckName;
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync_proto;
import 'package:anki_backend_protocol/anki/import_export.pb.dart'
    as import_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart'
    show DeckConfig_Config_LeechAction;
import 'package:anki_dart/anki_dart.dart';
import 'package:anki_search_parser/anki_search_parser.dart' as search_parser;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show
        CollectionApkgImportRejectedException,
        CurrentPresetRenameOutcome,
        CollectionSqliteDriver,
        CollectionCsvImportCommittedFlushException,
        CsvDestinationError,
        DatabaseCheckProgress,
        DatabaseCheckResult,
        DatabaseCheckStage,
        FsrsCurrentPresetParametersResult;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sembast/sembast_memory.dart' hide Finder;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets(
    'normal Options displays the exact preset and associated decks without writes',
    (tester) async {
      final previousPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-preset-members-',
      );
      final first = ProfileId.defaultId;
      final second = const ProfileId('preset-other');
      String file(ProfileId profile) =>
          '${directory.path}/${profile.value}.anki2';
      io.Directory mediaDir(ProfileId owner) =>
          io.Directory('${directory.path}/${owner.value}.media');
      var failNextPresetFlush = false;
      Completer<void>? holdNextPresetFlush;
      Completer<void>? enteredPresetFlush;
      late sqlite.Database db;
      late CollectionRuntime runtime;
      late CollectionDeckPickerRepository repository;
      var created = false;
      var safelyClosed = false;
      var uncertain = false;
      Future<T> native<T extends Object>(
        String stage,
        Future<T> Function() work,
      ) async {
        debugPrint('Preset association fixture: $stage (start)');
        try {
          final result = await tester.runAsync(
            () => Future<T>.sync(work).timeout(
              const Duration(seconds: 12),
              onTimeout: () =>
                  throw TimeoutException('Preset association fixture: $stage'),
            ),
          );
          if (result == null) {
            throw tester.takeException() ??
                StateError('Incomplete stage: $stage');
          }
          debugPrint('Preset association fixture: $stage (done)');
          return result;
        } on TimeoutException {
          uncertain = true;
          rethrow;
        }
      }

      Future<void> until(String stage, bool Function() ready) async {
        debugPrint('Preset association fixture: $stage (waiting)');
        for (var frame = 0; frame < 120 && !ready(); frame++) {
          final ticked = await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 25));
            return true;
          });
          if (ticked != true) {
            throw tester.takeException() ??
                StateError('Incomplete frame: $stage');
          }
          await tester.pump(const Duration(milliseconds: 25));
        }
        expect(ready(), isTrue, reason: stage);
        debugPrint('Preset association fixture: $stage (ready)');
      }

      // A lifecycle operation can be chained after a queue callback created
      // by the widget. Admit it in real async, pump both zones until its
      // handled completion receipt arrives, and only then join in real async.
      Future<void> drainNative(
        String stage,
        Future<void> Function() work,
      ) async {
        Future<void>? receipt;
        var settled = false;
        (Object, StackTrace)? failure;
        try {
          await native('start $stage', () async {
            receipt = Future<void>.sync(work).then<void>(
              (_) {
                settled = true;
              },
              onError: (Object error, StackTrace stack) {
                failure = (error, stack);
                settled = true;
              },
            );
            return true;
          });
          await until('$stage receipt', () => settled);
          await native('join $stage', () async {
            await receipt;
            if (failure case final error?) {
              Error.throwWithStackTrace(error.$1, error.$2);
            }
            return true;
          });
        } catch (_) {
          if (receipt != null && !settled) uncertain = true;
          rethrow;
        }
      }

      Future<void> settle(String stage) async {
        await tester.pump();
        await until(stage, () => !tester.binding.hasScheduledFrame);
      }

      Future<void> tap(String stage, Finder finder) async {
        final visible = finder.hitTestable();
        await until('$stage visible', () => visible.evaluate().length == 1);
        debugPrint('Preset association fixture: $stage (tap start)');
        await tester.tap(visible);
        debugPrint('Preset association fixture: $stage (tap done)');
      }

      addTearDown(() {
        SharedPreferencesAsyncPlatform.instance = previousPreferences;
        if (safelyClosed && !uncertain) directory.deleteSync(recursive: true);
      });
      Future<void> open(ProfileId profile) async {
        await runtime.switchProfile(profile, () async {});
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
      }

      Map<String, Object> snapshot(sqlite.Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type'),
          ('decks', 'id'),
          ('deck_config', 'id'),
          ('config', 'key'),
          ('notetypes', 'id'),
          ('fields', 'ntid,ord'),
          ('templates', 'ntid,ord'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
      Map<String, Object> fullSnapshot(
        sqlite.Database connection,
        ProfileId owner,
      ) => {
        ...snapshot(connection),
        'tags':
            connection
                .select('SELECT * FROM tags')
                .map((row) => jsonEncode(row.values.toList()))
                .toList()
              ..sort(),
        'col': [
          for (final row in connection.select('SELECT * FROM col'))
            Map<String, Object?>.of(row)..remove('mod'),
        ],
        'media': {
          for (final entry in mediaDir(owner).listSync().whereType<io.File>())
            entry.uri.pathSegments.last: entry.readAsBytesSync(),
        },
      };
      Map<String, Object> coldFull(ProfileId profile) {
        final connection = sqlite.sqlite3.open(
          file(profile),
          mode: sqlite.OpenMode.readOnly,
        );
        try {
          registerUnicaseCollation(connection);
          return fullSnapshot(connection, profile);
        } finally {
          connection.close();
        }
      }

      Map<String, Object> cold(ProfileId profile) {
        final connection = sqlite.sqlite3.open(
          file(profile),
          mode: sqlite.OpenMode.readOnly,
        );
        try {
          registerUnicaseCollation(connection);
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      late Int64 rootId;
      late Int64 childId;
      late Int64 separateId;
      late Int64 decoyId;
      late Int64 fixtureCardId;
      late Int64 filteredFixtureDeckId;
      late Int64 normalFixtureCardId;
      late Int64 controlFixtureCardId;
      final presetId = Int64.parseInt('9007199254740995');
      final decoyPresetId = Int64.parseInt('9007199254740996');
      late List<int> decoyConfigBytes;
      late Map<String, Object> before;
      try {
        await native('seed and reopen first collection', () async {
          runtime = CollectionRuntime(
            locationForProfile: (profile) async => file(profile),
            createDriverForProfile: (owner) async {
              final media = mediaDir(owner)..createSync(recursive: true);
              return CollectionSqliteDriver(
                openDatabase: (path) => db = sqlite.sqlite3.open(path),
                mediaStorage: DirectoryCollectionMediaStorage(media),
                flush: () async {
                  if (holdNextPresetFlush case final gate?) {
                    holdNextPresetFlush = null;
                    enteredPresetFlush?.complete();
                    await gate.future;
                  }
                  if (failNextPresetFlush) {
                    failNextPresetFlush = false;
                    throw StateError(
                      'injected preset rename persistence failure',
                    );
                  }
                },
              );
            },
          );
          repository = CollectionDeckPickerRepository(runtime);
          created = true;
          await open(first);
          final storage = runtime.storage!;
          storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
            models.DeckConfig(
              id: presetId,
              name: 'Preset "A" special',
              inner: models.DeckConfig.defaults().inner
                ..newPerDay = 37
                ..initialEase = 0.25, // Raw legacy value; read-normalization must not rewrite it on rename.
            ),
          );
          storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
            models.DeckConfig(
              id: decoyPresetId,
              name: 'Preset "A" special decoy',
              inner: models.DeckConfig.defaults().inner..newPerDay = 91,
            ),
          );
          final config = storage.deckConfigs.getDeckConfig(presetId)!;
          final decoy = storage.deckConfigs.getDeckConfig(decoyPresetId)!;
          expect(config.id, presetId);
          expect(decoy.id, decoyPresetId);
          expect(config.id, isNot(decoy.id));
          decoyConfigBytes = decoy.toProto().writeToBuffer();
          final root = await storage.getOrCreateNormalDeck('Options root');
          final child = await storage.getOrCreateNormalDeck(
            'Options root::Child "A"',
          );
          final separate = await storage.getOrCreateNormalDeck(
            'Separate::Child "A"',
          );
          final unrelated = await storage.getOrCreateNormalDeck(
            'Options root::Decoy',
          );
          rootId = root.id;
          childId = child.id;
          separateId = separate.id;
          decoyId = unrelated.id;
          for (final (deck, id) in [
            (root, presetId),
            (child, presetId),
            (separate, presetId),
            (unrelated, decoy.id),
          ]) {
            storage.decks.updateDeck(
              models.Deck(
                id: deck.id,
                name: deck.name,
                mtimeSecs: deck.mtimeSecs,
                usn: deck.usn,
                common: deck.common,
                kind: models.DeckKind.normal(
                  (deck.kind as models.NormalDeckKind).value.deepCopy()
                    ..configId = id,
                ),
              ),
            );
          }
          final filtered = storage.decks.addDeck(
            models.Deck(
              name: 'Filtered original member',
              kind: models.DeckKind.filtered(deck_proto.Deck_Filtered()),
            ),
          );
          filteredFixtureDeckId = filtered.id;
          final types = await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          );
          final basic = types.firstWhere((type) => type.name == 'Basic');
          final note = models.Note.newNote(basic, randomU64: () => BigInt.one)
            ..setField(0, 'Fixture')
            ..setField(1, 'Answer')
            ..prepareForUpdate(basic, normalizeText: false);
          await storage.addNote(note);
          final card = await storage.addCard(
            models.Card.newCard(
              noteId: note.id,
              templateIdx: 0,
              deckId: filtered.id,
              due: 0,
            ),
          );
          fixtureCardId = card;
          Future<Int64> addSearchCard(Int64 did, int marker) async {
            final fixture =
                models.Note.newNote(basic, randomU64: () => BigInt.from(marker))
                  ..setField(0, 'Search fixture $marker')
                  ..setField(1, 'Answer')
                  ..prepareForUpdate(basic, normalizeText: false);
            await storage.addNote(fixture);
            return storage.addCard(
              models.Card.newCard(
                noteId: fixture.id,
                templateIdx: 0,
                deckId: did,
                due: 0,
              ),
            );
          }

          normalFixtureCardId = await addSearchCard(rootId, 2);
          controlFixtureCardId = await addSearchCard(decoyId, 3);
          expect({
            fixtureCardId,
            normalFixtureCardId,
            controlFixtureCardId,
          }, hasLength(3));
          db.execute('UPDATE cards SET odid=? WHERE id=?', [
            childId.toInt(),
            card.toInt(),
          ]);
          io.File('${mediaDir(first).path}/preset-owner-media.bin')
              .writeAsBytesSync([1, 5, 33, 255]);
          await runtime.flushPendingWrites();
          before = snapshot(db);
          await runtime.close();
          expect(cold(first), before);
          await open(first);
          expect(snapshot(db), before);
          return true;
        });

        Future<void> mountPicker({ProfileId? profile}) async {
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: DeckPickerScreen(
                repository: repository,
                profileId: (profile ?? first).value,
              ),
            ),
          );
          final deckName = profile == second ? 'B-only root' : 'Options root';
          await until(
            'mount picker',
            () =>
                find
                    .byTooltip('More actions for $deckName')
                    .hitTestable()
                    .evaluate()
                    .length ==
                1,
          );
        }

        Future<void> showOptions({
          bool loading = false,
          bool rejected = false,
          String deckName = 'Options root',
        }) async {
          await tap(
            'open deck action menu',
            find.byTooltip('More actions for $deckName'),
          );
          await settle('deck action menu animation');
          await tester.drag(find.byType(ListView).last, const Offset(0, -500));
          await settle('scroll deck action menu');
          final item = find.text('Deck options');
          await until(
            'deck options menu item',
            () => item.evaluate().length == 1,
          );
          await tester.ensureVisible(item);
          await tap('open deck options', item);
          if (rejected) {
            await settle('rejected owner menu closes');
          } else if (loading) {
            await until(
              'held association visible',
              () =>
                  find.text('Loading preset association').evaluate().length ==
                  1,
            );
          } else {
            await until(
              'actual preset association visible',
              () =>
                  find
                      .byKey(const ValueKey('deck-preset-association'))
                      .evaluate()
                      .length ==
                  1,
            );
            await settle('options editor animation');
          }
        }

        await mountPicker();
        final source = repository.capturePresetAssociation(
          DeckPickerDeck(
            id: rootId.toInt(),
            exactId: rootId,
            name: 'Options root',
          ),
          visibleProfileId: first.value,
        );
        final actual = await native(
          'load exact initial association',
          source.load,
        );
        await tester.pump();
        expect(actual.presetId, presetId);
        expect(actual.decks.map((member) => member.id).toSet(), {
          rootId,
          childId,
          separateId,
        });
        expect(actual.selectedDeckId, rootId);
        await showOptions();
        final panel = find.byKey(const ValueKey('deck-preset-association'));
        expect(panel, findsOneWidget);
        expect(find.text('Current preset: Preset "A" special'), findsOneWidget);
        expect(find.text('Associated normal decks: 3'), findsOneWidget);
        await tap(
          'toggle preset association',
          find.text('Current preset: Preset "A" special'),
        );
        await settle('expand original association');
        for (final (id, name) in [
          (rootId, 'Options root'),
          (childId, 'Options root::Child "A"'),
          (separateId, 'Separate::Child "A"'),
        ]) {
          final row = find.byKey(ValueKey('deck-preset-member-$id'));
          expect(row, findsOneWidget);
          expect(
            tester.widget<ListTile>(row).title,
            isA<Text>().having((text) => text.data, 'name', name),
          );
          expect(tester.widget<ListTile>(row).selected, id == rootId);
        }
        expect(
          find.byKey(ValueKey('deck-preset-member-$decoyId')),
          findsNothing,
        );
        expect(
          find.descendant(
            of: panel,
            matching: find.text('Filtered original member'),
          ),
          findsNothing,
        );
        expect(find.text('Current deck'), findsOneWidget);
        expect(snapshot(db), before);
        await tap(
          'toggle preset association',
          find.text('Current preset: Preset "A" special'),
        );
        await settle('collapse original association');
        final input = find.byKey(const ValueKey('deck-new-limit'));
        final save = find.descendant(
          of: find.byType(DeckOptionsEditor),
          matching: find.widgetWithText(FilledButton, 'Save'),
        );
        Future<void> requireEnabledSave(String stage, String value) async {
          await tester.pump();
          await until(
            '$stage Save enabled',
            () => tester.widget<FilledButton>(save).onPressed != null,
          );
          expect(tester.widget<TextField>(input).controller!.text, value);
          expect(
            tester
                .widget<DeckOptionsEditor>(find.byType(DeckOptionsEditor))
                .presetAssociation!
                .isCurrent(),
            isTrue,
          );
        }

        await tester.ensureVisible(input);
        expect(tester.widget<TextField>(input).controller!.text, '37');
        await tester.enterText(input, '38');
        await tester.ensureVisible(
          find.text('Current preset: Preset "A" special'),
        );
        await tap(
          'toggle preset association',
          find.text('Current preset: Preset "A" special'),
        );
        await settle('expand dirty association');
        expect(tester.widget<TextField>(input).controller!.text, '38');
        final renameTile = find.byKey(const ValueKey('rename-current-preset'));
        final renameField = find.byKey(
          const ValueKey('rename-current-preset-name'),
        );
        final renameDialog = find.ancestor(
          of: renameField,
          matching: find.byType(AlertDialog),
        );
        Finder renameAction(String label) =>
            find.descendant(of: renameDialog, matching: find.text(label));
        Future<void> showRename({
          String expectedName = 'Preset "A" special',
        }) async {
          await tester.ensureVisible(renameTile);
          await until(
            'rename enabled',
            () => tester.widget<ListTile>(renameTile).onTap != null,
          );
          await tap('current preset rename', renameTile);
          await until(
            'rename dialog loaded',
            () => renameField.evaluate().length == 1,
          );
          await settle('rename dialog animation');
          expect(
            tester.widget<TextFormField>(renameField).initialValue,
            expectedName,
          );
        }

        final initialGeneration = repository.collectionUndoGeneration;
        final fullBefore = fullSnapshot(db, first);
        Future<void> browserMatches(String name, bool expected) async {
          await native('Browser preset predicate $name', () async {
            final browser = CollectionCardBrowserController(runtime);
            await browser.loadSelectedBrowserDeck();
            await browser.selectBrowserDeck(null);
            final escaped = name.replaceAll('"', r'\"');
            final query = '"preset:$escaped"';
            final parsed =
                search_parser.parse(query).single as search_parser.Search;
            // Pinned Core parser preserves escape bytes for preset arguments.
            // A quote-bearing physical name cannot be found by that text query.
            expect((parsed.value as search_parser.Preset).name, escaped);
            final result = await browser.search(query);
            final ids = result.rows.map((row) => row.id).toSet();
            expect(
              ids,
              expected
                  ? {
                      BrowserRowId.bigInt(
                        BigInt.parse(fixtureCardId.toString()),
                      ),
                      BrowserRowId.bigInt(
                        BigInt.parse(normalFixtureCardId.toString()),
                      ),
                    }
                  : isEmpty,
            );
            expect(
              ids,
              isNot(
                contains(
                  BrowserRowId.bigInt(
                    BigInt.parse(controlFixtureCardId.toString()),
                  ),
                ),
              ),
            );
            return true;
          });
        }

        final expectedPresetDecks = {
          for (final id in [rootId, childId, separateId])
            BigInt.parse(id.toString()),
        };
        void expectRawPresetMembership(String name, bool found) {
          final mapping = runtime.storage!.resolveDeckPresetSearchIds([name]);
          if (found) {
            expect(mapping.keys, [name]);
            expect(mapping[name]!.toSet(), expectedPresetDecks);
            expect(mapping[name]!.length, expectedPresetDecks.length);
            expect(
              mapping[name],
              isNot(contains(BigInt.parse(decoyId.toString()))),
            );
          } else {
            expect(mapping, isEmpty);
          }
          for (final (cid, did, odid) in [
            (fixtureCardId, filteredFixtureDeckId, childId),
            (normalFixtureCardId, rootId, Int64.ZERO),
            (controlFixtureCardId, decoyId, Int64.ZERO),
          ]) {
            final row = db.select('SELECT did,odid FROM cards WHERE id=?', [
              cid.toInt(),
            ]).single;
            expect(row['did'], did.toInt());
            expect(row['odid'], odid.toInt());
          }
        }

        expectRawPresetMembership('Preset "A" special', true);
        expectRawPresetMembership('Renamed shared preset', false);
        await browserMatches('Preset "A" special', false);
        await browserMatches('Renamed shared preset', false);
        await native('reject malformed raw names and trigger effects', () async {
          final snapshotBefore = fullSnapshot(db, first);
          final row = db.select(
            'SELECT hex(CAST(name AS BLOB)) AS raw FROM deck_config WHERE id=?',
            [presetId.toInt()],
          ).single['raw'];
          db.execute(
            "UPDATE deck_config SET name=CAST(X'EFBBBF' || CAST(name AS BLOB) AS TEXT) WHERE id=?",
            [presetId.toInt()],
          );
          try {
            final aliased = await source.load();
            await expectLater(source.prepareRename!(aliased), throwsStateError);
            expect(
              db.select(
                'SELECT hex(CAST(name AS BLOB)) AS raw FROM deck_config WHERE id=?',
                [presetId.toInt()],
              ).single['raw'],
              'EFBBBF$row',
            );
          } finally {
            db.execute('UPDATE deck_config SET name=? WHERE id=?', [
              'Preset "A" special',
              presetId.toInt(),
            ]);
          }
          expect(fullSnapshot(db, first), snapshotBefore);
          db.execute(
            "UPDATE deck_config SET name=CAST(X'EFBBBF' || CAST(name AS BLOB) AS TEXT) WHERE id=?",
            [decoyPresetId.toInt()],
          );
          try {
            final beforeMalformedDuplicate = fullSnapshot(db, first);
            final prepared = await source.prepareRename!(await source.load());
            await expectLater(
              prepared('New unique preset', () => true),
              throwsStateError,
            );
            expect(fullSnapshot(db, first), beforeMalformedDuplicate);
          } finally {
            db.execute('UPDATE deck_config SET name=? WHERE id=?', [
              'Preset "A" special decoy',
              decoyPresetId.toInt(),
            ]);
          }
          expect(fullSnapshot(db, first), snapshotBefore);
          db.execute(
            'CREATE TRIGGER preset_fixture_side_effect AFTER UPDATE ON deck_config BEGIN UPDATE cards SET flags=99; END',
          );
          try {
            final prepared = await source.prepareRename!(await source.load());
            await expectLater(
              prepared('Must not fire trigger', () => true),
              throwsStateError,
            );
            expect(fullSnapshot(db, first), snapshotBefore);
            expect(repository.collectionUndoGeneration, initialGeneration);
          } finally {
            db.execute('DROP TRIGGER preset_fixture_side_effect');
          }
          return true;
        });
        final staleParentSave = tester.widget<FilledButton>(save).onPressed;
        await showRename();
        staleParentSave?.call();
        expect(snapshot(db), before);
        await tap('cancel rename', renameAction('Cancel'));
        await settle('cancel rename dialog');
        expect(snapshot(db), before);
        expect(repository.collectionUndoGeneration, initialGeneration);
        await showRename();
        await tap('save exact unchanged rename', renameAction('Save'));
        await settle('unchanged rename finished');
        expect(snapshot(db), before);
        expect(repository.collectionUndoGeneration, initialGeneration);
        await showRename();
        await tester.enterText(renameField, '   ');
        await tap('reject blank rename', renameAction('Save'));
        await until(
          'blank rejected',
          () => find
              .text('Preset rename could not be completed')
              .evaluate()
              .isNotEmpty,
        );
        expect(snapshot(db), before);
        expect(repository.collectionUndoGeneration, initialGeneration);
        await showRename();
        await tester.enterText(renameField, 'preset "a" special decoy');
        await tap('reject duplicate rename', renameAction('Save'));
        await until(
          'duplicate rejected',
          () => find
              .text('Preset rename could not be completed')
              .evaluate()
              .isNotEmpty,
        );
        expect(snapshot(db), before);
        expect(repository.collectionUndoGeneration, initialGeneration);

        await showRename();
        expect(tester.widget<FilledButton>(save).onPressed, isNull);
        await tester.enterText(renameField, 'Renamed shared preset');
        await tap('commit separate rename', renameAction('Save'));
        await until(
          'renamed preset visible',
          () =>
              find
                  .text('Current preset: Renamed shared preset')
                  .evaluate()
                  .length ==
              1,
        );
        expect(tester.widget<TextField>(input).controller!.text, '38');
        expect(
          runtime.storage!.deckConfigs.getDeckConfig(presetId)!.name,
          'Renamed shared preset',
        );
        final renamed = snapshot(db);
        for (final key in before.keys.where((key) => key != 'deck_config')) {
          expect(renamed[key], before[key], reason: key);
        }
        final oldConfigs = before['deck_config'] as List;
        final newConfigs = renamed['deck_config'] as List;
        expect(newConfigs.length, oldConfigs.length);
        for (var i = 0; i < oldConfigs.length; i++) {
          final original = oldConfigs[i] as List;
          final updated = newConfigs[i] as List;
          if (original[0] == presetId.toInt()) {
            expect(updated[0], original[0]);
            expect(updated[1], 'Renamed shared preset');
            expect(updated[3], -1);
            expect(updated[4], original[4], reason: 'raw config BLOB');
          } else {
            expect(updated, original);
          }
        }
        final fullRenamed = fullSnapshot(db, first);
        for (final key in fullBefore.keys.where(
          (key) => key != 'deck_config',
        )) {
          expect(fullRenamed[key], fullBefore[key], reason: 'full rename $key');
        }
        // The live SQLite owner holds an exclusive WAL lock. Keep the
        // process-local physical Undo/Redo history alive here; cold proofs
        // are taken only after the actual collection owner has closed.
        expect(fullSnapshot(db, first), fullRenamed);
        expectRawPresetMembership('Preset "A" special', false);
        expectRawPresetMembership('Renamed shared preset', true);
        await browserMatches('Preset "A" special', false);
        await browserMatches('Renamed shared preset', true);
        expect(fullSnapshot(db, first), fullRenamed);
        expect(snapshot(db), renamed);
        await drainNative('undo physical preset rename', () async {
          await runtime.storage!.undoLastCollectionOperation();
        });
        expect(snapshot(db), before);
        expect(fullSnapshot(db, first), fullBefore);
        expectRawPresetMembership('Preset "A" special', true);
        expectRawPresetMembership('Renamed shared preset', false);
        await browserMatches('Preset "A" special', false);
        await browserMatches('Renamed shared preset', false);
        expect(fullSnapshot(db, first), fullBefore);
        await drainNative('redo physical preset rename', () async {
          await runtime.storage!.redoLastCollectionOperation();
        });
        expect(snapshot(db), renamed);
        expect(fullSnapshot(db, first), fullRenamed);
        expectRawPresetMembership('Preset "A" special', false);
        expectRawPresetMembership('Renamed shared preset', true);
        await browserMatches('Preset "A" special', false);
        await browserMatches('Renamed shared preset', true);
        expect(fullSnapshot(db, first), fullRenamed);
        await drainNative(
          'undo physical preset rename for existing test',
          () async {
            await runtime.storage!.undoLastCollectionOperation();
          },
        );
        expect(snapshot(db), before);
        expect(fullSnapshot(db, first), fullBefore);
        await native(
          'precommit capture rejects before commit and preserves prior redo',
          () async {
            final owner = runtime.storage!;
            final generation = repository.collectionUndoGeneration;
            final hadUndo = repository.canUndoCollectionOperation;
            final hadRedo = repository.canRedoCollectionOperation;
            expect(hadRedo, isTrue);
            for (final noWrite in [true, false]) {
              var reachedVerifier = false;
              await expectLater(
                owner.runUndoableCollectionOperation(
                  label: 'Fixture rejected capture',
                  advanceCounterOnCommitOnly: true,
                  apply: () async {
                    if (!noWrite) {
                      db.execute('UPDATE deck_config SET name=? WHERE id=?', [
                        'Never commit',
                        presetId.toInt(),
                      ]);
                    }
                  },
                  verifyCapturedChangesetBeforeCommit: (changeset) {
                    reachedVerifier = true;
                    expect(changeset?.isNotEmpty, !noWrite);
                    throw StateError('fixture capture rejection');
                  },
                ),
                throwsStateError,
              );
              expect(reachedVerifier, isTrue);
              expect(fullSnapshot(db, first), fullBefore);
              expect(repository.collectionUndoGeneration, generation);
              expect(repository.canUndoCollectionOperation, hadUndo);
              expect(repository.canRedoCollectionOperation, hadRedo);
            }
            return true;
          },
        );
        expect(tester.widget<TextField>(input).controller!.text, '38');
        await tap('close options', find.text('Close'));
        await until(
          'show discard confirmation',
          () => find.text('Discard').evaluate().length == 1,
        );
        await settle('discard dialog animation');
        // An edited field would require normal discard confirmation. Do not save.
        final discard = find.text('Discard');
        expect(discard, findsOneWidget);
        await tap('confirm discard', discard);
        await settle('discard closes editor');
        expect(find.byType(DeckOptionsEditor), findsNothing);
        expect(snapshot(db), before);
        // Ordinary edited Save still targets the exact original preset, and
        // preserves other note/card data and every deck's preset association.
        await showOptions();
        await tester.ensureVisible(input);
        await tester.enterText(input, '38');
        await requireEnabledSave('ordinary preset edit', '38');
        await tester.ensureVisible(
          find.text('Current preset: Preset "A" special'),
        );
        await tap(
          'expand for rename before ordinary Save',
          find.text('Current preset: Preset "A" special'),
        );
        await settle('expand rename before Save');
        await showRename();
        await tester.enterText(renameField, 'Renamed shared preset');
        await tap('rename before ordinary Save', renameAction('Save'));
        await until(
          'second rename visible',
          () =>
              find
                  .text('Current preset: Renamed shared preset')
                  .evaluate()
                  .length ==
              1,
        );
        await requireEnabledSave('dirty draft after independent rename', '38');
        // A loading FutureBuilder may remove the prior expansion tile during
        // the name refresh. Reopen the actual renamed panel if necessary.
        await settle('renamed association settled before ordinary Save');
        final renamedHeader = find.text(
          'Current preset: Renamed shared preset',
        );
        expect(panel, findsOneWidget);
        expect(renamedHeader, findsOneWidget);
        if (renameTile.evaluate().isEmpty) {
          await tester.ensureVisible(renamedHeader);
          await tap(
            'reopen renamed association before ordinary Save',
            renamedHeader,
          );
          await settle('renamed association expanded before ordinary Save');
        }
        await tester.ensureVisible(renameTile);
        await until(
          'unique enabled renamed action before ordinary Save',
          () =>
              renameTile.hitTestable().evaluate().length == 1 &&
              renameTile.evaluate().length == 1 &&
              tester.widget<ListTile>(renameTile).onTap != null,
        );
        expect(renameTile, findsOneWidget);
        expect(renameTile.hitTestable(), findsOneWidget);
        final staleRename = tester.widget<ListTile>(renameTile).onTap!;
        final flushGate = Completer<void>.sync();
        final flushEntered = Completer<void>.sync();
        holdNextPresetFlush = flushGate;
        enteredPresetFlush = flushEntered;
        try {
          await tap('save ordinary options', save);
          await until(
            'ordinary Save holds driver flush',
            () => flushEntered.isCompleted,
          );
          expect(tester.widget<ListTile>(renameTile).onTap, isNull);
          staleRename();
          await tester.pump();
          expect(renameField, findsNothing);
        } finally {
          if (!flushGate.isCompleted) flushGate.complete();
          holdNextPresetFlush = null;
          enteredPresetFlush = null;
        }
        try {
          await until(
            'ordinary preset save persisted',
            () =>
                runtime.storage!.deckConfigs
                        .getDeckConfig(presetId)!
                        .inner
                        .newPerDay ==
                    38 &&
                tester
                        .widget<FilledButton>(
                          find.widgetWithText(FilledButton, 'Save'),
                        )
                        .onPressed ==
                    null &&
                tester
                        .widget<TextButton>(
                          find.widgetWithText(TextButton, 'Close'),
                        )
                        .onPressed !=
                    null,
          );
        } catch (_) {
          final editor = find.byType(DeckOptionsEditor);
          final close = find.widgetWithText(TextButton, 'Close');
          final errors = tester
              .widgetList<Text>(
                find.descendant(of: editor, matching: find.byType(Text)),
              )
              .where(
                (text) =>
                    text.style?.color ==
                    Theme.of(tester.element(editor)).colorScheme.error,
              );
          debugPrint(
            'Ordinary preset Save did not settle: stored newPerDay='
            '${runtime.storage!.deckConfigs.getDeckConfig(presetId)!.inner.newPerDay}, '
            'Save enabled=${tester.widget<FilledButton>(save).onPressed != null}, '
            'Close enabled=${tester.widget<TextButton>(close).onPressed != null}, '
            'errors=${errors.map((text) => text.data).toList()}',
          );
          rethrow;
        }
        await settle('ordinary save completed');
        expect(find.byType(DeckOptionsEditor), findsOneWidget);
        expect(tester.widget<TextField>(input).controller!.text, '38');
        expect(
          tester
              .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
              .onPressed,
          isNull,
        );
        final storage = runtime.storage!;
        expect(
          storage.deckConfigs.getDeckConfig(presetId)!.inner.newPerDay,
          38,
        );
        expect(
          storage.deckConfigs
              .getDeckConfig(decoyPresetId)!
              .toProto()
              .writeToBuffer(),
          decoyConfigBytes,
        );
        for (final id in [rootId, childId, separateId]) {
          expect(storage.decks.getDeck(id)!.configId, presetId);
        }
        expect(storage.decks.getDeck(decoyId)!.configId, decoyPresetId);
        expect(
          storage.deckConfigs.getDeckConfig(presetId)!.name,
          'Renamed shared preset',
        );
        final saved = snapshot(db);
        final savedFull = fullSnapshot(db, first);
        for (final table in [
          'notes',
          'cards',
          'revlog',
          'graves',
          'notetypes',
          'fields',
          'templates',
        ]) {
          expect(saved[table], before[table], reason: table);
        }
        await tap('close options', find.text('Close'));
        await settle('close saved editor');
        expect(find.byType(DeckOptionsEditor), findsNothing);
        expect(find.text('Discard'), findsNothing);

        // Already-displayed association and dirty Save must become unavailable
        // at the synchronous same-profile lifecycle transition (same storage).
        await showOptions();
        expect(panel, findsOneWidget);
        await tester.ensureVisible(input);
        await tester.enterText(input, '99');
        await requireEnabledSave('same-profile stale edit', '99');
        final staleSave = tester.widget<FilledButton>(save).onPressed!;
        final original = repository.capturePresetAssociation(
          DeckPickerDeck(
            id: rootId.toInt(),
            exactId: rootId,
            name: 'Options root',
          ),
          visibleProfileId: first.value,
        );
        final abaRename = await native(
          'prepare rename before ABA',
          () async => original.prepareRename!(await original.load()),
        );
        await tester.ensureVisible(
          find.text('Current preset: Renamed shared preset'),
        );
        await tap(
          'expand stale rename association',
          find.text('Current preset: Renamed shared preset'),
        );
        await settle('expand same-profile rename');
        await showRename(expectedName: 'Renamed shared preset');
        await tester.enterText(renameField, 'Old dialog must not write');
        final staleRenameButton = tester
            .widget<FilledButton>(
              find.descendant(
                of: renameDialog,
                matching: find.widgetWithText(FilledButton, 'Save'),
              ),
            )
            .onPressed!;
        final popupContext = tester.element(renameField);
        final coveringRoute = DialogRoute<void>(
          context: popupContext,
          builder: (_) =>
              const AlertDialog(title: Text('Unrelated cover route')),
        );
        final coverNavigator = Navigator.of(popupContext, rootNavigator: true);
        final coverReceipt = coverNavigator.push(coveringRoute);
        await settle('cover old preset rename');
        staleRenameButton();
        expect(coveringRoute.isCurrent, isTrue);
        Completer<void>? release;
        Future<void>? switching;
        try {
          await native('admit same-profile transition', () async {
            final entered = Completer<void>.sync();
            final gate = release = Completer<void>.sync();
            switching = runtime.switchProfile(first, () async {
              entered.complete();
              await gate.future;
            });
            await entered.future;
            return true;
          });
          await until(
            'unrelated cover remains',
            () => find.text('Unrelated cover route').evaluate().length == 1,
          );
          await settle('invalidate exact old rename dialog under cover');
          expect(coveringRoute.isCurrent, isTrue);
          staleRenameButton();
          expect(coveringRoute.isCurrent, isTrue);
          coverNavigator.removeRoute(coveringRoute);
          await coverReceipt;
          await until(
            'transition invalidates existing panel',
            () =>
                find.text('Preset association unavailable').evaluate().length ==
                1,
          );
          expect(runtime.storage, same(storage));
          expect(original.isCurrent(), isFalse);
          expect(panel, findsNothing);
          expect(find.text('Preset association unavailable'), findsOneWidget);
          expect(
            find.text('Current preset: Renamed shared preset'),
            findsNothing,
          );
          expect(tester.widget<FilledButton>(save).onPressed, isNull);
          staleSave();
          await settle('try stale Save');
          expect(snapshot(db), saved);
        } finally {
          await native('release and join same-profile transition', () async {
            if (release case final gate? when !gate.isCompleted) {
              gate.complete();
            }
            await switching;
            return true;
          });
        }
        await settle('same-profile transition settled');
        expect(runtime.storage, same(storage));
        expect(original.isCurrent(), isFalse);
        expect(tester.widget<FilledButton>(save).onPressed, isNull);
        await native('reject rename after settled same-profile ABA', () async {
          await expectLater(
            abaRename('Must not rename after ABA', () => true),
            throwsStateError,
          );
          expect(fullSnapshot(db, first), savedFull);
          return true;
        });
        expect(snapshot(db), saved);
        await tap('close options', find.text('Close'));
        await until(
          'show stale discard confirmation',
          () => find.text('Discard').evaluate().length == 1,
        );
        await settle('stale discard dialog animation');
        await tap('discard options changes', find.text('Discard'));
        await settle('discard stale dirty editor');
        expect(find.byType(DeckOptionsEditor), findsNothing);

        // Admit and release the held SQLite lease in real async stages.
        // The panel can open but its membership read queues behind that lease.
        final queuedSource = repository.capturePresetAssociation(
          DeckPickerDeck(
            id: rootId.toInt(),
            exactId: rootId,
            name: 'Options root',
          ),
          visibleProfileId: first.value,
        );
        final queuedRename = await native(
          'prepare rename before held lease',
          () async => queuedSource.prepareRename!(await queuedSource.load()),
        );
        Completer<void>? held;
        Future<void>? blockingReceipt;
        Future<void>? switchedReceipt;
        Future<void>? queuedRenameReceipt;
        var queuedRenameSettled = false;
        Object? queuedRenameError;
        var blockingSettled = false;
        var switchedSettled = false;
        (Object, StackTrace)? blockingError;
        (Object, StackTrace)? switchedError;
        try {
          await native('admit held collection lease', () async {
            final enteredLoad = Completer<void>.sync();
            final gate = held = Completer<void>.sync();
            final blocking = runtime.withCapturedSqliteCollection(
              first,
              storage,
              (_) async {
                enteredLoad.complete();
                await gate.future;
              },
            );
            // Register completion in the real zone before releasing the lease.
            blockingReceipt = blocking.then<void>(
              (_) {
                blockingSettled = true;
              },
              onError: (Object error, StackTrace stack) {
                blockingError = (error, stack);
                blockingSettled = true;
              },
            );
            await enteredLoad.future;
            return true;
          });
          await showOptions(loading: true);
          expect(find.text('Loading preset association'), findsOneWidget);
          await native('start transition with membership queued', () async {
            queuedRenameReceipt =
                queuedRename('Queued stale rename', () => true).then<void>(
                  (_) {
                    queuedRenameSettled = true;
                  },
                  onError: (Object error, StackTrace _) {
                    queuedRenameError = error;
                    queuedRenameSettled = true;
                  },
                );
            final switched = runtime.switchProfile(first, () async {});
            switchedReceipt = switched.then<void>(
              (_) {
                switchedSettled = true;
              },
              onError: (Object error, StackTrace stack) {
                switchedError = (error, stack);
                switchedSettled = true;
              },
            );
            return true;
          });
          await until(
            'queued membership invalidated',
            () =>
                find.text('Preset association unavailable').evaluate().length ==
                1,
          );
          expect(
            find.text('Current preset: Renamed shared preset'),
            findsNothing,
          );
          expect(find.text('Preset association unavailable'), findsOneWidget);
        } finally {
          try {
            // The queued widget association registered its callback in the
            // fake zone. Do not wait for the real transition behind it while
            // runAsync prevents the widget zone from pumping.
            await native('release held collection lease', () async {
              if (held case final gate? when !gate.isCompleted) gate.complete();
              return true;
            });
            await until(
              'held lease and queued transition receipts',
              () =>
                  (blockingReceipt == null || blockingSettled) &&
                  (switchedReceipt == null || switchedSettled) &&
                  (queuedRenameReceipt == null || queuedRenameSettled),
            );
            await native(
              'join settled lease and transition receipts',
              () async {
                await blockingReceipt;
                await switchedReceipt;
                await queuedRenameReceipt;
                if (queuedRenameReceipt != null) {
                  expect(queuedRenameError, isA<StateError>());
                }
                if (blockingError case final failure?) {
                  Error.throwWithStackTrace(failure.$1, failure.$2);
                }
                if (switchedError case final failure?) {
                  Error.throwWithStackTrace(failure.$1, failure.$2);
                }
                return true;
              },
            );
          } catch (_) {
            // A deadline cannot cancel an operation. Do not close/delete if
            // either receipt is still outstanding.
            if ((blockingReceipt != null && !blockingSettled) ||
                (switchedReceipt != null && !switchedSettled) ||
                (queuedRenameReceipt != null && !queuedRenameSettled)) {
              uncertain = true;
            }
            rethrow;
          }
        }
        await settle('queued membership discarded');
        expect(panel, findsNothing);
        expect(find.text('Preset association unavailable'), findsOneWidget);
        expect(snapshot(db), saved);
        await tap('close options', find.text('Close'));
        await settle('close invalidated loading editor');
        // A newly opened normal Options gets the new valid lease and exact
        // same preset; no stale result can repopulate the invalidated dialog.
        await showOptions();
        expect(panel, findsOneWidget);
        expect(
          find.text('Current preset: Renamed shared preset'),
          findsOneWidget,
        );
        expect(find.text('Associated normal decks: 3'), findsOneWidget);
        await tester.ensureVisible(input);
        await tester.enterText(input, '101');
        await requireEnabledSave('cross-profile stale edit', '101');
        final wrongProfileSave = tester.widget<FilledButton>(save).onPressed!;
        final wrongProfileSource = repository.capturePresetAssociation(
          DeckPickerDeck(
            id: rootId.toInt(),
            exactId: rootId,
            name: 'Options root',
          ),
          visibleProfileId: first.value,
        );
        final wrongProfileRename = await native(
          'prepare exact A rename before B',
          () async => wrongProfileSource.prepareRename!(
            await wrongProfileSource.load(),
          ),
        );
        final queuedCrossRename = await native(
          'prepare queued A rename before B',
          () async => wrongProfileSource.prepareRename!(
            await wrongProfileSource.load(),
          ),
        );
        late Map<String, Object> otherBefore;
        late Map<String, Object> otherFullBefore;
        final otherPresetId = Int64.parseInt('9007199254740997');
        // The held lease and transition have both been joined. Open the physical
        // collection in runAsync, then inspect the original still-mounted dialog.
        await native(
          'queue A rename then admit B transition behind held lease',
          () async {
            final gate = Completer<void>.sync();
            final entered = Completer<void>.sync();
            final held = runtime.withCapturedSqliteCollection(first, storage, (
              _,
            ) async {
              entered.complete();
              await gate.future;
            });
            await entered.future;
            try {
              final rejected = expectLater(
                queuedCrossRename(
                  'Queued stale cross-profile rename',
                  () => true,
                ),
                throwsStateError,
              );
              final switching = open(second);
              gate.complete();
              await Future.wait<void>([held, rejected, switching]);
            } finally {
              if (!gate.isCompleted) gate.complete();
            }
            return true;
          },
        );
        await native('seed second collection', () async {
          final otherStorage = runtime.storage!;
          otherStorage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
            models.DeckConfig(
              id: presetId,
              name: 'B same-number control preset',
              inner: models.DeckConfig.defaults().inner..newPerDay = 73,
            ),
          );
          io.File('${mediaDir(second).path}/preset-owner-media.bin')
              .writeAsBytesSync([2, 6, 44, 255]);
          otherStorage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
            models.DeckConfig(
              id: otherPresetId,
              name: 'B private preset',
              inner: models.DeckConfig.defaults().inner..newPerDay = 61,
            ),
          );
          otherStorage.decks.addOrUpdateDeckWithExistingId(
            models.Deck(
              id: rootId,
              name: 'B-only root',
              kind: models.DeckKind.normal(
                deck_proto.Deck_Normal(configId: otherPresetId),
              ),
            ),
          );
          final sibling = await otherStorage.getOrCreateNormalDeck(
            'B-only sibling',
          );
          otherStorage.decks.updateDeck(
            models.Deck(
              id: sibling.id,
              name: sibling.name,
              mtimeSecs: sibling.mtimeSecs,
              usn: sibling.usn,
              common: sibling.common,
              kind: models.DeckKind.normal(
                (sibling.kind as models.NormalDeckKind).value.deepCopy()
                  ..configId = otherPresetId,
              ),
            ),
          );
          await runtime.flushPendingWrites();
          expect(otherStorage.decks.getDeck(rootId)!.configId, otherPresetId);
          expect(otherPresetId, isNot(presetId));
          otherBefore = snapshot(db);
          otherFullBefore = fullSnapshot(db, second);
          expect(cold(first), saved);
          expect(coldFull(first), savedFull);
          return true;
        });
        await until(
          'other owner invalidates route',
          () =>
              find.text('Preset association unavailable').evaluate().length ==
              1,
        );
        expect(panel, findsNothing);
        expect(find.text('Preset association unavailable'), findsOneWidget);
        expect(
          find.text('Current preset: Renamed shared preset'),
          findsNothing,
        );
        expect(tester.widget<FilledButton>(save).onPressed, isNull);
        wrongProfileSave();
        await settle('try wrong-profile Save');
        await native('reject settled A to B exact rename', () async {
          await expectLater(
            wrongProfileRename('Must not rename B', () => true),
            throwsStateError,
          );
          expect(snapshot(db), otherBefore);
          expect(fullSnapshot(db, second), otherFullBefore);
          expect(coldFull(first), savedFull);
          return true;
        });
        expect(snapshot(db), otherBefore);
        await tap('close options', find.text('Close'));
        await until(
          'show wrong-profile discard confirmation',
          () => find.text('Discard').evaluate().length == 1,
        );
        await settle('wrong-profile discard dialog animation');
        await tap('discard options changes', find.text('Discard'));
        await settle('discard wrong-profile editor');

        // B has settled but the same mounted Deck Picker still has A props.
        // The reused exact ID exists in B, so owner identity must be checked
        // from the visible profile before opening an ordinary writable route.
        expect(runtime.openProfileId, second);
        expect(
          tester
              .widget<DeckPickerScreen>(find.byType(DeckPickerScreen))
              .profileId,
          first.value,
        );
        final mountedPicker = tester.state(find.byType(DeckPickerScreen));
        final oldDeck = DeckPickerDeck(
          id: rootId.toInt(),
          exactId: rootId,
          name: 'Options root',
        );
        final wrongOwner = repository.capturePresetAssociation(
          oldDeck,
          visibleProfileId: first.value,
        );
        expect(wrongOwner.isCurrent(), isFalse);
        await native('reject stale owner association', () async {
          await expectLater(wrongOwner.load(), throwsStateError);
          return true;
        });
        final missingOwner = repository.capturePresetAssociation(
          oldDeck,
          visibleProfileId: null,
        );
        expect(missingOwner.isCurrent(), isFalse);
        expect(find.byTooltip('More actions for Options root'), findsOneWidget);
        await showOptions(rejected: true);
        expect(find.byType(DeckOptionsEditor), findsNothing);
        expect(find.text('B private preset'), findsNothing);
        expect(find.text('B-only sibling'), findsNothing);
        expect(snapshot(db), otherBefore);

        // Update the visible profile in-place, rather than replacing the
        // repository; the exact reused deck ID now resolves legitimately.
        await mountPicker(profile: second);
        expect(
          tester.state(find.byType(DeckPickerScreen)),
          same(mountedPicker),
        );
        expect(
          tester
              .widget<DeckPickerScreen>(find.byType(DeckPickerScreen))
              .profileId,
          second.value,
        );
        await showOptions(deckName: 'B-only root');
        expect(find.text('Current preset: B private preset'), findsOneWidget);
        expect(find.text('Associated normal decks: 2'), findsOneWidget);
        expect(find.byKey(ValueKey(otherPresetId)), findsOneWidget);
        await tap(
          'expand second owner association',
          find.text('Current preset: B private preset'),
        );
        await settle('expand second association');
        expect(
          find.byKey(ValueKey('deck-preset-member-$rootId')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: panel, matching: find.text('B-only sibling')),
          findsOneWidget,
        );
        expect(
          find.text('Current preset: Renamed shared preset'),
          findsNothing,
        );
        expect(snapshot(db), otherBefore);
        await tap('close options', find.text('Close'));
        await settle('close second owner editor');
        expect(find.byType(DeckOptionsEditor), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await settle('unmount second owner picker');
        await drainNative(
          'flush second owner before cold reopen',
          runtime.flushPendingWrites,
        );
        await drainNative(
          'close second owner before cold reopen',
          runtime.close,
        );
        await native('cold reopen and final snapshot', () async {
          expect(coldFull(second), otherFullBefore);
          expect(cold(first), saved);
          expect(coldFull(first), savedFull);
          await open(first);
          expect(snapshot(db), saved);
          final again = repository.capturePresetAssociation(
            DeckPickerDeck(
              id: rootId.toInt(),
              exactId: rootId,
              name: 'Options root',
            ),
            visibleProfileId: first.value,
          );
          final reopened = await again.load();
          expect(reopened.presetId, presetId);
          expect(reopened.presetName, 'Renamed shared preset');
          expect(fullSnapshot(db, first), savedFull);

          // The injected driver failure occurs only after the native SQL commit.
          // An uncertain receipt must not be replayed or authorize a fresh
          // prepare from the same owner-bound route.
          final uncertainRename = await again.prepareRename!(reopened);
          final beforeUncertain = repository.collectionUndoGeneration;
          failNextPresetFlush = true;
          final outcome = await uncertainRename(
            'Unconfirmed final name',
            () => true,
          );
          expect(outcome, CurrentPresetRenameOutcome.persistenceUnconfirmed);
          expect(repository.collectionUndoGeneration, beforeUncertain + 1);
          final afterUncertain = fullSnapshot(db, first);
          expect(
            runtime.storage!.deckConfigs.getDeckConfig(presetId)!.name,
            'Unconfirmed final name',
          );
          await expectLater(
            uncertainRename('Replay must fail', () => true),
            throwsStateError,
          );
          await expectLater(
            again.prepareRename!(await again.load()),
            throwsStateError,
          );
          expect(fullSnapshot(db, first), afterUncertain);
          expect(repository.collectionUndoGeneration, beforeUncertain + 1);
          await runtime.close().timeout(const Duration(seconds: 10));
          expect(coldFull(first), afterUncertain);
          await open(first);
          expect(fullSnapshot(db, first), afterUncertain);
          await runtime.close().timeout(const Duration(seconds: 10));
          safelyClosed = true;
          expect(coldFull(first), afterUncertain);
          return true;
        });
      } finally {
        // Never close or delete under a mounted reader, even after assertion
        // failure. If bounded close is unconfirmed, keep the disposable file.
        await tester.pumpWidget(const SizedBox());
        await settle('unmount fixture');
        if (created && !safelyClosed && !uncertain) {
          await drainNative('close fixture after failure', runtime.close);
          safelyClosed = true;
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('actual disposable plain SQLite preset rename switches Browser predicate without changing card ownership', () async {
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final directory = io.Directory.systemTemp.createTempSync(
      'anki-plain-preset-search-',
    );
    final media = io.Directory('${directory.path}/media')..createSync();
    final path = '${directory.path}/collection.anki2';
    const profile = ProfileId('plain-preset-browser');
    late sqlite.Database db;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => path,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (location) => db = sqlite.sqlite3.open(location),
        mediaStorage: DirectoryCollectionMediaStorage(media),
      ),
    );
    final repo = CollectionDeckPickerRepository(runtime);
    final unconfirmed = <Object>{};
    var uncertain = false;
    Future<T> stage<T>(String name, Future<T> Function() work) {
      final token = Object();
      unconfirmed.add(token);
      return Future<T>.sync(work)
          .whenComplete(() => unconfirmed.remove(token))
          .timeout(
            const Duration(seconds: 12),
            onTimeout: () {
              uncertain = true;
              throw TimeoutException('Plain preset fixture: $name');
            },
          );
    }

    Future<void> open() async {
      await runtime.openOrCreate(
        profile,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      expect(runtime.openProfileId, profile);
    }

    Map<String, Object> snapshot(sqlite.Database connection) => {
      for (final table in [
        'notes',
        'cards',
        'revlog',
        'graves',
        'decks',
        'deck_config',
        'config',
        'notetypes',
        'fields',
        'templates',
        'tags',
        'col',
      ])
        table: connection.select('SELECT * FROM $table').map((row) {
          final values = Map<String, Object?>.of(row);
          if (table == 'col') values.remove('mod');
          return jsonEncode(values);
        }).toList()..sort(),
      'media': {
        for (final entry in media.listSync().whereType<io.File>())
          entry.uri.pathSegments.last: entry.readAsBytesSync(),
      },
    };
    Map<String, Object> cold() {
      final connection = sqlite.sqlite3.open(
        path,
        mode: sqlite.OpenMode.readOnly,
      );
      try {
        registerUnicaseCollation(connection);
        return snapshot(connection);
      } finally {
        connection.close();
      }
    }

    try {
      await stage('open disposable owner', open);
      final presetId = Int64.parseInt('9007199254741901');
      final controlPresetId = Int64.parseInt('9007199254741902');
      const oldName = 'Plain old preset';
      const newName = 'Plain renamed preset';
      const controlName = 'Plain control preset';
      late Int64 rootId;
      late Int64 childId;
      late Int64 controlId;
      late Int64 filteredId;
      late Int64 normalCard;
      late Int64 filteredCard;
      late Int64 controlCard;
      await stage(
        'seed independent physical presets and normal/filtered/control cards',
        () async {
          final storage = runtime.storage!;
          for (final (pid, name) in [
            (presetId, oldName),
            (controlPresetId, controlName),
          ]) {
            storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
              models.DeckConfig(
                id: pid,
                name: name,
                inner: models.DeckConfig.defaults().inner..newPerDay = 17,
              ),
            );
          }
          Future<Int64> deck(String name, Int64 pid) async {
            final original = await storage.getOrCreateNormalDeck(name);
            storage.decks.updateDeck(
              models.Deck(
                id: original.id,
                name: original.name,
                mtimeSecs: original.mtimeSecs,
                usn: original.usn,
                common: original.common,
                kind: models.DeckKind.normal(
                  (original.kind as models.NormalDeckKind).value.deepCopy()
                    ..configId = pid,
                ),
              ),
            );
            return original.id;
          }

          rootId = await deck('Plain root', presetId);
          childId = await deck('Plain root::Child', presetId);
          controlId = await deck('Plain control', controlPresetId);
          filteredId = storage.decks
              .addDeck(
                models.Deck(
                  name: 'Plain filtered',
                  kind: models.DeckKind.filtered(deck_proto.Deck_Filtered()),
                ),
              )
              .id;
          final types = await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          );
          final basic = types.firstWhere((type) => type.name == 'Basic');
          Future<Int64> addCard(Int64 did, int marker) async {
            final note =
                models.Note.newNote(basic, randomU64: () => BigInt.from(marker))
                  ..setField(0, 'Plain fixture $marker')
                  ..setField(1, 'Answer')
                  ..prepareForUpdate(basic, normalizeText: false);
            await storage.addNote(note);
            return storage.addCard(
              models.Card.newCard(
                noteId: note.id,
                templateIdx: 0,
                deckId: did,
                due: 0,
              ),
            );
          }

          normalCard = await addCard(rootId, 101);
          filteredCard = await addCard(filteredId, 102);
          controlCard = await addCard(controlId, 103);
          expect({normalCard, filteredCard, controlCard}, hasLength(3));
          db.execute('UPDATE cards SET odid=? WHERE id=?', [
            childId.toInt(),
            filteredCard.toInt(),
          ]);
          io.File('${media.path}/plain-preset-media.bin')
              .writeAsBytesSync([7, 3, 0, 255]);
          await runtime.flushPendingWrites();
        },
      );
      final owner = repo.capturePresetAssociation(
        DeckPickerDeck(id: rootId.toInt(), exactId: rootId, name: 'Plain root'),
        visibleProfileId: profile.value,
      );
      final oldAssociation = await stage(
        'load physical old preset',
        owner.load,
      );
      expect(oldAssociation.presetId, presetId);
      expect(oldAssociation.presetName, oldName);
      expect(oldAssociation.decks.map((deck) => deck.id).toSet(), {
        rootId,
        childId,
      });
      expect(oldAssociation.decks, hasLength(2));
      final expected = {
        BrowserRowId.bigInt(BigInt.parse(normalCard.toString())),
        BrowserRowId.bigInt(BigInt.parse(filteredCard.toString())),
      };
      final control = {
        BrowserRowId.bigInt(BigInt.parse(controlCard.toString())),
      };
      Future<void> browserMatches(String name, Set<BrowserRowId> ids) async {
        await stage('actual Browser predicate $name', () async {
          final browser = CollectionCardBrowserController(runtime);
          await browser.loadSelectedBrowserDeck();
          await browser.selectBrowserDeck(null);
          final result = await browser.search('"preset:$name"');
          expect(result.rows.map((row) => row.id).toSet(), ids);
        });
      }

      await browserMatches(oldName, expected);
      await browserMatches(newName, {});
      await browserMatches(controlName, control);
      final before = snapshot(db);
      final originalRows = db
          .select(
            'SELECT id,name,mtime_secs,usn,hex(config) AS bytes FROM deck_config ORDER BY id',
          )
          .map((row) => row.values.toList())
          .toList();
      // Cold means a physically closed owner, not a second connection
      // competing with the collection's exclusive WAL lock.
      await stage('close old plain fixture before cold read', runtime.close);
      expect(cold(), before);
      expect(owner.isCurrent(), isFalse);
      await stage('cold reopen old plain fixture', open);
      expect(snapshot(db), before);
      final reopenedOwner = repo.capturePresetAssociation(
        DeckPickerDeck(id: rootId.toInt(), exactId: rootId, name: 'Plain root'),
        visibleProfileId: profile.value,
      );
      final reopenedOld = await stage(
        'read reopened old plain preset',
        reopenedOwner.load,
      );
      expect(reopenedOld.presetId, oldAssociation.presetId);
      expect(reopenedOld.presetName, oldAssociation.presetName);
      expect(reopenedOld.decks, oldAssociation.decks);
      await browserMatches(oldName, expected);
      await browserMatches(newName, {});
      await browserMatches(controlName, control);
      expect(snapshot(db), before);
      final rename = await stage(
        'prepare real plain rename',
        () => reopenedOwner.prepareRename!(reopenedOld),
      );
      expect(
        await stage(
          'commit real plain rename',
          () => rename(newName, () => true),
        ),
        CurrentPresetRenameOutcome.committed,
      );
      final current = await stage('read real new preset', reopenedOwner.load);
      expect(current.presetId, presetId);
      expect(current.presetName, newName);
      expect(current.decks, oldAssociation.decks);
      final after = snapshot(db);
      for (final key in before.keys.where((key) => key != 'deck_config')) {
        expect(after[key], before[key], reason: key);
      }
      final finalRows = db
          .select(
            'SELECT id,name,mtime_secs,usn,hex(config) AS bytes FROM deck_config ORDER BY id',
          )
          .map((row) => row.values.toList())
          .toList();
      expect(finalRows.length, originalRows.length);
      for (var i = 0; i < originalRows.length; i++) {
        final old = originalRows[i];
        final updated = finalRows[i];
        if (old.first == presetId.toInt()) {
          expect(updated[0], old[0]);
          expect(updated[1], newName);
          expect(updated[3], -1);
          expect(updated[4], old[4]);
        } else {
          expect(updated, old);
        }
      }
      await browserMatches(oldName, {});
      await browserMatches(newName, expected);
      await browserMatches(controlName, control);
      expect(snapshot(db), after);
      await stage('close renamed plain fixture', runtime.close);
      expect(cold(), after);
      await stage('cold reopen renamed plain fixture', open);
      expect(snapshot(db), after);
      await browserMatches(oldName, {});
      await browserMatches(newName, expected);
      await browserMatches(controlName, control);
      expect(snapshot(db), after);
      await stage('close proved plain fixture', runtime.close);
      expect(cold(), after);

      // A separate name-only quoted→plain cold round-trip retains the
      // original widget fixture's process-local Undo/Redo history. Every
      // physical read below occurs after the actual owner has closed.
      const quotedName = 'Plain "quoted" preset';
      const finalPlainName = 'Plain final preset';
      final expectedMembers = {
        BigInt.parse(rootId.toString()),
        BigInt.parse(childId.toString()),
      };
      DeckPresetAssociationSource captureOwner() =>
          repo.capturePresetAssociation(
            DeckPickerDeck(
              id: rootId.toInt(),
              exactId: rootId,
              name: 'Plain root',
            ),
            visibleProfileId: profile.value,
          );
      void verifyNameOnly(String name, Map<String, Object> baseline) {
        final actual = snapshot(db);
        for (final key in baseline.keys.where((key) => key != 'deck_config')) {
          expect(actual[key], baseline[key], reason: key);
        }
        final rows = db
            .select(
              'SELECT id,name,mtime_secs,usn,hex(config) AS bytes FROM deck_config ORDER BY id',
            )
            .map((row) => row.values.toList())
            .toList();
        expect(rows.length, originalRows.length);
        for (var i = 0; i < originalRows.length; i++) {
          final old = originalRows[i];
          final updated = rows[i];
          if (old.first == presetId.toInt()) {
            expect(updated[0], old[0]);
            expect(updated[1], name);
            expect(updated[3], -1);
            expect(updated[4], old[4]);
          } else {
            expect(updated, old);
          }
        }
        final rawName = db.select(
          'SELECT hex(CAST(name AS BLOB)) AS raw FROM deck_config WHERE id=?',
          [presetId.toInt()],
        ).single['raw'];
        final expectedHex = utf8
            .encode(name)
            .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
            .join()
            .toUpperCase();
        expect(rawName, expectedHex);
        expect(
          runtime.storage!.resolveDeckPresetSearchIds([name])[name]!.toSet(),
          expectedMembers,
        );
        for (final (cid, did, odid) in [
          (normalCard, rootId, Int64.ZERO),
          (filteredCard, filteredId, childId),
          (controlCard, controlId, Int64.ZERO),
        ]) {
          final row = db.select('SELECT did,odid FROM cards WHERE id=?', [
            cid.toInt(),
          ]).single;
          expect(row['did'], did.toInt());
          expect(row['odid'], odid.toInt());
        }
      }

      await stage('reopen for real quoted physical name', open);
      expect(snapshot(db), after);
      final quotedOwner = captureOwner();
      final beforeQuoted = await stage(
        'load before quoted physical name',
        quotedOwner.load,
      );
      expect(beforeQuoted.presetId, presetId);
      expect(beforeQuoted.presetName, newName);
      expect(beforeQuoted.decks, oldAssociation.decks);
      final quoteRename = await stage(
        'prepare quoted physical rename',
        () => quotedOwner.prepareRename!(beforeQuoted),
      );
      expect(
        await stage(
          'commit quoted physical rename',
          () => quoteRename(quotedName, () => true),
        ),
        CurrentPresetRenameOutcome.committed,
      );
      verifyNameOnly(quotedName, after);
      expect(runtime.storage!.resolveDeckPresetSearchIds([newName]), isEmpty);
      final quotedSnapshot = snapshot(db);
      await browserMatches(newName, {});
      await browserMatches(controlName, control);
      expect(snapshot(db), quotedSnapshot);
      await stage('close quoted physical fixture', runtime.close);
      expect(cold(), quotedSnapshot);

      await stage('cold reopen quoted physical fixture', open);
      expect(snapshot(db), quotedSnapshot);
      verifyNameOnly(quotedName, after);
      final finalOwner = captureOwner();
      final quotedAssociation = await stage(
        'load exact cold quoted name',
        finalOwner.load,
      );
      expect(quotedAssociation.presetId, presetId);
      expect(quotedAssociation.presetName, quotedName);
      expect(quotedAssociation.decks, oldAssociation.decks);
      final plainRename = await stage(
        'prepare quoted to plain rename',
        () => finalOwner.prepareRename!(quotedAssociation),
      );
      expect(
        await stage(
          'commit quoted to plain rename',
          () => plainRename(finalPlainName, () => true),
        ),
        CurrentPresetRenameOutcome.committed,
      );
      verifyNameOnly(finalPlainName, quotedSnapshot);
      expect(
        runtime.storage!.resolveDeckPresetSearchIds([quotedName]),
        isEmpty,
      );
      final finalPlainSnapshot = snapshot(db);
      await browserMatches(finalPlainName, expected);
      await browserMatches(newName, {});
      await browserMatches(controlName, control);
      expect(snapshot(db), finalPlainSnapshot);
      await stage('close final name-only plain fixture', runtime.close);
      expect(cold(), finalPlainSnapshot);
      await stage('cold reopen final name-only plain fixture', open);
      expect(snapshot(db), finalPlainSnapshot);
      verifyNameOnly(finalPlainName, quotedSnapshot);
      await browserMatches(finalPlainName, expected);
      await browserMatches(controlName, control);
      expect(snapshot(db), finalPlainSnapshot);
      await stage('final close plain fixture', runtime.close);
      expect(cold(), finalPlainSnapshot);
    } finally {
      try {
        if (!uncertain && unconfirmed.isEmpty) {
          await stage('cleanup close plain fixture', runtime.close);
          directory.deleteSync(recursive: true);
        }
      } finally {
        SharedPreferencesAsyncPlatform.instance = previousPreferences;
      }
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  testWidgets(
    'preset association error retries, mismatched empty result and unavailable stay distinct',
    (tester) async {
      final repo = _PresetAssociationTestRepository();
      await tester.pumpWidget(_app(repo));
      await tester.pumpAndSettle();
      Future<void> open() async {
        await tester.tap(find.byTooltip('More actions for Preset test'));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).last, const Offset(0, -500));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Deck options'));
        await tester.pumpAndSettle();
      }

      repo.current = false;
      await open();
      expect(find.byType(DeckOptionsEditor), findsNothing);
      expect(repo.dailyLimitLoads, isEmpty);
      expect(repo.associationLoads, 0);
      repo.current = true;
      await open();
      final error = find.text('Preset association could not be loaded');
      final retry = find.text('Try again');
      expect(error, findsOneWidget);
      expect(repo.associationLoads, 1);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(error, findsOneWidget);
      expect(find.text('Associated normal decks: 0'), findsNothing);
      expect(repo.associationLoads, 2);
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.text('Associated normal decks: 1'), findsOneWidget);
      expect(repo.associationLoads, 3);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      repo.available = false;
      await open();
      expect(find.byType(DeckOptionsEditor), findsOneWidget);
      expect(find.text('Preset association unavailable'), findsOneWidget);
      expect(retry, findsNothing);
      expect(repo.associationLoads, 3);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    },
  );

  for (final width in [350.0, 980.0]) {
    testWidgets('scheduled APKG needs explicit consent at width $width', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      bool? approved;
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async {
              approved = await showDialog<bool>(
                context: context,
                builder: (_) => const ApkgScheduleDialog(
                  cards: 10, reviews: 30, duplicates: 4,
                ),
              );
            },
            child: const Text('Open package'),
          ),
        )),
      ));
      for (final accept in [false, true]) {
        await tester.tap(find.text('Open package'));
        await tester.pumpAndSettle();
        expect(find.textContaining('26 new reviews'), findsOneWidget);
        expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
        if (accept) {
          await tester.ensureVisible(find.byType(Checkbox));
          await tester.tap(find.byType(Checkbox));
          await tester.pumpAndSettle();
          final submit = tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!;
          submit();
          submit();
        } else {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        }
        await tester.pumpAndSettle();
        expect(approved, accept ? isTrue : isNull);
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('unresolved portal keys are never offered as table text', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..canImportFiles = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    tester.widget<DropTarget>(find.byType(DropTarget)).onDragDone!(
      const DropDoneDetails(
        files: [],
        rawText: 'transfer-key',
        localPosition: Offset.zero,
        globalPosition: Offset.zero,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Open shared content?'), findsNothing);
    expect(find.textContaining('Use one APKG'), findsOneWidget);
    expect(repository.importedFiles, isEmpty);
  });

  testWidgets(
    'shared file needs confirmation and repeated drops open one import',
    (tester) async {
      final repository =
          _DeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
            ..canImportFiles = true
            ..canImportPackages = true;
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();
      void drop() {
        tester.widget<DropTarget>(find.byType(DropTarget)).onDragDone!(
          DropDoneDetails(
            files: [
              DropItemFile.fromData(
                Uint8List.fromList([1, 2, 3]),
                name: 'shared.apkg',
                path: 'shared.apkg',
              ),
            ],
            localPosition: Offset.zero,
            globalPosition: Offset.zero,
          ),
        );
      }

      drop();
      drop();
      await tester.pumpAndSettle();
      expect(find.text('Open shared content?'), findsOneWidget);
      expect(repository.importedFiles, isEmpty);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.importedFiles, isEmpty);
      drop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();
      expect(repository.importedFiles, ['shared.apkg']);
    },
  );
  testWidgets('paste table uses the CSV preview before committing', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..canImportFiles = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Paste table'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'front\tback');
    await tester.tap(find.text('Import'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('Import CSV'), findsOneWidget);
    expect(repository.importedFiles, isEmpty);
  });
  testWidgets('paste table confirmation fits a narrow Arabic display', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(640, 1136);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..canImportFiles = true;
    await tester.pumpWidget(
      _app(repository, locale: const Locale('ar'), largeText: true),
    );
    await tester.pumpAndSettle();
    final screenContext = tester.element(find.byType(DeckPickerScreen));
    expect(MediaQuery.sizeOf(screenContext).width, 320);
    expect(MediaQuery.textScalerOf(screenContext).scale(10), 20);
    expect(Directionality.of(screenContext), TextDirection.rtl);
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byTooltip(
        AppLocalizations.of(tester.element(find.byType(DeckPickerScreen)))!
            .incomingPaste,
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(TextFormField), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'front\tback');
    final import = find.text(
      AppLocalizations.of(tester.element(find.byType(DeckPickerScreen)))!
          .importDeck,
    );
    expect(import.hitTestable(), findsOneWidget);
    await tester.tap(import);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(
      find.text(
        AppLocalizations.of(tester.element(find.byType(DeckPickerScreen)))!
            .csvPreviewTitle,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final factory = newDatabaseFactoryMemory();
    PendingTextExportStore.instance = PendingTextExportStore(
      openDatabase: () => factory.openDatabase('pending'),
    );
  });

  testWidgets('database check does not expose exception details', (
    tester,
  ) async {
    final repository = _DatabaseCheckDeckRepository([
      DeckPickerDeck(id: 1, name: 'Default'),
    ])..databaseCheckCompleter = Completer<DatabaseCheckResult>();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Check Database').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check Database').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Continue anyway'), findsOneWidget);
    await tester.tap(find.text('Continue anyway'));
    await tester.pump();

    expect(repository.databaseCheckCalls, 1);
    repository.databaseCheckCompleter!.completeError(StateError('/private/secret-note?token=credential'));
    await tester.pumpAndSettle();
    expect(find.text('Database check failed: Try again'), findsOneWidget);
    expect(find.textContaining('secret-note'), findsNothing);
    expect(find.textContaining('credential'), findsNothing);
  });

  testWidgets('database check confirmation can be cancelled or dismissed', (
    tester,
  ) async {
    final repository = _DatabaseCheckDeckRepository([
      DeckPickerDeck(id: 1, name: 'Default'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Check Database').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check Database').last);
    await tester.pumpAndSettle();
    expect(find.text('Check Database'), findsOneWidget);
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    expect(find.text(strings.databaseCheckConfirmation), findsOneWidget);
    expect(repository.databaseCheckCalls, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.databaseCheckCalls, 0);

    await tester.tap(find.byTooltip('Check Database').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check Database').last);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(repository.databaseCheckCalls, 0);

    await tester.tap(find.byTooltip('Check Database').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check Database').last);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(repository.databaseCheckCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('database confirmation is bound to the selected collection', (
    tester,
  ) async {
    final firstRepository = _DatabaseCheckDeckRepository([
      DeckPickerDeck(id: 1, name: 'First'),
    ]);
    final secondRepository = _DatabaseCheckDeckRepository([
      DeckPickerDeck(id: 2, name: 'Second'),
    ]);
    var selectedRepository = firstRepository;
    late StateSetter updateRepository;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (context, setState) {
            updateRepository = setState;
            return DeckPickerScreen(repository: selectedRepository);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Check Database').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check Database').last);
    await tester.pumpAndSettle();

    updateRepository(() => selectedRepository = secondRepository);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(firstRepository.databaseCheckCalls, 0);
    expect(secondRepository.databaseCheckCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('database confirmation rejects a profile change on the same repository', (
    tester,
  ) async {
    final firstRepository = _DatabaseCheckDeckRepository([
      DeckPickerDeck(id: 1, name: 'First'),
    ]);
    var profileId = 'first';
    late StateSetter updateRepository;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (context, setState) {
            updateRepository = setState;
            return DeckPickerScreen(
              repository: firstRepository,
              profileId: profileId,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Check Database').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check Database').last);
    await tester.pumpAndSettle();

    updateRepository(() => profileId = 'second');
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(firstRepository.databaseCheckCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('database check shows progress and a repair summary', (
    tester,
  ) async {
    final repository = _DatabaseCheckDeckRepository([
      DeckPickerDeck(id: 1, name: 'Default'),
    ])..databaseCheckCompleter = Completer<DatabaseCheckResult>();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Check Database').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check Database').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(repository.databaseCheckCalls, 0);
    expect(find.text('Continue anyway'), findsOneWidget);
    await tester.tap(find.text('Continue anyway'));
    await tester.pump();

    expect(repository.databaseCheckCalls, 1);
    expect(find.text('Checking cards'), findsOneWidget);
    repository.progressListener!(
      const DatabaseCheckProgress(DatabaseCheckStage.history),
    );
    await tester.pump();
    expect(find.text('Checking review history'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Checking review history'), findsOneWidget);
    repository.databaseCheckCompleter!.complete(_databaseCheckResult());
    await tester.pumpAndSettle();
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    expect(
      find.textContaining(strings.databaseCheckNotetypesRecovered(1)),
      findsOneWidget,
    );
    expect(
      find.textContaining(strings.databaseCheckOrphanCardsRemoved(2)),
      findsOneWidget,
    );
    expect(
      find.textContaining(strings.databaseCheckMissingCardsRegenerated(3)),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(repository.loadCalls, 2);
  });

  testWidgets(
    'Deck Picker opens Media Check from the active collection provider',
    (tester) async {
      final repository = _BasicDeckRepository(
        const DeckPickerDeck(id: 1, name: 'Default'),
      );
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('deck-picker-media-check')));
      await tester.pumpAndSettle();

      expect(find.byType(MediaCheckScreen), findsOneWidget);
      expect(find.text('No missing media files.'), findsOneWidget);
    },
  );

  testWidgets('Deck Picker opens collection statistics', (tester) async {
    final repository = _BasicDeckRepository(
      const DeckPickerDeck(
        id: 1,
        name: 'Default',
        newCount: 2,
        learningCount: 1,
        reviewCount: 3,
      ),
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-statistics')));
    await tester.pumpAndSettle();

    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text('Review report'), findsOneWidget);
    expect(find.text('All decks'), findsOneWidget);
  });

  testWidgets('SQLite Statistics does not expose Core-only PDF export', (
    tester,
  ) async {
    final repository = _BasicDeckRepository(
      const DeckPickerDeck(id: 1, name: 'Default'),
      isCoreStatisticsAvailable: false,
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-statistics')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
  });

  testWidgets(
    'Core-only Media Check explains its requirement in English and Chinese',
    (tester) async {
      final repository = _BasicDeckRepository(
        const DeckPickerDeck(id: 1, name: 'Default'),
        isCoreStatisticsAvailable: false,
      );
      for (final locale in [const Locale('en'), const Locale('zh', 'CN')]) {
        await tester.pumpWidget(_app(repository, locale: locale));
        await tester.pumpAndSettle();
        final strings = await AppLocalizations.delegate.load(locale);
        expect(
          strings.mediaCheckUnavailable,
          locale.languageCode == 'zh'
              ? '当前版本无法检查媒体文件。请使用 Anki 桌面版或移动版检查缺失或未使用的文件。'
              : 'Media checks are not available in this version. Use Anki on desktop or mobile to check for missing or unused files.',
        );
        expect(
          strings.statisticsReportUnavailable,
          locale.languageCode == 'zh' ? '当前版本无法查看详细统计报告。请使用 Anki 桌面版或移动版查看。' : 'Detailed statistics reports are not available in this version. Use Anki on desktop or mobile to view them.',
        );
        expect(
          find.byKey(const ValueKey('deck-picker-media-check')),
          findsNothing,
        );
        await tester.tap(
          find.byKey(const ValueKey('deck-picker-unavailable-actions')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.statisticsReportUnavailable));
        await tester.pumpAndSettle();
        expect(find.text(strings.statisticsReportUnavailable), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('deck-picker-unavailable-actions')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.mediaCheckUnavailable));
        await tester.pumpAndSettle();
        expect(find.text(strings.mediaCheckUnavailable), findsOneWidget);
        expect(find.byType(MediaCheckScreen), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('Preferences is reachable from the Deck Picker toolbar', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      _app(
        _BasicDeckRepository(const DeckPickerDeck(id: 1, name: 'Default')),
        onOpenPreferences: () => opened++,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-preferences')));
    expect(opened, 1);
  });

  testWidgets('Create shortcut is offered only for supported normal decks', (
    tester,
  ) async {
    final host = _FakeDeckShortcutHost(isSupported: true);
    await tester.pumpWidget(
      _app(
        _DeckRepository([
          DeckPickerDeck(id: 7, name: 'Languages::Spanish'),
          DeckPickerDeck(id: 8, name: 'Filtered', filtered: true),
        ]),
        shortcutHost: host,
      ),
    );
    await tester.pumpAndSettle();

    await _openDeckActions(tester, 'Languages::Spanish');
    expect(find.text('Create shortcut'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await _openDeckActions(tester, 'Filtered');
    expect(find.text('Create shortcut'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    host._supports = false;
    await _openDeckActions(tester, 'Languages::Spanish');
    expect(find.text('Create shortcut'), findsNothing);
  });

  testWidgets(
    'shortcut request sends exact deck payload and is not called pinned',
    (tester) async {
      final host = _FakeDeckShortcutHost(
        isSupported: true,
        result: const DeckShortcutPinResult(DeckShortcutPinStatus.requested),
      );
      await tester.pumpWidget(
        _app(
          _DeckRepository([
            DeckPickerDeck(
              id: 42,
              exactId: Int64(42),
              name: 'Languages::English::Verbs',
            ),
          ]),
          shortcutHost: host,
        ),
      );
      await tester.pumpAndSettle();

      await _openDeckActions(tester, 'Languages::English::Verbs');
      await tester.tap(find.text('Create shortcut'));
      await tester.pumpAndSettle();

      expect(host.requests, hasLength(1));
      expect(host.requests.single.$1.deckId, 42);
      expect(host.requests.single.$1.shortLabel, 'Verbs');
      expect(host.requests.single.$1.longLabel, 'Languages::English::Verbs');
      expect(host.requests.single.$2, isTrue);
      expect(
        find.text(
          'Shortcut request sent. Complete the confirmation on your launcher to add it.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('shortcut unsupported and failed results are reported', (
    tester,
  ) async {
    final host = _FakeDeckShortcutHost(
      isSupported: true,
      result: const DeckShortcutPinResult(DeckShortcutPinStatus.unsupported),
    );
    await tester.pumpWidget(
      _app(
        _DeckRepository(const [DeckPickerDeck(id: 1, name: 'Default')]),
        shortcutHost: host,
      ),
    );
    await tester.pumpAndSettle();

    await _openDeckActions(tester, 'Default');
    await tester.tap(find.text('Create shortcut'));
    await tester.pumpAndSettle();
    expect(
      find.text('Your home screen does not allow AnkiDroid to add shortcuts'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    host.result = const DeckShortcutPinResult(
      DeckShortcutPinStatus.failed,
      error: 'permission denied',
    );
    await _openDeckActions(tester, 'Default');
    await tester.tap(find.text('Create shortcut'));
    await tester.pumpAndSettle();
    expect(
      find.text('Error adding shortcut: permission denied'),
      findsOneWidget,
    );
  });

  testWidgets('shortcut support probe errors are visible and hide the action', (
    tester,
  ) async {
    final host = _FakeDeckShortcutHost(
      supportError: StateError('host unavailable'),
    );
    await tester.pumpWidget(
      _app(
        _DeckRepository(const [DeckPickerDeck(id: 1, name: 'Default')]),
        shortcutHost: host,
      ),
    );
    await tester.pumpAndSettle();

    await _openDeckActions(tester, 'Default');
    expect(find.text('Create shortcut'), findsNothing);
    expect(
      find.text(
        'Shortcut support could not be checked: Bad state: host unavailable',
      ),
      findsOneWidget,
    );
  });

  testWidgets('obsolete shortcut support probe errors are discarded', (
    tester,
  ) async {
    final firstProbe = Completer<bool>();
    final secondProbe = Completer<bool>();
    final host = _FakeDeckShortcutHost(
      supportProbeResults: [firstProbe, secondProbe],
    );
    await tester.pumpWidget(
      _app(
        _DeckRepository([
          DeckPickerDeck(id: 1, name: 'First'),
          DeckPickerDeck(id: 2, name: 'Second'),
        ]),
        shortcutHost: host,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for First'));
    await tester.pump();
    await tester.tap(find.byTooltip('More actions for Second'));
    await tester.pump();

    secondProbe.complete(true);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Create shortcut'), findsOneWidget);

    firstProbe.completeError(StateError('stale host failure'));
    await tester.pump();
    expect(find.textContaining('stale host failure'), findsNothing);
  });

  testWidgets('shortcut probe is invalidated when the repository changes', (
    tester,
  ) async {
    final supportProbe = Completer<bool>();
    final oldHost = _FakeDeckShortcutHost(supportProbeResults: [supportProbe]);
    final newHost = _FakeDeckShortcutHost(isSupported: true);
    await tester.pumpWidget(
      _app(
        _DeckRepository([DeckPickerDeck(id: 1, name: 'Old deck')]),
        shortcutHost: oldHost,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Old deck'));
    await tester.pump();
    await tester.pumpWidget(
      _app(
        _DeckRepository([DeckPickerDeck(id: 1, name: 'New deck')])
          ..pendingLoad = true,
        shortcutHost: newHost,
      ),
    );
    await tester.pump();

    supportProbe.complete(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Old deck'), findsNothing);
    expect(find.text('Create shortcut'), findsNothing);
    expect(newHost.requests, isEmpty);
  });

  testWidgets('shortcut probe is invalidated when decks are refreshed', (
    tester,
  ) async {
    final supportProbe = Completer<bool>();
    final host = _FakeDeckShortcutHost(supportProbeResults: [supportProbe]);
    final repository = _DeckRepository([
      DeckPickerDeck(id: 1, name: 'Temporary'),
    ]);
    await tester.pumpWidget(_app(repository, shortcutHost: host));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Temporary'));
    await tester.pump();
    repository.decks.clear();
    repository.pendingLoad = true;
    await tester.tap(find.byTooltip('Refresh decks'));
    await tester.pump();

    supportProbe.complete(true);
    await tester.pump();
    expect(find.text('Create shortcut'), findsNothing);

    repository.completeLoad(const []);
    await tester.pumpAndSettle();
    expect(host.requests, isEmpty);
  });

  testWidgets('Deck Picker uses source locale copy and English fallback', (
    tester,
  ) async {
    final repository = _DeckRepository([
      for (var id = 1; id <= 10; id++) DeckPickerDeck(id: id, name: 'Deck $id'),
    ]);
    await tester.pumpWidget(_app(repository, locale: const Locale('es', 'ES')));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Buscar mazos'), findsOneWidget);
    expect(find.byTooltip('Añadir'), findsOneWidget);
    final strings = await AppLocalizations.delegate.load(
      const Locale('es', 'ES'),
    );
    expect(find.text(strings.deckPickerTitle), findsOneWidget);
  });

  testWidgets('Deck Picker uses Portuguese copy for the generic locale', (
    tester,
  ) async {
    final repository = _DeckRepository([
      for (var id = 1; id <= 10; id++) DeckPickerDeck(id: id, name: 'Deck $id'),
    ]);
    await tester.pumpWidget(_app(repository, locale: const Locale('pt')));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Adicionar'), findsOneWidget);
    await tester.tap(find.byTooltip('More actions for Deck 1'));
    await tester.pumpAndSettle();

    expect(find.text('Criar sub-baralho'), findsOneWidget);
  });

  testWidgets('Deck Picker works when source locale has no Material strings', (
    tester,
  ) async {
    final repository = _DeckRepository([
      for (var id = 1; id <= 10; id++) DeckPickerDeck(id: id, name: 'Deck $id'),
    ]);
    await tester.pumpWidget(_app(repository, locale: const Locale('ckb')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-search')));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Deck Picker icon actions expose explicit semantic labels', (
    tester,
  ) async {
    final repository = _BasicDeckRepository(
      const DeckPickerDeck(id: 1, name: 'Grammar'),
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.byTooltip('Refresh decks')).label,
      'Refresh decks',
    );
    expect(
      tester.getSemantics(find.byTooltip('Study Grammar')).label,
      'Study Grammar',
    );
    expect(
      tester.getSemantics(find.byTooltip('More actions for Grammar')).label,
      'More actions for Grammar',
    );
  });

  testWidgets('unavailable collection actions explain the missing importer', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Default'));
    await tester.pumpAndSettle();
    expect(find.text('Create shortcut'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    expect(find.text('Import'), findsOneWidget);
    expect(repository.actions, isEmpty);
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'import dependency explanation is localized in English and Chinese',
    (tester) async {
      final repository = _DeckRepository([
        const DeckPickerDeck(id: 1, name: 'Default'),
      ]);
      for (final locale in [const Locale('en'), const Locale('zh', 'CN')]) {
        await tester.pumpWidget(_app(repository, locale: locale));
        await tester.pumpAndSettle();
        final strings = await AppLocalizations.delegate.load(locale);
        expect(
          strings.importUnavailable,
          locale.languageCode == 'zh'
              ? '当前版本暂不支持导入牌组文件。请使用 Anki 桌面版或移动版导入此文件。'
              : 'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.',
        );
        await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.importDeck));
        await tester.pumpAndSettle();
        expect(find.text(strings.importUnavailable), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('Import explains missing service and Shared Decks stays hidden', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(_BasicDeckRepository(const DeckPickerDeck(id: 1, name: 'Default'))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();

    expect(find.text('Import'), findsOneWidget);
    expect(find.text('Add shared deck'), findsNothing);
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'This version cannot import collection files yet. Use Anki on desktop or mobile to import this file.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('CSV import stays available without shared package support', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..canImportFiles = true;
    final picker = _FakeImportFilePicker([
      ImportFile.fromBytes(name: 'notes.csv', bytes: [65, 44, 66]),
    ]);
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    expect(find.text('Import'), findsOneWidget);
    expect(find.text('Add shared deck'), findsNothing);

    await tester.tap(find.text('Import'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('Import CSV'), findsOneWidget);
  });

  for (final selection in <bool?>[null, false, true]) {
    testWidgets('Core APKG progress choice is explicit: $selection', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository =
          _DeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
            ..canImportFiles = true
            ..canImportPackages = true
            ..canImportCollectionPackages = true;
      await tester.pumpWidget(
        _app(
          repository,
          importFilePicker: _FakeImportFilePicker([
            ImportFile.fromBytes(name: 'reviewed.apkg', bytes: [1]),
          ]),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import'));
      await tester.pumpAndSettle();

      final checkbox = find.byType(CheckboxListTile);
      expect(tester.widget<CheckboxListTile>(checkbox).value, isFalse);
      expect(repository.importedFiles, isEmpty);
      if (selection == null) {
        await tester.tap(
          find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextButton)),
        );
      } else {
        if (selection) await tester.tap(checkbox);
        await tester.pump();
        await tester.tap(
          find.descendant(of: find.byType(AlertDialog), matching: find.byType(FilledButton)),
        );
      }
      await tester.pumpAndSettle();
      expect(
        repository.importedApkgScheduling,
        selection == null ? isEmpty : orderedEquals([selection]),
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final chinese in [false, true]) {
    testWidgets(
      'Core replacement can be cancelled at large text, Chinese=$chinese',
      (tester) async {
        tester.view.physicalSize = const Size(360, 700);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final repository =
            _DeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
              ..canImportFiles = true
              ..canImportPackages = true
              ..canImportCollectionPackages = true;
        await tester.pumpWidget(
          _app(
            repository,
            locale: Locale(chinese ? 'zh' : 'en'),
            importFilePicker: _FakeImportFilePicker([
              ImportFile.fromBytes(name: 'backup.colpkg', bytes: [1]),
            ]),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
        await tester.pumpAndSettle();
        await tester.tap(find.text(chinese ? '导入' : 'Import'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining(chinese ? '部分媒体文件' : 'some media files'),
          findsOneWidget,
        );
        expect(find.text(chinese ? '替换' : 'Replace'), findsOneWidget);
        if (chinese) {
          await tester.tap(find.text('取消'));
        } else {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        }
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        expect(repository.importedFiles, isEmpty);
      },
    );
  }
  for (final (extension, button, runtimeOnly) in [
    ('apkg', 'Import', false),
    ('colpkg', 'Replace', false),
    ('apkg', 'Import', true),
    ('colpkg', 'Replace', true),
  ]) {
    testWidgets('$extension rejects a switched profile (runtime only: $runtimeOnly)', (
      tester,
    ) async {
      final repository =
          _DeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
            ..canImportFiles = true
            ..canImportPackages = true
            ..canImportCollectionPackages = true;
      var fileWasRead = false;
      final picker = _FakeImportFilePicker([
        ImportFile.fromByteStream(
          name: 'collection.$extension',
          size: 1,
          byteStream: (() async* {
            fileWasRead = true;
            yield Uint8List.fromList([1]);
          })(),
        ),
      ]);
      late StateSetter setProfile;
      var profileId = 'original';
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (context, setState) {
            setProfile = setState;
            return DeckPickerScreen(
              repository: repository,
              profileId: profileId,
              importFilePicker: picker,
            );
          },
        ),
      ));
      await tester.pumpAndSettle();
      await _openImportAction(tester);
      final confirm = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, button),
      );
      expect(confirm, findsOneWidget);
      if (runtimeOnly) {
        repository.importRuntimeTarget = Object();
      } else {
        setProfile(() => profileId = 'next');
        await tester.pumpAndSettle();
      }
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(repository.importedFiles, isEmpty);
      expect(fileWasRead, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('SQLite-only host rejects collection packages before confirm', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..canImportFiles = true;
    final picker = _FakeImportFilePicker([
      ImportFile.fromBytes(name: 'collection.colpkg', bytes: [1, 2, 3]),
    ]);
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();

    await _openImportAction(tester);
    await tester.pumpAndSettle();
    expect(find.text('Replace collection?'), findsNothing);
    expect(
      find.text(
        'To replace the collection, open Backup history and choose Restore from file.',
      ),
      findsOneWidget,
    );
    expect(repository.importedFiles, isEmpty);
  });

  testWidgets('APKG size rejection is shown without offering retry', (
    tester,
  ) async {
    final repository =
        _DeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..canImportFiles = true
          ..canImportPackages = true
          ..importError = const CollectionApkgImportRejectedException(
            'APKG files are limited to 64 MiB.',
          );
    final picker = _FakeImportFilePicker([
      ImportFile.fromBytes(name: 'large.apkg', bytes: [1]),
    ]);
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();

    await _openImportAction(tester);
    await tester.pumpAndSettle();

    expect(find.text('APKG files are limited to 64 MiB.'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    expect(repository.importedFiles, ['large.apkg']);
  });

  testWidgets('SQLite-only host rejects APKG before import dispatch', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..canImportFiles = true;
    final picker = _FakeImportFilePicker([
      ImportFile.fromBytes(name: 'deck.apkg', bytes: [1, 2, 3]),
    ]);
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();

    await _openImportAction(tester);
    await tester.pumpAndSettle();

    expect(repository.importedFiles, isEmpty);
    expect(
      find.text('This device cannot import Anki packages.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Core sync account actions route login and sync from Deck Picker',
    (tester) async {
      final repository = _SyncDeckRepository([
        const DeckPickerDeck(id: 1, name: 'Default'),
      ]);
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'user@example.com');
      await tester.enterText(find.byType(TextField).at(1), 'password');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();

      expect(repository.loginCalls, 1);
      expect(repository.lastUsername, 'user@example.com');
      expect(repository.lastPassword, 'password');
      expect(find.text('Sync collection'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(
              find.ancestor(
                of: find.text('Full download'),
                matching: find.byType(TextButton),
              ),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: find.text('Full upload'),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('Sync collection'));
      await tester.pumpAndSettle();
      expect(repository.syncCalls, 1);
      expect(
        find.textContaining('backend did not specify a safe direction'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<TextButton>(
              find.ancestor(
                of: find.text('Full download'),
                matching: find.byType(TextButton),
              ),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.ancestor(
                of: find.text('Full upload'),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      expect(repository.loadCalls, 1);
    },
  );

  testWidgets(
    'unavailable server sync explains its requirement in English and Chinese',
    (tester) async {
      final repository = _SyncDeckRepository([
        const DeckPickerDeck(id: 1, name: 'Default'),
      ])..syncAvailable = false;
      for (final locale in [const Locale('en'), const Locale('zh', 'CN')]) {
        await tester.pumpWidget(_app(repository, locale: locale));
        await tester.pumpAndSettle();
        final strings = await AppLocalizations.delegate.load(locale);
        expect(
          strings.syncUnavailable,
          locale.languageCode == 'zh' ? '默认离线。同步需要自托管服务器，不支持 AnkiWeb 账号。' : 'Offline by default. Sync requires a self-hosted server. AnkiWeb accounts are unsupported.',
        );
        await tester.tap(
          find.byKey(const ValueKey('deck-picker-unavailable-actions')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.syncUnavailable));
        await tester.pumpAndSettle();
        expect(find.text(strings.syncUnavailable), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'narrow Deck Picker keeps search reachable with unavailable actions',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      final repository = _SyncDatabaseCheckDeckRepository([
        for (var id = 0; id < 10; id++)
          DeckPickerDeck(id: id, name: 'Deck $id'),
      ])..syncAvailable = false;
      try {
        await tester.pumpWidget(
          _app(repository, onOpenPreferences: () {}, onClose: () {}),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('deck-picker-unavailable-actions')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('deck-picker-maintenance-menu')),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const ValueKey('deck-picker-search')));
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsOneWidget);
        expect(tester.getSize(find.byType(TextField)).width, greaterThan(100));
        expect(tester.takeException(), isNull);
      } finally {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }
    },
  );

  testWidgets('retry media status without resubmitting collection sync', (
    tester,
  ) async {
    final repository =
        _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..failMediaRead = true
          ..changesRequired =
              sync_proto.SyncCollectionResponse_ChangesRequired.NORMAL_SYNC;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync collection'));
    await tester.pumpAndSettle();

    expect(
      find.text('Collection sync completed. Media status is unavailable.'),
      findsOneWidget,
    );
    repository.failMediaRead = false;
    repository.mediaStatuses = [
      sync_proto.MediaSyncStatusResponse(active: true),
    ];
    final abort = repository.mediaAbort = Completer<void>();
    await tester.tap(find.text('Retry media status'));
    await tester.pump();
    await tester.tap(find.text('Cancel operation'));
    await tester.pump();
    for (final label in ['Cancel operation', 'Close']) {
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, label))
            .onPressed,
        isNull,
      );
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, "Close"))
          .onPressed,
      isNull,
    );
    abort.completeError(StateError('abort failed'));
    await tester.pumpAndSettle();
    expect(repository.abortSyncCalls, 0);
    expect(repository.abortMediaSyncCalls, 1);
    expect(
      find.textContaining('Media status check was cancelled.'),
      findsOneWidget,
    );
    repository.mediaAbort = null;
    repository.mediaStatuses = [sync_proto.MediaSyncStatusResponse()];
    final saving = repository.pendingSave = Completer<void>();
    await tester.tap(find.text('Retry media status'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(find.text("Cancel operation"), findsNothing);
    expect(find.textContaining("Sync response: NORMAL_SYNC"), findsNothing);
    saving.complete();
    await tester.pumpAndSettle();
    expect(repository.syncCalls, 1);
    expect(find.textContaining('Sync response: NORMAL_SYNC'), findsOneWidget);
    expect(
      find.textContaining('Completion could not be verified.'),
      findsOneWidget,
    );
    expect(find.textContaining('Media sync completed.'), findsNothing);
  });

  testWidgets('sync enables only the server-authorized full transfer', (
    tester,
  ) async {
    final repository =
        _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..changesRequired =
              sync_proto.SyncCollectionResponse_ChangesRequired.FULL_DOWNLOAD;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync collection'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextButton>(
            find.ancestor(
              of: find.text('Full download'),
              matching: find.byType(TextButton),
            ),
          )
          .onPressed,
      isNotNull,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.ancestor(
              of: find.text('Full upload'),
              matching: find.byType(FilledButton),
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Full download'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(repository.fullTransferCalls, 1);
    expect(repository.lastServerUsn, 23);
  });

  testWidgets('rapid taps open only one saved account dialog', (tester) async {
    final repository =
        _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..savedAuth = sync_proto.SyncAuth(hkey: 'test')
          ..savedRead = Completer<void>();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    final sync = find.byKey(const ValueKey('deck-picker-sync'));
    await tester.tap(sync);
    await tester.tap(sync);
    repository.savedRead!.complete();
    await tester.pumpAndSettle();
    expect(repository.savedReads, 1);
    await tester.tap(find.text('Forget account'));
    await tester.pumpAndSettle();
    expect(repository.savedAuth, isNull);
    expect(find.text('Forget account', skipOffstage: false), findsNothing);
  });

  testWidgets('unverified saved account can be forgotten', (tester) async {
    final repository =
        _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..savedAuth = sync_proto.SyncAuth(hkey: 'stale-key')
          ..failStatus = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
    await tester.pumpAndSettle();

    expect(find.text('Forget account'), findsOneWidget);
    expect(find.text('Sign in'), findsNothing);
    expect(repository.statusCalls, 0);
    expect(repository.syncCalls, 0);
    await tester.tap(find.text('Forget account'));
    await tester.pumpAndSettle();

    expect(repository.savedAuth, isNull);
    expect(find.text('Saved account removed.'), findsOneWidget);
    expect(find.text('Forget account'), findsNothing);
  });

  testWidgets('full transfer waits for background media sync', (tester) async {
    final repository =
        _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..changesRequired =
              sync_proto.SyncCollectionResponse_ChangesRequired.FULL_DOWNLOAD;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync collection'));
    await tester.pumpAndSettle();
    repository
      ..mediaStatuses = [
        sync_proto.MediaSyncStatusResponse(
          active: true,
          progress: sync_proto.MediaSyncProgress(checked: '3', added: '1'),
        ),
        sync_proto.MediaSyncStatusResponse(
          active: true,
          progress: sync_proto.MediaSyncProgress(checked: '6', added: '2'),
        ),
        sync_proto.MediaSyncStatusResponse(
          progress: sync_proto.MediaSyncProgress(checked: '8', added: '2'),
        ),
      ]
      ..mediaStatusCalls = 0;
    await tester.tap(find.text('Full download'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(repository.lastServerUsn, 23);
    expect(repository.mediaStatusCalls, 1);
    expect(find.textContaining('Media: checked 3, added 1'), findsOneWidget);
    expect(find.textContaining('Full download completed.'), findsNothing);
    expect(find.text('Cancel operation'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Media: checked 6, added 2'), findsOneWidget);
    expect(find.textContaining('Full download completed.'), findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.textContaining('Full download completed.'), findsOneWidget);
    expect(find.textContaining('Media: checked 8, added 2'), findsOneWidget);
    expect(repository.mediaStatusCalls, 3);
  });

  testWidgets('full transfer cancellation aborts its media sync', (
    tester,
  ) async {
    final repository =
        _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..changesRequired =
              sync_proto.SyncCollectionResponse_ChangesRequired.FULL_DOWNLOAD
          ..finishMediaStatusAfterAbort = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync collection'));
    await tester.pumpAndSettle();
    repository
      ..mediaStatuses = [sync_proto.MediaSyncStatusResponse(active: true)]
      ..mediaStatusCalls = 0;
    await tester.tap(find.text('Full download'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pump();

    expect(find.text('Cancel operation'), findsOneWidget);
    await tester.tap(find.text('Cancel operation'));
    await tester.pump();

    expect(repository.abortSyncCalls, 0);
    expect(repository.abortMediaSyncCalls, 1);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(
      find.textContaining(
        'The collection transfer completed, but media sync was cancelled.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Full download completed.'), findsNothing);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Full download'))
          .onPressed,
      isNull,
    );
    repository.failMediaRead = true;
    await tester.tap(find.text('Retry media status'));
    await tester.pumpAndSettle();
    expect(
      find.text('Collection transfer completed. Media status is unavailable.'),
      findsOneWidget,
    );
    repository.failMediaRead = false;
    await tester.tap(find.text('Retry media status'));
    await tester.pumpAndSettle();
    expect(repository.fullTransferCalls, 1);
    expect(repository.syncCalls, 1);
    expect(
      find.textContaining('Completion could not be verified.'),
      findsOneWidget,
    );
  });

  testWidgets('secure-store failure keeps the signed-in session in memory', (
    tester,
  ) async {
    final repository = _SyncDeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..failAuthSave = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(repository.loginCalls, 1);
    expect(find.text('Sync collection'), findsOneWidget);
    expect(
      find.textContaining('unsaved sessions end when this dialog closes'),
      findsOneWidget,
    );
    expect(find.text('Forget account'), findsNothing);
    repository.failAuthSave = false;
    await tester.tap(find.text('Sync collection'));
    await tester.pumpAndSettle();
    expect(repository.savedAuth, isNotNull);
    expect(find.text('Forget account'), findsOneWidget);
  });

  testWidgets('sync displays live Core media progress before finishing', (
    tester,
  ) async {
    final syncResult = Completer<sync_proto.SyncCollectionResponse>();
    final repository =
        _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..pendingSync = syncResult.future
          ..mediaStatuses = [
            sync_proto.MediaSyncStatusResponse(
              active: true,
              progress: sync_proto.MediaSyncProgress(checked: '4', added: '2'),
            ),
            sync_proto.MediaSyncStatusResponse(
              active: false,
              progress: sync_proto.MediaSyncProgress(checked: '8', added: '2'),
            ),
          ];
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync collection'));
    await tester.tap(find.text('Sync collection'));
    expect(repository.syncCalls, 1);
    await tester.pump();

    expect(find.textContaining('Media: checked 4, added 2'), findsOneWidget);
    syncResult.complete(
      sync_proto.SyncCollectionResponse(
        required: sync_proto.SyncCollectionResponse_ChangesRequired.NORMAL_SYNC,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Media: checked 8, added 2'), findsOneWidget);
  });

  testWidgets('sync cancellation aborts collection and media operations', (
    tester,
  ) async {
    final syncResult = Completer<sync_proto.SyncCollectionResponse>();
    final repository =
        _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..pendingSync = syncResult.future
          ..mediaStatuses = [
            sync_proto.MediaSyncStatusResponse(active: true),
            sync_proto.MediaSyncStatusResponse(),
          ]
          ..finishMediaStatusAfterAbort = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync collection'));
    await tester.pump();
    await tester.tap(find.text('Cancel operation'));
    await tester.pump();

    expect(repository.abortSyncCalls, 1);
    expect(repository.abortMediaSyncCalls, 1);
    syncResult.complete(
      sync_proto.SyncCollectionResponse(
        required: sync_proto.SyncCollectionResponse_ChangesRequired.NORMAL_SYNC,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Collection sync completed. Media status check was cancelled.'),
      findsOneWidget,
    );
    expect(find.textContaining('Sync response: NORMAL_SYNC'), findsNothing);
    expect(find.text('Retry media status'), findsOneWidget);
  });

  testWidgets('a cancelled sync can be retried in the same dialog', (
    tester,
  ) async {
    final syncResult = Completer<sync_proto.SyncCollectionResponse>();
    final repository =
        _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..pendingSync = syncResult.future
          ..mediaStatuses = [sync_proto.MediaSyncStatusResponse()];
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'user');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sync collection'));
    await tester.pump();
    await tester.tap(find.text('Cancel operation'));
    await tester.pump();
    syncResult.completeError(StateError('cancelled'));
    await tester.pumpAndSettle();

    expect(
      find.text('Collection sync was cancelled. Retry when ready.'),
      findsOneWidget,
    );
    repository.pendingSync = null;
    await tester.tap(find.text('Sync collection'));
    await tester.pumpAndSettle();

    expect(repository.syncCalls, 2);
    expect(
      find.textContaining(
        'Sync conflict needs a full upload or download choice',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets(
    'sync cancellation during follow-up media polling is incomplete',
    (tester) async {
      final syncResult = Completer<sync_proto.SyncCollectionResponse>();
      final repository =
          _SyncDeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
            ..pendingSync = syncResult.future
            ..mediaStatuses = [
              sync_proto.MediaSyncStatusResponse(),
              sync_proto.MediaSyncStatusResponse(),
              sync_proto.MediaSyncStatusResponse(active: true),
            ]
            ..finishMediaStatusAfterAbort = true;
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('deck-picker-sync')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'user');
      await tester.enterText(find.byType(TextField).at(1), 'password');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sync collection'));
      await tester.pump();

      syncResult.complete(
        sync_proto.SyncCollectionResponse(
          required:
              sync_proto.SyncCollectionResponse_ChangesRequired.NO_CHANGES,
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(repository.mediaStatusCalls, greaterThanOrEqualTo(3));
      expect(find.text('Cancel operation'), findsOneWidget);

      await tester.tap(find.text('Cancel operation'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(repository.abortSyncCalls, 0);
      expect(repository.abortMediaSyncCalls, 1);
      expect(
        find.text(
          'Collection sync completed. Media status check was cancelled.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Sync response: NO_CHANGES'), findsNothing);
      expect(find.text('Retry media status'), findsOneWidget);
    },
  );

  testWidgets('Import picker cancellation is inert and success reloads decks', (
    tester,
  ) async {
    final file = ImportFile.fromBytes(name: 'deck.apkg', bytes: [65, 44, 66]);
    final picker = _FakeImportFilePicker([null, file]);
    final repository =
        _DeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..canImportFiles = true
          ..canImportPackages = true;
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();

    await _openImportAction(tester);
    await tester.pumpAndSettle();
    expect(repository.importedFiles, isEmpty);
    expect(repository.loadCalls, 1);

    await _openImportAction(tester);
    await tester.pumpAndSettle();

    expect(repository.importedFiles, ['deck.apkg']);
    expect(repository.importedBytes.single, [65, 44, 66]);
    expect(repository.loadCalls, 2);
    expect(find.text('Import complete: 1 note added'), findsOneWidget);
  });

  testWidgets('Failed import offers retry and completes on a second attempt', (
    tester,
  ) async {
    final file = ImportFile.fromBytes(name: 'deck.apkg', bytes: [65, 44, 66]);
    final picker = _FakeImportFilePicker([file, file]);
    final repository =
        _DeckRepository([const DeckPickerDeck(id: 1, name: 'Default')])
          ..canImportFiles = true
          ..canImportPackages = true
          ..failImportCount = 1;
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();

    await _openImportAction(tester);
    await tester.pump();
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The file could not be imported. Check the file and try again.',
      ),
      findsOneWidget,
    );
    expect(repository.importedFiles, hasLength(1));

    await tester.tap(find.text('Choose file again'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(repository.importedFiles, hasLength(2));
    expect(find.text('Import complete: 1 note added'), findsOneWidget);
  });

  testWidgets('TXT picker previews columns and cancels without importing', (
    tester,
  ) async {
    final file = ImportFile.fromBytes(name: 'notes.TXT', bytes: [65, 9, 66]);
    final picker = _FakeImportFilePicker([file]);
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..canImportFiles = true;
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Import CSV'), findsOneWidget);
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    expect(repository.configuredCsvMetadata, isNull);
    expect(repository.importedFiles, isEmpty);
  });

  testWidgets('CSV delimiter refresh preserves duplicate policy', (
    tester,
  ) async {
    final file = ImportFile.fromBytes(name: 'notes.csv', bytes: [65, 44, 66]);
    final picker = _FakeImportFilePicker([file]);
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..canImportFiles = true;
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Import CSV'), findsOneWidget);

    await tester.tap(
      find.byType(
        DropdownButtonFormField<import_proto.CsvMetadata_DupeResolution>,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Keep existing notes').last);
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(
      find.byType(DropdownButtonFormField<import_proto.CsvMetadata_Delimiter>),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Semicolon').last);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Destination deck ID'), findsNothing);
    expect(find.text('Note type ID'), findsNothing);
    await tester.tap(find.text('Import').last);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(repository.configuredCsvMetadata?.globalNotetype.id, Int64(2));
    expect(repository.configuredCsvMetadata?.globalNotetype.fieldColumns, [
      3,
      4,
      5,
    ]);
    expect(
      repository.configuredCsvMetadata?.delimiter,
      import_proto.CsvMetadata_Delimiter.SEMICOLON,
    );
    expect(
      repository.configuredCsvMetadata?.dupeResolution,
      import_proto.CsvMetadata_DupeResolution.PRESERVE,
    );
  });

  testWidgets('late valid CSV delimiter cannot enable a newer invalid preview', (
    tester,
  ) async {
    const semicolon = import_proto.CsvMetadata_Delimiter.SEMICOLON;
    const tab = import_proto.CsvMetadata_Delimiter.TAB;
    const pipe = import_proto.CsvMetadata_Delimiter.PIPE;
    final picker = _FakeImportFilePicker([
      ImportFile.fromBytes(name: 'notes.csv', bytes: [65, 44, 66]),
    ]);
    final repository = _DelayedLocalCsvRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ]);
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Import CSV'), findsOneWidget);
    final submit = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, 'Import'),
    );

    Future<void> selectDelimiter(String label) async {
      await tester.tap(
        find.byType(DropdownButtonFormField<import_proto.CsvMetadata_Delimiter>),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text(label).last);
      await tester.pump(const Duration(milliseconds: 300));
    }

    await selectDelimiter('Semicolon');
    expect(repository.pending[semicolon], isNotNull);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await selectDelimiter('Tab');
    repository.pending[tab]!.complete(
      repository.receipt(tab, 'fresh tab', invalidRow: 4),
    );
    await tester.pump();
    expect(find.textContaining('CSV row 4'), findsOneWidget);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    repository.pending[semicolon]!.complete(
      repository.receipt(semicolon, 'obsolete but valid'),
    );
    await tester.pump();
    expect(find.textContaining('CSV row 4'), findsOneWidget);
    expect(find.textContaining('obsolete but valid'), findsNothing);
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    expect(repository.submitted, isNull);

    await selectDelimiter('Pipe');
    repository.pending[pipe]!.complete(repository.receipt(pipe, 'newest pipe'));
    await tester.pump();
    expect(find.textContaining('CSV row 4'), findsNothing);
    expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
    await tester.tap(submit);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(repository.submitted?.delimiter, pipe);
    expect(repository.submitted?.columnLabels.last, 'newest pipe');
  });

  testWidgets('committed CSV flush failure reloads without offering retry', (
    tester,
  ) async {
    final picker = _FakeImportFilePicker([
      ImportFile.fromBytes(name: 'notes.csv', bytes: [65, 44, 66]),
    ]);
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Default'),
    ])..canImportFiles = true;
    repository.csvImportError = CollectionCsvImportCommittedFlushException(
      StateError('write failed'),
    );
    await tester.pumpWidget(_app(repository, importFilePicker: picker));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Import').last);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Changes are in memory and may be lost on reload.'),
      findsOneWidget,
    );
    expect(find.text('Choose file again'), findsNothing);
    expect(repository.loadCalls, 2);
  });

  testWidgets(
    'Deck Picker Add Card selects its deck and opens the shared editor',
    (tester) async {
      final editor = _FakeDeckPickerNewNotePort();
      final repository = _DeckRepository([
        DeckPickerDeck(
          id: 42,
          exactId: Int64(9007199254740995),
          name: 'Grammar',
        ),
      ])..editorPort = editor;
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More actions for Grammar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add card'));
      await tester.pumpAndSettle();

      expect(repository.selected, [42]);
      expect(repository.selectedExact, [Int64(9007199254740995)]);
      expect(editor.loadCalls, 1);
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      expect(find.text('Add note'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(DeckPickerScreen), findsOneWidget);
      expect(repository.loadCalls, 2);
      expect(repository.actions, isEmpty);
    },
  );

  testWidgets('Add Note widget launch opens the shared new-note editor', (
    tester,
  ) async {
    final editor = _FakeDeckPickerNewNotePort();
    final repository = _DeckRepository(const [])..editorPort = editor;
    await tester.pumpWidget(_app(repository, addNoteGeneration: 1));
    await tester.pumpAndSettle();

    expect(repository.currentDeckNewNoteRequests, 1);
    expect(editor.loadCalls, 1);
    expect(find.byType(NoteEditorScreen), findsOneWidget);
  });

  testWidgets('restored Add Note widget launch is not replayed', (
    tester,
  ) async {
    final repository = _DeckRepository(const [])
      ..editorPort = _FakeDeckPickerNewNotePort();
    await tester.pumpWidget(
      _app(
        repository,
        addNoteGeneration: 1,
        restorationScopeId: 'widget-add-note-restoration',
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.currentDeckNewNoteRequests, 1);

    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(repository.currentDeckNewNoteRequests, 1);
  });

  testWidgets('empty-deck widget launch opens options for the exact deck', (
    tester,
  ) async {
    final exactDeckId = Int64.parseInt('9007199254740995');
    final repository = _DeckRepository([
      DeckPickerDeck(id: 8, exactId: exactDeckId, name: 'Empty deck'),
    ]);
    await tester.pumpWidget(
      _app(
        repository,
        initialDeckOptionsId: exactDeckId.toString(),
        deckOptionsLaunchGeneration: 1,
      ),
    );
    await tester.pumpAndSettle();

    expect(repository.dailyLimitLoads, [exactDeckId]);
    expect(find.byType(DeckOptionsEditor), findsOneWidget);
  });

  testWidgets('restored deck options widget launch is not replayed', (
    tester,
  ) async {
    final exactDeckId = Int64.parseInt('9007199254740995');
    final repository = _DeckRepository([
      DeckPickerDeck(id: 8, exactId: exactDeckId, name: 'Empty deck'),
    ]);
    await tester.pumpWidget(
      _app(
        repository,
        initialDeckOptionsId: exactDeckId.toString(),
        deckOptionsLaunchGeneration: 1,
        restorationScopeId: 'widget-deck-options-restoration',
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.dailyLimitLoads, [exactDeckId]);

    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(repository.dailyLimitLoads, [exactDeckId]);
  });

  testWidgets('Export deck opens options and publishes typed selected deck', (
    tester,
  ) async {
    final exactId = Int64.parseInt('9007199254740995');
    final repository = _DeckRepository([
      DeckPickerDeck(id: 42, exactId: exactId, name: 'Grammar'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Grammar'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export deck'));
    await tester.pumpAndSettle();
    expect(repository.exportRequests, isEmpty);
    expect(find.text('Anki deck package (.apkg)'), findsOneWidget);
    await tester.tap(find.text('Export').last);
    await tester.pumpAndSettle();

    expect(repository.exportRequests, hasLength(1));
    expect(repository.exportRequests.single.deckId, exactId);
    expect(
      repository.exportRequests.single.format,
      DeckPickerExportFormat.apkg,
    );
    expect(find.text('Export ready'), findsOneWidget);
    expect(repository.actions, isEmpty);
  });

  testWidgets('Export deck without a provider never uses generic action', (
    tester,
  ) async {
    final repository = _BasicDeckRepository(
      DeckPickerDeck(
        id: 42,
        exactId: Int64.parseInt('9007199254740995'),
        name: 'Grammar',
      ),
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Grammar'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export deck'));
    await tester.pumpAndSettle();

    expect(repository.actions, isEmpty);
    expect(find.text('Deck action could not be completed'), findsOneWidget);
  });

  testWidgets(
    'export generation failures show localized errors and no result',
    (tester) async {
      final repository = _DeckRepository([
        DeckPickerDeck(id: 42, name: 'Grammar'),
      ])..exportError = StateError('generation failed');
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      Future<void> startExport() async {
        await tester.tap(find.byTooltip('More actions for Grammar'));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).last, const Offset(0, -500));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Export deck'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Export').last);
        await tester.pumpAndSettle();
      }

      await startExport();
      expect(find.text('Deck action could not be completed'), findsOneWidget);
      expect(find.text('Export ready'), findsNothing);
      await tester.pump(const Duration(seconds: 5));

      repository.exportError = UnsupportedError('not implemented');
      await startExport();
      expect(
        find.text('This export format is not supported yet.'),
        findsOneWidget,
      );
      expect(find.text('Export ready'), findsNothing);
      await tester.pump(const Duration(seconds: 5));

      final factory = newDatabaseFactoryMemory();
      PendingTextExportStore.instance = PendingTextExportStore(
        openDatabase: () => factory.openDatabase('too-large'),
        maxArtifactBytes: 1,
      );
      repository.exportError = null;
      await startExport();
      expect(
        find.text(
          'This export is too large to keep ready. Try a smaller deck.',
        ),
        findsOneWidget,
      );
      expect(find.text('Export ready'), findsNothing);
    },
  );

  testWidgets('pending text result reopens after Flutter state restoration', (
    tester,
  ) async {
    final delivery = _RecordingExportDelivery();
    final repository = _DeckRepository([
      DeckPickerDeck(id: 42, name: 'Grammar'),
    ]);
    await tester.pumpWidget(
      _app(
        repository,
        restorationScopeId: 'export-restoration',
        exportDelivery: delivery,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Grammar'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('export-format')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes in plain text (.txt)').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export').last);
    await tester.pumpAndSettle();
    expect(find.text('notes.txt'), findsOneWidget);

    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    expect(find.text('Export ready'), findsOneWidget);
    expect(find.text('notes.txt'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(delivery.saved?.fileName, 'notes.txt');
    expect(delivery.saved?.text, 'export');
  });

  testWidgets('description editor loads, saves both fields, and refreshes', (
    tester,
  ) async {
    final deck = DeckPickerDeck(
      id: 8,
      exactId: Int64.parseInt('9007199254740995'),
      name: 'Languages::Spanish',
    );
    final repository = _DeckRepository([deck])
      ..description = 'Stored description'
      ..markdownDescription = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Spanish'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit deck description'));
    await tester.pumpAndSettle();

    expect(repository.descriptionLoads, [Int64.parseInt('9007199254740995')]);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('deck-description-input')),
          )
          .controller!
          .text,
      'Stored description',
    );
    expect(
      tester
          .widget<CheckboxListTile>(
            find.byKey(const ValueKey('deck-description-markdown')),
          )
          .value,
      isTrue,
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-description-input')),
      'Edited **description**',
    );
    await tester.tap(find.byKey(const ValueKey('deck-description-markdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.savedDescriptionIds, [
      Int64.parseInt('9007199254740995'),
    ]);
    expect(repository.description, 'Edited **description**');
    expect(repository.markdownDescription, isFalse);
    expect(repository.loadCalls, 2);
    expect(find.text('Deck description saved'), findsOneWidget);
    expect(find.text('Undo change deck description'), findsOneWidget);
  });

  testWidgets('Deck Options loads and saves daily limits for exact deck', (
    tester,
  ) async {
    final deck = DeckPickerDeck(
      id: 8,
      exactId: Int64.parseInt('9007199254740995'),
      name: 'Languages::Spanish',
    );
    final repository = _DeckRepository([deck])
      ..fsrsEnabled = true
      ..cardStateCustomizer = 'script at dialog open';
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Spanish'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deck options'));
    await tester.pumpAndSettle();

    expect(repository.dailyLimitLoads, [Int64.parseInt('9007199254740995')]);
    expect(find.text('34'), findsOneWidget);
    expect(find.text('187'), findsOneWidget);
    expect(find.byKey(const ValueKey('deck-fsrs-health-check')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '42');
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('deck-new-limit')))
          .controller!
          .text,
      '42',
    );
    final capTimer = find.byKey(const ValueKey('deck-cap-answer-time-secs'));
    expect(tester.widget<TextField>(capTimer).controller!.text, '120');
    await tester.enterText(capTimer, '321');
    final showTimer = find.byKey(const ValueKey('deck-show-timer'));
    await tester.ensureVisible(showTimer);
    await tester.tap(showTimer);
    final historicalRetention = find.byKey(
      const ValueKey('deck-options-historical-retention'),
    );
    await tester.ensureVisible(historicalRetention);
    await tester.enterText(historicalRetention, '85');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    repository.cardStateCustomizer = 'concurrent script update';
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(repository.dailyLimitSaves, [
      (Int64.parseInt('9007199254740995'), 42, 187),
    ]);
    expect(repository.timerOptionSaves, [
      (Int64.parseInt('9007199254740995'), 321, true, true),
    ]);
    expect(repository.historicalRetentionSaves, [closeTo(0.85, 0.000001)]);
    expect(repository.cardStateCustomizerSaves, [isNull]);
    expect(repository.cardStateCustomizer, 'concurrent script update');
    expect(repository.loadCalls, 2);
    expect(find.text('Deck options saved'), findsOneWidget);
    expect(find.text('Undo change deck options'), findsOneWidget);
    expect(find.byType(DeckOptionsEditor), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets(
    'Deck Options save-and-optimize passes dirty drafts with exact ID',
    (tester) async {
      final exactId = Int64.parseInt('9007199254740995');
      final repository = _DeckRepository([
        DeckPickerDeck(id: 8, exactId: exactId, name: 'Languages::Spanish'),
      ])..fsrsOptimizationAvailable = true;
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More actions for Spanish'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deck options'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('deck-new-limit')),
        '53',
      );
      await tester.enterText(
        find.byKey(const ValueKey('deck-graduating-interval-good')),
        '8',
      );
      await tester.enterText(
        find.byKey(const ValueKey('deck-graduating-interval-easy')),
        '9',
      );
      final buryNew = find.byKey(const ValueKey('deck-bury-new'));
      await tester.ensureVisible(buryNew);
      await tester.tap(buryNew);
      tester
          .widget<Slider>(find.byKey(const ValueKey('deck-easy-day-0')))
          .onChanged!(0.5);
      await tester.pump();
      await tester.ensureVisible(
        find.byKey(const ValueKey('deck-new-card-gather-priority')),
      );
      await tester.tap(
        find.byKey(const ValueKey('deck-new-card-gather-priority')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Random cards').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('deck-new-review-mix')),
      );
      await tester.tap(find.byKey(const ValueKey('deck-new-review-mix')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show before reviews').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('deck-interday-learning-mix')),
      );
      await tester.tap(
        find.byKey(const ValueKey('deck-interday-learning-mix')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show after reviews').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('deck-cap-answer-time-secs')),
        '456',
      );
      final showTimer = find.byKey(const ValueKey('deck-show-timer'));
      await tester.ensureVisible(showTimer);
      await tester.tap(showTimer);
      final action = find.byKey(const ValueKey('deck-fsrs-save-optimize-all'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();

      expect(repository.fsrsSaveOptimizeDeckIds, [exactId]);
      expect(repository.fsrsSaveOptimizeTimerOptions, [(456, true, true)]);
      expect(repository.fsrsSaveOptimizeNewLimits, [53]);
      expect(repository.fsrsSaveOptimizeEasyDays, [
        [0.5, 1, 1, 1, 1, 1, 1],
      ]);
      expect(repository.fsrsSaveOptimizeGatherPriorities, [4]);
      expect(repository.fsrsSaveOptimizeSortOrders, [null]);
      expect(repository.fsrsSaveOptimizeNewMixes, [2]);
      expect(repository.fsrsSaveOptimizeInterdayMixes, [1]);
      expect(repository.fsrsSaveOptimizeReviewOrders, [null]);
      expect(repository.fsrsSaveOptimizeGraduatingGood, [8]);
      expect(repository.fsrsSaveOptimizeGraduatingEasy, [9]);
      expect(repository.fsrsSaveOptimizeBuryNew, [true]);
      expect(repository.fsrsSaveOptimizeBuryReviews, [null]);
      expect(repository.fsrsSaveOptimizeBuryInterdayLearning, [null]);
      expect(find.byType(DeckOptionsEditor), findsNothing);
    },
  );

  testWidgets(
    'Deck Options sends historical retention through save and optimize',
    (tester) async {
      final exactId = Int64.parseInt('9007199254740995');
      final repository =
          _DeckRepository([
              DeckPickerDeck(
                id: 8,
                exactId: exactId,
                name: 'Languages::Spanish',
              ),
            ])
            ..fsrsOptimizationAvailable = true
            ..fsrsEnabled = true;
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More actions for Spanish'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deck options'));
      await tester.pumpAndSettle();
      final historicalRetention = find.byKey(
        const ValueKey('deck-options-historical-retention'),
      );
      await tester.ensureVisible(historicalRetention);
      await tester.enterText(historicalRetention, '88');
      final action = find.byKey(const ValueKey('deck-fsrs-save-optimize-all'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();

      expect(repository.fsrsSaveOptimizeDeckIds, [exactId]);
      expect(repository.fsrsSaveOptimizeHistoricalRetention, [
        closeTo(0.88, 0.000001),
      ]);
    },
  );

  testWidgets(
    'Deck Options invokes all-preset FSRS optimization with exact ID',
    (tester) async {
      final exactId = Int64.parseInt('9007199254740995');
      final repository = _DeckRepository([
        DeckPickerDeck(id: 8, exactId: exactId, name: 'Languages::Spanish'),
      ])..fsrsOptimizationAvailable = true;
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More actions for Spanish'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deck options'));
      await tester.pumpAndSettle();
      final healthCheck = find.byKey(const ValueKey('deck-fsrs-health-check'));
      expect(healthCheck, findsOneWidget);
      expect(
        find.text(
          'Shared across this collection; only current-preset computation runs the health check.',
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(healthCheck);
      await tester.tap(healthCheck);
      await tester.pumpAndSettle();
      expect(repository.savedFsrsHealthCheckValues, [false]);
      final optimize = find.byKey(const ValueKey('deck-fsrs-optimize-all'));
      expect(optimize, findsOneWidget);
      await tester.ensureVisible(optimize);
      await tester.tap(optimize);
      await tester.pumpAndSettle();

      expect(repository.fsrsOptimizationCalls, 1);
      expect(repository.fsrsOptimizationDeckIds, [exactId]);
      expect(repository.loadCalls, 2);
      expect(find.byType(DeckOptionsEditor), findsNothing);
      expect(
        find.text('FSRS parameters optimized for all presets.'),
        findsOneWidget,
      );
      expect(find.text('Undo optimize FSRS parameters'), findsOneWidget);
    },
  );

  testWidgets(
    'committed optimizer flush failure reloads and keeps undo available',
    (tester) async {
      final repository =
          _DeckRepository([
              DeckPickerDeck(
                id: 8,
                exactId: Int64(8),
                name: 'Languages::Spanish',
              ),
            ])
            ..fsrsOptimizationAvailable = true
            ..failFsrsOptimizationAfterCommit = true;
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More actions for Spanish'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deck options'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('deck-fsrs-optimize-all')),
      );
      await tester.tap(find.byKey(const ValueKey('deck-fsrs-optimize-all')));
      await tester.pumpAndSettle();

      expect(find.text('Could not optimize FSRS parameters.'), findsOneWidget);
      expect(repository.loadCalls, 2);
      expect(find.text('Undo optimize FSRS parameters'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Undo optimize FSRS parameters'), findsOneWidget);
    },
  );

  testWidgets('filtered deck editor loads existing search and saves in place', (
    tester,
  ) async {
    final repo = _EditingRepository();
    await tester.pumpWidget(_app(repo));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Filtered'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deck options'));
    await tester.pumpAndSettle();
    expect(find.text('tag:existing'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('filtered-search-1')),
      'tag:changed',
    );
    await tester.ensureVisible(find.text('Build'));
    await tester.tap(find.text('Build'));
    await tester.pumpAndSettle();
    expect(repo.edited?.search1, 'tag:changed');
    expect(repo.filteredRequests, isEmpty);
  });

  testWidgets('filtered Deck Options stay on their separate action path', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 9, name: 'Filtered', filtered: true),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Filtered'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deck options'));
    await tester.pumpAndSettle();

    expect(repository.dailyLimitLoads, isEmpty);
    expect(repository.actions, [(DeckPickerAction.deckOptions, Int64(9))]);
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('description editor closes unchanged and confirms discard', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 8, name: 'Languages::Spanish'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Spanish'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit deck description'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.byType(DeckDescriptionEditor), findsNothing);

    await tester.tap(find.byTooltip('More actions for Spanish'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit deck description'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('deck-description-input')),
      'Unsaved',
    );
    await tester.tap(find.text('Close').last);
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckDescriptionEditor), findsNothing);
    expect(repository.savedDescriptionIds, isEmpty);
  });

  testWidgets('description load failure is visible', (tester) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 8, name: 'Languages::Spanish'),
    ]);
    repository.failDescriptionLoad = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Spanish'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit deck description'));
    await tester.pumpAndSettle();
    expect(find.text('Deck action could not be completed'), findsOneWidget);
    expect(find.byType(DeckDescriptionEditor), findsNothing);
  });

  testWidgets('description save failure keeps the editor open', (tester) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 8, name: 'Languages::Spanish'),
    ])..failDescriptionSave = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Spanish'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit deck description'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('deck-description-input')),
      'Fails to save',
    );
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('deck-description-input')),
          )
          .controller!
          .text,
      'Fails to save',
    );
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(repository.savedDescriptionIds, [Int64(8)]);
    expect(find.text('Deck description could not be saved'), findsOneWidget);
    expect(find.byType(DeckDescriptionEditor), findsOneWidget);
  });
  testWidgets(
    'create subdeck uses the parent exact ID and ignores empty input',
    (tester) async {
      final parent = DeckPickerDeck(
        id: 8,
        exactId: Int64.parseInt('9007199254740995'),
        name: 'Languages',
      );
      final repository = _DeckRepository([parent]);
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More actions for Languages'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create subdeck'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('subdeck-name')), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Create'))
            .onPressed,
        isNull,
      );
      await tester.enterText(find.byKey(const ValueKey('subdeck-name')), '""');
      await tester.pumpAndSettle();
      expect(find.text('A deck with this name already exists'), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Create'))
            .onPressed,
        isNull,
      );
      repository.failNextSubdeck = true;
      await tester.enterText(
        find.byKey(const ValueKey('subdeck-name')),
        'Spanish',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Create'));
      await tester.pumpAndSettle();
      expect(find.text('Deck action could not be completed'), findsOneWidget);
      expect(repository.createdSubdecks, isEmpty);
      final reloadsAfterFailure = repository.loadCalls;

      await tester.tap(find.byTooltip('More actions for Languages'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create subdeck'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('subdeck-name')),
        'Spanish',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Create'));
      await tester.pumpAndSettle();

      expect(repository.createdSubdecks, [
        (Int64.parseInt('9007199254740995'), 'Spanish'),
      ]);
      expect(repository.loadCalls, greaterThan(reloadsAfterFailure));
      expect(repository.actions, isEmpty);
    },
  );

  testWidgets('create deck exposes localized undo and redo actions', (
    tester,
  ) async {
    final repository = _DeckRepository(const []);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create deck'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('deck-name')), 'Created');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();

    expect(find.text('create deck completed'), findsOneWidget);
    expect(find.text('Undo create deck'), findsOneWidget);
    await tester.tap(find.text('Undo create deck'));
    await tester.pumpAndSettle();
    expect(repository.undoCalls, 1);
    expect(find.text('Redo create deck'), findsOneWidget);
  });

  testWidgets('redo invalidation alone does not offer an older undo', (
    tester,
  ) async {
    final repository = _DeckRepository(const []);
    repository.canUndoCollectionOperation = true;
    repository.collectionUndoLabel = 'renameDeck';
    repository.collectionUndoGeneration = 4;
    repository.noOpCreateDeck = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create deck'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('deck-name')), 'Existing');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();

    expect(find.text('Undo rename deck'), findsNothing);
    expect(repository.canUndoCollectionOperation, isTrue);
    expect(repository.collectionUndoHasEntryAtCurrentGeneration, isFalse);
  });

  testWidgets('create deck preserves the localized wrapper for custom labels', (
    tester,
  ) async {
    final repository = _DeckRepository(const [])..customCreateDeck = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create deck'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('deck-name')), 'Created');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();

    expect(find.text('Custom: Review batch completed'), findsOneWidget);
    expect(find.text('Undo Custom: Review batch'), findsOneWidget);
  });

  testWidgets('Set Card Flag undo and redo labels use app localization', (
    tester,
  ) async {
    final repository = _DeckRepository(const [])
      ..customCreateDeck = true
      ..customCreateDeckOperationLabel = 'Set Card Flag';
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create deck'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('deck-name')), 'Created');
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();

    expect(find.text('set card flag completed'), findsOneWidget);
    expect(find.text('Undo set card flag'), findsOneWidget);
    await tester.tap(find.text('Undo set card flag'));
    await tester.pumpAndSettle();
    expect(find.text('set card flag undone'), findsOneWidget);
    expect(find.text('Redo set card flag'), findsOneWidget);
    await tester.tap(find.text('Redo set card flag'));
    await tester.pumpAndSettle();
    expect(find.text('set card flag completed'), findsOneWidget);
    expect(find.text('Undo set card flag'), findsOneWidget);
  });

  testWidgets('delete uses the exact deck ID, progress, result and undo', (
    tester,
  ) async {
    final deck = DeckPickerDeck(
      id: 8,
      exactId: Int64.parseInt('9007199254740995'),
      name: 'Languages::Spanish',
      reviewCount: 12,
    );
    final repository = _DeckRepository([deck]);
    final deletion = Completer<DeckPickerDeletionResult>();
    repository.pendingDelete = deletion;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Spanish'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete-deck')));
    await tester.pump();

    expect(find.text('Deleting deck…'), findsOneWidget);
    expect(repository.deletedExact, [Int64.parseInt('9007199254740995')]);

    deletion.complete(
      const DeckPickerDeletionResult(
        deckName: 'Languages::Spanish',
        cardsDeleted: 12,
        collectionUndoGeneration: 1,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Spanish'), findsNothing);
    expect(repository.currentDeckId, 1);
    expect(
      find.text('Cards deleted from Languages::Spanish: 12'),
      findsOneWidget,
    );
    expect(find.text('Undo delete deck'), findsOneWidget);

    await tester.tap(find.text('Undo delete deck'));
    await tester.pumpAndSettle();
    expect(find.text('Spanish'), findsOneWidget);
    expect(find.text('Deck deletion undone'), findsOneWidget);
    expect(find.text('Redo delete deck'), findsOneWidget);
  });

  testWidgets('unbury uses the exact deck ID and offers undo and redo', (
    tester,
  ) async {
    final deck = DeckPickerDeck(
      id: 8,
      exactId: Int64.parseInt('9007199254740995'),
      name: 'Languages::Spanish',
      hasBuried: true,
    );
    final repository = _DeckRepository([deck]);
    final unbury = Completer<DeckPickerUnburyResult>();
    repository.pendingUnbury = unbury;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Spanish'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unbury cards'));
    await tester.pump();

    expect(find.text('Unburying cards…'), findsOneWidget);
    expect(repository.unburiedExact, [Int64.parseInt('9007199254740995')]);
    unbury.complete(
      const DeckPickerUnburyResult(
        deckName: 'Languages::Spanish',
        cardsUnburied: 3,
        collectionUndoGeneration: 1,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Cards unburied from Languages::Spanish: 3'),
      findsOneWidget,
    );
    expect(find.text('Undo unbury cards'), findsOneWidget);
    await tester.tap(find.text('Undo unbury cards'));
    await tester.pumpAndSettle();
    expect(repository.undoCalls, 1);
    expect(find.text('Deck unbury undone'), findsOneWidget);
    await tester.tap(find.text('Redo unbury cards'));
    await tester.pumpAndSettle();
    expect(find.text('Deck unbury redone'), findsOneWidget);
    expect(find.text('Undo unbury cards'), findsOneWidget);
  });

  testWidgets('unbury failure dismisses progress and reports an error', (
    tester,
  ) async {
    final deck = const DeckPickerDeck(id: 9, name: 'Buried', hasBuried: true);
    final repository = _DeckRepository([deck])..failUnbury = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Buried'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unbury cards'));
    await tester.pumpAndSettle();

    expect(find.text('Unburying cards…'), findsNothing);
    expect(find.text('Deck action could not be completed'), findsOneWidget);
    expect(repository.loadCalls, 2);
  });

  testWidgets('delete error dismisses progress, reports failure and reloads', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 9, name: 'Temporary'),
    ])..failDelete = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    final loadsBeforeAction = repository.loadCalls;

    await tester.tap(find.byTooltip('More actions for Temporary'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete-deck')));
    await tester.pumpAndSettle();

    expect(find.text('Deleting deck…'), findsNothing);
    expect(find.text('Deck action could not be completed'), findsOneWidget);
    expect(repository.loadCalls, loadsBeforeAction + 1);
    expect(find.text('Temporary'), findsOneWidget);
  });

  testWidgets('committed deletion with a flush warning still offers undo', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 10, name: 'Committed'),
    ]);
    final deletion = Completer<DeckPickerDeletionResult>();
    repository.pendingDelete = deletion;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Committed'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete-deck')));
    await tester.pump();
    deletion.complete(
      const DeckPickerDeletionResult(
        deckName: 'Committed',
        cardsDeleted: 2,
        collectionUndoGeneration: 1,
        persistenceWarning: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Cards deleted from Committed: 2'),
      findsOneWidget,
    );
    expect(find.textContaining('Storage could not be synced.'), findsOneWidget);
    expect(find.text('Undo delete deck'), findsOneWidget);
    expect(repository.canUndoCollectionOperation, isTrue);
  });

  testWidgets('delete undo does not target a later collection operation', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 10, name: 'Committed'),
    ])..advanceUndoGenerationAfterDelete = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More actions for Committed'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-delete-deck')));
    await tester.pumpAndSettle();

    expect(repository.collectionUndoGeneration, 2);
    expect(find.text('Undo'), findsNothing);
    expect(repository.undoCalls, 0);
  });

  testWidgets('A opens the shared editor without overriding the current deck', (
    tester,
  ) async {
    final editor = _FakeDeckPickerNewNotePort();
    final repository =
        _DeckRepository([const DeckPickerDeck(id: 1, name: 'Current')])
          ..currentDeckId = 1
          ..editorPort = editor;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pumpAndSettle();

    expect(repository.currentDeckNewNoteRequests, 1);
    expect(repository.selected, isEmpty);
    expect(repository.currentDeckNewNoteDeckId, Int64.ONE);
    expect(editor.loadCalls, 1);
    expect(find.byType(NoteEditorScreen), findsOneWidget);
  });

  testWidgets('A remains available to the Deck Picker search field', (
    tester,
  ) async {
    final repository = _DeckRepository([
      for (var id = 1; id <= 10; id++) DeckPickerDeck(id: id, name: 'Deck $id'),
    ])..editorPort = _FakeDeckPickerNewNotePort();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-picker-search')));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pumpAndSettle();

    expect(repository.currentDeckNewNoteRequests, 0);
    expect(find.byType(NoteEditorScreen), findsNothing);
  });

  testWidgets(
    'shows hierarchical names and counts and sends selected deck to study',
    (tester) async {
      final repository = _DeckRepository([
        const DeckPickerDeck(
          id: 1,
          name: 'Languages',
          newCount: 2,
          learningCount: 3,
          reviewCount: 4,
          children: [
            DeckPickerDeck(
              id: 2,
              name: 'Languages::Spanish',
              newCount: 1,
              learningCount: 0,
              reviewCount: 5,
            ),
          ],
        ),
      ]);
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      expect(find.text('Languages'), findsOneWidget);
      expect(find.text('Spanish'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('deck-row-2')));
      await tester.pumpAndSettle();
      expect(repository.selected, [2]);
      await tester.tap(find.byKey(const ValueKey('deck-study-selected')));
      await tester.pump();
      expect(repository.studied, [2]);
    },
  );

  testWidgets('initially selects and can study the host current deck', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'First'),
      const DeckPickerDeck(id: 2, name: 'Current'),
    ])..currentDeckId = 2;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('deck-row-2')))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    await tester.tap(find.byKey(const ValueKey('deck-study-selected')));
    await tester.pumpAndSettle();
    expect(repository.studied, [2]);
  });

  testWidgets(
    'narrow selected-deck study action does not overlap the add FAB',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        _app(_DeckRepository([const DeckPickerDeck(id: 1, name: 'Biology')])),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('deck-row-1')));
      await tester.pumpAndSettle();

      final studyRect = tester.getRect(
        find.byKey(const ValueKey('deck-study-selected')),
      );
      final addFabRect = tester.getRect(
        find.byKey(const ValueKey('deck-picker-add')),
      );
      expect(studyRect.overlaps(addFabRect), isFalse);
    },
  );

  testWidgets(
    'filtered deck flow submits entered options without interpreting them',
    (tester) async {
      final repository = _DeckRepository(const []);
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create filtered deck'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('filtered-deck-name')),
        'Review later',
      );
      await tester.enterText(
        find.byKey(const ValueKey('filtered-search-1')),
        'is:due',
      );
      await tester.enterText(
        find.byKey(const ValueKey('filtered-limit-1')),
        '35',
      );
      await tester.tap(
        find.byKey(const ValueKey('filtered-second-filter-toggle')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('filtered-search-2')),
        'tag:important',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('filtered-reschedule')),
      );
      await tester.tap(find.byKey(const ValueKey('filtered-reschedule')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('filtered-delay-again')),
        '20',
      );
      await tester.ensureVisible(find.text('Build'));
      await tester.tap(find.text('Build'));
      await tester.pumpAndSettle();

      expect(repository.filteredRequests, hasLength(1));
      expect(repository.filteredRequests.single.name, 'Review later');
      expect(repository.filteredRequests.single.search1, 'is:due');
      expect(repository.filteredRequests.single.limit1, '35');
      expect(repository.filteredRequests.single.search2, 'tag:important');
      expect(repository.filteredRequests.single.shouldReschedule, isFalse);
      expect(repository.filteredRequests.single.delayAgain, '20');
      expect(find.byKey(const ValueKey('deck-picker-add')), findsOneWidget);
    },
  );

  testWidgets('canceling filtered deck options closes the add menu', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_DeckRepository(const [])));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create filtered deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('deck-picker-add')), findsOneWidget);
    expect(find.text('Create filtered deck'), findsNothing);
  });

  testWidgets('filtered deck form starts from host-projected options', (
    tester,
  ) async {
    final repository = _DeckRepository(const [])
      ..newFilteredDeckOptions = const FilteredDeckOptions(
        name: 'Suggested deck',
        title: 'Host filtered-deck title',
        shouldReschedule: false,
        allowEmpty: false,
        cardOptions: ['Host order', 'Host alternate order'],
        filter1State: SearchTermState(
          search: 'tag:biology',
          limit: '22',
          index: 3,
        ),
        isSecondFilterEnabled: true,
        filter2State: SearchTermState(search: 'is:due', limit: '8', index: 2),
        delayAgain: '12',
        delayHard: '34',
        delayGood: '56',
      )
      ..filteredOrderNumbers = [2, 3];
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create filtered deck'));
    await tester.pumpAndSettle();

    expect(find.text('Host filtered-deck title'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('filtered-deck-name')))
          .controller
          ?.text,
      'Suggested deck',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('filtered-search-1')))
          .controller
          ?.text,
      'tag:biology',
    );
    expect(find.text('Intervals descending'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('filtered-order-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Intervals ascending').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Build'));
    await tester.tap(find.text('Build'));
    await tester.pumpAndSettle();

    final request = repository.filteredRequests.single;
    expect(request.order1, 2);
    expect(request.order2, 2);
    expect(request.shouldReschedule, isFalse);
    expect(request.allowEmpty, isFalse);
    expect(request.delayAgain, '12');
    expect(request.delayHard, '34');
    expect(request.delayGood, '56');
  });

  testWidgets('filtered deck order labels are localized in both filters', (
    tester,
  ) async {
    final labels = <String>[
      'Oldest reviewed first',
      'Random',
      'Intervals ascending',
      'Intervals descending',
      'Lapses',
      'Added',
      'Due',
      'Reverse added',
      'Retrievability ascending',
      'Retrievability descending',
      'Relative overdueness',
    ];
    final orderNumbers = List<int>.generate(
      labels.length,
      (index) => labels.length - index - 1,
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: FilteredDeckOptionsScreen(
          initialOptions: const FilteredDeckOptions(
            isSecondFilterEnabled: true,
          ),
          orderOptions: [
            for (final order in orderNumbers)
              FilteredDeckOrderOption(orderNumber: order, label: 'supplied'),
          ],
          onBuild: (_) async {},
        ),
      ),
    );

    for (final key in ['filtered-order-1', 'filtered-order-2']) {
      final dropdown = tester.widget<DropdownButton<int>>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(DropdownButton<int>),
        ),
      );
      expect(
        dropdown.items!.map((item) => (item.child as Text).data).toList(),
        labels.reversed.toList(),
      );
    }
  });

  testWidgets('unknown filtered deck order labels keep supplied fallback', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: FilteredDeckOptionsScreen(
          initialOptions: const FilteredDeckOptions(
            isSecondFilterEnabled: true,
          ),
          orderOptions: const [
            FilteredDeckOrderOption(
              orderNumber: 999,
              label: 'Future host order label',
            ),
          ],
          onBuild: (_) async {},
        ),
      ),
    );

    for (final key in ['filtered-order-1', 'filtered-order-2']) {
      final dropdown = tester.widget<DropdownButton<int>>(
        find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(DropdownButton<int>),
        ),
      );
      expect(
        dropdown.items!.single.child,
        isA<Text>().having(
          (text) => text.data,
          'label',
          'Future host order label',
        ),
      );
    }
  });

  testWidgets(
    'loading, empty, unavailable and failed states are visible and retryable',
    (tester) async {
      final repository = _DeckRepository(const [])..pendingLoad = true;
      await tester.pumpWidget(_app(repository));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      repository.completeLoad(const []);
      await tester.pumpAndSettle();
      expect(find.text('No decks yet'), findsOneWidget);

      repository.failLoad = true;
      await tester.tap(find.byTooltip('Refresh decks'));
      await tester.pump();
      repository.completeFailure();
      await tester.pumpAndSettle();
      expect(find.text('Decks could not be loaded'), findsOneWidget);
      repository.failLoad = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('No decks yet'), findsOneWidget);

      await tester.pumpWidget(_app(const UnavailableDeckPickerRepository()));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Decks are unavailable until a collection service is connected.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('deck rows expose actions to assistive technology', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(
        id: 8,
        name: 'Biology',
        newCount: 1,
        learningCount: 2,
        reviewCount: 3,
      ),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    final semantics = tester.getSemantics(
      find.byKey(const ValueKey('deck-row-8')),
    );
    expect(semantics.label, contains('Biology'));
    expect(find.byTooltip('More actions for Biology'), findsOneWidget);
    final actions = tester.getSemantics(
      find.byTooltip('More actions for Biology'),
    );
    expect(actions.getSemanticsData().tooltip, 'More actions for Biology');
    expect(actions.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
  });

  testWidgets('RTL deck actions remain keyboard accessible after rotation', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 740);
    tester.view.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
    const name = 'العربية';
    await tester.pumpWidget(
      _app(
        _DeckRepository([const DeckPickerDeck(id: 8, name: name, newCount: 1)]),
        locale: const Locale('ar'),
      ),
    );
    await tester.pumpAndSettle();
    final strings = AppLocalizations.of(
      tester.element(find.byType(DeckPickerScreen)),
    )!;
    final actions = find.byTooltip(strings.deckActions(name));
    expect(tester.getSemantics(actions).label, strings.deckActions(name));
    tester.view.physicalSize = const Size(740, 360);
    await tester.pumpAndSettle();
    bool focused() {
      final context = FocusManager.instance.primaryFocus?.context;
      return context != null &&
          find
              .ancestor(
                of: find.byElementPredicate(
                  (element) => identical(element, context),
                ),
                matching: actions,
              )
              .evaluate()
              .isNotEmpty;
    }

    for (var i = 0; i < 24 && !focused(); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
    }
    expect(focused(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text(strings.addCard), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(strings.deckOptions),
      80,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text(strings.deckOptions), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('deck row actions and context menu remain usable at large text', (
    tester,
  ) async {
    tester.view.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [const Size(360, 780), const Size(1200, 800)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        _app(
          _DeckRepository([
            const DeckPickerDeck(id: 8, name: 'Biology', newCount: 1),
          ]),
        ),
      );
      await tester.pumpAndSettle();

      final actions = find.byTooltip('More actions for Biology');
      expect(tester.getSemantics(actions).label, 'More actions for Biology');
      await tester.tap(actions);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -10000));
      await tester.pumpAndSettle();
      final strings = await AppLocalizations.delegate.load(const Locale('en'));
      expect(find.text(strings.deckOptions), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('search uses source deck matching and keeps matching ancestors', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(
        id: 1,
        name: 'Languages',
        children: [DeckPickerDeck(id: 2, name: 'Languages::Spanish')],
      ),
      for (var id = 3; id < 12; id++) DeckPickerDeck(id: id, name: 'Topic $id'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Spanish');
    await tester.pumpAndSettle();
    expect(find.text('Languages'), findsOneWidget);
    expect(find.text('Spanish').first, findsOneWidget);
    expect(find.text('Topic 3'), findsNothing);
    expect(find.byTooltip('Collapse Languages'), findsNothing);

    final searchField = tester.widget<TextField>(find.byType(TextField).first);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    expect(searchField.controller!.text, isEmpty);
    expect(find.byTooltip('Collapse Languages'), findsOneWidget);
    expect(find.text('Topic 3'), findsOneWidget);
  });

  testWidgets('search threshold counts nested decks', (tester) async {
    final repository = _DeckRepository([
      DeckPickerDeck(
        id: 1,
        name: 'Root',
        children: [
          for (var id = 2; id <= 10; id++)
            DeckPickerDeck(id: id, name: 'Root::Topic $id'),
        ],
      ),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('deck-picker-search')), findsOneWidget);
  });

  testWidgets('hiding search clears its active deck filter', (tester) async {
    final repository = _DeckRepository([
      for (var id = 1; id <= 10; id++)
        DeckPickerDeck(id: id, name: 'Topic $id'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Topic 1');
    await tester.pumpAndSettle();
    expect(find.text('Topic 2'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('deck-picker-search')));
    await tester.pumpAndSettle();

    expect(find.text('Topic 2'), findsOneWidget);
  });

  testWidgets(
    'open search retains a close control after refresh lowers count',
    (tester) async {
      final repository = _DeckRepository([
        for (var id = 1; id <= 10; id++)
          DeckPickerDeck(id: id, name: 'Topic $id'),
      ]);
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('deck-picker-search')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Topic 1');
      final searchController = tester
          .widget<TextField>(find.byType(TextField).first)
          .controller!;
      await tester.pumpAndSettle();

      repository.decks.removeRange(1, repository.decks.length);
      await tester.tap(find.byTooltip('Refresh decks'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('deck-picker-search')), findsOneWidget);
      expect(find.byTooltip('Close search'), findsOneWidget);
      expect(find.byIcon(Icons.close), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('deck-picker-search')));
      await tester.pumpAndSettle();
      expect(searchController.text, isEmpty);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('Topic 1'), findsOneWidget);
    },
  );

  testWidgets('failed refresh leaves search closable and clears its query', (
    tester,
  ) async {
    final repository = _DeckRepository([
      for (var id = 1; id <= 10; id++)
        DeckPickerDeck(id: id, name: 'Topic $id'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-picker-search')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Topic 1');
    final searchController = tester
        .widget<TextField>(find.byType(TextField).first)
        .controller!;
    await tester.pumpAndSettle();

    repository.failLoad = true;
    await tester.tap(find.byTooltip('Refresh decks'));
    await tester.pump();
    repository.completeFailure();
    await tester.pumpAndSettle();

    expect(find.byTooltip('Close search'), findsOneWidget);
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(searchController.text, isEmpty);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('refresh clears selection when the selected deck was removed', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Temporary'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-row-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('deck-study-selected')), findsOneWidget);

    repository.decks.clear();
    await tester.tap(find.byTooltip('Refresh decks'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('deck-study-selected')), findsNothing);
  });

  testWidgets('pending selection cannot restore a deck removed by refresh', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Temporary'),
    ])..pendingSelection = Completer<void>();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-row-1')));
    await tester.pump();

    repository.decks.clear();
    await tester.tap(find.byTooltip('Refresh decks'));
    await tester.pumpAndSettle();
    repository.pendingSelection!.complete();
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('deck-study-selected')), findsNothing);
  });

  testWidgets('selection completing after refresh reconciles from host state', (
    tester,
  ) async {
    final repository =
        _DeckRepository([
            const DeckPickerDeck(id: 1, name: 'First'),
            const DeckPickerDeck(id: 2, name: 'Second'),
          ])
          ..currentDeckId = 1
          ..deferSelectionState = true
          ..pendingSelections[2] = Completer<void>();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-row-2')));
    await tester.pump();

    await tester.tap(find.byTooltip('Refresh decks'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('deck-row-1')))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );

    repository.pendingSelections[2]!.complete();
    await tester.pumpAndSettle();

    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('deck-row-2')))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
  });

  testWidgets(
    'out-of-order selection responses keep the latest selected deck',
    (tester) async {
      final repository =
          _DeckRepository([
              const DeckPickerDeck(id: 1, name: 'First'),
              const DeckPickerDeck(id: 2, name: 'Second'),
            ])
            ..pendingSelections[1] = Completer<void>()
            ..pendingSelections[2] = Completer<void>();
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('deck-row-1')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('deck-row-2')));
      await tester.pump();

      repository.pendingSelections[2]!.complete();
      await tester.pumpAndSettle();
      repository.pendingSelections[1]!.complete();
      await tester.pumpAndSettle();

      expect(repository.selected, [1, 2]);
      expect(repository.currentDeckId, 2);
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('deck-row-2')))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('deck-row-1')))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isFalse,
      );
    },
  );

  testWidgets('failed selection does not block the next queued request', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'First'),
      const DeckPickerDeck(id: 2, name: 'Second'),
    ])..failingSelections.add(1);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-row-1')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('deck-row-2')));
    await tester.pumpAndSettle();

    expect(repository.selected, [2]);
    expect(repository.currentDeckId, 2);
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('deck-row-2')))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
  });

  testWidgets('new repository selections are independent of old pending work', (
    tester,
  ) async {
    final oldRepository = _DeckRepository([
      const DeckPickerDeck(id: 1, name: 'Old deck'),
    ])..pendingSelection = Completer<void>();
    await tester.pumpWidget(_app(oldRepository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-row-1')));
    await tester.pump();

    final newRepository = _DeckRepository([
      const DeckPickerDeck(id: 2, name: 'New deck'),
    ]);
    await tester.pumpWidget(_app(newRepository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-row-2')));
    await tester.pumpAndSettle();

    expect(newRepository.selected, [2]);
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('deck-row-2')))
          .getSemanticsData()
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    oldRepository.pendingSelection!.complete();
    await tester.pumpAndSettle();
    expect(newRepository.currentDeckId, 2);
  });

  testWidgets('deeply nested rows fit a narrow viewport', (tester) async {
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var deepest = const DeckPickerDeck(
      id: 8,
      name: 'Root::Child::Child::Child::Child::Child::Child::Leaf',
      newCount: 1,
      learningCount: 2,
      reviewCount: 3,
    );
    for (var id = 7; id >= 1; id--) {
      deepest = DeckPickerDeck(
        id: id,
        name: 'Root${List.filled(id, "::Child").join()}',
        newCount: 1,
        learningCount: 2,
        reviewCount: 3,
        children: [deepest],
      );
    }
    await tester.pumpWidget(_app(_DeckRepository([deepest])));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -2400));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('deck-row-8')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'custom study submits selected state, count and tag for exact deck',
    (tester) async {
      final deckId = Int64.parseInt('9007199254740995');
      final repository = _DeckRepository([
        DeckPickerDeck(id: 8, exactId: deckId, name: 'Biology'),
      ]);
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More actions for Biology'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Custom study'),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Custom study'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Study by card state or tag'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '25');
      await tester.tap(find.bySemanticsLabel('Include exam'));
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(repository.customStudyDecks, [deckId, deckId]);
      expect(
        repository.customStudyRequests.single.state,
        CustomStudyCardState.NewCardsOnly,
      );
      expect(repository.customStudyRequests.single.cardLimit, 25);
      expect(repository.customStudyRequests.single.includedTags, ['exam']);
      expect(await SharedPreferencesAsync().getInt('amountOfCards'), 25);
    },
  );

  testWidgets('custom study state and exact deck survive app restoration', (
    tester,
  ) async {
    final deckId = Int64.parseInt('9007199254740995');
    final repository = _DeckRepository([
      DeckPickerDeck(id: 8, exactId: deckId, name: 'Biology'),
    ]);
    await tester.pumpWidget(_app(repository, restorationScopeId: 'test'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Biology'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Custom study'),
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Custom study'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Study by card state or tag'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byType(DropdownButtonFormField<CustomStudyCardState>),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('All review cards in random order').last);
    await tester.pumpAndSettle();

    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<DropdownButtonFormField<CustomStudyCardState>>(
            find.byType(DropdownButtonFormField<CustomStudyCardState>),
          )
          .initialValue,
      CustomStudyCardState.ReviewCardsRandom,
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    expect(repository.customStudyDecks.last, deckId);
    expect(
      repository.customStudyRequests.single.state,
      CustomStudyCardState.ReviewCardsRandom,
    );
  });

  testWidgets('today limit extensions use signed int32 deltas for exact deck', (
    tester,
  ) async {
    final deckId = Int64.parseInt('9007199254740995');
    final repository = _DeckRepository([
      DeckPickerDeck(id: 8, exactId: deckId, name: 'Biology'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    Future<void> openExtendChoice(String title) async {
      await tester.tap(find.byTooltip('More actions for Biology'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Custom study'),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Custom study'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    await openExtendChoice("Increase today's new card limit");
    expect(find.text('Available new cards: 2 (1 in subdecks)'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('custom-study-limit-delta')),
      '2147483648',
    );
    await tester.pump();
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'OK'))
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.byKey(const ValueKey('custom-study-limit-delta')),
      '2147483647',
    );
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(repository.customStudyLimitRequests.single.$1, deckId);
    expect(
      repository.customStudyLimitRequests.single.$2.kind,
      CustomStudyLimitKind.newCards,
    );
    expect(repository.customStudyLimitRequests.single.$2.delta, 2147483647);

    await openExtendChoice("Increase today's review card limit");
    expect(find.text('Available review cards: 5'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('custom-study-limit-delta')),
      '-2147483648',
    );
    await tester.pump();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(repository.customStudyLimitRequests.last.$1, deckId);
    expect(
      repository.customStudyLimitRequests.last.$2.kind,
      CustomStudyLimitKind.reviewCards,
    );
    expect(repository.customStudyLimitRequests.last.$2.delta, -2147483648);
  });

  testWidgets(
    'Review Ahead disables Create until the selected period matches',
    (tester) async {
      final deckId = Int64.parseInt('9007199254740995');
      final repository = _DeckRepository([
        DeckPickerDeck(id: 8, exactId: deckId, name: 'Biology'),
      ])..reviewAheadMatches = false;
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More actions for Biology'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Custom study'),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Custom study'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review ahead'));
      await tester.pumpAndSettle();
      await tester.pumpAndSettle();

      final create = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Create'),
      );
      expect(create.onPressed, isNull);
      expect(
        find.text('No cards matched the criteria you provided.'),
        findsOneWidget,
      );

      repository.reviewAheadMatches = true;
      await tester.enterText(find.byType(TextField).last, '3');
      await tester.pumpAndSettle();
      final enabled = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Create'),
      );
      expect(enabled.onPressed, isNotNull);
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(repository.reviewAheadRequests, [(deckId, 3)]);
      expect(await SharedPreferencesAsync().getInt('aheadDays'), 3);
    },
  );

  testWidgets('forgotten card custom study creates the selected day window', (
    tester,
  ) async {
    final deckId = Int64.parseInt('9007199254740995');
    final repository = _DeckRepository([
      DeckPickerDeck(id: 8, exactId: deckId, name: 'Biology'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Biology'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Custom study'),
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Custom study'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Review forgotten cards'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.text('Days to look back'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '07');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(repository.forgottenCardsRequests, [(deckId, 7)]);
    expect(await SharedPreferencesAsync().getInt('forgottenDays'), 7);
  });

  testWidgets('preview new cards creates the selected day window', (
    tester,
  ) async {
    final deckId = Int64.parseInt('9007199254740995');
    final repository = _DeckRepository([
      DeckPickerDeck(id: 8, exactId: deckId, name: 'Biology'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Biology'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Custom study'),
      160,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Custom study'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview new cards'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.text('Days since added'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '7');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(repository.previewNewCardsRequests, [(deckId, 7)]);
    expect(await SharedPreferencesAsync().getInt('previewDays'), 7);
  });

  testWidgets('deck action menu forwards its source action and deck ID', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(
        id: 8,
        name: 'Biology',
        newCount: 1,
        learningCount: 2,
        reviewCount: 3,
      ),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Biology'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse cards'));
    await tester.pumpAndSettle();
    expect(repository.actions, [(DeckPickerAction.browseCards, Int64(8))]);
  });

  testWidgets(
    'empty filtered deck action preserves ID and reloads deck state',
    (tester) async {
      final filtered = DeckPickerDeck(
        id: 42,
        exactId: Int64.parseInt('9007199254740995'),
        name: 'Filtered',
        filtered: true,
        reviewCount: 3,
      );
      final repository = _DeckRepository([
        const DeckPickerDeck(id: 8, name: 'Ordinary'),
        filtered,
      ]);
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More actions for Ordinary'));
      await tester.pumpAndSettle();
      expect(find.text('Empty filtered deck'), findsNothing);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More actions for Filtered'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Empty filtered deck'));
      await tester.pumpAndSettle();

      expect(repository.emptyFilteredExact, [
        Int64.parseInt('9007199254740995'),
      ]);
      expect(repository.loadCalls, 2);
      expect(find.text('Undo empty filtered deck'), findsOneWidget);
      await tester.tap(find.text('Undo empty filtered deck'));
      await tester.pumpAndSettle();
      expect(find.text('Redo empty filtered deck'), findsOneWidget);
      await tester.tap(find.text('Redo empty filtered deck'));
      await tester.pumpAndSettle();
      expect(find.text('Undo empty filtered deck'), findsOneWidget);
    },
  );

  testWidgets('rename dialog validates names and refreshes after success', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 8, name: 'Biology'),
      const DeckPickerDeck(id: 9, name: 'Chemistry'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Biology'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename deck'));
    await tester.pumpAndSettle();

    final field = find.byKey(const ValueKey('rename-deck-name'));
    final input = find.descendant(of: field, matching: find.byType(TextField));
    expect(tester.widget<TextField>(input).controller!.text, 'Biology');
    expect(find.text('A deck with this name already exists'), findsNothing);
    final renameButton = find.widgetWithText(FilledButton, 'Rename');

    await tester.enterText(input, '');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(renameButton).onPressed, isNull);
    expect(find.text('A deck with this name already exists'), findsNothing);
    await tester.enterText(input, 'Chemistry');
    await tester.pumpAndSettle();
    expect(find.text('A deck with this name already exists'), findsOneWidget);
    expect(tester.widget<FilledButton>(renameButton).onPressed, isNull);

    await tester.enterText(input, 'Biology::Genetics');
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(renameButton).onPressed, isNotNull);
    await tester.tap(renameButton);
    await tester.pumpAndSettle();

    expect(repository.renamedNames, ['Biology::Genetics']);
    expect(repository.loadCalls, 2);
    expect(repository.decks.first.name, 'Biology::Genetics');
    expect(find.text('Undo rename deck'), findsOneWidget);
  });

  testWidgets('canceling rename makes no repository call', (tester) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 8, name: 'Biology'),
    ]);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Biology'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename deck'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.renamedNames, isEmpty);
    expect(repository.loadCalls, 1);
  });

  testWidgets('rename reloads after a committed write reports a flush error', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 8, name: 'Biology'),
    ])..failRenameAfterUpdate = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Biology'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename deck'));
    await tester.pumpAndSettle();
    final input = find.descendant(
      of: find.byKey(const ValueKey('rename-deck-name')),
      matching: find.byType(TextField),
    );
    await tester.enterText(input, 'Biology renamed');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Rename'));
    await tester.pumpAndSettle();

    expect(repository.decks.first.name, 'Biology renamed');
    expect(repository.loadCalls, 2);
    expect(find.text('Deck action could not be completed'), findsOneWidget);
  });

  testWidgets('browsing selects the deck before opening the Browser route', (
    tester,
  ) async {
    final repository = _DeckRepository([
      const DeckPickerDeck(id: 8, name: 'Biology'),
    ]);
    final browsed = <Int64>[];
    await tester.pumpWidget(_app(repository, onBrowseCards: browsed.add));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Biology'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse cards'));
    await tester.pumpAndSettle();

    expect(repository.selected, [8]);
    expect(repository.selectedExact, [Int64(8)]);
    expect(repository.actions, isEmpty);
    expect(browsed, [Int64(8)]);
  });

  testWidgets('browsing preserves an exact wide deck ID through navigation', (
    tester,
  ) async {
    const placeholderId = 8;
    final exactId = Int64(9007199254740995);
    final repository = _DeckRepository([
      DeckPickerDeck(id: placeholderId, exactId: exactId, name: 'Wide'),
    ]);
    final browsed = <Int64>[];
    await tester.pumpWidget(_app(repository, onBrowseCards: browsed.add));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Wide'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Browse cards'));
    await tester.pumpAndSettle();

    expect(repository.selected, [placeholderId]);
    expect(repository.selectedExact, [exactId]);
    expect(browsed, [exactId]);
  });

  testWidgets('review reminder action routes the exact deck ID to the host', (
    tester,
  ) async {
    final exactId = Int64(9007199254740995);
    final repository = _DeckRepository([
      DeckPickerDeck(id: 8, exactId: exactId, name: 'Wide'),
    ])..scheduleRemindersEnabled = true;
    final requests = <BigInt>[];
    await tester.pumpWidget(
      _app(repository, onScheduleReminders: requests.add),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More actions for Wide'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Schedule review reminders'),
      120,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Schedule review reminders'));
    await tester.pumpAndSettle();

    expect(requests, [BigInt.parse(exactId.toString())]);
    expect(repository.actions, isEmpty);
  });

  testWidgets('narrow viewport golden', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(
        _DeckRepository([
          const DeckPickerDeck(
            id: 1,
            name: 'Languages',
            newCount: 2,
            learningCount: 3,
            reviewCount: 4,
            children: [
              DeckPickerDeck(
                id: 2,
                name: 'Languages::Spanish',
                newCount: 1,
                learningCount: 0,
                reviewCount: 5,
              ),
            ],
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(DeckPickerScreen),
      matchesGoldenFile('goldens/deck_picker_narrow.png'),
    );
  });

  testWidgets('wide viewport golden', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      _app(
        _DeckRepository([
          const DeckPickerDeck(
            id: 1,
            name: 'Languages',
            newCount: 2,
            learningCount: 3,
            reviewCount: 4,
            children: [
              DeckPickerDeck(
                id: 2,
                name: 'Languages::Spanish',
                newCount: 1,
                learningCount: 0,
                reviewCount: 5,
              ),
            ],
          ),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(DeckPickerScreen),
      matchesGoldenFile('goldens/deck_picker_wide.png'),
    );
  });
}

Widget _app(
  DeckPickerRepository repository, {
  ValueChanged<Int64>? onBrowseCards,
  ValueChanged<BigInt>? onScheduleReminders,
  VoidCallback? onOpenPreferences,
  String? restorationScopeId,
  TextExportDelivery? exportDelivery,
  ImportFilePicker? importFilePicker,
  DeckShortcutHost? shortcutHost,
  Locale? locale,
  VoidCallback? onClose,
  int addNoteGeneration = 0,
  String? initialDeckOptionsId,
  int deckOptionsLaunchGeneration = 0,
  bool largeText = false,
}) => MaterialApp(
  locale: locale ?? const Locale('en'),
  restorationScopeId: restorationScopeId,
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: largeText
      ? (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        )
      : null,
  home: DeckPickerScreen(
    repository: repository,
    onClose: onClose,
    addNoteGeneration: addNoteGeneration,
    initialDeckOptionsId: initialDeckOptionsId,
    deckOptionsLaunchGeneration: deckOptionsLaunchGeneration,
    shortcutHost: shortcutHost,
    onBrowseCards: onBrowseCards,
    onScheduleReminders: onScheduleReminders,
    onOpenPreferences: onOpenPreferences,
    exportDelivery: exportDelivery ?? const PlatformTextExportDelivery(),
    importFilePicker: importFilePicker ?? const _CancelImportFilePicker(),
  ),
);

Future<void> _openDeckActions(WidgetTester tester, String deckName) async {
  final shortName = deckName.split('::').last;
  await tester.tap(find.byTooltip('More actions for $shortName'));
  await tester.pumpAndSettle();
  await tester.drag(find.byType(ListView).last, const Offset(0, -600));
  await tester.pumpAndSettle();
}

Future<void> _openImportAction(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('deck-picker-add')));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Import'));
  await tester.pumpAndSettle();
}

final class _FakeImportFilePicker implements ImportFilePicker {
  _FakeImportFilePicker(this.files);

  final List<ImportFile?> files;
  @override
  Future<ImportFile?> pickImportFile() async => files.removeAt(0);
}

final class _CancelImportFilePicker implements ImportFilePicker {
  const _CancelImportFilePicker();

  @override
  Future<ImportFile?> pickImportFile() async => null;
}

final class _FakeDeckShortcutHost implements DeckShortcutHost {
  _FakeDeckShortcutHost({
    bool isSupported = false,
    this.result = const DeckShortcutPinResult(DeckShortcutPinStatus.requested),
    this.supportError,
    this.supportProbeResults,
  }) : _supports = isSupported;

  bool _supports;
  final Object? supportError;
  final List<Completer<bool>>? supportProbeResults;
  DeckShortcutPinResult result;
  final List<(ShortcutData, bool)> requests = [];

  @override
  Future<bool> get isSupported async {
    if (supportError case final error?) throw error;
    final probes = supportProbeResults;
    if (probes != null && probes.isNotEmpty) return probes.removeAt(0).future;
    return _supports;
  }

  @override
  Future<DeckShortcutPinResult> requestPin(
    ShortcutData shortcut, {
    required bool isNormalDeck,
  }) async {
    requests.add((shortcut, isNormalDeck));
    return result;
  }

  @override
  void setOnReviewDeckLaunch(
    void Function(ReviewDeckExternalLaunch destination)? callback,
  ) {}

  @override
  Future<ReviewDeckExternalLaunch?> takePendingReviewDeckLaunch() async => null;
}

final class _RecordingExportDelivery implements TextExportDelivery {
  TextExportArtifact? saved;

  @override
  Future<bool> save(TextExportArtifact artifact) async {
    saved = artifact;
    return true;
  }

  @override
  Future<bool> share(TextExportArtifact artifact) async => true;
}

final class _BasicDeckRepository
    implements DeckPickerRepository, StatisticsMediaProvider {
  _BasicDeckRepository(this.deck, {this.isCoreStatisticsAvailable = true});

  final DeckPickerDeck deck;
  @override
  final bool isCoreStatisticsAvailable;
  @override
  bool get isLocalStatisticsAvailable => isCoreStatisticsAvailable;
  @override
  bool get canModifyMedia => isCoreStatisticsAvailable;
  final List<(DeckPickerAction, Int64)> actions = [];

  @override
  int? get currentDeckId => null;
  @override
  bool get scheduleRemindersEnabled => false;
  @override
  FilteredDeckOptions get newFilteredDeckOptions => const FilteredDeckOptions();
  @override
  List<FilteredDeckOrderOption> get filteredDeckOrderOptions => const [];
  @override
  Future<List<DeckPickerDeck>> loadDecks() async => [deck];
  @override
  Future<void> selectDeck(int deckId) async {}
  @override
  Future<void> study(int deckId) async {}
  @override
  Future<void> toggleDeckExpand(int deckId) async {}
  @override
  Future<void> performAction(DeckPickerAction action, Int64 deckId) async =>
      actions.add((action, deckId));
  @override
  Future<void> createDeck(String name) async {}
  @override
  Future<void> createSharedDeck() async {}
  @override
  Future<void> buildFilteredDeck(FilteredDeckRequest request) async {}
  @override
  Future<GraphsResponse> loadStatisticsReport({
    String search = '',
    int days = 31,
  }) async => GraphsResponse();
  @override
  Future<GraphPreferences> loadGraphPreferences() async => GraphPreferences();
  @override
  Future<void> saveGraphPreferences(GraphPreferences preferences) async {}
  @override
  Future<MediaCheckResponse> checkMedia() async => const MediaCheckResponse(
    missing: [],
    unused: [],
    missingMediaNotes: [],
    haveTrash: false,
    report: '',
  );
  @override
  Future<void> trashUnusedMedia(List<String> filenames) async {}
  @override
  Future<int> tagMissingMediaNotes(
    List<int> noteIds, {
    required String tag,
  }) async => noteIds.length;
  @override
  Future<void> emptyMediaTrash() async {}
  @override
  Future<void> restoreMediaTrash() async {}
}

class _SyncDeckRepository extends _DeckRepository
    implements
        DeckPickerSyncAccountProvider,
        DeckPickerPersistedAuthProvider,
        DeckPickerMediaSyncProvider {
  _SyncDeckRepository(super.decks);

  int loginCalls = 0;
  bool syncAvailable = true;
  int syncCalls = 0;
  int fullTransferCalls = 0;
  int? lastServerUsn;
  Completer<void>? pendingSave;
  bool failAuthSave = false;
  int statusCalls = 0;
  bool failStatus = false;
  sync_proto.SyncAuth? savedAuth;
  Future<sync_proto.SyncCollectionResponse>? pendingSync;
  List<sync_proto.MediaSyncStatusResponse> mediaStatuses = [
    sync_proto.MediaSyncStatusResponse(),
  ];
  bool failMediaRead = false;
  Completer<void>? mediaAbort;
  int mediaStatusCalls = 0;
  int abortSyncCalls = 0;
  int abortMediaSyncCalls = 0;
  bool finishMediaStatusAfterAbort = false;
  sync_proto.SyncCollectionResponse_ChangesRequired changesRequired =
      sync_proto.SyncCollectionResponse_ChangesRequired.FULL_SYNC;
  String? lastUsername;
  String? lastPassword;

  @override
  bool get canSync => syncAvailable;

  @override
  Future<sync_proto.SyncAuth> login({
    required String username,
    required String password,
  }) async {
    loginCalls++;
    lastUsername = username;
    lastPassword = password;
    return sync_proto.SyncAuth(hkey: 'test-key');
  }

  @override
  Future<sync_proto.SyncStatusResponse> status(sync_proto.SyncAuth auth) async {
    statusCalls++;
    if (failStatus) throw StateError('saved auth was rejected');
    return sync_proto.SyncStatusResponse(
      required: sync_proto.SyncStatusResponse_Required.FULL_SYNC,
    );
  }

  @override
  Future<sync_proto.SyncCollectionResponse> syncCollection(
    sync_proto.SyncAuth auth,
  ) {
    syncCalls++;
    final pending = pendingSync;
    if (pending != null) return pending;
    return Future.value(
      sync_proto.SyncCollectionResponse(
        required: changesRequired,
        serverMediaUsn: 23,
      ),
    );
  }

  @override
  Future<void> abortSync() async => abortSyncCalls++;

  @override
  Future<sync_proto.MediaSyncStatusResponse> mediaSyncStatus() async {
    if (failMediaRead) throw StateError('status unavailable');
    final index = mediaStatusCalls++;
    if (finishMediaStatusAfterAbort && abortMediaSyncCalls > 0) {
      return sync_proto.MediaSyncStatusResponse();
    }
    return mediaStatuses[index < mediaStatuses.length
        ? index
        : mediaStatuses.length - 1];
  }

  @override
  Future<void> abortMediaSync() async {
    abortMediaSyncCalls++;
    await mediaAbort?.future;
  }

  @override
  Future<void> fullUploadOrDownload(
    sync_proto.SyncAuth auth, {
    required bool upload,
    int? serverUsn,
  }) async {
    fullTransferCalls++;
    lastServerUsn = serverUsn;
  }

  Completer<void>? savedRead;
  int savedReads = 0;
  @override
  Future<sync_proto.SyncAuth?> loadSavedAuth() async {
    savedReads++;
    await savedRead?.future;
    return savedAuth;
  }

  @override
  Future<void> saveAuth(sync_proto.SyncAuth auth) async {
    if (pendingSave != null) await pendingSave!.future;
    if (failAuthSave) throw StateError('secure storage unavailable');
    savedAuth = auth;
  }

  @override
  Future<void> clearSavedAuth() async => savedAuth = null;
}

final class _SyncDatabaseCheckDeckRepository extends _SyncDeckRepository
    implements DeckPickerDatabaseCheckProvider {
  _SyncDatabaseCheckDeckRepository(super.decks);

  @override
  Future<DatabaseCheckResult> checkDatabase({
    required void Function(DatabaseCheckProgress progress) onProgress,
  }) async => _databaseCheckResult();
}

final class _DelayedLocalCsvRepository extends _DeckRepository
    implements DeckPickerLocalCsvImportProvider {
  _DelayedLocalCsvRepository(super.decks) {
    canImportFiles = true;
  }

  final pending = <import_proto.CsvMetadata_Delimiter,
      Completer<DeckPickerCsvPreview>>{};
  import_proto.CsvMetadata? submitted;

  @override
  bool get usesLocalCsv => true;

  DeckPickerCsvPreview receipt(
    import_proto.CsvMetadata_Delimiter delimiter,
    String marker, {
    int? invalidRow,
  }) => (
    metadata: import_proto.CsvMetadata(
      delimiter: delimiter,
      columnLabels: ['@notetype', marker],
      deckId: Int64.ONE,
      globalNotetype: import_proto.CsvMetadata_MappedNotetype(
        id: Int64.ONE,
        fieldColumns: [2],
      ),
    ),
    rowIssue: invalidRow == null
        ? null
        : CsvDestinationError(invalidRow, 'Unknown fixture note type'),
  );

  @override
  Future<String?> importLocalCsvWithPreview(
    ImportFile file, {
    required DeckPickerLocalCsvConfigure configure,
    void Function(ImportProgress progress)? onProgress,
  }) async {
    submitted = await configure(
      receipt(import_proto.CsvMetadata_Delimiter.COMMA, 'initial query'),
      refreshPreview: (delimiter) =>
          (pending[delimiter] = Completer<DeckPickerCsvPreview>()).future,
    );
    return submitted == null ? null : '1 new, 0 updated';
  }
}

class _PresetAssociationTestRepository extends _DeckRepository
    implements DeckPickerPresetAssociationProvider {
  _PresetAssociationTestRepository()
    : super([const DeckPickerDeck(id: 42, name: 'Preset test')]);
  final presetId = Int64.parseInt('9007199254740995');
  bool current = true;
  bool available = true;
  int associationLoads = 0;

  @override
  Future<DeckOptionsValues> loadDeckOptions(DeckPickerDeck deck) async {
    final source = await super.loadDeckOptions(deck);
    return DeckOptionsValues(
      presetId: presetId,
      newPerDay: source.newPerDay,
      reviewsPerDay: source.reviewsPerDay,
      autoAdvance: source.autoAdvance,
    );
  }

  @override
  DeckPresetAssociationSource capturePresetAssociation(
    DeckPickerDeck deck, {
    required String? visibleProfileId,
  }) => DeckPresetAssociationSource(
    isCurrent: () => current,
    available: available,
    changes: const Stream<Object>.empty(),
    load: () async {
      associationLoads++;
      if (associationLoads == 1) throw StateError('Controlled read failure');
      return DeckPresetAssociation(
        presetId: presetId,
        presetName: 'Retry preset',
        selectedDeckId: Int64(42),
        decks: associationLoads == 2
            ? []
            : [(id: Int64(42), name: 'Preset test')],
      );
    },
  );
}

class _DeckRepository
    implements
        DeckPickerRepository,
        DeckPickerImportProvider,
        DeckPickerImportTargetProvider,
        DeckPickerPackageImportProvider,
        DeckPickerCollectionPackageImportProvider,
        DeckPickerCsvImportProvider,
        DeckPickerNewNotePortProvider,
        DeckPickerExactBrowseDeckProvider,
        DeckPickerExportDeckProvider,
        DeckPickerCreateSubdeckProvider,
        DeckPickerRenameProvider,
        DeckPickerDeleteProvider,
        DeckPickerUnburyProvider,
        DeckPickerEmptyFilteredDeckProvider,
        DeckPickerDescriptionProvider,
        DeckPickerCustomStudyProvider,
        DeckPickerReviewAheadProvider,
        DeckPickerForgottenCardsProvider,
        DeckPickerPreviewNewCardsProvider,
        DeckPickerExtendLimitsProvider,
        DeckPickerOptionsProvider,
        DeckPickerCurrentPresetFsrsParametersProvider,
        DeckPickerFsrsHealthCheckProvider,
        DeckPickerFsrsOptimizationProvider,
        DeckPickerCollectionUndoProvider {
  _DeckRepository(this.decks);
  Object importRuntimeTarget = Object();
  @override
  bool Function() captureImportTarget() {
    final target = importRuntimeTarget;
    return () => identical(importRuntimeTarget, target);
  }

  @override
  bool canImportFiles = false;
  @override
  bool canImportPackages = false;
  @override
  bool canImportCollectionPackages = false;
  final importedFiles = <String>[];
  final importedApkgScheduling = <bool>[];
  final importedBytes = <List<int>>[];
  import_proto.CsvMetadata? configuredCsvMetadata;
  int failImportCount = 0;
  Object? importError;
  Object? csvImportError;
  final List<DeckPickerExportDeckRequest> exportRequests = [];
  Object? exportError;
  NewNoteEditorPort? editorPort;
  @override
  bool scheduleRemindersEnabled = false;
  @override
  int? currentDeckId;
  @override
  FilteredDeckOptions newFilteredDeckOptions = const FilteredDeckOptions(
    cardOptions: ['Host order A', 'Host order B', 'Host order C'],
  );
  List<int> filteredOrderNumbers = [0, 1, 2];
  @override
  List<FilteredDeckOrderOption> get filteredDeckOrderOptions => [
    for (
      var index = 0;
      index < newFilteredDeckOptions.cardOptions.length &&
          index < filteredOrderNumbers.length;
      index++
    )
      FilteredDeckOrderOption(
        orderNumber: filteredOrderNumbers[index],
        label: newFilteredDeckOptions.cardOptions[index],
      ),
  ];
  final List<DeckPickerDeck> decks;
  int loadCalls = 0;
  bool pendingLoad = false;
  bool failLoad = false;
  bool failRenameAfterUpdate = false;
  bool noOpCreateDeck = false;
  bool customCreateDeck = false;
  String? customCreateDeckOperationLabel;
  bool failDelete = false;
  bool failUnbury = false;
  bool failDescriptionLoad = false;
  bool failDescriptionSave = false;
  String description = '';
  bool markdownDescription = false;
  final descriptionLoads = <Int64>[];
  final savedDescriptionIds = <Int64>[];
  final emptyFilteredExact = <Int64>[];
  bool deferSelectionState = false;
  final failingSelections = <int>{};
  Completer<void>? pendingSelection;
  Completer<List<DeckPickerDeck>>? _pending;
  Completer<List<DeckPickerDeck>>? _failure;
  final pendingSelections = <int, Completer<void>>{};
  final studied = <int>[];
  final selected = <int>[];
  final selectedExact = <Int64>[];
  int currentDeckNewNoteRequests = 0;
  Int64? currentDeckNewNoteDeckId;
  final actions = <(DeckPickerAction, Int64)>[];
  final createdSubdecks = <(Int64, String)>[];
  bool failNextSubdeck = false;
  final renamedNames = <String>[];
  final filteredRequests = <FilteredDeckRequest>[];
  final customStudyDecks = <Int64>[];
  final customStudyRequests = <CustomStudyTagsRequest>[];
  bool reviewAheadMatches = true;
  final reviewAheadRequests = <(Int64, int)>[];
  bool forgottenCardsMatch = true;
  final forgottenCardsRequests = <(Int64, int)>[];
  final previewNewCardsRequests = <(Int64, int)>[];
  Completer<DeckPickerDeletionResult>? pendingDelete;
  Completer<DeckPickerUnburyResult>? pendingUnbury;
  final deletedExact = <Int64>[];
  final unburiedExact = <Int64>[];
  DeckPickerDeck? _deletedDeck;
  @override
  bool canUndoCollectionOperation = false;
  @override
  bool canRedoCollectionOperation = false;
  @override
  String? collectionUndoLabel;
  @override
  String? collectionRedoLabel;
  @override
  int collectionUndoGeneration = 0;
  @override
  bool collectionUndoHasEntryAtCurrentGeneration = true;
  @override
  bool collectionUndoIsCustom = false;
  @override
  bool collectionRedoIsCustom = false;
  bool advanceUndoGenerationAfterDelete = false;
  int undoCalls = 0;
  final dailyLimitLoads = <Int64>[];
  final dailyLimitSaves = <(Int64, int, int)>[];
  final timerOptionSaves = <(Int64, int, bool, bool)>[];
  bool fsrsOptimizationAvailable = false;
  String cardStateCustomizer = '';
  @override
  bool fsrsHealthCheckEnabled = true;
  final savedFsrsHealthCheckValues = <bool>[];
  bool failFsrsOptimizationAfterCommit = false;
  final fsrsOptimizationDeckIds = <Int64>[];
  int fsrsOptimizationCalls = 0;
  final fsrsSaveOptimizeDeckIds = <Int64>[];
  final fsrsSaveOptimizeTimerOptions = <(int, bool, bool)>[];
  final fsrsSaveOptimizeNewLimits = <int>[];
  final fsrsSaveOptimizeEasyDays = <List<double>?>[];
  final fsrsSaveOptimizeGatherPriorities = <int?>[];
  final fsrsSaveOptimizeSortOrders = <int?>[];
  final fsrsSaveOptimizeNewMixes = <int?>[];
  final fsrsSaveOptimizeInterdayMixes = <int?>[];
  final fsrsSaveOptimizeReviewOrders = <int?>[];
  final fsrsSaveOptimizeGraduatingGood = <int?>[];
  final fsrsSaveOptimizeGraduatingEasy = <int?>[];
  final fsrsSaveOptimizeBuryNew = <bool?>[];
  final fsrsSaveOptimizeBuryReviews = <bool?>[];
  final fsrsSaveOptimizeBuryInterdayLearning = <bool?>[];
  final fsrsSaveOptimizeRelearnSteps = <List<double>?>[];
  final fsrsSaveOptimizeMinimumLapseInterval = <int?>[];
  final fsrsSaveOptimizeLeechThreshold = <int?>[];
  int newLimit = 34;
  int reviewLimit = 187;
  bool fsrsEnabled = false;
  double historicalRetention = 0.9;
  final historicalRetentionSaves = <double?>[];
  final cardStateCustomizerSaves = <String?>[];
  final fsrsSaveOptimizeHistoricalRetention = <double?>[];

  @override
  bool get currentPresetFsrsHealthCheckEnabled => fsrsHealthCheckEnabled;

  @override
  bool canComputeCurrentPresetFsrsParameters(DeckPickerDeck deck) =>
      fsrsOptimizationAvailable && !deck.filtered && deck.exactId != null;

  @override
  Future<FsrsCurrentPresetParametersResult>
  computeCurrentPresetFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) => throw UnsupportedError(
    'Current-preset compute is not part of this test.',
  );

  @override
  Future<void> saveFsrsHealthCheckEnabled(bool enabled) async {
    fsrsHealthCheckEnabled = enabled;
    savedFsrsHealthCheckValues.add(enabled);
  }

  @override
  bool canOptimizeFsrsParameters(DeckPickerDeck deck) =>
      fsrsOptimizationAvailable && !deck.filtered && deck.exactId != null;

  @override
  Future<void> optimizeFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) async {
    fsrsOptimizationCalls++;
    fsrsOptimizationDeckIds.add(deck.exactId ?? Int64(deck.id));
    onProgress(
      FsrsTrainingProgress(
        splits: [
          FsrsTrainingSplitProgress(
            epoch: 1,
            epochTotal: 1,
            itemsProcessed: 1,
            itemsTotal: 2,
          ),
        ],
        finished: false,
      ),
    );
    if (shouldAbort()) return;
    canUndoCollectionOperation = true;
    canRedoCollectionOperation = false;
    collectionUndoLabel = 'Optimize FSRS parameters';
    collectionUndoIsCustom = true;
    collectionUndoGeneration++;
    if (failFsrsOptimizationAfterCommit) {
      throw StateError('collection flush failed');
    }
  }

  final customStudyLimitRequests = <(Int64, CustomStudyLimitRequest)>[];
  @override
  Future<CustomStudyLimitDefaults> customStudyLimitDefaults(
    DeckPickerDeck deck,
  ) async => const CustomStudyLimitDefaults(
    extendNew: 3,
    extendReview: 4,
    availableNew: 2,
    availableReview: 5,
    availableNewInChildren: 1,
    availableReviewInChildren: 0,
  );
  @override
  Future<void> extendTodayLimits(
    DeckPickerDeck deck,
    CustomStudyLimitRequest request,
  ) async =>
      customStudyLimitRequests.add((deck.exactId ?? Int64(deck.id), request));

  @override
  Future<NewNoteEditorPort> selectDeckAndCreateNewNotePort(
    DeckPickerDeck deck,
  ) async {
    selected.add(deck.id);
    currentDeckId = deck.id;
    selectedExact.add(deck.exactId ?? Int64(deck.id));
    return editorPort!;
  }

  @override
  Future<NewNoteEditorPort> createNewNotePortForCurrentDeck({
    Int64? selectedDeckId,
  }) async {
    currentDeckNewNoteRequests++;
    currentDeckNewNoteDeckId = selectedDeckId;
    if (selectedDeckId != null) selectedExact.add(selectedDeckId);
    return editorPort!;
  }

  @override
  Future<void> selectDeckForBrowse(DeckPickerDeck deck) async {
    selected.add(deck.id);
    selectedExact.add(deck.exactId ?? Int64(deck.id));
  }

  @override
  bool isSubdeckNameAvailable(DeckPickerDeck parent, String name) =>
      name.isNotEmpty && name.replaceAll('"', '').isNotEmpty;

  @override
  Future<void> createSubdeck(DeckPickerDeck parent, String name) async {
    if (failNextSubdeck) {
      failNextSubdeck = false;
      throw StateError('subdeck creation failed');
    }
    createdSubdecks.add((parent.exactId ?? Int64(parent.id), name));
  }

  @override
  Future<List<DeckPickerDeck>> loadDecks() {
    loadCalls++;
    if (pendingLoad) {
      return (_pending = Completer<List<DeckPickerDeck>>()).future;
    }
    if (failLoad) return (_failure = Completer<List<DeckPickerDeck>>()).future;
    return Future.value(decks);
  }

  void completeLoad(List<DeckPickerDeck> result) {
    pendingLoad = false;
    _pending?.complete(result);
  }

  void completeFailure() => _failure!.completeError(StateError('load failed'));

  @override
  Future<void> selectDeck(int deckId) async {
    if (!deferSelectionState) currentDeckId = deckId;
    await pendingSelection?.future;
    await pendingSelections[deckId]?.future;
    if (failingSelections.contains(deckId)) {
      throw StateError('selection failed');
    }
    selected.add(deckId);
    if (deferSelectionState) currentDeckId = deckId;
  }

  @override
  Future<void> study(int deckId) async => studied.add(deckId);
  @override
  Future<void> toggleDeckExpand(int deckId) async {}
  @override
  Future<TextExportArtifact> exportDeck(
    DeckPickerExportDeckRequest request,
  ) async {
    exportRequests.add(request);
    final error = exportError;
    if (error != null) throw error;
    return TextExportArtifact(
      fileName: request.format == DeckPickerExportFormat.cards
          ? 'cards.txt'
          : 'notes.txt',
      text: 'export',
      bytes: Uint8List.fromList(utf8.encode('export')),
    );
  }

  @override
  Future<String> importFile(
    ImportFile file, {
    void Function(ImportProgress progress)? onProgress,
  }) async {
    importedFiles.add(file.name);
    if (file.name.endsWith('.apkg')) {
      importedApkgScheduling.add(file.withCoreApkgScheduling);
    }
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in file.openRead()) {
      bytes.add(chunk);
    }
    importedBytes.add(bytes.takeBytes());
    onProgress?.call(ImportProgress(completed: 1, total: 1));
    final importError = this.importError;
    if (importError != null) throw importError;
    if (failImportCount > 0) {
      failImportCount--;
      throw StateError('import failed');
    }
    return '1 note added';
  }

  @override
  Future<String?> importCsv(
    ImportFile file, {
    required Future<import_proto.CsvMetadata?> Function(
      import_proto.CsvMetadata metadata, {
      required Future<import_proto.CsvMetadata> Function(
        import_proto.CsvMetadata_Delimiter delimiter,
      )
      refreshPreview,
    })
    configure,
    void Function(ImportProgress progress)? onProgress,
  }) async {
    final approved = await configure(
      import_proto.CsvMetadata(
        delimiter: import_proto.CsvMetadata_Delimiter.COMMA,
        columnLabels: ['Front', 'Back'],
        deckId: Int64(1),
        globalNotetype: import_proto.CsvMetadata_MappedNotetype(
          id: Int64(1),
          fieldColumns: [1, 2],
        ),
      ),
      refreshPreview: (delimiter) async => import_proto.CsvMetadata(
        delimiter: delimiter,
        columnLabels: ['@deck', '@notetype', 'Front', 'Back', 'Extra'],
        deckId: Int64(1),
        globalNotetype: import_proto.CsvMetadata_MappedNotetype(
          id: Int64(2),
          fieldColumns: [3, 4, 5],
        ),
      ),
    );
    configuredCsvMetadata = approved;
    if (approved == null) return null;
    onProgress?.call(ImportProgress(completed: 1, total: 1));
    final error = csvImportError;
    if (error != null) throw error;
    return '1 note added';
  }

  @override
  Future<void> saveDeckOptionsAndOptimizeFsrsParametersForDeck(
    DeckPickerDeck deck, {
    required int newPerDay,
    required int reviewsPerDay,
    required DeckAutoAdvanceOptions autoAdvance,
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    String? cardStateCustomizer,
    double? desiredRetention,
    double? historicalRetention,
    bool updateDeckDesiredRetention = false,
    double? deckDesiredRetention,
    bool fsrsReschedule = false,
    bool? fsrsEnabled,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? newCardsIgnoreReviewLimit,
    bool? applyAllParentLimits,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    DeckConfig_Config_LeechAction? leechAction,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  }) async {
    fsrsSaveOptimizeDeckIds.add(deck.exactId ?? Int64(deck.id));
    fsrsSaveOptimizeTimerOptions.add((
      autoAdvance.timerOptions!.capAnswerTimeToSecs,
      autoAdvance.timerOptions!.showTimer,
      autoAdvance.timerOptions!.stopTimerOnAnswer,
    ));
    fsrsSaveOptimizeNewLimits.add(newPerDay);
    fsrsSaveOptimizeHistoricalRetention.add(historicalRetention);
    fsrsSaveOptimizeEasyDays.add(easyDaysPercentages);
    fsrsSaveOptimizeGatherPriorities.add(newCardGatherPriority);
    fsrsSaveOptimizeSortOrders.add(newCardSortOrder);
    fsrsSaveOptimizeNewMixes.add(newMix);
    fsrsSaveOptimizeInterdayMixes.add(interdayLearningMix);
    fsrsSaveOptimizeReviewOrders.add(reviewOrder);
    fsrsSaveOptimizeGraduatingGood.add(graduatingIntervalGood);
    fsrsSaveOptimizeGraduatingEasy.add(graduatingIntervalEasy);
    fsrsSaveOptimizeBuryNew.add(buryNew);
    fsrsSaveOptimizeBuryReviews.add(buryReviews);
    fsrsSaveOptimizeBuryInterdayLearning.add(buryInterdayLearning);
    fsrsSaveOptimizeRelearnSteps.add(relearnSteps);
    fsrsSaveOptimizeMinimumLapseInterval.add(minimumLapseInterval);
    fsrsSaveOptimizeLeechThreshold.add(leechThreshold);
  }

  @override
  Future<void> performAction(DeckPickerAction action, Int64 deckId) async =>
      actions.add((action, deckId));

  @override
  Future<DeckDescription> loadDescription(DeckPickerDeck deck) async {
    final id = deck.exactId ?? Int64(deck.id);
    descriptionLoads.add(id);
    if (failDescriptionLoad) throw StateError('description load failed');
    return DeckDescription(
      description: description,
      markdown: markdownDescription,
    );
  }

  @override
  Future<void> saveDescription(
    DeckPickerDeck deck, {
    required String description,
    required bool markdownDescription,
  }) async {
    savedDescriptionIds.add(deck.exactId ?? Int64(deck.id));
    if (failDescriptionSave) throw StateError('description save failed');
    this.description = description;
    this.markdownDescription = markdownDescription;
    canUndoCollectionOperation = true;
    canRedoCollectionOperation = false;
    collectionUndoLabel = 'changeDeckDescription';
    collectionRedoLabel = null;
    collectionUndoGeneration++;
  }

  @override
  Future<DeckOptionsValues> loadDeckOptions(DeckPickerDeck deck) async {
    dailyLimitLoads.add(deck.exactId ?? Int64(deck.id));
    return DeckOptionsValues(
      newPerDay: newLimit,
      reviewsPerDay: reviewLimit,
      autoAdvance: const DeckAutoAdvanceOptions(
        questionAction: QuestionAction.showAnswer,
        answerAction: AnswerAction.buryCard,
        secondsToShowQuestion: 0,
        secondsToShowAnswer: 0,
        waitForAudio: true,
        timerOptions: DeckTimerOptions(
          capAnswerTimeToSecs: 120,
          showTimer: false,
          stopTimerOnAnswer: true,
        ),
      ),
      capAnswerTimeToSecs: 120,
      showTimer: false,
      stopTimerOnAnswer: true,
      fsrsEnabled: fsrsEnabled,
      historicalRetention: historicalRetention,
      cardStateCustomizer: cardStateCustomizer,
    );
  }

  @override
  Future<void> saveDeckOptions(
    DeckPickerDeck deck, {
    required int newPerDay,
    required int reviewsPerDay,
    required DeckAutoAdvanceOptions autoAdvance,
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    String? cardStateCustomizer,
    double? desiredRetention,
    double? historicalRetention,
    bool updateDeckDesiredRetention = false,
    double? deckDesiredRetention,
    bool fsrsReschedule = false,
    bool? fsrsEnabled,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? newCardsIgnoreReviewLimit,
    bool? applyAllParentLimits,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    DeckConfig_Config_LeechAction? leechAction,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
  }) async {
    if (fsrsEnabled != null) this.fsrsEnabled = fsrsEnabled;
    cardStateCustomizerSaves.add(cardStateCustomizer);
    if (cardStateCustomizer != null) {
      this.cardStateCustomizer = cardStateCustomizer;
    }
    dailyLimitSaves.add((
      deck.exactId ?? Int64(deck.id),
      newPerDay,
      reviewsPerDay,
    ));
    historicalRetentionSaves.add(historicalRetention);
    if (historicalRetention != null) {
      this.historicalRetention = historicalRetention;
    }
    timerOptionSaves.add((
      deck.exactId ?? Int64(deck.id),
      autoAdvance.timerOptions!.capAnswerTimeToSecs,
      autoAdvance.timerOptions!.showTimer,
      autoAdvance.timerOptions!.stopTimerOnAnswer,
    ));
    newLimit = newPerDay;
    reviewLimit = reviewsPerDay;
    canUndoCollectionOperation = true;
    canRedoCollectionOperation = false;
    collectionUndoLabel = 'changeDeckOptions';
    collectionRedoLabel = null;
    collectionUndoGeneration++;
  }

  @override
  Future<DeckPickerDeletionResult> deleteDeck(
    DeckPickerDeck deck, {
    required String defaultDeckName,
  }) async {
    deletedExact.add(deck.exactId ?? Int64(deck.id));
    if (failDelete) throw StateError('delete failed');
    final result =
        await (pendingDelete?.future ??
            Future.value(
              DeckPickerDeletionResult(
                deckName: deck.name,
                cardsDeleted:
                    deck.newCount + deck.learningCount + deck.reviewCount,
                collectionUndoGeneration: collectionUndoGeneration + 1,
              ),
            ));
    _deletedDeck = deck;
    decks.removeWhere((candidate) => candidate.id == deck.id);
    currentDeckId = 1;
    canUndoCollectionOperation = true;
    canRedoCollectionOperation = false;
    collectionUndoLabel = 'deleteDeck';
    collectionRedoLabel = null;
    collectionUndoGeneration++;
    if (advanceUndoGenerationAfterDelete) collectionUndoGeneration++;
    return result.collectionUndoGeneration == 0
        ? DeckPickerDeletionResult(
            deckName: result.deckName,
            cardsDeleted: result.cardsDeleted,
            collectionUndoGeneration: collectionUndoGeneration,
            persistenceWarning: result.persistenceWarning,
          )
        : result;
  }

  @override
  Future<DeckPickerUnburyResult> unburyDeck(DeckPickerDeck deck) async {
    unburiedExact.add(deck.exactId ?? Int64(deck.id));
    if (failUnbury) throw StateError('unbury failed');
    final result =
        await (pendingUnbury?.future ??
            Future.value(
              DeckPickerUnburyResult(
                deckName: deck.name,
                cardsUnburied: 1,
                collectionUndoGeneration: collectionUndoGeneration + 1,
              ),
            ));
    canUndoCollectionOperation = true;
    canRedoCollectionOperation = false;
    collectionUndoLabel = 'unburyCards';
    collectionRedoLabel = null;
    collectionUndoGeneration++;
    return result;
  }

  @override
  Future<void> emptyFilteredDeck(DeckPickerDeck deck) async {
    emptyFilteredExact.add(deck.exactId ?? Int64(deck.id));
    canUndoCollectionOperation = true;
    canRedoCollectionOperation = false;
    collectionUndoLabel = 'emptyFilteredDeck';
    collectionRedoLabel = null;
    collectionUndoGeneration++;
  }

  @override
  Future<void> undoLastCollectionOperation() async {
    undoCalls++;
    if (_deletedDeck != null) decks.add(_deletedDeck!);
    currentDeckId = _deletedDeck?.id;
    canUndoCollectionOperation = false;
    canRedoCollectionOperation = true;
    collectionRedoLabel = collectionUndoLabel;
    collectionRedoIsCustom = collectionUndoIsCustom;
    collectionUndoLabel = null;
    collectionUndoIsCustom = false;
    collectionUndoGeneration++;
  }

  @override
  Future<void> redoLastCollectionOperation() async {
    final deck = _deletedDeck;
    if (deck != null) decks.removeWhere((candidate) => candidate.id == deck.id);
    currentDeckId = 1;
    canUndoCollectionOperation = true;
    canRedoCollectionOperation = false;
    collectionUndoLabel = collectionRedoLabel;
    collectionUndoIsCustom = collectionRedoIsCustom;
    collectionRedoLabel = null;
    collectionRedoIsCustom = false;
    collectionUndoGeneration++;
  }

  @override
  bool isDeckNameAvailable(DeckPickerDeck deck, String name) {
    if (name.trim().isEmpty) return false;
    final normalized = normalizeDeckName(name);
    return !decks.any(
      (candidate) =>
          candidate.id != deck.id &&
          normalizeDeckName(candidate.name) == normalized,
    );
  }

  @override
  Future<void> renameDeck(DeckPickerDeck deck, String name) async {
    renamedNames.add(name);
    final index = decks.indexWhere((candidate) => candidate.id == deck.id);
    decks[index] = DeckPickerDeck(
      id: deck.id,
      exactId: deck.exactId,
      name: normalizeDeckName(name),
      newCount: deck.newCount,
      learningCount: deck.learningCount,
      reviewCount: deck.reviewCount,
      children: deck.children,
      filtered: deck.filtered,
      collapsed: deck.collapsed,
      hasBuried: deck.hasBuried,
    );
    canUndoCollectionOperation = true;
    canRedoCollectionOperation = false;
    collectionUndoLabel = 'renameDeck';
    collectionRedoLabel = null;
    collectionUndoGeneration++;
    if (failRenameAfterUpdate) throw StateError('flush failed after commit');
  }

  @override
  Future<List<String>> customStudyTags(DeckPickerDeck deck) async {
    customStudyDecks.add(deck.exactId ?? Int64(deck.id));
    return ['exam', 'leech'];
  }

  @override
  Future<void> createCustomStudy(
    DeckPickerDeck deck,
    CustomStudyTagsRequest request,
  ) async {
    customStudyDecks.add(deck.exactId ?? Int64(deck.id));
    customStudyRequests.add(request);
  }

  @override
  Future<bool> hasReviewAheadCards(DeckPickerDeck deck, int days) async =>
      reviewAheadMatches;

  @override
  Future<void> createReviewAhead(DeckPickerDeck deck, int days) async =>
      reviewAheadRequests.add((deck.exactId ?? Int64(deck.id), days));

  @override
  Future<bool> hasForgottenCards(DeckPickerDeck deck, int days) async =>
      forgottenCardsMatch;

  @override
  Future<void> createForgottenCards(DeckPickerDeck deck, int days) async =>
      forgottenCardsRequests.add((deck.exactId ?? Int64(deck.id), days));

  @override
  @override
  Future<void> createPreviewNewCards(DeckPickerDeck deck, int days) async =>
      previewNewCardsRequests.add((deck.exactId ?? Int64(deck.id), days));

  @override
  Future<void> createDeck(String name) async {
    if (noOpCreateDeck) {
      canRedoCollectionOperation = false;
      collectionRedoLabel = null;
      collectionUndoGeneration++;
      collectionUndoHasEntryAtCurrentGeneration = false;
      return;
    }
    canUndoCollectionOperation = true;
    canRedoCollectionOperation = false;
    collectionUndoLabel = customCreateDeck
        ? customCreateDeckOperationLabel ?? 'Review batch'
        : 'createDeck';
    collectionUndoIsCustom = customCreateDeck;
    collectionRedoLabel = null;
    collectionUndoGeneration++;
    collectionUndoHasEntryAtCurrentGeneration = true;
  }

  @override
  Future<void> createSharedDeck() async {}
  @override
  Future<void> buildFilteredDeck(FilteredDeckRequest request) async =>
      filteredRequests.add(request);
}

final class _DatabaseCheckDeckRepository extends _DeckRepository
    implements DeckPickerDatabaseCheckProvider {
  _DatabaseCheckDeckRepository(super.decks);

  int databaseCheckCalls = 0;
  Completer<DatabaseCheckResult>? databaseCheckCompleter;
  void Function(DatabaseCheckProgress progress)? progressListener;

  @override
  Future<DatabaseCheckResult> checkDatabase({
    required void Function(DatabaseCheckProgress progress) onProgress,
  }) async {
    databaseCheckCalls++;
    progressListener = onProgress;
    onProgress(const DatabaseCheckProgress(DatabaseCheckStage.cards));
    final result = _databaseCheckResult();
    return databaseCheckCompleter?.future ?? result;
  }
}

DatabaseCheckResult _databaseCheckResult() => const DatabaseCheckResult(
  orphanedCardsRemoved: 2,
  invalidCardPropertiesFixed: 0,
  newCardPositionsFixed: 0,
  missingDecksRecovered: 0,
  filteredCardsFixed: 0,
  revlogRowsFixed: 0,
  missingDeckNamesRecovered: 0,
  invalidIdsFixed: 0,
  cardLastReviewTimesFixed: 0,
  notesVisited: 0,
  noteFieldCountMismatches: 0,
  noteTagsFixed: 0,
  futureNoteModificationTimesFixed: 0,
  duplicateCardOrdinalsRemoved: 0,
  cardsWithoutTemplateRemoved: 0,
  notetypesRecovered: 1,
  invalidUtf8NotesFixed: 0,
  missingCardsRegenerated: 3,
  nextNewPositionFixed: false,
  tagRegistryChanged: false,
  unsupportedRepairCategories: [],
);

final class _FakeDeckPickerNewNotePort implements NewNoteEditorPort {
  int loadCalls = 0;

  @override
  Future<List<NewNoteEditorDeck>> loadSelectableDecks() async => [
    NewNoteEditorDeck(id: Int64(42), name: 'Selected'),
  ];

  @override
  Future<NewNoteEditorDraft> loadNewNote() async {
    loadCalls++;
    return NewNoteEditorDraft(
      notetypeId: Int64.ONE,
      deckId: Int64(42),
      content: NoteEditorContent(labels: const ['Front'], values: const ['']),
    );
  }

  @override
  Future<NewNoteEditorDraft> changeNewNoteType({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
  }) => Future.error(UnimplementedError());

  @override
  Future<NoteFieldsCheckResult> validateNewNote(
    Int64 notetypeId,
    List<String> fields,
  ) async => const NoteFieldsCheckSuccess();

  @override
  Future<int> saveNewNote({
    required NewNoteEditorDraft draft,
    required List<String> fields,
    required List<String> tags,
  }) async => 1;

  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) =>
      Future.error(UnimplementedError());

  @override
  Future<void> saveNote(Int64 noteId, List<String> fields, List<String> tags) =>
      Future.error(UnimplementedError());
}

class _EditingRepository extends _DeckRepository
    implements FilteredDeckEditorProvider {
  _EditingRepository()
    : super([const DeckPickerDeck(id: 9, name: 'Filtered', filtered: true)]);
  FilteredDeckRequest? edited;
  @override
  Future<
    ({
      FilteredDeckOptions options,
      Future<void> Function(FilteredDeckRequest) save,
    })
  >
  editFilteredDeck(DeckPickerDeck deck) async => (
    options: FilteredDeckOptions(
      name: deck.name,
      filter1State: const SearchTermState(
        search: 'tag:existing',
        limit: '50',
        index: 0,
      ),
    ),
    save: (request) async {
      edited = request;
    },
  );
}
