/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io' as io;

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

// Run actual collection work in the real zone. A queue request may follow a
// callback attached by a widget, so pump both zones before joining its receipt.
final class _TemplateFixtureAsync {
  _TemplateFixtureAsync(this.tester);
  final WidgetTester tester;
  bool uncertain = false;

  Future<void> until(String stage, bool Function() ready) async {
    debugPrint('SQLite template receipt fixture: $stage');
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
    debugPrint('SQLite template receipt fixture: $stage (start)');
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
      debugPrint('SQLite template receipt fixture: $stage (done)');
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
    debugPrint('SQLite template receipt fixture: $stage (tap start)');
    await tester.tap(target.hitTestable());
    debugPrint('SQLite template receipt fixture: $stage (tap done)');
    await tester.pump();
  }
}


const _tables = [
  ('notes', 'id'),
  ('cards', 'id'),
  ('revlog', 'id'),
  ('graves', 'oid,type'),
  ('decks', 'id'),
  ('deck_config', 'id'),
  ('notetypes', 'id'),
  ('fields', 'ntid,ord'),
  ('templates', 'ntid,ord'),
  ('config', 'key'),
  ('tags', 'tag'),
  ('col', 'id'),
];

Map<String, Object> _raw(Database db) {
  final result = <String, Object>{};
  for (final (table, order) in _tables) {
    final columns = db.select('PRAGMA main.table_info($table)')
        .map((r) => r['name'] as String).toList(growable: false);
    expect(columns, isNotEmpty, reason: table);
    String quoted(String column) =>
        '"${column.replaceAll('"', '""')}"';
    final projection = columns.expand((column) {
      final name = quoted(column);
      return ['typeof($name)', 'hex(CAST($name AS BLOB))'];
    }).join(',');
    final rows = db.select('SELECT $projection FROM main.$table ORDER BY $order');
    expect(rows.length, db.select('SELECT count(*) FROM main.$table').single.columnAt(0));
    result[table] = {
      'columns': columns,
      'rows': [
        for (final row in rows)
          [
            for (var index = 0; index < columns.length; index++)
              (
                row.columnAt(index * 2),
                row.columnAt(index * 2 + 1),
              ),
          ],
      ],
    };
    // This controlled fixture contains no REAL; a text cast is never given
    // credit as exact REAL evidence. The source's BLOB/TEXT values are hex,
    // INTEGER values have an exact decimal representation, and NULL has its
    // own storage class even when its hex is empty.
    for (final row in rows) {
      for (var index = 0; index < columns.length; index++) {
        expect(row.columnAt(index * 2), isIn(['null', 'integer', 'text', 'blob']),
            reason: '$table.${columns[index]}');
      }
    }
  }
  return result;
}

Map<String, Object> _cold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    expect(db.select('PRAGMA quick_check').single.columnAt(0), 'ok');
    return _raw(db);
  } finally {
    db.close();
  }
}

const _mediaBytes = [11, 32, 97, 255, 0];
const _profileB = ProfileId('sqlite-receipt-other');

