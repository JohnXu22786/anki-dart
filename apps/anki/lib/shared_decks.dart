/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_all/webview_all.dart';

import 'deck_picker_screen.dart'
    show DeckPickerImportProvider, DeckPickerPackageImportProvider;
import 'import_file.dart';
import 'l10n/app_localizations.dart';
import 'shared_decks_file_store.dart';

@visibleForTesting
Future<void> finishSharedDeckPackageValidation({
  required SharedDecksTempFile file,
  required Future<void> Function() deleteFile,
  required bool Function() canUpdateUi,
  required ValueChanged<int> onValid,
  required VoidCallback onInvalid,
}) async {
  late final int length;
  try {
    length = await file.length();
    if (length == 0 || !await file.hasZipPackageSignature()) {
      throw const FormatException('Invalid APKG package.');
    }
  } on Object {
    await deleteFile();
    if (canUpdateUi()) onInvalid();
    return;
  }
  if (!canUpdateUi()) {
    await deleteFile();
    return;
  }
  onValid(length);
}

const _sharedDecksUrl = 'https://ankiweb.net/shared/decks/';
const _allowedAnkiWebHosts = <String>{
  'ankiweb.net',
  'ankiuser.net',
  'ankisrs.net',
};

bool isAllowedAnkiWebUri(Uri uri) {
  if (uri.scheme.toLowerCase() != 'https' ||
      uri.userInfo.isNotEmpty ||
      uri.port != 443) {
    return false;
  }
  final host = uri.host.toLowerCase();
  return _allowedAnkiWebHosts.any(
    (domain) => host == domain || host.endsWith('.$domain'),
  );
}

String sharedDeckApkgFilename(
  String? contentDisposition, {
  required String fallback,
}) {
  final candidate =
      _filenameFromContentDisposition(contentDisposition) ?? fallback;
  final safeFallback = _safeBaseName(fallback);
  final safeCandidate = _safeBaseName(candidate);
  if (!safeCandidate.toLowerCase().endsWith('.apkg')) {
    return safeFallback.toLowerCase().endsWith('.apkg')
        ? safeFallback
        : 'shared-deck.apkg';
  }
  return safeCandidate;
}

String? _filenameFromContentDisposition(String? contentDisposition) {
  final disposition = contentDisposition ?? '';
  final encoded = RegExp(
    r'''(?:^|;)\s*filename\*\s*=\s*UTF-8''([^;]+)''',
    caseSensitive: false,
  ).firstMatch(disposition);
  final plain = RegExp(
    r'''(?:^|;)\s*filename\s*=\s*(?:"((?:[^"\\]|\\.)*)"|([^;]*))''',
    caseSensitive: false,
  ).firstMatch(disposition);
  String? candidate;
  if (encoded != null) {
    try {
      candidate = Uri.decodeComponent(encoded.group(1)!);
    } on FormatException {
      candidate = null;
    } on ArgumentError {
      candidate = null;
    }
  }
  candidate ??= plain
      ?.group(1)
      ?.replaceAllMapped(RegExp(r'\\(.)'), (match) => match.group(1)!);
  candidate ??= plain?.group(2)?.trim();
  return candidate == null ? null : _safeBaseName(candidate);
}

String _safeBaseName(String value) => value
    .replaceAll('\\', '/')
    .split('/')
    .last
    .replaceAll(RegExp(r'[\x00-\x1f\x7f]'), '')
    .trim();

bool isAnkiWebApkgDownload(WebViewDownloadRequest request) {
  final uri = Uri.tryParse(request.url);
  if (uri == null || !isAllowedAnkiWebUri(uri)) return false;
  final filename =
      _filenameFromContentDisposition(request.contentDisposition) ??
      request.suggestedFilename ??
      uri.pathSegments.lastOrNull;
  return filename != null &&
      _safeBaseName(filename).toLowerCase().endsWith('.apkg');
}

