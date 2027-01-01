/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'study_preferences.dart';
import 'audio_button_preferences.dart';

import 'package:fixnum/fixnum.dart' show Int64;
import 'package:html/parser.dart' as html;

import 'collection_card_browser_controller.dart';
import 'card_browser_screen.dart' show CardBrowserScreen;
import 'note_editor_screen.dart';
import 'note_editor_media.dart';

import 'dart:async';

import 'reviewer_controls.dart';

import 'package:anki_dart/anki_dart.dart'
    show
        BrowserLaunchScrollToCard,
        BrowserLaunchDeepLink,
        NoteFieldsCheckResult,
        AnswerButtons,
        Gesture,
        GestureInput,
        GestureParser,
        GestureViewportState,
        ReviewerBindingMap,
        ReviewerBindingValue,
        ReviewerBindingPreferenceResolver,
        ReviewerKeyEventProjection,
        ReviewerViewAction,
        ReviewerViewActionAnswerArgument,
        ReviewerViewActionFlagArgument,
        ReviewerViewActionOperation,
        ReviewerStatisticsDestination,
        ReviewRating,
        ReviewSessionCheckpoint,
        ReviewSessionPhase,
        ViewerCommand,
        dispatchReviewerKeyEvent,
        reviewerViewActionRoute,
        reviewerStatisticsDestination,
        reviewerFlagCommandOperation,
        ReviewerSetFlagCommand,
        ReviewerToggleFlagCommand,
        reviewTimeboxRoundedMinutes,
        shouldProcessReviewerAction,
        filterReviewerTypeAnswerQuestion,
        filterTypeAnswerAnswer,
        typeAnswerDeclarationForQuestion;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_html/flutter_html.dart'
    show AnchorKey, ExtensionContext, Html, HtmlExtension, TagWrapExtension;
import 'package:wakelock_plus/wakelock_plus.dart';

import 'reviewer_display_preferences.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';
import 'reviewer_whiteboard.dart';
import 'text_export_delivery.dart' show TextFileSaveAs, FileSaverTextFileSaveAs;
import 'reviewer_card_audio.dart'
    show
        staticCardHtml,
        removeHiddenMediaNodes,
        reviewerHtmlWithoutAudioPlayLinks;
import 'reviewer_input_preferences.dart';
import 'reviewer_math.dart';
import 'reviewer_session_controller.dart';
import 'reviewer_link_policy.dart';
import 'reviewer_video.dart';
import 'reviewer_voice_recording.dart';

/// Visibility is scoped to the selected study deck, not the card's deck.
typedef ReviewerWhiteboardOwner = ({String profileId, Int64 selectedDeckId});

final class ReviewerWhiteboardPreferences {
  const ReviewerWhiteboardPreferences({this.read, this.write});

  final Future<bool?> Function(String key)? read;
  final Future<void> Function(String key, bool visible)? write;
  static final _pending = <String, Future<void>>{};
  static const _readTimeout = Duration(seconds: 2);

  static String keyFor(ReviewerWhiteboardOwner owner) =>
      'reviewer.whiteboard.visible.${Uri.encodeComponent(owner.profileId)}.${owner.selectedDeckId}';

  // Serialize reads and writes across route instances for the exact same key.
  // A failed operation must not poison the next route's queue.
  Future<T> _serialize<T>(String key, Future<T> Function() operation) {
    final predecessor = _pending[key] ?? Future<void>.value();
    final result = predecessor.then((_) => operation());
    final tail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _pending[key] = tail;
    unawaited(
      tail.then((_) {
        if (identical(_pending[key], tail)) _pending.remove(key);
      }),
    );
    return result;
  }

  Future<bool> load(ReviewerWhiteboardOwner owner) {
    final key = keyFor(owner);
    return _serialize(
      key,
      () async =>
          await (read?.call(key) ?? SharedPreferencesAsync().getBool(key))
              .timeout(_readTimeout) ??
          false,
    );
  }

  Future<void> save(ReviewerWhiteboardOwner owner, bool visible) {
    final key = keyFor(owner);
    return _serialize(
      key,
      () =>
          write?.call(key, visible) ??
          SharedPreferencesAsync().setBool(key, visible),
    );
  }
}

/// The Deck Picker constructs this only when the actual reviewer session is
/// created on its captured collection. The finished page never re-captures
/// active collection identity when rendering or opening a dialog.
final class ReviewerFinishedCustomStudy {
  const ReviewerFinishedCustomStudy({
    required this.isCurrent,
    required this.changes,
    required this.hasCards,
    required this.open,
  });
  final bool Function() isCurrent;
  final Stream<Object> changes;
  final Future<bool> Function(bool Function() routeCurrent) hasCards;
  final Future<void> Function(bool Function() routeCurrent) open;
}

/// Shared cross-platform surface for a collection-backed study session.
final class ReviewerScreen extends StatefulWidget {
  const ReviewerScreen({
    required this.controller,
    this.onClose,
    this.onOpenStatistics,
    this.onOpenDeckOptions,
    this.finishedCustomStudy,
    this.onOpenCardInfo,
    this.resumeCheckpoint,
    this.profileId,
    this.selectedStudyDeckId,
    this.whiteboardPreferences = const ReviewerWhiteboardPreferences(),
    this.whiteboardSaver = const FileSaverTextFileSaveAs(),
    this.whiteboardEncoder = encodeWhiteboardImage,
    this.onShowingAnswerChanged,
    this.voiceRecording,
    this.toggleWakeLock,
    this.linkLauncher = launchReviewerExternalLink,
    this.testLinkOwnerCurrent,
    super.key,
  });

  final ReviewerSessionController controller;
  final VoidCallback? onClose;
  final FutureOr<void> Function()? onOpenStatistics;
  final Future<bool> Function()? onOpenDeckOptions;
  final ReviewerFinishedCustomStudy? finishedCustomStudy;
  final ValueChanged<BigInt>? onOpenCardInfo;
  final ReviewSessionCheckpoint? resumeCheckpoint;
  final String? profileId;
  final Int64? selectedStudyDeckId;
  final ReviewerWhiteboardPreferences whiteboardPreferences;
  final TextFileSaveAs whiteboardSaver;
  final WhiteboardImageEncoder whiteboardEncoder;
  final ValueChanged<bool>? onShowingAnswerChanged;
  final ReviewerVoiceRecording? voiceRecording;
  final Future<void> Function(bool)? toggleWakeLock;
  final ReviewerLinkLauncher linkLauncher;
  @visibleForTesting
  final bool Function()? testLinkOwnerCurrent;

  @override
  State<ReviewerScreen> createState() => _ReviewerScreenState();
}

