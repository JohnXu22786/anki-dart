// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:async';
import 'dart:io';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_search_parser/anki_search_parser.dart' as search;
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

const _now = 1700100000000;

void main() {
  late CollectionSqliteStorage storage;

  setUp(() async {
    storage = await _open(':memory:');
  });

  tearDown(() async => storage.close());

  test(
    'computes current preset without saving or creating undo history',
    () async {
      final config = _addConfig(storage, 'Current', [0.31, 0.42]);
      final deck = _addDeck(storage, 'Current deck', config.id);
      final before = storage.deckConfigs.getDeckConfig(config.id)!;

      final result = await storage.computeCurrentPresetFsrsParametersForDeck(
        deck.id,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );

      expect(result.parameters, before.fsrsParams);
      expect(result.fsrsItems, 0);
      expect(result.healthCheckPassed, isNull);
      expect(result.progress.finished, isTrue);
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      await expectLater(
        storage.computeCurrentPresetFsrsParametersForDeck(
          deck.id,
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
          shouldAbort: () => true,
        ),
        throwsA(isA<FsrsTrainingInterrupted>()),
      );
      expect(storage.canUndoCollectionOperation, isFalse);
      await expectLater(
        storage.computeCurrentPresetFsrsParametersForDeck(
          Int64(999),
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        ),
        throwsA(isA<StateError>()),
      );
      final filteredDeck = storage.decks.addDeck(
        Deck(
          name: 'Filtered',
          kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
        ),
      );
      await expectLater(
        storage.computeCurrentPresetFsrsParametersForDeck(
          filteredDeck.id,
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        ),
        throwsA(isA<StateError>()),
      );
    },
  );

  test('computes only selected preset search results after cutoff', () async {
    final config = _addConfig(storage, 'Current preset', [0.31, 0.42]);
    final otherConfig = _addConfig(storage, 'Other preset', [0.51, 0.62]);
    final deck = _addDeck(storage, 'Selected deck', config.id);
    final otherDeck = _addDeck(storage, 'Other deck', otherConfig.id);
    final timing = storage.timingTodayForNow(
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
    );
    for (var cardId = 1; cardId <= 9; cardId++) {
      final cardDeck = cardId == 9 ? otherDeck : deck;
      await storage.addOrUpdateCard(
        _card(
          cardId,
          cardDeck.id,
          cardId == 8 ? CardQueue.suspended : CardQueue.review,
        ),
      );
      final first = cardId == 7
          ? DateTime.utc(2023, 10, 31).millisecondsSinceEpoch ~/ 1000
          : timing.nextDayAt - 3 * 86400;
      storage.revlog.addRevlogEntry(
        _revlog(cardId, first, RevlogReviewKind.learning),
      );
      storage.revlog.addRevlogEntry(
        _revlog(cardId, timing.nextDayAt - 2 * 86400, RevlogReviewKind.review),
      );
      storage.revlog.addRevlogEntry(
        _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
      );
    }
    final result = await storage.computeCurrentPresetFsrsParametersForDeck(
      deck.id,
      healthCheck: true,
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
    );

    expect(result.fsrsItems, 12);
    expect(result.parameters, hasLength(21));
    expect(result.healthCheckPassed, isNull);
    expect(storage.canUndoCollectionOperation, isFalse);

    final before = storage.deckConfigs.getDeckConfig(config.id)!;
    storage.deckConfigs.updateDeckConfig(
      DeckConfig(
        id: config.id,
        name: config.name,
        mtimeSecs: before.mtimeSecs,
        usn: before.usn,
        inner: before.inner.deepCopy()..paramSearch = 'preset:"Other preset"',
      ),
    );
    final customSearchResult = await storage
        .computeCurrentPresetFsrsParametersForDeck(
          deck.id,
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        );
    expect(customSearchResult.fsrsItems, 2);
    expect(storage.canUndoCollectionOperation, isFalse);
  });

  test(
    'current-preset progress reports retained review revlog count',
    () async {
      final config = _addConfig(storage, 'Progress current', [0.31, 0.42]);
      final deck = _addDeck(storage, 'Progress current deck', config.id);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (var cardId = 1; cardId <= 10; cardId++) {
        await storage.addOrUpdateCard(_card(cardId, deck.id, CardQueue.review));
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 3 * 86400,
            RevlogReviewKind.learning,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 2 * 86400,
            RevlogReviewKind.review,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
        );
      }
      final progressEvents = <FsrsTrainingProgress>[];

      final result = await storage.computeCurrentPresetFsrsParametersForDeck(
        deck.id,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        onProgress: progressEvents.add,
      );

      expect(result.fsrsItems, lessThan(30));
      expect(result.progress.reviews, 30);
      expect(result.progress.currentPreset, isNull);
      expect(result.progress.totalPresets, isNull);
      expect(progressEvents, isNotEmpty);
      expect(progressEvents.last.reviews, 30);
      expect(progressEvents.last.finished, isTrue);
    },
  );

  test(
    'all-preset progress reports Core-order one-based preset metadata',
    () async {
      final zulu = _addConfig(storage, 'Zulu progress', [0.5, 0.6]);
      final alpha = _addConfig(storage, 'Alpha progress', [0.5, 0.6]);
      final selected = _addConfig(storage, 'Middle progress', [0.5, 0.6]);
      final configs = [zulu, alpha, selected];
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (var index = 0; index < configs.length; index++) {
        final deck = _addDeck(
          storage,
          'Progress deck $index',
          configs[index].id,
        );
        for (var cardOffset = 0; cardOffset < 10; cardOffset++) {
          final cardId = index * 100 + cardOffset + 1;
          await storage.addOrUpdateCard(
            _card(cardId, deck.id, CardQueue.review),
          );
          storage.revlog.addRevlogEntry(
            _revlog(
              cardId,
              timing.nextDayAt - 3 * 86400,
              RevlogReviewKind.learning,
            ),
          );
          storage.revlog.addRevlogEntry(
            _revlog(
              cardId,
              timing.nextDayAt - 2 * 86400,
              RevlogReviewKind.review,
            ),
          );
          storage.revlog.addRevlogEntry(
            _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
          );
        }
      }
      final events = <FsrsTrainingProgress>[];

      final result = await storage.optimizeFsrsParametersForDeck(
        _addDeck(storage, 'Selected progress deck', selected.id).id,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        onProgress: events.add,
      );

      expect(events, isNotEmpty);
      expect(events.map((progress) => progress.currentPreset).toSet(), {
        1,
        2,
        3,
      });
      expect(events.every((progress) => progress.totalPresets == 3), isTrue);
      expect(events.every((progress) => progress.reviews == 30), isTrue);
      expect(result.progress.currentPreset, 3);
      expect(result.progress.totalPresets, 3);
      expect(result.progress.reviews, 30);
    },
  );

  test(
    'current-preset progress can abort without collection side effects',
    () async {
      final config = _addConfig(storage, 'Interrupted current', [0.4, 0.5]);
      final deck = _addDeck(storage, 'Interrupted current deck', config.id);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (var cardId = 1; cardId <= 70; cardId++) {
        await storage.addOrUpdateCard(_card(cardId, deck.id, CardQueue.review));
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 3 * 86400,
            RevlogReviewKind.learning,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 2 * 86400,
            RevlogReviewKind.review,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
        );
      }
      final before = storage.deckConfigs.getDeckConfig(config.id)!;
      var abortRequested = false;
      var progressUpdates = 0;

      await expectLater(
        storage.computeCurrentPresetFsrsParametersForDeck(
          deck.id,
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
          onProgress: (_) {
            progressUpdates++;
            if (progressUpdates == 1) {
              Timer.run(() => abortRequested = true);
            }
          },
          shouldAbort: () => abortRequested,
        ),
        throwsA(isA<FsrsTrainingInterrupted>()),
      );

      expect(progressUpdates, greaterThan(0));
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      expect(storage.canUndoCollectionOperation, isFalse);
    },
  );

  test(
    'runs the current-preset health check above its item threshold',
    () async {
      final config = _addConfig(storage, 'Health current', [0.4, 0.5]);
      final deck = _addDeck(storage, 'Health current deck', config.id);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (var cardId = 1; cardId <= 152; cardId++) {
        await storage.addOrUpdateCard(_card(cardId, deck.id, CardQueue.review));
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 3 * 86400,
            RevlogReviewKind.learning,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 2 * 86400,
            RevlogReviewKind.review,
            buttonChosen: cardId.isEven ? 1 : 3,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 86400,
            RevlogReviewKind.review,
            buttonChosen: cardId.isEven ? 3 : 1,
          ),
        );
      }
      final before = storage.deckConfigs.getDeckConfig(config.id)!;
      var progressUpdates = 0;

      final result = await storage.computeCurrentPresetFsrsParametersForDeck(
        deck.id,
        healthCheck: true,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        onProgress: (_) => progressUpdates++,
      );

      expect(result.fsrsItems, greaterThan(300));
      expect(result.healthCheckPassed, isFalse);
      expect(result.progress.finished, isTrue);
      expect(progressUpdates, greaterThan(0));
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      expect(storage.canUndoCollectionOperation, isFalse);
    },
  );

  test(
    'saves Deck Options and optimizes all presets atomically with exact IDs',
    () async {
      final selected = _addConfig(storage, 'Selected combined', [0.5, 0.6]);
      _addConfig(storage, 'Other combined', [0.7, 0.8]);
      final deck = _addDeck(storage, 'Selected combined deck', selected.id);
      await storage.executeBatch(
        'CREATE TABLE notes (id INTEGER PRIMARY KEY, tags TEXT)',
      );
      final before = storage.deckConfigs.getDeckConfig(selected.id)!;
      final events = <FsrsTrainingProgress>[];
      const customizer = 'return {\n  state: "review",\n};\n';

      final result = await storage
          .saveDeckOptionsAndOptimizeFsrsParametersForDeck(
            deck.id,
            newPerDay: 17,
            reviewsPerDay: 213,
            questionActionCode: config_proto
                .DeckConfig_Config_QuestionAction
                .QUESTION_ACTION_SHOW_ANSWER
                .value,
            answerActionCode: config_proto
                .DeckConfig_Config_AnswerAction
                .ANSWER_ACTION_BURY_CARD
                .value,
            secondsToShowQuestion: 1.25,
            secondsToShowAnswer: 2.5,
            waitForAudio: false,
            fsrsParamSearch: 'tag:combined-draft',
            desiredRetention: 0.91,
            historicalRetention: 0.92,
            updateDeckDesiredRetention: true,
            deckDesiredRetention: 0.94,
            easyDaysPercentages: const [0, 0, 0.5, 0.5, 0.5, 0.5, 1],
            newCardGatherPriority: 4,
            newCardSortOrder: 1,
            newMix: 2,
            interdayLearningMix: 1,
            reviewOrder: 11,
            graduatingIntervalGood: 3,
            graduatingIntervalEasy: 7,
            buryNew: true,
            buryReviews: true,
            buryInterdayLearning: true,
            capAnswerTimeToSecs: 7200,
            showTimer: true,
            stopTimerOnAnswer: true,
            relearnSteps: const [3, 25],
            minimumLapseInterval: 16,
            leechThreshold: 5,
            leechAction:
                config_proto.DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
            cardStateCustomizer: customizer,
            fsrsReschedule: true,
            now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
            onProgress: events.add,
          );

      final updated = storage.deckConfigs.getDeckConfig(selected.id)!;
      expect(deck.id, isA<Int64>());
      expect(updated.inner.newPerDay, 17);
      expect(updated.inner.reviewsPerDay, 213);
      expect(updated.inner.paramSearch, 'tag:combined-draft');
      expect(updated.inner.desiredRetention, closeTo(0.91, 0.0001));
      expect(updated.inner.historicalRetention, closeTo(0.92, 0.0001));
      expect(
        updated.inner.questionAction,
        config_proto
            .DeckConfig_Config_QuestionAction
            .QUESTION_ACTION_SHOW_ANSWER,
      );
      expect(
        updated.inner.answerAction,
        config_proto.DeckConfig_Config_AnswerAction.ANSWER_ACTION_BURY_CARD,
      );
      expect(updated.inner.secondsToShowQuestion, 1.25);
      expect(updated.inner.secondsToShowAnswer, 2.5);
      expect(updated.inner.capAnswerTimeToSecs, 7200);
      expect(updated.inner.showTimer, isTrue);
      expect(updated.inner.stopTimerOnAnswer, isTrue);
      expect(updated.inner.waitForAudio, isFalse);
      expect(updated.inner.easyDaysPercentages, [0, 0, 0.5, 0.5, 0.5, 0.5, 1]);
      expect(updated.inner.newCardGatherPriority.value, 4);
      expect(updated.inner.newCardSortOrder.value, 1);
      expect(updated.inner.newMix.value, 2);
      expect(updated.inner.interdayLearningMix.value, 1);
      expect(updated.inner.reviewOrder.value, 11);
      expect(updated.inner.graduatingIntervalGood, 3);
      expect(updated.inner.graduatingIntervalEasy, 7);
      expect(updated.inner.buryNew, isTrue);
      expect(updated.inner.buryReviews, isTrue);
      expect(updated.inner.buryInterdayLearning, isTrue);
      expect(updated.inner.relearnSteps, [3, 25]);
      expect(updated.inner.minimumLapseInterval, 16);
      expect(updated.inner.leechThreshold, 5);
      expect(storage.readCardStateCustomizer(), customizer);
      expect(
        updated.inner.leechAction,
        config_proto.DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
      );
      expect(
        (storage.decks.getDeck(deck.id)!.kind as NormalDeckKind)
            .value
            .desiredRetention,
        closeTo(0.94, 0.0001),
      );
      expect(events, isEmpty, reason: 'empty presets do not report progress');
      expect(result.progress.currentPreset, 2);
      expect(result.progress.totalPresets, 2);
      expect(storage.canUndoCollectionOperation, isTrue);

      await storage.undoLastCollectionOperation();
      expect(storage.readCardStateCustomizer(), isEmpty);
      expect(
        storage.deckConfigs.getDeckConfig(selected.id)!.inner.writeToBuffer(),
        before.inner.writeToBuffer(),
      );
      expect(
        storage.deckConfigs.getDeckConfig(selected.id)!.inner.newPerDay,
        before.inner.newPerDay,
      );
      expect(
        storage.deckConfigs.getDeckConfig(selected.id)!.inner.paramSearch,
        '',
      );
      expect(
        storage.deckConfigs
            .getDeckConfig(selected.id)!
            .inner
            .easyDaysPercentages,
        before.inner.easyDaysPercentages,
      );
      expect(
        (storage.decks.getDeck(deck.id)!.kind as NormalDeckKind).value
            .hasDesiredRetention(),
        isFalse,
      );

      final noEditEvents = <FsrsTrainingProgress>[];
      final noEdit = await storage
          .saveDeckOptionsAndOptimizeFsrsParametersForDeck(
            deck.id,
            newPerDay: before.inner.newPerDay,
            reviewsPerDay: before.inner.reviewsPerDay,
            questionActionCode: before.inner.questionAction.value,
            answerActionCode: before.inner.answerAction.value,
            secondsToShowQuestion: before.inner.secondsToShowQuestion,
            secondsToShowAnswer: before.inner.secondsToShowAnswer,
            waitForAudio: before.inner.waitForAudio,
            now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
            onProgress: noEditEvents.add,
          );
      expect(noEditEvents, isEmpty);
      expect(noEdit.progress.currentPreset, 2);
      expect(noEdit.progress.totalPresets, 2);
    },
  );

  test(
    'save and optimize retains sibling bury settings with FSRS enabled',
    () async {
      final selected = _addConfig(storage, 'Selected bury', [0.5, 0.6]);
      final deck = _addDeck(storage, 'Selected bury deck', selected.id);
      storage.deckConfigs.updateDeckConfig(
        DeckConfig(
          id: selected.id,
          name: selected.name,
          mtimeSecs: selected.mtimeSecs,
          usn: selected.usn,
          inner: selected.inner.deepCopy()
            ..initialEase = 3.3
            ..easyMultiplier = 1.8
            ..intervalMultiplier = 1.4
            ..hardMultiplier = 1.1
            ..lapseMultiplier = 0.4,
        ),
      );
      await storage.executeBatch(
        'CREATE TABLE notes (id INTEGER PRIMARY KEY, tags TEXT)',
      );
      await storage.writeCollectionConfig('fsrs', true);
      final before = storage.deckConfigs.getDeckConfig(selected.id)!;

      await storage.saveDeckOptionsAndOptimizeFsrsParametersForDeck(
        deck.id,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        buryNew: true,
        buryReviews: true,
        buryInterdayLearning: true,
        newCardsIgnoreReviewLimit: true,
        applyAllParentLimits: true,
        disableAutoplay: true,
        skipQuestionWhenReplayingAnswer: true,
        initialEase: 4.2,
        easyMultiplier: 2.5,
        intervalMultiplier: 0.7,
        hardMultiplier: 0.8,
        lapseMultiplier: 0.9,
        maximumReviewInterval: 12000,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );

      final saved = storage.deckConfigs.getDeckConfig(selected.id)!;
      expect(saved.inner.buryNew, isTrue);
      expect(saved.inner.buryReviews, isTrue);
      expect(saved.inner.buryInterdayLearning, isTrue);
      expect(saved.inner.disableAutoplay, isTrue);
      expect(saved.inner.maximumReviewInterval, 12000);
      expect(saved.inner.initialEase, closeTo(3.3, 0.000001));
      expect(saved.inner.easyMultiplier, closeTo(1.8, 0.000001));
      expect(saved.inner.intervalMultiplier, closeTo(1.4, 0.000001));
      expect(saved.inner.hardMultiplier, closeTo(1.1, 0.000001));
      expect(saved.inner.lapseMultiplier, closeTo(0.4, 0.000001));
      expect(saved.inner.skipQuestionWhenReplayingAnswer, isTrue);
      expect(storage.readCollectionConfig('newCardsIgnoreReviewLimit'), isTrue);
      expect(storage.readCollectionConfig('applyAllParentLimits'), isTrue);
      await storage.undoLastCollectionOperation();
      expect(storage.readCollectionConfig('newCardsIgnoreReviewLimit'), isNull);
      expect(storage.readCollectionConfig('applyAllParentLimits'), isNull);
      expect(
        storage.deckConfigs.getDeckConfig(selected.id)!.inner.writeToBuffer(),
        before.inner.writeToBuffer(),
      );
    },
  );

  test('Save-and-Optimize rolls back failed advanced option writes', () async {
    final selected = _addConfig(storage, 'Selected advanced rollback', [
      0.5,
      0.6,
    ]);
    final deck = _addDeck(
      storage,
      'Selected advanced rollback deck',
      selected.id,
    );
    await storage.executeBatch(
      'CREATE TABLE notes (id INTEGER PRIMARY KEY, tags TEXT)',
    );
    await storage.writeCollectionConfig('fsrs', true);
    final before = storage.deckConfigs.getDeckConfig(selected.id)!;
    await storage.executeBatch(
      "CREATE TRIGGER fail_advanced_options BEFORE UPDATE ON deck_config "
      "WHEN new.id = ${selected.id.toInt()} BEGIN SELECT RAISE(ABORT, 'blocked'); END",
    );

    await expectLater(
      storage.saveDeckOptionsAndOptimizeFsrsParametersForDeck(
        deck.id,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        maximumReviewInterval: 12000,
        historicalRetention: 0.86,
        ignoreRevlogsBeforeDate: '2020-01-01',
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      ),
      throwsA(isA<Exception>()),
    );

    await storage.executeBatch('DROP TRIGGER fail_advanced_options');
    expect(
      storage.deckConfigs.getDeckConfig(selected.id)!.toProto().writeToBuffer(),
      before.toProto().writeToBuffer(),
    );
    expect(storage.canUndoCollectionOperation, isFalse);
  });

  test(
    'combined optimization applies requested FSRS rescheduling in transaction',
    () async {
      final config = _addConfig(storage, 'Combined reschedule', [0.5, 0.6]);
      final deck = _addDeck(storage, 'Combined reschedule deck', config.id);
      final secondDeck = _addDeck(
        storage,
        'Combined reschedule sibling',
        config.id,
      );
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (final (id, targetDeck) in [(1, deck), (2, secondDeck)]) {
        await storage.addOrUpdateCard(
          _card(id, targetDeck.id, CardQueue.review, due: 0),
        );
        storage.revlog.addRevlogEntry(
          _revlog(id, timing.nextDayAt - 3 * 86400, RevlogReviewKind.learning),
        );
        storage.revlog.addRevlogEntry(
          _revlog(id, timing.nextDayAt - 2 * 86400, RevlogReviewKind.review),
        );
      }

      await storage.saveDeckOptionsAndOptimizeFsrsParametersForDeck(
        deck.id,
        newPerDay: config.inner.newPerDay,
        reviewsPerDay: config.inner.reviewsPerDay,
        questionActionCode: config.inner.questionAction.value,
        answerActionCode: config.inner.answerAction.value,
        secondsToShowQuestion: config.inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.secondsToShowAnswer,
        waitForAudio: config.inner.waitForAudio,
        easyDaysPercentages: const [0, 0, 0.5, 0.5, 0.5, 0.5, 1],
        fsrsReschedule: true,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );

      final card = await storage.getCard(Int64.ONE);
      final sibling = await storage.getCard(Int64(2));
      expect(card!.due, isNot(0));
      expect(sibling!.due, isNot(0));
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().where(
          (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
        ),
        hasLength(2),
      );
      expect(storage.canUndoCollectionOperation, isTrue);
      await storage.undoLastCollectionOperation();
      expect((await storage.getCard(Int64.ONE))!.due, 0);
      expect((await storage.getCard(Int64(2)))!.due, 0);
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().where(
          (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
        ),
        isEmpty,
      );
    },
  );

  test(
    'failed combined reschedule rolls back options, cards, and revlogs',
    () async {
      final config = _addConfig(storage, 'Combined reschedule failure', [
        0.5,
        0.6,
      ]);
      final deck = _addDeck(
        storage,
        'Combined reschedule failure deck',
        config.id,
      );
      await storage.writeCollectionConfig('fsrs', true);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      await storage.addOrUpdateCard(_card(1, deck.id, CardQueue.review));
      storage.revlog.addRevlogEntry(
        _revlog(1, timing.nextDayAt - 3 * 86400, RevlogReviewKind.learning),
      );
      storage.revlog.addRevlogEntry(
        _revlog(1, timing.nextDayAt - 2 * 86400, RevlogReviewKind.review),
      );
      final before = storage.deckConfigs.getDeckConfig(config.id)!;
      await storage.executeBatch('''
        CREATE TRIGGER reject_fsrs_reschedule
        BEFORE INSERT ON revlog
        WHEN NEW.type = ${RevlogReviewKind.rescheduled.value}
        BEGIN SELECT RAISE(ABORT, 'reschedule rejected'); END;
      ''');

      await expectLater(
        storage.saveDeckOptionsAndOptimizeFsrsParametersForDeck(
          deck.id,
          newPerDay: 99,
          reviewsPerDay: before.inner.reviewsPerDay,
          questionActionCode: before.inner.questionAction.value,
          answerActionCode: before.inner.answerAction.value,
          secondsToShowQuestion: before.inner.secondsToShowQuestion,
          secondsToShowAnswer: before.inner.secondsToShowAnswer,
          waitForAudio: before.inner.waitForAudio,
          desiredRetention: 0.91,
          fsrsReschedule: true,
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        ),
        throwsA(isA<SqliteException>()),
      );

      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      expect((await storage.getCard(Int64.ONE))!.due, 0);
      expect(
        storage.revlog.getAllRevlogEntriesInCardOrder().where(
          (entry) => entry.reviewKind == RevlogReviewKind.rescheduled,
        ),
        isEmpty,
      );
      expect(storage.canUndoCollectionOperation, isFalse);
    },
  );

  test(
    'interrupted save-and-optimize rolls back Deck Options audio drafts',
    () async {
      final config = _addConfig(storage, 'Combined interrupted', [0.4, 0.5]);
      final deck = _addDeck(storage, 'Combined interrupted deck', config.id);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (var cardId = 1; cardId <= 70; cardId++) {
        await storage.addOrUpdateCard(_card(cardId, deck.id, CardQueue.review));
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 3 * 86400,
            RevlogReviewKind.learning,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 2 * 86400,
            RevlogReviewKind.review,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
        );
      }
      final before = storage.deckConfigs.getDeckConfig(config.id)!;
      var abortRequested = false;
      var progressUpdates = 0;
      await expectLater(
        storage.saveDeckOptionsAndOptimizeFsrsParametersForDeck(
          deck.id,
          newPerDay: 99,
          reviewsPerDay: 100,
          questionActionCode: config_proto
              .DeckConfig_Config_QuestionAction
              .QUESTION_ACTION_SHOW_ANSWER
              .value,
          answerActionCode: config_proto
              .DeckConfig_Config_AnswerAction
              .ANSWER_ACTION_BURY_CARD
              .value,
          secondsToShowQuestion: 0,
          secondsToShowAnswer: 0,
          waitForAudio: true,
          capAnswerTimeToSecs: 1200,
          showTimer: true,
          stopTimerOnAnswer: true,
          disableAutoplay: true,
          skipQuestionWhenReplayingAnswer: true,
          cardStateCustomizer: 'cancelled script',
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
          onProgress: (_) {
            progressUpdates++;
            if (progressUpdates == 1) {
              Timer.run(() => abortRequested = true);
            }
          },
          shouldAbort: () => abortRequested,
        ),
        throwsA(isA<FsrsTrainingInterrupted>()),
      );
      expect(progressUpdates, greaterThan(0));
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      expect(storage.canUndoCollectionOperation, isFalse);
      expect(storage.readCardStateCustomizer(), isEmpty);
    },
  );

  test(
    'optimizes all presets in selected-last order and supports undo',
    () async {
      final selectedConfig = _addConfig(storage, 'Selected', [0.5, 0.6]);
      final otherConfig = _addConfig(storage, 'Other', [0.7, 0.8]);
      final selectedDeck = _addDeck(
        storage,
        'Selected deck',
        selectedConfig.id,
      );
      final otherDeck = _addDeck(storage, 'Other deck', otherConfig.id);
      await storage.addOrUpdateCard(
        _card(1, selectedDeck.id, CardQueue.review),
      );
      await storage.addOrUpdateCard(
        _card(
          2,
          otherDeck.id,
          CardQueue.suspended,
          memoryState: FsrsMemoryState(stability: 12, difficulty: 6),
          desiredRetention: 0.77,
          decay: 0.5,
        ),
      );
      final selectedBefore = storage.deckConfigs.getDeckConfig(
        selectedConfig.id,
      )!;
      final otherBefore = storage.deckConfigs.getDeckConfig(otherConfig.id)!;
      await storage.writeCollectionConfig('lastFsrsOptimize', 7);

      final result = await storage.optimizeFsrsParametersForDeck(
        selectedDeck.id,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );

      expect(result, isA<FsrsDefaultParametersResult>());
      expect(
        storage.deckConfigs.getDeckConfig(selectedConfig.id)!.fsrsParams,
        selectedBefore.fsrsParams,
      );
      expect(
        storage.deckConfigs.getDeckConfig(otherConfig.id)!.fsrsParams,
        otherBefore.fsrsParams,
      );
      expect(
        storage.deckConfigs
            .getDeckConfig(selectedConfig.id)!
            .inner
            .desiredRetention,
        selectedBefore.inner.desiredRetention,
      );
      final untouched = await storage.getCard(Int64(2));
      expect(untouched!.memoryState!.stability, 12);
      expect(untouched.desiredRetention, closeTo(0.77, 0.001));
      expect(untouched.decay, 0.5);
      expect(untouched.mtimeSecs, Int64.ZERO);
      expect(storage.readCollectionConfig('lastFsrsOptimize'), isA<int>());

      await storage.undoLastCollectionOperation();
      expect(storage.readCollectionConfig('lastFsrsOptimize'), 7);
      expect(
        storage.deckConfigs.getDeckConfig(selectedConfig.id)!.mtimeSecs,
        selectedBefore.mtimeSecs,
      );
    },
  );

  test(
    'optimizes presets with unsorted names and returns the selected last',
    () async {
      final zulu = _addConfig(storage, 'Zulu', [0.5, 0.6]);
      final alpha = _addConfig(storage, 'Alpha', [0.5, 0.6]);
      final selected = _addConfig(storage, 'Middle', [0.5, 0.6]);
      final configs = [zulu, alpha, selected];
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (var index = 0; index < configs.length; index++) {
        final deck = _addDeck(storage, 'Deck $index', configs[index].id);
        for (var cardOffset = 0; cardOffset < 3; cardOffset++) {
          final cardId = index * 10 + cardOffset + 1;
          await storage.addOrUpdateCard(
            _card(cardId, deck.id, CardQueue.review),
          );
          storage.revlog.addRevlogEntry(
            _revlog(
              cardId,
              timing.nextDayAt - 2 * 86400,
              RevlogReviewKind.learning,
            ),
          );
          storage.revlog.addRevlogEntry(
            _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
          );
        }
      }

      final result = await storage.optimizeFsrsParametersForDeck(
        _addDeck(storage, 'Selected deck', selected.id).id,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );

      expect(result.parameters, hasLength(21));
      for (final config in configs) {
        expect(
          storage.deckConfigs.getDeckConfig(config.id)!.fsrsParams,
          hasLength(21),
          reason: 'each named preset is optimized',
        );
      }
      expect(
        storage.deckConfigs.getDeckConfig(selected.id)!.fsrsParams,
        result.parameters,
      );
    },
  );

  test('uses case-sensitive Core preset ordering before optimizing', () async {
    final lower = _addConfig(storage, 'a', [0.5, 0.6]);
    _addConfig(storage, 'A', [0.5, 0.6], paramSearch: '(');
    final selected = _addConfig(storage, 'm', [0.5, 0.6]);
    final lowerDeck = _addDeck(storage, 'Lower deck', lower.id);
    final selectedDeck = _addDeck(storage, 'Selected deck', selected.id);
    final timing = storage.timingTodayForNow(
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
    );
    for (var index = 0; index < 24; index++) {
      final cardId = index + 1;
      await storage.addOrUpdateCard(
        _card(cardId, lowerDeck.id, CardQueue.review),
      );
      storage.revlog.addRevlogEntry(
        _revlog(
          cardId,
          timing.nextDayAt - 3 * 86400,
          RevlogReviewKind.learning,
        ),
      );
      storage.revlog.addRevlogEntry(
        _revlog(cardId, timing.nextDayAt - 2 * 86400, RevlogReviewKind.review),
      );
      storage.revlog.addRevlogEntry(
        _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
      );
    }
    var abortChecks = 0;

    await expectLater(
      storage.optimizeFsrsParametersForDeck(
        selectedDeck.id,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        shouldAbort: () {
          abortChecks++;
          return false;
        },
      ),
      throwsA(isA<search.SearchParseException>()),
    );

    expect(abortChecks, 0);
  });

  test(
    'interruption rolls back the optimizer timestamp and preset writes',
    () async {
      final config = _addConfig(storage, 'Interrupted', [0.4, 0.5]);
      final deck = _addDeck(storage, 'Interrupted deck', config.id);
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (var index = 0; index < 70; index++) {
        final cardId = index + 1;
        await storage.addOrUpdateCard(_card(cardId, deck.id, CardQueue.review));
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 3 * 86400,
            RevlogReviewKind.learning,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 2 * 86400,
            RevlogReviewKind.review,
          ),
        );
        storage.revlog.addRevlogEntry(
          _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
        );
      }
      await storage.writeCollectionConfig('lastFsrsOptimize', 11);
      final before = storage.deckConfigs.getDeckConfig(config.id)!;
      var abortRequested = false;
      var eventLoopRan = false;
      var progressUpdates = 0;
      await expectLater(
        storage.optimizeFsrsParametersForDeck(
          deck.id,
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
          onProgress: (_) {
            progressUpdates++;
            if (progressUpdates == 1) {
              Timer.run(() {
                eventLoopRan = true;
                abortRequested = true;
              });
            }
          },
          shouldAbort: () => abortRequested,
        ),
        throwsA(isA<FsrsTrainingInterrupted>()),
      );

      expect(eventLoopRan, isTrue);
      expect(progressUpdates, greaterThan(0));
      expect(storage.readCollectionConfig('lastFsrsOptimize'), 11);
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
    },
  );

  test(
    'cancellation after a preset search rolls back when training is skipped',
    () async {
      final config = _addConfig(storage, 'No matching cards', [
        0.4,
        0.5,
      ], paramSearch: 'tag:absent');
      final deck = _addDeck(storage, 'No matching deck', config.id);
      await storage.executeBatch(
        'CREATE TABLE notes (id INTEGER PRIMARY KEY, tags TEXT);',
      );
      await storage.writeCollectionConfig('lastFsrsOptimize', 17);
      final before = storage.deckConfigs.getDeckConfig(config.id)!;

      await expectLater(
        storage.optimizeFsrsParametersForDeck(
          deck.id,
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
          shouldAbort: () => true,
        ),
        throwsA(isA<FsrsTrainingInterrupted>()),
      );

      expect(storage.readCollectionConfig('lastFsrsOptimize'), 17);
      expect(
        storage.deckConfigs.getDeckConfig(config.id)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      expect(storage.canUndoCollectionOperation, isFalse);
    },
  );

  test('cancellation during memory refresh rolls back optimization', () async {
    final config = _addConfig(storage, 'Memory refresh', [0.4, 0.5]);
    final deck = _addDeck(storage, 'Memory refresh deck', config.id);
    final timing = storage.timingTodayForNow(
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
    );
    for (var index = 0; index < 70; index++) {
      final cardId = index + 1;
      await storage.addOrUpdateCard(_card(cardId, deck.id, CardQueue.review));
      storage.revlog.addRevlogEntry(
        _revlog(
          cardId,
          timing.nextDayAt - 3 * 86400,
          RevlogReviewKind.learning,
        ),
      );
      storage.revlog.addRevlogEntry(
        _revlog(cardId, timing.nextDayAt - 2 * 86400, RevlogReviewKind.review),
      );
      storage.revlog.addRevlogEntry(
        _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
      );
    }
    final items = storage
        .fsrsTrainingItems(
          nextDayAt: Int64(timing.nextDayAt),
          ignoreRevlogsBefore: Int64.ZERO,
        )
        .items;
    var pureAbortChecks = 0;
    final expected =
        await computeFsrsParametersAsync(
              items,
              enableShortTerm: true,
              numRelearningSteps: config.inner.relearnSteps.length,
              shouldAbort: () {
                pureAbortChecks++;
                return false;
              },
            )
            as FsrsOptimizedParametersResult;
    expect(expected.parameters, isNot(config.fsrsParams));

    await storage.writeCollectionConfig('lastFsrsOptimize', 23);
    final beforeConfig = storage.deckConfigs.getDeckConfig(config.id)!;
    final beforeCard = await storage.getCard(Int64(1));
    var abortChecks = 0;
    await expectLater(
      storage.optimizeFsrsParametersForDeck(
        deck.id,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        shouldAbort: () {
          abortChecks++;
          return abortChecks == pureAbortChecks + 3;
        },
      ),
      throwsA(isA<FsrsTrainingInterrupted>()),
    );

    expect(abortChecks, pureAbortChecks + 3);
    expect(storage.readCollectionConfig('lastFsrsOptimize'), 23);
    expect(
      storage.deckConfigs.getDeckConfig(config.id)!.toProto().writeToBuffer(),
      beforeConfig.toProto().writeToBuffer(),
    );
    expect(
      (await storage.getCard(Int64(1)))!.toProto().writeToBuffer(),
      beforeCard!.toProto().writeToBuffer(),
    );
    expect(storage.canUndoCollectionOperation, isFalse);
  });

  test('preserves current parameters when their evaluation ties', () async {
    final config = _addConfig(storage, 'Initialized', []);
    final deck = _addDeck(storage, 'Initialized deck', config.id);
    final timing = storage.timingTodayForNow(
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
    );
    for (var index = 0; index < 24; index++) {
      final cardId = index + 1;
      await storage.addOrUpdateCard(_card(cardId, deck.id, CardQueue.review));
      storage.revlog.addRevlogEntry(
        _revlog(
          cardId,
          timing.nextDayAt - 3 * 86400,
          RevlogReviewKind.learning,
        ),
      );
      storage.revlog.addRevlogEntry(
        _revlog(cardId, timing.nextDayAt - 2 * 86400, RevlogReviewKind.review),
      );
      storage.revlog.addRevlogEntry(
        _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
      );
    }
    final items = storage
        .fsrsTrainingItems(
          nextDayAt: Int64(timing.nextDayAt),
          ignoreRevlogsBefore: Int64.ZERO,
        )
        .items;
    expect(items.length, greaterThanOrEqualTo(8));
    final expected = computeFsrsParameters(
      items,
      enableShortTerm: true,
      numRelearningSteps: 1,
    );
    expect(expected, isA<FsrsInitializedParametersResult>());
    final before = storage.deckConfigs.getDeckConfig(config.id)!;
    storage.deckConfigs.updateDeckConfig(
      DeckConfig(
        id: config.id,
        name: config.name,
        mtimeSecs: before.mtimeSecs,
        usn: before.usn,
        inner: before.inner.deepCopy()..fsrsParams6.addAll(expected.parameters),
      ),
    );

    final result = await storage.optimizeFsrsParametersForDeck(
      deck.id,
      now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
    );

    expect(result, isA<FsrsInitializedParametersResult>());
    expect(result.parameters, expected.parameters);
    expect(
      storage.deckConfigs.getDeckConfig(config.id)!.fsrsParams,
      expected.parameters,
    );
  });

  test(
    'includes filtered-deck cards through their original preset deck',
    () async {
      final config = _addConfig(storage, 'Filtered source', [0.5, 0.6]);
      final homeDeck = _addDeck(storage, 'Home', config.id);
      final filteredDeck = storage.decks.addDeck(
        Deck(
          name: 'Filtered',
          kind: FilteredDeckKind(deck_proto.Deck_Filtered(reschedule: true)),
        ),
      );
      final timing = storage.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      await storage.addOrUpdateCard(
        _card(
          50,
          filteredDeck.id,
          CardQueue.review,
          originalDeckId: homeDeck.id,
        ),
      );
      await storage.addOrUpdateCard(
        _card(
          51,
          homeDeck.id,
          CardQueue.review,
          memoryState: FsrsMemoryState(stability: 8, difficulty: 5),
          desiredRetention: 0.79,
          decay: 0.4,
        ),
      );
      storage.revlog.addRevlogEntry(
        _revlog(50, timing.nextDayAt - 2 * 86400, RevlogReviewKind.learning),
      );
      storage.revlog.addRevlogEntry(
        _revlog(50, timing.nextDayAt - 86400, RevlogReviewKind.review),
      );

      final result = await storage.optimizeFsrsParametersForDeck(
        homeDeck.id,
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );

      expect(result.parameters, hasLength(21));
      final refreshed = await storage.getCard(Int64(50));
      expect(refreshed!.memoryState, isNotNull);
      expect(
        refreshed.decay,
        closeTo(fsrsDecayFromParams(result.parameters), 0.001),
      );
      expect(
        refreshed.desiredRetention,
        closeTo(config.inner.desiredRetention, 0.001),
      );
      final withoutRevlog = await storage.getCard(Int64(51));
      expect(withoutRevlog!.memoryState!.stability, 8);
      expect(withoutRevlog.desiredRetention, closeTo(0.79, 0.001));
      expect(withoutRevlog.decay, closeTo(0.4, 0.001));
      expect(withoutRevlog.mtimeSecs, Int64.ZERO);
    },
  );

  test(
    'flush failure is surfaced after the updated preset is persistent',
    () async {
      final directory = await Directory.systemTemp.createTemp('unit231-fsrs-');
      final path = '${directory.path}/collection.anki2';
      var failFlush = false;
      final failing = await _open(
        path,
        flush: () async {
          if (failFlush) throw StateError('flush failed');
        },
      );
      final config = _addConfig(failing, 'Persistent', [0.3, 0.4]);
      final deck = _addDeck(failing, 'Persistent deck', config.id);
      final timing = failing.timingTodayForNow(
        now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
      );
      for (var cardId = 1; cardId <= 3; cardId++) {
        await failing.addOrUpdateCard(_card(cardId, deck.id, CardQueue.review));
        failing.revlog.addRevlogEntry(
          _revlog(
            cardId,
            timing.nextDayAt - 2 * 86400,
            RevlogReviewKind.learning,
          ),
        );
        failing.revlog.addRevlogEntry(
          _revlog(cardId, timing.nextDayAt - 86400, RevlogReviewKind.review),
        );
      }
      failFlush = true;

      await expectLater(
        failing.optimizeFsrsParametersForDeck(
          deck.id,
          now: DateTime.fromMillisecondsSinceEpoch(_now, isUtc: true),
        ),
        throwsA(isA<StateError>()),
      );
      await expectLater(failing.close(), throwsA(isA<StateError>()));

      final reopened = await _open(path);
      expect(
        reopened.deckConfigs.getDeckConfig(config.id)!.mtimeSecs,
        Int64(_now ~/ 1000),
      );
      expect(reopened.readCollectionConfig('lastFsrsOptimize'), isA<int>());
      await reopened.close();
      await directory.delete(recursive: true);
    },
  );
}

