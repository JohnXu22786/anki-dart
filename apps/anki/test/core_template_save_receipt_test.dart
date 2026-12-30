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
import 'package:flutter/foundation.dart' show debugPrintSynchronously;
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

void _fixtureStage(String stage) {
  debugPrintSynchronously('Core template widget fixture: $stage');
}

// Runtime calls and UI are created in the same widget-test zone. Starting
// operations in runAsync or closing through addTearDown would cross zones
// with the runtime's existing Future queue. Only the event-loop yield here
// is real; it never starts a runtime operation.
Future<void> _fixturePump(WidgetTester tester) async {
  await tester.runAsync(() async {
    await Future<void>.delayed(Duration.zero);
  });
  await tester.pump(const Duration(milliseconds: 10));
}

Future<void> _fixtureUntil(
  WidgetTester tester,
  String stage,
  bool Function() ready, {
  int frames = 30,
  String Function()? diagnostic,
}) async {
  _fixtureStage('$stage: waiting');
  for (var i = 0; i < frames && !ready(); i++) {
    await _fixturePump(tester);
  }
  expect(
    ready(),
    isTrue,
    reason:
        '$stage did not complete within $frames frames'
        '${diagnostic == null ? '' : ': ${diagnostic()}'}',
  );
  _fixtureStage('$stage: complete');
}

final class _FixtureOperation {
  _FixtureOperation(Future<void> Function() operation) {
    // Attach both outcomes immediately in the widget-test zone.
    unawaited(
      Future<void>.sync(operation).then<void>(
        (_) => done = true,
        onError: (Object error, StackTrace stack) {
          failure = (error: error, stack: stack);
          done = true;
        },
      ),
    );
  }

  bool done = false;
  ({Object error, StackTrace stack})? failure;

  Future<void> finish(WidgetTester tester, String stage) async {
    await _fixtureUntil(tester, stage, () => done);
    final error = failure;
    if (error != null) Error.throwWithStackTrace(error.error, error.stack);
  }
}

void _expectFixtureOwner(CollectionRuntime runtime, _WireCore backend) {
  expect(runtime.openProfileId, ProfileId.defaultId);
  expect(identical(runtime.coreBackend, backend), isTrue);
  expect(runtime.coreAdvisoryReady, isTrue);
}

Future<void> _withTemplateWidgetFixture(
  WidgetTester tester,
  List<(CollectionRuntime, _WireCore)> owners,
  Future<void> Function() body, {
  VoidCallback? dispose,
}) async {
  final closeCandidates = <CollectionRuntime>[];
  ({Object error, StackTrace stack})? primary;
  void cleanupFailure(Object error, StackTrace stack, String stage) {
    _fixtureStage('$stage cleanup failed: $error');
    primary ??= (error: error, stack: stack);
  }

  try {
    _fixtureStage('seed ${owners.length} owner(s)');
    for (final (index, pair) in owners.indexed) {
      final (runtime, backend) = pair;
      final opening = _FixtureOperation(
        () => runtime.openCore(ProfileId.defaultId),
      );
      try {
        await opening.finish(tester, 'open owner $index');
      } finally {
        // A completed failure may still own a handle. An unresolved open
        // cannot safely be followed by close on its queued operation.
        if (opening.done) {
          closeCandidates.add(runtime);
        } else {
          _fixtureStage('owner $index open remains unresolved');
        }
      }
      _expectFixtureOwner(runtime, backend);
    }
    await body();
  } on Object catch (error, stack) {
    primary = (error: error, stack: stack);
  } finally {
    var unmounted = false;
    try {
      _fixtureStage('unmount');
      await tester.pumpWidget(const SizedBox.shrink());
      await _fixturePump(tester);
      expect(
        find.byType(CardTemplateEditorScreen, skipOffstage: false),
        findsNothing,
      );
      unmounted = true;
      dispose?.call();
    } on Object catch (error, stack) {
      cleanupFailure(error, stack, 'unmount');
    }
    if (unmounted) {
      for (final (index, runtime) in closeCandidates.reversed.indexed) {
        final closing = _FixtureOperation(runtime.close);
        try {
          await closing.finish(tester, 'close owner $index');
          expect(runtime.openProfileId, isNull);
          expect(runtime.coreBackend, isNull);
        } on Object catch (error, stack) {
          if (!closing.done) {
            _fixtureStage('owner $index close remains unresolved');
          }
          cleanupFailure(error, stack, 'close owner $index');
        }
      }
    } else {
      _fixtureStage('unmount unresolved; runtime retained');
    }
  }
  if (primary != null) {
    Error.throwWithStackTrace(primary!.error, primary!.stack);
  }
}

