/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:anki_app/global_preferences_screen.dart';
import 'package:anki_app/display_import.dart';
import 'package:anki_app/core_collection_flows.dart' show BackupHistoryActions;
import 'package:anki_app/reviewer_display_preferences.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _BackupSettings implements BackupHistoryActions {
  _BackupSettings(this.isBrowserLocal);
  @override
  final bool isBrowserLocal;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _InterleavedStore extends SharedPreferencesAsync {
  @override
  Future<void> setInt(String key, int value) async {
    if (key == 'imported_reviewer_card_zoom') {
      await super.setInt('reviewer_card_zoom', 145);
      await super.setInt('reviewer_image_zoom', 155);
    }
    await super.setInt(key, value);
  }
}

class _A22DuringWriteStore extends SharedPreferencesAsync {
  final writes = <(String, int)>[];

  @override
  Future<void> setInt(String key, int value) async {
    await super.setInt(key, value);
    if (key.startsWith(ReviewerDisplayPreferences.importedPrefix)) {
      writes.add((key, value));
    }
    if (key == 'imported_reviewer_card_zoom') {
      // A separate real SharedPreferencesAsync facade writes a manual
      // setting after the preceding fallback has actually been persisted.
      await SharedPreferencesAsync().setInt('reviewer_image_zoom', 155);
    }
  }
}

class _A22PartialWriteObservation {
  bool failed = false;
  bool readbackReleased = false;
  int recoveredReads = 0;
}

class _A22PartialWriteStore extends SharedPreferencesAsync {
  _A22PartialWriteStore({required this.unknown});
  final bool unknown;
  final attempts = <(String, int)>[];
  final _observation = _A22PartialWriteObservation();
  bool get failed => _observation.failed;
  bool get readbackReleased => _observation.readbackReleased;
  set readbackReleased(bool value) => _observation.readbackReleased = value;
  int get recoveredReads => _observation.recoveredReads;

  @override
  Future<void> setInt(String key, int value) async {
    if (key.startsWith(ReviewerDisplayPreferences.importedPrefix)) {
      attempts.add((key, value));
    }
    if (key == 'imported_reviewer_image_zoom') {
      if (unknown) await super.setInt(key, value);
      _observation.failed = true;
      throw StateError('PRIVATE_SYNTHETIC_WRITE_FAILURE');
    }
    await super.setInt(key, value);
  }

  @override
  Future<Map<String, Object?>> getAll({Set<String>? allowList}) async {
    if (unknown && failed && !readbackReleased) {
      throw StateError('PRIVATE_SYNTHETIC_READBACK_FAILURE');
    }
    final values = await super.getAll(allowList: allowList);
    if (failed && readbackReleased) _observation.recoveredReads++;
    return values;
  }

  @override
  Future<int?> getInt(String key) async {
    if (unknown &&
        failed &&
        !readbackReleased &&
        key == 'imported_reviewer_image_zoom') {
      throw StateError('PRIVATE_SYNTHETIC_READBACK_FAILURE');
    }
    final value = await super.getInt(key);
    if (failed && readbackReleased) _observation.recoveredReads++;
    return value;
  }
}

class _A22HeldReviewObservation {
  bool holdReview = false;
}

class _A22HeldReviewStore extends _A22PartialWriteStore {
  _A22HeldReviewStore() : super(unknown: true);
  final entered = Completer<void>();
  final release = Completer<void>();
  final _reviewObservation = _A22HeldReviewObservation();
  bool get holdReview => _reviewObservation.holdReview;
  set holdReview(bool value) => _reviewObservation.holdReview = value;

  @override
  Future<Map<String, Object?>> getAll({Set<String>? allowList}) async {
    final values = await super.getAll(allowList: allowList);
    if (holdReview && !entered.isCompleted) {
      entered.complete();
      await release.future;
    }
    return values;
  }
}

class _A22EffectiveConflictStore extends SharedPreferencesAsync {
  final attempts = <(String, int)>[];

  @override
  Future<void> setInt(String key, int value) async {
    if (key.startsWith(ReviewerDisplayPreferences.importedPrefix)) {
      attempts.add((key, value));
    }
    await super.setInt(key, value);
    if (key == 'imported_reviewer_card_zoom') {
      await SharedPreferencesAsync().setInt('reviewer_card_zoom', 145);
    }
  }
}

class _A22HeldCommittedStore extends SharedPreferencesAsync {
  final attempts = <(String, int)>[];
  final entered = Completer<void>();
  final release = Completer<void>();

  @override
  Future<void> setInt(String key, int value) async {
    if (key.startsWith(ReviewerDisplayPreferences.importedPrefix)) {
      attempts.add((key, value));
    }
    await super.setInt(key, value);
    if (key == 'imported_reviewer_card_zoom' && !entered.isCompleted) {
      entered.complete();
      await release.future;
    }
  }
}

