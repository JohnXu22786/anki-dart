/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';

import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as types;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
// Read-only verification mirrors the collection's name collation.
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const _sourceName = 'Café source';
const _copyName = 'Café copy';

final class _CoreFixture {
  _CoreFixture(Directory root, String name)
    : directory = Directory('${root.path}/$name'),
      profile = ProfileId('note-type-copy-$name');

  final Directory directory;
  final ProfileId profile;
  String get collectionPath => '${directory.path}/collection.anki2';

  CollectionRuntime createRuntime() => CollectionRuntime(
    locationForProfile: (_) async => collectionPath,
    coreOwnsCollection: true,
    createCoreBackend: (_) => NativeCoreBackendTransport.open(
      initRequest: BackendInit().writeToBuffer(),
    ),
    openCoreCollectionForProfile: (_, backend, location) async {
      final media = await Directory('${directory.path}/media')
          .create(recursive: true);
      await backend.openCollection(
        collectionPath: location,
        mediaFolderPath: media.path,
        mediaDbPath: '${directory.path}/media.db',
      );
    },
  );

  Map<String, List<List<Object?>>> snapshot() {
    final db = sqlite3.open(collectionPath, mode: OpenMode.readOnly);
    try {
      registerUnicaseCollation(db);
      return {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid, type'),
        ])
          table: [
            for (final row in db.select('SELECT * FROM $table ORDER BY $order'))
              row.values.toList(),
          ],
      };
    } finally {
      db.close();
    }
  }
}

Future<Int64> _seedNote(
  CollectionRuntime runtime,
  CoreCollectionServices services,
  Int64 typeId,
  String marker,
) async {
  final note = await services.newNote(typeId);
  for (final (i, _) in note.fields.indexed) {
    note.fields[i] = '$marker field $i';
  }
  note.tags.add('saved-tag');
  final noteId = (await services.addNote(
    notes.AddNoteRequest(note: note, deckId: Int64.ONE),
  )).noteId;
  final cardId = (await services.cardsOfNote(noteId)).cids.first;
  final states = scheduler.SchedulingStates.fromBuffer(
    await runtime.runCoreServiceMethod(
      CoreCollectionServices.backendSchedulerServiceId,
      23, // BackendSchedulerService.GetSchedulingStates.
      cards.CardId(cid: cardId).writeToBuffer(),
    ),
  );
  await services.answerCard(scheduler.CardAnswer(
    cardId: cardId,
    currentState: states.current,
    newState: states.good,
    rating: scheduler.CardAnswer_Rating.GOOD,
    answeredAtMillis: Int64(DateTime.now().millisecondsSinceEpoch),
    millisecondsTaken: 1200,
  ));
  await runtime.flushPendingWrites();
  return noteId;
}

Future<int> _currentDefault(CoreCollectionServices services) async {
  final result = await services.getAllConfig();
  final decoded = jsonDecode(utf8.decode(result.json)) as Map<String, Object?>;
  return decoded['curModel']! as int;
}

