// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:anki_app/deck_options_editor.dart';
import 'package:anki_app/l10n/app_localizations.dart';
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
            onSave: (_, _, _) async {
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
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(saveCount, 0);
    expect(find.text('Discard changes?'), findsNothing);
  });

  testWidgets('edits every Auto Advance field and rejects invalid durations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    DeckAutoAdvanceOptions? saved;
    var saves = 0;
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
            onSave: (_, _, autoAdvance) async {
              saves++;
              saved = autoAdvance;
            },
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const ValueKey('deck-question-action')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show reminder').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-answer-action')));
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
    await tester.ensureVisible(
      find.byKey(const ValueKey('deck-wait-for-audio')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('deck-wait-for-audio')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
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
    await tester.tap(find.text('Save'));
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
    await tester.tap(find.text('Save'));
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
    var newLimit = 32;
    var reviewLimit = 215;
    var fail = false;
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
                  onSave: (newPerDay, reviewsPerDay, autoAdvance) async {
                    if (fail) throw StateError('write failed');
                    newLimit = newPerDay;
                    reviewLimit = reviewsPerDay;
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
}
