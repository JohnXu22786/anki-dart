/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */

import 'dart:convert';
import 'dart:typed_data';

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

final class PlatformNoteEditorImagePicker implements NoteEditorImagePicker {
  const PlatformNoteEditorImagePicker();

  @override
  Future<PickedNoteImage?> pickImage() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return null;
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in file.readAsByteStream()) {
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
