/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io' as io;
import 'dart:typed_data';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/reviewer_card_audio.dart';
import 'package:anki_app/reviewer_link_policy.dart';
import 'package:anki_app/reviewer_screen.dart';
import 'package:anki_app/reviewer_session_controller.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as backend;
import 'package:anki_backend_protocol/anki/backend.pb.dart' show BackendInit;
import 'package:anki_backend_protocol/anki/media.pb.dart' as media;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart'
    show DirectoryCollectionMediaStorage;
// Read-only physical observer, after runtime close.
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:anki_dart/anki_dart.dart'
    show
        ReviewCard,
        ReviewQueueCounts,
        ReviewQueueKind,
        ReviewQueueState,
        ReviewRating,
        ReviewScheduler,
        ReviewSessionPhase;
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_html/flutter_html.dart' show Html;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;

const _profile = ProfileId.defaultId;
const _url = 'https://example.invalid/path?q=fixture#part';
const _other = 'http://example.invalid/other';
const _answerUrl = 'https://example.invalid/answer';
final _wave = Uint8List.fromList([
  82,
  73,
  70,
  70,
  38,
  0,
  0,
  0,
  87,
  65,
  86,
  69,
  102,
  109,
  116,
  32,
  16,
  0,
  0,
  0,
  1,
  0,
  1,
  0,
  64,
  31,
  0,
  0,
  128,
  62,
  0,
  0,
  2,
  0,
  16,
  0,
  100,
  97,
  116,
  97,
  2,
  0,
  0,
  0,
  0,
  0,
]);

String _front() =>
    '''
<p><a href="$_url">Open fixture link</a></p>
<p><a href="$_other">Other fixture link</a></p>
<p><a href="#destination">Jump to destination</a></p>
<p><a href="#not-on-card">Missing anchor</a></p>
<p><a href="javascript:alert(1)">Script link</a></p>
<p><a href="file:///tmp/not-opened">File link</a></p>
<p><a href="https://user@example.invalid/">User info link</a></p>
<p><a href="unsupported:thing">Unknown link</a></p>
<p><a href="../relative">Relative link</a></p>
<p><a href="DaTa:text/html,ignored">Data link</a></p>
<p><a href="intent://ignored">Intent link</a></p>
<p><a href="#duplicate">Duplicate anchor</a></p>
<p>[sound:link.wav]</p>
${List.generate(35, (i) => '<p>Spacer $i</p>').join()}
<div id="destination"><p>Anchor destination</p></div>
<div id="duplicate">Duplicate target A</div>
<div id="duplicate">Duplicate target B</div>
''';

const _back = '<p><a href="$_answerUrl">Answer fixture link</a></p>';

final class _LinkAudioPlayer implements ReviewerAudioPlayer {
  final plays = <(List<int>, String)>[];
  @override
  Future<void> play(Uint8List bytes, String mimeType) async {
    plays.add((bytes.toList(), mimeType));
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> dispose() async {}
}

final class _LaunchBoundary {
  final calls = <Uri>[];
  Completer<bool>? hold;
  bool fail = false;

  Future<bool> call(Uri uri) {
    calls.add(uri);
    if (fail) throw StateError('Controlled external handoff failure');
    return hold?.future ?? Future<bool>.value(true);
  }
}

final class _ExportGate {
  final entered = Completer<void>();
  final release = Completer<void>();
}

final class _ExportTransport implements CoreBackendTransport {
  _ExportTransport(this.native);
  final NativeCoreBackendTransport native;
  _ExportGate? gate;
  int forwardedExports = 0;

  @override
  Future<Uint8List> runServiceMethod(
    int service,
    int method,
    Uint8List request, {
    bool allowConcurrent = false,
  }) async {
    final export =
        service == CoreServiceMethod.backendImportExportService &&
        method == CoreServiceMethod.exportCollectionPackage;
    if (export) {
      final held = gate;
      gate = null;
      if (held != null) {
        held.entered.complete();
        await held.release.future;
      }
      forwardedExports++;
    }
    return native.runServiceMethod(
      service,
      method,
      request,
      allowConcurrent: allowConcurrent,
    );
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List request) =>
      native.runDbCommand(request);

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

final class _Fixture {
  _Fixture(this.directory, this.core);
  final io.Directory directory;
  final bool core;
  _ExportTransport? transport;
  String get path => '${directory.path}/collection.anki2';
  io.Directory get mediaDirectory => io.Directory('${directory.path}/media');

