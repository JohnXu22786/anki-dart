/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';

import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show GraphPreferences_Weekday;
import 'package:shared_preferences/shared_preferences.dart';

import 'statistics_media_repository.dart' show LocalStatisticsRouteAdmission;

/// Host-local visual preferences, not collection config or Core preferences.
final class LocalStatisticsPreferences {
  const LocalStatisticsPreferences({
    this.weekStart = GraphPreferences_Weekday.SUNDAY,
    this.showBacklog = true,
  });

  final GraphPreferences_Weekday weekStart;
  final bool showBacklog;

  LocalStatisticsPreferences copyWith({
    GraphPreferences_Weekday? weekStart,
    bool? showBacklog,
  }) => LocalStatisticsPreferences(
    weekStart: weekStart ?? this.weekStart,
    showBacklog: showBacklog ?? this.showBacklog,
  );

  bool matches(LocalStatisticsPreferences other) =>
      weekStart == other.weekStart && showBacklog == other.showBacklog;

  String encode() => jsonEncode({
    'version': 1,
    'weekStart': switch (weekStart) {
      GraphPreferences_Weekday.SUNDAY => 0,
      GraphPreferences_Weekday.MONDAY => 1,
      GraphPreferences_Weekday.FRIDAY => 5,
      GraphPreferences_Weekday.SATURDAY => 6,
      _ => throw const FormatException('Unsupported week start'),
    },
    'showBacklog': showBacklog,
  });

  static LocalStatisticsPreferences decode(String? raw) {
    if (raw == null) return const LocalStatisticsPreferences();
    final Object? data = jsonDecode(raw);
    if (data is! Map<String, Object?> ||
        data.length != 3 ||
        data['version'] is! int ||
        data['version'] != 1 ||
        data['weekStart'] is! int ||
        data['showBacklog'] is! bool) {
      throw const FormatException('Invalid local statistics preferences');
    }
    final week = switch (data['weekStart']) {
      0 => GraphPreferences_Weekday.SUNDAY,
      1 => GraphPreferences_Weekday.MONDAY,
      5 => GraphPreferences_Weekday.FRIDAY,
      6 => GraphPreferences_Weekday.SATURDAY,
      _ => throw const FormatException('Unsupported week start'),
    };
    return LocalStatisticsPreferences(
      weekStart: week,
      showBacklog: data['showBacklog'] as bool,
    );
  }
}

/// Route-bound storage. A preference write affects only its captured profile.
/// Pending operations are serialized by key; completed futures are not retained.
/// A failed or unconfirmed save is never automatically retried.
final class LocalStatisticsPreferenceStore {
  LocalStatisticsPreferenceStore({
    required String profileId,
    required this.admission,
    SharedPreferencesAsync? preferences,
  }) : key = keyForProfile(profileId),
       _preferences = preferences ?? SharedPreferencesAsync();

  final String key;
  final LocalStatisticsRouteAdmission admission;
  final SharedPreferencesAsync _preferences;

  static final _active = <String, Future<void>>{};

  static String keyForProfile(String profileId) {
    if (profileId.isEmpty || profileId.trim().isEmpty) {
      throw ArgumentError.value(profileId, 'profileId');
    }
    return 'anki.statistics.local.v1.${base64Url.encode(utf8.encode(profileId))}';
  }

  Future<T> _serial<T>(Future<T> Function() operation) async {
    admission.requireCurrent();
    final previous = _active[key];
    final done = Completer<void>();
    _active[key] = done.future;
    try {
      if (previous != null) await previous;
      admission.requireCurrent();
      return await operation();
    } finally {
      done.complete();
      if (identical(_active[key], done.future)) _active.remove(key);
    }
  }

  Future<LocalStatisticsPreferences> _read() async {
    final raw = await _preferences.getString(key);
    admission.requireCurrent();
    return LocalStatisticsPreferences.decode(raw);
  }

  Future<LocalStatisticsPreferences> load() => _serial(_read);

  Future<LocalStatisticsPreferences> save({
    required LocalStatisticsPreferences expected,
    required LocalStatisticsPreferences replacement,
  }) => _serial(() async {
    final encoded = replacement.encode();
    final current = await _read();
    if (!current.matches(expected)) {
      throw StateError('Local statistics preferences changed; reload first.');
    }
    if (current.matches(replacement)) return current;
    admission.requireCurrent();
    try {
      await _preferences.setString(key, encoded);
    } catch (_) {
      // The platform may have committed before reporting failure. Read back
      // below instead of retrying the write or assuming it did not happen.
    }
    admission.requireCurrent();
    final actual = await _read();
    if (!actual.matches(replacement)) {
      throw StateError('Local statistics preference save not confirmed.');
    }
    return actual;
  });
}