Future<void> _fixtureLoad(
  WidgetTester tester,
  String text, {
  String? name,
}) async {
  final field = find.byKey(const Key('card-template-editor-text'));
  await _fixtureUntil(tester, 'loaded editor', () {
    if (field.evaluate().length != 1) return false;
    final widget = tester.widget<TextField>(field);
    return widget.controller?.text == text &&
        (name == null || find.text(name).evaluate().length == 1);
  });
  expect(field, findsOneWidget);
  expect(tester.widget<TextField>(field).controller!.text, text);
  expect(ModalRoute.of(tester.element(field))?.isCurrent, isTrue);
}

Future<void> _fixtureEdit(WidgetTester tester, String text) async {
  final field = find.byKey(const Key('card-template-editor-text'));
  expect(field, findsOneWidget);
  await tester.ensureVisible(field);
  await _fixturePump(tester);
  expect(field.hitTestable(), findsOneWidget);
  expect(tester.widget<TextField>(field).enabled, isNot(false));
  await tester.tap(field); // Focus only; no save mutation.
  await _fixturePump(tester);
  expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
  await tester.enterText(field, text);
  // enterText pumps to open the keyboard before injecting text, then idles.
  // Explicitly rebuild the dirty Save button after the actual text change.
  await _fixturePump(tester);
  expect(tester.widget<TextField>(field).controller!.text, text);
  expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);
  _fixtureStage('edited field rendered');
}

