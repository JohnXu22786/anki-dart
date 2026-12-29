/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:anki_app/collection_runtime.dart';
import 'package:anki_app/backup_policy.dart';
import 'package:anki_app/core_backend_transport_native.dart';
import 'package:anki_app/core_collection_flows.dart';
import 'package:anki_app/core_collection_services.dart';
import 'package:anki_app/l10n/app_localization_delegates.dart';
import 'package:anki_app/study_preferences.dart';
import 'package:anki_app/sync_transport_io.dart' show closeSyncTransport;
import 'package:anki_backend_protocol/anki/backend.pb.dart';
import 'package:anki_backend_protocol/anki/config.pb.dart' as config;
import 'package:anki_backend_protocol/anki/sync.pb.dart' as sync;
import 'package:anki_dart/profile_onboarding.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
// ignore: implementation_imports
import 'package:anki_collection_sqlite/src/unicase_collation.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const get = CoreCollectionServices.backendConfigGetPreferencesMethodId;
const set = CoreCollectionServices.backendConfigSetPreferencesMethodId;
const cfg = CoreCollectionServices.backendConfigServiceId;

class _Trace implements CoreBackendTransport {
  _Trace(this.actual);
  final CoreBackendTransport actual;
  final calls = <int>[];
  final writes = <config.Preferences>[];
  bool loseSet = false;
  bool loseGetAfterSet = false;
  bool hideResponse = false;
  @override
  Future<Uint8List> runServiceMethod(
    int s,
    int m,
    Uint8List r, {
    bool allowConcurrent = false,
  }) async {
    // Do not send data to any sync endpoint. The actual sync admission/epoch/
    // queue is exercised; only the remote request terminates at this seam.
    if (s == CoreServiceMethod.backendSyncService &&
        m == CoreServiceMethod.syncCollection) {
      throw StateError('sync stopped before network');
    }
    if (s == cfg) {
      calls.add(m);
      if (m == set) writes.add(config.Preferences.fromBuffer(r));
    }
    final bytes = await actual.runServiceMethod(
      s,
      m,
      r,
      allowConcurrent: allowConcurrent,
    );
    if (s == cfg && m == set && loseGetAfterSet) {
      loseGetAfterSet = false;
      hideResponse = true;
    }
    if (s == cfg && ((m == set && loseSet) || (m == get && hideResponse))) {
      loseSet = false;
      hideResponse = false;
      throw StateError('injected loss after actual RPC');
    }
    return bytes;
  }

  @override
  Future<Uint8List> runDbCommand(Uint8List bytes) => actual.runDbCommand(bytes);
  @override
  Future<void> openCollection({
    required String collectionPath,
    required String mediaFolderPath,
    required String mediaDbPath,
  }) => actual.openCollection(
    collectionPath: collectionPath,
    mediaFolderPath: mediaFolderPath,
    mediaDbPath: mediaDbPath,
  );
  @override
  Future<void> closeCollection() => actual.closeCollection();
  @override
  Future<void> close() => actual.close();
}

// Wire-only fixture for deterministic host coverage; never counted as FFI.
class _Wire implements CoreBackendTransport {
  _Wire(this.files, this.path);
  final Map<String, config.Preferences> files;
  final String path;
  @override
  Future<Uint8List> runServiceMethod(
    int s,
    int m,
    Uint8List r, {
    bool allowConcurrent = false,
  }) async {
    final prefs = files.putIfAbsent(
      path,
      () => config.Preferences(
        backups: config.Preferences_BackupLimits(
          daily: 12,
          weekly: 10,
          monthly: 9,
          minimumIntervalMins: 30,
        ),
        reviewing: config.Preferences_Reviewing(timeLimitSecs: 12),
      ),
    );
    if (s == cfg && m == get) return prefs.writeToBuffer();
    if (s == cfg && m == set) {
      final p = config.Preferences.fromBuffer(r);
      if (p.hasBackups()) prefs.backups = p.backups;
      if (p.hasReviewing()) prefs.reviewing = p.reviewing;
      return Uint8List(0);
    }
    throw UnsupportedError('$s/$m');
  }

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
  @override
  Future<Uint8List> runDbCommand(Uint8List bytes) =>
      throw UnsupportedError('DB');
}