Future<CollectionSqliteStorage> _open(
  String location, {
  Future<void> Function()? flush,
}) async {
  final result = await CollectionSqliteStorage.open(
    driver: CollectionSqliteDriver(
      openDatabase: (path) =>
          path == ':memory:' ? sqlite3.openInMemory() : sqlite3.open(path),
      flush: flush,
    ),
    location: location,
  );
  await result.executeBatch('''
    CREATE TABLE IF NOT EXISTS col (crt INTEGER NOT NULL, conf TEXT NOT NULL);
    CREATE TABLE IF NOT EXISTS config (key TEXT PRIMARY KEY, usn INTEGER, mtime_secs INTEGER, val BLOB);
    CREATE TABLE IF NOT EXISTS cards (
      id INTEGER PRIMARY KEY, nid INTEGER, did INTEGER, ord INTEGER,
      mod INTEGER, usn INTEGER, type INTEGER, queue INTEGER, due INTEGER,
      ivl INTEGER, factor INTEGER, reps INTEGER, lapses INTEGER, left INTEGER,
      odue INTEGER, odid INTEGER, flags INTEGER, data TEXT
    );
    CREATE TABLE IF NOT EXISTS revlog (
      id INTEGER PRIMARY KEY, cid INTEGER, usn INTEGER, ease INTEGER, ivl INTEGER,
      lastIvl INTEGER, factor INTEGER, time INTEGER, type INTEGER
    );
    CREATE TABLE IF NOT EXISTS deck_config (
      id INTEGER PRIMARY KEY NOT NULL, name TEXT NOT NULL COLLATE NOCASE,
      mtime_secs INTEGER NOT NULL, usn INTEGER NOT NULL, config BLOB NOT NULL
    );
    CREATE TABLE IF NOT EXISTS decks (
      id INTEGER PRIMARY KEY NOT NULL, name TEXT NOT NULL COLLATE NOCASE,
      mtime_secs INTEGER NOT NULL, usn INTEGER NOT NULL, common BLOB NOT NULL,
      kind BLOB NOT NULL
    );
    INSERT OR IGNORE INTO col VALUES (1700000000, '{}');
  ''');
  return result;
}

