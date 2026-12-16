/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import 'reviewer_controls.dart';

import 'dart:convert';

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
        staticCardHtml,
        removeHiddenMediaNodes,
        prepareReviewerCardAudio;
import 'previewer_javascript.dart'
    show
        PreviewerScriptCommand,
        PreviewerScriptDocumentId,
        PreviewerScriptView,
        buildPreviewerScriptDocument,
        previewerScriptCallbackIsCurrent,
        previewerHtmlHasScripts,
        previewerScriptAudioIndexForUrl,
        previewerScriptCommandForUrl;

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
  Map<String, String> _controls = {};
  int _revision = 0;
  CardBrowserPreviewCard? _activeCard;
  Future<void> _readControls() async {
    final revision = ++_revision;
    try {
      final raw = await SharedPreferencesAsync().getStringList(controlsKey);
      if (mounted && revision == _revision) {
        setState(() => _controls = readControls(raw));
      }
    } catch (_) {
      // Keep the built-in navigation when platform preferences are unavailable.
    }
  }

  VoidCallback? _control(String input) => _action(_controls['preview.$input']);
  VoidCallback? _action(String? name) {
    final card = _activeCard;
    final nav = _navigation;
    if (card == null || nav == null || _navigationPending || _editPending) {
      return null;
    }
    final ready =
        widget.actions != null &&
        !_actionLoading &&
        !_actionStateFailed &&
        _actionCardId == card.id;
    return switch (name) {
      'previous' when nav.isBackButtonEnabled => _previous,
      'next' when nav.isNextButtonEnabled => _next,
      'flip' when !nav.backSideOnly => () => _navigate(() {
        nav.showingAnswer = !nav.showingAnswer;
      }),
      'backSideOnly' => () => _toggleBackSideOnly(!nav.backSideOnly),
      'mark' when ready => () => _toggleMark(card),
      'edit' when widget.onEditCard != null && !_actionLoading =>
        () => _editCard(card),
      'flag' when ready => () async {
        final s = AppLocalizations.of(context)!;
        final flag = await showDialog<PreviewerFlag>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(s.browserPreviewFlag),
            children: [
              for (final value in PreviewerFlag.values)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(context, value),
                  child: Text(_flagLabel(s, value)),
                ),
            ],
          ),
        );
        if (mounted &&
            flag != null &&
            _activeCard == card &&
            _action('flag') != null) {
          await _setFlag(card, flag);
        }
      },
      'replay' => _replayFirst,
      _ => null,
    };
  }

  Future<void> _replayFirst() async {
    final key = _visibleAudioKey;
    if (key == null || _navigationPending) return;
    try {
      final prepared = await _audioContent[key];
      if (!mounted || key != _visibleAudioKey) return;
      if (prepared == null || prepared.content.tracks.isEmpty) {
        _showActionFailure();
        return;
      }
      await _playAudioLink('playsound:q:0', prepared.content, key);
    } catch (_) {
      if (mounted) _showActionFailure();
    }
  }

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
  int _scriptEpoch = 0;
  PreviewerScriptDocumentId? _currentScriptDocument;

  @override
  void initState() {
    super.initState();
    controlsRevision.addListener(_readControls);
    unawaited(_readControls());
    _load = widget.controller();
    _audioPlayer =
        widget.audioPlayerFactory?.call() ?? AudioplayersReviewerAudioPlayer();
  }

  @override
  void dispose() {
    controlsRevision.removeListener(_readControls);
    _currentScriptDocument = null;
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

  Future<String>? _mathJaxScriptBase64;

  Future<String> _loadMathJaxScript() => _mathJaxScriptBase64 ??= rootBundle
      .load('assets/mathjax/tex-svg-full.js')
      .then((data) => base64Encode(data.buffer.asUint8List()));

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
      _scriptEpoch++;
      _currentScriptDocument = null;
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
        _scriptEpoch++;
        _currentScriptDocument = null;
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

      return prepareReviewerCardAudio(
        html,
        preserveEmbeddedMedia: true,
        cardIdentity: card.id.toString(),
        side: side,
        readMedia: readMedia,
      ).then((content) async {
        final renderHtml = content.html;
        final mediaHtml = previewerHtmlHasScripts(renderHtml)
            ? await inlinePreviewerLocalMedia(renderHtml, readMedia)
            : renderHtml;
        final mathJaxScriptBase64 =
            RegExp(r'<anki-mathjax\b', caseSensitive: false).hasMatch(mediaHtml)
            ? await _loadMathJaxScript()
            : null;
        return _PreparedPreviewAudio(
          content: ReviewerCardAudioContent(
            html: mediaHtml,
            tracks: content.tracks,
            mediaItems: content.mediaItems,
          ),
          unsupportedMedia: (viewport) {
            final beforeAudio = html_parser.parseFragment(html);
            removeHiddenMediaNodes(beforeAudio, viewport: viewport);
            final unsupportedSpeech =
                beforeAudio.querySelector('tts,[data-anki-tts-unavailable]') !=
                    null ||
                RegExp(
                  r'\[anki:tts\b',
                  caseSensitive: false,
                ).hasMatch(beforeAudio.text ?? '');
            final visible = html_parser.parseFragment(mediaHtml);
            removeHiddenMediaNodes(visible, viewport: viewport);
            final unsupportedInHtml =
                (!previewerHtmlHasScripts(renderHtml) &&
                    visible.querySelector('audio,video') != null) ||
                visible
                    .querySelectorAll(
                      'img[src],video[src],audio[src],source[src]',
                    )
                    .any((image) {
                      final src = image.attributes['src']!.trim();
                      return src.isNotEmpty &&
                          !const {
                            'https',
                            'http',
                            'data',
                          }.contains(Uri.tryParse(src)?.scheme);
                    });
            return RegExp(
                  r'\[sound:[^\]]+\]',
                  caseSensitive: false,
                ).hasMatch(visible.text ?? '') ||
                unsupportedInHtml ||
                unsupportedSpeech;
          },
          mediaReadFailed: readFailed,
          audioKey: key,
          mathJaxScriptBase64: mathJaxScriptBase64,
        );
      });
    });
  }

  void _retryAudioPreparation(String audioKey) {
    if (_visibleAudioKey != audioKey) return;
    _audioContent.remove(audioKey);
    setState(() {
      _scriptEpoch++;
      _currentScriptDocument = null;
    });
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

  void _onScriptUrl(
    String url,
    PreviewerScriptDocumentId documentId,
    ReviewerCardAudioContent content,
    String audioKey,
  ) {
    if (!mounted ||
        !previewerScriptCallbackIsCurrent(documentId, _currentScriptDocument) ||
        _navigationPending ||
        _editPending) {
      return;
    }
    final command = previewerScriptCommandForUrl(url);
    switch (command) {
      case PreviewerScriptCommand.showAnswer:
        if (_navigation?.showingAnswer != true) unawaited(_next());
      case PreviewerScriptCommand.playAudio:
        if (previewerScriptAudioIndexForUrl(url) != null) {
          unawaited(_playAudioLink(url, content, audioKey));
        }
      case null:
        break;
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
        _scriptEpoch++;
        _currentScriptDocument = null;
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
          onKeyEvent: (_, event) {
            final keyboard = HardwareKeyboard.instance;
            if (event is! KeyDownEvent ||
                keyboard.isShiftPressed ||
                keyboard.isMetaPressed ||
                keyboard.isAltPressed ||
                keyboard.isControlPressed ||
                FocusManager.instance.primaryFocus?.context
                        ?.findAncestorWidgetOfExactType<EditableText>() !=
                    null) {
              return KeyEventResult.ignored;
            }
            final action = _control(event.logicalKey.keyLabel.toUpperCase());
            if (action == null) return KeyEventResult.ignored;
            action();
            return KeyEventResult.handled;
          },
          child: Scaffold(
            appBar: AppBar(
              title: Text(strings.browserPreviewTitle),
              actions: [
                if (previewLabels(strings).keys
                    .any((k) => _controls['previewPin.$k'] == 'true'))
                  PopupMenuButton<String>(
                    tooltip: strings.controlsToolbar,
                    icon: const Icon(Icons.bolt),
                    itemBuilder: (_) => [
                      for (final e in previewLabels(strings).entries)
                        if (_controls['previewPin.${e.key}'] == 'true')
                          PopupMenuItem(
                            value: e.key,
                            enabled: _action(e.key) != null,
                            child: Text(e.value),
                          ),
                    ],
                    onSelected: (name) => _action(name)?.call(),
                  ),
              ],
            ),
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
                _activeCard = card;
                _loadActionState(card);
                final html = navigation.showingAnswer
                    ? card.answerHtml
                    : card.questionHtml;
                final side = navigation.showingAnswer
                    ? ReviewerAudioSide.answer
                    : ReviewerAudioSide.question;
                final audioKey = _audioKey(card, side, html);
                _visibleAudioKey = audioKey;
                final scriptDocumentId = PreviewerScriptDocumentId(
                  cardId: card.id.toString(),
                  side: side.name,
                  epoch: _scriptEpoch,
                );
                _currentScriptDocument = scriptDocumentId;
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
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onDoubleTap: _control('double'),
                        onHorizontalDragEnd:
                            _control('left') == null &&
                                _control('right') == null
                            ? null
                            : (details) {
                                final speed = details.primaryVelocity ?? 0;
                                if (speed.abs() > 100) {
                                  _control(speed < 0 ? 'left' : 'right')
                                      ?.call();
                                }
                              },
                        child: FutureBuilder<_PreparedPreviewAudio>(
                          future: _prepareAudio(card, side, html),
                          builder: (context, audioSnapshot) {
                            final candidate = audioSnapshot.data;
                            final prepared = candidate?.audioKey == audioKey
                                ? candidate
                                : null;
                            final audio = prepared?.content;
                            if (previewerHtmlHasScripts(audio?.html ?? html)) {
                              if (audio == null) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }
                              return Column(
                                children: [
                                  Expanded(
                                    child: PreviewerScriptView(
                                      key: ValueKey(scriptDocumentId),
                                      documentToken:
                                          '${scriptDocumentId.cardId}-${scriptDocumentId.side}-${scriptDocumentId.epoch}',
                                      document: buildPreviewerScriptDocument(
                                        cardHtml: audio.html,
                                        documentToken:
                                            '${scriptDocumentId.cardId}-${scriptDocumentId.side}-${scriptDocumentId.epoch}',
                                        mathJaxScriptBase64:
                                            candidate?.mathJaxScriptBase64,
                                      ),
                                      onCommand: (url) => _onScriptUrl(
                                        url,
                                        scriptDocumentId,
                                        audio,
                                        audioKey,
                                      ),
                                    ),
                                  ),
                                  if (prepared?.unsupportedMedia(
                                        MediaQuery.sizeOf(context),
                                      ) ??
                                      false)
                                    Text(strings.previewMediaUnavailable),
                                  if (prepared?.mediaReadFailed ?? false)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              strings
                                                  .browserPreviewActionFailed,
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                _retryAudioPreparation(
                                                  audioKey,
                                                ),
                                            child: Text(
                                              strings.browserPreviewRetry,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              );
                            }
                            return SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Html(
                                    data: staticCardHtml(
                                      audio?.html ?? html,
                                      viewport: MediaQuery.sizeOf(context),
                                    ),
                                    onLinkTap: (url, _, _) {
                                      if (url?.startsWith('playsound:') ??
                                          false) {
                                        if (audio != null) {
                                          unawaited(
                                            _playAudioLink(
                                              url!,
                                              audio,
                                              audioKey,
                                            ),
                                          );
                                        }
                                      }
                                    },
                                  ),
                                  if (prepared?.unsupportedMedia(
                                        MediaQuery.sizeOf(context),
                                      ) ??
                                      false)
                                    Text(strings.previewMediaUnavailable),
                                  if (prepared?.mediaReadFailed ?? false)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              strings
                                                  .browserPreviewActionFailed,
                                            ),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                _retryAudioPreparation(
                                                  audioKey,
                                                ),
                                            child: Text(
                                              strings.browserPreviewRetry,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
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
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          runAlignment: WrapAlignment.center,
                          runSpacing: 8,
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

Future<String> inlinePreviewerLocalMedia(
  String sourceHtml,
  Future<Stream<List<int>>?> Function(String filename) readMedia,
) async {
  final fragment = html_parser.parseFragment(sourceHtml);
  final inlinedStylesheets = <String, String>{};
  for (final link in fragment.querySelectorAll('link[href]')) {
    final rel = link.attributes['rel']?.toLowerCase().split(RegExp(r'\s+'));
    if (rel == null || !rel.contains('stylesheet')) continue;
    final reference = link.attributes['href'];
    if (reference == null || reference.isEmpty) continue;
    final uri = Uri.tryParse(reference);
    if (uri?.hasScheme == true || reference.startsWith('//')) continue;
    final path = _decodePreviewerPath(uri?.path ?? reference);
    final css = await _readPreviewerMedia(path, readMedia);
    if (css == null) continue;
    final inlineCss = await _inlinePreviewerCss(
      utf8.decode(css, allowMalformed: true),
      path,
      readMedia,
      inlinedStylesheets,
    );
    link.replaceWith(html_dom.Element.tag('style')..text = inlineCss);
  }
  for (final style in fragment.querySelectorAll('style')) {
    style.text = await _inlinePreviewerCss(
      style.text,
      '',
      readMedia,
      inlinedStylesheets,
    );
  }
  for (final node in fragment.querySelectorAll('[style]')) {
    node.attributes['style'] = await _inlinePreviewerCss(
      node.attributes['style']!,
      '',
      readMedia,
      inlinedStylesheets,
    );
  }
  for (final node in fragment.querySelectorAll(
    'img, audio, video, source, script[src]',
  )) {
    final isScript = node.localName == 'script';
    for (final attribute in ['src', if (node.localName == 'video') 'poster']) {
      final reference = node.attributes[attribute];
      if (reference == null || reference.isEmpty) continue;
      final uri = Uri.tryParse(reference);
      if (uri?.hasScheme == true || reference.startsWith('//')) continue;
      final path = _decodePreviewerPath(uri?.path ?? reference);
      final bytes = await _readPreviewerMedia(path, readMedia);
      if (bytes == null || bytes.isEmpty) continue;
      node.attributes[attribute] = isScript
          ? 'data:application/javascript;base64,${base64Encode(bytes)}'
          : 'data:${_previewMediaMimeType(path)};base64,${base64Encode(bytes)}';
    }
  }
  for (final node in fragment.querySelectorAll('img[srcset], source[srcset]')) {
    final candidates = _parsePreviewerSrcset(node.attributes['srcset']!);
    for (var index = 0; index < candidates.length; index++) {
      final candidate = candidates[index];
      final uri = Uri.tryParse(candidate.url);
      if (uri?.hasScheme == true || candidate.url.startsWith('//')) continue;
      final path = _decodePreviewerPath(uri?.path ?? candidate.url);
      final bytes = await _readPreviewerMedia(path, readMedia);
      if (bytes == null || bytes.isEmpty) continue;
      candidates[index] = candidate.copyWith(
        url:
            'data:${_previewMediaMimeType(path)};base64,${base64Encode(bytes)}',
      );
    }
    node.attributes['srcset'] = candidates
        .map(
          (candidate) => candidate.descriptor.isEmpty
              ? candidate.url
              : '${candidate.url} ${candidate.descriptor}',
        )
        .join(', ');
  }
  return fragment.outerHtml;
}

final class _PreviewerSrcsetCandidate {
  const _PreviewerSrcsetCandidate({
    required this.url,
    required this.descriptor,
  });

  final String url;
  final String descriptor;

  _PreviewerSrcsetCandidate copyWith({String? url}) =>
      _PreviewerSrcsetCandidate(url: url ?? this.url, descriptor: descriptor);
}

List<_PreviewerSrcsetCandidate> _parsePreviewerSrcset(String value) {
  final candidates = <_PreviewerSrcsetCandidate>[];
  var cursor = 0;
  while (cursor < value.length) {
    while (cursor < value.length &&
        (value.codeUnitAt(cursor) <= 0x20 || value[cursor] == ',')) {
      cursor++;
    }
    if (cursor >= value.length) break;

    final urlStart = cursor;
    while (cursor < value.length && value.codeUnitAt(cursor) > 0x20) {
      cursor++;
    }
    var url = value.substring(urlStart, cursor);
    final hadTrailingComma = url.endsWith(',');
    if (hadTrailingComma) {
      url = url.replaceFirst(RegExp(r',+$'), '');
    }
    if (url.isEmpty) continue;

    var descriptor = '';
    if (!hadTrailingComma) {
      while (cursor < value.length &&
          (value.codeUnitAt(cursor) <= 0x20 || value[cursor] == ',')) {
        if (value[cursor] == ',') break;
        cursor++;
      }
      if (cursor < value.length && value[cursor] != ',') {
        final descriptorStart = cursor;
        while (cursor < value.length && value[cursor] != ',') {
          cursor++;
        }
        descriptor = value.substring(descriptorStart, cursor).trim();
      }
    }
    candidates.add(_PreviewerSrcsetCandidate(url: url, descriptor: descriptor));
    if (cursor < value.length && value[cursor] == ',') cursor++;
  }
  return candidates;
}

Future<List<int>?> _readPreviewerMedia(
  String filename,
  Future<Stream<List<int>>?> Function(String filename) readMedia,
) async {
  try {
    final stream = await readMedia(filename);
    if (stream == null) return null;
    return await stream.expand((chunk) => chunk).toList();
  } on Object {
    // Keep an unresolved local reference when its collection media is missing.
    return null;
  }
}

Future<String> _inlinePreviewerCss(
  String css,
  String cssPath,
  Future<Stream<List<int>>?> Function(String filename) readMedia,
  Map<String, String> stylesheetCache,
) async {
  final pattern = RegExp(
    r'''url\(\s*(['"]?)(.*?)\1\s*\)|@import\s+(['"])(.*?)\3([^;]*;?)''',
    caseSensitive: false,
  );
  final output = StringBuffer();
  var cursor = 0;
  for (final match in pattern.allMatches(css)) {
    output.write(css.substring(cursor, match.start));
    final reference = match.group(2) ?? match.group(4) ?? '';
    final uri = Uri.tryParse(reference);
    if (reference.isEmpty ||
        uri?.hasScheme == true ||
        reference.startsWith('//') ||
        reference.startsWith('#')) {
      output.write(match.group(0));
      cursor = match.end;
      continue;
    }
    Uri resolved;
    try {
      resolved = Uri(
        scheme: 'https',
        host: 'anki.local',
        path: '/$cssPath',
      ).resolve(reference);
    } on FormatException {
      output.write(match.group(0));
      cursor = match.end;
      continue;
    }
    final filename = _decodePreviewerPath(resolved.path.replaceFirst('/', ''));
    if (filename.toLowerCase().endsWith('.css')) {
      final cached = stylesheetCache[filename];
      if (cached != null) {
        output.write(
          match.group(4) != null
              ? _previewerCssImport(cached, match.group(5))
              : 'url("$cached")',
        );
      } else {
        stylesheetCache[filename] = '';
        final bytes = await _readPreviewerMedia(filename, readMedia);
        if (bytes == null || bytes.isEmpty) {
          output.write(match.group(0));
        } else {
          final nested = await _inlinePreviewerCss(
            utf8.decode(bytes, allowMalformed: true),
            filename,
            readMedia,
            stylesheetCache,
          );
          final dataUrl =
              'data:text/css;base64,${base64Encode(utf8.encode(nested))}';
          stylesheetCache[filename] = dataUrl;
          output.write(
            match.group(4) != null
                ? _previewerCssImport(dataUrl, match.group(5))
                : 'url("$dataUrl")',
          );
        }
      }
    } else {
      final bytes = await _readPreviewerMedia(filename, readMedia);
      if (bytes == null || bytes.isEmpty) {
        output.write(match.group(0));
      } else {
        final dataUrl =
            'data:${_previewMediaMimeType(filename)};base64,${base64Encode(bytes)}';
        output.write('url("$dataUrl")');
      }
    }
    cursor = match.end;
  }
  output.write(css.substring(cursor));
  return output.toString();
}

String _previewerCssImport(String url, String? mediaCondition) {
  final suffix = mediaCondition ?? '';
  return '@import url("$url")${suffix.trim().isEmpty ? ';' : suffix}';
}

String _decodePreviewerPath(String path) {
  try {
    return Uri.decodeComponent(path);
  } on FormatException {
    return path;
  }
}

String _previewMediaMimeType(String filename) {
  final extension = filename.split('.').last.toLowerCase();
  return switch (extension) {
    'avif' => 'image/avif',
    'bmp' => 'image/bmp',
    'gif' => 'image/gif',
    'jpeg' || 'jpg' => 'image/jpeg',
    'png' => 'image/png',
    'svg' => 'image/svg+xml',
    'webp' => 'image/webp',
    'm4v' => 'video/mp4',
    'mov' => 'video/quicktime',
    'mp4' => 'video/mp4',
    'ogv' => 'video/ogg',
    'webm' => 'video/webm',
    'mp3' => 'audio/mpeg',
    'ogg' || 'oga' => 'audio/ogg',
    'wav' => 'audio/wav',
    _ => 'application/octet-stream',
  };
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
    required this.unsupportedMedia,
    required this.mediaReadFailed,
    required this.audioKey,
    required this.mathJaxScriptBase64,
  });

  final ReviewerCardAudioContent content;
  final bool Function(Size) unsupportedMedia;
  final bool mediaReadFailed;
  final String audioKey;
  final String? mathJaxScriptBase64;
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
