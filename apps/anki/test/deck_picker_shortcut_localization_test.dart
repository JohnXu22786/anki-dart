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
    File('test/data/deck_picker_shortcut_localization_manifest.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;

  test(
    'Deck Picker shortcut copy follows exact pinned source translations',
    () async {
      expect(manifest['source'], 'AnkiDroid 2.25.3');
      expect(manifest['commit'], 'd9bf072f814a0c37d30a694192593b31ff2df875');
      expect(manifest['resourceMappings'], {
        'createShortcut': {
          'project': 'AnkiDroid 2.25.3',
          'file': '01-core.xml',
          'name': 'create_shortcut',
          'englishValue': 'Create shortcut',
          'coverage': 'deck_picker_shortcut_localization_test.dart',
        },
        'deckShortcutUnsupported': {
          'project': 'AnkiDroid 2.25.3',
          'file': '02-strings.xml',
          'name': 'create_shortcut_failed',
          'englishValue':
              'Your home screen does not allow AnkiDroid to add shortcuts',
          'coverage': 'deck_picker_shortcut_localization_test.dart',
        },
        'deckShortcutRequestFailed': {
          'project': 'AnkiDroid 2.25.3',
          'file': '02-strings.xml',
          'name': 'create_shortcut_error',
          'englishValue': 'Error adding shortcut: {error}',
          'coverage': 'deck_picker_shortcut_localization_test.dart',
        },
        'deckShortcutRequestSent': {
          'project': 'Flutter-owned',
          'reason': 'Flutter host request confirmation; AnkiDroid reports the platform request but has no matching success confirmation string.',
        },
        'deckShortcutSupportFailed': {
          'project': 'Flutter-owned',
          'reason': 'Flutter host capability-probe error; no matching AnkiDroid resource.',
        },
      });

      final englishValues =
          (manifest['englishSourceValues'] as Map<String, dynamic>)
              .cast<String, String>();
      final english = await AppLocalizations.delegate.load(const Locale('en'));
      const keys = [
        'createShortcut',
        'deckShortcutUnsupported',
        'deckShortcutRequestFailed',
        'deckShortcutRequestSent',
        'deckShortcutSupportFailed',
      ];
      expect(englishValues.keys.toSet(), keys.toSet());
      final getters = <String, String Function(AppLocalizations)>{
        'createShortcut': (strings) => strings.createShortcut,
        'deckShortcutUnsupported': (strings) => strings.deckShortcutUnsupported,
        'deckShortcutRequestFailed': (strings) =>
            strings.deckShortcutRequestFailed('ERROR_SENTINEL'),
        'deckShortcutRequestSent': (strings) => strings.deckShortcutRequestSent,
        'deckShortcutSupportFailed': (strings) =>
            strings.deckShortcutSupportFailed('ERROR_SENTINEL'),
      };
      for (final key in keys) {
        expect(getters[key]!(english), _withError(englishValues[key]!));
      }

      final locales = (manifest['locales'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      final byLocale = {for (final entry in locales) entry['locale']: entry};
      expect(
        byLocale.keys.toSet(),
        AppLocalizations.supportedLocales
            .map((locale) => locale.toString())
            .toSet(),
      );
      final sourceHashes = File('ANKIDROID_SOURCE.sha256').readAsLinesSync();
      final sourceBackedKeys = {
        'createShortcut',
        'deckShortcutUnsupported',
        'deckShortcutRequestFailed',
      };

      for (final entry in locales) {
        final locale = entry['locale'] as String;
        final arbName = entry['arb'] as String;
        final arb = jsonDecode(
          File('lib/l10n/$arbName').readAsStringSync(),
        ) as Map<String, dynamic>;
        expect(arb['@@locale'], locale, reason: arbName);

        final sourceValues = (entry['sourceValues'] as Map<String, dynamic>)
            .cast<String, String>();
        final translatedValues = (entry['values'] as Map<String, dynamic>)
            .cast<String, String>();
        final fallbackEntries = (entry['fallbacks'] as List<dynamic>)
            .cast<Map<String, dynamic>>();
        final fallbacks = {
          for (final item in fallbackEntries) item['key'] as String: item,
        };
        expect(
          fallbacks.length,
          fallbackEntries.length,
          reason: '$locale fallbacks',
        );
        final sourceQualifier = entry['sourceQualifier'] as String?;
        final strings = await AppLocalizations.delegate.load(
          _localeFromId(locale),
        );

        for (final key in keys) {
          String? expectedTranslation;
          if (sourceBackedKeys.contains(key)) {
            if (sourceQualifier == null) {
              expect(
                sourceValues,
                isEmpty,
                reason: '$locale has no exact source locale',
              );
              expect(
                fallbacks[key]?['reason'],
                'pinned source has no exact locale resource; regional or related translations are not substituted',
              );
            } else {
              expect(
                sourceValues,
                contains(key),
                reason: '$key source value for $locale',
              );
              final sourceValue = _sourceToArb(sourceValues[key]!);
              if (key == 'deckShortcutRequestFailed') {
                expect(RegExp(r'%s').allMatches(sourceValues[key]!).length, 1);
                expect(RegExp(r'\{error\}').allMatches(sourceValue).length, 1);
              }
              if (locale != 'en' && !fallbacks.containsKey(key)) {
                expect(
                  sourceValue,
                  isNot(englishValues[key]),
                  reason: '$key for $locale',
                );
                expectedTranslation = sourceValue;
              }
            }
          } else {
            if (locale != 'en') {
              expect(
                fallbacks,
                contains(key),
                reason: '$key has no source resource',
              );
            }
            expect(sourceValues, isNot(contains(key)));
          }

          expect(
            translatedValues[key],
            expectedTranslation,
            reason: '$key manifest value for $locale',
          );
          if (locale == 'en') {
            expect(
              arb[key],
              englishValues[key],
              reason: '$key English ARB value',
            );
          } else if (expectedTranslation == null) {
            expect(
              arb.containsKey(key),
              isFalse,
              reason: '$key fallback for $locale',
            );
          } else {
            expect(
              arb[key],
              expectedTranslation,
              reason: '$key ARB value for $locale',
            );
          }
          expect(
            getters[key]!(strings),
            _withError(expectedTranslation ?? englishValues[key]!),
            reason: '$key runtime value for $locale',
          );
          if (locale != 'en' && expectedTranslation == null) {
            expect(fallbacks[key]?['reason'], isNotEmpty);
          }
        }

        final localeFiles = entry['sourceFiles'] as Map<String, dynamic>;
        if (sourceQualifier == null) {
          expect(
            localeFiles,
            isEmpty,
            reason: '$locale has no exact source locale',
          );
        }
        for (final file in localeFiles.values.cast<Map<String, dynamic>>()) {
          final path = file['path'] as String;
          final hash = file['sha256'] as String;
          expect(path, startsWith('$sourceQualifier/'));
          expect(hash, matches(RegExp(r'^[0-9a-f]{64}$')));
          expect(
            sourceHashes,
            contains('$hash  AnkiDroid/src/main/res/$path'),
            reason: '$path must be recorded in the pinned source hash manifest',
          );
        }
      }

      for (final file
          in (manifest['englishSourceFiles'] as Map<String, dynamic>).values
              .cast<Map<String, dynamic>>()) {
        final path = file['path'] as String;
        final hash = file['sha256'] as String;
        expect(path, startsWith('values/'));
        expect(hash, matches(RegExp(r'^[0-9a-f]{64}$')));
        expect(sourceHashes, contains('$hash  AnkiDroid/src/main/res/$path'));
      }

      final esperanto = byLocale['eo']!;
      expect(
        (esperanto['fallbacks'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .where((item) => sourceBackedKeys.contains(item['key']))
            .map((item) => item['reason'])
            .toSet(),
        {'pinned source translation refers to widgets, not shortcuts'},
      );

      for (final regionalLocale in {
        'es_AR': 'values-es-rAR',
        'es_ES': 'values-es-rES',
        'pt_BR': 'values-pt-rBR',
        'pt_PT': 'values-pt-rPT',
        'zh_CN': 'values-zh-rCN',
        'zh_TW': 'values-zh-rTW',
      }.entries) {
        expect(
          byLocale[regionalLocale.key]!['sourceQualifier'],
          regionalLocale.value,
          reason: 'Use the exact AnkiDroid regional resource directory',
        );
      }
      for (final locale in ['es', 'pt', 'zh']) {
        expect(byLocale[locale]!['sourceQualifier'], isNull);
        expect(byLocale[locale]!['sourceValues'], isEmpty);
        expect(byLocale[locale]!['values'], isEmpty);
      }
    },
  );
}

String _withError(String value) => value
    .replaceAll('%s', 'ERROR_SENTINEL')
    .replaceAll('{error}', 'ERROR_SENTINEL');

String _sourceToArb(String value) => value.replaceAll('%s', '{error}');

Locale _localeFromId(String locale) {
  final parts = locale.split('_');
  return parts.length == 1 ? Locale(parts.single) : Locale(parts[0], parts[1]);
}
