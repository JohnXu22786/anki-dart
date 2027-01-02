// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2027 John Tsui

import 'dart:async';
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
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/import_export.pbenum.dart' as csv;
import 'package:sqlite3/common.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

final _created = DateTime.utc(2026, 5, 8, 12);
final _now = DateTime.utc(2026, 5, 9, 12);
int get _nowMillis => _now.millisecondsSinceEpoch;
int get _nowSecs => _nowMillis ~/ 1000;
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

typedef _Snapshot = Map<String, Object?>;
typedef _History = (bool, bool, String?, String?, int, int);

const _oldFront = '<b>Café</b>';
const _oldBack = 'old answer';
const _guidFront = 'Changed front';
const _normalizedFront = '<i>Café</i>';
const _oldGuid = 'target-guid';
const _trigger = 'fixture_csv_late_abort';

void main() {
  for (final policy in const [
    csv.CsvMetadata_DupeResolution.UPDATE,
    csv.CsvMetadata_DupeResolution.PRESERVE,
    csv.CsvMetadata_DupeResolution.DUPLICATE,
  ]) {
    test(
      'physical CSV bounded GUID lookup for 32 unsupplied rows ${policy.name}',
      () async {
        await _withPair((a, _) async {
          final before = a.snapshot();
          final next = a.nextPosition;
          final input = await a.prepare(
            '#tags column:1\n${List.generate(32, (index) => 'current,Scope row $index,answer $index\n').join()}',
            policy: policy,
          );
          expect(input.suppliedGuids, isEmpty);
          expect(input.notes, hasLength(32));
          final originalGuids = input.notes.map((note) => note.guid).toSet();
          expect(originalGuids, hasLength(32));
          a.expectNoOwnedGuidTable();
          a.startTrace();
          _assertResult(await a.executeImport(input), (32, 0, 0));
          a.expectSingleGlobalGuidLookup();
          a.expectNoOwnedGuidTable();
          final expectedIds = _expectedNewIds(before, 'notes', 32);
          final copies = policy == csv.CsvMetadata_DupeResolution.DUPLICATE;
          final expected =
              <({String front, String back, String guid, String tag})>[];
          for (final (index, id) in expectedIds.indexed) {
            final note = (await a.storage.getNote(id))!;
            final source = input.notes[index];
            expect(source.id, copies ? Int64.ZERO : id);
            expect(originalGuids, contains(source.guid));
            if (copies) {
              expect(originalGuids, isNot(contains(note.guid)));
              expect(note.guid, matches(RegExp(r'^[A-Za-z0-9_-]{16}$')));
            } else {
              expect(note.guid, source.guid);
            }
            expected.add((
              front: 'Scope row $index',
              back: 'answer $index',
              guid: note.guid,
              tag: 'current',
            ));
          }
          await a.assertAddedBatch(before, expected, next);
          a.expectGlobalGuidQueryPlan(expected.map((row) => row.guid));
          await a.assertCold(a.snapshot());
        });
      },
    );
  }

  test('physical CSV refuses an existing unowned GUID key TEMP table', () async {
    await _withPair((a, _) async {
      final history = await a.historyHeads();
      final before = a.snapshot();
      final input = await a.prepare(
        '#guid column:1\n$_oldGuid,Changed front,answer\n',
        policy: csv.CsvMetadata_DupeResolution.UPDATE,
      );
      final original = input.notes.map(_noteState).toList();
      a.expectNoOwnedGuidTable();
      a.db.execute(
        'CREATE TEMP TABLE csv_import_global_guid_keys (sentinel TEXT NOT NULL)',
      );
      a.db.execute('INSERT INTO temp.csv_import_global_guid_keys VALUES (?)', [
        'keep actual unowned table',
      ]);
      a.startTrace();
      await expectLater(
        a.executeImport(input),
        throwsA(
          isA<SqliteException>().having(
            (e) => e.message,
            'actual SQLite error',
            contains('already exists'),
          ),
        ),
      );
      expect(a.physicalUpdates, isEmpty);
      expect(a.trace, contains('rollback'));
      expect(
        a.trace.where(
          (sql) =>
              sql.startsWith('drop table temp.csv_import_global_guid_keys'),
        ),
        isEmpty,
      );
      expect(a.db.autocommit, isTrue);
      expect(
        a.db
            .select('SELECT sentinel FROM temp.csv_import_global_guid_keys')
            .single['sentinel'],
        'keep actual unowned table',
      );
      expect(input.notes.map(_noteState).toList(), original);
      expect(a.snapshot(), before);
      expect(a.history(), history);
      // Only the fixture removes its own existing TEMP object, after proving
      // that the actual failed import did not remove or mutate it.
      a.db.execute('DROP TABLE temp.csv_import_global_guid_keys');
      a.expectNoOwnedGuidTable();
      await a.assertHistoryAndCold(before, history);
    });
  });

  for (final supplied in [true, false]) {
    for (final policy in const [
      csv.CsvMetadata_DupeResolution.UPDATE,
      csv.CsvMetadata_DupeResolution.PRESERVE,
      csv.CsvMetadata_DupeResolution.DUPLICATE,
    ]) {
      test(
        'physical CSV ${supplied ? "GUID" : "first-field"} ${policy.name}',
        () async {
          await _withPair((a, _) async {
            final history = await a.historyHeads();
            final admitted = a.snapshot();
            final input = await a.prepare(
              _csvRow(supplied: supplied),
              policy: policy,
            );
            expect(input.suppliedGuids, supplied ? {_oldGuid} : isEmpty);
            expect(
              input.notes.single.guid,
              supplied ? _oldGuid : matches(RegExp(r'^[a-z]{10}$')),
            );
            expect(input.notes.single.id, Int64.ZERO);
            final oldId = a.target;
            final oldGuid = (await a.storage.getNote(oldId))!.guid;
            final incomingGuid = input.notes.single.guid;
            final next = a.nextPosition;
            final result = await a.executeImport(input);
            final expected = switch (policy) {
              csv.CsvMetadata_DupeResolution.UPDATE => (0, 1, 0),
              csv.CsvMetadata_DupeResolution.PRESERVE => (0, 0, 1),
              _ => supplied ? (0, 0, 1) : (1, 0, 0),
            };
            printOnFailure(
              'actual counts ${(result.added, result.updated, result.preserved)}; new IDs ${_newNoteIds(admitted, a.snapshot())}',
            );
            _assertResult(result, expected);
            final front = supplied ? _guidFront : _normalizedFront;
            // Existing input is never assigned an unrelated identity. The
            // explicit copy has an independent generated GUID and database ID.
            expect(input.notes.single.id, Int64.ZERO);
            expect(input.notes.single.guid, incomingGuid);
            final current = (await a.storage.getNote(oldId))!;
            expect(current.id, oldId);
            expect(current.guid, oldGuid);
            if (policy == csv.CsvMetadata_DupeResolution.UPDATE) {
              expect(current.fields, [front, 'new answer']);
              expect(current.tags, ['current']);
              _expectUpdated(
                admitted,
                a.snapshot(),
                oldId,
                front,
                'new answer',
                'current',
              );
              expect(a.nextPosition, next);
            } else if (policy == csv.CsvMetadata_DupeResolution.PRESERVE ||
                supplied &&
                    policy == csv.CsvMetadata_DupeResolution.DUPLICATE) {
              expect(current.fields, [_oldFront, _oldBack]);
              expect(current.tags, ['old']);
              expect(a.snapshot(), admitted);
              expect(a.nextPosition, next);
            } else {
              expect(current.fields, [_oldFront, _oldBack]);
              expect(current.tags, ['old']);
              final id = _newNoteIds(admitted, a.snapshot()).single;
              expect(id, isNot(oldId));
              final copy = (await a.storage.getNote(id))!;
              expect(copy.notetypeId, a.reversed.value);
              expect(copy.guid, isNot(incomingGuid));
              expect(copy.guid, isNot(oldGuid));
              expect(copy.guid, matches(RegExp(r'^[A-Za-z0-9_-]{16}$')));
              expect(copy.fields, [front, 'new answer']);
              expect(copy.tags, ['current']);
              await a.assertAdded(
                admitted,
                id,
                front,
                'new answer',
                copy.guid,
                next,
              );
            }
            // Existing implementation invalidates previous history for every
            // successful nonempty import, even when a duplicate is preserved.
            expect(history.$1, isTrue);
            expect(history.$2, isTrue);
            expect(a.storage.canUndoCollectionOperation, isFalse);
            expect(a.storage.canRedoCollectionOperation, isFalse);
            await a.assertCold(a.snapshot());
            await input.expectFile();
          });
        },
      );
    }
  }

  test(
    'physical CSV first-field global match and unmapped field/tag retention',
    () async {
      await _withPair((a, _) async {
        final before = a.snapshot();
        final input = await a.prepare(
          '#html:true\n<i>Cafe\u0301</i>\n',
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
          deck: a.otherDeck,
          global: true,
          // There is another same first field in Other. Use a unique source
          // field for the global-cross-deck check below instead of ambiguity.
        );
        expect(input.suppliedGuids, isEmpty);
        await expectLater(a.executeImport(input), throwsStateError);
        expect(a.snapshot(), before);
        final unique = await a.prepare(
          '#html:true\n<i>Global only</i>\n',
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
          deck: a.otherDeck,
          global: true,
        );
        expect(unique.mappedIndexes, {0});
        expect(unique.updateTags, isFalse);
        final result = await a.executeImport(unique);
        _assertResult(result, (0, 1, 0));
        final existing = (await a.storage.getNote(a.globalNote))!;
        expect(existing.fields, ['<i>Global only</i>', 'keep global back']);
        expect(existing.tags, ['old']);
        _expectUpdated(
          before,
          a.snapshot(),
          a.globalNote,
          '<i>Global only</i>',
          'keep global back',
          'old',
          stripped: 'Global only',
        );
        await a.assertCold(a.snapshot());
      });
    },
  );

  for (final supplied in [true, false]) {
    for (final policy in const [
      csv.CsvMetadata_DupeResolution.UPDATE,
      csv.CsvMetadata_DupeResolution.PRESERVE,
      csv.CsvMetadata_DupeResolution.DUPLICATE,
    ]) {
      test(
        'physical CSV repeated in same batch ${supplied ? "GUID" : "first-field"} ${policy.name}',
        () async {
          await _withPair((a, _) async {
            final before = a.snapshot();
            final header =
                '#html:true\n#deck column:1\n#tags column:2\n#notetype column:3\n'
                '${supplied ? "#guid column:4\n" : ""}';
            final prefix =
                'Target,current,Basic (and reversed card),${supplied ? "batch-guid," : ""}';
            final data =
                '$header${prefix}Batch front,first\n${prefix}Batch front,last\n';
            final input = await a.prepare(data, policy: policy);
            final guidBefore = input.notes.map((n) => n.guid).toList();
            final next = a.nextPosition;
            final result = await a.executeImport(input);
            final copy =
                !supplied && policy == csv.CsvMetadata_DupeResolution.DUPLICATE;
            final update = policy == csv.CsvMetadata_DupeResolution.UPDATE;
            _assertResult(
              result,
              copy
                  ? (2, 0, 0)
                  : update
                  ? (1, 1, 0)
                  : (1, 0, 1),
            );
            final ids = _newNoteIds(before, a.snapshot());
            expect(ids, hasLength(copy ? 2 : 1));
            final expectedBacks = copy
                ? ['first', 'last']
                : [update ? 'last' : 'first'];
            final notes = [
              for (final id in ids) (await a.storage.getNote(id))!,
            ];
            expect(
              notes.map((n) => n.fields.last),
              unorderedEquals(expectedBacks),
            );
            expect(notes.map((n) => n.guid).toSet(), hasLength(notes.length));
            for (final note in notes) {
              expect(note.fields.first, 'Batch front');
              expect(note.tags, ['current']);
              final cards = await a.storage.allCardsOfNote(note.id);
              expect(cards.map((c) => c.templateIdx), unorderedEquals([0, 1]));
              expect(cards.map((c) => c.deckId).toSet(), {a.targetDeck});
              expect(cards.map((c) => c.due).toSet(), hasLength(1));
              if (copy) {
                expect(guidBefore, isNot(contains(note.guid)));
              } else {
                expect(note.guid, supplied ? 'batch-guid' : guidBefore.first);
              }
            }
            expect(a.nextPosition, next + (copy ? 2 : 1));
            expect(input.notes.first.id, copy ? Int64.ZERO : ids.single);
            expect(input.notes.last.id, Int64.ZERO);
            final expectedIds = _expectedNewIds(before, 'notes', copy ? 2 : 1);
            expect(ids, unorderedEquals(expectedIds));
            // Exact ID/first-vs-last assignment follows the real CSV order,
            // and the RNG is not an expected oracle: match its observed new
            // GUID only after separately checking distinctness and syntax.
            final expectedRows =
                <({String front, String back, String guid, String tag})>[];
            for (final (index, id) in expectedIds.indexed) {
              final actual = notes.singleWhere((note) => note.id == id);
              final guid = copy
                  ? actual.guid
                  : (supplied ? 'batch-guid' : guidBefore.first);
              if (copy) {
                expect(guid, matches(RegExp(r'^[A-Za-z0-9_-]{16}$')));
                expect(guidBefore, isNot(contains(guid)));
              }
              expectedRows.add((
                front: 'Batch front',
                back: expectedBacks[index],
                guid: guid,
                tag: 'current',
              ));
            }
            await a.assertAddedBatch(before, expectedRows, next);
            await a.assertCold(a.snapshot());
          });
        },
      );
    }
  }

  test(
    'physical CSV ambiguous authoritative GUID never chooses arbitrary existing note',
    () async {
      await _withPair((a, _) async {
        final history = await a.historyHeads();
        final before = a.snapshot();
        final input = await a.prepare(
          '#guid column:1\nmulti-deck-guid,changed,answer\n',
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
          global: true,
        );
        await expectLater(
          a.executeImport(input),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'reason',
              'More than one note matches the imported GUID.',
            ),
          ),
        );
        expect(input.notes.single.id, Int64.ZERO);
        expect(a.snapshot(), before);
        expect(a.history(), history);
        await a.assertHistoryAndCold(before, history);
      });
    },
  );

  for (final policy in const [
    csv.CsvMetadata_DupeResolution.UPDATE,
    csv.CsvMetadata_DupeResolution.PRESERVE,
    csv.CsvMetadata_DupeResolution.DUPLICATE,
  ]) {
    test(
      'physical CSV unseen explicit GUID remains authoritative in ${policy.name}',
      () async {
        await _withPair((a, _) async {
          final before = a.snapshot();
          final next = a.nextPosition;
          final input = await a.prepare(
            '#html:true\n#guid column:1\n#tags column:2\n  fresh-guid  ,current,<b>Café</b>,new distinct answer\n',
            policy: policy,
          );
          expect(input.suppliedGuids, {'fresh-guid'});
          expect(input.notes.single.guid, 'fresh-guid');
          final result = await a.executeImport(input);
          final after = a.snapshot();
          printOnFailure(
            'actual counts ${(result.added, result.updated, result.preserved)}; new IDs ${_newNoteIds(before, after)}',
          );
          _assertResult(result, (1, 0, 0));
          final id = _newNoteIds(before, after).single;
          expect(input.notes.single.id, id);
          expect((await a.storage.getNote(id))!.guid, 'fresh-guid');
          expect((await a.storage.getNote(a.target))!.fields, [
            _oldFront,
            _oldBack,
          ]);
          await a.assertAdded(
            before,
            id,
            _oldFront,
            'new distinct answer',
            'fresh-guid',
            next,
          );
          await a.assertCold(after);
        });
      },
    );

    for (final scopeCase in ['ambiguous', 'foreign type', 'foreign deck']) {
      test(
        'physical CSV explicit GUID $scopeCase fail closed ${policy.name}',
        () async {
          await _withPair((a, _) async {
            final history = await a.historyHeads();
            final before = a.snapshot();
            final (guid, deck) = switch (scopeCase) {
              'ambiguous' => ('multi-deck-guid', a.targetDeck),
              'foreign type' => ('different-type', a.targetDeck),
              _ => ('global-only', a.otherDeck),
            };
            final input = await a.prepare(
              '#guid column:1\n$guid,Would be unsafe,answer\n',
              policy: policy,
              deck: deck,
            );
            final original = input.notes.map(_noteState).toList();
            final reason = switch (scopeCase) {
              'ambiguous' => 'More than one note matches the imported GUID.',
              'foreign type' =>
                'The imported GUID belongs to a different note type.',
              _ => 'The imported GUID is outside the selected deck.',
            };
            a.expectNoOwnedGuidTable();
            a.startTrace();
            await expectLater(
              a.executeImport(input),
              throwsA(
                isA<StateError>().having((e) => e.message, 'reason', reason),
              ),
              reason: 'explicit GUID $guid must not rebind identity',
            );
            expect(a.physicalUpdates, isEmpty);
            expect(a.trace, contains('rollback'));
            a.expectSingleGlobalGuidLookup();
            a.expectNoOwnedGuidTable();
            expect(a.db.autocommit, isTrue);
            expect(input.notes.map(_noteState).toList(), original);
            expect(a.snapshot(), before);
            expect(a.history(), history);
            await a.assertHistoryAndCold(before, history);
          });
        },
      );
    }
  }

  for (final policy in const [
    csv.CsvMetadata_DupeResolution.UPDATE,
    csv.CsvMetadata_DupeResolution.PRESERVE,
    csv.CsvMetadata_DupeResolution.DUPLICATE,
  ]) {
    for (final acrossType in [true, false]) {
      test(
        'physical CSV repeated new GUID across ${acrossType ? "type" : "deck"} rolls back ${policy.name}',
        () async {
          await _withPair((a, _) async {
            final history = await a.historyHeads();
            final before = a.snapshot();
            final input = await a.prepare(
              '#deck column:1\n#notetype column:2\n#guid column:3\n'
              'Target,Basic (and reversed card),batch-scope-guid,First,answer\n'
              '${acrossType ? "Target,Basic" : "Other,Basic (and reversed card)"},batch-scope-guid,Second,answer\n',
              policy: policy,
            );
            final original = input.notes.map(_noteState).toList();
            a.expectNoOwnedGuidTable();
            a.startTrace();
            final reason = acrossType
                ? 'The imported GUID belongs to a different note type.'
                : 'The imported GUID is outside the selected deck.';
            await expectLater(
              a.executeImport(input),
              throwsA(
                isA<StateError>().having((e) => e.message, 'reason', reason),
              ),
            );
            // The first row really inserted its identity before the
            // conflicting second row; actual rollback must restore everything.
            expect(
              a.noteUpdates,
              contains(_expectedNewIds(before, 'notes', 1).single.toInt()),
            );
            expect(a.trace, contains('rollback'));
            a.expectSingleGlobalGuidLookup();
            a.expectNoOwnedGuidTable();
            expect(a.db.autocommit, isTrue);
            expect(input.notes.map(_noteState).toList(), original);
            expect(a.snapshot(), before);
            expect(a.history(), history);
            await a.assertHistoryAndCold(before, history);
          });
        },
      );
    }
  }

  test(
    'physical CSV global first-field preserve rejects ambiguity, duplicate creates independent copy',
    () async {
      await _withPair((a, _) async {
        final before = a.snapshot();
        const data =
            '#html:true\n#tags column:1\ncurrent,<i>Cafe\u0301</i>,new answer\n';
        final preserve = await a.prepare(
          data,
          policy: csv.CsvMetadata_DupeResolution.PRESERVE,
          global: true,
        );
        await expectLater(a.executeImport(preserve), throwsStateError);
        expect(a.snapshot(), before);
        final duplicate = await a.prepare(
          data,
          policy: csv.CsvMetadata_DupeResolution.DUPLICATE,
          global: true,
        );
        final next = a.nextPosition;
        _assertResult(await a.executeImport(duplicate), (1, 0, 0));
        final id = _newNoteIds(before, a.snapshot()).single;
        final note = (await a.storage.getNote(id))!;
        expect(note.guid, isNot(duplicate.notes.single.guid));
        expect(duplicate.notes.single.id, Int64.ZERO);
        await a.assertAdded(
          before,
          id,
          _normalizedFront,
          'new answer',
          note.guid,
          next,
        );
        await a.assertCold(a.snapshot());
      });
    },
  );

  test(
    'physical CSV blank GUID column uses first field and preserves unmapped tags',
    () async {
      await _withPair((a, _) async {
        final before = a.snapshot();
        final input = await a.prepare(
          '#guid column:1\n   ,Café\n',
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
        );
        expect(input.suppliedGuids, isEmpty);
        expect(input.notes.single.guid, matches(RegExp(r'^[a-z]{10}$')));
        expect(input.mappedIndexes, {0});
        expect(input.updateTags, isFalse);
        _assertResult(await a.executeImport(input), (0, 1, 0));
        expect((await a.storage.getNote(a.target))!.fields, ['Café', _oldBack]);
        expect((await a.storage.getNote(a.target))!.tags, ['old']);
        _expectUpdated(before, a.snapshot(), a.target, 'Café', _oldBack, 'old');
        await a.assertCold(a.snapshot());
      });
    },
  );

  test(
    'physical CSV original deck matches a genuinely filtered card without changing its schedule',
    () async {
      await _withPair((a, _) async {
        final built = await a.storage.buildFilteredDeck(
          deck_proto.FilteredDeckForUpdate(
            id: Int64.ZERO,
            name: 'CSV filtered fixture',
            config: deck_proto.Deck_Filtered(reschedule: false)
              ..searchTerms.add(
                deck_proto.Deck_Filtered_SearchTerm(
                  search: 'nid:${a.target}',
                  limit: 10,
                  order: deck_proto.Deck_Filtered_SearchTerm_Order.RANDOM,
                ),
              ),
            allowEmpty: false,
          ),
        );
        expect(built.cardsMoved, 2);
        final cards = await a.storage.allCardsOfNote(a.target);
        expect(cards.map((c) => c.deckId).toSet(), {built.deckId});
        expect(cards.map((c) => c.originalDeckId).toSet(), {a.targetDeck});
        final before = a.snapshot();
        final input = await a.prepare(
          _csvRow(supplied: false),
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
        );
        final result = await a.executeImport(input);
        _assertResult(result, (0, 1, 0));
        _expectUpdated(
          before,
          a.snapshot(),
          a.target,
          _normalizedFront,
          'new answer',
          'current',
        );
        await a.assertCold(a.snapshot());
      });
    },
  );

  for (final policy in const [
    csv.CsvMetadata_DupeResolution.UPDATE,
    csv.CsvMetadata_DupeResolution.PRESERVE,
    csv.CsvMetadata_DupeResolution.DUPLICATE,
  ]) {
    test(
      'physical CSV GUID comparison is binary exact in ${policy.name}',
      () async {
        await _withPair((a, _) async {
          final oldId = await a.add(
            a.reversed,
            a.targetDeck,
            'Case-Key',
            'Case existing',
            'Original',
            'current',
          );
          final before = a.snapshot();
          final next = a.nextPosition;
          final input = await a.prepare(
            '#guid column:1\n#tags column:2\n'
            'Case-Key,current,Case changed,Updated\n'
            'case-key,current,Case existing,Independent\n',
            policy: policy,
          );
          expect(input.suppliedGuids, {'Case-Key', 'case-key'});
          final update = policy == csv.CsvMetadata_DupeResolution.UPDATE;
          _assertResult(
            await a.executeImport(input),
            update ? (1, 1, 0) : (1, 0, 1),
          );
          expect(input.notes.first.id, Int64.ZERO);
          final addedId = _expectedNewIds(before, 'notes', 1).single;
          expect(input.notes.last.id, addedId);
          final existing = (await a.storage.getNote(oldId))!;
          expect(existing.guid, 'Case-Key');
          expect(
            existing.fields,
            update
                ? ['Case changed', 'Updated']
                : ['Case existing', 'Original'],
          );
          final expectedBefore = update
              ? _updatedSnapshot(
                  before,
                  oldId,
                  'Case changed',
                  'Updated',
                  'current',
                )
              : before;
          await a.assertAdded(
            expectedBefore,
            addedId,
            'Case existing',
            'Independent',
            'case-key',
            next,
          );
          await a.assertCold(a.snapshot());
        });
      },
    );

    test(
      'physical CSV blank and reserved explicit GUIDs in one batch ${policy.name}',
      () async {
        await _withPair((a, _) async {
          final before = a.snapshot();
          final next = a.nextPosition;
          final input = await a.prepare(
            '#guid column:1\n#tags column:2\n'
            ',current,Generated front,Generated answer\n'
            'reserved-guid,current,Explicit front,Explicit answer\n',
            policy: policy,
          );
          final generatedSource = input.notes.first.guid;
          expect(generatedSource, matches(RegExp(r'^[a-z]{10}$')));
          expect(input.suppliedGuids, {'reserved-guid'});
          expect(generatedSource, isNot('reserved-guid'));
          expect(input.notes.last.guid, 'reserved-guid');
          _assertResult(await a.executeImport(input), (2, 0, 0));
          final ids = _expectedNewIds(before, 'notes', 2);
          final first = (await a.storage.getNote(ids.first))!;
          final copy = policy == csv.CsvMetadata_DupeResolution.DUPLICATE;
          if (copy) {
            expect(input.notes.first.id, Int64.ZERO);
            expect(first.guid, matches(RegExp(r'^[A-Za-z0-9_-]{16}$')));
            expect(first.guid, isNot(generatedSource));
          } else {
            expect(input.notes.first.id, ids.first);
            expect(first.guid, generatedSource);
          }
          expect(input.notes.last.id, ids.last);
          expect((await a.storage.getNote(ids.last))!.guid, 'reserved-guid');
          await a.assertAddedBatch(before, [
            (
              front: 'Generated front',
              back: 'Generated answer',
              guid: copy ? first.guid : generatedSource,
              tag: 'current',
            ),
            (
              front: 'Explicit front',
              back: 'Explicit answer',
              guid: 'reserved-guid',
              tag: 'current',
            ),
          ], next);
          await a.assertCold(a.snapshot());
        });
      },
    );
  }

  for (final hasTargetMembership in [true, false]) {
    test(
      'physical CSV explicit GUID filtered siblings ${hasTargetMembership ? "retain selected original deck membership" : "reject outside original deck"}',
      () async {
        await _withPair((a, _) async {
          final initial = await a.storage.allCardsOfNote(a.target);
          expect(initial.map((c) => c.templateIdx), unorderedEquals([0, 1]));
          // Construct the isolated split-deck sibling fixture; the actual
          // public filtered-deck operation below is what records original deck.
          for (final c in initial) {
            if (!hasTargetMembership || c.templateIdx == 1) {
              a.db.execute('UPDATE cards SET did=? WHERE id=?', [
                a.otherDeck.toInt(),
                c.id.toInt(),
              ]);
              expect(a.db.updatedRows, 1);
            }
          }
          final built = await a.storage.buildFilteredDeck(
            deck_proto.FilteredDeckForUpdate(
              id: Int64.ZERO,
              name: 'CSV split sibling filtered fixture',
              config: deck_proto.Deck_Filtered(reschedule: false)
                ..searchTerms.add(
                  deck_proto.Deck_Filtered_SearchTerm(
                    search: 'nid:${a.target}',
                    limit: 10,
                    order: deck_proto.Deck_Filtered_SearchTerm_Order.RANDOM,
                  ),
                ),
              allowEmpty: false,
            ),
          );
          expect(built.cardsMoved, 2);
          final actual = await a.storage.allCardsOfNote(a.target);
          expect(actual.map((c) => c.deckId).toSet(), {built.deckId});
          expect(
            actual.map((c) => c.originalDeckId).toSet(),
            hasTargetMembership ? {a.targetDeck, a.otherDeck} : {a.otherDeck},
          );
          final history = await a.historyHeads();
          final before = a.snapshot();
          final input = await a.prepare(
            _csvRow(supplied: true),
            policy: csv.CsvMetadata_DupeResolution.UPDATE,
          );
          if (hasTargetMembership) {
            _assertResult(await a.executeImport(input), (0, 1, 0));
            _expectUpdated(
              before,
              a.snapshot(),
              a.target,
              _guidFront,
              'new answer',
              'current',
            );
            await a.assertCold(a.snapshot());
          } else {
            final original = input.notes.map(_noteState).toList();
            a.startTrace();
            await expectLater(
              a.executeImport(input),
              throwsA(
                isA<StateError>().having(
                  (e) => e.message,
                  'reason',
                  'The imported GUID is outside the selected deck.',
                ),
              ),
            );
            expect(a.physicalUpdates, isEmpty);
            expect(a.trace, contains('rollback'));
            expect(a.db.autocommit, isTrue);
            expect(input.notes.map(_noteState).toList(), original);
            expect(a.snapshot(), before);
            expect(a.history(), history);
            await a.assertHistoryAndCold(before, history);
          }
        });
      },
    );
  }

  test(
    'physical CSV normal parser keeps explicit repeats and reserves generated GUIDs',
    () async {
      await _withPair((a, _) async {
        final before = a.snapshot();
        final input = await a.prepare(
          '#deck column:1\n#notetype column:2\n#guid column:3\n#tags column:4\n'
          'Target,Basic (and reversed card),  shared-guid  ,current,Front one,Back one\n'
          'Other,Basic,shared-guid,old,Front two,Back two\n'
          'Target,Basic (and reversed card),,current,Front three,Back three\n'
          'Other,Basic,   ,old,Front four,Back four\n'
          'Target,Basic (and reversed card),Shared-Guid,current,Front five,Back five\n',
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
        );
        expect(input.suppliedGuids, {'shared-guid', 'Shared-Guid'});
        expect(
          input.notes.map((n) => n.guid).where(input.suppliedGuids.contains),
          ['shared-guid', 'shared-guid', 'Shared-Guid'],
        );
        final generated = [input.notes[2].guid, input.notes[3].guid];
        expect(generated, everyElement(matches(RegExp(r'^[a-z]{10}$'))));
        expect(generated.toSet(), hasLength(2));
        expect(generated.toSet().intersection(input.suppliedGuids), isEmpty);
        expect(input.notes.map((n) => n.fields), [
          ['Front one', 'Back one'],
          ['Front two', 'Back two'],
          ['Front three', 'Back three'],
          ['Front four', 'Back four'],
          ['Front five', 'Back five'],
        ]);
        expect(input.notes.map((n) => n.tags), [
          ['current'],
          ['old'],
          ['current'],
          ['old'],
          ['current'],
        ]);
        expect(input.notes.map((n) => n.notetypeId), [
          a.reversed.value,
          a.basic.value,
          a.reversed.value,
          a.basic.value,
          a.reversed.value,
        ]);
        expect(input.destinations, [
          a.targetDeck,
          a.otherDeck,
          a.targetDeck,
          a.otherDeck,
          a.targetDeck,
        ]);
        expect(input.names, ['Target', 'Other', 'Target', 'Other', 'Target']);
        expect(input.mappedIndexes, {0, 1});
        expect(input.updateTags, isTrue);
        // An independent legal CSV with no GUID column, not a ragged row.
        final absent = await a.prepare(
          '#deck column:1\n#notetype column:2\n#tags column:3\n'
          'Target,Basic (and reversed card),current,Absent first,Answer first\n'
          'Other,Basic,old,Absent second,Answer second\n',
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
        );
        expect(absent.suppliedGuids, isEmpty);
        expect(
          absent.notes.map((n) => n.guid),
          everyElement(matches(RegExp(r'^[a-z]{10}$'))),
        );
        expect(absent.notes.map((n) => n.guid).toSet(), hasLength(2));
        expect(absent.notes.map((n) => n.fields), [
          ['Absent first', 'Answer first'],
          ['Absent second', 'Answer second'],
        ]);
        expect(absent.notes.map((n) => n.tags), [
          ['current'],
          ['old'],
        ]);
        expect(absent.notes.map((n) => n.notetypeId), [
          a.reversed.value,
          a.basic.value,
        ]);
        expect(absent.destinations, [a.targetDeck, a.otherDeck]);
        expect(absent.names, ['Target', 'Other']);
        expect(a.snapshot(), before);
        await a.assertCold(before);
      });
    },
  );

  for (final removeExplicit in [true, false]) {
    test(
      'physical CSV approved GUID set cannot be ${removeExplicit ? "removed" : "expanded"} while queued',
      () async {
        await _withPair((a, _) async {
          final input = await a.prepare(
            removeExplicit
                ? _csvRow(supplied: true)
                : '#html:true\n#deck column:1\n#tags column:2\n#notetype column:3\n#guid column:4\n'
                      'Target,current,Basic (and reversed card),,<i>Cafe\u0301</i>,new answer\n',
            policy: csv.CsvMetadata_DupeResolution.UPDATE,
          );
          expect(input.suppliedGuids, removeExplicit ? {_oldGuid} : isEmpty);
          final before = a.snapshot();
          final entered = Completer<void>();
          final release = Completer<void>();
          final held = a.storage.runUndoableCollectionOperation(
            label: 'real CSV authority queue fixture',
            apply: () async {
              entered.complete();
              await release.future;
              await a.storage.executeBatch(
                'UPDATE cards SET flags=1 WHERE id=${a.controlCard.toInt()}',
              );
            },
          );
          late Future<CollectionCsvImportResult> queued;
          try {
            await entered.future;
            queued = a.executeImport(input);
            if (removeExplicit) {
              input.suppliedGuids.clear();
            } else {
              expect(input.suppliedGuids.add(input.notes.single.guid), isTrue);
            }
          } finally {
            if (!release.isCompleted) release.complete();
          }
          expect(await held, isTrue);
          _assertResult(await queued, (0, 1, 0));
          expect(input.notes.single.id, Int64.ZERO);
          final expectedBefore = _clone(before);
          final row = _tableRows(
            expectedBefore,
            'cards',
          ).singleWhere((r) => r['id'] == _cell(a.controlCard.toInt()));
          row['flags'] = _cell(1);
          _sortRows(_tableRows(expectedBefore, 'cards'));
          _expectUpdated(
            expectedBefore,
            a.snapshot(),
            a.target,
            removeExplicit ? _guidFront : _normalizedFront,
            'new answer',
            'current',
          );
          await a.assertCold(a.snapshot());
        });
      },
    );
  }

  test(
    'physical CSV late trigger rolls back earlier actual update and caller state',
    () async {
      await _withPair((a, _) async {
        a.db.execute("""
CREATE TRIGGER $_trigger BEFORE INSERT ON notes
WHEN NEW.guid='late-guid'
BEGIN SELECT RAISE(ABORT, 'fixture CSV late abort'); END
""");
        final history = await a.historyHeads();
        final before = a.snapshot();
        final input = await a.prepare(
          '#guid column:1\n$_oldGuid,Updated first,answer\nlate-guid,Late row,answer\n',
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
        );
        final original = input.notes.map(_noteState).toList();
        a.startTrace();
        await expectLater(
          a.executeImport(input),
          throwsA(
            isA<SqliteException>().having(
              (e) => e.message,
              'reason',
              contains('fixture CSV late abort'),
            ),
          ),
        );
        expect(a.noteUpdates, contains(a.target.toInt()));
        expect(
          a.trace.any((s) => s.trim().toLowerCase() == 'rollback'),
          isTrue,
        );
        expect(a.db.autocommit, isTrue);
        expect(input.notes.map(_noteState).toList(), original);
        expect(a.snapshot(), before);
        expect(a.history(), history);
        await a.assertHistoryAndCold(before, history);
        a.db.execute('DROP TRIGGER $_trigger');
        final retryBefore = a.snapshot();
        final retryNext = a.nextPosition;
        final result = await a.executeImport(input);
        _assertResult(result, (1, 1, 0));
        expect((await a.storage.getNote(a.target))!.fields, [
          'Updated first',
          'answer',
        ]);
        expect(_newNoteIds(retryBefore, a.snapshot()), hasLength(1));
        // Only this existing update is authorized before checking the exact
        // independent new note and both raw cards against the old baseline.
        final expectedUpdated = _updatedSnapshot(
          retryBefore,
          a.target,
          'Updated first',
          'answer',
          'old',
        );
        await a.assertAddedBatch(expectedUpdated, [
          (front: 'Late row', back: 'answer', guid: 'late-guid', tag: ''),
        ], retryNext);
        expect(input.notes.first.id, Int64.ZERO);
        expect(
          input.notes.last.id,
          _expectedNewIds(retryBefore, 'notes', 1).single,
        );
        await a.assertCold(a.snapshot());
      });
    },
  );

  test(
    'physical CSV approved catalog and queued shared caller identity stay bound',
    () async {
      await _withPair((a, _) async {
        final stale = await a.prepare(
          '#notetype column:1\nBasic (and reversed card),Catalog row,answer\n',
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
        );
        final before = a.snapshot();
        final oldName = a.db.select('SELECT name FROM notetypes WHERE id=?', [
          a.reversed.value.toInt(),
        ]).single['name'];
        // Explicit disposable catalog change after approval; do not call a
        // simulated preview provider or manufacture a fresh catalog receipt.
        a.db.execute('UPDATE notetypes SET name=? WHERE id=?', [
          'Renamed fixture',
          a.reversed.value.toInt(),
        ]);
        expect(a.db.updatedRows, 1);
        final changed = a.snapshot();
        await expectLater(a.executeImport(stale), throwsFormatException);
        expect(a.snapshot(), changed);
        expect(stale.notes.single.id, Int64.ZERO);
        a.db.execute('UPDATE notetypes SET name=? WHERE id=?', [
          oldName,
          a.reversed.value.toInt(),
        ]);
        expect(a.snapshot(), before);
        final input = await a.prepare(
          '#guid column:1\nqueued-guid,Queued row,answer\n',
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
        );
        final next = a.nextPosition;
        final one = a.executeImport(input);
        final two = a.executeImport(input);
        final failed = expectLater(two, throwsStateError);
        _assertResult(await one, (1, 0, 0));
        final committed = input.notes.single.id;
        await failed;
        expect(committed, isNot(Int64.ZERO));
        expect(input.notes.single.id, committed);
        expect(_newNoteIds(before, a.snapshot()), [committed]);
        expect((await a.storage.getNote(committed))!.guid, 'queued-guid');
        await a.assertAdded(
          before,
          committed,
          'Queued row',
          'answer',
          'queued-guid',
          next,
          tag: '',
        );
        await a.assertCold(a.snapshot());
      });
    },
  );

  test(
    'physical CSV committed acknowledgement failure is not replayed',
    () async {
      await _withPair((a, _) async {
        final history = await a.historyHeads();
        final before = a.snapshot();
        final input = await a.prepare(
          _csvRow(supplied: true),
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
        );
        a.startTrace();
        a.failAcknowledgement = true;
        await expectLater(
          a.executeImport(input),
          throwsA(
            isA<CollectionCsvImportCommittedFlushException>().having(
              (e) => e.cause,
              'cause',
              same(a.ackError),
            ),
          ),
        );
        expect(a.faultCount, 1);
        expect(a.db.autocommit, isTrue);
        expect(a.trace.any((s) => s.trim().toLowerCase() == 'commit'), isTrue);
        expect(
          a.trace.any((s) => s.trim().toLowerCase() == 'rollback'),
          isFalse,
        );
        expect(a.history(), isNot(history));
        expect(a.storage.canUndoCollectionOperation, isFalse);
        expect(a.storage.canRedoCollectionOperation, isFalse);
        final committed = a.snapshot();
        expect(a.ackSnapshot, committed);
        _expectUpdated(
          before,
          committed,
          a.target,
          _guidFront,
          'new answer',
          'current',
        );
        expect(input.notes.single.id, Int64.ZERO);
        a.failAcknowledgement = false;
        // No automatic replay of the old import. Cold physical readback and
        // explicit fresh source are separate actions.
        await a.assertCold(committed);
        final fresh = await a.prepare(
          _csvRow(supplied: true),
          policy: csv.CsvMetadata_DupeResolution.UPDATE,
        );
        _assertResult(await a.executeImport(fresh), (0, 0, 1));
        expect(a.snapshot(), committed);
        await a.assertCold(committed);
      });
    },
  );
}

