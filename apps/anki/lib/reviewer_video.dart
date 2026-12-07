/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:html/dom.dart' as html;
import 'package:video_player/video_player.dart';

import 'l10n/app_localizations.dart';
import 'reviewer_card_audio.dart'
    show
        AudioplayersReviewerAudioPlayer,
        ReviewerAudioPlayer,
        reviewerAudioMimeType;

typedef ReviewerVideoMediaReader = Future<List<int>?> Function(String filename);
typedef ReviewerVideoGroupPlay = Future<bool> Function(Future<void> cancel);

Future<bool> reviewerPlayAudioOnlyMedia({
  required Future<void> Function() play,
  required Future<void> Function() stop,
  required Future<void> cancel,
  required Future<void> userStop,
}) async {
  final completion = Completer<bool>();
  var cancelled = false;
  var stoppedByUser = false;
  unawaited(
    play().then(
      (_) {
        if (!completion.isCompleted) {
          completion.complete(!cancelled && !stoppedByUser);
        }
      },
      onError: (Object _) {
        if (!completion.isCompleted) completion.complete(false);
      },
    ),
  );
  unawaited(
    cancel.then((_) async {
      if (completion.isCompleted) return;
      cancelled = true;
      try {
        await stop();
      } on Object {
        // A failed stop still releases the AV group instead of hanging review.
      }
      if (!completion.isCompleted) completion.complete(false);
    }),
  );
  unawaited(
    userStop.then((_) async {
      if (completion.isCompleted) return;
      stoppedByUser = true;
      try {
        await stop();
      } on Object {
        // A failed stop still releases the AV group instead of hanging review.
      }
      if (!completion.isCompleted) completion.complete(false);
    }),
  );
  return completion.future;
}

final class _WaitingReviewerVideoPlay {
  _WaitingReviewerVideoPlay(this.cancel);

  final Future<void> cancel;
  final Completer<bool> completion = Completer<bool>();
}

/// Connects AV tags in the prepared card HTML to their inline video players.
final class ReviewerVideoPlaybackRegistry {
  final Map<String, ({Object token, ReviewerVideoGroupPlay play})> _players =
      {};
  final Map<String, List<_WaitingReviewerVideoPlay>> _waiting = {};
  final Set<String> _failedPlayIds = {};
  bool _disposed = false;

  void register(String playId, Object token, ReviewerVideoGroupPlay play) {
    if (_disposed) return;
    _failedPlayIds.remove(playId);
    _players[playId] = (token: token, play: play);
    final waiting = _waiting.remove(playId) ?? const [];
    for (final request in waiting) {
      unawaited(_playRegistered(request, _players[playId]!));
    }
  }

  void fail(String playId, Object token) {
    if (_disposed) return;
    final player = _players[playId];
    if (player != null && !identical(player.token, token)) return;
    if (player != null) {
      _players.remove(playId);
    }
    _failedPlayIds.add(playId);
    _completeWaiting(playId, false);
  }

  void unregister(String playId, Object token) {
    if (identical(_players[playId]?.token, token)) {
      _players.remove(playId);
      _completeWaiting(playId, false);
    }
  }

  Future<bool> play(String playId, Future<void> cancel) async {
    if (_disposed || _failedPlayIds.contains(playId)) return false;
    final player = _players[playId];
    final request = _WaitingReviewerVideoPlay(cancel);
    unawaited(
      cancel.then((_) {
        final waiting = _waiting[playId];
        waiting?.remove(request);
        if (waiting?.isEmpty ?? false) _waiting.remove(playId);
        if (!request.completion.isCompleted) request.completion.complete(false);
      }),
    );
    if (player != null) {
      unawaited(_playRegistered(request, player));
    } else {
      _waiting.putIfAbsent(playId, () => []).add(request);
    }
    return request.completion.future;
  }

