/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';

import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as nt;

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_app/note_editor_media.dart';
import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, LogicalKeyboardKey, SystemChannels;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('field locale metadata accepts only representable BCP47 hints', () {
    Locale? hint(Object? value) => noteFieldInputLocale(
      utf8.encode(jsonEncode({'ad-hint-locale': value})),
    );
    expect(hint('en-US'), const Locale('en', 'US'));
    expect(
      hint('zh-hant-tw'),
      const Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'TW',
      ),
    );
    expect(hint('es-419'), const Locale('es', '419'));
    expect(hint('ja'), const Locale('ja'));
    for (final value in [
      null,
      1,
      [],
      {},
      '',
      ' en-US',
      'en-US\n',
      'en_US',
      'en-US-u-ca-gregory',
      'sl-rozaj',
      'x-private',
      'en--US',
      'und',
      'UND-US',
      'und-Latn',
    ]) {
      expect(hint(value), isNull, reason: '$value');
    }
    expect(noteFieldInputLocale([255]), isNull);
    expect(noteFieldInputLocale(utf8.encode('{bad')), isNull);
    expect(noteFieldInputLocale(utf8.encode('[]')), isNull);
    expect(noteFieldInputLocale(utf8.encode('{"unknown":"en-US"}')), isNull);
    expect(noteFieldInputLocale([]), isNull);
    final hints = <Locale?>[const Locale('en')];
    final content = NoteEditorContent(
      labels: ['Front'],
      values: [''],
      fieldInputLocales: hints,
    );
    hints[0] = null;
    expect(content.fieldInputLocales, [const Locale('en')]);
    expect(() => content.fieldInputLocales!.clear(), throwsUnsupportedError);
    expect(
      () => NoteEditorContent(
        labels: ['Front'],
        values: [''],
        fieldInputLocales: [],
      ),
      throwsArgumentError,
    );
  });

  testWidgets(
    'ordinary field hints follow focus, duplicate and type switching',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const front = Locale('en', 'US');
      const back = Locale.fromSubtags(
        languageCode: 'zh',
        scriptCode: 'Hant',
        countryCode: 'TW',
      );
      final port = _LocaleManagementNoteEditorPort()
        .._existing.fieldInputLocales = const [front, back]
        ..basicInputLocales = const [front, back];
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        NoteEditorScreen(noteId: Int64(7), port: port),
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open editor'));
      await tester.pumpAndSettle();
      Finder field(int index) => find.byKey(Key('note-field-$index'));
      TextField input(int index) => tester.widget<TextField>(field(index));
      expect(input(0).hintLocales, [front]);
      expect(input(1).hintLocales, [back]);
      await tester.tap(field(0));
      await tester.enterText(field(0), 'English');
      expect(input(0).focusNode!.hasFocus, isTrue);
      await tester.ensureVisible(field(1));
      await tester.tap(field(1));
      await tester.enterText(field(1), '漢字');
      expect(input(1).focusNode!.hasFocus, isTrue);
      expect(input(1).hintLocales, [back]);
      await tester.tap(find.byTooltip('Change selected text'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duplicate as new note'));
      await tester.pumpAndSettle();
      expect(input(0).hintLocales, [front]);
      expect(input(1).hintLocales, [back]);
      expect(input(1).controller!.text, '漢字');
      await tester.tap(find.byKey(const Key('note-editor-select-note-type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cloze').last);
      await tester.pumpAndSettle();
      expect(input(0).hintLocales, isNull);
      expect(field(1), findsNothing);
      await tester.tap(find.byKey(const Key('note-editor-select-note-type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Basic').last);
      await tester.pumpAndSettle();
      expect(input(0).hintLocales, [front]);
      expect(input(1).hintLocales, [back]);
      expect(port.addCalls, 0);
      expect(port.saveCalls, 0);
      expect(port._existing.savedFields, isNull);

      // Cancel the duplicate by its real visible Back/Cancel control. No save
      // and no change to the existing note draft may result.
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(FilledButton, 'Discard changes'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Discard changes'));
      await tester.pumpAndSettle();
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      expect(
        find.byKey(const Key('note-editor-select-note-type')),
        findsNothing,
      );
      expect(input(0).controller!.text, 'English');
      expect(input(1).controller!.text, '漢字');
      expect(input(0).hintLocales, [front]);
      expect(input(1).hintLocales, [back]);
      expect(port.addCalls, 0);
      expect(port.saveCalls, 0);
      expect(port._existing.savedFields, isNull);

      Future<void> restore() async {
        final manage = find.byKey(const Key('note-editor-manage-types'));
        final label = AppLocalizations.of(tester.element(manage))!
            .noteEditorRestoreCurrentType;
        await tester.tap(manage);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      // Revert the two unsaved fields explicitly before requesting a
      // schema restore; dirty ordinary editors must not lose live input
      // through a metadata reload. The original duplicate no-write
      // assertions above still cover both edited values.
      await tester.enterText(field(0), 'front value');
      await tester.enterText(field(1), 'back value');
      await tester.pumpAndSettle();
      expect(input(0).controller!.text, 'front value');
      expect(input(1).controller!.text, 'back value');
      expect(port.addCalls, 0);
      expect(port.saveCalls, 0);
      expect(port._existing.savedFields, isNull);
      // A real management-menu action and subsequent reload deliberately
      // remove the two previous hints; the second response changes one.
      await restore();
      expect(port.restoreCalls, 1);
      expect(input(0).hintLocales, isNull);
      expect(input(1).hintLocales, isNull);
      await tester.tap(field(0));
      await tester.pump();
      expect(input(0).focusNode!.hasFocus, isTrue);
      await restore();
      expect(port.restoreCalls, 2);
      expect(input(0).hintLocales, [const Locale('fr', 'FR')]);
      expect(input(1).hintLocales, isNull);
      await tester.ensureVisible(field(1));
      await tester.tap(field(1));
      await tester.enterText(field(1), '漢字');
      expect(input(1).focusNode!.hasFocus, isTrue);
      await tester.ensureVisible(field(0));
      await tester.tap(field(0));
      await tester.enterText(field(0), 'Français');
      expect(input(0).focusNode!.hasFocus, isTrue);
      expect(input(0).hintLocales, [const Locale('fr', 'FR')]);
      expect(port.addCalls, 0);
      expect(port.saveCalls, 0);
      await _scrollToEditorSave(tester);
      await tester.pumpAndSettle();
      final save = find.byKey(const Key('note-editor-save'));
      expect(save.hitTestable(), findsOneWidget);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Open editor'), findsOneWidget);
      expect(port.addCalls, 0);
      expect(port.saveCalls, 1);
      expect(port._existing.savedNoteId, Int64(7));
      expect(port._existing.savedFields, ['Français', '漢字']);
      expect(port._existing.savedTags, ['selected']);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NoteEditorScreen(
            noteId: Int64(8),
            port: _FakeNoteEditorPort(imageOcclusion: true)
              ..fieldInputLocales = const [front, back],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(input(0).hintLocales, isNull);
      expect(input(1).hintLocales, isNull);
    },
  );

  testWidgets(
    'new-note template restore refreshes only locale hints and never saves the draft',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      const original = [Locale('en', 'US'), Locale('zh', 'TW')];
      const changed = [Locale('fr', 'FR'), null];
      final port = _LocaleTemplateRestorePort()..basicInputLocales = original;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => NoteEditorScreen.newNote(newNotePort: port),
                  ),
                ),
                child: const Text('Open Add Note'),
              ),
            ),
          ),
        ),
      );
      final entry = find.text('Open Add Note');
      final templateEntry = find.byKey(
        const Key('note-editor-edit-card-templates'),
      );
      final restore = find.byKey(const Key('card-template-restore-stock'));
      final back = find.byKey(const Key('card-template-editor-back'));
      Finder field(int index) => find.byKey(Key('note-field-$index'));
      TextField input(int index) => tester.widget<TextField>(field(index));
      Future<void> openTemplates() async {
        await tester.ensureVisible(templateEntry);
        await tester.pumpAndSettle();
        expect(templateEntry.hitTestable(), findsOneWidget);
        await tester.tap(templateEntry);
        await tester.pumpAndSettle();
        expect(restore, findsOneWidget);
      }

      Future<void> closeTemplates() async {
        await tester.tap(back);
        await tester.pumpAndSettle();
      }

      Future<void> restoreTemplates() async {
        await tester.ensureVisible(restore);
        await tester.pumpAndSettle();
        expect(restore.hitTestable(), findsOneWidget);
        await tester.tap(restore);
        await tester.pumpAndSettle();
      }

      void expectDraft(List<Locale?> hints) {
        for (var i = 0; i < hints.length; i++) {
          expect(input(i).hintLocales, hints[i] == null ? null : [hints[i]]);
        }
        expect(input(0).controller!.text, 'Unsaved front');
        expect(input(1).controller!.text, '漢字');
        expect(
          find.byKey(const Key('note-editor-tag-Science::Chemistry')),
          findsOneWidget,
        );
        expect(port.addCalls, 0);
        expect(port.loadedDrafts, 1);
      }

      await tester.tap(entry);
      await tester.pumpAndSettle();
      await tester.ensureVisible(field(0));
      await tester.enterText(field(0), 'Unsaved front');
      await tester.ensureVisible(field(1));
      await tester.enterText(field(1), '漢字');
      await tester.ensureVisible(find.byKey(const Key('note-editor-tags')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-editor-tags')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tag-select-Science::Chemistry')));
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expectDraft(original);

      // Visiting templates, including abandoning a dirty restore confirmation,
      // must neither refresh nor discard the note's current hints.
      await openTemplates();
      await closeTemplates();
      expect(port.refreshCalls, 0);
      expectDraft(original);
      await openTemplates();
      final templateText = find.byKey(const Key('card-template-editor-text'));
      await tester.ensureVisible(templateText);
      await tester.enterText(templateText, 'local template edit');
      await restoreTemplates();
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      await tester.tap(
        find.descendant(of: dialog, matching: find.text('Cancel')),
      );
      await tester.pumpAndSettle();
      expect(port.restoreCalls, 0);
      await tester.tap(back);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('card-template-discard-confirm')));
      await tester.pumpAndSettle();
      expect(port.refreshCalls, 0);
      expectDraft(original);

      // SQLite-like template-only restoration retains actual metadata.
      await openTemplates();
      await restoreTemplates();
      await closeTemplates();
      expect(port.restoreCalls, 1);
      expect(port.refreshCalls, 1);
      expectDraft(original);

      // A Core-like current-type restore returns changed field metadata.
      port
        ..changesHints = true
        ..nextHints = changed;
      await openTemplates();
      await restoreTemplates();
      await closeTemplates();
      expect(port.restoreCalls, 2);
      expect(port.refreshCalls, 2);
      expectDraft(changed);

      // A failed restore with confirmed unchanged metadata retains its hints.
      port.failRestore = true;
      await openTemplates();
      await restoreTemplates();
      expect(find.textContaining('restore failed'), findsOneWidget);
      await closeTemplates();
      expect(port.restoreCalls, 3);
      expect(port.refreshCalls, 3);
      expectDraft(changed);

      // Unknown metadata after an attempted restore cannot keep stale hints.
      port.failRefresh = true;
      await openTemplates();
      await restoreTemplates();
      await closeTemplates();
      expect(port.restoreCalls, 4);
      expect(port.refreshCalls, 4);
      expectDraft(const [null, null]);

      // The immutable draft sent to a subsequent real type selection agrees
      // with the visible projection; no controller text or tags went missing.
      await tester.ensureVisible(
        find.byKey(const Key('note-editor-select-note-type')),
      );
      await tester.tap(find.byKey(const Key('note-editor-select-note-type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cloze').last);
      await tester.pumpAndSettle();
      expect(port.draftBeforeTypeChange!.content.fieldInputLocales, isNull);
      expect(port.fieldsBeforeTypeChange, ['Unsaved front', '漢字']);
      expect(port.tagsBeforeTypeChange, ['Science::Chemistry']);
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(FilledButton, 'Discard changes'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Discard changes'));
      await tester.pumpAndSettle();
      expect(entry, findsOneWidget);
      expect(port.addCalls, 0);

      // A normal new draft re-reads its own valid current preferences.
      await tester.tap(entry);
      await tester.pumpAndSettle();
      expect(input(0).hintLocales, [const Locale('fr', 'FR')]);
      expect(input(1).hintLocales, isNull);
      expect(port.loadedDrafts, 2);
      expect(port.addCalls, 0);
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      expect(entry, findsOneWidget);
    },
  );

  testWidgets(
    'late template locale refresh cannot edit a replaced new-note owner',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final old = _LocaleTemplateRestorePort()
        ..basicInputLocales = const [Locale('en'), Locale('zh')]
        ..refreshGate = Completer<List<Locale?>?>();
      final next = _LocaleTemplateRestorePort()
        ..basicInputLocales = const [Locale('es'), Locale('ja')];
      final navigator = GlobalKey<NavigatorState>();
      Widget app(_LocaleTemplateRestorePort port) => MaterialApp(
        navigatorKey: navigator,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NoteEditorScreen.newNote(newNotePort: port),
      );
      await tester.pumpWidget(app(old));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('note-editor-edit-card-templates')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('card-template-restore-stock')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('card-template-editor-back')));
      await tester.pumpAndSettle();
      expect(old.refreshCalls, 1);
      final field = find.byKey(const Key('note-field-0'));
      expect(tester.widget<TextField>(field).hintLocales, isNull);
      await tester.pumpWidget(app(next));
      await tester.pumpAndSettle();
      await tester.enterText(field, 'successor draft');
      expect(tester.widget<TextField>(field).hintLocales, [const Locale('es')]);
      old.refreshGate!.complete(const [Locale('de'), Locale('ru')]);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).hintLocales, [const Locale('es')]);
      expect(
        tester.widget<TextField>(field).controller!.text,
        'successor draft',
      );
      expect(old.addCalls, 0);
      expect(next.addCalls, 0);
    },
  );

  testWidgets(
    'cloze popup and toolbar use live fields, selection and one undo',
    (tester) async {
      final port = _FakeNoteEditorPort(cloze: true);
      var cancelled = false;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NoteEditorScreen(
            noteId: Int64(7),
            port: port,
            onCancel: () => cancelled = true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Finder field(int index) => find.byKey(Key('note-field-$index'));
      TextEditingController input(int index) =>
          tester.widget<TextField>(field(index)).controller!;
      Future<void> setValue(int index, TextEditingValue value) async {
        await tester.ensureVisible(field(index));
        await tester.tap(field(index));
        await tester.pump();
        input(index).value = value;
        await tester.pump();
      }

      Future<void> action(String label) async {
        await tester.tap(find.byTooltip('Change selected text'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      const same = 'Cloze deletion (same card)';
      const next = 'Cloze deletion (new card)';
      expect(find.byKey(const ValueKey('format-cloze-new')), findsNothing);
      const first = TextEditingValue(
        text: '猫😀 dog',
        selection: TextSelection(baseOffset: 3, extentOffset: 0),
      );
      await setValue(0, first);
      await action(same);
      expect(input(0).text, '{{c1::猫😀}} dog');
      expect(
        input(0).selection,
        const TextSelection(baseOffset: 0, extentOffset: 11),
      );
      await action('Undo formatting');
      expect(input(0).value, first);
      await action(same);
      await setValue(
        1,
        const TextEditingValue(
          text: 'second',
          selection: TextSelection(baseOffset: 0, extentOffset: 6),
        ),
      );
      await action(same);
      expect(input(1).text, '{{c1::second}}');

      final dog = input(0).text.indexOf('dog');
      await setValue(
        0,
        TextEditingValue(
          text: input(0).text,
          selection: TextSelection(baseOffset: dog, extentOffset: dog + 3),
        ),
      );
      await action(next);
      expect(input(0).text, '{{c1::猫😀}} {{c2::dog}}');
      await setValue(
        1,
        const TextEditingValue(
          text: '{{c5::max}}',
          selection: TextSelection.collapsed(offset: 11),
        ),
      );
      await setValue(
        0,
        const TextEditingValue(
          text: 'start',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      await action('Formatting toolbar');
      final toolbar = find.byKey(const ValueKey('format-cloze-new'));
      await tester.ensureVisible(toolbar);
      await tester.tap(toolbar);
      await tester.pumpAndSettle();
      expect(input(0).text, 'start{{c6::}}');
      expect(input(0).selection, const TextSelection.collapsed(offset: 11));
      expect(find.byKey(const ValueKey('format-cloze-same')), findsOneWidget);
      await action('Undo formatting');
      expect(
        input(0).value,
        const TextEditingValue(
          text: 'start',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );

      await setValue(
        1,
        const TextEditingValue(
          text: '',
          selection: TextSelection.collapsed(offset: 0),
        ),
      );
      await setValue(
        0,
        const TextEditingValue(
          text: '<b>word</b>',
          selection: TextSelection(baseOffset: 3, extentOffset: 7),
        ),
      );
      await action(next);
      expect(input(0).text, '<b>{{c1::word}}</b>');
      await action('Undo formatting');
      expect(input(0).text, '<b>word</b>');

      // Both old spans must survive a new wrapper in separated ordinary text,
      // including a shift of the old span to the right.
      const separated = '{{c2::before}} left } word { right {{c4::after}}';
      final wordStart = separated.indexOf('word');
      final separatedValue = TextEditingValue(
        text: separated,
        selection: TextSelection(
          baseOffset: wordStart,
          extentOffset: wordStart + 4,
        ),
      );
      await setValue(0, separatedValue);
      await action(next);
      expect(
        input(0).text,
        '{{c2::before}} left } {{c5::word}} { right {{c4::after}}',
      );
      await action('Undo formatting');
      expect(input(0).value, separatedValue);
      for (final (text, start, end) in [
        ('word}', 0, 5),
        ('{word', 0, 5),
        ('{plain', 1, 1),
        ('plain}', 5, 5),
        ('a{word', 2, 6),
        ('word} tail', 0, 4),
        ('{{c1::word}}', 6, 10),
        ('{{c1::{{c2::word}} hint}}', 11, 15),
        ('<b>a</b><i>b</i>', 3, 12),
        ('&#65', 2, 4),
        ('<img src="name.png">', 10, 14),
        ('a &amp; b', 4, 4),
        (r'\(x+y\)', 3, 3),
        ('[sound:a.mp3]', 1, 4),
        ('😀', 1, 1),
        ('{{c2147483647::x}} plain', 18, 23),
        ('{{c2147483648::x}} plain', 18, 23),
        ('{{c2::broken', 7, 10),
      ]) {
        final value = TextEditingValue(
          text: text,
          selection: TextSelection(baseOffset: start, extentOffset: end),
        );
        await setValue(0, value);
        await tester.ensureVisible(toolbar);
        await tester.tap(toolbar);
        await tester.pumpAndSettle();
        expect(input(0).value, value, reason: text);
        expect(port.savedFields, isNull);
      }
      final composing = const TextEditingValue(
        text: 'plain',
        selection: TextSelection(baseOffset: 0, extentOffset: 3),
        composing: TextRange(start: 0, end: 3),
      );
      await setValue(0, composing);
      expect(input(0).value.composing, composing.composing);
      await tester.ensureVisible(toolbar);
      await tester.tap(toolbar);
      await tester.pumpAndSettle();
      expect(input(0).text, composing.text);
      expect(port.savedFields, isNull);
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(FilledButton, 'Discard changes'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Discard changes'));
      await tester.pumpAndSettle();
      expect(cancelled, isTrue);
      expect(port.savedFields, isNull);
    },
  );

  testWidgets('a stale cloze popup cannot change a replacement note', (
    tester,
  ) async {
    const label = 'Cloze deletion (new card)';
    final port = _FakeNoteEditorPort(cloze: true);
    var activeNote = Int64(7);
    late StateSetter changeNote;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (context, setState) {
            changeNote = setState;
            return NoteEditorScreen(noteId: activeNote, port: port);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final editor = find.byType(NoteEditorScreen);
    final state = tester.state(editor);
    final field = find.byKey(const Key('note-field-0'));
    TextEditingController input() =>
        tester.widget<TextField>(field).controller!;
    final original = input();
    await tester.tap(field);
    original.value = const TextEditingValue(
      text: 'old selected',
      selection: TextSelection(baseOffset: 0, extentOffset: 3),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Change selected text'));
    await tester.pumpAndSettle();
    expect(find.text(label), findsOneWidget);

    changeNote(() => activeNote = Int64(8));
    await tester.pumpAndSettle();
    expect(tester.state(editor), same(state));
    expect(input(), isNot(same(original)));
    expect(find.text(label), findsOneWidget);
    final replacement = input();
    const replacementValue = TextEditingValue(
      text: 'new selected',
      selection: TextSelection(baseOffset: 0, extentOffset: 3),
    );
    replacement.value = replacementValue;
    await tester.pump();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(replacement.value, replacementValue);
    expect(port.savedFields, isNull);
    expect(tester.takeException(), isNull);

    // A newly opened menu is bound to the replacement editor normally.
    await tester.tap(field);
    replacement.value = replacementValue;
    await tester.pump();
    await tester.tap(find.byTooltip('Change selected text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
    expect(replacement.text, '{{c1::new}} selected');
    expect(port.savedFields, isNull);
  });

  testWidgets('cloze controls follow real type flags and are absent for IO', (
    tester,
  ) async {
    const label = 'Cloze deletion (new card)';
    final port = _FakeNewNoteEditorPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NoteEditorScreen.newNote(newNotePort: port),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> openMenu() async {
      await tester.tap(find.byTooltip('Change selected text'));
      await tester.pumpAndSettle();
    }

    Future<void> dismissMenu() async {
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    }

    await openMenu();
    expect(find.text(label), findsNothing);
    await dismissMenu();
    await tester.tap(find.byKey(const Key('note-editor-select-note-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cloze').last);
    await tester.pumpAndSettle();
    await openMenu();
    expect(find.text(label), findsOneWidget);
    await dismissMenu();
    await tester.tap(find.byKey(const Key('note-editor-select-note-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Basic').last);
    await tester.pumpAndSettle();
    await openMenu();
    expect(find.text(label), findsNothing);
    await dismissMenu();

    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('image-occlusion-fixture'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NoteEditorScreen(
          noteId: Int64(7),
          port: _FakeNoteEditorPort(cloze: true, imageOcclusion: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openMenu();
    expect(find.text(label), findsNothing);
    expect(find.byKey(const ValueKey('format-cloze-new')), findsNothing);
  });

  test('CF_HTML excludes private metadata and surrounding Unicode text', () {
    const prefix = 'Version:1.0\r\nStartFragment:0000000000\r\nEndFragment:0000000000\r\n'
        'SourceURL:https://private.invalid/\r\n<html>前文';
    const selected = '<tr><td>你好</td><td>34</td></tr>';
    final start = utf8.encode(prefix).length;
    final end = start + utf8.encode(selected).length;
    final header = prefix.replaceFirst('0000000000', '$start'.padLeft(10, '0'))
        .replaceFirst('0000000000', '$end'.padLeft(10, '0'));
    final fragment = clipboardHtmlFragment('$header$selected后文</html>');
    expect(fragment, selected);
    expect(clipboardHtmlContext('<!--StartFragment-->$fragment<!--EndFragment-->'),
        startsWith('<table><tbody>'));
    expect(clipboardHtmlContext(fragment), '<table><tbody>$selected</tbody></table>');
    expect(clipboardHtmlFragment('$prefix<!--StartFragment-->ok<!--EndFragment-->'), 'ok');
    expect(() => clipboardHtmlFragment(prefix), throwsFormatException);
    const plainHeader = 'Version:1.0\r\nStartHTML:-1\r\nEndHTML:-1\r\n'
        'StartFragment:0000000000\r\nEndFragment:0000000000\r\n';
    const plain = 'Hello <b>world</b>';
    final noContext = plainHeader.replaceFirst('0000000000', plainHeader.length.toString().padLeft(10, '0'))
        .replaceFirst('0000000000', (plainHeader.length + plain.length).toString().padLeft(10, '0'));
    expect(clipboardHtmlFragment('$noContext$plain'), plain);
    const selectionHeader = 'Version:1.0\r\nStartFragment:0000000000\r\n'
        'EndFragment:0000000000\r\nStartSelection:0000000000\r\nEndSelection:0000000000\r\n';
    expect(() => clipboardHtmlFragment(
        '$selectionHeader<!--StartFragment-->unselected<!--EndFragment-->'),
        throwsFormatException);
    final offset = selectionHeader.length;
    var narrow = selectionHeader;
    for (final n in [offset, offset + 9, offset + 3, offset + 6]) {
      narrow = narrow.replaceFirst('0000000000', '$n'.padLeft(10, '0'));
    }
    expect(clipboardHtmlFragment('$narrow<b>中</b>'), '<b>中');
    expect(() => clipboardHtmlFragment(
        '${narrow.replaceFirst("StartSelection:0", "StartSelection:-")}<b>中</b>'),
        throwsFormatException);
  });

  // AnkiDroid NoteEditorTest.pasteHtmlAsPlainTextTest. The Flutter text
  // field requests the plain representation of a rich clipboard item.
  testWidgets('paste replaces forward and reversed ranges without HTML', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') {
        expect(call.arguments, Clipboard.kTextPlain);
        return {'text': 'text', 'html': '<span style="color:red">text</span>'};
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NoteEditorScreen(noteId: Int64(7), port: _FakeNewNoteEditorPort()),
    ));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('note-field-0'));
    final input = tester.widget<TextField>(field).controller!;
    for (final (start, end, expected, caret) in [
      (0, 0, 'text012345', 4),
      (1, 2, '0text2345', 5),
      (2, 1, '0text2345', 5),
      (4, 4, '0123text45', 8),
      (6, 6, '012345text', 10),
    ]) {
      await tester.enterText(field, '012345');
      input.selection = TextSelection(baseOffset: start, extentOffset: end);
      await tester.pump();
      final editable = tester.state<EditableTextState>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
      await editable.pasteText(SelectionChangedCause.toolbar);
      await tester.pump();
      expect(input.text, expected);
      expect(input.selection, TextSelection.collapsed(offset: caret));
    }
  });

  for (final rich in [true, false]) {
  testWidgets('pasted markup and local media survive save with HTML support $rich', (tester) async {
    const source = '<h2>One</h2><h2>Two</h2><b>fine</b><img src="photo%201.png">[sound:audio.mp3]'
        '<table><tbody><tr><td>12</td><td>34</td></tr></tbody></table>';
    var empty = true;
    final expected = source.replaceFirst('photo%201.png', 'photo 1.png');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async =>
        call.method == 'Clipboard.getData'
          ? {'text': rich ? 'fine' : empty ? 'Hello <name>' : source}
          : null);
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final port = _FakeNoteEditorPort();
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NoteEditorScreen(
        noteId: Int64(7), port: port,
        readHtml: () async => empty && rich ? "<div><svg></svg></div>" : rich
            ? '<script>bad()</script><span onclick="bad()">$source</span>'
            : null,
      ),
    ));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('note-field-0'));
    await tester.tap(field);
    await tester.pump();
    final input = tester.widget<TextField>(field).controller!;
    {
      final original = input.text;
      await tester.tap(find.byTooltip('Change selected text'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-paste-html')));
      await tester.pumpAndSettle();
      expect(input.text, original);
      empty = false;
    }
    for (final (text, start, end) in [
      ('<b>a</b><i>b</i>', 3, 12),
      ('[sound:audio.mp3]', 3, 12),
      ('<!-- a > b -->front', 9, 9),
      ('{{c1::answer}}', 3, 4),
      (r'\(x + y\)', 2, 3),
    ]) {
      input.value = TextEditingValue(
        text: text, selection: TextSelection(baseOffset: start, extentOffset: end),
      );
      await tester.tap(find.byTooltip('Change selected text'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-paste-html')));
      await tester.pumpAndSettle();
      expect(input.text, text);
    }
    input.text = 'front value';
    input.selection = const TextSelection(baseOffset: 5, extentOffset: 0);
    await tester.tap(find.byTooltip('Change selected text'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-paste-html')));
    await tester.pumpAndSettle();
    expect(input.text, '$expected value');
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(port.savedFields, ['$expected value', 'back value']);
  });

  }

  testWidgets('case actions leave bare occlusion filenames intact', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NoteEditorScreen(
          noteId: Int64(7),
          port: _FakeMediaNoteEditorPort(imageOcclusion: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('note-field-1'));
    await tester.enterText(field, 'Photo.png');
    final input = tester.widget<TextField>(field).controller!;
    input.selection = const TextSelection(baseOffset: 0, extentOffset: 9);
    await tester.tap(find.byTooltip('Change selected text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lowercase'));
    await tester.pumpAndSettle();
    expect(
      find.text('Select plain text outside markup or media first.'),
      findsOneWidget,
    );
    expect(input.text, 'Photo.png');
    final mask = find.byKey(const Key('note-field-0'));
    const token = '{{c1::image-occlusion:rect:left=.1}}';
    await tester.enterText(mask, token);
    final value = tester.widget<TextField>(mask).controller!;
    value.selection = TextSelection(
      baseOffset: token.indexOf('rect'),
      extentOffset: token.indexOf('rect') + 4,
    );
    await tester.tap(find.byTooltip('Change selected text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Uppercase'));
    await tester.pumpAndSettle();
    expect(value.text, token);
  });
  testWidgets(
    'case actions preserve markup and duplicate makes an unsaved draft',
    (tester) async {
      final port = _FakeNewNoteEditorPort();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NoteEditorScreen(noteId: Int64(7), port: port),
        ),
      );
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('note-field-0'));
      final input = tester.widget<TextField>(field).controller!;
      input.value = const TextEditingValue(
        text: '<b>front</b>',
        selection: TextSelection(baseOffset: 3, extentOffset: 8),
      );
      Future<void> action(String name) async {
        await tester.tap(find.byTooltip('Change selected text'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
      }

      await action('Formatting toolbar');
      final original = input.value;
      const cloze = '{{c1::Paris}}';
      input.value = const TextEditingValue(
        text: cloze,
        selection: TextSelection(baseOffset: 6, extentOffset: 12),
      );
      await tester.tap(find.byKey(const ValueKey('format-b')));
      await tester.pumpAndSettle();
      expect(input.text, cloze);
      input.value = const TextEditingValue(
        text: "<!-- x > hidden -->",
        selection: TextSelection(baseOffset: 9, extentOffset: 15),
      );
      await tester.tap(find.byKey(const ValueKey("format-b")));
      await tester.pumpAndSettle();
      expect(input.text, "<!-- x > hidden -->");
      const svg = "<svg><svg></svg><text>Paris</text></svg>";
      input.value = const TextEditingValue(
        text: svg,
        selection: TextSelection(baseOffset: 22, extentOffset: 27),
      );
      await tester.tap(find.byKey(const ValueKey("format-b")));
      await tester.pumpAndSettle();
      expect(input.text, svg);
      const area = '<textarea title="</textarea>">Paris</textarea>';
      input.value = TextEditingValue(
        text: area,
        selection: TextSelection(
          baseOffset: area.indexOf("Paris"),
          extentOffset: area.indexOf("Paris") + 5,
        ),
      );
      await tester.tap(find.byKey(const ValueKey("format-b")));
      await tester.pumpAndSettle();
      expect(input.text, area);
      input.value = const TextEditingValue(
        text: '&#65',
        selection: TextSelection(baseOffset: 2, extentOffset: 4),
      );
      await tester.tap(find.byKey(const ValueKey("format-b")));
      await tester.pumpAndSettle();
      expect(input.text, '&#65');
      const script =
          '<select><option>A</select><script>if (a < b) f()</script>';
      input.value = TextEditingValue(
        text: '${script}Paris',
        selection: TextSelection(
          baseOffset: script.length,
          extentOffset: script.length + 5,
        ),
      );
      await tester.tap(find.byKey(const ValueKey("format-b")));
      await tester.pumpAndSettle();
      expect(input.text, '$script<b>Paris</b>');
      input.value = const TextEditingValue(
        text: 'std::string',
        selection: TextSelection(baseOffset: 0, extentOffset: 11),
      );
      await action('Uppercase');
      expect(input.text, 'STD::STRING');
      input.value = original;
      await tester.tap(find.byKey(const ValueKey('format-i')));
      await tester.pumpAndSettle();
      expect(input.text, '<b><i>front</i></b>');
      await tester.tap(find.byKey(const ValueKey("format-u")));
      await tester.pumpAndSettle();
      expect(input.text, "<b><i><u>front</u></i></b>");
      await tester.tap(find.byKey(const ValueKey('format-undo')));
      await tester.pumpAndSettle();
      expect(input.text, '<b><i>front</i></b>');
      input.value = original;
      await action('Uppercase');
      expect(input.text, '<b>FRONT</b>');
      await action('Undo case change');
      expect(input.text, '<b>front</b>');
      await tester.tap(field);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      final second = tester
          .widget<TextField>(find.byKey(const Key('note-field-1')))
          .controller!;
      second.selection = const TextSelection(baseOffset: 0, extentOffset: 4);
      await action('Uppercase');
      expect(second.text, 'BACK value');
      const img = '<img alt="a > b" src="File.png">';
      second.value = TextEditingValue(
        text: img,
        selection: TextSelection(
          baseOffset: img.indexOf('File'),
          extentOffset: img.indexOf('.png'),
        ),
      );
      await action('Lowercase');
      expect(second.text, img);
      const math = r'\(\frac{a}{b}\)';
      second.value = const TextEditingValue(
        text: math,
        selection: TextSelection(baseOffset: 3, extentOffset: 7),
      );
      await action('Uppercase');
      expect(second.text, math);
      second.value = const TextEditingValue(
        text: 'hello $math',
        selection: TextSelection(baseOffset: 0, extentOffset: 5),
      );
      await action('Uppercase');
      expect(second.text, 'HELLO $math');
      await action('Undo case change');
      expect(second.text, 'hello $math');
      await action('Duplicate as new note');
      expect(tester.widget<TextField>(field).controller!.text, '<b>front</b>');
      expect(port.loadedDrafts, 1);
      expect(port.addCalls, 0);
    },
  );
  for (final width in [320.0, 1000.0]) {
    testWidgets(
      'conversion requires acknowledgement and cancels cleanly at $width',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final info = nt.ChangeNotetypeInfo(
          oldFieldNames: ['A', 'B'],
          newFieldNames: ['C', 'D'],
          oldTemplateNames: ['Card 1'],
          newTemplateNames: ['Card 2'],
          input: nt.ChangeNotetypeRequest(
            newFields: [0, -1],
            newTemplates: [0],
          ),
        );
        nt.ChangeNotetypeRequest? result;
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    result = await showConversionMapping(context, info);
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        await tester.tap(find.byKey(const ValueKey('Fields-1')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('A').last);
        await tester.pumpAndSettle();
        expect(
          find.text('Map the first field and use each source at most once.'),
          findsOneWidget,
        );
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(result, isNull);
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byType(Checkbox));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(Checkbox));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Confirm'));
        await tester.pumpAndSettle();
        expect(result!.newFields, [0, -1]);
        expect(validMapping([0, 0], 2, 2), isFalse);
      },
    );
  }
  testWidgets('Note Editor copy renders in Latin, RTL, and CJK locales', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final locale in [
      const Locale('fr'),
      const Locale('ar'),
      const Locale('zh', 'TW'),
    ]) {
      final strings = await AppLocalizations.delegate.load(locale);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: NoteEditorScreen.newNote(
              newNotePort: _FakeNewNoteEditorPort(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(strings.noteEditorAddTitle), findsOneWidget);
      expect(find.text(strings.noteEditorNoteType), findsOneWidget);
      expect(find.text(strings.noteEditorDeck), findsOneWidget);
      expect(find.text(strings.noteEditorTags), findsOneWidget);
      expect(find.text(strings.noteEditorEditTags), findsWidgets);
      await tester.tap(find.byKey(const Key('note-editor-tags')));
      await tester.pumpAndSettle();
      expect(find.text(strings.noteEditorFilterTags), findsOneWidget);
      expect(find.text(strings.noteEditorDone), findsOneWidget);
      await tester.tap(find.text(strings.noteEditorDone));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Android XML punctuation renders without resource escapes', (
    tester,
  ) async {
    for (final locale in [
      const Locale('af'),
      const Locale('ca'),
      const Locale('he'),
      const Locale('pl'),
      const Locale('pt', 'BR'),
    ]) {
      final strings = await AppLocalizations.delegate.load(locale);
      await tester.pumpWidget(
        WidgetsApp(
          color: Colors.blue,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: [
                Text(strings.noteEditorSaving),
                Text(strings.noteEditorNoteTypeNotCloze),
                Text(strings.noteEditorAddTag),
                Text(strings.noteEditorMissingCloze),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(strings.noteEditorSaving), findsOneWidget);
      expect(find.text(strings.noteEditorNoteTypeNotCloze), findsOneWidget);
      expect(find.text(strings.noteEditorAddTag), findsOneWidget);
      expect(find.text(strings.noteEditorMissingCloze), findsOneWidget);
      expect(strings.noteEditorSaving, isNot(contains(r"\'")));
      expect(strings.noteEditorNoteTypeNotCloze, isNot(contains(r'\"')));
      expect(strings.noteEditorAddTag, isNot(contains(r"\'")));
      expect(strings.noteEditorMissingCloze, isNot(contains('Proceed?')));
    }
  });

  testWidgets('new note loads the selected type, deck, empty fields and tags', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();

    expect(port.loadedDrafts, 1);
    expect(port.lastNotetypeId, Int64(12));
    expect(port.lastDeckId, Int64(34));
    expect(find.text('Front'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(find.text('selected'), findsNothing);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('note-field-0')))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets(
    'Note Editor fields and Save stay reachable at large text widths',
    (tester) async {
      tester.view.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in [const Size(320, 640), const Size(1200, 900)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        final port = _FakeNewNoteEditorPort();
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
          ),
        );
        await tester.pumpAndSettle();
        expect(port.loadedDrafts, 1);
        expect(find.byKey(const Key('note-field-0')), findsOneWidget);
        await tester.drag(find.byType(ListView), const Offset(0, -10000));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byKey(const Key('note-editor-save')));

        expect(find.byKey(const Key('note-editor-save')), findsOneWidget);
        final firstField = find.byKey(const Key('note-field-0'));
        final secondField = find.byKey(const Key('note-field-1'));
        await tester.ensureVisible(firstField);
        await tester.pumpAndSettle();
        await tester.tap(firstField);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        final secondEditableText = find.descendant(
          of: secondField,
          matching: find.byType(EditableText),
        );
        expect(
          tester.widget<EditableText>(secondEditableText).focusNode.hasFocus,
          isTrue,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets('new-note flow opens the selected note type template editor', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-edit-card-templates')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('card-template-editor-text')), findsOneWidget);
    expect(
      find.text('Saving templates is unavailable for this collection.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextButton>(find.byKey(const Key('card-template-save')))
          .onPressed,
      isNull,
    );
    expect(port.loadedTemplateNotetypeId, Int64(12));
  });

  testWidgets(
    'template editor entry and title use exact source locales with fallback',
    (tester) async {
      for (final localeCase in [
        (
          locale: const Locale('es', 'ES'),
          entry: 'Editar tarjetas',
          title: 'Tipos de tarjeta',
        ),
        (locale: const Locale('es'), entry: 'Edit cards', title: 'Card types'),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            locale: localeCase.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: NoteEditorScreen.newNote(
                newNotePort: _FakeNewNoteEditorPort(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<IconButton>(
                find.byKey(const Key('note-editor-edit-card-templates')),
              )
              .tooltip,
          localeCase.entry,
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: localeCase.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CardTemplateEditorScreen(
              port: _PendingCardTemplateEditorPort(),
              notetypeId: Int64(12),
            ),
          ),
        );
        await tester.pump();

        expect(find.text(localeCase.title), findsOneWidget);
      }
    },
  );

  testWidgets(
    'new-note type selection refreshes labels and values with exact ID',
    (tester) async {
      final port = _FakeNewNoteEditorPort();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('note-field-0')),
        'kept value',
      );
      await tester.tap(find.byKey(const Key('note-editor-tags')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tag-select-Science::Chemistry')));
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-editor-select-note-type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cloze').last);
      await tester.pumpAndSettle();

      expect(port.lastNotetypeId, Int64.parseInt('9007199254740993'));
      expect(find.text('Text'), findsOneWidget);
      expect(find.byKey(const Key('note-field-1')), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('note-field-0')))
            .controller!
            .text,
        'kept value',
      );
      expect(
        find.byKey(const Key('note-editor-tag-Science::Chemistry')),
        findsOneWidget,
      );
    },
  );

  testWidgets('media recovery follows a draft across type changes', (tester) async {
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NoteEditorScreen.newNote(
        newNotePort: _NewMediaPort(),
        imagePicker: _FakeNoteEditorImagePicker(
          PickedNoteImage(name: 'picked.png', bytes: [1]),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-insert-image-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-select-note-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cloze').last);
    await tester.pumpAndSettle();
    expect(find.text('Cloze'), findsOneWidget);
    final hint = tester.widget<Text>(find.byKey(const Key('note-media-recovery')));
    expect(hint.data, contains('stored.png'));
  });

  testWidgets('failed type change restores the selected type display', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort()..failTypeChange = true;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-select-note-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cloze').last);
    await tester.pumpAndSettle();

    expect(find.text('Basic'), findsOneWidget);
    expect(port.lastNotetypeId, Int64(12));
    expect(find.text('Front'), findsOneWidget);
  });

  testWidgets('new note deck choice keeps exact ID and draft edits', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort()
      ..validation = const NoteFieldsCheckSuccess();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('note-field-0')), 'draft');
    await tester.tap(find.byKey(const Key('note-editor-tags')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tag-select-Science::Chemistry')));
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-select-deck')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('note-editor-deck-9007199254740993')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Course::Unit'), findsOneWidget);
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();

    expect(port.lastSavedDeckId, Int64.parseInt('9007199254740993'));
    expect(port.lastFields, ['draft', '']);
    expect(port.lastTags, ['Science::Chemistry']);
  });

  testWidgets('canceling deck selection preserves the resolved destination', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-select-deck')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Cancel'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Default'), findsOneWidget);
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(port.lastSavedDeckId, Int64(34));
  });

  testWidgets('deck catalog load failure can be retried', (tester) async {
    final port = _FakeNewNoteEditorPort()..failDeckLoad = true;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-select-deck')));
    await tester.pumpAndSettle();
    expect(find.text('Decks could not be loaded.'), findsOneWidget);

    port.failDeckLoad = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('note-editor-deck-34')), findsOneWidget);
    expect(port.deckLoadCalls, 2);
  });

  testWidgets('empty deck catalog explains that no choices are available', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort()..deckCatalog = const [];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-select-deck')));
    await tester.pumpAndSettle();

    expect(find.text('No selectable decks are available.'), findsOneWidget);
    expect(find.byKey(const Key('note-editor-deck-34')), findsNothing);
  });

  testWidgets('sticky fields carry only within the same collection', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort()..sticky = {0};
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: NoteEditorScreen.newNote(newNotePort: port),
      ),
    );
    await tester.pumpAndSettle();
    final front = find.byKey(const Key('note-field-0'));
    final back = find.byKey(const Key('note-field-1'));
    await tester.enterText(front, 'repeat');
    await tester.enterText(back, 'once');
    Future<void> save() async {
      await _scrollToEditorSave(tester);
      await tester.tap(find.byKey(const Key('note-editor-save')));
      await tester.pumpAndSettle();
    }

    await save();
    expect(tester.widget<TextField>(front).controller!.text, 'repeat');
    expect(tester.widget<TextField>(back).controller!.text, isEmpty);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    port.owner = Object();
    await save();
    expect(tester.widget<TextField>(front).controller!.text, isEmpty);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.enterText(front, "third");
    port.failDraft = true;
    await save();
    expect(find.byTooltip("Change selected text"), findsNothing);
  });

  testWidgets(
    'duplicate advisory is latest-only, IME-safe and owner-bound without gating save',
    (tester) async {
      final port = _FakeNewNoteEditorPort();
      final changes = StreamController<Object>.broadcast();
      addTearDown(changes.close);
      final calls = <(List<String>, Completer<NoteFieldsCheckStatus?>)>[];
      var current = true;
      final provenance = NoteDuplicateProvenance(
        owner: port.owner,
        profileId: 'fixture',
        lifecycle: Object(),
        epoch: Object(),
        notetypeId: Int64(12),
        isCloze: false,
        isImageOcclusion: false,
        fieldIds: [Int64.ONE, Int64(2)],
        labels: const ['Front', 'Back'],
        isCurrent: () => current,
      );
      port.duplicateCheck = NewNoteDuplicateCheck(
        provenance: provenance,
        changes: changes.stream,
        check: (fields) {
          final result = Completer<NoteFieldsCheckStatus?>();
          calls.add((List.of(fields), result));
          return result.future;
        },
      );
      final warning = find.byKey(const Key('note-editor-duplicate-warning'));
      final unavailable = find.byKey(
        const Key('note-editor-duplicate-unavailable'),
      );
      final first = find.byKey(const Key('note-field-0'));
      TextEditingController field() =>
          tester.widget<TextField>(first).controller!;
      Future<void> type(String value) async {
        await tester.enterText(first, value);
        await tester.pump(const Duration(milliseconds: 350));
      }

      try {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: NoteEditorScreen.newNote(newNotePort: port),
          ),
        );
        await tester.pumpAndSettle();
        expect(calls, isEmpty);
        await type('first');
        expect(calls, hasLength(1));
        await type('second');
        await type('latest');
        expect(calls, hasLength(1));
        expect(warning, findsNothing);
        calls.first.$2.complete(NoteFieldsCheckStatus.duplicate);
        await tester.pump();
        expect(warning, findsNothing);
        await tester.pump(const Duration(milliseconds: 350));
        expect(calls, hasLength(2));
        expect(calls.last.$1, ['latest', '']);
        calls.last.$2.complete(NoteFieldsCheckStatus.duplicate);
        await tester.pump(); // Drain the receipt.
        await tester.pump(); // Paint the accepted result.
        expect(warning, findsOneWidget);
        // Actual controller composing range, including same-text transitions.
        field().value = const TextEditingValue(
          text: 'latest',
          selection: TextSelection.collapsed(offset: 6),
          composing: TextRange(start: 0, end: 6),
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(warning, findsNothing);
        expect(calls, hasLength(2));
        field().clearComposing();
        await tester.pump(const Duration(milliseconds: 350));
        expect(calls, hasLength(3));
        calls.last.$2.complete(null);
        await tester.pump(); // Drain the receipt.
        await tester.pump(); // Paint the accepted unavailable state.
        expect(warning, findsNothing);
        expect(unavailable, findsOneWidget);
        // Programmatic controller mutation is observed; status clears before
        // the debounce result and the ordinary save path remains usable.
        field().text = 'programmatic';
        await tester.pump(const Duration(milliseconds: 350));
        expect(calls, hasLength(4));
        expect(unavailable, findsNothing);
        await _scrollToEditorSave(tester);
        await tester.tap(find.byKey(const Key('note-editor-save')));
        await tester.pumpAndSettle();
        expect(port.addCalls, 1);
        expect(port.validationCalls, 1);
        expect(port.lastFields, ['programmatic', '']);
        expect(warning, findsNothing);
        current = false;
        changes.add(Object());
        calls.last.$2.completeError(StateError('obsolete advisory failure'));
        await tester.pumpAndSettle();
        expect(warning, findsNothing);
        expect(unavailable, findsNothing);
        expect(port.addCalls, 1);
      } finally {
        current = false;
        for (final (_, pending) in calls) {
          if (!pending.isCompleted) pending.complete(null);
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets(
    'duplicate advisory rechecks the same draft after type manager metadata refresh',
    (tester) async {
      final port = _DuplicateManagementPort();
      final changes = StreamController<Object>.broadcast();
      addTearDown(changes.close);
      var checks = 0;
      final provenance = NoteDuplicateProvenance(
        owner: port.owner,
        profileId: 'fixture',
        lifecycle: Object(),
        epoch: Object(),
        notetypeId: Int64(12),
        isCloze: false,
        isImageOcclusion: false,
        fieldIds: [Int64.ONE, Int64(2)],
        labels: const ['Front', 'Back'],
        isCurrent: () => true,
      );
      port.duplicateCheck = NewNoteDuplicateCheck(
        provenance: provenance,
        changes: changes.stream,
        check: (values) async {
          expect(values, ['duplicate', '']);
          checks++;
          return NoteFieldsCheckStatus.duplicate;
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: NoteEditorScreen.newNote(newNotePort: port),
        ),
      );
      await tester.pumpAndSettle();
      final first = find.byKey(const Key('note-field-0'));
      final warning = find.byKey(const Key('note-editor-duplicate-warning'));
      await tester.enterText(first, 'duplicate');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(checks, 1);
      expect(warning, findsOneWidget);
      final controller = tester.widget<TextField>(first).controller!;
      final manage = find.byKey(const Key('note-editor-manage-types'));
      final label = AppLocalizations.of(tester.element(manage))!
          .noteEditorAddBasicType;
      await tester.tap(manage);
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(port.added, 1);
      expect(checks, 2);
      expect(warning, findsOneWidget);
      expect(tester.widget<TextField>(first).controller, same(controller));
      expect(port.addCalls, 0);
      expect(port.validationCalls, 0);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('ordinary new note owner changes during held validation', (
    tester,
  ) async {
    final port = _GuardedValidationPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: NoteEditorScreen.newNote(newNotePort: port),
      ),
    );
    await tester.pumpAndSettle();
    final front = find.byKey(const Key('note-field-0'));
    final save = find.byKey(const Key('note-editor-save'));
    final error = find.text('Changes could not be saved. Try again.');
    await tester.enterText(front, 'A new draft');
    await _scrollToEditorSave(tester);
    await tester.tap(save);
    await tester.pump();
    expect(port.validationCalls, 1);
    expect(port.addCalls, 0);
    port.owner = Object();
    port.pendingValidation.complete(const NoteFieldsCheckSuccess());
    await tester.pumpAndSettle();
    expect(error, findsOneWidget);
    expect(port.addCalls, 0);
    expect(tester.widget<TextField>(front).controller!.text, 'A new draft');
    await _scrollToEditorSave(tester);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(port.validationCalls, 1);
    expect(port.addCalls, 0);
    expect(error, findsOneWidget);
  });

  testWidgets('new note validates and treats duplicate as nonfatal', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort()
      ..validation = const NoteFieldsCheckSuccess();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('note-field-0')), 'front');
    await tester.tap(find.byKey(const Key('note-editor-tags')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tag-select-Science::Chemistry')));
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    port.validation = const NoteFieldsCheckSuccess(); // NORMAL or DUPLICATE.
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();

    expect(port.validationCalls, 1);
    expect(port.addCalls, 1);
    expect(port.lastFields, ['front', '']);
    expect(port.lastTags, ['Science::Chemistry']);
  });

  testWidgets('new note keeps edits after validation and storage failures', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort()
      ..validation = const NoteFieldsCheckFailure('First field is empty.');
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('note-field-0')), 'draft');
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(port.addCalls, 0);
    expect(find.text('First field is empty.'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('note-field-0')))
          .controller!
          .text,
      'draft',
    );

    port.validation = const NoteFieldsCheckSuccess();
    port.failAdd = true;
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(find.text('Changes could not be saved. Try again.'), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('note-field-0')))
          .controller!
          .text,
      'draft',
    );
  });

  testWidgets('new note save is single-flight and resets after success', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort()
      ..pendingAdd = Completer<int>()
      ..validation = const NoteFieldsCheckSuccess();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: NoteEditorScreen.newNote(newNotePort: port)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('note-field-0')), 'front');
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pump();
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    expect(port.addCalls, 1);
    port.pendingAdd!.complete(2);
    await tester.pumpAndSettle();

    expect(port.addCalls, 1);
    expect(port.loadedDrafts, 2);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(
      (tester.widget<SnackBar>(find.byType(SnackBar)).content as Text).data,
      'Added note. Cards created: 2',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('note-field-0')))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets(
    'committed add failure explains pending storage and blocks exit',
    (tester) async {
      final port = _FakeNewNoteEditorPort()
        ..failAddAfterCommit = true
        ..validation = const NoteFieldsCheckSuccess();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => NoteEditorScreen.newNote(newNotePort: port),
                  ),
                ),
                child: const Text('Open add editor'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open add editor'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('note-field-0')),
        'will be committed',
      );
      await _scrollToEditorSave(tester);
      await tester.tap(find.byKey(const Key('note-editor-save')));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'This note may already be in the collection, but its save is still pending. Retry Save to resume recovery; leaving now could leave the note incomplete.',
        ),
        findsOneWidget,
      );
      await _scrollToEditorSave(tester);
      expect(
        tester
            .widget<PopScope>(
              find.byWidgetPredicate((widget) => widget is PopScope),
            )
            .canPop,
        isFalse,
      );
      expect(
        tester
            .widget<IconButton>(
              find.descendant(
                of: find.byType(AppBar),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Cancel'))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.byKey(const Key('note-editor-select-deck')),
            )
            .onPressed,
        isNull,
      );

      port.failAddAfterCommit = false;
      await tester.drag(find.byType(ListView).first, const Offset(0, -140));
      await tester.pumpAndSettle();
      await _scrollToEditorSave(tester);
      await tester.tap(find.byKey(const Key('note-editor-save')));
      await tester.pumpAndSettle();
      expect(port.addCalls, 2);
      expect(port.loadedDrafts, 2);
      expect(
        tester
            .widget<PopScope>(
              find.byWidgetPredicate((widget) => widget is PopScope),
            )
            .canPop,
        isTrue,
      );
    },
  );

  testWidgets('Image Occlusion recovery can leave without overwriting', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort()
      ..failAddAfterCommit = true
      ..markImageOcclusionPendingAfterCommit = true
      ..validation = const NoteFieldsCheckSuccess();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => NoteEditorScreen.newNote(newNotePort: port),
                ),
              ),
              child: const Text('Open add editor'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open add editor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('note-field-0')), 'draft');
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();

    port
      ..failAddAfterCommit = false
      ..pendingAdd = Completer<int>();
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(AlertDialog), findsNothing);
    port.pendingAdd!.completeError(StateError('retry failed'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Save still pending'), findsOneWidget);
    expect(
      find.text(
        'This note may already be in the collection, but its save is still pending. Retry Save to resume recovery; leaving now could leave the note incomplete.',
      ),
      findsNWidgets(2),
    );
    await tester.tap(find.widgetWithText(TextButton, 'Cancel').last);
    await tester.pumpAndSettle();
    expect(find.text('Open add editor'), findsNothing);
    expect(
      find.text(
        'This note may already be in the collection, but its save is still pending. Retry Save to resume recovery; leaving now could leave the note incomplete.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave anyway'));
    await tester.pumpAndSettle();
    expect(find.text('Open add editor'), findsOneWidget);
  });

  testWidgets('shows fields in notetype order and saves edited values', (
    tester,
  ) async {
    final port = _FakeNoteEditorPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      NoteEditorScreen(noteId: Int64(7), port: port),
                ),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('note-editor-select-note-type')), findsNothing);

    expect(find.text('Front'), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);
    expect(find.byTooltip('Undo note edit'), findsNothing);
    expect(find.byTooltip('Redo note edit'), findsNothing);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('note-field-0')))
          .controller!
          .text,
      'front value',
    );
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('note-field-1')))
          .controller!
          .text,
      'back value',
    );

    await tester.enterText(
      find.byKey(const Key('note-field-0')),
      'updated front',
    );
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();

    expect(port.savedNoteId, Int64(7));
    expect(port.savedFields, ['updated front', 'back value']);
    expect(find.text('Open editor'), findsOneWidget);
    expect(find.text('Saved'), findsOneWidget);
  });

  testWidgets(
    'image picker cancellation leaves the field and collection alone',
    (tester) async {
      final port = _FakeMediaNoteEditorPort();
      final picker = _FakeNoteEditorImagePicker();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: NoteEditorScreen(
              noteId: Int64(7),
              port: port,
              imagePicker: picker,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('note-editor-insert-image-0')));
      await tester.pumpAndSettle();

      expect(port.addImageCalls, 0);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('note-field-0')))
            .controller!
            .text,
        'front value',
      );
    },
  );

  testWidgets('inserts escaped Core media markup at the current selection', (
    tester,
  ) async {
    final port = _FakeMediaNoteEditorPort();
    final picker = _FakeNoteEditorImagePicker(
      PickedNoteImage(name: 'a&b.png', bytes: [1, 2, 3]),
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NoteEditorScreen(
            noteId: Int64(7),
            port: port,
            imagePicker: picker,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final field = tester.widget<TextField>(
      find.byKey(const Key('note-field-0')),
    );
    field.controller!.selection = const TextSelection.collapsed(offset: 5);

    await tester.tap(find.byKey(const Key('note-editor-insert-image-0')));
    await tester.pumpAndSettle();

    expect(port.addImageCalls, 1);
    expect(port.lastImage?.bytes, [1, 2, 3]);
    final hint = tester.widget<Text>(find.byKey(const Key('note-media-recovery')));
    expect(hint.data, contains('Media Check'));
    expect(hint.data, contains('a&b.png'));
    expect(field.controller!.text, 'front<img src="a&amp;b.png"> value');
  });

  testWidgets('native type copy completes only its own covered dialog', (
    tester,
  ) async {
    final port = _CopyRoutePort();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_copyRouteApp(navigator, port));
    await _openCopyRoute(tester);
    await tester.enterText(_copyRouteField, 'New copy');
    await tester.tap(_copyRouteSubmit);
    await tester.pump();
    expect(port.addCalls, 1);
    _coverCopyRoute(navigator);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Unrelated route'), findsOneWidget);
    port.receipt.complete(port.noteTypes);
    await tester.pumpAndSettle();
    expect(find.text('Unrelated route'), findsOneWidget);
    expect(_copyRouteField, findsNothing);
    expect(port.addCalls, 1);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('note-field-0')), findsOneWidget);
    expect(_copyRouteField, findsNothing);
  });

  testWidgets('unconfirmed copy receipt blocks repeat after exact dismissal', (
    tester,
  ) async {
    final port = _CopyRoutePort();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_copyRouteApp(navigator, port));
    await _openCopyRoute(tester);
    await tester.enterText(_copyRouteField, 'New copy');
    await tester.tap(_copyRouteSubmit);
    await tester.pump();
    expect(port.addCalls, 1);
    port.receipt.completeError(
      const CoreNoteTypeCopyException(CoreNoteTypeCopyError.unconfirmed),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('The copy may already exist'), findsOneWidget);
    expect(tester.widget<FilledButton>(_copyRouteSubmit).onPressed, isNull);
    await tester.tap(_copyRouteSubmit);
    expect(port.addCalls, 1);
    final strings = MaterialLocalizations.of(tester.element(_copyRouteField));
    await tester.tap(find.widgetWithText(TextButton, strings.closeButtonLabel));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-manage-types')));
    await tester.pumpAndSettle();
    final choice = tester.widget<PopupMenuItem<String>>(
      find.byKey(const Key('note-editor-copy-note-type')),
    );
    expect(choice.enabled, isFalse);
    expect(port.addCalls, 1);
  });

  testWidgets('detached copy still reports unconfirmed receipt to its editor', (
    tester,
  ) async {
    final port = _CopyRoutePort();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_copyRouteApp(navigator, port));
    await _openCopyRoute(tester);
    await tester.enterText(_copyRouteField, 'Detached copy');
    final route = ModalRoute.of(tester.element(_copyRouteField))!;
    await tester.tap(_copyRouteSubmit);
    await tester.pump();
    expect(port.addCalls, 1);
    navigator.currentState!.removeRoute(route);
    await tester.pumpAndSettle();
    expect(_copyRouteField, findsNothing);

    port.receipt.completeError(
      const CoreNoteTypeCopyException(CoreNoteTypeCopyError.unconfirmed),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-manage-types')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<PopupMenuItem<String>>(
        find.byKey(const Key('note-editor-copy-note-type')),
      ).enabled,
      isFalse,
    );
    expect(port.addCalls, 1);
  });

  testWidgets('copy invalidation never closes a successor or adds stale data', (
    tester,
  ) async {
    final beforeAdd = Completer<void>();
    final oldPort = _CopyRoutePort(beforeAdd: beforeAdd.future);
    final successor = _CopyRoutePort();
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(_copyRouteApp(navigator, oldPort));
    await _openCopyRoute(tester);
    await tester.enterText(_copyRouteField, 'Stale copy');
    await tester.tap(_copyRouteSubmit);
    await tester.pump();
    expect(oldPort.addCalls, 0);
    _coverCopyRoute(navigator);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpWidget(_copyRouteApp(navigator, successor));
    await tester.pumpAndSettle();
    expect(find.text('Unrelated route'), findsOneWidget);
    expect(_copyRouteField, findsNothing);
    beforeAdd.complete();
    await tester.pumpAndSettle();
    expect(find.text('Unrelated route'), findsOneWidget);
    expect(oldPort.addCalls, 0);
    expect(successor.addCalls, 0);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('note-field-0')), findsOneWidget);
  });

  testWidgets('note type management preserves Image Occlusion mask warning', (
    tester,
  ) async {
    final port = _FakeMediaNoteEditorPort(imageOcclusion: true);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NoteEditorScreen(noteId: Int64(7), port: port),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('note-editor-manage-types')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Basic note type'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-insert-image-1')));
    await tester.pumpAndSettle();

    expect(find.text('Replace image?'), findsOneWidget);
    expect(
      find.textContaining('Existing occlusion masks will remain'),
      findsOneWidget,
    );
  });

  testWidgets('selects tags in a searchable dialog and saves confirmed tags', (
    tester,
  ) async {
    final port = _FakeNoteEditorPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NoteEditorScreen(noteId: Int64(7), port: port),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('selected'), findsOneWidget);
    await tester.tap(find.byKey(const Key('note-editor-tags')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('tag-filter')), 'Science');
    expect(find.text('Science::Chemistry'), findsOneWidget);
    expect(find.byKey(const Key('tag-select-Science')), findsOneWidget);
    await tester.tap(find.byKey(const Key('tag-select-Science::Chemistry')));
    await tester.pump();
    expect(
      tester
          .widget<CheckboxListTile>(find.byKey(const Key('tag-select-Science')))
          .value,
      isNull,
    );
    await tester.tap(find.text('Add tag'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('new-tag-name')),
      'science :: chemistry',
    );
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('This tag already exists'), findsOneWidget);
    await tester.tap(find.text('Add tag'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-tag-name')), 'ı');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(find.text('This tag already exists'), findsOneWidget);
    await tester.tap(find.text('Add tag'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-tag-name')), 'New::Child');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Science::Chemistry'), findsOneWidget);
    final selectedTagChip = tester.widget<InputChip>(
      find.byKey(const Key('note-editor-tag-selected')),
    );
    selectedTagChip.onDeleted!();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('note-editor-tag-New::Child')), findsOneWidget);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(port.savedTags, containsAll(['Science::Chemistry', 'New::Child']));
    expect(port.savedTags, isNot(contains('selected')));
  });

  testWidgets('canceling tag selection and saving unchanged tags keeps them', (
    tester,
  ) async {
    final port = _FakeNoteEditorPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NoteEditorScreen(noteId: Int64(7), port: port),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-tags')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tag-select-selected')));
    await tester.tap(find.text('Cancel').last);
    await tester.pumpAndSettle();
    expect(find.text('selected'), findsOneWidget);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(port.savedTags, ['selected']);
  });

  testWidgets('confirming unchanged hierarchical tags preserves their order', (
    tester,
  ) async {
    final port = _FakeNoteEditorPort()..tags = ['a::z', 'a-b'];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NoteEditorScreen(noteId: Int64(7), port: port),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-tags')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();

    expect(port.savedTags, ['a::z', 'a-b']);
  });

  testWidgets('rejects empty and whitespace-only tag input', (tester) async {
    final port = _FakeNoteEditorPort();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NoteEditorScreen(noteId: Int64(7), port: port),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('note-editor-tags')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add tag'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-tag-name')), '   ');
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a tag name'), findsOneWidget);
    expect(find.text('blank'), findsNothing);
  });

  testWidgets('load and save failures stay recoverable in the editor', (
    tester,
  ) async {
    final port = _FakeNoteEditorPort()..failLoad = true;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NoteEditorScreen(noteId: Int64(7), port: port),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('This note could not be loaded from the active collection.'),
      findsOneWidget,
    );

    port.failLoad = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    port.failSave = true;
    await tester.enterText(find.byKey(const Key('note-field-0')), 'edited');
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(find.text('Changes could not be saved. Try again.'), findsOneWidget);
    expect(find.byKey(const Key('note-field-0')), findsOneWidget);
    port.failSave = false;
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(port.savedFields, ['edited', 'back value']);
  });

  testWidgets(
    'ordinary cancel and system back retain draft until explicit discard',
    (tester) async {
      final port = _FakeNoteEditorPort();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        NoteEditorScreen(noteId: Int64(7), port: port),
                  ),
                ),
                child: const Text('Open editor'),
              ),
            ),
          ),
        ),
      );
      final entry = find.text('Open editor');
      final front = find.byKey(const Key('note-field-0'));
      final discard = find.widgetWithText(FilledButton, 'Discard changes');
      final dialog = find.byType(AlertDialog);
      Future<void> open() async {
        await tester.tap(entry);
        await tester.pumpAndSettle();
      }

      Future<void> stay() async {
        expect(discard, findsOneWidget);
        await tester.tap(
          find.descendant(
            of: dialog,
            matching: find.widgetWithText(TextButton, 'Cancel'),
          ),
        );
        await tester.pumpAndSettle();
        expect(dialog, findsNothing);
      }

      // Clean and exact edit/revert do not need confirmation.
      await open();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(entry, findsOneWidget);
      await open();
      await tester.enterText(front, 'changed');
      await tester.pump();
      await tester.enterText(front, 'front value');
      await tester.pump();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(entry, findsOneWidget);
      expect(dialog, findsNothing);
      // App bar and system back share the same dialog. Cancel keeps input
      // and selection; repeated back dismisses only the dialog, not editor.
      await open();
      await tester.enterText(front, 'discarded text');
      await tester.pump();
      final input = tester.widget<TextField>(front).controller!;
      input.selection = const TextSelection(baseOffset: 2, extentOffset: 5);
      final selected = input.selection;
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      await stay();
      expect(input.text, 'discarded text');
      expect(input.selection, selected);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(discard, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(input.text, 'discarded text');
      await _scrollToEditorSave(tester);
      await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(discard);
      await tester.pumpAndSettle();
      expect(entry, findsOneWidget);
      expect(port.savedFields, isNull);

      // Tags alone are meaningful dirty input. Dialog cancel retains them;
      // confirming discard leaves the actual port untouched.
      await open();
      await tester.tap(find.byKey(const Key('note-editor-tags')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tag-select-Science::Chemistry')));
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await stay();
      expect(
        find.byKey(const Key('note-editor-tag-Science::Chemistry')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(discard);
      await tester.pumpAndSettle();
      expect(entry, findsOneWidget);
      expect(port.savedTags, isNull);
    },
  );

  testWidgets(
    'ordinary stale discard callback cannot pop replacement or covering route',
    (tester) async {
      final old = _FakeNoteEditorPort(), next = _FakeNoteEditorPort();
      final selected = ValueNotifier<NoteEditorPort>(old);
      addTearDown(selected.dispose);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ValueListenableBuilder<NoteEditorPort>(
            valueListenable: selected,
            builder: (_, port, _) =>
                NoteEditorScreen(noteId: Int64(7), port: port),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final front = find.byKey(const Key('note-field-0'));
      await tester.enterText(front, 'old unsaved');
      await tester.pump();
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      final discard = find.widgetWithText(FilledButton, 'Discard changes');
      final oldConfirm = tester.widget<FilledButton>(discard).onPressed!;
      final nav = Navigator.of(tester.element(discard));
      unawaited(
        nav.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Cover')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      oldConfirm();
      await tester.pumpAndSettle();
      expect(find.text('Cover'), findsOneWidget);
      nav.pop();
      await tester.pumpAndSettle();
      expect(discard, findsOneWidget);
      selected.value = next;
      await tester.pumpAndSettle();
      expect(discard, findsNothing);
      await tester.enterText(front, 'replacement unsaved');
      await tester.pump();
      oldConfirm();
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(front).controller!.text,
        'replacement unsaved',
      );
      expect(old.savedFields, isNull);
      expect(next.savedFields, isNull);
    },
  );

  testWidgets('ordinary new-note sticky carry is clean after successful Save', (
    tester,
  ) async {
    final port = _FakeNewNoteEditorPort()..sticky = {0};
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => NoteEditorScreen.newNote(newNotePort: port),
                ),
              ),
              child: const Text('Open add fixture'),
            ),
          ),
        ),
      ),
    );
    final entry = find.text('Open add fixture');
    await tester.tap(entry);
    await tester.pumpAndSettle();
    final front = find.byKey(const Key('note-field-0'));
    await tester.enterText(front, 'sticky carry');
    await tester.enterText(find.byKey(const Key('note-field-1')), 'once');
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(port.addCalls, 1);
    expect(tester.widget<TextField>(front).controller!.text, 'sticky carry');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(entry, findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(port.addCalls, 1);
  });

  testWidgets(
    'ordinary blank duplicate and clean type/deck choices need no discard prompt',
    (tester) async {
      final port = _FakeNewNoteEditorPort();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => NoteEditorScreen.newNote(
                      newNotePort: port,
                      seed: NoteEditorContent(
                        labels: const ['Front', 'Back'],
                        values: const ['', ''],
                      ),
                    ),
                  ),
                ),
                child: const Text('Open blank duplicate'),
              ),
            ),
          ),
        ),
      );
      final entry = find.text('Open blank duplicate');
      await tester.tap(entry);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-editor-select-deck')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('note-editor-deck-9007199254740993')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('note-editor-select-note-type')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cloze').last);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(entry, findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(port.addCalls, 0);
    },
  );

  testWidgets(
    'dirty ordinary editor disables remove/restore and refuses retained management callback',
    (tester) async {
      final port = _GuardedOrdinaryPort();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NoteEditorScreen(noteId: Int64(7), port: port),
        ),
      );
      await tester.pumpAndSettle();
      final manage = find.byKey(const Key('note-editor-manage-types'));
      final retained = tester
          .widget<PopupMenuButton<String>>(manage)
          .onSelected!;
      final front = find.byKey(const Key('note-field-0'));
      await tester.enterText(front, 'unsaved fields');
      await tester.pump();
      final input = tester.widget<TextField>(front).controller!;
      input.selection = const TextSelection(baseOffset: 2, extentOffset: 5);
      await tester.tap(find.byKey(const Key('note-editor-tags')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tag-select-Science::Chemistry')));
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(manage);
      await tester.pumpAndSettle();
      for (final action in ['remove', 'restore']) {
        final item = find.byWidgetPredicate(
          (widget) => widget is PopupMenuItem<String> && widget.value == action,
        );
        expect(tester.widget<PopupMenuItem<String>>(item).enabled, false);
        // Directly retained pre-dirty menu callback also cannot write.
        retained(action);
        await tester.pump();
      }
      expect(port.removeCalls, 0);
      expect(port.restoreCalls, 0);
      expect(port.savedFields, isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(input.text, 'unsaved fields');
      expect(
        input.selection,
        const TextSelection(baseOffset: 2, extentOffset: 5),
      );
      expect(
        find.byKey(const Key('note-editor-tag-Science::Chemistry')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('note-editor-tag-selected')), findsOneWidget);
    },
  );

  testWidgets(
    'stale callback embedding never invokes callback; valid owner callback once',
    (tester) async {
      final port = _GuardedOrdinaryPort();
      var cancelled = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NoteEditorScreen(
            noteId: Int64(7),
            port: port,
            onCancel: () => cancelled++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final front = find.byKey(const Key('note-field-0'));
      final discard = find.widgetWithText(FilledButton, 'Discard changes');
      await tester.enterText(front, 'dirty');
      await tester.pump();
      final owner = port.activeOwner;
      port.activeOwner = Object();
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(discard);
      await tester.pumpAndSettle();
      expect(cancelled, 0);
      expect(port.savedFields, isNull);
      expect(tester.widget<TextField>(front).controller!.text, 'dirty');
      // Restore the actual owner only in this disposable test; a normal
      // current callback remains one explicit operation.
      port.activeOwner = owner;
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      final callback = tester.widget<FilledButton>(discard).onPressed!;
      callback();
      await tester.pumpAndSettle();
      callback();
      await tester.pumpAndSettle();
      expect(cancelled, 1);
      expect(port.savedFields, isNull);
    },
  );

  testWidgets(
    'save response for replaced same-port owner cannot pop old editor',
    (tester) async {
      final port = _GuardedOrdinaryPort()..pendingSave = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        NoteEditorScreen(noteId: Int64(7), port: port),
                  ),
                ),
                child: const Text('Open owner save'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open owner save'));
      await tester.pumpAndSettle();
      final front = find.byKey(const Key('note-field-0'));
      await tester.enterText(front, 'old owner submitted');
      await tester.pump();
      await _scrollToEditorSave(tester);
      await tester.tap(find.byKey(const Key('note-editor-save')));
      await tester.pump();
      port.activeOwner = Object();
      port.pendingSave!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(NoteEditorScreen), findsOneWidget);
      expect(find.text('Open owner save'), findsNothing);
      expect(port.saveAdmissions, 1);
      expect(
        find.text('Changes could not be saved. Try again.'),
        findsOneWidget,
      );
      await tester.enterText(front, 'stale retry must not submit');
      await tester.pump();
      await _scrollToEditorSave(tester);
      await tester.tap(find.byKey(const Key('note-editor-save')));
      await tester.pumpAndSettle();
      expect(port.saveAdmissions, 1);
      expect(port.savedFields, ['old owner submitted', 'back value']);
      expect(
        find.text('Changes could not be saved. Try again.'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Discard changes'));
      await tester.pumpAndSettle();
      expect(find.text('Open owner save'), findsOneWidget);
    },
  );
  testWidgets(
    'stale local discard denied by containing pop scope resets exit permit',
    (tester) async {
      final port = _GuardedOrdinaryPort();
      final allow = ValueNotifier(false);
      addTearDown(allow.dispose);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: FilledButton(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ValueListenableBuilder<bool>(
                      valueListenable: allow,
                      builder: (_, canPop, child) =>
                          PopScope(canPop: canPop, child: child!),
                      child: NoteEditorScreen(noteId: Int64(7), port: port),
                    ),
                  ),
                ),
                child: const Text('Open denied exit'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open denied exit'));
      await tester.pumpAndSettle();
      final front = find.byKey(const Key('note-field-0'));
      final discard = find.widgetWithText(FilledButton, 'Discard changes');
      await tester.enterText(front, 'old local draft');
      await tester.pump();
      port.activeOwner = Object();
      await tester.tap(find.byTooltip('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(discard);
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(front).controller!.text,
        'old local draft',
      );
      expect(find.byType(AlertDialog), findsNothing);
      allow.value = true;
      await tester.pumpAndSettle();
      // If the failed pop left the permit set, Back would silently remove
      // the editor now instead of presenting a fresh explicit confirmation.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(discard, findsOneWidget);
      await tester.tap(discard);
      await tester.pumpAndSettle();
      expect(find.text('Open denied exit'), findsOneWidget);
      expect(port.savedFields, isNull);
    },
  );

  testWidgets('acknowledged same-port save rechecks owner before pop frame', (
    tester,
  ) async {
    final port = _GuardedOrdinaryPort()..pendingSave = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      NoteEditorScreen(noteId: Int64(7), port: port),
                ),
              ),
              child: const Text('Open frame save'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open frame save'));
    await tester.pumpAndSettle();
    final front = find.byKey(const Key('note-field-0'));
    await tester.enterText(front, 'acknowledged old owner');
    await tester.pump();
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pump();
    port.pendingSave!.complete();
    // Deliver the acknowledged save and first rebuild; post-frame pop
    // waits for its own permit frame.
    await tester.pump();
    expect(port.savedFields, ['acknowledged old owner', 'back value']);
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    port.activeOwner = Object();
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Discard changes'));
    await tester.pumpAndSettle();
    expect(find.text('Open frame save'), findsOneWidget);
  });
  testWidgets('locks field values while an asynchronous save is pending', (
    tester,
  ) async {
    final port = _FakeNoteEditorPort()..pendingSave = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      NoteEditorScreen(noteId: Int64(7), port: port),
                ),
              ),
              child: const Text('Open editor'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('note-field-0')), 'submitted');
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pump();

    expect(
      tester.widget<TextField>(find.byKey(const Key('note-field-0'))).enabled,
      isFalse,
    );
    expect(find.text('Saving…'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(NoteEditorScreen), findsOneWidget);

    port.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(port.savedFields, ['submitted', 'back value']);
    expect(find.text('Open editor'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });
  testWidgets('ordinary acknowledged save cannot pop a covering route', (
    tester,
  ) async {
    final port = _FakeNoteEditorPort()..pendingSave = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: FilledButton(
              onPressed: () => Navigator.push<void>(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      NoteEditorScreen(noteId: Int64(7), port: port),
                ),
              ),
              child: const Text('Open save fixture'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open save fixture'));
    await tester.pumpAndSettle();
    final front = find.byKey(const Key('note-field-0'));
    await tester.enterText(front, 'committed under cover');
    await tester.pump();
    await _scrollToEditorSave(tester);
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pump();
    final navigator = Navigator.of(
      tester.element(find.byType(NoteEditorScreen)),
    );
    unawaited(
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Save cover')),
        ),
      ),
    );
    await tester.pump();
    port.pendingSave!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Save cover'), findsOneWidget);
    expect(port.savedFields, ['committed under cover', 'back value']);
    navigator.pop();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Open save fixture'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

}

final _copyRouteField = find.byKey(const Key('note-type-copy-name'));
final _copyRouteSubmit = find.byKey(const Key('note-type-copy-submit'));

Widget _copyRouteApp(
  GlobalKey<NavigatorState> navigator,
  _CopyRoutePort port,
) => MaterialApp(
  navigatorKey: navigator,
  locale: const Locale('en'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: NoteEditorScreen(noteId: Int64(7), port: port),
);

Future<void> _openCopyRoute(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('note-editor-manage-types')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('note-editor-copy-note-type')));
  await tester.pumpAndSettle();
  expect(_copyRouteField, findsOneWidget);
}

void _coverCopyRoute(GlobalKey<NavigatorState> navigator) {
  unawaited(
    navigator.currentState!.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Unrelated route')),
      ),
    ),
  );
}

