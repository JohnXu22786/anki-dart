/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/statistics_graphs.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_protocol/anki/stats.pb.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show DirectoryCollectionMediaStorage;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:anki_search_parser/anki_search_parser.dart' show deckSearch;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

typedef _Series = Map<int, List<int>>;

_Series _series(
  Map<int, GraphsResponse_ReviewCountsAndTimes_Reviews> entries,
) => {
  for (final entry in entries.entries)
    entry.key: [
      entry.value.learn,
      entry.value.relearn,
      entry.value.young,
      entry.value.mature,
      entry.value.filtered,
    ],
};

Map<String, List<String>> _cold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    return {
      for (final table in [
        'notes',
        'cards',
        'revlog',
        'graves',
        'notetypes',
        'fields',
        'templates',
        'decks',
        'deck_config',
        'tags',
        'config',
        'col',
      ])
        table:
            db
                .select(
                  table == 'notes'
                      ? 'SELECT *, hex(flds) AS flds_hex, hex(sfld) AS sfld_hex FROM notes'
                      : 'SELECT * FROM $table',
                )
                .map((row) => jsonEncode(Map<String, Object?>.of(row)))
                .toList()
              ..sort(),
    };
  } finally {
    db.close();
  }
}

Map<String, List<int>> _media(Directory location) => {
  for (final file in location.listSync().whereType<File>())
    file.uri.pathSegments.last: file.readAsBytesSync(),
};

