/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/card_browser_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_app/import_file.dart' show ImportFile, ImportFilePicker;
import 'package:anki_dart/deck_picker.dart'
    show
        DeckPickerExportDeckRequest,
        DeckPickerExportFormat,
        DeckPickerExportOptions;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data' as apkg_data show Uint8List;

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/database_check_capacity_android.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart'
    show DeckPickerDeck, DeckPickerScreen;
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:anki_app/study_preferences.dart';
import 'package:anki_app/profile_manager.dart';
import 'package:anki_app/shared_profile_runtime.dart';
import 'package:anki_app/review_reminder_background.dart';
import 'package:anki_app/review_reminder_notifications.dart';
import 'package:anki_app/review_reminder_service.dart';
import 'package:anki_dart/anki_dart.dart'
    show ReviewReminder, ReviewReminderId, ReviewReminderTime;
import 'package:anki_backend_protocol/anki/backend.pb.dart' show BackendInit;
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as deck_config;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/import_export.pb.dart' as core_io;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

// The Flutter Linux integration test and runner share one native process.
// Hold a real SQLite rollback-journal lock and inspect from another process,
// never from a second descriptor in this app. python3 is a Linux CI test
// dependency only, not used by the app or by non-Linux journeys.
Future<void> _expectLinuxCapacityPreservesSqliteLock(
  File file,
  Future<Map<String, int>?> Function() measure,
) async {
  Future<String> observer() async {
    const script = '''
import pathlib
import sqlite3
import sys

uri = pathlib.Path(sys.argv[1]).as_uri() + '?mode=ro'
try:
    with sqlite3.connect(uri, uri=True, timeout=0) as db:
        db.execute('SELECT count(*) FROM sqlite_schema').fetchone()
    print('readable')
except sqlite3.OperationalError as error:
    if getattr(error, 'sqlite_errorcode', None) not in (5, 6):
        raise
    print('blocked')
''';
    final result = await Process.run(
      'python3',
      ['-c', script, file.path],
    ).timeout(const Duration(seconds: 10));
    expect(result.exitCode, 0, reason: result.stderr.toString());
    return result.stdout.toString().trim();
  }

  final connection = sqlite3.open(file.path);
  try {
    final mode = connection.select('PRAGMA journal_mode = DELETE');
    expect(mode.single.columnAt(0), 'delete');
    connection.execute('BEGIN EXCLUSIVE');
    try {
      expect(await observer(), 'blocked');
      final capacity = await measure();
      expect(capacity?['collectionBytes'], await file.length());
      expect(await observer(), 'blocked');
    } finally {
      connection.execute('ROLLBACK');
    }
    expect(await observer(), 'readable');
  } finally {
    connection.close();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Android reminder profile store and production native snooze bridge reject an unarmed receipt',
    (tester) async {
      if (!Platform.isAndroid) return;
      final result = await tester.runAsync(() async {
        final repository = SharedProfileRuntime(
          SharedPreferencesKeyValueStore(SharedPreferencesAsync()),
        );
        final profile = (await ProfileManager(
          repository,
        ).initializeActiveProfile()).active!.id;
        final support = await getApplicationSupportDirectory();
        final file = File(path.join(support.path, 'profiles.sqlite3'));
        expect(await file.exists(), isTrue);
        final before = await file.readAsBytes();
        const channel = MethodChannel('net.anki/review_reminders_background');
        Future<bool?> verify(String directory, String id) =>
            channel.invokeMethod<bool>('verifySnoozeProfileStore', {
              'profileSupportDirectory': directory,
              'profileId': id,
            });
        expect(await verify(support.path, profile.value), isTrue);
        expect(
          await verify(
            path.join(support.path, 'wrong-directory'),
            profile.value,
          ),
          isFalse,
        );
        expect(await verify(support.path, '${profile.value}-wrong'), isFalse);
        expect(await file.readAsBytes(), before);

        // A real Android adapter registers the ordinary alarm against the exact
        // actual profile store and posts an eligible notification. A fabricated
        // snooze token cannot bypass its normal day marker in the native bridge.
        final preferences = SharedPreferencesAsync();
        var id =
            0x3f000000 | (DateTime.now().millisecondsSinceEpoch & 0x00ffffff);
        while (await preferences.getString(
              reviewReminderGenerationKey(profile.value, id),
            ) !=
            null) {
          id++;
        }
        final generationKey = reviewReminderGenerationKey(profile.value, id);
        final deliveredKey = reviewReminderDeliveredGenerationKey(
          profile.value,
          id,
        );
        final dayKey = '$deliveredKey.local-day';
        final adapter = LocalReviewReminderNotifications();
        final reminder = ReviewReminder.createReviewReminder(
          id: ReviewReminderId(id),
          time: ReviewReminderTime(hour: 8, minute: 0),
          latestNotifTime: BigInt.zero,
          profileID: profile.value,
        );
        try {
          expect(await adapter.notificationsEnabled(), isTrue);
          await adapter.schedule(profile.value, reminder);
          final generation = int.parse(
            (await preferences.getString(generationKey))!,
          );
          final occurrence = DateTime.now().millisecondsSinceEpoch;
          expect(
            await adapter.showEvaluated(
              profileId: profile.value,
              reminder: reminder,
              generation: generation,
              occurrenceAtMillis: occurrence,
            ),
            isTrue,
          );
          final day = await preferences.getString(dayKey);
          final delivered = await preferences.getString(deliveredKey);
          expect(day, isNotNull);
          expect(delivered, '$generation:$occurrence');
          final fabricated = ReviewReminderSnoozeRequest.parse({
            'profileId': profile.value,
            'reminderId': id,
            'generation': generation,
            'occurrenceAtMillis': occurrence,
            'snoozeToken': '00000000-0000-4000-8000-000000000001',
            'snoozeAttempt': 0,
            'snoozeDueAtMillis': occurrence,
            'snoozeOriginalDueAtMillis': occurrence,
          })!;
          expect(
            await adapter.validateSnoozed(fabricated, reminder, generation),
            ReminderSnoozeResult.stale,
          );
          expect(
            await adapter.showSnoozedEvaluated(
              fabricated,
              reminder,
              generation,
              // Deliberately admit the controlled owner: the real native
              // bridge must reject the fabricated token, not this callback.
              ownerCurrent: () => true,
            ),
            ReminderSnoozeResult.stale,
          );
          expect(await preferences.getString(deliveredKey), delivered);
          expect(await preferences.getString(dayKey), day);
          expect(await file.readAsBytes(), before);
        } finally {
          await adapter.cancel(profile.value, reminder.id);
          await preferences.remove(generationKey);
          await preferences.remove(deliveredKey);
          await preferences.remove(dayKey);
        }
        return true;
      });
      expect(result, isTrue);
    },
  );

  testWidgets('COLPKG cancel leaves both profiles intact after reopen', (
    tester,
  ) => _runRejectedColpkgJourney(tester, confirm: false));

  testWidgets(
    'invalid COLPKG confirmed from menu leaves active collection usable after reopen',
    (tester) => _runRejectedColpkgJourney(tester, confirm: true),
  );

  testWidgets(
    'valid media-bearing COLPKG replaces selected collection and restores study state after reopen',
    _runValidColpkgJourney,
  );

  testWidgets(
    'committed media-bearing COLPKG reopens after DeckPicker reentry without importing again',
    (tester) => _runValidColpkgJourney(tester, failFirstReopen: true),
  );

  testWidgets(
    'switch after a real COLPKG commit never offers to import again',
    (tester) => _runValidColpkgJourney(
      tester,
      failFirstReopen: true,
      switchBeforeFailedReopen: true,
    ),
  );

  testWidgets('Android/Linux capacity reads the active disposable Core database', (
    tester,
  ) async {
    if (!Platform.isAndroid && !Platform.isLinux) return;
    await tester.runAsync(() async {
      final profile = ProfileId(
        'capacity-acceptance-${DateTime.now().microsecondsSinceEpoch}',
      );
      final key = collectionProfileKey(profile);
      final support = await getApplicationSupportDirectory();
      final directory = Directory('${support.path}/collections/$key');
      expect(await directory.exists(), isFalse);
      final db = File('${directory.path}/collection.anki2');
      final runtime = await createPlatformCollectionRuntime();
      const channel = MethodChannel('net.anki/collection_capacity');

      Future<Map<String, int>?> readRawKey(String key) =>
          channel.invokeMapMethod<String, int>(
            'readActiveProfileCapacity',
            Platform.isLinux
                ? <apkg_data.Uint8List>[
                    apkg_data.Uint8List.fromList(utf8.encode(key)),
                    apkg_data.Uint8List.fromList(
                      utf8.encode(
                        path.join(
                          support.path,
                          'collections',
                          key,
                          'collection.anki2',
                        ),
                      ),
                    ),
                  ]
                : key,
          );

      try {
        expect(await readAndroidCollectionVolumeCapacity(runtime), isNull);
        expect(await readRawKey('../$key'), isNull);
        if (Platform.isLinux) {
          final malformedKey = apkg_data.Uint8List.fromList(
            utf8.encode('$key\u0000suffix'),
          );
          final validPath = apkg_data.Uint8List.fromList(
            utf8.encode(db.path),
          );
          expect(
            await channel.invokeMapMethod<String, int>(
              'readActiveProfileCapacity',
              <apkg_data.Uint8List>[malformedKey, validPath],
            ),
            isNull,
          );
        }
        expect(await readRawKey(key), isNull);
        await runtime.openCore(profile);
        // Linux Core shares the process; opening and closing a second
        // collection descriptor to inspect bytes could release SQLite locks.
        final androidBytes = Platform.isAndroid ? await db.readAsBytes() : null;
        final beforeSize = await db.length();
        expect(beforeSize, greaterThan(0));
        if (Platform.isLinux) {
          expect(
            await channel.invokeMapMethod<String, int>(
              'readActiveProfileCapacity',
              <apkg_data.Uint8List>[
                apkg_data.Uint8List.fromList(utf8.encode(key)),
                apkg_data.Uint8List.fromList(
                  utf8.encode('${db.path}.not-the-active-collection'),
                ),
              ],
            ),
            isNull,
          );
        }
        final measurement = await readAndroidCollectionVolumeCapacity(runtime);
        expect(measurement, isNotNull);
        expect(measurement!.collectionBytes, beforeSize);
        expect(
          measurement.availableBytes,
          Platform.isLinux ? greaterThanOrEqualTo(0) : greaterThan(0),
        );
        if (androidBytes != null) {
          expect(await db.readAsBytes(), androidBytes);
        } else {
          expect(await db.length(), beforeSize);
        }
        await runtime.close();
        expect(await readAndroidCollectionVolumeCapacity(runtime), isNull);
        if (Platform.isLinux) {
          await _expectLinuxCapacityPreservesSqliteLock(db, () => readRawKey(key));
        }

        // A directory or a symlink at the canonical collection filename isn't
        // a database file for which we can report trusted capacity.
        final sibling = File('${directory.path}/isolated-probe-target');
        await db.rename(sibling.path);
        await Directory(db.path).create();
        expect(await readRawKey(key), isNull);
        await Directory(db.path).delete();
        await Link(db.path).create(sibling.path);
        expect(await readRawKey(key), isNull);
        expect(await sibling.readAsBytes(), isNotEmpty);
        if (Platform.isLinux) {
          await Link(db.path).delete();
          await sibling.rename(db.path);
          await runtime.openCore(profile);
          final reopened = await readAndroidCollectionVolumeCapacity(runtime);
          expect(reopened?.collectionBytes, await db.length());
          await runtime.close();
          final saved = await db.readAsBytes();
          expect(saved, isNotEmpty);

          // The redirected directory really holds the original database.
          // A missing file at the target would not test directory no-follow.
          final siblingDirectory = Directory('${directory.path}-target');
          await directory.rename(siblingDirectory.path);
          await Link(directory.path).create(siblingDirectory.path);
          final target = File(
            path.join(siblingDirectory.path, 'collection.anki2'),
          );
          expect(await target.readAsBytes(), saved);
          expect(await readRawKey(key), isNull);
          expect(await target.readAsBytes(), saved);
          await Link(directory.path).delete();
          await siblingDirectory.rename(directory.path);
        }
      } finally {
        await runtime.close();
        final siblingDirectory = Directory('${directory.path}-target');
        if (Platform.isLinux) {
          final fixtureLink = Link(directory.path);
          if (await fixtureLink.exists()) await fixtureLink.delete();
          if (await siblingDirectory.exists()) {
            await siblingDirectory.delete(recursive: true);
          }
        }
        if (await directory.exists()) await directory.delete(recursive: true);
      }
    });
  });

  testWidgets('Android/Linux maintenance menu probes the active Core database', (
    tester,
  ) async {
    if (!Platform.isAndroid && !Platform.isLinux) return;
    final profile = ProfileId(
      'capacity-menu-acceptance-${DateTime.now().microsecondsSinceEpoch}',
    );
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    CollectionRuntime? openedRuntime;
    Directory? directory;
    try {
      await tester.runAsync(() async {
        final support = await getApplicationSupportDirectory();
        final key = collectionProfileKey(profile);
        final fixture = Directory('${support.path}/collections/$key');
        expect(await fixture.exists(), isFalse);
        directory = await fixture.create(recursive: true);
        openedRuntime = await createPlatformCollectionRuntime();
        await openedRuntime!.openCore(profile);
      });
      final runtime = openedRuntime!;
      final db = File('${directory!.path}/collection.anki2');
      final expected = await tester.runAsync(() async {
        final measured = await readAndroidCollectionVolumeCapacity(runtime);
        expect(measured, isNotNull);
        expect(measured!.collectionBytes, await db.length());
        expect(measured.availableBytes, greaterThanOrEqualTo(0));
        return measured;
      });
      final repository = CollectionDeckPickerRepository(runtime);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DeckPickerScreen(
            repository: repository,
            profileId: profile.value,
          ),
        ),
      );
      final strings = AppLocalizations.of(
        tester.element(find.byType(DeckPickerScreen)),
      )!;
      final menu = find
          .byKey(const ValueKey('deck-picker-maintenance-menu'))
          .hitTestable();
      await _pumpUntil(tester, () => menu.evaluate().isNotEmpty);
      await tester.tap(menu);
      final maintenanceItem = find.byWidgetPredicate(
        (widget) =>
            widget is PopupMenuItem<String> &&
            widget.value == 'check-database' &&
            widget.enabled,
      );
      final item = find
          .descendant(
            of: maintenanceItem,
            matching: find.text(strings.checkDatabase),
          )
          .hitTestable();
      await _pumpUntil(tester, () => item.evaluate().isNotEmpty);
      await tester.tap(item);
      final confirmation = find.text(strings.databaseCheckConfirmation);
      await _pumpUntil(tester, () => confirmation.evaluate().isNotEmpty);
      await tester.tap(find.widgetWithText(FilledButton, strings.ok));

      final actual = expected!;
      final enough =
          BigInt.from(actual.availableBytes) >=
          BigInt.from(actual.collectionBytes) * BigInt.two;
      final warning = find.byKey(
        const ValueKey('database-check-capacity-warning'),
      );
      final close = find.widgetWithText(TextButton, strings.close);
      await _pumpUntil(
        tester,
        () => warning.evaluate().isNotEmpty || close.evaluate().isNotEmpty,
      );
      if (!enough) {
        // Respect the emulator's actual capacity. In particular, a default
        // repository that never reaches Android would instead show unknown.
        expect(warning, findsOneWidget);
        expect(
          find.descendant(
            of: warning,
            matching: find.textContaining('bytes are available on this volume.'),
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, strings.cancel));
        await tester.pumpAndSettle();
        expect(warning, findsNothing);
      } else {
        // Falling back to unknown would show the second confirmation here.
        expect(warning, findsNothing);
        expect(close, findsOneWidget);
        expect(
          find.text(strings.databaseCheckFailed(strings.tryAgain)),
          findsNothing,
        );
        expect(find.text(strings.databaseCheckCorrupt), findsNothing);
        await tester.tap(close);
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      try {
        await tester.runAsync(() async {
          await openedRuntime?.close();
          final root = directory;
          if (root != null && await root.exists()) {
            await root.delete(recursive: true);
          }
        });
      } finally {
        SharedPreferencesAsyncPlatform.instance = previousPreferences;
      }
    }
  });


  testWidgets('A01-03 real host rapid deck collapse parity and cold state', (
    tester,
  ) async {
    const profile = ProfileId('platform-rapid-collapse');
    const parent = 'A Parent';
    const middle = 'A Middle';
    const leaf = 'A Leaf';
    const control = 'B Control';
    const child = 'B Child';
    const parentPath = parent;
    const middlePath = '$parent::$middle';
    const leafPath = '$middlePath::$leaf';
    const controlPath = control;
    const childPath = '$control::$child';
    final previous = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    Directory? root;
    late _HostCollapseTrace trace;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => path.join(root!.path, 'collection.anki2'),
      coreOwnsCollection: true,
      createCoreBackend: (_) async => trace = _HostCollapseTrace(
        await NativeCoreBackendTransport.open(
          initRequest: BackendInit().writeToBuffer(),
        ),
      ),
      openCoreCollectionForProfile: (_, backend, location) async {
        final media = await Directory(path.join(root!.path, 'media'))
            .create(recursive: true);
        await backend.openCollection(
          collectionPath: location,
          mediaFolderPath: media.path,
          mediaDbPath: path.join(root!.path, 'media.db'),
        );
      },
    );
    final repository = CollectionDeckPickerRepository(runtime);
    final services = CoreCollectionServices(runtime.runCoreServiceMethod);
    final ids = <String, Int64>{};
    final strings = AppLocalizationsEn();
    final refreshes = <int>[];
    final pending = <Object>{};
    (Object, StackTrace)? primary;
    Completer<void>? release;

    Future<void> until(String stage, bool Function() ready) async {
      final clock = Stopwatch()..start();
      while (!ready() && clock.elapsed < const Duration(seconds: 30)) {
        await tester.pump(const Duration(milliseconds: 16));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
      }
      if (!ready()) throw TimeoutException('A01-03 host: $stage');
    }

    Future<T> real<T>(String stage, Future<T> Function() work) async {
      final token = Object();
      pending.add(token);
      late T value;
      var done = false;
      (Object, StackTrace)? failure;
      final started = await tester.runAsync(() async {
        unawaited(
          Future<T>.sync(work).then<void>(
            (result) {
              value = result;
              done = true;
              pending.remove(token);
            },
            onError: (Object error, StackTrace stack) {
              failure = (error, stack);
              done = true;
              pending.remove(token);
            },
          ),
        );
        return true;
      });
      if (started != true) throw StateError('A01-03 host admission: $stage');
      await until(stage, () => done);
      if (failure case final error?) {
        Error.throwWithStackTrace(error.$1, error.$2);
      }
      return value;
    }

    Iterable<DeckPickerDeck> flatten(Iterable<DeckPickerDeck> values) sync* {
      for (final value in values) {
        yield value;
        yield* flatten(value.children);
      }
    }

    Int64 id(String name) => ids[name]!;
    Finder row(String name) =>
        find.byKey(ValueKey('deck-row-${id(name).toInt()}'));
    Finder action(String name, bool collapsed) => find.byWidgetPredicate(
      (widget) => widget is IconButton &&
          widget.tooltip == (collapsed
              ? strings.expandDeck(name)
              : strings.collapseDeck(name)),
    );
    bool ready(String name, bool collapsed) =>
        action(name, collapsed).evaluate().length == 1 &&
        tester.widget<IconButton>(action(name, collapsed)).onPressed != null &&
        ModalRoute.of(tester.element(action(name, collapsed)))?.isCurrent == true;

    bool viewReady(
      Map<String, bool> expected,
      Map<String, VoidCallback>? previous,
    ) {
      if (!ready(parent, expected[parent]!) ||
          !ready(control, expected[control]!) ||
          action(parent, !expected[parent]!).evaluate().isNotEmpty ||
          action(control, !expected[control]!).evaluate().isNotEmpty ||
          row(middlePath).evaluate().length != (expected[parent]! ? 0 : 1) ||
          row(leafPath).evaluate().length != (expected[parent]! ? 0 : 1) ||
          row(childPath).evaluate().length != (expected[control]! ? 0 : 1) ||
          find.byType(CircularProgressIndicator).evaluate().isNotEmpty) {
        return false;
      }
      return previous == null ||
          [parent, control].every((name) => !identical(
            tester.widget<IconButton>(action(name, expected[name]!)).onPressed,
            previous[name],
          ));
    }

    String viewDiagnostic(Map<String, bool> expected, String stage) =>
        'stage=$stage expected=$expected '
        'loader=${find.byType(CircularProgressIndicator).evaluate().length} '
        'controls=${[parent, control].map((name) =>
            [name, action(name, true).evaluate().length,
              action(name, false).evaluate().length,
              ready(name, expected[name]!)]).toList()} '
        'refreshes=$refreshes dispatches=${trace.dispatches} writes=${trace.writes}';

    Future<void> verifyView(
      Map<String, bool> expected, {
      Map<String, VoidCallback>? previous,
      required String stage,
    }) async {
      final observed = await real('real Core state after actual actions', () async {
        final result = <String, decks.Deck>{};
        for (final name in [...expected.keys, middlePath]) {
          final deck = await services.getDeck(id(name));
          deck.freeze();
          result[name] = deck;
        }
        return Map<String, decks.Deck>.unmodifiable(result);
      });
      for (final name in expected.keys) {
        final deck = observed[name]!;
        expect(deck.id, id(name));
        expect(deck.common.studyCollapsed, expected[name]);
      }
      expect(observed[middlePath]!.id, id(middlePath));
      expect(observed[middlePath]!.common.studyCollapsed, isFalse);

      // An even burst can leave the old rendered labels unchanged while its
      // real refresh is still pending. Observe a fresh callback and two
      // consecutive actual frames only after the actual Core read completes.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      var stable = 0;
      final clock = Stopwatch()..start();
      try {
        while (stable < 2 && clock.elapsed < const Duration(seconds: 30)) {
          await tester.pump(const Duration(milliseconds: 16));
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 10)),
          );
          stable = viewReady(expected, previous) ? stable + 1 : 0;
        }
        if (stable < 2) {
          throw TimeoutException('A01-03 host refreshed controls: $stage');
        }
      } catch (_) {
        debugPrint('A01-03 host refresh diagnostic ${viewDiagnostic(expected, stage)} '
            'actual=${observed.map((name, deck) =>
                MapEntry(name, (deck.id, deck.common.studyCollapsed)))}');
        rethrow;
      }
      expect(action(parent, !expected[parent]!), findsNothing);
      expect(action(control, !expected[control]!), findsNothing);
      expect(row(middlePath), expected[parent]! ? findsNothing : findsOneWidget);
      expect(row(leafPath), expected[parent]! ? findsNothing : findsOneWidget);
      expect(row(childPath), expected[control]! ? findsNothing : findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(viewReady(expected, previous), isTrue);
    }

    Future<void> mount(Map<String, bool> expected) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DeckPickerScreen(
            repository: repository,
            profileId: profile.value,
            onDeckDataChanged: () async {
              refreshes.add(trace.writes.length);
            },
          ),
        ),
      );
      await verifyView(expected, stage: 'mount actual current profile');
    }

    try {
      final seeded = await real('seed actual disposable Core collection', () async {
        root = await Directory.systemTemp.createTemp('anki-host-collapse-');
        await runtime.openCore(profile);
        for (final name in [
          parentPath, middlePath, leafPath, controlPath, childPath,
        ]) {
          await repository.createDeck(name);
        }
        final initial = flatten(await repository.loadDecks()).toList();
        final initialIds = <String, Int64>{};
        for (final name in [parentPath, middlePath, leafPath, controlPath, childPath]) {
          final deck = initial.singleWhere((deck) => deck.name == name);
          initialIds[name] = deck.exactId!;
          if (deck.children.isNotEmpty && deck.collapsed) {
            await repository.toggleDeckExpand(deck.id);
          }
        }
        final configured = List<DeckPickerDeck>.unmodifiable(
          flatten(await repository.loadDecks()),
        );
        final opened = runtime.openProfileId;
        final actualOwner = runtime.coreOwnsCollection &&
            runtime.isOpenFor(profile) &&
            identical(runtime.coreBackend, trace);
        File(path.join(root!.path, 'media', 'collapse-control.bin'))
            .writeAsBytesSync([0, 4, 17, 255]);
        await runtime.flushPendingWrites();
        await runtime.close();
        return (
          ids: Map<String, Int64>.unmodifiable(initialIds),
          configured: configured,
          profile: opened,
          owner: actualOwner,
        );
      });
      expect(seeded.profile, profile);
      expect(seeded.owner, isTrue);
      expect(runtime.openProfileId, isNull);
      ids.addAll(seeded.ids);
      expect(ids.values.toSet(), hasLength(ids.length));
      for (final name in ids.keys) {
        expect(seeded.configured.singleWhere((deck) => deck.name == name).exactId,
            id(name));
      }
      expect(seeded.configured.singleWhere((deck) => deck.name == parentPath).collapsed, isFalse);
      expect(seeded.configured.singleWhere((deck) => deck.name == middlePath).collapsed, isFalse);
      expect(seeded.configured.singleWhere((deck) => deck.name == controlPath).collapsed, isFalse);
      final before = _hostCollapseRaw(path.join(root!.path, 'collection.anki2'));
      final expected = {parent: false, control: false};
      await real('reopen seeded Core', () => runtime.openCore(profile));
      await mount(expected);
      for (final names in [
        [parent],
        [parent, parent],
        [parent, parent, parent],
        [control, parent, control],
      ]) {
        final starting = Map<String, bool>.of(expected);
        expect(viewReady(starting, null), isTrue,
            reason: viewDiagnostic(starting, 'before group $names'));
        final previousCallbacks = {
          for (final name in [parent, control])
            name: tester.widget<IconButton>(action(name, starting[name]!)).onPressed!,
        };
        final writes = <(Int64, bool)>[];
        final writeStart = trace.writes.length;
        final dispatchStart = trace.dispatches.length;
        final refreshStart = refreshes.length;
        release = Completer<void>();
        trace
          ..gate = release
          ..held = false
          ..targets = {id(parent), id(control)};
        final delivered = <String>[];
        for (final name in names) {
          final controlFinder = action(name, starting[name]!);
          expect(ready(name, starting[name]!), isTrue,
              reason: viewDiagnostic(starting, 'group $names before tap $name'));
          await tester.ensureVisible(controlFinder);
          await tester.pump();
          expect(controlFinder.hitTestable(), findsOneWidget);
          await tester.tap(controlFinder);
          delivered.add(name);
          await tester.pump();
          if (delivered.length == 1) {
            // Delegate already returned a genuine disk-owner GetDeck reply;
            // do not let the first write/reload run before the remaining taps.
            await until('first actual GetDeck held', () => trace.held);
          }
          expect(trace.dispatches.length, dispatchStart);
          expect(refreshes.length, refreshStart);
          expected[name] = !expected[name]!;
          writes.add((id(name), expected[name]!));
        }
        expect(delivered, names);
        release.complete();
        await until('all actual reviewer collapse acknowledgements and final refresh',
            () => trace.writes.length >= writeStart + names.length &&
                refreshes.skip(refreshStart).any((count) =>
                    count >= writeStart + names.length));
        await verifyView(expected, previous: previousCallbacks, stage: 'after group $names');
        expect(trace.dispatches.sublist(dispatchStart), writes);
        expect(trace.writes.sublist(writeStart), writes);
        debugPrint('A01-03 real host burst=$names writes=$writes state=$expected');
        trace.targets = {};
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await real('actual cold close', runtime.close);
      expect(runtime.openProfileId, isNull);
      final cold = _hostCollapseRaw(path.join(root!.path, 'collection.anki2'));
      _expectHostCollapseRaw(before, cold, {
        id(parent): expected[parent]!,
        id(control): expected[control]!,
      });
      expect(
        File(path.join(root!.path, 'media', 'collapse-control.bin')).readAsBytesSync(),
        [0, 4, 17, 255],
      );
      await real('actual cold reopen', () => runtime.openCore(profile));
      await mount(expected);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await real('final actual close', runtime.close);
      expect(_hostCollapseRaw(path.join(root!.path, 'collection.anki2')), cold);
      expect(tester.takeException(), isNull);
      debugPrint('A01-03 real host rapid collapse and physical cold state passed');
    } catch (error, stack) {
      primary = (error, stack);
      rethrow;
    } finally {
      if (release != null && !release.isCompleted) release.complete();
      try {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        if (pending.isEmpty) {
          await real('bounded fixture close', runtime.close);
          expect(runtime.openProfileId, isNull);
          if (primary == null) root?.deleteSync(recursive: true);
        }
      } catch (error, stack) {
        if (primary == null) {
          primary = (error, stack);
          rethrow;
        }
        debugPrint('Secondary A01-03 host cleanup: ${error.runtimeType}');
      } finally {
        try {
          SharedPreferencesAsyncPlatform.instance = previous;
        } catch (error) {
          if (primary == null) rethrow;
          debugPrint('Secondary A01-03 host preference reset: ${error.runtimeType}');
        }
      }
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('real host deck search restores collapsed and expanded paths', (
    tester,
  ) async {
    const profile = ProfileId('platform-deck-search-acceptance');
    const parentName = 'A01 A Parent';
    const middleName = 'Middle Branch';
    const targetName = 'Exact Needle';
    const siblingName = 'Sibling Decoy';
    const controlName = 'A01 B Control';
    const controlChildName = 'Control Leaf';
    const parentPath = parentName;
    const middlePath = '$parentPath::$middleName';
    const targetPath = '$middlePath::$targetName';
    const siblingPath = '$parentPath::$siblingName';
    const controlPath = controlName;
    const controlChildPath = '$controlPath::$controlChildName';
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    Directory? root;
    final runtime = _acceptanceRuntime(() => root!);
    final repository = CollectionDeckPickerRepository(runtime);
    final ids = <String, int>{};
    List<DeckPickerDeck> flatten(List<DeckPickerDeck> decks) => [
      for (final deck in decks) ...[deck, ...flatten(deck.children)],
    ];
    Future<void> verifyStoredStates() async {
      final decks = flatten(await repository.loadDecks());
      expect(decks.length, greaterThanOrEqualTo(10));
      for (final entry in ids.entries) {
        expect(
          decks.singleWhere((deck) => deck.name == entry.key).id,
          entry.value,
        );
      }
      expect(
        decks.singleWhere((deck) => deck.name == parentPath).collapsed,
        isTrue,
      );
      expect(
        decks.singleWhere((deck) => deck.name == controlPath).collapsed,
        isFalse,
      );
    }

    Finder row(String name) => find.byKey(ValueKey('deck-row-${ids[name]}'));
    Finder icon(String label) => find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == label,
    );
    final search = find.byKey(const ValueKey('deck-picker-search'));
    final input = find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(TextField),
    );
    Future<void> press(Finder button) async {
      expect(button, findsOneWidget);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    Future<void> mountPicker() async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DeckPickerScreen(
            repository: repository,
            profileId: profile.value,
          ),
        ),
      );
      await _pumpUntil(tester, () => search.evaluate().isNotEmpty);
    }

    void verifyRestoredRows() {
      expect(row(parentPath), findsOneWidget);
      expect(icon('Expand $parentName'), findsOneWidget);
      expect(row(middlePath), findsNothing);
      expect(row(targetPath), findsNothing);
      expect(row(siblingPath), findsNothing);
      expect(row(controlPath), findsOneWidget);
      expect(icon('Collapse $controlName'), findsOneWidget);
      expect(row(controlChildPath), findsOneWidget);
    }

    void verifySearchRows(List<String> names) {
      final rows = find.byWidgetPredicate(
        (widget) =>
            widget is Semantics &&
            widget.key is ValueKey<String> &&
            (widget.key as ValueKey<String>).value.startsWith('deck-row-'),
      );
      expect(tester.widgetList<Semantics>(rows).map((w) => w.key).toList(), [
        for (final name in names) ValueKey('deck-row-${ids[name]}'),
      ]);
    }

    Future<void> verifyDirectAndMissingSearches() async {
      await tester.enterText(input, parentName);
      await _pumpUntil(
        tester,
        () => icon('Expand $parentName').evaluate().isNotEmpty,
      );
      await tester.pumpAndSettle();
      verifySearchRows([parentPath]);
      expect(icon('Expand $parentName'), findsOneWidget);
      expect(row(middlePath), findsNothing);
      expect(row(targetPath), findsNothing);
      expect(row(siblingPath), findsNothing);
      expect(row(controlPath), findsNothing);

      await tester.enterText(input, controlName);
      await _pumpUntil(
        tester,
        () => row(controlChildPath).evaluate().isNotEmpty,
      );
      await tester.pumpAndSettle();
      verifySearchRows([controlPath, controlChildPath]);
      expect(icon('Collapse $controlName'), findsOneWidget);
      expect(row(parentPath), findsNothing);

      final noMatches = find.text(
        AppLocalizations.of(tester.element(find.byType(DeckPickerScreen)))!
            .noDeckMatches,
      );
      await tester.enterText(input, 'A01 no such deck xyz');
      await _pumpUntil(tester, () => noMatches.evaluate().isNotEmpty);
      await tester.pumpAndSettle();
      expect(noMatches, findsOneWidget);
      verifySearchRows([]);
      await press(icon('Clear search'));
      expect(input, findsOneWidget);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      expect(noMatches, findsNothing);
      verifyRestoredRows();
    }

    Future<void> searchForChild() async {
      expect(input, findsOneWidget);
      await tester.enterText(input, targetName);
      await _pumpUntil(tester, () => row(targetPath).evaluate().isNotEmpty);
      await tester.pumpAndSettle();
      verifySearchRows([parentPath, middlePath, targetPath]);
      expect(row(parentPath), findsOneWidget);
      expect(row(middlePath), findsOneWidget);
      expect(row(targetPath), findsOneWidget);
      expect(row(siblingPath), findsNothing);
      expect(row(controlPath), findsNothing);
      expect(row(controlChildPath), findsNothing);
      expect(icon('Expand $parentName'), findsNothing);
      expect(icon('Collapse $parentName'), findsNothing);
      expect(icon('Expand $middleName'), findsNothing);
      expect(icon('Collapse $middleName'), findsNothing);
    }

    try {
      await tester.runAsync(() async {
        root = await Directory.systemTemp.createTemp(
          'anki-platform-deck-search-',
        );
        await runtime.openCore(profile);
        for (final name in [
          parentPath,
          middlePath,
          targetPath,
          siblingPath,
          controlPath,
          controlChildPath,
          'A01 Filler One',
          'A01 Filler Two',
          'A01 Filler Three',
          'A01 Filler Four',
        ]) {
          await repository.createDeck(name);
        }
        final decks = flatten(await repository.loadDecks());
        for (final name in [
          parentPath,
          middlePath,
          targetPath,
          siblingPath,
          controlPath,
          controlChildPath,
        ]) {
          ids[name] = decks.singleWhere((deck) => deck.name == name).id;
        }
        expect(ids.values.toSet(), hasLength(ids.length));
        if (!decks.singleWhere((deck) => deck.name == parentPath).collapsed) {
          await repository.toggleDeckExpand(ids[parentPath]!);
        }
        if (decks.singleWhere((deck) => deck.name == controlPath).collapsed) {
          await repository.toggleDeckExpand(ids[controlPath]!);
        }
        await verifyStoredStates();
      });
      await mountPicker();
      verifyRestoredRows();
      await press(search);
      await verifyDirectAndMissingSearches();
      await searchForChild();
      await press(icon('Clear search'));
      expect(input, findsOneWidget);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      verifyRestoredRows();

      await searchForChild();
      await press(search);
      expect(input, findsNothing);
      verifyRestoredRows();
      await press(search);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      verifyRestoredRows();
      await press(search);

      // The search is only display state, never a change of deck collapse
      // persistence. Reopen the same physical Core collection before reusing UI.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.runAsync(() async {
        await verifyStoredStates();
        await runtime.close();
        await runtime.openCore(profile);
        await verifyStoredStates();
      });
      await mountPicker();
      verifyRestoredRows();
      await press(search);
      await searchForChild();
      await press(icon('Clear search'));
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      verifyRestoredRows();
      await press(search);
      expect(input, findsNothing);
      debugPrint(
        'A01-09 real host deck search ancestor path and cold collapse state passed',
      );
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      try {
        await tester.runAsync(() async {
          await runtime.close();
          if (root != null) await root!.delete(recursive: true);
        });
      } finally {
        SharedPreferencesAsyncPlatform.instance = previousPreferences;
      }
    }
  });

  testWidgets(
    'A11-05 real host Core named Browser searches persist across profiles',
    (tester) async {
      const a = ProfileId('a11-host-a');
      const b = ProfileId('a11-host-b');
      final strings = AppLocalizationsEn();
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final root = (await tester.runAsync(
        () => Directory.systemTemp.createTemp('a11-host-'),
      ))!;
      var directory = Directory(path.join(root.path, 'a'));
      final runtime = _acceptanceRuntime(() => directory);
      final preferences = SharedPreferencesAsync();
      late CollectionCardBrowserController controller;
      Finder key(String value) => find.byKey(ValueKey(value));
      Finder row(Int64 id) => key('browser-row-$id');
      Finder action(String operation, String name) =>
          key('browser-saved-search-$operation-$name');
      final search = key('browser-search');
      final name = key('browser-saved-search-name');
      final confirm = key('browser-saved-search-confirm');
      final deletion = key('browser-saved-search-delete-confirm');
      Finder dialogText(String label) => find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(label),
      );
      Future<void> waitFor(Finder f) =>
          _pumpUntil(tester, () => f.evaluate().length == 1);
      Future<void> settle() async {
        await tester.pump();
        await _pumpUntil(tester, () => !tester.binding.hasScheduledFrame);
      }

      Future<void> press(Finder f) async {
        await waitFor(f);
        await tester.ensureVisible(f);
        await settle();
        expect(f.hitTestable(), findsOneWidget);
        await tester.tap(f);
        await settle();
      }

      Future<T> real<T extends Object>(Future<T> Function() work) async {
        final result = await tester.runAsync(
          () => work().timeout(const Duration(seconds: 30)),
        );
        if (result == null) {
          throw tester.takeException() ??
              StateError('A11 real action incomplete');
        }
        return result;
      }

      Future<void> open(ProfileId id) async {
        await real(() async {
          await runtime.close();
          expect(runtime.openProfileId, isNull);
          // close() deliberately retains the selected profile. The production
          // serialized profile switch is required even for a closed owner.
          final target = Directory(path.join(root.path, id == a ? 'a' : 'b'));
          await runtime.switchProfile(id, () async {
            await target.create(recursive: true);
            directory = target;
          });
          await runtime.openCore(id);
          expect(runtime.openProfileId, id);
          expect(runtime.isOpenFor(id), isTrue);
          expect(runtime.coreBackend, isNotNull);
          final actualLocation = await runtime.currentCoreCollectionLocation();
          final expectedLocation = path.join(target.path, 'collection.anki2');
          expect(
            path.normalize(actualLocation),
            path.normalize(expectedLocation),
          );
          expect(
            await FileSystemEntity.identical(actualLocation, expectedLocation),
            isTrue,
          );
          return true;
        });
      }

      Future<List<Int64>> seed() => real(() async {
        final services = CoreCollectionServices(runtime.runCoreServiceMethod);
        final type = (await services.getNotetypeIdByName('Basic')).ntid;
        final cards = <Int64>[];
        for (final front in ['A11 Needle One', 'A11 Needle Two']) {
          final note = await services.newNote(type);
          note.fields[0] = front;
          note.fields[1] = 'answer';
          final id = (await services.addNote(
            notes.AddNoteRequest(note: note, deckId: Int64.ONE),
          )).noteId;
          cards.add((await services.cardsOfNote(id)).cids.single);
        }
        return cards;
      });
      Future<Map<String, String>> saved() => real(() async {
        final services = CoreCollectionServices(runtime.runCoreServiceMethod);
        final config = jsonDecode(
          utf8.decode((await services.getAllConfig()).json),
        ) as Map;
        final entries = config['savedFilters'];
        return entries == null
            ? <String, String>{}
            : Map<String, String>.from(entries as Map);
      });
      Future<void> check(Map<String, String> expected) async {
        Map<String, String> actual = {};
        for (var attempt = 0; attempt < 40; attempt++) {
          actual = await saved();
          if (actual.length == expected.length &&
              expected.entries.every((e) => actual[e.key] == e.value)) {
            break;
          }
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(actual, expected);
      }

      Future<void> mount(List<Int64> cards) async {
        controller = CollectionCardBrowserController(
          runtime,
          preferences: preferences,
        );
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CardBrowserScreen(controller: controller),
          ),
        );
        await _pumpUntil(
          tester,
          () => cards.every((id) => row(id).evaluate().length == 1),
        );
      }

      Future<void> flowReady() async {
        final save = key('browser-save-search');
        final list = key('browser-saved-searches');
        await _pumpUntil(
          tester,
          () =>
              find.byType(AlertDialog).evaluate().isEmpty &&
              save.evaluate().length == 1 &&
              list.evaluate().length == 1 &&
              tester.widget<IconButton>(save).onPressed != null &&
              tester.widget<IconButton>(list).onPressed != null,
        );
      }

      Future<void> verifyActualResultRows(
        List<Int64> ids,
        String query,
        String stage,
      ) async {
        await flowReady();
        await settle();
        expect(tester.widget<TextField>(search).controller!.text, query);
        // A small host (including an iOS keyboard inset) can lazily unmount
        // a perfectly valid result. Traverse the actual result viewport; do
        // not read a controller snapshot, submit, or scroll the controls.
        final layout = find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              (widget.key == const ValueKey('browser-layout-narrow') ||
                  widget.key == const ValueKey('browser-layout-wide')),
        );
        final vertical = find.descendant(
          of: layout,
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is Scrollable &&
                axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
          ),
        );
        final expected = {for (final id in ids) 'browser-row-$id'};
        final mountedKeys = <String>{};
        final reachableKeys = <String>{};
        ScrollPosition position() {
          expect(layout, findsOneWidget, reason: stage);
          expect(vertical, findsOneWidget, reason: stage);
          final state = tester.state<ScrollableState>(vertical);
          expect(state.widget.axisDirection, AxisDirection.down, reason: stage);
          final result = state.position;
          expect(result.hasContentDimensions, isTrue, reason: stage);
          expect(result.minScrollExtent.isFinite, isTrue, reason: stage);
          expect(result.maxScrollExtent.isFinite, isTrue, reason: stage);
          return result;
        }

        Rect viewport() {
          final bounds = tester
              .getRect(layout)
              .intersect(tester.getRect(vertical));
          expect(
            bounds.isEmpty,
            isFalse,
            reason: '$stage empty results viewport',
          );
          return bounds;
        }

        void observe(String phase) {
          final view = tester.view;
          final metrics = position();
          final bounds = viewport();
          final rendered = find.descendant(
            of: layout,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  widget.key is ValueKey<String> &&
                  (widget.key! as ValueKey<String>).value.startsWith(
                    'browser-row-',
                  ),
            ),
          );
          final rows = tester.widgetList<Semantics>(rendered).toList();
          final keys = rows
              .map((widget) => (widget.key! as ValueKey<String>).value)
              .toList();
          final selected = [
            for (final row in rows)
              if (row.properties.selected == true)
                (row.key! as ValueKey<String>).value,
          ];
          debugPrint(
            'A11-05 $stage $phase view=${view.physicalSize} '
            'dpr=${view.devicePixelRatio} insets=${view.viewInsets} '
            'layout=${tester.getRect(layout)} viewport=$bounds '
            'offset=${metrics.pixels} min=${metrics.minScrollExtent} '
            'max=${metrics.maxScrollExtent} rows=$keys selected=$selected '
            'physics=${metrics.physics.runtimeType}',
          );
          expect(selected, isEmpty, reason: '$stage scroll selected a row');
          expect(
            keys.toSet().length,
            keys.length,
            reason: '$stage duplicate row keys',
          );
          mountedKeys.addAll(keys);
          for (final value in keys) {
            final finder = key(value);
            expect(finder, findsOneWidget, reason: stage);
            final rowBounds = tester.getRect(finder);
            final visible = rowBounds.intersect(bounds);
            if (visible.isEmpty || rowBounds.isEmpty) continue;
            final point = visible.center;
            final hitAlignment = Alignment(
              2 * (point.dx - rowBounds.left) / rowBounds.width - 1,
              2 * (point.dy - rowBounds.top) / rowBounds.height - 1,
            );
            if (finder.hitTestable(at: hitAlignment).evaluate().length == 1) {
              reachableKeys.add(value);
            }
          }
          expect(
            tester.widget<TextField>(search).controller!.text,
            query,
            reason: '$stage scroll must not submit/change the query',
          );
        }

        Future<void> toBoundary({required bool end}) async {
          for (var step = 0; step < 32; step++) {
            final metrics = position();
            observe('${end ? 'forward' : 'back'}-$step');
            final remaining = end
                ? metrics.maxScrollExtent - metrics.pixels
                : metrics.pixels - metrics.minScrollExtent;
            if (remaining <= 0) return;
            final before = metrics.pixels;
            final bounds = viewport();
            final distance = (bounds.height * .4).clamp(0.0, 80.0).toDouble();
            // The result rows have InkWell long-press handlers. Cross the
            // normal 18 logical px touch slop well before the 500ms long
            // press deadline, then move in small increments and hold before
            // lifting to avoid a ballistic skip on bouncing iOS physics.
            const initial = 24.0;
            expect(
              distance,
              greaterThan(initial),
              reason: '$stage gesture room',
            );
            final hit = tester.hitTestOnBinding(bounds.center);
            final scrollBounds = tester.getRect(vertical);
            final center = bounds.center;
            final alignment = Alignment(
              2 * (center.dx - scrollBounds.left) / scrollBounds.width - 1,
              2 * (center.dy - scrollBounds.top) / scrollBounds.height - 1,
            );
            expect(
              vertical.hitTestable(at: alignment),
              findsOneWidget,
              reason: '$stage actual result scrollable hit',
            );
            debugPrint(
              'A11-05 $stage gesture start=$center distance=$distance '
              'hit=${hit.path.map((entry) => entry.target.runtimeType).toList()}',
            );
            final direction = end ? -1.0 : 1.0;
            final gesture = await tester.startGesture(center);
            var elapsed = const Duration(milliseconds: 32);
            await tester.pump(elapsed);
            await gesture.moveBy(
              Offset(0, direction * initial),
              timeStamp: elapsed,
            );
            const firstFrame = Duration(milliseconds: 16);
            await tester.pump(firstFrame);
            elapsed += firstFrame;
            var moved = initial;
            while (moved < distance) {
              final delta = (distance - moved).clamp(0.0, 8.0).toDouble();
              const interval = Duration(milliseconds: 80);
              await tester.pump(interval);
              elapsed += interval;
              await gesture.moveBy(
                Offset(0, direction * delta),
                timeStamp: elapsed,
              );
              moved += delta;
            }
            const pause = Duration(milliseconds: 160);
            await tester.pump(pause);
            elapsed += pause;
            await gesture.up(timeStamp: elapsed);
            await settle();
            observe('${end ? 'forward' : 'back'}-$step settled');
            final after = position();
            final nextBounds = viewport();
            final displacement = end
                ? after.pixels - before
                : before - after.pixels;
            final coveredHeight = bounds.height < nextBounds.height
                ? bounds.height
                : nextBounds.height;
            expect(
              displacement,
              greaterThan(0),
              reason: '$stage result-axis gesture did not advance the viewport',
            );
            expect(
              displacement,
              lessThanOrEqualTo(coveredHeight),
              reason:
                  '$stage result-axis gesture skipped an unobserved viewport '
                  '(displacement=$displacement, height=$coveredHeight)',
            );
          }
          fail('$stage did not reach the real result boundary');
        }

        await toBoundary(end: false);
        await toBoundary(end: true);
        expect(mountedKeys, expected, reason: '$stage exact rendered row set');
        expect(
          reachableKeys,
          expected,
          reason: '$stage exact reachable row set',
        );
        expect(tester.widget<TextField>(search).controller!.text, query);
      }

      Future<void> dialog(String query) async {
        await flowReady();
        await tester.enterText(search, query);
        await press(key('browser-save-search'));
        await waitFor(name);
        expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
      }

      Future<void> save(String label, String query) async {
        await dialog(query);
        await tester.enterText(name, label);
        await tester.pump();
        expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
        await press(confirm);
        await _pumpUntil(tester, () => name.evaluate().isEmpty);
        await flowReady();
      }

      Future<void> list() async {
        await flowReady();
        await press(key('browser-saved-searches'));
        await waitFor(dialogText(strings.browserSavedSearches));
      }

      Future<void> closeList() async {
        await press(dialogText(strings.close));
        await flowReady();
      }

      Future<void> unmount() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await settle();
      }

      Map<String, List<int>> physicalMedia(String folder) => {
        for (final file in Directory(
          path.join(root.path, folder, 'media'),
        ).listSync().whereType<File>())
          path.basename(file.path): file.readAsBytesSync(),
      };

      int physicalMod(String folder) {
        final db = sqlite3.open(
          path.join(root.path, folder, 'collection.anki2'),
          mode: OpenMode.readOnly,
        );
        try {
          final row = db.select('SELECT * FROM col').single;
          return row.entries
                  .singleWhere((entry) => entry.key.toLowerCase() == 'mod')
                  .value
              as int;
        } finally {
          db.close();
        }
      }

      Map<String, List<String>> physical(String folder) {
        final db = sqlite3.open(
          path.join(root.path, folder, 'collection.anki2'),
          mode: OpenMode.readOnly,
        );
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
                      .select('SELECT * FROM $table NOT INDEXED')
                      .where((row) {
                        if (table != 'config') return true;
                        return row.entries
                                .singleWhere(
                                  (entry) => entry.key.toLowerCase() == 'key',
                                )
                                .value !=
                            'savedFilters';
                      })
                      .map((row) {
                        final data = Map<String, Object?>.of(row);
                        if (table == 'col') {
                          final modKey = data.keys.singleWhere(
                            (key) => key.toLowerCase() == 'mod',
                          );
                          expect(
                            data.remove(modKey),
                            isA<int>(),
                          ); // Core config writes advance mod.
                        }
                        return jsonEncode(data);
                      })
                      .toList()
                    ..sort(),
          };
        } finally {
          db.close();
        }
      }

      const q1 = 'One';
      const q2 = 'Two';
      try {
        await open(a);
        final cardsA = await seed();
        await check({});
        // Opening the real Browser can ask Core for scheduler timing.
        // Initialize Core's ordinary missing rollover/offset metadata before
        // taking a fixture baseline, rather than suppressing any config rows
        // that the saved-search journey might subsequently touch.
        await real(() async {
          final services = CoreCollectionServices(runtime.runCoreServiceMethod);
          await services.schedulerTimingToday();
          final config = jsonDecode(
            utf8.decode((await services.getAllConfig()).json),
          ) as Map;
          expect(config['rollover'], 4);
          return true;
        });
        await check({});
        final beforeA = await real(() async {
          await runtime.close();
          final closed = sqlite3.open(
            path.join(root.path, 'a', 'collection.anki2'),
            mode: OpenMode.readOnly,
          );
          try {
            final rollover = closed
                .select("SELECT key, val FROM config WHERE key='rollover'")
                .single;
            expect(rollover.columnAt(0), 'rollover');
            expect(rollover.columnAt(1), [52]); // Exact UTF-8 JSON integer 4.
          } finally {
            closed.close();
          }
          await File(path.join(root.path, 'a', 'media', 'a11-control.bin'))
              .writeAsBytes([0, 11, 255]);
          final control = Directory(path.join(root.path, 'b'));
          await control.create(recursive: true);
          final controlMedia = await Directory(path.join(control.path, 'media'))
              .create();
          await File(path.join(root.path, 'a', 'media', 'a11-control.bin'))
              .copy(path.join(controlMedia.path, 'a11-control.bin'));
          // Duplicate the closed, real seeded fixture before saved-search
          // mutations: both independent files now have identical row IDs.
          await File(path.join(root.path, 'a', 'collection.anki2'))
              .copy(path.join(control.path, 'collection.anki2'));
          return physical('a');
        });
        final beforeB = await real(() async => physical('b'));
        expect(beforeB, beforeA);
        final modA = await real(() async => physicalMod('a'));
        final modB = await real(() async => physicalMod('b'));
        final mediaA = await real(() async => physicalMedia('a'));
        final mediaB = await real(() async => physicalMedia('b'));
        expect(mediaA, mediaB);
        expect(mediaA['a11-control.bin'], [0, 11, 255]);
        final cardsB = List<Int64>.of(cardsA);
        await open(b);
        await check({});
        await open(a);
        await mount(cardsA);
        await check({});
        await dialog(q1);
        await press(dialogText(strings.cancel));
        await check({});
        await save('Alpha', '  $q1  ');
        await check({'Alpha': q1});
        await save('Alpha', q2);
        await waitFor(find.text(strings.browserSavedSearchDuplicate));
        await check({'Alpha': q1});
        ScaffoldMessenger.of(tester.element(find.byType(CardBrowserScreen)))
            .hideCurrentSnackBar();
        await settle();
        await save('alpha', q2);
        await save('Renamed', q1);
        await check({'Alpha': q1, 'Renamed': q1, 'alpha': q2});
        await list();
        for (final names in [('Alpha', 'Renamed'), ('Renamed', 'alpha')]) {
          await tester.ensureVisible(action('apply', names.$2));
          expect(
            tester.getTopLeft(action('apply', names.$1)).dy,
            lessThan(tester.getTopLeft(action('apply', names.$2)).dy),
          );
        }
        await press(action('apply', 'Alpha'));
        await flowReady();
        await settle();
        expect(tester.widget<TextField>(search).controller!.text, '$q1 ');
        await verifyActualResultRows(
          cardsA,
          '$q1 ',
          'Apply Alpha without submit',
        );
        await list();
        await press(action('submit', 'alpha'));
        await flowReady();
        await settle();
        await verifyActualResultRows([cardsA.last], q2, 'Submit alpha');
        expect(row(cardsA.first), findsNothing);
        await list();
        await press(action('delete', 'Alpha'));
        await waitFor(deletion);
        await press(dialogText(strings.cancel));
        await waitFor(action('delete', 'Alpha'));
        await check({'Alpha': q1, 'Renamed': q1, 'alpha': q2});
        await press(action('delete', 'Alpha'));
        await press(deletion);
        await check({'Renamed': q1, 'alpha': q2});
        await waitFor(action('delete', 'Renamed'));
        await closeList();
        // Keep the old dialog mounted while the actual collection owner changes.
        await dialog(q1);
        await tester.enterText(name, 'Stale');
        await tester.pump();
        final staleToB = tester.widget<FilledButton>(confirm).onPressed!;
        await open(b);
        await check({});
        await settle();
        if (confirm.evaluate().isNotEmpty) {
          await press(confirm);
        } else {
          // Production dialog guard dismissed the route; exercise the
          // captured real callback once rather than skip the stale control.
          staleToB();
          await settle();
          debugPrint(
            'A11-05 stale cross-profile dialog dismissed; captured callback invoked',
          );
        }
        await check({});
        await unmount();
        await mount(cardsB);
        await list();
        await waitFor(dialogText(strings.browserNoSavedSearches));
        await closeList();
        await save('Control', q2);
        await check({'Control': q2});
        await unmount();
        await open(a);
        await mount(cardsA);
        await check({'Renamed': q1, 'alpha': q2});
        await dialog(q1);
        await tester.enterText(name, 'Stale ABA');
        await tester.pump();
        final staleABA = tester.widget<FilledButton>(confirm).onPressed!;
        await open(a);
        await settle();
        if (confirm.evaluate().isNotEmpty) {
          await press(confirm);
        } else {
          staleABA();
          await settle();
          debugPrint(
            'A11-05 stale ABA dialog dismissed; captured callback invoked',
          );
        }
        await check({'Renamed': q1, 'alpha': q2});
        await unmount();
        await mount(cardsA);
        await list();
        await waitFor(action('apply', 'Renamed'));
        await waitFor(action('apply', 'alpha'));
        expect(action('apply', 'Alpha'), findsNothing);
        await closeList();
        await unmount();
        await real(() async {
          await runtime.close();
          // Independent physical read after relinquishing Core's collection.
          expect(physical('a'), beforeA);
          expect(physical('b'), beforeB);
          expect(physicalMod('a'), greaterThanOrEqualTo(modA));
          expect(physicalMod('b'), greaterThanOrEqualTo(modB));
          expect(physicalMedia('a'), mediaA);
          expect(physicalMedia('b'), mediaB);
          for (final (folder, expected, cardIds) in [
            ('a', {'Renamed': q1, 'alpha': q2}, cardsA),
            ('b', {'Control': q2}, cardsB),
          ]) {
            final db = sqlite3.open(
              path.join(root.path, folder, 'collection.anki2'),
              mode: OpenMode.readOnly,
            );
            try {
              final raw = db
                  .select("SELECT val FROM config WHERE key='savedFilters'")
                  .single
                  .columnAt(0);
              expect(jsonDecode(utf8.decode(raw as List<int>)), expected);
              expect(
                db
                    .select('SELECT id FROM cards ORDER BY id')
                    .map((r) => r.columnAt(0).toString())
                    .toSet(),
                cardIds.map((id) => id.toString()).toSet(),
              );
            } finally {
              db.close();
            }
          }
          return true;
        });
        expect(tester.takeException(), isNull);
        debugPrint(
          'A11-05 real native Core host named saved searches and cold profile persistence passed',
        );
      } finally {
        await unmount();
        try {
          await real(() async {
            await runtime.close();
            await root.delete(recursive: true);
            return true;
          });
        } finally {
          SharedPreferencesAsyncPlatform.instance = previous;
        }
      }
    },
  );

  testWidgets('real Core card is revealed and graded in the shared Reviewer', (
    tester,
  ) async {
    const acceptanceProfile = ProfileId('platform-acceptance');
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    Directory? root;
    final runtime = _acceptanceRuntime(() => root!);
    final repository = CollectionDeckPickerRepository(runtime);
    await tester.pump();
    try {
      late CoreCollectionServices services;
      late Int64 cardId;
      late DeckPickerDeck deck;
      await tester.runAsync(() async {
        root = await Directory.systemTemp.createTemp(
          'anki-platform-acceptance-',
        );
        debugPrint('acceptance: opening isolated Core collection');
        await runtime.openCore(acceptanceProfile);
        debugPrint('acceptance: Core collection opened');
        services = CoreCollectionServices(
          (serviceId, methodId, request) => runtime.coreBackend!
              .runServiceMethod(serviceId, methodId, request),
        );
        await repository.createDeck('Acceptance');
        deck = (await repository.loadDecks()).singleWhere(
          (d) => d.name == 'Acceptance',
        );
        final defaults = await services.defaultsForAdding();
        final note = await services.newNote(defaults.notetypeId);
        note.fields[0] = 'Platform acceptance question';
        note.fields[1] = 'Before editing';
        final saved = await services.addNote(
          notes.AddNoteRequest(
            note: note,
            deckId: deck.exactId ?? Int64(deck.id),
          ),
        );
        cardId = (await services.cardsOfNote(saved.noteId)).cids.single;
        final edited = await services.getNote(saved.noteId);
        edited.fields[1] = 'Platform acceptance answer';
        await services.updateNote(edited);
        expect(
          (await services.searchCards('"Platform acceptance answer"')).ids,
          [cardId],
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DeckPickerScreen(
            repository: repository,
            profileId: acceptanceProfile.value,
          ),
        ),
      );
      final study = find.byKey(ValueKey('deck-study-${deck.id}'));
      await _pumpUntil(tester, () => study.evaluate().isNotEmpty);
      await tester.ensureVisible(study);
      await tester.tap(study);
      await _pumpUntil(
        tester,
        () => find.text('Platform acceptance question').evaluate().isNotEmpty,
      );
      expect(find.text('Platform acceptance question'), findsOneWidget);
      final showAnswerLabel = AppLocalizations.of(
        tester.element(find.byType(ReviewerScreen)),
      )!.reviewerShowAnswer;
      await _pumpUntil(
        tester,
        () => find.text(showAnswerLabel).evaluate().isNotEmpty,
      );
      final showAnswer = find.ancestor(
        of: find.text(showAnswerLabel),
        matching: find.byType(FilledButton),
      );
      expect(showAnswer, findsOneWidget);
      await tester.ensureVisible(showAnswer);
      await tester.tap(showAnswer);
      await _pumpUntil(
        tester,
        () => find
            .byKey(const ValueKey('review-rating-good'))
            .evaluate()
            .isNotEmpty,
      );
      await tester.pump();
      expect(
        find.textContaining('Platform acceptance answer', findRichText: true),
        findsWidgets,
      );
      await tester.tap(find.byKey(const ValueKey('review-rating-good')));
      await _waitForGradedCard(tester, services, cardId);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.runAsync(() async {
        await runtime.flushPendingWrites();
        await runtime.close();
        await runtime.openCore(acceptanceProfile);
      });
      final reopenedServices = CoreCollectionServices(
        (serviceId, methodId, request) =>
            runtime.coreBackend!.runServiceMethod(serviceId, methodId, request),
      );
      final reopenedCard = await tester.runAsync(
        () => reopenedServices.getCard(cardId),
      );
      expect(reopenedCard!.queue, isNot(0));
      expect(reopenedCard.reps, 1);
      late List<int> bytes;
      late List<_ReviewEvidence> sourceHistory;
      const query = '"Platform acceptance answer"';
      await tester.runAsync(() async {
        final flows = CoreCollectionFlows(runtime);
        bytes = await flows.exportApkg(
          DeckPickerExportDeckRequest(
            format: DeckPickerExportFormat.apkg,
            deckId: deck.exactId ?? Int64(deck.id),
            options: const DeckPickerExportOptions(
              includeMedia: true,
              includeScheduling: true,
            ),
          ),
        );
        expect(bytes, isNotEmpty);
        await runtime.close();
        sourceHistory = _readClosedHistory(root!, cardId);
        // The review-rating-good button must write the Good rating once.
        expect(sourceHistory.single.ease, 3);

        for (final withScheduling in [false, true]) {
          final name = withScheduling ? 'with-progress' : 'content-only';
          final directory = await Directory('${root!.path}/$name').create();
          final profile = ProfileId(name);
          final target = _acceptanceRuntime(() => directory);
          late Int64 importedCardId;
          try {
            await target.openCore(profile);
            final services = CoreCollectionServices(target.runCoreServiceMethod);
            expect((await services.searchCards(query)).ids, isEmpty);
            await CoreCollectionFlows(target).importFile(
              ImportFile.fromBytes(
                name: 'journey.apkg',
                bytes: bytes,
                withCoreApkgScheduling: withScheduling,
              ),
            );
            await target.close();
            await target.openCore(profile);

            final restored = (await services.searchNotes(query)).ids.single;
            expect((await services.getNote(restored)).fields, [
              'Platform acceptance question',
              'Platform acceptance answer',
            ]);
            importedCardId = (await services.searchCards(query)).ids.single;
            final importedCard = await services.getCard(importedCardId);
            expect(importedCard.reps, withScheduling ? reopenedCard.reps : 0);
            expect(importedCard.queue, withScheduling ? reopenedCard.queue : 0);
          } finally {
            await target.close();
          }
          final importedHistory = _readClosedHistory(directory, importedCardId);
          if (withScheduling) {
            expect(importedHistory, sourceHistory);
          } else {
            expect(importedHistory, isEmpty);
          }
        }
      });
      // Reuse the exact same reviewed export, but let Deck Picker collect
      // scheduling consent through its real dialog for these three targets.
      for (final consent in _ApkgMenuConsent.values) {
        final directory = (await tester.runAsync(
          () => Directory('${root!.path}/menu-${consent.name}').create(),
        ))!;
        final profile = ProfileId('menu-${consent.name}');
        final target = _acceptanceRuntime(() => directory);
        final picker = _AcceptanceApkgPicker(bytes);
        final services = CoreCollectionServices(target.runCoreServiceMethod);
        Int64? importedCardId;
        try {
          await tester.runAsync(() async {
            await target.openCore(profile);
            expect((await services.searchCards(query)).ids, isEmpty);
            expect((await services.searchNotes(query)).ids, isEmpty);
          });
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('en'),
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: DeckPickerScreen(
                repository: CollectionDeckPickerRepository(
                  target,
                  importFileHandler:
                      CoreCollectionFlows(target).importFile,
                ),
                profileId: profile.value,
                importFilePicker: picker,
              ),
            ),
          );
          await _chooseApkgThroughMenu(tester, consent);
          expect(picker.picks, 1);
          expect(picker.reads, consent == _ApkgMenuConsent.cancel ? 0 : 1);
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await tester.runAsync(() async {
            await target.flushPendingWrites();
            await target.close();
            await target.openCore(profile);
            final noteIds = (await services.searchNotes(query)).ids;
            final cardIds = (await services.searchCards(query)).ids;
            if (consent == _ApkgMenuConsent.cancel) {
              expect(noteIds, isEmpty);
              expect(cardIds, isEmpty);
              return;
            }
            expect((await services.getNote(noteIds.single)).fields, [
              'Platform acceptance question',
              'Platform acceptance answer',
            ]);
            final id = cardIds.single;
            importedCardId = id;
            final importedCard = await services.getCard(id);
            final withScheduling = consent == _ApkgMenuConsent.optIn;
            expect(importedCard.reps, withScheduling ? reopenedCard.reps : 0);
            expect(importedCard.queue, withScheduling ? reopenedCard.queue : 0);
          });
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
          await tester.runAsync(() => target.close());
        }
        if (consent == _ApkgMenuConsent.cancel) {
          final db = sqlite3.open(
            '${directory.path}/collection.anki2',
            mode: OpenMode.readOnly,
          );
          try {
            for (final table in ['notes', 'cards', 'revlog']) {
              expect(
                db.select('SELECT COUNT(*) AS count FROM $table')
                    .single['count'],
                0,
              );
            }
          } finally {
            db.close();
          }
        } else {
          expect(
            _readClosedHistory(directory, importedCardId!),
            consent == _ApkgMenuConsent.optIn ? sourceHistory : isEmpty,
          );
        }
        debugPrint('acceptance: APKG menu ${consent.name} verified after reopen');
      }
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await tester.runAsync(() async {
        await runtime.close();
        if (root != null) await root!.delete(recursive: true);
      });
      SharedPreferencesAsyncPlatform.instance = previousPreferences;
    }
  });
}

