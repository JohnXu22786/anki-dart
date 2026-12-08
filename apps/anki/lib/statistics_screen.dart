/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/stats.pb.dart' show GraphsResponse;
import 'package:flutter/material.dart';

import 'deck_picker_screen.dart';
import 'l10n/app_localizations.dart';

/// Collection-backed overview of the cards currently due across normal decks.
/// The repository owns active-profile selection and Core-compatible counts.
final class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({required this.loadDecks, this.loadReport, super.key});

  final Future<List<DeckPickerDeck>> Function() loadDecks;
  final Future<GraphsResponse> Function()? loadReport;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

final class _StatisticsScreenState extends State<StatisticsScreen> {
  late Future<List<DeckPickerDeck>> _decks;
  Future<_ReportLoad>? _report;

  @override
  void initState() {
    super.initState();
    _decks = widget.loadDecks();
    _report = widget.loadReport == null ? null : _loadReport();
  }

  Future<_ReportLoad> _loadReport() async {
    try {
      return _ReportLoad(response: await widget.loadReport!());
    } catch (error) {
      return _ReportLoad(error: error);
    }
  }

  void _reload() {
    final decks = widget.loadDecks();
    final report = widget.loadReport == null ? null : _loadReport();
    setState(() {
      _decks = decks;
      _report = report;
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
              if (_report != null) ...[
                Text(
                  strings.statisticsReport,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                FutureBuilder<_ReportLoad>(
                  future: _report,
                  builder: (context, reportSnapshot) {
                    if (reportSnapshot.connectionState !=
                        ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final loaded = reportSnapshot.data!;
                    if (loaded.error != null) {
                      final unavailable = loaded.error is UnsupportedError;
                      return Card(
                        child: ListTile(
                          title: Text(
                            unavailable
                                ? strings.statisticsReportUnavailable
                                : strings.statisticsReportFailed,
                          ),
                          trailing: unavailable
                              ? null
                              : TextButton(
                                  onPressed: () => setState(() {
                                    _report = _loadReport();
                                  }),
                                  child: Text(strings.tryAgain),
                                ),
                        ),
                      );
                    }
                    final report = loaded.response!;
                    final cards = report.cardCounts.excludingInactive;
                    final totalToday = report.today.answerCount;
                    final accuracy = totalToday == 0
                        ? '—'
                        : '${(report.today.correctCount * 100 / totalToday).round()}%';
                    final reviewDays = report.reviews.count.entries.toList()
                      ..sort((a, b) => b.key.compareTo(a.key));
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          child: Column(
                            children: [
                              ListTile(
                                title: Text(strings.statisticsAnswersToday),
                                trailing: Text('$totalToday'),
                              ),
                              ListTile(
                                title: Text(strings.statisticsCorrectToday),
                                trailing: Text(accuracy),
                              ),
                              ListTile(
                                title: Text(strings.statisticsNewCards),
                                trailing: Text('${cards.newCards}'),
                              ),
                              ListTile(
                                title: Text(strings.statisticsLearningCards),
                                trailing: Text(
                                  '${cards.learn + cards.relearn}',
                                ),
                              ),
                              ListTile(
                                title: Text(strings.statisticsYoungCards),
                                trailing: Text('${cards.young}'),
                              ),
                              ListTile(
                                title: Text(strings.statisticsMatureCards),
                                trailing: Text('${cards.mature}'),
                              ),
                            ],
                          ),
                        ),
                        if (reviewDays.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 12, bottom: 4),
                            child: Text(
                              strings.statisticsReviewHistory,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          for (final day in reviewDays.take(7))
                            ListTile(
                              dense: true,
                              title: Text(_reviewDayLabel(strings, day.key)),
                              trailing: Text(
                                '${day.value.learn + day.value.relearn + day.value.young + day.value.mature + day.value.filtered}',
                              ),
                            ),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
              ],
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

final class _ReportLoad {
  const _ReportLoad({this.response, this.error});

  final GraphsResponse? response;
  final Object? error;
}

String _reviewDayLabel(AppLocalizations strings, int offset) {
  if (offset == 0) return strings.statisticsToday;
  if (offset == -1) return strings.statisticsYesterday;
  return offset < 0
      ? strings.statisticsDaysAgo(-offset)
      : strings.statisticsDaysAhead(offset);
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
