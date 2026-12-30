/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/note_editor_media.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_protocol/anki/notetypes.pb.dart'
    show Notetype_Template_Config;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
// Use the production collation for physical readback of the unchanged rows.
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

void main() {
  late Directory dir;
  late CollectionRuntime runtime;
  late CollectionCardBrowserController controller;
  late Map<ProfileId, _FaultMedia> stores;
  late Database writer;
  var failNextFlush = false;
  var closedAfterWidget = false;

  final profileA = ProfileId.defaultId;
  final profileB = ProfileId('draft_media_control');
  const filename = 'draft & proof.png';
  const bytes = [1, 4, 9];
  const fields = ['question', 'answer <img src="draft &amp; proof.png">'];
  String aFile() => path.join(dir.path, 'A.anki2');
  String bFile() => path.join(dir.path, 'B.anki2');

  Future<void> open(ProfileId profile) async {
    await runtime.openOrCreate(
      profile,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
  }

  Future<(NewNoteEditorDraft, NoteEditorDraftMedia)> prepared() async {
    final draft = await controller.loadNewNote();
    final media = NoteEditorDraftMedia(draft.owner!);
    final picked = PickedNoteImage(name: filename, bytes: bytes);
    expect(
      await controller.suggestNoteEditorDraftImage(media, picked),
      filename,
    );
    media.images[filename] = NoteEditorDraftImage(bytes);
    return (draft, media);
  }

  Future<int> save(
    NewNoteEditorDraft draft,
    NoteEditorDraftMedia media, {
    List<String>? labels,
  }) => controller.saveNewNoteWithDraftMedia(
    draft: draft,
    media: media,
    fieldLabels: labels ?? draft.content.labels,
    fields: fields,
    tags: const [],
    isCurrent: () => true,
  );

  Matcher mediaError(NoteEditorDraftMediaError reason) =>
      isA<NoteEditorDraftMediaException>().having(
        (error) => error.reason,
        'reason',
        reason,
      );

  Future<({int notes, int cards, List<String> values})> onDisk([
    ProfileId? profile,
  ]) async {
    await runtime.close();
    final readOnly = sqlite3.open(
      profile == profileB ? bFile() : aFile(),
      mode: OpenMode.readOnly,
    );
    try {
      return (
        notes:
            readOnly.select('SELECT count(*) FROM notes').single.columnAt(0)
                as int,
        cards:
            readOnly.select('SELECT count(*) FROM cards').single.columnAt(0)
                as int,
        values: readOnly
            .select('SELECT flds FROM notes ORDER BY id')
            .map((row) => row.columnAt(0) as String)
            .toList(),
      );
    } finally {
      readOnly.close();
    }
  }

  setUp(() async {
    failNextFlush = false;
    closedAfterWidget = false;
    dir = Directory.systemTemp.createTempSync('draft-media-proof-');
    stores = {
      profileA: _FaultMedia(
        Directory(path.join(dir.path, 'A-media'))..createSync(),
      ),
      profileB: _FaultMedia(
        Directory(path.join(dir.path, 'B-media'))..createSync(),
      ),
    };
    runtime = CollectionRuntime(
      locationForProfile: (id) async => id == profileA ? aFile() : bFile(),
      createDriverForProfile: (id) async => CollectionSqliteDriver(
        openDatabase: (location) => writer = sqlite3.open(location),
        mediaStorage: stores[id]!,
        flush: () {
          if (failNextFlush) {
            failNextFlush = false;
            throw StateError('injected note driver flush loss');
          }
        },
      ),
    );
    controller = CollectionCardBrowserController(runtime);
    await open(profileA);
  });

  tearDown(() async {
    for (final media in stores.values) {
      final continuation = media.continuePublication;
      if (continuation != null && !continuation.isCompleted) {
        continuation.complete();
      }
    }
    if (!closedAfterWidget) {
      // Never leave a ten-minute fake-clock teardown behind an assertion.
      // Delete the fixture only after the async owner has actually closed.
      await Zone.root.run(
        () => runtime.close().timeout(const Duration(seconds: 8)),
      );
    }
    await dir.delete(recursive: true);
  });

  const nfdFilename = 'Cafe\u0301 preuve.png';
  const nfcFilename = 'Caf\u00e9 preuve.png';

  Future<(NewNoteEditorDraft, NoteEditorDraftMedia)> unicodeDraft() async {
    final draft = await controller.loadNewNote();
    final media = NoteEditorDraftMedia(draft.owner!);
    final picked = PickedNoteImage(name: nfdFilename, bytes: bytes);
    final chosen = await controller.suggestNoteEditorDraftImage(media, picked);
    expect(chosen, nfcFilename);
    media.images[chosen] = NoteEditorDraftImage(bytes);
    return (draft, media);
  }

  Future<int> saveUnicode(
    NewNoteEditorDraft draft,
    NoteEditorDraftMedia media,
    List<String> content,
  ) => controller.saveNewNoteWithDraftMedia(
    draft: draft,
    media: media,
    fieldLabels: draft.content.labels,
    fields: content,
    tags: const [],
    isCurrent: () => true,
  );

  test('default NFC save projects a decomposed field reference onto exact disk media', () async {
    await runtime.storage!.writeCollectionConfig('normalize_note_text', true);
    final (draft, media) = await unicodeDraft();
    final store = stores[profileA]!;
    expect(await store.list(), isEmpty);
    // A raw NFD literal appears before the same normalization as the note write.
    expect(
      await saveUnicode(draft, media, [
        'Cafe\u0301 question',
        '<img src="$nfdFilename">',
      ]),
      1,
    );
    final persisted = await onDisk();
    expect(persisted.values, [
      'Caf\u00e9 question\u001f<img src="$nfcFilename">',
    ]);
    expect((await store.list()).toList(), [nfcFilename]);
    expect(store.file(nfcFilename).readAsBytesSync(), bytes);
  });

  test('disabled NFC preserves field text and still publishes the picker NFC basename', () async {
    await runtime.storage!.writeCollectionConfig('normalize_note_text', false);
    final (draft, media) = await unicodeDraft();
    final store = stores[profileA]!;
    final expected = ['Cafe\u0301 question', '<img src="$nfcFilename">'];
    // Controls are still stripped by the same persistence projection when
    // NFC is disabled; the generated canonical filename remains exact.
    final withControl = 'Caf\u0007\u00e9 preuve.png';
    expect(
      await saveUnicode(draft, media, [
        expected[0],
        '<img src="$withControl">',
      ]),
      1,
    );
    final persisted = await onDisk();
    expect(persisted.values, [expected.join('\u001f')]);
    expect((await store.list()).toList(), [nfcFilename]);
    expect(store.file(nfcFilename).readAsBytesSync(), bytes);
  });

  test('literal HTML entity decoding does not NFC-normalize a decoded basename twice', () async {
    await runtime.storage!.writeCollectionConfig('normalize_note_text', true);
    final (draft, media) = await unicodeDraft();
    final store = stores[profileA]!;
    const literal = '<img src="Cafe&#x301; preuve.png">';
    expect(noteEditorDraftImageReferences([literal], normalizeText: true), {
      nfdFilename,
    });
    expect(await saveUnicode(draft, media, ['entity proof', literal]), 1);
    final persisted = await onDisk();
    expect(persisted.values, ['entity proof\u001f$literal']);
    expect(await store.list(), isEmpty);
    expect(store.publishWrites, 0);
  });

  test('existing unchanged raw fields are normalized when the stored policy changed', () async {
    final storage = runtime.storage!;
    await storage.writeCollectionConfig('normalize_note_text', false);
    final draft = await controller.loadNewNote();
    final raw = ['old persisted note', '<img src="$nfdFilename">'];
    await controller.saveNewNote(draft: draft, fields: raw, tags: const []);
    final noteId = draft.note!.id;
    final before = await controller.loadNote(noteId);
    expect(before.values, raw);
    await storage.writeCollectionConfig('normalize_note_text', true);

    final media = NoteEditorDraftMedia(before.owner!);
    final chosen = await controller.suggestNoteEditorDraftImage(
      media,
      PickedNoteImage(name: nfdFilename, bytes: bytes),
    );
    expect(chosen, nfcFilename);
    media.images[chosen] = NoteEditorDraftImage(bytes);
    await controller.saveNoteWithDraftMedia(
      noteId: noteId,
      notetypeId: before.notetypeId!,
      media: media,
      fieldLabels: before.labels,
      fields: before.values,
      tags: before.tags,
      isCurrent: () => true,
    );
    final persisted = await onDisk();
    expect(persisted.notes, 1);
    expect(persisted.values, [
      'old persisted note\u001f<img src="$nfcFilename">',
    ]);
    expect(stores[profileA]!.file(nfcFilename).readAsBytesSync(), bytes);
    expect(stores[profileA]!.file(nfdFilename).existsSync(), isFalse);
  });

  test(
    'flush loss retries one committed note and one bound media publication',
    () async {
      final (draft, media) = await prepared();
      final store = stores[profileA]!;
      failNextFlush = true;
      await expectLater(
        save(draft, media),
        throwsA(mediaError(NoteEditorDraftMediaError.noteNotSaved)),
      );
      final noteId = draft.note!.id;
      expect(noteId, isNot(Int64.ZERO));
      expect(store.publishWrites, 1);
      expect(await save(draft, media), 1);
      expect(draft.note!.id, noteId);
      final persisted = await onDisk();
      expect(persisted.notes, 1);
      expect(persisted.cards, 1);
      expect(persisted.values, [fields.join('\u001f')]);
      expect(store.file(filename).readAsBytesSync(), bytes);
      expect(store.publishWrites, 1);
    },
  );

  test(
    'lost media response does not infer ownership or repeat the publish',
    () async {
      final (draft, media) = await prepared();
      final store = stores[profileA]!..losePublicationResult = true;
      await expectLater(
        save(draft, media),
        throwsA(mediaError(NoteEditorDraftMediaError.publicationUnknown)),
      );
      expect(store.file(filename).readAsBytesSync(), bytes);
      expect(draft.note!.id, Int64.ZERO);
      expect(
        media.images[filename]!.publication,
        NoteEditorDraftImagePublication.unknown,
      );
      await expectLater(
        save(draft, media),
        throwsA(mediaError(NoteEditorDraftMediaError.publicationUnknown)),
      );
      expect(store.publishWrites, 1);
      final persisted = await onDisk();
      expect(persisted.notes, 0);
      expect(persisted.cards, 0);
    },
  );

  test(
    'equal replacement bytes cannot re-adopt a prior publication on retry',
    () async {
      final (draft, media) = await prepared();
      final store = stores[profileA]!;
      failNextFlush = true;
      await expectLater(
        save(draft, media),
        throwsA(mediaError(NoteEditorDraftMediaError.noteNotSaved)),
      );
      expect(draft.note!.id, isNot(Int64.ZERO));
      store.externalWrite(filename, bytes);
      await expectLater(
        save(draft, media),
        throwsA(mediaError(NoteEditorDraftMediaError.mediaGenerationChanged)),
      );
      expect(store.publishWrites, 1);
      expect(store.file(filename).readAsBytesSync(), bytes);
      final persisted = await onDisk();
      expect(persisted.notes, 1);
      expect(persisted.cards, 1);
    },
  );

  test(
    'same-count different field order rejects before publishing or writing',
    () async {
      final (draft, media) = await prepared();
      final store = stores[profileA]!;
      writer.execute('UPDATE fields SET name = ? WHERE ntid = ? AND ord = 0', [
        'Renamed after the draft opened',
        draft.notetypeId.toInt(),
      ]);
      await expectLater(save(draft, media), throwsStateError);
      expect(store.publishWrites, 0);
      expect(await store.list(), isEmpty);
      expect((await onDisk()).notes, 0);
    },
  );

  test(
    'late picked bytes cannot attach through a closed and reopened owner',
    () async {
      final draft = await controller.loadNewNote();
      final media = NoteEditorDraftMedia(draft.owner!);
      await runtime.switchProfile(profileB, () async {});
      await open(profileB);
      expect(runtime.storage, isNot(same(media.owner)));
      await runtime.switchProfile(profileA, () async {});
      await open(profileA);
      expect(runtime.storage, isNot(same(media.owner)));
      final late = PickedNoteImage(name: filename, bytes: bytes);
      await expectLater(
        Future<String>.sync(
          () => controller.suggestNoteEditorDraftImage(media, late),
        ),
        throwsStateError,
      );
      await expectLater(
        Future<int>.sync(() => save(draft, media)),
        throwsStateError,
      );
      expect(await stores[profileA]!.list(), isEmpty);
      expect(await stores[profileB]!.list(), isEmpty);
      expect((await onDisk()).notes, 0);
    },
  );

  test(
    'scoped type defaults reject a route that ends before the write',
    () async {
      final (draft, media) = await prepared();
      final storage = runtime.storage!;
      final target = draft.noteTypes.firstWhere(
        (type) => type.id != draft.notetypeId,
      );
      final before = storage.readCollectionConfigInt64('curModel');
      final deck = storage.decks.getDeck(storage.currentDeckId)!;
      final beforeDeck = deck.common.writeToBuffer();
      var routeChecks = 0;
      await expectLater(
        controller.changeNewNoteTypeWithDraftMedia(
          draft: draft,
          media: media,
          notetypeId: target.id,
          fields: const ['question', 'removed markup'],
          tags: const [],
          isCurrent: () => ++routeChecks == 1,
        ),
        throwsStateError,
      );
      expect(routeChecks, 2);
      expect(storage.readCollectionConfigInt64('curModel'), before);
      expect(
        storage.decks.getDeck(deck.id)!.common.writeToBuffer(),
        beforeDeck,
      );
      expect(stores[profileA]!.publishWrites, 0);
    },
  );

  test(
    'same-name save conflict does not overwrite or publish a partial batch',
    () async {
      final (draft, media) = await prepared();
      final store = stores[profileA]!;
      media.images['another.png'] = NoteEditorDraftImage([8]);
      store.externalWrite(filename, [99]);
      await expectLater(
        controller.saveNewNoteWithDraftMedia(
          draft: draft,
          media: media,
          fieldLabels: draft.content.labels,
          fields: [...fields.take(1), '${fields[1]}<img src="another.png">'],
          tags: const [],
          isCurrent: () => true,
        ),
        throwsA(mediaError(NoteEditorDraftMediaError.nameTaken)),
      );
      expect(store.file(filename).readAsBytesSync(), [99]);
      expect(store.file('another.png').existsSync(), isFalse);
      expect(store.publishWrites, 0);
      expect((await onDisk()).notes, 0);
    },
  );

  Future<T> realStep<T>(
    WidgetTester tester,
    String phase,
    Future<T> Function() action,
  ) async {
    final done = await tester.runAsync(
      () async => (value: await action().timeout(const Duration(seconds: 5))),
    );
    expect(done, isNotNull, reason: '$phase finished outside the fake clock');
    return done!.value;
  }

  Future<void> reach(
    WidgetTester tester,
    String phase,
    bool Function() ready,
  ) async {
    for (var frame = 0; frame < 125; frame++) {
      if (ready()) return;
      await tester.pump(const Duration(milliseconds: 24));
      expect(
        await realStep(tester, phase, () async {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          return true;
        }),
        isTrue,
      );
    }
    final text = tester
        .widgetList<Text>(find.byType(Text))
        .map((item) => item.data)
        .whereType<String>()
        .take(24)
        .join(' | ');
    fail('Editor did not reach $phase. Visible labels: $text');
  }

  Finder field(int index) => find.byKey(Key('note-field-$index'));
  TextField? fieldWidget(WidgetTester tester, int index) =>
      field(index).evaluate().length == 1
      ? tester.widget<TextField>(field(index))
      : null;

  Finder editorForm() => find.descendant(
    of: find.byType(NoteEditorScreen),
    matching: find.byType(ListView),
  );

  Future<void> revealEditorControl(
    WidgetTester tester,
    Finder finder,
    String phase,
  ) async {
    if (finder.evaluate().isNotEmpty) return;
    // The form's ListView lazily builds the bottom Save/Cancel Wrap.
    // Target its own outer Scrollable, not an editable field or dialog.
    final form = editorForm();
    expect(form, findsOneWidget, reason: '$phase editor form');
    final scrollable = find.descendant(
      of: form,
      matching: find.byElementPredicate(
        (element) =>
            element.widget is Scrollable &&
            element.findAncestorWidgetOfExactType<EditableText>() == null,
      ),
    );
    expect(scrollable, findsOneWidget, reason: '$phase outer editor scroll');
    await tester.scrollUntilVisible(
      finder,
      220,
      scrollable: scrollable,
      maxScrolls: 14,
      duration: const Duration(milliseconds: 60),
    );
  }

  Future<void> tapReady(
    WidgetTester tester,
    Finder finder,
    String phase, {
    bool revealInEditorForm = false,
  }) async {
    if (revealInEditorForm) await revealEditorControl(tester, finder, phase);
    await reach(tester, '$phase built', () => finder.evaluate().length == 1);
    await tester.ensureVisible(finder);
    final hit = finder.hitTestable();
    await reach(tester, '$phase is actionable', () {
      if (hit.evaluate().length != 1) return false;
      final widget = tester.widget(hit);
      return switch (widget) {
        final IconButton button => button.onPressed != null,
        final ButtonStyleButton button => button.onPressed != null,
        _ => true,
      };
    });
    await tester.tap(hit);
    await tester.pump();
  }

  Future<void> mountEditor(
    WidgetTester tester,
    NoteEditorImagePicker picker, {
    Int64? noteId,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => noteId == null
                      ? NoteEditorScreen.newNote(
                          newNotePort: controller,
                          imagePicker: picker,
                        )
                      : NoteEditorScreen(
                          noteId: noteId,
                          port: controller,
                          imagePicker: picker,
                        ),
                ),
              ),
              child: const Text('Open editor fixture'),
            ),
          ),
        ),
      ),
    );
    await tapReady(
      tester,
      find.text('Open editor fixture'),
      'open fixture editor',
    );
    await reach(
      tester,
      'loaded Front and Back',
      () =>
          fieldWidget(tester, 0)?.enabled == true &&
          fieldWidget(tester, 1)?.enabled == true,
    );
  }

  Future<void> enterField(WidgetTester tester, int index, String value) async {
    await reach(
      tester,
      'field $index enabled',
      () => fieldWidget(tester, index)?.enabled == true,
    );
    await tester.ensureVisible(field(index));
    await tester.enterText(field(index), value);
    await tester.pump();
    final text = fieldWidget(tester, index)!.controller!;
    expect(text.text, value);
    expect(text.selection, TextSelection.collapsed(offset: value.length));
  }

  Future<void> startPicker(WidgetTester tester, _DelayedPicker picker) async {
    await tapReady(
      tester,
      find.byKey(const Key('note-editor-insert-image-1')),
      'Back image action',
    );
    await reach(
      tester,
      'one pending chooser',
      () => picker.calls == 1 && fieldWidget(tester, 1)?.enabled == false,
    );
    expect(picker.calls, 1);
  }

  Future<void> finishPicker(
    WidgetTester tester,
    _DelayedPicker picker,
    String expectedBack,
  ) async {
    picker.result.complete(PickedNoteImage(name: filename, bytes: bytes));
    await reach(tester, 'chooser completed into Back', () {
      final back = fieldWidget(tester, 1);
      return back?.enabled == true && back?.controller?.text == expectedBack;
    });
    expect(fieldWidget(tester, 1)!.controller!.text, expectedBack);
  }

  Future<void> closeWidgetFixture(
    WidgetTester tester,
    _DelayedPicker picker,
  ) async {
    if (!picker.result.isCompleted) picker.result.complete(null);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(
      await realStep(tester, 'close widget collection', () async {
        await runtime.close();
        return true;
      }),
      isTrue,
    );
    closedAfterWidget = true;
  }

  const saveKey = Key('note-editor-save');

  testWidgets(
    'real Cloze editor makes same and different card ordinals across reopen',
    (tester) async {
      final picker = _DelayedPicker();
      Map<String, List<List<Object?>>> snapshot(Database connection) => {
        for (final table in ['notes', 'cards', 'revlog'])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY id',
            ))
              row.values.toList(),
          ],
      };
      try {
        final type = await realStep(tester, 'load actual Cloze type', () async {
          final storage = runtime.storage!;
          final types = await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          );
          return types.singleWhere(
            (type) => type.isCloze && !type.isImageOcclusion,
          );
        });
        await mountEditor(tester, picker);
        await tapReady(
          tester,
          find.byKey(const Key('note-editor-select-note-type')),
          'choose note type',
        );
        await tapReady(tester, find.text(type.name).last, 'actual Cloze type');
        await reach(
          tester,
          'Cloze fields loaded',
          () =>
              fieldWidget(tester, 0)?.enabled == true &&
              fieldWidget(tester, 0)?.decoration?.labelText ==
                  type.fields.first.name,
        );
        final before = snapshot(writer);
        await enterField(tester, 0, 'one two three');

        Future<void> cloze(String selected, {required bool same}) async {
          final input = fieldWidget(tester, 0)!.controller!;
          final start = input.text.indexOf(selected);
          expect(start, greaterThanOrEqualTo(0));
          input.selection = TextSelection(
            baseOffset: start,
            extentOffset: start + selected.length,
          );
          await tester.pump();
          await tapReady(
            tester,
            find.byTooltip('Change selected text'),
            'format menu',
          );
          await tapReady(
            tester,
            find.text(
              same ? 'Cloze deletion (same card)' : 'Cloze deletion (new card)',
            ),
            'actual Cloze action',
          );
        }

        await cloze('one', same: true);
        await cloze('two', same: true);
        await cloze('three', same: false);
        const expected = '{{c1::one}} {{c1::two}} {{c2::three}}';
        expect(fieldWidget(tester, 0)!.controller!.text, expected);
        expect(
          snapshot(writer),
          before,
          reason: 'editing clozes never writes before Save',
        );

        await tapReady(
          tester,
          find.byKey(saveKey),
          'save actual Cloze',
          revealInEditorForm: true,
        );
        await reach(
          tester,
          'saved and cleared editor',
          () =>
              writer.select('SELECT count(*) FROM notes').single.columnAt(0) ==
                  1 &&
              fieldWidget(tester, 0)?.enabled == true &&
              fieldWidget(tester, 0)?.controller?.text == '',
        );
        final note = writer.select('SELECT id,mid,flds FROM notes').single;
        expect(note['mid'], type.id.value.toInt());
        expect(note['flds'], [expected, ''].join('\u001f'));
        final cards = writer.select(
          'SELECT id,nid,ord FROM cards ORDER BY ord',
        );
        expect(cards.map((row) => row['ord']), [0, 1]);
        expect(cards.map((row) => row['nid']), everyElement(note['id']));
        expect(writer.select('SELECT * FROM revlog'), isEmpty);
        final noteId = Int64(note['id'] as int);
        final loaded = await realStep(
          tester,
          'real existing Cloze flag',
          () => controller.loadNote(noteId),
        );
        expect(loaded.isCloze, isTrue);
        expect(loaded.isImageOcclusion, isFalse);
        final saved = snapshot(writer);

        await enterField(tester, 0, 'cancel me');
        await cloze('cancel', same: false);
        expect(fieldWidget(tester, 0)!.controller!.text, '{{c1::cancel}} me');
        expect(snapshot(writer), saved);
        await tapReady(
          tester,
          find.byTooltip('Cancel'),
          'cancel unsaved Cloze',
        );
        await tapReady(
          tester,
          find.widgetWithText(
            FilledButton,
            AppLocalizationsEn().discardChanges,
          ),
          'confirm discard of unsaved Cloze',
        );
        await reach(
          tester,
          'returned after cancel',
          () =>
              find
                      .text('Open editor fixture')
                      .hitTestable()
                      .evaluate()
                      .length ==
                  1 &&
              field(0).evaluate().isEmpty,
        );
        expect(snapshot(writer), saved);

        await closeWidgetFixture(tester, picker);
        final cold = await realStep(
          tester,
          'cold physical Cloze rows',
          () async {
            final readOnly = sqlite3.open(aFile(), mode: OpenMode.readOnly);
            try {
              return snapshot(readOnly);
            } finally {
              readOnly.close();
            }
          },
        );
        expect(cold, saved);
        await realStep(tester, 'reopen Cloze collection', () => open(profileA));
        closedAfterWidget = false;
        expect(snapshot(writer), saved);
      } finally {
        await closeWidgetFixture(tester, picker);
      }
    },
  );

  const markup = '<img src="draft &amp; proof.png">';

  testWidgets(
    'committed media generation changed offers inspection and cannot resave',
    (tester) async {
      final store = stores[profileA]!;
      final picker = _DelayedPicker();
      final strings = AppLocalizationsEn();
      const back = 'pending save back ';
      try {
        await mountEditor(tester, picker);
        await enterField(tester, 0, fields[0]);
        await enterField(tester, 1, back);
        await startPicker(tester, picker);
        await finishPicker(tester, picker, back + markup);
        expect(store.file(filename).existsSync(), isFalse);
        expect(store.publishWrites, 0);

        failNextFlush = true;
        await tapReady(
          tester,
          find.byKey(saveKey),
          'first Save',
          revealInEditorForm: true,
        );
        final pending = find.text(strings.noteEditorPendingRecoveryMessage);
        await reach(
          tester,
          'post-commit failure and pending notice',
          () =>
              pending.evaluate().length == 1 &&
              !failNextFlush &&
              store.publishWrites == 1,
        );
        expect(pending, findsOneWidget);
        expect(failNextFlush, isFalse);
        expect(store.file(filename).readAsBytesSync(), bytes);
        store.externalWrite(filename, bytes);

        await tapReady(
          tester,
          find.byKey(saveKey),
          'recovery Save',
          revealInEditorForm: true,
        );
        final changed = find.text(strings.noteEditorDraftImageCommittedChanged);
        await reach(
          tester,
          'changed generation notice',
          () => changed.evaluate().length == 1,
        );
        expect(changed, findsOneWidget);

        // The longer notice can move Save out of the lazily built footer.
        // Reveal it without tapping or waiting for it to become actionable.
        final disabledSave = find.byKey(saveKey);
        await revealEditorControl(
          tester,
          disabledSave,
          'disabled recovery Save',
        );
        await reach(
          tester,
          'disabled recovery Save built',
          () => disabledSave.evaluate().length == 1,
        );
        await tester.ensureVisible(disabledSave);
        await tester.pump();
        expect(disabledSave, findsOneWidget);
        expect(
          tester.getRect(editorForm()).contains(tester.getCenter(disabledSave)),
          isTrue,
          reason: 'the disabled Save is visible inside the editor viewport',
        );
        expect(tester.widget<FilledButton>(disabledSave).onPressed, isNull);
        expect(store.publishWrites, 1);
        await tapReady(
          tester,
          find.widgetWithText(TextButton, strings.noteEditorCancel),
          'cancel committed draft',
          revealInEditorForm: true,
        );
        await reach(
          tester,
          'honest leave warning',
          () =>
              find
                  .descendant(of: find.byType(AlertDialog), matching: changed)
                  .evaluate()
                  .length ==
              1,
        );
        await tapReady(
          tester,
          find.text(strings.noteEditorLeaveAnyway),
          'Leave anyway',
        );
        await reach(
          tester,
          'returned to fixture after leave',
          () =>
              find
                      .text('Open editor fixture')
                      .hitTestable()
                      .evaluate()
                      .length ==
                  1 &&
              field(0).evaluate().isEmpty,
        );

        final persisted = await realStep(
          tester,
          'closed SQLite persistence',
          onDisk,
        );
        expect(persisted.notes, 1);
        expect(persisted.cards, 1);
        expect(persisted.values, [
          [fields[0], back + markup].join('\u001f'),
        ]);
        expect(store.file(filename).readAsBytesSync(), bytes);
      } finally {
        await closeWidgetFixture(tester, picker);
      }
    },
  );

  testWidgets(
    'existing note can convert to Image Occlusion after removing draft markup',
    (tester) async {
      final picker = _DelayedPicker();
      try {
        final storage = runtime.storage!;
        final imageOcclusion = await realStep(
          tester,
          'load target IO type',
          () async {
            final types = await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            );
            return types.singleWhere((type) => type.isImageOcclusion);
          },
        );
        final draft = await realStep(
          tester,
          'original draft',
          controller.loadNewNote,
        );
        expect(
          await realStep(
            tester,
            'seed one existing note',
            () => controller.saveNewNote(
              draft: draft,
              fields: const ['original front', 'original back'],
              tags: const [],
            ),
          ),
          1,
        );
        final noteId = draft.note!.id;
        expect(noteId, isNot(Int64.ZERO));
        await mountEditor(tester, picker, noteId: noteId);
        expect(fieldWidget(tester, 1)!.controller!.text, 'original back');
        await enterField(tester, 1, 'original back');
        await startPicker(tester, picker);
        await finishPicker(tester, picker, 'original back$markup');
        expect(stores[profileA]!.file(filename).existsSync(), isFalse);
        await enterField(tester, 1, 'original back without draft markup');

        await tapReady(
          tester,
          find.byType(DropdownButtonFormField<Int64>),
          'notetype dropdown',
        );
        final choice = find.text(imageOcclusion.name).last;
        await tapReady(tester, choice, 'Image Occlusion notetype');
        await reach(
          tester,
          'conversion dialog',
          () => find.byType(AlertDialog).evaluate().length == 1,
        );
        final checkbox = find.byType(Checkbox);
        if (checkbox.evaluate().isNotEmpty) {
          await tapReady(tester, checkbox, 'acknowledge conversion changes');
        }
        await tapReady(tester, find.text('Confirm'), 'convert existing note');
        await reach(tester, 'converted editor fields', () {
          final first = fieldWidget(tester, 0);
          return find.byType(AlertDialog).evaluate().isEmpty &&
              first?.enabled == true &&
              first?.decoration?.labelText == imageOcclusion.fields.first.name;
        });
        final converted = await realStep(
          tester,
          'read converted live note',
          () => controller.loadNote(noteId),
        );
        expect(converted.isImageOcclusion, isTrue);

        await enterField(tester, 0, 'edited after conversion');
        await tapReady(
          tester,
          find.byKey(saveKey),
          'Save after IO conversion',
          revealInEditorForm: true,
        );
        await reach(
          tester,
          'return after real existing note save',
          () =>
              find
                      .text('Open editor fixture')
                      .hitTestable()
                      .evaluate()
                      .length ==
                  1 &&
              field(0).evaluate().isEmpty,
        );
        expect(stores[profileA]!.file(filename).existsSync(), isFalse);
        final persisted = await realStep(
          tester,
          'read physical converted note',
          onDisk,
        );
        expect(persisted.notes, 1);
        expect(persisted.values.single, contains('edited after conversion'));
      } finally {
        await closeWidgetFixture(tester, picker);
      }
    },
  );

  testWidgets(
    'ordinary discard keeps private image bytes until confirmation and preserves physical collection',
    (tester) async {
      final picker = _DelayedPicker();
      final store = stores[profileA]!;
      final strings = AppLocalizationsEn();
      Map<String, List<List<Object?>>> raw(Database db) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type,usn'),
          ('notetypes', 'id'),
          ('fields', 'ntid,ord'),
          ('templates', 'ntid,ord'),
          ('decks', 'id'),
          ('deck_config', 'id'),
          ('config', 'key'),
          ('tags', 'tag COLLATE BINARY'),
          ('col', 'id'),
        ])
          table: [
            for (final row in db.select('SELECT * FROM $table ORDER BY $order'))
              row.values.toList(),
          ],
      };
      final discard = find.widgetWithText(FilledButton, strings.discardChanges);
      final dialog = find.byType(AlertDialog);
      try {
        final draft = await realStep(
          tester,
          'seed original draft',
          controller.loadNewNote,
        );
        expect(
          await realStep(
            tester,
            'seed existing note',
            () => controller.saveNewNote(
              draft: draft,
              fields: const ['original front', 'original back'],
              tags: const ['Original'],
            ),
          ),
          1,
        );
        final noteId = draft.note!.id;
        final unrelated = store.file('unrelated.bin');
        await realStep(tester, 'seed unrelated media', () async {
          await unrelated.writeAsBytes([9, 8, 7], flush: true);
          return true;
        });
        final unrelatedMtime = unrelated.lastModifiedSync();
        await mountEditor(tester, picker, noteId: noteId);
        final baseline = raw(writer);
        Future<void> toggleOriginalTag() async {
          await tapReady(
            tester,
            find.byKey(const Key('note-editor-tags')),
            'open ordinary tags',
            revealInEditorForm: true,
          );
          await tapReady(
            tester,
            find.byKey(const Key('tag-select-Original')),
            'toggle persisted original tag in draft',
          );
          await tapReady(tester, find.text('Confirm'), 'confirm draft tags');
          await reach(
            tester,
            'tag dialog closed',
            () => dialog.evaluate().isEmpty,
          );
        }

        await toggleOriginalTag();
        await enterField(tester, 0, 'unsaved front');
        await enterField(tester, 1, 'original back');
        await startPicker(tester, picker);
        await finishPicker(tester, picker, 'original back$markup');
        final back = fieldWidget(tester, 1)!.controller!;
        back.selection = const TextSelection(baseOffset: 2, extentOffset: 5);
        final selection = back.selection;
        expect(store.file(filename).existsSync(), false);
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tapReady(
          tester,
          find.descendant(
            of: dialog,
            matching: find.widgetWithText(TextButton, strings.cancel),
          ),
          'keep staged draft',
        );
        await reach(
          tester,
          'ordinary draft retained',
          () =>
              dialog.evaluate().isEmpty &&
              fieldWidget(tester, 1)?.controller?.text ==
                  'original back$markup',
        );
        expect(back.selection, selection);
        expect(fieldWidget(tester, 0)!.controller!.text, 'unsaved front');
        expect(raw(writer), baseline);
        expect(store.publishWrites, 0);
        expect(store.trashMoves, 0);
        // Real duplicate route reveals the copied private bytes, which must
        // still be present after declining the first discard. It is a new
        // unsaved draft and must itself ask before leaving.
        await tapReady(
          tester,
          find.byTooltip('Change selected text'),
          'open editor actions',
        );
        await tapReady(
          tester,
          find.text(strings.editCopy),
          'duplicate retained private image',
        );
        await reach(
          tester,
          'seeded duplicate visible',
          () =>
              find.byType(NoteEditorScreen).evaluate().length == 1 &&
              tester
                      .widget<NoteEditorScreen>(find.byType(NoteEditorScreen))
                      .seedDraftMedia !=
                  null &&
              fieldWidget(tester, 1)?.controller?.text ==
                  'original back$markup',
        );
        final copiedEditor = tester.widget<NoteEditorScreen>(
          find.byType(NoteEditorScreen),
        );
        final copied = copiedEditor.seedDraftMedia!;
        expect(copiedEditor.seed!.tags, isEmpty);
        expect(copied.images[filename]!.bytes, bytes);
        final beforeExit = raw(writer);
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tapReady(tester, discard, 'discard unsaved duplicate');
        await reach(
          tester,
          'return existing editor',
          () =>
              find.byType(NoteEditorScreen).evaluate().length == 1 &&
              tester
                      .widget<NoteEditorScreen>(find.byType(NoteEditorScreen))
                      .noteId ==
                  noteId &&
              fieldWidget(tester, 1)?.controller?.text ==
                  'original back$markup',
        );
        expect(raw(writer), beforeExit);
        // Even restoring tags and fields exactly must not silently release held bytes.
        await toggleOriginalTag();
        await enterField(tester, 0, 'original front');
        await enterField(tester, 1, 'original back');
        await tapReady(
          tester,
          find.byTooltip(strings.noteEditorCancel),
          'open discard of held image',
        );
        await tapReady(
          tester,
          discard,
          'confirm discard of held private image',
        );
        await reach(
          tester,
          'returned from original editor',
          () =>
              find
                      .text('Open editor fixture')
                      .hitTestable()
                      .evaluate()
                      .length ==
                  1 &&
              field(0).evaluate().isEmpty,
        );
        expect(raw(writer), beforeExit);
        expect(store.publishWrites, 0);
        expect(store.trashMoves, 0);
        expect(store.file(filename).existsSync(), false);
        expect(unrelated.readAsBytesSync(), [9, 8, 7]);
        expect(unrelated.lastModifiedSync(), unrelatedMtime);
        final cold = await realStep(tester, 'cold physical original', () async {
          await runtime.close();
          final db = sqlite3.open(aFile(), mode: OpenMode.readOnly);
          try {
            registerUnicaseCollation(db);
            return raw(db);
          } finally {
            db.close();
          }
        });
        expect(cold, beforeExit);
        expect(cold['notes'], baseline['notes']);
        expect(cold['cards'], baseline['cards']);
        expect(cold['revlog'], baseline['revlog']);
      } finally {
        await closeWidgetFixture(tester, picker);
      }
    },
  );

  for (final hasMedia in [true, false]) {
    testWidgets(
      hasMedia
          ? 'actual same-port owner switch invalidates old discard and permits fresh local-only exit'
          : 'actual same-port stale ordinary Save cannot write a matching B note ID',
      (tester) async {
        final picker = _DelayedPicker();
        final strings = AppLocalizationsEn();
        final discard = find.widgetWithText(
          FilledButton,
          strings.discardChanges,
        );
        final dialog = find.byType(AlertDialog);
        Map<String, List<List<Object?>>> raw(Database db) => {
          for (final (table, order) in [
            ('notes', 'id'),
            ('cards', 'id'),
            ('revlog', 'id'),
            ('graves', 'oid,type,usn'),
            ('notetypes', 'id'),
            ('fields', 'ntid,ord'),
            ('templates', 'ntid,ord'),
            ('decks', 'id'),
            ('deck_config', 'id'),
            ('config', 'key'),
            ('tags', 'tag COLLATE BINARY'),
            ('col', 'id'),
          ])
            table: [
              for (final row in db.select(
                'SELECT * FROM $table ORDER BY $order',
              ))
                row.values.toList(),
            ],
        };
        try {
          final aDraft = await realStep(
            tester,
            'seed A draft',
            controller.loadNewNote,
          );
          expect(
            await realStep(
              tester,
              'seed existing A note',
              () => controller.saveNewNote(
                draft: aDraft,
                fields: const ['A original', 'A back'],
                tags: const ['A-tag'],
              ),
            ),
            1,
          );
          final id = aDraft.note!.id;
          await mountEditor(tester, picker, noteId: id);
          final beforeA = raw(writer);
          await enterField(tester, 0, 'unsaved A');
          await enterField(tester, 1, 'A back');
          if (hasMedia) {
            await startPicker(tester, picker);
            await finishPicker(tester, picker, 'A back$markup');
          }
          await tapReady(
            tester,
            find.byTooltip(strings.noteEditorCancel),
            'old A discard',
          );
          await reach(
            tester,
            'old valid-owner discard dialog',
            () => discard.evaluate().length == 1,
          );
          final oldConfirm = tester.widget<FilledButton>(discard).onPressed!;
          // Keep the same actual controller and mounted route, change only the
          // selected physical owner. The old pending confirmation is stale.
          expect(
            await realStep(
              tester,
              'switch actual owner to B while dialog pending',
              () async {
                await runtime.switchProfile(profileB, () async {});
                await open(profileB);
                final draft = await controller.loadNewNote();
                await controller.saveNewNote(
                  draft: draft,
                  fields: const ['B control', 'B back'],
                  tags: const ['B-tag'],
                );
                // Deliberately give the independent B note the same ID as
                // the stale A editor. Without owner admission, ID-based Save
                // would resolve to this real, writable B record.
                if (draft.note!.id != id) {
                  writer.execute('UPDATE notes SET id = ? WHERE id = ?', [
                    id.toInt(),
                    draft.note!.id.toInt(),
                  ]);
                  writer.execute('UPDATE cards SET nid = ? WHERE nid = ?', [
                    id.toInt(),
                    draft.note!.id.toInt(),
                  ]);
                }
                expect(
                  writer
                      .select('SELECT flds FROM notes WHERE id = ?', [
                        id.toInt(),
                      ])
                      .single
                      .columnAt(0),
                  contains('B control'),
                );
                await stores[profileB]!.file(filename).writeAsBytes([
                  9,
                  5,
                  1,
                ], flush: true);
                return true;
              },
            ),
            true,
          );
          final beforeB = raw(writer);
          final bMedia = stores[profileB]!.file(filename);
          final bMtime = bMedia.lastModifiedSync();
          oldConfirm();
          await tester.pump();
          await reach(
            tester,
            'old prompt closes without dismissing editor',
            () =>
                dialog.evaluate().isEmpty &&
                fieldWidget(tester, 0)?.controller?.text == 'unsaved A',
          );
          expect(
            fieldWidget(tester, 1)!.controller!.text,
            hasMedia ? 'A back$markup' : 'A back',
          );
          // Both the un-staged direct saveNote path and the staged-media
          // save path must reject before entering B's mutation path.
          await tapReady(
            tester,
            find.byKey(const Key('note-editor-save')),
            'try stale A Save against matching B ID',
            revealInEditorForm: true,
          );
          await reach(
            tester,
            'stale Save refused with visible error',
            () => find.text(strings.noteEditorSaveError).evaluate().length == 1,
          );
          expect(raw(writer), beforeB);
          expect(bMedia.readAsBytesSync(), [9, 5, 1]);
          expect(bMedia.lastModifiedSync(), bMtime);
          // A newly requested, explicitly confirmed local exit may release
          // that stale editor, without calling cleanup on B.
          await tapReady(
            tester,
            find.byTooltip(strings.noteEditorCancel),
            'fresh stale A discard',
          );
          await tapReady(tester, discard, 'confirm stale local-only discard');
          await reach(
            tester,
            'stale editor exited',
            () =>
                find
                        .text('Open editor fixture')
                        .hitTestable()
                        .evaluate()
                        .length ==
                    1 &&
                field(0).evaluate().isEmpty,
          );
          expect(raw(writer), beforeB);
          expect(stores[profileB]!.publishWrites, 0);
          expect(stores[profileB]!.trashMoves, 0);
          expect(stores[profileA]!.publishWrites, 0);
          expect(stores[profileA]!.trashMoves, 0);
          expect(stores[profileA]!.file(filename).existsSync(), false);
          expect(bMedia.readAsBytesSync(), [9, 5, 1]);
          expect(bMedia.lastModifiedSync(), bMtime);
          final cold = await realStep(tester, 'read cold A and B', () async {
            await runtime.close();
            Map<String, List<List<Object?>>> read(String location) {
              final db = sqlite3.open(location, mode: OpenMode.readOnly);
              try {
                registerUnicaseCollation(db);
                return raw(db);
              } finally {
                db.close();
              }
            }

            return (read(aFile()), read(bFile()));
          });
          expect(cold.$1, beforeA);
          expect(cold.$2, beforeB);
        } finally {
          await closeWidgetFixture(tester, picker);
        }
      },
    );
  }
  testWidgets('mounted editor ignores a delayed chooser after A to B to A', (
    tester,
  ) async {
    final picker = _DelayedPicker();
    try {
      await mountEditor(tester, picker);
      await enterField(tester, 1, 'original editor text');
      await startPicker(tester, picker);
      expect(
        await realStep(
          tester,
          'switch A to B to A with chooser pending',
          () async {
            await runtime.switchProfile(profileB, () async {});
            await open(profileB);
            await runtime.switchProfile(profileA, () async {});
            await open(profileA);
            return true;
          },
        ),
        isTrue,
      );
      await finishPicker(tester, picker, 'original editor text');
      for (final profile in [profileA, profileB]) {
        final store = stores[profile]!;
        expect(
          await realStep(tester, 'scoped media untouched', store.list),
          isEmpty,
        );
        expect(store.publishWrites, 0);
      }
      final a = await realStep(
        tester,
        'read closed profile A',
        () => onDisk(profileA),
      );
      final b = await realStep(
        tester,
        'read closed profile B',
        () => onDisk(profileB),
      );
      expect([a.notes, a.cards, a.values], [0, 0, <String>[]]);
      expect([b.notes, b.cards, b.values], [0, 0, <String>[]]);
    } finally {
      await closeWidgetFixture(tester, picker);
    }
  });

  test('real media check cannot move a published image before the note references it', () async {
    // Simplify templates only in this disposable fixture so Check Media
    // has a bounded, exact reference scan.
    writer.execute('UPDATE templates SET config = ?', [
      Notetype_Template_Config(
        qFormat: '{{Front}}',
        aFormat: '{{Back}}',
      ).writeToBuffer(),
    ]);
    final (draft, media) = await prepared();
    final store = stores[profileA]!
      ..publicationVisible = Completer<void>()
      ..continuePublication = Completer<void>();
    final saving = save(draft, media);
    late Future<void> moving;
    try {
      await Future.any<void>([
        store.publicationVisible!.future,
        saving.then<void>(
          (_) => throw StateError('Save returned before publication barrier'),
        ),
      ]);
      final provider = CollectionStatisticsMediaProvider(runtime);
      final report = await provider.checkMedia();
      expect(report.uncertain, isEmpty);
      expect(report.unused, contains(filename));
      moving = expectLater(
        report.moveSelected!([filename]),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Media references changed. Check media again.',
          ),
        ),
      );
      expect(store.trashMoves, 0);
    } finally {
      store.continuePublication!.complete();
    }
    expect(await saving, 1);
    await moving;
    expect(store.trashMoves, 0);
    expect(store.file(filename).readAsBytesSync(), bytes);
    expect((await onDisk()).values, [fields.join('\u001f')]);
  });
}

