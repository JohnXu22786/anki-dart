/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/statistics_graphs.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_app/statistics_screen.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/stats.pb.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

const _tables = [
  ('notes', 'id'),
  ('cards', 'id'),
  ('revlog', 'id'),
  ('graves', 'oid,type,usn'),
  ('fields', 'ntid,ord'),
  ('templates', 'ntid,ord'),
  ('notetypes', 'id'),
  ('decks', 'id'),
  ('deck_config', 'id'),
  ('config', 'key'),
  ('tags', 'tag'),
  ('col', 'id'),
];

String _rawColumns(Database db, String table) => db
    .select('PRAGMA table_info($table)')
    .map((row) {
      final name = '"${(row['name'] as String).replaceAll('"', '""')}"';
      return "typeof($name)||':'||hex(CAST($name AS BLOB))";
    })
    .join(',');

Map<String, Object> _snapshot(Database db) => {
  for (final (table, order) in _tables)
    table: [
      for (final row in db.select(
        'SELECT *, ${_rawColumns(db, table)} FROM $table ORDER BY $order',
      ))
        row.values.toList(),
    ],
};

Map<String, Object> _cold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    expect(db.select('PRAGMA quick_check').single.values.single, 'ok');
    return _snapshot(db);
  } finally {
    db.close();
  }
}

Map<String, Object> _media(Directory directory) => {
  for (final file in directory.listSync().whereType<File>())
    file.uri.pathSegments.last: (
      hash: sha256.convert(file.readAsBytesSync()).toString(),
      mtime: file.lastModifiedSync(),
    ),
};

StatisticsMemoryCard _memory(double s, double d) =>
    (kind: StatisticsMemoryKind.memory, stability: s, difficulty: d);
const StatisticsMemoryCard _noMemory = (
  kind: StatisticsMemoryKind.noMemory,
  stability: null,
  difficulty: null,
);
const StatisticsMemoryCard _unknown = (
  kind: StatisticsMemoryKind.unavailable,
  stability: null,
  difficulty: null,
);

void _graph(
  GraphsResponse report,
  Map<int, int>? stability,
  Map<int, int>? difficulty,
  double? median,
) {
  expect(report.hasStability(), stability != null);
  expect(report.hasDifficulty(), difficulty != null);
  if (stability != null) expect(report.stability.intervals, stability);
  if (difficulty != null) {
    expect(report.difficulty.eases, difficulty);
    expect(report.difficulty.average, median);
  }
}

