/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:audioplayers/audioplayers.dart' as audio;
import 'package:flutter/foundation.dart';
import 'package:html/dom.dart' as html;
import 'package:html/parser.dart' as html_parser;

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
  const ReviewerCardAudioContent({required this.html, required this.tracks});

  final String html;
  final List<ReviewerAudioTrack> tracks;
}

bool reviewerHasAudioOnSide({
  required Iterable<ReviewerAudioTrack> question,
  required Iterable<ReviewerAudioTrack> answer,
  required bool showingAnswer,
}) => (showingAnswer ? answer : question).isNotEmpty;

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
  required ReviewerAudioSide side,
  required ReviewerMediaReader readMedia,
}) async {
  final fragment = html_parser.parseFragment(sourceHtml);
  final tracks = <ReviewerAudioTrack>[];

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
        final index = await addTrack(match.group(1)!);
        replacements.add(
          index == null ? html.Text(match.group(0)!) : playLink(index),
        );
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
  return ReviewerCardAudioContent(html: fragment.outerHtml, tracks: tracks);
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

abstract interface class ReviewerAudioPlayer {
  /// Completes after playback finishes, or after [stop] interrupts it.
  Future<void> play(Uint8List bytes, String mimeType);

  Future<void> stop();
  Future<void> dispose();
}

final class AudioplayersReviewerAudioPlayer implements ReviewerAudioPlayer {
  AudioplayersReviewerAudioPlayer() : _player = audio.AudioPlayer();

  final audio.AudioPlayer _player;

  @override
  Future<void> play(Uint8List bytes, String mimeType) async {
    final completed = Completer<void>();
    var hasStarted = false;
    final completionSubscription = _player.onPlayerComplete.listen((_) {
      if (!completed.isCompleted) completed.complete();
    });
    final stopSubscription = _player.onPlayerStateChanged.listen((state) {
      if (state == audio.PlayerState.playing) hasStarted = true;
      if (hasStarted &&
          state == audio.PlayerState.stopped &&
          !completed.isCompleted) {
        completed.complete();
      }
    });
    try {
      await _player.play(audio.BytesSource(bytes, mimeType: mimeType));
      await completed.future;
    } finally {
      await completionSubscription.cancel();
      await stopSubscription.cancel();
    }
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> dispose() => _player.dispose();
}

/// Owns ordered playback and publishes a completion future for Auto Advance.
final class ReviewerAudioPlayback extends ChangeNotifier {
  ReviewerAudioPlayback(this._player);

  final ReviewerAudioPlayer _player;
  Future<void> _playbackComplete = Future<void>.value();
  Completer<void>? _activeCompletion;
  int _generation = 0;
  bool _isPlaying = false;
  bool _disposed = false;
  Object? _error;

  bool get isPlaying => _isPlaying;
  Object? get error => _error;
  Future<void> get playbackComplete => _playbackComplete;

  Future<void> playTracks(Iterable<ReviewerAudioTrack> tracks) async {
    if (_disposed) return;
    final queue = tracks.toList(growable: false);
    final previousCompletion = _activeCompletion;
    _generation++;
    final completion = Completer<void>();
    _activeCompletion = completion;
    _playbackComplete = completion.future;
    _error = null;
    _isPlaying = queue.isNotEmpty || (_isPlaying && previousCompletion != null);
    notifyListeners();
    try {
      try {
        await _player.stop();
      } on Object catch (error) {
        _error = error;
      } finally {
        if (previousCompletion != null && !previousCompletion.isCompleted) {
          previousCompletion.complete();
        }
      }
      for (final track in queue) {
        if (_disposed || !identical(_activeCompletion, completion)) break;
        try {
          await _player.play(track.bytes, track.mimeType);
        } on Object catch (error) {
          _error ??= error;
        }
      }
    } finally {
      if (identical(_activeCompletion, completion)) {
        _activeCompletion = null;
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
