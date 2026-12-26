/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_backend_models/anki_backend_models.dart' as models;
import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';

/// Stored card, note, and review-log values available without Core rendering.
final class CardInfoData {
  CardInfoData({
    required this.card,
    required this.note,
    required this.deckName,
    required List<models.RevlogEntry> reviewLogs,
    List<CardInfoReviewLog>? coreReviewLogs,
    this.coreStats,
    this.details,
  }) : reviewLogs = List.unmodifiable(reviewLogs),
       reviewHistory = List.unmodifiable(
         coreReviewLogs ??
             [
               for (final entry in reviewLogs)
                 CardInfoReviewLog.fromStored(entry),
             ],
       );

  final models.Card card;
  final models.Note note;
  final String? deckName;
  final List<models.RevlogEntry> reviewLogs;
  final List<CardInfoReviewLog> reviewHistory;
  final CardInfoStats? coreStats;
  final CardInfoSchedulingDetails? details;
}

/// Optional factual metadata, available only on a captured Browser route.
final class CardInfoSchedulingDetails {
  CardInfoSchedulingDetails({
    this.templateName,
    this.notetypeName,
    List<String>? fieldNames,
    this.originalDeck,
    this.preset,
    this.duePosition,
    this.stability,
    this.difficulty,
    this.retrievability,
    this.customData,
  }) : fieldNames = fieldNames == null ? null : List.unmodifiable(fieldNames);

  final String? templateName, notetypeName, originalDeck, preset, customData;
  final List<String>? fieldNames;
  final int? duePosition;
  // Stability is in days, difficulty in Core's 1..10 scale, and recall
  // probability in 0..1. Absent or corrupt optional values are omitted.
  final double? stability, difficulty, retrievability;
}

final class CardInfoStats {
  const CardInfoStats({
    required this.addedSeconds,
    required this.firstReviewSeconds,
    required this.latestReviewSeconds,
    required this.dueDateSeconds,
    required this.intervalDays,
    required this.easePermill,
    required this.reviews,
    required this.lapses,
    required this.averageSecs,
    required this.totalSecs,
    required this.cardType,
    required this.noteType,
  });

  final int addedSeconds;
  final int? firstReviewSeconds;
  final int? latestReviewSeconds;
  final int? dueDateSeconds;
  final int intervalDays;
  final int easePermill;
  final int reviews;
  final int lapses;
  final double averageSecs;
  final double totalSecs;
  final String cardType;
  final String noteType;
}

final class CardInfoReviewLog {
  const CardInfoReviewLog({
    required this.timeSeconds,
    required this.buttonChosen,
    required this.intervalSeconds,
  });

  final int timeSeconds;
  final int buttonChosen;
  final int intervalSeconds;

  factory CardInfoReviewLog.fromStored(models.RevlogEntry entry) =>
      CardInfoReviewLog(
        timeSeconds: entry.id.value.toInt() ~/ 1000,
        buttonChosen: entry.buttonChosen,
        intervalSeconds: entry.intervalSecs,
      );
}

typedef CardInfoLoader = Future<CardInfoData?> Function(BigInt cardId);

final class CardInfoAdmission {
  const CardInfoAdmission({
    required this.loader,
    required this.isCurrent,
    required this.ownerChanges,
  });

  final CardInfoLoader loader;
  final bool Function() isCurrent;
  final Stream<Object> ownerChanges;
}

String cardInfoDaysLabel(AppLocalizations strings, int days) => days == 1
    ? strings.browserTimespanDay('$days')
    : strings.browserTimespanDays(days, '$days');

String cardInfoSecondsLabel(AppLocalizations strings, num seconds) =>
    seconds == 1
    ? strings.browserTimespanSecond('$seconds')
    : strings.browserTimespanSeconds(seconds, '$seconds');

