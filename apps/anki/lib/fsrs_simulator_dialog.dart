/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_backend_protocol/anki/deck_config.pbenum.dart';
import 'package:anki_backend_protocol/anki/scheduler.pb.dart';
import 'package:anki_backend_models/anki_backend_models.dart'
    show FsrsComputeRetentionProgress, FsrsOptimalRetentionInterrupted;
import 'package:protobuf/protobuf.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/app_localizations.dart';

typedef FsrsReviewSimulator = Future<SimulateFsrsReviewResponse> Function(
  SimulateFsrsReviewRequest request,
);
typedef FsrsWorkloadSimulator = Future<SimulateFsrsWorkloadResponse> Function(
  SimulateFsrsReviewRequest request,
);
typedef FsrsOptimalRetentionComputer = Future<double> Function(
  SimulateFsrsReviewRequest request, {
  required bool Function(FsrsComputeRetentionProgress progress) onProgress,
  bool Function()? shouldAbort,
});

/// Shared, platform-independent FSRS simulator. The table remains available to
/// assistive technology even when the graph is being viewed.
final class FsrsSimulatorDialog extends StatefulWidget {
  const FsrsSimulatorDialog({
    required this.request,
    required this.onSimulateReview,
    required this.onSimulateWorkload,
    this.initialWorkload = false,
    this.onUseOptions,
    this.onComputeOptimalRetention,
    this.effectiveDesiredRetention,
    super.key,
  });

  final SimulateFsrsReviewRequest request;
  final FsrsReviewSimulator onSimulateReview;
  final FsrsWorkloadSimulator onSimulateWorkload;
  final ValueChanged<SimulateFsrsReviewRequest>? onUseOptions;
  final FsrsOptimalRetentionComputer? onComputeOptimalRetention;
  final double? effectiveDesiredRetention;
  final bool initialWorkload;

  @override
  State<FsrsSimulatorDialog> createState() => _FsrsSimulatorDialogState();
}

final class _FsrsSimulatorDialogState extends State<FsrsSimulatorDialog> {
  static const _simulatorReviewOrders = [
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DAY,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DAY_THEN_DECK,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DECK_THEN_DAY,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_INTERVALS_ASCENDING,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_INTERVALS_DESCENDING,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_EASE_ASCENDING,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_EASE_DESCENDING,
    DeckConfig_Config_ReviewCardOrder
        .REVIEW_CARD_ORDER_RETRIEVABILITY_ASCENDING,
    DeckConfig_Config_ReviewCardOrder
        .REVIEW_CARD_ORDER_RETRIEVABILITY_DESCENDING,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_RANDOM,
  ];
  late final _days = TextEditingController(text: '365');
  late final _extraCards = TextEditingController(text: '0');
  late final _desiredRetention = TextEditingController(
    text: (widget.request.desiredRetention * 100).toStringAsFixed(1),
  );
  late final _newLimit = TextEditingController(
    text: '${widget.request.newLimit}',
  );
  late final _reviewLimit = TextEditingController(
    text: '${widget.request.reviewLimit}',
  );
  late final _maxInterval = TextEditingController(
    text: '${widget.request.maxInterval}',
  );
  late final _leechThreshold = TextEditingController(
    text:
        '${widget.request.suspendAfterLapseCount == 0 ? 8 : widget.request.suspendAfterLapseCount}',
  );
  late final List<TextEditingController> _easyDays = List.generate(
    7,
    (index) => TextEditingController(
      text: index < widget.request.easyDaysPercentages.length
          ? (widget.request.easyDaysPercentages[index] * 100).toStringAsFixed(0)
          : '100',
    ),
  );
  late bool _ignoreReviewLimit = widget.request.newCardsIgnoreReviewLimit;
  late bool _suspendLeeches = widget.request.hasSuspendAfterLapseCount();
  bool _smooth = true;
  late bool _workload = widget.initialWorkload;
  late DeckConfig_Config_ReviewCardOrder _reviewOrder =
      _simulatorReviewOrders.contains(widget.request.reviewOrder)
      ? widget.request.reviewOrder
      : _simulatorReviewOrders.first;
  bool _busy = false;
  bool _computingRetention = false;
  bool _cancelRetention = false;
  int? _retentionIterations;
  double? _optimalRetention;
  String? _error;
  String? _retentionError;
  int _seriesNumber = 0;
  final List<_SimulatorSeries> _series = [];
  _SimulatorMetric _metric = _SimulatorMetric.count;

  bool get _processing => _busy || _computingRetention;

