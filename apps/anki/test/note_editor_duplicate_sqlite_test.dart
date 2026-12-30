/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show DirectoryCollectionMediaStorage;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

final class _DuplicateFixtureAsync {
  _DuplicateFixtureAsync(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('Duplicate advisory fixture: $stage');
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
    debugPrint('Duplicate advisory fixture: $stage (start)');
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
      debugPrint('Duplicate advisory fixture: $stage (done)');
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
    debugPrint('Duplicate advisory fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('Duplicate advisory fixture: $stage (tap done)');
    await tester.pump();
  }
}

Map<String, Object> _physical(Database db) => {
  for (final (table, order) in [
    ('notes', 'id'),
    ('cards', 'id'),
    ('revlog', 'id'),
    ('graves', 'oid,type,usn'),
    ('fields', 'ntid,ord'),
    ('templates', 'ntid,ord'),
    ('notetypes', 'id'),
    ('decks', 'id'),
    ('deck_config', 'id'),
    ('config', 'key'),
    ('tags', 'tag'),
    ('col', 'id'),
  ])
    table: [
      for (final row in db.select(
        table == 'notes'
            ? 'SELECT *, hex(flds) AS flds_hex, hex(sfld) AS sfld_hex FROM notes ORDER BY $order'
            : 'SELECT * FROM $table ORDER BY $order',
      ))
        Map<String, Object?>.of(row),
    ],
};

Map<String, Object> _cold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    return _physical(db);
  } finally {
    db.close();
  }
}

List<Map<String, Object?>> _rows(Map<String, Object> snapshot, String table) =>
    (snapshot[table]! as List).cast<Map<String, Object?>>();

