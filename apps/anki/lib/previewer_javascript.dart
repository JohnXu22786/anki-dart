/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:webview_all/webview_all.dart';
import 'package:webview_all_wkwebview/webview_all_wkwebview.dart'
    show
        PlaybackMediaTypes,
        WebKitWebViewControllerCreationParams,
        WebKitWebViewPlatform;

import 'l10n/app_localizations.dart';
import 'previewer_script_web_view_stub.dart'
    if (dart.library.js_interop) 'previewer_script_web_view_web.dart'
    as web_renderer;

/// Commands the card document may request from the Browser Previewer.
///
/// This deliberately excludes the AnkiDroid JavaScript API and Reviewer
/// commands: card scripts execute in a renderer with no collection or native
/// method access, and only these preview actions cross the bridge.
enum PreviewerScriptCommand { showAnswer, playAudio }

/// Parses only the source-mapped navigation URLs used by Anki card scripts.
PreviewerScriptCommand? previewerScriptCommandForUrl(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  if (previewerScriptAudioIndexForUrl(url) != null) {
    return PreviewerScriptCommand.playAudio;
  }
  if ((uri.scheme == 'signal' && uri.path == 'show_answer') ||
      (uri.scheme == 'ankidroid' && uri.host == 'show-answer')) {
    return PreviewerScriptCommand.showAnswer;
  }
  return null;
}

/// Returns the local audio track index from the Previewer-only play URL.
int? previewerScriptAudioIndexForUrl(String url) {
  final match = RegExp(r'^playsound:[qa]:(\d+)$').firstMatch(url);
  return int.tryParse(match?.group(1) ?? '');
}

/// Allows same-document fragment links without opening card navigation targets.
bool previewerScriptIsInPageAnchor(String url) {
  if (url.startsWith('#')) return true;
  final uri = Uri.tryParse(url);
  return uri?.scheme == 'about' && uri?.path == 'blank' && uri!.hasFragment;
}

/// Runtime identity for one displayed card side.
///
/// A new token is made on each card/side transition. Bridge callbacks retain
/// their token and are ignored after the current token changes.
@immutable
final class PreviewerScriptDocumentId {
  const PreviewerScriptDocumentId({
    required this.cardId,
    required this.side,
    required this.epoch,
  });

  final String cardId;
  final String side;
  final int epoch;

  @override
  bool operator ==(Object other) =>
      other is PreviewerScriptDocumentId &&
      other.cardId == cardId &&
      other.side == side &&
      other.epoch == epoch;

  @override
  int get hashCode => Object.hash(cardId, side, epoch);
}

bool previewerScriptCallbackIsCurrent(
  PreviewerScriptDocumentId callbackDocument,
  PreviewerScriptDocumentId? activeDocument,
) => callbackDocument == activeDocument;

/// True when markup contains an executable inline or external card script.
bool previewerHtmlHasScripts(String html) =>
    RegExp(r'<script\b', caseSensitive: false).hasMatch(html);

