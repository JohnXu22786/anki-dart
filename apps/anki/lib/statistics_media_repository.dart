/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:typed_data';

import 'package:anki_backend_protocol/anki/generic.pb.dart' show Empty;
import 'package:anki_backend_protocol/anki/collection.pb.dart'
    show OpChangesWithCount;
import 'package:anki_backend_protocol/anki/media.pb.dart'
    show CheckMediaResponse, TrashMediaFilesRequest;
import 'package:anki_backend_protocol/anki/stats.pb.dart'
    show
        GraphPreferences,
        GraphsRequest,
        GraphsResponse,
        GraphsResponse_Today,
        GraphsResponse_ReviewCountsAndTimes,
        GraphsResponse_ReviewCountsAndTimes_Reviews;
import 'package:anki_backend_protocol/anki/tags.pb.dart'
    show NoteIdsAndTagsRequest;
import 'package:fixnum/fixnum.dart';
import 'package:html/parser.dart' show parseFragment;
import 'package:anki_backend_models/anki_backend_models.dart'
    show RevlogEntry, RevlogReviewKind;

import 'collection_runtime.dart';

/// Collection reports supported by the pinned Anki Core protocol.
abstract interface class StatisticsMediaProvider {
  bool get isCoreStatisticsAvailable;

  bool get isLocalStatisticsAvailable;

  bool get canModifyMedia;

  Future<GraphsResponse> loadStatisticsReport({String search, int days});

  Future<GraphPreferences> loadGraphPreferences();

  Future<void> saveGraphPreferences(GraphPreferences preferences);

  Future<MediaCheckResponse> checkMedia();

  Future<void> trashUnusedMedia(List<String> filenames);

  Future<int> tagMissingMediaNotes(List<int> noteIds, {required String tag});

  Future<void> emptyMediaTrash();

  Future<void> restoreMediaTrash();
}

/// Findings returned by Core MediaService.CheckMedia.
final class MediaCheckResponse {
  const MediaCheckResponse({
    required this.missing,
    required this.unused,
    required this.missingMediaNotes,
    required this.haveTrash,
    required this.report,
  });

  final List<String> missing;
  final List<String> unused;
  final List<int> missingMediaNotes;
  final bool haveTrash;
  final String report;
}

/// Builds the read-only local report from raw note fields and the collection's
/// media directory. The UI labels CSS and template limitations explicitly.
MediaCheckResponse localMediaCheckResponse(
  Iterable<String> noteFields,
  Iterable<String> mediaFiles,
) {
  final references = <String>{};
  for (final fields in noteFields.expand((row) => row.split('\x1f'))) {
    if (fields.contains('<')) {
      for (final element in parseFragment(fields).querySelectorAll(
        'img[src], audio[src], video[src], video[poster], source[src], object[data]',
      )) {
        for (final attr in [
          if (element.localName == 'object') 'data' else 'src',
          if (element.localName == 'video') 'poster',
        ]) {
          final src = element.attributes[attr]?.trim();
          if (src == null) continue;
          if (_isRemoteMedia(src)) continue;
          final path = src.split(RegExp('[?#]')).first;
          if (path.isEmpty) continue;
          try {
            references.add(Uri.decodeComponent(path));
          } on ArgumentError {
            references.add(path);
          } on FormatException {
            references.add(path);
          }
        }
      }
    }
    for (final match in RegExp(
      r'\[(?:sound|video):([^\]]+)\]',
    ).allMatches(fields)) {
      final name = match.group(1)!;
      if (!_isRemoteMedia(name)) references.add(name);
    }
  }
  final files = mediaFiles.toSet();
  final missing = references.difference(files).toList()..sort();
  final unused = files.difference(references).toList()..sort();
  return MediaCheckResponse(
    missing: List.unmodifiable(missing),
    unused: List.unmodifiable(unused),
    missingMediaNotes: const [],
    haveTrash: false,
    report: '',
  );
}

bool _isRemoteMedia(String name) =>
    RegExp(r'^(?:[a-z][a-z0-9+.-]*:|//)', caseSensitive: false).hasMatch(name);

