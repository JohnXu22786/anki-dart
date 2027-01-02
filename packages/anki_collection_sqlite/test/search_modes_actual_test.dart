// SPDX-License-Identifier: AGPL-3.0-or-later
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart' hide Tag;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
import 'package:anki_collection_sqlite/src/process_text.dart';
import 'package:anki_collection_sqlite/src/regex_functions.dart';
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_search_parser/anki_search_parser.dart' hide Notetype;
import 'package:anki_search_sql/anki_search_sql.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:sqlite3/sqlite3.dart';
import 'package:test/test.dart';

import '../tool/regex_boundary_web_smoke.dart'
    show boundaryEscapeCases, boundaryEscapeInvalidPatterns;

void main() {
  test('A10-09 native regex escapes, invalid syntax and Unicode boundaries', () {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    registerRegexFunctions(db);
    registerProcessTextFunction(db);
    final mismatches = <String>[];
    for (final (pattern, value, expected) in const [
      (r'(?i)\btest\%', 'test%', true),
      (r'(?i)\btest\%', 'xtest%', false),
      (r'(?i)te"st', 'te"st', true),
      (r'(?i)a\\b', r'a\b', true),
      (r'\bfoo\b', 'foo', true),
      (r'\bfoo\b', 'swordfoo', false),
      (r'\bfoo\b', 'foo_', false),
      (r'\bfoo\b', 'foo\u0301', false),
      (r'\bfoo\b', 'foo\u200c', false),
      (r'\bfoo\b', 'foo\u200d', false),
      (r'\bfoo\b', '😀foo😀', true),
      (r'(?i)\b𐐨\b', '𐐀', true),
      (r'\b', '😀', false),
      (r'\B', '𐐀', false),
      (r'\b', '𐐀', true),
      (r'\B', '😀', true),
      (r'(?-u:\b)', '𐐀', false),
      (r'(?-u:\b)', '😀', false),
      (r'(?-u:\bfoo\b)', 'éfooé', true),
      (r'\bfoo\b', 'éfooé', false),
      (r'(?-u:^\w+$)', 'é', false),
      (r'(?-u:^\w+$)', 'A_1', true),
      (r'^\w+$', 'e\u0301', true),
      (r'^\w+$', 'foo\u200c', true),
      (r'(?i)\b.*foo\b', 'suffixfoo', true),
      (r'(?i)\b.*fo.o.*\b', 'foao', true),
    ].followedBy(boundaryEscapeCases())) {
      final target = expected ? 1 : 0;
      for (final (name, invoke) in <(String, Object? Function())>[
        ('helper', () => coreRegexHasMatch(pattern, value) ? 1 : 0),
        (
          'regexp',
          () => db
              .select('SELECT regexp(?, ?)', [pattern, value])
              .single
              .columnAt(0),
        ),
        (
          'regexp_fields',
          () => db
              .select('SELECT regexp_fields(?, ?, 1)', [
                pattern,
                'control\x1f$value',
              ])
              .single
              .columnAt(0),
        ),
        (
          'regexp_tags',
          () => db
              .select('SELECT regexp_tags(?, ?)', [pattern, value])
              .single
              .columnAt(0),
        ),
      ]) {
        try {
          final actual = invoke();
          final expectedForFunction = switch (name) {
            // A tag atom never contains a space, and an actual serialized
            // field never contains the separator. These synthetic raw inputs
            // exercise the real split semantics, not a claim of valid data.
            'regexp_tags' when value == ' ' => 0,
            'regexp_fields' when value == '\x1f' => 0,
            'regexp_tags' when value == 'a# ' => 0,
            _ => target,
          };
          if (actual != expectedForFunction)
            mismatches.add(
              '$name $pattern on ${value.codeUnits} expected $expectedForFunction actual $actual',
            );
        } catch (error) {
          mismatches.add('$name $pattern on ${value.codeUnits} threw $error');
        }
      }
    }
    for (final pattern in [
      r'[',
      r'(?=x)',
      r'(x)\1',
      r'\q',
      ...boundaryEscapeInvalidPatterns,
    ]) {
      try {
        final actual = coreRegexHasMatch(pattern, 'x');
        mismatches.add('invalid helper $pattern returned $actual');
      } on FormatException {
        // Exact expected error category.
      } catch (error) {
        mismatches.add('invalid helper $pattern wrong error $error');
      }
      for (final sql in [
        'SELECT regexp(?, ?)',
        'SELECT regexp_fields(?, ?)',
        'SELECT regexp_tags(?, ?)',
      ]) {
        try {
          final actual = db.select(sql, [pattern, 'x']);
          mismatches.add('invalid SQL $sql / $pattern returned $actual');
        } on SqliteException {
          // Exact expected native callback error category.
        } catch (error) {
          mismatches.add('invalid SQL $sql / $pattern wrong error $error');
        }
      }
    }
    // Pinned Core cloze.rs uses one lazy regex substitution, not the recursive
    // renderer. Nested malformed-looking output is a source-level control.
    for (final (input, flags, expected) in const [
      ('Über Cafe\u0301 Æ ß ① ﬁ', 1, 'Uber Cafe AE s 1 fi'),
      (
        'The {{c1::moon::🌛}} {{c2::orbits::hint "::"}} the {{c3::🌏}}.',
        2,
        'The moon orbits the 🌏.',
      ),
      ('{{c1,2::café::hint}}', 3, 'cafe'),
      ('{{c1::outer {{c2::inner}}::hint}}', 2, 'outer {{c2::hint}}'),
      ('{{c1::unterminated', 2, '{{c1::unterminated'),
    ]) {
      for (final (name, invoke) in <(String, Object? Function())>[
        ('helper process_text', () => processSearchText(input, flags)),
        (
          'registered process_text',
          () => db
              .select('SELECT process_text(?, ?)', [input, flags])
              .single
              .columnAt(0),
        ),
      ]) {
        try {
          final actual = invoke();
          if (actual != expected)
            mismatches.add(
              '$name $input / $flags expected $expected actual $actual',
            );
        } catch (error) {
          mismatches.add('$name $input / $flags threw $error');
        }
      }
    }
    expect(mismatches, isEmpty);
  });

  for (final normalize in [false, true]) {
    test(
      'A10-09 actual SQLite regex/nc/sc/w IDs, normalize=$normalize, cold',
      () async {
        final f = await _Fixture.create(
          normalize: normalize,
          ignoreAccents: !normalize,
        );
        try {
          final before = await f.closeAndRead();
          await f.open();
          final warm = await f.check();
          expect(await f.closeAndRead(), before);
          await f.open();
          final cold = await f.check();
          expect(await f.closeAndRead(), before);
          expect([...warm, ...cold], isEmpty);
        } catch (error, stack) {
          await f.closeAfterFailure();
          Error.throwWithStackTrace(error, stack);
        }
        await f.dispose();
      },
    );
  }

  test(
    'A10-09 actual all-excluded type is not silently broadened, cold',
    () async {
      final f = await _Fixture.create(
        normalize: true,
        ignoreAccents: false,
        allExcluded: true,
      );
      try {
        final before = await f.closeAndRead();
        await f.open();
        final warm = await f.checkAllExcluded();
        expect(await f.closeAndRead(), before);
        await f.open();
        final cold = await f.checkAllExcluded();
        expect(await f.closeAndRead(), before);
        expect([...warm, ...cold], isEmpty);
      } catch (error, stack) {
        await f.closeAfterFailure();
        Error.throwWithStackTrace(error, stack);
      }
      await f.dispose();
    },
  );
  test(
    'A10-09 zero included types old Browser mirror vs safe full context, cold',
    () async {
      final f = await _Fixture.create(
        normalize: true,
        ignoreAccents: false,
        allExcluded: true,
        excludeAllTypes: true,
      );
      try {
        final before = await f.closeAndRead();
        await f.open();
        final warm = await f.checkZeroIncluded();
        expect(await f.closeAndRead(), before);
        await f.open();
        final cold = await f.checkZeroIncluded();
        expect(await f.closeAndRead(), before);
        expect([...warm, ...cold], isEmpty);
      } catch (error, stack) {
        await f.closeAfterFailure();
        Error.throwWithStackTrace(error, stack);
      }
      await f.dispose();
    },
  );
  // This is the new actual storage entry used by the scoped SQLite
  // Browser path. The old mirror tests above remain source characterization.
  for (final normalize in [false, true]) {
    test(
      'A10-09 actual collection-context Cards/Notes, NFC=$normalize, cold',
      () async {
        final f = await _Fixture.create(
          normalize: normalize,
          ignoreAccents: !normalize,
        );
        try {
          final before = await f.closeAndRead();
          for (var cycle = 0; cycle < 2; cycle++) {
            await f.open();
            f.storage.addCustomUndoEntry('search read preservation');
            final undo = f.undoState();
            expect(undo.$1, isTrue);
            final failures = await f.check(useCollectionContext: true);
            expect(f.undoState(), undo);
            expect(await f.closeAndRead(), before);
            expect(failures, isEmpty);
          }
        } catch (error, stack) {
          await f.closeAfterFailure();
          Error.throwWithStackTrace(error, stack);
        }
        await f.dispose();
      },
    );
  }

  for (final zero in [false, true]) {
    test(
      'A10-09 collection-context explicit hidden/empty SQL, zero=$zero, cold',
      () async {
        final f = await _Fixture.create(
          normalize: true,
          ignoreAccents: false,
          allExcluded: true,
          excludeAllTypes: zero,
        );
        try {
          final before = await f.closeAndRead();
          for (var cycle = 0; cycle < 2; cycle++) {
            await f.open();
            f.storage.addCustomUndoEntry('empty search read preservation');
            final undo = f.undoState();
            final failures = <String>[];
            for (final (query, expected) in <(String, Set<String>)>[
              ('re:lockedonly', {}),
              ('w:lockedonly', {}),
              ('nc:lockedonly', {}),
              ('lockedonly', {}),
              ('sc:lockedonly', {}),
              ('Front:re:lockedonly', {'X'}),
              ('*:re:lockedonly', {'X'}),
              ('re:visiblecontrol', zero ? {} : {'Y'}),
              ('-re:lockedonly', {'X', 'Y'}),
              ('re:lockedonly OR Front:re:lockedonly', {'X'}),
              ('-re:lockedonly Front:re:lockedonly', {'X'}),
              ('re:lockedonly Front:re:lockedonly', {}),
            ]) {
              await f.assertContextResult(failures, query, expected);
              await f.assertStatisticsResult(failures, query, expected);
            }
            expect(f.undoState(), undo);
            expect(await f.closeAndRead(), before);
            expect(failures, isEmpty);
          }
        } catch (error, stack) {
          await f.closeAfterFailure();
          Error.throwWithStackTrace(error, stack);
        }
        await f.dispose();
      },
    );
  }

  test(
    'A10-09 collection-context re-reads actual config and field visibility',
    () async {
      final f = await _Fixture.create(normalize: false, ignoreAccents: false);
      try {
        final before = await f.closeAndRead();
        await f.open();
        final failures = <String>[];
        await f.assertContextResult(failures, 're:Cafe\u0301', {'G'});
        await f.assertContextResult(failures, 'w:cafe', {});
        await f.assertContextResult(failures, 're:shadowonly', {});
        await f.storage.writeCollectionConfig('normalize_note_text', true);
        expect(f.storage.readCollectionConfig('normalize_note_text'), isTrue);
        // Previously saved NFD is still NFD. NFC query normalization now
        // matches the stored NFC notes, not the preexisting NFD note.
        await f.assertContextResult(failures, 're:Cafe\u0301', {'C', 'M'});
        await f.storage.writeCollectionConfig('ignoreAccentsInSearch', true);
        expect(f.storage.readCollectionConfig('ignoreAccentsInSearch'), isTrue);
        await f.assertContextResult(failures, 'w:cafe', {'C', 'G', 'M'});
        final type = (await f.storage.getNotetypesByIds(
          await f.storage.getAllNotetypeIds(),
        )).singleWhere((type) => type.name == 'Basic');
        final hidden = type.fields[1];
        expect(hidden.name, 'Back');
        expect(hidden.config.excludeFromSearch, isTrue);
        final afterConfig = await f.closeAndRead();
        for (final key in before.keys.where(
          (key) => key != 'config' && key != 'col',
        )) {
          expect(afterConfig[key], before[key], reason: key);
        }
        // Fixture-only field catalog transition on a closed disposable database,
        // using an exact protobuf preimage. Not an ordinary editor capability.
        final setup = sqlite3.open(f.path)
          ..createCollation(name: 'unicase', function: compareUniCase);
        try {
          final config = hidden.config.deepCopy()..excludeFromSearch = false;
          final id = type.id.value.toInt();
          final old = setup
              .select('SELECT config FROM fields WHERE ntid=? AND ord=?', [
                id,
                1,
              ])
              .single
              .columnAt(0);
          expect(old, hidden.config.writeToBuffer());
          setup.execute(
            'UPDATE fields SET config=? WHERE ntid=? AND ord=? AND config=?',
            [config.writeToBuffer(), id, 1, hidden.config.writeToBuffer()],
          );
          expect(setup.updatedRows, 1);
        } finally {
          setup.close();
        }
        await f.open();
        final afterType = (await f.storage.getNotetypesByIds([type.id])).single;
        expect(afterType.fields[1].config.excludeFromSearch, isFalse);
        final afterField = await f.closeAndRead();
        for (final key in afterConfig.keys.where((key) => key != 'fields')) {
          expect(afterField[key], afterConfig[key], reason: key);
        }
        expect(afterField['fields'], isNot(afterConfig['fields']));
        for (var cycle = 0; cycle < 2; cycle++) {
          await f.open();
          f.storage.addCustomUndoEntry('post-change read preservation');
          final undo = f.undoState();
          await f.assertContextResult(failures, 're:shadowonly', {'A'});
          await f.assertContextResult(failures, 're:Cafe\u0301', {'C', 'M'});
          await f.assertContextResult(failures, 'w:cafe', {'C', 'G', 'M'});
          expect(f.undoState(), undo);
          expect(await f.closeAndRead(), afterField);
        }
        expect(failures, isEmpty);
      } catch (error, stack) {
        await f.closeAfterFailure();
        Error.throwWithStackTrace(error, stack);
      }
      await f.dispose();
    },
  );

  test(
    'A10-09 queued actual collection-context rejects owner ABA and close',
    () async {
      final a = await _Fixture.create(normalize: true, ignoreAccents: false);
      _Fixture? second;
      try {
        final b = await _Fixture.create(normalize: true, ignoreAccents: false);
        second = b;
        expect(a.notes, b.notes);
        expect(a.cards, b.cards);
        final aBefore = await a.closeAndRead();
        final bBefore = await b.closeAndRead();
        await a.open();
        await b.open();
        // A and B are genuine different physical owners with identical row IDs.
        // This local storage test supplies a monotonic admission epoch; actual
        // CollectionRuntime/Widget ownership is a separate App acceptance.
        final aHandle = a.storage;
        var owner = aHandle;
        var epoch = 0;
        final capturedEpoch = epoch;
        var guardCalls = 0;
        final entered = Completer<void>();
        final release = Completer<void>();
        final held = aHandle
            .withStableMediaReferences(() async {
              entered.complete();
              await release.future;
            })
            .then<Object?>((_) => null, onError: (Object e, StackTrace s) => e);
        try {
          await entered.future.timeout(const Duration(seconds: 5));
          var settled = false;
          final pending = a
              .searchWithContext(
                're:visibleone',
                SearchResultType.cards,
                requireCurrent: () {
                  guardCalls++;
                  if (!identical(owner, aHandle) || epoch != capturedEpoch) {
                    throw StateError('obsolete captured owner');
                  }
                },
              )
              .then<Object>(
                (ids) {
                  settled = true;
                  return ids;
                },
                onError: (Object e, StackTrace s) {
                  settled = true;
                  return e;
                },
              );
          await Future<void>.delayed(Duration.zero);
          expect(settled, isFalse);
          expect(guardCalls, 1);
          owner = b.storage;
          epoch++;
          owner = aHandle;
          epoch++;
          release.complete();
          expect(await held.timeout(const Duration(seconds: 5)), isNull);
          expect(
            await pending.timeout(const Duration(seconds: 5)),
            isA<StateError>().having(
              (e) => e.message,
              'message',
              'obsolete captured owner',
            ),
          );
          // Exactly the initial and real acquired-lock admissions; no catalog
          // read, sort preparation or SELECT should be reached after rejection.
          expect(guardCalls, 2);
        } finally {
          if (!release.isCompleted) release.complete();
          await held.timeout(const Duration(seconds: 5));
        }
        final failures = <String>[];
        await a.assertContextResult(failures, 're:visibleone', {'E'});
        await b.assertContextResult(failures, 're:visibleone', {'E'});
        expect(failures, isEmpty);
        expect(await a.closeAndRead(), aBefore);
        expect(await b.closeAndRead(), bBefore);
        await a.open();
        final closingHandle = a.storage;
        final enteredClose = Completer<void>();
        final releaseClose = Completer<void>();
        final heldClose = closingHandle
            .withStableMediaReferences(() async {
              enteredClose.complete();
              await releaseClose.future;
            })
            .then<Object?>((_) => null, onError: (Object e, StackTrace s) => e);
        try {
          await enteredClose.future.timeout(const Duration(seconds: 5));
          final pending = a
              .searchWithContext('re:visibleone', SearchResultType.cards)
              .then<Object>(
                (ids) => ids,
                onError: (Object e, StackTrace s) => e,
              );
          final closed = closingHandle.close().then<Object?>(
            (_) => null,
            onError: (Object e, StackTrace s) => e,
          );
          releaseClose.complete();
          expect(await heldClose.timeout(const Duration(seconds: 5)), isNull);
          expect(
            await pending.timeout(const Duration(seconds: 5)),
            isA<StateError>(),
          );
          expect(await closed.timeout(const Duration(seconds: 5)), isNull);
          a.opened = false;
        } finally {
          if (!releaseClose.isCompleted) releaseClose.complete();
          await heldClose.timeout(const Duration(seconds: 5));
        }
        await a.open();
        await a.assertContextResult(failures, 're:visibleone', {'E'});
        expect(failures, isEmpty);
        expect(await a.closeAndRead(), aBefore);
      } catch (error, stack) {
        await a.closeAfterFailure();
        await second?.closeAfterFailure();
        Error.throwWithStackTrace(error, stack);
      }
      await a.dispose();
      await second.dispose();
    },
  );

  test('A10-09 collection-context dependency classification', () {
    for (final query in [
      'text',
      'nc:text',
      'sc:text',
      're:text',
      'w:text',
      'Front:text',
      '*:text',
      '_*:text',
      '*_:text',
      'dupe:1,text',
      '-(deck:Default OR re:text)',
    ]) {
      final nodes = parse(query);
      expect(
        CollectionSqliteStorage.searchDependsOnCollectionContext(
          nodes.length == 1 ? nodes.single : GroupNode(nodes),
        ),
        isTrue,
        reason: query,
      );
    }
    for (final query in ['deck:Default', 'tag:one', 'is:new', 'nid:1']) {
      final nodes = parse(query);
      expect(
        CollectionSqliteStorage.searchDependsOnCollectionContext(
          nodes.length == 1 ? nodes.single : GroupNode(nodes),
        ),
        isFalse,
        reason: query,
      );
    }
  });

  test(
    'A10-09 actual sort queue checks owner after real preparation',
    () async {
      final f = await _Fixture.create(normalize: true, ignoreAccents: false);
      try {
        final before = await f.closeAndRead();
        await f.open();
        f.storage.addCustomUndoEntry('sort guard preservation');
        final undo = f.undoState();
        final plan = compileSearchSqlWithSort(
          const Search(WholeCollection()),
          resultType: SearchResultType.notes,
          sortOrder: const SearchSqlSortOrder.builtin(
            SearchSqlSortColumn.notetype,
          ),
        );
        expect(plan.preparationSql, hasLength(1));
        var current = true;
        var checks = 0;
        var checksAtInvalidation = 0;
        final result = f.storage
            .executeSearchPlan(
              plan,
              requireCurrent: () {
                checks++;
                if (!current) throw StateError('obsolete sort read');
              },
            )
            .then<Object>((ids) => ids, onError: (Object e, StackTrace s) => e);
        // The real queue turn is already scheduled; the batch executes on
        // its actual SQLite connection before executeSearchSqlPlan yields.
        scheduleMicrotask(() {
          checksAtInvalidation = checks;
          current = false;
        });
        expect(
          await result.timeout(const Duration(seconds: 5)),
          isA<StateError>().having(
            (e) => e.message,
            'message',
            'obsolete sort read',
          ),
        );
        expect(checksAtInvalidation, 4);
        expect(checks, 5);
        final recovered = await f.storage.executeSearchPlan(plan);
        expect(recovered, unorderedEquals(f.notes.values));
        expect(f.undoState(), undo);
        expect(await f.closeAndRead(), before);
      } catch (error, stack) {
        await f.closeAfterFailure();
        Error.throwWithStackTrace(error, stack);
      }
      await f.dispose();
    },
  );
  for (final normalize in [false, true]) {
    test(
      'A10-09 actual directional aliases/numeric errors Cards/Notes, NFC=$normalize, cold',
      () async {
        final f = await _Fixture.create(
          normalize: normalize,
          ignoreAccents: !normalize,
        );
        try {
          final before = await f.closeAndRead();
          final failures = <String>[];
          for (var cycle = 0; cycle < 2; cycle++) {
            await f.open();
            f.storage.addCustomUndoEntry('directional regex read preservation');
            final undo = f.undoState();
            expect(undo.$1, isTrue);
            for (final (prefix, pattern, expected)
                in <(String, String, Set<String>)>[
                  ('re', r'\<foo\>', {'C', 'I'}),
                  ('Front:re', r'\<foo\>', {'C', 'I'}),
                  ('Front:re', r'\<word\>', {'C'}),
                  ('Front:re', r'\<word', {'C', 'D', 'O'}),
                  ('Front:re', r'foo\>', {'B', 'C', 'D', 'I'}),
                  ('re', r'\<𐐀\>', {'H'}),
                  ('Front:re', r'\<𐐀\>', {'H'}),
                  (
                    're',
                    r'(?-u:\<foo\>)',
                    {'C', 'I', 'K', if (!normalize) 'J'},
                  ),
                  ('re', r'\<shadowonly\>', {}),
                  ('Back:re', r'\<shadowonly\>', {'A'}),
                  ('*:re', r'\<shadowonly\>', {'A'}),
                  ('re', r'\<sortsecret\>', {}),
                  ('Front:re', r'\<sortsecret\>', {'E'}),
                  ('*:re', r'\<sortsecret\>', {'E'}),
                  ('re', r'\<visibleone\>', {'E'}),
                  ('Back:re', r'\<visibleone\>', {'E'}),
                  ('tag:re', r'\<one\>', {'A'}),
                  ('tag:re', r'\<café\>', {'C'}),
                  ('tag:re', r'\<slash\\tag\>', {'E'}),
                  ('tag:re', r'\\', {'E'}),
                  // Valid literal NUL pattern. Stored notes need not contain NUL;
                  // the positive matching byte is independently tested at the UDF.
                  ('re', r'\x00', {}),
                  ('Front:re', r'\x00', {}),
                  ('tag:re', r'\x00', {}),
                ]) {
              final query = await _assertAliasPayload(f, prefix, pattern);
              await f.assertContextResult(failures, query, expected);
              await f.assertStatisticsResult(failures, query, expected);
            }
            for (final prefix in ['re', 'Front:re', 'tag:re']) {
              for (final pattern in [
                r'\0',
                r'[\0]',
                r'\\\0',
                r'[\<]',
                r'[\>]',
                r'\1',
              ]) {
                final query = await _assertAliasPayload(f, prefix, pattern);
                await _assertAliasQueryRejected(f, failures, query);
                // Actual same-owner query and statistics remain usable.
                await f.assertContextResult(failures, 're:visibleone', {'E'});
                await f.assertStatisticsResult(failures, 're:visibleone', {
                  'E',
                });
              }
            }
            expect(f.undoState(), undo);
            expect(await f.closeAndRead(), before);
          }
          expect(failures, isEmpty);
        } catch (error, stack) {
          await f.closeAfterFailure();
          Error.throwWithStackTrace(error, stack);
        }
        await f.dispose();
      },
    );
  }

  test(
    'A10-09 directional aliases retain empty visibility and explicit-field errors, cold',
    () async {
      final f = await _Fixture.create(
        normalize: true,
        ignoreAccents: false,
        allExcluded: true,
        excludeAllTypes: true,
      );
      try {
        final before = await f.closeAndRead();
        final failures = <String>[];
        for (var cycle = 0; cycle < 2; cycle++) {
          await f.open();
          f.storage.addCustomUndoEntry('empty directional read preservation');
          final undo = f.undoState();
          final allHidden = await _assertAliasPayload(
            f,
            're',
            r'\<lockedonly\>',
          );
          await f.assertContextResult(failures, allHidden, {});
          await f.assertStatisticsResult(failures, allHidden, {});
          // An explicitly empty visible search is compiled to false before
          // binding/evaluating the UDF. Do not claim invalid-pattern rejection
          // from this zero-target case.
          final unqualifiedInvalid = await _assertAliasPayload(f, 're', r'\0');
          await f.assertContextResult(failures, unqualifiedInvalid, {});
          await f.assertStatisticsResult(failures, unqualifiedInvalid, {});
          for (final prefix in ['Front:re', '*:re']) {
            final explicit = await _assertAliasPayload(
              f,
              prefix,
              r'\<lockedonly\>',
            );
            await f.assertContextResult(failures, explicit, {'X'});
            await f.assertStatisticsResult(failures, explicit, {'X'});
            final invalid = await _assertAliasPayload(f, prefix, r'\0');
            await _assertAliasQueryRejected(f, failures, invalid);
            await f.assertContextResult(failures, explicit, {'X'});
            await f.assertStatisticsResult(failures, explicit, {'X'});
          }
          expect(f.undoState(), undo);
          expect(await f.closeAndRead(), before);
        }
        expect(failures, isEmpty);
      } catch (error, stack) {
        await f.closeAfterFailure();
        Error.throwWithStackTrace(error, stack);
      }
      await f.dispose();
    },
  );
}

