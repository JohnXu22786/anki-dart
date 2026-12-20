/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/empty_cards_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    as card_rendering;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';

import 'dart:ui' show CheckedState;

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Core report note links open Card Browser by note ID', (
    tester,
  ) async {
    final provider = _FakeEmptyCardsProvider(
      report: card_rendering.EmptyCardsReport(
        report:
            '<ol><li class="allempty">[anki:nid:12345] 1 empty card</li></ol>',
      ),
    );
    String? search;
    await tester.pumpWidget(
      _app(provider, onSearch: (query) => search = query),
    );
    await tester.tap(find.text('Open Empty Cards'));
    await tester.pumpAndSettle();

    expect(find.text('12345'), findsOneWidget);
    expect(find.textContaining('<ol>'), findsNothing);
    expect(find.textContaining('empty card'), findsOneWidget);
    await tester.tap(find.text('12345'));

    expect(search, 'nid:12345');
  });

  testWidgets('loads the Core report and shows empty state without delete', (
    tester,
  ) async {
    final provider = _FakeEmptyCardsProvider();
    final result = Completer<card_rendering.EmptyCardsReport>();
    provider.loadResult = result.future;
    await tester.pumpWidget(_app(provider));
    await tester.tap(find.text('Open Empty Cards'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Looking for empty cards…'), findsOneWidget);
    result.complete(card_rendering.EmptyCardsReport());
    await tester.pumpAndSettle();

    expect(find.text('No empty cards were found.'), findsOneWidget);
    expect(find.text('Delete empty cards'), findsNothing);
    expect(provider.deleteCalls, 0);
  });

  testWidgets('preserves notes on confirmation and returns delete count', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final provider = _FakeEmptyCardsProvider(
      report: card_rendering.EmptyCardsReport(
        report: 'Found two empty cards.',
        notes: [
          card_rendering.EmptyCardsReport_NoteWithEmptyCards(
            noteId: Int64(42),
            cardIds: [Int64(1), Int64(2)],
            willDeleteNote: true,
          ),
        ],
      ),
    );
    int? result;
    await tester.pumpWidget(
      _app(provider, onResult: (value) => result = value, textScaleFactor: 2),
    );
    await tester.tap(find.text('Open Empty Cards'));
    await tester.pumpAndSettle();

    expect(find.text('Found two empty cards.'), findsOneWidget);
    expect(find.text('Note 42: 2 empty cards'), findsOneWidget);
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    expect(find.text('Note 42: 2 empty cards'), findsOneWidget);
    expect(find.text('Delete empty cards (1): 2'), findsOneWidget);
    expect(find.text('Delete empty cards (1)'), findsOneWidget);
    await tester.tap(find.text('Delete empty cards (1)'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<AlertDialog>(find.byType(AlertDialog)).scrollable,
      isTrue,
    );
    expect(find.text('Delete empty cards (1)'), findsNWidgets(2));
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Keep one card for notes with no valid cards'),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Keep one card for notes with no valid cards'),
      ),
    );
    final confirmAction = find
        .descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Delete empty cards'),
        )
        .last;
    await tester.ensureVisible(confirmAction);
    expect(
      tester
          .getRect(confirmAction)
          .overlaps(tester.getRect(find.byType(AlertDialog))),
      isTrue,
    );
    expect(find.byIcon(Icons.check_box), findsOneWidget);
    final preserveSemantics = tester
        .getSemantics(find.byKey(const Key('confirm-preserve-notes')))
        .getSemanticsData();
    expect(
      preserveSemantics.label,
      'Keep one card for notes with no valid cards',
    );
    expect(preserveSemantics.flagsCollection.isChecked, CheckedState.isTrue);
    expect(provider.deleteCalls, 0);
    await tester.tap(confirmAction);
    await tester.pumpAndSettle();

    expect(provider.deleteCalls, 1);
    expect(provider.preserveNotes, isTrue);
    expect(result, 1);
  });

  testWidgets('canceling Empty Cards delete leaves collection untouched', (
    tester,
  ) async {
    final provider = _FakeEmptyCardsProvider(
      report: card_rendering.EmptyCardsReport(
        notes: [
          card_rendering.EmptyCardsReport_NoteWithEmptyCards(
            noteId: Int64(42),
            cardIds: [Int64(1)],
          ),
        ],
      ),
    );
    await tester.pumpWidget(_app(provider));
    await tester.tap(find.text('Open Empty Cards'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Delete empty cards (1)'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    final preserveSemantics = tester
        .getSemantics(find.byKey(const Key('confirm-preserve-notes')))
        .getSemanticsData();
    expect(
      preserveSemantics.label,
      'Keep one card for notes with no valid cards',
    );
    expect(preserveSemantics.flagsCollection.isChecked, CheckedState.isFalse);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(provider.deleteCalls, 0);
  });

  testWidgets('preserving the last empty card does not show an empty report', (
    tester,
  ) async {
    final provider = _FakeEmptyCardsProvider(
      report: card_rendering.EmptyCardsReport(
        notes: [
          card_rendering.EmptyCardsReport_NoteWithEmptyCards(
            noteId: Int64(42),
            cardIds: [Int64(1)],
            willDeleteNote: true,
          ),
        ],
      ),
    );
    await tester.pumpWidget(_app(provider));
    await tester.tap(find.text('Open Empty Cards'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();

    expect(find.text('No empty cards were found.'), findsNothing);
    expect(find.text('Note 42: 1 empty cards'), findsOneWidget);
    expect(find.text('Delete empty cards (0): '), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsNothing);
  });

  testWidgets('a stale deletion reloads without repeating the write', (
    tester,
  ) async {
    final provider = _FakeEmptyCardsProvider()..rejectDelete = true;
    provider.loadResult = Future.value(
      card_rendering.EmptyCardsReport(
        notes: [
          card_rendering.EmptyCardsReport_NoteWithEmptyCards(
            noteId: Int64(42),
            cardIds: [Int64(1)],
          ),
        ],
      ),
    );
    await tester.pumpWidget(_app(provider));
    await tester.tap(find.text('Open Empty Cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete empty cards').last);
    await tester.pumpAndSettle();
    expect(provider.deleteCalls, 1);
    expect(provider.loadCalls, 2);
    expect(find.text('No empty cards were found.'), findsOneWidget);
  });

  testWidgets(
    'a covered Empty Cards completion leaves the covering route alone',
    (tester) async {
      final delete = Completer<int>();
      final provider = _FakeEmptyCardsProvider(
        report: card_rendering.EmptyCardsReport(
          notes: [
            card_rendering.EmptyCardsReport_NoteWithEmptyCards(
              noteId: Int64(42),
              cardIds: [Int64(1)],
            ),
          ],
        ),
      )..deleteResult = delete.future;
      final counts = <int>[];
      await tester.pumpWidget(_app(provider, onResult: counts.add));
      await tester.tap(find.text('Open Empty Cards'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete empty cards'));
      // Let the confirmation dialog finish its exit transition without waiting
      // for the deletion spinner, which runs until delete.complete below.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(provider.deleteCalls, 1);
      expect(counts, isEmpty);

      final navigator = _navigatorKey.currentState!;
      unawaited(
        navigator.push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Covering page')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Covering page').hitTestable(), findsOneWidget);

      delete.complete(1);
      await tester.pumpAndSettle();
      expect(find.text('Covering page').hitTestable(), findsOneWidget);
      expect(counts, isEmpty);
      expect(provider.deleteCalls, 1);

      navigator.pop();
      await tester.pumpAndSettle();
      expect(find.text('1 empty cards deleted.'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Done'));
      await tester.pumpAndSettle();
      expect(find.text('Open Empty Cards'), findsOneWidget);
      expect(counts, [1]);
      expect(provider.deleteCalls, 1);
    },
  );

  testWidgets('provider replacement drops a covered completion', (
    tester,
  ) async {
    final delete = Completer<int>();
    final original = _FakeEmptyCardsProvider(
      report: card_rendering.EmptyCardsReport(
        notes: [
          card_rendering.EmptyCardsReport_NoteWithEmptyCards(
            noteId: Int64(42),
            cardIds: [Int64(1)],
          ),
        ],
      ),
    )..deleteResult = delete.future;
    final replacement = _FakeEmptyCardsProvider();
    final provider = ValueNotifier(original);
    addTearDown(provider.dispose);
    final counts = <int>[];
    await tester.pumpWidget(
      _app(original, onResult: counts.add, provider: provider),
    );
    await tester.tap(find.text('Open Empty Cards'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete empty cards'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(original.deleteCalls, 1);

    final navigator = _navigatorKey.currentState!;
    unawaited(
      navigator.push<void>(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Covering page')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    provider.value = replacement;
    await tester.pump();
    expect(replacement.loadCalls, 1);

    delete.complete(1);
    await tester.pumpAndSettle();
    expect(find.text('Covering page').hitTestable(), findsOneWidget);
    expect(counts, isEmpty);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('No empty cards were found.'), findsOneWidget);
    expect(find.text('1 empty cards deleted.'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Done'), findsNothing);
    expect(replacement.deleteCalls, 0);
    expect(counts, isEmpty);
  });

  testWidgets('reports load failure and retries the Core report', (
    tester,
  ) async {
    final provider = _FakeEmptyCardsProvider();
    final failed = Completer<card_rendering.EmptyCardsReport>();
    provider.loadResult = failed.future;
    await tester.pumpWidget(_app(provider));
    await tester.tap(find.text('Open Empty Cards'));
    await tester.pump();
    failed.completeError(StateError('Core unavailable'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load empty cards.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('No empty cards were found.'), findsOneWidget);
    expect(provider.loadCalls, 2);
  });
}

Widget _app(
  _FakeEmptyCardsProvider initialProvider, {
  ValueChanged<int>? onResult,
  ValueChanged<String>? onSearch,
  ValueNotifier<_FakeEmptyCardsProvider>? provider,
  double textScaleFactor = 1,
}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScaleFactor)),
    child: child!,
  ),
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: Center(
      child: FilledButton(
        onPressed: () async {
          final result = await Navigator.of(_navigatorKey.currentContext!)
              .push<int>(
                MaterialPageRoute<int>(
                  builder: (_) {
                    final notifier = provider;
                    return notifier == null
                        ? EmptyCardsScreen(
                            provider: initialProvider,
                            onSearch: onSearch,
                          )
                        : ValueListenableBuilder<_FakeEmptyCardsProvider>(
                            valueListenable: notifier,
                            builder: (context, currentProvider, _) =>
                                EmptyCardsScreen(
                                  provider: currentProvider,
                                  onSearch: onSearch,
                                ),
                          );
                  },
                ),
              );
          if (result != null) onResult?.call(result);
        },
        child: const Text('Open Empty Cards'),
      ),
    ),
  ),
  navigatorKey: _navigatorKey,
);

final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();

final class _FakeEmptyCardsProvider implements EmptyCardsProvider {
  _FakeEmptyCardsProvider({card_rendering.EmptyCardsReport? report})
    : report = report ?? card_rendering.EmptyCardsReport();

  final card_rendering.EmptyCardsReport report;
  Future<card_rendering.EmptyCardsReport>? loadResult;
  int loadCalls = 0;
  bool rejectDelete = false;
  Future<int>? deleteResult;
  int deleteCalls = 0;
  bool? preserveNotes;

  @override
  bool get isEmptyCardsAvailable => true;

  @override
  Future<card_rendering.EmptyCardsReport> loadEmptyCards() {
    loadCalls++;
    final result = loadResult;
    loadResult = null;
    return result ?? Future.value(report);
  }

  @override
  Future<int> deleteEmptyCards(
    card_rendering.EmptyCardsReport report, {
    required bool preserveNotes,
  }) async {
    deleteCalls++;
    if (rejectDelete) throw StateError('Stale report');
    this.preserveNotes = preserveNotes;
    return await (deleteResult ?? Future<int>.value(1));
  }
}
