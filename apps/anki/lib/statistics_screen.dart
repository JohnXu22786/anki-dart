/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphsResponse,
        GraphsResponse_Hours_Hour,
        GraphsResponse_ReviewCountsAndTimes_Reviews,
        GraphsResponse_Buttons_ButtonCounts,
        GraphsResponse_TrueRetentionStats_TrueRetention;
import 'package:flutter/material.dart';

import 'deck_picker_screen.dart';
import 'l10n/app_localizations.dart';
import 'statistics_graphs.dart';

/// Collection-backed overview of the cards currently due across normal decks.
/// The repository owns active-profile selection and Core-compatible counts.
final class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({required this.loadDecks, this.loadReport, super.key});

  final Future<List<DeckPickerDeck>> Function() loadDecks;
  final Future<GraphsResponse> Function(String search, int days)? loadReport;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

final class _StatisticsScreenState extends State<StatisticsScreen> {
  late Future<List<DeckPickerDeck>> _decks;
  Future<_ReportLoad>? _report;
  final _searchController = TextEditingController();
  String? _selectedDeck;
  int _days = 31;

  @override
  void initState() {
    super.initState();
    _decks = widget.loadDecks();
    _report = widget.loadReport == null ? null : _loadReport();
  }

  Future<_ReportLoad> _loadReport() async {
    try {
      return _ReportLoad(
        response: await widget.loadReport!(_reportSearch, _days),
      );
    } catch (error) {
      return _ReportLoad(error: error);
    }
  }

  void _reload() {
    final decks = widget.loadDecks();
    setState(() {
      _decks = decks;
      if (widget.loadReport != null) _report = _loadReport();
    });
  }

  String get _reportSearch {
    final deck = _selectedDeck;
    final deckSearch = deck == null ? '' : 'deck:"$deck"';
    return [
      deckSearch,
      _searchController.text.trim(),
    ].where((part) => part.isNotEmpty).join(' ');
  }

  void _reloadReport() {
    if (widget.loadReport == null) return;
    setState(() {
      _report = _loadReport();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_report != null) _reportSection(strings),
          _deckSection(strings),
        ],
      ),
    );
  }

  Widget _reportSection(AppLocalizations strings) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        strings.statisticsReport,
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 8),
      FutureBuilder<List<DeckPickerDeck>>(
        future: _decks,
        builder: (context, snapshot) {
          final decks = snapshot.data;
          if (decks == null) return const SizedBox.shrink();
          return DropdownButtonFormField<String>(
            initialValue: _selectedDeck ?? '',
            decoration: InputDecoration(
              labelText: strings.statisticsDeckFilter,
            ),
            items: [
              DropdownMenuItem(
                value: '',
                child: Text(strings.statisticsAllDecks),
              ),
              for (final deck in _flattenDecks(decks))
                DropdownMenuItem(value: deck.name, child: Text(deck.name)),
            ],
            onChanged: (value) {
              setState(
                () => _selectedDeck = value == null || value.isEmpty
                    ? null
                    : value,
              );
              _reloadReport();
            },
          );
        },
      ),
      const SizedBox(height: 8),
      TextField(
        controller: _searchController,
        onSubmitted: (_) => _reloadReport(),
        decoration: InputDecoration(
          labelText: strings.statisticsSearchHint,
          suffixIcon: IconButton(
            tooltip: strings.refreshDecks,
            onPressed: _reloadReport,
            icon: const Icon(Icons.search),
          ),
        ),
      ),
      DropdownButtonFormField<int>(
        initialValue: _days,
        decoration: InputDecoration(labelText: strings.statisticsRangeFilter),
        items: [
          for (final days in const [7, 31, 365])
            DropdownMenuItem(
              value: days,
              child: Text(strings.statisticsReportDaysLabel(days)),
            ),
        ],
        onChanged: (value) {
          if (value == null) return;
          setState(() => _days = value);
          _reloadReport();
        },
      ),
      const SizedBox(height: 8),
      FutureBuilder<_ReportLoad>(
        future: _report,
        builder: (context, reportSnapshot) {
          if (reportSnapshot.connectionState != ConnectionState.done) {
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
                      trailing: Text('${cards.learn + cards.relearn}'),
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
              ..._graphWidgets(strings, report),
            ],
          );
        },
      ),
      const SizedBox(height: 12),
    ],
  );

  Widget _deckSection(AppLocalizations strings) => FutureBuilder(
    future: _decks,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Semantics(
              label: strings.loadingDecks,
              child: const CircularProgressIndicator(),
            ),
          ),
        );
      }
      if (snapshot.hasError) {
        return Column(
          children: [
            Text(strings.deckLoadFailed),
            const SizedBox(height: 12),
            FilledButton(onPressed: _reload, child: Text(strings.tryAgain)),
          ],
        );
      }

      final roots = snapshot.data ?? const <DeckPickerDeck>[];
      final counts = _DueCounts.fromRoots(roots);
      return Column(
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
  );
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

List<DeckPickerDeck> _flattenDecks(List<DeckPickerDeck> roots) {
  final decks = <DeckPickerDeck>[];
  void visit(DeckPickerDeck deck) {
    decks.add(deck);
    for (final child in deck.children) {
      visit(child);
    }
  }

  for (final root in roots) {
    visit(root);
  }
  return decks;
}

