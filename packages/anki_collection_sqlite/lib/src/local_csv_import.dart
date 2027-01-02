// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:convert';
import 'dart:math';

import 'package:anki_backend_protocol/anki/import_export.pbenum.dart'
    as import_enum;
import 'package:anki_backend_protocol/anki/import_export.pb.dart'
    as import_proto;
import 'package:anki_backend_protocol/anki/generic.pb.dart' as generic_proto;
import 'package:anki_backend_models/anki_backend_models.dart' show Note;
import 'package:csv/csv.dart';
import 'package:fixnum/fixnum.dart';

const maxLocalCsvBytes = 64 * 1024 * 1024;
const maxLocalCsvRows = 100000;
const maxLocalCsvColumns = 100;

/// Parses a positive protobuf int64 identifier without passing through a JS
/// `int` (which would round values above 2^53).
Int64? parsePositiveLocalCsvId(String value) {
  final decimal = value.trim();
  if (!RegExp(r'^[0-9]+$').hasMatch(decimal)) return null;
  final normalized = decimal.replaceFirst(RegExp(r'^0+'), '');
  if (normalized.isEmpty) return null;
  const maxSignedInt64 = '9223372036854775807';
  if (normalized.length > maxSignedInt64.length ||
      (normalized.length == maxSignedInt64.length &&
          normalized.compareTo(maxSignedInt64) > 0)) {
    return null;
  }
  return Int64.parseInt(normalized);
}

const _localCsvDirectiveNames = {
  'deck',
  'guid',
  'html',
  'notetype',
  'separator',
  'tags',
};

List<List<String>> decodeLocalCsvBytes(
  List<int> bytes,
  import_enum.CsvMetadata_Delimiter delimiter,
) {
  if (bytes.length > maxLocalCsvBytes) {
    throw FormatException('CSV files are limited to 64 MiB.');
  }
  return parseLocalCsvDocument(bytes, delimiter).rows;
}

/// An unsupported or ambiguous text encoding, distinct from CSV syntax.
/// The local path never guesses an encoding or replaces invalid text.
enum CsvEncodingIssue { utf16, utf32, malformedUtf8, nul, repeatedBom }

final class CsvEncodingError extends FormatException {
  const CsvEncodingError(this.issue) : super('CSV input must be valid UTF-8.');

  final CsvEncodingIssue issue;

  String get userMessage {
    final problem = switch (issue) {
      CsvEncodingIssue.utf16 => 'The file uses UTF-16.',
      CsvEncodingIssue.utf32 => 'The file uses UTF-32.',
      CsvEncodingIssue.malformedUtf8 => 'The file contains invalid UTF-8.',
      CsvEncodingIssue.nul =>
        'The file contains unsupported NUL characters. Remove them from a copy if needed.',
      CsvEncodingIssue.repeatedBom =>
        'The file starts with multiple UTF-8 byte-order marks.',
    };
    return '$problem Save it as UTF-8 text (with at most one initial BOM) and import again.';
  }
}

String _decodeLocalCsvText(List<int> bytes) {
  bool startsWith(List<int> signature, [int offset = 0]) =>
      bytes.length >= offset + signature.length &&
      signature.indexed.every((entry) => bytes[offset + entry.$1] == entry.$2);

  // Check UTF-32 first: little-endian UTF-32 begins with the UTF-16
  // little-endian signature. Do not attempt format guessing or transcoding.
  if (startsWith(const [0xff, 0xfe, 0, 0]) ||
      startsWith(const [0, 0, 0xfe, 0xff])) {
    throw const CsvEncodingError(CsvEncodingIssue.utf32);
  }
  if (startsWith(const [0xff, 0xfe]) || startsWith(const [0xfe, 0xff])) {
    throw const CsvEncodingError(CsvEncodingIssue.utf16);
  }
  const utf8Bom = [0xef, 0xbb, 0xbf];
  if (startsWith(utf8Bom) && startsWith(utf8Bom, utf8Bom.length)) {
    // Dart's UTF-8 decoder consumes one initial BOM. A second leading
    // marker is ambiguous; reject explicitly instead of silently dropping
    // potentially meaningful text. Embedded U+FEFF remains ordinary text.
    throw const CsvEncodingError(CsvEncodingIssue.repeatedBom);
  }
  if (bytes.contains(0)) {
    // BOM-less UTF-16/32 may otherwise be valid UTF-8 ASCII with NULs.
    throw const CsvEncodingError(CsvEncodingIssue.nul);
  }
  try {
    return utf8.decode(bytes, allowMalformed: false);
  } on FormatException {
    throw const CsvEncodingError(CsvEncodingIssue.malformedUtf8);
  }
}

