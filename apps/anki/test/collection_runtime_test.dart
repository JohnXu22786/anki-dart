/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/app.dart';
import 'package:anki_app/collection_runtime_platform_native.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    show CompareAnswerRequest;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_dart/profile_onboarding.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('Core advisory epochs cover overlapping lifecycle requests', () async {
    const a = ProfileId.defaultId;
    const b = ProfileId('p_1234');
    final persistStarted = Completer<void>();
    final releasePersist = Completer<void>();
    final runtime = CollectionRuntime(
      coreOwnsCollection: true,
      locationForProfile: (profile) async => '${profile.value}.anki2',
      createCoreBackend: (_) async => _FakeCoreBackend(),
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    final seen = <Object>[];
    final subscription = runtime.coreAdvisoryChanges.listen(seen.add);
    try {
      expect(runtime.coreAdvisoryReady, isFalse);
      await runtime.openCore(a);
      final first = runtime.coreAdvisoryEpoch;
      final owner = runtime.coreBackend;
      expect(runtime.coreAdvisoryReady, isTrue);
      final reopening = runtime.openCore(a);
      expect(runtime.coreAdvisoryReady, isFalse);
      expect(runtime.coreAdvisoryEpoch, isNot(same(first)));
      final switching = runtime.switchProfile(a, () async {
        persistStarted.complete();
        await releasePersist.future;
      });
      final pending = runtime.coreAdvisoryEpoch;
      await reopening;
      await persistStarted.future;
      // The queued profile switch has now paused ordinary calls; it also
      // owns its independent advisory token after the earlier open finishes.
      expect(runtime.coreReadOnlyViewReady, isFalse);
      expect(runtime.coreAdvisoryReady, isFalse);
      expect(runtime.coreBackend, same(owner));
      expect(runtime.coreAdvisoryEpoch, isNot(same(pending)));
      releasePersist.complete();
      await switching;
      expect(runtime.coreAdvisoryReady, isTrue);
      final sameProfile = runtime.coreAdvisoryEpoch;
      expect(sameProfile, isNot(same(first)));
      await runtime.switchProfile(b, () async {});
      expect(runtime.coreAdvisoryReady, isFalse);
      await runtime.openCore(b);
      expect(runtime.coreAdvisoryReady, isTrue);
      await runtime.switchProfile(a, () async {});
      await runtime.openCore(a);
      expect(runtime.coreAdvisoryReady, isTrue);
      expect(runtime.coreAdvisoryEpoch, isNot(same(sameProfile)));
      expect(runtime.coreBackend, isNot(same(owner)));

      final firstGate = Completer<void>();
      final secondGate = Completer<void>();
      final firstTransition = runtime.withCoreAdvisoryTransition(
        () => firstGate.future,
      );
      final secondTransition = runtime.withCoreAdvisoryTransition(
        () => secondGate.future,
      );
      try {
        expect(runtime.coreReadOnlyViewReady, isTrue);
        expect(runtime.coreAdvisoryReady, isFalse);
        firstGate.complete();
        await firstTransition;
        expect(runtime.coreReadOnlyViewReady, isTrue);
        expect(runtime.coreAdvisoryReady, isFalse);
        secondGate.complete();
        await secondTransition;
        expect(runtime.coreAdvisoryReady, isTrue);
      } finally {
        if (!firstGate.isCompleted) firstGate.complete();
        if (!secondGate.isCompleted) secondGate.complete();
        await Future.wait([firstTransition, secondTransition]);
      }

      final beforeFailure = runtime.coreAdvisoryEpoch;
      await expectLater(
        runtime.withCoreAdvisoryTransition<void>(
          () => throw StateError('advisory transition failure'),
        ),
        throwsStateError,
      );
      expect(runtime.coreAdvisoryReady, isTrue);
      expect(runtime.coreAdvisoryEpoch, isNot(same(beforeFailure)));
      final beforeUnavailable = runtime.coreAdvisoryEpoch;
      runtime.markCoreCollectionUnavailable();
      expect(runtime.coreAdvisoryReady, isFalse);
      expect(runtime.coreAdvisoryEpoch, isNot(same(beforeUnavailable)));
      await runtime.openCore(a);
      expect(runtime.coreAdvisoryReady, isTrue);
      await runtime.close();
      expect(runtime.coreAdvisoryReady, isFalse);
      await Future<void>.delayed(Duration.zero);
      expect(seen, contains(first));
      expect(seen, contains(sameProfile));
      expect(seen.last, same(runtime.coreAdvisoryEpoch));
      expect(seen.toSet(), hasLength(seen.length));
    } finally {
      if (!releasePersist.isCompleted) releasePersist.complete();
      await subscription.cancel();
      await runtime.close();
    }
  });

  test(
    'Core advisory recovery failure and retry keep recovery identity',
    () async {
      const a = ProfileId.defaultId;
      var failOpen = false;
      final runtime = CollectionRuntime(
        coreOwnsCollection: true,
        locationForProfile: (_) async => 'active.anki2',
        createCoreBackend: (_) async => _FakeCoreBackend(),
        openCoreCollectionForProfile: (_, _, _) async {
          if (failOpen) throw StateError('native reopen failure');
        },
      );
      try {
        await runtime.openCore(a);
        final common = runtime.pendingCollectionLifecycle;
        final capture = runtime.captureCommittedImportReopen(
          runtime.coreBackend!,
        );
        runtime.markCoreCollectionUnavailable();
        final recovery = capture()!;
        final unavailable = runtime.coreAdvisoryEpoch;
        failOpen = true;
        final failed = recovery.reopen(stillCurrent: () => true);
        expect(runtime.coreAdvisoryReady, isFalse);
        expect(runtime.coreAdvisoryEpoch, isNot(same(unavailable)));
        await expectLater(failed, throwsStateError);
        expect(recovery.isPending, isTrue);
        expect(runtime.pendingCollectionLifecycle, same(common));
        expect(runtime.coreAdvisoryReady, isFalse);
        final failedEpoch = runtime.coreAdvisoryEpoch;
        failOpen = false;
        final retry = recovery.reopen(stillCurrent: () => true);
        expect(runtime.coreAdvisoryReady, isFalse);
        expect(await retry, isTrue);
        expect(recovery.isPending, isFalse);
        expect(runtime.pendingCollectionLifecycle, same(common));
        expect(runtime.coreAdvisoryReady, isTrue);
        expect(runtime.coreAdvisoryEpoch, isNot(same(failedEpoch)));
      } finally {
        await runtime.close();
      }
    },
  );

  test('committed reopen cannot outlive A to B to A selection', () async {
    const a = ProfileId.defaultId;
    const b = ProfileId('p_1234');
    final locationStarted = Completer<void>();
    final allowLocation = Completer<void>();
    final opened = <ProfileId>[];
    var blockLocation = false;
    final runtime = CollectionRuntime(
      coreOwnsCollection: true,
      locationForProfile: (profile) async {
        if (blockLocation) {
          blockLocation = false;
          locationStarted.complete();
          await allowLocation.future;
        }
        return '${profile.value}.anki2';
      },
      createCoreBackend: (_) async => _FakeCoreBackend(),
      openCoreCollectionForProfile: (profile, _, _) async {
        opened.add(profile);
      },
    );
    addTearDown(runtime.close);
    await runtime.openCore(a);
    final capture = runtime.captureCommittedImportReopen(runtime.coreBackend!);
    runtime.markCoreCollectionUnavailable();
    final recovery = capture()!;
    final unavailableEpoch = runtime.coreAdvisoryEpoch;
    expect(runtime.coreAdvisoryReady, isFalse);
    blockLocation = true;
    final attempt = recovery.reopen(stillCurrent: () => true);
    expect(runtime.coreAdvisoryEpoch, isNot(same(unavailableEpoch)));
    expect(runtime.coreAdvisoryReady, isFalse);
    await locationStarted.future;
    final switchAway = runtime.switchProfile(b, () async {});
    expect(recovery.isPending, isFalse);
    allowLocation.complete();
    expect(await attempt, isFalse);
    await switchAway;
    await runtime.openCore(b);
    expect(await recovery.reopen(stillCurrent: () => true), isFalse);
    expect(runtime.isOpenFor(b), isTrue);
    await runtime.switchProfile(a, () async {});
    await runtime.openCore(a);
    expect(await recovery.reopen(stillCurrent: () => true), isFalse);
    expect(runtime.coreAdvisoryReady, isTrue);
    expect(runtime.coreAdvisoryEpoch, isNot(same(unavailableEpoch)));
    expect(opened, [a, b, a]);
  });

  test('in-flight native reopen finishes but cannot restore stale calls', () async {
    const a = ProfileId.defaultId;
    const b = ProfileId('p_1234');
    final nativeStarted = Completer<void>();
    final finishNative = Completer<void>();
    final persistingSwitch = Completer<void>();
    final finishSwitch = Completer<void>();
    var pauseOpen = false;
    var routeCurrent = true;
    final runtime = CollectionRuntime(
      coreOwnsCollection: true,
      locationForProfile: (profile) async => '${profile.value}.anki2',
      createCoreBackend: (_) async => _FakeCoreBackend(),
      openCoreCollectionForProfile: (profile, _, _) async {
        if (pauseOpen) {
          nativeStarted.complete();
          await finishNative.future;
        }
      },
    );
    addTearDown(() async {
      if (!finishNative.isCompleted) finishNative.complete();
      if (!finishSwitch.isCompleted) finishSwitch.complete();
      await runtime.close();
    });
    await runtime.openCore(a);
    final capture = runtime.captureCommittedImportReopen(runtime.coreBackend!);
    runtime.markCoreCollectionUnavailable();
    final recovery = capture()!;
    expect(await recovery.reopen(stillCurrent: () => false), isFalse);
    expect(recovery.isPending, isTrue);
    pauseOpen = true;
    final reopening = recovery.reopen(stillCurrent: () => routeCurrent);
    await nativeStarted.future;
    expect(await recovery.reopen(stillCurrent: () => routeCurrent), isFalse);
    routeCurrent = false;
    final switching = runtime.switchProfile(b, () async {
      persistingSwitch.complete();
      await finishSwitch.future;
    });
    finishNative.complete();
    expect(await reopening, isFalse);
    expect(recovery.isPending, isFalse);
    await persistingSwitch.future;
    await expectLater(
      runtime.withCoreCollection((_, _) async => fail('stale Core call')),
      throwsStateError,
    );
    finishSwitch.complete();
    await switching;
    pauseOpen = false;
    await runtime.openCore(b);
    expect(runtime.isOpenFor(b), isTrue);
  });

  test('profile open reuses, switches, and flushes its connection', () async {
    final locations = <String>[];
    var flushCount = 0;
    final runtime = CollectionRuntime(
      locationForProfile: (profile) async {
        final location = 'collections/${collectionProfileKey(profile)}.anki2';
        locations.add(location);
        return location;
      },
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (_) => sqlite3.openInMemory(),
        flush: () => flushCount++,
      ),
    );
    const firstProfile = ProfileId.defaultId;
    const secondProfile = ProfileId('p_1234');

    final first = await runtime.open(firstProfile);
    expect(await runtime.open(firstProfile), same(first));
    expect(locations, hasLength(1));

    await runtime.switchProfile(secondProfile, () async {});
    final second = await runtime.open(secondProfile);
    expect(second, isNot(same(first)));
    expect(runtime.storage, same(second));
    expect(locations.toSet(), hasLength(2));
    expect(flushCount, 3);

    await runtime.close();
    expect(runtime.storage, isNull);
    expect(flushCount, 4);

    var failCloseFlush = false;
    var retryFlushCount = 0;
    final retryError = StateError('close flush failed');
    var retryOpenCount = 0;
    final retryRuntime = CollectionRuntime(
      locationForProfile: (_) async => 'retry.anki2',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (_) {
          retryOpenCount++;
          return sqlite3.openInMemory();
        },
        flush: () {
          retryFlushCount++;
          if (failCloseFlush) throw retryError;
        },
      ),
    );
    final retryStorage = await retryRuntime.open(firstProfile);
    failCloseFlush = true;
    await expectLater(retryRuntime.close(), throwsA(same(retryError)));
    expect(retryRuntime.storage, same(retryStorage));
    failCloseFlush = false;
    final reopenedStorage = await retryRuntime.open(firstProfile);
    expect(reopenedStorage, isNot(same(retryStorage)));
    expect(retryOpenCount, 2);
    expect(retryRuntime.storage, same(reopenedStorage));
    await retryRuntime.close();
    expect(retryRuntime.storage, isNull);
    expect(retryFlushCount, 5);

    final allowOpen = Completer<void>();
    final openingDatabase = sqlite3.openInMemory();
    final pendingRuntime = CollectionRuntime(
      locationForProfile: (_) async {
        await allowOpen.future;
        return 'pending.anki2';
      },
      createDriver: () async =>
          CollectionSqliteDriver(openDatabase: (_) => openingDatabase),
    );
    final openFuture = pendingRuntime.open(firstProfile);
    var closed = false;
    final closeFuture = pendingRuntime.close().then((_) => closed = true);
    await Future<void>.delayed(Duration.zero);
    expect(closed, isFalse);
    allowOpen.complete();
    await openFuture;
    await closeFuture;
    expect(pendingRuntime.storage, isNull);
    expect(() => openingDatabase.select('SELECT 1'), throwsA(anything));
  });

  test(
    'failed profile reinitialization closes storage and rejects snapshots',
    () async {
      final profile = ProfileId.defaultId;
      final callbacks = _RuntimeOpenCallbacks();
      final openedDatabases = <Database>[];
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'reinitialize.anki2',
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (_) {
            final database = sqlite3.openInMemory();
            database.execute('CREATE TABLE col (ver INTEGER NOT NULL)');
            database.execute(
              'INSERT INTO col VALUES (${openedDatabases.isEmpty ? 18 : 15})',
            );
            openedDatabases.add(database);
            return database;
          },
        ),
      );
      await runtime.openOrCreate(profile, callbacks: (_) => callbacks);
      callbacks.failMigration = true;

      await runtime.withActiveProfileLifecycle(profile, (_) => callbacks, (
        closeCurrent,
        reopenCurrent,
      ) async {
        await closeCurrent();
        await expectLater(reopenCurrent(), throwsA(isA<StateError>()));
      });

      expect(runtime.storage, isNull);
      expect(runtime.isInitialized, isFalse);
      expect(() => openedDatabases.last.select('SELECT 1'), throwsA(anything));
      await expectLater(
        runtime.withActiveProfileLifecycle(
          profile,
          (_) => callbacks,
          (_, _) async {},
        ),
        throwsA(isA<StateError>()),
      );
    },
  );

  test('lifecycle flush waits for serialized collection close', () async {
    final media = _TrackedMedia()
      ..closeGate = Completer<void>()
      ..closeStarted = Completer<void>();
    var flushCount = 0;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'lifecycle-race.anki2',
      createDriverForProfile: (_) async => CollectionSqliteDriver(
        openDatabase: (_) => sqlite3.openInMemory(),
        flush: () => flushCount++,
        mediaStorage: media,
      ),
    );
    await runtime.open(ProfileId.defaultId);

    final close = runtime.close();
    await media.closeStarted!.future;
    final lifecycleFlush = runtime.flushPendingWrites();
    expect(flushCount, 2);

    media.closeGate!.complete();
    await close;
    await lifecycleFlush;
    expect(runtime.storage, isNull);
    expect(flushCount, 2);
  });

  test('profile runtime owns and closes its Core backend handle', () async {
    final backends = <ProfileId, _FakeCoreBackend>{};
    final runtime = CollectionRuntime(
      locationForProfile: (profile) async => '${profile.value}.anki2',
      createDriver: () async =>
          CollectionSqliteDriver(openDatabase: (_) => sqlite3.openInMemory()),
      createCoreBackend: (profile) async =>
          backends[profile] = _FakeCoreBackend(),
    );
    const first = ProfileId('first');
    const second = ProfileId('second');

    await runtime.open(first);
    expect(runtime.coreBackend, same(backends[first]));
    await runtime.switchProfile(second, () async {});
    expect(backends[first]!.closeCount, 1);
    await runtime.open(second);
    expect(runtime.coreBackend, same(backends[second]));
    await runtime.close();
    expect(backends[second]!.closeCount, 1);
    expect(runtime.coreBackend, isNull);
  });

  test(
    'typed answer compares the active Core field with the pinned RPC',
    () async {
      final backend = _FakeCoreBackend()
        ..dbResponse = Uint8List.fromList(
          utf8.encode(
            jsonEncode([
              [0, 'front\x1fexpected', 1, 'Back'],
            ]),
          ),
        )
        ..serviceResponse = generic.String(val: '<span>typed comparison</span>')
            .writeToBuffer();
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'typed-answer.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => backend,
        openCoreCollectionForProfile: (_, backend, _) => backend.openCollection(
          collectionPath: 'unused',
          mediaFolderPath: 'unused',
          mediaDbPath: 'unused',
        ),
      );
      await runtime.openCore(ProfileId.defaultId);

      expect(
        await runtime.compareCoreTypeAnswerField(
          cardId: 41,
          fieldName: 'Back',
          provided: 'typed value',
          combining: true,
          cloze: false,
        ),
        '<span>typed comparison</span>',
      );
      expect(backend.lastServiceId, 27);
      expect(backend.lastMethodId, 15);
      final expectedRequest = CompareAnswerRequest(
        expected: 'expected',
        provided: 'typed value',
        combining: true,
      );
      expect(
        backend.lastServiceRequest,
        orderedEquals(expectedRequest.writeToBuffer()),
      );
      await runtime.close();
    },
  );

  test('cloze typed answer compares only the selected card ordinal', () async {
    final backend = _FakeCoreBackend()
      ..dbResponse = Uint8List.fromList(
        utf8.encode(
          jsonEncode([
            [1, 'front\x1f{{c1::first}} and {{c2::second::hint}}', 1, 'Back'],
          ]),
        ),
      )
      ..serviceResponse = generic.String(val: 'cloze comparison')
          .writeToBuffer();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'typed-answer-cloze.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, backend, _) => backend.openCollection(
        collectionPath: 'unused',
        mediaFolderPath: 'unused',
        mediaDbPath: 'unused',
      ),
    );
    await runtime.openCore(ProfileId.defaultId);

    expect(
      await runtime.compareCoreTypeAnswerField(
        cardId: 41,
        fieldName: 'Back',
        provided: 'second',
        combining: true,
        cloze: true,
      ),
      'cloze comparison',
    );
    expect(
      backend.lastServiceRequest,
      orderedEquals(
        CompareAnswerRequest(
          expected: 'second',
          provided: 'second',
          combining: true,
        ).writeToBuffer(),
      ),
    );
    await runtime.close();
  });

  test('Core close waits for a typed-answer comparison to finish', () async {
    final backend = _FakeCoreBackend()
      ..dbResponse = Uint8List.fromList(
        utf8.encode(
          jsonEncode([
            [0, 'front\x1fexpected', 1, 'Back'],
          ]),
        ),
      )
      ..serviceStarted = Completer<void>()
      ..serviceGate = Completer<Uint8List>();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'typed-answer-close.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, backend, _) => backend.openCollection(
        collectionPath: 'unused',
        mediaFolderPath: 'unused',
        mediaDbPath: 'unused',
      ),
    );
    await runtime.openCore(ProfileId.defaultId);

    final comparison = runtime.compareCoreTypeAnswerField(
      cardId: 41,
      fieldName: 'Back',
      provided: 'typed',
      combining: false,
      cloze: false,
    );
    await backend.serviceStarted!.future;
    var closed = false;
    final closing = runtime.close().then((_) => closed = true);
    await Future<void>.delayed(Duration.zero);
    expect(closed, isFalse);
    await expectLater(
      runtime.compareAnswer(expected: 'x', provided: 'x', combining: false),
      throwsA(isA<StateError>()),
    );
    backend.serviceGate!.complete(
      generic.String(val: 'matched').writeToBuffer(),
    );
    expect(await comparison, 'matched');
    await closing;
    expect(backend.closeCount, 1);
  });

  test(
    'profile switch waits for the full typed-answer lookup and compare',
    () async {
      final backends = <ProfileId, _FakeCoreBackend>{};
      final first = const ProfileId('first');
      final second = const ProfileId('second');
      final firstBackend = _FakeCoreBackend()
        ..dbResponse = Uint8List.fromList(
          utf8.encode(
            jsonEncode([
              [0, 'front\x1fexpected', 1, 'Back'],
            ]),
          ),
        )
        ..serviceStarted = Completer<void>()
        ..serviceGate = Completer<Uint8List>();
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async => '${profile.value}.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (profile) async => backends[profile] =
            profile == first ? firstBackend : _FakeCoreBackend(),
        openCoreCollectionForProfile: (_, backend, _) => backend.openCollection(
          collectionPath: 'unused',
          mediaFolderPath: 'unused',
          mediaDbPath: 'unused',
        ),
      );
      await runtime.openCore(first);
      final comparison = runtime.compareCoreTypeAnswerField(
        cardId: 41,
        fieldName: 'Back',
        provided: 'typed',
        combining: false,
        cloze: false,
      );
      await firstBackend.serviceStarted!.future;

      final switching = runtime.switchProfile(second, () async {});
      await Future<void>.delayed(Duration.zero);
      expect(firstBackend.closeCount, 0);
      await expectLater(
        runtime.compareAnswer(expected: 'x', provided: 'x', combining: false),
        throwsA(isA<StateError>()),
      );
      firstBackend.serviceGate!.complete(
        generic.String(val: 'matched').writeToBuffer(),
      );
      expect(await comparison, 'matched');
      await switching;
      expect(firstBackend.closeCount, 1);
      await runtime.openCore(second);
      expect(runtime.coreBackend, same(backends[second]));
      await runtime.close();
    },
  );

  test('failed Core collection opening closes its backend handle', () async {
    final backend = _FakeCoreBackend();
    final openingError = StateError('Core collection open failed');
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'failed-core-collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async => throw openingError,
    );

    await expectLater(
      runtime.openCore(ProfileId.defaultId),
      throwsA(same(openingError)),
    );
    expect(backend.closeCount, 1);
    expect(runtime.coreBackend, isNull);
    expect(runtime.isInitialized, isFalse);
  });

  test('failed Core open retains a handle when cleanup also fails', () async {
    final backends = <_FakeCoreBackend>[];
    final openingError = StateError('Core collection open failed');
    var openAttempts = 0;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'failed-core-cleanup.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async {
        final backend = _FakeCoreBackend();
        if (backends.isEmpty) backend.failNextBackendClose = true;
        backends.add(backend);
        return backend;
      },
      openCoreCollectionForProfile: (_, backend, _) async {
        openAttempts++;
        await backend.openCollection(
          collectionPath: 'unused',
          mediaFolderPath: 'unused',
          mediaDbPath: 'unused',
        );
        if (openAttempts == 1) throw openingError;
      },
    );

    await expectLater(
      runtime.openCore(ProfileId.defaultId),
      throwsA(same(openingError)),
    );
    expect(runtime.coreBackend, same(backends.single));
    expect(runtime.isInitialized, isFalse);
    expect(backends.single.closeCount, 1);

    await runtime.close();
    expect(backends.single.collectionCloseCount, 1);
    expect(backends.single.closeCount, 2);
    expect(backends.single.isClosed, isTrue);
    expect(runtime.coreBackend, isNull);

    await runtime.openCore(ProfileId.defaultId);
    expect(backends, hasLength(2));
    expect(runtime.coreBackend, same(backends[1]));
    expect(runtime.isInitialized, isTrue);
    await runtime.close();
  });

  test('Core collection close failures retain the handle for retry', () async {
    final backend = _FakeCoreBackend()..failNextCollectionClose = true;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'retry-core-collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) async => backend,
      openCoreCollectionForProfile: (_, _, _) async {},
    );
    await runtime.openCore(ProfileId.defaultId);

    await expectLater(runtime.close(), throwsA(same(backend.closeError)));
    expect(runtime.coreBackend, same(backend));
    expect(runtime.isInitialized, isTrue);
    expect(backend.closeCount, 0);

    await runtime.close();
    expect(runtime.coreBackend, isNull);
    expect(runtime.isInitialized, isFalse);
    expect(backend.closeCount, 1);
  });

  test('Core backend drop failure retries before switching profiles', () async {
    final backends = <ProfileId, _FakeCoreBackend>{};
    final runtime = CollectionRuntime(
      locationForProfile: (profile) async => '${profile.value}.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (profile) async =>
          backends[profile] = _FakeCoreBackend(),
      openCoreCollectionForProfile: (_, backend, _) async =>
          backend.openCollection(
            collectionPath: 'unused',
            mediaFolderPath: 'unused',
            mediaDbPath: 'unused',
          ),
    );
    const first = ProfileId('first');
    const second = ProfileId('second');

    await runtime.openCore(first);
    final firstBackend = backends[first]!..failNextBackendClose = true;
    await expectLater(runtime.close(), throwsA(same(firstBackend.dropError)));
    expect(runtime.coreBackend, same(firstBackend));
    expect(runtime.isInitialized, isTrue);
    expect(firstBackend.collectionCloseCount, 1);
    expect(firstBackend.closeCount, 1);

    var selectionPersisted = false;
    await runtime.switchProfile(second, () async {
      expect(firstBackend.isClosed, isTrue);
      selectionPersisted = true;
    });
    expect(selectionPersisted, isTrue);
    expect(firstBackend.collectionCloseCount, 2);
    expect(firstBackend.closeCount, 2);
    expect(runtime.coreBackend, isNull);
    expect(runtime.isInitialized, isFalse);

    await runtime.openCore(second);
    expect(runtime.coreBackend, same(backends[second]));
    expect(runtime.coreBackend, isNot(same(firstBackend)));
    expect(runtime.isInitialized, isTrue);
    await runtime.close();
    expect(runtime.coreBackend, isNull);
    expect(runtime.isInitialized, isFalse);
  });

  test(
    'profile media drivers are stable, isolated, and released on switch',
    () async {
      final createdFor = <ProfileId>[];
      final media = <ProfileId, _TrackedMedia>{};
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async =>
            'collections/${collectionProfileKey(profile)}.anki2',
        createDriverForProfile: (profile) async {
          createdFor.add(profile);
          final store = _TrackedMedia();
          media[profile] = store;
          return CollectionSqliteDriver(
            openDatabase: (_) => sqlite3.openInMemory(),
            mediaStorage: store,
          );
        },
      );
      const first = ProfileId('first/profile');
      const second = ProfileId('second');
      expect(
        collectionMediaDatabaseName(first),
        collectionMediaDatabaseName(first),
      );
      expect(
        collectionMediaDatabaseName(first),
        isNot(collectionMediaDatabaseName(second)),
      );

      final firstStorage = await runtime.open(first);
      expect(await runtime.open(first), same(firstStorage));
      expect(createdFor, [first]);
      final firstStore = media[first]!;
      await runtime.switchProfile(second, () async {});
      expect(firstStore.closeCount, 1);
      final secondStorage = await runtime.open(second);
      expect(secondStorage, isNot(same(firstStorage)));
      expect(media[second], isNot(same(firstStore)));
      await runtime.close();
      expect(media[second]!.closeCount, 1);
    },
  );

  test('media close failures surface and retry before reopening', () async {
    final media = _TrackedMedia()..failNextClose = true;
    var driverCount = 0;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'retry-media.anki2',
      createDriverForProfile: (_) async {
        driverCount++;
        return CollectionSqliteDriver(
          openDatabase: (_) => sqlite3.openInMemory(),
          mediaStorage: media,
        );
      },
    );
    final profile = ProfileId.defaultId;
    final firstStorage = await runtime.open(profile);
    await expectLater(runtime.close(), throwsA(same(media.closeError)));
    expect(runtime.storage, same(firstStorage));
    final reopened = await runtime.open(profile);
    expect(reopened, isNot(same(firstStorage)));
    expect(media.closeCount, 2);
    expect(driverCount, 2);
    await runtime.close();
  });

  test('failed collection opening releases its profile media handle', () async {
    final media = _TrackedMedia();
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => 'failed-open.anki2',
      createDriverForProfile: (_) async => CollectionSqliteDriver(
        openDatabase: (_) => throw StateError('database initialization failed'),
        mediaStorage: media,
      ),
    );
    await expectLater(
      runtime.open(ProfileId.defaultId),
      throwsA(isA<StateError>()),
    );
    expect(media.closeCount, 1);
    expect(runtime.storage, isNull);
  });

  test(
    'failed Core backend creation releases its profile media handle',
    () async {
      final media = _TrackedMedia();
      final creationError = StateError('Core backend initialization failed');
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'failed-core-open.anki2',
        createDriverForProfile: (_) async => CollectionSqliteDriver(
          openDatabase: (_) => sqlite3.openInMemory(),
          mediaStorage: media,
        ),
        createCoreBackend: (_) async => throw creationError,
      );

      await expectLater(
        runtime.open(ProfileId.defaultId),
        throwsA(same(creationError)),
      );
      expect(media.closeCount, 1);
      expect(runtime.storage, isNull);
    },
  );

  test(
    'native media directory is stable, isolated, and retained on reopen',
    () async {
      final root = await Directory.systemTemp.createTemp('anki-profile-media-');
      try {
        const firstProfile = ProfileId('native/first');
        const secondProfile = ProfileId('native/second');
        final firstDirectory = nativeCollectionMediaDirectoryForProfile(
          root,
          firstProfile,
        );
        expect(
          nativeCollectionMediaDirectoryForProfile(root, firstProfile).path,
          firstDirectory.path,
        );
        final secondDirectory = nativeCollectionMediaDirectoryForProfile(
          root,
          secondProfile,
        );
        expect(secondDirectory.path, isNot(firstDirectory.path));
        await firstDirectory.create(recursive: true);
        await File('${firstDirectory.path}${Platform.pathSeparator}stored.bin')
            .writeAsBytes([3, 1, 4]);
        await DirectoryCollectionMediaStorage(firstDirectory).close();
        final reopened = DirectoryCollectionMediaStorage(firstDirectory);
        final media = await reopened.read('stored.bin');
        expect(await media!.expand((chunk) => chunk).toList(), [3, 1, 4]);
        await reopened.close();
      } finally {
        await root.delete(recursive: true);
      }
    },
  );

  test('Core migration backup repairs an interrupted database-only backup', () async {
    final root = await Directory.systemTemp.createTemp('anki-core-backup-');
    try {
      final collection = File('${root.path}/collection.anki2');
      final sourceWal = File('${collection.path}-wal');
      final backup = File('${collection.path}.pre-core-v1');
      await collection.writeAsBytes([1, 2, 3]);
      await sourceWal.writeAsBytes([4, 5, 6]);
      // Model the previous process stopping after the database copy but before
      // it copied the pending WAL.
      await backup.writeAsBytes([1, 2, 3]);

      await backupLegacyCollectionBeforeCoreMigration(collection);

      expect(await backup.readAsBytes(), [1, 2, 3]);
      expect(await File('${backup.path}-wal').readAsBytes(), [4, 5, 6]);
      expect(await File('${backup.path}.complete').readAsString(), 'wal');

      await collection.writeAsBytes([7, 8, 9, 10]);
      await backupLegacyCollectionBeforeCoreMigration(collection);
      expect(await backup.readAsBytes(), [1, 2, 3]);
      expect(await File('${backup.path}-wal').readAsBytes(), [4, 5, 6]);

      await sourceWal.delete();
      await File('${backup.path}.pending').writeAsString('pending');
      await backup.writeAsBytes([7]);
      await backupLegacyCollectionBeforeCoreMigration(collection);
      expect(await backup.readAsBytes(), [7, 8, 9, 10]);
      expect(await File('${backup.path}.complete').readAsString(), 'no-wal');
      expect(await File('${backup.path}.pending').exists(), isFalse);
    } finally {
      await root.delete(recursive: true);
    }
  });

  test('Core migration replaces an unverified legacy backup safely', () async {
    final root = await Directory.systemTemp.createTemp('anki-core-backup-');
    try {
      final collection = File('${root.path}/collection.anki2');
      final sourceWal = File('${collection.path}-wal');
      final backup = File('${collection.path}.pre-core-v1');
      final backupWal = File('${backup.path}-wal');
      await collection.writeAsBytes([4, 5, 6]);
      await sourceWal.writeAsBytes([7, 8, 9]);
      await backup.writeAsBytes([1, 2, 3]);
      await backupWal.writeAsBytes([0, 0]);

      await backupLegacyCollectionBeforeCoreMigration(collection);

      expect(await backup.readAsBytes(), [4, 5, 6]);
      expect(await backupWal.readAsBytes(), [7, 8, 9]);
      expect(await File('${backup.path}.complete').readAsString(), 'wal');
      final unverifiedDirectories = await root
          .list()
          .where(
            (entity) =>
                entity is Directory &&
                path
                    .basename(entity.path)
                    .startsWith('.pre-core-v1-unverified-'),
          )
          .toList();
      expect(unverifiedDirectories, hasLength(1));
      final unverified = Directory(unverifiedDirectories.single.path);
      expect(
        await File('${unverified.path}/${path.basename(backup.path)}')
            .readAsBytes(),
        [1, 2, 3],
      );
      expect(
        await File('${unverified.path}/STATUS').readAsString(),
        contains('unverified'),
      );
    } finally {
      await root.delete(recursive: true);
    }
  });

  test(
    'open and flush errors are preserved and leave no active connection',
    () async {
      final openingError = StateError('open failed');
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        createDriver: () async =>
            CollectionSqliteDriver(openDatabase: (_) => throw openingError),
      );

      await expectLater(
        runtime.open(ProfileId.defaultId),
        throwsA(same(openingError)),
      );
      expect(runtime.storage, isNull);

      final flushError = StateError('flush failed');
      final flushRuntime = CollectionRuntime(
        locationForProfile: (_) async => 'collection.anki2',
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (_) => sqlite3.openInMemory(),
          flush: () => throw flushError,
        ),
      );
      await expectLater(
        flushRuntime.open(ProfileId.defaultId),
        throwsA(same(flushError)),
      );
      expect(flushRuntime.storage, isNull);
    },
  );

  test('successful profile switching closes the previous collection', () async {
    var flushCount = 0;
    final runtime = CollectionRuntime(
      locationForProfile: (profile) async => profile.value,
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (_) => sqlite3.openInMemory(),
        flush: () => flushCount++,
      ),
    );
    final store = _MemoryStore();
    final preferences = SharedProfileRuntime(store);
    final firstName =
        (ProfileName.validate('Default') as ProfileNameValid).name;
    final secondName = (ProfileName.validate('Other') as ProfileNameValid).name;
    await preferences.create(ProfileId.defaultId, firstName, isActive: true);
    await preferences.create(const ProfileId('other'), secondName);
    final services = AppServices(
      startup: preferences,
      profiles: preferences,
      collections: runtime,
    );

    await runtime.open(ProfileId.defaultId);
    final allowPersistence = Completer<void>();
    final persistenceStarted = Completer<void>();
    store.writeGate = allowPersistence;
    store.writeStarted = persistenceStarted;
    final switchFuture = services.profileManager.switchActiveProfile(
      const ProfileId('other'),
    );
    await persistenceStarted.future;
    final staleOpen = runtime.open(ProfileId.defaultId);
    allowPersistence.complete();
    final result = await switchFuture;
    await expectLater(staleOpen, throwsA(isA<StateError>()));

    expect(result, isA<ProfileSwitchGuardSuccess>());
    expect((await preferences.load()).active?.id, const ProfileId('other'));
    expect(runtime.storage, isNull);
    expect(flushCount, 2);
  });
}

