/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';
import 'statistics_media_repository.dart';

/// User-facing Media Check backed by the active collection's MediaService.
final class MediaCheckScreen extends StatefulWidget {
  const MediaCheckScreen({required this.provider, super.key});

  final StatisticsMediaProvider provider;

  @override
  State<MediaCheckScreen> createState() => _MediaCheckScreenState();
}

final class _MediaCheckScreenState extends State<MediaCheckScreen> {
  late Future<MediaCheckResponse> _result;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _result = widget.provider.checkMedia();
  }

  void _reload() {
    final result = widget.provider.checkMedia();
    setState(() {
      _result = result;
    });
  }

  Future<void> _trashUnused(List<String> files) async {
    final strings = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(strings.mediaCheckConfirmTrash),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.mediaCheckDeleteUnused),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _perform(() => widget.provider.trashUnusedMedia(files));
  }

  Future<void> _emptyTrash() async {
    final strings = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(strings.mediaCheckConfirmEmptyTrash),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.mediaCheckEmptyTrash),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _perform(widget.provider.emptyMediaTrash);
    }
  }

  Future<void> _tagMissingNotes() async {
    final result = await _result;
    if (!mounted) return;
    setState(() => _busy = true);
    try {
      final tag = AppLocalizations.of(context)!.mediaCheckMissingTag
          .replaceAll(RegExp(r'\s+'), '-');
      final count = await widget.provider.tagMissingMediaNotes(
        result.missingMediaNotes,
        tag: tag,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.mediaCheckTagged(count),
            ),
          ),
        );
      }
      if (mounted) _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.mediaCheckActionFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _perform(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) _reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.mediaCheckActionFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.mediaCheck),
        actions: [
          IconButton(
            tooltip: strings.mediaCheckRetry,
            onPressed: _busy ? null : _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<MediaCheckResponse>(
        future: _result,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: Semantics(
                label: strings.mediaCheckLoading,
                child: const CircularProgressIndicator(),
              ),
            );
          }
          if (snapshot.hasError) {
            final unavailable = snapshot.error is UnsupportedError;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      unavailable
                          ? strings.mediaCheckUnavailable
                          : strings.mediaCheckFailed,
                    ),
                  ),
                  if (!unavailable)
                    FilledButton(
                      onPressed: _reload,
                      child: Text(strings.mediaCheckRetry),
                    ),
                ],
              ),
            );
          }
          final result = snapshot.data!;
          return Stack(
            children: [
              ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (!widget.provider.isCoreStatisticsAvailable)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(strings.mediaCheckLocalLimitations),
                    ),
                  if (!widget.provider.isCoreStatisticsAvailable) ...[
                    Text(
                      strings.mediaCheckDynamicReferences,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (result.uncertain.isEmpty)
                      Text(strings.mediaCheckNoDynamic),
                    for (final value in result.uncertain)
                      ListTile(title: Text(value)),
                  ],
                  if (result.report.trim().isNotEmpty) Text(result.report),
                  Text(
                    strings.mediaCheckMissing,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (result.missing.isEmpty)
                    ListTile(title: Text(strings.mediaCheckNoMissing))
                  else
                    for (final filename in result.missing)
                      ListTile(title: Text(filename)),
                  if (widget.provider.canModifyMedia &&
                      result.missingMediaNotes.isNotEmpty)
                    FilledButton.icon(
                      onPressed: _busy ? null : _tagMissingNotes,
                      icon: const Icon(Icons.label_outline),
                      label: Text(strings.mediaCheckTagMissing),
                    ),
                  const Divider(),
                  Text(
                    strings.mediaCheckUnused,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  if (result.unused.isEmpty)
                    ListTile(title: Text(strings.mediaCheckNoUnused))
                  else ...[
                    for (final filename in result.unused)
                      ListTile(title: Text(filename)),
                    if (widget.provider.canModifyMedia) ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _trashUnused(result.unused),
                        icon: const Icon(Icons.delete_outline),
                        label: Text(strings.mediaCheckDeleteUnused),
                      ),
                    ],
                  ],
                  if (widget.provider.canModifyMedia && result.haveTrash)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 8),
                          child: Text(strings.mediaCheckTrashAvailable),
                        ),
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () =>
                                    _perform(widget.provider.restoreMediaTrash),
                          child: Text(strings.mediaCheckRestoreTrash),
                        ),
                        OutlinedButton(
                          onPressed: _busy ? null : _emptyTrash,
                          child: Text(strings.mediaCheckEmptyTrash),
                        ),
                      ],
                    ),
                ],
              ),
              if (_busy) const LinearProgressIndicator(),
            ],
          );
        },
      ),
    );
  }
}
