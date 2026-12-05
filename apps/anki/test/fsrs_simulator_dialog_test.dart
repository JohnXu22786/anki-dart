// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:anki_app/fsrs_simulator_dialog.dart';
import 'package:anki_backend_protocol/anki/deck_config.pbenum.dart';
import 'package:anki_backend_protocol/anki/scheduler.pb.dart';
import 'package:anki_backend_models/anki_backend_models.dart'
    show FsrsComputeRetentionProgress, FsrsOptimalRetentionInterrupted;

import 'dart:async';
import 'dart:typed_data';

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

  double float32(double value) =>
      (ByteData(4)..setFloat32(0, value)).getFloat32(0);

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

  testWidgets('optimal retention snapshots inputs and reports recommendation', (
    tester,
  ) async {
    SimulateFsrsReviewRequest? seen;
    var shouldFail = false;
    var recommendation = float32(0.93);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FsrsSimulatorDialog(
            request: request(),
            effectiveDesiredRetention: float32(0.92),
            onComputeOptimalRetention:
                (value, {required onProgress, shouldAbort}) async {
                  seen = value;
                  if (shouldFail) throw StateError('calculation failed');
                  onProgress(const FsrsComputeRetentionProgress(current: 4));
                  return recommendation;
                },
            onSimulateReview: (_) async => SimulateFsrsReviewResponse(),
            onSimulateWorkload: (_) async => SimulateFsrsWorkloadResponse(),
          ),
        ),
      ),
    );
    final days = find.byKey(const ValueKey<String>('fsrs-Simulation days'));
    await tester.ensureVisible(days);
    await tester.enterText(days, '120');
    final retention = find.byKey(
      const ValueKey<String>('fsrs-Desired retention (%)'),
    );
    await tester.ensureVisible(retention);
    await tester.enterText(retention, '91');
    await tester.ensureVisible(find.text('Advanced settings'));
    await tester.tap(find.text('Advanced settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compute optimal retention'));
    await tester.tap(find.text('Compute optimal retention'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compute recommendation'));
    await tester.tap(find.text('Compute recommendation'));
    await tester.pumpAndSettle();
    expect(seen?.daysToSimulate, 120);
    expect(seen?.desiredRetention, closeTo(0.91, 0.0001));
    expect(find.text('Recommended desired retention: 93.0%'), findsOneWidget);
    expect(find.text('Current desired retention: 92.0%'), findsOneWidget);
    expect(find.textContaining('below the recommendation'), findsNothing);
    recommendation = float32(0.94);
    await tester.tap(find.text('Compute recommendation'));
    await tester.pumpAndSettle();
    expect(find.text('Recommended desired retention: 94.0%'), findsOneWidget);
    expect(find.textContaining('below the recommendation'), findsOneWidget);
    await tester.enterText(retention, '92');
    await tester.pump();
    expect(find.text('Recommended desired retention: 94.0%'), findsNothing);
    shouldFail = true;
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compute recommendation'));
    await tester.tap(find.text('Compute recommendation'));
    await tester.pumpAndSettle();
    expect(find.text('Could not compute optimal retention.'), findsOneWidget);
    await tester.ensureVisible(retention);
    await tester.enterText(retention, '69');
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compute recommendation'));
    await tester.tap(find.text('Compute recommendation'));
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a desired retention from 70% to 99%.'),
      findsOneWidget,
    );
    await tester.ensureVisible(retention);
    await tester.enterText(retention, '92');
    await tester.pumpAndSettle();
    expect(
      find.text('Enter a desired retention from 70% to 99%.'),
      findsNothing,
    );
  });

  testWidgets('optimal retention cancellation and disposal are safe', (
    tester,
  ) async {
    final pending = Completer<void>();
    var cancelObserved = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FsrsSimulatorDialog(
            request: request(),
            onUseOptions: (_) {},
            onComputeOptimalRetention:
                (_, {required onProgress, shouldAbort}) async {
                  onProgress(const FsrsComputeRetentionProgress(current: 2));
                  await pending.future;
                  cancelObserved = !onProgress(
                    const FsrsComputeRetentionProgress(current: 3),
                  );
                  if (cancelObserved) {
                    throw const FsrsOptimalRetentionInterrupted();
                  }
                  return 0.9;
                },
            onSimulateReview: (_) async => SimulateFsrsReviewResponse(),
            onSimulateWorkload: (_) async => SimulateFsrsWorkloadResponse(),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Advanced settings'));
    await tester.tap(find.text('Advanced settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compute optimal retention'));
    await tester.tap(find.text('Compute optimal retention'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compute recommendation'));
    await tester.tap(find.text('Compute recommendation'));
    await tester.pump();
    expect(find.text('Iterations: 2'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Simulate'))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('fsrs-Simulation days')),
          )
          .enabled,
      isFalse,
    );
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(
              OutlinedButton,
              'Use these options in Deck Options',
            ),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    pending.complete();
    await tester.pumpAndSettle();
    expect(cancelObserved, isTrue);
    expect(find.text('Iterations: 2'), findsNothing);

    final disposedPending = Completer<double>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: FsrsSimulatorDialog(
            key: const ValueKey('disposed-computation'),
            request: request(),
            onComputeOptimalRetention: (
              _, {
              required onProgress,
              shouldAbort,
            }) => disposedPending.future,
            onSimulateReview: (_) async => SimulateFsrsReviewResponse(),
            onSimulateWorkload: (_) async => SimulateFsrsWorkloadResponse(),
          ),
        ),
      ),
    );
    await tester.ensureVisible(find.text('Advanced settings'));
    await tester.tap(find.text('Advanced settings'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compute optimal retention'));
    await tester.tap(find.text('Compute optimal retention'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Compute recommendation'));
    await tester.tap(find.text('Compute recommendation'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    disposedPending.complete(0.9);
    await tester.pumpAndSettle();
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