// Parser and public compiler preserve the exact regex payload and use the
// actual field catalog. These direct plan checks do not pretend to supply
// the collection's visibility context; actual searchWithContext and
// statisticsCards above execute the production full-context path.
Future<String> _assertAliasPayload(
  _Fixture fixture,
  String prefix,
  String pattern,
) async {
  final query = '"$prefix:$pattern"';
  final parsed = parse(query);
  expect(parsed, hasLength(1), reason: query);
  final node = parsed.single as Search;
  if (prefix == 're') {
    expect(
      node.value,
      isA<RegexSearch>().having((v) => v.pattern, 'pattern', pattern),
      reason: query,
    );
  } else if (prefix == 'tag:re') {
    expect(
      node.value,
      isA<Tag>()
          .having((v) => v.tag, 'tag', pattern)
          .having((v) => v.mode, 'mode', FieldSearchMode.regex),
      reason: query,
    );
  } else {
    expect(
      node.value,
      SingleFieldSearch(
        field: prefix.substring(0, prefix.length - 3),
        text: pattern,
        mode: FieldSearchMode.regex,
      ),
      reason: query,
    );
  }
  final fields = await fixture.storage.resolveFieldSearchContext();
  for (final mode in [SearchResultType.notes, SearchResultType.cards]) {
    final plan = compileSearchSqlWithSort(
      node,
      resultType: mode,
      fieldSearchContext: fields,
      normalizeNoteText: fixture.normalize,
      sortOrder: SearchSqlSortOrder.custom(
        mode == SearchResultType.cards ? 'c.id' : 'n.id',
      ),
    );
    expect(plan.preparationSql, isEmpty);
    expect(plan.search.arguments, ['(?i)$pattern'], reason: query);
    expect(
      plan.search.requiredTable,
      mode == SearchResultType.cards
          ? RequiredTable.cardsAndNotes
          : RequiredTable.notes,
      reason: query,
    );
    expect(
      plan.search.sql,
      contains(switch (prefix) {
        're' => 'n.flds regexp ?1',
        'tag:re' => 'regexp_tags(?1, n.tags)',
        '*:re' => 'regexp_fields(?1, n.flds)',
        _ => 'regexp_fields(?1, n.flds, ',
      }),
      reason: query,
    );
  }
  return query;
}

