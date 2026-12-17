/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:ui' show DartPluginRegistrant;

import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_services.dart';
import 'shared_profile_runtime.dart';

const reviewReminderDecksServiceId = 7;
const reviewReminderDeckTreeMethodId = 4;
const reviewReminderSchedulerServiceId = 13;
const reviewReminderTimingTodayMethodId = 2;

String reviewReminderGenerationKey(String profileId, int reminderId) =>
    'anki.review-reminders.$profileId.$reminderId.generation';
String reviewReminderDeliveredGenerationKey(String profileId, int reminderId) =>
    'anki.review-reminders.$profileId.$reminderId.delivered-generation';

/// Core-backed result at alarm firing. Retry means the collection was busy or
/// Core failed; native code must not post a notification for that attempt.
enum ReviewReminderFireResult { delivered, skipped, stale, retry }

bool isReviewReminderGenerationCurrent(int? current, int requested) =>
    current != null && current == requested;

bool isReviewReminderOccurrenceDelivered(
  String? stored,
  int generation,
  int occurrenceAtMillis,
) => stored == '$generation:$occurrenceAtMillis';

bool shouldSuppressForReviews({
  required bool reviewedToday,
  required bool onlyNotifyIfNoReviews,
}) => onlyNotifyIfNoReviews && reviewedToday;

bool shouldNotifyForReminder({
  required int dueTotal,
  required int threshold,
  required bool reviewedToday,
  required bool onlyNotifyIfNoReviews,
}) =>
    dueTotal >= threshold &&
    !shouldSuppressForReviews(
      reviewedToday: reviewedToday,
      onlyNotifyIfNoReviews: onlyNotifyIfNoReviews,
    );

int reminderDueTotal(decks.DeckTreeNode tree, ReviewReminderScope scope) =>
    switch (scope) {
      GlobalReminderScope() => _sumReminderDeckCounts(tree.children),
      DeckSpecificReminderScope(:final deckId) => _totalReminderDeckCounts(
        findReminderDeck(tree, deckId) ??
            (throw StateError('The reminder deck no longer exists.')),
      ),
    };

decks.DeckTreeNode? findReminderDeck(decks.DeckTreeNode node, BigInt id) {
  if (node.deckId.toInt() == id.toInt()) return node;
  for (final child in node.children) {
    final found = findReminderDeck(child, id);
    if (found != null) return found;
  }
  return null;
}

int _sumReminderDeckCounts(Iterable<decks.DeckTreeNode> nodes) =>
    nodes.fold(0, (sum, node) => sum + _totalReminderDeckCounts(node));

int _totalReminderDeckCounts(decks.DeckTreeNode node) =>
    node.newCount + node.learnCount + node.reviewCount;

bool needsForegroundReminder(ReviewReminder reminder) =>
    kIsWeb ||
    !{
      TargetPlatform.iOS,
      TargetPlatform.macOS,
    }.contains(defaultTargetPlatform) ||
    reminder.scope is DeckSpecificReminderScope ||
    reminder.cardTriggerThreshold.threshold > 0 ||
    reminder.onlyNotifyIfNoReviews;

DateTime? reminderOccurrence(DateTime now, ReviewReminderTime time) {
  final at = DateTime(now.year, now.month, now.day, time.hour, time.minute);
  return now.isBefore(at) ? null : at;
}

int previousReminderRollover(int nextSeconds) {
  final next = DateTime.fromMillisecondsSinceEpoch(nextSeconds * 1000);
  return DateTime(
    next.year,
    next.month,
    next.day - 1,
    next.hour,
    next.minute,
    next.second,
  ).millisecondsSinceEpoch;
}

Future<bool> reminderDayDelivered(
  SharedPreferencesAsync store,
  String key,
  String day,
) async => (await store.getString(key))?.split(',').contains(day) ?? false;

Future<void> recordReminderDay(
  SharedPreferencesAsync store,
  String key,
  String day,
) async {
  final prior = await store.getString(key);
  final days = {day, if (prior != null) ...prior.split(',')};
  await store.setString(key, days.take(14).join(','));
}

