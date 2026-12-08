/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart';
import 'package:flutter/foundation.dart' show PlatformDispatcher;

import 'review_reminder_localizations.dart';
import 'shared_profile_runtime.dart';

enum ReminderPermission { granted, denied, unsupported }

final class ReminderPersistenceException implements Exception {
  const ReminderPersistenceException(this.cause);
  final Object cause;
  @override
  String toString() => 'Could not persist review reminder: $cause';
}

final class ReminderSchedulingException implements Exception {
  const ReminderSchedulingException(this.cause);
  final Object cause;
  @override
  String toString() => 'Could not update review reminder notification: $cause';
}

/// Narrow host boundary for permission prompts and operating-system alarms.
abstract interface class ReviewReminderNotifications {
  String get availabilityMessage;
  Future<ReminderPermission> requestPermission();
  Future<void> schedule(String profileId, ReviewReminder reminder);
  Future<void> cancel(String profileId, ReviewReminderId id);
  Future<bool> notificationsEnabled();
  Future<bool> showEvaluated({
    required String profileId,
    required ReviewReminder reminder,
    required int generation,
    required int occurrenceAtMillis,
  });
}

/// Honest default until a target has a native notification implementation.
final class UnavailableReviewReminderNotifications
    implements ReviewReminderNotifications {
  const UnavailableReviewReminderNotifications();

  @override
  String get availabilityMessage =>
      reviewReminderLocalizationsFor(PlatformDispatcher.instance.locale)
          .reviewReminderNotificationUnavailable;

  @override
  Future<ReminderPermission> requestPermission() async =>
      ReminderPermission.unsupported;

  @override
  Future<void> schedule(String profileId, ReviewReminder reminder) =>
      Future.error(
        UnsupportedError(
          reviewReminderLocalizationsFor(PlatformDispatcher.instance.locale)
              .reviewReminderSchedulingUnavailable,
        ),
      );

  @override
  Future<void> cancel(String profileId, ReviewReminderId id) async {}

  @override
  Future<bool> notificationsEnabled() async => false;

  @override
  Future<bool> showEvaluated({
    required String profileId,
    required ReviewReminder reminder,
    required int generation,
    required int occurrenceAtMillis,
  }) => Future.error(UnsupportedError(availabilityMessage));
}

/// Profile-isolated persistence and notification reconciliation for reminders.
final class ReviewReminderService {
  ReviewReminderService(this._store, this._notifications);

  final AppKeyValueStore _store;
  final ReviewReminderNotifications _notifications;
  final Map<String, Future<void>> _queues = {};

  static final _schemaVersion = ReviewReminderSchemaVersion(3);
  static const _lastReconciledProfileKey =
      'anki.review-reminders.last-reconciled-profile';

  String get availabilityMessage => _notifications.availabilityMessage;

  Future<ReviewReminderId> allocateId(ProfileId profile) =>
      _serialize(profile, () async {
        final key = 'anki.review-reminders.${profile.value}.next-id';
        final groups = await _loadGroups(profile);
        final used = groups.values
            .expand((group) => group.getRemindersList())
            .map((reminder) => reminder.id.value)
            .toSet();
        var candidate = int.tryParse(await _store.read(key) ?? '') ?? 0;
        while (used.contains(candidate)) {
          candidate = ReviewReminderId.planNextFreeId(
            currentNextFreeId: candidate,
          ).nextFreeId;
        }
        final allocation = ReviewReminderId.planNextFreeId(
          currentNextFreeId: candidate,
        );
        await _store.write(key, '${allocation.nextFreeId}');
        return allocation.id;
      });

  Future<List<ReviewReminder>> load(ProfileId profile) => _serialize(
    profile,
    () async =>
        (await _loadGroups(profile)).values
            .expand((group) => group.getRemindersList())
            .toList(growable: false),
  );

  Future<ReminderPermission?> save(
    ProfileId profile,
    ReviewReminder reminder,
  ) async {
    if (reminder.profileID != profile.value) {
      throw ArgumentError('Reminder profile does not match active profile.');
    }
    ReminderPermission? permissionResult;
    await _serialize(profile, () async {
      try {
        final groups = await _loadGroups(profile);
        final key = reviewReminderScopeStorageKey(reminder.scope);
        final group = groups[key] ?? ReviewReminderGroup();
        group[reminder.id] = reminder;
        await _writeGroup(profile, key, group);
      } on Object catch (error, stackTrace) {
        Error.throwWithStackTrace(
          ReminderPersistenceException(error),
          stackTrace,
        );
      }
      try {
        if (!reminder.enabled) {
          await _notifications.cancel(profile.value, reminder.id);
          return;
        }
        // Invalidate any alarm for the previous schedule before an Android
        // permission flow can leave it eligible to fire at its old time.
        await _notifications.cancel(profile.value, reminder.id);
        final permission = await _notifications.requestPermission();
        permissionResult = permission;
        if (permission != ReminderPermission.granted) return;
        await _notifications.schedule(profile.value, reminder);
      } on Object catch (error, stackTrace) {
        Error.throwWithStackTrace(
          ReminderSchedulingException(error),
          stackTrace,
        );
      }
    });
    return permissionResult;
  }