Future<void> _assertAliasQueryRejected(
  _Fixture fixture,
  List<String> failures,
  String query,
) async {
  for (final mode in [SearchResultType.notes, SearchResultType.cards]) {
    try {
      final actual = await fixture.searchWithContext(query, mode);
      failures.add('invalid alias $query ${mode.name} returned $actual');
    } on SqliteException {
      // Actual backend syntax error; parser acceptance is deliberate.
    } catch (error) {
      failures.add('invalid alias $query ${mode.name} wrong error $error');
    }
  }
  try {
    final actual = await fixture.storage.statisticsCards(query);
    failures.add('invalid alias statistics $query returned ${actual.keys}');
  } on SqliteException {
    // Actual full collection context, not a synthetic regex-only plan.
  } catch (error) {
    failures.add('invalid alias statistics $query wrong error $error');
  }
}

final class _Fixture {
  _Fixture(this.directory, this.normalize, this.ignoreAccents);
  final Directory directory;
  final bool normalize;
  final bool ignoreAccents;
  String get path => '${directory.path}/collection.anki2';
  Directory get mediaDirectory =>
      Directory('${directory.path}/collection.media');
  late CollectionSqliteStorage storage;
  bool opened = false;
  final notes = <String, BigInt>{};
  final cards = <String, List<BigInt>>{};

