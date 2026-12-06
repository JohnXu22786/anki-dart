/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:anki_app/reviewer_math.dart';
import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders inline and block Anki MathJax card markup', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Html(
            data:
                '<p>Inline <anki-mathjax>\\frac{a}{b}</anki-mathjax></p>'
                '<anki-mathjax block>\\int_0^1 x dx</anki-mathjax>',
            extensions: const [ReviewerMathJaxHtmlExtension()],
          ),
        ),
      ),
    );

    final math = tester.widgetList<Math>(find.byType(Math)).toList();
    expect(math, hasLength(2));
    expect(math[0].mathStyle, MathStyle.text);
    expect(math[1].mathStyle, MathStyle.display);
    expect(math.every((widget) => widget.parseError == null), isTrue);
  });

  testWidgets('shows the original expression when TeX cannot be parsed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Html(
            data: '<anki-mathjax>\\frac{broken</anki-mathjax>',
            extensions: const [ReviewerMathJaxHtmlExtension()],
          ),
        ),
      ),
    );

    expect(find.text(r'\frac{broken'), findsOneWidget);
  });
}