void main() {
  testWidgets(
    'actual local new-note duplicate advisory is read-only, nonfatal, and owner-bound',
    (tester) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      await tester.binding.setSurfaceSize(const Size(1000, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final f = _DuplicateFixtureAsync(tester);
      final dir = io.Directory.systemTemp.createTempSync(
        'anki-duplicate-advisory-',
      );
      final a = ProfileId.defaultId;
      final b = const ProfileId('duplicate-advisory-control');
      String location(ProfileId p) => '${dir.path}/${p.value}.anki2';
      io.Directory media(ProfileId p) =>
          io.Directory('${dir.path}/${p.value}-media');
      late CollectionRuntime runtime;
      late Database db;
      late Int64 basicId, clozeId, sourceId;
      late Map<String, Object> initialA, initialB, savedA;
      late Map<String, List<int>> initialMediaA, initialMediaB;
      late NoteEditorContent goodSeed;
      const storedFirst = '<b>Café</b><img src="dup.png">';
      const sameFirst = '<i>Cafe\u0301</i><img src="dup.png">';
      const clozeFirst = '{{c1::duplicate}} text';
      const controlFirst = 'Independent owner';
      var created = false;
      var closed = true;
      var cancelled = 0;
      final warning = find.byKey(const Key('note-editor-duplicate-warning'));
      final unavailable = find.byKey(
        const Key('note-editor-duplicate-unavailable'),
      );
      final front = find.byKey(const Key('note-field-0'));
      final back = find.byKey(const Key('note-field-1'));
      TextEditingController field(Finder target) =>
          tester.widget<TextField>(target).controller!;
      Future<void> open(ProfileId profile) async {
        await runtime.switchProfile(profile, () async {});
        closed = false;
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        expect(runtime.openProfileId, profile);
      }

      Map<String, List<int>> mediaSnapshot(ProfileId profile) => {
        for (final file in media(profile).listSync().whereType<io.File>())
          file.uri.pathSegments.last: file.readAsBytesSync(),
      };
      Widget app({NoteEditorContent? seed, Int64? editId}) {
        final port = CollectionCardBrowserController(runtime);
        return MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: editId == null
              ? NoteEditorScreen.newNote(
                  newNotePort: port,
                  seed: seed,
                  onCancel: () => cancelled++,
                )
              : NoteEditorScreen(port: port, noteId: editId),
        );
      }

      Future<void> mount({NoteEditorContent? seed, Int64? editId}) async {
        if (seed == null && editId == null) {
          await f.action('actual fresh owner selected Basic', () async {
            final draft = await CollectionCardBrowserController(runtime)
                .loadNewNote();
            expect(draft.notetypeId, basicId);
          });
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await tester.pumpWidget(app(seed: seed, editId: editId));
        await f.until(
          'actual editor fields ready',
          () => front.evaluate().length == 1,
        );
        await f.settle('actual editor ready');
        if (seed == null && editId == null) {
          final type = find.descendant(
            of: find.byKey(const Key('note-editor-select-note-type')),
            matching: find.byType(DropdownButtonFormField<Int64>),
          );
          expect(type, findsOneWidget);
          expect(
            tester.widget<DropdownButtonFormField<Int64>>(type).initialValue,
            basicId,
          );
          expect(
            tester.widget<TextField>(front).decoration?.labelText,
            'Front',
          );
        }
      }

      Future<void> enter(Finder target, String value) async {
        await tester.ensureVisible(target);
        await tester.pump();
        expect(target.hitTestable(), findsOneWidget);
        await tester.enterText(target.hitTestable(), value);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(field(target).text, value);
      }

      Future<void> warned() async {
        await tester.pump(const Duration(milliseconds: 350));
        await f.until(
          'actual duplicate warning available',
          () => warning.evaluate().length == 1,
        );
        expect(unavailable, findsNothing);
      }

      Future<void> noWarning({
        Int64? actualType,
        NoteFieldsCheckStatus? actualStatus,
      }) async {
        // Real read-only admission barriers drain the old active check and
        // then any newly debounced latest request. A frame-only absence could
        // otherwise pass before the actual collection check had finished.
        Future<void> barrier() => f.action(
          'duplicate advisory read-only admission barrier',
          () async {
            final owner = runtime.storage!;
            final profile = runtime.openProfileId!;
            await runtime.withCapturedSqliteCollection(profile, owner, (
              storage,
            ) async {
              expect(storage, same(owner));
              expect(runtime.openProfileId, profile);
            });
          },
        );
        await tester.pump(const Duration(milliseconds: 350));
        await barrier();
        await tester.pump(const Duration(milliseconds: 350));
        await barrier();
        await f.settle('no duplicate warning after read receipts');
        expect(warning, findsNothing);
        expect(unavailable, findsNothing);
        if (actualType != null && actualStatus != null) {
          final values = [field(front).text, field(back).text];
          await f.action('affirmative real current draft status', () async {
            final port = CollectionCardBrowserController(runtime);
            final draft = await port.duplicateDraft(actualType);
            expect(await draft.duplicateCheck!.check(values), actualStatus);
          });
        }
      }

      Future<void> unmount() async {
        await tester.pumpWidget(const SizedBox());
        await f.settle('actual editor unmounted');
      }

      try {
        await f.action(
          'seed two actual independent collection files',
          () async {
            runtime = CollectionRuntime(
              locationForProfile: (profile) async => location(profile),
              createDriverForProfile: (profile) async => CollectionSqliteDriver(
                openDatabase: (file) => db = sqlite3.open(file),
                mediaStorage: DirectoryCollectionMediaStorage(
                  media(profile)..createSync(recursive: true),
                ),
              ),
            );
            created = true;
            await open(a);
            final storage = runtime.storage!;
            final types = await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            );
            final basic = types.singleWhere((type) => type.name == 'Basic');
            final cloze = types.singleWhere((type) => type.name == 'Cloze');
            final other = types.firstWhere(
              (type) =>
                  !type.isCloze &&
                  type.id.value != basic.id.value &&
                  type.fields.length >= 2,
            );
            basicId = basic.id.value;
            clozeId = cloze.id.value;
            expect(
              basic.fields.map((field) => field.config.id).toSet().length,
              basic.fields.length,
            );
            expect(
              basic.fields.every((field) => field.config.id != Int64.ZERO),
              isTrue,
            );
            final sticky = basic.fields.first.config..sticky = true;
            db.execute('UPDATE fields SET config=? WHERE ntid=? AND ord=0', [
              Uint8List.fromList(sticky.writeToBuffer()),
              basicId.toInt(),
            ]);
            await storage.writeCollectionConfig('normalize_note_text', true);
            Future<models.Note> seed(
              models.Notetype type,
              String value,
              int random,
            ) async {
              final note =
                  models.Note.newNote(
                      type,
                      randomU64: () => BigInt.from(random),
                    )
                    ..setField(0, value)
                    ..setField(1, 'Existing answer');
              expect(
                (await storage.addNoteToDeck(
                  note,
                  Int64.ONE,
                )).generatedCardCount,
                greaterThanOrEqualTo(1),
              );
              return note;
            }

            final source = await seed(basic, storedFirst, 71);
            sourceId = source.id;
            await seed(cloze, clozeFirst, 72);
            await seed(other, 'Other type only', 73);
            // Actual addNoteToDeck updates curModel on each seed. Set the
            // intended ordinary draft type only after the last seeded note.
            await storage.writeCollectionConfigInt64('curModel', basicId);
            final selected = await CollectionCardBrowserController(runtime)
                .loadNewNote();
            expect(selected.notetypeId, basicId);
            // Real existing revlog and media bytes are independent controls.
            final cardIds = await storage.allCardIdsOfNoteInTemplateOrder(
              sourceId,
            );
            storage.revlog.addRevlogEntry(
              models.RevlogEntry(
                id: models.RevlogId(Int64(48000)),
                cardId: cardIds.first,
                buttonChosen: 3,
                interval: 4,
              ),
            );
            io.File('${media(a).path}/dup.png').writeAsBytesSync(
              base64Decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aD1sAAAAASUVORK5CYII=',
              ),
            );
            await runtime.flushPendingWrites();
            initialA = _physical(db);
            initialMediaA = mediaSnapshot(a);
            await runtime.close();
            closed = true;
            expect(_cold(location(a)), initialA);
            io.File(location(a)).copySync(location(b));
            media(b).createSync(recursive: true);
            io.File('${media(a).path}/dup.png')
                .copySync('${media(b).path}/dup.png');
            await open(b);
            final controller = CollectionCardBrowserController(runtime);
            await controller.saveNote(sourceId, [
              controlFirst,
              'Independent answer',
            ], []);
            expect(
              (await runtime.storage!.getNote(sourceId))!.notetypeId,
              basicId,
            );
            initialB = _physical(db);
            initialMediaB = mediaSnapshot(b);
            await open(a);
            expect(_physical(db), initialA);
            goodSeed = await CollectionCardBrowserController(runtime)
                .loadNote(sourceId);
            expect(goodSeed.duplicateProvenance, isNotNull);
            expect(
              goodSeed.duplicateProvenance!.epoch,
              same(runtime.sqliteViewEpoch),
            );
          },
        );

        await f.action('actual raw duplicate and Cloze checks are no-write', () async {
          final controller = CollectionCardBrowserController(runtime);
          final draft = await controller.duplicateDraft(basicId);
          final basic = draft.duplicateCheck!;
          expect(basic.isCurrent(), isTrue);
          expect(
            await basic.check([sameFirst, 'new']),
            NoteFieldsCheckStatus.duplicate,
          );
          expect(
            await basic.check([
              '<i>Cafe\u0301</i><img src="other.png">',
              'new',
            ]),
            NoteFieldsCheckStatus.normal,
          );
          expect(
            await basic.check(['Other type only', 'new']),
            NoteFieldsCheckStatus.normal,
          );
          expect(
            await basic.check(['<br>', 'new']),
            NoteFieldsCheckStatus.empty,
          );
          expect(
            await basic.check([sameFirst, '{{c1::wrong type}}']),
            NoteFieldsCheckStatus.noteTypeNotCloze,
          );
          expect(
            await controller.validateNewNote(basicId, [sameFirst, 'new']),
            isA<NoteFieldsCheckSuccess>(),
          );
          final cloze = (await controller.duplicateDraft(clozeId))
              .duplicateCheck!;
          expect(
            await cloze.check([clozeFirst, 'new']),
            NoteFieldsCheckStatus.duplicate,
          );
          expect(
            await cloze.check([clozeFirst, '{{c2::wrong field}}']),
            NoteFieldsCheckStatus.fieldNotCloze,
          );
          expect(
            await cloze.check(['no deletion', 'new']),
            NoteFieldsCheckStatus.missingCloze,
          );
          // Actual same-width/same-label field identity change must invalidate
          // the old advisory rather than remap text against a newer layout.
          final type = (await runtime.storage!.getNotetypesByIds([
            models.NotetypeId(basicId),
          ])).single;
          final cfg = type.fields.first.config;
          final oldBytes = Uint8List.fromList(cfg.writeToBuffer());
          final existingIds = type.fields
              .map((field) => field.config.id)
              .toSet();
          var newFieldId = Int64.ONE;
          while (existingIds.contains(newFieldId)) {
            newFieldId += Int64.ONE;
          }
          cfg.id = newFieldId;
          db.execute('UPDATE fields SET config=? WHERE ntid=? AND ord=0', [
            Uint8List.fromList(cfg.writeToBuffer()),
            basicId.toInt(),
          ]);
          final changed = _physical(db);
          expect(await basic.check([sameFirst, 'new']), isNull);
          expect(_physical(db), changed);
          final fresh = (await controller.duplicateDraft(basicId))
              .duplicateCheck!;
          expect(
            await fresh.check([sameFirst, 'new']),
            NoteFieldsCheckStatus.duplicate,
          );
          expect(_physical(db), changed);
          db.execute('UPDATE fields SET config=? WHERE ntid=? AND ord=0', [
            oldBytes,
            basicId.toInt(),
          ]);
          await runtime.flushPendingWrites();
          expect(_physical(db), initialA);
          expect(_cold(location(b)), initialB);
        });

        // Actual duplicate-as-new action from a real stored note, not a
        // hand-built positive seed. Cancel must not write.
        await mount(editId: sourceId);
        await f.tap(
          'actual note editor text tools',
          find.byTooltip('Change selected text'),
        );
        await f.settle('existing note tools menu');
        await f.tap(
          'actual Duplicate as new note',
          find.text('Duplicate as new note'),
        );
        await f.until(
          'actual new editor displayed',
          () =>
              find
                  .byKey(const Key('note-editor-select-note-type'))
                  .evaluate()
                  .length ==
              1,
        );
        await warned();
        await f.tap('actual duplicate cancel', find.byTooltip('Cancel'));
        final discardPrompt1 = find.byWidgetPredicate(
          (widget) => widget is AlertDialog &&
              widget.title is Text &&
              (widget.title as Text).data == 'Discard changes',
        );
        await f.until(
          'discard confirmation is visible',
          () => discardPrompt1.evaluate().length == 1,
        );
        await f.tap(
          'confirm discard of unsaved note',
          find.descendant(
            of: discardPrompt1,
            matching: find.widgetWithText(FilledButton, 'Discard changes'),
          ),
        );
        await f.settle('discard confirmation closed');
        await f.settle('return to original editor');
        expect(
          find.byKey(const Key('note-editor-select-note-type')),
          findsNothing,
        );
        expect(warning, findsNothing);
        await f.action('actual duplicate cancel unchanged', () async {
          expect(_physical(db), initialA);
          expect(mediaSnapshot(a), initialMediaA);
          expect(mediaSnapshot(b), initialMediaB);
        });

        // Same labels and width do not authorize a warning for unknown or
        // mismatched seed field identities from another layout.
        final validSeed = goodSeed.duplicateProvenance!;
        final mismatched = NoteDuplicateProvenance(
          owner: validSeed.owner,
          profileId: validSeed.profileId,
          lifecycle: validSeed.lifecycle,
          epoch: validSeed.epoch,
          notetypeId: validSeed.notetypeId,
          isCloze: validSeed.isCloze,
          isImageOcclusion: validSeed.isImageOcclusion,
          fieldIds: [
            ...validSeed.fieldIds.take(1),
            validSeed.fieldIds.last + Int64.ONE,
          ],
          labels: validSeed.labels,
          isCurrent: validSeed.isCurrent,
        );
        expect(mismatched.matches(validSeed), isFalse);
        for (final provenance in <NoteDuplicateProvenance?>[null, mismatched]) {
          expect(provenance == null || !provenance.matches(validSeed), isTrue);
          await mount(
            seed: NoteEditorContent(
              owner: goodSeed.owner,
              notetypeId: goodSeed.notetypeId,
              labels: goodSeed.labels,
              values: goodSeed.values,
              duplicateProvenance: provenance,
            ),
          );
          await noWarning();
          await f.tap('cancel unsupported seed', find.byTooltip('Cancel'));
          final discardPrompt2 = find.byWidgetPredicate(
            (widget) => widget is AlertDialog &&
                widget.title is Text &&
                (widget.title as Text).data == 'Discard changes',
          );
          await f.until(
            'discard confirmation is visible',
            () => discardPrompt2.evaluate().length == 1,
          );
          await f.tap(
            'confirm discard of unsaved note',
            find.descendant(
              of: discardPrompt2,
              matching: find.widgetWithText(FilledButton, 'Discard changes'),
            ),
          );
          await f.settle('discard confirmation closed');
          await unmount();
        }
        expect(cancelled, 2);
        await f.action('unsupported seeds no-write', () async {
          expect(_physical(db), initialA);
          expect(mediaSnapshot(a), initialMediaA);
          expect(mediaSnapshot(b), initialMediaB);
        });

        await f.action('fresh same-owner actual duplicate status', () async {
          final draft = await CollectionCardBrowserController(runtime)
              .loadNewNote();
          expect(draft.notetypeId, basicId);
          expect(
            await draft.duplicateCheck!.check([sameFirst, '']),
            NoteFieldsCheckStatus.duplicate,
          );
        });
        await mount();
        await enter(front, sameFirst);
        await warned();
        expect(tester.widget<TextField>(front).enabled, isTrue);
        await enter(front, 'Different first field');
        expect(warning, findsNothing);
        await noWarning(
          actualType: basicId,
          actualStatus: NoteFieldsCheckStatus.normal,
        );
        await enter(front, sameFirst);
        await warned();
        await enter(back, '{{c2::not a Cloze type}}');
        expect(warning, findsNothing);
        await noWarning(
          actualType: basicId,
          actualStatus: NoteFieldsCheckStatus.noteTypeNotCloze,
        );
        await enter(back, 'New duplicate answer');
        await warned();

        Future<void> chooseType(Int64 id, String label) async {
          final picker = find.byKey(const Key('note-editor-select-note-type'));
          await f.tap('actual note type selector', picker);
          await f.settle('actual type selection menu');
          final item = find.byElementPredicate((element) {
            final widget = element.widget;
            if (widget is! DropdownMenuItem<Int64> || widget.value != id) {
              return false;
            }
            final route = ModalRoute.of(element);
            return route is PopupRoute<dynamic> && route.isCurrent;
          });
          final choice = find.descendant(of: item, matching: find.text(label));
          debugPrint(
            'Actual type popup: items=${item.evaluate().length}, '
            'labels=${choice.evaluate().length}, '
            'hit labels=${choice.hitTestable().evaluate().length}',
          );
          await f.until(
            'actual exact typed popup item',
            () => item.evaluate().length == 1,
          );
          expect(item, findsOneWidget);
          expect(choice, findsOneWidget);
          await f.tap('actual type choice', choice);
          await f.settle('new actual draft layout');
          expect(item, findsNothing);
        }

        await chooseType(clozeId, 'Cloze');
        await noWarning(
          actualType: clozeId,
          actualStatus: NoteFieldsCheckStatus.missingCloze,
        );
        await enter(front, clozeFirst);
        await warned();
        await chooseType(basicId, 'Basic');
        await noWarning(
          actualType: basicId,
          actualStatus: NoteFieldsCheckStatus.noteTypeNotCloze,
        );
        await enter(front, sameFirst);
        await warned();
        await enter(back, 'New duplicate answer');
        await warned();

        // Returning from the real template editor uses the same admitted
        // draft, rechecking actual schema instead of rebinding an owner.
        await f.tap(
          'actual template editor entry',
          find.byKey(const Key('note-editor-edit-card-templates')),
        );
        await f.until(
          'actual template editor mounted',
          () =>
              find
                  .byKey(const Key('card-template-editor-text'))
                  .evaluate()
                  .length ==
              1,
        );
        await f.tap(
          'actual template route back',
          find.byKey(const Key('card-template-editor-back')),
        );
        await f.settle('return to note editor');
        await warned();

        final beforeSave = await f.real(
          'read-only baseline after explicit type actions',
          () async {
            final now = _physical(db);
            for (final table in [
              'notes',
              'cards',
              'revlog',
              'graves',
              'fields',
              'templates',
              'notetypes',
            ]) {
              expect(now[table], initialA[table], reason: table);
            }
            return now;
          },
        );
        final previousFront = field(front);
        final save = find.byKey(const Key('note-editor-save'));
        await f.tap('continue actual duplicate save', save);
        await f.until(
          'actual committed draft reload',
          () =>
              front.evaluate().length == 1 &&
              !identical(field(front), previousFront),
        );
        await warned(); // Sticky first field carried into the fresh real draft.
        expect(field(front).text, sameFirst);
        expect(field(back).text, isEmpty);
        await f.action(
          'one real duplicate added and existing rows unchanged',
          () async {
            savedA = _physical(db);
            final notesBefore = _rows(beforeSave, 'notes');
            final notesAfter = _rows(savedA, 'notes');
            final cardsBefore = _rows(beforeSave, 'cards');
            final cardsAfter = _rows(savedA, 'cards');
            expect(notesAfter.length, notesBefore.length + 1);
            expect(cardsAfter.length, cardsBefore.length + 1);
            expect(
              notesAfter
                  .where(
                    (row) => notesBefore.any((old) => old['id'] == row['id']),
                  )
                  .toList(),
              notesBefore,
            );
            expect(
              cardsAfter
                  .where(
                    (row) => cardsBefore.any((old) => old['id'] == row['id']),
                  )
                  .toList(),
              cardsBefore,
            );
            final added = notesAfter.singleWhere(
              (row) => !notesBefore.any((old) => old['id'] == row['id']),
            );
            final id = Int64(added['id'] as int);
            final note = (await runtime.storage!.getNote(id))!;
            expect(note.notetypeId, basicId);
            expect(note.fields[0], '<i>Café</i><img src="dup.png">');
            expect(note.fields[1], 'New duplicate answer');
            expect(
              cardsAfter.singleWhere((row) => row['nid'] == id.toInt())['nid'],
              id.toInt(),
            );
            expect(savedA['revlog'], beforeSave['revlog']);
            expect(savedA['graves'], beforeSave['graves']);
            expect(_cold(location(b)), initialB);
            expect(mediaSnapshot(a), initialMediaA);
            expect(mediaSnapshot(b), initialMediaB);
          },
        );

        // Real queued read: invalidate its captured owner before admission.
        await f.action(
          'actual held same-profile lease rejects stale duplicate query',
          () async {
            final storage = runtime.storage!;
            final port = CollectionCardBrowserController(runtime);
            final access = (await port.duplicateDraft(basicId)).duplicateCheck!;
            final entered = Completer<void>();
            final release = Completer<void>();
            final holding = runtime.withCapturedSqliteCollection(a, storage, (
              _,
            ) async {
              entered.complete();
              await release.future;
            });
            Future<void>? switching;
            Future<void>? rejected;
            try {
              await entered.future;
              rejected = expectLater(
                access.check([sameFirst, '']),
                throwsStateError,
              );
              switching = runtime.switchProfile(a, () async {});
              expect(access.isCurrent(), isFalse);
            } finally {
              release.complete();
              await holding;
              await rejected;
              await switching;
            }
            expect(_physical(db), savedA);
          },
        );
        await f.until(
          'old painted warning clears on real same-profile ABA',
          () => warning.evaluate().isEmpty,
        );
        expect(unavailable, findsNothing);
        await unmount();
        expect(validSeed.isCurrent(), isFalse);
        await mount(
          seed: goodSeed,
        ); // Same labels, actual old view token; reject.
        await noWarning();
        await unmount();
        await mount();
        await enter(front, sameFirst);
        await warned();

        // Switch while the old warning is painted. B has the same source
        // IDs/type IDs yet a different first field.
        await f.action('actual A to B transition', () => open(b));
        await f.until(
          'old A warning clears on real profile switch',
          () => warning.evaluate().isEmpty,
        );
        expect(unavailable, findsNothing);
        await unmount();
        await mount();
        await enter(front, sameFirst);
        await noWarning(
          actualType: basicId,
          actualStatus: NoteFieldsCheckStatus.normal,
        );
        await enter(front, controlFirst);
        await warned();
        await f.tap('actual cancel B duplicate', find.byTooltip('Cancel'));
        final discardPrompt3 = find.byWidgetPredicate(
          (widget) => widget is AlertDialog &&
              widget.title is Text &&
              (widget.title as Text).data == 'Discard changes',
        );
        await f.until(
          'discard confirmation is visible',
          () => discardPrompt3.evaluate().length == 1,
        );
        await f.tap(
          'confirm discard of unsaved note',
          find.descendant(
            of: discardPrompt3,
            matching: find.widgetWithText(FilledButton, 'Discard changes'),
          ),
        );
        await f.settle('discard confirmation closed');
        await unmount();
        expect(cancelled, 3);
        await f.action(
          'both actual cold files and media remain isolated',
          () async {
            expect(_physical(db), initialB);
            await runtime.close();
            closed = true;
            expect(_cold(location(a)), savedA);
            expect(_cold(location(b)), initialB);
            expect(mediaSnapshot(a), initialMediaA);
            expect(mediaSnapshot(b), initialMediaB);
            await open(a);
            final fresh = (await CollectionCardBrowserController(
              runtime,
            ).duplicateDraft(basicId)).duplicateCheck!;
            expect(
              await fresh.check([sameFirst, '']),
              NoteFieldsCheckStatus.duplicate,
            );
            expect(_physical(db), savedA);
            await runtime.close();
            closed = true;
            expect(_cold(location(a)), savedA);
          },
        );
      } finally {
        await tester.pumpWidget(const SizedBox());
        await f.settle('duplicate advisory fixture cleanup');
        if (created && !closed && !f.uncertain) {
          await f.action('close actual duplicate fixture', runtime.close);
          closed = true;
        }
        if (closed && !f.uncertain) dir.deleteSync(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