final class LocalCsvDocument {
  const LocalCsvDocument({
    required this.rows,
    required this.directives,
    required this.delimiter,
  });

  final List<List<String>> rows;
  final Map<String, String> directives;
  final import_enum.CsvMetadata_Delimiter delimiter;

  int? directiveColumn(String name) {
    final value = directives[name];
    final match = value == null
        ? null
        : RegExp(r'^column:(\d+)$').firstMatch(value);
    return match == null ? null : int.parse(match[1]!);
  }
}

LocalCsvDocument parseLocalCsvDocument(
  List<int> bytes,
  import_enum.CsvMetadata_Delimiter delimiter, {
  bool honorSeparatorDirective = true,
  bool detectDelimiterOnFailure = true,
}) {
  if (bytes.length > maxLocalCsvBytes) {
    throw FormatException('CSV files are limited to 64 MiB.');
  }
  final contents = _decodeLocalCsvText(bytes);
  final directives = <String, String>{};
  var offset = 0;
  while (offset < contents.length && contents.codeUnitAt(offset) == 0x23) {
    final newline = contents.indexOf('\n', offset);
    final end = newline < 0 ? contents.length : newline;
    final line = contents
        .substring(offset, end)
        .replaceFirst(RegExp(r'\r$'), '');
    final separatorOrHtml = RegExp(
      r'^#(separator|html):\s*([a-z]+)\s*$',
      caseSensitive: false,
    ).firstMatch(line);
    final columnDirective = RegExp(
      r'^#(guid|notetype|deck|tags) column:(\d+)\s*$',
      caseSensitive: false,
    ).firstMatch(line);
    final directive = separatorOrHtml ?? columnDirective;
    if (directive == null) break;
    final name = directive[1]!.toLowerCase();
    if (!_localCsvDirectiveNames.contains(name)) break;
    if (columnDirective != null) {
      final index = int.tryParse(columnDirective[2]!);
      if (index == null ||
          index < 1 ||
          index > maxLocalCsvColumns ||
          directives.containsKey(name)) {
        throw FormatException('Invalid or repeated CSV column for $name.');
      }
    }
    directives[name] = name == 'separator' || name == 'html'
        ? directive[2]!.toLowerCase()
        : 'column:${directive[2]}';
    offset = newline < 0 ? contents.length : newline + 1;
  }
  final data = contents.substring(offset);
  final requestedDelimiter = honorSeparatorDirective
      ? _declaredLocalCsvDelimiter(directives['separator']) ?? delimiter
      : delimiter;
  final detectFallbackDelimiter =
      detectDelimiterOnFailure &&
      !(honorSeparatorDirective && directives.containsKey('separator'));
  final candidates = [
    requestedDelimiter,
    if (detectFallbackDelimiter)
      for (final candidate in const [
        import_enum.CsvMetadata_Delimiter.COMMA,
        import_enum.CsvMetadata_Delimiter.TAB,
        import_enum.CsvMetadata_Delimiter.SEMICOLON,
        import_enum.CsvMetadata_Delimiter.PIPE,
        import_enum.CsvMetadata_Delimiter.COLON,
        import_enum.CsvMetadata_Delimiter.SPACE,
      ])
        if (candidate != requestedDelimiter) candidate,
  ];
  FormatException? firstError;
  for (final candidate in candidates) {
    try {
      final rows = decodeLocalCsv(
        data,
        candidate,
        preserveLeadingFieldBom: true,
      );
      return LocalCsvDocument(
        rows: rows,
        directives: directives,
        delimiter: candidate,
      );
    } on FormatException catch (error) {
      firstError ??= error;
      if (!detectFallbackDelimiter || !_isCsvQuoteError(error)) {
        rethrow;
      }
    }
  }
  throw firstError ?? const FormatException('CSV file is malformed.');
}