/// Wrap card markup in a minimal isolated HTML document.
///
/// The bridge accepts only the source-mapped navigation schemes parsed by
/// [previewerScriptCommandForUrl]. There is no JavaScript channel exposing
/// Dart objects or collection data.
String buildPreviewerScriptDocument({
  required String cardHtml,
  required String documentToken,
  String? mathJaxScriptBase64,
  int? cardNumber,
}) {
  final body = cardNumber == null
      ? '<body>'
      : '<body class="card card$cardNumber">';
  final safeToken = documentToken.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '');
  final sendCommand = kIsWeb
      ? '''
      window.parent.postMessage({
        type: 'anki-preview-command',
        token: '$safeToken',
        url: url
      }, '*');
      '''
      : '''
      var bridge = window.ankiPreviewCommand;
      if (bridge && typeof bridge.postMessage === 'function') {
        bridge.postMessage(JSON.stringify({url: url, token: '$safeToken'}));
        return null;
      }
      window.__ankiPreviewQueue.push(url);
      return null;
      ''';
  final onLoad =
      '''
  window.ankiPlatform = 'ankidroid';
  window.__ankiPreviewDocument = '$safeToken';
  window.__ankiPreviewQueue = [];
  window.ankidroid = window.ankidroid || {};
  window.ankidroid.showHint = function () {
    document.querySelector('a.hint:not([style*="display: none"])')?.click();
  };
  window.ankidroid.showAllHints = function () {
    document.querySelectorAll('a.hint').forEach(function (element) { element.click(); });
  };
  window.__ankiPreviewSendCommand = function (url) {
    $sendCommand
  };
  window.showAnswer = function () {
    return window.__ankiPreviewSendCommand('signal:show_answer');
  };
  window.ankidroid.onTypeAnswerKeyDown = function (event) {
    if (event && event.key === 'Enter') window.__ankiPreviewSendCommand('ankidroid://show-answer');
  };
  ${mathJaxScriptBase64 == null ? '' : "window.MathJax = {tex: {inlineMath: [['\\\\(', '\\\\)']], displayMath: [['\\\\[', '\\\\]']]}, startup: {typeset: false}, svg: {fontCache: 'local'}};"}
  ''';
  final mathJaxLoader = mathJaxScriptBase64 == null
      ? ''
      : '<script src="data:application/javascript;base64,$mathJaxScriptBase64"></script>';
  final mathJaxReady = mathJaxScriptBase64 == null
      ? ''
      : '''
    window.__ankiPreviewTypesetMath = function (root) {
      var nodes = [];
      if (root instanceof Element && root.matches('anki-mathjax')) nodes.push(root);
      root.querySelectorAll && root.querySelectorAll('anki-mathjax').forEach(function (node) { nodes.push(node); });
      nodes.forEach(function (node) {
        var source = node.textContent || '';
        var block = node.hasAttribute('block');
        var replacement = document.createElement('span');
        replacement.textContent = block ? '\\\\[' + source + '\\\\]' : '\\\\(' + source + '\\\\)';
        node.replaceWith(replacement);
      });
      if (window.MathJax && window.MathJax.typesetPromise) {
        return window.MathJax.typesetPromise([root]);
      }
      return Promise.resolve();
    };
    window.__ankiPreviewTypesetMath(document.body);
    new MutationObserver(function (records) {
      records.forEach(function (record) {
        record.addedNodes.forEach(function (node) {
          if (node.nodeType === Node.ELEMENT_NODE &&
              (node.matches('anki-mathjax') || node.querySelector('anki-mathjax'))) {
            window.__ankiPreviewTypesetMath(node);
          }
        });
      });
    }).observe(document.body, {childList: true, subtree: true});
  ''';
  final onReady =
      '''
  (function () {
    $mathJaxReady
    ${kIsWeb ? '' : '''
    window.__ankiPreviewFlush = function () {
      var bridge = window.ankiPreviewCommand;
      if (!bridge || typeof bridge.postMessage !== 'function') return;
      while (window.__ankiPreviewQueue.length > 0) {
        bridge.postMessage(JSON.stringify({url: window.__ankiPreviewQueue.shift(), token: '$safeToken'}));
      }
    };
    '''}
    document.addEventListener('click', function (event) {
      var anchor = event.target instanceof Element ? event.target.closest('a[href]') : null;
      if (!anchor) return;
      var url = anchor.getAttribute('href') || '';
      if (/^(playsound:|signal:|ankidroid:)/i.test(url)) {
        event.preventDefault();
        window.__ankiPreviewSendCommand(url);
      } else if (!url.startsWith('#')) {
        event.preventDefault();
      }
    });
  })();
  ''';
  return '<!doctype html><html><head><meta charset="utf-8">'
      '<meta name="viewport" content="width=device-width, initial-scale=1">'
      '<script>\n$onLoad\n</script>$mathJaxLoader</head>$body$cardHtml'
      '<script>\n$onReady\n</script></body></html>';
}

/// Browser-backed card surface used only when a card contains JavaScript.
final class PreviewerScriptView extends StatefulWidget {
  const PreviewerScriptView({
    required this.document,
    required this.documentToken,
    required this.onCommand,
    super.key,
  });

  final String document;
  final String documentToken;
  final ValueChanged<String> onCommand;

  @override
  State<PreviewerScriptView> createState() => _ScriptConsentState();
}

