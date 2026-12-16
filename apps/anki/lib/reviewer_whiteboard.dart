/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:ui' as ui;

import 'package:anki_dart/anki_dart.dart'
    show
        WhiteboardDrawingHistory,
        WhiteboardDrawingAction,
        WhiteboardToolState,
        WhiteboardToolbarAlignment,
        BrushInfo;
import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';
import 'text_export_delivery.dart';

typedef _Stroke = WhiteboardDrawingAction<List<Offset>>;

class ReviewerWhiteboard extends StatefulWidget {
  const ReviewerWhiteboard({
    super.key,
    required this.visible,
    this.saver = const FileSaverTextFileSaveAs(),
  });
  final bool visible;
  final TextFileSaveAs saver;
  @override
  State<ReviewerWhiteboard> createState() => ReviewerBoardState();
}

class ReviewerBoardState extends State<ReviewerWhiteboard> {
  final history = WhiteboardDrawingHistory<List<Offset>>();
  final tools = WhiteboardToolState(
    activeStrokeWidth: 3,
    brushes: const [BrushInfo(color: 0xff1565c0, width: 3)],
    brushColor: 0xff1565c0,
  );
  final _palette = GlobalKey<PopupMenuButtonState<int>>();
  Size? sheet;
  Size? _canvasSize;

  void shortcut(String action) {
    if (!widget.visible || pointer != null) return;
    switch (action) {
      case 'TOGGLE_STYLUS':
        setState(() => tools.toggleStylusOnlyMode());
      case 'TOGGLE_TOOLBAR':
        setState(() => tools.toggleToolbar());
      case 'SAVE':
        final size = _canvasSize;
        if (!saving && size != null && !size.isEmpty && history.paths.isNotEmpty) {
          save(size);
        }
      case 'UNDO':
        if (history.undoStack.isNotEmpty) setState(history.undo);
      case 'REDO':
        if (history.redoStack.isNotEmpty) setState(history.redo);
      case 'CLEAR':
        clearInk();
      case 'TOGGLE_ERASER':
        toggleEraser();
    }
  }

  void toggleEraser() {
    if (pointer == null && widget.visible) {
      setState(() => tools.toggleEraser(displayWidth: context.size!.width));
    }
  }

  void clearInk() {
    if (pointer == null && widget.visible && history.paths.isNotEmpty) {
      setState(history.clearCanvas);
    }
  }