final class _CopyRoutePort extends _FakeMediaNoteEditorPort
    implements CoreNoteTypeCopyPort {
  _CopyRoutePort({this.beforeAdd});

  final Future<void>? beforeAdd;
  final owner = Object();
  final receipt = Completer<List<NewNoteEditorNoteType>>();
  final noteTypes = [NewNoteEditorNoteType(id: Int64.ONE, name: 'Original')];
  int addCalls = 0;

  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) async => NoteEditorContent(
    labels: const ['Front', 'Back'],
    values: const ['front value', 'back value'],
    noteTypes: noteTypes,
    notetypeId: Int64.ONE,
    owner: owner,
  );

  @override
  bool canCopyCoreNoteType(Object? value) => identical(value, owner);

  @override
  Future<CoreNoteTypeCopyTarget> prepareCoreNoteTypeCopy({
    required Object? owner,
    required Int64 sourceId,
    required bool Function() isCurrentEditor,
  }) async => (
    sourceName: 'Original',
    save: (_) async {
      final gate = beforeAdd;
      if (gate != null) await gate;
      if (!isCurrentEditor()) {
        throw const CoreNoteTypeCopyException(CoreNoteTypeCopyError.changed);
      }
      addCalls++;
      return receipt.future;
    },
  );
}

final class _FakeMediaNoteEditorPort
    implements NoteEditorPort, NoteEditorMediaPort, NoteTypeManagementPort {
  _FakeMediaNoteEditorPort({this.imageOcclusion = false});

  final bool imageOcclusion;
  int addImageCalls = 0;
  PickedNoteImage? lastImage;

  @override
  bool get canInsertImages => true;

  @override
  bool get canManageNoteTypes => true;

  @override
  Future<String> addImage(
    PickedNoteImage image, {
    bool retainForImageOcclusion = false,
  }) async {
    addImageCalls++;
    lastImage = image;
    return image.name;
  }

  @override
  void discardImage(String filename) {}

  @override
  Future<void> addStockNoteType({required bool cloze}) async {}

  @override
  Future<void> addImageOcclusionNoteType() async {}

  @override
  Future<List<NewNoteEditorNoteType>> loadNoteTypes() async => [
    NewNoteEditorNoteType(id: Int64(1), name: 'Image Occlusion'),
  ];

  @override
  Future<void> removeNoteType(Int64 notetypeId) async {}

  @override
  Future<void> restoreNoteType(Int64 notetypeId) async {}

  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) async => NoteEditorContent(
    labels: imageOcclusion
        ? const ['Occlusions', 'Image']
        : const ['Front', 'Back'],
    values: imageOcclusion
        ? const ['mask-data', '<img src="old.png">']
        : const ['front value', 'back value'],
    isImageOcclusion: imageOcclusion,
    imageFieldIndex: imageOcclusion ? 1 : null,
    noteTypes: [NewNoteEditorNoteType(id: Int64(1), name: 'Image Occlusion')],
  );

  @override
  Future<void> saveNote(
    Int64 noteId,
    List<String> fields,
    List<String> tags,
  ) async {}
}

