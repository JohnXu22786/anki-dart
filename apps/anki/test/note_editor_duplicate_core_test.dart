/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as types;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart' show NoteFieldsCheckStatus, ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

final class _NativeFixtureAsync {
  _NativeFixtureAsync(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('Native duplicate fixture: $stage');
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
    debugPrint('Native duplicate fixture: $stage (start)');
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
      debugPrint('Native duplicate fixture: $stage (done)');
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
    debugPrint('Native duplicate fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('Native duplicate fixture: $stage (tap done)');
    await tester.pump();
  }
}

const _tables = <(String, String)>[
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
];

Map<String, Object> _cold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    return {
      for (final (table, order) in _tables)
        table: [
          for (final row in db.select(
            table == 'notes'
                ? 'SELECT *, hex(flds) AS flds_hex, hex(sfld) AS sfld_hex FROM notes ORDER BY $order'
                : 'SELECT * FROM $table ORDER BY $order',
          ))
            Map<String, Object?>.of(row),
        ],
    };
  } finally {
    db.close();
  }
}

// Every observation is a SELECT through the live native lease. Hex preserves
// bytes and SQLite's typeof distinguishes NULL, TEXT, BLOB and numerics.
Future<Map<String, Object>> _live(CollectionRuntime runtime) =>
    runtime.withCoreCollection((backend, _) async {
      Future<List<Object?>> query(String sql) async {
        final bytes = await backend.runDbCommand(
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                'kind': 'query',
                'sql': sql,
                'args': <Object>[],
                'first_row_only': false,
              }),
            ),
          ),
        );
        return (jsonDecode(utf8.decode(bytes)) as List).cast<Object?>();
      }

      final result = <String, Object>{};
      for (final (table, order) in _tables) {
        final columns = await query('PRAGMA table_info($table)');
        final names = columns.map((row) => (row! as List)[1] as String);
        final expressions = names
            .map((name) {
              final column = '"${name.replaceAll('"', '""')}"';
              return "typeof($column)||':'||hex($column)";
            })
            .join(',');
        result[table] = await query(
          'SELECT $expressions FROM $table ORDER BY $order',
        );
      }
      return result;
    }, exclusive: true);

List<Map<String, Object?>> _rows(Map<String, Object> snapshot, String table) =>
    (snapshot[table]! as List).cast<Map<String, Object?>>();

final class _ProbeGate {
  final returned = Completer<void>();
  final release = Completer<void>();
}

