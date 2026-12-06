// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:anki_app/deck_options_editor.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_backend_protocol/anki/deck_config.pb.dart'
    show DeckConfig_Config_LeechAction;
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

Widget _app(Widget child) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

DeckOptionsEditor _editor({
  bool disableAutoplay = false,
  bool defaultDisableAutoplay = false,
  bool skipQuestionWhenReplayingAnswer = false,
  bool defaultSkipQuestionWhenReplayingAnswer = false,
  bool fsrs = false,
  List<double> relearnSteps = const [10],
  List<double> defaultRelearnSteps = const [10],
  int minimumLapseInterval = 1,
  int defaultMinimumLapseInterval = 1,
  int leechThreshold = 8,
  int defaultLeechThreshold = 8,
  DeckConfig_Config_LeechAction leechAction =
      DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
  DeckConfig_Config_LeechAction defaultLeechAction =
      DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY,
  Future<void> Function(
    int,
    int,
    DeckAutoAdvanceOptions, {
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    double? desiredRetention,
    double? historicalRetention,
    bool? updateDeckDesiredRetention,
    double? deckDesiredRetention,
    bool? fsrsReschedule,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    DeckConfig_Config_LeechAction? leechAction,
  })?
  onSave,
  DeckOptionsSaveAndOptimize? onSaveAndOptimize,
}) => DeckOptionsEditor(
  deckName: 'Lapses',
  initialNewPerDay: 20,
  initialReviewsPerDay: 200,
  initialAutoAdvance: _autoAdvance,
  initialDisableAutoplay: disableAutoplay,
  initialDefaultDisableAutoplay: defaultDisableAutoplay,
  initialSkipQuestionWhenReplayingAnswer: skipQuestionWhenReplayingAnswer,
  initialDefaultSkipQuestionWhenReplayingAnswer:
      defaultSkipQuestionWhenReplayingAnswer,
  initialFsrsEnabled: fsrs,
  initialRelearnSteps: relearnSteps,
  initialDefaultRelearnSteps: defaultRelearnSteps,
  initialMinimumLapseInterval: minimumLapseInterval,
  initialDefaultMinimumLapseInterval: defaultMinimumLapseInterval,
  initialLeechThreshold: leechThreshold,
  initialDefaultLeechThreshold: defaultLeechThreshold,
  initialLeechAction: leechAction,
  initialDefaultLeechAction: defaultLeechAction,
  onSave:
      onSave ??
      (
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
  onSaveAndOptimize: onSaveAndOptimize,
  onOptimize: ({required onProgress, required shouldAbort}) async {},
);

void main() {
  testWidgets(
    'timer settings use Core defaults, validate bounds, warn, revert, and save',
    (tester) async {
      int? savedCapAnswerTimeToSecs;
      bool? savedShowTimer;
      bool? savedStopTimerOnAnswer;
      await tester.pumpWidget(
        _app(
          DeckOptionsEditor(
            deckName: 'Timers',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialCapAnswerTimeToSecs: 900,
            initialDefaultCapAnswerTimeToSecs: 60,
            initialShowTimer: true,
            initialDefaultShowTimer: false,
            initialStopTimerOnAnswer: true,
            initialDefaultStopTimerOnAnswer: false,
            onSave:
                (
                  _,
                  _,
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
                }) async {
                  savedCapAnswerTimeToSecs =
                      autoAdvance.timerOptions!.capAnswerTimeToSecs;
                  savedShowTimer = autoAdvance.timerOptions!.showTimer;
                  savedStopTimerOnAnswer =
                      autoAdvance.timerOptions!.stopTimerOnAnswer;
                },
          ),
        ),
      );

      final cap = find.byKey(const ValueKey('deck-cap-answer-time-secs'));
      final show = find.byKey(const ValueKey('deck-show-timer'));
      final stop = find.byKey(const ValueKey('deck-stop-timer-on-answer'));
      expect(tester.widget<TextField>(cap).controller!.text, '900');
      expect(
        find.text(
          'The maximum number of seconds to record for a single review. If an answer exceeds this time (because you stepped away from the screen for example), the time taken will be recorded as the limit you have set.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<SwitchListTile>(show).value, isTrue);
      expect(tester.widget<SwitchListTile>(stop).value, isTrue);
      expect(
        find.text(
          'Anki can schedule your reviews more efficiently when you keep each question short.',
        ),
        findsOneWidget,
      );

      final revert = find.byKey(const ValueKey('deck-timer-options-revert'));
      await tester.ensureVisible(revert);
      await tester.tap(revert);
      await tester.pump();
      expect(tester.widget<TextField>(cap).controller!.text, '60');
      expect(tester.widget<SwitchListTile>(show).value, isFalse);
      expect(tester.widget<SwitchListTile>(stop).value, isFalse);

      await tester.enterText(cap, '0');
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(savedCapAnswerTimeToSecs, isNull);
      expect(
        find.text('Enter a value between 1 and 7200 seconds.'),
        findsOneWidget,
      );
      await tester.enterText(cap, '7201');
      await tester.tap(find.text('Save'));
      await tester.pump();
      expect(savedCapAnswerTimeToSecs, isNull);

      await tester.enterText(cap, '7200');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(savedCapAnswerTimeToSecs, 7200);
      expect(savedShowTimer, isFalse);
      expect(savedStopTimerOnAnswer, isFalse);

      await tester.ensureVisible(show);
      await tester.tap(show);
      await tester.pump();
      final close = find.text('Close');
      await tester.ensureVisible(close);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(DeckOptionsEditor), findsNothing);
    },
  );

  testWidgets(
    'audio switches use Core defaults, revert, and save changed fields only',
    (tester) async {
      bool? savedDisableAutoplay;
      bool? savedSkipQuestion;
      await tester.pumpWidget(
        _app(
          DeckOptionsEditor(
            deckName: 'Audio',
            initialNewPerDay: 20,
            initialReviewsPerDay: 200,
            initialAutoAdvance: _autoAdvance,
            initialDisableAutoplay: true,
            initialDefaultDisableAutoplay: false,
            initialSkipQuestionWhenReplayingAnswer: false,
            initialDefaultSkipQuestionWhenReplayingAnswer: false,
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
                  savedDisableAutoplay = disableAutoplay;
                  savedSkipQuestion = skipQuestionWhenReplayingAnswer;
                },
          ),
        ),
      );
      final autoplay = find.byKey(const ValueKey('deck-disable-autoplay'));
      final replay = find.byKey(
        const ValueKey('deck-skip-question-when-replaying-answer'),
      );
      expect(tester.widget<SwitchListTile>(autoplay).value, isTrue);
      expect(tester.widget<SwitchListTile>(replay).value, isFalse);
      expect(
        find.text(
          'When enabled, Anki will not play audio automatically. It can be played manually by clicking/tapping on an audio icon, or by using the Replay action.',
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          'Whether the question audio should be included when the Replay action is used while looking at the answer side of a card.',
        ),
        findsOneWidget,
      );
      final revert = find.byKey(const ValueKey('deck-audio-options-revert'));
      await tester.ensureVisible(revert);
      await tester.tap(revert);
      await tester.pump();
      expect(tester.widget<SwitchListTile>(autoplay).value, isFalse);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(savedDisableAutoplay, isFalse);
      expect(savedSkipQuestion, isNull);
    },
  );

  testWidgets('relearning steps revert and warn at the FSRS one-day boundary', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        _editor(
          fsrs: true,
          relearnSteps: const [1440],
          defaultRelearnSteps: const [10, 30],
        ),
      ),
    );

    expect(
      find.text(
        'When FSRS is enabled, steps of 1 day or more are not recommended.',
      ),
      findsOneWidget,
    );
    final stepsRevert = find.byKey(
      const ValueKey('deck-relearning-steps-revert'),
    );
    await tester.ensureVisible(stepsRevert);
    await tester.tap(stepsRevert);
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey('deck-relearning-steps')),
          )
          .controller!
          .text,
      '10m 30m',
    );
    expect(
      find.text(
        'When FSRS is enabled, steps of 1 day or more are not recommended.',
      ),
      findsNothing,
    );
  });

  testWidgets('SM-2 minimum interval validates, reverts, and warns on steps', (
    tester,
  ) async {
    int? savedMinimum;
    await tester.pumpWidget(
      _app(
        _editor(
          relearnSteps: const [3000],
          minimumLapseInterval: 2,
          defaultMinimumLapseInterval: 1,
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
                savedMinimum = minimumLapseInterval;
              },
        ),
      ),
    );
    final interval = find.byKey(const ValueKey('deck-minimum-lapse-interval'));
    expect(interval, findsOneWidget);
    expect(
      find.text(
        'The minimum lapse interval should be at least as long as your final relearning step.',
      ),
      findsOneWidget,
    );
    await tester.enterText(interval, '0');
    expect(tester.widget<TextField>(interval).controller!.text, '0');
    await tester.pump();
    final save = find.text('Save');
    await tester.ensureVisible(save);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Enter whole numbers between 0 and 9999 and non-negative seconds.',
      ),
      findsOneWidget,
    );
    expect(savedMinimum, isNull);

    await tester.enterText(interval, '5');
    final revert = find.byKey(
      const ValueKey('deck-minimum-lapse-interval-revert'),
    );
    await tester.ensureVisible(revert);
    await tester.tap(revert);
    await tester.pump();
    expect(tester.widget<TextField>(interval).controller!.text, '1');
    await tester.enterText(interval, '5');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(savedMinimum, 5);
  });

  testWidgets(
    'FSRS hides minimum interval and preserves it on unrelated save',
    (tester) async {
      int? savedMinimum;
      await tester.pumpWidget(
        _app(
          _editor(
            fsrs: true,
            minimumLapseInterval: 37,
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
                  savedMinimum = minimumLapseInterval;
                },
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('deck-minimum-lapse-interval')),
        findsNothing,
      );
      await tester.enterText(
        find.byKey(const ValueKey('deck-new-limit')),
        '21',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(savedMinimum, isNull);
    },
  );

  testWidgets('leech defaults, minimum, and action choices match Core', (
    tester,
  ) async {
    DeckConfig_Config_LeechAction? savedAction;
    int? savedThreshold;
    await tester.pumpWidget(
      _app(
        _editor(
          leechThreshold: 3,
          defaultLeechThreshold: 8,
          leechAction: DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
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
                savedThreshold = leechThreshold;
                savedAction = leechAction;
              },
        ),
      ),
    );
    expect(
      tester
          .widget<DropdownButtonFormField<DeckConfig_Config_LeechAction>>(
            find.byKey(const ValueKey('deck-leech-action')),
          )
          .initialValue,
      DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
    );
    final action = find.byKey(const ValueKey('deck-leech-action'));
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Tag Only'), findsAtLeastNWidgets(1));
    expect(find.text('Suspend Card'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('Tag Only').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('deck-leech-threshold')),
      '0',
    );
    await tester.pump();
    final saveButton = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(saveButton.onPressed, isNotNull);
    saveButton.onPressed!();
    await tester.pumpAndSettle();
    expect(savedThreshold, isNull);
    await tester.enterText(
      find.byKey(const ValueKey('deck-leech-threshold')),
      '9',
    );
    await tester.pump();
    final revert = find.byKey(const ValueKey('deck-leech-threshold-revert'));
    await tester.ensureVisible(revert);
    await tester.tap(revert);
    await tester.pump();
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('deck-leech-threshold')))
          .controller!
          .text,
      '8',
    );
    final actionRevert = find.byKey(const ValueKey('deck-leech-action-revert'));
    await tester.ensureVisible(actionRevert);
    await tester.tap(actionRevert);
    await tester.pump();
    final save = find.text('Save');
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(savedThreshold, 8);
    expect(savedAction, DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY);
  });

  testWidgets('invalid relearning step tokens block saving', (tester) async {
    for (final input in ['10m typo', 'typo', '10m\t20m']) {
      await tester.pumpWidget(_app(_editor()));
      final steps = find.byKey(const ValueKey('deck-relearning-steps'));
      await tester.enterText(steps, input);
      await tester.pump();
      final saveButton = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(saveButton.onPressed, isNotNull);
      saveButton.onPressed!();
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Enter relearning steps as numbers with optional s, m, h, or d suffixes.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(steps).controller!.text, input);
    }
  });

  testWidgets('lapse fields save with optimize and guard dirty discard', (
    tester,
  ) async {
    List<double>? savedSteps;
    int? savedThreshold;
    int? savedMinimum;
    bool? savedDisableAutoplay;
    bool? savedSkipQuestion;
    await tester.pumpWidget(
      _app(
        _editor(
          disableAutoplay: true,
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
                savedSteps = relearnSteps;
                savedThreshold = leechThreshold;
                savedMinimum = minimumLapseInterval;
                savedDisableAutoplay = disableAutoplay;
                savedSkipQuestion = skipQuestionWhenReplayingAnswer;
              },
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-relearning-steps')),
      '2m 20m',
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-minimum-lapse-interval')),
      '3',
    );
    await tester.enterText(
      find.byKey(const ValueKey('deck-leech-threshold')),
      '9',
    );
    final autoplay = find.byKey(const ValueKey('deck-disable-autoplay'));
    await tester.ensureVisible(autoplay);
    await tester.tap(autoplay);
    final optimize = find.byKey(const ValueKey('deck-fsrs-save-optimize-all'));
    await tester.ensureVisible(optimize);
    await tester.tap(optimize);
    await tester.pumpAndSettle();
    expect(savedSteps, [2, 20]);
    expect(savedThreshold, 9);
    expect(savedMinimum, 3);
    expect(savedDisableAutoplay, isFalse);
    expect(savedSkipQuestion, isNull);
  });

  testWidgets('relearning-step drafts participate in the discard guard', (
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
          body: TextButton(
            onPressed: () => showDialog<void>(
              context: tester.element(find.byType(Scaffold)),
              builder: (_) => _editor(),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('deck-relearning-steps')),
      '2m',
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

  testWidgets('audio drafts participate in the discard guard', (tester) async {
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
          body: TextButton(
            onPressed: () => showDialog<void>(
              context: tester.element(find.byType(Scaffold)),
              builder: (_) => _editor(disableAutoplay: true),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final autoplay = find.byKey(const ValueKey('deck-disable-autoplay'));
    await tester.ensureVisible(autoplay);
    await tester.tap(autoplay);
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
}
