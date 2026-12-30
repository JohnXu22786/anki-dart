/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphsResponse,
        GraphsResponse_FutureDue,
        GraphPreferences,
        GraphPreferences_Weekday,
        GraphsResponse_Hours_Hour,
        GraphsResponse_ReviewCountsAndTimes_Reviews,
        GraphsResponse_Buttons_ButtonCounts,
        GraphsResponse_TrueRetentionStats_TrueRetention;
import 'package:anki_search_parser/anki_search_parser.dart' show deckSearch;
import 'package:flutter/material.dart';
import 'package:protobuf/protobuf.dart' show GeneratedMessageGenericExtensions;

import 'deck_picker_screen.dart';
import 'l10n/app_localizations.dart';
import 'statistics_graphs.dart';
import 'local_statistics_preferences.dart';
import 'statistics_media_repository.dart'
    show StatisticsReportSnapshot, LocalStatisticsRouteAdmission;
import 'statistics_pdf_report.dart';
import 'statistics_print_host.dart';
import 'statistics_print_report.dart';
import 'text_export_delivery.dart';
import 'text_export_ready_dialog.dart';

/// Collection-backed overview of the cards currently due across normal decks.
/// The repository owns active-profile selection and Core-compatible counts.
final class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({
    required this.loadDecks,
    this.reportNotice,
    this.loadReport,
    this.loadReportSnapshot,
    this.localAdmission,
    this.localPreferences,
    this.localPreferencesRequired = false,
    this.loadGraphPreferences,
    this.saveGraphPreferences,
    this.printHost,
    this.exportDelivery = const PlatformTextExportDelivery(),
    this.onSearch,
    super.key,
  });

  final Future<List<DeckPickerDeck>> Function() loadDecks;
  final String? reportNotice;
  final Future<GraphsResponse> Function(String search, int days)? loadReport;
  final Future<StatisticsReportSnapshot> Function(
    String search,
    int days,
    bool allCalendarHistory,
  )?
  loadReportSnapshot;
  final LocalStatisticsRouteAdmission? localAdmission;
  final LocalStatisticsPreferenceStore? localPreferences;
  final bool localPreferencesRequired;
  final Future<GraphPreferences> Function()? loadGraphPreferences;
  final Future<void> Function(GraphPreferences preferences)?
  saveGraphPreferences;
  final StatisticsPrintHost? printHost;
  final TextExportDelivery exportDelivery;
  final ValueChanged<String>? onSearch;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

final class _StatisticsScreenState extends State<StatisticsScreen> {
  late Future<List<DeckPickerDeck>> _decks;
  Future<_ReportLoad>? _report;
  Future<GraphPreferences?>? _preferences;
  GraphPreferences _currentPreferences = GraphPreferences(
    cardCountsSeparateInactive: true,
  );
  final _searchController = TextEditingController();
  String? _selectedDeck;
  int _days = 31;
  bool _printing = false;
  bool _exporting = false;
  // Storeless synthetic/legacy routes retain their existing view-only value.
  bool _showLocalFutureBacklog = true;
  LocalStatisticsPreferences? _localPreferences;
  Object? _localPreferenceError;
  bool _localPreferenceBusy = false;
  bool get _managedLocalPreferences =>
      widget.localPreferencesRequired || widget.localPreferences != null;
  bool get _localBacklogVisible => _managedLocalPreferences
      ? _localPreferences?.showBacklog ?? true
      : _showLocalFutureBacklog;
  bool _ownsLocalPreferences(LocalStatisticsPreferenceStore store) =>
      mounted &&
      identical(widget.localPreferences, store) &&
      identical(widget.localAdmission, store.admission) &&
      store.admission.isCurrent();
  bool _allCalendarHistory = false;
  StreamSubscription<Object>? _ownerChanges;
  bool get _hasReport =>
      widget.loadReport != null || widget.loadReportSnapshot != null;

  @override
  void initState() {
    super.initState();
    _decks = _loadDecks();
    _report = _hasReport ? _loadReport() : null;
    _watchLocalAdmission();
    if (_managedLocalPreferences) unawaited(_readLocalPreferences());
    _preferences = _loadPreferences();
    _preferences!.then((preferences) {
      if (mounted && preferences != null) {
        setState(() => _currentPreferences = preferences);
      }
    });
  }

  void _watchLocalAdmission() {
    final admission = widget.localAdmission;
    if (admission == null) {
      _ownerChanges = null;
      return;
    }
    _ownerChanges = admission.changes.listen((_) {
      if (mounted &&
          identical(widget.localAdmission, admission) &&
          !admission.isCurrent()) {
        _markLocalRouteUnavailable();
      }
    });
  }

