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
    show GraphPreferences, GraphsRequest, GraphsResponse;
import 'package:anki_backend_protocol/anki/tags.pb.dart'
    show NoteIdsAndTagsRequest;
import 'package:fixnum/fixnum.dart';

import 'collection_runtime.dart';

/// Collection reports supported by the pinned Anki Core protocol.
abstract interface class StatisticsMediaProvider {
  bool get isCoreStatisticsAvailable;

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

/// Calls the pinned stats and media protobuf services on the active Core
/// collection. SQLite-only and unconfigured targets fail explicitly.
final class CollectionStatisticsMediaProvider
    implements StatisticsMediaProvider {
  const CollectionStatisticsMediaProvider(this._collections);

  final CollectionRuntime _collections;

  @override
  bool get isCoreStatisticsAvailable => _collections.coreOwnsCollection;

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
