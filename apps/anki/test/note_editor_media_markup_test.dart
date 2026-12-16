/*
 * Copyright (c) 2026 John Tsui <110079544+JohnXu22786@users.noreply.github.com>
 * SPDX-License-Identifier: AGPL-3.0-or-later
 */


import 'package:anki_app/note_editor_media.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pending mask waits for save and reuses the uploaded name on retry', () async {
    var uploads = 0;
    final pending = PendingMaskImage(1, 'old', Uint8List.fromList([1, 2]), maskIndex: 0);
    Future<String> upload(PickedNoteImage image) async {
      uploads++;
      expect(image.bytes, [1, 2]);
      return 'crop-2.png';
    }
    expect(uploads, 0);
    await expectLater(pending.materialize(['mask', 'other'], upload), throwsStateError);
    expect(uploads, 0);
    for (var attempt = 0; attempt < 2; attempt++) {
      final fields = ['mask', 'old'];
      await pending.materialize(fields, upload);
      expect(fields, ['mask', '<img src="crop-2.png">']);
    }
    expect(uploads, 1);
  });

  test('image markup escapes an uploaded filename for an HTML attribute', () {
    expect(noteEditorImageMarkup('a&b.png'), '<img src="a&amp;b.png">');
  });

  test('image markup rejects path traversal filenames', () {
    expect(() => noteEditorImageMarkup('../outside.png'), throwsArgumentError);
  });

  test('image markup rejects C1 control characters in filenames', () {
    expect(
      () => noteEditorImageMarkup('bad\u0085name.png'),
      throwsArgumentError,
    );
  });

  test('image markup rejects unescaped HTML delimiters in filenames', () {
    expect(() => noteEditorImageMarkup('bad"name.png'), throwsArgumentError);
    expect(() => noteEditorImageMarkup('<bad>.png'), throwsArgumentError);
  });

  test('image markup preserves entity-shaped filenames literally', () {
    expect(noteEditorImageMarkup('a&copy;.png'), '<img src="a&amp;copy;.png">');
  });

  test('markup replaces the selected range and moves the caret after it', () {
    const value = TextEditingValue(
      text: 'before old after',
      selection: TextSelection(baseOffset: 7, extentOffset: 10),
    );

    final updated = insertNoteEditorMarkup(value, '<img src="new.png">');

    expect(updated.text, 'before <img src="new.png"> after');
    expect(updated.selection.baseOffset, 26);
    expect(updated.selection.extentOffset, 26);
  });

  test('markup appends when the current selection is invalid', () {
    const value = TextEditingValue(
      text: 'field',
      selection: TextSelection.collapsed(offset: -1),
    );

    final updated = insertNoteEditorMarkup(value, '[sound:a.mp3]');

    expect(updated.text, 'field[sound:a.mp3]');
    expect(updated.selection.baseOffset, updated.text.length);
  });
}