final class _FakeNoteEditorImagePicker implements NoteEditorImagePicker {
  _FakeNoteEditorImagePicker([this.image]);

  final PickedNoteImage? image;

  @override
  Future<PickedNoteImage?> pickImage() async => image;
}

final class _FakeNoteEditorPort implements NoteEditorPort {
  _FakeNoteEditorPort({this.cloze = false, this.imageOcclusion = false});

  final bool cloze;
  final bool imageOcclusion;
  List<Locale?>? fieldInputLocales;
  bool failLoad = false;
  bool failSave = false;
  Completer<void>? pendingSave;
  int saveAdmissions = 0;
  Int64? savedNoteId;
  List<String>? savedFields;
  List<String>? savedTags;
  List<String> tags = ['selected'];

  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) async {
    if (failLoad) throw StateError('unavailable');
    return NoteEditorContent(
      labels: const ['Front', 'Back'],
      values: const ['front value', 'back value'],
      fieldInputLocales: fieldInputLocales,
      isCloze: cloze,
      isImageOcclusion: imageOcclusion,
      imageFieldIndex: imageOcclusion ? 1 : null,
      tags: tags,
      availableTags: const [
        'selected',
        'Science::Chemistry',
        'Science::Biology',
        'I',
      ],
    );
  }

  @override
  Future<void> saveNote(
    Int64 noteId,
    List<String> fields,
    List<String> tags,
  ) async {
    saveAdmissions++;
    if (failSave) throw StateError('write failed');
    await pendingSave?.future;
    savedNoteId = noteId;
    savedFields = fields;
    savedTags = tags;
  }
}

