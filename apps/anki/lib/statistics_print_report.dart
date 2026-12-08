/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences,
        GraphsResponse,
        GraphsResponse_ReviewCountsAndTimes_Reviews;

/// Builds a self-contained, script-free HTML document for Android's native
/// PrintManager. All values come directly from the active Core Graphs response.
String statisticsPrintReportHtml({
  required String title,
  required GraphsResponse report,
  required GraphPreferences preferences,
  required String search,
  required int days,
}) {
  final sections = <String>[];

  String escape(Object? value) => (value?.toString() ?? '')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&#39;');

  String table(String heading, Iterable<(String, Object?)> rows) {
    final safeRows = rows.toList(growable: false);
    if (safeRows.isEmpty) return '';
    return '<section><h2>${escape(heading)}</h2><table><thead>'
        '<tr><th>Item</th><th>Value</th></tr></thead><tbody>'
        '${safeRows.map((row) => '<tr><td>${escape(row.$1)}</td>'
            '<td class="number">${escape(row.$2)}</td></tr>').join()}'
        '</tbody></table></section>';
  }

  String chart(String heading, Iterable<(String, int)> source) {
    final entries = source.toList(growable: false);
    if (entries.isEmpty) return '';
    final maxValue = entries.fold<int>(
      0,
      (max, entry) => max > entry.$2 ? max : entry.$2,
    );
    return '<section><h2>${escape(heading)}</h2><div class="chart">'
        '${entries.map((entry) {
          final width = maxValue == 0 ? 0 : (entry.$2 * 100 / maxValue).round();
          return '<div class="bar-row"><span class="bar-label">'
              '${escape(entry.$1)}</span><span class="bar-track">'
              '<span class="bar" style="width:$width%"></span></span>'
              '<span class="bar-value">${entry.$2}</span></div>';
        }).join()}'
        '</div></section>';
  }

  String chartMap(String heading, Map<int, int> values) => chart(
    heading,
    values.entries.map((entry) => (entry.key.toString(), entry.value)).toList()
      ..sort((a, b) => int.parse(a.$1).compareTo(int.parse(b.$1))),
  );

  final cardCounts = preferences.cardCountsSeparateInactive
      ? report.cardCounts.excludingInactive
      : report.cardCounts.includingInactive;
  sections.add(
    table('Report filters', [
      ('Search', search.isEmpty ? 'All cards' : search),
      ('Review days', days),
    ]),
  );
  sections.add(
    table('Card counts', [
      ('New cards', cardCounts.newCards),
      ('Learning cards', cardCounts.learn),
      ('Relearning cards', cardCounts.relearn),
      ('Young cards', cardCounts.young),
      ('Mature cards', cardCounts.mature),
      ('Suspended cards', cardCounts.suspended),
      ('Buried cards', cardCounts.buried),
    ]),
  );
  sections.add(
    chart('Card counts', [
      ('New', cardCounts.newCards),
      ('Learning', cardCounts.learn),
      ('Relearning', cardCounts.relearn),
      ('Young', cardCounts.young),
      ('Mature', cardCounts.mature),
      ('Suspended', cardCounts.suspended),
      ('Buried', cardCounts.buried),
    ]),
  );
  sections.add(
    table('Today', [
      ('Answers', report.today.answerCount),
      ('Answer time (ms)', report.today.answerMillis),
      ('Correct answers', report.today.correctCount),
      ('Mature correct', report.today.matureCorrect),
      ('Mature reviewed', report.today.matureCount),
      ('Learning', report.today.learnCount),
      ('Review', report.today.reviewCount),
      ('Relearning', report.today.relearnCount),
      ('Early review', report.today.earlyReviewCount),
    ]),
  );
  sections.add(
    table('Review calendar', [
      for (final entry
          in report.reviews.count.entries.toList()
            ..sort((a, b) => a.key.compareTo(b.key)))
        (
          'Day offset ${entry.key}',
          entry.value.learn +
              entry.value.relearn +
              entry.value.young +
              entry.value.mature +
              entry.value.filtered,
        ),
    ]),
  );
  sections.add(chartMap('Cards added', report.added.added));
  sections.add(chartMap('Intervals', report.intervals.intervals));
  sections.add(
    table('Answer buttons', [
      for (final period in [
        ('Month', report.buttons.oneMonth),
        ('3 months', report.buttons.threeMonths),
        ('Year', report.buttons.oneYear),
        ('All time', report.buttons.allTime),
      ])
        for (final group in [
          ('Learning', period.$2.learning),
          ('Young', period.$2.young),
          ('Mature', period.$2.mature),
        ])
          for (var index = 0; index < group.$2.length; index++)
            ('${period.$1} ${group.$1} button ${index + 1}', group.$2[index]),
    ]),
  );
  sections.add(chartMap('Answer ease', report.eases.eases));
  sections.add(
    table('Answer ease summary', [('Average', report.eases.average)]),
  );
  sections.add(chartMap('Difficulty', report.difficulty.eases));
  sections.add(
    table('Difficulty summary', [('Average', report.difficulty.average)]),
  );
  final dueValues = preferences.futureDueShowBacklog
      ? report.futureDue.futureDue
      : Map<int, int>.fromEntries(
          report.futureDue.futureDue.entries.where((entry) => entry.key >= 0),
        );
  sections.add(chartMap('Future due', dueValues));
  sections.add(
    table('Future due summary', [
      ('Daily load', report.futureDue.dailyLoad),
      ('Has backlog', report.futureDue.haveBacklog),
    ]),
  );
  sections.add(
    chartMap('Retrievability', report.retrievability.retrievability),
  );
  sections.add(
    table('Retrievability summary', [
      ('Average', report.retrievability.average),
      ('Sum by card', report.retrievability.sumByCard),
      ('Sum by note', report.retrievability.sumByNote),
    ]),
  );
  sections.add(chartMap('Stability', report.stability.intervals));
  for (final period in [
    ('Month', report.hours.oneMonth),
    ('3 months', report.hours.threeMonths),
    ('Year', report.hours.oneYear),
    ('All time', report.hours.allTime),
  ]) {
    sections.add(
      table(
        'Study time · ${period.$1}',
        period.$2.indexed.map(
          (entry) => (
            'Hour ${entry.$1 + 1}',
            'Total ${entry.$2.total}; correct ${entry.$2.correct}',
          ),
        ),
      ),
    );
  }
  final reviewTypes =
      <(String, int Function(GraphsResponse_ReviewCountsAndTimes_Reviews))>[
        ('Learning', (value) => value.learn),
        ('Relearning', (value) => value.relearn),
        ('Young', (value) => value.young),
        ('Mature', (value) => value.mature),
        ('Filtered', (value) => value.filtered),
      ];
  for (final type in reviewTypes) {
    sections.add(
      chart(
        'Reviews · ${type.$1}',
        report.reviews.count.entries.map(
          (entry) => ('Day offset ${entry.key}', type.$2(entry.value)),
        ),
      ),
    );
    sections.add(
      chart(
        'Review time (ms) · ${type.$1}',
        report.reviews.time.entries.map(
          (entry) => ('Day offset ${entry.key}', type.$2(entry.value)),
        ),
      ),
    );
  }
  final retention = report.trueRetention;
  sections.add(
    table('True retention', [
      for (final period in [
        ('Today', retention.today),
        ('Yesterday', retention.yesterday),
        ('Week', retention.week),
        ('Month', retention.month),
        ('Year', retention.year),
        ('All time', retention.allTime),
      ]) ...[
        ('${period.$1} young passed', period.$2.youngPassed),
        ('${period.$1} young failed', period.$2.youngFailed),
        ('${period.$1} mature passed', period.$2.maturePassed),
        ('${period.$1} mature failed', period.$2.matureFailed),
      ],
    ]),
  );
  sections.add(
    table('Graph options', [
      ('Calendar first weekday', preferences.calendarFirstDayOfWeek.name),
      ('Separate inactive cards', preferences.cardCountsSeparateInactive),
      ('Show future backlog', preferences.futureDueShowBacklog),
      ('FSRS enabled', report.fsrs),
      ('Rollover hour', report.rolloverHour),
    ]),
  );

  return '<!doctype html><html><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width,initial-scale=1">'
      '<style>body{font:14px sans-serif;color:#202124;margin:24px}'
      'h1{font-size:22px}h2{font-size:16px;margin:20px 0 6px}'
      'section{break-inside:avoid;margin-bottom:12px}'
      'table{border-collapse:collapse;width:100%}'
      'th,td{border-bottom:1px solid #ddd;padding:5px;text-align:left}'
      '.number{text-align:right;font-variant-numeric:tabular-nums}'
      '.bar-row{display:flex;gap:8px;align-items:center;min-height:18px}'
      '.bar-label{width:88px;text-align:right;font-size:11px}'
      '.bar-track{height:10px;background:#eee;flex:1}'
      '.bar{display:block;height:10px;background:#3875c6}'
      '.bar-value{width:52px;text-align:right;font-variant-numeric:tabular-nums}'
      '@media print{body{margin:12mm}h2{break-after:avoid}}</style>'
      '</head><body><h1>${escape(title)}</h1>'
      '${sections.where((section) => section.isNotEmpty).join()}'
      '</body></html>';
}
