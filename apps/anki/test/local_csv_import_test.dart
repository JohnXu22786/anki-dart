// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'package:anki_app/local_csv_import.dart';

import 'dart:collection';
import 'dart:convert';

import 'package:anki_backend_protocol/anki/import_export.pbenum.dart'
    as import_proto;
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'positive CSV IDs retain exact int64 values above JavaScript safe int',
    () {
      final value = parsePositiveLocalCsvId('9007199254740995');
      expect(value, Int64.parseInt('9007199254740995'));
      expect(value.toString(), '9007199254740995');
      expect(parsePositiveLocalCsvId('0'), isNull);
      expect(parsePositiveLocalCsvId('-1'), isNull);
      expect(parsePositiveLocalCsvId('9223372036854775808'), isNull);
      expect(parsePositiveLocalCsvId('18446744073709551617'), isNull);
      expect(parsePositiveLocalCsvId('not-an-id'), isNull);
    },
  );

  test('CSV parser handles quoted delimiters, escapes, and newlines', () {
    final rows = decodeLocalCsv(
      'Front,Back\r\n"hello, world","say ""hi"""\r\n"line\nbreak",tab',
      import_proto.CsvMetadata_Delimiter.COMMA,
    );

    expect(rows, [
      ['Front', 'Back'],
      ['hello, world', 'say "hi"'],
      ['line\nbreak', 'tab'],
    ]);
  });

  test('TSV parser keeps tabs inside quoted fields and CRLF row breaks', () {
    expect(
      decodeLocalCsv(
        'Front\tBack\r\n"tab\tinside"\t"two\r\nlines"',
        import_proto.CsvMetadata_Delimiter.TAB,
      ),
      [
        ['Front', 'Back'],
        ['tab\tinside', 'two\r\nlines'],
      ],
    );
  });

  test('rejects malformed quoting and row or column overflow', () {
    expect(
      () => decodeLocalCsv(
        'front,back\n"unfinished',
        import_proto.CsvMetadata_Delimiter.COMMA,
      ),
      throwsFormatException,
    );
    expect(
      () => decodeLocalCsv(
        'one\ntwo',
        import_proto.CsvMetadata_Delimiter.COMMA,
        maxRows: 1,
      ),
      throwsFormatException,
    );
    expect(
      () => decodeLocalCsv(
        'one,two',
        import_proto.CsvMetadata_Delimiter.COMMA,
        maxColumns: 1,
      ),
      throwsFormatException,
    );
    expect(
      () => decodeLocalCsv(
        List.filled(10000, ',').join(),
        import_proto.CsvMetadata_Delimiter.COMMA,
        maxColumns: 2,
      ),
      throwsFormatException,
    );
  });

  test('local parser retains its size limit before reading input bytes', () {
    expect(
      () => parseLocalCsvDocument(
        _OversizedCsvBytes(maxLocalCsvBytes + 1),
        import_proto.CsvMetadata_Delimiter.COMMA,
      ),
      throwsFormatException,
    );
  });

  test('Anki export directives identify tabs, tags, and non-field columns', () {
    final document = parseLocalCsvDocument(
      utf8.encode(
        '#separator:tab\n#guid column:1\n#tags column:4\n'
        'guid-1\tfront\tback\ttopic\n',
      ),
      import_proto.CsvMetadata_Delimiter.TAB,
    );
    final metadata = buildLocalCsvMetadata(
      document,
      delimiter: import_proto.CsvMetadata_Delimiter.TAB,
      notetypeId: Int64(9),
      deckId: Int64(42),
      fieldCount: 2,
    );

    expect(
      localCsvDelimiterForFile('notes.csv', document.directives),
      import_proto.CsvMetadata_Delimiter.TAB,
    );
    expect(metadata.guidColumn, 1);
    expect(metadata.tagsColumn, 4);
    expect(metadata.globalNotetype.fieldColumns, [2, 3]);
    expect(document.rows.single, ['guid-1', 'front', 'back', 'topic']);
  });

  test('separator directives are applied before CSV quote parsing', () {
    final document = parseLocalCsvDocument(
      utf8.encode('#separator:tab\nfront\t"quoted answer"'),
      import_proto.CsvMetadata_Delimiter.COMMA,
    );
    expect(document.rows, [
      ['front', 'quoted answer'],
    ]);
  });

  test(
    'a quoted alternate delimiter remains available in the initial preview',
    () {
      final document = parseLocalCsvDocument(
        utf8.encode('front;"quoted answer"'),
        import_proto.CsvMetadata_Delimiter.COMMA,
      );
      expect(document.delimiter, import_proto.CsvMetadata_Delimiter.SEMICOLON);
      expect(document.rows, [
        ['front', 'quoted answer'],
      ]);
    },
  );

  test('an explicit separator never falls back to another delimiter', () {
    expect(
      () => parseLocalCsvDocument(
        utf8.encode('#separator:comma\nfront, "answer"'),
        import_proto.CsvMetadata_Delimiter.COMMA,
      ),
      throwsFormatException,
    );
  });

  test('ordinary leading hash records are preserved as data', () {
    final document = parseLocalCsvDocument(
      utf8.encode('#hello world,answer\nsecond,back'),
      import_proto.CsvMetadata_Delimiter.COMMA,
    );
    expect(document.rows, [
      ['#hello world', 'answer'],
      ['second', 'back'],
    ]);
  });

  test('tabs in ordinary hash records do not make them directives', () {
    final document = parseLocalCsvDocument(
      utf8.encode('#tags\tanswer\nsecond\tback'),
      import_proto.CsvMetadata_Delimiter.TAB,
    );
    expect(document.rows, [
      ['#tags', 'answer'],
      ['second', 'back'],
    ]);
  });

  test('many Anki directive lines leave the data rows intact', () {
    final source = '${List.filled(5000, '#html:false').join('\n')}\nfront,back';
    final document = parseLocalCsvDocument(
      utf8.encode(source),
      import_proto.CsvMetadata_Delimiter.COMMA,
    );
    expect(document.directives['html'], 'false');
    expect(document.rows, [
      ['front', 'back'],
    ]);
  });

  test('an explicit delimiter refresh can override the file directive', () {
    final document = parseLocalCsvDocument(
      utf8.encode('#separator:tab\nfront,answer'),
      import_proto.CsvMetadata_Delimiter.COMMA,
      honorSeparatorDirective: false,
    );
    expect(document.rows, [
      ['front', 'answer'],
    ]);
  });

  test('plain text CSV fields are escaped with visible line breaks', () {
    expect(
      localCsvFieldForImport('<b>example</b>\nsecond', isHtml: false),
      '&lt;b&gt;example&lt;&#47;b&gt;<br>second',
    );
    expect(
      localCsvFieldForImport('<b>example</b>', isHtml: true),
      '<b>example</b>',
    );
  });

  test('ragged records expose the widest row to the mapping preview', () {
    final document = parseLocalCsvDocument(
      utf8.encode('first\nsecond,extra'),
      import_proto.CsvMetadata_Delimiter.COMMA,
    );
    final metadata = buildLocalCsvMetadata(
      document,
      delimiter: import_proto.CsvMetadata_Delimiter.COMMA,
      notetypeId: Int64(9),
      deckId: Int64(42),
      fieldCount: 2,
    );

    expect(metadata.columnLabels, ['Column 1', 'Column 2']);
    expect(document.rows.every((row) => row.length == 2), isTrue);
  });
}

final class _OversizedCsvBytes extends ListBase<int> {
  _OversizedCsvBytes(this._length);

  final int _length;

  @override
  int get length => _length;

  @override
  set length(int value) => throw UnsupportedError('fixed length');

  @override
  int operator [](int index) =>
      throw StateError('oversized input should be rejected before reading');

  @override
  void operator []=(int index, int value) =>
      throw UnsupportedError('immutable input');
}
