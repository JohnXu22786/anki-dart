/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';
import 'dart:typed_data';

import 'package:anki_app/shared_decks.dart';
import 'package:anki_app/shared_decks_file_store.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_all/webview_all.dart';

void main() {
  test(
    'download validation skips UI callbacks after the catalog closes',
    () async {
      final file = _DelayedTempFile();
      var canUpdate = true;
      var validCallbackCalled = false;
      var invalidCallbackCalled = false;
      final validation = finishSharedDeckPackageValidation(
        file: file,
        deleteFile: file.delete,
        canUpdateUi: () => canUpdate,
        onValid: (_) => validCallbackCalled = true,
        onInvalid: () => invalidCallbackCalled = true,
      );

      canUpdate = false;
      file.lengthResult.complete(42);
      await validation;

      expect(validCallbackCalled, isFalse);
      expect(invalidCallbackCalled, isFalse);
      expect(file.deleteCalls, 1);
    },
  );

  group('AnkiWeb shared deck navigation', () {
    test('allows only HTTPS AnkiWeb source hosts and their subdomains', () {
      expect(
        isAllowedAnkiWebUri(Uri.parse('https://ankiweb.net/shared/decks/')),
        isTrue,
      );
      expect(
        isAllowedAnkiWebUri(Uri.parse('https://www.ankiweb.net/')),
        isTrue,
      );
      expect(isAllowedAnkiWebUri(Uri.parse('https://ankiuser.net/')), isTrue);
      expect(
        isAllowedAnkiWebUri(Uri.parse('https://sync.ankisrs.net/')),
        isTrue,
      );

      expect(isAllowedAnkiWebUri(Uri.parse('http://ankiweb.net/')), isFalse);
      expect(
        isAllowedAnkiWebUri(Uri.parse('https://ankiweb.net.attacker.test/')),
        isFalse,
      );
      expect(
        isAllowedAnkiWebUri(Uri.parse('https://ankiweb.net:444/')),
        isFalse,
      );
      expect(isAllowedAnkiWebUri(Uri.parse('file:///etc/passwd')), isFalse);
    });
  });

  group('AnkiWeb shared deck downloads', () {
    WebViewDownloadRequest request({
      required String url,
      String? filename,
      String? disposition,
      String? mimeType,
      Set<WebViewDownloadAction> actions = const {
        WebViewDownloadAction.cancel,
        WebViewDownloadAction.saveToFile,
      },
    }) => WebViewDownloadRequest(
      id: '1',
      url: url,
      suggestedFilename: filename,
      contentDisposition: disposition,
      mimeType: mimeType,
      contentLength: 12,
      supportedActions: actions,
    );

    test(
      'captures only allowed AnkiWeb APKGs when file capture is supported',
      () {
        expect(
          isSupportedSharedDeckDownload(
            request(
              url: 'https://ankiweb.net/shared/download/42',
              disposition: 'attachment; filename="deck.apkg"',
            ),
          ),
          isTrue,
        );
        expect(
          isSupportedSharedDeckDownload(
            request(
              url: 'https://ankiweb.net/shared/download/42',
              filename: 'deck.apkg',
            ),
          ),
          isTrue,
        );
        expect(
          isSupportedSharedDeckDownload(
            request(
              url: 'https://ankiweb.net/shared/download/42',
              filename: 'deck.colpkg',
            ),
          ),
          isFalse,
        );
        final capturable = request(
          url: 'https://ankiweb.net/shared/download/42',
          filename: 'deck.apkg',
        );
        expect(
          canCaptureAndCancelSharedDeckDownload(
            capturable,
            platform: TargetPlatform.linux,
          ),
          isTrue,
        );
        expect(
          canCaptureAndCancelSharedDeckDownload(
            capturable,
            platform: TargetPlatform.iOS,
          ),
          isFalse,
        );
        expect(
          isSupportedSharedDeckDownload(
            request(
              url: 'https://downloads.attacker.test/deck.apkg',
              filename: 'deck.apkg',
            ),
          ),
          isFalse,
        );
        expect(
          isSupportedSharedDeckDownload(
            request(
              url: 'https://ankiweb.net/shared/download/42',
              filename: 'deck.apkg',
              actions: const {WebViewDownloadAction.cancel},
            ),
          ),
          isFalse,
        );
      },
    );

    test('extracts and sanitizes an APKG name from content disposition', () {
      expect(
        sharedDeckApkgFilename(
          'attachment; filename="Algebra.apkg"',
          fallback: 'download',
        ),
        'Algebra.apkg',
      );
      expect(
        sharedDeckApkgFilename(
          'attachment; filename="../../private.csv"',
          fallback: 'shared-deck',
        ),
        'shared-deck.apkg',
      );
      expect(
        sharedDeckApkgFilename(null, fallback: 'download.apkg'),
        'download.apkg',
      );
      expect(
        sharedDeckApkgFilename(
          "attachment; filename*=UTF-8''bad%ZZ.apkg",
          fallback: 'download.apkg',
        ),
        'download.apkg',
      );
    });
  });
}

final class _DelayedTempFile implements SharedDecksTempFile {
  final lengthResult = Completer<int>();
  int deleteCalls = 0;

  @override
  String get path => '/tmp/shared.apkg';

  @override
  Future<int> length() => lengthResult.future;

  @override
  Future<bool> hasZipPackageSignature() async => true;

  @override
  Stream<Uint8List> openRead() => const Stream.empty();

  @override
  Future<void> delete() async => deleteCalls++;
}
