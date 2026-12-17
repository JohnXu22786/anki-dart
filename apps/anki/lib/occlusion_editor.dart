/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/app_localizations.dart';

enum MaskShape { rect, ellipse, polygon, text }

class Mask {
  const Mask(
    this.number,
    this.rect, [
    this.oi,
    this.shape = MaskShape.rect,
    this.points = const [],
    this.label = '',
    this.scale = 1,
  ]);
  final int number;
  final Rect rect;
  final String? oi;
  final MaskShape shape;
  // Polygon vertices relative to its bounding box, in drawing order.
  final List<Offset> points;
  final String label;
  final double scale;

  Mask change({
    Rect? bounds,
    int? group,
    List<Offset>? vertices,
    String? text,
  }) => Mask(
    group ?? number,
    shape == MaskShape.text
        ? textRect(bounds ?? rect, text ?? label)
        : bounds ?? rect,
    oi,
    shape,
    vertices ?? points,
    text ?? label,
    scale,
  );

  static Rect textRect(Rect r, String value) {
    final width = (value.runes.length * .6 * r.height).clamp(0.0, 1 - r.left);
    return Rect.fromLTWH(r.left, r.top, width, r.height);
  }

  Rect resize(double dx, double dy) {
    final r = rect;
    return Rect.fromLTRB(
      r.left,
      r.top,
      (r.right + dx).clamp(r.left + r.width.clamp(0, .01), 1.0),
      (r.bottom + dy).clamp(r.top + r.height.clamp(0, .01), 1.0),
    );
  }

  String encode() {
    String n(double x) => x
        .toStringAsFixed(12)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
    final data = switch (shape) {
      MaskShape.rect => 'width=${n(rect.width)}:height=${n(rect.height)}',
      MaskShape.ellipse => 'rx=${n(rect.width / 2)}:ry=${n(rect.height / 2)}',
      MaskShape.polygon =>
        'points=${points.map((p) => "${n(rect.left + p.dx * rect.width)},${n(rect.top + p.dy * rect.height)}").join(" ")}',
      MaskShape.text =>
        'text=${label.replaceAll(":", r"\:")}:scale=${n(scale)}:fs=${(rect.height / scale).toStringAsFixed(20)}',
    };
    return '{{c$number::image-occlusion:${shape.name}:left=${n(rect.left)}:top=${n(rect.top)}:$data${oi == null ? "" : ":oi=$oi"}}}<br>';
  }

  bool canSplit(List<Mask> masks) =>
      number > 0 && masks.where((m) => m.number == number).length > 1;

  static bool validLabel(String value) =>
      !value.contains('\u0000') &&
      value.trim().isNotEmpty &&
      !RegExp(r'[{}<>\\\r\n&]').hasMatch(value);

