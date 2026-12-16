/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:anki_dart/anki_dart.dart'
    show ViewerCommand, Gesture, ReviewerBindingValue;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';

const controlsKey = 'reviewControlsV1';
final controlsRevision = ValueNotifier(0);
Map<String, String> previewLabels(AppLocalizations s) => {
  'previous': s.browserPreviewPrevious,
  'next': s.browserPreviewNext,
  'flip': s.controlsFlip,
  'mark': s.browserPreviewMark,
  'flag': s.browserPreviewFlag,
  'edit': s.browserPreviewEdit,
  'replay': s.controlsReplay,
  'backSideOnly': s.browserPreviewBackSideOnly,
};
final controlKeys = [...controlLetters.split(''), ...'1234567'.split(''), 'F5'];

const controlGestures = {
  'left': Gesture.swipeLeft,
  'right': Gesture.swipeRight,
  'double': Gesture.doubleTap,
};
const controlLetters = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
bool _slotTarget(ViewerCommand command) =>
    !isUserButton(command) &&
    !const {
      ViewerCommand.TOGGLE_ERASER,
      ViewerCommand.CLEAR_WHITEBOARD,
      ViewerCommand.CHANGE_WHITEBOARD_PEN_COLOR,
    }.contains(command);

bool isUserButton(ViewerCommand command) =>
    command.name.startsWith('USER_ACTION_');

Map<ViewerCommand, ViewerCommand> reviewUserButtons(
  Map<String, String> values,
  AppLocalizations strings,
) {
  final labels = controlLabels(strings);
  return {
    for (final slot in labels.keys.where(isUserButton))
      for (final target in labels.keys)
        if (_slotTarget(target) && values['slot.${slot.name}'] == target.name)
          slot: target,
  };
}

Map<ViewerCommand, String> controlLabels(AppLocalizations s) => {
  for (final slot in ViewerCommand.values.where(isUserButton))
    slot: '${s.controlsToolbar} ${slot.name.split('_').last}',
  ViewerCommand.SHOW_ANSWER: s.reviewerShowAnswer,
  ViewerCommand.ANSWER_AGAIN: s.reviewerAgain,
  ViewerCommand.ANSWER_HARD: s.reviewerHard,
  ViewerCommand.ANSWER_GOOD: s.reviewerGood,
  ViewerCommand.ANSWER_EASY: s.reviewerEasy,
  ViewerCommand.MARK: s.controlsMark,
  ViewerCommand.UNDO: s.controlsUndo,
  ViewerCommand.REDO: s.controlsRedo,
  ViewerCommand.PLAY_MEDIA: s.reviewerReplayAudio,
  ViewerCommand.BURY_CARD: s.controlsBury,
  ViewerCommand.SUSPEND_CARD: s.controlsSuspend,
  ViewerCommand.BROWSE: s.browseCards,
  ViewerCommand.STATISTICS: s.statistics,
  ViewerCommand.DECK_OPTIONS: s.deckOptions,
  ViewerCommand.RESET_PROGRESS: s.reviewResetProgress,
  ViewerCommand.EDIT: s.browserPreviewEdit,
  ViewerCommand.TAG: s.noteEditorEditTags,
  ViewerCommand.BURY_NOTE: s.controlsBuryNote,
  ViewerCommand.SHOW_HINT: s.controlsShowHint,
  ViewerCommand.SHOW_ALL_HINTS: s.controlsAllHints,
  ViewerCommand.PAGE_UP: s.controlsPageUp,
  ViewerCommand.PAGE_DOWN: s.controlsPageDown,
  ViewerCommand.DELETE: s.browserDelete,
  ViewerCommand.RESCHEDULE_NOTE: s.batchDue,
  ViewerCommand.ADD_NOTE: s.deckPickerAdd,
  ViewerCommand.EXIT: s.reviewerBack,
  ViewerCommand.SUSPEND_NOTE: s.controlsSuspendNote,
  ViewerCommand.RECORD_VOICE: s.reviewerRecordVoice,
  ViewerCommand.SAVE_VOICE: s.reviewerSaveVoice,
  ViewerCommand.FLAG_MENU: '${s.browserPreviewFlag}…',
  ViewerCommand.BURY_MENU: '${s.browserBury}…',
  ViewerCommand.SUSPEND_MENU: '${s.browserSuspend}…',
  ViewerCommand.UNSET_FLAG: s.browserPreviewFlagNone,
  ViewerCommand.TOGGLE_FLAG_RED: s.browserPreviewFlagRed,
  ViewerCommand.TOGGLE_FLAG_ORANGE: s.browserPreviewFlagOrange,
  ViewerCommand.TOGGLE_FLAG_GREEN: s.browserPreviewFlagGreen,
  ViewerCommand.TOGGLE_FLAG_BLUE: s.browserPreviewFlagBlue,
  ViewerCommand.TOGGLE_FLAG_PINK: s.browserPreviewFlagPink,
  ViewerCommand.TOGGLE_FLAG_TURQUOISE: s.browserPreviewFlagTurquoise,
  ViewerCommand.TOGGLE_FLAG_PURPLE: s.browserPreviewFlagPurple,

  ViewerCommand.CARD_INFO: s.reviewerCardInfoActions,
  ViewerCommand.PREVIOUS_CARD_INFO: s.reviewerPreviousCardInfo,
  ViewerCommand.TOGGLE_AUTO_ADVANCE: s.reviewerAutoAdvance,
  ViewerCommand.REPLAY_VOICE: s.reviewerReplayVoice,
  ViewerCommand.TOGGLE_WHITEBOARD: s.boardOpen,
  ViewerCommand.TOGGLE_ERASER: s.boardErase,
  ViewerCommand.CLEAR_WHITEBOARD: s.boardClear,
  ViewerCommand.CHANGE_WHITEBOARD_PEN_COLOR: s.boardPen,
};