  @override
  void didUpdateWidget(covariant StatisticsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.localAdmission, widget.localAdmission) ||
        !identical(oldWidget.localPreferences, widget.localPreferences) ||
        oldWidget.localPreferencesRequired != widget.localPreferencesRequired) {
      final ownerChanges = _ownerChanges;
      if (ownerChanges != null) unawaited(ownerChanges.cancel());
      _watchLocalAdmission();
      _localPreferences = null;
      _localPreferenceError = null;
      _localPreferenceBusy = false;
      _selectedDeck = null;
      _days = 31;
      _allCalendarHistory = false;
      _searchController.clear();
      _decks = _loadDecks();
      _report = _hasReport ? _loadReport() : null;
      if (_managedLocalPreferences) unawaited(_readLocalPreferences());
    }
  }

  Future<void> _readLocalPreferences([
    LocalStatisticsPreferenceStore? expectedStore,
  ]) async {
    final store = expectedStore ?? widget.localPreferences;
    if (_localPreferenceBusy ||
        store == null ||
        !_ownsLocalPreferences(store)) {
      return;
    }
    setState(() {
      _localPreferenceBusy = true;
      _localPreferenceError = null;
    });
    try {
      final value = await store.load();
      if (!_ownsLocalPreferences(store)) return;
      setState(() => _localPreferences = value);
    } catch (error) {
      if (!_ownsLocalPreferences(store)) return;
      setState(() => _localPreferenceError = error);
    } finally {
      if (_ownsLocalPreferences(store)) {
        setState(() => _localPreferenceBusy = false);
      }
    }
  }

  Future<void> _saveLocalPreferences(
    LocalStatisticsPreferenceStore store,
    LocalStatisticsPreferences expected,
    LocalStatisticsPreferences replacement,
  ) async {
    if (!_ownsLocalPreferences(store) ||
        _localPreferenceBusy ||
        _localPreferenceError != null ||
        !identical(_localPreferences, expected)) {
      return;
    }
    setState(() => _localPreferenceBusy = true);
    try {
      final saved = await store.save(
        expected: expected,
        replacement: replacement,
      );
      if (!_ownsLocalPreferences(store)) return;
      setState(() => _localPreferences = saved);
    } catch (error) {
      if (!_ownsLocalPreferences(store)) return;
      // Keep the last displayed visual values, explicitly unavailable for
      // editing until a new authoritative read. Never replay the write.
      setState(() => _localPreferenceError = error);
    } finally {
      if (_ownsLocalPreferences(store)) {
        setState(() => _localPreferenceBusy = false);
      }
    }
  }

  Future<List<DeckPickerDeck>> _loadDecks() async {
    final admission = widget.localAdmission;
    if (admission == null) return widget.loadDecks();
    try {
      return await admission.read(widget.loadDecks);
    } on UnsupportedError {
      if (!admission.isCurrent()) return const [];
      rethrow;
    }
  }

  void _markLocalRouteUnavailable() {
    setState(() {
      _localPreferences = null;
      _localPreferenceError = null;
      _localPreferenceBusy = false;
      _selectedDeck = null;
      _decks = Future.value(const <DeckPickerDeck>[]);
      _report = Future.value(
        _ReportLoad(
          error: UnsupportedError(
            'Statistics collection changed; reopen Statistics.',
          ),
          search: '',
          days: _days,
        ),
      );
    });
  }

  Future<GraphPreferences?> _loadPreferences() async {
    final load = widget.loadGraphPreferences;
    if (load == null) return null;
    try {
      return await load();
    } on Object {
      return null;
    }
  }

  Future<void> _savePreferences(GraphPreferences preferences) async {
    final save = widget.saveGraphPreferences;
    if (save == null) return;
    try {
      await save(preferences);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.statisticsPreferenceSaveFailed,
            ),
          ),
        );
      }
      return;
    }
    if (!mounted) return;
    setState(() {
      _currentPreferences = preferences;
      _preferences = Future.value(preferences);
      if (_hasReport) _report = _loadReport();
    });
  }

  Future<_ReportLoad> _loadReport() async {
    final search = _reportSearch;
    final days = _days;
    final allCalendarHistory = _allCalendarHistory;
    try {
      final admission = widget.localAdmission;
      final loadSnapshot = widget.loadReportSnapshot;
      Future<StatisticsReportSnapshot> read() async => loadSnapshot == null
          ? StatisticsReportSnapshot(await widget.loadReport!(search, days))
          : await loadSnapshot(search, days, allCalendarHistory);
      final snapshot = admission == null
          ? await read()
          : await admission.read(read);
      return _ReportLoad(
        response: snapshot.response,
        learningDayUtc: snapshot.learningDayUtc,
        allCalendarHistory: allCalendarHistory,
        allCalendarCounts: snapshot.allCalendarCounts,
        search: search,
        days: days,
      );
    } catch (error) {
      return _ReportLoad(error: error, search: search, days: days);
    }
  }

  void _reload() {
    if (widget.localAdmission?.isCurrent() == false) {
      _markLocalRouteUnavailable();
      return;
    }
    final decks = _loadDecks();
    setState(() {
      _decks = decks;
      if (_hasReport) _report = _loadReport();
    });
  }

  String get _reportSearch {
    final deck = _selectedDeck;
    final deckTerm = deck == null ? '' : deckSearch(deck);
    final term = _searchController.text.trim();
    return [
      deckTerm,
      deckTerm.isNotEmpty &&
              RegExp(r'\bor\b', caseSensitive: false).hasMatch(term)
          ? '($term)'
          : term,
    ].where((part) => part.isNotEmpty).join(' ');
  }

  void _reloadReport() {
    if (widget.localAdmission?.isCurrent() == false) {
      _markLocalRouteUnavailable();
      return;
    }
    if (!_hasReport) return;
    setState(() {
      _report = _loadReport();
    });
  }

  void _searchCardCount(String displayed, StatisticsCardCountSearch type) {
    // An already rendered tile can receive a tap before a transition event
    // repaints the bound local page. Never navigate against the new owner.
    if (widget.localAdmission?.isCurrent() == false) return;
    final callback = widget.onSearch;
    if (callback == null) return;
    final query = statisticsCardCountSearch(
      type,
      separateInactive: _currentPreferences.cardCountsSeparateInactive,
    );
    callback([displayed, query].where((part) => part.isNotEmpty).join(' '));
  }

  Future<void> _printReport(AppLocalizations strings) async {
    final host = widget.printHost;
    final reportFuture = _report;
    if (host == null || reportFuture == null || _printing) return;
    setState(() => _printing = true);
    try {
      final loaded = await reportFuture;
      final response = loaded.response;
      if (response == null) throw StateError('Statistics report unavailable');
      final preferences = (await _preferences) ?? _currentPreferences;
      final time = DateTime.now().toIso8601String().replaceAll(':', '-');
      await host.printReport(
        jobName: 'Anki-stats-$time',
        html: statisticsPrintReportHtml(
          title: strings.statistics,
          strings: strings,
          report: response,
          preferences: preferences,
          search: loaded.search,
          days: loaded.days,
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.statisticsPrintFailed)));
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Future<void> _exportReport(AppLocalizations strings) async {
    final reportFuture = _report;
    if (reportFuture == null || _exporting) return;
    setState(() => _exporting = true);
    try {
      final loaded = await reportFuture;
      final response = loaded.response;
      if (response == null) throw StateError('Statistics report unavailable');
      final preferences = (await _preferences) ?? _currentPreferences;
      final reportHtml = statisticsPrintReportHtml(
        title: strings.statistics,
        strings: strings,
        report: response,
        preferences: preferences,
        search: loaded.search,
        days: loaded.days,
      );
      final now = DateTime.now();
      final stamp =
          '${now.year}${_twoDigits(now.month)}${_twoDigits(now.day)}'
          '-${_twoDigits(now.hour)}${_twoDigits(now.minute)}${_twoDigits(now.second)}';
      final artifact = TextExportArtifact(
        fileName: 'anki-statistics-$stamp.pdf',
        bytes: await statisticsPdfReportBytes(reportHtml),
        mimeType: 'application/pdf',
      );
      if (!mounted) return;
      await showDialog<bool>(
        context: context,
        builder: (_) => TextExportReadyDialog(
          artifact: artifact,
          delivery: widget.exportDelivery,
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.statisticsPdfExportFailed)),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  void dispose() {
    unawaited(_ownerChanges?.cancel());
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    if (widget.localAdmission?.isCurrent() == false) {
      return Scaffold(
        appBar: AppBar(
          title: Text(strings.statistics),
          actions: [
            IconButton(
              tooltip: strings.refreshDecks,
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Center(
          child: Text(
            '${strings.statisticsReportUnavailable}. Reopen Statistics.',
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.statistics),
        actions: [
          if (_report != null && widget.reportNotice == null)
            MergeSemantics(
              child: Semantics(
                label: strings.statisticsExportPdf,
                button: true,
                child: IconButton(
                  tooltip: strings.statisticsExportPdf,
                  onPressed: _exporting ? null : () => _exportReport(strings),
                  icon: _exporting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.file_download_outlined),
                ),
              ),
            ),
          if (widget.printHost?.isSupported == true)
            MergeSemantics(
              child: Semantics(
                label: strings.statisticsSavePdf,
                button: true,
                child: IconButton(
                  tooltip: strings.statisticsSavePdf,
                  onPressed: _printing ? null : () => _printReport(strings),
                  icon: _printing
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.picture_as_pdf_outlined),
                ),
              ),
            ),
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
      if (widget.reportNotice != null) ...[
        const SizedBox(height: 8),
        Text(widget.reportNotice!),
      ],
      const SizedBox(height: 8),
      if (_managedLocalPreferences) _localPreferenceControls(strings),
      if (widget.loadGraphPreferences != null &&
          widget.saveGraphPreferences != null)
        FutureBuilder<GraphPreferences?>(
          future: _preferences,
          builder: (context, snapshot) {
            final preferences = snapshot.data;
            if (preferences == null) return const SizedBox.shrink();
            return Column(
              children: [
                DropdownButtonFormField<GraphPreferences_Weekday>(
                  initialValue: preferences.calendarFirstDayOfWeek,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.statisticsCalendarFirstDay,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: GraphPreferences_Weekday.SUNDAY,
                      child: Text(strings.statisticsSunday),
                    ),
                    DropdownMenuItem(
                      value: GraphPreferences_Weekday.MONDAY,
                      child: Text(strings.statisticsMonday),
                    ),
                    DropdownMenuItem(
                      value: GraphPreferences_Weekday.FRIDAY,
                      child: Text(strings.statisticsFriday),
                    ),
                    DropdownMenuItem(
                      value: GraphPreferences_Weekday.SATURDAY,
                      child: Text(strings.statisticsSaturday),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    _savePreferences(
                      preferences.deepCopy()..calendarFirstDayOfWeek = value,
                    );
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.statisticsSeparateInactiveCards),
                  value: preferences.cardCountsSeparateInactive,
                  onChanged: (value) => _savePreferences(
                    preferences.deepCopy()..cardCountsSeparateInactive = value,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.statisticsShowFutureBacklog),
                  value: preferences.futureDueShowBacklog,
                  onChanged: (value) => _savePreferences(
                    preferences.deepCopy()..futureDueShowBacklog = value,
                  ),
                ),
              ],
            );
          },
        ),
      ...[
        FutureBuilder<List<DeckPickerDeck>>(
          future: _decks,
          builder: (context, snapshot) {
            final decks = snapshot.data;
            if (decks == null) return const SizedBox.shrink();
            return DropdownButtonFormField<String>(
              initialValue: _selectedDeck ?? '',
              isExpanded: true,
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
      ],
      DropdownButtonFormField<int>(
        initialValue: _days,
        isExpanded: true,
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
          final displayed = loaded.search.isEmpty ? '' : '(${loaded.search})';
          final preferences = _currentPreferences;
          final cards = preferences.cardCountsSeparateInactive
              ? report.cardCounts.excludingInactive
              : report.cardCounts.includingInactive;
          final all = report.cardCounts.includingInactive;
          final empty =
              all.newCards + all.learn + all.relearn + all.young + all.mature ==
              0;
          final localHoursUnavailable =
              widget.reportNotice != null &&
              !report.hasHours() &&
              report.hasButtons();
          final hasAnswerActivity =
              localHoursUnavailable ||
              (report.hasHours() &&
                  report.hours.allTime.any((hour) => hour.total > 0)) ||
              (report.hasButtons() &&
                  [
                    ...report.buttons.allTime.learning,
                    ...report.buttons.allTime.young,
                    ...report.buttons.allTime.mature,
                  ].any((count) => count > 0));
          if (widget.reportNotice != null &&
              empty &&
              report.reviews.count.isEmpty &&
              !hasAnswerActivity) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                report.hasFutureDue()
                    ? _localFutureDueGraph(strings, report.futureDue)
                    : Text(strings.localNoCards),
                if (report.hasEases() || report.hasFutureDue())
                  _localEaseGraph(report),
                ..._localMemoryGraphs(strings, report),
                _localDailyReviews(strings, report),
                ..._localRetentionCharts(strings, report, _days),
                _localCalendar(strings, loaded, report),
              ],
            );
          }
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
                    ...[
                      ListTile(
                        title: Text(strings.statisticsNewCards),
                        trailing: Text('${cards.newCards}'),
                        onTap: widget.onSearch == null
                            ? null
                            : () => _searchCardCount(
                                displayed,
                                StatisticsCardCountSearch.newCards,
                              ),
                      ),
                      ListTile(
                        title: Text(strings.statisticsLearningCards),
                        trailing: Text('${cards.learn}'),
                        onTap: widget.onSearch == null
                            ? null
                            : () => _searchCardCount(
                                displayed,
                                StatisticsCardCountSearch.learning,
                              ),
                      ),
                      ListTile(
                        title: Text(strings.statisticsTypeRelearning),
                        trailing: Text('${cards.relearn}'),
                        onTap: widget.onSearch == null
                            ? null
                            : () => _searchCardCount(
                                displayed,
                                StatisticsCardCountSearch.relearning,
                              ),
                      ),
                      ListTile(
                        title: Text(strings.statisticsYoungCards),
                        trailing: Text('${cards.young}'),
                        onTap: widget.onSearch == null
                            ? null
                            : () => _searchCardCount(
                                displayed,
                                StatisticsCardCountSearch.young,
                              ),
                      ),
                      ListTile(
                        title: Text(strings.statisticsMatureCards),
                        trailing: Text('${cards.mature}'),
                        onTap: widget.onSearch == null
                            ? null
                            : () => _searchCardCount(
                                displayed,
                                StatisticsCardCountSearch.mature,
                              ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.reportNotice != null &&
                  reviewDays.isEmpty &&
                  !hasAnswerActivity)
                Text(strings.localNoReviews),
              if (reviewDays.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Text(
                    strings.statisticsReviewHistory,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final day in reviewDays.take(
                  widget.reportNotice == null ? 7 : _days,
                ))
                  ListTile(
                    dense: true,
                    title: Text(_reviewDayLabel(strings, day.key)),
                    trailing: Text(
                      '${day.value.learn + day.value.relearn + day.value.young + day.value.mature + day.value.filtered}',
                    ),
                  ),
              ],
              if (widget.reportNotice != null) ...[
                StatisticsBarChart(
                  title: strings.statisticsReport,
                  values: [
                    MapEntry(strings.statisticsNewCards, cards.newCards),
                    MapEntry(strings.statisticsTypeLearning, cards.learn),
                    MapEntry(strings.statisticsTypeRelearning, cards.relearn),
                    MapEntry(strings.statisticsTypeYoung, cards.young),
                    MapEntry(strings.statisticsTypeMature, cards.mature),
                    MapEntry(strings.statisticsGraphBuried, cards.buried),
                    MapEntry(strings.statisticsGraphSuspended, cards.suspended),
                  ],
                ),
                if (reviewDays.isNotEmpty)
                  StatisticsBarChart(
                    title: strings.statisticsReviewCountsGraph,
                    values: [
                      for (final day in reviewDays.reversed)
                        MapEntry(
                          _reviewDayLabel(strings, day.key),
                          day.value.learn +
                              day.value.relearn +
                              day.value.young +
                              day.value.mature +
                              day.value.filtered,
                        ),
                    ],
                  ),
                _localDailyReviews(strings, report),
                if (report.hasAdded())
                  if (report.added.added.isEmpty)
                    Card(
                      child: Column(
                        children: [
                          ListTile(title: Text(strings.statisticsAddedGraph)),
                          ListTile(title: Text(strings.localNoCards)),
                        ],
                      ),
                    )
                  else
                    StatisticsBarChart(
                      title: strings.statisticsAddedGraph,
                      values: _numericBars(report.added.added),
                    ),
                if (report.hasFutureDue())
                  _localFutureDueGraph(strings, report.futureDue),
                if (report.hasHours())
                  ..._hourCharts(strings, report, _localAnswerChart)
                else if (localHoursUnavailable)
                  Card(
                    child: ListTile(
                      title: Text(strings.statisticsHoursGraph),
                      // Translation follow-up is deferred; distinguish an
                      // unavailable graph from a known-zero graph.
                      subtitle: const Text(
                        'Hourly answers unavailable for this history',
                      ),
                    ),
                  ),
                if (report.hasButtons())
                  ..._buttonCharts(strings, report, _localAnswerChart),
                ..._localRetentionCharts(strings, report, _days),
                _localCalendar(strings, loaded, report),
                if (report.hasEases() || report.hasFutureDue())
                  _localEaseGraph(report),
                ..._localMemoryGraphs(strings, report),
                if (report.hasIntervals())
                  if (report.intervals.intervals.isEmpty)
                    Card(
                      child: Column(
                        children: [
                          ListTile(
                            title: Text(strings.statisticsIntervalsGraph),
                          ),
                          ListTile(title: Text(strings.localNoCards)),
                        ],
                      ),
                    )
                  else
                    StatisticsBarChart(
                      title: strings.statisticsIntervalsGraph,
                      values: _numericBars(report.intervals.intervals),
                    ),
              ] else
                ..._graphWidgets(
                  strings,
                  report,
                  preferences,
                  onSearch: widget.onSearch,
                  searchPrefix: displayed,
                ),
            ],
          );
        },
      ),
      const SizedBox(height: 12),
    ],
  );

  Widget _localPreferenceControls(AppLocalizations strings) {
    final store = widget.localPreferences;
    final value = _localPreferences;
    Widget unavailable({LocalStatisticsPreferenceStore? retryStore}) =>
        ListTile(
          title: const Text('Local graph preferences unavailable'),
          subtitle: const Text('Displayed settings may not be saved.'),
          trailing: retryStore != null
              ? TextButton(
                  key: const ValueKey('local-statistics-preferences-retry'),
                  onPressed: _localPreferenceBusy
                      ? null
                      : () => unawaited(_readLocalPreferences(retryStore)),
                  child: Text(strings.tryAgain),
                )
              : null,
        );
    if (store == null || !_ownsLocalPreferences(store)) return unavailable();
    if (value == null) {
      return _localPreferenceBusy
          ? const LinearProgressIndicator(
              key: ValueKey('local-statistics-preferences-pending'),
            )
          : unavailable(retryStore: store);
    }
    final editable = !_localPreferenceBusy && _localPreferenceError == null;
    final shown = value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InputDecorator(
          decoration: InputDecoration(
            labelText: strings.statisticsCalendarFirstDay,
            enabled: editable,
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<GraphPreferences_Weekday>(
              key: const ValueKey('local-statistics-week-start'),
              isExpanded: true,
              value: shown.weekStart,
              items: [
                DropdownMenuItem(
                  value: GraphPreferences_Weekday.SUNDAY,
                  child: Text(strings.statisticsSunday),
                ),
                DropdownMenuItem(
                  value: GraphPreferences_Weekday.MONDAY,
                  child: Text(strings.statisticsMonday),
                ),
                DropdownMenuItem(
                  value: GraphPreferences_Weekday.FRIDAY,
                  child: Text(strings.statisticsFriday),
                ),
                DropdownMenuItem(
                  value: GraphPreferences_Weekday.SATURDAY,
                  child: Text(strings.statisticsSaturday),
                ),
              ],
              onChanged: editable
                  ? (day) {
                      if (day != null) {
                        unawaited(
                          _saveLocalPreferences(
                            store,
                            value,
                            value.copyWith(weekStart: day),
                          ),
                        );
                      }
                    }
                  : null,
            ),
          ),
        ),
        SwitchListTile(
          key: const ValueKey('local-statistics-backlog'),
          contentPadding: EdgeInsets.zero,
          title: Text(strings.statisticsShowFutureBacklog),
          value: shown.showBacklog,
          onChanged: editable
              ? (show) => unawaited(
                  _saveLocalPreferences(
                    store,
                    value,
                    value.copyWith(showBacklog: show),
                  ),
                )
              : null,
        ),
        Text('${strings.statisticsSeparateInactiveCards}: unavailable locally'),
        if (_localPreferenceError != null)
          unavailable(retryStore: store)
        else if (_localPreferenceBusy)
          const LinearProgressIndicator(
            key: ValueKey('local-statistics-preferences-pending'),
          )
        else
          const Text('Local graph preferences ready (device only)'),
      ],
    );
  }

  Widget _localDailyReviews(AppLocalizations strings, GraphsResponse report) {
    if (!report.hasReviews()) {
      return Card(
        key: const ValueKey('local-daily-review-activity-unavailable'),
        child: ListTile(
          title: Text(strings.statisticsReviewTimeGraph),
          subtitle: Text(strings.statisticsReportUnavailable),
        ),
      );
    }
    return LocalStatisticsDailyReviews(
      // Reset day selection on a new report/search/range/owner, not on a
      // visual-only preference change of the same report.
      key: ObjectKey(report),
      days: localReviewDays(report.reviews),
      timeTitle: strings.statisticsReviewTimeGraph,
      countTitle: strings.statisticsReviewCountsGraph,
      kindLabels: {
        LocalReviewKind.learning: strings.statisticsTypeLearning,
        LocalReviewKind.relearning: strings.statisticsTypeRelearning,
        LocalReviewKind.young: strings.statisticsTypeYoung,
        LocalReviewKind.mature: strings.statisticsTypeMature,
        LocalReviewKind.filtered: strings.statisticsTypeFiltered,
      },
      dayLabel: (offset) => _reviewDayLabel(strings, offset),
      emptyLabel: strings.localNoReviews,
      unavailableLabel: strings.statisticsReportUnavailable,
    );
  }

  Widget _localCalendar(
    AppLocalizations strings,
    _ReportLoad loaded,
    GraphsResponse report,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.loadReportSnapshot != null)
        SwitchListTile(
          key: const ValueKey('local-review-calendar-all-history'),
          title: const Text('All calendar history'),
          subtitle: const Text('Other charts keep the selected date range'),
          value: loaded.allCalendarHistory,
          onChanged: (value) {
            setState(() => _allCalendarHistory = value);
            _reloadReport();
          },
        ),
      LocalStatisticsReviewCalendar(
        key: ObjectKey(loaded),
        title: strings.statisticsReviewCalendarGraph,
        learningDayUtc:
            report.hasReviews() &&
                (!loaded.allCalendarHistory || loaded.allCalendarCounts != null)
            ? loaded.learningDayUtc
            : null,
        requestedDays: loaded.allCalendarHistory ? 0 : loaded.days,
        firstDayOfWeek:
            _localPreferences?.weekStart ?? GraphPreferences_Weekday.SUNDAY,
        weekdayLabels: [
          strings.statisticsSunday,
          strings.statisticsMonday,
          strings.statisticsTuesday,
          strings.statisticsWednesday,
          strings.statisticsThursday,
          strings.statisticsFriday,
          strings.statisticsSaturday,
        ],
        dayCounts: loaded.allCalendarHistory
            ? loaded.allCalendarCounts ?? const {}
            : {
                for (final entry in report.reviews.count.entries)
                  entry.key:
                      entry.value.learn +
                      entry.value.relearn +
                      entry.value.young +
                      entry.value.mature +
                      entry.value.filtered,
              },
      ),
    ],
  );

  Widget _localFutureDueGraph(
    AppLocalizations strings,
    GraphsResponse_FutureDue future,
  ) {
    final visible = _numericBars(
      _localBacklogVisible
          ? future.futureDue
          : Map<int, int>.fromEntries(
              future.futureDue.entries.where((entry) => entry.key >= 0),
            ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (visible.isNotEmpty)
          StatisticsBarChart(
            title: strings.statisticsFutureDueGraph,
            values: visible,
          )
        else
          Card(
            child: Column(
              children: [
                ListTile(title: Text(strings.statisticsFutureDueGraph)),
                // An empty visible map may merely hide existing backlog.
                if (future.futureDue.isEmpty)
                  ListTile(title: Text(strings.localNoCards)),
              ],
            ),
          ),
        Card(
          child: Column(
            children: [
              if (!_managedLocalPreferences)
                SwitchListTile(
                  title: Text(strings.statisticsShowFutureBacklog),
                  value: _showLocalFutureBacklog,
                  onChanged: (value) => setState(() {
                    _showLocalFutureBacklog = value;
                  }),
                ),
              ListTile(
                title: Text(strings.statisticsGraphDailyLoad),
                trailing: Text('${future.dailyLoad}'),
              ),
              ListTile(
                title: Text(strings.statisticsGraphBacklog),
                trailing: Text('${future.haveBacklog}'),
              ),
            ],
          ),
        ),
      ],
    );
  }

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

String _twoDigits(int value) => value.toString().padLeft(2, '0');

final class _ReportLoad {
  const _ReportLoad({
    this.response,
    this.learningDayUtc,
    this.allCalendarHistory = false,
    this.allCalendarCounts,
    this.error,
    required this.search,
    required this.days,
  });

  final GraphsResponse? response;
  final DateTime? learningDayUtc;
  final bool allCalendarHistory;
  final Map<int, int>? allCalendarCounts;
  final Object? error;
  final String search;
  final int days;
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

// Keep local SM-2 ease separate from the existing Answer buttons label.
Widget _localEaseGraph(GraphsResponse report) {
  const title = 'Ease distribution';
  if (!report.hasEases()) {
    return const Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text('Ease distribution unavailable for these cards'),
      ),
    );
  }
  final ease = report.eases;
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (ease.eases.isEmpty)
        const Card(
          child: ListTile(
            title: Text(title),
            subtitle: Text('No eligible SM-2 review cards'),
          ),
        )
      else
        StatisticsBarChart(title: title, values: _numericBars(ease.eases)),
      ListTile(
        title: const Text('Median ease'),
        trailing: Text('${ease.average.toStringAsFixed(2)}%'),
      ),
    ],
  );
}

