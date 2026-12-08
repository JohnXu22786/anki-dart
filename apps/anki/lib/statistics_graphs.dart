/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show GraphPreferences_Weekday;

/// Review activity by calendar day, aligned to Core's stored week-start
/// preference instead of flattening the calendar into a bar series.
final class StatisticsReviewCalendar extends StatelessWidget {
  const StatisticsReviewCalendar({
    required this.title,
    required this.dayCounts,
    required this.firstDayOfWeek,
    required this.weekdayLabels,
    super.key,
  });

  final String title;
  final Map<int, int> dayCounts;
  final GraphPreferences_Weekday firstDayOfWeek;
  final List<String> weekdayLabels;

  @override
  Widget build(BuildContext context) {
    final firstOffset = dayCounts.isEmpty
        ? 0
        : dayCounts.keys.reduce((a, b) => a < b ? a : b);
    final lastOffset = dayCounts.keys.fold<int>(
      0,
      (latest, offset) => latest > offset ? latest : offset,
    );
    final start = DateUtils.dateOnly(DateTime.now())
        .add(Duration(days: firstOffset));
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
    final maxCount = dayCounts.values.fold<int>(0, (a, b) => a > b ? a : b);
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
                      child: Text(
                        label,
                        style: Theme.of(context).textTheme.labelSmall,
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
                return Tooltip(
                  message: '${date.year}-${date.month}-${date.day}: $count',
                  child: Semantics(
                    label: '${date.year}-${date.month}-${date.day}: $count',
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
                        child: Text(
                          '${date.day}',
                          style: Theme.of(context).textTheme.labelSmall,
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

/// Scrollable Core data bars that preserve each source bucket and its value.
final class StatisticsBarChart extends StatelessWidget {
  const StatisticsBarChart({
    required this.title,
    required this.values,
    super.key,
  });

  final String title;
  final List<MapEntry<String, num>> values;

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
                        label: '$title, ${point.key}: ${point.value}',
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