final class _GuardedOrdinaryPort extends _FakeNoteEditorPort
    implements MaskOwnerGuard, NoteTypeManagementPort {
  Object activeOwner = Object();
  int removeCalls = 0, restoreCalls = 0;
  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) async {
    final source = await super.loadNote(noteId);
    return NoteEditorContent(
      owner: activeOwner,
      labels: source.labels,
      values: source.values,
      tags: source.tags,
      availableTags: source.availableTags,
      notetypeId: Int64(12),
      noteTypes: [NewNoteEditorNoteType(id: Int64(12), name: 'Basic')],
    );
  }

  @override
  void checkMaskOwner(Object? owner) {
    if (!identical(owner, activeOwner)) throw StateError('Stale draft owner');
  }

  @override
  Future<void> discardUnusedMask(
    Object? owner,
    String name,
    PickedNoteImage image,
  ) async => throw StateError('Unexpected mask cleanup');
  @override
  bool get canManageNoteTypes => true;
  @override
  Future<List<NewNoteEditorNoteType>> loadNoteTypes() async => [
    NewNoteEditorNoteType(id: Int64(12), name: 'Basic'),
  ];
  @override
  Future<void> addStockNoteType({required bool cloze}) async {}
  @override
  Future<void> addImageOcclusionNoteType() async {}
  @override
  Future<void> removeNoteType(Int64 id) async {
    removeCalls++;
  }

  @override
  Future<void> restoreNoteType(Int64 id) async {
    restoreCalls++;
  }
}
final class _FakeNewNoteEditorPort
    implements NewNoteEditorPort, CardTemplateEditorPort {
  final _FakeNoteEditorPort _existing = _FakeNoteEditorPort();
  List<Locale?>? basicInputLocales;
  Set<int> sticky = {};
  NewNoteDuplicateCheck? duplicateCheck;
  Object owner = Object();
  bool failDraft = false;
  int loadedDrafts = 0;
  int validationCalls = 0;
  int addCalls = 0;
  bool failTypeChange = false;
  bool failAdd = false;
  bool failDeckLoad = false;
  bool failAddAfterCommit = false;
  bool markImageOcclusionPendingAfterCommit = false;
  int deckLoadCalls = 0;
  List<NewNoteEditorDeck> deckCatalog = [
    NewNoteEditorDeck(id: Int64(34), name: 'Default'),
    NewNoteEditorDeck(
      id: Int64.parseInt('9007199254740993'),
      name: 'Course::Unit',
    ),
  ];
  Completer<int>? pendingAdd;
  NoteFieldsCheckResult validation = const NoteFieldsCheckSuccess();
  Int64? lastNotetypeId;
  Int64? lastDeckId;
  Int64? lastSavedDeckId;
  List<String>? lastFields;
  List<String>? lastTags;
  Int64? loadedTemplateNotetypeId;

  @override
  bool get canSave => false;

  @override
  String? get saveUnavailableMessage =>
      'Saving templates is unavailable for this collection.';

  @override
  Future<CardTemplateEditorDocument> loadNotetypeTemplates(
    Int64 notetypeId,
  ) async {
    loadedTemplateNotetypeId = notetypeId;
    return CardTemplateEditorDocument(
      notetypeId: notetypeId,
      notetypeName: 'Basic',
      styling: '.card { color: black; }',
      templates: const [
        CardTemplateEditorTemplate(
          name: 'Card 1',
          question: '{{Front}}',
          answer: '{{FrontSide}}<hr>{{Back}}',
        ),
      ],
    );
  }

  @override
  Future<void> saveNotetypeTemplates(CardTemplateEditorDocument edited) =>
      Future.error(UnsupportedError('Saving templates is unavailable.'));

  @override
  Future<CardTemplateEditorPreview> previewNotetypeTemplate(
    CardTemplateEditorDocument edited,
    int templateIndex,
  ) => Future.error(UnsupportedError('Card preview is unavailable.'));

  @override
  Future<void> restoreNotetypeToStock(Int64 notetypeId) =>
      Future.error(UnsupportedError('Stock restoration is unavailable.'));

  @override
  Future<NewNoteEditorDraft> loadNewNote() async {
    if (failDraft) throw StateError("draft unavailable");
    loadedDrafts++;
    lastNotetypeId = Int64(12);
    lastDeckId = Int64(34);
    return NewNoteEditorDraft(
      owner: owner,
      stickyFields: sticky,
      duplicateCheck: duplicateCheck,
      notetypeId: lastNotetypeId!,
      deckId: lastDeckId!,
      deckName: 'Default',
      noteTypes: [
        NewNoteEditorNoteType(id: Int64(12), name: 'Basic'),
        NewNoteEditorNoteType(
          id: Int64.parseInt('9007199254740993'),
          name: 'Cloze',
        ),
      ],
      note: models.Note(notetypeId: lastNotetypeId!, fields: const ['', '']),
      content: NoteEditorContent(
        labels: const ['Front', 'Back'],
        values: const ['', ''],
        fieldInputLocales: basicInputLocales,
        duplicateProvenance: duplicateCheck?.provenance,
        availableTags: const ['selected', 'Science::Chemistry'],
      ),
    );
  }

  @override
  Future<NewNoteEditorDraft> changeNewNoteType({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
  }) async {
    if (failTypeChange) throw StateError('type change failed');
    lastNotetypeId = notetypeId;
    final labels = notetypeId == Int64.parseInt('9007199254740993')
        ? const ['Text']
        : const ['Front', 'Back'];
    final nextFields = List<String>.of(fields.take(labels.length));
    while (nextFields.length < labels.length) {
      nextFields.add('');
    }
    final note = models.Note(
      notetypeId: notetypeId,
      fields: nextFields,
      tags: tags,
    );
    return NewNoteEditorDraft(
      notetypeId: notetypeId,
      deckId: draft.deckId,
      deckName: draft.deckName,
      note: note,
      noteTypes: draft.noteTypes,
      content: NoteEditorContent(
        labels: labels,
        values: nextFields,
        fieldInputLocales: labels.length == 2 ? basicInputLocales : null,
        isCloze: notetypeId == Int64.parseInt('9007199254740993'),
        tags: tags,
        availableTags: const ['selected', 'Science::Chemistry'],
      ),
    );
  }

  @override
  Future<List<NewNoteEditorDeck>> loadSelectableDecks() async {
    deckLoadCalls++;
    if (failDeckLoad) throw StateError('deck catalog unavailable');
    return deckCatalog;
  }

  @override
  Future<NoteFieldsCheckResult> validateNewNote(
    Int64 notetypeId,
    List<String> fields,
  ) async {
    validationCalls++;
    return validation;
  }

  @override
  Future<int> saveNewNote({
    required NewNoteEditorDraft draft,
    required List<String> fields,
    required List<String> tags,
  }) async {
    addCalls++;
    lastSavedDeckId = draft.deckId;
    if (failAddAfterCommit) {
      draft.note!.id = Int64(456);
      if (markImageOcclusionPendingAfterCommit) {
        draft.pendingImageOcclusionCreation = PendingImageOcclusionCreation(
          filename: 'image.png',
          tag: 'anki_editor_test',
          notetypeId: draft.notetypeId,
          fields: fields,
          tags: tags,
        );
      }
      throw StateError('driver flush failed after commit');
    }
    if (failAdd) throw StateError('write failed');
    lastFields = fields;
    lastTags = tags;
    return pendingAdd?.future ?? 2;
  }

  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) =>
      _existing.loadNote(noteId);

  @override
  Future<void> saveNote(Int64 noteId, List<String> fields, List<String> tags) =>
      _existing.saveNote(noteId, fields, tags);
}