List<Widget> _localMemoryGraphs(
  AppLocalizations strings,
  GraphsResponse report,
) {
  // Translation follow-up is deferred, as for the existing local ease
  // distribution. Distinguish known zero samples from unavailable input.
  final stabilityTitle = '${strings.statisticsStabilityGraph} (days)';
  final difficultyTitle = '${strings.statisticsDifficultyGraph} (%)';
  Widget status(String title, String message) => Card(
    child: ListTile(title: Text(title), subtitle: Text(message)),
  );
  Widget distribution(String title, bool known, Map<int, int> bins) => !known
      ? status(title, 'Unavailable for these cards')
      : bins.isEmpty
      ? status(title, 'No eligible FSRS cards')
      : StatisticsBarChart(title: title, values: _numericBars(bins));
  return [
    distribution(
      stabilityTitle,
      report.hasStability(),
      report.stability.intervals,
    ),
    distribution(
      difficultyTitle,
      report.hasDifficulty(),
      report.difficulty.eases,
    ),
    if (report.hasDifficulty())
      ListTile(
        title: const Text('Median difficulty'),
        trailing: Text(
          report.difficulty.eases.isEmpty
              ? '—'
              : '${report.difficulty.average.toStringAsFixed(2)}%',
        ),
      ),
    status(
      strings.statisticsRetrievabilityGraph,
      'Unavailable without Anki Core',
    ),
  ];
}

