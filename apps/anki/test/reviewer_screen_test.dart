/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_app/card_browser_screen.dart'
    show CardBrowserScreen, CardBrowserBulkAction;
import 'package:anki_app/collection_card_browser_controller.dart';

import 'dart:ui' show PointerDeviceKind;
import 'dart:io' as io;

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/deck_picker_repository.dart';
import 'package:anki_app/deck_picker_screen.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart' show BackendInit;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes_proto;
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:anki_app/note_editor_screen.dart';
import 'package:anki_app/reviewer_controls.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:anki_app/reviewer_whiteboard.dart';
import 'package:anki_app/text_export_delivery.dart' show TextFileSaveAs;
import 'package:image/image.dart' as img;
import 'package:anki_app/reviewer_card_audio.dart';
import 'package:anki_app/reviewer_session_controller.dart';
import 'package:anki_backend_models/anki_backend_models.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as backend;
import 'package:anki_backend_protocol/anki/decks.pb.dart' as deck_proto;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart' as config_proto;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/anki_dart.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart' show Html;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

final class _RealWhiteboardSaver implements TextFileSaveAs {
  _RealWhiteboardSaver(this.directory);
  final io.Directory directory;
  final calls = <(String, String)>[];
  final files = <io.File>[];
  bool cancelNext = false;
  bool failNext = false;
  bool inFlight = false;
  Completer<String?>? hold;

  @override
  Future<String?> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    if (inFlight) throw StateError('duplicate chooser');
    inFlight = true;
    calls.add((fileName, mimeType));
    try {
      final pending = hold;
      if (pending != null) return await pending.future;
      if (cancelNext) {
        cancelNext = false;
        return null;
      }
      if (failNext) {
        failNext = false;
        throw StateError('fixture file save error');
      }
      final file = io.File('${directory.path}/$fileName');
      expect(file.existsSync(), isFalse);
      file.writeAsBytesSync(bytes, flush: true);
      files.add(file);
      return file.path;
    } finally {
      inFlight = false;
    }
  }
}

