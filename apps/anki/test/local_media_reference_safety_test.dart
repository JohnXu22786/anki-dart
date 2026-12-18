/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';

import 'package:anki_app/app_collection_callbacks.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/l10n/app_localizations_en.dart';
import 'package:anki_app/statistics_media_repository.dart';
import 'package:anki_backend_models/anki_backend_models.dart' show Note;
import 'package:anki_backend_protocol/anki/notetypes.pb.dart'
    show Notetype_Template_Config;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite_native.dart';
import 'package:anki_dart/profile_onboarding.dart' show ProfileId;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:sqlite3/sqlite3.dart';

void main() {
  const fixtures = [
    (
      'responsive image and URL decoding',
      '<img srcset="Hero%20Large.PNG 2x, small.webp 1x">',
      '',
      ['Hero Large.PNG', 'small.webp'],
      false,
    ),
    (
      'literal CSS URL',
      '',
      '.banner { background-image: url("Hero%20Large.PNG"); }',
      ['Hero Large.PNG'],
      false,
    ),
    (
      'dynamic descriptor',
      '<img srcset="known.png {{Density}}, small.webp 1x">',
      '',
      ['known.png', 'small.webp'],
      true,
    ),
    (
      'dynamic CSS image',
      '',
      '.banner { background-image: image-set(var(--media)); }',
      <String>[],
      true,
    ),
    (
      'script constructs a media filename',
      '<script>document.images[0].src = "clip-" + suffix + ".png";</script>',
      '',
      <String>[],
      true,
    ),
  ];
  for (final (name, html, css, referenced, unknown) in fixtures) {
    test('media reference scan: $name', () {
      final result = localMediaCheckResponse(
        [html],
        [...referenced, 'unmatched.png'],
        css: [('Basic', css)],
      );
      expect(result.uncertain.isNotEmpty, unknown);
      expect(result.missing, isEmpty);
      expect(result.unused, ['unmatched.png']);
    });
  }

  test('a changed note blocks both stale media actions without altering files',
      () async {
    final root = await Directory.systemTemp.createTemp('anki-media-unknown-');
    addTearDown(() => root.delete(recursive: true));
    final live = await Directory(path.join(root.path, 'live')).create();
    final trash = await Directory(path.join(root.path, 'trash')).create();
    final media = _DirectoryTrashFixture(live, trash);
    late Database database;
    final runtime = CollectionRuntime(
      locationForProfile: (_) async => path.join(root.path, 'collection.anki2'),
      createDriver: () async => CollectionSqliteDriver(
        openDatabase: (location) => database = sqlite3.open(location),
        mediaStorage: media,
      ),
    );
    addTearDown(runtime.close);
    await runtime.openOrCreate(
      ProfileId.defaultId,
      callbacks: (storage) =>
          appCollectionOpenCallbacks(storage, AppLocalizationsEn()),
    );
    final storage = runtime.storage!;
    // Use an ordinary trusted template even when stock models differ by build.
    database.execute(
      'UPDATE templates SET config=?',
      [Notetype_Template_Config(qFormat: '{{Front}}', aFormat: '{{Back}}')
          .writeToBuffer()],
    );
    final basic = (await storage.getNotetypesByIds(
      await storage.getAllNotetypeIds(),
    )).firstWhere((type) => type.name == 'Basic');
    final note = Note.newNote(basic, randomU64: () => BigInt.one)
      ..setField(0, 'question')
      ..setField(1, 'answer');
    note.prepareForUpdate(basic, normalizeText: false);
    await storage.addNote(note);

    final candidate = File(path.join(live.path, 'candidate.png'));
    final previousTrash = File(path.join(trash.path, 'previous.png'));
    await candidate.writeAsBytes([9, 8, 7]);
    await previousTrash.writeAsBytes([6, 5, 4]);
    final provider = CollectionStatisticsMediaProvider(runtime);
    final mediaVersionBefore = await media.mediaVersion();
    final before = await provider.checkMedia();
    expect(before.uncertain, isEmpty);
    expect(before.unused, contains('candidate.png'));
    expect(before.trashNames, ['previous.png']);

    // Collection edit only; media version remains unchanged. The repository
    // must re-scan the note instead of trusting the preview or media version.
    note.setField(
      0,
      '<script>document.images[0].src = prefix + ".png";</script>',
    );
    note.prepareForUpdate(basic, normalizeText: false);
    await storage.updateNote(note);
    final after = await provider.checkMedia();
    expect(after.uncertain.any((item) => item.endsWith(' · script')), isTrue);
    expect(after.unused, contains('candidate.png'));
    expect(after.missing, isNot(contains('previous.png')));
    expect(await media.mediaVersion(), mediaVersionBefore);

    for (var attempt = 0; attempt < 2; attempt++) {
      await expectLater(
        before.moveSelected!(['candidate.png']),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Media references changed. Check media again.',
          ),
        ),
      );
      await expectLater(
        before.purge!(),
        throwsA(
          isA<StateError>().having(
            (error) => error.message,
            'message',
            'Restore referenced media before cleanup',
          ),
        ),
      );
    }
    expect(await media.mediaVersion(), mediaVersionBefore);
    expect(media.moveCalls, 0);
    expect(media.purgeCalls, 0);
    expect(await candidate.readAsBytes(), [9, 8, 7]);
    expect(await previousTrash.readAsBytes(), [6, 5, 4]);

    note.setField(0, 'question again');
    note.prepareForUpdate(basic, normalizeText: false);
    await storage.updateNote(note);
    final clean = await provider.checkMedia();
    expect(clean.uncertain, isEmpty);
    await clean.moveSelected!(['candidate.png']);
    expect(media.moveCalls, 1);
    expect(await candidate.exists(), isFalse);
    final trashed = await provider.checkMedia();
    expect(trashed.trashNames, contains('candidate.png'));
    await trashed.restoreLocal!();
    expect(await candidate.readAsBytes(), [9, 8, 7]);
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
