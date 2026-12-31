/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:convert';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show DirectoryCollectionMediaStorage, verifyNativeCustomStudyPhysicalFile;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart'
    show ProfileId, CustomStudyCardState, ReviewSessionPhase;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

final class _Trace implements CoreBackendTransport {
  _Trace(this.delegate);
  final CoreBackendTransport delegate;
  int requests = 0;
  bool loseNextResponse = false;
  VoidCallback? afterAcknowledgedCustomStudy;

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List request, {
    bool allowConcurrent = false,
  }) async {
    final customStudy =
        serviceId == CoreCollectionServices.backendSchedulerServiceId &&
        methodId == CoreCollectionServices.backendSchedulerCustomStudyMethodId;
    if (customStudy) requests++;
    final response = await delegate.runServiceMethod(
      serviceId,
      methodId,
      request,
      allowConcurrent: allowConcurrent,
    );
    if (customStudy && loseNextResponse) {
      loseNextResponse = false;
      throw StateError('Actual committed Custom Study response lost');
    }
    if (customStudy) afterAcknowledgedCustomStudy?.call();
    return response;
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List request) =>
      delegate.runDbCommand(request);
  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => delegate.openCollection(
    collectionPath: collectionPath,
    mediaFolderPath: mediaFolderPath,
    mediaDbPath: mediaDbPath,
  );
  @override
  Future<void> closeCollection() => delegate.closeCollection();
  @override
  Future<void> close() => delegate.close();
}

final class _Fixture {
  _Fixture(this.core) {
    for (final id in [a, b]) {
      io.Directory('${root.path}/${id.value}/media')
          .createSync(recursive: true);
      io.File('${root.path}/${id.value}/media/control.bin')
          .writeAsBytesSync([1, 17, 255]);
    }
    runtime = core
        ? CollectionRuntime(
            locationForProfile: (id) async => path(id),
            coreOwnsCollection: true,
            createCoreBackend: (_) async => _Trace(
              await NativeCoreBackendTransport.open(
                initRequest: BackendInit().writeToBuffer(),
              ),
            ),
            openCoreCollectionForProfile: (id, backend, location) =>
                backend.openCollection(
                  collectionPath: location,
                  mediaFolderPath: '${root.path}/${id.value}/media',
                  mediaDbPath: '${root.path}/${id.value}/media.db',
                ),
          )
        : CollectionRuntime(
            locationForProfile: (id) async => path(id),
            createDriverForProfile: (id) async => CollectionSqliteDriver(
              openDatabase: sqlite3.open,
              verifyCustomStudyPhysicalFile:
                  verifyNativeCustomStudyPhysicalFile,
              mediaStorage: DirectoryCollectionMediaStorage(
                io.Directory('${root.path}/${id.value}/media'),
              ),
              flush: () async {
                flushes++;
                if (loseNextFlush) {
                  loseNextFlush = false;
                  throw StateError('Actual SQLite flush receipt lost');
                }
              },
            ),
          );
    repo = CollectionDeckPickerRepository(runtime);
  }
  final bool core;
  final root = io.Directory.systemTemp.createTempSync(
    'anki-finished-custom-study-',
  );
  final a = const ProfileId('custom-study-a');
  final b = const ProfileId('custom-study-b');
  late final CollectionRuntime runtime;
  late final CollectionDeckPickerRepository repo;
  int flushes = 0;
  bool loseNextFlush = false;
  String path(ProfileId id) => '${root.path}/${id.value}/collection.anki2';
  void cloneClosed(ProfileId source, ProfileId target) {
    expect(runtime.openProfileId, isNull);
    expect(runtime.isOpenFor(source), isFalse);
    expect(runtime.isOpenFor(target), isFalse);
    final sourcePath = path(source);
    final targetPath = path(target);
    for (final suffix in ['', '-wal', '-shm']) {
      expect(
        io.File('$targetPath$suffix').existsSync(),
        isFalse,
        reason: 'new disposable clone has no prior database or sidecars',
      );
    }

    final before = _physical(this, source);
    final media = io.File(
      '${root.path}/${source.value}/media/control.bin',
    ).readAsBytesSync();

    // A genuinely closed SQLite connection can leave persistent sidecar
    // files. Do not discard a WAL or copy a main file with uncheckpointed
    // frames. This connection belongs only to the disposable fixture.
    final checkpointDb = sqlite3.open(sourcePath);
    try {
      registerUnicaseCollation(checkpointDb);
      checkpointDb.execute('PRAGMA busy_timeout = 0');
      expect(
        checkpointDb
            .select('PRAGMA locking_mode = EXCLUSIVE')
            .single
            .columnAt(0),
        'exclusive',
      );
      final journalMode = checkpointDb
          .select('PRAGMA journal_mode')
          .single
          .columnAt(0);
      final checkpoint = checkpointDb
          .select('PRAGMA wal_checkpoint(TRUNCATE)')
          .single;
      final busy = checkpoint.columnAt(0);
      final logFrames = checkpoint.columnAt(1);
      final copiedFrames = checkpoint.columnAt(2);
      expect(busy, 0, reason: 'actual checkpoint must not be busy');
      if (journalMode == 'wal') {
        expect(logFrames, isA<int>());
        expect(logFrames, greaterThanOrEqualTo(0));
        expect(copiedFrames, logFrames, reason: 'all WAL frames checkpointed');
      } else {
        expect(logFrames, -1, reason: 'non-WAL source has no WAL frames');
        expect(copiedFrames, -1);
      }
      debugPrint(
        'Custom Study cold clone: journal=$journalMode '
        'checkpoint=[$busy,$logFrames,$copiedFrames]',
      );
      // Independently obtain and release the real exclusive transaction on
      // the same connection; no data write is performed.
      checkpointDb.execute('BEGIN EXCLUSIVE');
      try {
        expect(checkpointDb.autocommit, isFalse);
      } finally {
        checkpointDb.execute('ROLLBACK');
      }
      expect(checkpointDb.autocommit, isTrue);
    } finally {
      checkpointDb.close();
    }

    void expectNoWalFrames() {
      final wal = io.File('$sourcePath-wal');
      final length = wal.existsSync() ? wal.lengthSync() : 0;
      expect(length, 0, reason: 'no actual WAL header/frames remain');
      debugPrint(
        'Custom Study closed source sidecars: WAL bytes=$length, '
        'SHM exists=${io.File('$sourcePath-shm').existsSync()}',
      );
    }
    expectNoWalFrames();
    _sameRaw(before, _physical(this, source));
    expectNoWalFrames();
    expect(
      io.File(
        '${root.path}/${source.value}/media/control.bin',
      ).readAsBytesSync(),
      media,
    );

    // The fixture alone owns both paths. Source main bytes are now complete;
    // neither source sidecar is deleted or copied to the new target.
    expectNoWalFrames();
    final bytes = io.File(sourcePath).readAsBytesSync();
    expectNoWalFrames();
    io.File(sourcePath).copySync(targetPath);
    for (final suffix in ['-wal', '-shm']) {
      expect(io.File('$targetPath$suffix').existsSync(), isFalse);
    }
    expect(
      io.File(targetPath).readAsBytesSync(),
      bytes,
      reason: 'byte-identical physical fixture clones',
    );
    _sameRaw(before, _physical(this, target));
    expect(
      io.File(
        '${root.path}/${target.value}/media/control.bin',
      ).readAsBytesSync(),
      media,
    );
    _sameRaw(before, _physical(this, source));
    expectNoWalFrames();
  }

