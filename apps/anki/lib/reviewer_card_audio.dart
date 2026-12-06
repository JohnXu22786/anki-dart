/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart' as audio;
import 'package:flutter/foundation.dart';
import 'package:html/dom.dart' as html;
import 'package:html/parser.dart' as html_parser;

import 'reviewer_video.dart' show reviewerIsVideoReference;

enum ReviewerAudioSide { question, answer }

extension on ReviewerAudioSide {
  String get sourceCode => this == ReviewerAudioSide.question ? 'q' : 'a';
}

final class ReviewerAudioTrack {
  ReviewerAudioTrack(this.filename, this.bytes)
    : mimeType = reviewerAudioMimeType(filename);

  final String filename;
  final Uint8List bytes;
  final String mimeType;
}

final class ReviewerCardAudioContent {
  const ReviewerCardAudioContent({
    required this.html,
    required this.tracks,
    this.mediaItems = const [],
  });

  final String html;
  final List<ReviewerAudioTrack> tracks;
  final List<ReviewerMediaItem> mediaItems;
}

sealed class ReviewerMediaItem {
  const ReviewerMediaItem();
}

final class ReviewerAudioMediaItem extends ReviewerMediaItem {
  const ReviewerAudioMediaItem(this.trackIndex);
  final int trackIndex;

  @override
  bool operator ==(Object other) =>
      other is ReviewerAudioMediaItem && other.trackIndex == trackIndex;

  @override
  int get hashCode => trackIndex.hashCode;
}

final class ReviewerVideoMediaItem extends ReviewerMediaItem {
  const ReviewerVideoMediaItem(this.playId, {this.autoplay = true});
  final String playId;
  final bool autoplay;

  @override
  bool operator ==(Object other) =>
      other is ReviewerVideoMediaItem &&
      other.playId == playId &&
      other.autoplay == autoplay;

  @override
  int get hashCode => Object.hash(playId, autoplay);
}

bool reviewerHasAudioOnSide({
  required Iterable<ReviewerAudioTrack> question,
  required Iterable<ReviewerAudioTrack> answer,
  Iterable<ReviewerMediaItem> questionItems = const [],
  Iterable<ReviewerMediaItem> answerItems = const [],
  required bool showingAnswer,
}) => showingAnswer
    ? answer.isNotEmpty || answerItems.isNotEmpty
    : question.isNotEmpty || questionItems.isNotEmpty;

List<ReviewerAudioTrack> reviewerAnswerAudioTracks({
  required Iterable<ReviewerAudioTrack> answer,
  required bool autoplay,
}) => autoplay ? answer.toList(growable: false) : const [];

List<ReviewerAudioTrack> reviewerReplayAudioTracks({
  required Iterable<ReviewerAudioTrack> question,
  required Iterable<ReviewerAudioTrack> answer,
  required bool showingAnswer,
  required bool replayQuestionOnAnswer,
}) => showingAnswer
    ? [if (replayQuestionOnAnswer) ...question, ...answer]
    : question.toList(growable: false);

typedef ReviewerMediaReader = Future<Stream<List<int>>?> Function(
  String filename,
);

