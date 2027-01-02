// SPDX-License-Identifier: AGPL-3.0-or-later
// Copyright (C) 2026 John Tsui

import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:protobuf/protobuf.dart' show CodedBufferReader;
import 'package:archive/archive.dart';

import 'package:anki_backend_protocol/anki/import_export.pb.dart' as protocol;
import 'package:anki_backend_protocol/anki/import_export.pbenum.dart'
    as protocol_enum;
import 'apkg_package_builder.dart';
import 'zstd_frame.dart';

const maxLocalApkgBytes = 64 * 1024 * 1024;
const _maxPackageEntries = 2048;
const _maxExpandedBytes = 128 * 1024 * 1024;
const _maxCollectionBytes = 64 * 1024 * 1024;
const _maxMediaManifestBytes = 2 * 1024 * 1024;
const _maxMediaFileBytes = 16 * 1024 * 1024;

enum ApkgPrimaryLayout { legacy2, latest }

/// A validated APKG. `compatibilityDatabase` is intentionally
/// not exposed: Anki's collection.anki2 member is a compatibility dummy.
final class LegacyApkgContents {
  LegacyApkgContents._(
    this.collectionDatabase,
    this.mediaFiles,
    this.primaryLayout,
  ) {
    // Core checkpoints packaged databases but leaves the WAL read/write
    // version bytes set. SQLite WASM cannot open a WAL without a sidecar.
    // Only normalize the detached copy from this validated single-file ZIP.
    if (collectionDatabase.length >= 100 &&
        collectionDatabase[18] == 2 &&
        collectionDatabase[19] == 2) {
      collectionDatabase[18] = 1;
      collectionDatabase[19] = 1;
    }
  }

  final Uint8List collectionDatabase;
  final Map<String, Uint8List> mediaFiles;
  final ApkgPrimaryLayout primaryLayout;
}

/// Decodes the bounded legacy archive emitted by [ApkgPackageBuilder].
/// Newer and unrelated package formats are rejected before any collection
/// writes are attempted.
LegacyApkgContents decodeLegacyApkg(List<int> input) =>
    decodeApkg(input, legacyOnly: true);

/// Validates the complete package before opening the embedded SQLite database.
LegacyApkgContents decodeApkg(List<int> input, {bool legacyOnly = false}) {
  if (input.isEmpty || input.length > maxLocalApkgBytes) {
    throw const FormatException('APKG files are limited to 64 MiB.');
  }
  final files = _decodeBoundedZip(input);
  final meta = _bytes(files['meta'], 'meta');
  if (meta.length > 64 * 1024) {
    throw const FormatException('The APKG metadata is too large.');
  }
  final protocol.PackageMetadata metadata;
  try {
    metadata = protocol.PackageMetadata.fromBuffer(meta);
  } on Object {
    throw const FormatException('The APKG metadata is invalid.');
  }
  if (!legacyOnly &&
      !metadata.unknownFields.hasField(1) &&
      metadata.version ==
          protocol_enum.PackageMetadata_Version.VERSION_LATEST) {
    return _modern(files);
  }
  if (metadata.version !=
      protocol_enum.PackageMetadata_Version.VERSION_LEGACY_2) {
    throw const FormatException(
      'Only legacy Anki package version 2 is supported.',
    );
  }
  if (metadata.unknownFields.hasField(1)) {
    throw const FormatException(
      'The APKG metadata contains an unsupported package version.',
    );
  }
  // Require the complete builder layout, but never open/read the dummy DB.
  if (!files.containsKey('collection.anki2')) {
    throw const FormatException('The APKG compatibility database is missing.');
  }
  final database = _bytes(files['collection.anki21'], 'collection.anki21');
  if (database.length > _maxCollectionBytes || !_hasSqliteHeader(database)) {
    throw const FormatException('The APKG collection database is invalid.');
  }
  final mediaManifest = _bytes(files['media'], 'media');
  if (mediaManifest.length > _maxMediaManifestBytes) {
    throw const FormatException('The APKG media manifest is too large.');
  }
  final decoded = _decodeMediaManifest(mediaManifest);
  if (decoded.length > _maxPackageEntries) {
    throw const FormatException('The APKG media manifest is invalid.');
  }
  final media = <String, Uint8List>{};
  for (final entry in decoded.entries) {
    if (!RegExp(r'^(0|[1-9][0-9]*)$').hasMatch(entry.key) ||
        entry.value is! String) {
      throw const FormatException('The APKG media manifest is invalid.');
    }
    final name = entry.value as String;
    try {
      validateApkgMediaFilename(name);
    } on ArgumentError {
      throw const FormatException('The APKG contains an unsafe media name.');
    }
    if (media.containsKey(name)) {
      throw const FormatException('The APKG contains duplicate media names.');
    }
    final mediaBytes = _bytes(files[entry.key], entry.key);
    if (mediaBytes.length > _maxMediaFileBytes) {
      throw const FormatException('An APKG media file exceeds 16 MiB.');
    }
    media[name] = mediaBytes;
  }
  final expectedEntries = <String>{
    'meta',
    'collection.anki2',
    'collection.anki21',
    'media',
    for (var index = 0; index < decoded.length; index++) '$index',
  };
  final entryNames = files.keys.toSet()..add('collection.anki2');
  if (entryNames.difference(expectedEntries).isNotEmpty ||
      expectedEntries.difference(entryNames).isNotEmpty) {
    throw const FormatException('The APKG contains unsupported entries.');
  }
  return LegacyApkgContents._(
    database,
    Map.unmodifiable(media),
    ApkgPrimaryLayout.legacy2,
  );
}