  static List<Mask> parse(String text) {
    if (text.contains('\u0000')) throw const FormatException();
    final masks = <Mask>[];
    final pattern = RegExp(
      r'\s*\{\{c(0|[1-9]\d{0,2})::image-occlusion:(rect|ellipse|polygon|text):([^{}]+)\}\}(?:<br\s*/?>)?\s*',
    );
    int pos = 0;
    while (pos < text.length) {
      final m = pattern.matchAsPrefix(text, pos);
      if (m == null || int.parse(m[1]!) > 500) throw const FormatException();
      final shape = MaskShape.values.byName(m[2]!);
      if (m[1] == '0' && shape != MaskShape.text) throw const FormatException();
      final fields = <String, String>{};
      for (final part in m[3]!.replaceAll(r'\:', '\u0000').split(':')) {
        final eq = part.indexOf('=');
        if (eq < 1 || fields.containsKey(part.substring(0, eq))) {
          throw const FormatException();
        }
        fields[part.substring(0, eq)] = part
            .substring(eq + 1)
            .replaceAll('\u0000', ':');
      }
      double number(String? raw) {
        if (raw == null || !RegExp(r'^(?:\d*\.)?\d+$').hasMatch(raw)) {
          throw const FormatException();
        }
        final d = double.parse(raw);
        if (!d.isFinite) throw const FormatException();
        return d;
      }

      double read(String key) => number(fields.remove(key));
      final x = read('left'), y = read('top'), oi = fields.remove('oi');
      var points = <Offset>[];
      var label = '';
      var scale = 1.0;
      late Rect rect;
      switch (shape) {
        case MaskShape.rect:
          rect = Rect.fromLTWH(x, y, read('width'), read('height'));
        case MaskShape.ellipse:
          rect = Rect.fromLTWH(x, y, read('rx') * 2, read('ry') * 2);
        case MaskShape.text:
          label = fields.remove('text') ?? '';
          if (!validLabel(label)) throw const FormatException();
          scale = read('scale');
          if (scale < .0001 || scale > 1000) throw const FormatException();
          final h = read('fs') * scale;
          if (x >= 1) throw const FormatException();
          rect = textRect(Rect.fromLTWH(x, y, 0, h), label);
        case MaskShape.polygon:
          final raw = fields.remove('points') ?? '';
          final vertices = raw.split(' ').map((pair) {
            final parts = pair.split(',');
            if (parts.length != 2) throw const FormatException();
            return Offset(number(parts.first), number(parts.last));
          }).toList();
          if (vertices.length < 3) throw const FormatException();
          double right = x, bottom = y;
          for (final p in vertices) {
            if (p.dx < x || p.dy < y) throw const FormatException();
            if (p.dx > right) right = p.dx;
            if (p.dy > bottom) bottom = p.dy;
          }
          rect = Rect.fromLTRB(x, y, right, bottom);
          points = [
            for (final p in vertices)
              Offset((p.dx - x) / rect.width, (p.dy - y) / rect.height),
          ];
      }
      if (fields.isNotEmpty ||
          !rect.isFinite ||
          rect.width < 1e-8 ||
          rect.height < 1e-8 ||
          rect.right > 1.000000000001 ||
          rect.bottom > 1.000000000001 ||
          ![null, '0', '1'].contains(oi)) {
        throw const FormatException();
      }
      masks.add(
        Mask(
          int.parse(m[1]!),
          rect.intersect(const Rect.fromLTWH(0, 0, 1, 1)),
          oi,
          shape,
          points,
          label,
          scale,
        ),
      );
      pos = m.end;
    }
    return masks;
  }
}

class _Outline extends CustomPainter {
  const _Outline(this.mask, this.active);
  final Mask mask;
  final bool active;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    switch (mask.shape) {
      case MaskShape.ellipse:
        path.addOval(Offset.zero & size);
      case MaskShape.polygon:
        path.addPolygon([
          for (final p in mask.points)
            Offset(p.dx * size.width, p.dy * size.height),
        ], true);
      default:
        path.addRect(Offset.zero & size);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = active ? const Color(0x99ffac21) : const Color(0x8856596a),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = active ? Colors.deepOrange : Colors.white,
    );
  }

  @override
  bool shouldRepaint(_Outline old) => old.mask != mask || old.active != active;
}

