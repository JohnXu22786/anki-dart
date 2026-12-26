/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:async';
import 'dart:io' as io;

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/previewer_javascript.dart' show PreviewerScriptView;
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

// Run actual collection work in the real zone. A queue request may follow a
// callback attached by a widget, so pump both zones before joining its receipt.
final class _InsertFixtureAsync {
  _InsertFixtureAsync(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('Insert field fixture: $stage');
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
    debugPrint('Insert field fixture: $stage (start)');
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
      debugPrint('Insert field fixture: $stage (done)');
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
    debugPrint('Insert field fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('Insert field fixture: $stage (tap done)');
    await tester.pump();
  }
}

Map<String, Object> _physicalSnapshot(Database connection) => {
  for (final (table, order) in [
    ('notes', 'id'),
    ('cards', 'id'),
    ('revlog', 'id'),
    ('graves', 'oid,type'),
    ('decks', 'id'),
    ('deck_config', 'id'),
    ('notetypes', 'id'),
    ('fields', 'ntid,ord'),
    ('templates', 'ntid,ord'),
    ('config', 'key'),
    ('col', 'id'),
  ])
    table: [
      for (final row in connection.select(
        'SELECT * FROM $table ORDER BY $order',
      ))
        Map<String, Object?>.of(row),
    ],
};

Map<String, Object> _coldSnapshot(String path) {
  final connection = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(connection);
    return _physicalSnapshot(connection);
  } finally {
    connection.close();
  }
}

List<Map<String, Object?>> _table(Map<String, Object> snapshot, String key) =>
    (snapshot[key]! as List).cast<Map<String, Object?>>();

void _onlyFormatRowsChanged(
  Map<String, Object> before,
  Map<String, Object> after,
  Int64 type,
) {
  for (final key in before.keys) {
    if (key == 'templates' || key == 'notetypes') {
      final idColumn = key == 'templates' ? 'ntid' : 'id';
      List<Map<String, Object?>> other(Map<String, Object> value) => _table(
        value,
        key,
      ).where((row) => row[idColumn].toString() != type.toString()).toList();
      expect(other(after), other(before), reason: 'unrelated $key rows');
      expect(_table(after, key).length, _table(before, key).length);
      Map<String, Object?> target(Map<String, Object> value) =>
          Map.of(
              _table(value, key).singleWhere(
                (row) => row[idColumn].toString() == type.toString(),
              ),
            )
            ..remove('mtime_secs')
            ..remove('usn')
            ..remove('config');
      expect(
        target(after),
        target(before),
        reason: 'same target $key identity and structure',
      );
    } else if (key == 'col') {
      expect(
        _table(after, key).map((row) => Map.of(row)..remove('mod')).toList(),
        _table(before, key).map((row) => Map.of(row)..remove('mod')).toList(),
      );
    } else {
      expect(after[key], before[key], reason: '$key must be unchanged');
    }
  }
}