/// Decodes modern Anki packages using Zstandard framed collection and media.
LegacyApkgContents _modern(Map<String, Uint8List> files) {
  if (!files.containsKey('collection.anki2')) {
    throw const FormatException('The APKG compatibility database is missing.');
  }
  final packedDb = _bytes(files['collection.anki21b'], 'collection.anki21b');
  final database = decodeZstdFrame(packedDb, _maxCollectionBytes);
  if (!_hasSqliteHeader(database))
    throw const FormatException('The APKG collection database is invalid.');
  final manifestFrame = _bytes(files['media'], 'media');
  final manifest = protocol.MediaEntries();
  try {
    final reader = CodedBufferReader(
      decodeZstdFrame(manifestFrame, _maxMediaManifestBytes),
    );
    while (!reader.isAtEnd()) {
      if (manifest.entries.length >= _maxPackageEntries - 4 ||
          reader.readTag() != 10)
        throw const FormatException('Invalid manifest entry.');
      final entry = reader.readBytesAsView();
      if (entry.isEmpty || entry.length > 4096)
        throw const FormatException('Invalid media entry size.');
      manifest.entries.add(protocol.MediaEntries_MediaEntry.fromBuffer(entry));
    }
  } on Exception {
    throw const FormatException('Invalid compressed media manifest.');
  }
  var remaining = _maxExpandedBytes - database.length;
  if (manifest.entries.length > _maxPackageEntries)
    throw const FormatException('The APKG media manifest is invalid.');
  final media = <String, Uint8List>{};
  for (var i = 0; i < manifest.entries.length; i++) {
    final entry = manifest.entries[i];
    try {
      validateApkgMediaFilename(entry.name);
    } on ArgumentError {
      throw const FormatException('The APKG contains an unsafe media name.');
    }
    if (entry.size > _maxMediaFileBytes)
      throw const FormatException('An APKG media file exceeds 16 MiB.');
    if (entry.size > remaining)
      throw const FormatException('The expanded APKG exceeds 128 MiB.');
    if (media.containsKey(entry.name) || entry.size < 0) {
      throw const FormatException('The APKG media manifest is invalid.');
    }
    final content = decodeZstdFrame(_bytes(files['$i'], '$i'), entry.size);
    remaining -= entry.size;
    if (content.length != entry.size ||
        sha1.convert(content).bytes.toString() != entry.sha1.toString()) {
      throw const FormatException('An APKG media file failed validation.');
    }
    media[entry.name] = content;
  }
  final expected = <String>{
    'meta',
    'collection.anki2',
    'collection.anki21b',
    'media',
    for (var i = 0; i < manifest.entries.length; i++) '$i',
  };
  if (files.keys.toSet().difference(expected).isNotEmpty ||
      expected.difference(files.keys.toSet()).isNotEmpty)
    throw const FormatException('The APKG contains unsupported entries.');
  return LegacyApkgContents._(
    database,
    Map.unmodifiable(media),
    ApkgPrimaryLayout.latest,
  );
}

int _crc32(List<int> bytes) {
  var crc = 0xffffffff;
  for (final byte in bytes) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 1) == 1 ? (crc >> 1) ^ 0xedb88320 : crc >> 1;
    }
  }
  return (crc ^ 0xffffffff) & 0xffffffff;
}