/// Replaces local sound references with ordered Reviewer playback links.
/// Remote URLs and unresolved references remain as they appeared in the card.
Future<ReviewerCardAudioContent> prepareReviewerCardAudio(
  String sourceHtml, {
  required String cardIdentity,
  required ReviewerAudioSide side,
  required ReviewerMediaReader readMedia,
}) async {
  final fragment = html_parser.parseFragment(sourceHtml);
  final tracks = <ReviewerAudioTrack>[];
  final mediaItems = <ReviewerMediaItem>[];

  Future<int?> addTrack(String reference) async {
    final filename = reference.trim();
    if (filename.isEmpty || _isRemoteMediaReference(filename)) return null;
    try {
      final stream = await readMedia(filename);
      if (stream == null) return null;
      final bytes = await stream.expand((chunk) => chunk).toList();
      if (bytes.isEmpty) return null;
      final index = tracks.length;
      tracks.add(ReviewerAudioTrack(filename, Uint8List.fromList(bytes)));
      mediaItems.add(ReviewerAudioMediaItem(index));
      return index;
    } on Object {
      return null;
    }
  }

  html.Element playLink(int index) => html.Element.tag('a')
    ..classes.addAll(['replay-button', 'soundLink'])
    ..attributes['href'] = 'playsound:${side.sourceCode}:$index'
    ..attributes['aria-label'] = 'Play ${tracks[index].filename}'
    ..text = '▶';

  html.Element videoTag(String filename, String playId) =>
      html.Element.tag('video')
        ..attributes['src'] = filename
        ..attributes['controls'] = ''
        ..attributes['controlslist'] = 'nodownload'
        ..attributes['data-file'] = filename
        ..attributes['data-play'] = playId;

  void replaceNode(html.Node node, List<html.Node> replacements) {
    final parent = node.parentNode;
    if (parent == null) return;
    final index = parent.nodes.indexOf(node);
    parent.nodes.removeAt(index);
    parent.nodes.insertAll(index, replacements);
  }

  Future<void> processNode(html.Node node) async {
    if (node is html.Text) {
      final matches = RegExp(r'\[sound:([^\]]+)\]').allMatches(node.data);
      if (matches.isEmpty) return;
      final parent = node.parent;
      if (parent == null) return;
      final replacements = <html.Node>[];
      var cursor = 0;
      for (final match in matches) {
        if (match.start > cursor) {
          replacements.add(html.Text(node.data.substring(cursor, match.start)));
        }
        final reference = match.group(1)!.trim();
        if (reviewerIsVideoReference(reference) &&
            !_isRemoteMediaReference(reference)) {
          final playId =
              '$cardIdentity:${side.sourceCode}:${mediaItems.length}';
          mediaItems.add(ReviewerVideoMediaItem(playId));
          replacements.add(videoTag(reference, playId));
        } else {
          final index = await addTrack(reference);
          replacements.add(
            index == null ? html.Text(match.group(0)!) : playLink(index),
          );
        }
        cursor = match.end;
      }
      if (cursor < node.data.length) {
        replacements.add(html.Text(node.data.substring(cursor)));
      }
      replaceNode(node, replacements);
      return;
    }

    if (node is html.Element && node.localName == 'audio') {
      final reference =
          node.attributes['src'] ??
          node.querySelector('source[src]')?.attributes['src'];
      if (reference != null) {
        final index = await addTrack(reference);
        if (index != null) {
          replaceNode(node, [playLink(index)]);
          return;
        }
      }
    }
    if (node is html.Element && node.localName == 'img') {
      final reference = node.attributes['src'];
      if (reference != null && !_isRemoteMediaReference(reference)) {
        try {
          final stream = await readMedia(reference.trim());
          final mimeType = _reviewerImageMimeType(reference);
          if (stream != null && mimeType != null) {
            final bytes = await stream.expand((chunk) => chunk).toList();
            if (bytes.isNotEmpty) {
              node.attributes['src'] =
                  'data:$mimeType;base64,${base64Encode(bytes)}';
            }
          }
        } on Object {
          // A missing or unreadable image stays as authored in the card HTML.
        }
      }
    }
    if (node is html.Element && node.localName == 'video') {
      final playId = '$cardIdentity:${side.sourceCode}:${mediaItems.length}';
      node.attributes['data-play'] = playId;
      final source =
          node.attributes['src'] ??
          node.querySelector('source[src]')?.attributes['src'];
      if (source != null) {
        node.attributes.putIfAbsent('data-file', () => source);
      }
      mediaItems.add(
        ReviewerVideoMediaItem(
          playId,
          autoplay: node.attributes.containsKey('autoplay'),
        ),
      );
      return;
    }
    if (node is html.Element &&
        (node.localName == 'script' || node.localName == 'style')) {
      return;
    }

    for (final child in node.nodes.toList()) {
      await processNode(child);
    }
  }

  for (final child in fragment.nodes.toList()) {
    await processNode(child);
  }
  return ReviewerCardAudioContent(
    html: fragment.outerHtml,
    tracks: tracks,
    mediaItems: mediaItems,
  );
}

bool _isRemoteMediaReference(String reference) {
  final normalized = reference.trim();
  if (normalized.startsWith('//') || normalized.startsWith('/')) return true;
  final uri = Uri.tryParse(normalized);
  return uri?.hasScheme ?? false;
}

String reviewerAudioMimeType(String filename) =>
    switch (filename.split('.').last.toLowerCase()) {
      'aac' => 'audio/aac',
      'flac' => 'audio/flac',
      'm4a' || 'mp4' => 'audio/mp4',
      'mid' || 'midi' => 'audio/midi',
      'mp3' => 'audio/mpeg',
      'oga' || 'ogg' || 'opus' => 'audio/ogg',
      'wav' => 'audio/wav',
      'webm' => 'audio/webm',
      _ => 'application/octet-stream',
    };

