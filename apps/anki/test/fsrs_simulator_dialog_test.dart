// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:anki_app/fsrs_simulator_dialog.dart';
import 'package:anki_backend_protocol/anki/deck_config.pbenum.dart';
import 'package:anki_backend_protocol/anki/scheduler.pb.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anki_app/l10n/app_localizations.dart';

void main() {
  SimulateFsrsReviewRequest request({
    DeckConfig_Config_ReviewCardOrder reviewOrder =
        DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DAY,
  }) => SimulateFsrsReviewRequest(
    params: List.filled(17, 0.5),
    desiredRetention: 0.9,
    deckSize: 0,
    daysToSimulate: 365,
    newLimit: 20,
    reviewLimit: 200,
    maxInterval: 36500,
    search: 'preset:"Default" -is:suspended',
    reviewOrder: reviewOrder,
    easyDaysPercentages: List.filled(7, 1),
    historicalRetention: 0.9,
    learningStepCount: 1,
    relearningStepCount: 1,
  );

  testWidgets('workload uses high review limit and preserves result history', (
    tester,
  ) async {
    SimulateFsrsReviewRequest? seen;
    int? appliedReviewLimit;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FsrsSimulatorDialog(
            request: request(),
            initialWorkload: true,
            onUseOptions: (request) => appliedReviewLimit = request.reviewLimit,
            onSimulateReview: (_) async => SimulateFsrsReviewResponse(),
            onSimulateWorkload: (value) async {
              seen = value;
              return SimulateFsrsWorkloadResponse(
                memorized: {90: 10},
                cost: {90: 12},
                reviewCount: {90: 4},
                reviewlessEndMemorized: 7,
              );
            },
          ),
        ),
      ),
    );
    expect(find.text('Compare desired retention workload'), findsOneWidget);
    await tester.ensureVisible(find.text('Simulate'));
    await tester.ensureVisible(find.text('Simulate'));
    await tester.tap(find.text('Simulate'));
    await tester.pumpAndSettle();
    expect(seen?.reviewLimit, 9999);
    expect(find.text('90%'), findsOneWidget);
    expect(find.text('7.0'), findsOneWidget);
    expect(find.text('Simulation results'), findsOneWidget);
    await tester.ensureVisible(find.text('Use these options in Deck Options'));
    await tester.tap(find.text('Use these options in Deck Options'));
    expect(appliedReviewLimit, 200);
    await tester.ensureVisible(find.text('Clear last run'));
    await tester.tap(find.text('Clear last run'));
    await tester.pumpAndSettle();
    expect(find.text('90%'), findsNothing);
  });

  testWidgets('single retention rejects values outside Core bounds', (
    tester,
  ) async {
    var called = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FsrsSimulatorDialog(
            request: request(),
            onSimulateReview: (_) async {
              called = true;
              return SimulateFsrsReviewResponse();
            },
            onSimulateWorkload: (_) async => SimulateFsrsWorkloadResponse(),
          ),
        ),
      ),
    );
    final retentionField = find.byKey(
      const ValueKey<String>('fsrs-Desired retention (%)'),
    );
    await tester.ensureVisible(retentionField);
    await tester.enterText(retentionField, '69');
    await tester.tap(find.text('Simulate'));
    await tester.pumpAndSettle();
    expect(called, isFalse);
    expect(
      find.text('Enter a desired retention from 70% to 99%.'),
      findsOneWidget,
    );
  });

  testWidgets('loading, failure and chart semantics are exposed', (
    tester,
  ) async {
    final pending = Completer<SimulateFsrsReviewResponse>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FsrsSimulatorDialog(
            request: request(),
            onSimulateReview: (_) => pending.future,
            onSimulateWorkload: (_) async => SimulateFsrsWorkloadResponse(),
          ),
        ),
      ),
    );
    final runButton = find.text('Simulate');
    await tester.ensureVisible(runButton);
    await tester.tap(runButton);
    await tester.pump();
    expect(find.text('Simulation in progress…'), findsOneWidget);
    pending.completeError(StateError('expected failure'));
    await tester.pumpAndSettle();
    expect(find.text('Could not run the FSRS simulation.'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Simulation result graph. Values are also listed in the results table.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'unsupported configured review order does not break the selector',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: FsrsSimulatorDialog(
              request: request(
                reviewOrder:
                    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_ADDED,
              ),
              onSimulateReview: (_) async => SimulateFsrsReviewResponse(),
              onSimulateWorkload: (_) async => SimulateFsrsWorkloadResponse(),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Advanced settings'));
      await tester.pumpAndSettle();
      expect(find.text('Due date'), findsOneWidget);
      final selector = find.byType(
        DropdownButtonFormField<DeckConfig_Config_ReviewCardOrder>,
      );
      await tester.ensureVisible(selector);
      await tester.tap(selector);
      await tester.pumpAndSettle();
      expect(find.text('Added, oldest first'), findsNothing);
    },
  );

  test('chart places different run lengths on one shared day axis', () {
    expect(
      fsrsSimulatorChartXPosition(x: 29, minX: 0, maxX: 364, width: 600),
      closeTo(600 * 29 / 364, 0.001),
    );
    expect(
      fsrsSimulatorChartXPosition(x: 364, minX: 0, maxX: 364, width: 600),
      600,
    );
  });
}
