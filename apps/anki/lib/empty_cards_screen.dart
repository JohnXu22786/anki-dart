/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    show EmptyCardsReport;
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:html/dom.dart' as html_dom;
import 'package:html/parser.dart' as html_parser;

abstract interface class EmptyCardsProvider {
  bool get isEmptyCardsAvailable;

  Future<EmptyCardsReport> loadEmptyCards();

  Future<int> deleteEmptyCards(
    EmptyCardsReport report, {
    required bool preserveNotes,
  });
}

/// Optional capability used by the owner of the deck-picker route.
abstract interface class EmptyCardsReceiptProvider
    implements EmptyCardsProvider {
  Future<EmptyCardsDeletionResult> deleteEmptyCardsWithReceipt(
    EmptyCardsReport report, {
    required bool preserveNotes,
  });
}

enum EmptyCardsUndoOutcome { applied, unavailable, persistenceUnconfirmed }

final class EmptyCardsDeletionResult {
  const EmptyCardsDeletionResult({
    required this.count,
    this.persistenceUnconfirmed = false,
    this.isCurrent,
    this.canUndo,
    this.undo,
  });

  final int count;
  final bool persistenceUnconfirmed;
  final bool Function()? isCurrent;
  final bool Function()? canUndo;
  final Future<EmptyCardsUndoOutcome> Function(bool Function() routeIsCurrent)?
  undo;
}

/// Empty-card report and explicit delete confirmation.
final class EmptyCardsScreen extends StatefulWidget {
  const EmptyCardsScreen({
    required this.provider,
    this.onSearch,
    this.onDeletionResult,
    super.key,
  });

  final EmptyCardsProvider provider;
  final ValueChanged<String>? onSearch;
  final ValueChanged<EmptyCardsDeletionResult>? onDeletionResult;

  @override
  State<EmptyCardsScreen> createState() => _EmptyCardsScreenState();
}

final class _EmptyCardsScreenState extends State<EmptyCardsScreen> {
  late Future<EmptyCardsReport> _report;
  bool _preserveNotes = false;
  bool _deleting = false;
  ({
    EmptyCardsDeletionResult result,
    ValueChanged<EmptyCardsDeletionResult>? callback,
    ModalRoute<dynamic> route,
    EmptyCardsProvider provider,
  })?
  _completedDeletion;

  @override
  void initState() {
    super.initState();
    _report = widget.provider.loadEmptyCards();
  }

