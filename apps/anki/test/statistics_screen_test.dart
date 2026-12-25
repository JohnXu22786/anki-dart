/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';

import 'package:anki_app/deck_picker_screen.dart' show DeckPickerDeck;
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/statistics_screen.dart';
import 'package:anki_app/statistics_graphs.dart';
import 'package:anki_app/statistics_print_host.dart';
import 'package:anki_app/text_export_delivery.dart';
import 'package:anki_app/text_export_ready_dialog.dart';
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences,
        GraphPreferences_Weekday,
        GraphsResponse,
        GraphsResponse_Added,
        GraphsResponse_Intervals,
        GraphsResponse_Eases,
        GraphsResponse_Today,
        GraphsResponse_CardCounts,
        GraphsResponse_CardCounts_Counts,
        GraphsResponse_ReviewCountsAndTimes,
        GraphsResponse_ReviewCountsAndTimes_Reviews,
        GraphsResponse_FutureDue,
        GraphsResponse_Hours,
        GraphsResponse_Hours_Hour,
        GraphsResponse_Buttons,
        GraphsResponse_Buttons_ButtonCounts;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'local ease distribution follows filters, known empty and omitted',
    (tester) async {
      GraphsResponse report(
        Map<int, int>? bins, {
        double median = 249.95,
        bool empty = false,
      }) => GraphsResponse(
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(
            young: empty ? 0 : 2,
          ),
        ),
        added: GraphsResponse_Added(added: empty ? {} : {-1: 2}),
        intervals: GraphsResponse_Intervals(intervals: empty ? {} : {21: 2}),
        futureDue: GraphsResponse_FutureDue(futureDue: empty ? {} : {1: 2}),
        eases: bins == null
            ? null
            : GraphsResponse_Eases(eases: bins, average: median),
      );
      final pending = Completer<GraphsResponse>();
      final requests = <String>[];
      final links = <String>[];
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          onSearch: links.add,
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('failed');
            if (search.contains('tag:absent')) return report(null);
            if (search.contains('tag:empty')) {
              return report({}, median: 0, empty: true);
            }
            if (search.contains('tag:nomature')) return report({}, median: 0);
            if (search.isEmpty) return report({250: 1, 249: 1});
            return pending.future;
          },
        ),
      );
      await tester.pumpAndSettle();
      Finder chart(String title) => find.byWidgetPredicate(
        (widget) => widget is StatisticsBarChart && widget.title == title,
      );
      final ease = chart('Ease distribution');
      void expectBins(List<(String, num)> bins, String median) {
        final graph = tester.widget<StatisticsBarChart>(ease);
        expect(graph.values.map((entry) => (entry.key, entry.value)), bins);
        expect(graph.searchGraph, isNull);
        expect(graph.onSearch, isNull);
        expect(find.text(median), findsOneWidget);
        expect(chart('Cards added'), findsOneWidget);
        expect(chart('Intervals'), findsOneWidget);
        expect(chart('Future due'), findsOneWidget);
        expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
        expect(links, isEmpty);
      }

      expectBins([('249', 1), ('250', 1)], '249.95%');
      final selector = find.byType(DropdownButtonFormField<String>).first;
      await tester.ensureVisible(selector);
      await tester.pumpAndSettle();
      await tester.tap(selector.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(ease, findsNothing);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      pending.complete(report({300: 2}, median: 300));
      await tester.pumpAndSettle();
      expectBins([('300', 2)], '300.00%');

      Future<void> search(String term) async {
        final input = find.byType(TextField);
        await tester.ensureVisible(input);
        await tester.pumpAndSettle();
        await tester.enterText(input.hitTestable(), term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      await search('tag:nomature');
      expect(ease, findsNothing);
      expect(find.text('No eligible SM-2 review cards'), findsOneWidget);
      expect(find.text('0.00%'), findsOneWidget);
      expect(chart('Intervals'), findsOneWidget);
      await search('tag:empty');
      expect(ease, findsNothing);
      expect(find.text('No eligible SM-2 review cards'), findsOneWidget);
      expect(find.text('0.00%'), findsOneWidget);
      await search('tag:absent');
      expect(ease, findsNothing);
      expect(
        find.text('Ease distribution unavailable for these cards'),
        findsOneWidget,
      );
      expect(find.text('Median ease'), findsNothing);
      expect(chart('Cards added'), findsOneWidget);
      expect(chart('Intervals'), findsOneWidget);
      await search('tag:fail');
      expect(ease, findsNothing);
      expect(
        find.text('Ease distribution unavailable for these cards'),
        findsNothing,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(links, isEmpty);
    },
  );

  testWidgets(
    'local answer charts show all periods and follow the active filter',
    (tester) async {
      GraphsResponse report({
        bool known = true,
        bool hoursKnown = true,
        int total = 2,
        bool emptyCollection = false,
      }) {
        // Distinct positive counts expose any swapped or duplicated period.
        // Known-zero data must still display all periods as zero.
        int countFor(int period) => total == 0 ? 0 : total + period;
        List<GraphsResponse_Hours_Hour> hours(int period) => [
          for (var i = 0; i < 24; i++)
            GraphsResponse_Hours_Hour(
              total: i == 23 ? countFor(period) : 0,
              correct: i == 23 && countFor(period) > 0
                  ? countFor(period) - 1
                  : 0,
            ),
        ];
        GraphsResponse_Buttons_ButtonCounts buttons(int period) =>
            GraphsResponse_Buttons_ButtonCounts(
              learning: [0, 0, countFor(period), 0],
              young: [0, 0, 0, 0],
              mature: [0, 0, 0, 0],
            );
        return GraphsResponse(
          cardCounts: GraphsResponse_CardCounts(
            includingInactive: GraphsResponse_CardCounts_Counts(
              newCards: emptyCollection ? 0 : 1,
            ),
          ),
          added: GraphsResponse_Added(added: emptyCollection ? {} : {-1: 1}),
          intervals: GraphsResponse_Intervals(
            intervals: emptyCollection ? {} : {21: 1},
          ),
          futureDue: GraphsResponse_FutureDue(
            futureDue: emptyCollection ? {} : {1: 1},
          ),
          hours: known && hoursKnown
              ? GraphsResponse_Hours(
                  oneMonth: hours(0),
                  threeMonths: hours(1),
                  oneYear: hours(2),
                  allTime: hours(3),
                )
              : null,
          buttons: known
              ? GraphsResponse_Buttons(
                  oneMonth: buttons(0),
                  threeMonths: buttons(1),
                  oneYear: buttons(2),
                  allTime: buttons(3),
                )
              : null,
        );
      }

      final requests = <String>[];
      final links = <String>[];
      final pending = Completer<GraphsResponse>();
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          onSearch: links.add,
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('failed');
            if (search.contains('tag:absent')) return report(known: false);
            if (search.contains('tag:hoursmissingempty')) {
              return report(hoursKnown: false, total: 0, emptyCollection: true);
            }
            if (search.contains('tag:hoursmissing')) {
              return report(hoursKnown: false);
            }
            if (search.contains('tag:zero')) return report(total: 0);
            if (search.isEmpty) return report();
            return pending.future;
          },
        ),
      );
      await tester.pumpAndSettle();
      List<StatisticsBarChart> charts(String prefix) => tester
          .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
          .where((chart) => chart.title.startsWith(prefix))
          .toList();
      void expectCharts(int total) {
        final hours = charts('Answers by hour');
        final buttons = charts('Answer buttons');
        expect(hours, hasLength(8));
        expect(buttons, hasLength(4));
        const periods = ['Month', '3 months', 'Year', 'All time'];
        expect(hours.map((chart) => chart.title), [
          for (final period in periods) ...[
            'Answers by hour · $period · Total',
            'Answers by hour · $period · Correct',
          ],
        ]);
        expect(buttons.map((chart) => chart.title), [
          for (final period in periods) 'Answer buttons · $period',
        ]);
        for (var i = 0; i < hours.length; i++) {
          final period = i ~/ 2;
          final count = total == 0 ? 0 : total + period;
          final expected = i.isEven
              ? count
              : count > 0
              ? count - 1
              : 0;
          expect(hours[i].values.map((entry) => entry.key), [
            for (var hour = 0; hour < 24; hour++) '$hour',
          ]);
          expect(hours[i].values.map((entry) => entry.value), [
            for (var hour = 0; hour < 24; hour++) hour == 23 ? expected : 0,
          ]);
        }
        for (var period = 0; period < buttons.length; period++) {
          final count = total == 0 ? 0 : total + period;
          final chart = buttons[period];
          expect(chart.values.map((entry) => entry.key), [
            for (final name in ['Learning', 'Young', 'Mature'])
              for (var button = 1; button <= 4; button++) '$name-$button',
          ]);
          expect(chart.values.map((entry) => entry.value), [
            0,
            0,
            count,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
          ]);
        }
        for (final chart in [...hours, ...buttons]) {
          expect(chart.searchGraph, isNull);
          expect(chart.onSearch, isNull);
        }
        expect(charts('Cards added'), hasLength(1));
        expect(charts('Intervals'), hasLength(1));
        expect(charts('Future due'), hasLength(1));
        expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
        expect(links, isEmpty);
      }

      expectCharts(2);
      final selector = find.byType(DropdownButtonFormField<String>).first;
      await tester.ensureVisible(selector);
      await tester.pumpAndSettle();
      await tester.tap(selector.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(charts('Answers by hour'), isEmpty);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      pending.complete(report(total: 4));
      await tester.pumpAndSettle();
      expectCharts(4);
      Future<void> search(String term) async {
        final field = find.byType(TextField);
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.enterText(field.hitTestable(), term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      const unavailable = 'Hourly answers unavailable for this history';
      await search('tag:zero');
      expectCharts(0);
      expect(find.text(unavailable), findsNothing);

      await search('tag:hoursmissing');
      expect(charts('Answers by hour'), isEmpty);
      expect(find.text('Answers by hour'), findsOneWidget);
      expect(find.text(unavailable), findsOneWidget);
      final availableButtons = charts('Answer buttons');
      expect(availableButtons, hasLength(4));
      for (var period = 0; period < 4; period++) {
        expect(availableButtons[period].values.map((entry) => entry.value), [
          0,
          0,
          2 + period,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
        ]);
      }
      expect(find.text('Answers today'), findsOneWidget);
      expect(charts('Cards added'), hasLength(1));
      expect(charts('Intervals'), hasLength(1));
      expect(charts('Future due'), hasLength(1));

      // Even with no matching cards and no rated button count, explicitly
      // unavailable Hours must not take the generic empty-report path.
      await search('tag:hoursmissingempty');
      expect(find.text(unavailable), findsOneWidget);
      expect(charts('Answers by hour'), isEmpty);
      expect(charts('Answer buttons'), hasLength(4));
      for (final chart in charts('Answer buttons')) {
        expect(chart.values.map((entry) => entry.value), List.filled(12, 0));
      }
      expect(find.text('Answers today'), findsOneWidget);
      expect(find.text('Future due'), findsOneWidget);

      await search('tag:absent');
      expect(charts('Answers by hour'), isEmpty);
      expect(charts('Answer buttons'), isEmpty);
      expect(find.text(unavailable), findsNothing);
      await search('tag:fail');
      expect(charts('Answers by hour'), isEmpty);
      expect(find.text('Try again'), findsOneWidget);
    },
  );

  testWidgets(
    'local future due shows daily load, toggles backlog and follows filters',
    (tester) async {
      GraphsResponse report(
        Map<int, int>? bins, {
        int dailyLoad = 3,
        bool otherGraphs = false,
        bool emptyCollection = false,
      }) => GraphsResponse(
        futureDue: bins == null
            ? null
            : GraphsResponse_FutureDue(
                futureDue: bins,
                dailyLoad: dailyLoad,
                haveBacklog: bins.keys.any((day) => day < 0),
              ),
        added: otherGraphs ? GraphsResponse_Added(added: {-1: 2}) : null,
        intervals: otherGraphs
            ? GraphsResponse_Intervals(intervals: {21: 1})
            : null,
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(
            newCards: emptyCollection ? 0 : 3,
          ),
        ),
        reviews: emptyCollection
            ? null
            : GraphsResponse_ReviewCountsAndTimes(
                count: {
                  0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 1),
                },
              ),
      );
      final requests = <String>[];
      final searchLinks = <String>[];
      final filter = Completer<GraphsResponse>();
      var saves = 0;
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          // Deliberate trap: local-only toggle must not save Core preferences.
          saveGraphPreferences: (_) async {
            saves++;
          },
          onSearch: searchLinks.add,
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('report failed');
            if (search.contains('tag:none')) return report({}, dailyLoad: 0);
            if (search.contains('tag:absent')) {
              return report(null, otherGraphs: true);
            }
            if (search.contains('tag:emptycollection')) {
              return report({}, dailyLoad: 0, emptyCollection: true);
            }
            if (search.contains('tag:backlogonly')) return report({-2: 4});
            if (search.isEmpty) {
              return report({2: 1, -2: 4, 0: 3}, otherGraphs: true);
            }
            return filter.future;
          },
        ),
      );
      await tester.pumpAndSettle();

      final future = find.byWidgetPredicate(
        (widget) =>
            widget is StatisticsBarChart && widget.title == 'Future due',
      );
      final added = find.byWidgetPredicate(
        (widget) =>
            widget is StatisticsBarChart && widget.title == 'Cards added',
      );
      final intervals = find.byWidgetPredicate(
        (widget) => widget is StatisticsBarChart && widget.title == 'Intervals',
      );
      final toggle = find.widgetWithText(
        SwitchListTile,
        'Show future review backlog',
      );
      String? trailing(String label) =>
          (tester
                      .widget<ListTile>(find.widgetWithText(ListTile, label))
                      .trailing
                  as Text)
              .data;

      void expectBuckets(
        List<(String, num)> expected,
        String load,
        String backlog,
      ) {
        final chart = tester.widget<StatisticsBarChart>(future);
        expect(chart.values.map((entry) => (entry.key, entry.value)), expected);
        expect(chart.searchGraph, isNull);
        expect(chart.onSearch, isNull);
        expect(trailing('Daily load'), load);
        expect(trailing('Backlog'), backlog);
        expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
        expect(searchLinks, isEmpty);
        expect(saves, 0);
      }

      Future<Finder> reveal(Finder target) async {
        await tester.ensureVisible(target);
        // The scroll position changes before the new render geometry is laid
        // out. Wait for that frame and verify the genuine pointer target.
        await tester.pumpAndSettle();
        final visible = target.hitTestable();
        expect(visible, findsOneWidget);
        return visible;
      }

      Future<void> switchBacklog() async {
        await tester.tap(await reveal(toggle));
        await tester.pumpAndSettle();
      }

      expectBuckets([('-2', 4), ('0', 3), ('2', 1)], '3', 'true');
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      expect(added, findsOneWidget);
      expect(intervals, findsOneWidget);
      final requestCount = requests.length;
      await switchBacklog();
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      expectBuckets([('0', 3), ('2', 1)], '3', 'true');
      expect(added, findsOneWidget);
      expect(intervals, findsOneWidget);
      expect(requests, hasLength(requestCount));

      final deckPicker = find.byType(DropdownButtonFormField<String>).first;
      await tester.tap(await reveal(deckPicker));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(future, findsNothing);
      expect(toggle, findsNothing);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      filter.complete(report({-1: 1, 0: 2}, dailyLoad: 2));
      await tester.pumpAndSettle();
      expectBuckets([('0', 2)], '2', 'true');

      Future<void> search(String term) async {
        final input = await reveal(find.byType(TextField));
        await tester.enterText(input, term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      await search('tag:backlogonly');
      expect(future, findsNothing);
      expect(find.text('Future due'), findsOneWidget);
      expect(find.text('No matching cards.'), findsNothing);
      await switchBacklog();
      expectBuckets([('-2', 4)], '3', 'true');

      await search('tag:none');
      expect(future, findsNothing);
      expect(find.text('Future due'), findsOneWidget);
      expect(find.text('No matching cards.'), findsOneWidget);
      expect(trailing('Daily load'), '0');
      expect(trailing('Backlog'), 'false');

      await search('tag:emptycollection');
      expect(future, findsNothing);
      expect(find.text('Future due'), findsOneWidget);
      expect(find.text('No matching cards.'), findsOneWidget);

      await search('tag:absent');
      expect(future, findsNothing);
      expect(find.text('Future due'), findsNothing);
      expect(toggle, findsNothing);
      expect(find.text('Daily load'), findsNothing);
      expect(added, findsOneWidget);
      expect(intervals, findsOneWidget);

      await search('tag:fail');
      expect(future, findsNothing);
      expect(toggle, findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
      expect(saves, 0);
      expect(searchLinks, isEmpty);
    },
  );

  testWidgets(
    'local added chart keeps signed sorted buckets and follows filters',
    (tester) async {
      GraphsResponse report(
        Map<int, int>? bins, {
        bool withIntervals = false,
      }) => GraphsResponse(
        added: bins == null ? null : GraphsResponse_Added(added: bins),
        intervals: withIntervals
            ? GraphsResponse_Intervals(intervals: {21: 2})
            : null,
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(newCards: 3),
        ),
        reviews: GraphsResponse_ReviewCountsAndTimes(
          count: {0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 1)},
        ),
        // Future due is omitted in this Added-specific fixture.
      );

      final requests = <String>[];
      final filter = Completer<GraphsResponse>();
      final searchLinks = <String>[];
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('report failed');
            if (search.contains('tag:none')) return report({});
            if (search.contains('tag:absent')) {
              return report(null, withIntervals: true);
            }
            if (search.isEmpty) {
              return report({2: 1, 0: 3, -40: 1, -1: 2}, withIntervals: true);
            }
            return filter.future;
          },
          onSearch: searchLinks.add,
        ),
      );
      await tester.pumpAndSettle();

      final added = find.byWidgetPredicate(
        (widget) =>
            widget is StatisticsBarChart && widget.title == 'Cards added',
      );
      final intervals = find.byWidgetPredicate(
        (widget) => widget is StatisticsBarChart && widget.title == 'Intervals',
      );
      void expectBuckets(List<(String, num)> expected) {
        final chart = tester.widget<StatisticsBarChart>(added);
        expect(chart.values.map((entry) => (entry.key, entry.value)), expected);
        expect(chart.searchGraph, isNull);
        expect(chart.onSearch, isNull);
        expect(find.text('Future due'), findsNothing);
        expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
        expect(searchLinks, isEmpty);
      }

      expectBuckets([('-40', 1), ('-1', 2), ('0', 3), ('2', 1)]);
      expect(
        tester.widget<StatisticsBarChart>(intervals).values.single.key,
        '21',
      );

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(added, findsNothing, reason: 'do not show stale added buckets');
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      filter.complete(report({0: 1, -1: 2}));
      await tester.pumpAndSettle();
      expectBuckets([('-1', 2), ('0', 1)]);
      expect(intervals, findsNothing);

      Future<void> search(String term) async {
        await tester.enterText(find.byType(TextField), term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      await search('tag:none');
      expect(added, findsNothing);
      expect(find.text('Cards added'), findsOneWidget);
      expect(find.text('No matching cards.'), findsOneWidget);
      expect(find.text('Future due'), findsNothing);
      expect(searchLinks, isEmpty);

      await search('tag:absent');
      expect(added, findsNothing);
      expect(find.text('Cards added'), findsNothing);
      expect(intervals, findsOneWidget);
      expect(find.text('No matching cards.'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await search('tag:fail');
      expect(added, findsNothing);
      expect(find.text('Cards added'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
      expect(searchLinks, isEmpty);
    },
  );

  testWidgets(
    'local interval chart keeps real zero buckets and follows filters',
    (tester) async {
      GraphsResponse report(
        Map<int, int> bins, {
        bool hasHistory = false,
      }) => GraphsResponse(
        intervals: GraphsResponse_Intervals(intervals: bins),
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(
            young: bins.length,
            newCards: 1,
          ),
        ),
        reviews: hasHistory
            ? GraphsResponse_ReviewCountsAndTimes(
                count: {
                  0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 1),
                },
              )
            : null,
        // Omitted Added and Future due stay absent in this interval fixture.
      );

      GraphsResponse reportWithoutIntervals() => GraphsResponse(
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(newCards: 1),
        ),
        reviews: GraphsResponse_ReviewCountsAndTimes(
          count: {0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 1)},
        ),
      );

      final requests = <String>[];
      final filter = Completer<GraphsResponse>();
      final searchLinks = <String>[];
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('report failed');
            if (search.contains('tag:none')) {
              return report({}, hasHistory: true);
            }
            if (search.contains('tag:absent')) return reportWithoutIntervals();
            if (search.isEmpty) return report({21: 2, 0: 1, 1: 3});
            return filter.future;
          },
          // Cards may link to search; local interval bars intentionally do not.
          onSearch: searchLinks.add,
        ),
      );
      await tester.pumpAndSettle();

      final intervals = find.byWidgetPredicate(
        (widget) => widget is StatisticsBarChart && widget.title == 'Intervals',
      );
      void expectBuckets(List<(String, num)> expected) {
        final chart = tester.widget<StatisticsBarChart>(intervals);
        expect(chart.values.map((entry) => (entry.key, entry.value)), expected);
        expect(chart.searchGraph, isNull);
        expect(chart.onSearch, isNull);
        expect(find.text('Cards added'), findsNothing);
        expect(find.text('Future due'), findsNothing);
      }

      expect(find.text('Local'), findsOneWidget);
      expectBuckets([('0', 1), ('1', 3), ('21', 2)]);
      expect(searchLinks, isEmpty);
      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(
        intervals,
        findsNothing,
        reason: 'do not show stale interval bins',
      );
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      filter.complete(report({21: 1}));
      await tester.pumpAndSettle();
      expectBuckets([('21', 1)]);

      Future<void> search(String term) async {
        await tester.enterText(find.byType(TextField), term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      await search('tag:none');
      expect(intervals, findsNothing);
      expect(find.text('Intervals'), findsOneWidget);
      expect(find.text('No matching cards.'), findsOneWidget);
      expect(find.text('No reviews in this period.'), findsNothing);
      expect(find.text('Cards added'), findsNothing);
      expect(find.text('Future due'), findsNothing);
      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
      expect(searchLinks, isEmpty);

      await search('tag:absent');
      expect(intervals, findsNothing);
      expect(find.text('Intervals'), findsNothing);
      expect(find.text('No matching cards.'), findsNothing);
      expect(find.text('No reviews in this period.'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Try again'), findsNothing);

      await search('tag:fail');
      expect(intervals, findsNothing);
      expect(find.text('Intervals'), findsNothing);
      expect(find.text('No matching cards.'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
    },
  );

  for (final count in [0, 1]) {
    testWidgets('local empty report with $count cards', (tester) async {
      await tester.pumpWidget(
        _app(
          () async => const [],
          reportNotice: 'Local',
          loadReport: (_, _) async => GraphsResponse(
            cardCounts: GraphsResponse_CardCounts(
              includingInactive: GraphsResponse_CardCounts_Counts(
                newCards: count,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          count == 0 ? 'No matching cards.' : 'No reviews in this period.',
        ),
        findsOneWidget,
      );
    });
  }
  testWidgets('review calendar uses the saved first weekday and daily counts', (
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
          body: StatisticsReviewCalendar(
            title: 'Review calendar',
            dayCounts: {-2: 2, -1: 0, 0: 3},
            firstDayOfWeek: GraphPreferences_Weekday.MONDAY,
            weekdayLabels: const [
              'Sun',
              'Mon',
              'Tue',
              'Wed',
              'Thu',
              'Fri',
              'Sat',
            ],
          ),
        ),
      ),
    );

    expect(find.text('Review calendar'), findsOneWidget);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Tue'), findsOneWidget);
    expect(find.text('Wed'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
  });

  testWidgets('review calendar applies Core rollover before labeling today', (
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
          body: StatisticsReviewCalendar(
            title: 'Review calendar',
            dayCounts: const {0: 3},
            firstDayOfWeek: GraphPreferences_Weekday.MONDAY,
            weekdayLabels: const [
              'Sun',
              'Mon',
              'Tue',
              'Wed',
              'Thu',
              'Fri',
              'Sat',
            ],
            rolloverHour: 4,
            now: DateTime(2026, 12, 8, 2),
          ),
        ),
      ),
    );

    expect(find.byTooltip('2026-12-7: 3'), findsOneWidget);
    expect(find.byTooltip('2026-12-8: 3'), findsNothing);
  });

  testWidgets(
    'review calendar includes today when Core has no recent reviews',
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
            body: StatisticsReviewCalendar(
              title: 'Review calendar',
              dayCounts: {-2: 2},
              firstDayOfWeek: GraphPreferences_Weekday.MONDAY,
              weekdayLabels: const [
                'Sun',
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
              ],
            ),
          ),
        ),
      );

      final today = DateUtils.dateOnly(DateTime.now());
      expect(
        find.byTooltip('${today.year}-${today.month}-${today.day}: 0'),
        findsOneWidget,
      );
    },
  );

  testWidgets('shows loading then active collection deck and due totals', (
    tester,
  ) async {
    final result = Completer<List<DeckPickerDeck>>();
    await tester.pumpWidget(_app(() => result.future));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    result.complete([
      const DeckPickerDeck(
        id: 1,
        name: 'Languages',
        newCount: 4,
        learningCount: 2,
        reviewCount: 7,
        children: [DeckPickerDeck(id: 2, name: 'Languages::Spanish')],
      ),
      const DeckPickerDeck(id: 3, name: 'Science', newCount: 3),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text('Decks'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('7'), findsNWidgets(2));
    expect(find.text('Learning'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
  });

  testWidgets('offers retry after loading failure', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(() async {
        calls++;
        if (calls == 1) throw StateError('collection read failed');
        return const [DeckPickerDeck(id: 1, name: 'Default', newCount: 1)];
      }),
    );
    await tester.pumpAndSettle();

    expect(find.text('Decks could not be loaded'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('1'), findsNWidgets(2));
  });

  testWidgets('reports zero totals for an empty collection', (tester) async {
    await tester.pumpWidget(_app(() async => const []));
    await tester.pumpAndSettle();

    expect(find.text('Decks'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Learning'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4));
  });

  testWidgets('refresh icon exposes an explicit semantic label', (
    tester,
  ) async {
    await tester.pumpWidget(_app(() async => const []));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.byTooltip('Refresh decks')).label,
      'Refresh decks',
    );
  });

  testWidgets(
    'Statistics PDF actions stay named at large text on narrow and wide screens',
    (tester) async {
      tester.view.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in [const Size(320, 780), const Size(1200, 900)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        final host = _FakeStatisticsPrintHost();
        await tester.pumpWidget(
          _app(
            () async => const [],
            loadReport: (_, _) async => GraphsResponse(),
            loadGraphPreferences: () async => GraphPreferences(),
            saveGraphPreferences: (_) async {},
            printHost: host,
          ),
        );
        await tester.pumpAndSettle();

        final export = find.byTooltip('Export statistics PDF');
        final print = find.byTooltip('Print statistics as PDF');
        expect(export, findsOneWidget);
        expect(print, findsOneWidget);
        expect(tester.getSemantics(export).label, 'Export statistics PDF');
        expect(tester.getSemantics(print).label, 'Print statistics as PDF');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets('Statistics PDF export is reachable with keyboard traversal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final delivery = _FakeStatisticsExportDelivery();
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(),
        exportDelivery: delivery,
      ),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(TextExportReadyDialog), findsOneWidget);
  });

  testWidgets('loads and displays Core graph and review data', (tester) async {
    final report = Completer<GraphsResponse>();
    await tester.pumpWidget(
      _app(() async => const [], loadReport: (_, _) => report.future),
    );
    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    report.complete(
      GraphsResponse(
        today: GraphsResponse_Today(answerCount: 5, correctCount: 4),
        cardCounts: GraphsResponse_CardCounts(
          excludingInactive: GraphsResponse_CardCounts_Counts(
            newCards: 3,
            mature: 9,
          ),
        ),
        added: GraphsResponse_Added(added: {-1: 3, 0: 2}),
        intervals: GraphsResponse_Intervals(intervals: {1: 4}),
        futureDue: GraphsResponse_FutureDue(futureDue: {-1: 2, 0: 3}),
        reviews: GraphsResponse_ReviewCountsAndTimes(
          count: {
            0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 4),
            -1: GraphsResponse_ReviewCountsAndTimes_Reviews(mature: 2),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Review report'), findsOneWidget);
    expect(find.text('Answers today'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    final matureLabel = AppLocalizations.of(
      tester.element(find.byType(StatisticsScreen)),
    )!.statisticsMatureCards;
    final matureCountRow = find.ancestor(
      of: find.text(matureLabel),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(of: matureCountRow, matching: find.text('9')),
      findsOneWidget,
    );
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Yesterday'), findsWidgets);
    expect(find.text('Cards added'), findsOneWidget);
    expect(find.text('Reviews per day'), findsOneWidget);
    expect(find.text('Intervals'), findsOneWidget);
    final addedChart = tester
        .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
        .firstWhere((chart) => chart.title == 'Cards added');
    expect(addedChart.values.map((entry) => (entry.key, entry.value)), [
      ('-1', 3),
      ('0', 2),
    ]);
    final futureDueChart = tester
        .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
        .firstWhere((chart) => chart.title == 'Future due');
    expect(futureDueChart.values.map((entry) => (entry.key, entry.value)), [
      ('0', 3),
    ]);
  });

  testWidgets('buried and suspended counts use Core inactive counts', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(
          cardCounts: GraphsResponse_CardCounts(
            includingInactive: GraphsResponse_CardCounts_Counts(
              buried: 0,
              suspended: 0,
            ),
            excludingInactive: GraphsResponse_CardCounts_Counts(
              buried: 11,
              suspended: 12,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Buried cards'),
        matching: find.text('11'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Suspended cards'),
        matching: find.text('12'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('card count summaries open a matching Card Browser search', (
    tester,
  ) async {
    String? search;
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(),
        onSearch: (value) => search = value,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('New cards').first);
    expect(search, '"is:new" AND -("is:buried" OR "is:suspended")');
    await tester.enterText(find.byType(TextField), 'tag:x OR tag:y');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'tag:unsent');
    await tester.ensureVisible(find.text('New cards').first);
    await tester.tap(find.text('New cards').first);
    expect(search, startsWith('(tag:x OR tag:y) "is:new"'));
  });

  testWidgets('forwards selected deck, search, and day range to Core Graphs', (
    tester,
  ) async {
    final requests = <(String, int)>[];
    await tester.pumpWidget(
      _app(
        () async => const [
          DeckPickerDeck(
            id: 1,
            name: 'Languages',
            children: [DeckPickerDeck(id: 2, name: 'Languages * "Spanish"')],
          ),
        ],
        loadReport: (search, days) async {
          requests.add((search, days));
          return GraphsResponse();
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(requests.first, ('', 31));

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Languages * "Spanish"').last);
    await tester.pumpAndSettle();
    expect(requests.last, (r'"deck:Languages \* \"Spanish\""', 31));

    await tester.enterText(find.byType(TextField), 'is:due');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(requests.last, (r'"deck:Languages \* \"Spanish\"" is:due', 31));

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last 7 days').last);
    await tester.pumpAndSettle();
    expect(requests.last, (r'"deck:Languages \* \"Spanish\"" is:due', 7));
    await tester.enterText(find.byType(TextField), 'tag:x OR tag:y');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(requests.last.$1, endsWith(' (tag:x OR tag:y)'));
  });

  testWidgets('keeps the Core report visible when deck loading fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        () async => throw StateError('deck load failed'),
        loadReport: (_, _) async =>
            GraphsResponse(today: GraphsResponse_Today(answerCount: 8)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Answers today'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Answers today'),
        matching: find.text('8'),
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Decks could not be loaded'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(StatisticsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Decks could not be loaded'), findsOneWidget);
  });

  testWidgets('retries a failed Core graph request', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async {
          calls++;
          if (calls == 1) throw StateError('Core unavailable');
          return GraphsResponse(today: GraphsResponse_Today(answerCount: 2));
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Statistics report could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('Android print action uses the loaded Core report', (
    tester,
  ) async {
    final host = _FakeStatisticsPrintHost();
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(
          futureDue: GraphsResponse_FutureDue(futureDue: {0: 2}),
        ),
        printHost: host,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Print statistics as PDF'));
    await tester.pumpAndSettle();

    expect(host.calls, 1);
    expect(host.jobName, startsWith('Anki-stats-'));
    expect(host.html, contains('<h1>Statistics</h1>'));
    expect(host.html, contains('All decks'));
    expect(host.html, contains('31'));
    expect(host.html, contains('Review report'));
    expect(host.html, contains('Card counts'));
    expect(host.html, contains('Future due'));
    expect(host.html, contains('True retention'));
  });

  testWidgets('exports the loaded Core report and keeps save retry available', (
    tester,
  ) async {
    final delivery = _FakeStatisticsExportDelivery()
      ..shareResult = false
      ..saveError = StateError('save failed');
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(
          cardCounts: GraphsResponse_CardCounts(
            excludingInactive: GraphsResponse_CardCounts_Counts(newCards: 17),
          ),
          added: GraphsResponse_Added(added: {0: 4}),
        ),
        exportDelivery: delivery,
      ),
    );
    await tester.pumpAndSettle();

    // Unsubmitted search text must not label a PDF generated from the prior
    // loaded report response.
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.tap(find.byTooltip('Export statistics PDF'));
    // The export indicator stays active underneath the ready dialog until the
    // user finishes or dismisses delivery, so pump through its entrance only.
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('.pdf'), findsOneWidget);

    await tester.tap(find.text('Share'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TextExportReadyDialog), findsOneWidget);
    expect(delivery.shared, isNotNull);

    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('export-delivery-error')), findsOneWidget);
    expect(find.byType(TextExportReadyDialog), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(delivery.saved, isNotNull);
    expect(delivery.saved!.mimeType, 'application/pdf');
    expect(delivery.saved!.fileName, endsWith('.pdf'));
    expect(delivery.saved!.bytes.take(4).toList(), [0x25, 0x50, 0x44, 0x46]);
    final savedPdf = latin1.decode(delivery.saved!.bytes, allowInvalid: true);
    expect(savedPdf, isNot(contains('<007A>')));
    expect(find.byType(TextExportReadyDialog), findsNothing);
  });

  testWidgets('Android printing waits for saved graph preferences', (
    tester,
  ) async {
    final preferences = Completer<GraphPreferences>();
    final host = _FakeStatisticsPrintHost();
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(
          futureDue: GraphsResponse_FutureDue(futureDue: {-1: 2, 0: 3}),
          cardCounts: GraphsResponse_CardCounts(
            includingInactive: GraphsResponse_CardCounts_Counts(newCards: 1),
            excludingInactive: GraphsResponse_CardCounts_Counts(newCards: 2),
          ),
        ),
        loadGraphPreferences: () => preferences.future,
        printHost: host,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Print statistics as PDF'));
    await tester.pump();
    expect(host.calls, 0);

    preferences.complete(
      GraphPreferences(
        cardCountsSeparateInactive: false,
        futureDueShowBacklog: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(host.calls, 1);
    expect(host.html, contains('New cards</td><td class="number">1'));
    expect(host.html, contains('<span class="bar-label">-1</span>'));
    expect(
      host.html,
      contains('Show future review backlog</td><td class="number">Yes'),
    );
  });

  testWidgets('Android print action blocks overlapping host requests', (
    tester,
  ) async {
    final host = _FakeStatisticsPrintHost()..pending = Completer<void>();
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(),
        printHost: host,
      ),
    );
    await tester.pumpAndSettle();

    final printButton = find.ancestor(
      of: find.byTooltip('Print statistics as PDF'),
      matching: find.byType(IconButton),
    );
    await tester.tap(printButton);
    await tester.pump();

    expect(host.calls, 1);
    expect(tester.widget<IconButton>(printButton).onPressed, isNull);

    host.pending!.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(printButton).onPressed, isNotNull);
  });
}

Widget _app(
  Future<List<DeckPickerDeck>> Function() loadDecks, {
  String? reportNotice,
  Future<GraphsResponse> Function(String search, int days)? loadReport,
  Future<GraphPreferences> Function()? loadGraphPreferences,
  Future<void> Function(GraphPreferences preferences)? saveGraphPreferences,
  StatisticsPrintHost? printHost,
  TextExportDelivery exportDelivery = const PlatformTextExportDelivery(),
  ValueChanged<String>? onSearch,
}) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: StatisticsScreen(
    reportNotice: reportNotice,
    loadDecks: loadDecks,
    loadReport: loadReport,
    loadGraphPreferences: loadGraphPreferences,
    saveGraphPreferences: saveGraphPreferences,
    printHost: printHost,
    exportDelivery: exportDelivery,
    onSearch: onSearch,
  ),
);

final class _FakeStatisticsPrintHost implements StatisticsPrintHost {
  @override
  bool get isSupported => true;

  int calls = 0;
  String? jobName;
  String? html;
  Completer<void>? pending;

  @override
  Future<void> printReport({
    required String jobName,
    required String html,
  }) async {
    calls++;
    this.jobName = jobName;
    this.html = html;
    await pending?.future;
  }
}

final class _FakeStatisticsExportDelivery implements TextExportDelivery {
  TextExportArtifact? saved;
  TextExportArtifact? shared;
  Object? saveError;
  bool shareResult = true;

  @override
  Future<bool> save(TextExportArtifact artifact) async {
    saved = artifact;
    final error = saveError;
    if (error != null) {
      saveError = null;
      throw error;
    }
    return true;
  }

  @override
  Future<bool> share(TextExportArtifact artifact) async {
    shared = artifact;
    return shareResult;
  }
}