  Future<void> delete(ProfileId profile, ReviewReminder reminder) {
    if (reminder.profileID != profile.value) {
      throw ArgumentError('Reminder profile does not match active profile.');
    }
    return _serialize(profile, () async {
      final key = reviewReminderScopeStorageKey(reminder.scope);
      final ReviewReminderGroup? group;
      try {
        final groups = await _loadGroups(profile);
        group = groups[key];
        if (group == null || group[reminder.id] == null) return;
      } on Object catch (error, stackTrace) {
        Error.throwWithStackTrace(
          ReminderPersistenceException(error),
          stackTrace,
        );
      }
      try {
        await _notifications.cancel(profile.value, reminder.id);
      } on Object catch (error, stackTrace) {
        Error.throwWithStackTrace(
          ReminderSchedulingException(error),
          stackTrace,
        );
      }
      group.remove(reminder.id);
      try {
        await _writeGroup(profile, key, group);
      } on Object catch (error, stackTrace) {
        Object reportedError = error;
        if (reminder.enabled) {
          try {
            // Cancellation succeeded but persistence did not. Restore the
            // alarm so the still-stored enabled reminder remains live.
            await _notifications.schedule(profile.value, reminder);
          } on Object catch (restoreError) {
            reportedError = StateError(
              '$error; notification restoration also failed: $restoreError',
            );
          }
        }
        Error.throwWithStackTrace(
          ReminderPersistenceException(reportedError),
          stackTrace,
        );
      }
    });
  }

  Future<ReminderPermission> permissionForNewReminder() =>
      _notifications.requestPermission();

  Future<bool> notificationsEnabled() => _notifications.notificationsEnabled();

  Future<bool> showEvaluated({
    required String profileId,
    required ReviewReminder reminder,
    required int generation,
    required int occurrenceAtMillis,
  }) => _notifications.showEvaluated(
    profileId: profileId,
    reminder: reminder,
    generation: generation,
    occurrenceAtMillis: occurrenceAtMillis,
  );

  /// Removes outgoing-profile alarms and restores the target profile's alarms.
  /// No permission prompt is shown here; permission is requested when a user
  /// first saves an enabled reminder.
  Future<void> reconcileProfileChange({
    required ProfileId? previousProfile,
    required ProfileId activeProfile,
  }) => _serializeProfiles({activeProfile, ?previousProfile}, () async {
    Object? firstFailure;
    try {
      final String? persistedPrevious;
      try {
        persistedPrevious = await _store.read(_lastReconciledProfileKey);
      } on Object catch (error, stackTrace) {
        Error.throwWithStackTrace(
          ReminderPersistenceException(error),
          stackTrace,
        );
      }
      final outgoingProfiles = <ProfileId>{
        ?previousProfile,
        if (persistedPrevious != null && persistedPrevious.isNotEmpty)
          ProfileId(persistedPrevious),
      }..remove(activeProfile);
      for (final outgoingProfile in outgoingProfiles) {
        try {
          final outgoing = await _loadGroups(outgoingProfile);
          for (final reminder in outgoing.values.expand(
            (group) => group.getRemindersList(),
          )) {
            try {
              await _notifications.cancel(outgoingProfile.value, reminder.id);
            } on Object catch (error) {
              firstFailure ??= error;
            }
          }
        } on Object catch (error) {
          firstFailure ??= error;
        }
      }
      final incoming = await _loadGroups(activeProfile);
      for (final reminder in incoming.values.expand(
        (group) => group.getRemindersList(),
      )) {
        try {
          if (reminder.enabled) {
            await _notifications.schedule(activeProfile.value, reminder);
          } else {
            await _notifications.cancel(activeProfile.value, reminder.id);
          }
        } on Object catch (error) {
          // Unsupported rules or adapter errors for one reminder must not
          // prevent compatible reminders in this profile from restoring.
          // Known UnsupportedError cases are an explicit saved-but-unscheduled
          // platform limit and should not surface as a recurring startup error.
          if (error is! UnsupportedError) firstFailure ??= error;
        }
      }
      if (firstFailure != null) {
        throw ReminderSchedulingException(firstFailure);
      }
      try {
        await _store.write(_lastReconciledProfileKey, activeProfile.value);
      } on Object catch (error, stackTrace) {
        Error.throwWithStackTrace(
          ReminderPersistenceException(error),
          stackTrace,
        );
      }
    } on Object catch (error, stackTrace) {
      if (error is ReminderPersistenceException) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      if (error is ReminderSchedulingException) {
        Error.throwWithStackTrace(error, stackTrace);
      }
      Error.throwWithStackTrace(ReminderSchedulingException(error), stackTrace);
    }
  });

