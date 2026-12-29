/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_dart/anki_dart.dart' show AnswerAction, QuestionAction;
import 'package:anki_backend_protocol/anki/scheduler.pb.dart'
    show SimulateFsrsReviewRequest;
import 'package:anki_backend_protocol/anki/deck_config.pb.dart'
    show
        DeckConfig_Config_LeechAction,
        DeckConfig_Config_NewCardGatherPriority,
        DeckConfig_Config_NewCardSortOrder,
        DeckConfig_Config_ReviewCardOrder,
        DeckConfig_Config_ReviewMix;
import 'package:anki_backend_models/anki_backend_models.dart'
    show
        FsrsEvaluationNotEnoughData,
        FsrsTrainingInterrupted,
        FsrsTrainingProgress;
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show
        CurrentPresetRenameOutcome,
        FsrsCurrentPresetParametersResult,
        FsrsLegacyCollectionEvaluationResult;
import 'package:flutter/material.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter/services.dart';
import 'package:protobuf/protobuf.dart';

import 'l10n/app_localizations.dart';
import 'fsrs_simulator_dialog.dart';
import 'learning_steps.dart';
import 'deck_options_display_order.dart';

/// Immutable read-only projection, using exact deck and preset identities.
final class DeckPresetAssociation {
  DeckPresetAssociation({
    required this.presetId,
    required this.presetName,
    required this.selectedDeckId,
    required Iterable<({Int64 id, String name})> decks,
  }) : decks = List.unmodifiable(decks);

  final Int64 presetId;
  final String presetName;
  final Int64 selectedDeckId;
  final List<({Int64 id, String name})> decks;
}

typedef DeckPresetRename = Future<CurrentPresetRenameOutcome> Function(
  String name,
  bool Function() routeCurrent,
);

/// A lease captured before the Options route awaits any collection work.
final class DeckPresetAssociationSource {
  const DeckPresetAssociationSource({
    required this.isCurrent,
    required this.load,
    required this.changes,
    this.prepareRename,
    this.available = true,
  });

  final bool Function() isCurrent;
  final Future<DeckPresetAssociation> Function() load;
  final Stream<Object> changes;
  final Future<DeckPresetRename> Function(DeckPresetAssociation)? prepareRename;
  final bool available;
}

final class _PresetAssociationPanel extends StatefulWidget {
  const _PresetAssociationPanel({
    required this.source,
    required this.canRename,
    required this.beginRename,
    required this.endRename,
  });

  final DeckPresetAssociationSource source;
  final bool canRename;
  final Object? Function(DeckPresetAssociationSource source) beginRename;
  final void Function(Object token, bool unconfirmed) endRename;

  @override
  State<_PresetAssociationPanel> createState() =>
      _PresetAssociationPanelState();
}

