/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'package:flutter/material.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:flutter_math_fork/flutter_math.dart';

/// Renders Core's `<anki-mathjax>` card fragments without a platform WebView.
final class ReviewerMathJaxHtmlExtension extends HtmlExtension {
  const ReviewerMathJaxHtmlExtension();

  @override
  Set<String> get supportedTags => const {'anki-mathjax'};

  @override
  InlineSpan build(ExtensionContext context) {
    final element = context.element;
    final expression = element?.text ?? context.innerHtml;
    final isBlock = element?.attributes.containsKey('block') ?? false;
    final fallbackStyle = context.buildContext == null
        ? null
        : DefaultTextStyle.of(context.buildContext!).style;
    final math = Math.tex(
      expression,
      mathStyle: isBlock ? MathStyle.display : MathStyle.text,
      textStyle: fallbackStyle,
      onErrorFallback: (_) => Text(expression, style: fallbackStyle),
    );
    return WidgetSpan(
      alignment: PlaceholderAlignment.middle,
      child: isBlock
          ? SizedBox(
              width: double.infinity,
              child: Center(child: math),
            )
          : math,
    );
  }
}