class _Local {
  _Local(this.directory);
  final Directory directory;
  final profile = ProfileId('fsrs-graphs');
  final fixedNow = DateTime.now();
  Directory get media => Directory('${directory.path}/media');
  String get path => '${directory.path}/collection.anki2';
  late Database db;
  late final runtime = CollectionRuntime(
    locationForProfile: (_) async => path,
    createDriver: () async => CollectionSqliteDriver(
      openDatabase: (location) => db = sqlite3.open(location),
      mediaStorage: DirectoryCollectionMediaStorage(media),
    ),
  );
  late final report = CollectionStatisticsMediaProvider(
    runtime,
    now: () => fixedNow,
    localOffsetSecondsForNow: (_) => 0,
  );
  Future<void> open() async {
    media.createSync(recursive: true);
    await runtime.openOrCreate(
      profile,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
  }

  Future<({Int64 wide, Int64 bad})> seed() async {
    await open();
    final storage = runtime.storage!;
    final parent = await storage.getOrCreateNormalDeck('Memory parent');
    final child = await storage.getOrCreateNormalDeck('Memory parent::Child');
    final empty = await storage.getOrCreateNormalDeck('Memory no state');
    final bad = await storage.getOrCreateNormalDeck('Memory uncertain');
    final filtered = storage.decks.addDeck(
      models.Deck(
        name: 'Memory filtered',
        kind: models.DeckKind.filtered(decks.Deck_Filtered()),
      ),
    );
    final type = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((t) => t.name == 'Basic');
    var guid = 100;
    Future<Int64> card(
      Int64 did,
      models.FsrsMemoryState? state, {
      models.CardQueue queue = models.CardQueue.review,
      models.CardType typeOfCard = models.CardType.review,
      Int64? home,
    }) async {
      final note =
          models.Note.newNote(type, randomU64: () => BigInt.from(guid++))
            ..setField(0, 'Memory fixture $guid')
            ..setField(1, 'answer')
            ..prepareForUpdate(type, normalizeText: false);
      await storage.addNote(note);
      return storage.addCard(
        models.Card(
          noteId: note.id,
          deckId: did,
          ctype: typeOfCard,
          queue: queue,
          interval: 21,
          easeFactorRaw: 2500,
          due: 1,
          memoryState: state,
          originalDeckId: home ?? Int64.ZERO,
        ),
      );
    }

    final first = await card(
      parent.id,
      models.FsrsMemoryState(stability: 1.5, difficulty: 1),
    );
    await card(
      child.id,
      models.FsrsMemoryState(stability: 2.49, difficulty: 10),
      queue: models.CardQueue.suspended,
    );
    await card(
      filtered.id,
      models.FsrsMemoryState(stability: 2.5, difficulty: 5.5),
      home: child.id,
    );
    await card(
      parent.id,
      models.FsrsMemoryState(stability: 10.25, difficulty: 3.7),
      queue: models.CardQueue.newCard,
      typeOfCard: models.CardType.newCard,
    );
    await card(empty.id, null);
    final badId = await card(bad.id, null);
    File('${media.path}/control.bin').writeAsBytesSync([0, 1, 255]);
    await storage.writeCollectionConfig('fsrs', false);
    await runtime.flushPendingWrites();
    await runtime.close();
    // Only modify actual fixture rows while the collection is closed.
    final seedDb = sqlite3.open(path);
    final wide = Int64.parseInt('9007199254740993');
    try {
      registerUnicaseCollation(seedDb);
      expect(
        seedDb.select('SELECT count(*) FROM revlog').single.values.single,
        0,
      );
      seedDb.execute('UPDATE cards SET id=? WHERE id=?', [
        wide.toInt(),
        first.toInt(),
      ]);
      seedDb.execute('UPDATE cards SET data=? WHERE id=?', [
        '{bad json',
        badId.toInt(),
      ]);
      expect(
        seedDb.select('SELECT CAST(id AS TEXT) AS id FROM cards WHERE id=?', [
          wide.toInt(),
        ]).single['id'],
        wide.toString(),
      );
      expect(seedDb.select('PRAGMA quick_check').single.values.single, 'ok');
    } finally {
      seedDb.close();
    }
    await open();
    return (wide: wide, bad: badId);
  }
}

Future<void> _until(
  WidgetTester tester,
  String stage,
  bool Function() ready,
) async {
  debugPrintSynchronously('A16 FSRS widget: $stage (start)');
  for (var frame = 0; frame < 240 && !ready(); frame++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 25));
    final error = tester.takeException();
    if (error != null) throw error;
  }
  expect(ready(), isTrue, reason: stage);
  debugPrintSynchronously('A16 FSRS widget: $stage (done)');
}

// Admit operations that may depend on widget-zone queue continuations in
// that same zone. Yield real turns and pump until the receipt completes;
// never wait for the entire queued future inside tester.runAsync.
Future<void> _widgetAction(
  WidgetTester tester,
  String stage,
  Future<void> Function() action,
) async {
  var done = false;
  (Object, StackTrace)? failure;
  final receipt = Future<void>.sync(action).then<void>(
    (_) {
      done = true;
    },
    onError: (Object error, StackTrace stack) {
      failure = (error, stack);
      done = true;
    },
  );
  await _until(tester, stage, () => done);
  await receipt;
  if (failure case final error?) {
    Error.throwWithStackTrace(error.$1, error.$2);
  }
}