  Future<void> _playRegistered(
    _WaitingReviewerVideoPlay request,
    ({Object token, ReviewerVideoGroupPlay play}) player,
  ) async {
    if (request.completion.isCompleted) return;
    try {
      final result = await player.play(request.cancel);
      if (!request.completion.isCompleted) request.completion.complete(result);
    } on Object {
      if (!request.completion.isCompleted) request.completion.complete(false);
    }
  }

  void _completeWaiting(String playId, bool result) {
    final waiting = _waiting.remove(playId) ?? const [];
    for (final request in waiting) {
      if (!request.completion.isCompleted) request.completion.complete(result);
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    for (final playId in _waiting.keys.toList()) {
      _completeWaiting(playId, false);
    }
    _players.clear();
    _failedPlayIds.clear();
  }
}

final class ReviewerVideoSource {
  const ReviewerVideoSource(this.reference, this.mimeType);

  final String reference;
  final String? mimeType;

  @override
  bool operator ==(Object other) =>
      other is ReviewerVideoSource &&
      other.reference == reference &&
      other.mimeType == mimeType;

  @override
  int get hashCode => Object.hash(reference, mimeType);
}

final class ReviewerVideoElement {
  const ReviewerVideoElement({
    required this.sources,
    required this.controls,
    required this.autoplay,
    required this.loop,
    required this.muted,
    required this.poster,
    required this.playId,
    required this.width,
    required this.widthPercent,
    required this.height,
    required this.heightPercent,
    required this.objectFit,
  });

  final List<ReviewerVideoSource> sources;
  final bool controls;
  final bool autoplay;
  final bool loop;
  final bool muted;
  final String? poster;
  final String? playId;
  final double? width;
  final double? widthPercent;
  final double? height;
  final double? heightPercent;
  final BoxFit objectFit;
}

final class _ResolvedReviewerVideoSource {
  const _ResolvedReviewerVideoSource(this.uri, this.localBytes);

