/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:anki_dart/anki_dart.dart'
    show ViewerCommand, Gesture, ReviewerBindingValue;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';

const controlsKey = 'reviewControlsV1';
final controlsRevision = ValueNotifier(0);
// Controls pages can be reopened while the previous page is saving. Serialize
// this single preference's writers even across independent store wrappers.
// Keep only active slots: a completed Future can retain its original zone.
Future<void>? _controlsWriteTail;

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
// Review-only keys use logical identity, not translated or ambiguous labels.
final _extendedReviewKeys =
    Map<LogicalKeyboardKey, (String, int, String)>.unmodifiable({
      LogicalKeyboardKey.space: ('SPACE', 62, 'Space'),
      LogicalKeyboardKey.enter: ('ENTER', 66, 'Enter'),
      LogicalKeyboardKey.numpadEnter: ('NUMPAD_ENTER', 160, 'Numpad Enter'),
      LogicalKeyboardKey.numpad1: ('NUMPAD_1', 145, 'Numpad 1'),
      LogicalKeyboardKey.numpad2: ('NUMPAD_2', 146, 'Numpad 2'),
      LogicalKeyboardKey.numpad3: ('NUMPAD_3', 147, 'Numpad 3'),
      LogicalKeyboardKey.numpad4: ('NUMPAD_4', 148, 'Numpad 4'),
      LogicalKeyboardKey.numpad5: ('NUMPAD_5', 149, 'Numpad 5'),
      LogicalKeyboardKey.numpad6: ('NUMPAD_6', 150, 'Numpad 6'),
      LogicalKeyboardKey.numpad7: ('NUMPAD_7', 151, 'Numpad 7'),
    });
final _legacyReviewKeys = Map<LogicalKeyboardKey, String>.unmodifiable({
  LogicalKeyboardKey.keyA: 'A',
  LogicalKeyboardKey.keyB: 'B',
  LogicalKeyboardKey.keyC: 'C',
  LogicalKeyboardKey.keyD: 'D',
  LogicalKeyboardKey.keyE: 'E',
  LogicalKeyboardKey.keyF: 'F',
  LogicalKeyboardKey.keyG: 'G',
  LogicalKeyboardKey.keyH: 'H',
  LogicalKeyboardKey.keyI: 'I',
  LogicalKeyboardKey.keyJ: 'J',
  LogicalKeyboardKey.keyK: 'K',
  LogicalKeyboardKey.keyL: 'L',
  LogicalKeyboardKey.keyM: 'M',
  LogicalKeyboardKey.keyN: 'N',
  LogicalKeyboardKey.keyO: 'O',
  LogicalKeyboardKey.keyP: 'P',
  LogicalKeyboardKey.keyQ: 'Q',
  LogicalKeyboardKey.keyR: 'R',
  LogicalKeyboardKey.keyS: 'S',
  LogicalKeyboardKey.keyT: 'T',
  LogicalKeyboardKey.keyU: 'U',
  LogicalKeyboardKey.keyV: 'V',
  LogicalKeyboardKey.keyW: 'W',
  LogicalKeyboardKey.keyX: 'X',
  LogicalKeyboardKey.keyY: 'Y',
  LogicalKeyboardKey.keyZ: 'Z',
  LogicalKeyboardKey.digit1: '1',
  LogicalKeyboardKey.digit2: '2',
  LogicalKeyboardKey.digit3: '3',
  LogicalKeyboardKey.digit4: '4',
  LogicalKeyboardKey.digit5: '5',
  LogicalKeyboardKey.digit6: '6',
  LogicalKeyboardKey.digit7: '7',
  LogicalKeyboardKey.f5: 'F5',
});

String? reviewerShortcutName(LogicalKeyboardKey key) =>
    _extendedReviewKeys[key]?.$1 ?? _legacyReviewKeys[key];

final reviewerShortcutLabels = Map<String, String>.unmodifiable({
  for (final key in controlKeys) key: key,
  for (final key in _extendedReviewKeys.values) key.$1: key.$3,
});
final _reviewerKeyCodes = Map<String, int>.unmodifiable({
  for (var i = 0; i < controlLetters.length; i++) controlLetters[i]: 29 + i,
  for (var i = 1; i <= 7; i++) '$i': 7 + i,
  'F5': 135,
  for (final key in _extendedReviewKeys.values) key.$1: key.$2,
});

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
    for (final input in [
      ...reviewerShortcutLabels.keys,
      ...controlGestures.keys,
    ])
      for (final command in actions.keys)
        if (values['review.$input'] == command.name) input: command,
  };
}

