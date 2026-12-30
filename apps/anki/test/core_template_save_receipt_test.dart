// SPDX-License-Identifier: AGPL-3.0-or-later

import 'dart:async';
import 'dart:typed_data';

import 'package:anki_app/card_template_editor_screen.dart';
import 'package:anki_app/collection_card_browser_controller.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_backend_protocol/anki/collection.pb.dart' as collection;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as decks;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart' as types;
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

final _id = Int64(12);

types.Notetype _type() => types.Notetype(
  id: _id,
  name: 'Basic',
  config: types.Notetype_Config(sortFieldIdx: 1, css: '.card {}'),
  fields: [
    types.Notetype_Field(ord: generic.UInt32(val: 0), name: 'Front'),
    types.Notetype_Field(ord: generic.UInt32(val: 1), name: 'Back'),
  ],
  templates: [
    for (var i = 0; i < 2; i++)
      types.Notetype_Template(
        ord: generic.UInt32(val: i),
        name: i == 0 ? 'First' : 'Second',
        config: types.Notetype_Template_Config(
          id: Int64(i + 1),
          qFormat: i == 0 ? '{{Front}}' : '{{Back}}',
          aFormat: i == 0 ? '{{Back}}' : '{{Front}}',
        ),
      ),
  ],
);

final class _WireCore implements CoreBackendTransport {
  types.Notetype type = _type();
  final requests = <(int, int)>[];
  int updates = 0;
  bool loseResponse = false;
  bool invalidDeck = false;
  Completer<void>? getEntered;
  Completer<void>? getRelease;
  Completer<void>? postUpdateReadEntered;
  Completer<void>? postUpdateReadRelease;

  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List request, {
    bool allowConcurrent = false,
  }) async {
    requests.add((serviceId, methodId));
    switch ((serviceId, methodId)) {
      case (23, 6):
        final captured = type.writeToBuffer();
        final gate = getRelease;
        if (gate != null) {
          getRelease = null;
          getEntered!.complete();
          await gate.future;
        }
        return captured;
      case (23, 1):
        updates++;
        type = types.Notetype.fromBuffer(request);
        for (final (i, template) in type.templates.indexed) {
          template.ord = generic.UInt32(val: i);
        }
        if (loseResponse) {
          loseResponse = false;
          throw StateError('injected committed update response loss');
        }
        if (postUpdateReadRelease != null) {
          getEntered = postUpdateReadEntered;
          getRelease = postUpdateReadRelease;
          postUpdateReadRelease = null;
        }
        return collection.OpChanges().writeToBuffer();
      case (7, 8):
        return (invalidDeck
                ? decks.Deck()
                : decks.Deck(normal: decks.Deck_Normal()))
            .writeToBuffer();
      default:
        throw StateError('Unexpected wire command $serviceId/$methodId');
    }
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List request) =>
      throw StateError('Unexpected raw DB command');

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

CollectionRuntime _runtime(Map<ProfileId, _WireCore> owners) =>
    CollectionRuntime(
      locationForProfile: (profile) async =>
          '${profile.value}/collection.anki2',
      coreOwnsCollection: true,
      createCoreBackend: (profile) async => owners[profile]!,
      openCoreCollectionForProfile: (_, _, _) async {},
    );

Future<({Object error, StackTrace stack})?> _heldOutcome<T>(
  Future<T> operation,
) async {
  try {
    await operation;
    return null;
  } on Object catch (error, stack) {
    return (error: error, stack: stack);
  }
}

