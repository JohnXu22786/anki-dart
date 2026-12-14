/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'l10n/app_localizations.dart';

class Mask {
  const Mask(this.number, this.rect, [this.oi]);
  final int number;
  final Rect rect;
  final String? oi;

  String encode() {
    String n(double x) => x
        .toStringAsFixed(12)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
    return '{{c$number::image-occlusion:rect:left=${n(rect.left)}:top=${n(rect.top)}:width=${n(rect.width)}:height=${n(rect.height)}${oi == null ? "" : ":oi=$oi"}}}<br>';
  }

  // Reject the entire draft if anything would be silently dropped.
  static List<Mask> parse(String text) {
    final masks = <Mask>[];
    final pattern = RegExp(
      r'\s*\{\{c([1-9]\d{0,2})::image-occlusion:rect((?::(?:left|top|width|height|oi)=(?:\d*\.)?\d+)+)\}\}(?:<br\s*/?>)?\s*',
    );
    int pos = 0;
    while (pos < text.length) {
      final m = pattern.matchAsPrefix(text, pos);
      if (m == null) throw const FormatException();
      if (int.parse(m[1]!) > 500) throw const FormatException();
      final fields = <String, String>{};
      for (final part in m[2]!.substring(1).split(':')) {
        final pair = part.split('=');
        if (fields.containsKey(pair.first)) throw const FormatException();
        fields[pair.first] = pair.last;
      }
      double read(String key) => double.parse(fields[key] ?? '');
      final rect = Rect.fromLTWH(
        read('left'),
        read('top'),
        read('width'),
        read('height'),
      );
      final oi = fields['oi'];
      if (!rect.isFinite ||
          rect.width < 1e-9 ||
          rect.height < 1e-9 ||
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
        ),
      );
      pos = m.end;
    }
    return masks;
  }
}

Future<ui.Image> maskImage(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

class MaskEditor extends StatefulWidget {
  const MaskEditor({
    super.key,
    required this.initial,
    required this.image,
    required this.floor,
  });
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
  final past = <List<Mask>>[], future = <List<Mask>>[];
  List<Mask>? start;
  (int, bool)? owner;
  Offset distance = Offset.zero;

  @override
  void dispose() {
    widget.image.dispose();
    super.dispose();
  }

  void record(List<Mask> before) {
    past.add(before);
    future.clear();
  }

  void travel(List<List<Mask>> from, List<List<Mask>> to) => setState(() {
    to.add(masks);
    masks = from.removeLast();
    selected = 0;
  });
  void add() => setState(() {
    record(masks);
    selected = masks.length;
    masks = [
      ...masks,
      Mask(next++, const Rect.fromLTWH(.3, .3, .4, .4), masks.firstOrNull?.oi),
    ];
  });
  void remove() => setState(() {
    record(masks);
    masks = [...masks]..removeAt(selected);
    selected = 0;
  });

  Widget box(int i, Size size, {bool handle = false}) {
    final r = masks[i].rect;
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
            : 'c${masks[i].number}',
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
            final old = start![i], b = old.rect;
            final dx = distance.dx / size.width, dy = distance.dy / size.height;
            final updated = handle
                ? Rect.fromLTRB(
                    b.left,
                    b.top,
                    (b.right + dx).clamp(b.left + b.width.clamp(0, .02), 1.0),
                    (b.bottom + dy).clamp(b.top + b.height.clamp(0, .02), 1.0),
                  )
                : Rect.fromLTWH(
                    (b.left + dx).clamp(0.0, 1 - b.width),
                    (b.top + dy).clamp(0.0, 1 - b.height),
                    b.width,
                    b.height,
                  );
            setState(() {
              masks = [...masks]..[i] = Mask(old.number, updated, old.oi);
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
              : DecoratedBox(
                  decoration: BoxDecoration(
                    color: active
                        ? const Color(0x99ffac21)
                        : const Color(0x8856596a),
                    border: Border.all(
                      color: active ? Colors.deepOrange : Colors.white,
                      width: 2,
                    ),
                  ),
                  child: FittedBox(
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
    return Dialog.fullscreen(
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
                  onPressed: busy || past.isEmpty || masks.isEmpty
                      ? null
                      : () => Navigator.pop(context, (
                          masks.map((e) => e.encode()).join(),
                          next - 1,
                        )),
                  child: Text(MaterialLocalizations.of(context).okButtonLabel),
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: AspectRatio(
                  aspectRatio: widget.image.width / widget.image.height,
                  child: LayoutBuilder(
                    builder: (_, c) => Stack(
                      children: [
                        Positioned.fill(
                          child: RawImage(
                            image: widget.image,
                            fit: BoxFit.fill,
                          ),
                        ),
                        for (int i = 0; i < masks.length; i++)
                          if (i != selected) box(i, c.biggest),
                        if (masks.isNotEmpty) box(selected, c.biggest),
                        if (masks.isNotEmpty && resizing)
                          box(selected, c.biggest, handle: true),
                      ],
                    ),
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
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