void main() {
  test('display preferences bound invalid scales and preserve defaults', () {
    final display = ReviewerDisplayPreferences.fromValues({
      'reviewer_card_zoom': -100,
      'reviewer_image_zoom': 900,
      'reviewer_answer_button_size': 'bad',
      'reviewer_keep_screen_on': 1,
    });
    expect(
      [
        display.cardZoom,
        display.imageZoom,
        display.answerButtonSize,
        display.keepScreenOn,
      ],
      [10, 300, 100, false],
    );
  });
  test('legacy reviewer display keys are fallback-only and read-only', () {
    final source = <String, Object?>{
      'cardZoom': 125,
      'imageZoom': 'invalid',
      'keepScreenOn': true,
      'unknownLegacyValue': 'preserved',
      'reviewer_card_zoom': 150,
    };
    final projected = ReviewerDisplayPreferences.withLegacyFallbacks(source);
    expect(
      ReviewerDisplayPreferences.withLegacyFallbacks(projected),
      projected,
    );
    final display = ReviewerDisplayPreferences.fromValues(projected);
    expect(display.cardZoom, 150); // Current preference takes precedence.
    expect(display.imageZoom, 100); // Invalid old value is ignored.
    expect(display.keepScreenOn, isTrue);
    expect(projected['imageZoom'], 'invalid');
    expect(projected['unknownLegacyValue'], 'preserved');
    expect(source, isNot(contains('reviewer_image_zoom')));

    final fallback = ReviewerDisplayPreferences.fromValues(
      ReviewerDisplayPreferences.withLegacyFallbacks({
        'cardZoom': 125,
        'imageZoom': 90,
      }),
    );
    expect(fallback.cardZoom, 125);
    expect(fallback.imageZoom, 90);
    int size(Map<String, Object?> values) =>
        ReviewerDisplayPreferences.fromValues(
          ReviewerDisplayPreferences.withLegacyFallbacks(values),
        ).answerButtonSize;
    expect(size({'answerBtnSize': 130}), 130);
    expect(size({'answerBtnSize': 130, 'answerButtonSize': 125}), 125);
    expect(
      size({'answerButtonSize': 125, 'reviewer_answer_button_size': 100}),
      100,
    );
  });
  test(
    'screen awake requests are ordered and failures do not block release',
    () async {
      final calls = <bool>[];
      var errors = 0;
      final wake = ReviewWakeLock((value) async {
        calls.add(value);
        if (value) throw UnsupportedError('device');
      }, () => errors++);
      final enable = wake.update(true);
      await wake.update(false);
      await enable;
      expect(calls, [true, false]);
      expect(errors, 1);
    },
  );
  testWidgets('reading size restores and resets persisted zoom', (
    tester,
  ) async {
    final store = SharedPreferencesAsync();
    await store.setInt('reviewer_card_zoom', 150);
    await tester.pumpWidget(_app(const GlobalPreferencesScreen()));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Reading and display'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Reading and display'));
    await tester.pumpAndSettle();
    expect(find.text('Card text size: 150%'), findsOneWidget);
    final reset = find.byTooltip('Card text size – Reset to 100%');
    await tester.ensureVisible(reset);
    await tester.pumpAndSettle();
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(await store.getInt('reviewer_card_zoom'), 100);
    final slider = find.descendant(
      of: find.byKey(const ValueKey('reviewer_card_zoom')),
      matching: find.byType(Slider),
    );
    final semantics = tester.getSemantics(slider);
    expect(semantics.label, contains('Card text size'));
    expect(semantics.value, '100%');
    final format = tester.widget<Slider>(slider).semanticFormatterCallback!;
    expect([format(10), format(300)], ['10%', '300%']);
  });
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test(
    'XML display percentages accept exact endpoints and unrounded values',
    () {
      for (final (key, min, max) in [
        ('cardZoom', 10, 300),
        ('imageZoom', 50, 300),
        ('answerButtonSize', 10, 200),
        ('answerBtnSize', 10, 200),
      ]) {
        for (final value in [min, min + 1, max - 1, max]) {
          expect(
            parseDisplayPreferences(
              '<map><int name="$key" value="$value"/></map>',
            ),
            {key: value},
          );
        }
        for (final value in [min - 1, max + 1]) {
          final inspected = inspectDisplayPreferences(
            '<map><int name="$key" value="$value"/></map>',
          );
          expect(inspected.values, isEmpty);
          expect(inspected.entries.single.valid, isFalse);
        }
      }
    },
  );

  testWidgets(
    'all display slider endpoints persist and reload without rounding',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = SharedPreferencesAsync();
      const ranges = [
        ('reviewer_card_zoom', 10, 300),
        ('reviewer_image_zoom', 50, 300),
        ('reviewer_answer_button_size', 10, 200),
      ];
      Future<void> open() async {
        await tester.pumpWidget(
          _app(GlobalPreferencesScreen(preferences: SharedPreferencesAsync())),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Reading and display'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Reading and display'));
        await tester.pumpAndSettle();
      }

      Finder slider(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(Slider),
      );
      for (final (key, min, _) in ranges) {
        await store.setInt(key, min);
        expect(await store.getInt(key), min);
      }
      await open();
      for (final (key, min, max) in ranges) {
        final finder = slider(key);
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        expect(tester.widget<Slider>(finder).value, min);
        expect(await store.getInt(key), min);
        expect(tester.widget<Slider>(finder).min, min);
        expect(tester.widget<Slider>(finder).max, max);
        for (final target in [min, max]) {
          final rect = tester.getRect(finder);
          await tester.tapAt(
            Offset(
              target == min ? rect.left + 1 : rect.right - 1,
              rect.center.dy,
            ),
          );
          await tester.pumpAndSettle();
          expect(await SharedPreferencesAsync().getInt(key), target);
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
      await open();
      for (final (key, _, max) in ranges) {
        await tester.ensureVisible(slider(key));
        expect(tester.widget<Slider>(slider(key)).value, max);
      }
    },
  );

  test('import preserves an edit made during a preceding write', () async {
    final store = _InterleavedStore();
    expect(
      await importDisplayPreferences(store, {
        'cardZoom': 110,
        'imageZoom': 120,
      }),
      1,
    );
    expect(await store.getInt('reviewer_image_zoom'), 155);
    final projected = ReviewerDisplayPreferences.withLegacyFallbacks(
      await store.getAll(),
    );
    expect(ReviewerDisplayPreferences.fromValues(projected).cardZoom, 145);
  });

  test('preview counts unknown keys without exposing values', () {
    for (final known in ['', '<int name="cardZoom" value="100"/>']) {
      final result = inspectDisplayPreferences(
        '<map><string name="account">private</string>$known</map>',
      );
      expect(result.unknown, 1);
      expect(result.names, ['account']);
      expect(
        displayDecisions(result, {})[result.entries.firstWhere(
          (entry) => entry.key == 'account',
        )],
        ImportDecision.unsupported,
      );
      expect(result.total, known.isEmpty ? 1 : 2);
      expect(result.values.keys, known.isEmpty ? isEmpty : ['cardZoom']);
    }
  });

  test('preview explains invalid entries, aliases and preserved values', () {
    final input = inspectDisplayPreferences(
      '<map><int name="answerBtnSize" value="100"/>'
      '<int name="answerButtonSize" value="120"/>'
      '<int name="cardZoom" value="301"/>'
      '<int name="cardZoom" value="99"/>'
      '<int name="imageZoom" value="80"/>'
      '<int name="imageZoom" value="90"/></map>',
    );
    final result = displayDecisions(input, {'reviewer_card_zoom': 101});
    expect(input.entries.map((e) => result[e]), [
      ImportDecision.duplicate,
      ImportDecision.apply,
      ImportDecision.invalid,
      ImportDecision.keep,
      ImportDecision.duplicate,
      ImportDecision.apply,
    ]);
  });

  test('browser imports preserve manual edits and skip invalid siblings', () async {
    final store = SharedPreferencesAsync();
    final values = parseDisplayPreferences(
      '<map><int name="cardZoom" value="0x64"/>'
      '<int name="answerButtonSize" value="201"/>'
      '<int name="relativeCardBrowserFontSize" value="10"/>'
      '<int name="relativeCardBrowserFontSize" value="200"/>'
      '<boolean name="card_browser_show_media_filenames" value="true"/></map>',
    );
    expect(await importDisplayPreferences(store, values), 2);
    expect(await store.getAll(), {
      'imported_relativeCardBrowserFontSize': 200,
      'imported_card_browser_show_media_filenames': true,
    });
    await store.setBool('card_browser_show_media_filenames', false);
    expect(await importDisplayPreferences(store, values), 0);
    final projected = ReviewerDisplayPreferences.withLegacyFallbacks(
      await SharedPreferencesAsync().getAll(),
    );
    expect(projected['card_browser_show_media_filenames'], false);
    expect(projected['relativeCardBrowserFontSize'], 200);
    expect(
      () => parseDisplayPreferences(
        '<map><int name="relativeCardBrowserFontSize" value="201"/></map>',
      ),
      throwsFormatException,
    );
  });

  test('external preferences import is isolated and idempotent', () async {
    final store = SharedPreferencesAsync();
    await store.setInt('reviewer_card_zoom', 150);
    final values = parseDisplayPreferences(
      '<map><int name="cardZoom" value="110"/><int name="answerBtnSize" value="130"/>'
      '<boolean name="keepScreenOn" value="true"/><string name="secret">unused</string></map>',
    );
    expect(await importDisplayPreferences(store, values), 2);
    expect(await importDisplayPreferences(store, values), 0);
    expect(await store.getAll(), {
      'reviewer_card_zoom': 150,
      'imported_reviewer_answer_button_size': 130,
      'imported_reviewer_keep_screen_on': true,
    });
    expect(() => parseDisplayPreferences('<map/>'), throwsFormatException);
    expect(
      () => parseDisplayPreferences(
        '<map><int name="imported_reviewer_card_zoom" value="150"/></map>',
      ),
      throwsFormatException,
    );
  });

  for (final web in [true, false]) {
    testWidgets('search indexes only current backup summary web=$web', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(GlobalPreferencesScreen(backupFlows: _BackupSettings(web))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.search));
      await tester.pumpAndSettle();
      final input = find.byType(TextField);
      await tester.enterText(input, web ? 'snapshots' : 'create collection');
      await tester.pumpAndSettle();
      expect(find.text('Backups'), findsOneWidget);
      await tester.enterText(input, web ? 'create collection' : 'snapshots');
      await tester.pumpAndSettle();
      expect(find.text('Backups'), findsNothing);
    });
  }

  testWidgets('settings search matches localized display controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(const GlobalPreferencesScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.enterText(find.byType(TextField), ' CARD TEXT ');
    await tester.pumpAndSettle();
    expect(find.text('Card text size: 100%'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'XML');
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('(XML)'),
      150,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('(XML)'), findsOneWidget);
    await tester.ensureVisible(find.text('Reading and display'));
    await tester.tap(find.text('Reading and display'));
    await tester.pumpAndSettle();
    expect(find.textContaining('(XML)'), findsNothing);
    await tester.enterText(find.byType(TextField), 'Card text');
    await tester.pumpAndSettle();
    expect(find.text('Card text size: 100%'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text('Search · 0'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.search), findsOneWidget);
  });

  testWidgets('defaults load and controls persist compatible gesture keys', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final preferences = SharedPreferencesAsync();
    await tester.pumpWidget(_app(const GlobalPreferencesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Preferences'), findsOneWidget);
    expect(await preferences.getBool('gestures'), isNull);
    expect(await preferences.getBool('gestureCornerTouch'), isNull);

    await tester.tap(find.byKey(const ValueKey('gestures-enabled')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('gestures'), isTrue);

    await tester.tap(find.byKey(const ValueKey('gesture-corner-touch')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('gestureCornerTouch'), isTrue);

    expect(find.text('Show audio replay control'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('show-audio-play-buttons')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('showAudioPlayButtons'), isFalse);

    await tester.tap(find.byKey(const ValueKey('hide-hard-and-easy')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('hideHardAndEasy'), isTrue);

    await tester.tap(find.byKey(const ValueKey('show-answer-buttons')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('showAnswerButtons'), isFalse);
    expect(
      tester
          .widget<SwitchListTile>(
            find.byKey(const ValueKey('hide-hard-and-easy')),
          )
          .onChanged,
      isNull,
    );

    await tester.tap(find.byKey(const ValueKey('center-vertically')));
    await tester.pumpAndSettle();
    expect(await preferences.getBool('centerVertically'), isTrue);
    await tester.tap(find.byKey(const ValueKey('answer-button-position')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Top').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(await preferences.getString('answerButtonPosition'), 'top');

    await tester.drag(
      find.byKey(const ValueKey('swipe-sensitivity')),
      const Offset(70, 0),
    );
    await tester.pumpAndSettle();
    final sensitivity = await preferences.getInt('swipeSensitivity');
    expect(sensitivity, inInclusiveRange(20, 180));

    await tester.drag(
      find.byKey(const ValueKey('double-tap-timeout')),
      const Offset(70, 0),
    );
    await tester.pumpAndSettle();
    final timeout = await preferences.getInt('doubleTapTimeout');
    expect(timeout, inInclusiveRange(0, 1000));
    expect(timeout! % 10, 0);

    await tester.tap(
      find.byKey(const ValueKey('show-browser-media-filenames')),
    );
    await tester.pumpAndSettle();
    expect(
      await preferences.getBool('card_browser_show_media_filenames'),
      isTrue,
    );

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('browser-font-size')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(
      find.byKey(const ValueKey('browser-font-size')),
      const Offset(70, 0),
    );
    await tester.pumpAndSettle();
    final browserFontSize = await preferences.getInt(
      'relativeCardBrowserFontSize',
    );
    expect(browserFontSize, inInclusiveRange(10, 200));
  });

  testWidgets(
    'English XML display preview preserves valid values, cancel, and apply',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final preferences = SharedPreferencesAsync();
      await preferences.setInt('reviewer_card_zoom', 175);
      const xml =
          '<map>'
          '<int name="cardZoom" value="299"/>'
          '<int name="imageZoom" value="300"/>'
          '<int name="answerButtonSize" value="199"/>'
          '<int name="cardZoom" value="301"/>'
          '<int name="imageZoom" value="49"/>'
          '<int name="answerButtonSize" value="201"/>'
          '<string name="unknownDisplay" value="private"/></map>';
      final original = await preferences.getAll();
      Future<void> reopenSettings() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          _app(
            GlobalPreferencesScreen(
              preferences: SharedPreferencesAsync(),
              displayPicker: () async => inspectDisplayPreferences(xml),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      Future<void> expandDisplay() async {
        final heading = find.text('Reading and display');
        await tester.scrollUntilVisible(
          heading,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(heading);
        await tester.pumpAndSettle();
      }

      Future<void> openDisplayPreview() async {
        await expandDisplay();
        final picker = find.textContaining('(XML)');
        await tester.ensureVisible(picker);
        await tester.pumpAndSettle();
        await tester.tap(picker);
        await tester.pumpAndSettle();
      }

      await reopenSettings();
      await openDisplayPreview();
      final strings = AppLocalizations.of(
        tester.element(find.byType(GlobalPreferencesScreen)),
      )!;
      expect(find.byType(AlertDialog), findsOneWidget);
      final previewList = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(ListView),
      );
      final previewScroll = find
          .descendant(of: previewList, matching: find.byType(Scrollable))
          .first;
      Future<void> expectPreviewEntry(String text) async {
        final entry = find.textContaining(text);
        await tester.scrollUntilVisible(entry, 120, scrollable: previewScroll);
        expect(entry, findsOneWidget);
      }

      await expectPreviewEntry('#1 cardZoom · ${strings.displayImportKeep}');
      await expectPreviewEntry('#2 imageZoom · ${strings.importDeck}');
      await expectPreviewEntry('#3 answerButtonSize · ${strings.importDeck}');
      await expectPreviewEntry('#4 cardZoom · ${strings.displayImportInvalid}');
      await expectPreviewEntry(
        '#5 imageZoom · ${strings.displayImportInvalid}',
      );
      await expectPreviewEntry(
        '#6 answerButtonSize · ${strings.displayImportInvalid}',
      );
      await expectPreviewEntry(
        '#7 unknownDisplay · ${strings.displayUnknownKeys}',
      );
      await tester.tap(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextButton),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(await preferences.getAll(), original);

      await reopenSettings();
      await openDisplayPreview();
      final confirm = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      expect(confirm, findsOneWidget);
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(await preferences.getInt('reviewer_card_zoom'), 175);
      expect(await preferences.getInt('imported_reviewer_image_zoom'), 300);
      expect(
        await preferences.getInt('imported_reviewer_answer_button_size'),
        199,
      );
      expect(await preferences.getInt('imported_reviewer_card_zoom'), isNull);
      expect(await preferences.getInt('imported_cardZoom'), isNull);
      expect(await preferences.getInt('imported_imageZoom'), isNull);
      expect(await preferences.getInt('imported_answerButtonSize'), isNull);
      expect(await preferences.getInt('imported_answerBtnSize'), isNull);
      expect(await preferences.getInt('imported_unknownDisplay'), isNull);
      expect(
        await importDisplayPreferences(
          SharedPreferencesAsync(),
          parseDisplayPreferences(xml),
        ),
        0,
      );
      final applied = await SharedPreferencesAsync().getAll();
      await reopenSettings();
      await expandDisplay();
      for (final (key, expected) in [
        ('reviewer_card_zoom', 175),
        ('reviewer_image_zoom', 300),
        ('reviewer_answer_button_size', 199),
      ]) {
        final slider = find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(Slider),
        );
        await tester.ensureVisible(slider);
        await tester.pumpAndSettle();
        expect(tester.widget<Slider>(slider).value, expected);
      }
      expect(await SharedPreferencesAsync().getAll(), applied);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Arabic XML preview keeps indexed decisions and keyboard access', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: GlobalPreferencesScreen(
          displayPicker: () async => inspectDisplayPreferences(
            '<map><int name="cardZoom" value="110"/>'
            '${List.filled(22, '<int name="unknown" value="12345"/>').join()}</map>',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final heading = find.text('القراءة والعرض');
    await tester.scrollUntilVisible(
      heading,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(heading);
    await tester.pumpAndSettle();
    final pick = find.textContaining('(XML)');
    await tester.ensureVisible(pick);
    await tester.pumpAndSettle();
    await tester.tap(pick);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('حجم نص البطاقة'), findsWidgets);
    final list = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(ListView),
    );
    await tester.scrollUntilVisible(
      find.textContaining('#23 '),
      180,
      scrollable: find
          .descendant(of: list, matching: find.byType(Scrollable))
          .first,
    );
    expect(find.textContaining('12345'), findsNothing);
    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(FilledButton),
    );
    await tester.ensureVisible(confirm);
    await tester.pumpAndSettle();
    expect(tester.getSemantics(confirm).label, contains('استيراد'));
    for (var i = 0; i < 5; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      if (tester.getSemantics(confirm).flagsCollection.isFocused ==
          Tristate.isTrue) {
        break;
      }
    }
    expect(
      tester.getSemantics(confirm).flagsCollection.isFocused,
      Tristate.isTrue,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(
      await SharedPreferencesAsync().getInt('imported_reviewer_card_zoom'),
      isNull,
    );
  });

  testWidgets('preferences layout fits narrow and wide viewports', (
    tester,
  ) async {
    tester.view.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [const Size(320, 640), const Size(1200, 900)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(_app(const GlobalPreferencesScreen()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byKey(const ValueKey('app-theme')));
      expect(find.byKey(const ValueKey('app-language')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets(
    'theme and language retain the AnkiDroid keys and update app consumers',
    (tester) async {
      final preferences = SharedPreferencesAsync();
      ThemeMode? changedTheme;
      Locale? changedLocale;
      await tester.pumpWidget(
        _app(
          GlobalPreferencesScreen(
            preferences: preferences,
            onThemeModeChanged: (value) => changedTheme = value,
            onLocaleChanged: (value) => changedLocale = value,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('app-theme')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark').last);
      await tester.pumpAndSettle();
      expect(await preferences.getString('appTheme'), '2');
      expect(changedTheme, ThemeMode.dark);

      await tester.tap(find.byKey(const ValueKey('app-language')));
      await tester.pumpAndSettle();
      final afOption = find.byKey(const ValueKey('language-option-af'));
      await tester.ensureVisible(afOption);
      await tester.pumpAndSettle();
      // Flutter's dropdown overlay reuses a clipped list item render object;
      // the selected menu route still handles this gesture at the item center.
      await tester.tap(afOption, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(await preferences.getString('language'), 'af');
      expect(changedLocale, const Locale('af'));
    },
  );
  testWidgets(
    'A22-08 confirmed preview cannot enlarge its originally admitted keys',
    (tester) async {
      final live = SharedPreferencesAsync();
      await live.setInt('reviewer_card_zoom', 175);
      await live.setString('unknownDisplay', 'preserved-unknown');
      await live.setString('unrelated', 'preserved-unrelated');
      const xml =
          '<map><int name="cardZoom" value="299"/>'
          '<int name="imageZoom" value="251"/>'
          '<int name="answerButtonSize" value="199"/>'
          '<int name="imageZoom" value="301"/>'
          '<string name="unknownDisplay" value="PRIVATE_FIXTURE_VALUE"/></map>';
      await _a22OpenPreview(tester, SharedPreferencesAsync(), xml);
      final strings = AppLocalizations.of(
        tester.element(find.byType(GlobalPreferencesScreen)),
      )!;
      await _a22PreviewEntry(
        tester,
        '#1 cardZoom · ${strings.displayImportKeep}',
      );
      await _a22PreviewEntry(tester, '#2 imageZoom · ${strings.importDeck}');
      await _a22PreviewEntry(
        tester,
        '#3 answerButtonSize · ${strings.importDeck}',
      );
      await _a22PreviewEntry(
        tester,
        '#4 imageZoom · ${strings.displayImportInvalid}',
      );
      await _a22PreviewEntry(
        tester,
        '#5 unknownDisplay · ${strings.displayUnknownKeys}',
      );
      expect(find.textContaining('PRIVATE_FIXTURE_VALUE'), findsNothing);

      // The first key was explicitly Keep when the user saw the preview.
      // The third was Apply but the user has since saved a manual value.
      final other = SharedPreferencesAsync();
      await other.remove('reviewer_card_zoom');
      await other.setInt('reviewer_answer_button_size', 133);
      final afterExternal = await other.getAll();
      expect(afterExternal, {
        'reviewer_answer_button_size': 133,
        'unknownDisplay': 'preserved-unknown',
        'unrelated': 'preserved-unrelated',
      });
      await _a22ConfirmPreview(tester);
      expect(find.byType(AlertDialog), findsNothing);
      final actual = await SharedPreferencesAsync().getAll();
      expect(actual, {...afterExternal, 'imported_reviewer_image_zoom': 251});
      final display = ReviewerDisplayPreferences.fromValues(
        ReviewerDisplayPreferences.withLegacyFallbacks(actual),
      );
      expect(display.cardZoom, 100);
      expect(display.imageZoom, 251);
      expect(display.answerButtonSize, 133);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A22-08 cancel and per-write cross-instance edits preserve exact preferences',
    (tester) async {
      final other = SharedPreferencesAsync();
      await other.setString('unrelated', 'same');
      final writer = _A22DuringWriteStore();
      const xml =
          '<map><int name="cardZoom" value="99"/>'
          '<int name="imageZoom" value="151"/>'
          '<int name="answerButtonSize" value="199"/>'
          '<int name="answerBtnSize" value="125"/>'
          '<boolean name="keepScreenOn" value="true"/>'
          '<boolean name="card_browser_show_media_filenames" value="false"/>'
          '<int name="relativeCardBrowserFontSize" value="101"/>'
          '<string name="unknownDisplay" value="PRIVATE_FIXTURE_VALUE"/></map>';
      final initial = await other.getAll();
      await _a22OpenPreview(tester, writer, xml);
      final strings = AppLocalizations.of(
        tester.element(find.byType(GlobalPreferencesScreen)),
      )!;
      await _a22PreviewEntry(
        tester,
        '#3 answerButtonSize · ${strings.importDeck}',
      );
      await _a22PreviewEntry(
        tester,
        '#4 answerBtnSize · ${strings.displayImportDuplicate}',
      );
      final cancel = find
          .descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextButton),
          )
          .hitTestable();
      expect(cancel, findsOneWidget);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(await SharedPreferencesAsync().getAll(), initial);
      expect(writer.writes, isEmpty);
      expect(find.byType(AlertDialog), findsNothing);

      await _a22OpenPreview(tester, writer, xml);
      await other.setInt('reviewer_answer_button_size', 133);
      await _a22ConfirmPreview(tester);
      expect(writer.writes, [
        ('imported_relativeCardBrowserFontSize', 101),
        ('imported_reviewer_card_zoom', 99),
      ]);
      final readback = await SharedPreferencesAsync().getAll();
      expect(readback, {
        ...initial,
        'reviewer_answer_button_size': 133,
        'reviewer_image_zoom': 155,
        'imported_relativeCardBrowserFontSize': 101,
        'imported_card_browser_show_media_filenames': false,
        'imported_reviewer_card_zoom': 99,
        'imported_reviewer_keep_screen_on': true,
      });
      final display = ReviewerDisplayPreferences.fromValues(
        ReviewerDisplayPreferences.withLegacyFallbacks(readback),
      );
      expect(
        [
          display.cardZoom,
          display.imageZoom,
          display.answerButtonSize,
          display.keepScreenOn,
        ],
        [99, 155, 133, true],
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A22-08 preview exposes supported current and proposed typed values only',
    (tester) async {
      final store = SharedPreferencesAsync();
      await store.setInt('reviewer_card_zoom', 175);
      const xml =
          '<map><int name="cardZoom" value="299"/>'
          '<int name="imageZoom" value="251"/>'
          '<string name="unknownDisplay" value="PRIVATE_FIXTURE_VALUE"/></map>';
      final initial = await store.getAll();
      await _a22OpenPreview(tester, SharedPreferencesAsync(), xml);
      final strings = AppLocalizations.of(
        tester.element(find.byType(GlobalPreferencesScreen)),
      )!;
      await _a22PreviewEntry(
        tester,
        '#1 cardZoom · ${strings.displayImportKeep}',
      );
      final dialog = find.byType(AlertDialog);
      // Assert actual visible values within the preview, not private raw
      // XML or a disconnected calculation of the proposed settings.
      expect(
        find.descendant(of: dialog, matching: find.textContaining('175')),
        findsWidgets,
      );
      expect(
        find.descendant(of: dialog, matching: find.textContaining('299')),
        findsWidgets,
      );
      await _a22PreviewEntry(tester, '#2 imageZoom · ${strings.importDeck}');
      expect(
        find.descendant(of: dialog, matching: find.textContaining('251')),
        findsWidgets,
      );
      await _a22PreviewEntry(
        tester,
        '#3 unknownDisplay · ${strings.displayUnknownKeys}',
      );
      expect(find.textContaining('PRIVATE_FIXTURE_VALUE'), findsNothing);
      await _a22ConfirmPreview(tester);
      expect(await SharedPreferencesAsync().getAll(), {
        ...initial,
        'imported_reviewer_image_zoom': 251,
      });
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A22-08 old preview confirmation cannot revive after actual route cover ABA',
    (tester) async {
      final store = SharedPreferencesAsync();
      await store.setString('unrelated', 'unchanged');
      final initial = await store.getAll();
      await _a22OpenPreview(
        tester,
        SharedPreferencesAsync(),
        '<map><int name="cardZoom" value="199"/></map>',
      );
      final confirm = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      expect(confirm.hitTestable(), findsOneWidget);
      final settings = find.byType(GlobalPreferencesScreen);
      final originalState = tester.state(settings);
      final context = tester.element(confirm);
      expect(ModalRoute.of(context)?.isCurrent, isTrue);
      final obsolete = tester.widget<FilledButton>(confirm).onPressed!;
      final navigator = Navigator.of(context);
      const coverKey = Key('a22-08-real-route-cover');
      final returned = navigator.push<void>(
        MaterialPageRoute(
          builder: (_) =>
              const Scaffold(body: Text('Cover import preview', key: coverKey)),
        ),
      );
      await tester.pumpAndSettle();
      final cover = find.byKey(coverKey);
      expect(cover, findsOneWidget);
      expect(ModalRoute.of(tester.element(cover))?.isCurrent, isTrue);
      navigator.pop();
      await tester.pumpAndSettle();
      await returned;
      expect(cover, findsNothing);
      // The pre-cover callback is explicitly old. Invoking it once is not
      // a second user confirmation or a retry of an attempted write.
      obsolete();
      await tester.pumpAndSettle();
      expect(await SharedPreferencesAsync().getAll(), initial);
      expect(tester.takeException(), isNull);
      // A genuinely fresh user preview on the SAME mounted settings screen
      // must still be usable; the stale callback cannot poison subsequent work.
      if (find.byType(AlertDialog).evaluate().isNotEmpty) {
        final cancel = find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextButton),
            )
            .hitTestable();
        expect(cancel, findsOneWidget);
        await tester.tap(cancel);
        await tester.pumpAndSettle();
      }
      expect(find.byType(AlertDialog), findsNothing);
      expect(tester.state(settings), same(originalState));
      await _a22PickCurrentPreview(tester);
      expect(tester.state(settings), same(originalState));
      await _a22ConfirmPreview(tester);
      expect(await SharedPreferencesAsync().getAll(), {
        ...initial,
        'imported_reviewer_card_zoom': 199,
      });
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A22-08 normal preview refuses legacy hidden value outside current native domain',
    (tester) async {
      final store = SharedPreferencesAsync();
      await store.setString('unrelated', 'unchanged');
      final initial = await store.getAll();
      // XML itself carries no provenance/version. The normal import preview
      // uses the current hidden control domain, not a guess that the source
      // was an older Android version.
      const xml =
          '<map><int name="answerBtnSize" value="99"/>'
          '<int name="imageZoom" value="251"/></map>';
      await _a22OpenPreview(tester, SharedPreferencesAsync(), xml);
      final strings = AppLocalizations.of(
        tester.element(find.byType(GlobalPreferencesScreen)),
      )!;
      await _a22PreviewEntry(
        tester,
        '#1 answerBtnSize · ${strings.displayImportInvalid}',
      );
      final dialog = find.byType(AlertDialog);
      // The normal preview must explain the typed legacy-compatible value
      // and its current native domain, without silently authorizing it.
      for (final text in ['99', '100', '200']) {
        expect(
          find.descendant(of: dialog, matching: find.textContaining(text)),
          findsWidgets,
        );
      }
      await _a22PreviewEntry(tester, '#2 imageZoom · ${strings.importDeck}');
      await _a22ConfirmPreview(tester);
      expect(await SharedPreferencesAsync().getAll(), {
        ...initial,
        'imported_reviewer_image_zoom': 251,
      });
      expect(tester.takeException(), isNull);
    },
  );

  test('A22-08 generic XML legacy compatibility and typed readback', () async {
    final previous = SharedPreferencesAsyncPlatform.instance;
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
    for (final (key, target, min, max) in [
      ('cardZoom', 'reviewer_card_zoom', 10, 300),
      ('imageZoom', 'reviewer_image_zoom', 50, 300),
      ('answerButtonSize', 'reviewer_answer_button_size', 10, 200),
      ('answerBtnSize', 'reviewer_answer_button_size', 10, 200),
      ('relativeCardBrowserFontSize', 'relativeCardBrowserFontSize', 10, 200),
    ]) {
      for (final value in [min, min + 1, max - 1, max]) {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final store = SharedPreferencesAsync();
        await store.setString('unrelated', 'unchanged');
        final result = inspectDisplayPreferences(
          '<map><int name="$key" value="$value"/></map>',
        );
        expect(result.values, {key: value});
        expect(result.entries.single.valid, isTrue);
        expect(
          displayDecisions(result, {})[result.entries.single],
          ImportDecision.apply,
        );
        expect(await importDisplayPreferences(store, result.values), 1);
        final reopened = SharedPreferencesAsync();
        final raw = await reopened.getAll();
        expect(raw, {'unrelated': 'unchanged', 'imported_$target': value});
        expect(
          ReviewerDisplayPreferences.withLegacyFallbacks(raw)[target],
          value,
        );
      }
      for (final invalid in [min - 1, max + 1]) {
        final result = inspectDisplayPreferences(
          '<map><int name="$key" value="$invalid"/></map>',
        );
        expect(result.values, isEmpty, reason: '$key compatible XML range');
        expect(result.entries.single.valid, isFalse);
        expect(
          displayDecisions(result, {})[result.entries.single],
          ImportDecision.invalid,
        );
      }
    }
    for (final (key, target) in [
      ('keepScreenOn', 'reviewer_keep_screen_on'),
      (
        'card_browser_show_media_filenames',
        'card_browser_show_media_filenames',
      ),
    ]) {
      for (final value in [true, false]) {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final store = SharedPreferencesAsync();
        final result = inspectDisplayPreferences(
          '<map><boolean name="$key" value="$value"/></map>',
        );
        expect(result.values, {key: value});
        expect(await importDisplayPreferences(store, result.values), 1);
        expect(await SharedPreferencesAsync().getAll(), {
          'imported_$target': value,
        });
      }
      final invalid = inspectDisplayPreferences(
        '<map><boolean name="$key" value="invalid"/></map>',
      );
      expect(invalid.values, isEmpty);
      expect(invalid.entries.single.valid, isFalse);
    }

    // Existing persisted hidden-key values and the generic legacy importer
    // retain historic 10–99 compatibility. The normal user-facing preview
    // must separately identify the current native domain (100–200).
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final store = SharedPreferencesAsync();
    await store.setInt('answerBtnSize', 99);
    final raw = await SharedPreferencesAsync().getAll();
    expect(
      ReviewerDisplayPreferences.fromValues(
        ReviewerDisplayPreferences.withLegacyFallbacks(raw),
      ).answerButtonSize,
      99,
    );
    expect(raw, {'answerBtnSize': 99});

    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final legacy = inspectDisplayPreferences(
      '<map><int name="answerBtnSize" value="99"/></map>',
    );
    expect(legacy.values, {'answerBtnSize': 99});
    expect(
      await importDisplayPreferences(SharedPreferencesAsync(), legacy.values),
      1,
    );
    final legacyRaw = await SharedPreferencesAsync().getAll();
    expect(legacyRaw, {'imported_reviewer_answer_button_size': 99});
    expect(
      ReviewerDisplayPreferences.fromValues(
        ReviewerDisplayPreferences.withLegacyFallbacks(legacyRaw),
      ).answerButtonSize,
      99,
    );

    final duplicate = inspectDisplayPreferences(
      '<map><int name="answerButtonSize" value="199"/>'
      '<int name="answerBtnSize" value="125"/>'
      '<int name="answerButtonSize" value="201"/>'
      '<string name="unknownDisplay" value="PRIVATE_FIXTURE_VALUE"/></map>',
    );
    final decisions = displayDecisions(duplicate, {});
    expect(duplicate.entries.map((entry) => decisions[entry]), [
      ImportDecision.apply,
      ImportDecision.duplicate,
      ImportDecision.invalid,
      ImportDecision.unsupported,
    ]);
    expect(
      ReviewerDisplayPreferences.fromValues(
        ReviewerDisplayPreferences.withLegacyFallbacks(duplicate.values),
      ).answerButtonSize,
      199,
    );
  });

  testWidgets(
    'A22-08 invalid later hidden alias does not suppress earlier valid row',
    (tester) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      for (final (xml, firstKey, firstApply, secondKey, secondApply, expected)
          in [
            (
              '<map><int name="answerBtnSize" value="125"/>'
                  '<int name="answerBtnSize" value="99"/></map>',
              'answerBtnSize',
              true,
              'answerBtnSize',
              false,
              125,
            ),
            (
              '<map><int name="answerButtonSize" value="201"/>'
                  '<int name="answerBtnSize" value="125"/></map>',
              'answerButtonSize',
              false,
              'answerBtnSize',
              true,
              125,
            ),
            (
              '<map><int name="answerButtonSize" value="199"/>'
                  '<int name="answerBtnSize" value="99"/></map>',
              'answerButtonSize',
              true,
              'answerBtnSize',
              false,
              199,
            ),
          ]) {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final store = SharedPreferencesAsync();
        await store.setString('unrelated', 'untouched');
        final before = await store.getAll();
        await _a22OpenPreview(tester, store, xml);
        final strings = AppLocalizations.of(
          tester.element(find.byType(GlobalPreferencesScreen)),
        )!;
        String reason(bool applied) =>
            applied ? strings.importDeck : strings.displayImportInvalid;
        await _a22PreviewEntry(tester, '#1 $firstKey · ${reason(firstApply)}');
        await _a22PreviewEntry(
          tester,
          '#2 $secondKey · ${reason(secondApply)}',
        );
        await _a22ConfirmPreview(tester);
        expect(await SharedPreferencesAsync().getAll(), {
          ...before,
          'imported_reviewer_answer_button_size': expected,
        });
        expect(tester.takeException(), isNull);
      }
    },
  );

  for (final heldPicker in [true, false]) {
    testWidgets(
      'A22-08 actual preference owner ABA invalidates ${heldPicker ? 'held picker' : 'old preview'}',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        // Independent actual facade identities over the existing disposable
        // in-memory preference platform, not a new OS-level profile claim.
        final a = SharedPreferencesAsync();
        final b = SharedPreferencesAsync();
        var active = a;
        await a.setString('unrelated', 'untouched');
        final before = await a.getAll();
        final entered = Completer<void>();
        final held = Completer<DisplayImport?>();
        var picks = 0;
        const xml = '<map><int name="cardZoom" value="199"/></map>';
        late StateSetter updateOwner;
        Future<DisplayImport?> picker() {
          picks++;
          if (heldPicker && picks == 1) {
            entered.complete();
            return held.future;
          }
          return Future.value(inspectDisplayPreferences(xml));
        }

        try {
          await tester.pumpWidget(
            _app(
              StatefulBuilder(
                builder: (_, setState) {
                  updateOwner = setState;
                  return GlobalPreferencesScreen(
                    preferences: active,
                    displayPicker: picker,
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();
          final settings = find.byType(GlobalPreferencesScreen);
          final oldState = tester.state(settings);
          final heading = find.text('Reading and display');
          await tester.scrollUntilVisible(
            heading,
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          await tester.tap(heading.hitTestable());
          await tester.pumpAndSettle();
          final pick = find.textContaining('(XML)');
          await tester.ensureVisible(pick);
          await tester.pumpAndSettle();
          expect(pick.hitTestable(), findsOneWidget);
          await tester.tap(pick);
          await tester.pump();
          VoidCallback? oldConfirm;
          if (heldPicker) {
            expect(entered.isCompleted, isTrue);
            expect(held.isCompleted, isFalse);
            expect(find.byType(AlertDialog), findsNothing);
          } else {
            await tester.pumpAndSettle();
            final confirm = find
                .descendant(
                  of: find.byType(AlertDialog),
                  matching: find.byType(FilledButton),
                )
                .hitTestable();
            expect(confirm, findsOneWidget);
            oldConfirm = tester.widget<FilledButton>(confirm).onPressed;
            expect(oldConfirm, isNotNull);
          }
          updateOwner(() => active = b);
          await tester.pump();
          expect(tester.state(settings), same(oldState));
          updateOwner(() => active = a);
          await tester.pump();
          expect(tester.state(settings), same(oldState));
          if (heldPicker) {
            held.complete(inspectDisplayPreferences(xml));
          } else {
            oldConfirm!();
          }
          await tester.pumpAndSettle();
          expect(await SharedPreferencesAsync().getAll(), before);
          expect(tester.takeException(), isNull);
          if (heldPicker) {
            expect(find.byType(AlertDialog), findsNothing);
          }
          if (find.byType(AlertDialog).evaluate().isNotEmpty) {
            final cancel = find
                .descendant(
                  of: find.byType(AlertDialog),
                  matching: find.byType(TextButton),
                )
                .hitTestable();
            expect(cancel, findsOneWidget);
            await tester.tap(cancel);
            await tester.pumpAndSettle();
          }
          expect(tester.state(settings), same(oldState));
          await _a22PickCurrentPreview(tester);
          expect(picks, 2);
          await _a22ConfirmPreview(tester);
          expect(tester.state(settings), same(oldState));
          expect(await SharedPreferencesAsync().getAll(), {
            ...before,
            'imported_reviewer_card_zoom': 199,
          });
          expect(tester.takeException(), isNull);
        } finally {
          if (!held.isCompleted) held.complete(null);
        }
      },
    );
  }

  for (final unknown in [false, true]) {
    testWidgets(
      'A22-08 actual partial import reports ${unknown ? 'unconfirmed readback' : 'known rejected write'} without replay',
      (tester) async {
        final writer = _A22PartialWriteStore(unknown: unknown);
        final other = SharedPreferencesAsync();
        await other.setString('unrelated', 'untouched');
        final before = await other.getAll();
        const xml =
            '<map><int name="cardZoom" value="99"/>'
            '<int name="imageZoom" value="151"/>'
            '<int name="answerButtonSize" value="199"/></map>';
        await _a22OpenPreview(tester, writer, xml);
        await _a22ConfirmPreview(tester);
        expect(writer.failed, isTrue);
        expect(writer.attempts, [
          ('imported_reviewer_card_zoom', 99),
          ('imported_reviewer_image_zoom', 151),
        ]);
        // The old importer must not retry or attempt a later key after
        // a real preceding success followed by a failed write response.
        expect(await SharedPreferencesAsync().getAll(), {
          ...before,
          'imported_reviewer_card_zoom': 99,
          if (unknown) 'imported_reviewer_image_zoom': 151,
        });
        final status = find.byKey(
          const ValueKey('display-import-result-summary'),
        );
        expect(status, findsOneWidget);
        Finder keyed(String key) => find.descendant(
          of: status,
          matching: find.byKey(ValueKey(key)),
          matchRoot: true,
        );
        void oneVisibleCount(String key) {
          final count = keyed(key);
          expect(count, findsOneWidget);
          expect(
            find.descendant(
              of: count,
              matching: find.textContaining(RegExp(r'\b1\b')),
              matchRoot: true,
            ),
            findsWidgets,
          );
        }

        oneVisibleCount('display-import-result-confirmed-count');
        oneVisibleCount(
          unknown
              ? 'display-import-result-unconfirmed-count'
              : 'display-import-result-observed-unchanged-count',
        );
        oneVisibleCount('display-import-result-not-attempted-count');

        // These keys identify distinct visible per-setting states, not
        // an English substring from a generic whole-file failure banner.
        for (final (key, state) in [
          ('reviewer_card_zoom', 'confirmed'),
          (
            'reviewer_image_zoom',
            unknown ? 'unconfirmed' : 'observed-unchanged',
          ),
          ('reviewer_answer_button_size', 'not-attempted'),
        ]) {
          final row = keyed('display-import-result:$key:$state');
          expect(row, findsOneWidget);
          await tester.ensureVisible(row);
          await tester.pumpAndSettle();
          expect(
            tester
                .getRect(row)
                .overlaps(
                  Offset.zero &
                      (tester.view.physicalSize / tester.view.devicePixelRatio),
                ),
            isTrue,
          );
          final label = tester.widget<Text>(row);
          expect(
            (label.data ?? label.textSpan?.toPlainText() ?? '').trim(),
            isNotEmpty,
          );
        }
        final strings = AppLocalizations.of(
          tester.element(find.byType(GlobalPreferencesScreen)),
        )!;
        expect(
          find.text(strings.importComplete('${strings.displayHeading} · 3')),
          findsNothing,
        );
        expect(find.textContaining('PRIVATE_SYNTHETIC'), findsNothing);
        expect(tester.takeException(), isNull);

        // A fresh explicit review action is a read, never an import replay.
        // The test makes the same actual facade readable again so a real
        // readback can establish current values after the uncertain response.
        writer.readbackReleased = true;
        final review = keyed('display-import-result-review');
        expect(review, findsOneWidget);
        await tester.ensureVisible(review);
        await tester.pumpAndSettle();
        expect(review.hitTestable(), findsOneWidget);
        final readsBefore = writer.recoveredReads;
        await tester.tap(review);
        await tester.pumpAndSettle();
        expect(writer.recoveredReads, greaterThan(readsBefore));
        expect(writer.attempts, hasLength(2));
        for (final (key, value) in [
          ('reviewer_card_zoom', 99),
          ('reviewer_image_zoom', unknown ? 151 : 100),
          ('reviewer_answer_button_size', 100),
        ]) {
          final current = keyed('display-import-result-current:$key');
          expect(current, findsOneWidget);
          await tester.ensureVisible(current);
          await tester.pumpAndSettle();
          expect(tester.widget<Text>(current).data, contains(value.toString()));
        }
        expect(tester.takeException(), isNull);
        // A new actual facade re-reads the shared physical test store.
        final after = await SharedPreferencesAsync().getAll();
        final displayed = ReviewerDisplayPreferences.fromValues(
          ReviewerDisplayPreferences.withLegacyFallbacks(after),
        );
        expect(displayed.cardZoom, 99);
        expect(displayed.imageZoom, unknown ? 151 : 100);
        expect(displayed.answerButtonSize, 100);
        expect(writer.attempts, hasLength(2));
      },
    );
  }

  testWidgets(
    'A22-08 effective manual value wins after actual fallback write',
    (tester) async {
      final writer = _A22EffectiveConflictStore();
      final other = SharedPreferencesAsync();
      await other.setString('unrelated', 'unchanged');
      final before = await other.getAll();
      await _a22OpenPreview(
        tester,
        writer,
        '<map><int name="cardZoom" value="99"/>'
        '<int name="imageZoom" value="151"/></map>',
      );
      await _a22ConfirmPreview(tester);
      expect(writer.attempts, [
        ('imported_reviewer_card_zoom', 99),
        ('imported_reviewer_image_zoom', 151),
      ]);
      final exact = await SharedPreferencesAsync().getAll();
      expect(exact, {
        ...before,
        'imported_reviewer_card_zoom': 99,
        'reviewer_card_zoom': 145,
        'imported_reviewer_image_zoom': 151,
      });
      expect(
        find.byKey(const ValueKey('display-import-result-summary')),
        findsOneWidget,
      );
      final kept = find.byKey(
        const ValueKey('display-import-result:reviewer_card_zoom:kept'),
      );
      final confirmed = find.byKey(
        const ValueKey('display-import-result:reviewer_image_zoom:confirmed'),
      );
      expect(kept, findsOneWidget);
      expect(confirmed, findsOneWidget);
      expect(
        find.byKey(
          const ValueKey('display-import-result:reviewer_card_zoom:confirmed'),
        ),
        findsNothing,
      );
      expect(tester.widget<Text>(kept).data, isNotEmpty);
      final current = find.byKey(
        const ValueKey('display-import-result-current:reviewer_card_zoom'),
      );
      expect(tester.widget<Text>(current).data, contains('145'));
      expect(
        ReviewerDisplayPreferences.fromValues(
          ReviewerDisplayPreferences.withLegacyFallbacks(exact),
        ).cardZoom,
        145,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A22-08 actual owner ABA midwrite stops later slot and old result',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final writer = _A22HeldCommittedStore();
      final other = SharedPreferencesAsync();
      SharedPreferencesAsync active = writer;
      await other.setString('unrelated', 'unchanged');
      final before = await other.getAll();
      late StateSetter replaceOwner;
      const xml =
          '<map><int name="cardZoom" value="99"/>'
          '<int name="imageZoom" value="151"/></map>';
      try {
        await tester.pumpWidget(
          _app(
            StatefulBuilder(
              builder: (_, setState) {
                replaceOwner = setState;
                return GlobalPreferencesScreen(
                  preferences: active,
                  displayPicker: () async => inspectDisplayPreferences(xml),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        final settings = find.byType(GlobalPreferencesScreen);
        final oldState = tester.state(settings);
        await _a22PickCurrentPreview(tester);
        final confirm = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        );
        expect(confirm.hitTestable(), findsOneWidget);
        await tester.tap(confirm);
        for (
          var frame = 0;
          frame < 100 && !writer.entered.isCompleted;
          frame++
        ) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(writer.entered.isCompleted, isTrue);
        expect(writer.attempts, [('imported_reviewer_card_zoom', 99)]);
        final first = {...before, 'imported_reviewer_card_zoom': 99};
        expect(await other.getAll(), first);
        replaceOwner(() => active = other);
        await tester.pump();
        expect(tester.state(settings), same(oldState));
        replaceOwner(() => active = writer);
        await tester.pump();
        expect(tester.state(settings), same(oldState));
        writer.release.complete();
        await tester.pumpAndSettle();
        expect(await SharedPreferencesAsync().getAll(), first);
        expect(writer.attempts, [('imported_reviewer_card_zoom', 99)]);
        expect(
          find.byKey(const ValueKey('display-import-result-summary')),
          findsNothing,
        );
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
        await _a22PickCurrentPreview(tester);
        expect(tester.state(settings), same(oldState));
        await _a22ConfirmPreview(tester);
        expect(writer.attempts, [
          ('imported_reviewer_card_zoom', 99),
          ('imported_reviewer_image_zoom', 151),
        ]);
        expect(await SharedPreferencesAsync().getAll(), {
          ...first,
          'imported_reviewer_image_zoom': 151,
        });
        expect(tester.takeException(), isNull);
      } finally {
        if (!writer.release.isCompleted) writer.release.complete();
      }
    },
  );

  testWidgets(
    'A22-08 fullscreen cover without secondary animation still revokes preview',
    (tester) async {
      final store = SharedPreferencesAsync();
      await store.setString('unrelated', 'unchanged');
      final before = await store.getAll();
      await _a22OpenPreview(
        tester,
        store,
        '<map><int name="cardZoom" value="199"/></map>',
      );
      final settings = find.byType(GlobalPreferencesScreen);
      final oldState = tester.state(settings);
      final confirm = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(FilledButton),
      );
      expect(confirm.hitTestable(), findsOneWidget);
      final context = tester.element(confirm);
      final preview = ModalRoute.of(context)!;
      final obsolete = tester.widget<FilledButton>(confirm).onPressed!;
      final nav = Navigator.of(context);
      const fullscreen = Key('a22-08-fullscreen-cover');
      final returned = nav.push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const Scaffold(
            body: Text('Fullscreen actual cover', key: fullscreen),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(fullscreen), findsOneWidget);
      expect(preview.isCurrent, isFalse);
      expect(preview.secondaryAnimation?.status, AnimationStatus.dismissed);
      nav.pop();
      await tester.pumpAndSettle();
      await returned;
      expect(find.byKey(fullscreen), findsNothing);
      obsolete();
      await tester.pumpAndSettle();
      expect(await SharedPreferencesAsync().getAll(), before);
      expect(tester.takeException(), isNull);
      if (find.byType(AlertDialog).evaluate().isNotEmpty) {
        final cancel = find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextButton),
            )
            .hitTestable();
        expect(cancel, findsOneWidget);
        await tester.tap(cancel);
        await tester.pumpAndSettle();
      }
      expect(tester.state(settings), same(oldState));
      await _a22PickCurrentPreview(tester);
      await _a22ConfirmPreview(tester);
      expect(await SharedPreferencesAsync().getAll(), {
        ...before,
        'imported_reviewer_card_zoom': 199,
      });
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('A22-08 actual fullscreen host cover revokes held picker', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = SharedPreferencesAsync();
    await store.setString('unrelated', 'untouched');
    final before = await store.getAll();
    final entered = Completer<void>();
    final held = Completer<DisplayImport?>();
    const xml = '<map><int name="cardZoom" value="199"/></map>';
    var picks = 0;
    try {
      await tester.pumpWidget(
        _app(
          GlobalPreferencesScreen(
            preferences: store,
            displayPicker: () {
              picks++;
              if (picks == 1) {
                entered.complete();
                return held.future;
              }
              return Future.value(inspectDisplayPreferences(xml));
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final settings = find.byType(GlobalPreferencesScreen);
      final oldState = tester.state(settings);
      final heading = find.text('Reading and display');
      await tester.scrollUntilVisible(
        heading,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(heading.hitTestable(), findsOneWidget);
      await tester.tap(heading);
      await tester.pumpAndSettle();
      final picker = find.textContaining('(XML)');
      await tester.ensureVisible(picker);
      await tester.pumpAndSettle();
      expect(picker.hitTestable(), findsOneWidget);
      await tester.tap(picker);
      await tester.pump();
      expect(entered.isCompleted, isTrue);
      expect(held.isCompleted, isFalse);
      expect(find.byType(AlertDialog), findsNothing);
      await _a22CoverAndReturn(tester, settings);
      expect(tester.state(settings), same(oldState));
      held.complete(inspectDisplayPreferences(xml));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(await SharedPreferencesAsync().getAll(), before);
      expect(tester.takeException(), isNull);
      await _a22PickCurrentPreview(tester);
      expect(picks, 2);
      await _a22ConfirmPreview(tester);
      expect(tester.state(settings), same(oldState));
      expect(await SharedPreferencesAsync().getAll(), {
        ...before,
        'imported_reviewer_card_zoom': 199,
      });
      expect(tester.takeException(), isNull);
    } finally {
      if (!held.isCompleted) held.complete(null);
    }
  });

  testWidgets(
    'A22-08 actual fullscreen host cover stops held committed response before later slot',
    (tester) async {
      final writer = _A22HeldCommittedStore();
      final other = SharedPreferencesAsync();
      await other.setString('unrelated', 'untouched');
      final before = await other.getAll();
      const xml =
          '<map><int name="cardZoom" value="99"/>'
          '<int name="imageZoom" value="151"/></map>';
      try {
        await _a22OpenPreview(tester, writer, xml);
        final settings = find.byType(GlobalPreferencesScreen);
        final oldState = tester.state(settings);
        final confirm = find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        );
        expect(confirm.hitTestable(), findsOneWidget);
        expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
        await tester.tap(confirm);
        for (
          var frame = 0;
          frame < 100 && !writer.entered.isCompleted;
          frame++
        ) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(writer.entered.isCompleted, isTrue);
        expect(writer.attempts, [('imported_reviewer_card_zoom', 99)]);
        final first = {...before, 'imported_reviewer_card_zoom': 99};
        expect(await other.getAll(), first);
        expect(find.byType(AlertDialog), findsNothing);
        await _a22CoverAndReturn(tester, settings);
        expect(tester.state(settings), same(oldState));
        writer.release.complete();
        await tester.pumpAndSettle();
        expect(await SharedPreferencesAsync().getAll(), first);
        expect(writer.attempts, [('imported_reviewer_card_zoom', 99)]);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeException(), isNull);
        await _a22PickCurrentPreview(tester);
        final strings = AppLocalizations.of(tester.element(settings))!;
        await _a22PreviewEntry(
          tester,
          '#1 cardZoom · ${strings.displayImportKeep}',
        );
        await _a22ConfirmPreview(tester);
        expect(tester.state(settings), same(oldState));
        expect(writer.attempts, [
          ('imported_reviewer_card_zoom', 99),
          ('imported_reviewer_image_zoom', 151),
        ]);
        expect(await SharedPreferencesAsync().getAll(), {
          ...first,
          'imported_reviewer_image_zoom': 151,
        });
        expect(tester.takeException(), isNull);
      } finally {
        if (!writer.release.isCompleted) writer.release.complete();
      }
    },
  );

  testWidgets('A22-08 actual result cover revokes pending read-only Review', (
    tester,
  ) async {
    final writer = _A22HeldReviewStore();
    final other = SharedPreferencesAsync();
    await other.setString('unrelated', 'untouched');
    final before = await other.getAll();
    const xml =
        '<map><int name="cardZoom" value="99"/>'
        '<int name="imageZoom" value="151"/>'
        '<int name="answerButtonSize" value="199"/></map>';
    try {
      await _a22OpenPreview(tester, writer, xml);
      await _a22ConfirmPreview(tester);
      final status = find.byKey(
        const ValueKey('display-import-result-summary'),
      );
      final imageCurrent = find.byKey(
        const ValueKey('display-import-result-current:reviewer_image_zoom'),
      );
      final review = find.byKey(const ValueKey('display-import-result-review'));
      expect(status, findsOneWidget);
      expect(imageCurrent, findsOneWidget);
      final oldImageText = tester.widget<Text>(imageCurrent).data;
      expect(oldImageText, isNotNull);
      expect(oldImageText, isNot(contains('151')));
      final exact = {
        ...before,
        'imported_reviewer_card_zoom': 99,
        'imported_reviewer_image_zoom': 151,
      };
      expect(await other.getAll(), exact);
      expect(writer.attempts, [
        ('imported_reviewer_card_zoom', 99),
        ('imported_reviewer_image_zoom', 151),
      ]);
      writer.readbackReleased = true;
      writer.holdReview = true;
      await tester.ensureVisible(review);
      await tester.pumpAndSettle();
      expect(review.hitTestable(), findsOneWidget);
      expect(tester.widget<TextButton>(review).onPressed, isNotNull);
      await tester.tap(review);
      for (var frame = 0; frame < 100 && !writer.entered.isCompleted; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(writer.entered.isCompleted, isTrue);
      expect(tester.widget<TextButton>(review).onPressed, isNull);
      await _a22CoverAndReturn(tester, status);
      writer.release.complete();
      await tester.pumpAndSettle();
      expect(status, findsOneWidget);
      expect(tester.widget<Text>(imageCurrent).data, oldImageText);
      expect(await other.getAll(), exact);
      expect(writer.attempts, hasLength(2));
      expect(tester.takeException(), isNull);
      // Explicit fresh current read on the actual result; never retry writes.
      expect(tester.widget<TextButton>(review).onPressed, isNotNull);
      final reads = writer.recoveredReads;
      await tester.ensureVisible(review);
      await tester.pumpAndSettle();
      expect(review.hitTestable(), findsOneWidget);
      await tester.tap(review);
      await tester.pumpAndSettle();
      expect(writer.recoveredReads, greaterThan(reads));
      expect(tester.widget<Text>(imageCurrent).data, contains('151'));
      expect(await other.getAll(), exact);
      expect(writer.attempts, hasLength(2));
      expect(tester.takeException(), isNull);
    } finally {
      if (!writer.release.isCompleted) writer.release.complete();
    }
  });

  testWidgets(
    'A22-08 preview keeps actual nested dialog theme and barrier; Cancel is read only',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = SharedPreferencesAsync();
      await store.setString('unrelated', 'untouched');
      final before = await store.getAll();
      const background = Color(0xffd9ebe1);
      const barrier = Color(0x448855aa);
      await tester.pumpWidget(
        _app(
          Theme(
            data: ThemeData(
              dialogTheme: const DialogThemeData(
                backgroundColor: background,
                barrierColor: barrier,
              ),
            ),
            child: GlobalPreferencesScreen(
              preferences: store,
              displayPicker: () async => inspectDisplayPreferences(
                '<map><int name="cardZoom" value="199"/></map>',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _a22PickCurrentPreview(tester);
      final dialog = find.byType(AlertDialog);
      expect(dialog, findsOneWidget);
      final context = tester.element(dialog);
      expect(Theme.of(context).dialogTheme.backgroundColor, background);
      expect(ModalRoute.of(context)?.barrierColor, barrier);
      final material = find.descendant(
        of: dialog,
        matching: find.byWidgetPredicate(
          (widget) => widget is Material && widget.color == background,
        ),
      );
      expect(material, findsOneWidget);
      final cancel = find.descendant(
        of: dialog,
        matching: find.byType(TextButton),
      );
      expect(cancel.hitTestable(), findsOneWidget);
      expect(tester.widget<TextButton>(cancel).onPressed, isNotNull);
      await tester.tap(cancel);
      await tester.pumpAndSettle();
      expect(dialog, findsNothing);
      expect(await SharedPreferencesAsync().getAll(), before);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _a22CoverAndReturn(WidgetTester tester, Finder owner) async {
  expect(owner, findsOneWidget);
  final context = tester.element(owner);
  final route = ModalRoute.of(context)!;
  expect(route.isCurrent, isTrue);
  final navigator = Navigator.of(context);
  const key = Key('a22-held-fullscreen-cover');
  final returned = navigator.push<void>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          const Scaffold(body: Text('Actual fullscreen route cover', key: key)),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byKey(key), findsOneWidget);
  expect(ModalRoute.of(tester.element(find.byKey(key)))?.isCurrent, isTrue);
  expect(route.isCurrent, isFalse);
  expect(route.secondaryAnimation?.status, AnimationStatus.dismissed);
  navigator.pop();
  await tester.pumpAndSettle();
  await returned;
  expect(find.byKey(key), findsNothing);
  expect(route.isCurrent, isTrue);
  expect(ModalRoute.of(tester.element(owner)), same(route));
}

Future<void> _a22OpenPreview(
  WidgetTester tester,
  SharedPreferencesAsync store,
  String xml,
) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  await tester.pumpWidget(
    _app(
      GlobalPreferencesScreen(
        preferences: store,
        displayPicker: () async => inspectDisplayPreferences(xml),
      ),
    ),
  );
  await tester.pumpAndSettle();
  final heading = find.text('Reading and display');
  await tester.scrollUntilVisible(
    heading,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  expect(heading.hitTestable(), findsOneWidget);
  await tester.tap(heading);
  await tester.pumpAndSettle();
  await _a22PickCurrentPreview(tester);
}

Future<void> _a22PickCurrentPreview(WidgetTester tester) async {
  expect(find.byType(AlertDialog), findsNothing);
  final picker = find.textContaining('(XML)');
  // The busy screen may have rebuilt the ExpansionTile. Reopen the actual
  // section once if collapsed, without repeating any Import confirmation.
  if (picker.evaluate().isEmpty) {
    final heading = find.text('Reading and display');
    await tester.scrollUntilVisible(
      heading,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    if (picker.evaluate().isEmpty) {
      expect(heading.hitTestable(), findsOneWidget);
      await tester.tap(heading);
      await tester.pumpAndSettle();
    }
  }
  await tester.ensureVisible(picker);
  await tester.pumpAndSettle();
  expect(picker.hitTestable(), findsOneWidget);
  await tester.tap(picker);
  await tester.pumpAndSettle();
  expect(find.byType(AlertDialog), findsOneWidget);
}

Future<void> _a22PreviewEntry(WidgetTester tester, String prefix) async {
  final list = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(ListView),
  );
  expect(list, findsOneWidget);
  final scroll = find.descendant(of: list, matching: find.byType(Scrollable));
  expect(scroll, findsOneWidget);
  final entry = find.descendant(
    of: list,
    matching: find.textContaining(prefix),
  );
  await tester.scrollUntilVisible(entry, 120, scrollable: scroll);
  expect(entry, findsOneWidget);
}

Future<void> _a22ConfirmPreview(WidgetTester tester) async {
  final confirm = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(FilledButton),
  );
  expect(confirm, findsOneWidget);
  await tester.ensureVisible(confirm);
  await tester.pumpAndSettle();
  expect(confirm.hitTestable(), findsOneWidget);
  expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
  await tester.tap(confirm);
  await tester.pumpAndSettle();
}

Widget _app(Widget home) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);
