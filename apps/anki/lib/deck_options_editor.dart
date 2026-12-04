/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart' show AnswerAction, QuestionAction;
import 'package:anki_backend_models/anki_backend_models.dart'
    show FsrsTrainingInterrupted, FsrsTrainingProgress;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/app_localizations.dart';

final class DeckOptionsValues {
  const DeckOptionsValues({
    required this.newPerDay,
    required this.reviewsPerDay,
    required this.autoAdvance,
  });

  final int newPerDay;
  final int reviewsPerDay;
  final DeckAutoAdvanceOptions autoAdvance;
}

final class DeckAutoAdvanceOptions {
  const DeckAutoAdvanceOptions({
    required this.questionAction,
    required this.answerAction,
    required this.secondsToShowQuestion,
    required this.secondsToShowAnswer,
    required this.waitForAudio,
  });

  final QuestionAction questionAction;
  final AnswerAction answerAction;
  final double secondsToShowQuestion;
  final double secondsToShowAnswer;
  final bool waitForAudio;
}

/// Shared editor for the new-card and review-card limits in a deck preset.
final class DeckOptionsEditor extends StatefulWidget {
  const DeckOptionsEditor({
    required this.deckName,
    required this.initialNewPerDay,
    required this.initialReviewsPerDay,
    required this.initialAutoAdvance,
    required this.onSave,
    this.onSaved,
    this.onOptimize,
    this.onOptimized,
    super.key,
  });

  final String deckName;
  final int initialNewPerDay;
  final int initialReviewsPerDay;
  final DeckAutoAdvanceOptions initialAutoAdvance;
  final Future<void> Function(
    int newPerDay,
    int reviewsPerDay,
    DeckAutoAdvanceOptions autoAdvance,
  )
  onSave;
  final VoidCallback? onSaved;
  final Future<void> Function({
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  })?
  onOptimize;
  final VoidCallback? onOptimized;

  @override
  State<DeckOptionsEditor> createState() => _DeckOptionsEditorState();
}

final class _DeckOptionsEditorState extends State<DeckOptionsEditor> {
  late final TextEditingController _newLimit = TextEditingController(
    text: widget.initialNewPerDay.toString(),
  );
  late final TextEditingController _reviewLimit = TextEditingController(
    text: widget.initialReviewsPerDay.toString(),
  );
  late final TextEditingController _questionSeconds = TextEditingController(
    text: _formatSeconds(widget.initialAutoAdvance.secondsToShowQuestion),
  );
  late final TextEditingController _answerSeconds = TextEditingController(
    text: _formatSeconds(widget.initialAutoAdvance.secondsToShowAnswer),
  );
  late QuestionAction _questionAction =
      widget.initialAutoAdvance.questionAction;
  late AnswerAction _answerAction = widget.initialAutoAdvance.answerAction;
  late bool _waitForAudio = widget.initialAutoAdvance.waitForAudio;
  bool _saving = false;
  bool _optimizing = false;
  bool _cancelOptimizationRequested = false;
  FsrsTrainingProgress? _optimizationProgress;
  String? _optimizationStatus;
  String? _error;
  late int _savedNewPerDay = widget.initialNewPerDay;
  late int _savedReviewsPerDay = widget.initialReviewsPerDay;
  late DeckAutoAdvanceOptions _savedAutoAdvance = widget.initialAutoAdvance;

  static double _normalizeSeconds(double value) {
    final data = ByteData(4)..setFloat32(0, value);
    return data.getFloat32(0);
  }

  static String _formatSeconds(double value) {
    final normalized = _normalizeSeconds(value);
    for (var precision = 1; precision <= 9; precision++) {
      final candidate = value.toStringAsPrecision(precision);
      final parsed = double.tryParse(candidate);
      if (parsed != null && _normalizeSeconds(parsed) == normalized) {
        final parts = candidate.split('e');
        final mantissa = parts.first.contains('.')
            ? parts.first
                  .replaceFirst(RegExp(r'0+$'), '')
                  .replaceFirst(RegExp(r'\.$'), '')
            : parts.first;
        return parts.length == 1 ? mantissa : '${mantissa}e${parts.last}';
      }
    }
    return value.toString();
  }

