/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anki_app/l10n/app_localizations.dart';
import 'package:anki_app/occlusion_editor.dart';

void main() {
  const raw =
      '{{c2::image-occlusion:rect:top=.1:left=.1:width=.5:height=.4:oi=1}}<br>';
  test('group identity, flags and unsupported content', () {
    expect(Mask.parse(raw.replaceFirst('c2', 'c500')).single.number, 500);
    expect(
      () => Mask.parse(raw.replaceFirst('c2', 'c501')),
      throwsFormatException,
    );
    final group = Mask.parse(raw + raw);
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
      await tap(find.text('OK'));
      final moved = Mask.parse(result!.$1).single;
      expect(moved.number, 2);
      expect(moved.rect.left, greaterThan(.1));
      expect(moved.rect.width, greaterThan(.5));
    });
  }
}
