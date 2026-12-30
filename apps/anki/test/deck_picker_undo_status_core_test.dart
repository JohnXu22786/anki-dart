/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart' show BackendInit;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/search.pb.dart' as search;
import 'package:anki_dart/profile_onboarding.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';

const _a = ProfileId('undo-owner-A');
const _b = ProfileId('undo-owner-B');
const _status = (
  CoreCollectionServices.backendCollectionServiceId,
  CoreCollectionServices.backendCollectionGetUndoStatusMethodId,
);

final class _Trace implements CoreBackendTransport {
  _Trace(this.actual);
  final CoreBackendTransport actual;
  final calls = <(int, int)>[];
  bool failStatus = false;
  int completedStatus = 0;
  Completer<void>? responseEntered;
  Completer<void>? releaseResponse;
  Completer<void>? activeRelease;

  @override
  Future<Uint8List> runServiceMethod(
    int s,
    int m,
    Uint8List bytes, {
    bool allowConcurrent = false,
  }) async {
    calls.add((s, m));
    final result = await actual.runServiceMethod(
      s,
      m,
      bytes,
      allowConcurrent: allowConcurrent,
    );
    if ((s, m) == _status) {
      completedStatus++;
      if (failStatus) throw StateError('injected status response loss');
      final entered = responseEntered;
      final release = releaseResponse;
      if (entered != null && release != null) {
        responseEntered = null;
        releaseResponse = null;
        activeRelease = release;
        entered.complete();
        try {
          await release.future;
        } finally {
          activeRelease = null;
        }
      }
    }
    return result;
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List bytes) => actual.runDbCommand(bytes);
  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => actual.openCollection(
    collectionPath: collectionPath,
    mediaFolderPath: mediaFolderPath,
    mediaDbPath: mediaDbPath,
  );
  @override
  Future<void> closeCollection() => actual.closeCollection();
  @override
  Future<void> close() => actual.close();
}

/// Supplementary deterministic wire response, not a Native Core pass.
final class _Wire implements CoreBackendTransport {
  collection.UndoStatus status = collection.UndoStatus();

  @override
  Future<Uint8List> runServiceMethod(
    int s,
    int m,
    Uint8List bytes, {
    bool allowConcurrent = false,
  }) async {
    if ((s, m) == _status) return status.writeToBuffer();
    if (s == CoreCollectionServices.backendDecksServiceId &&
        m == CoreCollectionServices.backendDeckTreeMethodId) {
      return decks.DeckTreeNode(
        children: [decks.DeckTreeNode(deckId: Int64.ONE, name: 'Default')],
      ).writeToBuffer();
    }
    if (s == CoreCollectionServices.backendDecksServiceId &&
        m == CoreCollectionServices.backendDeckGetCurrentMethodId) {
      return decks.Deck(id: Int64.ONE, name: 'Default').writeToBuffer();
    }
    if (s == CoreCollectionServices.backendSearchServiceId && m == 1) {
      return search.SearchResponse().writeToBuffer();
    }
    throw StateError('Unexpected wire RPC $s:$m');
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List bytes) =>
      throw UnsupportedError('Not a Native database');
  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {}
  @override
  Future<void> closeCollection() async {}
  @override
  Future<void> close() async {}
}

final class _Fixture {
  _Fixture(this.root, {required this.native});
  final Directory root;
  final bool native;
  late _Trace trace;
  late _Wire wire;
  Completer<void>? pathEntered;
  Completer<void>? pathRelease;
  Completer<void>? activePathRelease;
  int pathSkip = 0;
  String location(ProfileId profile) =>
      '${root.path}/${profile.value}/collection.anki2';
  File media(ProfileId profile) =>
      File('${root.path}/${profile.value}/media/control.png');