Future<void> _fixtureSave(
  WidgetTester tester,
  CollectionRuntime runtime,
  _WireCore backend,
) async {
  final save = find.byKey(const Key('card-template-save'));
  expect(save, findsOneWidget);
  await tester.ensureVisible(save);
  await _fixturePump(tester);
  expect(save.hitTestable(), findsOneWidget);
  expect(tester.widget<TextButton>(save).onPressed, isNotNull);
  expect(ModalRoute.of(tester.element(save))?.isCurrent, isTrue);
  _expectFixtureOwner(runtime, backend);
  _fixtureStage('Save enabled/hit-testable; one tap');
  await tester.tap(save);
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
    ValueNotifier<CardTemplateEditorPort>? mountedVisible;
    await _withTemplateWidgetFixture(tester, [(runtime, a)], () async {
      final first = CollectionCardBrowserController(runtime);
      final second = CollectionCardBrowserController(runtime);
      final visible = mountedVisible = ValueNotifier<CardTemplateEditorPort>(
        first,
      );
      _fixtureStage('mount ABA editor');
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
      await _fixtureLoad(tester, '{{Front}}');
      final remove = find.byKey(const Key('card-template-remove'));
      expect(remove, findsOneWidget);
      await tester.ensureVisible(remove);
      await _fixturePump(tester);
      expect(remove.hitTestable(), findsOneWidget);
      expect(tester.widget<IconButton>(remove).onPressed, isNotNull);
      _fixtureStage('remove enabled/hit-testable; one tap');
      await tester.tap(remove);
      await _fixturePump(tester);
      await _fixtureLoad(tester, '{{Back}}');
      await _fixtureSave(tester, runtime, a);
      final confirmation = find.widgetWithText(FilledButton, 'Save');
      await _fixtureUntil(
        tester,
        'destructive confirmation',
        () =>
            confirmation.evaluate().length == 1 &&
            confirmation.hitTestable().evaluate().length == 1 &&
            ModalRoute.of(tester.element(confirmation))?.animation?.status ==
                AnimationStatus.completed,
      );
      expect(tester.widget<FilledButton>(confirmation).onPressed, isNotNull);
      expect(ModalRoute.of(tester.element(confirmation))?.isCurrent, isTrue);
      final editor = find.byType(CardTemplateEditorScreen, skipOffstage: false);
      final warning = AppLocalizations.of(tester.element(editor))!
          .cardTemplateTargetChangedMessage;
      visible.value = second;
      await _fixturePump(tester);
      expect(
        identical(tester.widget<CardTemplateEditorScreen>(editor).port, second),
        isTrue,
      );
      expect(find.text(warning, skipOffstage: false), findsOneWidget);
      _fixtureStage('switched to B while confirm held');
      visible.value = first;
      await _fixturePump(tester);
      expect(
        identical(tester.widget<CardTemplateEditorScreen>(editor).port, first),
        isTrue,
      );
      expect(find.text(warning, skipOffstage: false), findsOneWidget);
      expect(confirmation.hitTestable(), findsOneWidget);
      _fixtureStage('ABA restored A; one confirm tap');
      await tester.tap(confirmation);
      await _fixtureUntil(
        tester,
        'stale confirmation dismissed',
        () =>
            confirmation.evaluate().isEmpty &&
            find.byType(CircularProgressIndicator).evaluate().isEmpty,
      );
      expect(a.updates, 0);
      expect(
        find.byKey(const Key('card-template-saved-message')),
        findsNothing,
      );
      expect(a.type.templates.length, 2);
    }, dispose: () => mountedVisible?.dispose());
  });

  testWidgets(
    'Core UI confirms from same receipt without a second generic load, and reloads lost response',
    (tester) async {
      final backend = _WireCore();
      final runtime = _runtime({ProfileId.defaultId: backend});
      await _withTemplateWidgetFixture(tester, [(runtime, backend)], () async {
        final controller = CollectionCardBrowserController(runtime);
        _fixtureStage('mount same-receipt editor');
        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: CardTemplateEditorScreen(port: controller, notetypeId: _id),
          ),
        );
        await _fixtureLoad(tester, '{{Front}}');
        final text = find.byKey(const Key('card-template-editor-text'));
        final oldReads = backend.requests.where((r) => r == (23, 6)).length;
        await _fixtureEdit(tester, '{{Front}} updated');
        await _fixtureSave(tester, runtime, backend);
        await _fixtureUntil(
          tester,
          'confirmed readback',
          () =>
              backend.updates == 1 &&
              find
                      .byKey(const Key('card-template-saved-message'))
                      .evaluate()
                      .length ==
                  1,
          diagnostic: () =>
              'updates=${backend.updates}, requests=${backend.requests}',
        );
        expect(backend.updates, 1);
        expect(
          backend.requests.where((r) => r == (23, 6)).length,
          oldReads + 2,
        );
        expect(
          find.byKey(const Key('card-template-saved-message')),
          findsOneWidget,
        );
        backend.loseResponse = true;
        await _fixtureEdit(tester, '{{Front}} committed');
        await _fixtureSave(tester, runtime, backend);
        await _fixtureUntil(
          tester,
          'lost response error',
          () =>
              backend.updates == 2 &&
              find
                      .byKey(const Key('card-template-save-error'))
                      .evaluate()
                      .length ==
                  1,
          diagnostic: () =>
              'updates=${backend.updates}, requests=${backend.requests}',
        );
        expect(backend.updates, 2);
        expect(
          find.byKey(const Key('card-template-save-error')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('card-template-saved-message')),
          findsNothing,
        );
        final reload = find.byKey(const Key('card-template-editor-reload'));
        expect(reload, findsOneWidget);
        await tester.ensureVisible(reload);
        await _fixturePump(tester);
        expect(reload.hitTestable(), findsOneWidget);
        final button = tester.widget<TextButton>(reload);
        expect(button.onPressed, isNotNull);
        _fixtureStage('explicit reload enabled; one tap');
        await tester.tap(reload);
        await _fixtureLoad(tester, '{{Front}} committed');
        expect(backend.updates, 2);
        expect(
          tester.widget<TextField>(text).controller!.text,
          '{{Front}} committed',
        );
      });
    },
  );

  testWidgets(
    'Core UI discards a held post-commit result when another owner becomes the visible target',
    (tester) async {
      final a = _WireCore();
      final b = _WireCore()..type.name = 'Other owner';
      final firstRuntime = _runtime({ProfileId.defaultId: a});
      final secondRuntime = _runtime({ProfileId.defaultId: b});
      ValueNotifier<CardTemplateEditorPort>? mountedVisible;
      await _withTemplateWidgetFixture(
        tester,
        [(firstRuntime, a), (secondRuntime, b)],
        () async {
          final first = CollectionCardBrowserController(firstRuntime);
          final second = CollectionCardBrowserController(secondRuntime);
          final visible = mountedVisible =
              ValueNotifier<CardTemplateEditorPort>(first);
          _fixtureStage('mount first-owner editor');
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
          await _fixtureLoad(tester, '{{Front}}');
          a.postUpdateReadEntered = Completer<void>();
          final release = a.postUpdateReadRelease = Completer<void>();
          ({Object error, StackTrace stack})? primary;
          try {
            await _fixtureEdit(tester, '{{Front}} old owner commit');
            await _fixtureSave(tester, firstRuntime, a);
            // Preserve the prior ten 10ms-frame gate budget, now after an
            // actual enabled Save tap and with real event-loop yields.
            await _fixtureUntil(
              tester,
              'post-commit read entered',
              () => a.postUpdateReadEntered!.isCompleted,
              frames: 10,
              diagnostic: () =>
                  'updates=${a.updates}, requests=${a.requests}, '
                  'errors=${find.byKey(const Key('card-template-save-error')).evaluate().map((e) => (e.widget as Text).data).toList()}',
            );
            expect(a.postUpdateReadEntered!.isCompleted, isTrue);
            expect(a.updates, 1);
            _fixtureStage('held actual post-commit read; updates=1');
            visible.value = second;
            await _fixturePump(tester);
            expect(
              identical(
                tester
                    .widget<CardTemplateEditorScreen>(
                      find.byType(CardTemplateEditorScreen),
                    )
                    .port,
                second,
              ),
              isTrue,
            );
            _fixtureStage('switched visible owner B');
          } on Object catch (error, stack) {
            primary = (error: error, stack: stack);
          } finally {
            if (!release.isCompleted) release.complete();
            _fixtureStage('released post-commit read');
            try {
              await _fixturePump(tester);
              await _fixtureUntil(
                tester,
                'released UI continuation',
                () => find.byType(CircularProgressIndicator).evaluate().isEmpty,
              );
            } on Object catch (error, stack) {
              primary ??= (error: error, stack: stack);
            }
          }
          if (primary != null) {
            Error.throwWithStackTrace(primary.error, primary.stack);
          }
          await _fixtureLoad(tester, '{{Front}}', name: 'Other owner');
          expect(a.updates, 1);
          expect(b.updates, 0);
          expect(find.text('Other owner'), findsOneWidget);
          expect(
            find.byKey(const Key('card-template-saved-message')),
            findsNothing,
          );
          expect(
            find.byKey(const Key('card-template-save-error')),
            findsNothing,
          );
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
        dispose: () => mountedVisible?.dispose(),
      );
    },
  );
}