/// Controlled management port using the existing new/existing note test
/// harness. Each restore supplies a new metadata response through loadNote.
final class _DuplicateManagementPort extends _FakeNewNoteEditorPort
    implements NoteTypeManagementPort {
  int added = 0;
  @override
  bool get canManageNoteTypes => true;
  @override
  Future<List<NewNoteEditorNoteType>> loadNoteTypes() async => [
    NewNoteEditorNoteType(id: Int64(12), name: 'Basic'),
    if (added != 0) NewNoteEditorNoteType(id: Int64(13), name: 'Another type'),
  ];
  @override
  Future<void> addStockNoteType({required bool cloze}) async {
    expect(cloze, isFalse);
    added++;
  }

  @override
  Future<void> addImageOcclusionNoteType() =>
      Future.error(UnsupportedError('Unexpected add'));
  @override
  Future<void> removeNoteType(Int64 id) =>
      Future.error(UnsupportedError('Unexpected remove'));
  @override
  Future<void> restoreNoteType(Int64 id) =>
      Future.error(UnsupportedError('Unexpected restore'));
}

final class _LocaleManagementNoteEditorPort extends _FakeNewNoteEditorPort
    implements NoteTypeManagementPort {
  int restoreCalls = 0;
  int saveCalls = 0;

  @override
  bool get canManageNoteTypes => true;

  @override
  Future<List<NewNoteEditorNoteType>> loadNoteTypes() async => [
    NewNoteEditorNoteType(id: Int64(12), name: 'Basic'),
  ];

  @override
  Future<void> addStockNoteType({required bool cloze}) =>
      Future.error(UnsupportedError('Unexpected add'));

  @override
  Future<void> addImageOcclusionNoteType() =>
      Future.error(UnsupportedError('Unexpected add'));

  @override
  Future<void> removeNoteType(Int64 notetypeId) =>
      Future.error(UnsupportedError('Unexpected remove'));

  @override
  Future<void> restoreNoteType(Int64 notetypeId) async {
    expect(notetypeId, Int64(12));
    restoreCalls++;
    _existing.fieldInputLocales = restoreCalls == 1
        ? null
        : const [Locale('fr', 'FR'), null];
  }

  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) async {
    final source = await super.loadNote(noteId);
    return NoteEditorContent(
      notetypeId: Int64(12),
      labels: source.labels,
      values: source.values,
      fieldInputLocales: source.fieldInputLocales,
      tags: source.tags,
      availableTags: source.availableTags,
      noteTypes: await loadNoteTypes(),
    );
  }

  @override
  Future<void> saveNote(Int64 noteId, List<String> fields, List<String> tags) {
    saveCalls++;
    return super.saveNote(noteId, fields, tags);
  }
}

