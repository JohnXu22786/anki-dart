/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:convert';

import 'package:flutter/services.dart';

import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/occlusion_editor.dart';

void main() {
  test("grouped masks follow image rotation, mirroring and crop", () {
    final f = MaskFrame(100, 50, Matrix4.identity());
    const masks = [
      Mask(2, Rect.fromLTWH(.1, .2, .4, .4), null, MaskShape.polygon, [
        Offset.zero,
        Offset(1, 0),
        Offset(0, 1),
      ]),
      Mask(2, Rect.fromLTWH(.5, .2, .2, .4), null, MaskShape.ellipse),
    ];
    final (rot, moved) = f.apply(MaskTransform.rotate, masks);
    expect((rot.width, rot.height), (50, 100));
    expect(moved.first.rect.left, closeTo(.4, 1e-10));
    expect(moved.first.points.first, const Offset(1, 0));
    final (flip, mirrored) = rot.apply(MaskTransform.mirror, moved);
    final (cropped, trimmed) = flip.apply(MaskTransform.trim, mirrored);
    expect(cropped.width, inInclusiveRange(20, 22));
    expect(cropped.height, inInclusiveRange(60, 62));
    expect(
      Mask.parse(trimmed.map((m) => m.encode()).join()).map((m) => m.number),
      [2, 2],
    );
  });
  test('exact-fit annotation crop tolerates floating point rounding', () {
    final frame = MaskFrame(100, 100, Matrix4.identity());
    final masks = Mask.parse(
      '{{c0::image-occlusion:text:left=.2:top=.3:text=a:scale=1:fs=.1}}',
    );
    final (_, cropped) = frame.apply(MaskTransform.trim, masks);
    expect(
      Mask.parse(cropped.single.encode()).single.rect.bottom,
      closeTo(1, 1e-9),
    );
  });
  test('text anchors stay editable and upright through frame transforms', () {
    const text = Mask(
      0,
      Rect.fromLTWH(.2, .6, .09, .05),
      null,
      MaskShape.text,
      [],
      'abc',
      1,
    );
    final frame = MaskFrame(100, 50, Matrix4.identity());
    final (rotated, oneTurn) = frame.apply(MaskTransform.rotate, [text]);
    expect(rotated.width, 50);
    expect(oneTurn.single.label, 'abc');
    expect(oneTurn.single.rect.top, closeTo(.2, 1e-10));
    expect(oneTurn.single.rect.left, closeTo(.4, 1e-10));
    expect(Mask.parse(oneTurn.single.encode()).single.label, 'abc');
    var turn = (rotated, oneTurn);
    for (var i = 0; i < 3; i++) {
      turn = turn.$1.apply(MaskTransform.rotate, turn.$2);
    }
    final fourTurns = turn.$2;
    expect(fourTurns.single.rect.left, closeTo(text.rect.left, 1e-10));
    expect(fourTurns.single.rect.top, closeTo(text.rect.top, 1e-10));
    final (_, flipped) = frame.apply(MaskTransform.mirror, [text]);
    final (_, restored) = frame.apply(MaskTransform.mirror, flipped);
    expect(restored.single.rect.left, closeTo(text.rect.left, 1e-10));
    final (_, cropped) = frame.apply(MaskTransform.trim, [text]);
    expect(cropped.single.label, 'abc');
    expect(Mask.parse(cropped.single.encode()).single.label, 'abc');
    final portrait = MaskFrame(100, 300, Matrix4.identity());
    final (_, portraitCrop) = portrait.apply(MaskTransform.trim, [
      const Mask(
        0,
        Rect.fromLTWH(.2, .2, .05, .08),
        null,
        MaskShape.text,
        [],
        'abc',
      ),
    ]);
    expect(portraitCrop.single.rect.right, greaterThan(.25));
    expect(
      () => frame.apply(MaskTransform.trim, const []),
      throwsFormatException,
    );
  });
  testWidgets("render writes rotated pixels and leaves the input unchanged", (
    tester,
  ) async {
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 1, 1),
        Paint()..color = const Color(0xffff0000),
      );
      final picture = recorder.endRecording();
      final src = await picture.toImage(2, 1);
      final data = (await src.toByteData(format: ui.ImageByteFormat.png))!
          .buffer
          .asUint8List();
      src.dispose();
      picture.dispose();
      final frame = MaskFrame(
        2,
        1,
        Matrix4.identity(),
      ).apply(MaskTransform.rotate, []).$1;
      final output = await maskImage(await frame.render(data));
      expect((output.width, output.height), (1, 2));
      expect((await output.toByteData())!.buffer.asUint8List(), [
        255,
        0,
        0,
        255,
        0,
        0,
        0,
        0,
      ]);
      output.dispose();
    });
  });
  test("small decimal font sizes survive reload", () {
    const label = Mask(
      0,
      Rect.fromLTWH(.2, .2, .00006, .0001),
      null,
      MaskShape.text,
      [],
      "A",
      1000,
    );
    expect(
      Mask.parse(label.encode()).single.rect.height,
      closeTo(.0001, 1e-12),
    );
  });
  test("scaled annotation at bottom survives reload", () {
    const label = Mask(
      0,
      Rect.fromLTWH(.1, .2, .48, .8),
      null,
      MaskShape.text,
      [],
      "A",
      7,
    );
    expect(Mask.parse(label.encode()).single.rect.bottom, closeTo(1, 1e-12));
  });
  const raw =
      '{{c2::image-occlusion:rect:top=.1:left=.1:width=.5:height=.4:oi=1}}<br>';
  test('nonrectangular masks preserve group and normalized geometry', () {
    const data =
        r'{{c3::image-occlusion:ellipse:left=.2:top=.1:rx=.1:ry=.2:oi=1}}<br>{{c3::image-occlusion:polygon:left=.2:top=.2:points=.2,.2 .5,.4 .6,.7 .2,.6}}<br>{{c0::image-occlusion:text:left=.1:top=.1:text=A\:B:scale=1:fs=.1}}<br>';
    final masks = Mask.parse(data);
    expect(masks.map((m) => m.number), [3, 3, 0]);
    expect(masks.last.label, 'A:B');
    expect(masks[1].points.length, 4);
    for (final m in masks) {
      final changed = m.change(bounds: m.rect.translate(.05, .05), group: 7);
      final copy = Mask.parse(changed.encode()).single;
      expect(copy.shape, m.shape);
      expect(copy.number, 7);
      expect(copy.rect.left, closeTo(m.rect.left + .05, 1e-9));
      expect(copy.encode(), changed.encode());
    }
  });
  test('group identity, flags and unsupported content', () {
    expect(Mask.parse(raw.replaceFirst('c2', 'c500')).single.number, 500);
    expect(
      () => Mask.parse(raw.replaceFirst('c2', 'c501')),
      throwsFormatException,
    );
    expect(Mask.validLabel('A\u0000B'), isFalse);
    final group = Mask.parse(raw + raw);
    expect(group.first.canSplit(group), isTrue);
    expect(group.first.canSplit([group.first]), isFalse);
    expect(group.map((m) => m.number), [2, 2]);
    expect(Mask.parse(group.last.encode()).single.oi, '1');
    for (final bad in [
      '${raw}x',
      raw.replaceFirst('rect', 'ellipse'),
      raw.replaceFirst('oi', 'angle'),
      raw.replaceFirst('.5', '1'),
      raw.replaceFirst('oi', 'top'),
    ]) {
      expect(() => Mask.parse(bad), throwsFormatException);
    }
  });
  testWidgets('mixed masks rotate, undo, redo and reopen together', (t) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(Colors.white, BlendMode.src);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(200, 100);
    picture.dispose();
    MaskFrame? saved;
    (String, int)? result;
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showDialog<(String, int)>(
                context: context,
                builder: (_) => MaskEditor(
                  initial: Mask.parse(
                    '$raw{{c0::image-occlusion:text:left=.3:top=.5:text=abc:scale=1:fs=.05}}',
                  ),
                  image: image,
                  floor: 2,
                  onTransform: (value) => saved = value,
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    Future<void> tap(Finder target) async {
      await t.ensureVisible(target);
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await tap(find.text('Open'));
    final start = t.getCenter(find.text('abc'));
    await tap(find.byIcon(Icons.crop_rotate));
    await tap(
      find.byWidgetPredicate(
        (w) =>
            w is PopupMenuItem<MaskTransform> &&
            w.value == MaskTransform.rotate,
      ),
    );
    final moved = t.getCenter(find.text('abc'));
    expect(moved, isNot(start));
    await tap(find.byIcon(Icons.undo));
    expect(t.getCenter(find.text('abc')), start);
    await tap(find.byIcon(Icons.redo));
    expect(t.getCenter(find.text('abc')), moved);
    await tap(find.widgetWithText(TextButton, 'OK'));
    final reopened = Mask.parse(result!.$1);
    expect((saved!.width, saved!.height), (100, 200));
    expect(reopened.first.number, 2);
    expect(reopened.last.label, 'abc');
    expect(reopened.last.rect.left, closeTo(.5, 1e-9));
    expect(reopened.last.rect.top, closeTo(.3, 1e-9));
  });
  testWidgets('portrait image keeps annotation font relative to height', (
    t,
  ) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(Colors.white, BlendMode.src);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(100, 300);
    picture.dispose();
    await t.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: MaskEditor(
          initial: Mask.parse(
            '{{c0::image-occlusion:text:left=.1:top=.1:text=abc:scale=1:fs=.08}}',
          ),
          image: image,
          floor: 0,
        ),
      ),
    );
    await t.pumpAndSettle();
    final label = find.text('abc');
    final height = t.getSize(find.byType(RawImage)).height;
    expect(t.widget<Text>(label).style!.fontSize, closeTo(height * .08, 1e-5));
    expect(t.getSize(label).width, greaterThan(height * .08));
    final imageBounds = t.getRect(find.byType(RawImage));
    await t.drag(find.byKey(const Key('mask-0')), const Offset(500, 0));
    await t.pumpAndSettle();
    expect(t.getRect(label).right, closeTo(imageBounds.right, 1));
  });
  for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
    testWidgets('move resize delete undo redo $kind', (t) async {
      await t.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final bytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );
      (String, int)? result;
      final image = await t.runAsync(() => maskImage(bytes));
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () async {
                result = await showDialog<(String, int)>(
                  context: c,
                  builder: (_) => MaskEditor(
                    initial: Mask.parse(raw),
                    image: image!,
                    floor: 4,
                  ),
                );
              },
              child: const Text('start'),
            ),
          ),
        ),
      );
      Future<void> tap(Finder f) async {
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap(find.text('start'));
      final mask = find.byKey(const Key('mask-0'));
      final before = t.getCenter(mask);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pumpAndSettle();
      expect(t.getCenter(mask).dx, greaterThan(before.dx));
      if (kind == PointerDeviceKind.touch) {
        final first = await t.startGesture(t.getCenter(mask), pointer: 21);
        await first.moveBy(const Offset(30, 0));
        await t.pump();
        final position = t.getCenter(mask);
        await t.tap(find.byKey(const Key('mask-resize')), pointer: 22);
        await first.moveBy(const Offset(20, 0));
        await first.up();
        await t.pumpAndSettle();
        expect(t.getCenter(mask).dx, greaterThan(position.dx));
      }
      await t.drag(mask, const Offset(45, 40), kind: kind);
      await t.pumpAndSettle();
      await t.drag(
        find.byKey(const Key('mask-resize')),
        const Offset(40, 40),
        kind: kind,
      );
      await t.pumpAndSettle();
      await tap(find.byIcon(Icons.add_box_outlined));
      expect(find.text('c5'), findsOneWidget);
      await tap(find.byIcon(Icons.delete_outline));
      await tap(find.byIcon(Icons.undo));
      expect(find.text('c5'), findsOneWidget);
      await tap(find.byIcon(Icons.redo));
      if (kind == PointerDeviceKind.mouse) {
        final button = find.byIcon(Icons.change_history);
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        await tap(button);
        final canvas = find.byKey(const Key('polygon-canvas'));
        final bounds = t.getRect(canvas);
        Future<void> point(double x, double y) async {
          await t.tapAt(
            bounds.topLeft + Offset(bounds.width * x, bounds.height * y),
          );
          await t.pumpAndSettle();
        }

        await point(.55, .55);
        await point(.7, .7);
        await point(.55, .55);
        final save = find.widgetWithText(TextButton, 'Save');
        expect(t.widget<TextButton>(save).onPressed, isNull);
        await tap(find.byIcon(Icons.undo).last);
        await point(.85, .85);
        expect(t.widget<TextButton>(save).onPressed, isNull);
        await point(.55, .85);
        await tap(save);
      }
      await tap(find.text('OK'));
      final reopened = Mask.parse(result!.$1);
      if (kind == PointerDeviceKind.mouse) {
        expect(reopened.last.shape, MaskShape.polygon);
        expect(reopened.last.points.length, 4);
      }
      final moved = reopened.first;
      expect(moved.number, 2);
      expect(moved.rect.left, greaterThan(.1));
      expect(moved.rect.width, greaterThan(.5));
    });
  }
}