typedef _ColpkgFixture = ({
  ProfileId profile,
  Directory directory,
  String deckName,
  String front,
  String back,
  Int64 noteId,
  Int64 cardId,
  _ColpkgEvidence before,
});

typedef _ColpkgEvidence = ({
  List<Map<String, Object?>> notes,
  List<Map<String, Object?>> cards,
  List<_ReviewEvidence> history,
  List<String> mediaNames,
  List<int> mediaBytes,
});

const _colpkgMediaName = 'acceptance-colpkg.svg';
const _colpkgMediaReference = '<img src="acceptance-colpkg.svg">';
const _colpkgEditMarker = 'Deliberate edit after rejected collection package';

Widget _colpkgDeckPicker(
  CollectionRuntime runtime,
  ProfileId profile, {
  ImportFilePicker? picker,
  void Function(Object error)? observeImportError,
  ValueNotifier<Widget?>? visibleOverride,
}) {
  final flows = CoreCollectionFlows(runtime);
  final repository = CollectionDeckPickerRepository(
    runtime,
    importFileHandler: (file, {onProgress}) async {
      try {
        return await flows.importFile(file, onProgress: onProgress);
      } on Object catch (error) {
        observeImportError?.call(error);
        rethrow;
      }
    },
  );
  final screen = picker == null
      ? DeckPickerScreen(repository: repository, profileId: profile.value)
      : DeckPickerScreen(
          repository: repository,
          profileId: profile.value,
          importFilePicker: picker,
        );
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: visibleOverride == null
        ? screen
        : ValueListenableBuilder<Widget?>(
            valueListenable: visibleOverride,
            child: screen,
            builder: (_, replacement, child) => replacement ?? child!,
          ),
  );
}

