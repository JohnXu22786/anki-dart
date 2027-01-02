/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io' as io;

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks_proto;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    as scheduler_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:anki_search_parser/anki_search_parser.dart' show deckSearch;
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';

import 'package:anki_app/deck_picker_screen.dart'
    show DeckPickerDeck, DeckPickerScreen;
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/statistics_screen.dart';
import 'package:anki_app/statistics_graphs.dart';
import 'package:anki_app/local_statistics_preferences.dart';
import 'package:anki_app/statistics_print_host.dart';
import 'package:anki_app/text_export_delivery.dart';
import 'package:anki_app/text_export_ready_dialog.dart';
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences,
        GraphPreferences_Weekday,
        GraphsResponse,
        GraphsResponse_Added,
        GraphsResponse_Intervals,
        GraphsResponse_Eases,
        GraphsResponse_Today,
        GraphsResponse_CardCounts,
        GraphsResponse_CardCounts_Counts,
        GraphsResponse_ReviewCountsAndTimes,
        GraphsResponse_ReviewCountsAndTimes_Reviews,
        GraphsResponse_FutureDue,
        GraphsResponse_Hours,
        GraphsResponse_Hours_Hour,
        GraphsResponse_Buttons,
        GraphsResponse_Buttons_ButtonCounts,
        GraphsResponse_TrueRetentionStats,
        GraphsResponse_TrueRetentionStats_TrueRetention;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('local preference records use exact profile keys and strict validated values', () async {
    final previous = SharedPreferencesAsyncPlatform.instance;
    final platform = _StatisticsPreferencePlatform();
    SharedPreferencesAsyncPlatform.instance = platform;
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
    final changes = StreamController<Object>.broadcast();
    addTearDown(changes.close);
    var aReady = true;
    final a = LocalStatisticsRouteAdmission(() => aReady, changes.stream);
    final b = LocalStatisticsRouteAdmission(() => true, changes.stream);
    LocalStatisticsPreferenceStore storeA() =>
        LocalStatisticsPreferenceStore(profileId: 'A/日本', admission: a);
    final storeB = LocalStatisticsPreferenceStore(
      profileId: 'A_日本',
      admission: b,
    );
    final first = storeA();
    expect(first.key, isNot(storeB.key));
    expect(
      () => LocalStatisticsPreferenceStore.keyForProfile(' '),
      throwsArgumentError,
    );
    const defaults = LocalStatisticsPreferences();
    const monday = LocalStatisticsPreferences(
      weekStart: GraphPreferences_Weekday.MONDAY,
      showBacklog: false,
    );
    const friday = LocalStatisticsPreferences(
      weekStart: GraphPreferences_Weekday.FRIDAY,
    );
    const saturday = LocalStatisticsPreferences(
      weekStart: GraphPreferences_Weekday.SATURDAY,
    );
    expect((await first.load()).matches(defaults), isTrue);
    expect(platform.writes, 0);
    expect(
      (await first.save(
        expected: defaults,
        replacement: monday,
      )).matches(monday),
      isTrue,
    );
    expect((await storeA().load()).matches(monday), isTrue);
    expect((await storeB.load()).matches(defaults), isTrue);
    final prefs = SharedPreferencesAsync();
    expect(await prefs.getString(storeB.key), isNull);

    for (final invalid in [
      '{"version":2,"weekStart":1,"showBacklog":true}',
      '{"version":1,"weekStart":2,"showBacklog":true}',
      '{"version":1,"weekStart":1.0,"showBacklog":true}',
      '{"version":1,"weekStart":1,"showBacklog":1}',
      '{"version":1,"weekStart":1,"showBacklog":true,"extra":0}',
      '{"version":1,"weekStart":1}',
      '{bad',
    ]) {
      await prefs.setString(first.key, invalid);
      final before = platform.writes;
      await expectLater(first.load(), throwsFormatException);
      await expectLater(
        first.save(expected: defaults, replacement: friday),
        throwsFormatException,
      );
      expect(platform.writes, before);
      expect(await prefs.getString(first.key), invalid);
    }
    await prefs.setString(first.key, monday.encode());
    platform.failRead = true;
    final beforeRead = platform.writes;
    await expectLater(first.load(), throwsStateError);
    await expectLater(
      first.save(expected: monday, replacement: friday),
      throwsStateError,
    );
    expect(platform.writes, beforeRead);
    platform.failRead = false;

    platform.failBeforeWrite = true;
    await expectLater(
      first.save(expected: monday, replacement: friday),
      throwsStateError,
    );
    expect(platform.writes, beforeRead + 1);
    expect((await first.load()).matches(monday), isTrue);
    platform.throwAfterWrite = true;
    expect(
      (await first.save(expected: monday, replacement: friday)).matches(friday),
      isTrue,
    );
    expect(platform.writes, beforeRead + 2);
    platform.throwAfterWrite = true;
    platform.failReadAfterWrite = true;
    await expectLater(
      first.save(expected: friday, replacement: saturday),
      throwsStateError,
    );
    expect(platform.writes, beforeRead + 3);
    platform.failRead = false;
    // Authoritative fresh read, not a retry of an uncertain write.
    expect((await storeA().load()).matches(saturday), isTrue);
    expect(platform.writes, beforeRead + 3);
    await expectLater(
      first.save(expected: friday, replacement: monday),
      throwsStateError,
    );
    expect(platform.writes, beforeRead + 3);

    // Two independently constructed stores for A share only active admission.
    final held = Completer<void>();
    final entered = Completer<void>();
    platform.holdWrite = held;
    platform.writeEntered = entered;
    final writing = first.save(expected: saturday, replacement: monday);
    final writingCheck = expectLater(writing, throwsUnsupportedError);
    Future<void>? queuedCheck;
    try {
      await entered.future;
      final queued = storeA().save(expected: saturday, replacement: friday);
      queuedCheck = expectLater(queued, throwsUnsupportedError);
      aReady = false;
      changes.add(Object());
      // B can proceed while A's operation is held, using a different exact key.
      expect(
        (await storeB.save(
          expected: defaults,
          replacement: friday,
        )).matches(friday),
        isTrue,
      );
    } finally {
      aReady = false;
      if (!held.isCompleted) held.complete();
      try {
        await writingCheck;
      } finally {
        if (queuedCheck != null) await queuedCheck;
      }
    }
    expect(await prefs.getString(first.key), monday.encode());
    expect(await prefs.getString(storeB.key), friday.encode());
    expect(platform.writes, beforeRead + 5);
    // Actual fresh admission after A's old lease expired.
    final fresh = LocalStatisticsPreferenceStore(
      profileId: 'A/日本',
      admission: LocalStatisticsRouteAdmission(() => true, changes.stream),
    );
    expect((await fresh.load()).matches(monday), isTrue);
  });

  testWidgets(
    'local preference errors, held receipts and replacement never replay or bind stale owner',
    (tester) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      final platform = _StatisticsPreferencePlatform();
      SharedPreferencesAsyncPlatform.instance = platform;
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      final changes = StreamController<Object>.broadcast();
      addTearDown(changes.close);
      var aReady = true;
      final admissionA = LocalStatisticsRouteAdmission(
        () => aReady,
        changes.stream,
      );
      final admissionB = LocalStatisticsRouteAdmission(
        () => true,
        changes.stream,
      );
      final storeA = LocalStatisticsPreferenceStore(
        profileId: 'prefs-A',
        admission: admissionA,
      );
      final storeB = LocalStatisticsPreferenceStore(
        profileId: 'prefs-B',
        admission: admissionB,
      );
      final prefs = SharedPreferencesAsync();
      const weekKey = ValueKey('local-statistics-week-start');
      const backlogKey = ValueKey('local-statistics-backlog');
      const retryKey = ValueKey('local-statistics-preferences-retry');
      const pendingKey = ValueKey('local-statistics-preferences-pending');
      GraphsResponse report() => GraphsResponse(
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(newCards: 1),
        ),
        futureDue: GraphsResponse_FutureDue(futureDue: {-1: 1, 2: 1}),
      );
      Widget route(
        LocalStatisticsRouteAdmission owner,
        LocalStatisticsPreferenceStore? store,
      ) => _app(
        () async => const [],
        reportNotice: 'Local',
        localAdmission: owner,
        localPreferences: store,
        localPreferencesRequired: true,
        loadReport: (_, _) async => report(),
      );
      final week = find.byKey(weekKey);
      final backlog = find.byKey(backlogKey);
      final retry = find.byKey(retryKey);

      // Real production store is unavailable if no exact store exists.
      await tester.pumpWidget(route(admissionA, null));
      await tester.pumpAndSettle();
      expect(find.text('Local graph preferences unavailable'), findsOneWidget);
      expect(week, findsNothing);
      expect(backlog, findsNothing);
      expect(retry, findsNothing);

      platform.failRead = true;
      await tester.pumpWidget(route(admissionA, storeA));
      await tester.pumpAndSettle();
      expect(find.text('Local graph preferences unavailable'), findsOneWidget);
      expect(week, findsNothing);
      expect(platform.writes, 0);
      platform.failRead = false;
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(week, findsOneWidget);
      expect(tester.widget<SwitchListTile>(backlog).value, isTrue);
      expect(platform.writes, 0);

      Future<void> toggle() async {
        await tester.ensureVisible(backlog);
        await tester.pumpAndSettle();
        expect(backlog.hitTestable(), findsOneWidget);
        await tester.tap(backlog.hitTestable());
        await tester.pumpAndSettle();
      }

      platform.failBeforeWrite = true;
      await toggle();
      expect(platform.writes, 1);
      expect(tester.widget<SwitchListTile>(backlog).onChanged, isNull);
      expect(find.text('Local graph preferences unavailable'), findsOneWidget);
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      expect(retry.hitTestable(), findsOneWidget);
      await tester.tap(retry.hitTestable());
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(backlog).value, isTrue);
      expect(platform.writes, 1);

      platform.throwAfterWrite = true;
      platform.failReadAfterWrite = true;
      await toggle();
      expect(platform.writes, 2);
      expect(tester.widget<SwitchListTile>(backlog).onChanged, isNull);
      expect(find.text('Local graph preferences unavailable'), findsOneWidget);
      final oldRetry = tester.widget<TextButton>(retry).onPressed!;
      platform.failRead = false;
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry.hitTestable());
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(backlog).value, isFalse);
      expect(platform.writes, 2);

      // A held read on the same mounted screen must not paint A's values over B.
      final gate = Completer<void>();
      final entered = Completer<void>();
      platform.holdRead = gate;
      platform.readEntered = entered;
      try {
        await tester.pumpWidget(
          route(
            admissionA,
            LocalStatisticsPreferenceStore(
              profileId: 'prefs-A',
              admission: admissionA,
            ),
          ),
        );
        await tester.pump();
        expect(entered.isCompleted, isTrue);
        expect(find.byKey(pendingKey), findsOneWidget);
        expect(week, findsNothing);
        aReady = false;
        changes.add(Object());
        await tester.pumpWidget(route(admissionB, storeB));
        await tester.pumpAndSettle();
        expect(tester.widget<SwitchListTile>(backlog).value, isTrue);
        oldRetry();
        gate.complete();
        await tester.pumpAndSettle();
        expect(tester.widget<SwitchListTile>(backlog).value, isTrue);
        expect(platform.writes, 2);
        expect(await prefs.getString(storeB.key), isNull);
      } finally {
        aReady = false;
        if (!gate.isCompleted) gate.complete();
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
      }
    },
  );

  test('calendar date anchor follows captured cutoff fixed offset across years and DST dates', () {
    int secs(DateTime date) => date.millisecondsSinceEpoch ~/ 1000;
    expect(
      localStatisticsLearningDay(secs(DateTime.utc(2026, 1, 1, 0)), 240),
      DateTime.utc(2025, 12, 31),
    );
    expect(
      localStatisticsLearningDay(secs(DateTime.utc(2026, 3, 8, 9)), -300),
      DateTime.utc(2026, 3, 7),
    );
    expect(
      localStatisticsLearningDay(secs(DateTime.utc(2026, 3, 9, 8)), -240),
      DateTime.utc(2026, 3, 8),
    );
    expect(
      localStatisticsLearningDay(secs(DateTime.utc(2026, 11, 1, 8)), -240),
      DateTime.utc(2026, 10, 31),
    );
    expect(
      localStatisticsLearningDay(secs(DateTime.utc(2026, 11, 2, 9)), -300),
      DateTime.utc(2026, 11, 1),
    );
    expect(localStatisticsLearningDay(8640000000001, 0), isNull);
    expect(localStatisticsLearningDay(-8640000000001, 0), isNull);
    expect(localStatisticsLearningDay(0, 1441), isNull);
    expect(localStatisticsLearningDay(0, -1441), isNull);
    expect(localStatisticsLearningDay(secs(DateTime.utc(1, 1, 1)), 0), isNull);
    expect(
      localStatisticsLearningDay(secs(DateTime.utc(1, 1, 2)), 0),
      DateTime.utc(1),
    );
    expect(
      localStatisticsLearningDay(secs(DateTime.utc(10000, 1, 2)), 0),
      isNull,
    );
  });

  testWidgets(
    'local Calendar zero, omitted, unrepresentable and failed report stay distinct',
    (tester) async {
      final anchor = DateTime.utc(2026, 3, 9);
      final pending = <Completer<StatisticsReportSnapshot>>[];
      Future<StatisticsReportSnapshot> load(
        String search,
        int days,
        bool allCalendarHistory,
      ) {
        final completer = Completer<StatisticsReportSnapshot>();
        pending.add(completer);
        return completer.future;
      }

      await tester.pumpWidget(
        _app(() async => [], reportNotice: 'Local', loadReportSnapshot: load),
      );
      await tester.pump();
      final strings = AppLocalizations.of(
        tester.element(find.byType(StatisticsScreen)),
      )!;
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(find.byType(StatisticsReviewCalendar), findsNothing);
      pending.last.complete(
        StatisticsReportSnapshot(
          GraphsResponse(
            reviews: GraphsResponse_ReviewCountsAndTimes(),
            today: GraphsResponse_Today(answerCount: 0),
          ),
          learningDayUtc: anchor,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No reviews in this report'), findsOneWidget);
      expect(find.byTooltip('2026-03-09: 0'), findsOneWidget);
      Future<void> refresh() async {
        await tester.tap(find.byTooltip(strings.refreshDecks).first);
        await tester.pump();
        expect(find.byType(StatisticsReviewCalendar), findsNothing);
      }

      await refresh();
      pending.last.complete(
        StatisticsReportSnapshot(GraphsResponse(), learningDayUtc: anchor),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Review calendar unavailable for this report'),
        findsOneWidget,
      );
      expect(find.text('No reviews in this report'), findsNothing);
      await refresh();
      pending.last.complete(
        StatisticsReportSnapshot(
          GraphsResponse(
            reviews: GraphsResponse_ReviewCountsAndTimes(
              count: {
                -2147483648: GraphsResponse_ReviewCountsAndTimes_Reviews(
                  learn: 1,
                ),
              },
            ),
            added: GraphsResponse_Added(added: {0: 2}),
          ),
          learningDayUtc: anchor,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Review calendar unavailable for this report'),
        findsOneWidget,
      );
      expect(
        tester
            .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
            .any((chart) => chart.title == strings.statisticsAddedGraph),
        isTrue,
      );
      await refresh();
      pending.last.completeError(
        StateError('Statistics collection was superseded'),
      );
      await tester.pumpAndSettle();
      expect(find.text(strings.statisticsReportFailed), findsOneWidget);
      expect(find.byType(StatisticsReviewCalendar), findsNothing);
    },
  );

  testWidgets(
    'bounded local Calendar displays Gregorian dates across DST and narrow large fonts',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(280, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                child: LocalStatisticsReviewCalendar(
                  title: 'Calendar',
                  learningDayUtc: DateTime.utc(2026, 3, 9),
                  requestedDays: 7,
                  weekdayLabels: const [
                    'Sunday',
                    'Monday',
                    'Tuesday',
                    'Wednesday',
                    'Thursday',
                    'Friday',
                    'Saturday',
                  ],
                  dayCounts: const {0: 3, -1: 1, -2: 2},
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.byTooltip('2026-03-09: 3'), findsOneWidget);
      expect(find.byTooltip('2026-03-08: 1'), findsOneWidget);
      expect(find.byTooltip('2026-03-07: 2'), findsOneWidget);
      expect(
        tester
            .widget<StatisticsReviewCalendar>(
              find.byType(StatisticsReviewCalendar),
            )
            .globalMaxCount,
        3,
      );
    },
  );

  testWidgets(
    'all calendar history has a bounded page and resets after range changes',
    (tester) async {
      final anchor = DateTime.utc(2026, 1, 1);
      Widget app(Map<int, int> counts, int range) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LocalStatisticsReviewCalendar(
              title: 'Calendar',
              learningDayUtc: anchor,
              requestedDays: range,
              weekdayLabels: const [
                'Sun',
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
              ],
              dayCounts: counts,
            ),
          ),
        ),
      );
      final history = {for (var i = 0; i < 4000; i++) -i: i + 1};
      await tester.pumpWidget(app(history, 0));
      StatisticsReviewCalendar graph() =>
          tester.widget<StatisticsReviewCalendar>(
            find.byType(StatisticsReviewCalendar),
          );
      expect(graph().windowFirstOffset, -83);
      expect(graph().globalMaxCount, 4000);
      final older = find.byKey(const ValueKey('local-review-calendar-older'));
      await tester.ensureVisible(older);
      await tester.pumpAndSettle();
      expect(older.hitTestable(), findsOneWidget);
      await tester.tap(older.hitTestable());
      await tester.pumpAndSettle();
      expect(graph().windowFirstOffset, -167);
      expect(graph().windowLastOffset, -84);
      expect(graph().globalMaxCount, 4000);
      await tester.pumpWidget(app(const {0: 1}, 7));
      await tester.pumpAndSettle();
      expect(graph().windowFirstOffset, -6);
      expect(graph().windowLastOffset, 0);
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const ValueKey('local-review-calendar-newer')),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets(
    'actual DeckPicker Statistics captures local preferences and rejects stale visible profile',
    (tester) async {
      final platform = _StatisticsPreferencePlatform();
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance = platform;
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      final fixture = _RetentionFixtureAsync(tester);
      final dir = io.Directory.systemTemp.createTempSync(
        'anki-stat-pref-entry-',
      );
      final a = ProfileId('A-stats-entry');
      final b = ProfileId('B-stats-entry');
      late CollectionRuntime runtime;
      late CollectionDeckPickerRepository repository;
      var created = false;
      var closed = true;
      String location(ProfileId profile) =>
          '${dir.path}/${profile.value}.anki2';
      Future<void> open(ProfileId profile) async {
        await runtime.switchProfile(profile, () async {});
        closed = false;
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        expect(runtime.openProfileId, profile);
        expect(runtime.sqliteViewReady, isTrue);
      }

      final picker = find.byKey(const ValueKey('deck-picker-statistics'));
      final week = find.byKey(const ValueKey('local-statistics-week-start'));
      final backlog = find.byKey(const ValueKey('local-statistics-backlog'));
      StatisticsScreen screen() =>
          tester.widget<StatisticsScreen>(find.byType(StatisticsScreen));
      DropdownButton<GraphPreferences_Weekday> weekControl() =>
          tester.widget<DropdownButton<GraphPreferences_Weekday>>(week);
      SwitchListTile backlogControl() => tester.widget<SwitchListTile>(backlog);

      Future<void> mount(ProfileId visibleProfile) async {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey(visibleProfile),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: DeckPickerScreen(
              repository: repository,
              profileId: visibleProfile.value,
            ),
          ),
        );
        await fixture.until(
          'actual DeckPicker statistics available',
          () =>
              picker.evaluate().length == 1 &&
              picker.hitTestable().evaluate().length == 1,
        );
      }

      Future<void> openStatistics() async {
        await fixture.tap('actual DeckPicker Statistics action', picker);
        await fixture.until(
          'actual Statistics route mounted',
          () => find.byType(StatisticsScreen).evaluate().length == 1,
        );
      }

      Future<LocalStatisticsPreferenceStore> ready(ProfileId owner) async {
        await fixture.until(
          'captured actual local store ready',
          () =>
              week.evaluate().length == 1 &&
              backlog.evaluate().length == 1 &&
              weekControl().onChanged != null &&
              backlogControl().onChanged != null,
        );
        await fixture.settle('actual Statistics route settled');
        final route = screen();
        final store = route.localPreferences!;
        expect(route.localPreferencesRequired, isTrue);
        expect(route.localAdmission, same(store.admission));
        expect(store.admission.isCurrent(), isTrue);
        expect(
          store.key,
          LocalStatisticsPreferenceStore.keyForProfile(owner.value),
        );
        expect(route.loadGraphPreferences, isNull);
        expect(route.saveGraphPreferences, isNull);
        return store;
      }

      Future<void> closeStatistics() async {
        final back = find.descendant(
          of: find.byType(StatisticsScreen),
          matching: find.byType(BackButton),
        );
        await fixture.tap('actual Statistics back', back);
        await fixture.until(
          'actual DeckPicker returned',
          () =>
              find.byType(StatisticsScreen).evaluate().isEmpty &&
              picker.hitTestable().evaluate().length == 1,
        );
      }

      try {
        await fixture.action(
          'real local collection runtime and picker repository',
          () async {
            runtime = CollectionRuntime(
              locationForProfile: (profile) async => location(profile),
              createDriver: () async => CollectionSqliteDriver(
                openDatabase: (path) => sqlite3.open(path),
              ),
            );
            created = true;
            repository = CollectionDeckPickerRepository(runtime);
            await open(a);
            final storage = runtime.storage!;
            final basic = (await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            )).firstWhere((type) => type.name == 'Basic');
            final note =
                models.Note.newNote(basic, randomU64: () => BigInt.from(1608))
                  ..setField(0, 'Actual statistic review duration')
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
            await storage.answerCard(
              cardId: card,
              rating: scheduler_proto.CardAnswer_Rating.GOOD,
              millisecondsTaken: 125,
              baseContext: const models.ReviewSchedulingContext(fuzzFactor: 0),
              loadBalancerEnabled: false,
              answerTiming: storage.answerTimingForNow(now: DateTime.now()),
            );
            await runtime.flushPendingWrites();
          },
        );
        await mount(a);
        await openStatistics();
        final initialStore = await ready(a);
        await fixture.until(
          'actual DeckPicker review time loaded',
          () => find.byType(LocalStatisticsDailyReviews).evaluate().length == 1,
        );
        final realDay = tester
            .widget<LocalStatisticsDailyReviews>(
              find.byType(LocalStatisticsDailyReviews),
            )
            .days
            .single;
        expect(realDay.totalCount, 1);
        expect(realDay.totalMillis, 125);
        expect(realDay.times![LocalReviewKind.learning], 125);
        expect(weekControl().value, GraphPreferences_Weekday.SUNDAY);
        expect(backlogControl().value, isTrue);
        await fixture.tap('actual week choice', week);
        await fixture.settle('actual weekday menu');
        await _tapActualWeekday(
          fixture,
          'actual Friday choice',
          GraphPreferences_Weekday.FRIDAY,
          AppLocalizations.of(tester.element(find.byType(StatisticsScreen)))!
              .statisticsFriday,
        );
        await ready(a);
        expect(weekControl().value, GraphPreferences_Weekday.FRIDAY);
        await fixture.tap('actual hide backlog choice', backlog);
        await ready(a);
        expect(backlogControl().value, isFalse);
        expect(platform.writes, 2);
        await closeStatistics();
        await openStatistics();
        final reopened = await ready(a);
        expect(reopened, isNot(same(initialStore)));
        expect(weekControl().value, GraphPreferences_Weekday.FRIDAY);
        expect(backlogControl().value, isFalse);
        final oldWeek = weekControl().onChanged!;
        final oldBacklog = backlogControl().onChanged!;
        await fixture.action(
          'switch actual collection while old Statistics is mounted',
          () => open(b),
        );
        await fixture.until(
          'old route owner invalidated',
          () => find.textContaining('Reopen Statistics').evaluate().isNotEmpty,
        );
        expect(week, findsNothing);
        expect(backlog, findsNothing);
        expect(find.byType(LocalStatisticsDailyReviews), findsNothing);
        oldWeek(GraphPreferences_Weekday.SATURDAY);
        oldBacklog(true);
        expect(platform.writes, 2);
        await closeStatistics();
        // The actual existing DeckPicker widget still displays A's profile ID.
        // It must not stamp the now-ready B collection as that visible A.
        await openStatistics();
        await fixture.until(
          'mismatched visible profile unavailable',
          () => find.textContaining('Reopen Statistics').evaluate().isNotEmpty,
        );
        expect(screen().localPreferences, isNull);
        expect(screen().localPreferencesRequired, isTrue);
        expect(screen().localAdmission!.isCurrent(), isFalse);
        expect(week, findsNothing);
        expect(backlog, findsNothing);
        await closeStatistics();
        await mount(b);
        await openStatistics();
        await ready(b);
        await fixture.until(
          'actual DeckPicker B empty report loaded',
          () => find.byType(LocalStatisticsDailyReviews).evaluate().length == 1,
        );
        expect(
          tester
              .widget<LocalStatisticsDailyReviews>(
                find.byType(LocalStatisticsDailyReviews),
              )
              .days,
          isEmpty,
        );
        expect(weekControl().value, GraphPreferences_Weekday.SUNDAY);
        expect(backlogControl().value, isTrue);
        final prefs = SharedPreferencesAsync();
        expect(
          await prefs.getString(reopened.key),
          LocalStatisticsPreferences(
            weekStart: GraphPreferences_Weekday.FRIDAY,
            showBacklog: false,
          ).encode(),
        );
        expect(await prefs.getString(screen().localPreferences!.key), isNull);
        expect(platform.writes, 2);
        await tester.pumpWidget(const SizedBox());
        await fixture.settle('actual DeckPicker route unmounted');
        await fixture.action('close real B collection', runtime.close);
        closed = true;
      } finally {
        await tester.pumpWidget(const SizedBox());
        await fixture.settle('actual DeckPicker test cleanup');
        if (created && !closed && !fixture.uncertain) {
          await fixture.action(
            'close actual DeckPicker test collection',
            runtime.close,
          );
          closed = true;
        }
        if ((!created || closed) && !fixture.uncertain) {
          dir.deleteSync(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'actual local calendar uses captured scheduler date, filters, persisted preferences and history pages',
    (tester) async {
      final previousPreferences = SharedPreferencesAsyncPlatform.instance;
      final preferencePlatform = _StatisticsPreferencePlatform();
      SharedPreferencesAsyncPlatform.instance = preferencePlatform;
      addTearDown(
        () => SharedPreferencesAsyncPlatform.instance = previousPreferences,
      );
      const day = 86400;
      final fixture = _RetentionFixtureAsync(tester);
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-calendar-',
      );
      final filename = '${directory.path}/collection.anki2';
      final wallNow = DateTime.now();
      final now = DateTime(wallNow.year, wallNow.month, wallNow.day + 1, 2);
      final anchor = DateTime.utc(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 1));
      late Database db;
      late CollectionRuntime runtime;
      late CollectionStatisticsMediaProvider repository;
      late List<DeckPickerDeck> decks;
      late Map<String, Object> baseline;
      var created = false;
      var closed = true;
      final requests =
          <(String, int, bool, Completer<StatisticsReportSnapshot>)>[];
      var deckReads = 0;
      late LocalStatisticsRouteAdmission admission;
      late Int64 sharedCardId;
      late Int64 sharedNoteId;
      Map<String, Object> snapshot(Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type,usn'),
          ('decks', 'id'),
          ('deck_config', 'id'),
          ('config', 'key'),
          ('col', 'id'),
          ('notetypes', 'id'),
          ('fields', 'ntid,ord'),
          ('templates', 'ntid,ord'),
          ('tags', 'tag'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
      Map<String, Object> cold([String? location]) {
        final connection = sqlite3.open(
          location ?? filename,
          mode: OpenMode.readOnly,
        );
        try {
          registerUnicaseCollation(connection);
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      Future<void> open() async {
        closed = false;
        await runtime.openOrCreate(
          ProfileId.defaultId,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
      }

      try {
        await fixture.action(
          'construct local Calendar owner in real zone',
          () async {
            runtime = CollectionRuntime(
              locationForProfile: (profile) async =>
                  profile == ProfileId.defaultId
                  ? filename
                  : '${directory.path}/control.anki2',
              createDriver: () async => CollectionSqliteDriver(
                openDatabase: (path) => db = sqlite3.open(path),
              ),
            );
            repository = CollectionStatisticsMediaProvider(
              runtime,
              now: () => now,
            );
            created = true;
          },
        );
        await fixture.action('seed actual review calendar', () async {
          await open();
          final storage = runtime.storage!;
          await storage.writeCollectionConfig('schedVer', 2);
          await storage.writeCollectionConfig('rollover', 4);
          expect(storage.readCollectionConfig('schedVer'), 2);
          expect(storage.readCollectionConfig('rollover'), 4);
          final parent = await storage.getOrCreateNormalDeck('Calendar parent');
          final child = await storage.getOrCreateNormalDeck(
            'Calendar parent::Child',
          );
          final filtered = storage.decks.addDeck(
            models.Deck(
              name: 'Calendar filtered',
              kind: models.DeckKind.filtered(decks_proto.Deck_Filtered()),
            ),
          );
          final control = await storage.getOrCreateNormalDeck(
            'Calendar control',
          );
          decks = [
            for (final deck in [parent, child, filtered, control])
              DeckPickerDeck(id: deck.id.toInt(), name: deck.name),
          ];
          final basic = (await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          )).firstWhere((type) => type.name == 'Basic');
          final ids = <Int64>[];
          for (final deck in [parent, child, filtered, control]) {
            final note =
                models.Note.newNote(
                    basic,
                    randomU64: () => BigInt.from(ids.length + 900),
                  )
                  ..setField(0, 'Calendar test ${ids.length}')
                  ..setField(1, 'Answer')
                  ..prepareForUpdate(basic, normalizeText: false);
            await storage.addNote(note);
            ids.add(
              await storage.addCard(
                models.Card.newCard(
                  noteId: note.id,
                  templateIdx: 0,
                  deckId: deck.id,
                  due: 0,
                ),
              ),
            );
          }
          sharedCardId = ids.first;
          sharedNoteId = Int64(
            db.select('SELECT nid FROM cards WHERE id=?', [
                  sharedCardId.toInt(),
                ]).single['nid']
                as int,
          );
          db.execute('UPDATE cards SET odid=? WHERE id=?', [
            child.id.toInt(),
            ids[2].toInt(),
          ]);
          final timing = storage.answerTimingForNow(now: now);
          final cutoff = timing.nextDayAt;
          expect(
            cutoff,
            DateTime(now.year, now.month, now.day, 4).millisecondsSinceEpoch ~/
                1000,
          );
          await storage.answerCard(
            cardId: ids[0],
            rating: scheduler_proto.CardAnswer_Rating.GOOD,
            millisecondsTaken: 120,
            baseContext: const models.ReviewSchedulingContext(fuzzFactor: 0),
            loadBalancerEnabled: false,
            answerTiming: timing,
          );
          expect(
            db.select('SELECT ease FROM revlog WHERE cid=?', [
              ids[0].toInt(),
            ]).single['ease'],
            3,
          );
          for (final (index, millis, kind, rating, lastIvl, time) in [
            (1, cutoff * 1000 - 1, 1, 2, 20, 125),
            (2, (cutoff - day) * 1000 - 1, 3, 3, 21, 60999),
            (0, (cutoff - day) * 1000, 2, 1, 21, 1250),
            (0, (cutoff - 8 * day) * 1000, 1, 4, 21, 500),
            (0, (cutoff - 366 * day) * 1000, 1, 2, 21, 500),
            (0, (cutoff - 500 * day) * 1000, 1, 4, 21, 500),
            (3, cutoff * 1000 - 2, 1, 3, 21, 500),
            (0, cutoff * 1000 - 3, 4, 3, 21, 90000),
            (0, cutoff * 1000 - 4, 5, 3, 21, 90000),
            (0, cutoff * 1000, 1, 3, 21, 90000),
          ]) {
            db.execute(
              'INSERT INTO revlog (id,cid,usn,ease,ivl,lastIvl,factor,time,type) VALUES (?,?,?,?,?,?,?,?,?)',
              [
                millis,
                ids[index].toInt(),
                -1,
                rating,
                25,
                lastIvl,
                2500,
                time,
                kind,
              ],
            );
          }
          // Real scheduled review cards: one overdue, one future. The
          // existing revlog/date controls remain unchanged by these fixtures.
          final elapsed = storage.timingTodayForNow(now: now).daysElapsed;
          db.execute(
            'UPDATE cards SET type=2, queue=2, ivl=25, due=? WHERE id=?',
            [elapsed - 2, ids[1].toInt()],
          );
          db.execute(
            'UPDATE cards SET type=2, queue=2, ivl=25, due=? WHERE id=?',
            [elapsed + 2, ids[3].toInt()],
          );
          await runtime.flushPendingWrites();
          baseline = snapshot(db);
        });
        final links = <String>[];
        Future<StatisticsReportSnapshot> load(
          String search,
          int days,
          bool allCalendarHistory,
        ) {
          final pending = Completer<StatisticsReportSnapshot>();
          requests.add((search, days, allCalendarHistory, pending));
          return pending.future;
        }

        Future<void> mount(ProfileId profile) async {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          admission = repository.captureLocalStatisticsRoute(profile.value);
          expect(admission.isCurrent(), isTrue);
          await tester.pumpWidget(
            _app(
              () async {
                deckReads++;
                return decks;
              },
              reportNotice: 'Local',
              localAdmission: admission,
              localPreferences: LocalStatisticsPreferenceStore(
                profileId: profile.value,
                admission: admission,
              ),
              localPreferencesRequired: true,
              loadReportSnapshot: load,
              onSearch: admission.bindSearch(links.add),
            ),
          );
          await tester.pump();
        }

        await mount(ProfileId.defaultId);
        final strings = AppLocalizations.of(
          tester.element(find.byType(StatisticsScreen)),
        )!;
        StatisticsReviewCalendar calendar() =>
            tester.widget<StatisticsReviewCalendar>(
              find.byType(StatisticsReviewCalendar),
            );
        Future<StatisticsReportSnapshot> complete(
          String deck,
          int days,
          Map<int, int> expected, {
          bool all = false,
        }) async {
          expect(find.byType(CircularProgressIndicator), findsWidgets);
          expect(find.byType(StatisticsReviewCalendar), findsNothing);
          final (search, range, allRequested, pending) = requests.last;
          expect(search, deck.isEmpty ? '' : deckSearch(deck));
          expect(range, days);
          expect(allRequested, all);
          final report = await fixture.real(
            'actual calendar query $search/$days',
            () async {
              final returned = await admission.read(
                () => repository.loadStatisticsSnapshot(
                  search: search,
                  days: days,
                  allCalendarHistory: all,
                ),
              );
              expect(returned.learningDayUtc, anchor);
              final legacy = await repository.loadStatisticsReport(
                search: search,
                days: days,
              );
              expect(returned.response.writeToBuffer(), legacy.writeToBuffer());
              expect(snapshot(db), baseline);
              return returned;
            },
          );
          pending.complete(report);
          await fixture.until(
            'actual Calendar available',
            () => find.byType(StatisticsReviewCalendar).evaluate().length == 1,
          );
          await fixture.settle('calendar loaded');
          expect(calendar().dayCounts, expected);
          final activity = tester.widget<LocalStatisticsDailyReviews>(
            find.byType(LocalStatisticsDailyReviews),
          );
          final finite = report.response.reviews;
          expect(
            activity.days.map((day) => day.offset).toSet(),
            finite.count.keys.toSet(),
          );
          expect(
            activity.days.map((day) => day.offset).toSet(),
            finite.time.keys.toSet(),
          );
          // The visual report must consume exact per-day raw milliseconds,
          // not rounded minutes or the independent all-history calendar.
          for (final day in activity.days) {
            final counts = finite.count[day.offset]!;
            final times = finite.time[day.offset]!;
            expect(day.counts!.values.toList(), [
              counts.learn,
              counts.relearn,
              counts.young,
              counts.mature,
              counts.filtered,
            ]);
            expect(day.times!.values.toList(), [
              times.learn,
              times.relearn,
              times.young,
              times.mature,
              times.filtered,
            ]);
          }
          expect(calendar().calendarAnchorUtc, anchor);
          expect(calendar().onSearch, isNull);
          expect(calendar().windowLastOffset, 0);
          expect(
            calendar().windowLastOffset! - calendar().windowFirstOffset!,
            lessThan(84),
          );
          expect(links, isEmpty);
          expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
          return report;
        }

        Future<void> selectDeck(
          String name,
          int days,
          Map<int, int> expected, {
          bool all = false,
        }) async {
          await fixture.tap(
            'deck calendar selector',
            find.byType(DropdownButtonFormField<String>).first,
          );
          await fixture.settle('calendar deck menu');
          await fixture.tap('select $name', find.text(name).last);
          await complete(name, days, expected, all: all);
        }

        Future<StatisticsReportSnapshot> range(
          int days,
          Map<int, int> expected,
        ) async {
          await fixture.tap(
            'calendar range selector',
            find.byType(DropdownButtonFormField<int>),
          );
          await fixture.settle('calendar range menu');
          await fixture.tap(
            'calendar range $days',
            find.text(strings.statisticsReportDaysLabel(days)).last,
          );
          return complete('Calendar parent', days, expected);
        }

        final firstReport = await complete('', 31, {0: 3, -1: 2, -8: 1});
        LocalStatisticsDailyReviews activity() =>
            tester.widget<LocalStatisticsDailyReviews>(
              find.byType(LocalStatisticsDailyReviews),
            );
        final todayReview = activity().days.singleWhere(
          (day) => day.offset == 0,
        );
        final yesterdayReview = activity().days.singleWhere(
          (day) => day.offset == -1,
        );
        expect(todayReview.counts!.values.toList(), [1, 0, 1, 1, 0]);
        expect(todayReview.times!.values.toList(), [120, 0, 125, 500, 0]);
        expect(yesterdayReview.counts!.values.toList(), [0, 1, 0, 0, 1]);
        expect(yesterdayReview.times!.values.toList(), [0, 1250, 0, 0, 60999]);
        expect(todayReview.totalMillis, 745);
        expect(yesterdayReview.totalMillis, 62249);
        final graph = find.byKey(const ValueKey('local-daily-review-activity'));
        expect(
          find.descendant(
            of: graph,
            matching: find.text('${strings.statisticsReviewTimeGraph}: 745 ms'),
          ),
          findsOneWidget,
        );
        await fixture.tap(
          'select real yesterday review breakdown',
          find.byKey(const ValueKey('local-review-day--1')),
        );
        await fixture.settle('real local review day selected');
        expect(
          find.byTooltip(
            '${strings.statisticsYesterday}: 1 min 2.249 s (62249 ms)',
          ),
          findsOneWidget,
        );
        final filteredReview = find.byKey(
          const ValueKey('local-review-kind-filtered'),
        );
        expect(
          find.descendant(
            of: filteredReview,
            matching: find.text(
              '${strings.statisticsReviewTimeGraph}: 1 min 0.999 s',
            ),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: filteredReview,
            matching: find.text('${strings.statisticsReviewCountsGraph}: 1'),
          ),
          findsOneWidget,
        );
        expect(links, isEmpty);
        final weekStart = find.byKey(
          const ValueKey('local-statistics-week-start'),
        );
        final backlogSwitch = find.byKey(
          const ValueKey('local-statistics-backlog'),
        );
        DropdownButton<GraphPreferences_Weekday> weekControl() =>
            tester.widget<DropdownButton<GraphPreferences_Weekday>>(weekStart);
        SwitchListTile backlogControl() =>
            tester.widget<SwitchListTile>(backlogSwitch);
        Future<void> preferencesReady() async {
          await fixture.until(
            'actual local preference receipt ready',
            () =>
                weekStart.evaluate().length == 1 &&
                backlogSwitch.evaluate().length == 1 &&
                weekControl().onChanged != null &&
                backlogControl().onChanged != null,
          );
          await fixture.settle('local preference controls stable');
        }

        await preferencesReady();
        expect(weekControl().value, GraphPreferences_Weekday.SUNDAY);
        expect(backlogControl().value, isTrue);
        String dateLabel(DateTime date) =>
            '${date.year.toString().padLeft(4, "0")}-${date.month.toString().padLeft(2, "0")}-${date.day.toString().padLeft(2, "0")}';
        expect(find.byTooltip('${dateLabel(anchor)}: 3'), findsOneWidget);
        expect(
          find.byTooltip(
            '${dateLabel(anchor.subtract(const Duration(days: 2)))}: 0',
          ),
          findsOneWidget,
        );
        // Real loaded report is reused when changing purely visual prefs.
        final requestsBeforePreferences = requests.length;
        final rawBeforePreferences = firstReport.response.writeToBuffer();
        final maxBeforePreferences = calendar().globalMaxCount;
        final dateCell = find.byTooltip('${dateLabel(anchor)}: 3');
        Future<void> chooseWeek(
          GraphPreferences_Weekday week,
          int columnOrigin,
        ) async {
          await fixture.tap('local week-start menu', weekStart);
          await fixture.settle('local week-start menu shown');
          final label = switch (week) {
            GraphPreferences_Weekday.SUNDAY => strings.statisticsSunday,
            GraphPreferences_Weekday.MONDAY => strings.statisticsMonday,
            GraphPreferences_Weekday.FRIDAY => strings.statisticsFriday,
            GraphPreferences_Weekday.SATURDAY => strings.statisticsSaturday,
            _ => throw StateError('Unexpected week start'),
          };
          await _tapActualWeekday(
            fixture,
            'actual weekday selection $week',
            week,
            label,
          );
          await preferencesReady();
          expect(weekControl().value, week);
          expect(calendar().firstDayOfWeek, week);
          expect(calendar().dayCounts, {0: 3, -1: 2, -8: 1});
          expect(calendar().calendarAnchorUtc, anchor);
          expect(calendar().globalMaxCount, maxBeforePreferences);
          final grid = find.descendant(
            of: find.byType(StatisticsReviewCalendar),
            matching: find.byType(GridView),
          );
          expect(grid, findsOneWidget);
          expect(dateCell, findsOneWidget);
          final gridRect = tester.getRect(grid);
          final cellCenter = tester.getCenter(dateCell);
          final column = ((cellCenter.dx - gridRect.left) * 7 / gridRect.width)
              .floor();
          expect(column, (anchor.weekday % 7 - columnOrigin + 7) % 7);
          expect(requests.length, requestsBeforePreferences);
        }

        await chooseWeek(GraphPreferences_Weekday.MONDAY, 1);
        await chooseWeek(GraphPreferences_Weekday.FRIDAY, 5);
        await chooseWeek(GraphPreferences_Weekday.SATURDAY, 6);
        await chooseWeek(GraphPreferences_Weekday.FRIDAY, 5);
        final rawFuture = firstReport.response.futureDue;
        expect(rawFuture.futureDue[-2], 1);
        expect(rawFuture.futureDue[2], 1);
        expect(rawFuture.haveBacklog, isTrue);
        StatisticsBarChart dueChart() => tester
            .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
            .singleWhere(
              (chart) => chart.title == strings.statisticsFutureDueGraph,
            );
        String? trailing(String title) =>
            (tester
                        .widget<ListTile>(find.widgetWithText(ListTile, title))
                        .trailing
                    as Text)
                .data;
        expect(dueChart().values.any((bucket) => bucket.key == '-2'), isTrue);
        await fixture.tap('hide actual overdue review bars', backlogSwitch);
        await preferencesReady();
        expect(backlogControl().value, isFalse);
        expect(
          dueChart().values.any((bucket) => int.parse(bucket.key) < 0),
          isFalse,
        );
        expect(dueChart().values.any((bucket) => bucket.key == '2'), isTrue);
        expect(
          trailing(strings.statisticsGraphDailyLoad),
          '${rawFuture.dailyLoad}',
        );
        expect(trailing(strings.statisticsGraphBacklog), 'true');
        expect(requests.length, requestsBeforePreferences);
        expect(firstReport.response.writeToBuffer(), rawBeforePreferences);
        await fixture.action('persisted actual owner A settings', () async {
          final raw = await SharedPreferencesAsync().getString(
            LocalStatisticsPreferenceStore.keyForProfile(
              ProfileId.defaultId.value,
            ),
          );
          final saved = LocalStatisticsPreferences.decode(raw);
          expect(saved.weekStart, GraphPreferences_Weekday.FRIDAY);
          expect(saved.showBacklog, isFalse);
          expect(snapshot(db), baseline);
        });
        await selectDeck('Calendar parent', 31, {0: 2, -1: 2, -8: 1});
        await range(7, {0: 2, -1: 2, -8: 1});
        final limited = await range(365, {0: 2, -1: 2, -8: 1, -366: 1});
        await fixture.tap(
          'all calendar history only',
          find.byKey(const ValueKey('local-review-calendar-all-history')),
        );
        final full = await complete('Calendar parent', 365, {
          0: 2,
          -1: 2,
          -8: 1,
          -366: 1,
          -500: 1,
        }, all: true);
        expect(full.response.writeToBuffer(), limited.response.writeToBuffer());
        expect(full.response.reviews.count.keys, isNot(contains(-500)));
        expect(calendar().firstDayOfWeek, GraphPreferences_Weekday.FRIDAY);
        expect(backlogControl().value, isFalse);
        final reviewChart = tester
            .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
            .firstWhere(
              (chart) => chart.title == strings.statisticsReviewCountsGraph,
            );
        expect(reviewChart.values, hasLength(4));
        final globalMaximum = calendar().globalMaxCount;
        for (var page = 0; page < 5; page++) {
          await fixture.tap(
            'older calendar page',
            find.byKey(const ValueKey('local-review-calendar-older')),
          );
          await fixture.settle('older calendar loaded');
          expect(
            calendar().windowLastOffset! - calendar().windowFirstOffset!,
            lessThan(84),
          );
          expect(calendar().globalMaxCount, globalMaximum);
        }
        expect(calendar().windowFirstOffset, -500);
        expect(
          find.byTooltip(
            '${dateLabel(anchor.subtract(const Duration(days: 500)))}: 1',
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<TextButton>(
                find.byKey(const ValueKey('local-review-calendar-older')),
              )
              .onPressed,
          isNull,
        );
        await fixture.tap(
          'newer calendar page',
          find.byKey(const ValueKey('local-review-calendar-newer')),
        );
        await fixture.settle('newer calendar loaded');
        expect(calendar().windowLastOffset, -336);
        final pageStart = calendar().windowFirstOffset;
        final pageCount = requests.length;
        await fixture.tap(
          'change week start without changing calendar page',
          weekStart,
        );
        await fixture.settle('week start popup on older page');
        await _tapActualWeekday(
          fixture,
          'select Monday on older page',
          GraphPreferences_Weekday.MONDAY,
          strings.statisticsMonday,
        );
        await preferencesReady();
        expect(calendar().firstDayOfWeek, GraphPreferences_Weekday.MONDAY);
        expect(calendar().windowLastOffset, -336);
        expect(calendar().windowFirstOffset, pageStart);
        expect(calendar().globalMaxCount, globalMaximum);
        expect(requests.length, pageCount);
        await selectDeck('Calendar parent::Child', 365, {
          0: 1,
          -1: 1,
        }, all: true);
        await selectDeck('Calendar filtered', 365, {-1: 1}, all: true);
        await selectDeck('Calendar control', 365, {0: 1}, all: true);
        Future<void> rejectHeldCalendar(ProfileId target) async {
          final oldTileTap = tester
              .widgetList<ListTile>(find.byType(ListTile))
              .singleWhere(
                (tile) =>
                    tile.title is Text &&
                    (tile.title as Text).data == strings.statisticsNewCards &&
                    tile.onTap != null,
              )
              .onTap!;
          final oldRouteSearch = admission.bindSearch(links.add)!;
          final oldWeekChange = weekControl().onChanged!;
          final oldBacklogChange = backlogControl().onChanged!;
          final writeGate = Completer<void>();
          final writeEntered = Completer<void>();
          final writeFinished = Completer<void>();
          preferencePlatform.holdWrite = writeGate;
          preferencePlatform.writeEntered = writeEntered;
          preferencePlatform.writeFinished = writeFinished;
          // Already admitted writes retain their old profile key. An owner
          // transition cannot undo a platform write once it has started.
          oldBacklogChange(true);
          await fixture.until(
            'actual held preference write entered',
            () => writeEntered.isCompleted,
          );
          expect(weekControl().onChanged, isNull);
          expect(backlogControl().onChanged, isNull);
          oldTileTap();
          expect(links, hasLength(1));
          links.clear();
          await fixture.tap(
            'refresh actual calendar',
            find.byTooltip(strings.refreshDecks).first,
          );
          expect(find.byType(StatisticsReviewCalendar), findsNothing);
          expect(find.byType(LocalStatisticsDailyReviews), findsNothing);
          final (search, days, allHistory, pending) = requests.last;
          final error = await fixture.real<Object>(
            'actual owner transition invalidates Calendar',
            () async {
              final lease = runtime.pendingCollectionLifecycle;
              final result = repository
                  .loadStatisticsSnapshot(
                    search: search,
                    days: days,
                    allCalendarHistory: allHistory,
                  )
                  .then<Object>(
                    (value) => value,
                    onError: (Object error) => error,
                  );
              final entered = Completer<void>();
              final release = Completer<void>();
              final switching = runtime.switchProfile(target, () async {
                entered.complete();
                await release.future;
              });
              try {
                await entered.future;
                expect(runtime.pendingCollectionLifecycle, isNot(same(lease)));
                writeGate.complete();
                // A captured actual tile and the route-bound callback must both
                // reject the old owner even before the stream causes a repaint.
                oldTileTap();
                oldRouteSearch('stale calendar card count');
                oldWeekChange(GraphPreferences_Weekday.SATURDAY);
                oldBacklogChange(true);
                expect(links, isEmpty);
                final outcome = await result;
                expect(
                  outcome,
                  isA<StateError>().having(
                    (e) => e.message,
                    'message',
                    'Statistics collection was superseded',
                  ),
                );
                return outcome;
              } finally {
                release.complete();
                await switching;
              }
            },
          );
          pending.completeError(error);
          await fixture.until(
            'old admitted preference write finished',
            () => writeFinished.isCompleted,
          );
          await fixture.settle('stale calendar failure shown');
          expect(weekStart, findsNothing);
          expect(backlogSwitch, findsNothing);
          expect(find.byType(StatisticsReviewCalendar), findsNothing);
          expect(find.byType(LocalStatisticsDailyReviews), findsNothing);
          expect(find.textContaining('Reopen Statistics'), findsOneWidget);
          expect(admission.isCurrent(), isFalse);
          oldTileTap();
          oldRouteSearch('settled stale calendar card count');
          oldWeekChange(GraphPreferences_Weekday.SATURDAY);
          oldBacklogChange(true);
          expect(links, isEmpty);
          final beforeRequests = requests.length;
          final beforeDeckReads = deckReads;
          await fixture.tap(
            'old route refresh rejected',
            find.byTooltip(strings.refreshDecks),
          );
          await fixture.settle('old route remains unavailable');
          expect(requests.length, beforeRequests);
          expect(deckReads, beforeDeckReads);
          expect(find.byType(StatisticsReviewCalendar), findsNothing);
        }

        await rejectHeldCalendar(ProfileId.defaultId);
        await fixture.action('same-profile ABA retained data', () async {
          expect(snapshot(db), baseline);
        });
        await mount(ProfileId.defaultId);
        await complete('', 31, {0: 3, -1: 2, -8: 1});
        await preferencesReady();
        expect(weekControl().value, GraphPreferences_Weekday.MONDAY);
        expect(calendar().firstDayOfWeek, GraphPreferences_Weekday.MONDAY);
        expect(backlogControl().value, isTrue);
        // Fresh owner A reads the actual previous admitted write. Make a new
        // intentional change before the held A→B stale route case.
        await fixture.tap('fresh A hides backlog again', backlogSwitch);
        await preferencesReady();
        expect(backlogControl().value, isFalse);
        await selectDeck('Calendar control', 31, {0: 1});
        final otherProfile = ProfileId('calendar-control');
        await rejectHeldCalendar(otherProfile);
        final sourceBaseline = baseline;
        final sourceDecks = decks;
        final otherPath = '${directory.path}/control.anki2';
        await fixture.action(
          'open independent same-name calendar owner',
          () async {
            closed = true;
            expect(cold(), sourceBaseline);
            closed = false;
            await runtime.openOrCreate(
              otherProfile,
              callbacks: (storage) =>
                  appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
            );
            final storage = runtime.storage!;
            await storage.writeCollectionConfig('schedVer', 2);
            await storage.writeCollectionConfig('rollover', 4);
            final controlSnapshot = await repository.loadStatisticsSnapshot(
              days: 31,
            );
            expect(controlSnapshot.response.reviews.count, isEmpty);
            final parent = await storage.getOrCreateNormalDeck(
              'Calendar parent',
            );
            final basic = (await storage.getNotetypesByIds(
              await storage.getAllNotetypeIds(),
            )).firstWhere((type) => type.name == 'Basic');
            final note =
                models.Note.newNote(basic, randomU64: () => BigInt.from(1500))
                  ..setField(0, 'Independent Calendar control')
                  ..setField(1, 'Answer')
                  ..prepareForUpdate(basic, normalizeText: false);
            await storage.addNote(note);
            final cid = await storage.addCard(
              models.Card.newCard(
                noteId: note.id,
                templateIdx: 0,
                deckId: parent.id,
                due: 0,
              ),
            );
            // Independent fixture B intentionally reuses A's actual stored
            // IDs, but has different history and preference ownership.
            db.execute('UPDATE notes SET id=? WHERE id=?', [
              sharedNoteId.toInt(),
              note.id.toInt(),
            ]);
            db.execute('UPDATE cards SET id=?,nid=? WHERE id=?', [
              sharedCardId.toInt(),
              sharedNoteId.toInt(),
              cid.toInt(),
            ]);
            expect((await storage.getCard(sharedCardId))!.noteId, sharedNoteId);
            final cutoff = storage.timingTodayForNow(now: now).nextDayAt;
            for (final delta in [1, 2]) {
              db.execute(
                'INSERT INTO revlog (id,cid,usn,ease,ivl,lastIvl,factor,time,type) VALUES (?,?,?,?,?,?,?,?,?)',
                [
                  cutoff * 1000 - delta,
                  sharedCardId.toInt(),
                  -1,
                  3,
                  25,
                  21,
                  2500,
                  500,
                  1,
                ],
              );
            }
            await runtime.flushPendingWrites();
            decks = [DeckPickerDeck(id: parent.id.toInt(), name: parent.name)];
            baseline = snapshot(db);
          },
        );
        final beforeOldRequests = requests.length;
        final beforeOldDeckReads = deckReads;
        await fixture.tap(
          'settled B old A refresh rejected',
          find.byTooltip(strings.refreshDecks),
        );
        await fixture.settle('settled B old A remains unavailable');
        expect(requests.length, beforeOldRequests);
        expect(deckReads, beforeOldDeckReads);
        expect(find.byType(StatisticsReviewCalendar), findsNothing);
        expect(find.byType(LocalStatisticsDailyReviews), findsNothing);
        expect(
          repository
              .captureLocalStatisticsRoute(ProfileId.defaultId.value)
              .isCurrent(),
          isFalse,
        );
        await mount(otherProfile);
        await complete('', 31, {0: 2});
        await preferencesReady();
        expect(weekControl().value, GraphPreferences_Weekday.SUNDAY);
        expect(calendar().firstDayOfWeek, GraphPreferences_Weekday.SUNDAY);
        expect(backlogControl().value, isTrue);
        await selectDeck('Calendar parent', 31, {0: 2});
        await tester.pumpWidget(const SizedBox());
        await fixture.settle('independent control unmounted');
        await fixture.action('independent control cold snapshot', () async {
          await runtime.close();
          closed = true;
          expect(cold(otherPath), baseline);
          expect(cold(), sourceBaseline);
        });
        baseline = sourceBaseline;
        await tester.pumpWidget(const SizedBox());
        await fixture.settle('calendar unmounted');
        await fixture.action('cold calendar snapshot', () async {
          await runtime.switchProfile(ProfileId.defaultId, () async {});
          expect(cold(), baseline);
          await open();
          final reopened = await repository.loadStatisticsSnapshot(
            search: deckSearch('Calendar parent'),
            days: 365,
            allCalendarHistory: true,
          );
          expect(reopened.learningDayUtc, anchor);
          expect(
            reopened.response.writeToBuffer(),
            full.response.writeToBuffer(),
          );
          expect(reopened.allCalendarCounts, full.allCalendarCounts);
          expect(snapshot(db), baseline);
        });
        // Fresh route + SharedPreferencesAsync instance, genuine cold-open A.
        decks = sourceDecks;
        await mount(ProfileId.defaultId);
        await complete('', 31, {0: 3, -1: 2, -8: 1});
        await preferencesReady();
        expect(weekControl().value, GraphPreferences_Weekday.MONDAY);
        expect(calendar().firstDayOfWeek, GraphPreferences_Weekday.MONDAY);
        expect(backlogControl().value, isTrue);
        await tester.pumpWidget(const SizedBox());
        await fixture.settle('cold reopened preference route unmounted');
        await fixture.action('cold reopened owner unchanged', () async {
          await runtime.close();
          closed = true;
          expect(cold(), baseline);
        });
      } finally {
        await tester.pumpWidget(const SizedBox());
        for (final (_, _, _, pending) in requests) {
          if (!pending.isCompleted) {
            pending.complete(StatisticsReportSnapshot(GraphsResponse()));
          }
        }
        await fixture.settle('calendar fixture cleanup');
        final heldWrite =
            preferencePlatform.activeHeldWrite ?? preferencePlatform.holdWrite;
        if (heldWrite != null && !heldWrite.isCompleted) heldWrite.complete();
        if (created && !closed && !fixture.uncertain) {
          await fixture.action('calendar cleanup close', runtime.close);
          closed = true;
        }
        if ((!created || closed) && !fixture.uncertain) {
          directory.deleteSync(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  testWidgets(
    'real SQLite retention screen filters, changes range and survives reopen',
    (tester) async {
      const day = 86400;
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-retention-',
      );
      final filename = '${directory.path}/collection.anki2';
      final fixture = _RetentionFixtureAsync(tester);
      late Database db;
      late CollectionRuntime runtime;
      late CollectionStatisticsMediaProvider repository;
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

      late Map<String, Object> baseline;
      late Int64 parentId;
      late Int64 childId;
      late Int64 filteredId;
      late Int64 controlId;
      late int cutoff;
      var created = false;
      var closed = true;
      final requests = <(String, int, Completer<GraphsResponse>)>[];
      try {
        await fixture.action('construct collection in real zone', () async {
          runtime = CollectionRuntime(
            locationForProfile: (_) async => filename,
            createDriver: () async => CollectionSqliteDriver(
              openDatabase: (path) => db = sqlite3.open(path),
            ),
          );
          repository = CollectionStatisticsMediaProvider(
            runtime,
            localOffsetSecondsForNow: (_) => 0,
          );
          created = true;
        });
        await fixture.action('open collection', () async {
          closed = false;
          await open();
        });
        await fixture.action('seed selected and control revlogs', () async {
          final storage = runtime.storage!;
          final parent = await storage.getOrCreateNormalDeck(
            'Retention parent',
          );
          parentId = parent.id;
          final child = await storage.getOrCreateNormalDeck(
            'Retention parent::Child',
          );
          final other = await storage.getOrCreateNormalDeck(
            'Retention control',
          );
          childId = child.id;
          controlId = other.id;
          final filtered = storage.decks.addDeck(
            models.Deck(
              name: 'Retention filtered',
              kind: models.DeckKind.filtered(decks_proto.Deck_Filtered()),
            ),
          );
          filteredId = filtered.id;
          final basic = (await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          )).firstWhere((type) => type.name == 'Basic');
          var seed = 100;
          final ids = <Int64>[];
          for (final (deck, original) in [
            (parent.id, Int64.ZERO),
            (child.id, Int64.ZERO),
            (filtered.id, child.id),
            (other.id, Int64.ZERO),
          ]) {
            final note =
                models.Note.newNote(basic, randomU64: () => BigInt.from(seed++))
                  ..setField(0, 'Retention fixture $seed')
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
              'UPDATE cards SET type=2,queue=2,ivl=21,odid=? WHERE id=?',
              [original.toInt(), id.toInt()],
            );
            ids.add(id);
          }
          cutoff = storage.timingTodayForNow().nextDayAt;
          for (final (index, millis, button, interval) in [
            (0, cutoff * 1000 - 1, 1, 20),
            (1, (cutoff - day) * 1000 - 1, 2, 21),
            (2, (cutoff - 8 * day) * 1000, 3, 20),
            (0, (cutoff - 31 * day) * 1000, 1, 21),
            (0, (cutoff - 366 * day) * 1000, 4, 20),
            (3, cutoff * 1000 - 2, 1, 21),
          ]) {
            db.execute(
              'INSERT INTO revlog (id,cid,usn,ease,ivl,lastIvl,factor,time,type) VALUES (?,?,?,?,?,?,?,?,?)',
              [
                millis,
                ids[index].toInt(),
                0,
                button,
                25,
                interval,
                2500,
                500,
                1,
              ],
            );
          }
          await runtime.flushPendingWrites();
          baseline = snapshot(db);
        });

        final links = <String>[];
        Future<GraphsResponse> load(String search, int days) {
          final pending = Completer<GraphsResponse>();
          requests.add((search, days, pending));
          return pending.future;
        }

        await tester.pumpWidget(
          _app(
            () async => [
              DeckPickerDeck(id: parentId.toInt(), name: 'Retention parent'),
              DeckPickerDeck(
                id: childId.toInt(),
                name: 'Retention parent::Child',
              ),
              DeckPickerDeck(
                id: filteredId.toInt(),
                name: 'Retention filtered',
              ),
              DeckPickerDeck(id: controlId.toInt(), name: 'Retention control'),
            ],
            reportNotice: 'Local',
            onSearch: links.add,
            loadReport: load,
          ),
        );
        await tester.pump();
        final strings = AppLocalizations.of(
          tester.element(find.byType(StatisticsScreen)),
        )!;
        List<StatisticsBarChart> charts() => tester
            .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
            .where(
              (chart) =>
                  chart.title.startsWith(strings.statisticsTrueRetentionGraph),
            )
            .toList();
        Future<GraphsResponse> complete(String search, int days) async {
          expect(find.byType(CircularProgressIndicator), findsWidgets);
          expect(charts(), isEmpty);
          final (actualSearch, actualDays, response) = requests.last;
          expect(actualSearch, search.isEmpty ? '' : deckSearch(search));
          expect(actualDays, days);
          final report = await fixture.real(
            'query $actualSearch / $actualDays',
            () async {
              expect(runtime.storage!.timingTodayForNow().nextDayAt, cutoff);
              final result = await repository.loadStatisticsReport(
                search: actualSearch,
                days: actualDays,
              );
              expect(snapshot(db), baseline);
              return result;
            },
          );
          response.complete(report);
          await fixture.until(
            'six retention charts',
            () => charts().length == 6,
          );
          await fixture.settle('report loaded');
          return report;
        }

        void check(List<List<int>> counts) {
          final graphs = charts();
          expect(graphs, hasLength(6));
          expect(graphs.map((graph) => graph.title), [
            for (final period in [
              strings.statisticsPeriodToday,
              strings.statisticsPeriodYesterday,
              strings.statisticsPeriodWeek,
              strings.statisticsPeriodMonth,
              strings.statisticsPeriodYear,
              strings.statisticsPeriodAllTime,
            ])
              '${strings.statisticsTrueRetentionGraph} · $period',
          ]);
          expect(
            graphs.map(
              (graph) => graph.values.map((entry) => entry.value).toList(),
            ),
            counts,
          );
          for (final graph in graphs) {
            expect(graph.values.map((entry) => entry.key), [
              '${strings.statisticsTypeYoung} · ${strings.statisticsRetentionPassed}',
              '${strings.statisticsTypeYoung} · ${strings.statisticsRetentionFailed}',
              '${strings.statisticsTypeMature} · ${strings.statisticsRetentionPassed}',
              '${strings.statisticsTypeMature} · ${strings.statisticsRetentionFailed}',
            ]);
            expect(graph.onSearch, isNull);
            expect(graph.searchGraph, isNull);
          }
          expect(links, isEmpty);
          expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
        }

        await complete('', 31);
        check([
          [0, 1, 0, 1],
          [0, 0, 1, 0],
          [0, 1, 1, 1],
          [1, 1, 1, 1],
          [1, 1, 1, 2],
          [1, 1, 1, 2],
        ]);
        Future<GraphsResponse> selectDeck(String name, int days) async {
          await fixture.tap(
            'deck selector',
            find.byType(DropdownButtonFormField<String>).first,
          );
          await fixture.settle('deck menu');
          await fixture.tap('select $name', find.text(name).last);
          return complete(name, days);
        }

        await selectDeck('Retention parent', 31);
        check([
          [0, 1, 0, 0],
          [0, 0, 1, 0],
          [0, 1, 1, 0],
          [1, 1, 1, 0],
          [1, 1, 1, 1],
          [1, 1, 1, 1],
        ]);
        Future<GraphsResponse> range(int days) async {
          await fixture.tap(
            'range selector',
            find.byType(DropdownButtonFormField<int>),
          );
          await fixture.settle('range menu');
          await fixture.tap(
            'select $days days',
            find.text(strings.statisticsReportDaysLabel(days)).last,
          );
          return complete('Retention parent', days);
        }

        await range(7);
        check([
          [0, 1, 0, 0],
          [0, 0, 1, 0],
          [0, 1, 1, 0],
          [1, 1, 1, 0],
          [1, 1, 1, 0],
          [1, 1, 1, 0],
        ]);
        final selected = await range(365);
        check([
          [0, 1, 0, 0],
          [0, 0, 1, 0],
          [0, 1, 1, 0],
          [1, 1, 1, 0],
          [1, 1, 1, 1],
          [2, 1, 1, 1],
        ]);
        final receipts = <(String, GraphsResponse)>[
          (requests.last.$1, selected),
        ];
        final child = await selectDeck('Retention parent::Child', 365);
        check([
          [0, 0, 0, 0],
          [0, 0, 1, 0],
          [0, 0, 1, 0],
          [1, 0, 1, 0],
          [1, 0, 1, 0],
          [1, 0, 1, 0],
        ]);
        receipts.add((requests.last.$1, child));
        final filtered = await selectDeck('Retention filtered', 365);
        check([
          [0, 0, 0, 0],
          [0, 0, 0, 0],
          [0, 0, 0, 0],
          [1, 0, 0, 0],
          [1, 0, 0, 0],
          [1, 0, 0, 0],
        ]);
        receipts.add((requests.last.$1, filtered));
        final control = await selectDeck('Retention control', 365);
        check([
          [0, 0, 0, 1],
          [0, 0, 0, 0],
          [0, 0, 0, 1],
          [0, 0, 0, 1],
          [0, 0, 0, 1],
          [0, 0, 0, 1],
        ]);
        receipts.add((requests.last.$1, control));
        await tester.pumpWidget(const SizedBox());
        await fixture.settle('screen unmounted');
        await fixture.action('close collection', runtime.close);
        closed = true;
        await fixture.action('cold physical snapshot', () async {
          expect(coldSnapshot(), baseline);
        });
        await fixture.action('reopen collection', () async {
          closed = false;
          await open();
        });
        for (final (search, previous) in receipts) {
          await fixture.action('cold reopen query $search', () async {
            expect(runtime.storage!.timingTodayForNow().nextDayAt, cutoff);
            final reopened = await repository.loadStatisticsReport(
              search: search,
              days: 365,
            );
            expect(reopened.trueRetention, previous.trueRetention);
            expect(
              reopened.trueRetention.writeToBuffer(),
              previous.trueRetention.writeToBuffer(),
            );
            expect(snapshot(db), baseline);
          });
        }
        await fixture.action('final close', runtime.close);
        closed = true;
        await fixture.action('final cold snapshot', () async {
          expect(coldSnapshot(), baseline);
        });
      } finally {
        await tester.pumpWidget(const SizedBox());
        // Release only after unmounting so an abandoned UI request cannot
        // publish to a removed screen. Do not close/delete uncertain work.
        for (final (_, _, response) in requests) {
          if (!response.isCompleted) response.complete(GraphsResponse());
        }
        await fixture.settle('unmount retention fixture');
        if (created && !closed && !fixture.uncertain) {
          await fixture.action('cleanup close', runtime.close);
          closed = true;
        }
        if ((!created || closed) && !fixture.uncertain) {
          directory.deleteSync(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets('local retention preserves six periods and empty capability', (
    tester,
  ) async {
    GraphsResponse report(int amount, {bool known = true}) {
      GraphsResponse_TrueRetentionStats_TrueRetention count(int index) =>
          GraphsResponse_TrueRetentionStats_TrueRetention(
            youngPassed: amount * (index + 1),
            youngFailed: amount * (index + 2),
            maturePassed: amount * (index + 3),
            matureFailed: amount * (index + 4),
          );
      return GraphsResponse(
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(young: amount),
        ),
        trueRetention: known
            ? GraphsResponse_TrueRetentionStats(
                today: count(0),
                yesterday: count(1),
                week: count(2),
                month: count(3),
                year: count(4),
                allTime: count(5),
              )
            : null,
      );
    }

    final pending = Completer<GraphsResponse>();
    final requests = <String>[];
    final links = <String>[];
    await tester.pumpWidget(
      _app(
        () async => const [DeckPickerDeck(id: 2, name: 'Side')],
        reportNotice: 'Local',
        onSearch: links.add,
        loadReport: (search, days) async {
          requests.add(search);
          if (search.contains('tag:fail')) throw StateError('failed');
          if (search.contains('tag:absent')) return report(0, known: false);
          if (search.contains('tag:zero')) return report(0);
          if (search.isEmpty) return report(1);
          return pending.future;
        },
      ),
    );
    await tester.pumpAndSettle();
    final strings = AppLocalizations.of(
      tester.element(find.byType(StatisticsScreen)),
    )!;
    List<StatisticsBarChart> charts() => tester
        .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
        .where(
          (chart) =>
              chart.title.startsWith(strings.statisticsTrueRetentionGraph),
        )
        .toList();
    void check(int amount) {
      final graphs = charts();
      final periods = [
        strings.statisticsPeriodToday,
        strings.statisticsPeriodYesterday,
        strings.statisticsPeriodWeek,
        strings.statisticsPeriodMonth,
        strings.statisticsPeriodYear,
        strings.statisticsPeriodAllTime,
      ];
      expect(graphs.map((graph) => graph.title), [
        for (final name in periods)
          '${strings.statisticsTrueRetentionGraph} · $name',
      ]);
      for (var i = 0; i < graphs.length; i++) {
        expect(graphs[i].values.map((entry) => entry.value), [
          for (var j = 1; j <= 4; j++) amount * (i + j),
        ]);
        expect(graphs[i].searchGraph, isNull);
        expect(graphs[i].onSearch, isNull);
      }
      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
      expect(links, isEmpty);
    }

    check(1);
    final selector = find.byType(DropdownButtonFormField<String>).first;
    await tester.ensureVisible(selector);
    await tester.pumpAndSettle();
    await tester.tap(selector.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Side').last);
    await tester.pump();
    expect(charts(), isEmpty);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(requests.last, contains('deck:Side'));
    pending.complete(report(2));
    await tester.pumpAndSettle();
    check(2);
    Future<void> search(String value) async {
      final field = find.byType(TextField);
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();
      await tester.enterText(field.hitTestable(), value);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    await search('tag:zero');
    check(0);
    await search('tag:absent');
    expect(charts(), isEmpty);
    expect(
      find.text('True retention unavailable for this report'),
      findsOneWidget,
    );
    await search('tag:fail');
    expect(charts(), isEmpty);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets(
    'local ease distribution follows filters, known empty and omitted',
    (tester) async {
      GraphsResponse report(
        Map<int, int>? bins, {
        double median = 249.95,
        bool empty = false,
      }) => GraphsResponse(
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(
            young: empty ? 0 : 2,
          ),
        ),
        added: GraphsResponse_Added(added: empty ? {} : {-1: 2}),
        intervals: GraphsResponse_Intervals(intervals: empty ? {} : {21: 2}),
        futureDue: GraphsResponse_FutureDue(futureDue: empty ? {} : {1: 2}),
        eases: bins == null
            ? null
            : GraphsResponse_Eases(eases: bins, average: median),
      );
      final pending = Completer<GraphsResponse>();
      final requests = <String>[];
      final links = <String>[];
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          onSearch: links.add,
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('failed');
            if (search.contains('tag:absent')) return report(null);
            if (search.contains('tag:empty')) {
              return report({}, median: 0, empty: true);
            }
            if (search.contains('tag:nomature')) return report({}, median: 0);
            if (search.isEmpty) return report({250: 1, 249: 1});
            return pending.future;
          },
        ),
      );
      await tester.pumpAndSettle();
      Finder chart(String title) => find.byWidgetPredicate(
        (widget) => widget is StatisticsBarChart && widget.title == title,
      );
      final ease = chart('Ease distribution');
      void expectBins(List<(String, num)> bins, String median) {
        final graph = tester.widget<StatisticsBarChart>(ease);
        expect(graph.values.map((entry) => (entry.key, entry.value)), bins);
        expect(graph.searchGraph, isNull);
        expect(graph.onSearch, isNull);
        expect(find.text(median), findsOneWidget);
        expect(chart('Cards added'), findsOneWidget);
        expect(chart('Intervals'), findsOneWidget);
        expect(chart('Future due'), findsOneWidget);
        expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
        expect(links, isEmpty);
      }

      expectBins([('249', 1), ('250', 1)], '249.95%');
      final selector = find.byType(DropdownButtonFormField<String>).first;
      await tester.ensureVisible(selector);
      await tester.pumpAndSettle();
      await tester.tap(selector.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(ease, findsNothing);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      pending.complete(report({300: 2}, median: 300));
      await tester.pumpAndSettle();
      expectBins([('300', 2)], '300.00%');

      Future<void> search(String term) async {
        final input = find.byType(TextField);
        await tester.ensureVisible(input);
        await tester.pumpAndSettle();
        await tester.enterText(input.hitTestable(), term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      await search('tag:nomature');
      expect(ease, findsNothing);
      expect(find.text('No eligible SM-2 review cards'), findsOneWidget);
      expect(find.text('0.00%'), findsOneWidget);
      expect(chart('Intervals'), findsOneWidget);
      await search('tag:empty');
      expect(ease, findsNothing);
      expect(find.text('No eligible SM-2 review cards'), findsOneWidget);
      expect(find.text('0.00%'), findsOneWidget);
      await search('tag:absent');
      expect(ease, findsNothing);
      expect(
        find.text('Ease distribution unavailable for these cards'),
        findsOneWidget,
      );
      expect(find.text('Median ease'), findsNothing);
      expect(chart('Cards added'), findsOneWidget);
      expect(chart('Intervals'), findsOneWidget);
      await search('tag:fail');
      expect(ease, findsNothing);
      expect(
        find.text('Ease distribution unavailable for these cards'),
        findsNothing,
      );
      expect(find.text('Try again'), findsOneWidget);
      expect(links, isEmpty);
    },
  );

  testWidgets(
    'local answer charts show all periods and follow the active filter',
    (tester) async {
      GraphsResponse report({
        bool known = true,
        bool hoursKnown = true,
        int total = 2,
        bool emptyCollection = false,
      }) {
        // Distinct positive counts expose any swapped or duplicated period.
        // Known-zero data must still display all periods as zero.
        int countFor(int period) => total == 0 ? 0 : total + period;
        List<GraphsResponse_Hours_Hour> hours(int period) => [
          for (var i = 0; i < 24; i++)
            GraphsResponse_Hours_Hour(
              total: i == 23 ? countFor(period) : 0,
              correct: i == 23 && countFor(period) > 0
                  ? countFor(period) - 1
                  : 0,
            ),
        ];
        GraphsResponse_Buttons_ButtonCounts buttons(int period) =>
            GraphsResponse_Buttons_ButtonCounts(
              learning: [0, 0, countFor(period), 0],
              young: [0, 0, 0, 0],
              mature: [0, 0, 0, 0],
            );
        return GraphsResponse(
          cardCounts: GraphsResponse_CardCounts(
            includingInactive: GraphsResponse_CardCounts_Counts(
              newCards: emptyCollection ? 0 : 1,
            ),
          ),
          added: GraphsResponse_Added(added: emptyCollection ? {} : {-1: 1}),
          intervals: GraphsResponse_Intervals(
            intervals: emptyCollection ? {} : {21: 1},
          ),
          futureDue: GraphsResponse_FutureDue(
            futureDue: emptyCollection ? {} : {1: 1},
          ),
          hours: known && hoursKnown
              ? GraphsResponse_Hours(
                  oneMonth: hours(0),
                  threeMonths: hours(1),
                  oneYear: hours(2),
                  allTime: hours(3),
                )
              : null,
          buttons: known
              ? GraphsResponse_Buttons(
                  oneMonth: buttons(0),
                  threeMonths: buttons(1),
                  oneYear: buttons(2),
                  allTime: buttons(3),
                )
              : null,
        );
      }

      final requests = <String>[];
      final links = <String>[];
      final pending = Completer<GraphsResponse>();
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          onSearch: links.add,
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('failed');
            if (search.contains('tag:absent')) return report(known: false);
            if (search.contains('tag:hoursmissingempty')) {
              return report(hoursKnown: false, total: 0, emptyCollection: true);
            }
            if (search.contains('tag:hoursmissing')) {
              return report(hoursKnown: false);
            }
            if (search.contains('tag:zero')) return report(total: 0);
            if (search.isEmpty) return report();
            return pending.future;
          },
        ),
      );
      await tester.pumpAndSettle();
      List<StatisticsBarChart> charts(String prefix) => tester
          .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
          .where((chart) => chart.title.startsWith(prefix))
          .toList();
      void expectCharts(int total) {
        final hours = charts('Answers by hour');
        final buttons = charts('Answer buttons');
        expect(hours, hasLength(8));
        expect(buttons, hasLength(4));
        const periods = ['Month', '3 months', 'Year', 'All time'];
        expect(hours.map((chart) => chart.title), [
          for (final period in periods) ...[
            'Answers by hour · $period · Total',
            'Answers by hour · $period · Correct',
          ],
        ]);
        expect(buttons.map((chart) => chart.title), [
          for (final period in periods) 'Answer buttons · $period',
        ]);
        for (var i = 0; i < hours.length; i++) {
          final period = i ~/ 2;
          final count = total == 0 ? 0 : total + period;
          final expected = i.isEven
              ? count
              : count > 0
              ? count - 1
              : 0;
          expect(hours[i].values.map((entry) => entry.key), [
            for (var hour = 0; hour < 24; hour++) '$hour',
          ]);
          expect(hours[i].values.map((entry) => entry.value), [
            for (var hour = 0; hour < 24; hour++) hour == 23 ? expected : 0,
          ]);
        }
        for (var period = 0; period < buttons.length; period++) {
          final count = total == 0 ? 0 : total + period;
          final chart = buttons[period];
          expect(chart.values.map((entry) => entry.key), [
            for (final name in ['Learning', 'Young', 'Mature'])
              for (var button = 1; button <= 4; button++) '$name-$button',
          ]);
          expect(chart.values.map((entry) => entry.value), [
            0,
            0,
            count,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
            0,
          ]);
        }
        for (final chart in [...hours, ...buttons]) {
          expect(chart.searchGraph, isNull);
          expect(chart.onSearch, isNull);
        }
        expect(charts('Cards added'), hasLength(1));
        expect(charts('Intervals'), hasLength(1));
        expect(charts('Future due'), hasLength(1));
        expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
        expect(links, isEmpty);
      }

      expectCharts(2);
      final selector = find.byType(DropdownButtonFormField<String>).first;
      await tester.ensureVisible(selector);
      await tester.pumpAndSettle();
      await tester.tap(selector.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(charts('Answers by hour'), isEmpty);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      pending.complete(report(total: 4));
      await tester.pumpAndSettle();
      expectCharts(4);
      Future<void> search(String term) async {
        final field = find.byType(TextField);
        await tester.ensureVisible(field);
        await tester.pumpAndSettle();
        await tester.enterText(field.hitTestable(), term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      const unavailable = 'Hourly answers unavailable for this history';
      await search('tag:zero');
      expectCharts(0);
      expect(find.text(unavailable), findsNothing);

      await search('tag:hoursmissing');
      expect(charts('Answers by hour'), isEmpty);
      expect(find.text('Answers by hour'), findsOneWidget);
      expect(find.text(unavailable), findsOneWidget);
      final availableButtons = charts('Answer buttons');
      expect(availableButtons, hasLength(4));
      for (var period = 0; period < 4; period++) {
        expect(availableButtons[period].values.map((entry) => entry.value), [
          0,
          0,
          2 + period,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
          0,
        ]);
      }
      expect(find.text('Answers today'), findsOneWidget);
      expect(charts('Cards added'), hasLength(1));
      expect(charts('Intervals'), hasLength(1));
      expect(charts('Future due'), hasLength(1));

      // Even with no matching cards and no rated button count, explicitly
      // unavailable Hours must not take the generic empty-report path.
      await search('tag:hoursmissingempty');
      expect(find.text(unavailable), findsOneWidget);
      expect(charts('Answers by hour'), isEmpty);
      expect(charts('Answer buttons'), hasLength(4));
      for (final chart in charts('Answer buttons')) {
        expect(chart.values.map((entry) => entry.value), List.filled(12, 0));
      }
      expect(find.text('Answers today'), findsOneWidget);
      expect(find.text('Future due'), findsOneWidget);

      await search('tag:absent');
      expect(charts('Answers by hour'), isEmpty);
      expect(charts('Answer buttons'), isEmpty);
      expect(find.text(unavailable), findsNothing);
      await search('tag:fail');
      expect(charts('Answers by hour'), isEmpty);
      expect(find.text('Try again'), findsOneWidget);
    },
  );

  testWidgets(
    'local future due shows daily load, toggles backlog and follows filters',
    (tester) async {
      GraphsResponse report(
        Map<int, int>? bins, {
        int dailyLoad = 3,
        bool otherGraphs = false,
        bool emptyCollection = false,
      }) => GraphsResponse(
        futureDue: bins == null
            ? null
            : GraphsResponse_FutureDue(
                futureDue: bins,
                dailyLoad: dailyLoad,
                haveBacklog: bins.keys.any((day) => day < 0),
              ),
        added: otherGraphs ? GraphsResponse_Added(added: {-1: 2}) : null,
        intervals: otherGraphs
            ? GraphsResponse_Intervals(intervals: {21: 1})
            : null,
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(
            newCards: emptyCollection ? 0 : 3,
          ),
        ),
        reviews: emptyCollection
            ? null
            : GraphsResponse_ReviewCountsAndTimes(
                count: {
                  0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 1),
                },
              ),
      );
      final requests = <String>[];
      final searchLinks = <String>[];
      final filter = Completer<GraphsResponse>();
      var saves = 0;
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          // Deliberate trap: local-only toggle must not save Core preferences.
          saveGraphPreferences: (_) async {
            saves++;
          },
          onSearch: searchLinks.add,
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('report failed');
            if (search.contains('tag:none')) return report({}, dailyLoad: 0);
            if (search.contains('tag:absent')) {
              return report(null, otherGraphs: true);
            }
            if (search.contains('tag:emptycollection')) {
              return report({}, dailyLoad: 0, emptyCollection: true);
            }
            if (search.contains('tag:backlogonly')) return report({-2: 4});
            if (search.isEmpty) {
              return report({2: 1, -2: 4, 0: 3}, otherGraphs: true);
            }
            return filter.future;
          },
        ),
      );
      await tester.pumpAndSettle();

      final future = find.byWidgetPredicate(
        (widget) =>
            widget is StatisticsBarChart && widget.title == 'Future due',
      );
      final added = find.byWidgetPredicate(
        (widget) =>
            widget is StatisticsBarChart && widget.title == 'Cards added',
      );
      final intervals = find.byWidgetPredicate(
        (widget) => widget is StatisticsBarChart && widget.title == 'Intervals',
      );
      final toggle = find.widgetWithText(
        SwitchListTile,
        'Show future review backlog',
      );
      String? trailing(String label) =>
          (tester
                      .widget<ListTile>(find.widgetWithText(ListTile, label))
                      .trailing
                  as Text)
              .data;

      void expectBuckets(
        List<(String, num)> expected,
        String load,
        String backlog,
      ) {
        final chart = tester.widget<StatisticsBarChart>(future);
        expect(chart.values.map((entry) => (entry.key, entry.value)), expected);
        expect(chart.searchGraph, isNull);
        expect(chart.onSearch, isNull);
        expect(trailing('Daily load'), load);
        expect(trailing('Backlog'), backlog);
        expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
        expect(searchLinks, isEmpty);
        expect(saves, 0);
      }

      Future<Finder> reveal(Finder target) async {
        await tester.ensureVisible(target);
        // The scroll position changes before the new render geometry is laid
        // out. Wait for that frame and verify the genuine pointer target.
        await tester.pumpAndSettle();
        final visible = target.hitTestable();
        expect(visible, findsOneWidget);
        return visible;
      }

      Future<void> switchBacklog() async {
        await tester.tap(await reveal(toggle));
        await tester.pumpAndSettle();
      }

      expectBuckets([('-2', 4), ('0', 3), ('2', 1)], '3', 'true');
      expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
      expect(added, findsOneWidget);
      expect(intervals, findsOneWidget);
      final requestCount = requests.length;
      await switchBacklog();
      expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
      expectBuckets([('0', 3), ('2', 1)], '3', 'true');
      expect(added, findsOneWidget);
      expect(intervals, findsOneWidget);
      expect(requests, hasLength(requestCount));

      final deckPicker = find.byType(DropdownButtonFormField<String>).first;
      await tester.tap(await reveal(deckPicker));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(future, findsNothing);
      expect(toggle, findsNothing);
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      filter.complete(report({-1: 1, 0: 2}, dailyLoad: 2));
      await tester.pumpAndSettle();
      expectBuckets([('0', 2)], '2', 'true');

      Future<void> search(String term) async {
        final input = await reveal(find.byType(TextField));
        await tester.enterText(input, term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      await search('tag:backlogonly');
      expect(future, findsNothing);
      expect(find.text('Future due'), findsOneWidget);
      expect(find.text('No matching cards.'), findsNothing);
      await switchBacklog();
      expectBuckets([('-2', 4)], '3', 'true');

      await search('tag:none');
      expect(future, findsNothing);
      expect(find.text('Future due'), findsOneWidget);
      expect(find.text('No matching cards.'), findsOneWidget);
      expect(trailing('Daily load'), '0');
      expect(trailing('Backlog'), 'false');

      await search('tag:emptycollection');
      expect(future, findsNothing);
      expect(find.text('Future due'), findsOneWidget);
      expect(find.text('No matching cards.'), findsOneWidget);

      await search('tag:absent');
      expect(future, findsNothing);
      expect(find.text('Future due'), findsNothing);
      expect(toggle, findsNothing);
      expect(find.text('Daily load'), findsNothing);
      expect(added, findsOneWidget);
      expect(intervals, findsOneWidget);

      await search('tag:fail');
      expect(future, findsNothing);
      expect(toggle, findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
      expect(saves, 0);
      expect(searchLinks, isEmpty);
    },
  );

  testWidgets(
    'local added chart keeps signed sorted buckets and follows filters',
    (tester) async {
      GraphsResponse report(
        Map<int, int>? bins, {
        bool withIntervals = false,
      }) => GraphsResponse(
        added: bins == null ? null : GraphsResponse_Added(added: bins),
        intervals: withIntervals
            ? GraphsResponse_Intervals(intervals: {21: 2})
            : null,
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(newCards: 3),
        ),
        reviews: GraphsResponse_ReviewCountsAndTimes(
          count: {0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 1)},
        ),
        // Future due is omitted in this Added-specific fixture.
      );

      final requests = <String>[];
      final filter = Completer<GraphsResponse>();
      final searchLinks = <String>[];
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('report failed');
            if (search.contains('tag:none')) return report({});
            if (search.contains('tag:absent')) {
              return report(null, withIntervals: true);
            }
            if (search.isEmpty) {
              return report({2: 1, 0: 3, -40: 1, -1: 2}, withIntervals: true);
            }
            return filter.future;
          },
          onSearch: searchLinks.add,
        ),
      );
      await tester.pumpAndSettle();

      final added = find.byWidgetPredicate(
        (widget) =>
            widget is StatisticsBarChart && widget.title == 'Cards added',
      );
      final intervals = find.byWidgetPredicate(
        (widget) => widget is StatisticsBarChart && widget.title == 'Intervals',
      );
      void expectBuckets(List<(String, num)> expected) {
        final chart = tester.widget<StatisticsBarChart>(added);
        expect(chart.values.map((entry) => (entry.key, entry.value)), expected);
        expect(chart.searchGraph, isNull);
        expect(chart.onSearch, isNull);
        expect(find.text('Future due'), findsNothing);
        expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
        expect(searchLinks, isEmpty);
      }

      expectBuckets([('-40', 1), ('-1', 2), ('0', 3), ('2', 1)]);
      expect(
        tester.widget<StatisticsBarChart>(intervals).values.single.key,
        '21',
      );

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(added, findsNothing, reason: 'do not show stale added buckets');
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      filter.complete(report({0: 1, -1: 2}));
      await tester.pumpAndSettle();
      expectBuckets([('-1', 2), ('0', 1)]);
      expect(intervals, findsNothing);

      Future<void> search(String term) async {
        await tester.enterText(find.byType(TextField), term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      await search('tag:none');
      expect(added, findsNothing);
      expect(find.text('Cards added'), findsOneWidget);
      expect(find.text('No matching cards.'), findsOneWidget);
      expect(find.text('Future due'), findsNothing);
      expect(searchLinks, isEmpty);

      await search('tag:absent');
      expect(added, findsNothing);
      expect(find.text('Cards added'), findsNothing);
      expect(intervals, findsOneWidget);
      expect(find.text('No matching cards.'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await search('tag:fail');
      expect(added, findsNothing);
      expect(find.text('Cards added'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
      expect(searchLinks, isEmpty);
    },
  );

  testWidgets(
    'local interval chart keeps real zero buckets and follows filters',
    (tester) async {
      GraphsResponse report(
        Map<int, int> bins, {
        bool hasHistory = false,
      }) => GraphsResponse(
        intervals: GraphsResponse_Intervals(intervals: bins),
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(
            young: bins.length,
            newCards: 1,
          ),
        ),
        reviews: hasHistory
            ? GraphsResponse_ReviewCountsAndTimes(
                count: {
                  0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 1),
                },
              )
            : null,
        // Omitted Added and Future due stay absent in this interval fixture.
      );

      GraphsResponse reportWithoutIntervals() => GraphsResponse(
        cardCounts: GraphsResponse_CardCounts(
          includingInactive: GraphsResponse_CardCounts_Counts(newCards: 1),
        ),
        reviews: GraphsResponse_ReviewCountsAndTimes(
          count: {0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 1)},
        ),
      );

      final requests = <String>[];
      final filter = Completer<GraphsResponse>();
      final searchLinks = <String>[];
      await tester.pumpWidget(
        _app(
          () async => const [DeckPickerDeck(id: 2, name: 'Side')],
          reportNotice: 'Local',
          loadReport: (search, days) async {
            requests.add(search);
            if (search.contains('tag:fail')) throw StateError('report failed');
            if (search.contains('tag:none')) {
              return report({}, hasHistory: true);
            }
            if (search.contains('tag:absent')) return reportWithoutIntervals();
            if (search.isEmpty) return report({21: 2, 0: 1, 1: 3});
            return filter.future;
          },
          // Cards may link to search; local interval bars intentionally do not.
          onSearch: searchLinks.add,
        ),
      );
      await tester.pumpAndSettle();

      final intervals = find.byWidgetPredicate(
        (widget) => widget is StatisticsBarChart && widget.title == 'Intervals',
      );
      void expectBuckets(List<(String, num)> expected) {
        final chart = tester.widget<StatisticsBarChart>(intervals);
        expect(chart.values.map((entry) => (entry.key, entry.value)), expected);
        expect(chart.searchGraph, isNull);
        expect(chart.onSearch, isNull);
        expect(find.text('Cards added'), findsNothing);
        expect(find.text('Future due'), findsNothing);
      }

      expect(find.text('Local'), findsOneWidget);
      expectBuckets([('0', 1), ('1', 3), ('21', 2)]);
      expect(searchLinks, isEmpty);
      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);

      await tester.tap(find.byType(DropdownButtonFormField<String>).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Side').last);
      await tester.pump();
      expect(
        intervals,
        findsNothing,
        reason: 'do not show stale interval bins',
      );
      expect(find.byType(CircularProgressIndicator), findsWidgets);
      expect(requests.last, contains('deck:Side'));
      filter.complete(report({21: 1}));
      await tester.pumpAndSettle();
      expectBuckets([('21', 1)]);

      Future<void> search(String term) async {
        await tester.enterText(find.byType(TextField), term);
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
      }

      await search('tag:none');
      expect(intervals, findsNothing);
      expect(find.text('Intervals'), findsOneWidget);
      expect(find.text('No matching cards.'), findsOneWidget);
      expect(find.text('No reviews in this period.'), findsNothing);
      expect(find.text('Cards added'), findsNothing);
      expect(find.text('Future due'), findsNothing);
      expect(find.byIcon(Icons.picture_as_pdf_outlined), findsNothing);
      expect(searchLinks, isEmpty);

      await search('tag:absent');
      expect(intervals, findsNothing);
      expect(find.text('Intervals'), findsNothing);
      expect(find.text('No matching cards.'), findsNothing);
      expect(find.text('No reviews in this period.'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Try again'), findsNothing);

      await search('tag:fail');
      expect(intervals, findsNothing);
      expect(find.text('Intervals'), findsNothing);
      expect(find.text('No matching cards.'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
    },
  );

  for (final count in [0, 1]) {
    testWidgets('local empty report with $count cards', (tester) async {
      await tester.pumpWidget(
        _app(
          () async => const [],
          reportNotice: 'Local',
          loadReport: (_, _) async => GraphsResponse(
            cardCounts: GraphsResponse_CardCounts(
              includingInactive: GraphsResponse_CardCounts_Counts(
                newCards: count,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          count == 0 ? 'No matching cards.' : 'No reviews in this period.',
        ),
        findsOneWidget,
      );
    });
  }
  testWidgets('review calendar uses the saved first weekday and daily counts', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatisticsReviewCalendar(
            title: 'Review calendar',
            dayCounts: {-2: 2, -1: 0, 0: 3},
            firstDayOfWeek: GraphPreferences_Weekday.MONDAY,
            weekdayLabels: const [
              'Sun',
              'Mon',
              'Tue',
              'Wed',
              'Thu',
              'Fri',
              'Sat',
            ],
          ),
        ),
      ),
    );

    expect(find.text('Review calendar'), findsOneWidget);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Tue'), findsOneWidget);
    expect(find.text('Wed'), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
  });

  testWidgets('review calendar applies Core rollover before labeling today', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatisticsReviewCalendar(
            title: 'Review calendar',
            dayCounts: const {0: 3},
            firstDayOfWeek: GraphPreferences_Weekday.MONDAY,
            weekdayLabels: const [
              'Sun',
              'Mon',
              'Tue',
              'Wed',
              'Thu',
              'Fri',
              'Sat',
            ],
            rolloverHour: 4,
            now: DateTime(2026, 12, 8, 2),
          ),
        ),
      ),
    );

    expect(find.byTooltip('2026-12-7: 3'), findsOneWidget);
    expect(find.byTooltip('2026-12-8: 3'), findsNothing);
  });

  testWidgets(
    'review calendar includes today when Core has no recent reviews',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StatisticsReviewCalendar(
              title: 'Review calendar',
              dayCounts: {-2: 2},
              firstDayOfWeek: GraphPreferences_Weekday.MONDAY,
              weekdayLabels: const [
                'Sun',
                'Mon',
                'Tue',
                'Wed',
                'Thu',
                'Fri',
                'Sat',
              ],
            ),
          ),
        ),
      );

      final today = DateUtils.dateOnly(DateTime.now());
      expect(
        find.byTooltip('${today.year}-${today.month}-${today.day}: 0'),
        findsOneWidget,
      );
    },
  );

  testWidgets('shows loading then active collection deck and due totals', (
    tester,
  ) async {
    final result = Completer<List<DeckPickerDeck>>();
    await tester.pumpWidget(_app(() => result.future));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    result.complete([
      const DeckPickerDeck(
        id: 1,
        name: 'Languages',
        newCount: 4,
        learningCount: 2,
        reviewCount: 7,
        children: [DeckPickerDeck(id: 2, name: 'Languages::Spanish')],
      ),
      const DeckPickerDeck(id: 3, name: 'Science', newCount: 3),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text('Decks'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('7'), findsNWidgets(2));
    expect(find.text('Learning'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
  });

  testWidgets('offers retry after loading failure', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(() async {
        calls++;
        if (calls == 1) throw StateError('collection read failed');
        return const [DeckPickerDeck(id: 1, name: 'Default', newCount: 1)];
      }),
    );
    await tester.pumpAndSettle();

    expect(find.text('Decks could not be loaded'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(calls, 2);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('1'), findsNWidgets(2));
  });

  testWidgets('reports zero totals for an empty collection', (tester) async {
    await tester.pumpWidget(_app(() async => const []));
    await tester.pumpAndSettle();

    expect(find.text('Decks'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('Learning'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4));
  });

  testWidgets('refresh icon exposes an explicit semantic label', (
    tester,
  ) async {
    await tester.pumpWidget(_app(() async => const []));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(find.byTooltip('Refresh decks')).label,
      'Refresh decks',
    );
  });

  testWidgets(
    'Statistics PDF actions stay named at large text on narrow and wide screens',
    (tester) async {
      tester.view.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in [const Size(320, 780), const Size(1200, 900)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        final host = _FakeStatisticsPrintHost();
        await tester.pumpWidget(
          _app(
            () async => const [],
            loadReport: (_, _) async => GraphsResponse(),
            loadGraphPreferences: () async => GraphPreferences(),
            saveGraphPreferences: (_) async {},
            printHost: host,
          ),
        );
        await tester.pumpAndSettle();

        final export = find.byTooltip('Export statistics PDF');
        final print = find.byTooltip('Print statistics as PDF');
        expect(export, findsOneWidget);
        expect(print, findsOneWidget);
        expect(tester.getSemantics(export).label, 'Export statistics PDF');
        expect(tester.getSemantics(print).label, 'Print statistics as PDF');
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets('Statistics PDF export is reachable with keyboard traversal', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final delivery = _FakeStatisticsExportDelivery();
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(),
        exportDelivery: delivery,
      ),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(TextExportReadyDialog), findsOneWidget);
  });

  testWidgets(
    'local daily review time chart keeps exact units and unavailable separate on narrow large text',
    (tester) async {
      final strings = AppLocalizationsEn();
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      tester.view.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
      GraphsResponse_ReviewCountsAndTimes_Reviews values({
        int learn = 0,
        int mature = 0,
      }) => GraphsResponse_ReviewCountsAndTimes_Reviews(
        learn: learn,
        mature: mature,
      );
      final recorded = GraphsResponse(
        reviews: GraphsResponse_ReviewCountsAndTimes(
          count: {
            0: values(learn: 1),
            -1: values(mature: 2),
            -2: values(learn: 1),
            -3: values(learn: 1),
          },
          time: {
            0: values(learn: 125),
            -1: values(mature: 60999),
            -3: values(),
          },
        ),
      );
      var pending = Completer<GraphsResponse>();
      Future<void> mountAndComplete(
        GraphsResponse? result, {
        bool fail = false,
      }) async {
        pending = Completer<GraphsResponse>();
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          _app(
            () async => const [],
            reportNotice: 'Local',
            loadReport: (_, _) => pending.future,
          ),
        );
        expect(find.byType(LocalStatisticsDailyReviews), findsNothing);
        if (fail) {
          pending.completeError(StateError('Fixture report failure'));
        } else {
          pending.complete(result!);
        }
        await tester.pumpAndSettle();
      }

      await mountAndComplete(recorded);
      final chart = find.byType(LocalStatisticsDailyReviews);
      expect(chart, findsOneWidget);
      expect(
        find.byTooltip('${strings.statisticsToday}: 125 ms'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: chart,
          matching: find.text('${strings.statisticsReviewTimeGraph}: 125 ms'),
        ),
        findsNWidgets(2),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('local-review-kind-learning')),
          matching: find.text('${strings.statisticsReviewTimeGraph}: 125 ms'),
        ),
        findsOneWidget,
      );
      final older = find.byKey(const ValueKey('local-review-day--1'));
      await tester.ensureVisible(older);
      await tester.pumpAndSettle();
      expect(older.hitTestable(), findsOneWidget);
      await tester.tap(older);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: chart,
          matching: find.text(
            '${strings.statisticsReviewTimeGraph}: 1 min 0.999 s',
          ),
        ),
        findsNWidgets(2),
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('local-review-kind-mature')),
          matching: find.text(
            '${strings.statisticsReviewTimeGraph}: 1 min 0.999 s',
          ),
        ),
        findsOneWidget,
      );
      final absent = find.byKey(const ValueKey('local-review-day--2'));
      await tester.ensureVisible(absent);
      await tester.pumpAndSettle();
      expect(absent.hitTestable(), findsOneWidget);
      await tester.tap(absent);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: chart,
          matching: find.text('${strings.statisticsReviewTimeGraph}: —'),
        ),
        findsNWidgets(6),
      );
      // The same actual chart shows a real recorded zero separately from a
      // missing time bucket, even when the review count is positive.
      final knownZero = find.byKey(const ValueKey('local-review-day--3'));
      final horizontal = find.descendant(
        of: chart,
        matching: find.byType(Scrollable),
      );
      expect(horizontal, findsOneWidget);
      if (knownZero.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          knownZero,
          100,
          scrollable: horizontal,
          maxScrolls: 5,
        );
      }
      await tester.ensureVisible(knownZero);
      await tester.pumpAndSettle();
      expect(knownZero.hitTestable(), findsOneWidget);
      await tester.tap(knownZero);
      await tester.pumpAndSettle();
      expect(
        find.byTooltip('${strings.statisticsDaysAgo(3)}: 0 ms'),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: chart,
          matching: find.text('${strings.statisticsReviewTimeGraph}: 0 ms'),
        ),
        findsNWidgets(6),
      );
      expect(
        find.descendant(
          of: chart,
          matching: find.text('${strings.statisticsReviewCountsGraph}: 1'),
        ),
        findsNWidgets(2),
      );
      expect(tester.takeException(), isNull);

      await mountAndComplete(
        GraphsResponse(reviews: GraphsResponse_ReviewCountsAndTimes()),
      );
      expect(
        find.descendant(of: chart, matching: find.text(strings.localNoReviews)),
        findsOneWidget,
      );
      await mountAndComplete(GraphsResponse());
      expect(chart, findsNothing);
      final unsupported = find.byKey(
        const ValueKey('local-daily-review-activity-unavailable'),
      );
      expect(
        find.descendant(
          of: unsupported,
          matching: find.text(strings.statisticsReportUnavailable),
        ),
        findsOneWidget,
      );
      await mountAndComplete(null, fail: true);
      expect(chart, findsNothing);
      expect(unsupported, findsNothing);
      expect(find.text(strings.statisticsReportFailed), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'daily review activity lazily scrolls to the exact oldest finite day',
    (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final report = GraphsResponse_ReviewCountsAndTimes(
        count: {
          for (var offset = -366; offset <= 0; offset++)
            offset: GraphsResponse_ReviewCountsAndTimes_Reviews(learn: 1),
        },
        time: {
          for (var offset = -366; offset <= 0; offset++)
            offset: GraphsResponse_ReviewCountsAndTimes_Reviews(
              learn: -offset + 125,
            ),
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: LocalStatisticsDailyReviews(
                days: localReviewDays(report),
                timeTitle: 'Daily time',
                countTitle: 'Daily counts',
                kindLabels: {
                  for (final kind in LocalReviewKind.values) kind: kind.name,
                },
                dayLabel: (offset) => 'Day $offset',
                emptyLabel: 'No reviews',
                unavailableLabel: 'Unavailable',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final chart = find.byType(LocalStatisticsDailyReviews);
      final old = find.byKey(const ValueKey('local-review-day--366'));
      expect(find.byTooltip('Day 0: 125 ms'), findsOneWidget);
      expect(old, findsNothing);
      final scroll = find.descendant(
        of: chart,
        matching: find.byType(Scrollable),
      );
      expect(scroll, findsOneWidget);
      await tester.scrollUntilVisible(
        old,
        320,
        scrollable: scroll,
        maxScrolls: 100,
      );
      await tester.pumpAndSettle();
      expect(old.hitTestable(), findsOneWidget);
      await tester.tap(old);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Day -366: 491 ms'), findsOneWidget);
      expect(
        find.descendant(of: chart, matching: find.text('Daily time: 491 ms')),
        findsNWidgets(2),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('loads and displays Core graph and review data', (tester) async {
    final report = Completer<GraphsResponse>();
    await tester.pumpWidget(
      _app(() async => const [], loadReport: (_, _) => report.future),
    );
    expect(find.byType(CircularProgressIndicator), findsNWidgets(2));
    report.complete(
      GraphsResponse(
        today: GraphsResponse_Today(answerCount: 5, correctCount: 4),
        cardCounts: GraphsResponse_CardCounts(
          excludingInactive: GraphsResponse_CardCounts_Counts(
            newCards: 3,
            mature: 9,
          ),
        ),
        added: GraphsResponse_Added(added: {-1: 3, 0: 2}),
        intervals: GraphsResponse_Intervals(intervals: {1: 4}),
        futureDue: GraphsResponse_FutureDue(futureDue: {-1: 2, 0: 3}),
        reviews: GraphsResponse_ReviewCountsAndTimes(
          count: {
            0: GraphsResponse_ReviewCountsAndTimes_Reviews(young: 4),
            -1: GraphsResponse_ReviewCountsAndTimes_Reviews(mature: 2),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Review report'), findsOneWidget);
    expect(find.byType(LocalStatisticsDailyReviews), findsNothing);
    expect(find.text('Answers today'), findsOneWidget);
    expect(find.text('5'), findsOneWidget);
    expect(find.text('80%'), findsOneWidget);
    final matureLabel = AppLocalizations.of(
      tester.element(find.byType(StatisticsScreen)),
    )!.statisticsMatureCards;
    final matureCountRow = find.ancestor(
      of: find.text(matureLabel),
      matching: find.byType(ListTile),
    );
    expect(
      find.descendant(of: matureCountRow, matching: find.text('9')),
      findsOneWidget,
    );
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Yesterday'), findsWidgets);
    expect(find.text('Cards added'), findsOneWidget);
    expect(find.text('Reviews per day'), findsOneWidget);
    expect(find.text('Intervals'), findsOneWidget);
    final addedChart = tester
        .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
        .firstWhere((chart) => chart.title == 'Cards added');
    expect(addedChart.values.map((entry) => (entry.key, entry.value)), [
      ('-1', 3),
      ('0', 2),
    ]);
    final futureDueChart = tester
        .widgetList<StatisticsBarChart>(find.byType(StatisticsBarChart))
        .firstWhere((chart) => chart.title == 'Future due');
    expect(futureDueChart.values.map((entry) => (entry.key, entry.value)), [
      ('0', 3),
    ]);
  });

  testWidgets('buried and suspended counts use Core inactive counts', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(
          cardCounts: GraphsResponse_CardCounts(
            includingInactive: GraphsResponse_CardCounts_Counts(
              buried: 0,
              suspended: 0,
            ),
            excludingInactive: GraphsResponse_CardCounts_Counts(
              buried: 11,
              suspended: 12,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Buried cards'),
        matching: find.text('11'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Suspended cards'),
        matching: find.text('12'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('card count summaries open a matching Card Browser search', (
    tester,
  ) async {
    String? search;
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(),
        onSearch: (value) => search = value,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('New cards').first);
    expect(search, '"is:new" AND -("is:buried" OR "is:suspended")');
    await tester.enterText(find.byType(TextField), 'tag:x OR tag:y');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'tag:unsent');
    await tester.ensureVisible(find.text('New cards').first);
    await tester.tap(find.text('New cards').first);
    expect(search, startsWith('(tag:x OR tag:y) "is:new"'));
  });

  testWidgets('forwards selected deck, search, and day range to Core Graphs', (
    tester,
  ) async {
    final requests = <(String, int)>[];
    await tester.pumpWidget(
      _app(
        () async => const [
          DeckPickerDeck(
            id: 1,
            name: 'Languages',
            children: [DeckPickerDeck(id: 2, name: 'Languages * "Spanish"')],
          ),
        ],
        loadReport: (search, days) async {
          requests.add((search, days));
          return GraphsResponse();
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(requests.first, ('', 31));

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Languages * "Spanish"').last);
    await tester.pumpAndSettle();
    expect(requests.last, (r'"deck:Languages \* \"Spanish\""', 31));

    await tester.enterText(find.byType(TextField), 'is:due');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(requests.last, (r'"deck:Languages \* \"Spanish\"" is:due', 31));

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Last 7 days').last);
    await tester.pumpAndSettle();
    expect(requests.last, (r'"deck:Languages \* \"Spanish\"" is:due', 7));
    await tester.enterText(find.byType(TextField), 'tag:x OR tag:y');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(requests.last.$1, endsWith(' (tag:x OR tag:y)'));
  });

  testWidgets('keeps the Core report visible when deck loading fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        () async => throw StateError('deck load failed'),
        loadReport: (_, _) async =>
            GraphsResponse(today: GraphsResponse_Today(answerCount: 8)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Answers today'), findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Answers today'),
        matching: find.text('8'),
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Decks could not be loaded'),
      250,
      scrollable: find
          .descendant(
            of: find.byType(StatisticsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Decks could not be loaded'), findsOneWidget);
  });

  testWidgets('retries a failed Core graph request', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async {
          calls++;
          if (calls == 1) throw StateError('Core unavailable');
          return GraphsResponse(today: GraphsResponse_Today(answerCount: 2));
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Statistics report could not be loaded.'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    final answersToday = find.widgetWithText(ListTile, 'Answers today');
    expect(answersToday, findsOneWidget);
    expect(
      find.descendant(of: answersToday, matching: find.text('2')),
      findsOneWidget,
    );
    final trailing = tester.widget<ListTile>(answersToday).trailing;
    expect(trailing, isA<Text>());
    expect((trailing as Text).data, '2');
    expect(find.text('Statistics report could not be loaded.'), findsNothing);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('empty review calendar still renders the fixed day-two label', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatisticsReviewCalendar(
            title: 'Review calendar',
            dayCounts: const {},
            firstDayOfWeek: GraphPreferences_Weekday.MONDAY,
            weekdayLabels: const [
              'Sun',
              'Mon',
              'Tue',
              'Wed',
              'Thu',
              'Fri',
              'Sat',
            ],
            now: DateTime(2026, 12, 2, 12),
          ),
        ),
      ),
    );
    final calendar = find.byType(StatisticsReviewCalendar);
    expect(calendar, findsOneWidget);
    final date = find.descendant(
      of: calendar,
      matching: find.byTooltip('2026-12-2: 0'),
    );
    expect(date, findsOneWidget);
    final dayLabel = find.descendant(of: date, matching: find.text('2'));
    expect(dayLabel, findsOneWidget);
    expect(
      tester.widget<Text>(dayLabel).style,
      Theme.of(tester.element(dayLabel)).textTheme.labelSmall,
    );
  });

  testWidgets('Android print action uses the loaded Core report', (
    tester,
  ) async {
    final host = _FakeStatisticsPrintHost();
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(
          futureDue: GraphsResponse_FutureDue(futureDue: {0: 2}),
        ),
        printHost: host,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Print statistics as PDF'));
    await tester.pumpAndSettle();

    expect(host.calls, 1);
    expect(host.jobName, startsWith('Anki-stats-'));
    expect(host.html, contains('<h1>Statistics</h1>'));
    expect(host.html, contains('All decks'));
    expect(host.html, contains('31'));
    expect(host.html, contains('Review report'));
    expect(host.html, contains('Card counts'));
    expect(host.html, contains('Future due'));
    expect(host.html, contains('True retention'));
  });

  testWidgets('exports the loaded Core report and keeps save retry available', (
    tester,
  ) async {
    final delivery = _FakeStatisticsExportDelivery()
      ..shareResult = false
      ..saveError = StateError('save failed');
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(
          cardCounts: GraphsResponse_CardCounts(
            excludingInactive: GraphsResponse_CardCounts_Counts(newCards: 17),
          ),
          added: GraphsResponse_Added(added: {0: 4}),
        ),
        exportDelivery: delivery,
      ),
    );
    await tester.pumpAndSettle();

    // Unsubmitted search text must not label a PDF generated from the prior
    // loaded report response.
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.tap(find.byTooltip('Export statistics PDF'));
    // The export indicator stays active underneath the ready dialog until the
    // user finishes or dismisses delivery, so pump through its entrance only.
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('.pdf'), findsOneWidget);

    await tester.tap(find.text('Share'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(TextExportReadyDialog), findsOneWidget);
    expect(delivery.shared, isNotNull);

    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('export-delivery-error')), findsOneWidget);
    expect(find.byType(TextExportReadyDialog), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(delivery.saved, isNotNull);
    expect(delivery.saved!.mimeType, 'application/pdf');
    expect(delivery.saved!.fileName, endsWith('.pdf'));
    expect(delivery.saved!.bytes.take(4).toList(), [0x25, 0x50, 0x44, 0x46]);
    final savedPdf = latin1.decode(delivery.saved!.bytes, allowInvalid: true);
    expect(savedPdf, isNot(contains('<007A>')));
    expect(find.byType(TextExportReadyDialog), findsNothing);
  });

  testWidgets('Android printing waits for saved graph preferences', (
    tester,
  ) async {
    final preferences = Completer<GraphPreferences>();
    final host = _FakeStatisticsPrintHost();
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(
          futureDue: GraphsResponse_FutureDue(futureDue: {-1: 2, 0: 3}),
          cardCounts: GraphsResponse_CardCounts(
            includingInactive: GraphsResponse_CardCounts_Counts(newCards: 1),
            excludingInactive: GraphsResponse_CardCounts_Counts(newCards: 2),
          ),
        ),
        loadGraphPreferences: () => preferences.future,
        printHost: host,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Print statistics as PDF'));
    await tester.pump();
    expect(host.calls, 0);

    preferences.complete(
      GraphPreferences(
        cardCountsSeparateInactive: false,
        futureDueShowBacklog: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(host.calls, 1);
    expect(host.html, contains('New cards</td><td class="number">1'));
    expect(host.html, contains('<span class="bar-label">-1</span>'));
    expect(
      host.html,
      contains('Show future review backlog</td><td class="number">Yes'),
    );
  });

  testWidgets('Android print action blocks overlapping host requests', (
    tester,
  ) async {
    final host = _FakeStatisticsPrintHost()..pending = Completer<void>();
    await tester.pumpWidget(
      _app(
        () async => const [],
        loadReport: (_, _) async => GraphsResponse(),
        printHost: host,
      ),
    );
    await tester.pumpAndSettle();

    final printButton = find.ancestor(
      of: find.byTooltip('Print statistics as PDF'),
      matching: find.byType(IconButton),
    );
    await tester.tap(printButton);
    await tester.pump();

    expect(host.calls, 1);
    expect(tester.widget<IconButton>(printButton).onPressed, isNull);

    host.pending!.complete();
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(printButton).onPressed, isNotNull);
  });
}

// Select the real text inside the typed item in the active popup, never
// a repeated weekday label painted by the calendar beneath the popup.
Future<void> _tapActualWeekday(
  _RetentionFixtureAsync fixture,
  String stage,
  GraphPreferences_Weekday week,
  String label,
) async {
  final item = find.byElementPredicate((element) {
    final widget = element.widget;
    if (widget is! DropdownMenuItem<GraphPreferences_Weekday> ||
        widget.value != week) {
      return false;
    }
    final route = ModalRoute.of(element);
    return route is PopupRoute<dynamic> && route.isCurrent;
  });
  final choice = find.descendant(of: item, matching: find.text(label));
  debugPrint(
    '$stage: popup items=${item.evaluate().length}, '
    'labels=${choice.evaluate().length}, '
    'hit labels=${choice.hitTestable().evaluate().length}',
  );
  await fixture.until(
    '$stage exact popup item',
    () => item.evaluate().length == 1,
  );
  expect(item, findsOneWidget);
  expect(choice, findsOneWidget);
  // The fixture reveals the exact label, waits for the new geometry and
  // insists on a real hit-testable target before sending a pointer event.
  await fixture.tap(stage, choice);
  await fixture.settle('$stage popup closed');
  expect(item, findsNothing);
}

final class _RetentionFixtureAsync {
  _RetentionFixtureAsync(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('Retention fixture: $stage');
    for (var frame = 0; frame < 120 && !ready(); frame++) {
      final tick = await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 25));
        return true;
      });
      if (tick != true) {
        throw tester.takeException() ?? StateError('Incomplete frame: $stage');
      }
      await tester.pump(const Duration(milliseconds: 25));
    }
    expect(ready(), isTrue, reason: stage);
  }

  Future<T> real<T extends Object>(
    String stage,
    Future<T> Function() work,
  ) async {
    debugPrint('Retention fixture: $stage (start)');
    Future<void>? receipt;
    T? result;
    (Object, StackTrace)? failure;
    var completed = false;
    try {
      final admitted = await tester.runAsync(() async {
        receipt = Future<T>.sync(work).then<void>(
          (value) {
            result = value;
            completed = true;
          },
          onError: (Object error, StackTrace stack) {
            failure = (error, stack);
            completed = true;
          },
        );
        return true;
      });
      if (admitted != true) {
        throw tester.takeException() ??
            StateError('Incomplete admission: $stage');
      }
      await until('$stage receipt', () => completed);
      final joined = await tester.runAsync(() async {
        await receipt!.timeout(const Duration(seconds: 12));
        return true;
      });
      if (joined != true) {
        throw tester.takeException() ?? StateError('Incomplete join: $stage');
      }
      if (failure case final error?) {
        Error.throwWithStackTrace(error.$1, error.$2);
      }
      debugPrint('Retention fixture: $stage (done)');
      return result!;
    } catch (_) {
      if (receipt != null && !completed) uncertain = true;
      rethrow;
    }
  }

  Future<void> action(String stage, Future<void> Function() work) async {
    await real(stage, () async {
      await work();
      return true;
    });
  }

  Future<void> settle(String stage) async {
    await tester.pump();
    await until(stage, () => !tester.binding.hasScheduledFrame);
  }

  Future<void> tap(String stage, Finder target) async {
    await until('$stage exists', () => target.evaluate().length == 1);
    await tester.ensureVisible(target);
    await until(
      '$stage visible',
      () => target.hitTestable().evaluate().length == 1,
    );
    debugPrint('Retention fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('Retention fixture: $stage (tap done)');
    await tester.pump();
  }
}

Widget _app(
  Future<List<DeckPickerDeck>> Function() loadDecks, {
  String? reportNotice,
  Future<GraphsResponse> Function(String search, int days)? loadReport,
  Future<StatisticsReportSnapshot> Function(
    String search,
    int days,
    bool allCalendarHistory,
  )?
  loadReportSnapshot,
  LocalStatisticsRouteAdmission? localAdmission,
  LocalStatisticsPreferenceStore? localPreferences,
  bool localPreferencesRequired = false,
  Future<GraphPreferences> Function()? loadGraphPreferences,
  Future<void> Function(GraphPreferences preferences)? saveGraphPreferences,
  StatisticsPrintHost? printHost,
  TextExportDelivery exportDelivery = const PlatformTextExportDelivery(),
  ValueChanged<String>? onSearch,
}) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: StatisticsScreen(
    reportNotice: reportNotice,
    loadDecks: loadDecks,
    loadReport: loadReport,
    loadReportSnapshot: loadReportSnapshot,
    localAdmission: localAdmission,
    localPreferences: localPreferences,
    localPreferencesRequired: localPreferencesRequired,
    loadGraphPreferences: loadGraphPreferences,
    saveGraphPreferences: saveGraphPreferences,
    printHost: printHost,
    exportDelivery: exportDelivery,
    onSearch: onSearch,
  ),
);

// Uses the real SharedPreferencesAsync API and its pinned in-memory platform
// implementation; fault injection never substitutes a collection operation.
final class _StatisticsPreferencePlatform
    extends InMemorySharedPreferencesAsync {
  _StatisticsPreferencePlatform() : super.empty();

  bool failRead = false;
  bool failBeforeWrite = false;
  bool throwAfterWrite = false;
  bool failReadAfterWrite = false;
  int writes = 0;
  Completer<void>? holdWrite;
  Completer<void>? activeHeldWrite;
  Completer<void>? writeEntered;
  Completer<void>? writeFinished;
  Completer<void>? holdRead;
  Completer<void>? readEntered;

  @override
  Future<String?> getString(
    String key,
    SharedPreferencesOptions options,
  ) async {
    if (!key.startsWith('anki.statistics.local.v1.')) {
      return super.getString(key, options);
    }
    final gate = holdRead;
    if (gate != null) {
      holdRead = null;
      readEntered?.complete();
      await gate.future;
    }
    if (failRead) throw StateError('fixture preference read failure');
    return super.getString(key, options);
  }

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (!key.startsWith('anki.statistics.local.v1.')) {
      return super.setString(key, value, options);
    }
    writes++;
    final gate = holdWrite;
    final entered = writeEntered;
    final finished = writeFinished;
    holdWrite = null;
    writeEntered = null;
    writeFinished = null;
    try {
      if (gate != null) {
        activeHeldWrite = gate;
        entered?.complete();
        await gate.future;
      }
      if (failBeforeWrite) {
        failBeforeWrite = false;
        throw StateError('fixture preference write rejected');
      }
      final result = await super.setString(key, value, options);
      if (failReadAfterWrite) {
        failReadAfterWrite = false;
        failRead = true;
      }
      if (throwAfterWrite) {
        throwAfterWrite = false;
        throw StateError('fixture preference write receipt lost');
      }
      return result;
    } finally {
      if (identical(activeHeldWrite, gate)) activeHeldWrite = null;
      finished?.complete();
    }
  }
}

final class _FakeStatisticsPrintHost implements StatisticsPrintHost {
  @override
  bool get isSupported => true;

  int calls = 0;
  String? jobName;
  String? html;
  Completer<void>? pending;

  @override
  Future<void> printReport({
    required String jobName,
    required String html,
  }) async {
    calls++;
    this.jobName = jobName;
    this.html = html;
    await pending?.future;
  }
}

final class _FakeStatisticsExportDelivery implements TextExportDelivery {
  TextExportArtifact? saved;
  TextExportArtifact? shared;
  Object? saveError;
  bool shareResult = true;

  @override
  Future<bool> save(TextExportArtifact artifact) async {
    saved = artifact;
    final error = saveError;
    if (error != null) {
      saveError = null;
      throw error;
    }
    return true;
  }

  @override
  Future<bool> share(TextExportArtifact artifact) async {
    shared = artifact;
    return shareResult;
  }
}