  CollectionRuntime createRuntime() => core
      ? CollectionRuntime(
          locationForProfile: (_) async => path,
          coreOwnsCollection: true,
          createCoreBackend: (_) async {
            final native = await NativeCoreBackendTransport.open(
              initRequest: BackendInit().writeToBuffer(),
            );
            return transport = _ExportTransport(native);
          },
          openCoreCollectionForProfile: (_, backend, location) async {
            await mediaDirectory.create(recursive: true);
            await backend.openCollection(
              collectionPath: location,
              mediaFolderPath: mediaDirectory.path,
              mediaDbPath: '${directory.path}/media.db',
            );
          },
        )
      : CollectionRuntime(
          locationForProfile: (_) async => path,
          createDriver: () async => CollectionSqliteDriver(
            openDatabase: (location) => sqlite.sqlite3.open(location),
            mediaStorage: DirectoryCollectionMediaStorage(mediaDirectory),
          ),
        );

  Future<void> open(CollectionRuntime runtime) async {
    if (core) {
      await runtime.openCore(_profile);
    } else {
      await runtime.openOrCreate(
        _profile,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
    }
  }

  Future<void> seed(CollectionRuntime runtime) async {
    await mediaDirectory.create(recursive: true);
    if (core) {
      final api = CoreCollectionServices(runtime.runCoreServiceMethod);
      final type = (await api.defaultsForAdding()).notetypeId;
      final note = await api.newNote(type);
      note.fields[0] = _front();
      note.fields[1] = _back;
      await api.addNote(notes.AddNoteRequest(note: note, deckId: Int64.ONE));
      final receipt = await api.addMediaFile(
        media.AddMediaFileRequest(desiredName: 'link.wav', data: _wave),
      );
      expect(receipt.val, 'link.wav');
    } else {
      final storage = runtime.storage!;
      final type = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((type) => type.name == 'Basic');
      final note = backend.Note.newNote(type, randomU64: () => BigInt.from(57))
        ..setField(0, _front())
        ..setField(1, _back);
      note.prepareForUpdate(type, normalizeText: false);
      await storage.addNoteToDeck(note, Int64.ONE);
      await io.File('${mediaDirectory.path}/link.wav').writeAsBytes(_wave);
    }
    await runtime.flushPendingWrites();
  }

  Map<String, List<List<Object?>>> snapshot() {
    final db = sqlite.sqlite3.open(path, mode: sqlite.OpenMode.readOnly);
    try {
      registerUnicaseCollation(db);
      return {
        for (final (table, order) in [
          ('notes', 'id'),
          ('cards', 'id'),
          ('revlog', 'id'),
          ('graves', 'oid,type,usn'),
          ('notetypes', 'id'),
          ('fields', 'ntid,ord'),
          ('templates', 'ntid,ord'),
          ('decks', 'id'),
          ('deck_config', 'id'),
          ('tags', 'tag'),
          ('col', 'id'),
          ('config', 'key'),
        ])
          table: [
            for (final row in db.select(
              table == 'notes'
                  ? 'SELECT *,hex(flds),hex(sfld) FROM notes ORDER BY $order'
                  : 'SELECT * FROM $table ORDER BY $order',
            ))
              row.values.toList(),
          ],
      };
    } finally {
      db.close();
    }
  }

  Map<String, List<int>> mediaSnapshot() => {
    for (final file in mediaDirectory.listSync().whereType<io.File>())
      file.uri.pathSegments.last: file.readAsBytesSync(),
  };
}

// Synthetic queue only for the exact card-identity race, with an explicit
// testing admission. Actual storage/owner/HTML paths are tested below.
final class _TwoCardScheduler implements ReviewScheduler<Int64> {
  final ratings = <(Int64, ReviewRating)>[];
  int _next = 0;
  ReviewQueueState<Int64>? _current;

  @override
  Future<ReviewQueueState<Int64>?> currentQueueState() async {
    if (_next == 2) return _current = null;
    final id = ++_next;
    return _current = ReviewQueueState<Int64>(
      card: ReviewCard(
        id: id,
        questionHtml:
            '<style>@media screen and (max-width: 500px){.wide-only{display:none}}</style><p class="wide-only">Viewport-only marker</p><p><a href="$_url">Question link $id</a></p>',
        answerHtml: '<p><a href="$_answerUrl">Answer link $id</a></p>',
      ),
      schedulingSnapshot: Int64(id),
      counts: const ReviewQueueCounts(
        newCount: 2,
        learnCount: 0,
        reviewCount: 0,
      ),
      activeQueue: ReviewQueueKind.newCards,
    );
  }

  @override
  Future<ReviewQueueState<Int64>?> waitForCurrentCardStateMutation() async =>
      _current;