bool _isCsvQuoteError(FormatException error) =>
    error.message == 'Unexpected quote in CSV field.' ||
    error.message == 'CSV file ends inside a quoted field.' ||
    error.message == 'Unexpected text after a quoted CSV field.';

String localCsvFieldForImport(String value, {required bool isHtml}) {
  if (isHtml) return value;
  return const HtmlEscape()
      .convert(value)
      .replaceAll(RegExp(r'\r\n|\r|\n'), '<br>');
}

final class CsvDestinationError extends FormatException {
  const CsvDestinationError(this.row, String reason, {this.isDeck = false})
    : super(reason);
  final int row;
  final bool isDeck;
}

String localCsvRowDeckName(List<String> row, int column) =>
    column <= row.length ? row[column - 1].trim() : '';

Int64 localCsvResolveRowDeck(String name, Map<String, Int64> decks, int row) {
  final id = name.isEmpty ? null : decks[name];
  if (id == null) {
    throw CsvDestinationError(
      row,
      'Unknown normal deck on CSV row $row.',
      isDeck: true,
    );
  }
  return id;
}

/// Indexes per-record CSV type lookups without passing IDs through JS Number.
final class LocalCsvNotetypeIndex {
  LocalCsvNotetypeIndex(Map<String, (Int64, int)> types)
    : _byName = Map.unmodifiable(types),
      _byId = {for (final target in types.values) target.$1.toString(): target};

  final Map<String, (Int64, int)> _byName;
  final Map<String, (Int64, int)> _byId;

  static final _decimal = RegExp(r'^[+-]?[0-9]+$');
  static final _minI64 = BigInt.parse('-9223372036854775808');
  static final _maxI64 = BigInt.parse('9223372036854775807');
  static final _optionalSign = RegExp(r'^[+-]');
  static final _leadingZeroes = RegExp(r'^0+');

  (Int64, int)? resolve(String value) {
    // Local CSV has always trimmed destination cells; Core does not trim them.
    final name = value.trim();
    if (name.isEmpty) return null;
    if (!_decimal.hasMatch(name)) return _byName[name];
    final digits = name
        .replaceFirst(_optionalSign, '')
        .replaceFirst(_leadingZeroes, '');
    if (digits.length > 19) return _byName[name];
    final decimal = digits.isEmpty ? '0' : digits;
    final encoded = name.startsWith('-') ? '-$decimal' : decimal;
    final number = BigInt.parse(encoded, radix: 10);
    if (number < _minI64 || number > _maxI64) return _byName[name];
    final canonical = number.toString();
    return _byId[canonical] ?? _byName[canonical];
  }
}

