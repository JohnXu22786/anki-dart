/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:anki_app/reviewer_session_controller.dart';
import 'package:anki_app/text_export_delivery.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'starting review selects the exact deck before creating session',
    (tester) async {
      final exactDeckId = Int64.parseInt('9007199254740995');
      final repository = _StudyRepository([
        DeckPickerDeck(
          id: 9,
          exactId: exactDeckId,
          name: 'Selected by study action',
        ),
      ], initialExactId: Int64.ONE);
      await tester.pumpWidget(_app(repository));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('deck-study-9')));
      await tester.pumpAndSettle();

      expect(repository.events, [
        'select:$exactDeckId',
        'session:$exactDeckId',
      ]);
      expect(repository.currentStudyDeckId, exactDeckId);
      expect(find.byType(ReviewerScreen), findsOneWidget);
    },
  );

  testWidgets('failed study selection reports an error and does not navigate', (
    tester,
  ) async {
    final exactDeckId = Int64.parseInt('9007199254740995');
    final repository = _StudyRepository([
      DeckPickerDeck(id: 9, exactId: exactDeckId, name: 'Unavailable'),
    ], initialExactId: Int64.ONE)..failSelection = true;
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('deck-study-9')));
    await tester.pumpAndSettle();

    expect(repository.events, ['select:$exactDeckId']);
    expect(find.byType(ReviewerScreen), findsNothing);
    expect(find.text('Deck action could not be completed'), findsOneWidget);
  });

  testWidgets('opens Reviewer with the exact selected deck ID and returns', (
    tester,
  ) async {
    final collidingProjectedId = 9;
    final earlierExactDeckId = Int64.parseInt('9007199254740992');
    final exactDeckId = Int64.parseInt('9007199254740993');
    final repository = _StudyRepository([
      DeckPickerDeck(
        id: collidingProjectedId,
        exactId: earlierExactDeckId,
        name: 'Earlier wide deck ID',
      ),
      DeckPickerDeck(
        id: collidingProjectedId,
        exactId: exactDeckId,
        name: 'Wide deck ID',
        filtered: true,
      ),
    ], initialExactId: earlierExactDeckId);
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Wide deck ID'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-study-selected')));
    await tester.pumpAndSettle();

    expect(repository.studiedDeckId, exactDeckId);
    expect(repository.studiedFilteredDeck, isTrue);
    expect(
      find.text('No cards are available to study in this deck.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Statistics'));
    await tester.pumpAndSettle();
    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text('Decks'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReviewerScreen), findsOneWidget);
    await tester.tap(find.text('Back to decks'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckPickerScreen), findsOneWidget);
  });
}

Widget _app(_StudyRepository repository) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: DeckPickerScreen(
    repository: repository,
    exportDelivery: const PlatformTextExportDelivery(),
  ),
);

final class _StudyRepository
    implements DeckPickerRepository, DeckPickerExactStudyProvider {
  _StudyRepository(this.decks, {required this.initialExactId});

  final List<DeckPickerDeck> decks;
  final Int64 initialExactId;
  Int64? studiedDeckId;
  Int64? selectedExactDeckId;
  bool? studiedFilteredDeck;
  final events = <String>[];
  bool failSelection = false;

  @override
  int? get currentDeckId => currentStudyDeckId?.toInt();
  @override
  Int64? get currentStudyDeckId => selectedExactDeckId ?? initialExactId;
  @override
  Future<void> selectStudyDeck(DeckPickerDeck selectedDeck) async {
    selectedExactDeckId = selectedDeck.exactId ?? Int64(selectedDeck.id);
    events.add('select:$selectedExactDeckId');
    if (failSelection) throw StateError('selection failed');
  }

  @override
  bool get scheduleRemindersEnabled => false;
  @override
  FilteredDeckOptions get newFilteredDeckOptions => const FilteredDeckOptions();
  @override
  List<FilteredDeckOrderOption> get filteredDeckOrderOptions => const [];
  @override
  Future<List<DeckPickerDeck>> loadDecks() async => decks;
  @override
  Future<void> selectDeck(int deckId) async {}
  @override
  Future<void> study(int deckId) async {}
  @override
  ReviewerSessionController createReviewSession(DeckPickerDeck deck) {
    studiedDeckId = deck.exactId;
    studiedFilteredDeck = deck.filtered;
    events.add('session:$studiedDeckId');
    return ReviewSessionControllerAdapter(_EmptyScheduler());
  }

  @override
  Future<void> toggleDeckExpand(int deckId) async {}
  @override
  Future<void> performAction(DeckPickerAction action, int deckId) async {}
  @override
  Future<void> createDeck(String name) async {}
  @override
  Future<void> createSharedDeck() async {}
  @override
  Future<void> buildFilteredDeck(FilteredDeckRequest request) async {}
}

final class _EmptyScheduler implements ReviewScheduler<Int64> {
  @override
  Future<ReviewQueueState<Int64>?> currentQueueState() async => null;

  @override
  Future<ReviewQueueState<Int64>?> waitForCurrentCardStateMutation() async =>
      null;

  @override
  Future<void> answerCard(
    ReviewQueueState<Int64> state,
    ReviewRating rating,
  ) async {}
}
