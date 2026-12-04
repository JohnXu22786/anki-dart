/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart' show ReviewRating, ReviewSessionPhase;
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

final class _ReviewerScreenState extends State<ReviewerScreen> {
  @override
  void initState() {
    super.initState();
    widget.controller.start();
  }

  void _close() {
    final onClose = widget.onClose;
    if (onClose != null) {
      onClose();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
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
        return Scaffold(
          appBar: AppBar(
            title: Text(strings.reviewerTitle),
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
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Html(data: content),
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