final class _DelayedPicker implements NoteEditorImagePicker {
  final result = Completer<PickedNoteImage?>();
  int calls = 0;

  @override
  Future<PickedNoteImage?> pickImage() {
    calls++;
    return result.future;
  }
}

/// A disposable, injectable on-disk adapter, not a production native writer.
/// Web IndexedDB itself is tested separately in the real browser journey.
final class _FaultMedia
    implements
        CollectionMediaStorage,
        CollectionMediaImportStorage,
        CollectionEditorMediaPublishStorage,
        CollectionMediaTrash {
  _FaultMedia(this.directory);

  final Directory directory;
  int generation = 0;
  int publishWrites = 0;
  int trashMoves = 0;
  bool losePublicationResult = false;
  Completer<void>? publicationVisible;
  Completer<void>? continuePublication;

  File file(String name) =>
      File(path.join(directory.path, validateAnkiMediaFilename(name)));
  void externalWrite(String name, List<int> bytes) {
    file(name).writeAsBytesSync(bytes);
    generation++;
  }

  @override
  Future<void> close() async {}

  @override
  Future<Stream<List<int>>?> read(String filename) async =>
      file(filename).existsSync() ? file(filename).openRead() : null;

  @override
  Future<Iterable<String>> list() async => directory
      .listSync()
      .whereType<File>()
      .map((entry) => entry.uri.pathSegments.last)
      .toList();

  @override
  Future<CollectionEditorMediaPublicationResult> publishEditorMediaIfAbsent(
    Map<String, List<int>> files, {
    String? expectedVersion,
  }) async {
    if (expectedVersion != null && expectedVersion != '$generation') {
      return (outcome: CollectionEditorMediaPublication.changed, version: null);
    }
    if (files.keys.any((key) => file(key).existsSync())) {
      return (
        outcome: CollectionEditorMediaPublication.nameTaken,
        version: null,
      );
    }
    if (files.isNotEmpty) {
      for (final entry in files.entries) {
        file(entry.key).writeAsBytesSync(entry.value);
      }
      generation++;
      publishWrites++;
      publicationVisible?.complete();
      final hold = continuePublication;
      if (hold != null) await hold.future;
      if (losePublicationResult) {
        throw StateError('injected publication response loss');
      }
    }
    return (
      outcome: CollectionEditorMediaPublication.published,
      version: '$generation',
    );
  }

  // The production editor must not call the importer for ordinary images.
  @override
  Future<String?> addFilesIfAbsent(Map<String, List<int>> files) =>
      throw StateError('Unexpected import publication');
  @override
  Future<void> commitFilesIfOwned(Iterable<String> names, String token) =>
      throw StateError('Unexpected import commit');
  @override
  Future<void> removeFilesIfOwned(Iterable<String> names, String token) =>
      throw StateError('Unexpected import rollback');

  @override
  Future<bool> hasTrash() async => false;

  @override
  Future<String> mediaVersion() async => '$generation';

  @override
  Future<void> moveToTrash(
    List<String> names, {
    required String version,
  }) async {
    if (version != '$generation') throw StateError('stale media version');
    trashMoves++;
    for (final name in names) {
      file(name).renameSync(path.join(directory.parent.path, 'trashed-$name'));
    }
    generation++;
  }

  @override
  Future<void> restoreTrash() async {}
}
