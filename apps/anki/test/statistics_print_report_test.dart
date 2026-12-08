/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/statistics_print_report.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences,
        GraphPreferences_Weekday,
        GraphsResponse,
        GraphsResponse_Added,
        GraphsResponse_CardCounts,
        GraphsResponse_CardCounts_Counts,
        GraphsResponse_FutureDue,
        GraphsResponse_Hours,
        GraphsResponse_Hours_Hour,
        GraphsResponse_ReviewCountsAndTimes,
        GraphsResponse_ReviewCountsAndTimes_Reviews;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('prints Core graph data and escapes report text as HTML', () {
    final html = statisticsPrintReportHtml(
      title: '<script>alert(1)</script>',
      strings: AppLocalizationsEn(),
      report: GraphsResponse(
        added: GraphsResponse_Added(added: {0: 4}),
        cardCounts: GraphsResponse_CardCounts(
          excludingInactive: GraphsResponse_CardCounts_Counts(
            newCards: 7,
            buried: 2,
          ),
        ),
        futureDue: GraphsResponse_FutureDue(
          futureDue: {-1: 3, 0: 5},
          haveBacklog: true,
          dailyLoad: 8,
        ),
        reviews: GraphsResponse_ReviewCountsAndTimes(
          count: {0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 3)},
        ),
        hours: GraphsResponse_Hours(
          oneMonth: [
            GraphsResponse_Hours_Hour(total: 1, correct: 1),
            GraphsResponse_Hours_Hour(total: 2, correct: 1),
          ],
        ),
      ),
      preferences: GraphPreferences(
        calendarFirstDayOfWeek: GraphPreferences_Weekday.MONDAY,
        cardCountsSeparateInactive: true,
        futureDueShowBacklog: false,
      ),
      search: 'deck:"A <b>"',
      days: 91,
    );

    expect(html, contains('&lt;script&gt;alert(1)&lt;/script&gt;'));
    expect(html, isNot(contains('<script>')));
    expect(html, contains('Cards added'));
    expect(html, contains('Future due'));
    expect(html, contains('width:100%'));
    expect(html, contains('Today</td>'));
    expect(html, contains('Separate inactive cards'));
    expect(html, contains('Hour 0</td>'));
    expect(html, contains('Hour 1</td>'));
    expect(html, isNot(contains('Hour 2</td>')));
    expect(html, contains('Range'));
    expect(html, contains('91'));
    expect(html, contains('deck:&quot;A &lt;b&gt;&quot;'));
    expect(html, isNot(contains('<b>')));
    expect(html, isNot(contains('>-1</span>')));
  });

  test('prints inactive counts from Core when separate-inactive is off', () {
    final html = statisticsPrintReportHtml(
      title: 'Statistics',
      strings: AppLocalizationsEn(),
      report: GraphsResponse(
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
      preferences: GraphPreferences(cardCountsSeparateInactive: false),
      search: '',
      days: 31,
    );

    expect(html, contains('Suspended cards</td><td class="number">12</td>'));
    expect(html, contains('Buried cards</td><td class="number">11</td>'));
    expect(
      html,
      contains(
        '<span class="bar-label">Suspended cards</span><span class="bar-track">'
        '<span class="bar" style="width:100%"></span></span>'
        '<span class="bar-value">12</span>',
      ),
    );
    expect(
      html,
      contains(
        '<span class="bar-label">Buried cards</span><span class="bar-track">'
        '<span class="bar" style="width:92%"></span></span>'
        '<span class="bar-value">11</span>',
      ),
    );
  });
}