  int _bounded(
    TextEditingController controller,
    int fallback,
    int min,
    int max,
  ) {
    final value = int.tryParse(controller.text);
    return (value ?? fallback).clamp(min, max);
  }

  SimulateFsrsReviewRequest _requestSnapshot({bool forSimulation = false}) {
    final request = widget.request.deepCopy()
      ..daysToSimulate = _bounded(_days, 365, 1, 3650)
      ..deckSize = _bounded(_extraCards, 0, 0, 100000)
      ..newLimit = _bounded(_newLimit, widget.request.newLimit, 0, 9999)
      ..reviewLimit = forSimulation && _workload
          ? 9999
          : _bounded(_reviewLimit, widget.request.reviewLimit, 0, 9999)
      ..maxInterval = _bounded(
        _maxInterval,
        widget.request.maxInterval,
        1,
        36500,
      )
      ..newCardsIgnoreReviewLimit = _ignoreReviewLimit
      ..reviewOrder = _reviewOrder;
    final retention = double.tryParse(_desiredRetention.text);
    if (!_workload && retention != null && retention >= 70 && retention <= 99) {
      request.desiredRetention = retention / 100;
    }
    request.easyDaysPercentages
      ..clear()
      ..addAll(
        _easyDays.map(
          (controller) =>
              ((double.tryParse(controller.text) ?? 100).clamp(0, 100)) / 100,
        ),
      );
    if (_suspendLeeches) {
      request.suspendAfterLapseCount = _bounded(_leechThreshold, 8, 1, 9999);
    } else {
      request.clearSuspendAfterLapseCount();
    }
    return request;
  }