String _csvRow({required bool supplied}) =>
    '#html:true\n#deck column:1\n#tags column:2\n#notetype column:3\n'
    '${supplied ? "#guid column:4\n" : ""}'
    'Target,current,Basic (and reversed card),'
    '${supplied ? "$_oldGuid,$_guidFront" : "<i>Cafe\u0301</i>"},new answer\n';

void _assertResult(CollectionCsvImportResult result, (int, int, int) expected) {
  expect((result.added, result.updated, result.preserved), expected);
}

Object _noteState(Note n) => (
  n.id,
  n.guid,
  n.notetypeId,
  n.mtimeSecs,
  n.usn,
  jsonEncode(n.fields),
  jsonEncode(n.tags),
  n.sortField,
  n.checksum,
);

class _Input {
  _Input(
    this.file,
    this.bytes,
    this.notes,
    this.destinations,
    this.names,
    this.catalog,
    this.mappedIndexes,
    this.updateTags,
    this.suppliedGuids,
    this.policy,
    this.scope,
    this.deck,
  );
  final File file;
  final List<int> bytes;
  final List<Note> notes;
  final List<Int64>? destinations;
  final List<String>? names;
  final Map<NotetypeId, List<int>>? catalog;
  final Set<int> mappedIndexes;
  final bool updateTags;
  final Set<String> suppliedGuids;
  final csv.CsvMetadata_DupeResolution policy;
  final csv.CsvMetadata_MatchScope scope;
  final Int64 deck;

