/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'only graded local days are counted and maturity uses prior interval',
    () {
      final now = DateTime(2026, 3, 9, 12);
      RevlogEntry entry(
        int day,
        int button,
        int previous, {
        RevlogReviewKind kind = RevlogReviewKind.review,
      }) => RevlogEntry(
        id: RevlogId(Int64(DateTime(2026, 3, day, 12).millisecondsSinceEpoch)),
        buttonChosen: button,
        takenMillis: 1000,
        lastInterval: previous,
        interval: 50,
        reviewKind: kind,
      );
      final report = localStatisticsReport(
        [
          entry(9, 1, 21),
          entry(9, 3, 20),
          entry(9, 0, 30),
          entry(9, 3, 1, kind: RevlogReviewKind.manual),
          entry(9, 3, 1, kind: RevlogReviewKind.rescheduled),
          entry(8, 2, 1),
          entry(7, 3, 1),
          entry(10, 2, 1),
        ],
        now: now,
        days: 2,
      );
      expect(report.today.answerCount, 2);
      expect(report.today.correctCount, 1);
      expect(report.today.answerMillis, 2000);
      expect(report.reviews.count.keys, unorderedEquals([0, -1]));
      expect(report.reviews.count[0]!.mature, 1);
      expect(report.reviews.count[0]!.young, 1);
    },
  );

  test('HTML URLs decode once and sound tags use raw names', () {
    final report = localMediaCheckResponse(
      [
        '<video src="clip.mp4" poster="cover.jpg"></video>',
        '<video poster="absent.jpg"><source src="clip.mp4"></video>',
        '<textarea>\x1f<img src="a%20b&amp;c.jpg"><img src="//remote/img"><audio src="data:audio/a,123"><source src="missing.mp3"></audio>',
        '[sound:raw%20name.mp3]<img src="https://example.org/x">',
      ],
      ['clip.mp4', 'cover.jpg', 'a b&c.jpg', 'raw%20name.mp3', 'extra.png'],
    );
    expect(report.missing, ['absent.jpg', 'missing.mp3']);
    expect(report.unused, ['extra.png']);
  });
}