String cardInfoDurationLabel(AppLocalizations strings, int seconds) {
  if (seconds >= 86400 && seconds % 86400 == 0) {
    return cardInfoDaysLabel(strings, seconds ~/ 86400);
  }
  if (seconds >= 3600 && seconds % 3600 == 0) {
    final hours = seconds ~/ 3600;
    return hours == 1
        ? strings.browserTimespanHour('$hours')
        : strings.browserTimespanHours(hours, '$hours');
  }
  if (seconds >= 60 && seconds % 60 == 0) {
    final minutes = seconds ~/ 60;
    return minutes == 1
        ? strings.browserTimespanMinute('$minutes')
        : strings.browserTimespanMinutes(minutes, '$minutes');
  }
  return cardInfoSecondsLabel(strings, seconds);
}

/// Read-only view of facts persisted for one card in the active collection.
final class CardInfoScreen extends StatefulWidget {
  const CardInfoScreen({
    required this.cardId,
    required this.controller,
    this.admission,
    super.key,
  });

  final BigInt cardId;
  final CardInfoLoader controller;
  final CardInfoAdmission? admission;

  @override
  State<CardInfoScreen> createState() => _CardInfoScreenState();
}

final class _CardInfoScreenState extends State<CardInfoScreen> {
  late Future<CardInfoData?> _loadFuture;
  StreamSubscription<Object>? _ownerSubscription;

  bool get _ownerCurrent => widget.admission?.isCurrent() ?? true;

  void _watchOwner() {
    unawaited(_ownerSubscription?.cancel());
    _ownerSubscription = widget.admission?.ownerChanges.listen((_) {
      if (mounted && !_ownerCurrent) setState(() {});
    });
  }

  @override
  void dispose() {
    unawaited(_ownerSubscription?.cancel());
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _watchOwner();
    _loadFuture = _requestLoad();
  }

  Future<CardInfoData?> _requestLoad() {
    final admission = widget.admission;
    if (admission == null) {
      return Future<CardInfoData?>.sync(() => widget.controller(widget.cardId));
    }
    return _requestCaptured(admission, widget.cardId);
  }

  Future<CardInfoData?> _requestCaptured(
    CardInfoAdmission admission,
    BigInt id,
  ) async {
    if (!admission.isCurrent()) return null;
    final result = await Future<CardInfoData?>.sync(() => admission.loader(id));
    return admission.isCurrent() ? result : null;
  }

  void _retry() {
    if (!_ownerCurrent) return;
    setState(() {
      _loadFuture = _requestLoad();
    });
  }

