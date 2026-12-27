/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences_Weekday,
        GraphsResponse_ReviewCountsAndTimes,
        GraphsResponse_ReviewCountsAndTimes_Reviews;

enum StatisticsSearchGraph {
  added,
  interval,
  ease,
  difficulty,
  retrievability,
  futureDue,
}

enum StatisticsCardCountSearch {
  newCards,
  learning,
  relearning,
  young,
  mature,
  suspended,
  buried,
}

String statisticsReviewCalendarSearch(int dayOffset) =>
    '"prop:rated=$dayOffset"';

/// Query projection from Core's `routes/graphs/card-counts.ts` count rows.
String statisticsCardCountSearch(
  StatisticsCardCountSearch type, {
  required bool separateInactive,
}) {
  final extra =
      separateInactive &&
          type != StatisticsCardCountSearch.suspended &&
          type != StatisticsCardCountSearch.buried
      ? ' AND -("is:buried" OR "is:suspended")'
      : '';
  final query = switch (type) {
    StatisticsCardCountSearch.newCards => '"is:new"',
    StatisticsCardCountSearch.learning => '(-"is:review" AND "is:learn")',
    StatisticsCardCountSearch.relearning => '("is:review" AND "is:learn")',
    StatisticsCardCountSearch.young =>
      '("is:review" AND -"is:learn") AND "prop:ivl<21"',
    StatisticsCardCountSearch.mature =>
      '("is:review" -"is:learn") AND "prop:ivl>=21"',
    StatisticsCardCountSearch.suspended => '"is:suspended"',
    StatisticsCardCountSearch.buried => '"is:buried"',
  };
  return '$query$extra';
}

/// Search terms match the pinned Core graph click handlers. Each Flutter bar
/// represents one exact Core key, so its range starts and ends at that key.
String statisticsGraphBucketSearch(
  StatisticsSearchGraph graph,
  int bucket, {
  bool fsrs = false,
}) => switch (graph) {
  StatisticsSearchGraph.added => _addedDaySearch(bucket),
  StatisticsSearchGraph.interval when !fsrs => '"prop:ivl=$bucket"',
  StatisticsSearchGraph.interval =>
    '"prop:s>=${bucket == 0 ? 0 : bucket - 0.5}" '
        '"prop:s<${bucket + 0.5}"',
  StatisticsSearchGraph.ease => '"prop:ease=${bucket / 100}"',
  StatisticsSearchGraph.difficulty => _percentRangeSearch('d', bucket),
  StatisticsSearchGraph.retrievability => _percentRangeSearch('r', bucket),
  StatisticsSearchGraph.futureDue => '"prop:due=$bucket"',
};

String _addedDaySearch(int offset) {
  final start = offset.abs() + 1;
  final include = '"added:$start"';
  if (start == 1) return include;
  return '$include AND -"added:${start - 1}"';
}

String _percentRangeSearch(String property, int bucket) {
  final lower = _searchNumber(bucket / 100);
  final upper = _searchNumber((bucket + 1) / 100);
  final upperOperator = bucket == 99 ? '<=' : '<';
  return '"prop:$property>=$lower" "prop:$property$upperOperator$upper"';
}

String _searchNumber(double value) =>
    value == value.roundToDouble() ? '${value.toInt()}' : '$value';

/// Review activity by calendar day, aligned to Core's stored week-start
/// preference instead of flattening the calendar into a bar series.
final class StatisticsReviewCalendar extends StatelessWidget {
  const StatisticsReviewCalendar({
    required this.title,
    required this.dayCounts,
    required this.firstDayOfWeek,
    required this.weekdayLabels,
    this.onSearch,
    this.rolloverHour = 0,
    this.now,
    this.calendarAnchorUtc,
    this.windowFirstOffset,
    this.windowLastOffset,
    this.globalMaxCount,
    super.key,
  });

  final String title;
  final Map<int, int> dayCounts;
  final GraphPreferences_Weekday firstDayOfWeek;
  final List<String> weekdayLabels;
  final ValueChanged<String>? onSearch;
  final int rolloverHour;
  final DateTime? now;
  // Only the bounded local calendar supplies this explicit date window.
  final DateTime? calendarAnchorUtc;
  final int? windowFirstOffset;
  final int? windowLastOffset;
  final int? globalMaxCount;

