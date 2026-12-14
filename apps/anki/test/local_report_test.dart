/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CSS hexadecimal escape followed by CRLF', () {
    final result = localMediaCheckResponse(
      [],
      ['a b.png'],
      css: [('CSS', 'url("a\\20\r\nb.png")')],
    );
    expect(result.missing, isEmpty);
    expect(result.unused, isEmpty);
  });
  test('alternate Anki delimiters', () {
    final report = localMediaCheckResponse(
      [],
      [],
      templates: [
        (
          'Q',
          '{{=<% %>=}}[sound:<%Front%>.mp3]<img srcset="<%First Name%>.png 2x">',
        ),
      ],
    );
    expect(
      report.uncertain,
      unorderedEquals(['Q · <%Front%>.mp3', 'Q · <%First Name%>.png']),
    );
    expect(report.missing, isEmpty);
  });
  test('mixed raw Unicode and URL escapes', () {
    final report = localMediaCheckResponse(
      ['<img src="封面%201.png">'],
      ['封面 1.png', '封面 2.png'],
      css: [('CSS', 'url("封面%202.png")')],
    );
    expect(report.unused, isEmpty);
    expect(report.missing, isEmpty);
  });
  test('SVG image references', () {
    final report = localMediaCheckResponse(
      [],
      ['a.png'],
      templates: [
        (
          'Q',
          '<svg><image href="a.png" xlink:href="old.png"/><image xlink:href="b.png"/><image href="https://example.org"/><image href="{{Field}}"/></svg>',
        ),
      ],
    );
    expect(report.unused, isEmpty);
    expect(report.missing, ['b.png']);
    expect(report.uncertain, ['Q · {{Field}}']);
  });
  test('CSS quoted continuations', () {
    final report = localMediaCheckResponse(
      [],
      ['coverphoto.png'],
      css: [('CSS', 'url("cover\\\r\nphoto.png") url("cover\\\nphoto.png")')],
    );
    expect(report.missing, isEmpty);
    expect(report.unused, isEmpty);
  });

  test('comments outside URLs and spaces in template fields', () {
    final report = localMediaCheckResponse(
      [],
      ['cover.png'],
      css: [('CSS', 'url("cover.png" /* fallback */)')],
      templates: [('Q', '<img srcset="{{Front Image}}.png 1x, cover.png 2x">')],
    );
    expect(report.uncertain, ['Q · {{Front Image}}.png']);
    expect(report.unused, isEmpty);
    expect(report.missing, isEmpty);
  });
  test('nested CSS expressions retain the full path', () {
    final result = localMediaCheckResponse(
      [],
      [],
      css: [('CSS', 'url(VAR(--cover)-front.png) url(var(--cover)-back.png)')],
    );
    expect(result.uncertain, [
      'CSS · VAR(--cover)-front.png',
      'CSS · var(--cover)-back.png',
    ]);
  });
  test('conditional template paths stay distinct', () {
    final report = localMediaCheckResponse(
      [],
      [],
      templates: [
        (
          'Q',
          '<img src="{{#Front}}a.png{{/Front}}"><img src="{{#Back}}b.png{{/Back}}">',
        ),
      ],
    );
    expect(report.uncertain, [
      'Q · {{#Back}}b.png{{/Back}}',
      'Q · {{#Front}}a.png{{/Front}}',
    ]);
  });
  test('sound hashes, candidate lists and dynamic field locations', () {
    final report = localMediaCheckResponse(
      [
        '[sound:#intro.mp3][sound:var(x).mp3]<img src="%2e/cover.webp"><img src="{{X}}">',
        '<img src="{{X}}">',
      ],
      ['var(x).mp3', '#intro.mp3', 'cover.webp'],
      templates: [
        (
          'Q',
          '<source srcset="data:image/png;base64,AAAA 1x, cover.webp 2x, other.png 3x">',
        ),
      ],
    );
    expect(report.uncertain, ['#1 / #1 · {{X}}', '#2 / #1 · {{X}}']);
    expect(report.missing, ['other.png']);
    expect(report.unused, isEmpty);
  });
  test(
    'template and CSS references are read-only and distinguish dynamic paths',
    () {
      final result = localMediaCheckResponse(
        [],
        ['a b.png', 'tone.mp3', 'extra'],
        templates: [
          (
            'Q',
            '<img src="images/../a%20b.png?v={{Version}}"><img src="{{Front}}.png">[sound:./tone.mp3]<style>p{background:url(missing)}</style>',
          ),
        ],
        css: [
          (
            'CSS',
            r'url("././a b.png") url(a\20 b.png) url(https://a/x) url(data:a,b) /* url(skip) */ url({{Field}}) content:"url(fake)"',
          ),
        ],
      );
      expect(result.missing, ['missing']);
      expect(result.unused, ['extra']);
      expect(
        result.uncertain,
        unorderedEquals(['Q · {{Front}}.png', 'CSS · {{Field}}']),
      );
    },
  );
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
        '<textarea>\x1f<img src="a%20b&amp;c.jpg"><img src="//remote/img"><img src="ht&#10;tps://example.org/a.png"><audio src="data:audio/a,123"><source src="missing.mp3"></audio>',
        '[sound:raw%20name.mp3]<img src="https://example.org/x">',
      ],
      ['clip.mp4', 'cover.jpg', 'a b&c.jpg', 'raw%20name.mp3', 'extra.png'],
    );
    expect(report.missing, ['absent.jpg', 'missing.mp3']);
    expect(report.unused, ['extra.png']);
  });
}
