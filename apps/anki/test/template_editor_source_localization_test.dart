/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = jsonDecode(
    File('test/data/template_editor_localization_manifest.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;

  test(
    'template editor ARBs match pinned source values and exact locales',
    () async {
      expect(manifest['source'], 'AnkiDroid 2.25.3');
      expect(manifest['commit'], 'd9bf072f814a0c37d30a694192593b31ff2df875');
      expect(manifest['resourceMappings'], {
        'editCardTemplates': {
          'file': '17-model-manager.xml',
          'name': 'model_browser_template',
        },
        'cardTemplateEditorTitle': {
          'file': '01-core.xml',
          'name': 'title_activity_template_editor',
        },
      });

      final locales = (manifest['locales'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final byLocale = {for (final entry in locales) entry['locale']: entry};
      expect(
        AppLocalizations.supportedLocales
            .map((locale) => locale.toString())
            .toSet(),
        byLocale.keys.toSet(),
      );

      final english = manifest['englishSourceValues'] as Map<String, dynamic>;
      final englishStrings = await AppLocalizations.delegate.load(
        const Locale('en'),
      );
      final getters = <String, String Function(AppLocalizations)>{
        'editCardTemplates': (strings) => strings.editCardTemplates,
        'cardTemplateEditorTitle': (strings) => strings.cardTemplateEditorTitle,
      };
      final sourceManifest = File('ANKIDROID_SOURCE.sha256').readAsLinesSync();
      for (final entry in locales) {
        final locale = entry['locale'] as String;
        final arbName = entry['arb'] as String;
        final arb = jsonDecode(
          File('lib/l10n/$arbName').readAsStringSync(),
        ) as Map<String, dynamic>;
        expect(arb['@@locale'], locale, reason: arbName);

        final sourceValues = entry['sourceValues'] as Map<String, dynamic>;
        final translatedValues = entry['values'] as Map<String, dynamic>;
        final strings = await AppLocalizations.delegate.load(
          _localeFromId(locale),
        );
        for (final key in english.keys) {
          final sourceValue = sourceValues[key];
          final expectedTranslation =
              sourceValue != null && sourceValue != english[key]
              ? sourceValue
              : null;
          expect(
            translatedValues[key],
            expectedTranslation,
            reason: '$key source extraction for $locale',
          );
          if (locale == 'en') {
            expect(arb[key], english[key], reason: '$key English source');
          } else if (expectedTranslation == null) {
            expect(
              arb.containsKey(key),
              isFalse,
              reason: '$key should use English fallback for $locale',
            );
          } else {
            expect(arb[key], expectedTranslation, reason: '$key in $locale');
          }
          final expectedRuntimeValue =
              expectedTranslation ?? _englishValue(englishStrings, key);
          expect(
            getters[key]!(strings),
            expectedRuntimeValue,
            reason: '$key generated localization for $locale',
          );
        }

        final qualifier = entry['sourceQualifier'] as String?;
        final sourceFiles = entry['sourceFiles'] as Map<String, dynamic>;
        if (qualifier == null) {
          expect(
            sourceFiles,
            isEmpty,
            reason: '$locale has no exact source locale',
          );
        }
        for (final source in sourceFiles.values.cast<Map<String, dynamic>>()) {
          final path = source['path'] as String;
          final hash = source['sha256'] as String;
          expect(path, startsWith('$qualifier/'));
          expect(hash, matches(RegExp(r'^[0-9a-f]{64}$')));
          expect(
            sourceManifest,
            contains('$hash  AnkiDroid/src/main/res/$path'),
            reason: '$path must be recorded in the pinned source hash manifest',
          );
        }

        for (final fallback in entry['fallbacks'] as List<dynamic>) {
          final item = fallback as Map<String, dynamic>;
          expect(translatedValues, isNot(contains(item['key'])));
          expect(item['reason'], isNotEmpty);
        }
      }

      for (final localeMapping in {
        'fil': 'values-fil',
        'tl': 'values-tgl',
        'id': 'values-ind',
        'he': 'values-iw',
        'es_AR': 'values-es-rAR',
        'es_ES': 'values-es-rES',
        'pt_BR': 'values-pt-rBR',
        'pt_PT': 'values-pt-rPT',
        'zh_CN': 'values-zh-rCN',
        'zh_TW': 'values-zh-rTW',
      }.entries) {
        expect(
          byLocale[localeMapping.key]!['sourceQualifier'],
          localeMapping.value,
          reason: 'Use the matching AnkiDroid locale resource',
        );
      }
      for (final locale in ['es', 'pt', 'zh']) {
        expect(byLocale[locale]!['sourceQualifier'], isNull);
        expect(
          (byLocale[locale]!['values'] as Map<String, dynamic>),
          isEmpty,
          reason: 'Do not substitute a regional source locale into $locale',
        );
      }
    },
  );
}

Locale _localeFromId(String locale) {
  final parts = locale.split('_');
  return parts.length == 1 ? Locale(parts.single) : Locale(parts[0], parts[1]);
}

String _englishValue(AppLocalizations strings, String key) => switch (key) {
  'editCardTemplates' => strings.editCardTemplates,
  'cardTemplateEditorTitle' => strings.cardTemplateEditorTitle,
  _ => throw ArgumentError.value(key, 'key', 'Unknown template editor string'),
};
