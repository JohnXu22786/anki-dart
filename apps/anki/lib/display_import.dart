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
typedef DisplayImport = ({Map<String, Object> values, int unknown, List<String> names, int total});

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
  var unknown = 0;
  final names = <String>{};
  var total = 0;
  if (source.contains('<!DOCTYPE')) throw const FormatException();
  final root = XmlDocument.parse(source).rootElement;
  if (root.name.qualified != 'map') throw const FormatException();
  final values = <String, Object>{};
  for (final item in root.childElements) {
    total++;
    final key = item.getAttribute('name');
    if (key == null || !ReviewerDisplayPreferences.xmlKeys.contains(key)) {
      unknown++;
      // Limit untrusted labels to a small sample of ordinary identifiers.
      if (key != null && names.length < 20 &&
          RegExp(r'^[a-zA-Z_][a-zA-Z_0-9.-]{0,79}$').hasMatch(key)) {
        names.add(key);
      }
      continue;
    }
    final raw = item.getAttribute('value');
    if (raw == null) continue;
    if (key == ReviewerDisplayPreferences.legacyKeepScreenOnKey ||
        key == ReviewerDisplayPreferences.filenamesKey) {
      if (item.name.qualified == 'boolean' && bool.tryParse(raw) != null) {
        values[key] = bool.parse(raw);
      }
    } else if (item.name.qualified == 'int') {
      if (!RegExp(r'^[0-9]+$').hasMatch(raw)) continue;
      final parsed = int.tryParse(raw, radix: 10);
      if (parsed == null) continue;
      final validRange = switch (key) {
        ReviewerDisplayPreferences.legacyCardZoomKey ||
        ReviewerDisplayPreferences.legacyImageZoomKey =>
          parsed >= 50 && parsed <= 200,
        'answerButtonSize' || 'answerBtnSize' => parsed >= 80 && parsed <= 160,
        ReviewerDisplayPreferences.browserFontKey =>
          parsed >= 10 && parsed <= 200,
        _ => false,
      };
      if (!validRange) continue;
      values[key] = parsed;
    }
  }
  return (values: values, unknown: unknown, names: names.toList(), total: total);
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