final class _MemoryStore implements AppKeyValueStore {
  final values = <String, String>{};
  Completer<void>? writeGate;
  Completer<void>? writeStarted;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    writeStarted?.complete();
    await writeGate?.future;
    values[key] = value;
  }
}

final class _TrackedMedia implements CollectionMediaStorage {
  int closeCount = 0;
  bool failNextClose = false;
  Completer<void>? closeGate;
  Completer<void>? closeStarted;
  final closeError = StateError('media close failed');

  @override
  Future<void> close() async {
    closeCount++;
    closeStarted?.complete();
    await closeGate?.future;
    if (failNextClose) {
      failNextClose = false;
      throw closeError;
    }
  }

  @override
  Future<Iterable<String>> list() async => const [];

  @override
  Future<Stream<List<int>>?> read(String filename) async => null;
}

final class _FakeCoreBackend implements CoreBackendTransport {
  int closeCount = 0;
  int collectionCloseCount = 0;
  bool failNextCollectionClose = false;
  bool failNextBackendClose = false;
  bool isClosed = false;
  bool _closing = false;
  bool _collectionOpen = false;
  final closeError = StateError('Core collection close failed');
  final dropError = StateError('Core backend drop failed');
  int? lastServiceId;
  int? lastMethodId;
  Uint8List? lastServiceRequest;
  Uint8List serviceResponse = Uint8List(0);
  Uint8List dbResponse = Uint8List(0);
  Completer<void>? serviceStarted;
  Completer<Uint8List>? serviceGate;

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {
    if (isClosed || _collectionOpen) {
      throw StateError('Cannot open Core collection.');
    }
    _collectionOpen = true;
  }