void main() {
  testWidgets('whiteboard empty and oversized raster rejected before encoder', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(4300, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final dir = io.Directory.systemTemp.createTempSync('anki-board-bound-');
    final saver = _RealWhiteboardSaver(dir);
    var encodes = 0;
    final strings = AppLocalizationsEn();
    try {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: ReviewerWhiteboard(
              visible: true,
              saver: saver,
              encoder: (snapshot) async {
                encodes++;
                return encodeWhiteboardImage(snapshot);
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final save = find.byWidgetPredicate(
        (w) => w is IconButton && w.tooltip == strings.boardSave,
      );
      if (save.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          save,
          80,
          scrollable: find.byType(Scrollable),
        );
      }
      expect(tester.widget<IconButton>(save).onPressed, isNull);
      final canvas = find.byKey(
        const ValueKey('reviewer-whiteboard-ink-canvas'),
      );
      expect(tester.getSize(canvas).width, greaterThan(4096));
      await tester.tapAt(tester.getCenter(canvas));
      await tester.pumpAndSettle();
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(save.hitTestable(), findsOneWidget);
      await tester.tap(save.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text(strings.boardFailed), findsOneWidget);
      expect(encodes, 0);
      expect(saver.calls, isEmpty);
      expect(
        tester
            .state<ReviewerBoardState>(find.byType(ReviewerWhiteboard))
            .history
            .paths,
        hasLength(1),
      );
    } finally {
      await tester.pumpWidget(const SizedBox());
      dir.deleteSync(recursive: true);
    }
  });

  for (final native in [false, true]) {
    testWidgets(
      'actual ${native ? "Core" : "SQLite"} whiteboard controller admission rejects ABA',
      (tester) async {
        _setAsyncPreferences({
          controlsKey: <String>['board.K=SAVE'],
        });
        await tester.binding.setSurfaceSize(const Size(1100, 1100));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final directory = io.Directory.systemTemp.createTempSync(
          'anki-board-admission-',
        );
        final filename = '${directory.path}/collection.anki2';
        final saver = _RealWhiteboardSaver(directory);
        late CollectionRuntime runtime;
        late CollectionReviewerSessionController oldController;
        CollectionReviewerSessionController? notMountedOld;
        var created = false;
        var closed = true;
        var uncertain = false;
        var encoding = 0;
        Future<Uint8List> encode(WhiteboardExportSnapshot snapshot) async {
          encoding++;
          try {
            return await encodeWhiteboardImage(snapshot);
          } finally {
            encoding--;
          }
        }

        final release = Completer<void>();
        Future<void>? switching;
        final strings = AppLocalizationsEn();
        final board = find.byType(ReviewerWhiteboard);
        Future<void> wait(bool Function() ready, String reason) async {
          for (var i = 0; i < 240 && !ready(); i++) {
            final tick = await tester.runAsync(() async {
              await Future<void>.delayed(const Duration(milliseconds: 25));
              return true;
            });
            expect(tick, isTrue, reason: reason);
            await tester.pump(const Duration(milliseconds: 25));
          }
          expect(ready(), isTrue, reason: reason);
        }

        Future<void> real(Future<void> Function() action) async {
          Future<void>? receipt;
          var complete = false;
          Object? failure;
          StackTrace? stack;
          try {
            expect(
              await tester.runAsync(() async {
                receipt = Future<void>.sync(action).then<void>(
                  (_) {
                    complete = true;
                  },
                  onError: (Object error, StackTrace trace) {
                    failure = error;
                    stack = trace;
                    complete = true;
                  },
                );
                return true;
              }),
              isTrue,
            );
            await wait(() => complete, 'collection admission stage');
            expect(
              await tester.runAsync(() async {
                await receipt!;
                return true;
              }),
              isTrue,
            );
            if (failure != null) Error.throwWithStackTrace(failure!, stack!);
          } catch (_) {
            if (receipt != null && !complete) uncertain = true;
            rethrow;
          }
        }

        Future<void> open() async {
          closed = false;
          if (native) {
            await runtime.openCore(ProfileId.defaultId);
          } else {
            await runtime.openOrCreate(
              ProfileId.defaultId,
              callbacks: (storage) =>
                  appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
            );
          }
        }

        Map<String, Object> physical() {
          final db = sqlite.sqlite3.open(
            filename,
            mode: sqlite.OpenMode.readOnly,
          );
          try {
            registerUnicaseCollation(db);
            return {
              for (final (table, order) in [
                ('notes', 'id'),
                ('cards', 'id'),
                ('revlog', 'id'),
                ('graves', 'oid,type'),
              ])
                table: [
                  for (final row in db.select(
                    'SELECT * FROM $table ORDER BY $order',
                  ))
                    row.values.toList(),
                ],
            };
          } finally {
            db.close();
          }
        }

        Future<void> unmount() async {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }

        Future<void> mount(
          CollectionReviewerSessionController controller,
        ) async {
          if (identical(controller, notMountedOld)) notMountedOld = null;
          await tester.pumpWidget(
            _app(
              ReviewerScreen(
                controller: controller,
                profileId: ProfileId.defaultId.value,
                selectedStudyDeckId: Int64.ONE,
                whiteboardPreferences: ReviewerWhiteboardPreferences(
                  read: (_) async => true,
                  write: (_, _) async {},
                ),
                whiteboardSaver: saver,
                whiteboardEncoder: encode,
              ),
            ),
          );
          await wait(() => !controller.isBusy, 'actual reviewer mount settled');
          await tester.pumpAndSettle();
        }

        Future<void> draw() async {
          final canvas = find.byKey(
            const ValueKey('reviewer-whiteboard-ink-canvas'),
          );
          await tester.tapAt(tester.getCenter(canvas));
          await tester.pumpAndSettle();
        }

        Future<void> checkDisabled() async {
          if (board.evaluate().isNotEmpty) {
            await draw();
            final save = find.descendant(
              of: board,
              matching: find.byWidgetPredicate(
                (w) =>
                    w is IconButton &&
                    w.tooltip ==
                        '${strings.boardSave} · Review session changed',
              ),
            );
            if (save.evaluate().isEmpty) {
              await tester.scrollUntilVisible(
                save,
                80,
                scrollable: find.descendant(
                  of: board,
                  matching: find.byType(Scrollable),
                ),
              );
            }
            expect(tester.widget<IconButton>(save).onPressed, isNull);
            await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
            await tester.pump();
          }
          expect(saver.calls, isEmpty);
        }

        late Map<String, Object> baseline;
        try {
          await real(() async {
            runtime = native
                ? CollectionRuntime(
                    locationForProfile: (_) async => filename,
                    coreOwnsCollection: true,
                    createCoreBackend: (_) => NativeCoreBackendTransport.open(
                      initRequest: BackendInit().writeToBuffer(),
                    ),
                    openCoreCollectionForProfile: (_, backend, location) async {
                      final media = await io.Directory(
                        '${directory.path}/media',
                      ).create(recursive: true);
                      await backend.openCollection(
                        collectionPath: location,
                        mediaFolderPath: media.path,
                        mediaDbPath: '${directory.path}/media.db',
                      );
                    },
                  )
                : CollectionRuntime(
                    locationForProfile: (_) async => filename,
                    createDriver: () async => CollectionSqliteDriver(
                      openDatabase: (path) => sqlite.sqlite3.open(path),
                    ),
                  );
            created = true;
            await open();
            if (native) {
              final services = CoreCollectionServices(
                runtime.runCoreServiceMethod,
              );
              final type = (await services.defaultsForAdding()).notetypeId;
              final note = await services.newNote(type);
              note.fields[0] = 'Actual native whiteboard owner';
              note.fields[1] = 'Answer';
              await services.addNote(
                notes_proto.AddNoteRequest(note: note, deckId: Int64.ONE),
              );
            } else {
              final storage = runtime.storage!;
              final basic = (await storage.getNotetypesByIds(
                await storage.getAllNotetypeIds(),
              )).firstWhere((type) => type.name == 'Basic');
              final note =
                  backend.Note.newNote(basic, randomU64: () => BigInt.from(56))
                    ..setField(0, 'Actual SQLite whiteboard owner')
                    ..setField(1, 'Answer');
              note.prepareForUpdate(basic, normalizeText: false);
              await storage.addNoteToDeck(note, Int64.ONE);
            }
            await runtime.flushPendingWrites();
            await runtime.close();
            closed = true;
            baseline = physical();
            await open();
            oldController = CollectionReviewerSessionController(
              runtime,
              Int64.ONE,
            );
            expect(oldController.isWhiteboardExportOwnerCurrent, isTrue);
            notMountedOld = oldController;
          });
          final entered = Completer<void>();
          late CollectionReviewerSessionController during;
          await real(() async {
            switching = runtime.switchProfile(ProfileId.defaultId, () async {
              entered.complete();
              await release.future;
            });
            await entered.future;
            expect(oldController.isWhiteboardExportOwnerCurrent, isFalse);
            if (native) {
              expect(runtime.coreBackend, isNotNull);
              expect(runtime.coreReadOnlyViewReady, isFalse);
            } else {
              expect(runtime.sqliteViewTransitionPending, isTrue);
            }
            during = CollectionReviewerSessionController(runtime, Int64.ONE);
            expect(during.isWhiteboardExportOwnerCurrent, isFalse);
          });
          await mount(during);
          expect(during.isWhiteboardExportOwnerCurrent, isFalse);
          await checkDisabled();
          await unmount();
          release.complete();
          await real(() async {
            await switching!;
            expect(oldController.isWhiteboardExportOwnerCurrent, isFalse);
            expect(
              native ? runtime.coreReadOnlyViewReady : runtime.sqliteViewReady,
              isTrue,
            );
          });
          await mount(oldController);
          expect(oldController.isWhiteboardExportOwnerCurrent, isFalse);
          await wait(
            () => board.evaluate().length == 1 && oldController.current != null,
            'pre-existing controller mounted after ABA',
          );
          await checkDisabled();
          await unmount();
          late CollectionReviewerSessionController fresh;
          await real(() async {
            fresh = CollectionReviewerSessionController(runtime, Int64.ONE);
            notMountedOld = fresh;
            expect(fresh.isWhiteboardExportOwnerCurrent, isTrue);
          });
          await mount(fresh);
          await wait(
            () => board.evaluate().length == 1 && fresh.current != null,
            'fresh actual reviewer',
          );
          await draw();
          final save = find.descendant(
            of: board,
            matching: find.byTooltip(strings.boardSave),
          );
          if (save.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              save,
              80,
              scrollable: find.descendant(
                of: board,
                matching: find.byType(Scrollable),
              ),
            );
          }
          await tester.ensureVisible(save);
          await tester.pumpAndSettle();
          expect(save.hitTestable(), findsOneWidget);
          await tester.tap(save.hitTestable());
          await wait(
            () =>
                saver.files.length == 1 &&
                !tester.state<ReviewerBoardState>(board).saving,
            'fresh actual file',
          );
          expect(saver.calls, hasLength(1));
          expect(
            img.decodeJpg(saver.files.single.readAsBytesSync()),
            isNotNull,
          );
          expect(fresh.phase, ReviewSessionPhase.question);
          await unmount();
          await real(() async {
            await runtime.close();
            closed = true;
            expect(physical(), baseline);
          });
        } finally {
          if (!release.isCompleted) release.complete();
          await unmount();
          await wait(
            () => encoding == 0 && !saver.inFlight,
            'native owner fixture export settled',
          );
          notMountedOld?.dispose();
          if (created && !closed && !uncertain) {
            await real(() async {
              if (switching != null) await switching!;
              await runtime.close();
              closed = true;
            });
          }
          if ((!created || closed) && !uncertain && !saver.inFlight) {
            directory.deleteSync(recursive: true);
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }

  testWidgets(
    'actual Reviewer whiteboard file formats and protected export flights',
    (tester) async {
      _setAsyncPreferences({
        controlsKey: <String>['review.W=TOGGLE_WHITEBOARD', 'board.K=SAVE'],
      });
      await tester.binding.setSurfaceSize(const Size(1100, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-whiteboard-export-',
      );
      final saver = _RealWhiteboardSaver(directory);
      final scheduler = _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml:
              '<div style="background:#ffff00">Unique card face</div>',
        ),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      final preferences = ReviewerWhiteboardPreferences(
        read: (_) async => true,
        write: (_, _) async {},
      );
      var profile = 'board-first';
      var dark = false;
      late StateSetter update;
      Completer<void>? encodeGate;
      var encoding = 0;
      var failEncoderNext = false;
      final snapshots = <WhiteboardExportSnapshot>[];
      Future<Uint8List> encode(WhiteboardExportSnapshot snapshot) async {
        snapshots.add(snapshot);
        encoding++;
        try {
          final gate = encodeGate;
          if (gate != null) await gate.future;
          if (failEncoderNext) {
            failEncoderNext = false;
            throw StateError('fixture encoder failure');
          }
          return await encodeWhiteboardImage(snapshot);
        } finally {
          encoding--;
        }
      }

      final board = find.byType(ReviewerWhiteboard);
      final canvas = find.byKey(
        const ValueKey('reviewer-whiteboard-ink-canvas'),
      );
      final strings = AppLocalizationsEn();
      Future<void> wait(bool Function() ready, String reason) async {
        for (var i = 0; i < 200 && !ready(); i++) {
          final tick = await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return true;
          });
          expect(tick, isTrue, reason: reason);
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(ready(), isTrue, reason: reason);
      }

      Future<void> tool(String tooltip) async {
        final target = find.descendant(
          of: board,
          matching: find.byTooltip(tooltip),
        );
        if (target.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            target,
            80,
            scrollable: find.descendant(
              of: board,
              matching: find.byType(Scrollable),
            ),
          );
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
        await tester.tap(target.hitTestable());
        await tester.pump();
      }

      Future<void> stroke(double x1, double y1, double x2, double y2) async {
        final rect = tester.getRect(canvas);
        Offset point(double x, double y) =>
            rect.topLeft + Offset(rect.width * x, rect.height * y);
        final gesture = await tester.startGesture(point(x1, y1));
        await gesture.moveTo(point(x2, y2));
        await gesture.up();
        await tester.pumpAndSettle();
      }

      bool busy() => tester.state<ReviewerBoardState>(board).saving;
      img.Pixel pixel(img.Image image, double x, double y) =>
          image.getPixel((image.width * x).round(), (image.height * y).round());
      void background(img.Pixel p, bool dark) {
        for (final value in [p.r, p.g, p.b]) {
          expect(value, dark ? lessThan(20) : greaterThan(235));
        }
        expect(p.a, 255);
      }

      Future<void> shortcut() async {
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.pump();
      }

      try {
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return _app(
                ReviewerScreen(
                  controller: controller,
                  profileId: profile,
                  selectedStudyDeckId: Int64.ONE,
                  whiteboardPreferences: preferences,
                  whiteboardSaver: saver,
                  whiteboardEncoder: encode,
                ),
                theme: ThemeData(
                  brightness: dark ? Brightness.dark : Brightness.light,
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        expect(board, findsOneWidget);
        final emptySave = find.descendant(
          of: board,
          matching: find.byWidgetPredicate(
            (w) => w is IconButton && w.tooltip == strings.boardSave,
          ),
        );
        if (emptySave.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            emptySave,
            80,
            scrollable: find.descendant(
              of: board,
              matching: find.byType(Scrollable),
            ),
          );
        }
        expect(tester.widget<IconButton>(emptySave).onPressed, isNull);
        await shortcut();
        expect(snapshots, isEmpty);
        // Bring width back into the viewport using the actual toolbar.
        await tester.scrollUntilVisible(
          find.descendant(
            of: board,
            matching: find.byTooltip(strings.boardWidth),
          ),
          -80,
          scrollable: find.descendant(
            of: board,
            matching: find.byType(Scrollable),
          ),
        );
        await tool(strings.boardWidth);
        final width = find.byWidgetPredicate(
          (w) => w is PopupMenuItem<double> && w.value == 24.0,
        );
        expect(
          find.descendant(of: width, matching: find.text('24 px')),
          findsOneWidget,
        );
        await tester.ensureVisible(width);
        await tester.pumpAndSettle();
        expect(width.hitTestable(), findsOneWidget);
        await tester.tap(width.hitTestable());
        await tester.pumpAndSettle();
        expect(width, findsNothing);
        expect(
          tester.state<ReviewerBoardState>(board).tools.activeStrokeWidth,
          24.0,
        );
        await stroke(.2, .25, .8, .25);
        await tool(strings.boardPen);
        final redChoice = find.byWidgetPredicate(
          (w) => w is PopupMenuItem<int> && w.value == 0xffe53935,
        );
        expect(
          find.descendant(of: redChoice, matching: find.text(strings.boardRed)),
          findsOneWidget,
        );
        await tester.ensureVisible(redChoice);
        await tester.pumpAndSettle();
        expect(redChoice.hitTestable(), findsOneWidget);
        await tester.tap(redChoice.hitTestable());
        await tester.pumpAndSettle();
        expect(redChoice, findsNothing);
        expect(
          tester.state<ReviewerBoardState>(board).tools.brushColor,
          0xffe53935,
        );
        await stroke(.2, .65, .8, .65);
        await tool(strings.boardErase);
        await stroke(.5, .15, .5, .35);
        await tool(strings.boardErase);
        final state = tester.state<ReviewerBoardState>(board);
        expect(state.history.paths, hasLength(3));
        final pendingPointer = await tester.startGesture(
          tester.getCenter(canvas),
        );
        await shortcut();
        expect(snapshots, isEmpty);
        await pendingPointer.cancel();
        await tester.pumpAndSettle();
        expect(state.history.paths, hasLength(3));
        await tester.binding.setSurfaceSize(const Size(900, 1000));
        await tester.pumpAndSettle();
        final expectedSize = tester.getSize(canvas);
        encodeGate = Completer<void>();
        await tool(strings.boardSave);
        await wait(() => snapshots.length == 1, 'JPEG encoder admitted');
        expect(busy(), isTrue);
        expect(snapshots.single.width, expectedSize.width.ceil());
        expect(snapshots.single.height, expectedSize.height.ceil());
        await shortcut();
        expect(snapshots, hasLength(1));
        expect(saver.calls, isEmpty);
        // Editing the live board after admission cannot alter this export.
        await stroke(.2, .85, .8, .85);
        expect(state.history.paths, hasLength(4));
        encodeGate.complete();
        encodeGate = null;
        await wait(
          () => !busy() && saver.files.length == 1,
          'actual JPEG delivered',
        );
        expect(saver.calls.single.$1, matches(r'^Whiteboard-\d+-\d+\.jpg$'));
        expect(saver.calls.single.$2, 'image/jpeg');
        final bytes = saver.files.single.readAsBytesSync();
        expect(bytes.take(2), [0xff, 0xd8]);
        expect(bytes.skip(bytes.length - 2), [0xff, 0xd9]);
        final dqt = List.generate(
          bytes.length - 1,
          (i) => i,
        ).firstWhere((i) => bytes[i] == 0xff && bytes[i + 1] == 0xdb);
        // Pinned image 4.10.1 quality95 scales luminance DC quantizer16 to2.
        expect(bytes[dqt + 4], 0);
        expect(bytes[dqt + 5], 2);
        final image = img.decodeJpg(bytes)!;
        expect(
          [image.width, image.height],
          [expectedSize.width.ceil(), expectedSize.height.ceil()],
        );
        background(pixel(image, .1, .1), false);
        background(pixel(image, .5, .25), false);
        background(pixel(image, .3, .85), false);
        final blue = pixel(image, .3, .25);
        expect(blue.b - blue.r, greaterThan(80));
        final red = pixel(image, .3, .65);
        expect(red.r - red.g, greaterThan(80));
        expect(state.history.paths, hasLength(4));
        await tool('Save PNG');
        await wait(
          () => !busy() && saver.files.length == 2,
          'explicit PNG delivered',
        );
        expect(saver.calls.last.$1, matches(r'^Whiteboard-\d+-\d+\.png$'));
        expect(saver.calls.last.$2, 'image/png');
        final png = img.decodePng(saver.files.last.readAsBytesSync())!;
        expect([png.width, png.height], [image.width, image.height]);
        expect(pixel(png, .1, .1).a, 0);
        expect(pixel(png, .5, .25).a, 0);
        expect(pixel(png, .3, .65).a, greaterThan(230));
        expect(pixel(png, .3, .85).a, greaterThan(230));
        update(() => dark = true);
        await tester.pumpAndSettle();
        saver.cancelNext = true;
        await shortcut();
        await wait(
          () => !busy() && saver.calls.length == 3,
          'actual keyboard cancellation',
        );
        expect(saver.files, hasLength(2));
        expect(state.history.paths, hasLength(4));
        expect(find.text(strings.boardFailed), findsNothing);
        saver.failNext = true;
        await tool(strings.boardSave);
        await wait(() => !busy() && saver.calls.length == 4, 'save failure');
        expect(find.text(strings.boardFailed), findsOneWidget);
        expect(state.history.paths, hasLength(4));
        await tool(strings.boardSave);
        await wait(() => !busy() && saver.files.length == 3, 'retry dark JPEG');
        final darkJpeg = img.decodeJpg(saver.files.last.readAsBytesSync())!;
        background(pixel(darkJpeg, .1, .1), true);
        background(pixel(darkJpeg, .5, .25), true);
        final darkRed = pixel(darkJpeg, .3, .65);
        expect(darkRed.r - darkRed.g, greaterThan(80));
        expect(
          saver.calls.map((call) => call.$1).toSet(),
          hasLength(saver.calls.length),
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        failEncoderNext = true;
        final callsBeforeEncoderFailure = saver.calls.length;
        final encodesBeforeFailure = snapshots.length;
        await tool(strings.boardSave);
        await wait(
          () => !busy() && snapshots.length == encodesBeforeFailure + 1,
          'encoder failure',
        );
        expect(saver.calls, hasLength(callsBeforeEncoderFailure));
        expect(find.text(strings.boardFailed), findsOneWidget);
        expect(state.history.paths, hasLength(4));
        await tool(strings.boardSave);
        await wait(
          () => !busy() && saver.files.length == 4,
          'encoder retry delivered',
        );
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        encodeGate = Completer<void>();
        final beforeHide = saver.calls.length;
        final beforeHideEncoding = snapshots.length;
        await tool(strings.boardSave);
        await wait(
          () => snapshots.length == beforeHideEncoding + 1,
          'held hide encoder',
        );
        await tester.tap(find.byTooltip('Hide whiteboard'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Whiteboard'));
        await tester.pumpAndSettle();
        encodeGate.complete();
        encodeGate = null;
        await wait(() => !busy(), 'hidden stale encoder settled');
        expect(saver.calls, hasLength(beforeHide));
        encodeGate = Completer<void>();
        final beforeOwnerEncoding = snapshots.length;
        await tool(strings.boardSave);
        await wait(
          () => snapshots.length == beforeOwnerEncoding + 1,
          'held owner encoder',
        );
        update(() => profile = 'board-second');
        await tester.pumpAndSettle();
        expect(tester.state<ReviewerBoardState>(board), isNot(same(state)));
        await stroke(.2, .4, .7, .4);
        expect(busy(), isTrue);
        await shortcut();
        expect(snapshots, hasLength(beforeOwnerEncoding + 1));
        encodeGate.complete();
        encodeGate = null;
        await wait(() => !busy(), 'old owner encoder settled');
        expect(saver.calls, hasLength(beforeHide));
        final heldChooser = Completer<String?>();
        saver.hold = heldChooser;
        await tool(strings.boardSave);
        await wait(
          () => saver.calls.length == beforeHide + 1,
          'chooser handed off',
        );
        update(() => profile = 'board-third');
        await tester.pumpAndSettle();
        await stroke(.2, .4, .7, .4);
        await shortcut();
        expect(saver.calls, hasLength(beforeHide + 1));
        heldChooser.completeError(StateError('old chooser failure'));
        saver.hold = null;
        await wait(() => !busy(), 'old chooser settled');
        expect(find.text(strings.boardFailed), findsNothing);
        await tool(strings.boardSave);
        await wait(
          () => !busy() && saver.files.length == 5,
          'fresh board export',
        );
        expect(scheduler.answers, isEmpty);
        expect(controller.phase, ReviewSessionPhase.question);
        expect(controller.current?.schedulingSnapshot, Int64(41));
      } finally {
        if (encodeGate != null && !encodeGate.isCompleted) {
          encodeGate.complete();
        }
        final held = saver.hold;
        if (held != null && !held.isCompleted) held.complete(null);
        await tester.pumpWidget(const SizedBox());
        await wait(
          () => encoding == 0 && !saver.inFlight,
          'whiteboard cleanup receipt',
        );
        await tester.pump();
        directory.deleteSync(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  testWidgets(
    'real SQLite whiteboard export is read only and old runtime epoch cannot save',
    (tester) async {
      _setAsyncPreferences({
        controlsKey: <String>['board.K=SAVE'],
      });
      await tester.binding.setSurfaceSize(const Size(1100, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-whiteboard-real-',
      );
      final filename = '${directory.path}/collection.anki2';
      final saver = _RealWhiteboardSaver(directory);
      late CollectionRuntime runtime;
      late sqlite.Database db;
      late CollectionReviewerSessionController controller;
      final strings = AppLocalizationsEn();
      var created = false;
      var controllerCreated = false;
      var mountedReviewer = false;
      var closed = false;
      var uncertain = false;
      var encoding = 0;
      Completer<void>? gate;
      final captures = <WhiteboardExportSnapshot>[];
      Future<Uint8List> encode(WhiteboardExportSnapshot snapshot) async {
        captures.add(snapshot);
        encoding++;
        try {
          if (gate != null) await gate.future;
          return await encodeWhiteboardImage(snapshot);
        } finally {
          encoding--;
        }
      }

      Future<void> wait(bool Function() ready, String reason) async {
        for (var i = 0; i < 200 && !ready(); i++) {
          final tick = await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 20));
            return true;
          });
          expect(tick, isTrue, reason: reason);
          await tester.pump(const Duration(milliseconds: 20));
        }
        expect(ready(), isTrue, reason: reason);
      }

      Map<String, Object> snapshot(sqlite.Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type'),
          ('decks', 'id'),
          ('config', 'key'),
          ('deck_config', 'id'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
      Map<String, Object> cold() {
        final connection = sqlite.sqlite3.open(
          filename,
          mode: sqlite.OpenMode.readOnly,
        );
        try {
          registerUnicaseCollation(connection);
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      late Map<String, Object> baseline;
      final board = find.byType(ReviewerWhiteboard);
      Future<void> save() async {
        final target = find.descendant(
          of: board,
          matching: find.byTooltip(strings.boardSave),
        );
        if (target.evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            target,
            80,
            scrollable: find.descendant(
              of: board,
              matching: find.byType(Scrollable),
            ),
          );
        }
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        expect(target.hitTestable(), findsOneWidget);
        await tester.tap(target.hitTestable());
        await tester.pump();
      }

      Future<void> real(Future<void> Function() action) async {
        Future<void>? receipt;
        var completed = false;
        Object? error;
        StackTrace? stack;
        try {
          expect(
            await tester.runAsync(() async {
              receipt = Future<void>.sync(action).then<void>(
                (_) {
                  completed = true;
                },
                onError: (Object failure, StackTrace trace) {
                  error = failure;
                  stack = trace;
                  completed = true;
                },
              );
              return true;
            }),
            isTrue,
          );
          await wait(() => completed, 'actual collection operation receipt');
          expect(
            await tester.runAsync(() async {
              await receipt!;
              return true;
            }),
            isTrue,
          );
          if (error != null) Error.throwWithStackTrace(error!, stack!);
        } catch (_) {
          if (receipt != null && !completed) uncertain = true;
          rethrow;
        }
      }

      try {
        await real(() async {
          runtime = CollectionRuntime(
            locationForProfile: (_) async => filename,
            createDriver: () async => CollectionSqliteDriver(
              openDatabase: (path) => db = sqlite.sqlite3.open(path),
            ),
          );
          created = true;
          await runtime.openOrCreate(
            ProfileId.defaultId,
            callbacks: (storage) =>
                appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
          );
          final storage = runtime.storage!;
          final basic = (await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          )).firstWhere((type) => type.name == 'Basic');
          final note =
              backend.Note.newNote(basic, randomU64: () => BigInt.from(55))
                ..setField(0, 'Actual whiteboard collection')
                ..setField(1, 'Answer');
          note.prepareForUpdate(basic, normalizeText: false);
          await storage.addNoteToDeck(note, Int64.ONE);
          await runtime.flushPendingWrites();
          controller = CollectionReviewerSessionController(runtime, Int64.ONE);
          controllerCreated = true;
        });
        mountedReviewer = true;
        await tester.pumpWidget(
          _app(
            ReviewerScreen(
              controller: controller,
              profileId: ProfileId.defaultId.value,
              selectedStudyDeckId: Int64.ONE,
              whiteboardPreferences: ReviewerWhiteboardPreferences(
                read: (_) async => true,
                write: (_, _) async {},
              ),
              whiteboardSaver: saver,
              whiteboardEncoder: encode,
            ),
          ),
        );
        await wait(
          () => board.evaluate().length == 1 && controller.current != null,
          'actual collection reviewer loaded',
        );
        await tester.pumpAndSettle();
        await real(() async {
          baseline = snapshot(db);
        });
        final canvas = find.byKey(
          const ValueKey('reviewer-whiteboard-ink-canvas'),
        );
        await tester.tapAt(tester.getCenter(canvas));
        await tester.pumpAndSettle();
        await save();
        await wait(
          () =>
              saver.files.length == 1 &&
              !tester.state<ReviewerBoardState>(board).saving,
          'actual collection whiteboard file',
        );
        await real(() async {
          expect(snapshot(db), baseline);
        });
        final oldEpoch = runtime.sqliteViewEpoch;
        gate = Completer<void>();
        await save();
        await wait(
          () => captures.length == 2,
          'held actual collection encoder',
        );
        await real(() async {
          await runtime.switchProfile(ProfileId.defaultId, () async {});
          expect(runtime.sqliteViewEpoch, isNot(same(oldEpoch)));
          expect(snapshot(db), baseline);
        });
        gate.complete();
        gate = null;
        await wait(
          () => !tester.state<ReviewerBoardState>(board).saving,
          'stale actual session encoder settled',
        );
        expect(saver.files, hasLength(1));
        // Even a rebuild with the same visible card cannot rebind that session
        // to the new collection view. Actual shortcut and toolbar both reject.
        await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
        await tester.pumpAndSettle();
        expect(
          find.text('Whiteboard export unavailable for this review session'),
          findsOneWidget,
        );
        final stale = find.descendant(
          of: board,
          matching: find.byWidgetPredicate(
            (w) =>
                w is IconButton &&
                w.tooltip == '${strings.boardSave} · Review session changed',
          ),
        );
        expect(tester.widget<IconButton>(stale).onPressed, isNull);
        expect(captures, hasLength(2));
        expect(saver.calls, hasLength(1));
        expect(controller.phase, ReviewSessionPhase.question);
        await real(() async {
          expect(snapshot(db), baseline);
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await real(() async {
          await runtime.close();
          closed = true;
          expect(cold(), baseline);
          await runtime.openOrCreate(
            ProfileId.defaultId,
            callbacks: (storage) =>
                appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
          );
          closed = false;
          expect(snapshot(db), baseline);
          controller = CollectionReviewerSessionController(runtime, Int64.ONE);
          expect(controller.isWhiteboardExportOwnerCurrent, isTrue);
        });
        await tester.pumpWidget(
          _app(
            ReviewerScreen(
              controller: controller,
              profileId: ProfileId.defaultId.value,
              selectedStudyDeckId: Int64.ONE,
              whiteboardPreferences: ReviewerWhiteboardPreferences(
                read: (_) async => true,
                write: (_, _) async {},
              ),
              whiteboardSaver: saver,
              whiteboardEncoder: encode,
            ),
          ),
        );
        await wait(
          () => board.evaluate().length == 1 && controller.current != null,
          'fresh cold reopened session',
        );
        await tester.pumpAndSettle();
        await tester.tapAt(tester.getCenter(canvas));
        await tester.pumpAndSettle();
        await save();
        await wait(
          () =>
              saver.files.length == 2 &&
              !tester.state<ReviewerBoardState>(board).saving,
          'fresh owner file delivered',
        );
        await real(() async {
          expect(snapshot(db), baseline);
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await real(() async {
          await runtime.close();
          closed = true;
          expect(cold(), baseline);
        });
      } finally {
        if (gate != null && !gate.isCompleted) gate.complete();
        await tester.pumpWidget(const SizedBox());
        await wait(
          () => encoding == 0 && !saver.inFlight,
          'actual fixture settled',
        );
        if (controllerCreated && !mountedReviewer) controller.dispose();
        if (created && !closed && !uncertain) {
          await real(() async {
            await runtime.close();
            closed = true;
          });
        }
        if ((!created || closed) && !uncertain) {
          directory.deleteSync(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  testWidgets('whiteboard visibility belongs to the selected study deck', (
    tester,
  ) async {
    _setAsyncPreferences({});
    final parent = Int64.parseInt('9007199254740995');
    final child = Int64.parseInt('9007199254740996');
    final filtered = Int64.parseInt('9007199254740997');
    final schedulers = <_FakeReviewScheduler>[];
    Future<void> open(String profile, Int64? deck, int card) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      final scheduler = _FakeReviewScheduler([
        _state(card, queue: ReviewQueueKind.newCards),
      ]);
      schedulers.add(scheduler);
      await tester.pumpWidget(
        _app(
          ReviewerScreen(
            controller: ReviewSessionControllerAdapter(scheduler),
            profileId: profile,
            selectedStudyDeckId: deck,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    void visible(bool expected) {
      expect(
        find.byType(ReviewerWhiteboard),
        expected ? findsOneWidget : findsNothing,
      );
      expect(
        find.byTooltip(expected ? 'Hide whiteboard' : 'Whiteboard'),
        findsOneWidget,
      );
    }

    Future<void> toggle(String label) async {
      await tester.tap(find.byTooltip(label));
      await tester.pumpAndSettle();
    }

    await open('profile/a', parent, 41);
    visible(false);
    final parentKey = ReviewerWhiteboardPreferences.keyFor((
      profileId: 'profile/a',
      selectedDeckId: parent,
    ));
    final store = SharedPreferencesAsync();
    expect(await store.getBool(parentKey), isNull);
    await toggle('Whiteboard');
    visible(true);
    expect(await store.getBool(parentKey), isTrue);
    await open('profile/a', parent, 42);
    visible(true);
    await open('profile/a', child, 42);
    visible(false);
    await open('profile/a', filtered, 42);
    visible(false);
    await toggle('Whiteboard');
    await open('profile/b', parent, 42);
    visible(false);
    await open('profile/a', null, 42);
    visible(false);
    await toggle('Whiteboard');
    await open('profile/a', parent, 43);
    visible(true);
    await toggle('Hide whiteboard');
    visible(false);
    await open('profile/a', parent, 44);
    visible(false);
    expect(await store.getBool(parentKey), isFalse);
    await open('profile/a', filtered, 45);
    visible(true);
    expect(schedulers.expand((scheduler) => scheduler.answers), isEmpty);
  });

  testWidgets('whiteboard pauses real auto advance until visibility is known', (
    tester,
  ) async {
    const codec = ReviewerBindingCodec();
    _setAsyncPreferences({
      'gestures': true,
      'binding_SHOW_ANSWER': codec.encode([
        ReviewerBindingValue.forKeyCode(10),
        ReviewerBindingValue.forGesture(
          Gesture.tapCenter,
          side: ReviewerCardSide.question,
        ),
      ]),
    });
    final deck = Int64(91);
    Future<(ReviewSessionControllerAdapter, _FakeReviewScheduler)> open(
      String profile,
      Future<bool?> Function(String) read, {
      int cards = 1,
    }) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      final scheduler =
          _FakeReviewScheduler([
              for (var i = 0; i < cards; i++)
                _state(41 + i, queue: ReviewQueueKind.newCards),
            ])
            ..autoAdvanceSettings = const AutoAdvanceSettings(
              questionAction: QuestionAction.showAnswer,
              answerAction: AnswerAction.answerHard,
              durationToShowQuestionFor: Duration(milliseconds: 10),
              durationToShowAnswerFor: Duration(milliseconds: 10),
              waitForAudio: false,
            );
      final controller = ReviewSessionControllerAdapter(scheduler);
      // Enable before start: a new session would ordinarily schedule both
      // sides automatically as soon as its first card becomes available.
      await controller.toggleAutoAdvance(
        activatedMessage: 'enabled',
        deactivatedMessage: 'disabled',
      );
      expect(controller.isAutoAdvanceEnabled, isTrue);
      await tester.pumpWidget(
        _app(
          ReviewerScreen(
            controller: controller,
            profileId: profile,
            selectedStudyDeckId: deck,
            whiteboardPreferences: ReviewerWhiteboardPreferences(
              read: read,
              write: (_, _) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return (controller, scheduler);
    }

    Future<void> advanceTimers() async {
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 40));
      await tester.pumpAndSettle();
    }

    Finder reveal() => find.widgetWithText(FilledButton, 'Show answer');
    final heldVisible = Completer<bool?>();
    final (visibleController, visibleScheduler) = await open(
      'visible',
      (_) => heldVisible.future,
    );
    expect(visibleController.phase, ReviewSessionPhase.question);
    expect(find.byType(ReviewerWhiteboard), findsNothing);
    expect(tester.widget<FilledButton>(reveal()).onPressed, isNull);
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.tap(find.byKey(const ValueKey('review-scroll')));
    await advanceTimers();
    expect(visibleController.phase, ReviewSessionPhase.question);
    expect(visibleScheduler.answers, isEmpty);
    heldVisible.complete(true);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewerWhiteboard), findsOneWidget);
    await advanceTimers();
    expect(visibleController.phase, ReviewSessionPhase.question);
    expect(visibleScheduler.answers, isEmpty);
    await tester.tap(find.byTooltip('Hide whiteboard'));
    await tester.pumpAndSettle();
    await advanceTimers();
    expect(visibleScheduler.answers, [(Int64(41), ReviewRating.hard)]);

    final heldHidden = Completer<bool?>();
    final (hiddenController, hiddenScheduler) = await open(
      'hidden',
      (_) => heldHidden.future,
    );
    await advanceTimers();
    expect(hiddenController.phase, ReviewSessionPhase.question);
    expect(hiddenScheduler.answers, isEmpty);
    heldHidden.complete(false);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewerWhiteboard), findsNothing);
    await advanceTimers();
    expect(hiddenScheduler.answers, [(Int64(41), ReviewRating.hard)]);

    const feedback =
        'Whiteboard preference unavailable. Automatic advance is paused until you toggle the whiteboard.';
    final hung = Completer<bool?>();
    final (timeoutController, timeoutScheduler) = await open(
      'timeout',
      (_) => hung.future,
      cards: 2,
    );
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text(feedback), findsOneWidget);
    expect(find.byType(ReviewerWhiteboard), findsNothing);
    expect(timeoutController.phase, ReviewSessionPhase.question);
    expect(timeoutScheduler.answers, isEmpty);
    expect(tester.widget<FilledButton>(reveal()).onPressed, isNotNull);
    await tester.tap(reveal());
    await tester.pumpAndSettle();
    expect(timeoutController.phase, ReviewSessionPhase.answer);
    await advanceTimers();
    expect(timeoutScheduler.answers, isEmpty);
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();
    expect(timeoutScheduler.answers, [(Int64(41), ReviewRating.good)]);
    hung.complete(true);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewerWhiteboard), findsNothing);
    expect(timeoutController.phase, ReviewSessionPhase.question);
    await tester.tap(find.byTooltip('Whiteboard'));
    await tester.pumpAndSettle();
    expect(find.text(feedback), findsNothing);
    await tester.tap(find.byTooltip('Hide whiteboard'));
    await tester.pumpAndSettle();
    await advanceTimers();
    expect(timeoutScheduler.answers, [
      (Int64(41), ReviewRating.good),
      (Int64(42), ReviewRating.hard),
    ]);

    final (failedController, failedScheduler) = await open('failed', (_) async {
      throw StateError('preference read failed');
    });
    expect(find.text(feedback), findsOneWidget);
    await advanceTimers();
    expect(failedController.phase, ReviewSessionPhase.question);
    expect(failedScheduler.answers, isEmpty);
    await tester.tap(reveal());
    await tester.pumpAndSettle();
    await advanceTimers();
    expect(failedController.phase, ReviewSessionPhase.answer);
    expect(failedScheduler.answers, isEmpty);
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();
    expect(failedScheduler.answers, [(Int64(41), ReviewRating.good)]);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(minutes: 2)));

  testWidgets(
    'pending whiteboard blocks real mutation menus and pinned shortcuts until manual review is safe',
    (tester) async {
      _setAsyncPreferences({
        controlsKey: <String>[
          'review.Q=FLAG_MENU',
          'review.B=BURY_MENU',
          'review.C=SUSPEND_MENU',
          'review.F=TOGGLE_FLAG_RED',
          'review.V=BURY_CARD',
          'review.N=SUSPEND_NOTE',
          'review.X=USER_ACTION_1',
          'slot.USER_ACTION_1=SUSPEND_CARD',
          'pin.USER_ACTION_1=true',
          'pin.FLAG_MENU=true',
          'pin.BURY_MENU=true',
          'pin.SUSPEND_MENU=true',
        ],
      });
      final tools = find.byKey(const Key('review-tools'));
      final pinned = find.byTooltip('Quick actions');
      Finder item(ViewerCommand command) => find.byWidgetPredicate(
        (widget) =>
            widget is PopupMenuItem<ViewerCommand> && widget.value == command,
      );
      Future<(ReviewSessionControllerAdapter, _FakeReviewScheduler)> open(
        String profile,
        Completer<bool?> held, {
        VoidCallback? statistics,
      }) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        final scheduler = _FakeReviewScheduler([
          for (final id in [41, 42, 43, 44])
            _state(id, queue: ReviewQueueKind.review),
        ]);
        final controller = ReviewSessionControllerAdapter(scheduler);
        await tester.pumpWidget(
          _app(
            ReviewerScreen(
              controller: controller,
              profileId: profile,
              selectedStudyDeckId: Int64(96),
              whiteboardPreferences: ReviewerWhiteboardPreferences(
                read: (_) => held.future,
                write: (_, _) async {},
              ),
              onOpenStatistics: statistics,
            ),
          ),
        );
        await tester.pumpAndSettle();
        return (controller, scheduler);
      }

      void noMutation(_FakeReviewScheduler scheduler) {
        expect(scheduler.setFlags, isEmpty);
        expect(scheduler.toggledFlags, isEmpty);
        expect(scheduler.buriedCards, isEmpty);
        expect(scheduler.suspendedCards, isEmpty);
        expect(scheduler.suspendedNotes, isEmpty);
        expect(scheduler.answers, isEmpty);
      }

      Future<void> blockedKeys() async {
        for (final key in [
          LogicalKeyboardKey.keyQ,
          LogicalKeyboardKey.keyB,
          LogicalKeyboardKey.keyC,
          LogicalKeyboardKey.keyF,
          LogicalKeyboardKey.keyV,
          LogicalKeyboardKey.keyN,
          LogicalKeyboardKey.keyX,
        ]) {
          await tester.sendKeyEvent(key);
          await tester.pump();
          expect(find.byType(SimpleDialog), findsNothing);
        }
      }

      final held = Completer<bool?>();
      final (controller, scheduler) = await open('pending', held);
      expect(
        tester.widget<PopupMenuButton<ViewerCommand>>(tools).enabled,
        isFalse,
      );
      await tester.tap(tools);
      await tester.pump();
      expect(item(ViewerCommand.TOGGLE_FLAG_RED), findsNothing);
      await blockedKeys();
      expect(controller.current?.schedulingSnapshot, Int64(41));
      noMutation(scheduler);
      await tester.tap(pinned);
      await tester.pumpAndSettle();
      for (final command in [
        ViewerCommand.FLAG_MENU,
        ViewerCommand.BURY_MENU,
        ViewerCommand.SUSPEND_MENU,
        ViewerCommand.USER_ACTION_1,
      ]) {
        expect(
          tester.widget<PopupMenuItem<ViewerCommand>>(item(command)).enabled,
          isFalse,
        );
      }
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
      noMutation(scheduler);
      held.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(ReviewerWhiteboard), findsOneWidget);
      expect(
        tester.widget<PopupMenuButton<ViewerCommand>>(tools).enabled,
        isFalse,
      );
      await blockedKeys();
      noMutation(scheduler);
      await tester.tap(find.byTooltip('Hide whiteboard'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<PopupMenuButton<ViewerCommand>>(tools).enabled,
        isTrue,
      );
      await tester.tap(tools);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Red flag'));
      await tester.tap(find.text('Red flag'));
      await tester.pumpAndSettle();
      expect(scheduler.toggledFlags, [(Int64(41), PreviewerFlag.red)]);
      await tester.tap(pinned);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<PopupMenuItem<ViewerCommand>>(
              item(ViewerCommand.USER_ACTION_1),
            )
            .enabled,
        isTrue,
      );
      await tester.tap(item(ViewerCommand.USER_ACTION_1));
      await tester.pumpAndSettle();
      expect(scheduler.suspendedCards, [Int64(41)]);
      expect(controller.current?.schedulingSnapshot, Int64(42));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bury card'));
      await tester.pumpAndSettle();
      expect(scheduler.buriedCards, [Int64(42)]);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Suspend note'));
      await tester.pumpAndSettle();
      expect(scheduler.suspendedNotes, [Int64(43)]);

      // Safe navigation remains in the real review-tools popup even while
      // direct mutations are filtered. Timeout releases manual operations.
      final hung = Completer<bool?>();
      var statisticsCalls = 0;
      final (timed, timedScheduler) = await open(
        'timeout-menus',
        hung,
        statistics: () => statisticsCalls++,
      );
      expect(
        tester.widget<PopupMenuButton<ViewerCommand>>(tools).enabled,
        isTrue,
      );
      await tester.tap(tools);
      await tester.pumpAndSettle();
      expect(item(ViewerCommand.STATISTICS), findsOneWidget);
      expect(item(ViewerCommand.TOGGLE_FLAG_RED), findsNothing);
      for (final command in [
        ViewerCommand.FLAG_MENU,
        ViewerCommand.BURY_MENU,
        ViewerCommand.SUSPEND_MENU,
      ]) {
        expect(item(command), findsNothing);
      }
      await tester.tap(item(ViewerCommand.STATISTICS));
      await tester.pumpAndSettle();
      expect(statisticsCalls, 1);
      noMutation(timedScheduler);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);
      await tester.tap(find.text('Bury card'));
      await tester.pumpAndSettle();
      expect(timedScheduler.buriedCards, [Int64(41)]);
      expect(timed.current?.schedulingSnapshot, Int64(42));
      hung.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(ReviewerWhiteboard), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets(
    'opened review choices cannot mutate after board intent or owner changes',
    (tester) async {
      _setAsyncPreferences({
        controlsKey: <String>['review.Q=FLAG_MENU', 'review.B=BURY_MENU'],
      });
      final scheduler = _FakeReviewScheduler([
        _state(41, queue: ReviewQueueKind.review),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      ReviewerWhiteboardPreferences hidden() => ReviewerWhiteboardPreferences(
        read: (_) async => false,
        write: (_, _) async {},
      );
      var preferences = hidden();
      var profile = 'menu-owner';
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StatefulBuilder(
            builder: (_, setState) {
              update = setState;
              return ReviewerScreen(
                controller: controller,
                profileId: profile,
                selectedStudyDeckId: Int64(96),
                whiteboardPreferences: preferences,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final state = tester.state(find.byType(ReviewerScreen));
      final card = controller.current?.card;
      await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);
      update(() => preferences = hidden());
      await tester.pumpAndSettle();
      expect(
        tester.state(find.byType(ReviewerScreen, skipOffstage: false)),
        same(state),
      );
      expect(controller.current?.card, same(card));
      await tester.tap(find.text('Red flag'));
      await tester.pumpAndSettle();
      expect(scheduler.setFlags, isEmpty);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);
      update(() => profile = 'other-menu-owner');
      await tester.pumpAndSettle();
      expect(controller.current?.card, same(card));
      await tester.tap(find.text('Bury card'));
      await tester.pumpAndSettle();
      expect(scheduler.buriedCards, isEmpty);

      final tools = find.byKey(const Key('review-tools'));
      await tester.tap(tools);
      await tester.pumpAndSettle();
      update(() => profile = 'menu-owner');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Red flag'));
      await tester.tap(find.text('Red flag'));
      await tester.pumpAndSettle();
      expect(scheduler.toggledFlags, isEmpty);
      expect(controller.current?.card, same(card));

      await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Red flag'));
      await tester.pumpAndSettle();
      expect(scheduler.setFlags, [(Int64(41), PreviewerFlag.red)]);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('same mounted owner change cannot reuse old whiteboard intent', (
    tester,
  ) async {
    _setAsyncPreferences({});
    final deck = Int64(92);
    final first = (profileId: 'owner-one', selectedDeckId: deck);
    final second = (profileId: 'owner-two', selectedDeckId: deck);
    final firstKey = ReviewerWhiteboardPreferences.keyFor(first);
    final secondKey = ReviewerWhiteboardPreferences.keyFor(second);
    final held = Completer<bool?>();
    final writes = <(String, bool)>[];
    final reads = <String>[];
    final preferences = ReviewerWhiteboardPreferences(
      read: (key) async {
        reads.add(key);
        if (key == firstKey) return held.future;
        return false;
      },
      write: (key, visible) async {
        writes.add((key, visible));
      },
    );
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    var profile = first.profileId;
    late StateSetter replaceOwner;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: StatefulBuilder(
          builder: (context, setState) {
            replaceOwner = setState;
            return ReviewerScreen(
              controller: controller,
              profileId: profile,
              selectedStudyDeckId: deck,
              whiteboardPreferences: preferences,
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final state = tester.state(find.byType(ReviewerScreen));
    await tester.tap(find.byTooltip('Whiteboard'));
    await tester.pumpAndSettle();
    expect(find.byType(ReviewerWhiteboard), findsOneWidget);
    replaceOwner(() => profile = second.profileId);
    await tester.pumpAndSettle();
    expect(tester.state(find.byType(ReviewerScreen)), same(state));
    expect(find.byType(ReviewerWhiteboard), findsNothing);
    expect(reads, [firstKey, secondKey]);
    held.complete(true);
    await tester.pumpAndSettle();
    expect(find.byType(ReviewerWhiteboard), findsNothing);
    expect(writes, [(firstKey, true)]);
    expect(controller.phase, ReviewSessionPhase.question);
    expect(scheduler.answers, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'unkeyed replacement controller fails closed without stale board writes',
    (tester) async {
      _setAsyncPreferences({});
      final oldScheduler = _FakeReviewScheduler([
        _state(41, queue: ReviewQueueKind.newCards),
      ]);
      final newScheduler = _FakeReviewScheduler([
        _state(42, queue: ReviewQueueKind.newCards),
      ]);
      final original = ReviewSessionControllerAdapter(oldScheduler);
      final replacement = ReviewSessionControllerAdapter(newScheduler);
      var active = original;
      late StateSetter replaceController;
      final held = Completer<bool?>();
      final writes = <(String, bool)>[];
      final preferences = ReviewerWhiteboardPreferences(
        read: (_) => held.future,
        write: (key, visible) async {
          writes.add((key, visible));
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: StatefulBuilder(
            builder: (context, setState) {
              replaceController = setState;
              return ReviewerScreen(
                controller: active,
                profileId: 'unkeyed',
                selectedStudyDeckId: Int64(93),
                whiteboardPreferences: preferences,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final state = tester.state(find.byType(ReviewerScreen));
      replaceController(() => active = replacement);
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(ReviewerScreen)), same(state));
      expect(
        find.text('Study session changed. Close and reopen the reviewer.'),
        findsOneWidget,
      );
      expect(newScheduler.currentStateCalls, 0);
      held.complete(true);
      await tester.pumpAndSettle();
      expect(find.byType(ReviewerWhiteboard), findsNothing);
      expect(writes, isEmpty);
      expect(oldScheduler.answers, isEmpty);
      expect(newScheduler.answers, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      // The replacement was never bound to this State.
      replacement.dispose();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'whiteboard ignores stale reads and serializes queued writes across routes',
    (tester) async {
      _setAsyncPreferences({});
      final deck = Int64(9);
      final owner = (profileId: 'first', selectedDeckId: deck);
      final key = ReviewerWhiteboardPreferences.keyFor(owner);
      final oldRead = Completer<bool?>();
      final pendingWrite = Completer<void>();
      final values = <String, bool>{};
      final writes = <(String, bool)>[];
      var readCalls = 0;
      var failRead = false;
      var failWrite = false;
      final preferences = ReviewerWhiteboardPreferences(
        read: (name) async {
          if (failRead) throw StateError('read failure');
          if (name == key && readCalls++ == 0) return oldRead.future;
          return values[name];
        },
        write: (name, visible) async {
          writes.add((name, visible));
          if (name == key && writes.length == 1) await pendingWrite.future;
          if (failWrite) throw StateError('write failure');
          values[name] = visible;
        },
      );
      Future<void> open(String profile) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          _app(
            ReviewerScreen(
              controller: ReviewSessionControllerAdapter(
                _FakeReviewScheduler([
                  _state(41, queue: ReviewQueueKind.newCards),
                ]),
              ),
              profileId: profile,
              selectedStudyDeckId: deck,
              whiteboardPreferences: preferences,
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await open('first');
      await tester.tap(find.byTooltip('Whiteboard'));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewerWhiteboard), findsOneWidget);
      oldRead.complete(false);
      await tester.pumpAndSettle();
      expect(find.byType(ReviewerWhiteboard), findsOneWidget);
      expect(writes, [(key, true)]);
      // Old write stays on first's key. Second profile loads independently.
      await open('second');
      expect(find.byType(ReviewerWhiteboard), findsNothing);
      await open('first');
      expect(find.byType(ReviewerWhiteboard), findsNothing);
      pendingWrite.complete();
      await tester.pumpAndSettle();
      expect(find.byType(ReviewerWhiteboard), findsOneWidget);
      expect(writes, [(key, true)]); // Restore must not write.
      failWrite = true;
      await tester.tap(find.byTooltip('Hide whiteboard'));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewerWhiteboard), findsNothing);
      failWrite = false;
      failRead = true;
      await open('first');
      expect(find.byType(ReviewerWhiteboard), findsNothing);
      failRead = false;
      await tester.tap(find.byTooltip('Whiteboard'));
      await tester.pumpAndSettle();
      expect(find.byType(ReviewerWhiteboard), findsOneWidget);
      await tester.tap(find.byTooltip('Hide whiteboard'));
      await tester.pumpAndSettle();
      expect(values[key], isFalse);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'real Deck Picker uses selected parent visibility across collections',
    (tester) async {
      _setAsyncPreferences({});
      final directory = io.Directory.systemTemp.createTempSync('anki-board-');
      final first = '${directory.path}/first.anki2';
      final second = '${directory.path}/second.anki2';
      late sqlite.Database db;
      late CollectionRuntime runtime;
      CollectionRuntime? ownedRuntime;
      Future<void> open(String profile, String path) async {
        runtime = CollectionRuntime(
          locationForProfile: (_) async => path,
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (filename) => db = sqlite.sqlite3.open(filename),
          ),
        );
        ownedRuntime = runtime;
        final id = ProfileId(profile);
        await runtime.switchProfile(id, () async {});
        await runtime.openOrCreate(
          id,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        expect(runtime.openProfileId, id);
      }

      Map<String, Object> snapshot(sqlite.Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
      Map<String, Object> physical(String path) {
        final connection = sqlite.sqlite3.open(
          path,
          mode: sqlite.OpenMode.readOnly,
        );
        try {
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      Future<void> unmount() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle().timeout(const Duration(seconds: 10));
      }

      Future<void> closeRuntime() async {
        final current = ownedRuntime;
        if (current == null) return;
        await current.close().timeout(const Duration(seconds: 10));
        ownedRuntime = null;
      }

      Future<void> study(
        String profile,
        Int64 deck,
        Int64 card,
        bool visible,
      ) async {
        await unmount();
        await tester.pumpWidget(
          _app(
            DeckPickerScreen(
              repository: CollectionDeckPickerRepository(runtime),
              profileId: profile,
              initialReviewDeckId: deck.toInt(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final screen = tester.widget<ReviewerScreen>(
          find.byType(ReviewerScreen),
        );
        expect(screen.selectedStudyDeckId, deck);
        expect(screen.profileId, profile);
        expect(screen.controller.current?.schedulingSnapshot, card);
        expect(screen.controller.phase, ReviewSessionPhase.question);
        expect(
          find.byType(ReviewerWhiteboard),
          visible ? findsOneWidget : findsNothing,
        );
        expect(find.text('Child question'), findsOneWidget);
      }

      try {
        await open('first', first);
        final storage = runtime.storage!;
        final parent = await storage.getOrCreateNormalDeck('Board parent');
        final child = await storage.getOrCreateNormalDeck(
          'Board parent::Child',
        );
        final types = await storage.getNotetypesByIds(
          await storage.getAllNotetypeIds(),
        );
        final basic = types.firstWhere((type) => type.name == 'Basic');
        final note = backend.Note.newNote(basic, randomU64: () => BigInt.one)
          ..setField(0, 'Child question')
          ..setField(1, 'Answer')
          ..prepareForUpdate(basic, normalizeText: false);
        await storage.addNoteToDeck(note, child.id);
        await runtime.flushPendingWrites();
        final row = db.select('SELECT id,did FROM cards').single;
        final card = Int64.parseInt(row['id'].toString());
        expect(Int64.parseInt(row['did'].toString()), child.id);
        final before = snapshot(db);
        await study('first', parent.id, card, false);
        await tester.tap(find.byTooltip('Whiteboard'));
        await tester.pumpAndSettle();
        expect(find.byType(ReviewerWhiteboard), findsOneWidget);
        await study('first', child.id, card, false);
        await study('first', parent.id, card, true);
        await unmount();
        expect(snapshot(db), before);
        await closeRuntime();
        expect(physical(first), before);
        io.File(first).copySync(second);
        await open('second', second);
        await study('second', parent.id, card, false);
        await unmount();
        expect(snapshot(db), before);
        await closeRuntime();
        expect(physical(second), before);
        await open('first', first);
        await study('first', parent.id, card, true);
        await unmount();
        expect(snapshot(db), before);

        // Build a real filtered deck using the Deck Picker repository's actual
        // creation route. The same real child card moves into it, with its
        // original deck retained; visibility must use the selected filtered ID.
        final repository = CollectionDeckPickerRepository(runtime);
        await repository.buildFilteredDeck(
          const FilteredDeckRequest(
            name: 'Board filtered',
            search1: 'deck:"Board parent::Child"',
            limit1: '10',
            order1: 0,
            search2: '',
            limit2: '0',
            order2: 0,
            secondFilterEnabled: false,
            shouldReschedule: true,
            delayAgain: '60',
            delayHard: '600',
            delayGood: '0',
            allowEmpty: false,
          ),
        );
        final filtered = runtime.storage!.decks.getDeckId('Board filtered')!;
        expect(filtered, isNot(parent.id));
        expect(filtered, isNot(child.id));
        final moved = (await runtime.storage!.getCard(card))!;
        expect(moved.deckId, filtered);
        expect(moved.originalDeckId, child.id);
        await runtime.flushPendingWrites();
        final filteredBefore = snapshot(db);
        await study('first', filtered, card, false);
        await tester.tap(find.byTooltip('Whiteboard'));
        await tester.pumpAndSettle();
        expect(find.byType(ReviewerWhiteboard), findsOneWidget);
        await study('first', filtered, card, true);
        await unmount();
        expect(snapshot(db), filteredBefore);
        await closeRuntime();
        expect(physical(first), filteredBefore);
        await open('first', first);
        await study('first', filtered, card, true);
        await unmount();
        expect(snapshot(db), filteredBefore);
        await closeRuntime();
        expect(physical(first), filteredBefore);
      } finally {
        try {
          await unmount();
        } finally {
          await closeRuntime();
          directory.deleteSync(recursive: true);
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets('supported final rating can be undone by touch', (tester) async {
    _setAsyncPreferences({});
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ])..supportsPostFinishHistory = true;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await controller.showAnswer();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.finished);
    await tester.tap(find.text('Undo review'));
    await tester.pumpAndSettle();
    expect(scheduler.undoneAtCards, [Int64(41)]);
    expect(controller.phase, ReviewSessionPhase.question);
  });

  testWidgets('browser suspension refreshes the eligible reviewer queue', (
    tester,
  ) async {
    _setAsyncPreferences({
      controlsKey: <String>[
        'review.X=USER_ACTION_1',
        'slot.USER_ACTION_1=STATISTICS',
      ],
    });
    late sqlite.Database db;
    var failures = 0;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => ':memory:',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (_) => db = sqlite.sqlite3.openInMemory(),
        flush: () {
          if (failures > 0) {
            failures--;
            throw StateError('flush failed');
          }
        },
      ),
    );
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
    final storage = runtime.storage!;
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final basic = types.firstWhere((type) => type.name == 'Basic');
    final note = backend.Note.newNote(basic, randomU64: () => BigInt.one)
      ..setField(0, 'Question')
      ..setField(1, 'Answer');
    note.prepareForUpdate(basic, normalizeText: false);
    await storage.addNoteToDeck(note, Int64.ONE);
    final sibling = await storage.addCard(
      backend.Card.newCard(
        noteId: note.id,
        templateIdx: 0,
        deckId: Int64.ONE,
        due: 2,
      ),
    );
    final controller = CollectionReviewerSessionController(runtime, Int64.ONE);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    Future<void> menu(ViewerCommand command) async {
      await tester.tap(find.byKey(const Key('review-tools')));
      await tester.pumpAndSettle();
      final item = find.byWidgetPredicate(
        (w) => w is PopupMenuItem<ViewerCommand> && w.value == command,
      );
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    final suspended = controller.current!.schedulingSnapshot;
    await menu(ViewerCommand.BROWSE);
    db.execute('update cards set queue=-1 where id=?', [suspended.toInt()]);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(controller.error, isNull);
    expect(controller.current?.schedulingSnapshot, sibling);
    await menu(ViewerCommand.BROWSE);
    final browser =
        tester
                .widget<CardBrowserScreen>(find.byType(CardBrowserScreen))
                .controller
            as CollectionCardBrowserController;
    await browser.performBulkAction(CardBrowserBulkAction.suspend, [
      BrowserRowId.bigInt(BigInt.parse(sibling.toString())),
    ]);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(controller.canUndoFinishedRemoval, isTrue);
    await controller.undo();
    await tester.pumpAndSettle();
    expect(controller.current?.schedulingSnapshot, sibling);
    await controller.showAnswer();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-easy')));
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.finished);
    expect(storage.revlog.getRevlogEntriesForCard(sibling), hasLength(1));
    await tester.tap(find.text('Undo review'));
    await tester.pumpAndSettle();
    expect(controller.current?.schedulingSnapshot, sibling);
    expect(storage.revlog.getRevlogEntriesForCard(sibling), isEmpty);
    expect((await storage.getCard(sibling))!.queue, backend.CardQueue.newCard);
    await tester.pumpWidget(const SizedBox.shrink());
    await runtime.close();
  });

  testWidgets('review change scope, invalid days, undo and stale siblings', (
    tester,
  ) async {
    _setAsyncPreferences({
      controlsKey: <String>[
        'review.X=USER_ACTION_1',
        'slot.USER_ACTION_1=STATISTICS',
      ],
    });
    late sqlite.Database db;
    var failures = 0;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => ':memory:',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (_) => db = sqlite.sqlite3.openInMemory(),
        flush: () {
          if (failures > 0) {
            failures--;
            throw StateError('flush failed');
          }
        },
      ),
    );
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
    final storage = runtime.storage!;
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final basic = types.firstWhere((type) => type.name == 'Basic');
    final note = backend.Note.newNote(basic, randomU64: () => BigInt.one)
      ..setField(0, 'Question')
      ..setField(1, 'Answer');
    note.prepareForUpdate(basic, normalizeText: false);
    await storage.addNoteToDeck(note, Int64.ONE);
    final sibling = await storage.addCard(
      backend.Card.newCard(
        noteId: note.id,
        templateIdx: 0,
        deckId: Int64.ONE,
        due: 2,
      ),
    );
    final controller = CollectionReviewerSessionController(runtime, Int64.ONE);
    var statistics = 0;
    var options = 0;
    await tester.pumpWidget(
      _app(
        ReviewerScreen(
          controller: controller,
          onOpenStatistics: () => statistics++,
          onOpenDeckOptions: () async {
            options++;
            return false;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> menu(ViewerCommand command) async {
      await tester.tap(find.byKey(const Key('review-tools')));
      await tester.pumpAndSettle();
      final item = find.byWidgetPredicate(
        (w) => w is PopupMenuItem<ViewerCommand> && w.value == command,
      );
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await menu(ViewerCommand.STATISTICS);
    expect(statistics, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
    await tester.pumpAndSettle();
    expect(statistics, 2);
    await menu(ViewerCommand.DECK_OPTIONS);
    expect(options, 1);
    await menu(ViewerCommand.BROWSE);
    expect(
      tester
          .widget<CardBrowserScreen>(find.byType(CardBrowserScreen))
          .launchDeckId,
      Int64.ONE,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(controller.current, isNotNull);

    final edited = (await storage.getNote(note.id))!;
    edited.setField(0, 'New revision');
    edited.prepareForUpdate(basic, normalizeText: false);
    await storage.updateNote(edited);
    await menu(ViewerCommand.DELETE);
    expect(find.byKey(const Key('review-confirm-change')), findsNothing);
    expect(controller.current!.card.questionHtml, contains('New revision'));
    final first = controller.current!.schedulingSnapshot;
    final confirm = find.byKey(const Key('review-confirm-change'));
    final input = find.byKey(const Key('review-due-days'));
    await menu(ViewerCommand.RESCHEDULE_NOTE);
    expect(find.text('Cards · 1'), findsOneWidget);
    for (final bad in ['-1', '36501', '0x10', '']) {
      await tester.enterText(input, bad);
      await tester.pump();
      expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    }
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(controller.current!.schedulingSnapshot, first);
    await menu(ViewerCommand.RESCHEDULE_NOTE);
    await tester.enterText(input, '5');
    await tester.pump();
    failures = 2;
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      expect(controller.error, isA<StateError>());
      expect(storage.revlog.getRevlogEntriesForCard(first), hasLength(1));
      await controller.retry();
      await tester.pumpAndSettle();
    }
    expect(storage.revlog.getRevlogEntriesForCard(first), hasLength(1));
    expect(controller.error, isNull);
    expect((await storage.getCard(first))!.interval, 5);
    expect((await storage.getCard(sibling))!.queue, backend.CardQueue.newCard);
    expect(controller.current?.schedulingSnapshot, sibling);
    await controller.undo();
    await tester.pumpAndSettle();
    expect((await storage.getCard(first))!.queue, backend.CardQueue.newCard);
    await controller.setFlag(PreviewerFlag.red);
    await controller.toggleMark();
    await tester.pumpAndSettle();
    await menu(ViewerCommand.DELETE);
    expect(find.text('Notes · 1'), findsOneWidget);
    expect(find.text('Cards · 2'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await storage.getNote(note.id), isNotNull);
    await menu(ViewerCommand.DELETE);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(controller.error, isNull);
    expect(await storage.getCard(first), isNull);
    expect(await storage.getCard(sibling), isNull);
    expect(await storage.getNote(note.id), isNull);
    expect(controller.canUndoFinishedRemoval, isTrue);
    await controller.undo();
    await tester.pumpAndSettle();
    expect(await storage.getCard(first), isNotNull);
    expect(await storage.getCard(sibling), isNotNull);
    expect(controller.current, isNotNull);
    await menu(ViewerCommand.DELETE);
    final extra = await storage.addCard(
      backend.Card.newCard(
        noteId: note.id,
        templateIdx: 2,
        deckId: Int64.ONE,
        due: 3,
      ),
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(controller.error, isA<StateError>());
    expect(await storage.getCard(extra), isNotNull);
    expect(await storage.getNote(note.id), isNotNull);
    final staleId = controller.current!.schedulingSnapshot;
    final finished = CollectionReviewerSessionController(runtime, Int64.ONE);
    await finished.start();
    await finished.changeReviewCard(
      delete: true,
      isCurrent: () => true,
      confirm: (_) async => 0,
      unsupported: (_) => fail('Unexpected rejection'),
    );
    expect(finished.canUndoFinishedRemoval, isTrue);
    await runtime.switchProfile(const ProfileId('other'), () async {});
    await runtime.openOrCreate(
      const ProfileId('other'),
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
    final other = runtime.storage!;
    final otherTypes = await other.getNotetypesByIds(
      await other.getAllNotetypeIds(),
    );
    final type = otherTypes.firstWhere((t) => t.name == 'Basic');
    final copy = backend.Note.newNote(type, randomU64: () => BigInt.two)
      ..setField(0, 'Other profile');
    copy.prepareForUpdate(type, normalizeText: false);
    await other.addNoteToDeck(copy, Int64.ONE);
    db.execute('update cards set id=?', [staleId.toInt()]);
    await other.setSelectedDueDays(
      [(await other.getCard(staleId))!],
      6,
      other.timingTodayForNow().daysElapsed,
      validateSelection: () async {},
    );
    final before = (await other.getCard(staleId))!.toProto();
    expect(finished.canUndoFinishedRemoval, isFalse);
    await finished.undo();
    expect((await other.getCard(staleId))!.toProto(), before);
    finished.dispose();
    var prompts = 0;
    for (final delete in [true, false]) {
      await controller.changeReviewCard(
        delete: delete,
        isCurrent: () => true,
        confirm: (_) async => ++prompts,
        unsupported: (_) => fail('Unexpected rejection'),
      );
    }
    expect(prompts, 0);
    expect((await other.getCard(staleId))!.toProto(), before);
    await tester.pumpWidget(const SizedBox.shrink());
    await runtime.close();
  });

  testWidgets('review tools and keys preserve the answer on add cancellation', (
    tester,
  ) async {
    _setAsyncPreferences({
      controlsKey: <String>[
        'review.X=ADD_NOTE',
        'review.Z=EXIT',
        'review.W=TOGGLE_WHITEBOARD',
      ],
    });
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => ':memory:',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (_) => sqlite.sqlite3.openInMemory(),
      ),
    );
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
    final storage = runtime.storage!;
    final types = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final basic = types.firstWhere((type) => type.name == 'Basic');
    final note = backend.Note.newNote(basic, randomU64: () => BigInt.one)
      ..setField(0, 'Question')
      ..setField(1, 'Answer');
    note.prepareForUpdate(basic, normalizeText: false);
    await storage.addNoteToDeck(note, Int64.ONE);
    final typed = (await storage.getNotetypesByIds([basic.id])).single;
    typed.templates.first.config.qFormat = '{{Front}} {{type:Back}}';
    await storage.updateNotetypeTemplateFormats(expected: basic, edited: typed);
    final controller = CollectionReviewerSessionController(runtime, Int64.ONE);
    var exits = 0;
    await tester.pumpWidget(
      _app(ReviewerScreen(controller: controller, onClose: () => exits++)),
    );
    await tester.pumpAndSettle();
    Future<void> key(LogicalKeyboardKey value) async {
      await tester.sendKeyEvent(value);
      await tester.pumpAndSettle();
    }

    Future<void> menu(ViewerCommand command) async {
      await tester.tap(find.byKey(const Key('review-tools')));
      await tester.pumpAndSettle();
      final item = find.byWidgetPredicate(
        (w) => w is PopupMenuItem<ViewerCommand> && w.value == command,
      );
      await tester.ensureVisible(item);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }

    await key(LogicalKeyboardKey.keyW);
    expect(find.byType(ReviewerWhiteboard), findsOneWidget);
    await key(LogicalKeyboardKey.keyX);
    await key(LogicalKeyboardKey.keyZ);
    expect(exits, 0);
    expect(find.byType(NoteEditorScreen), findsNothing);
    await key(LogicalKeyboardKey.keyW);
    await tester.enterText(find.byType(TextFormField), 'typed value');
    await key(LogicalKeyboardKey.keyX);
    await key(LogicalKeyboardKey.keyZ);
    expect(exits, 0);
    expect(find.byType(NoteEditorScreen), findsNothing);
    await menu(ViewerCommand.ADD_NOTE);
    await tester.tap(find.byTooltip(AppLocalizationsEn().noteEditorCancel));
    await tester.pumpAndSettle();
    expect(find.text('typed value'), findsOneWidget);
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    final shown = controller.current!.card;
    for (final touch in [true, false]) {
      final elapsed = controller.elapsedReviewMilliseconds;
      if (touch) {
        await menu(ViewerCommand.ADD_NOTE);
      } else {
        await key(LogicalKeyboardKey.keyX);
      }
      expect(
        find.byType(NoteEditorScreen),
        findsOneWidget,
        reason: "touch=$touch",
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(controller.current!.card, same(shown));
      expect(controller.phase, ReviewSessionPhase.answer);
      expect(
        controller.elapsedReviewMilliseconds,
        greaterThanOrEqualTo(elapsed),
      );
    }
    await menu(ViewerCommand.RESCHEDULE_NOTE);
    await tester.enterText(find.byKey(const Key('review-due-days')), '0');
    await tester.pump();
    await tester.tap(find.byKey(const Key('review-confirm-change')));
    await tester.pumpAndSettle();
    expect(controller.error, isNull);
    expect(controller.current?.card.id, shown.id);
    expect(controller.phase, ReviewSessionPhase.question);
    expect(
      (await storage.getCard(controller.current!.schedulingSnapshot))!.queue,
      backend.CardQueue.review,
    );
    await menu(ViewerCommand.EXIT);
    await key(LogicalKeyboardKey.keyZ);
    expect(exits, 2);
    await tester.pumpWidget(const SizedBox.shrink());
    await runtime.close();
  });

  test('review controls expose add note and exit commands', () {
    final labels = controlLabels(AppLocalizationsEn());

    expect(labels[ViewerCommand.ADD_NOTE], 'Add');
    expect(labels[ViewerCommand.EXIT], isNotEmpty);
    expect(
      reviewShortcuts({
        'review.X': ViewerCommand.ADD_NOTE.name,
      }, AppLocalizationsEn())['X'],
      ViewerCommand.ADD_NOTE,
    );
  });

  test('hints reveal one or all without executing template scripts', () {
    const hint =
        '<a class="hint" onclick="return false">Field</a><div id="hint1" class="hint" style="display: none">Answer</div>';
    const both = '$hint$hint';
    expect(revealReviewHints(both, 0), both);
    expect(
      'display: none'.allMatches(revealReviewHints(both, 1)),
      hasLength(1),
    );
    expect(revealReviewHints(both, 2), isNot(contains('onclick')));
  });

  setUp(() => _setAsyncPreferences({}));
  testWidgets(
    'review wake lock follows lifecycle, covering route and disposal',
    (tester) async {
      _setAsyncPreferences({
        'reviewer_keep_screen_on': true,
        'reviewer_image_zoom': 150,
      });
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final events = <bool>[];
      final controller = ReviewSessionControllerAdapter(
        _FakeReviewScheduler([
          _state(
            41,
            queue: ReviewQueueKind.newCards,
            questionHtml: '<img width="40" height="30" src="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=">',
          ),
        ]),
      );
      await tester.pumpWidget(
        _app(
          ReviewerScreen(
            controller: controller,
            toggleWakeLock: (value) async => events.add(value),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(events, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(events, [true]);
      final image = find.byType(Image);
      expect(image, findsOneWidget);
      final transform = tester
          .renderObject<RenderBox>(image)
          .getTransformTo(null);
      expect(transform.getMaxScaleOnAxis(), closeTo(1.5, 0.01));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      final nav = Navigator.of(tester.element(find.byType(ReviewerScreen)));
      unawaited(
        nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
      );
      await tester.pumpAndSettle();
      expect(events, [true, false, true, false]);
      nav.pop();
      await tester.pumpAndSettle();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(events, [true, false, true, false, true, false]);
    },
  );
  testWidgets('custom controls confirm replacement, restore and dispatch', (
    tester,
  ) async {
    final prefs = SharedPreferencesAsync();
    await tester.pumpWidget(_app(ReviewerControls(store: prefs)));
    await tester.pumpAndSettle();
    Future<void> tap(String text) async {
      final target = find.text(text).last;
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('Study screen');
    await tap('Swipe left');
    expect(find.text('Eraser'), findsNothing);
    expect(find.text('Clear whiteboard'), findsNothing);
    Navigator.of(tester.element(find.byType(SimpleDialog))).pop();
    await tester.pumpAndSettle();
    await tap('Press a key (A–Z, 1–7 or F5)');
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pumpAndSettle();
    await tap('Show answer');
    await tap('Replace');
    expect(await prefs.getStringList(controlsKey), ['review.A=SHOW_ANSWER']);
    await tap('A');
    await tap('Good');
    await tap('Cancel');
    expect(await prefs.getStringList(controlsKey), ['review.A=SHOW_ANSWER']);
    final controller = ReviewSessionControllerAdapter(
      _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)]),
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
    await tester.pumpAndSettle();
    expect(find.text('Answer 41'), findsOneWidget);
    await tester.pumpWidget(_app(ReviewerControls(store: prefs)));
    await tester.pumpAndSettle();
    await tap('Reset shortcuts and toolbar');
    expect(await prefs.getStringList(controlsKey), isEmpty);
  });
  test(
    'reviewer-only canonical keys preserve exact Android codes and old keys',
    () {
      final expected = <LogicalKeyboardKey, (String, int)>{
        LogicalKeyboardKey.space: ('SPACE', 62),
        LogicalKeyboardKey.enter: ('ENTER', 66),
        LogicalKeyboardKey.numpadEnter: ('NUMPAD_ENTER', 160),
        LogicalKeyboardKey.numpad1: ('NUMPAD_1', 145),
        LogicalKeyboardKey.numpad2: ('NUMPAD_2', 146),
        LogicalKeyboardKey.numpad3: ('NUMPAD_3', 147),
        LogicalKeyboardKey.numpad4: ('NUMPAD_4', 148),
        LogicalKeyboardKey.numpad5: ('NUMPAD_5', 149),
        LogicalKeyboardKey.numpad6: ('NUMPAD_6', 150),
        LogicalKeyboardKey.numpad7: ('NUMPAD_7', 151),
        LogicalKeyboardKey.digit1: ('1', 8),
        LogicalKeyboardKey.keyA: ('A', 29),
        LogicalKeyboardKey.f5: ('F5', 135),
      };
      for (final entry in expected.entries) {
        final (name, code) = entry.value;
        expect(reviewerShortcutName(entry.key), name);
        expect(
          shortcutBinding(name).binding,
          ReviewerBindingValue.forKeyCode(code).binding,
        );
        expect(reviewerShortcutLabels[name], isNotEmpty);
      }
      expect(controlKeys, [
        ...controlLetters.split(''),
        ...'1234567'.split(''),
        'F5',
      ]);
      expect(reviewerShortcutName(LogicalKeyboardKey.numpad0), isNull);
      expect(reviewerShortcutName(LogicalKeyboardKey.escape), isNull);
      expect(
        () => reviewerShortcutLabels['SPACE'] = 'wrong',
        throwsUnsupportedError,
      );
      expect(() => shortcutBinding('NUMPAD_0'), throwsArgumentError);
      expect(
        reviewShortcuts({
          'review.NUMPAD_1': 'ANSWER_EASY',
          'review.1': 'ANSWER_AGAIN',
          'review.NUMPAD_0': 'ANSWER_GOOD',
          'board.SPACE': 'HIDE',
          'preview.ENTER': 'flip',
        }, AppLocalizationsEn()),
        {
          '1': ViewerCommand.ANSWER_AGAIN,
          'NUMPAD_1': ViewerCommand.ANSWER_EASY,
        },
      );
    },
  );

  testWidgets(
    'reviewer captures distinct extended keys, persists and restores overrides',
    (tester) async {
      final previous = SharedPreferencesAsyncPlatform.instance;
      final imported = const ReviewerBindingCodec().encode([
        ReviewerBindingValue.forKeyCode(145),
        ReviewerBindingValue.forKeyCode(10),
      ]);
      final platform = _MemoryPreferences({
        controlsKey: <String>[
          'review.1=ANSWER_AGAIN',
          'board.E=TOGGLE_ERASER',
          'preview.A=flip',
        ],
        'binding_ANSWER_GOOD': imported,
      });
      SharedPreferencesAsyncPlatform.instance = platform;
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      final strings = AppLocalizationsEn();
      Future<void> settings() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          _app(ReviewerControls(store: SharedPreferencesAsync())),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(strings.preferencesReviewer).first);
        await tester.pumpAndSettle();
      }

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        final visible = finder.hitTestable();
        expect(visible, findsOneWidget);
        await tester.tap(visible);
        await tester.pumpAndSettle();
      }

      Future<void> choose(
        LogicalKeyboardKey key,
        ViewerCommand action, {
        bool confirm = true,
      }) async {
        final capture = find.byKey(const ValueKey('review.capture'));
        expect(tester.widget<ListTile>(capture).onTap, isNotNull);
        final attemptsBefore = platform.controlWriteAttempts;
        await tap(capture);
        final dialog = find.byType(AlertDialog);
        expect(dialog, findsOneWidget);
        expect(
          Focus.of(tester.element(dialog), createDependency: false).hasFocus,
          isTrue,
        );
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(find.byType(SimpleDialog), findsOneWidget);
        await tap(
          find.descendant(
            of: find.byType(SimpleDialog),
            matching: find.text(controlLabels(strings)[action]!),
          ),
        );
        await tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(confirm ? strings.controlsApply : 'Cancel'),
          ),
        );
        expect(find.byType(AlertDialog), findsNothing);
        expect(
          platform.controlWriteAttempts,
          attemptsBefore + (confirm ? 1 : 0),
        );
        expect(tester.widget<ListTile>(capture).onTap, isNotNull);
        if (confirm && !platform.failWrites) {
          expect(
            await SharedPreferencesAsync().getStringList(controlsKey),
            contains('review.${reviewerShortcutName(key)}=${action.name}'),
          );
        }
      }

      await settings();
      final initial = await SharedPreferencesAsync().getStringList(controlsKey);
      final initialRevision = controlsRevision.value;
      final capture = find.byKey(const ValueKey('review.capture'));
      await tap(capture);
      for (final modifier in [
        LogicalKeyboardKey.controlLeft,
        LogicalKeyboardKey.shiftLeft,
        LogicalKeyboardKey.altLeft,
        LogicalKeyboardKey.metaLeft,
      ]) {
        await tester.sendKeyDownEvent(modifier);
        try {
          for (final key in [
            LogicalKeyboardKey.space,
            LogicalKeyboardKey.enter,
            LogicalKeyboardKey.numpad1,
          ]) {
            await tester.sendKeyEvent(key);
            await tester.pumpAndSettle();
            expect(find.byType(AlertDialog), findsOneWidget);
            expect(find.byType(SimpleDialog), findsNothing);
            expect(
              await SharedPreferencesAsync().getStringList(controlsKey),
              initial,
            );
            expect(controlsRevision.value, initialRevision);
          }
        } finally {
          await tester.sendKeyUpEvent(modifier);
        }
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      await tap(capture);
      await tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel'),
        ),
      );
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        await SharedPreferencesAsync().getStringList(controlsKey),
        initial,
      );
      await choose(LogicalKeyboardKey.space, ViewerCommand.SHOW_ANSWER);
      await choose(LogicalKeyboardKey.enter, ViewerCommand.ANSWER_HARD);
      await choose(LogicalKeyboardKey.numpadEnter, ViewerCommand.ANSWER_GOOD);
      await choose(LogicalKeyboardKey.numpad1, ViewerCommand.ANSWER_EASY);
      final persisted = <String>[
        'review.1=ANSWER_AGAIN',
        'board.E=TOGGLE_ERASER',
        'preview.A=flip',
        'review.SPACE=SHOW_ANSWER',
        'review.ENTER=ANSWER_HARD',
        'review.NUMPAD_ENTER=ANSWER_GOOD',
        'review.NUMPAD_1=ANSWER_EASY',
      ];
      expect(
        await SharedPreferencesAsync().getStringList(controlsKey),
        persisted,
      );
      await choose(
        LogicalKeyboardKey.numpad1,
        ViewerCommand.ANSWER_HARD,
        confirm: false,
      );
      expect(
        await SharedPreferencesAsync().getStringList(controlsKey),
        persisted,
      );
      platform.failWrites = true;
      final revision = controlsRevision.value;
      await choose(LogicalKeyboardKey.numpad1, ViewerCommand.ANSWER_HARD);
      expect(
        await SharedPreferencesAsync().getStringList(controlsKey),
        persisted,
      );
      expect(controlsRevision.value, revision);
      final num1 = find.byKey(const ValueKey('review.NUMPAD_1'));
      expect(
        tester.widget<ListTile>(num1).subtitle,
        isA<Text>().having(
          (text) => text.data,
          'saved label',
          strings.reviewerEasy,
        ),
      );
      platform.failWrites = false;
      await choose(LogicalKeyboardKey.numpad1, ViewerCommand.ANSWER_HARD);
      final retried = [
        ...persisted.take(persisted.length - 1),
        'review.NUMPAD_1=ANSWER_HARD',
      ];
      expect(
        await SharedPreferencesAsync().getStringList(controlsKey),
        retried,
      );
      expect(controlsRevision.value, revision + 1);
      await settings();
      expect(
        tester.widget<ListTile>(num1).subtitle,
        isA<Text>().having(
          (text) => text.data,
          'retried label',
          strings.reviewerHard,
        ),
      );
      final retriedScheduler = _FakeReviewScheduler([
        _state(40, queue: ReviewQueueKind.newCards),
      ]);
      final retriedController = ReviewSessionControllerAdapter(
        retriedScheduler,
      );
      await tester.pumpWidget(
        _app(ReviewerScreen(controller: retriedController)),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(retriedController.phase, ReviewSessionPhase.answer);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad1);
      await tester.pumpAndSettle();
      expect(retriedScheduler.answers, [(Int64(40), ReviewRating.hard)]);
      await settings();
      await choose(LogicalKeyboardKey.numpad1, ViewerCommand.ANSWER_EASY);
      expect(
        await SharedPreferencesAsync().getStringList(controlsKey),
        persisted,
      );
      expect(controlsRevision.value, revision + 2);
      // Reviewer constructs its own preferences and receives the actual saved names.
      final scheduler = _FakeReviewScheduler([
        for (var i = 41; i <= 44; i++)
          _state(i, queue: ReviewQueueKind.newCards),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      // A conflicting imported key remains byte-for-byte saved; the exact
      // reviewer override applies only to Num1, not top-row 1 or digit 3.
      expect(platform.values['binding_ANSWER_GOOD'], imported);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();
      for (final (key, rating) in [
        (LogicalKeyboardKey.numpad1, ReviewRating.easy),
        (LogicalKeyboardKey.digit1, ReviewRating.again),
        (LogicalKeyboardKey.enter, ReviewRating.hard),
        (LogicalKeyboardKey.numpadEnter, ReviewRating.good),
      ]) {
        expect(controller.phase, ReviewSessionPhase.question);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(controller.phase, ReviewSessionPhase.answer);
        if (scheduler.answers.isEmpty) {
          for (final modifier in [
            LogicalKeyboardKey.controlLeft,
            LogicalKeyboardKey.shiftLeft,
            LogicalKeyboardKey.altLeft,
            LogicalKeyboardKey.metaLeft,
          ]) {
            await tester.sendKeyDownEvent(modifier);
            try {
              await tester.sendKeyEvent(LogicalKeyboardKey.numpad1);
              await tester.pumpAndSettle();
              expect(controller.phase, ReviewSessionPhase.answer);
              expect(scheduler.answers, isEmpty);
            } finally {
              await tester.sendKeyUpEvent(modifier);
            }
          }
          // The imported/default Ctrl+Num1 flag must not be consumed by the
          // unmodified custom Num1 rating. No arbitrary remapping of modifiers.
          expect(scheduler.toggledFlags, [(Int64(41), PreviewerFlag.red)]);
          await tester.sendKeyEvent(LogicalKeyboardKey.numpad0);
          await tester.pumpAndSettle();
          expect(scheduler.answers, isEmpty);
        }
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        expect(scheduler.answers.last.$2, rating);
      }
      expect(scheduler.answers, [
        (Int64(41), ReviewRating.easy),
        (Int64(42), ReviewRating.again),
        (Int64(43), ReviewRating.hard),
        (Int64(44), ReviewRating.good),
      ]);
      await settings();
      await tap(find.byKey(const ValueKey('review.ENTER')));
      await tap(
        find.descendant(
          of: find.byType(SimpleDialog),
          matching: find.text(strings.controlsOriginal),
        ),
      );
      expect(
        await SharedPreferencesAsync().getStringList(controlsKey),
        persisted.where((entry) => !entry.startsWith('review.ENTER=')).toList(),
      );
      // The ListView lazily disposes the header after visiting the distant
      // Enter row. Scroll back through the actual list before Reset.
      final reset = find.widgetWithText(TextButton, strings.controlsReset);
      final controlsList = find.descendant(
        of: find.byType(ReviewerControls),
        matching: find.byType(Scrollable),
      );
      expect(controlsList, findsOneWidget);
      await tester.scrollUntilVisible(reset, -300, scrollable: controlsList);
      await tester.pumpAndSettle();
      expect(tester.widget<TextButton>(reset).onPressed, isNotNull);
      final beforeResetWrites = platform.controlWriteAttempts;
      final beforeResetRevision = controlsRevision.value;
      await tap(reset);
      expect(platform.controlWriteAttempts, beforeResetWrites + 1);
      expect(controlsRevision.value, beforeResetRevision + 1);
      expect(
        await SharedPreferencesAsync().getStringList(controlsKey),
        isEmpty,
      );
      expect(platform.values['binding_ANSWER_GOOD'], imported);
    },
  );

  testWidgets(
    'review shortcut dialogs cannot apply stale revision or replaced store',
    (tester) async {
      final originalPlatform = SharedPreferencesAsyncPlatform.instance;
      final a = _MemoryPreferences({
        controlsKey: <String>[
          'review.SPACE=SHOW_ANSWER',
          'board.E=TOGGLE_ERASER',
        ],
      });
      final b = _MemoryPreferences({
        controlsKey: <String>['review.SPACE=ANSWER_HARD', 'preview.A=flip'],
      });
      SharedPreferencesAsyncPlatform.instance = a;
      final first = SharedPreferencesAsync();
      SharedPreferencesAsyncPlatform.instance = b;
      final second = SharedPreferencesAsync();
      SharedPreferencesAsyncPlatform.instance = a;
      addTearDown(
        () => SharedPreferencesAsyncPlatform.instance = originalPlatform,
      );
      final strings = AppLocalizationsEn();
      Future<void> mount(SharedPreferencesAsync store) async {
        await tester.pumpWidget(_app(ReviewerControls(store: store)));
        await tester.pumpAndSettle();
      }

      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      Future<void> choose() async {
        await tap(find.byKey(const ValueKey('review.capture')));
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        await tap(
          find.descendant(
            of: find.byType(SimpleDialog),
            matching: find.text(strings.reviewerEasy),
          ),
        );
        expect(find.byType(AlertDialog), findsOneWidget);
      }

      await mount(first);
      await tap(find.text(strings.preferencesReviewer).first);
      await choose();
      final newer = <String>[
        'review.SPACE=ANSWER_GOOD',
        'board.E=TOGGLE_ERASER',
        'review.NUMPAD_2=ANSWER_AGAIN',
      ];
      // A separate committed settings writer has updated the same real store.
      await first.setStringList(controlsKey, newer);
      controlsRevision.value++;
      final revision = controlsRevision.value;
      await tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(strings.controlsApply),
        ),
      );
      expect(await first.getStringList(controlsKey), newer);
      expect(controlsRevision.value, revision);
      final space = find.byKey(const ValueKey('review.SPACE'));
      expect(
        tester.widget<ListTile>(space).subtitle,
        isA<Text>().having(
          (text) => text.data,
          'newer label',
          strings.reviewerGood,
        ),
      );
      await choose();
      final oldState = tester.state(
        find.byType(ReviewerControls, skipOffstage: false),
      );
      await mount(second);
      expect(
        tester.state(find.byType(ReviewerControls, skipOffstage: false)),
        same(oldState),
      );
      expect(find.byType(AlertDialog), findsOneWidget);
      await tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(strings.controlsApply),
        ),
      );
      expect(await first.getStringList(controlsKey), newer);
      expect(await second.getStringList(controlsKey), [
        'review.SPACE=ANSWER_HARD',
        'preview.A=flip',
      ]);
      expect(controlsRevision.value, revision);
      expect(
        tester.widget<ListTile>(space).subtitle,
        isA<Text>().having(
          (text) => text.data,
          'new store label',
          strings.reviewerHard,
        ),
      );
    },
  );

  for (final (failFirst, postCommitError, readbackError) in [
    (false, false, false),
    (true, false, false),
    (false, true, false),
    (true, false, true),
  ]) {
    testWidgets(
      'reopened Controls cannot replay stale queued Save (pre=$failFirst, post=$postCommitError, read=$readbackError)',
      (tester) async {
        final previous = SharedPreferencesAsyncPlatform.instance;
        final original = <String>[
          'board.E=TOGGLE_ERASER',
          'preview.A=flip',
          'review.SPACE=SHOW_ANSWER',
        ];
        final imported = const ReviewerBindingCodec().encode([
          ReviewerBindingValue.forKeyCode(10),
        ]);
        final platform = _MemoryPreferences({
          controlsKey: original,
          'binding_ANSWER_GOOD': imported,
        });
        SharedPreferencesAsyncPlatform.instance = platform;
        addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
        final firstGate = Completer<void>();
        final secondGate = Completer<void>();
        final strings = AppLocalizationsEn();

        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.pumpAndSettle();
          final visible = finder.hitTestable();
          expect(visible, findsOneWidget);
          await tester.tap(visible);
          await tester.pumpAndSettle();
        }

        final capture = find.byKey(const ValueKey('review.capture'));
        final space = find.byKey(const ValueKey('review.SPACE'));
        Future<SharedPreferencesAsync> open() async {
          await tap(find.text('Open controls'));
          await tap(find.text(strings.preferencesReviewer).first);
          return tester
              .widget<ReviewerControls>(find.byType(ReviewerControls))
              .store;
        }

        void label(String expected) {
          expect(
            tester.widget<ListTile>(space).subtitle,
            isA<Text>().having((text) => text.data, 'saved label', expected),
          );
        }

        Future<void> choose(ViewerCommand command) async {
          expect(tester.widget<ListTile>(capture).onTap, isNotNull);
          await tap(capture);
          final dialog = find.byType(AlertDialog);
          expect(dialog, findsOneWidget);
          expect(
            Focus.of(tester.element(dialog), createDependency: false).hasFocus,
            isTrue,
          );
          await tester.sendKeyEvent(LogicalKeyboardKey.space);
          await tester.pumpAndSettle();
          expect(find.byType(SimpleDialog), findsOneWidget);
          await tap(
            find.descendant(
              of: find.byType(SimpleDialog),
              matching: find.text(controlLabels(strings)[command]!),
            ),
          );
          await tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.text(strings.controlsApply),
            ),
          );
          expect(find.byType(AlertDialog), findsNothing);
        }

        final revision = controlsRevision.value;
        try {
          await tester.pumpWidget(
            _app(
              Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () {
                      unawaited(
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ReviewerControls(
                              store: SharedPreferencesAsync(),
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('Open controls'),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final first = await open();
          label(strings.reviewerShowAnswer);
          platform.failWrites = failFirst;
          platform.controlCommitThenThrow = postCommitError;
          platform.failControlReadOnWriteError = readbackError;
          platform.controlWriteGate = firstGate.future;
          await choose(ViewerCommand.ANSWER_HARD);
          expect(platform.controlWriteAttempts, 1);
          expect(controlsRevision.value, revision);
          expect(await first.getStringList(controlsKey), original);
          expect(tester.widget<ListTile>(capture).onTap, isNull);

          // The real AppBar back is available during the first platform write.
          await tap(find.byType(BackButton));
          expect(find.byType(ReviewerControls), findsNothing);
          final second = await open();
          expect(second, isNot(same(first)));
          label(strings.reviewerShowAnswer);
          platform.failWrites = false;
          platform.controlCommitThenThrow = false;
          platform.failControlReadOnWriteError = false;
          platform.controlWriteGate = failFirst && !readbackError
              ? secondGate.future
              : null;
          await choose(ViewerCommand.ANSWER_EASY);
          expect(platform.controlWriteAttempts, 1);
          expect(await second.getStringList(controlsKey), original);
          expect(controlsRevision.value, revision);
          expect(tester.widget<ListTile>(capture).onTap, isNull);

          firstGate.complete();
          await tester.pumpAndSettle();
          final hard = <String>[
            ...original.take(2),
            'review.SPACE=ANSWER_HARD',
          ];
          final easy = <String>[
            ...original.take(2),
            'review.SPACE=ANSWER_EASY',
          ];
          expect(platform.controlPostCommitFailures, postCommitError ? 1 : 0);
          expect(platform.controlReadErrors, readbackError ? 1 : 0);
          if (failFirst && !readbackError) {
            // Known unchanged predecessor did not increment the revision or mutate bytes;
            // the admitted second writer can proceed on the unchanged snapshot.
            expect(platform.controlWriteAttempts, 2);
            expect(await second.getStringList(controlsKey), original);
            expect(controlsRevision.value, revision);
            platform.controlWriteGate = null;
            secondGate.complete();
            await tester.pumpAndSettle();
            expect(await second.getStringList(controlsKey), easy);
            expect(controlsRevision.value, revision + 1);
          } else {
            // Success, a persisted write whose response failed, or unknown
            // readback invalidates the queued old snapshot before platform I/O.
            expect(platform.controlWriteAttempts, 1);
            expect(
              await second.getStringList(controlsKey),
              failFirst ? original : hard,
            );
            expect(controlsRevision.value, revision + 1);
            label(
              failFirst ? strings.reviewerShowAnswer : strings.reviewerHard,
            );
            expect(tester.widget<ListTile>(capture).onTap, isNotNull);
            await choose(ViewerCommand.ANSWER_EASY);
            expect(platform.controlWriteAttempts, 2);
            expect(await second.getStringList(controlsKey), easy);
            expect(controlsRevision.value, revision + 2);
          }
          label(strings.reviewerEasy);
          expect(await first.getStringList(controlsKey), easy);
          expect(platform.values['binding_ANSWER_GOOD'], imported);
          await tap(find.byType(BackButton));
          final reopened = await open();
          expect(await reopened.getStringList(controlsKey), easy);
          label(strings.reviewerEasy);
        } finally {
          platform.controlWriteGate = null;
          platform.failWrites = false;
          platform.controlCommitThenThrow = false;
          platform.failControlReadOnWriteError = false;
          if (!firstGate.isCompleted) firstGate.complete();
          if (!secondGate.isCompleted) secondGate.complete();
          await tester.pumpAndSettle();
        }
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }

  testWidgets(
    'extended reviewer shortcut respects held whiteboard and editable focus',
    (tester) async {
      _setAsyncPreferences({
        controlsKey: <String>[
          'review.SPACE=SHOW_ANSWER',
          'review.NUMPAD_1=ANSWER_EASY',
        ],
      });
      final held = Completer<bool?>();
      final scheduler = _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
        ),
        _state(42, queue: ReviewQueueKind.newCards),
      ]);
      final controller = _TypedAnswerTestController(scheduler);
      await tester.pumpWidget(
        _app(
          ReviewerScreen(
            controller: controller,
            profileId: 'shortcut-fixture',
            selectedStudyDeckId: Int64.ONE,
            whiteboardPreferences: ReviewerWhiteboardPreferences(
              read: (_) => held.future,
              write: (_, _) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.question);
      expect(scheduler.answers, isEmpty);
      held.complete(false);
      await tester.pumpAndSettle();
      final field = find.byType(TextFormField);
      await tester.tap(field);
      await tester.pumpAndSettle();
      final editable = tester.widget<EditableText>(
        find.descendant(of: field, matching: find.byType(EditableText)),
      );
      expect(editable.focusNode.hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad1);
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.question);
      expect(scheduler.answers, isEmpty);
      await tester.tap(find.text('Show answer'));
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.answer);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.numpad1);
      await tester.pumpAndSettle();
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.numpad1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.numpad1);
      await tester.pumpAndSettle();
      expect(scheduler.answers, [(Int64(41), ReviewRating.easy)]);
      expect(controller.phase, ReviewSessionPhase.question);
      final replacementScheduler = _FakeReviewScheduler([
        _state(99, queue: ReviewQueueKind.newCards),
      ]);
      final replacement = ReviewSessionControllerAdapter(replacementScheduler);
      final oldState = tester.state(find.byType(ReviewerScreen));
      // A same-mounted replacement must not receive a stale key dispatch.
      await tester.pumpWidget(
        _app(
          ReviewerScreen(
            controller: replacement,
            profileId: 'different-owner',
            selectedStudyDeckId: Int64.ONE,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.state(find.byType(ReviewerScreen)), same(oldState));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpad1);
      await tester.pumpAndSettle();
      expect(scheduler.answers, [(Int64(41), ReviewRating.easy)]);
      expect(replacementScheduler.answers, isEmpty);
    },
  );

  testWidgets(
    'whiteboard consumes gestures, survives reveal and resets on repeated id',
    (tester) async {
      _setAsyncPreferences({
        controlsKey: <String>[
          'review.P=CHANGE_WHITEBOARD_PEN_COLOR',
          'board.H=HIDE',
          'board.T=TOGGLE_TOOLBAR',
          'board.S=TOGGLE_STYLUS',
          'board.Z=UNDO',
          'board.Y=REDO',
          'board.X=CLEAR',
          'board.E=TOGGLE_ERASER',
          'pin.TOGGLE_ERASER=true',
          'review.G=ANSWER_GOOD',
          'review.W=TOGGLE_WHITEBOARD',
          'review.E=TOGGLE_ERASER',
          'review.C=CLEAR_WHITEBOARD',
        ],
        'binding_SHOW_ANSWER': const ReviewerBindingCodec().encode([
          ReviewerBindingValue.forKeyCode(10),
        ]),
      });
      final scheduler = _FakeReviewScheduler([
        _state(41, queue: ReviewQueueKind.newCards),
        _state(41, queue: ReviewQueueKind.newCards),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();
      Future<void> press(String tooltip) async {
        await tester.tap(find.byTooltip(tooltip));
        await tester.pumpAndSettle();
      }

      bool enabled(String tooltip) =>
          tester
              .widget<IconButton>(
                find.byWidgetPredicate(
                  (w) => w is IconButton && w.tooltip == tooltip,
                ),
              )
              .onPressed !=
          null;
      Future<void> checkToolbar(bool enabled) async {
        await press('Quick actions');
        final item = find.ancestor(
          of: find.text('Eraser'),
          matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
        );
        expect(tester.widget<PopupMenuItem>(item).enabled, enabled);
        await tester.tapAt(const Offset(1, 1));
        await tester.pumpAndSettle();
      }

      await checkToolbar(false);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyW);
      await tester.pumpAndSettle();
      await checkToolbar(true);
      final board = find.byType(ReviewerWhiteboard);
      final center = tester.getCenter(board);
      await press('Stroke width');
      await tester.tap(find.text('6 px'));
      await tester.pumpAndSettle();
      await press('Toolbar position');
      await tester.tap(find.text('Left'));
      await tester.pumpAndSettle();
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      final state = tester.state<ReviewerBoardState>(board);
      expect(state.history.paths.single.strokeWidth, 6);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.pumpAndSettle();
      expect(state.history.paths, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyY);
      await tester.pumpAndSettle();
      expect(state.history.paths, hasLength(1));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await tester.pumpAndSettle();
      expect(state.history.paths, isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.pumpAndSettle();
      await press('Toolbar position');
      await tester.tap(find.text('Bottom'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyE);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<IconButton>(
              find.byWidgetPredicate(
                (w) => w is IconButton && w.tooltip == 'Eraser',
              ),
            )
            .isSelected,
        isTrue,
      );
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      await press('Eraser');
      await tester.tapAt(center + const Offset(80, 0));
      await tester.pumpAndSettle();
      await press('Undo stroke');
      await press('Eraser');
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(enabled('Redo stroke'), isTrue);
      await press('Undo stroke');
      await press('Undo stroke');
      await press('Eraser');
      final gesture = await tester.startGesture(center);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(enabled('Undo stroke'), isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Stylus only'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyP);
      await tester.pumpAndSettle();
      expect(find.text('Blue'), findsOneWidget);
      await tester.tap(find.text('Blue'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.pumpAndSettle();
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(enabled('Undo stroke'), isFalse);
      final pen = await tester.startGesture(
        center,
        kind: PointerDeviceKind.stylus,
      );
      await pen.moveBy(const Offset(120, 0));
      await pen.up();
      await tester.pumpAndSettle();
      expect(enabled('Undo stroke'), isTrue);
      await press('Undo stroke');
      expect(enabled('Undo stroke'), isFalse);
      await press('Stylus only');
      await press('Eraser');
      await tester.tapAt(center);
      await tester.pumpAndSettle();
      expect(enabled('Undo stroke'), isFalse);
      expect(enabled('Redo stroke'), isTrue);
      await press('Redo stroke');
      final erase = await tester.startGesture(center + const Offset(60, -48));
      await erase.moveBy(const Offset(0, 96));
      await erase.up();
      await tester.pumpAndSettle();
      await press('Undo stroke');
      expect(enabled('Undo stroke'), isTrue);
      await tester.tapAt(center - const Offset(70, 0));
      await tester.pumpAndSettle();
      expect(enabled('Redo stroke'), isTrue);
      await press('Clear whiteboard');
      expect(enabled('Clear whiteboard'), isFalse);
      await press('Undo stroke');
      await tester.sendKeyEvent(LogicalKeyboardKey.keyH);
      await tester.pumpAndSettle();
      expect(find.text('Question 41'), findsOneWidget);
      await press('Whiteboard');
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pumpAndSettle();
      expect(enabled('Clear whiteboard'), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.answer);
      final good = find.byKey(const ValueKey("review-rating-good"));
      expect(tester.widget<FilledButton>(good).onPressed, isNull);
      await press("Hide whiteboard");
      await tester.tap(find.byKey(const ValueKey('review-rating-good')));
      await tester.pumpAndSettle();
      expect(find.text('Question 41'), findsOneWidget);
      await press("Whiteboard");
      expect(enabled('Undo stroke'), isFalse);
    },
  );

  test(
    'Core-owned Reviewer uses its scheduler without a SQLite adapter',
    () async {
      final runtime = CollectionRuntime(
        locationForProfile: (_) async => 'core-owned.anki2',
        coreOwnsCollection: true,
        createCoreBackend: (_) async => _ReviewerTestCoreBackend(),
        openCoreCollectionForProfile: (_, _, _) async {},
      );
      await runtime.openCore(ProfileId.defaultId);
      expect(runtime.storage, isNull);
      expect(runtime.isInitialized, isTrue);

      final controller = CollectionReviewerSessionController(
        runtime,
        Int64.ONE,
      );
      addTearDown(() async {
        controller.dispose();
        await runtime.close();
      });
      await controller.start();

      expect(controller.error, isNull);
      expect(controller.phase, ReviewSessionPhase.finished);
    },
  );

  test('records positive elapsed card time in milliseconds', () async {
    final timer = ReviewerAnswerTimer()
      ..configureForCard(showTimer: true, limitMilliseconds: 60000);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(timer.elapsedMilliseconds, greaterThan(0));
    timer.stop();
  });

  test(
    'Reviewer mark and flag actions use the current card identity',
    () async {
      final scheduler = _FakeReviewScheduler([
        _state(41, queue: ReviewQueueKind.review),
        _state(42, queue: ReviewQueueKind.review),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      await controller.start();

      await controller.toggleMark();
      await controller.setFlag(PreviewerFlag.green);
      await controller.toggleFlag(PreviewerFlag.blue);

      expect(scheduler.markedCards, [Int64(41)]);
      expect(scheduler.setFlags, [(Int64(41), PreviewerFlag.green)]);
      expect(scheduler.toggledFlags, [(Int64(41), PreviewerFlag.blue)]);
      expect(controller.current?.schedulingSnapshot, Int64(41));
      expect(controller.phase, ReviewSessionPhase.question);
      expect(
        reviewerFlagRequestMatchesPending(
          requestedFlag: PreviewerFlag.red,
          toggle: true,
          pendingRequestedFlag: PreviewerFlag.red,
          pendingToggle: true,
        ),
        isTrue,
      );
      expect(
        reviewerFlagRequestMatchesPending(
          requestedFlag: PreviewerFlag.red,
          toggle: true,
          pendingRequestedFlag: PreviewerFlag.red,
          pendingToggle: false,
        ),
        isFalse,
      );
      controller.dispose();
    },
  );

  test(
    'Reviewer suspend acts on the current card and advances only on success',
    () async {
      final scheduler = _FakeReviewScheduler([
        _state(51, queue: ReviewQueueKind.review),
        _state(52, queue: ReviewQueueKind.review),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      await controller.start();

      await controller.suspendCard();

      expect(scheduler.suspendedCards, [Int64(51)]);
      expect(controller.current?.schedulingSnapshot, Int64(52));
      expect(controller.previousAnsweredCardId, isNull);
      expect(controller.error, isNull);
      expect(
        reviewerQueueResumeIndexAfterRemoval(
          rebuiltCardIds: [Int64(53)],
          successorCardIds: [Int64(53), Int64(54)],
          fallbackIndex: 1,
        ),
        0,
        reason: 'queue reconciliation must find the old successor after earlier cards disappear',
      );
      expect(
        reviewerSuspensionRequestMatchesPending(
          requestedCardIds: [Int64(51)],
          pendingCardIds: [Int64(51)],
        ),
        isTrue,
      );
      expect(
        reviewerSuspensionRequestMatchesPending(
          requestedCardIds: [Int64(51), Int64(52)],
          pendingCardIds: [Int64(51)],
        ),
        isFalse,
        reason: 'a note suspension must still apply to sibling cards',
      );
      expect(
        reviewerSuspensionQueueNeedsRefresh(
          operationChanged: false,
          pendingWriteFlushed: true,
        ),
        isTrue,
        reason: 'a flushed sole-card or already-suspended note still removes the current card from the queue',
      );
      expect(
        reviewerSuspensionQueueNeedsRefresh(
          operationChanged: false,
          pendingWriteFlushed: false,
        ),
        isFalse,
      );
      controller.dispose();
    },
  );

  test(
    'Reviewer undo and redo run against the active card before advancing',
    () async {
      final scheduler = _FakeReviewScheduler([
        _state(56, queue: ReviewQueueKind.review),
        _state(57, queue: ReviewQueueKind.review),
        _state(58, queue: ReviewQueueKind.review),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      await controller.start();

      await controller.undo();
      await controller.redo();

      expect(scheduler.undoneAtCards, [Int64(56)]);
      expect(scheduler.redoneAtCards, [Int64(57)]);
      expect(controller.current?.schedulingSnapshot, Int64(58));
      expect(
        reviewerQueueResumeIndexAfterHistoryChange(
          queuedCardIds: [Int64(55), Int64(57), Int64(58), Int64(59)],
          presentedCardIds: {Int64(57)},
          currentCardId: Int64(57),
          fallbackIndex: 1,
        ),
        0,
        reason: 'undo must make a newly restored earlier card reachable',
      );
      expect(
        reviewerQueueResumeIndexAfterHistoryChange(
          queuedCardIds: [Int64(57), Int64(58), Int64(59)],
          presentedCardIds: {Int64(57), Int64(58)},
          currentCardId: Int64(58),
          fallbackIndex: 1,
        ),
        2,
        reason:
            'already presented cards must stay skipped after reconciliation',
      );
      controller.dispose();
    },
  );

  test('failed Reviewer state mutation keeps current card retryable', () async {
    final scheduler = _FakeReviewScheduler([
      _state(61, queue: ReviewQueueKind.review),
      _state(62, queue: ReviewQueueKind.review),
    ])..failNextFlagWrite = true;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await controller.start();

    await controller.setFlag(PreviewerFlag.red);

    expect(controller.current?.schedulingSnapshot, Int64(61));
    expect(controller.phase, ReviewSessionPhase.question);
    expect(controller.error, isA<StateError>());
    expect(controller.isBusy, isFalse);
    await controller.setFlag(PreviewerFlag.red);
    expect(scheduler.setFlags, [(Int64(61), PreviewerFlag.red)]);
    expect(controller.current?.schedulingSnapshot, Int64(61));
    controller.dispose();
  });

  test('successful Reviewer writes reconcile committed retry markers', () async {
    final directory = await io.Directory.systemTemp.createTemp(
      'anki-reviewer-write-retry-',
    );
    var failNextFlush = false;
    late sqlite.Database database;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => '${directory.path}/collection.anki2',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (location) => database = sqlite.sqlite3.open(location),
        flush: () {
          if (failNextFlush) {
            failNextFlush = false;
            throw StateError('flush failed');
          }
        },
      ),
    );
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
    final storage = runtime.storage!;
    final notetypes = await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    );
    final basic = notetypes.firstWhere((value) => value.name == 'Basic');
    final note = backend.Note.newNote(basic, randomU64: () => BigInt.one)
      ..setField(0, 'Question')
      ..setField(1, 'Answer');
    note.prepareForUpdate(basic, normalizeText: false);
    await storage.addNote(note);
    final cardId = await storage.addCard(
      backend.Card.newCard(
        noteId: note.id,
        templateIdx: 0,
        deckId: Int64.ONE,
        due: 0,
      ),
    );
    final siblingCardId = await storage.addCard(
      backend.Card.newCard(
        noteId: note.id,
        templateIdx: 0,
        deckId: Int64.ONE,
        due: 1,
      ),
    );
    final otherNote =
        backend.Note.newNote(basic, randomU64: () => BigInt.from(2))
          ..setField(0, 'Other question')
          ..setField(1, 'Other answer');
    otherNote.prepareForUpdate(basic, normalizeText: false);
    await storage.addNote(otherNote);
    final successorCardId = await storage.addCard(
      backend.Card.newCard(
        noteId: otherNote.id,
        templateIdx: 0,
        deckId: Int64.ONE,
        due: 2,
      ),
    );
    final typed = (await storage.getNotetypesByIds([basic.id])).single;
    typed.templates.first.config
      ..qFormat = '{{Front}} {{type:Back}}'
      ..aFormat = '{{FrontSide}}<hr>{{Back}}';
    await storage.updateNotetypeTemplateFormats(expected: basic, edited: typed);
    final controller = CollectionReviewerSessionController(runtime, Int64.ONE);
    addTearDown(() async {
      controller.dispose();
      await runtime.close();
      await directory.delete(recursive: true);
    });
    await controller.start();
    expect(controller.current?.schedulingSnapshot, cardId);

    var attempts = 0;
    await controller.editCurrent(
      (_) async => true,
      flushEdit: () async {
        if (++attempts <= 2) throw StateError('pending flush');
      },
    );
    for (var failure = 0; failure < 2; failure++) {
      expect(controller.phase, ReviewSessionPhase.loading);
      expect(controller.current, isNull);
      await controller.retry();
    }
    expect(controller.error, isNull);
    expect(controller.current?.schedulingSnapshot, cardId);
    final questionCard = controller.current?.card;
    expect(questionCard?.questionHtml, contains('[[type:Back]]'));
    await expectLater(
      controller.compareTypedAnswer(question: '[[type:Missing]]', provided: ''),
      throwsStateError,
    );
    expect(
      await controller.compareTypedAnswer(
        question: questionCard!.questionHtml,
        provided: 'Answer',
      ),
      contains('class=typeGood>Answer</span>'),
    );
    database.execute('UPDATE cards SET ord=1 WHERE id=?', [cardId.toInt()]);
    database.execute('UPDATE notes SET flds=? WHERE id=?', [
      'Question\x1f{{c1::first}} {{c2::second}}', note.id.toInt(),
    ]);
    expect(
      await controller.compareTypedAnswer(
        question: '[[type:cloze:Back]]', provided: 'second',
      ),
      contains('class=typeGood>second</span>'),
    );
    database.execute('UPDATE cards SET ord=0 WHERE id=?', [cardId.toInt()]);
    database.execute('UPDATE notes SET flds=? WHERE id=?', [
      'Question\x1fAnswer', note.id.toInt(),
    ]);
    var refreshed = 0;
    await controller.editCurrent(
      (_) async => true,
      refreshInput: () async {
        refreshed++;
      },
    );
    expect(refreshed, 1);
    expect(controller.phase, ReviewSessionPhase.question);
    final beforeCancel = controller.current?.card;
    await controller.editCurrent((_) async => false);
    expect(controller.current?.card, same(beforeCancel));
    await controller.showAnswer();
    await Future<void>.delayed(const Duration(milliseconds: 25));
    final elapsed = controller.elapsedReviewMilliseconds;
    expect(elapsed, greaterThan(0));
    final shown = controller.current?.card;
    await controller.editCurrent((_) async => false);
    expect(controller.current?.card, same(shown));
    expect(controller.elapsedReviewMilliseconds, greaterThanOrEqualTo(elapsed));
    await controller.editCurrent(
      (id) async {
        expect(id, cardId);
        final edited = (await storage.getNote(note.id))!;
        edited.setField(1, 'Edited answer');
        edited.prepareForUpdate(basic, normalizeText: false);
        await storage.updateNote(edited);
        database.execute('ALTER TABLE notes RENAME TO unavailable_notes');
        return true;
      },
      refreshInput: () async {
        refreshed++;
      },
    );
    expect(controller.error, isNotNull);
    expect(controller.phase, ReviewSessionPhase.loading);
    database.execute('ALTER TABLE unavailable_notes RENAME TO notes');
    await controller.retry();
    expect(controller.phase, ReviewSessionPhase.answer);
    expect(refreshed, 2);
    expect(controller.error, isNull);
    expect(controller.visibleContent, contains('Edited answer'));
    expect(controller.elapsedReviewMilliseconds, greaterThanOrEqualTo(elapsed));
    expect(controller.current?.schedulingSnapshot, cardId);
    expect(database.select('select * from revlog'), isEmpty);
    // Make the successor fail to render after the burial commits.
    database.execute(
      'CREATE TEMP TRIGGER missing_type AFTER UPDATE ON cards WHEN NEW.id=${cardId.toInt()} BEGIN UPDATE notes SET mid=-99 WHERE id=${otherNote.id.toInt()}; END',
    );
    await controller.buryNote();
    expect(controller.phase, ReviewSessionPhase.loading);
    database.execute('DROP TRIGGER missing_type');
    database.execute(
      'UPDATE notes SET mid=${basic.id.value} WHERE id=${otherNote.id.toInt()}',
    );
    await controller.retry();
    expect(controller.current?.schedulingSnapshot, successorCardId);
    await controller.undo();
    expect(controller.current?.schedulingSnapshot, cardId);
    await controller.buryNote();
    expect(controller.error, isNull);
    expect(controller.current?.schedulingSnapshot, successorCardId);
    expect(
      (await storage.getCard(siblingCardId))!.queue,
      backend.CardQueue.userBuried,
    );
    await controller.undo();
    expect(controller.current?.schedulingSnapshot, cardId);
    expect(
      (await storage.getCard(siblingCardId))!.queue,
      backend.CardQueue.newCard,
    );

    failNextFlush = true;
    await controller.toggleMark();
    expect(controller.error, isA<StateError>());
    expect(
      (await storage.getNote(note.id))!.tags,
      contains('marked'),
      reason: 'the first toggle committed before its flush failed',
    );

    await controller.setFlag(PreviewerFlag.red);
    await controller.undo();
    expect(controller.current?.schedulingSnapshot, cardId);
    expect((await storage.getCard(cardId))!.flags, PreviewerFlag.none.code);
    await controller.redo();
    expect(controller.current?.schedulingSnapshot, cardId);
    expect((await storage.getCard(cardId))!.flags, PreviewerFlag.red.code);
    await controller.toggleMark();

    expect((await storage.getNote(note.id))!.tags, isNot(contains('marked')));
    expect((await storage.getCard(cardId))!.flags, PreviewerFlag.red.code);

    failNextFlush = true;
    await controller.suspendCard();
    expect(controller.error, isA<StateError>());
    expect(controller.current?.schedulingSnapshot, cardId);

    await controller.setFlag(PreviewerFlag.blue);
    database.execute('''
        CREATE TRIGGER fail_sibling_suspend
        BEFORE UPDATE ON cards
        WHEN OLD.id = ${siblingCardId.toInt()}
        BEGIN SELECT RAISE(ABORT, 'sibling suspend failed'); END
      ''');
    await controller.suspendNote();
    expect(controller.error, isNotNull);
    expect(controller.current?.schedulingSnapshot, cardId);
    expect((await storage.getCard(cardId))!.queue, backend.CardQueue.suspended);
    expect(
      (await storage.getCard(siblingCardId))!.queue,
      isNot(backend.CardQueue.suspended),
    );
    database.execute('DROP TRIGGER fail_sibling_suspend');
    await controller.suspendNote();

    expect(
      controller.current?.schedulingSnapshot,
      successorCardId,
      reason: 'a successful flag write must not discard suspension queue reconciliation',
    );
    expect((await storage.getCard(cardId))!.queue, backend.CardQueue.suspended);
    expect(
      (await storage.getCard(siblingCardId))!.queue,
      backend.CardQueue.suspended,
    );
    await controller.buryNote();
    expect(controller.canUndoFinishedRemoval, isTrue);
    await controller.undo();
    expect(controller.error, isNull);
    expect(controller.current?.schedulingSnapshot, successorCardId);
    expect(controller.canUndoFinishedRemoval, isFalse);
    await controller.redo();
    expect(controller.canUndoFinishedRemoval, isTrue);
    await controller.undo();
    expect(controller.current?.schedulingSnapshot, successorCardId);
    expect(controller.canUndoFinishedRemoval, isFalse);
    await controller.showAnswer();
    failNextFlush = true;
    await controller.answerCard(ReviewRating.good);
    expect(controller.error, isA<StateError>());
    expect(
      storage.revlog.getRevlogEntriesForCard(successorCardId),
      hasLength(1),
    );
    expect(controller.ratingPending, isTrue);
    await controller.buryNote();
    expect(controller.current?.schedulingSnapshot, successorCardId);
    expect(controller.ratingPending, isTrue);
    failNextFlush = true;
    await controller.retry();
    expect(controller.error, isA<StateError>());
    await controller.retry();
    expect(controller.error, isNull);
    expect(
      storage.revlog.getRevlogEntriesForCard(successorCardId),
      hasLength(1),
    );
  });

  test('answer timer formats elapsed time and excludes paused intervals', () {
    var now = 0;
    final timer = ReviewerAnswerTimer(timeNow: () => now)
      ..configureForCard(showTimer: true, limitMilliseconds: 65000);

    now = 65000;
    expect(timer.displayElapsedMilliseconds, 65000);
    expect(timer.formattedElapsedTime, '1:05');

    timer.pause();
    now += 60000;
    expect(timer.elapsedMilliseconds, 65000);
    timer.resume();
    now += 2000;
    expect(timer.elapsedMilliseconds, 67000);
    expect(timer.displayElapsedMilliseconds, 65000);
    expect(timer.formattedElapsedTime, '1:05');

    timer.stop();
    now += 10000;
    expect(timer.elapsedMilliseconds, 67000);
  });

  test(
    'answer timer configuration selects the original deck when filtered',
    () {
      var queriedDeckId = Int64.ZERO;
      var queriedConfigId = Int64.ZERO;
      final configuration = reviewerAnswerTimerConfigurationForCard(
        backend.Card(
          id: Int64(4),
          deckId: Int64(20),
          originalDeckId: Int64(10),
        ),
        deckForId: (deckId) {
          queriedDeckId = deckId;
          return backend.Deck(
            id: deckId,
            kind: backend.NormalDeckKind(
              deck_proto.Deck_Normal(configId: Int64(7)),
            ),
          );
        },
        configForId: (configId) {
          queriedConfigId = configId;
          return backend.DeckConfig(
            id: configId,
            inner: config_proto.DeckConfig_Config(
              showTimer: true,
              stopTimerOnAnswer: true,
              capAnswerTimeToSecs: 90,
            ),
          );
        },
      );

      expect(queriedDeckId, Int64(10));
      expect(queriedConfigId, Int64(7));
      expect(configuration.showTimer, isTrue);
      expect(configuration.stopTimerOnAnswer, isTrue);
      expect(configuration.limitMilliseconds, 90000);
    },
  );

  test('auto advance settings use the filtered card home deck config', () {
    var queriedDeckId = Int64.ZERO;
    var queriedConfigId = Int64.ZERO;
    final settings = reviewerAutoAdvanceSettingsForCard(
      backend.Card(id: Int64(4), deckId: Int64(20), originalDeckId: Int64(10)),
      deckForId: (deckId) {
        queriedDeckId = deckId;
        return backend.Deck(
          id: deckId,
          kind: backend.NormalDeckKind(
            deck_proto.Deck_Normal(configId: Int64(7)),
          ),
        );
      },
      configForId: (configId) {
        queriedConfigId = configId;
        return backend.DeckConfig(
          id: configId,
          inner: config_proto.DeckConfig_Config(
            questionAction: config_proto
                .DeckConfig_Config_QuestionAction
                .QUESTION_ACTION_SHOW_ANSWER,
            answerAction: config_proto
                .DeckConfig_Config_AnswerAction
                .ANSWER_ACTION_ANSWER_HARD,
            secondsToShowQuestion: 2.5,
            secondsToShowAnswer: 4,
            waitForAudio: true,
          ),
        );
      },
    );

    expect(queriedDeckId, Int64(10));
    expect(queriedConfigId, Int64(7));
    expect(settings.questionAction, QuestionAction.showAnswer);
    expect(settings.answerAction, AnswerAction.answerHard);
    expect(
      settings.durationToShowQuestionFor,
      const Duration(milliseconds: 2500),
    );
    expect(settings.durationToShowAnswerFor, const Duration(seconds: 4));
    expect(settings.waitForAudio, isTrue);

    final defaults = reviewerAutoAdvanceSettingsForCard(
      backend.Card(id: Int64(5), deckId: Int64(10)),
      deckForId: (_) => backend.Deck(
        kind: backend.NormalDeckKind(
          deck_proto.Deck_Normal(configId: Int64(7)),
        ),
      ),
      configForId: (configId) => backend.DeckConfig(
        id: configId,
        inner: config_proto.DeckConfig_Config(),
      ),
    );
    expect(defaults.questionAction, QuestionAction.showAnswer);
    expect(defaults.answerAction, AnswerAction.buryCard);
    expect(defaults.durationToShowQuestionFor, Duration.zero);
    expect(defaults.durationToShowAnswerFor, Duration.zero);
    expect(defaults.waitForAudio, isTrue);
  });

  test('disabled timer configuration is hidden without extra reads', () {
    var now = 0;
    var configLookups = 0;
    final configuration = reviewerAnswerTimerConfigurationForCard(
      backend.Card(id: Int64(4), deckId: Int64(20)),
      deckForId: (_) => backend.Deck.newNormal(),
      configForId: (_) {
        configLookups++;
        return null;
      },
    );

    expect(configuration.showTimer, isFalse);
    expect(configLookups, 1);
    final timer = ReviewerAnswerTimer(timeNow: () => now)
      ..configure(configuration);
    expect(timer.isVisible, isFalse);
    now = 1500;
    expect(timer.elapsedMilliseconds, 1500);
  });

  test('consumes due learning, main queues, and learn-ahead after main', () {
    final queue = CollectionReviewQueue(
      main: [
        MainQueueEntry(
          id: Int64(3),
          mtime: Int64(0),
          kind: MainQueueEntryKind.newCard,
        ),
        MainQueueEntry(
          id: Int64(4),
          mtime: Int64(0),
          kind: MainQueueEntryKind.review,
        ),
      ],
      learning: LearningQueue(
        nowSecs: 100,
        learningCutoffSecs: 100,
        learnAheadSecs: 20,
        nextDayAtSecs: 1000,
        entries: [
          LearningQueueEntry(
            due: Int64(90),
            id: Int64(1),
            mtime: Int64(0),
            reps: 1,
          ),
          LearningQueueEntry(
            due: Int64(110),
            id: Int64(2),
            mtime: Int64(0),
            reps: 1,
          ),
        ],
      ),
      counts: const CollectionReviewQueueCounts(
        newCards: 1,
        review: 1,
        learning: 2,
      ),
      currentDay: 0,
      buildTimeMillis: 100000,
      loadBalancer: null,
    );

    expect(reviewerQueueCards(queue), [
      (id: Int64(1), kind: ReviewQueueKind.learning),
      (id: Int64(3), kind: ReviewQueueKind.newCards),
      (id: Int64(4), kind: ReviewQueueKind.review),
    ]);

    final noMainQueue = CollectionReviewQueue(
      main: const [],
      learning: queue.learning,
      counts: queue.counts,
      currentDay: queue.currentDay,
      buildTimeMillis: queue.buildTimeMillis,
      loadBalancer: null,
    );
    expect(reviewerQueueCards(noMainQueue), [
      (id: Int64(1), kind: ReviewQueueKind.learning),
      (id: Int64(2), kind: ReviewQueueKind.learning),
    ]);
  });

  testWidgets('default review menu flags and clears the current card', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    for (final label in ['Red flag', 'No flag']) {
      await tester.tap(find.byKey(const Key('review-tools')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(scheduler.toggledFlags, [(Int64(41), PreviewerFlag.red)]);
    expect(scheduler.setFlags, [(Int64(41), PreviewerFlag.none)]);
    expect(controller.phase, ReviewSessionPhase.question);
  });

  testWidgets('paging the answer does not scroll the next card', (
    tester,
  ) async {
    final long = '<p>Paragraph</p>' * 60;
    final controller = ReviewSessionControllerAdapter(
      _FakeReviewScheduler([
        _state(41, queue: ReviewQueueKind.newCards, answerHtml: long),
        _state(42, queue: ReviewQueueKind.newCards, questionHtml: long),
      ]),
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await controller.showAnswer();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('review-tools')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Page down'));
    await tester.pumpAndSettle();
    final scroll = tester
        .widget<SingleChildScrollView>(
          find.byKey(const ValueKey('review-scroll')),
        )
        .controller!;
    expect(scroll.offset, greaterThan(0));
    await controller.answerCard(ReviewRating.good);
    await tester.pumpAndSettle();
    expect(controller.current?.schedulingSnapshot, Int64(42));
    expect(scroll.offset, 0);
  });

  testWidgets('opens current card info and returns to the same review card', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(9007199254740995, queue: ReviewQueueKind.newCards),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    final openedCardIds = <BigInt>[];
    await tester.pumpWidget(
      _app(
        ReviewerScreen(
          controller: controller,
          onOpenCardInfo: (cardId) {
            openedCardIds.add(cardId);
            Navigator.of(tester.element(find.byType(ReviewerScreen)))
                .push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(
                      appBar: AppBar(title: const Text('Card info route')),
                      body: Text(cardId.toString()),
                    ),
                  ),
                );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('reviewer-card-info-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Card info'));
    await tester.pumpAndSettle();

    expect(openedCardIds, [BigInt.parse('9007199254740995')]);
    expect(find.text('9007199254740995'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Question 9007199254740995'), findsOneWidget);
    expect(
      controller.current?.schedulingSnapshot,
      Int64.parseInt('9007199254740995'),
    );
  });

  testWidgets('previous card info is unavailable until a prior card exists', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
      _state(42, queue: ReviewQueueKind.newCards),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    final openedCardIds = <BigInt>[];
    await tester.pumpWidget(
      _app(
        ReviewerScreen(
          controller: controller,
          onOpenCardInfo: openedCardIds.add,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('reviewer-card-info-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Previous card info'), findsOneWidget);
    expect(openedCardIds, isEmpty);
    expect(find.text('Question 41'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();
    expect(controller.current?.schedulingSnapshot, Int64(42));

    await tester.tap(find.byKey(const ValueKey('reviewer-card-info-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Previous card info'));
    await tester.pumpAndSettle();
    expect(openedCardIds, [BigInt.from(41)]);
    expect(find.text('Question 42'), findsOneWidget);
  });

  testWidgets('previous card info reports when there is no previous card', (
    tester,
  ) async {
    final controller = ReviewSessionControllerAdapter(
      _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)]),
    );
    final openedCardIds = <BigInt>[];
    await tester.pumpWidget(
      _app(
        ReviewerScreen(
          controller: controller,
          onOpenCardInfo: openedCardIds.add,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('reviewer-card-info-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Previous card info'));
    await tester.pumpAndSettle();

    expect(find.text('No card to display'), findsOneWidget);
    expect(openedCardIds, isEmpty);
    expect(controller.current?.schedulingSnapshot, Int64(41));
  });

  testWidgets('reveals answer and offers the four scheduler ratings', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('Question 41'), findsOneWidget);
    expect(find.text('Show answer'), findsOneWidget);
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    expect(find.text('Answer 41'), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-again')), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-hard')), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-good')), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-easy')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();
    expect(scheduler.answers.single, (Int64(41), ReviewRating.good));
    expect(
      find.text('No cards are available to study in this deck.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'RTL dark reviewer keeps the answer across rotation and grades once',
    (tester) async {
      _setAsyncPreferences({});
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 740);
      tester.view.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
      final scheduler = _FakeReviewScheduler([
        _state(41, queue: ReviewQueueKind.newCards),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(
        _app(
          Theme(
            data: ThemeData.dark(),
            child: ReviewerScreen(controller: controller),
          ),
          locale: const Locale('ar'),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(ReviewerScreen));
      expect(Directionality.of(context), TextDirection.rtl);
      expect(Theme.of(context).brightness, Brightness.dark);
      final reveal = find.text(
        AppLocalizations.of(context)!.reviewerShowAnswer,
      );
      await tester.ensureVisible(reveal);
      await tester.tap(reveal);
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.answer);
      tester.view.physicalSize = const Size(740, 360);
      await tester.pumpAndSettle();
      final good = find.byKey(const ValueKey('review-rating-good'));
      await tester.ensureVisible(good);
      await tester.pumpAndSettle();
      expect(tester.getSemantics(good).label, isNotEmpty);
      expect(scheduler.answers, isEmpty);
      await tester.tap(good, kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
      expect(scheduler.answers, [(Int64(41), ReviewRating.good)]);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Reviewer answer and rating controls remain reachable at large text',
    (tester) async {
      tester.view.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
      for (final size in [
        const Size(320, 568),
        const Size(568, 320),
        const Size(768, 768),
        const Size(1280, 900),
      ]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        final scheduler = _FakeReviewScheduler([
          _state(41, queue: ReviewQueueKind.newCards),
        ]);
        final controller = ReviewSessionControllerAdapter(scheduler);
        await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Show answer'));
        expect(find.text('Question 41'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Show answer'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const ValueKey('review-rating-good')),
        );
        expect(
          find.byKey(const ValueKey('review-rating-good')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    },
  );

  testWidgets('Maximum review sizes compose with system scaling', (
    tester,
  ) async {
    _setAsyncPreferences({
      'reviewer_card_zoom': 300,
      'reviewer_image_zoom': 300,
      'reviewer_answer_button_size': 200,
    });
    tester.view.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [
      const Size(320, 640),
      const Size(320, 568),
      const Size(568, 320),
      const Size(768, 768),
      const Size(1280, 900),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final scheduler = _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Question 41</p><img width="180" height="30" src="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=">',
        ),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(Html))).scale(14),
        84,
      );
      final image = find.byType(Image);
      expect(image, findsOneWidget);
      final imageAlign = find.ancestor(
        of: image,
        matching: find.byWidgetPredicate(
          (widget) => widget is Align && widget.child is Transform,
        ),
      );
      expect(imageAlign, findsOneWidget);
      // Exclude the outer HTML text-scaling transform while measuring the
      // actual image wrapper's scale.
      final imageBox = tester.renderObject<RenderBox>(image);
      final relative = imageBox.getTransformTo(
        tester.renderObject<RenderBox>(imageAlign),
      );
      final origin = MatrixUtils.transformPoint(relative, Offset.zero);
      final x = MatrixUtils.transformPoint(relative, const Offset(10, 0));
      final y = MatrixUtils.transformPoint(relative, const Offset(0, 10));
      // Matrix4.getMaxScaleOnAxis includes unchanged z=1, so use planar axes.
      expect((x - origin).distance / 10, closeTo(3, 0.01));
      expect((y - origin).distance / 10, closeTo(3, 0.01));
      final rendered = MatrixUtils.transformRect(
        relative,
        Offset.zero & imageBox.size,
      );
      expect(rendered.width, closeTo(540, 0.01));
      expect(rendered.height, closeTo(90, 0.01));
      if (size.width == 320) {
        final horizontal = find
            .ancestor(
              of: image,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.right,
              ),
            )
            .first;
        final position = tester.state<ScrollableState>(horizontal).position;
        expect(position.maxScrollExtent, greaterThan(0));
        // Scroll the card, not the separate answer-button viewport, to the
        // real horizontal image viewport before selecting a visible drag.
        await tester.ensureVisible(horizontal);
        await tester.pumpAndSettle();
        final cardViewport = find.byKey(const ValueKey('review-scroll'));
        expect(cardViewport, findsOneWidget);
        final visible = tester
            .getRect(horizontal)
            .intersect(tester.getRect(cardViewport))
            .intersect(Offset.zero & size);
        expect(
          visible.width,
          greaterThan(24),
          reason: 'image viewport at $size',
        );
        expect(
          visible.height,
          greaterThan(4),
          reason: 'image viewport at $size',
        );
        final horizontalBox = tester.renderObject<RenderBox>(horizontal);
        final reveal = find.widgetWithText(FilledButton, 'Show answer');
        final revealBox = tester.renderObject<RenderBox>(reveal);
        bool targetsImage(Offset point) {
          final path = tester
              .hitTestOnBinding(point, viewId: tester.view.viewId)
              .path;
          return path.any((entry) => identical(entry.target, horizontalBox)) &&
              !path.any((entry) => identical(entry.target, revealBox));
        }

        Offset? start;
        Offset? end;
        for (final fraction in [0.5, 0.25, 0.75]) {
          final y = visible.top + visible.height * fraction;
          final from = Offset(visible.right - 2, y);
          final to = Offset(visible.left + 2, y);
          if (targetsImage(from) && targetsImage(to)) {
            start = from;
            end = to;
            break;
          }
        }
        expect(
          start,
          isNotNull,
          reason: 'reachable horizontal image viewport at $size: $visible',
        );
        expect(end, isNotNull);
        final from = start!;
        final to = end!;
        expect(visible.contains(from), isTrue);
        expect(visible.contains(to), isTrue);
        final before = position.pixels;
        expect(position.maxScrollExtent, greaterThan(before));
        await tester.dragFrom(from, to - from);
        await tester.pumpAndSettle();
        expect(position.pixels, greaterThan(before));
        expect(position.pixels, greaterThan(0));
        expect(controller.phase, ReviewSessionPhase.question);
        expect(scheduler.answers, isEmpty);
      }
      expect(tester.takeException(), isNull);
      final reveal = find.widgetWithText(FilledButton, 'Show answer');
      await tester.ensureVisible(reveal);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(reveal).onPressed, isNotNull);
      expect(reveal.hitTestable(), findsOneWidget);
      await tester.tap(reveal.hitTestable());
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.answer);
      final good = find.byKey(const ValueKey('review-rating-good'));
      await tester.ensureVisible(good);
      await tester.pumpAndSettle();
      expect(good, findsOneWidget);
      expect(tester.widget<FilledButton>(good).onPressed, isNotNull);
      expect(good.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(good.hitTestable());
      await tester.pumpAndSettle();
      expect(scheduler.answers, [(Int64(41), ReviewRating.good)]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('Minimum review sizes compose with system scaling', (
    tester,
  ) async {
    _setAsyncPreferences({
      'reviewer_card_zoom': 10,
      'reviewer_image_zoom': 50,
      'reviewer_answer_button_size': 10,
    });
    tester.view.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [const Size(320, 640)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      final scheduler = _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Question 41</p><img width="40" height="30" src="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=">',
        ),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(
        MediaQuery.textScalerOf(tester.element(find.byType(Html))).scale(14),
        closeTo(2.8, 0.01),
      );
      final image = find.byType(Image);
      expect(image, findsOneWidget);
      final imageAlign = find.ancestor(
        of: image,
        matching: find.byWidgetPredicate(
          (widget) => widget is Align && widget.child is Transform,
        ),
      );
      expect(imageAlign, findsOneWidget);
      // Exclude the outer HTML text-scaling transform while measuring the
      // actual image wrapper's scale.
      final imageBox = tester.renderObject<RenderBox>(image);
      final relative = imageBox.getTransformTo(
        tester.renderObject<RenderBox>(imageAlign),
      );
      final origin = MatrixUtils.transformPoint(relative, Offset.zero);
      final x = MatrixUtils.transformPoint(relative, const Offset(10, 0));
      final y = MatrixUtils.transformPoint(relative, const Offset(0, 10));
      // Matrix4.getMaxScaleOnAxis includes unchanged z=1, so use planar axes.
      expect((x - origin).distance / 10, closeTo(0.5, 0.01));
      expect((y - origin).distance / 10, closeTo(0.5, 0.01));
      final rendered = MatrixUtils.transformRect(
        relative,
        Offset.zero & imageBox.size,
      );
      expect(rendered.width, closeTo(20, 0.01));
      expect(rendered.height, closeTo(15, 0.01));
      expect(tester.takeException(), isNull);
      final reveal = find.widgetWithText(FilledButton, 'Show answer');
      await tester.ensureVisible(reveal);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(reveal).onPressed, isNotNull);
      expect(reveal.hitTestable(), findsOneWidget);
      await tester.tap(reveal.hitTestable());
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.answer);
      final good = find.byKey(const ValueKey('review-rating-good'));
      await tester.ensureVisible(good);
      await tester.pumpAndSettle();
      expect(good, findsOneWidget);
      expect(tester.widget<FilledButton>(good).onPressed, isNotNull);
      expect(good.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(good.hitTestable());
      await tester.pumpAndSettle();
      expect(scheduler.answers, [(Int64(41), ReviewRating.good)]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets(
    'Reviewer type-answer field is isolated from gestures and reset per attempt',
    (tester) async {
      tester.view.physicalSize = const Size(320, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const codec = ReviewerBindingCodec();
      _setAsyncPreferences({
        'gestures': true,
        'gestureCornerTouch': true,
        'binding_SHOW_ANSWER': codec.encode([
          ReviewerBindingValue.forGesture(
            Gesture.tapCenter,
            side: ReviewerCardSide.question,
          ),
          ReviewerBindingValue.forGesture(
            Gesture.tapTopLeft,
            side: ReviewerCardSide.question,
          ),
        ]),
      });
      final scheduler = _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
        ),
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:nosuggest:nc:Front]]</p>',
        ),
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
        ),
      ]);
      final controller = _TypedAnswerTestController(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();

      final typeAnswer = find.byType(TextFormField);
      expect(typeAnswer, findsOneWidget);
      expect(tester.getSize(typeAnswer).width, lessThanOrEqualTo(272));
      await tester.tap(typeAnswer);
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.question);

      final viewport = tester.getRect(
        find.byKey(const ValueKey('review-scroll')),
      );
      final firstPointer = await tester.startGesture(
        tester.getCenter(typeAnswer),
        pointer: 11,
      );
      final secondPointer = await tester.startGesture(
        Offset(viewport.left + 8, viewport.top + 8),
        pointer: 12,
      );
      await firstPointer.up();
      await secondPointer.up();
      await tester.pumpAndSettle();
      await tester.tapAt(Offset(viewport.left + 8, viewport.top + 8));
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.answer);

      await tester.tap(find.byKey(const ValueKey('review-rating-good')));
      await tester.pumpAndSettle();
      expect(controller.phase, ReviewSessionPhase.question);
      final editableText = find.descendant(
        of: typeAnswer,
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(editableText).autocorrect, isFalse);
      expect(
        tester.widget<EditableText>(editableText).enableSuggestions,
        isFalse,
      );
      await tester.tap(typeAnswer);
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(editableText).focusNode.hasFocus, isTrue);
      await tester.enterText(typeAnswer, 'responsive input');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(controller.phase, ReviewSessionPhase.answer);
      expect(find.text('Answer 41'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('review-rating-good')));
      await tester.pumpAndSettle();
      final nextTypeAnswer = find.byType(TextFormField);
      expect(nextTypeAnswer, findsOneWidget);
      final nextEditableText = find.descendant(
        of: nextTypeAnswer,
        matching: find.byType(EditableText),
      );
      expect(
        tester.widget<EditableText>(nextEditableText).autocorrect,
        isTrue,
      );
      expect(
        tester.widget<EditableText>(nextEditableText).enableSuggestions,
        isTrue,
      );
      expect(tester.widget<EditableText>(nextEditableText).controller.text, '');
    },
  );

  testWidgets('typed answer failure is visible and a retry reveals comparison', (
    tester,
  ) async {
    _setAsyncPreferences({});
    var attempts = 0;
    final controller = _TypedAnswerTestController(
      _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
          answerHtml: '<p>Answer [[type:Back]]</p>',
        ),
      ]),
      compare: (_, provided) async {
        attempts++;
        if (attempts == 1) throw StateError('Core comparison failed');
        return '<span class="typed-comparison">$provided</span>';
      },
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'my answer');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(controller.phase, ReviewSessionPhase.question);
    expect(
      find.text(
        'Typed answer checking failed. Please try again or reveal the answer.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byType(TextFormField));
    await tester.pumpAndSettle();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(controller.phase, ReviewSessionPhase.answer);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('my answer'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('edited typed answer discards a pending stale comparison', (
    tester,
  ) async {
    _setAsyncPreferences({});
    final firstComparison = Completer<String>();
    var attempts = 0;
    final controller = _TypedAnswerTestController(
      _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
          answerHtml: '<p>Answer [[type:Back]]</p>',
        ),
      ]),
      compare: (_, provided) {
        attempts++;
        return attempts == 1
            ? firstComparison.future
            : Future.value('<span class="typed-comparison">$provided</span>');
      },
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'answer A');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), 'answer B');
    firstComparison.complete('<span class="typed-comparison">answer A</span>');
    await tester.pumpAndSettle();

    expect(controller.phase, ReviewSessionPhase.question);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('answer A'),
      ),
      findsNothing,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(controller.phase, ReviewSessionPhase.answer);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('answer B'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('malformed type-answer marker does not block ordinary reveal', (
    tester,
  ) async {
    _setAsyncPreferences({});
    var comparisons = 0;
    final controller = _TypedAnswerTestController(
      _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Malformed [[type:]]</p>',
          answerHtml: '<p>Answer 41</p>',
        ),
      ]),
      compare: (_, _) async {
        comparisons++;
        return 'unexpected comparison';
      },
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    expect(comparisons, 0);
    expect(controller.phase, ReviewSessionPhase.answer);
    expect(find.text('Answer 41'), findsOneWidget);
    expect(
      find.text('Typed answer checking is unavailable for this collection.'),
      findsNothing,
    );
  });

  testWidgets('restored answer side bypasses typed-answer comparison', (
    tester,
  ) async {
    _setAsyncPreferences({});
    var comparisons = 0;
    final controller = _TypedAnswerTestController(
      _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
          answerHtml: '<p>Answer 41</p>',
        ),
      ]),
      compare: (_, _) async {
        comparisons++;
        throw StateError('Restored answer sides do not compare typed input');
      },
    );
    await tester.pumpWidget(
      _app(
        ReviewerScreen(
          controller: controller,
          profileId: 'profile-a',
          resumeCheckpoint: const ReviewSessionCheckpoint(
            profileId: 'profile-a',
            cardId: 41,
            side: ReviewSessionPhase.answer,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(comparisons, 0);
    expect(controller.phase, ReviewSessionPhase.answer);
    expect(find.text('Answer 41'), findsOneWidget);
  });

  testWidgets('an empty restored queue clears the saved answer', (
    tester,
  ) async {
    final controller = ReviewSessionControllerAdapter(_FakeReviewScheduler([]));
    final sides = <bool>[];
    await tester.pumpWidget(
      _app(
        ReviewerScreen(
          controller: controller,
          profileId: 'profile-a',
          onShowingAnswerChanged: sides.add,
          resumeCheckpoint: const ReviewSessionCheckpoint(
            profileId: 'profile-a',
            cardId: 41,
            side: ReviewSessionPhase.answer,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.finished);
    expect(sides.last, isFalse);
  });

  testWidgets('unsupported typed answer collection stays on question side', (
    tester,
  ) async {
    _setAsyncPreferences({});
    final controller = _TypedAnswerTestController(
      _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
        ),
      ]),
      compare: (_, _) async => throw UnsupportedError('Core unavailable'),
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'my answer');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(controller.phase, ReviewSessionPhase.question);
    expect(
      find.text('Typed answer checking is unavailable for this collection.'),
      findsOneWidget,
    );
    expect(find.text('Answer 41'), findsNothing);
  });

  testWidgets('auto-advance reveal compares typed answer before showing back', (
    tester,
  ) async {
    _setAsyncPreferences({});
    var attempts = 0;
    final scheduler =
        _FakeReviewScheduler([
            _state(
              41,
              queue: ReviewQueueKind.newCards,
              questionHtml: '<p>Type [[type:Back]]</p>',
              answerHtml: '<p>Expected: [[type:Back]]</p>',
            ),
          ])
          ..autoAdvanceSettings = const AutoAdvanceSettings(
            questionAction: QuestionAction.showAnswer,
            answerAction: AnswerAction.showReminder,
            durationToShowQuestionFor: Duration(milliseconds: 10),
            durationToShowAnswerFor: Duration.zero,
            waitForAudio: false,
          );
    final controller = _TypedAnswerTestController(
      scheduler,
      compare: (_, provided) async {
        attempts++;
        return '<span class="typed-comparison">$provided</span>';
      },
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'typed value');
    await controller.toggleAutoAdvance(
      activatedMessage: 'enabled',
      deactivatedMessage: 'disabled',
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();

    expect(attempts, 1);
    expect(controller.phase, ReviewSessionPhase.answer);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText &&
            widget.text.toPlainText().contains('typed value'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('controller without Core comparison can reveal after warning', (
    tester,
  ) async {
    _setAsyncPreferences({});
    final controller = ReviewSessionControllerAdapter(
      _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
        ),
      ]),
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.answer);
    expect(find.text('Answer 41'), findsOneWidget);
    expect(
      find.text('Typed answer checking is unavailable for this collection.'),
      findsOneWidget,
    );
  });

  testWidgets('failed typed comparison still allows revealing the answer', (
    tester,
  ) async {
    _setAsyncPreferences({});
    var attempts = 0;
    final controller = _TypedAnswerTestController(
      _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
          answerHtml: '<p>Answer [[type:Back]]</p>',
        ),
      ]),
      compare: (_, _) async {
        attempts++;
        throw StateError('Core comparison failed');
      },
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'my answer');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.question);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(controller.phase, ReviewSessionPhase.answer);
    expect(find.text('Answer'), findsOneWidget);
  });

  testWidgets('default reviewer keyboard binding answers on the answer side', (
    tester,
  ) async {
    _setAsyncPreferences({});
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pumpAndSettle();

    expect(scheduler.answers, [(Int64(41), ReviewRating.good)]);
  });

  testWidgets('review keyboard shortcuts ignore keys in typed-answer input', (
    tester,
  ) async {
    const codec = ReviewerBindingCodec();
    _setAsyncPreferences({
      'binding_SHOW_ANSWER': codec.encode([
        ReviewerBindingValue.forKeyCode(10),
      ]),
    });
    final controller = _TypedAnswerTestController(
      _FakeReviewScheduler([
        _state(40, queue: ReviewQueueKind.newCards),
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Type [[type:Back]]</p>',
        ),
      ]),
    );
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.answer);
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();

    final answerField = find.byType(TextFormField);
    await tester.tap(answerField);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pumpAndSettle();

    expect(controller.phase, ReviewSessionPhase.question);
  });

  testWidgets('preference load failure offers a working retry', (tester) async {
    final previous = SharedPreferencesAsyncPlatform.instance;
    final preferences = _MemoryPreferences({}, failReads: true);
    SharedPreferencesAsyncPlatform.instance = preferences;
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);

    await tester.pumpWidget(
      _app(ReviewerScreen(controller: controller), locale: const Locale('ar')),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('The review action could not be completed.'),
      findsOneWidget,
    );
    expect(find.text('إعادة المحاولة'), findsOneWidget);
    expect(find.byTooltip('السابق'), findsOneWidget);

    preferences.failReads = false;
    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('أظهر الإجابة'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
    await tester.pumpAndSettle();

    expect(scheduler.answers, [(Int64(41), ReviewRating.good)]);
  });

  testWidgets('configured Replay Voice binding stays unsupported', (
    tester,
  ) async {
    const codec = ReviewerBindingCodec();
    _setAsyncPreferences({
      'binding_REPLAY_VOICE': codec.encode([
        ReviewerBindingValue.forKeyCode(50),
      ]),
    });
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);

    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
    await tester.pumpAndSettle();

    expect(controller.phase, ReviewSessionPhase.question);
    expect(scheduler.replayVisibleSideCalls, 0);
  });

  testWidgets('audio error retry replays the visible media side', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ])..audioFailure = StateError('TTS playback failed');
    final controller = ReviewSessionControllerAdapter(scheduler);

    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(
      find.text('The review action could not be completed.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(scheduler.replayVisibleSideCalls, 1);
    expect(scheduler.audioError, isNull);
  });

  testWidgets(
    'showAudioPlayButtons preference hides the Reviewer replay control',
    (tester) async {
      _setAsyncPreferences({'showAudioPlayButtons': false});
      final scheduler = _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '[sound:missing.mp3]<p>Question</p><a class="replay-button soundLink" href="playsound:q:0">▶</a>',
        ),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);

      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(find.byTooltip('Replay audio'), findsNothing);
      expect(find.text('▶'), findsNothing);
      expect(find.text('Some media cannot be played here.'), findsOneWidget);
      expect(scheduler.audioLinks, isEmpty);
    },
  );

  testWidgets('missing local image has a media notice', (tester) async {
    final scheduler = _FakeReviewScheduler([
      _state(
        41,
        queue: ReviewQueueKind.newCards,
        questionHtml: '<img src="missing.png">',
      ),
    ]);
    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: ReviewSessionControllerAdapter(scheduler)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Some media cannot be played here.'), findsOneWidget);
  });

  test('hint audio is manual and revealed with the hint', () async {
    final content = await prepareReviewerCardAudio(
      '<div class="hint" id="hint1" style="display:none">[sound:hint.mp3]<video autoplay src="hint.mp4"></video><b><tts service="android">secret</tts></b></div>',
      cardIdentity: 'hint',
      side: ReviewerAudioSide.question,
      prepareHintLinks: true,
      readMedia: (_) async => Stream.value([1]),
    );
    expect(content.tracks.single.filename, 'hint.mp3');
    expect(revealReviewHints(content.html, 1), isNot(contains('autoplay')));
    expect(revealReviewHints(content.html, 1), contains('hint:q:hint-0'));
    expect(content.mediaItems, isEmpty);
    expect(content.speechClips, isEmpty);
    expect(revealReviewHints(content.html, 0), contains('display:none'));
    expect(revealReviewHints(content.html, 1), isNot(contains('display:none')));
    expect(revealReviewHints(content.html, 1), contains('playsound:q:0'));
    expect(
      revealReviewHints(reviewerHtmlWithoutAudioPlayLinks(content.html), 1),
      contains('playsound:q:0'),
    );
    expect(
      revealReviewHints(content.html, 1),
      contains('data-anki-tts-unavailable'),
    );
  });

  testWidgets('hidden cloze audio does not leak into notices', (tester) async {
    final scheduler = _FakeReviewScheduler([
      _state(
        41,
        queue: ReviewQueueKind.newCards,
        questionHtml: '<style>@media screen and (min-width: 1px){.conceal{display:none}}</style><span class="conceal">SecretThree</span><span hidden>SecretOne</span><span style="visibility:hidden">SecretTwo</span><span data-cloze="[sound:answer.mp3]">[...]</span><style>/*[sound:hidden.mp3]*/</style><div class="hint" id="hint1" style="display:none">[sound:missing.mp3]</div>',
      ),
    ]);
    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: ReviewSessionControllerAdapter(scheduler)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Secret', findRichText: true), findsNothing);
    expect(find.textContaining('[...]', findRichText: true), findsWidgets);
    expect(find.text('Some media cannot be played here.'), findsNothing);
  });

  testWidgets('unresolved audio and unsupported script notices', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(
        41,
        queue: ReviewQueueKind.newCards,
        questionHtml: '<audio src="missing.mp3"></audio><button onclick="void 0">test</button>',
      ),
    ]);
    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: ReviewSessionControllerAdapter(scheduler)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Some media cannot be played here.'), findsOneWidget);
    expect(find.text('Card scripts do not run during review.'), findsOneWidget);
  });

  testWidgets('showAnswerButtons hides rating controls but keeps reveal', (
    tester,
  ) async {
    _setAsyncPreferences({'showAnswerButtons': false});
    final controller = ReviewSessionControllerAdapter(
      _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)]),
    );

    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('Show answer'), findsNothing);
    expect(find.byKey(const ValueKey('review-rating-again')), findsNothing);
    expect(find.byKey(const ValueKey('review-rating-good')), findsNothing);
  });

  testWidgets('hideHardAndEasy removes only those Reviewer rating controls', (
    tester,
  ) async {
    _setAsyncPreferences({'hideHardAndEasy': true});
    final controller = ReviewSessionControllerAdapter(
      _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)]),
    );

    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('review-rating-again')), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-good')), findsOneWidget);
    expect(find.byKey(const ValueKey('review-rating-hard')), findsNothing);
    expect(find.byKey(const ValueKey('review-rating-easy')), findsNothing);
  });

  testWidgets(
    'answerButtonPosition places answer controls above card content',
    (tester) async {
      _setAsyncPreferences({'answerButtonPosition': 'top'});
      final controller = ReviewSessionControllerAdapter(
        _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)]),
      );

      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();

      final button = tester.getRect(find.text('Show answer'));
      final content = tester.getRect(
        find.byKey(const ValueKey('review-scroll')),
      );
      expect(button.bottom, lessThan(content.top));
    },
  );

  testWidgets('answerButtonPosition none hides the answer controls', (
    tester,
  ) async {
    _setAsyncPreferences({'answerButtonPosition': 'none'});
    final controller = ReviewSessionControllerAdapter(
      _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)]),
    );

    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('Show answer'), findsNothing);
  });

  testWidgets('centerVertically centers short Reviewer card content', (
    tester,
  ) async {
    _setAsyncPreferences({'centerVertically': true});
    final controller = ReviewSessionControllerAdapter(
      _FakeReviewScheduler([
        _state(
          41,
          queue: ReviewQueueKind.newCards,
          questionHtml: '<p>Short card</p>',
        ),
      ]),
    );

    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    final card = tester.getRect(find.byType(Html));
    final viewport = tester.getRect(
      find.byKey(const ValueKey('review-scroll')),
    );
    expect(card.center.dy, closeTo(viewport.center.dy, 24));
  });

  testWidgets('showTopbar hides toolbar and preserves Reviewer back action', (
    tester,
  ) async {
    _setAsyncPreferences({'showTopbar': false});
    var closed = false;
    final controller = ReviewSessionControllerAdapter(
      _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)]),
    );

    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: controller, onClose: () => closed = true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppBar), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    expect(closed, isTrue);
  });

  testWidgets(
    'configured mark, flag, and suspend commands reach the collection',
    (tester) async {
      const codec = ReviewerBindingCodec();
      _setAsyncPreferences({
        'binding_MARK': codec.encode([ReviewerBindingValue.forKeyCode(29)]),
        'binding_TOGGLE_FLAG_RED': codec.encode([
          ReviewerBindingValue.forKeyCode(30),
        ]),
        'binding_SUSPEND_NOTE': codec.encode([
          ReviewerBindingValue.forKeyCode(31),
        ]),
      });
      final scheduler = _FakeReviewScheduler([
        _state(43, queue: ReviewQueueKind.review),
        _state(44, queue: ReviewQueueKind.review),
      ]);
      final controller = ReviewSessionControllerAdapter(scheduler);

      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.pumpAndSettle();

      expect(scheduler.markedCards, [Int64(43)]);
      expect(scheduler.toggledFlags, [(Int64(43), PreviewerFlag.red)]);
      expect(scheduler.suspendedNotes, [Int64(43)]);
      expect(controller.current?.schedulingSnapshot, Int64(44));
    },
  );

  testWidgets('bound menus cancel and dispatch only the chosen action', (tester) async {
    const codec = ReviewerBindingCodec();
    _setAsyncPreferences({
      'binding_FLAG_MENU': codec.encode([ReviewerBindingValue.forKeyCode(45)]),
      'binding_BURY_MENU': codec.encode([ReviewerBindingValue.forKeyCode(30)]),
      'binding_SUSPEND_MENU': codec.encode([ReviewerBindingValue.forKeyCode(31)]),
    });
    final scheduler = _FakeReviewScheduler([
      for (final id in [43, 44, 45]) _state(id, queue: ReviewQueueKind.review),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    Future<void> choose(LogicalKeyboardKey key, String text) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }
    await choose(LogicalKeyboardKey.keyQ, 'Red flag');
    expect(scheduler.setFlags, [(Int64(43), PreviewerFlag.red)]);
    await choose(LogicalKeyboardKey.keyB, 'Cancel');
    expect(scheduler.buriedCards, isEmpty);
    await choose(LogicalKeyboardKey.keyB, 'Bury card');
    expect(scheduler.buriedCards, [Int64(43)]);
    await choose(LogicalKeyboardKey.keyC, 'Suspend note');
    expect(scheduler.suspendedNotes, [Int64(44)]);
  });

  testWidgets('configured Reviewer gesture binding dispatches from card HTML', (
    tester,
  ) async {
    const codec = ReviewerBindingCodec();
    _setAsyncPreferences({
      'gestures': true,
      'gestureCornerTouch': true,
      'binding_SHOW_ANSWER': codec.encode([
        ReviewerBindingValue.forGesture(
          Gesture.tapTopLeft,
          side: ReviewerCardSide.answer,
        ),
        ReviewerBindingValue.forGesture(
          Gesture.tapTopLeft,
          side: ReviewerCardSide.question,
        ),
      ]),
    });
    final scheduler = _FakeReviewScheduler([
      _state(
        42,
        queue: ReviewQueueKind.newCards,
        questionHtml:
            '<p><a href="playsound:test.mp3">Open link</a></p>${List.filled(80, '<p>Long card content</p>').join()}',
      ),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    final viewport = tester.getRect(
      find.byKey(const ValueKey('review-scroll')),
    );
    await tester.tapAt(Offset(viewport.left + 40, viewport.top + 49));
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.question);
    expect(scheduler.audioLinks, ['playsound:test.mp3']);

    final tapZone = Offset(viewport.left + 8, viewport.top + 8);
    final firstPointer = await tester.startGesture(tapZone, pointer: 11);
    final secondPointer = await tester.startGesture(tapZone, pointer: 12);
    await firstPointer.up();
    await secondPointer.up();
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.question);

    final heldPointer = await tester.startGesture(tapZone, pointer: 13);
    await tester.pump(const Duration(milliseconds: 900));
    await heldPointer.up(timeStamp: const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.question);

    await tester.drag(
      find.byKey(const ValueKey('review-scroll')),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    final postScrollTap = await tester.startGesture(
      Offset(viewport.left + 8, viewport.top + 8),
      pointer: 14,
    );
    await postScrollTap.up(timeStamp: const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(controller.phase, ReviewSessionPhase.answer);
  });

  testWidgets(
    'gesture bindings remain inactive until the master preference is enabled',
    (tester) async {
      const codec = ReviewerBindingCodec();
      _setAsyncPreferences({
        'binding_SHOW_ANSWER': codec.encode([
          ReviewerBindingValue.forGesture(
            Gesture.tapTopLeft,
            side: ReviewerCardSide.question,
          ),
        ]),
      });
      final controller = ReviewSessionControllerAdapter(
        _FakeReviewScheduler([_state(42, queue: ReviewQueueKind.newCards)]),
      );
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();

      final viewport = tester.getRect(
        find.byKey(const ValueKey('review-scroll')),
      );
      final gesture = await tester.startGesture(
        Offset(viewport.left + 8, viewport.top + 8),
      );
      await gesture.up(timeStamp: const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(controller.phase, ReviewSessionPhase.question);
    },
  );

  testWidgets(
    'auto advance control starts disabled and toggles with feedback',
    (tester) async {
      final controller = ReviewSessionControllerAdapter(
        _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)]),
      );
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();

      expect(controller.isAutoAdvanceEnabled, isFalse);
      expect(find.byTooltip('Auto advance'), findsOneWidget);
      await tester.tap(find.byTooltip('Auto advance'));
      await tester.pumpAndSettle();

      expect(controller.isAutoAdvanceEnabled, isTrue);
      expect(find.text('Auto advance activated'), findsOneWidget);
    },
  );

  testWidgets('auto advance action follows the configured side transition', (
    tester,
  ) async {
    final scheduler =
        _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
          ..autoAdvanceSettings = const AutoAdvanceSettings(
            questionAction: QuestionAction.showAnswer,
            answerAction: AnswerAction.showReminder,
            durationToShowQuestionFor: Duration(milliseconds: 10),
            durationToShowAnswerFor: Duration.zero,
            waitForAudio: false,
          );
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(scheduler.settingsCardIds, [Int64(41)]);
    await controller.toggleAutoAdvance(
      activatedMessage: 'enabled',
      deactivatedMessage: 'disabled',
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();

    expect(find.text('Answer 41'), findsOneWidget);
  });

  testWidgets(
    'leaving and resuming the lifecycle leaves auto advance timers cancelled',
    (tester) async {
      final scheduler =
          _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
            ..autoAdvanceSettings = const AutoAdvanceSettings(
              questionAction: QuestionAction.showAnswer,
              answerAction: AnswerAction.showReminder,
              durationToShowQuestionFor: Duration(seconds: 5),
              durationToShowAnswerFor: Duration.zero,
              waitForAudio: false,
            );
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Auto advance'));
      await tester.pumpAndSettle();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(milliseconds: 200));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(find.text('Question 41'), findsOneWidget);
    },
  );

  testWidgets('wait for audio starts the timer after playback completes', (
    tester,
  ) async {
    final scheduler =
        _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
          ..autoPlayQuestionAudio = true
          ..autoAdvanceSettings = const AutoAdvanceSettings(
            questionAction: QuestionAction.showAnswer,
            answerAction: AnswerAction.showReminder,
            durationToShowQuestionFor: Duration(milliseconds: 10),
            durationToShowAnswerFor: Duration.zero,
            waitForAudio: true,
          );
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await controller.toggleAutoAdvance(
      activatedMessage: 'enabled',
      deactivatedMessage: 'disabled',
    );
    await tester.pump(const Duration(milliseconds: 30));
    expect(find.text('Question 41'), findsOneWidget);

    scheduler.completeAudio();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();

    expect(find.text('Answer 41'), findsOneWidget);
  });

  testWidgets(
    'settings completing after pause and resume do not restart a stale timer',
    (tester) async {
      final scheduler =
          _FakeReviewScheduler([
              _state(41, queue: ReviewQueueKind.newCards),
              _state(42, queue: ReviewQueueKind.newCards),
            ])
            ..autoAdvanceSettings = const AutoAdvanceSettings(
              questionAction: QuestionAction.showAnswer,
              answerAction: AnswerAction.showReminder,
              durationToShowQuestionFor: Duration(seconds: 30),
              durationToShowAnswerFor: Duration.zero,
              waitForAudio: false,
            );
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();
      await controller.toggleAutoAdvance(
        activatedMessage: 'enabled',
        deactivatedMessage: 'disabled',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show answer'));
      await tester.pumpAndSettle();

      scheduler.autoAdvanceSettings = const AutoAdvanceSettings(
        questionAction: QuestionAction.showAnswer,
        answerAction: AnswerAction.showReminder,
        durationToShowQuestionFor: Duration(milliseconds: 10),
        durationToShowAnswerFor: Duration.zero,
        waitForAudio: false,
      );
      scheduler.delayedSettingsCardId = Int64(42);
      scheduler.delayedSettingsGate = Completer<AutoAdvanceSettings>();
      scheduler.delayedSettingsStarted = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('review-rating-good')));
      await tester.pump();
      await scheduler.delayedSettingsStarted!.future;

      controller.setAutoAdvanceLifecycleActive(false);
      controller.setAutoAdvanceLifecycleActive(true);
      scheduler.delayedSettingsGate!.complete(scheduler.autoAdvanceSettings);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 20));
      await tester.pumpAndSettle();

      expect(find.text('Question 42'), findsOneWidget);
    },
  );

  testWidgets('audio completion while stopped does not reschedule on resume', (
    tester,
  ) async {
    final scheduler =
        _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
          ..autoPlayQuestionAudio = true
          ..autoAdvanceSettings = const AutoAdvanceSettings(
            questionAction: QuestionAction.showAnswer,
            answerAction: AnswerAction.showReminder,
            durationToShowQuestionFor: Duration(milliseconds: 10),
            durationToShowAnswerFor: Duration.zero,
            waitForAudio: true,
          );
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await controller.toggleAutoAdvance(
      activatedMessage: 'enabled',
      deactivatedMessage: 'disabled',
    );

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    scheduler.completeAudio();
    await tester.pump(const Duration(milliseconds: 20));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();

    expect(find.text('Question 41'), findsOneWidget);
  });

  testWidgets('Auto Advance settings failures use the retryable error banner', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(41, queue: ReviewQueueKind.newCards),
    ])..failNextSettingsLoad = true;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    expect(
      find.text('The review action could not be completed.'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Auto advance'));
    await tester.pumpAndSettle();
    expect(
      find.text('The review action could not be completed.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(
      find.text('The review action could not be completed.'),
      findsNothing,
    );
  });

  testWidgets('automatic action playback errors use the retryable banner', (
    tester,
  ) async {
    final scheduler =
        _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
          ..autoAdvanceSettings = const AutoAdvanceSettings(
            questionAction: QuestionAction.showAnswer,
            answerAction: AnswerAction.showReminder,
            durationToShowQuestionFor: Duration(milliseconds: 10),
            durationToShowAnswerFor: Duration.zero,
            waitForAudio: true,
          );
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await controller.toggleAutoAdvance(
      activatedMessage: 'enabled',
      deactivatedMessage: 'disabled',
    );
    scheduler.startAudio(failCompletionRead: true);
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();

    expect(
      find.text('The review action could not be completed.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(
      find.text('The review action could not be completed.'),
      findsNothing,
    );
  });

  testWidgets('answer-side Auto Advance buries through the session operation', (
    tester,
  ) async {
    final scheduler =
        _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
          ..autoAdvanceSettings = const AutoAdvanceSettings(
            questionAction: QuestionAction.showAnswer,
            answerAction: AnswerAction.buryCard,
            durationToShowQuestionFor: Duration.zero,
            durationToShowAnswerFor: Duration(milliseconds: 10),
            waitForAudio: false,
          );
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await controller.toggleAutoAdvance(
      activatedMessage: 'enabled',
      deactivatedMessage: 'disabled',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pumpAndSettle();

    expect(scheduler.buriedCards, [Int64(41)]);
    expect(
      find.text('No cards are available to study in this deck.'),
      findsOneWidget,
    );
  });

  testWidgets('shows, ticks, pauses, resumes, and disposes the answer timer', (
    tester,
  ) async {
    var now = 0;
    final scheduler =
        _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
          ..enableTimer = true
          ..timerNow = () => now;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('0:00'), findsOneWidget);
    now = 1000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:01'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now += 60000;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    now += 1000;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:02'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    expect(scheduler.timerDisposed, isTrue);
  });

  test(
    'disposes a timer created by an in-flight start after route closure',
    () async {
      final scheduler = _FakeReviewScheduler([
        _state(41, queue: ReviewQueueKind.newCards),
      ])..enableTimer = true;
      scheduler.queueStateGate = Completer<void>();
      final controller = ReviewSessionControllerAdapter(scheduler);

      final start = controller.start();
      controller.dispose();
      scheduler.queueStateGate!.complete();
      await start;

      expect(scheduler.timerDisposed, isTrue);
    },
  );

  testWidgets(
    'keeps a card loaded while paused from counting background time',
    (tester) async {
      var now = 0;
      final scheduler =
          _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
            ..enableTimer = true
            ..timerNow = (() => now);
      scheduler.queueStateGate = Completer<void>();
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = 60000;
      scheduler.queueStateGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('0:00'), findsOneWidget);

      now += 60000;
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:00'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      now += 1000;
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:01'), findsOneWidget);
    },
  );

  testWidgets(
    'keeps a reviewer mounted while inactive from counting background time',
    (tester) async {
      var now = 0;
      final scheduler =
          _FakeReviewScheduler([_state(41, queue: ReviewQueueKind.newCards)])
            ..enableTimer = true
            ..timerNow = (() => now);
      scheduler.queueStateGate = Completer<void>();
      final controller = ReviewSessionControllerAdapter(scheduler);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));

      now = 60000;
      scheduler.queueStateGate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('0:00'), findsOneWidget);

      now += 60000;
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:00'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      now += 1000;
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('0:01'), findsOneWidget);
    },
  );

  testWidgets(
    'answer failure preserves elapsed time and success resets next card',
    (tester) async {
      var now = 0;
      final scheduler =
          _FakeReviewScheduler([
              _state(41, queue: ReviewQueueKind.newCards),
              _state(42, queue: ReviewQueueKind.review),
            ])
            ..enableTimer = true
            ..timerNow = (() => now);
      scheduler.failAnswer = true;
      final controller = ReviewSessionControllerAdapter(scheduler);
      await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
      await tester.pumpAndSettle();

      now = 5000;
      await tester.tap(find.text('Show answer'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('review-rating-good')));
      await tester.pumpAndSettle();
      expect(controller.answerTimerText, '0:05');

      now = 9000;
      scheduler.failAnswer = false;
      await controller.retry();
      await tester.pumpAndSettle();
      expect(find.text('Question 42'), findsOneWidget);
      expect(controller.answerTimerText, '0:00');
    },
  );

  testWidgets('prevents a second rating while the answer is saving', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(21, queue: ReviewQueueKind.review),
      _state(22, queue: ReviewQueueKind.review),
    ])..answerGate = Completer<void>();
    final controller = ReviewSessionControllerAdapter(scheduler);
    final sides = <bool>[];
    await tester.pumpWidget(
      _app(
        ReviewerScreen(
          controller: controller,
          onShowingAnswerChanged: sides.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pump();

    expect(sides, contains(true));
    expect(sides.last, isFalse);
    expect(controller.isBusy, isTrue);
    final goodButton = tester.widget<FilledButton>(
      find.byKey(const ValueKey('review-rating-good')),
    );
    expect(goodButton.onPressed, isNull);
    expect(scheduler.answers, [(Int64(21), ReviewRating.good)]);

    scheduler.answerGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Question 22'), findsOneWidget);
    expect(scheduler.answers, [(Int64(21), ReviewRating.good)]);
  });

  Future<void> verifySingleSqliteRating(
    WidgetTester tester, {
    required bool failNextLoad,
    bool extendedShortcut = false,
  }) async {
    _setAsyncPreferences({
      if (extendedShortcut)
        controlsKey: <String>[
          'review.SPACE=SHOW_ANSWER',
          'review.NUMPAD_1=ANSWER_EASY',
        ],
    });
    const answerDelay = Duration(seconds: 8);
    final directory = io.Directory.systemTemp.createTempSync(
      'anki-reviewer-single-rating-',
    );
    late sqlite.Database database;
    Completer<void>? answerFlush;
    var pausedCommittedFlushes = 0;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => '${directory.path}/collection.anki2',
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (location) => database = sqlite.sqlite3.open(location),
        flush: () async {
          final pending = answerFlush;
          if (pending != null &&
              database.select('SELECT id FROM revlog').isNotEmpty) {
            pausedCommittedFlushes++;
            await pending.future;
          }
        },
      ),
    );
    addTearDown(() async {
      final gate = answerFlush;
      if (gate != null && !gate.isCompleted) gate.complete();
      answerFlush = null;
      await runtime.close();
      directory.deleteSync(recursive: true);
    });
    final container = await tester.runAsync(() async {
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
      final storage = runtime.storage!;
      final basic = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((type) => type.name == 'Basic');
      final deck = storage.decks.getDeck(Int64.ONE)!;
      final config = storage.deckConfigs.getDeckConfig(deck.configId!)!;
      config.inner
        ..secondsToShowQuestion = 0
        ..secondsToShowAnswer = answerDelay.inSeconds.toDouble()
        ..questionAction = config_proto
            .DeckConfig_Config_QuestionAction
            .QUESTION_ACTION_SHOW_ANSWER
        ..answerAction = config_proto
            .DeckConfig_Config_AnswerAction
            .ANSWER_ACTION_ANSWER_HARD
        ..waitForAudio = false;
      storage.deckConfigs.updateDeckConfig(config);

      Future<({Int64 cardId, Int64 noteId})> addCard(int due) async {
        final note =
            backend.Note.newNote(basic, randomU64: () => BigInt.from(due))
              ..setField(0, 'Question $due')
              ..setField(1, 'Answer $due');
        note.prepareForUpdate(basic, normalizeText: false);
        await storage.addNote(note);
        final id = await storage.addCard(
          backend.Card.newCard(
            noteId: note.id,
            templateIdx: 0,
            deckId: Int64.ONE,
            due: due,
          ),
        );
        return (cardId: id, noteId: note.id);
      }

      return (await addCard(1), await addCard(2));
    });
    final (first, next) = container!;
    final firstId = first.cardId.toInt();
    final nextId = next.cardId.toInt();
    final nextNoteId = next.noteId.toInt();
    Map<String, Object?> cardRow(int id) => Map.of(
      database.select('SELECT * FROM cards WHERE id = ?', [id]).single,
    );
    Object? nextNoteType() =>
        database.select('SELECT mid FROM notes WHERE id = ?', [nextNoteId])
            .single['mid'];
    List<Map<String, Object?>> history() => database
        .select('SELECT * FROM revlog ORDER BY id')
        .map((row) => Map<String, Object?>.of(row))
        .toList();
    final original = cardRow(firstId);
    final untouched = cardRow(nextId);
    final originalNextNoteType = nextNoteType();
    expect(history(), isEmpty);
    if (failNextLoad) {
      database.execute('''
        CREATE TEMP TRIGGER fail_next_card_render
        AFTER INSERT ON revlog WHEN NEW.cid = $firstId
        BEGIN
          UPDATE notes SET mid = -99 WHERE id = $nextNoteId;
        END
      ''');
    }

    final controller = CollectionReviewerSessionController(runtime, Int64.ONE);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(controller.current?.schedulingSnapshot, first.cardId);
    expect(controller.current?.counts.newCount, 2);
    if (!failNextLoad) {
      final storage = runtime.storage!;
      final card = (await storage.getCard(first.cardId))!;
      final settings = reviewerAutoAdvanceSettingsForCard(
        card,
        deckForId: storage.decks.getDeck,
        configForId: storage.deckConfigs.getDeckConfig,
      );
      expect(settings.answerAction, AnswerAction.answerHard);
      expect(settings.durationToShowAnswerFor, answerDelay);
      await tester.tap(find.byTooltip('Auto advance').hitTestable());
      await tester.pumpAndSettle();
      expect(controller.isAutoAdvanceEnabled, isTrue);
      expect(find.text('Auto advance activated'), findsOneWidget);

      // The activation SnackBar overlaps the full-width Show answer button.
      // Let it exit before revealing the answer and starting its rating timer.
      final activation = tester.widget<SnackBar>(find.byType(SnackBar));
      await tester.pump(activation.duration);
      await tester.pumpAndSettle();
      expect(find.text('Auto advance activated'), findsNothing);
    }
    expect(controller.phase, ReviewSessionPhase.question);
    final reveal = find.widgetWithText(FilledButton, 'Show answer');
    expect(reveal.hitTestable(), findsOneWidget);
    if (extendedShortcut) {
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
    } else {
      await tester.tap(reveal.hitTestable());
    }
    await tester.pumpAndSettle();
    expect(controller.phase, ReviewSessionPhase.answer);

    final flushGate = Completer<void>();
    answerFlush = flushGate;
    final easy = find.byKey(const ValueKey('review-rating-easy'));
    expect(easy.hitTestable(), findsOneWidget);
    expect(tester.widget<FilledButton>(easy).onPressed, isNotNull);
    if (extendedShortcut) {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.numpad1);
    } else {
      await tester.tap(easy.hitTestable());
    }
    await tester.pump();
    expect(controller.isBusy, isTrue);
    expect(pausedCommittedFlushes, 1);
    if (extendedShortcut) {
      await tester.sendKeyRepeatEvent(LogicalKeyboardKey.numpad1);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.numpad1);
      await tester.pump();
      expect(history(), hasLength(1));
    }
    expect(history().single['cid'], firstId);
    expect(tester.widget<FilledButton>(easy).onPressed, isNull);
    final committedHistory = history();
    if (!failNextLoad) {
      // The default Good shortcut and old Hard deadline must not rate either
      // card while or after the first card's committed Easy flush is held.
      final keyboardFocus = tester.widgetList<Focus>(
        find.ancestor(of: easy, matching: find.byType(Focus)),
      );
      expect(
        keyboardFocus.any(
          (focus) =>
              focus.onKeyEvent != null && focus.focusNode?.hasFocus == true,
        ),
        isTrue,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
      await tester.pump(answerDelay);
      expect(controller.isBusy, isTrue);
      expect(history(), committedHistory);
      expect(cardRow(nextId), untouched);
    }
    answerFlush = null;
    flushGate.complete();
    await tester.pumpAndSettle();
    expect(controller.ratingPending, isFalse);
    expect(committedHistory.single['ease'], 4);
    expect(cardRow(firstId)['reps'], (original['reps'] as int) + 1);
    if (failNextLoad) {
      expect(controller.phase, ReviewSessionPhase.loading);
      expect(controller.error, isA<StateError>());
      expect(nextNoteType(), -99);
      database.execute('DROP TRIGGER fail_next_card_render');
      database.execute('UPDATE notes SET mid = ? WHERE id = ?', [
        originalNextNoteType,
        nextNoteId,
      ]);
      final retry = find.text('Try again').hitTestable();
      expect(retry, findsOneWidget);
      await tester.tap(retry);
      await tester.pumpAndSettle();
    } else {
      expect(nextNoteType(), originalNextNoteType);
      await tester.pump(answerDelay);
      await tester.pumpAndSettle();
    }
    expect(controller.error, isNull);
    expect(controller.current?.schedulingSnapshot, next.cardId);
    expect(controller.current?.counts.newCount, 1);
    expect(history(), committedHistory);
    final reviewedRow = cardRow(firstId);
    expect(cardRow(nextId), untouched);
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.runAsync(() async {
      await runtime.close();
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
    });
    expect(history(), committedHistory);
    expect(cardRow(firstId), reviewedRow);
    expect(cardRow(nextId), untouched);
    final reopened = CollectionReviewerSessionController(runtime, Int64.ONE);
    addTearDown(reopened.dispose);
    expect(nextNoteType(), originalNextNoteType);
    await reopened.start();
    expect(reopened.current?.schedulingSnapshot, next.cardId);
    expect(reopened.current?.counts.newCount, 1);
  }

  testWidgets(
    'extended shortcuts cannot mutate a replaced or reopened real collection',
    (tester) async {
      _setAsyncPreferences({
        controlsKey: <String>[
          'review.SPACE=SHOW_ANSWER',
          'review.NUMPAD_1=ANSWER_EASY',
          'review.NUMPAD_2=TOGGLE_FLAG_RED',
        ],
      });
      final directory = io.Directory.systemTemp.createTempSync(
        'anki-reviewer-shortcut-owner-',
      );
      final first = ProfileId('shortcut-first');
      final second = ProfileId('shortcut-second');
      String file(ProfileId profile) =>
          '${directory.path}/${profile.value}.anki2';
      late sqlite.Database db;
      final runtime = CollectionRuntime(
        locationForProfile: (profile) async => file(profile),
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (location) => db = sqlite.sqlite3.open(location),
        ),
      );
      var uncertain = false;
      var safelyClosed = false;
      // Chain real storage operations in their real zone, but drain widget
      // callbacks while waiting. A deadline cannot cancel a SQLite operation.
      Future<void> drain(String stage, Future<void> Function() work) async {
        var settled = false;
        (Object, StackTrace)? failure;
        final admitted = await tester.runAsync(() async {
          unawaited(
            Future<void>.sync(work).then<void>(
              (_) {
                settled = true;
              },
              onError: (Object error, StackTrace stack) {
                failure = (error, stack);
                settled = true;
              },
            ),
          );
          return true;
        });
        if (admitted != true) {
          uncertain = true;
          throw StateError('Could not admit $stage');
        }
        for (var i = 0; i < 120 && !settled; i++) {
          await tester.runAsync(() async {
            await Future<void>.delayed(const Duration(milliseconds: 25));
          });
          await tester.pump(const Duration(milliseconds: 25));
        }
        if (!settled) {
          uncertain = true;
          throw StateError('Unsettled collection operation: $stage');
        }
        if (failure case final error?) {
          Error.throwWithStackTrace(error.$1, error.$2);
        }
      }

      Future<void> open(ProfileId profile) async {
        await runtime.switchProfile(profile, () async {});
        await runtime.openOrCreate(
          profile,
          callbacks: (storage) =>
              appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
        );
        expect(runtime.openProfileId, profile);
      }

      Map<String, Object> snapshot(sqlite.Database connection) => {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type'),
        ])
          table: [
            for (final row in connection.select(
              'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
      Map<String, Object> cold(ProfileId profile) {
        final connection = sqlite.sqlite3.open(
          file(profile),
          mode: sqlite.OpenMode.readOnly,
        );
        try {
          return snapshot(connection);
        } finally {
          connection.close();
        }
      }

      late Map<String, Object> original;
      late Int64 card;
      Future<CollectionReviewerSessionController> showOwned(
        ProfileId profile,
      ) async {
        final controller = CollectionReviewerSessionController(
          runtime,
          Int64.ONE,
        );
        await tester.pumpWidget(
          _app(
            ReviewerScreen(
              controller: controller,
              profileId: profile.value,
              selectedStudyDeckId: Int64.ONE,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(controller.ownsOpenCollection, isTrue);
        expect(controller.current?.schedulingSnapshot, card);
        expect(controller.phase, ReviewSessionPhase.question);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();
        expect(controller.phase, ReviewSessionPhase.answer);
        return controller;
      }

      Future<void> tryStale(
        CollectionReviewerSessionController controller,
      ) async {
        expect(
          tester.widget<ReviewerScreen>(find.byType(ReviewerScreen)).controller,
          same(controller),
        );
        expect(controller.ownsOpenCollection, isFalse);
        expect(controller.current?.schedulingSnapshot, card);
        final focus = tester.widgetList<Focus>(
          find.ancestor(
            of: find.byKey(const ValueKey('review-scroll')),
            matching: find.byType(Focus),
          ),
        );
        expect(
          focus.any(
            (item) =>
                item.onKeyEvent != null && item.focusNode?.hasFocus == true,
          ),
          isTrue,
        );
        await tester.sendKeyDownEvent(LogicalKeyboardKey.numpad1);
        await tester.pump();
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.numpad1);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.numpad1);
        await tester.sendKeyEvent(LogicalKeyboardKey.numpad2);
        await tester.pumpAndSettle();
        expect(controller.phase, ReviewSessionPhase.answer);
        expect(snapshot(db), original);
        expect(db.select('SELECT * FROM revlog'), isEmpty);
      }

      try {
        await drain('seed first collection', () async {
          await open(first);
          final storage = runtime.storage!;
          final basic = (await storage.getNotetypesByIds(
            await storage.getAllNotetypeIds(),
          )).firstWhere((type) => type.name == 'Basic');
          final note = backend.Note.newNote(basic, randomU64: () => BigInt.one)
            ..setField(0, 'Shortcut owner question')
            ..setField(1, 'Answer')
            ..prepareForUpdate(basic, normalizeText: false);
          await storage.addNoteToDeck(note, Int64.ONE);
          await runtime.flushPendingWrites();
          card = Int64.parseInt(
            db.select('SELECT id FROM cards').single['id'].toString(),
          );
          original = snapshot(db);
          expect(db.select('SELECT * FROM revlog'), isEmpty);
          await runtime.close();
          expect(cold(first), original);
          io.File(file(first)).copySync(file(second));
          await open(first);
        });
        expect(snapshot(db), original);
        final staleFirst = await showOwned(first);
        final firstStorage = runtime.storage!;
        await drain('switch to copied second collection', () => open(second));
        expect(runtime.storage, isNot(same(firstStorage)));
        expect(runtime.openProfileId, second);
        await tryStale(staleFirst);
        expect(cold(first), original);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        final staleSecond = await showOwned(second);
        final secondStorage = runtime.storage!;
        await drain('close and reopen same second profile', () async {
          await runtime.close();
          expect(cold(second), original);
          await open(second);
        });
        expect(runtime.openProfileId, second);
        expect(runtime.storage, isNot(same(secondStorage)));
        await tryStale(staleSecond);
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        await drain('close reopened collection', runtime.close);
        safelyClosed = true;
        expect(cold(first), original);
        expect(cold(second), original);
      } finally {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpAndSettle();
        if (!safelyClosed && !uncertain) {
          await drain('close disposable fixture after failure', runtime.close);
          safelyClosed = true;
        }
        if (safelyClosed && !uncertain) directory.deleteSync(recursive: true);
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  testWidgets('competing inputs record only the first SQLite rating', (tester) {
    return verifySingleSqliteRating(tester, failNextLoad: false);
  });

  testWidgets(
    'extended Numpad shortcut records exactly one SQLite Easy rating after reopen',
    (tester) {
      return verifySingleSqliteRating(
        tester,
        failNextLoad: false,
        extendedShortcut: true,
      );
    },
  );

  testWidgets('queue retry does not resubmit a committed SQLite rating', (
    tester,
  ) {
    return verifySingleSqliteRating(tester, failNextLoad: true);
  });

  testWidgets('covers the selected next card until Continue is pressed', (
    tester,
  ) async {
    final first = _state(51, queue: ReviewQueueKind.review);
    final next = _state(52, queue: ReviewQueueKind.review);
    final reached = ReviewQueueState<Int64>(
      card: next.card,
      schedulingSnapshot: next.schedulingSnapshot,
      counts: next.counts,
      activeQueue: next.activeQueue,
      timeboxReached: const ReviewTimeboxReached(secs: 90, reps: 4),
    );
    final scheduler = _FakeReviewScheduler([first, reached, next]);
    var closed = false;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: controller, onClose: () => closed = true),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();

    expect(find.text('Answer 51'), findsOneWidget);
    expect(find.text('Question 52'), findsNothing);
    expect(find.text('Timebox reached'), findsOneWidget);
    expect(find.text('4 cards studied in 2 minutes'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);

    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Timebox reached'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Question 52'), findsOneWidget);
    expect(find.text('Timebox reached'), findsNothing);
    expect(closed, isFalse);
  });

  testWidgets('Finish closes the review route without another answer', (
    tester,
  ) async {
    final next = _state(61, queue: ReviewQueueKind.review);
    final reached = ReviewQueueState<Int64>(
      card: next.card,
      schedulingSnapshot: next.schedulingSnapshot,
      counts: next.counts,
      activeQueue: next.activeQueue,
      timeboxReached: const ReviewTimeboxReached(secs: 60, reps: 0),
    );
    final scheduler = _FakeReviewScheduler([reached, next]);
    var closed = false;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: controller, onClose: () => closed = true),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
    expect(scheduler.answers, isEmpty);
  });

  testWidgets('retains the answer after persistence failure for retry', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(73, queue: ReviewQueueKind.review),
      _state(74, queue: ReviewQueueKind.review),
    ])..failAnswer = true;
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-again')));
    await tester.pumpAndSettle();

    expect(controller.phase, ReviewSessionPhase.answer);
    expect(find.text('Answer 73'), findsOneWidget);
    expect(
      find.text('The review action could not be completed.'),
      findsOneWidget,
    );
    expect(scheduler.currentStateCalls, 1);

    expect(
      tester
          .widget<PopupMenuButton<ViewerCommand>>(
            find.byKey(const Key('review-tools')),
          )
          .enabled,
      isFalse,
    );
    await controller.toggleFlag(PreviewerFlag.red);
    await tester.pumpAndSettle();
    expect(scheduler.toggledFlags, isEmpty);
    expect(find.text('Try again'), findsOneWidget);

    scheduler.failAnswer = false;
    scheduler.failNextQueueRead = true;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(scheduler.answers, [(Int64(73), ReviewRating.again)]);
    expect(controller.phase, ReviewSessionPhase.loading);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(scheduler.answers, [(Int64(73), ReviewRating.again)]);
    expect(find.text('Question 74'), findsOneWidget);
  });

  testWidgets('does not resubmit a committed answer when queue reload fails', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(32, queue: ReviewQueueKind.review),
      _state(33, queue: ReviewQueueKind.review),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    scheduler.failNextQueueRead = true;
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-good')));
    await tester.pumpAndSettle();

    expect(scheduler.answers, [(Int64(32), ReviewRating.good)]);
    expect(controller.phase, ReviewSessionPhase.loading);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(scheduler.answers, [(Int64(32), ReviewRating.good)]);
    expect(find.text('Question 33'), findsOneWidget);
  });

  testWidgets('loads learning cards and advances after committed answers', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler([
      _state(10, queue: ReviewQueueKind.learning),
      _state(11, queue: ReviewQueueKind.review),
    ]);
    final controller = ReviewSessionControllerAdapter(scheduler);
    await tester.pumpWidget(_app(ReviewerScreen(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.text('Question 10'), findsOneWidget);

    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('review-rating-hard')));
    await tester.pumpAndSettle();

    expect(find.text('Question 11'), findsOneWidget);
    expect(scheduler.answers, [(Int64(10), ReviewRating.hard)]);
    expect(controller.current?.activeQueue, ReviewQueueKind.review);
  });

  testWidgets('provides an explicit return action when the queue is empty', (
    tester,
  ) async {
    final scheduler = _FakeReviewScheduler(const []);
    final controller = ReviewSessionControllerAdapter(scheduler);
    var closed = false;
    await tester.pumpWidget(
      _app(
        ReviewerScreen(controller: controller, onClose: () => closed = true),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('No cards are available to study in this deck.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Back to decks'));
    expect(closed, isTrue);
  });
}

final class _TypedAnswerTestController extends ReviewSessionControllerAdapter
    implements ReviewerTypeAnswerSource {
  _TypedAnswerTestController(super.scheduler, {this.compare});

  final Future<String> Function(String question, String provided)? compare;

  @override
  Future<String> compareTypedAnswer({
    required String question,
    required String provided,
  }) async =>
      compare?.call(question, provided) ??
      '<span class="typed-comparison">$provided</span>';
}

void _setAsyncPreferences(Map<String, Object> values) {
  final previous = SharedPreferencesAsyncPlatform.instance;
  SharedPreferencesAsyncPlatform.instance = _MemoryPreferences(values);
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
}

final class _MemoryPreferences extends SharedPreferencesAsyncPlatform {
  _MemoryPreferences(Map<String, Object> values, {this.failReads = false})
    : values = Map.of(values);

  final Map<String, Object> values;
  bool failReads;
  bool failWrites = false;
  Future<void>? controlWriteGate;
  int controlWriteAttempts = 0;
  bool controlCommitThenThrow = false;
  bool failControlReadOnWriteError = false;
  bool _failNextControlRead = false;
  int controlPostCommitFailures = 0;
  int controlReadErrors = 0;

  @override
  Future<void> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async => values[key] = value;

  @override
  Future<void> setBool(
    String key,
    bool value,
    SharedPreferencesOptions options,
  ) async => values[key] = value;

  @override
  Future<void> setDouble(
    String key,
    double value,
    SharedPreferencesOptions options,
  ) async => values[key] = value;

  @override
  Future<void> setInt(
    String key,
    int value,
    SharedPreferencesOptions options,
  ) async => values[key] = value;

  @override
  Future<void> setStringList(
    String key,
    List<String> value,
    SharedPreferencesOptions options,
  ) async {
    final reject = failWrites;
    final postCommit = key == controlsKey && controlCommitThenThrow;
    final failReadback = key == controlsKey && failControlReadOnWriteError;
    if (key == controlsKey) {
      controlWriteAttempts++;
      final gate = controlWriteGate;
      if (gate != null) await gate;
    }
    if (reject) {
      if (failReadback) _failNextControlRead = true;
      throw StateError('preference write failed');
    }
    values[key] = value;
    if (postCommit) {
      controlPostCommitFailures++;
      if (failReadback) _failNextControlRead = true;
      throw StateError('preference response failed after commit');
    }
  }

  @override
  Future<String?> getString(
    String key,
    SharedPreferencesOptions options,
  ) async => values[key] as String?;

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) async =>
      values[key] as bool?;

  @override
  Future<double?> getDouble(
    String key,
    SharedPreferencesOptions options,
  ) async => values[key] as double?;

  @override
  Future<int?> getInt(String key, SharedPreferencesOptions options) async =>
      values[key] as int?;

  @override
  Future<List<String>?> getStringList(
    String key,
    SharedPreferencesOptions options,
  ) async {
    if (key == controlsKey && _failNextControlRead) {
      _failNextControlRead = false;
      controlReadErrors++;
      throw StateError('preference readback failed');
    }
    return values[key] as List<String>?;
  }

  @override
  Future<Map<String, Object>> getPreferences(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async {
    if (failReads) throw StateError('preference read failed');
    return {
      for (final entry in values.entries)
        if (parameters.filter.allowList == null ||
            parameters.filter.allowList!.contains(entry.key))
          entry.key: entry.value,
    };
  }

  @override
  Future<Set<String>> getKeys(
    GetPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async => {
    for (final key in values.keys)
      if (parameters.filter.allowList == null ||
          parameters.filter.allowList!.contains(key))
        key,
  };

  @override
  Future<void> clear(
    ClearPreferencesParameters parameters,
    SharedPreferencesOptions options,
  ) async {
    final allowList = parameters.filter.allowList;
    if (allowList == null) {
      values.clear();
    } else {
      values.removeWhere((key, _) => allowList.contains(key));
    }
  }
}

Widget _app(Widget home, {Locale? locale, ThemeData? theme}) => MaterialApp(
  locale: locale,
  theme: theme,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

ReviewQueueState<Int64> _state(
  int id, {
  required ReviewQueueKind queue,
  String? questionHtml,
  String? answerHtml,
}) => ReviewQueueState<Int64>(
  card: ReviewCard(
    id: id,
    questionHtml: questionHtml ?? '<p>Question $id</p>',
    answerHtml: answerHtml ?? '<p>Answer $id</p>',
  ),
  schedulingSnapshot: Int64(id),
  counts: const ReviewQueueCounts(newCount: 3, learnCount: 2, reviewCount: 1),
  activeQueue: queue,
);

final class _FakeReviewScheduler extends ChangeNotifier
    implements
        ReviewScheduler<Int64>,
        ReviewerAnswerTimerSource,
        AutoAdvanceSettingsAdapter<Int64>,
        ReviewerCardBurySource,
        ReviewerCollectionActionSource,
        ReviewerPostFinishHistorySource,
        ReviewerAudioSource {
  _FakeReviewScheduler(this.states);
  @override
  bool supportsPostFinishHistory = false;

  final List<ReviewQueueState<Int64>> states;
  final answers = <(Int64, ReviewRating)>[];
  final buriedCards = <Int64>[];
  final suspendedCards = <Int64>[];
  final suspendedNotes = <Int64>[];
  final markedCards = <Int64>[];
  final setFlags = <(Int64, PreviewerFlag)>[];
  final toggledFlags = <(Int64, PreviewerFlag)>[];
  final undoneAtCards = <Int64>[];
  final redoneAtCards = <Int64>[];
  bool failNextFlagWrite = false;
  final audioLinks = <String>[];
  int replayVisibleSideCalls = 0;
  int currentStateCalls = 0;
  int _index = 0;
  bool failAnswer = false;
  bool failNextQueueRead = false;
  Completer<void>? answerGate;
  Completer<void>? queueStateGate;
  ReviewQueueState<Int64>? _current;
  bool enableTimer = false;
  int Function() timerNow = () => 0;
  ReviewerAnswerTimer? _timer;
  bool timerDisposed = false;
  bool autoPlayQuestionAudio = false;
  bool _playingAudio = false;
  Object? audioFailure;
  bool _failAudioCompletionRead = false;
  Completer<void> _audioComplete = Completer<void>()..complete();
  AutoAdvanceSettings autoAdvanceSettings = const AutoAdvanceSettings(
    questionAction: QuestionAction.showAnswer,
    answerAction: AnswerAction.buryCard,
    durationToShowQuestionFor: Duration.zero,
    durationToShowAnswerFor: Duration.zero,
    waitForAudio: false,
  );
  final settingsCardIds = <Int64>[];
  bool failNextSettingsLoad = false;
  Int64? delayedSettingsCardId;
  Completer<AutoAdvanceSettings>? delayedSettingsGate;
  Completer<void>? delayedSettingsStarted;

  @override
  Future<AutoAdvanceSettings> loadForCard(Int64 card) async {
    settingsCardIds.add(card);
    if (card == Int64.ZERO) {
      throw StateError('the placeholder card must not be loaded');
    }
    if (failNextSettingsLoad) {
      failNextSettingsLoad = false;
      throw StateError('Auto Advance settings read failed');
    }
    if (card == delayedSettingsCardId) {
      delayedSettingsStarted?.complete();
      return delayedSettingsGate!.future;
    }
    return autoAdvanceSettings;
  }

  @override
  Future<void> buryReviewCard(Int64 cardId) async {
    buriedCards.add(cardId);
  }

  @override
  Future<void> suspendReviewCard(Int64 cardId) async {
    suspendedCards.add(cardId);
  }

  @override
  Future<void> suspendReviewNoteForCard(Int64 cardId) async {
    suspendedNotes.add(cardId);
  }

  @override
  Future<void> toggleReviewMark(Int64 cardId) async {
    markedCards.add(cardId);
  }

  @override
  Future<void> setReviewFlag(Int64 cardId, PreviewerFlag flag) async {
    if (failNextFlagWrite) {
      failNextFlagWrite = false;
      throw StateError('flag write failed');
    }
    setFlags.add((cardId, flag));
  }

  @override
  Future<void> toggleReviewFlag(Int64 cardId, PreviewerFlag flag) async {
    toggledFlags.add((cardId, flag));
  }

  @override
  Future<void> undoReviewerAction(Int64 currentCardId) async {
    undoneAtCards.add(currentCardId);
    if (supportsPostFinishHistory) _index = 0;
  }

  @override
  Future<void> redoReviewerAction(Int64 currentCardId) async {
    redoneAtCards.add(currentCardId);
  }

  @override
  bool get isPlayingAudio => _playingAudio;

  @override
  Object? get audioError => audioFailure;

  @override
  @override
  Future<void> get audioPlaybackComplete {
    if (_failAudioCompletionRead) {
      _failAudioCompletionRead = false;
      return Future<void>.error(StateError('audio completion failed'));
    }
    return _audioComplete.future;
  }

  @override
  bool hasAudioOnSide({required bool showingAnswer}) => true;

  @override
  void configureCardAudio({
    required ReviewerCardAudioContent question,
    required ReviewerCardAudioContent answer,
    required bool autoplay,
    required bool replayQuestionOnAnswer,
  }) {}

  @override
  void onQuestionDisplayed() {
    if (!autoPlayQuestionAudio) return;
    startAudio();
  }

  @override
  void onAnswerDisplayed() {}

  @override
  Future<void> replayVisibleSide({required bool showingAnswer}) async {
    replayVisibleSideCalls++;
  }

  @override
  Future<void> playAudioLink(String url) async => audioLinks.add(url);

  @override
  void clearAudioError() {
    audioFailure = null;
    notifyListeners();
  }

  @override
  Future<void> disposeAudio() async {
    completeAudio();
  }

  void completeAudio() {
    _playingAudio = false;
    if (!_audioComplete.isCompleted) _audioComplete.complete();
    notifyListeners();
  }

  void startAudio({bool failCompletionRead = false}) {
    _playingAudio = true;
    _failAudioCompletionRead = failCompletionRead;
    _audioComplete = Completer<void>();
    notifyListeners();
  }

  @override
  bool get hasVisibleAnswerTimer => _timer?.isVisible ?? false;

  @override
  int get answerTimerElapsedMilliseconds => _timer?.elapsedMilliseconds ?? 0;

  @override
  int get answerTimerDisplayElapsedMilliseconds =>
      _timer?.displayElapsedMilliseconds ?? 0;

  bool _lifecyclePaused = false;

  @override
  void pauseAnswerTimer() {
    _lifecyclePaused = true;
    _timer?.pause();
  }

  @override
  void resumeAnswerTimer() {
    _lifecyclePaused = false;
    _timer?.resume();
  }

  @override
  void onReviewerAnswerShown() {}

  @override
  void disposeAnswerTimer() {
    _timer?.stop();
    _timer = null;
    timerDisposed = true;
  }

  @override
  Future<ReviewQueueState<Int64>?> currentQueueState() async {
    currentStateCalls++;
    if (failNextQueueRead) {
      failNextQueueRead = false;
      throw StateError('queue reload failed');
    }
    await queueStateGate?.future;
    if (_index >= states.length) return null;
    _timer = ReviewerAnswerTimer(timeNow: timerNow)
      ..configureForCard(showTimer: enableTimer, limitMilliseconds: 120000);
    if (_lifecyclePaused) _timer!.pause();
    timerDisposed = false;
    return _current = states[_index++];
  }

  @override
  Future<ReviewQueueState<Int64>?> waitForCurrentCardStateMutation() async =>
      _current;

  @override
  Future<void> answerCard(
    ReviewQueueState<Int64> state,
    ReviewRating rating,
  ) async {
    _timer?.stop();
    if (failAnswer) throw StateError('answer persistence failed');
    answers.add((state.schedulingSnapshot, rating));
    await answerGate?.future;
  }
}

final class _ReviewerTestCoreBackend implements CoreBackendTransport {
  @override
  Future<Uint8List> runServiceMethod(
    int serviceId,
    int methodId,
    Uint8List protobufRequest, {
    bool allowConcurrent = false,
  }) async => Uint8List(0);

  @override
  Future<Uint8List> runDbCommand(Uint8List jsonRequest) async => Uint8List(0);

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