List<MapEntry<String, num>> _numericBars(Map<int, int> data) {
  final entries = data.entries.toList()
    ..sort((left, right) => left.key.compareTo(right.key));
  return [for (final entry in entries) MapEntry('${entry.key}', entry.value)];
}

typedef _StatisticChartBuilder = StatisticsBarChart Function(
  String title,
  List<MapEntry<String, num>> values,
);

List<Widget> _hourCharts(
  AppLocalizations strings,
  GraphsResponse report,
  _StatisticChartBuilder chart,
) {
  final widgets = <Widget>[];
  final hours = report.hours;
  final hourSeries = <(String, List<GraphsResponse_Hours_Hour>)>[
    (strings.statisticsPeriodMonth, hours.oneMonth),
    (strings.statisticsPeriodThreeMonths, hours.threeMonths),
    (strings.statisticsPeriodYear, hours.oneYear),
    (strings.statisticsPeriodAllTime, hours.allTime),
  ];
  for (final (period, values) in hourSeries) {
    widgets.addAll([
      chart(
        '${strings.statisticsHoursGraph} · $period · ${strings.statisticsHoursTotal}',
        [
          for (var index = 0; index < values.length; index++)
            MapEntry('$index', values[index].total),
        ],
      ),
      chart(
        '${strings.statisticsHoursGraph} · $period · ${strings.statisticsHoursCorrect}',
        [
          for (var index = 0; index < values.length; index++)
            MapEntry('$index', values[index].correct),
        ],
      ),
    ]);
  }
  return widgets;
}

