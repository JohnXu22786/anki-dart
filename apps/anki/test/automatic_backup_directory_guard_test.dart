/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/backup_policy.dart';
import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/collection.pb.dart' as col;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic;
import 'package:anki_backend_protocol/anki/notes.pb.dart' as notes;
import 'package:anki_dart/profile_onboarding.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as path;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _Trace implements CoreBackendTransport {
  _Trace([this.actual]);
  final CoreBackendTransport? actual;
  int calls = 0;
  final backupRequests = <col.CreateBackupRequest>[];

  @override
  Future<Uint8List> runServiceMethod(
    int s,
    int m,
    Uint8List r, {
    bool allowConcurrent = false,
  }) async {
    calls++;
    if (s == CoreServiceMethod.backendCollectionService &&
        m == CoreServiceMethod.backendCollectionCreateBackup) {
      backupRequests.add(col.CreateBackupRequest.fromBuffer(r));
      if (actual == null) return generic.Bool(val: true).writeToBuffer();
    }
    return actual!.runServiceMethod(s, m, r, allowConcurrent: allowConcurrent);
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List r) => actual!.runDbCommand(r);
  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) async {
    await actual?.openCollection(
      collectionPath: collectionPath,
      mediaFolderPath: mediaFolderPath,
      mediaDbPath: mediaDbPath,
    );
  }

  @override
  Future<void> closeCollection() async {
    await actual?.closeCollection();
  }

  @override
  Future<void> close() async {
    await actual?.close();
  }
}

class _Fixture {
  _Fixture(this.root, {this.native = false});
  final Directory root;
  final bool native;
  String get location => path.join(root.path, 'active', 'collection.anki2');
  Directory get automatic =>
      Directory(path.join(path.dirname(location), 'backups', 'automatic'));
  Directory get backups => automatic.parent;
  late _Trace trace;
  late final runtime = CollectionRuntime(
    locationForProfile: (_) async => location,
    coreOwnsCollection: true,
    createCoreBackend: (_) async => trace = _Trace(
      native
          ? await NativeCoreBackendTransport.open(
              initRequest: BackendInit().writeToBuffer(),
            )
          : null,
    ),
    openCoreCollectionForProfile: (_, backend, location) async {
      final folder = Directory(path.dirname(location));
      final media = Directory(path.join(folder.path, 'media'));
      await media.create(recursive: true);
      await backend.openCollection(
        collectionPath: location,
        mediaFolderPath: media.path,
        mediaDbPath: path.join(folder.path, 'media.db'),
      );
    },
  );
  late final flows = CoreCollectionFlows(runtime);
  Future<void> open() async {
    await runtime.openCore(ProfileId.defaultId);
    await SharedPreferencesAsync().setBool(pruningKey(location), true);
  }

  Future<File> put(String name, List<int> bytes) async {
    await automatic.create(recursive: true);
    final f = File(path.join(automatic.path, name));
    await f.writeAsBytes(bytes, flush: true);
    await f.setLastModified(DateTime.utc(2020, 2, 3));
    return f;
  }

  // Snapshot only actual ordinary files and nofollow link targets. Never
  // open a pipe, socket, or link target merely to inspect a directory.
  Future<Map<String, Object?>> snapshot() async {
    final out = <String, Object?>{};
    if (!await automatic.exists()) return out;
    for (final entry in await automatic.list(followLinks: false).toList()) {
      final name = path.basename(entry.path);
      final type = await FileSystemEntity.type(entry.path, followLinks: false);
      out[name] = switch (type) {
        FileSystemEntityType.file => [
          type,
          (await entry.stat()).modified,
          (await File(entry.path).readAsBytes()).toList(),
        ],
        FileSystemEntityType.link => [type, await Link(entry.path).target()],
        _ => [type],
      };
    }
    return out;
  }

