// Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
// SPDX-License-Identifier: GPL-3.0-or-later

import 'dart:convert';

import 'package:anki_app/previewer_javascript.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

void main() => runApp(const _PreviewerScriptSmokeApp());

final class _PreviewerScriptSmokeApp extends StatefulWidget {
  const _PreviewerScriptSmokeApp();

  @override
  State<_PreviewerScriptSmokeApp> createState() =>
      _PreviewerScriptSmokeAppState();
}

final class _PreviewerScriptSmokeAppState
    extends State<_PreviewerScriptSmokeApp> {
  late final Future<String> _mathJax = rootBundle
      .load('assets/mathjax/tex-svg-full.js')
      .then((data) => base64Encode(data.buffer.asUint8List()));

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: Scaffold(
      body: FutureBuilder<String>(
        future: _mathJax,
        builder: (context, snapshot) => snapshot.hasData
            ? PreviewerScriptView(
                documentToken: 'smoke-question-1',
                document: buildPreviewerScriptDocument(
                  documentToken: 'smoke-question-1',
                  mathJaxScriptBase64: snapshot.requireData,
                  cardHtml:
                      '<div id="question">before</div>'
                      '<anki-mathjax>\\frac{1}{2}</anki-mathjax>'
                      '<anki-mathjax block>\\int_0^1 x dx</anki-mathjax>'
                      '<script>document.querySelector("#question").textContent = "after";'
                      'setTimeout(function () { showAnswer(); }, 100);</script>',
                ),
                onCommand: (url) {
                  web.document.title = url;
                  setState(() {});
                },
              )
            : const Center(child: CircularProgressIndicator()),
      ),
    ),
  );
}