final class _Fixture {
  _Fixture() : directory = io.Directory.systemTemp.createTempSync(
    'anki-sqlite-template-receipt-',
  ) {
    runtime = CollectionRuntime(
      locationForProfile: (profile) async => path(profile),
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (filename) => db = sqlite3.open(filename),
      ),
    );
    controller = CollectionCardBrowserController(runtime);
  }

  final io.Directory directory;
  late final CollectionRuntime runtime;
  late final CollectionCardBrowserController controller;
  late Database db;
  late Int64 typeId, noteId;
  late int cardId;
  late DateTime mediaMtime;
  bool retainFixture = false;
  bool _closedConfirmed = false;
  bool _closeFailed = false;
  final a = ProfileId.defaultId;
  String path(ProfileId profile) =>
      '${directory.path}/${profile.value}/collection.anki2';
  io.File media(ProfileId profile) => io.File(
    '${directory.path}/${profile.value}/collection.media/fixture.png',
  );
  CollectionSqliteStorage get storage => runtime.storage!;

  Future<void> open(ProfileId profile) async {
    if (_closeFailed || retainFixture) {
      throw StateError('A previous operation has not been confirmed');
    }
    _closedConfirmed = false;
    io.File(path(profile)).parent.createSync(recursive: true);
    await runtime.switchProfile(profile, () async {});
    await runtime.openOrCreate(
      profile,
      callbacks: (owner) =>
          appCollectionOpenCallbacks(owner, AppLocalizationsEn()),
    );
  }

  Future<void> seed() async {
    await open(a);
    final type = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((type) => type.name == 'Basic');
    typeId = type.id.value;
    final note = models.Note.newNote(type, randomU64: () => BigInt.one)
      ..setField(0, 'Original front<img src="fixture.png">')
      ..setField(1, 'Original back')
      ..prepareForUpdate(type, normalizeText: false);
    await storage.addNote(note);
    noteId = note.id;
    cardId = (await storage.addCard(
      models.Card.newCard(
        noteId: noteId,
        templateIdx: 0,
        deckId: Int64.ONE,
        due: 50,
      ),
    )).toInt();
    db.execute(
      'UPDATE cards SET type=2,queue=2,ivl=9,factor=2500,reps=3 WHERE id=?',
      [cardId],
    );
    db.execute(
      'INSERT INTO revlog VALUES (?,?, -1,3,9,4,2500,100,1)',
      [1000, cardId],
    );
    final file = media(a);
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(_mediaBytes);
    mediaMtime = file.lastModifiedSync();
    await runtime.flushPendingWrites();
  }

  Future<CardTemplateEditorDocument> load() =>
      controller.loadNotetypeTemplates(typeId);
  Future<void> save(CardTemplateEditorDocument draft) =>
      controller.saveNotetypeTemplates(draft);
  Map<String, Object> raw() => _raw(db);
  (int, int, bool) history() => (
    storage.collectionUndoLastStep,
    storage.collectionUndoGeneration,
    storage.canRedoCollectionOperation,
  );
  (List<int>?, DateTime?) mediaObservation(ProfileId profile) {
    final file = media(profile);
    if (!file.existsSync()) return (null, null);
    return (file.readAsBytesSync(), file.lastModifiedSync());
  }

  bool mediaUnchanged((List<int>?, DateTime?) observation) =>
      equals(_mediaBytes).matches(observation.$1, {}) &&
      observation.$2 == mediaMtime;

  void expectMediaObservation((List<int>?, DateTime?) observation) {
    expect(observation.$1, _mediaBytes);
    expect(observation.$2, mediaMtime);
  }

  void expectMedia(ProfileId profile) =>
      expectMediaObservation(mediaObservation(profile));

  Future<void> closeConfirmed() async {
    if (_closedConfirmed) return;
    if (_closeFailed || retainFixture) {
      throw StateError('Previous owner work is unresolved; retain fixture');
    }
    try {
      await runtime.close().timeout(const Duration(seconds: 12));
      if (runtime.storage != null || runtime.openProfileId != null) {
        throw StateError('Runtime closed without releasing the actual owner');
      }
      _closedConfirmed = true;
    } on Object {
      // Do not issue a second close when the first future is still pending or
      // its physical outcome was not confirmed.
      _closeFailed = true;
      retainFixture = true;
      rethrow;
    }
  }

  Future<void> cloneToB() async {
    final expected = raw();
    expectMedia(a);
    await runtime.flushPendingWrites();
    await closeConfirmed();
    final source = path(a);
    final destination = path(_profileB);
    expect(_cold(source), expected);
    final physical = sqlite3.open(source, mode: OpenMode.readWrite);
    try {
      registerUnicaseCollation(physical);
      physical.execute('PRAGMA busy_timeout=0');
      physical.execute('PRAGMA locking_mode=exclusive');
      expect(physical.select('PRAGMA journal_mode').single.columnAt(0), 'wal');
      physical.execute('BEGIN EXCLUSIVE');
      try {
        expect(_raw(physical), expected);
      } finally {
        physical.execute('ROLLBACK');
      }
      final checkpoint = physical.select('PRAGMA wal_checkpoint(TRUNCATE)').single;
      expect([
        checkpoint.columnAt(0), checkpoint.columnAt(1), checkpoint.columnAt(2),
      ], [0, 0, 0], reason: 'closed source WAL checkpoint must be complete');
      expect(physical.select('PRAGMA quick_check').single.columnAt(0), 'ok');
    } finally {
      physical.close();
    }
    final wal = io.File('$source-wal');
    expect(!wal.existsSync() || wal.lengthSync() == 0, isTrue,
        reason: 'actual source has no uncheckpointed WAL bytes');
    final journal = io.File('$source-journal');
    expect(!journal.existsSync() || journal.lengthSync() == 0, isTrue,
        reason: 'source has no hot rollback journal');
    expect(io.File(source).lengthSync(), greaterThan(0));
    final shm = io.File('$source-shm');
    debugPrint('SQLite receipt clone source: WAL present=${wal.existsSync()} '
        'length=${wal.existsSync() ? wal.lengthSync() : 0}; '
        'SHM present=${shm.existsSync()} length=${shm.existsSync() ? shm.lengthSync() : 0}');
    for (final suffix in ['', '-wal', '-shm', '-journal']) {
      expect(io.File('$destination$suffix').existsSync(), isFalse);
    }
    io.File(destination).parent.createSync(recursive: true);
    io.File(source).copySync(destination);
    expect(io.File(destination).readAsBytesSync(), io.File(source).readAsBytesSync());
    for (final suffix in ['-wal', '-shm', '-journal']) {
      expect(io.File('$destination$suffix').existsSync(), isFalse);
    }
    final bMedia = media(_profileB);
    bMedia.parent.createSync(recursive: true);
    expect(bMedia.existsSync(), isFalse);
    media(a).copySync(bMedia.path);
    bMedia.setLastModifiedSync(mediaMtime);
    expectMedia(a);
    expectMedia(_profileB);
    expect(_cold(source), expected);
    expect(_cold(destination), expected);
    await open(_profileB);
    expect(raw(), expected);
  }

  Future<void> dispose({(Object, StackTrace)? primary}) async {
    try {
      await closeConfirmed();
      directory.deleteSync(recursive: true);
    } on Object catch (error, stack) {
      debugPrint('SQLite template receipt fixture retained: ${error.runtimeType}');
      if (primary == null) Error.throwWithStackTrace(error, stack);
    }
  }

}

