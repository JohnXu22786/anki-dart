// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2027 John Tsui

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:crypto/crypto.dart';
import 'package:fixnum/fixnum.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:sqlite3/common.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

// Native physical SQLite acceptance. The fault driver supplies only the
// acknowledgement callback; its connection and media are the real native
// driver, and no Core RPC, Flutter UI or physical disk fault is simulated.
final _created = DateTime.utc(2026, 5, 8, 12);
final _now = DateTime.utc(2026, 5, 9, 12);
int get _nowMillis => _now.millisecondsSinceEpoch;
int get _nowSecs => _nowMillis ~/ 1000;
final _oldMod = _created.millisecondsSinceEpoch ~/ 1000;
final _reviewId = _created.millisecondsSinceEpoch + 1000;
const _tables = [
  'cards',
  'col',
  'config',
  'deck_config',
  'decks',
  'fields',
  'graves',
  'notes',
  'notetypes',
  'revlog',
  'tags',
  'templates',
];
const _trigger = 'fixture_late_history_abort';

enum _AckFault { none, optimize, committed }

void main() {
  test(
    'physical database check healthy no-op preserves both history heads',
    () async {
      await _withPair(
        corrupt: false,
        body: (a, b, before, other) async {
          final history = await a.makeHistory(before);
          final held = a.history();
          final live = a.snapshot();
          final progress = <DatabaseCheckProgress>[];
          final result = await a.check(progress);
          _expectResult(result, repaired: false);
          _expectStages(progress);
          a.expectCheckTrace(committed: true);
          expect(a.flushes, hasLength(2));
          a.expectAcknowledgements(repaired: false, committed: true);
          expect(a.flushes.first.raw, live);
          expect(a.snapshot(), live);
          expect(a.history(), held);
          await a.replayHistory(history, live);
          await a.close();
          expect(await a.cold(), live);
          expect(await b.cold(), other);
        },
      );
    },
  );

  test(
    'physical database check repairs exact card and revlog cells then cold no-op',
    () async {
      await _withPair(
        corrupt: true,
        body: (a, b, before, other) async {
          await a.makeHistory(before);
          final held = a.history();
          final live = a.snapshot();
          final expected = a.repaired(live);
          final progress = <DatabaseCheckProgress>[];
          final result = await a.check(progress);
          _expectResult(result, repaired: true);
          _expectStages(progress);
          a.expectCheckTrace(committed: true);
          a.expectAcknowledgements(repaired: true, committed: true);
          expect(a.flushes.first.raw, live);
          expect(a.snapshot(), expected);
          expect(a.history().$1, isFalse);
          expect(a.history().$2, isFalse);
          expect(a.history().$6, held.$6 + 1);
          await a.assertTyped(repaired: true);
          await a.expectMedia();
          await a.close();
          expect(await a.cold(), expected);
          expect(await b.cold(), other);
          await a.open();
          final fresh = a.history();
          _expectResult(
            await a.check(<DatabaseCheckProgress>[]),
            repaired: false,
          );
          expect(a.history(), fresh);
          expect(a.snapshot(), expected);
          await a.assertTyped(repaired: true);
          await a.close();
          expect(await a.cold(), expected);
        },
      );
    },
  );

  test(
    'physical late real revlog trigger rolls earlier card repair back',
    () async {
      await _withPair(
        corrupt: true,
        lateTrigger: true,
        body: (a, b, before, other) async {
          final history = await a.makeHistory(before);
          final held = a.history();
          final live = a.snapshot();
          final progress = <DatabaseCheckProgress>[];
          var sawEarlierCardRepair = false;
          await expectLater(
            a.check(
              progress,
              onProgress: (event) {
                if (event.stage == DatabaseCheckStage.history) {
                  expect(a.db.autocommit, isFalse);
                  expect(a.cardInterval(), 0);
                  expect(a.revlogInterval(), 1.5);
                  sawEarlierCardRepair = true;
                }
              },
            ),
            throwsA(
              isA<SqliteException>().having(
                (error) => error.toString(),
                'original SQL trigger error',
                contains('fixture late history abort'),
              ),
            ),
          );
          expect(sawEarlierCardRepair, isTrue);
          _expectStages(progress);
          a.expectCheckTrace(committed: false, historyAttempted: true);
          expect(a.db.autocommit, isTrue);
          expect(a.snapshot(), live);
          expect(a.history(), held);
          expect(a.flushes, hasLength(2));
          expect(a.flushes.first.raw, live);
          expect(a.flushes.last.raw, live);
          expect(a.flushes.last.stage, DatabaseCheckStage.history);
          expect(a.flushes.last.afterRollback, isTrue);
          await a.replayHistory(history, live);
          await a.close();
          expect(await a.cold(), live);
          expect(await b.cold(), other);

          // Repair only this deliberately introduced trigger on the closed,
          // disposable file. The already observed failure is not erased.
          a.removeLateTrigger();
          final corrected = await a.cold();
          expect(corrected, _withoutFixtureTrigger(live));
          await a.open();
          _expectResult(
            await a.check(<DatabaseCheckProgress>[]),
            repaired: true,
          );
          final expected = a.repaired(corrected);
          expect(a.snapshot(), expected);
          await a.close();
          expect(await a.cold(), expected);
          expect(await b.cold(), other);
        },
      );
    },
  );

  test(
    'physical cancellation after real card repair rolls back before queued Undo',
    () async {
      await _withPair(
        corrupt: true,
        body: (a, b, before, other) async {
          final history = await a.makeHistory(before);
          final held = a.history();
          final live = a.snapshot();
          final progress = <DatabaseCheckProgress>[];
          var cancel = false;
          Future<Object?>? queued;
          var queuedFinished = false;
          await expectLater(
            a.check(
              progress,
              onProgress: (event) {
                if (event.stage == DatabaseCheckStage.notes &&
                    event.current == 0) {
                  expect(queued, isNull);
                  expect(a.db.autocommit, isFalse);
                  expect(a.cardInterval(), 0);
                  expect(a.revlogInterval(), 1.5);
                  expect(a.history(), held);
                  // The real public Undo queues behind the repair lock; the
                  // callback is invoked in the caller zone, not the repair zone.
                  queued = a.storage
                      .undoLastCollectionOperation()
                      .then<Object?>(
                        (_) {
                          queuedFinished = true;
                          return null;
                        },
                        onError: (Object error, StackTrace stack) {
                          queuedFinished = true;
                          return error;
                        },
                      );
                  expect(queuedFinished, isFalse);
                  cancel = true;
                }
              },
              isCancelled: () => cancel,
            ),
            throwsA(isA<DatabaseCheckCancelled>()),
          );
          expect(cancel, isTrue);
          expect(progress.last.stage, DatabaseCheckStage.notes);
          expect(queued, isNotNull);
          expect(await queued!.timeout(const Duration(seconds: 5)), isNull);
          expect(queuedFinished, isTrue);
          // The rollback acknowledgement runs while the original check owns
          // its lock. Its physical snapshot precedes the queued real Undo.
          final rollbackFlush = a.flushes.singleWhere((f) => f.afterRollback);
          expect(a.flushes.first.raw, live);
          expect(rollbackFlush.autocommit, isTrue);
          expect(rollbackFlush.raw, live);
          expect(rollbackFlush.history, held);
          final rollback = a.trace.indexWhere((sql) => sql == 'rollback');
          final queuedBegin = a.trace.indexWhere(
            (sql) => sql == 'begin exclusive',
            rollback + 1,
          );
          expect(rollback, greaterThanOrEqualTo(0));
          expect(queuedBegin, greaterThan(rollback));
          expect(a.snapshot(), history);
          expect(a.history().$1, isFalse);
          expect(a.history().$2, isTrue);
          expect(a.history().$4, 'first physical flag');
          await a.storage.redoLastCollectionOperation();
          expect(a.snapshot(), live);
          await a.storage.redoLastCollectionOperation();
          expect(a.snapshot(), a.withFlag(live, 2));
          await a.storage.undoLastCollectionOperation();
          expect(a.snapshot(), live);
          await a.close();
          expect(await a.cold(), live);
          expect(await b.cold(), other);
        },
      );
    },
  );

  test(
    'physical optimize acknowledgement failure never enters repair transaction',
    () async {
      await _withPair(
        corrupt: true,
        body: (a, b, before, other) async {
          final history = await a.makeHistory(before);
          final live = a.snapshot();
          final held = a.history();
          a.fault = _AckFault.optimize;
          final progress = <DatabaseCheckProgress>[];
          await expectLater(a.check(progress), throwsA(same(a.ackError)));
          expect(a.faultCount, 1);
          expect(a.flushes, hasLength(1));
          expect(a.flushes.single.stage, DatabaseCheckStage.optimize);
          expect(a.flushes.single.autocommit, isTrue);
          expect(a.flushes.single.raw, live);
          expect(a.trace, isNot(contains('begin exclusive')));
          expect(a.history(), held);
          expect(progress.map((p) => p.stage), [
            DatabaseCheckStage.integrity,
            DatabaseCheckStage.optimize,
          ]);
          expect(a.snapshot(), live);
          a.fault = _AckFault.none;
          await a.replayHistory(history, live);
          await a.close();
          expect(await a.cold(), live);
          expect(await b.cold(), other);
        },
      );
    },
  );

  test(
    'physical committed repair lost flush acknowledgement cannot be rolled back',
    () async {
      await _withPair(
        corrupt: true,
        body: (a, b, before, other) async {
          await a.makeHistory(before);
          final held = a.history();
          final live = a.snapshot();
          final expected = a.repaired(live);
          a.fault = _AckFault.committed;
          final progress = <DatabaseCheckProgress>[];
          // Compatibility characterization of the current generic error, not
          // a claim that the operation rolled back or that UI Retry is safe.
          await expectLater(a.check(progress), throwsA(same(a.ackError)));
          expect(a.faultCount, 1);
          _expectStages(progress);
          a.expectCheckTrace(committed: true);
          a.expectAcknowledgements(repaired: true, committed: true);
          expect(a.flushes.first.raw, live);
          expect(a.flushes.last.raw, expected);
          expect(a.db.autocommit, isTrue);
          expect(a.snapshot(), expected);
          expect(a.history().$1, isFalse);
          expect(a.history().$2, isFalse);
          expect(a.history().$6, held.$6 + 1);
          await expectLater(
            a.storage.undoLastCollectionOperation(),
            throwsStateError,
          );
          await expectLater(
            a.storage.redoLastCollectionOperation(),
            throwsStateError,
          );
          expect(a.snapshot(), expected);
          await a.assertTyped(repaired: true);
          await a.expectMedia();
          a.fault = _AckFault.none;
          // Do not automatically replay the failed invocation.
          await a.close();
          expect(await a.cold(), expected);
          expect(await b.cold(), other);
          await a.open();
          _expectResult(
            await a.check(<DatabaseCheckProgress>[]),
            repaired: false,
          );
          expect(a.snapshot(), expected);
          // New work is authorized by the independently reopened collection.
          await a.setFlag(2, 'fresh physical flag');
          expect(a.snapshot(), a.withFlag(expected, 2));
          await a.storage.undoLastCollectionOperation();
          expect(a.snapshot(), expected);
          await a.close();
          expect(await a.cold(), expected);
          expect(await b.cold(), other);
        },
      );
    },
  );
}