_ColpkgEvidence _readClosedColpkgEvidence(Directory directory, Int64 cardId) {
  final database = sqlite3.open(
    '${directory.path}/collection.anki2',
    mode: OpenMode.readOnly,
  );
  try {
    final media = Directory('${directory.path}/media');
    return (
      notes: database
          .select('SELECT id, mid, tags, flds, sfld FROM notes ORDER BY id')
          .map((row) => Map<String, Object?>.from(row))
          .toList(),
      cards: database
          .select(
            'SELECT id, nid, did, ord, type, queue, due, ivl, factor, '
            'reps, lapses FROM cards ORDER BY id',
          )
          .map((row) => Map<String, Object?>.from(row))
          .toList(),
      history: _readClosedHistory(directory, cardId),
      mediaNames: media
          .listSync(followLinks: false)
          .map((entry) => entry.uri.pathSegments.last)
          .toList()
        ..sort(),
      mediaBytes: File('${media.path}/$_colpkgMediaName').readAsBytesSync(),
    );
  } finally {
    database.close();
  }
}

Future<_ColpkgFixture> _seedColpkgFixture(
  WidgetTester tester,
  Directory root,
  String suffix,
) async {
  final profile = ProfileId('colpkg-$suffix');
  final directory = Directory('${root.path}/$suffix');
  final runtime = _acceptanceRuntime(() => directory);
  final repository = CollectionDeckPickerRepository(runtime);
  final services = CoreCollectionServices(runtime.runCoreServiceMethod);
  final deckName = 'COLPKG $suffix deck';
  final front = 'COLPKG $suffix front';
  final bareBack = 'COLPKG $suffix back';
  final back = '$bareBack$_colpkgMediaReference';
  final mediaBytes = ('<svg xmlns="http://www.w3.org/2000/svg">'
      '<text x="1" y="12">$suffix</text></svg>').codeUnits;
  late DeckPickerDeck deck;
  late Int64 noteId;
  late Int64 cardId;
  try {
    await tester.runAsync(() async {
      await directory.create();
      await runtime.openCore(profile);
      await repository.createDeck(deckName);
      deck = (await repository.loadDecks()).singleWhere(
        (deck) => deck.name == deckName,
      );
      final defaults = await services.defaultsForAdding();
      final note = await services.newNote(defaults.notetypeId);
      note.fields[0] = front;
      note.fields[1] = bareBack;
      final saved = await services.addNote(
        notes.AddNoteRequest(
          note: note,
          deckId: deck.exactId ?? Int64(deck.id),
        ),
      );
      noteId = saved.noteId;
      cardId = (await services.cardsOfNote(noteId)).cids.single;
      await File(
        '${directory.path}/media/$_colpkgMediaName',
      ).writeAsBytes(mediaBytes, flush: true);
    });

    await tester.pumpWidget(_colpkgDeckPicker(runtime, profile));
    final study = find.byKey(ValueKey('deck-study-${deck.id}'));
    await _pumpUntil(tester, () => study.evaluate().isNotEmpty);
    await tester.ensureVisible(study);
    await tester.tap(study);
    final reviewer = find.byType(ReviewerScreen);
    await _pumpUntil(tester, () => reviewer.evaluate().isNotEmpty);
    final strings = AppLocalizations.of(tester.element(reviewer))!;
    final show = find.widgetWithText(FilledButton, strings.reviewerShowAnswer);
    await _pumpUntil(tester, () => show.evaluate().isNotEmpty);
    await tester.ensureVisible(show);
    await tester.tap(show);
    final good = find.byKey(const ValueKey('review-rating-good'));
    await _pumpUntil(tester, () => good.evaluate().isNotEmpty);
    await tester.tap(good);
    await _waitForGradedCard(tester, services, cardId);
    await tester.runAsync(() async {
      final stored = await services.getNote(noteId);
      stored.fields[1] = back;
      await services.updateNote(stored);
      await runtime.flushPendingWrites();
    });
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(runtime.close);
  }

  final before = _readClosedColpkgEvidence(directory, cardId);
  expect(before.notes.single['id'], noteId.toInt());
  expect(before.notes.single['flds'], '$front\u001f$back');
  expect(before.cards.single['id'], cardId.toInt());
  expect(before.cards.single['reps'], 1);
  expect(before.history.single.ease, 3);
  expect(before.mediaNames, [_colpkgMediaName]);
  expect(before.mediaBytes, mediaBytes);
  return (
    profile: profile,
    directory: directory,
    deckName: deckName,
    front: front,
    back: back,
    noteId: noteId,
    cardId: cardId,
    before: before,
  );
}

