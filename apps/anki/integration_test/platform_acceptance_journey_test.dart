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
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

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
      await tester.runAsync(() async {
        final flows = CoreCollectionFlows(runtime);
        final bytes = await flows.exportApkg(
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
        final sourceHistory = _readClosedHistory(root!, cardId);
        // The review-rating-good button must write the Good rating once.
        expect(sourceHistory.single.ease, 3);

        const query = '"Platform acceptance answer"';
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