void _expectStages(List<DatabaseCheckProgress> progress) {
  final stages = <DatabaseCheckStage>[];
  for (final entry in progress) {
    if (stages.isEmpty || stages.last != entry.stage) stages.add(entry.stage);
  }
  expect(stages, DatabaseCheckStage.values);
  expect(
    progress
        .where((p) => p.stage == DatabaseCheckStage.notes)
        .map((p) => (p.current, p.total)),
    [(0, 2), (1, 2), (2, 2)],
  );
}

void _expectResult(DatabaseCheckResult r, {required bool repaired}) {
  expect(r.isComplete, isTrue);
  expect(r.unsupportedRepairCategories, isEmpty);
  expect(r.coreProblems, isNull);
  expect(r.notesVisited, 2);
  expect(r.invalidCardPropertiesFixed, repaired ? 1 : 0);
  expect(r.revlogRowsFixed, repaired ? 1 : 0);
  expect([
    r.orphanedCardsRemoved,
    r.newCardPositionsFixed,
    r.missingDecksRecovered,
    r.filteredCardsFixed,
    r.missingDeckNamesRecovered,
    r.invalidIdsFixed,
    r.cardLastReviewTimesFixed,
    r.noteFieldCountMismatches,
    r.noteTagsFixed,
    r.futureNoteModificationTimesFixed,
    r.duplicateCardOrdinalsRemoved,
    r.cardsWithoutTemplateRemoved,
    r.notetypesRecovered,
    r.invalidUtf8NotesFixed,
    r.missingCardsRegenerated,
  ], List.filled(15, 0));
  expect(r.nextNewPositionFixed, isFalse);
  expect(r.tagRegistryChanged, isFalse);
}