  static Future<_Fixture> create({
    required bool normalize,
    required bool ignoreAccents,
    bool allExcluded = false,
    bool excludeAllTypes = false,
  }) async {
    final f = _Fixture(
      await Directory.systemTemp.createTemp('anki-a10-09-modes-'),
      normalize,
      ignoreAccents,
    );
    try {
      await f.mediaDirectory.create();
      await File(
        '${f.mediaDirectory.path}/control.bin',
      ).writeAsBytes([0, 255, 1]);
      await f.open();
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
      await f.storage.writeCollectionConfig('normalize_note_text', normalize);
      await f.storage.writeCollectionConfig(
        'ignoreAccentsInSearch',
        ignoreAccents,
      );
      final types = await f.storage.getNotetypesByIds(
        await f.storage.getAllNotetypeIds(),
      );
      final basic = types.singleWhere((type) => type.name == 'Basic');
      final reversed = types.singleWhere(
        (type) => type.name == 'Basic (and reversed card)',
      );
      final cloze = types.singleWhere((type) => type.name == 'Cloze');
      final typing = types.singleWhere(
        (type) => type.name == 'Basic (type answer)',
      );
      expect(basic.fields.map((field) => field.name), ['Front', 'Back']);
      expect(reversed.fields.map((field) => field.name), ['Front', 'Back']);
      expect(cloze.fields.map((field) => field.name), ['Text', 'Back Extra']);
      expect(basic.templates, hasLength(1));
      expect(reversed.templates, hasLength(2));
      expect(cloze.isCloze, isTrue);
      expect(cloze.templates, hasLength(1));
      expect(typing.fields.map((field) => field.name), ['Front', 'Back']);
      expect(basic.config.sortFieldIdx, 0);
      expect(reversed.config.sortFieldIdx, 0);
      final deck = (await f.storage.getOrCreateNormalDeck(
        'Search controls',
      )).id;

      final seeded =
          <(String, Notetype, String, String, List<String>, List<int>)>[
            if (!allExcluded) ...[
              ('A', basic, 'one test% te"st', 'shadowonly', ['one'], [0]),
              (
                'B',
                basic,
                'sword foobar suffixfoo foao',
                'other back',
                ['two'],
                [0],
              ),
              (
                'C',
                basic,
                'word foo café',
                'hiddenword',
                ['tone', 'café'],
                [0],
              ),
              ('D', basic, 'word_foo', 'other back', [], [0]),
              (
                'E',
                reversed,
                'sortsecret',
                'visibleone',
                [r'slash\tag'],
                [0, 1],
              ),
              ('F', basic, 'Über Æ ß compat① ﬁ', 'other back', [], [0]),
              ('G', basic, 'Cafe\u0301', 'other back', [], [0]),
              ('H', basic, '𐐀', 'other back', [], [0]),
              ('I', basic, '😀foo😀', 'other back', [], [0]),
              ('J', basic, 'foo\u0301', 'other back', [], [0]),
              ('K', basic, 'foo\u200c', 'other back', [], [0]),
              (
                'L',
                cloze,
                'The {{c1::moon::🌛}} {{c2::orbits::secretHint}} the {{c3::🌏}}.',
                'other extra',
                [],
                [0, 1, 2],
              ),
              (
                'M',
                cloze,
                '{{c1,2::café::secretHint}}',
                'other extra',
                [],
                [0, 1],
              ),
              (
                'N',
                basic,
                '{{c1::moon::secretHint}} orbits',
                'other back',
                [],
                [0],
              ),
              ('O', basic, 'wordonly A*B', 'other back', [], [0]),
            ] else ...[
              ('X', typing, 'lockedonly', 'lockedsecond', [], [0]),
              ('Y', basic, 'visiblecontrol', 'other back', [], [0]),
            ],
          ];
      final expectedStored = <String, List<String>>{};
      for (final (key, type, front, back, tags, ords) in seeded) {
        final note = Note(
          notetypeId: type.id.value,
          guid: 'search-$key',
          fields: [front, back],
          tags: tags,
        );
        final added = await f.storage.addNoteToDeck(note, deck);
        expect(added.generatedCardCount, ords.length, reason: key);
        f.notes[key] = BigInt.parse(note.id.toString());
        final actual = (await f.storage.cardsOfNotes([note.id]))[note.id]!;
        expect(
          actual.map((card) => card.templateIdx),
          orderedEquals(ords),
          reason: key,
        );
        f.cards[key] = actual
            .map((card) => BigInt.parse(card.id.toString()))
            .toList();
        // Explicit expected NFC transformations, not computed by production.
        expectedStored[key] = [
          normalize && key == 'G'
              ? 'Café'
              : normalize && key == 'J'
              ? 'foó'
              : front,
          back,
        ];
      }
      // Fixture-only protected visibility setup, same exact valid protobuf
      // field row after genuine owner close, before all physical baselines.
      final hides = <(Notetype, int)>[
        if (excludeAllTypes)
          for (final type in types)
            for (var ord = 0; ord < type.fields.length; ord++) (type, ord)
        else if (allExcluded) ...[(typing, 0), (typing, 1)] else ...[
          (basic, 1),
          (reversed, 0),
        ],
      ];
      await f.storage.close();
      f.opened = false;
      final setup = sqlite3.open(f.path)
        ..createCollation(name: 'unicase', function: compareUniCase);
      try {
        for (final (type, ord) in hides) {
          final field = type.fields[ord];
          expect(field.config.excludeFromSearch, isFalse);
          final config = field.config.deepCopy()..excludeFromSearch = true;
          final mid = type.id.value.toInt();
          final old = setup
              .select('SELECT config FROM fields WHERE ntid=? AND ord=?', [
                mid,
                ord,
              ])
              .single
              .columnAt(0);
          expect(old, field.config.writeToBuffer());
          setup.execute(
            'UPDATE fields SET config=? WHERE ntid=? AND ord=? AND config=?',
            [config.writeToBuffer(), mid, ord, field.config.writeToBuffer()],
          );
          expect(setup.updatedRows, 1);
        }
        for (final entry in expectedStored.entries) {
          final row = setup.select(
            'SELECT typeof(flds), hex(flds) FROM notes WHERE id=?',
            [f.notes[entry.key]!],
          ).single;
          expect(row.columnAt(0), 'text');
          final expected = utf8
              .encode(entry.value.join('\x1f'))
              .map((b) => b.toRadixString(16).padLeft(2, '0'))
              .join()
              .toUpperCase();
          expect(row.columnAt(1), expected, reason: entry.key);
        }
      } finally {
        setup.close();
      }
      await f.open();
      expect(f.storage.readCollectionConfig('normalize_note_text'), normalize);
      expect(
        f.storage.readCollectionConfig('ignoreAccentsInSearch'),
        ignoreAccents,
      );
      for (final (type, ord) in hides) {
        final reopened = (await f.storage.getNotetypesByIds([type.id])).single;
        final config = type.fields[ord].config.deepCopy()
          ..excludeFromSearch = true;
        expect(
          reopened.fields[ord].config.writeToBuffer(),
          config.writeToBuffer(),
        );
      }
      return f;
    } catch (error, stack) {
      await f.closeAfterFailure();
      Error.throwWithStackTrace(error, stack);
    }
  }