/// Checks central-directory metadata before any decompression, then writes each
/// member through an output stream capped at its declared size.
Map<String, Uint8List> _decodeBoundedZip(List<int> bytes) {
  final data = ByteData.sublistView(Uint8List.fromList(bytes));
  final start = bytes.length > 65557 ? bytes.length - 65557 : 0;
  var eocd = -1;
  for (var i = bytes.length - 22; i >= start; i--) {
    if (data.getUint32(i, Endian.little) == 0x06054b50) {
      eocd = i;
      break;
    }
  }
  if (eocd < 0 || eocd + 22 > bytes.length) {
    throw const FormatException('The APKG ZIP directory is invalid.');
  }
  final disk = data.getUint16(eocd + 4, Endian.little);
  final directoryDisk = data.getUint16(eocd + 6, Endian.little);
  final entries = data.getUint16(eocd + 10, Endian.little);
  final directorySize = data.getUint32(eocd + 12, Endian.little);
  final directoryOffset = data.getUint32(eocd + 16, Endian.little);
  if (disk != 0 ||
      directoryDisk != 0 ||
      entries == 0xffff ||
      directorySize == 0xffffffff ||
      directoryOffset == 0xffffffff ||
      directoryOffset + directorySize > eocd) {
    throw const FormatException('The APKG ZIP directory is invalid.');
  }
  if (entries > _maxPackageEntries) {
    throw const FormatException("Too many package entries.");
  }
  var cursor = directoryOffset;
  var expanded = 0;
  final files = <String, Uint8List>{};
  final names = <String>{};
  final ranges = <(int, int)>[];
  for (var index = 0; index < entries; index++) {
    if (cursor + 46 > eocd ||
        data.getUint32(cursor, Endian.little) != 0x02014b50) {
      throw const FormatException('The APKG ZIP directory is invalid.');
    }
    final flags = data.getUint16(cursor + 8, Endian.little);
    final method = data.getUint16(cursor + 10, Endian.little);
    final compressed = data.getUint32(cursor + 20, Endian.little);
    final uncompressed = data.getUint32(cursor + 24, Endian.little);
    final nameLength = data.getUint16(cursor + 28, Endian.little);
    final extraLength = data.getUint16(cursor + 30, Endian.little);
    final commentLength = data.getUint16(cursor + 32, Endian.little);
    final madeBy = data.getUint16(cursor + 4, Endian.little) >> 8;
    final attributes = data.getUint32(cursor + 38, Endian.little);
    final localOffset = data.getUint32(cursor + 42, Endian.little);
    final end = cursor + 46 + nameLength + extraLength + commentLength;
    if (end > eocd ||
        nameLength == 0 ||
        compressed == 0xffffffff ||
        uncompressed == 0xffffffff ||
        localOffset == 0xffffffff ||
        (flags & 1) != 0 ||
        (flags & 8) != 0 ||
        (method != 0 && method != 8) ||
        uncompressed > _maxExpandedBytes ||
        localOffset + 30 > directoryOffset ||
        madeBy == 3 && ((attributes >> 16) & 0xf000) == 0xa000) {
      throw const FormatException('The APKG contains an unsafe ZIP entry.');
    }
    final name = utf8.decode(
      bytes.sublist(cursor + 46, cursor + 46 + nameLength),
    );
    if (!names.add(name) ||
        name.isEmpty ||
        name.contains('/') ||
        name.contains('\\')) {
      throw const FormatException('The APKG contains duplicate ZIP entries.');
    }
    expanded += uncompressed;
    if (expanded > _maxExpandedBytes) {
      throw const FormatException('The expanded APKG exceeds 128 MiB.');
    }
    if (name != 'collection.anki2' && uncompressed > _maxEntrySize(name)) {
      throw const FormatException(
        'An APKG entry exceeds its type-specific size limit.',
      );
    }
    final localNameLength = data.getUint16(localOffset + 26, Endian.little);
    final localExtraLength = data.getUint16(localOffset + 28, Endian.little);
    final payloadAt = localOffset + 30 + localNameLength + localExtraLength;
    final payloadEnd = payloadAt + compressed;
    final localNameEnd = localOffset + 30 + localNameLength;
    if (data.getUint32(localOffset, Endian.little) != 0x04034b50 ||
        payloadAt > directoryOffset ||
        payloadEnd > directoryOffset ||
        localNameEnd > payloadAt ||
        data.getUint16(localOffset + 6, Endian.little) != flags ||
        data.getUint16(localOffset + 8, Endian.little) != method ||
        data.getUint32(localOffset + 14, Endian.little) !=
            data.getUint32(cursor + 16, Endian.little) ||
        data.getUint32(localOffset + 18, Endian.little) != compressed ||
        data.getUint32(localOffset + 22, Endian.little) != uncompressed ||
        utf8.decode(bytes.sublist(localOffset + 30, localNameEnd)) != name ||
        ranges.any(
          (range) => localOffset < range.$2 && payloadEnd > range.$1,
        )) {
      throw const FormatException('The APKG local ZIP entry is invalid.');
    }
    ranges.add((localOffset, payloadEnd));
    if (name == 'collection.anki2') {
      files[name] = Uint8List(0);
      cursor = end;
      continue;
    }
    final compressedBytes = bytes.sublist(payloadAt, payloadEnd);
    final Uint8List content;
    if (method == 0) {
      if (compressed != uncompressed) {
        throw const FormatException(
          'The APKG stored entry has an invalid size.',
        );
      }
      content = Uint8List.fromList(compressedBytes);
    } else {
      final sink = _BoundedOutput(uncompressed);
      final decoded = ZLibDecoder().decodeStream(
        InputMemoryStream(compressedBytes),
        sink,
        raw: true,
      );
      if (!decoded || sink.length != uncompressed) {
        throw const FormatException('An APKG entry has an invalid size.');
      }
      content = sink.getBytes();
    }
    if (_crc32(content) != data.getUint32(cursor + 16, Endian.little)) {
      throw const FormatException('An APKG entry failed its checksum.');
    }
    files[name] = content;
    cursor = end;
  }
  if (cursor != directoryOffset + directorySize) {
    throw const FormatException('The APKG ZIP directory is invalid.');
  }
  return files;
}

