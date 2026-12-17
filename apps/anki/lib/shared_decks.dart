/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import 'package:flutter/material.dart';
import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show ApkgImportCancelled;

import 'package:url_launcher/url_launcher.dart';
import 'package:webview_all/webview_all.dart';

import 'deck_picker_screen.dart'
    show
        ApkgScheduleDialog,
        DeckPickerImportProvider,
        DeckPickerPackageImportProvider;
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

// AnkiWeb terms prohibit third-party clients. Keep this route browser-only;
// downloads are handed off only through a user-selected local APKG file.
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
  Future<bool> Function(int cards, int reviews, int duplicates)?
  confirmScheduling,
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
  final package = confirmScheduling == null
      ? file
      : ImportFile.fromByteStream(
          name: file.name,
          size: file.size,
          byteStream: file.openRead(),
          confirmScheduling: confirmScheduling,
        );
  try {
    return await importer.importFile(package, onProgress: onProgress);
  } on ApkgImportCancelled {
    return null;
  }
}

/// AnkiWeb permits browser access but excludes third-party clients
/// (https://ankiweb.net/account/terms). Keep search and downloads external.
/// Only a file explicitly selected by the user reaches the local importer.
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
  bool busy = false;
  String? message;
  Future<void> run(bool browse) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      if (browse) {
        if (!await launchUrl(
          Uri.parse(_sharedDecksUrl),
          mode: LaunchMode.externalApplication,
        )) {
          throw StateError('Browser unavailable');
        }
      } else {
        final summary = await importHandedOffSharedDeck(
          filePicker: widget.importFilePicker,
          importer: widget.importer,
          confirmScheduling: (cards, reviews, duplicates) async {
            if (!mounted) return false;
            return await showDialog<bool>(
                  context: context,
                  builder: (_) => ApkgScheduleDialog(
                    cards: cards,
                    reviews: reviews,
                    duplicates: duplicates,
                  ),
                ) ??
                false;
          },
        );
        if (summary != null) {
          widget.onImported();
          if (mounted) setState(() => message = summary);
        }
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => message = browse
              ? AppLocalizations.of(context)!.sharedOpenFailed
              : AppLocalizations.of(context)!.importFailed,
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(s.addSharedDeck)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(s.sharedDownloadHelp),
            OutlinedButton.icon(
              onPressed: busy ? null : () => run(true),
              icon: const Icon(Icons.open_in_new),
              label: const Text(_sharedDecksUrl),
            ),
            FilledButton.icon(
              onPressed: busy ? null : () => run(false),
              icon: const Icon(Icons.file_open),
              label: Text('${s.importDeck} .apkg'),
            ),
            if (busy) const LinearProgressIndicator(),
            if (message != null) Text(message!),
          ],
        ),
      ),
    );
  }
}
