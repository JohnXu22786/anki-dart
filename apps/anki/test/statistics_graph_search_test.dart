/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/statistics_graphs.dart';
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show GraphPreferences_Weekday;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('calendar day searches match Core prop:rated terms', () {
    expect(statisticsReviewCalendarSearch(0), '"prop:rated=0"');
    expect(statisticsReviewCalendarSearch(-12), '"prop:rated=-12"');
  });

  testWidgets('review calendar days with reviews open their Core search', (
    tester,
  ) async {
    String? query;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatisticsReviewCalendar(
            title: 'Reviews per day',
            dayCounts: const {0: 3},
            firstDayOfWeek: GraphPreferences_Weekday.MONDAY,
            weekdayLabels: const [
              'Sunday',
              'Monday',
              'Tuesday',
              'Wednesday',
              'Thursday',
              'Friday',
              'Saturday',
            ],
            onSearch: (value) => query = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell));
    expect(query, '"prop:rated=0"');
  });

  test('statistics bucket searches follow Core graph query syntax', () {
    expect(
      statisticsGraphBucketSearch(StatisticsSearchGraph.added, -6),
      '"added:7" AND -"added:6"',
    );
    expect(
      statisticsGraphBucketSearch(StatisticsSearchGraph.added, 0),
      '"added:1"',
    );
    expect(
      statisticsGraphBucketSearch(StatisticsSearchGraph.interval, 14),
      '"prop:ivl=14"',
    );
    expect(
      statisticsGraphBucketSearch(
        StatisticsSearchGraph.interval,
        14,
        fsrs: true,
      ),
      '"prop:s>=13.5" "prop:s<14.5"',
    );
    expect(
      statisticsGraphBucketSearch(StatisticsSearchGraph.ease, 250),
      '"prop:ease=2.5"',
    );
    expect(
      statisticsGraphBucketSearch(StatisticsSearchGraph.difficulty, 35),
      '"prop:d>=0.35" "prop:d<0.36"',
    );
    expect(
      statisticsGraphBucketSearch(StatisticsSearchGraph.retrievability, 99),
      '"prop:r>=0.99" "prop:r<=1"',
    );
    expect(
      statisticsGraphBucketSearch(StatisticsSearchGraph.difficulty, 99),
      '"prop:d>=0.99" "prop:d<=1"',
    );
    expect(
      statisticsGraphBucketSearch(StatisticsSearchGraph.futureDue, -2),
      '"prop:due=-2"',
    );
  });

  test('card count links match Core queries and inactive-card preference', () {
    expect(
      statisticsCardCountSearch(
        StatisticsCardCountSearch.newCards,
        separateInactive: false,
      ),
      '"is:new"',
    );
    expect(
      statisticsCardCountSearch(
        StatisticsCardCountSearch.learning,
        separateInactive: false,
      ),
      '(-"is:review" AND "is:learn")',
    );
    expect(
      statisticsCardCountSearch(
        StatisticsCardCountSearch.relearning,
        separateInactive: false,
      ),
      '("is:review" AND "is:learn")',
    );
    expect(
      statisticsCardCountSearch(
        StatisticsCardCountSearch.young,
        separateInactive: true,
      ),
      '("is:review" AND -"is:learn") AND "prop:ivl<21" '
      'AND -("is:buried" OR "is:suspended")',
    );
    expect(
      statisticsCardCountSearch(
        StatisticsCardCountSearch.mature,
        separateInactive: false,
      ),
      '("is:review" -"is:learn") AND "prop:ivl>=21"',
    );
    expect(
      statisticsCardCountSearch(
        StatisticsCardCountSearch.suspended,
        separateInactive: true,
      ),
      '"is:suspended"',
    );
    expect(
      statisticsCardCountSearch(
        StatisticsCardCountSearch.buried,
        separateInactive: true,
      ),
      '"is:buried"',
    );
  });

  testWidgets('Core graph bucket is tappable and dispatches its search', (
    tester,
  ) async {
    String? query;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatisticsBarChart(
            title: 'Cards added',
            values: const [MapEntry('-6', 5)],
            searchGraph: StatisticsSearchGraph.added,
            onSearch: (value) => query = value,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(InkWell));
    expect(query, '"added:7" AND -"added:6"');
  });
}
