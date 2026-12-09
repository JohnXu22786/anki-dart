// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('French Reviewer controls and Timebox use pinned source copy', () async {
    final strings = await AppLocalizations.delegate.load(const Locale('fr'));

    expect(strings.reviewerTitle, 'Réviser');
    expect(strings.reviewerShowAnswer, 'Afficher la réponse');
    expect(strings.reviewerAgain, 'Encore');
    expect(strings.reviewerHard, 'Difficile');
    expect(strings.reviewerGood, 'Correct');
    expect(strings.reviewerEasy, 'Facile');
    expect(strings.reviewerTimeboxTitle, 'Le temps imparti est écoulé');
    expect(
      strings.reviewerTimeboxBody(1, strings.reviewerTimeboxDuration(1)),
      '1 carte étudiée en 1 minute',
    );
    expect(
      strings.reviewerTimeboxBody(2, strings.reviewerTimeboxDuration(2)),
      '2 cartes étudiées en 2 minutes',
    );

    final polish = await AppLocalizations.delegate.load(const Locale('pl'));
    expect(
      polish.reviewerTimeboxBody(1, polish.reviewerTimeboxDuration(1)),
      '1 karta przejrzana w 1 minutę',
    );
    expect(
      polish.reviewerTimeboxBody(2, polish.reviewerTimeboxDuration(2)),
      '2 karty przejrzane w 2 minuty',
    );
    expect(
      polish.reviewerTimeboxBody(5, polish.reviewerTimeboxDuration(5)),
      '5 kart przejrzanych w 5 minut',
    );

    final santali = await AppLocalizations.delegate.load(const Locale('sat'));
    expect(
      santali.reviewerTimeboxBody(2, santali.reviewerTimeboxDuration(2)),
      '2 ᱠᱟᱲᱥ 2 ᱴᱤᱯᱤᱡ ᱨᱮ ᱯᱟᱲᱦᱟᱣ ᱠᱮᱜᱟᱢ',
    );

    final indonesian = await AppLocalizations.delegate.load(const Locale('id'));
    expect(indonesian.reviewerTitle, 'Belajar');
    expect(indonesian.reviewerShowAnswer, 'Tampilkan jawaban');

    final filipino = await AppLocalizations.delegate.load(const Locale('fil'));
    expect(filipino.reviewerTitle, 'Pag-aaral');
    expect(filipino.reviewerAgain, 'Muli');
    expect(filipino.reviewerTimeboxTitle, 'Naabot ang Timebox');
    expect(filipino.reviewerTimeboxDuration(2), '2 minuto');
    final tagalog = await AppLocalizations.delegate.load(const Locale('tl'));
    expect(tagalog.reviewerTitle, 'Pagaralan');
    expect(tagalog.reviewerAgain, 'Ulitin');
    expect(tagalog.reviewerTimeboxTitle, 'Timebox reached');
    expect(
      tagalog.reviewerTimeboxBody(2, tagalog.reviewerTimeboxDuration(2)),
      '2 napagaralang baraha sa 2 minute',
    );
  });

  test('Core-backed reminder copy translates and unmatched Reviewer copy falls back', () async {
    final french = await AppLocalizations.delegate.load(const Locale('fr'));
    final portuguese = await AppLocalizations.delegate.load(const Locale('pt'));

    expect(
      french.reviewerNoCards,
      'No cards are available to study in this deck.',
    );
    expect(french.reviewerQuestionReminder, 'Temps écoulé pour la question');
    expect(
      french.reviewerActionFailed,
      'The review action could not be completed.',
    );
    expect(portuguese.reviewerTitle, 'Study');
    expect(portuguese.reviewerShowAnswer, 'Show answer');
  });

  test(
    'localized Timebox duration morphology does not repeat its unit',
    () async {
      final bengali = await AppLocalizations.delegate.load(const Locale('bn'));
      expect(
        bengali.reviewerTimeboxBody(4, bengali.reviewerTimeboxDuration(2)),
        '4 টি কার্ড অধ্যয়িত হয়েছে 2 মিনিটে',
      );

      final turkish = await AppLocalizations.delegate.load(const Locale('tr'));
      expect(
        turkish.reviewerTimeboxBody(4, turkish.reviewerTimeboxDuration(2)),
        '2 dakikada 4 kart çalışıldı',
      );

      final uzbek = await AppLocalizations.delegate.load(const Locale('uz'));
      expect(
        uzbek.reviewerTimeboxBody(4, uzbek.reviewerTimeboxDuration(2)),
        '2 daqiqada 4 ta karta oʻrganildi',
      );

      final macedonian = await AppLocalizations.delegate.load(
        const Locale('mk'),
      );
      expect(
        macedonian.reviewerTimeboxBody(
          2,
          macedonian.reviewerTimeboxDuration(2),
        ),
        '2 картичка проучена во 2 minutes',
      );
    },
  );
}
