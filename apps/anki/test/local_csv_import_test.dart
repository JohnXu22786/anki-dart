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
  test('CSV numeric type ID wins over an independently named type', () {
    final index = LocalCsvNotetypeIndex({
      '7': (Int64(8), 2),
      'ID seven': (Int64(7), 3),
      '42': (Int64(50), 4),
      '+0042': (Int64(60), 5),
      'ID forty-two': (Int64(42), 6),
    });
    expect(index.resolve('7'), (Int64(7), 3));
    expect(index.resolve('+0042'), (Int64(42), 6));
  });

  test('CSV numeric fallback uses canonical name only if the ID is absent', () {
    final index = LocalCsvNotetypeIndex({
      '42': (Int64(50), 4),
      '+0042': (Int64(60), 5),
      '0': (Int64(61), 2),
    });
    expect(index.resolve('+0042'), (Int64(50), 4));
    expect(index.resolve('-000'), (Int64(61), 2));
    expect(
      LocalCsvNotetypeIndex({'+0042': (Int64(60), 5)}).resolve('+0042'),
      isNull,
    );
  });

  test('CSV resolves adjacent Web int64s and exact signed boundaries', () {
    final lower = Int64.parseInt('-9223372036854775808');
    final upper = Int64.parseInt('9223372036854775807');
    final left = Int64.parseInt('9007199254740992');
    final right = Int64.parseInt('9007199254740993');
    final index = LocalCsvNotetypeIndex({
      'small large ID': (left, 2),
      'large ID': (right, 3),
      'lower limit': (lower, 4),
      'upper limit': (upper, 5),
      '9223372036854775808': (Int64(80), 6),
      '-9223372036854775809': (Int64(81), 7),
      'Zulu': (Int64(82), 8),
    });
    expect(index.resolve('9007199254740992'), (left, 2));
    expect(index.resolve('9007199254740993'), (right, 3));
    expect(index.resolve('-9223372036854775808'), (lower, 4));
    expect(index.resolve('+9223372036854775807'), (upper, 5));
    expect(index.resolve('9223372036854775808'), (Int64(80), 6));
    expect(index.resolve('-9223372036854775809'), (Int64(81), 7));
    expect(index.resolve('9223372036854775809'), isNull);
    expect(index.resolve('0x52'), isNull);
    expect(index.resolve(' Zulu '), (Int64(82), 8));
  });

  test('TXT uses tabs unless its header specifies another separator', () {
    expect(
      localCsvDelimiterForFile('notes.TXT', const {}),
      import_proto.CsvMetadata_Delimiter.TAB,
    );
    expect(
      localCsvDelimiterForFile('notes.txt', const {'separator': 'comma'}),
      import_proto.CsvMetadata_Delimiter.COMMA,
    );
  });

  test(
    'CSV routing resolves each row and rejects missing targets before import',
    () {
      const comma = import_proto.CsvMetadata_Delimiter.COMMA;
      final doc = parseLocalCsvDocument(
        utf8.encode(
          '#deck column:1\n#notetype column:2\nA,Basic,x,y,\nB,Other,x,z,w',
        ),
        comma,
      );
      final metadata = buildLocalCsvMetadata(
        doc,
        delimiter: comma,
        notetypeId: Int64.ONE,
        deckId: Int64.ONE,
        fieldCount: 3,
      );
      final types = {'Basic': (Int64.ONE, 2), 'Other': (Int64(2), 3)};
      expect(
        () => localCsvBatch(doc, metadata, {'A': Int64.ONE}, types),
        throwsFormatException,
      );
      final (notes, ids) = localCsvBatch(doc, metadata, {
        'A': Int64.ONE,
        'B': Int64(4),
      }, types);
      expect(ids, [Int64.ONE, Int64(4)]);
      expect(notes.last.notetypeId, Int64(2));
      expect(notes.last.fields, ['x', 'z', 'w']);
      metadata.globalNotetype.fieldColumns
        ..clear()
        ..addAll([0, 0, 5]);
      expect(
        () => localCsvBatch(doc, metadata, {
          'A': Int64.ONE,
          'B': Int64(4),
        }, types),
        throwsFormatException,
      );
    },
  );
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

  test('zero-valued GUID and tag columns cannot disable metadata', () {
    for (final key in ['guid', 'tags']) {
      expect(
        () => parseLocalCsvDocument(
          utf8.encode('#$key column:0\nA,replacement'),
          import_proto.CsvMetadata_Delimiter.COMMA,
        ),
        throwsFormatException,
      );
    }
  });

  test('per-row destinations cannot collapse notes with the same front', () {
    const comma = import_proto.CsvMetadata_Delimiter.COMMA;
    for (final key in ['notetype', 'deck']) {
      final document = parseLocalCsvDocument(
        utf8.encode('#$key column:1\nBasic,A,first\nOther,A,second'),
        comma,
      );
      final mapping = buildLocalCsvMetadata(
        document,
        delimiter: comma,
        notetypeId: Int64(9),
        deckId: Int64(42),
        fieldCount: 2,
      );
      expect(
        () => localCsvNotesFromDocument(document, mapping),
        throwsFormatException,
      );
    }
  });

  test('missing columns cannot silently clear fields or tags on update', () {
    const comma = import_proto.CsvMetadata_Delimiter.COMMA;
    for (final input in ['A,new answer\nB', 'A,a,tag\nB,b', 'A\nB,b']) {
      final preview = parseLocalCsvDocument(utf8.encode(input), comma);
      final mapping = buildLocalCsvMetadata(
        preview,
        delimiter: comma,
        notetypeId: Int64(9),
        deckId: Int64(42),
        fieldCount: 2,
      );
      expect(
        () => localCsvNotesFromDocument(preview, mapping),
        throwsFormatException,
      );
    }
    final bytes = utf8.encode('A;one,two\nB;three');
    expect(parseLocalCsvDocument(bytes, comma).rows.last, ['B;three']);
    expect(
      parseLocalCsvDocument(
        bytes,
        import_proto.CsvMetadata_Delimiter.SEMICOLON,
      ).rows.last,
      ['B', 'three'],
    );
    final explicit = parseLocalCsvDocument(utf8.encode('A,a,tag\nB,b,'), comma);
    expect(explicit.rows.last, ['B', 'b', '']);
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