  late final runtime = CollectionRuntime(
    coreOwnsCollection: true,
    locationForProfile: (id) async {
      final entered = pathEntered;
      final release = pathRelease;
      if (entered != null && release != null && pathSkip > 0) {
        pathSkip--;
      } else if (entered != null && release != null) {
        pathEntered = null;
        pathRelease = null;
        activePathRelease = release;
        entered.complete();
        try {
          await release.future;
        } finally {
          activePathRelease = null;
        }
      }
      return location(id);
    },
    createCoreBackend: (_) async => trace = _Trace(
      native
          ? await NativeCoreBackendTransport.open(
              initRequest: BackendInit().writeToBuffer(),
            )
          : (wire = _Wire()),
    ),
    openCoreCollectionForProfile: (_, backend, path) async {
      final dir = File(path).parent;
      if (native) await Directory('${dir.path}/media').create(recursive: true);
      await backend.openCollection(
        collectionPath: path,
        mediaFolderPath: '${dir.path}/media',
        mediaDbPath: '${dir.path}/media.db',
      );
    },
  );
  late final repo = CollectionDeckPickerRepository(runtime);
  CoreCollectionServices get core =>
      CoreCollectionServices(runtime.runCoreServiceMethod);
  ProfileId? _persistedSelection;
  Future<void> open(ProfileId profile) async {
    // The runtime retains the selected profile when its collection closes.
    // Select a different owner through the actual lifecycle boundary; a
    // same-profile close/reopen intentionally uses openCore directly.
    if (_persistedSelection != profile) {
      await runtime.switchProfile(profile, () async {
        _persistedSelection = profile;
      });
    }
    await runtime.openCore(profile);
    // This fixture can complete inside a callback while the widget test
    // pumps the active popup; keep all checks synchronous/unguarded.
    expectSync(runtime.openProfileId, profile);
    expectSync(runtime.coreBackend, same(trace));
    expectSync(
      await runtime.currentCoreCollectionLocation(),
      location(profile),
    );
  }

  DeckPickerUndoHistoryLease capture(ProfileId profile) =>
      repo.captureUndoHistoryView(profile.value)!;
}

const _tables = [
  ('notes', 'id'),
  ('cards', 'id'),
  ('revlog', 'id'),
  ('graves', 'oid,type,usn'),
  ('notetypes', 'id'),
  ('fields', 'ntid,ord'),
  ('templates', 'ntid,ord'),
  ('decks', 'id'),
  ('deck_config', 'id'),
  ('config', 'key'),
  ('tags', 'tag COLLATE BINARY'),
  ('col', 'id'),
];

Map<String, Object> _cold(String path) {
  final db = sqlite3.open(path, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    return {
      for (final (table, order) in _tables)
        table: [
          for (final row in db.select('SELECT * FROM $table ORDER BY $order'))
            row.values.toList(),
        ],
    };
  } finally {
    db.close();
  }
}

Future<Map<String, Object>> _live(CollectionRuntime runtime) =>
    runtime.withCoreCollection((backend, _) async {
      final result = <String, Object>{};
      for (final (table, order) in _tables) {
        final bytes = await backend.runDbCommand(
          Uint8List.fromList(
            utf8.encode(
              jsonEncode({
                'kind': 'query',
                'sql': 'SELECT * FROM $table ORDER BY $order',
                'args': <Object>[],
                'first_row_only': false,
              }),
            ),
          ),
        );
        result[table] = jsonDecode(utf8.decode(bytes)) as List;
      }
      return result;
    });

void _expectStatus(
  DeckPickerUndoHistorySnapshot? actual,
  collection.UndoStatus expected,
) {
  expect(actual, isNotNull);
  expect(actual!.canUndo, expected.undo.isNotEmpty);
  expect(actual.canRedo, expected.redo.isNotEmpty);
  expect(actual.undoLabel, expected.undo.isEmpty ? null : expected.undo);
  expect(actual.redoLabel, expected.redo.isEmpty ? null : expected.redo);
  expect(actual.generation, expected.lastStep);
  expect(actual.labelsAlreadyLocalized, isTrue);
}