ReviewerBindingValue shortcutBinding(String input) =>
    controlGestures.containsKey(input)
    ? ReviewerBindingValue.forGesture(controlGestures[input]!)
    : ReviewerBindingValue.forKeyCode(
        _reviewerKeyCodes[input] ??
            (throw ArgumentError.value(input, 'input', 'Unknown reviewer key')),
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
  int _loadGeneration = 0;
  int _displayRevision = -1;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(covariant ReviewerControls oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.store, widget.store)) load();
  }

  bool _ownsStore(SharedPreferencesAsync store, int generation) =>
      mounted &&
      identical(widget.store, store) &&
      _loadGeneration == generation;

  Future<void> load() async {
    final store = widget.store;
    final generation = ++_loadGeneration;
    final revision = controlsRevision.value;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final raw = await store.getStringList(controlsKey);
      if (_ownsStore(store, generation)) {
        setState(() {
          values = readControls(raw);
          _displayRevision = revision;
          busy = false;
        });
      }
    } catch (e) {
      if (_ownsStore(store, generation)) {
        setState(() {
          error = e;
          busy = false;
        });
      }
    }
  }

  Future<void> save(Map<String, String> next) async {
    if (!mounted || busy) return;
    if (_displayRevision != controlsRevision.value) {
      await load();
      return;
    }
    final store = widget.store;
    final generation = _loadGeneration;
    final revision = controlsRevision.value;
    final shown = values;
    final predecessor = _controlsWriteTail;
    final done = Completer<void>();
    _controlsWriteTail = done.future;
    var reload = false;
    setState(() => busy = true);
    try {
      // The predecessor always releases its slot, including on failure.
      if (predecessor != null) await predecessor;
      if (!_ownsStore(store, generation)) return;
      if (_displayRevision != revision ||
          controlsRevision.value != revision ||
          !identical(values, shown)) {
        reload = true;
        return;
      }
      await store.setStringList(controlsKey, [
        for (final e in next.entries) '${e.key}=${e.value}',
      ]);
      controlsRevision.value++;
      if (_ownsStore(store, generation)) {
        if (controlsRevision.value == revision + 1) {
          setState(() {
            values = next;
            _displayRevision = controlsRevision.value;
          });
        } else {
          reload = true;
        }
      }
    } catch (e) {
      // A platform error can arrive after persistence. Keep the write slot
      // until an authoritative readback proves the shown values unchanged.
      // A changed or unreadable result invalidates queued snapshots without
      // representing the failed response as a successful Save.
      var unchanged = false;
      try {
        final observed = readControls(
          await store
              .getStringList(controlsKey)
              .timeout(const Duration(seconds: 5)),
        );
        unchanged =
            observed.length == shown.length &&
            shown.entries.every((entry) => observed[entry.key] == entry.value);
      } catch (_) {
        unchanged = false;
      }
      if (!unchanged) {
        controlsRevision.value++;
        reload = true;
      }
      if (mounted && _ownsStore(store, generation)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.preferencesSaveFailed('$e'),
            ),
          ),
        );
      }
    } finally {
      // Clear an idle tail without disturbing a queued successor. Never keep
      // a completed Future as the predecessor of a later independent page.
      if (identical(_controlsWriteTail, done.future)) {
        _controlsWriteTail = null;
      }
      // Do not retain the write slot while reloading or reporting failures.
      done.complete();
      if (_ownsStore(store, generation)) {
        if (reload) {
          await load();
        } else {
          setState(() => busy = false);
        }
      }
    }
  }

  // A capture or confirmation is tied to the exact values shown when opened.
  // Reload after a stale dialog, never apply its edit to a new store or revision.
  (SharedPreferencesAsync, Map<String, String>, int, int) _admission() =>
      (widget.store, values, _displayRevision, _loadGeneration);

  bool _admitted(
    (SharedPreferencesAsync, Map<String, String>, int, int) captured,
  ) {
    if (_ownsStore(captured.$1, captured.$4) &&
        !busy &&
        identical(values, captured.$2) &&
        _displayRevision == captured.$3 &&
        controlsRevision.value == captured.$3) {
      return true;
    }
    if (mounted && !busy) load();
    return false;
  }

  Future<void> pick(
    String key,
    String title,
    Map<String, String> options,
  ) async {
    final captured = _admission();
    if (!_admitted(captured) || !mounted) return;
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
    if (value == null || !_admitted(captured) || !mounted) return;
    if (value == captured.$2[key]) return;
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
      if (confirmed != true || !_admitted(captured) || !mounted) return;
    }
    final next = {...captured.$2}..remove(key);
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
    Widget group(String prefix, String title, Map<String, String> actions) =>
        ExpansionTile(
          title: Text(title),
          children: [
            ListTile(
              key: ValueKey('$prefix.capture'),
              title: Text(s.controlsCapture),
              subtitle: prefix == 'review'
                  ? const Text('Space, Enter, Numpad 1–7, Numpad Enter')
                  : null,
              leading: const Icon(Icons.keyboard),
              onTap: busy
                  ? null
                  : () async {
                      final captured = _admission();
                      if (!_admitted(captured) || !mounted) return;
                      final input = await showDialog<String>(
                        context: context,
                        builder: (context) => Focus(
                          autofocus: true,
                          onKeyEvent: (_, event) {
                            final kb = HardwareKeyboard.instance;
                            final name = prefix == 'review'
                                ? reviewerShortcutName(event.logicalKey)
                                : event.logicalKey.keyLabel.toUpperCase();
                            final modified =
                                kb.isControlPressed ||
                                kb.isAltPressed ||
                                kb.isMetaPressed ||
                                kb.isShiftPressed;
                            if (prefix == 'review' &&
                                name != null &&
                                (event is! KeyDownEvent || modified)) {
                              // The capture dialog consumes only its supported
                              // key family; do not activate a Material button
                              // with modified Space/Enter or a repeated key.
                              return KeyEventResult.handled;
                            }
                            if (event is! KeyDownEvent ||
                                modified ||
                                name == null ||
                                (prefix != 'review' &&
                                    !controlKeys.contains(name))) {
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
                      if (input != null && _admitted(captured) && mounted) {
                        await pick(
                          '$prefix.$input',
                          prefix == 'review'
                              ? reviewerShortcutLabels[input]!
                              : input,
                          actions,
                        );
                      }
                    },
            ),
            for (final e in {
              ...inputs,
              if (prefix == 'review') ...reviewerShortcutLabels,
            }.entries)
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
                          prefix == 'review' &&
                                  controlGestures.containsKey(e.key)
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
