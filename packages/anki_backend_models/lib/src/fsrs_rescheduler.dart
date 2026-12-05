// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:collection';

import 'deck_config.dart';
import 'easy_day_load.dart';
import 'ids.dart';
import 'interval_load_weight.dart';
import 'interval_to_weekday.dart';
import 'review_state.dart' show constrainedFuzzBounds;
import 'weighted_interval_selection.dart';

const _maxU32 = 0xffffffff;
const _maxI32 = 0x7fffffff;
const _minI32 = -0x80000000;
const _maxSafeInt = 0x20000000000000;

/// Pure, incrementally updatable inputs for Core's FSRS rescheduler.
///
/// Timing, due counts, reviewed-today counts, and parsed easy-day settings are
/// supplied by the caller. Constructor inputs are copied; exposed count maps
/// are immutable snapshots.
final class FsrsRescheduler {
  FsrsRescheduler({
    required this.today,
    required this.nextDayAt,
    required Map<DeckConfigId, Map<int, int>> dueCountPerDayByPreset,
    required Map<DeckConfigId, int> dueTodayByPreset,
    required Map<DeckConfigId, int> reviewedTodayByPreset,
    required Map<DeckConfigId, List<EasyDay>> easyDaysPercentagesByPreset,
  })  : _dueCountPerDayByPreset = _copyDueCounts(dueCountPerDayByPreset),
        _dueTodayByPreset = _copyCounts(dueTodayByPreset, 'dueTodayByPreset'),
        _reviewedTodayByPreset =
            _copyCounts(reviewedTodayByPreset, 'reviewedTodayByPreset'),
        _easyDaysPercentagesByPreset = _copyEasyDays(
          easyDaysPercentagesByPreset,
        ) {
    _checkI32(today, 'today');
  }

  /// Collection day index corresponding to [nextDayAt].
  final int today;

  /// Absolute scheduler day boundary in Unix seconds.
  final TimestampSecs nextDayAt;

  final Map<DeckConfigId, Map<int, int>> _dueCountPerDayByPreset;
  final Map<DeckConfigId, int> _dueTodayByPreset;
  final Map<DeckConfigId, int> _reviewedTodayByPreset;
  final Map<DeckConfigId, List<EasyDay>> _easyDaysPercentagesByPreset;

  /// An immutable deep snapshot of the current per-config due-day counts.
  Map<DeckConfigId, Map<int, int>> get dueCountPerDayByPreset =>
      UnmodifiableMapView({
        for (final entry in _dueCountPerDayByPreset.entries)
          entry.key: Map<int, int>.unmodifiable(entry.value),
      });

  /// An immutable snapshot of current due-today backlog counts.
  Map<DeckConfigId, int> get dueTodayByPreset =>
      Map.unmodifiable(_dueTodayByPreset);

  /// Moves one card between due-day buckets, matching Core's incremental
  /// `update_due_cnt_per_day()` behavior.
  void updateDueCountPerDay({
    required int dueBefore,
    required int dueAfter,
    required DeckConfigId deckConfigId,
  }) {
    _checkI32(dueBefore, 'dueBefore');
    _checkI32(dueAfter, 'dueAfter');
    final counts = _dueCountPerDayByPreset[deckConfigId];
    if (counts != null) {
      final priorCount = counts[dueBefore];
      if (priorCount != null) {
        if (priorCount == 0) {
          throw StateError('cannot decrement an empty due-count bucket');
        }
        counts[dueBefore] = priorCount - 1;
      }
      counts[dueAfter] = _addCount(counts[dueAfter] ?? 0, 1, 'due count');
    }

    if (dueBefore <= today && dueAfter > today) {
      final dueToday = _dueTodayByPreset[deckConfigId];
      if (dueToday != null) {
        if (dueToday == 0) {
          throw StateError('cannot decrement an empty due-today count');
        }
        _dueTodayByPreset[deckConfigId] = dueToday - 1;
      }
    }
    if (dueBefore > today && dueAfter <= today) {
      _dueTodayByPreset[deckConfigId] =
          _addCount(_dueTodayByPreset[deckConfigId] ?? 0, 1, 'due-today count');
    }
  }