  @override
  Widget build(BuildContext context) {
    final firstOffset =
        windowFirstOffset ??
        (dayCounts.isEmpty
            ? 0
            : dayCounts.keys.reduce((a, b) => a < b ? a : b));
    final lastOffset =
        windowLastOffset ??
        dayCounts.keys.fold<int>(
          0,
          (latest, offset) => latest > offset ? latest : offset,
        );
    final today =
        calendarAnchorUtc ??
        DateUtils.dateOnly(
          (now ?? DateTime.now()).subtract(Duration(hours: rolloverHour)),
        );
    final start = today.add(Duration(days: firstOffset));
    final dayIndex = switch (firstDayOfWeek) {
      GraphPreferences_Weekday.MONDAY => 1,
      GraphPreferences_Weekday.FRIDAY => 5,
      GraphPreferences_Weekday.SATURDAY => 6,
      _ => 0,
    };
    final startWeekday = start.weekday % 7;
    final leading = (startWeekday - dayIndex + 7) % 7;
    final dayCount = lastOffset - firstOffset + 1;
    final cellCount = ((leading + dayCount + 6) ~/ 7) * 7;
    final maxCount =
        globalMaxCount ??
        dayCounts.values.fold<int>(0, (a, b) => a > b ? a : b);
    final labels = [
      for (var index = 0; index < 7; index++)
        weekdayLabels[(dayIndex + index) % 7],
    ];
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final label in labels)
                  Expanded(
                    child: Center(
                      child: calendarAnchorUtc == null
                          ? Text(
                              label,
                              style: Theme.of(context).textTheme.labelSmall,
                            )
                          : FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cellCount,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                crossAxisSpacing: 3,
                mainAxisSpacing: 3,
                childAspectRatio: 1.2,
              ),
              itemBuilder: (context, index) {
                final offset = firstOffset + index - leading;
                if (index < leading || offset > lastOffset) {
                  return const SizedBox.shrink();
                }
                final count = dayCounts[offset] ?? 0;
                final intensity = maxCount == 0 ? 0.0 : count / maxCount;
                final date = start.add(Duration(days: offset - firstOffset));
                final dateLabel = calendarAnchorUtc == null
                    ? '${date.year}-${date.month}-${date.day}'
                    : _calendarDateLabel(date);
                return Tooltip(
                  message: '$dateLabel: $count',
                  child: Semantics(
                    button: count > 0 && onSearch != null,
                    label: '$dateLabel: $count',
                    child: InkWell(
                      onTap: count == 0 || onSearch == null
                          ? null
                          : () => onSearch!(
                              statisticsReviewCalendarSearch(offset),
                            ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color.lerp(
                            colors.surfaceContainerHighest,
                            colors.primary,
                            count == 0 ? 0.08 : 0.25 + intensity * 0.75,
                          ),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Center(
                          child: calendarAnchorUtc == null
                              ? Text(
                                  '${date.day}',
                                  style: Theme.of(context).textTheme.labelSmall,
                                )
                              : FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    '${date.day}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

String _calendarDateLabel(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// Local-only paginator. Counts are the already computed Reviews.count buckets;
/// every page shares the same relative-date anchor and maximum intensity.
/// No per-day Core search or GraphPreferences are implied by this local view.
final class LocalStatisticsReviewCalendar extends StatefulWidget {
  const LocalStatisticsReviewCalendar({
    required this.title,
    required this.learningDayUtc,
    required this.requestedDays,
    required this.weekdayLabels,
    required this.dayCounts,
    this.firstDayOfWeek = GraphPreferences_Weekday.SUNDAY,
    super.key,
  });

  final String title;
  final DateTime? learningDayUtc;
  final int requestedDays;
  final List<String> weekdayLabels;
  final Map<int, int> dayCounts;
  final GraphPreferences_Weekday firstDayOfWeek;

  @override
  State<LocalStatisticsReviewCalendar> createState() =>
      _LocalStatisticsReviewCalendarState();
}

final class _LocalStatisticsReviewCalendarState
    extends State<LocalStatisticsReviewCalendar> {
  static const _pageDays = 84;
  int _page = 0;

  @override
  void didUpdateWidget(covariant LocalStatisticsReviewCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.learningDayUtc != widget.learningDayUtc ||
        oldWidget.requestedDays != widget.requestedDays ||
        oldWidget.dayCounts.length != widget.dayCounts.length ||
        oldWidget.dayCounts.entries.any(
          (entry) => widget.dayCounts[entry.key] != entry.value,
        )) {
      _page = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final anchor = widget.learningDayUtc;
    Widget unavailable() => Card(
      child: ListTile(
        title: Text(widget.title),
        subtitle: const Text('Review calendar unavailable for this report'),
      ),
    );
    if (anchor == null ||
        !anchor.isUtc ||
        anchor.year < 1 ||
        anchor.year > 9999 ||
        widget.requestedDays < 0 ||
        widget.dayCounts.entries.any(
          (entry) => entry.key > 0 || entry.value < 0,
        )) {
      return unavailable();
    }
    final nominalFirst = widget.requestedDays == 0
        ? 0
        : 1 - widget.requestedDays;
    final first = widget.dayCounts.keys.fold<int>(
      nominalFirst,
      (a, b) => a < b ? a : b,
    );
    // Bound before constructing a Duration (including on web). Preserve all
    // representable history, but reject malformed/unrenderable dates locally.
    final earliest = DateTime.utc(1).difference(anchor).inDays;
    if (first < earliest) return unavailable();
    final lastPage = (-first) ~/ _pageDays;
    final page = _page.clamp(0, lastPage).toInt();
    final end = -page * _pageDays;
    final start = math.max(first, end - _pageDays + 1);
    final startDate = anchor.add(Duration(days: start));
    final endDate = anchor.add(Duration(days: end));
    final maxCount = widget.dayCounts.values.fold<int>(
      0,
      (a, b) => a > b ? a : b,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatisticsReviewCalendar(
          title: widget.title,
          dayCounts: widget.dayCounts,
          firstDayOfWeek: widget.firstDayOfWeek,
          weekdayLabels: widget.weekdayLabels,
          calendarAnchorUtc: anchor,
          windowFirstOffset: start,
          windowLastOffset: end,
          globalMaxCount: maxCount,
        ),
        Center(
          child: Text(
            '${_calendarDateLabel(startDate)} – ${_calendarDateLabel(endDate)}',
          ),
        ),
        if (maxCount == 0)
          const Center(child: Text('No reviews in this report')),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton(
              key: const ValueKey('local-review-calendar-older'),
              onPressed: start > first
                  ? () => setState(() => _page = page + 1)
                  : null,
              child: const Text('Older'),
            ),
            TextButton(
              key: const ValueKey('local-review-calendar-newer'),
              onPressed: page > 0
                  ? () => setState(() => _page = page - 1)
                  : null,
              child: const Text('Newer'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Scrollable Core data bars that preserve each source bucket and its value.
/// Preserve exact milliseconds and the report's five distinct review kinds.
enum LocalReviewKind { learning, relearning, young, mature, filtered }

int _reviewKindValue(
  GraphsResponse_ReviewCountsAndTimes_Reviews value,
  LocalReviewKind kind,
) => switch (kind) {
  LocalReviewKind.learning => value.learn,
  LocalReviewKind.relearning => value.relearn,
  LocalReviewKind.young => value.young,
  LocalReviewKind.mature => value.mature,
  LocalReviewKind.filtered => value.filtered,
};

final class LocalReviewDay {
  const LocalReviewDay(this.offset, this.counts, this.times);
  final int offset;
  final Map<LocalReviewKind, int>? counts;
  final Map<LocalReviewKind, int>? times;

  int? get totalCount => counts?.values.fold<int>(0, (sum, n) => sum + n);
  int? get totalMillis => times?.values.fold<int>(0, (sum, n) => sum + n);
}

List<LocalReviewDay> localReviewDays(
  GraphsResponse_ReviewCountsAndTimes reviews,
) {
  Map<LocalReviewKind, int>? extract(
    GraphsResponse_ReviewCountsAndTimes_Reviews? entry,
  ) {
    if (entry == null) return null;
    final fields = {
      for (final kind in LocalReviewKind.values)
        kind: _reviewKindValue(entry, kind),
    };
    // Malformed negative values are unavailable rather than false zero.
    if (fields.values.any((value) => value < 0)) return null;
    return Map.unmodifiable(fields);
  }

  final offsets = {...reviews.count.keys, ...reviews.time.keys}.toList()
    ..sort();
  return List.unmodifiable([
    for (final offset in offsets)
      LocalReviewDay(
        offset,
        extract(reviews.count[offset]),
        extract(reviews.time[offset]),
      ),
  ]);
}

/// Human-readable units with no rounding; even a subsecond answer remains
/// distinct from zero. The exact raw millisecond value is also in tooltips.
String localReviewDuration(int? millis) {
  if (millis == null || millis < 0) return '—';
  if (millis < 1000) return '$millis ms';
  final seconds = (millis ~/ 1000) % 60;
  final minutes = (millis ~/ 60000) % 60;
  final hours = millis ~/ 3600000;
  final fraction = millis % 1000;
  return [
    if (hours != 0) '$hours h',
    if (minutes != 0 || hours != 0) '$minutes min',
    '$seconds${fraction == 0 ? '' : '.${fraction.toString().padLeft(3, '0')}'} s',
  ].join(' ');
}

/// Local-only finite-range time bars. Choosing a day changes the detail
/// within this card; it never dispatches a Browser search.
final class LocalStatisticsDailyReviews extends StatefulWidget {
  const LocalStatisticsDailyReviews({
    required this.days,
    required this.timeTitle,
    required this.countTitle,
    required this.kindLabels,
    required this.dayLabel,
    required this.emptyLabel,
    required this.unavailableLabel,
    super.key,
  });

  final List<LocalReviewDay> days;
  final String timeTitle;
  final String countTitle;
  final Map<LocalReviewKind, String> kindLabels;
  final String Function(int) dayLabel;
  final String emptyLabel;
  final String unavailableLabel;

  @override
  State<LocalStatisticsDailyReviews> createState() =>
      _LocalStatisticsDailyReviewsState();
}

final class _LocalStatisticsDailyReviewsState
    extends State<LocalStatisticsDailyReviews> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    final selected = days.isEmpty
        ? null
        : days.firstWhere(
            (day) => day.offset == _selected,
            orElse: () => days.last,
          );
    final maxMillis = days.fold<int>(
      0,
      (max, day) => math.max(max, day.totalMillis ?? 0),
    );
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card(
      key: const ValueKey('local-daily-review-activity'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.timeTitle, style: textTheme.titleMedium),
            if (selected == null)
              Text(widget.emptyLabel)
            else ...[
              if (days.every((day) => day.totalMillis == null))
                Text(widget.unavailableLabel),
              const SizedBox(height: 8),
              // History is limited to the selected finite report range.
              // Horizontal scrolling preserves the actual chronological keys.
              SizedBox(
                height: 126,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  itemCount: days.length,
                  itemBuilder: (context, index) {
                    final day = days[days.length - 1 - index];
                    final millis = day.totalMillis;
                    final label = widget.dayLabel(day.offset);
                    final value = localReviewDuration(millis);
                    final tooltip =
                        '$label: $value${millis != null && millis >= 1000 ? ' ($millis ms)' : ''}';
                    return Tooltip(
                      message: tooltip,
                      child: Semantics(
                        button: true,
                        selected: day.offset == selected.offset,
                        label: '${widget.timeTitle}, $tooltip',
                        child: InkWell(
                          key: ValueKey('local-review-day-${day.offset}'),
                          onTap: () => setState(() => _selected = day.offset),
                          child: SizedBox(
                            width: 76,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (millis != null)
                                  Container(
                                    width: 22,
                                    height: maxMillis == 0
                                        ? 2
                                        : math
                                              .max(2, 86 * millis / maxMillis)
                                              .toDouble(),
                                    color: day.offset == selected.offset
                                        ? colors.primary
                                        : colors.secondary,
                                  )
                                else
                                  const Icon(Icons.help_outline, size: 16),
                                const SizedBox(height: 4),
                                SizedBox(
                                  height: 28,
                                  width: 72,
                                  child: Center(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        label,
                                        style: textTheme.labelSmall,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.dayLabel(selected.offset),
                style: textTheme.titleSmall,
              ),
              Text('${widget.countTitle}: ${selected.totalCount ?? '—'}'),
              Text(
                '${widget.timeTitle}: ${localReviewDuration(selected.totalMillis)}',
              ),
              const Divider(),
              for (final kind in LocalReviewKind.values)
                Padding(
                  key: ValueKey('local-review-kind-${kind.name}'),
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.kindLabels[kind]!,
                        style: textTheme.titleSmall,
                      ),
                      Text(
                        '${widget.countTitle}: ${selected.counts?[kind] ?? '—'}',
                      ),
                      Text(
                        '${widget.timeTitle}: ${localReviewDuration(selected.times?[kind])}',
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

final class StatisticsBarChart extends StatelessWidget {
  const StatisticsBarChart({
    required this.title,
    required this.values,
    this.searchGraph,
    this.fsrs = false,
    this.onSearch,
    super.key,
  });

  final String title;
  final List<MapEntry<String, num>> values;
  final StatisticsSearchGraph? searchGraph;
  final bool fsrs;
  final ValueChanged<String>? onSearch;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    final color = Theme.of(context).colorScheme.primary;
    final maxValue = values.fold<num>(
      0,
      (max, point) => math.max(max, point.value),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final point in values)
                    Tooltip(
                      message: '${point.key}: ${point.value}',
                      child: Semantics(
                        button: searchGraph != null && onSearch != null,
                        label: '$title, ${point.key}: ${point.value}',
                        child: InkWell(
                          onTap: searchGraph == null || onSearch == null
                              ? null
                              : () => onSearch!(
                                  statisticsGraphBucketSearch(
                                    searchGraph!,
                                    int.parse(point.key),
                                    fsrs: fsrs,
                                  ),
                                ),
                          child: SizedBox(
                            width: 30,
                            height: 132,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  width: 18,
                                  height: maxValue <= 0
                                      ? 2
                                      : math
                                            .max(2, 94 * point.value / maxValue)
                                            .toDouble(),
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(3),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  point.key,
                                  maxLines: 1,
                                  overflow: TextOverflow.clip,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
