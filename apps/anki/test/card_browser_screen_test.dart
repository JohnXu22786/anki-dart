/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:ui' show PointerDeviceKind, Tristate, SemanticsAction;

import 'package:anki_app/card_browser_screen.dart';
import 'package:anki_app/card_browser_preview.dart';
import 'package:anki_app/card_browser_preview_screen.dart';
import 'package:anki_app/card_info_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  for (final locale in const [Locale('zh'), Locale('ar')]) {
    testWidgets('large text narrow controls and Escape in $locale', (
      tester,
    ) async {
      const size = Size(320, 640);
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = _Controller(_sample());
      await tester.pumpWidget(
        _app(
          controller,
          size,
          locale: locale,
          textScaler: const TextScaler.linear(2),
        ),
      );
      await tester.pumpAndSettle();
      final label = locale.languageCode == 'ar' ? 'تحديد كل النتائج' : '全选所有结果';
      final menu = find.byKey(const ValueKey('browser-select-all-menu'));
      expect(
        Directionality.of(tester.element(menu)),
        locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      await tester.ensureVisible(menu);
      await tester.pumpAndSettle();
      expect(find.byTooltip(label), findsOneWidget);
      expect(
        tester
            .getSemantics(
              find.descendant(of: menu, matching: find.byType(IconButton)),
            )
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      await tester.tap(menu);
      await tester.pumpAndSettle();
      final item = find.byKey(const ValueKey('browser-select-all'));
      expect(item, findsOneWidget);
      expect(MediaQuery.textScalerOf(tester.element(item)).scale(10), 20);
      expect(find.text(label), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(Focus.of(tester.element(find.text(label))).hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(item, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('select all selects every row in the loaded result set', (
    tester,
  ) async {
    final controller = _Controller(_sample());
    await tester.binding.setSurfaceSize(const Size(320, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(controller, const Size(320, 800)));
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const ValueKey('browser-select-all-menu')),
    );
    await tester.tap(find.byKey(const ValueKey('browser-select-all-menu')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('browser-select-all')),
    );
    await tester.tap(find.byKey(const ValueKey('browser-select-all')));
    await tester.pumpAndSettle();

    expect(controller.selectedRows, [
      const BrowserRowId(41),
      const BrowserRowId(42),
    ]);
    expect(find.byKey(const ValueKey('browser-edit')), findsOneWidget);
  });

  testWidgets('Ctrl+A selects results before and after search submit', (
    tester,
  ) async {
    final controller = _Controller(_sample());
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(controller.selectedRows.length, 2);

    controller.selectedRows.clear();
    final search = find.byKey(const ValueKey('browser-search'));
    await tester.tap(search);
    await tester.enterText(search, 'answer');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(controller.selectedRows.length, 2);
  });

  testWidgets('refreshing results blocks sort and select-all shortcuts', (
    tester,
  ) async {
    final controller = _Controller(_sample())
      ..searchCompleter = Completer<CardBrowserSnapshot>();
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('browser-search')),
      'next',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
    expect(controller.selectedRows, isEmpty);
    expect(
      tester
          .widget<PopupMenuButton<BrowserSortType>>(
            find.byKey(const ValueKey('browser-sort-menu')),
          )
          .enabled,
      isFalse,
    );
    expect(
      tester
          .widget<PopupMenuButton<String>>(
            find.byKey(const ValueKey('browser-select-all-menu')),
          )
          .enabled,
      isFalse,
    );

    controller.searchCompleter!.complete(_sample());
    await tester.pumpAndSettle();
  });

  testWidgets('refreshing results ignores long-press selection of stale rows', (
    tester,
  ) async {
    final controller = _Controller(_sample())
      ..searchCompleter = Completer<CardBrowserSnapshot>();
    await tester.pumpWidget(_app(controller, const Size(800, 800)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('browser-search')),
      'next',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();

    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pump();
    expect(controller.selectedRows, isEmpty);

    controller.searchCompleter!.complete(_sample());
    await tester.pumpAndSettle();
    expect(controller.selectedRows, isEmpty);
  });

  testWidgets('failed mode change restores select-all for retained results', (
    tester,
  ) async {
    final controller = _UndoModeController(_sample());
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-mode-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('browser-search-progress')), findsNothing);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(controller.selectedRows.length, 2);
  });

  testWidgets('browser search submits on Enter and skips IME composition', (
    tester,
  ) async {
    final controller = _Controller(_sample());
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('browser-search'));
    await tester.tap(search);
    await tester.enterText(search, 'answer');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(controller.queries, ['answer']);

    controller.queries.clear();
    await tester.showKeyboard(search);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: '拼',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      ),
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(controller.queries, isEmpty);
  });

  testWidgets('relativeCardBrowserFontSize scales Browser text', (
    tester,
  ) async {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
    await SharedPreferencesAsync().setInt('relativeCardBrowserFontSize', 150);

    await tester.pumpWidget(_app(_Controller(_sample()), const Size(400, 800)));
    await tester.pumpAndSettle();

    final rowScale = tester.widget<MediaQuery>(
      find.byKey(const ValueKey('card-browser-font-scale-41')),
    );
    expect(rowScale.data.textScaler.scale(10), 15);
    final searchScale = MediaQuery.of(
      tester.element(find.byKey(const ValueKey('browser-search'))),
    );
    expect(searchScale.textScaler.scale(10), 10);
  });

  testWidgets(
    'Card Browser controls remain available at large text and long deck names',
    (tester) async {
      for (final size in [
        const Size(320, 568),
        const Size(568, 320),
        const Size(768, 768),
        const Size(1280, 900),
      ]) {
        await tester.binding.setSurfaceSize(size);
        final controller = _DeckSelectionController(
          _sample(),
          selectedDeckName: 'Long selected deck name '.padRight(160, 'x'),
        );
        await tester.pumpWidget(
          _app(controller, size, textScaler: const TextScaler.linear(2)),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('browser-search')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('browser-manage-columns')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('browser-row-41')), findsOneWidget);
        await tester.ensureVisible(
          find.byKey(const ValueKey('browser-row-41')),
        );
        await tester.ensureVisible(
          find.byKey(const ValueKey('browser-selected-deck')),
        );
        expect(
          find.byKey(
            ValueKey(
              size.width < 700
                  ? 'browser-layout-narrow'
                  : 'browser-layout-wide',
            ),
          ),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets('opens Card Info for one selected card with the exact ID', (
    tester,
  ) async {
    final cardId = BigInt.parse('1234567890123456789');
    final snapshot = CardBrowserSnapshot(
      columns: _sample().columns,
      rows: [
        CardBrowserRow(
          id: BrowserRowId.bigInt(cardId),
          cells: {'noteTags': 'biology', 'question': 'What is a cell?'},
        ),
      ],
    );
    final controller = _CardInfoController(snapshot);
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.longPress(find.byKey(ValueKey('browser-row-$cardId')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('browser-card-info')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('browser-card-info')));
    await tester.pumpAndSettle();

    expect(controller.requestedCardIds, [cardId]);
    expect(find.text('Card not found'), findsOneWidget);
  });

  testWidgets('browser column controls expose localized accessible names', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(_app(_Controller(_sample()), const Size(400, 800)));
    await tester.pumpAndSettle();

    final manageColumns = find.byKey(const ValueKey('browser-manage-columns'));
    expect(
      tester.getSemantics(manageColumns).label,
      strings.browserManageColumns,
    );
    await tester.tap(manageColumns);
    await tester.pumpAndSettle();
    expect(find.text(strings.browserManageColumns), findsOneWidget);
    expect(find.text(strings.cancel), findsOneWidget);
    expect(find.text(strings.browserApply), findsOneWidget);
    expect(find.byTooltip(strings.browserMoveColumnUp), findsWidgets);
    expect(find.byTooltip(strings.browserMoveColumnDown), findsWidgets);

    await tester.tap(find.text(strings.cancel));
    await tester.pumpAndSettle();
    final advancedSearch = find.byKey(
      const ValueKey('browser-advanced-search'),
    );
    expect(
      tester.getSemantics(advancedSearch).label,
      strings.browserAdvancedFieldSearch,
    );
    await tester.tap(advancedSearch);
    await tester.pumpAndSettle();
    expect(find.text(strings.browserAdvancedFieldSearch), findsWidgets);

    await tester.tap(find.text(strings.cancel));
    await tester.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('row column-options action has a localized screen-reader name', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final semantics = tester.ensureSemantics();
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(_app(_Controller(_sample()), const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    final rowColumnOptions = find.byKey(
      const ValueKey('browser-column-options-noteTags'),
    );
    expect(
      tester.getSemantics(rowColumnOptions.first).label,
      strings.browserColumnOptionsForColumn('Tags'),
    );
    semantics.dispose();
  });

  testWidgets('selected rows expose localized mark and flag actions', (
    tester,
  ) async {
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    final controller = _Controller(_sample());
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.browserBulkActions));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('browser-bulk-mark')), findsOneWidget);
    expect(find.byKey(const ValueKey('browser-bulk-flag')), findsOneWidget);
    expect(find.text(strings.browserPreviewMark), findsOneWidget);
    expect(find.text(strings.browserPreviewFlag), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('browser-bulk-mark')));
    await tester.pumpAndSettle();
    expect(controller.markedRows, [
      <BrowserRowId>[BrowserRowId(41)],
    ]);

    await tester.tap(find.byTooltip(strings.browserBulkActions));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-flag')));
    await tester.pumpAndSettle();
    expect(find.text(strings.browserPreviewFlagNone), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('browser-bulk-flag-7')));
    await tester.pumpAndSettle();
    expect(controller.flaggedRows, [(BrowserRowId(41), PreviewerFlag.purple)]);
  });

  testWidgets('bulk mark errors use the Card Browser action feedback', (
    tester,
  ) async {
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    final controller = _Controller(_sample())
      ..bulkMarkError = StateError('stale');
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(strings.browserBulkActions));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-mark')));
    await tester.pumpAndSettle();

    expect(find.text(strings.browserActionFailed), findsOneWidget);
  });

  testWidgets('advanced field search inserts a selected field query', (
    tester,
  ) async {
    final controller = _Controller(_sample());
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-advanced-search')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('browser-advanced-insert')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('browser-advanced-field-text')),
      'cell',
    );
    await tester.tap(find.byKey(const ValueKey('browser-advanced-insert')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('browser-search')))
          .controller!
          .text,
      'Front:*cell*',
    );
    expect(controller.queries, isEmpty);
  });

  testWidgets('advanced field option changes discard hidden text', (
    tester,
  ) async {
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(_app(_Controller(_sample()), const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-advanced-search')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('browser-advanced-field-text')),
      'cell',
    );
    await tester.tap(find.byKey(const ValueKey('browser-advanced-option')));
    await tester.pumpAndSettle();
    expect(find.text(strings.browserAdvancedSearchNamedField), findsWidgets);
    expect(find.text(strings.browserAdvancedSearchExactField), findsWidgets);
    expect(find.text(strings.browserAdvancedSearchEmptyField), findsWidgets);
    expect(find.text(strings.browserAdvancedSearchNonEmptyField), findsWidgets);
    expect(
      find.text(strings.browserAdvancedSearchEitherEmptyField),
      findsWidgets,
    );
    await tester.tap(
      find.byKey(const ValueKey('browser-advanced-option-field_empty')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-advanced-option')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('browser-advanced-option-field')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-advanced-insert')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('browser-search')))
          .controller!
          .text,
      'Front:**',
    );
  });

  testWidgets('advanced field chooser ignores a replaced controller', (
    tester,
  ) async {
    const size = Size(400, 800);
    await tester.pumpWidget(_app(_Controller(_sample()), size));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-advanced-search')));
    await tester.pumpAndSettle();

    final currentController = _Controller(_sample());
    await tester.pumpWidget(_app(currentController, size));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-advanced-insert')));
    await tester.pumpAndSettle();

    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('browser-search')))
          .controller!
          .text,
      isEmpty,
    );
    expect(currentController.queries, isEmpty);
  });

  testWidgets('browser deck selector carries exact launch and selection IDs', (
    tester,
  ) async {
    final wideId = Int64.parseInt('9007199254740995');
    final controller = _DeckSelectionController(_sample());
    await tester.pumpWidget(
      _app(controller, const Size(400, 800), launchDeckId: wideId),
    );
    await tester.pumpAndSettle();

    expect(controller.launchDeckId, wideId);
    expect(controller.selectedDeckId, wideId);
    await tester.tap(find.byKey(const ValueKey('browser-selected-deck')));
    await tester.pumpAndSettle();
    expect(find.text('All decks'), findsOneWidget);
    expect(find.byKey(ValueKey('browser-deck-$wideId')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('browser-deck-all')));
    await tester.pumpAndSettle();
    expect(controller.selectionCalls, [null]);
    await tester.tap(find.byKey(const ValueKey('browser-selected-deck')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('browser-deck-$wideId')));
    await tester.pumpAndSettle();

    expect(controller.selectedDeckId, wideId);
    expect(controller.selectionCalls, [null, wideId]);
    await tester.tap(find.byKey(const ValueKey('browser-search-filters')));
    await tester.pumpAndSettle();
    expect(find.byKey(ValueKey('browser-filter-deck-$wideId')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('browser-filter-apply')));
    await tester.pumpAndSettle();
    expect(
      controller.submittedRequests.last.filters.decks.single.id,
      BigInt.parse(wideId.toString()),
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('browser-heading-question')),
    );
    await tester.tap(find.byKey(const ValueKey('browser-heading-question')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove column'));
    await tester.pumpAndSettle();
    expect(controller.initializeCalls, 1);
    expect(controller.selectedDeckId, wideId);
  });

  testWidgets('note-update undo appears after saving and restores the edit', (
    tester,
  ) async {
    final controller = _EditorController(_sample());
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsNothing,
    );
    await tester.tap(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('note-field-0')),
      'edited',
    );
    await tester.tap(find.byKey(const ValueKey('note-editor-save')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsOneWidget,
    );
    expect(find.byTooltip('Undo note edit'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-note-update-undo')));
    await tester.pumpAndSettle();
    expect(controller.undoCalls, 1);
    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsNothing,
    );
  });

  testWidgets('note-update undo is disabled while replay is pending', (
    tester,
  ) async {
    final controller = _EditorController(_sample())..canUndo = true;
    controller.pendingUndo = Completer<void>();
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-note-update-undo')));
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
    );
    await tester.pumpAndSettle();
    final item = tester.widget<PopupMenuItem<String>>(
      find.byKey(const ValueKey('browser-note-update-undo')),
    );
    expect(item.enabled, isFalse);
    await tester.tap(find.byKey(const ValueKey('browser-note-update-undo')));
    expect(controller.undoCalls, 1);

    controller.pendingUndo!.complete();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsNothing,
    );
  });

  testWidgets('undo menu refreshes availability when opened', (tester) async {
    final controller = _EditorController(_sample())..canUndo = true;
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    controller.canUndo = false;
    await tester.tap(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
    );
    await tester.pumpAndSettle();

    final item = tester.widget<PopupMenuItem<String>>(
      find.byKey(const ValueKey('browser-note-update-undo')),
    );
    expect(item.enabled, isFalse);
    expect(controller.undoCalls, 0);
    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsNothing,
    );
  });

  testWidgets('closed collection during undo reports a browser error', (
    tester,
  ) async {
    final controller = _EditorController(_sample())..canUndo = true;
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.tap(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
    );
    await tester.pumpAndSettle();
    controller.collectionClosed = true;
    await tester.tap(find.byKey(const ValueKey('browser-note-update-undo')));
    await tester.pumpAndSettle();

    expect(controller.undoCalls, 0);
    expect(
      find.text('The browser action could not be completed'),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsNothing,
    );
  });

  testWidgets('successful sort refreshes invalidated undo availability', (
    tester,
  ) async {
    final controller = _EditorController(_sample())
      ..canUndo = true
      ..invalidateUndoOnSort = true;
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('browser-sort-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tags').last);
    await tester.pumpAndSettle();

    expect(controller.sortedColumns, [BrowserColumn.tags]);
    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsNothing,
    );
  });

  testWidgets('filter choices show flag and card-state labels', (tester) async {
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(_app(_Controller(_sample()), const Size(500, 800)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-search-filters')));
    await tester.pumpAndSettle();

    for (final label in [
      strings.browserFilterFlagNone,
      strings.browserFilterFlagRed,
      strings.browserFilterFlagOrange,
      strings.browserFilterFlagGreen,
      strings.browserFilterFlagBlue,
      strings.browserFilterFlagPink,
      strings.browserFilterFlagTurquoise,
      strings.browserFilterFlagPurple,
      strings.browserFilterCardStateNew,
      strings.browserFilterCardStateLearning,
      strings.browserFilterCardStateReview,
      strings.browserFilterCardStateBuried,
      strings.browserFilterCardStateSuspended,
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('search-history summaries show flag and card-state labels', (
    tester,
  ) async {
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    final controller = _Controller(_sample())
      ..searchHistory = [
        const BrowserSearchHistoryEntry(
          query: 'is:due',
          flags: [0, 1, 2, 3, 4, 5, 6, 7],
          cardStateCodes: [0, 1, 2, 3, 4],
        ),
      ];
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-search')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        '${strings.browserFilterFlags}: ${[strings.browserFilterFlagNone, strings.browserFilterFlagRed, strings.browserFilterFlagOrange, strings.browserFilterFlagGreen, strings.browserFilterFlagBlue, strings.browserFilterFlagPink, strings.browserFilterFlagTurquoise, strings.browserFilterFlagPurple].join(', ')} · '
        '${strings.browserFilterCardStates}: ${[strings.browserFilterCardStateNew, strings.browserFilterCardStateLearning, strings.browserFilterCardStateReview, strings.browserFilterCardStateBuried, strings.browserFilterCardStateSuspended].join(', ')}',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'undo failure reports an error and invalidation hides the action',
    (tester) async {
      final controller = _EditorController(_sample())
        ..canUndo = true
        ..failUndo = true;
      await tester.pumpWidget(_app(controller, const Size(400, 800)));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('browser-note-update-undo-menu')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('browser-note-update-undo')));
      await tester.pumpAndSettle();
      expect(
        find.text('The browser action could not be completed'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('browser-note-update-undo-menu')),
        findsOneWidget,
      );

      controller.canUndo = false;
      await tester.enterText(
        find.byKey(const ValueKey('browser-search')),
        'front',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('browser-note-update-undo-menu')),
        findsNothing,
      );
    },
  );

  testWidgets('browser rows open the shared editor and refresh on return', (
    tester,
  ) async {
    final controller = _EditorController(_sample());
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    expect(find.text('Edit note'), findsOneWidget);
    expect(controller.edited, [const BrowserRowId(41)]);
    expect(controller.resolvedRows, [const BrowserRowId(41)]);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Browse'), findsOneWidget);
    expect(controller.refreshCalls, 1);
  });

  testWidgets('Card Browser Add saves then preserves search and selection', (
    tester,
  ) async {
    final controller = _EditorController(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('browser-add-note')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('browser-search')),
      'front',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    expect(controller.selectedRows, [const BrowserRowId(41)]);

    await tester.tap(find.byKey(const ValueKey('browser-add-note')));
    await tester.pumpAndSettle();
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(find.text('Add note'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('note-field-0')), 'new front');
    await tester.tap(find.byKey(const Key('note-editor-save')));
    await tester.pumpAndSettle();
    expect(controller.newNoteSaveCalls, 1);
    expect(find.byType(NoteEditorScreen), findsOneWidget);
    expect(
      tester
          .widget<TextField>(find.byKey(const Key('note-field-0')))
          .controller!
          .text,
      isEmpty,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(controller.refreshCalls, 1);
    expect(controller.queries.last, 'front');
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('browser-search')))
          .controller!
          .text,
      'front',
    );
    expect(controller.selectedRows, [const BrowserRowId(41)]);
  });

  testWidgets(
    'Card Browser preview action opens the collection preview route',
    (tester) async {
      final controller = _PreviewController(_sample());
      await tester.pumpWidget(_app(controller, const Size(800, 800)));
      await tester.pumpAndSettle();

      await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('browser-preview')));
      await tester.pumpAndSettle();

      expect(find.byType(CardBrowserPreviewScreen), findsOneWidget);
      expect(find.text('Question from active collection'), findsOneWidget);
      expect(controller.requestedSelection, [const BrowserRowId(41)]);
    },
  );

  testWidgets('preview action is available with no selected rows', (
    tester,
  ) async {
    final controller = _PreviewController(_sample());
    await tester.pumpWidget(_app(controller, const Size(800, 800)));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('browser-preview')), findsOneWidget);
    expect(find.byTooltip('Preview'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('browser-preview')));
    await tester.pumpAndSettle();

    expect(find.byType(CardBrowserPreviewScreen), findsOneWidget);
    expect(find.text('Question from active collection'), findsOneWidget);
    expect(controller.requestedSelection, isEmpty);
  });

  testWidgets('legacy preview action stays hidden with no selection', (
    tester,
  ) async {
    final controller = _Controller(_sample());
    await tester.pumpWidget(_app(controller, const Size(800, 800)));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('browser-preview')), findsNothing);

    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('browser-preview')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('browser-preview')));
    await tester.pumpAndSettle();
    expect(controller.previewed, [const BrowserRowId(41)]);
  });

  testWidgets('narrow row cards do not tint source row colors', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = _Controller(
      CardBrowserSnapshot(
        columns: const [
          CardBrowserColumn(type: BrowserColumn.tags, label: 'Tags'),
        ],
        rows: [
          CardBrowserRow(
            id: const BrowserRowId(1),
            cells: const {'noteTags': 'marked'},
            color: CardBrowserRowColor.marked,
          ),
        ],
      ),
    );
    await tester.pumpWidget(_app(controller, const Size(400, 800)));
    await tester.pumpAndSettle();

    final row = find.byKey(const ValueKey('browser-row-1'));
    final card = tester.widget<Card>(
      find.descendant(of: row, matching: find.byType(Card)),
    );
    expect(card.color, const Color(0xffd9b2e9));
    expect(card.surfaceTintColor, Colors.transparent);
  });

  testWidgets(
    'narrow row option icons use the contrast-safe color for flag rows',
    (tester) async {
      const size = Size(400, 800);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const flagColors = [
        CardBrowserRowColor.flagRed,
        CardBrowserRowColor.flagOrange,
        CardBrowserRowColor.flagGreen,
        CardBrowserRowColor.flagBlue,
        CardBrowserRowColor.flagPink,
        CardBrowserRowColor.flagTurquoise,
        CardBrowserRowColor.flagPurple,
      ];

      for (final brightness in [Brightness.light, Brightness.dark]) {
        final rows = [
          for (var i = 0; i < flagColors.length; i++)
            CardBrowserRow(
              id: BrowserRowId(i + 1),
              cells: {'noteTags': 'flag ${flagColors[i].name}'},
              color: flagColors[i],
            ),
        ];
        final theme = ThemeData(brightness: brightness);
        await tester.pumpWidget(
          _app(
            _Controller(
              CardBrowserSnapshot(
                columns: const [
                  CardBrowserColumn(type: BrowserColumn.tags, label: 'Tags'),
                ],
                rows: rows,
              ),
            ),
            size,
            theme: theme,
          ),
        );
        await tester.pumpAndSettle();

        for (var i = 0; i < flagColors.length; i++) {
          final row = find.byKey(ValueKey('browser-row-${i + 1}'));
          final options = tester.widget<IconButton>(
            find.descendant(of: row, matching: find.byType(IconButton)),
          );
          final icon = options.icon as Icon;
          expect(
            icon.color,
            resolveCardBrowserRowForegroundColor(
              flagColors[i],
              Theme.of(tester.element(row)),
            ),
            reason: '${flagColors[i].name} on $brightness rows',
          );
        }
      }
    },
  );

  testWidgets(
    'row colors survive selection and errors use the theme background',
    (tester) async {
      final controller = _Controller(
        CardBrowserSnapshot(
          columns: const [
            CardBrowserColumn(type: BrowserColumn.tags, label: 'Tags'),
          ],
          rows: [
            CardBrowserRow(
              id: const BrowserRowId(1),
              cells: const {'noteTags': 'marked'},
              color: CardBrowserRowColor.marked,
            ),
            CardBrowserRow(
              id: const BrowserRowId(2),
              cells: const {'noteTags': 'error'},
              color: CardBrowserRowColor.flagRed,
              error: BrowserRowError.databaseCheckRequired,
            ),
          ],
        ),
      );
      await tester.pumpWidget(_app(controller, const Size(500, 800)));
      await tester.pumpAndSettle();

      final markedRow = find.byKey(const ValueKey('browser-row-1'));
      await tester.longPress(markedRow);
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<Ink>(
              find.descendant(of: markedRow, matching: find.byType(Ink)),
            )
            .any(
              (ink) =>
                  (ink.decoration as BoxDecoration).color ==
                  const Color(0xffd9b2e9),
            ),
        isTrue,
      );
      expect(
        tester
            .getSemantics(markedRow)
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );

      final errorRow = find.byKey(const ValueKey('browser-row-2'));
      expect(
        tester
            .widgetList<Ink>(
              find.descendant(of: errorRow, matching: find.byType(Ink)),
            )
            .any(
              (ink) =>
                  (ink.decoration as BoxDecoration).color ==
                  const Color(0xffffffff),
            ),
        isTrue,
      );
      expect(
        tester
            .getSemantics(errorRow)
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isFalse,
      );
    },
  );

  testWidgets(
    'error rows show the source message and unchecked selection state',
    (tester) async {
      final controller = _Controller(
        CardBrowserSnapshot(
          columns: const [
            CardBrowserColumn(type: BrowserColumn.tags, label: 'Tags'),
          ],
          rows: [
            CardBrowserRow(
              id: const BrowserRowId(7),
              cells: const {
                'noteTags':
                    'Please use the Check Database action, then try again.',
              },
              color: CardBrowserRowColor.unknown,
              error: BrowserRowError.databaseCheckRequired,
            ),
          ],
        ),
      );
      await tester.pumpWidget(_app(controller, const Size(500, 800)));
      await tester.pumpAndSettle();

      final message = find.text(
        'Please use the Check Database action, then try again.',
      );
      expect(message, findsOneWidget);
      expect(
        tester.widget<Text>(message).style?.decoration,
        TextDecoration.lineThrough,
      );
      final semantics = tester
          .getSemantics(find.byKey(const ValueKey('browser-row-7')))
          .getSemanticsData();
      expect(semantics.flagsCollection.isButton, isTrue);
      expect(semantics.flagsCollection.isSelected, Tristate.isFalse);
      await tester.longPress(find.byKey(const ValueKey('browser-row-7')));
      expect(controller.selectedRows, [const BrowserRowId(7)]);
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('browser-row-7')))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isFalse,
      );
      await tester.tap(message);
      await tester.pumpAndSettle();
      expect(controller.selectedRows, isEmpty);
      expect(controller.selectionUpdates.last, isEmpty);
    },
  );

  testWidgets('row font, RTL, and elision metadata do not alter cell text', (
    tester,
  ) async {
    final row = CardBrowserRow(
      id: const BrowserRowId(1),
      cells: const {'deck': 'Default Deck'},
      fontName: 'Custom Browser Font',
      fontSize: 24,
      rtlCells: const {'deck': true},
      elideModes: const {'deck': CardBrowserElideMode.middle},
    );
    await tester.pumpWidget(
      _app(
        _Controller(
          CardBrowserSnapshot(
            columns: const [
              CardBrowserColumn(type: BrowserColumn.deck, label: 'Deck'),
            ],
            rows: [row],
          ),
        ),
        const Size(500, 800),
      ),
    );
    await tester.pumpAndSettle();

    final cell = tester.widget<Text>(find.text('Default Deck'));
    expect(
      cell.style?.color,
      Theme.of(tester.element(find.text('Default Deck'))).colorScheme.onSurface,
    );
    expect(cell.style?.fontFamily, isNull);
    expect(cell.style?.fontSize, isNull);
    expect(cell.textDirection, isNull);
    expect(cell.overflow, TextOverflow.ellipsis);
    expect(cell.maxLines, isNot(1));
  });

  testWidgets('mode switch clears selection and publishes the returned mode', (
    tester,
  ) async {
    final controller = _Controller(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-mode-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes').last);
    await tester.pumpAndSettle();

    expect(controller.modeChanges, [BrowserColumnMode.notes]);
    expect(controller.snapshot.mode, BrowserColumnMode.notes);
    expect(controller.selectionUpdates.last, isEmpty);
  });

  testWidgets('failed mode change refreshes invalidated undo availability', (
    tester,
  ) async {
    final controller = _UndoModeController(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('browser-mode-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notes').last);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('browser-note-update-undo-menu')),
      findsNothing,
    );
  });

  testWidgets(
    'renders dynamic columns in order and preserves row selection semantics',
    (tester) async {
      final controller = _Controller(_sample());
      await tester.pumpWidget(_app(controller, const Size(1000, 800)));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('browser-heading-noteTags')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('browser-heading-question')),
        findsOneWidget,
      );
      expect(
        tester
            .getTopLeft(find.byKey(const ValueKey('browser-heading-noteTags')))
            .dx,
        lessThan(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('browser-heading-question')),
              )
              .dx,
        ),
      );
      expect(find.text('biology'), findsOneWidget);

      await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
      await tester.pumpAndSettle();
      expect(controller.selectedRows, [const BrowserRowId(41)]);
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('browser-row-41')))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
    },
  );

  testWidgets('saved search can be applied without submitting or submitted', (
    tester,
  ) async {
    final controller = _Controller(
      _sample(),
    )..savedSearches = [const BrowserSavedSearch(name: 'Due', query: 'is:due')];
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-saved-searches')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('browser-saved-search-apply-Due')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(controller.queries, isEmpty);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('browser-search')))
          .controller!
          .text,
      'is:due ',
    );

    await tester.tap(find.byKey(const ValueKey('browser-saved-searches')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('browser-saved-search-submit-Due')),
    );
    await tester.pumpAndSettle();
    expect(controller.queries, ['is:due']);
  });

  for (final narrow in [true, false]) {
    testWidgets(
      'saved-search actions stay reachable with ${narrow ? 'narrow' : 'wide'} dialog constraints',
      (tester) async {
        final viewport = narrow ? const Size(260, 640) : const Size(1000, 800);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = viewport;
        tester.view.viewInsets = FakeViewPadding(bottom: narrow ? 160 : 0);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        final semantics = tester.ensureSemantics();
        try {
          const name = '收藏夹 • étude très longue — 保存的检索名称';
          const query =
              'tag:非常长的标签 tag:biology tag:extraordinarily_long_review_marker';
          const original = BrowserSavedSearch(name: name, query: query);
          const control = BrowserSavedSearch(
            name: 'Unrelated',
            query: 'tag:other',
          );
          final controller = _Controller(_sample())
            ..savedSearches = [original, control];
          await tester.pumpWidget(
            _app(
              controller,
              viewport,
              textScaler: TextScaler.linear(1.6),
              viewInsets: EdgeInsets.only(bottom: narrow ? 160 : 0),
            ),
          );
          await tester.pumpAndSettle();

          Finder key(String value) => find.byKey(ValueKey(value));
          Finder action(String operation) =>
              key('browser-saved-search-$operation-$name');
          final row = key('browser-saved-search-$name');
          final dialog = find.byType(AlertDialog);
          Finder dialogText(String text) =>
              find.descendant(of: dialog, matching: find.text(text));

          Future<void> press(Finder finder) async {
            expect(finder, findsOneWidget);
            await tester.ensureVisible(finder);
            await tester.pumpAndSettle();
            expect(finder.hitTestable(), findsOneWidget);
            await tester.tap(finder);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }

          Future<void> openList() async {
            await press(key('browser-saved-searches'));
            expect(row, findsOneWidget);
            expect(
              find.descendant(of: row, matching: find.text(name)),
              findsOneWidget,
            );
            expect(
              find.descendant(of: row, matching: find.text(query)),
              findsOneWidget,
            );
          }

          await openList();
          if (narrow) {
            expect(tester.getSize(row).width, lessThanOrEqualTo(152));
            for (final text in [name, query]) {
              final label = find.descendant(of: row, matching: find.text(text));
              expect(tester.getSemantics(label).getSemanticsData().label, text);
            }
          } else {
            expect(tester.widget(row), isA<ListTile>());
            expect(tester.getSize(row).width, greaterThanOrEqualTo(360));
          }
          for (final operation in ['submit', 'apply', 'delete']) {
            final finder = action(operation);
            await tester.ensureVisible(finder);
            await tester.pumpAndSettle();
            expect(finder.hitTestable(), findsOneWidget);
            expect(tester.getSize(finder).width, greaterThanOrEqualTo(48));
            expect(tester.getSize(finder).height, greaterThanOrEqualTo(48));
            final button = tester.widget<IconButton>(finder);
            expect(button.tooltip, isNotEmpty);
            expect(button.onPressed, isNotNull);
          }
          if (narrow) {
            // At the measured width the third full-size target must wrap.
            expect(
              tester.getTopLeft(action('delete')).dy,
              greaterThan(tester.getTopLeft(action('submit')).dy),
            );
          }
          await press(action('apply'));
          expect(dialog, findsNothing);
          expect(controller.queries, isEmpty);
          final search = key('browser-search');
          expect(tester.widget<TextField>(search).controller!.text, '$query ');

          await openList();
          await press(action('submit'));
          expect(dialog, findsNothing);
          expect(controller.queries, [query]);

          await openList();
          await press(action('delete'));
          expect(dialogText(name), findsOneWidget);
          expect(dialogText(query), findsOneWidget);
          await press(dialogText('Cancel'));
          expect(controller.savedSearches, [original, control]);
          expect(row, findsOneWidget);
          await press(action('delete'));
          await press(key('browser-saved-search-delete-confirm'));
          expect(controller.savedSearches, [control]);
          expect(row, findsNothing);
          expect(key('browser-saved-search-${control.name}'), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      },
    );
  }

  testWidgets('narrow saved-search recovery keeps the exact row read-only', (
    tester,
  ) async {
    const viewport = Size(260, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = viewport;
    tester.view.viewInsets = const FakeViewPadding(bottom: 160);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    final semantics = tester.ensureSemantics();
    try {
      const name = '未确认的长名称 • sauvegarde longue';
      const query =
          'tag:很长的标签 tag:biology tag:extraordinarily_long_review_marker';
      const entry = BrowserSavedSearch(name: name, query: query);
      const controls = [
        BrowserSavedSearch(name: 'A', query: 'tag:control_a'),
        BrowserSavedSearch(name: 'B', query: 'tag:control_b'),
        BrowserSavedSearch(name: 'C', query: 'tag:control_c'),
        BrowserSavedSearch(name: 'D', query: 'tag:control_d'),
      ];
      final controller = _UnconfirmedSavedSearchController(_sample())
        ..savedSearches = List.of(controls);
      final expected = [...controls, entry];
      await tester.pumpWidget(
        _app(
          controller,
          viewport,
          textScaler: const TextScaler.linear(1.6),
          viewInsets: const EdgeInsets.only(bottom: 160),
        ),
      );
      await tester.pumpAndSettle();
      Finder key(String value) => find.byKey(ValueKey(value));
      final dialog = find.byType(AlertDialog);
      Finder dialogText(String text) =>
          find.descendant(of: dialog, matching: find.text(text));
      Future<void> press(Finder finder) async {
        expect(finder, findsOneWidget);
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        expect(finder.hitTestable(), findsOneWidget);
        await tester.tap(finder);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await tester.enterText(key('browser-search'), query);
      await press(key('browser-save-search'));
      await tester.enterText(key('browser-saved-search-name'), name);
      await tester.pump();
      await press(key('browser-saved-search-confirm'));
      expect(controller.savedSearches, expected);
      expect(controller.addCalls, 1);
      expect(dialog, findsNothing);

      await press(key('browser-save-search'));
      expect(key('browser-saved-search-name'), findsNothing);
      expect(controller.addCalls, 1);

      await press(key('browser-saved-searches'));
      final row = key('browser-saved-search-$name');
      expect(row, findsOneWidget);
      expect(tester.getSize(row).width, lessThanOrEqualTo(152));
      for (final text in [name, query]) {
        final label = find.descendant(of: row, matching: find.text(text));
        await tester.ensureVisible(label);
        await tester.pumpAndSettle();
        expect(tester.getSemantics(label).getSemanticsData().label, text);
      }
      final deletion = key('browser-saved-search-delete-$name');
      await tester.ensureVisible(deletion);
      await tester.pumpAndSettle();
      expect(tester.getSize(deletion).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(deletion).height, greaterThanOrEqualTo(48));
      final scroll = find.descendant(
        of: dialog,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Scrollable &&
              widget.axisDirection == AxisDirection.down,
        ),
      );
      expect(scroll, findsOneWidget);
      bool fullyVisible = false;
      for (var step = 0; step < 32; step++) {
        final target = tester.getRect(deletion);
        final viewportBounds = tester.getRect(scroll);
        final position = tester.state<ScrollableState>(scroll).position;
        final visible = target.intersect(viewportBounds);
        debugPrint(
          'A11 recovery step=$step target=$target viewport=$viewportBounds '
          'offset=${position.pixels} min=${position.minScrollExtent} '
          'max=${position.maxScrollExtent}',
        );
        // Only numerical roundoff is tolerated; the actual target remains
        // 48×48. Never equate a built but clipped row with a visible control.
        if (visible.width + 1e-6 >= 48 && visible.height + 1e-6 >= 48) {
          fullyVisible = true;
          break;
        }
        expect(
          viewportBounds.height,
          greaterThanOrEqualTo(48),
          reason: 'recovery viewport must fit an entire action target',
        );
        final forward = target.center.dy > viewportBounds.center.dy;
        final before = position.pixels;
        expect(
          forward
              ? before < position.maxScrollExtent
              : before > position.minScrollExtent,
          isTrue,
          reason:
              'disabled action remains clipped at the actual scroll boundary',
        );
        final distance = (viewportBounds.height * .6)
            .clamp(32.0, 80.0)
            .toDouble();
        await tester.timedDragFrom(
          viewportBounds.center,
          Offset(0, forward ? -distance : distance),
          const Duration(milliseconds: 400),
        );
        await tester.pumpAndSettle();
        final after = tester.state<ScrollableState>(scroll).position.pixels;
        expect(
          forward ? after > before : after < before,
          isTrue,
          reason: 'recovery content did not scroll toward the exact action',
        );
      }
      expect(
        fullyVisible,
        isTrue,
        reason: 'disabled action must be fully visible',
      );
      expect(tester.widget<IconButton>(deletion).onPressed, isNull);
      final disabled = tester.getSemantics(deletion).getSemanticsData();
      expect(disabled.flagsCollection.isEnabled, Tristate.isFalse);
      expect(disabled.hasAction(SemanticsAction.tap), isFalse);
      // A disabled IconButton need not itself be a hit-test target. Send a
      // real pointer to its fully visible center and require no mutation.
      await tester.tapAt(tester.getCenter(deletion));
      await tester.pumpAndSettle();
      expect(key('browser-saved-search-delete-confirm'), findsNothing);
      expect(controller.savedSearches, expected);
      expect(key('browser-saved-search-apply-$name'), findsNothing);
      expect(key('browser-saved-search-submit-$name'), findsNothing);
      await press(dialogText('Close'));
      await press(key('browser-saved-searches'));
      expect(tester.widget<IconButton>(deletion).onPressed, isNotNull);
      expect(controller.addCalls, 1);
      expect(controller.savedSearches, expected);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('history flattens LF without changing a literal backslash n', (
    tester,
  ) async {
    const query = 'tag:first\ntag:literal\\n';
    const editable = r'tag:first tag:literal\n';
    final controller = _Controller(_sample())
      ..searchHistory = [const BrowserSearchHistoryEntry(query: query)];
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();

    final search = find.byKey(const ValueKey('browser-search'));
    await tester.tap(search);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-history-edit-0')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, editable);
    expect(controller.submittedRequests, isEmpty);

    await tester.tap(search);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-history-entry-0')));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, editable);
    expect(controller.submittedRequests.single.query, query);
  });

  testWidgets('a newer search invalidates a pending history selection', (
    tester,
  ) async {
    final controller = _DeckSelectionController(_sample())
      ..searchHistory = [
        const BrowserSearchHistoryEntry(query: 'tag:old', tags: ['old']),
      ];

    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();
    controller.selectedDeckNameCompleter = Completer<String?>();
    await tester.tap(find.byKey(const ValueKey('browser-search')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-history-entry-0')));
    await tester.pump();
    expect(controller.selectedDeckNameCalls, greaterThanOrEqualTo(2));

    final search = find.byKey(const ValueKey('browser-search'));
    await tester.enterText(search, 'tag:new');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();

    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pump();
    expect(controller.selectedRows, [const BrowserRowId(41)]);

    controller.selectedDeckNameCompleter!.complete('Wide deck');
    await tester.pumpAndSettle();

    expect(controller.queries, ['tag:new']);
    expect(tester.widget<TextField>(search).controller!.text, 'tag:new');
    expect(controller.submittedRequests, hasLength(1));
    expect(controller.submittedRequests.single.query, 'tag:new');
    expect(controller.submittedRequests.single.filters.tags, isEmpty);
    expect(controller.selectedRows, [const BrowserRowId(41)]);
  });

  testWidgets('a controller change invalidates a pending history selection', (
    tester,
  ) async {
    final oldController = _DeckSelectionController(_sample())
      ..searchHistory = [
        BrowserSearchHistoryEntry(query: 'tag:old', tags: const ['old']),
      ];
    final newController = _DeckSelectionController(
      _sample(),
      selectedDeckName: 'Replacement deck',
    );
    newController.searchResult = CardBrowserSnapshot(
      columns: _sample().columns,
      rows: [
        CardBrowserRow(
          id: const BrowserRowId(99),
          cells: {'noteTags': 'recent', 'question': 'Newest result'},
        ),
      ],
    );
    await tester.pumpWidget(_app(oldController, const Size(500, 800)));
    await tester.pumpAndSettle();
    oldController.selectedDeckNameCompleter = Completer<String?>();
    await tester.tap(find.byKey(const ValueKey('browser-search')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-history-entry-0')));
    await tester.pump();
    expect(oldController.selectedDeckNameCalls, greaterThanOrEqualTo(2));

    final browser = tester.element(find.byType(CardBrowserScreen));
    await tester.pumpWidget(_app(newController, const Size(500, 800)));
    await tester.pumpAndSettle();
    expect(tester.element(find.byType(CardBrowserScreen)), same(browser));

    final search = find.byKey(const ValueKey('browser-search'));
    final newRow = find.byKey(const ValueKey('browser-row-99'));
    final deckButton = find.byKey(const ValueKey('browser-selected-deck'));
    final newDeckLabel = find.descendant(
      of: deckButton,
      matching: find.textContaining('Replacement deck'),
    );
    await tester.enterText(search, 'tag:recent');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(newRow, findsOneWidget);
    expect(newDeckLabel, findsOneWidget);
    await tester.ensureVisible(newRow);
    await tester.longPress(newRow);
    await tester.pumpAndSettle();
    expect(newController.selectedRows, [const BrowserRowId(99)]);

    oldController.selectedDeckNameCompleter!.complete('Old deck');
    await tester.pumpAndSettle();

    expect(oldController.queries, isEmpty);
    expect(oldController.submittedRequests, isEmpty);
    expect(newController.queries, ['tag:recent']);
    expect(
      newController.submittedRequests.map((request) => request.query),
      ['tag:recent'],
    );
    expect(tester.widget<TextField>(search).controller!.text, 'tag:recent');
    expect(newDeckLabel, findsOneWidget);
    expect(find.textContaining('Old deck'), findsNothing);
    expect(newRow, findsOneWidget);
    expect(find.byKey(const ValueKey('browser-row-41')), findsNothing);
    expect(newController.selectedRows, [const BrowserRowId(99)]);
  });

  testWidgets('an accepted deck change invalidates pending history selection', (
    tester,
  ) async {
    final controller = _DeckSelectionController(_sample())
      ..searchHistory = [
        BrowserSearchHistoryEntry(query: 'tag:old', tags: const ['old']),
      ];
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();
    controller.selectedDeckNameCompleter = Completer<String?>();
    await tester.tap(find.byKey(const ValueKey('browser-search')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-history-entry-0')));
    await tester.pump();
    expect(controller.selectedDeckNameCalls, greaterThanOrEqualTo(2));

    await tester.tap(find.byKey(const ValueKey('browser-selected-deck')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('browser-deck-9007199254740995')),
    );
    await tester.pumpAndSettle();

    controller.selectedDeckNameCompleter!.complete('Stale deck');
    await tester.pumpAndSettle();

    expect(controller.selectionCalls, [Int64.parseInt('9007199254740995')]);
    expect(find.textContaining('Wide deck'), findsOneWidget);
    expect(find.textContaining('Stale deck'), findsNothing);
    expect(controller.queries, isEmpty);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('browser-search')))
          .controller!
          .text,
      isEmpty,
    );
  });

  testWidgets('a stale history error does not replace a newer search failure', (
    tester,
  ) async {
    final controller = _DeckSelectionController(_sample())
      ..searchHistory = [BrowserSearchHistoryEntry(query: 'tag:old')]
      ..searchErrorQuery = 'tag:new'
      ..searchQueryError = StateError('new search failed');
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();
    controller.selectedDeckNameCompleter = Completer<String?>();
    await tester.tap(find.byKey(const ValueKey('browser-search')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-history-entry-0')));
    await tester.pump();
    expect(controller.selectedDeckNameCalls, greaterThanOrEqualTo(2));

    final search = find.byKey(const ValueKey('browser-search'));
    await tester.enterText(search, 'tag:new');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const ValueKey('browser-search-retry')), findsOneWidget);
    controller.selectedDeckNameCompleter!.completeError(
      StateError('obsolete deck-name load failed'),
    );
    await tester.pump();
    await tester.pump();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.byKey(const ValueKey('browser-search-retry')), findsOneWidget);
  });

  testWidgets('a current history restore error is still shown', (tester) async {
    final controller = _Controller(_sample())
      ..searchHistory = [
        BrowserSearchHistoryEntry(query: 'tag:broken'),
      ]
      ..historyRestoreError = StateError('history restore failed');
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-search')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-history-entry-0')));
    await tester.pump();
    await tester.pump();

    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets(
    'search history restores structured requests and supports edit, removal, expansion, and clear',
    (tester) async {
      final controller = _Controller(_sample())
        ..searchHistory = [
          for (var index = 0; index < 6; index++)
            BrowserSearchHistoryEntry(
              query: 'tag:history$index',
              tags: index == 0 ? const ['biology'] : const [],
            ),
        ];
      await tester.pumpWidget(_app(controller, const Size(500, 800)));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('browser-search')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('browser-history-entry-4')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('browser-history-entry-5')),
        findsNothing,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('browser-history-toggle')),
      );
      await tester.tap(find.byKey(const ValueKey('browser-history-toggle')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('browser-history-entry-5')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('browser-history-edit-0')),
      );
      expect(
        tester
            .widget<IconButton>(
              find.byKey(const ValueKey('browser-history-edit-0')),
            )
            .onPressed,
        isNotNull,
      );
      await tester.tap(find.byKey(const ValueKey('browser-history-edit-0')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('browser-search')))
            .controller!
            .text,
        'tag:history0',
      );
      expect(controller.submittedRequests, isEmpty);

      await tester.tap(find.byKey(const ValueKey('browser-search')));
      await tester.pumpAndSettle();
      final removeSecondHistoryEntry = find.byKey(
        const ValueKey('browser-history-remove-1'),
      );
      await tester.ensureVisible(removeSecondHistoryEntry);
      await tester.tap(removeSecondHistoryEntry);
      await tester.pumpAndSettle();
      expect(controller.searchHistory, hasLength(5));

      final firstHistoryEntry = find.byKey(
        const ValueKey('browser-history-entry-0'),
      );
      await tester.ensureVisible(firstHistoryEntry);
      await tester.tap(firstHistoryEntry);
      await tester.pumpAndSettle();
      expect(controller.submittedRequests, hasLength(1));
      expect(controller.submittedRequests.single.query, 'tag:history0');
      expect(controller.submittedRequests.single.filters.tags, ['biology']);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(controller.selectedRows.length, 2);

      await tester.tap(find.byKey(const ValueKey('browser-search')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('browser-history-clear')),
      );
      await tester.tap(find.byKey(const ValueKey('browser-history-clear')));
      await tester.pumpAndSettle();
      expect(controller.searchHistory, isEmpty);

      await tester.ensureVisible(
        find.byKey(const ValueKey('browser-search-filters')),
      );
      await tester.tap(find.byKey(const ValueKey('browser-search-filters')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('browser-filter-note-type-2')),
      );
      await tester.tap(
        find.byKey(const ValueKey('browser-filter-note-type-2')),
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('browser-filter-tag-cell')),
      );
      await tester.tap(find.byKey(const ValueKey('browser-filter-tag-cell')));
      await tester.ensureVisible(
        find.byKey(const ValueKey('browser-filter-flag-1')),
      );
      await tester.tap(find.byKey(const ValueKey('browser-filter-flag-1')));
      await tester.ensureVisible(
        find.byKey(const ValueKey('browser-filter-card-state-4')),
      );
      await tester.tap(
        find.byKey(const ValueKey('browser-filter-card-state-4')),
      );
      await tester.tap(find.byKey(const ValueKey('browser-filter-apply')));
      await tester.pumpAndSettle();
      final filteredRequest = controller.submittedRequests.last;
      expect(filteredRequest.filters.tags, ['biology', 'cell']);
      expect(filteredRequest.filters.decks, isEmpty);
      expect(
        filteredRequest.filters.noteTypes.map((noteType) => noteType.name),
        ['Basic'],
      );
      expect(filteredRequest.filters.flags, [1]);
      expect(filteredRequest.filters.cardStateCodes, [4]);
    },
  );

  testWidgets('history rows distinguish structured filter variants', (
    tester,
  ) async {
    final controller = _Controller(_sample())
      ..searchHistory = [
        const BrowserSearchHistoryEntry(query: 'tag:biology', tags: ['cell']),
        const BrowserSearchHistoryEntry(
          query: 'tag:biology',
          tags: ['genetics'],
        ),
      ]
      ..historyDisplayItems = [
        (searchString: 'tag:biology tag:cell', includesStructuredFilters: true),
        (
          searchString: 'tag:biology tag:genetics',
          includesStructuredFilters: true,
        ),
      ];
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-search')));
    await tester.pumpAndSettle();

    expect(find.text('tag:biology tag:cell'), findsOneWidget);
    expect(find.text('tag:biology tag:genetics'), findsOneWidget);
    expect(find.text('Tags: cell'), findsNothing);
    expect(find.text('Tags: genetics'), findsNothing);
  });

  testWidgets('history rows use the host canonical display strings', (
    tester,
  ) async {
    final controller = _Controller(_sample())
      ..searchHistory = [
        const BrowserSearchHistoryEntry(query: 'tag:query-only'),
        const BrowserSearchHistoryEntry(query: '', tags: ['cell']),
      ]
      ..historyDisplayItems = [
        (searchString: 'tag:query-only', includesStructuredFilters: false),
        (searchString: 'tag:cell', includesStructuredFilters: true),
      ];
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-search')));
    await tester.pumpAndSettle();

    expect(find.text('tag:query-only'), findsOneWidget);
    expect(find.text('tag:cell'), findsOneWidget);
    expect(find.text('Filtered search'), findsNothing);
    expect(find.text('Tags: cell'), findsNothing);
    expect(
      find.byKey(const ValueKey('browser-history-edit-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('browser-history-remove-1')),
      findsOneWidget,
    );
  });

  testWidgets('saved-search manager deletes an entry and shows empty state', (
    tester,
  ) async {
    final controller = _Controller(
      _sample(),
    )..savedSearches = [const BrowserSavedSearch(name: 'Due', query: 'is:due')];
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-saved-searches')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('browser-saved-search-delete-Due')),
    );
    await tester.pumpAndSettle();
    expect(controller.savedSearches, [
      const BrowserSavedSearch(name: 'Due', query: 'is:due'),
    ]);
    expect(
      find.byKey(const ValueKey('browser-saved-search-delete-confirm')),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(controller.savedSearches, [
      const BrowserSavedSearch(name: 'Due', query: 'is:due'),
    ]);
    await tester.tap(
      find.byKey(const ValueKey('browser-saved-search-delete-Due')),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('browser-saved-search-delete-confirm')),
    );
    await tester.pumpAndSettle();

    expect(controller.savedSearches, isEmpty);
    expect(find.text('No saved searches'), findsOneWidget);
  });

  testWidgets('saved-search storage failure uses the browser error state', (
    tester,
  ) async {
    final controller = _Controller(_sample())
      ..savedSearchLoadError = StateError('config unavailable');
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-saved-searches')));
    await tester.pumpAndSettle();

    expect(
      find.text('The browser action could not be completed'),
      findsOneWidget,
    );
  });

  testWidgets('renders BigInt row IDs without JavaScript narrowing', (
    tester,
  ) async {
    final wideId = BigInt.parse('9007199254740993');
    final controller = _Controller(
      CardBrowserSnapshot(
        columns: const [],
        rows: [
          CardBrowserRow(id: BrowserRowId.bigInt(wideId), cells: const {}),
        ],
      ),
    );
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('browser-row-9007199254740993')),
      findsOneWidget,
    );
  });

  testWidgets('saving a non-empty search stores its query with a name', (
    tester,
  ) async {
    final controller = _Controller(_sample());
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('browser-search')),
      '  tag:biology  ',
    );
    await tester.tap(find.byKey(const ValueKey('browser-save-search')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('browser-saved-search-name')),
      'Biology',
    );
    await tester.pump();
    final confirm = find.byKey(const ValueKey('browser-saved-search-confirm'));
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(controller.savedSearches, [
      const BrowserSavedSearch(name: 'Biology', query: 'tag:biology'),
    ]);
  });

  testWidgets(
    'saved-search toolbar stays disabled during a held confirmed write',
    (tester) async {
      final controller = _HeldSavedSearchController(_sample());
      await tester.pumpWidget(_app(controller, const Size(1000, 800)));
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('browser-search'));
      final save = find.byKey(const ValueKey('browser-save-search'));
      final list = find.byKey(const ValueKey('browser-saved-searches'));
      final name = find.byKey(const ValueKey('browser-saved-search-name'));
      final confirm = find.byKey(
        const ValueKey('browser-saved-search-confirm'),
      );
      await tester.enterText(search, 'tag:biology');
      await tester.tap(save);
      await tester.pumpAndSettle();
      await tester.enterText(name, 'Biology');
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(name, findsNothing);
      expect(controller.addCalls, 1);
      expect(controller.savedSearches, isEmpty);
      expect(tester.widget<IconButton>(save).onPressed, isNull);
      expect(tester.widget<IconButton>(list).onPressed, isNull);
      await tester.tap(save);
      await tester.tap(list);
      await tester.pumpAndSettle();
      expect(controller.addCalls, 1);
      expect(find.byType(AlertDialog), findsNothing);
      controller.release.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(save).onPressed, isNotNull);
      expect(tester.widget<IconButton>(list).onPressed, isNotNull);
      await tester.tap(list);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Biology'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('tag:biology'),
        ),
        findsOneWidget,
      );
      expect(controller.addCalls, 1);
    },
  );

  testWidgets(
    'held saved-search receipt cannot dispatch into replacement controller',
    (tester) async {
      final old = _HeldSavedSearchController(_sample());
      final replacement = _Controller(_sample());
      await tester.pumpWidget(_app(old, const Size(1000, 800)));
      await tester.pumpAndSettle();
      final save = find.byKey(const ValueKey('browser-save-search'));
      final list = find.byKey(const ValueKey('browser-saved-searches'));
      await tester.enterText(
        find.byKey(const ValueKey('browser-search')),
        'tag:old',
      );
      await tester.tap(save);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('browser-saved-search-name')),
        'Old',
      );
      await tester.pump();
      await tester.tap(
        find.byKey(const ValueKey('browser-saved-search-confirm')),
      );
      await tester.pumpAndSettle();
      expect(old.addCalls, 1);
      await tester.pumpWidget(_app(replacement, const Size(1000, 800)));
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(save).onPressed, isNull);
      expect(tester.widget<IconButton>(list).onPressed, isNull);
      expect(replacement.savedSearches, isEmpty);
      old.release.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<IconButton>(list).onPressed, isNotNull);
      await tester.tap(list);
      await tester.pumpAndSettle();
      expect(find.text('No saved searches'), findsOneWidget);
      expect(replacement.savedSearches, isEmpty);
      expect(old.addCalls, 1);
    },
  );

  testWidgets('search exposes searching, empty, and failure states', (
    tester,
  ) async {
    final controller = _Controller(_sample())
      ..loadError = StateError('initial unavailable')
      ..searchCompleter = Completer<CardBrowserSnapshot>();
    await tester.pumpWidget(_app(controller, const Size(500, 800)));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('browser-search')),
      'is:due',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(controller.queries, ['is:due']);
    expect(
      find.byKey(const ValueKey('browser-search-progress')),
      findsOneWidget,
    );
    controller.searchCompleter!.complete(
      CardBrowserSnapshot(columns: [], rows: []),
    );
    await tester.pumpAndSettle();
    expect(find.text('No cards found'), findsOneWidget);

    controller.searchError = StateError('unavailable');
    await tester.enterText(
      find.byKey(const ValueKey('browser-search')),
      'bad query',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Could not load cards'), findsOneWidget);
    expect(find.byKey(const ValueKey('browser-search-retry')), findsOneWidget);
  });

  testWidgets('column options cannot remove the last active column', (
    tester,
  ) async {
    final controller = _Controller(
      CardBrowserSnapshot(
        columns: const [
          CardBrowserColumn(type: BrowserColumn.deck, label: 'Deck'),
        ],
        rows: [
          CardBrowserRow(id: const BrowserRowId(5), cells: {'deck': 'Default'}),
        ],
      ),
    );
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-heading-deck')));
    await tester.pumpAndSettle();
    final remove = tester.widget<ListTile>(
      find.ancestor(
        of: find.text('Remove column'),
        matching: find.byType(ListTile),
      ),
    );
    expect(remove.enabled, isFalse);
  });

  testWidgets(
    'column manager and options stay available on narrow empty results',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final controller = _Controller(
        CardBrowserSnapshot(
          columns: const [
            CardBrowserColumn(type: BrowserColumn.deck, label: 'Deck'),
          ],
          rows: const [],
        ),
      );
      await tester.pumpWidget(_app(controller, const Size(360, 800)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('browser-manage-columns')));
      await tester.pumpAndSettle();
      expect(find.text('Manage columns'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('browser-column-options-menu')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Deck'));
      await tester.pumpAndSettle();
      expect(find.text('Remove column'), findsOneWidget);
      await tester.tap(find.text('Manage columns'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(
        _app(
          _Controller(
            CardBrowserSnapshot(
              columns: const [
                CardBrowserColumn(type: BrowserColumn.deck, label: 'Deck'),
              ],
              rows: [
                CardBrowserRow(
                  id: const BrowserRowId(3),
                  cells: {'deck': 'Default'},
                ),
              ],
            ),
          ),
          const Size(360, 800),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('browser-column-options-deck')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Remove column'), findsOneWidget);
    },
  );

  testWidgets('manage columns blocks empty and applies edited order', (
    tester,
  ) async {
    final controller = _Controller(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(
      find.byKey(const ValueKey('browser-heading-noteTags')),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-column-noteTags')));
    await tester.tap(find.byKey(const ValueKey('browser-column-question')));
    await tester.pumpAndSettle();
    final apply = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Apply'),
    );
    expect(apply.onPressed, isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.longPress(
      find.byKey(const ValueKey('browser-heading-noteTags')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move up').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(controller.savedColumns, [
      BrowserColumn.question,
      BrowserColumn.tags,
    ]);
  });

  testWidgets('sort, preview, edit, and bulk actions use injected callbacks', (
    tester,
  ) async {
    final controller = _Controller(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-heading-question')));
    await tester.pumpAndSettle();
    expect(find.text('Remove column'), findsOneWidget);
    await tester.tap(find.text('Remove column'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('browser-heading-question')),
    );
    await tester.longPress(
      find.byKey(const ValueKey('browser-heading-question')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Manage columns'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-sort-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tags').last);
    await tester.pumpAndSettle();
    expect(controller.sortedColumns, [BrowserColumn.tags]);

    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-preview')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-edit')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    controller.sortCompleter = Completer<CardBrowserSnapshot>();
    await tester.tap(find.byKey(const ValueKey('browser-sort-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tags').last);
    await tester.pump();
    controller.searchResult = CardBrowserSnapshot(
      columns: _sample().columns,
      rows: [
        CardBrowserRow(
          id: const BrowserRowId(99),
          cells: {'noteTags': 'recent', 'question': 'Newest result'},
        ),
      ],
    );
    await tester.enterText(find.byKey(const ValueKey('browser-search')), 'new');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('browser-row-99')), findsOneWidget);
    controller.sortCompleter!.complete(_sample());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('browser-row-99')), findsOneWidget);
    expect(find.byKey(const ValueKey('browser-row-41')), findsNothing);

    expect(controller.previewed, [const BrowserRowId(41)]);
    expect(controller.edited, [const BrowserRowId(41)]);
    expect(controller.bulkActions, hasLength(1));
    expect(controller.bulkActions.single.$1, CardBrowserBulkAction.suspend);
    expect(controller.bulkActions.single.$2, [const BrowserRowId(41)]);
  });

  testWidgets(
    'sort menu labels hidden columns and stays available when empty',
    (tester) async {
      final controller = _Controller(
        CardBrowserSnapshot(columns: const [], rows: const []),
      );
      await tester.pumpWidget(_app(controller, const Size(1000, 800)));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('browser-sort-menu')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('browser-sort-menu')));
      await tester.pumpAndSettle();
      expect(find.text('Sort field'), findsOneWidget);
      expect(find.text('Question'), findsOneWidget);
      await tester.tap(find.text('Sort field'));
      await tester.pumpAndSettle();
      expect(controller.sortedColumns, [BrowserColumn.sortField]);
    },
  );

  testWidgets('sort and column manager use localized column labels', (
    tester,
  ) async {
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    final controller = _Controller(
      CardBrowserSnapshot(columns: const [], rows: const []),
    );
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-sort-menu')));
    await tester.pumpAndSettle();
    expect(find.text(strings.browserColumnQuestion), findsOneWidget);
    expect(find.text(strings.browserColumnAnswer), findsOneWidget);
    expect(find.text(strings.browserColumnSortField), findsOneWidget);
    expect(find.text(strings.browserColumnDeck), findsOneWidget);
    expect(find.text(strings.browserColumnTags), findsOneWidget);
    expect(find.text(strings.browserColumnCardType), findsOneWidget);
    expect(find.text(strings.browserColumnNoteType), findsOneWidget);
    expect(find.text('sortField'), findsNothing);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('browser-manage-columns')));
    await tester.pumpAndSettle();
    expect(find.text(strings.browserColumnQuestion), findsOneWidget);
    expect(find.text(strings.browserColumnAnswer), findsOneWidget);
    expect(find.text(strings.browserColumnSortField), findsOneWidget);
    expect(find.text(strings.browserColumnDeck), findsOneWidget);
    expect(find.text(strings.browserColumnTags), findsOneWidget);
    expect(find.text(strings.browserColumnCardType), findsOneWidget);
    expect(find.text(strings.browserColumnNoteType), findsOneWidget);
    expect(find.text('sortField'), findsNothing);
    await tester.tap(find.text(strings.cancel));
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      _app(
        _Controller(
          CardBrowserSnapshot(
            columns: const [],
            rows: const [],
            mode: BrowserColumnMode.notes,
          ),
        ),
        const Size(1000, 800),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-manage-columns')));
    await tester.pumpAndSettle();
    expect(find.text(strings.browserColumnCards), findsOneWidget);
    expect(find.text(strings.browserColumnCardType), findsNothing);
  });

  testWidgets('column options title uses localized mode-aware labels', (
    tester,
  ) async {
    final strings = await AppLocalizations.delegate.load(const Locale('en'));
    await tester.pumpWidget(
      _app(
        _Controller(
          CardBrowserSnapshot(
            columns: const [
              CardBrowserColumn(type: BrowserColumn.cardType, label: 'ignored'),
            ],
            rows: [
              CardBrowserRow(
                id: const BrowserRowId(1),
                cells: const {'template': 'Basic'},
              ),
            ],
            mode: BrowserColumnMode.notes,
          ),
        ),
        const Size(1000, 800),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-heading-template')));
    await tester.pumpAndSettle();
    expect(find.text(strings.browserColumnCards), findsOneWidget);
    expect(find.text('cardType'), findsNothing);
  });

  testWidgets('successful bulk operation exposes collection undo', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    expect(find.text('suspend cards completed'), findsOneWidget);
    expect(find.text('Undo suspend cards'), findsOneWidget);
    await tester.tap(find.text('Undo suspend cards'));
    await tester.pumpAndSettle();
    expect(controller.undoCalls, 1);
    expect(find.text('suspend cards undone'), findsOneWidget);
    expect(find.text('Redo suspend cards'), findsOneWidget);
    await tester.tap(find.text('Redo suspend cards'));
    await tester.pumpAndSettle();
    expect(controller.redoCalls, 1);
  });

  testWidgets('redo invalidation alone does not offer an older undo', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample())
      ..canUndo = true
      ..canRedo = true
      ..invalidateRedoWithoutEntry = true;
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(controller.canUndoCollectionOperation, isTrue);
    expect(controller.collectionUndoHasEntryAtCurrentGeneration, isFalse);
  });

  testWidgets('custom undo labels keep their name in localized feedback', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample())
      ..operationLabel = 'Review batch'
      ..customUndo = true;
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    expect(find.text('Custom: suspend cards completed'), findsNothing);
    expect(find.text('Custom: Review batch completed'), findsOneWidget);
    expect(find.text('Undo Custom: Review batch'), findsOneWidget);
  });

  testWidgets('Set Card Flag undo and redo labels use app localization', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample())
      ..operationLabel = 'Set Card Flag'
      ..customUndo = true;
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    expect(find.text('set card flag completed'), findsOneWidget);
    expect(find.text('Undo set card flag'), findsOneWidget);
    await tester.tap(find.text('Undo set card flag'));
    await tester.pumpAndSettle();
    expect(find.text('set card flag undone'), findsOneWidget);
    expect(find.text('Redo set card flag'), findsOneWidget);
    await tester.tap(find.text('Redo set card flag'));
    await tester.pumpAndSettle();
    expect(find.text('set card flag completed'), findsOneWidget);
    expect(find.text('Undo set card flag'), findsOneWidget);
  });

  testWidgets('unknown undo labels use localized generic feedback', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample())
      ..operationLabel = 'host custom operation';
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    expect(find.text('collection action completed'), findsOneWidget);
    expect(find.text('Undo collection action'), findsOneWidget);
    expect(find.text('host custom operation'), findsNothing);
  });

  testWidgets('an older bulk undo snackbar cannot undo a newer operation', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-bury')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SnackBarAction).first);
    await tester.pumpAndSettle();

    expect(controller.undoCalls, 0);
  });

  testWidgets('failed bulk undo leaves a reachable retry action', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    controller.failUndo = true;
    await tester.tap(find.text('Undo suspend cards'));
    await tester.pumpAndSettle();
    expect(
      find.text('The browser action could not be completed'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Undo suspend cards'), findsOneWidget);
  });

  testWidgets('failed bulk redo leaves a reachable retry action', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo suspend cards'));
    await tester.pumpAndSettle();

    controller.failRedo = true;
    await tester.tap(find.text('Redo suspend cards'));
    await tester.pumpAndSettle();
    expect(
      find.text('The browser action could not be completed'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Redo suspend cards'), findsOneWidget);
  });

  testWidgets('post-commit undo failure refreshes collection rows', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    final searchesBeforeUndo = controller.queries.length;
    controller.failUndoAfterCommit = true;
    await tester.tap(find.text('Undo suspend cards'));
    await tester.pumpAndSettle();

    expect(controller.queries, hasLength(searchesBeforeUndo + 1));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Redo suspend cards'), findsOneWidget);
  });

  testWidgets('post-commit redo failure refreshes collection rows', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample());
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo suspend cards'));
    await tester.pumpAndSettle();

    final searchesBeforeRedo = controller.queries.length;
    controller.failRedoAfterCommit = true;
    await tester.tap(find.text('Redo suspend cards'));
    await tester.pumpAndSettle();

    expect(controller.queries, hasLength(searchesBeforeRedo + 1));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Undo suspend cards'), findsOneWidget);
  });

  testWidgets('post-commit error still leaves the undo snackbar reachable', (
    tester,
  ) async {
    final controller = _UndoBulkController(_sample())..failAfterCommit = true;
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-suspend')));
    await tester.pumpAndSettle();

    expect(
      find.text('The browser action could not be completed'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Undo suspend cards'), findsOneWidget);
    await tester.tap(find.text('Undo suspend cards'));
    await tester.pumpAndSettle();
    expect(controller.undoCalls, 1);
  });

  testWidgets('sort menu preserves caller-projected active labels', (
    tester,
  ) async {
    final controller = _Controller(
      CardBrowserSnapshot(
        columns: const [
          CardBrowserColumn(type: BrowserColumn.tags, label: 'Custom tags'),
        ],
        rows: const [],
      ),
    );
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-sort-menu')));
    await tester.pumpAndSettle();

    expect(find.text('Custom tags'), findsOneWidget);
  });

  testWidgets('bulk delete refreshes rows and clears successful selection', (
    tester,
  ) async {
    final controller = _Controller(_sample())
      ..searchResult = CardBrowserSnapshot(
        columns: _sample().columns,
        rows: [
          CardBrowserRow(
            id: const BrowserRowId(42),
            cells: {'noteTags': 'chemistry', 'question': 'What is an atom?'},
          ),
        ],
      );
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();

    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-delete')));
    await tester.pumpAndSettle();

    expect(controller.bulkActions, isEmpty);
    await tester.tap(find.byKey(const ValueKey('browser-delete-confirm')));
    await tester.pumpAndSettle();
    expect(controller.bulkActions.single.$1, CardBrowserBulkAction.delete);
    expect(controller.bulkActions.single.$2, [const BrowserRowId(41)]);
    expect(controller.queries, ['']);
    expect(find.byKey(const ValueKey('browser-row-41')), findsNothing);
    expect(find.byKey(const ValueKey('browser-row-42')), findsOneWidget);
    expect(controller.selectedRows, isEmpty);
    expect(find.byKey(const ValueKey('browser-preview')), findsNothing);
  });

  testWidgets('no-op bulk delete preserves rows and selection without search', (
    tester,
  ) async {
    final controller = _Controller(_sample())..lastBulkActionChanged = false;
    await tester.pumpWidget(_app(controller, const Size(1000, 800)));
    await tester.pumpAndSettle();

    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-delete')));
    await tester.pumpAndSettle();

    expect(controller.bulkActions, isEmpty);
    await tester.tap(find.byKey(const ValueKey('browser-delete-confirm')));
    await tester.pumpAndSettle();
    expect(controller.bulkActions.single.$1, CardBrowserBulkAction.delete);
    expect(controller.queries, isEmpty);
    expect(controller.selectedRows, [const BrowserRowId(41)]);
    expect(find.byKey(const ValueKey('browser-row-41')), findsOneWidget);
  });

  testWidgets('controller replacement clears selection before new actions', (
    tester,
  ) async {
    final previousController = _Controller(_sample());
    const size = Size(1000, 800);
    await tester.pumpWidget(_app(previousController, size));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('browser-search')),
      'is:due',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey('browser-row-41')));
    await tester.pumpAndSettle();
    expect(previousController.selectedRows, [const BrowserRowId(41)]);

    final currentController = _Controller(
      CardBrowserSnapshot(
        columns: _sample().columns,
        rows: [
          CardBrowserRow(
            id: const BrowserRowId(99),
            cells: {'noteTags': 'recent', 'question': 'Newest result'},
          ),
        ],
      ),
    );
    await tester.pumpWidget(_app(currentController, size));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('browser-search')))
          .controller
          ?.text,
      isEmpty,
    );
    expect(currentController.selectionUpdates, [<BrowserRowId>[]]);
    expect(find.byKey(const ValueKey('browser-preview')), findsNothing);

    await tester.longPress(find.byKey(const ValueKey('browser-row-99')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Actions for selected cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('browser-bulk-delete')));
    await tester.pumpAndSettle();
    expect(currentController.bulkActions, isEmpty);
    await tester.tap(find.byKey(const ValueKey('browser-delete-confirm')));
    await tester.pumpAndSettle();
    expect(currentController.bulkActions.single.$2, [const BrowserRowId(99)]);
  });

  testWidgets('wide and narrow layouts fit the available viewport', (
    tester,
  ) async {
    for (final size in [
      const Size(320, 568),
      const Size(568, 320),
      const Size(768, 768),
      const Size(1280, 800),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_app(_Controller(_sample()), size));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(
          ValueKey(
            size.width < 700 ? 'browser-layout-narrow' : 'browser-layout-wide',
          ),
        ),
        findsOneWidget,
      );
      if (size.width >= 700) {
        expect(
          tester.getRect(find.byType(ListView)).bottom,
          closeTo(size.height, 1),
        );
      }
    }
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
    'compact Card Browser keeps toolbar controls within the viewport',
    (tester) async {
      const size = Size(320, 568);
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(_app(_Controller(_sample()), size));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('browser-manage-columns')),
        findsOneWidget,
      );
      final actionKeys = [
        const ValueKey('browser-manage-columns'),
        const ValueKey('browser-save-search'),
        const ValueKey('browser-sort-menu'),
      ];
      for (final key in actionKeys) {
        final rect = tester.getRect(find.byKey(key));
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(size.width));
        expect(rect.top, greaterThanOrEqualTo(0));
        expect(rect.bottom, lessThanOrEqualTo(size.height));
      }
      final strings = await AppLocalizations.delegate.load(const Locale('en'));
      await tester.tap(find.byKey(const ValueKey('browser-sort-menu')));
      await tester.pumpAndSettle();
      expect(find.text(strings.browserSortNoOrdering), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'resizing across the browser breakpoint keeps row scroll and selection',
    (tester) async {
      const size = Size(600, 800);
      const selectedId = 20;
      await tester.binding.setSurfaceSize(size);
      final controller = _Controller(
        CardBrowserSnapshot(
          columns: _sample().columns,
          rows: [
            for (var id = 1; id <= 30; id++)
              CardBrowserRow(
                id: BrowserRowId(id),
                cells: {'noteTags': 'tag $id', 'question': 'Question $id'},
              ),
          ],
        ),
      );
      await tester.pumpWidget(_app(controller, size));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('browser-layout-narrow')),
        findsOneWidget,
      );

      final selectedRow = find.byKey(const ValueKey('browser-row-$selectedId'));
      await tester.scrollUntilVisible(
        selectedRow,
        240,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.longPress(selectedRow);
      await tester.pumpAndSettle();
      final narrowScrollOffset = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;
      expect(narrowScrollOffset, greaterThan(0));
      expect(
        tester
            .getSemantics(selectedRow)
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );

      await tester.binding.setSurfaceSize(const Size(800, 800));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('browser-layout-wide')), findsOneWidget);
      final wideScrollOffset = tester
          .state<ScrollableState>(
            find.descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            ),
          )
          .position
          .pixels;
      expect(wideScrollOffset, greaterThan(0));
      expect(find.byKey(const ValueKey('browser-edit')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets('empty search resets scroll before a later result set', (
    tester,
  ) async {
    const size = Size(600, 800);
    await tester.binding.setSurfaceSize(size);
    final columns = _sample().columns;
    final populated = CardBrowserSnapshot(
      columns: columns,
      rows: [
        for (var id = 1; id <= 30; id++)
          CardBrowserRow(
            id: BrowserRowId(id),
            cells: {'noteTags': 'tag $id', 'question': 'Question $id'},
          ),
      ],
    );
    final controller = _Controller(populated);
    await tester.pumpWidget(_app(controller, size));
    await tester.pumpAndSettle();
    final row = find.byKey(const ValueKey('browser-row-30'));
    await tester.scrollUntilVisible(
      row,
      240,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    final listScrollable = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    expect(
      tester.state<ScrollableState>(listScrollable).position.pixels,
      greaterThan(0),
    );

    controller.searchResult = CardBrowserSnapshot(
      columns: columns,
      rows: const [],
    );
    await tester.enterText(
      find.byKey(const ValueKey('browser-search')),
      'none',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('browser-row-30')), findsNothing);

    await tester.binding.setSurfaceSize(const Size(800, 800));
    await tester.pumpAndSettle();
    controller.searchResult = populated;
    await tester.enterText(
      find.byKey(const ValueKey('browser-search')),
      'many',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('browser-layout-wide')), findsOneWidget);
    expect(find.byKey(const ValueKey('browser-row-1')), findsOneWidget);
    expect(tester.state<ScrollableState>(listScrollable).position.pixels, 0);
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
    'wide results and headings scroll in short landscape with keyboard',
    (tester) async {
      const size = Size(768, 320);
      await tester.binding.setSurfaceSize(size);
      final snapshot = CardBrowserSnapshot(
        columns: _sample().columns,
        rows: [
          for (var id = 1; id <= 12; id++)
            CardBrowserRow(
              id: BrowserRowId(id),
              cells: {'noteTags': 'tag $id', 'question': 'Question $id'},
            ),
        ],
      );
      await tester.pumpWidget(
        _app(
          _Controller(snapshot),
          size,
          viewInsets: const EdgeInsets.only(bottom: 180),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('browser-layout-wide')), findsOneWidget);
      final heading = find.byKey(const ValueKey('browser-heading-noteTags'));
      final row = find.byKey(const ValueKey('browser-row-1'));
      final results = find.byKey(
        const ValueKey('browser-short-wide-results-scroll'),
      );
      await tester.ensureVisible(heading);
      expect(heading, findsOneWidget);
      final headingTopBeforeDrag = tester.getTopLeft(heading).dy;
      await tester.drag(results, const Offset(0, -40));
      await tester.drag(results, const Offset(0, -40));
      await tester.pumpAndSettle();
      expect(row, findsOneWidget);
      final viewport = tester.getRect(results);
      final headingTopAfterDrag = tester.getTopLeft(heading).dy;
      final rowRect = tester.getRect(row);
      expect(headingTopAfterDrag, lessThan(headingTopBeforeDrag));
      expect(rowRect.top, lessThan(viewport.bottom));
      expect(rowRect.bottom, greaterThan(viewport.top));
      await tester.drag(results, const Offset(0, -60));
      await tester.pumpAndSettle();
      final separator = find.byKey(const ValueKey('browser-row-separator-0'));
      await tester.ensureVisible(separator);
      final separatorRect = tester.getRect(separator);
      expect(separatorRect.top, greaterThanOrEqualTo(viewport.top));
      expect(separatorRect.bottom, lessThanOrEqualTo(viewport.bottom));
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets(
    'search history shares its scroll with short-height browser controls',
    (tester) async {
      const size = Size(568, 320);
      await tester.binding.setSurfaceSize(size);
      final controller = _Controller(_sample())
        ..searchHistory = [
          for (var index = 0; index < 8; index++)
            BrowserSearchHistoryEntry(query: 'history$index'),
        ];
      await tester.pumpWidget(
        _app(controller, size, viewInsets: const EdgeInsets.only(bottom: 180)),
      );
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('browser-search'));
      await tester.ensureVisible(search);
      await tester.ensureVisible(search);
      await tester.tap(search);
      await tester.pumpAndSettle();

      final showMore = find.byKey(const ValueKey('browser-history-toggle'));
      await tester.ensureVisible(showMore);
      await tester.tap(showMore);
      await tester.pumpAndSettle();

      final firstEdit = find.byKey(const ValueKey('browser-history-edit-0'));
      await tester.ensureVisible(firstEdit);
      final lastEdit = find.byKey(const ValueKey('browser-history-edit-7'));
      await tester.ensureVisible(lastEdit);
      await tester.tap(lastEdit);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(search).controller!.text, 'history7');
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(null);
    },
  );

  testWidgets('expanded search history actions wrap at large text', (
    tester,
  ) async {
    const size = Size(320, 568);
    await tester.binding.setSurfaceSize(size);
    final controller = _Controller(_sample())
      ..searchHistory = [
        for (var index = 0; index < 8; index++)
          BrowserSearchHistoryEntry(query: 'history$index'),
      ];
    await tester.pumpWidget(
      _app(controller, size, textScaler: const TextScaler.linear(2)),
    );
    await tester.pumpAndSettle();

    final search = find.byKey(const ValueKey('browser-search'));
    await tester.ensureVisible(search);
    await tester.tap(search);
    await tester.pumpAndSettle();
    final toggle = find.byKey(const ValueKey('browser-history-toggle'));
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    final clear = find.byKey(const ValueKey('browser-history-clear'));
    await tester.ensureVisible(clear);
    final actionGroup = find.byKey(const ValueKey('browser-history-actions'));
    final historyCard = find.byKey(const ValueKey('browser-search-history'));
    expect(
      tester.getRect(actionGroup).width,
      tester.getRect(historyCard).width - 32,
    );
    expect(tester.getRect(clear).right, tester.getRect(actionGroup).right);
    for (final action in [toggle, clear]) {
      final rect = tester.getRect(action);
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(size.width));
    }
    expect(
      find.byKey(const ValueKey('browser-history-entry-7')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('mouse history selection stays active through pointer up', (
    tester,
  ) async {
    final controller = _Controller(_sample())
      ..searchHistory = [BrowserSearchHistoryEntry(query: 'tag:mouse-history')];
    await tester.pumpWidget(_app(controller, const Size(568, 640)));
    await tester.pumpAndSettle();

    final search = find.byKey(const ValueKey('browser-search'));
    await tester.tap(search);
    await tester.pumpAndSettle();
    final edit = find.byKey(const ValueKey('browser-history-edit-0'));
    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.down(tester.getCenter(edit));
    await tester.pump();
    expect(
      find.byKey(const ValueKey('browser-search-history')),
      findsOneWidget,
    );
    await gesture.up();
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(search).controller!.text,
      'tag:mouse-history',
    );
    expect(find.byKey(const ValueKey('browser-search-history')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed search retry stays reachable above a keyboard inset', (
    tester,
  ) async {
    const size = Size(568, 320);
    await tester.binding.setSurfaceSize(size);
    final controller = _Controller(_sample())
      ..searchError = StateError('Temporary search failure');
    await tester.pumpWidget(
      _app(controller, size, viewInsets: const EdgeInsets.only(bottom: 180)),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('browser-search')), 'bio');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    final retry = find.byKey(const ValueKey('browser-search-retry'));
    expect(retry, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(retry);
    controller.searchError = null;
    await tester.tap(retry);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('browser-row-41')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets('wide tables keep many columns readable with horizontal scroll', (
    tester,
  ) async {
    const size = Size(1200, 800);
    final columns = BrowserColumn.values
        .map((type) => CardBrowserColumn(type: type, label: type.key))
        .toList();
    await tester.pumpWidget(
      _app(
        _Controller(
          CardBrowserSnapshot(
            columns: columns,
            rows: [
              CardBrowserRow(
                id: const BrowserRowId(1),
                cells: {
                  for (final type in BrowserColumn.values) type.key: type.key,
                },
              ),
            ],
          ),
        ),
        size,
      ),
    );
    await tester.pumpAndSettle();

    final lastHeading = find.byKey(
      const ValueKey('browser-heading-originalPosition'),
    );
    expect(tester.getTopLeft(lastHeading).dx, greaterThan(size.width));

    final horizontalScroll = find.byKey(
      const ValueKey('browser-wide-horizontal-scroll'),
    );
    await tester.drag(horizontalScroll, const Offset(-3000, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(lastHeading).dx, lessThan(size.width));
    expect(tester.takeException(), isNull);
  });
}

Widget _app(
  _Controller controller,
  Size size, {
  Locale? locale,
  ThemeData? theme,
  Int64? launchDeckId,
  TextScaler textScaler = TextScaler.noScaling,
  EdgeInsets viewInsets = EdgeInsets.zero,
}) => MaterialApp(
  locale: locale,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: textScaler),
    child: child!,
  ),
  theme: theme,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaQuery(
    data: MediaQueryData(
      size: size,
      textScaler: textScaler,
      viewInsets: viewInsets,
    ),
    child: CardBrowserScreen(
      controller: controller,
      launchDeckId: launchDeckId,
    ),
  ),
);

CardBrowserSnapshot _sample() => CardBrowserSnapshot(
  columns: [
    CardBrowserColumn(type: BrowserColumn.tags, label: 'Tags'),
    CardBrowserColumn(type: BrowserColumn.question, label: 'Question'),
  ],
  rows: [
    CardBrowserRow(
      id: const BrowserRowId(41),
      cells: {'noteTags': 'biology', 'question': 'What is a cell?'},
    ),
    CardBrowserRow(
      id: const BrowserRowId(42),
      cells: {'noteTags': 'chemistry', 'question': 'What is an atom?'},
    ),
  ],
);

class _Controller
    implements
        CardBrowserController,
        CardBrowserModeController,
        CardBrowserSearchRequestController,
        CardBrowserSearchHistoryController,
        CardBrowserSearchHistoryDisplayController,
        CardBrowserSearchFilterOptionsController,
        CardBrowserAdvancedSearchController,
        CardBrowserBulkMarkController,
        CardBrowserBulkFlagController,
        CardBrowserBulkActionOutcomeController,
        CardBrowserDeletePreviewController {
  _Controller(this.snapshot);

  CardBrowserSnapshot snapshot;
  Completer<CardBrowserSnapshot>? searchCompleter;
  Completer<CardBrowserSnapshot>? sortCompleter;
  CardBrowserSnapshot? searchResult;
  Object? searchError;
  String? searchErrorQuery;
  Object? searchQueryError;
  Object? historyRestoreError;
  Completer<BrowserSearchRequest>? historyRestoreCompleter;
  Object? loadError;
  int loadCalls = 0;
  final queries = <String>[];
  final sortedColumns = <BrowserColumn>[];
  final openedColumnOptions = <BrowserColumn>[];
  List<BrowserColumn>? savedColumns;
  int manageColumnsCount = 0;
  final selectedRows = <BrowserRowId>[];
  final selectionUpdates = <List<BrowserRowId>>[];
  final previewed = <BrowserRowId>[];
  final edited = <BrowserRowId>[];
  final bulkActions = <(CardBrowserBulkAction, List<BrowserRowId>)>[];
  @override
  bool lastBulkActionChanged = true;
  final markedRows = <List<BrowserRowId>>[];
  final flaggedRows = <(BrowserRowId, PreviewerFlag)>[];
  Object? bulkMarkError;
  final modeChanges = <BrowserColumnMode>[];
  List<BrowserSavedSearch> savedSearches = [];
  Object? savedSearchLoadError;
  List<BrowserSearchHistoryEntry> searchHistory = [];
  List<CardBrowserSearchHistoryDisplayItem> historyDisplayItems = [];
  final submittedRequests = <BrowserSearchRequest>[];

  @override
  Future<CardBrowserSnapshot> load() async {
    loadCalls++;
    final error = loadError;
    if (error != null) {
      loadError = null;
      throw error;
    }
    return snapshot;
  }

  @override
  Future<CardBrowserSnapshot> search(String query) {
    queries.add(query);
    final error = query == searchErrorQuery ? searchQueryError : searchError;
    if (error != null) return Future.error(error);
    return searchCompleter?.future ?? Future.value(searchResult ?? snapshot);
  }

  @override
  Future<CardBrowserSnapshot> searchRequest(BrowserSearchRequest request) {
    submittedRequests.add(request);
    queries.add(request.query);
    final error = request.query == searchErrorQuery
        ? searchQueryError
        : searchError;
    if (error != null) return Future.error(error);
    return searchCompleter?.future ?? Future.value(searchResult ?? snapshot);
  }

  @override
  Future<List<BrowserSearchHistoryEntry>> loadSearchHistory() async =>
      List.of(searchHistory);

  @override
  Future<List<CardBrowserSearchHistoryDisplayItem>>
  loadSearchHistoryDisplayItems(
    List<BrowserSearchHistoryEntry> entries,
  ) async => historyDisplayItems.isEmpty
      ? [
          for (final entry in entries)
            (
              searchString: entry.query.isEmpty ? null : entry.query,
              includesStructuredFilters: false,
            ),
        ]
      : List.of(historyDisplayItems);

  @override
  Future<BrowserSearchRequest> restoreSearchHistoryEntry(
    BrowserSearchHistoryEntry entry,
  ) {
    final error = historyRestoreError;
    if (error != null) return Future.error(error);
    return historyRestoreCompleter?.future ??
        Future.value(
          BrowserSearchRequest(
            query: entry.query,
            filters: BrowserSearchFilters(tags: entry.tags),
          ),
        );
  }

  @override
  Future<void> removeSearchHistoryEntry(BrowserSearchHistoryEntry entry) async {
    searchHistory.remove(entry);
  }

  @override
  Future<void> clearSearchHistory() async => searchHistory.clear();

  @override
  Future<CardBrowserSearchFilterOptions> loadSearchFilterOptions() async =>
      CardBrowserSearchFilterOptions(
        decks: [BrowserDeckNameId(name: 'Default', id: BigInt.one)],
        noteTypes: [BrowserNoteTypeNameId(name: 'Basic', id: BigInt.from(2))],
        tags: const ['biology', 'cell'],
      );

  @override
  Future<List<String>> loadSearchFieldNames() async => const ['Front', 'Back'];

  @override
  Future<List<BrowserSavedSearch>> loadSavedSearches() async {
    final error = savedSearchLoadError;
    if (error != null) throw error;
    return List.of(savedSearches);
  }

  @override
  Future<(bool, List<BrowserSavedSearch>)> addSavedSearch(
    BrowserSavedSearch savedSearch,
  ) async {
    if (savedSearches.any((saved) => saved.name == savedSearch.name)) {
      return (false, List.of(savedSearches));
    }
    final normalized = savedSearch.normalize();
    savedSearches = [...savedSearches, normalized]
      ..sort((left, right) => left.name.compareTo(right.name));
    return (true, List.of(savedSearches));
  }

  @override
  Future<(bool, List<BrowserSavedSearch>)> deleteSavedSearch(
    String name,
  ) async {
    final updated = savedSearches.where((saved) => saved.name != name).toList();
    if (updated.length == savedSearches.length) return (false, updated);
    savedSearches = updated;
    return (true, List.of(savedSearches));
  }

  @override
  Future<CardBrowserSnapshot> updateSort(BrowserSortType sortType) async {
    sortedColumns.add(
      BrowserColumn.fromColumnKey(
        (sortType as BrowserSortCollectionOrdering).key,
      ),
    );
    final completer = sortCompleter;
    if (completer != null) return completer.future;
    return CardBrowserSnapshot(
      columns: snapshot.columns,
      rows: snapshot.rows,
      sortType: sortType,
    );
  }

  @override
  Future<CardBrowserSnapshot> updateMode(BrowserColumnMode mode) async {
    modeChanges.add(mode);
    snapshot = CardBrowserSnapshot(
      columns: snapshot.columns,
      rows: snapshot.rows,
      sortType: snapshot.sortType,
      mode: mode,
    );
    return snapshot;
  }

  @override
  Future<void> openColumnOptions(BrowserColumn column) async =>
      openedColumnOptions.add(column);

  @override
  Future<void> manageColumns() async => manageColumnsCount++;

  @override
  Future<void> saveColumns(List<BrowserColumn> columns) async {
    savedColumns = List.of(columns);
  }

  @override
  Future<void> updateSelection(List<BrowserRowId> rows) async {
    selectionUpdates.add(List.of(rows));
    selectedRows
      ..clear()
      ..addAll(rows);
  }

  @override
  Future<void> preview(BrowserRowId rowId) async => previewed.add(rowId);

  @override
  Future<void> edit(BrowserRowId rowId) async => edited.add(rowId);

  @override
  bool Function() captureSnapshotOwner(CardBrowserSnapshot snapshot) =>
      () => true;

  @override
  Future<BrowserDeletePlan> prepareBrowserDelete(
    CardBrowserSnapshot snapshot,
    List<BrowserRowId> rows,
    bool Function() isCurrent,
  ) async {
    final selected = List<BrowserRowId>.unmodifiable(rows);
    var used = false;
    return BrowserDeletePlan(
      noteCount: selected.length,
      selectedCardCount: selected.length,
      affectedCardCount: selected.length,
      sampleNoteIds: const [],
      isOwnerCurrent: () => true,
      apply: () async {
        if (used || !isCurrent()) throw StateError('stale deletion');
        used = true;
        await performBulkAction(CardBrowserBulkAction.delete, selected);
        return BrowserDeleteReceipt(
          changed: lastBulkActionChanged,
          current: isCurrent(),
          persistenceConfirmed: true,
        );
      },
    );
  }

  @override
  Future<void> performBulkAction(
    CardBrowserBulkAction action,
    List<BrowserRowId> rows,
  ) async {
    bulkActions.add((action, List.of(rows)));
  }

  @override
  Future<void> performBulkMarkAction(List<BrowserRowId> rows) async {
    final error = bulkMarkError;
    if (error != null) throw error;
    markedRows.add(List.unmodifiable(rows));
  }

  @override
  Future<void> performBulkFlagAction(
    List<BrowserRowId> rows,
    PreviewerFlag flag,
  ) async {
    flaggedRows.addAll(rows.map((row) => (row, flag)));
  }
}

final class _UnconfirmedSavedSearchController extends _Controller {
  _UnconfirmedSavedSearchController(super.snapshot);

  int addCalls = 0;

  @override
  Future<(bool, List<BrowserSavedSearch>)> addSavedSearch(
    BrowserSavedSearch savedSearch,
  ) async {
    addCalls++;
    await super.addSavedSearch(savedSearch);
    throw const BrowserSavedSearchPersistenceUnconfirmed();
  }
}

final class _HeldSavedSearchController extends _Controller {
  _HeldSavedSearchController(super.snapshot);

  final release = Completer<void>();
  int addCalls = 0;

  @override
  Future<(bool, List<BrowserSavedSearch>)> addSavedSearch(
    BrowserSavedSearch savedSearch,
  ) async {
    addCalls++;
    await release.future;
    return super.addSavedSearch(savedSearch);
  }
}

final class _CardInfoController extends _Controller
    implements CardBrowserCardInfoController {
  _CardInfoController(super.snapshot);

  final requestedCardIds = <BigInt>[];

  @override
  Future<CardInfoData?> loadCardInfo(BigInt cardId) async {
    requestedCardIds.add(cardId);
    return null;
  }
}

final class _PreviewController extends _Controller
    implements CardBrowserPreviewController {
  _PreviewController(super.snapshot);

  List<BrowserRowId> requestedSelection = const [];

  @override
  Future<CardBrowserPreviewSession> loadPreview({
    required List<BrowserRowId> selectedRows,
  }) async {
    requestedSelection = selectedRows;
    return CardBrowserPreviewSession(
      cards: [
        CardBrowserPreviewCard(
          id: BigInt.from(snapshot.rows.first.id.value),
          questionHtml: '<p>Question from active collection</p>',
          answerHtml: '<p>Answer from active collection</p>',
        ),
      ],
      currentIndex: 0,
    );
  }
}

final class _UndoBulkController extends _Controller
    implements CardBrowserCollectionUndoController {
  _UndoBulkController(super.snapshot);

  int generation = 0;
  String operationLabel = 'suspendCards';
  int undoCalls = 0;
  int redoCalls = 0;
  bool canUndo = false;
  bool canRedo = false;
  bool hasCurrentEntry = false;
  bool customUndo = false;
  bool customRedo = false;
  bool failAfterCommit = false;
  bool failUndo = false;
  bool failRedo = false;
  bool failUndoAfterCommit = false;
  bool failRedoAfterCommit = false;
  bool invalidateRedoWithoutEntry = false;

  @override
  bool get canUndoCollectionOperation => canUndo;

  @override
  bool get canRedoCollectionOperation => canRedo;

  @override
  String? get collectionUndoLabel => canUndo ? operationLabel : null;

  @override
  String? get collectionRedoLabel => canRedo ? operationLabel : null;

  @override
  int get collectionUndoGeneration => generation;

  @override
  bool get collectionUndoHasEntryAtCurrentGeneration => hasCurrentEntry;

  @override
  bool get collectionUndoIsCustom => customUndo;

  @override
  bool get collectionRedoIsCustom => customRedo;

  @override
  Future<void> performBulkAction(
    CardBrowserBulkAction action,
    List<BrowserRowId> rows,
  ) async {
    if (invalidateRedoWithoutEntry) {
      canRedo = false;
      hasCurrentEntry = false;
      generation++;
      return;
    }
    await super.performBulkAction(action, rows);
    canUndo = true;
    hasCurrentEntry = true;
    generation++;
    if (failAfterCommit) throw StateError('flush failure after commit');
  }

  @override
  Future<void> undoLastCollectionOperation() async {
    if (failUndo) throw StateError('injected undo failure');
    undoCalls++;
    customRedo = customUndo;
    canUndo = false;
    hasCurrentEntry = false;
    canRedo = true;
    generation++;
    if (failUndoAfterCommit) {
      throw StateError('injected flush failure after undo commit');
    }
  }

  @override
  Future<void> redoLastCollectionOperation() async {
    if (failRedo) throw StateError('injected redo failure');
    redoCalls++;
    customUndo = customRedo;
    canUndo = true;
    hasCurrentEntry = true;
    canRedo = false;
    generation++;
    if (failRedoAfterCommit) {
      throw StateError('injected flush failure after redo commit');
    }
  }
}

class _EditorController extends _Controller
    implements
        CardBrowserNewNoteEditorController,
        CardBrowserNoteUpdateUndoController {
  _EditorController(super.snapshot);

  final resolvedRows = <BrowserRowId>[];
  int refreshCalls = 0;
  int newNoteSaveCalls = 0;
  bool canUndo = false;
  bool collectionClosed = false;
  bool invalidateUndoOnSort = false;
  bool failUndo = false;
  bool pendingUndoActive = false;
  Completer<void>? pendingUndo;
  int undoCalls = 0;

  @override
  bool get canUndoNoteUpdate {
    if (collectionClosed) throw StateError('collection closed');
    return canUndo;
  }

  @override
  bool get noteUpdateUndoPending => pendingUndoActive;

  @override
  Future<Int64> resolveNoteIdForRow(BrowserRowId rowId) async {
    resolvedRows.add(rowId);
    return Int64.parseInt(rowId.bigValue.toString());
  }

  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) async =>
      NoteEditorContent(labels: const ['Front'], values: const ['front']);

  @override
  Future<NewNoteEditorDraft> loadNewNote() async => NewNoteEditorDraft(
    notetypeId: Int64.ONE,
    deckId: Int64.ONE,
    content: NoteEditorContent(labels: const ['Front'], values: const ['']),
  );

  @override
  Future<NewNoteEditorDraft> changeNewNoteType({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
  }) => Future.error(UnimplementedError());

  @override
  Future<List<NewNoteEditorDeck>> loadSelectableDecks() async => [
    NewNoteEditorDeck(id: Int64.ONE, name: 'Default'),
  ];

  @override
  Future<NoteFieldsCheckResult> validateNewNote(
    Int64 notetypeId,
    List<String> fields,
  ) async => const NoteFieldsCheckSuccess();

  @override
  Future<int> saveNewNote({
    required NewNoteEditorDraft draft,
    required List<String> fields,
    required List<String> tags,
  }) async {
    newNoteSaveCalls++;
    return 1;
  }

  @override
  Future<void> saveNote(
    Int64 noteId,
    List<String> fields,
    List<String> tags,
  ) async {
    canUndo = true;
  }

  @override
  Future<CardBrowserSnapshot> updateSort(BrowserSortType sortType) async {
    final result = await super.updateSort(sortType);
    if (invalidateUndoOnSort) canUndo = false;
    return result;
  }

  @override
  Future<CardBrowserSnapshot> refresh() async {
    refreshCalls++;
    return snapshot;
  }

  @override
  Future<void> undoLastNoteUpdate() async {
    undoCalls++;
    pendingUndoActive = true;
    try {
      if (failUndo) throw StateError('replay failed');
      await pendingUndo?.future;
      canUndo = false;
    } finally {
      pendingUndoActive = false;
    }
  }
}

final class _DeckSelectionController extends _Controller
    implements CardBrowserDeckSelectionController {
  _DeckSelectionController(
    super.snapshot, {
    this.selectedDeckName = 'Wide deck',
  });

  Int64? launchDeckId;
  Int64 selectedDeckId = Int64.ZERO;
  String selectedDeckName;
  Completer<String?>? selectedDeckNameCompleter;
  int selectedDeckNameCalls = 0;
  int initializeCalls = 0;
  final selectionCalls = <Int64?>[];

  @override
  Future<void> initializeBrowser({required Int64? launchDeckId}) async {
    initializeCalls++;
    this.launchDeckId = launchDeckId;
    selectedDeckId = launchDeckId ?? Int64.ONE;
  }

  @override
  Future<Int64?> loadSelectedBrowserDeck() async =>
      selectedDeckId == Int64.ZERO ? null : selectedDeckId;

  @override
  Future<String?> loadSelectedBrowserDeckName() {
    selectedDeckNameCalls++;
    return selectedDeckNameCompleter?.future ??
        Future.value(selectedDeckId == Int64.ZERO ? null : selectedDeckName);
  }

  @override
  Future<CardBrowserSnapshot> selectBrowserDeck(Int64? deckId) async {
    selectionCalls.add(deckId);
    selectedDeckId = deckId ?? Int64.ZERO;
    return snapshot;
  }

  @override
  Future<CardBrowserSearchFilterOptions> loadSearchFilterOptions() async =>
      CardBrowserSearchFilterOptions(
        decks: [
          BrowserDeckNameId(
            name: 'Wide deck',
            id: BigInt.parse('9007199254740995'),
          ),
        ],
        noteTypes: const [],
        tags: const [],
      );
}

final class _UndoModeController extends _Controller
    implements CardBrowserNoteUpdateUndoController {
  _UndoModeController(super.snapshot);

  bool canUndo = true;

  @override
  bool get canUndoNoteUpdate => canUndo;

  @override
  bool get noteUpdateUndoPending => false;

  @override
  Future<void> undoLastNoteUpdate() async {
    canUndo = false;
  }

  @override
  Future<CardBrowserSnapshot> updateMode(BrowserColumnMode mode) async {
    canUndo = false;
    throw StateError('mode update failed after collection invalidation');
  }
}
