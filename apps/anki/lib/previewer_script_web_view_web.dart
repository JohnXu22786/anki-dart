/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

Widget createPreviewerScriptWebView({
  required String document,
  required String documentToken,
  required ValueChanged<String> onCommand,
}) => _PreviewerScriptWebView(
  document: document,
  documentToken: documentToken,
  onCommand: onCommand,
);

final class _PreviewerScriptWebView extends StatefulWidget {
  const _PreviewerScriptWebView({
    required this.document,
    required this.documentToken,
    required this.onCommand,
  });

  final String document;
  final String documentToken;
  final ValueChanged<String> onCommand;

  @override
  State<_PreviewerScriptWebView> createState() =>
      _PreviewerScriptWebViewState();
}

final class _PreviewerScriptWebViewState
    extends State<_PreviewerScriptWebView> {
  web.EventListener? _messageListener;

  @override
  void dispose() {
    final listener = _messageListener;
    if (listener != null) web.window.removeEventListener('message', listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HtmlElementView.fromTagName(
    tagName: 'iframe',
    onElementCreated: (element) {
      final frame = element as web.HTMLIFrameElement
        ..setAttribute('sandbox', 'allow-scripts')
        ..setAttribute('title', 'Anki card content')
        ..style.border = '0'
        ..style.height = '100%'
        ..style.width = '100%'
        ..srcdoc = widget.document.toJS;
      _messageListener = ((web.Event event) {
        if (event case web.MessageEvent(:final data, :final source)) {
          if (!identical(source, frame.contentWindow)) return;
          final message = data?.dartify();
          if (message is Map &&
              message['type'] == 'anki-preview-command' &&
              message['token'] == widget.documentToken &&
              message['url'] is String) {
            widget.onCommand(message['url'] as String);
          }
        }
      }).toJS;
      web.window.addEventListener('message', _messageListener!);
    },
  );
}
