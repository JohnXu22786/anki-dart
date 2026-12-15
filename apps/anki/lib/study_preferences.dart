/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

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
  interval(1, 525600),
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

  bool pruning = false;
  Future<void> setPruning(bool enabled) async {
    check();
    final location = await runtime.currentCoreCollectionLocation();
    check();
    await SharedPreferencesAsync().setBool(pruningKey(location), enabled);
  }

  CoreCollectionServices get core =>
      CoreCollectionServices(runtime.runCoreServiceMethod);
  Future<Map<StudySetting, int>> load() async {
    check();
    if (native) {
      final location = await runtime.currentCoreCollectionLocation();
      check();
      try {
        pruning =
            await SharedPreferencesAsync().getBool(pruningKey(location)) ??
            false;
      } on Object {
        pruning = false;
      }
      check();
      final p = await core.getPreferences();
      check();
      return {
        StudySetting.rollover: p.scheduling.rollover,
        StudySetting.ahead: p.scheduling.learnAheadSecs,
        StudySetting.limit: p.reviewing.timeLimitSecs,
        StudySetting.interval: p.backups.minimumIntervalMins,
        StudySetting.daily: p.backups.daily,
        StudySetting.weekly: p.backups.weekly,
        StudySetting.monthly: p.backups.monthly,
      };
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

  Future<void> save(StudySetting key, int value) async {
    check();
    if (value < key.min || value > key.max) {
      throw RangeError.range(value, key.min, key.max);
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
        case StudySetting.interval:
          p.backups.minimumIntervalMins = value;
        case StudySetting.daily:
          p.backups.daily = value;
        case StudySetting.weekly:
          p.backups.weekly = value;
        case StudySetting.monthly:
          p.backups.monthly = value;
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
  Future<void> run(Future<void> Function() operation) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await operation();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.preferencesSaveFailed('$e'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          data = widget.settings.load();
        });
      }
    }
  }

  Future<void> edit(StudySetting key, int old) async {
    final s = AppLocalizations.of(context)!;
    int? next;
    final result = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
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
                Text(widget.settings.native ? s.studyCoreHelp : s.studyWebHelp),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed:
                  next != null &&
                      next != old &&
                      next! >= key.min &&
                      next! <= key.max
                  ? () => Navigator.pop(context, next)
                  : null,
              child: Text(s.studyConfirm),
            ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    if (widget.settings.native &&
        result < old &&
        {
          StudySetting.daily,
          StudySetting.weekly,
          StudySetting.monthly,
        }.contains(key)) {
      final values = await widget.settings.load();
      if (!mounted || values[key] != old) return;
      if (!await preview({...values, key: result}, confirmReduction: true)) {
        return;
      }
      if (!mounted) return;
    }
    await widget.settings.save(key, result);
  }

  Future<bool> preview(
    Map<StudySetting, int> values, {
    bool confirmReduction = false,
  }) async {
    final s = AppLocalizations.of(context)!;
    final history = widget.settings.native
        ? await widget.flows.listBackupHistory()
        : const <CoreBackupHistoryEntry>[];
    if (!mounted) return false;
    final native = widget.settings.native;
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
        : await (widget.flows as SnapshotRetentionActions).verifiedCandidates(
            values[StudySetting.days]!,
          );
    if (!mounted) return false;
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(s.studyPreview),
        content: SelectableText(
          lines.isEmpty ? s.studyEmpty : lines.join('\n'),
        ),
        actions: [
          if (confirmReduction)
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.studyConfirm),
            ),
          if (!native && lines.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.studyDelete),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      ),
    );
    if (!mounted || remove != true) return false;
    if (native) return confirmReduction;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(s.studyDelete),
        content: Text(s.studyDeleteWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.studyDelete),
          ),
        ],
      ),
    );
    if (mounted && confirm == true) {
      widget.settings.check();
      await (widget.flows as SnapshotRetentionActions).verifiedCandidates(
        values[StudySetting.days]!,
        confirmed: lines,
      );
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.studySettings)),
      body: SafeArea(
        child: FutureBuilder<Map<StudySetting, int>>(
          future: data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text(s.preferencesLoadFailed('${snapshot.error}')),
              );
            }
            final values = snapshot.data;
            if (values == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(s.studyClock),
                if (widget.settings.native)
                  SwitchListTile(
                    title: Text(s.studyPrune),
                    value: widget.settings.pruning,
                    onChanged: busy
                        ? null
                        : (enabled) => run(() async {
                            if (enabled &&
                                !await preview(values, confirmReduction: true)) {
                              return;
                            }
                            if (mounted) {
                              await widget.settings.setPruning(enabled);
                            }
                          }),
                  ),
                for (final entry in values.entries)
                  ListTile(
                    title: Text(entry.key.label(s)),
                    subtitle: Text('${entry.value}'),
                    enabled: !busy,
                    onTap: () => run(() => edit(entry.key, entry.value)),
                  ),
                Text(widget.settings.native ? s.studyCoreHelp : s.studyWebHelp),
                OutlinedButton(
                  onPressed: busy
                      ? null
                      : () => run(() async {
                          await preview(values);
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