  void chooseColor() {
    if (pointer != null || !widget.visible) return;
    if (tools.isToolbarShown) {
      _palette.currentState?.showButtonMenu();
      return;
    }
    setState(() => tools.setIsToolbarShown(true));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && pointer == null && widget.visible && tools.isToolbarShown) {
        _palette.currentState?.showButtonMenu();
      }
    });
  }

  int? pointer;
  _Stroke? _pending;
  bool saving = false;
  @override
  void didUpdateWidget(ReviewerWhiteboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.visible) cancel();
  }

  void cancel() {
    _pending = null;
    pointer = null;
  }

  Future<void> save(Size size) async {
    setState(() => saving = true);
    try {
      final recorder = ui.PictureRecorder();
      _Ink(history.paths, sheet!).paint(Canvas(recorder), size);
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(
          size.width.ceil(),
          size.height.ceil(),
        );
        try {
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          if (mounted) {
            await widget.saver.save(
              fileName: 'whiteboard.png',
              bytes: data!.buffer.asUint8List(
                data.offsetInBytes,
                data.lengthInBytes,
              ),
              mimeType: 'image/png',
            );
          }
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.boardFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    if (!widget.visible) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, c) {
        final height = c.maxHeight.clamp(0.0, 48.0);
        final vertical =
            c.maxWidth >= 112 &&
            tools.toolbarAlignment != WhiteboardToolbarAlignment.bottom;
        final size = vertical
            ? Size(c.maxWidth - 56, c.maxHeight)
            : Size(c.maxWidth, c.maxHeight - height);
        _canvasSize = size;
        Offset point(PointerEvent e) => Offset(
          e.localPosition.dx / size.width,
          e.localPosition.dy / size.height,
        );
        Widget button(
          String label,
          IconData icon,
          VoidCallback? action, [
          bool? selected,
        ]) => IconButton(
          tooltip: label,
          icon: Icon(icon),
          isSelected: selected,
          onPressed: pointer != null || action == null
              ? null
              : () => setState(action),
        );
        final toolbar = !tools.isToolbarShown
            ? Center(child: button('${s.boardOpen} · ${s.controlsToolbar}', Icons.more_horiz, tools.toggleToolbar))
            : Material(
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: ListView(
            scrollDirection: vertical ? Axis.vertical : Axis.horizontal,
            children: [
              button('${s.boardOpen} · ${s.controlsToolbar}', Icons.expand_less, tools.toggleToolbar),
              PopupMenuButton<int>(
                key: _palette,
                tooltip: s.boardPen,
                enabled: pointer == null,
                icon: Icon(Icons.color_lens, color: Color(tools.brushColor)),
                onSelected: (value) => setState(() {
                  if (tools.isEraserActive) tools.setActiveBrush(0);
                  tools.updateBrushColor(value);
                }),
                itemBuilder: (_) => [
                  for (final item in {
                    0xff1565c0: s.boardBlue,
                    0xffe53935: s.boardRed,
                    0xff00897b: s.boardGreen,
                  }.entries)
                    PopupMenuItem(value: item.key, child: Text(item.value)),
                ],
              ),
              button(
                s.boardErase,
                Icons.auto_fix_normal,
                () => tools.toggleEraser(displayWidth: size.width),
                tools.isEraserActive,
              ),
              PopupMenuButton<double>(
                tooltip: s.boardWidth,
                enabled: pointer == null && !tools.isEraserActive,
                icon: const Icon(Icons.line_weight),
                initialValue: tools.activeStrokeWidth,
                onSelected: (width) =>
                    setState(() => tools.setActiveStrokeWidth(width)),
                itemBuilder: (_) => [
                  for (final width in const [1.0, 3.0, 6.0, 12.0, 24.0])
                    PopupMenuItem(
                      value: width,
                      child: Text('${width.round()} px'),
                    ),
                ],
              ),
              PopupMenuButton<WhiteboardToolbarAlignment>(
                tooltip: s.boardPosition,
                enabled: pointer == null,
                icon: const Icon(Icons.align_horizontal_left),
                onSelected: (v) => setState(() => tools.setToolbarAlignment(v)),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: WhiteboardToolbarAlignment.bottom,
                    child: Text(s.preferencesPositionBottom),
                  ),
                  PopupMenuItem(
                    value: WhiteboardToolbarAlignment.left,
                    child: Text(s.boardLeft),
                  ),
                  PopupMenuItem(
                    value: WhiteboardToolbarAlignment.right,
                    child: Text(s.boardRight),
                  ),
                ],
              ),
              button(
                s.boardUndo,
                Icons.undo,
                history.undoStack.isEmpty ? null : history.undo,
              ),
              button(
                s.boardRedo,
                Icons.redo,
                history.redoStack.isEmpty ? null : history.redo,
              ),
              button(
                s.boardClear,
                Icons.delete_outline,
                history.paths.isEmpty ? null : history.clearCanvas,
              ),
              button(
                s.boardStylus,
                Icons.edit,
                tools.toggleStylusOnlyMode,
                tools.isStylusOnlyMode,
              ),
              IconButton(
                tooltip: s.boardSave,
                icon: const Icon(Icons.download),
                onPressed:
                    saving ||
                        pointer != null ||
                        history.paths.isEmpty ||
                        size.isEmpty
                    ? null
                    : () => save(size),
              ),
            ],
          ),
        );
        final canvas = Expanded(
          child: Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              final inverted = e.kind == ui.PointerDeviceKind.invertedStylus;
              if (pointer != null ||
                  size.isEmpty ||
                  tools.isStylusOnlyMode &&
                      !inverted &&
                      e.kind != ui.PointerDeviceKind.stylus) {
                return;
              }
              final erase = inverted || tools.isEraserActive;
              setState(() {
                sheet ??= size;
                pointer = e.pointer;
                _pending = _Stroke(
                  path: [point(e)],
                  color: tools.brushColor,
                  strokeWidth: erase ? 24 : tools.activeStrokeWidth,
                  isEraser: erase,
                );
              });
            },
            onPointerMove: (e) {
              if (size.isEmpty && e.pointer == pointer) {
                setState(cancel);
                return;
              }
              if (e.pointer == pointer) {
                setState(() => _pending!.path.add(point(e)));
              }
            },
            onPointerCancel: (e) {
              if (e.pointer == pointer) setState(cancel);
            },
            onPointerUp: (e) {
              if (size.isEmpty && e.pointer == pointer) {
                setState(cancel);
                return;
              }
              if (e.pointer == pointer) {
                setState(() {
                  final end = point(e);
                  if (end != _pending!.path.last) _pending!.path.add(end);
                  if (!_pending!.isEraser ||
                      _hitsInk(_pending!, history.paths, sheet!)) {
                    history.addCompletedAction(_pending!);
                  }
                  cancel();
                });
              }
            },
            child: CustomPaint(
              size: size,
              painter: _Ink([...history.paths, ?_pending], sheet ?? size),
            ),
          ),
        );
        if (vertical) {
          return Row(
            textDirection: TextDirection.ltr,
            children: [
              if (tools.toolbarAlignment == WhiteboardToolbarAlignment.left)
                SizedBox(width: 56, child: toolbar),
              canvas,
              if (tools.toolbarAlignment == WhiteboardToolbarAlignment.right)
                SizedBox(width: 56, child: toolbar),
            ],
          );
        }
        return Column(
          children: [
            canvas,
            SizedBox(height: height, child: toolbar),
          ],
        );
      },
    );
  }
}