final class _PresetAssociationPanelState
    extends State<_PresetAssociationPanel> {
  Future<DeckPresetAssociation>? _result;
  StreamSubscription<Object>? _changes;
  bool _renaming = false;
  bool _renameUnconfirmed = false;
  DialogRoute<String>? _ownedRenameDialog;

  void _invalidateRenameDialog() {
    final dialog = _ownedRenameDialog;
    if (dialog == null) return;
    _ownedRenameDialog = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = dialog.navigator;
      if (navigator != null && navigator.mounted && dialog.isActive) {
        navigator.removeRoute(dialog);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _rename(DeckPresetAssociation result) async {
    final source = widget.source;
    final prepare = source.prepareRename;
    if (prepare == null ||
        _renaming ||
        _renameUnconfirmed ||
        !source.isCurrent() ||
        !widget.canRename) {
      return;
    }
    final admission = widget.beginRename(source);
    if (admission == null) return;
    final endRename = widget.endRename;
    var unconfirmed = false;
    final route = ModalRoute.of(context);
    bool current() =>
        mounted &&
        identical(widget.source, source) &&
        source.isCurrent() &&
        (route?.isCurrent ?? false);

    setState(() => _renaming = true);
    try {
      final commit = await prepare(result);
      if (!mounted) return;
      if (!current()) return;
      var name = result.presetName;
      final navigator = Navigator.of(context, rootNavigator: true);
      late final DialogRoute<String> dialog;
      void closeOwned([String? value]) {
        if (identical(_ownedRenameDialog, dialog) &&
            dialog.isCurrent &&
            dialog.isActive &&
            source.isCurrent()) {
          navigator.pop(value);
        }
      }

      dialog = DialogRoute<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Rename current preset'),
          content: TextFormField(
            key: const ValueKey('rename-current-preset-name'),
            initialValue: name,
            autofocus: true,
            onChanged: (value) => name = value,
          ),
          actions: [
            TextButton(
              onPressed: () => closeOwned(),
              child: Text(AppLocalizations.of(dialogContext)!.cancel),
            ),
            FilledButton(
              onPressed: () => closeOwned(name),
              child: Text(AppLocalizations.of(dialogContext)!.save),
            ),
          ],
        ),
      );
      _ownedRenameDialog = dialog;
      final chosen = await navigator.push(dialog);
      if (!identical(_ownedRenameDialog, dialog)) return;
      _ownedRenameDialog = null;
      if (chosen == null || !current()) return;
      final committed = await commit(chosen, current);
      unconfirmed =
          committed == CurrentPresetRenameOutcome.persistenceUnconfirmed;
      if (!mounted) return;
      if (!current()) return;
      if (unconfirmed) {
        setState(() => _renameUnconfirmed = true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Preset rename persistence unconfirmed. Reopen Options before another attempt.',
            ),
          ),
        );
        return;
      }
      if (committed == CurrentPresetRenameOutcome.committed) {
        final next = Future<DeckPresetAssociation>.sync(source.load);
        setState(() => _result = next);
      }
    } on Object {
      if (!mounted) return;
      if (current()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Preset rename could not be completed')),
        );
      }
    } finally {
      if (mounted && identical(widget.source, source)) {
        setState(() => _renaming = false);
      }
      endRename(admission, unconfirmed);
    }
  }

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    final source = widget.source;
    _result = source.available && source.isCurrent()
        ? Future.sync(source.load)
        : null;
    _changes = source.changes.listen((_) {
      if (!mounted || !identical(widget.source, source)) return;
      if (!source.isCurrent()) _invalidateRenameDialog();
      setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant _PresetAssociationPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.source, widget.source)) {
      _invalidateRenameDialog();
      unawaited(_changes?.cancel());
      _renaming = false;
      _renameUnconfirmed = false;
      _listen();
    }
  }

  @override
  void dispose() {
    _invalidateRenameDialog();
    unawaited(_changes?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<DeckPresetAssociation>(
    future: _result,
    builder: (context, snapshot) {
      final source = widget.source;
      if (!source.isCurrent() || !source.available) {
        return const ListTile(title: Text('Preset association unavailable'));
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return const ListTile(
          title: Text('Loading preset association'),
          trailing: SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      }
      final result = snapshot.data;
      if (snapshot.hasError ||
          result == null ||
          result.decks
                  .where((deck) => deck.id == result.selectedDeckId)
                  .length !=
              1 ||
          result.decks.map((deck) => deck.id).toSet().length !=
              result.decks.length) {
        return ListTile(
          title: const Text('Preset association could not be loaded'),
          trailing: TextButton(
            onPressed: source.isCurrent()
                ? () {
                    if (!mounted ||
                        !identical(widget.source, source) ||
                        !source.available ||
                        !source.isCurrent()) {
                      return;
                    }
                    final next = Future<DeckPresetAssociation>.sync(
                      source.load,
                    );
                    setState(() {
                      _result = next;
                    });
                  }
                : null,
            child: Text(AppLocalizations.of(context)!.tryAgain),
          ),
        );
      }
      return Card(
        key: const ValueKey('deck-preset-association'),
        child: ExpansionTile(
          key: ValueKey(result.presetId),
          title: Text('Current preset: ${result.presetName}'),
          subtitle: Text('Associated normal decks: ${result.decks.length}'),
          children: [
            if (source.prepareRename != null)
              ListTile(
                key: const ValueKey('rename-current-preset'),
                title: const Text('Rename current preset'),
                enabled: widget.canRename && !_renaming && !_renameUnconfirmed,
                onTap: !widget.canRename || _renaming || _renameUnconfirmed
                    ? null
                    : () => unawaited(_rename(result)),
              ),
            for (final deck in result.decks)
              ListTile(
                key: ValueKey('deck-preset-member-${deck.id}'),
                title: Text(deck.name),
                subtitle: deck.id == result.selectedDeckId
                    ? const Text('Current deck')
                    : null,
                selected: deck.id == result.selectedDeckId,
              ),
          ],
        ),
      );
    },
  );
}

final class DeckOptionsValues {
  const DeckOptionsValues({
    this.presetId,
    required this.newPerDay,
    required this.reviewsPerDay,
    this.newCardsIgnoreReviewLimit = false,
    this.applyAllParentLimits = false,
    required this.autoAdvance,
    this.deckDailyLimitOverrides = const DeckDailyLimitOverrides(),
    this.fsrsParameters = const [],
    this.fsrsParamSearch = '',
    this.ignoreRevlogsBeforeDate = '',
    this.cardStateCustomizer = '',
    this.fsrsParamSearchPlaceholder,
    this.fsrsLegacyEvaluateEnabled = false,
    this.desiredRetention,
    this.historicalRetention = 0.9,
    this.defaultHistoricalRetention = 0.9,
    this.deckDesiredRetention,
    this.fsrsSimulatorRequest,
    this.easyDaysPercentages = const [1, 1, 1, 1, 1, 1, 1],
    this.fsrsEnabled = false,
    this.learnSteps = const [1, 10],
    this.newCardInsertOrder = 0,
    this.newCardGatherPriority = 0,
    this.newCardSortOrder = 0,
    this.newMix = 0,
    this.interdayLearningMix = 0,
    this.reviewOrder = 0,
    this.defaultLearnSteps = const [1, 10],
    this.graduatingIntervalGood = 1,
    this.graduatingIntervalEasy = 4,
    this.defaultGraduatingIntervalGood = 1,
    this.defaultGraduatingIntervalEasy = 4,
    this.buryNew = false,
    this.buryReviews = false,
    this.buryInterdayLearning = false,
    this.disableAutoplay = false,
    this.skipQuestionWhenReplayingAnswer = false,
    this.defaultDisableAutoplay = false,
    this.defaultSkipQuestionWhenReplayingAnswer = false,
    this.capAnswerTimeToSecs = 60,
    this.showTimer = false,
    this.stopTimerOnAnswer = false,
    this.defaultCapAnswerTimeToSecs = 60,
    this.defaultShowTimer = false,
    this.defaultStopTimerOnAnswer = false,
    this.defaultBuryNew = false,
    this.defaultBuryReviews = false,
    this.defaultBuryInterdayLearning = false,
    this.relearnSteps = const [10],
    this.defaultRelearnSteps = const [10],
    this.minimumLapseInterval = 1,
    this.defaultMinimumLapseInterval = 1,
    this.leechThreshold = 8,
    this.defaultLeechThreshold = 8,
    this.leechAction = DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY,
    this.defaultLeechAction =
        DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY,
    this.defaultNewCardGatherPriority = 0,
    this.defaultNewCardSortOrder = 0,
    this.defaultNewMix = 0,
    this.defaultInterdayLearningMix = 0,
    this.defaultReviewOrder = 0,
    this.maximumReviewInterval = 36500,
    this.defaultMaximumReviewInterval = 36500,
    this.initialEase = 2.5,
    this.defaultInitialEase = 2.5,
    this.easyMultiplier = 1.3,
    this.defaultEasyMultiplier = 1.3,
    this.intervalMultiplier = 1,
    this.defaultIntervalMultiplier = 1,
    this.hardMultiplier = 1.2,
    this.defaultHardMultiplier = 1.2,
    this.lapseMultiplier = 0,
    this.defaultLapseMultiplier = 0,
  });

  final Int64? presetId;
  final int newPerDay;
  final int reviewsPerDay;
  final bool newCardsIgnoreReviewLimit;
  final bool applyAllParentLimits;
  final DeckAutoAdvanceOptions autoAdvance;
  final DeckDailyLimitOverrides deckDailyLimitOverrides;
  final List<double> fsrsParameters;
  final String fsrsParamSearch;
  final String ignoreRevlogsBeforeDate;
  final String cardStateCustomizer;
  final String? fsrsParamSearchPlaceholder;
  final bool fsrsLegacyEvaluateEnabled;
  final double? desiredRetention;
  final double historicalRetention;
  final double defaultHistoricalRetention;
  final double? deckDesiredRetention;
  final SimulateFsrsReviewRequest? fsrsSimulatorRequest;
  final List<double> easyDaysPercentages;
  final bool fsrsEnabled;
  final List<double> learnSteps;
  final int newCardInsertOrder;
  final int newCardGatherPriority;
  final int newCardSortOrder;
  final int newMix;
  final int interdayLearningMix;
  final int reviewOrder;
  final List<double> defaultLearnSteps;
  final double graduatingIntervalGood;
  final double graduatingIntervalEasy;
  final int defaultGraduatingIntervalGood;
  final int defaultGraduatingIntervalEasy;
  final bool buryNew;
  final bool buryReviews;
  final bool buryInterdayLearning;
  final bool disableAutoplay;
  final bool skipQuestionWhenReplayingAnswer;
  final bool defaultDisableAutoplay;
  final bool defaultSkipQuestionWhenReplayingAnswer;
  final int capAnswerTimeToSecs;
  final bool showTimer;
  final bool stopTimerOnAnswer;
  final int defaultCapAnswerTimeToSecs;
  final bool defaultShowTimer;
  final bool defaultStopTimerOnAnswer;
  final bool defaultBuryNew;
  final bool defaultBuryReviews;
  final bool defaultBuryInterdayLearning;
  final List<double> relearnSteps;
  final List<double> defaultRelearnSteps;
  final int minimumLapseInterval;
  final int defaultMinimumLapseInterval;
  final int leechThreshold;
  final int defaultLeechThreshold;
  final DeckConfig_Config_LeechAction leechAction;
  final DeckConfig_Config_LeechAction defaultLeechAction;
  final int defaultNewCardGatherPriority;
  final int defaultNewCardSortOrder;
  final int defaultNewMix;
  final int defaultInterdayLearningMix;
  final int defaultReviewOrder;
  final int maximumReviewInterval;
  final int defaultMaximumReviewInterval;
  final double initialEase;
  final double defaultInitialEase;
  final double easyMultiplier;
  final double defaultEasyMultiplier;
  final double intervalMultiplier;
  final double defaultIntervalMultiplier;
  final double hardMultiplier;
  final double defaultHardMultiplier;
  final double lapseMultiplier;
  final double defaultLapseMultiplier;
}

/// Optional current-deck overrides for preset and current-day daily limits.
/// A null value means that the corresponding override is absent.
final class DeckDailyLimitOverrides {
  const DeckDailyLimitOverrides({
    this.newLimit,
    this.reviewLimit,
    this.newLimitToday,
    this.reviewLimitToday,
    this.collectionDay,
  });

  final int? newLimit;
  final int? reviewLimit;
  final int? newLimitToday;
  final int? reviewLimitToday;
  final int? collectionDay;

  @override
  bool operator ==(Object other) =>
      other is DeckDailyLimitOverrides &&
      newLimit == other.newLimit &&
      reviewLimit == other.reviewLimit &&
      newLimitToday == other.newLimitToday &&
      reviewLimitToday == other.reviewLimitToday &&
      collectionDay == other.collectionDay;

  @override
  int get hashCode => Object.hash(
    newLimit,
    reviewLimit,
    newLimitToday,
    reviewLimitToday,
    collectionDay,
  );
}

/// Collection-wide scheduler switches surfaced alongside deck daily limits.
final class DeckOptionsCollectionSettings {
  const DeckOptionsCollectionSettings({
    required this.newCardsIgnoreReviewLimit,
    required this.applyAllParentLimits,
    required this.fsrsEnabled,
  });

  final bool newCardsIgnoreReviewLimit;
  final bool applyAllParentLimits;
  final bool fsrsEnabled;
}

final class DeckAutoAdvanceOptions {
  const DeckAutoAdvanceOptions({
    required this.questionAction,
    required this.answerAction,
    required this.secondsToShowQuestion,
    required this.secondsToShowAnswer,
    required this.waitForAudio,
    this.timerOptions,
    this.deckDailyLimitOverrides,
  });

  final QuestionAction questionAction;
  final AnswerAction answerAction;
  final double secondsToShowQuestion;
  final double secondsToShowAnswer;
  final bool waitForAudio;
  final DeckTimerOptions? timerOptions;
  final DeckDailyLimitOverrides? deckDailyLimitOverrides;
}

final class DeckTimerOptions {
  const DeckTimerOptions({
    this.capAnswerTimeToSecs = 60,
    this.showTimer = false,
    this.stopTimerOnAnswer = false,
  });

  final int capAnswerTimeToSecs;
  final bool showTimer;
  final bool stopTimerOnAnswer;
}

typedef DeckOptionsSaveAndOptimize = Future<void> Function(
  int newPerDay,
  int reviewsPerDay,
  DeckAutoAdvanceOptions autoAdvance, {
  List<double>? fsrsParameters,
  String? fsrsParamSearch,
  String? ignoreRevlogsBeforeDate,
  double? desiredRetention,
  double? historicalRetention,
  bool? updateDeckDesiredRetention,
  double? deckDesiredRetention,
  bool? fsrsReschedule,
  List<double>? easyDaysPercentages,
  List<double>? learnSteps,
  int? newCardInsertOrder,
  int? newCardGatherPriority,
  int? newCardSortOrder,
  int? newMix,
  int? interdayLearningMix,
  int? reviewOrder,
  int? graduatingIntervalGood,
  int? graduatingIntervalEasy,
  int? maximumReviewInterval,
  double? initialEase,
  double? easyMultiplier,
  double? intervalMultiplier,
  double? hardMultiplier,
  double? lapseMultiplier,
  bool? buryNew,
  bool? buryReviews,
  bool? buryInterdayLearning,
  bool? disableAutoplay,
  bool? skipQuestionWhenReplayingAnswer,
  List<double>? relearnSteps,
  int? minimumLapseInterval,
  int? leechThreshold,
  DeckConfig_Config_LeechAction? leechAction,
  required void Function(FsrsTrainingProgress progress) onProgress,
  required bool Function() shouldAbort,
});

/// Shared editor for the new-card and review-card limits in a deck preset.
final class DeckOptionsEditor extends StatefulWidget {
  const DeckOptionsEditor({
    required this.deckName,
    this.presetAssociation,
    required this.initialNewPerDay,
    required this.initialReviewsPerDay,
    required this.initialAutoAdvance,
    this.initialDeckDailyLimitOverrides = const DeckDailyLimitOverrides(),
    this.initialNewCardsIgnoreReviewLimit = false,
    this.initialApplyAllParentLimits = false,
    this.currentCollectionDay,
    required this.onSave,
    this.onSaveAndOptimize,
    this.onSaved,
    this.onCollectionSettingsChanged,
    this.onCardStateCustomizerChanged,
    this.onOptimize,
    this.onOptimized,
    this.initialFsrsParameters = const [],
    this.initialFsrsParamSearch = '',
    this.initialIgnoreRevlogsBeforeDate = '',
    this.initialCardStateCustomizer = '',
    this.onGetIgnoredBeforeCount,
    this.fsrsParamSearchPlaceholder,
    this.enableFsrsLegacyEvaluate = false,
    this.onEvaluateFsrsParametersLegacy,
    this.initialFsrsDesiredRetention,
    this.initialFsrsDeckDesiredRetention,
    this.enableFsrsDesiredRetentionTabs = false,
    this.onComputeFsrsParameters,
    this.onReloadFsrsParameters,
    this.initialFsrsHealthCheckEnabled = true,
    this.initialEasyDaysPercentages = const [1, 1, 1, 1, 1, 1, 1],
    this.initialFsrsEnabled = false,
    this.initialLearnSteps = const [1, 10],
    this.initialDefaultLearnSteps = const [1, 10],
    this.initialNewCardInsertOrder = 0,
    this.initialNewCardGatherPriority = 0,
    this.initialNewCardSortOrder = 0,
    this.initialNewMix = 0,
    this.initialInterdayLearningMix = 0,
    this.initialReviewOrder = 0,
    this.initialDefaultNewCardGatherPriority = 0,
    this.initialDefaultNewCardSortOrder = 0,
    this.initialDefaultNewMix = 0,
    this.initialDefaultInterdayLearningMix = 0,
    this.initialDefaultReviewOrder = 0,
    this.initialHistoricalRetention = 0.9,
    this.initialDefaultHistoricalRetention = 0.9,
    this.initialMaximumReviewInterval = 36500,
    this.initialDefaultMaximumReviewInterval = 36500,
    this.initialInitialEase = 2.5,
    this.initialDefaultInitialEase = 2.5,
    this.initialEasyMultiplier = 1.3,
    this.initialDefaultEasyMultiplier = 1.3,
    this.initialIntervalMultiplier = 1,
    this.initialDefaultIntervalMultiplier = 1,
    this.initialHardMultiplier = 1.2,
    this.initialDefaultHardMultiplier = 1.2,
    this.initialLapseMultiplier = 0,
    this.initialDefaultLapseMultiplier = 0,
    this.initialGraduatingIntervalGood = 1,
    this.initialGraduatingIntervalEasy = 4,
    this.initialDefaultGraduatingIntervalGood = 1,
    this.initialDefaultGraduatingIntervalEasy = 4,
    this.initialBuryNew = false,
    this.initialBuryReviews = false,
    this.initialBuryInterdayLearning = false,
    this.initialDisableAutoplay = false,
    this.initialDefaultDisableAutoplay = false,
    this.initialSkipQuestionWhenReplayingAnswer = false,
    this.initialDefaultSkipQuestionWhenReplayingAnswer = false,
    this.initialCapAnswerTimeToSecs = 60,
    this.initialDefaultCapAnswerTimeToSecs = 60,
    this.initialShowTimer = false,
    this.initialDefaultShowTimer = false,
    this.initialStopTimerOnAnswer = false,
    this.initialDefaultStopTimerOnAnswer = false,
    this.initialDefaultBuryNew = false,
    this.initialDefaultBuryReviews = false,
    this.initialDefaultBuryInterdayLearning = false,
    this.initialRelearnSteps = const [10],
    this.initialDefaultRelearnSteps = const [10],
    this.initialMinimumLapseInterval = 1,
    this.initialDefaultMinimumLapseInterval = 1,
    this.initialLeechThreshold = 8,
    this.initialDefaultLeechThreshold = 8,
    this.initialLeechAction =
        DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY,
    this.initialDefaultLeechAction =
        DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY,
    this.onFsrsHealthCheckChanged,
    this.fsrsSimulatorRequest,
    this.onSimulateFsrsReview,
    this.onSimulateFsrsWorkload,
    this.onComputeOptimalRetention,
    super.key,
  });

  final String deckName;
  final DeckPresetAssociationSource? presetAssociation;
  final int initialNewPerDay;
  final int initialReviewsPerDay;
  final DeckAutoAdvanceOptions initialAutoAdvance;
  final DeckDailyLimitOverrides initialDeckDailyLimitOverrides;
  final bool initialNewCardsIgnoreReviewLimit;
  final bool initialApplyAllParentLimits;
  final int? Function()? currentCollectionDay;
  final Future<void> Function(
    int newPerDay,
    int reviewsPerDay,
    DeckAutoAdvanceOptions autoAdvance, {
    List<double>? fsrsParameters,
    String? fsrsParamSearch,
    String? ignoreRevlogsBeforeDate,
    double? desiredRetention,
    double? historicalRetention,
    bool? updateDeckDesiredRetention,
    double? deckDesiredRetention,
    bool? fsrsReschedule,
    List<double>? easyDaysPercentages,
    List<double>? learnSteps,
    int? newCardInsertOrder,
    int? newCardGatherPriority,
    int? newCardSortOrder,
    int? newMix,
    int? interdayLearningMix,
    int? reviewOrder,
    int? graduatingIntervalGood,
    int? graduatingIntervalEasy,
    int? maximumReviewInterval,
    double? initialEase,
    double? easyMultiplier,
    double? intervalMultiplier,
    double? hardMultiplier,
    double? lapseMultiplier,
    bool? buryNew,
    bool? buryReviews,
    bool? buryInterdayLearning,
    bool? disableAutoplay,
    bool? skipQuestionWhenReplayingAnswer,
    List<double>? relearnSteps,
    int? minimumLapseInterval,
    int? leechThreshold,
    DeckConfig_Config_LeechAction? leechAction,
  })
  onSave;
  final DeckOptionsSaveAndOptimize? onSaveAndOptimize;
  final VoidCallback? onSaved;
  final ValueChanged<DeckOptionsCollectionSettings>?
  onCollectionSettingsChanged;
  final ValueChanged<String>? onCardStateCustomizerChanged;
  final Future<void> Function({
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  })?
  onOptimize;
  final VoidCallback? onOptimized;
  final List<double> initialFsrsParameters;
  final String initialFsrsParamSearch;
  final String initialIgnoreRevlogsBeforeDate;
  final String initialCardStateCustomizer;
  final Future<IgnoredBeforeCount> Function(String date, String search)?
  onGetIgnoredBeforeCount;
  final String? fsrsParamSearchPlaceholder;
  final bool enableFsrsLegacyEvaluate;
  final double? initialFsrsDesiredRetention;
  final double? initialFsrsDeckDesiredRetention;
  final bool enableFsrsDesiredRetentionTabs;
  final Future<FsrsCurrentPresetParametersResult> Function({
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  })?
  onComputeFsrsParameters;
  final Future<List<double>> Function()? onReloadFsrsParameters;
  final Future<FsrsLegacyCollectionEvaluationResult> Function({
    required String search,
    required List<double> parameters,
    required void Function(FsrsTrainingProgress progress) onProgress,
    required bool Function() shouldAbort,
  })?
  onEvaluateFsrsParametersLegacy;
  final bool initialFsrsHealthCheckEnabled;
  final List<double> initialEasyDaysPercentages;
  final bool initialFsrsEnabled;
  final List<double> initialLearnSteps;
  final List<double> initialDefaultLearnSteps;
  final int initialNewCardInsertOrder;
  final int initialNewCardGatherPriority;
  final int initialNewCardSortOrder;
  final int initialNewMix;
  final int initialInterdayLearningMix;
  final int initialReviewOrder;
  final int initialDefaultNewCardGatherPriority;
  final int initialDefaultNewCardSortOrder;
  final int initialDefaultNewMix;
  final int initialDefaultInterdayLearningMix;
  final int initialDefaultReviewOrder;
  final double initialHistoricalRetention;
  final double initialDefaultHistoricalRetention;
  final int initialMaximumReviewInterval;
  final int initialDefaultMaximumReviewInterval;
  final double initialInitialEase;
  final double initialDefaultInitialEase;
  final double initialEasyMultiplier;
  final double initialDefaultEasyMultiplier;
  final double initialIntervalMultiplier;
  final double initialDefaultIntervalMultiplier;
  final double initialHardMultiplier;
  final double initialDefaultHardMultiplier;
  final double initialLapseMultiplier;
  final double initialDefaultLapseMultiplier;
  final double initialGraduatingIntervalGood;
  final double initialGraduatingIntervalEasy;
  final int initialDefaultGraduatingIntervalGood;
  final int initialDefaultGraduatingIntervalEasy;
  final bool initialBuryNew;
  final bool initialBuryReviews;
  final bool initialBuryInterdayLearning;
  final bool initialDefaultBuryNew;
  final bool initialDefaultBuryReviews;
  final bool initialDefaultBuryInterdayLearning;
  final bool initialDisableAutoplay;
  final bool initialDefaultDisableAutoplay;
  final bool initialSkipQuestionWhenReplayingAnswer;
  final bool initialDefaultSkipQuestionWhenReplayingAnswer;
  final int initialCapAnswerTimeToSecs;
  final int initialDefaultCapAnswerTimeToSecs;
  final bool initialShowTimer;
  final bool initialDefaultShowTimer;
  final bool initialStopTimerOnAnswer;
  final bool initialDefaultStopTimerOnAnswer;
  final List<double> initialRelearnSteps;
  final List<double> initialDefaultRelearnSteps;
  final int initialMinimumLapseInterval;
  final int initialDefaultMinimumLapseInterval;
  final int initialLeechThreshold;
  final int initialDefaultLeechThreshold;
  final DeckConfig_Config_LeechAction initialLeechAction;
  final DeckConfig_Config_LeechAction initialDefaultLeechAction;
  final Future<void> Function(bool enabled)? onFsrsHealthCheckChanged;
  final SimulateFsrsReviewRequest? fsrsSimulatorRequest;
  final FsrsReviewSimulator? onSimulateFsrsReview;
  final FsrsWorkloadSimulator? onSimulateFsrsWorkload;
  final FsrsOptimalRetentionComputer? onComputeOptimalRetention;

  @override
  State<DeckOptionsEditor> createState() => _DeckOptionsEditorState();
}

final class IgnoredBeforeCount {
  const IgnoredBeforeCount({required this.included, required this.total});
  final BigInt included;
  final BigInt total;
}

final class _DeckOptionsEditorState extends State<DeckOptionsEditor> {
  late final TextEditingController _newLimit = TextEditingController(
    text: widget.initialNewPerDay.toString(),
  );
  late final TextEditingController _reviewLimit = TextEditingController(
    text: widget.initialReviewsPerDay.toString(),
  );
  late final TextEditingController _deckNewLimit = TextEditingController(
    text: widget.initialDeckDailyLimitOverrides.newLimit?.toString() ?? '',
  );
  late final TextEditingController _deckReviewLimit = TextEditingController(
    text: widget.initialDeckDailyLimitOverrides.reviewLimit?.toString() ?? '',
  );
  late final TextEditingController _todayNewLimit = TextEditingController(
    text: widget.initialDeckDailyLimitOverrides.newLimitToday?.toString() ?? '',
  );
  late final TextEditingController _todayReviewLimit = TextEditingController(
    text:
        widget.initialDeckDailyLimitOverrides.reviewLimitToday?.toString() ??
        '',
  );
  late int? _todayNewLimitEditedOnDay =
      widget.initialDeckDailyLimitOverrides.collectionDay;
  late int? _todayReviewLimitEditedOnDay =
      widget.initialDeckDailyLimitOverrides.collectionDay;
  late final TextEditingController _learningSteps = TextEditingController(
    text: stepsToString(widget.initialLearnSteps),
  );
  late String _savedLearningSteps = _learningSteps.text;
  late final TextEditingController _graduatingIntervalGood =
      TextEditingController(
        text: widget.initialGraduatingIntervalGood.toInt().toString(),
      );
  late final TextEditingController _graduatingIntervalEasy =
      TextEditingController(
        text: widget.initialGraduatingIntervalEasy.toInt().toString(),
      );
  late int _savedGraduatingIntervalGood = widget.initialGraduatingIntervalGood
      .toInt();
  late int _savedGraduatingIntervalEasy = widget.initialGraduatingIntervalEasy
      .toInt();
  late int _newCardInsertOrder = widget.initialNewCardInsertOrder;
  late int _savedNewCardInsertOrder = _newCardInsertOrder;
  late int _newCardGatherPriority = widget.initialNewCardGatherPriority;
  late int _newCardSortOrder =
      DeckConfig_Config_NewCardSortOrder.valueOf(
            widget.initialNewCardSortOrder,
          ) ==
          null
      ? widget.initialNewCardSortOrder
      : projectNewCardSortOrder(
          widget.initialNewCardGatherPriority,
          widget.initialNewCardSortOrder,
        );
  late int _newMix = widget.initialNewMix;
  late int _interdayLearningMix = widget.initialInterdayLearningMix;
  late int _reviewOrder = widget.initialReviewOrder;
  late int _savedNewCardGatherPriority = _newCardGatherPriority;
  late int _savedNewCardSortOrder = widget.initialNewCardSortOrder;
  late int _savedNewMix = _newMix;
  late int _savedInterdayLearningMix = _interdayLearningMix;
  late int _savedReviewOrder = _reviewOrder;
  late bool _buryNew = widget.initialBuryNew;
  late bool _buryReviews = widget.initialBuryReviews;
  late bool _buryInterdayLearning = widget.initialBuryInterdayLearning;
  late bool _savedBuryNew = _buryNew;
  late bool _savedBuryReviews = _buryReviews;
  late bool _savedBuryInterdayLearning = _buryInterdayLearning;
  late bool _disableAutoplay = widget.initialDisableAutoplay;
  late bool _skipQuestionWhenReplayingAnswer =
      widget.initialSkipQuestionWhenReplayingAnswer;
  late bool _savedDisableAutoplay = _disableAutoplay;
  late bool _savedSkipQuestionWhenReplayingAnswer =
      _skipQuestionWhenReplayingAnswer;
  late final TextEditingController _capAnswerTimeToSecs = TextEditingController(
    text: widget.initialCapAnswerTimeToSecs.toString(),
  );
  late int _savedCapAnswerTimeToSecs = widget.initialCapAnswerTimeToSecs;
  late bool _showTimer = widget.initialShowTimer;
  late bool _savedShowTimer = _showTimer;
  late bool _stopTimerOnAnswer = widget.initialStopTimerOnAnswer;
  late bool _savedStopTimerOnAnswer = _stopTimerOnAnswer;
  late final TextEditingController _relearningSteps = TextEditingController(
    text: stepsToString(widget.initialRelearnSteps),
  );
  late String _savedRelearningSteps = _relearningSteps.text;
  late final TextEditingController _minimumLapseInterval =
      TextEditingController(
        text: widget.initialMinimumLapseInterval.toString(),
      );
  late int _savedMinimumLapseInterval = widget.initialMinimumLapseInterval;
  late final TextEditingController _leechThreshold = TextEditingController(
    text: widget.initialLeechThreshold.toString(),
  );
  late int _savedLeechThreshold = widget.initialLeechThreshold;
  late final TextEditingController _maximumReviewInterval =
      TextEditingController(
        text: widget.initialMaximumReviewInterval.toString(),
      );
  late final TextEditingController _historicalRetention = TextEditingController(
    text: _renderHistoricalRetention(widget.initialHistoricalRetention),
  );
  late final TextEditingController _ignoreBeforeDate = TextEditingController(
    text: widget.initialIgnoreRevlogsBeforeDate.isEmpty
        ? '1970-01-01'
        : widget.initialIgnoreRevlogsBeforeDate,
  );
  late final TextEditingController _cardStateCustomizer = TextEditingController(
    text: widget.initialCardStateCustomizer,
  );
  late String _savedIgnoreBeforeDate =
      widget.initialIgnoreRevlogsBeforeDate == '1970-01-01'
      ? ''
      : widget.initialIgnoreRevlogsBeforeDate;
  late String _savedCardStateCustomizer = widget.initialCardStateCustomizer;
  Timer? _ignoreBeforeDebounce;
  IgnoredBeforeCount? _ignoreBeforeCount;
  String? _lastIgnoreBeforeRequestKey;
  late int _savedMaximumReviewInterval = widget.initialMaximumReviewInterval;
  late double _savedHistoricalRetention = _normalizeDesiredRetention(
    widget.initialHistoricalRetention,
  );
  late final TextEditingController _initialEase = TextEditingController(
    text: widget.initialInitialEase.toString(),
  );
  late double _savedInitialEase = widget.initialInitialEase;
  late final TextEditingController _easyMultiplier = TextEditingController(
    text: widget.initialEasyMultiplier.toString(),
  );
  late double _savedEasyMultiplier = widget.initialEasyMultiplier;
  late final TextEditingController _intervalMultiplier = TextEditingController(
    text: widget.initialIntervalMultiplier.toString(),
  );
  late double _savedIntervalMultiplier = widget.initialIntervalMultiplier;
  late final TextEditingController _hardMultiplier = TextEditingController(
    text: widget.initialHardMultiplier.toString(),
  );
  late double _savedHardMultiplier = widget.initialHardMultiplier;
  late final TextEditingController _lapseMultiplier = TextEditingController(
    text: widget.initialLapseMultiplier.toString(),
  );
  late double _savedLapseMultiplier = widget.initialLapseMultiplier;
  late DeckConfig_Config_LeechAction _leechAction = widget.initialLeechAction;
  late DeckConfig_Config_LeechAction _savedLeechAction = _leechAction;
  late final TextEditingController _questionSeconds = TextEditingController(
    text: _formatSeconds(widget.initialAutoAdvance.secondsToShowQuestion),
  );
  late final TextEditingController _answerSeconds = TextEditingController(
    text: _formatSeconds(widget.initialAutoAdvance.secondsToShowAnswer),
  );
  late final TextEditingController _manualFsrsParameters =
      TextEditingController(
        text: _renderFsrsParameters(widget.initialFsrsParameters),
      );
  late final TextEditingController _fsrsParamSearch = TextEditingController(
    text: widget.initialFsrsParamSearch,
  );
  late final TextEditingController? _presetFsrsDesiredRetention =
      widget.initialFsrsDesiredRetention == null
      ? null
      : TextEditingController(
          text: _renderDesiredRetention(widget.initialFsrsDesiredRetention!),
        );
  late final TextEditingController? _deckFsrsDesiredRetention =
      !widget.enableFsrsDesiredRetentionTabs
      ? null
      : TextEditingController(
          text: widget.initialFsrsDeckDesiredRetention == null
              ? ''
              : _renderDesiredRetention(
                  widget.initialFsrsDeckDesiredRetention!,
                ),
        );
  bool _showDeckDesiredRetention = false;
  late bool _fsrsEnabled = widget.initialFsrsEnabled;
  late bool _savedFsrsEnabled = _fsrsEnabled;
  bool _fsrsReschedule = false;
  late final List<double> _easyDays = List<double>.of(
    widget.initialEasyDaysPercentages.length == 7
        ? widget.initialEasyDaysPercentages
        : const [1, 1, 1, 1, 1, 1, 1],
  );
  late List<double> _savedEasyDays = List<double>.of(_easyDays);
  final FocusNode _manualFsrsParametersFocus = FocusNode();
  late QuestionAction _questionAction =
      widget.initialAutoAdvance.questionAction;
  late AnswerAction _answerAction = widget.initialAutoAdvance.answerAction;
  late bool _waitForAudio = widget.initialAutoAdvance.waitForAudio;
  bool _saving = false;
  ({Object token, DeckPresetAssociationSource source})? _presetRenameAdmission;
  bool get _presetRenameBusy => _presetRenameAdmission != null;
  bool _presetRenameBlocked = false;
  bool get _presetMutationBlocked => _presetRenameBusy || _presetRenameBlocked;
  bool get _canBeginPresetRename =>
      !_presetMutationBlocked &&
      !_saving &&
      !_optimizing &&
      !_computingParameters &&
      !_evaluatingLegacyParameters &&
      !_fsrsHealthCheckSaving &&
      _optionsOwnerCurrent;
  Object? _beginPresetRename(DeckPresetAssociationSource source) {
    if (!mounted ||
        !_canBeginPresetRename ||
        !identical(widget.presetAssociation, source)) {
      return null;
    }
    final token = Object();
    setState(() => _presetRenameAdmission = (token: token, source: source));
    return token;
  }

  void _endPresetRename(Object token, bool unconfirmed) {
    final admission = _presetRenameAdmission;
    if (mounted &&
        admission != null &&
        identical(admission.token, token) &&
        identical(admission.source, widget.presetAssociation)) {
      setState(() {
        _presetRenameAdmission = null;
        _presetRenameBlocked = _presetRenameBlocked || unconfirmed;
      });
    }
  }

  StreamSubscription<Object>? _presetOwnerChanges;
  bool get _optionsOwnerCurrent =>
      widget.presetAssociation?.isCurrent() ?? true;
  bool _optimizing = false;
  bool _computingParameters = false;
  bool _cancelOptimizationRequested = false;
  bool _cancelParameterComputationRequested = false;
  bool _evaluatingLegacyParameters = false;
  bool _cancelLegacyEvaluationRequested = false;
  FsrsTrainingProgress? _optimizationProgress;
  String? _optimizationStatus;
  FsrsTrainingProgress? _parameterProgress;
  String? _parameterStatus;
  FsrsTrainingProgress? _legacyEvaluationProgress;
  String? _legacyEvaluationStatus;
  List<double>? _computedFsrsParameters;
  String? _error;
  late int _savedNewPerDay = widget.initialNewPerDay;
  late int _savedReviewsPerDay = widget.initialReviewsPerDay;
  late DeckDailyLimitOverrides _savedDeckDailyLimitOverrides =
      widget.initialDeckDailyLimitOverrides;
  late bool _newCardsIgnoreReviewLimit =
      widget.initialNewCardsIgnoreReviewLimit;
  late bool _savedNewCardsIgnoreReviewLimit = _newCardsIgnoreReviewLimit;
  late bool _applyAllParentLimits = widget.initialApplyAllParentLimits;
  late bool _savedApplyAllParentLimits = _applyAllParentLimits;
  late DeckAutoAdvanceOptions _savedAutoAdvance = widget.initialAutoAdvance;
  late List<double> _savedFsrsParameters = List<double>.of(
    widget.initialFsrsParameters,
  );
  late String _savedFsrsParamSearch = widget.initialFsrsParamSearch;
  late double? _savedFsrsDesiredRetention =
      widget.initialFsrsDesiredRetention == null
      ? null
      : _normalizeDesiredRetention(widget.initialFsrsDesiredRetention!);
  late double? _savedDeckFsrsDesiredRetention =
      widget.initialFsrsDeckDesiredRetention == null
      ? null
      : _normalizeDesiredRetention(widget.initialFsrsDeckDesiredRetention!);
  late bool _fsrsHealthCheckEnabled = widget.initialFsrsHealthCheckEnabled;
  bool _fsrsHealthCheckDirty = false;
  bool _fsrsHealthCheckSaving = false;
  String? _fsrsHealthCheckError;
  bool _manualFsrsEditingUnlocked = false;
  int _manualFsrsUnlockTapCount = 0;
  Timer? _manualFsrsUnlockTimer;
  bool _syncingManualFsrsParameters = false;

  static const _validFsrsParameterCounts = {0, 17, 19, 21};

  static double _normalizeFsrsParameter(double value) {
    final data = ByteData(4)..setFloat32(0, value);
    return data.getFloat32(0);
  }

  static String _renderFsrsParameters(List<double> parameters) =>
      parameters.map((parameter) => parameter.toString()).join(', ');

  static double _normalizeDesiredRetention(double value) {
    final data = ByteData(4)..setFloat32(0, value);
    return data.getFloat32(0);
  }

  static String _renderDesiredRetention(double value) {
    final normalized = _normalizeDesiredRetention(value);
    final percentage = value * 100;
    for (var decimals = 0; decimals <= 8; decimals++) {
      final candidate = percentage.toStringAsFixed(decimals);
      final parsed = double.tryParse(candidate);
      if (parsed != null &&
          _normalizeDesiredRetention(parsed / 100) == normalized) {
        return candidate.contains('.')
            ? candidate
                  .replaceFirst(RegExp(r'0+$'), '')
                  .replaceFirst(RegExp(r'\.$'), '')
            : candidate;
      }
    }
    return percentage.toString();
  }

  static String _renderHistoricalRetention(double value) =>
      _renderDesiredRetention(value);

  double? get _historicalRetentionToSave {
    final percentage = double.tryParse(_historicalRetention.text.trim());
    if (percentage == null ||
        !percentage.isFinite ||
        percentage < 50 ||
        percentage > 100) {
      return null;
    }
    return _normalizeDesiredRetention(percentage / 100);
  }

  bool get _historicalRetentionChanged {
    if (!_fsrsEnabled) return false;
    final value = _historicalRetentionToSave;
    return value == null
        ? _historicalRetention.text !=
              _renderHistoricalRetention(_savedHistoricalRetention)
        : value != _savedHistoricalRetention;
  }

  double? get _desiredRetentionToSave {
    final controller = _presetFsrsDesiredRetention;
    if (controller == null) return null;
    final percentage = double.tryParse(controller.text.trim());
    if (percentage == null ||
        !percentage.isFinite ||
        percentage < 70 ||
        percentage > 99) {
      return null;
    }
    final retention = _normalizeDesiredRetention(percentage / 100);
    return retention.isFinite ? retention : null;
  }

  TextEditingController? get _activeFsrsDesiredRetention =>
      _showDeckDesiredRetention
      ? _deckFsrsDesiredRetention
      : _presetFsrsDesiredRetention;

  double? get _deckDesiredRetentionToSave {
    final text = _deckFsrsDesiredRetention?.text.trim();
    if (text == null || text.isEmpty) return null;
    final percentage = double.tryParse(text);
    if (percentage == null ||
        !percentage.isFinite ||
        percentage < 70 ||
        percentage > 99) {
      return null;
    }
    final retention = _normalizeDesiredRetention(percentage / 100);
    return retention.isFinite ? retention : null;
  }

  List<double>? _parseManualFsrsParameters() {
    final text = _manualFsrsParameters.text.trim();
    if (text.isEmpty) return const [];
    final parts = text.split(',').map((part) => part.trim()).toList();
    if (parts.any((part) => part.isEmpty)) return null;
    final parsed = parts.map(double.tryParse).toList();
    if (parsed.any((parameter) => parameter == null)) return null;
    final parameters = parsed.cast<double>();
    if (!_validFsrsParameterCounts.contains(parameters.length) ||
        parameters.any(
          (parameter) =>
              !parameter.isFinite ||
              !_normalizeFsrsParameter(parameter).isFinite,
        )) {
      return null;
    }
    return parameters.map(_normalizeFsrsParameter).toList(growable: false);
  }

  static bool _sameFloat32FsrsParameters(List<double> a, List<double> b) =>
      a.length == b.length &&
      List.generate(a.length, (index) => index).every(
        (index) =>
            _normalizeFsrsParameter(a[index]) ==
            _normalizeFsrsParameter(b[index]),
      );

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

  double get _lastLearningStepDays {
    final steps = stringToSteps(_learningSteps.text);
    return steps.isEmpty ? 0 : steps.last / 60 / 24;
  }

  static int? _parseOptionalDailyLimit(String text) {
    final trimmed = text.trim();
    return trimmed.isEmpty ? null : int.tryParse(trimmed);
  }

  static bool _validOptionalDailyLimit(String text, int? value) {
    if (text.trim().isEmpty) return true;
    return value != null && value >= 0 && value <= 9999;
  }

  bool get _deckDailyLimitOverridesChanged =>
      _deckNewLimit.text !=
          (_savedDeckDailyLimitOverrides.newLimit?.toString() ?? '') ||
      _deckReviewLimit.text !=
          (_savedDeckDailyLimitOverrides.reviewLimit?.toString() ?? '') ||
      _todayNewLimit.text !=
          (_savedDeckDailyLimitOverrides.newLimitToday?.toString() ?? '') ||
      _todayReviewLimit.text !=
          (_savedDeckDailyLimitOverrides.reviewLimitToday?.toString() ?? '');

  bool get _hasChanges =>
      int.tryParse(_newLimit.text) != _savedNewPerDay ||
      int.tryParse(_reviewLimit.text) != _savedReviewsPerDay ||
      _deckDailyLimitOverridesChanged ||
      _newCardsIgnoreReviewLimit != _savedNewCardsIgnoreReviewLimit ||
      _applyAllParentLimits != _savedApplyAllParentLimits ||
      _fsrsEnabled != _savedFsrsEnabled ||
      !_sameEasyDays(_easyDays, _savedEasyDays) ||
      _learningSteps.text != _savedLearningSteps ||
      int.tryParse(_graduatingIntervalGood.text) !=
          _savedGraduatingIntervalGood ||
      int.tryParse(_graduatingIntervalEasy.text) !=
          _savedGraduatingIntervalEasy ||
      _newCardInsertOrder != _savedNewCardInsertOrder ||
      _newCardGatherPriority != _savedNewCardGatherPriority ||
      _newCardSortOrder != _savedNewCardSortOrder ||
      _newMix != _savedNewMix ||
      _interdayLearningMix != _savedInterdayLearningMix ||
      _reviewOrder != _savedReviewOrder ||
      _buryNew != _savedBuryNew ||
      _buryReviews != _savedBuryReviews ||
      _buryInterdayLearning != _savedBuryInterdayLearning ||
      _disableAutoplay != _savedDisableAutoplay ||
      _skipQuestionWhenReplayingAnswer !=
          _savedSkipQuestionWhenReplayingAnswer ||
      int.tryParse(_capAnswerTimeToSecs.text) != _savedCapAnswerTimeToSecs ||
      _showTimer != _savedShowTimer ||
      _stopTimerOnAnswer != _savedStopTimerOnAnswer ||
      _relearningSteps.text != _savedRelearningSteps ||
      (!_fsrsEnabled &&
          int.tryParse(_minimumLapseInterval.text) !=
              _savedMinimumLapseInterval) ||
      int.tryParse(_leechThreshold.text) != _savedLeechThreshold ||
      _leechAction != _savedLeechAction ||
      int.tryParse(_maximumReviewInterval.text) !=
          _savedMaximumReviewInterval ||
      _cardStateCustomizer.text != _savedCardStateCustomizer ||
      (!_fsrsEnabled &&
          (double.tryParse(_initialEase.text) != _savedInitialEase ||
              double.tryParse(_easyMultiplier.text) != _savedEasyMultiplier ||
              double.tryParse(_intervalMultiplier.text) !=
                  _savedIntervalMultiplier ||
              double.tryParse(_hardMultiplier.text) != _savedHardMultiplier ||
              double.tryParse(_lapseMultiplier.text) != _savedLapseMultiplier));

  double get _lastRelearningStepDays {
    final steps = stringToSteps(_relearningSteps.text);
    return steps.isEmpty ? 0 : steps.last / 60 / 24;
  }

  bool get _relearningStepsInputValid {
    final value = _relearningSteps.text.trim();
    return value.isEmpty ||
        value
            .split(' ')
            .where((step) => step.isNotEmpty)
            .every((step) => RegExp(r'^\d+[smhd]?$').hasMatch(step));
  }

  static bool _sameEasyDays(List<double> a, List<double> b) =>
      a.length == b.length &&
      List.generate(
        a.length,
        (index) => a[index] == b[index],
      ).every((same) => same);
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

  bool get _presetDesiredRetentionChanged {
    final controller = _presetFsrsDesiredRetention;
    final saved = _savedFsrsDesiredRetention;
    if (controller == null || saved == null) return false;
    final value = _desiredRetentionToSave;
    return value == null
        ? controller.text != _renderDesiredRetention(saved)
        : value != _normalizeDesiredRetention(saved);
  }

  bool get _deckDesiredRetentionChanged {
    final controller = _deckFsrsDesiredRetention;
    if (controller == null) return false;
    final value = _deckDesiredRetentionToSave;
    if (value == null) {
      return controller.text.trim().isEmpty
          ? _savedDeckFsrsDesiredRetention != null
          : true;
    }
    return value != _savedDeckFsrsDesiredRetention;
  }

  bool get _deckRetentionInputValid =>
      _deckFsrsDesiredRetention?.text.trim().isEmpty == true ||
      _deckDesiredRetentionToSave != null;

  bool get _hasAnyChanges =>
      _hasChanges ||
      _autoAdvanceHasChanges ||
      _fsrsParamSearch.text != _savedFsrsParamSearch ||
      (_ignoreBeforeDate.text.trim() == '1970-01-01'
              ? ''
              : _ignoreBeforeDate.text.trim()) !=
          _savedIgnoreBeforeDate ||
      _historicalRetentionChanged ||
      _presetDesiredRetentionChanged ||
      _deckDesiredRetentionChanged;
  bool get _fsrsParametersChanged =>
      _computedFsrsParameters != null &&
      !_sameFsrsParameters(_computedFsrsParameters!, _savedFsrsParameters);
  bool get _manualFsrsParametersChanged {
    if (widget.onComputeFsrsParameters == null) return false;
    final parameters = _parseManualFsrsParameters();
    return parameters == null
        ? _manualFsrsParameters.text !=
              _renderFsrsParameters(_savedFsrsParameters)
        : !_sameFloat32FsrsParameters(parameters, _savedFsrsParameters);
  }

  bool get _hasManualFsrsDraft =>
      widget.onComputeFsrsParameters != null && _manualFsrsParametersChanged;
  bool get _hasFsrsParameterDraft =>
      _fsrsParametersChanged || _manualFsrsParametersChanged;
  bool get _hasDraftChanges => _hasAnyChanges || _hasFsrsParameterDraft;

  String _fsrsProgressText(
    FsrsTrainingProgress? progress, {
    bool includePreset = false,
  }) {
    if (progress == null) return '';
    final strings = AppLocalizations.of(context)!;
    final String? training;
    if (progress.total > 0) {
      training = progress.current >= progress.total
          ? strings.deckOptionsFsrsCheckingImprovement(progress.reviews)
          : strings.deckOptionsFsrsProgressReviews(
              (progress.current / progress.total * 100).toStringAsFixed(1),
              progress.reviews,
            );
    } else if (progress.reviews > 0) {
      training = strings.deckOptionsFsrsReviewCount(progress.reviews);
    } else {
      training = null;
    }
    final preset =
        includePreset &&
            progress.currentPreset != null &&
            progress.totalPresets != null
        ? strings.deckOptionsFsrsPresetProgress(
            progress.currentPreset!,
            progress.totalPresets!,
          )
        : null;
    return [?training, ?preset].join(' · ');
  }

  List<double>? get _fsrsParametersToSave {
    if (_hasManualFsrsDraft) return _parseManualFsrsParameters();
    if (_fsrsParametersChanged) return _computedFsrsParameters;
    return null;
  }

  static bool _sameFsrsParameters(List<double> a, List<double> b) =>
      a.length == b.length &&
      List.generate(a.length, (index) => index).every(
        (index) => a[index].toStringAsFixed(4) == b[index].toStringAsFixed(4),
      );

  void _listenPresetOwner() {
    final source = widget.presetAssociation;
    _presetOwnerChanges = source?.changes.listen((_) {
      if (mounted && identical(widget.presetAssociation, source)) {
        setState(() {});
      }
    });
  }

  @override
  void didUpdateWidget(covariant DeckOptionsEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.presetAssociation, widget.presetAssociation)) {
      // Invalidation is confined to this exact replaced owner. A late
      // completion cannot clear a replacement admission or block its writes.
      _presetRenameAdmission = null;
      _presetRenameBlocked = false;
      unawaited(_presetOwnerChanges?.cancel());
      _listenPresetOwner();
    }
  }

  @override
  void initState() {
    super.initState();
    _listenPresetOwner();
    _manualFsrsParameters.addListener(_manualFsrsInputChanged);
    _fsrsParamSearch.addListener(_ignoreBeforeSearchChanged);
    _ignoreBeforeDate.addListener(_ignoreBeforeChanged);
    if (_fsrsEnabled &&
        widget.initialIgnoreRevlogsBeforeDate.isNotEmpty &&
        widget.initialIgnoreRevlogsBeforeDate != '1970-01-01') {
      _scheduleIgnoreBeforeCount();
    }
    _newLimit.addListener(_inputChanged);
    _deckNewLimit.addListener(_inputChanged);
    _deckReviewLimit.addListener(_inputChanged);
    _todayNewLimit.addListener(_todayNewLimitChanged);
    _todayReviewLimit.addListener(_todayReviewLimitChanged);
    _learningSteps.addListener(_inputChanged);
    _graduatingIntervalGood.addListener(_inputChanged);
    _graduatingIntervalEasy.addListener(_inputChanged);
    _relearningSteps.addListener(_inputChanged);
    _minimumLapseInterval.addListener(_inputChanged);
    _leechThreshold.addListener(_inputChanged);
    _reviewLimit.addListener(_inputChanged);
    _questionSeconds.addListener(_inputChanged);
    _answerSeconds.addListener(_inputChanged);
    _presetFsrsDesiredRetention?.addListener(_inputChanged);
    _deckFsrsDesiredRetention?.addListener(_inputChanged);
  }

  void _inputChanged() => setState(() => _error = null);

  void _todayNewLimitChanged() {
    _todayNewLimitEditedOnDay =
        widget.currentCollectionDay?.call() ??
        widget.initialDeckDailyLimitOverrides.collectionDay;
    _inputChanged();
  }

  void _todayReviewLimitChanged() {
    _todayReviewLimitEditedOnDay =
        widget.currentCollectionDay?.call() ??
        widget.initialDeckDailyLimitOverrides.collectionDay;
    _inputChanged();
  }

  void _ignoreBeforeChanged() {
    _inputChanged();
    _scheduleIgnoreBeforeCount();
  }

  void _ignoreBeforeSearchChanged() {
    _inputChanged();
    _scheduleIgnoreBeforeCount();
  }

  String get _ignoreBeforeSearch => _fsrsParamSearch.text.trim().isEmpty
      ? (widget.fsrsParamSearchPlaceholder ?? '')
      : _fsrsParamSearch.text;

  void _scheduleIgnoreBeforeCount() {
    _ignoreBeforeDebounce?.cancel();
    _ignoreBeforeDebounce = Timer(const Duration(milliseconds: 1000), () {
      final date = _ignoreBeforeDate.text.trim();
      if (date.isEmpty || date == '1970-01-01') {
        setState(() => _ignoreBeforeCount = null);
        _lastIgnoreBeforeRequestKey = null;
        return;
      }
      final callback = widget.onGetIgnoredBeforeCount;
      if (callback == null) return;
      final search = _ignoreBeforeSearch;
      final requestKey = '$date\u0000$search';
      if (requestKey == _lastIgnoreBeforeRequestKey) return;
      _lastIgnoreBeforeRequestKey = requestKey;
      callback(date, search).then((count) {
        if (mounted &&
            _ignoreBeforeRequestKeyFor(_ignoreBeforeDate.text.trim()) ==
                requestKey) {
          setState(() => _ignoreBeforeCount = count);
        }
      });
    });
  }

  String _ignoreBeforeRequestKeyFor(String date) =>
      '$date\u0000$_ignoreBeforeSearch';

  Future<void> _computeFsrsParameters() async {
    final compute = widget.onComputeFsrsParameters;
    if (compute == null ||
        _presetMutationBlocked ||
        _saving ||
        _computingParameters ||
        _evaluatingLegacyParameters ||
        _fsrsHealthCheckDirty ||
        _hasDraftChanges) {
      return;
    }
    setState(() {
      _computingParameters = true;
      _cancelParameterComputationRequested = false;
      _parameterProgress = null;
      _parameterStatus = null;
      _error = null;
    });
    try {
      final result = await compute(
        onProgress: (progress) {
          if (mounted && !_cancelParameterComputationRequested) {
            setState(() => _parameterProgress = progress);
          }
        },
        shouldAbort: () => _cancelParameterComputationRequested,
      );
      if (!mounted) return;
      if (_cancelParameterComputationRequested) {
        throw const FsrsTrainingInterrupted();
      }
      final changed =
          result.parameters.isNotEmpty &&
          !_sameFsrsParameters(result.parameters, _savedFsrsParameters);
      final messages = <String>[];
      if (!changed) {
        messages.add(
          result.fsrsItems == 0
              ? AppLocalizations.of(context)!.deckOptionsFsrsNoReviews
              : AppLocalizations.of(context)!.deckOptionsFsrsParamsOptimal,
        );
      }
      if (result.healthCheckPassed != null) {
        messages.add(
          result.healthCheckPassed!
              ? AppLocalizations.of(context)!.deckOptionsFsrsGoodFit
              : AppLocalizations.of(context)!.deckOptionsFsrsBadFit,
        );
      }
      final computedParameters = changed
          ? List<double>.of(result.parameters)
          : null;
      if (computedParameters != null) {
        _setManualFsrsParameters(computedParameters);
      }
      setState(() {
        _computingParameters = false;
        _computedFsrsParameters = computedParameters;
        _parameterStatus = messages.isEmpty ? null : messages.join('\n\n');
      });
    } on FsrsTrainingInterrupted {
      if (mounted) {
        setState(() {
          _computingParameters = false;
          _parameterStatus = AppLocalizations.of(context)!
              .deckOptionsFsrsComputeCancelled;
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          _computingParameters = false;
          _error = AppLocalizations.of(context)!.deckOptionsFsrsComputeFailed;
        });
      }
    }
  }

  Future<void> _evaluateFsrsParametersLegacy() async {
    final evaluate = widget.onEvaluateFsrsParametersLegacy;
    if (evaluate == null ||
        _presetMutationBlocked ||
        _saving ||
        _optimizing ||
        _computingParameters ||
        _evaluatingLegacyParameters) {
      return;
    }
    final parameters = _parseManualFsrsParameters();
    if (parameters == null) {
      setState(() {
        _error = AppLocalizations.of(context)!.deckOptionsFsrsInvalidValues;
      });
      return;
    }
    setState(() {
      _evaluatingLegacyParameters = true;
      _cancelLegacyEvaluationRequested = false;
      _legacyEvaluationProgress = null;
      _legacyEvaluationStatus = null;
      _error = null;
    });
    try {
      final result = await evaluate(
        search: _fsrsParamSearch.text.trim().isEmpty
            ? (widget.fsrsParamSearchPlaceholder ?? '')
            : _fsrsParamSearch.text,
        parameters: parameters,
        onProgress: (progress) {
          if (mounted && !_cancelLegacyEvaluationRequested) {
            setState(() => _legacyEvaluationProgress = progress);
          }
        },
        shouldAbort: () => _cancelLegacyEvaluationRequested || !mounted,
      );
      if (!mounted) return;
      if (_cancelLegacyEvaluationRequested) {
        throw const FsrsTrainingInterrupted();
      }
      setState(() {
        _evaluatingLegacyParameters = false;
        _legacyEvaluationStatus = result.reviewCount == 0
            ? AppLocalizations.of(context)!.deckOptionsFsrsLegacyNoReviews
            : AppLocalizations.of(context)!.deckOptionsFsrsLegacyResult(
                result.metrics.logLoss.toStringAsFixed(4),
                (result.metrics.rmseBins * 100).toStringAsFixed(2),
              );
      });
    } on FsrsEvaluationNotEnoughData {
      if (mounted) {
        setState(() {
          _evaluatingLegacyParameters = false;
          _legacyEvaluationStatus = AppLocalizations.of(context)!
              .deckOptionsFsrsLegacyNotEnoughData;
        });
      }
    } on FsrsTrainingInterrupted {
      if (mounted) {
        setState(() {
          _evaluatingLegacyParameters = false;
          _legacyEvaluationStatus = AppLocalizations.of(context)!
              .deckOptionsFsrsLegacyCancelled;
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          _evaluatingLegacyParameters = false;
          _error = AppLocalizations.of(context)!.deckOptionsFsrsLegacyFailed;
        });
      }
    }
  }

  @override
  void dispose() {
    unawaited(_presetOwnerChanges?.cancel());
    _ignoreBeforeDebounce?.cancel();
    _ignoreBeforeDate.removeListener(_ignoreBeforeChanged);
    _ignoreBeforeDate.dispose();
    _cardStateCustomizer.dispose();
    _cancelLegacyEvaluationRequested = true;
    _newLimit.removeListener(_inputChanged);
    _learningSteps.removeListener(_inputChanged);
    _reviewLimit.removeListener(_inputChanged);
    _deckNewLimit.removeListener(_inputChanged);
    _deckReviewLimit.removeListener(_inputChanged);
    _todayNewLimit.removeListener(_todayNewLimitChanged);
    _todayReviewLimit.removeListener(_todayReviewLimitChanged);
    _questionSeconds.removeListener(_inputChanged);
    _answerSeconds.removeListener(_inputChanged);
    _capAnswerTimeToSecs.dispose();
    _presetFsrsDesiredRetention?.removeListener(_inputChanged);
    _deckFsrsDesiredRetention?.removeListener(_inputChanged);
    _manualFsrsParameters.removeListener(_manualFsrsInputChanged);
    _manualFsrsUnlockTimer?.cancel();
    _newLimit.dispose();
    _learningSteps.dispose();
    _graduatingIntervalGood.dispose();
    _graduatingIntervalEasy.dispose();
    _relearningSteps.dispose();
    _minimumLapseInterval.dispose();
    _leechThreshold.dispose();
    _maximumReviewInterval.dispose();
    _historicalRetention.dispose();
    _initialEase.dispose();
    _easyMultiplier.dispose();
    _intervalMultiplier.dispose();
    _hardMultiplier.dispose();
    _lapseMultiplier.dispose();
    _reviewLimit.dispose();
    _deckNewLimit.dispose();
    _deckReviewLimit.dispose();
    _todayNewLimit.dispose();
    _todayReviewLimit.dispose();
    _questionSeconds.dispose();
    _answerSeconds.dispose();
    _manualFsrsParameters.dispose();
    _fsrsParamSearch.dispose();
    _presetFsrsDesiredRetention?.dispose();
    _deckFsrsDesiredRetention?.dispose();
    _manualFsrsParametersFocus.dispose();
    super.dispose();
  }

  Future<void> _requestClose() async {
    if (_fsrsHealthCheckSaving || _presetRenameBusy) return;
    if (!_hasDraftChanges) {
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
            child: Text(strings.deckPickerCancel),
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

  Future<void> _persistFsrsHealthCheck(bool enabled) async {
    final persist = widget.onFsrsHealthCheckChanged;
    if (persist == null ||
        _presetMutationBlocked ||
        _fsrsHealthCheckSaving ||
        _saving ||
        _optimizing ||
        _computingParameters ||
        _evaluatingLegacyParameters) {
      return;
    }
    setState(() {
      _fsrsHealthCheckDirty = true;
      _fsrsHealthCheckSaving = true;
      _fsrsHealthCheckError = null;
    });
    try {
      await persist(enabled);
      if (mounted) {
        setState(() {
          _fsrsHealthCheckDirty = false;
          _fsrsHealthCheckSaving = false;
        });
      }
    } on Object {
      if (mounted) {
        setState(() {
          _fsrsHealthCheckSaving = false;
          _fsrsHealthCheckError = AppLocalizations.of(context)!
              .deckOptionsFsrsHealthCheckSaveFailed;
        });
      }
    }
  }

  Future<void> _save({bool optimize = false}) async {
    if (!_optionsOwnerCurrent ||
        _presetMutationBlocked ||
        _saving ||
        _optimizing ||
        _computingParameters ||
        _evaluatingLegacyParameters ||
        _fsrsHealthCheckSaving) {
      return;
    }
    final loadedDailyLimits = _savedDeckDailyLimitOverrides;
    final currentCollectionDay =
        widget.currentCollectionDay?.call() ?? loadedDailyLimits.collectionDay;
    if (loadedDailyLimits.collectionDay != null &&
        currentCollectionDay != null &&
        loadedDailyLimits.collectionDay != currentCollectionDay) {
      if (_todayNewLimitEditedOnDay != currentCollectionDay) {
        _todayNewLimit.clear();
      }
      if (_todayReviewLimitEditedOnDay != currentCollectionDay) {
        _todayReviewLimit.clear();
      }
    }
    if (!_relearningStepsInputValid) {
      setState(
        () =>
            _error = AppLocalizations.of(context)!
                .deckOptionsRelearningStepsInvalid,
      );
      return;
    }
    final savingFsrsParameters = _hasFsrsParameterDraft;
    final savingFsrsParamSearch =
        _fsrsParamSearch.text != _savedFsrsParamSearch;
    final ignoreBeforeDate = _ignoreBeforeDate.text.trim() == '1970-01-01'
        ? ''
        : _ignoreBeforeDate.text.trim();
    final savingIgnoreBeforeDate = ignoreBeforeDate != _savedIgnoreBeforeDate;
    final savingCardStateCustomizer =
        _cardStateCustomizer.text != _savedCardStateCustomizer;
    final fsrsParametersToSave = _fsrsParametersToSave;
    final savingDesiredRetention = _presetDesiredRetentionChanged;
    final savingHistoricalRetention = _historicalRetentionChanged;
    final savingDeckDesiredRetention = _deckDesiredRetentionChanged;
    final desiredRetentionToSave = _desiredRetentionToSave;
    final historicalRetentionToSave = _historicalRetentionToSave;
    final deckDesiredRetentionToSave = _deckDesiredRetentionToSave;
    if (savingHistoricalRetention && historicalRetentionToSave == null) {
      setState(
        () =>
            _error = AppLocalizations.of(context)!
                .deckOptionsHistoricalRetentionInvalid,
      );
      return;
    }
    if ((savingDesiredRetention && desiredRetentionToSave == null) ||
        (savingDeckDesiredRetention && !_deckRetentionInputValid)) {
      setState(
        () =>
            _error = AppLocalizations.of(context)!
                .deckOptionsFsrsDesiredRetentionInvalid,
      );
      return;
    }
    if (_hasManualFsrsDraft && fsrsParametersToSave == null) {
      final strings = AppLocalizations.of(context)!;
      final text = _manualFsrsParameters.text.trim();
      final parts = text.isEmpty ? <String>[] : text.split(',');
      final hasValidLength = _validFsrsParameterCounts.contains(parts.length);
      final hasInvalidNumber = parts.any((part) {
        final value = double.tryParse(part.trim());
        return value == null ||
            !value.isFinite ||
            !_normalizeFsrsParameter(value).isFinite;
      });
      setState(
        () => _error = hasValidLength && hasInvalidNumber
            ? strings.deckOptionsFsrsInvalidValues
            : strings.deckOptionsFsrsInvalidLength,
      );
      return;
    }
    final newPerDay = int.tryParse(_newLimit.text);
    final reviewsPerDay = int.tryParse(_reviewLimit.text);
    final deckNewLimit = _parseOptionalDailyLimit(_deckNewLimit.text);
    final deckReviewLimit = _parseOptionalDailyLimit(_deckReviewLimit.text);
    final todayNewLimit = _parseOptionalDailyLimit(_todayNewLimit.text);
    final todayReviewLimit = _parseOptionalDailyLimit(_todayReviewLimit.text);
    final dailyOverridesValid =
        _validOptionalDailyLimit(_deckNewLimit.text, deckNewLimit) &&
        _validOptionalDailyLimit(_deckReviewLimit.text, deckReviewLimit) &&
        _validOptionalDailyLimit(_todayNewLimit.text, todayNewLimit) &&
        _validOptionalDailyLimit(_todayReviewLimit.text, todayReviewLimit);
    final graduatingIntervalGood = int.tryParse(_graduatingIntervalGood.text);
    final graduatingIntervalEasy = int.tryParse(_graduatingIntervalEasy.text);
    final minimumLapseInterval = int.tryParse(_minimumLapseInterval.text);
    final leechThreshold = int.tryParse(_leechThreshold.text);
    final maximumReviewInterval = int.tryParse(_maximumReviewInterval.text);
    final initialEase = double.tryParse(_initialEase.text);
    final easyMultiplier = double.tryParse(_easyMultiplier.text);
    final intervalMultiplier = double.tryParse(_intervalMultiplier.text);
    final hardMultiplier = double.tryParse(_hardMultiplier.text);
    final lapseMultiplier = double.tryParse(_lapseMultiplier.text);
    final secondsToShowQuestion = double.tryParse(_questionSeconds.text);
    final secondsToShowAnswer = double.tryParse(_answerSeconds.text);
    final capAnswerTimeToSecs = int.tryParse(_capAnswerTimeToSecs.text);
    if (capAnswerTimeToSecs == null ||
        capAnswerTimeToSecs < 1 ||
        capAnswerTimeToSecs > 7200) {
      setState(
        () =>
            _error = AppLocalizations.of(context)!
                .deckOptionsMaximumAnswerSecondsInvalid,
      );
      return;
    }
    if (newPerDay == null ||
        reviewsPerDay == null ||
        newPerDay < 0 ||
        newPerDay > 9999 ||
        reviewsPerDay < 0 ||
        reviewsPerDay > 9999 ||
        !dailyOverridesValid ||
        (!_fsrsEnabled &&
            ((graduatingIntervalGood != _savedGraduatingIntervalGood &&
                    (graduatingIntervalGood == null ||
                        graduatingIntervalGood < 0 ||
                        graduatingIntervalGood > 9999)) ||
                (graduatingIntervalEasy != _savedGraduatingIntervalEasy &&
                    (graduatingIntervalEasy == null ||
                        graduatingIntervalEasy < 0 ||
                        graduatingIntervalEasy > 9999)) ||
                (minimumLapseInterval != _savedMinimumLapseInterval &&
                    (minimumLapseInterval == null ||
                        minimumLapseInterval < 1 ||
                        minimumLapseInterval > 9999)))) ||
        (maximumReviewInterval != _savedMaximumReviewInterval &&
            (maximumReviewInterval == null ||
                maximumReviewInterval < 1 ||
                maximumReviewInterval > 36500)) ||
        (!_fsrsEnabled &&
            ((initialEase != _savedInitialEase &&
                    (initialEase == null ||
                        !initialEase.isFinite ||
                        initialEase < 1.31 ||
                        initialEase > 5)) ||
                (easyMultiplier != _savedEasyMultiplier &&
                    (easyMultiplier == null ||
                        !easyMultiplier.isFinite ||
                        easyMultiplier < 1 ||
                        easyMultiplier > 5)) ||
                (intervalMultiplier != _savedIntervalMultiplier &&
                    (intervalMultiplier == null ||
                        !intervalMultiplier.isFinite ||
                        intervalMultiplier < 0.5 ||
                        intervalMultiplier > 2)) ||
                (hardMultiplier != _savedHardMultiplier &&
                    (hardMultiplier == null ||
                        !hardMultiplier.isFinite ||
                        hardMultiplier < 0.5 ||
                        hardMultiplier > 1.3)) ||
                (lapseMultiplier != _savedLapseMultiplier &&
                    (lapseMultiplier == null ||
                        !lapseMultiplier.isFinite ||
                        lapseMultiplier < 0 ||
                        lapseMultiplier > 1)))) ||
        (leechThreshold != _savedLeechThreshold &&
            (leechThreshold == null ||
                leechThreshold < 1 ||
                leechThreshold > 9999)) ||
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
    if (optimize && widget.onSaveAndOptimize == null) return;
    if (savingCardStateCustomizer &&
        widget.onCardStateCustomizerChanged == null) {
      setState(
        () => _error = AppLocalizations.of(context)!.deckOptionsSaveFailed,
      );
      return;
    }
    setState(() {
      _saving = !optimize;
      _optimizing = optimize;
      _cancelOptimizationRequested = false;
      _optimizationProgress = null;
      _optimizationStatus = null;
      _error = null;
    });
    try {
      final autoAdvance = DeckAutoAdvanceOptions(
        questionAction: _questionAction,
        answerAction: _answerAction,
        secondsToShowQuestion: secondsToShowQuestion,
        secondsToShowAnswer: secondsToShowAnswer,
        waitForAudio: _waitForAudio,
        timerOptions: DeckTimerOptions(
          capAnswerTimeToSecs: capAnswerTimeToSecs,
          showTimer: _showTimer,
          stopTimerOnAnswer: _stopTimerOnAnswer,
        ),
        deckDailyLimitOverrides: _deckDailyLimitOverridesChanged
            ? DeckDailyLimitOverrides(
                newLimit: deckNewLimit,
                reviewLimit: deckReviewLimit,
                newLimitToday: todayNewLimit,
                reviewLimitToday: todayReviewLimit,
                collectionDay: currentCollectionDay,
              )
            : null,
      );
      widget.onCollectionSettingsChanged?.call(
        DeckOptionsCollectionSettings(
          newCardsIgnoreReviewLimit: _newCardsIgnoreReviewLimit,
          applyAllParentLimits: _applyAllParentLimits,
          fsrsEnabled: _fsrsEnabled,
        ),
      );
      if (optimize) {
        if (savingCardStateCustomizer) {
          widget.onCardStateCustomizerChanged?.call(_cardStateCustomizer.text);
        }
        await widget.onSaveAndOptimize!(
          newPerDay,
          reviewsPerDay,
          autoAdvance,
          fsrsParameters: savingFsrsParameters ? fsrsParametersToSave : null,
          fsrsParamSearch: savingFsrsParamSearch ? _fsrsParamSearch.text : null,
          ignoreRevlogsBeforeDate: savingIgnoreBeforeDate
              ? ignoreBeforeDate
              : null,
          desiredRetention: savingDesiredRetention
              ? desiredRetentionToSave
              : null,
          historicalRetention: savingHistoricalRetention
              ? historicalRetentionToSave
              : null,
          updateDeckDesiredRetention: savingDeckDesiredRetention,
          deckDesiredRetention: savingDeckDesiredRetention
              ? deckDesiredRetentionToSave
              : null,
          fsrsReschedule: _fsrsReschedule,
          easyDaysPercentages: List<double>.of(_easyDays),
          learnSteps: _learningSteps.text == _savedLearningSteps
              ? null
              : stringToSteps(_learningSteps.text),
          newCardInsertOrder: _newCardInsertOrder == _savedNewCardInsertOrder
              ? null
              : _newCardInsertOrder,
          newCardGatherPriority:
              _newCardGatherPriority == _savedNewCardGatherPriority
              ? null
              : _newCardGatherPriority,
          newCardSortOrder: _newCardSortOrder == _savedNewCardSortOrder
              ? null
              : _newCardSortOrder,
          newMix: _newMix == _savedNewMix ? null : _newMix,
          interdayLearningMix: _interdayLearningMix == _savedInterdayLearningMix
              ? null
              : _interdayLearningMix,
          reviewOrder: _reviewOrder == _savedReviewOrder ? null : _reviewOrder,
          graduatingIntervalGood:
              !_fsrsEnabled &&
                  graduatingIntervalGood != _savedGraduatingIntervalGood
              ? graduatingIntervalGood
              : null,
          graduatingIntervalEasy:
              !_fsrsEnabled &&
                  graduatingIntervalEasy != _savedGraduatingIntervalEasy
              ? graduatingIntervalEasy
              : null,
          maximumReviewInterval:
              maximumReviewInterval != _savedMaximumReviewInterval
              ? maximumReviewInterval
              : null,
          initialEase: !_fsrsEnabled && initialEase != _savedInitialEase
              ? initialEase
              : null,
          easyMultiplier:
              !_fsrsEnabled && easyMultiplier != _savedEasyMultiplier
              ? easyMultiplier
              : null,
          intervalMultiplier:
              !_fsrsEnabled && intervalMultiplier != _savedIntervalMultiplier
              ? intervalMultiplier
              : null,
          hardMultiplier:
              !_fsrsEnabled && hardMultiplier != _savedHardMultiplier
              ? hardMultiplier
              : null,
          lapseMultiplier:
              !_fsrsEnabled && lapseMultiplier != _savedLapseMultiplier
              ? lapseMultiplier
              : null,
          buryNew: _buryNew != _savedBuryNew ? _buryNew : null,
          buryReviews: _buryReviews != _savedBuryReviews ? _buryReviews : null,
          buryInterdayLearning:
              _buryInterdayLearning != _savedBuryInterdayLearning
              ? _buryInterdayLearning
              : null,
          disableAutoplay: _disableAutoplay != _savedDisableAutoplay
              ? _disableAutoplay
              : null,
          skipQuestionWhenReplayingAnswer:
              _skipQuestionWhenReplayingAnswer !=
                  _savedSkipQuestionWhenReplayingAnswer
              ? _skipQuestionWhenReplayingAnswer
              : null,
          relearnSteps: _relearningSteps.text == _savedRelearningSteps
              ? null
              : stringToSteps(_relearningSteps.text),
          minimumLapseInterval:
              !_fsrsEnabled &&
                  minimumLapseInterval != _savedMinimumLapseInterval
              ? minimumLapseInterval
              : null,
          leechThreshold: leechThreshold != _savedLeechThreshold
              ? leechThreshold
              : null,
          leechAction: _leechAction != _savedLeechAction ? _leechAction : null,
          onProgress: (progress) {
            if (!mounted || _cancelOptimizationRequested) return;
            setState(() => _optimizationProgress = progress);
          },
          shouldAbort: () => _cancelOptimizationRequested,
        );
        final optimizedCollectionDay =
            widget.currentCollectionDay?.call() ?? currentCollectionDay;
        if (mounted &&
            currentCollectionDay != null &&
            optimizedCollectionDay != null &&
            currentCollectionDay != optimizedCollectionDay &&
            (todayNewLimit != null || todayReviewLimit != null)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.deckOptionsTodayLimitsNotSaved,
              ),
            ),
          );
        }
        if (!mounted) return;
        Navigator.of(context).pop();
        widget.onOptimized?.call();
        return;
      }
      if (savingCardStateCustomizer) {
        widget.onCardStateCustomizerChanged?.call(_cardStateCustomizer.text);
      }
      widget.onCollectionSettingsChanged?.call(
        DeckOptionsCollectionSettings(
          newCardsIgnoreReviewLimit: _newCardsIgnoreReviewLimit,
          applyAllParentLimits: _applyAllParentLimits,
          fsrsEnabled: _fsrsEnabled,
        ),
      );
      await widget.onSave(
        newPerDay,
        reviewsPerDay,
        autoAdvance,
        fsrsParameters: savingFsrsParameters ? fsrsParametersToSave : null,
        fsrsParamSearch: savingFsrsParamSearch ? _fsrsParamSearch.text : null,
        ignoreRevlogsBeforeDate: savingIgnoreBeforeDate
            ? ignoreBeforeDate
            : null,
        desiredRetention: savingDesiredRetention
            ? desiredRetentionToSave
            : null,
        historicalRetention: savingHistoricalRetention
            ? historicalRetentionToSave
            : null,
        updateDeckDesiredRetention: savingDeckDesiredRetention,
        deckDesiredRetention: savingDeckDesiredRetention
            ? deckDesiredRetentionToSave
            : null,
        fsrsReschedule: _fsrsReschedule,
        easyDaysPercentages: List<double>.of(_easyDays),
        learnSteps: _learningSteps.text == _savedLearningSteps
            ? null
            : stringToSteps(_learningSteps.text),
        newCardInsertOrder: _newCardInsertOrder == _savedNewCardInsertOrder
            ? null
            : _newCardInsertOrder,
        newCardGatherPriority:
            _newCardGatherPriority == _savedNewCardGatherPriority
            ? null
            : _newCardGatherPriority,
        newCardSortOrder: _newCardSortOrder == _savedNewCardSortOrder
            ? null
            : _newCardSortOrder,
        newMix: _newMix == _savedNewMix ? null : _newMix,
        interdayLearningMix: _interdayLearningMix == _savedInterdayLearningMix
            ? null
            : _interdayLearningMix,
        reviewOrder: _reviewOrder == _savedReviewOrder ? null : _reviewOrder,
        graduatingIntervalGood:
            !_fsrsEnabled &&
                graduatingIntervalGood != _savedGraduatingIntervalGood
            ? graduatingIntervalGood
            : null,
        graduatingIntervalEasy:
            !_fsrsEnabled &&
                graduatingIntervalEasy != _savedGraduatingIntervalEasy
            ? graduatingIntervalEasy
            : null,
        maximumReviewInterval:
            maximumReviewInterval != _savedMaximumReviewInterval
            ? maximumReviewInterval
            : null,
        initialEase: !_fsrsEnabled && initialEase != _savedInitialEase
            ? initialEase
            : null,
        easyMultiplier: !_fsrsEnabled && easyMultiplier != _savedEasyMultiplier
            ? easyMultiplier
            : null,
        intervalMultiplier:
            !_fsrsEnabled && intervalMultiplier != _savedIntervalMultiplier
            ? intervalMultiplier
            : null,
        hardMultiplier: !_fsrsEnabled && hardMultiplier != _savedHardMultiplier
            ? hardMultiplier
            : null,
        lapseMultiplier:
            !_fsrsEnabled && lapseMultiplier != _savedLapseMultiplier
            ? lapseMultiplier
            : null,
        buryNew: _buryNew != _savedBuryNew ? _buryNew : null,
        buryReviews: _buryReviews != _savedBuryReviews ? _buryReviews : null,
        buryInterdayLearning:
            _buryInterdayLearning != _savedBuryInterdayLearning
            ? _buryInterdayLearning
            : null,
        disableAutoplay: _disableAutoplay != _savedDisableAutoplay
            ? _disableAutoplay
            : null,
        skipQuestionWhenReplayingAnswer:
            _skipQuestionWhenReplayingAnswer !=
                _savedSkipQuestionWhenReplayingAnswer
            ? _skipQuestionWhenReplayingAnswer
            : null,
        relearnSteps: _relearningSteps.text == _savedRelearningSteps
            ? null
            : stringToSteps(_relearningSteps.text),
        minimumLapseInterval:
            !_fsrsEnabled && minimumLapseInterval != _savedMinimumLapseInterval
            ? minimumLapseInterval
            : null,
        leechThreshold: leechThreshold != _savedLeechThreshold
            ? leechThreshold
            : null,
        leechAction: _leechAction != _savedLeechAction ? _leechAction : null,
      );
      final savedCollectionDay =
          widget.currentCollectionDay?.call() ?? currentCollectionDay;
      final todayLimitsWereDropped =
          currentCollectionDay != null &&
          savedCollectionDay != null &&
          currentCollectionDay != savedCollectionDay;
      final savedTodayNewLimit = todayLimitsWereDropped ? null : todayNewLimit;
      final savedTodayReviewLimit = todayLimitsWereDropped
          ? null
          : todayReviewLimit;
      List<double>? persistedFsrsParameters;
      var fsrsReloadFailed = false;
      if (savingFsrsParameters) {
        try {
          persistedFsrsParameters = await widget.onReloadFsrsParameters?.call();
        } on Object {
          fsrsReloadFailed = true;
        }
      }
      if (mounted) {
        if (savingDesiredRetention) {
          _savedFsrsDesiredRetention = desiredRetentionToSave;
          _presetFsrsDesiredRetention!.text = _renderDesiredRetention(
            desiredRetentionToSave!,
          );
        }
        if (savingDeckDesiredRetention) {
          _savedDeckFsrsDesiredRetention = deckDesiredRetentionToSave;
          _deckFsrsDesiredRetention!.text = deckDesiredRetentionToSave == null
              ? ''
              : _renderDesiredRetention(deckDesiredRetentionToSave);
        }
        setState(() {
          _savedNewPerDay = newPerDay;
          _savedReviewsPerDay = reviewsPerDay;
          _savedFsrsEnabled = _fsrsEnabled;
          _savedNewCardsIgnoreReviewLimit = _newCardsIgnoreReviewLimit;
          _savedApplyAllParentLimits = _applyAllParentLimits;
          if (_deckDailyLimitOverridesChanged) {
            _savedDeckDailyLimitOverrides = DeckDailyLimitOverrides(
              newLimit: deckNewLimit,
              reviewLimit: deckReviewLimit,
              newLimitToday: savedTodayNewLimit,
              reviewLimitToday: savedTodayReviewLimit,
              collectionDay: savedCollectionDay,
            );
            _deckNewLimit.text = deckNewLimit?.toString() ?? '';
            _deckReviewLimit.text = deckReviewLimit?.toString() ?? '';
            _todayNewLimit.text = savedTodayNewLimit?.toString() ?? '';
            _todayReviewLimit.text = savedTodayReviewLimit?.toString() ?? '';
          }
          _savedEasyDays = List<double>.of(_easyDays);
          _savedLearningSteps = stepsToString(
            stringToSteps(_learningSteps.text),
          );
          _learningSteps.text = _savedLearningSteps;
          if (!_fsrsEnabled) {
            _savedGraduatingIntervalGood = graduatingIntervalGood!;
            _savedGraduatingIntervalEasy = graduatingIntervalEasy!;
          }
          _savedNewCardInsertOrder = _newCardInsertOrder;
          _savedNewCardGatherPriority = _newCardGatherPriority;
          _savedNewCardSortOrder = _newCardSortOrder;
          _savedNewMix = _newMix;
          _savedInterdayLearningMix = _interdayLearningMix;
          _savedReviewOrder = _reviewOrder;
          _savedBuryNew = _buryNew;
          _savedBuryReviews = _buryReviews;
          _savedBuryInterdayLearning = _buryInterdayLearning;
          _savedDisableAutoplay = _disableAutoplay;
          _savedSkipQuestionWhenReplayingAnswer =
              _skipQuestionWhenReplayingAnswer;
          _savedCapAnswerTimeToSecs = capAnswerTimeToSecs;
          _savedShowTimer = _showTimer;
          _savedStopTimerOnAnswer = _stopTimerOnAnswer;
          _savedRelearningSteps = stepsToString(
            stringToSteps(_relearningSteps.text),
          );
          _relearningSteps.text = _savedRelearningSteps;
          if (!_fsrsEnabled) {
            _savedMinimumLapseInterval = minimumLapseInterval!;
          }
          _savedLeechThreshold = leechThreshold!;
          _savedMaximumReviewInterval = maximumReviewInterval!;
          if (savingHistoricalRetention) {
            _savedHistoricalRetention = historicalRetentionToSave!;
            _historicalRetention.text = _renderHistoricalRetention(
              historicalRetentionToSave,
            );
          }
          if (savingIgnoreBeforeDate) {
            _savedIgnoreBeforeDate = ignoreBeforeDate;
            _ignoreBeforeDate.text = ignoreBeforeDate.isEmpty
                ? '1970-01-01'
                : ignoreBeforeDate;
          }
          if (savingCardStateCustomizer) {
            _savedCardStateCustomizer = _cardStateCustomizer.text;
          }
          if (!_fsrsEnabled) {
            _savedInitialEase = initialEase!;
            _savedEasyMultiplier = easyMultiplier!;
            _savedIntervalMultiplier = intervalMultiplier!;
            _savedHardMultiplier = hardMultiplier!;
            _savedLapseMultiplier = lapseMultiplier!;
          }
          _savedLeechAction = _leechAction;
          _savedAutoAdvance = autoAdvance;
          _fsrsReschedule = false;
          if (savingFsrsParamSearch) {
            _savedFsrsParamSearch = _fsrsParamSearch.text;
          }
          if (persistedFsrsParameters != null) {
            _savedFsrsParameters = List<double>.of(persistedFsrsParameters);
          } else if (savingFsrsParameters) {
            _savedFsrsParameters = List<double>.of(fsrsParametersToSave!);
          }
          if (savingFsrsParameters) {
            _computedFsrsParameters = null;
            _setManualFsrsParameters(_savedFsrsParameters);
          }
          _saving = false;
          _error = fsrsReloadFailed
              ? AppLocalizations.of(context)!
                    .deckOptionsSavedButFsrsReloadFailed
              : null;
        });
        widget.onSaved?.call();
      }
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
          _saving = false;
          _optimizing = false;
          _error = optimize
              ? AppLocalizations.of(context)!.deckOptionsFsrsOptimizeFailed
              : AppLocalizations.of(context)!.deckOptionsSaveFailed;
        });
      }
    }
  }

  void _onManualFsrsEditingActivation() {
    if (_manualFsrsEditingUnlocked) return;
    _manualFsrsUnlockTapCount++;
    _manualFsrsUnlockTimer?.cancel();
    if (_manualFsrsUnlockTapCount == 3) {
      setState(() {
        _manualFsrsEditingUnlocked = true;
        _manualFsrsUnlockTapCount = 0;
        _error = null;
      });
      _manualFsrsParametersFocus.requestFocus();
      return;
    }
    _manualFsrsUnlockTimer = Timer(const Duration(milliseconds: 500), () {
      _manualFsrsUnlockTapCount = 0;
    });
  }

  Widget _advancedNumberRow({
    required TextEditingController controller,
    required String keyName,
    required String label,
    required String help,
    required String revertLabel,
    required String defaultValue,
    required bool enabled,
    bool decimal = true,
    String? suffix,
  }) => Row(
    children: [
      Expanded(
        child: TextField(
          key: ValueKey(keyName),
          controller: controller,
          enabled: enabled,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          decoration: InputDecoration(
            labelText: label,
            helperText: help,
            suffixText: suffix,
          ),
          onChanged: (_) => setState(() => _error = null),
        ),
      ),
      IconButton(
        tooltip: revertLabel,
        onPressed: enabled
            ? () => setState(() => controller.text = defaultValue)
            : null,
        icon: const Icon(Icons.restart_alt),
      ),
    ],
  );

  Widget _graduatingIntervalRow({
    required TextEditingController controller,
    required String keyName,
    required String revertKeyName,
    required String label,
    required int defaultValue,
    required bool enabled,
  }) {
    final strings = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: ValueKey(keyName),
            controller: controller,
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: false),
            decoration: InputDecoration(labelText: label),
          ),
        ),
        IconButton(
          key: ValueKey(revertKeyName),
          tooltip: strings.deckOptionsGraduatingIntervalRevert,
          onPressed: enabled
              ? () => setState(() => controller.text = defaultValue.toString())
              : null,
          icon: const Icon(Icons.restart_alt),
        ),
      ],
    );
  }

  Widget _lapseIntegerRow({
    required TextEditingController controller,
    required String keyName,
    required String revertKeyName,
    required String label,
    required int defaultValue,
  }) {
    final strings = AppLocalizations.of(context)!;
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: ValueKey(keyName),
            controller: controller,
            enabled: !_saving && !_optimizing,
            keyboardType: const TextInputType.numberWithOptions(decimal: false),
            decoration: InputDecoration(labelText: label),
          ),
        ),
        IconButton(
          key: ValueKey(revertKeyName),
          tooltip: strings.deckOptionsLapseSettingsRevert,
          onPressed: _saving || _optimizing
              ? null
              : () => setState(() => controller.text = defaultValue.toString()),
          icon: const Icon(Icons.restart_alt),
        ),
      ],
    );
  }

  Widget _displayOrderSelector({
    required String keyName,
    required String label,
    required int value,
    required int defaultValue,
    required List<(int, String)> choices,
    required ValueChanged<int> onChanged,
    Set<int> disabledValues = const {},
    String? unavailableLabel,
  }) {
    final strings = AppLocalizations.of(context)!;
    final choiceValues = choices.map((choice) => choice.$1).toSet();
    final items = <DropdownMenuItem<int>>[
      if (!choiceValues.contains(value))
        DropdownMenuItem(
          value: value,
          enabled: false,
          child: Text(
            unavailableLabel ?? strings.deckOptionsUnknownDisplayOrder(value),
          ),
        ),
      ...choices.map(
        (choice) => DropdownMenuItem(
          value: choice.$1,
          enabled: !disabledValues.contains(choice.$1),
          child: Text(choice.$2),
        ),
      ),
    ];
    return Row(
      key: ValueKey('$keyName:$value'),
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            key: ValueKey(keyName),
            initialValue: value,
            isExpanded: true,
            decoration: InputDecoration(labelText: label),
            items: items,
            onChanged: _saving || _optimizing || _computingParameters
                ? null
                : (selected) {
                    if (selected != null) onChanged(selected);
                  },
          ),
        ),
        IconButton(
          key: ValueKey('$keyName-revert'),
          tooltip: strings.deckOptionsLapseSettingsRevert,
          onPressed: _saving || _optimizing || _computingParameters
              ? null
              : () => onChanged(defaultValue),
          icon: const Icon(Icons.restart_alt),
        ),
      ],
    );
  }

  String _reviewOrderLabel(int value) {
    final strings = AppLocalizations.of(context)!;
    final order = DeckConfig_Config_ReviewCardOrder.valueOf(value);
    return switch (order) {
      DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DAY =>
        strings.deckOptionsReviewDueDateThenRandom,
      DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DAY_THEN_DECK =>
        strings.deckOptionsReviewDueDateThenDeck,
      DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_DECK_THEN_DAY =>
        strings.deckOptionsReviewDeckThenDueDate,
      DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_INTERVALS_ASCENDING =>
        strings.deckOptionsReviewIntervalsAscending,
      DeckConfig_Config_ReviewCardOrder
          .REVIEW_CARD_ORDER_INTERVALS_DESCENDING =>
        strings.deckOptionsReviewIntervalsDescending,
      DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_EASE_ASCENDING =>
        _fsrsEnabled
            ? strings.deckOptionsReviewDifficultyDifficultFirst
            : strings.deckOptionsReviewEaseAscending,
      DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_EASE_DESCENDING =>
        _fsrsEnabled
            ? strings.deckOptionsReviewDifficultyEasyFirst
            : strings.deckOptionsReviewEaseDescending,
      DeckConfig_Config_ReviewCardOrder
          .REVIEW_CARD_ORDER_RETRIEVABILITY_ASCENDING =>
        strings.deckOptionsReviewRetrievabilityAscending,
      DeckConfig_Config_ReviewCardOrder
          .REVIEW_CARD_ORDER_RETRIEVABILITY_DESCENDING =>
        strings.deckOptionsReviewRetrievabilityDescending,
      DeckConfig_Config_ReviewCardOrder
          .REVIEW_CARD_ORDER_RELATIVE_OVERDUENESS =>
        strings.deckOptionsReviewRelativeOverdueness,
      DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_RANDOM =>
        strings.deckOptionsReviewRandom,
      DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_ADDED =>
        strings.deckOptionsReviewAdded,
      DeckConfig_Config_ReviewCardOrder.REVIEW_CARD_ORDER_REVERSE_ADDED =>
        strings.deckOptionsReviewReverseAdded,
      _ => strings.deckOptionsUnknownDisplayOrder(value),
    };
  }

  void _setManualFsrsParameters(List<double> parameters) {
    _syncingManualFsrsParameters = true;
    try {
      _manualFsrsParameters.text = _renderFsrsParameters(parameters);
    } finally {
      _syncingManualFsrsParameters = false;
    }
  }

  void _manualFsrsInputChanged() {
    if (_syncingManualFsrsParameters) return;
    setState(() {
      _computedFsrsParameters = null;
      _error = null;
    });
  }

  Future<void> _optimize() async {
    final optimize = widget.onOptimize;
    if (optimize == null ||
        _presetMutationBlocked ||
        !_optionsOwnerCurrent ||
        _saving ||
        _optimizing ||
        _computingParameters ||
        _evaluatingLegacyParameters ||
        _fsrsHealthCheckDirty ||
        _hasDraftChanges) {
      return;
    }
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
          if (!mounted || _cancelOptimizationRequested) return;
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

  Future<void> _launchFsrsSimulator(bool workload) async {
    final request = widget.fsrsSimulatorRequest;
    final simulateReview = widget.onSimulateFsrsReview;
    final simulateWorkload = widget.onSimulateFsrsWorkload;
    if (request == null || simulateReview == null || simulateWorkload == null) {
      return;
    }
    if (_hasFsrsParameterDraft) {
      final strings = AppLocalizations.of(context)!;
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.fsrsSimulatorUnsavedTitle),
          content: Text(strings.fsrsSimulatorUnsavedMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.deckPickerCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.fsrsSimulatorContinue),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) {
        return;
      }
    }
    final effectiveRetention = _showDeckDesiredRetention
        ? (_deckDesiredRetentionToSave ?? _desiredRetentionToSave)
        : _desiredRetentionToSave;
    final effectiveDeckRetention = request.desiredRetention;
    final startingRequest = request.deepCopy()
      ..newLimit = int.tryParse(_newLimit.text) ?? request.newLimit
      ..reviewLimit = int.tryParse(_reviewLimit.text) ?? request.reviewLimit;
    if (effectiveRetention != null) {
      startingRequest.desiredRetention = effectiveRetention;
    }
    await showDialog<void>(
      context: context,
      builder: (_) => FsrsSimulatorDialog(
        request: startingRequest,
        initialWorkload: workload,
        onSimulateReview: simulateReview,
        onSimulateWorkload: simulateWorkload,
        onComputeOptimalRetention: widget.onComputeOptimalRetention,
        effectiveDesiredRetention: effectiveDeckRetention,
        onUseOptions: (request) {
          setState(() {
            _newLimit.text = '${request.newLimit}';
            _reviewLimit.text = '${request.reviewLimit}';
            if (_activeFsrsDesiredRetention != null) {
              _activeFsrsDesiredRetention!.text =
                  (request.desiredRetention * 100).toStringAsFixed(1);
            }
            _error = null;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final easyDayNames = [
      strings.deckOptionsEasyDayMonday,
      strings.deckOptionsEasyDayTuesday,
      strings.deckOptionsEasyDayWednesday,
      strings.deckOptionsEasyDayThursday,
      strings.deckOptionsEasyDayFriday,
      strings.deckOptionsEasyDaySaturday,
      strings.deckOptionsEasyDaySunday,
    ];
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _evaluatingLegacyParameters) {
          setState(() {
            _cancelLegacyEvaluationRequested = true;
            _legacyEvaluationStatus = AppLocalizations.of(context)!
                .deckOptionsFsrsLegacyCancelling;
          });
        } else if (!didPop &&
            !_saving &&
            !_optimizing &&
            !_computingParameters &&
            !_fsrsHealthCheckSaving) {
          _requestClose();
        }
      },
      child: AlertDialog(
        scrollable: true,
        title: Text('${strings.deckOptions}: ${widget.deckName}'),
        content: SizedBox(
          width: 480,
          child: SingleChildScrollView(
            key: const ValueKey('deck-options-content-scroll'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.presetAssociation case final source?)
                  _PresetAssociationPanel(
                    source: source,
                    canRename: _canBeginPresetRename,
                    beginRename: _beginPresetRename,
                    endRename: _endPresetRename,
                  ),
                SwitchListTile(
                  key: const ValueKey('deck-fsrs-enabled'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text('FSRS'),
                  value: _fsrsEnabled,
                  onChanged: _saving || _optimizing || _computingParameters
                      ? null
                      : (value) => setState(() {
                          _fsrsEnabled = value;
                          _error = null;
                        }),
                ),
                if (_fsrsEnabled &&
                    widget.fsrsSimulatorRequest != null &&
                    widget.onSimulateFsrsReview != null &&
                    widget.onSimulateFsrsWorkload != null) ...[
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed:
                            _saving || _optimizing || _computingParameters
                            ? null
                            : () => _launchFsrsSimulator(false),
                        icon: const Icon(Icons.insights_outlined),
                        label: Text(strings.fsrsSimulatorOpen),
                      ),
                      OutlinedButton.icon(
                        onPressed:
                            _saving || _optimizing || _computingParameters
                            ? null
                            : () => _launchFsrsSimulator(true),
                        icon: const Icon(Icons.compare_arrows),
                        label: Text(strings.fsrsSimulatorCompare),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  key: const ValueKey('deck-new-limit'),
                  controller: _newLimit,
                  enabled: !_saving && !_optimizing && !_computingParameters,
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
                  onChanged: _saving || _optimizing || _computingParameters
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
                  onChanged: _saving || _optimizing || _computingParameters
                      ? null
                      : (value) => setState(() {
                          _answerAction = value!;
                          _error = null;
                        }),
                ),
                TextField(
                  key: const ValueKey('deck-question-seconds'),
                  controller: _questionSeconds,
                  enabled: !_saving && !_optimizing && !_computingParameters,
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
                  enabled: !_saving && !_optimizing && !_computingParameters,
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
                  onChanged: _saving || _optimizing || _computingParameters
                      ? null
                      : (value) => setState(() {
                          _waitForAudio = value;
                          _error = null;
                        }),
                ),
                TextField(
                  key: const ValueKey('deck-review-limit'),
                  controller: _reviewLimit,
                  enabled: !_saving && !_optimizing && !_computingParameters,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsReviewLimit,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(strings.deckOptionsDeckLimitOverrides),
                ),
                TextField(
                  key: const ValueKey('deck-new-limit-override'),
                  controller: _deckNewLimit,
                  enabled: !_saving && !_optimizing && !_computingParameters,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsNewDeckLimit,
                  ),
                ),
                TextField(
                  key: const ValueKey('deck-review-limit-override'),
                  controller: _deckReviewLimit,
                  enabled: !_saving && !_optimizing && !_computingParameters,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsReviewDeckLimit,
                  ),
                ),
                TextField(
                  key: const ValueKey('deck-new-limit-today-override'),
                  controller: _todayNewLimit,
                  enabled: !_saving && !_optimizing && !_computingParameters,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsNewTodayLimit,
                  ),
                ),
                TextField(
                  key: const ValueKey('deck-review-limit-today-override'),
                  controller: _todayReviewLimit,
                  enabled: !_saving && !_optimizing && !_computingParameters,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsReviewTodayLimit,
                  ),
                ),
                SwitchListTile(
                  key: const ValueKey('deck-new-cards-ignore-review-limit'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckOptionsNewCardsIgnoreReviewLimit),
                  value: _newCardsIgnoreReviewLimit,
                  onChanged: _saving || _optimizing || _computingParameters
                      ? null
                      : (value) => setState(() {
                          _newCardsIgnoreReviewLimit = value;
                          _error = null;
                        }),
                ),
                SwitchListTile(
                  key: const ValueKey('deck-apply-all-parent-limits'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckOptionsApplyAllParentLimits),
                  value: _applyAllParentLimits,
                  onChanged: _saving || _optimizing || _computingParameters
                      ? null
                      : (value) => setState(() {
                          _applyAllParentLimits = value;
                          _error = null;
                        }),
                ),
                if (widget.enableFsrsDesiredRetentionTabs) ...[
                  SwitchListTile(
                    key: const ValueKey('deck-fsrs-reschedule'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(strings.deckOptionsFsrsRescheduleOnChange),
                    subtitle: Text(strings.deckOptionsFsrsRescheduleWarning),
                    value: _fsrsReschedule,
                    onChanged: _saving || _optimizing || _computingParameters
                        ? null
                        : (value) => setState(() => _fsrsReschedule = value),
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<bool>(
                    key: const ValueKey('deck-fsrs-retention-scope'),
                    segments: [
                      ButtonSegment(
                        value: false,
                        label: Text(strings.deckOptionsFsrsPresetTab),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text(strings.deckOptionsFsrsThisDeckTab),
                      ),
                    ],
                    selected: {_showDeckDesiredRetention},
                    onSelectionChanged:
                        _saving || _optimizing || _computingParameters
                        ? null
                        : (selection) => setState(() {
                            _showDeckDesiredRetention = selection.single;
                            _error = null;
                          }),
                  ),
                ],
                if (_activeFsrsDesiredRetention case final retention?) ...[
                  const SizedBox(height: 16),
                  TextField(
                    key: const ValueKey('deck-fsrs-desired-retention'),
                    controller: retention,
                    enabled: !_saving && !_optimizing && !_computingParameters,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.eE+-]*')),
                    ],
                    decoration: InputDecoration(
                      labelText: strings.deckOptionsFsrsDesiredRetention,
                      suffixText: '%',
                    ),
                  ),
                ],
                if (widget.onComputeFsrsParameters != null) ...[
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('deck-fsrs-param-search'),
                    controller: _fsrsParamSearch,
                    enabled:
                        !_saving &&
                        !_optimizing &&
                        !_computingParameters &&
                        !_evaluatingLegacyParameters,
                    decoration: InputDecoration(
                      labelText: strings.deckOptionsFsrsParamSearch,
                      hintText: widget.fsrsParamSearchPlaceholder,
                    ),
                  ),
                ],
                if (widget.onFsrsHealthCheckChanged != null) ...[
                  const SizedBox(height: 16),
                  SwitchListTile(
                    key: const ValueKey('deck-fsrs-health-check'),
                    contentPadding: EdgeInsets.zero,
                    title: Text(strings.deckOptionsFsrsHealthCheck),
                    subtitle: Text(
                      strings.deckOptionsFsrsHealthCheckCollectionWide,
                    ),
                    value: _fsrsHealthCheckEnabled,
                    onChanged:
                        _presetMutationBlocked ||
                            _saving ||
                            _optimizing ||
                            _computingParameters ||
                            _fsrsHealthCheckSaving
                        ? null
                        : (value) {
                            if (_presetMutationBlocked ||
                                _saving ||
                                _optimizing ||
                                _computingParameters ||
                                _evaluatingLegacyParameters ||
                                _fsrsHealthCheckSaving) {
                              return;
                            }
                            setState(() {
                              _fsrsHealthCheckEnabled = value;
                              _fsrsHealthCheckDirty = true;
                              _fsrsHealthCheckError = null;
                            });
                            _persistFsrsHealthCheck(value);
                          },
                  ),
                  if (_fsrsHealthCheckSaving) const LinearProgressIndicator(),
                  if (_fsrsHealthCheckError != null) ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _fsrsHealthCheckError!,
                        key: const ValueKey('deck-fsrs-health-check-error'),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        key: const ValueKey('deck-fsrs-health-check-retry'),
                        onPressed:
                            _presetMutationBlocked || _fsrsHealthCheckSaving
                            ? null
                            : () => _persistFsrsHealthCheck(
                                _fsrsHealthCheckEnabled,
                              ),
                        child: Text(strings.deckOptionsFsrsHealthCheckRetry),
                      ),
                    ),
                  ],
                ],
                if (widget.onComputeFsrsParameters != null ||
                    widget.onEvaluateFsrsParametersLegacy != null) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextField(
                      key: const ValueKey('deck-fsrs-manual-parameters'),
                      controller: _manualFsrsParameters,
                      focusNode: _manualFsrsParametersFocus,
                      enabled:
                          _manualFsrsEditingUnlocked &&
                          !_saving &&
                          !_optimizing &&
                          !_computingParameters,
                      keyboardType: TextInputType.multiline,
                      minLines: 3,
                      maxLines: 6,
                      decoration: InputDecoration(
                        labelText: strings.deckOptionsFsrsParameters,
                        hintText: strings.deckOptionsFsrsParametersHint,
                        alignLabelWithHint: true,
                      ),
                    ),
                  ),
                  if (_manualFsrsEditingUnlocked) ...[
                    Semantics(
                      liveRegion: true,
                      label: strings.deckOptionsFsrsManualEditWarning,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          strings.deckOptionsFsrsManualEditWarning,
                          key: const ValueKey('deck-fsrs-manual-warning'),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        key: const ValueKey('deck-fsrs-relock-editing'),
                        onPressed: () => setState(() {
                          _manualFsrsEditingUnlocked = false;
                          _manualFsrsUnlockTimer?.cancel();
                          _manualFsrsUnlockTapCount = 0;
                        }),
                        child: Text(strings.deckOptionsFsrsRelockParameters),
                      ),
                    ),
                  ] else
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Semantics(
                        container: true,
                        label: strings.deckOptionsFsrsUnlockParameters,
                        button: true,
                        child: TextButton(
                          key: const ValueKey('deck-fsrs-unlock-editing'),
                          onPressed:
                              _saving ||
                                  _optimizing ||
                                  _computingParameters ||
                                  _evaluatingLegacyParameters
                              ? null
                              : _onManualFsrsEditingActivation,
                          child: Text(strings.deckOptionsFsrsUnlockParameters),
                        ),
                      ),
                    ),
                  if (widget.onComputeFsrsParameters != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: const ValueKey('deck-fsrs-compute-current'),
                        onPressed:
                            _presetMutationBlocked ||
                                _saving ||
                                _computingParameters ||
                                _evaluatingLegacyParameters ||
                                _optimizing ||
                                _fsrsHealthCheckDirty ||
                                _hasDraftChanges
                            ? null
                            : _computeFsrsParameters,
                        icon: const Icon(Icons.auto_awesome),
                        label: Text(strings.deckOptionsFsrsComputeCurrent),
                      ),
                    ),
                ],
                if (_computedFsrsParameters != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    label: strings.deckOptionsFsrsParametersUnsaved,
                    child: SelectableText(
                      _computedFsrsParameters!
                          .map((parameter) => parameter.toStringAsFixed(4))
                          .join(', '),
                      key: const ValueKey('deck-fsrs-computed-parameters'),
                    ),
                  ),
                ],
                if (_parameterStatus != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _parameterStatus!,
                      key: const ValueKey('deck-fsrs-compute-status'),
                    ),
                  ),
                ],
                if (_computingParameters) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    label: _fsrsProgressText(_parameterProgress),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LinearProgressIndicator(
                          value:
                              _parameterProgress == null ||
                                  _parameterProgress!.total == 0
                              ? null
                              : (_parameterProgress!.current /
                                        _parameterProgress!.total)
                                    .clamp(0.0, 1.0),
                          semanticsLabel:
                              strings.deckOptionsFsrsComputeProgressLabel,
                        ),
                        const SizedBox(height: 8),
                        Text(_fsrsProgressText(_parameterProgress)),
                      ],
                    ),
                  ),
                ],
                if (widget.enableFsrsLegacyEvaluate &&
                    widget.onEvaluateFsrsParametersLegacy != null) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('deck-fsrs-evaluate-legacy'),
                      onPressed: _evaluatingLegacyParameters
                          ? (_cancelLegacyEvaluationRequested
                                ? null
                                : () => setState(() {
                                    _cancelLegacyEvaluationRequested = true;
                                    _legacyEvaluationStatus =
                                        strings.deckOptionsFsrsLegacyCancelling;
                                  }))
                          : _presetMutationBlocked ||
                                _saving ||
                                _optimizing ||
                                _computingParameters
                          ? null
                          : _evaluateFsrsParametersLegacy,
                      icon: const Icon(Icons.analytics_outlined),
                      label: Text(
                        _evaluatingLegacyParameters
                            ? strings.deckOptionsFsrsLegacyCancel
                            : strings.deckOptionsFsrsLegacyEvaluate,
                      ),
                    ),
                  ),
                ],
                if (_legacyEvaluationStatus case final status?) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      status,
                      key: const ValueKey('deck-fsrs-legacy-result'),
                    ),
                  ),
                ],
                if (_evaluatingLegacyParameters) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    label: _fsrsProgressText(_legacyEvaluationProgress),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        LinearProgressIndicator(
                          value:
                              _legacyEvaluationProgress == null ||
                                  _legacyEvaluationProgress!.total == 0
                              ? null
                              : (_legacyEvaluationProgress!.current /
                                        _legacyEvaluationProgress!.total)
                                    .clamp(0.0, 1.0),
                          semanticsLabel:
                              strings.deckOptionsFsrsLegacyProgressLabel,
                        ),
                        const SizedBox(height: 8),
                        Text(_fsrsProgressText(_legacyEvaluationProgress)),
                      ],
                    ),
                  ),
                ],
                if (widget.onSaveAndOptimize != null) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('deck-fsrs-save-optimize-all'),
                      onPressed:
                          _presetMutationBlocked ||
                              !_optionsOwnerCurrent ||
                              _saving ||
                              _optimizing ||
                              _computingParameters ||
                              _fsrsHealthCheckDirty ||
                              _fsrsHealthCheckSaving
                          ? null
                          : () => _save(optimize: true),
                      icon: const Icon(Icons.auto_awesome),
                      label: Text(strings.deckOptionsFsrsSaveAndOptimizeAll),
                    ),
                  ),
                ],
                if (widget.onOptimize != null) ...[
                  const SizedBox(height: 16),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('deck-fsrs-optimize-all'),
                      onPressed:
                          _presetMutationBlocked ||
                              !_optionsOwnerCurrent ||
                              _saving ||
                              _optimizing ||
                              _computingParameters ||
                              _fsrsHealthCheckDirty ||
                              _hasDraftChanges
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
                    label: _fsrsProgressText(
                      _optimizationProgress,
                      includePreset: true,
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
                          _fsrsProgressText(
                            _optimizationProgress,
                            includePreset: true,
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
                const SizedBox(height: 16),
                Text(
                  strings.deckOptionsLearningStepsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(strings.deckOptionsLearningStepsDescription),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('deck-learning-steps'),
                        controller: _learningSteps,
                        decoration: InputDecoration(
                          labelText: strings.deckOptionsLearningStepsTitle,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('deck-learning-steps-revert'),
                      tooltip: strings.deckOptionsLearningStepsRevert,
                      onPressed: _saving || _optimizing
                          ? null
                          : () => setState(() {
                              _learningSteps.text = stepsToString(
                                widget.initialDefaultLearnSteps,
                              );
                            }),
                      icon: const Icon(Icons.restart_alt),
                    ),
                  ],
                ),
                if (!_fsrsEnabled &&
                    _lastLearningStepDays >
                        (int.tryParse(_graduatingIntervalGood.text) ??
                            widget.initialGraduatingIntervalGood))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      strings.deckOptionsLearningStepsAboveGraduating,
                    ),
                  ),
                if (_fsrsEnabled && _lastLearningStepDays >= 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      strings.deckOptionsLearningStepsTooLargeForFsrs,
                    ),
                  ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  isExpanded: true,
                  key: const ValueKey('deck-new-card-insert-order'),
                  initialValue: _newCardInsertOrder,
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsNewCardOrderTitle,
                  ),
                  items: [
                    if (_newCardInsertOrder != 0 && _newCardInsertOrder != 1)
                      DropdownMenuItem(
                        value: _newCardInsertOrder,
                        enabled: false,
                        child: Text(
                          strings.deckOptionsNewCardOrderUnknown(
                            _newCardInsertOrder,
                          ),
                        ),
                      ),
                    DropdownMenuItem(
                      value: 0,
                      child: Text(strings.deckOptionsNewCardOrderDue),
                    ),
                    DropdownMenuItem(
                      value: 1,
                      child: Text(strings.deckOptionsNewCardOrderRandom),
                    ),
                  ],
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _newCardInsertOrder = value);
                          }
                        },
                ),
                if (!_fsrsEnabled) ...[
                  const SizedBox(height: 8),
                  _graduatingIntervalRow(
                    controller: _graduatingIntervalGood,
                    keyName: 'deck-graduating-interval-good',
                    revertKeyName: 'deck-graduating-interval-good-revert',
                    label: strings.deckOptionsGraduatingIntervalGood,
                    defaultValue: widget.initialDefaultGraduatingIntervalGood,
                    enabled: !_saving && !_optimizing,
                  ),
                  if ((int.tryParse(_graduatingIntervalGood.text) ?? 0) >
                      (int.tryParse(_graduatingIntervalEasy.text) ?? 0))
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(strings.deckOptionsGoodIntervalAboveEasy),
                    ),
                  _graduatingIntervalRow(
                    controller: _graduatingIntervalEasy,
                    keyName: 'deck-graduating-interval-easy',
                    revertKeyName: 'deck-graduating-interval-easy-revert',
                    label: strings.deckOptionsGraduatingIntervalEasy,
                    defaultValue: widget.initialDefaultGraduatingIntervalEasy,
                    enabled: !_saving && !_optimizing,
                  ),
                ],
                if (_newCardInsertOrder == 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(strings.deckOptionsNewCardOrderRandomWarning),
                  ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    strings.deckOptionsDisplayOrderTitle,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: 8),
                _displayOrderSelector(
                  keyName: 'deck-new-card-gather-priority',
                  label: strings.deckOptionsNewGatherPriority,
                  value: _newCardGatherPriority,
                  defaultValue: widget.initialDefaultNewCardGatherPriority,
                  choices: [
                    (
                      DeckConfig_Config_NewCardGatherPriority
                          .NEW_CARD_GATHER_PRIORITY_DECK
                          .value,
                      strings.deckOptionsGatherDeck,
                    ),
                    (
                      DeckConfig_Config_NewCardGatherPriority
                          .NEW_CARD_GATHER_PRIORITY_DECK_THEN_RANDOM_NOTES
                          .value,
                      strings.deckOptionsGatherDeckThenRandomNotes,
                    ),
                    (
                      DeckConfig_Config_NewCardGatherPriority
                          .NEW_CARD_GATHER_PRIORITY_LOWEST_POSITION
                          .value,
                      strings.deckOptionsGatherLowestPosition,
                    ),
                    (
                      DeckConfig_Config_NewCardGatherPriority
                          .NEW_CARD_GATHER_PRIORITY_HIGHEST_POSITION
                          .value,
                      strings.deckOptionsGatherHighestPosition,
                    ),
                    (
                      DeckConfig_Config_NewCardGatherPriority
                          .NEW_CARD_GATHER_PRIORITY_RANDOM_NOTES
                          .value,
                      strings.deckOptionsGatherRandomNotes,
                    ),
                    (
                      DeckConfig_Config_NewCardGatherPriority
                          .NEW_CARD_GATHER_PRIORITY_RANDOM_CARDS
                          .value,
                      strings.deckOptionsGatherRandomCards,
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _newCardGatherPriority = value;
                    _newCardSortOrder = projectNewCardSortOrder(
                      value,
                      _newCardSortOrder,
                    );
                    _error = null;
                  }),
                ),
                _displayOrderSelector(
                  keyName: 'deck-new-card-sort-order',
                  label: strings.deckOptionsNewCardSortOrder,
                  value: _newCardSortOrder,
                  defaultValue: widget.initialDefaultNewCardSortOrder,
                  choices: [
                    (
                      DeckConfig_Config_NewCardSortOrder
                          .NEW_CARD_SORT_ORDER_TEMPLATE
                          .value,
                      strings.deckOptionsSortTemplateThenGather,
                    ),
                    (
                      DeckConfig_Config_NewCardSortOrder
                          .NEW_CARD_SORT_ORDER_NO_SORT
                          .value,
                      strings.deckOptionsSortGather,
                    ),
                    (
                      DeckConfig_Config_NewCardSortOrder
                          .NEW_CARD_SORT_ORDER_TEMPLATE_THEN_RANDOM
                          .value,
                      strings.deckOptionsSortTemplateThenRandom,
                    ),
                    (
                      DeckConfig_Config_NewCardSortOrder
                          .NEW_CARD_SORT_ORDER_RANDOM_NOTE_THEN_TEMPLATE
                          .value,
                      strings.deckOptionsSortRandomNoteThenTemplate,
                    ),
                    (
                      DeckConfig_Config_NewCardSortOrder
                          .NEW_CARD_SORT_ORDER_RANDOM_CARD
                          .value,
                      strings.deckOptionsSortRandom,
                    ),
                  ],
                  disabledValues: disabledNewSortOrderValues(
                    _newCardGatherPriority,
                  ),
                  onChanged: (value) => setState(() {
                    _newCardSortOrder = projectNewCardSortOrder(
                      _newCardGatherPriority,
                      value,
                    );
                    _error = null;
                  }),
                ),
                _displayOrderSelector(
                  keyName: 'deck-new-review-mix',
                  label: strings.deckOptionsNewReviewMix,
                  value: _newMix,
                  defaultValue: widget.initialDefaultNewMix,
                  choices: [
                    (
                      DeckConfig_Config_ReviewMix
                          .REVIEW_MIX_MIX_WITH_REVIEWS
                          .value,
                      strings.deckOptionsMixWithReviews,
                    ),
                    (
                      DeckConfig_Config_ReviewMix
                          .REVIEW_MIX_AFTER_REVIEWS
                          .value,
                      strings.deckOptionsMixAfterReviews,
                    ),
                    (
                      DeckConfig_Config_ReviewMix
                          .REVIEW_MIX_BEFORE_REVIEWS
                          .value,
                      strings.deckOptionsMixBeforeReviews,
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _newMix = value;
                    _error = null;
                  }),
                ),
                _displayOrderSelector(
                  keyName: 'deck-interday-learning-mix',
                  label: strings.deckOptionsInterdayLearningMix,
                  value: _interdayLearningMix,
                  defaultValue: widget.initialDefaultInterdayLearningMix,
                  choices: [
                    (
                      DeckConfig_Config_ReviewMix
                          .REVIEW_MIX_MIX_WITH_REVIEWS
                          .value,
                      strings.deckOptionsMixWithReviews,
                    ),
                    (
                      DeckConfig_Config_ReviewMix
                          .REVIEW_MIX_AFTER_REVIEWS
                          .value,
                      strings.deckOptionsMixAfterReviews,
                    ),
                    (
                      DeckConfig_Config_ReviewMix
                          .REVIEW_MIX_BEFORE_REVIEWS
                          .value,
                      strings.deckOptionsMixBeforeReviews,
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    _interdayLearningMix = value;
                    _error = null;
                  }),
                ),
                _displayOrderSelector(
                  keyName: 'deck-review-order',
                  label: strings.deckOptionsReviewOrder,
                  value: _reviewOrder,
                  defaultValue: widget.initialDefaultReviewOrder,
                  choices: [
                    (
                      DeckConfig_Config_ReviewCardOrder
                          .REVIEW_CARD_ORDER_DAY
                          .value,
                      strings.deckOptionsReviewDueDateThenRandom,
                    ),
                    (
                      DeckConfig_Config_ReviewCardOrder
                          .REVIEW_CARD_ORDER_DAY_THEN_DECK
                          .value,
                      strings.deckOptionsReviewDueDateThenDeck,
                    ),
                    (
                      DeckConfig_Config_ReviewCardOrder
                          .REVIEW_CARD_ORDER_DECK_THEN_DAY
                          .value,
                      strings.deckOptionsReviewDeckThenDueDate,
                    ),
                    (
                      DeckConfig_Config_ReviewCardOrder
                          .REVIEW_CARD_ORDER_INTERVALS_ASCENDING
                          .value,
                      strings.deckOptionsReviewIntervalsAscending,
                    ),
                    (
                      DeckConfig_Config_ReviewCardOrder
                          .REVIEW_CARD_ORDER_INTERVALS_DESCENDING
                          .value,
                      strings.deckOptionsReviewIntervalsDescending,
                    ),
                    if (_fsrsEnabled) ...[
                      (
                        DeckConfig_Config_ReviewCardOrder
                            .REVIEW_CARD_ORDER_EASE_DESCENDING
                            .value,
                        strings.deckOptionsReviewDifficultyEasyFirst,
                      ),
                      (
                        DeckConfig_Config_ReviewCardOrder
                            .REVIEW_CARD_ORDER_EASE_ASCENDING
                            .value,
                        strings.deckOptionsReviewDifficultyDifficultFirst,
                      ),
                      (
                        DeckConfig_Config_ReviewCardOrder
                            .REVIEW_CARD_ORDER_RETRIEVABILITY_ASCENDING
                            .value,
                        strings.deckOptionsReviewRetrievabilityAscending,
                      ),
                      (
                        DeckConfig_Config_ReviewCardOrder
                            .REVIEW_CARD_ORDER_RETRIEVABILITY_DESCENDING
                            .value,
                        strings.deckOptionsReviewRetrievabilityDescending,
                      ),
                    ] else ...[
                      (
                        DeckConfig_Config_ReviewCardOrder
                            .REVIEW_CARD_ORDER_EASE_ASCENDING
                            .value,
                        strings.deckOptionsReviewEaseAscending,
                      ),
                      (
                        DeckConfig_Config_ReviewCardOrder
                            .REVIEW_CARD_ORDER_EASE_DESCENDING
                            .value,
                        strings.deckOptionsReviewEaseDescending,
                      ),
                    ],
                    (
                      DeckConfig_Config_ReviewCardOrder
                          .REVIEW_CARD_ORDER_RELATIVE_OVERDUENESS
                          .value,
                      strings.deckOptionsReviewRelativeOverdueness,
                    ),
                    (
                      DeckConfig_Config_ReviewCardOrder
                          .REVIEW_CARD_ORDER_RANDOM
                          .value,
                      strings.deckOptionsReviewRandom,
                    ),
                    (
                      DeckConfig_Config_ReviewCardOrder
                          .REVIEW_CARD_ORDER_ADDED
                          .value,
                      strings.deckOptionsReviewAdded,
                    ),
                    (
                      DeckConfig_Config_ReviewCardOrder
                          .REVIEW_CARD_ORDER_REVERSE_ADDED
                          .value,
                      strings.deckOptionsReviewReverseAdded,
                    ),
                  ],
                  unavailableLabel: _reviewOrderLabel(_reviewOrder),
                  onChanged: (value) => setState(() {
                    _reviewOrder = value;
                    _error = null;
                  }),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.deckOptionsBurySiblingsTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('deck-bury-options-revert'),
                      tooltip: strings.deckOptionsBurySiblingsRevert,
                      onPressed: _saving || _optimizing
                          ? null
                          : () => setState(() {
                              _buryNew = widget.initialDefaultBuryNew;
                              _buryReviews = widget.initialDefaultBuryReviews;
                              _buryInterdayLearning =
                                  widget.initialDefaultBuryInterdayLearning;
                            }),
                      icon: const Icon(Icons.restart_alt),
                    ),
                  ],
                ),
                Text(strings.deckOptionsBurySiblingsDescription),
                SwitchListTile(
                  key: const ValueKey('deck-bury-new'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckOptionsBuryNew),
                  subtitle: Text(strings.deckOptionsBuryNewDescription),
                  value: _buryNew,
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) => setState(() => _buryNew = value),
                ),
                SwitchListTile(
                  key: const ValueKey('deck-bury-reviews'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckOptionsBuryReviews),
                  subtitle: Text(strings.deckOptionsBuryReviewsDescription),
                  value: _buryReviews,
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) => setState(() => _buryReviews = value),
                ),
                SwitchListTile(
                  key: const ValueKey('deck-bury-interday-learning'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckOptionsBuryInterdayLearning),
                  subtitle: Text(
                    strings.deckOptionsBuryInterdayLearningDescription,
                  ),
                  value: _buryInterdayLearning,
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) =>
                            setState(() => _buryInterdayLearning = value),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.deckOptionsAudioTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('deck-audio-options-revert'),
                      tooltip: strings.deckOptionsAudioRevert,
                      onPressed: _saving || _optimizing
                          ? null
                          : () => setState(() {
                              _disableAutoplay =
                                  widget.initialDefaultDisableAutoplay;
                              _skipQuestionWhenReplayingAnswer = widget
                                  .initialDefaultSkipQuestionWhenReplayingAnswer;
                            }),
                      icon: const Icon(Icons.restart_alt),
                    ),
                  ],
                ),
                SwitchListTile(
                  key: const ValueKey('deck-disable-autoplay'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckOptionsDisableAutoplay),
                  subtitle: Text(strings.deckOptionsDisableAutoplayDescription),
                  value: _disableAutoplay,
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) => setState(() => _disableAutoplay = value),
                ),
                SwitchListTile(
                  key: const ValueKey(
                    'deck-skip-question-when-replaying-answer',
                  ),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckOptionsSkipQuestionWhenReplaying),
                  subtitle: Text(
                    strings.deckOptionsSkipQuestionWhenReplayingDescription,
                  ),
                  value: _skipQuestionWhenReplayingAnswer,
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) => setState(
                          () => _skipQuestionWhenReplayingAnswer = value,
                        ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        strings.deckOptionsTimerTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('deck-timer-options-revert'),
                      tooltip: strings.deckOptionsTimerRevert,
                      onPressed: _saving || _optimizing
                          ? null
                          : () => setState(() {
                              _capAnswerTimeToSecs.text = widget
                                  .initialDefaultCapAnswerTimeToSecs
                                  .toString();
                              _showTimer = widget.initialDefaultShowTimer;
                              _stopTimerOnAnswer =
                                  widget.initialDefaultStopTimerOnAnswer;
                              _error = null;
                            }),
                      icon: const Icon(Icons.restart_alt),
                    ),
                  ],
                ),
                TextField(
                  key: const ValueKey('deck-cap-answer-time-secs'),
                  controller: _capAnswerTimeToSecs,
                  enabled: !_saving && !_optimizing,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsMaximumAnswerSeconds,
                    helperText:
                        strings.deckOptionsMaximumAnswerSecondsDescription,
                  ),
                  onChanged: (_) => setState(() => _error = null),
                ),
                if ((int.tryParse(_capAnswerTimeToSecs.text) ?? 0) > 600)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(strings.deckOptionsMaximumAnswerSecondsWarning),
                  ),
                SwitchListTile(
                  key: const ValueKey('deck-show-timer'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckOptionsShowAnswerTimer),
                  subtitle: Text(strings.deckOptionsShowAnswerTimerDescription),
                  value: _showTimer,
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) => setState(() => _showTimer = value),
                ),
                SwitchListTile(
                  key: const ValueKey('deck-stop-timer-on-answer'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(strings.deckOptionsStopTimerOnAnswer),
                  subtitle: Text(
                    strings.deckOptionsStopTimerOnAnswerDescription,
                  ),
                  value: _stopTimerOnAnswer,
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) => setState(() => _stopTimerOnAnswer = value),
                ),
                const SizedBox(height: 16),
                Text(
                  strings.deckOptionsAdvancedTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                _advancedNumberRow(
                  controller: _maximumReviewInterval,
                  keyName: 'deck-options-maximum-review-interval',
                  label: strings.deckOptionsMaximumInterval,
                  help: strings.deckOptionsMaximumIntervalDescription,
                  revertLabel: strings.deckOptionsAdvancedRevert,
                  defaultValue: widget.initialDefaultMaximumReviewInterval
                      .toString(),
                  enabled: !_saving && !_optimizing,
                  decimal: false,
                ),
                if ((int.tryParse(_maximumReviewInterval.text) ?? 0) < 180)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      strings.deckOptionsMaximumIntervalTooShort,
                      style: TextStyle(
                        color:
                            (int.tryParse(_maximumReviewInterval.text) ?? 0) <
                                50
                            ? Theme.of(context).colorScheme.error
                            : Theme.of(context).colorScheme.tertiary,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                ExpansionTile(
                  key: const ValueKey('deck-card-state-customizer-disclosure'),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 12),
                  initiallyExpanded: false,
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(strings.deckOptionsCustomScheduling),
                      ),
                      Tooltip(
                        message: strings.deckOptionsCustomSchedulingTooltip,
                        child: const Icon(Icons.info_outline, size: 20),
                      ),
                      IconButton(
                        key: const ValueKey(
                          'deck-card-state-customizer-revert',
                        ),
                        tooltip: strings.deckOptionsAdvancedRevert,
                        onPressed: _saving || _optimizing
                            ? null
                            : () => setState(() {
                                _cardStateCustomizer.clear();
                                _error = null;
                              }),
                        icon: const Icon(Icons.restart_alt),
                      ),
                    ],
                  ),
                  children: [
                    TextField(
                      key: const ValueKey('deck-card-state-customizer'),
                      controller: _cardStateCustomizer,
                      enabled: !_saving && !_optimizing,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.none,
                      autocorrect: false,
                      spellCheckConfiguration:
                          const SpellCheckConfiguration.disabled(),
                      minLines: 8,
                      maxLines: 8,
                      style: const TextStyle(fontFamily: 'monospace'),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        border: const OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                      onChanged: (_) => setState(() => _error = null),
                    ),
                  ],
                ),
                if (_fsrsEnabled) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: TextField(
                      key: const ValueKey('deck-options-ignore-before-date'),
                      controller: _ignoreBeforeDate,
                      enabled: !_saving && !_optimizing,
                      readOnly: true,
                      keyboardType: TextInputType.datetime,
                      decoration: InputDecoration(
                        labelText: strings.deckOptionsIgnoreBeforeDate,
                        helperText:
                            strings.deckOptionsIgnoreBeforeDateDescription,
                        hintText: strings.deckOptionsIgnoreBeforeDateHint,
                        suffixIcon: IconButton(
                          tooltip: strings.deckOptionsClearIgnoreBeforeDate,
                          icon: const Icon(Icons.clear),
                          onPressed: _saving || _optimizing
                              ? null
                              : () => _ignoreBeforeDate.text = '1970-01-01',
                        ),
                      ),
                      onTap: () async {
                        final initial =
                            DateTime.tryParse(_ignoreBeforeDate.text) ??
                            DateTime(1970);
                        final date = await showDatePicker(
                          context: context,
                          initialDate: initial,
                          firstDate: DateTime(1),
                          lastDate: DateTime(9999),
                        );
                        if (date != null) {
                          _ignoreBeforeDate.text =
                              '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
                        }
                      },
                    ),
                  ),
                  if (_ignoreBeforeCount case final count?)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '(Approximately) ${count.included}/${count.total} cards will be used to optimize the FSRS parameters.',
                        key: const ValueKey('deck-options-ignore-before-count'),
                        style: TextStyle(
                          color: count.included * BigInt.from(10) < count.total
                              ? Theme.of(context).colorScheme.error
                              : count.included != count.total ||
                                    count.total == BigInt.zero
                              ? Theme.of(context).colorScheme.tertiary
                              : Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ),
                ],
                if (!_fsrsEnabled) ...[
                  _advancedNumberRow(
                    controller: _initialEase,
                    keyName: 'deck-options-initial-ease',
                    label: strings.deckOptionsStartingEase,
                    help: strings.deckOptionsStartingEaseDescription,
                    revertLabel: strings.deckOptionsAdvancedRevert,
                    defaultValue: widget.initialDefaultInitialEase.toString(),
                    enabled: !_saving && !_optimizing,
                  ),
                  _advancedNumberRow(
                    controller: _easyMultiplier,
                    keyName: 'deck-options-easy-multiplier',
                    label: strings.deckOptionsEasyBonus,
                    help: strings.deckOptionsEasyBonusDescription,
                    revertLabel: strings.deckOptionsAdvancedRevert,
                    defaultValue: widget.initialDefaultEasyMultiplier
                        .toString(),
                    enabled: !_saving && !_optimizing,
                  ),
                  _advancedNumberRow(
                    controller: _intervalMultiplier,
                    keyName: 'deck-options-interval-multiplier',
                    label: strings.deckOptionsIntervalModifier,
                    help: strings.deckOptionsIntervalModifierDescription,
                    revertLabel: strings.deckOptionsAdvancedRevert,
                    defaultValue: widget.initialDefaultIntervalMultiplier
                        .toString(),
                    enabled: !_saving && !_optimizing,
                  ),
                  _advancedNumberRow(
                    controller: _hardMultiplier,
                    keyName: 'deck-options-hard-multiplier',
                    label: strings.deckOptionsHardInterval,
                    help: strings.deckOptionsHardIntervalDescription,
                    revertLabel: strings.deckOptionsAdvancedRevert,
                    defaultValue: widget.initialDefaultHardMultiplier
                        .toString(),
                    enabled: !_saving && !_optimizing,
                  ),
                  _advancedNumberRow(
                    controller: _lapseMultiplier,
                    keyName: 'deck-options-lapse-multiplier',
                    label: strings.deckOptionsNewInterval,
                    help: strings.deckOptionsNewIntervalDescription,
                    revertLabel: strings.deckOptionsAdvancedRevert,
                    defaultValue: widget.initialDefaultLapseMultiplier
                        .toString(),
                    enabled: !_saving && !_optimizing,
                  ),
                ],
                if (_fsrsEnabled)
                  _advancedNumberRow(
                    controller: _historicalRetention,
                    keyName: 'deck-options-historical-retention',
                    label: strings.deckOptionsHistoricalRetention,
                    help: strings.deckOptionsHistoricalRetentionDescription,
                    revertLabel: strings.deckOptionsAdvancedRevert,
                    defaultValue: _renderHistoricalRetention(
                      widget.initialDefaultHistoricalRetention,
                    ),
                    enabled: !_saving && !_optimizing,
                    suffix: '%',
                  ),
                Text(
                  strings.deckOptionsLapsesTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('deck-relearning-steps'),
                        controller: _relearningSteps,
                        enabled: !_saving && !_optimizing,
                        decoration: InputDecoration(
                          labelText: strings.deckOptionsRelearningSteps,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('deck-relearning-steps-revert'),
                      tooltip: strings.deckOptionsLapseSettingsRevert,
                      onPressed: _saving || _optimizing
                          ? null
                          : () => setState(() {
                              _relearningSteps.text = stepsToString(
                                widget.initialDefaultRelearnSteps,
                              );
                            }),
                      icon: const Icon(Icons.restart_alt),
                    ),
                  ],
                ),
                if (_fsrsEnabled && _lastRelearningStepDays >= 1)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      strings.deckOptionsRelearningStepsTooLargeForFsrs,
                    ),
                  ),
                if (!_fsrsEnabled) ...[
                  _lapseIntegerRow(
                    controller: _minimumLapseInterval,
                    keyName: 'deck-minimum-lapse-interval',
                    revertKeyName: 'deck-minimum-lapse-interval-revert',
                    label: strings.deckOptionsMinimumLapseInterval,
                    defaultValue: widget.initialDefaultMinimumLapseInterval,
                  ),
                ],
                if (!_fsrsEnabled &&
                    _lastRelearningStepDays >
                        (int.tryParse(_minimumLapseInterval.text) ??
                            widget.initialMinimumLapseInterval))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      strings.deckOptionsRelearningStepsAboveMinimumInterval,
                    ),
                  ),
                _lapseIntegerRow(
                  controller: _leechThreshold,
                  keyName: 'deck-leech-threshold',
                  revertKeyName: 'deck-leech-threshold-revert',
                  label: strings.deckOptionsLeechThreshold,
                  defaultValue: widget.initialDefaultLeechThreshold,
                ),
                DropdownButtonFormField<DeckConfig_Config_LeechAction>(
                  key: const ValueKey('deck-leech-action'),
                  initialValue: _leechAction,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: strings.deckOptionsLeechAction,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: DeckConfig_Config_LeechAction.LEECH_ACTION_SUSPEND,
                      child: Text(strings.deckOptionsLeechSuspendCard),
                    ),
                    DropdownMenuItem(
                      value:
                          DeckConfig_Config_LeechAction.LEECH_ACTION_TAG_ONLY,
                      child: Text(strings.deckOptionsLeechTagOnly),
                    ),
                  ],
                  onChanged: _saving || _optimizing
                      ? null
                      : (value) {
                          if (value != null) {
                            setState(() => _leechAction = value);
                          }
                        },
                ),
                IconButton(
                  key: const ValueKey('deck-leech-action-revert'),
                  tooltip: strings.deckOptionsLapseSettingsRevert,
                  onPressed: _saving || _optimizing
                      ? null
                      : () => setState(
                          () => _leechAction = widget.initialDefaultLeechAction,
                        ),
                  icon: const Icon(Icons.restart_alt),
                ),
                const SizedBox(height: 16),
                Text(
                  strings.deckOptionsEasyDaysTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(strings.deckOptionsEasyDaysDescription),
                for (var index = 0; index < _easyDays.length; index++) ...[
                  Semantics(
                    label: easyDayNames[index],
                    value: _easyDays[index].toStringAsFixed(1),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 88,
                          child: ExcludeSemantics(
                            child: Text(easyDayNames[index]),
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            key: ValueKey('deck-easy-day-$index'),
                            min: 0,
                            max: 1,
                            divisions: 2,
                            label: _easyDays[index].toStringAsFixed(1),
                            value: _easyDays[index],
                            onChanged:
                                _saving || _optimizing || _computingParameters
                                ? null
                                : (value) => setState(() {
                                    _easyDays[index] = value;
                                    _error = null;
                                  }),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Row(
                  children: [
                    Expanded(child: Text(strings.deckOptionsEasyDayMinimum)),
                    Expanded(
                      child: Text(
                        strings.deckOptionsEasyDayReduced,
                        textAlign: TextAlign.center,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        strings.deckOptionsEasyDayNormal,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
                if (!_easyDays.contains(1))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(strings.deckOptionsEasyDaysNoNormalWarning),
                  ),
                if (!_sameEasyDays(_easyDays, _savedEasyDays) &&
                    !(_fsrsEnabled && _fsrsReschedule))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(strings.deckOptionsEasyDaysRescheduleWarning),
                  ),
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
          if (_optimizing ||
              _computingParameters ||
              _evaluatingLegacyParameters)
            TextButton(
              key: ValueKey(
                _evaluatingLegacyParameters
                    ? 'deck-fsrs-legacy-evaluate-cancel'
                    : _computingParameters
                    ? 'deck-fsrs-compute-cancel'
                    : 'deck-fsrs-optimize-cancel',
              ),
              onPressed:
                  (_evaluatingLegacyParameters
                      ? _cancelLegacyEvaluationRequested
                      : _computingParameters
                      ? _cancelParameterComputationRequested
                      : _cancelOptimizationRequested)
                  ? null
                  : () => setState(() {
                      if (_evaluatingLegacyParameters) {
                        _cancelLegacyEvaluationRequested = true;
                        _legacyEvaluationStatus =
                            strings.deckOptionsFsrsLegacyCancelling;
                      } else if (_computingParameters) {
                        _cancelParameterComputationRequested = true;
                        _parameterStatus =
                            strings.deckOptionsFsrsComputeCancelling;
                      } else {
                        _cancelOptimizationRequested = true;
                        _optimizationStatus =
                            strings.deckOptionsFsrsOptimizationCancelling;
                      }
                    }),
              child: Text(strings.deckPickerCancel),
            )
          else
            TextButton(
              onPressed:
                  _saving ||
                      _computingParameters ||
                      _fsrsHealthCheckSaving ||
                      _presetRenameBusy
                  ? null
                  : _requestClose,
              child: Text(strings.close),
            ),
          FilledButton(
            onPressed:
                !_optionsOwnerCurrent ||
                    _presetMutationBlocked ||
                    _saving ||
                    _optimizing ||
                    _computingParameters ||
                    _fsrsHealthCheckSaving ||
                    _evaluatingLegacyParameters ||
                    !_hasDraftChanges
                ? null
                : _save,
            child: Text(strings.save),
          ),
        ],
      ),
    );
  }
}