  final Uri uri;
  final Uint8List? localBytes;
}

ReviewerVideoElement reviewerVideoElement(
  html.Element element, {
  Style? computedStyle,
}) {
  final attributes = element.attributes;
  final sources = <ReviewerVideoSource>[
    if (attributes['src']?.trim().isNotEmpty == true)
      ReviewerVideoSource(
        attributes['src']!.trim(),
        attributes['type']?.trim(),
      ),
    for (final source in element.querySelectorAll('source[src]'))
      ReviewerVideoSource(
        source.attributes['src']!.trim(),
        source.attributes['type']?.trim(),
      ),
  ];
  final style = _parseInlineStyle(attributes['style'] ?? '');
  final computedWidth = _cssDimension(computedStyle?.width);
  final computedHeight = _cssDimension(computedStyle?.height);
  return ReviewerVideoElement(
    sources: sources,
    controls: attributes.containsKey('controls'),
    autoplay: attributes.containsKey('autoplay'),
    loop: attributes.containsKey('loop'),
    muted: attributes.containsKey('muted'),
    poster: attributes['poster'],
    playId: attributes['data-play'],
    width:
        _videoDimension(attributes['width']) ??
        computedWidth ??
        _videoDimension(style['width']),
    widthPercent:
        _videoPercentage(attributes['width']) ??
        _cssPercentage(computedStyle?.width) ??
        _videoPercentage(style['width']),
    height:
        _videoDimension(attributes['height']) ??
        computedHeight ??
        _videoDimension(style['height']),
    heightPercent:
        _videoPercentage(attributes['height']) ??
        _cssPercentage(computedStyle?.height) ??
        _videoPercentage(style['height']),
    objectFit: _objectFit(style['object-fit']),
  );
}

Future<Uri?> resolveReviewerVideoUri(
  String reference,
  ReviewerVideoMediaReader readMedia, {
  String? mimeType,
  Uri? baseUri,
}) async {
  return (await _resolveReviewerVideoSource(
    reference,
    readMedia,
    mimeType: mimeType,
    baseUri: baseUri,
  ))?.uri;
}

Future<_ResolvedReviewerVideoSource?> _resolveReviewerVideoSource(
  String reference,
  ReviewerVideoMediaReader readMedia, {
  String? mimeType,
  Uri? baseUri,
}) async {
  final normalized = reference.trim();
  if (normalized.isEmpty) return null;
  if (_isRemoteVideoReference(normalized)) {
    final uri = resolveReviewerRemoteUri(normalized, baseUri: baseUri);
    return uri == null ? null : _ResolvedReviewerVideoSource(uri, null);
  }
  try {
    final bytes = await readMedia(normalized);
    if (bytes == null || bytes.isEmpty) return null;
    final typedBytes = Uint8List.fromList(bytes);
    return _ResolvedReviewerVideoSource(
      Uri.dataFromBytes(
        typedBytes,
        mimeType: mimeType ?? reviewerVideoMimeType(normalized),
      ),
      typedBytes,
    );
  } on Object {
    return null;
  }
}

/// Resolves remote and root/protocol-relative HTML URLs to usable network URIs.
/// Relative URLs without an HTTP(S) origin are unsupported on native targets.
Uri? resolveReviewerRemoteUri(String reference, {Uri? baseUri}) {
  final normalized = reference.trim();
  if (normalized.isEmpty) return null;
  final uri = Uri.tryParse(normalized);
  if (uri == null) return null;
  if (uri.hasScheme) {
    if (uri.scheme == 'http' || uri.scheme == 'https' || uri.scheme == 'data') {
      return uri;
    }
    if (kIsWeb && uri.scheme == 'blob') return uri;
    return null;
  }
  final base = baseUri ?? (kIsWeb ? Uri.base : null);
  if (base == null ||
      (base.scheme != 'http' && base.scheme != 'https') ||
      base.host.isEmpty) {
    return null;
  }
  final resolved = base.resolveUri(uri);
  if ((resolved.scheme != 'http' && resolved.scheme != 'https') ||
      resolved.host.isEmpty) {
    return null;
  }
  return resolved;
}

bool reviewerIsVideoReference(String reference) {
  final path = Uri.tryParse(reference.trim())?.path ?? reference.trim();
  // AnkiDroid probes ambiguous containers after opening them. The shared
  // media-kit backend supplies equivalent video-track metadata at initialize.
  return const {
    'mov',
    'mkv',
    'mp4',
    'mpg',
    'mpeg',
    'webm',
  }.contains(path.split('.').last.toLowerCase());
}

String reviewerVideoMimeType(String filename) {
  final path = Uri.tryParse(filename.trim())?.path ?? filename.trim();
  return switch (path.split('.').last.toLowerCase()) {
    '3g2' || '3gp' => 'video/3gpp',
    'avi' => 'video/x-msvideo',
    'm4v' || 'mp4' => 'video/mp4',
    'mkv' => 'video/x-matroska',
    'mov' => 'video/quicktime',
    'mpeg' || 'mpg' => 'video/mpeg',
    'ogv' => 'video/ogg',
    'webm' => 'video/webm',
    'wmv' => 'video/x-ms-wmv',
    _ => 'application/octet-stream',
  };
}

bool _isRemoteVideoReference(String reference) {
  if (reference.startsWith('//') || reference.startsWith('/')) return true;
  return Uri.tryParse(reference)?.hasScheme ?? false;
}

Map<String, String> _parseInlineStyle(String style) => {
  for (final declaration in style.split(';'))
    if (declaration.contains(':'))
      declaration.split(':').first.trim().toLowerCase(): declaration
          .substring(declaration.indexOf(':') + 1)
          .trim(),
};

double? _videoDimension(String? value) {
  if (value == null) return null;
  return double.tryParse(value.trim().replaceFirst(RegExp(r'(px|pt)$'), ''));
}

double? _videoPercentage(String? value) {
  if (value == null || !value.trim().endsWith('%')) return null;
  final percentage = double.tryParse(
    value.trim().substring(0, value.trim().length - 1),
  );
  return percentage == null ? null : percentage / 100;
}

double? _cssDimension(Dimension? value) {
  if (value == null || value.unit == Unit.auto || value.unit == Unit.percent) {
    return null;
  }
  if (value.unit == Unit.rem || value.unit == Unit.em) return null;
  return value.value;
}

double? _cssPercentage(Dimension? value) =>
    value?.unit == Unit.percent ? value!.value / 100 : null;

BoxFit _objectFit(String? value) => switch (value?.toLowerCase()) {
  'cover' => BoxFit.cover,
  'fill' => BoxFit.fill,
  'none' => BoxFit.none,
  'scale-down' => BoxFit.scaleDown,
  _ => BoxFit.contain,
};

/// A `flutter_html` extension which renders ordinary card `<video>` elements.
final class ReviewerVideoHtmlExtension extends HtmlExtension {
  const ReviewerVideoHtmlExtension({
    required this.readMedia,
    required this.registry,
  });