class _Ink extends CustomPainter {
  _Ink(this.strokes, this.sheet);
  final Size sheet;
  final List<_Stroke> strokes;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || sheet.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / sheet.width, size.height / sheet.height);
    size = sheet;
    canvas.clipRect(Offset.zero & size);
    // Keep clear blending isolated from the card underneath.
    canvas.saveLayer(Offset.zero & size, Paint());
    Offset scale(Offset p) => p.scale(size.width, size.height);
    for (final stroke in strokes) {
      final paint = Paint()
        ..color = Color(stroke.color)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = stroke.strokeWidth
        ..blendMode = stroke.isEraser ? BlendMode.clear : BlendMode.srcOver;
      final start = scale(stroke.path.first);
      if (stroke.path.every((p) => p == stroke.path.first)) {
        canvas.drawCircle(start, stroke.strokeWidth / 2, paint);
      } else {
        final path = Path()..moveTo(start.dx, start.dy);
        for (final p in stroke.path.skip(1)) {
          final q = scale(p);
          path.lineTo(q.dx, q.dy);
        }
        canvas.drawPath(path, paint..style = PaintingStyle.stroke);
      }
    }
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Ink oldDelegate) => true;
}

// Traverse from newest to oldest. Each later eraser masks earlier ink.
// A segment is a rectangle with round caps, including isolated dots.
bool _hitsInk(_Stroke eraser, List<_Stroke> strokes, Size size) {
  Path footprint(_Stroke stroke) {
    final path = Path();
    final r = stroke.strokeWidth / 2;
    Offset? previous;
    for (final point in stroke.path) {
      final b = point.scale(size.width, size.height);
      final a = previous;
      path.addOval(Rect.fromCircle(center: b, radius: r));
      if (a != null && a != b) {
        final v = b - a;
        final n = Offset(-v.dy, v.dx) * (r / v.distance);
        path.addPolygon([a - n, b - n, b + n, a + n], true);
      }
      previous = b;
    }
    return path;
  }

  var remaining = Path.combine(
    PathOperation.intersect,
    footprint(eraser),
    Path()..addRect(Offset.zero & size),
  );
  for (final stroke in strokes.reversed) {
    if (remaining.getBounds().isEmpty) return false;
    final path = footprint(stroke);
    if (stroke.isEraser) {
      remaining = Path.combine(PathOperation.difference, remaining, path);
    } else if (!Path.combine(
      PathOperation.intersect,
      remaining,
      path,
    ).getBounds().isEmpty) {
      return true;
    }
  }
  return false;
}
