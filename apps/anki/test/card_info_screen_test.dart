/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/card_info_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Card Info duration labels use the active locale strings', () {
    final strings = _FrenchTimeStrings();
    expect(cardInfoDaysLabel(strings, 1), '1 jour');
    expect(cardInfoDaysLabel(strings, 7), '7 jours');
    expect(cardInfoSecondsLabel(strings, 1), '1 seconde');
    expect(cardInfoSecondsLabel(strings, 1.5), '1.5 secondes');
    expect(cardInfoDurationLabel(strings, 7200), '2 heures');
    expect(cardInfoDurationLabel(strings, 90), '90 secondes');
  });

  testWidgets('shows stored facts and revlog rows for the exact card ID', (
    tester,
  ) async {
    const cardId = 1234567890123456789;
    final requestedIds = <BigInt>[];
    await tester.pumpWidget(
      _app(
        CardInfoScreen(
          cardId: BigInt.from(cardId),
          controller: (id) async {
            requestedIds.add(id);
            return _info(cardId);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(requestedIds, [BigInt.from(cardId)]);
    final facts = tester
        .widgetList<SelectableText>(find.byType(SelectableText))
        .map((widget) => widget.data)
        .toList();
    expect(facts, contains('Card ID: 1234567890123456789'));
    expect(facts, contains('Field 1: Stored question'));
    expect(facts, contains('Field 2: Stored answer'));
    expect(find.text('Review history'), findsOneWidget);
    expect(find.textContaining('1970-01-01'), findsOneWidget);
  });

  testWidgets('shows loading, error with retry, and not-found states', (
    tester,
  ) async {
    final result = Completer<CardInfoData?>();
    var attempts = 0;
    await tester.pumpWidget(
      _app(
        CardInfoScreen(
          cardId: BigInt.from(8),
          controller: (_) {
            attempts++;
            if (attempts == 1) return result.future;
            return Future.value(null);
          },
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    result.completeError(StateError('first read error'));
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Could not load card information'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Card not found'), findsOneWidget);
  });
}

final class _FrenchTimeStrings extends AppLocalizationsEn {
  _FrenchTimeStrings() : super('fr');

  @override
  String get browserTimespanDay => '1 jour';

  @override
  String browserTimespanDays(String amount) => '$amount jours';

  @override
  String get browserTimespanSecond => '1 seconde';

  @override
  String browserTimespanSeconds(String amount) => '$amount secondes';

  @override
  String get browserTimespanHour => '1 heure';

  @override
  String browserTimespanHours(String amount) => '$amount heures';

  @override
  String get browserTimespanMinute => '1 minute';

  @override
  String browserTimespanMinutes(String amount) => '$amount minutes';
}

Widget _app(Widget child) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

CardInfoData _info(int cardId) => CardInfoData(
  card: models.Card(
    id: Int64(cardId),
    noteId: Int64(9),
    deckId: Int64(1),
    templateIdx: 0,
    due: 4,
    interval: 3,
    reps: 2,
    lapses: 1,
  ),
  note: models.Note(
    id: Int64(9),
    fields: const ['Stored question', 'Stored answer'],
    tags: const ['alpha'],
  ),
  deckName: 'Default',
  reviewLogs: [
    models.RevlogEntry(
      id: models.RevlogId(Int64(24000)),
      cardId: Int64(cardId),
      buttonChosen: 3,
      interval: 3,
    ),
  ],
);
