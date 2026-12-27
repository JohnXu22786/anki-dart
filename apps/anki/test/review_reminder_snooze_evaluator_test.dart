/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/app.dart' show AppServices, CollectionRuntime;
import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/review_reminder_background.dart';
import 'package:anki_app/review_reminder_service.dart';
import 'package:anki_app/shared_profile_runtime.dart'
    show AppKeyValueStore, SharedProfileRuntime;
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/cards.pb.dart' as cards;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart' as scheduler;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show DirectoryCollectionMediaStorage;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart'
    show
        ProfileId,
        ProfileName,
        ReviewReminder,
        ReviewReminderId,
        ReviewReminderTime,
        ReviewReminderScope,
        DeckSpecificReminderScope,
        GlobalReminderScope,
        ReviewReminderCardTriggerThreshold;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

final class _Store implements AppKeyValueStore {
  final values = <String, String>{};
  void Function()? beforeWrite;
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async {
    beforeWrite?.call();
    values[key] = value;
  }
}

/// Only OS transport is simulated here. ReviewReminderService persistence,
/// evaluator, collection, deck counts and actual review history are real.
final class _NativePort
    implements ReviewReminderNotifications, AndroidReminderSnoozeDelivery {
  bool permission = true;
  int validations = 0;
  int regularPosts = 0;
  int snoozePosts = 0;
  int authorityEpoch = 0;
  bool failInvalidation = false;
  int regularCancels = 0;
  Completer<void>? finalHeld;
  Completer<void>? finalRelease;
  @override
  Future<void> invalidateSnoozeBeforeMutation(
    String profileId,
    ReviewReminderId id,
  ) async {
    if (failInvalidation) throw StateError('Native invalidation failed');
    authorityEpoch++;
  }

  int? holdAt;
  final held = Completer<void>();
  final release = Completer<void>();
  @override
  String get availabilityMessage => 'test native receipt port';
  @override
  Future<ReminderPermission> requestPermission() async =>
      ReminderPermission.granted;
  @override
  Future<void> schedule(String profileId, ReviewReminder reminder) async {}
  @override
  Future<void> cancel(String profileId, ReviewReminderId id) async {
    regularCancels++;
    authorityEpoch++;
  }

  @override
  Future<bool> notificationsEnabled() async => permission;
  @override
  Future<bool> showEvaluated({
    required String profileId,
    required ReviewReminder reminder,
    required int generation,
    required int occurrenceAtMillis,
  }) async {
    regularPosts++;
    return true;
  }

  @override
  Future<ReminderSnoozeResult> validateSnoozed(
    ReviewReminderSnoozeRequest request,
    ReviewReminder reminder,
    int currentGeneration,
  ) async {
    validations++;
    expect(reminder.profileID, request.profileId);
    expect(reminder.id.value, request.reminderId);
    expect(reminder.enabled, isTrue);
    if (validations == holdAt) {
      held.complete();
      await release.future;
    }
    return currentGeneration == request.generation
        ? ReminderSnoozeResult.current
        : ReminderSnoozeResult.reconcilePending;
  }

  @override
  Future<ReminderSnoozeResult> showSnoozedEvaluated(
    ReviewReminderSnoozeRequest request,
    ReviewReminder reminder,
    int currentGeneration, {
    required bool Function() ownerCurrent,
  }) async {
    expect(currentGeneration, request.generation);
    final admitted = authorityEpoch;
    final hold = finalHeld;
    if (hold != null) {
      hold.complete();
      await finalRelease!.future;
    }
    if (!ownerCurrent()) return ReminderSnoozeResult.retry;
    if (admitted != authorityEpoch) return ReminderSnoozeResult.stale;
    snoozePosts++;
    return ReminderSnoozeResult.delivered;
  }
}