class _ScriptConsentState extends State<PreviewerScriptView> {
  bool allowed = false;
  @override
  void didUpdateWidget(PreviewerScriptView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document != widget.document ||
        oldWidget.documentToken != widget.documentToken) {
      allowed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!allowed) {
      final strings = AppLocalizations.of(context)!;
      final source = widget.document;
      final token = widget.documentToken;
      return SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.previewScriptWarning),
            OutlinedButton(
              key: const Key('preview-allow-script'),
              onPressed: () {
                if (mounted &&
                    widget.document == source &&
                    widget.documentToken == token) {
                  setState(() => allowed = true);
                }
              },
              child: Text(strings.previewAllowScript),
            ),
          ],
        ),
      );
    }
    final document = widget.document;
    final documentToken = widget.documentToken;
    final onCommand = widget.onCommand;
    if (kIsWeb) {
      return web_renderer.createPreviewerScriptWebView(
        document: document,
        documentToken: documentToken,
        onCommand: onCommand,
      );
    }
    return _NativePreviewerScriptView(
      document: document,
      documentToken: documentToken,
      onCommand: onCommand,
    );
  }
}

final class _NativePreviewerScriptView extends StatefulWidget {
  const _NativePreviewerScriptView({
    required this.document,
    required this.documentToken,
    required this.onCommand,
  });

  final String document;
  final String documentToken;
  final ValueChanged<String> onCommand;

  @override
  State<_NativePreviewerScriptView> createState() =>
      _NativePreviewerScriptViewState();
}

final class _NativePreviewerScriptViewState
    extends State<_NativePreviewerScriptView> {
  WebViewController? _controller;
  bool _loaded = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_configureAndLoad());
  }

  Future<void> _configureAndLoad() async {
    try {
      final controller = _createWebViewController();
      _controller = controller;
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setBackgroundColor(Colors.transparent);
      await controller.addJavaScriptChannel(
        'ankiPreviewCommand',
        onMessageReceived: _onJavaScriptMessage,
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            controller.runJavaScript(
              'window.__ankiPreviewFlush && window.__ankiPreviewFlush();',
            );
          },
          onNavigationRequest: _onNavigationRequest,
        ),
      );
      await controller.loadHtmlString(widget.document, baseUrl: 'about:blank');
      if (mounted) setState(() => _loaded = true);
    } on Object {
      if (mounted) setState(() => _failed = true);
    }
  }

  WebViewController _createWebViewController() {
    const params = PlatformWebViewControllerCreationParams(
      mediaPlaybackPolicy: WebViewMediaPlaybackPolicy.allowWithoutUserGesture,
    );
    final platform = WebViewPlatform.instance;
    final creationParams = platform is WebKitWebViewPlatform
        ? WebKitWebViewControllerCreationParams.fromPlatformWebViewControllerCreationParams(
            params,
            allowsInlineMediaPlayback: true,
            mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
          )
        : params;
    return WebViewController.fromPlatformCreationParams(creationParams);
  }

  void _onJavaScriptMessage(JavaScriptMessage message) {
    try {
      final payload = jsonDecode(message.message);
      if (payload is! Map<String, dynamic> ||
          payload['token'] != widget.documentToken) {
        return;
      }
      final url = payload['url'];
      if (url is String && previewerScriptCommandForUrl(url) != null) {
        widget.onCommand(url);
      }
    } on FormatException {
      // Ignore malformed messages from card JavaScript.
    }
  }

  NavigationDecision _onNavigationRequest(NavigationRequest request) {
    final url = request.url;
    final command = previewerScriptCommandForUrl(url);
    if (command != null) {
      widget.onCommand(url);
      return NavigationDecision.prevent;
    }
    if (previewerScriptIsInPageAnchor(url)) {
      return NavigationDecision.navigate;
    }
    final uri = Uri.tryParse(url);
    if (uri?.scheme == 'data' || uri?.scheme == 'blob') {
      return NavigationDecision.navigate;
    }
    return NavigationDecision.prevent;
  }

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) unawaited(controller.stopLoading());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Center(child: Text('Card preview could not be loaded.'));
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_loaded) WebViewWidget(controller: _controller!),
        if (!_loaded)
          const Center(child: CircularProgressIndicator())
        else
          const SizedBox.shrink(),
      ],
    );
  }
}