List<Widget> _buttonCharts(
  AppLocalizations strings,
  GraphsResponse report,
  _StatisticChartBuilder chart,
) {
  final widgets = <Widget>[];
  final buttonPeriods = <(String, GraphsResponse_Buttons_ButtonCounts)>[
    (strings.statisticsPeriodMonth, report.buttons.oneMonth),
    (strings.statisticsPeriodThreeMonths, report.buttons.threeMonths),
    (strings.statisticsPeriodYear, report.buttons.oneYear),
    (strings.statisticsPeriodAllTime, report.buttons.allTime),
  ];
  for (final (period, counts) in buttonPeriods) {
    final buttonValues = <MapEntry<String, num>>[];
    for (final (name, values) in [
      (strings.statisticsTypeLearning, counts.learning),
      (strings.statisticsTypeYoung, counts.young),
      (strings.statisticsTypeMature, counts.mature),
    ]) {
      for (var index = 0; index < values.length; index++) {
        buttonValues.add(MapEntry('$name-${index + 1}', values[index]));
      }
    }
    widgets.add(
      chart('${strings.statisticsEaseGraph} · $period', buttonValues),
    );
  }
  return widgets;
}

List<Widget> _retentionCharts(
  AppLocalizations strings,
  GraphsResponse report,
  _StatisticChartBuilder chart,
) {
  final widgets = <Widget>[];
  final retention = report.trueRetention;
  final retentionPeriods =
      <(String, GraphsResponse_TrueRetentionStats_TrueRetention)>[
        (strings.statisticsPeriodToday, retention.today),
        (strings.statisticsPeriodYesterday, retention.yesterday),
        (strings.statisticsPeriodWeek, retention.week),
        (strings.statisticsPeriodMonth, retention.month),
        (strings.statisticsPeriodYear, retention.year),
        (strings.statisticsPeriodAllTime, retention.allTime),
      ];
  for (final (period, value) in retentionPeriods) {
    widgets.add(
      chart('${strings.statisticsTrueRetentionGraph} · $period', [
        MapEntry(
          '${strings.statisticsTypeYoung} · ${strings.statisticsRetentionPassed}',
          value.youngPassed,
        ),
        MapEntry(
          '${strings.statisticsTypeYoung} · ${strings.statisticsRetentionFailed}',
          value.youngFailed,
        ),
        MapEntry(
          '${strings.statisticsTypeMature} · ${strings.statisticsRetentionPassed}',
          value.maturePassed,
        ),
        MapEntry(
          '${strings.statisticsTypeMature} · ${strings.statisticsRetentionFailed}',
          value.matureFailed,
        ),
      ]),
    );
  }
  return widgets;
}

