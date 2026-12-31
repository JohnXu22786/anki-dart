/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io' as io;

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

const _tables = [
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
  ('tags', 'tag'),
  ('col', 'id'),
];
const _originalFields = [
  '{{c1::Original front}}<img src="fixture.png">',
  'Original back',
];
const _originalTags = ['original'];
const _independentFields = [
  '{{c1::Independent B front}}<img src="fixture.png">',
  'Independent B back',
];
const _independentTags = ['independent'];
const _staleFields = [
  '{{c1::Unsaved A front}}<img src="fixture.png">',
  'Unsaved A back',
];
const _freshFields = [
  '{{c1::Fresh accepted front}}<img src="fixture.png">',
  'Fresh accepted back',
];
const _mediaBytes = [11, 32, 97, 255, 0];
const _openKey = Key('open-existing-real-note');

Map<String, Object> _raw(Database db) {
  final result = <String, Object>{};
  for (final (table, order) in _tables) {
    final columns = db.select('PRAGMA main.table_info($table)')
        .map((row) => row['name'] as String).toList(growable: false);
    expect(columns, isNotEmpty, reason: table);
    String quoted(String column) => '"${column.replaceAll('"', '""')}"';
    final projection = columns.expand((column) {
      final name = quoted(column);
      return ['typeof($name)', 'hex(CAST($name AS BLOB))'];
    }).join(',');
    final rows = db.select('SELECT $projection FROM main.$table ORDER BY $order');
    expect(rows.length,
        db.select('SELECT count(*) FROM main.$table').single.columnAt(0));
    // The disposable fixture uses canonical non-numeric text. Do not count
    // a lossy REAL-to-text conversion as exact raw evidence.
    for (final row in rows) {
      for (var index = 0; index < columns.length; index++) {
        expect(row.columnAt(index * 2), isIn(['null', 'integer', 'text', 'blob']),
            reason: '$table.${columns[index]}');
      }
    }
    result[table] = {
      'columns': columns,
      'rows': [
        for (final row in rows)
          [
            for (var index = 0; index < columns.length; index++)
              (row.columnAt(index * 2), row.columnAt(index * 2 + 1)),
          ],
      ],
    };
  }
  return result;
}

Map<String, Object> _cold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    expect(db.select('PRAGMA quick_check').single.columnAt(0), 'ok');
    return _raw(db);
  } finally {
    db.close();
  }
}