bool isSupportedSharedDeckDownload(WebViewDownloadRequest request) =>
    isAnkiWebApkgDownload(request) &&
    request.supportedActions.contains(WebViewDownloadAction.saveToFile);

bool canCaptureAndCancelSharedDeckDownload(
  WebViewDownloadRequest request, {
  required TargetPlatform platform,
}) =>
    isSupportedSharedDeckDownload(request) &&
    (platform == TargetPlatform.linux || platform == TargetPlatform.windows);

Future<bool> handOffSharedDeckDownload(
  Uri uri, {
  required Future<bool> Function(Uri uri) openExternalBrowser,
}) async {
  if (!isAllowedAnkiWebUri(uri) ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    return false;
  }
  return openExternalBrowser(uri);
}

Future<String?> importHandedOffSharedDeck({
  required ImportFilePicker filePicker,
  required DeckPickerImportProvider importer,
  void Function(ImportProgress progress)? onProgress,
}) async {
  if (!importer.canImportFiles ||
      importer is! DeckPickerPackageImportProvider ||
      !(importer as DeckPickerPackageImportProvider).canImportPackages) {
    // PARTIAL: AnkiWeb provides the package, but importing still needs a
    // connected collection importer and a host file adapter.
    throw UnsupportedError('Shared deck import is unavailable on this host.');
  }
  final file = await filePicker.pickImportFile();
  if (file == null) return null;
  if (file.kind != ImportFileKind.ankiPackage ||
      !file.name.toLowerCase().endsWith('.apkg')) {
    throw UnsupportedError('Choose an AnkiWeb .apkg file.');
  }
  return importer.importFile(file, onProgress: onProgress);
}

/// The in-app shared-deck catalog keeps authentication in its WebView and
/// hands completed APKG bytes to the collection's existing import boundary.
final class SharedDecksScreen extends StatefulWidget {
  const SharedDecksScreen({
    required this.importer,
    required this.importFilePicker,
    required this.onImported,
    super.key,
  });

  final DeckPickerImportProvider importer;
  final ImportFilePicker importFilePicker;
  final VoidCallback onImported;

  @override
  State<SharedDecksScreen> createState() => _SharedDecksScreenState();
}