final class _InvalidColpkgPicker implements ImportFilePicker {
  int picks = 0;
  int reads = 0;

  @override
  Future<ImportFile?> pickImportFile() async {
    picks++;
    return ImportFile.fromByteStream(
      name: 'invalid.colpkg',
      size: 4,
      byteStream: _bytes(),
    );
  }

  Stream<apkg_data.Uint8List> _bytes() async* {
    reads++;
    yield apkg_data.Uint8List.fromList([1, 2, 3, 4]);
  }
}

final class _NativeColpkgRpcProbe {
  _NativeColpkgRpcProbe({this.failFirstReopen = false});

  static const reopenFailure = 'acceptance: injected first COLPKG reopen failure';

  final bool failFirstReopen;
  int calls = 0;
  CoreBackendException? rejection;
  core_io.ImportCollectionPackageRequest? completedImport;
  Object? undoProbeError;
  int recoveryLifecycleOpens = 0;
  Completer<void>? releaseCommittedImport;
  final releaseFirstUserReopen = Completer<void>();
  final secondUserReopenOpened = Completer<void>();
  final releaseSecondUserReopen = Completer<void>();
  collection.OpenCollectionRequest? failedReopen;
}

/// Forwards native calls including start-ack, except the single reopen RPC
/// explicitly faulted by the post-import acceptance case.
final class _ColpkgObservedTransport
    implements CoreBackendTransport, CoreBackendTransportWithStartAck {
  _ColpkgObservedTransport(this.native, this.probe);

  final NativeCoreBackendTransport native;
  final _NativeColpkgRpcProbe probe;

  Future<apkg_data.Uint8List> _observe(
    int service,
    int method,
    apkg_data.Uint8List request,
    Future<apkg_data.Uint8List> Function() run,
  ) async {
    if (service == CoreServiceMethod.backendImportExportService &&
        method == CoreServiceMethod.importCollectionPackage) {
      probe.calls++;
      final importRequest = probe.failFirstReopen
          ? core_io.ImportCollectionPackageRequest.fromBuffer(request)
          : null;
      try {
        final result = await run();
        probe.completedImport = importRequest;
        final commitGate = probe.releaseCommittedImport;
        if (commitGate != null) await commitGate.future;
        return result;
      } on CoreBackendException catch (error) {
        probe.rejection = error;
        rethrow;
      }
    }
    if (service == CoreServiceMethod.backendCollectionService &&
        probe.completedImport != null &&
        probe.failedReopen == null) {
      if (method == CoreServiceMethod.backendCollectionGetUndoStatus) {
        try {
          return await run();
        } on Object catch (error) {
          probe.undoProbeError = error;
          rethrow;
        }
      }
      if (method == CoreServiceMethod.backendCollectionOpen &&
          probe.undoProbeError != null) {
        final reopen = collection.OpenCollectionRequest.fromBuffer(request);
        final imported = probe.completedImport!;
        if (path.equals(reopen.collectionPath, imported.colPath) &&
            path.equals(reopen.mediaFolderPath, imported.mediaFolder) &&
            path.equals(reopen.mediaDbPath, imported.mediaDb)) {
          probe.failedReopen = reopen;
          throw StateError(_NativeColpkgRpcProbe.reopenFailure);
        }
      }
    }
    return run();
  }

  @override
  Future<apkg_data.Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    apkg_data.Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) => _observe(
    serviceId,
    methodId,
    protobufRequest,
    () => native.runServiceMethod(
      serviceId,
      methodId,
      protobufRequest,
      allowConcurrent: allowConcurrent,
    ),
  );

  @override
  Future<apkg_data.Uint8List> runServiceMethodWithStartAck(
    int serviceId,
    int methodId,
    apkg_data.Uint8List protobufRequest, {
    required void Function() onStarted,
    bool allowConcurrent = false,
  }) => _observe(
    serviceId,
    methodId,
    protobufRequest,
    () => native.runServiceMethodWithStartAck(
      serviceId,
      methodId,
      protobufRequest,
      onStarted: onStarted,
      allowConcurrent: allowConcurrent,
    ),
  );

  @override
  Future<apkg_data.Uint8List> runDbCommand(apkg_data.Uint8List jsonRequest) =>
      native.runDbCommand(jsonRequest);

  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => native.openCollection(
    collectionPath: collectionPath,
    mediaFolderPath: mediaFolderPath,
    mediaDbPath: mediaDbPath,
  );

  @override
  Future<void> closeCollection() => native.closeCollection();

  @override
  Future<void> close() => native.close();
}

