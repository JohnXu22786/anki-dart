/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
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

Map<String, Object> _raw(Database db, {bool allowReal = false}) {
  final result = <String, Object>{};
  for (final (table, order) in _tables) {
    final columns = db.select('PRAGMA main.table_info($table)')
        .map((row) => row['name'] as String).toList(growable: false);
    expect(columns, isNotEmpty, reason: table);
    String quoted(String column) => '"${column.replaceAll('"', '""')}"';
    final projection = columns.expand((column) {
      final name = quoted(column);
      return [
        'typeof($name)',
        allowReal ? "CASE WHEN typeof($name)='real' THEN $name ELSE hex(CAST($name AS BLOB)) END"
            : 'hex(CAST($name AS BLOB))',
      ];
    }).join(',');
    final rows = db.select('SELECT $projection FROM main.$table ORDER BY $order');
    expect(rows.length,
        db.select('SELECT count(*) FROM main.$table').single.columnAt(0));
    // The disposable fixture uses canonical non-numeric text. Do not count
    // a lossy REAL-to-text conversion as exact raw evidence.
    for (final row in rows) {
      for (var index = 0; index < columns.length; index++) {
        expect(row.columnAt(index * 2), isIn([
          'null', 'integer', 'text', 'blob', if (allowReal) 'real',
        ]),
            reason: '$table.${columns[index]}');
      }
    }
    result[table] = {
      'columns': columns,
      'rows': [
        for (final row in rows)
          [
            for (var index = 0; index < columns.length; index++)
              (row.columnAt(index * 2),
                row.columnAt(index * 2) == 'real' && allowReal
                    ? _realBits(row.columnAt(index * 2 + 1) as double)
                    : row.columnAt(index * 2 + 1)),
          ],
      ],
    };
  }
  return result;
}

String _realBits(double value) {
  expect(value.isFinite, isTrue);
  final data = ByteData(8)..setFloat64(0, value, Endian.big);
  return data.buffer.asUint8List().map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

Map<String, Object> _cold(String path, {bool allowReal = false}) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    expect(db.select('PRAGMA quick_check').single.columnAt(0), 'ok');
    return _raw(db, allowReal: allowReal);
  } finally {
    db.close();
  }
}