class _Fixture {
  _Fixture(this.root, this.native);
  final Directory root;
  final bool native;
  final files = <String, config.Preferences>{};
  late _Trace trace;
  late final runtime = CollectionRuntime(
    locationForProfile: (id) async =>
        '${root.path}/${id.value}/collection.anki2',
    coreOwnsCollection: true,
    createCoreBackend: (id) async => trace = _Trace(
      native
          ? await NativeCoreBackendTransport.open(
              initRequest: BackendInit().writeToBuffer(),
            )
          : _Wire(files, id.value),
    ),
    openCoreCollectionForProfile: (_, backend, path) async {
      final dir = File(path).parent;
      if (native) await Directory('${dir.path}/media').create(recursive: true);
      await backend.openCollection(
        collectionPath: path,
        mediaFolderPath: '${dir.path}/media',
        mediaDbPath: '${dir.path}/media.db',
      );
    },
  );
  CoreCollectionServices get api =>
      CoreCollectionServices(runtime.runCoreServiceMethod);
}

// Cold physical check of unrelated tables and a media marker; backup
// configuration and collection mod/usn may legitimately change on a write.
Map<String, List<List<Object?>>> _unrelatedRows(File col) {
  final db = sqlite3.open(col.path, mode: OpenMode.readOnly);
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
      ])
        table: [
          for (final row in db.select('SELECT * FROM $table ORDER BY $order'))
            row.values.toList(),
        ],
    };
  } finally {
    db.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );
  for (final native in [false, true]) {
    final mode = native ? 'physical Native Core' : 'host wire contract';
    test(
      '$mode: isolated backup writes, exact quotas, uncertainty and cold readback',
      () async {
        final f = _Fixture(
          await Directory.systemTemp.createTemp('anki-backup-prefs-'),
          native,
        );
        try {
          await f.runtime.openCore(ProfileId.defaultId);
          final col = File('${f.root.path}/default/collection.anki2');
          final media = File('${f.root.path}/default/media/prefs-control.dat');
          Map<String, List<List<Object?>>>? physical;
          if (native) {
            await media.writeAsBytes([10, 127, 255]);
            await f.runtime.close();
            physical = _unrelatedRows(col);
            expect(physical['notetypes'], isNotEmpty);
            await f.runtime.openCore(ProfileId.defaultId);
          }
          final ctl = StudyPreferences(f.runtime);
          final original = await f.api.getPreferences();
          final dirty = original.reviewing.deepCopy()
            ..hideAudioPlayButtons = !original.reviewing.hideAudioPlayButtons;
          await f.api.setPreferences(config.Preferences(reviewing: dirty));
          final start = await f.api.getPreferences();
          var shown = await ctl.load();
          expect(
            [
              shown[StudySetting.interval],
              shown[StudySetting.daily],
              shown[StudySetting.weekly],
              shown[StudySetting.monthly],
            ],
            [30, 12, 10, 9],
          );
          f.trace.calls.clear();
          f.trace.writes.clear();
          for (final v in [-1, 4, 100000]) {
            await expectLater(
              ctl.save(StudySetting.interval, v, displayed: shown),
              throwsRangeError,
            );
          }
          for (final k in [
            StudySetting.daily,
            StudySetting.weekly,
            StudySetting.monthly,
          ]) {
            await expectLater(
              ctl.save(k, 0, displayed: shown),
              throwsRangeError,
            );
          }
          expect(f.trace.calls, isEmpty);
          await ctl.save(StudySetting.interval, 30, displayed: shown);
          expect(f.trace.writes, isEmpty);
          for (final (k, v) in [
            (StudySetting.interval, 5),
            (StudySetting.interval, 99999),
            (StudySetting.daily, 13),
            (StudySetting.weekly, 11),
            (StudySetting.monthly, 10),
          ]) {
            shown = await ctl.load();
            f.trace.calls.clear();
            f.trace.writes.clear();
            await ctl.save(k, v, displayed: shown);
            expect(f.trace.calls, [get, set, get]);
            expect(f.trace.writes, hasLength(1));
            final w = f.trace.writes.single;
            expect(w, config.Preferences(backups: w.backups));
            expect((await ctl.load())[k], v);
            final actual = await f.api.getPreferences();
            expect(
              actual.deepCopy()..clearBackups(),
              start.deepCopy()..clearBackups(),
            );
          }
          shown = await ctl.load();
          final drift = (await f.api.getPreferences()).backups.deepCopy()
            ..monthly = 12;
          await f.api.setPreferences(config.Preferences(backups: drift));
          f.trace.writes.clear();
          await expectLater(
            ctl.save(StudySetting.interval, 60, displayed: shown),
            throwsStateError,
          );
          expect(f.trace.writes, isEmpty);
          for (final (v, loseSet) in [(61, true), (62, false)]) {
            shown = await ctl.load();
            f.trace.writes.clear();
            f.trace.loseSet = loseSet;
            f.trace.loseGetAfterSet = !loseSet;
            await expectLater(
              ctl.save(StudySetting.interval, v, displayed: shown),
              throwsA(predicate((e) => '$e'.contains('may have committed'))),
            );
            expect(ctl.needsBackupReload, isTrue);
            await expectLater(
              ctl.save(StudySetting.interval, v + 1, displayed: shown),
              throwsStateError,
            );
            final replacement = StudyPreferences(f.runtime);
            final fresh = await replacement.load();
            await expectLater(
              replacement.save(StudySetting.interval, v + 1, displayed: fresh),
              throwsStateError,
            );
            expect(ctl.needsBackupReload, isTrue);
            expect(
              (await ctl.load(verifyBackupWrite: true))[StudySetting.interval],
              v,
            );
            expect(ctl.needsBackupReload, isFalse);
            await expectLater(
              ctl.save(StudySetting.interval, v + 1, displayed: shown),
              throwsStateError,
            );
            expect(f.trace.writes, hasLength(1));
          }
          final finalPrefs = await f.api.getPreferences();
          await f.runtime.close();
          await f.runtime.openCore(ProfileId.defaultId);
          expect(await f.api.getPreferences(), finalPrefs);
          if (native) {
            await f.runtime.close();
            expect(_unrelatedRows(col), physical);
            expect(await media.readAsBytes(), [10, 127, 255]);
          }
        } finally {
          await f.runtime.close();
          await f.root.delete(recursive: true);
        }
      },
    );
    test(
      '$mode: queued A→B, same-profile reopen and normal sync never write',
      () async {
        final f = _Fixture(
          await Directory.systemTemp.createTemp('anki-backup-owner-'),
          native,
        );
        const a = ProfileId.defaultId, b = ProfileId('B');
        const endpoint = 'http://127.0.0.1:17001/';
        try {
          await f.runtime.openCore(a);
          for (final scenario in ['sync', 'ABA', 'B']) {
            final ctl = StudyPreferences(f.runtime);
            final shown = await ctl.load();
            final src = f.trace;
            src.writes.clear();
            final started = Completer<void>(), release = Completer<void>();
            final hold = f.runtime.withCoreCollection((_, _) async {
              started.complete();
              await release.future;
            }, exclusive: true);
            await started.future;
            final stale = expectLater(
              ctl.save(StudySetting.interval, 100, displayed: shown),
              throwsStateError,
            );
            late Future<void> turn;
            if (scenario == 'sync') {
              final changed = f.runtime.coreAdvisoryChanges.first;
              turn = expectLater(
                CoreCollectionFlows(f.runtime)
                    .syncCollection(sync.SyncAuth(endpoint: endpoint)),
                throwsStateError,
              );
              await changed.timeout(const Duration(seconds: 3));
            } else if (scenario == 'ABA') {
              turn = f.runtime.close().then((_) => f.runtime.openCore(a));
            } else {
              turn = f.runtime
                  .switchProfile(b, () async {})
                  .then((_) => f.runtime.openCore(b));
            }
            release.complete();
            await Future.wait([hold, stale, turn]);
            expect(src.writes, isEmpty);
            expect(f.trace.writes, isEmpty);
            expect(
              (await f.api.getPreferences()).backups.minimumIntervalMins,
              30,
            );
          }
        } finally {
          await closeSyncTransport(endpoint);
          await f.runtime.close();
          await f.root.delete(recursive: true);
        }
      },
    );
    testWidgets(
      '$mode: actual dialog cancel, edit and same-mounted settings replacement',
      (tester) async {
        final root = Directory.systemTemp.createTempSync('anki-backup-ui-');
        final f = _Fixture(root, native);
        final a = StudySetting.interval;
        const caption = 'Minimum backup interval (minutes)';
        final flows = CoreCollectionFlows(f.runtime);
        Future<void> wait(String stage, bool Function() predicate) async {
          final sw = Stopwatch()..start();
          await tester.pump();
          while (sw.elapsed < const Duration(seconds: 12)) {
            if (predicate()) {
              // Advance the route animation and settle the observed frame;
              // that pump may itself start a real Core-backed reload.
              await tester.pump(const Duration(milliseconds: 350));
              if (predicate()) return;
            }
            await tester.pump(const Duration(milliseconds: 40));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 10)),
            );
          }
          fail('Timed out waiting for settled frame: $stage');
        }

        // Start outside fake time but keep pumping the UI while the runtime
        // queue drains: its previous operation may belong to the widget zone.
        Future<T> stage<T>(String name, Future<T> Function() task) async {
          late T value;
          (Object, StackTrace)? failure;
          var done = false;
          final admitted = await tester.runAsync(() async {
            unawaited(
              Future<T>.sync(task).then<void>(
                (v) {
                  value = v;
                  done = true;
                },
                onError: (Object e, StackTrace st) {
                  failure = (e, st);
                  done = true;
                },
              ),
            );
            return true;
          });
          expect(admitted, true);
          await wait(name, () => done);
          if (failure case final e?) Error.throwWithStackTrace(e.$1, e.$2);
          return value;
        }

        Future<void> render(StudyPreferences settings) => tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            home: StudyPreferencesScreen(settings: settings, flows: flows),
          ),
        );
        final row = find.widgetWithText(ListTile, caption);
        bool intervalReady() =>
            find.byType(AlertDialog).evaluate().isEmpty &&
            find.byType(CircularProgressIndicator).evaluate().isEmpty &&
            row.evaluate().length == 1 &&
            tester.widget<ListTile>(row).enabled &&
            tester.widget<ListTile>(row).onTap != null;
        final intervalEditor = find.widgetWithText(AlertDialog, caption);
        final intervalCancel = find.descendant(
          of: intervalEditor,
          matching: find.byType(TextButton),
        );

        Future<void> dialog() async {
          final elapsed = Stopwatch()..start();
          // A cancellation can complete the dialog while run() is still
          // scheduling the next FutureBuilder load. A label observed in
          // that old frame is not an eligible, settled row.
          await tester.pump();
          while (elapsed.elapsed < const Duration(seconds: 12)) {
            if (intervalReady()) {
              await tester.pump();
              if (intervalReady()) {
                await tester.ensureVisible(row);
                await tester.pump();
                if (intervalReady() &&
                    row.hitTestable().evaluate().length == 1) {
                  await tester.tap(row);
                  break;
                }
              }
            }
            await tester.pump(const Duration(milliseconds: 32));
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 10)),
            );
          }
          final editor = find.widgetWithText(AlertDialog, caption);
          await wait(
            'interval dialog opened from enabled row',
            () =>
                editor.evaluate().length == 1 &&
                find
                        .descendant(
                          of: editor,
                          matching: find.byType(TextFormField),
                        )
                        .evaluate()
                        .length ==
                    1,
          );
          expect(editor, findsOneWidget);
        }

        try {
          await stage('open', () => f.runtime.openCore(ProfileId.defaultId));
          expect(f.runtime.openProfileId, ProfileId.defaultId);
          if (!native) {
            // Historic stored value outside the allowed edit range remains visible.
            await stage('seed', () async {
              final old = await f.api.getPreferences();
              await f.api.setPreferences(
                config.Preferences(
                  backups: old.backups.deepCopy()..minimumIntervalMins = 3,
                ),
              );
            });
          }
          final settings = StudyPreferences(f.runtime);
          await render(settings);
          await dialog();
          expect(
            tester
                .widget<TextFormField>(find.byType(TextFormField))
                .initialValue,
            native ? '30' : '3',
          );
          await tester.enterText(find.byType(TextFormField), '4');
          await tester.pump();
          expect(
            tester
                .widget<FilledButton>(
                  find.widgetWithText(FilledButton, 'Confirm change'),
                )
                .onPressed,
            isNull,
          );
          final baseline = f.trace.writes.length;
          await tester.tap(
            find.descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextButton),
            ),
          );
          await tester.pump(const Duration(milliseconds: 350));
          await tester.pump();
          expect(f.trace.writes, hasLength(baseline));
          await dialog();
          await tester.enterText(find.byType(TextFormField), '51');
          await tester.pump();
          await tester.tap(find.text('Confirm change'));
          await wait(
            'stored value displayed',
            () => find
                .descendant(
                  of: find.widgetWithText(ListTile, caption),
                  matching: find.text('51'),
                )
                .evaluate()
                .isNotEmpty,
          );
          expect(f.trace.writes.length, baseline + 1);
          await dialog();
          await tester.enterText(find.byType(TextFormField), '52');
          await tester.pump();
          await render(StudyPreferences(f.runtime));
          await tester.tap(find.text('Confirm change'));
          await wait(
            'stale dialog dismissed',
            () => find.byType(AlertDialog).evaluate().isEmpty,
          );
          expect(f.trace.writes.length, baseline + 1);
          // A reduction requires its separate preview. A change to another
          // quota while the confirmation is open invalidates the entire edit.
          final daily = find.text('Daily backups to keep');
          await wait('daily row', () => daily.evaluate().isNotEmpty);
          await tester.ensureVisible(daily);
          await tester.tap(daily);
          await wait(
            'daily editor',
            () => find.byType(TextFormField).evaluate().isNotEmpty,
          );
          await tester.enterText(find.byType(TextFormField), '8');
          await tester.pump();
          await tester.tap(find.text('Confirm change'));
          final preview = find.widgetWithText(
            AlertDialog,
            'Preview backup retention',
          );
          await wait('retention preview', () => preview.evaluate().isNotEmpty);
          expect(f.trace.writes.length, baseline + 1);
          await stage('external weekly edit', () async {
            final prior = await f.api.getPreferences();
            await f.api.setPreferences(
              config.Preferences(
                backups: prior.backups.deepCopy()..weekly = 11,
              ),
            );
          });
          final afterDrift = f.trace.writes.length;
          await tester.tap(
            find.descendant(of: preview, matching: find.text('Confirm change')),
          );
          await wait(
            'stale quota rejected',
            () => find
                .textContaining('changed since display')
                .evaluate()
                .isNotEmpty,
          );
          expect(f.trace.writes.length, afterDrift);
          await dialog();
          await tester.enterText(find.byType(TextFormField), '53');
          await tester.pump();
          final staleConfirm = tester
              .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Confirm change'),
              )
              .onPressed!;
          final nav = Navigator.of(tester.element(find.byType(AlertDialog)));
          unawaited(
            nav.push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: Text('Cover route')),
              ),
            ),
          );
          await wait(
            'cover opened',
            () => find.text('Cover route').evaluate().isNotEmpty,
          );
          staleConfirm();
          await tester.pump();
          expect(find.text('Cover route'), findsOneWidget);
          expect(f.trace.writes.length, afterDrift);
          nav.pop();
          await wait(
            'covered interval editor restored',
            () =>
                find.text('Cover route').evaluate().isEmpty &&
                intervalEditor.evaluate().length == 1 &&
                intervalCancel.hitTestable().evaluate().length == 1,
          );
          await tester.tap(intervalCancel);
          await wait('interval row reloaded after cancel', intervalReady);
          expect(f.trace.writes.length, afterDrift);
          await dialog();
          await tester.enterText(find.byType(TextFormField), '53');
          await tester.pump();
          f.trace.loseSet = true;
          await tester.tap(find.text('Confirm change'));
          await wait(
            'uncertain write committed',
            () => f.trace.writes.length == afterDrift + 1,
          );
          await tester.pump(const Duration(milliseconds: 350));
          await tester.drag(find.byType(ListView), const Offset(0, 650));
          await wait(
            'uncertain write',
            () => find.byIcon(Icons.refresh).evaluate().isNotEmpty,
          );
          final prune = find.widgetWithText(
            SwitchListTile,
            'Allow automatic cleanup for this profile',
          );
          final key = pruningKey('${f.root.path}/default/collection.anki2');
          expect(tester.widget<SwitchListTile>(prune).onChanged, isNull);
          final beforeBlockedPrune = f.trace.writes.length;
          await tester.tap(prune);
          await wait(
            'blocked prune remains disabled without preview',
            () =>
                find.byIcon(Icons.refresh).evaluate().length == 1 &&
                prune.evaluate().length == 1 &&
                tester.widget<SwitchListTile>(prune).onChanged == null &&
                preview.evaluate().isEmpty &&
                find.byType(AlertDialog).evaluate().isEmpty,
          );
          expect(f.trace.writes.length, beforeBlockedPrune);
          expect(preview, findsNothing);
          expect(
            await stage(
              'verify pruning disabled',
              () => SharedPreferencesAsync().getBool(key),
            ),
            isNot(true),
          );
          await tester.tap(find.byIcon(Icons.refresh));
          await wait(
            'reload complete',
            () =>
                prune.evaluate().isNotEmpty &&
                tester.widget<SwitchListTile>(prune).onChanged != null,
          );
          await tester.tap(prune);
          await wait('enabled preview', () => preview.evaluate().isNotEmpty);
          await stage('drift before enable', () async {
            final prior = await f.api.getPreferences();
            await f.api.setPreferences(
              config.Preferences(
                backups: prior.backups.deepCopy()..monthly = 10,
              ),
            );
          });
          await tester.tap(
            find.descendant(of: preview, matching: find.text('Confirm change')),
          );
          await wait(
            'prune drift refused',
            () => find
                .textContaining('changed since display')
                .evaluate()
                .isNotEmpty,
          );
          expect(
            await stage(
              'verify still disabled',
              () => SharedPreferencesAsync().getBool(key),
            ),
            isNot(true),
          );
          await wait(
            'fresh prune row',
            () =>
                prune.evaluate().isNotEmpty &&
                tester.widget<SwitchListTile>(prune).onChanged != null,
          );
          await tester.tap(prune);
          await wait(
            'fresh enable preview',
            () => preview.evaluate().isNotEmpty,
          );
          await tester.tap(
            find.descendant(of: preview, matching: find.text('Confirm change')),
          );
          await wait(
            'cleanup enabled',
            () =>
                prune.evaluate().isNotEmpty &&
                tester.widget<SwitchListTile>(prune).value,
          );
          expect(
            await stage(
              'prune flag true',
              () => SharedPreferencesAsync().getBool(key),
            ),
            true,
          );
          await dialog();
          await tester.enterText(find.byType(TextFormField), '54');
          await tester.pump();
          final beforeSecondLoss = f.trace.writes.length;
          f.trace.loseSet = true;
          await tester.tap(find.text('Confirm change'));
          await wait(
            'second write committed',
            () => f.trace.writes.length == beforeSecondLoss + 1,
          );
          await tester.pump(const Duration(milliseconds: 350));
          await tester.drag(find.byType(ListView), const Offset(0, 650));
          await wait(
            'second uncertainty',
            () => find.byIcon(Icons.refresh).evaluate().isNotEmpty,
          );
          expect(tester.widget<SwitchListTile>(prune).onChanged, isNotNull);
          await tester.tap(prune);
          await wait(
            'disabled during uncertainty',
            () =>
                prune.evaluate().isNotEmpty &&
                !tester.widget<SwitchListTile>(prune).value,
          );
          expect(
            await stage(
              'prune flag false',
              () => SharedPreferencesAsync().getBool(key),
            ),
            false,
          );
          expect(find.byIcon(Icons.refresh), findsOneWidget);
          expect(tester.widget<SwitchListTile>(prune).onChanged, isNull);
          await tester.pumpWidget(const SizedBox.shrink());
          final cold = await stage('cold read', () async {
            await f.runtime.close();
            await f.runtime.openCore(ProfileId.defaultId);
            final finalValues = await StudyPreferences(f.runtime).load();
            expect(finalValues[StudySetting.daily], 12);
            expect(finalValues[StudySetting.weekly], 11);
            return finalValues[a];
          });
          expect(cold, 54);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await stage('close', () async {
            await f.runtime.close();
            await root.delete(recursive: true);
          });
        }
      },
    );
  }
}
