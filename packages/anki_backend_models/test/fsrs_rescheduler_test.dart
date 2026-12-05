// SPDX-License-Identifier: AGPL-3.0-or-later
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:fixnum/fixnum.dart';
import 'package:test/test.dart';

void main() {
  group('FsrsRescheduler', () {
    test('skips entirely overdue windows and clamps the lower bound to today',
        () {
      final config = Int64(1);
      final scheduler = _scheduler(config);

      expect(
        scheduler.findInterval(
          interval: 5,
          minimumInterval: 1,
          maximumInterval: 20,
          daysElapsed: 10,
          deckConfigId: config,
          fuzzSeed: BigInt.zero,
        ),
        isNull,
      );
      expect(
        scheduler.findInterval(
          interval: 5,
          minimumInterval: 1,
          maximumInterval: 20,
          daysElapsed: 5,
          deckConfigId: config,
          fuzzSeed: BigInt.zero,
        ),
        6,
      );
    });

    test("uses future due buckets and today's backlog plus reviews", () {
      final config = Int64(1);
      final scheduler = _scheduler(
        config,
        today: 10,
        dueCounts: {
          config: {10: 30, 11: 1, 12: 100},
        },
        dueToday: {config: 30},
        reviewedToday: {config: 20},
      );

      final result = scheduler.findInterval(
        interval: 10,
        minimumInterval: 10,
        maximumInterval: 12,
        daysElapsed: 10,
        deckConfigId: config,
        fuzzSeed: BigInt.zero,
      );

      // The interval-10 candidate uses 30 backlog + 20 reviewed; interval 11
      // uses due day 11, and interval 12 uses due day 12.
      expect(result, 11);
      expect(
        scheduler.findInterval(
          interval: 10,
          minimumInterval: 10,
          maximumInterval: 12,
          daysElapsed: 10,
          deckConfigId: config,
          fuzzSeed: BigInt.zero,
        ),
        result,
      );
    });

    test('incrementally moves counts and updates subsequent decisions', () {
      final config = Int64(1);
      final scheduler = _scheduler(
        config,
        today: 10,
        dueCounts: {
          config: {10: 1, 11: 1, 12: 1},
        },
        dueToday: {config: 1},
      );

      final before = scheduler.findInterval(
        interval: 10,
        minimumInterval: 10,
        maximumInterval: 12,
        daysElapsed: 10,
        deckConfigId: config,
        fuzzSeed: BigInt.zero,
      );

      scheduler.updateDueCountPerDay(
        dueBefore: 10,
        dueAfter: 12,
        deckConfigId: config,
      );

      expect(scheduler.dueCountPerDayByPreset[config], {10: 0, 11: 1, 12: 2});
      expect(scheduler.dueTodayByPreset[config], 0);
      expect(
        scheduler.findInterval(
          interval: 10,
          minimumInterval: 10,
          maximumInterval: 12,
          daysElapsed: 10,
          deckConfigId: config,
          fuzzSeed: BigInt.zero,
        ),
        isNot(before),
      );

      scheduler.updateDueCountPerDay(
        dueBefore: 12,
        dueAfter: 10,
        deckConfigId: config,
      );
      expect(scheduler.dueTodayByPreset[config], 1);
      expect(scheduler.dueCountPerDayByPreset[config]![10], 1);
      expect(scheduler.dueCountPerDayByPreset[config]![12], 1);
    });

    test(
        'applies easy-day modifiers and handles absent configs and safe copies',
        () {
      final config = Int64(1);
      final normal = List<EasyDay>.filled(7, EasyDay.normal);
      final reduced = List<EasyDay>.of(normal)
        ..[intervalToWeekday(4, Int64(0))] = EasyDay.minimum;
      final scheduler = _scheduler(
        config,
        dueCounts: {
          config: {4: 10, 5: 10, 6: 10},
        },
        easyDays: {config: reduced},
      );

      expect(
        scheduler.findInterval(
          interval: 5,
          minimumInterval: 1,
          maximumInterval: 20,
          daysElapsed: 1,
          deckConfigId: config,
          fuzzSeed: BigInt.zero,
        ),
        6,
      );
      expect(
        scheduler.findInterval(
          interval: 5,
          minimumInterval: 1,
          maximumInterval: 20,
          daysElapsed: 1,
          deckConfigId: Int64(99),
          fuzzSeed: BigInt.zero,
        ),
        isNull,
      );
      expect(
        scheduler.findInterval(
          interval: 5,
          minimumInterval: 1,
          maximumInterval: 20,
          daysElapsed: 1,
          deckConfigId: config,
        ),
        isNull,
      );
      expect(parseEasyDaysPercentages(const []), everyElement(EasyDay.normal));
      expect(
        () => _scheduler(config, easyDays: {
          config: const [EasyDay.normal]
        }),
        throwsArgumentError,
      );
      expect(
        () => scheduler.findInterval(
          interval: 5,
          minimumInterval: -1,
          maximumInterval: 20,
          daysElapsed: 1,
          deckConfigId: config,
          fuzzSeed: BigInt.zero,
        ),
        throwsArgumentError,
      );

      final suppliedCounts = <int, int>{4: 1};
      final copyChecked = _scheduler(
        config,
        dueCounts: {config: suppliedCounts},
        easyDays: {config: normal},
      );
      suppliedCounts[4] = 99;
      expect(copyChecked.dueCountPerDayByPreset[config]![4], 1);
      expect(
        () => copyChecked.dueCountPerDayByPreset[config]![4] = 2,
        throwsUnsupportedError,
      );
    });
  });
}

FsrsRescheduler _scheduler(
  DeckConfigId config, {
  int today = 1,
  Map<DeckConfigId, Map<int, int>> dueCounts = const {},
  Map<DeckConfigId, int> dueToday = const {},
  Map<DeckConfigId, int> reviewedToday = const {},
  Map<DeckConfigId, List<EasyDay>>? easyDays,
}) =>
    FsrsRescheduler(
      today: today,
      nextDayAt: Int64(0),
      dueCountPerDayByPreset: dueCounts,
      dueTodayByPreset: dueToday,
      reviewedTodayByPreset: reviewedToday,
      easyDaysPercentagesByPreset:
          easyDays ?? {config: List.filled(7, EasyDay.normal)},
    );