void main() {
  test('A16-07 pure f32 exact graph buckets and isolated availability preserve old wire', () {
    final now = DateTime.utc(2026, 4, 7);
    final ids = [for (var i = 1; i <= 4; i++) Int64(i)];
    final selected = {
      for (final id in ids) id: (type: 2, queue: -1, interval: 21),
    };
    final states = {
      ids[0]: _memory(0.5, 1),
      ids[1]: _memory(2.49, 10),
      ids[2]: _memory(4294967296.0, 5.5),
      ids[3]: _memory(1.5, 3.7),
    };
    GraphsResponse make(Map<Int64, StatisticsMemoryCard>? input) =>
        localStatisticsReport(
          [],
          now: now,
          days: 7,
          cards: selected,
          memoryCards: input,
        );
    final legacy = make(null);
    final value = make(states);
    _graph(value, {1: 1, 2: 2, 0xffffffff: 1}, {0: 1, 99: 1, 50: 1, 30: 1}, 40);
    expect(
      (GraphsResponse.fromBuffer(value.writeToBuffer())
            ..clearStability()
            ..clearDifficulty())
          .writeToBuffer(),
      legacy.writeToBuffer(),
    );
    expect(value.difficulty.hasAverage(), isTrue);
    final noMemory = make({for (final id in ids) id: _noMemory});
    _graph(noMemory, {}, {}, 0);
    expect(noMemory.hasDifficulty(), isTrue);
    expect(noMemory.difficulty.hasAverage(), isFalse);
    expect(noMemory.difficulty, GraphsResponse_Eases());
    final zero = make({for (final id in ids) id: _memory(2, 1)});
    _graph(zero, {2: 4}, {0: 4}, 0);
    expect(zero.hasDifficulty(), isTrue);
    expect(zero.difficulty.hasAverage(), isFalse);
    expect(zero.difficulty, GraphsResponse_Eases(eases: {0: 4}));
    _graph(make({...states, ids[0]: _unknown}), null, null, null);
    _graph(make({...states}..remove(ids[0])), null, null, null);
    _graph(make({...states, ids[0]: _memory(-1, 1)}), null, {
      0: 1,
      99: 1,
      50: 1,
      30: 1,
    }, 40);
    _graph(
      make({...states, ids[0]: _memory(0, 11)}),
      {0: 1, 2: 2, 0xffffffff: 1},
      null,
      null,
    );
    _graph(
      make({...states, ids[0]: _memory(1e30, 1)}),
      {2: 2, 0xffffffff: 2},
      {0: 1, 99: 1, 50: 1, 30: 1},
      40,
    );
    _graph(
      localStatisticsReport([], now: now, days: 0, memoryCards: {}),
      {},
      {},
      0,
    );
  });

  test('A16-07 actual SQLite stored FSRS graphs selection, malformed, owner and physical cold', () async {
    final root = Directory.systemTemp.createTempSync('anki-fsrs-graphs-');
    final f = _Local(root);
    try {
      final ids = await f.seed();
      final storage = f.runtime.storage!;
      final before = _snapshot(f.db);
      final media = _media(f.media);
      final timing = storage.timingTodayForNow(now: f.fixedNow);
      Future<GraphsResponse> check(
        String search,
        int days,
        Map<int, int>? s,
        Map<int, int>? d,
        double? med,
      ) async {
        final result = await f.report.loadStatisticsReport(
          search: search,
          days: days,
        );
        _graph(result, s, d, med);
        expect(result.hasRetrievability(), isFalse);
        final old = await storage.statisticsCardsForReport(
          search,
          now: f.fixedNow,
        );
        final legacy = localStatisticsReport(
          storage.revlog.getAllRevlogEntriesInCardOrder(),
          scheduledCards: old.scheduledCards,
          easeCards: old.easeCards,
          filter: search.trim().isNotEmpty,
          now: f.fixedNow,
          days: days,
          nextDayAt: timing.nextDayAt,
          daysElapsed: timing.daysElapsed,
          localOffsetSeconds: 0,
        );
        expect(
          (GraphsResponse.fromBuffer(result.writeToBuffer())
                ..clearStability()
                ..clearDifficulty())
              .writeToBuffer(),
          legacy.writeToBuffer(),
        );
        return result;
      }

      for (final days in [0, 7, 31, 365]) {
        await check(
          'deck:"Memory parent"',
          days,
          {2: 2, 3: 1, 10: 1},
          {0: 1, 99: 1, 50: 1, 30: 1},
          40,
        );
      }
      await check(
        'deck:"Memory parent::Child"',
        7,
        {2: 1, 3: 1},
        {99: 1, 50: 1},
        75,
      );
      await check('deck:"Memory filtered"', 7, {3: 1}, {50: 1}, 50);
      await check('cid:${ids.wide}', 7, {2: 1}, {0: 1}, 0);
      await check('deck:"Memory no state"', 7, {}, {}, 0);
      await check('deck:Missing', 7, {}, {}, 0);
      await check(
        '',
        7,
        null,
        null,
        null,
      ); // selected corrupt card prevents partial counts
      final data = await storage.statisticsCardsForReportWithMemory(
        'cid:${ids.wide}',
      );
      expect(data.memoryCards, {ids.wide: _memory(1.5, 1)});
      expect(
        data.scheduledCards,
        (await storage.statisticsCardsForReport('cid:${ids.wide}'))
            .scheduledCards,
      );
      for (final (raw, kind) in <(Object, StatisticsMemoryCard)>[
        ('', _noMemory),
        ('{}', _noMemory),
        ('{"s":null,"d":2}', _noMemory),
        ('{"s":2}', _noMemory),
        ('{"d":null}', _noMemory),
        ('{"s":"bad","d":3}', _unknown),
        ('{"s":1e39,"d":3}', _unknown),
        ('{"s":2,"d":3,"dr":1e400}', _unknown),
        ('{"s":2,"d":3,"pos":-1}', _unknown),
        ('{"s":2,"d":3,"pos":4294967296}', _unknown),
        ('{"s":2,"d":3,"lrt":9223372036854775808}', _unknown),
        ('{"s":2,"d":3,"lrt":"bad"}', _unknown),
        ('{"s":2,"d":3,"decay":[]}', _unknown),
        ('{"s":2,"d":3,"unknown":1}', _unknown),
        (
          '{"s":2,"d":3,"pos":4294967295,"lrt":-9223372036854775808,"dr":0.9,"decay":0.15,"cd":""}',
          _memory(2, 3),
        ),
        ('\uFEFF{"s":2,"d":3}', _unknown),
        ('{"s":2,"s":3,"d":3}', _unknown),
        ('{"s":2,"d":3,"cd":1}', _unknown),
        (r'{"s":2,"d":3,"cd":"\ud800"}', _unknown),
        ('[null,2,3]', _unknown),
        (Uint8List.fromList([123, 125]), _unknown),
        ('{bad json', _unknown),
      ]) {
        f.db.execute('UPDATE cards SET data=? WHERE id=?', [
          raw,
          ids.bad.toInt(),
        ]);
        final adversarialBefore = _snapshot(f.db);
        final current = await storage.statisticsCardsForReportWithMemory(
          'cid:${ids.bad}',
        );
        expect(current.memoryCards[ids.bad], kind, reason: '$raw');
        final report = await f.report.loadStatisticsReport(
          search: 'cid:${ids.bad}',
        );
        if (kind.kind == StatisticsMemoryKind.memory) {
          _graph(report, {2: 1}, {22: 1}, 22.22222328186035);
        } else {
          _graph(
            report,
            kind == _noMemory ? {} : null,
            kind == _noMemory ? {} : null,
            kind == _noMemory ? 0 : null,
          );
        }
        if (raw is String && raw.startsWith('\uFEFF')) {
          expect(
            f.db.select(
              'SELECT hex(CAST(data AS BLOB)) AS bytes FROM cards WHERE id=?',
              [ids.bad.toInt()],
            ).single['bytes'],
            startsWith('EFBBBF'),
          );
        }
        expect(
          _snapshot(f.db),
          adversarialBefore,
          reason: '$raw raw fields/bytes',
        );
      }
      f.db.execute('UPDATE cards SET data=? WHERE id=?', [
        '{bad json',
        ids.bad.toInt(),
      ]);
      expect(_snapshot(f.db), before);
      final pending = f.report.loadStatisticsReport(
        search: 'deck:"Memory parent"',
      );
      final stale = expectLater(
        pending,
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'owner',
            'Statistics collection was superseded',
          ),
        ),
      );
      final entered = Completer<void>();
      final release = Completer<void>();
      final oldEpoch = f.runtime.sqliteViewEpoch;
      final switching = f.runtime.switchProfile(f.profile, () async {
        entered.complete();
        await release.future;
      });
      try {
        await entered.future.timeout(const Duration(seconds: 10));
        expect(f.runtime.sqliteViewEpoch, isNot(same(oldEpoch)));
        expect(f.runtime.storage, same(storage));
        await stale.timeout(const Duration(seconds: 10));
      } finally {
        release.complete();
        await switching;
      }
      await check(
        'deck:"Memory parent"',
        31,
        {2: 2, 3: 1, 10: 1},
        {0: 1, 99: 1, 50: 1, 30: 1},
        40,
      );
      expect(_snapshot(f.db), before);
      await f.runtime.close();
      expect(_cold(f.path), before);
      expect(_media(f.media), media);
      await f.open();
      _graph(
        await f.report.loadStatisticsReport(search: 'deck:"Memory parent"'),
        {2: 2, 3: 1, 10: 1},
        {0: 1, 99: 1, 50: 1, 30: 1},
        40,
      );
      expect(_snapshot(f.db), before);
      await f.runtime.close();
      expect(_cold(f.path), before);
      expect(_media(f.media), media);
    } finally {
      await f.runtime.close();
      root.deleteSync(recursive: true);
    }
  });

  testWidgets(
    'A16-07 actual DeckPicker local Statistics graph states and owner expiry',
    (tester) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final f = _Local(
        Directory.systemTemp.createTempSync('anki-fsrs-graph-ui-'),
      );
      Object? primaryFailure;
      try {
        debugPrintSynchronously('A16 FSRS widget: seed real fixture (start)');
        final seeded = await tester.runAsync(f.seed);
        if (seeded == null) {
          throw tester.takeException() ?? StateError('Fixture seed failed');
        }
        debugPrintSynchronously('A16 FSRS widget: seed real fixture (done)');
        final before = _snapshot(f.db);
        final media = _media(f.media);
        final repository = CollectionDeckPickerRepository(f.runtime);
        final links = <String>[];
        debugPrintSynchronously(
          'A16 FSRS widget: mount real DeckPicker (start)',
        );
        await tester.binding.setSurfaceSize(const Size(800, 850));
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: DeckPickerScreen(
              repository: repository,
              profileId: f.profile.value,
              onStatisticsSearch: links.add,
            ),
          ),
        );
        final picker = find.byKey(const ValueKey('deck-picker-statistics'));
        await _until(
          tester,
          'actual DeckPicker Statistics entry',
          () => picker.hitTestable().evaluate().length == 1,
        );
        debugPrintSynchronously('A16 FSRS widget: tap actual Statistics entry');
        await tester.tap(picker.hitTestable());
        await _until(
          tester,
          'actual Statistics screen',
          () => find.byType(StatisticsScreen).evaluate().length == 1,
        );
        debugPrintSynchronously('A16 FSRS widget: resize actual Statistics');
        await tester.binding.setSurfaceSize(const Size(420, 850));
        await tester.pump();
        final strings = AppLocalizationsEn();
        final stability = find.byWidgetPredicate(
          (w) =>
              w is StatisticsBarChart &&
              w.title == '${strings.statisticsStabilityGraph} (days)',
        );
        final difficulty = find.byWidgetPredicate(
          (w) =>
              w is StatisticsBarChart &&
              w.title == '${strings.statisticsDifficultyGraph} (%)',
        );
        final unavailable = find.text('Unavailable for these cards');
        final empty = find.text('No eligible FSRS cards');
        final query = find.byType(TextField);
        Future<void> search(String text) async {
          debugPrintSynchronously(
            'A16 FSRS widget: search $text scroll (start)',
          );
          await tester.ensureVisible(query);
          await tester.pump();
          debugPrintSynchronously(
            'A16 FSRS widget: search $text scroll (done)',
          );
          await _until(
            tester,
            'real visible statistics query',
            () => query.hitTestable().evaluate().length == 1,
          );
          debugPrintSynchronously('A16 FSRS widget: search $text tap input');
          await tester.tap(query.hitTestable());
          await tester.pump();
          final editable = find.descendant(
            of: query,
            matching: find.byType(EditableText),
          );
          await _until(
            tester,
            'actual statistics query focus',
            () =>
                editable.evaluate().length == 1 &&
                tester.widget<EditableText>(editable).focusNode.hasFocus,
          );
          debugPrintSynchronously(
            'A16 FSRS widget: search $text enter text (start)',
          );
          await tester.enterText(query, text);
          expect(tester.widget<TextField>(query).controller!.text, text);
          debugPrintSynchronously(
            'A16 FSRS widget: search $text enter text (done)',
          );
          final action = find.descendant(
            of: query,
            matching: find.byTooltip(strings.refreshDecks),
          );
          await _until(
            tester,
            'real statistics search arrow',
            () => action.hitTestable().evaluate().length == 1,
          );
          debugPrintSynchronously('A16 FSRS widget: search $text tap arrow');
          await tester.tap(action.hitTestable());
          await tester.pump();
          debugPrintSynchronously('A16 FSRS widget: search $text submitted');
        }

        await _until(
          tester,
          'initial malformed selection unavailable',
          () => unavailable.evaluate().length == 2,
        );
        expect(stability, findsNothing);
        expect(difficulty, findsNothing);
        await search('deck:"Memory parent"');
        await _until(
          tester,
          'actual two FSRS graphs',
          () =>
              stability.evaluate().length == 1 &&
              difficulty.evaluate().length == 1,
        );
        expect(
          tester
              .widget<StatisticsBarChart>(stability)
              .values
              .map((e) => (e.key, e.value)),
          [('2', 2), ('3', 1), ('10', 1)],
        );
        expect(
          tester
              .widget<StatisticsBarChart>(difficulty)
              .values
              .map((e) => (e.key, e.value)),
          [('0', 1), ('30', 1), ('50', 1), ('99', 1)],
        );
        for (final graph in [stability, difficulty]) {
          expect(tester.widget<StatisticsBarChart>(graph).searchGraph, isNull);
          expect(tester.widget<StatisticsBarChart>(graph).onSearch, isNull);
          debugPrintSynchronously(
            'A16 FSRS widget: reveal actual ${tester.widget<StatisticsBarChart>(graph).title} (start)',
          );
          await tester.ensureVisible(graph);
          await tester.pump();
          expect(graph.hitTestable(), findsOneWidget);
          debugPrintSynchronously('A16 FSRS widget: reveal graph (done)');
        }
        expect(find.text('40.00%'), findsOneWidget);
        expect(find.text('Unavailable without Anki Core'), findsOneWidget);
        expect(links, isEmpty);
        expect(tester.takeException(), isNull);
        await search('deck:Missing');
        await _until(
          tester,
          'known empty graphs',
          () => empty.evaluate().length == 2,
        );
        expect(stability, findsNothing);
        expect(difficulty, findsNothing);
        await search('deck:"Memory parent"');
        await _until(
          tester,
          'restored graphs',
          () => stability.evaluate().length == 1,
        );
        await _widgetAction(
          tester,
          'actual same-profile switch receipt',
          () => f.runtime.switchProfile(f.profile, () async {}),
        );
        await _until(
          tester,
          'expired real route',
          () =>
              find
                  .text(
                    '${strings.statisticsReportUnavailable}. Reopen Statistics.',
                  )
                  .evaluate()
                  .length ==
              1,
        );
        expect(stability, findsNothing);
        expect(difficulty, findsNothing);
        expect(links, isEmpty);
        expect(_snapshot(f.db), before);
        expect(_media(f.media), media);
        debugPrintSynchronously('A16 FSRS widget: unmount and cold check');
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await _widgetAction(
          tester,
          'actual close before cold check',
          f.runtime.close,
        );
        expect(_cold(f.path), before);
      } catch (error) {
        primaryFailure = error;
        rethrow;
      } finally {
        try {
          debugPrintSynchronously('A16 FSRS widget: cleanup (start)');
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          await _widgetAction(tester, 'fixture close receipt', f.runtime.close);
          f.directory.deleteSync(recursive: true);
          debugPrintSynchronously('A16 FSRS widget: cleanup (done)');
        } catch (cleanupError) {
          debugPrintSynchronously(
            'A16 FSRS widget: retained ${f.directory.path} because cleanup did not complete: $cleanupError',
          );
          if (primaryFailure == null) rethrow;
        } finally {
          await tester.binding.setSurfaceSize(null);
          SharedPreferencesAsyncPlatform.instance = previous;
        }
      }
    },
  );

  test('A16-07 actual Native Core and SQLite same physical seed FSRS graphs', () async {
    final root = Directory.systemTemp.createTempSync('anki-fsrs-graph-native-');
    final coreDir = Directory('${root.path}/core')..createSync();
    final coreMedia = Directory('${coreDir.path}/media')..createSync();
    final localDir = Directory('${root.path}/local')..createSync();
    final local = _Local(localDir);
    final profile = ProfileId('fsrs-graph-native');
    final path = '${coreDir.path}/collection.anki2';
    final core = CollectionRuntime(
      locationForProfile: (_) async => path,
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
    try {
      await core.openCore(profile);
      final api = CoreCollectionServices(core.runCoreServiceMethod);
      Future<Int64> deck(String name) async {
        final value = await api.newDeck();
        value.name = name;
        return (await api.addDeck(value)).id;
      }

      final parent = await deck('Memory parent');
      final child = await deck('Memory parent::Child');
      final empty = await deck('Memory no state');
      // Install two real, distinct valid FSRS parameter vectors before any
      // cards exist. Core must report stored memory, not estimate from weights.
      final defaults = models.initializeFsrsTrainingModelParameters(
        freezeShortTermStability: false,
      );
      final otherWeights = models.initializeFsrsTrainingModelParameters(
        initialStability: [0.25, 1.4, 2.4, 8.4],
        freezeShortTermStability: false,
      );
      Future<Int64> preset(Int64 did, String name, List<double> weights) async {
        final stored = await api.getDeck(did);
        final initial = await api.getDeckConfig(stored.normal.configId);
        final state = await api.getDeckConfigsForUpdate(did);
        final value =
            config.DeckConfig_Config.fromBuffer(initial.config.writeToBuffer())
              ..fsrsParams4.clear()
              ..fsrsParams5.clear()
              ..fsrsParams6.clear()
              ..fsrsParams6.addAll(weights);
        await api.updateDeckConfigs(
          config.UpdateDeckConfigsRequest(
            targetDeckId: did,
            configs: [config.DeckConfig(name: name, config: value)],
            mode: config.UpdateDeckConfigsMode.UPDATE_DECK_CONFIGS_MODE_NORMAL,
            fsrs: false,
            fsrsReschedule: false,
            cardStateCustomizer: state.cardStateCustomizer,
            fsrsHealthCheck: state.fsrsHealthCheck,
            applyAllParentLimits: state.applyAllParentLimits,
            newCardsIgnoreReviewLimit: state.newCardsIgnoreReviewLimit,
            limits: state.currentDeck.limits,
          ),
        );
        final id = (await api.getDeck(did)).normal.configId;
        expect((await api.getDeckConfig(id)).config.fsrsParams6, weights);
        return id;
      }

      final parentPreset = await preset(
        parent,
        'Memory parent preset',
        defaults,
      );
      final childPreset = await preset(
        child,
        'Memory child preset',
        otherWeights,
      );
      expect(parentPreset, isNot(childPreset));
      final basic = (await api.getNotetypeIdByName('Basic')).ntid;
      Future<(Int64, Int64)> note(String label, Int64 did) async {
        final value = await api.newNote(basic);
        value.fields[0] = label;
        value.fields[1] = 'answer';
        final nid = (await api.addNote(
          notes.AddNoteRequest(note: value, deckId: did),
        )).noteId;
        return (nid, (await api.cardsOfNote(nid)).cids.single);
      }

      final (_, first) = await note('first', parent);
      final (_, second) = await note('second', child);
      final (movedNote, movedCard) = await note('filtered', child);
      final (_, fourth) = await note('fourth', parent);
      final (_, emptyCard) = await note('empty', empty);
      await api.addOrUpdateFilteredDeck(
        decks.FilteredDeckForUpdate(
          name: 'Memory filtered',
          allowEmpty: false,
          config: decks.Deck_Filtered(reschedule: false)
            ..searchTerms.add(
              decks.Deck_Filtered_SearchTerm(
                search: 'nid:$movedNote',
                limit: 1,
                order: decks.Deck_Filtered_SearchTerm_Order.RANDOM,
              ),
            ),
        ),
      );
      final timing = await api.schedulerTimingToday();
      for (final (id, s, d, queue) in [
        (first, 1.5, 1.0, 2),
        (second, 2.49, 10.0, -1),
        (movedCard, 2.5, 5.5, 0),
        (fourth, 10.25, 3.7, 0),
      ]) {
        final card = await api.getCard(id);
        card.memoryState = cards.FsrsMemoryState(stability: s, difficulty: d);
        if (id != movedCard) {
          card.ctype = id == fourth ? 0 : 2;
          card.queue = queue;
          card.interval = 21;
          if (queue == 2) card.due = timing.daysElapsed + 1;
        }
        await api.updateCard(card);
        final after = await api.getCard(id);
        expect(after.hasMemoryState(), isTrue);
      }
      expect((await api.getCard(movedCard)).originalDeckId, child);
      expect((await api.getCard(emptyCard)).hasMemoryState(), isFalse);
      await api.setConfigJsonNoUndo('fsrs', utf8.encode('false'));
      await core.close();
      final seed = sqlite3.open(path);
      final wide = Int64.parseInt('9007199254740993');
      try {
        registerUnicaseCollation(seed);
        expect(
          seed.select('SELECT count(*) FROM revlog').single.values.single,
          0,
        );
        seed.execute('UPDATE cards SET id=? WHERE id=?', [
          wide.toInt(),
          first.toInt(),
        ]);
        // Explicit empty TEXT is Core's default CardData and must remain
        // distinct from uncertain malformed local data.
        seed.execute('UPDATE cards SET data=? WHERE id=?', [
          '',
          emptyCard.toInt(),
        ]);
        expect(seed.select('PRAGMA quick_check').single.values.single, 'ok');
      } finally {
        seed.close();
      }
      local.media.createSync(recursive: true);
      File('${coreMedia.path}/control.bin').writeAsBytesSync([0, 9, 255]);
      File('${coreMedia.path}/control.bin')
          .copySync('${local.media.path}/control.bin');
      File(path).copySync(local.path);
      final coreRepo = CollectionStatisticsMediaProvider(core);
      await core.openCore(profile);
      await local.open();
      await coreRepo.loadStatisticsReport();
      await local.report.loadStatisticsReport();
      await core.close();
      await local.runtime.close();
      final beforeCore = _cold(path), beforeLocal = _cold(local.path);
      final coreFiles = _media(coreMedia), localFiles = _media(local.media);
      expect(beforeCore['cards'], beforeLocal['cards']);
      await core.openCore(profile);
      await local.open();
      Future<void> compare(
        String search,
        int days,
        Map<int, int> s,
        Map<int, int> d,
        double median,
      ) async {
        final native = await coreRepo.loadStatisticsReport(
          search: search,
          days: days,
        );
        final sqlite = await local.report.loadStatisticsReport(
          search: search,
          days: days,
        );
        _graph(native, s, d, median);
        _graph(sqlite, s, d, median);
        expect(native.stability, sqlite.stability);
        expect(native.difficulty, sqlite.difficulty);
      }

      for (final days in [0, 7, 31, 365]) {
        await compare(
          'deck:"Memory parent"',
          days,
          {2: 2, 3: 1, 10: 1},
          {0: 1, 99: 1, 50: 1, 30: 1},
          40,
        );
      }
      await compare('deck:"Memory filtered"', 7, {3: 1}, {50: 1}, 50);
      await compare('deck:"Memory no state"', 7, {}, {}, 0);
      await compare('deck:Missing', 7, {}, {}, 0);
      await compare('cid:$wide', 7, {2: 1}, {0: 1}, 0);
      await core.close();
      await local.runtime.close();
      expect(_cold(path), beforeCore);
      expect(_cold(local.path), beforeLocal);
      expect(_media(coreMedia), coreFiles);
      expect(_media(local.media), localFiles);
    } finally {
      await core.close();
      await local.runtime.close();
      root.deleteSync(recursive: true);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
