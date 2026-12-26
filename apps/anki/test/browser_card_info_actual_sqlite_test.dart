/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:async';
import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/card_browser_screen.dart';
import 'package:anki_app/card_info_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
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

final class _CardInfoFixtureAsync {
  _CardInfoFixtureAsync(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('Local card info fixture: $stage');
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
    debugPrint('Local card info fixture: $stage (start)');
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
      debugPrint('Local card info fixture: $stage (done)');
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
    debugPrint('Local card info fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('Local card info fixture: $stage (tap done)');
    await tester.pump();
  }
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
    'real SQLite Browser captured card info isolates same wide IDs, filtered deck metadata and cold files',
    (tester) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      await tester.binding.setSurfaceSize(const Size(1100, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final f = _CardInfoFixtureAsync(tester);
      final root = Directory.systemTemp.createTempSync('anki-local-card-info-');
      final a = ProfileId.defaultId;
      final b = ProfileId('card-info-different-owner');
      final id = Int64.parseInt('1234567890123456789');
      final reviewId = Int64.parseInt('1234567890123456790');
      late Int64 clozeId;
      Completer<void>? releaseTransition;
      String location(ProfileId profile) =>
          '${root.path}/${profile.value}.anki2';
      CollectionRuntime? holder;
      late CollectionRuntime runtime;
      late Database db;
      late Int64 normalDeck, filteredDeck;
      late Map<String, List<List<Object?>>> beforeA, beforeB;
      var failed = false;

      Map<String, List<List<Object?>>> snapshot(Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type,usn'),
          ('decks', 'id'),
          ('deck_config', 'id'),
          ('config', 'key'),
          ('col', 'id'),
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
      Map<String, List<List<Object?>>> cold(ProfileId profile) {
        final read = sqlite3.open(location(profile), mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(read);
          return snapshot(read);
        } finally {
          read.close();
        }
      }

      Future<void> open(ProfileId profile) async {
        await runtime.switchProfile(profile, () async {});
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        expect(runtime.openProfileId, profile);
      }

      Future<void> seed(
        ProfileId profile,
        String marker, {
        required bool filtered,
      }) async {
        await open(profile);
        final storage = runtime.storage!;
        final repository = CollectionDeckPickerRepository(runtime);
        final type = (await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        )).firstWhere((value) => value.name == 'Basic');
        final note =
            models.Note.newNote(
                type,
                randomU64: () => BigInt.from(filtered ? 1 : 2),
              )
              ..setField(0, '$marker question')
              ..setField(1, '$marker answer')
              ..prepareForUpdate(type, normalizeText: false);
        await storage.addNote(note);
        var did = Int64.ONE;
        if (filtered) {
          await repository.createDeck('Original card info deck');
          normalDeck = storage.csvDecks['Original card info deck']!;
          final config = storage.deckConfigs.getDeckConfig(Int64.ONE)!;
          final different = storage.deckConfigs.addDeckConfig(
            models.DeckConfig(
              id: Int64.ZERO,
              name: 'Distinct local preset',
              mtimeSecs: config.mtimeSecs,
              usn: config.usn,
              inner: config.inner,
            ),
          );
          final original = storage.decks.getDeck(normalDeck)!;
          final proto = original.toProto();
          proto.normal.configId = different.id;
          storage.decks.updateDeck(models.Deck.fromProto(proto));
          await repository.buildFilteredDeck(
            const FilteredDeckRequest(
              name: 'Current filtered card info deck',
              search1: 'is:suspended',
              limit1: '10',
              order1: 0,
              search2: '',
              limit2: '',
              order2: 0,
              secondFilterEnabled: false,
              shouldReschedule: false,
              delayAgain: '60',
              delayHard: '600',
              delayGood: '0',
              allowEmpty: true,
            ),
          );
          filteredDeck = storage.decks
              .getAllDecks()
              .singleWhere(
                (deck) => deck.name == 'Current filtered card info deck',
              )
              .id;
          did = filteredDeck;
        }
        await storage.addCardIfUnique(
          models.Card(
            id: id,
            noteId: note.id,
            deckId: did,
            due: filtered ? -1 : 41,
            originalDeckId: filtered ? normalDeck : Int64.ZERO,
            originalDue: filtered ? 991 : 0,
            originalPosition: filtered ? 17 : null,
            customData: filtered ? '{"marker":"<b>raw</b>"}' : '',
          ),
        );
        if (filtered) {
          final reviewed =
              models.Note.newNote(type, randomU64: () => BigInt.from(3))
                ..setField(0, 'Stored memory question')
                ..setField(1, 'Stored memory answer')
                ..prepareForUpdate(type, normalizeText: false);
          await storage.addNote(reviewed);
          await storage.addCardIfUnique(
            models.Card(
              id: reviewId,
              noteId: reviewed.id,
              deckId: normalDeck,
              ctype: models.CardType.review,
              queue: models.CardQueue.review,
              due: 41,
              interval: 4,
              reps: 1,
              originalPosition: 123,
              originalDue: 987,
              memoryState: models.FsrsMemoryState(
                stability: 4.5,
                difficulty: 5.5,
              ),
              customData: '{"memory":"stored"}',
            ),
          );
          storage.revlog.addRevlogEntry(
            models.RevlogEntry(
              id: models.RevlogId(Int64(24000)),
              cardId: reviewId,
              buttonChosen: 3,
              interval: 4,
            ),
          );
          final cloze = (await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          )).firstWhere((value) => value.name == 'Cloze');
          final clozeNote =
              models.Note.newNote(cloze, randomU64: () => BigInt.from(4))
                ..setField(0, 'Actual {{c2::second deletion}}')
                ..setField(1, 'Cloze extra');
          final added = await storage.addNoteToDeck(clozeNote, Int64.ONE);
          expect(added.generatedCardCount, 1);
          clozeId = (await storage.allCardIdsOfNoteInTemplateOrder(
            clozeNote.id,
          )).single;
          final generated = (await storage.getCard(clozeId))!;
          expect(generated.templateIdx, 1);
          expect(cloze.templates.single.ord, 0);
          expect(cloze.templates.single.name, 'Cloze');
        }
        await runtime.flushPendingWrites();
        await runtime.close();
      }

      Future<void> mount() async {
        await tester.pumpWidget(_app(CollectionCardBrowserController(runtime)));
        await f.until(
          'actual SQLite Browser wide row',
          () => find.byKey(ValueKey('browser-row-$id')).evaluate().length == 1,
        );
        await f.settle('SQLite card row ready');
      }

      Finder fact(String value) => find.byWidgetPredicate(
        (widget) => widget is SelectableText && widget.data == value,
      );
      Future<void> openInfo([Int64? target]) async {
        final chosen = target ?? id;
        final row = find.byKey(ValueKey('browser-row-$chosen'));
        await f.until(
          'chosen real Browser row exists',
          () => row.evaluate().length == 1,
        );
        await tester.ensureVisible(row);
        await tester.pump();
        await f.until(
          'chosen real Browser row hit testable',
          () => row.hitTestable().evaluate().length == 1,
        );
        expect(row.hitTestable(), findsOneWidget);
        await tester.longPress(row.hitTestable());
        await tester.pump();
        await f.settle('SQLite card selected');
        await f.tap(
          'actual local Card Info route',
          find.byKey(const ValueKey('browser-card-info')),
        );
        await f.until(
          'local wide card detail',
          () => fact('Card ID: $chosen').evaluate().length == 1,
        );
      }

      try {
        await f.action(
          'open local real runtime, seed two independent profiles',
          () async {
            await SharedPreferencesAsync().setString(
              'anki.browser.lastDeckId',
              '-1',
            );
            runtime = holder = CollectionRuntime(
              locationForProfile: (profile) async => location(profile),
              createDriverForProfile: (_) async => CollectionSqliteDriver(
                openDatabase: (path) => db = sqlite3.open(path),
              ),
            );
            await seed(b, 'Control private', filtered: false);
            beforeB = cold(b);
            await seed(a, 'Original private', filtered: true);
            beforeA = cold(a);
            await open(a);
          },
        );
        await mount();
        await openInfo(clozeId);
        expect(fact('Template index: 1'), findsOneWidget);
        expect(fact('Template name: Cloze'), findsOneWidget);
        final clozeAdmission = tester
            .widget<CardInfoScreen>(find.byType(CardInfoScreen))
            .admission!;
        final clozeRead = await f.real(
          'read actual generated c2 card',
          () async =>
              (await clozeAdmission.loader(BigInt.parse(clozeId.toString())))!,
        );
        expect(clozeRead.card.templateIdx, 1);
        expect(clozeRead.details!.templateName, 'Cloze');
        expect(clozeRead.details!.fieldNames, ['Text', 'Back Extra']);
        final clozeList = find.descendant(
          of: find.byType(CardInfoScreen),
          matching: find.byType(ListView),
        );
        expect(clozeList, findsOneWidget);
        expect(clozeList.hitTestable(), findsOneWidget);
        await tester.drag(clozeList.hitTestable(), const Offset(0, -1000));
        await f.settle('scroll actual Cloze fields');
        expect(
          fact('Field 1 (Text): Actual {{c2::second deletion}}'),
          findsOneWidget,
        );
        expect(fact('Field 2 (Back Extra): Cloze extra'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await f.settle('unmount actual Cloze card');
        await mount();
        await openInfo(reviewId);
        final reviewedAdmission = tester
            .widget<CardInfoScreen>(find.byType(CardInfoScreen))
            .admission!;
        final reviewed = await f.real(
          'read real persisted local FSRS fields',
          () async => (await reviewedAdmission.loader(
            BigInt.parse(reviewId.toString()),
          ))!,
        );
        expect(reviewed.details!.stability, 4.5);
        expect(reviewed.details!.difficulty, 5.5);
        expect(reviewed.details!.retrievability, isNull);
        expect(reviewed.details!.duePosition, 123);
        expect(reviewed.card.originalDue, 987);
        expect(reviewed.reviewHistory.single.buttonChosen, 3);
        expect(fact('New card position: 123'), findsOneWidget);
        expect(fact('FSRS stability: 4.50 days'), findsOneWidget);
        expect(fact('FSRS difficulty: 50%'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is SelectableText &&
                (widget.data?.startsWith('FSRS retrievability:') ?? false),
          ),
          findsNothing,
        );
        expect(fact('Custom data: {"memory":"stored"}'), findsOneWidget);
        expect(fact('Template index: 0'), findsOneWidget);
        expect(fact('Template name: Card 1'), findsOneWidget);
        final reviewList = find.descendant(
          of: find.byType(CardInfoScreen),
          matching: find.byType(ListView),
        );
        expect(reviewList, findsOneWidget);
        expect(reviewList.hitTestable(), findsOneWidget);
        await tester.drag(reviewList.hitTestable(), const Offset(0, -1000));
        await f.settle('scroll ordinary named fields');
        expect(fact('Field 1 (Front): Stored memory question'), findsOneWidget);
        expect(fact('Field 2 (Back): Stored memory answer'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await f.settle('unmount stored-memory review');
        await mount();
        await openInfo();
        expect(fact('Original deck: Original card info deck'), findsOneWidget);
        expect(fact('Preset: Distinct local preset'), findsOneWidget);
        expect(fact('New card position: 17'), findsOneWidget);
        expect(fact('Custom data: {"marker":"<b>raw</b>"}'), findsOneWidget);
        final screen = tester.widget<CardInfoScreen>(
          find.byType(CardInfoScreen),
        );
        final old = screen.admission!;
        final liveBefore = snapshot(db);
        final read = await f.real(
          'read actual captured local field facts',
          () async => (await old.loader(BigInt.parse(id.toString())))!,
        );
        expect(read.details!.fieldNames, ['Front', 'Back']);
        expect(read.details!.retrievability, isNull);
        expect(read.note.fields, [
          'Original private question',
          'Original private answer',
        ]);
        expect(snapshot(db), liveBefore);
        final entered = Completer<void>();
        releaseTransition = Completer<void>();
        Future<void>? transition;
        final admitted = await tester.runAsync(() async {
          transition = runtime.switchProfile(a, () async {
            entered.complete();
            await releaseTransition!.future;
          });
          return true;
        });
        expect(admitted, isTrue);
        await f.until(
          'same profile real held persistence',
          () => entered.isCompleted,
        );
        await f.until(
          'held same-profile transition invalidates painted detail',
          () =>
              find
                  .text(
                    'The collection changed. Reopen card info from the Browser.',
                  )
                  .evaluate()
                  .length ==
              1,
        );
        expect(fact('Card ID: $id'), findsNothing);
        expect(old.isCurrent(), isFalse);
        expect(find.text('Try again'), findsNothing);
        releaseTransition.complete();
        await f.action('complete genuine same-owner ABA', () async {
          await transition!;
        });
        await tester.pumpWidget(const SizedBox.shrink());
        await f.settle('unmount ABA route');
        await mount();
        await openInfo();
        final beforeSwitch = tester
            .widget<CardInfoScreen>(find.byType(CardInfoScreen))
            .admission!;
        expect(beforeSwitch.isCurrent(), isTrue);
        await f.action(
          'switch actual local profile while old card route open',
          () async {
            await open(b);
          },
        );
        await f.until(
          'old local detail cleared after actual switch',
          () =>
              find
                  .text(
                    'The collection changed. Reopen card info from the Browser.',
                  )
                  .evaluate()
                  .length ==
              1,
        );
        expect(fact('Card ID: $id'), findsNothing);
        expect(find.text('Try again'), findsNothing);
        expect(beforeSwitch.isCurrent(), isFalse);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is SelectableText &&
                (widget.data?.contains('Control private') ?? false),
          ),
          findsNothing,
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await f.settle('unmount stale local detail');
        await mount();
        await openInfo();
        final next = tester
            .widget<CardInfoScreen>(find.byType(CardInfoScreen))
            .admission!;
        final actualB = await f.real(
          'fresh actual control route loads reused exact ID',
          () async => (await next.loader(BigInt.parse(id.toString())))!,
        );
        expect(actualB.note.fields, [
          'Control private question',
          'Control private answer',
        ]);
        expect(actualB.details!.originalDeck, isNull);
        expect(actualB.details!.customData, isNull);
        expect(actualB.details!.duePosition, 41);
        await tester.pumpWidget(const SizedBox.shrink());
        await f.settle('unmount local browser');
        await f.action('cold independent data readback', () async {
          await runtime.close();
          final afterA = cold(a);
          final afterB = cold(b);
          expect(afterA, beforeA);
          expect(afterB, beforeB);
        });
      } on Object {
        failed = true;
        rethrow;
      } finally {
        try {
          if (releaseTransition case final pending? when !pending.isCompleted) {
            pending.complete();
          }
          await tester.pumpWidget(const SizedBox.shrink());
          await f.settle('local info fixture cleanup');
          if (!f.uncertain) {
            await f.action('close real local runtime', () async {
              await holder?.close();
            });
            root.deleteSync(recursive: true);
          }
        } on Object {
          if (!failed) rethrow;
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
