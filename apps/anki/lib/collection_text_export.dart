// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart';
import 'package:anki_dart/deck_picker.dart'
    show DeckPickerExportDeckRequest, DeckPickerExportFormat;

import 'text_export_delivery.dart';

/// Collection-export arguments mapped from the Deck Picker's APKG controls.
final class DeckPickerApkgExportRequest {
  const DeckPickerApkgExportRequest({
    required this.limit,
    required this.options,
  });

  final ApkgExportLimit? limit;
  final ApkgExportOptions options;
}

DeckPickerApkgExportRequest mapDeckPickerApkgExportRequest(
  DeckPickerExportDeckRequest request,
) {
  if (request.format != DeckPickerExportFormat.apkg) {
    throw ArgumentError.value(
      request.format,
      'request.format',
      'not an APKG export',
    );
  }
  return DeckPickerApkgExportRequest(
    limit: request.deckId == null
        ? null
        : ApkgExportLimit(deckId: request.deckId),
    options: ApkgExportOptions(
      withScheduling: request.includeScheduling,
      withDeckConfigs: request.includeDeckConfigs,
      withMedia: request.includeMedia,
      legacy: request.includeLegacy,
    ),
  );
}

Future<Uint8List> generateDeckPickerApkgExport(
  CollectionSqliteStorage storage,
  DeckPickerExportDeckRequest request,
) {
  final mapped = mapDeckPickerApkgExportRequest(request);
  return storage.exportApkg(limit: mapped.limit, options: mapped.options);
}

TextExportArtifact createDeckPickerApkgExportArtifact(Uint8List bytes) =>
    TextExportArtifact(
      fileName: 'deck.apkg',
      mimeType: 'application/apkg',
      bytes: bytes,
    );

/// Executes the collection-backed portion of a typed Deck Picker text export.
/// The result is memory text; callers still own the platform file destination.
Future<CollectionTextExportResult> generateDeckPickerTextExport(
  CollectionSqliteStorage storage,
  DeckPickerExportDeckRequest request,
) {
  final cards = switch (request.format) {
    DeckPickerExportFormat.cards => true,
    DeckPickerExportFormat.notes => false,
    _ => throw ArgumentError.value(
      request.format,
      'request.format',
      'not a text export',
    ),
  };
  return storage.exportText(
    cards: cards,
    deckId: request.deckId,
    options: CollectionTextExportOptions(
      includeHtml: request.includeHtml,
      includeTags: !cards && request.includeTags,
      includeDeckName: !cards && request.includeDeckName,
      includeNotetypeName: !cards && request.includeNotetypeName,
      includeGuid: !cards && request.includeGuid,
    ),
  );
}

TextExportArtifact createDeckPickerTextExportArtifact(
  DeckPickerExportDeckRequest request,
  CollectionTextExportResult result,
) {
  final fileName = switch (request.format) {
    DeckPickerExportFormat.notes => 'notes.txt',
    DeckPickerExportFormat.cards => 'cards.txt',
    _ => throw UnsupportedError('This export format is not supported yet.'),
  };
  return TextExportArtifact(
    fileName: fileName,
    text: result.text,
    bytes: Uint8List.fromList(utf8.encode(result.text)),
  );
}
