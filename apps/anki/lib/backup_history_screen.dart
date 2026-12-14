/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;

import 'core_collection_flows.dart';
import 'l10n/app_localizations.dart';

/// Native Core backup history for the currently active profile.
final class BackupHistoryScreen extends StatefulWidget {
  const BackupHistoryScreen({
    required this.flows,
    this.onRestoreCompleted,
    super.key,
  });

  final BackupHistoryActions flows;
  final Future<void> Function()? onRestoreCompleted;

  @override
  State<BackupHistoryScreen> createState() => _BackupHistoryScreenState();
}

final class _BackupHistoryScreenState extends State<BackupHistoryScreen> {
  late Future<List<CoreBackupHistoryEntry>> _history;
  bool _creating = false;
  bool _restoring = false;

  @override
  void initState() {
    super.initState();
    _history = widget.flows.listBackupHistory();
  }

  Future<void> _createBackup() async {
    setState(() => _creating = true);
    final strings = AppLocalizations.of(context)!;
    try {
      final created = await widget.flows.createBackup(force: true);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            created ? strings.backupCreated : strings.backupSkipped,
          ),
        ),
      );
      final history = widget.flows.listBackupHistory();
      setState(() {
        _history = history;
      });
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.backupCreateFailed(error.toString()))),
      );
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _confirmRestore(CoreBackupHistoryEntry backup) async {
    if (_creating || _restoring) return;
    final strings = AppLocalizations.of(context)!;
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(backup.modified);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.backupRestoreConfirmTitle),
        content: Text(
          strings.backupRestoreConfirmBody(date, path.basename(backup.path)),
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(strings.backupRestoreAction),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.removeCurrentSnackBar();
    setState(() => _restoring = true);
    final onRestoreCompleted = widget.onRestoreCompleted;
    try {
      await widget.flows.restoreBackup(backup);
      await onRestoreCompleted?.call();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.backupRestoreSuccess)));
      final history = widget.flows.listBackupHistory();
      setState(() {
        _history = history;
      });
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.backupRestoreFailed(error.toString()))),
      );
      final history = widget.flows.listBackupHistory();
      setState(() {
        _history = history;
      });
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return PopScope<void>(
      canPop: !_restoring,
      child: Scaffold(
        appBar: AppBar(title: Text(strings.backupHistoryTitle)),
        body: FutureBuilder<List<CoreBackupHistoryEntry>>(
          future: _history,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    strings.backupHistoryLoadFailed('${snapshot.error}'),
                  ),
                ),
              );
            }
            final backups = snapshot.data!;
            return ListView(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.flows.isBrowserLocal) ...[
                        Text(strings.backupWebNotice),
                        const SizedBox(height: 12),
                      ],
                      FilledButton.icon(
                        onPressed: _creating || _restoring
                            ? null
                            : _createBackup,
                        icon: _creating || _restoring
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.backup),
                        label: Text(strings.backupCreateNow),
                      ),
                    ],
                  ),
                ),
                if (backups.isEmpty)
                  ListTile(title: Text(strings.backupHistoryEmpty))
                else
                  for (final backup in backups)
                    ListTile(
                      onTap: _creating || _restoring
                          ? null
                          : () => _confirmRestore(backup),
                      leading: const Icon(Icons.archive_outlined),
                      title: Text(path.basename(backup.path)),
                      subtitle: Text(
                        strings.backupFileSize(
                          MaterialLocalizations.of(context)
                              .formatMediumDate(backup.modified),
                          _formatBytes(backup.size),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