final class _SharedDecksScreenState extends State<SharedDecksScreen> {
  WebViewController? _controller;
  final Map<String, (SharedDecksTempFile, String)> _pendingFiles = {};
  final Set<SharedDecksTempFile> _ownedFiles = {};
  final Map<SharedDecksTempFile, Future<void>> _fileCleanup = {};
  SharedDecksTempFile? _readyFile;
  String? _readyName;
  Uri? _retryUri;
  String? _failure;
  String? _message;
  String? _downloadId;
  int _received = 0;
  int? _total;
  int _pageProgress = 0;
  ImportProgress? _importProgress;
  bool _loading = true;
  bool _importing = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    unawaited(_configureWebView());
  }

  Future<void> _configureWebView() async {
    try {
      final controller = WebViewController();
      _controller = controller;
      if (mounted) setState(() {});
      final background = Theme.of(context).colorScheme.surface;
      await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      await controller.setBackgroundColor(background);
      await controller.setDownloadDelegate(
        WebViewDownloadDelegate(
          onDownloadRequest: _onDownloadRequest,
          onDownloadProgress: _onDownloadProgress,
          onDownloadResult: _onDownloadResult,
        ),
      );
      await controller.setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _loading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onProgress: (progress) {
            if (mounted) setState(() => _pageProgress = progress);
          },
          onNavigationRequest: _onNavigationRequest,
          onWebResourceError: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      );
      await controller.loadRequest(Uri.parse(_sharedDecksUrl));
    } on Object {
      if (mounted) {
        setState(() {
          _loading = false;
          _failure = 'Shared decks could not be opened on this host.';
        });
      }
    }
  }

  Future<NavigationDecision> _onNavigationRequest(
    NavigationRequest request,
  ) async {
    final uri = Uri.tryParse(request.url);
    if (uri != null && isAllowedAnkiWebUri(uri)) {
      return NavigationDecision.navigate;
    }
    if (request.isMainFrame &&
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty) {
      try {
        final opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!opened) throw StateError('External browser did not open.');
      } on Object {
        if (mounted) {
          setState(() => _failure = 'The link could not be opened externally.');
        }
      }
    }
    return NavigationDecision.prevent;
  }

  Future<WebViewDownloadDecision> _onDownloadRequest(
    WebViewDownloadRequest request,
  ) async {
    if (_closing || _downloadId != null || _readyFile != null) {
      return const WebViewDownloadDecision.cancel();
    }
    final uri = Uri.tryParse(request.url);
    if (uri == null || !isAllowedAnkiWebUri(uri)) {
      return const WebViewDownloadDecision.cancel();
    }
    if (!isAnkiWebApkgDownload(request)) {
      if (mounted) {
        setState(() => _failure = 'Only AnkiWeb APKG downloads are supported.');
      }
      return const WebViewDownloadDecision.cancel();
    }
    if (!canCaptureAndCancelSharedDeckDownload(
      request,
      platform: defaultTargetPlatform,
    )) {
      if (request.supportedActions.contains(
        WebViewDownloadAction.handledExternally,
      )) {
        if (uri.hasQuery || uri.hasFragment) {
          if (mounted) {
            setState(
              () => _failure = 'This download link cannot be handed to another browser safely.',
            );
          }
          return const WebViewDownloadDecision.cancel();
        }
        if (!widget.importer.canImportFiles) {
          if (mounted) {
            setState(
              () =>
                  _failure = 'Shared deck import is unavailable on this host.',
            );
          }
          return const WebViewDownloadDecision.cancel();
        }
        try {
          final opened = await handOffSharedDeckDownload(
            uri,
            openExternalBrowser: (url) =>
                launchUrl(url, mode: LaunchMode.externalApplication),
          );
          if (!opened) throw StateError('External browser did not open.');
          if (mounted) {
            setState(() {
              _retryUri = uri;
              _message = 'Continue the download in your browser, then choose the saved APKG to import it.';
            });
          }
          return const WebViewDownloadDecision.handledExternally();
        } on Object {
          if (mounted) {
            setState(
              () => _failure = 'The download could not be opened externally.',
            );
          }
          return const WebViewDownloadDecision.cancel();
        }
      }
      if (mounted) {
        setState(
          () => _failure = 'This host cannot capture shared deck downloads.',
        );
      }
      return const WebViewDownloadDecision.cancel();
    }
    final name = sharedDeckApkgFilename(
      request.contentDisposition,
      fallback: request.suggestedFilename ?? 'shared-deck.apkg',
    );
    try {
      final file = await createSharedDecksTempFile(name);
      if (!mounted || _closing) {
        await _deleteTempFile(file);
        return const WebViewDownloadDecision.cancel();
      }
      _ownedFiles.add(file);
      _pendingFiles[request.id] = (file, name);
      setState(() {
        _downloadId = request.id;
        _received = 0;
        _total = request.contentLength;
        _retryUri = uri;
        _failure = null;
        _message = null;
      });
      return WebViewDownloadDecision.saveToFile(file.path);
    } on Object {
      if (mounted) {
        setState(
          () => _failure = 'A temporary download file could not be created.',
        );
      }
      return const WebViewDownloadDecision.cancel();
    }
  }

  void _onDownloadProgress(WebViewDownloadProgress progress) {
    if (!mounted || _closing || progress.id != _downloadId) return;
    setState(() {
      _received = progress.bytesReceived;
      _total = progress.totalBytes;
    });
  }

  void _onDownloadResult(WebViewDownloadResult result) {
    unawaited(_finishDownload(result));
  }

  Future<void> _finishDownload(WebViewDownloadResult result) async {
    final pending = _pendingFiles.remove(result.id);
    if (pending == null) return;
    final (file, name) = pending;
    if (_closing || !mounted) {
      await _deleteTempFile(file);
      return;
    }
    if (result.status == WebViewDownloadStatus.completed) {
      await finishSharedDeckPackageValidation(
        file: file,
        deleteFile: () => _deleteTempFile(file),
        canUpdateUi: () => mounted && !_closing,
        onValid: (length) {
          setState(() {
            _downloadId = null;
            _received = length;
            _total = length;
            _readyFile = file;
            _readyName = name;
            _failure = null;
            _message = 'Download complete. Import this shared deck?';
          });
        },
        onInvalid: () {
          setState(() {
            _downloadId = null;
            _failure = 'The downloaded file is not a valid APKG package.';
            _message = null;
          });
        },
      );
      return;
    }
    await _deleteTempFile(file);
    if (!mounted || _closing) return;
    setState(() {
      _downloadId = null;
      _failure = result.status == WebViewDownloadStatus.cancelled
          ? 'The shared deck download was cancelled.'
          : 'The shared deck download failed.';
      _message = null;
    });
  }

  Future<void> _chooseHandedOffFile() async {
    setState(() {
      _importing = true;
      _failure = null;
      _importProgress = null;
    });
    try {
      final summary = await importHandedOffSharedDeck(
        filePicker: widget.importFilePicker,
        importer: widget.importer,
        onProgress: (progress) {
          if (mounted) setState(() => _importProgress = progress);
        },
      );
      if (!mounted) return;
      if (summary == null) {
        setState(() => _importing = false);
        return;
      }
      widget.onImported();
      Navigator.of(context).pop(true);
    } on Object {
      if (!mounted) return;
      setState(() {
        _importing = false;
        _failure = 'The downloaded file could not be selected.';
      });
    }
  }

  Future<void> _importReadyFile() async {
    final file = _readyFile;
    final name = _readyName;
    if (file == null || name == null) return;
    await _import(
      ImportFile.fromByteStream(
        name: name,
        size: await file.length(),
        byteStream: file.openRead(),
      ),
    );
  }

  Future<void> _import(ImportFile file) async {
    setState(() {
      _importing = true;
      _failure = null;
      _importProgress = null;
    });
    try {
      await widget.importer.importFile(
        file,
        onProgress: (progress) {
          if (mounted) setState(() => _importProgress = progress);
        },
      );
      final readyFile = _readyFile;
      _readyFile = null;
      _readyName = null;
      if (readyFile != null) await _deleteTempFile(readyFile);
      if (!mounted) return;
      widget.onImported();
      Navigator.of(context).pop(true);
    } on Object {
      final readyFile = _readyFile;
      _readyFile = null;
      _readyName = null;
      if (readyFile != null) await _deleteTempFile(readyFile);
      if (mounted) {
        setState(() {
          _importing = false;
          _failure = 'The shared deck could not be imported. Download it again to retry.';
          _message = null;
        });
      }
    }
  }

  Future<void> _retry() async {
    final uri = _retryUri;
    if (uri == null || !isAllowedAnkiWebUri(uri)) return;
    setState(() {
      _failure = null;
      _message = null;
      _received = 0;
      _total = null;
    });
    await _controller?.loadRequest(uri);
  }

  Future<void> _deleteTempFile(SharedDecksTempFile file) =>
      _fileCleanup.putIfAbsent(file, () async {
        try {
          await file.delete();
        } finally {
          _ownedFiles.remove(file);
          _fileCleanup.remove(file);
        }
      });

  Future<void> _close() async {
    if (_importing) return;
    if (_downloadId != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Cancel download?'),
          content: const Text(
            'Cancel the shared deck download and close the catalog?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Continue download'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Cancel download'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    _closing = true;
    final controller = _controller;
    _controller = null;
    if (mounted) setState(() {});
    if (controller != null &&
        (defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.windows)) {
      try {
        // Platform download engines expose disposal on save-to-file targets;
        // disposal cancels their active native download without copying auth.
        await (controller.platform as dynamic).dispose();
      } on Object {
        if (_downloadId != null) {
          _closing = false;
          _controller = controller;
          if (mounted) {
            setState(
              () => _failure = 'The download could not be cancelled. Wait for it to finish before closing.',
            );
          }
          return;
        }
      }
    }
    for (final file in _ownedFiles.toList()) {
      await _deleteTempFile(file);
    }
    _pendingFiles.clear();
    final readyFile = _readyFile;
    _readyFile = null;
    if (readyFile != null) await _deleteTempFile(readyFile);
    if (mounted) Navigator.of(context).pop(false);
  }

  @override
  void dispose() {
    _closing = true;
    final controller = _controller;
    if (controller != null &&
        (defaultTargetPlatform == TargetPlatform.linux ||
            defaultTargetPlatform == TargetPlatform.windows)) {
      unawaited(() async {
        try {
          await (controller.platform as dynamic).dispose();
        } on Object {
          // Platforms without a direct disposal API release it with the view.
        }
      }());
    }
    for (final file in _ownedFiles.toList()) {
      unawaited(_deleteTempFile(file));
    }
    final readyFile = _readyFile;
    if (readyFile != null) unawaited(_deleteTempFile(readyFile));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final active = _downloadId != null;
    final fraction = _total == null || _total == 0
        ? null
        : (_received / _total!).clamp(0.0, 1.0);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.addSharedDeck),
          leading: IconButton(
            tooltip: strings.close,
            onPressed: _importing ? null : _close,
            icon: const Icon(Icons.close),
          ),
          actions: [
            IconButton(
              tooltip: strings.importRetry,
              onPressed: _controller == null
                  ? null
                  : () => unawaited(_controller!.reload()),
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: Column(
          children: [
            if (_importing)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(strings.importInProgress),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(value: _importProgress?.fraction),
                  ],
                ),
              ),
            if (_loading || _pageProgress < 100)
              LinearProgressIndicator(
                value: _pageProgress == 0 ? null : _pageProgress / 100,
              ),
            if (active || _readyFile != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (active) ...[
                      Text(
                        'Downloading shared deck ($_received${_total == null ? '' : ' / $_total'} bytes)',
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: fraction),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _close,
                          child: Text(strings.cancel),
                        ),
                      ),
                    ] else ...[
                      Text(
                        _message ??
                            'Download complete. Import this shared deck?',
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: _importing ? null : _importReadyFile,
                        child: Text(strings.importDeck),
                      ),
                      TextButton(
                        onPressed: _importing
                            ? null
                            : () => unawaited(_close()),
                        child: Text(strings.cancel),
                      ),
                    ],
                  ],
                ),
              ),
            if (_message != null && _readyFile == null && !active)
              MaterialBanner(
                content: Text(_message!),
                actions: [
                  if (widget.importer.canImportFiles &&
                      widget.importer is DeckPickerPackageImportProvider &&
                      (widget.importer as DeckPickerPackageImportProvider)
                          .canImportPackages)
                    TextButton(
                      onPressed: _chooseHandedOffFile,
                      child: Text(strings.importDeck),
                    ),
                  TextButton(
                    onPressed: () => setState(() => _message = null),
                    child: Text(strings.close),
                  ),
                ],
              ),
            if (_failure != null)
              MaterialBanner(
                content: Text(_failure!),
                actions: [
                  if (_retryUri != null)
                    TextButton(
                      onPressed: _retry,
                      child: Text(strings.importRetry),
                    ),
                  TextButton(
                    onPressed: () => setState(() => _failure = null),
                    child: Text(strings.close),
                  ),
                ],
              ),
            Expanded(
              child: _controller == null
                  ? const Center(child: CircularProgressIndicator())
                  : WebViewWidget(controller: _controller!),
            ),
          ],
        ),
      ),
    );
  }
}
