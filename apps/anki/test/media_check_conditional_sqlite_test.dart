/* Copyright (c) 2026 John Tsui
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:io';
import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/media_check_screen.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:fixnum/fixnum.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

void main() {
  testWidgets('conditional filenames in real Media Check leave data intact', (
    tester,
  ) async {
    late Directory root, live, trash;
    late CollectionRuntime runtime;
    late Database database;
    late _DirectoryTrashFixture media;
    late Map<String, List<List<Object?>>> before;
    late File protectedFile, unused, previousTrash;
    Future<void> open() async {
      media = _DirectoryTrashFixture(live, trash);
      runtime = CollectionRuntime(
        locationForProfile: (_) async => path.join(root.path, 'collection.anki2'),
        createDriver: () async => CollectionSqliteDriver(
          openDatabase: (location) => database = sqlite3.open(location),
          mediaStorage: media,
        ),
      );
      await runtime.openOrCreate(
        ProfileId.defaultId,
        callbacks: (storage) =>
            appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
      );
    }

    Map<String, List<List<Object?>>> rows() => {
      for (final table in ['notes', 'cards', 'revlog', 'templates'])
        table: [
          for (final row in database.select(
            "SELECT * FROM $table ORDER BY ${table == 'templates' ? 'ntid, ord' : 'id'}",
          ))
            row.values.toList(),
        ],
    };

    await tester.runAsync(() async {
      root = await Directory.systemTemp.createTemp('anki-conditional-media-');
      live = await Directory(path.join(root.path, 'live')).create();
      trash = await Directory(path.join(root.path, 'trash')).create();
      await open();
      addTearDown(() async {
        await runtime.close();
        await root.delete(recursive: true);
      });
      final storage = runtime.storage!;
      final stock = (await storage.getNotetypesByIds(
        await storage.getAllNotetypeIds(),
      )).firstWhere((type) => type.name == 'Basic (and reversed card)');
      final edited = (await storage.getNotetypesByIds([stock.id])).single;
      expect(edited.templates, hasLength(2));
      edited.templates[0].config
        ..qFormat = '{{#Back}}<img src="cover-{{Front}}.png">{{/Back}}'
            '{{^Back}}[sound:clip-{{Front}}.mp3]{{/Back}}'
            '{{#Back}}<img src="kept-{{Front}}.png">{{/Back}}'
        ..aFormat = '{{#Back}}[sound:unsafe-{{Front}}.mp3]{{/Back}}'
            '{{^Back}}{{#Unknown}}[sound:unknown-{{Front}}.mp3]'
            '{{/Unknown}}{{/Back}}'
        ..qFormatBrowser = ''
        ..aFormatBrowser = '';
      edited.templates[1].config
        ..qFormat = '{{#Back}}[sound:no-ordinal-{{Front}}.mp3]{{/Back}}'
        ..aFormat = 'Answer'
        ..qFormatBrowser = ''
        ..aFormatBrowser = '';
      expect(
        await storage.updateNotetypeTemplateFormats(expected: stock, edited: edited),
        isTrue,
      );
      final type = (await storage.getNotetypesByIds([stock.id])).single;
      for (final (index, front, back) in [
        (1, 'shown', 'on'),
        (2, 'quiet', '<div><br></div>'),
      ]) {
        final note = models.Note.newNote(type, randomU64: () => BigInt.from(index))
          ..setField(0, front)
          ..setField(1, back);
        note.prepareForUpdate(type, normalizeText: false);
        await storage.addNote(note);
        final cardId = await storage.addCard(models.Card.newCard(
          noteId: note.id,
          templateIdx: type.templates[0].ord ??
              (throw StateError('Missing template ordinal')),
          deckId: Int64.ONE, due: 30 + index,
        ));
        // Synthetic known Good history; no review UI is exercised.
        database.execute(
          'INSERT INTO revlog VALUES (?, ?, -1, 3, 5, 2, 2500, 100, 1)',
          [1000 + index, cardId.toInt()],
        );
      }
      protectedFile = File(path.join(live.path, 'kept-shown.png'));
      unused = File(path.join(live.path, 'candidate.png'));
      previousTrash = File(path.join(trash.path, 'previous.png'));
      await protectedFile.writeAsBytes([1, 5, 9]);
      await unused.writeAsBytes([2, 4, 6]);
      await previousTrash.writeAsBytes([3, 6, 9]);
      before = rows();
      expect(before['cards'], hasLength(2));
      expect(before['revlog'], hasLength(2));
    });

    final provider = CollectionStatisticsMediaProvider(runtime);
    Future<void> checkReport(StatisticsMediaProvider target) async {
      final report = await target.checkMedia();
      expect(report.missing, unorderedEquals(['cover-shown.png', 'clip-quiet.mp3']));
      expect(report.uncertain, isNotEmpty);
      expect(report.unused, contains('candidate.png'));
      expect(report.unused, isNot(contains('kept-shown.png')));
      expect(report.tagLocal, isNull);
      expect(report.missingMediaNotes, isEmpty);
      final version = await media.mediaVersion();
      await expectLater(
        report.moveSelected!(['candidate.png']),
        throwsA(isA<StateError>().having(
          (e) => e.message, 'message', 'Media references changed. Check media again.',
        )),
      );
      await expectLater(
        report.purge!(),
        throwsA(isA<StateError>().having(
          (e) => e.message, 'message', 'Restore referenced media before cleanup',
        )),
      );
      expect(await media.mediaVersion(), version);
      expect(media.moveCalls, 0);
      expect(media.purgeCalls, 0);
    }

    tester.view.physicalSize = const Size(1100, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> waitForReport() async {
      final target = find.text('clip-quiet.mp3');
      await tester.runAsync(() async {
        final limit = Stopwatch()..start();
        while (target.evaluate().isEmpty &&
            limit.elapsed < const Duration(seconds: 5)) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
        }
      });
      expect(target, findsOneWidget);
      expect(find.text('cover-shown.png'), findsOneWidget);
      for (final name in [
        'cover-quiet.png', 'clip-shown.mp3',
        'no-ordinal-shown.mp3', 'unsafe-shown.mp3',
        'Tag notes with missing media',
      ]) {
        expect(find.text(name), findsNothing);
      }
      expect(find.byType(CheckboxListTile), findsNothing);
    }
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: MediaCheckScreen(provider: provider),
    ));
    await waitForReport();
    await tester.tap(find.byTooltip('Check again'));
    await tester.pump();
    await waitForReport();
    await tester.pumpWidget(const SizedBox.shrink());

    await tester.runAsync(() async {
      await checkReport(provider);
      expect(rows(), before);
      await runtime.close();
      await open();
      expect(rows(), before);
      await checkReport(CollectionStatisticsMediaProvider(runtime));
      expect(await protectedFile.readAsBytes(), [1, 5, 9]);
      expect(await unused.readAsBytes(), [2, 4, 6]);
      expect(await previousTrash.readAsBytes(), [3, 6, 9]);
    });
  });
}

/// Test-only trash adapter. Real files are private to this fixture, while
/// enumeration/reads and the mutation checks use the production code.
final class _DirectoryTrashFixture
    implements CollectionMediaStorage, CollectionMediaTrash,
        CollectionMediaTrashPurge {
  _DirectoryTrashFixture(this.live, this.trash);

  final Directory live;
  final Directory trash;
  int moveCalls = 0;
  int purgeCalls = 0;
  int _version = 0;

  @override
  Future<void> close() async {}

  @override
  Future<Iterable<String>> list() =>
      DirectoryCollectionMediaStorage(live).list();

  @override
  Future<Stream<List<int>>?> read(String filename) =>
      DirectoryCollectionMediaStorage(live).read(filename);

  @override
  Future<bool> hasTrash() async => (await trashNames()).isNotEmpty;

  @override
  Future<String> mediaVersion() async => '$_version';

  @override
  Future<List<String>> trashNames() async =>
      (await DirectoryCollectionMediaStorage(trash).list()).toList()..sort();

  void _check(String version) {
    if (version != '$_version') throw StateError('stale media version');
  }

  @override
  Future<void> moveToTrash(List<String> names, {required String version}) async {
    _check(version);
    moveCalls++;
    for (final name in names) {
      await File(path.join(live.path, name)).rename(path.join(trash.path, name));
    }
    _version++;
  }

  @override
  Future<void> purgeTrash(List<String> names, {required String version}) async {
    _check(version);
    purgeCalls++;
    fail('the repository must not call permanent deletion');
  }

  @override
  Future<void> restoreTrash() async =>
      restoreTrashAtVersion(await mediaVersion());

  @override
  Future<void> restoreTrashAtVersion(String version) async {
    _check(version);
    for (final name in await trashNames()) {
      await File(path.join(trash.path, name)).rename(path.join(live.path, name));
    }
    _version++;
  }
}
