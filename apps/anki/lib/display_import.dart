/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xml/xml.dart';

import 'import_options_stub.dart'
    if (dart.library.js_interop) 'import_options_web.dart';
import 'reviewer_display_preferences.dart';

/// The original app's private Android store cannot be opened by this app.
/// Only read an explicitly selected export. Never copy unrelated settings.
typedef DisplayImport = ({
  Map<String, Object> values,
  int unknown,
  List<String> names,
  int total,
  List<DisplayEntry> entries,
  Map<int, Object> safeTypedByIndex,
});

enum ImportDecision { unsupported, invalid, duplicate, keep, apply }

typedef DisplayEntry = ({int index, String key, bool valid});

Map<DisplayEntry, ImportDecision> displayDecisions(
  DisplayImport input,
  Map<String, Object?> current,
) {
  final result = <DisplayEntry, ImportDecision>{};
  final seen = <String>{};
  for (final entry in input.entries.reversed) {
    final target = switch (entry.key) {
      'answerButtonSize' ||
      'answerBtnSize' => ReviewerDisplayPreferences.answerButtonSizeKey,
      'cardZoom' => ReviewerDisplayPreferences.cardZoomKey,
      'imageZoom' => ReviewerDisplayPreferences.imageZoomKey,
      'keepScreenOn' => ReviewerDisplayPreferences.keepScreenOnKey,
      _ => entry.key,
    };
    if (!ReviewerDisplayPreferences.xmlKeys.contains(entry.key)) {
      result[entry] = ImportDecision.unsupported;
    } else if (!entry.valid) {
      result[entry] = ImportDecision.invalid;
    } else if ((entry.key == 'answerBtnSize' &&
            input.values.containsKey('answerButtonSize')) ||
        !seen.add(target)) {
      result[entry] = ImportDecision.duplicate;
    } else {
      result[entry] = current.containsKey(target)
          ? ImportDecision.keep
          : ImportDecision.apply;
    }
  }
  return result;
}

Future<DisplayImport?> pickDisplayPreferences() async {
  final file = await FilePicker.pickFile(
    webOptions: importOptions,
    type: FileType.custom,
    allowedExtensions: const ['xml'],
  );
  if (file == null) return null;
  const limit = 1024 * 1024;
  final bytes = BytesBuilder(copy: false);
  await for (final chunk in file.readAsByteStream()) {
    if (bytes.length + chunk.length > limit) throw const FormatException();
    bytes.add(chunk);
  }
  return inspectDisplayPreferences(utf8.decode(bytes.takeBytes()));
}

Map<String, Object> parseDisplayPreferences(String source) {
  final result = inspectDisplayPreferences(source);
  if (result.values.isEmpty) throw const FormatException();
  return result.values;
}

DisplayImport inspectDisplayPreferences(String source) {
  final entries = <DisplayEntry>[];
  var unknown = 0;
  final names = <String>{};
  var total = 0;
  if (source.contains('<!DOCTYPE')) throw const FormatException();
  final root = XmlDocument.parse(source).rootElement;
  if (root.name.qualified != 'map') throw const FormatException();
  final values = <String, Object>{};
  final safeTypedByIndex = <int, Object>{};
  for (final item in root.childElements) {
    total++;
    final key = item.getAttribute('name');
    if (key == null || !ReviewerDisplayPreferences.xmlKeys.contains(key)) {
      unknown++;
      final safe =
          key != null &&
              RegExp(r'^[a-zA-Z_][a-zA-Z_0-9.-]{0,79}$').hasMatch(key)
          ? key
          : '';
      entries.add((index: total, key: safe, valid: false));
      if (safe.isNotEmpty && names.length < 20) names.add(safe);
      continue;
    }
    entries.add((index: total, key: key, valid: false));
    final raw = item.getAttribute('value');
    if (raw == null) continue;
    if (key == ReviewerDisplayPreferences.legacyKeepScreenOnKey ||
        key == ReviewerDisplayPreferences.filenamesKey) {
      if (item.name.qualified == 'boolean' && bool.tryParse(raw) != null) {
        values[key] = bool.parse(raw);
        safeTypedByIndex[total] = values[key]!;
        entries.last = (index: total, key: key, valid: true);
      }
    } else if (item.name.qualified == 'int') {
      if (!RegExp(r'^[0-9]+$').hasMatch(raw)) continue;
      final parsed = int.tryParse(raw, radix: 10);
      if (parsed == null) continue;
      final validRange = switch (key) {
        ReviewerDisplayPreferences.legacyCardZoomKey =>
          parsed >= ReviewerDisplayPreferences.minimumCardZoom &&
              parsed <= ReviewerDisplayPreferences.maximumCardZoom,
        ReviewerDisplayPreferences.legacyImageZoomKey =>
          parsed >= ReviewerDisplayPreferences.minimumImageZoom &&
              parsed <= ReviewerDisplayPreferences.maximumImageZoom,
        'answerButtonSize' || 'answerBtnSize' =>
          parsed >= ReviewerDisplayPreferences.minimumButtonSize &&
              parsed <= ReviewerDisplayPreferences.maximumButtonSize,
        ReviewerDisplayPreferences.browserFontKey =>
          parsed >= 10 && parsed <= 200,
        _ => false,
      };
      if (!validRange) continue;
      values[key] = parsed;
      safeTypedByIndex[total] = parsed;
      entries.last = (index: total, key: key, valid: true);
    }
  }
  return (
    values: values,
    unknown: unknown,
    names: names.toList(),
    total: total,
    entries: entries,
    safeTypedByIndex: Map.unmodifiable(safeTypedByIndex),
  );
}