final class _ReviewerScreenState extends State<ReviewerScreen>
    with WidgetsBindingObserver {
  // GestureParser uses the Android source's zero-initialized epoch sentinel.
  // Translate Flutter's monotonic event clock to a stable epoch while keeping
  // all elapsed-time calculations on PointerEvent.timeStamp.
  static const int _gestureTimestampEpochOffset = 1700000000000;

  Timer? _answerTimerTicker;
  bool _timeboxDialogShowing = false;
  _ReviewerInputBindings? _inputBindings;
  StreamSubscription<Object>? _finishedCustomStudyChanges;
  Future<bool>? _finishedCustomStudyEligibility;
  int _finishedCustomStudyGeneration = 0;
  bool _openingFinishedCustomStudy = false;

  void _invalidateFinishedCustomStudyEligibility() {
    _finishedCustomStudyGeneration++;
    _finishedCustomStudyEligibility = null;
  }

  void _bindFinishedCustomStudy() {
    unawaited(_finishedCustomStudyChanges?.cancel());
    _invalidateFinishedCustomStudyEligibility();
    final action = widget.finishedCustomStudy;
    _finishedCustomStudyChanges = action?.changes.listen((_) {
      if (!mounted || !identical(widget.finishedCustomStudy, action)) return;
      setState(_invalidateFinishedCustomStudyEligibility);
    });
  }

  bool _finishedCustomStudyCurrent(
    ReviewerFinishedCustomStudy action,
    ModalRoute<dynamic> route,
  ) {
    final controller = _boundController;
    return mounted &&
        !_invalidControllerReplacement &&
        identical(widget.controller, controller) &&
        identical(widget.finishedCustomStudy, action) &&
        action.isCurrent() &&
        identical(ModalRoute.of(context), route) &&
        route.isActive &&
        controller.phase == ReviewSessionPhase.finished &&
        !controller.isBusy &&
        controller.error == null &&
        (controller is! ReviewSessionControllerAdapter ||
            !controller.ratingPending);
  }

  Future<bool>? _finishedCustomStudyFuture() {
    final action = widget.finishedCustomStudy;
    final route = ModalRoute.of(context);
    if (action == null ||
        route == null ||
        !_finishedCustomStudyCurrent(action, route) ||
        (!route.isCurrent && !_openingFinishedCustomStudy)) {
      return null;
    }
    if (_finishedCustomStudyEligibility != null) {
      return _finishedCustomStudyEligibility;
    }
    final generation = _finishedCustomStudyGeneration;
    bool current() =>
        generation == _finishedCustomStudyGeneration &&
        _finishedCustomStudyCurrent(action, route) &&
        route.isCurrent;
    return _finishedCustomStudyEligibility = action.hasCards(current);
  }

  Future<void> _openFinishedCustomStudy(
    ReviewerFinishedCustomStudy action,
    ModalRoute<dynamic> route,
  ) async {
    if (_openingFinishedCustomStudy ||
        !route.isCurrent ||
        !_finishedCustomStudyCurrent(action, route)) {
      return;
    }
    setState(() => _openingFinishedCustomStudy = true);
    final generation = _finishedCustomStudyGeneration;
    bool current() =>
        generation == _finishedCustomStudyGeneration &&
        _finishedCustomStudyCurrent(action, route);
    try {
      // Recheck actual contents rather than treating the drawn button as an
      // authorization to open a mutating chooser.
      if (!await action.hasCards(() => current() && route.isCurrent) ||
          !current() ||
          !route.isCurrent) {
        return;
      }
      await action.open(current);
    } on Object {
      if (mounted && current() && route.isCurrent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.deckActionFailed),
          ),
        );
      }
    } finally {
      if (mounted && identical(widget.finishedCustomStudy, action)) {
        setState(() {
          _openingFinishedCustomStudy = false;
          _invalidateFinishedCustomStudyEligibility();
        });
      }
    }
  }

  Object? _menuCard;
  ReviewSessionPhase? _menuPhase;
  int? _menuBoardIntent;
  void _captureMenu() {
    _menuBoardIntent = _boardVisibilityIntent;
    _menuCard = widget.controller.current?.card;
    _menuPhase = widget.controller.phase;
  }

  bool _allowedWhileDrawing(ViewerCommand command) {
    if (_invalidControllerReplacement) return false;
    if (_boardVisibilityWaiting &&
        (reviewerFlagCommandOperation(command) != null ||
            const {
              ViewerCommand.SHOW_ANSWER,
              ViewerCommand.ANSWER_AGAIN,
              ViewerCommand.ANSWER_HARD,
              ViewerCommand.ANSWER_GOOD,
              ViewerCommand.ANSWER_EASY,
              ViewerCommand.FLAG_MENU,
              ViewerCommand.BURY_MENU,
              ViewerCommand.SUSPEND_MENU,
              ViewerCommand.BURY_CARD,
              ViewerCommand.BURY_NOTE,
              ViewerCommand.SUSPEND_CARD,
              ViewerCommand.SUSPEND_NOTE,
              ViewerCommand.MARK,
              ViewerCommand.RESET_PROGRESS,
              ViewerCommand.DELETE,
              ViewerCommand.RESCHEDULE_NOTE,
            }.contains(command))) {
      return false;
    }
    return !_drawing ||
        (command == ViewerCommand.UNDO &&
            widget.controller.phase == ReviewSessionPhase.finished) ||
        const {
          ViewerCommand.TOGGLE_WHITEBOARD,
          ViewerCommand.TOGGLE_ERASER,
          ViewerCommand.CLEAR_WHITEBOARD,
          ViewerCommand.CHANGE_WHITEBOARD_PEN_COLOR,
          ViewerCommand.SHOW_ANSWER,
        }.contains(command);
  }

  int _shownHints = 0;
  Object? _hintCard;
  ReviewSessionPhase? _hintPhase;

  static const _choiceMenus = {
    ViewerCommand.FLAG_MENU,
    ViewerCommand.BURY_MENU,
    ViewerCommand.SUSPEND_MENU,
  };
  static const _tools = {
    ..._choiceMenus,
    ViewerCommand.BROWSE,
    ViewerCommand.STATISTICS,
    ViewerCommand.DECK_OPTIONS,
    ViewerCommand.RESET_PROGRESS,
    ViewerCommand.EDIT,
    ViewerCommand.TAG,
    ViewerCommand.BURY_NOTE,
    ViewerCommand.SHOW_HINT,
    ViewerCommand.SHOW_ALL_HINTS,
    ViewerCommand.PAGE_UP,
    ViewerCommand.PAGE_DOWN,
    ViewerCommand.DELETE,
    ViewerCommand.RESCHEDULE_NOTE,
    ViewerCommand.ADD_NOTE,
    ViewerCommand.EXIT,
  };

  bool _available(ViewerCommand command) {
    final controller = widget.controller;
    if (_drawing ||
        !_allowedWhileDrawing(command) ||
        controller.isBusy ||
        controller.current == null ||
        (controller is ReviewSessionControllerAdapter &&
            controller.ratingPending)) {
      return false;
    }
    if (controller is CollectionReviewerSessionController &&
        !controller.ownsOpenCollection) {
      return false;
    }
    switch (command) {
      case ViewerCommand.FLAG_MENU:
      case ViewerCommand.BURY_MENU:
      case ViewerCommand.SUSPEND_MENU:
        return _inputBindings != null && !_choosingAction;
      case ViewerCommand.STATISTICS:
        return widget.onOpenStatistics != null;
      case ViewerCommand.DECK_OPTIONS:
        return widget.onOpenDeckOptions != null &&
            controller is CollectionReviewerSessionController;
      case ViewerCommand.RESET_PROGRESS:
        return controller is CollectionReviewerSessionController &&
            controller.collections.coreOwnsCollection;
      case ViewerCommand.SHOW_HINT:
      case ViewerCommand.SHOW_ALL_HINTS:
        return html
                .parseFragment(controller.visibleContent ?? '')
                .querySelectorAll('div.hint[id^="hint"]')
                .length >
            _shownHints;
      case ViewerCommand.PAGE_UP:
      case ViewerCommand.PAGE_DOWN:
        if (!_reviewScrollController.hasClients) return false;
        final pos = _reviewScrollController.position;
        return pos.hasContentDimensions &&
            (command == ViewerCommand.PAGE_UP
                    ? pos.extentBefore
                    : pos.extentAfter) >
                0;
      default:
        return controller is CollectionReviewerSessionController &&
            controller.ownsOpenCollection;
    }
  }

  Future<int?> _confirmChange(bool delete, int count, {bool reset = false}) {
    final s = AppLocalizations.of(context)!;
    int? days = delete || reset ? 0 : null;
    return showDialog<int>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            reset
                ? s.reviewResetProgress
                : delete
                ? s.browserDelete
                : s.batchDue,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (delete) Text('${s.browserModeNotes} · 1'),
                Text('${s.browserModeCards} · $count'),
                if (reset) Text('${s.browserModeCards} → ${s.browserNew}'),
                if (!delete && !reset)
                  TextField(
                    key: const Key('review-due-days'),
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: s.batchDays),
                    onChanged: (value) => update(() {
                      final n = RegExp(r'^[0-9]{1,5}$').hasMatch(value)
                          ? int.tryParse(value)
                          : null;
                      days = n != null && n <= 36500 ? n : null;
                    }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(s.cancel),
            ),
            FilledButton(
              key: const Key('review-confirm-change'),
              onPressed: days == null
                  ? null
                  : () => Navigator.pop(dialog, days),
              child: Text(delete ? s.browserDelete : s.batchCommit),
            ),
          ],
        ),
      ),
    );
  }

  bool _choosingAction = false;

  Future<void> _chooseAction(ViewerCommand command) async {
    final bindings = _inputBindings;
    if (bindings == null || _choosingAction || !_available(command)) return;
    final controller = widget.controller;
    final card = controller.current?.card;
    final phase = controller.phase;
    final boardIntent = _boardVisibilityIntent;
    final labels = controlLabels(AppLocalizations.of(context)!);
    final choices = switch (command) {
      ViewerCommand.FLAG_MENU => [
        for (final action in ViewerCommand.values)
          if (reviewerFlagCommandOperation(action) != null) action,
      ],
      ViewerCommand.BURY_MENU => [
        ViewerCommand.BURY_CARD,
        if (_available(ViewerCommand.BURY_NOTE)) ViewerCommand.BURY_NOTE,
      ],
      ViewerCommand.SUSPEND_MENU => [
        ViewerCommand.SUSPEND_CARD,
        ViewerCommand.SUSPEND_NOTE,
      ],
      _ => throw ArgumentError.value(command),
    };
    _choosingAction = true;
    ViewerCommand? selected;
    try {
      selected = await showDialog<ViewerCommand>(
        context: context,
        builder: (dialog) => SimpleDialog(
          title: Text(labels[command]!),
          children: [
            for (final choice in choices)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(dialog, choice),
                child: Text(labels[choice]!),
              ),
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog),
              child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
            ),
          ],
        ),
      );
    } finally {
      _choosingAction = false;
    }
    if (selected == null ||
        !mounted ||
        !identical(widget.controller, controller) ||
        !identical(bindings, _inputBindings) ||
        !identical(card, controller.current?.card) ||
        controller.phase != phase ||
        boardIntent != _boardVisibilityIntent ||
        !_available(command) ||
        !choices.contains(selected) ||
        !_allowedWhileDrawing(selected)) {
      return;
    }
    // Menu color choices set the flag. Direct shortcuts still toggle it.
    if (reviewerFlagCommandOperation(selected) case ReviewerToggleFlagCommand(
      :final flag,
    )) {
      await controller.setFlag(flag);
      return;
    }
    bindings._executeCommand(selected, controller);
  }

  void _tool(ViewerCommand command) {
    if (!_available(command)) return;
    if (_choiceMenus.contains(command)) {
      unawaited(_chooseAction(command));
      return;
    }
    if (command == ViewerCommand.STATISTICS) {
      _openStatistics();
      return;
    }
    switch (command) {
      case ViewerCommand.PAGE_UP:
      case ViewerCommand.PAGE_DOWN:
        final pos = _reviewScrollController.position;
        final delta =
            pos.viewportDimension *
            (command == ViewerCommand.PAGE_UP ? -0.9 : 0.9);
        _reviewScrollController.jumpTo(
          (pos.pixels + delta)
              .clamp(pos.minScrollExtent, pos.maxScrollExtent)
              .toDouble(),
        );
        return;
      case ViewerCommand.SHOW_HINT:
      case ViewerCommand.SHOW_ALL_HINTS:
        setState(
          () => _shownHints = command == ViewerCommand.SHOW_HINT
              ? _shownHints + 1
              : 0x7fffffff,
        );
        return;
      default:
        final controller =
            widget.controller as CollectionReviewerSessionController;
        if (command == ViewerCommand.EXIT) {
          _close();
          return;
        }
        if (command == ViewerCommand.BURY_NOTE) {
          unawaited(controller.buryNote());
          return;
        }
        final collections = controller.collections;
        final profile = collections.openProfileId;
        final backend = collections.coreBackend;
        final storage = collections.storage;
        bool current() =>
            mounted &&
            widget.controller == controller &&
            profile != null &&
            profile == collections.openProfileId &&
            identical(backend, collections.coreBackend) &&
            identical(storage, collections.storage);
        final editingAnswer = controller.phase == ReviewSessionPhase.answer;
        Future<void> refreshInput() async {
          if (!current()) return;
          final card = controller.current!.card;
          final question = card.questionHtml;
          // Keep the typed response only for this exact editor return.
          _typedAnswerCard = card;
          _typedAnswerComparisonRequest++;
          _typedAnswerComparisonHtml = null;
          _typedAnswerComparisonFailed = false;
          if (typeAnswerDeclarationForQuestion(question, 0) == null) {
            _typedAnswer = '';
            _typedAnswerEpoch++;
            return;
          }
          if (editingAnswer) {
            _typedAnswerComparisonHtml = '';
            try {
              final comparison = await controller.compareTypedAnswer(
                question: question,
                provided: _typedAnswer,
              );
              if (current() && identical(card, controller.current?.card)) {
                _typedAnswerComparisonHtml = comparison;
              }
            } on Object {
              if (current()) _typedAnswerComparisonFailed = true;
            }
          }
        }
        if (command == ViewerCommand.BROWSE ||
            command == ViewerCommand.DECK_OPTIONS) {
          var routeUndo = false;
          unawaited(
            controller.editCurrent(
              (id) async {
                if (!current()) return false;
                if (command == ViewerCommand.DECK_OPTIONS) {
                  routeUndo = await widget.onOpenDeckOptions!();
                } else {
                  final browser = CollectionCardBrowserController(collections);
                  final exact = int.tryParse(id.toString());
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (route) => CardBrowserScreen(
                        controller: browser,
                        launchDeckId: controller.deckId,
                        launchOption:
                            exact != null && exact.toString() == id.toString()
                            ? BrowserLaunchScrollToCard(exact)
                            : BrowserLaunchDeepLink('cid:$id'),
                        onClose: () => Navigator.of(route).pop(),
                      ),
                    ),
                  );
                  routeUndo = current() && browser.canUndoCollectionOperation;
                }
                return current();
              },
              rebuildQueue: true,
              refreshInput: refreshInput,
              canUndoRemoval: () => routeUndo,
            ),
          );
          return;
        }
        if (command == ViewerCommand.RESET_PROGRESS ||
            command == ViewerCommand.DELETE ||
            command == ViewerCommand.RESCHEDULE_NOTE) {
          final delete = command == ViewerCommand.DELETE;
          unawaited(
            controller.changeReviewCard(
              delete: delete,
              resetProgress: command == ViewerCommand.RESET_PROGRESS,
              isCurrent: current,
              confirm: (count) => _confirmChange(
                delete,
                count,
                reset: command == ViewerCommand.RESET_PROGRESS,
              ),
              unsupported: (limit) {
                if (current()) {
                  _showVoiceFeedback(
                    limit.describe(AppLocalizations.of(context)!),
                  );
                }
              },
            ),
          );
          return;
        }
        final editor = CollectionCardBrowserController(
          collections,
          selectedNewNoteDeckId: () => controller.deckId,
        );
        final addingNote = command == ViewerCommand.ADD_NOTE;
        final port = _ReviewEditor(editor, current, editor.finishReviewEdit);

        unawaited(
          controller.editCurrent(
            (cardId) async {
              if (!current()) return false;
              if (addingNote) {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => NoteEditorScreen.newNote(
                      newNotePort: _ReviewNewNoteEditor(editor, current),
                    ),
                  ),
                );
                // Adding a note does not edit the active card. Keep the
                // current question/answer, queue and timer intact on return.
                return false;
              }
              final id = await editor.resolveNoteIdForPreviewCard(
                BigInt.parse(cardId.toString()),
              );
              if (!mounted || !current()) return false;
              await Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => NoteEditorScreen(
                    port: port,
                    noteId: id,
                    openTags: command == ViewerCommand.TAG,
                  ),
                ),
              );
              return current() && port.attemptedSave;
            },
            flushEdit: port.retryFlush,
            refreshInput: refreshInput,
          ),
        );
    }
  }

  final ScrollController _reviewScrollController = ScrollController();
  bool _inputBindingsLoading = false;
  String? _scrollDirection;
  Duration? _pointerDownAt;
  final Set<int> _activePointers = {};
  int? _pointerId;
  int _pointerSequence = 0;
  int? _lastCompletedPointerSequence;
  Offset? _pointerStart;
  bool _suppressPointerSequence = false;
  int? _suppressPointerGestureSequence;
  bool _typeAnswerPointerSequence = false;
  String _typedAnswer = '';
  String? _typedAnswerComparisonHtml;
  bool _typedAnswerComparisonFailed = false;
  Object? _pointerCard;
  ReviewSessionPhase? _pointerPhase;
  bool _drawing = false;
  Object? _boardCard;
  var _boardKey = GlobalKey<ReviewerBoardState>();

  int _boardVisibilityIntent = 0;
  bool _boardVisibilityWaiting = false;
  bool _boardVisibilityUnresolved = false;
  bool _invalidControllerReplacement = false;
  late final ReviewerSessionController _boundController;
  int _linkPresentationGeneration = 0;
  Object? _linkCard;
  Object? _linkCardId;
  ReviewSessionPhase? _linkPhase;
  GlobalKey? _activeLinkHtmlKey;
  String? _linkRenderedHtml;
  DialogRoute<void>? _linkDialog;
  bool _linkLaunchInFlight = false;
  StreamSubscription<Object>? _linkOwnerChanges;

  ReviewerWhiteboardOwner? get _whiteboardOwner {
    final profile = widget.profileId;
    final deck = widget.selectedStudyDeckId;
    if (profile == null ||
        profile.isEmpty ||
        deck == null ||
        deck <= Int64.ZERO) {
      return null;
    }
    return (profileId: profile, selectedDeckId: deck);
  }

  void _syncDrawingPause() {
    final session = _boundController;
    if (session is ReviewSessionControllerAdapter) {
      // The adapter's drawing gate also cancels pending auto-advance jobs.
      // Do not run an automatic rating while visibility is unresolved.
      session.setDrawing(_drawing || _boardVisibilityUnresolved);
    }
  }

  Future<void> _restoreDrawing() async {
    final intent = ++_boardVisibilityIntent;
    final owner = _whiteboardOwner;
    if (owner == null) {
      _boardVisibilityWaiting = false;
      _boardVisibilityUnresolved = false;
      _syncDrawingPause();
      return;
    }
    final controller = _boundController;
    final preferences = widget.whiteboardPreferences;
    _boardVisibilityWaiting = true;
    _boardVisibilityUnresolved = true;
    _syncDrawingPause();
    bool current() =>
        mounted &&
        !_invalidControllerReplacement &&
        intent == _boardVisibilityIntent &&
        identical(widget.controller, controller) &&
        identical(widget.whiteboardPreferences, preferences) &&
        _whiteboardOwner == owner;
    try {
      // Bound this wait even if a predecessor write for this key is hung.
      final visible = await preferences
          .load(owner)
          .timeout(ReviewerWhiteboardPreferences._readTimeout);
      if (!current()) return;
      setState(() {
        _boardVisibilityWaiting = false;
        _boardVisibilityUnresolved = false;
        _drawing = visible;
      });
      // Known hidden must release the pause even if the screen was already
      // hidden. Known visible retains the existing drawing protection.
      _syncDrawingPause();
    } catch (_) {
      if (!current()) return;
      // A failed or timed-out read must not deadlock manual review. Keep
      // automatic advance paused until the user explicitly chooses a state.
      setState(() => _boardVisibilityWaiting = false);
    }
  }

  void _toggleDrawing() {
    if (_invalidControllerReplacement) return;
    _reviewFocus.requestFocus();
    ++_boardVisibilityIntent;
    setState(() {
      _boardVisibilityWaiting = false;
      _boardVisibilityUnresolved = false;
      _drawing = !_drawing;
    });
    _syncDrawingPause();
    final owner = _whiteboardOwner;
    if (owner != null) {
      // Capture immutable ownership and user intent before the asynchronous write.
      unawaited(
        widget.whiteboardPreferences
            .save(owner, _drawing)
            .catchError((Object _) {}),
      );
    }
  }

  @override
  void didUpdateWidget(covariant ReviewerScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A session owns its State, listener and answer override. The production
    // Deck Picker keys this route by owner and session identity.
    if (_invalidControllerReplacement ||
        !identical(widget.controller, _boundController)) {
      if (!_invalidControllerReplacement) {
        _invalidControllerReplacement = true;
        _invalidateLinkPresentation();
        ++_boardVisibilityIntent;
        ++_generation;
        _boardVisibilityUnresolved = true;
        _syncDrawingPause();
        _boundController.stopAutoAdvance();
        unawaited(_wake.update(false));
      }
      return;
    }
    if (!identical(oldWidget.finishedCustomStudy, widget.finishedCustomStudy)) {
      _bindFinishedCustomStudy();
    }
    if (oldWidget.profileId != widget.profileId ||
        oldWidget.selectedStudyDeckId != widget.selectedStudyDeckId ||
        !identical(oldWidget.linkLauncher, widget.linkLauncher) ||
        !identical(
          oldWidget.testLinkOwnerCurrent,
          widget.testLinkOwnerCurrent,
        )) {
      _invalidateLinkPresentation();
    }
    if (oldWidget.profileId != widget.profileId ||
        oldWidget.selectedStudyDeckId != widget.selectedStudyDeckId ||
        !identical(
          oldWidget.whiteboardPreferences,
          widget.whiteboardPreferences,
        )) {
      ++_boardVisibilityIntent;
      _drawing = false;
      _boardKey = GlobalKey<ReviewerBoardState>();
      unawaited(_restoreDrawing());
    }
  }

  final _reviewFocus = FocusNode();
  Object? _typedAnswerCard;
  int _typedAnswerEpoch = 0;
  int _typedAnswerRevision = 0;
  int _typedAnswerComparisonRequest = 0;
  late final ReviewerVoiceRecording _voiceRecording;
  Object? _voiceRecordingCard;
  bool _voiceSessionHadNoCard = true;
  ReviewSessionPhase? _lastReportedPhase;
  ReviewerDisplayPreferences get _display =>
      _inputBindings?.display ?? const ReviewerDisplayPreferences();
  bool _resumed = true;
  bool _visible = false;
  late final _wake = ReviewWakeLock(
    widget.toggleWakeLock ??
        (enable) async {
          await WakelockPlus.toggle(enable: enable);
          if (enable && !await WakelockPlus.enabled) {
            throw StateError('Wake lock unavailable');
          }
        },
    () {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.displayUnavailable),
        ),
      );
    },
  );
  void _syncWake() {
    if (_invalidControllerReplacement) return;
    unawaited(
      _wake.update(
        _display.keepScreenOn &&
            _visible &&
            _resumed &&
            widget.controller.current?.card != null &&
            widget.controller.phase != ReviewSessionPhase.finished,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _boundController = widget.controller;
    _bindFinishedCustomStudy();
    _refreshLinkPresentation();
    final bound = _boundController;
    if (bound is CollectionReviewerSessionController) {
      _linkOwnerChanges = bound.linkNavigationOwnerChanges.listen((_) {
        if (mounted && !bound.isLinkNavigationOwnerCurrent(widget.profileId)) {
          _invalidateLinkPresentation();
        }
      });
    }
    controlsRevision.addListener(_reloadControls);
    _voiceRecording = widget.voiceRecording ?? ReviewerVoiceRecording();
    WidgetsBinding.instance.addObserver(this);
    _lastReportedPhase = widget.controller.phase;
    widget.controller.addListener(_onControllerChanged);
    if (widget.controller is ReviewerAnswerRevealOverride) {
      (widget.controller as ReviewerAnswerRevealOverride)
          .setAnswerRevealOverride(() => _showTypedAnswer(widget.controller));
    }
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      didChangeAppLifecycleState(lifecycle);
    }
    unawaited(_restoreDrawing());
    _startSession();
  }

  Future<void> _startSession() async {
    final checkpoint = widget.resumeCheckpoint;
    final profileId = widget.profileId;
    if (checkpoint != null && profileId != null) {
      await widget.controller.resumeFromCheckpoint(
        checkpoint,
        profileId: profileId,
      );
    } else {
      await widget.controller.start();
    }
    if (!mounted || _invalidControllerReplacement) return;
    _reportShowingAnswer();
  }

  void _onControllerChanged() {
    if (_invalidControllerReplacement) return;
    if (widget.controller.phase != ReviewSessionPhase.finished ||
        widget.controller.isBusy ||
        widget.controller.error != null) {
      _invalidateFinishedCustomStudyEligibility();
    }
    _refreshLinkPresentation();
    _reportShowingAnswer();
  }

  void _reportShowingAnswer() {
    final controller = widget.controller;
    if (controller is ReviewSessionControllerAdapter &&
        controller.ratingPending) {
      widget.onShowingAnswerChanged?.call(false);
      return;
    }
    final phase = widget.controller.phase;
    if (_lastReportedPhase == phase) return;
    _lastReportedPhase = phase;
    if (phase == ReviewSessionPhase.question ||
        phase == ReviewSessionPhase.finished ||
        phase == ReviewSessionPhase.answer) {
      widget.onShowingAnswerChanged?.call(phase == ReviewSessionPhase.answer);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_invalidControllerReplacement) return;
    _visible = ModalRoute.isCurrentOf(context) ?? true;
    _syncWake();
    if (_inputBindingsLoading || _inputBindings != null) return;
    _inputBindingsLoading = true;
    unawaited(_loadInputBindings());
  }

  int _generation = 0;
  void _reloadControls() {
    if (_invalidControllerReplacement) return;
    unawaited(_loadInputBindings());
  }

  Future<void> _loadInputBindings() async {
    final generation = ++_generation;
    try {
      final preferences = SharedPreferencesAsync();
      final bindings = await _ReviewerInputBindings.load(
        preferences,
        widget.controller,
        strings: AppLocalizations.of(context)!,
        allowCommand: _allowedWhileDrawing,
        handleToolCommand: (command) {
          final phase = widget.controller.phase;
          if (widget.controller.current?.card == null ||
              (phase != ReviewSessionPhase.question &&
                  phase != ReviewSessionPhase.answer)) {
            return false;
          }
          final strings = AppLocalizations.of(context)!;
          if (_tools.contains(command)) {
            _tool(command);
            return true;
          }
          if (command == ViewerCommand.TOGGLE_WHITEBOARD) {
            _toggleDrawing();
            return true;
          }
          final board = _boardKey.currentState;
          if (_drawing &&
              board != null &&
              identical(_boardCard, widget.controller.current?.card)) {
            switch (command) {
              case ViewerCommand.TOGGLE_ERASER:
                board.toggleEraser();
                return true;
              case ViewerCommand.CLEAR_WHITEBOARD:
                board.clearInk();
                return true;
              case ViewerCommand.CHANGE_WHITEBOARD_PEN_COLOR:
                board.chooseColor();
                return true;
              default:
                break;
            }
          }
          switch (reviewerVoiceCommandOperation(command)) {
            case ReviewerVoiceCommandOperation.record:
              unawaited(_toggleReviewerVoice(strings));
              return true;
            case ReviewerVoiceCommandOperation.save:
              unawaited(_saveReviewerVoice(strings));
              return true;
            case ReviewerVoiceCommandOperation.replay:
              unawaited(_toggleReviewerVoicePlayback(strings));
              return true;
            case null:
              return false;
          }
        },
        showFeedback: (message) {
          if (!mounted || message.isEmpty) return;
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message)));
        },
        openCardInfoAction: _executeCardInfoAction,
        showAnswer: () =>
            _showTypedAnswer(widget.controller, revealAfterFailure: true),
      );
      if (!mounted || generation != _generation) {
        bindings.gestureParser.dispose();
        return;
      }
      _inputBindings?.gestureParser.dispose();
      setState(() => _inputBindings = bindings);
    } catch (_) {
      if (!mounted) return;
      _inputBindingsLoading = false;
      final strings = AppLocalizations.of(context)!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(strings.reviewerActionFailed),
              action: SnackBarAction(
                label: strings.tryAgain,
                onPressed: () {
                  if (!mounted || _inputBindingsLoading) return;
                  _inputBindingsLoading = true;
                  unawaited(_loadInputBindings());
                },
              ),
            ),
          );
      });
    }
  }

  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final inputBindings = _inputBindings;
    if (event is KeyUpEvent || inputBindings == null) {
      return KeyEventResult.ignored;
    }
    final kb = HardwareKeyboard.instance;
    final action =
        inputBindings.boardKeys[event.logicalKey.keyLabel.toUpperCase()];
    if (_drawing &&
        action != null &&
        !kb.isAltPressed &&
        !kb.isControlPressed &&
        !kb.isMetaPressed &&
        !kb.isShiftPressed) {
      if (_isEditableControlFocused()) return KeyEventResult.ignored;
      if (event is KeyDownEvent &&
          !_reviewBlocked(widget.controller) &&
          ModalRoute.of(context)?.isCurrent == true) {
        final board = _boardKey.currentState;
        if (action == 'HIDE') {
          if (board != null && board.pointer == null) _toggleDrawing();
        } else {
          board?.shortcut(action);
        }
      }
      return KeyEventResult.handled;
    }
    final handled = inputBindings.dispatchKey(
      event,
      widget.controller,
      isInputFocused: _isEditableControlFocused(),
    );
    return handled ? KeyEventResult.handled : KeyEventResult.ignored;
  }

  bool _isEditableControlFocused() {
    var context = FocusManager.instance.primaryFocus?.context;
    while (context != null) {
      if (context.widget is EditableText) return true;
      var parentContext = context;
      context.visitAncestorElements((element) {
        parentContext = element;
        return false;
      });
      if (identical(parentContext, context)) break;
      context = parentContext;
    }
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_invalidControllerReplacement) return;
    _resumed = state == AppLifecycleState.resumed;
    _syncWake();
    if (shouldResetReviewerVoiceForLifecycle(
      isResumed: state == AppLifecycleState.resumed,
      isInactive: state == AppLifecycleState.inactive,
      microphonePermissionPending:
          _voiceRecording.isRequestingMicrophonePermission,
    )) {
      unawaited(_voiceRecording.reset());
    }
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

  void _executeCardInfoAction(ReviewerViewAction action) {
    final route = reviewerViewActionRoute(
      action,
      showingAnswer: widget.controller.phase == ReviewSessionPhase.answer,
    );
    final cardId = switch (route.operation) {
      ReviewerViewActionOperation.openCardInfo =>
        widget.controller.current?.schedulingSnapshot,
      ReviewerViewActionOperation.openPreviousCardInfo =>
        widget.controller.previousAnsweredCardId,
      _ => null,
    };
    if (cardId == null) {
      if (route.operation == ReviewerViewActionOperation.openPreviousCardInfo) {
        final strings = AppLocalizations.of(context)!;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(strings.reviewerPreviousCardInfoUnavailable),
            ),
          );
      }
      return;
    }
    widget.onOpenCardInfo?.call(BigInt.parse(cardId.toString()));
  }

  void _openStatistics() {
    final controller = widget.controller;
    if (_drawing || _reviewBlocked(controller)) return;
    final route = reviewerViewActionRoute(
      ReviewerViewAction.STATISTICS,
      showingAnswer: widget.controller.phase == ReviewSessionPhase.answer,
    );
    if (route.operation == ReviewerViewActionOperation.openStatistics &&
        reviewerStatisticsDestination() ==
            ReviewerStatisticsDestination.openStatistics) {
      final show = widget.onOpenStatistics;
      if (show == null) return;
      if (controller is CollectionReviewerSessionController &&
          controller.current != null) {
        if (!controller.ownsOpenCollection) return;
        unawaited(
          controller.editCurrent((_) async {
            if (mounted && controller.ownsOpenCollection) await show();
            return false;
          }),
        );
      } else {
        show();
      }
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
                strings.reviewerTimeboxDuration(minutes),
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
    _invalidateLinkPresentation();
    unawaited(_linkOwnerChanges?.cancel());
    ++_boardVisibilityIntent;
    unawaited(_wake.update(false));
    controlsRevision.removeListener(_reloadControls);
    _reviewFocus.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _boundController.removeListener(_onControllerChanged);
    if (_boundController is ReviewerAnswerRevealOverride) {
      (_boundController as ReviewerAnswerRevealOverride)
          .setAnswerRevealOverride(null);
    }
    _answerTimerTicker?.cancel();
    _inputBindings?.gestureParser.dispose();
    _reviewScrollController.dispose();
    _boundController.stopAutoAdvance();
    unawaited(_finishedCustomStudyChanges?.cancel());
    _invalidateFinishedCustomStudyEligibility();
    unawaited(_voiceRecording.close());
    _boundController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    if (_invalidControllerReplacement) {
      return Scaffold(
        appBar: AppBar(
          title: Text(strings.reviewerTitle),
          leading: BackButton(onPressed: _close),
        ),
        body: const Center(
          child: Text('Study session changed. Close and reopen the reviewer.'),
        ),
      );
    }
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        _syncWake();
        _reportShowingAnswer();
        final currentCard = controller.current?.card;
        final shouldResetVoice = reviewerVoiceSessionRequiresReset(
          finished: controller.phase == ReviewSessionPhase.finished,
          previousCard: _voiceRecordingCard,
          currentCard: currentCard,
          previousSessionHadNoCard: _voiceSessionHadNoCard,
        );
        if (shouldResetVoice) {
          if (_voiceRecordingCard != null ||
              _voiceRecording.state != ReviewerVoiceState.idle) {
            unawaited(_voiceRecording.reset());
          }
        }
        _voiceRecordingCard = controller.phase == ReviewSessionPhase.finished
            ? null
            : currentCard;
        _voiceSessionHadNoCard =
            currentCard == null ||
            controller.phase == ReviewSessionPhase.finished;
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
        final showTopbar = _inputBindings?.showTopbar ?? true;
        return Focus(
          autofocus: true,
          focusNode: _reviewFocus,
          onKeyEvent: _onKeyEvent,
          child: Scaffold(
            appBar: showTopbar
                ? AppBar(
                    title: Text(strings.reviewerTitle),
                    actions: [
                      if (widget.onOpenStatistics != null)
                        IconButton(
                          tooltip: strings.statistics,
                          onPressed: _drawing || _reviewBlocked(controller)
                              ? null
                              : _openStatistics,
                          icon: const Icon(Icons.bar_chart),
                        ),
                      if (widget.onOpenCardInfo != null &&
                          (controller.phase == ReviewSessionPhase.question ||
                              controller.phase == ReviewSessionPhase.answer))
                        PopupMenuButton<ReviewerViewAction>(
                          key: const ValueKey('reviewer-card-info-menu'),
                          tooltip: strings.reviewerCardInfoActions,
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: ReviewerViewAction.CARD_INFO,
                              child: Text(strings.cardInfoTitle),
                            ),
                            PopupMenuItem(
                              value: ReviewerViewAction.PREVIOUS_CARD_INFO,
                              child: Text(strings.reviewerPreviousCardInfo),
                            ),
                          ],
                          enabled: !_drawing && !_reviewBlocked(controller),
                          onOpened: _captureMenu,
                          onSelected: (action) {
                            if (!_drawing &&
                                !_reviewBlocked(controller) &&
                                _menuPhase == controller.phase &&
                                identical(
                                  _menuCard,
                                  controller.current?.card,
                                )) {
                              _executeCardInfoAction(action);
                            }
                          },
                          icon: const Icon(Icons.info_outline),
                        ),
                      IconButton(
                        tooltip: strings.reviewerAutoAdvance,
                        isSelected: controller.isAutoAdvanceEnabled,
                        onPressed: _drawing || controller.isBusy
                            ? null
                            : () async {
                                final message = await controller
                                    .toggleAutoAdvance(
                                      activatedMessage:
                                          strings.reviewerAutoAdvanceActivated,
                                      deactivatedMessage: strings
                                          .reviewerAutoAdvanceDeactivated,
                                    );
                                if (!context.mounted || message.isEmpty) return;
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(content: Text(message)),
                                  );
                              },
                        icon: const Icon(Icons.timer_outlined),
                        selectedIcon: const Icon(Icons.timer),
                      ),
                    ],
                    leading: IconButton(
                      tooltip: strings.reviewerBack,
                      onPressed: _close,
                      icon: const Icon(Icons.arrow_back),
                    ),
                  )
                : null,
            body: SafeArea(
              child: Column(
                children: [
                  if (!showTopbar)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: strings.reviewerBack,
                        onPressed: _close,
                        icon: const Icon(Icons.arrow_back),
                      ),
                    ),
                  Expanded(child: _body(controller, strings)),
                ],
              ),
            ),
          ),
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
      final action = widget.finishedCustomStudy;
      final route = ModalRoute.of(context);
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: FutureBuilder<bool>(
            future: _finishedCustomStudyFuture(),
            builder: (context, snapshot) {
              final available =
                  snapshot.connectionState == ConnectionState.done &&
                  snapshot.data == true &&
                  action != null &&
                  route != null &&
                  _finishedCustomStudyCurrent(action, route);
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.reviewerNoCards, textAlign: TextAlign.center),
                  if (controller is ReviewSessionControllerAdapter &&
                      controller.canUndoFinishedReview)
                    TextButton(
                      onPressed:
                          controller.isBusy || _openingFinishedCustomStudy
                          ? null
                          : controller.undo,
                      child: Text(strings.controlsUndo),
                    ),
                  const SizedBox(height: 16),
                  if (available) ...[
                    FilledButton(
                      key: const ValueKey('reviewer-finished-custom-study'),
                      onPressed: _openingFinishedCustomStudy || !route.isCurrent
                          ? null
                          : () => _openFinishedCustomStudy(action, route),
                      child: Text(strings.customStudy),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: _close,
                      child: Text(strings.backToDecks),
                    ),
                  ] else
                    FilledButton(
                      onPressed: _close,
                      child: Text(strings.backToDecks),
                    ),
                ],
              );
            },
          ),
        ),
      );
    }

    if (!identical(_hintCard, controller.current?.card) ||
        _hintPhase != controller.phase) {
      _hintCard = controller.current?.card;
      _hintPhase = controller.phase;
      _shownHints = 0;
    }
    final content = controller.visibleContent;
    if (content == null) return const SizedBox.shrink();
    if (!identical(_boardCard, controller.current?.card)) {
      _boardCard = controller.current?.card;
      final presented = _boardCard;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            identical(presented, _boardCard) &&
            _reviewScrollController.hasClients) {
          _reviewScrollController.jumpTo(
            _reviewScrollController.position.minScrollExtent,
          );
        }
      });
      _boardKey = GlobalKey<ReviewerBoardState>();
    }
    final boardIntent = _boardVisibilityIntent;
    final boardKey = _boardKey;
    final boardCard = _boardCard;
    final boardOwner = _whiteboardOwner;
    bool boardExportOwnerCurrent() =>
        mounted &&
        !_invalidControllerReplacement &&
        _drawing &&
        identical(widget.controller, controller) &&
        identical(_boardKey, boardKey) &&
        identical(controller.current?.card, boardCard) &&
        _whiteboardOwner == boardOwner &&
        _boardVisibilityIntent == boardIntent &&
        ModalRoute.of(context)?.isCurrent == true &&
        (controller is! CollectionReviewerSessionController ||
            controller.isWhiteboardExportOwnerCurrent);
    final voiceControlsAvailable =
        controller.current?.card != null &&
        (controller.phase == ReviewSessionPhase.question ||
            controller.phase == ReviewSessionPhase.answer);
    final answerButtonPosition =
        _inputBindings?.answerButtonPosition ?? 'bottom';
    return Column(
      children: [
        if (answerButtonPosition == 'top') _answerControls(controller, strings),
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
        if (_boardVisibilityUnresolved && !_boardVisibilityWaiting)
          const Padding(
            padding: EdgeInsets.all(8),
            child: Text(
              'Whiteboard preference unavailable. Automatic advance is paused until you toggle the whiteboard.',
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
        if ((_inputBindings?.showAudioPlayButtons ?? true) &&
            controller.hasAudioOnVisibleSide)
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
          child: Stack(
            fit: StackFit.expand,
            children: [
              _reviewContent(content, controller),
              Offstage(
                offstage: !_drawing,
                child: ReviewerWhiteboard(
                  key: _boardKey,
                  visible: _drawing,
                  saver: widget.whiteboardSaver,
                  encoder: widget.whiteboardEncoder,
                  exportOwnerCurrent: boardExportOwnerCurrent,
                ),
              ),
            ],
          ),
        ),
        ValueListenableBuilder<ReviewerVoiceState>(
          valueListenable: _voiceRecording.stateListenable,
          builder: (context, voiceState, _) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              alignment: WrapAlignment.center,
              children: [
                PopupMenuButton<ViewerCommand>(
                  onOpened: _captureMenu,
                  key: const Key('review-tools'),
                  enabled:
                      voiceControlsAvailable &&
                      !_reviewBlocked(controller) &&
                      !_invalidControllerReplacement &&
                      !_drawing &&
                      (!_boardVisibilityWaiting || _tools.any(_available)),
                  icon: const Icon(Icons.more_horiz),
                  itemBuilder: (_) => [
                    for (final action in _tools)
                      if (_available(action))
                        PopupMenuItem(
                          value: action,
                          child: Text(controlLabels(strings)[action]!),
                        ),
                    for (final action in ViewerCommand.values)
                      if (reviewerFlagCommandOperation(action) != null &&
                          _allowedWhileDrawing(action))
                        PopupMenuItem(
                          value: action,
                          child: Text(controlLabels(strings)[action]!),
                        ),
                  ],
                  onSelected: (action) {
                    if (!_drawing &&
                        !_reviewBlocked(controller) &&
                        _allowedWhileDrawing(action) &&
                        _menuBoardIntent == _boardVisibilityIntent &&
                        _menuPhase == controller.phase &&
                        identical(_menuCard, controller.current?.card) &&
                        !_dispatchFlag(action, controller)) {
                      _tool(action);
                    }
                  },
                ),
                if (_inputBindings case final bindings?
                    when bindings.pinned.isNotEmpty)
                  PopupMenuButton<ViewerCommand>(
                    onOpened: _captureMenu,
                    tooltip: strings.controlsToolbar,
                    icon: const Icon(Icons.bolt),
                    enabled:
                        voiceControlsAvailable && !_reviewBlocked(controller),
                    itemBuilder: (_) => [
                      for (final action in bindings.pinned)
                        PopupMenuItem(
                          value: action,
                          enabled:
                              !_allowedWhileDrawing(
                                bindings.userButtons[action] ?? action,
                              )
                              ? false
                              : isUserButton(action)
                              ? bindings.userButtons.containsKey(action) &&
                                    (!_tools.contains(
                                          bindings.userButtons[action],
                                        ) ||
                                        _available(
                                          bindings.userButtons[action]!,
                                        ))
                              : _tools.contains(action)
                              ? _available(action)
                              : _drawing ||
                                    !const {
                                      ViewerCommand.TOGGLE_ERASER,
                                      ViewerCommand.CLEAR_WHITEBOARD,
                                      ViewerCommand.CHANGE_WHITEBOARD_PEN_COLOR,
                                    }.contains(action),
                          child: Text(controlLabels(strings)[action]!),
                        ),
                    ],
                    onSelected: (action) {
                      if (_menuBoardIntent == _boardVisibilityIntent &&
                          _menuPhase == controller.phase &&
                          identical(_menuCard, controller.current?.card)) {
                        bindings._executeCommand(action, controller);
                      }
                    },
                  ),
                IconButton(
                  tooltip: _drawing ? strings.boardHide : strings.boardOpen,
                  isSelected: _drawing,
                  icon: const Icon(Icons.draw_outlined),
                  onPressed: voiceControlsAvailable ? _toggleDrawing : null,
                ),
                // Keep controls inert until asynchronous card cleanup completes.
                IconButton(
                  tooltip: voiceState == ReviewerVoiceState.recording
                      ? strings.reviewerStopVoiceRecording
                      : strings.reviewerRecordVoice,
                  onPressed:
                      voiceControlsAvailable &&
                          voiceState != ReviewerVoiceState.resetting &&
                          voiceState != ReviewerVoiceState.saving
                      ? () => unawaited(_toggleReviewerVoice(strings))
                      : null,
                  icon: Icon(
                    voiceState == ReviewerVoiceState.recording
                        ? Icons.stop_circle_outlined
                        : Icons.mic,
                  ),
                ),
                IconButton(
                  tooltip: strings.reviewerSaveVoice,
                  onPressed:
                      voiceControlsAvailable &&
                          voiceState == ReviewerVoiceState.recording
                      ? () => unawaited(_saveReviewerVoice(strings))
                      : null,
                  icon: const Icon(Icons.save_outlined),
                ),
                IconButton(
                  tooltip: voiceState == ReviewerVoiceState.playing
                      ? strings.reviewerStopVoicePlayback
                      : strings.reviewerReplayVoice,
                  onPressed:
                      voiceControlsAvailable &&
                          (voiceState == ReviewerVoiceState.saved ||
                              voiceState == ReviewerVoiceState.playing)
                      ? () => unawaited(_toggleReviewerVoicePlayback(strings))
                      : null,
                  icon: Icon(
                    voiceState == ReviewerVoiceState.playing
                        ? Icons.stop
                        : Icons.play_arrow,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (answerButtonPosition == 'bottom')
          _answerControls(controller, strings),
      ],
    );
  }

  Widget _answerControls(
    ReviewerSessionController controller,
    AppLocalizations strings,
  ) {
    if (!(_inputBindings?.showAnswerButtons ?? true)) {
      return const SizedBox.shrink();
    }
    final factor = _display.answerButtonSize / 100;
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .36,
      ),
      child: SingleChildScrollView(
        child: FilledButtonTheme(
          data: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: Size(64, 48 * factor),
              tapTargetSize: MaterialTapTargetSize.padded,
              textStyle: theme.textTheme.labelLarge?.apply(
                fontSizeFactor: factor,
              ),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: controller.phase == ReviewSessionPhase.answer
                  ? _ratings(controller, strings)
                  : SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: controller.isBusy || _boardVisibilityWaiting
                            ? null
                            : () => unawaited(
                                _showTypedAnswer(
                                  controller,
                                  revealAfterFailure: true,
                                ),
                              ),
                        child: Text(strings.reviewerShowAnswer),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  void _refreshLinkPresentation() {
    final controller = _boundController;
    final card = controller.current?.card;
    final id = controller.current?.schedulingSnapshot;
    final phase = controller.phase;
    if (!identical(_linkCard, card) ||
        _linkCardId != id ||
        _linkPhase != phase) {
      _linkCard = card;
      _linkCardId = id;
      _linkPhase = phase;
      _invalidateLinkPresentation();
    }
  }

  void _invalidateLinkPresentation() {
    ++_linkPresentationGeneration;
    _activeLinkHtmlKey = null;
    _linkRenderedHtml = null;
    final dialog = _linkDialog;
    if (dialog == null) return;
    // A listener can run during an animated rebuild. Remove exactly our
    // own stale route after layout, never pop a different route.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = dialog.navigator;
      if (identical(_linkDialog, dialog) &&
          navigator != null &&
          navigator.mounted &&
          dialog.isActive) {
        navigator.removeRoute(dialog);
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  bool _linkNavigationOwnerCurrent(ReviewerSessionController controller) =>
      controller is CollectionReviewerSessionController
      ? controller.isLinkNavigationOwnerCurrent(widget.profileId)
      : widget.testLinkOwnerCurrent?.call() == true;

  void _linkNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openReviewerExternalLink(
    Uri uri,
    ModalRoute<dynamic> reviewerRoute,
    bool Function() samePresentation,
  ) async {
    if (_linkDialog != null ||
        _linkLaunchInFlight ||
        !samePresentation() ||
        !reviewerRoute.isCurrent) {
      return;
    }
    final navigator = reviewerRoute.navigator;
    if (navigator == null || !navigator.mounted) return;
    final launcher = widget.linkLauncher;
    var consumed = false;
    late final DialogRoute<void> dialog;
    bool ownDialog() =>
        mounted &&
        identical(_linkDialog, dialog) &&
        identical(dialog.navigator, navigator) &&
        navigator.mounted &&
        dialog.isActive &&
        dialog.isCurrent;

    void closeOwned() {
      if (ownDialog()) navigator.removeRoute(dialog);
    }

    void confirm() {
      if (!ownDialog()) return;
      if (consumed ||
          _linkLaunchInFlight ||
          !samePresentation() ||
          !reviewerRoute.isActive ||
          !identical(reviewerRoute.navigator, navigator) ||
          !identical(launcher, widget.linkLauncher)) {
        closeOwned();
        return;
      }
      consumed = true;
      _linkLaunchInFlight = true;
      // Invoke within the actual Confirm gesture, before an await or route
      // completion. Web browser activation otherwise may already be lost.
      Future<bool> request;
      try {
        request = launcher(uri);
      } on Object {
        request = Future<bool>.value(false);
      }
      closeOwned();
      unawaited(() async {
        var accepted = false;
        try {
          accepted = await request;
        } on Object {
          // The system did not confirm acceptance of the request.
        } finally {
          _linkLaunchInFlight = false;
        }
        if (!accepted && samePresentation() && reviewerRoute.isCurrent) {
          _linkNotice('Unable to open this link.');
        }
      }());
    }

    final strings = AppLocalizations.of(context)!;
    dialog = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Open external link?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(uri.host),
              const SizedBox(height: 8),
              SelectableText(uri.toString()),
              const SizedBox(height: 8),
              const Text(
                'This will request the system browser to open the link.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: closeOwned,
            child: Text(strings.deckPickerCancel),
          ),
          FilledButton(
            key: const ValueKey('reviewer-link-confirm'),
            onPressed: confirm,
            child: const Text('Open link'),
          ),
        ],
      ),
    );
    _linkDialog = dialog;
    try {
      await navigator.push(dialog);
    } finally {
      if (identical(_linkDialog, dialog)) _linkDialog = null;
    }
  }

  void _handleReviewerLink(
    String? href, {
    required ReviewerSessionController controller,
    required GlobalKey renderKey,
    required String renderedHtml,
    required ModalRoute<dynamic>? reviewerRoute,
    required bool Function() samePresentation,
  }) {
    // Preserve the existing pointer suppression and playsound dispatch.
    _suppressPointerGestureSequence = _lastCompletedPointerSequence;
    final target = classifyReviewerLink(href);
    if (target.kind == ReviewerLinkKind.audio) {
      controller.playAudioLink(href!);
      return;
    }
    if (!samePresentation() ||
        reviewerRoute?.isCurrent != true ||
        !identical(_activeLinkHtmlKey, renderKey)) {
      return;
    }
    switch (target.kind) {
      case ReviewerLinkKind.audio:
        return;
      case ReviewerLinkKind.blocked:
        _linkNotice('This link is not supported in the reviewer.');
        return;
      case ReviewerLinkKind.anchor:
        final id = target.fragment!;
        final matches = html
            .parseFragment(renderedHtml)
            .querySelectorAll('*')
            .where((element) => element.attributes['id'] == id);
        final anchor = matches.length == 1
            ? AnchorKey.forId(renderKey, id)?.currentContext
            : null;
        if (anchor == null || !anchor.mounted) {
          _linkNotice('The target anchor is unavailable on this card.');
          return;
        }
        // AnchorKey is scoped by the exact mounted Html parser key.
        // Zero-duration scroll has no asynchronous stale animation.
        unawaited(
          Scrollable.ensureVisible(anchor).catchError((Object _) {
            if (samePresentation() && reviewerRoute?.isCurrent == true) {
              _linkNotice('The target anchor is unavailable on this card.');
            }
          }),
        );
        return;
      case ReviewerLinkKind.external:
        unawaited(
          _openReviewerExternalLink(
            target.uri!,
            reviewerRoute!,
            samePresentation,
          ),
        );
        return;
    }
  }

  Widget _reviewContent(String content, ReviewerSessionController controller) {
    _refreshLinkPresentation();
    final currentCard = controller.current?.card;
    if (!identical(currentCard, _typedAnswerCard)) {
      _typedAnswerCard = currentCard;
      _typedAnswerEpoch++;
      _typedAnswer = '';
      _typedAnswerComparisonHtml = null;
      _typedAnswerComparisonFailed = false;
      _typedAnswerRevision++;
      _typedAnswerComparisonRequest++;
    }
    final showingQuestion = controller.phase == ReviewSessionPhase.question;
    final typeAnswerNoSuggest =
        showingQuestion &&
        (typeAnswerDeclarationForQuestion(content, 0)?.modifiers.noSuggest ??
            false);
    final renderedContent = showingQuestion
        ? filterReviewerTypeAnswerQuestion(content, font: '', fontSize: 0)
        : _typedAnswerComparisonHtml == null
        ? content
        : filterTypeAnswerAnswer(content, _typedAnswerComparisonHtml!);
    final renderedCardContent = (_inputBindings?.showAudioPlayButtons ?? true)
        ? renderedContent
        : reviewerHtmlWithoutAudioPlayLinks(renderedContent);
    return Builder(
      builder: (gestureContext) => NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollUpdateNotification &&
              notification.scrollDelta != null &&
              notification.scrollDelta != 0) {
            _scrollDirection = notification.metrics.axis == Axis.horizontal
                ? 'h'
                : 'v';
          }
          return false;
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (event) {
            _activePointers.add(event.pointer);
            if (_activePointers.length > 1) {
              _suppressPointerSequence = true;
              _pointerId = null;
              _pointerStart = null;
              return;
            }
            if (_suppressPointerSequence) return;
            if (_pointerId != null) return;
            _pointerSequence++;
            _pointerCard = controller.current?.card;
            _pointerPhase = controller.phase;
            _pointerId = event.pointer;
            _pointerStart = event.localPosition;
            _pointerDownAt = event.timeStamp;
            _scrollDirection = null;
          },
          onPointerUp: (event) {
            _activePointers.remove(event.pointer);
            if (_suppressPointerSequence) {
              if (_activePointers.isEmpty) {
                _suppressPointerSequence = false;
                _typeAnswerPointerSequence = false;
                _pointerDownAt = null;
                _scrollDirection = null;
              }
              return;
            }
            if (_typeAnswerPointerSequence) {
              _typeAnswerPointerSequence = false;
              _pointerId = null;
              _pointerStart = null;
              _pointerDownAt = null;
              _scrollDirection = null;
              return;
            }
            if (_pointerId != event.pointer) return;
            final pointerSequence = _pointerSequence;
            final cardAtDown = _pointerCard;
            final phaseAtDown = _pointerPhase;
            bool valid() =>
                mounted &&
                identical(controller, widget.controller) &&
                identical(cardAtDown, controller.current?.card) &&
                phaseAtDown == controller.phase &&
                ModalRoute.of(context)?.isCurrent == true &&
                !_drawing;
            _lastCompletedPointerSequence = pointerSequence;
            final start = _pointerStart;
            final pointerDownAt = _pointerDownAt;
            final size =
                (gestureContext.findRenderObject() as RenderBox?)?.size;
            final scrollDirection = _scrollDirection;
            _pointerId = null;
            _pointerStart = null;
            _pointerDownAt = null;
            _scrollDirection = null;
            if (start == null ||
                pointerDownAt == null ||
                size == null ||
                size.isEmpty) {
              return;
            }
            if (event.timeStamp - pointerDownAt >
                const Duration(milliseconds: 800)) {
              return;
            }
            final delta = event.localPosition - start;
            Timer.run(() {
              if (!mounted) return;
              if (_suppressPointerGestureSequence == pointerSequence) {
                _suppressPointerGestureSequence = null;
                return;
              }
              final hasScrollPosition = _reviewScrollController.hasClients;
              final scrollY = hasScrollPosition
                  ? _reviewScrollController.offset.round()
                  : 0;
              final viewportSize = hasScrollPosition
                  ? Size(
                      size.width,
                      _reviewScrollController.position.viewportDimension,
                    )
                  : size;
              _inputBindings?.parseGesture(
                valid: valid,
                time:
                    _gestureTimestampEpochOffset +
                    event.timeStamp.inMilliseconds,
                x: start.dx.round(),
                y: start.dy.round() + scrollY,
                deltaX: delta.dx.round(),
                deltaY: delta.dy.round(),
                scrollDirection: scrollDirection,
                scrollY: scrollY,
                size: viewportSize,
                controller: controller,
              );
            });
          },
          onPointerCancel: (event) {
            _activePointers.remove(event.pointer);
            _typeAnswerPointerSequence = false;
            if (_pointerId == event.pointer) {
              _pointerId = null;
              _pointerStart = null;
              _pointerDownAt = null;
            }
            if (_activePointers.isEmpty) _suppressPointerSequence = false;
            if (_activePointers.isEmpty) {
              _pointerDownAt = null;
              _scrollDirection = null;
            }
          },
          child: LayoutBuilder(
            builder: (context, constraints) {
              final imageFactor = _display.imageZoom / 100;
              final displayedHtml = revealReviewHints(
                renderedCardContent,
                _shownHints,
              );
              final renderedHtml = staticCardHtml(
                displayedHtml,
                viewport: MediaQuery.sizeOf(context),
              );
              // Semantic presentation is stable across unrelated timer and
              // parent rebuilds. Changed actual rendered content invalidates
              // a pending prompt even when card and side identities match.
              if (_linkRenderedHtml != renderedHtml) {
                _invalidateLinkPresentation();
                _linkRenderedHtml = renderedHtml;
              }
              // The pinned Html constructor creates a new parser key for
              // each widget construction; AnchorKey.of's static registry
              // prevents reuse. Retain that existing rendering behavior.
              final renderKey = GlobalKey();
              _activeLinkHtmlKey = renderKey;
              final linkGeneration = _linkPresentationGeneration;
              final linkCard = controller.current?.card;
              final linkId = controller.current?.schedulingSnapshot;
              final linkPhase = controller.phase;
              final linkProfile = widget.profileId;
              final linkDeck = widget.selectedStudyDeckId;
              final linkRoute = ModalRoute.of(context);
              bool sameLinkPresentation() =>
                  mounted &&
                  !_invalidControllerReplacement &&
                  !_drawing &&
                  identical(widget.controller, controller) &&
                  identical(_boundController, controller) &&
                  linkGeneration == _linkPresentationGeneration &&
                  _linkRenderedHtml == renderedHtml &&
                  linkCard != null &&
                  linkId != null &&
                  identical(controller.current?.card, linkCard) &&
                  controller.current?.schedulingSnapshot == linkId &&
                  controller.phase == linkPhase &&
                  (linkPhase == ReviewSessionPhase.question ||
                      linkPhase == ReviewSessionPhase.answer) &&
                  widget.profileId == linkProfile &&
                  widget.selectedStudyDeckId == linkDeck &&
                  linkRoute?.isActive == true &&
                  _linkNavigationOwnerCurrent(controller);
              void handleLink(String? href) => _handleReviewerLink(
                href,
                controller: controller,
                renderKey: renderKey,
                renderedHtml: renderedHtml,
                reviewerRoute: linkRoute,
                samePresentation: sameLinkPresentation,
              );
              final card = MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: _CardScaler(
                    MediaQuery.textScalerOf(context),
                    _display.cardZoom / 100,
                  ),
                ),
                child: Html(
                  anchorKey: renderKey,
                  data: renderedHtml,
                  extensions: [
                    if (imageFactor != 1)
                      TagWrapExtension(
                        tagsToWrap: const {'img'},
                        builder: (child) => SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Align(
                            widthFactor: imageFactor,
                            heightFactor: imageFactor,
                            child: Transform.scale(
                              scale: imageFactor,
                              child: child,
                            ),
                          ),
                        ),
                      ),
                    ReviewerMathJaxHtmlExtension(),
                    _ReviewerTypeAnswerHtmlExtension(
                      inputEpoch: _typedAnswerEpoch,
                      noSuggest: typeAnswerNoSuggest,
                      onChanged: (value) {
                        _typedAnswer = value;
                        _typedAnswerRevision++;
                      },
                      onPointerDown: () => _typeAnswerPointerSequence = true,
                      onSubmitted: () =>
                          unawaited(_showTypedAnswer(controller)),
                      initialValue: _typedAnswer,
                    ),
                    ReviewerVideoHtmlExtension(
                      readMedia: controller.readVideoMedia,
                      registry: controller.videoPlaybackRegistry,
                    ),
                  ],
                  onLinkTap: (url, _, _) => handleLink(url),
                  onAnchorTap: (url, _, _) => handleLink(url),
                ),
              );
              // Playable sources have already become replay links.
              final fragment = html.parseFragment(displayedHtml);
              final script = fragment
                  .querySelectorAll('*')
                  .any(
                    (element) =>
                        element.localName == 'script' ||
                        element.attributes.entries.any((attr) {
                          final name = attr.key.toString().toLowerCase();
                          return RegExp(r'^on[a-z]+$').hasMatch(name) ||
                              (const {
                                    'href',
                                    'src',
                                    'action',
                                    'formaction',
                                  }.contains(name) &&
                                  attr.value
                                      .trimLeft()
                                      .toLowerCase()
                                      .startsWith('javascript:'));
                        }),
                  );
              removeHiddenMediaNodes(
                fragment,
                viewport: MediaQuery.sizeOf(context),
              );
              final media =
                  fragment.querySelectorAll('img[src]').any((image) {
                    final src = image.attributes['src']!.trim();
                    return src.isNotEmpty &&
                        !const {
                          'data',
                          'http',
                          'https',
                        }.contains(Uri.tryParse(src)?.scheme);
                  }) ||
                  fragment.querySelector(
                        'audio,tts,[data-anki-tts-unavailable]',
                      ) !=
                      null ||
                  RegExp(
                    r'\[sound:[^\]]+\]|\[anki:tts\b',
                    caseSensitive: false,
                  ).hasMatch(fragment.text ?? '');
              final display = media || script
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (script)
                          Text(
                            AppLocalizations.of(context)!
                                .reviewScriptUnavailable,
                          ),
                        if (media)
                          Text(
                            AppLocalizations.of(context)!
                                .previewMediaUnavailable,
                          ),
                        card,
                      ],
                    )
                  : card;
              return SingleChildScrollView(
                key: const ValueKey('review-scroll'),
                controller: _reviewScrollController,
                padding: const EdgeInsets.all(24),
                child: (_inputBindings?.centerVertically ?? false)
                    ? ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Center(child: display),
                      )
                    : display,
              );
            },
          ),
        ),
      ),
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
        if (!(_inputBindings?.hideHardAndEasy ?? false) ||
            (rating != ReviewRating.hard && rating != ReviewRating.easy))
          FilledButton.tonal(
            key: ValueKey('review-rating-${rating.name}'),
            onPressed:
                _drawing ||
                    _boardVisibilityWaiting ||
                    _reviewBlocked(controller)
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

  Future<void> _toggleReviewerVoice(AppLocalizations strings) async {
    try {
      final result = await _voiceRecording.toggleRecording();
      if (mounted) setState(() {});
      if (result == ReviewerVoiceStartResult.permissionDenied) {
        _showVoiceFeedback(strings.reviewerVoicePermissionDenied);
      }
    } on Object {
      _showVoiceFeedback(strings.reviewerVoiceUnavailable);
    }
  }

  Future<void> _saveReviewerVoice(AppLocalizations strings) async {
    try {
      final result = await _voiceRecording.save();
      if (!mounted) return;
      setState(() {});
      if (result == ReviewerVoiceSaveResult.saved) {
        _showVoiceFeedback(strings.reviewerVoiceSaved);
      } else if (result == ReviewerVoiceSaveResult.failed) {
        _showVoiceFeedback(strings.reviewerVoiceSaveFailed);
      }
    } on Object {
      _showVoiceFeedback(strings.reviewerVoiceUnavailable);
    }
  }

  Future<void> _toggleReviewerVoicePlayback(AppLocalizations strings) async {
    try {
      await _voiceRecording.togglePlayback();
      if (mounted) setState(() {});
    } on Object {
      _showVoiceFeedback(strings.reviewerVoiceUnavailable);
    }
  }

  void _showVoiceFeedback(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showTypedAnswer(
    ReviewerSessionController controller, {
    bool revealAfterFailure = false,
  }) async {
    if (_invalidControllerReplacement || _boardVisibilityWaiting) return;
    final strings = AppLocalizations.of(context)!;
    final currentCard = controller.current?.card;
    final comparisonRequest = ++_typedAnswerComparisonRequest;
    final answerRevision = _typedAnswerRevision;
    final question = currentCard?.questionHtml;
    if (question != null &&
        typeAnswerDeclarationForQuestion(question, 0) != null) {
      if (_typedAnswerComparisonFailed && revealAfterFailure) {
        await _revealAnswerWithoutComparison(controller);
        return;
      }
      if (controller is! ReviewerTypeAnswerSource) {
        _typedAnswerComparisonFailed = true;
        _showVoiceFeedback(strings.reviewerTypeAnswerUnavailable);
        if (revealAfterFailure) {
          await _revealAnswerWithoutComparison(controller);
        }
        return;
      }
      try {
        final comparison = await (controller as ReviewerTypeAnswerSource)
            .compareTypedAnswer(question: question, provided: _typedAnswer);
        if (!_isCurrentTypedAnswerComparison(
          controller,
          currentCard,
          comparisonRequest,
          answerRevision,
        )) {
          return;
        }
        _typedAnswerComparisonHtml = comparison;
        _typedAnswerComparisonFailed = false;
      } on UnsupportedError {
        if (_isCurrentTypedAnswerComparison(
          controller,
          currentCard,
          comparisonRequest,
          answerRevision,
        )) {
          _typedAnswerComparisonFailed = true;
          _showVoiceFeedback(strings.reviewerTypeAnswerUnavailable);
          if (revealAfterFailure) {
            await _revealAnswerWithoutComparison(controller);
          }
        }
        return;
      } on Object {
        if (_isCurrentTypedAnswerComparison(
          controller,
          currentCard,
          comparisonRequest,
          answerRevision,
        )) {
          _typedAnswerComparisonFailed = true;
          _showVoiceFeedback(strings.reviewerTypeAnswerFailed);
          if (revealAfterFailure) {
            await _revealAnswerWithoutComparison(controller);
          }
        }
        return;
      }
    }
    await _revealAnswer(controller);
  }

  Future<void> _revealAnswerWithoutComparison(
    ReviewerSessionController controller,
  ) async {
    _typedAnswerComparisonHtml = '';
    _typedAnswerComparisonFailed = false;
    await _revealAnswer(controller);
  }

  bool _isCurrentTypedAnswerComparison(
    ReviewerSessionController controller,
    Object? card,
    int request,
    int answerRevision,
  ) =>
      mounted &&
      !_invalidControllerReplacement &&
      !_boardVisibilityWaiting &&
      identical(controller.current?.card, card) &&
      _typedAnswerComparisonRequest == request &&
      _typedAnswerRevision == answerRevision;

  Future<void> _revealAnswer(ReviewerSessionController controller) {
    if (_invalidControllerReplacement || _boardVisibilityWaiting) {
      return Future<void>.value();
    }
    if (controller is ReviewerAnswerRevealOverride) {
      return (controller as ReviewerAnswerRevealOverride)
          .revealAnswerWithoutOverride();
    }
    return controller.showAnswer();
  }
}

/// Turns the source-mapped Reviewer type-answer input marker into a native
/// Flutter text field. Answer comparison requires Core's CompareAnswer RPC.
final class _ReviewerTypeAnswerHtmlExtension extends HtmlExtension {
  const _ReviewerTypeAnswerHtmlExtension({
    required this.inputEpoch,
    required this.noSuggest,
    required this.initialValue,
    required this.onChanged,
    required this.onPointerDown,
    required this.onSubmitted,
  });

  final int inputEpoch;
  final bool noSuggest;
  final String initialValue;
  final ValueChanged<String> onChanged;
  final VoidCallback onPointerDown;
  final VoidCallback onSubmitted;

  @override
  Set<String> get supportedTags => const {'input'};

  @override
  InlineSpan build(ExtensionContext context) {
    final element = context.element;
    if (element?.attributes['id'] != 'typeans') {
      return const WidgetSpan(child: SizedBox.shrink());
    }
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: SizedBox(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth.isFinite
                ? constraints.maxWidth.clamp(0.0, 280.0)
                : 280.0;
            return SizedBox(
              width: width,
              child: Listener(
                onPointerDown: (_) => onPointerDown(),
                child: TextFormField(
                  key: ValueKey('review-type-answer-$inputEpoch'),
                  initialValue: initialValue,
                  autofocus: false,
                  autocorrect: !noSuggest,
                  enableSuggestions: !noSuggest,
                  textInputAction: TextInputAction.done,
                  onChanged: onChanged,
                  onFieldSubmitted: (_) => onSubmitted(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

final class _ReviewerInputBindings {
  _ReviewerInputBindings({
    required this.bindingMap,
    required this.display,
    required this.pinned,
    required this.boardKeys,
    required this.userButtons,
    required this.custom,
    required this.gestureParser,
    required this.controller,
    required this.strings,
    required this.showFeedback,
    required this.openCardInfoAction,
    required this.allowCommand,
    required this.handleToolCommand,
    required this.showAnswer,
    required this.gesturesEnabled,
    required this.showAudioPlayButtons,
    required this.showAnswerButtons,
    required this.hideHardAndEasy,
    required this.centerVertically,
    required this.answerButtonPosition,
    required this.showTopbar,
  });

  final ReviewerDisplayPreferences display;
  final Map<String, String> boardKeys;
  final List<ViewerCommand> pinned;
  final Map<ViewerCommand, ViewerCommand> userButtons;
  final Map<String, ViewerCommand> custom;
  final ReviewerBindingMap bindingMap;
  final GestureParser gestureParser;
  final ReviewerSessionController controller;
  final AppLocalizations strings;
  final void Function(String message) showFeedback;
  final ValueChanged<ReviewerViewAction> openCardInfoAction;
  final bool Function(ViewerCommand) allowCommand;
  final bool Function(ViewerCommand command) handleToolCommand;
  final Future<void> Function() showAnswer;
  final bool gesturesEnabled;
  final bool showAudioPlayButtons;
  final bool showAnswerButtons;
  final bool hideHardAndEasy;
  final bool centerVertically;
  final String answerButtonPosition;
  final bool showTopbar;

  static final _androidKeyCodes = <String, int>{
    'KEYCODE_BUTTON_A': 96,
    'KEYCODE_BUTTON_B': 97,
    'KEYCODE_BUTTON_X': 99,
    'KEYCODE_BUTTON_Y': 100,
    'KEYCODE_DPAD_CENTER': 23,
    'KEYCODE_ENTER': 66,
    'KEYCODE_F5': 135,
    'KEYCODE_NUMPAD_ENTER': 160,
    'KEYCODE_SPACE': 62,
    for (var digit = 1; digit <= 7; digit++) 'KEYCODE_$digit': digit + 7,
    for (var digit = 1; digit <= 7; digit++)
      'KEYCODE_NUMPAD_$digit': digit + 144,
    'KEYCODE_A': 29,
    'KEYCODE_E': 33,
    'KEYCODE_G': 35,
    'KEYCODE_H': 36,
    'KEYCODE_I': 37,
    'KEYCODE_R': 46,
    'KEYCODE_S': 47,
    'KEYCODE_V': 50,
    'KEYCODE_Z': 54,
  };

  static Future<_ReviewerInputBindings> load(
    SharedPreferencesAsync preferences,
    ReviewerSessionController controller, {
    required AppLocalizations strings,
    required void Function(String message) showFeedback,
    required ValueChanged<ReviewerViewAction> openCardInfoAction,
    required bool Function(ViewerCommand) allowCommand,
    required bool Function(ViewerCommand command) handleToolCommand,
    required Future<void> Function() showAnswer,
  }) async {
    final preferenceValues = await preferences.getAll(
      allowList: {
        for (final command in ViewerCommand.values) 'binding_${command.name}',
        ...ReviewerInputPreferences.preferenceKeys,
        ...ReviewerDisplayPreferences.preferenceKeys,
        ...ReviewerDisplayPreferences.legacyPreferenceKeys,
        controlsKey,
      },
    );
    final inputPreferences = ReviewerInputPreferences.fromValues(
      preferenceValues,
    );
    final serialized = <ViewerCommand, String?>{
      for (final command in ViewerCommand.values)
        command: preferenceValues['binding_${command.name}'] as String?,
    };
    final values = readControls(preferenceValues[controlsKey]);
    final custom = reviewShortcuts(values, strings);
    final bindingsByCommand = <ViewerCommand, Iterable<ReviewerBindingValue>>{
      for (final command in ViewerCommand.values)
        command: ReviewerBindingPreferenceResolver.resolve(
          command,
          preferenceValue: serialized[command],
          androidKeyCodes: _androidKeyCodes,
        ),
    };
    for (final e in custom.entries) {
      final extra = shortcutBinding(e.key);
      for (final command in ViewerCommand.values) {
        bindingsByCommand[command] = [
          for (final b in bindingsByCommand[command]!)
            if (b.binding != extra.binding) b,
          if (command == e.value) extra,
        ];
      }
    }
    final bindingMap = ReviewerBindingMap(bindingsByCommand: bindingsByCommand);
    final parser = GestureParser(
      config: inputPreferences.toGestureParserConfig(
        doubleTapEnabled: bindingMap.isGestureBound(Gesture.doubleTap),
      ),
    );
    return _ReviewerInputBindings(
      display: ReviewerDisplayPreferences.fromValues(
        ReviewerDisplayPreferences.withLegacyFallbacks(preferenceValues),
      ),
      boardKeys: {
        for (final k in controlKeys)
          if (values['board.$k'] case final String action) k: action,
      },
      custom: custom,
      userButtons: reviewUserButtons(values, strings),
      pinned: [
        for (final a in controlLabels(strings).keys)
          if (values['pin.${a.name}'] == 'true') a,
      ],
      bindingMap: bindingMap,
      gestureParser: parser,
      controller: controller,
      strings: strings,
      showFeedback: showFeedback,
      openCardInfoAction: openCardInfoAction,
      allowCommand: allowCommand,
      handleToolCommand: handleToolCommand,
      showAnswer: showAnswer,
      gesturesEnabled: inputPreferences.gesturesEnabled,
      showAudioPlayButtons: controller is CollectionReviewerSessionController
          ? (await StudyPreferences(controller.collections)
                    .tryReadAudioButtons() ??
                true)
          : inputPreferences.showAudioPlayButtons,
      showAnswerButtons: inputPreferences.showAnswerButtons,
      hideHardAndEasy: inputPreferences.hideHardAndEasy,
      centerVertically: inputPreferences.centerVertically,
      answerButtonPosition: inputPreferences.answerButtonPosition,
      showTopbar: inputPreferences.showTopbar,
    );
  }

  bool dispatchKey(
    KeyEvent event,
    ReviewerSessionController controller, {
    required bool isInputFocused,
  }) {
    final label = event.logicalKey.keyLabel;
    final keyboard = HardwareKeyboard.instance;
    if (keyboard.isMetaPressed) return false;
    final shortcut = custom[reviewerShortcutName(event.logicalKey)];
    if (shortcut != null &&
        !keyboard.isControlPressed &&
        !keyboard.isAltPressed &&
        !keyboard.isShiftPressed) {
      if (isInputFocused ||
          event is! KeyDownEvent ||
          (controller is CollectionReviewerSessionController &&
              !controller.ownsOpenCollection)) {
        return false;
      }
      return _executeCommand(shortcut, controller);
    }
    final character = event.character;
    final unicodeCodeUnit = character == null || character.isEmpty
        ? 0
        : character.codeUnitAt(0);
    return dispatchReviewerKeyEvent(
      bindingMap: bindingMap,
      event: ReviewerKeyEventProjection(
        keyCode: _logicalKeyCode(event, label),
        repeatCount: event is KeyRepeatEvent ? 1 : 0,
        shiftPressed: HardwareKeyboard.instance.isShiftPressed,
        ctrlPressed: HardwareKeyboard.instance.isControlPressed,
        altPressed: HardwareKeyboard.instance.isAltPressed,
        unicodeCharForShiftAndNumLockMask: unicodeCodeUnit,
      ),
      processor: (registration) {
        if (!shouldProcessReviewerAction(
          registration.binding,
          showingAnswer: controller.phase == ReviewSessionPhase.answer,
          isInputFocused: isInputFocused,
        )) {
          return false;
        }
        return _executeCommand(registration.command, controller);
      },
    );
  }

  void parseGesture({
    required bool Function() valid,
    required int time,
    required int x,
    required int y,
    required int deltaX,
    required int deltaY,
    required String? scrollDirection,
    required int scrollY,
    required Size size,
    required ReviewerSessionController controller,
  }) {
    if (!gesturesEnabled) return;
    gestureParser.parse(
      GestureInput(
        host: null,
        queryParameters: {
          GestureParser.paramX: '$x',
          GestureParser.paramY: '$y',
          GestureParser.paramDeltaX: '$deltaX',
          GestureParser.paramDeltaY: '$deltaY',
          GestureParser.paramTime: '$time',
          GestureParser.paramScrollDirection: scrollDirection,
        },
      ),
      GestureViewportState(
        scale: 1,
        scrollX: 0,
        scrollY: scrollY,
        width: size.width.round(),
        height: size.height.round(),
      ),
      (gesture) {
        if (gesture == null || !valid()) return;
        for (final registration in bindingMap.bindingsForGesture(gesture)) {
          if (!shouldProcessReviewerAction(
            registration.binding,
            showingAnswer: controller.phase == ReviewSessionPhase.answer,
            isInputFocused: false,
          )) {
            continue;
          }
          if (_executeCommand(registration.command, controller)) break;
        }
      },
    );
  }

  bool _executeCommand(
    ViewerCommand command,
    ReviewerSessionController controller,
  ) {
    if (_reviewBlocked(controller)) return false;
    if (isUserButton(command)) {
      final target = userButtons[command];
      if (target == null) {
        showFeedback(strings.controlsUnsupported);
        return false;
      }
      command = target;
    }
    if (!allowCommand(command)) return false;
    if (handleToolCommand(command)) return true;
    if (_dispatchFlag(command, controller)) return true;
    final viewAction = switch (command) {
      ViewerCommand.SHOW_ANSWER => ReviewerViewAction.SHOW_ANSWER,
      ViewerCommand.ANSWER_AGAIN => ReviewerViewAction.ANSWER_AGAIN,
      ViewerCommand.ANSWER_HARD => ReviewerViewAction.ANSWER_HARD,
      ViewerCommand.ANSWER_GOOD => ReviewerViewAction.ANSWER_GOOD,
      ViewerCommand.ANSWER_EASY => ReviewerViewAction.ANSWER_EASY,
      ViewerCommand.BURY_CARD => ReviewerViewAction.BURY_CARD,
      ViewerCommand.SUSPEND_CARD => ReviewerViewAction.SUSPEND_CARD,
      ViewerCommand.SUSPEND_NOTE => ReviewerViewAction.SUSPEND_NOTE,
      ViewerCommand.MARK => ReviewerViewAction.MARK,
      ViewerCommand.UNDO => ReviewerViewAction.UNDO,
      ViewerCommand.REDO => ReviewerViewAction.REDO,
      ViewerCommand.PLAY_MEDIA => ReviewerViewAction.PLAY_MEDIA,
      ViewerCommand.REPLAY_VOICE => ReviewerViewAction.REPLAY_VOICE,
      ViewerCommand.TOGGLE_AUTO_ADVANCE =>
        ReviewerViewAction.TOGGLE_AUTO_ADVANCE,
      ViewerCommand.CARD_INFO => ReviewerViewAction.CARD_INFO,
      ViewerCommand.PREVIOUS_CARD_INFO => ReviewerViewAction.PREVIOUS_CARD_INFO,
      _ => null,
    };
    if (viewAction == null) return false;
    final route = reviewerViewActionRoute(
      viewAction,
      showingAnswer: controller.phase == ReviewSessionPhase.answer,
    );
    final action = switch (route.operation) {
      ReviewerViewActionOperation.undo => controller.undo,
      ReviewerViewActionOperation.redo => controller.redo,
      ReviewerViewActionOperation.showAnswer => showAnswer,
      ReviewerViewActionOperation.answerCard
          when route.argument is ReviewerViewActionAnswerArgument =>
        () => controller.answerCard(switch ((route.argument!
                as ReviewerViewActionAnswerArgument)
            .answer) {
          AnswerButtons.again => ReviewRating.again,
          AnswerButtons.hard => ReviewRating.hard,
          AnswerButtons.good => ReviewRating.good,
          AnswerButtons.easy => ReviewRating.easy,
        }),
      ReviewerViewActionOperation.buryCard => controller.buryCard,
      ReviewerViewActionOperation.suspendCard => controller.suspendCard,
      ReviewerViewActionOperation.suspendNote => controller.suspendNote,
      ReviewerViewActionOperation.toggleMark => controller.toggleMark,
      ReviewerViewActionOperation.setFlag
          when route.argument is ReviewerViewActionFlagArgument =>
        () => controller.setFlag(
          (route.argument! as ReviewerViewActionFlagArgument).flag,
        ),
      ReviewerViewActionOperation.replayMedia => controller.replayAudio,
      ReviewerViewActionOperation.replayVoice => null,
      ReviewerViewActionOperation.openCardInfo ||
      ReviewerViewActionOperation.openPreviousCardInfo =>
        () async => openCardInfoAction(viewAction),
      ReviewerViewActionOperation.toggleAutoAdvance => () async {
        final message = await controller.toggleAutoAdvance(
          activatedMessage: strings.reviewerAutoAdvanceActivated,
          deactivatedMessage: strings.reviewerAutoAdvanceDeactivated,
        );
        showFeedback(message);
      },
      _ => null,
    };
    if (action == null) return false;
    unawaited(action());
    return true;
  }

  static int _logicalKeyCode(KeyEvent event, String label) {
    final logicalKey = event.logicalKey;
    for (var digit = 1; digit <= 7; digit++) {
      if (logicalKey.keyId == LogicalKeyboardKey.numpad1.keyId + digit - 1) {
        return digit + 144;
      }
    }
    if (logicalKey == LogicalKeyboardKey.gameButtonA) return 96;
    if (logicalKey == LogicalKeyboardKey.gameButtonB) return 97;
    if (logicalKey == LogicalKeyboardKey.gameButtonX) return 99;
    if (logicalKey == LogicalKeyboardKey.gameButtonY) return 100;
    final upper = label.toUpperCase();
    if (upper.length == 1) {
      final code = upper.codeUnitAt(0);
      if (code >= 65 && code <= 90) return code - 65 + 29;
      if (code >= 49 && code <= 55) return code - 49 + 8;
    }
    return switch (label) {
      ' ' || 'Space' => 62,
      'Enter' => 66,
      'Numpad Enter' => 160,
      'F5' => 135,
      _ => 0,
    };
  }
}

class _CardScaler extends TextScaler {
  const _CardScaler(this.system, this.factor);
  final TextScaler system;
  final double factor;
  @override
  double scale(double fontSize) => system.scale(fontSize) * factor;
  @override
  double get textScaleFactor => scale(14) / 14;
}

// Reveal only renderer-generated hint containers, without evaluating onclick.
String revealReviewHints(String source, int count) {
  if (count == 0) return source;
  final fragment = html.parseFragment(source);
  for (final block
      in fragment.querySelectorAll('div.hint[id^="hint"]').take(count)) {
    block.attributes.remove('style');
    final link = block.previousElementSibling;
    if (link != null &&
        link.localName == 'a' &&
        link.classes.contains('hint')) {
      link.remove();
    }
  }
  return fragment.outerHtml;
}

final class _ReviewEditor implements NoteEditorPort, NoteEditorOrdinarySavePort {
  _ReviewEditor(this.delegate, this.current, this.flush);
  final NoteEditorPort delegate;
  final Future<void> Function(Int64) flush;
  bool attemptedSave = false;
  Int64? _pendingNote;

  Future<void> retryFlush() async {
    final id = _pendingNote;
    if (id == null) return;
    if (!current()) throw StateError('Review profile changed');
    await flush(id);
    _pendingNote = null;
  }

  final bool Function() current;

  @override
  bool get requiresOrdinaryNoteSaveReceipt {
    final Object actual = delegate;
    return actual is NoteEditorOrdinarySavePort && actual.requiresOrdinaryNoteSaveReceipt;
  }

  @override
  Future<NoteEditorContent> loadOrdinaryNote(Int64 id) async {
    final Object actual = delegate;
    if (!current() || actual is! NoteEditorOrdinarySavePort ||
        !actual.requiresOrdinaryNoteSaveReceipt) {
      throw StateError('Review profile changed');
    }
    final content = await actual.loadOrdinaryNote(id);
    if (!current()) throw StateError('Review profile changed');
    final receipt = content.ordinarySave;
    return NoteEditorContent(
      owner: content.owner, labels: content.labels, values: content.values,
      fieldInputLocales: content.fieldInputLocales, fieldInputIds: content.fieldInputIds,
      fieldInputLifecycle: content.fieldInputLifecycle, duplicateProvenance: content.duplicateProvenance,
      ordinarySave: receipt == null ? null : _ReviewOrdinaryReceipt(this, id, receipt),
      fieldStructure: content.fieldStructure, tags: content.tags,
      availableTags: content.availableTags, notetypeId: content.notetypeId,
      isCloze: content.isCloze, isImageOcclusion: content.isImageOcclusion,
      imageFieldIndex: content.imageFieldIndex, noteTypes: content.noteTypes,
    );
  }

  @override
  Future<NoteEditorContent> loadNote(Int64 id) async {
    if (!current()) throw StateError('Review profile changed');
    return delegate.loadNote(id);
  }

  @override
  Future<void> saveNote(
    Int64 id,
    List<String> fields,
    List<String> tags,
  ) async {
    if (!current()) throw StateError('Review profile changed');
    // A local save may commit before the browser flush reports an error.
    // Retry persistence even if the next submission has identical fields.
    await retryFlush();
    if (!current()) throw StateError('Review profile changed');
    attemptedSave = true;
    _pendingNote = id;
    await delegate.saveNote(id, fields, tags);
    _pendingNote = null;
  }
}

final class _ReviewOrdinaryReceipt implements NoteEditorOrdinarySaveReceipt {
  _ReviewOrdinaryReceipt(this.editor, this.id, this.delegate);
  final _ReviewEditor editor;
  final Int64 id;
  final NoteEditorOrdinarySaveReceipt delegate;

  @override
  Future<void> save(List<String> fields, List<String> tags, void Function() verifyRoute) async {
    void verify() {
      verifyRoute();
      if (!editor.current()) throw StateError('Review profile changed');
    }
    verify();
    await editor.retryFlush();
    verify();
    try {
      await delegate.save(fields, tags, verify);
      editor.attemptedSave = true;
      editor._pendingNote = null;
    } on NoteEditorOrdinarySaveUnconfirmed {
      editor.attemptedSave = true;
      editor._pendingNote = id;
      rethrow;
    }
  }
}

final class _ReviewNewNoteEditor
    implements
        NewNoteEditorPort,
        NoteEditorMediaPort,
        NoteEditorFieldGuardedPort,
        LocalNoteEditorDraftMediaPort,
        MaskPort,
        MaskOwnerGuard {
  @override
  bool get requiresNoteEditorFieldReceipt => delegate.requiresNoteEditorFieldReceipt;

  void Function() _fieldRoute(void Function() verifyRoute) => () {
    _checkCurrent();
    verifyRoute();
  };

  @override
  Future<int> saveNewNoteWithFieldReceipt({
    required NewNoteEditorDraft draft,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
    NoteEditorDraftMedia? media,
  }) => delegate.saveNewNoteWithFieldReceipt(
    draft: draft, fields: fields, tags: tags, media: media,
    verifyRoute: _fieldRoute(verifyRoute),
  );

  @override
  Future<void> saveExistingNoteWithFieldMediaReceipt({
    required NoteEditorContent content,
    required Int64 noteId,
    required NoteEditorDraftMedia media,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
  }) => delegate.saveExistingNoteWithFieldMediaReceipt(
    content: content, noteId: noteId, media: media, fields: fields, tags: tags,
    verifyRoute: _fieldRoute(verifyRoute),
  );

  @override
  Future<NewNoteEditorDraft> changeNewNoteTypeWithFieldReceipt({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
    required void Function() verifyRoute,
    NoteEditorDraftMedia? media,
  }) => delegate.changeNewNoteTypeWithFieldReceipt(
    draft: draft, notetypeId: notetypeId, fields: fields, tags: tags, media: media,
    verifyRoute: _fieldRoute(verifyRoute),
  );

  @override
  Future<String> addImageWithFieldReceipt({
    required NoteEditorContent content,
    required PickedNoteImage image,
    required void Function() verifyRoute,
  }) => delegate.addImageWithFieldReceipt(
    content: content, image: image, verifyRoute: _fieldRoute(verifyRoute),
  );

  @override
  void acknowledgeImmediateImage({
    required NoteEditorContent content,
    required String filename,
    required void Function() verifyRoute,
  }) => delegate.acknowledgeImmediateImage(
    content: content, filename: filename, verifyRoute: _fieldRoute(verifyRoute),
  );

  @override
  bool canStageNoteEditorMedia(Object? owner) =>
      current() && delegate.canStageNoteEditorMedia(owner);

  @override
  Future<String> suggestNoteEditorDraftImage(
    NoteEditorDraftMedia media,
    PickedNoteImage image,
  ) async {
    _checkCurrent();
    final name = await delegate.suggestNoteEditorDraftImage(media, image);
    _checkCurrent();
    return name;
  }

  @override
  Future<NewNoteEditorDraft> changeNewNoteTypeWithDraftMedia({
    required NewNoteEditorDraft draft,
    required NoteEditorDraftMedia media,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  }) {
    _checkCurrent();
    return delegate.changeNewNoteTypeWithDraftMedia(
      draft: draft,
      media: media,
      notetypeId: notetypeId,
      fields: fields,
      tags: tags,
      isCurrent: () => current() && isCurrent(),
    );
  }

  @override
  Future<int> saveNewNoteWithDraftMedia({
    required NewNoteEditorDraft draft,
    required NoteEditorDraftMedia media,
    required List<String> fieldLabels,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  }) {
    _checkCurrent();
    return delegate.saveNewNoteWithDraftMedia(
      draft: draft,
      media: media,
      fieldLabels: fieldLabels,
      fields: fields,
      tags: tags,
      isCurrent: () => current() && isCurrent(),
    );
  }

  @override
  Future<void> saveNoteWithDraftMedia({
    required Int64 noteId,
    required Int64 notetypeId,
    required NoteEditorDraftMedia media,
    required List<String> fieldLabels,
    required List<String> fields,
    required List<String> tags,
    required bool Function() isCurrent,
  }) {
    _checkCurrent();
    return delegate.saveNoteWithDraftMedia(
      noteId: noteId,
      notetypeId: notetypeId,
      media: media,
      fieldLabels: fieldLabels,
      fields: fields,
      tags: tags,
      isCurrent: () => current() && isCurrent(),
    );
  }

  @override
  void checkMaskOwner(Object? owner) {
    _checkCurrent();
    delegate.checkMaskOwner(owner);
  }

  @override
  Future<void> discardUnusedMask(
    Object? owner,
    String name,
    PickedNoteImage image,
  ) => delegate.discardUnusedMask(owner, name, image);

  _ReviewNewNoteEditor(this.delegate, this.current);

  final CollectionCardBrowserController delegate;

  @override
  bool get canInsertImages => current() && delegate.canInsertImages;

  @override
  Future<String> addImage(
    PickedNoteImage image, {
    bool retainForImageOcclusion = false,
  }) async {
    _checkCurrent();
    final result = await delegate.addImage(
      image,
      retainForImageOcclusion: retainForImageOcclusion,
    );
    _checkCurrent();
    return result;
  }

  @override
  void discardImage(String filename) {
    if (current()) delegate.discardImage(filename);
  }

  @override
  Future<(int, Uint8List, int)> loadMaskImage(
    Int64 mid,
    Int64? nid,
    int imageIndex,
    List<String> fields,
  ) async {
    _checkCurrent();
    final result = await delegate.loadMaskImage(mid, nid, imageIndex, fields);
    _checkCurrent();
    return result;
  }

  final bool Function() current;

  void _checkCurrent() {
    if (!current()) throw StateError('Review profile changed');
  }

  @override
  Future<NewNoteEditorDraft> loadNewNote() async {
    _checkCurrent();
    final result = await delegate.loadNewNote();
    _checkCurrent();
    return result;
  }

  @override
  Future<NewNoteEditorDraft> changeNewNoteType({
    required NewNoteEditorDraft draft,
    required Int64 notetypeId,
    required List<String> fields,
    required List<String> tags,
  }) async {
    _checkCurrent();
    final result = await delegate.changeNewNoteType(
      draft: draft,
      notetypeId: notetypeId,
      fields: fields,
      tags: tags,
    );
    _checkCurrent();
    return result;
  }

  @override
  Future<List<NewNoteEditorDeck>> loadSelectableDecks() async {
    _checkCurrent();
    final result = await delegate.loadSelectableDecks();
    _checkCurrent();
    return result;
  }

  @override
  Future<NoteFieldsCheckResult> validateNewNote(
    Int64 notetypeId,
    List<String> fields,
  ) async {
    _checkCurrent();
    final result = await delegate.validateNewNote(notetypeId, fields);
    _checkCurrent();
    return result;
  }

  @override
  Future<int> saveNewNote({
    required NewNoteEditorDraft draft,
    required List<String> fields,
    required List<String> tags,
  }) {
    _checkCurrent();
    return delegate.saveNewNote(draft: draft, fields: fields, tags: tags);
  }

  @override
  Future<NoteEditorContent> loadNote(Int64 noteId) {
    _checkCurrent();
    return delegate.loadNote(noteId);
  }

  @override
  Future<void> saveNote(Int64 noteId, List<String> fields, List<String> tags) {
    _checkCurrent();
    return delegate.saveNote(noteId, fields, tags);
  }
}

bool _dispatchFlag(
  ViewerCommand command,
  ReviewerSessionController controller,
) {
  final flagOperation = reviewerFlagCommandOperation(command);
  if (flagOperation case ReviewerSetFlagCommand(:final flag)) {
    unawaited(controller.setFlag(flag));
    return true;
  }
  if (flagOperation case ReviewerToggleFlagCommand(:final flag)) {
    unawaited(controller.toggleFlag(flag));
    return true;
  }
  return false;
}

bool _reviewBlocked(ReviewerSessionController controller) =>
    controller.isBusy ||
    (controller is ReviewSessionControllerAdapter && controller.ratingPending);