void main() {
  test(
    'Core save authentic receipt and shared owner generation, no replay',
    () async {
      final backend = _WireCore();
      final runtime = _runtime({ProfileId.defaultId: backend});
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      final first = CollectionCardBrowserController(runtime);
      final another = CollectionCardBrowserController(runtime);
      final a = await first.loadNotetypeTemplates(_id);
      final b = await another.loadNotetypeTemplates(_id);
      expect(a.hasSameValues(b), isTrue);
      expect(a.coreSave!.isCurrent, isTrue);
      expect(b.coreSave!.isCurrent, isTrue);
      await expectLater(another.saveNotetypeTemplates(a), throwsStateError);
      final fabricated = CardTemplateEditorDocument(
        notetypeId: _id,
        notetypeName: a.notetypeName,
        styling: a.styling,
        templates: a.templates,
      );
      await expectLater(
        first.saveNotetypeTemplates(fabricated),
        throwsStateError,
      );
      expect(backend.updates, 0);

      final edit = a.copyWith(styling: '.red {}');
      expect(identical(edit.coreSave, a.coreSave), isTrue);
      final confirmed = await a.coreSave!.save(edit, () {});
      expect(backend.updates, 1);
      expect(confirmed.styling, '.red {}');
      expect(confirmed.coreSave!.isCurrent, isTrue);
      expect(backend.type.config.sortFieldIdx, 1);
      expect(a.coreSave!.isCurrent, isFalse);
      expect(b.coreSave!.isCurrent, isFalse);
      await expectLater(another.saveNotetypeTemplates(b), throwsStateError);
      await expectLater(first.saveNotetypeTemplates(a), throwsStateError);
      expect(backend.updates, 1);

      backend.loseResponse = true;
      final lost = confirmed.copyWith(styling: '.committed {}');
      await expectLater(
        first.saveNotetypeTemplates(lost),
        throwsA(isA<CardTemplateCoreSaveUnconfirmed>()),
      );
      expect(backend.updates, 2);
      expect(backend.type.config.css, '.committed {}');
      await expectLater(first.saveNotetypeTemplates(lost), throwsStateError);
      expect(backend.updates, 2);
      final reloaded = await first.loadNotetypeTemplates(_id);
      expect(reloaded.styling, '.committed {}');
      expect(reloaded.coreSave!.isCurrent, isTrue);
      expect(backend.updates, 2);
      // An actual no-op Update may yield identical wire bytes. Its receipt
      // must still be consumed, but a read-only load alone changes nothing.
      final sameWire = await another.loadNotetypeTemplates(_id);
      expect(reloaded.coreSave!.isCurrent, isTrue);
      expect(sameWire.coreSave!.isCurrent, isTrue);
      final wire = backend.type.writeToBuffer();
      await first.saveNotetypeTemplates(reloaded);
      expect(backend.type.writeToBuffer(), wire);
      expect(backend.updates, 3);
      expect(sameWire.coreSave!.isCurrent, isFalse);
      await expectLater(
        another.saveNotetypeTemplates(sameWire),
        throwsStateError,
      );
      expect(backend.updates, 3);
    },
  );

  test(
    'Core stale full wire and invalid deck are known zero-write failures',
    () async {
      final backend = _WireCore();
      final runtime = _runtime({ProfileId.defaultId: backend});
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      final controller = CollectionCardBrowserController(runtime);
      final stale = await controller.loadNotetypeTemplates(_id);
      final mutation = backend.type.deepCopy()..config.css = '.other {}';
      await runtime.runCoreServiceMethod(23, 1, mutation.writeToBuffer());
      final fresh = await controller.loadNotetypeTemplates(_id);
      await expectLater(
        controller.saveNotetypeTemplates(stale),
        throwsStateError,
      );
      expect(backend.updates, 1);
      expect(stale.coreSave!.isCurrent, isFalse);
      expect(fresh.coreSave!.isCurrent, isTrue);
      backend.invalidDeck = true;
      final invalidDeck = fresh.copyWith(
        templates: [
          fresh.templates.first.copyWith(deck: Int64(999)),
          ...fresh.templates.skip(1),
        ],
      );
      await expectLater(
        controller.saveNotetypeTemplates(invalidDeck),
        throwsStateError,
      );
      expect(backend.updates, 1);
      expect(backend.type.config.css, '.other {}');
      expect(fresh.coreSave!.isCurrent, isTrue);
    },
  );

  test(
    'Core exclusive lease serializes queued mutation during fresh comparison',
    () async {
      final backend = _WireCore();
      final runtime = _runtime({ProfileId.defaultId: backend});
      await runtime.openCore(ProfileId.defaultId);
      var drained = true;
      addTearDown(() async {
        if (drained) await runtime.close();
      });
      final controller = CollectionCardBrowserController(runtime);
      final original = await controller.loadNotetypeTemplates(_id);
      backend.getEntered = Completer<void>();
      final release = backend.getRelease = Completer<void>();
      final started = <Future<({Object error, StackTrace stack})?>>[];
      ({Object error, StackTrace stack})? primary;
      try {
        started.add(
          _heldOutcome(
            controller.saveNotetypeTemplates(
              original.copyWith(styling: '.first {}'),
            ),
          ),
        );
        await backend.getEntered!.future.timeout(const Duration(seconds: 10));
        final competing = backend.type.deepCopy()..config.css = '.second {}';
        started.add(
          _heldOutcome(
            runtime.runCoreServiceMethod(23, 1, competing.writeToBuffer()),
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(backend.updates, 0);
      } on Object catch (error, stack) {
        primary = (error: error, stack: stack);
      } finally {
        if (!release.isCompleted) release.complete();
        try {
          for (final outcome in await Future.wait(
            started,
          ).timeout(const Duration(seconds: 10))) {
            primary ??= outcome;
          }
        } on Object catch (error, stack) {
          drained = false;
          primary ??= (error: error, stack: stack);
        }
      }
      if (primary != null) {
        Error.throwWithStackTrace(primary.error, primary.stack);
      }
      expect(backend.updates, 2);
      expect(backend.type.config.css, '.second {}');
      expect(backend.requests.sublist(backend.requests.length - 4), [
        (23, 6),
        (23, 1),
        (23, 6),
        (23, 1),
      ]);
    },
  );

  test('Core receipt rejects actual profile ABA even when backend object is reused', () async {
    final a = _WireCore();
    final b = _WireCore();
    const second = ProfileId('second');
    final runtime = _runtime({ProfileId.defaultId: a, second: b});
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);
    final controller = CollectionCardBrowserController(runtime);
    final first = await controller.loadNotetypeTemplates(_id);
    await runtime.switchProfile(second, () async {});
    await runtime.openCore(second);
    final other = await controller.loadNotetypeTemplates(_id);
    await expectLater(
      controller.saveNotetypeTemplates(first),
      throwsStateError,
    );
    expect(b.updates, 0);
    await runtime.switchProfile(ProfileId.defaultId, () async {});
    await runtime.openCore(ProfileId.defaultId);
    await expectLater(
      controller.saveNotetypeTemplates(first),
      throwsStateError,
    );
    await expectLater(
      controller.saveNotetypeTemplates(other),
      throwsStateError,
    );
    expect(a.updates, 0);
    expect(b.updates, 0);
  });

  testWidgets('Core destructive confirmation rejects a same-id route ABA', (
    tester,
  ) async {
    final a = _WireCore();
    final runtime = _runtime({ProfileId.defaultId: a});
    await runtime.openCore(ProfileId.defaultId);
    addTearDown(runtime.close);
    final first = CollectionCardBrowserController(runtime);
    final second = CollectionCardBrowserController(runtime);
    final visible = ValueNotifier<CardTemplateEditorPort>(first);
    addTearDown(visible.dispose);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ValueListenableBuilder<CardTemplateEditorPort>(
          valueListenable: visible,
          builder: (_, port, _) =>
              CardTemplateEditorScreen(port: port, notetypeId: _id),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-remove')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('card-template-save')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
    visible.value = second;
    await tester.pump();
    visible.value = first;
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(a.updates, 0);
    expect(find.byKey(const Key('card-template-saved-message')), findsNothing);
    expect(a.type.templates.length, 2);
  });
  testWidgets(
    'Core UI confirms from same receipt without a second generic load, and reloads lost response',
    (tester) async {
      final backend = _WireCore();
      final runtime = _runtime({ProfileId.defaultId: backend});
      await runtime.openCore(ProfileId.defaultId);
      addTearDown(runtime.close);
      final controller = CollectionCardBrowserController(runtime);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CardTemplateEditorScreen(port: controller, notetypeId: _id),
        ),
      );
      await tester.pumpAndSettle();
      final text = find.byKey(const Key('card-template-editor-text'));
      final save = find.byKey(const Key('card-template-save'));
      final oldReads = backend.requests.where((r) => r == (23, 6)).length;
      await tester.enterText(text, '{{Front}} updated');
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(backend.updates, 1);
      expect(backend.requests.where((r) => r == (23, 6)).length, oldReads + 2);
      expect(
        find.byKey(const Key('card-template-saved-message')),
        findsOneWidget,
      );
      backend.loseResponse = true;
      await tester.enterText(text, '{{Front}} committed');
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(backend.updates, 2);
      expect(find.byKey(const Key('card-template-save-error')), findsOneWidget);
      expect(
        find.byKey(const Key('card-template-saved-message')),
        findsNothing,
      );
      final reload = find.byKey(const Key('card-template-editor-reload'));
      expect(reload, findsOneWidget);
      final button = tester.widget<TextButton>(reload);
      expect(button.onPressed, isNotNull);
      await tester.tap(reload);
      await tester.pumpAndSettle();
      expect(backend.updates, 2);
      expect(
        tester.widget<TextField>(text).controller!.text,
        '{{Front}} committed',
      );
    },
  );
  testWidgets(
    'Core UI discards a held post-commit result when another owner becomes the visible target',
    (tester) async {
      final a = _WireCore();
      final b = _WireCore()..type.name = 'Other owner';
      final firstRuntime = _runtime({ProfileId.defaultId: a});
      final secondRuntime = _runtime({ProfileId.defaultId: b});
      await firstRuntime.openCore(ProfileId.defaultId);
      await secondRuntime.openCore(ProfileId.defaultId);
      var drained = true;
      addTearDown(() async {
        if (drained) await firstRuntime.close();
      });
      addTearDown(() async {
        if (drained) await secondRuntime.close();
      });
      final first = CollectionCardBrowserController(firstRuntime);
      final second = CollectionCardBrowserController(secondRuntime);
      final visible = ValueNotifier<CardTemplateEditorPort>(first);
      addTearDown(visible.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ValueListenableBuilder<CardTemplateEditorPort>(
            valueListenable: visible,
            builder: (_, port, _) =>
                CardTemplateEditorScreen(port: port, notetypeId: _id),
          ),
        ),
      );
      await tester.pumpAndSettle();
      a.postUpdateReadEntered = Completer<void>();
      final release = a.postUpdateReadRelease = Completer<void>();
      ({Object error, StackTrace stack})? primary;
      try {
        await tester.enterText(
          find.byKey(const Key('card-template-editor-text')),
          '{{Front}} old owner commit',
        );
        await tester.tap(find.byKey(const Key('card-template-save')));
        for (var i = 0; i < 10 && !a.postUpdateReadEntered!.isCompleted; i++) {
          await tester.pump(const Duration(milliseconds: 10));
        }
        expect(a.postUpdateReadEntered!.isCompleted, isTrue);
        expect(a.updates, 1);
        visible.value = second;
        await tester.pump();
      } on Object catch (error, stack) {
        primary = (error: error, stack: stack);
      } finally {
        if (!release.isCompleted) release.complete();
        try {
          // The UI owns its started save future. Pump the continuation after
          // releasing even when a tap/assertion above failed.
          await tester.pumpAndSettle(
            const Duration(milliseconds: 100),
            EnginePhase.sendSemanticsUpdate,
            const Duration(seconds: 10),
          );
        } on Object catch (error, stack) {
          drained = false;
          primary ??= (error: error, stack: stack);
        }
      }
      if (primary != null) {
        Error.throwWithStackTrace(primary.error, primary.stack);
      }
      expect(a.updates, 1);
      expect(b.updates, 0);
      expect(find.text('Other owner'), findsOneWidget);
      expect(
        find.byKey(const Key('card-template-saved-message')),
        findsNothing,
      );
      expect(find.byKey(const Key('card-template-save-error')), findsNothing);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const Key('card-template-editor-text')),
            )
            .controller!
            .text,
        '{{Front}}',
      );
      expect(
        a.type.templates.first.config.qFormat,
        '{{Front}} old owner commit',
      );
    },
  );
}
