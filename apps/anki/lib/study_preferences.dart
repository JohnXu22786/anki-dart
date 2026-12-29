/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/config.pb.dart' as config;
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path/path.dart' as path;

import 'backup_policy.dart';
import 'collection_runtime.dart';
import 'core_collection_services.dart';
import 'core_collection_flows.dart';
import 'l10n/app_localizations.dart';

enum StudySetting {
  rollover(0, 23),
  ahead(0, 86400),
  limit(0, 86400),
  interval(5, 99999),
  daily(1, 3650),
  weekly(1, 520),
  monthly(1, 120),
  hours(0, 8760),
  days(1, 3650);

  const StudySetting(this.min, this.max);
  final int min, max;
  String label(AppLocalizations s) => switch (this) {
    rollover => s.studyRollover,
    ahead => s.studyAhead,
    limit => s.studyLimit,
    interval => s.studyInterval,
    daily => s.studyDaily,
    weekly => s.studyWeekly,
    monthly => s.studyMonthly,
    hours => s.studyWebHours,
    days => s.studyWebDays,
  };
}

typedef _BackupOwner = ({
  Object backend,
  Object profile,
  Object lifecycle,
  Object epoch,
});
typedef _BackupRead = ({
  _BackupOwner owner,
  Object generation,
  String path,
  config.Preferences_BackupLimits limits,
});

bool _backupKey(StudySetting key) => switch (key) {
  StudySetting.interval ||
  StudySetting.daily ||
  StudySetting.weekly ||
  StudySetting.monthly => true,
  _ => false,
};

// A rebuilt settings controller for the same physical backend must not
// forget an outstanding write or reinstate a pre-recovery dialog receipt.
class _BackupGate {
  Object generation = Object();
  _BackupRead? uncertain;
}

final _backupGates = Expando<_BackupGate>();

class StudyPreferences {
  StudyPreferences(this.runtime)
    : owner = runtime.coreOwnsCollection
          ? runtime.coreBackend
          : runtime.storage;
  final CollectionRuntime runtime;
  final Object? owner;
  bool get native => runtime.coreOwnsCollection;
  void check() {
    if (owner == null ||
        !identical(owner, native ? runtime.coreBackend : runtime.storage)) {
      throw StateError('Collection changed');
    }
  }

  _BackupOwner _capture() {
    check();
    final profile = runtime.openProfileId;
    if (!runtime.coreAdvisoryReady || profile == null) {
      throw StateError('Core collection is changing');
    }
    return (
      backend: runtime.coreBackend!,
      profile: profile,
      lifecycle: runtime.pendingCollectionLifecycle,
      epoch: runtime.coreAdvisoryEpoch,
    );
  }

  void _require(_BackupOwner captured) {
    if (_capture() != captured) throw StateError('Collection changed');
  }

  // Bind the exact backup tuple to the map that was actually painted. A
  // concurrent load on another screen must not rebase an already-open dialog.
  final _receipts = Expando<_BackupRead>();
  _BackupRead? _latest;
  _BackupGate get _gate => _backupGates[owner!] ??= _BackupGate();
  bool get needsBackupReload =>
      native && owner != null && _gate.uncertain != null;
  void _requireDisplayed(Map<StudySetting, int> shown) {
    final read = _receipts[shown];
    if (read == null ||
        !identical(read.generation, _gate.generation) ||
        needsBackupReload) {
      throw StateError('Reload backup preferences');
    }
    _require(read.owner);
  }