  Future<Map<String, ReviewReminderGroup>> _loadGroups(
    ProfileId profile,
  ) async {
    final result = <String, ReviewReminderGroup>{};
    final scopes = (await _store.read(_indexKey(profile)))?.split('\n') ?? [];
    final rawGroups = <String, StoredReviewReminderGroup>{};
    final decodedGroups = <String, Map<ReviewReminderId, Object>>{};
    final scopeKeys = {'app_wide', ...scopes};
    final usedIds = <int>{};
    for (final key in scopeKeys) {
      final serialized = await _store.read(_storageKey(profile, key));
      if (serialized == null) continue;
      final stored = StoredReviewReminderGroup.fromJsonString(serialized);
      rawGroups[key] = stored;
      final decoded = _decodeReminderSchemas(stored);
      decodedGroups[key] = decoded;
      usedIds.addAll(decoded.values.map(_schemaReminderId));
    }
    final nextIdKey = 'anki.review-reminders.${profile.value}.next-id';
    var candidateId = int.tryParse(await _store.read(nextIdKey) ?? '') ?? 0;
    if (candidateId < -2147483648 || candidateId > 2147483647) {
      candidateId = 0;
    }
    for (final key in scopeKeys) {
      final stored = rawGroups[key];
      final decoded = decodedGroups[key];
      if (stored == null || decoded == null) continue;
      ReviewReminderId allocateId() {
        while (usedIds.contains(candidateId)) {
          candidateId = ReviewReminderId.planNextFreeId(
            currentNextFreeId: candidateId,
          ).nextFreeId;
        }
        final result = ReviewReminderId(candidateId);
        usedIds.add(candidateId);
        candidateId = ReviewReminderId.planNextFreeId(
          currentNextFreeId: candidateId,
        ).nextFreeId;
        return result;
      }

      final migrated = migrateReviewReminderSchemas(
        decoded,
        fromVersion: stored.version,
        toVersion: _schemaVersion,
        allocateId: allocateId,
        currentEpochMilliseconds: () =>
            BigInt.from(DateTime.now().millisecondsSinceEpoch),
      );
      result[key] = ReviewReminderGroup.fromPairs(
        migrated.entries.map((entry) => MapEntry(entry.key, entry.value)),
      );
      if (stored.version.value != _schemaVersion.value) {
        await _writeGroup(profile, key, result[key]!);
        await _store.write(nextIdKey, '$candidateId');
      }
    }
    return result;
  }

  String _storageKey(ProfileId profile, String scopeKey) =>
      'anki.review-reminders.${profile.value}.$scopeKey';
  String _indexKey(ProfileId profile) =>
      'anki.review-reminders.${profile.value}.scopes';

  Future<void> _writeGroup(
    ProfileId profile,
    String scopeKey,
    ReviewReminderGroup group,
  ) async {
    final envelope = StoredReviewReminderGroup(
      version: _schemaVersion,
      remindersMapJson: group.serializeToString(),
    );
    if (scopeKey != 'app_wide') {
      final scopes = (await _store.read(_indexKey(profile)))?.split('\n') ?? [];
      if (!scopes.contains(scopeKey)) {
        await _store.write(
          _indexKey(profile),
          [...scopes, scopeKey].join('\n'),
        );
      }
    }
    await _store.write(
      _storageKey(profile, scopeKey),
      envelope.serializeToString(),
    );
  }

  Future<T> _serialize<T>(ProfileId profile, Future<T> Function() action) {
    return _serializeProfiles({profile}, action);
  }

  Future<T> _serializeProfiles<T>(
    Set<ProfileId> profiles,
    Future<T> Function() action,
  ) {
    final previous = Future.wait<void>(
      profiles.map((profile) => _queues[profile.value] ?? Future<void>.value()),
    );
    final result = previous.then((_) => action());
    final barrier = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    for (final profile in profiles) {
      _queues[profile.value] = barrier;
    }
    return result;
  }
}

Map<ReviewReminderId, Object> _decodeReminderSchemas(
  StoredReviewReminderGroup stored,
) => switch (stored.version.value) {
  1 => ReviewReminderSchemaV1MapCodec.decode(stored.remindersMapJson),
  2 => ReviewReminderSchemaV2MapCodec.decode(stored.remindersMapJson),
  3 =>
    ReviewReminderGroup.fromJsonString(stored.remindersMapJson)
        .getRemindersList()
        .asMap()
        .map((_, reminder) => MapEntry(reminder.id, reminder)),
  _ => throw FormatException('Unsupported reminder schema version.'),
};

int _schemaReminderId(Object schema) => switch (schema) {
  ReviewReminderSchemaV1 value => value.id.value,
  ReviewReminderSchemaV2 value => value.id.value,
  ReviewReminder value => value.id.value,
  _ => throw FormatException('Unsupported reminder schema value.'),
};
