/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:sqlite3/sqlite3.dart' show sqlite3;

void main() {
  test('true retention matches Core periods and interval eligibility', () {
    final cutoff = DateTime.utc(2026, 3, 10).millisecondsSinceEpoch ~/ 1000;
    RevlogEntry entry(
      int ago,
      int interval,
      int button, {
      RevlogReviewKind kind = RevlogReviewKind.review,
    }) => RevlogEntry(
          id: RevlogId(Int64((cutoff - ago) * 1000)),
          buttonChosen: button,
          lastInterval: interval,
          reviewKind: kind,
        );
    final report = localStatisticsReport(
      [
        entry(1, 3, 1), // Young failure today.
        entry(Duration.secondsPerDay + 1, 21, 2), // yesterday
        entry(8 * Duration.secondsPerDay, 3, 3), // outside week, in month
        entry(2 * Duration.secondsPerDay, 0, 2, kind: RevlogReviewKind.learning),
      ],
      now: DateTime.utc(2026, 3, 9, 12),
      nextDayAt: cutoff,
      days: 365,
    );
    expect(report.trueRetention.today.youngFailed, 1);
    expect(report.trueRetention.today.maturePassed, 0);
    expect(report.trueRetention.yesterday.maturePassed, 1);
    expect(report.trueRetention.week.maturePassed, 1);
    expect(report.trueRetention.month.youngPassed, 1);
    expect(report.trueRetention.allTime.youngFailed, 1);
    expect(report.trueRetention.allTime.youngPassed, 1);
  });

  test('retention respects report scope and excludes cramming', () {
    final now = DateTime.utc(2026, 1, 1);
    final cutoff = now.millisecondsSinceEpoch ~/ 1000;
    final entries = [
      for (final (age, factor) in [(90, 2500), (2, 0), (1, 2500)])
        RevlogEntry(
          id: RevlogId(Int64((cutoff - age * 86400) * 1000)),
          buttonChosen: 3,
          reviewKind: RevlogReviewKind.filtered,
          easeFactor: factor,
          lastInterval: 21,
        ),
    ];
    final empty = localStatisticsReport([], now: now, days: 0).trueRetention;
    expect(empty.hasToday() && empty.hasYesterday() && empty.hasWeek() &&
        empty.hasMonth() && empty.hasYear() && empty.hasAllTime(), isTrue);
    for (final period in [empty.today, empty.yesterday, empty.week,
        empty.month, empty.year, empty.allTime]) {
      expect(period.youngPassed + period.youngFailed +
          period.maturePassed + period.matureFailed, 0);
    }
    for (final (days, count) in [(7, 1), (0, 2)]) {
      final result = localStatisticsReport(entries,
          now: now, days: days, nextDayAt: cutoff);
      expect(result.trueRetention.allTime.maturePassed, count);
      expect(result.trueRetention.year.maturePassed, count);
    }
  });

  test('fixed scheduler offset preserves 04:00 across both DST changes', () {
    // New York before each transition. The offset at cutoff differs by 1h.
    for (final (cutoff, offset) in [
      (DateTime.utc(2025, 3, 9, 9), -5),
      (DateTime.utc(2025, 11, 2, 8), -4),
    ]) {
      final start = cutoff.subtract(const Duration(days: 1));
      final report = localStatisticsReport(
        [
          for (final second in [-1, 0, 1])
            RevlogEntry(
              id: RevlogId(Int64(start.millisecondsSinceEpoch + second * 1000)),
              buttonChosen: 3,
              reviewKind: RevlogReviewKind.review,
              lastInterval: 21,
            ),
        ],
        now: start.add(const Duration(hours: 2)),
        nextDayAt: cutoff.millisecondsSinceEpoch ~/ 1000,
        days: 31,
      );
      expect(start.add(Duration(hours: offset)).hour, 4);
      expect(report.trueRetention.today.maturePassed, 2);
      expect(report.trueRetention.yesterday.maturePassed, 1);
      expect(report.today.matureCorrect, 2);
      expect(report.reviews.count[-1]!.mature, 2);
      expect(report.reviews.count[0]!.mature, 1);
    }
  });
  test('table fragments require the template context', () {
    expect(
      localMediaCheckResponse(
        ['<td style="background-image:url(photo.png)">x</td>'],
        ['photo.png'],
        templates: [('Q', '<table><tbody><tr>{{Front}}</tr></tbody></table>')],
      ).uncertain,
      contains('#1 / #1 · table fragment'),
    );
  });
  test('plain text comparisons and intervals do not block media moves', () {
    expect(
      localMediaCheckResponse(['2 < 3', '[0, 1)'], ['photo.png']).uncertain,
      isEmpty,
    );
  });
  test('split tag and sound prefixes block moves', () {
    for (final part in ['[s', '[sound', '[vi', '<im']) {
      expect(
        localMediaCheckResponse(
          [part],
          ['photo.png'],
          templates: [('Q', '{{Front}}:photo.png]')],
        ).uncertain,
        isNotEmpty,
      );
    }
  });
  test('unclosed media markers can combine across a field boundary', () {
    expect(
      localMediaCheckResponse(
        ['[sound:', '[sound', '[', '<im'],
        ['clip.mp3'],
        templates: [('Q', '{{Front}}clip.mp3]')],
      ).uncertain,
      isNotEmpty,
    );
  });

  test('hyperlinks and incomplete media markers protect local files', () {
    final report = localMediaCheckResponse(
      ['<a href="lesson.pdf">Open</a>'],
      ['lesson.pdf', 'clip.mp3'],
      templates: [('Q', '[sound:{{Clip}}')],
    );
    expect(report.unused, ['clip.mp3']);
    expect(report.uncertain, isNotEmpty);
  });

  test('SVG filters and paint servers block moves', () {
    expect(
      localMediaCheckResponse(
        [],
        ['photo.png'],
        templates: [
          (
            'Q',
            '<svg><defs><filter id="f"><feImage href="{{Photo}}"/></filter></defs></svg>',
          ),
        ],
      ).uncertain,
      isNotEmpty,
    );
  });

  test('dynamic srcset descriptors block moves', () {
    expect(
      localMediaCheckResponse(
        ['1x, large.png 2x'],
        ['large.png'],
        templates: [('Q', '<img srcset="small.png {{Sizes}}">')],
      ).uncertain,
      isNotEmpty,
    );
  });

  test('dynamic media markers block moves', () {
    expect(
      localMediaCheckResponse(
        ['sound'],
        ['clip.mp3'],
        templates: [('Q', '[{{Kind}}:clip.mp3]')],
      ).uncertain,
      isNotEmpty,
    );
  });

  test('dynamic tag names disable moves', () {
    for (final tag in [
      '<{{Front}} src="photo.png">',
      '{{=<% %>=}}<<%Front%> src="photo.png">',
    ]) {
      expect(
        localMediaCheckResponse(
          ['img'],
          ['photo.png'],
          templates: [('Q', tag)],
        ).uncertain,
        isNotEmpty,
      );
    }
  });

  test('substituted attributes block moves', () {
    final report = localMediaCheckResponse(
      ['src="photo.png"'],
      ['photo.png'],
      templates: [('Q', '<img {{Front}}>')],
    );
    expect(report.uncertain, isNotEmpty);
  });

  test('SVG sprites and substituted CSS values are protected', () {
    final report = localMediaCheckResponse(
      [],
      ['icons.svg', 'photo.png'],
      templates: [
        (
          'Q',
          '<svg><use xlink:href="icons.svg#star"/></svg><div style="background:{{Background}}"></div>',
        ),
      ],
    );
    expect(report.uncertain, isNotEmpty);
    expect(report.unused, ['photo.png']);
  });

  test(
    'embedded documents and escaped initial CSS identifiers block moves',
    () {
      final report = localMediaCheckResponse(
        ['<iframe src="page.html"></iframe>'],
        ['photo.png', 'page.html'],
        css: [('CSS', r'background:\75rl(photo.png)')],
      );
      expect(report.uncertain, hasLength(2));
    },
  );

  test('uninspected CSS dependencies block local moves', () {
    final report = localMediaCheckResponse(
      [],
      ['photo.png', 'style.css'],
      templates: [('Q', '<link rel="stylesheet" href="style.css">')],
      css: [('CSS', r'background:u\72l(photo.png)')],
    );
    expect(report.uncertain, hasLength(2));
  });

  test('CSS image sets and dynamic stylesheet URLs prevent unsafe moves', () {
    final report = localMediaCheckResponse(
      [],
      ['photo.png', 'style.css'],
      templates: [('Q', '<link rel="stylesheet" href="{{Style}}">')],
      css: [('CSS', 'background-image:image-set("photo.png" 1x)')],
    );
    expect(
      report.uncertain,
      unorderedEquals(['CSS · CSS image', 'Q · {{Style}}']),
    );
  });

  test('deck grouped with OR filters current cards and review dates', () async {
    final db = sqlite3.openInMemory();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'stats.sqlite',
      createDriver: () async => CollectionSqliteDriver(openDatabase: (_) => db),
    );
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (s) => appCollectionOpenCallbacks(s, AppLocalizationsEn()),
    );
    addTearDown(runtime.close);
    final stockTypes = await runtime.storage!.getNotetypesByIds(
      await runtime.storage!.getAllNotetypeIds(),
    );
    final fresh = localMediaCheckResponse(
      [],
      ['unused.png'],
      moveSelected: (_) async {},
      css: [for (final t in stockTypes) (t.name, t.config.css)],
      templates: [
        for (final t in stockTypes)
          for (final card in t.templates) ...[
            (t.name, card.config.qFormat),
            (t.name, card.config.aFormat),
          ],
      ],
    );
    expect(fresh.unused, ['unused.png']);
    expect(fresh.uncertain, isEmpty);
    final storage = runtime.storage!;
    final basic = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((t) => t.name == 'Basic');
    db.execute(
      "insert into decks (id,name,mtime_secs,usn,common,kind) select 1234,'Second',mtime_secs,usn,common,kind from decks where id=1",
    );
    final now = DateTime.now();
    for (final id in [1, 1234]) {
      final note = Note.newNote(basic, randomU64: () => BigInt.from(id));
      note.setField(0, 'Question $id');
      note.setField(1, 'Answer');
      note.tags.add(id == 1 ? 'y' : 'x');
      note.prepareForUpdate(basic, normalizeText: false);
      await storage.addNoteToDeck(note, Int64(id));
      final cid = db.select('SELECT id FROM cards WHERE nid=?', [
        note.id.toInt(),
      ]).single['id'];
      for (final day in [0, 6, 7]) {
        final cutoff = storage.timingTodayForNow(now: now).nextDayAt;
        final time = (cutoff - 43200 - day * 86400) * 1000 + id;
        db.execute(
          'INSERT INTO revlog (id,cid,usn,ease,ivl,lastIvl,factor,time,type) VALUES (?,?,-1,3,10,5,2500,1000,1)',
          [time, cid],
        );
      }
    }
    final report = await CollectionStatisticsMediaProvider(runtime)
        .loadStatisticsReport(search: 'deck:Second (tag:x OR tag:y)', days: 7);
    expect(report.cardCounts.includingInactive.newCards, 1);
    expect(report.today.answerCount, 1);
    expect(report.reviews.count.keys, unorderedEquals([0, -6, -7]));
  });

  test('inline dynamic event references block media moves', () {
    expect(
      localMediaCheckResponse(
        ['<img src="missing" onerror="replace()">'],
        ['unused.png'],
      ).uncertain,
      isNotEmpty,
    );
  });

  test('filtered reports count matching history and split inactive cards', () {
    final now = DateTime(2026, 3, 9, 12);
    final report = localStatisticsReport(
      [
        for (final id in [1, 2])
          RevlogEntry(
            id: RevlogId(Int64(now.millisecondsSinceEpoch + id)),
            cardId: Int64(id),
            buttonChosen: 3,
            reviewKind: RevlogReviewKind.review,
          ),
      ],
      now: now,
      days: 7,
      filter: true,
      cards: {
        Int64.ONE: (type: 2, queue: 2, interval: 21),
        Int64(3): (type: 0, queue: -1, interval: 0),
      },
    );
    expect(report.today.answerCount, 1);
    expect(report.trueRetention.allTime.youngPassed, 1);
    expect(report.cardCounts.excludingInactive.suspended, 1);
    expect(report.cardCounts.excludingInactive.newCards, 0);
    expect(report.cardCounts.includingInactive.newCards, 1);
    expect(report.cardCounts.excludingInactive.mature, 1);
  });

  test(
    'unfiltered report retains history for cards absent from current set',
    () {
      final now = DateTime(2026, 3, 9, 12);
      final oldCardReview = RevlogEntry(
        id: RevlogId(Int64(now.millisecondsSinceEpoch)),
        cardId: Int64(99),
        buttonChosen: 3,
        takenMillis: 1200,
        lastInterval: 21,
        reviewKind: RevlogReviewKind.review,
      );

      final report = localStatisticsReport(
        [oldCardReview],
        now: now,
        days: 7,
        cards: {Int64.ONE: (type: 0, queue: 0, interval: 0)},
      );

      expect(report.cardCounts.includingInactive.newCards, 1);
      expect(report.cardCounts.includingInactive.mature, 0);
      expect(report.today.answerCount, 1);
      expect(report.today.answerMillis, 1200);
      expect(report.reviews.count[0]!.mature, 1);
    },
  );

  test('local report follows the configured study-day rollover', () {
    final now = DateTime(2026, 3, 10, 2);
    final entry = RevlogEntry(
      id: RevlogId(Int64(DateTime(2026, 3, 9, 23).millisecondsSinceEpoch)),
      buttonChosen: 2,
      reviewKind: RevlogReviewKind.review,
    );

    final report = localStatisticsReport(
      [entry],
      now: now,
      days: 7,
      rollover: const Duration(hours: 4),
    );

    expect(report.today.answerCount, 1);
    expect(report.reviews.count.keys, [0]);
  });

  test('local report keeps the civil rollover across a DST transition', () {
    final now = DateTime(2026, 3, 8, 4, 30);
    final entry = RevlogEntry(
      id: RevlogId(Int64(DateTime(2026, 3, 8, 4, 15).millisecondsSinceEpoch)),
      buttonChosen: 2,
      reviewKind: RevlogReviewKind.review,
    );

    final report = localStatisticsReport(
      [entry],
      now: now,
      days: 7,
      rollover: const Duration(hours: 4),
    );

    expect(report.today.answerCount, 1);
    expect(report.reviews.count.keys, [0]);
  });

  test('local report preserves fractional collection rollover times', () {
    final now = DateTime(2026, 3, 10, 4, 45);
    final beforeCutoff = RevlogEntry(
      id: RevlogId(Int64(DateTime(2026, 3, 10, 4, 15).millisecondsSinceEpoch)),
      buttonChosen: 2,
      reviewKind: RevlogReviewKind.review,
    );

    final report = localStatisticsReport(
      [beforeCutoff],
      now: now,
      days: 7,
      rollover: const Duration(hours: 4, minutes: 30),
    );

    expect(report.today.answerCount, 0);
    expect(report.reviews.count.keys, [-1]);
  });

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
      expect(report.reviews.count.keys, unorderedEquals([0, -1, -2]));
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