  Future<void> _saveBackup(
    StudySetting key,
    int value,
    Map<StudySetting, int>? displayed,
    bool Function()? attached,
  ) async {
    final baseline = displayed == null ? _latest : _receipts[displayed];
    if (baseline == null) throw StateError('Reload backup preferences first');
    void guard() {
      _require(baseline.owner);
      if (!identical(baseline.generation, _gate.generation) ||
          needsBackupReload ||
          attached?.call() == false) {
        throw StateError('Backup settings changed; reload before editing');
      }
    }

    guard();
    await runtime.withCoreCollection((backend, location) async {
      guard();
      if (!identical(backend, baseline.owner.backend) ||
          location != baseline.path) {
        throw StateError('Collection changed');
      }
      final direct = CoreCollectionServices(
        (s, m, r) => backend.runServiceMethod(s, m, r),
      );
      final before = await direct.getPreferences();
      guard();
      if (before.backups != baseline.limits) {
        throw StateError('Backup preferences changed since display');
      }
      final edited = before.backups.deepCopy();
      switch (key) {
        case StudySetting.interval:
          edited.minimumIntervalMins = value;
        case StudySetting.daily:
          edited.daily = value;
        case StudySetting.weekly:
          edited.weekly = value;
        case StudySetting.monthly:
          edited.monthly = value;
        default:
          throw ArgumentError.value(key);
      }
      if (edited == before.backups) return;
      final expected = before.deepCopy()..backups = edited;
      try {
        await direct.setPreferences(config.Preferences(backups: edited));
        guard();
        final after = await direct.getPreferences();
        guard();
        if (after != expected) {
          throw StateError('Authoritative readback differs');
        }
      } on Object catch (e) {
        _gate.generation = Object();
        _gate.uncertain = baseline;
        throw StateError(
          'Backup preference write may have committed. Reload to verify; no write was retried. ($e)',
        );
      }
    }, exclusive: true);
  }

  bool pruning = false;
  Future<void> _withDisplayedLimits(
    Map<StudySetting, int> displayed,
    bool Function() attached,
    Future<void> Function(String) operation,
  ) async {
    final baseline = _receipts[displayed];
    void guard() {
      _requireDisplayed(displayed);
      if (!attached()) throw StateError('Backup settings view changed');
    }

    guard();
    await runtime.withCoreCollection((backend, location) async {
      guard();
      if (!identical(backend, baseline!.owner.backend) ||
          location != baseline.path) {
        throw StateError('Collection changed');
      }
      final p = await CoreCollectionServices(
        (s, m, r) => backend.runServiceMethod(s, m, r),
      ).getPreferences();
      guard();
      if (p.backups != baseline.limits) {
        throw StateError('Backup preferences changed since display');
      }
      await operation(location);
    }, exclusive: true);
  }

  Future<void> setPruning(
    bool enabled, {
    required Map<StudySetting, int> displayed,
    required bool Function() attached,
  }) async {
    Future<void> write(String location) async {
      await SharedPreferencesAsync().setBool(pruningKey(location), enabled);
      pruning = enabled;
    }

    if (enabled) return _withDisplayedLimits(displayed, attached, write);
    // Stopping cleanup does not depend on the quota values. Keep this
    // protective action available during uncertainty, but never transfer it
    // to a different collection or a detached route.
    final baseline = _receipts[displayed];
    if (baseline == null) throw StateError('Reload backup preferences');
    await runtime.withCoreCollection((backend, location) async {
      _require(baseline.owner);
      if (!attached() ||
          !identical(backend, baseline.owner.backend) ||
          location != baseline.path) {
        throw StateError('Collection changed');
      }
      await write(location);
    }, exclusive: true);
  }