List<Widget> _localRetentionCharts(
  AppLocalizations strings,
  GraphsResponse report,
  int days,
) {
  if (!report.hasTrueRetention()) {
    return [
      Card(
        child: ListTile(
          title: Text(strings.statisticsTrueRetentionGraph),
          subtitle: const Text('True retention unavailable for this report'),
        ),
      ),
    ];
  }
  return [
    if (days > 0)
      const Text('All time shows the history included in this report.'),
    ..._retentionCharts(strings, report, _localAnswerChart),
  ];
}

StatisticsBarChart _localAnswerChart(
  String title,
  List<MapEntry<String, num>> values,
) => StatisticsBarChart(title: title, values: values);

List<Widget> _graphWidgets(
  AppLocalizations strings,
  GraphsResponse report,
  GraphPreferences preferences, {
  ValueChanged<String>? onSearch,
  String searchPrefix = '',
}) {
  void dispatchSearch(String query) => onSearch?.call(
    [searchPrefix, query].where((part) => part.isNotEmpty).join(' '),
  );

  StatisticsBarChart chart(
    String title,
    List<MapEntry<String, num>> data, {
    StatisticsSearchGraph? searchGraph,
  }) => StatisticsBarChart(
    title: title,
    values: data,
    searchGraph: searchGraph,
    fsrs: report.fsrs,
    onSearch: dispatchSearch,
  );

  void searchCount(StatisticsCardCountSearch type) {
    final query = statisticsCardCountSearch(
      type,
      separateInactive: preferences.cardCountsSeparateInactive,
    );
    dispatchSearch(query);
  }

  final widgets = <Widget>[
    StatisticsReviewCalendar(
      title: strings.statisticsReviewCalendarGraph,
      dayCounts: {
        for (final entry in report.reviews.count.entries)
          entry.key:
              entry.value.learn +
              entry.value.relearn +
              entry.value.young +
              entry.value.mature +
              entry.value.filtered,
      },
      firstDayOfWeek: preferences.calendarFirstDayOfWeek,
      rolloverHour: report.rolloverHour,
      weekdayLabels: [
        strings.statisticsSunday,
        strings.statisticsMonday,
        strings.statisticsTuesday,
        strings.statisticsWednesday,
        strings.statisticsThursday,
        strings.statisticsFriday,
        strings.statisticsSaturday,
      ],
      onSearch: dispatchSearch,
    ),
    chart(
      strings.statisticsAddedGraph,
      _numericBars(report.added.added),
      searchGraph: StatisticsSearchGraph.added,
    ),
    chart(
      strings.statisticsIntervalsGraph,
      _numericBars(report.intervals.intervals),
      searchGraph: StatisticsSearchGraph.interval,
    ),
    chart(
      strings.statisticsEaseGraph,
      _numericBars(report.eases.eases),
      searchGraph: StatisticsSearchGraph.ease,
    ),
    chart(
      strings.statisticsDifficultyGraph,
      _numericBars(report.difficulty.eases),
      searchGraph: StatisticsSearchGraph.difficulty,
    ),
    chart(
      strings.statisticsRetrievabilityGraph,
      _numericBars(report.retrievability.retrievability),
      searchGraph: StatisticsSearchGraph.retrievability,
    ),
    chart(
      strings.statisticsFutureDueGraph,
      _numericBars(
        preferences.futureDueShowBacklog
            ? report.futureDue.futureDue
            : Map<int, int>.fromEntries(
                report.futureDue.futureDue.entries.where(
                  (entry) => entry.key >= 0,
                ),
              ),
      ),
      searchGraph: StatisticsSearchGraph.futureDue,
    ),
    chart(
      strings.statisticsStabilityGraph,
      _numericBars(report.stability.intervals),
    ),
  ];

  widgets.addAll(_hourCharts(strings, report, chart));

  final reviewTypes =
      <(String, int Function(GraphsResponse_ReviewCountsAndTimes_Reviews))>[
        (strings.statisticsTypeLearning, (value) => value.learn),
        (strings.statisticsTypeRelearning, (value) => value.relearn),
        (strings.statisticsTypeYoung, (value) => value.young),
        (strings.statisticsTypeMature, (value) => value.mature),
        (strings.statisticsTypeFiltered, (value) => value.filtered),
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
          MapEntry(
            _reviewDayLabel(strings, entry.key),
            (field(entry.value) / 1000).round(),
          ),
      ]),
    );
  }

  widgets.addAll(_buttonCharts(strings, report, chart));

  widgets.addAll(_retentionCharts(strings, report, chart));

  final inactive = report.cardCounts.excludingInactive;
  widgets.add(
    Card(
      child: Column(
        children: [
          ListTile(
            title: Text(strings.statisticsGraphBuried),
            trailing: Text('${inactive.buried}'),
            onTap: onSearch == null
                ? null
                : () => searchCount(StatisticsCardCountSearch.buried),
          ),
          ListTile(
            title: Text(strings.statisticsGraphSuspended),
            trailing: Text('${inactive.suspended}'),
            onTap: onSearch == null
                ? null
                : () => searchCount(StatisticsCardCountSearch.suspended),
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
