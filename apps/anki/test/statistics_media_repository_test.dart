/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/core_backend_transport_stub.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks_proto;
import 'package:anki_backend_protocol/anki/media.pb.dart'
    show CheckMediaResponse, TrashMediaFilesRequest;
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    show OpChangesWithCount;
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences,
        GraphPreferences_Weekday,
        GraphsRequest,
        GraphsResponse,
        GraphsResponse_Today,
        GraphsResponse_CardCounts,
        GraphsResponse_CardCounts_Counts;
import 'package:anki_backend_protocol/anki/tags.pb.dart'
    show NoteIdsAndTagsRequest;
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:fixnum/fixnum.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('daily local count and elapsed milliseconds use existing finite eligibility and day boundaries', () {
    const day = 86400;
    const cutoff = 800 * day;
    int start(int days) => (cutoff - days * day) * 1000;
    models.RevlogEntry event(
      int id,
      int millis,
      models.RevlogReviewKind kind, {
      int rating = 3,
      int last = 21,
    }) => models.RevlogEntry(
      id: models.RevlogId(Int64(id)),
      buttonChosen: rating,
      takenMillis: millis,
      reviewKind: kind,
      lastInterval: last,
    );
    final rows = [
      event(start(0) - 1, 125, models.RevlogReviewKind.learning),
      event(start(0) - 2, 1250, models.RevlogReviewKind.review, last: 20),
      event(start(0) - 3, 60999, models.RevlogReviewKind.review),
      event(start(1), 0, models.RevlogReviewKind.relearning),
      event(start(1) - 1, 15, models.RevlogReviewKind.filtered),
      event(start(8), 250, models.RevlogReviewKind.review),
      event(start(8) - 1, 500, models.RevlogReviewKind.review),
      event(start(366), 999, models.RevlogReviewKind.review),
      event(start(366) - 1, 1000, models.RevlogReviewKind.review),
      event(start(0), 999999, models.RevlogReviewKind.review),
      event(start(0) + 1, 999999, models.RevlogReviewKind.review),
      event(start(0) - 4, 999999, models.RevlogReviewKind.manual),
      event(start(0) - 5, 999999, models.RevlogReviewKind.rescheduled),
      event(start(0) - 6, 999999, models.RevlogReviewKind.review, rating: 0),
      event(start(0) - 7, 999999, models.RevlogReviewKind.review, rating: 5),
    ];
    GraphsResponse report(int days) => localStatisticsReport(
      rows,
      now: DateTime.utc(2026),
      nextDayAt: cutoff,
      localOffsetSeconds: 0,
      days: days,
    );
    Map<int, List<int>> project(
      GraphsResponse response, {
      required bool time,
    }) => {
      for (final entry
          in (time ? response.reviews.time : response.reviews.count).entries)
        entry.key: [
          entry.value.learn,
          entry.value.relearn,
          entry.value.young,
          entry.value.mature,
          entry.value.filtered,
        ],
    };
    final week = report(7);
    expect(project(week, time: false), {
      0: [1, 0, 1, 1, 0],
      -1: [0, 1, 0, 0, 1],
      -8: [0, 0, 0, 1, 0],
    });
    expect(project(week, time: true), {
      0: [125, 0, 1250, 60999, 0],
      -1: [0, 0, 0, 0, 15],
      -8: [0, 0, 0, 250, 0],
    });
    expect(project(report(31), time: true)[-8], [0, 0, 0, 750, 0]);
    expect(project(report(365), time: true)[-366], [0, 0, 0, 999, 0]);
    expect(project(report(0), time: true)[-366], [0, 0, 0, 1999, 0]);
    // The local summary intentionally retains its existing future/rating
    // policy; this is not claimed to match Core's broader raw history.
    expect(project(week, time: true)[0], [125, 0, 1250, 60999, 0]);
  });

  test('retention uses raw bounds and six half-open periods', () {
    const day = 86400;
    const cutoff = day * 400;
    models.RevlogEntry event(
      int millis,
      int button,
      int interval, {
      models.RevlogReviewKind kind = models.RevlogReviewKind.review,
      int factor = 2500,
    }) => models.RevlogEntry(
      id: models.RevlogId(Int64(millis)),
      buttonChosen: button,
      lastInterval: interval,
      easeFactor: factor,
      reviewKind: kind,
    );
    int start(int days) => (cutoff - days * day) * 1000;
    final rows = [
      event(start(0) - 1, 1, 20),
      event(start(0) - 2, 2, 21),
      event(start(1), 3, 0),
      event(start(1) - 1, 4, 21),
      event(start(2), 5, -1),
      event(start(2) - 1, 1, 21),
      event(start(7), 2, -day, kind: models.RevlogReviewKind.learning),
      event(
        start(7) - 1,
        2,
        -day + 1,
        kind: models.RevlogReviewKind.relearning,
      ),
      event(start(8), 3, 1, kind: models.RevlogReviewKind.relearning),
      event(start(8) - 1, 1, 1),
      event(start(30), 1, 20, kind: models.RevlogReviewKind.filtered),
      event(
        start(30) + 1,
        1,
        20,
        kind: models.RevlogReviewKind.filtered,
        factor: 0,
      ),
      event(start(30) - 1, 2, 21),
      event(start(365), 1, 21),
      event(start(365) - 1, 2, 20),
      event(start(0), 1, 21),
      event(start(0) + 1, 1, 21),
      event(start(0) - 3, 0, 21, kind: models.RevlogReviewKind.manual),
      event(start(0) - 4, 0, 21, kind: models.RevlogReviewKind.rescheduled),
    ];
    GraphsResponse calculate(
      int days,
      List<models.RevlogEntry> entries, {
      int nextDay = cutoff,
    }) => localStatisticsReport(
      entries,
      now: DateTime.utc(2026),
      days: days,
      nextDayAt: nextDay,
      localOffsetSeconds: 0,
    );
    List<List<int>> values(GraphsResponse report) {
      final r = report.trueRetention;
      return [
        for (final p in [
          r.today,
          r.yesterday,
          r.week,
          r.month,
          r.year,
          r.allTime,
        ])
          [p.youngPassed, p.youngFailed, p.maturePassed, p.matureFailed],
      ];
    }

    expect(values(calculate(0, rows)), [
      [1, 1, 1, 0],
      [1, 0, 1, 0],
      [3, 1, 2, 1],
      [4, 3, 2, 1],
      [4, 3, 3, 2],
      [5, 3, 3, 2],
    ]);
    expect(values(calculate(7, rows)), [
      [1, 1, 1, 0],
      [1, 0, 1, 0],
      [3, 1, 2, 1],
      [4, 1, 2, 1],
      [4, 1, 2, 1],
      [4, 1, 2, 1],
    ]);
    expect(values(calculate(31, rows)), [
      [1, 1, 1, 0],
      [1, 0, 1, 0],
      [3, 1, 2, 1],
      [4, 3, 2, 1],
      [4, 3, 3, 1],
      [4, 3, 3, 1],
    ]);
    expect(values(calculate(365, rows)), [
      [1, 1, 1, 0],
      [1, 0, 1, 0],
      [3, 1, 2, 1],
      [4, 3, 2, 1],
      [4, 3, 3, 2],
      [5, 3, 3, 2],
    ]);
    // Raw -1 ms truncates to second zero, but Core's days=0 SQL excludes it.
    final nearEpoch = calculate(0, [
      event(-1, 1, 21),
      event(0, 2, 21),
    ], nextDay: day);
    expect(values(nearEpoch).first, [0, 0, 1, 0]);
    expect(values(nearEpoch).last, [0, 0, 1, 0]);
  });

  test('SM-2 ease uses raw factor bins and f32 median, not the mean', () {
    GraphsResponse calculate(List<int> factors) => localStatisticsReport(
      [],
      now: DateTime.utc(2026),
      days: 0,
      cards: {
        for (final (index, _) in factors.indexed)
          Int64(index + 1): (type: 2, queue: -1, interval: 21),
      },
      easeCards: {
        for (final (index, factor) in factors.indexed)
          Int64(index + 1): (factor: factor, hasMemoryState: false),
      },
    );
    final even = calculate([2499, 2500]);
    expect(even.eases.eases, {249: 1, 250: 1});
    expect(even.eases.average, (Float32List(1)..[0] = 249.95)[0]);
    final odd = calculate([0, 2499, 65535]);
    expect(odd.eases.eases, {0: 1, 249: 1, 6553: 1});
    expect(odd.eases.average, (Float32List(1)..[0] = 249.9)[0]);
    final empty = calculate([]);
    expect(empty.hasEases(), isTrue);
    expect(empty.eases.eases, isEmpty);
    expect(empty.eases.average, 0);
    expect(calculate([65536]).hasEases(), isFalse);
    expect(calculate([-1]).hasEases(), isFalse);
    expect(
      localStatisticsReport([], now: DateTime.utc(2026), days: 0).hasEases(),
      isFalse,
    );
  });

  test(
    'SQLite ease uses actual card memory and selected deck, with no writes',
    () async {
      final directory = Directory.systemTemp.createTempSync('anki-ease-');
      final filename = '${directory.path}/collection.anki2';
      late Database db;
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => filename,
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => db = sqlite3.open(path),
        ),
      );
      final repository = CollectionStatisticsMediaProvider(
        runtime,
        localOffsetSecondsForNow: (_) => 0,
      );
      Future<void> open() async {
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
      }

      Map<String, Object> snapshot(Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type'),
          ('decks', 'id'),
          ('deck_config', 'id'),
          ('config', 'key'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
      Map<String, Object> coldSnapshot() {
        final connection = sqlite3.open(filename, mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(connection);
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      try {
        await open();
        final storage = runtime.storage!;
        await storage.writeCollectionConfig('fsrs', false);
        final parent = await storage.getOrCreateNormalDeck('Ease parent');
        final child = await storage.getOrCreateNormalDeck('Ease parent::Child');
        final other = await storage.getOrCreateNormalDeck('Ease other');
        final bad = await storage.getOrCreateNormalDeck('Ease malformed');
        final filtered = storage.decks.addDeck(
          models.Deck(
            name: 'Ease filtered',
            kind: models.DeckKind.filtered(decks_proto.Deck_Filtered()),
          ),
        );
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final basic = types.firstWhere((type) => type.name == 'Basic');
        var seed = 100;
        late Int64 badId;
        late Int64 memoryId;
        for (final (type, queue, factor, data, deck, original) in [
          (2, 2, 2499, '', parent.id, Int64.ZERO),
          (3, -2, 2500, '{}', child.id, Int64.ZERO),
          (2, -1, 2000, '{', child.id, Int64.ZERO),
          (2, 2, 3000, '{"s":2,"d":3}', child.id, Int64.ZERO),
          (2, 2, 1999, '{"s":2}', child.id, Int64.ZERO),
          (3, -3, 2600, '{"s":2,"d":3,"cd":7}', parent.id, Int64.ZERO),
          (0, 0, 6000, '{"s":2,"d":3}', parent.id, Int64.ZERO),
          (1, 1, 4000, '{"s":"bad","d":3}', child.id, Int64.ZERO),
          (2, 2, 2700, '{"s":2,"d":"bad"}', filtered.id, child.id),
          (2, 2, 5000, '{}', other.id, Int64.ZERO),
          (2, 2, 3100, '{}', bad.id, Int64.ZERO),
        ]) {
          final note =
              models.Note.newNote(basic, randomU64: () => BigInt.from(seed++))
                ..setField(0, 'Ease fixture $seed')
                ..setField(1, 'Answer')
                ..prepareForUpdate(basic, normalizeText: false);
          await storage.addNote(note);
          final id = await storage.addCard(
            models.Card.newCard(
              noteId: note.id,
              templateIdx: 0,
              deckId: deck,
              due: 0,
            ),
          );
          db.execute(
            'UPDATE cards SET type=?,queue=?,ivl=21,factor=?,data=?,odid=? WHERE id=?',
            [type, queue, factor, data, original.toInt(), id.toInt()],
          );
          if (deck == bad.id) badId = id;
          if (factor == 3000) memoryId = id;
        }
        // A real rated review in the selected malformed-factor deck makes
        // every unrelated chart comparison meaningful, not only presence bits.
        final clock = DateTime.now();
        final timing = storage.timingTodayForNow(now: clock);
        final cutoff = timing.nextDayAt;
        final day = timing.daysElapsed;
        db.execute('UPDATE cards SET due=? WHERE id=?', [
          day + 2,
          badId.toInt(),
        ]);
        db.execute(
          'INSERT INTO revlog (id,cid,usn,ease,ivl,lastIvl,factor,time,type) VALUES (?,?,?,?,?,?,?,?,?)',
          [
            clock.millisecondsSinceEpoch,
            badId.toInt(),
            0,
            3,
            25,
            21,
            3100,
            500,
            1,
          ],
        );
        void sameDay() {
          final timing = runtime.storage!.timingTodayForNow();
          expect(timing.nextDayAt, cutoff);
          expect(timing.daysElapsed, day);
        }

        await runtime.flushPendingWrites();
        var baseline = snapshot(db);
        Future<void> query(
          String search,
          int days,
          Map<int, int> bins,
          double average,
        ) async {
          final result = await repository.loadStatisticsReport(
            search: search,
            days: days,
          );
          expect(result.hasEases(), isTrue, reason: search);
          expect(result.eases.eases, bins, reason: search);
          expect(
            result.eases.average,
            (Float32List(1)..[0] = average)[0],
            reason: search,
          );
          // New independent FSRS graphs are known-empty for valid no-memory
          // selections, but corrupt selected CardData still makes them absent.
          final knownEmpty =
              search == 'deck:"Ease other"' || search == 'deck:Missing';
          expect(result.hasDifficulty(), knownEmpty);
          expect(result.hasStability(), knownEmpty);
          if (knownEmpty) {
            expect(result.difficulty.eases, isEmpty);
            expect(result.difficulty.average, 0);
            expect(result.stability.intervals, isEmpty);
          }
          expect(result.hasAdded(), isTrue);
          expect(result.hasIntervals(), isTrue);
          expect(result.hasFutureDue(), isTrue);
          expect(result.hasHours(), isTrue);
          expect(result.hasButtons(), isTrue);
          final retention = result.trueRetention;
          expect(result.hasTrueRetention(), isTrue);
          final selectedReview = search.isEmpty;
          expect(retention.today.maturePassed, selectedReview ? 1 : 0);
          expect(retention.yesterday.maturePassed, 0);
          for (final period in [
            retention.week,
            retention.month,
            retention.year,
            retention.allTime,
          ]) {
            expect(period.maturePassed, selectedReview ? 1 : 0);
            expect(period.youngPassed, 0);
            expect(period.youngFailed, 0);
            expect(period.matureFailed, 0);
          }
          expect(snapshot(db), baseline);
        }

        Future<void> check() async {
          const parentBins = {199: 1, 200: 1, 249: 1, 250: 1, 260: 1, 270: 1};
          for (final days in [0, 7, 31]) {
            await query('deck:"Ease parent"', days, parentBins, 249.95);
          }
          await query('deck:"Ease parent::Child"', 7, {
            199: 1,
            200: 1,
            250: 1,
            270: 1,
          }, 225);
          await query('deck:filtered', 0, {270: 1}, 270);
          await query('deck:"Ease other"', 7, {500: 1}, 500);
          await query('deck:Missing', 7, {}, 0);
          await query('', 0, {
            199: 1,
            200: 1,
            249: 1,
            250: 1,
            260: 1,
            270: 1,
            310: 1,
            500: 1,
          }, 255);
        }

        await check();
        // A malformed factor on an FSRS-memory-bearing card is not an
        // eligible SM-2 input and must not suppress the valid ease graph.
        db.execute('UPDATE cards SET factor=-1 WHERE id=?', [memoryId.toInt()]);
        final malformedMemory = snapshot(db);
        final memoryReport = await repository.loadStatisticsReport(
          search: 'deck:"Ease parent"',
        );
        expect(memoryReport.eases.eases, {
          199: 1,
          200: 1,
          249: 1,
          250: 1,
          260: 1,
          270: 1,
        });
        expect(snapshot(db), malformedMemory);
        db.execute('UPDATE cards SET factor=3000 WHERE id=?', [
          memoryId.toInt(),
        ]);
        expect(snapshot(db), baseline);
        final legacy = await runtime.storage!.statisticsCardsWithSchedule('');
        const malformedSearch = 'deck:"Ease malformed"';
        sameDay();
        final valid = await repository.loadStatisticsReport(
          search: malformedSearch,
          days: 0,
        );
        expect(valid.eases.eases, {310: 1});
        expect(valid.today.answerCount, 1);
        expect(valid.today.correctCount, 1);
        expect(valid.today.reviewCount, 1);
        expect(valid.today.matureCount, 1);
        expect(valid.today.answerMillis, 500);
        expect(valid.trueRetention.today.maturePassed, 1);
        expect(valid.reviews.count.values.single.mature, 1);
        expect(valid.reviews.time.values.single.mature, 500);
        expect(valid.buttons.allTime.mature, [0, 0, 1, 0]);
        expect(
          valid.hours.allTime.map((hour) => hour.total).reduce((a, b) => a + b),
          1,
        );
        expect(valid.cardCounts.includingInactive.mature, 1);
        expect(valid.intervals.intervals, {21: 1});
        expect(valid.futureDue.futureDue, {2: 1});
        expect(valid.added.added.values.single, 1);
        final validBytes = valid.writeToBuffer();
        final withoutEase = GraphsResponse.fromBuffer(validBytes)..clearEases();
        expect(withoutEase.hasEases(), isFalse);
        expect(valid.hasEases(), isTrue);
        expect(valid.writeToBuffer(), validBytes);
        expect(snapshot(db), baseline);
        for (final value in <Object>[-1, 65536, 1.5, 'bad factor']) {
          db.execute('UPDATE cards SET factor=? WHERE id=?', [
            value,
            badId.toInt(),
          ]);
          final malformed = snapshot(db);
          expect(
            await runtime.storage!.statisticsCardsWithSchedule(''),
            legacy,
          );
          sameDay();
          final report = await repository.loadStatisticsReport(
            search: malformedSearch,
            days: 0,
          );
          expect(report.hasEases(), isFalse);
          expect(report.hasAdded(), isTrue);
          expect(report.hasFutureDue(), isTrue);
          expect(report.hasIntervals(), isTrue);
          expect(report.hasHours(), isTrue);
          expect(report.hasButtons(), isTrue);
          sameDay();
          expect(report, withoutEase, reason: '$value');
          expect(
            report.writeToBuffer(),
            withoutEase.writeToBuffer(),
            reason: '$value',
          );
          expect(valid.writeToBuffer(), validBytes);
          expect(valid.hasEases(), isTrue);
          expect(snapshot(db), malformed);
        }
        db.execute('UPDATE cards SET factor=3100 WHERE id=?', [badId.toInt()]);
        expect(snapshot(db), baseline);

        // The nonempty real statistics search yields at its shared context /
        // queued search await. Admit it while ready, then synchronously rotate
        // the common lifecycle before any continuation can return the report.
        final originalOwner = runtime.storage;
        final epoch = runtime.sqliteViewEpoch;
        final lifecycle = runtime.pendingCollectionLifecycle;
        final entered = Completer<void>();
        final release = Completer<void>();
        final superseded = throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Statistics collection was superseded',
          ),
        );
        expect(runtime.sqliteViewReady, isTrue);
        expect(runtime.sqliteViewTransitionPending, isFalse);
        final inFlight = repository.loadStatisticsReport(
          search: malformedSearch,
          days: 0,
        );
        final stale = expectLater(inFlight, superseded);
        final switching = runtime.switchProfile(ProfileId.defaultId, () async {
          entered.complete();
          await release.future;
        });
        try {
          await entered.future.timeout(const Duration(seconds: 10));
          expect(runtime.storage, same(originalOwner));
          expect(runtime.openProfileId, ProfileId.defaultId);
          expect(runtime.sqliteViewTransitionPending, isTrue);
          expect(runtime.pendingCollectionLifecycle, isNot(same(lifecycle)));
          expect(runtime.sqliteViewEpoch, isNot(same(epoch)));
          await stale.timeout(const Duration(seconds: 10));
          await expectLater(
            repository.loadStatisticsReport(search: malformedSearch, days: 0),
            superseded,
          ).timeout(const Duration(seconds: 10));
          expect(snapshot(db), baseline);
        } finally {
          release.complete();
          await switching.timeout(const Duration(seconds: 10));
        }
        expect(runtime.storage, same(originalOwner));
        expect(runtime.openProfileId, ProfileId.defaultId);
        expect(runtime.sqliteViewReady, isTrue);
        expect(runtime.sqliteViewTransitionPending, isFalse);
        sameDay();
        final fresh = await repository.loadStatisticsReport(
          search: malformedSearch,
          days: 0,
        );
        expect(fresh, valid);
        expect(fresh.writeToBuffer(), validBytes);
        expect(snapshot(db), baseline);

        await runtime.storage!.writeCollectionConfig('fsrs', true);
        await runtime.flushPendingWrites();
        baseline = snapshot(db);
        await check();
        await runtime.close();
        expect(coldSnapshot(), baseline);
        await open();
        await check();
        await runtime.close();
        expect(coldSnapshot(), baseline);
      } finally {
        await runtime.close();
        directory.deleteSync(recursive: true);
      }
    },
  );

  test('hourly answers use raw bounds and the current offset', () {
    const cutoff = 86400 * 1000;
    models.RevlogEntry event(int millis, int button) => models.RevlogEntry(
      id: models.RevlogId(Int64(millis)),
      buttonChosen: button,
    );
    final report = localStatisticsReport(
      [
        event((cutoff - 8 * 86400) * 1000 - 1, 1),
        event((cutoff - 8 * 86400) * 1000, 0),
        event(cutoff * 1000, 5),
        event(cutoff * 1000 + 1, 4),
      ],
      now: DateTime.utc(2026),
      days: 7,
      nextDayAt: cutoff,
      localOffsetSeconds: -1800,
    );
    expect(report.hours.oneMonth[23].total, 3);
    expect(report.hours.oneMonth[23].correct, 2);
    expect(report.buttons.oneMonth.learning, [0, 0, 0, 1]);
    expect(report.today.answerCount, 0);
    // An included event at UTC 23:45 crosses midnight with +00:30.
    final positive = localStatisticsReport(
      [event((cutoff - 900) * 1000, 3)],
      now: DateTime.utc(2026),
      days: 7,
      nextDayAt: cutoff,
      localOffsetSeconds: 1800,
    );
    expect(positive.hours.oneMonth.map((hour) => hour.total), [
      1,
      ...List.filled(23, 0),
    ]);
    expect(positive.hours.oneMonth.map((hour) => hour.correct), [
      1,
      ...List.filled(23, 0),
    ]);
    expect(positive.buttons.oneMonth.learning, [0, 0, 1, 0]);

    // The raw all-time bound admits stamp zero. Signed integer division
    // truncates -1 second toward zero, not to the previous hour.
    final nearEpoch = localStatisticsReport(
      [event(0, 2)],
      now: DateTime.utc(2026),
      days: 0,
      nextDayAt: cutoff,
      localOffsetSeconds: -1,
    );
    expect(nearEpoch.hours.allTime.map((hour) => hour.total), [
      1,
      ...List.filled(23, 0),
    ]);
    expect(nearEpoch.hours.allTime.map((hour) => hour.correct), [
      1,
      ...List.filled(23, 0),
    ]);
    expect(nearEpoch.buttons.allTime.learning, [0, 1, 0, 0]);

    final zero = localStatisticsReport(
      [event(-1, 1)],
      now: DateTime.utc(2026),
      days: 0,
      nextDayAt: cutoff,
      localOffsetSeconds: 1800,
    );
    expect(zero.hasHours(), isTrue);
    expect(zero.hasButtons(), isTrue);
    expect(zero.hours.allTime.map((hour) => hour.total), List.filled(24, 0));
    expect(zero.buttons.allTime.learning, [0, 0, 0, 0]);
    final epochBaseline = localStatisticsReport(
      [event(0, 1)],
      now: DateTime.utc(2026),
      days: 0,
      nextDayAt: cutoff,
      localOffsetSeconds: 0,
    );
    expect(epochBaseline.hasHours(), isTrue);
    expect(epochBaseline.hours.allTime[0].total, 1);
    final baselineBytes = epochBaseline.writeToBuffer();
    final withoutHours = GraphsResponse.fromBuffer(baselineBytes)..clearHours();
    expect(epochBaseline.hasHours(), isTrue);
    expect(epochBaseline.writeToBuffer(), baselineBytes);
    expect(withoutHours.hasHours(), isFalse);
    for (final offset in [-3600, -3601]) {
      final invalidHour = localStatisticsReport(
        [event(0, 1)],
        now: DateTime.utc(2026),
        days: 0,
        nextDayAt: cutoff,
        localOffsetSeconds: offset,
      );
      expect(invalidHour.hasHours(), isFalse);
      expect(invalidHour.hasButtons(), isTrue);
      expect(invalidHour.buttons.allTime.learning, [1, 0, 0, 0]);
      expect(invalidHour, withoutHours);
      expect(invalidHour.writeToBuffer(), withoutHours.writeToBuffer());
    }
    // Filtered history is deliberately ineligible for Hours, even when its
    // local timestamp would have a negative hour. Buttons still count it.
    final ineligible = localStatisticsReport(
      [
        models.RevlogEntry(
          id: const models.RevlogId(Int64.ZERO),
          buttonChosen: 2,
          reviewKind: models.RevlogReviewKind.filtered,
        ),
      ],
      now: DateTime.utc(2026),
      days: 0,
      nextDayAt: cutoff,
      localOffsetSeconds: -3600,
    );
    expect(ineligible.hasHours(), isTrue);
    expect(
      ineligible.hours.allTime.map((hour) => hour.total),
      List.filled(24, 0),
    );
    expect(ineligible.buttons.allTime.learning, [0, 1, 0, 0]);
  });

  test('SQLite unavailable Hours preserves other graphs on reopen', () async {
    final directory = Directory.systemTemp.createTempSync('anki-hours-offset-');
    final filename = '${directory.path}/collection.anki2';
    late Database db;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => filename,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (path) => db = sqlite3.open(path),
      ),
    );
    var offset = 0;
    final repository = CollectionStatisticsMediaProvider(
      runtime,
      localOffsetSecondsForNow: (_) => offset,
    );
    Future<void> open() async {
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
    }

    Map<String, Object> snapshot(Database connection) => {
      for (final (table, order) in [
        ('notes', 'id'),
        ('cards', 'id'),
        ('revlog', 'id'),
        ('graves', 'oid, type'),
        ('decks', 'id'),
        ('config', 'key'),
      ])
        table: [
          for (final row in connection.select(
            'SELECT * FROM $table ORDER BY $order',
          ))
            row.values.toList(),
        ],
    };
    Map<String, Object> coldSnapshot() {
      final connection = sqlite3.open(filename, mode: OpenMode.readOnly);
      try {
        registerUnicaseCollation(connection);
        return snapshot(connection);
      } finally {
        connection.close();
      }
    }

    try {
      await open();
      final storage = runtime.storage!;
      final now = DateTime.now();
      final timing = storage.timingTodayForNow(now: now);
      final cutoff = timing.nextDayAt;
      final types = await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      );
      final basic = types.firstWhere((type) => type.name == 'Basic');
      final note = models.Note.newNote(basic, randomU64: () => BigInt.from(123))
        ..setField(0, 'Hourly offset fixture')
        ..setField(1, 'Answer')
        ..prepareForUpdate(basic, normalizeText: false);
      await storage.addNote(note);
      final card = await storage.addCard(
        models.Card.newCard(
          noteId: note.id,
          templateIdx: 0,
          deckId: Int64.ONE,
          due: 0,
        ),
      );
      db.execute('UPDATE cards SET type=?,queue=?,due=?,ivl=? WHERE id=?', [
        2,
        2,
        timing.daysElapsed + 2,
        10,
        card.toInt(),
      ]);
      // The real SQLite int64 ID permits zero. A second rated entry belongs
      // to the current rollover day rather than the epoch.
      for (final (id, kind, button, last) in [
        (0, 0, 1, -60),
        (now.millisecondsSinceEpoch, 1, 3, 20),
      ]) {
        db.execute(
          'INSERT INTO revlog (id,cid,usn,ease,ivl,lastIvl,factor,time,type) VALUES (?,?,?,?,?,?,?,?,?)',
          [id, card.toInt(), 0, button, 1, last, 2500, 100, kind],
        );
      }
      await runtime.flushPendingWrites();
      final before = snapshot(db);
      expect(db.select('SELECT id FROM revlog ORDER BY id').first['id'], 0);

      Future<void> check() async {
        expect(runtime.storage!.timingTodayForNow().nextDayAt, cutoff);
        offset = 0;
        final valid = await repository.loadStatisticsReport(days: 0);
        expect(valid.hasHours(), isTrue);
        expect(
          valid.hours.allTime.map((hour) => hour.total).reduce((a, b) => a + b),
          2,
        );
        expect(valid.buttons.allTime.learning, [1, 0, 0, 0]);
        expect(valid.buttons.allTime.young, [0, 0, 1, 0]);
        expect(valid.buttons.allTime.mature, [0, 0, 0, 0]);
        expect(valid.today.answerCount, 1);
        expect(valid.today.correctCount, 1);
        expect(valid.cardCounts.includingInactive.young, 1);
        expect(valid.futureDue.futureDue, {2: 1});
        expect(snapshot(db), before);
        final validBytes = valid.writeToBuffer();
        final withoutHours = GraphsResponse.fromBuffer(validBytes)
          ..clearHours();
        expect(valid.hasHours(), isTrue);
        expect(valid.writeToBuffer(), validBytes);
        expect(withoutHours.hasHours(), isFalse);
        offset = -3600;
        final invalid = await repository.loadStatisticsReport(days: 0);
        expect(invalid.hasHours(), isFalse);
        expect(invalid, withoutHours);
        expect(invalid.writeToBuffer(), withoutHours.writeToBuffer());
        expect(snapshot(db), before);

        final recent = await repository.loadStatisticsReport(days: 7);
        expect(recent.hasHours(), isTrue);
        expect(
          recent.hours.allTime
              .map((hour) => hour.total)
              .reduce((a, b) => a + b),
          1,
        );
        expect(recent.buttons.allTime.learning, [0, 0, 0, 0]);
        expect(recent.buttons.allTime.young, [0, 0, 1, 0]);
        expect(recent.today.answerCount, 1);
        expect(recent.futureDue.futureDue, {2: 1});
        expect(snapshot(db), before);
      }

      await check();
      await runtime.close();
      expect(coldSnapshot(), before);
      await open();
      await check();
      await runtime.close();
      expect(coldSnapshot(), before);
    } finally {
      await runtime.close();
      directory.deleteSync(recursive: true);
    }
  });

  test(
    'SQLite answer graphs preserve exact review history on reopen',
    () async {
      final directory = Directory.systemTemp.createTempSync('anki-answers-');
      final filename = '${directory.path}/collection.anki2';
      late Database db;
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => filename,
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => db = sqlite3.open(path),
        ),
      );
      final repository = CollectionStatisticsMediaProvider(runtime);
      Future<void> open() async {
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
      }

      Map<String, Object> snapshot(Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid, type'),
          ('decks', 'id'),
          ('config', 'key'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
      Map<String, Object> coldSnapshot() {
        final connection = sqlite3.open(filename, mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(connection);
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      try {
        await open();
        final storage = runtime.storage!;
        final cutoff = storage.timingTodayForNow().nextDayAt;
        final offset = DateTime.now().timeZoneOffset.inSeconds;
        final parent = await storage.getOrCreateNormalDeck('Answers parent');
        final child = await storage.getOrCreateNormalDeck(
          'Answers parent::Child',
        );
        final other = await storage.getOrCreateNormalDeck('Answers other');
        final filtered = storage.decks.addDeck(
          models.Deck(
            name: 'Answers filtered',
            kind: models.DeckKind.filtered(decks_proto.Deck_Filtered()),
          ),
        );
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final basic = types.firstWhere((type) => type.name == 'Basic');
        final ids = <Int64>[];
        for (final deck in [parent.id, child.id, filtered.id, other.id]) {
          final note =
              models.Note.newNote(
                  basic,
                  randomU64: () => BigInt.from(100 + ids.length),
                )
                ..setField(0, 'Answers fixture ${ids.length}')
                ..setField(1, 'Answer')
                ..prepareForUpdate(basic, normalizeText: false);
          await storage.addNote(note);
          ids.add(
            await storage.addCard(
              models.Card.newCard(
                noteId: note.id,
                templateIdx: 0,
                deckId: deck,
                due: 0,
              ),
            ),
          );
        }
        db.execute('UPDATE cards SET odid=? WHERE id=?', [
          child.id.toInt(),
          ids[2].toInt(),
        ]);
        final events = <(int, int, int, int, int, int)>[
          // deck index, days before cutoff, millisecond delta, kind, button, lastIvl
          (0, 0, 1, 0, 0, -60),
          (0, 0, 2, 0, 5, -60),
          (0, 8, 0, 0, 1, -60),
          (0, 8, -1, 0, 2, -60),
          (1, 30, 0, 1, 2, 20),
          (1, 30, -1, 1, 3, 21),
          (1, 90, 0, 2, 4, -60),
          (1, 90, -1, 1, 1, -60),
          (2, 365, 0, 3, 3, 21),
          (2, 365, -1, 1, 4, 21),
          (2, 1, 0, 4, 1, 21),
          (2, 1, 1, 5, 2, 21),
          (3, 2, 0, 1, 3, 20),
        ];
        for (final (deck, day, delta, kind, button, last) in events) {
          db.execute(
            'INSERT INTO revlog (id,cid,usn,ease,ivl,lastIvl,factor,time,type) VALUES (?,?,?,?,?,?,?,?,?)',
            [
              (cutoff - day * 86400) * 1000 + delta,
              ids[deck].toInt(),
              0,
              button,
              1,
              last,
              2500,
              100,
              kind,
            ],
          );
        }
        await runtime.flushPendingWrites();
        final before = snapshot(db);
        final baseHour = ((cutoff + offset) ~/ 3600) % 24;
        final previousHour = ((cutoff - 1 + offset) ~/ 3600) % 24;
        Future<void> query(
          String search,
          int days,
          List<(int, int, int, int)> totals,
          List<List<int>> expectedButtons,
        ) async {
          final report = await repository.loadStatisticsReport(
            search: search,
            days: days,
          );
          final hours = [
            report.hours.oneMonth,
            report.hours.threeMonths,
            report.hours.oneYear,
            report.hours.allTime,
          ];
          final buttons = [
            report.buttons.oneMonth,
            report.buttons.threeMonths,
            report.buttons.oneYear,
            report.buttons.allTime,
          ];
          expect(report.hasHours(), isTrue);
          expect(report.hasButtons(), isTrue);
          for (var period = 0; period < 4; period++) {
            final (base, correct, previous, previousCorrect) = totals[period];
            expect(hours[period].map((hour) => hour.total), [
              for (var i = 0; i < 24; i++)
                (i == baseHour ? base : 0) + (i == previousHour ? previous : 0),
            ], reason: search);
            expect(hours[period].map((hour) => hour.correct), [
              for (var i = 0; i < 24; i++)
                (i == baseHour ? correct : 0) +
                    (i == previousHour ? previousCorrect : 0),
            ], reason: search);
            expect(
              [
                ...buttons[period].learning,
                ...buttons[period].young,
                ...buttons[period].mature,
              ],
              expectedButtons[period],
              reason: search,
            );
          }
          expect(snapshot(db), before);
        }

        const zero = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
        Future<void> check() async {
          expect(runtime.storage!.timingTodayForNow().nextDayAt, cutoff);
          await query(
            'deck:"Answers parent"',
            7,
            List.filled(4, (3, 1, 0, 0)),
            List.filled(4, [1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]),
          );
          await query(
            'deck:"Answers parent"',
            31,
            [(4, 2, 1, 1), (4, 2, 2, 2), (4, 2, 2, 2), (4, 2, 2, 2)],
            [
              [1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0],
              [1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0],
              [1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0],
              [1, 1, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0],
            ],
          );
          await query(
            'deck:"Answers other"',
            0,
            List.filled(4, (1, 1, 0, 0)),
            List.filled(4, [0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0]),
          );
          await query(
            'deck:filtered',
            0,
            [(0, 0, 0, 0), (0, 0, 0, 0), (0, 0, 0, 0), (0, 0, 1, 1)],
            [
              zero,
              zero,
              [0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0],
              [0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1],
            ],
          );
          await query(
            '',
            0,
            [(5, 3, 1, 1), (6, 4, 2, 2), (6, 4, 3, 2), (6, 4, 4, 3)],
            [
              [1, 1, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0],
              [1, 1, 0, 1, 0, 1, 1, 0, 0, 0, 1, 0],
              [1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 1, 0],
              [1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 1, 1],
            ],
          );
          await query(
            'deck:Missing',
            0,
            List.filled(4, (0, 0, 0, 0)),
            List.filled(4, zero),
          );
        }

        await check();
        await runtime.close();
        expect(coldSnapshot(), before);
        await open();
        await check();
        await runtime.close();
        expect(coldSnapshot(), before);
      } finally {
        await runtime.close();
        directory.deleteSync(recursive: true);
      }
    },
  );

  test('future due uses the strict epoch threshold and f32 daily load', () {
    const cutoff = 1000172801;
    const today = 5;
    StatisticsScheduledCard card(int due) => (
      type: 2,
      queue: 2,
      interval: 10,
      due: due,
      originalDue: 0,
      originalDeckId: Int64.ZERO,
    );
    final report = localStatisticsReport(
      [],
      now: DateTime.utc(2026),
      days: 7,
      nextDayAt: cutoff,
      daysElapsed: today,
      scheduledCards: {
        Int64(1): card(1000000000),
        Int64(2): card(1000000001),
        Int64(3): card(cutoff - 86400),
        Int64(4): card(cutoff - 86399),
        Int64(5): card(cutoff + 86399),
        Int64(6): card(cutoff + 86400),
      },
    );
    expect(report.hasFutureDue(), isTrue);
    expect(report.futureDue.futureDue, {
      999999995: 1,
      -2: 1,
      -1: 1,
      0: 2,
      1: 1,
    });
    expect(report.futureDue.haveBacklog, isTrue);
    // Ten f32 additions of f32(1/10) cross one; the corresponding f64
    // accumulation is 0.9999999999999999 and would truncate to zero.
    final rounding = localStatisticsReport(
      [],
      now: DateTime.utc(2026),
      days: 0,
      nextDayAt: cutoff,
      daysElapsed: today,
      scheduledCards: {
        for (var index = 1; index <= 10; index++) Int64(index): card(today + 1),
      },
    );
    expect(rounding.futureDue.dailyLoad, 1);
    expect(rounding.futureDue.futureDue, {1: 10});
    expect(rounding.futureDue.haveBacklog, isFalse);
    final unknown = localStatisticsReport([], now: DateTime.utc(2026), days: 0);
    expect(unknown.hasFutureDue(), isFalse);
  });

  test(
    'SQLite future due uses actual selected scheduling and survives reopen',
    () async {
      final directory = Directory.systemTemp.createTempSync('anki-future-due-');
      final filename = '${directory.path}/collection.anki2';
      late Database db;
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => filename,
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => db = sqlite3.open(path),
        ),
      );
      final repository = CollectionStatisticsMediaProvider(runtime);
      Future<void> open() async {
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
      }

      Map<String, Object> snapshot(Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid, type'),
          ('decks', 'id'),
          ('config', 'key'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
      Map<String, Object> coldSnapshot() {
        final connection = sqlite3.open(filename, mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(connection);
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      try {
        await open();
        final storage = runtime.storage!;
        // A deterministic relative collection age, not a change during search.
        db.execute('UPDATE col SET crt=crt-?', [5 * Duration.secondsPerDay]);
        final timing = storage.timingTodayForNow();
        final today = timing.daysElapsed;
        final cutoff = timing.nextDayAt;
        expect(today, greaterThanOrEqualTo(2));
        final parent = await storage.getOrCreateNormalDeck('Forecast parent');
        final child = await storage.getOrCreateNormalDeck(
          'Forecast parent::Child',
        );
        final other = await storage.getOrCreateNormalDeck('Forecast other');
        final filtered = storage.decks.addDeck(
          models.Deck(
            name: 'Forecast filtered',
            kind: models.DeckKind.filtered(decks_proto.Deck_Filtered()),
          ),
        );
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final basic = types.firstWhere((type) => type.name == 'Basic');
        var seed = 100;
        for (final (type, queue, due, ivl, deck, odid, odue) in [
          (0, 0, today - 4, 0, parent.id, Int64.ZERO, 0),
          (0, -2, today + 3, 1, child.id, Int64.ZERO, 0),
          (2, -1, today - 3, 1, other.id, Int64.ZERO, 0),
          (2, 2, today - 1, 2, parent.id, Int64.ZERO, 0),
          (1, 1, cutoff - 86399, 0, child.id, Int64.ZERO, 0),
          (3, 1, cutoff - 86401, 4, child.id, Int64.ZERO, 0),
          (2, -2, today - 2, 1, parent.id, Int64.ZERO, 0),
          (3, -3, today, 2, child.id, Int64.ZERO, 0),
          (2, -2, today + 2, 4, child.id, Int64.ZERO, 0),
          (2, 2, cutoff + 86400, 2, filtered.id, child.id, today + 1),
          (2, 2, today + 7, 0, filtered.id, parent.id, 0),
          (2, 2, today + 1, 1, other.id, Int64.ZERO, today + 9),
        ]) {
          final note =
              models.Note.newNote(basic, randomU64: () => BigInt.from(seed++))
                ..setField(0, 'Forecast fixture $seed')
                ..setField(1, 'Answer')
                ..prepareForUpdate(basic, normalizeText: false);
          await storage.addNote(note);
          final id = await storage.addCard(
            models.Card.newCard(
              noteId: note.id,
              templateIdx: 0,
              deckId: deck,
              due: 0,
            ),
          );
          db.execute(
            'UPDATE cards SET type=?,queue=?,due=?,ivl=?,odid=?,odue=? WHERE id=?',
            [type, queue, due, ivl, odid.toInt(), odue, id.toInt()],
          );
        }
        await runtime.flushPendingWrites();
        final before = snapshot(db);

        // Malformed SQLite values must not become plausible scheduling input.
        // Restore the disposable row before continuing the persistence checks.
        final malformedCard = db
            .select('SELECT id,ivl,odid FROM cards ORDER BY id LIMIT 1')
            .single;
        final malformedId = malformedCard['id'];
        try {
          for (final (value, kind) in [
            (1.5, 'real'),
            ('bad interval', 'text'),
          ]) {
            db.execute('UPDATE cards SET ivl=? WHERE id=?', [
              value,
              malformedId,
            ]);
            expect(
              db.select('SELECT typeof(ivl) AS kind FROM cards WHERE id=?', [
                malformedId,
              ]).single['kind'],
              kind,
            );
            final malformed = snapshot(db);
            await expectLater(
              repository.loadStatisticsReport(),
              throwsFormatException,
            );
            expect(snapshot(db), malformed);
          }
        } finally {
          db.execute('UPDATE cards SET ivl=? WHERE id=?', [
            malformedCard['ivl'],
            malformedId,
          ]);
        }
        expect(snapshot(db), before);

        // The older public projection did not read original deck IDs. Even a
        // malformed original deck field must not change its valid old output.
        final legacy = await storage.statisticsCards('');
        try {
          db.execute('UPDATE cards SET odid=? WHERE id=?', [
            'bad original deck',
            malformedId,
          ]);
          expect(await storage.statisticsCards(''), legacy);
          final malformed = snapshot(db);
          await expectLater(
            repository.loadStatisticsReport(),
            throwsFormatException,
          );
          expect(snapshot(db), malformed);
        } finally {
          db.execute('UPDATE cards SET odid=? WHERE id=?', [
            malformedCard['odid'],
            malformedId,
          ]);
        }
        expect(snapshot(db), before);

        Future<void> query(
          String search,
          int days,
          Map<int, int> bins,
          int load,
          bool backlog,
        ) async {
          final report = await repository.loadStatisticsReport(
            search: search,
            days: days,
          );
          expect(report.hasFutureDue(), isTrue);
          expect(report.futureDue.futureDue, bins, reason: search);
          expect(report.futureDue.dailyLoad, load, reason: search);
          expect(report.futureDue.haveBacklog, backlog, reason: search);
          expect(report.reviews.count, isEmpty);
          expect(snapshot(db), before);
        }

        Future<void> check() async {
          final current = runtime.storage!.timingTodayForNow();
          expect(current.daysElapsed, today);
          expect(current.nextDayAt, cutoff);
          final all = {-today: 1, -1: 2, 0: 1, 1: 2, 2: 1};
          await query('', 7, all, 6, true);
          await query('', 0, all, 6, true);
          await query(
            'deck:"Forecast parent"',
            7,
            {-today: 1, -1: 2, 0: 1, 1: 1, 2: 1},
            5,
            true,
          );
          await query(
            'deck:"Forecast parent::Child"',
            7,
            {-1: 1, 0: 1, 1: 1, 2: 1},
            2,
            true,
          );
          await query('deck:filtered', 7, {-today: 1, 1: 1}, 1, true);
          await query('deck:"Forecast other"', 7, {1: 1}, 1, false);
          await query('is:buried', 7, {2: 1}, 1, false);
          await query('deck:Missing', 7, {}, 0, false);
        }

        await check();
        await runtime.close();
        expect(coldSnapshot(), before);
        await open();
        await check();
        await runtime.close();
        expect(coldSnapshot(), before);
      } finally {
        await runtime.close();
        directory.deleteSync(recursive: true);
      }
    },
  );

  test(
    'added buckets use signed fixed-second cutoff and precise int64 IDs',
    () {
      final cutoff = DateTime.utc(2026, 3, 8, 8).millisecondsSinceEpoch ~/ 1000;
      final report = localStatisticsReport(
        [],
        now: DateTime.utc(2026, 3, 8, 7),
        days: 7,
        nextDayAt: cutoff,
        cards: {
          Int64((cutoff - 86400) * 1000): (type: 0, queue: 0, interval: 0),
          Int64((cutoff - 86400) * 1000 + 999): (
            type: 2,
            queue: -1,
            interval: 1,
          ),
          Int64((cutoff - 82800) * 1000): (type: 1, queue: 1, interval: 0),
          Int64(cutoff * 1000 + 999): (type: 3, queue: -2, interval: 1),
          Int64((cutoff + 1) * 1000): (type: 0, queue: 0, interval: 0),
          Int64.parseInt('9223372036854775807'): (
            type: 0,
            queue: 0,
            interval: 0,
          ),
          Int64.parseInt('-9223372036854775808'): (
            type: 0,
            queue: 0,
            interval: 0,
          ),
        },
      );
      expect(report.hasAdded(), isTrue);
      expect(report.added.added, {
        -2147483648: 1,
        -1: 2,
        0: 2,
        1: 1,
        2147483647: 1,
      });
      expect(report.reviews.count, isEmpty);
    },
  );

  test(
    'SQLite added buckets include all selected cards and survive reopen',
    () async {
      final directory = Directory.systemTemp.createTempSync('anki-added-');
      final filename = '${directory.path}/collection.anki2';
      const profile = ProfileId.defaultId;
      late Database db;
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => filename,
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => db = sqlite3.open(path),
        ),
      );
      final repository = CollectionStatisticsMediaProvider(runtime);

      Future<void> open() async {
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
      }

      Map<String, Object> snapshot(Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid, type'),
          ('decks', 'id'),
          ('config', 'key'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };

      Map<String, Object> coldSnapshot() {
        final connection = sqlite3.open(filename, mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(connection);
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      try {
        await open();
        final storage = runtime.storage!;
        final parent = await storage.getOrCreateNormalDeck('Added parent');
        final child = await storage.getOrCreateNormalDeck(
          'Added parent::Child',
        );
        final other = await storage.getOrCreateNormalDeck('Added other');
        final filtered = storage.decks.addDeck(
          models.Deck(
            name: 'Added filtered',
            kind: models.DeckKind.filtered(decks_proto.Deck_Filtered()),
          ),
        );
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final basic = types.firstWhere((type) => type.name == 'Basic');
        final cutoff = storage.timingTodayForNow().nextDayAt;
        var fixture = 0;
        for (final (offsetMs, deck, original, type, queue) in [
          (-86401000, parent.id, Int64.ZERO, 0, 0),
          (-86400000, child.id, Int64.ZERO, 1, 1),
          (-86399000, child.id, Int64.ZERO, 2, -1),
          (-40 * 86400000, filtered.id, child.id, 2, 2),
          (0, other.id, Int64.ZERO, 0, 0),
          (999, parent.id, Int64.ZERO, 3, 1),
          (1000, other.id, Int64.ZERO, 2, 2),
          (86401000, child.id, Int64.ZERO, 3, -2),
        ]) {
          final note =
              models.Note.newNote(
                  basic,
                  randomU64: () => BigInt.from(++fixture + 20),
                )
                ..setField(0, 'Added fixture $fixture')
                ..setField(1, 'Answer')
                ..prepareForUpdate(basic, normalizeText: false);
          await storage.addNote(note);
          final cardId = await storage.addCard(
            models.Card.newCard(
              noteId: note.id,
              templateIdx: 0,
              deckId: deck,
              due: 0,
            ),
          );
          // Change only fixture card IDs before any revlog has been created.
          // Each ID is distinct and all dependent note/deck IDs stay valid.
          db.execute(
            'UPDATE cards SET id=?, type=?, queue=?, odid=? WHERE id=?',
            [
              cutoff * 1000 + offsetMs,
              type,
              queue,
              original.toInt(),
              cardId.toInt(),
            ],
          );
        }
        await runtime.flushPendingWrites();
        final before = snapshot(db);

        Future<void> checkBuckets() async {
          expect(runtime.storage!.timingTodayForNow().nextDayAt, cutoff);
          final all = await repository.loadStatisticsReport(days: 7);
          expect(all.hasAdded(), isTrue);
          expect(all.added.added, {-40: 1, -1: 2, 0: 3, 1: 1, 2: 1});
          expect(all.reviews.count, isEmpty);
          final history = await repository.loadStatisticsReport(days: 0);
          expect(history.added.added, all.added.added);
          final p = await repository.loadStatisticsReport(
            search: 'deck:"Added parent"',
          );
          expect(p.added.added, {-40: 1, -1: 2, 0: 2, 2: 1});
          final c = await repository.loadStatisticsReport(
            search: 'deck:"Added parent::Child"',
          );
          expect(c.added.added, {-40: 1, -1: 1, 0: 1, 2: 1});
          final f = await repository.loadStatisticsReport(
            search: 'deck:filtered',
          );
          expect(f.added.added, {-40: 1});
          final o = await repository.loadStatisticsReport(
            search: 'deck:"Added other"',
          );
          expect(o.added.added, {0: 1, 1: 1});
          final inactive = await repository.loadStatisticsReport(
            search: 'is:suspended OR is:buried',
          );
          expect(inactive.added.added, {0: 1, 2: 1});
          final noMatch = await repository.loadStatisticsReport(
            search: 'deck:Missing',
          );
          expect(noMatch.hasAdded(), isTrue);
          expect(noMatch.added.added, isEmpty);
          expect(snapshot(db), before);
        }

        await checkBuckets();
        await runtime.close();
        expect(coldSnapshot(), before);
        await open();
        await checkBuckets();
        await runtime.close();
        expect(coldSnapshot(), before);
      } finally {
        await runtime.close();
        directory.deleteSync(recursive: true);
      }
    },
  );

  test(
    'SQLite interval buckets count selected review and relearn cards',
    () async {
      final directory = Directory.systemTemp.createTempSync('anki-intervals-');
      final filename = '${directory.path}/collection.anki2';
      const profile = ProfileId.defaultId;
      late Database db;
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => filename,
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (path) => db = sqlite3.open(path),
        ),
      );
      final repository = CollectionStatisticsMediaProvider(runtime);
      Future<void> open() async {
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
      }

      Map<String, Object> snapshot(Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid, type'),
          ('decks', 'id'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };

      Map<String, Object> coldSnapshot() {
        final connection = sqlite3.open(filename, mode: OpenMode.readOnly);
        try {
          registerUnicaseCollation(connection);
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      try {
        await open();
        final storage = runtime.storage!;
        final sideDeck = await storage.getOrCreateNormalDeckUndoable('Side');
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final basic = types.firstWhere((type) => type.name == 'Basic');
        final cards = <Int64>[];
        for (final (type, queue, interval, side) in [
          (0, 0, 1, false), // New: same interval as reviews, but not counted.
          (1, 1, 21, false), // Learning: same interval as reviews, not counted.
          (2, 2, 1, false),
          (2, -1, 21, false),
          (3, -2, 1, false),
          (3, 1, 21, true),
          (2, 2, 0, true), // An actual zero-day interval is a real bucket.
        ]) {
          final note =
              models.Note.newNote(
                  basic,
                  randomU64: () => BigInt.from(cards.length + 20),
                )
                ..setField(0, 'Interval fixture ${cards.length}')
                ..setField(1, 'Answer')
                ..prepareForUpdate(basic, normalizeText: false);
          await storage.addNote(note);
          final id = await storage.addCard(
            models.Card.newCard(
              noteId: note.id,
              templateIdx: 0,
              deckId: side ? sideDeck.id : Int64.ONE,
              due: 0,
            ),
          );
          db.execute('UPDATE cards SET type=?,queue=?,ivl=? WHERE id=?', [
            type,
            queue,
            interval,
            id.toInt(),
          ]);
          cards.add(id);
        }
        final older = DateTime.now().subtract(const Duration(days: 40));
        db.execute('INSERT INTO revlog VALUES (?,?,-1,3,99,4,2500,100,1)', [
          older.millisecondsSinceEpoch,
          cards[2].toInt(),
        ]);
        final before = snapshot(db);

        Future<void> checkBuckets() async {
          final all = await repository.loadStatisticsReport(days: 7);
          expect(all.hasIntervals(), isTrue);
          expect(all.intervals.intervals, {0: 1, 1: 2, 21: 2});
          expect(all.reviews.count, isEmpty);
          final wholeHistory = await repository.loadStatisticsReport(days: 0);
          expect(wholeHistory.reviews.count, isNotEmpty);
          expect(wholeHistory.intervals.intervals, all.intervals.intervals);
          final main = await repository.loadStatisticsReport(
            search: 'deck:Default',
          );
          expect(main.intervals.intervals, {1: 2, 21: 1});
          final side = await repository.loadStatisticsReport(
            search: 'deck:Side',
          );
          expect(side.intervals.intervals, {0: 1, 21: 1});
          final newOnly = await repository.loadStatisticsReport(
            search: 'is:new',
          );
          expect(newOnly.cardCounts.includingInactive.newCards, 1);
          expect(newOnly.hasIntervals(), isTrue);
          expect(newOnly.intervals.intervals, isEmpty);
          final noMatch = await repository.loadStatisticsReport(
            search: 'deck:Missing',
          );
          expect(noMatch.hasIntervals(), isTrue);
          expect(noMatch.intervals.intervals, isEmpty);
        }

        await checkBuckets();
        expect(snapshot(db), before);
        await runtime.close();
        expect(coldSnapshot(), before);

        await open();
        await checkBuckets();
        await runtime.close();
        expect(coldSnapshot(), before);
      } finally {
        await runtime.close();
        directory.deleteSync(recursive: true);
      }
    },
  );

  test('field-based media resolve without relaxing dynamic protection', () {
    const raw = '<img src="prefix-{{Front}}.png">[sound:{{Back}}]';
    expect(
      expandMediaFields('{{#Front}}[sound:{{Front}}.mp3]{{/Front}}', {
        'Front': '',
      }),
      isEmpty,
    );
    final mixed = expandMediaFields(
      '[sound:{{Front}}.mp3]{{#Back}}{{^Front}}[video:{{Back}}]{{/Front}}{{/Back}}',
      {'Front': 'cat', 'Back': 'dog'},
    );
    expect(mixed, contains('[sound:cat.mp3]'));
    expect(mixed, isNot(contains('[video:dog]')));
    final extra = expandMediaFields(raw, {'Front': 'cat', 'Back': 'voice.mp3'});
    final report = localMediaCheckResponse(
      [extra],
      ['prefix-cat.png', 'extra.png'],
      templates: [('Card', raw)],
      moveSelected: (_) async {},
    );
    expect(report.missing, contains('voice.mp3'));
    expect(report.unused, isNot(contains('prefix-cat.png')));
    expect(report.uncertain, isNotEmpty);
    expect(
      expandMediaFields(raw, {'Front': '<script>'}),
      contains('{{Front}}'),
    );
  });

  test('conditional report accepts only complete understood ordinary atoms', () {
    const img = '{{#Back}}<img src="cover-{{Front}}.png">{{/Back}}';
    const snd = '{{^Back}}[sound:clip-{{Front}}.mp3]{{/Back}}';
    expect(
      expandConditionalMediaFields(img + snd, {
        'Front': 'shown',
        'Back': 'Yes',
      }),
      '<img src="cover-shown.png">',
    );
    expect(
      expandConditionalMediaFields(img + snd, {
        'Front': 'quiet',
        'Back': '<div><br></div>',
      }),
      '[sound:clip-quiet.mp3]',
    );
    expect(
      expandConditionalMediaFields(img + snd, {
        'Front': 'quiet',
        'Back': '&nbsp;',
      }),
      '<img src="cover-quiet.png">',
    );
    for (final unsupported in [
      '{{^Back}}{{ #Unknown }}[sound:other-{{Front}}.mp3]{{/Unknown}}{{/Back}}',
      '{{^Back}}{{text:Back}}{{/Back}}',
      '{{^Back}}{{=<% %>=}}{{/Back}}',
      '{{#Back}}[sound:incomplete-{{Front}}.mp3]',
      '<!-- [sound:outside-{{Front}}.mp3] -->',
    ]) {
      expect(
        expandConditionalMediaFields(img + unsupported, {
          'Front': 'shown',
          'Back': 'Yes',
        }),
        isEmpty,
        reason: unsupported,
      );
    }
    expect(
      expandConditionalMediaFields(snd, {
        'Front': 'track]different',
        'Back': '',
      }),
      isEmpty,
    );
    expect(
      expandConditionalMediaFields(
        '{{#Back}}{{^Back}}[sound:never-{{Front}}.mp3]{{/Back}}{{/Back}}',
        {'Front': 'shown', 'Back': 'Yes'},
      ),
      isEmpty,
    );
  });

  test('earlier emitted substitutions cannot hide later media in markup', () {
    const later = '{{#Back}}<img src="cover-{{Front}}.png">{{/Back}}';
    const opener = '{{#Back}}<img src="{{Wrapper}}">{{/Back}}';
    final unsafe = {'Front': 'bird', 'Back': 'yes', 'Wrapper': '<!--'};
    expect(expandConditionalMediaFields('{{Wrapper}}$later', unsafe), isEmpty);
    expect(
      expandConditionalMediaFields(opener + later, {
        ...unsafe,
        'Wrapper': '"><!--',
      }),
      isEmpty,
    );
    expect(
      expandConditionalMediaFields('{{Wrapper}}$later', {
        ...unsafe,
        'Wrapper': 'plain text',
      }),
      '<img src="cover-bird.png">',
    );
    expect(
      expandConditionalMediaFields(
        '{{^Back}}{{Wrapper}}{{/Back}}$later',
        unsafe,
      ),
      '<img src="cover-bird.png">',
    );
  });

  test('Core report availability follows collection ownership', () async {
    final sqliteRuntime = CollectionRuntime(
      locationForProfile: (_) async => '/tmp/sqlite-collection.anki2',
      createDriverForProfile: (_) async =>
          throw StateError('No collection driver is needed by this check.'),
    );
    expect(
      CollectionStatisticsMediaProvider(sqliteRuntime)
          .isCoreStatisticsAvailable,
      isFalse,
    );

    final coreRepository = await _repository(
      _FakeCoreBackend((_, _, _) => Uint8List(0)),
    );
    expect(coreRepository.isCoreStatisticsAvailable, isTrue);
  });

  test('statistics graph preferences map Core settings RPCs', () async {
    final backend = _FakeCoreBackend((serviceId, methodId, request) {
      expect(serviceId, 43);
      if (methodId == 3) {
        expect(request, Empty().writeToBuffer());
        return GraphPreferences(
          calendarFirstDayOfWeek: GraphPreferences_Weekday.MONDAY,
          cardCountsSeparateInactive: true,
          browserLinksSupported: true,
          futureDueShowBacklog: true,
        ).writeToBuffer();
      }
      expect(methodId, 4);
      return Empty().writeToBuffer();
    });
    final repository = await _repository(backend);

    final preferences = await repository.loadGraphPreferences();
    await repository.saveGraphPreferences(preferences);

    expect(preferences.calendarFirstDayOfWeek, GraphPreferences_Weekday.MONDAY);
    expect(preferences.cardCountsSeparateInactive, isTrue);
    expect(preferences.futureDueShowBacklog, isTrue);
    expect(backend.calls.map((call) => call.$2), [3, 4]);
  });

  test(
    'statistics requests pinned Core graphs for the current collection',
    () async {
      final backend = _FakeCoreBackend((serviceId, methodId, request) {
        expect(serviceId, 43);
        expect(methodId, 2);
        final decoded = GraphsRequest.fromBuffer(request);
        expect(decoded.search, 'deck:Default');
        expect(decoded.days, 31);
        return GraphsResponse(
          today: GraphsResponse_Today(answerCount: 5, correctCount: 4),
          cardCounts: GraphsResponse_CardCounts(
            excludingInactive: GraphsResponse_CardCounts_Counts(
              newCards: 3,
              mature: 7,
            ),
          ),
        ).writeToBuffer();
      });
      final repository = await _repository(backend);

      final result = await repository.loadStatisticsReport(
        search: 'deck:Default',
        days: 31,
      );

      expect(result.today.answerCount, 5);
      expect(result.today.correctCount, 4);
      expect(result.cardCounts.excludingInactive.mature, 7);
    },
  );

  test(
    'Media Check maps findings and exposes only Core-backed trash actions',
    () async {
      var checkCalls = 0;
      final backend = _FakeCoreBackend((serviceId, methodId, request) {
        expect(serviceId, methodId == 7 ? 45 : 41);
        switch (methodId) {
          case 0:
            checkCalls++;
            expect(request, Empty().writeToBuffer());
            return CheckMediaResponse(
              missing: ['missing.png'],
              unused: ['unused.png'],
              missingMediaNotes: [Int64(11), Int64(12)],
              haveTrash: true,
            ).writeToBuffer();
          case 2:
            final decoded = TrashMediaFilesRequest.fromBuffer(request);
            expect(decoded.fnames, ['unused.png']);
            return Empty().writeToBuffer();
          case 7:
            final decoded = NoteIdsAndTagsRequest.fromBuffer(request);
            expect(decoded.noteIds, [Int64(11), Int64(12)]);
            expect(decoded.tags, 'missing');
            return OpChangesWithCount(count: 2).writeToBuffer();
          case 3:
          case 4:
            expect(request, Empty().writeToBuffer());
            return Empty().writeToBuffer();
          default:
            fail('unexpected MediaService method $methodId');
        }
      });
      final repository = await _repository(backend);

      final result = await repository.checkMedia();
      await repository.trashUnusedMedia(result.unused);
      final taggedNotes = await repository.tagMissingMediaNotes(
        result.missingMediaNotes,
        tag: 'missing',
      );
      await repository.emptyMediaTrash();
      await repository.restoreMediaTrash();

      expect(checkCalls, 1);
      expect(result.missing, ['missing.png']);
      expect(result.unused, ['unused.png']);
      expect(result.missingMediaNotes.map((id) => id.toInt()), [11, 12]);
      expect(result.haveTrash, isTrue);
      expect(taggedNotes, 2);
      expect(backend.calls.map((call) => call.$1), [41, 41, 45, 41, 41]);
      expect(backend.calls.map((call) => call.$2), [0, 2, 7, 3, 4]);
    },
  );
}

Future<CollectionStatisticsMediaProvider> _repository(
  _FakeCoreBackend backend,
) async {
  final runtime = CollectionRuntime(
    locationForProfile: (_) async => '/tmp/collection.anki2',
    coreOwnsCollection: true,
    createCoreBackend: (_) async => backend,
    openCoreCollectionForProfile: (_, _, _) async {},
  );
  await runtime.openCore(const ProfileId('active'));
  return CollectionStatisticsMediaProvider(runtime);
}

final class _FakeCoreBackend implements CoreBackendTransport {
  _FakeCoreBackend(this.handler);

  final Uint8List Function(int serviceId, int methodId, Uint8List request)
  handler;
  final calls = <(int, int, Uint8List)>[];

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    calls.add((serviceId, methodId, protobufRequest));
    return handler(serviceId, methodId, protobufRequest);
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) =>
      throw UnimplementedError();

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {}

  @override
  Future<void> closeCollection() async {}

  @override
  Future<void> close() async {}
}