  Future<void> open() async {
    storage = await CollectionSqliteStorage.open(
      driver: nativeCollectionSqliteDriver(
        mediaStorage: DirectoryCollectionMediaStorage(mediaDirectory),
      ),
      location: path,
      nowMillis: () => DateTime.utc(2026, 5, 9, 13).millisecondsSinceEpoch,
    );
    opened = true;
  }

  (bool, bool, String?, String?, int, int) undoState() => (
    storage.canUndoCollectionOperation,
    storage.canRedoCollectionOperation,
    storage.collectionUndoLabel,
    storage.collectionRedoLabel,
    storage.collectionUndoLastStep,
    storage.collectionUndoGeneration,
  );

  Future<List<BigInt>> searchWithContext(
    String query,
    SearchResultType mode, {
    void Function()? requireCurrent,
  }) async {
    final parsed = parse(query);
    final captured = storage;
    final timing = captured.timingTodayForNow();
    return captured.executeSearchWithCollectionContext(
      parsed.length == 1 ? parsed.single : GroupNode(parsed),
      resultType: mode,
      timing: SearchSqlTiming(
        daysElapsed: timing.daysElapsed,
        now: BigInt.from(timing.now),
        learnAheadSecs: 1200,
        nextDayAt: BigInt.from(timing.nextDayAt),
      ),
      sortOrder: SearchSqlSortOrder.custom(
        mode == SearchResultType.cards ? 'c.id' : 'n.id',
      ),
      requireCurrent:
          requireCurrent ??
          () {
            if (!opened || !identical(storage, captured)) {
              throw StateError('obsolete fixture owner');
            }
          },
    );
  }