List<Widget> _graphWidgets(AppLocalizations strings, GraphsResponse report) {
  List<MapEntry<String, num>> bars(Map<int, int> data) {
    final entries = data.entries.toList()
      ..sort((left, right) => left.key.compareTo(right.key));
    return [for (final entry in entries) MapEntry('${entry.key}', entry.value)];
  }

  StatisticsBarChart chart(String title, List<MapEntry<String, num>> data) =>
      StatisticsBarChart(title: title, values: data);

  final widgets = <Widget>[
    chart(strings.statisticsAddedGraph, bars(report.added.added)),
    chart(strings.statisticsIntervalsGraph, bars(report.intervals.intervals)),
    chart(strings.statisticsEaseGraph, bars(report.eases.eases)),
    chart(strings.statisticsDifficultyGraph, bars(report.difficulty.eases)),
    chart(
      strings.statisticsRetrievabilityGraph,
      bars(report.retrievability.retrievability),
    ),
    chart(strings.statisticsFutureDueGraph, bars(report.futureDue.futureDue)),
    chart(strings.statisticsStabilityGraph, bars(report.stability.intervals)),
  ];

  final hours = report.hours;
  final hourSeries = <(String, List<GraphsResponse_Hours_Hour>)>[
    ('month', hours.oneMonth),
    ('3 months', hours.threeMonths),
    ('year', hours.oneYear),
    ('all time', hours.allTime),
  ];
  for (final (period, values) in hourSeries) {
    widgets.addAll([
      chart('${strings.statisticsHoursGraph} · $period · total', [
        for (var index = 0; index < values.length; index++)
          MapEntry('$index', values[index].total),
      ]),
      chart('${strings.statisticsHoursGraph} · $period · correct', [
        for (var index = 0; index < values.length; index++)
          MapEntry('$index', values[index].correct),
      ]),
    ]);
  }

  final reviewTypes =
      <(String, int Function(GraphsResponse_ReviewCountsAndTimes_Reviews))>[
        ('learn', (value) => value.learn),
        ('relearn', (value) => value.relearn),
        ('young', (value) => value.young),
        ('mature', (value) => value.mature),
        ('filtered', (value) => value.filtered),
      ];
  for (final (title, field) in reviewTypes) {
    widgets.add(
      chart('${strings.statisticsReviewCountsGraph} · $title', [
        for (final entry
            in report.reviews.count.entries.toList()
              ..sort((left, right) => left.key.compareTo(right.key)))
          MapEntry(_reviewDayLabel(strings, entry.key), field(entry.value)),
      ]),
    );
    widgets.add(
      chart('${strings.statisticsReviewTimeGraph} · $title', [
        for (final entry
            in report.reviews.time.entries.toList()
              ..sort((left, right) => left.key.compareTo(right.key)))
          MapEntry(_reviewDayLabel(strings, entry.key), field(entry.value)),
      ]),
    );
  }

  final buttonPeriods = <(String, GraphsResponse_Buttons_ButtonCounts)>[
    ('month', report.buttons.oneMonth),
    ('3 months', report.buttons.threeMonths),
    ('year', report.buttons.oneYear),
    ('all time', report.buttons.allTime),
  ];
  for (final (period, counts) in buttonPeriods) {
    final buttonValues = <MapEntry<String, num>>[];
    for (final (name, values) in [
      ('learning', counts.learning),
      ('young', counts.young),
      ('mature', counts.mature),
    ]) {
      for (var index = 0; index < values.length; index++) {
        buttonValues.add(MapEntry('$name-${index + 1}', values[index]));
      }
    }
    widgets.add(
      chart('${strings.statisticsEaseGraph} · $period', buttonValues),
    );
  }

  final retention = report.trueRetention;
  final retentionPeriods =
      <(String, GraphsResponse_TrueRetentionStats_TrueRetention)>[
        ('today', retention.today),
        ('yesterday', retention.yesterday),
        ('week', retention.week),
        ('month', retention.month),
        ('year', retention.year),
        ('all time', retention.allTime),
      ];
  for (final (period, value) in retentionPeriods) {
    widgets.add(
      chart('${strings.statisticsTrueRetentionGraph} · $period', [
        MapEntry('young passed', value.youngPassed),
        MapEntry('young failed', value.youngFailed),
        MapEntry('mature passed', value.maturePassed),
        MapEntry('mature failed', value.matureFailed),
      ]),
    );
  }

  final inactive = report.cardCounts.includingInactive;
  widgets.add(
    Card(
      child: Column(
        children: [
          ListTile(
            title: Text(strings.statisticsGraphBuried),
            trailing: Text('${inactive.buried}'),
          ),
          ListTile(
            title: Text(strings.statisticsGraphSuspended),
            trailing: Text('${inactive.suspended}'),
          ),
          ListTile(
            title: Text(strings.statisticsGraphDailyLoad),
            trailing: Text('${report.futureDue.dailyLoad}'),
          ),
          ListTile(
            title: Text(strings.statisticsGraphBacklog),
            trailing: Text('${report.futureDue.haveBacklog}'),
          ),
        ],
      ),
    ),
  );

  return widgets;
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