typedef _Snapshot = Map<String, Object?>;
typedef _History = (bool, bool, String?, String?, int, int);

final class _Flush {
  _Flush(
    this.stage,
    this.autocommit,
    this.afterCommit,
    this.afterRollback,
    this.raw,
    this.history,
  );
  final DatabaseCheckStage stage;
  final bool autocommit;
  final bool afterCommit;
  final bool afterRollback;
  final _Snapshot raw;
  final _History history;
}

class _Fixture {
  _Fixture(this.directory, this.name);
  final Directory directory;
  final String name;
  String get path => '${directory.path}/collection.anki2';
  Directory get media => Directory('${directory.path}/collection.media');
  File get image => File('${media.path}/fixture.png');
  List<int> get imageBytes => [0, 255, 128, ...utf8.encode(name)];
  late DateTime mediaStamp;
  late CollectionSqliteStorage storage;
  late CommonDatabase db;
  late Int64 repairCard, reviewCard, controlCard;
  late Int64 basicNote, customNote;
  late NotetypeId basicType, customType;
  bool opened = false;
  bool seeding = false;
  bool record = false;
  DatabaseCheckStage stage = DatabaseCheckStage.integrity;
  final trace = <String>[];
  final flushes = <_Flush>[];
  _AckFault fault = _AckFault.none;
  int faultCount = 0;
  final ackError = StateError('fixture native driver acknowledgement lost');