  Future<void> assertContextResult(
    List<String> failures,
    String query,
    Set<String> full,
  ) async {
    for (final mode in [SearchResultType.notes, SearchResultType.cards]) {
      final expected = mode == SearchResultType.notes
          ? full.map((key) => notes[key]!).toSet()
          : full.expand((key) => cards[key]!).toSet();
      try {
        final actual = await searchWithContext(query, mode);
        if (actual.length != expected.length ||
            actual.toSet().length != actual.length ||
            !actual.toSet().containsAll(expected)) {
          failures.add(
            'collection-context ${mode.name} $query expected $expected actual $actual',
          );
        }
      } catch (error) {
        failures.add('collection-context ${mode.name} $query threw $error');
      }
    }
  }

  Future<void> assertStatisticsResult(
    List<String> failures,
    String query,
    Set<String> expected,
  ) async {
    final expectedCards = expected.expand((key) => cards[key]!).toSet();
    final expectedNotes = expected.map((key) => notes[key]!).toSet();
    try {
      final actual = await storage.statisticsCards(query);
      final actualCards = actual.keys
          .map((id) => BigInt.parse(id.toString()))
          .toSet();
      final cardsRead = await storage.getCardsByIds(actual.keys);
      final actualNotes = cardsRead
          .map((card) => BigInt.parse(card.noteId.toString()))
          .toSet();
      if (actualCards.length != expectedCards.length ||
          !actualCards.containsAll(expectedCards) ||
          cardsRead.length != actualCards.length ||
          actualNotes.length != expectedNotes.length ||
          !actualNotes.containsAll(expectedNotes)) {
        failures.add(
          'repaired full statistics $query expected $expectedCards/$expectedNotes actual $actualCards/$actualNotes',
        );
      }
    } catch (error) {
      failures.add('repaired full statistics $query threw $error');
    }
  }

  Future<List<BigInt>> search(String query, SearchResultType mode) async {
    final parsed = parse(query);
    final plan = compileSearchSqlWithSort(
      parsed.length == 1 ? parsed.single : GroupNode(parsed),
      resultType: mode,
      fieldSearchContext: await storage.resolveFieldSearchContext(),
      sortOrder: SearchSqlSortOrder.custom(
        mode == SearchResultType.cards ? 'c.id' : 'n.id',
      ),
    );
    return storage.executeSearchPlan(plan);
  }