final class _RealNoteFixture {
  _RealNoteFixture()
      : directory = io.Directory.systemTemp.createTempSync(
          'anki-note-field-receipt-',
        ) {
    runtime = CollectionRuntime(
      locationForProfile: (_) async => path,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (filename) => db = sqlite3.open(filename),
        mediaStorage: DirectoryCollectionMediaStorage(media.parent),
      ),
    );
    editor = CollectionCardBrowserController(runtime);
    independent = CollectionCardBrowserController(runtime);
  }

  final io.Directory directory;
  late final CollectionRuntime runtime;
  late final CollectionCardBrowserController editor;
  late final CollectionCardBrowserController independent;
  late Database db;
  late Int64 noteId, basicId, reversedId, clozeId;
  late int originalCardId;
  late DateTime mediaMtime;
  bool _closed = false;
  bool retain = false;

  String get path => '${directory.path}/collection.anki2';
  io.File get media => io.File('${directory.path}/collection.media/fixture.png');
  CollectionSqliteStorage get storage => runtime.storage!;

  Future<void> seed() async {
    media.parent.createSync(recursive: true);
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (owner) => appCollectionOpenCallbacks(owner, AppLocalizationsEn()),
    );
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final basic = types.singleWhere((type) => type.name == 'Basic');
    basicId = basic.id.value;
    reversedId = types.singleWhere(
      (type) => type.name == 'Basic (and reversed card)',
    ).id.value;
    clozeId = types.singleWhere((type) => type.name == 'Cloze').id.value;
    final note = models.Note.newNote(basic, randomU64: () => BigInt.one)
      ..setField(0, _originalFields[0])
      ..setField(1, _originalFields[1])
      ..tags.addAll(_originalTags)
      ..prepareForUpdate(basic, normalizeText: false);
    await storage.addNote(note);
    noteId = note.id;
    originalCardId = (await storage.addCard(
      models.Card.newCard(
        noteId: noteId,
        templateIdx: 0,
        deckId: Int64.ONE,
        due: 50,
      ),
    )).toInt();
    // A real review-history control: conversion may generate a second card
    // but must not replace the scheduled original card or its revlog.
    db.execute(
      'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
      [originalCardId],
    );
    db.execute(
      'INSERT INTO revlog VALUES (?,?, -1,3,9,4,2500,100,1)',
      [1000, originalCardId],
    );
    media.parent.createSync(recursive: true);
    media.writeAsBytesSync(_mediaBytes);
    mediaMtime = media.lastModifiedSync();
    await runtime.flushPendingWrites();
  }

  Future<NoteEditorContent> load() => editor.loadNote(noteId);

  Future<(NoteEditorContent, NoteEditorContent, List<int>, List<int>)>
      convert(Int64 target) async {
    final original = await independent.loadNote(noteId);
    final info = await independent.prepareConversion(noteId, target);
    final result = await independent.changeExistingNoteType(
      original: original,
      mapping: info.input,
      noteId: noteId,
      newNotetypeId: target,
      fields: _independentFields,
      tags: _independentTags,
    );
    return (
      original,
      result,
      info.input.newFields.toList(),
      info.input.newTemplates.toList(),
    );
  }

  Map<String, Object> raw() => _raw(db);
  (int, int, bool) history() => (
    storage.collectionUndoLastStep,
    storage.collectionUndoGeneration,
    storage.canRedoCollectionOperation,
  );

  List<Object?> originalSchedule() => db.select(
    'SELECT id,nid,did,ord,type,queue,due,ivl,factor,reps,lapses FROM cards WHERE id=?',
    [originalCardId],
  ).single.values.toList();

  List<int> cardIds() => db.select(
    'SELECT id FROM cards WHERE nid=? ORDER BY ord,id',
    [noteId.toInt()],
  ).map((row) => row['id'] as int).toList();

  Future<(List<String>, List<int>?, String?)> boundMedia() async {
    final names = (await storage.listMedia()).toList()..sort();
    final stream = await storage.readMedia('fixture.png');
    if (stream == null) return (names, null, null);
    final bytes = await stream.expand((chunk) => chunk).toList();
    return (names, bytes, sha256.convert(bytes).toString());
  }

  void expectBoundMedia((List<String>, List<int>?, String?) actual) {
    expect(actual.$1, ['fixture.png']);
    expect(actual.$2, _mediaBytes);
    expect(actual.$3, sha256.convert(_mediaBytes).toString());
  }

  (List<int>, String, DateTime) mediaObservation() {
    final bytes = media.readAsBytesSync();
    return (bytes, sha256.convert(bytes).toString(), media.lastModifiedSync());
  }

  void expectMedia((List<int>, String, DateTime) actual) {
    expect(actual.$1, _mediaBytes);
    expect(actual.$2, sha256.convert(_mediaBytes).toString());
    expect(actual.$3, mediaMtime);
  }

  Future<void> close() async {
    if (_closed) return;
    if (retain) throw StateError('Unresolved owner work; retain fixture');
    try {
      await runtime.close();
      if (runtime.storage != null || runtime.openProfileId != null) {
        throw StateError('Actual note owner did not close');
      }
      _closed = true;
    } catch (_) {
      retain = true;
      rethrow;
    }
  }

  Future<void> dispose() async {
    if (retain) {
      debugPrint('Real note field fixture retained: unresolved owner work');
      return;
    }
    await close();
    await directory.delete(recursive: true);
  }
}

class _NoteFixtureAsync {
  _NoteFixtureAsync(this.tester, this.fixture);
  final WidgetTester tester;
  final _RealNoteFixture fixture;