  Future<void> open() async {
    final native = nativeCollectionSqliteDriver(
      mediaStorage: DirectoryCollectionMediaStorage(media),
    );
    storage = await CollectionSqliteStorage.open(
      driver: CollectionSqliteDriver(
        openDatabase: native.openDatabase,
        mediaStorage: native.mediaStorage,
        verifyCustomStudyPhysicalFile: native.verifyCustomStudyPhysicalFile,
        snapshot: native.snapshot,
        exportFromSnapshot: native.exportFromSnapshot,
        flush: () {
          if (!record) return;
          final begin = trace.lastIndexOf('begin exclusive');
          final afterCommit =
              begin >= 0 && trace.indexOf('commit', begin) > begin;
          final afterRollback =
              begin >= 0 && trace.indexOf('rollback', begin) > begin;
          final event = _Flush(
            stage,
            db.autocommit,
            afterCommit,
            afterRollback,
            snapshot(),
            history(),
          );
          flushes.add(event);
          if (faultCount == 0 &&
              ((fault == _AckFault.optimize &&
                      stage == DatabaseCheckStage.optimize &&
                      begin < 0 &&
                      event.autocommit) ||
                  (fault == _AckFault.committed &&
                      stage == DatabaseCheckStage.history &&
                      event.afterCommit &&
                      !event.afterRollback &&
                      event.autocommit))) {
            faultCount++;
            throw ackError;
          }
        },
      ),
      location: path,
      nowMillis: () => seeding ? _created.millisecondsSinceEpoch : _nowMillis,
      options: CollectionSqliteOptions(
        configureConnection: (value) => db = value,
      ),
    );
    opened = true;
    expect(verifyNativeCustomStudyPhysicalFile(db, path), isTrue);
    expect(db.autocommit, isTrue);
  }

