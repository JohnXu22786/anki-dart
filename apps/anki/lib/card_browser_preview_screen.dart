/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:anki_dart/anki_dart.dart'
    show PreviewerFlag, PreviewerNavigationModel;

import 'card_browser_preview.dart';
import 'l10n/app_localizations.dart';

/// Cross-platform Card Browser card preview with source-compatible navigation.
final class CardBrowserPreviewScreen extends StatefulWidget {
  const CardBrowserPreviewScreen({
    required this.controller,
    this.actions,
    this.onEditCard,
    super.key,
  });

  final Future<CardBrowserPreviewSession> Function() controller;
  final CardBrowserPreviewActions? actions;
  final Future<void> Function(BigInt cardId)? onEditCard;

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
  bool _isMarked = false;
  PreviewerFlag _flag = PreviewerFlag.none;
  BigInt? _pendingNavigationCardId;
  bool _pendingBackSideOnly = false;
  bool _pendingShowingAnswer = false;

  @override
  void initState() {
    super.initState();
    _load = widget.controller();
  }

  void _retry() => setState(() {
    _navigation = null;
    _load = widget.controller();
  });

  void _next() {
    final navigation = _navigation;
    if (navigation == null || !navigation.isNextButtonEnabled) return;
    setState(() {
      navigation.onNextButtonClick();
    });
  }

  void _previous() {
    final navigation = _navigation;
    if (navigation == null || !navigation.isBackButtonEnabled) return;
    setState(() {
      navigation.onPreviousButtonClick();
    });
  }

  void _toggleBackSideOnly(bool value) {
    final navigation = _navigation;
    if (navigation == null || navigation.backSideOnly == value) return;
    setState(() {
      navigation.toggleBackSideOnly();
    });
  }

  void _selectIndex(double position) {
    final navigation = _navigation;
    if (navigation == null) return;
    setState(() => navigation.onSliderChange(position.round()));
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
    if (onEditCard == null || _actionLoading) return;
    try {
      _pendingNavigationCardId = card.id;
      _pendingBackSideOnly = _navigation?.backSideOnly ?? false;
      _pendingShowingAnswer = _navigation?.showingAnswer ?? false;
      await onEditCard(card.id);
      if (!mounted) return;
      setState(() {
        _actionCardId = null;
        _navigation = null;
        _load = widget.controller();
      });
    } catch (_) {
      _pendingNavigationCardId = null;
      _pendingBackSideOnly = false;
      _pendingShowingAnswer = false;
      if (mounted) _showActionFailure();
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
              _previous();
              return null;
            },
          ),
          _PreviewNextIntent: CallbackAction<_PreviewNextIntent>(
            onInvoke: (_) {
              _next();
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
                              onPressed: _actionLoading
                                  ? null
                                  : () => _editCard(card),
                              icon: Icon(
                                Icons.edit_outlined,
                                semanticLabel: strings.browserPreviewEdit,
                              ),
                            ),
                        ],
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
                        child: Html(data: html),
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
