/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

/// Formats minute-valued learning steps using Core's compact time units.
String stepsToString(List<double> steps) => steps.map(_stepToString).join(' ');

String _stepToString(double minutes) {
  final seconds = minutes * 60;
  late final String suffix;
  late final double amount;
  if (seconds % 86400 == 0) {
    suffix = 'd';
    amount = seconds / 86400;
  } else if (seconds % 3600 == 0) {
    suffix = 'h';
    amount = seconds / 3600;
  } else if (seconds % 60 == 0) {
    suffix = 'm';
    amount = seconds / 60;
  } else {
    suffix = 's';
    amount = seconds;
  }
  return '${amount.round()}$suffix';
}

/// Parses Core's space-separated learning-step syntax into minutes.
List<double> stringToSteps(String text) => text
    .split(' ')
    .map(_stringToMinutes)
    .where((minutes) => minutes != 0)
    .toList(growable: false);

double _stringToMinutes(String text) {
  final match = RegExp(r'(\d+)(.*)').firstMatch(text);
  if (match == null) return 0;
  final amount = double.tryParse(match.group(1)!);
  if (amount == null) return 0;
  final suffix = match.group(2)!;
  final secondsPerUnit = switch (suffix) {
    's' => 1.0,
    'h' => 3600.0,
    'd' => 86400.0,
    _ => 60.0,
  };
  return (amount * secondsPerUnit).clamp(0, 2147483648) / 60;
}