CardTemplateEditorDocument _format(
  CardTemplateEditorDocument document,
  String text,
) => document.copyWith(
  styling: '${document.styling}\n.receipt { color: blue; } /* $text */',
  templates: [
    document.templates.single.copyWith(
      question: '{{Front}}<p>$text</p>',
      answer: '{{FrontSide}}<hr>{{Back}}<div>$text</div>',
    ),
  ],
);

typedef _SaveObservation = (Object? error, StackTrace? stack);

Future<_SaveObservation> _observeOldSave(
  _Fixture fixture,
  CardTemplateEditorDocument draft,
) async {
  Object? failure;
  StackTrace? failureStack;
  final completion = Future<void>.sync(() => fixture.save(draft)).then<void>(
    (_) {},
    onError: (Object error, StackTrace stack) {
      failure = error;
      failureStack = stack;
    },
  );
  try {
    await completion.timeout(const Duration(seconds: 12));
  } on TimeoutException {
    fixture.retainFixture = true;
    rethrow;
  }
  return (failure, failureStack);
}

void _reportSave(
  String stage,
  _SaveObservation outcome,
  Map<String, Object> before,
  Map<String, Object> after,
  Map<String, Object> cold,
  (int, int, bool) beforeHistory,
  (int, int, bool) afterHistory,
  CardTemplateEditorDocument actual, {
  required List<bool> mediaUnchanged,
}) {
  List<String> changed(Map<String, Object> observed) => [
    for (final (table, _) in _tables)
      if (!equals(before[table]).matches(observed[table], {})) table,
  ];
  debugPrint('SQLite template receipt $stage: '
      'outcome=${outcome.$1?.runtimeType ?? 'returned success'}; '
      'liveChanged=${changed(after)} coldChanged=${changed(cold)}; '
      'historyBefore=$beforeHistory historyAfter=$afterHistory; '
      'mediaUnchanged=$mediaUnchanged; '
      'actual question=${actual.templates.single.question}');
}

void _expectOldSaveRejected(_SaveObservation outcome) {
  if (outcome.$1 case final error?) {
    if (error is! StateError) {
      Error.throwWithStackTrace(error, outcome.$2!);
    }
  }
  expect(outcome.$1, isA<StateError>());
}

