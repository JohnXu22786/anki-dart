/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  testWidgets('rename through the editor survives reopening a real SQLite collection', (
    tester,
  ) async {
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previousPreferences);

    await tester.binding.setSurfaceSize(const Size(320, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final fixture = _TemplateRenameFixtureAsync(tester);
    Directory? cleanupDirectory;
    CollectionRuntime? cleanupRuntime;
    late Directory directory;
    late CollectionRuntime runtime;
    late Database database;
    late Int64 notetypeId;
    late List<String> originalTemplateNames;
    late List<Object?> originalCards;
    late List<Object?> originalHistory;
    final newName = 'Independent review template ${List.filled(6, 'long').join(' ')}';

    Future<void> open() async {
      runtime = CollectionRuntime(
        locationForProfile: (_) async => '${directory.path}/collection.anki2',
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => database = sqlite3.open(path),
        ),
      );
      cleanupRuntime = runtime;
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
    }

    List<Object?> rows(String table) => [
      for (final row in database.select('SELECT * FROM $table ORDER BY id'))
        row.values.toList(),
    ];

    await fixture.run(() async {
      await fixture.action('seed rename collection', () async {
        directory = await Directory.systemTemp.createTemp('anki-template-rename-');
        cleanupDirectory = directory;
        await open();
        final storage = runtime.storage!;
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final type = types.firstWhere((t) => t.name == 'Basic (and reversed card)');
        notetypeId = type.id.value;
        originalTemplateNames = type.templates.map((t) => t.name).toList();
        for (var i = 0; i < 2; i++) {
          final note = models.Note.newNote(type, randomU64: () => BigInt.from(i + 1));
          note.setField(0, 'Question $i');
          note.setField(1, 'Answer $i');
          note.prepareForUpdate(type, normalizeText: false);
          await storage.addNote(note);
          for (var ord = 0; ord < 2; ord++) {
            final cardId = await storage.addCard(models.Card.newCard(
              noteId: note.id, templateIdx: ord, deckId: Int64.ONE, due: 50 + ord,
            ));
            database.execute(
              'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
              [cardId.toInt()],
            );
            database.execute(
              'INSERT INTO revlog VALUES (?,?,-1,3,9,4,2500,100,1)',
              [1000 + i * 2 + ord, cardId.toInt()],
            );
          }
        }
        originalCards = rows('cards');
        originalHistory = rows('revlog');
      });
      expect(originalTemplateNames, hasLength(2));
      expect(originalCards, hasLength(4));
      expect(originalHistory, hasLength(4));

      Widget editor() => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: CardTemplateEditorScreen(
          port: CollectionCardBrowserController(runtime),
          notetypeId: notetypeId,
        ),
      );

      await tester.pumpWidget(editor());
      await fixture.loaded('initial rename editor loaded');
      final rename = find.byKey(const Key('card-template-rename'));
      await fixture.tap('rename template', rename);
      await fixture.settle('rename dialog');
      final input = find.byKey(const Key('card-template-rename-name'));
      await fixture.until('rename input', () => input.evaluate().length == 1);
      await tester.enterText(input, '  $newName  ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await fixture.until('rename dialog dismissed', () => input.evaluate().isEmpty);
      await fixture.settle('rename dialog transition');
      expect(input, findsNothing);
      expect(find.text(newName), findsWidgets);

      await fixture.tap('save renamed template', find.byKey(const Key('card-template-save')));
      await fixture.saved('rename save terminal state');
      expect(find.byKey(const Key('card-template-save-error')), findsNothing);
      expect(find.byKey(const Key('card-template-saved-message')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      final loaded = await fixture.real('close and reopen renamed collection', () async {
        await fixture.close(runtime);
        await open();
        return CollectionCardBrowserController(runtime).loadNotetypeTemplates(notetypeId);
      });
      expect(loaded.templates.map((t) => t.name), [newName, originalTemplateNames[1]]);
      expect(loaded.templates.map((t) => t.sourceOrdinal), [0, 1]);
      expect(rows('cards'), originalCards);
      expect(rows('revlog'), originalHistory);

      await tester.pumpWidget(editor());
      await fixture.loaded('reopened rename editor loaded');
      expect(find.text(newName), findsWidgets);
      expect(tester.takeException(), isNull);
    }, cleanup: () => fixture.dispose(cleanupRuntime, cleanupDirectory));
  });

  testWidgets(
    'add, reorder, and non-final removal keep SQLite cards mapped after reopen',
    (tester) async {
      final previousPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(
        () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
      );
      await tester.binding.setSurfaceSize(const Size(600, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final fixture = _TemplateRenameFixtureAsync(tester);
      Directory? cleanupDirectory;
      CollectionRuntime? cleanupRuntime;
      late Directory directory;
      late Database database;
      late CollectionRuntime runtime;
      late Int64 notetypeId;
      late List<String> originalNames;
      final originalCardIds = <int>[];
      const addedName = 'Third review template';

      Future<void> openCollection() async {
        runtime = CollectionRuntime(
          locationForProfile: (_) async => '${directory.path}/collection.anki2',
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (path) => database = sqlite3.open(path),
          ),
        );
        cleanupRuntime = runtime;
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
      }

      Map<int, int> cardOrdinals() => {
        for (final row in database.select('SELECT id, ord FROM cards'))
          row['id'] as int: row['ord'] as int,
      };

      List<Object?> scheduling(int id) => database
          .select(
            'SELECT nid, did, type, queue, due, ivl, factor, reps, lapses '
            'FROM cards WHERE id=?',
            [id],
          )
          .single
          .values
          .toList();

      List<List<Object?>> history(int cardId) => [
        for (final row in database.select(
          'SELECT * FROM revlog WHERE cid=? ORDER BY id',
          [cardId],
        ))
          row.values.toList(),
      ];

      await fixture.run(() async {
        await fixture.action('seed restructure collection', () async {
          directory = await Directory.systemTemp.createTemp(
            'anki-template-restructure-',
          );
          cleanupDirectory = directory;
          await openCollection();
          final storage = runtime.storage!;
          final types = await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          );
          final type = types.firstWhere(
            (entry) => entry.name == 'Basic (and reversed card)',
          );
          notetypeId = type.id.value;
          originalNames = type.templates.map((template) => template.name).toList();
          final note = models.Note.newNote(type, randomU64: () => BigInt.one);
          note.setField(0, 'Question for both normal templates');
          note.setField(1, 'Answer for both normal templates');
          note.prepareForUpdate(type, normalizeText: false);
          await storage.addNote(note);
          for (var ordinal = 0; ordinal < 2; ordinal++) {
            final cardId = await storage.addCard(
              models.Card.newCard(
                noteId: note.id,
                templateIdx: ordinal,
                deckId: Int64.ONE,
                due: 70 + ordinal,
              ),
            );
            originalCardIds.add(cardId.toInt());
            database.execute(
              'UPDATE cards SET type=2,queue=2,ivl=?,factor=?,reps=? WHERE id=?',
              [9 + ordinal, 2400 + ordinal * 100, 3 + ordinal, cardId.toInt()],
            );
            database.execute(
              'INSERT INTO revlog VALUES (?,?,-1,3,?,4,2500,100,1)',
              [2000 + ordinal, cardId.toInt(), 9 + ordinal],
            );
          }
        });

        expect(originalNames, hasLength(2));
        final first = originalCardIds[0];
        final second = originalCardIds[1];
        final firstSchedule = scheduling(first);
        final secondSchedule = scheduling(second);
        final firstHistory = history(first);
        final secondHistory = history(second);
        expect(cardOrdinals(), {first: 0, second: 1});
        expect(firstHistory, hasLength(1));
        expect(secondHistory, hasLength(1));

        Future<void> mountEditor() async {
          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              locale: const Locale('en'),
              home: CardTemplateEditorScreen(
                port: CollectionCardBrowserController(runtime),
                notetypeId: notetypeId,
              ),
            ),
          );
          await fixture.loaded('restructure editor loaded');
        }

        Future<void> tapKey(String key) async {
          final finder = find.byKey(Key(key));
          await fixture.tap(key, finder);
          if (key == 'card-template-save') {
            await fixture.saved('restructure save terminal state');
          } else {
            await fixture.settle('$key transition');
          }
        }

        Future<void> chooseTemplate(String name) async {
          await tapKey('card-template-select-template');
          final option = find.text(name).last;
          await fixture.tap('choose $name', option);
          await fixture.settle('template selection transition');
        }

        void expectSaved() {
          expect(find.byKey(const Key('card-template-save-error')), findsNothing);
          expect(
            find.byKey(const Key('card-template-saved-message')),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }

        Future<void> reopen(List<String> names) async {
          await tester.pumpWidget(const SizedBox.shrink());
          final document = await fixture.real('close and reopen restructured collection', () async {
            await fixture.close(runtime);
            await openCollection();
            return CollectionCardBrowserController(runtime).loadNotetypeTemplates(notetypeId);
          });
          expect(document.templates.map((template) => template.name), names);
          expect(
            document.templates.map((template) => template.sourceOrdinal),
            List<int>.generate(names.length, (index) => index),
          );
        }

        await mountEditor();
        await tapKey('card-template-add');
        await tapKey('card-template-rename');
        await fixture.until('added template rename input', () =>
            find.byKey(const Key('card-template-rename-name')).evaluate().length == 1);
        await tester.enterText(
          find.byKey(const Key('card-template-rename-name')),
          addedName,
        );
        await tapKey('card-template-rename-confirm');
        await tapKey('card-template-save');
        expectSaved();
        await reopen([...originalNames, addedName]);
        final initialWithAdded = cardOrdinals();
        final addedId = initialWithAdded.entries
            .singleWhere((entry) => entry.value == 2)
            .key;
        expect(addedId, isNot(anyOf(first, second)));
        expect(initialWithAdded, {first: 0, second: 1, addedId: 2});
        expect(scheduling(first), firstSchedule);
        expect(scheduling(second), secondSchedule);
        expect(history(first), firstHistory);
        expect(history(second), secondHistory);
        final addedSchedule = scheduling(addedId);
        expect(history(addedId), isEmpty);

        await mountEditor();
        await chooseTemplate(addedName);
        await tapKey('card-template-move-up');
        await tapKey('card-template-move-up');
        await tapKey('card-template-save');
        expectSaved();
        await reopen([addedName, ...originalNames]);
        expect(cardOrdinals(), {addedId: 0, first: 1, second: 2});
        expect(scheduling(addedId), addedSchedule);
        expect(scheduling(first), firstSchedule);
        expect(scheduling(second), secondSchedule);
        expect(history(first), firstHistory);
        expect(history(second), secondHistory);

        await mountEditor();
        await chooseTemplate(originalNames.first);
        await tapKey('card-template-remove');
        final save = find.byKey(const Key('card-template-save'));
        await fixture.tap('save removal', save);
        // The save action shows a confirmation dialog while its progress
        // indicator is active, so pump only the route transition here.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        final dialog = find.byType(AlertDialog);
        await fixture.until('removal confirmation', () => dialog.evaluate().length == 1);
        expect(dialog, findsOneWidget);
        expect(cardOrdinals(), {addedId: 0, first: 1, second: 2});
        await fixture.tap(
          'confirm removal',
          find.descendant(
            of: dialog,
            matching: find.widgetWithText(FilledButton, AppLocalizationsEn().save),
          ),
        );
        await fixture.saved('removal save terminal state');
        expectSaved();
        await reopen([addedName, originalNames.last]);
        expect(cardOrdinals(), {addedId: 0, second: 1});
        expect(scheduling(addedId), addedSchedule);
        expect(scheduling(second), secondSchedule);
        expect(history(addedId), isEmpty);
        expect(history(second), secondHistory);
        // The deleted card is absent; only surviving cards' revlog is
        // asserted, independently of whether deleted-card history is retained.
        expect(tester.takeException(), isNull);
      }, cleanup: () => fixture.dispose(cleanupRuntime, cleanupDirectory));
    },
  );
}

