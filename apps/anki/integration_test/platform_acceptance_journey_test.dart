/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart' show DeckPickerDeck;
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:anki_app/reviewer_session_controller.dart'
    show ReviewerSessionController;
import 'package:anki_app/reviewer_voice_recording.dart'
    show ReviewerVoiceMediaAdapter, ReviewerVoiceRecording;
import 'package:anki_backend_protocol/anki/backend.pb.dart' show BackendInit;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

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
    ReviewerSessionController? session;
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
        final defaults = await services.defaultsForAdding();
        final note = await services.newNote(defaults.notetypeId);
        note.fields[0] = 'Platform acceptance question';
        note.fields[1] = 'Platform acceptance answer';
        final saved = await services.addNote(
          notes.AddNoteRequest(note: note, deckId: defaults.deckId),
        );
        cardId = (await services.cardsOfNote(saved.noteId)).cids.single;
        final repository = CollectionDeckPickerRepository(runtime);
        deck = DeckPickerDeck(
          id: defaults.deckId.toInt(),
          exactId: defaults.deckId,
          name: (await services.getDeck(defaults.deckId)).name,
        );
        await repository.selectStudyDeck(deck);
        session = repository.createReviewSession(deck);
        debugPrint('acceptance: seeded card and prepared Reviewer session');
      });

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReviewerScreen(
            controller: session!,
            onClose: () {},
            voiceRecording: ReviewerVoiceRecording(media: _FakeVoiceMedia()),
          ),
        ),
      );
      await _pumpUntil(
        tester,
        () => session!.phase.name == 'question' && !session!.isBusy,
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
      await _pumpUntil(tester, () => session!.phase.name == 'answer');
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
  for (var attempt = 0; attempt < 40 && !done(); attempt++) {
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
  for (var attempt = 0; attempt < 40; attempt++) {
    final card = await tester.runAsync(() => services.getCard(cardId));
    if (card!.queue != 0) return;
    await tester.pump(const Duration(milliseconds: 50));
  }
  fail('Reviewer grade did not persist in Core');
}

final class _FakeVoiceMedia implements ReviewerVoiceMediaAdapter {
  @override
  Future<bool> hasMicrophonePermission() async => false;
  @override
  Future<void> start(String path) async {}
  @override
  Future<String?> stopRecording() async => null;
  @override
  Future<void> play(String path) async {}
  @override
  Future<void> stopPlayback() async {}
  @override
  Stream<void> get playbackCompleted => const Stream<void>.empty();
  @override
  Future<bool> isRecording() async => false;
  @override
  Future<void> dispose() async {}
}