/// Calls the pinned stats and media protobuf services on the active Core
/// collection. SQLite-only and unconfigured targets fail explicitly.
final class CollectionStatisticsMediaProvider
    implements StatisticsMediaProvider {
  const CollectionStatisticsMediaProvider(this._collections);

  final CollectionRuntime _collections;

  @override
  bool get isCoreStatisticsAvailable => _collections.coreOwnsCollection;

  @override
  bool get isLocalStatisticsAvailable =>
      _collections.coreOwnsCollection ||
      (_collections.isInitialized && _collections.storage != null);

  @override
  bool get canModifyMedia => _collections.coreOwnsCollection;

  static const _backendMediaServiceId = 41;
  static const _backendStatsServiceId = 43;
  static const _checkMediaMethodId = 0;
  static const _trashMediaFilesMethodId = 2;
  static const _emptyTrashMethodId = 3;
  static const _restoreTrashMethodId = 4;
  static const _graphsMethodId = 2;
  static const _getGraphPreferencesMethodId = 3;
  static const _setGraphPreferencesMethodId = 4;
  static const _backendTagsServiceId = 45;
  static const _addNoteTagsMethodId = 7;

  Future<Uint8List> _call(int serviceId, int methodId, Uint8List request) {
    if (!_collections.coreOwnsCollection) {
      return Future.error(
        UnsupportedError(
          'Statistics and Media Check require the active Anki Core collection, which is unavailable on this platform.',
        ),
      );
    }
    return _collections.runCoreServiceMethod(serviceId, methodId, request);
  }

  @override
  Future<GraphsResponse> loadStatisticsReport({
    String search = '',
    int days = 31,
  }) async {
    if (!_collections.coreOwnsCollection) {
      final storage = _collections.storage;
      if (storage == null || !_collections.isInitialized) {
        throw UnsupportedError('No active collection is available.');
      }
      if (search.trim().isNotEmpty) {
        // The local report intentionally avoids pretending Anki search terms
        // were applied; Core remains required for search-filtered graph data.
        throw UnsupportedError('Search-filtered statistics require Anki Core.');
      }
      return localStatisticsReport(
        storage.revlog.getAllRevlogEntriesInCardOrder(),
        now: DateTime.now(),
        days: days,
      );
    }
    final bytes = await _call(
      _backendStatsServiceId,
      _graphsMethodId,
      GraphsRequest(search: search, days: days).writeToBuffer(),
    );
    return GraphsResponse.fromBuffer(bytes);
  }

  @override
  Future<GraphPreferences> loadGraphPreferences() async =>
      GraphPreferences.fromBuffer(
        await _call(
          _backendStatsServiceId,
          _getGraphPreferencesMethodId,
          Empty().writeToBuffer(),
        ),
      );

  @override
  Future<void> saveGraphPreferences(GraphPreferences preferences) async {
    await _call(
      _backendStatsServiceId,
      _setGraphPreferencesMethodId,
      preferences.writeToBuffer(),
    );
  }

  @override
  Future<MediaCheckResponse> checkMedia() async {
    if (!_collections.coreOwnsCollection) {
      final storage = _collections.storage;
      if (storage == null || !_collections.isInitialized) {
        throw UnsupportedError('No active collection is available.');
      }
      return localMediaCheckResponse(
        storage.noteFieldsForMediaReport(),
        await storage.listMedia(),
      );
    }
    final response = CheckMediaResponse.fromBuffer(
      await _call(
        _backendMediaServiceId,
        _checkMediaMethodId,
        Empty().writeToBuffer(),
      ),
    );
    return MediaCheckResponse(
      missing: List.unmodifiable(response.missing),
      unused: List.unmodifiable(response.unused),
      missingMediaNotes: List.unmodifiable(
        response.missingMediaNotes.map((id) => id.toInt()),
      ),
      haveTrash: response.haveTrash,
      report: response.report,
    );
  }

  @override
  Future<void> trashUnusedMedia(List<String> filenames) async {
    if (filenames.isEmpty) return;
    await _call(
      _backendMediaServiceId,
      _trashMediaFilesMethodId,
      TrashMediaFilesRequest(fnames: filenames).writeToBuffer(),
    );
  }

  @override
  Future<int> tagMissingMediaNotes(
    List<int> noteIds, {
    required String tag,
  }) async {
    if (noteIds.isEmpty) return 0;
    final bytes = await _call(
      _backendTagsServiceId,
      _addNoteTagsMethodId,
      NoteIdsAndTagsRequest(
        noteIds: noteIds.map(Int64.new),
        tags: tag,
      ).writeToBuffer(),
    );
    return OpChangesWithCount.fromBuffer(bytes).count;
  }

  @override
  Future<void> emptyMediaTrash() async {
    await _call(
      _backendMediaServiceId,
      _emptyTrashMethodId,
      Empty().writeToBuffer(),
    );
  }

  @override
  Future<void> restoreMediaTrash() async {
    await _call(
      _backendMediaServiceId,
      _restoreTrashMethodId,
      Empty().writeToBuffer(),
    );
  }
}

/// Local calendar dates use UTC date components to avoid DST rounding.
GraphsResponse localStatisticsReport(
  Iterable<RevlogEntry> entries, {
  required DateTime now,
  required int days,
}) {
  final summary = GraphsResponse_Today();
  final today = DateTime.utc(now.year, now.month, now.day);
  final counts = <int, GraphsResponse_ReviewCountsAndTimes_Reviews>{};
  final times = <int, GraphsResponse_ReviewCountsAndTimes_Reviews>{};
  for (final entry in entries) {
    final entryDate = DateTime.fromMillisecondsSinceEpoch(
      entry.id.value.toInt(),
    );
    final offset = DateTime.utc(
      entryDate.year,
      entryDate.month,
      entryDate.day,
    ).difference(today).inDays;
    if (offset > 0 || offset <= -days) continue;
    if (entry.buttonChosen < 1 ||
        entry.buttonChosen > 4 ||
        entry.reviewKind == RevlogReviewKind.manual ||
        entry.reviewKind == RevlogReviewKind.rescheduled) {
      continue;
    }
    if (offset == 0) {
      summary.answerCount++;
      if (entry.buttonChosen > 1) summary.correctCount++;
      summary.answerMillis += entry.takenMillis;
    }
    final count = counts.putIfAbsent(
      offset,
      GraphsResponse_ReviewCountsAndTimes_Reviews.new,
    );
    final time = times.putIfAbsent(
      offset,
      GraphsResponse_ReviewCountsAndTimes_Reviews.new,
    );
    switch (entry.reviewKind) {
      case RevlogReviewKind.learning:
        count.learn++;
        time.learn += entry.takenMillis;
      case RevlogReviewKind.relearning:
        count.relearn++;
        time.relearn += entry.takenMillis;
      case RevlogReviewKind.review:
        if (entry.lastInterval >= 21) {
          count.mature++;
          time.mature += entry.takenMillis;
        } else {
          count.young++;
          time.young += entry.takenMillis;
        }
      case RevlogReviewKind.filtered:
        count.filtered++;
        time.filtered += entry.takenMillis;
      case RevlogReviewKind.manual || RevlogReviewKind.rescheduled:
        break;
    }
  }
  return GraphsResponse(
    today: summary,
    reviews: GraphsResponse_ReviewCountsAndTimes(count: counts, time: times),
  );
}
