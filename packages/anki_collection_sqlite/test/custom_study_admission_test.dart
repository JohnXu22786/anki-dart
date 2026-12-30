// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_protocol/anki/decks.pb.dart' as proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show verifyNativeCustomStudyPhysicalFile;
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:fixnum/fixnum.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

void main() {
  late _Fixture f;
  setUp(() async => f = await _Fixture.open());
  tearDown(() async => f.dispose());

  for (final build in [true, false]) {
    test(
      'actual queued Custom Study ${build ? 'build' : 'limit'} refuses stale admission',
      () async {
        final entered = Completer<void>();
        final release = Completer<void>();
        // Hold the exact storage undo transaction, not a mock of its queue.
        final prior = f.storage.runUndoableCollectionOperation(
          label: 'held admission control',
          captureSqlChanges: false,
          advanceCounterOnCommitOnly: true,
          prepare: () async {
            entered.complete();
            await release.future;
            return true;
          },
          apply: () async {},
        );
        await entered.future;
        final before = f.raw();
        final history = f.history;
        final flushes = f.flushes;
        final initial = Completer<void>();
        var current = true;
        var verified = 0;
        var commits = 0;
        final refused = StateError('old owner left while queued');
        final admission = CustomStudyMutationAdmission(
          requireCurrent: () {
            if (!initial.isCompleted) initial.complete();
            if (!current) throw refused;
          },
          verifyBeforeWrite: () async {
            verified++;
          },
          onCommitted: (_) => commits++,
        );
        final Future<Object?> attempted = build
            ? f.build(admission: admission)
            : f.storage
                  .extendCustomStudyLimits(
                    f.parent,
                    newDelta: 1,
                    admission: admission,
                  )
                  .then<Object?>((_) => null);
        final result = expectLater(attempted, throwsA(same(refused)));
        await initial.future;
        current = false;
        release.complete();
        await prior;
        await result;
        expect(verified, 0);
        expect(commits, 0);
        expect(f.flushes, flushes);
        expect(f.history, history);
        await f.expectUnchangedCold(before);
      },
    );
  }

  test('actual owner loss during locked prewrite read refuses build', () async {
    final before = f.raw();
    final history = f.history;
    final flushes = f.flushes;
    final entered = Completer<void>();
    final release = Completer<void>();
    var current = true;
    var commits = 0;
    final refused = StateError('route left during locked target read');
    final future = f.build(
      admission: CustomStudyMutationAdmission(
        requireCurrent: () {
          if (!current) throw refused;
        },
        verifyBeforeWrite: () async {
          expect(f.live.autocommit, isFalse);
          entered.complete();
          await release.future;
        },
        onCommitted: (_) => commits++,
      ),
    );
    final result = expectLater(future, throwsA(same(refused)));
    await entered.future;
    current = false;
    release.complete();
    await result;
    expect(commits, 0);
    expect(f.flushes, flushes);
    expect(f.history, history);
    await f.expectUnchangedCold(before);
  });

  test(
    'actual mid-build target creation and final selection rollback, no flush',
    () async {
      final before = f.raw();
      final history = f.history;
      final flushes = f.flushes;
      var observed = false;
      var commits = 0;
      final refused = StateError('route left after actual SQLite writes');
      await expectLater(
        f.build(
          admission: CustomStudyMutationAdmission(
            requireCurrent: () {
              // Only fail after the actual card movement and curDeck write, while
              // the same connection has an open transaction.
              final id = f.storage.decks.getDeckId(_Fixture.target);
              if (id != null && f.storage.currentDeckId == id) {
                expect(f.live.autocommit, isFalse);
                expect(
                  f.live.select('SELECT id FROM cards WHERE did = ?', [
                    id.toInt(),
                  ]),
                  isNotEmpty,
                );
                observed = true;
                throw refused;
              }
            },
            verifyBeforeWrite: () async {
              expect(f.live.autocommit, isFalse);
            },
            onCommitted: (_) => commits++,
          ),
        ),
        throwsA(same(refused)),
      );
      expect(observed, isTrue);
      expect(commits, 0);
      expect(
        f.flushes,
        flushes,
        reason: 'updateCard/selectDeck do not flush inside transaction',
      );
      expect(f.history, history);
      await f.expectUnchangedCold(before);
    },
  );

  test('actual extended count written before final guard rolls back', () async {
    final before = f.raw();
    final history = f.history;
    final flushes = f.flushes;
    final old = f.storage.decks.getDeck(f.parent)!.common.newStudied;
    var sawWrite = false;
    var commits = 0;
    final refused = StateError('route left after actual limit update');
    await expectLater(
      f.storage.extendCustomStudyLimits(
        f.parent,
        newDelta: 2,
        admission: CustomStudyMutationAdmission(
          requireCurrent: () {
            if (f.storage.decks.getDeck(f.parent)!.common.newStudied != old) {
              expect(f.live.autocommit, isFalse);
              sawWrite = true;
              throw refused;
            }
          },
          verifyBeforeWrite: () async {
            expect(f.live.autocommit, isFalse);
          },
          onCommitted: (_) => commits++,
        ),
      ),
      throwsA(same(refused)),
    );
    expect(sawWrite, isTrue);
    expect(commits, 0);
    expect(f.flushes, flushes);
    expect(f.history, history);
    await f.expectUnchangedCold(before);
  });

  test(
    'actual replacement card membership/payload fingerprint drift refuses',
    () async {
      final made = await f.build();
      final confirmed = f.storage.customStudyFilteredTargetFingerprint(
        made.deckId,
      );
      final targetRows = f.live.select('SELECT id FROM cards WHERE did = ?', [
        made.deckId.toInt(),
      ]);
      expect(targetRows, isNotEmpty);
      final cardId = Int64.parseInt(targetRows.single['id'].toString());
      // A real mutation of a current member, not merely the deck header.
      final card = (await f.storage.getCard(cardId))!;
      await f.storage.updateCard(Card.fromProto(card.toProto()..flags = 1));
      expect(
        f.storage.customStudyFilteredTargetFingerprint(made.deckId),
        isNot(confirmed),
      );
      final before = f.raw();
      final history = f.history;
      final refusal = StateError('confirmed filtered member changed');
      var commits = 0;
      await expectLater(
        f.build(
          id: made.deckId,
          admission: CustomStudyMutationAdmission(
            requireCurrent: () {},
            verifyBeforeWrite: () async {
              if (f.storage.customStudyFilteredTargetFingerprint(made.deckId) !=
                  confirmed)
                throw refusal;
            },
            onCommitted: (_) => commits++,
          ),
        ),
        throwsA(same(refusal)),
      );
      expect(commits, 0);
      expect(f.history, history);
      await f.expectUnchangedCold(before);
    },
  );

  test(
    'real guarded creation commits once before flush failure; cold target preserved',
    () async {
      final original = f.raw();
      var commits = 0;
      final failure = StateError('driver flush failed after SQL commit');
      f.failFlush = failure;
      await expectLater(
        f.build(
          admission: CustomStudyMutationAdmission(
            requireCurrent: () {},
            verifyBeforeWrite: () async {
              expect(f.live.autocommit, isFalse);
            },
            onCommitted: (_) {
              expect(f.live.autocommit, isTrue);
              commits++;
            },
          ),
        ),
        throwsA(same(failure)),
      );
      expect(commits, 1);
      expect(
        f.storage.currentDeckId,
        f.storage.decks.getDeckId(_Fixture.target),
      );
      final after = f.raw();
      expect(after, isNot(original));
      expect(
        f.live.select('SELECT id FROM decks WHERE name = ?', [_Fixture.target]),
        hasLength(1),
      );
      f.failFlush = null;
      await f.expectUnchangedCold(after);
      // No repeated mutation was issued; the physically committed target and
      // exactly one set of moved cards remains visible.
    },
  );

  CustomStudyMutationAdmission admission(
    CustomStudyTransactionReceipt receipt, {
    void Function()? guard,
    void Function(int)? committed,
  }) => CustomStudyMutationAdmission(
    requireCurrent: guard ?? () {},
    verifyBeforeWrite: () async {
      expect(f.live.autocommit, isFalse);
    },
    onCommitted: committed ?? (_) {},
    transactionReceipt: receipt,
    sourceDeckId: f.parent,
  );

  test(
    'known no-match actual rollback allows independent valid next request',
    () async {
      expect(
        f.live.select('PRAGMA table_info(config)').map((row) => row['name']),
        contains('KEY'),
      );
      final before = f.raw();
      final history = f.history;
      final failed = CustomStudyTransactionReceipt();
      await expectLater(
        f.build(
          search: 'deck:NonexistentFixture',
          admission: admission(failed),
        ),
        throwsStateError,
      );
      expect(failed.state, CustomStudyTransactionState.rolledBack);
      expect(failed.definitelyNotApplied, isTrue);
      expect(f.raw(), before);
      expect(f.history, history);
      expect(f.live.autocommit, isTrue);
      final next = CustomStudyTransactionReceipt();
      final receipt = await f.build(admission: admission(next));
      expect(receipt.cardsMoved, 1);
      expect(next.state, CustomStudyTransactionState.persistenceConfirmed);
      expect(next.filteredDeckId, receipt.deckId);
      expect(next.cardsMoved, 1);
      expect(
        f.storage.readCustomStudyReceipt(next),
        CustomStudyReceiptReadback.confirmedCurrentPersistence,
        reason: next.coverageIssue,
      );
      await f.expectUnchangedCold(f.raw());
    },
  );

  test(
    'known rollback after actual guarded limit write permits fresh valid action',
    () async {
      final before = f.raw();
      final old = f.storage.decks.getDeck(f.parent)!.common.newStudied;
      final rejected = CustomStudyTransactionReceipt();
      final refusal = StateError('owner expired during actual write');
      await expectLater(
        f.storage.extendCustomStudyLimits(
          f.parent,
          newDelta: 2,
          admission: admission(
            rejected,
            guard: () {
              if (f.storage.decks.getDeck(f.parent)!.common.newStudied != old)
                throw refusal;
            },
          ),
        ),
        throwsA(same(refusal)),
      );
      expect(rejected.state, CustomStudyTransactionState.rolledBack);
      expect(f.raw(), before);
      final next = CustomStudyTransactionReceipt();
      await f.storage.extendCustomStudyLimits(
        f.parent,
        newDelta: 1,
        admission: admission(next),
      );
      expect(f.storage.decks.getDeck(f.parent)!.common.newStudied, old - 1);
      expect(next.state, CustomStudyTransactionState.persistenceConfirmed);
      expect(
        f.storage.readCustomStudyReceipt(next),
        CustomStudyReceiptReadback.confirmedCurrentPersistence,
        reason: next.coverageIssue,
      );
      await f.expectUnchangedCold(f.raw());
    },
  );

  test('guarded Custom Study must not rollback another transaction', () async {
    final before = f.raw();
    f.live.execute('BEGIN EXCLUSIVE');
    try {
      f.live.execute(
        "INSERT INTO config (key,usn,mtime_secs,val) VALUES ('foreign-sentinel',-1,1,X'31')",
      );
      final receipt = CustomStudyTransactionReceipt();
      await expectLater(
        f.build(admission: admission(receipt)),
        throwsStateError,
      );
      expect(receipt.state, CustomStudyTransactionState.notEntered);
      expect(f.live.autocommit, isFalse);
      expect(
        f.live.select("SELECT key FROM config WHERE key='foreign-sentinel'"),
        hasLength(1),
      );
    } finally {
      f.live.execute('ROLLBACK');
    }
    await f.expectUnchangedCold(before);
  });

  test(
    'actual uncovered trigger write rolls back before commit and permits new request',
    () async {
      f.live.execute(
        """CREATE TRIGGER custom_study_unsupported_receipt AFTER UPDATE ON cards BEGIN
      INSERT OR REPLACE INTO config (key,usn,mtime_secs,val) VALUES ('receipt-trigger-control',-1,1,X'31');
    END""",
      );
      final before = f.raw();
      final history = f.history;
      final unsupported = CustomStudyTransactionReceipt();
      await expectLater(
        f.build(admission: admission(unsupported)),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'actual coverage rejection',
            contains('uncovered config.key change'),
          ),
        ),
      );
      expect(unsupported.coverageIssue, 'uncovered config.key change');
      expect(unsupported.state, CustomStudyTransactionState.rolledBack);
      expect(f.live.autocommit, isTrue);
      expect(f.raw(), before);
      expect(f.history, history);
      expect(
        f.live.select(
          "SELECT key FROM config WHERE key='receipt-trigger-control'",
        ),
        isEmpty,
      );
      expect(
        f.live.select(
          "SELECT name FROM sqlite_master WHERE name='custom_study_unsupported_receipt'",
        ),
        hasLength(1),
      );
      f.live.execute('DROP TRIGGER custom_study_unsupported_receipt');
      final valid = CustomStudyTransactionReceipt();
      expect((await f.build(admission: admission(valid))).cardsMoved, 1);
      expect(
        f.storage.readCustomStudyReceipt(valid),
        CustomStudyReceiptReadback.confirmedCurrentPersistence,
      );
      await f.expectUnchangedCold(f.raw());
    },
  );

  for (final bookkeeping in [false, true]) {
    test(
      'actual ${bookkeeping ? 'post-commit bookkeeping' : 'flush'} loss receipt needs matching cold rows, no write repeated',
      () async {
        final failure = StateError('actual post-commit receipt fault');
        final receipt = CustomStudyTransactionReceipt();
        if (!bookkeeping) f.failFlush = failure;
        await expectLater(
          f.build(
            admission: admission(
              receipt,
              committed: (_) {
                if (bookkeeping) throw failure;
              },
            ),
          ),
          throwsA(same(failure)),
        );
        expect(receipt.state, CustomStudyTransactionState.sqlCommitted);
        expect(receipt.definitelyNotApplied, isFalse);
        expect(
          f.storage.readCustomStudyReceipt(receipt),
          CustomStudyReceiptReadback.matchingConnectionNotConfirmed,
          reason: receipt.coverageIssue,
        );
        final exact = f.raw();
        f.failFlush = null;
        await f.expectUnchangedCold(exact);
        // A real independent database containing identical rows may still be
        // volatile. Matching string location/rows plus a new wrapper is not
        // sufficient, even if the native verifier was provided.
        final sourceFile = sqlite3.open(f.path, mode: OpenMode.readOnly);
        final memoryCopy = sqlite3.openInMemory();
        try {
          await sourceFile.backup(memoryCopy).drain<void>();
        } finally {
          sourceFile.close();
        }
        final volatile = await CollectionSqliteStorage.open(
          driver: CollectionSqliteDriver(
            openDatabase: (_) => memoryCopy,
            verifyCustomStudyPhysicalFile: verifyNativeCustomStudyPhysicalFile,
          ),
          location: f.path,
        );
        try {
          expect(_raw(memoryCopy), exact);
          expect(
            volatile.readCustomStudyReceipt(receipt),
            CustomStudyReceiptReadback.matchingConnectionNotConfirmed,
          );
        } finally {
          await volatile.close();
        }
        late Database reopenedDb;
        final reopened = await CollectionSqliteStorage.open(
          driver: CollectionSqliteDriver(
            openDatabase: (path) => reopenedDb = sqlite3.open(path),
            verifyCustomStudyPhysicalFile: verifyNativeCustomStudyPhysicalFile,
          ),
          location: f.path,
        );
        try {
          expect(
            reopened.readCustomStudyReceipt(receipt),
            CustomStudyReceiptReadback.confirmedCurrentPersistence,
          );
          final target = reopened.decks.getDeck(receipt.filteredDeckId!)!;
          expect(target.kind, isA<FilteredDeckKind>());
          final ids = reopenedDb.select('SELECT id FROM cards WHERE did = ?', [
            receipt.filteredDeckId!.toInt(),
          ]);
          final moved = await reopened.getCardsByIds(
            ids.map((row) => Int64.parseInt(row['id'].toString())),
          );
          expect(moved, hasLength(1));
          await reopened.updateCard(
            Card.fromProto(moved.single.toProto()..flags = 2),
          );
          expect(
            reopened.readCustomStudyReceipt(receipt),
            CustomStudyReceiptReadback.changedOrIncomplete,
          );
        } finally {
          await reopened.close();
        }
      },
    );
  }
}