  final ReviewerVideoMediaReader readMedia;
  final ReviewerVideoPlaybackRegistry registry;

  @override
  Set<String> get supportedTags => const {'video'};

  @override
  InlineSpan build(ExtensionContext context) {
    final element = context.element;
    if (element == null) return const WidgetSpan(child: SizedBox.shrink());
    final parsed = reviewerVideoElement(element, computedStyle: context.style);
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: ReviewerVideoWidget(
        key: ValueKey((
          element.outerHtml,
          context.style?.width?.value,
          context.style?.width?.unit,
          context.style?.height?.value,
          context.style?.height?.unit,
        )),
        element: parsed,
        readMedia: readMedia,
        registry: registry,
      ),
    );
  }
}

final class ReviewerVideoWidget extends StatefulWidget {
  const ReviewerVideoWidget({
    required this.element,
    required this.readMedia,
    required this.registry,
    this.audioPlayerFactory,
    super.key,
  });

  final ReviewerVideoElement element;
  final ReviewerVideoMediaReader readMedia;
  final ReviewerVideoPlaybackRegistry registry;
  final ReviewerAudioPlayer Function()? audioPlayerFactory;

  @override
  State<ReviewerVideoWidget> createState() => _ReviewerVideoWidgetState();
}

final class _ReviewerVideoWidgetState extends State<ReviewerVideoWidget> {
  VideoPlayerController? _controller;
  String? _error;
  String? _remotePoster;
  Uint8List? _localPoster;
  Uint8List? _localVideoBytes;
  String? _sourceReference;
  String? _sourceMimeType;
  bool _audioOnly = false;
  bool _audioPlaying = false;
  Completer<void>? _audioOnlyGroupUserStop;
  ReviewerAudioPlayer? _audioPlayer;
  final Object _groupPlayHandle = Object();
  Completer<bool>? _groupCompletion;
  Future<void> _groupRunFinished = Future<void>.value();
  int _groupGeneration = 0;
  bool _groupWasPlaying = false;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    Object? lastError;
    ({Uint8List bytes, ReviewerVideoSource source})? audioOnlyFallback;
    final poster = widget.element.poster;
    if (poster != null && poster.isNotEmpty) {
      try {
        if (_isRemoteVideoReference(poster)) {
          final uri = resolveReviewerRemoteUri(poster);
          if (uri != null &&
              (uri.scheme == 'http' ||
                  uri.scheme == 'https' ||
                  (kIsWeb && uri.scheme == 'blob'))) {
            _remotePoster = uri.toString();
          }
        } else {
          final bytes = await widget.readMedia(poster);
          if (bytes != null) _localPoster = Uint8List.fromList(bytes);
        }
      } on Object {
        // A poster failure must not prevent video playback.
      }
    }
    if (_disposed) return;

