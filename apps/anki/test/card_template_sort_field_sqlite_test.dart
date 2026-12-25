/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_app/card_browser_screen.dart' show CardBrowserSnapshot;
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

// Run actual collection work in the real zone. A queue request may follow a
// callback attached by a widget, so pump both zones before joining its receipt.
final class _SortFixtureAsync {
  _SortFixtureAsync(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('Sort field fixture: $stage');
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
    debugPrint('Sort field fixture: $stage (start)');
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
      debugPrint('Sort field fixture: $stage (done)');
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
    debugPrint('Sort field fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('Sort field fixture: $stage (tap done)');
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

void main() {
  testWidgets(
    'sort field changes derived SQLite rows, preserves draft and supports exact Undo/Redo',
    (tester) async {
      final previousPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(
        () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
      );
      await tester.binding.setSurfaceSize(const Size(600, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-sort-field-',
      );
      final profile = ProfileId.defaultId;
      final filename = '${directory.path}/collection.anki2';
      late Database db;
      late CollectionRuntime runtime;
      var created = false;
      final fixture = _SortFixtureAsync(tester);
      Future<void> open() => runtime
          .openOrCreate(
            profile,
            callbacks: (storage) =>
                appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
          )
          .then((_) {});
      Map<String, Object> snapshot(Database connection) =>
          _physicalSnapshot(connection);
      Map<String, Object> coldSnapshot() {
        expect(runtime.storage, isNull);
        return _coldSnapshot(filename);
      }

      Future<void> settle() => fixture.settle('editor animation');
      Future<void> tapKey(String value) =>
          fixture.tap(value, find.byKey(Key(value)));
      Widget app(Widget home) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: home,
      );
      late Int64 typeId;
      late Int64 controlId;
      late models.Notetype type;
      final ids = <Int64>[];
      final originalFields = <List<String>>[
        ['A first', '20'],
        ['B middle', '<b>Zulu</b><img src="pic.png">'],
        ['Z last', '3'],
      ];
      var closed = false;
      try {
        final controller = await fixture.real(
          'open, seed and initialize browser',
          () async {
            runtime = CollectionRuntime(
              locationForProfile: (_) async => filename,
              createDriver: () async => CollectionSqliteDriver(
                openDatabase: (path) => db = sqlite3.open(path),
              ),
            );
            created = true;
            await open();
            final storage = runtime.storage!;
            final types = await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            );
            type = types.firstWhere(
              (entry) => entry.name == 'Basic (and reversed card)',
            );
            typeId = type.id.value;
            final control = types.firstWhere((entry) => entry.name == 'Basic');
            expect(type.templates, hasLength(2));
            for (final (index, fields) in originalFields.indexed) {
              final note =
                  models.Note.newNote(
                      type,
                      randomU64: () => BigInt.from(index + 1),
                    )
                    ..setField(0, fields[0])
                    ..setField(1, fields[1])
                    ..prepareForUpdate(type, normalizeText: false);
              await storage.addNote(note);
              ids.add(note.id);
              for (var ordinal = 0; ordinal < 2; ordinal++) {
                final card = await storage.addCard(
                  models.Card.newCard(
                    noteId: note.id,
                    templateIdx: ordinal,
                    deckId: Int64.ONE,
                    due: 50 + ordinal,
                  ),
                );
                db.execute(
                  'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
                  [card.toInt()],
                );
                db.execute(
                  'INSERT INTO revlog VALUES (?,?, -1,3,9,4,2500,100,1)',
                  [1000 + index * 2 + ordinal, card.toInt()],
                );
              }
            }
            final other =
                models.Note.newNote(control, randomU64: () => BigInt.from(100))
                  ..setField(0, 'Control')
                  ..setField(1, 'Unchanged')
                  ..prepareForUpdate(control, normalizeText: false);
            await storage.addNote(other);
            controlId = other.id;
            await storage.addCard(
              models.Card.newCard(
                noteId: controlId,
                templateIdx: 0,
                deckId: Int64.ONE,
                due: 100,
              ),
            );
            final controller = CollectionCardBrowserController(runtime);
            await controller.updateMode(BrowserColumnMode.notes);
            await controller.updateSort(
              const BrowserSortCollectionOrdering(
                key: 'noteFld',
                reverse: false,
              ),
            );
            return controller;
          },
        );
        final storage = runtime.storage!;
        const query = 'note:"Basic (and reversed card)"';
        List<BigInt?> rowIds(CardBrowserSnapshot snapshot) =>
            snapshot.rows.map((row) => row.id.bigValue).toList();
        List<BigInt> exact(List<Int64> values) =>
            values.map((id) => BigInt.parse(id.toString())).toList();
        final originalBrowser = await fixture.real(
          'initial browser ordering',
          () => controller.search(query),
        );
        expect(rowIds(originalBrowser), exact(ids));
        expect(originalBrowser.rows.map((row) => row.cells['noteFld']), [
          'A first',
          'B middle',
          'Z last',
        ]);

        await tester.pumpWidget(
          app(NoteEditorScreen.newNote(newNotePort: controller)),
        );
        await fixture.until(
          'new note editor ready',
          () =>
              find
                  .byKey(const Key('note-editor-select-note-type'))
                  .evaluate()
                  .length ==
              1,
        );
        await tapKey('note-editor-select-note-type');
        await fixture.tap(
          'choose reversed type',
          find.text('Basic (and reversed card)').last,
        );
        await fixture.until(
          'reversed type selected',
          () =>
              find
                  .byWidgetPredicate(
                    (widget) =>
                        widget is DropdownButtonFormField<Int64> &&
                        widget.initialValue == typeId &&
                        widget.key.toString().contains(
                          'note-editor-select-note-type-',
                        ),
                  )
                  .evaluate()
                  .length ==
              1,
        );
        await settle();
        final front = find.byKey(const Key('note-field-0'));
        final back = find.byKey(const Key('note-field-1'));
        await tester.ensureVisible(front);
        await tester.enterText(front, 'Unsaved front');
        await tester.ensureVisible(back);
        await tester.enterText(back, 'Unsaved back');
        await fixture.action(
          'flush before snapshot',
          runtime.flushPendingWrites,
        );
        final before = snapshot(db);
        final originalSchema = storage.editorSchema;
        final counter = storage.collectionUndoLastStep;
        await tapKey('note-editor-edit-card-templates');
        final sort = find.byKey(const Key('card-template-sort-field'));
        await fixture.until(
          'actual sort action ready',
          () => find.text('Sort field: Front').evaluate().length == 1,
        );
        expect(find.text('Sort field: Front'), findsOneWidget);
        final text = find.byKey(const Key('card-template-editor-text'));
        final originalTemplateText = tester
            .widget<TextField>(text)
            .controller!
            .text;
        await tester.ensureVisible(text);
        await tester.enterText(text, 'Dirty draft');
        await tester.pump();
        expect(tester.widget<TextButton>(sort).onPressed, isNull);
        await tester.enterText(text, originalTemplateText);
        await tester.pump();
        expect(tester.widget<TextButton>(sort).onPressed, isNotNull);

        await tapKey('card-template-sort-field');
        await fixture.tap('cancel sort popup', find.text('Cancel').last);
        await settle();
        expect(snapshot(db), before);
        expect(storage.collectionUndoLastStep, counter);
        await tapKey('card-template-sort-field');
        await tapKey('card-template-sort-field-apply'); // Same ordinal.
        await fixture.until(
          'same ordinal completed',
          () =>
              find
                  .byKey(const Key('card-template-sort-field-apply'))
                  .evaluate()
                  .isEmpty &&
              tester.widget<TextButton>(sort).onPressed != null,
        );
        expect(snapshot(db), before);
        expect(storage.collectionUndoLastStep, counter);
        await tapKey('card-template-sort-field');
        await tapKey('card-template-sort-field-ordinal');
        await fixture.tap('choose Back ordinal', find.text('2. Back').last);
        await settle();
        await tapKey('card-template-sort-field-apply');
        await fixture.until(
          'persisted Back label',
          () => find.text('Sort field: Back').evaluate().length == 1,
        );
        expect(find.text('Sort field: Back'), findsOneWidget);
        expect(find.byKey(const Key('card-template-save-error')), findsNothing);
        expect(storage.editorSchema, greaterThan(originalSchema));
        final after = snapshot(db);
        for (final table in [
          'cards',
          'revlog',
          'graves',
          'decks',
          'deck_config',
          'fields',
          'templates',
          'config',
        ]) {
          expect(after[table], before[table], reason: table);
        }
        final savedType = await fixture.real(
          'read committed notetype',
          () async => (await storage.getNotetypesByIds([type.id])).single,
        );
        final expectedProto = type.toProto().deepCopy()
          ..mtimeSecs = savedType.mtimeSecs
          ..usn = -1;
        expectedProto.config.sortFieldIdx = 1;
        expect(
          savedType.toProto().writeToBuffer(),
          expectedProto.writeToBuffer(),
        );
        final beforeTypes = before['notetypes']! as List<Map<String, Object?>>;
        final afterTypes = after['notetypes']! as List<Map<String, Object?>>;
        expect(
          afterTypes.where((row) => row['id'] != typeId.toInt()),
          beforeTypes.where((row) => row['id'] != typeId.toInt()),
        );
        final oldCol = (before['col']! as List<Map<String, Object?>>).single;
        final newCol = (after['col']! as List<Map<String, Object?>>).single;
        final expectedCol = Map<String, Object?>.of(oldCol)
          ..['mod'] = newCol['mod']
          ..['scm'] = newCol['scm'];
        expect(newCol, expectedCol);
        expect((newCol['mod']! as int) ~/ 1000, savedType.mtimeSecs.toInt());
        final beforeNotes = before['notes']! as List<Map<String, Object?>>;
        final afterNotes = after['notes']! as List<Map<String, Object?>>;
        for (var i = 0; i < beforeNotes.length; i++) {
          final old = beforeNotes[i];
          final changed = afterNotes[i];
          if (Int64(old['id']! as int) == controlId) {
            expect(changed, old);
            continue;
          }
          final expected = Map<String, Object?>.of(old)
            ..['sfld'] = changed['sfld']
            ..['mod'] = savedType.mtimeSecs.toInt()
            ..['usn'] = -1;
          expect(changed, expected);
        }
        final targetRows = db.select(
          'SELECT id,sfld,typeof(sfld) AS affinity FROM notes WHERE mid=? ORDER BY id',
          [typeId.toInt()],
        );
        expect(targetRows.map((row) => row['sfld']), [20, 'Zulu pic.png ', 3]);
        expect(targetRows.map((row) => row['affinity']), [
          'integer',
          'text',
          'integer',
        ]);
        final sorted = await fixture.real(
          'read new browser order',
          controller.refresh,
        );
        expect(rowIds(sorted), exact([ids[2], ids[0], ids[1]]));
        expect(sorted.rows[0].cells['noteFld'], '3');
        expect(sorted.rows[1].cells['noteFld'], '20');
        expect(sorted.rows[2].cells['noteFld'], contains('pic.png'));
        await tapKey('card-template-editor-back');
        await fixture.until(
          'unsaved editor returned',
          () => front.evaluate().length == 1 && back.evaluate().length == 1,
        );
        await settle();
        expect(
          tester.widget<TextField>(front).controller!.text,
          'Unsaved front',
        );
        expect(tester.widget<TextField>(back).controller!.text, 'Unsaved back');
        expect(snapshot(db), after);
        await fixture.action('undo sort field', () async {
          await storage.undoLastCollectionOperation();
        });
        expect(snapshot(db), before);
        expect(
          rowIds(await fixture.real('read undo order', controller.refresh)),
          exact(ids),
        );
        final noOp = (await fixture.real(
          'load same ordinal token',
          () => controller.loadNotetypeTemplates(typeId),
        )).sortField!;
        final undoCounter = storage.collectionUndoLastStep;
        final undoGeneration = storage.collectionUndoGeneration;
        expect(storage.canRedoCollectionOperation, isTrue);
        await fixture.real(
          'same ordinal preserves Redo',
          () => noOp.changeSortField(0, () {}),
        );
        expect(storage.collectionUndoLastStep, undoCounter);
        expect(storage.collectionUndoGeneration, undoGeneration);
        expect(storage.canRedoCollectionOperation, isTrue);
        await fixture.action('redo sort field', () async {
          await storage.redoLastCollectionOperation();
        });
        expect(snapshot(db), after);
        expect(
          rowIds(await fixture.real('read redo order', controller.refresh)),
          exact([ids[2], ids[0], ids[1]]),
        );

        // The original live new-note draft remains intact and Save must derive
        // its sfld from the current persisted note type, not the old front.
        await tapKey('note-editor-save');
        await fixture.until(
          'actual new note persisted',
          () =>
              db
                  .select(
                    "SELECT id FROM notes WHERE flds LIKE 'Unsaved front%'",
                  )
                  .length ==
              1,
        );
        await settle();
        final addedNote = db
            .select(
              "SELECT id,sfld,flds FROM notes WHERE flds LIKE 'Unsaved front%'",
            )
            .single;
        final addedId = Int64(addedNote['id']! as int);
        expect(addedNote['sfld'], 'Unsaved back');
        expect(addedNote['flds'], 'Unsaved front\x1fUnsaved back');
        await tester.pumpWidget(const SizedBox());
        await settle();
        await fixture.action('flush saved draft', runtime.flushPendingWrites);
        final complete = snapshot(db);
        await fixture.action('close before cold receipt', runtime.close);
        closed = true;
        expect(coldSnapshot(), complete);
        await fixture.action('reopen stored sort field', open);
        closed = false;
        expect(snapshot(db), complete);
        final fresh = CollectionCardBrowserController(runtime);
        final reopened = await fixture.real(
          'read reopened sort field',
          () => fresh.loadNotetypeTemplates(typeId),
        );
        expect(reopened.sortField!.currentOrdinal, 1);
        expect(
          reopened.templates.map((t) => t.name),
          type.templates.map((t) => t.name),
        );
        await fixture.real('load browser after reopen', () async {
          await fresh.load();
          return true;
        });
        expect(
          rowIds(
            await fixture.real(
              'read reopened browser order',
              () => fresh.search(query),
            ),
          ),
          exact([ids[2], ids[0], addedId, ids[1]]),
        );
        await fixture.action('close final collection', runtime.close);
        closed = true;
        expect(coldSnapshot(), complete);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await settle();
        if (created && !closed && !fixture.uncertain) {
          await fixture.action('cleanup collection', runtime.close);
          closed = true;
        }
        if ((!created || closed) && !fixture.uncertain) {
          directory.deleteSync(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('sort field rejects malformed raw fields, stale full metadata and owner ABA without writes', () async {
    final directory = io.Directory.systemTemp.createTempSync(
      'anki-sort-field-reject-',
    );
    final filename = '${directory.path}/collection.anki2';
    final profile = ProfileId.defaultId;
    late Database db;
    final otherProfile = const ProfileId('sort-field-other');
    final otherFile = '${directory.path}/other.anki2';
    final runtime = CollectionRuntime(
      locationForProfile: (id) async => id == profile ? filename : otherFile,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (path) => db = sqlite3.open(path),
      ),
    );
    try {
      await runtime.openOrCreate(
        profile,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      final storage = runtime.storage!;
      final type = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((entry) => entry.name == 'Basic');
      final ids = <Int64>[];
      for (var i = 0; i < 2; i++) {
        final note =
            models.Note.newNote(type, randomU64: () => BigInt.from(i + 1))
              ..setField(0, 'Front $i')
              ..setField(1, 'Back $i')
              ..prepareForUpdate(type, normalizeText: false);
        await storage.addNote(note);
        ids.add(note.id);
      }
      final controller = CollectionCardBrowserController(runtime);
      final access = (await controller.loadNotetypeTemplates(type.id.value))
          .sortField!;
      Map<String, Object> snapshot() => _physicalSnapshot(db);
      final baseline = snapshot();
      // Keep a real Redo head, not merely an empty history, through rejection.
      await storage.updateNotetypeSortField(
        expected: type,
        newOrdinal: 1,
        verifyOwner: () {},
      );
      await storage.undoLastCollectionOperation();
      expect(snapshot(), baseline);
      final counter = storage.collectionUndoLastStep;
      final generation = storage.collectionUndoGeneration;
      final undo = storage.canUndoCollectionOperation;
      expect(storage.canRedoCollectionOperation, isTrue);
      void unchangedHistory() {
        expect(storage.collectionUndoLastStep, counter);
        expect(storage.collectionUndoGeneration, generation);
        expect(storage.canUndoCollectionOperation, undo);
        expect(storage.canRedoCollectionOperation, isTrue);
      }

      await expectLater(access.changeSortField(2, () {}), throwsStateError);
      expect(snapshot(), baseline);
      expect(storage.collectionUndoLastStep, counter);
      expect(storage.collectionUndoGeneration, generation);
      final raw = db.select('SELECT flds FROM notes WHERE id=?', [
        ids.last.toInt(),
      ]).single['flds'];
      for (final malformed in <Object>[
        'Missing second field',
        Uint8List.fromList([1, 2]),
      ]) {
        db.execute('UPDATE notes SET flds=? WHERE id=?', [
          malformed,
          ids.last.toInt(),
        ]);
        final bad = snapshot();
        await expectLater(
          access.changeSortField(1, () {}),
          throwsFormatException,
        );
        expect(snapshot(), bad);
        expect(storage.collectionUndoLastStep, counter);
      }
      db.execute('UPDATE notes SET flds=? WHERE id=?', [raw, ids.last.toInt()]);
      final originalConfig = type.config.writeToBuffer();
      final changedConfig = type.config.deepCopy()
        ..other = [123, 34, 120, 34, 58, 49, 125];
      db.execute('UPDATE notetypes SET config=? WHERE id=?', [
        Uint8List.fromList(changedConfig.writeToBuffer()),
        type.id.value.toInt(),
      ]);
      final stale = snapshot();
      await expectLater(access.changeSortField(1, () {}), throwsStateError);
      expect(snapshot(), stale);
      expect(storage.collectionUndoLastStep, counter);
      db.execute('UPDATE notetypes SET config=? WHERE id=?', [
        Uint8List.fromList(originalConfig),
        type.id.value.toInt(),
      ]);
      expect(snapshot(), baseline);
      unchangedHistory();

      // Actual malformed protobuf config and an out-of-range existing ordinal
      // must not be normalized or silently rewritten.
      db.execute('UPDATE notetypes SET config=? WHERE id=?', [
        Uint8List.fromList([255]),
        type.id.value.toInt(),
      ]);
      final malformedConfig = snapshot();
      await expectLater(
        access.changeSortField(1, () {}),
        throwsA(anyOf(isA<Exception>(), isA<StateError>())),
      );
      expect(snapshot(), malformedConfig);
      unchangedHistory();
      final invalidOrdinal = type.config.deepCopy()..sortFieldIdx = 999;
      db.execute('UPDATE notetypes SET config=? WHERE id=?', [
        Uint8List.fromList(invalidOrdinal.writeToBuffer()),
        type.id.value.toInt(),
      ]);
      final invalidType = (await storage.getNotetypesByIds([type.id])).single;
      final invalidBefore = snapshot();
      await expectLater(
        storage.updateNotetypeSortField(
          expected: invalidType,
          newOrdinal: 1,
          verifyOwner: () {},
        ),
        throwsStateError,
      );
      expect(snapshot(), invalidBefore);
      unchangedHistory();
      db.execute('UPDATE notetypes SET config=? WHERE id=?', [
        Uint8List.fromList(originalConfig),
        type.id.value.toInt(),
      ]);
      expect(snapshot(), baseline);

      // Fail the final before-commit owner guard after both readback guards
      // inside apply have seen the staged config, sort text and schema.
      final stagedConfig = type.config.deepCopy()..sortFieldIdx = 1;
      final stagedBytes = stagedConfig.writeToBuffer();
      final schema = storage.editorSchema;
      final rejection = StateError('fixture rejects staged sort update');
      var stagedChecks = 0;
      await expectLater(
        storage.updateNotetypeSortField(
          expected: type,
          newOrdinal: 1,
          verifyOwner: () {
            final actual =
                db.select('SELECT config FROM notetypes WHERE id=?', [
                      type.id.value.toInt(),
                    ]).single['config']!
                    as Uint8List;
            if (actual.length != stagedBytes.length ||
                !actual.asMap().entries.every(
                  (entry) => entry.value == stagedBytes[entry.key],
                )) {
              return;
            }
            expect(
              db
                  .select('SELECT sfld FROM notes WHERE mid=? ORDER BY id', [
                    type.id.value.toInt(),
                  ])
                  .map((row) => row['sfld']),
              ['Back 0', 'Back 1'],
            );
            expect(storage.editorSchema, greaterThan(schema));
            stagedChecks++;
            if (stagedChecks == 3) throw rejection;
          },
        ),
        throwsA(same(rejection)),
      );
      expect(stagedChecks, 3);
      expect(snapshot(), baseline);
      expect(storage.editorSchema, schema);
      unchangedHistory();

      final entered = Completer<void>();
      final release = Completer<void>();
      final blocker = runtime.withCapturedSqliteCollection(profile, storage, (
        _,
      ) async {
        entered.complete();
        await release.future;
      });
      Future<void>? switching;
      try {
        await entered.future.timeout(const Duration(seconds: 5));
        final result = access.changeSortField(1, () {});
        final rejected = expectLater(result, throwsStateError);
        switching = runtime.switchProfile(profile, () async {});
        release.complete();
        await blocker.timeout(const Duration(seconds: 5));
        await switching.timeout(const Duration(seconds: 5));
        await rejected.timeout(const Duration(seconds: 5));
        expect(runtime.storage, same(storage));
        expect(access.isCurrent, isFalse);
        expect(snapshot(), baseline);
        expect(storage.collectionUndoLastStep, counter);
      } finally {
        if (!release.isCompleted) release.complete();
        await blocker.timeout(const Duration(seconds: 5));
        await switching?.timeout(const Duration(seconds: 5));
      }
      unchangedHistory();
      final freshAccess = (await controller.loadNotetypeTemplates(
        type.id.value,
      )).sortField!;
      await runtime.flushPendingWrites();
      expect(snapshot(), baseline);
      await runtime.close();
      expect(runtime.storage, isNull);
      expect(_coldSnapshot(filename), baseline);
      io.File(filename).copySync(otherFile);
      await runtime.switchProfile(otherProfile, () async {});
      await runtime.openOrCreate(
        otherProfile,
        callbacks: (owner) =>
            appCollectionOpenCallbacks(owner, AppLocalizationsEn()),
      );
      expect(runtime.openProfileId, otherProfile);
      final otherBefore = snapshot();
      expect(otherBefore, baseline);
      final otherStorage = runtime.storage!;
      final otherCounter = otherStorage.collectionUndoLastStep;
      final otherGeneration = otherStorage.collectionUndoGeneration;
      final otherRedo = otherStorage.canRedoCollectionOperation;
      expect(freshAccess.isCurrent, isFalse);
      await expectLater(
        freshAccess.changeSortField(1, () {}),
        throwsStateError,
      );
      expect(snapshot(), otherBefore);
      expect(otherStorage.collectionUndoLastStep, otherCounter);
      expect(otherStorage.collectionUndoGeneration, otherGeneration);
      expect(otherStorage.canRedoCollectionOperation, otherRedo);
      await runtime.flushPendingWrites();
      await runtime.close();
      expect(runtime.storage, isNull);
      expect(_coldSnapshot(otherFile), otherBefore);
      expect(_coldSnapshot(filename), baseline);
    } finally {
      await runtime.close();
      directory.deleteSync(recursive: true);
    }
  });
  testWidgets(
    'opened sort popup rejects owner ABA and cannot affect replacement editor',
    (tester) async {
      final previousPreferences = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(
        () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
      );
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-sort-popup-',
      );
      final a = ProfileId.defaultId;
      final b = const ProfileId('sort-popup-other');
      String path(ProfileId profile) =>
          '${directory.path}/${profile.value}.anki2';
      late Database db;
      late CollectionRuntime runtime;
      var created = false;
      var closed = false;
      final fixture = _SortFixtureAsync(tester);
      Future<void> open(ProfileId profile) async {
        await runtime.switchProfile(profile, () async {});
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        closed = false;
      }

      Widget app(CollectionCardBrowserController controller, Int64 typeId) =>
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: CardTemplateEditorScreen(
              port: controller,
              notetypeId: typeId,
            ),
          );
      final sort = find.byKey(const Key('card-template-sort-field'));
      final apply = find.byKey(const Key('card-template-sort-field-apply'));
      final ordinal = find.byKey(const Key('card-template-sort-field-ordinal'));
      Future<void> showBackPopup() async {
        await fixture.tap('open actual sort popup', sort);
        await fixture.tap('open ordinal dropdown', ordinal);
        await fixture.tap('choose Back', find.text('2. Back').last);
        await fixture.until(
          'actual Apply visible',
          () => apply.hitTestable().evaluate().length == 1,
        );
      }

      try {
        final type = await fixture.real(
          'seed owner and control copy',
          () async {
            runtime = CollectionRuntime(
              locationForProfile: (profile) async => path(profile),
              createDriver: () async => CollectionSqliteDriver(
                openDatabase: (filename) => db = sqlite3.open(filename),
              ),
            );
            created = true;
            await open(a);
            final storage = runtime.storage!;
            final basic = (await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            )).firstWhere((type) => type.name == 'Basic');
            final note = models.Note.newNote(basic, randomU64: () => BigInt.one)
              ..setField(0, 'Owner front')
              ..setField(1, 'Owner back')
              ..prepareForUpdate(basic, normalizeText: false);
            await storage.addNote(note);
            await runtime.flushPendingWrites();
            final initial = _physicalSnapshot(db);
            await runtime.close();
            closed = true;
            expect(_coldSnapshot(path(a)), initial);
            io.File(path(a)).copySync(path(b));
            await open(a);
            expect(_physicalSnapshot(db), initial);
            return basic;
          },
        );
        final original = _physicalSnapshot(db);
        final storage = runtime.storage!;
        final counter = storage.collectionUndoLastStep;
        final generation = storage.collectionUndoGeneration;
        final controller = CollectionCardBrowserController(runtime);
        await tester.pumpWidget(app(controller, type.id.value));
        await fixture.until(
          'owner editor ready',
          () => find.text('Sort field: Front').evaluate().length == 1,
        );
        final editorState = tester.state(find.byType(CardTemplateEditorScreen));
        await showBackPopup();
        final epoch = runtime.sqliteViewEpoch;
        await fixture.action(
          'same-profile lifecycle ABA',
          () => runtime.switchProfile(a, () async {}),
        );
        expect(runtime.storage, same(storage));
        expect(runtime.sqliteViewEpoch, isNot(same(epoch)));
        expect(apply, findsOneWidget);
        await fixture.tap('apply stale ABA popup', apply);
        await fixture.until(
          'ABA rejected with reload required',
          () =>
              find
                  .textContaining('Sort field update could not be confirmed')
                  .evaluate()
                  .length ==
              1,
        );
        expect(_physicalSnapshot(db), original);
        expect(storage.collectionUndoLastStep, counter);
        expect(storage.collectionUndoGeneration, generation);
        await fixture.tap(
          'reload actual owner editor',
          find.byKey(const Key('card-template-editor-reload')),
        );
        await fixture.until(
          'fresh owner editor ready',
          () =>
              find.text('Sort field: Front').evaluate().length == 1 &&
              tester.widget<TextButton>(sort).onPressed != null,
        );

        await showBackPopup();
        await fixture.action(
          'switch to independent profile with reused exact type ID',
          () => open(b),
        );
        final other = _physicalSnapshot(db);
        expect(other, original);
        expect(_coldSnapshot(path(a)), original);
        final otherStorage = runtime.storage!;
        final otherCounter = otherStorage.collectionUndoLastStep;
        final otherGeneration = otherStorage.collectionUndoGeneration;
        final replacement = CollectionCardBrowserController(runtime);
        await tester.pumpWidget(app(replacement, type.id.value));
        await fixture.until(
          'replacement editor loaded behind old popup',
          () => find
              .text('Sort field: Front', skipOffstage: false)
              .evaluate()
              .isNotEmpty,
        );
        expect(
          tester.state(
            find.byType(CardTemplateEditorScreen, skipOffstage: false),
          ),
          same(editorState),
        );
        expect(apply, findsOneWidget);
        await fixture.tap(
          'apply old owner popup with replacement editor',
          apply,
        );
        await fixture.until(
          'old popup gone and replacement still Front',
          () =>
              apply.evaluate().isEmpty &&
              find.text('Sort field: Front').evaluate().length == 1,
        );
        expect(find.text('Sort field: Back'), findsNothing);
        expect(
          find.textContaining('Sort field update could not be confirmed'),
          findsNothing,
        );
        expect(_physicalSnapshot(db), other);
        expect(otherStorage.collectionUndoLastStep, otherCounter);
        expect(otherStorage.collectionUndoGeneration, otherGeneration);
        await tester.pumpWidget(const SizedBox());
        await fixture.settle('unmount replacement editor');
        await fixture.action('close second owner', runtime.close);
        closed = true;
        expect(_coldSnapshot(path(b)), other);
        expect(_coldSnapshot(path(a)), original);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await fixture.settle('unmount stale popup fixture');
        if (created && !closed && !fixture.uncertain) {
          await fixture.action('close stale popup fixture', runtime.close);
          closed = true;
        }
        if ((!created || closed) && !fixture.uncertain) {
          directory.deleteSync(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'unconfirmed persistence cannot replay an old sort-field snapshot',
    () async {
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-sort-field-flush-',
      );
      final filename = '${directory.path}/collection.anki2';
      late Database db;
      var failFlush = false;
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => filename,
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => db = sqlite3.open(path),
          flush: () {
            if (failFlush) throw StateError('fixture flush failed');
          },
        ),
      );
      try {
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        final storage = runtime.storage!;
        final type = (await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        )).firstWhere((entry) => entry.name == 'Basic');
        final note = models.Note.newNote(type, randomU64: () => BigInt.one)
          ..setField(0, 'Before')
          ..setField(1, 'After')
          ..prepareForUpdate(type, normalizeText: false);
        await storage.addNote(note);
        final controller = CollectionCardBrowserController(runtime);
        final access = (await controller.loadNotetypeTemplates(type.id.value))
            .sortField!;
        failFlush = true;
        await expectLater(
          access.changeSortField(1, () {}),
          throwsA(
            isA<StateError>().having(
              (error) => error.message.toString(),
              'message',
              contains('persistence is unconfirmed'),
            ),
          ),
        );
        expect(
          db.select('SELECT sfld FROM notes WHERE id=?', [
            note.id.toInt(),
          ]).single['sfld'],
          'After',
        );
        final committedStep = storage.collectionUndoLastStep;
        final committedSchema = storage.editorSchema;
        final committed = _physicalSnapshot(db);
        final committedType = (await storage.getNotetypesByIds([type.id]))
            .single;
        expect(committedType.config.sortFieldIdx, 1);
        failFlush = false;
        await expectLater(access.changeSortField(1, () {}), throwsStateError);
        expect(storage.collectionUndoLastStep, committedStep);
        expect(storage.editorSchema, committedSchema);
        expect(_physicalSnapshot(db), committed);
        await runtime.flushPendingWrites();
        expect(_physicalSnapshot(db), committed);
        final loaded = (await controller.loadNotetypeTemplates(type.id.value))
            .sortField!;
        expect(loaded.currentOrdinal, 1);
        await loaded.changeSortField(1, () {});
        expect(storage.collectionUndoLastStep, committedStep);
        expect(storage.editorSchema, committedSchema);
        expect(_physicalSnapshot(db), committed);
        await runtime.close();
        expect(runtime.storage, isNull);
        expect(_coldSnapshot(filename), committed);
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (owner) =>
              appCollectionOpenCallbacks(owner, AppLocalizationsEn()),
        );
        expect(_physicalSnapshot(db), committed);
        final reloaded = runtime.storage!;
        expect(reloaded.editorSchema, committedSchema);
        expect(
          (await reloaded.getNotetypesByIds([type.id])).single
              .toProto()
              .writeToBuffer(),
          committedType.toProto().writeToBuffer(),
        );
        expect(
          db.select('SELECT sfld FROM notes WHERE id=?', [
            note.id.toInt(),
          ]).single['sfld'],
          'After',
        );
        await runtime.close();
        expect(_coldSnapshot(filename), committed);
      } finally {
        failFlush = false;
        await runtime.close();
        directory.deleteSync(recursive: true);
      }
    },
  );
}