  Future<void> seed({required bool corrupt, required bool lateTrigger}) async {
    seeding = true;
    await media.create();
    await image.writeAsBytes(imageBytes, flush: true);
    await image.setLastModified(_created);
    mediaStamp = await image.lastModified();
    await open();
    var random = BigInt.one;
    BigInt nextRandom() => random += BigInt.one;
    final created = await openOrCreateCollection(
      storage,
      CollectionSqliteInitializationCallbacks(
        storage: storage,
        text: _Text(),
        migrations: CollectionSqliteMigrationCallbacks(
          storage: storage,
          randomU64: nextRandom,
        ),
        localMinutesWest: (_) => 0,
        randomU64: nextRandom,
        clock: () => _created,
      ),
      serverMode: false,
    );
    expect(created.created, isTrue);
    expect(created.upgraded, isTrue);
    expect(await storage.queryInt('SELECT ver FROM col'), 18);
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final basic = types.singleWhere((t) => t.name == 'Basic');
    final reversed = types.singleWhere(
      (t) => t.name == 'Basic (and reversed card)',
    );
    basicType = basic.id;
    customType = reversed.id;
    // Isolated imported/user-customized type control. Preserve real valid
    // field and template rows, remove the original-stock designation only.
    final customConfig = reversed.config.deepCopy()..clearOriginalStockKind();
    db.execute('UPDATE notetypes SET name=?, config=? WHERE id=?', [
      'Custom $name',
      customConfig.writeToBuffer(),
      customType.value.toInt(),
    ]);
    expect(db.updatedRows, 1);
    final custom = (await storage.getNotetypesByIds([customType])).single;
    expect(custom.name, 'Custom $name');
    expect(custom.templates, hasLength(2));
    expect(custom.config.hasOriginalStockKind(), isFalse);
    final deck = (await storage.getOrCreateNormalDeck('Physical $name')).id;
    final first = Note(
      notetypeId: basicType.value,
      guid: 'basic-$name',
      fields: ['Front $name é', 'Back $name'],
      tags: ['alpha'],
    );
    final second = Note(
      notetypeId: customType.value,
      guid: 'custom-$name',
      fields: ['Custom $name 中文', 'Control $name'],
      tags: ['beta'],
    );
    expect((await storage.addNoteToDeck(first, deck)).generatedCardCount, 1);
    expect((await storage.addNoteToDeck(second, deck)).generatedCardCount, 2);
    basicNote = first.id;
    customNote = second.id;
    repairCard = (await storage.allCardsOfNote(basicNote)).single.id;
    final controls = await storage.allCardsOfNote(customNote);
    reviewCard = controls.singleWhere((c) => c.templateIdx == 0).id;
    controlCard = controls.singleWhere((c) => c.templateIdx == 1).id;
    // Legitimate scheduled card/history seed, in the real stock schema.
    // Keep lrt equal to the actual review time to avoid unrelated repairs.
    db.execute(
      'UPDATE cards SET type=2, queue=2, due=1, ivl=3, reps=1, '
      'data=? WHERE id=?',
      [
        jsonEncode({
          'lrt': _reviewId ~/ 1000,
          'cd': jsonEncode({'fixture': name}),
        }),
        reviewCard.toInt(),
      ],
    );
    expect(db.updatedRows, 1);
    db.execute('INSERT INTO revlog VALUES (?,?,0,3,3,2,2500,500,1)', [
      _reviewId,
      reviewCard.toInt(),
    ]);
    // A distinct deleted note ID, not one of the live notes or cards.
    db.execute('INSERT INTO graves (usn,oid,type) VALUES (-1,?,1)', [
      _reviewId - 100,
    ]);
    // Adjacent representable nonintegral REAL is a pre-existing
    // noncanonical sort-affinity control, not a claim of canonical sort
    // semantics. No selected repair class rewrites this note; its exact
    // REAL bytes must survive, not be reconstructed through TEXT.
    final bits = ByteData(8)..setUint64(0, 0x3ff0000000000001, Endian.big);
    db.execute('UPDATE notes SET sfld=? WHERE id=?', [
      bits.getFloat64(0, Endian.big),
      customNote.toInt(),
    ]);
    expect(db.updatedRows, 1);
    expect(
      db
          .select('SELECT typeof(sfld) FROM notes WHERE id=?', [
            customNote.toInt(),
          ])
          .single
          .columnAt(0),
      'real',
    );
    final next =
        db
                .select('SELECT max(due)+1 FROM cards WHERE type=0')
                .single
                .columnAt(0)
            as int;
    await storage.writeCollectionConfig('nextPos', next);
    db.execute('UPDATE cards SET mod=?,usn=7 WHERE id=?', [
      _oldMod,
      repairCard.toInt(),
    ]);
    expect(db.updatedRows, 1);
    if (corrupt) {
      db.execute('UPDATE cards SET ivl=-1 WHERE id=?', [repairCard.toInt()]);
      expect(db.updatedRows, 1);
      db.execute('UPDATE revlog SET ivl=1.5 WHERE id=?', [_reviewId]);
      expect(db.updatedRows, 1);
      expect(
        db
            .select('SELECT typeof(ivl) FROM revlog WHERE id=?', [_reviewId])
            .single
            .columnAt(0),
        'real',
      );
    }
    if (lateTrigger) {
      expect(corrupt, isTrue);
      db.execute("""
CREATE TRIGGER $_trigger BEFORE UPDATE OF ivl ON revlog
WHEN OLD.id = $_reviewId AND OLD.ivl = 1.5
BEGIN SELECT RAISE(ABORT, 'fixture late history abort'); END
""");
    }
    expect(await storage.quickCheckCorrupt(), isFalse);
    // Materialize actual sqlite_stat1 before the independent cold baseline.
    await storage.optimize();
    expect(cardInterval(), corrupt ? -1 : 0);
    expect(revlogInterval(), corrupt ? 1.5 : 3);
    await expectMedia();
    await close();
    seeding = false;
  }

  Future<void> assertTyped({required bool repaired}) async {
    final first = (await storage.getNote(basicNote))!;
    final second = (await storage.getNote(customNote))!;
    expect(first.fields, ['Front $name é', 'Back $name']);
    expect(first.tags, ['alpha']);
    expect(second.fields, ['Custom $name 中文', 'Control $name']);
    expect(second.tags, ['beta']);
    expect(first.notetypeId, basicType.value);
    expect(second.notetypeId, customType.value);
    final card = (await storage.getCard(repairCard))!;
    expect(card.interval, repaired ? 0 : -1);
    final reviewed = (await storage.getCard(reviewCard))!;
    expect(reviewed.interval, 3);
    expect(reviewed.lastReviewTimeSecs, Int64(_reviewId ~/ 1000));
    expect(reviewed.customData, jsonEncode({'fixture': name}));
    expect(revlogInterval(), repaired ? 2 : 1.5);
  }

