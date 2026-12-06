// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';

import 'package:anki_app/deck_options_editor.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_backend_models/anki_backend_models.dart'
    show
        FsrsEvaluationNotEnoughData,
        FsrsLegacyEvaluationMetrics,
        FsrsTrainingInterrupted,
        FsrsTrainingProgress,
        FsrsTrainingSplitProgress;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show
        FsrsCurrentPresetParametersResult,
        FsrsLegacyCollectionEvaluationResult;
import 'package:anki_dart/anki_dart.dart' show AnswerAction, QuestionAction;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

const _autoAdvance = DeckAutoAdvanceOptions(
  questionAction: QuestionAction.showAnswer,
  answerAction: AnswerAction.buryCard,
  secondsToShowQuestion: 0,
  secondsToShowAnswer: 0,
  waitForAudio: true,
);

Widget _host(Widget child) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

FsrsLegacyCollectionEvaluationResult _result({
  double logLoss = 0.123456,
  double rmseBins = 0.123456,
  int reviews = 12,
}) => FsrsLegacyCollectionEvaluationResult(
  metrics: FsrsLegacyEvaluationMetrics(logLoss: logLoss, rmseBins: rmseBins),
  reviewCount: reviews,
);

void main() {
  testWidgets('legacy evaluation action is hidden when Core disables it', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        DeckOptionsEditor(
          deckName: 'Test',
          initialNewPerDay: 20,
          initialReviewsPerDay: 200,
          initialAutoAdvance: _autoAdvance,
          enableFsrsLegacyEvaluate: false,
          onSave: (
            newPerDay,
            reviewsPerDay,
            autoAdvance, {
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
          onEvaluateFsrsParametersLegacy: ({
            required search,
            required parameters,
            required onProgress,
            required shouldAbort,
          }) async => _result(),
        ),
      ),
    );

    expect(
      find.byKey(const ValueKey('deck-fsrs-evaluate-legacy')),
      findsNothing,
    );
  });

  testWidgets(
    'evaluation uses edited params and search, reports Core metrics',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? receivedSearch;
      List<double>? receivedParameters;
      FsrsTrainingProgress? receivedProgress;
      await tester.pumpWidget(
        _host(
          DeckOptionsEditor(
            deckName: 'Test',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsParameters: List<double>.filled(21, 0.5),
            fsrsParamSearchPlaceholder: 'preset:"Test" -is:suspended',
            enableFsrsLegacyEvaluate: true,
            onSave: (
              newPerDay,
              reviewsPerDay,
              autoAdvance, {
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
            onComputeFsrsParameters:
                ({required onProgress, required shouldAbort}) async =>
                    FsrsCurrentPresetParametersResult(
                      parameters: List<double>.filled(21, 0.5),
                      fsrsItems: 1,
                      healthCheckPassed: null,
                      progress: FsrsTrainingProgress(
                        splits: const [],
                        finished: true,
                      ),
                    ),
            onEvaluateFsrsParametersLegacy:
                ({
                  required search,
                  required parameters,
                  required onProgress,
                  required shouldAbort,
                }) async {
                  receivedSearch = search;
                  receivedParameters = parameters;
                  receivedProgress = FsrsTrainingProgress(
                    splits: [
                      FsrsTrainingSplitProgress(
                        epoch: 1,
                        epochTotal: 1,
                        itemsProcessed: 50,
                        itemsTotal: 100,
                      ),
                    ],
                    finished: false,
                    reviews: 12,
                  );
                  onProgress(receivedProgress!);
                  return _result();
                },
          ),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('deck-fsrs-unlock-editing')));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byKey(const ValueKey('deck-fsrs-unlock-editing')));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.byKey(const ValueKey('deck-fsrs-unlock-editing')));
      await tester.pump();
      await tester.enterText(
        find.byKey(const ValueKey('deck-fsrs-manual-parameters')),
        List<String>.filled(21, '0.75').join(', '),
      );
      await tester.enterText(
        find.byKey(const ValueKey('deck-fsrs-param-search')),
        'tag:edited',
      );
      final action = find.byKey(const ValueKey('deck-fsrs-evaluate-legacy'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();

      expect(receivedSearch, 'tag:edited');
      expect(receivedParameters, List<double>.filled(21, 0.75));
      expect(
        find.textContaining('Log loss: 0.1235, RMSE (bins): 12.35%'),
        findsOneWidget,
      );
      expect(receivedProgress!.current, 50);
      expect(receivedProgress!.total, 100);
    },
  );

  testWidgets('evaluation uses preset search fallback and handles no reviews', (
    tester,
  ) async {
    String? receivedSearch;
    await tester.pumpWidget(
      _host(
        DeckOptionsEditor(
          deckName: 'Test',
          initialNewPerDay: 20,
          initialReviewsPerDay: 200,
          initialAutoAdvance: _autoAdvance,
          initialFsrsParameters: List<double>.filled(21, 0.5),
          fsrsParamSearchPlaceholder: 'preset:"Test" -is:suspended',
          enableFsrsLegacyEvaluate: true,
          onSave: (
            newPerDay,
            reviewsPerDay,
            autoAdvance, {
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
          onEvaluateFsrsParametersLegacy:
              ({
                required search,
                required parameters,
                required onProgress,
                required shouldAbort,
              }) async {
                receivedSearch = search;
                return _result(reviews: 0);
              },
        ),
      ),
    );
    final action = find.byKey(const ValueKey('deck-fsrs-evaluate-legacy'));
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();

    expect(receivedSearch, 'preset:"Test" -is:suspended');
    expect(find.textContaining('No review history'), findsOneWidget);
  });

  testWidgets('evaluation presents not-enough-data and error states', (
    tester,
  ) async {
    var failWithNotEnoughData = true;
    await tester.pumpWidget(
      _host(
        DeckOptionsEditor(
          deckName: 'Test',
          initialNewPerDay: 20,
          initialReviewsPerDay: 200,
          initialAutoAdvance: _autoAdvance,
          initialFsrsParameters: List<double>.filled(21, 0.5),
          enableFsrsLegacyEvaluate: true,
          onSave: (
            newPerDay,
            reviewsPerDay,
            autoAdvance, {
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
          onEvaluateFsrsParametersLegacy:
              ({
                required search,
                required parameters,
                required onProgress,
                required shouldAbort,
              }) async {
                if (failWithNotEnoughData) {
                  throw const FsrsEvaluationNotEnoughData();
                }
                throw StateError('evaluation failed');
              },
        ),
      ),
    );
    final action = find.byKey(const ValueKey('deck-fsrs-evaluate-legacy'));
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.textContaining('not enough review data'), findsOneWidget);

    failWithNotEnoughData = false;
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(
      find.text('Could not evaluate legacy FSRS parameters.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'cancel signals abort and disposal prevents late progress updates',
    (tester) async {
      final started = Completer<void>();
      final finish = Completer<void>();
      bool Function()? abortRequested;
      void Function(FsrsTrainingProgress)? publishProgress;
      await tester.pumpWidget(
        _host(
          DeckOptionsEditor(
            deckName: 'Test',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialFsrsParameters: List<double>.filled(21, 0.5),
            enableFsrsLegacyEvaluate: true,
            onSave: (
              newPerDay,
              reviewsPerDay,
              autoAdvance, {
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
            onEvaluateFsrsParametersLegacy:
                ({
                  required search,
                  required parameters,
                  required onProgress,
                  required shouldAbort,
                }) async {
                  abortRequested = shouldAbort;
                  publishProgress = onProgress;
                  onProgress(
                    FsrsTrainingProgress(
                      splits: [
                        FsrsTrainingSplitProgress(
                          epoch: 1,
                          epochTotal: 1,
                          itemsProcessed: 25,
                          itemsTotal: 100,
                        ),
                      ],
                      finished: false,
                      reviews: 12,
                    ),
                  );
                  started.complete();
                  await finish.future;
                  if (shouldAbort()) throw const FsrsTrainingInterrupted();
                  return _result();
                },
          ),
        ),
      );
      final action = find.byKey(const ValueKey('deck-fsrs-evaluate-legacy'));
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pump();
      await started.future;
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.textContaining('25.0% of 12 reviews'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('deck-fsrs-legacy-evaluate-cancel')),
      );
      await tester.pump();
      expect(abortRequested!(), isTrue);

      await tester.pumpWidget(_host(const SizedBox.shrink()));
      publishProgress!(
        FsrsTrainingProgress(
          splits: [
            FsrsTrainingSplitProgress(
              epoch: 1,
              epochTotal: 1,
              itemsProcessed: 100,
              itemsTotal: 100,
            ),
          ],
          finished: false,
        ),
      );
      finish.complete();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