/// Resolve all destinations before starting a single collection transaction.
/// The approved mapping must cover the widest type in the batch.
(List<Note>, List<Int64>) localCsvBatch(
  LocalCsvDocument document,
  import_proto.CsvMetadata metadata,
  Map<String, Int64> decks,
  Map<String, (Int64, int)> types, {
  LocalCsvNotetypeIndex? typeIndex,
}) {
  final deck = document.directiveColumn('deck');
  final type = document.directiveColumn('notetype');
  final reserved = {if (deck != null) deck, if (type != null) type};
  if ((deck != null && deck == type) ||
      reserved.contains(metadata.guidColumn) ||
      reserved.contains(metadata.tagsColumn) ||
      metadata.globalNotetype.fieldColumns.any(reserved.contains)) {
    throw const FormatException(
      'Destination columns must be separate from note fields.',
    );
  }
  final notes = localCsvNotesFromDocument(
    LocalCsvDocument(
      rows: document.rows,
      delimiter: document.delimiter,
      directives: {...document.directives}
        ..remove('deck')
        ..remove('notetype'),
    ),
    metadata,
  );
  final ids = <Int64>[];
  final resolvedTypes = typeIndex ?? LocalCsvNotetypeIndex(types);
  for (final (i, row) in document.rows.indexed) {
    String value(int column) =>
        column <= row.length ? row[column - 1].trim() : '';
    ids.add(
      deck == null
          ? metadata.deckId
          : localCsvResolveRowDeck(
              localCsvRowDeckName(row, deck),
              decks,
              i + 1,
            ),
    );
    if (type != null) {
      final target = resolvedTypes.resolve(value(type));
      if (target == null)
        throw CsvDestinationError(
          i + 1,
          'Unknown note type on CSV row ${i + 1}.',
        );
      final note = notes[i];
      if (!metadata.globalNotetype.fieldColumns
          .take(target.$2)
          .any((column) => column > 0 && column <= row.length))
        throw CsvDestinationError(i + 1, "No mapped fields for row type.");
      final fields = note.fields.take(target.$2).toList();
      if (note.fields.skip(target.$2).any((v) => v.isNotEmpty))
        throw CsvDestinationError(
          i + 1,
          'Extra nonempty fields on CSV row ${i + 1}.',
        );
      if (fields.length != target.$2)
        throw CsvDestinationError(
          i + 1,
          'Select the widest note type and map all required fields before importing row ${i + 1}.',
        );
      notes[i] = Note(
        notetypeId: target.$1,
        guid: note.guid,
        fields: fields,
        tags: note.tags,
      );
    }
  }
  return (notes, ids);
}

List<Note> localCsvNotesFromDocument(
  LocalCsvDocument document,
  import_proto.CsvMetadata metadata,
) {
  // A preview may be ragged until the user selects the right delimiter.
  final rows = document.rows;
  // A missing field is not an explicit empty value. Padding it could erase
  // an existing note field or its tags during an update.
  if (rows.any((row) => row.length != rows.first.length)) {
    throw const FormatException(
      'CSV rows must have the same number of columns.',
    );
  }
  // One mapping is applied to the whole batch. Ignoring a per-row note
  // type could merge distinct notes with the same first field on update.
  for (final key in const ['notetype', 'deck']) {
    if (document.directives.containsKey(key)) {
      throw FormatException(
        'Local import does not support per-row $key columns.',
      );
    }
  }
  final mappedFields = metadata.globalNotetype.fieldColumns;
  if (mappedFields.isEmpty || mappedFields.every((column) => column == 0)) {
    throw ArgumentError('Map at least one CSV column to a note field.');
  }
  final random = Random.secure();
  // The storage API identifies supplied GUIDs by their exact value. A
  // generated source GUID must not accidentally acquire that authority,
  // or repeat an earlier generated value in the same parsed batch.
  final reservedGuids = <String>{
    ...localCsvGuidValuesToMatch(document, metadata),
  };
  String nextGuid() {
    for (var attempt = 0; attempt < 16; attempt++) {
      final guid = List.generate(
        10,
        (_) => String.fromCharCode(97 + random.nextInt(26)),
      ).join();
      if (reservedGuids.add(guid)) return guid;
    }
    throw const FormatException(
      'Could not allocate a fresh generated CSV GUID.',
    );
  }

  return [
    for (final row in document.rows)
      Note(
        notetypeId: metadata.globalNotetype.id,
        guid:
            metadata.guidColumn > 0 &&
                metadata.guidColumn <= row.length &&
                row[metadata.guidColumn - 1].trim().isNotEmpty
            ? row[metadata.guidColumn - 1].trim()
            : nextGuid(),
        tags: metadata.tagsColumn > 0 && metadata.tagsColumn <= row.length
            ? row[metadata.tagsColumn - 1]
                  .split(RegExp(r'\s+'))
                  .where((tag) => tag.isNotEmpty)
                  .toList()
            : const [],
        fields: [
          for (final column in mappedFields)
            column == 0 || column > row.length
                ? ''
                : localCsvFieldForImport(
                    row[column - 1],
                    isHtml: metadata.isHtml,
                  ),
        ],
      ),
  ];
}