  Future<void> until(String stage, bool Function() ready) async {
    final watch = Stopwatch()..start();
    debugPrint('Real note field fixture: $stage');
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
      if (receipt != null && !completed) {
        fixture.retain = true;
      }
      rethrow;
    }
  }

  Future<void> action(String stage, Future<void> Function() work) async {
    await real(stage, () async {
      await work();
      return true;
    });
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

  Finder field(int ordinal) => find.byKey(Key('note-field-$ordinal'));
  Finder get save => find.byKey(const Key('note-editor-save'));
  Finder get error => find.text(AppLocalizationsEn().noteEditorSaveError);
  Finder get saved => find.text(AppLocalizationsEn().noteEditorSaved);
  Finder get home => find.byKey(_openKey);

  bool get homeCurrent =>
      home.hitTestable().evaluate().length == 1 &&
      ModalRoute.of(tester.element(home))?.isCurrent == true &&
      field(0).evaluate().isEmpty && field(1).evaluate().isEmpty;

  bool get editorCurrent =>
      field(0).evaluate().length == 1 &&
      field(1).evaluate().length == 1 &&
      ModalRoute.of(tester.element(field(0)))?.isCurrent == true;

  bool get editorReady =>
      editorCurrent &&
      tester.widget<TextField>(field(0)).enabled == true &&
      tester.widget<TextField>(field(1)).enabled == true &&
      save.evaluate().length == 1 &&
      tester.widget<FilledButton>(save).onPressed != null &&
      find.descendant(
        of: save,
        matching: find.text(AppLocalizationsEn().noteEditorSave),
      ).evaluate().length == 1;

  Future<void> checkBoundMedia(String stage) async {
    fixture.expectBoundMedia(await real(stage, fixture.boundMedia));
  }

  List<String>? currentDraft() {
    final values = [
      for (var index = 0; index < 2; index++)
        if (field(index).evaluate().length == 1)
          tester.widget<TextField>(field(index)).controller!.text,
    ];
    return values.length == 2 ? values : null;
  }

  Future<void> mount() async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              key: _openKey,
              onPressed: () {
                unawaited(Navigator.of(context).push<void>(MaterialPageRoute(
                  builder: (_) => NoteEditorScreen(
                    port: fixture.editor,
                    noteId: fixture.noteId,
                  ),
                )));
              },
              child: const Text('Open actual note'),
            ),
          ),
        ),
      ),
    ));
  }

  Future<void> openEditor(NoteEditorContent expected) async {
    await tap('open actual existing note', home);
    await until('actual loaded two fields and type', () =>
      editorCurrent &&
      find.byType(DropdownButtonFormField<Int64>).evaluate().length == 1);
    expect(currentDraft(), expected.values);
    expect([
      for (var index = 0; index < 2; index++)
        tester.widget<TextField>(field(index)).decoration!.labelText,
    ], expected.labels);
    expect(tester.widget<DropdownButtonFormField<Int64>>(
      find.byType(DropdownButtonFormField<Int64>),
    ).initialValue, expected.notetypeId);
  }

  Future<void> enterFields(List<String> values) async {
    for (var ordinal = 0; ordinal < values.length; ordinal++) {
      await tester.ensureVisible(field(ordinal));
      await tester.enterText(field(ordinal), values[ordinal]);
      await tester.pump();
    }
    expect(currentDraft(), values);
  }

  Future<({int errors, int announcements, bool returnedHome})> saveOnce() async {
    var announcements = 0;
    final watch = Stopwatch()..start();
    Duration? homeSince;
    try {
      await tap('single actual note Save', save);
      await until('actual terminal note Save result', () {
        final count = saved.evaluate().length;
        if (count > announcements) announcements = count;
        // A Snackbar can be transient during a real pop. Observe it, but
        // do not treat it or an outgoing home widget as terminal.
        if (editorReady && error.evaluate().length == 1) return true;
        if (!homeCurrent) {
          homeSince = null;
          return false;
        }
        final firstHome = homeSince ??= watch.elapsed;
        return announcements > 0 ||
            watch.elapsed - firstHome >= const Duration(milliseconds: 50);
      });
      return (
        errors: error.evaluate().length,
        announcements: announcements,
        returnedHome: homeCurrent,
      );
    } catch (_) {
      // A timed-out actual Save may still own its real operation.
      fixture.retain = true;
      rethrow;
    }
  }

  Future<void> discardDirty(List<String> expected) async {
    final strings = AppLocalizationsEn();
    for (var ordinal = 0; ordinal < expected.length; ordinal++) {
      final editor = tester.widget<TextField>(field(ordinal));
      expect(editor.enabled, isTrue);
      expect(editor.readOnly, isFalse);
    }
    final cancel = find.widgetWithText(TextButton, strings.noteEditorCancel);
    await tap('actual dirty note Cancel', cancel);
    final dialog = find.byType(AlertDialog);
    await until('actual dirty note confirmation', () => dialog.evaluate().length == 1);
    expect(find.descendant(of: dialog, matching: find.text(strings.discardChanges)),
        findsWidgets);
    await tap('keep actual dirty note', find.descendant(
      of: dialog, matching: find.widgetWithText(TextButton, strings.cancel),
    ));
    await until('actual dirty note kept', () => dialog.evaluate().isEmpty);
    expect(currentDraft(), expected);
    await tap('actual dirty note Cancel to discard', cancel);
    await until('actual second discard confirmation', () => dialog.evaluate().length == 1);
    await tap('discard actual dirty note', find.descendant(
      of: dialog, matching: find.widgetWithText(FilledButton, strings.discardChanges),
    ));
    await until('actual note editor closed', () => homeCurrent);
  }

  Future<void> finish() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await action('close actual note fixture', fixture.close);
  }

  Future<void> cleanup((Object, StackTrace)? primary) async {
    try {
      await tester.pumpWidget(const SizedBox.shrink());
      if (!fixture.retain) {
        await action('dispose actual note fixture', fixture.dispose);
      } else {
        debugPrint('Real note field fixture retained: unresolved receipt');
      }
    } catch (error, stack) {
      if (primary == null) {
        Error.throwWithStackTrace(error, stack);
      }
      debugPrint('Real note field cleanup retained primary: ${error.runtimeType}');
    }
  }
}