String? _reviewerImageMimeType(String filename) => switch (filename
    .split('?')
    .first
    .split('#')
    .first
    .split('.')
    .last
    .toLowerCase()) {
  'bmp' => 'image/bmp',
  'gif' => 'image/gif',
  'jpeg' || 'jpg' => 'image/jpeg',
  'png' => 'image/png',
  'webp' => 'image/webp',
  _ => null,
};

List<ReviewerMediaItem> reviewerReplayMediaItems({
  required ReviewerCardAudioContent? question,
  required ReviewerCardAudioContent? answer,
  required bool showingAnswer,
  required bool replayQuestionOnAnswer,
}) {
  if (!showingAnswer) {
    return _explicitReplayItems(question?.mediaItems ?? const []);
  }
  final questionItems = replayQuestionOnAnswer
      ? question?.mediaItems ?? const <ReviewerMediaItem>[]
      : const <ReviewerMediaItem>[];
  final answerItems = answer?.mediaItems ?? const <ReviewerMediaItem>[];
  final answerOffset = replayQuestionOnAnswer
      ? question?.tracks.length ?? 0
      : 0;
  return _explicitReplayItems([
    ...questionItems,
    for (final item in answerItems)
      if (item case ReviewerAudioMediaItem(:final trackIndex))
        ReviewerAudioMediaItem(trackIndex + answerOffset)
      else
        item,
  ]);
}

List<ReviewerMediaItem> _explicitReplayItems(
  Iterable<ReviewerMediaItem> items,
) => [
  for (final item in items)
    if (item case ReviewerVideoMediaItem(:final playId))
      ReviewerVideoMediaItem(playId)
    else
      item,
];

abstract interface class ReviewerAudioPlayer {
  /// Completes after playback finishes, or after [stop] interrupts it.
  Future<void> play(Uint8List bytes, String mimeType);

  Future<void> stop();
  Future<void> dispose();
}

final class AudioplayersReviewerAudioPlayer implements ReviewerAudioPlayer {
  audio.AudioPlayer? _player;
  final Set<audio.AudioPlayer> _players = {};
  final Map<audio.AudioPlayer, Future<void>> _disposingPlayers = {};
  Completer<void>? _activeCompletion;
  Object? _stopFailure;
  bool _disposed = false;

  @override
  Future<void> play(Uint8List bytes, String mimeType) async {
    if (_disposed) return;
    if (_stopFailure case final error?) throw error;
    final player = audio.AudioPlayer();
    _players.add(player);
    _player = player;
    final completed = Completer<void>();
    _activeCompletion = completed;
    final completionSubscription = player.onPlayerComplete.listen((_) {
      if (!completed.isCompleted) completed.complete();
    });
    final stopSubscription = player.onPlayerStateChanged.listen((state) {
      if (state == audio.PlayerState.stopped && !completed.isCompleted) {
        completed.complete();
      }
    });
    final errorSubscription = player.eventStream.listen(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        if (!completed.isCompleted) completed.completeError(error, stackTrace);
      },
    );
    try {
      final playerStarted = player.play(
        audio.BytesSource(bytes, mimeType: mimeType),
      );
      await Future.any<void>([
        playerStarted.then((_) => completed.future),
        completed.future,
      ]);
    } finally {
      await completionSubscription.cancel();
      await stopSubscription.cancel();
      await errorSubscription.cancel();
      if (identical(_activeCompletion, completed)) _activeCompletion = null;
      if (identical(_player, player)) _player = null;
      await _disposePlayer(player);
    }
  }

  @override
  Future<void> stop() async {
    final player = _player;
    if (player == null) {
      if (_stopFailure == null) return;
      for (final retiredPlayer in _players.toList()) {
        await _disposePlayer(retiredPlayer);
      }
      if (_players.isEmpty) _stopFailure = null;
      if (_stopFailure case final error?) throw error;
      return;
    }
    final completion = _activeCompletion;
    Object? stopError;
    StackTrace? stopStackTrace;
    try {
      await player.stop();
    } on Object catch (error, stackTrace) {
      stopError = error;
      stopStackTrace = stackTrace;
    }
    if (stopError == null && completion != null && !completion.isCompleted) {
      stopError = StateError('AudioPlayer.stop did not end playback.');
      stopStackTrace = StackTrace.current;
    }
    if (stopError != null) {
      _stopFailure = stopError;
      if (identical(_player, player)) _player = null;
      if (completion != null && !completion.isCompleted) completion.complete();
      await _disposePlayer(player);
      Error.throwWithStackTrace(stopError, stopStackTrace!);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _player = null;
    for (final player in _players.toList()) {
      await _disposePlayer(player);
    }
  }

  Future<void> _disposePlayer(audio.AudioPlayer player) async {
    if (!_players.contains(player)) return;
    final disposing = _disposingPlayers[player];
    if (disposing != null) return disposing;
    final future = _disposePlayerOnce(player);
    _disposingPlayers[player] = future;
    await future;
  }

  Future<void> _disposePlayerOnce(audio.AudioPlayer player) async {
    try {
      await player.dispose();
      _players.remove(player);
    } on Object {
      // A platform can already have released its audio handle during teardown.
    } finally {
      _disposingPlayers.remove(player);
    }
  }
}