Set<String> localCsvGuidValuesToMatch(
  LocalCsvDocument document,
  import_proto.CsvMetadata metadata,
) {
  final column = metadata.guidColumn;
  if (column <= 0) return const {};
  return {
    for (final row in document.rows)
      if (column <= row.length && row[column - 1].trim().isNotEmpty)
        row[column - 1].trim(),
  };
}

import_proto.CsvMetadata buildLocalCsvMetadata(
  LocalCsvDocument document, {
  required import_enum.CsvMetadata_Delimiter delimiter,
  required Int64 notetypeId,
  required Int64 deckId,
  required int fieldCount,
}) {
  final columnCount = document.rows
      .map((row) => row.length)
      .reduce((left, right) => left > right ? left : right);
  final reserved = <int>{
    for (final name in const ['guid', 'notetype', 'deck', 'tags'])
      if (document.directiveColumn(name) case final column?) column - 1,
  };
  var sourceColumn = 1;
  final fieldColumns = <int>[];
  for (var field = 0; field < fieldCount; field++) {
    while (reserved.contains(sourceColumn - 1)) {
      sourceColumn++;
    }
    fieldColumns.add(sourceColumn <= columnCount ? sourceColumn : 0);
    sourceColumn++;
  }
  return import_proto.CsvMetadata(
    delimiter: delimiter,
    forceDelimiter: true,
    isHtml: document.directives['html']?.toLowerCase() == 'true',
    forceIsHtml: document.directives.containsKey('html'),
    columnLabels: [
      for (var column = 1; column <= columnCount; column++)
        if (document.directiveColumn('deck') == column)
          '@deck'
        else if (document.directiveColumn('notetype') == column)
          '@notetype'
        else
          'Column $column',
    ],
    preview: [
      for (final row in document.rows.take(3))
        generic_proto.StringList(vals: row),
    ],
    deckId: deckId,
    globalNotetype: import_proto.CsvMetadata_MappedNotetype(
      id: notetypeId,
      fieldColumns: fieldColumns,
    ),
    tagsColumn: document.directiveColumn('tags') ?? 0,
    guidColumn: document.directiveColumn('guid') ?? 0,
    dupeResolution: import_enum.CsvMetadata_DupeResolution.UPDATE,
    matchScope: import_enum.CsvMetadata_MatchScope.NOTETYPE,
  );
}

import_enum.CsvMetadata_Delimiter localCsvDelimiterForFile(
  String fileName,
  Map<String, String> directives,
) {
  final declaredDelimiter = _declaredLocalCsvDelimiter(directives['separator']);
  return declaredDelimiter ??
      (RegExp(r'\.(tsv|txt)$', caseSensitive: false).hasMatch(fileName)
          ? import_enum.CsvMetadata_Delimiter.TAB
          : import_enum.CsvMetadata_Delimiter.COMMA);
}

import_enum.CsvMetadata_Delimiter? _declaredLocalCsvDelimiter(
  String? separator,
) {
  return switch (separator?.toLowerCase()) {
    'tab' => import_enum.CsvMetadata_Delimiter.TAB,
    'comma' => import_enum.CsvMetadata_Delimiter.COMMA,
    'semicolon' => import_enum.CsvMetadata_Delimiter.SEMICOLON,
    'pipe' => import_enum.CsvMetadata_Delimiter.PIPE,
    'colon' => import_enum.CsvMetadata_Delimiter.COLON,
    'space' => import_enum.CsvMetadata_Delimiter.SPACE,
    _ => null,
  };
}

