/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:html/dom.dart' as html_dom;
import 'package:html/parser.dart' as html_parser;
import 'package:anki_dart/anki_dart.dart'
    show PreviewerFlag, PreviewerNavigationModel;

import 'card_browser_preview.dart';
import 'l10n/app_localizations.dart';
import 'reviewer_card_audio.dart'
    show
        AudioplayersReviewerAudioPlayer,
        ReviewerAudioPlayer,
        ReviewerAudioSide,
        ReviewerCardAudioContent,
        prepareReviewerCardAudio;
import 'reviewer_video.dart' show reviewerIsVideoReference;

/// Cross-platform Card Browser card preview with source-compatible navigation.
final class CardBrowserPreviewScreen extends StatefulWidget {
  const CardBrowserPreviewScreen({
    required this.controller,
    this.actions,
    this.onEditCard,
    this.audioPlayerFactory,
    super.key,
  });

  final Future<CardBrowserPreviewSession> Function() controller;
  final CardBrowserPreviewActions? actions;
  final Future<void> Function(BigInt cardId)? onEditCard;
  final ReviewerAudioPlayer Function()? audioPlayerFactory;

  @override
  State<CardBrowserPreviewScreen> createState() =>
      _CardBrowserPreviewScreenState();
}

final class _CardBrowserPreviewScreenState
    extends State<CardBrowserPreviewScreen> {
  late Future<CardBrowserPreviewSession> _load;
  PreviewerNavigationModel? _navigation;
  BigInt? _actionCardId;
  BigInt? _pendingActionCardId;
  bool _actionLoading = false;
  bool _actionStateFailed = false;
  bool _editPending = false;
  bool _isMarked = false;
  PreviewerFlag _flag = PreviewerFlag.none;
  BigInt? _pendingNavigationCardId;
  bool _pendingBackSideOnly = false;
  bool _pendingShowingAnswer = false;
  late final ReviewerAudioPlayer _audioPlayer;
  final Map<String, Future<_PreparedPreviewAudio>> _audioContent = {};
  int _audioEpoch = 0;
  String? _visibleAudioKey;
  bool _navigationPending = false;
  bool _navigationAttemptPending = false;
  VoidCallback? _stopFailureRetry;

  @override
  void initState() {
    super.initState();
    _load = widget.controller();
    _audioPlayer =
        widget.audioPlayerFactory?.call() ?? AudioplayersReviewerAudioPlayer();
  }

  @override
  void dispose() {
    unawaited(_disposeAudio());
    super.dispose();
  }

  Future<void> _disposeAudio() async {
    _audioEpoch++;
    try {
      await _audioPlayer.stop();
    } on Object {
      // Disposal must still release the player after a stop failure.
    }
    try {
      await _audioPlayer.dispose();
    } on Object {
      // The route has already closed; ignore platform cleanup failures.
    }
  }

  Future<bool> _stopPlayback() async {
    _audioEpoch++;
    _visibleAudioKey = null;
    try {
      await _audioPlayer.stop();
      return true;
    } on Object {
      return false;
    }
  }

  void _showStopFailure(VoidCallback retry) {
    if (!mounted) return;
    final strings = AppLocalizations.of(context)!;
    setState(() => _stopFailureRetry = retry);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(strings.browserPreviewActionFailed),
          action: SnackBarAction(
            label: strings.browserPreviewRetry,
            onPressed: _retryAfterStopFailure,
          ),
        ),
      );
  }

  void _retryAfterStopFailure() {
    final retry = _stopFailureRetry;
    if (retry != null) retry();
  }

  Future<void> _retry() => _retryAfterStop();

  Future<void> _retryAfterStop() async {
    if (!await _stopPlayback()) {
      _showStopFailure(() => unawaited(_retryAfterStop()));
      return;
    }
    if (!mounted) return;
    _audioContent.clear();
    setState(() {
      _stopFailureRetry = null;
      _navigation = null;
      _load = widget.controller();
    });
  }

  Future<void> _navigate(VoidCallback transition) async {
    if (_navigationPending) return;
    _navigationPending = true;
    await _attemptNavigationStop(transition);
  }

  Future<void> _attemptNavigationStop(VoidCallback transition) async {
    if (_navigationAttemptPending) return;
    _navigationAttemptPending = true;
    try {
      if (!await _stopPlayback()) {
        _showStopFailure(() => unawaited(_attemptNavigationStop(transition)));
        return;
      }
      if (!mounted) {
        _navigationPending = false;
        return;
      }
      _audioContent.clear();
      setState(() {
        _stopFailureRetry = null;
        transition();
      });
      _navigationPending = false;
    } finally {
      _navigationAttemptPending = false;
    }
  }

  Future<void> _next() async {
    final navigation = _navigation;
    if (_navigationPending ||
        navigation == null ||
        !navigation.isNextButtonEnabled) {
      return;
    }
    await _navigate(navigation.onNextButtonClick);
  }

  Future<void> _previous() async {
    final navigation = _navigation;
    if (_navigationPending ||
        navigation == null ||
        !navigation.isBackButtonEnabled) {
      return;
    }
    await _navigate(navigation.onPreviousButtonClick);
  }

  Future<void> _toggleBackSideOnly(bool value) async {
    final navigation = _navigation;
    if (_navigationPending ||
        navigation == null ||
        navigation.backSideOnly == value) {
      return;
    }
    await _navigate(navigation.toggleBackSideOnly);
  }

  Future<void> _selectIndex(double position) async {
    final navigation = _navigation;
    if (_navigationPending || navigation == null) return;
    await _navigate(() => navigation.onSliderChange(position.round()));
  }

  Future<_PreparedPreviewAudio> _prepareAudio(
    CardBrowserPreviewCard card,
    ReviewerAudioSide side,
    String html,
  ) {
    final key = _audioKey(card, side, html);
    return _audioContent.putIfAbsent(key, () {
      final actions = widget.actions;
      var readFailed = false;
      Stream<List<int>> guardedMedia(Stream<List<int>> source) async* {
        var hasBytes = false;
        try {
          await for (final chunk in source) {
            if (chunk.isNotEmpty) hasBytes = true;
            yield chunk;
          }
        } on Object {
          readFailed = true;
          rethrow;
        }
        if (!hasBytes) readFailed = true;
      }

      Future<Stream<List<int>>?> readMedia(String filename) async {
        if (actions == null) return null;
        try {
          final source = await actions.readPreviewMedia(filename);
          if (source == null) {
            readFailed = true;
            return null;
          }
          return guardedMedia(source);
        } on Object {
          readFailed = true;
          return null;
        }
      }

      final preservedMarkup = <String, String>{};
      var placeholderIndex = 0;
      String preserve(String markup) {
        final placeholder = '__anki_preview_preserved_${placeholderIndex++}__';
        preservedMarkup[placeholder] = markup;
        return placeholder;
      }

      final fragment = html_parser.parseFragment(html);
      void maskNonAudioNode(html_dom.Node node) {
        if (node is html_dom.Text) {
          node.data = node.data.replaceAllMapped(
            RegExp(r'\[sound:([^\]]+)\]'),
            (match) => reviewerIsVideoReference(match.group(1)!.trim())
                ? preserve(match.group(0)!)
                : match.group(0)!,
          );
          return;
        }
        if (node is html_dom.Element &&
            (node.localName == 'img' || node.localName == 'audio')) {
          final parent = node.parentNode;
          if (parent != null) {
            final index = parent.nodes.indexOf(node);
            parent.nodes[index] = html_dom.Text(preserve(node.outerHtml));
          }
          return;
        }
        for (final child in node.nodes.toList()) {
          maskNonAudioNode(child);
        }
      }

      for (final child in fragment.nodes.toList()) {
        maskNonAudioNode(child);
      }
      return prepareReviewerCardAudio(
        fragment.outerHtml,
        cardIdentity: card.id.toString(),
        side: side,
        readMedia: readMedia,
      ).then((content) {
        var renderHtml = content.html;
        for (final entry in preservedMarkup.entries) {
          renderHtml = renderHtml.replaceAll(entry.key, entry.value);
        }
        return _PreparedPreviewAudio(
          content: ReviewerCardAudioContent(
            html: renderHtml,
            tracks: content.tracks,
            mediaItems: content.mediaItems,
          ),
          mediaReadFailed: readFailed,
          audioKey: key,
        );
      });
    });
  }

  void _retryAudioPreparation(String audioKey) {
    if (_visibleAudioKey != audioKey) return;
    _audioContent.remove(audioKey);
    setState(() {});
  }

  String _audioKey(
    CardBrowserPreviewCard card,
    ReviewerAudioSide side,
    String html,
  ) => '${card.id}:${side.name}:${html.hashCode}';

  Future<void> _playAudioLink(
    String url,
    ReviewerCardAudioContent content,
    String audioKey,
  ) async {
    final match = RegExp(r'^playsound:[qa]:(\d+)$').firstMatch(url);
    final index = int.tryParse(match?.group(1) ?? '');
    if (index == null ||
        index >= content.tracks.length ||
        audioKey != _visibleAudioKey) {
      return;
    }
    final epoch = ++_audioEpoch;
    try {
      await _audioPlayer.stop();
      if (!mounted || epoch != _audioEpoch || audioKey != _visibleAudioKey) {
        return;
      }
      final track = content.tracks[index];
      await _audioPlayer.play(track.bytes, track.mimeType);
    } on Object {
      if (mounted && epoch == _audioEpoch && audioKey == _visibleAudioKey) {
        _showAudioFailure(url, content, audioKey);
      }
    }
  }

  void _showAudioFailure(
    String url,
    ReviewerCardAudioContent content,
    String audioKey,
  ) {
    final strings = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(strings.browserPreviewActionFailed),
          action: SnackBarAction(
            label: strings.browserPreviewRetry,
            onPressed: () => unawaited(_playAudioLink(url, content, audioKey)),
          ),
        ),
      );
  }

  Future<void> _loadActionState(
    CardBrowserPreviewCard card, {
    bool force = false,
  }) async {
    final actions = widget.actions;
    if (actions == null || (_actionCardId == card.id && !force)) return;
    if (_actionLoading) {
      _pendingActionCardId = card.id;
      return;
    }
    _actionCardId = card.id;
    _actionLoading = true;
    _actionStateFailed = false;
    _isMarked = false;
    _flag = PreviewerFlag.none;
    try {
      final marked = await actions.isMarked(card.id);
      final flag = await actions.flagFor(card.id);
      if (!mounted || _actionCardId != card.id) return;
      setState(() {
        _isMarked = marked;
        _flag = flag;
      });
    } catch (_) {
      _actionStateFailed = true;
      _isMarked = false;
      _flag = PreviewerFlag.none;
      if (mounted) {
        setState(() {});
        _showActionFailure();
      }
    } finally {
      _actionLoading = false;
      if (mounted) {
        if (_pendingActionCardId != null) {
          _pendingActionCardId = null;
          _actionCardId = null;
        }
        setState(() {});
      }
    }
  }

  Future<void> _toggleMark(CardBrowserPreviewCard card) async {
    final actions = widget.actions;
    if (actions == null || _actionLoading) return;
    _actionLoading = true;
    try {
      await actions.toggleMark(card.id);
      if (mounted) setState(() => _isMarked = !_isMarked);
    } catch (_) {
      if (mounted) _showActionFailure();
    } finally {
      _actionLoading = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> _setFlag(CardBrowserPreviewCard card, PreviewerFlag flag) async {
    final actions = widget.actions;
    if (actions == null || _actionLoading) return;
    _actionLoading = true;
    try {
      await actions.setFlag(card.id, flag);
      if (mounted) setState(() => _flag = flag);
    } catch (_) {
      if (mounted) _showActionFailure();
    } finally {
      _actionLoading = false;
      if (mounted) setState(() {});
    }
  }

  void _showActionFailure() {
    final strings = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(strings.browserPreviewActionFailed)),
      );
  }

  Future<void> _editCard(CardBrowserPreviewCard card) async {
    final onEditCard = widget.onEditCard;
    if (onEditCard == null ||
        _editPending ||
        _actionLoading ||
        _navigationPending) {
      return;
    }
    _editPending = true;
    _actionLoading = true;
    setState(() {});
    try {
      if (!await _stopPlayback()) {
        _editPending = false;
        _actionLoading = false;
        _showStopFailure(() => unawaited(_editCard(card)));
        return;
      }
      if (!mounted) return;
      if (_stopFailureRetry != null) {
        setState(() => _stopFailureRetry = null);
      }
      _pendingNavigationCardId = card.id;
      _pendingBackSideOnly = _navigation?.backSideOnly ?? false;
      _pendingShowingAnswer = _navigation?.showingAnswer ?? false;
      await onEditCard(card.id);
      if (!mounted) return;
      setState(() {
        _editPending = false;
        _actionLoading = false;
        _actionCardId = null;
        _navigation = null;
        _audioContent.clear();
        _load = widget.controller();
      });
    } catch (_) {
      _editPending = false;
      _actionLoading = false;
      _pendingNavigationCardId = null;
      _pendingBackSideOnly = false;
      _pendingShowingAnswer = false;
      if (mounted) {
        final navigation = _navigation;
        if (navigation != null) {
          final side = navigation.showingAnswer
              ? ReviewerAudioSide.answer
              : ReviewerAudioSide.question;
          final html = navigation.showingAnswer
              ? card.answerHtml
              : card.questionHtml;
          _visibleAudioKey = _audioKey(card, side, html);
        }
        setState(() {});
        _showActionFailure();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Shortcuts(
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.arrowLeft): _PreviewPreviousIntent(),
        SingleActivator(LogicalKeyboardKey.arrowRight): _PreviewNextIntent(),
        SingleActivator(LogicalKeyboardKey.space): _PreviewNextIntent(),
      },
      child: Actions(
        actions: {
          _PreviewPreviousIntent: CallbackAction<_PreviewPreviousIntent>(
            onInvoke: (_) {
              unawaited(_previous());
              return null;
            },
          ),
          _PreviewNextIntent: CallbackAction<_PreviewNextIntent>(
            onInvoke: (_) {
              unawaited(_next());
              return null;
            },
          ),
        },
        child: Focus(
          autofocus: true,
          child: Scaffold(
            appBar: AppBar(title: Text(strings.browserPreviewTitle)),
            body: FutureBuilder<CardBrowserPreviewSession>(
              future: _load,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError || !snapshot.hasData) {
                  return _PreviewError(
                    message: strings.browserPreviewLoadFailed,
                    retryLabel: strings.browserPreviewRetry,
                    onRetry: _retry,
                  );
                }
                final session = snapshot.requireData;
                if (session.cards.isEmpty ||
                    session.currentIndex < 0 ||
                    session.currentIndex >= session.cards.length) {
                  return _PreviewError(
                    message: strings.browserPreviewLoadFailed,
                    retryLabel: strings.browserPreviewRetry,
                    onRetry: _retry,
                  );
                }
                _navigation ??= PreviewerNavigationModel(
                  cardsCount: session.cards.length,
                  initialIndex: _resumeNavigationIndex(session),
                );
                if (_pendingBackSideOnly) {
                  _navigation!.toggleBackSideOnly();
                }
                if (_pendingShowingAnswer &&
                    !_pendingBackSideOnly &&
                    _navigation!.isNextButtonEnabled) {
                  _navigation!.onNextButtonClick();
                }
                _pendingNavigationCardId = null;
                _pendingBackSideOnly = false;
                _pendingShowingAnswer = false;
                final navigation = _navigation!;
                final card = session.cards[navigation.currentIndex];
                _loadActionState(card);
                final html = navigation.showingAnswer
                    ? card.answerHtml
                    : card.questionHtml;
                final side = navigation.showingAnswer
                    ? ReviewerAudioSide.answer
                    : ReviewerAudioSide.question;
                final audioKey = _audioKey(card, side, html);
                _visibleAudioKey = audioKey;
                return Column(
                  children: [
                    if (widget.actions != null)
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          if (_actionStateFailed)
                            IconButton(
                              tooltip: strings.browserPreviewRetry,
                              onPressed: _actionLoading
                                  ? null
                                  : () => _loadActionState(card, force: true),
                              icon: Icon(
                                Icons.refresh,
                                semanticLabel: strings.browserPreviewRetry,
                              ),
                            ),
                          IconButton(
                            tooltip: strings.browserPreviewMark,
                            onPressed: _actionLoading || _actionStateFailed
                                ? null
                                : () => _toggleMark(card),
                            icon: Icon(
                              _isMarked
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              semanticLabel: strings.browserPreviewMark,
                            ),
                          ),
                          PopupMenuButton<PreviewerFlag>(
                            tooltip: strings.browserPreviewFlag,
                            enabled: !_actionLoading && !_actionStateFailed,
                            initialValue: _flag,
                            onSelected: (flag) => _setFlag(card, flag),
                            itemBuilder: (_) => [
                              for (final flag in PreviewerFlag.values)
                                PopupMenuItem(
                                  value: flag,
                                  child: Text(_flagLabel(strings, flag)),
                                ),
                            ],
                            icon: Icon(
                              Icons.flag_outlined,
                              semanticLabel: strings.browserPreviewFlag,
                            ),
                          ),
                          if (widget.onEditCard != null)
                            IconButton(
                              tooltip: strings.browserPreviewEdit,
                              onPressed: _actionLoading || _navigationPending
                                  ? null
                                  : () => _editCard(card),
                              icon: Icon(
                                Icons.edit_outlined,
                                semanticLabel: strings.browserPreviewEdit,
                              ),
                            ),
                        ],
                      ),
                    if (_stopFailureRetry != null)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(strings.browserPreviewActionFailed),
                            ),
                            TextButton(
                              key: const ValueKey('browser-preview-stop-retry'),
                              onPressed: _retryAfterStopFailure,
                              child: Text(strings.browserPreviewRetry),
                            ),
                          ],
                        ),
                      ),
                    if (session.cards.length > 1) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                        child: Text(
                          strings.browserPreviewProgress(
                            navigation.currentIndex + 1,
                            session.cards.length,
                          ),
                          key: const ValueKey('browser-preview-progress'),
                        ),
                      ),
                      Slider(
                        min: 1,
                        max: session.cards.length.toDouble(),
                        divisions: session.cards.length - 1,
                        value: (navigation.currentIndex + 1).toDouble(),
                        label: '${navigation.currentIndex + 1}',
                        semanticFormatterCallback: (value) =>
                            strings.browserPreviewProgress(
                              value.round(),
                              session.cards.length,
                            ),
                        onChanged: _selectIndex,
                      ),
                    ],
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: FutureBuilder<_PreparedPreviewAudio>(
                          future: _prepareAudio(card, side, html),
                          builder: (context, audioSnapshot) {
                            final candidate = audioSnapshot.data;
                            final prepared = candidate?.audioKey == audioKey
                                ? candidate
                                : null;
                            final audio = prepared?.content;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Html(
                                  data: audio?.html ?? html,
                                  onLinkTap: (url, _, _) {
                                    if (url?.startsWith('playsound:') ??
                                        false) {
                                      if (audio != null) {
                                        unawaited(
                                          _playAudioLink(url!, audio, audioKey),
                                        );
                                      }
                                    }
                                  },
                                ),
                                if (prepared?.mediaReadFailed ?? false)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            strings.browserPreviewActionFailed,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              _retryAudioPreparation(audioKey),
                                          child: Text(
                                            strings.browserPreviewRetry,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    SwitchListTile(
                      title: Text(strings.browserPreviewBackSideOnly),
                      value: navigation.backSideOnly,
                      onChanged: _toggleBackSideOnly,
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              tooltip: strings.browserPreviewPrevious,
                              onPressed: navigation.isBackButtonEnabled
                                  ? _previous
                                  : null,
                              icon: Icon(
                                Icons.chevron_left,
                                semanticLabel: strings.browserPreviewPrevious,
                              ),
                            ),
                            FilledButton.tonal(
                              onPressed: navigation.isNextButtonEnabled
                                  ? _next
                                  : null,
                              child: Text(
                                navigation.showingAnswer
                                    ? strings.browserPreviewNext
                                    : strings.browserPreviewShowAnswer,
                              ),
                            ),
                            IconButton(
                              tooltip: strings.browserPreviewNext,
                              onPressed: navigation.isNextButtonEnabled
                                  ? _next
                                  : null,
                              icon: Icon(
                                Icons.chevron_right,
                                semanticLabel: strings.browserPreviewNext,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  int _resumeNavigationIndex(CardBrowserPreviewSession session) {
    final pendingId = _pendingNavigationCardId;
    if (pendingId == null) return session.currentIndex;
    final index = session.cards.indexWhere((card) => card.id == pendingId);
    return index < 0 ? session.currentIndex : index;
  }
}

final class _PreviewError extends StatelessWidget {
  const _PreviewError({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    ),
  );
}

final class _PreparedPreviewAudio {
  const _PreparedPreviewAudio({
    required this.content,
    required this.mediaReadFailed,
    required this.audioKey,
  });

  final ReviewerCardAudioContent content;
  final bool mediaReadFailed;
  final String audioKey;
}

final class _PreviewPreviousIntent extends Intent {
  const _PreviewPreviousIntent();
}

final class _PreviewNextIntent extends Intent {
  const _PreviewNextIntent();
}

String _flagLabel(AppLocalizations strings, PreviewerFlag flag) =>
    switch (flag) {
      PreviewerFlag.none => strings.browserPreviewFlagNone,
      PreviewerFlag.red => strings.browserPreviewFlagRed,
      PreviewerFlag.orange => strings.browserPreviewFlagOrange,
      PreviewerFlag.green => strings.browserPreviewFlagGreen,
      PreviewerFlag.blue => strings.browserPreviewFlagBlue,
      PreviewerFlag.pink => strings.browserPreviewFlagPink,
      PreviewerFlag.turquoise => strings.browserPreviewFlagTurquoise,
      PreviewerFlag.purple => strings.browserPreviewFlagPurple,
    };