    final sources = widget.element.sources;
    for (final candidate in sources) {
      final source = await _resolveReviewerVideoSource(
        candidate.reference,
        widget.readMedia,
        mimeType: candidate.mimeType,
      );
      if (_disposed) return;
      if (source == null) continue;

      final controller = VideoPlayerController.networkUrl(source.uri);
      _controller = controller;
      controller.addListener(_onPlayerValueChanged);
      try {
        await controller.initialize();
        if (_disposed) {
          await _disposeCandidateController(controller);
          return;
        }
        await controller.setLooping(widget.element.loop);
        await controller.setVolume(widget.element.muted ? 0 : 1);
        if (_disposed) {
          await _disposeCandidateController(controller);
          return;
        }
        if (widget.element.playId != null &&
            (controller.value.size.width <= 0 ||
                controller.value.size.height <= 0)) {
          await _disposeCandidateController(controller);
          if (source.localBytes != null) {
            audioOnlyFallback = (bytes: source.localBytes!, source: candidate);
          }
          continue;
        }
        _localVideoBytes = source.localBytes;
        _sourceReference = candidate.reference;
        _sourceMimeType = candidate.mimeType;
        // Side playback owns registered media items so autoplay settings and
        // completion stay coordinated with the mixed AV group.
        if (widget.element.autoplay && widget.element.playId == null) {
          await controller.play();
        }
        if (_disposed) {
          await _disposeCandidateController(controller);
          return;
        }
        _registerGroupPlayer();
        if (mounted && !_disposed) setState(() {});
        return;
      } on Object catch (error) {
        lastError = error;
        await _disposeCandidateController(controller);
        if (_disposed) return;
      }
    }

