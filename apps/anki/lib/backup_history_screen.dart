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
  DialogRoute<bool>? _confirmation;

  Future<bool?> _confirm({
    required BuildContext context,
    required WidgetBuilder builder,
  }) async {
    if (_confirmation != null) return false;
    final flows = widget.flows;
    final backend = flows is CoreCollectionFlows
        ? flows.collections.coreBackend
        : null;
    final route = DialogRoute<bool>(context: context, builder: builder);
    _confirmation = route;
    try {
      final result = await Navigator.of(
        context,
        rootNavigator: true,
      ).push(route);
      return mounted &&
          identical(flows, widget.flows) &&
          (flows is! CoreCollectionFlows ||
              identical(backend, flows.collections.coreBackend)) &&
          result == true;
    } finally {
      _confirmation = null;
    }
  }

  @override
  void initState() {
    super.initState();
    _history = widget.flows.listBackupHistory();
  }

  @override
  void didUpdateWidget(covariant BackupHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.flows, widget.flows)) {
      _history = widget.flows.listBackupHistory();
      final route = _confirmation;
      if (route != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (route.isActive) route.navigator?.removeRoute(route);
        });
      }
    }
  }

  Future<void> _portable(
    PortableBackupActions actions,
    bool restore, {
    CollectionPackageActions? package,
  }) async {
    if (_creating || _restoring) return;
    final actionsAtStart = widget.flows;
    final s = AppLocalizations.of(context)!;
    setState(() => _restoring = true);
    try {
      if (restore) {
        final restored = await actions.importPortable((name) async {
          if (!mounted || !identical(widget.flows, actionsAtStart)) {
            return false;
          }
          final confirmed = await _confirm(
            context: context,
            builder: (context) => AlertDialog(
              scrollable: true,
              title: Text(s.backupRestoreConfirmTitle),
              content: Text('$name\n\n${s.portableReplace}'),
              actions: [
                TextButton(
                  autofocus: true,
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(s.cancel),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(s.backupRestoreAction),
                ),
              ],
            ),
          );
          return confirmed == true &&
              mounted &&
              identical(widget.flows, actionsAtStart);
        });
        if (!restored || !mounted || !identical(widget.flows, actionsAtStart)) {
          return;
        }
        await widget.onRestoreCompleted?.call();
        if (!mounted || !identical(widget.flows, actionsAtStart)) return;
        setState(() {
          _history = widget.flows.listBackupHistory();
        });
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(s.backupRestoreSuccess)));
      } else {
        if (package != null) {
          await package.downloadCollectionPackage();
        } else {
          await actions.downloadPortable();
        }
      }
    } on Object catch (error) {
      if (mounted && identical(widget.flows, actionsAtStart)) {
        final reason = error.toString().contains('could not be reopened')
            ? s.packageRecovery
            : RegExp(
                "too many (package entries|media files)",
                caseSensitive: false,
              ).hasMatch(error.toString())
            ? s.packageEntries
            : RegExp(
                'storage|quota|MiB|size limit|too many',
                caseSensitive: false,
              ).hasMatch(error.toString())
            ? s.packageCapacity
            : s.packageInvalid;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              restore
                  ? s.backupRestoreFailed(reason)
                  : s.backupCreateFailed(reason),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  Future<void> _bridge(SnapshotBridgeActions actions, bool upload) async {
    final strings = AppLocalizations.of(context)!;
    final owner = widget.flows;
    var input = '';
    final label = upload ? strings.bridgeUpload : strings.bridgeDownload;
    final token = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(label),
        content: TextField(
          autofocus: true,
          obscureText: true,
          enableSuggestions: false,
          autocorrect: false,
          decoration: InputDecoration(labelText: strings.bridgeToken),
          onChanged: (v) => input = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, input),
            child: Text(strings.noteEditorDone),
          ),
        ],
      ),
    );
    input = '';
    if (!mounted ||
        !identical(owner, widget.flows) ||
        token == null ||
        token.isEmpty) {
      return;
    }
    setState(() => _restoring = true);
    try {
      final done = await actions.transferSnapshot(
        token,
        upload: upload,
        confirm: (version) async {
          if (!mounted || !identical(owner, widget.flows)) return false;
          return await _confirm(
                context: context,
                builder: (c) => AlertDialog(
                  scrollable: true,
                  title: Text(label),
                  content: Text(
                    upload
                        ? strings.bridgeOverwrite +
                              (version == null
                                  ? ''
                                  : '\n${version.substring(1, 13)}')
                        : strings.bridgeReplace,
                  ),
                  actions: [
                    TextButton(
                      autofocus: true,
                      onPressed: () => Navigator.pop(c, false),
                      child: Text(strings.cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(label),
                    ),
                  ],
                ),
              ) ==
              true;
        },
      );
      if (!mounted || !identical(owner, widget.flows) || !done) return;
      if (!upload) {
        await widget.onRestoreCompleted?.call();
      }
      if (mounted && identical(widget.flows, owner)) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.bridgeDone)));
      }
    } catch (_) {
      if (mounted && identical(widget.flows, owner)) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.bridgeFailed)));
      }
    } finally {
      if (mounted) {
        setState(() {
          if (identical(widget.flows, owner)) _history = owner.listBackupHistory();
          _restoring = false;
        });
      }
    }
  }

  Future<void> _createBackup() async {
    final owner = widget.flows;
    setState(() => _creating = true);
    final strings = AppLocalizations.of(context)!;
    try {
      final created = await owner.createBackup(force: true);
      if (!mounted || !identical(owner, widget.flows)) return;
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
    } on Object {
      if (!mounted || !identical(owner, widget.flows)) return;
      ScaffoldMessenger.of(context).showSnackBar(
        // Exception text can contain profile paths, package contents or other
        // implementation details. Keep release UI actionable without exposing it.
        SnackBar(content: Text(strings.backupCreateFailed(strings.tryAgain))),
      );
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  void _reloadHistory() {
    if (!mounted || _creating || _restoring) return;
    setState(() {
      _history = widget.flows.listBackupHistory();
    });
  }

  Future<void> _confirmRestore(CoreBackupHistoryEntry backup) async {
    if (_creating || _restoring) return;
    final flowsAtStart = widget.flows;
    final strings = AppLocalizations.of(context)!;
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(backup.modified);
    final confirmed = await _confirm(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.backupRestoreConfirmTitle),
        content: Text(
          widget.flows.isBrowserLocal && backup.path.endsWith('.ankibackup')
              ? '${path.basename(backup.path)} · $date\n\n${strings.portableReplace}'
              : strings.backupRestoreConfirmBody(
                  date,
                  path.basename(backup.path),
                ),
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
    if (confirmed != true ||
        !mounted ||
        !identical(widget.flows, flowsAtStart)) {
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.removeCurrentSnackBar();
    setState(() => _restoring = true);
    final onRestoreCompleted = widget.onRestoreCompleted;
    try {
      await flowsAtStart.restoreBackup(backup);
      if (!mounted || !identical(widget.flows, flowsAtStart)) return;
      await onRestoreCompleted?.call();
      if (!mounted || !identical(widget.flows, flowsAtStart)) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.backupRestoreSuccess)));
      final history = widget.flows.listBackupHistory();
      setState(() {
        _history = history;
      });
    } on Object {
      if (!mounted || !identical(widget.flows, flowsAtStart)) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.backupRestoreFailed(strings.tryAgain))),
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
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(strings.backupHistoryLoadFailed(strings.tryAgain)),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        key: const ValueKey('backup-history-retry'),
                        onPressed: _reloadHistory,
                        icon: const Icon(Icons.refresh),
                        label: Text(strings.tryAgain),
                      ),
                    ],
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
                      if (widget.flows case final SnapshotBridgeActions bridge
                          when bridge.bridgeAvailable) ...[
                        const Divider(height: 32),
                        Text(strings.bridgeHint),
                        for (final upload in [true, false])
                          OutlinedButton(
                            onPressed: _creating || _restoring
                                ? null
                                : () => _bridge(bridge, upload),
                            child: Text(
                              upload
                                  ? strings.bridgeUpload
                                  : strings.bridgeDownload,
                            ),
                          ),
                      ],
                      if (widget.flows
                          case final PortableBackupActions actions) ...[
                        const Divider(height: 32),
                        Text(strings.portableNotice),
                        if (widget.flows
                            case final CollectionPackageActions package)
                          OutlinedButton(
                            onPressed: _creating || _restoring
                                ? null
                                : () => _portable(
                                    actions,
                                    false,
                                    package: package,
                                  ),
                            child: Text(strings.downloadColpkg),
                          ),
                        OutlinedButton(
                          onPressed: _creating || _restoring
                              ? null
                              : () => _portable(actions, false),
                          child: Text(strings.portableDownload),
                        ),
                        OutlinedButton(
                          onPressed: _creating || _restoring
                              ? null
                              : () => _portable(actions, true),
                          child: Text(strings.portableImport),
                        ),
                      ],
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