final class _RealNoteFixture {
  _RealNoteFixture({bool normalWal = false, bool injectFlush = false})
      : directory = io.Directory.systemTemp.createTempSync(
          'anki-note-field-receipt-',
        ) {
    runtime = CollectionRuntime(
      locationForProfile: (_) async => path,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (filename) => db = sqlite3.open(filename),
        mediaStorage: DirectoryCollectionMediaStorage(media.parent),
        flush: injectFlush ? () { onFlush?.call(); } : null,
      ),
      optionsForProfile: normalWal
          ? (_) => CollectionSqliteOptions(configureConnection: (db) {
              if (!db.autocommit ||
                  db.select('PRAGMA main.journal_mode=DELETE').single.columnAt(0) != 'delete' ||
                  db.select('PRAGMA main.locking_mode=NORMAL').single.columnAt(0) != 'normal') {
                throw StateError('Disposable dual-handle mode transition failed.');
              }
              db.select('SELECT name FROM main.sqlite_schema');
              if (db.select('PRAGMA main.journal_mode=WAL').single.columnAt(0) != 'wal' ||
                  db.select('PRAGMA main.locking_mode').single.columnAt(0) != 'normal' ||
                  db.select('PRAGMA main.journal_mode').single.columnAt(0) != 'wal' ||
                  !db.autocommit) {
                throw StateError('Disposable dual-handle WAL mode not confirmed.');
              }
            })
          : null,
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
  void Function()? onFlush;

  String get path => '${directory.path}/collection.anki2';
  io.File get media => io.File('${directory.path}/collection.media/fixture.png');
  CollectionSqliteStorage get storage => runtime.storage!;

  Future<void> seed({List<String> fields = _originalFields, bool canonicalTagRegistered = false}) async {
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
      ..setField(0, fields[0])
      ..setField(1, fields[1])
      ..tags.addAll(_originalTags)
      ..prepareForUpdate(basic, normalizeText: false);
    await storage.addNote(note);
    noteId = note.id;
    if (canonicalTagRegistered) {
      db.execute('INSERT OR IGNORE INTO main.tags(tag,usn,collapsed) VALUES(?, -1, 1)', [_originalTags.single]);
    }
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
  Future<NoteEditorContent> loadReceipt() => editor.loadOrdinaryNote(noteId);

  Future<void> reopen() async {
    if (!_closed || retain) throw StateError('The prior note owner did not close.');
    _closed = false;
    await runtime.openOrCreate(ProfileId.defaultId,
      callbacks: (owner) => appCollectionOpenCallbacks(owner, AppLocalizationsEn()));
  }

  Future<(Int64, Int64)> addSecondNote() async {
    final basic = (await storage.getNotetypesByIds([models.NotetypeId(basicId)])).single;
    final note = models.Note.newNote(basic, randomU64: () => BigInt.from(2))
      ..setField(0, 'Unrelated front')
      ..setField(1, 'Unrelated back')
      ..prepareForUpdate(basic, normalizeText: false);
    await storage.addNote(note);
    final cardId = await storage.addCard(models.Card.newCard(
      noteId: note.id, templateIdx: 0, deckId: Int64.ONE, due: 55,
    ));
    return (note.id, cardId);
  }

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

  bool get editorSettled {
    if (!editorCurrent) return false;
    final route = ModalRoute.of(tester.element(field(0)))!;
    final animation = route.animation;
    final secondary = route.secondaryAnimation;
    return (animation == null || animation.status == AnimationStatus.completed) &&
        (secondary == null || (secondary.status == AnimationStatus.dismissed && secondary.value == 0));
  }

  bool get editorReady =>
      editorSettled &&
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
      editorSettled &&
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

  int currentSavedSnackbars() {
    var count = 0;
    for (final element in find.byType(SnackBar).hitTestable().evaluate()) {
      if (ModalRoute.of(element)?.isCurrent != true) continue;
      final instance = find.byElementPredicate((candidate) => identical(candidate, element));
      if (find.descendant(of: instance, matching: saved).evaluate().length == 1) {
        count++;
      }
    }
    return count;
  }

  Future<({int errors, int announcements, int globalPeak, bool returnedHome})>
      saveOnce() async {
    var announcements = 0;
    var globalPeak = 0;
    final watch = Stopwatch()..start();
    Duration? homeSince;
    try {
      await tap('single actual note Save', save);
      await until('actual terminal note Save result', () {
        final textCount = saved.evaluate().length;
        if (textCount > globalPeak) globalPeak = textCount;
        final currentCount = currentSavedSnackbars();
        if (currentCount > announcements) announcements = currentCount;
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
        globalPeak: globalPeak,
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
          final actualSaved = outcome.globalPeak;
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
          expect(outcome.announcements, 0);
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
      final actualSaved = outcome.globalPeak;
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
        debugPrint('Fresh ABA Save current SnackBar=${freshOutcome.announcements} global text peak=${freshOutcome.globalPeak}');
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
        expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
        expect(f.storage.canRedoCollectionOperation, isFalse);
      }
      await ui.finish();
      final cold = _cold(f.path);
      final coldMedia = f.mediaObservation();
      debugPrint('Actual note field receipt A-B-A closed source: '
          'coldMatchesFinal=${equals(finalRaw).matches(cold, {})} freshSaved=${fresh != null}');
      expect(actualError, 1);
      expect(actualSaved, 0);
      expect(outcome.announcements, 0);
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
      debugPrint('Fresh positive Save current SnackBar=${outcome.announcements} global text peak=${outcome.globalPeak}');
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
      expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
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

  test('guarded no-op preserves actual redo and same live receipt can save', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final baseline = f.raw();
      final schedule = f.originalSchedule();
      final converted = await f.convert(f.reversedId);
      _verifyConversion(f, converted, f.reversedId, false, schedule, baseline);
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), baseline);
      final current = await f.loadReceipt();
      final receipt = current.ordinarySave!;
      final history = f.history();
      expect(history.$3, isTrue);
      await receipt.save(current.values, current.tags, () {});
      expect(f.raw(), baseline);
      expect(f.history(), history);
      f.expectBoundMedia(await f.boundMedia());
      await receipt.save(_freshFields, current.tags, () {});
      final actual = await f.load();
      expect(actual.values, _freshFields);
      expect(actual.notetypeId, current.notetypeId);
      expect(actual.tags, current.tags);
      expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
      expect(f.originalSchedule(), schedule);
      final finalRaw = f.raw();
      for (final table in ['cards', 'revlog', 'fields', 'templates', 'notetypes']) {
        expect(finalRaw[table], baseline[table], reason: table);
      }
      final after = f.history();
      await expectLater(receipt.save(_staleFields, current.tags, () {}), throwsStateError);
      expect(f.raw(), finalRaw);
      expect(f.history(), after);
      f.expectBoundMedia(await f.boundMedia());
      f.expectMedia(f.mediaObservation());
      await f.close();
      expect(_cold(f.path), finalRaw);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  test('unrelated same-type note Save and real card review retain current note authority', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final (otherId, otherCard) = await f.addSecondNote();
      final first = await f.loadReceipt();
      final other = await f.independent.loadOrdinaryNote(otherId);
      final version = f.db.select('PRAGMA main.data_version').single.columnAt(0);
      const otherFields = ['Independent other note', 'Other changed back'];
      await other.ordinarySave!.save(otherFields, other.tags, () {});
      final afterOther = await f.independent.loadNote(otherId);
      expect(afterOther.values, otherFields);
      expect(afterOther.notetypeId, f.basicId);
      final previousReview = (await f.storage.getCard(otherCard))!;
      final reviewCount = f.db.select('SELECT count(*) FROM revlog WHERE cid=?',
          [otherCard.toInt()]).single.columnAt(0) as int;
      final answered = await f.storage.answerCard(
        cardId: otherCard,
        rating: scheduler.CardAnswer_Rating.GOOD,
        millisecondsTaken: 100,
        baseContext: models.ReviewSchedulingContext(),
        loadBalancerEnabled: false,
        answerTiming: f.storage.answerTimingForNow(),
      );
      expect(answered.id, otherCard);
      expect(answered.reps, greaterThan(previousReview.reps));
      expect(f.db.select('SELECT count(*) FROM revlog WHERE cid=?',
          [otherCard.toInt()]).single.columnAt(0), reviewCount + 1);
      expect(f.db.select('PRAGMA main.data_version').single.columnAt(0), version);
      final before = f.raw();
      final history = f.history();
      await first.ordinarySave!.save(_freshFields, first.tags, () {});
      expect((await f.load()).values, _freshFields);
      _checkSameNote(await f.independent.loadNote(otherId), afterOther);
      expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
      final finalRaw = f.raw();
      for (final table in ['cards', 'revlog', 'fields', 'templates', 'notetypes']) {
        expect(finalRaw[table], before[table], reason: table);
      }
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      expect(_cold(f.path), finalRaw);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });



  test('receipt captured at B does not revive after actual owned Undo and Redo', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final atA = f.raw();
      final schedule = f.originalSchedule();
      final converted = await f.convert(f.reversedId);
      _verifyConversion(f, converted, f.reversedId, false, schedule, atA);
      final oldB = await f.loadReceipt();
      final atB = f.raw();
      final guard = f.storage.captureOwnedCollectionReplayGuard(
        f.storage.collectionUndoGeneration,
      );
      expect(guard, isNotNull);
      final undone = await f.storage.replayOwnedCollectionOperation(
        guard!, ownerIsCurrent: () => true,
      );
      expect(undone.persistenceConfirmed, isTrue);
      expect(undone.next, isNotNull);
      expect(f.raw(), atA);
      expect((await f.load()).notetypeId, f.basicId);
      final redone = await f.storage.replayOwnedCollectionOperation(
        undone.next!, ownerIsCurrent: () => true,
      );
      expect(redone.persistenceConfirmed, isTrue);
      expect(redone.next, isNotNull);
      expect(f.raw(), atB);
      _checkSameNote(await f.load(), oldB);
      final history = f.history();
      await expectLater(oldB.ordinarySave!.save(_staleFields, oldB.tags, () {}), throwsStateError);
      expect(f.raw(), atB);
      expect(f.history(), history);
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      expect(_cold(f.path), atB);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  test('new same-note content makes an old ordinary document stale before write', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final old = await f.loadReceipt();
      final independent = await f.independent.loadOrdinaryNote(f.noteId);
      await independent.ordinarySave!.save(_independentFields, _independentTags, () {});
      final current = await f.load();
      expect(current.values, _independentFields);
      expect(current.tags, _independentTags);
      expect(current.notetypeId, f.basicId);
      final before = f.raw();
      final history = f.history();
      await expectLater(old.ordinarySave!.save(_staleFields, old.tags, () {}), throwsStateError);
      expect(f.raw(), before);
      expect(f.history(), history);
      _checkSameNote(await f.load(), current);
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      expect(_cold(f.path), before);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  test('actual stored note removal and replacement cannot reuse its old receipt', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final old = await f.loadReceipt();
      final original = (await f.storage.getNote(f.noteId))!;
      final initial = f.raw();
      // Exercise actual low-level collection APIs used by import and
      // restoration; this is not asserted to be a user-facing conversion.
      await f.storage.removeNote(f.noteId);
      expect(await f.storage.getNote(f.noteId), isNull);
      await f.storage.addOrUpdateNote(original);
      final restored = await f.load();
      _checkSameNote(restored, old);
      expect(f.raw(), initial);
      final before = f.raw();
      final history = f.history();
      await expectLater(old.ordinarySave!.save(_staleFields, old.tags, () {}), throwsStateError);
      expect(f.raw(), before);
      expect(f.history(), history);
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      expect(_cold(f.path), before);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  test('queued actual ordinary receipt refuses a conversion before lock admission', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final old = await f.loadReceipt();
      final owner = f.storage;
      final entered = Completer<void>();
      final release = Completer<void>();
      final started = Completer<void>();
      (Object, StackTrace)? blockerFailure, saveFailure;
      final blocker = f.runtime.withCapturedSqliteCollection(
        ProfileId.defaultId, owner, (_) async {
          entered.complete();
          await release.future;
        },
      ).then<void>((_) {}, onError: (Object error, StackTrace stack) {
        blockerFailure = (error, stack);
      });
      Future<void>? queued;
      Map<String, Object>? before;
      (int, int, bool)? history;
      NoteEditorContent? converted;
      try {
        await entered.future.timeout(const Duration(seconds: 8));
        queued = Future<void>.sync(() => old.ordinarySave!.save(
          _staleFields, old.tags, () {
            if (!started.isCompleted) started.complete();
          },
        )).then<void>((_) {}, onError: (Object error, StackTrace stack) {
          saveFailure = (error, stack);
        });
        await started.future.timeout(const Duration(seconds: 8));
        // Actual independent conversion uses its original storage transaction
        // while the old save is still waiting for the runtime lease.
        final source = f.raw();
        final schedule = f.originalSchedule();
        final result = await f.convert(f.reversedId);
        _verifyConversion(f, result, f.reversedId, false, schedule, source);
        converted = result.$2;
        before = f.raw();
        history = f.history();
      } finally {
        release.complete();
        try {
          await Future.wait<void>([blocker, ?queued]).timeout(const Duration(seconds: 8));
        } catch (_) {
          f.retain = true;
          rethrow;
        }
      }
      if (blockerFailure case final failure?) {
        Error.throwWithStackTrace(failure.$1, failure.$2);
      }
      final actual = await f.load();
      final after = f.raw();
      final afterHistory = f.history();
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      final cold = _cold(f.path);
      expect(saveFailure?.$1, isA<StateError>());
      _checkSameNote(actual, converted);
      expect(after, before);
      expect(afterHistory, history);
      expect(cold, before);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });



  test('actual guarded write rollback preserves primary, raw rows and redo', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final initial = f.raw();
      await f.convert(f.reversedId);
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), initial);
      final current = await f.loadReceipt();
      final receipt = current.ordinarySave!;
      final history = f.history();
      expect(history.$3, isTrue);
      final primaryRefusal = StateError('Actual route authority refused after note SQL.');
      var observedWrite = false;
      Object? failure;
      try {
        await receipt.save(_freshFields, current.tags, () {
          if (!f.db.autocommit &&
              f.db.select('SELECT flds FROM main.notes WHERE id=?',
                [f.noteId.toInt()]).single.columnAt(0) == _freshFields.join('\x1f')) {
            observedWrite = true;
            throw primaryRefusal;
          }
        });
      } catch (error) {
        failure = error;
      }
      expect(observedWrite, isTrue);
      expect(failure, same(primaryRefusal));
      expect(f.db.autocommit, isTrue);
      expect(f.storage.ordinaryNoteSourceUsable, isTrue);
      expect(f.raw(), initial);
      expect(f.history(), history);
      f.expectBoundMedia(await f.boundMedia());
      await receipt.save(_freshFields, current.tags, () {});
      expect((await f.load()).values, _freshFields);
      expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
      final committed = f.raw();
      await f.close();
      expect(_cold(f.path), committed);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  test('unsupported actual note trigger cannot write collateral rows', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final (otherId, _) = await f.addSecondNote();
      final other = await f.independent.loadNote(otherId);
      final current = await f.loadReceipt();
      f.db.execute(
        'CREATE TEMP TRIGGER receipt_collateral AFTER UPDATE ON main.notes '
        'WHEN NEW.id=${f.noteId.toInt()} BEGIN UPDATE notes SET flags=42 '
        'WHERE id=${otherId.toInt()}; END',
      );
      final before = f.raw();
      final history = f.history();
      await expectLater(current.ordinarySave!.save(_freshFields, current.tags, () {}), throwsStateError);
      expect(f.raw(), before);
      expect(f.history(), history);
      _checkSameNote(await f.independent.loadNote(otherId), other);
      f.expectBoundMedia(await f.boundMedia());
      f.db.execute('DROP TRIGGER temp.receipt_collateral');
      await f.close();
      expect(_cold(f.path), before);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  for (final target in ['real','integer','text']) {
  test('actual REAL sort value bits and opaque note values are guarded without a text cast: $target terminal cold', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed(fields: const ['1.0000000000000002', 'Numeric front'], canonicalTagRegistered: true);
      // Actual non-model values in the disposable physical source must not
      // be silently replaced by the ordinary editor.
      f.db.execute('UPDATE notes SET flags=7,data=? WHERE id=?',
        ['opaque-fixture-data', f.noteId.toInt()]);
      double fromBits(int bits) {
        final data = ByteData(8)..setUint64(0, bits, Endian.big);
        return data.getFloat64(0, Endian.big);
      }
      (String, String) actualReal() {
        final row = f.db.select('SELECT typeof(sfld),sfld FROM main.notes WHERE id=?',
          [f.noteId.toInt()]).single;
        expect(row.columnAt(0), 'real');
        return (row.columnAt(0) as String, _realBits(row.columnAt(1) as double));
      }
      expect(actualReal(), ('real', '3ff0000000000001'));
      final old = await f.loadReceipt();
      final version = f.db.select('PRAGMA main.data_version').single.columnAt(0);
      // A direct physical fixture mutation, not a user-facing rename.
      // Adjacent REAL values need not have distinct text casts on all
      // SQLite releases; compare their bits, not a decimal representation.
      f.db.execute('UPDATE notes SET sfld=? WHERE id=?',
        [fromBits(0x3ff0000000000002), f.noteId.toInt()]);
      expect(actualReal(), ('real', '3ff0000000000002'));
      expect(f.db.select('PRAGMA main.data_version').single.columnAt(0), version);
      final before = _raw(f.db, allowReal: true);
      final history = f.history();
      await expectLater(old.ordinarySave!.save(_staleFields, old.tags, () {}), throwsStateError);
      expect(actualReal(), ('real', '3ff0000000000002'));
      expect(_raw(f.db, allowReal: true), before);
      expect(f.history(), history);

      final fresh = await f.loadReceipt();
      const realFields = ['-3.141592653589793', 'Numeric new back'];
      await fresh.ordinarySave!.save(realFields, fresh.tags, () {});
      expect((await f.load()).values, realFields);
      expect(actualReal(), ('real', 'c00921fb54442d18'));
      expect(f.storage.collectionUndoChanges.where((change) =>
        change.kind == CollectionUndoChangeKind.noteTags), isEmpty);
      expect(f.storage.collectionUndoChanges.where((change) =>
        change.kind == CollectionUndoChangeKind.note && change.table == 'notes').length, 1);
      final opaque = f.db.select('SELECT flags,data FROM main.notes WHERE id=?',
        [f.noteId.toInt()]).single;
      expect(opaque.values.toList(), [7, 'opaque-fixture-data']);
      expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
      final finalRaw = _raw(f.db, allowReal: true);
      for (final table in ['cards','revlog','fields','templates','notetypes']) {
        expect(finalRaw[table], before[table], reason: table);
      }
      f.expectBoundMedia(await f.boundMedia());
      await f.storage.undoLastCollectionOperation();
      expect(_raw(f.db, allowReal: true), before);
      expect(actualReal(), ('real', '3ff0000000000002'));
      expect(f.storage.canRedoCollectionOperation, isTrue);
      await f.storage.redoLastCollectionOperation();
      expect(_raw(f.db, allowReal: true), finalRaw);
      expect(actualReal(), ('real', 'c00921fb54442d18'));
      var terminalRaw = finalRaw;
      if (target != 'real') {
        final integral = await f.loadReceipt();
        const intFields = ['9223372036854775807', 'Integer sort'];
        await integral.ordinarySave!.save(intFields, integral.tags, () {});
        final intRow = f.db.select('SELECT typeof(sfld),CAST(sfld AS TEXT) FROM main.notes WHERE id=?',
          [f.noteId.toInt()]).single;
        expect(intRow.values.toList(), ['integer','9223372036854775807']);
        terminalRaw = _raw(f.db, allowReal: true);
        if (target == 'text') {
          final text = await f.loadReceipt();
          await text.ordinarySave!.save(_freshFields, text.tags, () {});
          expect(f.db.select('SELECT typeof(sfld) FROM main.notes WHERE id=?',
            [f.noteId.toInt()]).single.columnAt(0), 'text');
          final textRaw = _raw(f.db, allowReal: true);
          expect(terminalRaw, isNot(textRaw));
          terminalRaw = textRaw;
        }
        // All compatible guarded edits must coalesce: one undo restores
        // the earliest adjacent REAL, not the last projected model.
        await f.storage.undoLastCollectionOperation();
        expect(_raw(f.db, allowReal: true), before);
        expect(actualReal(), ('real', '3ff0000000000002'));
        await f.storage.redoLastCollectionOperation();
        expect(_raw(f.db, allowReal: true), terminalRaw);
      }
      f.expectBoundMedia(await f.boundMedia());
      f.expectMedia(f.mediaObservation());
      await f.close();
      expect(_cold(f.path, allowReal: true), terminalRaw);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });
  }

  test('guarded and legacy note history stay separate in both coalescing directions', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed(canonicalTagRegistered: true);
      final initial = f.raw();
      final history = f.history();
      final first = await f.loadReceipt();
      await first.ordinarySave!.save(_freshFields, first.tags, () {});
      final guarded = f.raw();
      await f.editor.saveNote(f.noteId, _independentFields, first.tags);
      final legacy = f.raw();
      final next = await f.loadReceipt();
      await next.ordinarySave!.save(_staleFields, next.tags, () {});
      final last = f.raw();
      expect(f.history(), (history.$1 + 3, history.$2 + 3, false));
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), legacy);
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), guarded);
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), initial);
      await f.storage.redoLastCollectionOperation();
      expect(f.raw(), guarded);
      await f.storage.redoLastCollectionOperation();
      expect(f.raw(), legacy);
      await f.storage.redoLastCollectionOperation();
      expect(f.raw(), last);
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      expect(_cold(f.path), last);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  test('guarded note edits with new tags or cards retain separate exact history', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      await f.convert(f.clozeId);
      final before = f.raw();
      final first = await f.loadReceipt();
      final cardsBefore = f.cardIds();
      final newFields = ['{{c1::New front}} {{c2::New sibling}}', 'back'];
      final newTags = [...first.tags, 'new-fixture'];
      await first.ordinarySave!.save(newFields, newTags, () {});
      final added = f.raw();
      expect(f.cardIds().length, cardsBefore.length + 1);
      expect(f.cardIds(), containsAll(cardsBefore));
      final next = await f.loadReceipt();
      await next.ordinarySave!.save(
        ['{{c1::Changed front}} {{c2::New sibling}}','back'],
        next.tags, () {});
      final last = f.raw();
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), added);
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), before);
      await f.storage.redoLastCollectionOperation();
      expect(f.raw(), added);
      await f.storage.redoLastCollectionOperation();
      expect(f.raw(), last);
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      expect(_cold(f.path), last);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  test('conflict in a later coalesced inverse rolls back the whole actual chain', () async {
    final f = _RealNoteFixture();
    CollectionSqliteStorage? direct;
    (Object, StackTrace)? primary;
    try {
      await f.seed(canonicalTagRegistered: true);
      final before = f.raw();
      final oldMod = f.db.select('SELECT mod FROM main.col').single.columnAt(0) as int;
      await f.close();
      // A real existing-storage clock injection makes the first operation
      // change col.mod and the second operation leave col.mod exactly
      // unchanged. Both actual SQL mutations occur within the same genuine
      // note coalescing interval, not a simulated history or fake callback.
      final fixed = oldMod + 5000;
      final opened = await CollectionSqliteStorage.open(
        driver: CollectionSqliteDriver(
          openDatabase: (filename) => f.db = sqlite3.open(filename),
          mediaStorage: DirectoryCollectionMediaStorage(f.media.parent),
        ),
        location: f.path, nowMillis: () => fixed,
      );
      direct = opened;
      expect(f.raw(), before);
      Future<void> save(List<String> fields) async {
        final source = await opened.captureOrdinaryNoteSource(f.noteId, verifyOwner: () {});
        final edited = source.note;
        edited.fieldsMut().setAll(0, fields);
        final admission = SqliteOrdinaryNoteSaveAdmission(source: source, verifyOwner: () {});
        final result = await opened.updateExistingNote(edited, ordinaryAdmission: admission);
        expect(result.changed, isTrue);
        final readback = await opened.captureOrdinaryNoteSource(f.noteId,
          verifyOwner: () {}, includeWriteSideRows: true);
        expect(admission.matchesReadback(readback), isTrue);
      }
      await save(_independentFields);
      final firstRaw = f.raw();
      expect(f.db.select('SELECT mod FROM main.col').single.columnAt(0), fixed);
      await save(_freshFields);
      final finalRaw = f.raw();
      expect(f.db.select('SELECT mod FROM main.col').single.columnAt(0), fixed);
      expect(firstRaw['col'], finalRaw['col']);
      expect(firstRaw['notes'], isNot(finalRaw['notes']));
      // Only the earlier inverse owns the col change. The most recent
      // inverse can genuinely write the note before the earlier inverse
      // encounters this independently changed real collection stamp.
      f.db.execute('UPDATE main.col SET mod=?', [fixed + 1]);
      final conflict = f.raw();
      final hadRedo = opened.canRedoCollectionOperation;
      final realUpdates = <SqliteUpdate>[];
      final observation = f.db.updatesSync.listen(realUpdates.add);
      try {
        await expectLater(opened.undoLastCollectionOperation(), throwsStateError);
      } finally {
        await observation.cancel();
      }
      expect(realUpdates.where((event) => event.tableName == 'notes' &&
        event.kind == SqliteUpdateKind.update && event.rowId == f.noteId.toInt()).length, 1);
      expect(f.raw(), conflict);
      expect(opened.canRedoCollectionOperation, hadRedo);
      expect(f.db.autocommit, isTrue);
      f.db.execute('UPDATE main.col SET mod=?', [fixed]);
      expect(f.raw(), finalRaw);
      // One actual Undo returns the pre-first full physical rows: genuine
      // coalescing proved, the failed earlier attempt did not lose history.
      await opened.undoLastCollectionOperation();
      expect(f.raw(), before);
      await opened.redoLastCollectionOperation();
      expect(f.raw(), finalRaw);
      final names = (await opened.listMedia()).toList()..sort();
      final media = await opened.readMedia('fixture.png');
      final bytes = await media!.expand((chunk) => chunk).toList();
      f.expectBoundMedia((names, bytes, sha256.convert(bytes).toString()));
      await opened.close();
      direct = null;
      expect(_cold(f.path), finalRaw);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      if (direct != null) {
        try {
          await direct.close().timeout(const Duration(seconds: 12));
        } catch (error, stack) {
          f.retain = true;
          if (primary == null) Error.throwWithStackTrace(error, stack);
        }
      }
      await _disposeDirect(f, primary);
    }
  });

  for (final condition in ['zero-id', 'duplicate-id', 'noncanonical-config', 'blob-sort', 'extra-note-column','text-sfld-affinity','reordered-notes','reordered-fields']) {
    testWidgets('readable old ordinary note rejects unsupported $condition writes without hiding the document', (tester) async {
      final f = _RealNoteFixture();
      final ui = _NoteFixtureAsync(tester, f);
      (Object, StackTrace)? primary;
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(600, 820));
      try {
        await ui.action('seed true readable old collection', f.seed);
        if (condition == 'extra-note-column') {
          f.db.execute('ALTER TABLE main.notes ADD COLUMN unsupported_fixture TEXT');
          expect(f.db.select('PRAGMA main.table_xinfo(notes)')
            .any((row) => row['name'] == 'unsupported_fixture'), isTrue);
        } else if (const ['text-sfld-affinity','reordered-notes','reordered-fields'].contains(condition)) {
          // Disposable physical legacy schema: preserve logical raw rows and
          // indexes, vary only declaration affinity or column positions.
          final table = condition == 'reordered-fields' ? 'fields' : 'notes';
          final tempName = '${table}_layout_fixture';
          final beforeColumns = f.db.select('PRAGMA main.table_xinfo($table)')
            .map((row) => row['name'] as String).toList();
          final ddl = f.db.select("SELECT sql FROM main.sqlite_schema WHERE type='table' AND name=?", [table]).single['sql'] as String;
          final indexes = f.db.select("SELECT sql FROM main.sqlite_schema WHERE type='index' AND tbl_name=? AND sql IS NOT NULL", [table])
            .map((row) => row['sql'] as String).toList();
          final copy = switch (condition) {
            'reordered-notes' => 'CREATE TABLE $tempName (id INTEGER PRIMARY KEY, mid INTEGER NOT NULL, guid TEXT NOT NULL, mod INTEGER NOT NULL, usn INTEGER NOT NULL, tags TEXT NOT NULL, flds TEXT NOT NULL, sfld INTEGER NOT NULL, csum INTEGER NOT NULL, flags INTEGER NOT NULL, data TEXT NOT NULL)',
            'reordered-fields' => 'CREATE TABLE $tempName (ord INTEGER NOT NULL, ntid INTEGER NOT NULL, name TEXT NOT NULL COLLATE unicase, config BLOB NOT NULL, PRIMARY KEY(ntid,ord)) WITHOUT ROWID',
            _ => ddl.replaceFirst(RegExp(r'CREATE TABLE ["`]?notes["`]?',caseSensitive:false),'CREATE TABLE $tempName')
              .replaceFirst(RegExp(r'\bsfld\s+integer\b',caseSensitive:false),'sfld TEXT'),
          };
          if (!copy.contains('CREATE TABLE $tempName')) throw StateError('Actual altered table fixture was not installed.');
          final explicitColumns = beforeColumns.map((name) => '"$name"').join(',');
          f.db.execute('BEGIN EXCLUSIVE');
          try {
            f.db.execute(copy);
            f.db.execute('INSERT INTO $tempName($explicitColumns) SELECT $explicitColumns FROM main.$table');
            f.db.execute('DROP TABLE main.$table');
            f.db.execute('ALTER TABLE $tempName RENAME TO $table');
            for (final index in indexes) { f.db.execute(index); }
            f.db.execute('COMMIT');
          } catch (_) {
            if (!f.db.autocommit) f.db.execute('ROLLBACK');
            rethrow;
          }
          final actual = f.db.select('PRAGMA main.table_xinfo($table)');
          if (condition == 'text-sfld-affinity') {
            expect((actual.singleWhere((row) => row['name'] == 'sfld')['type'] as String).toLowerCase(),'text');
          } else {
            final names = actual.map((row) => row['name'] as String).toList();
            expect(names.toSet(), beforeColumns.toSet());
            expect(names, isNot(beforeColumns));
          }
        } else if (condition == 'blob-sort') {
          f.db.execute('UPDATE main.notes SET sfld=? WHERE id=?',
            [Uint8List.fromList([49,50]),f.noteId.toInt()]);
          expect(f.db.select('SELECT typeof(sfld) FROM main.notes WHERE id=?',
            [f.noteId.toInt()]).single.columnAt(0), 'blob');
        } else {
          final type = (await ui.real('actual type source',
            () => f.storage.getNotetypesByIds([models.NotetypeId(f.basicId)]))).single;
          final config = type.fields[1].config.deepCopy();
          if (condition == 'zero-id') {
            config.id = Int64.ZERO;
          } else if (condition == 'duplicate-id') {
            config.id = type.fields[0].config.id;
          }
          final bytes = config.writeToBuffer();
          final stored = condition == 'noncanonical-config'
            ? Uint8List.fromList([...bytes,...bytes]) : bytes;
          f.db.execute('UPDATE main.fields SET config=? WHERE ntid=? AND ord=1',
              [stored, f.basicId.toInt()]);
          expect(f.db.updatedRows, 1);
        }
        final expected = await ui.real('actual legacy readable note', f.load);
        final scoped = await ui.real('unsupported ordinary source returns read-only document',f.loadReceipt);
        expect(scoped.ordinarySave, isNull);
        expect(scoped.values, expected.values);
        expect(scoped.labels, expected.labels);
        expect(scoped.tags, expected.tags);
        final before = f.raw();
        final history = f.history();
        await ui.mount();
        await ui.openEditor(expected);
        expect(tester.widget<TextField>(ui.field(0)).enabled, isTrue);
        expect(tester.widget<TextField>(ui.field(1)).enabled, isTrue);
        expect(find.byKey(const Key('note-editor-ordinary-save-unavailable')), findsOneWidget);
        expect(tester.widget<FilledButton>(ui.save).onPressed, isNull);
        await ui.tap('actual cancel read-only ordinary editor',
          find.widgetWithText(TextButton, AppLocalizationsEn().noteEditorCancel));
        await ui.until('return to actual original route', () => ui.homeCurrent);
        expect(f.raw(), before);
        expect(f.history(), history);
        await ui.checkBoundMedia('unsupported route leaves bound media unchanged');
        await ui.finish();
        expect(_cold(f.path), before);
        f.expectMedia(f.mediaObservation());
      } catch (error, stack) {
        primary = (error, stack);
        rethrow;
      } finally {
        await ui.cleanup(primary);
      }
    });
  }




  for (final table in ['notes','fields']) {
    testWidgets('actual TEMP $table shadow cannot supply ordinary editor content or authority', (tester) async {
      final f = _RealNoteFixture();
      final ui = _NoteFixtureAsync(tester, f);
      (Object, StackTrace)? primary;
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(600, 820));
      try {
        await ui.action('seed real main note before actual TEMP shadow', f.seed);
        final old = await ui.real('authentic main receipt',f.loadReceipt);
        final main = f.raw();
        final history = f.history();
        f.db.execute('CREATE TEMP TABLE $table AS SELECT * FROM main.$table');
        if (table == 'notes') {
          f.db.execute('UPDATE temp.notes SET flds=? WHERE id=?', ['Shadow front\x1fShadow back',f.noteId.toInt()]);
        } else {
          f.db.execute('UPDATE temp.fields SET name=? WHERE ntid=? AND ord=0',['Shadow field',f.basicId.toInt()]);
        }
        final shadow = f.db.select('SELECT * FROM temp.$table ORDER BY rowid')
          .map((row) => row.values.toList()).toList();
        final refusal = await ui.real('actual shadow loader and old receipt both refuse', () async {
          Object? loadFailure, saveFailure;
          try { await f.loadReceipt(); } catch(error) { loadFailure=error; }
          try { await old.ordinarySave!.save(_staleFields, old.tags, () {}); }
          catch(error) { saveFailure=error; }
          return (loadFailure,saveFailure);
        });
        expect(refusal.$1,isA<StateError>());
        expect(refusal.$2,isA<StateError>());
        expect(f.raw(),main);
        expect(f.history(),history);
        expect(f.db.select('SELECT * FROM temp.$table ORDER BY rowid')
          .map((row) => row.values.toList()).toList(),shadow);
        await ui.mount();
        await ui.tap('real ordinary entry with actual TEMP shadow',ui.home);
        await ui.until('explicit true original load-error route', () =>
          find.text(AppLocalizationsEn().noteEditorLoadError).hitTestable().evaluate().length==1);
        expect(ui.field(0), findsNothing);
        expect(ui.save, findsNothing);
        expect(find.text('Shadow front'),findsNothing);
        expect(find.text('Shadow field'),findsNothing);
        expect(f.raw(),main);
        expect(f.history(),history);
        // Removing the controlled disposable shadow cannot turn an earlier
        // failed load into authority. User explicitly opens a fresh source.
        f.db.execute('DROP TABLE temp.$table');
        await ui.tap('actual explicit reload after removing shadow',
          find.widgetWithText(FilledButton,AppLocalizationsEn().tryAgain));
        await ui.until('real fresh ordinary fields and Save', () => ui.editorReady);
        expect(ui.currentDraft(),old.values);
        expect(tester.widget<TextField>(ui.field(0)).decoration!.labelText,old.labels[0]);
        await ui.enterFields(_freshFields);
        final result = await ui.saveOnce();
        expect(result.errors,0);
        expect(result.announcements,1);
        expect(result.returnedHome,isTrue);
        final actual = await ui.real('new genuine main readback',f.load);
        expect(actual.values,_freshFields);
        final saved=f.raw();
        expect(f.history(),(history.$1+1,history.$2+1,false));
        for (final table in ['cards','revlog','fields','templates','notetypes']) {
          expect(saved[table],main[table],reason:table);
        }
        await ui.checkBoundMedia('actual same owner media after shadow removal');
        await ui.finish();
        expect(_cold(f.path),saved);
        f.expectMedia(f.mediaObservation());
      } catch(error,stack) {
        primary=(error,stack);
        rethrow;
      } finally {
        await ui.cleanup(primary);
      }
    });
  }

  testWidgets('actual SQLite Image Occlusion existing editor keeps its genuine special read and Save', (tester) async {
    final f = _RealNoteFixture();
    final ui = _NoteFixtureAsync(tester,f);
    (Object,StackTrace)? primary;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(600,820));
    try {
      await ui.action('seed real SQLite and actual media',f.seed);
      final type = (await ui.real('real stock types', () async => f.storage.getNotetypesByIds(await f.storage.getAllNotetypeIds()))).singleWhere((type) => type.isImageOcclusion);
      const values = ['{{c1::image-occlusion:rect:left=.1:top=.1:width=.2:height=.2}}','fixture.png','Header','Extra','Comment'];
      expect(type.fields.length,values.length);
      final ioNote = models.Note.newNote(type,randomU64: () => BigInt.from(7));
      for (final (index,value) in values.indexed) {ioNote.setField(index,value);}
      ioNote.prepareForUpdate(type,normalizeText:false);
      await ui.action('actual IO note insert',() => f.storage.addNote(ioNote));
      f.noteId=ioNote.id;
      final card = await ui.real('actual IO card insert',() => f.storage.addCard(models.Card.newCard(
        noteId:ioNote.id,templateIdx:0,deckId:Int64.ONE,due:51)));
      final old=await ui.real('legacy genuine existing IO data',f.load);
      final read=await ui.real('ordinary entry keeps actual IO special reader',f.loadReceipt);
      expect(read.ordinarySave,isNull);
      expect(read.isImageOcclusion,isTrue);
      expect(read.isCloze,old.isCloze);
      expect(read.notetypeId,old.notetypeId);
      expect(read.imageFieldIndex,old.imageFieldIndex);
      expect(read.imageFieldIndex,1);
      expect(read.labels,old.labels);
      expect(read.values,old.values);
      expect(read.tags,old.tags);
      expect(read.fieldInputLocales,old.fieldInputLocales);
      expect(read.availableTags,old.availableTags);
      expect(read.noteTypes.map((type) => (type.id,type.name)).toList(),
        old.noteTypes.map((type) => (type.id,type.name)).toList());
      final before=f.raw();
      final history=f.history();
      await ui.mount();
      await ui.tap('genuine existing IO editor',ui.home);
      final mask = find.widgetWithText(OutlinedButton, AppLocalizationsEn().maskEdit);
      final unavailable = find.byKey(const Key('note-editor-ordinary-save-unavailable'));
      // The actual ListView builds its top controls/fields and bottom
      // controls in separate lazy children. Verify the top first rather
      // than requiring an offscreen bottom Save to already be mounted.
      await ui.until('actual IO fields and top special mask action', () =>
        ui.editorSettled && mask.evaluate().length == 1 &&
        read.values.indexed.every((entry) => ui.field(entry.$1).evaluate().length == 1));
      await tester.ensureVisible(mask);
      await ui.until('actual top special mask action enabled and current', () {
        final visible = mask.hitTestable();
        return visible.evaluate().length == 1 &&
          ModalRoute.of(tester.element(visible))?.isCurrent == true &&
          tester.widget<OutlinedButton>(visible).onPressed != null;
      });
      expect(unavailable, findsNothing);
      expect(tester.widget<OutlinedButton>(mask).onPressed, isNotNull);
      for (final (index,value) in read.values.indexed) {
        final field = tester.widget<TextField>(ui.field(index));
        expect(field.controller!.text, value);
        expect(field.decoration!.labelText, read.labels[index]);
        expect(field.enabled, isTrue);
        expect(field.readOnly, isFalse);
      }
      final scrollState = Scrollable.of(tester.element(ui.field(2)), axis: Axis.vertical);
      final root = find.byElementPredicate((element) => identical(element, scrollState.context));
      expect(root, findsOneWidget);
      expect(find.ancestor(of: root, matching: find.byType(ListView)), findsOneWidget);
      expect(scrollState.widget.axisDirection, AxisDirection.down);
      final route = ModalRoute.of(scrollState.context);
      expect(route?.isCurrent, isTrue);
      debugPrint('Actual IO top: mask visible=1 fields=${read.values.length} save mounted=${ui.save.evaluate().length} offset=${scrollState.position.pixels}');
      await tester.ensureVisible(ui.field(2));
      await tester.enterText(ui.field(2), 'Changed actual IO header');
      await tester.pump();
      expect(tester.widget<TextField>(ui.field(2)).controller!.text, 'Changed actual IO header');
      bool bottomReady() {
        final visible = ui.save.hitTestable();
        return route?.isCurrent == true && visible.evaluate().length == 1 &&
            ModalRoute.of(tester.element(visible)) == route &&
            tester.widget<FilledButton>(visible).onPressed != null;
      }
      final scrollWatch = Stopwatch()..start();
      for (var step = 0; step < 12 &&
          scrollWatch.elapsed < const Duration(seconds: 8) && !bottomReady(); step++) {
        expect(route?.isCurrent, isTrue);
        expect(root, findsOneWidget);
        final rect = tester.getRect(root);
        // Use the ListView's own padding gutter, not an inner multiline
        // TextField scrollable, for each real bounded gesture.
        await tester.dragFrom(Offset(rect.right - 8, rect.center.dy), const Offset(0, -150));
        await tester.pump(const Duration(milliseconds: 100));
      }
      debugPrint('Actual IO bottom: offset=${scrollState.position.pixels}/${scrollState.position.maxScrollExtent} mask mounted=${mask.evaluate().length} save mounted=${ui.save.evaluate().length} ready=${bottomReady()}');
      expect(bottomReady(), isTrue, reason: 'actual IO bottom Save reached by bounded root ListView scrolling');
      expect(unavailable, findsNothing);
      final outcome=await ui.saveOnce();
      expect(outcome.errors,0);
      expect(outcome.announcements,1);
      expect(outcome.returnedHome,isTrue);
      final saved=await ui.real('actual IO save readback',f.load);
      final expected=[...read.values]..[2]='Changed actual IO header';
      expect(saved.values,expected);
      expect(saved.isImageOcclusion,isTrue);
      expect(saved.notetypeId,type.id.value);
      expect(f.cardIds(),[card.toInt()]);
      final raw=f.raw();
      for(final unchanged in ['cards','revlog','fields','templates','notetypes']) {
        expect(raw[unchanged],before[unchanged],reason:unchanged);
      }
      expect(f.history(),(history.$1+1,history.$2+1,false));
      await ui.checkBoundMedia('unchanged real IO image media');
      await ui.finish();
      expect(_cold(f.path),raw);
      f.expectMedia(f.mediaObservation());
    } catch(error,stack) {
      primary=(error,stack);
      rethrow;
    } finally {
      await ui.cleanup(primary);
    }
  });

  test('ordinary Save streams every actual tag while preserving parent casing and unrelated raw data', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed(canonicalTagRegistered: true);
      f.db.execute('BEGIN EXCLUSIVE');
      try {
        for (var i=0;i<4096;i++) {
          f.db.execute('INSERT INTO main.tags(tag,usn,collapsed,config) VALUES(?,?,?,?)',
            ['unrelated-fixture-$i', i, i%2, i%3==0 ? Uint8List.fromList([0,255,i%256]) : null]);
        }
        f.db.execute('INSERT INTO main.tags(tag,usn,collapsed,config) VALUES(?,?,?,?)',
          ['Folder',17,0,Uint8List.fromList([0,1,255])]);
        f.db.execute('COMMIT');
      } catch (_) {
        if (!f.db.autocommit) f.db.execute('ROLLBACK');
        rethrow;
      }
      final original = f.raw();
      final originalTagText = f.db.select('SELECT tags FROM main.notes WHERE id=?',
        [f.noteId.toInt()]).single.columnAt(0);
      final count = f.db.select('SELECT count(*) FROM main.tags').single.columnAt(0) as int;
      final receipt = await f.loadReceipt();
      final watch = Stopwatch()..start();
      await receipt.ordinarySave!.save(_freshFields, [...receipt.tags,'folder::Child'], () {});
      debugPrint('Actual full ordinary tag scan count=$count elapsed=${watch.elapsedMilliseconds}ms');
      final actual = await f.load();
      expect(actual.tags, contains('Folder::Child'));
      expect(f.db.select('SELECT count(*) FROM main.tags').single.columnAt(0),count+1);
      expect(f.db.select("SELECT typeof(config),hex(config),usn,collapsed FROM main.tags WHERE tag COLLATE BINARY='Folder'").single.values.toList(),
        ['blob','0001FF',17,0]);
      final after = f.raw();
      final actualTagText = f.db.select('SELECT tags FROM main.notes WHERE id=?',
        [f.noteId.toInt()]).single.columnAt(0);
      expect(actualTagText, isNot(originalTagText));
      void expectTagDisclosure(List<CollectionUndoChange> history, {required bool inverse}) {
        final note = history.singleWhere((change) =>
          change.table == 'notes' && change.kind == CollectionUndoChangeKind.note);
        final tags = history.singleWhere((change) =>
          change.table == 'notes' && change.kind == CollectionUndoChangeKind.noteTags);
        final addedTag = history.singleWhere((change) =>
          change.table == 'tags' && change.kind == CollectionUndoChangeKind.tag);
        expect(note.operation, SqliteUpdateKind.update);
        expect(tags.variant, CollectionUndoChangeVariant.tagsUpdated);
        expect(tags.operation, note.operation);
        expect(tags.columns, note.columns);
        expect(tags.before, note.before);
        expect(tags.after, note.after);
        final id = note.columns.indexOf('id');
        final tag = note.columns.indexOf('tags');
        expect((note.before?[id] ?? note.after?[id]).toString(), f.noteId.toString());
        expect(note.before![tag], inverse ? actualTagText : originalTagText);
        expect(note.after![tag], inverse ? originalTagText : actualTagText);
        expect(addedTag.operation, inverse ? SqliteUpdateKind.delete : SqliteUpdateKind.insert);
        final tagRow = inverse ? addedTag.before! : addedTag.after!;
        expect(tagRow[addedTag.columns.indexOf('tag')], 'Folder::Child');
      }
      expectTagDisclosure(f.storage.collectionUndoChanges, inverse: false);
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), original);
      expectTagDisclosure(f.storage.collectionRedoChanges, inverse: true);
      await f.storage.redoLastCollectionOperation();
      expect(f.raw(), after);
      expectTagDisclosure(f.storage.collectionUndoChanges, inverse: false);
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      expect(_cold(f.path), after);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  test('actual postcommit card mutation before readback expires ordinary receipt', () async {
    final f = _RealNoteFixture(injectFlush: true);
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final old = await f.loadReceipt();
      final original = f.raw();
      final history = f.history();
      final version = f.db.select('PRAGMA main.data_version').single.columnAt(0);
      var injected = 0;
      f.onFlush = () {
        if (injected != 0) return;
        final fields = f.db.select('SELECT flds FROM main.notes WHERE id=?',
          [f.noteId.toInt()]).single.columnAt(0);
        if (!f.db.autocommit || fields != _freshFields.join('\x1f')) return;
        f.db.execute('UPDATE main.cards SET due=due+1 WHERE id=?',
            [f.originalCardId]);
        if (f.db.updatedRows != 1) throw StateError('Actual postcommit card write absent.');
        injected++;
      };
      await expectLater(old.ordinarySave!.save(_freshFields, old.tags, () {}),
        throwsA(isA<NoteEditorOrdinarySaveUnconfirmed>()));
      expect(injected, 1);
      expect((await f.load()).values, _freshFields);
      expect(f.db.select('PRAGMA main.data_version').single.columnAt(0), version);
      expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
      final changed = f.raw();
      expect(changed['notes'], isNot(original['notes']));
      expect(changed['cards'], isNot(original['cards']));
      expect(changed['revlog'], original['revlog']);
      await expectLater(old.ordinarySave!.save(_staleFields, old.tags, () {}),
        throwsStateError);
      expect(f.raw(), changed);
      expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
      expect(injected, 1);
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      expect(_cold(f.path), changed);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });

  test('physical external A-B-A commits expire receipt and guarded lock blocks second writer', () async {
    final f = _RealNoteFixture(normalWal: true);
    Database? second;
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final old = await f.loadReceipt();
      Object? ownerVersion() => f.db.select('PRAGMA main.data_version').single.columnAt(0);
      final initialVersion = ownerVersion();
      expect(f.db.select('PRAGMA main.locking_mode').single.columnAt(0), 'normal');
      expect(f.db.select('PRAGMA main.journal_mode').single.columnAt(0), 'wal');
      final physical = sqlite3.open(f.path, mode: OpenMode.readWrite);
      second = physical;
      registerUnicaseCollation(physical);
      physical.execute('PRAGMA busy_timeout=0');
      expect(physical.select('PRAGMA main.locking_mode').single.columnAt(0), 'normal');
      expect(physical.select('PRAGMA main.journal_mode').single.columnAt(0), 'wal');
      String pathOf(Database db) => io.File(db.select('PRAGMA database_list')
        .singleWhere((row) => row['name'] == 'main')['file'] as String)
        .resolveSymbolicLinksSync();
      expect(pathOf(f.db), io.File(f.path).resolveSymbolicLinksSync());
      expect(pathOf(physical), pathOf(f.db));
      final before = f.raw();
      final history = f.history();
      void externalMid(Int64 id) {
        physical.execute('BEGIN IMMEDIATE');
        try {
          physical.execute('UPDATE main.notes SET mid=? WHERE id=?',
              [id.toInt(), f.noteId.toInt()]);
          expect(physical.updatedRows, 1);
          expect(physical.select('SELECT mid FROM main.notes WHERE id=?',
              [f.noteId.toInt()]).single.columnAt(0), id.toInt());
          physical.execute('COMMIT');
        } finally {
          if (!physical.autocommit) physical.execute('ROLLBACK');
        }
      }

      externalMid(f.reversedId);
      expect((await f.load()).notetypeId, f.reversedId);
      final bVersion = ownerVersion();
      expect(bVersion, isNot(initialVersion));
      externalMid(f.basicId);
      expect((await f.load()).notetypeId, f.basicId);
      final restoredVersion = ownerVersion();
      expect(restoredVersion, isNot(bVersion));
      expect(restoredVersion, isNot(initialVersion));
      expect(f.raw(), before);
      expect(_raw(physical), before);
      await expectLater(
        old.ordinarySave!.save(_staleFields, old.tags, () {}),
        throwsStateError,
      );
      expect(f.raw(), before);
      expect(f.history(), history);
      f.expectBoundMedia(await f.boundMedia());

      final current = await f.loadReceipt();
      var busyChecks = 0;
      var sawChangedUnderLock = false;
      void checkHeldLock() {
        if (f.db.autocommit) return;
        final currentFields = f.db.select('SELECT flds FROM main.notes WHERE id=?',
          [f.noteId.toInt()]).single.columnAt(0);
        if (currentFields == _freshFields.join('\x1f') && f.history() == history) {
          sawChangedUnderLock = true;
        }
        var began = false;
        try {
          physical.execute('BEGIN IMMEDIATE');
          began = true;
        } on SqliteException catch (error) {
          expect(error.resultCode, isIn([5, 6]));
          busyChecks++;
        } finally {
          if (!physical.autocommit) physical.execute('ROLLBACK');
        }
        if (began) throw StateError('Physical second writer entered guarded transaction.');
      }
      await current.ordinarySave!.save(_freshFields, current.tags, checkHeldLock);
      expect(busyChecks, greaterThan(1));
      expect(sawChangedUnderLock, isTrue);
      expect((await f.load()).values, _freshFields);
      expect(ownerVersion(), restoredVersion);
      expect(f.history(), (history.$1 + 1, history.$2 + 1, false));
      final finalRaw = f.raw();
      // Actual second writer can enter and write exactly after outer commit.
      physical.execute('BEGIN IMMEDIATE');
      try {
        physical.execute('UPDATE main.notes SET tags=? WHERE id=?',
          [' physical_writer_control ', f.noteId.toInt()]);
        expect(physical.updatedRows, 1);
        expect(physical.select('SELECT tags FROM main.notes WHERE id=?',
          [f.noteId.toInt()]).single.columnAt(0), ' physical_writer_control ');
      } finally {
        physical.execute('ROLLBACK');
      }
      expect(_raw(physical), finalRaw);
      expect(f.raw(), finalRaw);
      expect(ownerVersion(), restoredVersion);
      physical.close();
      second = null;
      f.expectBoundMedia(await f.boundMedia());
      await f.close();
      expect(_cold(f.path), finalRaw);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      try {
        second?.close();
      } catch (error, stack) {
        f.retain = true;
        if (primary == null) Error.throwWithStackTrace(error, stack);
      } finally {
        await _disposeDirect(f, primary);
      }
    }
  });

  testWidgets('actual covered route cannot revive a queued ordinary existing Save', (tester) async {
    final f = _RealNoteFixture();
    final ui = _NoteFixtureAsync(tester, f);
    (Object, StackTrace)? primary;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(600, 820));
    try {
      await ui.action('seed actual route fixture', f.seed);
      final old = await ui.real('load actual original note', f.load);
      await ui.mount();
      await ui.openEditor(old);
      await ui.enterFields(_staleFields);
      final before = f.raw();
      final history = f.history();
      final entered = Completer<void>();
      final release = Completer<void>();
      Future<void>? blocker;
      (Object, StackTrace)? blockerFailure;
      var done = false;
      try {
        final admitted = await tester.runAsync(() async {
          blocker = f.runtime.withCapturedSqliteCollection(
            ProfileId.defaultId, f.storage, (_) async {
              entered.complete();
              await release.future;
            },
          ).then<void>((_) { done = true; },
              onError: (Object error, StackTrace stack) {
            blockerFailure = (error, stack);
            done = true;
          });
          return true;
        });
        expect(admitted, isTrue);
        await ui.until('actual held existing-note owner lease', () => entered.isCompleted || done);
        expect(entered.isCompleted, isTrue);
        expect(done, isFalse);
        await ui.tap('one actual queued Save', ui.save);
        await ui.until('actual Save pending behind owner lease', () =>
            ui.save.evaluate().length == 1 &&
            tester.widget<FilledButton>(ui.save).onPressed == null);
        expect(f.raw(), before);
        expect(f.history(), history);
        final navigator = Navigator.of(tester.element(ui.field(0)));
        const overlay = Key('actual-note-save-cover');
        unawaited(navigator.push<void>(MaterialPageRoute(
          builder: (_) => const Scaffold(body: Text('Cover actual note', key: overlay)),
        )));
        final covered = find.byKey(overlay);
        await ui.until('actual covered editor route', () =>
            covered.evaluate().length == 1 &&
            ModalRoute.of(tester.element(covered))?.isCurrent == true);
        navigator.pop();
        await ui.until('actual editor route returned', () =>
            ui.editorCurrent && covered.evaluate().isEmpty);
      } finally {
        if (!release.isCompleted) release.complete();
        if (blocker != null) {
          try {
            await ui.until('actual held lease released', () => done);
            final joined = await tester.runAsync(() async {
              await blocker!.timeout(const Duration(seconds: 8));
              return true;
            });
            expect(joined, isTrue);
          } catch (_) {
            f.retain = true;
            rethrow;
          }
        }
      }
      if (blockerFailure case final failure?) {
        Error.throwWithStackTrace(failure.$1, failure.$2);
      }
      await ui.until('actual returned stale Save refused', () =>
          ui.editorReady && ui.error.evaluate().length == 1);
      expect(ui.saved, findsNothing);
      expect(ui.currentDraft(), _staleFields);
      expect(f.raw(), before);
      expect(f.history(), history);
      await ui.checkBoundMedia('actual route refusal media');
      await ui.discardDirty(_staleFields);
      await ui.finish();
      expect(_cold(f.path), before);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await ui.cleanup(primary);
    }
  });

  testWidgets('committed ordinary note flush response loss cannot replay; reopen is explicit', (tester) async {
    final f = _RealNoteFixture(injectFlush: true);
    final ui = _NoteFixtureAsync(tester, f);
    (Object, StackTrace)? primary;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(600, 820));
    try {
      await ui.action('seed lost ordinary response fixture', f.seed);
      final old = await ui.real('load actual independent old receipt', f.loadReceipt);
      await ui.mount();
      await ui.openEditor(old);
      await ui.enterFields(_independentFields);
      final before = f.raw();
      final history = f.history();
      String physicalFields() => f.db.select(
        'SELECT hex(flds) FROM main.notes WHERE id=?', [f.noteId.toInt()],
      ).single.columnAt(0) as String;
      final initial = physicalFields();
      var lost = 0;
      String? committedBytes;
      f.onFlush = () {
        if (lost != 0) return;
        final actual = physicalFields();
        if (actual == initial || !f.db.autocommit) return;
        committedBytes = actual;
        lost++;
        throw StateError('Actual committed ordinary note driver response lost.');
      };
      await ui.tap('one actual ordinary Save with lost response', ui.save);
      final unconfirmed = find.text(
        'The note save could not be confirmed. Copy unsaved text, then cancel and reopen the note before saving again.',
      );
      await ui.until('actual unconfirmed note Save disables replay', () =>
          ui.editorCurrent && unconfirmed.evaluate().length == 1 &&
          ui.save.evaluate().length == 1 &&
          tester.widget<FilledButton>(ui.save).onPressed == null);
      expect(lost, 1);
      expect(committedBytes, physicalFields());
      expect(committedBytes, isNot(initial));
      expect(f.db.autocommit, isTrue);
      expect(ui.saved, findsNothing);
      expect(ui.currentDraft(), _independentFields);
      final actual = await ui.real('actual committed note readback', f.load);
      expect(actual.values, _independentFields);
      final committed = f.raw();
      expect(committed['notes'], isNot(before['notes']));
      for (final table in ['cards','revlog','fields','templates','notetypes']) {
        expect(committed[table], before[table], reason: table);
      }
      final committedHistory = f.history();
      expect(committedHistory, (history.$1 + 1, history.$2 + 1, false));
      final rejected = await ui.real('actual old receipt replay refused', () async {
        try {
          await old.ordinarySave!.save(_staleFields, old.tags, () {});
          return false;
        } on StateError {
          return true;
        }
      });
      expect(rejected, isTrue);
      expect(f.raw(), committed);
      expect(f.history(), committedHistory);
      await ui.checkBoundMedia('actual committed-response media');
      await ui.discardDirty(_independentFields);
      await ui.openEditor(actual);
      await ui.enterFields(_freshFields);
      final outcome = await ui.saveOnce();
      expect(outcome.errors, 0);
      expect(outcome.announcements, 1);
      expect(outcome.returnedHome, isTrue);
      final fresh = await ui.real('actual explicit reopen Save readback', f.load);
      expect(fresh.values, _freshFields);
      final finalRaw = f.raw();
      expect(f.history(), (committedHistory.$1 + 1, committedHistory.$2 + 1, false));
      expect(lost, 1);
      await ui.checkBoundMedia('actual fresh after lost response media');
      await ui.finish();
      expect(_cold(f.path), finalRaw);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      f.onFlush = null;
      await ui.cleanup(primary);
    }
  });

  test('failed actual ordinary source lock release poisons old owner until true close', () async {
    final f = _RealNoteFixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final old = await f.loadReceipt();
      final owner = f.storage;
      final before = f.raw();
      final history = f.history();
      final original = StateError('Actual source refused after read-lock admission.');
      var consumed = 0;
      Object? failure;
      try {
        await owner.captureOrdinaryNoteSource(f.noteId, verifyOwner: () {
          if (!f.db.autocommit) {
            consumed++;
            f.db.execute('ROLLBACK');
            throw original;
          }
        });
      } catch (error) {
        failure = error;
      }
      expect(consumed, 1);
      expect(failure, isA<SqliteOrdinaryNoteUnconfirmed>());
      final unconfirmed = failure as SqliteOrdinaryNoteUnconfirmed;
      expect(unconfirmed.cause, same(original));
      expect(unconfirmed.releaseFailure, isA<SqliteException>());
      expect(unconfirmed.releaseStack, isNotNull);
      expect(owner.ordinaryNoteSourceUsable, isFalse);
      expect(f.db.autocommit, isTrue);
      await expectLater(old.ordinarySave!.save(_staleFields, old.tags, () {}),
          throwsA(isA<NoteEditorOrdinarySaveUnconfirmed>()));
      expect(f.raw(), before);
      expect(f.history(), history);
      await f.close();
      expect(_cold(f.path), before);
      await f.reopen();
      expect(f.storage, isNot(same(owner)));
      expect(f.storage.ordinaryNoteSourceUsable, isTrue);
      final current = await f.loadReceipt();
      await current.ordinarySave!.save(_freshFields, current.tags, () {});
      expect((await f.load()).values, _freshFields);
      final committed = f.raw();
      await f.close();
      expect(_cold(f.path), committed);
      f.expectMedia(f.mediaObservation());
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await _disposeDirect(f, primary);
    }
  });
  test(
    'A01-03 and ordinary note Save share actual SQLite history and queued ownership',
    () async {
      for (final queued in [false, true]) {
        final f = _RealNoteFixture(injectFlush: true);
        (Object, StackTrace)? primary;
        final events = <String>[];
        final flushRows = <Map<String, Object>>[];
        StreamSubscription<SqliteUpdate>? observation;
        Future<void> stopObservation() async {
          final active = observation;
          if (active == null) return;
          observation = null;
          try {
            await active.cancel();
          } catch (_) {
            f.retain = true;
            rethrow;
          }
        }

        try {
          await f.seed(canonicalTagRegistered: true);
          await f.addSecondNote();
          final repo = CollectionDeckPickerRepository(f.runtime);
          await repo.createDeck('Joined Parent');
          await repo.createDeck('Joined Parent::Child');
          final selected = f.db.select(
            'SELECT id FROM main.decks WHERE name=?',
            ['Joined Parent'],
          ).single;
          final deckId = Int64.parseInt(selected['id'].toString());
          final owner = f.storage;
          final collapse = repo.captureDeckCollapse(
            deckId,
            visibleProfileId: ProfileId.defaultId.value,
          )!;
          expect(collapse.ownerCurrent(), isTrue);
          bool collapsed() =>
              owner.decks.getDeck(deckId)!.common.studyCollapsed;
          if (collapsed()) {
            await collapse.toggle(collapse.ownerCurrent);
          }
          expect(collapsed(), isFalse);
          final initial = f.raw();
          final schedule = f.originalSchedule();
          final initialCommon = owner.decks.getDeck(deckId)!.common.deepCopy();
          final original = await f.loadReceipt();
          final originalFields = List<String>.of(original.values);
          expect(originalFields, _originalFields);
          expect(original.ordinarySave, isNotNull);

          // The pinned sqlite3 update stream reports actual writes without
          // introducing triggers or changing the schema. Its public event
          // has kind/tableName/rowId, but no database-name field. Confirm this
          // fixture has no attached database or same-named temporary objects.
          expect(
            f.db
                .select('PRAGMA database_list')
                .map((row) => row['name'])
                .toSet(),
            everyElement(isIn(['main', 'temp'])),
          );
          expect(
            f.db.select(
              "SELECT name FROM temp.sqlite_schema WHERE name IN ('notes','decks')",
            ),
            isEmpty,
          );
          observation = f.db.updatesSync.listen((event) {
            if (event.tableName != 'notes' && event.tableName != 'decks') {
              return;
            }
            final table = event.tableName == 'notes' ? 'note' : 'deck';
            // Keep all IDs and kinds: an unexpected insert/delete or write to
            // another note/deck must not disappear from the exact trace.
            final kind = event.kind == SqliteUpdateKind.update
                ? ''
                : event.kind.name + ':';
            events.add(kind + table + ':' + event.rowId.toString());
          });
          f.onFlush = () {
            expect(f.runtime.storage, same(owner));
            expect(f.db.autocommit, isTrue);
            events.add('flush');
            flushRows.add(f.raw());
          };
          Future<void> saveFresh(
            NoteEditorContent source,
            List<String> values,
          ) => source.ordinarySave!.save(values, source.tags, () {
            if (!collapse.ownerCurrent()) {
              throw StateError('Joined fixture owner changed');
            }
          });
          void expectCollapsedRows(
            Map<String, Object> before,
            Map<String, Object> after,
          ) {
            _expectJoinedRawDelta(before, after, 'decks', deckId, const {
              'common',
              'mtime_secs',
              'usn',
            });
            final current = owner.decks.getDeck(deckId)!;
            expect(current.id, deckId);
            expect(current.common.studyCollapsed, isTrue);
            expect(
              current.common.browserCollapsed,
              initialCommon.browserCollapsed,
            );
            final expected = initialCommon.deepCopy()..studyCollapsed = true;
            expect(current.common.writeToBuffer(), expected.writeToBuffer());
            final persisted = f.db.select(
              'SELECT common,usn FROM main.decks WHERE id=?',
              [deckId.toInt()],
            ).single;
            expect(persisted['common'], expected.writeToBuffer());
            expect(persisted['usn'], -1);
          }

          void expectNoteRows(
            Map<String, Object> before,
            Map<String, Object> after,
          ) {
            _expectJoinedRawDelta(before, after, 'notes', f.noteId, const {
              'flds',
              'sfld',
              'csum',
              'mod',
              'usn',
            });
            expect(f.originalSchedule(), schedule);
          }

          if (!queued) {
            // Real guarded save followed by real owned Undo yields an actual
            // redo guard. Collapse must invalidate that history, not replay it.
            await saveFresh(original, _freshFields);
            final edited = f.raw();
            expectNoteRows(initial, edited);
            expect((await f.load()).values, _freshFields);
            expect(owner.canUndoCollectionOperation, isTrue);
            expect(owner.canRedoCollectionOperation, isFalse);
            final oldUndo = owner.captureOwnedCollectionReplayGuard(
              owner.collectionUndoGeneration,
            );
            expect(oldUndo, isNotNull);
            final undone = await f.runtime.withCapturedSqliteCollection(
              ProfileId.defaultId,
              owner,
              (storage) => storage.replayOwnedCollectionOperation(
                oldUndo!,
                ownerIsCurrent: collapse.ownerCurrent,
              ),
            );
            expect(undone.persistenceConfirmed, isTrue);
            expect(undone.next, isNotNull);
            expect(owner.canRedoCollectionOperation, isTrue);
            expect(f.raw(), initial);
            expect((await f.load()).values, originalFields);

            events.clear();
            flushRows.clear();
            await collapse.toggle(collapse.ownerCurrent);
            final atCollapse = f.raw();
            expectCollapsedRows(initial, atCollapse);
            expect(events, ['deck:' + deckId.toString(), 'flush']);
            expect(flushRows, [atCollapse]);
            expect(owner.canUndoCollectionOperation, isFalse);
            expect(owner.canRedoCollectionOperation, isFalse);
            expect(owner.collectionUndoChanges, isEmpty);
            expect(owner.collectionRedoChanges, isEmpty);
            expect(
              owner.captureOwnedCollectionReplayGuard(
                owner.collectionUndoGeneration,
              ),
              isNull,
            );
            final afterCollapseHistory = f.history();
            for (final stale in [oldUndo!, undone.next!]) {
              await expectLater(
                f.runtime.withCapturedSqliteCollection(
                  ProfileId.defaultId,
                  owner,
                  (storage) => storage.replayOwnedCollectionOperation(
                    stale,
                    ownerIsCurrent: collapse.ownerCurrent,
                  ),
                ),
                throwsStateError,
              );
            }
            expect(f.raw(), atCollapse);
            expect(f.history(), afterCollapseHistory);
            expect(events, ['deck:' + deckId.toString(), 'flush']);
            expect(flushRows, [atCollapse]);

            final next = await f.loadReceipt();
            await saveFresh(next, _staleFields);
            final atSave = f.raw();
            expectNoteRows(atCollapse, atSave);
            expect((await f.load()).values, _staleFields);
            expect(owner.canUndoCollectionOperation, isTrue);
            expect(owner.canRedoCollectionOperation, isFalse);
            final freshUndo = owner.captureOwnedCollectionReplayGuard(
              owner.collectionUndoGeneration,
            );
            expect(freshUndo, isNotNull);
            final replay = await f.runtime.withCapturedSqliteCollection(
              ProfileId.defaultId,
              owner,
              (storage) => storage.replayOwnedCollectionOperation(
                freshUndo!,
                ownerIsCurrent: collapse.ownerCurrent,
              ),
            );
            expect(replay.persistenceConfirmed, isTrue);
            expect(replay.next, isNotNull);
            expect(f.raw(), atCollapse);
            expect(collapsed(), isTrue);
            expect(owner.canUndoCollectionOperation, isFalse);
            expect(owner.canRedoCollectionOperation, isTrue);
            final restored = await f.runtime.withCapturedSqliteCollection(
              ProfileId.defaultId,
              owner,
              (storage) => storage.replayOwnedCollectionOperation(
                replay.next!,
                ownerIsCurrent: collapse.ownerCurrent,
              ),
            );
            expect(restored.persistenceConfirmed, isTrue);
            expect(f.raw(), atSave);
            expect(collapsed(), isTrue);
            expect(owner.canUndoCollectionOperation, isTrue);
            expect(owner.canRedoCollectionOperation, isFalse);
          } else {
            // Hold the actual same-runtime owner queue. Both ordinary user
            // capabilities are admitted before release; no direct concurrent
            // calls into the raw storage mutation API.
            final entered = Completer<void>();
            final release = Completer<void>();
            final collapseStarted = Completer<void>();
            final saveStarted = Completer<void>();
            (Object, StackTrace)? blockerFailure, collapseFailure, saveFailure;
            final blocker = f.runtime
                .withCapturedSqliteCollection(ProfileId.defaultId, owner, (
                  _,
                ) async {
                  entered.complete();
                  await release.future;
                })
                .then<void>(
                  (_) {},
                  onError: (Object error, StackTrace stack) {
                    blockerFailure = (error, stack);
                  },
                );
            Future<void>? pendingCollapse, pendingSave;
            (Object, StackTrace)? queueFailure;
            try {
              await entered.future.timeout(const Duration(seconds: 8));
              pendingCollapse = collapse
                  .toggle(() {
                    if (!collapseStarted.isCompleted)
                      collapseStarted.complete();
                    return collapse.ownerCurrent();
                  })
                  .then<void>(
                    (_) {},
                    onError: (Object error, StackTrace stack) {
                      collapseFailure = (error, stack);
                    },
                  );
              await collapseStarted.future.timeout(const Duration(seconds: 8));
              pendingSave = original.ordinarySave!
                  .save(_freshFields, original.tags, () {
                    if (!saveStarted.isCompleted) saveStarted.complete();
                    if (!collapse.ownerCurrent()) {
                      throw StateError('Joined queued save owner changed');
                    }
                  })
                  .then<void>(
                    (_) {},
                    onError: (Object error, StackTrace stack) {
                      saveFailure = (error, stack);
                    },
                  );
              await saveStarted.future.timeout(const Duration(seconds: 8));
              expect(events, isEmpty);
              expect(flushRows, isEmpty);
              expect(f.raw(), initial);
              expect(collapsed(), isFalse);
            } catch (error, stack) {
              queueFailure = (error, stack);
            } finally {
              if (!release.isCompleted) release.complete();
              try {
                await Future.wait<void>([
                  blocker,
                  ?pendingCollapse,
                  ?pendingSave,
                ]).timeout(const Duration(seconds: 8));
              } catch (error, stack) {
                f.retain = true;
                queueFailure ??= (error, stack);
                debugPrint(
                  'Joined owner queue did not settle; retain fixture.',
                );
              }
            }
            for (final failure in [
              queueFailure,
              blockerFailure,
              collapseFailure,
              saveFailure,
            ]) {
              if (failure != null) {
                Error.throwWithStackTrace(failure.$1, failure.$2);
              }
            }
            expect(events, [
              'deck:' + deckId.toString(),
              'flush',
              'note:' + f.noteId.toString(),
              'flush',
            ]);
            expect(flushRows, hasLength(2));
            final afterCollapse = flushRows.first;
            final afterSave = f.raw();
            expectCollapsedRows(initial, afterCollapse);
            expectNoteRows(afterCollapse, afterSave);
            expect(flushRows.last, afterSave);
            expect((await f.load()).values, _freshFields);
            expect(collapsed(), isTrue);
            expect(owner.canUndoCollectionOperation, isTrue);
            expect(owner.canRedoCollectionOperation, isFalse);
            final guard = owner.captureOwnedCollectionReplayGuard(
              owner.collectionUndoGeneration,
            );
            expect(guard, isNotNull);
            final undo = await f.runtime.withCapturedSqliteCollection(
              ProfileId.defaultId,
              owner,
              (storage) => storage.replayOwnedCollectionOperation(
                guard!,
                ownerIsCurrent: collapse.ownerCurrent,
              ),
            );
            expect(undo.persistenceConfirmed, isTrue);
            expect(undo.next, isNotNull);
            expect(f.raw(), afterCollapse);
            expect(owner.canUndoCollectionOperation, isFalse);
            expect(collapsed(), isTrue);
            final redo = await f.runtime.withCapturedSqliteCollection(
              ProfileId.defaultId,
              owner,
              (storage) => storage.replayOwnedCollectionOperation(
                undo.next!,
                ownerIsCurrent: collapse.ownerCurrent,
              ),
            );
            expect(redo.persistenceConfirmed, isTrue);
            expect(f.raw(), afterSave);
            expect(owner.canUndoCollectionOperation, isTrue);
            expect(owner.canRedoCollectionOperation, isFalse);
            expect(collapsed(), isTrue);
          }
          expect(collapse.ownerCurrent(), isTrue);
          expect(f.originalSchedule(), schedule);
          f.expectBoundMedia(await f.boundMedia());
          f.expectMedia(f.mediaObservation());
          final finalRaw = f.raw();
          f.onFlush = null;
          await stopObservation();
          await f.close();
          expect(_cold(f.path), finalRaw);
          f.expectMedia(f.mediaObservation());
        } catch (error, stack) {
          primary = (error, stack);
          rethrow;
        } finally {
          // The actual close flush occurs after the database handle closes.
          // Stop the real observer first, preserving a primary failure and
          // retaining the fixture if observer cancellation is unconfirmed.
          f.onFlush = null;
          (Object, StackTrace)? cancelFailure;
          try {
            await stopObservation();
          } catch (error, stack) {
            cancelFailure = (error, stack);
            debugPrint('Joined SQL update observation did not cancel.');
          } finally {
            await _disposeDirect(f, primary ?? cancelFailure);
          }
          if (primary == null && cancelFailure != null) {
            Error.throwWithStackTrace(cancelFailure.$1, cancelFailure.$2);
          }
        }
      }
    },
  );

}