  bool get _hasChanges =>
      int.tryParse(_newLimit.text) != _savedNewPerDay ||
      int.tryParse(_reviewLimit.text) != _savedReviewsPerDay;
  bool get _autoAdvanceHasChanges =>
      _questionAction != _savedAutoAdvance.questionAction ||
      _answerAction != _savedAutoAdvance.answerAction ||
      double.tryParse(_questionSeconds.text) == null ||
      _normalizeSeconds(double.tryParse(_questionSeconds.text)!) !=
          _normalizeSeconds(_savedAutoAdvance.secondsToShowQuestion) ||
      double.tryParse(_answerSeconds.text) == null ||
      _normalizeSeconds(double.tryParse(_answerSeconds.text)!) !=
          _normalizeSeconds(_savedAutoAdvance.secondsToShowAnswer) ||
      _waitForAudio != _savedAutoAdvance.waitForAudio;

  bool get _hasAnyChanges => _hasChanges || _autoAdvanceHasChanges;

  @override
  void initState() {
    super.initState();
    _newLimit.addListener(_inputChanged);
    _reviewLimit.addListener(_inputChanged);
    _questionSeconds.addListener(_inputChanged);
    _answerSeconds.addListener(_inputChanged);
  }

  void _inputChanged() => setState(() => _error = null);

  @override
  void dispose() {
    _newLimit.removeListener(_inputChanged);
    _reviewLimit.removeListener(_inputChanged);
    _questionSeconds.removeListener(_inputChanged);
    _answerSeconds.removeListener(_inputChanged);
    _newLimit.dispose();
    _reviewLimit.dispose();
    _questionSeconds.dispose();
    _answerSeconds.dispose();
    super.dispose();
  }

  Future<void> _requestClose() async {
    if (!_hasAnyChanges) {
      Navigator.of(context).pop(false);
      return;
    }
    final strings = AppLocalizations.of(context)!;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.deckOptionsDiscardTitle),
        content: Text(strings.deckOptionsDiscardMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.deckOptionsDiscard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.of(context).pop(false);
  }