  /// Selects a load-aware interval with Core's constrained fuzz window.
  ///
  /// Returns `null` for an entirely overdue fuzz window, an absent config, or
  /// when [fuzzSeed] is null or yields no valid weighted selection.
  int? findInterval({
    required double interval,
    required int minimumInterval,
    required int maximumInterval,
    required int daysElapsed,
    required DeckConfigId deckConfigId,
    BigInt? fuzzSeed,
  }) {
    _checkU32(minimumInterval, 'minimumInterval');
    _checkU32(maximumInterval, 'maximumInterval');
    _checkU32(daysElapsed, 'daysElapsed');
    if (minimumInterval > maximumInterval) {
      throw ArgumentError.value(
        minimumInterval,
        'minimumInterval',
        'must not exceed maximumInterval',
      );
    }

    final (beforeDays, afterDays) = constrainedFuzzBounds(
      interval,
      minimumInterval,
      maximumInterval,
    );
    if (afterDays < daysElapsed) return null;
    final firstDay = beforeDays > daysElapsed ? beforeDays : daysElapsed;
    final possibleIntervals = [
      for (var day = firstDay; day <= afterDays; day++) day,
    ];
    final dueCounts = _dueCountPerDayByPreset[deckConfigId];
    final dueToday = _dueTodayByPreset[deckConfigId] ?? 0;
    final reviewedToday = _reviewedTodayByPreset[deckConfigId] ?? 0;
    final todayLoad = _addCount(dueToday, reviewedToday, 'today review count');
    final dayStart =
        nextDayAt - TimestampSecs(daysElapsed) * TimestampSecs(86400);
    final reviewCounts = <int>[];
    final weekdays = <int>[];
    for (final targetInterval in possibleIntervals) {
      if (targetInterval <= daysElapsed) {
        reviewCounts.add(todayLoad);
      } else {
        final dueDate = _wrapI32(
          today + _wrapI32(targetInterval) - _wrapI32(daysElapsed),
        );
        reviewCounts.add(dueCounts?[dueDate] ?? 0);
      }
      weekdays.add(
        intervalToWeekday(targetInterval, dayStart),
      );
    }

    final easyDays = _easyDaysPercentagesByPreset[deckConfigId];
    if (easyDays == null) return null;
    final modifiers = calculateEasyDaysModifiers(
      easyDays,
      weekdays,
      reviewCounts,
    );
    return selectWeightedInterval(
      [
        for (var index = 0; index < possibleIntervals.length; index++)
          IntervalLoadCandidate(
            targetInterval: possibleIntervals[index],
            reviewCount: reviewCounts[index],
            easyDaysModifier: modifiers[index],
          ),
      ],
      fuzzSeed,
    );
  }
}

Map<DeckConfigId, Map<int, int>> _copyDueCounts(
  Map<DeckConfigId, Map<int, int>> source,
) =>
    {
      for (final entry in source.entries)
        entry.key: {
          for (final count in entry.value.entries)
            _checkedI32Key(count.key): _checkedCount(count.value, 'due count'),
        },
    };

Map<DeckConfigId, int> _copyCounts(
  Map<DeckConfigId, int> source,
  String name,
) =>
    {
      for (final entry in source.entries)
        entry.key: _checkedCount(entry.value, name),
    };

Map<DeckConfigId, List<EasyDay>> _copyEasyDays(
  Map<DeckConfigId, List<EasyDay>> source,
) {
  final result = <DeckConfigId, List<EasyDay>>{};
  for (final entry in source.entries) {
    if (entry.value.length != 7) {
      throw ArgumentError.value(
        entry.value.length,
        'easyDaysPercentagesByPreset[${entry.key}] length',
        'expected exactly 7 weekdays',
      );
    }
    result[entry.key] = List<EasyDay>.unmodifiable(entry.value);
  }
  return result;
}

int _checkedI32Key(int value) {
  _checkI32(value, 'due date');
  return value;
}

int _checkedCount(int value, String name) {
  if (value < 0 || value > _maxSafeInt) {
    throw ArgumentError.value(
      value,
      name,
      'must be a nonnegative integer no greater than 2^53',
    );
  }
  return value;
}

int _addCount(int left, int right, String name) =>
    _checkedCount(left + right, name);

void _checkI32(int value, String name) {
  if (value < _minI32 || value > _maxI32) {
    throw ArgumentError.value(value, name, 'must fit in a Core i32');
  }
}

void _checkU32(int value, String name) {
  if (value < 0 || value > _maxU32) {
    throw ArgumentError.value(value, name, 'must fit in a Core u32');
  }
}

int _wrapI32(int value) => value.toSigned(32);