// Compare the entire physical 12-table snapshot, admitting only the named
// row's explicit metadata/content fields and the singleton collection mod.
void _expectJoinedRawDelta(
  Map<String, Object> before,
  Map<String, Object> after,
  String changedTable,
  Int64 changedId,
  Set<String> allowed,
) {
  expect(after.keys, before.keys);
  final idHex = changedId
      .toString()
      .codeUnits
      .map((unit) => unit.toRadixString(16).padLeft(2, '0').toUpperCase())
      .join();
  for (final table in before.keys) {
    if (table != changedTable && table != 'col') {
      expect(after[table], before[table], reason: table);
      continue;
    }
    final oldTable = before[table]! as Map<String, Object>;
    final newTable = after[table]! as Map<String, Object>;
    final columns = oldTable['columns']! as List<String>;
    expect(newTable['columns'], columns);
    final oldRows = oldTable['rows']! as List;
    final newRows = newTable['rows']! as List;
    expect(newRows, hasLength(oldRows.length));
    final idIndex = columns.indexOf('id');
    expect(idIndex, greaterThanOrEqualTo(0));
    if (table == 'col') expect(oldRows, hasLength(1));
    var matched = 0;
    for (var index = 0; index < oldRows.length; index++) {
      final oldRow = oldRows[index] as List;
      final newRow = newRows[index] as List;
      expect(oldRow, hasLength(columns.length));
      expect(newRow, hasLength(columns.length));
      expect(newRow[idIndex], oldRow[idIndex]);
      final modified = table == 'col' || oldRow[idIndex] == ('integer', idHex);
      if (modified) matched++;
      for (var col = 0; col < columns.length; col++) {
        final allow =
            modified &&
            (table == 'col'
                ? columns[col] == 'mod'
                : allowed.contains(columns[col]));
        if (!allow) {
          expect(newRow[col], oldRow[col], reason: table + '.' + columns[col]);
          continue;
        }
        final oldCell = oldRow[col] as (Object?, Object?);
        final newCell = newRow[col] as (Object?, Object?);
        expect(newCell.$1, oldCell.$1);
        if (columns[col] == 'mod' || columns[col] == 'mtime_secs') {
          int integer((Object?, Object?) cell) {
            expect(cell.$1, 'integer');
            final hex = cell.$2! as String;
            return int.parse(
              String.fromCharCodes([
                for (var i = 0; i < hex.length; i += 2)
                  int.parse(hex.substring(i, i + 2), radix: 16),
              ]),
            );
          }

          expect(integer(newCell), greaterThanOrEqualTo(integer(oldCell)));
        }
      }
    }
    expect(matched, 1, reason: table + ' exact modified row');
  }
}

Future<void> _disposeDirect(_RealNoteFixture fixture, (Object, StackTrace)? primary) async {
  try {
    await fixture.dispose();
  } catch (error, stack) {
    if (primary == null) Error.throwWithStackTrace(error, stack);
    debugPrint('Real note field cleanup retained primary: ${error.runtimeType}');
  }
}