final class _Fixture {
  _Fixture(this.directory, this.path);
  static const target = 'A02 Guarded Custom Session';
  final Directory directory;
  final String path;
  late CollectionSqliteStorage storage;
  late Database live;
  late Int64 parent;
  late Int64 child;
  late File media;
  var flushes = 0;
  Object? failFlush;
  bool closed = false;

  static Future<_Fixture> open() async {
    final directory = await Directory.systemTemp.createTemp('anki-a02-guard-');
    final f = _Fixture(directory, '${directory.path}/collection.anki2');
    try {
      f.storage = await CollectionSqliteStorage.open(
        driver: CollectionSqliteDriver(
          openDatabase: (location) => f.live = sqlite3.open(location),
          verifyCustomStudyPhysicalFile: verifyNativeCustomStudyPhysicalFile,
          flush: () {
            f.flushes++;
            final error = f.failFlush;
            if (error != null) throw error;
          },
        ),
        location: f.path,
        nowMillis: () => DateTime.utc(2026, 5, 9, 13).millisecondsSinceEpoch,
      );
      var random = BigInt.one;
      BigInt nextRandom() => random += BigInt.one;
      await openOrCreateCollection(
        f.storage,
        CollectionSqliteInitializationCallbacks(
          storage: f.storage,
          text: _Text(),
          migrations: CollectionSqliteMigrationCallbacks(
            storage: f.storage,
            randomU64: nextRandom,
          ),
          localMinutesWest: (_) => 0,
          randomU64: nextRandom,
          clock: () => DateTime.utc(2026, 5, 9, 12),
        ),
        serverMode: false,
      );
      f.parent = (await f.storage.getOrCreateNormalDeck('Target')).id;
      f.child = (await f.storage.getOrCreateNormalDeck('Target::Child')).id;
      final other = (await f.storage.getOrCreateNormalDeck('Other')).id;
      final types = await f.storage.getNotetypesByIds(
        await f.storage.getAllNotetypeIds(),
      );
      final basic = types.firstWhere(
        (type) =>
            type.fields.length == 2 &&
            type.templates.length == 1 &&
            !type.isCloze,
      );
      for (final (index, id) in [(1, f.child), (2, other)]) {
        final note = Note.newNote(basic, randomU64: nextRandom)
          ..setField(0, 'A02 note $index')
          ..setField(1, 'A02 answer $index')
          ..prepareForUpdate(basic, normalizeText: false);
        await f.storage.addNote(note);
        await f.storage.addCard(
          Card.newCard(noteId: note.id, templateIdx: 0, deckId: id, due: index),
        );
      }
      await f.storage.selectDeck(f.parent);
      // A real prior undo entry to detect unintentional history invalidation.
      await f.storage.extendCustomStudyLimits(f.parent, newDelta: 1);
      f.media = await File(
        '${directory.path}/unrelated-media.bin',
      ).writeAsBytes([0, 1, 255, 5]);
      final beforeTiming = f.raw();
      f.storage.timingTodayForNow();
      expect(
        f.raw(),
        beforeTiming,
        reason: 'timingTodayForNow is a read only projection',
      );
      return f;
    } catch (_) {
      await f.storage.close();
      await directory.delete(recursive: true);
      rethrow;
    }
  }