  CoreCollectionServices get services =>
      CoreCollectionServices(runtime.runCoreServiceMethod);
  _Trace get trace => runtime.coreBackend! as _Trace;
  int get writes => core ? trace.requests : flushes;
  Future<int> newStudied(Int64 id) async => core
      ? (await services.getDeck(id)).common.newStudied
      : runtime.storage!.decks.getDeck(id)!.common.newStudied;
  Future<(Int64, Int64)> cardDecks(Int64 cid) async {
    if (core) {
      final card = await services.getCard(cid);
      return (card.deckId, card.originalDeckId);
    }
    final card = (await runtime.storage!.getCard(cid))!;
    return (card.deckId, card.originalDeckId);
  }

  Future<void> open(ProfileId id) async {
    await runtime.switchProfile(id, () async {});
    if (core) {
      await runtime.openCore(id);
    } else {
      await runtime.openOrCreate(
        id,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
    }
  }

  Future<DeckPickerDeck> deck(String name) async {
    Iterable<DeckPickerDeck> flatten(List<DeckPickerDeck> items) sync* {
      for (final item in items) {
        yield item;
        yield* flatten(item.children);
      }
    }

    return flatten(await repo.loadDecks()).singleWhere((d) => d.name == name);
  }

  Future<Int64> seed(DeckPickerDeck deck, String marker) async {
    if (core) {
      final type = (await services.getNotetypeIdByName('Basic')).ntid;
      final note = await services.newNote(type);
      note.fields[0] = marker;
      note.fields[1] = 'Actual answer';
      note.tags.add('fixturetag');
      final nid = (await services.addNote(
        notes.AddNoteRequest(note: note, deckId: deck.exactId!),
      )).noteId;
      return (await services.cardsOfNote(nid)).cids.single;
    }
    final storage = runtime.storage!;
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final type = types.firstWhere(
      (t) => t.fields.length == 2 && t.templates.length == 1 && !t.isCloze,
    );
    final note = models.Note.newNote(type, randomU64: () => BigInt.from(314159))
      ..setField(0, marker)
      ..setField(1, 'Actual answer')
      ..prepareForUpdate(type, normalizeText: false);
    await storage.addNote(note);
    return storage.addCard(
      models.Card.newCard(
        noteId: note.id,
        templateIdx: 0,
        deckId: deck.exactId!,
        due: 1,
      ),
    );
  }

  CapturedCustomStudyTarget target(DeckPickerDeck deck, ProfileId id) =>
      repo.captureCustomStudyTarget(deck, visibleProfileId: id.value)!;

  Future<void> dispose() async {
    await runtime.close();
    root.deleteSync(recursive: true);
  }
}

const _tables = [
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
];
Map<String, List<String>> _physical(_Fixture f, ProfileId id) {
  final db = sqlite3.open(f.path(id), mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    return {
      for (final table in _tables)
        table:
            (db
                .select('SELECT * FROM $table')
                .map((row) => jsonEncode(Map<String, Object?>.of(row)))
                .toList()
              ..sort()),
    };
  } finally {
    db.close();
  }
}

void _sameRaw(
  Map<String, List<String>> before,
  Map<String, List<String>> after,
) {
  for (final table in _tables) {
    expect(after[table], before[table], reason: 'cold unchanged $table');
  }
}

bool _current() => true;
const _preview = CustomStudyCommand.days(CustomStudyMode.previewNewCards, 1);
final _limit = CustomStudyCommand.limits(
  const CustomStudyLimitRequest(kind: CustomStudyLimitKind.newCards, delta: 1),
);

Future<void> _until(
  WidgetTester tester,
  String stage,
  bool Function() ready,
) async {
  for (var frame = 0; frame < 480 && !ready(); frame++) {
    final tick = await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 25));
      return true;
    });
    if (tick != true) throw tester.takeException() ?? StateError(stage);
    await tester.pump(const Duration(milliseconds: 25));
  }
  expect(ready(), isTrue, reason: stage);
}

