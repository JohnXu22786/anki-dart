// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late CollectionSqliteStorage storage;
  late Database database;
  late int failFlushCount;
  late int flushCount;

  setUp(() async {
    failFlushCount = 0;
    flushCount = 0;
    storage = await CollectionSqliteStorage.open(
      driver: CollectionSqliteDriver(
        openDatabase: (_) => database = sqlite3.openInMemory(),
        flush: () {
          flushCount++;
          if (failFlushCount > 0) {
            failFlushCount--;
            throw StateError('injected flush failure');
          }
        },
      ),
      location: ':memory:',
    );
    await storage.executeBatch('''
      CREATE TABLE col (mod INTEGER NOT NULL, crt INTEGER NOT NULL, conf TEXT NOT NULL);
      CREATE TABLE config (key TEXT PRIMARY KEY, usn INTEGER, mtime_secs INTEGER, val BLOB);
      CREATE TABLE decks (id INTEGER PRIMARY KEY, name TEXT, mtime_secs INTEGER, usn INTEGER, common BLOB, kind BLOB);
      CREATE TABLE deck_config (id INTEGER PRIMARY KEY, name TEXT, mtime_secs INTEGER, usn INTEGER, config BLOB);
      CREATE TABLE cards (id INTEGER PRIMARY KEY, nid INTEGER, did INTEGER, ord INTEGER, mod INTEGER, usn INTEGER, type INTEGER, queue INTEGER, due INTEGER, ivl REAL, factor INTEGER, reps INTEGER, lapses INTEGER, left INTEGER, odue INTEGER, odid INTEGER, flags INTEGER, data TEXT);
      CREATE TABLE notes (id INTEGER PRIMARY KEY, guid TEXT, mid INTEGER, mod INTEGER, usn INTEGER, tags TEXT, flds TEXT, sfld TEXT, csum INTEGER, flags INTEGER DEFAULT 0, data TEXT DEFAULT '');
      CREATE TABLE revlog (id INTEGER PRIMARY KEY, cid INTEGER, usn INTEGER, ease INTEGER, ivl INTEGER, lastIvl INTEGER, factor INTEGER, time INTEGER, type INTEGER);
      CREATE TABLE graves (usn INTEGER, oid INTEGER, type INTEGER, UNIQUE(oid, type));
    ''');
    database.execute("INSERT INTO col VALUES (123, 0, '{}')");
    final configId = Int64.parseInt('9007199254740997');
    final config = DeckConfig.defaults();
    config.inner.newPerDay = 37;
    config.inner.reviewsPerDay = 241;
    config.inner.buryNew = true;
    storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
      DeckConfig(id: configId, name: 'Shared', inner: config.inner),
    );
    final deckId = Int64.parseInt('9007199254740995');
    final deck = Deck(
      id: deckId,
      name: 'Exact',
      kind: NormalDeckKind(deck_proto.Deck_Normal(configId: configId)),
    );
    storage.decks.addOrUpdateDeckWithExistingId(deck);
    storage.decks.addOrUpdateDeckWithExistingId(
      Deck(
        id: Int64(12),
        name: 'Also shared',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: configId)),
      ),
    );
    storage.decks.addOrUpdateDeckWithExistingId(
      Deck(
        id: Int64(900),
        name: 'Filtered',
        kind: FilteredDeckKind(deck_proto.Deck_Filtered()),
      ),
    );
  });

  tearDown(() async => storage.close());

  test('timer options update the selected preset with undo and redo', () async {
    final deckId = Int64.parseInt('9007199254740995');
    final configId = storage.decks.getDeck(deckId)!.configId!;
    final before = storage.deckConfigs.getDeckConfig(configId)!;

    await storage.updateDeckOptions(
      deckId,
      newPerDay: before.inner.newPerDay,
      reviewsPerDay: before.inner.reviewsPerDay,
      questionActionCode: before.inner.questionAction.value,
      answerActionCode: before.inner.answerAction.value,
      secondsToShowQuestion: before.inner.secondsToShowQuestion,
      secondsToShowAnswer: before.inner.secondsToShowAnswer,
      waitForAudio: before.inner.waitForAudio,
      capAnswerTimeToSecs: 7200,
      showTimer: true,
      stopTimerOnAnswer: true,
    );

    var saved = storage.deckConfigs.getDeckConfig(configId)!.inner;
    expect(saved.capAnswerTimeToSecs, 7200);
    expect(saved.showTimer, isTrue);
    expect(saved.stopTimerOnAnswer, isTrue);
    expect(saved.buryNew, isTrue);
    await storage.undoLastCollectionOperation();
    saved = storage.deckConfigs.getDeckConfig(configId)!.inner;
    expect(saved.capAnswerTimeToSecs, before.inner.capAnswerTimeToSecs);
    expect(saved.showTimer, before.inner.showTimer);
    expect(saved.stopTimerOnAnswer, before.inner.stopTimerOnAnswer);
    await storage.redoLastCollectionOperation();
    saved = storage.deckConfigs.getDeckConfig(configId)!.inner;
    expect(saved.capAnswerTimeToSecs, 7200);
    expect(saved.showTimer, isTrue);
    expect(saved.stopTimerOnAnswer, isTrue);
  });

  test(
    'daily limits edit the exact shared preset and remain undoable',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;

      await storage.updateDeckDailyLimits(
        deckId,
        newPerDay: 0,
        reviewsPerDay: 9999,
      );

      var saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.newPerDay, 0);
      expect(saved.inner.reviewsPerDay, 9999);
      expect(saved.inner.buryNew, isTrue);
      expect(storage.decks.getDeck(Int64(12))!.configId, configId);
      expect(storage.canUndoCollectionOperation, isTrue);

      await storage.undoLastCollectionOperation();
      saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.newPerDay, before.inner.newPerDay);
      expect(saved.inner.reviewsPerDay, before.inner.reviewsPerDay);
      expect(saved.inner.buryNew, isTrue);
      await storage.redoLastCollectionOperation();
      expect(storage.deckConfigs.getDeckConfig(configId)!.inner.newPerDay, 0);
    },
  );

  test('deck and today limit overrides save with undo and redo', () async {
    final deckId = Int64.parseInt('9007199254740995');
    final beforeDeck = storage.decks.getDeck(deckId)!;
    final beforeNormal = (beforeDeck.kind as NormalDeckKind).value;
    final config = storage.deckConfigs.getDeckConfig(beforeDeck.configId!)!;
    final today = storage.timingTodayForNow().daysElapsed.toInt();

    await storage.updateDeckOptions(
      deckId,
      newPerDay: config.inner.newPerDay,
      reviewsPerDay: config.inner.reviewsPerDay,
      questionActionCode: config.inner.questionAction.value,
      answerActionCode: config.inner.answerAction.value,
      secondsToShowQuestion: config.inner.secondsToShowQuestion,
      secondsToShowAnswer: config.inner.secondsToShowAnswer,
      waitForAudio: config.inner.waitForAudio,
      updateDeckDailyLimitOverrides: true,
      deckNewLimit: 11,
      deckReviewLimit: null,
      todayNewLimit: 4,
      todayReviewLimit: 40,
    );

    var savedNormal =
        (storage.decks.getDeck(deckId)!.kind as NormalDeckKind).value;
    expect(savedNormal.newLimit, 11);
    expect(savedNormal.hasReviewLimit(), isFalse);
    expect(savedNormal.newLimitToday.limit, 4);
    expect(savedNormal.newLimitToday.today, today);
    expect(savedNormal.reviewLimitToday.limit, 40);
    expect(savedNormal.reviewLimitToday.today, today);
    expect(storage.deckConfigs.getDeckConfig(config.id)!.inner.buryNew, isTrue);

    await storage.undoLastCollectionOperation();
    savedNormal = (storage.decks.getDeck(deckId)!.kind as NormalDeckKind).value;
    expect(savedNormal.writeToBuffer(), beforeNormal.writeToBuffer());
    await storage.redoLastCollectionOperation();
    savedNormal = (storage.decks.getDeck(deckId)!.kind as NormalDeckKind).value;
    expect(savedNormal.newLimit, 11);
    expect(savedNormal.newLimitToday.today, today);
    expect(savedNormal.reviewLimitToday.limit, 40);

    await storage.updateDeckOptions(
      deckId,
      newPerDay: config.inner.newPerDay,
      reviewsPerDay: config.inner.reviewsPerDay,
      questionActionCode: config.inner.questionAction.value,
      answerActionCode: config.inner.answerAction.value,
      secondsToShowQuestion: config.inner.secondsToShowQuestion,
      secondsToShowAnswer: config.inner.secondsToShowAnswer,
      waitForAudio: config.inner.waitForAudio,
      updateDeckDailyLimitOverrides: true,
      deckDailyLimitOverridesDay: today + 1,
      deckNewLimit: 11,
      todayNewLimit: 4,
      todayReviewLimit: 40,
    );
    savedNormal = (storage.decks.getDeck(deckId)!.kind as NormalDeckKind).value;
    expect(savedNormal.newLimit, 11);
    expect(savedNormal.hasNewLimitToday(), isFalse);
    expect(savedNormal.hasReviewLimitToday(), isFalse);

    final savedDeck = storage.decks.getDeck(deckId)!;
    await expectLater(
      storage.updateDeckOptions(
        deckId,
        newPerDay: config.inner.newPerDay,
        reviewsPerDay: config.inner.reviewsPerDay,
        questionActionCode: config.inner.questionAction.value,
        answerActionCode: config.inner.answerAction.value,
        secondsToShowQuestion: config.inner.secondsToShowQuestion,
        secondsToShowAnswer: config.inner.secondsToShowAnswer,
        waitForAudio: config.inner.waitForAudio,
        updateDeckDailyLimitOverrides: true,
        deckNewLimit: 10000,
      ),
      throwsArgumentError,
    );
    expect(
      (storage.decks.getDeck(deckId)!.kind as NormalDeckKind).value
          .writeToBuffer(),
      (savedDeck.kind as NormalDeckKind).value.writeToBuffer(),
    );
  });

  test(
    'unchanged daily limit retry flushes a committed write without another undo step',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      failFlushCount = 1;

      Future<void> save() => storage.updateDeckDailyLimits(
        deckId,
        newPerDay: 40,
        reviewsPerDay: 242,
      );

      await expectLater(save(), throwsStateError);
      final generationAfterCommit = storage.collectionUndoGeneration;
      final committed = storage.deckConfigs.getDeckConfig(configId)!;
      await save();

      expect(storage.collectionUndoGeneration, generationAfterCommit);
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.mtimeSecs,
        committed.mtimeSecs,
      );
      expect(failFlushCount, 0);
    },
  );

  test('rejects invalid limits and filtered decks without writing', () async {
    final configId = Int64.parseInt('9007199254740997');
    final before = storage.deckConfigs.getDeckConfig(configId)!;
    await expectLater(
      storage.updateDeckDailyLimits(
        Int64.parseInt('9007199254740995'),
        newPerDay: 10000,
        reviewsPerDay: 5,
      ),
      throwsArgumentError,
    );
    await expectLater(
      storage.updateDeckDailyLimits(Int64(900), newPerDay: 5, reviewsPerDay: 5),
      throwsStateError,
    );
    expect(
      storage.deckConfigs.getDeckConfig(configId)!.inner.writeToBuffer(),
      before.inner.writeToBuffer(),
    );
  });

  test(
    'Auto Advance edits preserve other config and support undo and redo',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      await storage.updateDeckOptions(
        deckId,
        newPerDay: 42,
        reviewsPerDay: 240,
        questionActionCode: 1,
        answerActionCode: 3,
        secondsToShowQuestion: 1.25,
        secondsToShowAnswer: 4.5,
        waitForAudio: false,
      );

      var saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.newPerDay, 42);
      expect(saved.inner.reviewsPerDay, 240);
      expect(saved.inner.questionAction.value, 1);
      expect(saved.inner.answerAction.value, 3);
      expect(saved.inner.secondsToShowQuestion, 1.25);
      expect(saved.inner.secondsToShowAnswer, 4.5);
      expect(saved.inner.waitForAudio, isFalse);
      expect(saved.inner.buryNew, before.inner.buryNew);
      expect(saved.id, before.id);
      expect(saved.name, before.name);
      expect(saved.mtimeSecs, isNot(before.mtimeSecs));
      expect(saved.usn, -1);
      expect(storage.canUndoCollectionOperation, isTrue);

      await storage.undoLastCollectionOperation();
      saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.writeToBuffer(), before.inner.writeToBuffer());
      await storage.redoLastCollectionOperation();
      saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.questionAction.value, 1);
      expect(saved.inner.answerAction.value, 3);
      expect(saved.inner.secondsToShowQuestion, 1.25);
      expect(saved.inner.secondsToShowAnswer, 4.5);
      expect(saved.inner.waitForAudio, isFalse);
    },
  );

  test('audio options update only selected config and undo and redo', () async {
    final deckId = Int64.parseInt('9007199254740995');
    final configId = storage.decks.getDeck(deckId)!.configId!;
    final before = storage.deckConfigs.getDeckConfig(configId)!;
    final withUnknown = before.inner.deepCopy()
      ..mergeFromBuffer([
        0x90, 0x02, 99, // gather priority, field 34
        0x80, 0x02, 99, // sort order, field 32
      ]);
    storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
      DeckConfig(id: before.id, name: before.name, inner: withUnknown),
    );
    final unrelatedId = Int64(41);
    storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
      DeckConfig(
        id: unrelatedId,
        name: 'Unrelated audio preset',
        inner: DeckConfig.defaults().inner,
      ),
    );
    final unrelatedBefore = storage.deckConfigs.getDeckConfig(unrelatedId)!;
    await storage.updateDeckOptions(
      deckId,
      newPerDay: before.inner.newPerDay,
      reviewsPerDay: before.inner.reviewsPerDay,
      questionActionCode: before.inner.questionAction.value,
      answerActionCode: before.inner.answerAction.value,
      secondsToShowQuestion: before.inner.secondsToShowQuestion,
      secondsToShowAnswer: before.inner.secondsToShowAnswer,
      waitForAudio: before.inner.waitForAudio,
      disableAutoplay: true,
      skipQuestionWhenReplayingAnswer: true,
    );
    var saved = storage.deckConfigs.getDeckConfig(configId)!;
    expect(saved.inner.disableAutoplay, isTrue);
    expect(saved.inner.skipQuestionWhenReplayingAnswer, isTrue);
    expect(saved.inner.buryNew, before.inner.buryNew);
    expect(saved.inner.unknownFields.getField(34)?.varints.single.toInt(), 99);
    expect(saved.inner.unknownFields.getField(32)?.varints.single.toInt(), 99);
    expect(
      storage.deckConfigs.getDeckConfig(unrelatedId)!.toProto().writeToBuffer(),
      unrelatedBefore.toProto().writeToBuffer(),
    );
    await storage.undoLastCollectionOperation();
    saved = storage.deckConfigs.getDeckConfig(configId)!;
    expect(saved.inner.writeToBuffer(), withUnknown.writeToBuffer());
    await storage.redoLastCollectionOperation();
    saved = storage.deckConfigs.getDeckConfig(configId)!;
    expect(saved.inner.disableAutoplay, isTrue);
    expect(saved.inner.skipQuestionWhenReplayingAnswer, isTrue);
  });

  test(
    'learning steps and insertion order update only the selected preset and undo together',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      final unrelatedId = Int64(41);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: unrelatedId,
          name: 'Unrelated',
          inner: DeckConfig.defaults().inner,
        ),
      );
      final unrelatedBefore = storage.deckConfigs.getDeckConfig(unrelatedId)!;
      final steps = <double>[0.5, 2, 180];

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        learnSteps: steps,
        newCardInsertOrder: 1,
      );

      final saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.learnSteps, steps);
      expect(saved.inner.newCardInsertOrder.value, 1);
      expect(saved.inner.buryNew, before.inner.buryNew);
      expect(
        storage.deckConfigs
            .getDeckConfig(unrelatedId)!
            .toProto()
            .writeToBuffer(),
        unrelatedBefore.toProto().writeToBuffer(),
      );
      await storage.undoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      await storage.redoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.learnSteps,
        steps,
      );
      expect(
        storage.deckConfigs
            .getDeckConfig(configId)!
            .inner
            .newCardInsertOrder
            .value,
        1,
      );
    },
  );

  test(
    'display order fields update, undo, and redo as one preset transaction',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        newCardGatherPriority: 3,
        newCardSortOrder: 1,
        newMix: 2,
        interdayLearningMix: 1,
        reviewOrder: 11,
      );

      var saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.newCardGatherPriority.value, 3);
      expect(saved.inner.newCardSortOrder.value, 1);
      expect(saved.inner.newMix.value, 2);
      expect(saved.inner.interdayLearningMix.value, 1);
      expect(saved.inner.reviewOrder.value, 11);
      await storage.undoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      await storage.redoLastCollectionOperation();
      saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.newCardGatherPriority.value, 3);
      expect(saved.inner.newCardSortOrder.value, 1);
      expect(saved.inner.newMix.value, 2);
      expect(saved.inner.interdayLearningMix.value, 1);
      expect(saved.inner.reviewOrder.value, 11);
    },
  );

  test(
    'unknown display-order enums survive unrelated saves and clear only when edited',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      final unknown = before.inner.deepCopy()
        ..mergeFromBuffer([
          0x90, 0x02, 99, // gather priority, field 34
          0x80, 0x02, 99, // sort order, field 32
          0xf0, 0x01, 99, // new mix, field 30
          0xf8, 0x01, 99, // interday mix, field 31
          0x88, 0x02, 99, // review order, field 33
        ]);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(id: before.id, name: before.name, inner: unknown),
      );
      final withUnknown = storage.deckConfigs.getDeckConfig(configId)!;

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay + 1,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
      );
      var saved = storage.deckConfigs.getDeckConfig(configId)!.inner;
      for (final tag in [30, 31, 32, 33, 34]) {
        expect(saved.unknownFields.getField(tag)?.varints.single.toInt(), 99);
      }

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay + 1,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        newCardGatherPriority: 3,
      );
      saved = storage.deckConfigs.getDeckConfig(configId)!.inner;
      expect(saved.hasNewCardGatherPriority(), isTrue);
      expect(saved.newCardGatherPriority.value, 3);
      expect(saved.unknownFields.getField(34), isNull);
      for (final tag in [30, 31, 32, 33]) {
        expect(saved.unknownFields.getField(tag)?.varints.single.toInt(), 99);
      }
      expect(
        withUnknown.inner.unknownFields.getField(34)?.varints.single.toInt(),
        99,
      );
    },
  );

  test(
    'graduating intervals update only the selected preset and undo together',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      final unrelatedId = Int64(41);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: unrelatedId,
          name: 'Unrelated',
          inner: DeckConfig.defaults().inner,
        ),
      );
      final unrelatedBefore = storage.deckConfigs.getDeckConfig(unrelatedId)!;

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        graduatingIntervalGood: 0,
        graduatingIntervalEasy: 9999,
      );

      var saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.graduatingIntervalGood, 0);
      expect(saved.inner.graduatingIntervalEasy, 9999);
      expect(saved.inner.learnSteps, before.inner.learnSteps);
      expect(saved.inner.buryNew, before.inner.buryNew);
      expect(
        storage.deckConfigs
            .getDeckConfig(unrelatedId)!
            .toProto()
            .writeToBuffer(),
        unrelatedBefore.toProto().writeToBuffer(),
      );
      await storage.undoLastCollectionOperation();
      saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.toProto().writeToBuffer(), before.toProto().writeToBuffer());
      await storage.redoLastCollectionOperation();
      saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.graduatingIntervalGood, 0);
      expect(saved.inner.graduatingIntervalEasy, 9999);
    },
  );

  test(
    'lapse settings update only the shared preset and undo together',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      final unrelatedId = Int64(41);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: unrelatedId,
          name: 'Unrelated',
          inner: DeckConfig.defaults().inner,
        ),
      );
      final unrelatedBefore = storage.deckConfigs.getDeckConfig(unrelatedId)!;

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        relearnSteps: const [5, 20],
        minimumLapseInterval: 12,
        leechThreshold: 4,
        leechAction:
            config_proto.DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
      );

      var saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.relearnSteps, [5, 20]);
      expect(saved.inner.minimumLapseInterval, 12);
      expect(saved.inner.leechThreshold, 4);
      expect(
        saved.inner.leechAction,
        config_proto.DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
      );
      expect(saved.inner.buryNew, before.inner.buryNew);
      expect(saved.inner.learnSteps, before.inner.learnSteps);
      expect(
        storage.deckConfigs
            .getDeckConfig(unrelatedId)!
            .toProto()
            .writeToBuffer(),
        unrelatedBefore.toProto().writeToBuffer(),
      );

      await storage.undoLastCollectionOperation();
      saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.toProto().writeToBuffer(), before.toProto().writeToBuffer());
      await storage.redoLastCollectionOperation();
      saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.relearnSteps, [5, 20]);
      expect(saved.inner.leechThreshold, 4);

      await storage.writeCollectionConfig('fsrs', true);
      await storage.updateDeckOptions(
        deckId,
        newPerDay: saved.inner.newPerDay + 1,
        reviewsPerDay: saved.inner.reviewsPerDay,
        questionActionCode: saved.inner.questionAction.value,
        answerActionCode: saved.inner.answerAction.value,
        secondsToShowQuestion: saved.inner.secondsToShowQuestion,
        secondsToShowAnswer: saved.inner.secondsToShowAnswer,
        waitForAudio: saved.inner.waitForAudio,
      );
      saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.minimumLapseInterval, 12);
      expect(saved.inner.leechThreshold, 4);
      expect(saved.inner.relearnSteps, [5, 20]);
    },
  );

  test(
    'invalid lapse settings and failed preset writes roll back atomically',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      for (final invalid in [0, 10000]) {
        await expectLater(
          storage.updateDeckOptions(
            deckId,
            newPerDay: before.inner.newPerDay,
            reviewsPerDay: before.inner.reviewsPerDay,
            questionActionCode: before.inner.questionAction.value,
            answerActionCode: before.inner.answerAction.value,
            secondsToShowQuestion: before.inner.secondsToShowQuestion,
            secondsToShowAnswer: before.inner.secondsToShowAnswer,
            waitForAudio: before.inner.waitForAudio,
            leechThreshold: invalid,
          ),
          throwsArgumentError,
        );
      }
      expect(storage.canUndoCollectionOperation, isFalse);

      database.execute(
        "CREATE TRIGGER fail_lapse_config BEFORE UPDATE ON deck_config WHEN new.id = ${configId.toInt()} BEGIN SELECT RAISE(ABORT, 'blocked'); END",
      );
      await expectLater(
        storage.updateDeckOptions(
          deckId,
          newPerDay: before.inner.newPerDay,
          reviewsPerDay: before.inner.reviewsPerDay,
          questionActionCode: before.inner.questionAction.value,
          answerActionCode: before.inner.answerAction.value,
          secondsToShowQuestion: before.inner.secondsToShowQuestion,
          secondsToShowAnswer: before.inner.secondsToShowAnswer,
          waitForAudio: before.inner.waitForAudio,
          relearnSteps: const [7],
        ),
        throwsA(isA<Exception>()),
      );
      database.execute('DROP TRIGGER fail_lapse_config');
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      expect(storage.canUndoCollectionOperation, isFalse);
    },
  );

  test(
    'invalid graduating intervals leave preset and undo history untouched',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      for (final invalid in [-1, 10000]) {
        await expectLater(
          storage.updateDeckOptions(
            deckId,
            newPerDay: before.inner.newPerDay,
            reviewsPerDay: before.inner.reviewsPerDay,
            questionActionCode: before.inner.questionAction.value,
            answerActionCode: before.inner.answerAction.value,
            secondsToShowQuestion: before.inner.secondsToShowQuestion,
            secondsToShowAnswer: before.inner.secondsToShowAnswer,
            waitForAudio: before.inner.waitForAudio,
            graduatingIntervalGood: invalid,
          ),
          throwsArgumentError,
        );
      }
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.toProto().writeToBuffer(),
        before.toProto().writeToBuffer(),
      );
      expect(storage.canUndoCollectionOperation, isFalse);
    },
  );

  test('FSRS option saves retain stored graduating intervals', () async {
    final deckId = Int64.parseInt('9007199254740995');
    final configId = storage.decks.getDeck(deckId)!.configId!;
    final original = storage.deckConfigs.getDeckConfig(configId)!;
    storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
      DeckConfig(
        id: original.id,
        name: original.name,
        mtimeSecs: original.mtimeSecs,
        usn: original.usn,
        inner: original.inner.deepCopy()
          ..graduatingIntervalGood = 10000
          ..graduatingIntervalEasy = 12000,
      ),
    );
    final before = storage.deckConfigs.getDeckConfig(configId)!;
    expect(before.inner.graduatingIntervalGood, 10000);
    expect(before.inner.graduatingIntervalEasy, 12000);
    await storage.writeCollectionConfig('fsrs', true);

    await storage.updateDeckOptions(
      deckId,
      newPerDay: before.inner.newPerDay + 1,
      reviewsPerDay: before.inner.reviewsPerDay,
      questionActionCode: before.inner.questionAction.value,
      answerActionCode: before.inner.answerAction.value,
      secondsToShowQuestion: before.inner.secondsToShowQuestion,
      secondsToShowAnswer: before.inner.secondsToShowAnswer,
      waitForAudio: before.inner.waitForAudio,
      graduatingIntervalGood: 0,
      graduatingIntervalEasy: 9999,
    );

    final saved = storage.deckConfigs.getDeckConfig(configId)!;
    expect(saved.inner.newPerDay, before.inner.newPerDay + 1);
    expect(
      saved.inner.graduatingIntervalGood,
      before.inner.graduatingIntervalGood,
    );
    expect(
      saved.inner.graduatingIntervalEasy,
      before.inner.graduatingIntervalEasy,
    );
  });

  test(
    'FSRS option saves preserve hidden SM-2 modifiers and save max interval',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final original = storage.deckConfigs.getDeckConfig(configId)!;
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: original.id,
          name: original.name,
          mtimeSecs: original.mtimeSecs,
          usn: original.usn,
          inner: original.inner.deepCopy()
            ..initialEase = 3.3
            ..easyMultiplier = 1.8
            ..intervalMultiplier = 1.4
            ..hardMultiplier = 1.1
            ..lapseMultiplier = 0.4,
        ),
      );
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      await storage.writeCollectionConfig('fsrs', true);

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay + 1,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        maximumReviewInterval: 12000,
        initialEase: 4.2,
        easyMultiplier: 2.5,
        intervalMultiplier: 0.7,
        hardMultiplier: 0.8,
        lapseMultiplier: 0.9,
      );

      final saved = storage.deckConfigs.getDeckConfig(configId)!.inner;
      expect(saved.maximumReviewInterval, 12000);
      expect(saved.initialEase, closeTo(3.3, 0.000001));
      expect(saved.easyMultiplier, closeTo(1.8, 0.000001));
      expect(saved.intervalMultiplier, closeTo(1.4, 0.000001));
      expect(saved.hardMultiplier, closeTo(1.1, 0.000001));
      expect(saved.lapseMultiplier, closeTo(0.4, 0.000001));
    },
  );

  test('advanced setting write failure rolls back the selected preset', () async {
    final deckId = Int64.parseInt('9007199254740995');
    final configId = storage.decks.getDeck(deckId)!.configId!;
    final before = storage.deckConfigs.getDeckConfig(configId)!;
    await storage.executeBatch(
      "CREATE TRIGGER fail_advanced_options BEFORE UPDATE ON deck_config "
      "WHEN new.id = ${configId.toInt()} BEGIN SELECT RAISE(ABORT, 'blocked'); END",
    );

    await expectLater(
      storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        maximumReviewInterval: 12000,
        initialEase: 3.2,
        historicalRetention: 0.88,
      ),
      throwsA(isA<Exception>()),
    );

    await storage.executeBatch('DROP TRIGGER fail_advanced_options');
    expect(
      storage.deckConfigs.getDeckConfig(configId)!.toProto().writeToBuffer(),
      before.toProto().writeToBuffer(),
    );
    expect(storage.canUndoCollectionOperation, isFalse);
  });

  test(
    'untouched unknown insertion-order values survive option saves',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final config = storage.deckConfigs.getDeckConfig(configId)!;
      config.inner.clearNewCardInsertOrder();
      config.inner.mergeFromBuffer(const [0xa0, 0x01, 0x63]);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(config);
      final before = storage.deckConfigs.getDeckConfig(configId)!;

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay + 1,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
      );

      final saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.writeToBuffer(), containsAll([0xa0, 0x01, 0x63]));
      expect(saved.inner.newPerDay, before.inner.newPerDay + 1);

      await storage.updateDeckOptions(
        deckId,
        newPerDay: saved.inner.newPerDay,
        reviewsPerDay: saved.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        newCardInsertOrder: 0,
      );
      final replaced = storage.deckConfigs.getDeckConfig(configId)!;
      expect(replaced.inner.unknownFields.getField(20), isNull);
      expect(replaced.inner.hasNewCardInsertOrder(), isTrue);
      expect(replaced.inner.newCardInsertOrder.value, 0);
    },
  );

  test(
    'deck options save computed FSRS parameters with undo and redo',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      final computed = List<double>.filled(21, 1)..[0] = 1.125;
      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        fsrsParameters: computed,
      );

      final saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(saved.inner.fsrsParams6, computed);
      expect(storage.canUndoCollectionOperation, isTrue);
      await storage.undoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.fsrsParams6,
        before.inner.fsrsParams6,
      );
      await storage.redoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.fsrsParams6,
        computed,
      );
    },
  );

  test(
    'deck options save parameter search on the selected preset with undo and redo',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: Int64(901),
          name: 'Other',
          inner: DeckConfig.defaults().inner..paramSearch = 'tag:untouched',
        ),
      );
      const search = 'tag:language -is:suspended';
      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        fsrsParamSearch: search,
      );

      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.paramSearch,
        search,
      );
      expect(
        storage.deckConfigs.getDeckConfig(Int64(901))!.inner.paramSearch,
        'tag:untouched',
      );
      expect(storage.canUndoCollectionOperation, isTrue);
      await storage.undoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.paramSearch,
        before.inner.paramSearch,
      );
      await storage.redoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.paramSearch,
        search,
      );

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        fsrsParamSearch: '',
      );
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.paramSearch,
        '',
      );
    },
  );

  test(
    'deck options save shared desired retention on the exact preset as Float32',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      final otherId = Int64(901);
      final other = DeckConfig(
        id: otherId,
        name: 'Other',
        inner: DeckConfig.defaults().inner,
      );
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(other);
      final otherBefore = storage.deckConfigs.getDeckConfig(otherId)!;

      for (final retention in [0.70, 0.99]) {
        await storage.updateDeckOptions(
          deckId,
          newPerDay: before.inner.newPerDay,
          reviewsPerDay: before.inner.reviewsPerDay,
          questionActionCode: before.inner.questionAction.value,
          answerActionCode: before.inner.answerAction.value,
          secondsToShowQuestion: before.inner.secondsToShowQuestion,
          secondsToShowAnswer: before.inner.secondsToShowAnswer,
          waitForAudio: before.inner.waitForAudio,
          desiredRetention: retention,
        );
        final saved = storage.deckConfigs.getDeckConfig(configId)!;
        final data = ByteData(4)..setFloat32(0, retention);
        expect(saved.inner.desiredRetention, data.getFloat32(0));
        expect(saved.inner.newPerDay, before.inner.newPerDay);
        expect(saved.inner.reviewsPerDay, before.inner.reviewsPerDay);
        expect(
          storage.deckConfigs.getDeckConfig(otherId)!.inner.writeToBuffer(),
          otherBefore.inner.writeToBuffer(),
        );
      }
      final beforeInvalid = storage.deckConfigs.getDeckConfig(configId)!;
      for (final retention in [0.699, 0.991, double.nan, double.infinity]) {
        await expectLater(
          storage.updateDeckOptions(
            deckId,
            newPerDay: before.inner.newPerDay,
            reviewsPerDay: before.inner.reviewsPerDay,
            questionActionCode: before.inner.questionAction.value,
            answerActionCode: before.inner.answerAction.value,
            secondsToShowQuestion: before.inner.secondsToShowQuestion,
            secondsToShowAnswer: before.inner.secondsToShowAnswer,
            waitForAudio: before.inner.waitForAudio,
            desiredRetention: retention,
          ),
          throwsArgumentError,
        );
        expect(
          storage.deckConfigs.getDeckConfig(configId)!.inner.writeToBuffer(),
          beforeInvalid.inner.writeToBuffer(),
        );
      }
      expect(storage.canUndoCollectionOperation, isTrue);
      await storage.undoLastCollectionOperation();
      final float32Minimum = ByteData(4)..setFloat32(0, 0.70);
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.desiredRetention,
        float32Minimum.getFloat32(0),
      );
      await storage.undoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.desiredRetention,
        before.inner.desiredRetention,
      );
      await storage.redoLastCollectionOperation();
      await storage.redoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.desiredRetention,
        (ByteData(4)..setFloat32(0, 0.99)).getFloat32(0),
      );
    },
  );

  test(
    'deck options save historical retention on the selected preset',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      await storage.writeCollectionConfig('fsrs', true);
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: before.id,
          name: before.name,
          inner: before.inner.deepCopy()
            ..historicalRetention = 0.82
            ..initialEase = 3.3,
        ),
      );
      final selectedBefore = storage.deckConfigs.getDeckConfig(configId)!;
      final other = DeckConfig(
        id: Int64(901),
        name: 'Other historical retention',
        inner: DeckConfig.defaults().inner..historicalRetention = 0.82,
      );
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(other);
      final otherBefore = storage.deckConfigs.getDeckConfig(other.id)!;

      await storage.updateDeckOptions(
        deckId,
        newPerDay: before.inner.newPerDay,
        reviewsPerDay: before.inner.reviewsPerDay,
        questionActionCode: before.inner.questionAction.value,
        answerActionCode: before.inner.answerAction.value,
        secondsToShowQuestion: before.inner.secondsToShowQuestion,
        secondsToShowAnswer: before.inner.secondsToShowAnswer,
        waitForAudio: before.inner.waitForAudio,
        historicalRetention: 0.83,
      );
      final saved = storage.deckConfigs.getDeckConfig(configId)!;
      expect(
        saved.inner.historicalRetention,
        (ByteData(4)..setFloat32(0, 0.83)).getFloat32(0),
      );
      expect(saved.inner.newPerDay, selectedBefore.inner.newPerDay);
      expect(
        saved.inner.desiredRetention,
        selectedBefore.inner.desiredRetention,
      );
      expect(saved.inner.initialEase, closeTo(3.3, 0.000001));
      expect(
        storage.deckConfigs.getDeckConfig(other.id)!.inner.writeToBuffer(),
        otherBefore.inner.writeToBuffer(),
      );

      await storage.undoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.historicalRetention,
        selectedBefore.inner.historicalRetention,
      );
      await storage.redoLastCollectionOperation();
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.historicalRetention,
        (ByteData(4)..setFloat32(0, 0.83)).getFloat32(0),
      );
    },
  );

  test(
    'deck options save and clear desired retention on only the selected deck',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final config = storage.deckConfigs.getDeckConfig(configId)!;
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
        DeckConfig(
          id: config.id,
          name: config.name,
          inner: config.inner.deepCopy()..desiredRetention = 0.9,
        ),
      );
      final sharedConfigBefore = storage.deckConfigs.getDeckConfig(configId)!;
      final selected = storage.decks.getDeck(deckId)!;
      storage.decks.updateDeck(
        Deck(
          id: selected.id,
          name: selected.name,
          kind: NormalDeckKind(
            (selected.kind as NormalDeckKind).value.deepCopy()
              ..desiredRetention = 0.87,
          ),
        ),
      );
      final beforeOther = storage.decks.getDeck(Int64(12))!;

      Future<void> saveDeckRetention(double? value) =>
          storage.updateDeckOptions(
            deckId,
            newPerDay: config.inner.newPerDay,
            reviewsPerDay: config.inner.reviewsPerDay,
            questionActionCode: config.inner.questionAction.value,
            answerActionCode: config.inner.answerAction.value,
            secondsToShowQuestion: config.inner.secondsToShowQuestion,
            secondsToShowAnswer: config.inner.secondsToShowAnswer,
            waitForAudio: config.inner.waitForAudio,
            updateDeckDesiredRetention: true,
            deckDesiredRetention: value,
          );

      await saveDeckRetention(0.95);
      var updated = storage.decks.getDeck(deckId)!;
      expect(
        (updated.kind as NormalDeckKind).value.desiredRetention,
        closeTo(0.95, 0.000001),
      );
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.desiredRetention,
        closeTo(0.9, 0.000001),
      );
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.toProto().writeToBuffer(),
        sharedConfigBefore.toProto().writeToBuffer(),
      );
      expect(
        storage.decks.getDeck(Int64(12))!.toProto().writeToBuffer(),
        beforeOther.toProto().writeToBuffer(),
      );

      await storage.undoLastCollectionOperation();
      updated = storage.decks.getDeck(deckId)!;
      expect(
        (updated.kind as NormalDeckKind).value.desiredRetention,
        closeTo(0.87, 0.000001),
      );
      await storage.redoLastCollectionOperation();
      updated = storage.decks.getDeck(deckId)!;
      expect(
        (updated.kind as NormalDeckKind).value.desiredRetention,
        closeTo(0.95, 0.000001),
      );

      await saveDeckRetention(null);
      updated = storage.decks.getDeck(deckId)!;
      expect(
        (updated.kind as NormalDeckKind).value.hasDesiredRetention(),
        isFalse,
      );
      expect(
        updated.effectiveDesiredRetention(config.inner),
        closeTo(0.9, 0.000001),
      );
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.desiredRetention,
        closeTo(0.9, 0.000001),
      );
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.toProto().writeToBuffer(),
        sharedConfigBefore.toProto().writeToBuffer(),
      );

      await expectLater(saveDeckRetention(0.699), throwsArgumentError);
      expect(
        storage.decks.getDeck(deckId)!.toProto().writeToBuffer(),
        updated.toProto().writeToBuffer(),
      );
    },
  );

  test(
    'deck options save every Core FSRS vector length on assigned preset',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final selected = storage.deckConfigs.getDeckConfig(configId)!;
      final selectedInner = selected.inner.deepCopy()
        ..fsrsParams4.addAll(List<double>.filled(17, 4.5))
        ..fsrsParams5.addAll(List<double>.filled(19, 5.5));
      final selectedBefore = DeckConfig(
        id: selected.id,
        name: selected.name,
        mtimeSecs: selected.mtimeSecs,
        usn: selected.usn,
        inner: selectedInner,
      );
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(selectedBefore);
      final otherId = Int64(901);
      final otherInner = DeckConfig.defaults().inner
        ..fsrsParams6.addAll(List<double>.filled(21, 3.25));
      final otherBefore = DeckConfig(
        id: otherId,
        name: 'Unrelated preset',
        inner: otherInner,
      );
      storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(otherBefore);

      for (final length in [0, 17, 19, 21]) {
        final parameters = List<double>.generate(
          length,
          (index) => 0.123456789123 + index,
        );
        await storage.updateDeckOptions(
          deckId,
          newPerDay: selectedBefore.inner.newPerDay,
          reviewsPerDay: selectedBefore.inner.reviewsPerDay,
          questionActionCode: selectedBefore.inner.questionAction.value,
          answerActionCode: selectedBefore.inner.answerAction.value,
          secondsToShowQuestion: selectedBefore.inner.secondsToShowQuestion,
          secondsToShowAnswer: selectedBefore.inner.secondsToShowAnswer,
          waitForAudio: selectedBefore.inner.waitForAudio,
          fsrsParameters: parameters,
        );
        final saved = storage.deckConfigs.getDeckConfig(configId)!;
        expect(saved.inner.fsrsParams6, hasLength(length));
        if (length == 0) {
          expect(saved.inner.fsrsParams5, isEmpty);
          expect(saved.inner.fsrsParams4, isEmpty);
          expect(saved.fsrsParams, isEmpty);
        }
        for (var index = 0; index < length; index++) {
          expect(
            saved.inner.fsrsParams6[index],
            (Float32List(1)..[0] = parameters[index])[0],
          );
        }
        expect(
          storage.deckConfigs.getDeckConfig(otherId)!.inner.writeToBuffer(),
          otherBefore.inner.writeToBuffer(),
        );
      }

      for (final invalid in [
        List<double>.filled(18, 1),
        [double.nan, ...List<double>.filled(16, 1)],
        [double.infinity, ...List<double>.filled(16, 1)],
        [double.maxFinite, ...List<double>.filled(16, 1)],
      ]) {
        await expectLater(
          storage.updateDeckOptions(
            deckId,
            newPerDay: selectedBefore.inner.newPerDay,
            reviewsPerDay: selectedBefore.inner.reviewsPerDay,
            questionActionCode: selectedBefore.inner.questionAction.value,
            answerActionCode: selectedBefore.inner.answerAction.value,
            secondsToShowQuestion: selectedBefore.inner.secondsToShowQuestion,
            secondsToShowAnswer: selectedBefore.inner.secondsToShowAnswer,
            waitForAudio: selectedBefore.inner.waitForAudio,
            fsrsParameters: invalid,
          ),
          throwsArgumentError,
        );
      }
    },
  );

  test(
    'computed FSRS save retries flush and rejects invalid vectors',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs.getDeckConfig(configId)!;
      final computed = List<double>.filled(21, 1)..[0] = 1.25;
      Future<void> save({List<double>? parameters}) =>
          storage.updateDeckOptions(
            deckId,
            newPerDay: before.inner.newPerDay,
            reviewsPerDay: before.inner.reviewsPerDay,
            questionActionCode: before.inner.questionAction.value,
            answerActionCode: before.inner.answerAction.value,
            secondsToShowQuestion: before.inner.secondsToShowQuestion,
            secondsToShowAnswer: before.inner.secondsToShowAnswer,
            waitForAudio: before.inner.waitForAudio,
            fsrsParameters: parameters,
          );
      for (final invalid in [
        List<double>.filled(20, 1),
        [...List<double>.filled(20, 1), double.nan],
      ]) {
        await expectLater(save(parameters: invalid), throwsArgumentError);
      }
      failFlushCount = 1;
      await expectLater(save(parameters: computed), throwsStateError);
      final generationAfterCommit = storage.collectionUndoGeneration;
      await save(parameters: computed);
      expect(storage.collectionUndoGeneration, generationAfterCommit);
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.fsrsParams6,
        computed,
      );
    },
  );

  test('default values stay absent when saving daily limits', () async {
    final configId = Int64(901);
    final deckId = Int64(902);
    storage.deckConfigs.addOrUpdateDeckConfigWithExistingId(
      DeckConfig(
        id: configId,
        name: 'Sparse preset',
        inner: config_proto.DeckConfig_Config(newPerDay: 12, reviewsPerDay: 34),
      ),
    );
    storage.decks.addOrUpdateDeckWithExistingId(
      Deck(
        id: deckId,
        name: 'Sparse deck',
        kind: NormalDeckKind(deck_proto.Deck_Normal(configId: configId)),
      ),
    );
    await storage.updateDeckOptions(
      deckId,
      newPerDay: 13,
      reviewsPerDay: 34,
      questionActionCode: 0,
      answerActionCode: 0,
      secondsToShowQuestion: 0,
      secondsToShowAnswer: 0,
      waitForAudio: true,
    );
    final saved = storage.deckConfigs.getDeckConfig(configId)!.inner;
    expect(saved.hasQuestionAction(), isFalse);
    expect(saved.hasAnswerAction(), isFalse);
    expect(saved.hasSecondsToShowQuestion(), isFalse);
    expect(saved.hasSecondsToShowAnswer(), isFalse);
    expect(saved.hasWaitForAudio(), isFalse);
  });

  test(
    'unchanged retry flushes committed values without a second undo step',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      failFlushCount = 1;
      Future<void> save() => storage.updateDeckOptions(
        deckId,
        newPerDay: 40,
        reviewsPerDay: 241,
        questionActionCode: 1,
        answerActionCode: 2,
        secondsToShowQuestion: 1.2,
        secondsToShowAnswer: 3.1,
        waitForAudio: false,
      );
      await expectLater(save(), throwsStateError);
      final generationAfterCommit = storage.collectionUndoGeneration;
      await save();
      expect(storage.collectionUndoGeneration, generationAfterCommit);
      expect(
        storage.deckConfigs
            .getDeckConfig(Int64.parseInt('9007199254740997'))!
            .inner
            .questionAction
            .value,
        1,
      );
      expect(
        storage.deckConfigs
            .getDeckConfig(Int64.parseInt('9007199254740997'))!
            .inner
            .secondsToShowQuestion,
        closeTo(1.2, 0.000001),
      );
      expect(failFlushCount, 0);
    },
  );

  test(
    'Deck Options saves global custom scheduling as an undoable collection value',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final config = storage.deckConfigs.getDeckConfig(configId)!.inner;
      final configBefore = config.writeToBuffer();
      const script = 'if (card.reps > 2) {\n  return "again";\n}\n';

      await storage.updateDeckOptions(
        deckId,
        newPerDay: config.newPerDay,
        reviewsPerDay: config.reviewsPerDay,
        questionActionCode: config.questionAction.value,
        answerActionCode: config.answerAction.value,
        secondsToShowQuestion: config.secondsToShowQuestion,
        secondsToShowAnswer: config.secondsToShowAnswer,
        waitForAudio: config.waitForAudio,
        cardStateCustomizer: script,
      );

      expect(storage.readCollectionConfig('cardStateCustomizer'), script);
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.writeToBuffer(),
        configBefore,
      );
      final savedGeneration = storage.collectionUndoGeneration;
      await storage.undoLastCollectionOperation();
      expect(storage.readCollectionConfig('cardStateCustomizer'), isNull);
      expect(storage.collectionUndoGeneration, greaterThan(savedGeneration));
      await storage.redoLastCollectionOperation();
      expect(storage.readCollectionConfig('cardStateCustomizer'), script);
    },
  );

  test(
    'rejects invalid Auto Advance values and filtered decks without writing',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final configId = storage.decks.getDeck(deckId)!.configId!;
      final before = storage.deckConfigs
          .getDeckConfig(configId)!
          .inner
          .writeToBuffer();
      Future<void> save({
        Int64? target,
        int questionActionCode = 0,
        double secondsToShowQuestion = 0,
      }) => storage.updateDeckOptions(
        target ?? deckId,
        newPerDay: 37,
        reviewsPerDay: 241,
        questionActionCode: questionActionCode,
        answerActionCode: 0,
        secondsToShowQuestion: secondsToShowQuestion,
        secondsToShowAnswer: 0,
        waitForAudio: true,
      );
      await expectLater(save(questionActionCode: 9), throwsArgumentError);
      await expectLater(save(secondsToShowQuestion: -0.1), throwsArgumentError);
      await expectLater(save(target: Int64(900)), throwsStateError);
      expect(
        storage.deckConfigs.getDeckConfig(configId)!.inner.writeToBuffer(),
        before,
      );
    },
  );

  test(
    'today queue extensions preserve selected deck values and undo/redo',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final today = storage.timingTodayForNow().daysElapsed;
      final deck = storage.decks.getDeck(deckId)!;
      final common = deck.common.deepCopy()
        ..lastDayStudied = today
        ..newStudied = 4
        ..reviewStudied = 9;
      final original = Deck(
        id: deck.id,
        name: deck.name,
        common: common,
        kind: NormalDeckKind(
          deck_proto.Deck_Normal(configId: deck.configId!)
            ..extendNew = 2
            ..extendReview = 3,
        ),
      );
      storage.decks.updateDeck(original);

      await storage.extendCustomStudyLimits(deckId, newDelta: 7);
      var changed = storage.decks.getDeck(deckId)!;
      expect(changed.common.newStudied, -3);
      expect(changed.common.reviewStudied, 9);
      expect((changed.kind as NormalDeckKind).value.extendNew, 7);
      expect((changed.kind as NormalDeckKind).value.extendReview, 3);
      expect(storage.decks.getDeck(Int64(12))!.common.newStudied, 0);

      await storage.undoLastCollectionOperation();
      changed = storage.decks.getDeck(deckId)!;
      expect(changed.common.newStudied, 4);
      expect((changed.kind as NormalDeckKind).value.extendNew, 2);
      await storage.redoLastCollectionOperation();
      expect(storage.decks.getDeck(deckId)!.common.newStudied, -3);
    },
  );

  test(
    "zero is a no-op; negative values reduce today available queue only",
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final today = storage.timingTodayForNow().daysElapsed;
      final deck = storage.decks.getDeck(deckId)!;
      final original = Deck(
        id: deck.id,
        name: deck.name,
        common: deck_proto.Deck_Common(
          lastDayStudied: today,
          newStudied: 5,
          reviewStudied: 6,
        ),
        kind: NormalDeckKind(
          deck_proto.Deck_Normal(configId: deck.configId!)..extendNew = 2,
        ),
      );
      storage.decks.updateDeck(original);
      await storage.extendCustomStudyLimits(deckId, newDelta: 0);
      expect(storage.canUndoCollectionOperation, isFalse);
      await storage.extendCustomStudyLimits(deckId, newDelta: -3);
      final changed = storage.decks.getDeck(deckId)!;
      expect(changed.common.newStudied, 8);
      expect((changed.kind as NormalDeckKind).value.extendNew, 2);
    },
  );

  test(
    'queue defaults separate selected deck counts from child counts',
    () async {
      final deckId = Int64.parseInt('9007199254740995');
      final childId = Int64.parseInt('9007199254740996');
      storage.decks.addOrUpdateDeckWithExistingId(
        Deck(
          id: childId,
          name: 'Exact::Child',
          kind: NormalDeckKind(
            deck_proto.Deck_Normal(
              configId: storage.decks.getDeck(deckId)!.configId!,
            ),
          ),
        ),
      );
      final today = storage.timingTodayForNow().daysElapsed;
      database.execute('INSERT INTO config VALUES (?, -1, 0, ?)', [
        'lastUnburied',
        '[${today}]'.codeUnits,
      ]);
      database.execute(
        'INSERT INTO cards (id,nid,did,type,queue,due) VALUES (1,1,?,0,0,0)',
        [deckId.toInt()],
      );
      database.execute(
        'INSERT INTO cards (id,nid,did,type,queue,due) VALUES (2,2,?,2,2,?)',
        [deckId.toInt(), today],
      );
      database.execute(
        'INSERT INTO cards (id,nid,did,type,queue,due) VALUES (3,3,?,0,0,0)',
        [childId.toInt()],
      );
      database.execute(
        'INSERT INTO cards (id,nid,did,type,queue,due) VALUES (4,4,?,2,2,?)',
        [childId.toInt(), today],
      );
      final defaults = await storage.customStudyLimitDefaults(deckId);
      expect(defaults.availableNew, 1);
      expect(defaults.availableReview, 1);
      expect(defaults.availableNewInChildren, 1);
      expect(defaults.availableReviewInChildren, 1);
      expect(defaults.extendNew, 0);
      expect(defaults.extendReview, 0);
    },
  );

  test('failed queue extension rolls back deck state and undo history', () async {
    final deckId = Int64.parseInt('9007199254740995');
    final before = storage.decks.getDeck(deckId)!;
    database.execute(
      "CREATE TRIGGER fail_deck_replace BEFORE UPDATE ON decks WHEN new.id = ${deckId.toInt()} BEGIN SELECT RAISE(ABORT, 'blocked'); END",
    );
    await expectLater(
      storage.extendCustomStudyLimits(deckId, newDelta: 4),
      throwsA(anything),
    );
    database.execute('DROP TRIGGER fail_deck_replace');
    final after = storage.decks.getDeck(deckId)!;
    expect(after.common.writeToBuffer(), before.common.writeToBuffer());
    expect(
      (after.kind as NormalDeckKind).value.writeToBuffer(),
      (before.kind as NormalDeckKind).value.writeToBuffer(),
    );
    expect(storage.canUndoCollectionOperation, isFalse);
  });

  test('retrying a committed limit save flushes unchanged values', () async {
    final deckId = Int64.parseInt('9007199254740995');
    failFlushCount = 1;

    await expectLater(
      storage.updateDeckDailyLimits(deckId, newPerDay: 42, reviewsPerDay: 250),
      throwsStateError,
    );
    expect(storage.canUndoCollectionOperation, isTrue);
    expect(
      storage.deckConfigs
          .getDeckConfig(Int64.parseInt('9007199254740997'))!
          .inner
          .newPerDay,
      42,
    );
    final flushesBeforeRetry = flushCount;

    await storage.updateDeckDailyLimits(
      deckId,
      newPerDay: 42,
      reviewsPerDay: 250,
    );

    expect(flushCount, flushesBeforeRetry + 1);
    expect(storage.canUndoCollectionOperation, isTrue);
  });
}
