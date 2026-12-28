/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';

import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as types;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
// Read-only verification mirrors the collection's name collation.
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

final class _CoreFixture {
  _CoreFixture(Directory root, String name)
    : directory = Directory('${root.path}/$name'),
      profile = ProfileId('note-type-rename-$name');

  final Directory directory;
  final ProfileId profile;
  String get collectionPath => '${directory.path}/collection.anki2';

  CollectionRuntime createRuntime({
    void Function(_ObservedRenameCore)? observe,
  }) => CollectionRuntime(
    locationForProfile: (_) async => collectionPath,
    coreOwnsCollection: true,
    createCoreBackend: (_) async {
      final native = await NativeCoreBackendTransport.open(
        initRequest: BackendInit().writeToBuffer(),
      );
      final wrapped = _ObservedRenameCore(native);
      observe?.call(wrapped);
      return wrapped;
    },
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
          ('graves', 'oid, type,usn'),
          ('notetypes', 'id'),
          ('fields', 'ntid,ord'),
          ('templates', 'ntid,ord'),
          ('decks', 'id'),
          ('deck_config', 'id'),
          ('config', 'key'),
          ('tags', 'tag'),
          ('col', 'id'),
        ])
          table: [
            for (final row in db.select(
              table == 'notes'
                  ? 'SELECT *,hex(flds),hex(sfld) FROM notes ORDER BY $order'
                  : 'SELECT * FROM $table ORDER BY $order',
            ))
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
    note.fields[i] = marker.contains('Cloze') && i == 0
        ? '{{c1::$marker}}'
        : '$marker field $i';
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
  await services.answerCard(
    scheduler.CardAnswer(
      cardId: cardId,
      currentState: states.current,
      newState: states.good,
      rating: scheduler.CardAnswer_Rating.GOOD,
      answeredAtMillis: Int64(DateTime.now().millisecondsSinceEpoch),
      millisecondsTaken: 1200,
    ),
  );
  await runtime.flushPendingWrites();
  return noteId;
}

Future<int> _currentDefault(CoreCollectionServices services) async {
  final result = await services.getAllConfig();
  final decoded = jsonDecode(utf8.decode(result.json)) as Map<String, Object?>;
  return decoded['curModel']! as int;
}

final class _ObservedRenameCore implements CoreBackendTransport {
  _ObservedRenameCore(this.native);
  final NativeCoreBackendTransport native;
  int updates = 0;
  int notetypeGets = 0;
  int notetypeNameLookups = 0;
  bool loseNextUpdate = false;
  bool corruptNextRequirements = false;
  int corruptedRequirements = 0;
  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List request, {
    bool allowConcurrent = false,
  }) async {
    final rename =
        serviceId == CoreCollectionServices.backendNotetypesServiceId &&
        methodId == 1;
    if (rename) updates++;
    if (serviceId == CoreCollectionServices.backendNotetypesServiceId) {
      if (methodId == CoreCollectionServices.backendNotetypesGetMethodId) {
        notetypeGets++;
      }
      if (methodId == CoreCollectionServices.backendNotetypesIdByNameMethodId) {
        notetypeNameLookups++;
      }
    }
    final receipt = await native.runServiceMethod(
      serviceId,
      methodId,
      request,
      allowConcurrent: allowConcurrent,
    );
    if (rename && loseNextUpdate) {
      loseNextUpdate = false;
      throw StateError('Controlled actual native UpdateNotetype response loss');
    }
    if (corruptNextRequirements &&
        serviceId == CoreCollectionServices.backendNotetypesServiceId &&
        methodId == CoreCollectionServices.backendNotetypesGetMethodId) {
      corruptNextRequirements = false;
      // Change only the response from a genuine native read, never storage.
      final projected = types.Notetype.fromBuffer(receipt);
      expect(
        projected.config.reqs.single.kind,
        types.Notetype_Config_CardRequirement_Kind.KIND_ANY,
      );
      projected.config.reqs.single.fieldOrds.add(1);
      corruptedRequirements++;
      return projected.writeToBuffer();
    }
    return receipt;
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List request) =>
      native.runDbCommand(request);
  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => native.openCollection(
    collectionPath: collectionPath,
    mediaFolderPath: mediaFolderPath,
    mediaDbPath: mediaDbPath,
  );
  @override
  Future<void> closeCollection() => native.closeCollection();
  @override
  Future<void> close() => native.close();
}