  @override
  Future<void> answerCard(
    ReviewQueueState<Int64> state,
    ReviewRating rating,
  ) async {
    ratings.add((state.schedulingSnapshot, rating));
  }
}

class _Harness {
  _Harness(this.tester);
  final WidgetTester tester;
  final pending = <Object>{};

  Future<T> real<T extends Object>(
    String label,
    Future<T> Function() work,
  ) async {
    final token = Object();
    pending.add(token);
    const limit = Duration(seconds: 20);
    final clock = Stopwatch()..start();
    Future<void>? receipt;
    T? result;
    (Object, StackTrace)? failure;
    var settled = false;
    void settle() {
      settled = true;
      pending.remove(token);
    }

    final admitted = await tester.runAsync(() async {
      receipt = Future<T>.sync(work).then<void>(
        (value) {
          result = value;
          settle();
        },
        onError: (Object error, StackTrace stack) {
          failure = (error, stack);
          settle();
        },
      );
      return true;
    });
    if (admitted != true) {
      throw tester.takeException() ??
          StateError('Incomplete admission: $label');
    }
    while (!settled && clock.elapsed < limit) {
      await tester.pump(const Duration(milliseconds: 32));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 16)),
      );
    }
    if (!settled) throw StateError('Incomplete actual receipt: $label');
    final remaining = limit - clock.elapsed;
    final joined = await tester.runAsync(() async {
      await receipt!.timeout(remaining.isNegative ? Duration.zero : remaining);
      return true;
    });
    if (joined != true) {
      throw tester.takeException() ?? StateError('Incomplete join: $label');
    }
    if (failure case final error?) {
      Error.throwWithStackTrace(error.$1, error.$2);
    }
    return result!;
  }

  Future<void> action(String label, Future<void> Function() work) async {
    await real(label, () async {
      await work();
      return true;
    });
  }

  Future<void> until(String label, bool Function() ready) async {
    final clock = Stopwatch()..start();
    while (!ready() && clock.elapsed < const Duration(seconds: 12)) {
      await tester.pump(const Duration(milliseconds: 32));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 16)),
      );
    }
    expect(ready(), isTrue, reason: label);
    await tester.pump();
  }

  Finder text(String value) => find.text(value, findRichText: true);
  Finder get confirm => find.byKey(const ValueKey('reviewer-link-confirm'));
  Finder get scroll => find.byKey(const ValueKey('review-scroll'));

  Future<void> tapText(String label) async {
    final target = text(label);
    expect(target, findsOneWidget);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    expect(target.hitTestable(), findsOneWidget);
    // A RichText may occupy the entire row even though only its link span
    // receives taps. Hit the real selected text box, not empty row space.
    final paragraph = tester.renderObject<RenderParagraph>(target);
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: label.length),
    );
    expect(boxes, isNotEmpty);
    final point = paragraph.localToGlobal(boxes.first.toRect().center);
    expect(tester.getRect(scroll).contains(point), isTrue);
    await tester.tapAt(point);
    await tester.pumpAndSettle();
  }

  Future<void> tapConfirm() async {
    expect(confirm.hitTestable(), findsOneWidget);
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
  }

  Future<void> prompt(String label, String url) async {
    await tapText(label);
    await until(
      'actual link confirmation',
      () => confirm.evaluate().isNotEmpty,
    );
    expect(find.text('Open external link?'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is SelectableText && widget.data == url,
      ),
      findsOneWidget,
    );
  }

  Future<void> unmount() async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  }

  Future<void> mount(
    CollectionReviewerSessionController controller,
    _LaunchBoundary launcher,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ReviewerScreen(
          controller: controller,
          profileId: _profile.value,
          selectedStudyDeckId: Int64.ONE,
          linkLauncher: launcher.call,
          whiteboardPreferences: ReviewerWhiteboardPreferences(
            read: (_) async => false,
            write: (_, _) async {},
          ),
          toggleWakeLock: (_) async {},
        ),
      ),
    );
    await until('reviewer start settled', () => !controller.isBusy);
    await tester.pumpAndSettle();
  }

  ScrollController scrollController() =>
      tester.widget<SingleChildScrollView>(scroll).controller!;
}