Future<void> _readOnlyHead(_Fixture f, ProfileId profile) async {
  final expected = await f.core.getUndoStatus();
  final before = await _live(f.runtime);
  final marker = f.media(profile);
  final bytes = marker.readAsBytesSync();
  final mtime = marker.lastModifiedSync();
  final lease = f.capture(profile);
  f.trace.calls.clear();
  _expectStatus(await lease.read(() => true), expected);
  expect(f.trace.calls, [_status]);
  expect(await _live(f.runtime), before);
  expect(marker.readAsBytesSync(), bytes);
  expect(marker.lastModifiedSync(), mtime);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('A20-11 Native Core actual empty, undo/redo heads and refusal are read-only', () async {
    final root = Directory.systemTemp.createTempSync('anki-undo-native-');
    final f = _Fixture(root, native: true);
    try {
      await f.open(_b);
      f.media(_b).writeAsBytesSync([7, 8, 9], flush: true);
      await f.repo.createDeck('Independent B');
      await _readOnlyHead(f, _b);
      await f.runtime.close();
      final beforeB = _cold(f.location(_b));
      final bTime = f.media(_b).lastModifiedSync();

      await f.open(_a);
      f.media(_a).writeAsBytesSync([1, 2, 3], flush: true);
      final empty = await f.core.getUndoStatus();
      expect(empty.undo, isEmpty);
      expect(empty.redo, isEmpty);
      await _readOnlyHead(f, _a);

      await f.repo.createDeck('Actual A');
      final deck = (await f.repo.loadDecks()).singleWhere(
        (deck) => deck.name == 'Actual A',
      );
      await f.repo.renameDeck(deck, 'Actual A renamed');
      Future<String> currentDeckName() async => (await f.repo.loadDecks())
          .singleWhere((entry) => entry.exactId == deck.exactId)
          .name;
      expect(await currentDeckName(), 'Actual A renamed');
      expect((await f.core.getUndoStatus()).undo, isNotEmpty);
      await _readOnlyHead(f, _a);

      // Existing contextual operation methods in an isolated same-owner
      // fixture. The maintenance display never calls either method.
      await f.repo.undoLastCollectionOperation();
      expect(await currentDeckName(), 'Actual A');
      expect((await f.core.getUndoStatus()).redo, isNotEmpty);
      await _readOnlyHead(f, _a);
      await f.repo.redoLastCollectionOperation();
      expect(await currentDeckName(), 'Actual A renamed');
      expect((await f.core.getUndoStatus()).undo, isNotEmpty);
      await _readOnlyHead(f, _a);

      final before = await _live(f.runtime);
      f.trace.calls.clear();
      f.trace.failStatus = true;
      expect(await f.capture(_a).read(() => true), isNull);
      expect(f.trace.calls, [_status]);
      f.trace.failStatus = false;
      await _readOnlyHead(f, _a);
      expect(await _live(f.runtime), before);

      await f.runtime.close();
      final beforeA = _cold(f.location(_a));
      final aTime = f.media(_a).lastModifiedSync();
      // Fresh physical reopen clears the session history; the actual
      // successful empty response is distinct from the failed RPC above.
      await f.open(_a);
      expect((await f.core.getUndoStatus()).undo, isEmpty);
      expect((await f.core.getUndoStatus()).redo, isEmpty);
      await _readOnlyHead(f, _a);
      await f.runtime.close();
      expect(_cold(f.location(_a)), beforeA);
      expect(_cold(f.location(_b)), beforeB);
      expect(f.media(_a).readAsBytesSync(), [1, 2, 3]);
      expect(f.media(_a).lastModifiedSync(), aTime);
      expect(f.media(_b).readAsBytesSync(), [7, 8, 9]);
      expect(f.media(_b).lastModifiedSync(), bTime);
    } finally {
      await f.runtime.close();
      root.deleteSync(recursive: true);
    }
  });

  for (final native in [false, true]) {
    test(
      'A20-11 ${native ? 'Native Core' : 'wire'} queued, path and held responses expire',
      () async {
        final f = _Fixture(
          Directory.systemTemp.createTempSync('anki-undo-owner-'),
          native: native,
        );
        final queueRelease = Completer<void>();
        try {
          await f.open(_a);
          if (native) {
            f.media(_a).writeAsBytesSync([1], flush: true);
            await f.repo.createDeck('A operation');
          } else {
            f.wire.status = collection.UndoStatus(undo: 'A operation');
          }
          final owner = f.trace;
          final old = f.capture(_a);
          // Expire while the first actual path resolver is held: no dispatch.
          final pathEntered = Completer<void>(),
              pathRelease = Completer<void>();
          f.pathEntered = pathEntered;
          f.pathRelease = pathRelease;
          owner.calls.clear();
          final resolving = old.read(() => true);
          await pathEntered.future;
          await f.runtime.withCoreAdvisoryTransition(() async {});
          pathRelease.complete();
          expect(await resolving, isNull);
          expect(owner.calls, isEmpty);
          expect(old.isCurrent(), isFalse);

          // The second resolver runs inside withCoreCollection, after
          // queue admission. Hold that actual path await, invalidate the
          // same handle epoch, then prove no RPC crosses the callback.
          final callbackLease = f.capture(_a);
          final callbackPath = Completer<void>();
          final callbackRelease = Completer<void>();
          f.pathSkip = 1;
          f.pathEntered = callbackPath;
          f.pathRelease = callbackRelease;
          final callbackRead = callbackLease.read(() => true);
          await callbackPath.future;
          await f.runtime.withCoreAdvisoryTransition(() async {});
          callbackRelease.complete();
          expect(await callbackRead, isNull);
          expect(owner.calls, isEmpty);

          // Hold a real exclusive lease. Wait for the initial path capture,
          // then invalidate the queued observation before it reaches Core.
          final queueEntered = Completer<void>();
          final held = f.runtime.withCoreCollection((_, _) async {
            queueEntered.complete();
            await queueRelease.future;
          }, exclusive: true);
          await queueEntered.future;
          final queuedOwner = f.capture(_a);
          final capturedPath = Completer<void>(),
              releasePath = Completer<void>();
          f.pathEntered = capturedPath;
          f.pathRelease = releasePath;
          final queued = queuedOwner.read(() => true);
          await capturedPath.future;
          releasePath.complete();
          await Future<void>.delayed(Duration.zero);
          final change = f.runtime.close().then((_) => f.open(_b));
          queueRelease.complete();
          expect(await queued, isNull);
          await held;
          await change;
          expect(owner.calls.where((call) => call == _status), isEmpty);
          expect(f.trace.calls.where((call) => call == _status), isEmpty);
          expect(queuedOwner.isCurrent(), isFalse);
          final closedA = native ? _cold(f.location(_a)) : null;
          final aTime = native ? f.media(_a).lastModifiedSync() : null;

          if (native) {
            f.media(_b).writeAsBytesSync([2], flush: true);
            await f.repo.createDeck('B operation');
          } else {
            f.wire.status = collection.UndoStatus(undo: 'B operation');
          }
          final bOwner = f.trace;
          final bLease = f.capture(_b);
          final entered = Completer<void>(), release = Completer<void>();
          bOwner.responseEntered = entered;
          bOwner.releaseResponse = release;
          bOwner.calls.clear();
          final response = bLease.read(() => true);
          await entered.future;
          final reopen = f.runtime.close().then((_) => f.open(_b));
          release.complete();
          expect(await response, isNull);
          await reopen;
          expect(bOwner.calls.where((call) => call == _status), [_status]);
          expect(f.trace.calls.where((call) => call == _status), isEmpty);
          expect(bLease.isCurrent(), isFalse);
          expect(await bLease.read(() => true), isNull);

          await f.runtime.close();
          final closedB = native ? _cold(f.location(_b)) : null;
          final bTime = native ? f.media(_b).lastModifiedSync() : null;
          await f.open(_a);
          expect(old.isCurrent(), isFalse);
          expect(await old.read(() => true), isNull);
          final fresh = f.capture(_a);
          expect(fresh.isCurrent(), isTrue);
          f.trace.calls.clear();
          expect(await fresh.read(() => false), isNull);
          expect(f.trace.calls, isEmpty);
          expect(await fresh.read(() => true), isNotNull);
          expect(f.trace.calls, [_status]);
          await f.runtime.close();
          if (native) {
            expect(_cold(f.location(_a)), closedA);
            expect(_cold(f.location(_b)), closedB);
            expect(f.media(_a).readAsBytesSync(), [1]);
            expect(f.media(_a).lastModifiedSync(), aTime);
            expect(f.media(_b).readAsBytesSync(), [2]);
            expect(f.media(_b).lastModifiedSync(), bTime);
          }
        } finally {
          // Release any held fixture response if the earlier assertion failed.
          if (!queueRelease.isCompleted) queueRelease.complete();
          for (final gate in [
            f.trace.releaseResponse,
            f.trace.activeRelease,
            f.pathRelease,
            f.activePathRelease,
          ]) {
            if (gate != null && !gate.isCompleted) gate.complete();
          }
          await f.runtime.close();
          f.root.deleteSync(recursive: true);
        }
      },
    );
  }

  testWidgets(
    'A20-11 Native Core actual maintenance popup shows verbatim current heads',
    (tester) async {
      final f = _Fixture(
        Directory.systemTemp.createTempSync('anki-undo-native-menu-'),
        native: true,
      );
      final previousPrefs = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final semantics = tester.ensureSemantics();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1100, 800);
      var unresolvedNative = false;
      Future<T> io<T extends Object>(Future<T> Function() action) async {
        // Only initial setup/independent real turns: no widget-zone queue
        // operation is awaited wholesale inside runAsync.
        final value = await tester.runAsync(
          () => action().timeout(const Duration(seconds: 15)),
        );
        if (value == null) {
          unresolvedNative = true;
          throw tester.takeException() ??
              StateError('Native fixture operation incomplete');
        }
        return value;
      }

      Future<void> wait(String stage, bool Function() ready) async {
        for (var i = 0; i < 150; i++) {
          await tester.pump(const Duration(milliseconds: 24));
          final error = tester.takeException();
          if (error != null) throw error;
          if (ready()) return;
          await io(() async {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            return true;
          });
        }
        fail('Native popup did not reach $stage');
      }

      Future<T> pumped<T extends Object>(
        String stage,
        Future<T> Function() action,
      ) async {
        var done = false;
        T? result;
        Object? error;
        StackTrace? stack;
        // Start the actual operation in the same zone as the mounted
        // app's Core queue. Attach completion/error immediately; alternate
        // real short yields with rendered frames until it actually finishes.
        final completion = Future<T>.sync(action).then<void>(
          (value) {
            result = value;
            done = true;
          },
          onError: (Object failure, StackTrace trace) {
            error = failure;
            stack = trace;
            done = true;
          },
        );
        final deadline = Stopwatch()..start();
        while (!done && deadline.elapsed < const Duration(seconds: 15)) {
          await tester.pump(const Duration(milliseconds: 24));
          if (done) break;
          await io(() async {
            await Future<void>.delayed(const Duration(milliseconds: 10));
            return true;
          });
        }
        if (!done) {
          unresolvedNative = true;
          fail('Native popup real deadline: $stage; calls=${f.trace.calls}');
        }
        await completion;
        if (error != null) Error.throwWithStackTrace(error!, stack!);
        final value = result;
        if (value == null) {
          throw StateError('Missing Native receipt for $stage');
        }
        debugPrint('A20-11 Native popup: $stage done');
        return value;
      }

      final menu = find.byKey(const ValueKey('deck-picker-maintenance-menu'));
      final undo = find.byKey(const ValueKey('deck-picker-undo-history-head'));
      final redo = find.byKey(const ValueKey('deck-picker-redo-history-head'));
      final state = find.byKey(
        const ValueKey('deck-picker-undo-history-state'),
      );
      void expectHead(Finder finder, String label) {
        expect(finder, findsOneWidget);
        final properties = tester.widget<Semantics>(finder).properties;
        expect(properties.value, label);
        expect(properties.button, isNot(true));
        expect(properties.onTap, isNull);
      }

      Object? originalError;
      try {
        final expected = await io(() async {
          await f.open(_a);
          f.media(_a).writeAsBytesSync([4, 2], flush: true);
          await f.repo.createDeck('Native menu A');
          final deck = (await f.repo.loadDecks()).singleWhere(
            (deck) => deck.name == 'Native menu A',
          );
          await f.repo.renameDeck(deck, 'Native menu renamed');
          await f.repo.undoLastCollectionOperation();
          return f.core.getUndoStatus();
        });
        expect(expected.undo, isNotEmpty);
        expect(expected.redo, isNotEmpty);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: DeckPickerScreen(repository: f.repo, profileId: _a.value),
          ),
        );
        await wait(
          'actual deck load',
          () => find.text('Native menu A').evaluate().length == 1,
        );
        final before = await pumped(
          'actual live physical baseline before popup',
          () => _live(f.runtime),
        );
        final marker = f.media(_a);
        final time = marker.lastModifiedSync();
        f.trace.calls.clear();
        await tester.tap(menu.hitTestable());
        await wait(
          'actual positive heads',
          () => undo.evaluate().length == 1 && redo.evaluate().length == 1,
        );
        expectHead(undo, expected.undo);
        expectHead(redo, expected.redo);
        expect(f.trace.calls, [_status]);
        expect(
          await pumped(
            'actual positive snapshot preserved',
            () => _live(f.runtime),
          ),
          before,
        );
        expect(marker.readAsBytesSync(), [4, 2]);
        expect(marker.lastModifiedSync(), time);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        f.trace.calls.clear();
        final completed = f.trace.completedStatus;
        f.trace.failStatus = true;
        await tester.tap(menu.hitTestable());
        await wait(
          'real status response loss',
          () =>
              f.trace.completedStatus == completed + 1 &&
              state.evaluate().length == 1 &&
              tester.widget<Semantics>(state).properties.label ==
                  'Undo history unavailable',
        );
        expect(undo, findsNothing);
        expect(redo, findsNothing);
        expect(f.trace.calls, [_status]);
        expect(
          await pumped(
            'actual failed-read snapshot preserved',
            () => _live(f.runtime),
          ),
          before,
        );
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        f.trace.failStatus = false;

        // A genuine same-profile lifecycle transition with no popup must
        // not trigger a hidden deck reload or contextual status RPC. The
        // subsequent user-open captures this new actual owner, only a
        // single GetUndoStatus, without using a stale visible deck receipt.
        final contextualLabel = f.repo.collectionUndoLabel;
        final contextualGeneration = f.repo.collectionUndoGeneration;
        final epoch = f.runtime.coreAdvisoryEpoch;
        f.trace.calls.clear();
        await pumped('same-owner lifecycle without popup', () async {
          await f.runtime.switchProfile(_a, () async {});
          return true;
        });
        expect(identical(f.runtime.coreAdvisoryEpoch, epoch), isFalse);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 24));
        expect(f.trace.calls, isEmpty);
        expect(f.repo.collectionUndoLabel, contextualLabel);
        expect(f.repo.collectionUndoGeneration, contextualGeneration);

        await tester.tap(menu.hitTestable());
        await wait(
          'actual fresh post-lifecycle heads',
          () => undo.evaluate().length == 1 && redo.evaluate().length == 1,
        );
        expectHead(undo, expected.undo);
        expectHead(redo, expected.redo);
        expect(f.trace.calls, [_status]);
        expect(f.repo.collectionUndoLabel, contextualLabel);
        expect(f.repo.collectionUndoGeneration, contextualGeneration);
        expect(
          await pumped(
            'post-lifecycle actual raw rows',
            () => _live(f.runtime),
          ),
          before,
        );
        expect(marker.readAsBytesSync(), [4, 2]);
        expect(marker.lastModifiedSync(), time);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      } on Object catch (error) {
        originalError = error;
        rethrow;
      } finally {
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          if (!unresolvedNative) {
            await pumped('actual native fixture closed', () async {
              await f.runtime.close();
              return true;
            });
            f.root.deleteSync(recursive: true);
          } else {
            debugPrint(
              'A20-11 Native popup: retained unfinished disposable fixture',
            );
          }
        } on Object catch (cleanupError) {
          debugPrint('A20-11 Native popup cleanup failure: $cleanupError');
          if (originalError == null) rethrow;
        } finally {
          semantics.dispose();
          SharedPreferencesAsyncPlatform.instance = previousPrefs;
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        }
      }
    },
  );

  testWidgets(
    'A20-11 wire actual full and compact popups distinguish loading, empty and unavailable without actions',
    (tester) async {
      final f = _Fixture(
        Directory.systemTemp.createTempSync('anki-undo-menu-'),
        native: false,
      );
      final previousPrefs = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final semantics = tester.ensureSemantics();
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1100, 800);
      // The wire backend has no real IO. Keep its queued futures in the
      // widget test zone so held replies can actually resume during pumps.
      await f.open(_a);
      Widget picker([ProfileId profile = _a]) => MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: DeckPickerScreen(repository: f.repo, profileId: profile.value),
      );
      final menu = find.byKey(const ValueKey('deck-picker-maintenance-menu'));
      final state = find.byKey(
        const ValueKey('deck-picker-undo-history-state'),
      );
      final undo = find.byKey(const ValueKey('deck-picker-undo-history-head'));
      final redo = find.byKey(const ValueKey('deck-picker-redo-history-head'));
      void expectState(String label) {
        expect(state, findsOneWidget);
        final properties = tester.widget<Semantics>(state).properties;
        expect(properties.label, label);
        expect(properties.button, isNot(true));
        expect(properties.onTap, isNull);
      }

      void expectHead(Finder finder, String label) {
        expect(finder, findsOneWidget);
        final properties = tester.widget<Semantics>(finder).properties;
        expect(properties.value, label);
        expect(properties.button, isNot(true));
        expect(properties.onTap, isNull);
      }

      void stage(String name) {
        debugPrint('A20-11 wire popup: $name');
      }

      Future<void> waitFor(String name, bool Function() ready) async {
        for (var frame = 0; frame < 160; frame++) {
          await tester.pump(const Duration(milliseconds: 25));
          final error = tester.takeException();
          if (error != null) throw error;
          if (ready()) {
            stage('$name done');
            return;
          }
        }
        fail(
          'Wire popup did not reach $name; profile='
          '${f.runtime.openProfileId}, ready=${f.runtime.coreAdvisoryReady}, '
          'calls=${f.trace.calls}, state=${state.evaluate().length}, '
          'undo=${undo.evaluate().length}, redo=${redo.evaluate().length}',
        );
      }

      bool stateIs(String label) =>
          state.evaluate().length == 1 &&
          tester.widget<Semantics>(state).properties.label == label;
      bool headIs(Finder finder, String label) =>
          finder.evaluate().length == 1 &&
          tester.widget<Semantics>(finder).properties.value == label;

      Future<void> awaitPumped(
        String name,
        Future<void> future, {
        void Function()? release,
      }) async {
        var done = false;
        Object? error;
        StackTrace? stack;
        final completion = future.then<void>(
          (_) {
            done = true;
          },
          onError: (Object failure, StackTrace trace) {
            error = failure;
            stack = trace;
            done = true;
          },
        );
        // Attach completion/error before lifting a held wire response.
        release?.call();
        await waitFor(name, () => done);
        await completion;
        if (error != null) Error.throwWithStackTrace(error!, stack!);
      }

      Future<void> openMenu(String name, bool Function() ready) async {
        stage('$name opening');
        await tester.tap(menu.hitTestable());
        await waitFor(name, ready);
      }

      Future<void> closeMenu() async {
        stage('closing popup');
        await tester.binding.handlePopRoute();
        await waitFor(
          'popup closed',
          () =>
              state.evaluate().isEmpty &&
              undo.evaluate().isEmpty &&
              redo.evaluate().isEmpty &&
              menu.hitTestable().evaluate().length == 1,
        );
      }

      final entered = Completer<void>(), release = Completer<void>();
      Object? originalError;
      try {
        stage('mounting');
        await tester.pumpWidget(picker());
        await waitFor(
          'real deck load',
          () =>
              find.text('Default').evaluate().length == 1 &&
              menu.hitTestable().evaluate().length == 1,
        );
        expect(find.text('Default'), findsOneWidget);

        // Existing deck load's legacy cache may be empty. Actual popup must
        // request the real current display labels once, not use that cache.
        f.wire.status = collection.UndoStatus(
          undo: 'Native label 그대로',
          redo: 'Native redo label',
          lastStep: 19,
        );
        f.trace.calls.clear();
        f.trace.responseEntered = entered;
        f.trace.releaseResponse = release;
        await openMenu(
          'first held read',
          () => entered.isCompleted && stateIs('Loading undo history…'),
        );
        expect(entered.isCompleted, isTrue);
        expectState('Loading undo history…');
        expect(undo, findsNothing);
        expect(redo, findsNothing);
        release.complete();
        await waitFor(
          'actual first labels',
          () =>
              headIs(undo, 'Native label 그대로') &&
              headIs(redo, 'Native redo label'),
        );
        expectHead(undo, 'Native label 그대로');
        expectHead(redo, 'Native redo label');
        expect(f.trace.calls, [_status]);
        // Rebuilding the menu or repainting does not read again.
        await tester.pump(const Duration(milliseconds: 200));
        expect(f.trace.calls, [_status]);
        await closeMenu();

        f.trace.calls.clear();
        f.trace.failStatus = true;
        final failedAt = f.trace.completedStatus;
        await openMenu(
          'actual failed response',
          () =>
              f.trace.completedStatus == failedAt + 1 &&
              stateIs('Undo history unavailable'),
        );
        expectState('Undo history unavailable');
        expect(undo, findsNothing);
        expect(redo, findsNothing);
        expect(f.trace.calls, [_status]);
        await closeMenu();

        // Lifecycle invalidation while no menu exists has zero extra
        // deck-tree, contextual cache or status traffic. Later reopening
        // queries the actual fresh status owner, not a new deck load.
        f.trace.failStatus = false;
        final contextualLabel = f.repo.collectionUndoLabel;
        final contextualGeneration = f.repo.collectionUndoGeneration;
        f.trace.calls.clear();
        final oldEpoch = f.runtime.coreAdvisoryEpoch;
        await awaitPumped(
          'same-profile lifecycle without popup',
          f.runtime.switchProfile(_a, () async {}),
        );
        await tester.pump(const Duration(milliseconds: 25));
        await tester.pump();
        expect(identical(f.runtime.coreAdvisoryEpoch, oldEpoch), isFalse);
        expect(f.trace.calls, isEmpty);
        final switchedEpoch = f.runtime.coreAdvisoryEpoch;
        await awaitPumped(
          'same-handle advisory transition without popup',
          f.runtime.withCoreAdvisoryTransition(() async {}),
        );
        await tester.pump(const Duration(milliseconds: 25));
        expect(identical(f.runtime.coreAdvisoryEpoch, switchedEpoch), isFalse);
        expect(f.trace.calls, isEmpty);
        expect(f.repo.collectionUndoLabel, contextualLabel);
        expect(f.repo.collectionUndoGeneration, contextualGeneration);
        f.wire.status = collection.UndoStatus(undo: 'Fresh same-profile label');
        await openMenu(
          'fresh same-profile actual status',
          () => headIs(undo, 'Fresh same-profile label'),
        );
        expectHead(undo, 'Fresh same-profile label');
        expect(f.trace.calls, [_status]);
        expect(f.repo.collectionUndoLabel, contextualLabel);
        expect(f.repo.collectionUndoGeneration, contextualGeneration);
        await closeMenu();

        // Retain the actual full popup while its physical owner changes.
        // Its old in-flight response must not publish; a new lease is
        // admitted only after the new visible profile's real deck load.
        f.trace.failStatus = false;
        final oldOwner = f.trace;
        oldOwner.calls.clear();
        final switchingEntered = Completer<void>();
        final switchingRelease = Completer<void>();
        oldOwner.responseEntered = switchingEntered;
        oldOwner.releaseResponse = switchingRelease;
        f.wire.status = collection.UndoStatus(undo: 'Old A delayed');
        await openMenu(
          'old A held read',
          () =>
              switchingEntered.isCompleted && stateIs('Loading undo history…'),
        );
        expect(switchingEntered.isCompleted, isTrue);
        expectState('Loading undo history…');
        stage('requesting actual owner transition');
        final change = f.runtime.close().then((_) => f.open(_b));
        await awaitPumped(
          'close and select B',
          change,
          release: () {
            stage('releasing old A response');
            switchingRelease.complete();
          },
        );
        f.wire.status = collection.UndoStatus(undo: 'Fresh B actual');
        expect(f.runtime.openProfileId, _b);
        await tester.pumpWidget(picker(_b));
        await waitFor(
          'actual fresh B head',
          () => headIs(undo, 'Fresh B actual'),
        );
        expectHead(undo, 'Fresh B actual');
        expect(find.text('Old A delayed'), findsNothing);
        expect(oldOwner.calls, [_status]);
        expect(f.trace.calls.where((call) => call == _status).length, 2);
        await closeMenu();

        stage('resizing to compact toolbar');
        tester.view.physicalSize = const Size(320, 640);
        await waitFor(
          'compact toolbar',
          () => menu.hitTestable().evaluate().length == 1,
        );
        f.trace.failStatus = false;
        f.wire.status = collection.UndoStatus();
        f.trace.calls.clear();
        await openMenu(
          'actual compact empty',
          () => stateIs('No undo or redo history'),
        );
        expectState('No undo or redo history');
        expect(undo, findsNothing);
        expect(redo, findsNothing);
        expect(f.trace.calls, [_status]);
        await closeMenu();

        // Compact menu admission expires on a same-profile lifecycle
        // even if the popup route remains mounted. Old compact callbacks
        // must not cause a DeckTree or another status RPC on the new epoch.
        final oldCompactOwner = f.trace;
        oldCompactOwner.calls.clear();
        final compactEntered = Completer<void>();
        final compactRelease = Completer<void>();
        oldCompactOwner.responseEntered = compactEntered;
        oldCompactOwner.releaseResponse = compactRelease;
        f.wire.status = collection.UndoStatus(undo: 'Old compact');
        await openMenu(
          'compact old owner held',
          () => compactEntered.isCompleted && stateIs('Loading undo history…'),
        );
        final compactTransition = f.runtime.switchProfile(_b, () async {});
        await awaitPumped(
          'compact owner expiry',
          compactTransition,
          release: compactRelease.complete,
        );
        await waitFor(
          'old compact owner unavailable',
          () => stateIs('Undo history unavailable'),
        );
        expect(undo, findsNothing);
        expect(oldCompactOwner.calls, [_status]);
        await closeMenu();

        // A real pending popup read is invalidated by its route being closed.
        final held = Completer<void>(), finish = Completer<void>();
        f.trace.responseEntered = held;
        f.trace.releaseResponse = finish;
        f.wire.status = collection.UndoStatus(undo: 'Do not publish');
        f.trace.calls.clear();
        await openMenu(
          'compact held response',
          () => held.isCompleted && stateIs('Loading undo history…'),
        );
        expect(held.isCompleted, isTrue);
        expectState('Loading undo history…');
        await closeMenu();
        final lastOwner = f.trace;
        finish.complete();
        await waitFor(
          'closed popup reply consumed',
          () => lastOwner.activeRelease == null && undo.evaluate().isEmpty,
        );
        expect(undo, findsNothing);
        expect(find.text('Default'), findsOneWidget);
        expect(f.trace.calls, [_status]);
        expect(tester.takeException(), isNull);
      } on Object catch (error) {
        originalError = error;
        stage('original failure: $error');
        rethrow;
      } finally {
        stage('disposing');
        if (!release.isCompleted) release.complete();
        for (final extra in [f.trace.releaseResponse, f.trace.activeRelease]) {
          if (extra != null && !extra.isCompleted) extra.complete();
        }
        try {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await awaitPumped('runtime closed', f.runtime.close());
          f.root.deleteSync(recursive: true);
        } on Object catch (cleanupError) {
          stage('cleanup failure: $cleanupError');
          if (originalError == null) rethrow;
        } finally {
          semantics.dispose();
          SharedPreferencesAsyncPlatform.instance = previousPrefs;
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        }
      }
    },
  );
}