Future<void> _assertColpkgFixtureReopens(
  WidgetTester tester,
  _ColpkgFixture fixture, {
  required String expectedBack,
}) async {
  await tester.runAsync(() async {
    final reopened = _acceptanceRuntime(() => fixture.directory);
    try {
      await reopened.openCore(fixture.profile);
      final repository = CollectionDeckPickerRepository(reopened);
      final services = CoreCollectionServices(reopened.runCoreServiceMethod);
      expect(
        (await repository.loadDecks()).map((deck) => deck.name),
        contains(fixture.deckName),
      );
      expect(
        (await services.getNote(fixture.noteId)).fields,
        [fixture.front, expectedBack],
      );
      expect((await services.cardsOfNote(fixture.noteId)).cids, [fixture.cardId]);
      expect((await services.getCard(fixture.cardId)).reps, 1);
    } finally {
      await reopened.close();
    }
  });

  final actual = _readClosedColpkgEvidence(fixture.directory, fixture.cardId);
  final before = fixture.before;
  expect(actual.notes, [
    {...before.notes.single, 'flds': '${fixture.front}\u001f$expectedBack'},
  ]);
  expect(actual.cards, before.cards);
  expect(actual.history, before.history);
  expect(actual.mediaNames, before.mediaNames);
  expect(actual.mediaBytes, before.mediaBytes);
}

