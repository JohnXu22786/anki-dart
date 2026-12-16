/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:anki_dart/profile_onboarding.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_services.dart';
import 'profile_write_native.dart'
    if (dart.library.js_interop) 'profile_write_web.dart';
import 'collection_runtime.dart';
import 'review_reminder_notifications.dart';
import 'review_reminder_background.dart';
import 'review_reminder_service.dart';

/// Minimal string storage boundary for the shared startup/profile runtime.
///
/// Applications and tests can inject their own implementation. The default
/// implementation uses shared_preferences on every Flutter app target.
abstract interface class AppKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

final class SharedPreferencesKeyValueStore implements AppKeyValueStore {
  SharedPreferencesKeyValueStore(this._preferences);

  final SharedPreferencesAsync _preferences;

  // SharedPreferencesAsync instances use the same platform store for the
  // default options. Serialize their read/modify/write sequences together.
  Object get _mutationIdentity => _sharedPreferencesMutationIdentity;
  static final Object _sharedPreferencesMutationIdentity = Object();

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) async {
    await _preferences.setString(key, value);
  }
}

/// Persisted app startup and profile state over one versioned storage record.
///
/// Keeping the startup flag, ordered profiles, and active profile together
/// prevents a partially updated set of independent keys from selecting stale
/// profile state after a restart.
final class SharedProfileRuntime implements StartupService, ProfileRepository {
  SharedProfileRuntime(
    this._store, {
    Iterable<Future<ProfileSwitchBlockReason?> Function()> profileSwitchChecks =
        const [],
  }) : _profileSwitchChecks = List.unmodifiable(profileSwitchChecks);

  static const storageKey = 'anki.shared.runtime.v1';
  static const _schemaVersion = 1;
  static final Expando<Future<void>> _mutationQueues = Expando<Future<void>>(
    'profile runtime mutation queues',
  );

  final AppKeyValueStore _store;
  final List<Future<ProfileSwitchBlockReason?> Function()> _profileSwitchChecks;

  @override
  Iterable<Future<ProfileSwitchBlockReason?> Function()>
  get profileSwitchChecks => _profileSwitchChecks;

  @override
  Future<bool> isFirstRun() async => !(await _readState()).onboardingComplete;

  @override
  Future<void> completeOnboarding() => _serializeMutation((state) {
    if (state.onboardingComplete) return state;
    return (state.copyWith(onboardingComplete: true));
  });

  @override
  Future<ProfileSnapshot> load() async {
    final state = await _readState();
    final items = state.profiles
        .map((profile) => ProfileItem(id: profile.id, name: profile.name))
        .toList(growable: false);
    final activeId = state.activeProfileId;
    final active = activeId == null
        ? null
        : items.where((profile) => profile.id == activeId).first;
    return ProfileSnapshot(items: items, active: active);
  }

  @override
  Future<void> create(
    ProfileId id,
    ProfileName name, {
    bool isActive = false,
  }) => _serializeMutation((state) {
    if (state.profiles.any((profile) => profile.id == id)) {
      throw StateError('Profile ID already exists: ${id.value}');
    }
    final profiles = [
      ...state.profiles,
      _StoredProfile(id: id, name: name.value),
    ];
    return state.copyWith(
      profiles: profiles,
      activeProfileId: isActive ? id : state.activeProfileId,
    );
  });

  @override
  Future<void> rename(ProfileId id, ProfileName name) =>
      _serializeMutation((state) {
        final index = state.profiles.indexWhere((profile) => profile.id == id);
        if (index < 0) throw StateError('Unknown profile ID: ${id.value}');
        final profiles = [...state.profiles];
        profiles[index] = _StoredProfile(id: id, name: name.value);
        return (state.copyWith(profiles: profiles));
      });

  @override
  Future<void> persistActiveProfile(ProfileId id) =>
      _serializeMutation((state) {
        if (!state.profiles.any((profile) => profile.id == id)) {
          throw StateError('Unknown profile ID: ${id.value}');
        }
        return (state.copyWith(activeProfileId: id));
      });

  bool get _native => !kIsWeb && _store is SharedPreferencesKeyValueStore;