final class _ObservedCore
    implements CoreBackendTransport, CoreBackendTransportWithStartAck {
  _ObservedCore(this.native);
  final NativeCoreBackendTransport native;
  int probes = 0;
  _ProbeGate? gate;
  bool omitNotetypeConfig = false;
  int omittedNotetypeConfigs = 0;

  Uint8List _projectNotetype(int service, int method, Uint8List response) {
    if (!omitNotetypeConfig ||
        service != CoreCollectionServices.backendNotetypesServiceId ||
        method != CoreCollectionServices.backendNotetypesGetMethodId) {
      return response;
    }
    // A malformed response fixture only: the real returned notetype is not
    // modified in storage, and every other native response is untouched.
    final type = types.Notetype.fromBuffer(response);
    expect(type.hasConfig(), isTrue);
    type.clearConfig();
    expect(type.hasConfig(), isFalse);
    omittedNotetypeConfigs++;
    return type.writeToBuffer();
  }

  bool _check(int service, int method) =>
      service == CoreCollectionServices.backendNotesServiceId && method == 11;

  @override
  Future<Uint8List> runServiceMethod(
    int service,
    int method,
    Uint8List request, {
    bool allowConcurrent = false,
  }) async {
    final isProbe = _check(service, method);
    final pending = isProbe ? gate : null;
    if (isProbe) {
      probes++;
      if (pending != null) gate = null;
    }
    final response = await native.runServiceMethod(
      service,
      method,
      request,
      allowConcurrent: allowConcurrent,
    );
    if (pending != null) {
      pending.returned.complete();
      await pending.release.future;
    }
    return _projectNotetype(service, method, response);
  }

  @override
  Future<Uint8List> runServiceMethodWithStartAck(
    int service,
    int method,
    Uint8List request, {
    required void Function() onStarted,
    bool allowConcurrent = false,
  }) {
    if (_check(service, method)) probes++;
    return native
        .runServiceMethodWithStartAck(
          service,
          method,
          request,
          onStarted: onStarted,
          allowConcurrent: allowConcurrent,
        )
        .then((response) => _projectNotetype(service, method, response));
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

void main() {
  testWidgets(
    'actual Native Core duplicate advisory stays nonfatal and owner-bound',
    (tester) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      await tester.binding.setSurfaceSize(const Size(1000, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final f = _NativeFixtureAsync(tester);
      final root = Directory.systemTemp.createTempSync(
        'native-duplicate-advisory-',
      );
      const a = ProfileId.defaultId;
      const b = ProfileId('native-duplicate-control');
      String location(ProfileId p) =>
          '${root.path}/${p.value}/collection.anki2';
      Directory folder(ProfileId p) => Directory('${root.path}/${p.value}');
      Map<String, List<int>> mediaSnapshot(ProfileId profile) => {
        for (final file in Directory(
          '${folder(profile).path}/media',
        ).listSync().whereType<File>())
          file.uri.pathSegments.last: file.readAsBytesSync(),
      };
      late CollectionRuntime runtime;
      late CoreCollectionServices services;
      late Int64 basicId, clozeId, otherId, sourceId;
      late Map<String, Object> initialA, initialB;
      late Map<String, List<int>> mediaA, mediaB;
      late int beforeSaveNotes, beforeSaveCards;
      const storedFirst = '<b>Café</b><img src="dup.png">';
      const similar = '<i>Cafe\u0301</i><img src="dup.png">';
      const clozeFirst = '{{c1::duplicate}} text';
      var created = false;
      var closed = true;
      var cancelled = 0;
      _ProbeGate? heldGate;
      Future<void>? transitionReceipt;
      Future<void>? queuedReceipt;
      (Object, StackTrace)? receiptFailure;
      Completer<void>? releaseProfile;
      Future<void> observe(Future<void> work) => work.then<void>(
        (_) {},
        onError: (Object error, StackTrace stack) {
          receiptFailure ??= (error, stack);
        },
      );
      void verifyReceipts() {
        if (receiptFailure case final error?) {
          Error.throwWithStackTrace(error.$1, error.$2);
        }
      }

      final warning = find.byKey(const Key('note-editor-duplicate-warning'));
      final unavailable = find.byKey(
        const Key('note-editor-duplicate-unavailable'),
      );
      final front = find.byKey(const Key('note-field-0'));
      final back = find.byKey(const Key('note-field-1'));
      TextEditingController field(Finder target) =>
          tester.widget<TextField>(target).controller!;
      CollectionCardBrowserController port() =>
          CollectionCardBrowserController(runtime);

      Future<void> open(ProfileId profile) async {
        await runtime.switchProfile(profile, () async {});
        closed = false;
        await runtime.openCore(profile);
        expect(runtime.openProfileId, profile);
        expect(runtime.coreAdvisoryReady, isTrue);
      }

      Future<void> close() async {
        await runtime.close();
        closed = true;
      }

      Future<void> baselineDefault() async {
        await services.setConfigJsonNoUndo(
          'curModel',
          utf8.encode(basicId.toString()),
        );
        final draft = await port().loadNewNote();
        expect(draft.notetypeId, basicId);
        expect(draft.duplicateCheck, isNotNull);
        expect(draft.content.labels.first, 'Front');
      }

      Future<void> mount({Int64? editId}) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        final controller = port();
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: editId == null
                ? NoteEditorScreen.newNote(
                    newNotePort: controller,
                    onCancel: () => cancelled++,
                  )
                : NoteEditorScreen(port: controller, noteId: editId),
          ),
        );
        await f.until(
          'actual Core fields ready',
          () => front.evaluate().length == 1,
        );
        await f.settle('actual Core editor ready');
        if (editId == null) {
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

      Future<void> unmount() async {
        await tester.pumpWidget(const SizedBox());
        await f.settle('actual Core editor unmounted');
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
          'actual Core duplicate warning',
          () => warning.evaluate().length == 1,
        );
        expect(unavailable, findsNothing);
      }

      Future<void> noWarning(Int64 type, NoteFieldsCheckStatus status) async {
        await tester.pump(const Duration(milliseconds: 350));
        Future<void> barrier() => f.action(
          'actual Core advisory queue barrier',
          () async {
            await runtime.withCoreCollection((_, _) async {}, exclusive: true);
          },
        );
        await barrier();
        await tester.pump(const Duration(milliseconds: 350));
        await barrier();
        await f.settle('actual Core advisory result settled');
        expect(warning, findsNothing);
        expect(unavailable, findsNothing);
        final values = [field(front).text, field(back).text];
        await f.action('actual Core affirmative status', () async {
          final fresh = (await port().duplicateDraft(type)).duplicateCheck!;
          expect(await fresh.check(values), status);
        });
      }

      Future<void> chooseType(Int64 id, String label) async {
        await f.tap(
          'actual Core type picker',
          find.byKey(const Key('note-editor-select-note-type')),
        );
        await f.settle('actual Core type popup');
        final item = find.byElementPredicate((element) {
          final widget = element.widget;
          if (widget is! DropdownMenuItem<Int64> || widget.value != id) {
            return false;
          }
          final route = ModalRoute.of(element);
          return route is PopupRoute<dynamic> && route.isCurrent;
        });
        final choice = find.descendant(of: item, matching: find.text(label));
        await f.until(
          'exact Core type item',
          () => item.evaluate().length == 1,
        );
        expect(choice, findsOneWidget);
        await f.tap('actual Core type choice', choice);
        await f.settle('changed Core layout');
        expect(item, findsNothing);
      }

      try {
        await f.action('seed actual native collections and identical IDs', () async {
          runtime = CollectionRuntime(
            locationForProfile: (profile) async => location(profile),
            coreOwnsCollection: true,
            createCoreBackend: (_) async => _ObservedCore(
              await NativeCoreBackendTransport.open(
                initRequest: BackendInit().writeToBuffer(),
              ),
            ),
            openCoreCollectionForProfile: (profile, backend, location) async {
              final directory = folder(profile);
              final mediaDir = await Directory('${directory.path}/media')
                  .create(recursive: true);
              await backend.openCollection(
                collectionPath: location,
                mediaFolderPath: mediaDir.path,
                mediaDbPath: '${directory.path}/media.db',
              );
            },
          );
          created = true;
          services = CoreCollectionServices(runtime.runCoreServiceMethod);
          await open(a);
          basicId = (await services.getNotetypeIdByName('Basic')).ntid;
          clozeId = (await services.getNotetypeIdByName('Cloze')).ntid;
          otherId = (await services.getNotetypeIdByName(
            'Basic (and reversed card)',
          )).ntid;
          expect({basicId, clozeId, otherId}, hasLength(3));
          final basic = await services.getNotetype(basicId);
          expect(
            basic.fields.every(
              (field) => field.hasOrd() && field.config.id != Int64.ZERO,
            ),
            isTrue,
          );
          expect(
            basic.fields.map((field) => field.config.id).toSet(),
            hasLength(basic.fields.length),
          );
          await services.setConfigJsonNoUndo(
            'normalize_note_text',
            utf8.encode('true'),
          );
          Future<Int64> seed(Int64 type, String value) async {
            final note = await services.newNote(type);
            note.fields[0] = value;
            note.fields[1] = 'Existing answer';
            return (await services.addNote(
              notes.AddNoteRequest(note: note, deckId: Int64.ONE),
            )).noteId;
          }

          await seed(clozeId, clozeFirst);
          await seed(otherId, 'Other type only');
          final mediaFile = await services.addMediaFile(
            media.AddMediaFileRequest(
              desiredName: 'dup.png',
              data: base64Decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aD1sAAAAASUVORK5CYII=',
              ),
            ),
          );
          expect(mediaFile.val, 'dup.png');
          sourceId = await seed(basicId, storedFirst);
          final card = (await services.cardsOfNote(sourceId)).cids.single;
          final states = scheduler.SchedulingStates.fromBuffer(
            await runtime.runCoreServiceMethod(
              CoreCollectionServices.backendSchedulerServiceId,
              23,
              cards.CardId(cid: card).writeToBuffer(),
            ),
          );
          await services.answerCard(
            scheduler.CardAnswer(
              cardId: card,
              currentState: states.current,
              newState: states.good,
              rating: scheduler.CardAnswer_Rating.GOOD,
              answeredAtMillis: Int64(DateTime.now().millisecondsSinceEpoch),
              millisecondsTaken: 1200,
            ),
          );
          await baselineDefault();
          await runtime.flushPendingWrites();
          await close();
          initialA = _cold(location(a));
          mediaA = mediaSnapshot(a);
          // Copy only a closed native collection and its media database/files.
          for (final entry in folder(a).listSync(recursive: true)) {
            final relative = entry.path.substring(folder(a).path.length);
            final destination = '${folder(b).path}$relative';
            if (entry is Directory) {
              Directory(destination).createSync(recursive: true);
            } else if (entry is File) {
              File(destination).parent.createSync(recursive: true);
              entry.copySync(destination);
            }
          }
          await open(b);
          final note = await services.getNote(sourceId);
          expect(note.notetypeId, basicId);
          note.fields[0] = 'Independent owner';
          await services.updateNote(note);
          await baselineDefault();
          await close();
          initialB = _cold(location(b));
          mediaB = mediaSnapshot(b);
          await open(a);
        });

        await f.action('real native raw advisory states are read-only', () async {
          final basic = (await port().duplicateDraft(basicId)).duplicateCheck!;
          final cloze = (await port().duplicateDraft(clozeId)).duplicateCheck!;
          final before = await _live(runtime);
          final malformedObserver = runtime.coreBackend! as _ObservedCore;
          malformedObserver.omitNotetypeConfig = true;
          try {
            final malformed = await port().duplicateDraft(basicId);
            expect(
              malformedObserver.omittedNotetypeConfigs,
              greaterThanOrEqualTo(1),
            );
            expect(malformed.notetypeId, basicId);
            expect(malformed.duplicateCheck, isNull);
            expect(malformed.content.duplicateProvenance, isNull);
          } finally {
            malformedObserver.omitNotetypeConfig = false;
          }
          expect((await services.getNotetype(basicId)).hasConfig(), isTrue);
          expect(await _live(runtime), before);
          expect(
            await basic.check([similar, 'new']),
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
            await basic.check([similar, '{{c1::wrong type}}']),
            NoteFieldsCheckStatus.noteTypeNotCloze,
          );
          expect(
            await cloze.check([clozeFirst, 'new']),
            NoteFieldsCheckStatus.duplicate,
          );
          expect(
            await cloze.check(['no deletion', 'new']),
            NoteFieldsCheckStatus.missingCloze,
          );
          expect(
            await cloze.check([clozeFirst, '{{c2::wrong field}}']),
            NoteFieldsCheckStatus.fieldNotCloze,
          );
          expect(await _live(runtime), before);
          expect(mediaSnapshot(a), mediaA);
          // Real Core's same-width/label change to a field identity must reject
          // the old advisory before it asks the duplicate RPC.
          final type = await services.getNotetype(basicId);
          final original = types.Notetype.fromBuffer(type.writeToBuffer());
          var next = Int64.ONE;
          while (type.fields.any((field) => field.config.id == next)) {
            next += Int64.ONE;
          }
          type.fields.first.config.id = next;
          await services.updateNotetype(type);
          final updated = await services.getNotetype(basicId);
          expect(updated.fields.first.config.id, next);
          expect(
            updated.fields.map((field) => field.name),
            original.fields.map((field) => field.name),
          );
          final changed = await _live(runtime);
          final observer = runtime.coreBackend! as _ObservedCore;
          final calls = observer.probes;
          expect(await basic.check([similar, 'new']), isNull);
          expect(observer.probes, calls);
          expect(await _live(runtime), changed);
          final fresh = (await port().duplicateDraft(basicId)).duplicateCheck!;
          expect(
            await fresh.check([similar, 'new']),
            NoteFieldsCheckStatus.duplicate,
          );
          await services.updateNotetype(original);
          expect(
            (await services.getNotetype(basicId)).fields.first.config.id,
            original.fields.first.config.id,
          );
          await baselineDefault();
        });

        // Actual duplicate-as-new from a stored note carries the exact seed
        // provenance; cancellation never writes a note, card or review.
        final beforeCancel = await f.real(
          'actual cancellation baseline',
          () => _live(runtime),
        );
        await mount(editId: sourceId);
        await f.tap(
          'actual existing editor text tools',
          find.byTooltip('Change selected text'),
        );
        await f.settle('existing editor tools');
        await f.tap(
          'actual Duplicate as new note',
          find.text('Duplicate as new note'),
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
        await f.settle('return to existing native editor');
        expect(warning, findsNothing);
        await unmount();
        await f.action('cancel has no physical note changes', () async {
          final after = await _live(runtime);
          for (final table in [
            'notes',
            'cards',
            'revlog',
            'graves',
            'fields',
            'templates',
            'notetypes',
          ]) {
            expect(after[table], beforeCancel[table], reason: table);
          }
          expect(mediaSnapshot(a), mediaA);
        });

        await mount();
        await enter(front, similar);
        await warned();
        await enter(front, 'Different first field');
        await noWarning(basicId, NoteFieldsCheckStatus.normal);
        await enter(front, similar);
        await warned();
        await enter(back, '{{c2::wrong type}}');
        await noWarning(basicId, NoteFieldsCheckStatus.noteTypeNotCloze);
        await enter(back, 'New duplicate answer');
        await warned();
        await chooseType(clozeId, 'Cloze');
        await noWarning(clozeId, NoteFieldsCheckStatus.missingCloze);
        await enter(front, clozeFirst);
        await warned();
        await chooseType(basicId, 'Basic');
        await noWarning(basicId, NoteFieldsCheckStatus.noteTypeNotCloze);
        await enter(front, similar);
        await enter(back, 'New duplicate answer');
        await warned();
        await f.tap(
          'real Core template entry',
          find.byKey(const Key('note-editor-edit-card-templates')),
        );
        await f.until(
          'actual template route',
          () =>
              find
                  .byKey(const Key('card-template-editor-text'))
                  .evaluate()
                  .length ==
              1,
        );
        await f.tap(
          'actual template back',
          find.byKey(const Key('card-template-editor-back')),
        );
        await f.settle('returned to exact Core draft');
        await warned();
        final beforeSave = await f.real(
          'actual duplicate save baseline',
          () => _live(runtime),
        );
        beforeSaveNotes = (beforeSave['notes']! as List).length;
        beforeSaveCards = (beforeSave['cards']! as List).length;
        final previousFront = field(front);
        await f.tap(
          'continue actual duplicate save',
          find.byKey(const Key('note-editor-save')),
        );
        await f.until(
          'actual new draft after one save',
          () =>
              front.evaluate().length == 1 &&
              !identical(field(front), previousFront),
        );
        await f.action('one real duplicate note/card only', () async {
          final after = await _live(runtime);
          expect(after['notes'], hasLength(beforeSaveNotes + 1));
          expect(after['cards'], hasLength(beforeSaveCards + 1));
          expect(after['revlog'], beforeSave['revlog']);
          expect(after['graves'], beforeSave['graves']);
        });
        await unmount();
        await f.action('cold source after actual save', () async {
          await close();
          final saved = _cold(location(a));
          final newNotes = _rows(saved, 'notes')
              .where(
                (row) => !_rows(
                  initialA,
                  'notes',
                ).any((old) => old['id'] == row['id']),
              )
              .toList();
          expect(newNotes, hasLength(1));
          expect(newNotes.single['mid'], basicId.toInt());
          expect(
            newNotes.single['flds'],
            '<i>Café</i><img src="dup.png">\u001fNew duplicate answer',
          );
          expect(
            _rows(
              saved,
              'cards',
            ).where((card) => card['nid'] == newNotes.single['id']),
            hasLength(1),
          );
          expect(_cold(location(b)), initialB);
          expect(mediaSnapshot(a), mediaA);
          expect(mediaSnapshot(b), mediaB);
          await open(a);
          await baselineDefault();
        });

        // Painted warning has to disappear as soon as an owner transition is
        // requested, even though the same underlying Core collection can reopen.
        await mount();
        await enter(front, similar);
        await warned();
        final owner = runtime.coreBackend! as _ObservedCore;
        final oldAccess = await f.real(
          'capture old Core advisory',
          () async => (await port().duplicateDraft(basicId)).duplicateCheck!,
        );
        final oldEpoch = runtime.coreAdvisoryEpoch;
        final gate = _ProbeGate();
        heldGate = gate;
        owner.gate = gate;
        await enter(front, 'different');
        await f.until(
          'actual native NoteFieldsCheck returned before release',
          () => gate.returned.isCompleted,
        );
        final count = owner.probes;
        final admitted = await tester.runAsync(() async {
          queuedReceipt = observe(
            oldAccess.check([similar, '']).then<void>((value) {
              expect(value, isNull);
            }),
          );
          transitionReceipt = observe(runtime.switchProfile(a, () async {}));
          return true;
        });
        expect(admitted, isTrue);
        expect(runtime.coreAdvisoryEpoch, isNot(same(oldEpoch)));
        expect(runtime.coreAdvisoryReady, isFalse);
        await tester.pump();
        await tester.pump();
        expect(warning, findsNothing);
        gate.release.complete();
        await f.action(
          'held native receipt and queued stale check drain',
          () async {
            await queuedReceipt;
            await transitionReceipt;
            verifyReceipts();
          },
        );
        expect(owner.probes, count);
        expect(oldAccess.isCurrent(), isFalse);
        await enter(front, similar);
        await f.settle('stale same-profile route cannot recapture');
        expect(warning, findsNothing);
        expect(owner.probes, count);
        await unmount();

        await mount();
        await enter(front, similar);
        await warned();
        final persisting = Completer<void>();
        final allowPersist = Completer<void>();
        releaseProfile = allowPersist;
        final switching = await tester.runAsync(() async {
          transitionReceipt = observe(
            runtime.switchProfile(b, () async {
              persisting.complete();
              await allowPersist.future;
            }),
          );
          return true;
        });
        expect(switching, isTrue);
        await f.until(
          'actual profile selection held',
          () => persisting.isCompleted,
        );
        expect(runtime.coreAdvisoryReady, isFalse);
        await tester.pump();
        await tester.pump();
        expect(warning, findsNothing);
        allowPersist.complete();
        await f.action(
          'switch to same-ID control without rebinding old route',
          () async {
            await transitionReceipt;
            verifyReceipts();
            await runtime.openCore(b);
            expect(runtime.openProfileId, b);
          },
        );
        await enter(front, similar);
        await f.settle('old A draft did not bind B');
        expect(warning, findsNothing);
        await unmount();
        await mount();
        await enter(front, similar);
        await noWarning(basicId, NoteFieldsCheckStatus.normal);
        await enter(front, 'Independent owner');
        await warned();
        await f.tap('cancel fresh B draft', find.byTooltip('Cancel'));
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
        expect(cancelled, 1);
        await unmount();
        await f.action(
          'closed B raw data and media remained unchanged',
          () async {
            await close();
            expect(_cold(location(b)), initialB);
            expect(mediaSnapshot(b), mediaB);
            await open(a);
          },
        );
        await mount();
        await enter(front, similar);
        await warned();
        await unmount();
        expect(tester.takeException(), isNull);
      } finally {
        if (heldGate != null && !heldGate.release.isCompleted) {
          heldGate.release.complete();
        }
        if (releaseProfile != null && !releaseProfile.isCompleted) {
          releaseProfile.complete();
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        try {
          if (queuedReceipt != null || transitionReceipt != null) {
            await f.action('drain admitted native work', () async {
              await queuedReceipt;
              await transitionReceipt;
              verifyReceipts();
            });
          }
          if (created && !closed && !f.uncertain) {
            await f.action('close native fixture', close);
          }
        } finally {
          // Never remove files when an actual native receipt is unconfirmed.
          if ((!created || closed) && !f.uncertain) {
            await f.action(
              'delete closed fixture',
              () => root.delete(recursive: true).then<void>((_) {}),
            );
          }
        }
      }
    },
  );
}