Future<void> _runRejectedColpkgJourney(
  WidgetTester tester, {
  required bool confirm,
}) async {
  final previousPreferences = SharedPreferencesAsyncPlatform.instance;
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  Directory? root;
  CollectionRuntime? openRuntime;
  try {
    final fixtureRoot = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('anki-colpkg-acceptance-'),
    ))!;
    root = fixtureRoot;
    final active = await _seedColpkgFixture(tester, fixtureRoot, 'active');
    final other = await _seedColpkgFixture(tester, fixtureRoot, 'other');
    final probe = _NativeColpkgRpcProbe();
    final runtime = _acceptanceRuntime(
      () => active.directory,
      colpkgProbe: probe,
    );
    openRuntime = runtime;
    await tester.runAsync(() => runtime.openCore(active.profile));

    final picker = _InvalidColpkgPicker();
    await tester.pumpWidget(
      _colpkgDeckPicker(runtime, active.profile, picker: picker),
    );
    final strings = AppLocalizations.of(
      tester.element(find.byType(DeckPickerScreen)),
    )!;
    final add = find.byKey(const ValueKey('deck-picker-add')).hitTestable();
    await _pumpUntil(tester, () => add.evaluate().isNotEmpty);
    await tester.tap(add);
    final import = find.text(strings.importDeck).hitTestable();
    await _pumpUntil(tester, () => import.evaluate().isNotEmpty);
    await tester.tap(import);

    final warning = find.text(strings.coreReplaceWarning);
    await _pumpUntil(tester, () => warning.evaluate().isNotEmpty);
    expect(find.text(strings.coreReplaceTitle), findsOneWidget);
    expect(picker.picks, 1);
    expect(picker.reads, 0);
    expect(probe.calls, 0);
    expect(probe.rejection, isNull);
    final dialog = find.byType(AlertDialog);
    final action = find.descendant(
      of: dialog,
      matching: confirm
          ? find.widgetWithText(FilledButton, strings.coreReplaceAction)
          : find.widgetWithText(TextButton, strings.deckPickerCancel),
    ).hitTestable();
    expect(action, findsOneWidget);
    await tester.tap(action);

    var expectedBack = active.back;
    if (confirm) {
      final error = find.text(strings.importFailed);
      await _pumpUntil(tester, () => error.evaluate().isNotEmpty);
      expect(picker.reads, 1);
      expect(probe.calls, 1);
      expect(probe.rejection?.status, 2);
      expect(probe.rejection?.bytes, isNotEmpty);
      final snackBar = find.byType(SnackBar);
      expect(snackBar, findsOneWidget);
      expect(find.descendant(of: snackBar, matching: error), findsOneWidget);
      expect(
        find.descendant(of: snackBar, matching: find.text(strings.importRetry)),
        findsOneWidget,
      );
      // Dismiss the actual failure only; do not select Retry.
      ScaffoldMessenger.of(tester.element(find.byType(DeckPickerScreen)))
          .hideCurrentSnackBar();
      await _pumpUntil(tester, () => error.evaluate().isEmpty);
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pump(const Duration(milliseconds: 250));
      expect(snackBar, findsNothing);

      expectedBack = '$_colpkgEditMarker$_colpkgMediaReference';
      final services = CoreCollectionServices(runtime.runCoreServiceMethod);
      await tester.runAsync(() async {
        final note = await services.getNote(active.noteId);
        expect(note.fields, [active.front, active.back]);
        note.fields[1] = expectedBack;
        await services.updateNote(note);
        await runtime.flushPendingWrites();
      });
    } else {
      await _pumpUntil(tester, () => dialog.evaluate().isEmpty);
      expect(picker.reads, 0);
      expect(probe.calls, 0);
      expect(probe.rejection, isNull);
      expect(find.text(strings.importInProgress), findsNothing);
      expect(find.text(strings.importFailed), findsNothing);
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.runAsync(runtime.close);
    openRuntime = null;
    await _assertColpkgFixtureReopens(tester, active, expectedBack: expectedBack);
    await _assertColpkgFixtureReopens(tester, other, expectedBack: other.back);
    expect(probe.calls, confirm ? 1 : 0);
    expect(picker.picks, 1);

    debugPrint(
      'acceptance: COLPKG ${confirm ? 'rejected' : 'cancelled'} '
      'with both disposable profiles verified after reopen',
    );
  } finally {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    try {
      await tester.runAsync(() async {
        await openRuntime?.close();
        final directory = root;
        if (directory != null) await directory.delete(recursive: true);
      });
    } finally {
      SharedPreferencesAsyncPlatform.instance = previousPreferences;
    }
  }
}

typedef _ColpkgRoundTripFixture = ({
  ProfileId profile,
  Directory directory,
  String deckName,
  Int64 deckId,
  Int64 noteId,
  Int64 cardId,
  String front,
  String back,
  String mediaName,
  List<int> mediaBytes,
  String presetName,
  int newPerDay,
  int learnAhead,
});

final class _ValidColpkgPicker implements ImportFilePicker {
  _ValidColpkgPicker(this.bytes);

  final apkg_data.Uint8List bytes;
  int picks = 0;
  int reads = 0;

  @override
  Future<ImportFile?> pickImportFile() async {
    picks++;
    return ImportFile.fromByteStream(
      name: 'replacement.colpkg',
      size: bytes.length,
      byteStream: _readBytes(),
    );
  }

  Stream<apkg_data.Uint8List> _readBytes() async* {
    reads++;
    yield bytes;
  }
}