  Future<void> assertResult(
    List<String> failures,
    String query,
    Set<String> browser,
    Set<String> full,
  ) async {
    for (final mode in [SearchResultType.notes, SearchResultType.cards]) {
      final expected = mode == SearchResultType.notes
          ? browser.map((key) => notes[key]!).toSet()
          : browser.expand((key) => cards[key]!).toSet();
      try {
        final actual = await search(query, mode);
        if (actual.length != expected.length ||
            actual.toSet().length != actual.length ||
            !actual.toSet().containsAll(expected)) {
          failures.add(
            'Browser-default ${mode.name} $query expected $expected actual $actual',
          );
        }
      } catch (error) {
        failures.add('Browser-default ${mode.name} $query threw $error');
      }
    }
    // Actual full statistics context only exposes card IDs. Resolve those
    // actual returned cards to note IDs; this is not a Browser UI notes mode.
    final expectedCards = full.expand((key) => cards[key]!).toSet();
    final expectedNotes = full.map((key) => notes[key]!).toSet();
    try {
      final actualMap = await storage.statisticsCards(query);
      final actualCards = actualMap.keys
          .map((id) => BigInt.parse(id.toString()))
          .toSet();
      final actualRows = await storage.getCardsByIds(actualMap.keys);
      final actualNotes = actualRows
          .map((card) => BigInt.parse(card.noteId.toString()))
          .toSet();
      if (actualCards.length != expectedCards.length ||
          !actualCards.containsAll(expectedCards) ||
          actualRows.length != actualCards.length ||
          actualNotes.length != expectedNotes.length ||
          !actualNotes.containsAll(expectedNotes)) {
        failures.add(
          'full statistics $query expected cards $expectedCards notes $expectedNotes actual cards $actualCards notes $actualNotes',
        );
      }
    } catch (error) {
      failures.add('full statistics $query threw $error');
    }
  }

  Future<void> assertCloze(
    List<String> failures,
    String query,
    Set<String> full,
  ) async {
    // Current Browser compile call omits cloze context, an existing gap,
    // not the expected correct feature. Full actual statistics gets context.
    for (final mode in [SearchResultType.notes, SearchResultType.cards]) {
      try {
        final unexpected = await search(query, mode);
        failures.add(
          'Browser-default $query should report missing cloze context, got $unexpected',
        );
      } on ArgumentError catch (error) {
        if (error.message !=
            'StripClozes requires explicit SearchSqlTextContext values.')
          failures.add('Browser-default $query wrong ArgumentError $error');
        // Source-characterization only, do not claim UI acceptance.
      } catch (error) {
        failures.add('Browser-default $query unexpected error $error');
      }
    }
    try {
      final actualMap = await storage.statisticsCards(query);
      final actualCards = actualMap.keys
          .map((id) => BigInt.parse(id.toString()))
          .toSet();
      final actualRows = await storage.getCardsByIds(actualMap.keys);
      final actualNotes = actualRows
          .map((card) => BigInt.parse(card.noteId.toString()))
          .toSet();
      final expectedCards = full.expand((key) => cards[key]!).toSet();
      final expectedNotes = full.map((key) => notes[key]!).toSet();
      if (actualCards.length != expectedCards.length ||
          !actualCards.containsAll(expectedCards) ||
          actualRows.length != actualCards.length ||
          actualNotes.length != expectedNotes.length ||
          !actualNotes.containsAll(expectedNotes)) {
        failures.add(
          'full cloze $query expected $expectedCards/$expectedNotes actual $actualCards/$actualNotes',
        );
      }
    } catch (error) {
      failures.add('full cloze $query threw $error');
    }
  }

  Future<List<String>> check({bool useCollectionContext = false}) async {
    final failures = <String>[];
    for (final (query, browser, full) in <(String, Set<String>, Set<String>)>[
      (r'"re:\bone"', {'A'}, {'A'}),
      (r'"re:\btest\%"', {'A'}, {'A'}),
      (r're:te\"st', {'A'}, {'A'}),
      (r'"Front:re:\btest\%"', {'A'}, {'A'}),
      (r'"*:re:\btest\%"', {'A'}, {'A'}),
      (r'"tag:re:.ne|tw."', {'A', 'B', 'C'}, {'A', 'B', 'C'}),
      (r'tag:re:\\', {'E'}, {'E'}),
      ('re:shadowonly', {'A'}, {}),
      ('w:shadowonly', {'A'}, {}),
      ('nc:shadowonly', {'A'}, {}),
      ('Back:re:shadowonly', {'A'}, {'A'}),
      ('*:re:shadowonly', {'A'}, {'A'}),
      ('re:sortsecret', {'E'}, {}),
      ('w:sortsecret', {'E'}, {}),
      ('nc:sortsecret', {'E'}, {}),
      ('Front:re:sortsecret', {'E'}, {'E'}),
      ('*:re:sortsecret', {'E'}, {'E'}),
      ('re:visibleone', {'E'}, {'E'}),
      (
        're:Cafe\u0301',
        normalize ? {} : {'G'},
        normalize ? {'C', 'G', 'M'} : {'G'},
      ),
      (
        're:Café',
        normalize ? {'C', 'G', 'M'} : {'C', 'M'},
        normalize ? {'C', 'G', 'M'} : {'C', 'M'},
      ),
      ('nc:cafe', {'C', 'G', 'M'}, {'C', 'G', 'M'}),
      ('Front:nc:cafe', {'G'}, {'G'}),
      ('*:nc:cafe', {}, {}),
      ('Front:nc:Über*', {'F'}, {'F'}),
      ('tag:nc:cafe', {'C'}, {'C'}),
      ('Front:nc:sortsecret', {'E'}, {'E'}),
      ('nc:uber', {'F'}, {'F'}),
      ('nc:AE', {'F'}, {'F'}),
      ('nc:compat1', {'F'}, {'F'}),
      ('nc:fi', {'B', 'F'}, {'B', 'F'}),
      ('w:cafe', {}, ignoreAccents ? {'C', 'G', 'M'} : {}),
      ('w:foo', {'C', 'I'}, ignoreAccents ? {'C', 'I', 'J'} : {'C', 'I'}),
      (
        'w:*foo',
        {'B', 'C', 'D', 'I'},
        ignoreAccents ? {'B', 'C', 'D', 'I', 'J'} : {'B', 'C', 'D', 'I'},
      ),
      ('w:*fo_o*', {'B'}, {'B'}),
      ('w:𐐨', {'H'}, {'H'}),
      (r'w:A\*B', {'O'}, {'O'}),
    ]) {
      if (useCollectionContext) {
        await assertContextResult(failures, query, full);
      } else {
        await assertResult(failures, query, browser, full);
      }
    }
    for (final (query, expected) in <(String, Set<String>)>[
      ('sc:moon', {'L'}),
      ('"sc:moon orbits"', {'L'}),
      ('sc:secretHint', {}),
      ('sc:c1', {}),
      ('sc:café', {'M'}),
      ('sc:cafe', ignoreAccents ? {'M'} : {}),
    ]) {
      if (useCollectionContext) {
        await assertContextResult(failures, query, expected);
      } else {
        await assertCloze(failures, query, expected);
      }
    }
    for (final query in [
      r're:[',
      r'"re:(?=x)"',
      r'"re:(x)\1"',
      r'"Front:re:["',
      r'"tag:re:["',
    ]) {
      for (final mode in [SearchResultType.notes, SearchResultType.cards]) {
        try {
          final actual = useCollectionContext
              ? await searchWithContext(query, mode)
              : await search(query, mode);
          failures.add(
            'invalid regex $query ${mode.name} unexpectedly returned $actual',
          );
        } on SqliteException {
          // The parser accepts the pattern; actual SQL validates it.
        } catch (error) {
          failures.add('invalid regex $query ${mode.name} wrong error $error');
        }
      }
      try {
        final actual = await storage.statisticsCards(query);
        failures.add(
          'invalid regex full $query unexpectedly returned ${actual.keys}',
        );
      } on SqliteException {
        // Keep actual SQL errors distinct from parser errors.
      } catch (error) {
        failures.add('invalid regex full $query wrong error $error');
      }
    }
    for (final query in [r'nc:\q', r'sc:\q', r'w:\q']) {
      try {
        parse(query);
        failures.add('invalid generic escape $query accepted');
      } on SearchParseException catch (error) {
        if (error.code != SearchErrorCode.unknownEscape)
          failures.add('$query wrong parse code ${error.code}');
      }
    }
    if (useCollectionContext) {
      await assertContextResult(failures, 're:visibleone', {'E'});
    } else {
      await assertResult(failures, 're:visibleone', {'E'}, {'E'});
    }
    return failures;
  }