  Future<void> expectFile() async {
    expect(await file.readAsBytes(), bytes);
    expect(
      sha256.convert(await file.readAsBytes()).toString(),
      sha256.convert(bytes).toString(),
    );
  }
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
  late NotetypeId basic, reversed;
  late Int64 targetDeck, otherDeck, target, globalNote, controlCard;
  bool opened = false;
  bool seeding = false;
  bool failAcknowledgement = false;
  int faultCount = 0;
  int inputIndex = 0;
  final inputs = <_Input>[];
  final sourceFailures = <(Object, StackTrace)>[];
  final ackError = StateError('fixture CSV committed acknowledgement lost');
  _Snapshot? ackSnapshot;
  final trace = <String>[];
  final rawTrace = <String>[];
  final noteUpdates = <int>[];
  final physicalUpdates = <String>[];
  StreamSubscription<SqliteUpdate>? updateSubscription;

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
          if (failAcknowledgement &&
              faultCount == 0 &&
              db.autocommit &&
              trace.any((s) => s.trim().toLowerCase() == 'commit')) {
            ackSnapshot = snapshot();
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

  Future<Int64> add(
    NotetypeId type,
    Int64 deck,
    String guid,
    String front,
    String back,
    String tag,
  ) async {
    final note = Note(
      notetypeId: type.value,
      guid: guid,
      fields: [front, back],
      tags: [tag],
    );
    final added = await storage.addNoteToDeck(note, deck);
    expect(added.generatedCardCount, type == reversed ? 2 : 1);
    return note.id;
  }

  Future<void> seed() async {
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
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    basic = types.singleWhere((t) => t.name == 'Basic').id;
    reversed = types
        .singleWhere((t) => t.name == 'Basic (and reversed card)')
        .id;
    targetDeck = (await storage.getOrCreateNormalDeck('Target')).id;
    otherDeck = (await storage.getOrCreateNormalDeck('Other')).id;
    expect(targetDeck, isNot(otherDeck));
    await storage.writeCollectionConfig('normalize_note_text', true);
    await add(
      basic,
      targetDeck,
      'different-type',
      _oldFront,
      'type control',
      'current',
    );
    final other = await add(
      reversed,
      otherDeck,
      'multi-deck-guid',
      _oldFront,
      'other deck control',
      'current',
    );
    await add(
      reversed,
      targetDeck,
      'multi-deck-guid',
      'other distinct',
      'same GUID scope control',
      'current',
    );
    await add(
      reversed,
      targetDeck,
      'different-guid',
      _guidFront,
      'different GUID control',
      'current',
    );
    globalNote = await add(
      reversed,
      targetDeck,
      'global-only',
      'Global only',
      'keep global back',
      'old',
    );
    target = await add(
      reversed,
      targetDeck,
      _oldGuid,
      _oldFront,
      _oldBack,
      'old',
    );
    final targetNote = (await storage.getNote(target))!;
    expect(targetNote.checksum, _checksum('Café'));
    final candidates = storage.getNoteFieldsByChecksum(
      reversed.value,
      targetNote.checksum!,
    );
    expect(candidates.map((x) => x.noteId), unorderedEquals([target, other]));
    final cards = await storage.allCardsOfNote(target);
    expect(cards.map((c) => c.templateIdx), unorderedEquals([0, 1]));
    final scheduled = cards.singleWhere((c) => c.templateIdx == 0).id;
    controlCard = (await storage.allCardsOfNote(other)).first.id;
    db.execute(
      'UPDATE cards SET type=2,queue=2,due=11,ivl=9,factor=2200,reps=3,lapses=1,data=? WHERE id=?',
      [
        jsonEncode({'lrt': _reviewId ~/ 1000, 'cd': 'opaque'}),
        scheduled.toInt(),
      ],
    );
    expect(db.updatedRows, 1);
    db.execute('INSERT INTO revlog VALUES (?,?,0,3,9,5,2200,500,1)', [
      _reviewId,
      scheduled.toInt(),
    ]);
    db.execute('INSERT INTO graves(usn,oid,type) VALUES(-1,?,1)', [
      _reviewId - 100,
    ]);
    final bits = ByteData(8)..setUint64(0, 0x3ff0000000000001, Endian.big);
    db.execute('UPDATE notes SET sfld=?,flags=7,data=? WHERE id=?', [
      bits.getFloat64(0, Endian.big),
      'opaque fixture',
      other.toInt(),
    ]);
    expect(db.updatedRows, 1);
    expect(
      db
          .select('SELECT typeof(sfld) FROM notes WHERE id=?', [other.toInt()])
          .single
          .columnAt(0),
      'real',
    );
    // Prove both original note identity/opaque metadata survive update.
    db.execute('UPDATE notes SET flags=3,data=? WHERE id=?', [
      'target opaque',
      target.toInt(),
    ]);
    expect(db.updatedRows, 1);
    await storage.optimize();
    expect(await storage.quickCheckCorrupt(), isFalse);
    await expectMedia();
    await close();
    seeding = false;
  }

  int get nextPosition => storage.readCollectionConfig('nextPos') as int;

  Future<_Input> prepare(
    String data, {
    required csv.CsvMetadata_DupeResolution policy,
    Int64? deck,
    bool global = false,
  }) async {
    final bytes = utf8.encode(data);
    final file = File('${directory.path}/source-${++inputIndex}.csv');
    await file.writeAsBytes(bytes, flush: true);
    final document = parseLocalCsvDocument(
      await file.readAsBytes(),
      csv.CsvMetadata_Delimiter.COMMA,
    );
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final typeMap = {
      for (final type in types) type.name: (type.id.value, type.fields.length),
    };
    final metadata =
        buildLocalCsvMetadata(
            document,
            delimiter: document.delimiter,
            notetypeId: reversed.value,
            deckId: deck ?? targetDeck,
            fieldCount: 2,
          )
          ..dupeResolution = policy
          ..matchScope = global
              ? csv.CsvMetadata_MatchScope.NOTETYPE
              : csv.CsvMetadata_MatchScope.NOTETYPE_AND_DECK;
    final deckColumn = document.directiveColumn('deck');
    final (notes, destinations) = localCsvBatch(
      document,
      metadata,
      storage.csvDecks,
      typeMap,
      typeIndex: LocalCsvNotetypeIndex(typeMap),
    );
    final fields = metadata.globalNotetype.fieldColumns;
    final input = _Input(
      file,
      bytes,
      notes,
      deckColumn == null ? null : destinations,
      deckColumn == null
          ? null
          : [
              for (final row in document.rows)
                localCsvRowDeckName(row, deckColumn),
            ],
      document.directiveColumn('notetype') == null
          ? null
          : {
              for (final type in types)
                type.id: List<int>.unmodifiable(type.toProto().writeToBuffer()),
            },
      {
        for (var index = 0; index < fields.length; index++)
          if (fields[index] > 0) index,
      },
      metadata.tagsColumn > 0,
      localCsvGuidValuesToMatch(document, metadata),
      policy,
      deckColumn == null
          ? metadata.matchScope
          : csv.CsvMetadata_MatchScope.NOTETYPE_AND_DECK,
      metadata.deckId,
    );
    inputs.add(input);
    await input.expectFile();
    return input;
  }

  Future<CollectionCsvImportResult> executeImport(_Input input) async {
    // The preparation already checked the physical file. Dispatch the
    // actual mutation without an intervening await, preserving caller order
    // for the two queued calls sharing a mutable Note.
    late final CollectionCsvImportResult result;
    try {
      result = await storage.importNotesAtomically(
        input.notes,
        deckId: input.deck,
        rowDeckIds: input.destinations,
        expectedCsvDeckNames: input.names,
        expectedCsvNotetypes: input.catalog,
        mappedFieldIndexes: input.mappedIndexes,
        updateTags: input.updateTags,
        guidValuesToMatch: input.suppliedGuids,
        dupeResolution: input.policy,
        matchScope: input.scope,
      );
    } catch (error, stack) {
      try {
        await input.expectFile();
      } catch (fileError, fileStack) {
        // Preserve the actual primary import exception (including its stack).
        // The immutable-source failure is independently fatal at fixture exit,
        // even when an expectLater deliberately consumes the import rejection.
        sourceFailures.add((fileError, fileStack));
        printOnFailure(
          'CSV source changed after rejection: $fileError\n$fileStack',
        );
      }
      Error.throwWithStackTrace(error, stack);
    }
    try {
      await input.expectFile();
    } catch (fileError, fileStack) {
      // Record post-success source integrity errors even if a caller
      // catches the error or restores the file before fixture teardown.
      sourceFailures.add((fileError, fileStack));
      rethrow;
    }
    return result;
  }

  Future<void> expectAllInputs() async {
    for (final input in inputs) {
      try {
        await input.expectFile();
      } catch (error, stack) {
        sourceFailures.add((error, stack));
        printOnFailure('CSV source verification failed: $error\n$stack');
      }
    }
    if (sourceFailures.isNotEmpty) {
      final (firstError, firstStack) = sourceFailures.first;
      Error.throwWithStackTrace(firstError, firstStack);
    }
  }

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

  Future<_History> historyHeads() async {
    await setFlag(1, 'first');
    await setFlag(2, 'second');
    await storage.undoLastCollectionOperation();
    expect(storage.canUndoCollectionOperation, isTrue);
    expect(storage.canRedoCollectionOperation, isTrue);
    return history();
  }

  Future<void> assertHistoryAndCold(_Snapshot before, _History expected) async {
    expect(history(), expected);
    await storage.redoLastCollectionOperation();
    await storage.undoLastCollectionOperation();
    expect(snapshot(), before);
    await assertCold(before);
  }

  void expectNoOwnedGuidTable() {
    expect(
      db.select(
        "SELECT name FROM sqlite_temp_master WHERE name = 'csv_import_global_guid_keys'",
      ),
      isEmpty,
    );
  }

  void expectSingleGlobalGuidLookup() {
    final global = trace.where(
      (sql) =>
          sql.startsWith('select') &&
          sql.contains('from main.notes as n') &&
          sql.contains('cross join temp.csv_import_global_guid_keys as g') &&
          sql.contains('group by g.guid collate binary'),
    );
    expect(global, hasLength(1));
    expect(
      trace.where(
        (sql) =>
            sql.startsWith('select') &&
            RegExp(r'where\s+(?:n\.)?guid\b').hasMatch(sql),
      ),
      isEmpty,
    );
  }

  void expectGlobalGuidQueryPlan(Iterable<String> actualGuids) {
    // Use the exact actual statement delivered by the native trace, not
    // a handwritten equivalent. Recreate only the owned TEMP lookup shape
    // on this disposable fixture connection, after the import has dropped it.
    final sql = rawTrace.singleWhere((statement) {
      final normalized = statement.trim().toLowerCase();
      return normalized.startsWith('select') &&
          normalized.contains('from main.notes as n') &&
          normalized.contains(
            'cross join temp.csv_import_global_guid_keys as g',
          ) &&
          normalized.contains('group by g.guid collate binary');
    });
    expectNoOwnedGuidTable();
    db.execute('''
      CREATE TEMP TABLE csv_import_global_guid_keys (
        guid TEXT NOT NULL COLLATE BINARY PRIMARY KEY
      ) WITHOUT ROWID
    ''');
    Object? primary;
    try {
      for (final guid in actualGuids) {
        db.execute('INSERT INTO temp.csv_import_global_guid_keys VALUES (?)', [
          guid,
        ]);
      }
      final plan = db.select('EXPLAIN QUERY PLAN $sql');
      final evidence = [
        for (final row in plan)
          {
            'id': row['id'],
            'parent': row['parent'],
            'notused': row['notused'],
            'detail': row['detail'],
          },
      ];
      print('CSV actual captured SQL query plan: ${jsonEncode(evidence)}');
      final details = evidence.map((row) => row['detail'] as String).toList();
      expect(
        details.where((detail) => RegExp(r'^SCAN n(?:\s|$)').hasMatch(detail)),
        hasLength(1),
      );
      expect(
        details.where(
          (detail) => RegExp(
            r'^SEARCH g USING PRIMARY KEY \(guid=\?\)$',
          ).hasMatch(detail),
        ),
        hasLength(1),
      );
    } catch (error, stack) {
      primary = error;
      Error.throwWithStackTrace(error, stack);
    } finally {
      // Only this fixture's successful CREATE grants cleanup ownership.
      try {
        db.execute('DROP TABLE temp.csv_import_global_guid_keys');
      } catch (error, stack) {
        printOnFailure('fixture TEMP query-plan cleanup: $error\n$stack');
        if (primary == null) rethrow;
      }
    }
    expectNoOwnedGuidTable();
  }

  void startTrace() {
    trace.clear();
    rawTrace.clear();
    noteUpdates.clear();
    physicalUpdates.clear();
    db.trace = SqliteTraceCallback(
      (event) {
        if (event is SqliteTraceStatement) {
          final sql = event.sql;
          if (sql != null) {
            rawTrace.add(sql);
            trace.add(sql.trim().toLowerCase());
          }
        }
        return 0;
      },
      row: false,
      profile: false,
    );
    // Native SQLite updatesSync observes actual row mutations, never
    // queries or writes from inside the callback.
    updateSubscription = db.updatesSync.listen((event) {
      if (event.tableName == 'notes') noteUpdates.add(event.rowId);
      if (_tables.contains(event.tableName)) {
        physicalUpdates.add(event.tableName);
      }
    });
  }

  Future<void> assertAdded(
    _Snapshot before,
    Int64 id,
    String front,
    String back,
    String guid,
    int next, {
    String tag = 'current',
  }) async {
    expect(_newNoteIds(before, snapshot()), [id]);
    await assertAddedBatch(before, [
      (front: front, back: back, guid: guid, tag: tag),
    ], next);
  }

  Future<void> assertAddedBatch(
    _Snapshot before,
    List<({String front, String back, String guid, String tag})> expected,
    int next,
  ) async {
    final after = snapshot();
    final noteIds = _expectedNewIds(before, 'notes', expected.length);
    final cardIds = _expectedNewIds(before, 'cards', expected.length * 2);
    expect(_newNoteIds(before, after), unorderedEquals(noteIds));
    final freshCardIds = _newRowIds(before, after, 'cards');
    expect(freshCardIds, unorderedEquals(cardIds));
    expect(noteIds.toSet(), hasLength(expected.length));
    expect(cardIds.toSet(), hasLength(expected.length * 2));
    // Check the complete original physical GUID set, including other
    // types/decks and deliberately ambiguous ordinary fixture notes.
    final originalGuids = <String>{
      for (final row in _tableRows(before, 'notes')) row['guid']!,
    };
    final insertedGuids = <String>{};
    // Use *expected input order*, not physical row ordering, for each
    // generated note ID/its two ordinals and its exact consecutive nextPos.
    for (final (index, expectedNote) in expected.indexed) {
      final id = noteIds[index];
      final (:front, :back, :guid, :tag) = expectedNote;
      final plain = (front == _normalizedFront || front == _oldFront)
          ? 'Café'
          : front;
      final row = _tableRows(
        after,
        'notes',
      ).singleWhere((r) => r['id'] == _cell(id.toInt()));
      final actualGuid = row['guid']!;
      expect(
        originalGuids,
        isNot(contains(actualGuid)),
        reason: 'new note GUID must not match any original collection GUID',
      );
      expect(
        insertedGuids.add(actualGuid),
        isTrue,
        reason: 'each added note must have a distinct GUID',
      );
      expect(row, {
        'id': _cell(id.toInt()),
        'guid': _cell(guid),
        'mid': _cell(reversed.value.toInt()),
        'mod': _cell(_nowSecs),
        'usn': _cell(-1),
        'tags': _cell(tag.isEmpty ? '' : ' $tag '),
        'flds': _cell('$front\x1f$back'),
        'sfld': _cell(plain),
        'csum': _cell(_checksum(plain)),
        'flags': _cell(0),
        'data': _cell(''),
      });
      final loaded = (await storage.getNote(id))!;
      expect(loaded.fields, [front, back]);
      expect(loaded.guid, guid);
      expect(loaded.tags, tag.isEmpty ? isEmpty : [tag]);
      final cards = await storage.allCardsOfNote(id);
      expect(cards.map((c) => c.templateIdx), unorderedEquals([0, 1]));
      expect(cards.map((c) => c.deckId).toSet(), {targetDeck});
      expect(cards.map((c) => c.due).toSet(), {next + index});
      for (final ordinal in [0, 1]) {
        final expectedId = cardIds[index * 2 + ordinal];
        final card = cards.singleWhere((c) => c.templateIdx == ordinal);
        expect(card.id, expectedId);
        expect(card.ctype, CardType.newCard);
        expect(card.queue, CardQueue.newCard);
        expect([
          card.interval,
          card.easeFactorRaw,
          card.reps,
          card.lapses,
          card.remainingStepsRaw,
          card.originalDue,
          card.flags,
        ], everyElement(0));
        expect(card.originalDeckId, Int64.ZERO);
        expect(card.customData, isEmpty);
        final physical = _tableRows(
          after,
          'cards',
        ).singleWhere((r) => r['id'] == _cell(expectedId.toInt()));
        // _addCardSync binds Card.newCard's actual zero mod/usn and
        // _cardDataJson produces '{}'; no inferred mtime for these rows.
        expect(physical, {
          'id': _cell(expectedId.toInt()),
          'nid': _cell(id.toInt()),
          'did': _cell(targetDeck.toInt()),
          'ord': _cell(ordinal),
          'mod': _cell(0),
          'usn': _cell(0),
          'type': _cell(0),
          'queue': _cell(0),
          'due': _cell(next + index),
          'ivl': _cell(0),
          'factor': _cell(0),
          'reps': _cell(0),
          'lapses': _cell(0),
          'left': _cell(0),
          'odue': _cell(0),
          'odid': _cell(0),
          'flags': _cell(0),
          'data': _cell('{}'),
        });
      }
    }
    expect(insertedGuids, hasLength(expected.length));
    _expectInsertScope(before, after, noteIds, next + expected.length);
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
    failAcknowledgement = false;
    db.trace = null;
    await updateSubscription?.cancel();
    updateSubscription = null;
    await storage.close();
    opened = false;
  }

  Future<_Snapshot> cold() async {
    expect(opened, isFalse);
    final disk = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      registerUnicaseCollation(disk);
      disk.execute('PRAGMA query_only=ON');
      expect(disk.select('PRAGMA quick_check').map((r) => r.columnAt(0)), [
        'ok',
      ]);
      expect(disk.select('SELECT ver FROM col').single.columnAt(0), 18);
      final result = _snapshot(disk);
      await expectMedia();
      return result;
    } finally {
      disk.close();
    }
  }