class _TemplateRenameFixtureAsync {
  _TemplateRenameFixtureAsync(this.tester);
  final WidgetTester tester;
  bool _unresolved = false;

  Future<void> until(String stage, bool Function() ready) async {
    final watch = Stopwatch()..start();
    debugPrint('SQLite template rename fixture: $stage');
    for (var frame = 0;
        frame < 320 && watch.elapsed < const Duration(seconds: 8) && !ready();
        frame++) {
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
        throw tester.takeException() ?? StateError('Incomplete admission: $stage');
      }
      await until('$stage receipt', () => completed);
      final joined = await tester.runAsync(() async {
        await receipt!.timeout(const Duration(seconds: 8));
        return true;
      });
      if (joined != true) {
        throw tester.takeException() ?? StateError('Incomplete join: $stage');
      }
      if (failure case final error?) {
        Error.throwWithStackTrace(error.$1, error.$2);
      }
      return result!;
    } catch (_) {
      if (receipt != null && !completed) _unresolved = true;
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

  Future<void> loaded(String stage) async {
    final selector = find.byKey(const Key('card-template-select-template'));
    await until(stage, () => selector.evaluate().length == 1);
    await settle('$stage transition');
  }

  Future<void> saved(String stage) async {
    final saved = find.byKey(const Key('card-template-saved-message'));
    final error = find.byKey(const Key('card-template-save-error'));
    await until(stage, () =>
        saved.evaluate().length == 1 || error.evaluate().isNotEmpty);
    await settle('$stage transition');
  }

  Future<void> tap(String stage, Finder target) async {
    await until('$stage exists', () => target.evaluate().length == 1);
    await tester.ensureVisible(target);
    final visible = target.hitTestable();
    await until('$stage enabled and current', () {
      if (visible.evaluate().length != 1) {
        return false;
      }
      final element = tester.element(visible);
      if (ModalRoute.of(element)?.isCurrent != true) {
        return false;
      }
      return switch (element.widget) {
        ButtonStyleButton button => button.onPressed != null,
        IconButton button => button.onPressed != null,
        _ => true,
      };
    });
    await tester.tap(visible);
    await tester.pump();
  }

  Future<void> close(CollectionRuntime runtime) async {
    try {
      await runtime.close();
      if (runtime.storage != null || runtime.openProfileId != null) {
        throw StateError('Actual template fixture owner did not close.');
      }
    } catch (_) {
      _unresolved = true;
      rethrow;
    }
  }

  Future<void> dispose(CollectionRuntime? runtime, Directory? directory) async {
    await tester.pumpWidget(const SizedBox.shrink());
    if (_unresolved) {
      debugPrint('SQLite template rename fixture retained: unresolved receipt');
      return;
    }
    if (runtime != null) {
      await action('close template fixture', () => close(runtime));
    }
    if (directory != null) {
      await action('remove closed template fixture', () async {
        await directory.delete(recursive: true);
      });
    }
  }

  Future<void> run(
    Future<void> Function() body, {
    required Future<void> Function() cleanup,
  }) async {
    (Object, StackTrace)? primary;
    try {
      await body();
    } catch (error, stack) {
      primary = (error, stack);
    }
    try {
      await cleanup();
    } catch (error, stack) {
      if (primary == null) {
        Error.throwWithStackTrace(error, stack);
      }
      debugPrint('SQLite template rename fixture retained: cleanup failed');
    }
    if (primary case final error?) {
      Error.throwWithStackTrace(error.$1, error.$2);
    }
  }
}