  Object? cardInterval() => db
      .select('SELECT ivl FROM cards WHERE id=?', [repairCard.toInt()])
      .single
      .columnAt(0);
  Object? revlogInterval() => db
      .select('SELECT ivl FROM revlog WHERE id=?', [_reviewId])
      .single
      .columnAt(0);
  _Snapshot snapshot() => _snapshot(db);
  _History history() => (
    storage.canUndoCollectionOperation,
    storage.canRedoCollectionOperation,
    storage.collectionUndoLabel,
    storage.collectionRedoLabel,
    storage.collectionUndoLastStep,
    storage.collectionUndoGeneration,
  );

  Future<void> setFlag(int flag, String label) async {
    expect(
      await storage.runUndoableCollectionOperation(
        label: label,
        apply: () async {
          await storage.executeBatch(
            'UPDATE cards SET flags=$flag WHERE id=${controlCard.toInt()}',
          );
        },
      ),
      isTrue,
    );
  }

  _Snapshot withFlag(_Snapshot before, int flag) => _replaceCells(before, [
    ('cards', 'id', 'integer:${controlCard.toInt()}', 'flags', 'integer:$flag'),
  ]);

  _Snapshot repaired(_Snapshot before) => _replaceCells(before, [
    ('cards', 'id', 'integer:${repairCard.toInt()}', 'ivl', 'integer:0'),
    (
      'cards',
      'id',
      'integer:${repairCard.toInt()}',
      'mod',
      'integer:$_nowSecs',
    ),
    ('cards', 'id', 'integer:${repairCard.toInt()}', 'usn', 'integer:-1'),
    ('revlog', 'id', 'integer:$_reviewId', 'ivl', 'integer:2'),
    ('col', null, null, 'scm', 'integer:$_nowMillis'),
  ]);

  Future<_Snapshot> makeHistory(_Snapshot before) async {
    expect(snapshot(), before);
    expect(history().$1, isFalse);
    expect(history().$2, isFalse);
    await setFlag(1, 'first physical flag');
    expect(snapshot(), withFlag(before, 1));
    await setFlag(2, 'second physical flag');
    expect(snapshot(), withFlag(before, 2));
    await storage.undoLastCollectionOperation();
    expect(snapshot(), withFlag(before, 1));
    expect(history().$1, isTrue);
    expect(history().$2, isTrue);
    expect(history().$3, 'first physical flag');
    expect(history().$4, 'second physical flag');
    return before;
  }

  Future<void> replayHistory(_Snapshot before, _Snapshot live) async {
    record = false;
    await storage.undoLastCollectionOperation();
    expect(snapshot(), before);
    await storage.redoLastCollectionOperation();
    expect(snapshot(), live);
    await storage.redoLastCollectionOperation();
    expect(snapshot(), withFlag(live, 2));
    await storage.undoLastCollectionOperation();
    expect(snapshot(), live);
    expect(history().$3, 'first physical flag');
    expect(history().$4, 'second physical flag');
  }