void main() {
  testWidgets(
    'actual local Cloze field insertion is owner-bound, preserves cards and history, and saves only original formats',
    (tester) async {
      final previousPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(
        () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
      );
      await tester.binding.setSurfaceSize(const Size(1100, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final fixture = _InsertFixtureAsync(tester);
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-cloze-insert-',
      );
      final a = ProfileId.defaultId;
      final b = const ProfileId('cloze-insert-control');
      String path(ProfileId profile) =>
          '${directory.path}/${profile.value}.anki2';
      late CollectionRuntime runtime;
      late Database db;
      var created = false;
      var closed = true;
      var didClose = false;
      Completer<void>? flushEntered;
      Completer<void>? flushRelease;
      late Int64 typeId, ioTypeId;
      late List<Int64> clozeCards;
      late Map<String, Object> initial, savedA, savedB;
      late String originalAnswer, originalQuestion, answerA, answerB;
      final insert = find.byKey(const Key('card-template-insert-field'));
      final input = find.byKey(const Key('card-template-editor-text'));
      final save = find.byKey(const Key('card-template-save'));
      final preview = find.byKey(const Key('card-template-preview'));
      TextEditingController text() =>
          tester.widget<TextField>(input).controller!;

      Future<void> open(ProfileId profile) async {
        await runtime.switchProfile(profile, () async {});
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        expect(runtime.openProfileId, profile);
        closed = false;
      }

      Widget app(CollectionCardBrowserController controller, Int64 type) =>
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: CardTemplateEditorScreen(
              port: controller,
              notetypeId: type,
              onClose: () => didClose = true,
            ),
          );
      Future<void> mount(Int64 type) async {
        didClose = false;
        await tester.pumpWidget(
          app(CollectionCardBrowserController(runtime), type),
        );
        await fixture.until(
          'actual template editor loaded',
          () => input.evaluate().length == 1,
        );
        await fixture.settle('actual template ready');
      }

      Future<void> unmount() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await fixture.settle('unmount template editor');
      }

      Future<void> backTab() async {
        await fixture.tap(
          'actual Back tab',
          find.byKey(const Key('card-template-tab-back')),
        );
        await fixture.settle('Back editor');
      }

      Future<void> openMenu() async {
        await fixture.tap('actual field insertion menu', insert);
        await fixture.settle('field choices visible');
      }

      Finder item(String name) =>
          find.widgetWithText(PopupMenuItem<String>, name);
      Future<void> choose(String field) async {
        await fixture.tap('choose actual field $field', item(field));
        await fixture.settle('field menu closed');
        expect(item(field), findsNothing);
      }

      Future<void> insertEnd(String field) async {
        text().selection = TextSelection.collapsed(offset: text().text.length);
        await openMenu();
        await choose(field);
      }

      Future<void> confirmSave() async {
        await fixture.tap('actual template Save', save);
        await fixture.until(
          'same owner save readback',
          () =>
              find
                  .text(AppLocalizationsEn().cardTemplateSaved)
                  .evaluate()
                  .length ==
              1,
        );
        await fixture.settle('save complete');
      }

      Future<models.Notetype> currentType() async =>
          (await runtime.storage!.getNotetypesByIds([
            models.NotetypeId(typeId),
          ])).single;

      try {
        await fixture.action(
          'create real two-card Cloze and independent control copy',
          () async {
            runtime = CollectionRuntime(
              locationForProfile: (id) async => path(id),
              createDriverForProfile: (_) async => CollectionSqliteDriver(
                openDatabase: (file) => db = sqlite3.open(file),
                flush: () async {
                  final entered = flushEntered;
                  final release = flushRelease;
                  if (entered != null &&
                      release != null &&
                      !entered.isCompleted) {
                    entered.complete();
                    await release.future;
                  }
                },
              ),
            );
            created = true;
            await open(a);
            final storage = runtime.storage!;
            final types = await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            );
            final cloze = types.firstWhere((type) => type.name == 'Cloze');
            final ioType = types.firstWhere((type) => type.isImageOcclusion);
            final basic = types.firstWhere((type) => type.name == 'Basic');
            expect(ioType.isCloze, isTrue);
            typeId = cloze.id.value;
            ioTypeId = ioType.id.value;
            originalAnswer = cloze.templates.single.config.aFormat;
            originalQuestion = cloze.templates.single.config.qFormat;
            expect(cloze.templates.single.config.qFormatBrowser, isEmpty);
            expect(cloze.templates.single.config.aFormatBrowser, isEmpty);
            expect(cloze.templates.single.config.hasQFormatBrowser(), isFalse);
            expect(cloze.templates.single.config.hasAFormatBrowser(), isFalse);
            final note = models.Note.newNote(cloze, randomU64: () => BigInt.one)
              ..setField(0, '{{c1::first}} and {{c2::second}}')
              ..setField(1, 'Retained Cloze extra');
            expect(
              (await storage.addNoteToDeck(note, Int64.ONE)).generatedCardCount,
              2,
            );
            clozeCards = await storage.allCardIdsOfNoteInTemplateOrder(note.id);
            expect(clozeCards, hasLength(2));
            expect(
              (await storage.getCardsByIds(clozeCards))
                  .map((card) => card.templateIdx)
                  .toSet(),
              {0, 1},
            );
            final first = (await storage.getCard(clozeCards.first))!;
            await storage.updateCard(
              models.Card.fromProto(
                first.toProto()
                  ..ctype = 2
                  ..queue = 2
                  ..reps = 1
                  ..interval = 4,
              ),
            );
            storage.revlog.addRevlogEntry(
              models.RevlogEntry(
                id: models.RevlogId(Int64(24000)),
                cardId: first.id,
                buttonChosen: 3,
                interval: 4,
              ),
            );
            final ordinary =
                models.Note.newNote(basic, randomU64: () => BigInt.from(2))
                  ..setField(0, 'Independent Basic front')
                  ..setField(1, 'Independent Basic back');
            await storage.addNoteToDeck(ordinary, Int64.ONE);
            await runtime.flushPendingWrites();
            initial = _physicalSnapshot(db);
            await runtime.close();
            closed = true;
            expect(_coldSnapshot(path(a)), initial);
            io.File(path(a)).copySync(path(b));
            await open(a);
            expect(_physicalSnapshot(db), initial);
          },
        );
        await mount(ioTypeId);
        expect(tester.widget<PopupMenuButton<String>>(insert).enabled, isFalse);
        expect(_physicalSnapshot(db), initial);
        await unmount();

        await mount(typeId);
        expect(tester.widget<PopupMenuButton<String>>(insert).enabled, isTrue);
        for (final key in ['add', 'rename', 'remove', 'move-up', 'move-down']) {
          expect(
            tester
                .widget<IconButton>(find.byKey(Key('card-template-$key')))
                .onPressed,
            isNull,
          );
        }
        await backTab();
        expect(text().text, originalAnswer);
        await openMenu();
        expect(item('Text'), findsOneWidget);
        expect(item('Back Extra'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await fixture.settle('cancel actual field menu');
        expect(text().text, originalAnswer);
        expect(_physicalSnapshot(db), initial);

        await insertEnd('Back Extra');
        expect(text().text, '$originalAnswer{{Back Extra}}');
        await fixture.tap(
          'actual discard route',
          find.byKey(const Key('card-template-editor-back')),
        );
        await fixture.tap(
          'discard draft',
          find.byKey(const Key('card-template-discard-confirm')),
        );
        await fixture.settle('discard confirmation completed');
        expect(didClose, isTrue);
        expect(_physicalSnapshot(db), initial);
        await unmount();

        await mount(typeId);
        await backTab();
        await insertEnd('Back Extra');
        answerA = '$originalAnswer{{Back Extra}}';
        expect(text().text, answerA);
        final beforePreview = _physicalSnapshot(db);
        await fixture.tap('actual Cloze preview', preview);
        final previewAnswer = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byKey(const Key('card-template-preview-answer')),
        );
        final previewError = find.byKey(const Key('card-template-save-error'));
        await fixture.until(
          'preview answer actual or visible error',
          () =>
              previewAnswer.evaluate().length == 1 ||
              previewError.evaluate().length == 1,
        );
        expect(
          previewError,
          findsNothing,
          reason: previewError.evaluate().isEmpty
              ? null
              : tester.widget<Text>(previewError).data,
        );
        expect(previewAnswer, findsOneWidget);
        expect(
          tester.widget<PreviewerScriptView>(previewAnswer).document,
          contains('Retained Cloze extra'),
        );
        expect(_physicalSnapshot(db), beforePreview);
        await fixture.tap('close actual preview', find.text('Close'));
        await fixture.settle('preview gone');
        await confirmSave();
        await fixture.action(
          'actual same-owner saved formats and unchanged raw rows',
          () async {
            final actual = await currentType();
            expect(actual.templates.single.config.qFormat, originalQuestion);
            expect(actual.templates.single.config.aFormat, answerA);
            expect(actual.templates.single.config.hasQFormatBrowser(), isFalse);
            expect(actual.templates.single.config.hasAFormatBrowser(), isFalse);
            savedA = _physicalSnapshot(db);
            _onlyFormatRowsChanged(initial, savedA, typeId);
            expect(_coldSnapshot(path(b)), initial);
          },
        );

        // Clean A is replaced in-place while its real menu is still open.
        // Owner invalidation is not allowed to paint A's error on new B.
        final editorState = tester.state(find.byType(CardTemplateEditorScreen));
        await openMenu();
        await fixture.action(
          'switch owner with clean actual popup',
          () => open(b),
        );
        await tester.pumpWidget(
          app(CollectionCardBrowserController(runtime), typeId),
        );
        final behindPopup = find.byKey(
          const Key('card-template-editor-text'),
          skipOffstage: false,
        );
        await fixture.until(
          'fresh B loaded behind old popup',
          () =>
              behindPopup.evaluate().length == 1 &&
              tester.widget<TextField>(behindPopup).controller!.text ==
                  originalQuestion,
        );
        expect(
          tester.state(
            find.byType(CardTemplateEditorScreen, skipOffstage: false),
          ),
          same(editorState),
        );
        expect(item('Back Extra').hitTestable(), findsOneWidget);
        await choose('Back Extra');
        expect(text().text, originalQuestion);
        expect(find.textContaining('The collection changed'), findsNothing);
        expect(_physicalSnapshot(db), initial);
        expect(_coldSnapshot(path(a)), savedA);
        await unmount();
        await fixture.action(
          'return to fresh A before dirty stale scenario',
          () => open(a),
        );
        await mount(typeId);
        await backTab();
        expect(text().text, answerA);

        // An old A draft and popup may remain mounted when the same-ID
        // type in B becomes active. Neither late choice nor Save/Preview
        // callback may use B.
        await insertEnd('Text');
        final oldDraft = text().text;
        final oldSave = tester.widget<TextButton>(save).onPressed!;
        final oldPreview = tester.widget<TextButton>(preview).onPressed!;
        await openMenu();
        await fixture.action(
          'actual switch to same-ID independent B',
          () => open(b),
        );
        await choose('Back Extra');
        expect(text().text, oldDraft);
        oldSave();
        oldPreview();
        await fixture.settle('late old Save/Preview refused');
        expect(tester.widget<TextButton>(save).onPressed, isNull);
        expect(
          find.byKey(const Key('card-template-preview-answer')),
          findsNothing,
        );
        expect(_physicalSnapshot(db), initial);
        expect(_coldSnapshot(path(a)), savedA);
        await unmount();

        await mount(typeId);
        await backTab();
        expect(text().text, originalAnswer);
        await insertEnd('Text');
        answerB = '$originalAnswer{{Text}}';
        await confirmSave();
        await fixture.action(
          'fresh B save changed only B format rows',
          () async {
            expect(
              (await currentType()).templates.single.config.aFormat,
              answerB,
            );
            savedB = _physicalSnapshot(db);
            _onlyFormatRowsChanged(initial, savedB, typeId);
            expect(_coldSnapshot(path(a)), savedA);
          },
        );
        await unmount();

        await fixture.action(
          'real queued save rejected before admission on same-owner ABA',
          () async {
            final storage = runtime.storage!;
            final controller = CollectionCardBrowserController(runtime);
            final doc = await controller.loadNotetypeTemplates(typeId);
            final access = doc.clozeFormat!;
            final draft = doc.copyWith(
              templates: [
                doc.templates.single.copyWith(answer: '$answerB{{Text}}'),
              ],
            );
            final entered = Completer<void>();
            final release = Completer<void>();
            final held = runtime.withCapturedSqliteCollection(b, storage, (
              _,
            ) async {
              entered.complete();
              await release.future;
            });
            Future<void>? switchDone;
            Future<void>? rejected;
            try {
              await entered.future;
              rejected = expectLater(
                access.saveFormats(draft, () {}),
                throwsStateError,
              );
              switchDone = runtime.switchProfile(b, () async {});
              expect(access.isCurrent, isFalse);
            } finally {
              release.complete();
              await held;
              await rejected;
              await switchDone;
            }
            expect(_physicalSnapshot(db), savedB);
          },
        );

        // A real save may already commit on B before an owner switch is
        // requested. Hold its actual driver flush; never replay that result,
        // and never show it as successful in A.
        await mount(typeId);
        await backTab();
        await insertEnd('Back Extra');
        final admittedAnswer = '$answerB{{Back Extra}}';
        expect(text().text, admittedAnswer);
        flushEntered = Completer<void>();
        flushRelease = Completer<void>();
        await fixture.tap('actual save admitted before owner switch', save);
        await fixture.until(
          'real postcommit driver flush held',
          () => flushEntered!.isCompleted,
        );
        final committed = _physicalSnapshot(db);
        _onlyFormatRowsChanged(savedB, committed, typeId);
        expect(committed['templates'], isNot(savedB['templates']));
        Future<void>? switchResult;
        final started = await tester.runAsync(() async {
          switchResult = runtime.switchProfile(a, () async {});
          return true;
        });
        expect(started, isTrue);
        flushRelease.complete();
        await fixture.until(
          'old B result unconfirmed or stale',
          () =>
              find
                  .byKey(const Key('card-template-save-error'))
                  .evaluate()
                  .length ==
              1,
        );
        expect(find.text(AppLocalizationsEn().cardTemplateSaved), findsNothing);
        expect(tester.widget<TextButton>(save).onPressed, isNull);
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const Key('card-template-editor-reload')),
              )
              .onPressed,
          isNull,
        );
        await fixture.action(
          'await real switch and confirm cold B and unchanged A',
          () async {
            await switchResult!;
            closed = true;
            expect(_coldSnapshot(path(b)), committed);
            expect(_coldSnapshot(path(a)), savedA);
            await runtime.openOrCreate(
              a,
              callbacks: (storage) =>
                  appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
            );
            closed = false;
            expect(_physicalSnapshot(db), savedA);
            expect(
              (await currentType()).templates.single.config.aFormat,
              answerA,
            );
          },
        );
        await unmount();
        await mount(typeId);
        await backTab();
        expect(text().text, answerA);
        await unmount();
        await fixture.action(
          'fresh cold B readback proves exactly one admitted mutation',
          () async {
            await open(b);
            expect(
              (await currentType()).templates.single.config.aFormat,
              admittedAnswer,
            );
            expect(_physicalSnapshot(db), committed);
            final config = (await currentType()).templates.single.config;
            expect(config.hasQFormatBrowser(), isFalse);
            expect(config.hasAFormatBrowser(), isFalse);
            await runtime.close();
            closed = true;
            expect(_coldSnapshot(path(a)), savedA);
            expect(_coldSnapshot(path(b)), committed);
          },
        );

        // Additional genuine imported-metadata shape: present empty question
        // override and nonempty answer override. Keep the preceding identical
        // A/B fixture and all its stale/held/cold assertions intact.
        late Map<String, Object> overrideBaseline;
        late List<int> expectedOverrideConfig;
        final overrideAnswer = '$admittedAnswer{{Text}}';
        await fixture.action(
          'seed existing browser override wire presence',
          () async {
            await open(b);
            final original = (await currentType()).templates.single.config
              ..qFormatBrowser = ''
              ..aFormatBrowser = '{{Back Extra}}';
            db.execute('UPDATE templates SET config=? WHERE ntid=? AND ord=0', [
              original.writeToBuffer(),
              typeId.toInt(),
            ]);
            await runtime.flushPendingWrites();
            final seeded = (await currentType()).templates.single.config;
            expect(seeded.hasQFormatBrowser(), isTrue);
            expect(seeded.qFormatBrowser, isEmpty);
            expect(seeded.hasAFormatBrowser(), isTrue);
            expect(seeded.aFormatBrowser, '{{Back Extra}}');
            overrideBaseline = _physicalSnapshot(db);
            expectedOverrideConfig = (seeded..aFormat = overrideAnswer)
                .writeToBuffer();
          },
        );
        await mount(typeId);
        await backTab();
        await insertEnd('Text');
        expect(text().text, overrideAnswer);
        await confirmSave();
        await unmount();
        await fixture.action(
          'browser format presence and cold exact readback',
          () async {
            final actual = (await currentType()).templates.single.config;
            expect(actual.hasQFormatBrowser(), isTrue);
            expect(actual.qFormatBrowser, isEmpty);
            expect(actual.hasAFormatBrowser(), isTrue);
            expect(actual.aFormatBrowser, '{{Back Extra}}');
            expect(actual.writeToBuffer(), expectedOverrideConfig);
            final finalSnapshot = _physicalSnapshot(db);
            _onlyFormatRowsChanged(overrideBaseline, finalSnapshot, typeId);
            await runtime.close();
            closed = true;
            expect(_coldSnapshot(path(a)), savedA);
            expect(_coldSnapshot(path(b)), finalSnapshot);
          },
        );
      } finally {
        if (flushRelease case final release? when !release.isCompleted) {
          release.complete();
        }
        await tester.pumpWidget(const SizedBox.shrink());
        await fixture.settle('unmount Cloze fixture');
        if (created && !closed && !fixture.uncertain) {
          await fixture.action('close actual fixture', runtime.close);
          closed = true;
        }
        if (closed && !fixture.uncertain) directory.deleteSync(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