DeckConfig _addConfig(
  CollectionSqliteStorage storage,
  String name,
  List<double> params, {
  String paramSearch = '',
}) => storage.deckConfigs.addDeckConfig(
  DeckConfig(
    name: name,
    inner: config_proto.DeckConfig_Config(
      fsrsParams6: params,
      paramSearch: paramSearch,
      relearnSteps: [10, 60],
      desiredRetention: 0.87,
      historicalRetention: 0.82,
      ignoreRevlogsBeforeDate: '2023-11-01',
    ),
  ),
);

Deck _addDeck(CollectionSqliteStorage storage, String name, Int64 configId) =>
    storage.decks.addDeck(
      Deck(
        name: name,
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: configId)),
      ),
    );

Card _card(
  int id,
  Int64 deckId,
  CardQueue queue, {
  Int64 originalDeckId = Int64.ZERO,
  FsrsMemoryState? memoryState,
  double? desiredRetention,
  double? decay,
  int due = 0,
}) => Card(
  id: Int64(id),
  noteId: Int64(id + 100),
  deckId: deckId,
  ctype: CardType.review,
  queue: queue,
  interval: 2,
  due: due,
  reps: 2,
  originalDeckId: originalDeckId,
  memoryState: memoryState,
  desiredRetention: desiredRetention,
  decay: decay,
);

RevlogEntry _revlog(
  int cardId,
  int secs,
  RevlogReviewKind kind, {
  int buttonChosen = 3,
}) => RevlogEntry(
  id: RevlogId(Int64(secs * 1000 + cardId)),
  cardId: Int64(cardId),
  buttonChosen: buttonChosen,
  interval: 1,
  reviewKind: kind,
);