final class _LocaleTemplateRestorePort extends _FakeNewNoteEditorPort
    implements DraftFieldInputLocalePort {
  bool changesHints = false;
  List<Locale?>? nextHints;
  bool failRestore = false;
  bool failRefresh = false;
  int restoreCalls = 0;
  int refreshCalls = 0;
  NewNoteEditorDraft? draftBeforeTypeChange;
  List<String>? fieldsBeforeTypeChange;
  List<String>? tagsBeforeTypeChange;
  Completer<List<Locale?>?>? refreshGate;

  @override
  bool get canSave => true;

  @override
  String? get saveUnavailableMessage => null;

  @override
  Future<CardTemplateEditorDocument> loadNotetypeTemplates(
    Int64 notetypeId,
  ) async =>
      (await super.loadNotetypeTemplates(notetypeId))
          .copyWith(canRestoreStock: true);

  @override
  Future<void> restoreNotetypeToStock(Int64 notetypeId) async {
    expect(notetypeId, Int64(12));
    restoreCalls++;
    if (failRestore) throw StateError('restore failed');
    if (changesHints) basicInputLocales = nextHints;
  }

  @override
  Future<List<Locale?>?> refreshDraftFieldInputLocales(
    NewNoteEditorDraft draft,
  ) async {
    expect(draft.owner, same(owner));
    expect(draft.notetypeId, Int64(12));
    refreshCalls++;
    if (failRefresh) throw StateError('metadata unavailable');
    final gate = refreshGate;
    return gate == null ? basicInputLocales : await gate.future;
  }

  @override
  Future<NewNoteEditorDraft> changeNewNoteType({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
  }) {
    draftBeforeTypeChange = draft;
    fieldsBeforeTypeChange = List.of(fields);
    tagsBeforeTypeChange = List.of(tags);
    return super.changeNewNoteType(
      draft: draft,
      notetypeId: notetypeId,
      fields: fields,
      tags: tags,
    );
  }
}