Map<String, List<String>> _coldNativeRows(String file) {
  final db = sqlite3.open(file, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    return {
      for (final table in [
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
            db
                .select(
                  table == 'notes'
                      ? 'SELECT *, hex(flds) AS flds_hex, hex(sfld) AS sfld_hex FROM notes'
                      : 'SELECT * FROM $table',
                )
                .map((row) => jsonEncode(Map<String, Object?>.of(row)))
                .toList()
              ..sort(),
    };
  } finally {
    db.close();
  }
}

Map<String, List<int>> _mediaSnapshot(Directory directory) => {
  for (final file in directory.listSync().whereType<File>())
    file.uri.pathSegments.last: file.readAsBytesSync(),
};

void main() {
  test('final snooze delivery serializes against rule mutation and native invalidation fences independent service', () async {
    const profile = ProfileId('snooze-mutation-a');
    final store = _Store();
    final host = _NativePort();
    final first = ReviewReminderService(store, host);
    final second = ReviewReminderService(store, host);
    ReviewReminder rule({bool enabled = true, int hour = 8}) =>
        ReviewReminder.createReviewReminder(
          id: ReviewReminderId(7),
          time: ReviewReminderTime(hour: hour, minute: 0),
          latestNotifTime: BigInt.zero,
          profileID: profile.value,
          enabled: enabled,
          cardTriggerThreshold: ReviewReminderCardTriggerThreshold(1),
          onlyNotifyIfNoReviews: true,
          scope: const GlobalReminderScope(),
        );
    final request = ReviewReminderSnoozeRequest.parse({
      'profileId': profile.value,
      'reminderId': 7,
      'generation': 4,
      'occurrenceAtMillis': 123456,
      'snoozeToken': '00000000-0000-4000-8000-000000000001',
      'snoozeAttempt': 0,
      'snoozeDueAtMillis': 123456,
      'snoozeOriginalDueAtMillis': 123456,
    })!;
    Future<ReminderSnoozeResult> post(ReviewReminder reminder) => first
        .showSnoozedEvaluated(request, reminder, 4, ownerCurrent: () => true);
    await first.save(profile, rule());
    final original = Map<String, String>.of(store.values);
    final originalCancels = host.regularCancels;
    host.failInvalidation = true;
    await expectLater(
      first.save(profile, rule(enabled: false)),
      throwsA(isA<ReminderPersistenceException>()),
    );
    expect(store.values, original);
    expect(host.regularCancels, originalCancels);
    host.failInvalidation = false;
    // The same instance queues Save behind the admitted final post.
    host.finalHeld = Completer<void>();
    host.finalRelease = Completer<void>();
    final admitted = post(rule());
    Future<ReminderPermission?>? queued;
    try {
      await Future.any<void>([
        host.finalHeld!.future,
        admitted.then<void>(
          (_) => throw StateError('Final delivery was not admitted'),
        ),
      ]);
      queued = first.save(profile, rule(enabled: false));
      await Future<void>.value();
      expect(store.values, original);
      expect(host.regularCancels, originalCancels);
    } finally {
      host.finalRelease!.complete();
    }
    expect(await admitted, ReminderSnoozeResult.delivered);
    await queued;
    host.finalHeld = null;
    expect(await post(rule()), ReminderSnoozeResult.stale);
    expect(host.snoozePosts, 1);
    // An independent service does not share the Dart profile queue. Its
    // native invalidation must precede persistence and reject the old claim.
    for (final mutation in ['edit', 'disable', 'delete']) {
      await first.save(profile, rule());
      host.finalHeld = Completer<void>();
      host.finalRelease = Completer<void>();
      final stale = post(rule());
      try {
        await Future.any<void>([
          host.finalHeld!.future,
          stale.then<void>(
            (_) => throw StateError('Final delivery was not admitted'),
          ),
        ]);
        final previous = host.authorityEpoch;
        store.beforeWrite = () =>
            expect(host.authorityEpoch, greaterThan(previous));
        if (mutation == 'delete') {
          await second.delete(profile, rule());
          expect(await second.load(profile), isEmpty);
        } else {
          final changed = rule(enabled: mutation != 'disable', hour: 9);
          await second.save(profile, changed);
          expect(await second.load(profile), [changed]);
        }
        expect(host.authorityEpoch, greaterThan(previous));
      } finally {
        store.beforeWrite = null;
        host.finalRelease!.complete();
      }
      expect(await stale, ReminderSnoozeResult.stale);
      host.finalHeld = null;
      expect(await post(rule()), ReminderSnoozeResult.stale);
      expect(host.snoozePosts, 1);
    }
    await first.save(profile, rule());
    expect(await post(rule()), ReminderSnoozeResult.delivered);
    expect(host.snoozePosts, 2);
  });

  for (final core in [false, true]) {
    test('actual ${core ? 'Native Core' : 'SQLite'} snooze evaluator respects review eligibility and owner', () async {
      final previousPlatform = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final root = await Directory.systemTemp.createTemp(
        'reminder-snooze-evaluator-',
      );
      const profile = ProfileId('reminder-snooze-a');
      const other = ProfileId('reminder-snooze-b');
      final profileStore = _Store();
      final profiles = SharedProfileRuntime(profileStore);
      final host = _NativePort();
      final pendingNative = <Object>{};
      Future<T> trackNative<T>(Future<T> Function() operation) {
        final receipt = Object();
        pendingNative.add(receipt);
        return Future<T>.sync(operation)
            .whenComplete(() => pendingNative.remove(receipt));
      }

      Future<T> stage<T>(String label, Future<T> Function() operation) =>
          trackNative(operation).timeout(
            const Duration(seconds: 12),
            onTimeout: () {
              throw StateError(
                'Native snooze fixture stage incomplete: $label',
              );
            },
          );
      final reminders = ReviewReminderService(profileStore, host);
      final preferences = SharedPreferencesAsync();
      final generationKey = reviewReminderGenerationKey(profile.value, 7);
      final deliveredKey = reviewReminderDeliveredGenerationKey(
        profile.value,
        7,
      );
      final dayKey = '$deliveredKey.local-day';
      // Match the real CoreFlows consuming-export reopen convention:
      // one collection directory with collection.anki2, media and media.db.
      Directory collectionDirectory(ProfileId id) =>
          Directory('${root.path}/${id.value}');
      String collectionFile(ProfileId id) =>
          '${collectionDirectory(id).path}/collection.anki2';
      Directory mediaDirectory(ProfileId id) =>
          Directory('${collectionDirectory(id).path}/media');
      final runtime = CollectionRuntime(
        locationForProfile: (id) async {
          await collectionDirectory(id).create(recursive: true);
          return collectionFile(id);
        },
        coreOwnsCollection: core,
        createCoreBackend: core
            ? (_) => NativeCoreBackendTransport.open(
                initRequest: BackendInit().writeToBuffer(),
              )
            : null,
        openCoreCollectionForProfile: core
            ? (id, backend, location) async {
                final media = await mediaDirectory(id).create(recursive: true);
                await backend.openCollection(
                  collectionPath: location,
                  mediaFolderPath: media.path,
                  mediaDbPath: '${collectionDirectory(id).path}/media.db',
                );
              }
            : null,
        createDriverForProfile: core
            ? null
            : (id) async => CollectionSqliteDriver(
                openDatabase: sqlite3.open,
                mediaStorage: DirectoryCollectionMediaStorage(
                  mediaDirectory(id)..createSync(recursive: true),
                ),
              ),
      );
      final services = AppServices(
        startup: profiles,
        profiles: profiles,
        collections: runtime,
        reviewReminders: reminders,
      );
      final evaluator = const ReviewReminderCoreEvaluator();
      final occurrence = DateTime.now().millisecondsSinceEpoch;
      int generation = 7;
      int token = 0;
      Map<Object?, Object?> regular({int? at}) => {
        'profileId': profile.value,
        'reminderId': 7,
        'generation': generation,
        'occurrenceAtMillis': at ?? occurrence,
      };
      Map<Object?, Object?> snooze({int? gen}) => {
        ...regular(),
        'generation': gen ?? generation,
        'snoozeToken':
            '00000000-0000-4000-8000-${(++token).toString().padLeft(12, '0')}',
        'snoozeAttempt': 0,
        'snoozeDueAtMillis': occurrence,
        'snoozeOriginalDueAtMillis': occurrence,
      };
      ReviewReminder rule({
        int threshold = 1,
        bool noReviews = true,
        bool enabled = true,
        ReviewReminderScope? scope,
      }) => ReviewReminder.createReviewReminder(
        id: ReviewReminderId(7),
        time: ReviewReminderTime(hour: 8, minute: 0),
        latestNotifTime: BigInt.zero,
        profileID: profile.value,
        enabled: enabled,
        cardTriggerThreshold: ReviewReminderCardTriggerThreshold(threshold),
        onlyNotifyIfNoReviews: noReviews,
        scope: scope ?? DeckSpecificReminderScope(BigInt.one),
      );
      Future<void> configure(
        ReviewReminder reminder, {
        bool first = false,
      }) async {
        if (!first) generation++;
        // A real edited reminder retains its scope. The test deliberately
        // switches scope for the missing-deck case, so remove the old exact
        // stored rule before reusing this fixture ID in a different group.
        final saved = await reminders.load(profile);
        expect(saved.length, lessThanOrEqualTo(1));
        if (saved.isNotEmpty && saved.single.scope != reminder.scope) {
          await reminders.delete(profile, saved.single);
          expect(await reminders.load(profile), isEmpty);
        }
        await reminders.save(profile, reminder);
        expect(await reminders.load(profile), [reminder]);
        await preferences.setString(generationKey, '$generation');
      }

      Future<ReviewReminderFireResult> evaluate(
        Map<Object?, Object?> request,
      ) => evaluator.evaluate(
        services,
        request,
        closeCollectionWhenFinished: false,
      );
      late Int64 firstCard;
      late int cutoff;
      Map<String, String> markers = {};
      Future<void> captureMarkers() async {
        markers = {
          deliveredKey: (await preferences.getString(deliveredKey))!,
          dayKey: (await preferences.getString(dayKey))!,
        };
      }

      Future<void> assertMarkers() async {
        for (final entry in markers.entries) {
          expect(await preferences.getString(entry.key), entry.value);
        }
      }

      try {
        await profiles.create(
          profile,
          ProfileName.fromTrustedSource('A'),
          isActive: true,
        );
        await profiles.create(other, ProfileName.fromTrustedSource('B'));
        if (core) {
          await runtime.openCore(profile);
          final actual = CoreCollectionServices(runtime.runCoreServiceMethod);
          final basic = (await actual.getNotetypeIdByName('Basic')).ntid;
          Future<Int64> add(String marker) async {
            final note = await actual.newNote(basic);
            note.fields[0] = marker;
            note.fields[1] = 'answer';
            final id = (await actual.addNote(
              notes.AddNoteRequest(note: note, deckId: Int64.ONE),
            )).noteId;
            return (await actual.cardsOfNote(id)).cids.single;
          }

          firstCard = await add('First actual Core note');
          await add('Second actual Core note');
          final mediaFile = await actual.addMediaFile(
            media.AddMediaFileRequest(
              desiredName: 'snooze-probe.bin',
              data: Uint8List.fromList([1, 8, 11, 43]),
            ),
          );
          expect(mediaFile.val, 'snooze-probe.bin');
          final timing = await actual
              .schedulerTimingToday(); // actual pinned backend method5
          cutoff = previousReminderRollover(timing.nextDayAt.toInt());
          expect(cutoff, lessThan(occurrence));
        } else {
          await runtime.openOrCreate(
            profile,
            callbacks: (storage) =>
                appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
          );
          final storage = runtime.storage!;
          final types = await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          );
          final basic = types.singleWhere((type) => type.name == 'Basic');
          Future<Int64> add(String marker, int random) async {
            final note =
                models.Note.newNote(basic, randomU64: () => BigInt.from(random))
                  ..setField(0, marker)
                  ..setField(1, 'answer');
            await storage.addNoteToDeck(note, Int64.ONE);
            return (await storage.allCardIdsOfNoteInTemplateOrder(note.id))
                .single;
          }

          firstCard = await add('First actual SQLite note', 11);
          await add('Second actual SQLite note', 12);
          cutoff = previousReminderRollover(
            storage.timingTodayForNow(now: DateTime.now()).nextDayAt,
          );
          expect(cutoff, lessThan(occurrence));
        }

        await configure(rule(), first: true);
        expect(await evaluate(regular()), ReviewReminderFireResult.delivered);
        expect(host.regularPosts, 1);
        await preferences.setString(deliveredKey, '$generation:$occurrence');
        await preferences.setString(dayKey, '2026-12-27');
        await captureMarkers();
        expect(await evaluate(regular()), ReviewReminderFireResult.skipped);
        expect(await evaluate(snooze()), ReviewReminderFireResult.delivered);
        expect(host.snoozePosts, 1);
        await assertMarkers();

        // Grade a real native card, or seed genuine SQLite review history.
        // The second unreviewed card remains due, so only the review rule
        // suppresses the otherwise eligible notification.
        final reviewedAt = DateTime.now().millisecondsSinceEpoch;
        if (core) {
          final actual = CoreCollectionServices(runtime.runCoreServiceMethod);
          final states = scheduler.SchedulingStates.fromBuffer(
            await runtime.runCoreServiceMethod(
              CoreCollectionServices.backendSchedulerServiceId,
              23,
              cards.CardId(cid: firstCard).writeToBuffer(),
            ),
          );
          await actual.answerCard(
            scheduler.CardAnswer(
              cardId: firstCard,
              currentState: states.current,
              newState: states.good,
              rating: scheduler.CardAnswer_Rating.GOOD,
              answeredAtMillis: Int64(reviewedAt),
              millisecondsTaken: 1300,
            ),
          );
          final rows = jsonDecode(
            utf8.decode(
              await runtime.runCoreDbCommand(
                Uint8List.fromList(
                  utf8.encode(
                    jsonEncode({
                      'kind': 'query',
                      'sql': 'SELECT revlog.id, cards.did FROM revlog JOIN cards ON revlog.cid=cards.id WHERE revlog.cid=?',
                      'args': [firstCard.toInt()],
                      'first_row_only': false,
                    }),
                  ),
                ),
              ),
            ),
          ) as List;
          expect(rows, hasLength(1));
          expect((rows.single as List)[0], greaterThan(cutoff));
          expect((rows.single as List)[1], 1);
        } else {
          runtime.storage!.revlog.addRevlogEntry(
            models.RevlogEntry(
              id: models.RevlogId(Int64(reviewedAt)),
              cardId: firstCard,
              buttonChosen: 3,
              interval: 4,
            ),
          );
          expect(
            await runtime.storage!.queryExists(
              'SELECT 1 FROM revlog JOIN cards ON revlog.cid=cards.id WHERE revlog.id > $cutoff AND cards.did = 1',
            ),
            isTrue,
          );
        }
        expect(
          await evaluate(regular(at: occurrence + 1)),
          ReviewReminderFireResult.skipped,
        );
        expect(await evaluate(snooze()), ReviewReminderFireResult.skipped);
        expect(host.regularPosts, 1);
        expect(host.snoozePosts, 1);
        await assertMarkers();

        await configure(rule(noReviews: false));
        expect(await evaluate(snooze()), ReviewReminderFireResult.delivered);
        expect(host.snoozePosts, 2);
        await configure(rule(noReviews: false, threshold: 999));
        expect(await evaluate(snooze()), ReviewReminderFireResult.skipped);
        await configure(
          rule(
            noReviews: false,
            scope: DeckSpecificReminderScope(BigInt.from(999999)),
          ),
        );
        expect(await evaluate(snooze()), ReviewReminderFireResult.skipped);
        await configure(rule(noReviews: false, enabled: false));
        expect(await evaluate(snooze()), ReviewReminderFireResult.stale);
        await reminders.delete(profile, rule(noReviews: false, enabled: false));
        expect(await reminders.load(profile), isEmpty);
        expect(await evaluate(snooze()), ReviewReminderFireResult.stale);
        await configure(rule(noReviews: false));
        host.permission = false;
        expect(await evaluate(snooze()), ReviewReminderFireResult.skipped);
        host.permission = true;
        expect(
          await evaluate(snooze(gen: generation - 1)),
          ReviewReminderFireResult.reconcilePending,
        );
        expect(host.snoozePosts, 2);
        await assertMarkers();

        // Final native admission held while the same real profile lifecycle
        // rotates. The old evaluation cannot repaint/post a new owner.
        host.holdAt = host.validations + 2;
        final pending = evaluate(snooze());
        try {
          await Future.any<void>([
            host.held.future,
            pending.then<void>(
              (_) => throw StateError('Final snooze admission was not reached'),
            ),
          ]);
          await runtime.switchProfile(profile, () async {});
        } finally {
          host.release.complete();
        }
        expect(await pending, ReviewReminderFireResult.retry);
        expect(host.snoozePosts, 2);
        await profiles.persistActiveProfile(other);
        expect(await evaluate(snooze()), ReviewReminderFireResult.stale);
        await profiles.persistActiveProfile(profile);
        await assertMarkers();

        if (core) {
          // A real consuming COLPKG export does not rotate the common
          // lifecycle or replace the Core transport. Only its advisory epoch
          // changes. An old final callback must not claim a snooze afterward.
          await runtime.close();
          final beforeExport = _coldNativeRows(collectionFile(profile));
          final originalMedia = _mediaSnapshot(mediaDirectory(profile));
          expect(originalMedia['snooze-probe.bin'], [1, 8, 11, 43]);
          await runtime.openCore(profile);
          expect(runtime.coreAdvisoryReady, isTrue);
          final backend = runtime.coreBackend;
          final lifecycle = runtime.pendingCollectionLifecycle;
          final epoch = runtime.coreAdvisoryEpoch;
          host.finalHeld = Completer<void>();
          host.finalRelease = Completer<void>();
          final oldEvaluation = trackNative(() => evaluate(snooze()));
          ReviewReminderFireResult? oldResult;
          try {
            await Future.any<void>([
              host.finalHeld!.future,
              oldEvaluation.then<void>(
                (_) =>
                    throw StateError('Final Core snooze callback not reached'),
              ),
            ]).timeout(const Duration(seconds: 12));
            final exported = stage(
              'actual consuming Core export',
              () => CoreCollectionFlows(runtime)
                  .exportCollectionPackage(includeMedia: true, legacy: false),
            );
            // Attach the actual export receipt observer before any assertion
            // which could otherwise leave its exception unhandled.
            final rejectedWhilePending = !runtime.coreAdvisoryReady;
            final exportedBytes = await exported;
            expect(rejectedWhilePending, isTrue);
            expect(exportedBytes, isNotEmpty);
            expect(runtime.coreBackend, same(backend));
            expect(runtime.pendingCollectionLifecycle, same(lifecycle));
            expect(runtime.coreAdvisoryEpoch, isNot(same(epoch)));
            expect(runtime.coreAdvisoryReady, isTrue);
          } finally {
            host.finalRelease!.complete();
            oldResult = await oldEvaluation.timeout(
              const Duration(seconds: 12),
            );
            host.finalHeld = null;
          }
          expect(oldResult, ReviewReminderFireResult.retry);
          expect(host.snoozePosts, 2);
          expect(host.regularPosts, 1);
          await assertMarkers();
          await runtime.close();
          final afterExport = _coldNativeRows(collectionFile(profile));
          // The consuming export itself may legitimately change col/config.
          // Assert the exact other physical tables plus media bytes are
          // unchanged, then establish the legitimate new full baseline.
          for (final table in beforeExport.keys.where(
            (table) => table != 'col' && table != 'config',
          )) {
            expect(afterExport[table], beforeExport[table], reason: table);
          }
          expect(_mediaSnapshot(mediaDirectory(profile)), originalMedia);
          await runtime.openCore(profile);
          expect(await evaluate(snooze()), ReviewReminderFireResult.delivered);
          expect(host.snoozePosts, 3);
          expect(host.regularPosts, 1);
          await assertMarkers();
          await runtime.close();
          expect(_coldNativeRows(collectionFile(profile)), afterExport);
          expect(_mediaSnapshot(mediaDirectory(profile)), originalMedia);
        }
      } finally {
        if (!host.release.isCompleted) host.release.complete();
        final lastRelease = host.finalRelease;
        if (lastRelease != null && !lastRelease.isCompleted) {
          lastRelease.complete();
        }
        try {
          if (pendingNative.isEmpty) {
            await runtime.close();
            await root.delete(recursive: true);
          } else {
            throw StateError(
              'Native snooze fixture retained: an admitted operation is unconfirmed',
            );
          }
        } finally {
          SharedPreferencesAsyncPlatform.instance = previousPlatform;
        }
      }
    });
  }
}