void main() {
  testWidgets(
    'Native Core note type copy rejects duplicate names and preserves the live editor',
    (tester) async {
      final root = Directory.systemTemp.createTempSync('anki-type-copy-');
      final sourceFixture = _CoreFixture(root, 'source');
      final controlFixture = _CoreFixture(root, 'control');
      late final CollectionRuntime runtime;
      late final CollectionRuntime control;
      late final CoreCollectionServices services;
      late final CoreCollectionServices controlServices;
      late final CollectionCardBrowserController controller;
      final strings = AppLocalizationsEn();
      final unconfirmed = <String>{};
      var testFailed = false;

      Future<T> stage<T extends Object>(
        String name,
        Future<T> Function() action,
      ) async {
        unconfirmed.add(name);
        final result = await tester.runAsync(
          () => Future<T>.sync(action).timeout(
            const Duration(seconds: 16),
            onTimeout: () => throw StateError('Native Core timeout: $name'),
          ),
        );
        if (result == null) {
          throw tester.takeException() ?? StateError('No stage result: $name');
        }
        unconfirmed.remove(name);
        return result;
      }

      Future<void> waitFor(String name, bool Function() ready) async {
        final elapsed = Stopwatch()..start();
        while (!ready() && elapsed.elapsed < const Duration(seconds: 12)) {
          await tester.pump(const Duration(milliseconds: 32));
          final pulse = await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 16));
            return true;
          });
          if (pulse != true) {
            throw tester.takeException() ?? StateError('No UI pulse: $name');
          }
        }
        expect(ready(), isTrue, reason: name);
        await tester.pump(const Duration(milliseconds: 350));
      }

      try {
        final controlBefore = await stage('seed and close control collection', () async {
          // CollectionRuntime initializes its serialized Future queues on
          // construction. Seed them in the real native I/O zone, not in the
          // widget's fake clock that stops while runAsync waits for Core.
          runtime = sourceFixture.createRuntime();
          control = controlFixture.createRuntime();
          services = CoreCollectionServices(runtime.runCoreServiceMethod);
          controlServices = CoreCollectionServices(control.runCoreServiceMethod);
          controller = CollectionCardBrowserController(runtime);
          await control.openCore(controlFixture.profile);
          final defaultType = (await controlServices.defaultsForAdding()).notetypeId;
          await _seedNote(control, controlServices, defaultType, 'control');
          final names = await controlServices.getNotetypeNames();
          final defaultId = await _currentDefault(controlServices);
          await control.close();
          return (rows: controlFixture.snapshot(), names: names, defaultId: defaultId);
        });
        final seeded = await stage('seed custom type with native cards and review history', () async {
          await runtime.openCore(sourceFixture.profile);
          final basicId = await services.getNotetypeIdByName('Basic');
          final custom = (await services.getNotetype(basicId.ntid))
            ..id = Int64.ZERO
            ..name = _sourceName;
          custom.config
            ..css = '.card { color: rgb(17, 38, 61); }'
            ..sortFieldIdx = 1;
          custom.fields[1].config
            ..sticky = true
            ..rtl = true;
          custom.fields.add(types.Notetype_Field(name: 'Cue'));
          custom.templates.add(types.Notetype_Template(
            name: 'Cue card',
            config: types.Notetype_Template_Config(
              qFormat: '{{Cue}}',
              aFormat: '{{FrontSide}}<hr id=answer>{{Back}}',
              qFormatBrowser: '{{Cue}}',
              aFormatBrowser: '{{Back}}',
              browserFontName: 'serif',
              browserFontSize: 19,
            ),
          ));
          final sourceId = (await services.addNotetype(custom)).id;
          final noteId = await _seedNote(runtime, services, sourceId, 'source');
          final source = await services.getNotetype(sourceId);
          expect(source.fields.map((f) => f.name), ['Front', 'Back', 'Cue']);
          expect(source.templates.map((t) => t.name), ['Card 1', 'Cue card']);
          expect(source.config.sortFieldIdx, 1);
          expect((await services.cardsOfNote(noteId)).cids, hasLength(2));
          expect(await _currentDefault(services), sourceId.toInt());
          final names = await services.getNotetypeNames();
          await runtime.close();
          final rows = sourceFixture.snapshot();
          expect(rows['revlog'], hasLength(1));
          await runtime.openCore(sourceFixture.profile);
          return (source: source, names: names, noteId: noteId, rows: rows);
        });

        await stage('stale native copy capability cannot add', () async {
          final owner = runtime.coreBackend;
          final oldEpoch = runtime.pendingCollectionLifecycle;
          final target = await controller.prepareCoreNoteTypeCopy(
            owner: owner,
            sourceId: seeded.source.id,
            isCurrentEditor: () => true,
          );
          await runtime.switchProfile(sourceFixture.profile, () async {});
          expect(runtime.coreBackend, same(owner));
          expect(runtime.pendingCollectionLifecycle, isNot(same(oldEpoch)));
          await expectLater(
            target.save('Must not exist after owner change'),
            throwsA(
              isA<CoreNoteTypeCopyException>().having(
                (error) => error.reason,
                'reason',
                CoreNoteTypeCopyError.changed,
              ),
            ),
          );
          expect(await services.getNotetypeNames(), seeded.names);
          expect(await _currentDefault(services), seeded.source.id.toInt());
          return true;
        });

        await tester.pumpWidget(MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NoteEditorScreen(port: controller, noteId: seeded.noteId),
        ));
        final front = find.byKey(const Key('note-field-0'));
        await waitFor('existing source editor loaded', () => front.evaluate().isNotEmpty);
        final frontController = tester.widget<TextField>(front).controller!;
        await tester.enterText(front, 'Unsaved front');
        final saveTags = find.byKey(const Key('note-editor-tags'));
        await Scrollable.ensureVisible(tester.element(saveTags), alignment: 0.5);
        await tester.pump();
        final visibleTags = saveTags.hitTestable();
        await waitFor('tags button in the viewport', () {
          return visibleTags.evaluate().length == 1;
        });
        await tester.tap(visibleTags);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('tag-select-saved-tag')));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, strings.noteEditorDone));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('note-editor-tag-saved-tag')), findsNothing);

        final copyEntry = find.byKey(const Key('note-editor-copy-note-type'));
        final copyName = find.byKey(const Key('note-type-copy-name'));
        final submit = find.byKey(const Key('note-type-copy-submit'));
        final dialog = find.byType(AlertDialog);
        final platform = MaterialLocalizations.of(tester.element(front));

        Future<void> openCopy() async {
          final manage = find.byKey(const Key('note-editor-manage-types'));
          await Scrollable.ensureVisible(tester.element(manage), alignment: 0.5);
          await tester.pump();
          final visibleManage = manage.hitTestable();
          await waitFor('manage note types action in the viewport', () {
            return visibleManage.evaluate().length == 1;
          });
          await tester.tap(visibleManage);
          await tester.pumpAndSettle();
          await tester.tap(copyEntry);
          await waitFor('native copy dialog', () => copyName.evaluate().isNotEmpty);
        }

        Future<void> cancel() async {
          await tester.tap(find.descendant(
            of: dialog,
            matching: find.widgetWithText(TextButton, platform.cancelButtonLabel),
          ));
          await tester.pumpAndSettle();
          expect(copyName, findsNothing);
        }

        void expectUnchangedDraft() {
          expect(tester.widget<TextField>(front).controller, same(frontController));
          expect(frontController.text, 'Unsaved front');
          expect(find.byKey(const Key('note-editor-tag-saved-tag')), findsNothing);
          expect(find.byKey(const Key('note-field-2')), findsOneWidget);
        }

        await openCopy();
        await tester.enterText(copyName, 'Must not exist');
        await cancel();
        expectUnchangedDraft();

        await openCopy();
        await tester.enterText(copyName, '  ""  ');
        await tester.tap(submit);
        await waitFor(
          'blank canonical name rejected',
          () => find.text(strings.cardTemplateNameEmpty).evaluate().isNotEmpty,
        );
        // Quotes, decomposition and case all exercise the exact Core lookup.
        await tester.enterText(copyName, '  "CAFE\u0301 SOURCE"  ');
        await tester.tap(submit);
        await waitFor(
          'case and NFC-equivalent name rejected',
          () => tester.widget<TextField>(copyName).decoration?.errorText ==
              'A note type with this name already exists.',
        );
        expect(
          tester.widget<TextField>(copyName).decoration?.errorText,
          'A note type with this name already exists.',
        );
        await cancel();
        expectUnchangedDraft();
        await stage('verify cancel and invalid names made no collection mutation', () async {
          expect(await services.getNotetypeNames(), seeded.names);
          expect(await services.getNotetype(seeded.source.id), seeded.source);
          expect(await _currentDefault(services), seeded.source.id.toInt());
          return true;
        });

        await openCopy();
        await tester.enterText(copyName, '  Cafe\u0301 copy  ');
        await tester.tap(submit);
        await waitFor('successful copy dialog closed', () => copyName.evaluate().isEmpty);
        expectUnchangedDraft();

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        final newType = await stage('verify exact copy and native default, then close Core', () async {
          final id = (await services.getNotetypeIdByName(_copyName)).ntid;
          expect(id, isNot(seeded.source.id));
          final copied = await services.getNotetype(id);
          expect(copied.name, _copyName);
          expect(copied.config, seeded.source.config);
          expect(copied.fields, seeded.source.fields);
          expect(copied.templates, seeded.source.templates);
          expect(await services.getNotetype(seeded.source.id), seeded.source);
          final names = await services.getNotetypeNames();
          expect(names.entries, hasLength(seeded.names.entries.length + 1));
          expect(await _currentDefault(services), id.toInt());
          expect((await services.getNote(seeded.noteId)).notetypeId, seeded.source.id);
          await runtime.close();
          expect(sourceFixture.snapshot(), seeded.rows);
          expect(controlFixture.snapshot(), controlBefore.rows);
          return copied;
        });

        await stage('cold reopen confirms both types, default and control', () async {
          await runtime.openCore(sourceFixture.profile);
          expect(await services.getNotetype(seeded.source.id), seeded.source);
          expect(await services.getNotetype(newType.id), newType);
          expect(await _currentDefault(services), newType.id.toInt());
          final note = await services.getNote(seeded.noteId);
          expect(note.notetypeId, seeded.source.id);
          expect(note.fields[0], 'source field 0');
          expect(note.tags, ['saved-tag']);
          await runtime.close();
          expect(sourceFixture.snapshot(), seeded.rows);
          await control.openCore(controlFixture.profile);
          expect(await controlServices.getNotetypeNames(), controlBefore.names);
          expect(await _currentDefault(controlServices), controlBefore.defaultId);
          await control.close();
          expect(controlFixture.snapshot(), controlBefore.rows);
          return true;
        });
      } on Object {
        testFailed = true;
        rethrow;
      } finally {
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          if (unconfirmed.isEmpty) {
            await stage('close both unmounted native fixtures', () async {
              await runtime.close();
              await control.close();
              return true;
            });
            root.deleteSync(recursive: true);
          }
        } on Object {
          if (!testFailed) rethrow;
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