  Future<void> _run() async {
    if (_processing) return;
    final request = _requestSnapshot(forSimulation: true);
    final retention = double.tryParse(_desiredRetention.text);
    if (!_workload && (retention == null || retention < 70 || retention > 99)) {
      setState(
        () =>
            _error = AppLocalizations.of(context)!.fsrsSimulatorRetentionError,
      );
      return;
    }
    if (!_workload) request.desiredRetention = (retention! / 100);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final points = <_SimulatorPoint>[];
      if (_workload) {
        final response = await widget.onSimulateWorkload(request);
        final keys = response.memorized.keys.toList()..sort();
        for (final retention in keys) {
          points.add(
            _SimulatorPoint(
              x: retention.toDouble(),
              count: response.reviewCount[retention] ?? 0,
              time: response.cost[retention] ?? 0,
              memorized: response.memorized[retention] ?? 0,
              baseline: response.reviewlessEndMemorized,
            ),
          );
        }
      } else {
        final response = await widget.onSimulateReview(request);
        for (var i = 0; i < response.dailyTimeCost.length; i++) {
          points.add(
            _SimulatorPoint(
              x: i.toDouble(),
              count:
                  (i < response.dailyReviewCount.length
                      ? response.dailyReviewCount[i]
                      : 0) +
                  (i < response.dailyNewCount.length
                      ? response.dailyNewCount[i]
                      : 0),
              time: response.dailyTimeCost[i],
              memorized: i < response.accumulatedKnowledgeAcquisition.length
                  ? response.accumulatedKnowledgeAcquisition[i]
                  : 0,
            ),
          );
        }
      }
      if (mounted) {
        setState(() {
          _series.add(_SimulatorSeries(++_seriesNumber, points, _workload));
        });
      }
    } on Object {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context)!.fsrsSimulatorFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _computeOptimalRetention() async {
    final compute = widget.onComputeOptimalRetention;
    if (compute == null || _processing) return;
    final retention = double.tryParse(_desiredRetention.text);
    if (!_workload && (retention == null || retention < 70 || retention > 99)) {
      setState(
        () =>
            _retentionError = AppLocalizations.of(context)!
                .fsrsSimulatorRetentionError,
      );
      return;
    }
    final request = _requestSnapshot();
    if (!_workload) request.desiredRetention = retention! / 100;
    setState(() {
      _computingRetention = true;
      _cancelRetention = false;
      _retentionIterations = null;
      _optimalRetention = null;
      _error = null;
      _retentionError = null;
    });
    try {
      final retention = await compute(
        request,
        onProgress: (progress) {
          if (!mounted || _cancelRetention) return false;
          setState(() => _retentionIterations = progress.current);
          return true;
        },
        shouldAbort: () => !mounted || _cancelRetention,
      );
      if (mounted && !_cancelRetention) {
        setState(() => _optimalRetention = retention);
      }
    } on FsrsOptimalRetentionInterrupted {
      // Cancellation is an expected outcome and should not be announced as an error.
    } on Object {
      if (mounted && !_cancelRetention) {
        setState(
          () =>
              _retentionError = AppLocalizations.of(context)!
                  .fsrsSimulatorRetentionFailed,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _computingRetention = false;
          _cancelRetention = false;
        });
      }
    }
  }

  void _cancelOptimalRetention() {
    if (!_computingRetention) return;
    setState(() => _cancelRetention = true);
  }

  void _clearLast() {
    if (_series.isEmpty) return;
    setState(() => _series.removeLast());
  }

  @override
  void dispose() {
    for (final controller in [
      _days,
      _extraCards,
      _desiredRetention,
      _newLimit,
      _reviewLimit,
      _maxInterval,
      _leechThreshold,
      ..._easyDays,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _numberField(
    String label,
    TextEditingController controller, {
    bool decimal = false,
  }) => TextField(
    key: ValueKey<String>('fsrs-$label'),
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: decimal),
    inputFormatters: [
      FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.]' : r'[0-9]')),
    ],
    enabled: !_processing,
    decoration: InputDecoration(labelText: label),
    onChanged: _processing
        ? null
        : (_) => setState(() {
            _optimalRetention = null;
            _retentionError = null;
          }),
  );

  String _reviewOrderLabel(
    AppLocalizations strings,
    DeckConfig_Config_ReviewCardOrder value,
  ) => switch (value) {
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DAY =>
      strings.fsrsReviewOrderDay,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DAY_THEN_DECK =>
      strings.fsrsReviewOrderDayThenDeck,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DECK_THEN_DAY =>
      strings.fsrsReviewOrderDeckThenDay,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_INTERVALS_ASCENDING =>
      strings.fsrsReviewOrderIntervalsAscending,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_INTERVALS_DESCENDING =>
      strings.fsrsReviewOrderIntervalsDescending,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_EASE_ASCENDING =>
      strings.fsrsReviewOrderEaseAscending,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_EASE_DESCENDING =>
      strings.fsrsReviewOrderEaseDescending,
    DeckConfig_Config_ReviewCardOrder
        .REVIEW_CARD_ORDER_RETRIEVABILITY_ASCENDING =>
      strings.fsrsReviewOrderRetrievabilityAscending,
    DeckConfig_Config_ReviewCardOrder
        .REVIEW_CARD_ORDER_RETRIEVABILITY_DESCENDING =>
      strings.fsrsReviewOrderRetrievabilityDescending,
    DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_RANDOM =>
      strings.fsrsReviewOrderRandom,
    _ => strings.fsrsReviewOrderDay,
  };

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final workload = _workload;
    final visibleSeries = _series
        .where((series) => series.isWorkload == _workload)
        .map((series) => series.points)
        .toList();
    return AlertDialog(
      title: Text(
        workload
            ? strings.fsrsSimulatorWorkloadTitle
            : strings.fsrsSimulatorTitle,
      ),
      content: SizedBox(
        width: 760,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(strings.fsrsSimulatorSingleMode),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(strings.fsrsSimulatorWorkloadMode),
                  ),
                ],
                selected: {_workload},
                onSelectionChanged: _processing
                    ? null
                    : (value) => setState(() {
                        _optimalRetention = null;
                        _retentionError = null;
                        _workload = value.single;
                        _metric = _SimulatorMetric.count;
                      }),
              ),
              _numberField(strings.fsrsSimulatorDays, _days),
              _numberField(strings.fsrsSimulatorExtraCards, _extraCards),
              if (!workload)
                _numberField(
                  strings.fsrsSimulatorDesiredRetention,
                  _desiredRetention,
                  decimal: true,
                ),
              _numberField(strings.deckOptionsNewLimit, _newLimit),
              _numberField(strings.deckOptionsReviewLimit, _reviewLimit),
              if (workload) Text(strings.fsrsSimulatorWorkloadReviewLimitInfo),
              ExpansionTile(
                title: Text(strings.fsrsSimulatorAdvanced),
                children: [
                  _numberField(strings.fsrsSimulatorMaxInterval, _maxInterval),
                  DropdownButtonFormField<DeckConfig_Config_ReviewCardOrder>(
                    initialValue: _reviewOrder,
                    decoration: InputDecoration(
                      labelText: strings.fsrsSimulatorReviewOrder,
                    ),
                    items: _simulatorReviewOrders
                        .map(
                          (order) => DropdownMenuItem(
                            value: order,
                            child: Text(_reviewOrderLabel(strings, order)),
                          ),
                        )
                        .toList(),
                    onChanged: _processing
                        ? null
                        : (value) {
                            if (value != null) {
                              setState(() {
                                _optimalRetention = null;
                                _reviewOrder = value;
                              });
                            }
                          },
                  ),
                  SwitchListTile(
                    title: Text(strings.fsrsSimulatorIgnoreReviewLimit),
                    value: _ignoreReviewLimit,
                    onChanged: _processing
                        ? null
                        : (value) => setState(() {
                            _optimalRetention = null;
                            _ignoreReviewLimit = value;
                          }),
                  ),
                  SwitchListTile(
                    title: Text(strings.fsrsSimulatorSuspendLeeches),
                    value: _suspendLeeches,
                    onChanged: _processing
                        ? null
                        : (value) => setState(() {
                            _optimalRetention = null;
                            _suspendLeeches = value;
                          }),
                  ),
                  if (_suspendLeeches)
                    _numberField(
                      strings.fsrsSimulatorLeechThreshold,
                      _leechThreshold,
                    ),
                  SwitchListTile(
                    title: Text(strings.fsrsSimulatorSmooth),
                    value: _smooth,
                    onChanged: _processing
                        ? null
                        : (value) => setState(() => _smooth = value),
                  ),
                  Text(strings.fsrsSimulatorEasyDays),
                  Wrap(
                    spacing: 8,
                    children: List.generate(
                      7,
                      (i) => SizedBox(
                        width: 72,
                        child: _numberField(
                          '${strings.fsrsSimulatorDay} ${i + 1}',
                          _easyDays[i],
                          decimal: true,
                        ),
                      ),
                    ),
                  ),
                  if (widget.onComputeOptimalRetention != null)
                    ExpansionTile(
                      key: const ValueKey('fsrs-optimal-retention'),
                      title: Text(strings.fsrsSimulatorOptimalRetention),
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton(
                            onPressed: _computingRetention
                                ? _cancelOptimalRetention
                                : _processing
                                ? null
                                : _computeOptimalRetention,
                            child: Text(
                              _computingRetention
                                  ? strings.cancel
                                  : strings
                                        .fsrsSimulatorComputeOptimalRetention,
                            ),
                          ),
                        ),
                        if (_computingRetention && _retentionIterations != null)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              strings.fsrsSimulatorRetentionIterations(
                                _retentionIterations!,
                              ),
                            ),
                          ),
                        if (_retentionError != null)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _retentionError!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        if (_optimalRetention case final retention?) ...[
                          Text(
                            strings.fsrsSimulatorRecommendedRetention(
                              (retention * 100).toStringAsFixed(1),
                            ),
                          ),
                          if (widget.effectiveDesiredRetention
                              case final current?) ...[
                            Text(
                              strings.fsrsSimulatorCurrentRetention(
                                (current * 100).toStringAsFixed(1),
                              ),
                            ),
                            if (retention - current >= 0.01)
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  strings
                                      .fsrsSimulatorRetentionBelowRecommendation,
                                ),
                              ),
                          ],
                        ],
                      ],
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: _processing ? null : _run,
                    child: Text(strings.fsrsSimulatorRun),
                  ),
                  OutlinedButton(
                    onPressed: _processing || _series.isEmpty
                        ? null
                        : _clearLast,
                    child: Text(strings.fsrsSimulatorClearLast),
                  ),
                  if (widget.onUseOptions != null)
                    OutlinedButton(
                      onPressed: _processing
                          ? null
                          : () => widget.onUseOptions!(_requestSnapshot()),
                      child: Text(strings.fsrsSimulatorUseOptions),
                    ),
                  if (_busy)
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
              if (_busy)
                Semantics(
                  liveRegion: true,
                  child: Text(strings.fsrsSimulatorRunning),
                ),
              if (_error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              SegmentedButton<_SimulatorMetric>(
                segments: [
                  ButtonSegment(
                    value: _SimulatorMetric.count,
                    label: Text(strings.fsrsSimulatorReviews),
                  ),
                  ButtonSegment(
                    value: _SimulatorMetric.time,
                    label: Text(strings.fsrsSimulatorTime),
                  ),
                  ButtonSegment(
                    value: _SimulatorMetric.memorized,
                    label: Text(strings.fsrsSimulatorMemorized),
                  ),
                  if (workload)
                    ButtonSegment(
                      value: _SimulatorMetric.efficiency,
                      label: Text(strings.fsrsSimulatorEfficiency),
                    ),
                ],
                selected: {_metric},
                onSelectionChanged: _processing
                    ? null
                    : (v) => setState(() => _metric = v.single),
              ),
              SizedBox(
                height: 210,
                child: Semantics(
                  label: strings.fsrsSimulatorChartDescription,
                  child: CustomPaint(
                    painter: _SimulatorChartPainter(
                      visibleSeries,
                      _metric,
                      _smooth,
                      Theme.of(context).colorScheme,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              Text(strings.fsrsSimulatorResults),
              for (final series in _series) ...[
                Text('${strings.fsrsSimulatorRun} ${series.number}'),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: [
                      DataColumn(
                        label: Text(
                          series.isWorkload
                              ? strings.fsrsSimulatorRetentionAxis
                              : strings.fsrsSimulatorDay,
                        ),
                      ),
                      DataColumn(label: Text(strings.fsrsSimulatorReviews)),
                      DataColumn(label: Text(strings.fsrsSimulatorTime)),
                      DataColumn(label: Text(strings.fsrsSimulatorMemorized)),
                      if (series.isWorkload)
                        DataColumn(label: Text(strings.fsrsSimulatorBaseline)),
                    ],
                    rows: series.points
                        .map(
                          (point) => DataRow(
                            cells: [
                              DataCell(
                                Text(
                                  series.isWorkload
                                      ? '${point.x.toInt()}%'
                                      : '${point.x.toInt()}',
                                ),
                              ),
                              DataCell(Text('${point.count}')),
                              DataCell(Text(point.time.toStringAsFixed(1))),
                              DataCell(
                                Text(point.memorized.toStringAsFixed(1)),
                              ),
                              if (series.isWorkload)
                                DataCell(
                                  Text(
                                    (point.baseline ?? 0).toStringAsFixed(1),
                                  ),
                                ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(strings.close),
        ),
      ],
    );
  }
}

@visibleForTesting
double fsrsSimulatorChartXPosition({
  required double x,
  required double minX,
  required double maxX,
  required double width,
}) => maxX == minX ? 0 : (x - minX) / (maxX - minX) * width;

enum _SimulatorMetric { count, time, memorized, efficiency }

final class _SimulatorPoint {
  const _SimulatorPoint({
    required this.x,
    required this.count,
    required this.time,
    required this.memorized,
    this.baseline,
  });
  final double x, time, memorized;
  final int count;
  final double? baseline;
}

final class _SimulatorSeries {
  const _SimulatorSeries(this.number, this.points, this.isWorkload);
  final int number;
  final List<_SimulatorPoint> points;
  final bool isWorkload;
}

final class _SimulatorChartPainter extends CustomPainter {
  const _SimulatorChartPainter(
    this.series,
    this.metric,
    this.smooth,
    this.colors,
  );
  final List<List<_SimulatorPoint>> series;
  final _SimulatorMetric metric;
  final bool smooth;
  final ColorScheme colors;
  @override
  void paint(Canvas canvas, Size size) {
    final values = series
        .expand((s) => s)
        .map(
          (p) => switch (metric) {
            _SimulatorMetric.count => p.count.toDouble(),
            _SimulatorMetric.time => p.time,
            _SimulatorMetric.memorized => p.memorized,
            _SimulatorMetric.efficiency => p.memorized / (p.time + 1),
          },
        )
        .toList();
    if (values.isEmpty || size.isEmpty) return;
    final xs = series.expand((run) => run).map((point) => point.x).toList();
    final minX = xs.reduce((a, b) => a < b ? a : b);
    final maxX = xs.reduce((a, b) => a > b ? a : b);
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final palette = [
      colors.primary,
      colors.tertiary,
      colors.error,
      colors.secondary,
    ];
    for (var s = 0; s < series.length; s++) {
      final points = series[s];
      if (points.length < 2) continue;
      final selected = points
          .map(
            (p) => switch (metric) {
              _SimulatorMetric.count => p.count.toDouble(),
              _SimulatorMetric.time => p.time,
              _SimulatorMetric.memorized => p.memorized,
              _SimulatorMetric.efficiency => p.memorized / (p.time + 1),
            },
          )
          .toList();
      if (smooth && selected.length > 3) {
        final copy = List<double>.of(selected);
        for (var i = 1; i < selected.length - 1; i++) {
          selected[i] = (copy[i - 1] + copy[i] + copy[i + 1]) / 3;
        }
      }
      final path = Path();
      for (var i = 0; i < selected.length; i++) {
        final point = Offset(
          fsrsSimulatorChartXPosition(
            x: points[i].x,
            minX: minX,
            maxX: maxX,
            width: size.width,
          ),
          size.height -
              selected[i] / (maxValue == 0 ? 1 : maxValue) * (size.height - 8) -
              4,
        );
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      paint.color = palette[s % palette.length];
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SimulatorChartPainter old) =>
      old.series != series ||
      old.metric != metric ||
      old.smooth != smooth ||
      old.colors != colors;
}
