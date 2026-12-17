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
  int _epoch = 0;
  bool _busy = false;
  final _selected = <String>{};

  @override
  void didUpdateWidget(covariant MediaCheckScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.provider, widget.provider)) {
      _epoch++;
      _selected.clear();
      _busy = false;
      _result = widget.provider.checkMedia();
    }
  }

  @override
  void initState() {
    super.initState();
    _result = widget.provider.checkMedia();
  }

  void _reload() {
    final result = widget.provider.checkMedia();
    setState(() {
      _selected.clear();
      _result = result;
    });
  }

  Future<void> _trashUnused(
    List<String> files,
    MediaCheckResponse report,
  ) async {
    final epoch = _epoch;
    final provider = widget.provider;
    final strings = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        content: Text(
          [
            widget.provider.isCoreStatisticsAvailable
                ? strings.mediaCheckConfirmTrash
                : strings.mediaTrashSelected(files.length),
            ...files.take(50),
            if (files.length > 50) '… (${files.length})',
          ].join('\n'),
        ),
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
    if (confirmed != true || !mounted || epoch != _epoch) return;
    await _perform(
      () =>
          report.moveSelected?.call(files) ?? provider.trashUnusedMedia(files),
    );
  }

  Future<void> _emptyTrash(MediaCheckResponse report) async {
    if (_busy) return;
    final epoch = _epoch;
    final provider = widget.provider;
    final purge = report.purge;
    if (purge != null) {
      final s = AppLocalizations.of(context)!;
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(
            '${s.mediaCheckEmptyTrash} (${report.trashNames.length})',
          ),
          content: Text(report.trashNames.join('\n')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(s.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.mediaCheckEmptyTrash),
            ),
          ],
        ),
      );
      if (!mounted || proceed != true || epoch != _epoch) return;
    }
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
    if (confirmed == true && mounted && epoch == _epoch) {
      await _perform(
        purge ?? provider.emptyMediaTrash,
        refreshTrashOnFailure: purge != null,
      );
    }
  }

  Future<void> _tagMissingNotes() async {
    final epoch = _epoch;
    final provider = widget.provider;
    final result = await _result;
    if (!mounted || _busy || epoch != _epoch) return;
    setState(() => _busy = true);
    try {
      final tag = AppLocalizations.of(context)!.mediaCheckMissingTag
          .replaceAll(RegExp(r'\s+'), '-');
      final count =
          await (result.tagLocal?.call(tag) ??
              provider.tagMissingMediaNotes(
                result.missingMediaNotes,
                tag: tag,
              ));
      if (mounted && epoch == _epoch) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.mediaCheckTagged(count),
            ),
          ),
        );
      }
      if (mounted && epoch == _epoch) _reload();
    } catch (_) {
      if (mounted && epoch == _epoch) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.mediaCheckActionFailed),
          ),
        );
      }
    } finally {
      if (mounted && epoch == _epoch) setState(() => _busy = false);
    }
  }

  Future<void> _perform(
    Future<void> Function() action, {
    bool refreshTrashOnFailure = false,
  }) async {
    if (_busy) return;
    final epoch = _epoch;
    setState(() => _busy = true);
    try {
      await action();
      if (mounted && epoch == _epoch) _reload();
    } catch (_) {
      if (mounted && epoch == _epoch) {
        var remaining = const <String>[];
        if (refreshTrashOnFailure) {
          try {
            final refreshed = await widget.provider.checkMedia();
            if (mounted && epoch == _epoch) {
              setState(() {
                _selected.clear();
                _result = Future.value(refreshed);
              });
              remaining = refreshed.trashNames;
            }
          } catch (_) {
            // Keep the original failure visible if refreshing also fails.
          }
        }
        if (!mounted || epoch != _epoch) return;
        final message = AppLocalizations.of(context)!.mediaCheckActionFailed;
        if (refreshTrashOnFailure) {
          await showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              scrollable: true,
              content: Text([message, ...remaining].join('\n')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(AppLocalizations.of(context)!.ok),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(message)));
        }
      }
    } finally {
      if (mounted && epoch == _epoch) setState(() => _busy = false);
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
          final local = !widget.provider.isCoreStatisticsAvailable;
          final selectable =
              local &&
              widget.provider.canModifyMedia &&
              result.uncertain.isEmpty;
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
                      (result.tagLocal != null ||
                          result.missingMediaNotes.isNotEmpty))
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
                      if (selectable)
                        CheckboxListTile(
                          title: Text(filename),
                          value: _selected.contains(filename),
                          onChanged: _busy
                              ? null
                              : (value) => setState(() {
                                  if (value == true) {
                                    _selected.add(filename);
                                  } else {
                                    _selected.remove(filename);
                                  }
                                }),
                        )
                      else
                        ListTile(title: Text(filename)),
                    if (widget.provider.canModifyMedia &&
                        (!local || selectable)) ...[
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: _busy || (local && _selected.isEmpty)
                            ? null
                            : () => _trashUnused(
                                local ? _selected.toList() : result.unused,
                                result,
                              ),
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
                        if (local) Text(strings.mediaRestoreConflicts),
                        OutlinedButton(
                          onPressed: _busy
                              ? null
                              : () => _perform(
                                  result.restoreLocal ??
                                      widget.provider.restoreMediaTrash,
                                ),
                          child: Text(strings.mediaCheckRestoreTrash),
                        ),
                        if (!local || result.purge != null)
                          OutlinedButton(
                            onPressed: _busy ? null : () => _emptyTrash(result),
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