Future<T?> _real<T>(
  WidgetTester tester,
  String stage,
  Future<T> Function() work,
) async {
  debugPrint('Custom Study real fixture: $stage');
  Future<void>? pending;
  T? result;
  (Object, StackTrace)? failure;
  var done = false;
  final started = await tester.runAsync(() async {
    pending = Future<T>.sync(work).then<void>(
      (value) {
        result = value;
        done = true;
      },
      onError: (Object error, StackTrace stack) {
        failure = (error, stack);
        done = true;
      },
    );
    return true;
  });
  if (started != true) {
    throw tester.takeException() ?? StateError('Cannot start $stage');
  }
  await _until(tester, '$stage real settled outcome', () => done);
  final joined = await tester.runAsync(() async {
    await pending;
    return true;
  });
  if (joined != true) {
    throw tester.takeException() ?? StateError('Cannot join $stage');
  }
  if (failure != null) Error.throwWithStackTrace(failure!.$1, failure!.$2);
  return result;
}

Map<String, Object?> _row(String raw) =>
    Map<String, Object?>.from(jsonDecode(raw) as Map);
String _actualColumn(Map<String, Object?> row, String key) =>
    row.keys.singleWhere((name) => name.toLowerCase() == key);
Map<String, Object?> _withoutTimestamp(
  Map<String, Object?> row,
  String key,
  Map<String, Object?> baseline,
) {
  final column = _actualColumn(row, key);
  final original = baseline[_actualColumn(baseline, key)]! as int;
  expect(
    row[column],
    greaterThanOrEqualTo(original),
    reason: 'only proven monotonic modification timestamp may differ',
  );
  return Map<String, Object?>.of(row)..remove(column);
}

void _compareCoreLimitCold(
  Map<String, List<String>> baseline,
  Map<String, List<String>> control,
  Map<String, List<String>> guarded,
  Set<String> possibleChangedDeckIds,
) {
  for (final table in _tables) {
    if (table == 'decks') {
      Map<String, Map<String, Object?>> index(List<String> records) => {
        for (final raw in records) _row(raw)['id'].toString(): _row(raw),
      };
      final old = index(baseline[table]!);
      final left = index(control[table]!);
      final right = index(guarded[table]!);
      expect(left.keys.toSet(), old.keys.toSet());
      expect(right.keys.toSet(), old.keys.toSet());
      for (final id in old.keys) {
        if (possibleChangedDeckIds.contains(id)) {
          expect(
            _withoutTimestamp(left[id]!, 'mtime_secs', old[id]!),
            _withoutTimestamp(right[id]!, 'mtime_secs', old[id]!),
            reason: 'every non-timestamp physical deck column $id',
          );
        } else {
          expect(left[id], old[id], reason: 'unrelated deck $id');
          expect(right[id], old[id]);
        }
      }
    } else if (table == 'col') {
      final old = _row(baseline[table]!.single);
      expect(
        _withoutTimestamp(_row(control[table]!.single), 'mod', old),
        _withoutTimestamp(_row(guarded[table]!.single), 'mod', old),
      );
    } else {
      expect(
        control[table],
        baseline[table],
        reason: 'actual original typed limit does not change $table',
      );
      expect(
        guarded[table],
        baseline[table],
        reason: 'guarded user operation does not change $table',
      );
    }
  }
}