final class _GuardedValidationPort extends _FakeNewNoteEditorPort
    implements MaskOwnerGuard {
  final pendingValidation = Completer<NoteFieldsCheckResult>();

  @override
  void checkMaskOwner(Object? expected) {
    if (!identical(expected, owner)) throw StateError('Stale draft owner');
  }

  @override
  Future<void> discardUnusedMask(
    Object? owner,
    String name,
    PickedNoteImage image,
  ) async => throw StateError('Unexpected mask cleanup');

  @override
  Future<NoteFieldsCheckResult> validateNewNote(
    Int64 notetypeId,
    List<String> fields,
  ) {
    validationCalls++;
    return pendingValidation.future;
  }
}

final class _PendingCardTemplateEditorPort implements CardTemplateEditorPort {
  final Completer<CardTemplateEditorDocument> _load = Completer();

  @override
  bool get canSave => false;

  @override
  String? get saveUnavailableMessage => null;

  @override
  Future<CardTemplateEditorDocument> loadNotetypeTemplates(Int64 notetypeId) =>
      _load.future;

  @override
  Future<void> saveNotetypeTemplates(CardTemplateEditorDocument edited) async {}

  @override
  Future<CardTemplateEditorPreview> previewNotetypeTemplate(
    CardTemplateEditorDocument edited,
    int templateIndex,
  ) => Future.error(UnsupportedError('Card preview is unavailable.'));

  @override
  Future<void> restoreNotetypeToStock(Int64 notetypeId) =>
      Future.error(UnsupportedError('Stock restoration is unavailable.'));
}

Future<void> _scrollToEditorSave(WidgetTester tester) async {
  final save = find.byKey(const Key('note-editor-save'));
  if (save.evaluate().isNotEmpty) {
    await tester.ensureVisible(save);
    return;
  }
  await tester.scrollUntilVisible(
    save,
    250,
    scrollable: find.byType(Scrollable).first,
  );
}

final class _NewMediaPort extends _FakeNewNoteEditorPort implements NoteEditorMediaPort {
  @override
  bool get canInsertImages => true;
  @override
  Future<String> addImage(PickedNoteImage image, {bool retainForImageOcclusion = false}) async =>
      'stored.png';
  @override
  void discardImage(String filename) {}
}