  Future<void> _save() async {
    final newPerDay = int.tryParse(_newLimit.text);
    final reviewsPerDay = int.tryParse(_reviewLimit.text);
    final secondsToShowQuestion = double.tryParse(_questionSeconds.text);
    final secondsToShowAnswer = double.tryParse(_answerSeconds.text);
    if (newPerDay == null ||
        reviewsPerDay == null ||
        newPerDay < 0 ||
        newPerDay > 9999 ||
        reviewsPerDay < 0 ||
        reviewsPerDay > 9999 ||
        secondsToShowQuestion == null ||
        !secondsToShowQuestion.isFinite ||
        !_normalizeSeconds(secondsToShowQuestion).isFinite ||
        secondsToShowQuestion < 0 ||
        secondsToShowAnswer == null ||
        !secondsToShowAnswer.isFinite ||
        !_normalizeSeconds(secondsToShowAnswer).isFinite ||
        secondsToShowAnswer < 0) {
      setState(() => _error = AppLocalizations.of(context)!.deckOptionsInvalid);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final autoAdvance = DeckAutoAdvanceOptions(
        questionAction: _questionAction,
        answerAction: _answerAction,
        secondsToShowQuestion: secondsToShowQuestion,
        secondsToShowAnswer: secondsToShowAnswer,
        waitForAudio: _waitForAudio,
      );
      await widget.onSave(newPerDay, reviewsPerDay, autoAdvance);
      if (mounted) {
        setState(() {
          _savedNewPerDay = newPerDay;
          _savedReviewsPerDay = reviewsPerDay;
          _savedAutoAdvance = autoAdvance;
          _saving = false;
        });
        widget.onSaved?.call();
      }
    } on Object {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = AppLocalizations.of(context)!.deckOptionsSaveFailed;
        });
      }
    }
  }

  Future<void> _optimize() async {
    final optimize = widget.onOptimize;
    if (optimize == null || _saving || _optimizing || _hasAnyChanges) return;
    setState(() {
      _optimizing = true;
      _cancelOptimizationRequested = false;
      _optimizationProgress = null;
      _optimizationStatus = null;
      _error = null;
    });
    try {
      await optimize(
        onProgress: (progress) {
          if (!mounted) return;
          setState(() => _optimizationProgress = progress);
        },
        shouldAbort: () => _cancelOptimizationRequested,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onOptimized?.call();
    } on FsrsTrainingInterrupted {
      if (mounted) {
        setState(() {
          _optimizing = false;
          _optimizationStatus = AppLocalizations.of(context)!
              .deckOptionsFsrsOptimizationCancelled;
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          _optimizing = false;
          _error = AppLocalizations.of(context)!.deckOptionsFsrsOptimizeFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving && !_optimizing) _requestClose();
      },
      child: AlertDialog(
        title: Text('${strings.deckOptions}: ${widget.deckName}'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const ValueKey('deck-new-limit'),
                  controller: _newLimit,
                  enabled: !_saving && !_optimizing,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsNewLimit,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<QuestionAction>(
                  key: const ValueKey('deck-question-action'),
                  initialValue: _questionAction,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.deckQuestionAction,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: QuestionAction.showAnswer,
                      child: Text(strings.deckAutoAdvanceShowAnswer),
                    ),
                    DropdownMenuItem(
                      value: QuestionAction.showReminder,
                      child: Text(strings.deckAutoAdvanceShowReminder),
                    ),
                  ],
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) => setState(() {
                          _questionAction = value!;
                          _error = null;
                        }),
                ),
                DropdownButtonFormField<AnswerAction>(
                  key: const ValueKey('deck-answer-action'),
                  initialValue: _answerAction,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.deckAnswerAction,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: AnswerAction.buryCard,
                      child: Text(strings.deckAutoAdvanceBuryCard),
                    ),
                    DropdownMenuItem(
                      value: AnswerAction.answerAgain,
                      child: Text(strings.deckAutoAdvanceAnswerAgain),
                    ),
                    DropdownMenuItem(
                      value: AnswerAction.answerGood,
                      child: Text(strings.deckAutoAdvanceAnswerGood),
                    ),
                    DropdownMenuItem(
                      value: AnswerAction.answerHard,
                      child: Text(strings.deckAutoAdvanceAnswerHard),
                    ),
                    DropdownMenuItem(
                      value: AnswerAction.showReminder,
                      child: Text(strings.deckAutoAdvanceShowReminder),
                    ),
                  ],
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) => setState(() {
                          _answerAction = value!;
                          _error = null;
                        }),
                ),
                TextField(
                  key: const ValueKey('deck-question-seconds'),
                  controller: _questionSeconds,
                  enabled: !_saving && !_optimizing,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.eE+-]*')),
                  ],
                  decoration: InputDecoration(
                    labelText: strings.deckSecondsToShowQuestion,
                  ),
                ),
                TextField(
                  key: const ValueKey('deck-answer-seconds'),
                  controller: _answerSeconds,
                  enabled: !_saving && !_optimizing,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.eE+-]*')),
                  ],
                  decoration: InputDecoration(
                    labelText: strings.deckSecondsToShowAnswer,
                  ),
                ),
                SwitchListTile(
                  key: const ValueKey('deck-wait-for-audio'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckWaitForAudio),
                  value: _waitForAudio,
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) => setState(() {
                          _waitForAudio = value;
                          _error = null;
                        }),
                ),
                TextField(
                  key: const ValueKey('deck-review-limit'),
                  controller: _reviewLimit,
                  enabled: !_saving && !_optimizing,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsReviewLimit,
                  ),
                ),
                if (widget.onOptimize != null) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('deck-fsrs-optimize-all'),
                      onPressed: _saving || _optimizing || _hasAnyChanges
                          ? null
                          : _optimize,
                      icon: const Icon(Icons.auto_awesome),
                      label: Text(strings.deckOptionsFsrsOptimizeAll),
                    ),
                  ),
                ],
                if (_optimizing) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    label: strings.deckOptionsFsrsOptimizationProgress(
                      _optimizationProgress?.current ?? 0,
                      _optimizationProgress?.total ?? 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LinearProgressIndicator(
                          value:
                              _optimizationProgress == null ||
                                  _optimizationProgress!.total == 0
                              ? null
                              : (_optimizationProgress!.current /
                                        _optimizationProgress!.total)
                                    .clamp(0.0, 1.0),
                          semanticsLabel:
                              strings.deckOptionsFsrsOptimizationProgressLabel,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          strings.deckOptionsFsrsOptimizationProgress(
                            _optimizationProgress?.current ?? 0,
                            _optimizationProgress?.total ?? 0,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_optimizationStatus case final status?) ...[
                  const SizedBox(height: 8),
                  Align(alignment: Alignment.centerLeft, child: Text(status)),
                ],
                if (_error case final error?) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      error,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          if (_optimizing)
            TextButton(
              key: const ValueKey('deck-fsrs-optimize-cancel'),
              onPressed: _cancelOptimizationRequested
                  ? null
                  : () => setState(() {
                      _cancelOptimizationRequested = true;
                      _optimizationStatus =
                          strings.deckOptionsFsrsOptimizationCancelling;
                    }),
              child: Text(strings.cancel),
            )
          else
            TextButton(
              onPressed: _saving ? null : _requestClose,
              child: Text(strings.close),
            ),
          FilledButton(
            onPressed: _saving || _optimizing || !_hasAnyChanges ? null : _save,
            child: Text(strings.save),
          ),
        ],
      ),
    );
  }
}