  Future<void> assertCold(_Snapshot expected) async {
    expect(db.autocommit, isTrue);
    await expectMedia();
    await close();
    expect(await cold(), expected);
    await open();
    expect(snapshot(), expected);
    await expectMedia();
  }
}

Future<void> _withPair(Future<void> Function(_Fixture, _Snapshot) body) async {
  final root = await Directory.systemTemp.createTemp('anki-csv-physical-');
  final a = _Fixture(await Directory('${root.path}/A').create(), 'A');
  final b = _Fixture(await Directory('${root.path}/B').create(), 'B');
  try {
    await a.seed();
    await b.seed();
    final before = await a.cold();
    final other = await b.cold();
    expect(FileSystemEntity.identicalSync(a.path, b.path), isFalse);
    await a.open();
    expect(a.snapshot(), before);
    await body(a, before);
    await a.expectAllInputs();
    await b.expectAllInputs();
    await a.close();
    expect(await b.cold(), other);
  } catch (error, stack) {
    for (final f in [a, b]) {
      try {
        await f.expectAllInputs();
      } catch (fileError, fileStack) {
        printOnFailure(
          'Preserved CSV source verification failure: $fileError\n$fileStack',
        );
      }
      try {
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

int _checksum(String stripped) {
  final bytes = sha1.convert(utf8.encode(stripped)).bytes;
  return ByteData.sublistView(
    Uint8List.fromList(bytes),
  ).getUint32(0, Endian.big);
}

List<Map<String, String>> _tableRows(_Snapshot snap, String table) =>
    ((snap['tables'] as Map<String, Object?>)[table]
            as Map<String, Object?>)['rows']
        as List<Map<String, String>>;

_Snapshot _clone(_Snapshot snap) => {
  'schema': snap['schema'],
  'tables': {
    for (final entry in (snap['tables'] as Map<String, Object?>).entries)
      entry.key: {
        'columns': (entry.value as Map<String, Object?>)['columns'],
        'rows': [
          for (final row in _tableRows(snap, entry.key))
            Map<String, String>.of(row),
        ],
      },
  },
};

void _sortRows(List<Map<String, String>> rows) =>
    rows.sort((a, b) => jsonEncode(a).compareTo(jsonEncode(b)));

List<Int64> _newNoteIds(_Snapshot before, _Snapshot after) =>
    _newRowIds(before, after, 'notes');

List<Int64> _newRowIds(_Snapshot before, _Snapshot after, String table) {
  final old = _tableRows(before, table).map((r) => r['id']).toSet();
  return [
    for (final row in _tableRows(after, table))
      if (!old.contains(row['id'])) Int64.parseInt(row['id']!.substring(8)),
  ];
}

int _physicalInt(Map<String, String> row, String key) {
  final cell = row[key]!;
  expect(cell, startsWith('integer:'));
  return int.parse(cell.substring(8));
}

List<Int64> _expectedNewIds(_Snapshot before, String table, int count) {
  expect(table, anyOf('notes', 'cards'));
  final used = {
    for (final row in _tableRows(before, table)) _physicalInt(row, 'id'),
  };
  // Card insertion also refuses to attach surviving orphan review history
  // at the fixed operation clock. This is the actual storage's CASE branch.
  final reserved = table == 'cards'
      ? {
          for (final row in _tableRows(before, 'revlog'))
            _physicalInt(row, 'cid'),
        }
      : <int>{};
  final ids = <Int64>[];
  for (var index = 0; index < count; index++) {
    final id = used.contains(_nowMillis) || reserved.contains(_nowMillis)
        ? [...used, ...reserved, 0].reduce((a, b) => a > b ? a : b) + 1
        : _nowMillis;
    expect(used.add(id), isTrue);
    expect(reserved, isNot(contains(id)));
    ids.add(Int64(id));
  }
  return ids;
}

void _expectUpdated(
  _Snapshot before,
  _Snapshot after,
  Int64 id,
  String front,
  String back,
  String tag, {
  String? stripped,
}) {
  expect(
    after,
    _updatedSnapshot(before, id, front, back, tag, stripped: stripped),
  );
}

_Snapshot _updatedSnapshot(
  _Snapshot before,
  Int64 id,
  String front,
  String back,
  String tag, {
  String? stripped,
}) {
  final expected = _clone(before);
  final row = _tableRows(
    expected,
    'notes',
  ).singleWhere((r) => r['id'] == _cell(id.toInt()));
  final plain = stripped ?? (front == _normalizedFront ? 'Café' : front);
  row.addAll({
    'mod': _cell(_nowSecs),
    'usn': _cell(-1),
    'flds': _cell('$front\x1f$back'),
    'sfld': _cell(plain),
    'csum': _cell(_checksum(plain)),
    'tags': _cell(' $tag '),
  });
  _sortRows(_tableRows(expected, 'notes'));
  _tableRows(expected, 'col').single['mod'] = _cell(_nowMillis);
  return expected;
}

void _expectInsertScope(
  _Snapshot before,
  _Snapshot after,
  List<Int64> added,
  int next,
) {
  final expected = _clone(after);
  final newIds = added.map((id) => _cell(id.toInt())).toSet();
  expect(newIds, hasLength(added.length));
  expect(
    _tableRows(after, 'cards').where((r) => newIds.contains(r['nid'])),
    hasLength(added.length * 2),
  );
  _tableRows(expected, 'notes').removeWhere((r) => newIds.contains(r['id']));
  _tableRows(expected, 'cards').removeWhere((r) => newIds.contains(r['nid']));
  // LastDeck/LastNotetype/curModel already set to Target/reversed by the
  // last seed; only nextPos may change, with exact new physical bytes.
  final config = _tableRows(
    expected,
    'config',
  ).singleWhere((r) => r['KEY'] == _cell('nextPos'));
  expect(config, {
    'KEY': _cell('nextPos'),
    'usn': _cell(-1),
    'mtime_secs': _cell(_nowSecs),
    'val': _cell(Uint8List.fromList(utf8.encode('$next'))),
  });
  final oldConfig = _tableRows(
    before,
    'config',
  ).singleWhere((r) => r['KEY'] == _cell('nextPos'));
  config
    ..clear()
    ..addAll(oldConfig);
  _sortRows(_tableRows(expected, 'config'));
  expect(_tableRows(expected, 'col').single['mod'], _cell(_nowMillis));
  _tableRows(expected, 'col').single['mod'] = _tableRows(
    before,
    'col',
  ).single['mod']!;
  expect(expected, before);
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