  Future<void> _serializeMutation(
    _RuntimeState Function(_RuntimeState) mutation,
  ) {
    final identity = _store is SharedPreferencesKeyValueStore
        ? _store._mutationIdentity
        : _store;
    final queue = _mutationQueues[identity] ?? Future<void>.value();
    final result = queue.then(
      (_) => withProfileWrite(() async {
        if (_native) {
          await nativeProfileRecord(
            _legacyProfile,
            (raw) => _encode(mutation(_decode(raw))),
          );
          return;
        }
        final before = await _readState();
        final after = mutation(before);
        if (!identical(before, after)) {
          await _store.write(storageKey, _encode(after));
        }
      }),
    );
    // Keep the queue usable after a failed write while returning that failure
    // to the caller of this mutation.
    _mutationQueues[identity] = result.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {},
    );
    return result;
  }

  Future<String?> _legacyProfile() async {
    final raw = await _store.read(storageKey);
    _decode(raw);
    return raw;
  }

  Future<_RuntimeState> _readState() async {
    final encoded = _native
        ? await nativeProfileRecord(_legacyProfile, null)
        : await _store.read(storageKey);
    return _decode(encoded);
  }

  _RuntimeState _decode(String? encoded) {
    if (encoded == null) return const _RuntimeState.empty();

    final Object? decoded;
    try {
      decoded = jsonDecode(encoded);
    } on FormatException {
      rethrow;
    }
    if (decoded is! Map<String, dynamic> ||
        decoded['version'] != _schemaVersion ||
        decoded['onboardingComplete'] is! bool ||
        decoded['profiles'] is! List ||
        (decoded['activeProfileId'] != null &&
            decoded['activeProfileId'] is! String)) {
      throw const FormatException('Stored profile data has an invalid shape.');
    }

    final profiles = <_StoredProfile>[];
    final ids = <String>{};
    for (final Object? value in decoded['profiles'] as List<Object?>) {
      if (value is! Map<String, dynamic> ||
          value['id'] is! String ||
          value['name'] is! String) {
        throw const FormatException('Stored profile entry is invalid.');
      }
      final id = value['id'] as String;
      if (!ids.add(id)) {
        throw FormatException('Stored profile ID is duplicated: $id');
      }
      profiles.add(
        _StoredProfile(id: ProfileId(id), name: value['name'] as String),
      );
    }
    final activeValue = decoded['activeProfileId'] as String?;
    if (activeValue != null && !ids.contains(activeValue)) {
      throw FormatException(
        'Stored active profile does not exist: $activeValue',
      );
    }
    return _RuntimeState(
      onboardingComplete: decoded['onboardingComplete'] as bool,
      profiles: profiles,
      activeProfileId: activeValue == null ? null : ProfileId(activeValue),
    );
  }

  String _encode(_RuntimeState state) {
    final encoded = jsonEncode({
      'version': _schemaVersion,
      'onboardingComplete': state.onboardingComplete,
      'profiles': [
        for (final profile in state.profiles)
          {'id': profile.id.value, 'name': profile.name},
      ],
      'activeProfileId': state.activeProfileId?.value,
    });
    return encoded;
  }
}

/// Composes the shared persistent runtime used by all Flutter app targets.
Future<AppServices> createDefaultAppServices() async {
  final store = SharedPreferencesKeyValueStore(SharedPreferencesAsync());
  final runtime = SharedProfileRuntime(store);
  final reminderNotifications = LocalReviewReminderNotifications();
  final services = AppServices(
    startup: runtime,
    profiles: runtime,
    collections: await createPlatformCollectionRuntime(),
    reminderTaps: reminderNotifications,
    deckShortcuts: MethodChannelDeckShortcutHost(),
    reviewReminders: ReviewReminderService(store, reminderNotifications),
  );
  reminderNotifications.setOnAlarm((request) async {
    final result = await const ReviewReminderCoreEvaluator().evaluate(
      services,
      request,
      closeCollectionWhenFinished: false,
    );
    return result.name;
  });
  return services;
}

final class _StoredProfile {
  const _StoredProfile({required this.id, required this.name});

  final ProfileId id;
  final String name;
}

final class _RuntimeState {
  const _RuntimeState({
    this.onboardingComplete = false,
    this.profiles = const [],
    this.activeProfileId,
  });

  const _RuntimeState.empty() : this();

  final bool onboardingComplete;
  final List<_StoredProfile> profiles;
  final ProfileId? activeProfileId;

  _RuntimeState copyWith({
    bool? onboardingComplete,
    List<_StoredProfile>? profiles,
    ProfileId? activeProfileId,
  }) => _RuntimeState(
    onboardingComplete: onboardingComplete ?? this.onboardingComplete,
    profiles: profiles ?? this.profiles,
    activeProfileId: activeProfileId ?? this.activeProfileId,
  );
}