void _verifyConversion(
  _RealNoteFixture f,
  (NoteEditorContent, NoteEditorContent, List<int>, List<int>) converted,
  Int64 target,
  bool cloze,
  List<Object?> schedule,
  Map<String, Object> initial,
) {
  expect(converted.$1.notetypeId, f.basicId);
  expect(converted.$1.labels, ['Front', 'Back']);
  expect(converted.$1.values, _originalFields);
  expect(converted.$1.tags, _originalTags);
  expect(converted.$2.notetypeId, target);
  expect(converted.$2.labels, cloze ? ['Text', 'Back Extra'] : ['Front', 'Back']);
  expect(converted.$2.values, _independentFields);
  expect(converted.$2.tags, _independentTags);
  expect(converted.$2.isCloze, cloze);
  expect(converted.$3, [0, 1]);
  expect(converted.$4, cloze ? isEmpty : [0, -1]);
  expect(f.originalSchedule(), schedule);
  expect(f.cardIds().first, f.originalCardId);
  expect(f.cardIds(), hasLength(cloze ? 1 : 2));
  expect(f.raw()['revlog'], initial['revlog']);
  f.expectMedia(f.mediaObservation());
}

void _checkSameNote(NoteEditorContent actual, NoteEditorContent expected) {
  expect(actual.notetypeId, expected.notetypeId);
  expect(actual.labels, expected.labels);
  expect(actual.values, expected.values);
  expect(actual.tags, expected.tags);
}