// The generic imported XML API above and below still accepts its historical
// legacy percentages. Only a newly reviewed normal preview uses the current
// pinned native input domain for the hidden answer-button alias.
final Set<String> displayImportReadKeys = Set<String>.unmodifiable({
  ...ReviewerDisplayPreferences.preferenceKeys,
  ...ReviewerDisplayPreferences.legacyPreferenceKeys,
});

const _targetOrder = [
  ReviewerDisplayPreferences.browserFontKey,
  ReviewerDisplayPreferences.filenamesKey,
  ReviewerDisplayPreferences.cardZoomKey,
  ReviewerDisplayPreferences.imageZoomKey,
  ReviewerDisplayPreferences.answerButtonSizeKey,
  ReviewerDisplayPreferences.keepScreenOnKey,
];

String _target(String key) => switch (key) {
  'answerButtonSize' ||
  'answerBtnSize' => ReviewerDisplayPreferences.answerButtonSizeKey,
  'cardZoom' => ReviewerDisplayPreferences.cardZoomKey,
  'imageZoom' => ReviewerDisplayPreferences.imageZoomKey,
  'keepScreenOn' => ReviewerDisplayPreferences.keepScreenOnKey,
  _ => key,
};

List<String> _legacyKeys(String target) => switch (target) {
  ReviewerDisplayPreferences.cardZoomKey => ['cardZoom'],
  ReviewerDisplayPreferences.imageZoomKey => ['imageZoom'],
  ReviewerDisplayPreferences.answerButtonSizeKey => [
    'answerButtonSize',
    'answerBtnSize',
  ],
  ReviewerDisplayPreferences.keepScreenOnKey => ['keepScreenOn'],
  _ => const [],
};

bool _manualOrLegacyPresent(Map<String, Object?> raw, String key) =>
    raw.containsKey(key) || _legacyKeys(key).any(raw.containsKey);

String _fallback(String key) => ReviewerDisplayPreferences.importedPrefix + key;

bool _present(Map<String, Object?> raw, String key) =>
    _manualOrLegacyPresent(raw, key) || raw.containsKey(_fallback(key));

bool _validTargetValue(String key, Object? value) => switch (key) {
  ReviewerDisplayPreferences.keepScreenOnKey ||
  ReviewerDisplayPreferences.filenamesKey => value is bool,
  ReviewerDisplayPreferences.cardZoomKey =>
    value is int && value >= 10 && value <= 300,
  ReviewerDisplayPreferences.imageZoomKey =>
    value is int && value >= 50 && value <= 300,
  ReviewerDisplayPreferences.answerButtonSizeKey ||
  ReviewerDisplayPreferences.browserFontKey =>
    value is int && value >= 10 && value <= 200,
  _ => false,
};

Object? _safeCurrent(Map<String, Object?> raw, String key) {
  if (!_present(raw, key)) {
    return switch (key) {
      ReviewerDisplayPreferences.keepScreenOnKey ||
      ReviewerDisplayPreferences.filenamesKey => false,
      _ => 100,
    };
  }
  final value = ReviewerDisplayPreferences.withLegacyFallbacks(raw)[key];
  return _validTargetValue(key, value) ? value : null;
}

typedef DisplayPreviewRow = ({
  DisplayEntry entry,
  ImportDecision decision,
  Object? proposed,
  Object? current,
  bool outsideCurrentHiddenRange,
});

final class ReviewedDisplayImport {
  ReviewedDisplayImport._(
    Iterable<DisplayPreviewRow> rows,
    Map<String, Object> allowed,
  ) : rows = List.unmodifiable(rows),
      allowed = Map.unmodifiable(allowed);

  final List<DisplayPreviewRow> rows;
  final Map<String, Object> allowed;
}