void main() {
  test('reviewer link policy allows only exact anchors, audio and safe absolute web targets', () {
    expect(classifyReviewerLink('playsound:q:0').kind, ReviewerLinkKind.audio);
    expect(classifyReviewerLink('#a').fragment, 'a');
    expect(classifyReviewerLink('#a%20b').fragment, 'a%20b');
    for (final url in [
      _url,
      _other,
      'HTTPS://example.invalid/a',
      'https://[2001:db8::1]:443/path',
      'https://example.invalid/中文',
      'http://127.0.0.1/path',
    ]) {
      final target = classifyReviewerLink(url);
      expect(target.kind, ReviewerLinkKind.external, reason: url);
      expect(target.uri, Uri.parse(url));
    }
    for (final url in <String?>[
      null,
      '',
      '#',
      ' javascript:foo',
      'JaVaScRiPt:foo',
      'file:///tmp/x',
      'data:text/html,foo',
      'intent://x',
      'android-app://x',
      'mailto:x',
      'unknown:x',
      '//example.invalid',
      'relative',
      'https:example.invalid',
      'http://',
      'https://user@example.invalid/',
      'https://@example.invalid/',
      'https://example.invalid:0',
      'https://example.invalid:65536',
      'https://example.invalid:',
      'https://a..b/',
      'https://-host.invalid/',
      'https://example.invalid/%0a',
      'https://example.invalid/%5C',
      'https://example.invalid/%zz',
      'https://example.invalid/a b',
      'https://example.invalid\\evil',
      'https://例子.invalid/',
      'https://exam%70le.invalid/',
      'https://example.invalid/\u202e',
      'https://0x7f000001/',
      'https://127.1/',
      'https://0177.0.0.1/',
      'https://999.0.0.1/',
    ]) {
      expect(
        classifyReviewerLink(url).kind,
        ReviewerLinkKind.blocked,
        reason: url,
      );
    }
  });

  testWidgets(
    'old exact card confirmation cannot launch on a new displayed card',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final previous = SharedPreferencesAsyncPlatform.instance;
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
      final scheduler = _TwoCardScheduler();
      final controller = ReviewSessionControllerAdapter(scheduler);
      final launcher = _LaunchBoundary();
      final h = _Harness(tester);
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(900, 1050);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      void assertViewport(Size expected, {required bool marker}) {
        final html = find.descendant(
          of: find.byType(ReviewerScreen),
          matching: find.byType(Html),
        );
        expect(html, findsOneWidget);
        expect(MediaQuery.sizeOf(tester.element(html)), expected);
        expect(
          tester.widget<Html>(html).data,
          marker
              ? contains('Viewport-only marker')
              : isNot(contains('Viewport-only marker')),
        );
      }

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReviewerScreen(
            controller: controller,
            linkLauncher: launcher.call,
            testLinkOwnerCurrent: () => true,
            toggleWakeLock: (_) async {},
            whiteboardPreferences: ReviewerWhiteboardPreferences(
              read: (_) async => false,
              write: (_, _) async {},
            ),
          ),
        ),
      );
      await h.until('synthetic first card', () => controller.current != null);
      await tester.pumpAndSettle();
      final sameCard = controller.current!.card;
      expect(h.text('Viewport-only marker'), findsOneWidget);
      assertViewport(const Size(900, 1050), marker: true);
      await h.prompt('Question link 1', _url);
      final staleContentConfirm = tester
          .widget<FilledButton>(h.confirm)
          .onPressed!;
      tester.view.physicalSize = const Size(360, 640);
      await h.until(
        'rendered HTML changed on the same card',
        () =>
            h.text('Viewport-only marker').evaluate().isEmpty &&
            h.confirm.evaluate().isEmpty,
      );
      assertViewport(const Size(360, 640), marker: false);
      expect(controller.current!.card, same(sameCard));
      expect(controller.phase, ReviewSessionPhase.question);
      staleContentConfirm();
      await tester.pumpAndSettle();
      expect(launcher.calls, isEmpty);
      expect(scheduler.ratings, isEmpty);
      tester.view.physicalSize = const Size(900, 1050);
      await tester.pumpAndSettle();
      expect(h.text('Viewport-only marker'), findsOneWidget);
      assertViewport(const Size(900, 1050), marker: true);
      await controller.showAnswer();
      await tester.pumpAndSettle();
      await h.prompt('Answer link 1', _answerUrl);
      final stale = tester.widget<FilledButton>(h.confirm).onPressed!;
      await controller.answerCard(ReviewRating.good);
      await h.until(
        'new actual displayed card',
        () =>
            controller.current?.schedulingSnapshot == Int64(2) &&
            h.confirm.evaluate().isEmpty,
      );
      stale();
      await tester.pumpAndSettle();
      expect(launcher.calls, isEmpty);
      expect(scheduler.ratings, [(Int64.ONE, ReviewRating.good)]);
      await h.prompt('Question link 2', _url);
      await h.tapConfirm();
      expect(launcher.calls, [Uri.parse(_url)]);
      expect(scheduler.ratings, [(Int64.ONE, ReviewRating.good)]);
      expect(controller.phase, ReviewSessionPhase.question);
      await h.unmount();
    },
  );

  for (final native in [false, true]) {
    testWidgets(
      'actual ${native ? "Core" : "SQLite"} reviewer anchors and explicit external handoff are read-only',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final previous = SharedPreferencesAsyncPlatform.instance;
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
        await tester.binding.setSurfaceSize(const Size(900, 1050));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final h = _Harness(tester);
        final directory = io.Directory.systemTemp.createTempSync(
          'anki-real-review-links-',
        );
        final fixture = _Fixture(directory, native);
        final launcher = _LaunchBoundary();
        final audio = _LinkAudioPlayer();
        late CollectionRuntime runtime;
        var created = false;
        late Map<String, List<List<Object?>>> baseline;
        late Map<String, List<int>> baselineMedia;
        try {
          await h.action('actual collection seed', () async {
            runtime = fixture.createRuntime();
            created = true;
            await fixture.open(runtime);
            await fixture.seed(runtime);
            await runtime.close();
            baseline = fixture.snapshot();
            baselineMedia = fixture.mediaSnapshot();
            await fixture.open(runtime);
          });
          // Establish ordinary scheduler/UI housekeeping independently, before
          // the link-only baseline. No link or rating action occurs here.
          final warm = await h.real(
            'admit ordinary baseline reviewer',
            () async => CollectionReviewerSessionController(
              runtime,
              Int64.ONE,
              audioPlayer: _LinkAudioPlayer(),
            ),
          );
          await h.mount(warm, launcher);
          await h.until(
            'ordinary baseline question',
            () => h.text('Open fixture link').evaluate().isNotEmpty,
          );
          expect(launcher.calls, isEmpty);
          await h.unmount();
          await h.action('baseline after normal reviewer admission', () async {
            await runtime.close();
            final after = fixture.snapshot();
            for (final table in ['notes', 'cards', 'revlog', 'graves']) {
              expect(after[table], baseline[table], reason: table);
            }
            expect(fixture.mediaSnapshot(), baselineMedia);
            baseline = after;
            await fixture.open(runtime);
          });
          final controller = await h.real(
            'admit actual reviewer',
            () async => CollectionReviewerSessionController(
              runtime,
              Int64.ONE,
              audioPlayer: audio,
            ),
          );
          expect(
            controller.isLinkNavigationOwnerCurrent(_profile.value),
            isTrue,
          );
          await h.mount(controller, launcher);
          await h.until(
            'actual question',
            () => h.text('Open fixture link').evaluate().isNotEmpty,
          );
          final originalCard = controller.current!.card;
          final originalId = controller.current!.schedulingSnapshot;
          void sameQuestion() {
            expect(controller.phase, ReviewSessionPhase.question);
            expect(controller.current!.card, same(originalCard));
            expect(controller.current!.schedulingSnapshot, originalId);
          }

          expect(launcher.calls, isEmpty);
          await h.prompt('Open fixture link', _url);
          expect(launcher.calls, isEmpty);
          final cancel = find.widgetWithText(TextButton, 'Cancel');
          expect(cancel.hitTestable(), findsOneWidget);
          await tester.tap(cancel);
          await tester.pumpAndSettle();
          expect(h.confirm, findsNothing);
          expect(launcher.calls, isEmpty);
          sameQuestion();

          await h.prompt('Open fixture link', _url);
          final coveredConfirm = tester
              .widget<FilledButton>(h.confirm)
              .onPressed!;
          final navigator = Navigator.of(
            tester.element(find.byType(ReviewerScreen)),
          );
          final cover = MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Cover route')),
          );
          unawaited(navigator.push(cover));
          await tester.pumpAndSettle();
          expect(find.text('Cover route'), findsOneWidget);
          coveredConfirm();
          await tester.pump();
          expect(launcher.calls, isEmpty);
          navigator.removeRoute(cover);
          await tester.pumpAndSettle();
          expect(h.confirm, findsOneWidget);
          await tester.binding.setSurfaceSize(const Size(360, 640));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(h.confirm.hitTestable(), findsOneWidget);
          await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
          await tester.pumpAndSettle();
          expect(h.confirm, findsNothing);
          expect(launcher.calls, isEmpty);
          await tester.binding.setSurfaceSize(const Size(900, 1050));
          await tester.pumpAndSettle();

          await h.prompt('Open fixture link', _url);
          // Cancel receives initial keyboard focus; Tab reaches the explicitly
          // labelled affirmative control and Enter activates the real button.
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pumpAndSettle();
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(h.confirm, findsNothing);
          expect(launcher.calls, [Uri.parse(_url)]);
          sameQuestion();

          launcher.hold = Completer<bool>();
          await h.prompt('Other fixture link', _other);
          final originalConfirm = tester
              .widget<FilledButton>(h.confirm)
              .onPressed!;
          await h.tapConfirm();
          originalConfirm();
          await tester.pump();
          expect(launcher.calls, [Uri.parse(_url), Uri.parse(_other)]);
          await h.tapText('Open fixture link');
          expect(h.confirm, findsNothing);
          launcher.hold!.complete(false);
          launcher.hold = null;
          await tester.pumpAndSettle();
          expect(find.text('Unable to open this link.'), findsOneWidget);
          sameQuestion();
          ScaffoldMessenger.of(tester.element(find.byType(ReviewerScreen)))
              .hideCurrentSnackBar();
          await tester.pumpAndSettle();

          launcher.fail = true;
          await h.prompt('Open fixture link', _url);
          await h.tapConfirm();
          expect(launcher.calls.length, 3);
          expect(find.text('Unable to open this link.'), findsOneWidget);
          launcher.fail = false;
          ScaffoldMessenger.of(tester.element(find.byType(ReviewerScreen)))
              .hideCurrentSnackBar();
          await tester.pumpAndSettle();

          for (final label in [
            'Script link',
            'File link',
            'User info link',
            'Unknown link',
            'Relative link',
            'Data link',
            'Intent link',
          ]) {
            await h.tapText(label);
            expect(
              find.text('This link is not supported in the reviewer.'),
              findsOneWidget,
            );
            expect(h.confirm, findsNothing);
            expect(launcher.calls.length, 3);
            sameQuestion();
            ScaffoldMessenger.of(tester.element(find.byType(ReviewerScreen)))
                .hideCurrentSnackBar();
            await tester.pumpAndSettle();
          }
          for (final label in ['Missing anchor', 'Duplicate anchor']) {
            await h.tapText(label);
            expect(
              find.text('The target anchor is unavailable on this card.'),
              findsOneWidget,
            );
            expect(launcher.calls.length, 3);
            sameQuestion();
            ScaffoldMessenger.of(tester.element(find.byType(ReviewerScreen)))
                .hideCurrentSnackBar();
            await tester.pumpAndSettle();
          }

          // Real audio source and saved WAV bytes; only the device player is a
          // test boundary. Autoplay, if enabled, is accounted for before the tap.
          final beforeAudio = audio.plays.length;
          await h.tapText('▶');
          await h.until(
            'actual playsound dispatched once',
            () => audio.plays.length > beforeAudio,
          );
          expect(audio.plays.length, beforeAudio + 1);
          expect(audio.plays.last.$1, _wave);
          expect(launcher.calls.length, 3);
          sameQuestion();

          h.scrollController().jumpTo(0);
          await tester.pumpAndSettle();
          final beforeOffset = h.scrollController().offset;
          await h.tapText('Jump to destination');
          await h.until(
            'actual anchor scroll',
            () => h.scrollController().offset > beforeOffset,
          );
          expect(h.text('Anchor destination').hitTestable(), findsOneWidget);
          expect(launcher.calls.length, 3);
          sameQuestion();

          h.scrollController().jumpTo(0);
          await tester.pumpAndSettle();
          await h.prompt('Open fixture link', _url);
          final stale = tester.widget<FilledButton>(h.confirm).onPressed!;
          await h.action(
            'explicit question to answer transition',
            controller.showAnswer,
          );
          await h.until(
            'stale phase dialog withdrawn',
            () => h.confirm.evaluate().isEmpty,
          );
          stale();
          await tester.pumpAndSettle();
          expect(launcher.calls.length, 3);
          expect(controller.phase, ReviewSessionPhase.answer);
          expect(controller.current!.schedulingSnapshot, originalId);
          await h.prompt('Answer fixture link', _answerUrl);
          await h.tapConfirm();
          expect(launcher.calls.last, Uri.parse(_answerUrl));
          expect(launcher.calls.length, 4);
          expect(controller.phase, ReviewSessionPhase.answer);
          launcher.hold = Completer<bool>();
          await h.prompt('Answer fixture link', _answerUrl);
          await h.tapConfirm();
          expect(launcher.calls.length, 5);
          final oldLaunch = launcher.hold!;
          await h.unmount();
          oldLaunch.complete(false);
          launcher.hold = null;
          await tester.pump();
          await h.action('actual read-only cold snapshot', () async {
            await runtime.close();
            expect(fixture.snapshot(), baseline);
            expect(fixture.mediaSnapshot(), baselineMedia);
            await fixture.open(runtime);
          });
          final reopened = await h.real(
            'fresh cold owner',
            () async => CollectionReviewerSessionController(
              runtime,
              Int64.ONE,
              audioPlayer: _LinkAudioPlayer(),
            ),
          );
          await h.mount(reopened, launcher);
          expect(find.text('Unable to open this link.'), findsNothing);
          await h.prompt('Open fixture link', _url);
          await h.tapConfirm();
          expect(launcher.calls.length, 6);
          await h.unmount();
          await h.action('second exact cold snapshot', () async {
            await runtime.close();
            expect(fixture.snapshot(), baseline);
            expect(fixture.mediaSnapshot(), baselineMedia);
          });
        } finally {
          if (launcher.hold case final gate?) {
            if (!gate.isCompleted) gate.complete(false);
          }
          await h.unmount();
          if (created && h.pending.isEmpty) {
            await h.action('close disposable collection', runtime.close);
            directory.deleteSync(recursive: true);
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }

  for (final native in [false, true]) {
    testWidgets(
      'actual ${native ? "Core replacement" : "SQLite ABA"} invalidates external link owner and stale prompt',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final previous = SharedPreferencesAsyncPlatform.instance;
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        addTearDown(() => SharedPreferencesAsyncPlatform.instance = previous);
        await tester.binding.setSurfaceSize(const Size(900, 1050));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final h = _Harness(tester);
        final directory = io.Directory.systemTemp.createTempSync(
          'anki-review-link-owner-',
        );
        final fixture = _Fixture(directory, native);
        final launcher = _LaunchBoundary();
        late CollectionRuntime runtime;
        CollectionReviewerSessionController? unmountedOld;
        var created = false;
        late Map<String, List<List<Object?>>> baseline;
        late Map<String, List<int>> baselineMedia;

        _ExportGate? outstandingGate;
        Future<void>? outstandingRotation;
        (Object, StackTrace)? rotationFailure;
        Future<void> rotate({Future<void> Function()? persist}) async {
          if (native) {
            final owner = runtime.coreBackend;
            final lifecycle = runtime.pendingCollectionLifecycle;
            final epoch = runtime.coreAdvisoryEpoch;
            final result = await CoreCollectionFlows(runtime)
                .exportCollectionPackage(includeMedia: true, legacy: false);
            expect(result, isNotEmpty);
            expect(runtime.coreBackend, same(owner));
            expect(runtime.pendingCollectionLifecycle, same(lifecycle));
            expect(runtime.coreAdvisoryEpoch, isNot(same(epoch)));
          } else {
            final epoch = runtime.sqliteViewEpoch;
            final storage = runtime.storage;
            await runtime.switchProfile(_profile, persist ?? () async {});
            await fixture.open(runtime);
            expect(runtime.sqliteViewEpoch, isNot(same(epoch)));
            // Same profile retains the real storage handle. The old scheduler
            // can still render a card, but the link admission cannot be reborn.
            expect(runtime.storage, same(storage));
          }
        }

        Future<void> finishRotation() async {
          final rotation = outstandingRotation;
          if (rotation == null) return;
          final held = outstandingGate!;
          if (!held.release.isCompleted) held.release.complete();
          await h.action('join actual owner transition receipt', () async {
            await rotation;
            if (rotationFailure case final error?) {
              Error.throwWithStackTrace(error.$1, error.$2);
            }
          });
          outstandingRotation = null;
          outstandingGate = null;
        }

        Future<CollectionReviewerSessionController> newController() async =>
            CollectionReviewerSessionController(
              runtime,
              Int64.ONE,
              audioPlayer: _LinkAudioPlayer(),
            );

        try {
          await h.action('seed disposable owner', () async {
            runtime = fixture.createRuntime();
            created = true;
            await fixture.open(runtime);
            await fixture.seed(runtime);
            await runtime.close();
            baseline = fixture.snapshot();
            baselineMedia = fixture.mediaSnapshot();
            await fixture.open(runtime);
            unmountedOld = await newController();
            expect(
              unmountedOld!.isLinkNavigationOwnerCurrent(_profile.value),
              isTrue,
            );
            await rotate();
            expect(
              unmountedOld!.isLinkNavigationOwnerCurrent(_profile.value),
              isFalse,
            );
          });
          final old = unmountedOld!;
          unmountedOld = null;
          await h.mount(old, launcher);
          // Both transitions retain the actual scheduler's collection identity;
          // require a rendered stale card and real tap, not conditional absence.
          expect(old.ownsOpenCollection, isTrue);
          await h.until(
            'actual stale first-mounted question',
            () =>
                old.current != null &&
                h.text('Open fixture link').evaluate().isNotEmpty,
          );
          expect(old.phase, ReviewSessionPhase.question);
          await h.tapText('Open fixture link');
          expect(h.confirm, findsNothing);
          expect(launcher.calls, isEmpty);
          expect(old.isLinkNavigationOwnerCurrent(_profile.value), isFalse);
          await h.unmount();

          final current = await h.real('fresh link owner', newController);
          await h.mount(current, launcher);
          await h.prompt('Open fixture link', _url);
          final staleConfirm = tester
              .widget<FilledButton>(h.confirm)
              .onPressed!;
          final gate = _ExportGate();
          outstandingGate = gate;
          final beforeExports = fixture.transport?.forwardedExports;
          await h.action('admit held actual owner transition', () async {
            if (native) fixture.transport!.gate = gate;
            final transition = native
                ? rotate()
                : rotate(
                    persist: () async {
                      gate.entered.complete();
                      await gate.release.future;
                    },
                  );
            // Handle immediately; keep actual transition and files until joined.
            outstandingRotation = transition.then<void>(
              (_) {},
              onError: (Object error, StackTrace stack) {
                rotationFailure = (error, stack);
                if (!gate.entered.isCompleted) gate.entered.complete();
              },
            );
            await gate.entered.future;
            if (rotationFailure case final error?) {
              Error.throwWithStackTrace(error.$1, error.$2);
            }
          });
          expect(gate.release.isCompleted, isFalse);
          if (native) {
            expect(runtime.coreAdvisoryReady, isFalse);
            expect(fixture.transport!.forwardedExports, beforeExports);
          } else {
            expect(runtime.sqliteViewTransitionPending, isTrue);
          }
          expect(current.isLinkNavigationOwnerCurrent(_profile.value), isFalse);
          staleConfirm();
          await tester.pumpAndSettle();
          expect(launcher.calls, isEmpty);
          await h.until(
            'old owner dialog withdrawn while held',
            () => h.confirm.evaluate().isEmpty,
          );
          await finishRotation();
          if (native) {
            expect(fixture.transport!.forwardedExports, beforeExports! + 1);
          }
          staleConfirm();
          await tester.pumpAndSettle();
          expect(launcher.calls, isEmpty);
          expect(current.isLinkNavigationOwnerCurrent(_profile.value), isFalse);
          await h.unmount();

          // Establish an exact baseline after the genuine export/transition,
          // before the fresh link-only action. Do not hide study-table changes
          // or treat export's own col/config housekeeping as a link write.
          await h.action('cold after actual owner transition', () async {
            await runtime.close();
            final after = fixture.snapshot();
            for (final table in baseline.keys.where(
              (table) => !native || (table != 'col' && table != 'config'),
            )) {
              expect(after[table], baseline[table], reason: table);
            }
            expect(fixture.mediaSnapshot(), baselineMedia);
            baseline = after;
            await fixture.open(runtime);
          });
          final fresh = await h.real(
            'fresh admitted owner after transition',
            newController,
          );
          expect(fresh.isLinkNavigationOwnerCurrent(_profile.value), isTrue);
          await h.mount(fresh, launcher);
          await h.prompt('Open fixture link', _url);
          await h.tapConfirm();
          expect(launcher.calls, [Uri.parse(_url)]);
          await h.prompt('Other fixture link', _other);
          final disposedConfirm = tester
              .widget<FilledButton>(h.confirm)
              .onPressed!;
          await h.unmount();
          disposedConfirm();
          await tester.pump();
          expect(launcher.calls, [Uri.parse(_url)]);

          await h.action(
            'actual cold source after owner transitions',
            () async {
              await runtime.close();
              expect(fixture.snapshot(), baseline);
              expect(fixture.mediaSnapshot(), baselineMedia);
            },
          );
        } finally {
          await h.unmount();
          unmountedOld?.dispose();
          final gate = outstandingGate;
          if (gate != null && !gate.release.isCompleted) {
            gate.release.complete();
          }
          if (outstandingRotation != null) {
            await finishRotation();
          }
          if (created && h.pending.isEmpty) {
            await h.action('close owner fixture', runtime.close);
            directory.deleteSync(recursive: true);
          }
        }
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }
}