void main() {
  setUp(() {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
  });

  for (final cloze in [false, true]) {
    testWidgets(
      'old existing editor rejects Save after actual conversion to ${cloze ? 'Cloze' : 'Basic reversed with the same labels'}',
      (tester) async {
        final f = _RealNoteFixture();
        final ui = _NoteFixtureAsync(tester, f);
        (Object, StackTrace)? primary;
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.binding.setSurfaceSize(const Size(600, 820));
        try {
          await ui.action('seed actual collection', f.seed);
          await ui.checkBoundMedia('actual collection-bound seed media');
          final old = await ui.real('load original actual note', f.load);
          final owner = f.storage;
          final schedule = f.originalSchedule();
          final initial = f.raw();
          final initialHistory = f.history();
          await ui.mount();
          await ui.openEditor(old);
          await ui.enterFields(_staleFields);

          final target = cloze ? f.clozeId : f.reversedId;
          final converted = await ui.real('independent actual conversion',
              () => f.convert(target));
          _verifyConversion(f, converted, target, cloze, schedule, initial);
          await ui.checkBoundMedia('actual collection-bound converted media');
          expect(identical(f.storage, owner), isTrue);
          expect(f.history().$1, initialHistory.$1 + 1);
          expect(ui.currentDraft(), _staleFields);
          expect(tester.widget<DropdownButtonFormField<Int64>>(
            find.byType(DropdownButtonFormField<Int64>),
          ).initialValue, f.basicId);
          final before = f.raw();
          final history = f.history();

          final outcome = await ui.saveOnce();
          final actualError = outcome.errors;
          final actualSaved = outcome.announcements;
          final actualDraft = ui.currentDraft();
          final actual = await ui.real('read actual note after old Save', f.load);
          final after = f.raw();
          final afterHistory = f.history();
          final mediaAfter = f.mediaObservation();
          await ui.checkBoundMedia('actual collection-bound post-Old-Save media');
          // Preserve actual old behavior even if it erroneously popped the
          // route or saved; never wait only for the hoped-for rejection.
          if (actualError == 1 && actualDraft != null) {
            await ui.discardDirty(actualDraft);
          }
          await ui.finish();
          final cold = _cold(f.path);
          final coldMedia = f.mediaObservation();
          debugPrint('Actual note field receipt conversion=${cloze ? 'Cloze' : 'Basic reversed'} '
              'error=$actualError saved=$actualSaved editorRetained=${actualDraft != null} '
              'storedType=${actual.notetypeId} historyBefore=$history historyAfter=$afterHistory '
              'targetFieldsPreserved=${equals(_independentFields).matches(actual.values, {})} '
              'liveChanged=${[for (final (table, _) in _tables) if (!equals(before[table]).matches(after[table], {})) table]} '
              'coldChanged=${[for (final (table, _) in _tables) if (!equals(before[table]).matches(cold[table], {})) table]}');
          expect(actualError, 1);
          expect(actualSaved, 0);
          expect(outcome.returnedHome, isFalse);
          expect(actualDraft, _staleFields);
          _checkSameNote(actual, converted.$2);
          expect(after, before);
          expect(afterHistory, history);
          expect(cold, before);
          f.expectMedia(mediaAfter);
          f.expectMedia(coldMedia);
          expect(tester.takeException(), isNull);
        } catch (error, stack) {
          primary = (error, stack);
          rethrow;
        } finally {
          await ui.cleanup(primary);
        }
      },
    );
  }

  testWidgets('conversion Undo and Redo never revive an old editor receipt', (tester) async {
    final f = _RealNoteFixture();
    final ui = _NoteFixtureAsync(tester, f);
    (Object, StackTrace)? primary;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(600, 820));
    try {
      await ui.action('seed actual ABA collection', f.seed);
      await ui.checkBoundMedia('actual ABA seed media');
      final old = await ui.real('load original actual ABA note', f.load);
      final owner = f.storage;
      final schedule = f.originalSchedule();
      final initial = f.raw();
      final initialHistory = f.history();
      await ui.mount();
      await ui.openEditor(old);
      await ui.enterFields(_staleFields);

      final converted = await ui.real('actual A to B type conversion',
          () => f.convert(f.reversedId));
      _verifyConversion(f, converted, f.reversedId, false, schedule, initial);
      await ui.checkBoundMedia('actual ABA B media');
      final atB = f.raw();
      expect(f.history().$1, initialHistory.$1 + 1);
      await ui.action('actual conversion Undo', f.storage.undoLastCollectionOperation);
      final undoA = await ui.real('read restored A', f.load);
      _checkSameNote(undoA, old);
      expect(f.raw(), initial);
      expect(f.storage.canRedoCollectionOperation, isTrue);
      await ui.action('actual conversion Redo', f.storage.redoLastCollectionOperation);
      _checkSameNote(await ui.real('read redone B', f.load), converted.$2);
      expect(f.raw(), atB);
      await ui.action('actual conversion second Undo', f.storage.undoLastCollectionOperation);
      final returnedA = await ui.real('read returned A', f.load);
      _checkSameNote(returnedA, old);
      expect(f.raw(), initial);
      expect(f.cardIds(), [f.originalCardId]);
      expect(f.originalSchedule(), schedule);
      expect(identical(f.storage, owner), isTrue);
      expect(ui.currentDraft(), _staleFields);
      await ui.checkBoundMedia('actual ABA restored A media');
      final before = f.raw();
      final history = f.history();
      expect(history.$3, isTrue);
      expect(history.$2, greaterThan(initialHistory.$2));

      final outcome = await ui.saveOnce();
      final actualError = outcome.errors;
      final actualSaved = outcome.announcements;
      final actualDraft = ui.currentDraft();
      final actual = await ui.real('read actual ABA result', f.load);
      final after = f.raw();
      final afterHistory = f.history();
      final mediaAfter = f.mediaObservation();
      await ui.checkBoundMedia('actual ABA post-Old-Save media');
      debugPrint('Actual note field receipt A-B-A: error=$actualError saved=$actualSaved '
          'editorRetained=${actualDraft != null} '
          'restoredFieldsPreserved=${equals(old.values).matches(actual.values, {})} '
          'historyBefore=$history historyAfter=$afterHistory '
          'liveChanged=${[for (final (table, _) in _tables) if (!equals(before[table]).matches(after[table], {})) table]}');
      // A genuine old success is preserved and independently cold-read
      // before the rejection assertion. A real rejection additionally must
      // allow a fresh document on the very same live owner to save normally.
      var finalRaw = after;
      NoteEditorContent? fresh;
      if (actualError == 1 && actualDraft != null &&
          equals(before).matches(after, {}) &&
          afterHistory == history) {
        await ui.discardDirty(actualDraft);
        await ui.openEditor(returnedA);
        expect(identical(f.storage, owner), isTrue);
        await ui.enterFields(_freshFields);
        final freshOutcome = await ui.saveOnce();
        expect(freshOutcome.errors, 0);
        expect(freshOutcome.announcements, 1);
        expect(freshOutcome.returnedHome, isTrue);
        expect(ui.homeCurrent, isTrue);
        fresh = await ui.real('read actual fresh accepted note', f.load);
        await ui.checkBoundMedia('actual ABA fresh saved media');
        finalRaw = f.raw();
        expect(f.originalSchedule(), schedule);
        expect(finalRaw['revlog'], initial['revlog']);
        for (final table in ['cards', 'fields', 'templates', 'notetypes']) {
          expect(finalRaw[table], before[table], reason: table);
        }
        expect(f.history().$1, greaterThan(history.$1));
        expect(f.storage.canRedoCollectionOperation, isFalse);
      }
      await ui.finish();
      final cold = _cold(f.path);
      final coldMedia = f.mediaObservation();
      debugPrint('Actual note field receipt A-B-A closed source: '
          'coldMatchesFinal=${equals(finalRaw).matches(cold, {})} freshSaved=${fresh != null}');
      expect(actualError, 1);
      expect(actualSaved, 0);
      expect(outcome.returnedHome, isFalse);
      expect(actualDraft, _staleFields);
      _checkSameNote(actual, returnedA);
      expect(after, before);
      expect(afterHistory, history);
      expect(fresh, isNotNull);
      final accepted = fresh!;
      expect(accepted.notetypeId, f.basicId);
      expect(accepted.values, _freshFields);
      expect(accepted.tags, _originalTags);
      expect(cold, finalRaw);
      f.expectMedia(mediaAfter);
      f.expectMedia(coldMedia);
      expect(tester.takeException(), isNull);
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await ui.cleanup(primary);
    }
  });

  testWidgets('fresh existing Save after actual conversion retains card IDs and history', (tester) async {
    final f = _RealNoteFixture();
    final ui = _NoteFixtureAsync(tester, f);
    (Object, StackTrace)? primary;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(600, 820));
    try {
      await ui.action('seed genuine positive collection', f.seed);
      await ui.checkBoundMedia('actual positive seed media');
      final initial = f.raw();
      final schedule = f.originalSchedule();
      final converted = await ui.real('actual positive conversion',
          () => f.convert(f.clozeId));
      _verifyConversion(f, converted, f.clozeId, true, schedule, initial);
      await ui.checkBoundMedia('actual positive conversion media');
      final before = f.raw();
      final ids = f.cardIds();
      final history = f.history();
      await ui.mount();
      await ui.openEditor(converted.$2);
      await ui.enterFields(_freshFields);
      final outcome = await ui.saveOnce();
      expect(outcome.errors, 0);
      expect(outcome.announcements, 1);
      expect(outcome.returnedHome, isTrue);
      expect(ui.homeCurrent, isTrue);
      final actual = await ui.real('actual positive readback', f.load);
      expect(actual.notetypeId, f.clozeId);
      expect(actual.labels, ['Text', 'Back Extra']);
      expect(actual.values, _freshFields);
      expect(actual.tags, _independentTags);
      final after = f.raw();
      expect(after['notes'], isNot(before['notes']));
      for (final table in ['cards', 'revlog', 'fields', 'templates', 'notetypes']) {
        expect(after[table], before[table], reason: table);
      }
      expect(f.cardIds(), ids);
      expect(f.originalSchedule(), schedule);
      expect(f.history().$1, greaterThan(history.$1));
      f.expectMedia(f.mediaObservation());
      await ui.checkBoundMedia('actual positive saved media');
      await ui.finish();
      expect(_cold(f.path), after);
      f.expectMedia(f.mediaObservation());
      expect(tester.takeException(), isNull);
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await ui.cleanup(primary);
    }
  });
}
