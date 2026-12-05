/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

/// Formats minute-valued learning steps using Core's compact time units.
String stepsToString(List<double> steps) => steps.map(_stepToString).join(' ');

const _secondsPerUnit = [
  1.0,
  60.0,
  3600.0,
  86400.0,
  365.0 * 86400 / 12,
  365.0 * 86400,
];
const _numberEpsilon = 2.220446049250313e-16;

String _stepToString(double minutes) {
  final seconds = minutes * 60;
  var unit = _naturalWholeUnit(seconds);
  if (unit >= 4) unit = 3;
  final amount = (seconds / _secondsPerUnit[unit]).round();
  final suffix = switch (unit) {
    0 => 's',
    1 => 'm',
    2 => 'h',
    _ => 'd',
  };
  return '$amount$suffix';
}

int _naturalWholeUnit(double seconds) {
  final absSeconds = seconds.abs();
  var unit = absSeconds < 60
      ? 0
      : absSeconds < 3600
      ? 1
      : absSeconds < 86400
      ? 2
      : absSeconds < _secondsPerUnit[4]
      ? 3
      : absSeconds < _secondsPerUnit[5]
      ? 4
      : 5;

  while (unit > 0) {
    final amount = (seconds / _secondsPerUnit[unit]).round();
    if ((seconds - amount * _secondsPerUnit[unit]).abs() < _numberEpsilon) {
      return unit;
    }
    unit--;
  }
  return unit;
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