ReviewedDisplayImport reviewDisplayImport(
  DisplayImport input,
  Map<String, Object?> rawCurrent,
) {
  final strict = <DisplayEntry, Object>{};
  final outside = <DisplayEntry>{};
  final safe = <DisplayEntry, Object>{};
  for (final entry in input.entries) {
    if (!ReviewerDisplayPreferences.xmlKeys.contains(entry.key) ||
        !entry.valid) {
      continue;
    }
    final value = input.safeTypedByIndex[entry.index];
    if (value == null || !_validTargetValue(_target(entry.key), value)) {
      continue;
    }
    safe[entry] = value;
    if (entry.key == 'answerBtnSize' && value is int && value < 100) {
      outside.add(entry);
    } else {
      strict[entry] = value;
    }
  }
  // The last valid actual row for a key wins. A valid visible classic
  // button value has priority over the hidden alias, irrespective of order.
  // An invalid later row must not suppress an earlier valid row.
  final winners = <String, DisplayEntry>{};
  for (final entry in input.entries) {
    if (!strict.containsKey(entry)) continue;
    final key = _target(entry.key);
    final old = winners[key];
    if (old?.key == 'answerButtonSize' && entry.key == 'answerBtnSize') {
      continue;
    }
    winners[key] = entry;
  }
  final rows = <DisplayPreviewRow>[];
  for (final entry in input.entries) {
    final supported = ReviewerDisplayPreferences.xmlKeys.contains(entry.key);
    final key = _target(entry.key);
    final decision = !supported
        ? ImportDecision.unsupported
        : !strict.containsKey(entry)
        ? ImportDecision.invalid
        : winners[key] != entry
        ? ImportDecision.duplicate
        : _present(rawCurrent, key)
        ? ImportDecision.keep
        : ImportDecision.apply;
    rows.add((
      entry: entry,
      decision: decision,
      proposed: safe[entry],
      current: supported ? _safeCurrent(rawCurrent, key) : null,
      outsideCurrentHiddenRange: outside.contains(entry),
    ));
  }
  return ReviewedDisplayImport._(rows, {
    for (final key in _targetOrder)
      if (winners.containsKey(key) && !_present(rawCurrent, key))
        key: strict[winners[key]]!,
  });
}

enum DisplayImportState {
  confirmed,
  kept,
  observedUnchanged,
  unconfirmed,
  notAttempted,
}

typedef DisplayImportOutcome = ({
  String key,
  Object proposed,
  DisplayImportState state,
  Object? current,
  bool currentRead,
});

final class DisplayImportResult {
  DisplayImportResult._(
    Iterable<DisplayImportOutcome> outcomes, {
    required this.stopped,
    required this.reviewRequired,
  }) : outcomes = List.unmodifiable(outcomes);

  final List<DisplayImportOutcome> outcomes;
  final bool stopped;
  final bool reviewRequired;
  int count(DisplayImportState state) =>
      outcomes.where((entry) => entry.state == state).length;
}

bool _sameTyped(Object? first, Object second) =>
    first != null && first.runtimeType == second.runtimeType && first == second;