  Future<void> refuse() async {
    final before = await snapshot();
    final calls = trace.calls;
    final requests = trace.backupRequests.length;
    await expectLater(
      flows.createBackup(),
      throwsA(isA<FileSystemException>()),
    );
    expect(
      trace.calls,
      calls,
      reason: 'must refuse before any Core transport call',
    );
    expect(trace.backupRequests, hasLength(requests));
    expect(await snapshot(), before);
    expect(await SharedPreferencesAsync().getBool(pruningKey(location)), true);
    expect(
      await Directory(path.join(backups.path, 'protected')).exists(),
      false,
      reason: 'never silently route to protected',
    );
  }

  Future<void> dispose() async {
    await runtime.close();
    await root.delete(recursive: true);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  test('automatic pruning structural gate preserves untouched unrelated entries and request', () async {
    final f = _Fixture(await Directory.systemTemp.createTemp('auto-valid-'));
    try {
      await f.open();
      // Empty directory preserves original dispatch.
      expect(await f.flows.createBackup(), true);
      final ordinary = await f.put('backup-2024-02-29-12.30.45.colpkg', [
        1,
        2,
        3,
      ]);
      // Nonempty is a structural test, NOT proof of a valid collection package.
      for (final name in [
        'backup-user-export.colpkg',
        'other.colpkg',
        'manual-backup-2026-01-01-12.00.00.colpkg',
        'kept-0-backup-2026-01-01-12.00.00.colpkg',
        'BACKUP-2026-01-01-12.00.00.COLPKG',
        'backup-2026-01-01-12.00.00.colpkg.bak',
        if (!Platform.isWindows) 'backup-2026-01-01-12.00.00.colpkg\n',
      ]) {
        await f.put(name, []);
      }
      await Directory(path.join(f.automatic.path, 'unrelated')).create();
      final before = await f.snapshot();
      expect(await f.flows.createBackup(), true);
      expect(f.trace.backupRequests, hasLength(2));
      for (final req in f.trace.backupRequests) {
        expect(path.equals(req.backupFolder, f.automatic.path), true);
        expect(req.force, false);
        expect(req.waitForCompletion, true);
      }
      expect(await ordinary.readAsBytes(), [1, 2, 3]);
      expect(await f.snapshot(), before);
      // Manual and protected route use their existing behavior; a hazard
      // in automatic must not block either independent destination.
      await f.put('backup-2025-02-29-12.00.00.colpkg', [4]);
      expect(await f.flows.createBackup(force: true), true);
      expect(
        path.basename(f.trace.backupRequests.last.backupFolder),
        startsWith('manual-'),
      );
      expect(f.trace.backupRequests.last.force, true);
      await SharedPreferencesAsync().setBool(pruningKey(f.location), false);
      expect(await f.flows.createBackup(), true);
      expect(
        path.basename(f.trace.backupRequests.last.backupFolder),
        'protected',
      );
      expect(
        await File(
          path.join(f.automatic.path, 'backup-2025-02-29-12.00.00.colpkg'),
        ).readAsBytes(),
        [4],
      );
    } finally {
      await f.dispose();
    }
  });

  test('Core numeric namespace rejects malformed and noncanonical dates before transport', () async {
    final f = _Fixture(await Directory.systemTemp.createTemp('auto-names-'));
    try {
      await f.open();
      await f.put('backup-2024-02-29-12.30.45.colpkg', [1]);
      final names = [
        'backup-2025-02-29-12.00.00.colpkg',
        'backup-1900-02-29-00.00.00.colpkg',
        'backup-2026-00-01-00.00.00.colpkg',
        'backup-2026-13-01-00.00.00.colpkg',
        'backup-2026-01-00-00.00.00.colpkg',
        'backup-2026-01-32-00.00.00.colpkg',
        'backup-2026-01-01-24.00.00.colpkg',
        'backup-2026-01-01-01.60.00.colpkg',
        'backup-2026-01-01-00.00.60.colpkg',
        'backup-2026-01-01-00.00.61.colpkg',
        'backup-2026-1-1-1.2.3.colpkg',
        'backup-26-1-1-1.2.3.colpkg',
        'backup-+2026-1-1-1.2.3.colpkg',
        'backup--0010-1-1-1.2.3.colpkg',
        'backup-0000-01-01-00.00.00.colpkg',
        'backup-2026-.colpkg',
        for (final cp in [
          if (!Platform.isWindows) ...[
            for (var c = 0x0009; c <= 0x000d; c++) c,
          ],
          0x0020,
          0x0085,
          0x00a0,
          0x1680,
          for (var c = 0x2000; c <= 0x200a; c++) c,
          0x2028,
          0x2029,
          0x202f,
          0x205f,
          0x3000,
        ])
          'backup-2026-${String.fromCharCode(cp)}1-1-1.2.3.colpkg',
      ];
      for (final name in names) {
        final f1 = await f.put(name, [6]);
        await f.refuse();
        await f1.delete(); // test-only disposal of fixture hazard
      }
      final zero = await f.put('backup-2020-01-01-00.00.00.colpkg', []);
      await f.refuse();
      await zero.delete();
      final malformed = Directory(
        path.join(f.automatic.path, 'backup-2020-01-01-00.00.00.colpkg'),
      );
      await malformed.create();
      await f.refuse();
      expect(await malformed.exists(), true);
      await malformed.delete();
      expect(f.trace.calls, 0);
    } finally {
      await f.dispose();
    }
  });

  test('wall time DST gap is rejected when present; fold and valid leap date retain dispatch', () async {
    final f = _Fixture(await Directory.systemTemp.createTemp('auto-dst-'));
    try {
      await f.open();
      final gap = await f.put('backup-2026-03-08-02.30.00.colpkg', [1]);
      final wall = DateTime(2026, 3, 8, 2, 30);
      final nonexistent = wall.hour != 2 || wall.minute != 30 || wall.day != 8;
      if (Platform.environment['TZ'] == 'America/New_York') {
        expect(nonexistent, true, reason: 'real spring-forward fixture');
      }
      if (nonexistent) {
        await f.refuse();
      } else {
        expect(await f.flows.createBackup(), true);
      }
      await gap.delete();
      await f.put('backup-2026-11-01-01.30.00.colpkg', [2]);
      expect(await f.flows.createBackup(), true);
    } finally {
      await f.dispose();
    }
  });

  test(
    'matching external and dangling links, FIFO and linked automatic folder never dispatch',
    () async {
      final f = _Fixture(await Directory.systemTemp.createTemp('auto-links-'));
      try {
        await f.open();
        await f.automatic.create(recursive: true);
        final foreign = File(path.join(f.root.path, 'external.colpkg'));
        await foreign.writeAsBytes([8, 9]);
        await foreign.setLastModified(DateTime.utc(2020, 1, 1));
        final modified = await foreign.lastModified();
        for (final target in [
          foreign.path,
          path.join(f.root.path, 'missing'),
        ]) {
          final link = Link(
            path.join(f.automatic.path, 'backup-2020-01-01-00.00.00.colpkg'),
          );
          await link.create(target);
          await f.refuse();
          expect(await link.target(), target);
          expect(await foreign.readAsBytes(), [8, 9]);
          expect(await foreign.lastModified(), modified);
          await link.delete();
        }
        if (Platform.isLinux || Platform.isMacOS) {
          final fifo = path.join(
            f.automatic.path,
            'backup-2020-01-01-00.00.00.colpkg',
          );
          final result = await Process.run('mkfifo', [fifo]);
          expect(result.exitCode, 0);
          await f.refuse();
          expect(
            await FileSystemEntity.type(fifo, followLinks: false),
            FileSystemEntityType.pipe,
          );
          await File(fifo).delete();
        }
        await f.automatic.delete();
        final foreignDir = Directory(path.join(f.root.path, 'external-dir'));
        await foreignDir.create();
        await Link(f.automatic.path).create(foreignDir.path);
        final calls = f.trace.calls;
        await expectLater(
          f.flows.createBackup(),
          throwsA(isA<FileSystemException>()),
        );
        expect(f.trace.calls, calls);
        expect(await foreignDir.list().toList(), isEmpty);
        expect(
          await FileSystemEntity.type(f.automatic.path, followLinks: false),
          FileSystemEntityType.link,
        );
        await Link(f.automatic.path).delete();
        await f.backups.delete();
        await Link(f.backups.path).create(foreignDir.path);
        await expectLater(
          f.flows.createBackup(),
          throwsA(isA<FileSystemException>()),
        );
        expect(f.trace.calls, calls);
        expect(await foreignDir.list().toList(), isEmpty);
        expect(
          await FileSystemEntity.type(f.backups.path, followLinks: false),
          FileSystemEntityType.link,
        );
      } finally {
        await f.dispose();
      }
    },
    skip: Platform.isWindows
        ? 'Creating symlinks can require Windows developer mode; POSIX nofollow fixture only.'
        : false,
  );

  test('unreadable regular candidate fails closed without changing bytes or timestamp', () async {
    final f = _Fixture(
      await Directory.systemTemp.createTemp('auto-unreadable-'),
    );
    try {
      await f.open();
      final unreadable = await f.put('backup-2020-01-01-00.00.00.colpkg', [
        7,
        8,
        9,
      ]);
      final modified = await unreadable.lastModified();
      expect(
        (await Process.run('chmod', ['000', unreadable.path])).exitCode,
        0,
      );
      try {
        // Do not confuse root's ability to read with an actual permission refusal.
        bool denied = false;
        try {
          final opened = await unreadable.open();
          await opened.close();
        } on FileSystemException {
          denied = true;
        }
        expect(
          denied,
          true,
          reason: 'Run this POSIX permission control unprivileged',
        );
        final calls = f.trace.calls;
        await expectLater(
          f.flows.createBackup(),
          throwsA(isA<FileSystemException>()),
        );
        expect(f.trace.calls, calls);
        expect(await unreadable.lastModified(), modified);
      } finally {
        expect(
          (await Process.run('chmod', ['600', unreadable.path])).exitCode,
          0,
        );
      }
      expect(await unreadable.readAsBytes(), [7, 8, 9]);
      expect(await unreadable.lastModified(), modified);
    } finally {
      await f.dispose();
    }
  }, skip: Platform.isWindows ? 'POSIX permission fixture only.' : false);

  test('physical Native Core genuine automatic backup and refusal preserve real package and collection', () async {
    final f = _Fixture(
      await Directory.systemTemp.createTemp('auto-native-'),
      native: true,
    );
    try {
      await f.open();
      final api = CoreCollectionServices(f.runtime.runCoreServiceMethod);
      final defaults = await api.defaultsForAdding();
      final note = await api.newNote(defaults.notetypeId);
      note.fields[0] = 'A22 safety marker';
      note.fields[1] = 'Original';
      final ids = await api.addNote(
        notes.AddNoteRequest(note: note, deckId: defaults.deckId),
      );
      expect(ids.noteId.toInt(), greaterThan(0));
      expect(await f.flows.createBackup(), true);
      final packages = (await f.automatic.list().toList())
          .whereType<File>()
          .toList();
      expect(packages, hasLength(1));
      expect(await packages.single.length(), greaterThan(0));
      final before = await f.snapshot();
      // Genuine package passes the structural check even if Core itself
      // skips creation due to existing recent backup or unchanged collection.
      final requests = f.trace.backupRequests.length;
      await f.flows.createBackup();
      expect(f.trace.backupRequests, hasLength(requests + 1));
      expect(await f.snapshot(), before);
      final hazard = await f.put('backup-2025-02-29-12.00.00.colpkg', [1]);
      await f.refuse();
      await hazard.delete();
      expect(await f.snapshot(), before);
      await f.runtime.close();
      await f.runtime.openCore(ProfileId.defaultId);
      expect((await api.getNote(ids.noteId)).fields[0], 'A22 safety marker');
      expect(await f.snapshot(), before);
    } finally {
      await f.dispose();
    }
  });
}