void main() {
  test('daily review duration uses exact millisecond values and distinguishes absent data', () {
    expect(localReviewDuration(null), '—');
    expect(localReviewDuration(0), '0 ms');
    expect(localReviewDuration(125), '125 ms');
    expect(localReviewDuration(1250), '1.250 s');
    expect(localReviewDuration(60999), '1 min 0.999 s');
    expect(localReviewDuration(3600001), '1 h 0 min 0.001 s');
    final review = GraphsResponse_ReviewCountsAndTimes(
      count: {
        -1: GraphsResponse_ReviewCountsAndTimes_Reviews(learn: 1, young: 2),
        0: GraphsResponse_ReviewCountsAndTimes_Reviews(),
      },
      time: {
        -1: GraphsResponse_ReviewCountsAndTimes_Reviews(
          learn: 125,
          young: 60999,
        ),
      },
    );
    final bytes = review.writeToBuffer();
    final days = localReviewDays(review);
    expect(days.map((day) => day.offset), [-1, 0]);
    expect(days.first.totalCount, 3);
    expect(days.first.totalMillis, 61124);
    expect(days.last.totalCount, 0);
    expect(days.last.totalMillis, isNull);
    expect(review.writeToBuffer(), bytes);
  });

  test('actual native Core and SQLite daily review time and count agree on genuine finite searched history', () async {
    final root = await Directory.systemTemp.createTemp(
      'anki-daily-review-time-',
    );
    const profile = ProfileId('daily-review-time');
    final coreDir = await Directory('${root.path}/core').create();
    final localDir = await Directory('${root.path}/sqlite').create();
    final coreMedia = await Directory('${coreDir.path}/media').create();
    final localMedia = await Directory('${localDir.path}/media').create();
    final corePath = '${coreDir.path}/collection.anki2';
    final localPath = '${localDir.path}/collection.anki2';
    final core = CollectionRuntime(
      locationForProfile: (_) async => corePath,
      coreOwnsCollection: true,
      createCoreBackend: (_) => NativeCoreBackendTransport.open(
        initRequest: BackendInit().writeToBuffer(),
      ),
      openCoreCollectionForProfile: (_, backend, location) =>
          backend.openCollection(
            collectionPath: location,
            mediaFolderPath: coreMedia.path,
            mediaDbPath: '${coreDir.path}/media.db',
          ),
    );
    late Database liveLocal;
    final local = CollectionRuntime(
      locationForProfile: (_) async => localPath,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (path) => liveLocal = sqlite3.open(path),
        mediaStorage: DirectoryCollectionMediaStorage(localMedia),
      ),
    );
    Future<void> openLocal() => local.openOrCreate(
      profile,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
    final admitted = <Object>{};
    Future<T> stage<T>(String label, Future<T> Function() work) {
      final token = Object();
      admitted.add(token);
      return Future<T>.sync(work)
          .whenComplete(() => admitted.remove(token))
          .timeout(
            const Duration(seconds: 12),
            onTimeout: () {
              throw StateError('Daily review fixture stage incomplete: $label');
            },
          );
    }

    const day = 86400;
    try {
      await stage('open real native profile', () => core.openCore(profile));
      final api = CoreCollectionServices(core.runCoreServiceMethod);
      Future<Int64> deck(String name) async {
        final value = await api.newDeck();
        value.name = name;
        return (await api.addDeck(value)).id;
      }

      final parent = await stage(
        'native parent deck',
        () => deck('Daily parent'),
      );
      final child = await stage(
        'native child deck',
        () => deck('Daily parent::Child'),
      );
      final control = await stage(
        'native control deck',
        () => deck('Daily control'),
      );
      final boundary = await stage(
        'native boundary deck',
        () => deck('Daily boundary'),
      );
      final basic = (await api.getNotetypeIdByName('Basic')).ntid;
      Future<(Int64, Int64)> note(String text, Int64 did) async {
        final value = await api.newNote(basic);
        value.fields[0] = text;
        value.fields[1] = 'Answer';
        final nid = (await api.addNote(
          notes.AddNoteRequest(note: value, deckId: did),
        )).noteId;
        return (nid, (await api.cardsOfNote(nid)).cids.single);
      }

      final (_, parentCard) = await stage(
        'native parent note',
        () => note('Parent', parent),
      );
      final (_, childCard) = await stage(
        'native child note',
        () => note('Child', child),
      );
      final (filteredNote, filteredCard) = await stage(
        'native filtered source note',
        () => note('Move only this note', child),
      );
      final (_, controlCard) = await stage(
        'native control note',
        () => note('Control', control),
      );
      final (_, boundaryCard) = await stage(
        'native learning-day boundary note',
        () => note('Boundary', boundary),
      );
      final filtered = await stage(
        'actual native filtered deck',
        () async => (await api.addOrUpdateFilteredDeck(
          decks.FilteredDeckForUpdate(
            name: 'Daily filtered',
            allowEmpty: false,
            config: decks.Deck_Filtered(reschedule: false)
              ..searchTerms.add(
                decks.Deck_Filtered_SearchTerm(
                  search: 'nid:$filteredNote',
                  limit: 1,
                  order: decks.Deck_Filtered_SearchTerm_Order.RANDOM,
                ),
              ),
          ),
        )).id,
      );
      expect({
        parentCard,
        childCard,
        filteredCard,
        controlCard,
        boundaryCard,
      }, hasLength(5));
      for (final (cid, did) in [
        (parentCard, parent),
        (childCard, child),
        (controlCard, control),
        (boundaryCard, boundary),
      ]) {
        final card = await api.getCard(cid);
        expect(card.id, cid);
        expect(card.deckId, did);
        expect(card.originalDeckId, Int64.ZERO);
      }
      final moved = await api.getCard(filteredCard);
      expect(moved.id, filteredCard);
      expect(moved.deckId, filtered);
      expect(moved.originalDeckId, child);
      final added = await api.addMediaFile(
        media.AddMediaFileRequest(
          desiredName: 'daily-time.png',
          data: base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aD1sAAAAASUVORK5CYII=',
          ),
        ),
      );
      expect(added.val, 'daily-time.png');
      final prefs = await stage('native preferences', api.getPreferences);
      prefs.scheduling.rollover = 4;
      await stage(
        'set native learning-day rollover',
        () => api.setPreferences(prefs),
      );
      final savedPrefs = await stage(
        'read native learning-day rollover',
        api.getPreferences,
      );
      expect(savedPrefs.scheduling.rollover, 4);
      final timing = await stage(
        'actual scheduler cutoff',
        api.schedulerTimingToday,
      );
      final cutoff = timing.nextDayAt.toInt();
      final cutoffLocal = DateTime.fromMillisecondsSinceEpoch(cutoff * 1000);
      expect(cutoffLocal.hour, 4);
      expect(cutoffLocal.minute, 0);
      final previousDayStart = (cutoff - day) * 1000;
      // Keep every synthetic legitimate row strictly in the past. Only in
      // the first two seconds of a learning day, await the real clock's
      // earliest distinct usable stamps; no future review is admitted.
      final earliestNow = previousDayStart + 2010;
      var now = DateTime.now();
      if (now.millisecondsSinceEpoch < earliestNow) {
        await Future<void>.delayed(
          Duration(milliseconds: earliestNow - now.millisecondsSinceEpoch),
        );
        now = DateTime.now();
      }
      expect(now.millisecondsSinceEpoch, greaterThanOrEqualTo(earliestNow));
      expect(now.millisecondsSinceEpoch, lessThan(cutoff * 1000));
      final states = scheduler.SchedulingStates.fromBuffer(
        await core.runCoreServiceMethod(
          CoreCollectionServices.backendSchedulerServiceId,
          23,
          cards.CardId(cid: parentCard).writeToBuffer(),
        ),
      );
      await stage(
        'actual first learning answer',
        () => api.answerCard(
          scheduler.CardAnswer(
            cardId: parentCard,
            currentState: states.current,
            newState: states.good,
            rating: scheduler.CardAnswer_Rating.GOOD,
            answeredAtMillis: Int64(now.millisecondsSinceEpoch),
            millisecondsTaken: 125,
          ),
        ),
      );
      expect((await api.schedulerTimingToday()).nextDayAt.toInt(), cutoff);
      await stage('close actual native seed', core.close);
      final seedDb = sqlite3.open(corePath);
      try {
        registerUnicaseCollation(seedDb);
        final actual = seedDb.select(
          'SELECT id,ease,time,type FROM revlog WHERE cid=?',
          [parentCard.toInt()],
        ).single;
        expect(actual['ease'], 3);
        expect(actual['time'], 125);
        expect(actual['type'], 0);
        expect(actual['id'] as int, greaterThan((cutoff - day) * 1000));
        expect(actual['id'] as int, lessThan(cutoff * 1000));
        int start(int days) => (cutoff - days * day) * 1000;
        for (final (card, millis, kind, rating, lastIvl, time) in [
          (childCard, previousDayStart + 2000, 1, 3, 20, 1250),
          (filteredCard, previousDayStart + 2001, 3, 3, 21, 60999),
          (filteredCard, start(1) - 2000, 2, 1, 21, 0),
          (parentCard, start(8), 1, 3, 21, 500),
          (parentCard, start(8) - 1, 1, 3, 21, 250),
          (parentCard, start(366), 1, 3, 21, 125),
          (parentCard, start(366) - 1, 1, 3, 21, 750),
          (parentCard, start(500), 1, 3, 21, 1000),
          (controlCard, previousDayStart + 2002, 1, 3, 21, 2000),
          (controlCard, previousDayStart - 3000, 1, 3, 21, 9000),
          (parentCard, previousDayStart + 2003, 4, 0, 21, 90000),
          (parentCard, previousDayStart + 2004, 5, 0, 21, 90000),
          // Separate actual deck isolates the exact second boundaries:
          // just before/at yesterday's boundary are day -1, one full
          // second after is day 0 under Core's signed truncated offset.
          (boundaryCard, previousDayStart - 1000, 1, 3, 20, 1000),
          (boundaryCard, previousDayStart, 1, 3, 21, 2000),
          (boundaryCard, previousDayStart + 1000, 2, 1, 21, 7000),
        ]) {
          seedDb.execute(
            'INSERT INTO revlog (id,cid,usn,ease,ivl,lastIvl,factor,time,type) VALUES (?,?,?,?,?,?,?,?,?)',
            [millis, card.toInt(), -1, rating, 25, lastIvl, 2500, time, kind],
          );
        }
        List<List<Object?>> rawHistory(Int64 cid) => seedDb
            .select(
              'SELECT id,time,ease,type FROM revlog WHERE cid=? ORDER BY id',
              [cid.toInt()],
            )
            .map((row) => row.values.toList())
            .toList();
        expect(rawHistory(boundaryCard), [
          [previousDayStart - 1000, 1000, 3, 1],
          [previousDayStart, 2000, 3, 1],
          [previousDayStart + 1000, 7000, 1, 2],
        ]);
        expect(rawHistory(controlCard), [
          [previousDayStart - 3000, 9000, 3, 1],
          [previousDayStart + 2002, 2000, 3, 1],
        ]);
        expect(
          seedDb.select('SELECT max(id) AS last FROM revlog').single['last']
              as int,
          lessThanOrEqualTo(now.millisecondsSinceEpoch),
        );
      } finally {
        seedDb.close();
      }
      await File(corePath).copy(localPath);
      for (final file in coreMedia.listSync().whereType<File>()) {
        await file.copy('${localMedia.path}/${file.uri.pathSegments.last}');
      }
      final mediaBefore = _media(coreMedia);
      expect(mediaBefore['daily-time.png'], isNotEmpty);
      expect(_media(localMedia), mediaBefore);

      final coreRepo = CollectionStatisticsMediaProvider(core);
      final localRepo = CollectionStatisticsMediaProvider(
        local,
        now: () => now,
      );
      await stage('reopen native graph owner', () => core.openCore(profile));
      await stage('open local copy of actual collection', openLocal);
      expect(local.storage!.timingTodayForNow(now: now).nextDayAt, cutoff);
      // Prime the existing scheduler metadata before the no-write graph
      // baseline, not before the review history itself was verified.
      await stage(
        'native initial graph',
        () => coreRepo.loadStatisticsReport(days: 31),
      );
      await stage(
        'local initial graph',
        () => localRepo.loadStatisticsReport(days: 31),
      );
      await stage('close native graph baseline', core.close);
      await stage('close local graph baseline', local.close);
      final coreBefore = _cold(corePath);
      final localBefore = _cold(localPath);
      expect(coreBefore['revlog'], localBefore['revlog']);
      expect(coreBefore['cards'], localBefore['cards']);
      await stage(
        'open native no-write comparison',
        () => core.openCore(profile),
      );
      await stage('open local no-write comparison', openLocal);
      final liveHistory = liveLocal
          .select('SELECT * FROM revlog ORDER BY id')
          .map((row) => row.values.toList())
          .toList();

      Future<void> compare(
        String search,
        int days,
        _Series counts,
        _Series times,
      ) async {
        final actual = await stage(
          'actual native graph $search/$days',
          () => coreRepo.loadStatisticsReport(search: search, days: days),
        );
        final sqlite = await stage(
          'actual local graph $search/$days',
          () => localRepo.loadStatisticsReport(search: search, days: days),
        );
        expect(actual.hasReviews(), isTrue);
        expect(sqlite.hasReviews(), isTrue);
        expect(
          _series(actual.reviews.count),
          counts,
          reason: 'Core $search/$days counts',
        );
        expect(
          _series(actual.reviews.time),
          times,
          reason: 'Core $search/$days milliseconds',
        );
        expect(
          _series(sqlite.reviews.count),
          counts,
          reason: 'SQLite $search/$days counts',
        );
        expect(
          _series(sqlite.reviews.time),
          times,
          reason: 'SQLite $search/$days milliseconds',
        );
        expect(
          liveLocal
              .select('SELECT * FROM revlog ORDER BY id')
              .map((row) => row.values.toList())
              .toList(),
          liveHistory,
        );
      }

      final parentSearch = deckSearch('Daily parent');
      const parentToday = [1, 0, 1, 0, 1];
      const parentTodayTime = [125, 0, 1250, 0, 60999];
      const prior = [0, 1, 0, 0, 0];
      const priorTime = [0, 0, 0, 0, 0];
      await compare(
        parentSearch,
        7,
        {
          0: parentToday,
          -1: prior,
          -8: [0, 0, 0, 1, 0],
        },
        {
          0: parentTodayTime,
          -1: priorTime,
          -8: [0, 0, 0, 500, 0],
        },
      );
      await compare(
        parentSearch,
        31,
        {
          0: parentToday,
          -1: prior,
          -8: [0, 0, 0, 2, 0],
        },
        {
          0: parentTodayTime,
          -1: priorTime,
          -8: [0, 0, 0, 750, 0],
        },
      );
      await compare(
        parentSearch,
        365,
        {
          0: parentToday,
          -1: prior,
          -8: [0, 0, 0, 2, 0],
          -366: [0, 0, 0, 1, 0],
        },
        {
          0: parentTodayTime,
          -1: priorTime,
          -8: [0, 0, 0, 750, 0],
          -366: [0, 0, 0, 125, 0],
        },
      );
      await compare(
        parentSearch,
        0,
        {
          0: parentToday,
          -1: prior,
          -8: [0, 0, 0, 2, 0],
          -366: [0, 0, 0, 2, 0],
          -500: [0, 0, 0, 1, 0],
        },
        {
          0: parentTodayTime,
          -1: priorTime,
          -8: [0, 0, 0, 750, 0],
          -366: [0, 0, 0, 875, 0],
          -500: [0, 0, 0, 1000, 0],
        },
      );
      await compare(
        deckSearch('Daily parent::Child'),
        31,
        {
          0: [0, 0, 1, 0, 1],
          -1: prior,
        },
        {
          0: [0, 0, 1250, 0, 60999],
          -1: priorTime,
        },
      );
      await compare(
        deckSearch('Daily filtered'),
        31,
        {
          0: [0, 0, 0, 0, 1],
          -1: prior,
        },
        {
          0: [0, 0, 0, 0, 60999],
          -1: priorTime,
        },
      );
      await compare(
        deckSearch('Daily control'),
        31,
        {
          0: [0, 0, 0, 1, 0],
          -1: [0, 0, 0, 1, 0],
        },
        {
          0: [0, 0, 0, 2000, 0],
          -1: [0, 0, 0, 9000, 0],
        },
      );
      await compare(
        deckSearch('Daily boundary'),
        31,
        {
          0: [0, 1, 0, 0, 0],
          -1: [0, 0, 1, 1, 0],
        },
        {
          0: [0, 7000, 0, 0, 0],
          -1: [0, 0, 1000, 2000, 0],
        },
      );
      await compare(
        '',
        7,
        {
          0: [1, 1, 1, 1, 1],
          -1: [0, 1, 1, 2, 0],
          -8: [0, 0, 0, 1, 0],
        },
        {
          0: [125, 7000, 1250, 2000, 60999],
          -1: [0, 0, 1000, 11000, 0],
          -8: [0, 0, 0, 500, 0],
        },
      );
      await compare(deckSearch('Missing deck'), 31, {}, {});
      await stage('close native compared collection', core.close);
      await stage('close local compared collection', local.close);
      expect(_cold(corePath), coreBefore);
      expect(_cold(localPath), localBefore);
      expect(_media(coreMedia), mediaBefore);
      expect(_media(localMedia), mediaBefore);
    } finally {
      if (admitted.isEmpty) {
        await core.close();
        await local.close();
        await root.delete(recursive: true);
      } else {
        throw StateError(
          'Daily review fixture retained: a native or SQLite operation is unconfirmed',
        );
      }
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