/// Only consumes the exact immutable set authorized in the visible normal
/// preview. SharedPreferencesAsync does not supply compare-and-set; each
/// actual read is a conservative admission and never protects against every
/// possible cross-window fallback race.
Future<DisplayImportResult> applyReviewedDisplayImport(
  SharedPreferencesAsync store,
  ReviewedDisplayImport plan, {
  required bool Function() isCurrent,
}) async {
  final outcomes = <DisplayImportOutcome>[];
  var stopped = false;
  var reviewRequired = false;
  for (final entry in plan.allowed.entries) {
    final key = entry.key;
    final proposed = entry.value;
    void record(DisplayImportState state, [Map<String, Object?>? raw]) {
      outcomes.add((
        key: key,
        proposed: proposed,
        state: state,
        current: raw == null ? null : _safeCurrent(raw, key),
        currentRead: raw != null,
      ));
    }

    if (stopped || !isCurrent()) {
      stopped = true;
      reviewRequired = true;
      record(DisplayImportState.notAttempted);
      continue;
    }
    Map<String, Object?> before;
    try {
      before = await store.getAll(allowList: displayImportReadKeys);
    } on Object {
      stopped = true;
      reviewRequired = true;
      record(DisplayImportState.notAttempted);
      continue;
    }
    if (!isCurrent()) {
      stopped = true;
      reviewRequired = true;
      record(DisplayImportState.notAttempted);
      continue;
    }
    if (_present(before, key)) {
      record(DisplayImportState.kept, before);
      continue;
    }

    // Never write the manual setting, even if a different window races
    // this final read. A lost response is not permission to replay a write.
    var writeFailed = false;
    try {
      if (proposed is bool) {
        await store.setBool(_fallback(key), proposed);
      } else {
        await store.setInt(_fallback(key), proposed as int);
      }
    } on Object {
      writeFailed = true;
    }
    if (!isCurrent()) {
      stopped = true;
      reviewRequired = true;
      record(DisplayImportState.unconfirmed);
      continue;
    }
    Map<String, Object?> after;
    try {
      after = await store.getAll(allowList: displayImportReadKeys);
    } on Object {
      stopped = true;
      reviewRequired = true;
      record(DisplayImportState.unconfirmed);
      continue;
    }
    if (!isCurrent()) {
      stopped = true;
      reviewRequired = true;
      record(DisplayImportState.unconfirmed);
      continue;
    }
    if (_manualOrLegacyPresent(after, key)) {
      // A manual/legacy value actually won. Do not claim the effective
      // setting was applied even if our fallback is now also present.
      record(DisplayImportState.kept, after);
      reviewRequired = true;
    } else if (_sameTyped(after[_fallback(key)], proposed) &&
        _sameTyped(_safeCurrent(after, key), proposed)) {
      record(DisplayImportState.confirmed, after);
    } else if (!_present(after, key)) {
      // Observed absence, not proof that no write ever reached storage.
      record(DisplayImportState.observedUnchanged, after);
      stopped = true;
      reviewRequired = true;
    } else {
      record(DisplayImportState.unconfirmed, after);
      stopped = true;
      reviewRequired = true;
    }
    if (writeFailed) {
      stopped = true;
      reviewRequired = true;
    }
  }
  return DisplayImportResult._(
    outcomes,
    stopped: stopped,
    reviewRequired: reviewRequired,
  );
}

/// Explicit read-only review; preserve the original action outcomes and
/// report current values independently of causality. No import is replayed.
Future<List<DisplayImportOutcome>?> readReviewedDisplayValues(
  SharedPreferencesAsync store,
  DisplayImportResult result, {
  required bool Function() isCurrent,
}) async {
  if (!isCurrent()) return null;
  Map<String, Object?> raw;
  try {
    raw = await store.getAll(allowList: displayImportReadKeys);
  } on Object {
    return null;
  }
  if (!isCurrent()) return null;
  return List.unmodifiable([
    for (final entry in result.outcomes)
      (
        key: entry.key,
        proposed: entry.proposed,
        state: entry.state,
        current: _safeCurrent(raw, entry.key),
        currentRead: true,
      ),
  ]);
}

Future<int> importDisplayPreferences(
  SharedPreferencesAsync store,
  Map<String, Object> values,
) async {
  final current = await store.getAll(
    allowList: {
      ...ReviewerDisplayPreferences.preferenceKeys,
      ...ReviewerDisplayPreferences.legacyPreferenceKeys,
    },
  );
  final existing = ReviewerDisplayPreferences.withLegacyFallbacks(current);
  final incoming = ReviewerDisplayPreferences.withLegacyFallbacks(values);
  final display = ReviewerDisplayPreferences.fromValues(incoming);
  final normalized = <String, Object>{
    if (incoming[ReviewerDisplayPreferences.browserFontKey] case int size
        when size >= 10 && size <= 200)
      ReviewerDisplayPreferences.browserFontKey: size,
    if (incoming[ReviewerDisplayPreferences.filenamesKey] case bool show)
      ReviewerDisplayPreferences.filenamesKey: show,
    ReviewerDisplayPreferences.cardZoomKey: display.cardZoom,
    ReviewerDisplayPreferences.imageZoomKey: display.imageZoom,
    ReviewerDisplayPreferences.answerButtonSizeKey: display.answerButtonSize,
    ReviewerDisplayPreferences.keepScreenOnKey: display.keepScreenOn,
  };
  var count = 0;
  for (final entry in normalized.entries) {
    if (existing.containsKey(entry.key) || !incoming.containsKey(entry.key)) {
      continue;
    }
    // A second window may have saved a later field while we wrote an earlier one.
    final latest = await store.getAll(
      allowList: {
        ...ReviewerDisplayPreferences.preferenceKeys,
        ...ReviewerDisplayPreferences.legacyPreferenceKeys,
      },
    );
    if (ReviewerDisplayPreferences.withLegacyFallbacks(latest)
        .containsKey(entry.key)) {
      continue;
    }
    // The store has no atomic insert-if-absent. Never write a manual key,
    // even if an edit races the last read from a different application window.
    final fallback = ReviewerDisplayPreferences.importedPrefix + entry.key;
    final value = entry.value;
    if (value is bool) {
      await store.setBool(fallback, value);
    } else {
      await store.setInt(fallback, value as int);
    }
    count++;
  }
  return count;
}