  @override
  Future<void> closeCollection() async {
    collectionCloseCount++;
    if (_closing) throw StateError('Core backend is closed.');
    if (failNextCollectionClose) {
      failNextCollectionClose = false;
      throw closeError;
    }
    _collectionOpen = false;
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) async => dbResponse;

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async {
    lastServiceId = serviceId;
    lastMethodId = methodId;
    lastServiceRequest = protobufRequest;
    serviceStarted?.complete();
    return serviceGate == null ? serviceResponse : serviceGate!.future;
  }

  @override
  Future<void> close() async {
    closeCount++;
    if (isClosed) return;
    _closing = true;
    if (failNextBackendClose) {
      failNextBackendClose = false;
      _closing = false;
      throw dropError;
    }
    isClosed = true;
    _collectionOpen = false;
  }
}

final class _RuntimeOpenCallbacks implements CollectionOpenCallbacks {
  bool failMigration = false;

  @override
  Future<void> addDefaultDeck() async {}

  @override
  Future<void> addDefaultDeckConfig() async {}

  @override
  Future<void> addStockNoteTypes() async {}

  @override
  Future<void> initializeCollectionMetadata({required bool serverMode}) async {}

  @override
  Future<void> run(String name, {bool? serverMode}) async {
    if (failMigration) throw StateError('Migration failed');
  }
}
