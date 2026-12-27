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
import 'core_collection_services.dart';
import 'shared_profile_runtime.dart';
import 'review_reminder_service.dart';

const reviewReminderDecksServiceId = 7;
const reviewReminderDeckTreeMethodId = 4;
const reviewReminderSchedulerServiceId = 13;
const reviewReminderTimingTodayMethodId =
    CoreCollectionServices.backendSchedulerTimingTodayMethodId;

String reviewReminderGenerationKey(String profileId, int reminderId) =>
    'anki.review-reminders.$profileId.$reminderId.generation';
String reviewReminderDeliveredGenerationKey(String profileId, int reminderId) =>
    'anki.review-reminders.$profileId.$reminderId.delivered-generation';

/// Core-backed result at alarm firing. Retry means the collection was busy or
/// Core failed; native code must not post a notification for that attempt.
enum ReviewReminderFireResult {
  delivered,
  skipped,
  stale,
  retry,
  reconcilePending,
  profileUnavailable,
  notDue,
}

ReviewReminderFireResult _snoozeOutcome(ReminderSnoozeResult result) =>
    switch (result) {
      ReminderSnoozeResult.delivered => ReviewReminderFireResult.delivered,
      ReminderSnoozeResult.skipped => ReviewReminderFireResult.skipped,
      ReminderSnoozeResult.stale => ReviewReminderFireResult.stale,
      ReminderSnoozeResult.reconcilePending =>
        ReviewReminderFireResult.reconcilePending,
      ReminderSnoozeResult.profileUnavailable =>
        ReviewReminderFireResult.profileUnavailable,
      ReminderSnoozeResult.notDue => ReviewReminderFireResult.notDue,
      ReminderSnoozeResult.current ||
      ReminderSnoozeResult.retry => ReviewReminderFireResult.retry,
    };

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
    final hasSnooze = ReviewReminderSnoozeRequest.hasFields(request);
    final snooze = hasSnooze
        ? ReviewReminderSnoozeRequest.parse(request)
        : null;
    if (hasSnooze && (snooze == null || foregroundPoll)) {
      return ReviewReminderFireResult.stale;
    }
    final admissionRuntime = services.collections;
    final admissionLifecycle = admissionRuntime.pendingCollectionLifecycle;
    final admissionOwner = admissionRuntime.coreOwnsCollection
        ? admissionRuntime.coreBackend
        : admissionRuntime.storage;
    final admissionEpoch = admissionRuntime.sqliteViewEpoch;
    final admissionCoreEpoch = admissionRuntime.coreAdvisoryEpoch;
    final admissionCoreReady = admissionRuntime.coreAdvisoryReady;
    bool liveSnoozeAdmissionCurrent() =>
        snooze == null ||
        closeCollectionWhenFinished ||
        (admissionOwner != null &&
            identical(
              admissionRuntime.pendingCollectionLifecycle,
              admissionLifecycle,
            ) &&
            (admissionRuntime.coreOwnsCollection
                ? admissionCoreReady &&
                      admissionRuntime.coreAdvisoryReady &&
                      identical(admissionRuntime.coreBackend, admissionOwner) &&
                      identical(
                        admissionRuntime.coreAdvisoryEpoch,
                        admissionCoreEpoch,
                      )
                : identical(admissionRuntime.storage, admissionOwner) &&
                      admissionRuntime.sqliteViewReady &&
                      !admissionRuntime.sqliteViewTransitionPending &&
                      identical(
                        admissionRuntime.sqliteViewEpoch,
                        admissionEpoch,
                      )));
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
    if (currentGeneration == null ||
        (snooze == null &&
            !isReviewReminderGenerationCurrent(
              currentGeneration,
              generation,
            ))) {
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
    if (snooze != null) {
      final admission = await services.reviewReminders!.validateSnoozed(
        snooze,
        reminder,
        currentGeneration,
      );
      if (admission != ReminderSnoozeResult.current) {
        return _snoozeOutcome(admission);
      }
      if (!liveSnoozeAdmissionCurrent()) return ReviewReminderFireResult.retry;
    } else {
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
    }

    final evaluatedReminder = reminder;
    Future<ReviewReminderFireResult> skipAfterSnoozeAdmission({
      bool Function()? ownerCurrent,
    }) async {
      final requested = snooze;
      if (requested == null) return ReviewReminderFireResult.skipped;
      if (!liveSnoozeAdmissionCurrent() || ownerCurrent?.call() == false) {
        return ReviewReminderFireResult.retry;
      }
      final latestGeneration = int.tryParse(
        await store.read(reviewReminderGenerationKey(profileId, reminderId)) ??
            '',
      );
      final latestProfile = await services.profiles.load();
      if (latestGeneration == null || latestProfile.active?.id != active.id) {
        return ReviewReminderFireResult.stale;
      }
      final latestRules = await services.reviewReminders!.load(active.id);
      if (!latestRules.any((candidate) => candidate == evaluatedReminder)) {
        return ReviewReminderFireResult.stale;
      }
      final admission = await services.reviewReminders!.validateSnoozed(
        requested,
        evaluatedReminder,
        latestGeneration,
      );
      if (!liveSnoozeAdmissionCurrent() || ownerCurrent?.call() == false) {
        return ReviewReminderFireResult.retry;
      }
      return admission == ReminderSnoozeResult.current
          ? ReviewReminderFireResult.skipped
          : _snoozeOutcome(admission);
    }

    if (!await services.reviewReminders!.notificationsEnabled()) {
      return snooze == null
          ? ReviewReminderFireResult.skipped
          : await skipAfterSnoozeAdmission();
    }

    try {
      final sqlite = services.collections.storage;
      if (closeCollectionWhenFinished) {
        await services.collections.openCore(active.id);
      } else if (!services.collections.isOpenFor(active.id)) {
        return ReviewReminderFireResult.retry;
      }
      final runtime = services.collections;
      final owner = runtime.coreOwnsCollection
          ? runtime.coreBackend
          : runtime.storage;
      final lifecycle = runtime.pendingCollectionLifecycle;
      final sqliteEpoch = runtime.sqliteViewEpoch;
      final coreEpoch = runtime.coreAdvisoryEpoch;
      final coreReady = runtime.coreAdvisoryReady;
      bool snoozeOwnerCurrent() =>
          snooze == null ||
          (liveSnoozeAdmissionCurrent() &&
              owner != null &&
              runtime.isOpenFor(active.id) &&
              identical(runtime.pendingCollectionLifecycle, lifecycle) &&
              (runtime.coreOwnsCollection
                  ? coreReady &&
                        runtime.coreAdvisoryReady &&
                        identical(runtime.coreBackend, owner) &&
                        identical(runtime.coreAdvisoryEpoch, coreEpoch)
                  : identical(runtime.storage, owner) &&
                        runtime.sqliteViewReady &&
                        !runtime.sqliteViewTransitionPending &&
                        identical(runtime.sqliteViewEpoch, sqliteEpoch)));
      if (!snoozeOwnerCurrent()) return ReviewReminderFireResult.retry;
      // Recheck the exact admission *inside* the actual Core queue as well
      // as after its response. A replacement may be requested while a
      // previously admitted read still waits for the lease.
      Future<Uint8List> coreService(
        int service,
        int method,
        Uint8List request,
      ) {
        if (snooze == null) {
          return runtime.runCoreServiceMethod(service, method, request);
        }
        if (!snoozeOwnerCurrent()) {
          throw StateError('Stale reminder collection');
        }
        return runtime.withCoreCollection((backend, _) async {
          if (!snoozeOwnerCurrent() || !identical(backend, owner)) {
            throw StateError('Stale reminder collection');
          }
          final result = await backend.runServiceMethod(
            service,
            method,
            request,
          );
          if (!snoozeOwnerCurrent()) {
            throw StateError('Stale reminder collection');
          }
          return result;
        }, exclusive: true);
      }

      Future<Uint8List> coreDb(Uint8List request) {
        if (snooze == null) return runtime.runCoreDbCommand(request);
        if (!snoozeOwnerCurrent()) {
          throw StateError('Stale reminder collection');
        }
        return runtime.withCoreCollection((backend, _) async {
          if (!snoozeOwnerCurrent() || !identical(backend, owner)) {
            throw StateError('Stale reminder collection');
          }
          final result = await backend.runDbCommand(request);
          if (!snoozeOwnerCurrent()) {
            throw StateError('Stale reminder collection');
          }
          return result;
        }, exclusive: true);
      }

      final now = DateTime.now();
      final treeBytes = sqlite != null
          ? null
          : await coreService(
              reviewReminderDecksServiceId,
              reviewReminderDeckTreeMethodId,
              decks.DeckTreeRequest(
                now: Int64(now.millisecondsSinceEpoch ~/ 1000),
              ).writeToBuffer(),
            );
      final tree = treeBytes == null
          ? await sqlite!.deckTreeForNow(now: now)
          : decks.DeckTreeNode.fromBuffer(treeBytes);
      if (!snoozeOwnerCurrent()) return ReviewReminderFireResult.retry;
      if (reminder.scope case final DeckSpecificReminderScope scope) {
        if (findReminderDeck(tree, scope.deckId) == null) {
          return snooze == null
              ? ReviewReminderFireResult.skipped
              : await skipAfterSnoozeAdmission(
                  ownerCurrent: snoozeOwnerCurrent,
                );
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
          final timingBytes = await coreService(
            reviewReminderSchedulerServiceId,
            reviewReminderTimingTodayMethodId,
            generic.Empty().writeToBuffer(),
          );
          final timing = scheduler.SchedTimingTodayResponse.fromBuffer(
            timingBytes,
          );
          final cutoffMs = previousReminderRollover(timing.nextDayAt.toInt());
          if (!snoozeOwnerCurrent()) return ReviewReminderFireResult.retry;
          reviewedToday = await _reviewedSince(
            coreDb,
            cutoffMs,
            reminder.scope,
          );
        }
      }
      if (!snoozeOwnerCurrent()) return ReviewReminderFireResult.retry;
      final due = reminderDueTotal(tree, reminder.scope);
      if (!shouldNotifyForReminder(
        dueTotal: due,
        threshold: reminder.cardTriggerThreshold.threshold,
        reviewedToday: reviewedToday,
        onlyNotifyIfNoReviews: reminder.onlyNotifyIfNoReviews,
      )) {
        return snooze == null
            ? ReviewReminderFireResult.skipped
            : await skipAfterSnoozeAdmission(ownerCurrent: snoozeOwnerCurrent);
      }

      // Revalidate saved configuration and active profile immediately before
      // the OS notification call; a callback queued before an edit or profile
      // switch must not escape this check.
      final finalGeneration = int.tryParse(
        await store.read(reviewReminderGenerationKey(profileId, reminderId)) ??
            '',
      );
      final finalProfile = await services.profiles.load();
      if (finalGeneration == null ||
          (snooze == null &&
              !isReviewReminderGenerationCurrent(
                finalGeneration,
                generation,
              )) ||
          finalProfile.active?.id.value != profileId) {
        return ReviewReminderFireResult.stale;
      }
      final currentReminders = await services.reviewReminders!.load(active.id);
      if (!currentReminders.any((candidate) => candidate == reminder)) {
        return ReviewReminderFireResult.stale;
      }
      if (!await services.reviewReminders!.notificationsEnabled()) {
        return snooze == null
            ? ReviewReminderFireResult.skipped
            : await skipAfterSnoozeAdmission(ownerCurrent: snoozeOwnerCurrent);
      }
      if (snooze != null) {
        if (!snoozeOwnerCurrent()) return ReviewReminderFireResult.retry;
        final admission = await services.reviewReminders!.validateSnoozed(
          snooze,
          reminder,
          finalGeneration,
        );
        if (admission != ReminderSnoozeResult.current) {
          return _snoozeOutcome(admission);
        }
        final beforePostProfile = await services.profiles.load();
        final beforePostRules = await services.reviewReminders!.load(active.id);
        final beforePostGeneration = int.tryParse(
          await store.read(
                reviewReminderGenerationKey(profileId, reminderId),
              ) ??
              '',
        );
        if (beforePostProfile.active?.id != active.id ||
            !beforePostRules.any((candidate) => candidate == reminder) ||
            beforePostGeneration == null) {
          return ReviewReminderFireResult.stale;
        }
        if (!snoozeOwnerCurrent()) return ReviewReminderFireResult.retry;
        final delivered = await services.reviewReminders!.showSnoozedEvaluated(
          snooze,
          reminder,
          beforePostGeneration,
          ownerCurrent: snoozeOwnerCurrent,
        );
        return _snoozeOutcome(delivered);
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
    Future<Uint8List> Function(Uint8List) runDbCommand,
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
    final bytes = await runDbCommand(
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
