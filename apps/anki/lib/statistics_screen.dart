/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/material.dart';

import 'deck_picker_screen.dart';
import 'l10n/app_localizations.dart';

/// Collection-backed overview of the cards currently due across normal decks.
/// The repository owns active-profile selection and Core-compatible counts.
final class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({required this.loadDecks, super.key});

  final Future<List<DeckPickerDeck>> Function() loadDecks;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

final class _StatisticsScreenState extends State<StatisticsScreen> {
  late Future<List<DeckPickerDeck>> _decks;

  @override
  void initState() {
    super.initState();
    _decks = widget.loadDecks();
  }

  void _reload() {
    final decks = widget.loadDecks();
    setState(() {
      _decks = decks;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.statistics),
        actions: [
          MergeSemantics(
            child: Semantics(
              label: strings.refreshDecks,
              child: IconButton(
                tooltip: strings.refreshDecks,
                onPressed: _reload,
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<DeckPickerDeck>>(
        future: _decks,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return Center(
              child: Semantics(
                label: strings.loadingDecks,
                child: const CircularProgressIndicator(),
              ),
            );
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.deckLoadFailed),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _reload,
                    child: Text(strings.tryAgain),
                  ),
                ],
              ),
            );
          }

          final roots = snapshot.data ?? const <DeckPickerDeck>[];
          final counts = _DueCounts.fromRoots(roots);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ListTile(
                leading: const Icon(Icons.layers_outlined),
                title: Text(strings.statisticsDecks),
                trailing: Text('${counts.deckCount}'),
              ),
              ListTile(
                leading: const Icon(Icons.fiber_new_outlined),
                title: Text(strings.newCards),
                trailing: Text('${counts.newCards}'),
              ),
              ListTile(
                leading: const Icon(Icons.schedule_outlined),
                title: Text(strings.learningCards),
                trailing: Text('${counts.learningCards}'),
              ),
              ListTile(
                leading: const Icon(Icons.replay_outlined),
                title: Text(strings.reviewCards),
                trailing: Text('${counts.reviewCards}'),
              ),
            ],
          );
        },
      ),
    );
  }
}

final class _DueCounts {
  const _DueCounts({
    required this.deckCount,
    required this.newCards,
    required this.learningCards,
    required this.reviewCards,
  });

  final int deckCount;
  final int newCards;
  final int learningCards;
  final int reviewCards;

  factory _DueCounts.fromRoots(List<DeckPickerDeck> roots) {
    var deckCount = 0;
    void countDecks(DeckPickerDeck deck) {
      deckCount++;
      for (final child in deck.children) {
        countDecks(child);
      }
    }

    for (final root in roots) {
      countDecks(root);
    }

    // Deck tree root counts already include descendants, so aggregate roots
    // once while counting all nodes for the deck total.
    return _DueCounts(
      deckCount: deckCount,
      newCards: roots.fold(0, (sum, deck) => sum + deck.newCount),
      learningCards: roots.fold(0, (sum, deck) => sum + deck.learningCount),
      reviewCards: roots.fold(0, (sum, deck) => sum + deck.reviewCount),
    );
  }
}