/// Owns ordered playback and publishes a completion future for Auto Advance.
final class ReviewerAudioPlayback extends ChangeNotifier {
  ReviewerAudioPlayback(this._player);

  final ReviewerAudioPlayer _player;
  Future<void> _playbackComplete = Future<void>.value();
  Completer<void>? _activeCompletion;
  int _generation = 0;
  Completer<void>? _cancelCurrentTrack;
  bool _isPlaying = false;
  bool _disposed = false;
  Object? _error;

  bool get isPlaying => _isPlaying;
  Object? get error => _error;
  Future<void> get playbackComplete => _playbackComplete;

  Future<void> playTracks(Iterable<ReviewerAudioTrack> tracks) async {
    final items = <ReviewerMediaItem>[];
    final queue = tracks.toList(growable: false);
    for (var index = 0; index < queue.length; index++) {
      items.add(ReviewerAudioMediaItem(index));
    }
    await playMediaItems(items, queue);
  }

  Future<void> playMediaItems(
    Iterable<ReviewerMediaItem> items,
    Iterable<ReviewerAudioTrack> tracks, {
    Future<bool> Function(String playId, Future<void> cancel)? playVideo,
  }) async {
    if (_disposed) return;
    final queue = items.toList(growable: false);
    final audioTracks = tracks.toList(growable: false);
    final previousCompletion = _activeCompletion;
    _generation++;
    final generation = _generation;
    _cancelCurrentTrack?.complete();
    final completion = Completer<void>();
    _activeCompletion = completion;
    _playbackComplete = completion.future;
    _error = null;
    _isPlaying = queue.isNotEmpty || (_isPlaying && previousCompletion != null);
    notifyListeners();
    var stopFailed = false;
    try {
      try {
        await _player.stop();
      } on Object catch (error) {
        _error = error;
        stopFailed = true;
      } finally {
        if (previousCompletion != null && !previousCompletion.isCompleted) {
          previousCompletion.complete();
        }
      }
      if (stopFailed) return;
      for (final item in queue) {
        if (_disposed || !identical(_activeCompletion, completion)) break;
        try {
          if (item is ReviewerAudioMediaItem) {
            final track = audioTracks[item.trackIndex];
            await _player.play(track.bytes, track.mimeType);
          } else if (item is ReviewerVideoMediaItem &&
              item.autoplay &&
              playVideo != null) {
            final cancelled = Completer<void>();
            _cancelCurrentTrack = cancelled;
            var ended = true;
            await Future.any([
              playVideo(
                item.playId,
                cancelled.future,
              ).then((value) => ended = value),
              cancelled.future,
            ]);
            if (!ended || generation != _generation) break;
          }
        } on Object catch (error) {
          _error ??= error;
        }
      }
    } finally {
      if (identical(_activeCompletion, completion)) {
        _activeCompletion = null;
        _cancelCurrentTrack = null;
        _isPlaying = false;
        notifyListeners();
        if (!completion.isCompleted) completion.complete();
      }
    }
  }

  Future<void> stop() async {
    if (_isPlaying || _activeCompletion != null) {
      final generation = ++_generation;
      final completion = _activeCompletion;
      _activeCompletion = null;
      _cancelCurrentTrack?.complete();
      _cancelCurrentTrack = null;
      try {
        await _player.stop();
      } on Object catch (error) {
        _error ??= error;
      } finally {
        if (completion != null && !completion.isCompleted) {
          completion.complete();
        }
        if (generation == _generation) {
          _isPlaying = false;
          if (!_disposed) notifyListeners();
        }
      }
    }
  }

  void clearError() {
    if (_error == null || _disposed) return;
    _error = null;
    notifyListeners();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    await stop();
    _disposed = true;
    try {
      await _player.dispose();
    } on Object {
      // A platform can already have released its audio handle during teardown.
    }
    super.dispose();
  }
}
