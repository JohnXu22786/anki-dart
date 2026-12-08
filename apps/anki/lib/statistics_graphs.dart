/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:math' as math;

import 'package:flutter/material.dart';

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