  Future<List<String>> checkAllExcluded() async {
    final failures = <String>[];
    // Core source emits a trailing-comma regexp_fields predicate for a
    // zero-ordinal type. Current full statistics omits this type; characterize
    // actual safe omission, not claim complete Core runtime parity.
    await assertResult(failures, 're:lockedonly', {'X'}, {});
    await assertResult(failures, 'w:lockedonly', {'X'}, {});
    await assertResult(failures, 'nc:lockedonly', {'X'}, {});
    await assertResult(failures, 'Front:re:lockedonly', {'X'}, {'X'});
    await assertResult(failures, '*:re:lockedonly', {'X'}, {'X'});
    await assertResult(failures, 're:visiblecontrol', {'Y'}, {'Y'});
    return failures;
  }

  Future<List<String>> checkZeroIncluded() async {
    final failures = <String>[];
    // Historical raw evidence retained the old malformed SQL error. The
    // original Browser-default mirror still characterizes its missing context;
    // the repaired full context must now return exactly zero IDs.
    for (final query in ['re:lockedonly', 'w:lockedonly', 'nc:lockedonly']) {
      for (final mode in [SearchResultType.notes, SearchResultType.cards]) {
        final expected = mode == SearchResultType.notes
            ? notes['X']!
            : cards['X']!.single;
        try {
          final actual = await search(query, mode);
          if (actual.length != 1 || actual.single != expected)
            failures.add(
              'Browser-default zero context $query expected $expected actual $actual',
            );
        } catch (error) {
          failures.add('Browser-default zero context $query threw $error');
        }
      }
      try {
        final actual = await storage.statisticsCards(query);
        if (actual.isNotEmpty) {
          failures.add(
            'full zero context $query unexpectedly returned ${actual.keys}',
          );
        }
      } catch (error) {
        failures.add('repaired full zero context $query threw $error');
      }
    }
    await assertResult(failures, 'Front:re:lockedonly', {'X'}, {'X'});
    await assertResult(failures, '*:re:lockedonly', {'X'}, {'X'});
    return failures;
  }

  Future<Map<String, Object>> closeAndRead() async {
    await storage.close();
    opened = false;
    final cold = sqlite3.open(path, mode: OpenMode.readOnly)
      ..createCollation(name: 'unicase', function: compareUniCase);
    try {
      expect(cold.select('PRAGMA quick_check').single.columnAt(0), 'ok');
      return {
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
          table: _physicalTable(cold, table),
        'media': await _mediaRaw(),
      };
    } finally {
      cold.close();
    }
  }

  static Object _physicalTable(Database db, String table) {
    final columns = db.select('PRAGMA table_info($table)');
    expect(columns, isNotEmpty);
    final names = columns.map((row) => row['name'] as String).toList();
    expect(names.toSet(), hasLength(names.length));
    final selected = <String>[];
    for (final name in names) {
      expect(name, matches(RegExp(r'^[a-zA-Z_][a-zA-Z_0-9]*$')));
      final quoted = '"$name"';
      selected.add('typeof($quoted)');
      // SQL HEX of actual TEXT bytes also preserves bytes that a Dart String
      // round-trip might normalize; REAL is never cast to text.
      selected.add(
        "CASE WHEN typeof($quoted) IN ('text','blob') "
        'THEN hex($quoted) ELSE $quoted END',
      );
    }
    final selectedList = selected.join(', ');
    final rows = db.select('SELECT $selectedList FROM $table NOT INDEXED');
    final encoded = <String>[];
    for (final row in rows) {
      final cells = <Object?>[];
      for (var index = 0; index < names.length; index++) {
        final type = row.columnAt(index * 2);
        final value = row.columnAt(index * 2 + 1);
        switch (type) {
          case 'null':
            expect(value, isNull);
            cells.add([type, null]);
          case 'integer':
            expect(value is int || value is BigInt, isTrue);
            cells.add([type, value.toString()]);
          case 'real':
            expect(value, isA<double>());
            final bits = ByteData(8)..setFloat64(0, value as double);
            cells.add([type, base64Encode(bits.buffer.asUint8List())]);
          case 'text':
          case 'blob':
            expect(value, isA<String>());
            expect(value as String, matches(RegExp(r'^(?:[0-9A-F]{2})*$')));
            cells.add([type, value]);
          default:
            fail('unknown SQLite storage class $type');
        }
      }
      encoded.add(jsonEncode(cells));
    }
    return {
      'schema': columns.map((row) => row.values.toList()).toList(),
      'count': db.select('SELECT count(*) FROM $table').single.columnAt(0),
      'rows': encoded..sort(),
    };
  }

  Future<Map<String, Object>> _mediaRaw() async {
    final result = <String, Object>{};
    await for (final entity in mediaDirectory.list(followLinks: false)) {
      expect(entity, isA<File>());
      final file = entity as File;
      final stat = await file.stat();
      result[file.uri.pathSegments.last] = [
        stat.size,
        stat.modified.microsecondsSinceEpoch,
        await file.readAsBytes(),
      ];
    }
    expect(result.keys, ['control.bin']);
    return result;
  }

  Future<void> closeAfterFailure() async {
    try {
      if (opened) {
        await storage.close();
        opened = false;
      }
    } catch (error, stack) {
      // Secondary cleanup failure must not obscure the real assertion.
      stderr.writeln('A10-09 secondary close failure: $error\n$stack');
    }
    stderr.writeln('A10-09 retained disposable fixture: ${directory.path}');
  }

  Future<void> dispose() async {
    if (opened) {
      await storage.close();
      opened = false;
    }
    await directory.delete(recursive: true);
  }
}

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