Map<String, String> readControls(Object? raw) {
  final result = <String, String>{};
  if (raw is List) {
    for (final entry in raw.whereType<String>()) {
      final parts = entry.split('=');
      if (parts.length == 2) result[parts.first] = parts.last;
    }
  }
  return result;
}

Map<String, ViewerCommand> reviewShortcuts(
  Map<String, String> values,
  AppLocalizations s,
) {
  final actions = controlLabels(s);
  return {
    for (final input in [...controlKeys, ...controlGestures.keys])
      for (final command in actions.keys)
        if (values['review.$input'] == command.name) input: command,
  };
}

ReviewerBindingValue shortcutBinding(String input) =>
    controlGestures.containsKey(input)
    ? ReviewerBindingValue.forGesture(controlGestures[input]!)
    : ReviewerBindingValue.forKeyCode(
        input == 'F5'
            ? 135
            : int.tryParse(input) != null
            ? int.parse(input) + 7
            : 29 + controlLetters.indexOf(input),
      );

class ReviewerControls extends StatefulWidget {
  const ReviewerControls({super.key, required this.store});
  final SharedPreferencesAsync store;
  @override
  State<ReviewerControls> createState() => _ControlsState();
}

class _ControlsState extends State<ReviewerControls> {
  Map<String, String> values = {};
  bool busy = true;
  Object? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final raw = await widget.store.getStringList(controlsKey);
      if (mounted) {
        setState(() {
          values = readControls(raw);
          busy = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e);
    }
  }