final class _BoundedOutput extends OutputMemoryStream {
  _BoundedOutput(this.limit) : super(size: limit);
  final int limit;

  void _check(int count) {
    if (count < 0 || length + count > limit) {
      throw const FormatException('An APKG entry exceeded its declared size.');
    }
  }

  @override
  void writeByte(int value) {
    _check(1);
    super.writeByte(value);
  }

  @override
  void writeBytes(List<int> bytes, {int? length}) {
    final count = length ?? bytes.length;
    if (count == 0) {
      throw const FormatException(
        'The APKG contains an invalid DEFLATE match.',
      );
    }
    _check(count);
    super.writeBytes(bytes, length: count);
  }

  @override
  void writeStream(InputStream stream) {
    _check(stream.length);
    super.writeStream(stream);
  }

  // archive 4.7.1 calls this directly for DEFLATE matches; older releases
  // express the same copy through writeBytes(). Keep both paths bounded.
  void writeBackReference(int distance, int count) {
    if (distance < 1 || distance > length) {
      throw const FormatException(
        'The APKG contains an invalid DEFLATE match.',
      );
    }
    _check(count);
    while (count > distance) {
      writeBytes(subset(-distance));
      count -= distance;
    }
    if (count == distance) {
      writeBytes(subset(-distance));
    } else {
      // The optional subset argument is an end position, not a byte count;
      // negative end positions are relative to the current output length.
      writeBytes(subset(-distance, count - distance));
    }
  }
}

int _maxEntrySize(String name) {
  if (name == 'meta') return 64 * 1024;
  // Allow frame headers before applying the strict decoded limits.
  const overhead = 65536;
  if (name == 'collection.anki21b') return _maxCollectionBytes + overhead;
  if (name == 'collection.anki21') return _maxCollectionBytes;
  if (name == 'media') return _maxMediaManifestBytes + overhead;
  if (RegExp(r'^(0|[1-9][0-9]*)$').hasMatch(name))
    return _maxMediaFileBytes + overhead;
  return 0;
}

Map<String, dynamic> _decodeMediaManifest(Uint8List bytes) {
  final decoded = jsonDecode(utf8.decode(bytes));
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('The APKG media manifest is invalid.');
  }
  final raw = utf8.decode(bytes);
  final keys = RegExp(r'"((?:\\.|[^"\\])*)"\s*:').allMatches(raw);
  final seen = <String>{};
  for (final match in keys) {
    final key = jsonDecode('"${match[1]}"') as String;
    if (!seen.add(key)) {
      throw const FormatException(
        'The APKG media manifest has duplicate keys.',
      );
    }
  }
  if (seen.length != decoded.length) {
    throw const FormatException('The APKG media manifest is invalid.');
  }
  return decoded;
}

Uint8List _bytes(Uint8List? file, String name) {
  if (file == null) throw FormatException('The APKG is missing $name.');
  return file;
}

bool _hasSqliteHeader(List<int> bytes) =>
    bytes.length >= 16 &&
    ascii.decode(bytes.take(16).toList(), allowInvalid: true) ==
        'SQLite format 3\u0000';