void main() {
  for (final flag in [false, true]) {
    test(
      'actual Native Core differential nested limits applyAllParentLimits=$flag, original typed request vs guarded',
      () async {
        final f = _Fixture(true);
        try {
          await f.open(f.a);
          await f.repo.createDeck('Parent::Child');
          await f.repo.createDeck('Unrelated');
          final parent = await f.deck('Parent');
          final child = await f.deck('Parent::Child');
          final unrelated = await f.deck('Unrelated');
          await f.seed(child, 'Nested real due card');
          await f.seed(unrelated, 'Independent unrelated real card');
          await f.services.setConfigJsonNoUndo(
            'applyAllParentLimits',
            utf8.encode(jsonEncode(flag)),
          );
          await f.repo.selectDeck(child.id);
          // Canonicalize actual Core timing before cloning, then the day must
          // remain identical before and after each original/guarded request.
          final fixedDay =
              (await f.services.schedulerTimingToday()).daysElapsed;
          final ids = [parent.exactId!, child.exactId!, unrelated.exactId!];
          await f.runtime.close();
          final baseline = _physical(f, f.a);
          f.cloneClosed(f.a, f.b);
          final controls = <List<String>>[];
          final requests = [
            const CustomStudyLimitRequest(
              kind: CustomStudyLimitKind.newCards,
              delta: 2,
            ),
            const CustomStudyLimitRequest(
              kind: CustomStudyLimitKind.reviewCards,
              delta: 1,
            ),
            const CustomStudyLimitRequest(
              kind: CustomStudyLimitKind.newCards,
              delta: -1,
            ),
            const CustomStudyLimitRequest(
              kind: CustomStudyLimitKind.reviewCards,
              delta: -1,
            ),
            const CustomStudyLimitRequest(
              kind: CustomStudyLimitKind.newCards,
              delta: 0,
            ),
          ];
          Future<List<String>> counters() async {
            expect(
              (await f.services.schedulerTimingToday()).daysElapsed,
              fixedDay,
              reason: 'same actual Core day',
            );
            final config = jsonDecode(
              utf8.decode((await f.services.getAllConfig()).json),
            ) as Map;
            expect(config['applyAllParentLimits'], flag);
            final result = <String>[];
            for (final id in ids) {
              final deck = await f.services.getDeck(id);
              expect(deck.id, id);
              expect(deck.hasNormal(), isTrue);
              result.add(
                jsonEncode([
                  id.toString(),
                  deck.name,
                  deck.common.lastDayStudied,
                  deck.common.newStudied,
                  deck.common.reviewStudied,
                  deck.normal.extendNew,
                  deck.normal.extendReview,
                ]),
              );
            }
            return result;
          }

          await f.open(f.a);
          final originalUnrelated = (await counters()).last;
          for (final request in requests) {
            final rpc = switch (request.kind) {
              CustomStudyLimitKind.newCards => scheduler.CustomStudyRequest(
                deckId: child.exactId,
                newLimitDelta: request.delta,
              ),
              CustomStudyLimitKind.reviewCards => scheduler.CustomStudyRequest(
                deckId: child.exactId,
                reviewLimitDelta: request.delta,
              ),
            };
            final writes = f.trace.requests;
            await f.services.customStudy(
              rpc,
            ); // exact old typed Core request, independent control
            expect(f.trace.requests, writes + 1);
            final actual = await counters();
            expect(actual.last, originalUnrelated);
            controls.add(actual);
          }
          await f.runtime.close();
          final controlCold = _physical(f, f.a);
          await f.open(f.b);
          final target = f.target(child, f.b);
          expect(await target.readSelectedDeckId(_current), child.exactId);
          for (var i = 0; i < requests.length; i++) {
            final request = requests[i];
            final writes = f.trace.requests;
            final prepared = await target.prepare(
              CustomStudyCommand.limits(request),
              _current,
            );
            final result = await prepared.execute(
              replacementConfirmed: false,
              routeCurrent: _current,
            );
            expect(result.changed, request.delta != 0);
            expect(f.trace.requests, writes + (request.delta == 0 ? 0 : 1));
            expect(
              await counters(),
              controls[i],
              reason:
                  'actual corresponding Core source/parent counters+flag/day, delta ${request.delta}',
            );
            expect(target.hasUnconfirmed(), isFalse);
          }
          await f.runtime.close();
          _compareCoreLimitCold(baseline, controlCold, _physical(f, f.b), {
            parent.exactId.toString(),
            child.exactId.toString(),
          });
          for (final id in [f.a, f.b]) {
            expect(
              io.File('${f.root.path}/${id.value}/media/control.bin')
                  .readAsBytesSync(),
              [1, 17, 255],
            );
          }
        } finally {
          await f.dispose();
        }
      },
    );
  }

  for (final invalidateEpoch in [false, true]) {
    test(
      'actual Native Core stale-route acknowledged receipt ${invalidateEpoch ? 'refuses reused backend after advisory epoch' : 'resolves same real lifecycle'} without replay',
      () async {
        final f = _Fixture(true);
        try {
          await f.open(f.a);
          await f.repo.createDeck('Target');
          final deck = await f.deck('Target');
          await f.seed(deck, 'Actual acknowledged limit');
          await f.repo.selectDeck(deck.id);
          final source = f.target(deck, f.a);
          var current = true;
          final prepared = await source.prepare(_limit, () => current);
          f.trace.afterAcknowledgedCustomStudy = () => current = false;
          final writes = f.trace.requests;
          await expectLater(
            prepared.execute(
              replacementConfirmed: false,
              routeCurrent: () => current,
            ),
            throwsStateError,
          );
          f.trace.afterAcknowledgedCustomStudy = null;
          expect(f.trace.requests, writes + 1);
          expect(source.hasUnconfirmed(), isTrue);
          final originalBackend = f.runtime.coreBackend;
          final originalLifecycle = f.runtime.pendingCollectionLifecycle;
          final originalEpoch = f.runtime.coreAdvisoryEpoch;
          if (invalidateEpoch) {
            final original = (await f.services.getDeck(deck.exactId!))
                .writeToBuffer();
            // Real runtime advisory boundary, same actual backend instance and
            // same profile/physical state: the old epoch alone must prevent unlock.
            await f.runtime.withCoreAdvisoryTransition(() async {
              expect(identical(f.runtime.coreBackend, originalBackend), isTrue);
              expect(f.runtime.coreAdvisoryReady, isFalse);
              expect(
                f.repo.captureCustomStudyTarget(
                  deck,
                  visibleProfileId: f.a.value,
                ),
                isNull,
              );
              expect(
                (await f.services.getDeck(deck.exactId!)).writeToBuffer(),
                original,
              );
            });
            expect(identical(f.runtime.coreBackend, originalBackend), isTrue);
            expect(
              identical(
                f.runtime.pendingCollectionLifecycle,
                originalLifecycle,
              ),
              isTrue,
            );
            expect(
              identical(f.runtime.coreAdvisoryEpoch, originalEpoch),
              isFalse,
            );
            expect(f.runtime.coreAdvisoryReady, isTrue);
            expect(
              (await f.services.getDeck(deck.exactId!)).writeToBuffer(),
              original,
            );
          }
          final fresh = CollectionDeckPickerRepository(f.runtime)
              .captureCustomStudyTarget(deck, visibleProfileId: f.a.value)!;
          final report = await fresh.reviewUnconfirmed(_current);
          if (invalidateEpoch) {
            expect(
              report,
              contains(
                'original Core collection lifecycle or advisory epoch ended',
              ),
            );
            expect(report, contains('remains unconfirmed'));
            expect(report, contains('No write repeated'));
            expect(fresh.hasUnconfirmed(), isTrue);
            await expectLater(
              fresh.prepare(_limit, _current),
              throwsStateError,
            );
          } else {
            expect(
              report,
              contains('acknowledged by the original Core handle'),
            );
            expect(report, contains('exact current receipt matches'));
            expect(fresh.hasUnconfirmed(), isFalse);
          }
          expect(f.trace.requests, writes + 1);
        } finally {
          await f.dispose();
        }
      },
    );
  }

  test('actual Native Core malformed physical filtered member storage class cannot authorize replacement', () async {
    final f = _Fixture(true);
    try {
      await f.open(f.a);
      await f.repo.createDeck('Target');
      final deck = await f.deck('Target');
      final cid = await f.seed(deck, 'Malformed physical member control');
      await f.repo.selectDeck(deck.id);
      final first = await f.target(deck, f.a).prepare(_preview, _current);
      final created = await first.execute(
        replacementConfirmed: false,
        routeCurrent: _current,
      );
      expect(created.filteredDeckId, isNotNull);
      await f.runtime.close();
      final db = sqlite3.open(f.path(f.a));
      try {
        final before = db.select(
          'SELECT typeof(data),hex(CAST(data AS BLOB)) FROM cards WHERE id=?',
          [cid.toInt()],
        ).single;
        expect(before.columnAt(0), 'text');
        // Same raw bytes, wrong declared storage class; this must not become
        // a valid destructive replacement fingerprint even if typed Core
        // can project the same field payload.
        db.execute('UPDATE cards SET data=CAST(data AS BLOB) WHERE id=?', [
          cid.toInt(),
        ]);
        final malformed = db.select(
          'SELECT typeof(data),hex(data) FROM cards WHERE id=?',
          [cid.toInt()],
        ).single;
        expect(malformed.columnAt(0), 'blob');
        expect(malformed.columnAt(1), before.columnAt(1));
      } finally {
        db.close();
      }
      final baseline = _physical(f, f.a);
      await f.open(f.a);
      final bytes = await f.runtime.runCoreDbCommand(
        Uint8List.fromList(
          utf8.encode(
            jsonEncode({
              'kind': 'query',
              'sql':
                  'SELECT typeof(data) FROM cards WHERE id=CAST(? AS INTEGER)',
              'args': [cid.toString()],
              'first_row_only': false,
            }),
          ),
        ),
      );
      expect(jsonDecode(utf8.decode(bytes)), [
        ['blob'],
      ]);
      final fresh = f.target(deck, f.a);
      final beforeAttempts = f.trace.requests;
      await expectLater(
        fresh.prepare(_preview, _current),
        throwsA(anyOf(isA<StateError>(), isA<CoreBackendException>())),
      );
      expect(f.trace.requests, beforeAttempts);
      expect(fresh.hasUnconfirmed(), isFalse);
      await f.runtime.close();
      _sameRaw(baseline, _physical(f, f.a));
    } finally {
      await f.dispose();
    }
  });

  for (final core in [false, true]) {
    final backend = core ? 'Native Core' : 'SQLite';
    test(
      'actual $backend Custom Study capability: exact descendants, replacement, ABA and uncertainty',
      () async {
        final f = _Fixture(core);
        try {
          await f.open(f.a);
          await f.repo.createDeck('Empty');
          await f.repo.createDeck('Parent::Child');
          final parent = await f.deck('Parent');
          final child = await f.deck('Parent::Child');
          final empty = await f.deck('Empty');
          final cid = await f.seed(child, 'Owned child card');
          await f.repo.selectDeck(parent.id);
          final source = f.target(parent, f.a);
          if (!core) {
            final noMatch = await source.prepare(
              const CustomStudyCommand.tags(
                CustomStudyTagsRequest(
                  state: CustomStudyCardState.AllCardsRandom,
                  cardLimit: 1,
                  includedTags: ['definitely-nonexistent-fixture-tag'],
                ),
              ),
              _current,
            );
            await expectLater(
              noMatch.execute(
                replacementConfirmed: false,
                routeCurrent: _current,
              ),
              throwsStateError,
            );
            expect(
              source.hasUnconfirmed(),
              isFalse,
              reason: 'actual known rollback does not deadlock six future activities',
            );
          }
          expect(await f.target(empty, f.a).hasCards(_current), isFalse);
          expect(await source.hasCards(_current), isTrue);
          if (core) {
            expect(
              await f.services.verifiedCustomStudySessionName(),
              'Custom Study Session',
            );
          }
          final limit = await source.prepare(_limit, _current);
          final limitReceipt = await limit.execute(
            replacementConfirmed: false,
            routeCurrent: _current,
          );
          expect(limitReceipt.changed, isTrue);
          expect(limitReceipt.selectedDeckId, parent.exactId);
          final first = await source.prepare(_preview, _current);
          expect(first.replacementName, isNull);
          final receipt = await first.execute(
            replacementConfirmed: false,
            routeCurrent: _current,
          );
          expect(receipt.changed, isTrue);
          expect(receipt.filteredDeckId, isNotNull);
          expect(receipt.selectedDeckId, receipt.filteredDeckId);
          final filtered = await f.deck('Custom Study Session');
          expect(filtered.exactId, receipt.filteredDeckId);
          expect(
            f.repo.captureCustomStudyTarget(
              filtered,
              visibleProfileId: f.a.value,
            ),
            isNull,
          );
          // The same owned child remains part of its home deck despite the loan.
          expect(await source.hasCards(_current), isTrue);
          final beforeCancel = f.writes;
          final replacement = await source.prepare(_preview, _current);
          expect(replacement.replacementName, filtered.name);
          await expectLater(
            replacement.execute(
              replacementConfirmed: false,
              routeCurrent: _current,
            ),
            throwsStateError,
          );
          expect(f.writes, beforeCancel);
          final drifted = await source.prepare(_preview, _current);
          await f.repo.emptyFilteredDeck(filtered);
          final afterEmpty = f.writes;
          await expectLater(
            drifted.execute(replacementConfirmed: true, routeCurrent: _current),
            throwsStateError,
          );
          expect(f.writes, afterEmpty);
          final confirmed = await source.prepare(_preview, _current);
          expect(confirmed.replacementName, filtered.name);
          final rebuilt = await confirmed.execute(
            replacementConfirmed: true,
            routeCurrent: _current,
          );
          expect(rebuilt.filteredDeckId, filtered.exactId);
          await f.repo.emptyFilteredDeck(filtered);
          final tags = await source.prepare(
            const CustomStudyCommand.tags(
              CustomStudyTagsRequest(
                state: CustomStudyCardState.AllCardsRandom,
                cardLimit: 1,
              ),
            ),
            _current,
          );
          final tagged = await tags.execute(
            replacementConfirmed: tags.replacementName != null,
            routeCurrent: _current,
          );
          expect(tagged.filteredDeckId, isNotNull);
          expect(tagged.selectedDeckId, tagged.filteredDeckId);
          expect(await source.hasCards(_current), isTrue);
          final stale = await source.prepare(_limit, _current);
          await f.runtime.close();
          final beforeA = _physical(f, f.a);
          // A genuinely independent copied collection has identical physical
          // deck/card IDs, so numeric equality cannot grant old authority.
          f.cloneClosed(f.a, f.b);
          await f.open(f.b);
          final sameIdParent = await f.deck('Parent');
          expect(sameIdParent.exactId, parent.exactId);
          final clonedMembership = await f.cardDecks(cid);
          expect(clonedMembership.$1, tagged.filteredDeckId);
          expect(clonedMembership.$2, child.exactId);
          await f.runtime.close();
          final beforeB = _physical(f, f.b);
          await f.open(f.b);
          await expectLater(
            stale.execute(replacementConfirmed: false, routeCurrent: _current),
            throwsStateError,
          );
          await f.runtime.close();
          _sameRaw(beforeB, _physical(f, f.b));
          await f.open(f.a);
          // The old capability and receipt cannot become current after A-B-A.
          expect(source.isCurrent(), isFalse);
          await expectLater(source.hasCards(_current), throwsStateError);
          await expectLater(source.prepare(_limit, _current), throwsStateError);
          await f.runtime.close();
          _sameRaw(beforeA, _physical(f, f.a));
          _sameRaw(beforeB, _physical(f, f.b));
          await f.open(f.a);
          final fresh = f.target(await f.deck('Parent'), f.a);
          final held = await fresh.prepare(_limit, _current);
          final writes = f.writes;
          await expectLater(
            held.execute(
              replacementConfirmed: false,
              routeCurrent: () => false,
            ),
            throwsStateError,
          );
          expect(f.writes, writes);
          await f.repo.selectDeck(parent.id);
          final uncertain = await fresh.prepare(_limit, _current);
          if (core) {
            f.trace.loseNextResponse = true;
          } else {
            f.loseNextFlush = true;
          }
          await expectLater(
            uncertain.execute(
              replacementConfirmed: false,
              routeCurrent: _current,
            ),
            throwsStateError,
          );
          expect(fresh.hasUnconfirmed(), isTrue);
          final attempts = f.writes;
          await expectLater(fresh.prepare(_limit, _current), throwsStateError);
          final recreated = CollectionDeckPickerRepository(f.runtime);
          final recreatedTarget = recreated.captureCustomStudyTarget(
            parent,
            visibleProfileId: f.a.value,
          )!;
          expect(recreatedTarget.hasUnconfirmed(), isTrue);
          await expectLater(
            recreatedTarget.prepare(_limit, _current),
            throwsStateError,
          );
          final report = await recreatedTarget.reviewUnconfirmed(_current);
          expect(report, contains('No write repeated'));
          expect(
            recreatedTarget.hasUnconfirmed(),
            isTrue,
            reason: 'same connection is not durable proof after lost flush',
          );
          expect(f.writes, attempts);
          await f.runtime.close();
          final afterA = _physical(f, f.a);
          await f.open(f.a);
          final reopened = CollectionDeckPickerRepository(f.runtime)
              .captureCustomStudyTarget(parent, visibleProfileId: f.a.value)!;
          expect(reopened.hasUnconfirmed(), isTrue);
          final beforeReview = f.writes;
          final reopenedReport = await reopened.reviewUnconfirmed(_current);
          expect(reopenedReport, contains('No write repeated'));
          if (core) {
            expect(
              reopened.hasUnconfirmed(),
              isTrue,
              reason: 'lost Core response cannot be attributed to our RPC',
            );
          } else {
            expect(
              reopenedReport,
              contains('current persisted receipt matches'),
            );
            expect(reopened.hasUnconfirmed(), isFalse);
          }
          expect(f.writes, beforeReview);
          await f.runtime.close();
          _sameRaw(afterA, _physical(f, f.a));
          expect(afterA['notes'], beforeA['notes']);
          expect(afterA['revlog'], beforeA['revlog']);
          expect(afterA['cards']!.single, contains(cid.toString()));
          _sameRaw(beforeB, _physical(f, f.b));
          for (final id in [f.a, f.b]) {
            expect(
              io.File('${f.root.path}/${id.value}/media/control.bin')
                  .readAsBytesSync(),
              [1, 17, 255],
            );
          }
        } finally {
          await f.dispose();
        }
      },
    );

    testWidgets(
      'actual $backend finished reviewer Custom Study entry, empty, cancel, confirmed limit and tag',
      (tester) async {
        final f = _Fixture(core);
        final previous = SharedPreferencesAsyncPlatform.instance;
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1100, 760);
        final strings = AppLocalizationsEn();
        final entry = find.byKey(
          const ValueKey('reviewer-finished-custom-study'),
        );
        final noCards = find.text(strings.reviewerNoCards);
        bool finishedEntryEnabled() {
          final matches = entry.hitTestable().evaluate();
          if (matches.length != 1) return false;
          final element = matches.single;
          final widget = element.widget;
          return widget is FilledButton &&
              widget.onPressed != null &&
              ModalRoute.of(element)?.isCurrent == true;
        }

        Future<void> openFinishedChooser(String stage, String choice) async {
          await _until(
            tester,
            '$stage: enabled current entry',
            finishedEntryEnabled,
          );
          // One real tap only after the actual current route and button
          // admission are ready; a closing dialog may still block admission.
          await tester.tap(entry);
          await tester.pump();
          final option = find.widgetWithText(ListTile, choice);
          await _until(tester, '$stage: actual chooser and enabled choice', () {
            final dialogs = find.byType(AlertDialog).evaluate();
            final choices = option.hitTestable().evaluate();
            return dialogs.length == 1 &&
                ModalRoute.of(dialogs.single)?.isCurrent == true &&
                choices.length == 1 &&
                (choices.single.widget as ListTile).onTap != null &&
                ModalRoute.of(choices.single)?.isCurrent == true;
          });
          debugPrint('Custom Study actual chooser ready: $stage');
        }

        Future<void> tap(Finder finder, String stage) async {
          await _until(
            tester,
            stage,
            () => finder.hitTestable().evaluate().length == 1,
          );
          await tester.tap(finder);
          await tester.pump();
        }

        (Object, StackTrace)? primaryFailure;
        try {
          final decks = await _real(tester, 'seed actual backend', () async {
            await f.open(f.a);
            await f.repo.createDeck('Empty');
            await f.repo.createDeck('Parent::Child');
            final parent = await f.deck('Parent');
            final child = await f.deck('Parent::Child');
            final empty = await f.deck('Empty');
            final card = await f.seed(child, 'Real reviewer card');
            return (parent: parent, empty: empty, child: child, card: card);
          });
          expect(decks, isNotNull);
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: DeckPickerScreen(repository: f.repo, profileId: f.a.value),
            ),
          );
          await tap(
            find.byKey(ValueKey('deck-study-${decks!.empty.id}')),
            'real Empty play',
          );
          await _until(
            tester,
            'empty finished',
            () => noCards.evaluate().length == 1,
          );
          // Complete the actual eligibility read through the same repository.
          final emptyHasCards = await _real(
            tester,
            'actual empty eligibility',
            () => f.target(decks.empty, f.a).hasCards(_current),
          );
          expect(emptyHasCards, isFalse);
          await tester.pump();
          expect(entry, findsNothing);
          await tap(find.text(strings.backToDecks), 'return from empty');
          await tap(
            find.byKey(ValueKey('deck-study-${decks.parent.id}')),
            'parent with actual child card',
          );
          await tap(
            find.text(strings.reviewerShowAnswer),
            'show real child answer',
          );
          await tap(
            find.byKey(const ValueKey('review-rating-easy')),
            'rate actual card Easy',
          );
          await _until(
            tester,
            'nonempty finished and primary action',
            () =>
                noCards.evaluate().length == 1 &&
                entry.hitTestable().evaluate().length == 1,
          );
          expect(find.text(strings.controlsUndo), findsOneWidget);
          expect(find.text(strings.backToDecks), findsOneWidget);
          final writes = f.writes;
          await openFinishedChooser(
            'finished primary action',
            strings.increaseTodaysNewLimit,
          );
          await _until(
            tester,
            'real shared choice dialog',
            () => find.byType(AlertDialog).evaluate().length == 1,
          );
          for (final label in [
            strings.customStudyCardStateOrTag,
            strings.reviewAhead,
            strings.forgottenCards,
            strings.previewNewCards,
            strings.increaseTodaysNewLimit,
            strings.increaseTodaysReviewLimit,
          ]) {
            expect(find.text(label), findsOneWidget);
          }
          await tap(
            find.text(strings.deckPickerCancel),
            'cancel shared chooser',
          );
          await _until(
            tester,
            'same finished route restored',
            () =>
                find.byType(AlertDialog).evaluate().isEmpty &&
                finishedEntryEnabled(),
          );
          expect(f.writes, writes);
          expect(noCards, findsOneWidget);
          expect(find.text(strings.controlsUndo), findsOneWidget);
          // Keep a genuine enabled confirmation from the actual old dialog,
          // switch to a physically copied same-ID collection, then invoke only
          // the captured old callback as a stale control. No second mutation.
          await openFinishedChooser(
            'open old finished chooser before owner switch',
            strings.increaseTodaysNewLimit,
          );
          await tap(
            find.text(strings.increaseTodaysNewLimit),
            'select held old limit',
          );
          final heldDelta = find.byKey(
            const ValueKey('custom-study-limit-delta'),
          );
          await _until(
            tester,
            'old actual limit dialog',
            () => heldDelta.evaluate().length == 1,
          );
          await tester.enterText(heldDelta, '1');
          await tester.pump();
          final heldConfirm = find.widgetWithText(
            TextButton,
            strings.deckPickerOk,
          );
          await _until(
            tester,
            'old actual confirm enabled',
            () =>
                heldConfirm.hitTestable().evaluate().length == 1 &&
                tester.widget<TextButton>(heldConfirm).onPressed != null,
          );
          final oldConfirm = tester.widget<TextButton>(heldConfirm).onPressed!;
          final bBaseline = await _real(
            tester,
            'close old real owner / clone / open B',
            () async {
              await f.runtime.close();
              f.cloneClosed(f.a, f.b);
              final baseline = _physical(f, f.b);
              await f.open(f.b);
              return baseline;
            },
          );
          expect(bBaseline, isNotNull);
          Widget mountedProfile(ProfileId id) => MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DeckPickerScreen(repository: f.repo, profileId: id.value),
          );
          await tester.pumpWidget(mountedProfile(f.b));
          final playParent = find.byKey(
            ValueKey('deck-study-${decks.parent.id}'),
          );
          await _until(
            tester,
            'new actual profile with same parent ID',
            () =>
                playParent.hitTestable().evaluate().length == 1 &&
                find.byType(AlertDialog).evaluate().isEmpty,
          );
          final writesB = f.writes;
          oldConfirm();
          await tester.pump();
          expect(f.writes, writesB);
          await _real(tester, 'close actual B / verify / reopen A', () async {
            await f.runtime.close();
            _sameRaw(bBaseline!, _physical(f, f.b));
            await f.open(f.a);
            return true;
          });
          await tester.pumpWidget(mountedProfile(f.a));
          await tap(playParent, 'reopen actual finished parent after ABA');
          await _until(
            tester,
            'real finished after owner ABA',
            finishedEntryEnabled,
          );
          final oldNew = await _real(
            tester,
            'actual old limit counter',
            () => f.newStudied(decks.parent.exactId!),
          );
          expect(oldNew, isNotNull);
          final oldReviewer = tester
              .widget<ReviewerScreen>(find.byType(ReviewerScreen))
              .controller;
          await openFinishedChooser(
            'open finished chooser for actual limit',
            strings.increaseTodaysNewLimit,
          );
          await tap(
            find.text(strings.increaseTodaysNewLimit),
            'select actual limit',
          );
          final delta = find.byKey(const ValueKey('custom-study-limit-delta'));
          await _until(
            tester,
            'actual limit dialog',
            () => delta.evaluate().length == 1,
          );
          await tester.enterText(delta, '1');
          await tester.pump();
          await tap(
            find.text(strings.deckPickerOk),
            'confirm exactly one limit change',
          );
          await _until(tester, 'fresh reviewer after limit', () {
            final widgets = find.byType(ReviewerScreen).evaluate();
            if (widgets.length != 1) return false;
            final controller =
                (widgets.single.widget as ReviewerScreen).controller;
            return !identical(oldReviewer, controller) &&
                controller.phase == ReviewSessionPhase.finished &&
                !controller.isBusy &&
                finishedEntryEnabled() &&
                find.byType(AlertDialog).evaluate().isEmpty;
          });
          expect(
            await _real(
              tester,
              'actual new limit counter',
              () => f.newStudied(decks.parent.exactId!),
            ),
            oldNew! - 1,
          );
          await openFinishedChooser(
            'open finished chooser for actual tag/card state',
            strings.customStudyCardStateOrTag,
          );
          await tap(
            find.text(strings.customStudyCardStateOrTag),
            'select actual card-state option',
          );
          final dropdown = find.byType(
            DropdownButtonFormField<CustomStudyCardState>,
          );
          await tap(dropdown, 'open actual card state selector');
          await tap(
            find.text(strings.customStudyAllCardsRandom).hitTestable(),
            'select all current cards',
          );
          final count = find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextField),
          );
          await _until(
            tester,
            'one actual count control',
            () => count.evaluate().length == 1,
          );
          await tester.enterText(count, '1');
          await tester.pump();
          await tap(
            find.text(strings.create),
            'confirm actual filtered creation',
          );
          await _until(
            tester,
            'deck refresh after confirmed real filtered result',
            () =>
                find
                    .byKey(ValueKey('deck-study-${decks.parent.id}'))
                    .evaluate()
                    .length ==
                1,
          );
          final result = await _real(
            tester,
            'actual filtered receipt',
            () async {
              final selected = await f
                  .target(decks.parent, f.a)
                  .readSelectedDeckId(_current);
              final membership = await f.cardDecks(decks.card);
              return (selected, membership);
            },
          );
          expect(result, isNotNull);
          expect(result!.$1, isNot(decks.parent.exactId));
          expect(result.$2.$1, result.$1);
          expect(result.$2.$2, decks.child.exactId);
          expect(entry, findsNothing);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          final cold = await _real(
            tester,
            'actual final close and cold read',
            () async {
              await f.runtime.close();
              return _physical(f, f.a);
            },
          );
          expect(cold, isNotNull);
          expect(
            cold!['revlog'],
            hasLength(1),
            reason: 'one actual grade and no replay',
          );
          expect(
            io.File('${f.root.path}/${f.a.value}/media/control.bin')
                .readAsBytesSync(),
            [1, 17, 255],
          );
          _sameRaw(bBaseline!, _physical(f, f.b));
        } on Object catch (error, stack) {
          primaryFailure = (error, stack);
        } finally {
          try {
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            final closed = await _real(
              tester,
              'actual fixture close before disposal',
              () async {
                await f.runtime.close();
                return true;
              },
            );
            if (closed != true || f.runtime.openProfileId != null) {
              throw StateError('Custom Study fixture close not established');
            }
            // Only after the bounded, actually completed close. If a close
            // times out its future cannot later erase the unresolved fixture.
            if (primaryFailure == null) {
              f.root.deleteSync(recursive: true);
            } else {
              debugPrint(
                'Preserving failed Custom Study fixture for diagnosis',
              );
            }
          } on Object catch (error, stack) {
            if (primaryFailure == null) {
              primaryFailure = (error, stack);
            } else {
              debugPrint(
                'Secondary Custom Study fixture cleanup error: ${error.runtimeType}',
              );
            }
          } finally {
            try {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
            } on Object catch (error, stack) {
              primaryFailure ??= (error, stack);
            } finally {
              try {
                SharedPreferencesAsyncPlatform.instance = previous;
              } on Object catch (error, stack) {
                primaryFailure ??= (error, stack);
              }
            }
          }
        }
        if (primaryFailure != null) {
          Error.throwWithStackTrace(primaryFailure.$1, primaryFailure.$2);
        }
      },
    );
  }
}
