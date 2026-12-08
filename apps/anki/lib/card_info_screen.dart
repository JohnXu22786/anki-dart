/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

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

/// Read-only view of facts persisted for one card in the active collection.
final class CardInfoScreen extends StatefulWidget {
  const CardInfoScreen({
    required this.cardId,
    required this.controller,
    super.key,
  });

  final BigInt cardId;
  final CardInfoLoader controller;

  @override
  State<CardInfoScreen> createState() => _CardInfoScreenState();
}

final class _CardInfoScreenState extends State<CardInfoScreen> {
  late Future<CardInfoData?> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _requestLoad();
  }

  Future<CardInfoData?> _requestLoad() =>
      Future<CardInfoData?>.sync(() => widget.controller(widget.cardId));

  void _retry() {
    setState(() {
      _loadFuture = _requestLoad();
    });
  }

  @override
  void didUpdateWidget(covariant CardInfoScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cardId != widget.cardId ||
        oldWidget.controller != widget.controller) {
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
          _fact(strings.cardInfoStatsInterval, '${stats.intervalDays} days'),
          _fact(strings.cardInfoEase, '${stats.easePermill / 10}%'),
          _fact(strings.cardInfoStatsReviews, stats.reviews.toString()),
          _fact(strings.cardInfoStatsLapses, stats.lapses.toString()),
          _fact(strings.cardInfoAverageTime, '${stats.averageSecs}s'),
          _fact(strings.cardInfoTotalTime, '${stats.totalSecs}s'),
          _fact(strings.cardInfoStatsType, stats.cardType),
          _fact(strings.cardInfoNotetype, stats.noteType),
        ]),
      ],
      const SizedBox(height: 20),
      _section(strings.cardInfoNoteSection, [
        for (var index = 0; index < info.note.fields.length; index++)
          _fact(strings.cardInfoField(index + 1), info.note.fields[index]),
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
                      '${strings.cardInfoInterval}: ${_duration(entry.intervalSeconds)}',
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

  String _duration(int seconds) {
    if (seconds >= 86400 && seconds % 86400 == 0) {
      return '${seconds ~/ 86400} days';
    }
    if (seconds >= 3600 && seconds % 3600 == 0) {
      return '${seconds ~/ 3600} hours';
    }
    if (seconds >= 60 && seconds % 60 == 0) {
      return '${seconds ~/ 60} minutes';
    }
    return '$seconds seconds';
  }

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