  CoreCollectionServices get core =>
      CoreCollectionServices(runtime.runCoreServiceMethod);
  Future<Map<StudySetting, int>> load({bool verifyBackupWrite = false}) async {
    check();
    if (native) {
      final captured = _capture();
      final uncertainAtStart = _gate.uncertain;
      final location = await runtime.currentCoreCollectionLocation();
      _require(captured);
      try {
        pruning =
            await SharedPreferencesAsync().getBool(pruningKey(location)) ??
            false;
      } on Object {
        pruning = false;
      }
      _require(captured);
      final p = await runtime.withCoreCollection((backend, path) {
        _require(captured);
        if (!identical(backend, captured.backend) || path != location) {
          throw StateError('Collection changed');
        }
        return CoreCollectionServices(
          (s, m, r) => backend.runServiceMethod(s, m, r),
        ).getPreferences();
      }, exclusive: true);
      _require(captured);
      final values = {
        StudySetting.rollover: p.scheduling.rollover,
        StudySetting.ahead: p.scheduling.learnAheadSecs,
        StudySetting.limit: p.reviewing.timeLimitSecs,
        StudySetting.interval: p.backups.minimumIntervalMins,
        StudySetting.daily: p.backups.daily,
        StudySetting.weekly: p.backups.weekly,
        StudySetting.monthly: p.backups.monthly,
      };
      if (verifyBackupWrite &&
          uncertainAtStart != null &&
          identical(_gate.uncertain, uncertainAtStart) &&
          identical(uncertainAtStart.owner.backend, captured.backend) &&
          uncertainAtStart.owner.profile == captured.profile &&
          uncertainAtStart.path == location) {
        // A completed normal sync may have advanced the advisory epoch.
        // This fresh, stable read verifies the same physical collection; it
        // never replays the old write or revives pre-recovery receipts.
        _gate.uncertain = null;
        _gate.generation = Object();
      }
      final receipt = (
        generation: _gate.generation,
        owner: captured,
        path: location,
        limits: p.backups.deepCopy(),
      );
      _receipts[values] = receipt;
      _latest = receipt;

      return values;
    }
    final storage = runtime.storage!;
    int read(String key, int fallback) {
      final v = storage.readCollectionConfig(key);
      return v is int ? v : fallback;
    }

    return {
      if (read(
            'schedVer',
            storage.readLegacyCollectionConfigInt('schedVer') ?? 1,
          ) ==
          2)
        StudySetting.rollover: read('rollover', 4),
      StudySetting.ahead: read('collapseTime', 1200),
      StudySetting.limit: read(
        'timeLim',
        storage.readLegacyCollectionConfigInt('timeLim') ?? 0,
      ),
      StudySetting.hours: read(autoBackupHoursKey, 0),
      StudySetting.days: read(autoBackupDaysKey, 30),
    };
  }

  Future<void> save(
    StudySetting key,
    int value, {
    Map<StudySetting, int>? displayed,
    bool Function()? attached,
  }) async {
    check();
    if (value < key.min || value > key.max) {
      throw RangeError.range(value, key.min, key.max);
    }
    if (native && _backupKey(key)) {
      return _saveBackup(key, value, displayed, attached);
    }
    if (native) {
      final p = await core.getPreferences();
      check();
      switch (key) {
        case StudySetting.rollover:
          p.scheduling.rollover = value;
        case StudySetting.ahead:
          p.scheduling.learnAheadSecs = value;
        case StudySetting.limit:
          p.reviewing.timeLimitSecs = value;
        default:
          throw ArgumentError.value(key);
      }
      await core.setPreferences(p);
    } else {
      final configKey = switch (key) {
        StudySetting.rollover => 'rollover',
        StudySetting.ahead => 'collapseTime',
        StudySetting.limit => 'timeLim',
        StudySetting.hours => autoBackupHoursKey,
        StudySetting.days => autoBackupDaysKey,
        _ => throw ArgumentError.value(key),
      };
      await runtime.storage!.writeCollectionConfig(configKey, value);
    }
    if ((await load())[key] != value) {
      throw StateError('Preference did not persist');
    }
  }
}

class StudyPreferencesScreen extends StatefulWidget {
  const StudyPreferencesScreen({
    super.key,
    required this.settings,
    required this.flows,
  });
  final StudyPreferences settings;
  final BackupHistoryActions flows;
  @override
  State<StudyPreferencesScreen> createState() => _StudyState();
}

