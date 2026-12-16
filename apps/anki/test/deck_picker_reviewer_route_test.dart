/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/card_info_screen.dart' show CardInfoLoader;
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
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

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

  testWidgets('new shortcut destination starts on the question side', (
    tester,
  ) async {
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(
      () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
    );
    final repository = _StudyRepository(
      const [
        DeckPickerDeck(id: 9, name: 'First deck'),
        DeckPickerDeck(id: 10, name: 'Second deck'),
      ],
      initialExactId: Int64.ONE,
      hasStudyCard: true,
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-study-9')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('Answer content'), findsOneWidget);

    await tester.pumpWidget(_app(repository, initialReviewDeckId: 10));
    await tester.pumpAndSettle();

    expect(repository.selectedExactDeckId, Int64(10));
    expect(find.byType(ReviewerScreen), findsOneWidget);
    expect(find.text('Show answer'), findsOneWidget);
  });

  testWidgets('repeated shortcut launch resets the same deck to question', (
    tester,
  ) async {
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(
      () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
    );
    final repository = _StudyRepository(
      const [DeckPickerDeck(id: 9, name: 'First deck')],
      initialExactId: Int64.ONE,
      hasStudyCard: true,
    );
    await tester.pumpWidget(
      _app(repository, initialReviewDeckId: 9, reviewLaunchGeneration: 1),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('Answer content'), findsOneWidget);

    await tester.pumpWidget(
      _app(repository, initialReviewDeckId: 9, reviewLaunchGeneration: 2),
    );
    await tester.pumpAndSettle();

    expect(repository.selectedExactDeckId, Int64(9));
    expect(find.byType(ReviewerScreen), findsOneWidget);
    expect(find.text('Show answer'), findsOneWidget);
  });

  testWidgets('opens Card Info above Reviewer and returns to its active card', (
    tester,
  ) async {
    final exactDeckId = Int64.parseInt('9007199254740995');
    final repository = _StudyRepository(
      [DeckPickerDeck(id: 9, exactId: exactDeckId, name: 'Wide deck')],
      initialExactId: Int64.ONE,
      hasStudyCard: true,
    );
    final requestedCardIds = <BigInt>[];
    await tester.pumpWidget(
      _app(
        repository,
        cardInfoLoader: (cardId) async {
          requestedCardIds.add(cardId);
          return null;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-study-9')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('reviewer-card-info-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Card info'));
    await tester.pumpAndSettle();

    expect(requestedCardIds, [BigInt.one]);
    expect(find.text('Card not found'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ReviewerScreen), findsOneWidget);
    expect(find.text('Question content'), findsOneWidget);
    expect(
      repository.controllers.single.current?.schedulingSnapshot,
      Int64.ONE,
    );
  });

  testWidgets('restores the exact deck route and answer side once', (
    tester,
  ) async {
    final exactDeckId = Int64.parseInt('9007199254740995');
    final repository = _StudyRepository(
      [DeckPickerDeck(id: 9, exactId: exactDeckId, name: 'Wide deck')],
      initialExactId: Int64.ONE,
      hasStudyCard: true,
      failRestoredQueueLoad: true,
    );
    await tester.pumpWidget(_app(repository, restorationScopeId: 'reviewer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-study-9')));
    await tester.pumpAndSettle();
    expect(
      repository.controllers.single.phase,
      ReviewSessionPhase.question,
      reason: '${repository.controllers.single.error}',
    );
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(find.text('Answer content'), findsOneWidget);
    expect(repository.schedulers.single.stateMutationWaits, 1);

    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    expect(repository.controllers.last.phase, ReviewSessionPhase.loading);
    expect(find.text('Answer content'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Answer content'), findsOneWidget);

    expect(repository.events.where((e) => e.startsWith('session:')), [
      'session:$exactDeckId',
      'session:$exactDeckId',
    ]);
    expect(find.text('Answer content'), findsOneWidget);
    expect(repository.schedulers.last.stateMutationWaits, 1);
    expect(repository.schedulers.last.answerCalls, 0);
    expect(repository.controllers.last.phase, ReviewSessionPhase.answer);
  });

  testWidgets('restored deleted deck has a recoverable Deck Picker exit', (
    tester,
  ) async {
    final exactDeckId = Int64.parseInt('9007199254740995');
    final repository = _StudyRepository([
      DeckPickerDeck(id: 9, exactId: exactDeckId, name: 'Removed deck'),
    ], initialExactId: Int64.ONE);
    await tester.pumpWidget(_app(repository, restorationScopeId: 'missing'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-study-9')));
    await tester.pumpAndSettle();
    repository.decks.clear();

    await tester.restartAndRestore();
    await tester.pumpAndSettle();

    expect(repository.events.where((e) => e.startsWith('session:')).length, 1);
    expect(find.text('Deck action could not be completed'), findsOneWidget);
    expect(
      tester.getSemantics(find.byIcon(Icons.arrow_back)).label,
      'Back to decks',
    );
    await tester.tap(find.text('Back to decks'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckPickerScreen), findsOneWidget);
  });

  testWidgets('deck refresh failure does not close an active Reviewer', (
    tester,
  ) async {
    final exactDeckId = Int64.parseInt('9007199254740995');
    final repository = _StudyRepository(
      [DeckPickerDeck(id: 9, exactId: exactDeckId, name: 'Wide deck')],
      initialExactId: Int64.ONE,
      failLoadOnCall: 2,
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-study-9')));
    await tester.pumpAndSettle();

    expect(find.byType(ReviewerScreen), findsOneWidget);
    expect(find.text('Deck action could not be completed'), findsNothing);
  });
}

Widget _app(
  _StudyRepository repository, {
  String? restorationScopeId,
  String profileId = 'profile-a',
  CardInfoLoader? cardInfoLoader,
  int? initialReviewDeckId,
  int reviewLaunchGeneration = 0,
}) => MaterialApp(
  restorationScopeId: restorationScopeId,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: DeckPickerScreen(
    repository: repository,
    profileId: profileId,
    initialReviewDeckId: initialReviewDeckId,
    reviewLaunchGeneration: reviewLaunchGeneration,
    exportDelivery: const PlatformTextExportDelivery(),
    cardInfoLoader: cardInfoLoader,
  ),
);

final class _StudyRepository
    implements DeckPickerRepository, DeckPickerExactStudyProvider {
  _StudyRepository(
    this.decks, {
    required this.initialExactId,
    this.hasStudyCard = false,
    this.failRestoredQueueLoad = false,
    this.failLoadOnCall,
  });

  final List<DeckPickerDeck> decks;
  final Int64 initialExactId;
  final bool hasStudyCard;
  final bool failRestoredQueueLoad;
  final int? failLoadOnCall;
  int loadCalls = 0;
  final schedulers = <_EmptyScheduler>[];
  final controllers = <ReviewSessionControllerAdapter>[];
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
  Future<List<DeckPickerDeck>> loadDecks() async {
    loadCalls++;
    if (loadCalls == failLoadOnCall) {
      throw StateError('temporary deck-list refresh failure');
    }
    return decks;
  }

  @override
  Future<void> selectDeck(int deckId) async {}
  @override
  Future<void> study(int deckId) async {}
  @override
  ReviewerSessionController createReviewSession(DeckPickerDeck deck) {
    studiedDeckId = deck.exactId;
    studiedFilteredDeck = deck.filtered;
    events.add('session:$studiedDeckId');
    final scheduler = _EmptyScheduler(
      hasCard: hasStudyCard,
      failFirstQueueLoad: failRestoredQueueLoad && schedulers.isNotEmpty,
    );
    final controller = ReviewSessionControllerAdapter(scheduler);
    schedulers.add(scheduler);
    controllers.add(controller);
    return controller;
  }

  @override
  Future<void> toggleDeckExpand(int deckId) async {}
  @override
  Future<void> performAction(DeckPickerAction action, Int64 deckId) async {}
  @override
  Future<void> createDeck(String name) async {}
  @override
  Future<void> createSharedDeck() async {}
  @override
  Future<void> buildFilteredDeck(FilteredDeckRequest request) async {}
}

final class _EmptyScheduler
    implements ReviewScheduler<Int64>, AutoAdvanceSettingsAdapter<Int64> {
  _EmptyScheduler({this.hasCard = false, this.failFirstQueueLoad = false});

  final bool hasCard;
  final bool failFirstQueueLoad;
  int queueLoads = 0;
  int stateMutationWaits = 0;
  int answerCalls = 0;

  @override
  Future<ReviewQueueState<Int64>?> currentQueueState() async {
    queueLoads++;
    if (failFirstQueueLoad && queueLoads == 1) {
      throw StateError('temporary queue load failure');
    }
    return hasCard
        ? const ReviewQueueState(
            card: ReviewCard(
              id: 1,
              questionHtml: '<p>Question content</p>',
              answerHtml: '<p>Answer content</p>',
            ),
            schedulingSnapshot: Int64.ONE,
            counts: ReviewQueueCounts(
              newCount: 1,
              learnCount: 0,
              reviewCount: 0,
            ),
            activeQueue: ReviewQueueKind.newCards,
          )
        : null;
  }

  @override
  Future<ReviewQueueState<Int64>?> waitForCurrentCardStateMutation() async {
    stateMutationWaits++;
    return currentQueueState();
  }

  @override
  Future<void> answerCard(
    ReviewQueueState<Int64> state,
    ReviewRating rating,
  ) async {
    answerCalls++;
  }

  @override
  Future<AutoAdvanceSettings> loadForCard(Int64 card) async =>
      const AutoAdvanceSettings(
        questionAction: QuestionAction.showAnswer,
        answerAction: AnswerAction.buryCard,
        durationToShowQuestionFor: Duration(days: 1),
        durationToShowAnswerFor: Duration(days: 1),
        waitForAudio: false,
      );
}