  Future<DatabaseCheckResult> check(
    List<DatabaseCheckProgress> progress, {
    void Function(DatabaseCheckProgress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    trace.clear();
    flushes.clear();
    record = true;
    stage = DatabaseCheckStage.integrity;
    db.trace = SqliteTraceCallback(
      (event) {
        if (event is SqliteTraceStatement) {
          final sql = event.sql;
          if (sql != null) trace.add(sql.trim().toLowerCase());
        }
        return 0;
      },
      row: false,
      profile: false,
    );
    // Keep the observation through the queued Undo test until replay or
    // close. Sampling autocommit after awaiting the check could race the
    // queued operation; each flush records it under the actual lock instead.
    return await storage.checkDatabase(
      onProgress: (event) {
        stage = event.stage;
        progress.add(event);
        onProgress?.call(event);
      },
      isCancelled: isCancelled,
    );
  }

  void expectCheckTrace({
    required bool committed,
    bool historyAttempted = false,
  }) {
    final begin = trace.indexOf('begin exclusive');
    expect(begin, greaterThanOrEqualTo(0));
    expect(trace.take(begin).any((s) => s.startsWith('vacuum')), isTrue);
    expect(trace.take(begin).any((s) => s.startsWith('reindex')), isTrue);
    expect(trace.take(begin).any((s) => s.startsWith('analyze')), isTrue);
    final repair = trace.skip(begin).toList();
    expect(repair.where((s) => s == 'begin exclusive'), hasLength(1));
    expect(repair.any((s) => s.startsWith('update cards set ivl')), isTrue);
    if (historyAttempted) {
      expect(repair.any((s) => s.startsWith('update revlog')), isTrue);
    }
    expect(repair.where((s) => s == 'commit'), hasLength(committed ? 1 : 0));
    expect(repair.where((s) => s == 'rollback'), hasLength(committed ? 0 : 1));
  }

  void expectAcknowledgements({
    required bool repaired,
    required bool committed,
  }) {
    expect(flushes, hasLength(2));
    final first = flushes.first, last = flushes.last;
    expect(first.stage, DatabaseCheckStage.optimize);
    expect(first.autocommit, isTrue);
    expect(first.afterCommit, isFalse);
    expect(first.afterRollback, isFalse);
    expect(last.stage, DatabaseCheckStage.history);
    expect(last.autocommit, isTrue);
    expect(last.afterCommit, committed);
    expect(last.afterRollback, isFalse);
    expect(last.raw, repaired ? this.repaired(first.raw) : first.raw);
  }

  Future<void> expectMedia() async {
    final actual = await image.readAsBytes();
    expect(actual, imageBytes);
    expect(
      sha256.convert(actual).toString(),
      sha256.convert(imageBytes).toString(),
    );
    expect(await image.lastModified(), mediaStamp);
    expect(await media.list(followLinks: false).map((e) => e.path).toList(), [
      image.path,
    ]);
    if (opened) {
      expect(await storage.listMedia(), ['fixture.png']);
      final stream = await storage.readMedia('fixture.png');
      expect(stream, isNotNull);
      expect(await stream!.expand((chunk) => chunk).toList(), imageBytes);
    }
  }

  Future<void> close() async {
    if (!opened) return;
    record = false;
    db.trace = null;
    await storage.close();
    opened = false;
  }

  Future<_Snapshot> cold() async {
    expect(opened, isFalse);
    final disk = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      registerUnicaseCollation(disk);
      disk.execute('PRAGMA query_only = ON');
      expect(disk.select('PRAGMA quick_check').map((r) => r.columnAt(0)), [
        'ok',
      ]);
      expect(disk.select('SELECT ver FROM col').single.columnAt(0), 18);
      final value = _snapshot(disk);
      await expectMedia();
      return value;
    } finally {
      disk.close();
    }
  }

  void removeLateTrigger() {
    expect(opened, isFalse);
    final disk = sqlite3.open(path);
    try {
      registerUnicaseCollation(disk);
      expect(
        disk
            .select('SELECT name FROM sqlite_schema WHERE type=? AND name=?', [
              'trigger',
              _trigger,
            ])
            .single
            .columnAt(0),
        _trigger,
      );
      disk.execute('DROP TRIGGER $_trigger');
    } finally {
      disk.close();
    }
  }
}

Future<void> _withPair({
  required bool corrupt,
  bool lateTrigger = false,
  required Future<void> Function(_Fixture, _Fixture, _Snapshot, _Snapshot) body,
}) async {
  final root = await Directory.systemTemp.createTemp('anki-db-check-receipt-');
  final a = _Fixture(await Directory('${root.path}/A').create(), 'A');
  final b = _Fixture(await Directory('${root.path}/B').create(), 'B');
  try {
    await a.seed(corrupt: corrupt, lateTrigger: lateTrigger);
    await b.seed(corrupt: false, lateTrigger: false);
    final before = await a.cold();
    final other = await b.cold();
    expect(a.path, isNot(b.path));
    expect(FileSystemEntity.identicalSync(a.path, b.path), isFalse);
    await a.open();
    expect(a.snapshot(), before);
    await body(a, b, before, other);
    await a.close();
    await b.close();
    expect(await b.cold(), other);
  } catch (error, stack) {
    for (final f in [a, b]) {
      try {
        f.fault = _AckFault.none;
        await f.close();
      } catch (cleanup, cleanupStack) {
        printOnFailure('cleanup: $cleanup\n$cleanupStack');
      }
    }
    printOnFailure('Preserved disposable fixtures: ${root.path}');
    Error.throwWithStackTrace(error, stack);
  }
  await root.delete(recursive: true);
}

String _quote(String name) => '"${name.replaceAll('"', '""')}"';
String _cell(Object? value) {
  if (value == null) return 'null';
  if (value is int) return 'integer:$value';
  if (value is double) {
    final bytes = ByteData(8)..setFloat64(0, value, Endian.big);
    return 'real:${base64.encode(bytes.buffer.asUint8List())}';
  }
  if (value is String) return 'text:${base64.encode(utf8.encode(value))}';
  if (value is Uint8List) return 'blob:${base64.encode(value)}';
  throw StateError('Unexpected SQLite value: ${value.runtimeType}');
}

List<List<String>> _rows(CommonDatabase db, String sql) {
  final result = db.select(sql);
  final rows = [
    for (final row in result)
      [
        for (var i = 0; i < result.columnNames.length; i++)
          _cell(row.columnAt(i)),
      ],
  ];
  rows.sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));
  return rows;
}

