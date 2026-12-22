/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:typed_data';

import 'package:anki_backend_models/anki_backend_models.dart'
    show normalizeNoteField;
import 'package:html/parser.dart' as html;

import 'package:anki_collection_sqlite/anki_collection_sqlite.dart'
    show validateAnkiMediaFilename;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

final class PickedNoteImage {
  PickedNoteImage({required this.name, required List<int> bytes})
    : bytes = Uint8List.fromList(bytes) {
    if (name.trim().isEmpty || name.contains('/') || name.contains('\\')) {
      throw ArgumentError.value(name, 'name', 'must be a file name');
    }
    if (bytes.isEmpty) throw ArgumentError.value(bytes, 'bytes', 'is empty');
  }

  final String name;
  final Uint8List bytes;
}

abstract interface class NoteEditorImagePicker {
  Future<PickedNoteImage?> pickImage();
}

final class NoteEditorImageByteLimit implements Exception {
  const NoteEditorImageByteLimit();
}

abstract interface class BoundedNoteEditorImagePicker {
  Future<PickedNoteImage?> pickImageWithByteLimit(int maxBytes);
}

final class PlatformNoteEditorImagePicker
    implements NoteEditorImagePicker, BoundedNoteEditorImagePicker {
  const PlatformNoteEditorImagePicker();

  @override
  Future<PickedNoteImage?> pickImage() => _pickImage(null);

  @override
  Future<PickedNoteImage?> pickImageWithByteLimit(int maxBytes) =>
      _pickImage(maxBytes);

  Future<PickedNoteImage?> _pickImage(int? maxBytes) async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return null;
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in file.readAsByteStream()) {
      if (maxBytes != null && bytes.length + chunk.length > maxBytes) {
        throw const NoteEditorImageByteLimit();
      }
      bytes.add(chunk);
    }
    return PickedNoteImage(name: file.name, bytes: bytes.takeBytes());
  }
}

String validateNoteEditorMediaBasename(String filename) {
  final safeName = validateAnkiMediaFilename(filename);
  if (safeName.runes.any(
    (rune) =>
        rune < 0x20 ||
        (0x7f <= rune && rune <= 0x9f) ||
        rune == 0x22 ||
        rune == 0x3c ||
        rune == 0x3e,
  )) {
    throw ArgumentError.value(filename, 'filename', 'Invalid Anki media name');
  }
  return safeName;
}

/// Media references as they will be interpreted from the persisted field.
/// Project the raw field first, then decode literal HTML attribute values.
/// Normalizing the decoded basename again would incorrectly adopt names
/// expressed through entities that deliberately retain decomposed code points.
Set<String> noteEditorDraftImageReferences(
  Iterable<String> fields, {
  required bool normalizeText,
}) => {
  for (final value in fields)
    for (final image
        in html
            .parseFragment(
              normalizeNoteField(value, normalizeText: normalizeText),
            )
            .querySelectorAll('img[src]'))
      image.attributes['src']!,
};

String noteEditorImageMarkup(String filename) {
  final safeName = validateNoteEditorMediaBasename(filename);
  final escapedName = const HtmlEscape(HtmlEscapeMode.attribute)
      .convert(safeName);
  return '<img src="$escapedName">';
}

TextEditingValue insertNoteEditorMarkup(TextEditingValue value, String markup) {
  final selection = value.selection;
  final start = selection.isValid ? selection.start : value.text.length;
  final end = selection.isValid ? selection.end : value.text.length;
  final text = value.text.replaceRange(start, end, markup);
  final caret = start + markup.length;
  return TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: caret),
  );
}

/// Holds one transformed PNG until the user saves the note. The actual
/// media name can differ after collision handling. Keep it for note retries.
final class PendingMaskImage {
  PendingMaskImage(
    this.index,
    this.original,
    Uint8List bytes, {
    required this.maskIndex,
  }) : image = PickedNoteImage(
         name: 'mask-${DateTime.now().microsecondsSinceEpoch}.png',
         bytes: bytes,
       );

  final int index;
  final String original;
  final int maskIndex;
  final PickedNoteImage image;
  String? _uploaded;

  Future<String> materialize(
    List<String> fields,
    Future<String> Function(PickedNoteImage) upload,
  ) async {
    if (index < 0 || index >= fields.length || fields[index] != original) {
      throw StateError('Image field changed');
    }
    final name = _uploaded ??= await upload(image);
    fields[index] = noteEditorImageMarkup(name);
    return name;
  }
}
