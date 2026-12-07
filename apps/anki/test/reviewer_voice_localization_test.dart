// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:io';

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'French Reviewer voice strings follow the pinned AnkiDroid resources',
    () async {
      final strings = await AppLocalizations.delegate.load(const Locale('fr'));

      expect(strings.reviewerRecordVoice, 'Enregistrer');
      expect(strings.reviewerStopVoiceRecording, 'Arrêter');
      expect(strings.reviewerReplayVoice, 'Lecture');
      expect(
        strings.reviewerVoicePermissionDenied,
        'Accès au micro refusé. Autorisez l’accès dans les réglages de l’application',
      );
    },
  );

  test(
    'voice messages without source equivalents retain English fallback',
    () async {
      final strings = await AppLocalizations.delegate.load(const Locale('fr'));
      final tagalog = await AppLocalizations.delegate.load(const Locale('tl'));

      expect(tagalog.reviewerRecordVoice, 'Record voice answer');
      expect(strings.reviewerSaveVoice, 'Save voice recording');
      expect(
        strings.reviewerVoiceSaved,
        'Voice recording saved for this card.',
      );
      expect(
        strings.reviewerVoiceSaveFailed,
        'Voice recording could not be saved.',
      );
      expect(
        strings.reviewerVoiceUnavailable,
        'Voice recording is unavailable on this device.',
      );
    },
  );

  test(
    'Apple purpose strings cover locales with source recording semantics',
    () {
      const localeFolders = [
        'ar',
        'az',
        'be',
        'ca',
        'cs',
        'de',
        'eo',
        'es-AR',
        'es-ES',
        'et',
        'fa',
        'fi',
        'fr',
        'gl',
        'he',
        'hi',
        'hr',
        'hy',
        'id',
        'it',
        'ja',
        'ko',
        'nl',
        'pl',
        'pt-BR',
        'ro',
        'ru',
        'sat',
        'sr',
        'sv',
        'te',
        'th',
        'tr',
        'ug',
        'uk',
        'uz',
        'vi',
        'zh-Hans',
        'zh-Hant',
      ];
      for (final platform in ['ios', 'macos']) {
        for (final locale in localeFolders) {
          final resource = File(
            '$platform/Runner/$locale.lproj/InfoPlist.strings',
          );
          expect(resource.existsSync(), isTrue, reason: resource.path);
          final contents = resource.readAsStringSync();
          expect(contents, contains('NSMicrophoneUsageDescription'));
          expect(contents, isNot(contains('ノート')));
          expect(contents, isNot(contains('カード')));
        }
      }
      for (final locale in ['af']) {
        expect(
          File('ios/Runner/$locale.lproj/InfoPlist.strings').existsSync(),
          isFalse,
          reason: 'pinned $locale source has no localized purpose text',
        );
      }
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        contains('Record temporary voice answers while reviewing cards.'),
      );
      expect(
        File('ios/Runner/ja.lproj/InfoPlist.strings').readAsStringSync(),
      contains('一時的に録音'),
      );
      expect(
        File('ios/Runner/ar.lproj/InfoPlist.strings').readAsStringSync(),
        contains('مؤقتًا'),
      );
    },
  );
}