  @override
  void didUpdateWidget(EmptyCardsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.provider, widget.provider)) {
      _deleting = false;
      _completedDeletion = null;
      _report = widget.provider.loadEmptyCards();
    }
  }

  void _retry() => setState(() {
    _report = widget.provider.loadEmptyCards();
  });

  Future<void> _delete(EmptyCardsReport report, int cardCount) async {
    final route = ModalRoute.of(context);
    final provider = widget.provider;
    final onDeletionResult = widget.onDeletionResult;
    if (route == null || !route.isCurrent || _deleting) return;
    bool sameActiveRoute() =>
        mounted &&
        identical(widget.provider, provider) &&
        identical(ModalRoute.of(context), route) &&
        route.isActive;
    final preserveNotes = _preserveNotes;
    final strings = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: Text(strings.emptyCardsDelete),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${strings.emptyCardsDelete} ($cardCount)'),
            const SizedBox(height: 12),
            Semantics(
              key: const Key('confirm-preserve-notes'),
              checked: preserveNotes,
              label: strings.emptyCardsPreserveNotes,
              excludeSemantics: true,
              child: Row(
                children: [
                  Icon(
                    preserveNotes
                        ? Icons.check_box
                        : Icons.check_box_outline_blank,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(strings.emptyCardsPreserveNotes)),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(strings.emptyCardsDelete),
          ),
        ],
      ),
    );
    if (confirmed != true ||
        !sameActiveRoute() ||
        !route.isCurrent ||
        _deleting) {
      return;
    }
    setState(() => _deleting = true);

    final EmptyCardsDeletionResult result;
    try {
      result = provider is EmptyCardsReceiptProvider && onDeletionResult != null
          ? await provider.deleteEmptyCardsWithReceipt(
              report,
              preserveNotes: preserveNotes,
            )
          : EmptyCardsDeletionResult(
              count: await provider.deleteEmptyCards(
                report,
                preserveNotes: preserveNotes,
              ),
            );
    } on Object {
      if (!mounted) return;
      if (!sameActiveRoute()) return;
      setState(() {
        _deleting = false;
        _report = provider.loadEmptyCards();
      });
      if (route.isCurrent) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.emptyCardsDeleteFailed)));
      }
      return;
    }

    if (!sameActiveRoute()) return;
    setState(() {
      _deleting = false;
      _completedDeletion = (
        result: result,
        callback: onDeletionResult,
        route: route,
        provider: provider,
      );
    });
    // If another page or a dialog covered this one during deletion, leave it
    // alone. When users return, they can close this result from the same route.
    _finishDeletion(result, route, provider, onDeletionResult);
  }

  void _finishDeletion(
    EmptyCardsDeletionResult result,
    ModalRoute<dynamic> route,
    EmptyCardsProvider provider,
    ValueChanged<EmptyCardsDeletionResult>? onDeletionResult,
  ) {
    bool canPop() =>
        mounted &&
        identical(widget.provider, provider) &&
        identical(ModalRoute.of(context), route) &&
        route.isCurrent;
    if (!canPop()) return;
    final navigator = route.navigator;
    if (navigator == null) return;
    if (!(result.isCurrent?.call() ?? true)) {
      navigator.pop<int>();
      return;
    }

    onDeletionResult?.call(result);
    if (canPop()) navigator.pop<int>(result.count);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final completed = _completedDeletion;
    if (completed != null) {
      final result = completed.result;
      final route = completed.route;
      final provider = completed.provider;
      final current = result.isCurrent?.call() ?? true;
      return Scaffold(
        appBar: AppBar(title: Text(strings.emptyCardsTitle)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  !current
                      ? strings.emptyCardsCollectionChanged
                      : result.persistenceUnconfirmed
                      ? strings.emptyCardsPersistenceUnconfirmed
                      : strings.emptyCardsDeletedCount(result.count),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => _finishDeletion(
                    result,
                    route,
                    provider,
                    completed.callback,
                  ),
                  child: Text(strings.done),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(strings.emptyCardsTitle)),
      body: FutureBuilder<EmptyCardsReport>(
        future: _report,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(strings.emptyCardsFindingReport),
                ],
              ),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.emptyCardsLoadFailed),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _retry,
                    child: Text(strings.tryAgain),
                  ),
                ],
              ),
            );
          }
          final report = snapshot.requireData;
          final foundCardIds = report.notes
              .expand((note) => note.cardIds)
              .toList(growable: false);
          final deleteCardIds = report.notes
              .expand(
                (note) => _preserveNotes && note.willDeleteNote
                    ? note.cardIds.skip(1)
                    : note.cardIds,
              )
              .toList(growable: false);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (report.report.isNotEmpty)
                EmptyCardsReportView(
                  report: report.report,
                  onOpenNote: widget.onSearch == null
                      ? null
                      : (noteId) => widget.onSearch!('nid:$noteId'),
                )
              else if (foundCardIds.isEmpty)
                Text(strings.emptyCardsNotFound),
              if (report.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final note in report.notes)
                  Builder(
                    builder: (_) {
                      final deleteIds = _preserveNotes && note.willDeleteNote
                          ? note.cardIds.skip(1).toList()
                          : note.cardIds;
                      return ListTile(
                        leading: const Icon(Icons.note_outlined),
                        title: Text(
                          strings.emptyCardsNoteSummary(
                            note.noteId.toString(),
                            note.cardIds.length,
                          ),
                        ),
                        subtitle: Text(
                          '${strings.emptyCardsDelete} (${deleteIds.length}): ${deleteIds.join(', ')}',
                        ),
                        onTap: widget.onSearch == null
                            ? null
                            : () => widget.onSearch!('nid:${note.noteId}'),
                      );
                    },
                  ),
                CheckboxListTile(
                  value: _preserveNotes,
                  onChanged: _deleting
                      ? null
                      : (value) =>
                            setState(() => _preserveNotes = value ?? false),
                  title: Text(strings.emptyCardsPreserveNotes),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
              ],
              if (_deleting) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(),
                const SizedBox(height: 8),
                Text(strings.emptyCardsDeleting),
              ],
              if (deleteCardIds.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: FilledButton.icon(
                    onPressed: _deleting
                        ? null
                        : () => _delete(report, deleteCardIds.length),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(
                      '${strings.emptyCardsDelete} (${deleteCardIds.length})',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Renders Core's HTML report as readable text and keeps its Anki note links
/// actionable in the Card Browser.
final class EmptyCardsReportView extends StatelessWidget {
  const EmptyCardsReportView({
    required this.report,
    this.onOpenNote,
    super.key,
  });

  final String report;
  final ValueChanged<BigInt>? onOpenNote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final spans = <InlineSpan>[];
    final fragment = html_parser.parseFragment(report);
    void visit(html_dom.Node node) {
      if (node is html_dom.Text) {
        spans.addAll(
          _reportTextSpans(
            node.text,
            onOpenNote: onOpenNote,
            linkStyle: TextStyle(
              color: theme.colorScheme.primary,
              decoration: TextDecoration.underline,
            ),
          ),
        );
        return;
      }
      if (node is! html_dom.Element) return;
      if (node.localName == 'br') {
        spans.add(const TextSpan(text: '\n'));
        return;
      }
      if (node.localName == 'li') {
        if (spans.isNotEmpty && spans.last.toPlainText().isNotEmpty) {
          spans.add(const TextSpan(text: '\n'));
        }
        spans.add(const TextSpan(text: '• '));
      }
      for (final child in node.nodes) {
        visit(child);
      }
      if (node.localName == 'li') spans.add(const TextSpan(text: '\n'));
    }

    for (final node in fragment.nodes) {
      visit(node);
    }

    return Text.rich(
      TextSpan(style: theme.textTheme.bodyMedium, children: spans),
    );
  }
}

List<InlineSpan> _reportTextSpans(
  String text, {
  required ValueChanged<BigInt>? onOpenNote,
  required TextStyle linkStyle,
}) {
  final spans = <InlineSpan>[];
  final pattern = RegExp(r'\[anki:nid:(\d+)\]');
  var offset = 0;
  for (final match in pattern.allMatches(text)) {
    if (match.start > offset) {
      spans.add(TextSpan(text: text.substring(offset, match.start)));
    }
    final rawId = match.group(1)!;
    final noteId = BigInt.parse(rawId);
    spans.add(
      WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: InkWell(
          onTap: onOpenNote == null ? null : () => onOpenNote(noteId),
          child: Text(rawId, style: linkStyle),
        ),
      ),
    );
    offset = match.end;
  }
  if (offset < text.length) spans.add(TextSpan(text: text.substring(offset)));
  return spans;
}