Future<_ColpkgRoundTripFixture> _seedColpkgRoundTrip(
  WidgetTester tester,
  Directory root,
  String marker, {
  required int newPerDay,
  required int learnAhead,
  bool grade = false,
}) async {
  final profile = ProfileId('colpkg-roundtrip-$marker');
  final directory = Directory('${root.path}/$marker');
  final runtime = _acceptanceRuntime(() => directory);
  final repository = CollectionDeckPickerRepository(runtime);
  final services = CoreCollectionServices(runtime.runCoreServiceMethod);
  final deckName = 'Roundtrip $marker deck';
  final presetName = 'Roundtrip $marker preset';
  final front = 'Roundtrip $marker question';
  final mediaBytes = '<svg xmlns="http://www.w3.org/2000/svg">'
      '<text x="1" y="12">$marker</text></svg>'.codeUnits;
  late DeckPickerDeck deck;
  late Int64 deckId;
  late Int64 noteId;
  late Int64 cardId;
  late String mediaName;
  late String back;
  try {
    await tester.runAsync(() async {
      await directory.create();
      await runtime.openCore(profile);
      await repository.createDeck(deckName);
      deck = (await repository.loadDecks()).singleWhere(
        (deck) => deck.name == deckName,
      );
      deckId = deck.exactId ?? Int64(deck.id);
      final defaults = await services.defaultsForAdding();
      final note = await services.newNote(defaults.notetypeId);
      note.fields[0] = front;
      note.fields[1] = 'Roundtrip $marker answer';
      noteId = (await services.addNote(
        notes.AddNoteRequest(note: note, deckId: deckId),
      )).noteId;
      cardId = (await services.cardsOfNote(noteId)).cids.single;
    });

    if (grade) {
      await tester.pumpWidget(_colpkgDeckPicker(runtime, profile));
      final study = find.byKey(ValueKey('deck-study-${deck.id}'));
      await _pumpUntil(tester, () => study.evaluate().isNotEmpty);
      await tester.ensureVisible(study);
      await tester.tap(study);
      final reviewer = find.byType(ReviewerScreen);
      await _pumpUntil(tester, () => reviewer.evaluate().isNotEmpty);
      final strings = AppLocalizations.of(tester.element(reviewer))!;
      final show = find.widgetWithText(FilledButton, strings.reviewerShowAnswer);
      await _pumpUntil(tester, () => show.evaluate().isNotEmpty);
      await tester.tap(show);
      final good = find.byKey(const ValueKey('review-rating-good'));
      await _pumpUntil(tester, () => good.evaluate().isNotEmpty);
      await tester.tap(good);
      await _waitForGradedCard(tester, services, cardId);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }

    await tester.runAsync(() async {
      mediaName = (await services.addMediaFile(
        media.AddMediaFileRequest(
          desiredName: 'roundtrip-$marker.svg',
          data: mediaBytes,
        ),
      )).val;
      expect(mediaName, isNotEmpty);
      back = 'Roundtrip $marker answer<img src="$mediaName">';
      final note = await services.getNote(noteId);
      note.fields[1] = back;
      await services.updateNote(note);

      final stored = await services.getDeck(deckId);
      final original = await services.getDeckConfig(stored.normal.configId);
      final state = await services.getDeckConfigsForUpdate(deckId);
      final preset = deck_config.DeckConfig(
        name: presetName,
        config: deck_config.DeckConfig_Config.fromBuffer(
          original.config.writeToBuffer(),
        )..newPerDay = newPerDay,
      );
      await services.updateDeckConfigs(
        deck_config.UpdateDeckConfigsRequest(
          targetDeckId: deckId,
          configs: [preset],
          mode: deck_config.UpdateDeckConfigsMode.UPDATE_DECK_CONFIGS_MODE_NORMAL,
          cardStateCustomizer: state.cardStateCustomizer,
          fsrs: state.fsrs,
          fsrsHealthCheck: state.fsrsHealthCheck,
          applyAllParentLimits: state.applyAllParentLimits,
          newCardsIgnoreReviewLimit: state.newCardsIgnoreReviewLimit,
          limits: state.currentDeck.limits,
        ),
      );
      await StudyPreferences(runtime).save(StudySetting.ahead, learnAhead);
      await runtime.flushPendingWrites();
    });
  } finally {
    if (grade) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    }
    await tester.runAsync(runtime.close);
  }
  return (
    profile: profile,
    directory: directory,
    deckName: deckName,
    deckId: deckId,
    noteId: noteId,
    cardId: cardId,
    front: front,
    back: back,
    mediaName: mediaName,
    mediaBytes: mediaBytes,
    presetName: presetName,
    newPerDay: newPerDay,
    learnAhead: learnAhead,
  );
}

Future<Map<String, Object?>> _readColpkgRoundTrip(
  _ColpkgRoundTripFixture location,
  _ColpkgRoundTripFixture contents, {
  String? absentDeck,
  required int reps,
}) async {
  final runtime = _acceptanceRuntime(() => location.directory);
  final services = CoreCollectionServices(runtime.runCoreServiceMethod);
  late List<String> deckNames;
  late Int64 presetId;
  try {
    await runtime.openCore(location.profile);
    final repository = CollectionDeckPickerRepository(runtime);
    deckNames = (await repository.loadDecks()).map((deck) => deck.name).toList()
      ..sort();
    expect(deckNames, contains(contents.deckName));
    if (absentDeck != null) expect(deckNames, isNot(contains(absentDeck)));

    final deck = await services.getDeck(contents.deckId);
    expect(deck.name, contents.deckName);
    expect(deck.hasNormal(), isTrue);
    presetId = deck.normal.configId;
    final preset = await services.getDeckConfig(presetId);
    expect(preset.id, presetId);
    expect(preset.name, contents.presetName);
    expect(preset.config.newPerDay, contents.newPerDay);
    expect(
      (await StudyPreferences(runtime).load())[StudySetting.ahead],
      contents.learnAhead,
    );

    final note = await services.getNote(contents.noteId);
    expect(note.fields, [contents.front, contents.back]);
    expect((await services.cardsOfNote(contents.noteId)).cids, [contents.cardId]);
    final card = await services.getCard(contents.cardId);
    expect(card.reps, reps);
    if (reps != 0) expect(card.queue, isNot(0));
  } finally {
    await runtime.close();
  }

  final directory = location.directory;
  final db = sqlite3.open(
    '${directory.path}/collection.anki2',
    mode: OpenMode.readOnly,
  );
  try {
    final note = Map<String, Object?>.from(
      db.select('SELECT id, mid, tags, flds, sfld FROM notes').single,
    );
    final card = Map<String, Object?>.from(
      db.select(
        'SELECT id, nid, did, ord, type, queue, due, ivl, factor, '
        'reps, lapses, left, odue, odid FROM cards',
      ).single,
    );
    expect(note['id'], contents.noteId.toInt());
    expect(note['flds'], '${contents.front}\u001f${contents.back}');
    expect(card['id'], contents.cardId.toInt());
    expect(card['nid'], contents.noteId.toInt());
    expect(card['did'], contents.deckId.toInt());
    final history = _readClosedHistory(directory, contents.cardId);
    expect(history, hasLength(reps));
    if (reps != 0) expect(history.single.ease, 3);

    // Check the file referenced by the restored note, not unrelated files
    // which the collection import need not remove from the destination.
    final bytes = await File(
      '${directory.path}/media/${contents.mediaName}',
    ).readAsBytes();
    expect(bytes, contents.mediaBytes);
    return {
      'decks': deckNames,
      'presetId': presetId,
      'note': note,
      'card': card,
      'history': history,
      'mediaName': contents.mediaName,
      'mediaBytes': bytes,
    };
  } finally {
    db.close();
  }
}