List<Map<String, String>> _physicalRows(CommonDatabase db, String table) {
  final columns = db
      .select('PRAGMA table_info(${_quote(table)})')
      .map((r) => r['name'] as String)
      .toList();
  final projection = columns
      .expand((name) {
        final q = _quote(name);
        return [
          q,
          'typeof($q)',
          "CASE WHEN typeof($q) IN ('text','blob') THEN hex(CAST($q AS BLOB)) END",
        ];
      })
      .join(', ');
  final rows = <Map<String, String>>[];
  for (final row in db.select('SELECT $projection FROM ${_quote(table)}')) {
    final cells = <String, String>{};
    for (var i = 0; i < columns.length; i++) {
      final value = _cell(row.columnAt(i * 3));
      final kind = row.columnAt(i * 3 + 1);
      expect(value.split(':').first, kind);
      if (kind == 'text' || kind == 'blob') {
        final bytes = base64.decode(value.substring(value.indexOf(':') + 1));
        expect(
          bytes
              .map((b) => b.toRadixString(16).padLeft(2, '0'))
              .join()
              .toUpperCase(),
          row.columnAt(i * 3 + 2),
        );
      } else {
        expect(row.columnAt(i * 3 + 2), isNull);
      }
      cells[columns[i]] = value;
    }
    rows.add(cells);
  }
  rows.sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));
  return rows;
}

_Snapshot _snapshot(CommonDatabase db) {
  final names = db
      .select("SELECT name FROM sqlite_schema WHERE type='table' ORDER BY name")
      .map((r) => r['name'] as String)
      .toList();
  expect(
    names.where((n) => !n.startsWith('sqlite_')),
    unorderedEquals(_tables),
  );
  expect(names, contains('sqlite_stat1'));
  return {
    'schema': _rows(db, 'SELECT type,name,tbl_name,sql FROM sqlite_schema'),
    'tables': {
      for (final table in names)
        table: {
          'columns': _rows(db, 'PRAGMA table_info(${_quote(table)})'),
          'rows': _physicalRows(db, table),
        },
    },
  };
}

_Snapshot _clone(_Snapshot value) => Map<String, Object?>.from(
  jsonDecode(jsonEncode(value)) as Map<String, dynamic>,
);

_Snapshot _replaceCells(
  _Snapshot before,
  List<(String, String?, String?, String, String)> changes,
) {
  final copy = _clone(before);
  final tables = copy['tables']! as Map<String, dynamic>;
  for (final (table, key, identity, column, value) in changes) {
    final rows =
        (tables[table] as Map<String, dynamic>)['rows'] as List<dynamic>;
    final row = rows.cast<Map<String, dynamic>>().singleWhere(
      (r) => key == null || r[key] == identity,
    );
    expect(row.containsKey(column), isTrue);
    row[column] = value;
    rows.sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));
  }
  return copy;
}

_Snapshot _withoutFixtureTrigger(_Snapshot before) {
  final copy = _clone(before);
  final schema = copy['schema']! as List<dynamic>;
  final oldLength = schema.length;
  schema.removeWhere((entry) {
    final row = entry as List<dynamic>;
    return row[0] == _cell('trigger') && row[1] == _cell(_trigger);
  });
  expect(schema.length, oldLength - 1);
  return copy;
}

class _Text implements CollectionInitialTextProvider {
  @override
  String get defaultDeckName => 'Default';
  @override
  StockNotetypeNames get stockNotetypeNames => const StockNotetypeNames(
    basic: 'Basic',
    basicTyping: 'Basic (type answer)',
    basicReversed: 'Basic (and reversed card)',
    basicOptionalReversed: 'Basic (optional reversed card)',
    cloze: 'Cloze',
    frontField: 'Front',
    backField: 'Back',
    addReverseField: 'Add Reverse',
    textField: 'Text',
    backExtraField: 'Back Extra',
    commentsField: 'Comments',
    cardOne: 'Card 1',
    cardTwo: 'Card 2',
    imageOcclusion: 'Image Occlusion',
    occlusionsField: 'Occlusions',
    imageField: 'Image',
    headerField: 'Header',
    toggleMasks: 'Toggle Masks',
    errorLoadingImageOcclusion: 'Error loading Image Occlusion',
  );
}
