/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/card_rendering.pb.dart'
    show EmptyCardsReport;
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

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
  const EmptyCardsScreen({required this.provider, super.key});

  final EmptyCardsProvider provider;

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

  Future<void> _delete(EmptyCardsReport report) async {
    final strings = AppLocalizations.of(context)!;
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
      setState(() => _deleting = false);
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
          final emptyCards = report.notes
              .expand((note) => note.cardIds)
              .toList(growable: false);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (report.report.isNotEmpty)
                SelectableText(report.report)
              else if (emptyCards.isEmpty)
                Text(strings.emptyCardsNotFound),
              if (report.notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                for (final note in report.notes)
                  ListTile(
                    leading: const Icon(Icons.note_outlined),
                    title: Text(
                      strings.emptyCardsNoteSummary(
                        note.noteId.toString(),
                        note.cardIds.length,
                      ),
                    ),
                    subtitle: Text(note.cardIds.join(', ')),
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
              if (emptyCards.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: FilledButton.icon(
                    onPressed: _deleting ? null : () => _delete(report),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(strings.emptyCardsDelete),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