    if (_disposed) return;
    final fallback = audioOnlyFallback;
    if (fallback != null) {
      _audioOnly = true;
      _localVideoBytes = fallback.bytes;
      _sourceReference = fallback.source.reference;
      _sourceMimeType = fallback.source.mimeType;
      _registerGroupPlayer();
      if (mounted && !_disposed) setState(() {});
      return;
    }
    _failGroupRegistration();
    if (!mounted) return;
    setState(
      () => _error = lastError?.toString() ?? 'No playable video source.',
    );
  }

  Future<void> _disposeCandidateController(
    VideoPlayerController controller,
  ) async {
    controller.removeListener(_onPlayerValueChanged);
    if (identical(_controller, controller)) _controller = null;
    try {
      await controller.dispose();
    } on Object {
      // A broken candidate is isolated from later <source> fallbacks.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _groupGeneration++;
    _unregisterGroupPlayer();
    _completeGroup(false);
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onPlayerValueChanged);
      unawaited(controller.dispose());
    }
    final audioPlayer = _audioPlayer;
    if (audioPlayer != null) unawaited(audioPlayer.dispose());
    super.dispose();
  }

  void _registerGroupPlayer() {
    final playId = widget.element.playId;
    if (!_disposed && playId != null) {
      widget.registry.register(playId, _groupPlayHandle, _playForMediaGroup);
    }
  }

  void _failGroupRegistration() {
    final playId = widget.element.playId;
    if (playId != null) widget.registry.fail(playId, _groupPlayHandle);
  }

  void _unregisterGroupPlayer() {
    final playId = widget.element.playId;
    if (playId != null) widget.registry.unregister(playId, _groupPlayHandle);
  }

  Future<bool> _playForMediaGroup(Future<void> cancel) async {
    final controller = _controller;
    if (_disposed || controller == null || !controller.value.isInitialized) {
      if (!_disposed && _audioOnly) {
        final audioPlayer = _audioPlayer ??= _createAudioPlayer();
        final userStop = Completer<void>();
        _audioOnlyGroupUserStop = userStop;
        final ended = await reviewerPlayAudioOnlyMedia(
          play: _playAudioOnly,
          stop: audioPlayer.stop,
          cancel: cancel,
          userStop: userStop.future,
        );
        if (identical(_audioOnlyGroupUserStop, userStop)) {
          _audioOnlyGroupUserStop = null;
        }
        return ended && !_disposed;
      }
      return false;
    }
    final previousRun = _groupRunFinished;
    final runFinished = Completer<void>();
    _groupRunFinished = runFinished.future;
    final generation = ++_groupGeneration;
    var cancelled = false;
    unawaited(cancel.then((_) => cancelled = true));
    Completer<bool>? completion;
    try {
      final canStart = await Future.any([
        cancel.then((_) => false),
        previousRun.then((_) => true),
      ]);
      if (!canStart ||
          cancelled ||
          _disposed ||
          generation != _groupGeneration) {
        return false;
      }
      final groupCompletion = Completer<bool>();
      completion = groupCompletion;
      _groupCompletion = groupCompletion;
      _groupWasPlaying = false;
      await controller.seekTo(Duration.zero);
      if (cancelled || _disposed || generation != _groupGeneration) {
        return false;
      }
      await controller.play();
      if (cancelled || _disposed || generation != _groupGeneration) {
        if (!_disposed &&
            generation == _groupGeneration &&
            identical(_groupCompletion, groupCompletion)) {
          await controller.pause();
          if (identical(_groupCompletion, groupCompletion) &&
              !groupCompletion.isCompleted) {
            groupCompletion.complete(false);
          }
        }
        return false;
      }
      final ended = await Future.any([
        groupCompletion.future,
        cancel.then((_) => false),
      ]);
      if (!ended &&
          !groupCompletion.isCompleted &&
          !_disposed &&
          generation == _groupGeneration &&
          identical(_groupCompletion, groupCompletion)) {
        await controller.pause();
        if (generation == _groupGeneration &&
            identical(_groupCompletion, groupCompletion) &&
            !groupCompletion.isCompleted) {
          groupCompletion.complete(false);
        }
      }
      return ended &&
          !_disposed &&
          generation == _groupGeneration &&
          identical(_groupCompletion, groupCompletion);
    } on Object {
      if (completion != null && !completion.isCompleted) {
        completion.complete(false);
      }
      return false;
    } finally {
      if (completion != null && identical(_groupCompletion, completion)) {
        _groupCompletion = null;
      }
      if (!runFinished.isCompleted) runFinished.complete();
    }
  }

  void _onPlayerValueChanged() {
    final value = _controller?.value;
    if (value == null) return;
    if (value.hasError) {
      _completeGroup(false);
    } else if (value.isCompleted) {
      _completeGroup(true);
    } else if (value.isPlaying) {
      _groupWasPlaying = true;
    } else if (_groupWasPlaying) {
      _completeGroup(false);
    }
  }

  void _completeGroup(bool ended) {
    final completion = _groupCompletion;
    if (completion != null && !completion.isCompleted) {
      completion.complete(ended);
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final controller = _controller;
      final width =
          widget.element.width ??
          _resolvePercentage(widget.element.widthPercent, constraints.maxWidth);
      final height =
          widget.element.height ??
          _resolvePercentage(
            widget.element.heightPercent,
            constraints.maxHeight,
          );
      final aspectRatio = width != null && height != null && height > 0
          ? width / height
          : (controller?.value.aspectRatio ?? 16 / 9);
      final player = _audioOnly
          ? _audioOnlyControls(context)
          : _error != null ||
                controller == null ||
                !controller.value.isInitialized
          ? _failedOrLoading(context)
          : AspectRatio(
              aspectRatio: aspectRatio,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Positioned.fill(child: _videoSurface(controller)),
                  if (_showPoster(controller))
                    Positioned.fill(child: _poster()),
                  if (widget.element.controls) _controls(controller),
                ],
              ),
            );
      return SizedBox(
        width: width,
        height: height,
        child: width == null && height == null
            ? AspectRatio(aspectRatio: aspectRatio, child: player)
            : player,
      );
    },
  );

  double? _resolvePercentage(double? percentage, double available) =>
      percentage != null && available.isFinite ? percentage * available : null;

  Widget _audioOnlyControls(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: IconButton(
          tooltip: _audioPlaying
              ? strings.reviewerAudioStop
              : strings.reviewerAudioPlay,
          color: Colors.white,
          onPressed: () {
            if (_audioPlaying) {
              final userStop = _audioOnlyGroupUserStop;
              if (userStop != null && !userStop.isCompleted) {
                userStop.complete();
              } else {
                unawaited(_audioPlayer?.stop());
              }
            } else {
              unawaited(_playAudioOnly());
            }
          },
          icon: Icon(_audioPlaying ? Icons.stop : Icons.play_arrow),
        ),
      ),
    );
  }

  Future<void> _playAudioOnly() async {
    final bytes = _localVideoBytes;
    if (bytes == null || _disposed) return;
    final player = _audioPlayer ??= _createAudioPlayer();
    if (mounted) setState(() => _audioPlaying = true);
    try {
      await player.play(
        bytes,
        _sourceMimeType ?? reviewerAudioMimeType(_sourceReference ?? ''),
      );
    } on Object {
      // A container-probe fallback failure is local to this card media item.
    } finally {
      if (mounted && !_disposed) setState(() => _audioPlaying = false);
    }
  }

  ReviewerAudioPlayer _createAudioPlayer() =>
      widget.audioPlayerFactory?.call() ?? AudioplayersReviewerAudioPlayer();

  Widget _videoSurface(VideoPlayerController controller) {
    if (widget.element.objectFit == BoxFit.contain) {
      return VideoPlayer(controller);
    }
    final size = controller.value.size;
    return ClipRect(
      child: FittedBox(
        fit: widget.element.objectFit,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: VideoPlayer(controller),
        ),
      ),
    );
  }

  bool _showPoster(VideoPlayerController controller) =>
      !controller.value.isPlaying &&
      controller.value.position == Duration.zero &&
      (_remotePoster != null || _localPoster != null);

  Widget _poster() {
    final local = _localPoster;
    if (local != null) {
      return Image.memory(local, fit: widget.element.objectFit);
    }
    return Image.network(
      _remotePoster!,
      fit: widget.element.objectFit,
      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
    );
  }

  Widget _failedOrLoading(BuildContext context) {
    if (_error == null) return const SizedBox.shrink();
    return Semantics(
      label: AppLocalizations.of(context)!.reviewerVideoUnavailable,
      child: Container(
        color: Colors.black,
        alignment: Alignment.center,
        child: const Icon(Icons.error_outline, color: Colors.white),
      ),
    );
  }

  Widget _controls(VideoPlayerController controller) =>
      ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          final strings = AppLocalizations.of(context)!;
          return ColoredBox(
            color: const Color(0x99000000),
            child: Row(
              children: [
                IconButton(
                  tooltip: value.isPlaying
                      ? strings.reviewerVideoPause
                      : strings.reviewerVideoPlay,
                  color: Colors.white,
                  onPressed: () =>
                      value.isPlaying ? controller.pause() : controller.play(),
                  icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
                ),
                Expanded(
                  child: VideoProgressIndicator(
                    controller,
                    allowScrubbing: true,
                    colors: const VideoProgressColors(
                      playedColor: Colors.white,
                      bufferedColor: Color(0x99FFFFFF),
                      backgroundColor: Color(0x55FFFFFF),
                    ),
                  ),
                ),
                if (!widget.element.muted)
                  IconButton(
                    tooltip: value.volume == 0
                        ? strings.reviewerVideoUnmute
                        : strings.reviewerVideoMute,
                    color: Colors.white,
                    onPressed: () =>
                        controller.setVolume(value.volume == 0 ? 1 : 0),
                    icon: Icon(
                      value.volume == 0 ? Icons.volume_off : Icons.volume_up,
                    ),
                  ),
              ],
            ),
          );
        },
      );
}