List<List<String>> decodeLocalCsv(
  String contents,
  import_enum.CsvMetadata_Delimiter delimiter, {
  int maxRows = maxLocalCsvRows,
  int maxColumns = maxLocalCsvColumns,
  bool preserveLeadingFieldBom = false,
}) {
  if (contents.isEmpty) throw const FormatException('CSV file is empty.');
  if (maxRows < 1 || maxColumns < 1) {
    throw ArgumentError('CSV row and column limits must be positive.');
  }
  final separator = _delimiterCharacter(delimiter);
  _validateCsvQuotes(contents, separator, maxColumns: maxColumns);
  // csv 8.1.0 strips a leading U+FEFF even with a supplied delimiter.
  // The byte decoder above already consumed the file BOM. Any remaining
  // leading U+FEFF (for example after our directives) belongs to the first
  // field. Quote just that already-validated unquoted field before handing
  // it to the decoder. No other field, delimiter, or syntax changes.
  var decoderInput = contents;
  if (preserveLeadingFieldBom && contents.startsWith('\ufeff')) {
    var end = 0;
    while (end < contents.length &&
        contents[end] != separator &&
        contents[end] != '\r' &&
        contents[end] != '\n') {
      end++;
    }
    decoderInput = '"${contents.substring(0, end)}"${contents.substring(end)}';
  }
  final rows = <List<String>>[];
  final decoder = CsvDecoder(
    fieldDelimiter: separator,
    skipEmptyLines: true,
  ).startChunkedConversion(_CsvRowCollector(rows, maxRows, maxColumns));
  decoder.addSlice(decoderInput, 0, decoderInput.length, true);
  if (rows.isEmpty) throw const FormatException('CSV file contains no rows.');

  return rows;
}

String _delimiterCharacter(import_enum.CsvMetadata_Delimiter delimiter) =>
    switch (delimiter) {
      import_enum.CsvMetadata_Delimiter.TAB => '\t',
      import_enum.CsvMetadata_Delimiter.PIPE => '|',
      import_enum.CsvMetadata_Delimiter.SEMICOLON => ';',
      import_enum.CsvMetadata_Delimiter.COLON => ':',
      import_enum.CsvMetadata_Delimiter.COMMA => ',',
      import_enum.CsvMetadata_Delimiter.SPACE => ' ',
      _ => throw FormatException('Unsupported CSV delimiter.'),
    };

void _validateCsvQuotes(
  String input,
  String delimiter, {
  required int maxColumns,
}) {
  var inQuotes = false;
  var fieldStart = true;
  var columnCount = 1;
  for (var index = 0; index < input.length; index++) {
    final character = input[index];
    if (inQuotes) {
      if (character == '"') {
        if (index + 1 < input.length && input[index + 1] == '"') {
          index++;
        } else {
          inQuotes = false;
          final next = index + 1;
          if (next < input.length &&
              input[next] != delimiter &&
              input[next] != '\r' &&
              input[next] != '\n') {
            throw const FormatException(
              'Unexpected text after a quoted CSV field.',
            );
          }
          fieldStart = false;
        }
      }
      continue;
    }
    if (character == '"') {
      if (!fieldStart)
        throw const FormatException('Unexpected quote in CSV field.');
      inQuotes = true;
      fieldStart = false;
    } else if (character == delimiter) {
      columnCount++;
      if (columnCount > maxColumns) {
        throw FormatException('CSV files are limited to $maxColumns columns.');
      }
      fieldStart = true;
    } else if (character == '\r' || character == '\n') {
      columnCount = 1;
      fieldStart = true;
    } else {
      fieldStart = false;
    }
  }
  if (inQuotes)
    throw const FormatException('CSV file ends inside a quoted field.');
}

final class _CsvRowCollector implements Sink<List<dynamic>> {
  _CsvRowCollector(this.rows, this.maxRows, this.maxColumns);

  final List<List<String>> rows;
  final int maxRows;
  final int maxColumns;

  @override
  void add(List<dynamic> row) {
    if (rows.length == maxRows) {
      throw FormatException('CSV files are limited to $maxRows rows.');
    }
    if (row.length > maxColumns) {
      throw FormatException('CSV files are limited to $maxColumns columns.');
    }
    rows.add(row.cast<String>());
  }

  @override
  void close() {}
}