Future<void> _runValidColpkgJourney(
  WidgetTester tester, {
  bool failFirstReopen = false,
  bool switchBeforeFailedReopen = false,
}) async {
  final previousPreferences = SharedPreferencesAsyncPlatform.instance;
  SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
  Directory? root;
  CollectionRuntime? targetRuntime;
  CollectionRuntime? replacementRuntime;
  final visibleOverride = ValueNotifier<Widget?>(null);
  final probe = failFirstReopen
      ? _NativeColpkgRpcProbe(failFirstReopen: true)
      : null;
  if (switchBeforeFailedReopen) {
    probe!.releaseCommittedImport = Completer<void>();
  }

  try {
    final fixtureRoot = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('anki-colpkg-roundtrip-'),
    ))!;
    root = fixtureRoot;
    final source = await _seedColpkgRoundTrip(
      tester,
      fixtureRoot,
      'source',
      newPerDay: 17,
      learnAhead: 180,
      grade: true,
    );
    final target = await _seedColpkgRoundTrip(
      tester,
      fixtureRoot,
      'target',
      newPerDay: 23,
      learnAhead: 240,
    );
    final control = await _seedColpkgRoundTrip(
      tester,
      fixtureRoot,
      'control',
      newPerDay: 29,
      learnAhead: 300,
    );
    expect({source.mediaName, target.mediaName, control.mediaName}, hasLength(3));

    late Map<String, Object?> sourceBefore;
    late Map<String, Object?> controlBefore;
    late apkg_data.Uint8List package;
    await tester.runAsync(() async {
      sourceBefore = await _readColpkgRoundTrip(source, source, reps: 1);
      await _readColpkgRoundTrip(target, target, reps: 0);
      controlBefore = await _readColpkgRoundTrip(control, control, reps: 0);
      final exporter = _acceptanceRuntime(() => source.directory);
      try {
        await exporter.openCore(source.profile);
        package = await CoreCollectionFlows(exporter).exportCollectionPackage(
          includeMedia: true,
          legacy: false,
        );
        expect(package, isNotEmpty);
      } finally {
        await exporter.close();
      }
    });

    final runtime = _acceptanceRuntime(
      () => target.directory,
      colpkgProbe: probe,
    );
    targetRuntime = runtime;
    await tester.runAsync(() => runtime.openCore(target.profile));
    final picker = _ValidColpkgPicker(package);
    Object? importError;
    await tester.pumpWidget(
      _colpkgDeckPicker(
        runtime,
        target.profile,
        picker: picker,
        observeImportError: (error) => importError = error,
        visibleOverride: visibleOverride,
      ),
    );
    final oldDeck = find.text(target.deckName);
    final newDeck = find.text(source.deckName);
    await _pumpUntil(tester, () => oldDeck.evaluate().isNotEmpty);
    expect(newDeck, findsNothing);
    final strings = AppLocalizations.of(
      tester.element(find.byType(DeckPickerScreen)),
    )!;
    final add = find.byKey(const ValueKey('deck-picker-add')).hitTestable();
    await _pumpUntil(tester, () => add.evaluate().isNotEmpty);
    await tester.tap(add);
    final importAction = find.text(strings.importDeck).hitTestable();
    await _pumpUntil(tester, () => importAction.evaluate().isNotEmpty);
    await tester.tap(importAction);

    final warning = find.text(strings.coreReplaceWarning);
    await _pumpUntil(tester, () => warning.evaluate().isNotEmpty);
    expect(find.text(strings.coreReplaceTitle), findsOneWidget);
    expect(picker.picks, 1);
    expect(picker.reads, 0);
    final replace = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.widgetWithText(FilledButton, strings.coreReplaceAction),
    ).hitTestable();
    expect(replace, findsOneWidget);
    await tester.tap(replace);

    final complete = find.text(strings.importComplete('Collection replaced'));
    final failed = find.text(strings.importFailed);
    final retry = find.text(strings.importRetry);
    final committed = find.text(strings.collectionImportCommittedUnavailable);
    if (switchBeforeFailedReopen) {
      final staleProbe = probe!;
      await _pumpUntil(tester, () => staleProbe.completedImport != null);
      final alternate = _acceptanceRuntime(() => control.directory);
      replacementRuntime = alternate;
      await tester.runAsync(() => alternate.openCore(control.profile));
      late Future<void> switchRequest;
      await tester.runAsync(() async {
        // A normal switch invalidates the pending import owner immediately,
        // then waits behind its still-held real Core result.
        switchRequest = runtime.switchProfile(control.profile, () async {});
      });
      visibleOverride.value = DeckPickerScreen(
        repository: CollectionDeckPickerRepository(alternate),
        profileId: control.profile.value,
      );
      await tester.pump();
      expect(staleProbe.failedReopen, isNull);
      staleProbe.releaseCommittedImport!.complete();
      await _pumpUntil(tester, () => importError != null);
      final switched = await tester.runAsync(() async {
        await switchRequest;
        return true;
      });
      expect(switched, isTrue);
      await _pumpUntil(
        tester,
        () => find.text(control.deckName).evaluate().isNotEmpty &&
            find.byType(AlertDialog).evaluate().isEmpty,
      );
      expect(staleProbe.failedReopen, isNotNull);
      expect(
        importError,
        isA<CollectionImportCommittedReopenException>().having(
          (error) => error.recovery,
          'reopen action for an invalidated owner',
          isNull,
        ),
      );
      expect(complete, findsNothing);
      expect(committed, findsNothing);
      expect(failed, findsNothing);
      expect(retry, findsNothing);
      expect(
        find.byKey(const ValueKey('reopen-imported-collection')),
        findsNothing,
      );
      expect(staleProbe.calls, 1);
      expect(staleProbe.recoveryLifecycleOpens, 0);
    } else {
      await _pumpUntil(
        tester,
        () =>
            complete.evaluate().isNotEmpty ||
            failed.evaluate().isNotEmpty ||
            committed.evaluate().isNotEmpty,
      );
      if (probe == null) {
        expect(complete, findsOneWidget);
        await _pumpUntil(tester, () => newDeck.evaluate().isNotEmpty);
        expect(oldDeck, findsNothing);
        expect(failed, findsNothing);
      } else {
        expect(probe.calls, 1);
        expect(probe.rejection, isNull);
        expect(probe.completedImport, isNotNull);
        expect(
          probe.undoProbeError,
          isNotNull,
          reason: 'The real closed-collection probe must take the reopen path.',
        );
        expect(probe.failedReopen, isNotNull);
        final imported = probe.completedImport!;
        final reopened = probe.failedReopen!;
        final targetPath = target.directory.path;
        expect(
          path.equals(imported.colPath, path.join(targetPath, 'collection.anki2')),
          isTrue,
        );
        expect(path.equals(reopened.collectionPath, imported.colPath), isTrue);
        expect(
          path.equals(reopened.mediaFolderPath, path.join(targetPath, 'media')),
          isTrue,
        );
        expect(
          path.equals(reopened.mediaDbPath, path.join(targetPath, 'media.db')),
          isTrue,
        );
        // The runtime can publish recovery before staging cleanup finishes
        // and the importer delivers its error and removes this progress dialog.
        final importProgress = find.descendant(
          of: find.byType(AlertDialog, skipOffstage: false),
          matching: find.text(strings.importInProgress, skipOffstage: false),
          skipOffstage: false,
        );
        await _pumpUntil(
          tester,
          () => importError != null && importProgress.evaluate().isEmpty,
        );
        expect(importError, isA<CollectionImportCommittedReopenException>());
        expect(complete, findsNothing);
        expect(committed, findsOneWidget);
        expect(failed, findsNothing);
        expect(find.text(strings.importRetry), findsNothing);
        expect(find.byKey(const ValueKey('deck-picker-add')), findsNothing);
        expect(runtime.isInitialized, isFalse);
        var enteredCore = false;
        final unavailableChecked = await tester.runAsync(() async {
          await expectLater(
            runtime.withCoreCollection((_, _) async => enteredCore = true),
            throwsA(isA<StateError>()),
          );
          expect(enteredCore, isFalse);
          final staged = File(imported.backupPath);
          expect(await staged.exists(), isFalse);
          expect(await staged.parent.exists(), isFalse);
          return true;
        });
        expect(unavailableChecked, isTrue);
        final action = find.byKey(const ValueKey('reopen-imported-collection'));
        expect(action, findsOneWidget);
        await tester.tap(action);
        await _pumpUntil(tester, () => probe.recoveryLifecycleOpens == 1);
        expect(tester.widget<FilledButton>(action).onPressed, isNull);
        await tester.tap(action);
        expect(probe.recoveryLifecycleOpens, 1);
        probe.releaseFirstUserReopen.complete();
        final stillUnavailable = find.text(strings.collectionImportReopenFailed);
        await _pumpUntil(tester, () => stillUnavailable.evaluate().isNotEmpty);
        expect(probe.calls, 1);
        expect(runtime.isInitialized, isFalse);
        await tester.tap(action);
        await _pumpUntil(tester, () => probe.secondUserReopenOpened.isCompleted);
        visibleOverride.value = const SizedBox.shrink();
        await tester.pump();
        expect(find.byType(DeckPickerScreen), findsNothing);
        visibleOverride.value = null;
        await tester.pump();
        expect(action, findsOneWidget);
        expect(tester.widget<FilledButton>(action).onPressed, isNull);
        expect(oldDeck, findsNothing);
        expect(newDeck, findsNothing);
        probe.releaseSecondUserReopen.complete();
        await _pumpUntil(tester, () => newDeck.evaluate().isNotEmpty);
        expect(probe.recoveryLifecycleOpens, 2);
        expect(probe.calls, 1);
        expect(oldDeck, findsNothing);
        expect(committed, findsNothing);
        expect(runtime.isInitialized, isTrue);
        expect(action, findsNothing);
      }
    }
    expect(picker.picks, 1);
    expect(picker.reads, 1);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    final closed = await tester.runAsync(() async {
      await runtime.close();
      await replacementRuntime?.close();
      return true;
    });
    expect(closed, isTrue);
    targetRuntime = null;
    replacementRuntime = null;
    final persisted = await tester.runAsync(() async {
      final restored = await _readColpkgRoundTrip(
        target,
        source,
        absentDeck: target.deckName,
        reps: 1,
      );
      expect(restored, sourceBefore);
      expect(await _readColpkgRoundTrip(source, source, reps: 1), sourceBefore);
      expect(await _readColpkgRoundTrip(control, control, reps: 0), controlBefore);
      return true;
    });
    expect(persisted, isTrue);
    expect(tester.takeException(), isNull);
    if (switchBeforeFailedReopen) {
      debugPrint(
        'acceptance: stale committed COLPKG reported without a repeat import',
      );
    } else if (probe == null) {
      debugPrint(
        'acceptance: media-bearing COLPKG round trip verified after reopen',
      );
    } else {
      debugPrint(
        'acceptance: committed COLPKG reopened without a second import',
      );
    }
  } finally {
    if (probe != null) {
      for (final gate in [
        probe.releaseCommittedImport,
        probe.releaseFirstUserReopen,
        probe.releaseSecondUserReopen,
      ]) {
        if (gate != null && !gate.isCompleted) gate.complete();
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    try {
      await tester.runAsync(() async {
        await targetRuntime?.close();
        await replacementRuntime?.close();
        await root?.delete(recursive: true);
      });
    } finally {
      visibleOverride.dispose();
      SharedPreferencesAsyncPlatform.instance = previousPreferences;
    }
  }
}

enum _ApkgMenuConsent { cancel, contentOnly, optIn }

final class _AcceptanceApkgPicker implements ImportFilePicker {
  _AcceptanceApkgPicker(this.bytes);

  final List<int> bytes;
  int picks = 0;
  int reads = 0;

  @override
  Future<ImportFile?> pickImportFile() async {
    picks++;
    return ImportFile.fromByteStream(
      name: 'journey.apkg',
      size: bytes.length,
      byteStream: _read(),
    );
  }

  Stream<apkg_data.Uint8List> _read() async* {
    reads++;
    yield apkg_data.Uint8List.fromList(bytes);
  }
}

Future<void> _chooseApkgThroughMenu(
  WidgetTester tester,
  _ApkgMenuConsent consent,
) async {
  final strings = AppLocalizations.of(
    tester.element(find.byType(DeckPickerScreen)),
  )!;
  final add = find.byKey(const ValueKey('deck-picker-add')).hitTestable();
  await _pumpUntil(tester, () => add.evaluate().isNotEmpty);
  await tester.tap(add);
  final importAction = find.text(strings.importDeck).hitTestable();
  await _pumpUntil(tester, () => importAction.evaluate().isNotEmpty);
  await tester.tap(importAction);
  final dialog = find.byType(AlertDialog);
  final scheduling = find.descendant(
    of: dialog,
    matching: find.widgetWithText(CheckboxListTile, strings.includeScheduling),
  ).hitTestable();
  await _pumpUntil(tester, () => scheduling.evaluate().isNotEmpty);
  expect(tester.widget<CheckboxListTile>(scheduling).value, isFalse);

  if (consent == _ApkgMenuConsent.optIn) {
    await tester.tap(scheduling);
    await tester.pump();
    expect(tester.widget<CheckboxListTile>(scheduling).value, isTrue);
  }

  final submit = find.descendant(
    of: dialog,
    matching: consent == _ApkgMenuConsent.cancel
        ? find.widgetWithText(TextButton, strings.deckPickerCancel)
        : find.widgetWithText(FilledButton, strings.importDeck),
  ).hitTestable();
  expect(submit, findsOneWidget);
  await tester.tap(submit);
  if (consent == _ApkgMenuConsent.cancel) {
    await _pumpUntil(tester, () => dialog.evaluate().isEmpty);
    expect(find.text(strings.importInProgress), findsNothing);
  } else {
    final complete = find.textContaining(strings.importComplete(''));
    await _pumpUntil(tester, () => complete.evaluate().isNotEmpty);
    expect(find.text(strings.importFailed), findsNothing);
  }
}

CollectionRuntime _acceptanceRuntime(
  Directory Function() directory, {
  _NativeColpkgRpcProbe? colpkgProbe,
}) => CollectionRuntime(
  locationForProfile: (_) async => '${directory().path}/collection.anki2',
  coreOwnsCollection: true,
  createCoreBackend: (_) async {
    final core = await NativeCoreBackendTransport.open(
      initRequest: BackendInit().writeToBuffer(),
    );
    if (colpkgProbe == null) return core;
    return _ColpkgObservedTransport(core, colpkgProbe);
  },
  openCoreCollectionForProfile: (_, backend, location) async {
    final root = directory().path;
    final attemptedRecovery = colpkgProbe;
    if (attemptedRecovery != null &&
        attemptedRecovery.failedReopen != null) {
      expect(path.equals(location, path.join(root, 'collection.anki2')), isTrue);
      attemptedRecovery.recoveryLifecycleOpens++;
      if (attemptedRecovery.recoveryLifecycleOpens == 1) {
        await attemptedRecovery.releaseFirstUserReopen.future;
        throw StateError('acceptance: first user reopen failed');
      }
    }
    final media = await Directory('$root/media').create(recursive: true);
    await backend.openCollection(
      collectionPath: location,
      mediaFolderPath: media.path,
      mediaDbPath: '$root/media.db',
    );
    if (attemptedRecovery != null &&
        attemptedRecovery.recoveryLifecycleOpens == 2) {
      attemptedRecovery.secondUserReopenOpened.complete();
      await attemptedRecovery.releaseSecondUserReopen.future;
    }
  },
);

typedef _ReviewEvidence = ({
  int ease,
  int factor,
  int interval,
  int previousInterval,
  int type,
});

/// These are disposable, single-card collections, closed by Core first.
/// The import may remap the card ID and sync sequence, so compare the review
/// payload and check separately that history belongs to the imported card.
List<_ReviewEvidence> _readClosedHistory(Directory directory, Int64 cardId) {
  final db = sqlite3.open(
    '${directory.path}/collection.anki2',
    mode: OpenMode.readOnly,
  );
  try {
    return db.select(
      'SELECT cid, ease, factor, ivl, lastIvl, type FROM revlog ORDER BY id',
    ).map((row) {
      expect(row['cid'], cardId.toInt());
      return (
        ease: row['ease'] as int,
        factor: row['factor'] as int,
        interval: row['ivl'] as int,
        previousInterval: row['lastIvl'] as int,
        type: row['type'] as int,
      );
    }).toList();
  } finally {
    db.close();
  }
}

Future<void> _pumpUntil(WidgetTester tester, bool Function() done) async {
  for (var attempt = 0; attempt < 120 && !done(); attempt++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(done(), isTrue, reason: 'Reviewer state did not settle');
}

Future<void> _waitForGradedCard(
  WidgetTester tester,
  CoreCollectionServices services,
  Int64 cardId,
) async {
  for (var attempt = 0; attempt < 120; attempt++) {
    final card = await tester.runAsync(() => services.getCard(cardId));
    if (card!.queue != 0) return;
    await tester.pump(const Duration(milliseconds: 50));
  }
  fail('Reviewer grade did not persist in Core');
}

final class _HostCollapseTrace implements CoreBackendTransport {
  _HostCollapseTrace(this.delegate);
  final CoreBackendTransport delegate;
  Set<Int64> targets = {};
  Completer<void>? gate;
  bool held = false;
  final dispatches = <(Int64, bool)>[];
  final writes = <(Int64, bool)>[];

  @override
  Future<apkg_data.Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    apkg_data.Uint8List request, {
    bool allowConcurrent = false,
  }) async {
    final deckService = serviceId == CoreCollectionServices.backendDecksServiceId;
    final mutation = deckService &&
        methodId == CoreCollectionServices.backendDeckSetCollapsedMethodId;
    (Int64, bool)? event;
    if (mutation) {
      final value = decks.SetDeckCollapsedRequest.fromBuffer(request);
      if (value.scope != decks.SetDeckCollapsedRequest_Scope.REVIEWER) {
        throw StateError('Unexpected actual host collapse scope');
      }
      event = (value.deckId, value.collapsed);
      dispatches.add(event);
    }
    final response = await delegate.runServiceMethod(
      serviceId, methodId, request, allowConcurrent: allowConcurrent,
    );
    if (event != null) writes.add(event);
    if (deckService && methodId == CoreCollectionServices.backendDeckGetMethodId) {
      final id = decks.DeckId.fromBuffer(request).did;
      final hold = gate;
      if (hold != null && targets.contains(id) && !held) {
        if (decks.Deck.fromBuffer(response).id != id) {
          throw StateError('Unexpected actual host collapse target');
        }
        held = true;
        await hold.future;
      }
    }
    return response;
  }

  @override
  Future<apkg_data.Uint8List> runDbCommand(apkg_data.Uint8List request) =>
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

Map<String, List<String>> _hostCollapseRaw(String filename) {
  final db = sqlite3.open(filename, mode: OpenMode.readOnly);
  try {
    registerUnicaseCollation(db);
    return {
      for (final table in [
        'notes', 'cards', 'revlog', 'graves', 'notetypes', 'fields',
        'templates', 'decks', 'deck_config', 'tags', 'config', 'col',
      ])
        table: db.select('SELECT * FROM $table NOT INDEXED')
            .map((row) => jsonEncode(Map<String, Object?>.of(row)))
            .toList()..sort(),
    };
  } finally {
    db.close();
  }
}

void _expectHostCollapseRaw(
  Map<String, List<String>> before,
  Map<String, List<String>> after,
  Map<Int64, bool> changed,
) {
  expect(after.keys, before.keys);
  for (final table in before.keys.where((t) => t != 'decks' && t != 'col')) {
    expect(after[table], before[table], reason: table);
  }
  Map<Int64, Map<String, dynamic>> rows(List<String> input) => {
    for (final row in input.map((s) => jsonDecode(s) as Map<String, dynamic>))
      Int64.parseInt(row['id'].toString()): row,
  };
  final oldDecks = rows(before['decks']!);
  final newDecks = rows(after['decks']!);
  expect(newDecks.keys.toSet(), oldDecks.keys.toSet());
  for (final id in oldDecks.keys) {
    final oldRow = oldDecks[id]!;
    final newRow = newDecks[id]!;
    if (!changed.containsKey(id)) {
      expect(newRow, oldRow, reason: 'untouched deck $id');
      continue;
    }
    final oldCommon = decks.Deck_Common.fromBuffer((oldRow['common'] as List).cast<int>());
    final newCommon = decks.Deck_Common.fromBuffer((newRow['common'] as List).cast<int>());
    expect(newCommon.studyCollapsed, changed[id]);
    expect(newCommon.browserCollapsed, oldCommon.browserCollapsed);
    oldCommon.clearStudyCollapsed();
    newCommon.clearStudyCollapsed();
    expect(newCommon.writeToBuffer(), oldCommon.writeToBuffer());
    expect(newRow['mtime_secs'], greaterThanOrEqualTo(oldRow['mtime_secs']));
    expect(newRow['usn'], -1);
    expect(newRow, Map<String, dynamic>.of(oldRow)
      ..['common'] = newRow['common']
      ..['mtime_secs'] = newRow['mtime_secs']
      ..['usn'] = newRow['usn']);
  }
  final oldCol = jsonDecode(before['col']!.single) as Map<String, dynamic>;
  final newCol = jsonDecode(after['col']!.single) as Map<String, dynamic>;
  expect(newCol['mod'], greaterThanOrEqualTo(oldCol['mod']));
  expect(newCol, Map<String, dynamic>.of(oldCol)..['mod'] = newCol['mod']);
}