Future<void> checkOpenReminders(AppServices services) async {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) return;
  final runtime = services.collections;
  if (!runtime.isInitialized || services.reviewReminders == null) return;
  final profile = (await services.profiles.load()).active?.id;
  if (profile == null || !runtime.isOpenFor(profile)) return;
  final reminders = await services.reviewReminders!.load(profile);
  final store = SharedPreferencesAsync();
  final now = DateTime.now();
  for (final reminder in reminders) {
    if (!reminder.enabled || !needsForegroundReminder(reminder)) continue;
    final at = reminderOccurrence(now, reminder.time);
    if (at == null) continue;
    final id = reminder.id.value;
    final generation = int.tryParse(
      await store.getString(reviewReminderGenerationKey(profile.value, id)) ??
          '',
    );
    if (generation == null || !runtime.isOpenFor(profile)) continue;
    final day = '${at.year}-${at.month}-${at.day}';
    if (await reminderDayDelivered(
      store,
      '${reviewReminderDeliveredGenerationKey(profile.value, id)}.local-day',
      day,
    )) {
      continue;
    }
    await const ReviewReminderCoreEvaluator().evaluate(
      services,
      {
        'profileId': profile.value,
        'reminderId': id,
        'generation': generation,
        'occurrenceAtMillis': at.millisecondsSinceEpoch,
      },
      closeCollectionWhenFinished: false,
      foregroundPoll: true,
    );
  }
}

final class ReviewReminderCoreEvaluator {
  const ReviewReminderCoreEvaluator();

  Future<ReviewReminderFireResult> evaluate(
    AppServices services,
    Map<Object?, Object?> request, {
    bool closeCollectionWhenFinished = true,
    bool foregroundPoll = false,
  }) async {
    final profileId = request['profileId'];
    final reminderId = request['reminderId'];
    final generation = request['generation'];
    final occurrenceAtMillis = request['occurrenceAtMillis'];
    if (profileId is! String ||
        reminderId is! int ||
        generation is! int ||
        occurrenceAtMillis is! int) {
      return ReviewReminderFireResult.stale;
    }

    final store = SharedPreferencesKeyValueStore(SharedPreferencesAsync());
    final currentGeneration = int.tryParse(
      await store.read(reviewReminderGenerationKey(profileId, reminderId)) ??
          '',
    );
    if (!isReviewReminderGenerationCurrent(currentGeneration, generation)) {
      return ReviewReminderFireResult.stale;
    }

    final snapshot = await services.profiles.load();
    final active = snapshot.active;
    if (active == null ||
        active.id.value != profileId ||
        !snapshot.items.any((item) => item.id.value == profileId)) {
      return ReviewReminderFireResult.stale;
    }
    final reminders = await services.reviewReminders!.load(active.id);
    ReviewReminder? reminder;
    for (final candidate in reminders) {
      if (candidate.id.value == reminderId) {
        reminder = candidate;
        break;
      }
    }
    if (reminder == null ||
        !reminder.enabled ||
        reminder.profileID != profileId) {
      return ReviewReminderFireResult.stale;
    }
    if (foregroundPoll &&
        (!needsForegroundReminder(reminder) ||
            reminderOccurrence(
                  DateTime.now(),
                  reminder.time,
                )?.millisecondsSinceEpoch !=
                occurrenceAtMillis)) {
      return ReviewReminderFireResult.stale;
    }
    final deliveredOccurrence =
        await store.read(
          reviewReminderDeliveredGenerationKey(profileId, reminderId),
        ) ??
        '';
    if (isReviewReminderOccurrenceDelivered(
      deliveredOccurrence,
      generation,
      occurrenceAtMillis,
    )) {
      return ReviewReminderFireResult.skipped;
    }

    if (!await services.reviewReminders!.notificationsEnabled()) {
      return ReviewReminderFireResult.skipped;
    }

    try {
      final sqlite = services.collections.storage;
      if (closeCollectionWhenFinished) {
        await services.collections.openCore(active.id);
      } else if (!services.collections.isOpenFor(active.id)) {
        return ReviewReminderFireResult.retry;
      }
      final now = DateTime.now();
      final treeBytes = sqlite != null
          ? null
          : await services.collections.runCoreServiceMethod(
              reviewReminderDecksServiceId,
              reviewReminderDeckTreeMethodId,
              decks.DeckTreeRequest(
                now: Int64(now.millisecondsSinceEpoch ~/ 1000),
              ).writeToBuffer(),
            );
      final tree = treeBytes == null
          ? await sqlite!.deckTreeForNow(now: now)
          : decks.DeckTreeNode.fromBuffer(treeBytes);
      if (reminder.scope case final DeckSpecificReminderScope scope) {
        if (findReminderDeck(tree, scope.deckId) == null) {
          return ReviewReminderFireResult.skipped;
        }
      }

      var reviewedToday = false;
      if (reminder.onlyNotifyIfNoReviews) {
        if (sqlite != null) {
          final cutoff = previousReminderRollover(
            sqlite.timingTodayForNow(now: now).nextDayAt,
          );
          final clause = reminder.scope is DeckSpecificReminderScope
              ? ' AND cards.did = ${(reminder.scope as DeckSpecificReminderScope).deckId}'
              : '';
          reviewedToday = await sqlite.queryExists(
            'SELECT 1 FROM cards JOIN revlog ON revlog.cid=cards.id WHERE revlog.id > $cutoff$clause LIMIT 1',
          );
        } else {
          final timingBytes = await services.collections.runCoreServiceMethod(
            reviewReminderSchedulerServiceId,
            reviewReminderTimingTodayMethodId,
            generic.Empty().writeToBuffer(),
          );
          final timing = scheduler.SchedTimingTodayResponse.fromBuffer(
            timingBytes,
          );
          final cutoffMs = previousReminderRollover(timing.nextDayAt.toInt());
          reviewedToday = await _reviewedSince(
            services,
            cutoffMs,
            reminder.scope,
          );
        }
      }
      final due = reminderDueTotal(tree, reminder.scope);
      if (!shouldNotifyForReminder(
        dueTotal: due,
        threshold: reminder.cardTriggerThreshold.threshold,
        reviewedToday: reviewedToday,
        onlyNotifyIfNoReviews: reminder.onlyNotifyIfNoReviews,
      )) {
        return ReviewReminderFireResult.skipped;
      }

      // Revalidate saved configuration and active profile immediately before
      // the OS notification call; a callback queued before an edit or profile
      // switch must not escape this check.
      final finalGeneration = int.tryParse(
        await store.read(reviewReminderGenerationKey(profileId, reminderId)) ??
            '',
      );
      final finalProfile = await services.profiles.load();
      if (!isReviewReminderGenerationCurrent(finalGeneration, generation) ||
          finalProfile.active?.id.value != profileId) {
        return ReviewReminderFireResult.stale;
      }
      final currentReminders = await services.reviewReminders!.load(active.id);
      if (!currentReminders.any((candidate) => candidate == reminder)) {
        return ReviewReminderFireResult.stale;
      }
      if (!await services.reviewReminders!.notificationsEnabled()) {
        return ReviewReminderFireResult.skipped;
      }
      if (int.tryParse(
            await store.read(
                  reviewReminderDeliveredGenerationKey(profileId, reminderId),
                ) ??
                '',
          ) ==
          generation) {
        return ReviewReminderFireResult.skipped;
      }
      final delivered = await services.reviewReminders!.showEvaluated(
        profileId: profileId,
        reminder: reminder,
        generation: generation,
        occurrenceAtMillis: occurrenceAtMillis,
      );
      return delivered
          ? ReviewReminderFireResult.delivered
          : ReviewReminderFireResult.skipped;
    } on Object {
      return ReviewReminderFireResult.retry;
    } finally {
      if (closeCollectionWhenFinished) {
        try {
          await services.collections.close();
        } on Object {
          // A close failure is surfaced on the next Core open attempt. The
          // current alarm was not falsely reported as delivered.
        }
      }
    }
  }