  Future<FilteredDeckBuildResult> build({
    Int64? id,
    String search = 'deck:Target',
    CustomStudyMutationAdmission? admission,
  }) => storage.buildFilteredDeck(
    proto.FilteredDeckForUpdate(
      id: id ?? Int64.ZERO,
      name: target,
      config: proto.Deck_Filtered(reschedule: false)
        ..searchTerms.add(
          proto.Deck_Filtered_SearchTerm(
            search: search,
            limit: 10,
            order: proto.Deck_Filtered_SearchTerm_Order.RANDOM,
          ),
        ),
      allowEmpty: false,
    ),
    admission: admission,
  );

  Object get history => (
    storage.collectionUndoGeneration,
    storage.canUndoCollectionOperation,
    storage.canRedoCollectionOperation,
  );

  Map<String, List<String>> raw() => _raw(live);
  Future<void> expectUnchangedCold(Map<String, List<String>> expected) async {
    expect(raw(), expected);
    expect(await media.readAsBytes(), [0, 1, 255, 5]);
    await storage.close();
    closed = true;
    final cold = sqlite3.open(path, mode: OpenMode.readOnly)
      ..createCollation(name: 'unicase', function: compareUniCase);
    try {
      expect(_raw(cold), expected);
    } finally {
      cold.close();
    }
    expect(await media.readAsBytes(), [0, 1, 255, 5]);
  }

  Future<void> dispose() async {
    failFlush = null;
    if (!closed) await storage.close();
    await directory.delete(recursive: true);
  }
}

Map<String, List<String>> _raw(Database database) => {
  for (final table in const [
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
        (database
            .select('SELECT * FROM $table NOT INDEXED')
            .map(
              (row) => jsonEncode(
                row.values
                    .map(
                      (value) => value is Uint8List
                          ? {'blob': base64Encode(value)}
                          : value is BigInt
                          ? {'int': value.toString()}
                          : value,
                    )
                    .toList(),
              ),
            )
            .toList()
          ..sort()),
};

final class _Text implements CollectionInitialTextProvider {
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
