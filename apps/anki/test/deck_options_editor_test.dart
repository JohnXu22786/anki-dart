// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:typed_data';

import 'package:anki_app/deck_options_editor.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_backend_models/anki_backend_models.dart'
    show
        FsrsTrainingInterrupted,
        FsrsTrainingProgress,
        FsrsTrainingSplitProgress;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    show
        SimulateFsrsReviewRequest,
        SimulateFsrsReviewResponse,
        SimulateFsrsWorkloadResponse;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show CurrentPresetRenameOutcome, FsrsCurrentPresetParametersResult;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anki_dart/anki_dart.dart' show AnswerAction, QuestionAction;

const _autoAdvance = DeckAutoAdvanceOptions(
  questionAction: QuestionAction.showAnswer,
  answerAction: AnswerAction.buryCard,
  secondsToShowQuestion: 0,
  secondsToShowAnswer: 0,
  waitForAudio: true,
);

void main() {
  FsrsCurrentPresetParametersResult result(
    List<double> parameters, {
    int items = 4,
  }) => FsrsCurrentPresetParametersResult(
    parameters: parameters,
    fsrsItems: items,
    healthCheckPassed: null,
    progress: FsrsTrainingProgress(splits: const [], finished: true),
  );

  testWidgets(
    'same mounted Options replaces exact rename admission without reviving old completion',
    (tester) async {
      final attempts = <String, List<Completer<CurrentPresetRenameOutcome>>>{};
      final entered = <String>[];
      final saved = <(String, int)>[];
      final streams = <StreamController<Object>>[];
      DeckPresetAssociationSource owner(String name) {
        final changes = StreamController<Object>.broadcast(sync: true);
        streams.add(changes);
        return DeckPresetAssociationSource(
          isCurrent: () => true,
          load: () async => DeckPresetAssociation(
            presetId: Int64.ONE,
            selectedDeckId: Int64.ONE,
            presetName: name,
            decks: [(id: Int64.ONE, name: 'Deck')],
          ),
          changes: changes.stream,
          prepareRename: (_) async => (newName, current) async {
            expect(current(), isTrue);
            entered.add(name);
            final pending = Completer<CurrentPresetRenameOutcome>();
            (attempts[name] ??= []).add(pending);
            return pending.future;
          },
        );
      }

      final a = owner('Owner A');
      final b = owner('Owner B');
      final c = owner('Owner C');
      addTearDown(() async {
        for (final queue in attempts.values) {
          for (final pending in queue) {
            if (!pending.isCompleted) {
              pending.complete(CurrentPresetRenameOutcome.unchanged);
            }
          }
        }
        for (final stream in streams) {
          await stream.close();
        }
      });
      Future<void> pumpOwner(
        DeckPresetAssociationSource source,
        String name,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: DeckOptionsEditor(
                key: const ValueKey('retained-options'),
                deckName: 'Deck',
                initialNewPerDay: 20,
                initialReviewsPerDay: 200,
                initialAutoAdvance: _autoAdvance,
                presetAssociation: source,
                onSave:
                    (
                      newPerDay,
                      _,
                      _, {
                      fsrsParameters,
                      fsrsParamSearch,
                      desiredRetention,
                      historicalRetention,
                      updateDeckDesiredRetention,
                      deckDesiredRetention,
                      fsrsReschedule,
                      easyDaysPercentages,
                      learnSteps,
                      newCardInsertOrder,
                      newCardGatherPriority,
                      newCardSortOrder,
                      newMix,
                      interdayLearningMix,
                      reviewOrder,
                      graduatingIntervalGood,
                      graduatingIntervalEasy,
                      maximumReviewInterval,
                      initialEase,
                      easyMultiplier,
                      intervalMultiplier,
                      hardMultiplier,
                      lapseMultiplier,
                      buryNew,
                      buryReviews,
                      buryInterdayLearning,
                      disableAutoplay,
                      skipQuestionWhenReplayingAnswer,
                      relearnSteps,
                      minimumLapseInterval,
                      leechThreshold,
                      leechAction,
                      ignoreRevlogsBeforeDate,
                    }) async {
                      saved.add((name, newPerDay));
                    },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      final editor = find.byType(DeckOptionsEditor);
      final rename = find.byKey(const ValueKey('rename-current-preset'));
      final renameField = find.byKey(
        const ValueKey('rename-current-preset-name'),
      );
      final daily = find.byKey(const ValueKey('deck-new-limit'));
      final parentSave = find.descendant(
        of: editor,
        matching: find.widgetWithText(FilledButton, 'Save'),
      );
      bool canSave() =>
          tester.widget<FilledButton>(parentSave).onPressed != null;
      bool canRename() => tester.widget<ListTile>(rename).onTap != null;
      Future<void> startRename(String name) async {
        if (rename.evaluate().isEmpty) {
          final header = find.text('Current preset: $name');
          await tester.ensureVisible(header);
          await tester.tap(header);
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(rename);
        expect(canRename(), isTrue);
        await tester.tap(rename);
        await tester.pumpAndSettle();
        await tester.enterText(renameField, '$name renamed');
        final modal = find.ancestor(
          of: renameField,
          matching: find.byType(AlertDialog),
        );
        await tester.tap(
          find.descendant(
            of: modal,
            matching: find.widgetWithText(FilledButton, 'Save'),
          ),
        );
        await tester.pumpAndSettle();
        expect(renameField, findsNothing);
        expect(entered.last, name);
        expect(canSave(), isFalse);
        expect(canRename(), isFalse);
      }

      await pumpOwner(a, 'Owner A');
      final retained = tester.state(editor);
      await tester.ensureVisible(daily);
      await tester.enterText(daily, '21');
      await tester.pumpAndSettle();
      expect(canSave(), isTrue);
      await startRename('Owner A');
      await pumpOwner(b, 'Owner B');
      expect(tester.state(editor), same(retained));
      expect(tester.widget<TextField>(daily).controller!.text, '21');
      expect(canSave(), isTrue);
      await startRename('Owner B');

      // A's uncertain completion cannot clear B's still-held token or poison
      // B's parent with A's blocked state.
      attempts['Owner A']!.single.complete(
        CurrentPresetRenameOutcome.persistenceUnconfirmed,
      );
      await tester.pumpAndSettle();
      expect(canSave(), isFalse);
      expect(canRename(), isFalse);
      attempts['Owner B']!.single.complete(
        CurrentPresetRenameOutcome.unchanged,
      );
      await tester.pumpAndSettle();
      expect(canSave(), isTrue);
      expect(canRename(), isTrue);
      await tester.tap(parentSave);
      await tester.pumpAndSettle();
      expect(saved, [('Owner B', 21)]);

      await tester.ensureVisible(daily);
      await tester.enterText(daily, '22');
      await tester.pumpAndSettle();
      await startRename('Owner B');
      await pumpOwner(b, 'Owner B');
      expect(tester.state(editor), same(retained));
      expect(canSave(), isFalse);
      attempts['Owner B']!.last.complete(
        CurrentPresetRenameOutcome.persistenceUnconfirmed,
      );
      await tester.pumpAndSettle();
      expect(canSave(), isFalse);
      expect(canRename(), isFalse);
      await pumpOwner(b, 'Owner B');
      expect(canSave(), isFalse);
      expect(canRename(), isFalse);

      await pumpOwner(c, 'Owner C');
      expect(tester.state(editor), same(retained));
      expect(tester.widget<TextField>(daily).controller!.text, '22');
      expect(canSave(), isTrue);
      await tester.tap(parentSave);
      await tester.pumpAndSettle();
      expect(saved, [('Owner B', 21), ('Owner C', 22)]);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('advanced options show maximum interval for both schedulers', (
    tester,
  ) async {
    final countRequests = <(String, String)>[];
    final delayedCount = Completer<IgnoredBeforeCount>();
    Future<void> pumpEditor(bool fsrsEnabled) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            key: ValueKey(fsrsEnabled),
            deckName: 'Advanced',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsEnabled: fsrsEnabled,
            fsrsParamSearchPlaceholder: 'preset:"Advanced" -is:suspended',
            onComputeFsrsParameters: ({
              required onProgress,
              required shouldAbort,
            }) async => result(const [], items: 0),
            onGetIgnoredBeforeCount: (date, search) async {
              countRequests.add((date, search));
              if (search == 'tag:slow') return delayedCount.future;
              final included = date.endsWith('04')
                  ? 0
                  : date.endsWith('02')
                  ? 50
                  : date.endsWith('03')
                  ? 100
                  : search == 'tag:custom'
                  ? 80
                  : 5;
              return IgnoredBeforeCount(
                included: BigInt.from(included),
                total: BigInt.from(date.endsWith('04') ? 0 : 100),
              );
            },
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
          ),
        ),
      ),
    );

    await pumpEditor(false);
    expect(
      find.byKey(const ValueKey('deck-options-ignore-before-date')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('deck-options-maximum-review-interval')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('deck-options-initial-ease')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('deck-options-lapse-multiplier')),
      findsOneWidget,
    );

    await pumpEditor(true);
    final ignoreBeforeDate = find.byKey(
      const ValueKey('deck-options-ignore-before-date'),
    );
    expect(ignoreBeforeDate, findsOneWidget);
    final strings = AppLocalizations.of(tester.element(ignoreBeforeDate))!;
    final dateDecoration = tester
        .widget<TextField>(ignoreBeforeDate)
        .decoration!;
    expect(dateDecoration.labelText, strings.deckOptionsIgnoreBeforeDate);
    expect(
      dateDecoration.helperText,
      strings.deckOptionsIgnoreBeforeDateDescription,
    );
    expect(dateDecoration.hintText, strings.deckOptionsIgnoreBeforeDateHint);
    final clearDate = find.byTooltip(strings.deckOptionsClearIgnoreBeforeDate);
    expect(clearDate, findsOneWidget);
    expect(
      tester.getSemantics(clearDate).tooltip,
      strings.deckOptionsClearIgnoreBeforeDate,
    );
    expect(
      tester.widget<TextField>(ignoreBeforeDate).controller!.text,
      '1970-01-01',
    );
    final dateController = tester
        .widget<TextField>(ignoreBeforeDate)
        .controller!;
    dateController.text = '2020-01-01';
    await tester.pump(const Duration(milliseconds: 999));
    expect(countRequests, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
    expect(countRequests, [('2020-01-01', 'preset:"Advanced" -is:suspended')]);
    final countWarning = find.byKey(
      const ValueKey('deck-options-ignore-before-count'),
    );
    expect(
      tester.widget<Text>(countWarning).data,
      '(Approximately) 5/100 cards will be used to optimize the FSRS parameters.',
    );
    expect(
      tester.widget<Text>(countWarning).style!.color,
      Theme.of(tester.element(countWarning)).colorScheme.error,
    );
    dateController.text = '1970-01-01';
    await tester.pump(const Duration(seconds: 1));
    expect(countWarning, findsNothing);
    dateController.text = '2020-01-01';
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(countRequests, hasLength(2));
    final searchField = find.byKey(const ValueKey('deck-fsrs-param-search'));
    final searchController = tester.widget<TextField>(searchField).controller!;
    searchController.text = 'tag:slow';
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(countRequests.last, ('2020-01-01', 'tag:slow'));
    searchController.text = 'tag:custom';
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(countRequests.last, ('2020-01-01', 'tag:custom'));
    expect(
      tester.widget<Text>(countWarning).data,
      '(Approximately) 80/100 cards will be used to optimize the FSRS parameters.',
    );
    delayedCount.complete(
      IgnoredBeforeCount(included: BigInt.one, total: BigInt.from(100)),
    );
    await tester.pump();
    expect(
      tester.widget<Text>(countWarning).data,
      '(Approximately) 80/100 cards will be used to optimize the FSRS parameters.',
    );
    dateController.text = '2020-01-02';
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(
      tester.widget<Text>(countWarning).style!.color,
      Theme.of(tester.element(countWarning)).colorScheme.tertiary,
    );
    dateController.text = '2020-01-03';
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(
      tester.widget<Text>(countWarning).style!.color,
      Theme.of(tester.element(countWarning)).colorScheme.primary,
    );
    dateController.text = '2020-01-04';
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(
      tester.widget<Text>(countWarning).data,
      '(Approximately) 0/0 cards will be used to optimize the FSRS parameters.',
    );
    expect(
      tester.widget<Text>(countWarning).style!.color,
      Theme.of(tester.element(countWarning)).colorScheme.tertiary,
    );
    expect(
      find.byKey(const ValueKey('deck-options-maximum-review-interval')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('deck-options-initial-ease')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('deck-options-lapse-multiplier')),
      findsNothing,
    );
  });

  testWidgets('FSRS scheduler toggle is a saveable Deck Options draft', (
    tester,
  ) async {
    bool? savedFsrs;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'FSRS',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsEnabled: false,
            fsrsSimulatorRequest: SimulateFsrsReviewRequest(),
            onSimulateFsrsReview: (_) async => SimulateFsrsReviewResponse(),
            onSimulateFsrsWorkload: (_) async => SimulateFsrsWorkloadResponse(),
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              ignoreRevlogsBeforeDate,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
            }) async {},
            onCollectionSettingsChanged: (settings) {
              savedFsrs = settings.fsrsEnabled;
            },
          ),
        ),
      ),
    );

    final toggle = find.byKey(const ValueKey('deck-fsrs-enabled'));
    expect(find.byIcon(Icons.insights_outlined), findsNothing);
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pump();
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(find.byIcon(Icons.insights_outlined), findsOneWidget);
    expect(savedFsrs, isNull);

    await Navigator.of(tester.element(toggle)).maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(savedFsrs, isNull);

    final save = find.text('Save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(savedFsrs, isTrue);
  });

  testWidgets('deck and today limit overrides are guarded drafts and save', (
    tester,
  ) async {
    DeckDailyLimitOverrides? savedOverrides;
    final savedOverridesHistory = <DeckDailyLimitOverrides?>[];
    Completer<void>? saveGate;
    var collectionDay = 10;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Limits',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialDeckDailyLimitOverrides: const DeckDailyLimitOverrides(
              newLimit: 5,
              reviewLimit: 50,
              newLimitToday: 3,
              reviewLimitToday: 30,
              collectionDay: 10,
            ),
            currentCollectionDay: () => collectionDay,
            onSave:
                (
                  _,
                  _,
                  autoAdvance, {
                  fsrsParameters,
                  fsrsParamSearch,
                  ignoreRevlogsBeforeDate,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                }) async {
                  savedOverrides = autoAdvance.deckDailyLimitOverrides;
                  savedOverridesHistory.add(savedOverrides);
                  await saveGate?.future;
                },
          ),
        ),
      ),
    );

    final newOverride = find.byKey(const ValueKey('deck-new-limit-override'));
    await tester.ensureVisible(newOverride);
    await tester.enterText(newOverride, '12');
    expect(tester.widget<TextField>(newOverride).controller!.text, '12');
    await tester.pump();
    final todayNewOverride = find.byKey(
      const ValueKey('deck-new-limit-today-override'),
    );
    final todayReviewOverride = find.byKey(
      const ValueKey('deck-review-limit-today-override'),
    );
    await tester.ensureVisible(todayNewOverride);
    await tester.enterText(todayNewOverride, '2');
    await tester.ensureVisible(todayReviewOverride);
    await tester.enterText(todayReviewOverride, '20');
    await tester.pump();
    collectionDay = 11;
    expect(
      find.byKey(const ValueKey('deck-options-discard-dialog')),
      findsNothing,
    );
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    saveGate = Completer<void>();
    await tester.tap(save);
    await tester.pump();
    collectionDay = 12;
    saveGate.complete();
    await tester.pumpAndSettle();

    expect(
      savedOverridesHistory.first,
      const DeckDailyLimitOverrides(
        newLimit: 12,
        reviewLimit: 50,
        collectionDay: 11,
      ),
    );
    expect(
      tester.widget<TextField>(todayNewOverride).controller!.text,
      isEmpty,
    );
    expect(
      tester.widget<TextField>(todayReviewOverride).controller!.text,
      isEmpty,
    );

    await tester.ensureVisible(todayNewOverride);
    await tester.enterText(todayNewOverride, '7');
    await tester.ensureVisible(todayReviewOverride);
    await tester.enterText(todayReviewOverride, '70');
    await tester.pump();
    saveGate = Completer<void>();
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pump();
    collectionDay = 13;
    saveGate.complete();
    await tester.pumpAndSettle();
    expect(
      savedOverridesHistory.last,
      const DeckDailyLimitOverrides(
        newLimit: 12,
        reviewLimit: 50,
        newLimitToday: 7,
        reviewLimitToday: 70,
        collectionDay: 12,
      ),
    );
    expect(
      tester.widget<TextField>(todayNewOverride).controller!.text,
      isEmpty,
    );
    expect(
      tester.widget<TextField>(todayReviewOverride).controller!.text,
      isEmpty,
    );
    final close = find.text('Close');
    await tester.ensureVisible(close);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('custom scheduling edits and reverts the exact raw script', (
    tester,
  ) async {
    String? savedScript;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Default',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialCardStateCustomizer: 'old script',
            onCardStateCustomizerChanged: (value) => savedScript = value,
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              ignoreRevlogsBeforeDate,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
            }) async {},
          ),
        ),
      ),
    );

    expect(find.text('Custom scheduling'), findsOneWidget);
    expect(
      find.byTooltip('Affects the entire collection. Use at your own risk!'),
      findsOneWidget,
    );
    final summary = find.text('Custom scheduling');
    await tester.ensureVisible(summary);
    await tester.tap(summary);
    await tester.pumpAndSettle();
    final editor = find.byKey(const ValueKey('deck-card-state-customizer'));
    expect(editor, findsOneWidget);
    const script = 'return {\n  state: "review",\n};\n';
    await tester.enterText(editor, script);
    final revert = find.byKey(
      const ValueKey('deck-card-state-customizer-revert'),
    );
    await tester.ensureVisible(revert);
    await tester.tap(revert);
    await tester.pump();
    expect(tester.widget<TextField>(editor).controller!.text, isEmpty);
    await tester.enterText(editor, script);
    final save = find.text('Save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(savedScript, script);
  });

  testWidgets('historical retention is an FSRS percentage draft', (
    tester,
  ) async {
    double? savedRetention;
    var saveCalls = 0;
    Future<void> pumpEditor(bool fsrsEnabled) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            key: ValueKey(fsrsEnabled),
            deckName: 'Advanced',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsEnabled: fsrsEnabled,
            initialHistoricalRetention: 0.9,
            initialDefaultHistoricalRetention: 0.9,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  saveCalls++;
                  savedRetention = historicalRetention;
                },
          ),
        ),
      ),
    );

    await pumpEditor(false);
    expect(
      find.byKey(const ValueKey('deck-options-historical-retention')),
      findsNothing,
    );
    await pumpEditor(true);
    final field = find.byKey(
      const ValueKey('deck-options-historical-retention'),
    );
    await tester.ensureVisible(field);
    expect(find.text('Historical retention'), findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, '90');
    expect(tester.widget<TextField>(field).decoration!.suffixText, '%');

    await tester.enterText(field, '49');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saveCalls, 0);
    await tester.enterText(field, '50');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    await tester.tap(find.byTooltip('Restore default advanced setting').last);
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '90');
    await tester.enterText(field, '100');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saveCalls, 1);
    expect(savedRetention, 1.0);
  });

  testWidgets('historical retention drafts trigger dirty discard guard', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Advanced',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsEnabled: true,
            initialHistoricalRetention: 0.9,
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
          ),
        ),
      ),
    );
    final field = find.byKey(
      const ValueKey('deck-options-historical-retention'),
    );
    await tester.enterText(field, '55');
    await tester.pump();
    await Navigator.of(tester.element(field)).maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('maximum interval warning boundaries, revert, and discard', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Advanced',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
          ),
        ),
      ),
    );
    final field = find.byKey(
      const ValueKey('deck-options-maximum-review-interval'),
    );
    final warning = AppLocalizations.of(tester.element(field))!
        .deckOptionsMaximumIntervalTooShort;
    await tester.ensureVisible(field);

    await tester.enterText(field, '180');
    await tester.pump();
    expect(find.text(warning), findsNothing);
    await tester.enterText(field, '179');
    await tester.pump();
    expect(find.text(warning), findsOneWidget);
    expect(
      tester.widget<Text>(find.text(warning)).style!.color,
      isNot(Theme.of(tester.element(field)).colorScheme.error),
    );
    await tester.enterText(field, '50');
    await tester.pump();
    expect(find.text(warning), findsOneWidget);
    expect(
      tester.widget<Text>(find.text(warning)).style!.color,
      isNot(Theme.of(tester.element(field)).colorScheme.error),
    );
    await tester.enterText(field, '49');
    await tester.pump();
    expect(
      tester.widget<Text>(find.text(warning)).style!.color,
      Theme.of(tester.element(field)).colorScheme.error,
    );

    await tester.tap(find.byTooltip('Restore default advanced setting').first);
    await tester.pump();
    expect(tester.widget<TextField>(field).controller!.text, '36500');
    await tester.enterText(field, '180');
    await tester.pump();
    await Navigator.of(tester.element(field)).maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('save and optimize commits valid dirty drafts in one call', (
    tester,
  ) async {
    var combinedCalls = 0;
    var savedNewLimit = 0;
    bool? savedBuryNew;
    double? savedHistoricalRetention;
    String? savedIgnoreBeforeDate;
    var completionCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Combined',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsEnabled: true,
            initialIgnoreRevlogsBeforeDate: '2010-01-01',
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
            onSaveAndOptimize:
                (
                  newPerDay,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  required onProgress,
                  required shouldAbort,
                  ignoreRevlogsBeforeDate,
                }) async {
                  combinedCalls++;
                  savedNewLimit = newPerDay;
                  savedBuryNew = buryNew;
                  savedHistoricalRetention = historicalRetention;
                  savedIgnoreBeforeDate = ignoreRevlogsBeforeDate;
                },
            onOptimize: ({required onProgress, required shouldAbort}) async {},
            onOptimized: () => completionCalls++,
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '47');
    final buryNew = find.byKey(const ValueKey('deck-bury-new'));
    await tester.ensureVisible(buryNew);
    await tester.tap(buryNew);
    final historicalRetention = find.byKey(
      const ValueKey('deck-options-historical-retention'),
    );
    await tester.ensureVisible(historicalRetention);
    await tester.enterText(historicalRetention, '85');
    final ignoreBefore = find.byKey(
      const ValueKey('deck-options-ignore-before-date'),
    );
    await tester.ensureVisible(ignoreBefore);
    await tester.tap(
      find.descendant(of: ignoreBefore, matching: find.byType(IconButton)),
    );
    final action = find.byKey(const ValueKey('deck-fsrs-save-optimize-all'));
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();

    expect(combinedCalls, 1);
    expect(savedNewLimit, 47);
    expect(savedBuryNew, isTrue);
    expect(savedHistoricalRetention, closeTo(0.85, 0.000001));
    expect(savedIgnoreBeforeDate, '');
    expect(completionCalls, 1);
  });

  testWidgets('display order drafts normalize dynamically and save together', (
    tester,
  ) async {
    int? savedGatherPriority;
    int? savedSortOrder;
    int? savedReviewOrder;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Ordering',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsEnabled: true,
            initialNewCardGatherPriority: 3,
            initialNewCardSortOrder: 2,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  savedGatherPriority = newCardGatherPriority;
                  savedSortOrder = newCardSortOrder;
                  savedReviewOrder = reviewOrder;
                },
          ),
        ),
      ),
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('deck-new-card-gather-priority')),
    );
    expect(
      tester
          .widget<DropdownButton<int>>(
            find.descendant(
              of: find.byKey(const ValueKey('deck-new-card-sort-order')),
              matching: find.byType(DropdownButton<int>),
            ),
          )
          .value,
      0,
    );
    await tester.tap(
      find.byKey(const ValueKey('deck-new-card-gather-priority')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deck').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-new-card-sort-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Card type, then random').last);
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('deck-new-card-gather-priority')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Random notes').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DropdownButtonFormField<int>>(
            find.byKey(const ValueKey('deck-new-card-sort-order')),
          )
          .initialValue,
      0,
    );
    final sortDropdown = tester.widget<DropdownButton<int>>(
      find.descendant(
        of: find.byKey(const ValueKey('deck-new-card-sort-order')),
        matching: find.byType(DropdownButton<int>),
      ),
    );
    expect(
      sortDropdown.items!.singleWhere((item) => item.value == 2).enabled,
      isFalse,
    );
    expect(sortDropdown.value, 0);

    await tester.tap(find.byKey(const ValueKey('deck-new-card-sort-order')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Order gathered').last);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DropdownButton<int>>(
            find.descendant(
              of: find.byKey(const ValueKey('deck-new-card-sort-order')),
              matching: find.byType(DropdownButton<int>),
            ),
          )
          .value,
      1,
    );
    await tester.tap(
      find.byKey(const ValueKey('deck-new-card-sort-order-revert')),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DropdownButton<int>>(
            find.descendant(
              of: find.byKey(const ValueKey('deck-new-card-sort-order')),
              matching: find.byType(DropdownButton<int>),
            ),
          )
          .value,
      0,
    );

    await tester.ensureVisible(find.byKey(const ValueKey('deck-review-order')));
    final reviewOrderDropdown = tester.widget<DropdownButton<int>>(
      find.descendant(
        of: find.byKey(const ValueKey('deck-review-order')),
        matching: find.byType(DropdownButton<int>),
      ),
    );
    expect(reviewOrderDropdown.items!.map((item) => item.value), contains(7));
    await tester.ensureVisible(find.text('Save').last);
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();

    expect(savedGatherPriority, isNull);
    expect(savedSortOrder, 0);
    expect(savedReviewOrder, isNull);
  });

  testWidgets('save and optimize rejects invalid drafts before storage', (
    tester,
  ) async {
    var combinedCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Combined',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
            onSaveAndOptimize:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  required onProgress,
                  required shouldAbort,
                  ignoreRevlogsBeforeDate,
                }) async {
                  combinedCalls++;
                },
            onOptimize: ({required onProgress, required shouldAbort}) async {},
          ),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-new-limit')),
      '10000',
    );
    final action = find.byKey(const ValueKey('deck-fsrs-save-optimize-all'));
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();

    expect(combinedCalls, 0);
    expect(
      find.text(
        'Enter whole numbers between 0 and 9999 and non-negative seconds.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'FSRS parameter search uses the preset default and saves a guarded draft',
    (tester) async {
      String? savedSearch;
      var computeCalls = 0;
      var optimizeCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DeckOptionsEditor(
              deckName: 'Languages',
              initialNewPerDay: 32,
              initialReviewsPerDay: 215,
              initialAutoAdvance: _autoAdvance,
              initialFsrsParamSearch: '',
              fsrsParamSearchPlaceholder: 'preset:"Languages" -is:suspended',
              onSave:
                  (
                    _,
                    _,
                    _, {
                    fsrsParamSearch,
                    fsrsParameters,
                    desiredRetention,
                    historicalRetention,
                    updateDeckDesiredRetention,
                    deckDesiredRetention,
                    fsrsReschedule,
                    easyDaysPercentages,
                    learnSteps,
                    newCardInsertOrder,
                    newCardGatherPriority,
                    newCardSortOrder,
                    newMix,
                    interdayLearningMix,
                    reviewOrder,
                    graduatingIntervalGood,
                    graduatingIntervalEasy,
                    maximumReviewInterval,
                    initialEase,
                    easyMultiplier,
                    intervalMultiplier,
                    hardMultiplier,
                    lapseMultiplier,
                    buryNew,
                    buryReviews,
                    buryInterdayLearning,
                    disableAutoplay,
                    skipQuestionWhenReplayingAnswer,
                    relearnSteps,
                    minimumLapseInterval,
                    leechThreshold,
                    leechAction,
                    ignoreRevlogsBeforeDate,
                  }) async {
                    savedSearch = fsrsParamSearch;
                  },
              onComputeFsrsParameters:
                  ({required onProgress, required shouldAbort}) async {
                    computeCalls++;
                    return result(List<double>.filled(17, 0.5));
                  },
              onOptimize: ({required onProgress, required shouldAbort}) async {
                optimizeCalls++;
              },
            ),
          ),
        ),
      );

      final field = find.byKey(const ValueKey('deck-fsrs-param-search'));
      expect(tester.widget<TextField>(field).controller!.text, '');
      expect(
        tester.widget<TextField>(field).decoration!.hintText,
        'preset:"Languages" -is:suspended',
      );
      await tester.enterText(field, 'tag:language -is:suspended');
      await tester.pump();
      for (final key in [
        'deck-fsrs-compute-current',
        'deck-fsrs-optimize-all',
      ]) {
        expect(
          tester.widget<TextButton>(find.byKey(ValueKey(key))).onPressed,
          isNull,
        );
      }
      expect(savedSearch, isNull);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(savedSearch, 'tag:language -is:suspended');
      expect(computeCalls, 0);
      expect(optimizeCalls, 0);
    },
  );

  testWidgets(
    'FSRS optimizer progress shows reviews, preset, and completion phase',
    (tester) async {
      final singularGate = Completer<void>();
      final pluralGate = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => DeckOptionsEditor(
                    deckName: 'Languages',
                    initialNewPerDay: 32,
                    initialReviewsPerDay: 215,
                    initialAutoAdvance: _autoAdvance,
                    onSave: (
                      _,
                      _,
                      _, {
                      fsrsParamSearch,
                      fsrsParameters,
                      desiredRetention,
                      historicalRetention,
                      updateDeckDesiredRetention,
                      deckDesiredRetention,
                      fsrsReschedule,
                      easyDaysPercentages,
                      learnSteps,
                      newCardInsertOrder,
                      newCardGatherPriority,
                      newCardSortOrder,
                      newMix,
                      interdayLearningMix,
                      reviewOrder,
                      graduatingIntervalGood,
                      graduatingIntervalEasy,
                      maximumReviewInterval,
                      initialEase,
                      easyMultiplier,
                      intervalMultiplier,
                      hardMultiplier,
                      lapseMultiplier,
                      buryNew,
                      buryReviews,
                      buryInterdayLearning,
                      disableAutoplay,
                      skipQuestionWhenReplayingAnswer,
                      relearnSteps,
                      minimumLapseInterval,
                      leechThreshold,
                      leechAction,
                      ignoreRevlogsBeforeDate,
                    }) async {},
                    onOptimize:
                        ({required onProgress, required shouldAbort}) async {
                          onProgress(
                            FsrsTrainingProgress(
                              splits: [
                                FsrsTrainingSplitProgress(
                                  epoch: 1,
                                  epochTotal: 2,
                                  itemsProcessed: 20,
                                  itemsTotal: 20,
                                ),
                              ],
                              finished: false,
                              reviews: 1,
                              currentPreset: 2,
                              totalPresets: 4,
                            ),
                          );
                          await singularGate.future;
                          onProgress(
                            FsrsTrainingProgress(
                              splits: [
                                FsrsTrainingSplitProgress(
                                  epoch: 1,
                                  epochTotal: 2,
                                  itemsProcessed: 20,
                                  itemsTotal: 20,
                                ),
                              ],
                              finished: false,
                              reviews: 45,
                              currentPreset: 2,
                              totalPresets: 4,
                            ),
                          );
                          await pluralGate.future;
                          onProgress(
                            FsrsTrainingProgress(
                              splits: [
                                FsrsTrainingSplitProgress(
                                  epoch: 2,
                                  epochTotal: 2,
                                  itemsProcessed: 20,
                                  itemsTotal: 20,
                                ),
                              ],
                              finished: true,
                              reviews: 45,
                              currentPreset: 2,
                              totalPresets: 4,
                            ),
                          );
                        },
                  ),
                ),
                child: const Text('Open optimizer progress'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open optimizer progress'));
      await tester.pumpAndSettle();
      final optimizeButton = find.byKey(
        const ValueKey('deck-fsrs-optimize-all'),
      );
      await tester.ensureVisible(optimizeButton);
      await tester.tap(optimizeButton);
      await tester.pump();
      expect(find.text('50.0% of 1 review · Preset 2 of 4'), findsOneWidget);
      final progressSemantics = tester.getSemantics(
        find.byType(LinearProgressIndicator).last,
      );
      expect(progressSemantics.label, contains('50.0% of 1 review'));
      expect(progressSemantics.flagsCollection.isLiveRegion, isTrue);

      singularGate.complete();
      await tester.pump();
      expect(find.text('50.0% of 45 reviews · Preset 2 of 4'), findsOneWidget);

      pluralGate.complete();
      await tester.pump();
      expect(
        find.text('Checking for improvement · 45 reviews · Preset 2 of 4'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
    },
  );

  testWidgets('discard drops the FSRS parameter-search draft', (tester) async {
    var saveCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            onComputeFsrsParameters: ({
              required onProgress,
              required shouldAbort,
            }) async => result(List<double>.filled(17, 0.5)),
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParamSearch,
                  fsrsParameters,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  saveCalls++;
                },
          ),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('deck-fsrs-param-search')),
      'tag:discard-me',
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(saveCalls, 0);
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('rounds stored Float32 seconds without marking options changed', (
    tester,
  ) async {
    var saveCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: const DeckAutoAdvanceOptions(
              questionAction: QuestionAction.showAnswer,
              answerAction: AnswerAction.buryCard,
              secondsToShowQuestion: 1.2345677614212036,
              secondsToShowAnswer: 3.0999999046325684,
              waitForAudio: true,
            ),
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParamSearch,
                  fsrsParameters,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  saveCount++;
                },
          ),
        ),
      ),
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('deck-question-seconds')),
          )
          .controller!
          .text,
      '1.2345678',
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(find.byKey(const ValueKey('deck-fsrs-health-check')), findsNothing);
    expect(
      find.byKey(const ValueKey('deck-fsrs-desired-retention')),
      findsNothing,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(saveCount, 0);
    expect(find.text('Discard changes?'), findsNothing);
  });

  testWidgets(
    'shared FSRS retention displays a percentage draft and blocks FSRS actions',
    (tester) async {
      final initial = List<double>.filled(17, 0.5);
      double? savedRetention;
      var computeCalls = 0;
      var optimizeCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DeckOptionsEditor(
              deckName: 'Languages',
              initialNewPerDay: 32,
              initialReviewsPerDay: 215,
              initialAutoAdvance: _autoAdvance,
              initialFsrsParameters: initial,
              initialFsrsDesiredRetention: 0.9,
              onSave:
                  (
                    _,
                    _,
                    _, {
                    fsrsParamSearch,
                    fsrsParameters,
                    desiredRetention,
                    historicalRetention,
                    updateDeckDesiredRetention,
                    deckDesiredRetention,
                    fsrsReschedule,
                    easyDaysPercentages,
                    learnSteps,
                    newCardInsertOrder,
                    newCardGatherPriority,
                    newCardSortOrder,
                    newMix,
                    interdayLearningMix,
                    reviewOrder,
                    graduatingIntervalGood,
                    graduatingIntervalEasy,
                    maximumReviewInterval,
                    initialEase,
                    easyMultiplier,
                    intervalMultiplier,
                    hardMultiplier,
                    lapseMultiplier,
                    buryNew,
                    buryReviews,
                    buryInterdayLearning,
                    disableAutoplay,
                    skipQuestionWhenReplayingAnswer,
                    relearnSteps,
                    minimumLapseInterval,
                    leechThreshold,
                    leechAction,
                    ignoreRevlogsBeforeDate,
                  }) async {
                    savedRetention = desiredRetention;
                  },
              onComputeFsrsParameters:
                  ({required onProgress, required shouldAbort}) async {
                    computeCalls++;
                    return result(initial);
                  },
              onOptimize: ({required onProgress, required shouldAbort}) async {
                optimizeCalls++;
              },
            ),
          ),
        ),
      );

      final field = find.byKey(const ValueKey('deck-fsrs-desired-retention'));
      expect(tester.widget<TextField>(field).controller!.text, '90');
      expect(find.text('Desired retention'), findsOneWidget);
      await tester.enterText(field, '95');
      await tester.pump();
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const ValueKey('deck-fsrs-compute-current')),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const ValueKey('deck-fsrs-optimize-all')),
            )
            .onPressed,
        isNull,
      );
      expect(savedRetention, isNull);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      final normalized = ByteData(4)..setFloat32(0, 0.95);
      expect(savedRetention, normalized.getFloat32(0));
      expect(computeCalls, 0);
      expect(optimizeCalls, 0);
    },
  );

  testWidgets(
    'shared FSRS retention rejects invalid input and can be discarded',
    (tester) async {
      var saveCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DeckOptionsEditor(
              deckName: 'Languages',
              initialNewPerDay: 32,
              initialReviewsPerDay: 215,
              initialAutoAdvance: _autoAdvance,
              initialFsrsDesiredRetention: 0.9,
              onSave:
                  (
                    _,
                    _,
                    _, {
                    fsrsParamSearch,
                    fsrsParameters,
                    desiredRetention,
                    historicalRetention,
                    updateDeckDesiredRetention,
                    deckDesiredRetention,
                    fsrsReschedule,
                    easyDaysPercentages,
                    learnSteps,
                    newCardInsertOrder,
                    newCardGatherPriority,
                    newCardSortOrder,
                    newMix,
                    interdayLearningMix,
                    reviewOrder,
                    graduatingIntervalGood,
                    graduatingIntervalEasy,
                    maximumReviewInterval,
                    initialEase,
                    easyMultiplier,
                    intervalMultiplier,
                    hardMultiplier,
                    lapseMultiplier,
                    buryNew,
                    buryReviews,
                    buryInterdayLearning,
                    disableAutoplay,
                    skipQuestionWhenReplayingAnswer,
                    relearnSteps,
                    minimumLapseInterval,
                    leechThreshold,
                    leechAction,
                    ignoreRevlogsBeforeDate,
                  }) async {
                    saveCalls++;
                  },
            ),
          ),
        ),
      );
      final field = find.byKey(const ValueKey('deck-fsrs-desired-retention'));
      for (final value in ['69.99', '99.01', 'NaN', 'Infinity', '']) {
        await tester.enterText(field, value);
        await tester.pump();
        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(saveCalls, 0, reason: value);
        expect(
          find.text('Enter a desired retention between 70% and 99%.'),
          findsOneWidget,
          reason: value,
        );
      }
      await tester.enterText(field, '70');
      await tester.pump();
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(saveCalls, 0);
      expect(find.text('Discard changes?'), findsNothing);
    },
  );

  testWidgets('deck FSRS retention tab saves and clears only its override', (
    tester,
  ) async {
    double? savedSharedRetention;
    double? savedDeckRetention;
    var updateDeckRetention = false;
    var saveCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            initialFsrsDesiredRetention: 0.9,
            initialFsrsDeckDesiredRetention: null,
            enableFsrsDesiredRetentionTabs: true,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParamSearch,
                  fsrsParameters,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention = false,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  saveCalls++;
                  savedSharedRetention = desiredRetention;
                  updateDeckRetention = updateDeckDesiredRetention == true;
                  savedDeckRetention = deckDesiredRetention;
                },
          ),
        ),
      ),
    );
    expect(find.text('Preset'), findsOneWidget);
    expect(find.text('This deck'), findsOneWidget);
    await tester.ensureVisible(find.text('This deck'));
    await tester.tap(find.text('This deck'));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('deck-fsrs-desired-retention'));
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    await tester.enterText(field, '95');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saveCalls, 1);
    expect(savedSharedRetention, isNull);
    expect(updateDeckRetention, isTrue);
    expect(savedDeckRetention, closeTo(0.95, 0.000001));

    await tester.enterText(field, '');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saveCalls, 2);
    expect(updateDeckRetention, isTrue);
    expect(savedDeckRetention, isNull);

    await tester.enterText(field, '92');
    await tester.pump();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(saveCalls, 2);
  });

  testWidgets(
    'deck FSRS retention preserves stored Float32 precision when untouched',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DeckOptionsEditor(
              deckName: 'Languages',
              initialNewPerDay: 32,
              initialReviewsPerDay: 215,
              initialAutoAdvance: _autoAdvance,
              initialFsrsDesiredRetention: 0.9,
              initialFsrsDeckDesiredRetention: 0.90123,
              enableFsrsDesiredRetentionTabs: true,
              onSave: (
                _,
                _,
                _, {
                fsrsParamSearch,
                fsrsParameters,
                desiredRetention,
                historicalRetention,
                updateDeckDesiredRetention,
                deckDesiredRetention,
                fsrsReschedule,
                easyDaysPercentages,
                learnSteps,
                newCardInsertOrder,
                newCardGatherPriority,
                newCardSortOrder,
                newMix,
                interdayLearningMix,
                reviewOrder,
                graduatingIntervalGood,
                graduatingIntervalEasy,
                maximumReviewInterval,
                initialEase,
                easyMultiplier,
                intervalMultiplier,
                hardMultiplier,
                lapseMultiplier,
                buryNew,
                buryReviews,
                buryInterdayLearning,
                disableAutoplay,
                skipQuestionWhenReplayingAnswer,
                relearnSteps,
                minimumLapseInterval,
                leechThreshold,
                leechAction,
                ignoreRevlogsBeforeDate,
              }) async {},
            ),
          ),
        ),
      );
      await tester.ensureVisible(find.text('This deck'));
      await tester.tap(find.text('This deck'));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('deck-fsrs-desired-retention'));
      expect(tester.widget<TextField>(field).controller!.text, '90.123');
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull,
      );
    },
  );

  testWidgets('manual FSRS editing unlocks accessibly and keeps a draft', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final initial = List<double>.filled(17, 0.5);
    List<double>? saved;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            initialFsrsParameters: initial,
            onSave: (
              _,
              _,
              _, {
              fsrsParamSearch,
              fsrsParameters,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async => saved = fsrsParameters,
            onComputeFsrsParameters: ({
              required onProgress,
              required shouldAbort,
            }) async => result(initial),
            onOptimize: ({required onProgress, required shouldAbort}) async {},
          ),
        ),
      ),
    );

    final unlock = find.byKey(const ValueKey('deck-fsrs-unlock-editing'));
    await tester.ensureVisible(unlock);
    expect(
      find.bySemanticsLabel('Unlock manual editing (activate 3 times quickly)'),
      findsWidgets,
    );
    final input = tester.widget<TextField>(
      find.byKey(const ValueKey('deck-fsrs-manual-parameters')),
    );
    expect(input.enabled, isFalse);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    for (var i = 0; i < 3; i++) {
      await tester.tap(unlock);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(
      find.textContaining('Manual FSRS parameter editing is unlocked.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('deck-fsrs-manual-parameters')),
          )
          .enabled,
      isTrue,
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-fsrs-manual-parameters')),
      List<double>.filled(17, 0.75).join(', '),
    );
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    final compute = find.byKey(const ValueKey('deck-fsrs-compute-current'));
    final optimize = find.byKey(const ValueKey('deck-fsrs-optimize-all'));
    expect(tester.widget<TextButton>(compute).onPressed, isNull);
    expect(tester.widget<TextButton>(optimize).onPressed, isNull);
    expect(saved, isNull);
    await tester.pumpAndSettle();
    final relock = find.byKey(const ValueKey('deck-fsrs-relock-editing'));
    await tester.ensureVisible(relock);
    await tester.tap(relock);
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('deck-fsrs-manual-parameters')),
          )
          .enabled,
      isFalse,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saved, List<double>.filled(17, 0.75));
    semantics.dispose();
  });

  testWidgets(
    'manual FSRS vectors reject invalid length and non-finite values',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final initial = List<double>.filled(21, 0.5);
      var saveCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DeckOptionsEditor(
              deckName: 'Languages',
              initialNewPerDay: 32,
              initialReviewsPerDay: 215,
              initialAutoAdvance: _autoAdvance,
              initialFsrsParameters: initial,
              onSave: (
                _,
                _,
                _, {
                fsrsParamSearch,
                fsrsParameters,
                desiredRetention,
                historicalRetention,
                updateDeckDesiredRetention,
                deckDesiredRetention,
                fsrsReschedule,
                easyDaysPercentages,
                learnSteps,
                newCardInsertOrder,
                newCardGatherPriority,
                newCardSortOrder,
                newMix,
                interdayLearningMix,
                reviewOrder,
                graduatingIntervalGood,
                graduatingIntervalEasy,
                maximumReviewInterval,
                initialEase,
                easyMultiplier,
                intervalMultiplier,
                hardMultiplier,
                lapseMultiplier,
                buryNew,
                buryReviews,
                buryInterdayLearning,
                disableAutoplay,
                skipQuestionWhenReplayingAnswer,
                relearnSteps,
                minimumLapseInterval,
                leechThreshold,
                leechAction,
                ignoreRevlogsBeforeDate,
              }) async => saveCalls++,
              onComputeFsrsParameters: ({
                required onProgress,
                required shouldAbort,
              }) async => result(initial),
            ),
          ),
        ),
      );
      final unlock = find.byKey(const ValueKey('deck-fsrs-unlock-editing'));
      await tester.ensureVisible(unlock);
      for (var i = 0; i < 3; i++) {
        await tester.tap(unlock);
        await tester.pump(const Duration(milliseconds: 100));
      }
      final field = find.byKey(const ValueKey('deck-fsrs-manual-parameters'));
      await tester.enterText(field, '1, 2, 3');
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(saveCalls, 0);
      expect(
        find.text('Enter 0, 17, 19, or 21 comma-separated FSRS parameters.'),
        findsOneWidget,
      );

      await tester.enterText(field, List<double>.filled(21, 1).join(', '));
      await tester.pump();
      await tester.enterText(
        field,
        'Infinity, ${List<double>.filled(20, 1).join(', ')}',
      );
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(saveCalls, 0);
      expect(find.textContaining('finite'), findsOneWidget);
    },
  );

  testWidgets('discarding manual FSRS edits keeps health preference separate', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final initial = List<double>.filled(21, 0.5);
    var saveCalls = 0;
    var preferenceCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            initialFsrsParameters: initial,
            onSave: (
              _,
              _,
              _, {
              fsrsParamSearch,
              fsrsParameters,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async => saveCalls++,
            onFsrsHealthCheckChanged: (_) async => preferenceCalls++,
            onComputeFsrsParameters: ({
              required onProgress,
              required shouldAbort,
            }) async => result(initial),
          ),
        ),
      ),
    );
    final unlock = find.byKey(const ValueKey('deck-fsrs-unlock-editing'));
    for (var i = 0; i < 3; i++) {
      await tester.ensureVisible(unlock);
      await tester.tap(unlock);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.enterText(
      find.byKey(const ValueKey('deck-fsrs-manual-parameters')),
      List<double>.filled(21, 0.75).join(', '),
    );
    await tester.pump();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(saveCalls, 0);
    expect(preferenceCalls, 0);
  });

  testWidgets(
    'persists the collection-wide FSRS health setting with visible retry',
    (tester) async {
      var fail = true;
      var preferenceWrites = 0;
      var deckOptionWrites = 0;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DeckOptionsEditor(
              deckName: 'Languages',
              initialNewPerDay: 32,
              initialReviewsPerDay: 215,
              initialAutoAdvance: _autoAdvance,
              initialFsrsHealthCheckEnabled: true,
              onSave:
                  (
                    _,
                    _,
                    _, {
                    fsrsParamSearch,
                    fsrsParameters,
                    desiredRetention,
                    historicalRetention,
                    updateDeckDesiredRetention,
                    deckDesiredRetention,
                    fsrsReschedule,
                    easyDaysPercentages,
                    learnSteps,
                    newCardInsertOrder,
                    newCardGatherPriority,
                    newCardSortOrder,
                    newMix,
                    interdayLearningMix,
                    reviewOrder,
                    graduatingIntervalGood,
                    graduatingIntervalEasy,
                    maximumReviewInterval,
                    initialEase,
                    easyMultiplier,
                    intervalMultiplier,
                    hardMultiplier,
                    lapseMultiplier,
                    buryNew,
                    buryReviews,
                    buryInterdayLearning,
                    disableAutoplay,
                    skipQuestionWhenReplayingAnswer,
                    relearnSteps,
                    minimumLapseInterval,
                    leechThreshold,
                    leechAction,
                    ignoreRevlogsBeforeDate,
                  }) async {
                    deckOptionWrites++;
                  },
              onFsrsHealthCheckChanged: (enabled) async {
                preferenceWrites++;
                if (fail) throw StateError('preference write failed');
              },
            ),
          ),
        ),
      );

      expect(
        find.text(
          'Shared across this collection; only current-preset computation runs the health check.',
        ),
        findsOneWidget,
      );
      final toggle = find.byKey(const ValueKey('deck-fsrs-health-check'));
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(preferenceWrites, 1);
      expect(deckOptionWrites, 0);
      expect(
        find.text('Could not save the FSRS health-check setting.'),
        findsOneWidget,
      );

      fail = false;
      final retry = find.byKey(const ValueKey('deck-fsrs-health-check-retry'));
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(preferenceWrites, 2);
      expect(
        find.text('Could not save the FSRS health-check setting.'),
        findsNothing,
      );
      expect(deckOptionWrites, 0);
    },
  );

  testWidgets(
    'defers closing while the collection preference write is pending',
    (tester) async {
      final pendingWrite = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DeckOptionsEditor(
              deckName: 'Languages',
              initialNewPerDay: 32,
              initialReviewsPerDay: 215,
              initialAutoAdvance: _autoAdvance,
              initialFsrsHealthCheckEnabled: true,
              onSave: (
                _,
                _,
                _, {
                fsrsParamSearch,
                fsrsParameters,
                desiredRetention,
                historicalRetention,
                updateDeckDesiredRetention,
                deckDesiredRetention,
                fsrsReschedule,
                easyDaysPercentages,
                learnSteps,
                newCardInsertOrder,
                newCardGatherPriority,
                newCardSortOrder,
                newMix,
                interdayLearningMix,
                reviewOrder,
                graduatingIntervalGood,
                graduatingIntervalEasy,
                maximumReviewInterval,
                initialEase,
                easyMultiplier,
                intervalMultiplier,
                hardMultiplier,
                lapseMultiplier,
                buryNew,
                buryReviews,
                buryInterdayLearning,
                disableAutoplay,
                skipQuestionWhenReplayingAnswer,
                relearnSteps,
                minimumLapseInterval,
                leechThreshold,
                leechAction,
                ignoreRevlogsBeforeDate,
              }) async {},
              onFsrsHealthCheckChanged: (_) => pendingWrite.future,
            ),
          ),
        ),
      );
      final toggle = find.byKey(const ValueKey('deck-fsrs-health-check'));
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pump();

      final close = find.widgetWithText(TextButton, 'Close');
      expect(tester.widget<TextButton>(close).onPressed, isNull);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(DeckOptionsEditor), findsOneWidget);
      expect(find.text('Discard changes?'), findsNothing);

      pendingWrite.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<TextButton>(close).onPressed, isNotNull);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byType(DeckOptionsEditor), findsNothing);
    },
  );

  testWidgets('edits every Auto Advance field and rejects invalid durations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
    DeckAutoAdvanceOptions? saved;
    var saves = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            onSave:
                (
                  _,
                  _,
                  autoAdvance, {
                  fsrsParamSearch,
                  fsrsParameters,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  saves++;
                  saved = autoAdvance;
                },
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final questionAction = find.byKey(const ValueKey('deck-question-action'));
    await Scrollable.ensureVisible(
      tester.element(questionAction),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(questionAction);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show reminder').last);
    await tester.pumpAndSettle();
    final answerAction = find.byKey(const ValueKey('deck-answer-action'));
    await Scrollable.ensureVisible(
      tester.element(answerAction),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(answerAction);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Answer Good').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('deck-question-seconds')),
      '1.5',
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-answer-seconds')),
      '2.25',
    );
    final waitForAudio = find.byKey(const ValueKey('deck-wait-for-audio'));
    await Scrollable.ensureVisible(
      tester.element(waitForAudio),
      alignment: 0.5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-wait-for-audio')));
    await tester.pumpAndSettle();
    final save = find.text('Save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saves, 1);
    expect(saved!.questionAction, QuestionAction.showReminder);
    expect(saved!.answerAction, AnswerAction.answerGood);
    expect(saved!.secondsToShowQuestion, 1.5);
    expect(saved!.secondsToShowAnswer, 2.25);
    expect(saved!.waitForAudio, isFalse);

    await tester.enterText(
      find.byKey(const ValueKey('deck-question-seconds')),
      '1.2.3',
    );
    await tester.pump();
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saves, 1);
    expect(
      find.text(
        'Enter whole numbers between 0 and 9999 and non-negative seconds.',
      ),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-question-seconds')),
      '1e39',
    );
    await tester.pump();
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saves, 1);
    expect(
      find.text(
        'Enter whole numbers between 0 and 9999 and non-negative seconds.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('shows limits, saves edits, and reports storage failures', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    tester.view.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
    var newLimit = 32;
    var reviewLimit = 215;
    var fail = false;
    var fsrsReloadCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showDialog<bool>(
                context: context,
                builder: (_) => DeckOptionsEditor(
                  deckName: 'Languages',
                  initialNewPerDay: newLimit,
                  initialReviewsPerDay: reviewLimit,
                  initialAutoAdvance: _autoAdvance,
                  onSave:
                      (
                        newPerDay,
                        reviewsPerDay,
                        autoAdvance, {
                        fsrsParamSearch,
                        fsrsParameters,
                        desiredRetention,
                        historicalRetention,
                        updateDeckDesiredRetention,
                        deckDesiredRetention,
                        fsrsReschedule,
                        easyDaysPercentages,
                        learnSteps,
                        newCardInsertOrder,
                        newCardGatherPriority,
                        newCardSortOrder,
                        newMix,
                        interdayLearningMix,
                        reviewOrder,
                        graduatingIntervalGood,
                        graduatingIntervalEasy,
                        maximumReviewInterval,
                        initialEase,
                        easyMultiplier,
                        intervalMultiplier,
                        hardMultiplier,
                        lapseMultiplier,
                        buryNew,
                        buryReviews,
                        buryInterdayLearning,
                        disableAutoplay,
                        skipQuestionWhenReplayingAnswer,
                        relearnSteps,
                        minimumLapseInterval,
                        leechThreshold,
                        leechAction,
                        ignoreRevlogsBeforeDate,
                      }) async {
                        if (fail) throw StateError('write failed');
                        newLimit = newPerDay;
                        reviewLimit = reviewsPerDay;
                      },
                  onReloadFsrsParameters: () async {
                    fsrsReloadCalls++;
                    throw StateError('unused FSRS reload');
                  },
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('32'), findsOneWidget);
    expect(find.text('215'), findsOneWidget);
    expect(find.text('Question action'), findsOneWidget);
    expect(find.text('Answer action'), findsOneWidget);
    expect(find.text('Wait for audio'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('deck-new-limit')),
      '10000',
    );
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('deck-new-limit')))
          .controller!
          .text,
      '10000',
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Enter whole numbers between 0 and 9999 and non-negative seconds.',
      ),
      findsOneWidget,
    );
    expect(newLimit, 32);

    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '40');
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('deck-review-limit')),
      '250',
    );
    await tester.pump();
    fail = true;
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Could not save deck options.'), findsOneWidget);
    expect(find.byType(DeckOptionsEditor), findsOneWidget);
    expect(newLimit, 32);

    fail = false;
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(newLimit, 40);
    expect(reviewLimit, 250);
    expect(fsrsReloadCalls, 0);
    expect(
      find.text(
        'Deck options were saved, but FSRS parameters could not be reloaded.',
      ),
      findsNothing,
    );
    expect(find.byType(DeckOptionsEditor), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '040');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('guards edits and reports responsive optimization cancellation', (
    tester,
  ) async {
    final optimizationGate = Completer<void>();
    var abortRequestedAtCompletion = false;
    var completionCount = 0;
    var optimizerCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => DeckOptionsEditor(
                  deckName: 'Languages',
                  initialNewPerDay: 32,
                  initialReviewsPerDay: 215,
                  initialAutoAdvance: _autoAdvance,
                  onSave: (
                    _,
                    _,
                    _, {
                    fsrsParamSearch,
                    fsrsParameters,
                    desiredRetention,
                    historicalRetention,
                    updateDeckDesiredRetention,
                    deckDesiredRetention,
                    fsrsReschedule,
                    easyDaysPercentages,
                    learnSteps,
                    newCardInsertOrder,
                    newCardGatherPriority,
                    newCardSortOrder,
                    newMix,
                    interdayLearningMix,
                    reviewOrder,
                    graduatingIntervalGood,
                    graduatingIntervalEasy,
                    maximumReviewInterval,
                    initialEase,
                    easyMultiplier,
                    intervalMultiplier,
                    hardMultiplier,
                    lapseMultiplier,
                    buryNew,
                    buryReviews,
                    buryInterdayLearning,
                    disableAutoplay,
                    skipQuestionWhenReplayingAnswer,
                    relearnSteps,
                    minimumLapseInterval,
                    leechThreshold,
                    leechAction,
                    ignoreRevlogsBeforeDate,
                  }) async {},
                  onOptimize:
                      ({required onProgress, required shouldAbort}) async {
                        optimizerCalls++;
                        onProgress(
                          FsrsTrainingProgress(
                            splits: [
                              FsrsTrainingSplitProgress(
                                epoch: 1,
                                epochTotal: 2,
                                itemsProcessed: 8,
                                itemsTotal: 16,
                              ),
                            ],
                            finished: false,
                            reviews: 128,
                            currentPreset: 1,
                            totalPresets: 4,
                          ),
                        );
                        await optimizationGate.future;
                        abortRequestedAtCompletion = shouldAbort();
                        if (abortRequestedAtCompletion) {
                          throw const FsrsTrainingInterrupted();
                        }
                      },
                  onOptimized: () => completionCount++,
                ),
              ),
              child: const Text('Open optimizer'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open optimizer'));
    await tester.pumpAndSettle();
    final optimizeButton = find.byKey(const ValueKey('deck-fsrs-optimize-all'));
    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '33');
    await tester.pump();
    expect(tester.widget<TextButton>(optimizeButton).onPressed, isNull);
    expect(optimizerCalls, 0);

    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '32');
    await tester.pump();
    await tester.ensureVisible(optimizeButton);
    await tester.tap(optimizeButton);
    await tester.pump();
    expect(optimizerCalls, 1);
    expect(find.text('25.0% of 128 reviews · Preset 1 of 4'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('deck-fsrs-optimize-cancel')));
    await tester.pump();
    optimizationGate.complete();
    await tester.pumpAndSettle();

    expect(abortRequestedAtCompletion, isTrue);
    expect(completionCount, 0);
    expect(find.text('FSRS optimization cancelled.'), findsOneWidget);
  });

  testWidgets('reports optimizer errors without a success callback', (
    tester,
  ) async {
    var completionCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            onSave: (
              _,
              _,
              _, {
              fsrsParamSearch,
              fsrsParameters,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
            onOptimize: ({required onProgress, required shouldAbort}) async {
              throw StateError('optimizer failed');
            },
            onOptimized: () => completionCount++,
          ),
        ),
      ),
    );

    final optimizeButton = find.byKey(const ValueKey('deck-fsrs-optimize-all'));
    await tester.ensureVisible(optimizeButton);
    await tester.tap(optimizeButton);
    await tester.pumpAndSettle();

    expect(find.text('Could not optimize FSRS parameters.'), findsOneWidget);
    expect(completionCount, 0);
    expect(find.byType(DeckOptionsEditor), findsOneWidget);
  });

  testWidgets('current-preset computation stays draft-only until Save', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final initial = List<double>.filled(21, 1.0);
    final computed = List<double>.filled(21, 1.0)..[4] = 1.23456;
    final edited = List<double>.of(computed)..[0] = 2.5;
    final float32Edited = edited
        .map((value) => (Float32List(1)..[0] = value)[0])
        .toList();
    List<double>? persisted;
    var saveCalls = 0;
    var allPresetOptimizeCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            initialFsrsParameters: initial,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParamSearch,
                  fsrsParameters,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  saveCalls++;
                  persisted = fsrsParameters;
                },
            onComputeFsrsParameters: ({
              required onProgress,
              required shouldAbort,
            }) async => result(computed),
            onOptimize: ({required onProgress, required shouldAbort}) async {
              allPresetOptimizeCalls++;
            },
            onReloadFsrsParameters: () async => persisted ?? computed,
          ),
        ),
      ),
    );

    final save = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(save.onPressed, isNull);
    final compute = find.byKey(const ValueKey('deck-fsrs-compute-current'));
    await tester.ensureVisible(compute);
    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '33');
    await tester.pump();
    expect(tester.widget<TextButton>(compute).onPressed, isNull);
    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '32');
    await tester.pump();
    expect(tester.widget<TextButton>(compute).onPressed, isNotNull);
    await tester.ensureVisible(compute);
    await tester.pumpAndSettle();
    await tester.tap(compute);
    await tester.pumpAndSettle();
    expect(find.textContaining('1.2346'), findsOneWidget);
    expect(
      tester
          .widget<SelectableText>(
            find.byKey(const ValueKey('deck-fsrs-computed-parameters')),
          )
          .data,
      contains('1.2346'),
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    expect(saveCalls, 0);
    expect(allPresetOptimizeCalls, 0);
    expect(persisted, isNull);

    final parametersField = find.byKey(
      const ValueKey('deck-fsrs-manual-parameters'),
    );
    expect(
      tester.widget<TextField>(parametersField).controller!.text,
      contains('1.23456'),
    );
    final unlock = find.byKey(const ValueKey('deck-fsrs-unlock-editing'));
    final dialogScrollView = find.byKey(
      const ValueKey('deck-options-content-scroll'),
    );
    final dialogScrollable = find
        .descendant(of: dialogScrollView, matching: find.byType(Scrollable))
        .first;
    for (var i = 0; i < 3; i++) {
      await tester.scrollUntilVisible(
        unlock,
        100,
        scrollable: dialogScrollable,
      );
      await tester.ensureVisible(unlock);
      await tester.tap(unlock);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.enterText(parametersField, edited.join(', '));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saveCalls, 1);
    expect(persisted, float32Edited);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets('current-preset optimal and no-history results stay unchanged', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final initial = List<double>.filled(21, 1.0);
    var computeCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            initialFsrsParameters: initial,
            onSave: (
              _,
              _,
              _, {
              fsrsParamSearch,
              fsrsParameters,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
            onComputeFsrsParameters:
                ({required onProgress, required shouldAbort}) async {
                  computeCount++;
                  return computeCount == 1
                      ? result(const [], items: 0)
                      : result(List<double>.filled(21, 1.00001));
                },
          ),
        ),
      ),
    );
    final compute = find.byKey(const ValueKey('deck-fsrs-compute-current'));
    await tester.ensureVisible(compute);
    await tester.tap(compute);
    await tester.pumpAndSettle();
    expect(
      find.text('No review history is available for FSRS computation.'),
      findsOneWidget,
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.tap(compute);
    await tester.pumpAndSettle();
    expect(find.text('FSRS parameters are already optimal.'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
  });

  testWidgets('current-preset computation reports progress and cancellation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final gate = Completer<void>();
    var calls = 0;
    var allPresetOptimizeCalls = 0;
    var abortedAtCompletion = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            onSave: (
              _,
              _,
              _, {
              fsrsParamSearch,
              fsrsParameters,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
            onOptimize: ({required onProgress, required shouldAbort}) async {
              allPresetOptimizeCalls++;
            },
            onComputeFsrsParameters:
                ({required onProgress, required shouldAbort}) async {
                  calls++;
                  if (calls == 2) throw StateError('temporary compute failure');
                  if (calls >= 3) {
                    return result(List<double>.filled(21, 2));
                  }
                  onProgress(
                    FsrsTrainingProgress(
                      splits: [
                        FsrsTrainingSplitProgress(
                          epoch: 1,
                          epochTotal: 2,
                          itemsProcessed: 8,
                          itemsTotal: 16,
                        ),
                      ],
                      finished: false,
                    ),
                  );
                  await gate.future;
                  abortedAtCompletion = shouldAbort();
                  if (abortedAtCompletion) {
                    // Models Core's optional health-check phase, which can
                    // finish and return even after cancellation was requested.
                    return result(List<double>.filled(21, 2));
                  }
                  throw StateError('retryable compute error');
                },
          ),
        ),
      ),
    );
    final computeButton = find.byKey(
      const ValueKey('deck-fsrs-compute-current'),
    );
    await tester.ensureVisible(computeButton);
    await tester.tap(computeButton);
    await tester.pump();
    expect(
      tester
          .widget<TextButton>(
            find.byKey(const ValueKey('deck-fsrs-optimize-all')),
          )
          .onPressed,
      isNull,
    );
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('deck-fsrs-compute-cancel')));
    await tester.pump();
    expect(find.text('Cancelling FSRS parameter computation…'), findsOneWidget);
    gate.complete();
    await tester.pumpAndSettle();
    expect(abortedAtCompletion, isTrue);
    expect(find.text('FSRS parameter computation cancelled.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('deck-fsrs-computed-parameters')),
      findsNothing,
    );
    expect(calls, 1);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.ensureVisible(computeButton);
    await tester.tap(computeButton);
    await tester.pumpAndSettle();
    expect(find.text('Could not compute FSRS parameters.'), findsOneWidget);
    expect(find.byType(DeckOptionsEditor), findsOneWidget);
    await tester.ensureVisible(computeButton);
    await tester.tap(computeButton);
    await tester.pumpAndSettle();
    expect(calls, 3);
    expect(allPresetOptimizeCalls, 0);
    expect(find.textContaining('2.0000'), findsOneWidget);
  });

  testWidgets('discard drops computed current-preset parameters', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final initial = List<double>.filled(21, 1.0);
    final computed = List<double>.filled(21, 1.0)..[0] = 2.0;
    var saveCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            initialFsrsParameters: initial,
            onSave: (
              _,
              _,
              _, {
              fsrsParamSearch,
              fsrsParameters,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async => saveCalls++,
            onComputeFsrsParameters: ({
              required onProgress,
              required shouldAbort,
            }) async => result(computed),
          ),
        ),
      ),
    );
    final compute = find.byKey(const ValueKey('deck-fsrs-compute-current'));
    await tester.ensureVisible(compute);
    await tester.tap(compute);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckOptionsEditor), findsNothing);
    expect(saveCalls, 0);
  });

  testWidgets('reread failure does not turn a committed save into a retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final initial = List<double>.filled(21, 1);
    final computed = List<double>.filled(21, 2);
    var saveCalls = 0;
    var savedCallbacks = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Languages',
            initialNewPerDay: 32,
            initialReviewsPerDay: 215,
            initialAutoAdvance: _autoAdvance,
            initialFsrsParameters: initial,
            onSave: (
              _,
              _,
              _, {
              fsrsParamSearch,
              fsrsParameters,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async => saveCalls++,
            onSaved: () => savedCallbacks++,
            onComputeFsrsParameters: ({
              required onProgress,
              required shouldAbort,
            }) async => result(computed),
            onReloadFsrsParameters: () async => throw StateError('read failed'),
          ),
        ),
      ),
    );
    final compute = find.byKey(const ValueKey('deck-fsrs-compute-current'));
    await tester.ensureVisible(compute);
    await tester.tap(compute);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(saveCalls, 1);
    expect(savedCallbacks, 1);
    expect(
      find.text(
        'Deck options were saved, but FSRS parameters could not be reloaded.',
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(saveCalls, 1);
  });
  testWidgets(
    'FSRS reschedule choice defaults off and is sent once with save',
    (tester) async {
      final savedChoices = <bool>[];
      var retention = 0.87;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DeckOptionsEditor(
              deckName: 'Languages',
              initialNewPerDay: 32,
              initialReviewsPerDay: 215,
              initialAutoAdvance: _autoAdvance,
              initialFsrsDesiredRetention: retention,
              enableFsrsDesiredRetentionTabs: true,
              onSave:
                  (
                    _,
                    _,
                    _, {
                    fsrsParameters,
                    fsrsParamSearch,
                    desiredRetention,
                    historicalRetention,
                    updateDeckDesiredRetention,
                    deckDesiredRetention,
                    fsrsReschedule,
                    easyDaysPercentages,
                    learnSteps,
                    newCardInsertOrder,
                    newCardGatherPriority,
                    newCardSortOrder,
                    newMix,
                    interdayLearningMix,
                    reviewOrder,
                    graduatingIntervalGood,
                    graduatingIntervalEasy,
                    maximumReviewInterval,
                    initialEase,
                    easyMultiplier,
                    intervalMultiplier,
                    hardMultiplier,
                    lapseMultiplier,
                    buryNew,
                    buryReviews,
                    buryInterdayLearning,
                    disableAutoplay,
                    skipQuestionWhenReplayingAnswer,
                    relearnSteps,
                    minimumLapseInterval,
                    leechThreshold,
                    leechAction,
                    ignoreRevlogsBeforeDate,
                  }) async {
                    savedChoices.add(fsrsReschedule ?? false);
                    if (desiredRetention != null) retention = desiredRetention;
                  },
            ),
          ),
        ),
      );

      final toggle = find.byKey(const ValueKey('deck-fsrs-reschedule'));
      await tester.ensureVisible(toggle);
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(savedChoices, isEmpty);

      final retentionField = find.byKey(
        const ValueKey('deck-fsrs-desired-retention'),
      );
      await tester.ensureVisible(retentionField);
      await tester.enterText(retentionField, '90');
      expect(tester.widget<TextField>(retentionField).controller!.text, '90');
      final newLimit = find.byKey(const ValueKey('deck-new-limit'));
      await tester.ensureVisible(newLimit);
      await tester.enterText(newLimit, '33');
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(savedChoices, [true]);
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);

      await tester.enterText(retentionField, '91');
      await tester.enterText(newLimit, '34');
      await tester.ensureVisible(find.text('Save'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(savedChoices, [true, false]);
    },
  );

  testWidgets('Easy Days controls stay draft-only until save', (tester) async {
    List<double>? savedEasyDays;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Easy Days',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            enableFsrsDesiredRetentionTabs: true,
            initialEasyDaysPercentages: const [1, 1, 1, 1, 1, 1, 1],
            initialFsrsEnabled: true,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  fsrsReschedule,
                  ignoreRevlogsBeforeDate,
                }) async {
                  savedEasyDays = easyDaysPercentages;
                  expect(fsrsReschedule, isTrue);
                },
          ),
        ),
      ),
    );

    for (var day = 0; day < 7; day++) {
      final slider = tester.widget<Slider>(
        find.byKey(ValueKey('deck-easy-day-$day')),
      );
      expect(slider.min, 0);
      expect(slider.max, 1);
      expect(slider.divisions, 2);
      expect(slider.value, 1);
    }
    expect(find.bySemanticsLabel('Monday'), findsOneWidget);
    for (var day = 0; day < 7; day++) {
      tester
          .widget<Slider>(find.byKey(ValueKey('deck-easy-day-$day')))
          .onChanged!(day == 0 ? 0 : 0.5);
    }
    await tester.pump();
    expect(
      tester
          .widget<Slider>(find.byKey(const ValueKey('deck-easy-day-0')))
          .value,
      0,
    );
    expect(find.textContaining('Changing Easy Days'), findsOneWidget);
    expect(find.textContaining('at least one day to Normal'), findsOneWidget);
    final reschedule = find.byKey(const ValueKey('deck-fsrs-reschedule'));
    await tester.ensureVisible(reschedule);
    await tester.tap(reschedule);
    await tester.pumpAndSettle();
    expect(find.textContaining('Changing Easy Days'), findsNothing);
    expect(find.textContaining('at least one day to Normal'), findsOneWidget);
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(savedEasyDays, [0, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5]);
  });

  testWidgets('learning steps and new-card order are guarded drafts', (
    tester,
  ) async {
    List<double>? savedSteps;
    int? savedOrder;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Steps',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialLearnSteps: const [1, 10],
            initialDefaultLearnSteps: const [1, 10],
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  savedSteps = learnSteps;
                  savedOrder = newCardInsertOrder;
                },
          ),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('deck-learning-steps')),
      '30s 2m 3h',
    );
    final order = find.byKey(const ValueKey('deck-new-card-insert-order'));
    await tester.ensureVisible(order);
    await tester.tap(order);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Random').last);
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();

    expect(savedSteps, [0.5, 2, 180]);
    expect(savedOrder, 1);
  });

  testWidgets('unknown insertion order can be explicitly replaced with DUE', (
    tester,
  ) async {
    int? savedOrder;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Unknown order',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialNewCardInsertOrder: 99,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  savedOrder = newCardInsertOrder;
                },
          ),
        ),
      ),
    );
    expect(
      find.text(
        'Unrecognized saved order (99); it will be kept until changed.',
      ),
      findsOneWidget,
    );
    final order = find.byKey(const ValueKey('deck-new-card-insert-order'));
    await tester.ensureVisible(order);
    await tester.tap(order);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sequential (oldest cards first)').last);
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(savedOrder, 0);
  });

  testWidgets('save-and-optimize uses the last saved insertion order', (
    tester,
  ) async {
    int? savedOrder;
    int? optimizedOrder;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Order flow',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  savedOrder = newCardInsertOrder;
                },
            onSaveAndOptimize:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  required onProgress,
                  required shouldAbort,
                  ignoreRevlogsBeforeDate,
                }) async {
                  optimizedOrder = newCardInsertOrder;
                },
          ),
        ),
      ),
    );
    final order = find.byKey(const ValueKey('deck-new-card-insert-order'));
    await tester.ensureVisible(order);
    await tester.tap(order);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Random').last);
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(savedOrder, 1);

    await tester.ensureVisible(order);
    await tester.tap(order);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sequential (oldest cards first)').last);
    await tester.pumpAndSettle();
    final optimize = find.byKey(const ValueKey('deck-fsrs-save-optimize-all'));
    await tester.ensureVisible(optimize);
    await tester.pumpAndSettle();
    await tester.tap(optimize);
    await tester.pumpAndSettle();
    expect(optimizedOrder, 0);
  });

  testWidgets('discarding new-card drafts does not save them', (tester) async {
    var saveCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Discard new-card options',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  saveCalls++;
                },
          ),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-learning-steps')),
      '2m 12m',
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(saveCalls, 0);
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('learning-step warnings use Core interval boundaries', (
    tester,
  ) async {
    Widget editor({required bool fsrsEnabled}) => MaterialApp(
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: DeckOptionsEditor(
          key: ValueKey(fsrsEnabled),
          deckName: 'Warnings',
          initialNewPerDay: 20,
          initialReviewsPerDay: 200,
          initialAutoAdvance: _autoAdvance,
          initialFsrsEnabled: fsrsEnabled,
          initialGraduatingIntervalGood: 1,
          onSave: (
            _,
            _,
            _, {
            fsrsParameters,
            fsrsParamSearch,
            desiredRetention,
            historicalRetention,
            updateDeckDesiredRetention,
            deckDesiredRetention,
            fsrsReschedule,
            easyDaysPercentages,
            learnSteps,
            newCardInsertOrder,
            newCardGatherPriority,
            newCardSortOrder,
            newMix,
            interdayLearningMix,
            reviewOrder,
            graduatingIntervalGood,
            graduatingIntervalEasy,
            maximumReviewInterval,
            initialEase,
            easyMultiplier,
            intervalMultiplier,
            hardMultiplier,
            lapseMultiplier,
            buryNew,
            buryReviews,
            buryInterdayLearning,
            disableAutoplay,
            skipQuestionWhenReplayingAnswer,
            relearnSteps,
            minimumLapseInterval,
            leechThreshold,
            leechAction,
            ignoreRevlogsBeforeDate,
          }) async {},
        ),
      ),
    );

    await tester.pumpWidget(editor(fsrsEnabled: false));
    await tester.enterText(
      find.byKey(const ValueKey('deck-learning-steps')),
      '1d',
    );
    await tester.pump();
    expect(
      find.text(
        'The graduating interval should be longer than the final learning step.',
      ),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-learning-steps')),
      '2d',
    );
    await tester.pump();
    expect(
      find.text(
        'The graduating interval should be longer than the final learning step.',
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(editor(fsrsEnabled: true));
    await tester.enterText(
      find.byKey(const ValueKey('deck-learning-steps')),
      '1d',
    );
    await tester.pump();
    expect(
      find.text(
        'With FSRS enabled, learning steps of one day or longer are not recommended.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('discard drops Easy Days draft changes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Easy Days',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              fsrsReschedule,
              ignoreRevlogsBeforeDate,
            }) async {},
          ),
        ),
      ),
    );
    tester
        .widget<Slider>(find.byKey(const ValueKey('deck-easy-day-0')))
        .onChanged!(0);
    await tester.pump();
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('SM-2 graduating intervals save defaults and draft warnings', (
    tester,
  ) async {
    int? savedGood;
    int? savedEasy;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'SM-2',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialLearnSteps: const [1440],
            initialFsrsEnabled: false,
            initialGraduatingIntervalGood: 7,
            initialGraduatingIntervalEasy: 10,
            initialDefaultGraduatingIntervalGood: 1,
            initialDefaultGraduatingIntervalEasy: 4,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  savedGood = graduatingIntervalGood;
                  savedEasy = graduatingIntervalEasy;
                },
          ),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('deck-graduating-interval-good')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('deck-graduating-interval-easy')),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-graduating-interval-good')),
      '11',
    );
    await tester.pump();
    expect(
      find.text(
        'The graduating interval should be longer than the final learning step.',
      ),
      findsNothing,
    );
    expect(
      find.text('The Good interval should not exceed the Easy interval.'),
      findsOneWidget,
    );
    final easyRevert = find.byKey(
      const ValueKey('deck-graduating-interval-easy-revert'),
    );
    await tester.ensureVisible(easyRevert);
    await tester.tap(easyRevert);
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('deck-graduating-interval-easy')),
          )
          .controller!
          .text,
      '4',
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-graduating-interval-easy')),
      '9999',
    );
    final revert = find.byKey(
      const ValueKey('deck-graduating-interval-good-revert'),
    );
    await tester.ensureVisible(revert);
    await tester.pumpAndSettle();
    await tester.tap(revert);
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('deck-graduating-interval-good')),
          )
          .controller!
          .text,
      '1',
    );
    expect(
      find.text('The Good interval should not exceed the Easy interval.'),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-graduating-interval-good')),
      '0',
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-graduating-interval-easy')),
      '9999',
    );
    await tester.pump();
    expect(
      find.text(
        'The graduating interval should be longer than the final learning step.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(savedGood, 0);
    expect(savedEasy, 9999);
  });

  testWidgets('graduating interval draft is guarded and discarded', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'SM-2',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
          ),
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-graduating-interval-good')),
      '0',
    );
    await tester.pump();
    final close = find.text('Close');
    await tester.ensureVisible(close);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('graduating intervals preserve and reject invalid text', (
    tester,
  ) async {
    var saveCalls = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'SM-2',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  saveCalls++;
                },
          ),
        ),
      ),
    );

    final interval = find.byKey(
      const ValueKey('deck-graduating-interval-good'),
    );
    final save = find.text('Save');
    await tester.enterText(interval, '-1');
    await tester.pump();
    expect(tester.widget<TextField>(interval).controller!.text, '-1');
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Enter whole numbers between 0 and 9999 and non-negative seconds.',
      ),
      findsOneWidget,
    );
    expect(saveCalls, 0);

    await tester.enterText(interval, '1.5');
    await tester.pump();
    expect(tester.widget<TextField>(interval).controller!.text, '1.5');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(saveCalls, 0);
  });

  testWidgets('unchanged legacy intervals do not block unrelated saves', (
    tester,
  ) async {
    int? savedGood;
    int? savedEasy;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'SM-2',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialGraduatingIntervalGood: 10000,
            initialGraduatingIntervalEasy: 12000,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  savedGood = graduatingIntervalGood;
                  savedEasy = graduatingIntervalEasy;
                },
          ),
        ),
      ),
    );
    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '21');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(savedGood, isNull);
    expect(savedEasy, isNull);
  });

  testWidgets('FSRS hides graduating controls and optimize receives drafts', (
    tester,
  ) async {
    var savedGood = -1;
    var savedEasy = -1;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'FSRS',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsEnabled: true,
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
            onSaveAndOptimize:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  required onProgress,
                  required shouldAbort,
                  ignoreRevlogsBeforeDate,
                }) async {
                  savedGood = graduatingIntervalGood ?? -1;
                  savedEasy = graduatingIntervalEasy ?? -1;
                },
            onOptimize: ({required onProgress, required shouldAbort}) async {},
          ),
        ),
      ),
    );
    expect(
      find.byKey(const ValueKey('deck-graduating-interval-good')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('deck-graduating-interval-easy')),
      findsNothing,
    );
    await tester.enterText(find.byKey(const ValueKey('deck-new-limit')), '21');
    final saveOptimize = find.byKey(
      const ValueKey('deck-fsrs-save-optimize-all'),
    );
    await tester.ensureVisible(saveOptimize);
    await tester.tap(saveOptimize);
    await tester.pumpAndSettle();
    expect(savedGood, -1);
    expect(savedEasy, -1);
  });

  testWidgets('sibling bury drafts default and save even with FSRS enabled', (
    tester,
  ) async {
    bool? savedBuryNew;
    bool? savedBuryReviews;
    bool? savedBuryInterdayLearning;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Sibling bury',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsEnabled: true,
            initialBuryNew: true,
            initialBuryReviews: true,
            initialBuryInterdayLearning: true,
            onSave:
                (
                  _,
                  _,
                  _, {
                  fsrsParameters,
                  fsrsParamSearch,
                  desiredRetention,
                  historicalRetention,
                  updateDeckDesiredRetention,
                  deckDesiredRetention,
                  fsrsReschedule,
                  easyDaysPercentages,
                  learnSteps,
                  newCardInsertOrder,
                  newCardGatherPriority,
                  newCardSortOrder,
                  newMix,
                  interdayLearningMix,
                  reviewOrder,
                  graduatingIntervalGood,
                  graduatingIntervalEasy,
                  maximumReviewInterval,
                  initialEase,
                  easyMultiplier,
                  intervalMultiplier,
                  hardMultiplier,
                  lapseMultiplier,
                  buryNew,
                  buryReviews,
                  buryInterdayLearning,
                  disableAutoplay,
                  skipQuestionWhenReplayingAnswer,
                  relearnSteps,
                  minimumLapseInterval,
                  leechThreshold,
                  leechAction,
                  ignoreRevlogsBeforeDate,
                }) async {
                  savedBuryNew = buryNew;
                  savedBuryReviews = buryReviews;
                  savedBuryInterdayLearning = buryInterdayLearning;
                },
          ),
        ),
      ),
    );

    for (final key in [
      'deck-bury-new',
      'deck-bury-reviews',
      'deck-bury-interday-learning',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget);
      expect(
        tester.widget<SwitchListTile>(find.byKey(ValueKey(key))).value,
        isTrue,
      );
    }
    expect(find.text('Bury new siblings'), findsOneWidget);
    expect(find.text('Bury review siblings'), findsOneWidget);
    expect(find.text('Bury interday learning siblings'), findsOneWidget);
    expect(
      find.text(
        'Hide related new cards until the next day after studying a card.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Hide related review cards until the next day after studying a card.',
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        'Hide related cards in interday learning until the next day after studying a card.',
      ),
      findsOneWidget,
    );

    final revert = find.byKey(const ValueKey('deck-bury-options-revert'));
    await tester.ensureVisible(revert);
    await tester.tap(revert);
    await tester.pump();
    for (final key in [
      'deck-bury-new',
      'deck-bury-reviews',
      'deck-bury-interday-learning',
    ]) {
      expect(
        tester.widget<SwitchListTile>(find.byKey(ValueKey(key))).value,
        isFalse,
      );
    }
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(savedBuryNew, isFalse);
    expect(savedBuryReviews, isFalse);
    expect(savedBuryInterdayLearning, isFalse);
  });

  testWidgets('sibling bury changes participate in dirty discard guard', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Sibling bury',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            onSave: (
              _,
              _,
              _, {
              fsrsParameters,
              fsrsParamSearch,
              desiredRetention,
              historicalRetention,
              updateDeckDesiredRetention,
              deckDesiredRetention,
              fsrsReschedule,
              easyDaysPercentages,
              learnSteps,
              newCardInsertOrder,
              newCardGatherPriority,
              newCardSortOrder,
              newMix,
              interdayLearningMix,
              reviewOrder,
              graduatingIntervalGood,
              graduatingIntervalEasy,
              maximumReviewInterval,
              initialEase,
              easyMultiplier,
              intervalMultiplier,
              hardMultiplier,
              lapseMultiplier,
              buryNew,
              buryReviews,
              buryInterdayLearning,
              disableAutoplay,
              skipQuestionWhenReplayingAnswer,
              relearnSteps,
              minimumLapseInterval,
              leechThreshold,
              leechAction,
              ignoreRevlogsBeforeDate,
            }) async {},
          ),
        ),
      ),
    );
    final buryNew = find.byKey(const ValueKey('deck-bury-new'));
    await tester.ensureVisible(buryNew);
    await tester.tap(buryNew);
    await tester.pump();
    final close = find.text('Close');
    await tester.ensureVisible(close);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckOptionsEditor), findsNothing);
  });

  testWidgets('global daily-limit settings are editable and saved', (
    tester,
  ) async {
    bool? savedIgnoreReviewLimit;
    bool? savedParentLimits;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DeckOptionsEditor(
            deckName: 'Global limits',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            onCollectionSettingsChanged: (settings) {
              savedIgnoreReviewLimit = settings.newCardsIgnoreReviewLimit;
              savedParentLimits = settings.applyAllParentLimits;
            },
            onSave: (
              _,
              _,
              _, {
              buryInterdayLearning,
              buryNew,
              buryReviews,
              deckDesiredRetention,
              desiredRetention,
              disableAutoplay,
              easyDaysPercentages,
              easyMultiplier,
              fsrsParamSearch,
              fsrsParameters,
              fsrsReschedule,
              graduatingIntervalEasy,
              graduatingIntervalGood,
              hardMultiplier,
              historicalRetention,
              ignoreRevlogsBeforeDate,
              initialEase,
              interdayLearningMix,
              intervalMultiplier,
              lapseMultiplier,
              learnSteps,
              leechAction,
              leechThreshold,
              maximumReviewInterval,
              minimumLapseInterval,
              newCardGatherPriority,
              newCardInsertOrder,
              newCardSortOrder,
              newMix,
              relearnSteps,
              reviewOrder,
              skipQuestionWhenReplayingAnswer,
              updateDeckDesiredRetention,
            }) async {},
          ),
        ),
      ),
    );

    final ignoreReviewLimit = find.byKey(
      const ValueKey('deck-new-cards-ignore-review-limit'),
    );
    final parentLimits = find.byKey(
      const ValueKey('deck-apply-all-parent-limits'),
    );
    await tester.ensureVisible(ignoreReviewLimit);
    expect(tester.widget<SwitchListTile>(ignoreReviewLimit).value, isFalse);
    expect(tester.widget<SwitchListTile>(parentLimits).value, isFalse);
    await tester.tap(ignoreReviewLimit);
    await tester.pump();
    await tester.tap(parentLimits);
    await tester.pump();
    await Navigator.of(tester.element(ignoreReviewLimit)).maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(DeckOptionsEditor), findsOneWidget);

    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(savedIgnoreReviewLimit, isTrue);
    expect(savedParentLimits, isTrue);
  });
}
