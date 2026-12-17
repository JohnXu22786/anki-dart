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

/// Core-backed empty-card report and explicit delete confirmation.
final class EmptyCardsScreen extends StatefulWidget {
  const EmptyCardsScreen({required this.provider, this.onSearch, super.key});

  final EmptyCardsProvider provider;
  final ValueChanged<String>? onSearch;

  @override
  State<EmptyCardsScreen> createState() => _EmptyCardsScreenState();
}

final class _EmptyCardsScreenState extends State<EmptyCardsScreen> {
  late Future<EmptyCardsReport> _report;
  bool _preserveNotes = false;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _report = widget.provider.loadEmptyCards();
  }

  void _retry() => setState(() {
    _report = widget.provider.loadEmptyCards();
  });

  Future<void> _delete(EmptyCardsReport report, int cardCount) async {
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
              checked: _preserveNotes,
              label: strings.emptyCardsPreserveNotes,
              excludeSemantics: true,
              child: Row(
                children: [
                  Icon(
                    _preserveNotes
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
    if (confirmed != true || !mounted) return;
    setState(() {
      _deleting = true;
    });
    try {
      final count = await widget.provider.deleteEmptyCards(
        report,
        preserveNotes: _preserveNotes,
      );
      if (!mounted) return;
      Navigator.of(context).pop(count);
    } on Object {
      if (!mounted) return;
      setState(() {
        _deleting = false;
        _report = widget.provider.loadEmptyCards();
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(strings.emptyCardsDeleteFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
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