  Future<void> save(Map<String, String> next) async {
    setState(() => busy = true);
    try {
      await widget.store.setStringList(controlsKey, [
        for (final e in next.entries) '${e.key}=${e.value}',
      ]);
      controlsRevision.value++;
      if (mounted) setState(() => values = next);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.preferencesSaveFailed('$e'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pick(
    String key,
    String title,
    Map<String, String> options,
  ) async {
    final s = AppLocalizations.of(context)!;
    final value = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(title),
        children: [
          for (final item in {'': s.controlsOriginal, ...options}.entries)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, item.key),
              child: Text(item.value),
            ),
        ],
      ),
    );
    if (!mounted || value == null || value == values[key]) return;
    if (value.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(s.controlsReplace),
          content: Text('$title → ${options[value]}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(s.controlsApply),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    final next = {...values}..remove(key);
    if (value.isNotEmpty) next[key] = value;
    await save(next);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final review = {
      for (final e in controlLabels(s).entries) e.key.name: e.value,
    };
    // The board consumes drawing pointers before the card gesture parser.
    final gestureActions = {...review}
      ..remove(ViewerCommand.CLEAR_WHITEBOARD.name)
      ..remove(ViewerCommand.TOGGLE_ERASER.name)
      ..remove(ViewerCommand.CHANGE_WHITEBOARD_PEN_COLOR.name);
    final preview = previewLabels(s);
    final inputs = {
      'left': s.controlsLeft,
      'right': s.controlsRight,
      'double': s.controlsDouble,
      for (final letter in controlKeys) letter: letter,
    };
    Widget group(
      String prefix,
      String title,
      Map<String, String> actions,
    ) => ExpansionTile(
      title: Text(title),
      children: [
        ListTile(
          title: Text(s.controlsCapture),
          leading: const Icon(Icons.keyboard),
          onTap: busy
              ? null
              : () async {
                  final input = await showDialog<String>(
                    context: context,
                    builder: (context) => Focus(
                      autofocus: true,
                      onKeyEvent: (_, event) {
                        final kb = HardwareKeyboard.instance;
                        final name = event.logicalKey.keyLabel.toUpperCase();
                        if (event is! KeyDownEvent ||
                            kb.isControlPressed ||
                            kb.isAltPressed ||
                            kb.isMetaPressed ||
                            kb.isShiftPressed ||
                            !controlKeys.contains(name)) {
                          return KeyEventResult.ignored;
                        }
                        Navigator.pop(context, name);
                        return KeyEventResult.handled;
                      },
                      child: AlertDialog(
                        title: Text(s.controlsCapture),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              MaterialLocalizations.of(context)
                                  .cancelButtonLabel,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                  if (mounted && input != null) {
                    await pick('$prefix.$input', input, actions);
                  }
                },
        ),
        for (final e in inputs.entries)
          if (prefix != 'board' || controlKeys.contains(e.key))
            ListTile(
              key: ValueKey('$prefix.${e.key}'),
              title: Text(e.value),
              subtitle: Text(
                actions[values['$prefix.${e.key}']] ??
                    (values.containsKey('$prefix.${e.key}')
                        ? s.controlsUnsupported
                        : s.controlsOriginal),
              ),
              onTap: busy
                  ? null
                  : () => pick(
                      '$prefix.${e.key}',
                      e.value,
                      prefix == 'review' && controlGestures.containsKey(e.key)
                          ? gestureActions
                          : actions,
                    ),
            ),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(s.controlsTitle)),
      body: SafeArea(
        child: error != null
            ? Text(s.preferencesLoadFailed('$error'))
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Text(s.controlsHelp),
                  Text(s.controlsUnsupported),
                  TextButton(
                    onPressed: busy ? null : () => save({}),
                    child: Text(s.controlsReset),
                  ),
                  group('review', s.preferencesReviewer, review),
                  group('board', s.boardOpen, {
                    'UNDO': s.boardUndo,
                    'REDO': s.boardRedo,
                    'CLEAR': s.boardClear,
                    'TOGGLE_ERASER': s.boardErase,
                    'TOGGLE_STYLUS': s.boardStylus,
                    'TOGGLE_TOOLBAR': '${s.boardOpen} · ${s.controlsToolbar}',
                    'SAVE': s.boardSave,
                    'HIDE': s.boardHide,
                  }),
                  group('preview', s.browserPreviewTitle, preview),
                  ExpansionTile(
                    title: Text(s.controlsToolbar),
                    children: [
                      Text(s.browserPreviewTitle),
                      for (final e in preview.entries)
                        CheckboxListTile(
                          title: Text(e.value),
                          value: values['previewPin.${e.key}'] == 'true',
                          onChanged: busy
                              ? null
                              : (v) => save({
                                  ...values,
                                  'previewPin.${e.key}': '$v',
                                }),
                        ),
                      Text(s.preferencesReviewer),
                      for (final slot in ViewerCommand.values.where(
                        isUserButton,
                      ))
                        ListTile(
                          key: ValueKey('slot.${slot.name}'),
                          title: Text(review[slot.name]!),
                          subtitle: Text(
                            review[values['slot.${slot.name}']] ??
                                s.controlsOriginal,
                          ),
                          onTap: busy
                              ? null
                              : () => pick(
                                  'slot.${slot.name}',
                                  review[slot.name]!,
                                  {
                                    for (final entry in review.entries)
                                      if (_slotTarget(
                                        ViewerCommand.values.byName(entry.key),
                                      ))
                                        entry.key: entry.value,
                                  },
                                ),
                        ),
                      for (final e in review.entries)
                        CheckboxListTile(
                          title: Text(e.value),
                          value: values['pin.${e.key}'] == 'true',
                          onChanged: busy
                              ? null
                              : (v) => save({...values, 'pin.${e.key}': '$v'}),
                        ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
