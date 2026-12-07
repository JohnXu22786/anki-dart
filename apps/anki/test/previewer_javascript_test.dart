/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';

import 'package:anki_app/card_browser_preview_screen.dart'
    show inlinePreviewerLocalMedia;
import 'package:anki_app/previewer_javascript.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Previewer bridge accepts only preview navigation commands', () {
    expect(
      previewerScriptCommandForUrl('signal:show_answer'),
      PreviewerScriptCommand.showAnswer,
    );
    expect(
      previewerScriptCommandForUrl('ankidroid://show-answer'),
      PreviewerScriptCommand.showAnswer,
    );
    expect(previewerScriptCommandForUrl('signal:next'), isNull);
    expect(previewerScriptCommandForUrl('signal:back'), isNull);
    expect(previewerScriptCommandForUrl('signal:answer_ease1'), isNull);
    expect(previewerScriptCommandForUrl('signal:reload_card_html'), isNull);
    expect(previewerScriptCommandForUrl('https://example.com'), isNull);
    expect(
      previewerScriptCommandForUrl('playsound:q:2'),
      PreviewerScriptCommand.playAudio,
    );
    expect(previewerScriptAudioIndexForUrl('playsound:a:12'), 12);
    expect(previewerScriptAudioIndexForUrl('playsound:q:-1'), isNull);
  });

  test('script document permits same-document anchors only', () {
    expect(previewerScriptIsInPageAnchor('#answer'), isTrue);
    expect(previewerScriptIsInPageAnchor('about:blank#answer'), isTrue);
    expect(previewerScriptIsInPageAnchor('about:blank'), isFalse);
    expect(
      previewerScriptIsInPageAnchor('https://example.com/#answer'),
      isFalse,
    );
  });

  test('document identity distinguishes card sides and render epochs', () {
    const question = PreviewerScriptDocumentId(
      cardId: '42',
      side: 'question',
      epoch: 3,
    );
    expect(
      question,
      equals(
        const PreviewerScriptDocumentId(
          cardId: '42',
          side: 'question',
          epoch: 3,
        ),
      ),
    );
    expect(
      question,
      isNot(
        equals(
          const PreviewerScriptDocumentId(
            cardId: '42',
            side: 'answer',
            epoch: 3,
          ),
        ),
      ),
    );
    expect(previewerScriptCallbackIsCurrent(question, question), isTrue);
    expect(
      previewerScriptCallbackIsCurrent(
        question,
        const PreviewerScriptDocumentId(cardId: '42', side: 'answer', epoch: 3),
      ),
      isFalse,
    );
    expect(previewerScriptCallbackIsCurrent(question, null), isFalse);
    expect(
      question,
      isNot(
        equals(
          const PreviewerScriptDocumentId(
            cardId: '42',
            side: 'question',
            epoch: 4,
          ),
        ),
      ),
    );
  });

  test('document retains card scripts and installs isolated Anki hint helpers', () {
    const html =
        '<div id="question">front</div>'
        '<script>document.querySelector("#question").textContent = "changed";</script>';
    final document = buildPreviewerScriptDocument(
      cardHtml: html,
      documentToken: '42-question-3',
    );

    expect(previewerHtmlHasScripts(html), isTrue);
    expect(document, contains('document.querySelector("#question")'));
    expect(document, contains('window.ankiPlatform = \'ankidroid\''));
    expect(
      document,
      contains('window.__ankiPreviewDocument = \'42-question-3\''),
    );
    expect(document, contains('window.ankidroid.showHint'));
    expect(document, contains('window.ankidroid.showAllHints'));
    expect(
      document.indexOf('window.showAnswer'),
      lessThan(document.indexOf('document.querySelector("#question")')),
    );
  });

  test('math-enabled documents load the bundled MathJax runtime', () {
    final document = buildPreviewerScriptDocument(
      cardHtml: '<anki-mathjax>\\frac{1}{2}</anki-mathjax>',
      documentToken: 'math-card',
      mathJaxScriptBase64: 'bWF0aA==',
    );

    expect(document, contains('data:application/javascript;base64,bWF0aA=='));
    expect(document, contains('window.MathJax'));
    expect(
      document,
      contains('window.__ankiPreviewTypesetMath(document.body)'),
    );
  });

  test(
    'script document local media and helper scripts remain available offline',
    () async {
      final reads = <String>[];
      final html = await inlinePreviewerLocalMedia(
        '<img src="picture.png"><video poster="poster.jpg">'
        '<source src="clip.mp4?v=2"></video><script src="helpers.js?v=1"></script>'
        '<img src="https://example.com/image.png">',
        (filename) async {
          reads.add(filename);
          return Stream<List<int>>.value([1, 2, 3]);
        },
      );

      expect(reads, ['picture.png', 'poster.jpg', 'clip.mp4', 'helpers.js']);
      expect(
        html,
        contains('data:image/png;base64,${base64Encode([1, 2, 3])}'),
      );
      expect(
        html,
        contains('data:video/mp4;base64,${base64Encode([1, 2, 3])}'),
      );
      expect(
        html,
        contains(
          'data:application/javascript;base64,${base64Encode([1, 2, 3])}',
        ),
      );
      expect(html, contains('https://example.com/image.png'));
    },
  );

  test(
    'script preview inlines local srcset media and keeps descriptors',
    () async {
      final reads = <String>[];
      final html = await inlinePreviewerLocalMedia(
        '<img src="legacy.bmp" srcset="small.png 1x, large.png 2x, '
        'legacy-set.bmp 3x, '
        'https://example.com/remote.png 3x, data:image/png;base64,AAAA 4x">',
        (filename) async {
          reads.add(filename);
          final bytes = switch (filename) {
            'legacy.bmp' => [3],
            'small.png' => [1],
            'legacy-set.bmp' => [4],
            _ => [2],
          };
          return Stream<List<int>>.value(bytes);
        },
      );

      expect(reads, ['legacy.bmp', 'small.png', 'large.png', 'legacy-set.bmp']);
      expect(html, contains('data:image/bmp;base64,${base64Encode([3])}'));
      expect(html, contains('data:image/png;base64,${base64Encode([1])} 1x'));
      expect(html, contains('data:image/png;base64,${base64Encode([2])} 2x'));
      expect(html, contains('data:image/bmp;base64,${base64Encode([4])} 3x'));
      expect(html, contains('https://example.com/remote.png 3x'));
      expect(html, contains('data:image/png;base64,AAAA 4x'));
    },
  );

  test(
    'failed local media reads do not abort script-card preparation',
    () async {
      final html = await inlinePreviewerLocalMedia(
        '<img src="broken.png"><script src="missing.js"></script>',
        (filename) async {
          if (filename == 'broken.png') {
            return Stream<List<int>>.error(StateError('read failed'));
          }
          throw StateError('missing file');
        },
      );

      expect(html, contains('src="broken.png"'));
      expect(html, contains('src="missing.js"'));
    },
  );

  test(
    'malformed local URL escapes do not abort script-card preparation',
    () async {
      final html = await inlinePreviewerLocalMedia(
        '<script src="helper%file.js"></script>'
        '<link rel="stylesheet" href="theme%file.css">'
        '<style>.card { background: url(bg%file.png) }</style>',
        (filename) async => null,
      );

      expect(html, contains('src="helper%file.js"'));
      expect(html, contains('href="theme%file.css"'));
      expect(html, contains('url(bg%file.png)'));
    },
  );

  test('script-card stylesheets and their local assets are inlined', () async {
    final reads = <String>[];
    final media = <String, List<int>>{
      'theme.css': utf8.encode(
        '@import "nested.css" screen; .a { background: url(bg.png) }',
      ),
      'nested.css': utf8.encode('.b { background-image: url(icon.svg) }'),
      'bg.png': [1, 2],
      'icon.svg': [3, 4],
      'inline.png': [5, 6],
      'inline-style.png': [7, 8],
    };
    final html = await inlinePreviewerLocalMedia(
      '<link rel="stylesheet" href="theme.css">'
      '<style>.c { background: url(inline.png) }</style>'
      '<p class="a b" style="background-image:url(inline-style.png)">text</p>',
      (filename) async {
        reads.add(filename);
        final bytes = media[filename];
        return bytes == null ? null : Stream<List<int>>.value(bytes);
      },
    );

    expect(reads, [
      'theme.css',
      'nested.css',
      'icon.svg',
      'bg.png',
      'inline.png',
      'inline-style.png',
    ]);
    expect(html, contains('<style>'));
    expect(
      html,
      matches(RegExp(r'@import url\("data:text/css;base64,[^"]+"\) screen;')),
    );
    expect(html, contains('data:text/css;base64,'));
    expect(html, contains('data:image/png;base64,${base64Encode([1, 2])}'));
    expect(html, contains('data:image/png;base64,${base64Encode([5, 6])}'));
    expect(html, contains('data:image/png;base64,${base64Encode([7, 8])}'));
    final nestedCss = RegExp(r'data:text/css;base64,([A-Za-z0-9+/=]+)')
        .firstMatch(html)!
        .group(1)!;
    expect(
      utf8.decode(base64Decode(nestedCss)),
      contains('data:image/svg+xml;base64,${base64Encode([3, 4])}'),
    );
  });
}