void main() {
  setUp(() {
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
  });

  test('old ordinary template document cannot overwrite newer saved format', () async {
    final f = _Fixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final old = await f.load();
      final other = await f.load();
      final wanted = _format(other, 'independent saved B');
      await f.save(wanted);
      final fresh = await f.load();
      expect(fresh.styling, wanted.styling);
      expect(fresh.templates.single.question, wanted.templates.single.question);
      expect(fresh.templates.single.answer, wanted.templates.single.answer);
      final before = f.raw();
      final history = f.history();
      final observed = await _observeOldSave(f, _format(old, 'stale A'));
      final current = await f.load();
      final after = f.raw();
      final afterHistory = f.history();
      final mediaAfter = f.mediaObservation(f.a);
      await f.runtime.flushPendingWrites();
      await f.closeConfirmed();
      final cold = _cold(f.path(f.a));
      final mediaCold = f.mediaObservation(f.a);
      _reportSave('same-controller old A', observed, before, after, cold,
          history, afterHistory, current, mediaUnchanged: [
            f.mediaUnchanged(mediaAfter), f.mediaUnchanged(mediaCold),
          ]);
      _expectOldSaveRejected(observed);
      expect(after, before);
      expect(afterHistory, history);
      expect(current.styling, wanted.styling);
      expect(current.templates.single.question, wanted.templates.single.question);
      expect(current.templates.single.answer, wanted.templates.single.answer);
      expect(cold, before);
      f.expectMediaObservation(mediaAfter);
      f.expectMediaObservation(mediaCold);
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await f.dispose(primary: primary);
    }
  });

  test('fresh ordinary formats and add/move/remove retain the original card history', () async {
    final f = _Fixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final baseline = f.raw();
      final fresh = await f.load();
      await f.save(_format(fresh, 'valid fresh'));
      final formatDoc = await f.load();
      final afterFormat = f.raw();
      for (final table in ['notes', 'cards', 'revlog', 'graves', 'fields']) {
        expect(afterFormat[table], baseline[table], reason: table);
      }
      expect(formatDoc.templates.single.question, '{{Front}}<p>valid fresh</p>');
      final extra = const CardTemplateEditorTemplate(
        name: 'Receipt second',
        question: '{{Back}}',
        answer: '{{Front}}',
      );
      await f.save(formatDoc.copyWith(
        templates: [formatDoc.templates.single, extra],
      ));
      final afterAdd = f.raw();
      final added = await f.load();
      expect(added.templates.map((t) => t.name), [
        formatDoc.templates.single.name, extra.name,
      ]);
      final cards = f.db.select('SELECT id,ord FROM cards ORDER BY ord');
      expect(cards, hasLength(2));
      expect(cards.first['id'], f.cardId);
      final extraId = cards.last['id'];
      await f.save(added.copyWith(templates: added.templates.reversed.toList()));
      final moved = await f.load();
      final afterMove = f.raw();
      expect(f.db.select('SELECT id,ord FROM cards ORDER BY ord')
          .map((r) => r['id']), [extraId, f.cardId]);
      await f.save(moved.copyWith(templates: [moved.templates.last]));
      final afterDelete = f.raw();
      final deletion = await f.load();
      expect(deletion.templates.single.name, formatDoc.templates.single.name);
      expect(f.db.select('SELECT id,ord FROM cards').single['id'],
          f.cardId);
      expect(f.db.select('SELECT id,ord FROM cards').single['ord'], 0);
      for (final snapshot in [afterAdd, afterMove, afterDelete]) {
        expect(snapshot['notes'], baseline['notes']);
        expect(snapshot['revlog'], baseline['revlog']);
        expect(snapshot['fields'], baseline['fields']);
      }
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), afterMove);
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), afterAdd);
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), afterFormat);
      await f.storage.undoLastCollectionOperation();
      expect(f.raw(), baseline);
      for (final snapshot in [afterFormat, afterAdd, afterMove, afterDelete]) {
        await f.storage.redoLastCollectionOperation();
        expect(f.raw(), snapshot);
      }
      f.expectMedia(f.a);
      await f.runtime.flushPendingWrites();
      await f.closeConfirmed();
      expect(_cold(f.path(f.a)), afterDelete);
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await f.dispose(primary: primary);
    }
  });

  test('late ordinary save is refused on queued same-profile transition', () async {
    final f = _Fixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final doc = await f.load();
      final owner = f.storage;
      final before = f.raw();
      final history = f.history();
      final started = Completer<void>();
      final release = Completer<void>();
      (Object, StackTrace)? blockerFailure, switchFailure, heldFailure;
      final blocker = f.runtime.withCapturedSqliteCollection(f.a, owner, (_) async {
        started.complete();
        await release.future;
      }).then<void>((_) {}, onError: (Object error, StackTrace stack) {
        blockerFailure = (error, stack);
      });
      Future<void>? saveResult, switching;
      Object? saveFailure;
      try {
        await started.future.timeout(const Duration(seconds: 5));
        // Observe the actual completion immediately: an old implementation
        // can either return successfully or reject synchronously/asynchronously.
        saveResult = Future<void>.sync(
          () => f.save(_format(doc, 'queued stale')),
        ).then<void>((_) {}, onError: (Object error, StackTrace _) {
          saveFailure = error;
        });
        switching = Future<void>.sync(
          () => f.runtime.switchProfile(f.a, () async {}),
        ).then<void>((_) {}, onError: (Object error, StackTrace stack) {
          switchFailure = (error, stack);
        });
      } on Object catch (error, stack) {
        heldFailure = (error, stack);
        rethrow;
      } finally {
        if (!release.isCompleted) release.complete();
        try {
          await Future.wait<void>([
            blocker,
            if (switching != null) switching,
            if (saveResult != null) saveResult,
          ]).timeout(const Duration(seconds: 5));
          if (blockerFailure case final failure?) {
            Error.throwWithStackTrace(failure.$1, failure.$2);
          }
          if (switchFailure case final failure?) {
            Error.throwWithStackTrace(failure.$1, failure.$2);
          }
        } on Object catch (error, stack) {
          f.retainFixture = true;
          if (heldFailure == null) Error.throwWithStackTrace(error, stack);
          debugPrint('Held owner cleanup retained primary: ${error.runtimeType}');
        }
      }
      expect(f.runtime.storage, same(owner));
      expect(f.raw(), before, reason: 'actual old queued Save changed physical rows');
      expect(f.history(), history, reason: 'actual old queued Save changed history');
      expect(saveFailure, isA<StateError>(),
          reason: 'actual old queued Save completed instead of rejecting');
      f.expectMedia(f.a);
      final fresh = await f.load();
      final wanted = _format(fresh, 'fresh after same-profile transition');
      await f.save(wanted);
      expect((await f.load()).templates.single.question, wanted.templates.single.question);
      final committed = f.raw();
      expect(committed, isNot(before));
      for (final table in ['notes', 'cards', 'revlog', 'fields', 'graves']) {
        expect(committed[table], before[table], reason: table);
      }
      expect(f.history().$1, history.$1 + 1);
      await f.runtime.flushPendingWrites();
      await f.closeConfirmed();
      expect(_cold(f.path(f.a)), committed);
      f.expectMedia(f.a);
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await f.dispose(primary: primary);
    }
  });

  test('old owner draft cannot save through reused type ID in another profile', () async {
    final f = _Fixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final old = await f.load();
      final aBefore = f.raw();
      await f.cloneToB();
      expect(f.runtime.openProfileId, _profileB);
      final b = await f.load();
      expect(b.notetypeId, old.notetypeId);
      expect(f.raw(), aBefore);
      final bBefore = f.raw();
      final bHistory = f.history();
      final foreign = await _observeOldSave(f, _format(old, 'foreign old A'));
      final bActual = await f.load();
      final bAfter = f.raw();
      final bAfterHistory = f.history();
      final aCold = _cold(f.path(f.a));
      final aMediaAfter = f.mediaObservation(f.a);
      final bMediaAfter = f.mediaObservation(_profileB);
      await f.runtime.flushPendingWrites();
      await f.closeConfirmed();
      final bCold = _cold(f.path(_profileB));
      final aMediaCold = f.mediaObservation(f.a);
      final bMediaCold = f.mediaObservation(_profileB);
      _reportSave('foreign old A', foreign, bBefore, bAfter, bCold,
          bHistory, bAfterHistory, bActual, mediaUnchanged: [
            f.mediaUnchanged(aMediaAfter), f.mediaUnchanged(bMediaAfter),
            f.mediaUnchanged(aMediaCold), f.mediaUnchanged(bMediaCold),
          ]);
      debugPrint('SQLite template receipt foreign source A cold unchanged='
          '${equals(aBefore).matches(aCold, {})}');
      _expectOldSaveRejected(foreign);
      expect(bAfter, bBefore);
      expect(bAfterHistory, bHistory);
      expect(bActual.hasSameValues(b), isTrue);
      expect(bCold, bBefore);
      expect(aCold, aBefore);
      for (final observed in [aMediaAfter, bMediaAfter, aMediaCold, bMediaCold]) {
        f.expectMediaObservation(observed);
      }
      await f.open(_profileB);
      expect(f.raw(), bBefore);
      final bFresh = await f.load();
      final bFreshHistory = f.history();
      final bWanted = _format(bFresh, 'legitimate B after refusing A');
      await f.save(bWanted);
      expect((await f.load()).templates.single.question, bWanted.templates.single.question);
      final bCommitted = f.raw();
      expect(bCommitted, isNot(bBefore));
      expect(f.history().$1, bFreshHistory.$1 + 1);
      await f.runtime.flushPendingWrites();
      await f.closeConfirmed();
      expect(_cold(f.path(_profileB)), bCommitted);
      expect(_cold(f.path(f.a)), aBefore);
      await f.open(f.a);
      final aFresh = await f.load();
      final aHistory = f.history();
      final aba = await _observeOldSave(f, _format(old, 'ABA old A'));
      final aActual = await f.load();
      final aAfter = f.raw();
      final aAfterHistory = f.history();
      final bFinalCold = _cold(f.path(_profileB));
      final aMediaFinal = f.mediaObservation(f.a);
      final bMediaFinal = f.mediaObservation(_profileB);
      await f.runtime.flushPendingWrites();
      await f.closeConfirmed();
      final aFinalCold = _cold(f.path(f.a));
      final aMediaFinalCold = f.mediaObservation(f.a);
      final bMediaFinalCold = f.mediaObservation(_profileB);
      _reportSave('same-ID A-B-A old A', aba, aBefore, aAfter, aFinalCold,
          aHistory, aAfterHistory, aActual, mediaUnchanged: [
            f.mediaUnchanged(aMediaFinal), f.mediaUnchanged(bMediaFinal),
            f.mediaUnchanged(aMediaFinalCold), f.mediaUnchanged(bMediaFinalCold),
          ]);
      debugPrint('SQLite template receipt return A independent B cold unchanged='
          '${equals(bCommitted).matches(bFinalCold, {})}');
      _expectOldSaveRejected(aba);
      expect(aAfter, aBefore);
      expect(aAfterHistory, aHistory);
      expect(aActual.hasSameValues(aFresh), isTrue);
      expect(aFinalCold, aBefore);
      expect(bFinalCold, bCommitted);
      for (final observed in [aMediaFinal, bMediaFinal, aMediaFinalCold, bMediaFinalCold]) {
        f.expectMediaObservation(observed);
      }
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await f.dispose(primary: primary);
    }
  });

  testWidgets('stale ordinary save leaves actual dirty editor visible', (tester) async {
    final f = _Fixture();
    final fixture = _TemplateFixtureAsync(tester);
    (Object, StackTrace)? primary;
    // The test harness runs this teardown independently of fixture cleanup,
    // so a view reset cannot replace the primary database/test failure.
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(600, 820));
    const dirty = '{{Front}}<p>local dirty A</p>';
    final edit = find.byKey(const Key('card-template-editor-text'));
    try {
      await fixture.action('seed actual SQLite owner', f.seed);
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: CardTemplateEditorScreen(port: f.controller, notetypeId: f.typeId),
      ));
      await fixture.until('actual editor field ready', () => edit.evaluate().length == 1);
      await tester.ensureVisible(edit);
      await tester.enterText(edit, dirty);
      await tester.pump();
      final saved = await fixture.real('independent template load', f.load);
      final wanted = _format(saved, 'independent B');
      await fixture.action('independent ordinary save', () => f.save(wanted));
      final current = await fixture.real('independent readback', f.load);
      expect(current.templates.single.question, wanted.templates.single.question);
      final before = f.raw();
      final history = f.history();
      final save = find.byKey(const Key('card-template-save'));
      await fixture.until('dirty Save actually enabled', () =>
          save.evaluate().length == 1 &&
          tester.widget<TextButton>(save).onPressed != null);
      await fixture.tap('single actual old Save', save);
      final error = find.byKey(const Key('card-template-save-error'));
      final savedMessage = find.byKey(const Key('card-template-saved-message'));
      await fixture.until('actual terminal stale Save response', () =>
          error.evaluate().length == 1 || savedMessage.evaluate().length == 1);
      final actualError = error.evaluate().length;
      final actualSaved = savedMessage.evaluate().length;
      final actualDraft = edit.evaluate().length == 1
          ? tester.widget<TextField>(edit).controller!.text
          : null;
      final actualType = await fixture.real('read actual stale Save source', f.load);
      final actualRaw = f.raw();
      final actualHistory = f.history();
      final actualMedia = f.mediaObservation(f.a);
      debugPrint('SQLite template receipt stale dirty UI: '
          'error=$actualError saved=$actualSaved draft=$actualDraft; '
          'actual question=${actualType.templates.single.question}; '
          'historyBefore=$history historyAfter=$actualHistory; '
          'mediaUnchanged=${f.mediaUnchanged(actualMedia)}; '
          'changed tables=${[
            for (final (table, _) in _tables)
              if (!equals(before[table]).matches(actualRaw[table], {})) table,
          ]}');
      expect(actualError, 1);
      expect(actualSaved, 0);
      expect(actualDraft, dirty);
      expect(actualRaw, before);
      expect(actualHistory, history);
      expect(actualType.templates.single.question, wanted.templates.single.question);
      f.expectMediaObservation(actualMedia);
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      try {
        await tester.pumpWidget(const SizedBox.shrink());
        if (!fixture.uncertain) {
          await fixture.action('close disposable fixture', () => f.dispose(primary: primary));
        } else {
          debugPrint('SQLite template receipt fixture retained: unresolved operation');
        }
      } on Object catch (error, stack) {
        if (primary == null) Error.throwWithStackTrace(error, stack);
        debugPrint('Widget cleanup retained primary: ${error.runtimeType}');
      }
    }
  });

  test('stock restore retains its separately scoped ordinary save behavior', () async {
    final f = _Fixture();
    (Object, StackTrace)? primary;
    try {
      await f.seed();
      final original = await f.load();
      final baseline = f.raw();
      expect(original.canRestoreStock, isTrue);
      await f.save(_format(original, 'customized before stock restore'));
      expect((await f.load()).templates.single.question,
          '{{Front}}<p>customized before stock restore</p>');
      await f.controller.restoreNotetypeToStock(f.typeId);
      final restored = await f.load();
      expect(restored.styling, original.styling);
      expect(restored.templates, original.templates);
      for (final table in ['notes', 'cards', 'revlog', 'fields']) {
        expect(f.raw()[table], baseline[table], reason: table);
      }
      f.expectMedia(f.a);
      final finalRaw = f.raw();
      await f.runtime.flushPendingWrites();
      await f.closeConfirmed();
      expect(_cold(f.path(f.a)), finalRaw);
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      await f.dispose(primary: primary);
    }
  });

  testWidgets('ordinary Save queued behind real owner lease cannot survive route push/pop', (tester) async {
    final f = _Fixture();
    final fixture = _TemplateFixtureAsync(tester);
    final navigator = GlobalKey<NavigatorState>();
    final entered = Completer<void>();
    final release = Completer<void>();
    Future<void>? blocker;
    Future<void>? overlay;
    (Object, StackTrace)? blockerFailure, primary;
    var blockerDone = false;
    // The test harness runs this teardown independently of fixture cleanup,
    // so a view reset cannot replace the primary database/test failure.
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(600, 820));
    final edit = find.byKey(const Key('card-template-editor-text'));
    final save = find.byKey(const Key('card-template-save'));
    final error = find.byKey(const Key('card-template-save-error'));
    final saved = find.byKey(const Key('card-template-saved-message'));
    final spinner = find.descendant(
      of: save, matching: find.byType(CircularProgressIndicator),
    );
    const oldDirty = '{{Front}}<p>queued old route</p>';
    const newDirty = '{{Front}}<p>fresh current route</p>';
    Widget app() => MaterialApp(
      navigatorKey: navigator,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: CardTemplateEditorScreen(port: f.controller, notetypeId: f.typeId),
    );
    Future<void> editAndEnable(String value) async {
      await fixture.until('actual editor ready', () => edit.evaluate().length == 1);
      await tester.ensureVisible(edit);
      await tester.enterText(edit, value);
      await tester.pump();
      await fixture.until('actual ordinary Save enabled', () =>
          save.evaluate().length == 1 &&
          tester.widget<TextButton>(save).onPressed != null);
    }
    try {
      await fixture.action('seed actual SQLite for route cancellation', f.seed);
      await tester.pumpWidget(app());
      await editAndEnable(oldDirty);
      final before = f.raw();
      final history = f.history();
      final admitted = await tester.runAsync(() async {
        blocker = f.runtime.withCapturedSqliteCollection(f.a, f.storage, (_) async {
          entered.complete();
          await release.future;
        }).then<void>((_) {
          blockerDone = true;
        }, onError: (Object error, StackTrace stack) {
          blockerFailure = (error, stack);
          blockerDone = true;
        });
        await entered.future.timeout(const Duration(seconds: 5));
        return true;
      });
      expect(admitted, isTrue);
      await fixture.tap('single actual Save before cover', save);
      await fixture.until('actual original Save response or queued spinner', () =>
          spinner.evaluate().length == 1 ||
          saved.evaluate().length == 1 ||
          error.evaluate().length == 1);
      final preCoverRaw = f.raw();
      final preCoverHistory = f.history();
      final preCoverSaved = saved.evaluate().length == 1;
      final preCoverError = error.evaluate().length == 1;
      final preCoverBusy = spinner.evaluate().length == 1;
      debugPrint('SQLite template receipt before cover: '
          'busy=$preCoverBusy saved=$preCoverSaved error=$preCoverError '
          'undoStep=${preCoverHistory.$1}');
      overlay = navigator.currentState!.push<void>(
        MaterialPageRoute<void>(builder: (_) => const Scaffold(
          body: Center(child: Text('covering route')),
        )),
      ).then((_) {});
      await fixture.until('actual covering route', () =>
          find.text('covering route').hitTestable().evaluate().length == 1);
      navigator.currentState!.pop();
      await fixture.until('same old editor returned', () =>
          edit.hitTestable().evaluate().length == 1);
      release.complete();
      await fixture.action('join real held owner lease', () => blocker!);
      expect(blockerDone, isTrue);
      if (blockerFailure case final failure?) {
        Error.throwWithStackTrace(failure.$1, failure.$2);
      }
      await overlay.timeout(const Duration(seconds: 5));
      // Even if the old unbound path completed before we could observe a
      // spinner, the push/pop was genuine and the preliminary physical
      // snapshot/receipt reveals that exact early write as the first failure.
      expect(preCoverRaw, before, reason: 'Save wrote before real owner lease release');
      expect(preCoverHistory, history, reason: 'Save advanced history before lease release');
      expect(preCoverBusy, isTrue, reason: 'a queued mutation must still be pending');
      expect(preCoverSaved, isFalse);
      expect(preCoverError, isFalse);
      await fixture.until('stale route save refused', () =>
          error.evaluate().length == 1);
      expect(f.raw(), before);
      expect(f.history(), history);
      expect(tester.widget<TextField>(edit).controller!.text, oldDirty);
      expect(saved, findsNothing);
      f.expectMedia(f.a);

      // Reopening is an explicit new user action with a fresh owner-bound
      // document, not a replay of the obsolete queued mutation.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(app());
      await editAndEnable(newDirty);
      await fixture.tap('single actual fresh Save after route return', save);
      await fixture.until('fresh ordinary Save confirmed', () =>
          saved.evaluate().length == 1);
      expect(error, findsNothing);
      expect(tester.widget<TextField>(edit).controller!.text, newDirty);
      final fresh = await fixture.real('read back fresh owner document', f.load);
      expect(fresh.templates.single.question, newDirty);
      final committed = f.raw();
      expect(committed, isNot(before));
      for (final table in ['notes', 'cards', 'revlog', 'decks', 'fields', 'graves']) {
        expect(committed[table], before[table], reason: table);
      }
      expect(f.history().$1, history.$1 + 1);
      f.expectMedia(f.a);
      await tester.pumpWidget(const SizedBox.shrink());
      await fixture.action('close fresh committed real owner', f.closeConfirmed);
      expect(_cold(f.path(f.a)), committed);
      f.expectMedia(f.a);
    } on Object catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      if (!release.isCompleted) release.complete();
      try {
        if (blocker != null && !blockerDone) {
          await fixture.action('release held owner lease', () => blocker!);
        }
        if (blockerFailure case final failure?) {
          Error.throwWithStackTrace(failure.$1, failure.$2);
        }
        await tester.pumpWidget(const SizedBox.shrink());
        if (!fixture.uncertain && (blocker == null || blockerDone)) {
          await fixture.action('close disposable route fixture', () => f.dispose(primary: primary));
        } else {
          debugPrint('SQLite template receipt fixture retained: unresolved operation');
        }
      } on Object catch (error, stack) {
        if (primary == null) Error.throwWithStackTrace(error, stack);
        debugPrint('Route cleanup retained primary: ${error.runtimeType}');
      }
    }
  });
}