  static Future<bool> _reviewedSince(
    AppServices services,
    int cutoffMs,
    ReviewReminderScope scope,
  ) async {
    final deckClause = switch (scope) {
      DeckSpecificReminderScope(:final deckId) =>
        ' AND cards.did = ${deckId.toInt()}',
      GlobalReminderScope() => '',
    };
    final sql =
        '''SELECT EXISTS(SELECT 1 FROM cards JOIN revlog ON revlog.cid = cards.id WHERE revlog.id > ?$deckClause)''';
    final bytes = await services.collections.runCoreDbCommand(
      Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'kind': 'query',
            'sql': sql,
            'args': [cutoffMs],
            'first_row_only': false,
          }),
        ),
      ),
    );
    final rows = jsonDecode(utf8.decode(bytes)) as List<Object?>;
    if (rows.isEmpty ||
        rows.first is! List<Object?> ||
        (rows.first as List<Object?>).isEmpty) {
      throw const FormatException(
        'Core review-history query returned no result.',
      );
    }
    final value = (rows.first as List<Object?>).first;
    return value == 1 || value == true;
  }
}

/// Headless Android Dart entrypoint called only by the custom alarm receiver.
@pragma('vm:entry-point')
Future<void> reviewReminderBackgroundMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  DartPluginRegistrant.ensureInitialized();
  final services = await createDefaultAppServices();
  final channel = const MethodChannel('net.anki/review_reminders_background');
  channel.setMethodCallHandler((call) async {
    if (call.method != 'evaluate') return 'stale';
    final data = Map<Object?, Object?>.from(call.arguments as Map);
    try {
      final result = await const ReviewReminderCoreEvaluator().evaluate(
        services,
        data,
        closeCollectionWhenFinished: true,
      );
      return result.name;
    } on Object {
      return ReviewReminderFireResult.retry.name;
    }
  });
  await channel.invokeMethod<void>('ready');
}
