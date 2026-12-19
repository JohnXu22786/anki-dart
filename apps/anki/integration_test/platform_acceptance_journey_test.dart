/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/import_file.dart' show ImportFile;
import 'package:anki_dart/deck_picker.dart'
    show
        DeckPickerExportDeckRequest,
        DeckPickerExportFormat,
        DeckPickerExportOptions;

import 'dart:io';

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
import 'package:anki_backend_protocol/anki/backend.pb.dart' show BackendInit;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android capacity reads the active disposable Core database', (
    tester,
  ) async {
    if (!Platform.isAndroid) return;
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
          channel.invokeMapMethod<String, int>('readActiveProfileCapacity', key);

      try {
        expect(await readAndroidCollectionVolumeCapacity(runtime), isNull);
        expect(await readRawKey('../$key'), isNull);
        expect(await readRawKey(key), isNull);
        await runtime.openCore(profile);
        final before = await db.readAsBytes();
        expect(before, isNotEmpty);
        final measurement = await readAndroidCollectionVolumeCapacity(runtime);
        expect(measurement, isNotNull);
        expect(measurement!.collectionBytes, before.length);
        expect(measurement.availableBytes, greaterThan(0));
        expect(await db.readAsBytes(), before);
        await runtime.close();
        expect(await readAndroidCollectionVolumeCapacity(runtime), isNull);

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
      } finally {
        await runtime.close();
        if (await directory.exists()) await directory.delete(recursive: true);
      }
    });
  });

  testWidgets('Android maintenance menu probes the active Core database', (
    tester,
  ) async {
    if (!Platform.isAndroid) return;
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

  testWidgets('real Core card is revealed and graded in the shared Reviewer', (
    tester,
  ) async {
    const acceptanceProfile = ProfileId('platform-acceptance');
    final previousPreferences = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    Directory? root;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => '${root!.path}/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) => NativeCoreBackendTransport.open(
        initRequest: BackendInit().writeToBuffer(),
      ),
      openCoreCollectionForProfile: (_, backend, location) async {
        final media = Directory('${root!.path}/media');
        await media.create(recursive: true);
        await backend.openCollection(
          collectionPath: location,
          mediaFolderPath: media.path,
          mediaDbPath: '${root!.path}/media.db',
        );
      },
    );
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
      await tester.runAsync(() async {
        final flows = CoreCollectionFlows(runtime);
        final bytes = await flows.exportApkg(
          DeckPickerExportDeckRequest(
            format: DeckPickerExportFormat.apkg,
            deckId: deck.exactId ?? Int64(deck.id),
            options: const DeckPickerExportOptions(includeMedia: true),
          ),
        );
        expect(bytes, isNotEmpty);
        // This collection is disposable. Prove import actually restores a
        // missing note instead of merely matching an existing duplicate.
        await reopenedServices.removeNotes(
          notes.RemoveNotesRequest(cardIds: [cardId]),
        );
        const query = '"Platform acceptance answer"';
        expect((await reopenedServices.searchCards(query)).ids, isEmpty);
        await flows.importFile(
          ImportFile.fromBytes(name: 'journey.apkg', bytes: bytes),
        );
        final restored = (await reopenedServices.searchNotes(query)).ids.single;
        expect((await reopenedServices.getNote(restored)).fields, [
          'Platform acceptance question',
          'Platform acceptance answer',
        ]);
      });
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
