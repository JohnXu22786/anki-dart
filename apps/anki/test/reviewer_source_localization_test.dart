// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:convert';
import 'dart:io';

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = jsonDecode(
    File('test/data/reviewer_source_localization_manifest.json')
        .readAsStringSync(),
  ) as Map<String, dynamic>;

  test('Reviewer strings have explicit source or Flutter ownership', () {
    expect(manifest['source'], 'AnkiDroid 2.25.3');
    expect(manifest['commit'], 'd9bf072f814a0c37d30a694192593b31ff2df875');
    final screenKeys = (manifest['screenKeys'] as List<dynamic>).cast<String>();
    final resourceMappings =
        (manifest['resourceMappings'] as Map<String, dynamic>).keys.toSet();
    expect(resourceMappings, screenKeys.toSet());
    for (final mapping
        in (manifest['resourceMappings'] as Map<String, dynamic>).values
            .cast<Map<String, dynamic>>()) {
      expect(
        mapping['project'] == 'AnkiDroid 2.25.3' ||
            mapping['project'] == 'Flutter-owned',
        isTrue,
      );
    }
    for (final source
        in (manifest['englishSourceFiles'] as Map<String, dynamic>).values
            .cast<Map<String, dynamic>>()) {
      expect(source['path'], startsWith('values/'));
      expect(source['sha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
    }
  });

  test(
    'app documentation and router use framework locale fallback delegates',
    () {
      final readme = File('README.md').readAsStringSync();
      final router = File('lib/app_router.dart').readAsStringSync();
      final customDelegates = File('lib/l10n/app_localization_delegates.dart')
          .readAsStringSync();

      expect(
        readme,
        contains('localizationsDelegates: appLocalizationsDelegates,'),
      );
      expect(readme, contains('falls back to English framework strings'));
      expect(
        router,
        contains('localizationsDelegates: appLocalizationsDelegates,'),
      );
      expect(customDelegates, contains('isSupported(Locale locale) => true;'));
      expect(customDelegates, contains("? locale : const Locale('en')"));
    },
  );

  test('shared retry and back labels follow exact pinned source translations', () async {
    final english = await AppLocalizations.delegate.load(const Locale('en'));
    final englishValues = <String, String>{
      'tryAgain': english.tryAgain,
      'reviewerBack': english.reviewerBack,
    };
    final getters = <String, String Function(AppLocalizations)>{
      'tryAgain': (strings) => strings.tryAgain,
      'reviewerBack': (strings) => strings.reviewerBack,
    };
    final englishSourceValues =
        manifest['englishSourceValues'] as Map<String, dynamic>;
    for (final key in getters.keys) {
      expect(englishValues[key], englishSourceValues[key]);
    }
    final locales = (manifest['locales'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    expect(
      locales.map((entry) => entry['locale']).toSet(),
      AppLocalizations.supportedLocales
          .map((locale) => locale.toString())
          .toSet(),
    );

    for (final entry in locales) {
      final localeParts = (entry['locale'] as String).split('_');
      final locale = Locale(
        localeParts.first,
        localeParts.length == 2 ? localeParts.last : null,
      );
      final strings = await AppLocalizations.delegate.load(locale);
      final sourceValues = entry['values'] as Map<String, dynamic>;
      for (final key in getters.keys) {
        expect(
          getters[key]!(strings),
          sourceValues[key] ?? englishValues[key],
          reason:
              '$key for ${entry['locale']} must use its exact source value or English fallback',
        );
      }
      final fallbacks = (entry['fallbacks'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      for (final fallback in fallbacks) {
        expect(fallback['reason'], isNotEmpty);
      }
      for (final source
          in (entry['sourceFiles'] as Map<String, dynamic>).values
              .cast<Map<String, dynamic>>()) {
        expect(source['path'], startsWith(entry['sourceQualifier']));
        expect(source['sha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
      }
    }

    final spanish = await AppLocalizations.delegate.load(
      const Locale('es', 'ES'),
    );
    expect(spanish.back, 'Back');
    expect(spanish.reviewerBack, 'Anterior');
    final turkish = await AppLocalizations.delegate.load(const Locale('tr'));
    expect(turkish.back, 'Back');
    expect(turkish.reviewerBack, 'Önceki');
  });
}