Future<ui.Image> maskImage(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

enum MaskTransform { rotate, mirror, invert, trim }

class MaskFrame {
  const MaskFrame(this.width, this.height, this.matrix);
  final int width, height;
  final Matrix4 matrix;
  Future<Uint8List> render(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      if (codec.frameCount != 1 || width * height > 20000000) {
        throw const FormatException();
      }
      final source = (await codec.getNextFrame()).image;
      try {
        final recorder = ui.PictureRecorder();
        _SourcePainter(
          source,
          this,
        ).paint(Canvas(recorder), Size(width.toDouble(), height.toDouble()));
        final picture = recorder.endRecording();
        try {
          final result = await picture.toImage(width, height);
          try {
            final data = await result.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (data == null || data.lengthInBytes > 20 * 1024 * 1024) {
              throw const FormatException();
            }
            return data.buffer.asUint8List(
              data.offsetInBytes,
              data.lengthInBytes,
            );
          } finally {
            result.dispose();
          }
        } finally {
          picture.dispose();
        }
      } finally {
        source.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  (MaskFrame, List<Mask>) apply(MaskTransform op, List<Mask> masks) {
    // Reject malformed/out-of-frame anchors before deriving a transform. This
    // keeps a failed crop atomic and avoids silently clipping mask geometry.
    for (final m in masks) {
      if (!m.rect.isFinite ||
          m.rect.isEmpty ||
          m.rect.left < 0 ||
          m.rect.top < 0 ||
          m.rect.right > 1 ||
          m.rect.bottom > 1 ||
          m.points.any(
            (p) =>
                !p.dx.isFinite ||
                !p.dy.isFinite ||
                p.dx < 0 ||
                p.dx > 1 ||
                p.dy < 0 ||
                p.dy > 1,
          )) {
        throw const FormatException();
      }
    }
    var w = width, h = height;
    var crop = const Rect.fromLTWH(0, 0, 1, 1);
    switch (op) {
      case MaskTransform.rotate:
        w = height;
        h = width;
      case MaskTransform.trim:
        if (masks.isEmpty) throw const FormatException();
        final r = masks
            .map((m) {
              if (m.shape != MaskShape.text) return m.rect;
              // Use the same glyph metrics as the editor, at source-image
              // resolution, so crop includes wide glyphs and scaled labels.
              final painter = TextPainter(
                text: TextSpan(
                  text: m.label,
                  style: TextStyle(
                    inherit: false,
                    height: 1,
                    fontSize: m.rect.height * height,
                  ),
                ),
                textDirection: TextDirection.ltr,
                maxLines: 1,
              )..layout();
              final measuredWidth = painter.width / width;
              painter.dispose();
              return Rect.fromLTWH(
                m.rect.left,
                m.rect.top,
                measuredWidth,
                m.rect.height,
              );
            })
            .reduce((a, b) => a.expandToInclude(b));
        final x = (r.left * width).floor().clamp(0, width - 1);
        final y = (r.top * height).floor().clamp(0, height - 1);
        w = (r.right * width).ceil().clamp(x + 1, width) - x;
        h = (r.bottom * height).ceil().clamp(y + 1, height) - y;
        crop = Rect.fromLTWH(x / width, y / height, w / width, h / height);
      default:
        break;
    }
    Offset project(Offset p) => switch (op) {
      MaskTransform.rotate => Offset(1 - p.dy, p.dx),
      MaskTransform.mirror => Offset(1 - p.dx, p.dy),
      MaskTransform.invert => Offset(p.dx, 1 - p.dy),
      MaskTransform.trim => Offset(
        (p.dx - crop.left) / crop.width,
        (p.dy - crop.top) / crop.height,
      ),
    };
    final o = project(Offset.zero),
        x = project(const Offset(1, 0)) - o,
        y = project(const Offset(0, 1)) - o;
    final next = Matrix4(
      x.dx,
      x.dy,
      0,
      0,
      y.dx,
      y.dy,
      0,
      0,
      0,
      0,
      1,
      0,
      o.dx,
      o.dy,
      0,
      1,
    )..multiply(matrix);
    Offset bounded(Offset p) => Offset(p.dx.clamp(0, 1), p.dy.clamp(0, 1));
    final result = <Mask>[];
    for (final mask in masks) {
      final r = mask.rect;
      final corners = [
        r.topLeft,
        r.topRight,
        r.bottomLeft,
        r.bottomRight,
      ].map(project).map(bounded).toList();
      final box = Rect.fromLTRB(
        corners.map((p) => p.dx).reduce((a, b) => a < b ? a : b),
        corners.map((p) => p.dy).reduce((a, b) => a < b ? a : b),
        corners.map((p) => p.dx).reduce((a, b) => a > b ? a : b),
        corners.map((p) => p.dy).reduce((a, b) => a > b ? a : b),
      );
      if (box.isEmpty) throw const FormatException();
      final vertices = <Offset>[];
      for (final p in mask.points) {
        final q = project(r.topLeft + p.scale(r.width, r.height)) - box.topLeft;
        vertices.add(bounded(q.scale(1 / box.width, 1 / box.height)));
      }
      if (mask.shape == MaskShape.text) {
        // The glyphs stay upright; only their anchor moves. A transformed
        // bounding box would incorrectly turn the text's width into height.
        final anchor = bounded(project(r.topLeft));
        final textHeight = r.height * height / h;
        final painter = TextPainter(
          text: TextSpan(
            text: mask.label,
            style: TextStyle(
              inherit: false,
              height: 1,
              fontSize: textHeight * h,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();
        final textWidth = painter.width / w;
        painter.dispose();
        if (anchor.dx + textWidth > 1 + 1e-9 ||
            anchor.dy + textHeight > 1 + 1e-9) {
          throw const FormatException();
        }
        final textBounds = Rect.fromLTWH(
          anchor.dx,
          anchor.dy,
          0,
          textHeight.clamp(0.0, 1 - anchor.dy),
        );
        result.add(mask.change(bounds: textBounds));
      } else {
        result.add(mask.change(bounds: box, vertices: vertices));
      }
    }
    Mask.parse(result.map((m) => m.encode()).join());
    return (MaskFrame(w, h, next), result);
  }
}

class _SourcePainter extends CustomPainter {
  _SourcePainter(this.image, this.frame);
  final ui.Image image;
  final MaskFrame frame;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width, size.height);
    canvas.transform(frame.matrix.storage);
    canvas.scale(1 / image.width, 1 / image.height);
    canvas.drawImage(
      image,
      Offset.zero,
      Paint()..filterQuality = FilterQuality.none,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SourcePainter old) =>
      old.frame != frame || old.image != image;
}

class MaskEditor extends StatefulWidget {
  const MaskEditor({
    super.key,
    this.onTransform,
    required this.initial,
    required this.image,
    required this.floor,
  });
  final void Function(MaskFrame)? onTransform;
  final List<Mask> initial;
  final ui.Image image;
  final int floor;
  @override
  State<MaskEditor> createState() => _MaskEditorState();
}

class _MaskEditorState extends State<MaskEditor> {
  late List<Mask> masks = widget.initial;
  late int next =
      1 + masks.fold(widget.floor, (a, m) => a > m.number ? a : m.number);
  int selected = 0;
  bool resizing = true;
  late final original = MaskFrame(
    widget.image.width,
    widget.image.height,
    Matrix4.identity(),
  );
  late MaskFrame frame = original;
  final past = <(List<Mask>, MaskFrame)>[],
      future = <(List<Mask>, MaskFrame)>[];
  Widget get photo => frame == original
      ? RawImage(image: widget.image, fit: BoxFit.fill)
      : CustomPaint(painter: _SourcePainter(widget.image, frame));
  void transform(MaskTransform op) {
    if (start != null) return;
    try {
      final result = frame.apply(op, masks);
      setState(() {
        record(masks);
        frame = result.$1;
        masks = result.$2;
        selected = 0;
      });
    } on FormatException {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.maskError)),
      );
    }
  }

  List<Mask>? start;
  (int, bool)? owner;
  Offset distance = Offset.zero;

  @override
  void dispose() {
    widget.image.dispose();
    super.dispose();
  }

  void record(List<Mask> before) {
    past.add((before, frame));
    future.clear();
  }

  void travel(
    List<(List<Mask>, MaskFrame)> from,
    List<(List<Mask>, MaskFrame)> to,
  ) => setState(() {
    to.add((masks, frame));
    final state = from.removeLast();
    masks = state.$1;
    frame = state.$2;
    selected = 0;
  });
  void add([
    MaskShape shape = MaskShape.rect,
    String text = '',
    double h = .08,
  ]) => setState(() {
    record(masks);
    selected = masks.length;
    masks = [
      ...masks,
      Mask(
        shape == MaskShape.text ? 0 : next++,
        shape == MaskShape.text
            ? Mask.textRect(Rect.fromLTWH(.3, .3, 0, h), text)
            : const Rect.fromLTWH(.3, .3, .4, .4),
        masks.firstOrNull?.oi,
        shape,
        const [],
        text,
      ),
    ];
  });

  void replace(Mask mask) => setState(() {
    record(masks);
    masks = [...masks]..[selected] = mask;
  });

  Future<void> drawPolygon() async {
    final s = AppLocalizations.of(context)!;
    final points = <Offset>[];
    var cursor = const Offset(.5, .5);
    final result = await showDialog<Mask>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) {
          Mask? polygon;
          if (points.length >= 3) {
            var r = Rect.fromPoints(points.first, points.first);
            double area = 0;
            for (final (i, p) in points.indexed) {
              r = r.expandToInclude(Rect.fromPoints(p, p));
              final q = points[(i + 1) % points.length];
              area += p.dx * q.dy - q.dx * p.dy;
            }
            if (area.abs() > 1e-8 && r.width > .001 && r.height > .001) {
              polygon = Mask(
                next,
                r,
                masks.firstOrNull?.oi,
                MaskShape.polygon,
                [
                  for (final p in points)
                    Offset(
                      (p.dx - r.left) / r.width,
                      (p.dy - r.top) / r.height,
                    ),
                ],
              );
            }
          }
          return Dialog.fullscreen(
            child: SafeArea(
              child: Column(
                children: [
                  Text(s.maskPolygonHelp),
                  Wrap(
                    children: [
                      for (final pair in [
                        (Icons.arrow_left, const Offset(-.05, 0)),
                        (Icons.arrow_right, const Offset(.05, 0)),
                        (Icons.arrow_upward, const Offset(0, -.05)),
                        (Icons.arrow_downward, const Offset(0, .05)),
                      ])
                        IconButton(
                          tooltip:
                              'X ${(pair.$2.dx * 100).round()} Y ${(pair.$2.dy * 100).round()}',
                          onPressed: () => update(
                            () => cursor = Offset(
                              (cursor.dx + pair.$2.dx).clamp(0, 1),
                              (cursor.dy + pair.$2.dy).clamp(0, 1),
                            ),
                          ),
                          icon: Icon(pair.$1),
                        ),
                      IconButton(
                        tooltip:
                            '${s.add} ${(cursor.dx * 100).round()}%, ${(cursor.dy * 100).round()}%',
                        onPressed: () => update(() => points.add(cursor)),
                        icon: const Icon(Icons.add_location_alt),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: frame.width / frame.height,
                        child: LayoutBuilder(
                          builder: (_, c) => GestureDetector(
                            key: const Key('polygon-canvas'),
                            onTapUp: (e) => update(
                              () => points.add(
                                Offset(
                                  (e.localPosition.dx / c.maxWidth).clamp(0, 1),
                                  (e.localPosition.dy / c.maxHeight).clamp(
                                    0,
                                    1,
                                  ),
                                ),
                              ),
                            ),
                            child: Stack(
                              children: [
                                Positioned.fill(child: photo),
                                if (polygon != null)
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: _Outline(
                                        Mask(
                                          next,
                                          const Rect.fromLTWH(0, 0, 1, 1),
                                          null,
                                          MaskShape.polygon,
                                          List.of(points),
                                        ),
                                        true,
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  left: cursor.dx * c.maxWidth - 10,
                                  top: cursor.dy * c.maxHeight - 10,
                                  child: const Icon(
                                    Icons.add,
                                    size: 20,
                                    color: Colors.red,
                                  ),
                                ),
                                for (final p in points)
                                  Positioned(
                                    left: p.dx * c.maxWidth - 5,
                                    top: p.dy * c.maxHeight - 5,
                                    child: const CircleAvatar(
                                      radius: 5,
                                      backgroundColor: Colors.orange,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Wrap(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: Text(s.cancel),
                      ),
                      IconButton(
                        tooltip: s.maskUndo,
                        onPressed: points.isEmpty
                            ? null
                            : () => update(() => points.removeLast()),
                        icon: const Icon(Icons.undo),
                      ),
                      TextButton(
                        onPressed: polygon == null
                            ? null
                            : () => Navigator.pop(c, polygon),
                        child: Text(s.save),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (result != null && mounted) {
      setState(() {
        record(masks);
        selected = masks.length;
        masks = [...masks, result];
        next++;
      });
    }
  }

  Future<void> editText({bool editing = false}) async {
    final s = AppLocalizations.of(context)!;
    var value = editing ? masks[selected].label : '';
    Mask? fitted(String text) {
      if (!Mask.validLabel(text) || canvas.isEmpty) return null;
      var candidate = editing
          ? masks[selected].change(text: text)
          : Mask(
              0,
              const Rect.fromLTWH(.3, .3, 0, .08),
              null,
              MaskShape.text,
              const [],
              text,
            );
      for (var i = 0; i < 8; i++) {
        final b = measured(candidate, raw: true);
        if (b.width <= 0) return null;
        if (b.right <= 1) return candidate;
        final h = b.height * (1 - b.left) / b.width * .98;
        if (h < .00001) return null;
        candidate = candidate.change(
          bounds: Rect.fromLTWH(b.left, b.top, b.width, h),
        );
      }
      return null;
    }

    final result = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          title: Text(s.maskText),
          content: TextFormField(
            initialValue: value,
            autofocus: true,
            onChanged: (v) => update(() => value = v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(s.cancel),
            ),
            TextButton(
              onPressed: fitted(value) != null
                  ? () => Navigator.pop(c, value)
                  : null,
              child: Text(s.save),
            ),
          ],
        ),
      ),
    );
    if (result == null || !mounted) return;
    final label = fitted(result);
    if (label == null) return;
    if (editing) {
      replace(label);
    } else {
      add(MaskShape.text, result, label.rect.height);
    }
  }

  KeyEventResult keyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || masks.isEmpty || start != null) {
      return KeyEventResult.ignored;
    }
    final delta = {
      LogicalKeyboardKey.arrowUp: const Offset(0, -.01),
      LogicalKeyboardKey.arrowDown: const Offset(0, .01),
      LogicalKeyboardKey.arrowLeft: const Offset(-.01, 0),
      LogicalKeyboardKey.arrowRight: const Offset(.01, 0),
    }[event.logicalKey];
    if (delta == null) return KeyEventResult.ignored;
    final mask = masks[selected], r = measured(mask);
    final result = HardwareKeyboard.instance.isShiftPressed
        ? resized(mask, delta.dx, delta.dy)
        : Rect.fromLTWH(
            (r.left + delta.dx).clamp(0.0, 1 - r.width),
            (r.top + delta.dy).clamp(0.0, 1 - r.height),
            r.width,
            r.height,
          );
    if (r != result) replace(mask.change(bounds: result));
    return KeyEventResult.handled;
  }

  void remove() => setState(() {
    record(masks);
    masks = [...masks]..removeAt(selected);
    selected = 0;
  });

  Size canvas = Size.zero;
  TextStyle labelStyle(Rect r) => TextStyle(
    inherit: false,
    fontSize: r.height * canvas.height,
    height: 1,
    backgroundColor: Colors.black,
    color: Colors.white,
  );
  Rect measured(Mask m, {bool raw = false}) {
    final r = m.rect;
    if (m.shape != MaskShape.text || canvas.isEmpty) return r;
    final painter = TextPainter(
      text: TextSpan(text: m.label, style: labelStyle(r)),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble() / canvas.width;
    painter.dispose();
    return Rect.fromLTWH(
      r.left,
      r.top,
      raw ? width : width.clamp(.000001, 1.0),
      r.height,
    );
  }

  Rect resized(Mask m, double dx, double dy) {
    if (m.shape != MaskShape.text) return m.resize(dx, dy);
    final r = measured(m);
    final step = dy.abs() >= dx.abs() ? dy : dx * r.height / r.width;
    final height = (r.height + step).clamp(r.height.clamp(0.0, .01), 1 - r.top);
    final candidate = measured(
      m.change(bounds: Rect.fromLTWH(r.left, r.top, r.width, height)),
      raw: true,
    );
    return candidate.right > 1 && height > r.height ? r : candidate;
  }

  Widget box(int i, Size size, {bool handle = false}) {
    canvas = size;
    final r = measured(masks[i]);
    final style = labelStyle(r);
    final active = selected == i;
    return Positioned(
      key: ValueKey(handle ? -1 : i),
      left: handle
          ? (r.right * size.width - 20).clamp(
              0.0,
              (size.width - 40).clamp(0.0, size.width),
            )
          : r.left * size.width,
      top: handle
          ? (r.bottom * size.height - 20).clamp(
              0.0,
              (size.height - 40).clamp(0.0, size.height),
            )
          : r.top * size.height,
      width: handle ? 40 : r.width * size.width,
      height: handle ? 40 : r.height * size.height,
      child: Semantics(
        label: handle
            ? AppLocalizations.of(context)!.maskResize
            : '${switch (masks[i].shape) {
                MaskShape.ellipse => AppLocalizations.of(context)!.maskEllipse,
                MaskShape.polygon => AppLocalizations.of(context)!.maskPolygon,
                MaskShape.text => AppLocalizations.of(context)!.maskText,
                MaskShape.rect => AppLocalizations.of(context)!.maskRectangle,
              }} ${i + 1}, c${masks[i].number}, ${(r.left * 100).round()}%, ${(r.top * 100).round()}%',
        selected: active,
        child: GestureDetector(
          key: Key(handle ? 'mask-resize' : 'mask-$i'),
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (owner == null) setState(() => selected = i);
          },
          onPanStart: (_) {
            if (start != null) return;
            setState(() {
              selected = i;
              owner = (i, handle);
              start = masks;
              distance = Offset.zero;
            });
          },
          onPanUpdate: (event) {
            if (owner != (i, handle)) return;
            distance += event.delta;
            final old = start![i], b = measured(old);
            final dx = distance.dx / size.width, dy = distance.dy / size.height;
            final updated = handle
                ? resized(old, dx, dy)
                : Rect.fromLTWH(
                    (b.left + dx).clamp(0.0, 1 - b.width),
                    (b.top + dy).clamp(0.0, 1 - b.height),
                    b.width,
                    b.height,
                  );
            setState(() {
              masks = [...masks]..[i] = old.change(bounds: updated);
            });
          },
          onPanCancel: () => setState(() {
            if (owner != (i, handle)) return;
            owner = null;
            masks = start ?? masks;
            start = null;
          }),
          onPanEnd: (_) => setState(() {
            if (owner != (i, handle)) return;
            owner = null;
            if (start != null && start != masks) record(start!);
            start = null;
          }),
          child: handle
              ? const CircleAvatar(child: Icon(Icons.open_in_full))
              : CustomPaint(
                  painter: _Outline(masks[i], active),
                  child: masks[i].shape == MaskShape.text
                      ? Text(
                          masks[i].label,
                          style: style,
                          softWrap: false,
                          maxLines: 1,
                          textScaler: TextScaler.noScaling,
                          overflow: TextOverflow.clip,
                        )
                      : FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'c${masks[i].number}',
                            style: const TextStyle(
                              backgroundColor: Colors.black,
                              color: Colors.white,
                            ),
                          ),
                        ),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    final busy = start != null;
    return Focus(
      autofocus: true,
      onKeyEvent: keyEvent,
      child: Dialog.fullscreen(
        child: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  TextButton(
                    onPressed: busy ? null : () => Navigator.pop(context),
                    child: Text(s.cancel),
                  ),
                  Expanded(
                    child: Text(
                      s.maskEdit,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  TextButton(
                    onPressed:
                        busy || past.isEmpty || !masks.any((m) => m.number > 0)
                        ? null
                        : () {
                            if (frame != original) {
                              widget.onTransform?.call(frame);
                            }
                            Navigator.pop(context, (
                              masks.map((e) => e.encode()).join(),
                              next - 1,
                            ));
                          },
                    child: Text(
                      MaterialLocalizations.of(context).okButtonLabel,
                    ),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: frame.width / frame.height,
                    child: LayoutBuilder(
                      builder: (_, c) {
                        canvas = c.biggest;
                        return Stack(
                          children: [
                            Positioned.fill(child: photo),
                            for (int i = 0; i < masks.length; i++)
                              if (i != selected) box(i, c.biggest),
                            if (masks.isNotEmpty) box(selected, c.biggest),
                            if (masks.isNotEmpty && resizing)
                              box(selected, c.biggest, handle: true),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: s.add,
                      onPressed: busy || next > 500 ? null : add,
                      icon: const Icon(Icons.add_box_outlined),
                    ),
                    IconButton(
                      tooltip: s.maskResize,
                      isSelected: resizing,
                      onPressed: busy
                          ? null
                          : () => setState(() => resizing = !resizing),
                      icon: const Icon(Icons.open_in_full),
                    ),
                    IconButton(
                      tooltip: s.maskNext,
                      onPressed: busy || masks.length < 2
                          ? null
                          : () => setState(
                              () => selected = (selected + 1) % masks.length,
                            ),
                      icon: const Icon(Icons.select_all),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .deleteButtonTooltip,
                      onPressed: busy || masks.isEmpty ? null : remove,
                      icon: const Icon(Icons.delete_outline),
                    ),
                    IconButton(
                      tooltip: s.maskUndo,
                      onPressed: busy || past.isEmpty
                          ? null
                          : () => travel(past, future),
                      icon: const Icon(Icons.undo),
                    ),
                    IconButton(
                      tooltip: s.maskRedo,
                      onPressed: busy || future.isEmpty
                          ? null
                          : () => travel(future, past),
                      icon: const Icon(Icons.redo),
                    ),
                    IconButton(
                      tooltip: s.maskEllipse,
                      onPressed: busy || next > 500
                          ? null
                          : () => add(MaskShape.ellipse),
                      icon: const Icon(Icons.circle_outlined),
                    ),
                    IconButton(
                      tooltip: s.maskPolygon,
                      onPressed: busy || next > 500 ? null : drawPolygon,
                      icon: const Icon(Icons.change_history),
                    ),
                    IconButton(
                      tooltip: "${s.add} · ${s.maskText}",
                      onPressed: busy ? null : () => editText(),
                      icon: const Icon(Icons.text_fields),
                    ),
                    if (masks.isNotEmpty &&
                        masks[selected].shape == MaskShape.text)
                      IconButton(
                        tooltip: "${s.browserEdit} · ${s.maskText}",
                        onPressed: busy ? null : () => editText(editing: true),
                        icon: const Icon(Icons.edit),
                      ),
                    if (widget.onTransform != null)
                      PopupMenuButton<MaskTransform>(
                        tooltip: s.maskTransform,
                        enabled: !busy,
                        icon: const Icon(Icons.crop_rotate),
                        onSelected: transform,
                        itemBuilder: (_) => [
                          for (final op in MaskTransform.values)
                            PopupMenuItem(
                              value: op,
                              enabled:
                                  (op != MaskTransform.trim ||
                                  masks.isNotEmpty),
                              child: Text(switch (op) {
                                MaskTransform.rotate => s.maskClockwise,
                                MaskTransform.mirror => s.maskHorizontal,
                                MaskTransform.invert => s.maskVertical,
                                MaskTransform.trim => s.maskTrim,
                              }),
                            ),
                        ],
                      ),
                    if (masks.isNotEmpty && masks[selected].number != 0)
                      PopupMenuButton<int>(
                        tooltip: s.maskGroup,
                        enabled: !busy,
                        icon: const Icon(Icons.group_work),
                        onSelected: (value) => replace(
                          masks[selected].change(
                            group: value == 0 ? next++ : value,
                          ),
                        ),
                        itemBuilder: (_) => [
                          for (final id
                              in masks
                                  .map((m) => m.number)
                                  .where((id) => id > 0)
                                  .toSet())
                            CheckedPopupMenuItem(
                              enabled: masks[selected].number != id,
                              value: id,
                              checked: masks[selected].number == id,
                              child: Text('c$id'),
                            ),
                          if (next <= 500 && masks[selected].canSplit(masks))
                            PopupMenuItem(value: 0, child: Text(s.add)),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