Map<String, List<int>> _media(_CoreFixture fixture) => {
  for (final file in Directory(
    '${fixture.directory.path}/media',
  ).listSync().whereType<File>())
    file.uri.pathSegments.last: file.readAsBytesSync(),
};

void _expectNameOnly(
  types.Notetype actual,
  types.Notetype original,
  String name,
) {
  final expected = original.deepCopy()
    ..name = name
    ..mtimeSecs = actual.mtimeSecs
    ..usn = actual.usn;
  expect(actual.writeToBuffer(), expected.writeToBuffer());
}

void main() {
  testWidgets(
    'actual Native Core rename dialog keeps existing and new draft identities without adding notes',
    (tester) async {
      final root = Directory.systemTemp.createTempSync(
        'anki-native-rename-ui-',
      );
      final fixture = _CoreFixture(root, 'source');
      late CollectionRuntime runtime;
      late CoreCollectionServices api;
      late CollectionCardBrowserController controller;
      late _ObservedRenameCore observed;
      final unconfirmed = <Object>{};
      bool created = false;
      bool failed = false;
      Future<T> stage<T extends Object>(
        String label,
        Future<T> Function() action,
      ) async {
        final token = Object();
        unconfirmed.add(token);
        final result = await tester.runAsync(
          () =>
              Future<T>.sync(action)
                  .whenComplete(() => unconfirmed.remove(token))
                  .timeout(
                    const Duration(seconds: 12),
                    onTimeout: () =>
                        throw StateError('Rename stage incomplete: $label'),
                  ),
        );
        if (result == null) {
          throw tester.takeException() ?? StateError('No receipt: $label');
        }
        return result;
      }

      Future<void> waitFor(String label, bool Function() ready) async {
        final elapsed = Stopwatch()..start();
        while (!ready() && elapsed.elapsed < const Duration(seconds: 12)) {
          await tester.pump(const Duration(milliseconds: 32));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 16)),
          );
        }
        expect(ready(), isTrue, reason: label);
        await tester.pump(const Duration(milliseconds: 350));
      }

      try {
        Object? directNoOpError;
        final seeded = await stage('seed actual Basic and Cloze', () async {
          runtime = fixture.createRuntime(observe: (core) => observed = core);
          created = true;
          api = CoreCollectionServices(runtime.runCoreServiceMethod);
          controller = CollectionCardBrowserController(runtime);
          await runtime.openCore(fixture.profile);
          final basic = (await api.getNotetypeIdByName('Basic')).ntid;
          final cloze = (await api.getNotetypeIdByName('Cloze')).ntid;
          final stickyCloze = await api.getNotetype(cloze);
          stickyCloze.fields.first.config.sticky = true;
          await api.updateNotetype(stickyCloze);
          final basicNote = await _seedNote(runtime, api, basic, 'Basic');
          final clozeNote = await _seedNote(runtime, api, cloze, 'Cloze');
          // The actual default is allowed to be the Cloze type; management
          // must not silently choose the renamed Basic as future default.
          final defaultId = await _currentDefault(api);
          final source = await api.getNotetype(basic);
          final types = await api.getNotetypeNames();
          await runtime.close();
          final rows = fixture.snapshot();
          await runtime.openCore(fixture.profile);
          return (
            basic: basic,
            cloze: cloze,
            note: basicNote,
            clozeNote: clozeNote,
            source: source,
            names: types,
            defaultId: defaultId,
            rows: rows,
          );
        });
        await stage('diagnose actual direct no-op receipt', () async {
          final actual = await api.getNotetype(seeded.basic);
          final expected = actual.deepCopy()
            ..name = actual.name
            ..mtimeSecs = actual.mtimeSecs
            ..usn = actual.usn;
          final initialGets = observed.notetypeGets;
          final initialLookups = observed.notetypeNameLookups;
          final initialUpdates = observed.updates;
          debugPrint(
            'Rename direct no-op metadata: mtimePresent=${actual.hasMtimeSecs()} '
            'usnPresent=${actual.hasUsn()} '
            'assignedMtimePresent=${expected.hasMtimeSecs()} '
            'assignedUsnPresent=${expected.hasUsn()} '
            'assignedWireEqual=${listEquals(actual.writeToBuffer(), expected.writeToBuffer())}',
          );
          try {
            final content = await controller.loadNote(seeded.note);
            final provenance = content.duplicateProvenance!;
            expect(controller.canRenameCoreNoteType(provenance), isTrue);
            final target = await controller.prepareCoreNoteTypeRename(
              provenance: provenance,
              displayedName: 'Basic',
              originalDraft: null,
              isCurrentEditor: () => true,
            );
            debugPrint('Rename direct no-op preparation returned');
            final receipt = await target.save('Basic');
            expect(receipt.id, seeded.basic);
            expect(receipt.name, actual.name);
            debugPrint('Rename direct no-op save returned');
          } on Object catch (error, stack) {
            directNoOpError = error;
            debugPrint(
              'Rename direct no-op error: ${error.runtimeType} '
              '${error is StateError && error.message == "Core rename did not preserve the source type/default."
                  ? "source/default"
                  : error is StateError && error.message == "Core rename catalog or advisory changed."
                  ? "catalog/advisory"
                  : error is CoreNoteTypeRenameException
                  ? error.reason
                  : "unclassified"}',
            );
            debugPrintStack(stackTrace: stack, maxFrames: 8);
          }
          final readBack = await api.getNotetype(seeded.basic);
          debugPrint(
            'Rename direct no-op readback: '
            'mtimePresent=${readBack.hasMtimeSecs()} usnPresent=${readBack.hasUsn()} '
            'gets=${observed.notetypeGets - initialGets} '
            'lookups=${observed.notetypeNameLookups - initialLookups} '
            'updates=${observed.updates - initialUpdates}',
          );
          expect(readBack.writeToBuffer(), actual.writeToBuffer());
          expect(observed.updates, initialUpdates);
          expect(await _currentDefault(api), seeded.defaultId);
          return true;
        });
        Widget app(Widget editor) => MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: editor,
        );
        await tester.pumpWidget(
          app(NoteEditorScreen(port: controller, noteId: seeded.note)),
        );
        final field = find.byKey(const Key('note-field-0'));
        await waitFor(
          'existing actual editor',
          () => field.evaluate().isNotEmpty,
        );
        final live = tester.widget<TextField>(field).controller!;
        await tester.enterText(field, 'Unsaved exact draft text');
        live.selection = const TextSelection(baseOffset: 2, extentOffset: 6);
        final selection = live.selection;
        final tags = find.byKey(const Key('note-editor-tags'));
        await tester.ensureVisible(tags);
        await tester.pumpAndSettle();
        expect(tags.hitTestable(), findsOneWidget);
        await tester.tap(tags);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('tag-select-saved-tag')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(
            FilledButton,
            AppLocalizationsEn().noteEditorDone,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('note-editor-tag-saved-tag')),
          findsNothing,
        );
        final name = find.byKey(const Key('note-type-rename-name'));
        final submit = find.byKey(const Key('note-type-rename-submit'));
        final menu = find.byKey(const Key('note-editor-manage-types'));
        final rename = find.byKey(const Key('note-editor-rename-note-type'));
        Future<void> openRename(String prefill) async {
          await tester.ensureVisible(menu);
          await tester.pumpAndSettle();
          expect(menu.hitTestable(), findsOneWidget);
          await tester.tap(menu);
          await tester.pumpAndSettle();
          expect(rename.hitTestable(), findsOneWidget);
          await tester.tap(rename);
          await waitFor(
            'actual rename dialog',
            () => name.evaluate().isNotEmpty,
          );
          expect(tester.widget<TextField>(name).controller!.text, prefill);
        }

        Future<void> cancel() async {
          final dialog = find.byType(AlertDialog);
          final cancel = find.descendant(
            of: dialog,
            matching: find.widgetWithText(TextButton, 'Cancel'),
          );
          expect(cancel.hitTestable(), findsOneWidget);
          await tester.tap(cancel);
          await tester.pumpAndSettle();
          expect(name, findsNothing);
        }

        void unchanged() {
          expect(tester.widget<TextField>(field).controller, same(live));
          expect(live.text, 'Unsaved exact draft text');
          expect(live.selection, selection);
          expect(
            find.byKey(const Key('note-editor-tag-saved-tag')),
            findsNothing,
          );
        }

        await openRename('Basic');
        await tester.enterText(name, 'Cancelled name');
        await cancel();
        unchanged();
        await openRename('Basic');
        await tester.enterText(name, '  ""  ');
        await tester.tap(submit);
        await waitFor(
          'blank name rejected',
          () => find
              .text(AppLocalizationsEn().cardTemplateNameEmpty)
              .evaluate()
              .isNotEmpty,
        );
        await tester.enterText(name, '  "CLOZE"  ');
        await tester.tap(submit);
        await waitFor(
          'duplicate native type rejected',
          () => find
              .text('A note type with this name already exists.')
              .evaluate()
              .isNotEmpty,
        );
        await cancel();
        unchanged();
        await openRename('Basic');
        expect(submit.hitTestable(), findsOneWidget);
        expect(tester.widget<FilledButton>(submit).onPressed, isNotNull);
        final beforeNoOpGets = observed.notetypeGets;
        final beforeNoOpLookups = observed.notetypeNameLookups;
        final beforeNoOpUpdates = observed.updates;
        final changed = find.text(
          'The source note type or collection changed. Reopen the editor.',
        );
        final unsupported = find.text(
          'The current note type metadata cannot be safely preserved.',
        );
        final uncertain = find.text(
          'The rename may already be committed. Close this editor and check note types before trying again.',
        );
        await tester.tap(submit);
        try {
          await waitFor(
            'no-op closes without native update',
            () =>
                name.evaluate().isEmpty ||
                changed.evaluate().isNotEmpty ||
                unsupported.evaluate().isNotEmpty ||
                uncertain.evaluate().isNotEmpty,
          );
        } finally {
          debugPrint(
            'Rename UI no-op: gone=${name.evaluate().isEmpty} '
            'changed=${changed.evaluate().isNotEmpty} '
            'unsupported=${unsupported.evaluate().isNotEmpty} '
            'uncertain=${uncertain.evaluate().isNotEmpty} '
            'gets=${observed.notetypeGets - beforeNoOpGets} '
            'lookups=${observed.notetypeNameLookups - beforeNoOpLookups} '
            'updates=${observed.updates - beforeNoOpUpdates}',
          );
        }
        expect(
          name,
          findsNothing,
          reason: 'no-op closes without native update',
        );
        expect(observed.updates, 0);
        expect(
          directNoOpError,
          isNull,
          reason: 'direct no-op must also succeed',
        );
        unchanged();
        await openRename('Basic');
        await tester.enterText(name, '  Cafe\u0301 renamed  ');
        await tester.tap(submit);
        await waitFor(
          'verified same ID native rename',
          () => name.evaluate().isEmpty,
        );
        expect(observed.updates, 1);
        unchanged();
        await stage('confirmed renamed existing type', () async {
          final renamed = await api.getNotetype(seeded.basic);
          _expectNameOnly(renamed, seeded.source, 'Café renamed');
          expect(
            (await api.getNotetypeIdByName('Café renamed')).ntid,
            seeded.basic,
          );
          expect(
            (await api.getNotetypeNames()).entries.any(
              (e) => e.name == 'Basic',
            ),
            isFalse,
          );
          expect(await _currentDefault(api), seeded.defaultId);
          expect(
            (await api.getNote(seeded.note)).fields.first,
            'Basic field 0',
          );
          return true;
        });
        await openRename('Café renamed');
        await tester.enterText(name, 'CAFÉ RENAMED');
        await tester.tap(submit);
        await waitFor(
          'case-only same ID rename',
          () => name.evaluate().isEmpty,
        );
        expect(observed.updates, 2);
        unchanged();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();

        // Actual Add Note now uses the real original default. Its advisory and
        // controllers survive rename of that same selected type.
        await tester.pumpWidget(
          app(NoteEditorScreen.newNote(newNotePort: controller)),
        );
        await waitFor(
          'actual new draft loaded',
          () => field.evaluate().isNotEmpty,
        );
        final newField = tester.widget<TextField>(field).controller!;
        final typeName = await stage(
          'actual default name',
          () async => (await api.getNotetype(Int64(seeded.defaultId))).name,
        );
        await tester.enterText(field, 'New unsaved draft');
        await openRename(typeName);
        await tester.enterText(name, 'Fresh default name');
        await tester.tap(submit);
        await waitFor('new draft rename closed', () => name.evaluate().isEmpty);
        expect(tester.widget<TextField>(field).controller, same(newField));
        expect(newField.text, 'New unsaved draft');
        expect(observed.updates, 3);
        final existing = await stage(
          'same default expected duplicate note',
          () async => api.getNote(
            seeded.defaultId == seeded.cloze.toInt()
                ? seeded.clozeNote
                : seeded.note,
          ),
        );
        await tester.enterText(field, existing.fields.first);
        await waitFor(
          'refreshed actual Core duplicate advisory after rename',
          () => find
              .byKey(const ValueKey('note-editor-duplicate-warning'))
              .evaluate()
              .isNotEmpty,
        );
        expect(tester.widget<TextField>(field).controller, same(newField));
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await stage('close actual UI no note save', () async {
          expect(await _currentDefault(api), seeded.defaultId);
          await runtime.close();
          final after = fixture.snapshot();
          for (final table in seeded.rows.keys.where(
            (t) => t != 'notetypes' && t != 'col',
          )) {
            expect(after[table], seeded.rows[table], reason: table);
          }
          return true;
        });
      } on Object {
        failed = true;
        rethrow;
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        if (created && unconfirmed.isEmpty) {
          try {
            await stage('close disposable UI fixture', () async {
              await runtime.close();
              return true;
            });
            root.deleteSync(recursive: true);
          } on Object {
            if (!failed) rethrow;
          }
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test('actual native rename rejects stale admission and one lost committed response cannot replay', () async {
    final root = await Directory.systemTemp.createTemp(
      'anki-native-rename-lease-',
    );
    final source = _CoreFixture(root, 'source');
    final control = _CoreFixture(root, 'control');
    late _ObservedRenameCore observed;
    final runtime = source.createRuntime(observe: (owner) => observed = owner);
    final other = control.createRuntime();
    final api = CoreCollectionServices(runtime.runCoreServiceMethod);
    final controlApi = CoreCollectionServices(other.runCoreServiceMethod);
    final controller = CollectionCardBrowserController(runtime);
    final pending = <Object>{};
    Future<T> stage<T>(String label, Future<T> Function() action) {
      final token = Object();
      pending.add(token);
      return Future<T>.sync(action)
          .whenComplete(() => pending.remove(token))
          .timeout(
            const Duration(seconds: 12),
            onTimeout: () =>
                throw StateError('Rename native stage incomplete: $label'),
          );
    }

    final changed = isA<CoreNoteTypeRenameException>().having(
      (e) => e.reason,
      'reason',
      CoreNoteTypeRenameError.changed,
    );
    final uncertain = isA<CoreNoteTypeRenameException>().having(
      (e) => e.reason,
      'reason',
      CoreNoteTypeRenameError.unconfirmed,
    );
    try {
      await stage('control native seed', () => other.openCore(control.profile));
      final controlType = (await controlApi.getNotetypeIdByName('Basic')).ntid;
      await _seedNote(other, controlApi, controlType, 'Independent control');
      await controlApi.addMediaFile(
        media.AddMediaFileRequest(
          desiredName: 'control-rename.bin',
          data: Uint8List.fromList([9, 8, 7]),
        ),
      );
      final controlTypes = await controlApi.getNotetypeNames();
      final controlDefault = await _currentDefault(controlApi);
      await stage('control closed', other.close);
      final controlBefore = control.snapshot();
      final controlMedia = _media(control);

      await stage(
        'actual source opened',
        () => runtime.openCore(source.profile),
      );
      final basic = (await api.getNotetypeIdByName('Basic')).ntid;
      final cloze = (await api.getNotetypeIdByName('Cloze')).ntid;
      final basicNote = await _seedNote(runtime, api, basic, 'Basic');
      final clozeNote = await _seedNote(runtime, api, cloze, 'Cloze');
      final collision = (await api.getNotetype(basic)).deepCopy()
        ..id = Int64.ZERO
        ..name = 'Café collision';
      await api.addNotetype(collision);
      final defaultId = await _currentDefault(api);
      final basicBefore = await api.getNotetype(basic);
      final clozeBefore = await api.getNotetype(cloze);
      final sourceMediaFile = await api.addMediaFile(
        media.AddMediaFileRequest(
          desiredName: 'rename.bin',
          data: Uint8List.fromList([1, 3, 5]),
        ),
      );
      expect(sourceMediaFile.val, 'rename.bin');
      await stage('source close baseline', runtime.close);
      final sourceBefore = source.snapshot();
      final sourceMedia = _media(source);
      await stage(
        'source reopen baseline',
        () => runtime.openCore(source.profile),
      );

      Future<CoreNoteTypeRenameTarget> prepare(Int64 nid, String name) async {
        final content = await controller.loadNote(nid);
        final provenance = content.duplicateProvenance!;
        expect(controller.canRenameCoreNoteType(provenance), isTrue);
        return controller.prepareCoreNoteTypeRename(
          provenance: provenance,
          displayedName: name,
          originalDraft: null,
          isCurrentEditor: () => true,
        );
      }

      final oldContent = await controller.loadNote(basicNote);
      // Pinned Core recomputes reqs before every UpdateNotetype. A malformed
      // native read response must fail before calling that mutation.
      for (final (type, field) in [
        (basicBefore, 'Front'),
        (clozeBefore, 'Text'),
      ]) {
        expect(type.fields.first.name, field);
        expect(type.config.reqs, hasLength(1));
        expect(type.config.reqs.single.cardOrd, 0);
        expect(
          type.config.reqs.single.kind,
          types.Notetype_Config_CardRequirement_Kind.KIND_ANY,
        );
        expect(type.config.reqs.single.fieldOrds, [0]);
      }
      observed.corruptNextRequirements = true;
      await expectLater(
        controller.prepareCoreNoteTypeRename(
          provenance: oldContent.duplicateProvenance!,
          displayedName: 'Basic',
          originalDraft: null,
          isCurrentEditor: () => true,
        ),
        throwsA(
          isA<CoreNoteTypeRenameException>().having(
            (e) => e.reason,
            'reason',
            CoreNoteTypeRenameError.unsupported,
          ),
        ),
      );
      expect(observed.corruptedRequirements, 1);
      expect(observed.updates, 0);
      expect(await api.getNotetype(basic), basicBefore);
      expect(await _currentDefault(api), defaultId);
      final staleTarget = await prepare(basicNote, 'Basic');
      final owner = runtime.coreBackend;
      final lifecycle = runtime.pendingCollectionLifecycle;
      final entered = Completer<void>();
      final release = Completer<void>();
      final held = stage(
        'held true native type read',
        () => runtime.withCoreCollection((backend, _) async {
          final direct = CoreCollectionServices(
            (service, method, bytes) =>
                backend.runServiceMethod(service, method, bytes),
          );
          expect((await direct.getNotetype(basic)).id, basic);
          entered.complete();
          await release.future;
        }, exclusive: true),
      );
      Future<void>? queued;
      Future<void>? switching;
      try {
        await entered.future.timeout(const Duration(seconds: 12));
        queued = expectLater(
          staleTarget.save('Queued old ABA must not rename'),
          throwsA(changed),
        );
        switching = stage(
          'same-profile transition',
          () => runtime.switchProfile(source.profile, () async {}),
        );
        expect(runtime.coreAdvisoryReady, isFalse);
      } finally {
        release.complete();
        await held;
        await queued;
        await switching;
      }
      expect(runtime.coreBackend, same(owner));
      expect(runtime.pendingCollectionLifecycle, isNot(same(lifecycle)));
      expect(
        controller.canRenameCoreNoteType(oldContent.duplicateProvenance!),
        isFalse,
      );
      await expectLater(
        controller.prepareCoreNoteTypeRename(
          provenance: oldContent.duplicateProvenance!,
          displayedName: 'Basic',
          originalDraft: null,
          isCurrentEditor: () => true,
        ),
        throwsA(changed),
      );
      await expectLater(
        staleTarget.save('Old ABA must not rename'),
        throwsA(changed),
      );
      expect(observed.updates, 0);

      final beforeExport = await prepare(basicNote, 'Basic');
      final epoch = runtime.coreAdvisoryEpoch;
      final exportLife = runtime.pendingCollectionLifecycle;
      final bytes = await stage(
        'actual consuming COLPKG export',
        () =>
            CoreCollectionFlows(runtime)
                .exportCollectionPackage(includeMedia: true, legacy: false),
      );
      expect(bytes, isNotEmpty);
      expect(runtime.coreBackend, same(owner));
      expect(runtime.pendingCollectionLifecycle, same(exportLife));
      expect(runtime.coreAdvisoryEpoch, isNot(same(epoch)));
      await expectLater(
        beforeExport.save('Old export must not rename'),
        throwsA(changed),
      );
      expect(observed.updates, 0);
      await stage('cold postexport baseline', runtime.close);
      final postExport = source.snapshot();
      for (final table in sourceBefore.keys.where(
        (t) => t != 'col' && t != 'config',
      )) {
        expect(postExport[table], sourceBefore[table], reason: table);
      }
      expect(_media(source), sourceMedia);
      await stage(
        'reopen exact postexport baseline',
        () => runtime.openCore(source.profile),
      );

      final fresh = await prepare(basicNote, 'Basic');
      await expectLater(
        fresh.save('  "CAFE\u0301 COLLISION"  '),
        throwsA(
          isA<CoreNoteTypeRenameException>().having(
            (e) => e.reason,
            'reason',
            CoreNoteTypeRenameError.duplicate,
          ),
        ),
      );
      expect(observed.updates, 0);
      final receipt = await stage(
        'verified Basic rename',
        () => fresh.save('Verified Basic'),
      );
      expect(receipt.id, basic);
      expect(receipt.name, 'Verified Basic');
      expect(observed.updates, 1);
      _expectNameOnly(
        await api.getNotetype(basic),
        basicBefore,
        'Verified Basic',
      );
      expect(await _currentDefault(api), defaultId);
      final clozeTarget = await prepare(clozeNote, 'Cloze');
      observed.loseNextUpdate = true;
      await expectLater(
        clozeTarget.save('Confirmed lost Cloze response'),
        throwsA(uncertain),
      );
      expect(observed.updates, 2);
      await expectLater(clozeTarget.save('Do not replay'), throwsA(uncertain));
      expect(observed.updates, 2);
      _expectNameOnly(
        await api.getNotetype(cloze),
        clozeBefore,
        'Confirmed lost Cloze response',
      );
      expect(await _currentDefault(api), defaultId);
      await stage('cold source verification', runtime.close);
      final after = source.snapshot();
      for (final table in postExport.keys.where(
        (t) => t != 'notetypes' && t != 'col',
      )) {
        expect(after[table], postExport[table], reason: table);
      }
      // Only the two exact note type rows may change their name and mtime/usn.
      final rowDb = sqlite3.open(
        source.collectionPath,
        mode: OpenMode.readOnly,
      );
      try {
        registerUnicaseCollation(rowDb);
        final columns = rowDb
            .select('PRAGMA table_info(notetypes)')
            .map((r) => r['name'])
            .toList();
        final idIndex = columns.indexOf('id');
        final nameIndex = columns.indexOf('name');
        final mtimeIndex = columns.indexOf('mtime_secs');
        final usnIndex = columns.indexOf('usn');
        expect(
          [idIndex, nameIndex, mtimeIndex, usnIndex].every((i) => i >= 0),
          isTrue,
        );
        final expected = postExport['notetypes']!;
        final actual = after['notetypes']!;
        expect(actual.length, expected.length);
        for (var i = 0; i < expected.length; i++) {
          final previous = expected[i];
          final next = actual[i];
          expect(next[idIndex], previous[idIndex]);
          if (previous[idIndex] == basic.toInt() ||
              previous[idIndex] == cloze.toInt()) {
            expect(
              next[nameIndex],
              previous[idIndex] == basic.toInt()
                  ? 'Verified Basic'
                  : 'Confirmed lost Cloze response',
            );
            for (var j = 0; j < columns.length; j++) {
              if (j != nameIndex && j != mtimeIndex && j != usnIndex) {
                expect(next[j], previous[j]);
              }
            }
          } else {
            expect(next, previous);
          }
        }
      } finally {
        rowDb.close();
      }
      expect(_media(source), sourceMedia);
      expect(control.snapshot(), controlBefore);
      expect(_media(control), controlMedia);
      await stage('source cold reopen', () => runtime.openCore(source.profile));
      _expectNameOnly(
        await api.getNotetype(basic),
        basicBefore,
        'Verified Basic',
      );
      _expectNameOnly(
        await api.getNotetype(cloze),
        clozeBefore,
        'Confirmed lost Cloze response',
      );
      expect(await _currentDefault(api), defaultId);
      await stage('source cold close', runtime.close);
      expect(source.snapshot(), after);
      await stage(
        'independent cold control reopen',
        () => other.openCore(control.profile),
      );
      expect(await controlApi.getNotetypeNames(), controlTypes);
      expect(await _currentDefault(controlApi), controlDefault);
      await stage('independent cold control close', other.close);
      expect(control.snapshot(), controlBefore);
      expect(_media(control), controlMedia);
    } finally {
      if (pending.isEmpty) {
        await runtime.close();
        await other.close();
        await root.delete(recursive: true);
      } else {
        throw StateError(
          'Native rename fixture retained: an operation is unconfirmed',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