  @override
  void didUpdateWidget(covariant CardInfoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cardId != widget.cardId ||
        oldWidget.controller != widget.controller ||
        oldWidget.admission != widget.admission) {
      _watchOwner();
      _loadFuture = _requestLoad();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(strings.cardInfoTitle)),
      body: FutureBuilder<CardInfoData?>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (!_ownerCurrent) {
            return _message(
              context,
              'The collection changed. Reopen card info from the Browser.',
            );
          }
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _message(
              context,
              strings.cardInfoLoadFailed,
              action: FilledButton(
                onPressed: _retry,
                child: Text(strings.tryAgain),
              ),
            );
          }
          final info = snapshot.data;
          if (info == null) return _message(context, strings.cardInfoNotFound);
          return _details(context, strings, info);
        },
      ),
    );
  }

  Widget _message(BuildContext context, String text, {Widget? action}) =>
      Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text),
            if (action != null) ...[const SizedBox(height: 12), action],
          ],
        ),
      );

  Widget _details(
    BuildContext context,
    AppLocalizations strings,
    CardInfoData info,
  ) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _section(strings.cardInfoCardSection, [
        _fact(strings.cardInfoCardId, widget.cardId.toString()),
        _fact(strings.cardInfoNoteId, info.card.noteId.toString()),
        _fact(
          strings.cardInfoDeck,
          info.deckName ?? info.card.deckId.toString(),
        ),
        _fact(strings.cardInfoTemplate, info.card.templateIdx.toString()),
        _fact(strings.cardInfoType, info.card.ctype.value.toString()),
        _fact(strings.cardInfoQueue, info.card.queue.value.toString()),
        _fact(strings.cardInfoDue, info.card.due.toString()),
        _fact(strings.cardInfoInterval, info.card.interval.toString()),
        _fact(strings.cardInfoReviews, info.card.reps.toString()),
        _fact(strings.cardInfoLapses, info.card.lapses.toString()),
        if (info.details case final details?) ...[
          if (details.templateName case final name?)
            _fact('Template name', name),
          if (details.notetypeName case final name?)
            _fact(strings.cardInfoNotetype, name),
          if (details.originalDeck case final deck?)
            _fact('Original deck', deck),
          if (details.preset case final preset?)
            _fact(strings.deckOptionsFsrsPresetTab, preset),
          if (details.duePosition case final position?)
            _fact(strings.browserColumnOriginalPosition, '$position'),
          if (details.stability case final stability?)
            _fact(
              strings.browserColumnFsrsStability,
              '${stability.toStringAsFixed(2)} days',
            ),
          if (details.difficulty case final difficulty?)
            _fact(
              strings.browserColumnFsrsDifficulty,
              '${((difficulty - 1) / 9 * 100).toStringAsFixed(0)}%',
            ),
          if (details.retrievability case final retrievability?)
            _fact(
              strings.browserColumnFsrsRetrievability,
              '${(retrievability * 100).toStringAsFixed(0)}%',
            ),
          if (details.customData case final customData?)
            _fact('Custom data', customData),
        ],
      ]),
      if (info.coreStats case final stats?) ...[
        const SizedBox(height: 20),
        _section(strings.cardInfoStatsSection, [
          _fact(strings.cardInfoAdded, _date(stats.addedSeconds)),
          if (stats.firstReviewSeconds != null)
            _fact(
              strings.cardInfoFirstReview,
              _date(stats.firstReviewSeconds!),
            ),
          if (stats.latestReviewSeconds != null)
            _fact(
              strings.cardInfoLatestReview,
              _date(stats.latestReviewSeconds!),
            ),
          if (stats.dueDateSeconds != null)
            _fact(strings.cardInfoDueDate, _date(stats.dueDateSeconds!)),
          _fact(
            strings.cardInfoStatsInterval,
            cardInfoDaysLabel(strings, stats.intervalDays),
          ),
          _fact(strings.cardInfoEase, '${stats.easePermill / 10}%'),
          _fact(strings.cardInfoStatsReviews, stats.reviews.toString()),
          _fact(strings.cardInfoStatsLapses, stats.lapses.toString()),
          _fact(
            strings.cardInfoAverageTime,
            cardInfoSecondsLabel(strings, stats.averageSecs),
          ),
          _fact(
            strings.cardInfoTotalTime,
            cardInfoSecondsLabel(strings, stats.totalSecs),
          ),
          _fact(strings.cardInfoStatsType, stats.cardType),
          _fact(strings.cardInfoNotetype, stats.noteType),
        ]),
      ],
      const SizedBox(height: 20),
      _section(strings.cardInfoNoteSection, [
        for (var index = 0; index < info.note.fields.length; index++)
          _fact(
            index < (info.details?.fieldNames?.length ?? 0)
                ? '${strings.cardInfoField(index + 1)} (${info.details!.fieldNames![index]})'
                : strings.cardInfoField(index + 1),
            info.note.fields[index],
          ),
        _fact(strings.cardInfoTags, info.note.tags.join(' ')),
      ]),
      const SizedBox(height: 20),
      _section(
        strings.cardInfoReviewHistory,
        info.reviewHistory.isEmpty
            ? [Text(strings.cardInfoNoReviewHistory)]
            : [
                for (final entry in info.reviewHistory)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      DateTime.fromMillisecondsSinceEpoch(
                        entry.timeSeconds * 1000,
                      ).toLocal().toString(),
                    ),
                    subtitle: Text(
                      '${strings.cardInfoRating}: ${entry.buttonChosen} · '
                      '${strings.cardInfoInterval}: '
                      '${cardInfoDurationLabel(strings, entry.intervalSeconds)}',
                    ),
                  ),
              ],
      ),
    ],
  );

  String _date(int timestampSeconds) =>
      DateTime.fromMillisecondsSinceEpoch(timestampSeconds * 1000)
          .toLocal()
          .toString();

  Widget _section(String title, List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      ...children,
    ],
  );

  Widget _fact(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: SelectableText('$label: $value'),
  );
}
