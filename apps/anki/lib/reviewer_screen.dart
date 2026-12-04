/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_dart/anki_dart.dart'
    show ReviewRating, ReviewSessionPhase, reviewTimeboxRoundedMinutes;
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';

import 'l10n/app_localizations.dart';
import 'reviewer_session_controller.dart';

/// Shared cross-platform surface for a collection-backed study session.
final class ReviewerScreen extends StatefulWidget {
  const ReviewerScreen({required this.controller, this.onClose, super.key});

  final ReviewerSessionController controller;
  final VoidCallback? onClose;

  @override
  State<ReviewerScreen> createState() => _ReviewerScreenState();
}

final class _ReviewerScreenState extends State<ReviewerScreen>
    with WidgetsBindingObserver {
  Timer? _answerTimerTicker;
  bool _timeboxDialogShowing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.resumeAnswerTimer();
      widget.controller.setAutoAdvanceLifecycleActive(true);
    } else {
      widget.controller.pauseAnswerTimer();
      widget.controller.setAutoAdvanceLifecycleActive(false);
    }
  }

  void _syncAnswerTimerTicker(bool visible) {
    if (visible && _answerTimerTicker == null) {
      _answerTimerTicker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && widget.controller.hasVisibleAnswerTimer) {
          setState(() {});
        } else {
          _answerTimerTicker?.cancel();
          _answerTimerTicker = null;
        }
      });
    } else if (!visible) {
      _answerTimerTicker?.cancel();
      _answerTimerTicker = null;
    }
  }

  void _close() {
    final onClose = widget.onClose;
    if (onClose != null) {
      onClose();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  void _showTimeboxDialogIfNeeded(
    ReviewerSessionController controller,
    AppLocalizations strings,
  ) {
    final reached = controller.timeboxReached;
    if (controller.phase != ReviewSessionPhase.timeboxReached ||
        reached == null ||
        _timeboxDialogShowing) {
      return;
    }
    _timeboxDialogShowing = true;
    controller.stopAutoAdvance();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final minutes = reviewTimeboxRoundedMinutes(reached.secs);
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: AlertDialog(
            title: Text(strings.reviewerTimeboxTitle),
            content: Text(
              strings.reviewerTimeboxBody(
                reached.reps,
                minutes,
                minutes == 1
                    ? strings.reviewerTimeboxMinute
                    : strings.reviewerTimeboxMinutes,
              ),
            ),
            actions: [
              TextButton(
                onPressed: controller.isBusy
                    ? null
                    : () {
                        Navigator.of(dialogContext).pop();
                        controller.continueAfterTimebox();
                      },
                child: Text(strings.reviewerTimeboxContinue),
              ),
              TextButton(
                onPressed: controller.isBusy
                    ? null
                    : () {
                        Navigator.of(dialogContext).pop();
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted) _close();
                        });
                      },
                child: Text(strings.reviewerTimeboxFinish),
              ),
            ],
          ),
        ),
      );
      if (mounted) _timeboxDialogShowing = false;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _answerTimerTicker?.cancel();
    widget.controller.stopAutoAdvance();
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        controller.setAutoAdvanceReminderMessages(
          questionReminder: strings.reviewerQuestionReminder,
          answerReminder: strings.reviewerAnswerReminder,
        );
        controller.setAutoAdvanceFeedbackHandler((message) {
          if (!mounted) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        });
        _syncAnswerTimerTicker(controller.hasVisibleAnswerTimer);
        _showTimeboxDialogIfNeeded(controller, strings);
        return Scaffold(
          appBar: AppBar(
            title: Text(strings.reviewerTitle),
            actions: [
              IconButton(
                tooltip: strings.reviewerAutoAdvance,
                isSelected: controller.isAutoAdvanceEnabled,
                onPressed: controller.isBusy
                    ? null
                    : () async {
                        final message = await controller.toggleAutoAdvance(
                          activatedMessage:
                              strings.reviewerAutoAdvanceActivated,
                          deactivatedMessage:
                              strings.reviewerAutoAdvanceDeactivated,
                        );
                        if (!context.mounted || message.isEmpty) return;
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(SnackBar(content: Text(message)));
                      },
                icon: const Icon(Icons.timer_outlined),
                selectedIcon: const Icon(Icons.timer),
              ),
            ],
            leading: IconButton(
              tooltip: strings.back,
              onPressed: _close,
              icon: const Icon(Icons.arrow_back),
            ),
          ),
          body: SafeArea(child: _body(controller, strings)),
        );
      },
    );
  }

  Widget _body(ReviewerSessionController controller, AppLocalizations strings) {
    if (controller.error != null &&
        controller.phase != ReviewSessionPhase.question &&
        controller.phase != ReviewSessionPhase.answer) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.reviewerActionFailed, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: controller.phase == ReviewSessionPhase.loading
                    ? controller.retry
                    : controller.clearError,
                child: Text(strings.tryAgain),
              ),
            ],
          ),
        ),
      );
    }
    if (controller.phase == ReviewSessionPhase.idle ||
        controller.phase == ReviewSessionPhase.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.phase == ReviewSessionPhase.finished) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.reviewerNoCards, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: _close, child: Text(strings.backToDecks)),
            ],
          ),
        ),
      );
    }

    final content = controller.visibleContent;
    if (content == null) return const SizedBox.shrink();
    return Column(
      children: [
        if (controller.hasVisibleAnswerTimer)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Semantics(
              label: strings.reviewerAnswerTimerSemantics(
                controller.answerTimerText,
              ),
              child: Text(
                controller.answerTimerText,
                key: const ValueKey('review-answer-timer'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
        if (controller.error != null)
          MaterialBanner(
            content: Text(strings.reviewerActionFailed),
            actions: [
              TextButton(
                onPressed: controller.isBusy ? null : controller.retry,
                child: Text(strings.tryAgain),
              ),
            ],
          ),
        if (controller.audioError != null)
          MaterialBanner(
            content: Text(strings.reviewerActionFailed),
            actions: [
              TextButton(
                onPressed: controller.isPlayingAudio
                    ? null
                    : () {
                        controller.clearAudioError();
                        controller.replayAudio();
                      },
                child: Text(strings.tryAgain),
              ),
            ],
          ),
        if (controller.hasAudioOnVisibleSide)
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              tooltip: strings.reviewerReplayAudio,
              onPressed: controller.isPlayingAudio
                  ? null
                  : controller.replayAudio,
              icon: const Icon(Icons.replay),
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Html(
              data: content,
              onLinkTap: (url, _, _) {
                if (url?.startsWith('playsound:') ?? false) {
                  controller.playAudioLink(url!);
                }
              },
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: controller.phase == ReviewSessionPhase.answer
                ? _ratings(controller, strings)
                : SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: controller.isBusy
                          ? null
                          : controller.showAnswer,
                      child: Text(strings.reviewerShowAnswer),
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _ratings(
    ReviewerSessionController controller,
    AppLocalizations strings,
  ) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final rating in ReviewRating.values)
        FilledButton.tonal(
          key: ValueKey('review-rating-${rating.name}'),
          onPressed: controller.isBusy
              ? null
              : () => controller.answerCard(rating),
          child: Text(switch (rating) {
            ReviewRating.again => strings.reviewerAgain,
            ReviewRating.hard => strings.reviewerHard,
            ReviewRating.good => strings.reviewerGood,
            ReviewRating.easy => strings.reviewerEasy,
          }),
        ),
    ],
  );
}