class _StudyState extends State<StudyPreferencesScreen> {
  late Future<Map<StudySetting, int>> data = widget.settings.load();
  bool busy = false;
  Object view = Object();
  @override
  void didUpdateWidget(StudyPreferencesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.settings, oldWidget.settings) ||
        !identical(widget.flows, oldWidget.flows)) {
      view = Object();
      busy = false;
      data = widget.settings.load();
    }
  }

  Future<void> run(Future<void> Function() operation) async {
    if (busy) return;
    final token = view;
    setState(() => busy = true);
    try {
      await operation();
    } catch (e) {
      if (mounted && identical(token, view)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.preferencesSaveFailed('$e'),
            ),
          ),
        );
      }
    } finally {
      if (mounted && identical(token, view)) {
        setState(() {
          busy = false;
          if (!widget.settings.needsBackupReload) data = widget.settings.load();
        });
      }
    }
  }

  Future<T?> ownedDialog<T>(
    Widget Function(BuildContext, void Function(T?)) builder,
  ) {
    final parent = ModalRoute.of(context);
    final token = view;
    if (parent == null || !parent.isCurrent) return Future.value(null);
    final navigator = Navigator.of(context);
    late final DialogRoute<T> dialog;
    dialog = DialogRoute<T>(
      context: context,
      builder: (context) => builder(context, (result) {
        if (!navigator.mounted ||
            !identical(dialog.navigator, navigator) ||
            !dialog.isCurrent) {
          return;
        }
        navigator.pop<T>(
          mounted && identical(token, view) && parent.isActive ? result : null,
        );
      }),
    );
    return navigator.push<T>(dialog);
  }

  Future<void> edit(StudySetting key, Map<StudySetting, int> values) async {
    final old = values[key]!;
    final token = view;
    final route = ModalRoute.of(context);
    final settings = widget.settings;
    bool attached() =>
        mounted && identical(token, view) && route?.isCurrent == true;
    final s = AppLocalizations.of(context)!;
    int? next;
    final result = await ownedDialog<int>(
      (context, finish) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          scrollable: true,
          title: Text(key.label(s)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: '$old',
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  helperText: '${key.min} – ${key.max}',
                ),
                onChanged: (v) => refresh(() => next = int.tryParse(v)),
              ),
              if (next != null) Text('$old → $next'),
              if (key.index >= StudySetting.interval.index)
                Text(settings.native ? s.studyCoreHelp : s.studyWebHelp),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => finish(null),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed:
                  next != null &&
                      next != old &&
                      next! >= key.min &&
                      next! <= key.max
                  ? () => finish(next)
                  : null,
              child: Text(s.studyConfirm),
            ),
          ],
        ),
      ),
    );
    if (!attached() || result == null) return;
    if (settings.native &&
        result < old &&
        {
          StudySetting.daily,
          StudySetting.weekly,
          StudySetting.monthly,
        }.contains(key)) {
      settings._requireDisplayed(values);
      if (!await preview(
        {...values, key: result},
        confirmReduction: true,
        baseline: values,
      )) {
        return;
      }
      if (!attached()) return;
    }
    await settings.save(key, result, displayed: values, attached: attached);
  }

  Future<bool> preview(
    Map<StudySetting, int> values, {
    bool confirmReduction = false,
    Map<StudySetting, int>? baseline,
  }) async {
    final s = AppLocalizations.of(context)!;
    final token = view;
    final route = ModalRoute.of(context);
    bool attached() =>
        mounted && identical(token, view) && route?.isCurrent == true;
    final settings = widget.settings;
    final flows = widget.flows;
    if (!attached()) return false;
    Future<void> verify() async {
      if (settings.native) {
        await settings._withDisplayedLimits(
          baseline ?? values,
          attached,
          (_) async {},
        );
      }
    }

    await verify();
    if (!attached()) return false;
    final history = settings.native
        ? await flows.listBackupHistory()
        : const <CoreBackupHistoryEntry>[];
    if (!mounted || !attached()) return false;
    final native = settings.native;
    final lines = native
        ? [
            s.studyCoreHelp,
            for (final key in [
              StudySetting.daily,
              StudySetting.weekly,
              StudySetting.monthly,
            ])
              '${key.label(s)}: ${values[key]}',
            s.studyHistory,
            ...nativeRetentionPreview(
              history
                  .where(
                    (h) => path.basename(path.dirname(h.path)) == 'automatic',
                  )
                  .map((h) => h.path),
              DateTime.now(),
              daily: values[StudySetting.daily]!,
              weekly: values[StudySetting.weekly]!,
              monthly: values[StudySetting.monthly]!,
            ),
          ]
        : await (flows as SnapshotRetentionActions).verifiedCandidates(
            values[StudySetting.days]!,
          );
    if (!mounted || !attached()) return false;
    await verify();
    if (!mounted || !attached()) return false;
    final remove = await ownedDialog<bool>(
      (context, finish) => AlertDialog(
        scrollable: true,
        title: Text(s.studyPreview),
        content: SelectableText(
          lines.isEmpty ? s.studyEmpty : lines.join('\n'),
        ),
        actions: [
          if (confirmReduction)
            FilledButton(
              onPressed: () => finish(true),
              child: Text(s.studyConfirm),
            ),
          if (!native && lines.isNotEmpty)
            TextButton(
              onPressed: () => finish(true),
              child: Text(s.studyDelete),
            ),
          TextButton(
            onPressed: () => finish(null),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
    if (!mounted || !attached() || remove != true) return false;
    if (native) return confirmReduction;
    final confirm = await ownedDialog<bool>(
      (context, finish) => AlertDialog(
        scrollable: true,
        title: Text(s.studyDelete),
        content: Text(s.studyDeleteWarning),
        actions: [
          TextButton(
            onPressed: () => finish(null),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => finish(true),
            child: Text(s.studyDelete),
          ),
        ],
      ),
    );
    if (attached() && confirm == true) {
      settings.check();
      await (flows as SnapshotRetentionActions).verifiedCandidates(
        values[StudySetting.days]!,
        confirmed: lines,
      );
    }
    return true;
  }

  Widget reloadButton() => IconButton(
    tooltip: MaterialLocalizations.of(context).refreshIndicatorSemanticLabel,
    icon: const Icon(Icons.refresh),
    onPressed: busy
        ? null
        : () => setState(() {
            data = widget.settings.load(verifyBackupWrite: true);
          }),
  );

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.studySettings)),
      body: SafeArea(
        child: FutureBuilder<Map<StudySetting, int>>(
          future: data,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.preferencesLoadFailed('${snapshot.error}')),
                    if (widget.settings.needsBackupReload) reloadButton(),
                  ],
                ),
              );
            }
            final values = snapshot.data;
            if (values == null) {
              return const Center(child: CircularProgressIndicator());
            }
            final settings = widget.settings;
            final token = view;
            final route = ModalRoute.of(context);
            bool attached() =>
                mounted && identical(token, view) && route?.isCurrent == true;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(s.studyClock),
                if (widget.settings.needsBackupReload) reloadButton(),
                if (widget.settings.native)
                  SwitchListTile(
                    title: Text(s.studyPrune),
                    value: widget.settings.pruning,
                    onChanged:
                        busy ||
                            (widget.settings.needsBackupReload &&
                                !widget.settings.pruning)
                        ? null
                        : (enabled) => run(() async {
                            if (!attached()) return;
                            if (enabled &&
                                !await preview(
                                  values,
                                  confirmReduction: true,
                                )) {
                              return;
                            }
                            if (attached()) {
                              await settings.setPruning(
                                enabled,
                                displayed: values,
                                attached: attached,
                              );
                            }
                          }),
                  ),
                for (final entry in values.entries)
                  ListTile(
                    title: Text(entry.key.label(s)),
                    subtitle: Text('${entry.value}'),
                    enabled:
                        !busy &&
                        !(_backupKey(entry.key) &&
                            widget.settings.needsBackupReload),
                    onTap: () {
                      if (attached()) run(() => edit(entry.key, values));
                    },
                  ),
                Text(widget.settings.native ? s.studyCoreHelp : s.studyWebHelp),
                OutlinedButton(
                  onPressed: busy || widget.settings.needsBackupReload
                      ? null
                      : () => run(() async {
                          if (attached()) await preview(values);
                        }),
                  child: Text(s.studyPreview),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
