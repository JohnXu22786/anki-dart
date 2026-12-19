/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/import_file.dart' show ImportFile, ImportFilePicker;
import 'package:anki_dart/deck_picker.dart'
    show
        DeckPickerExportDeckRequest,
        DeckPickerExportFormat,
        DeckPickerExportOptions;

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
import 'package:sqlite3/sqlite3.dart';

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

CollectionRuntime _acceptanceRuntime(Directory Function() directory) =>
    CollectionRuntime(
      locationForProfile: (_) async => '${directory().path}/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (_) => NativeCoreBackendTransport.open(
        initRequest: BackendInit().writeToBuffer(),
      ),
      openCoreCollectionForProfile: (_, backend, location) async {
        final root = directory().path;
        final media = await Directory('$root/media').create(recursive: true);
        await backend.openCollection(
          collectionPath: location,
          mediaFolderPath: media.path,
          mediaDbPath: '$root/media.db',
        );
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
